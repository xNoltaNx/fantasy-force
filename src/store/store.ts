import type { AddonBugReport, ImportedCharacter } from '../addonFile'
import { classById } from '../wow'
import type { BugReport, BugReportSource, BugReportStatus, Character, Guild, GuildBank, GuildData, GuildEvent, InGameRoster, KosKill, KosMark, Member, Profession, Raid, Rank, Signup, Viewer } from '../types'

const union = (a: string[], b: string[]) => [...new Set([...a, ...b])]

/** Two recordings of the same raid night (two officers' addons) joined: everyone seen, every boss, each drop once. */
export function mergeRaid(a: Raid, b: Raid): Raid {
  const bosses = [...a.bosses]
  for (const x of b.bosses) {
    const same = bosses.findIndex((y) => y.name === x.name)
    if (same >= 0) bosses[same] = { ...bosses[same]!, attendees: union(bosses[same]!.attendees, x.attendees) }
    else bosses.push(x)
  }
  const lootKey = (l: Raid['loot'][number]) => `${l.item_id}|${l.name}|${l.to}|${l.at.slice(0, 16)}`
  const seen = new Set(a.loot.map(lootKey))
  return {
    ...a,
    started_at: a.started_at < b.started_at ? a.started_at : b.started_at,
    ended_at: a.ended_at > b.ended_at ? a.ended_at : b.ended_at,
    attendees: union(a.attendees, b.attendees),
    bosses: bosses.sort((x, y) => x.killed_at.localeCompare(y.killed_at)),
    loot: [...a.loot, ...b.loot.filter((l) => !seen.has(lootKey(l)))].sort((x, y) => x.at.localeCompare(y.at)),
  }
}

/** The rows an import writes: existing characters (by name, any case) updated, new ones added. */
export function mergeImport(existing: Character[], memberId: string, chars: ImportedCharacter[]): CharacterInput[] {
  // The main: one chosen in game with /ff main wins; else the site's stays; else the highest level, as the addon picks.
  const chosen = chars.find((c) => c.main)
  const hasMain = existing.some((c) => c.is_main)
  const highest = chars.reduce((best, c, i) => ((c.level ?? 0) > (chars[best]?.level ?? 0) ? i : best), 0)
  return chars.map((c, i) => {
    const old = existing.find((e) => e.name.toLowerCase() === c.name.toLowerCase())
    // The game can't tell a bear from a cat Druid: a Feral pick made on the site stays.
    const keep = !!old && old.class_id === c.class_id && /^Feral/.test(old.spec) && /^Feral/.test(c.spec)
    return {
      ...(old ? { id: old.id } : {}),
      member_id: memberId,
      name: c.name,
      race: c.race || old?.race || '',
      class_id: c.class_id,
      // No spec in the file (no talents yet): the site's stays, or the class's first for a new character.
      spec: keep ? old!.spec : c.spec || old?.spec || classById(c.class_id)?.specs[0]?.name || '',
      role: keep ? old!.role : c.spec || c.rolePicked || !old ? c.role : old.role,
      is_main: chosen ? c === chosen : old ? old.is_main : !hasMain && i === highest,
      level: c.level,
      professions: mergeProfessions(old?.professions ?? [], c.professions),
      note: old?.note ?? '',
    }
  })
}

/**
 * The addon file's professions over the site's (which may have come from the hourly Battle.net sync).
 * - Skill: WoW Forever's addon can't read skill levels (it writes recipes only, so skill and max arrive as 0):
 *   then the site's stay.
 * - Recipes only refresh when a profession window is opened in game, and Battle.net knows some the file doesn't:
 *   the file's and the site's together, by name, keeping every id either side had (Wowhead's and Blizzard's).
 * - A profession the file doesn't name stays when the file knows no skills at all (it can't say it was dropped).
 */
