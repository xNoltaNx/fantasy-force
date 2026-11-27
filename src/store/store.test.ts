import { describe, expect, it } from 'vitest'
import type { ImportedCharacter } from '../addonFile'
import type { Character, KosKill } from '../types'
import { inOnKill, joinableKill, mergeImport, mergeProfessions, mergeRaid } from './store'
import type { Raid } from '../types'

describe('mergeRaid', () => {
  const night = (o: Partial<Raid>): Raid => ({
    key: 'Molten Core 2026-11-10', zone: 'Molten Core', started_at: '2026-11-11T03:00:00.000Z', ended_at: '2026-11-11T05:00:00.000Z',
    recorded_by: 'A', attendees: ['A', 'B'], bosses: [{ name: 'Lucifron', killed_at: '2026-11-11T03:20:00.000Z', attendees: ['A', 'B'] }],
    loot: [{ item_id: 1, name: 'Boots', quality: 4, to: 'B', at: '2026-11-11T03:21:00.000Z', boss: 'Lucifron' }], ...o,
  })

  it('joins two recordings of one night: everyone seen, every boss, loot once', () => {
    const m = mergeRaid(night({}), night({
      recorded_by: 'C', attendees: ['A', 'C'], started_at: '2026-11-11T02:50:00.000Z', ended_at: '2026-11-11T05:30:00.000Z',
      bosses: [{ name: 'Lucifron', killed_at: '2026-11-11T03:20:00.000Z', attendees: ['A', 'C'] }, { name: 'Magmadar', killed_at: '2026-11-11T03:50:00.000Z', attendees: ['A', 'C'] }],
      loot: [{ item_id: 1, name: 'Boots', quality: 4, to: 'B', at: '2026-11-11T03:21:00.000Z', boss: 'Lucifron' }, { item_id: 2, name: 'Helm', quality: 4, to: 'C', at: '2026-11-11T03:51:00.000Z', boss: 'Magmadar' }],
    }))
    expect(m.attendees).toEqual(['A', 'B', 'C'])
    expect(m.started_at).toBe('2026-11-11T02:50:00.000Z')
    expect(m.ended_at).toBe('2026-11-11T05:30:00.000Z')
    expect(m.bosses.map((b) => [b.name, b.attendees])).toEqual([['Lucifron', ['A', 'B', 'C']], ['Magmadar', ['A', 'C']]])
    expect(m.loot.map((l) => l.name)).toEqual(['Boots', 'Helm'])
  })
})

const imported = (o: Partial<ImportedCharacter>): ImportedCharacter => ({
  name: 'Grukka Stonefist', level: 60, class_id: 'warrior', race: 'orc', spec: 'Arms', role: 'dps',
  professions: [], inGuild: true, guild: 'Fantasy Force', ...o,
})
const existing = (o: Partial<Character>): Character => ({
  id: 'c1', member_id: 'm1', name: 'Grukka Stonefist', race: 'orc', class_id: 'warrior', spec: 'Protection', role: 'tank',
  is_main: true, level: 58, professions: [], note: 'raid tank', ...o,
})

