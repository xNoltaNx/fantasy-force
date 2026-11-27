import { describe, expect, it } from 'vitest'
import type { ApiRosterMember, SyncState } from './blizzard.ts'
import { backToSite, guildCharacters, linkRequest, type LinkDeps } from './bnetLink.ts'

const SITE = 'https://xnoltanx.github.io/fantasy-force/'
const SELF = 'https://proj.supabase.co/functions/v1/bnet-link'
const STATE = 'ab'.repeat(32)

const rosterMember = (id: number, name: string, surname: string, rank: number): ApiRosterMember => ({
  character: { id, name, surname, level: 20, playable_class: { id: 8 }, playable_race: { id: 8 } }, rank,
})
const ROSTER = [rosterMember(7670414, 'Azujin', 'Rimetusk', 0), rosterMember(698608, 'Drogath', 'Stormhowl', 4)]
// Shaped like /profile/user/wow?namespace=profile-forever-us for a logged-in player.
const PROFILE = {
  wow_accounts: [{
    characters: [
      { id: 7670414, name: 'Azujin', surname: 'Rimetusk', level: 51, playable_class: { id: 8 }, playable_race: { id: 8 } },
      { id: 75801710, name: 'Seraphine', surname: 'Mortaine', level: 13, playable_class: { id: 4 }, playable_race: { id: 5 } }, // not in the guild
    ],
  }],
}

describe('guildCharacters', () => {
  it('keeps the player\'s characters that are in the guild, with their in-game rank', () => {
    expect(guildCharacters(PROFILE, ROSTER)).toEqual([
      { bnet_id: 7670414, name: 'Azujin Rimetusk', level: 51, class_id: 'mage', race: 'troll', rank_index: 0 },
    ])
  })
})

describe('backToSite', () => {
  it('goes to My characters with the outcome in the query', () => {
    expect(backToSite(SITE, 'linked', 2).headers.get('Location')).toBe(`${SITE}?bnet=linked&n=2#/me`)
  })
})

function fake(opts: { finish?: { ok: boolean }; tokenOk?: boolean } = {}) {
  const rpcs: Record<string, Record<string, unknown>[]> = {}
  const fetched: string[] = []
  const json = (status: number, body: unknown) => new Response(JSON.stringify(body), { status })
  const state: SyncState = { guild: { name: 'Fantasy Force', region: 'us' }, ingame: null, characters: [] }
  const deps: LinkDeps = {
    db: {
      rpc: async <T,>(name: string, args: Record<string, unknown>) => {
        ;(rpcs[name] ??= []).push(args)
        if (name === 'blizzard_state') return state as T
        if (name === 'bnet_link_finish') return (opts.finish ?? { ok: true }) as T
        return null as T
      },
    },
    fetch: async (url: string, init?: RequestInit) => {
      const u = new URL(url)
      fetched.push(`${u.pathname} ${String(init?.body ?? '')}`)
      if (u.pathname === '/token') {
        if (String(init?.body).includes('authorization_code')) return opts.tokenOk === false ? json(400, {}) : json(200, { access_token: 'user' })
        return json(200, { access_token: 'app' })
      }
      if (u.pathname === '/profile/user/wow') return json(200, PROFILE)
      if (u.pathname.endsWith('/roster')) return json(200, { members: ROSTER })
      return json(404, {})
    },
    clientId: 'cid', clientSecret: 'secret', now: () => 0, log: () => {},
    selfUrl: SELF, siteUrl: SITE,
  }
  return { deps, rpcs, fetched }
}

const get = (q: string) => new Request(`${SELF}?${q}`)
const where = async (p: Promise<{ response: Response }>) => (await p).response.headers.get('Location') ?? ''

describe('linkRequest', () => {
  it('sends the site\'s member on to Blizzard\'s login with the state', async () => {
    const loc = new URL(await where(linkRequest(fake().deps, get(`start=${STATE}`))))
    expect(loc.origin + loc.pathname).toBe('https://oauth.battle.net/authorize')
    expect(Object.fromEntries(loc.searchParams)).toEqual({ client_id: 'cid', scope: 'wow.profile', state: STATE, redirect_uri: SELF, response_type: 'code' })
  })

  it('refuses a made-up state', async () => {
    expect((await linkRequest(fake().deps, get('start=<script>'))).response.status).toBe(400)
  })

  it('back from Blizzard: keeps the guild characters for the state\'s member, then syncs', async () => {
    const f = fake()
    const { response, work } = await linkRequest(f.deps, get(`code=c0de&state=${STATE}`))
    expect(response.headers.get('Location')).toBe(`${SITE}?bnet=linked&n=1#/me`)
    expect(f.rpcs.bnet_link_finish).toEqual([{ p_state: STATE, p_characters: [expect.objectContaining({ bnet_id: 7670414, name: 'Azujin Rimetusk' })] }])
    expect(f.fetched.some((x) => x.includes('redirect_uri=' + encodeURIComponent(SELF)))).toBe(true)
    await work
    expect(f.rpcs.blizzard_save).toHaveLength(1)
  })

  it('says so when the login was cancelled, took too long, or failed', async () => {
    expect(await where(linkRequest(fake().deps, get('error=access_denied')))).toContain('bnet=cancelled')
    expect(await where(linkRequest(fake({ finish: { ok: false } }).deps, get(`code=c&state=${STATE}`)))).toContain('bnet=expired')
    expect(await where(linkRequest(fake({ tokenOk: false }).deps, get(`code=c&state=${STATE}`)))).toContain('bnet=error')
  })
})