export function mergeProfessions(before: Profession[], file: Profession[]): Profession[] {
  const skillsKnown = file.some((p) => p.skill > 0 || p.max > 0)
  const merged = file.map((p) => {
    const was = before.find((x) => x.name.toLowerCase() === p.name.toLowerCase())
    if (!was) return p
    const unknown = p.skill === 0 && p.max === 0
    const byName = new Map((was.recipes ?? []).map((r) => [r.name.toLowerCase(), r]))
    for (const r of p.recipes ?? []) byName.set(r.name.toLowerCase(), { ...byName.get(r.name.toLowerCase()), ...r })
    const recipes = [...byName.values()].sort((a, b) => a.name.localeCompare(b.name))
    return {
      name: p.name,
      skill: unknown ? was.skill : p.skill,
      max: unknown ? was.max : p.max,
      ...(recipes.length ? { recipes } : {}),
    }
  })
  const kept = skillsKnown ? [] : before.filter((b) => !file.some((p) => p.name.toLowerCase() === b.name.toLowerCase()))
  return [...merged, ...kept]
}

export type CharacterInput = Omit<Character, 'id'> & { id?: string }
export type EventInput = Omit<GuildEvent, 'id' | 'created_by'> & { id?: string }
/** What a member types for a kill-on-sight mark; who and when are the store's. */
export type KosInput = Pick<KosMark, 'name' | 'level' | 'race' | 'class_id' | 'guild' | 'zone' | 'reason' | 'danger' | 'bounty'> & { id?: string }
/** A kill as a member logs it: where, anything worth saying, and who else was in on it (member ids). */
export type KillInput = { zone: string; note: string; party: string[] }

/** Within this long of a kill, guildmates may join it rather than log their own (public.kos_join_kill). */
export const JOIN_MINUTES = 30

/** The latest kill on a mark, if it's recent enough to join. */
export function joinableKill(kills: KosKill[], kosId: string, nowMs = Date.now()): KosKill | undefined {
  const last = kills.filter((x) => x.kos_id === kosId).reduce<KosKill | undefined>((a, x) => (!a || x.killed_at > a.killed_at ? x : a), undefined)
  return last && nowMs - Date.parse(last.killed_at) < JOIN_MINUTES * 60000 ? last : undefined
}

export const inOnKill = (x: KosKill, memberId: string | null | undefined) => !!memberId && (x.killer_id === memberId || x.party.includes(memberId))

/** The same name, however it's typed: "itz  shifty" is Itz Shifty. */
export const kosKey = (name: string) => name.trim().replace(/\s+/g, ' ').toLowerCase()

/** The active mark on that name, if there is one (one per name; cleared ones are history). */
export function activeKos(marks: KosMark[], name: string): KosMark | undefined {
  const key = kosKey(name)
  return marks.find((m) => !m.cleared_at && kosKey(m.name) === key)
}

export type MemberPatch = Partial<Pick<Member, 'display_name' | 'timezone' | 'about' | 'rank_id' | 'joined_at'>>

/** What a member or FantasyForce.lua supplies for a bug report; status and audit columns are the store's. */
export interface BugReportInput {
  id?: string
  reported_at?: string | null
  reporter: string
  addon_version?: string | null
  character_name?: string | null
  character_class?: string | null
  character_race?: string | null
  voice?: string | null
  zone?: string | null
  note: string
  payload: string
  source?: BugReportSource
}

export function addonBugReportInput(r: AddonBugReport): BugReportInput {
  return {
    id: r.id,
    reported_at: r.reported_at || null,
    reporter: r.reporter || 'Unknown',
    addon_version: r.addon_version || null,
    character_name: r.character_name || null,
    character_class: r.character_class || null,
    character_race: r.character_race || null,
    voice: r.voice || null,
    zone: r.zone || null,
    note: r.note,
    payload: r.payload,
    source: 'addon_file',
  }
}

export function makeWebBugReportId(nowMs = Date.now()): string {
  const rand = Math.random().toString(36).slice(2, 6)
  return `web_${nowMs.toString(36)}_${rand}`
}