describe('mergeImport', () => {
  it('updates a character by name, keeping its id, main and note, taking the game\'s level, spec and professions', () => {
    const [row] = mergeImport([existing({})], 'm1', [imported({ name: 'grukka stonefist', professions: [{ name: 'Mining', skill: 300, max: 300 }] })])
    expect(row).toMatchObject({ id: 'c1', is_main: true, note: 'raid tank', level: 60, spec: 'Arms', role: 'dps' })
    expect(row!.professions).toHaveLength(1)
  })

  it('keeps the site\'s spec and role when the game has no spec yet, unless roles were picked in game', () => {
    const [kept] = mergeImport([existing({})], 'm1', [imported({ spec: '', role: 'dps' })])
    expect(kept).toMatchObject({ spec: 'Protection', role: 'tank' })
    const [picked] = mergeImport([existing({})], 'm1', [imported({ spec: '', role: 'dps', rolePicked: true })])
    expect(picked).toMatchObject({ spec: 'Protection', role: 'dps' })
    const [fresh] = mergeImport([], 'm1', [imported({ class_id: 'priest', spec: '', role: 'dps' })])
    expect(fresh).toMatchObject({ spec: 'Discipline', role: 'dps' })
  })

  it('keeps a bear or cat pick made on the site, since the game only says Feral', () => {
    const [row] = mergeImport([existing({ class_id: 'druid', spec: 'Feral (bear)', role: 'tank' })], 'm1',
      [imported({ class_id: 'druid', spec: 'Feral (cat)', role: 'dps' })])
    expect(row).toMatchObject({ spec: 'Feral (bear)', role: 'tank' })
  })

  it('keeps recipes already on the site when the file has none for that profession', () => {
    const [row] = mergeImport([existing({ professions: [{ name: 'Mining', skill: 280, max: 300, recipes: [{ name: 'Smelt Thorium' }] }] })], 'm1',
      [imported({ professions: [{ name: 'Mining', skill: 300, max: 300 }] })])
    expect(row!.professions).toEqual([{ name: 'Mining', skill: 300, max: 300, recipes: [{ name: 'Smelt Thorium' }] }])
  })

  it('makes the first new character the main only when there is none', () => {
    expect(mergeImport([], 'm1', [imported({}), imported({ name: 'Alt' })]).map((r) => r.is_main)).toEqual([true, false])
    expect(mergeImport([existing({ name: 'Other' })], 'm1', [imported({})])[0]!.is_main).toBe(false)
  })

  it('with no main yet, picks the highest level, as the addon does', () => {
    expect(mergeImport([], 'm1', [imported({ name: 'Low', level: 20 }), imported({ name: 'High', level: 60 })])
      .map((r) => r.is_main)).toEqual([false, true])
  })

  it('takes the main chosen in game with /ff main over the site\'s', () => {
    const rows = mergeImport([existing({})], 'm1', [imported({}), imported({ name: 'Alt', main: true })])
    expect(rows.map((r) => r.is_main)).toEqual([false, true])
  })
})

describe('group kills', () => {
  const NOW = Date.parse('2026-11-14T12:00:00Z')
  const k = (id: string, minsAgo: number, killer: string, party: string[] = [], kos = 'k1'): KosKill =>
    ({ id, kos_id: kos, killer_id: killer, party, killed_at: new Date(NOW - minsAgo * 60000).toISOString(), zone: '', note: '' })

  it('offers the latest kill on a mark to join for half an hour', () => {
    const kills = [k('a', 50, 'm1'), k('b', 10, 'm2'), k('c', 1, 'm3', [], 'k2')]
    expect(joinableKill(kills, 'k1', NOW)?.id).toBe('b')
    expect(joinableKill([k('a', 31, 'm1')], 'k1', NOW)).toBeUndefined()
    expect(joinableKill([], 'k1', NOW)).toBeUndefined()
  })

  it('knows who was in on a kill', () => {
    const x = k('a', 1, 'm1', ['m2'])
    expect([inOnKill(x, 'm1'), inOnKill(x, 'm2'), inOnKill(x, 'm3'), inOnKill(x, null)]).toEqual([true, true, false, false])
  })
})

describe('mergeProfessions (the addon file over the site)', () => {
  // As the hourly Battle.net sync left Azujin: real skills, Blizzard's recipe ids.
  const site = [
    { name: 'Enchanting', skill: 251, max: 300, recipes: [{ name: 'Runed Copper Rod', recipe: 7421 }, { name: 'Enchant Bracer - Minor Health', recipe: 7418 }] },
    { name: 'Cooking', skill: 289, max: 300 },
  ]
  // WoW Forever's addon writes recipes with Wowhead ids but no skill levels.
  const file = [{ name: 'Enchanting', skill: 0, max: 0, recipes: [{ name: 'Runed Copper Rod', spell: 7421, item: 6218 }] }]

  it('keeps the skills it knew when the file has none, and every recipe and id from both sides', () => {
    const [ench, cooking] = mergeProfessions(site, file)
    expect(ench).toEqual({
      name: 'Enchanting', skill: 251, max: 300,
      recipes: [{ name: 'Enchant Bracer - Minor Health', recipe: 7418 }, { name: 'Runed Copper Rod', recipe: 7421, spell: 7421, item: 6218 }],
    })
    expect(cooking).toEqual({ name: 'Cooking', skill: 289, max: 300 }) // the file didn't name it, and knows no skills
  })

  it('takes the file\'s skills when it has them, and then drops professions it no longer lists', () => {
    expect(mergeProfessions(site, [{ name: 'Enchanting', skill: 260, max: 300 }])).toEqual([
      { name: 'Enchanting', skill: 260, max: 300, recipes: [{ name: 'Enchant Bracer - Minor Health', recipe: 7418 }, { name: 'Runed Copper Rod', recipe: 7421 }] },
    ])
  })
})
