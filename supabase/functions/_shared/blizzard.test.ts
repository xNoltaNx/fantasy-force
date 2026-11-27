import { describe, expect, it } from 'vitest'
import {
  blizzardRequest, characterUpdates, mergeProfessions, professionsFrom, rosterFrom, runSync, slug,
  type ApiProfessions, type ApiRosterMember, type BlizzardDeps, type Detail, type RosterMember, type SyncState,
} from './blizzard.ts'

const NOW = Date.parse('2026-11-26T12:00:00Z')
const DAY = 86_400_000

// Shaped like Blizzard's answers for WoW Forever (profile-forever-us), trimmed.
const member = (name: string, surname: string, level: number, cls: number, race: number, rank: number): ApiRosterMember => ({
  character: { name, surname, slug: `${name}-${surname}`.toLowerCase(), level, playable_class: { id: cls }, playable_race: { id: race } },
  rank,
})
const ROSTER = [member('Azujin', 'Rimetusk', 51, 8, 8, 0), member('Drogath', 'Stormhowl', 13, 7, 2, 4), member('Lucan', 'Harrowgate', 7, 9, 5, 4)]

const PROFS: ApiProfessions = {
  primaries: [{ profession: { name: 'Tailoring' }, tiers: [{ skill_points: 226, max_skill_points: 300, known_recipes: [{ name: 'Linen Cloak', id: 2360 }, { name: 'Bolt of Linen Cloth', id: 2359 }] }] }],
  secondaries: [{ profession: { name: 'Fishing' }, tiers: [{ skill_points: 226, max_skill_points: 300, known_recipes: [] }] }],
}
const azujin: Detail = {
  character: { level: 51, last_login_timestamp: NOW - 2 * DAY - 1000 },
  professions: PROFS,
  media: { assets: [{ key: 'avatar', value: 'https://render.worldofwarcraft.com/forever-us/character/142/7670414-avatar.jpg' }] },
}

describe('slug', () => {
  it('makes names into Blizzard slugs', () => {
    expect(slug('Fantasy Force')).toBe('fantasy-force')
    expect(slug("  Kel'Thuzad's  Own ")).toBe('kelthuzads-own')
  })
})

describe('professionsFrom', () => {
  it('reads skills and recipes, with their Blizzard recipe ids, from the tiers, sorted by name', () => {
    expect(professionsFrom(PROFS)).toEqual([
      { name: 'Tailoring', skill: 226, max: 300, recipes: [{ name: 'Bolt of Linen Cloth', recipe: 2359 }, { name: 'Linen Cloak', recipe: 2360 }] },
      { name: 'Fishing', skill: 226, max: 300 },
    ])
  })
  it('lists a recipe once when two tiers both have it, and copes without ids', () => {
    const twice: ApiProfessions = { primaries: [{ profession: { name: 'Cooking' }, tiers: [
      { skill_points: 75, max_skill_points: 75, known_recipes: [{ name: 'Herb Baked Egg', id: 3371 }] },
      { skill_points: 10, max_skill_points: 150, known_recipes: [{ name: 'Herb Baked Egg', id: 3371 }, { name: 'Spiced Wolf Meat' }] },
    ] }] }
    expect(professionsFrom(twice)![0]!.recipes).toEqual([{ name: 'Herb Baked Egg', recipe: 3371 }, { name: 'Spiced Wolf Meat' }])
  })
  it('is null when Blizzard had nothing', () => {
    expect(professionsFrom(null)).toBeNull()
  })
})

describe('mergeProfessions', () => {
  it('takes Blizzard skills, keeps the addon recipes and their Wowhead ids (now with the Blizzard recipe id), adds new ones', () => {
    const old = [{ name: 'Tailoring', skill: 200, max: 225, recipes: [{ name: 'Linen Cloak', spell: 2387, item: 2569 }, { name: 'Red Linen Robe', spell: 2389 }] }]
    const fresh = [{ name: 'Tailoring', skill: 226, max: 300, recipes: [{ name: 'Bolt of Linen Cloth', recipe: 2359 }, { name: 'Linen Cloak', recipe: 2360 }] }]
    expect(mergeProfessions(old, fresh)).toEqual([{
      name: 'Tailoring', skill: 226, max: 300,
      recipes: [{ name: 'Bolt of Linen Cloth', recipe: 2359 }, { name: 'Linen Cloak', spell: 2387, item: 2569, recipe: 2360 }, { name: 'Red Linen Robe', spell: 2389 }],
    }])
  })
  it('drops professions the character no longer has', () => {
    expect(mergeProfessions([{ name: 'Mining', skill: 50, max: 75 }], [{ name: 'Fishing', skill: 1, max: 75 }])).toEqual([{ name: 'Fishing', skill: 1, max: 75 }])
  })
})

describe('rosterFrom', () => {
  const old: RosterMember[] = [
    { name: 'Azujin Rimetusk', rank: 'Warchief', rank_index: 0, level: 50, class_id: 'mage', note: 'GM', online: true, last_online_days: 0 },
    { name: 'Drogath Stormhowl', rank: 'Grunt', rank_index: 4, level: 12, class_id: 'shaman', note: '', online: false, last_online_days: 9 },
  ]
  const details = new Map([['azujin rimetusk', azujin]])

  it('lists everyone with full names, the site\'s class and race ids, and the addon\'s rank names and notes', () => {
    const r = rosterFrom(ROSTER, details, old, NOW)
    expect(r.map((m) => [m.name, m.rank, m.level, m.class_id, m.race])).toEqual([
      ['Azujin Rimetusk', 'Warchief', 51, 'mage', 'troll'],
      ['Drogath Stormhowl', 'Grunt', 13, 'shaman', 'orc'],
      ['Lucan Harrowgate', 'Grunt', 7, 'warlock', 'undead'],
    ])
    expect(r[0]).toMatchObject({ note: 'GM', online: false, last_online_days: 2, portrait: azujin.media!.assets![0]!.value })
    expect(r[0]!.professions?.map((p) => p.name)).toEqual(['Tailoring', 'Fishing'])
    expect(r[1]!.last_online_days).toBe(9) // no profile this time: the last known
  })

  it('names ranks itself when the addon never brought the guild in', () => {
    expect(rosterFrom(ROSTER, new Map(), null, NOW).map((m) => m.rank)).toEqual(['Guild Master', 'Rank 4', 'Rank 4'])
  })
})

