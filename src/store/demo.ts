import type { BugReportStatus, GuildData, Viewer } from '../types'
import { seedData } from './seed'
import { activeKos, JOIN_MINUTES, makeWebBugReportId, mergeBugReports, mergeImport, mergeRaid, viewerFrom, type BugReportInput, type KillInput, type Store } from './store'

// The demo: an example guild kept in this browser's storage. "Viewing as" picks who you are, so every
// view (visitor, member, officer, someone waiting for approval) can be tried without Supabase. It hides
// what Supabase's row rules would hide, so the demo shows what each person really sees.

const DATA_KEY = 'guild-roster-demo-forever-3'
const VIEWER_KEY = 'guild-roster-demo-viewer'

export class DemoStore implements Store {
  mode = 'demo' as const
  private listeners = new Set<() => void>()

  private read(): GuildData {
    const raw = localStorage.getItem(DATA_KEY)
    if (raw) {
      const d = JSON.parse(raw) as GuildData
      d.kos ??= seedData().kos // a demo saved before the kill-on-sight list
      if (!d.kosKills) { // or before contracts
        const seed = seedData()
        d.kosKills = seed.kosKills.filter((x) => d.kos.some((k) => k.id === x.kos_id))
        for (const k of d.kos) k.bounty ??= seed.kos.find((s) => s.id === k.id)?.bounty ?? 0
      }
      for (const x of d.kosKills) x.party ??= [] // or before group kills
      d.bugReports ??= seedData().bugReports // or before RP bug reports
      return d
    }
    const fresh = seedData()
    this.write(fresh)
    return fresh
  }

  private write(d: GuildData) {
    localStorage.setItem(DATA_KEY, JSON.stringify(d))
  }

  private change(fn: (d: GuildData) => void) {
    const d = this.read()
    fn(d)
    this.write(d)
  }

  private me(): string | null {
    return localStorage.getItem(VIEWER_KEY)
  }

  viewAs(memberId: string | null) {
    if (memberId) localStorage.setItem(VIEWER_KEY, memberId)
    else localStorage.removeItem(VIEWER_KEY)
    this.listeners.forEach((l) => l())
  }

  reset() {
    localStorage.removeItem(DATA_KEY)
    this.listeners.forEach((l) => l())
  }

  allMembers() {
    const d = this.read()
    return { members: d.members, ranks: d.ranks }
  }

  async viewer(): Promise<Viewer | null> {
    const id = this.me()
    return id ? viewerFrom(id, this.read()) : null
  }

  onAuthChange(cb: () => void) {
    this.listeners.add(cb)
    return () => void this.listeners.delete(cb)
  }

  async signIn() {
    this.viewAs('m1')
  }

  async signOut() {
    this.viewAs(null)
  }

  async load(): Promise<GuildData> {
    const d = this.read()
    const v = this.me() ? viewerFrom(this.me()!, d) : null
    if (v?.isOfficer) return d
    const visible = new Set(d.members.filter((m) => m.rank_id !== null || m.id === v?.id).map((m) => m.id))
    return {
      ...d,
      members: d.members.filter((m) => visible.has(m.id)),
      characters: d.characters.filter((c) => visible.has(c.member_id)),
      availability: d.availability.filter((a) => visible.has(a.member_id)),
      officerNotes: [],
      inGame: v?.isApproved ? d.inGame ?? null : null,
      bank: v?.isApproved ? d.bank ?? null : null,
      raids: v?.isApproved ? d.raids ?? [] : [],
      kos: v?.isApproved ? d.kos : [],
      kosKills: v?.isApproved ? d.kosKills : [],
      bugReports: v?.isApproved ? d.bugReports : [],
    }
  }

  async updateMember(memberId: string, patch: Partial<GuildData['members'][number]>) {
    this.change((d) => {
      const m = d.members.find((x) => x.id === memberId)
      if (m) Object.assign(m, patch)
    })
  }

  async removeMember(memberId: string) {
    this.change((d) => {
      d.members = d.members.filter((m) => m.id !== memberId)
      d.characters = d.characters.filter((c) => c.member_id !== memberId)
      d.availability = d.availability.filter((a) => a.member_id !== memberId)
      d.signups = d.signups.filter((s) => s.member_id !== memberId)
      d.officerNotes = d.officerNotes.filter((n) => n.member_id !== memberId)
    })
  }