/** Parses text pasted from the in-game Copy Box (or freeform text) into a BugReportInput. */
export function parsePastedBugReport(raw: string, opts?: { reporter?: string; note?: string; nowIso?: string }): BugReportInput {
  const text = raw.replace(/\r\n?/g, '\n').trim()
  const nowIso = opts?.nowIso ?? new Date().toISOString()
  const header = /^##\s+RP Bug Report\s*-\s*(.+?)\s*\(([^)]+)\)/m.exec(text)
  const idMatch = /\*\*ID:\*\*\s*`([^`]+)`/.exec(text)
  const verMatch = /\*\*Addon:\*\*\s*`FantasyForce\s+([^`]+)`/.exec(text)
  const playerMatch = /-\s*\*\*Player:\*\*\s*([^\n(]+?)\s*\(Lvl\s+\d+\s+([^,\n]+),\s*Spec:/.exec(text)
  const voiceMatch = /-\s*\*\*RP Voice:\*\*\s*([^|(\n]+?)(?:\s*\(`([^`]+)`\))?\s*(?:\||$)/m.exec(text)
  const zoneMatch = /-\s*\*\*Zone:\*\*\s*([^\n`]+?)(?:\s*\(`[^`]+`\))?\s*$/m.exec(text)

  let parsedNote = ''
  const noteBlock = /\*\*Note:\*\*\n((?:>.*\n?)+)/.exec(text)
  if (noteBlock) {
    const cleaned = noteBlock[1]!
      .split('\n')
      .map((l) => l.replace(/^>\s?/, ''))
      .join('\n')
      .trim()
    if (cleaned && cleaned !== '(No note provided)') parsedNote = cleaned
  }

  let reportedAt: string = nowIso
  if (header?.[2]) {
    const rawTime = header[2].trim()
    const utcMatch = /^(\d{4}-\d{2}-\d{2})\s+(\d{2}:\d{2}:\d{2})\s+UTC$/.exec(rawTime)
    reportedAt = utcMatch ? `${utcMatch[1]}T${utcMatch[2]}.000Z` : rawTime
  }

  let characterName = playerMatch?.[1]?.trim().replace(/-.*$/, '').trim() ?? ''
  let characterRace = ''
  let characterClass = ''
  if (playerMatch?.[2]) {
    const rc = playerMatch[2].trim()
    const clsMatch = /(Death Knight|Demon Hunter|[A-Za-z]+|\?)$/.exec(rc)
    if (clsMatch) {
      characterClass = clsMatch[1] === '?' ? '' : clsMatch[1]!
      const racePart = rc.slice(0, rc.length - clsMatch[0].length).trim()
      characterRace = racePart === '?' ? '' : racePart
    }
  }

  const reporter = header?.[1]?.trim() || characterName || opts?.reporter?.trim() || 'Guild member'
  if (!characterName) characterName = reporter
  const extraNote = opts?.note?.trim() ?? ''
  const note = parsedNote
    ? (extraNote && extraNote !== parsedNote ? `${extraNote}\n${parsedNote}` : parsedNote)
    : (extraNote || (!header ? text.split('\n')[0]!.slice(0, 200) : ''))

  return {
    ...(idMatch?.[1]?.trim() ? { id: idMatch[1].trim() } : {}),
    reported_at: reportedAt,
    reporter,
    addon_version: verMatch?.[1]?.trim() || null,
    character_name: characterName || null,
    character_class: characterClass || null,
    character_race: characterRace || null,
    voice: voiceMatch?.[1]?.trim() || voiceMatch?.[2]?.trim() || null,
    zone: zoneMatch?.[1]?.trim() || null,
    note,
    payload: text,
    source: 'web',
  }
}

const bugSortKey = (b: Pick<BugReport, 'reported_at' | 'created_at'>) => {
  const t = Date.parse(b.reported_at ?? '') || Date.parse(b.created_at) || 0
  return Number.isFinite(t) ? t : 0
}

/** Idempotently merges incoming bug reports by id: existing rows (and their officer status) stay untouched. */
export function mergeBugReports(
  existing: BugReport[],
  incoming: BugReportInput[],
  submittedBy: string | null,
  nowIso = new Date().toISOString(),
): { next: BugReport[]; added: number } {
  const seen = new Set(existing.map((b) => b.id))
  const addedRows: BugReport[] = []
  for (const r of incoming) {
    const id = r.id?.trim() || makeWebBugReportId()
    if (seen.has(id)) continue
    seen.add(id)
    addedRows.push({
      id,
      reported_at: r.reported_at ?? nowIso,
      reporter: r.reporter.trim() || 'Unknown',
      addon_version: r.addon_version ?? null,
      character_name: r.character_name ?? null,
      character_class: r.character_class ?? null,
      character_race: r.character_race ?? null,
      voice: r.voice ?? null,
      zone: r.zone ?? null,
      note: r.note.trim(),
      payload: r.payload,
      source: r.source ?? 'addon_file',
      status: 'open',
      submitted_by: submittedBy,
      created_at: nowIso,
      updated_at: nowIso,
    })
  }
  const next = [...addedRows, ...existing].sort((a, b) => bugSortKey(b) - bugSortKey(a) || b.created_at.localeCompare(a.created_at))
  return { next, added: addedRows.length }
}

/** One data layer, two backends: the demo (this browser's storage) and the live Supabase one. */
export interface Store {
  mode: 'demo' | 'live'
  viewer(): Promise<Viewer | null>
  onAuthChange(cb: () => void): () => void
  signIn(): Promise<void>
  signOut(): Promise<void>
  load(): Promise<GuildData>

  updateMember(memberId: string, patch: MemberPatch): Promise<void>
  removeMember(memberId: string): Promise<void>
  saveCharacter(c: CharacterInput): Promise<void>
  deleteCharacter(id: string): Promise<void>
  setMain(memberId: string, characterId: string): Promise<void>
  saveAvailability(memberId: string, slots: number[]): Promise<void>

  saveEvent(e: EventInput): Promise<void>
  deleteEvent(id: string): Promise<void>
  saveSignup(s: Signup): Promise<void>
  deleteSignup(eventId: string, memberId: string): Promise<void>

  /** Add or update a member's characters from the addon's file, matched by name; their main stays their main. */
  importCharacters(memberId: string, chars: ImportedCharacter[]): Promise<void>
  saveInGameRoster(r: InGameRoster): Promise<void>
  /** Ask the hourly Battle.net sync to run now (officers; at most once a minute). */
  syncBattleNet(): Promise<void>
  /** Off to Blizzard's login, to prove which characters are the viewer's (they come back to #/me). */
  linkBattleNet(): Promise<void>
  saveBank(b: GuildBank): Promise<void>
  /** Add raids from the addon; a night already on the site is joined with the new recording (mergeRaid). */
  importRaids(raids: Raid[]): Promise<void>

  /** Mark an enemy player kill on sight (or change a mark); the live site broadcasts it to Discord. */
  saveKos(k: KosInput): Promise<void>
  /** No longer kill on sight: the mark stays, greyed, and so does its Discord post. */
  clearKos(id: string): Promise<void>
  deleteKos(id: string): Promise<void>
  /** A kill of someone kill on sight, by the viewer: counted on the mark, and announced to its contract's filer. */
  logKill(kosId: string, k: KillInput): Promise<void>
  /** Take a kill back (its killer, or an officer). */
  deleteKill(id: string): Promise<void>
  /** In on someone else's kill: the viewer joins it, with anyone else who was there. */
  joinKill(id: string, party: string[]): Promise<void>
  /** Not in on it after all. */
  leaveKill(id: string): Promise<void>

  saveOfficerNote(memberId: string, note: string): Promise<void>
  saveRank(r: Omit<Rank, 'id'> & { id?: number }): Promise<void>
  deleteRank(id: number): Promise<void>
  updateGuild(g: Guild): Promise<void>

  /** Upsert RP bug reports from FantasyForce.lua (idempotent by id; returns count of newly added reports). */
  upsertBugReports(reports: BugReportInput[]): Promise<number>
  /** Submit a single bug report directly from the website paste form (returns the saved report id). */
  submitBugReport(report: BugReportInput): Promise<string>
  /** Officers update a bug report's status (open, fixed, dismissed). */
  updateBugReportStatus(id: string, status: BugReportStatus): Promise<void>
}

export function viewerFrom(id: string, data: Pick<GuildData, 'members' | 'ranks'>): Viewer {
  const member = data.members.find((m) => m.id === id) ?? null
  const rank = data.ranks.find((r) => r.id === member?.rank_id)
  return { id, member, isOfficer: !!rank?.is_officer, isApproved: !!rank }
}
