import { afterEach, beforeEach, describe, expect, it } from 'vitest'
import type { ImportedCharacter } from '../addonFile'
import type { Character, KosKill } from '../types'
import { DemoStore } from './demo'
import { addonBugReportInput, inOnKill, joinableKill, mergeBugReports, mergeImport, mergeProfessions, mergeRaid, parsePastedBugReport } from './store'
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

describe('bug reports: merge, parse, and DemoStore', () => {
  const origDesc = Object.getOwnPropertyDescriptor(globalThis, 'localStorage')

  beforeEach(() => {
    const map = new Map<string, string>()
    const fakeStorage: Storage = {
      getItem: (k: string) => map.get(k) ?? null,
      setItem: (k: string, v: string) => { map.set(k, v) },
      removeItem: (k: string) => { map.delete(k) },
      clear: () => map.clear(),
      key: (i: number) => [...map.keys()][i] ?? null,
      get length() { return map.size },
    }
    Object.defineProperty(globalThis, 'localStorage', { value: fakeStorage, configurable: true, writable: true })
  })

  afterEach(() => {
    if (origDesc) Object.defineProperty(globalThis, 'localStorage', origDesc)
    else delete (globalThis as { localStorage?: Storage }).localStorage
  })

  it('upserts and deduplicates bug reports by id while preserving existing status', () => {
    const first = mergeBugReports([], [
      addonBugReportInput({
        id: 'r1_azujin_1',
        reported_at: '2026-12-25T10:00:00.000Z',
        reporter: 'Azujin',
        addon_version: '1.12.0',
        character_name: 'Azujin',
        character_class: 'Mage',
        character_race: 'Troll',
        voice: 'Jovial',
        zone: 'Orgrimmar',
        note: 'First report',
        payload: '## RP Bug Report - Azujin',
        from_guild: false,
      }),
      addonBugReportInput({
        id: 'r1_azujin_1',
        reported_at: '2026-12-25T10:00:00.000Z',
        reporter: 'Azujin',
        addon_version: '1.12.0',
        character_name: 'Azujin',
        character_class: 'Mage',
        character_race: 'Troll',
        voice: 'Jovial',
        zone: 'Orgrimmar',
        note: 'Duplicate in same batch',
        payload: 'dup',
        from_guild: true,
      }),
    ], 'm1', '2026-12-25T10:05:00.000Z')

    expect(first.added).toBe(1)
    expect(first.next).toHaveLength(1)
    expect(first.next[0]).toMatchObject({ id: 'r1_azujin_1', status: 'open', source: 'addon_file', note: 'First report' })

    const fixed = [{ ...first.next[0]!, status: 'fixed' as const }]
    const second = mergeBugReports(fixed, [
      { id: 'r1_azujin_1', reporter: 'Azujin', note: 'Re-uploaded', payload: 'dup', source: 'addon_file' },
      { id: 'r2_grukka_1', reported_at: '2026-12-25T12:00:00.000Z', reporter: 'Grukka', note: 'Newer report', payload: 'p2', source: 'addon_file' },
    ], 'm2', '2026-12-25T12:05:00.000Z')

    expect(second.added).toBe(1)
    expect(second.next.map((b) => [b.id, b.status])).toEqual([
      ['r2_grukka_1', 'open'],
      ['r1_azujin_1', 'fixed'],
    ])
  })

  it('parses Copy Box Markdown and freeform web submissions cleanly', () => {
    const md = [
      '## RP Bug Report - Velari (2026-12-25 18:30:00 UTC)',
      '**ID:** `r9z_velari_3` | **Addon:** `FantasyForce 1.12.0`',
      '**Note:**',
      '> Fired a solo line during a 5-man pull.',
      '',
      '### Character & Voice',
      '- **Player:** Velari-Dreamscythe (Lvl 60 Night Elf Priest, Spec: Holy) [Alliance]',
      '- **RP Voice:** Serene (`serene`) | **Accent:** light | **Channel:** say | **Rest:** 10s | **Auto-Yell:** off',
      '',
      '### Location & State',
      "- **Zone:** Stratholme - King's Square (`stratholme`)",
    ].join('\n')

    const parsed = parsePastedBugReport(md, { reporter: 'Fallback' })
    expect(parsed).toMatchObject({
      id: 'r9z_velari_3',
      reported_at: '2026-12-25T18:30:00.000Z',
      reporter: 'Velari',
      addon_version: '1.12.0',
      character_name: 'Velari',
      character_race: 'Night Elf',
      character_class: 'Priest',
      voice: 'Serene',
      zone: "Stratholme - King's Square",
      note: 'Fired a solo line during a 5-man pull.',
      source: 'web',
    })
    expect(parsed.payload).toBe(md)

    const freeform = parsePastedBugReport('Voice lines did not play in Durotar', { reporter: 'Grukka', nowIso: '2026-12-25T19:00:00.000Z' })
    expect(freeform.id).toBeUndefined()
    expect(freeform).toMatchObject({
      reporter: 'Grukka',
      note: 'Voice lines did not play in Durotar',
      payload: 'Voice lines did not play in Durotar',
      source: 'web',
    })
  })

  it('supports DemoStore upsert/dedupe, web submit, and officer status toggle', async () => {
    const s = new DemoStore()
    // Visitor cannot see guild bug reports
    expect((await s.load()).bugReports).toEqual([])

    // Officer (m1) sees seeded bug reports
    s.viewAs('m1')
    const initialCount = (await s.load()).bugReports.length
    expect(initialCount).toBeGreaterThan(0)

    // Upsert from addon file (idempotent)
    const added1 = await s.upsertBugReports([
      { id: 'r_test_1', reported_at: '2026-12-25T20:00:00.000Z', reporter: 'Azujin', addon_version: '1.12.0', zone: 'Durotar', note: 'Addon bug', payload: 'snapshot 1', source: 'addon_file' },
    ])
    const added2 = await s.upsertBugReports([
      { id: 'r_test_1', reported_at: '2026-12-25T20:00:00.000Z', reporter: 'Azujin', addon_version: '1.12.0', zone: 'Durotar', note: 'Addon bug', payload: 'snapshot 1', source: 'addon_file' },
    ])
    expect(added1).toBe(1)
    expect(added2).toBe(0)

    // Direct web submit
    const webId = await s.submitBugReport(parsePastedBugReport('Quick web bug', { reporter: 'Pip' }))
    expect(webId).toMatch(/^web_/)
    const loaded = await s.load()
    expect(loaded.bugReports).toHaveLength(initialCount + 2)
    expect(loaded.bugReports.find((b) => b.id === webId)).toMatchObject({ reporter: 'Pip', source: 'web', status: 'open' })

    // Officer toggles status: open -> fixed -> open -> dismissed
    await s.updateBugReportStatus(webId, 'fixed')
    expect((await s.load()).bugReports.find((b) => b.id === webId)?.status).toBe('fixed')
    await s.updateBugReportStatus(webId, 'open')
    expect((await s.load()).bugReports.find((b) => b.id === webId)?.status).toBe('open')
    await s.updateBugReportStatus(webId, 'dismissed')
    expect((await s.load()).bugReports.find((b) => b.id === webId)?.status).toBe('dismissed')
  })
})