  async saveCharacter(c: Parameters<Store['saveCharacter']>[0]) {
    this.change((d) => {
      const id = c.id ?? `c${Date.now()}`
      const mine = d.characters.filter((x) => x.member_id === c.member_id)
      const row = { ...c, id, is_main: c.is_main || mine.length === 0 }
      if (row.is_main) mine.forEach((x) => (x.is_main = false))
      const i = d.characters.findIndex((x) => x.id === id)
      if (i >= 0) d.characters[i] = row
      else d.characters.push(row)
    })
  }

  async deleteCharacter(id: string) {
    this.change((d) => {
      const gone = d.characters.find((c) => c.id === id)
      d.characters = d.characters.filter((c) => c.id !== id)
      d.signups = d.signups.filter((s) => s.character_id !== id)
      if (gone?.is_main) {
        const next = d.characters.find((c) => c.member_id === gone.member_id)
        if (next) next.is_main = true
      }
    })
  }

  async setMain(memberId: string, characterId: string) {
    this.change((d) => d.characters.forEach((c) => {
      if (c.member_id === memberId) c.is_main = c.id === characterId
    }))
  }

  async saveAvailability(memberId: string, slots: number[]) {
    this.change((d) => {
      d.availability = d.availability.filter((a) => a.member_id !== memberId)
      d.availability.push({ member_id: memberId, slots })
    })
  }

  async saveEvent(e: Parameters<Store['saveEvent']>[0]) {
    this.change((d) => {
      const i = d.events.findIndex((x) => x.id === e.id)
      if (i >= 0) d.events[i] = { ...d.events[i], ...e, id: d.events[i].id }
      else d.events.push({ ...e, id: `e${Date.now()}`, created_by: this.me() ?? '' })
    })
  }

  async deleteEvent(id: string) {
    this.change((d) => {
      d.events = d.events.filter((e) => e.id !== id)
      d.signups = d.signups.filter((s) => s.event_id !== id)
    })
  }

  async saveSignup(s: Parameters<Store['saveSignup']>[0]) {
    this.change((d) => {
      d.signups = d.signups.filter((x) => !(x.event_id === s.event_id && x.member_id === s.member_id))
      d.signups.push(s)
    })
  }

  async deleteSignup(eventId: string, memberId: string) {
    this.change((d) => {
      d.signups = d.signups.filter((x) => !(x.event_id === eventId && x.member_id === memberId))
    })
  }

  async importCharacters(memberId: string, chars: Parameters<Store['importCharacters']>[1]) {
    const rows = mergeImport(this.read().characters.filter((c) => c.member_id === memberId), memberId, chars)
    for (const r of rows) await this.saveCharacter(r)
  }

  async saveInGameRoster(r: Parameters<Store['saveInGameRoster']>[0]) {
    this.change((d) => (d.inGame = r))
  }

  async linkBattleNet() {
    throw new Error("The demo can't reach Battle.net: on the live site this logs you in with Blizzard.")
  }

  async syncBattleNet() {
    throw new Error("The demo can't reach Battle.net: on the live site this brings the guild in from Blizzard.")
  }

  async saveBank(b: Parameters<Store['saveBank']>[0]) {
    this.change((d) => (d.bank = b))
  }

  async importRaids(raids: Parameters<Store['importRaids']>[0]) {
    this.change((d) => {
      const all = [...(d.raids ?? [])]
      for (const r of raids) {
        const i = all.findIndex((x) => x.key === r.key)
        if (i >= 0) all[i] = mergeRaid(all[i]!, r)
        else all.push(r)
      }
      d.raids = all
    })
  }

  async saveKos(k: Parameters<Store['saveKos']>[0]) {
    this.change((d) => {
      const name = k.name.trim().replace(/\s+/g, ' ')
      const same = activeKos(d.kos, name)
      if (same && same.id !== k.id) throw new Error(`${name} is already kill on sight.`)
      const now = new Date().toISOString()
      const old = d.kos.find((x) => x.id === k.id)
      if (old) Object.assign(old, { ...k, name, id: old.id, updated_at: now })
      else d.kos.unshift({ ...k, name, id: `k${Date.now()}`, created_by: this.me(), created_at: now, updated_at: now, cleared_at: null, cleared_by: null })
    })
  }