describe('characterUpdates', () => {
  const chars: SyncState['characters'] = [
    { id: 'c1', name: 'azujin rimetusk', level: 40, race: '', professions: [] },
    { id: 'c2', name: 'Lucan Harrowgate', level: 7, race: 'undead', professions: [{ name: 'Mining', skill: 20, max: 75 }] },
    { id: 'c3', name: 'Someone Else', level: 30, race: 'orc', professions: [] },
  ]
  it('updates the site\'s characters Blizzard knows, by full name, only when something changed', () => {
    const details = new Map([['azujin rimetusk', azujin]])
    const u = characterUpdates(chars, rosterFrom(ROSTER, details, null, NOW), details)
    expect(u).toHaveLength(1)
    expect(u[0]).toMatchObject({ id: 'c1', level: 51, race: 'troll' })
    expect(u[0]!.professions.map((p) => `${p.name} ${p.skill}`)).toEqual(['Tailoring 226', 'Fishing 226'])
  })
})

// ----- The whole sync, against a fake Blizzard and database -----

function fake(opts: { tokenStatus?: number; guild?: boolean } = {}) {
  const calls: string[] = []
  const rpcs: Record<string, unknown[]> = {}
  const state: SyncState = { guild: { name: 'Fantasy Force', region: 'us' }, ingame: null, characters: [{ id: 'c1', name: 'Azujin Rimetusk', level: 50, race: 'troll', professions: [] }] }
  const json = (status: number, body: unknown) => new Response(JSON.stringify(body), { status })
  const deps: BlizzardDeps = {
    db: {
      rpc: async <T,>(name: string, args: Record<string, unknown>) => {
        ;(rpcs[name] ??= []).push(args)
        if (name === 'blizzard_state') return state as T
        if (name === 'discord_hook_ok') return (args.p_secret === 'right') as T
        return null as T
      },
    },
    fetch: async (url: string) => {
      const u = new URL(url)
      calls.push(u.pathname + (u.search.includes('namespace=profile-forever-us') ? ' [forever]' : ''))
      if (u.host === 'oauth.battle.net') return opts.tokenStatus ? json(opts.tokenStatus, {}) : json(200, { access_token: 't' })
      if (u.pathname === '/data/wow/guild/fantasy-force/roster') return opts.guild === false ? json(404, {}) : json(200, { members: ROSTER })
      if (u.pathname === '/profile/wow/character/azujin-rimetusk') return json(200, azujin.character)
      if (u.pathname === '/profile/wow/character/azujin-rimetusk/professions') return json(200, PROFS)
      if (u.pathname === '/profile/wow/character/azujin-rimetusk/character-media') return json(200, azujin.media)
      return json(404, {})
    },
    clientId: 'id',
    clientSecret: 'secret',
    now: () => NOW,
    log: () => {},
  }
  return { deps, calls, rpcs }
}

describe('runSync', () => {
  it('reads the roster, then the profiles of members level 10 and up, and saves both lists', async () => {
    const f = fake()
    expect(await runSync(f.deps)).toEqual({ members: 3, detailed: 1, characters: 1 })
    expect(f.calls).toContain('/data/wow/guild/fantasy-force/roster [forever]')
    expect(f.calls).toContain('/profile/wow/character/drogath-stormhowl [forever]') // level 13: asked, Blizzard had nothing
    expect(f.calls.some((c) => c.includes('lucan'))).toBe(false) // level 7: not asked
    const saved = f.rpcs.blizzard_save![0] as { p_members: RosterMember[]; p_characters: { id: string; level: number }[] }
    expect(saved.p_members.map((m) => m.name)).toEqual(['Azujin Rimetusk', 'Drogath Stormhowl', 'Lucan Harrowgate'])
    expect(saved.p_characters).toMatchObject([{ id: 'c1', level: 51 }])
  })

  it('says plainly when the guild isn\'t found or the keys are wrong', async () => {
    await expect(runSync(fake({ guild: false }).deps)).rejects.toThrow(/no guild "Fantasy Force"/)
    await expect(runSync(fake({ tokenStatus: 401 }).deps)).rejects.toThrow(/BLIZZARD_CLIENT_ID/)
  })
})

describe('blizzardRequest', () => {
  const post = (secret: string) => new Request('https://x/blizzard-sync', { method: 'POST', headers: { 'x-hook-secret': secret }, body: '{}' })

  it('only answers the guild\'s database', async () => {
    const f = fake()
    expect((await blizzardRequest(f.deps, post('wrong'))).response.status).toBe(401)
    expect(f.rpcs.blizzard_state).toBeUndefined()
  })

  it('answers at once and records a failure for the Officers page', async () => {
    const f = fake({ tokenStatus: 401 })
    const { response, work } = await blizzardRequest(f.deps, post('right'))
    expect(response.status).toBe(202)
    await work
    expect(f.rpcs.blizzard_failed![0]).toMatchObject({ p_message: expect.stringContaining('BLIZZARD_CLIENT_SECRET') })
  })
})