  async clearKos(id: string) {
    this.change((d) => {
      const k = d.kos.find((x) => x.id === id)
      if (k && !k.cleared_at) Object.assign(k, { cleared_at: new Date().toISOString(), cleared_by: this.me(), updated_at: new Date().toISOString() })
    })
  }

  async deleteKos(id: string) {
    this.change((d) => {
      d.kos = d.kos.filter((x) => x.id !== id)
      d.kosKills = d.kosKills.filter((x) => x.kos_id !== id)
    })
  }

  async logKill(kosId: string, k: KillInput) {
    this.change((d) => {
      const mark = d.kos.find((x) => x.id === kosId)
      if (!mark || mark.cleared_at) throw new Error("They're no longer kill on sight.")
      const me = this.me()
      if (d.kosKills.some((x) => x.kos_id === kosId && Date.now() - Date.parse(x.killed_at) < 60000)) {
        throw new Error('A kill on them was logged a moment ago: join that one instead.')
      }
      const zone = k.zone.trim().replace(/\s+/g, ' ')
      d.kosKills.push({ id: `x${Date.now()}`, kos_id: kosId, killer_id: me, party: this.party(d, k.party, me), killed_at: new Date().toISOString(), zone, note: k.note.trim() })
      if (zone && mark.zone !== zone) Object.assign(mark, { zone, updated_at: new Date().toISOString() }) // last seen there
    })
  }

  async deleteKill(id: string) {
    this.change((d) => (d.kosKills = d.kosKills.filter((x) => x.id !== id)))
  }

  async joinKill(id: string, party: string[]) {
    this.change((d) => {
      const x = d.kosKills.find((k) => k.id === id)
      if (!x) throw new Error('That kill was taken back.')
      if (Date.now() - Date.parse(x.killed_at) > JOIN_MINUTES * 60000) throw new Error('That kill is too long ago to join.')
      x.party = this.party(d, [...x.party, this.me()!, ...party], x.killer_id)
    })
  }

  async leaveKill(id: string) {
    this.change((d) => {
      const x = d.kosKills.find((k) => k.id === id)
      if (x) x.party = x.party.filter((p) => p !== this.me())
    })
  }

  /** As public.kos_party_clean: approved members, each once, not the killer. */
  private party(d: GuildData, ids: string[], killer: string | null): string[] {
    return [...new Set(ids)].filter((p) => p && p !== killer && d.members.some((m) => m.id === p && m.rank_id !== null)).sort().slice(0, 40)
  }

  async saveOfficerNote(memberId: string, note: string) {
    this.change((d) => {
      d.officerNotes = d.officerNotes.filter((n) => n.member_id !== memberId)
      if (note.trim()) d.officerNotes.push({ member_id: memberId, note, updated_at: new Date().toISOString() })
    })
  }

  async saveRank(r: Parameters<Store['saveRank']>[0]) {
    this.change((d) => {
      if (r.id) d.ranks = d.ranks.map((x) => (x.id === r.id ? { ...x, ...r, id: x.id } : x))
      else d.ranks.push({ ...r, id: Math.max(0, ...d.ranks.map((x) => x.id)) + 1 })
    })
  }

  async deleteRank(id: number) {
    this.change((d) => {
      d.ranks = d.ranks.filter((r) => r.id !== id)
      d.members.forEach((m) => { if (m.rank_id === id) m.rank_id = null })
    })
  }

  async updateGuild(g: GuildData['guild']) {
    this.change((d) => (d.guild = g))
  }

  async upsertBugReports(reports: BugReportInput[]): Promise<number> {
    let added = 0
    this.change((d) => {
      const res = mergeBugReports(d.bugReports, reports, this.me())
      d.bugReports = res.next
      added = res.added
    })
    return added
  }

  async submitBugReport(report: BugReportInput): Promise<string> {
    const id = report.id?.trim() || makeWebBugReportId()
    this.change((d) => {
      const res = mergeBugReports(d.bugReports, [{ ...report, id, source: report.source ?? 'web' }], this.me())
      d.bugReports = res.next
    })
    return id
  }

  async updateBugReportStatus(id: string, status: BugReportStatus): Promise<void> {
    this.change((d) => {
      const row = d.bugReports.find((b) => b.id === id)
      if (row) {
        row.status = status
        row.updated_at = new Date().toISOString()
      }
    })
  }
}
