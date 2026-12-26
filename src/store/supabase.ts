import { createClient, type SupabaseClient } from '@supabase/supabase-js'
import type { Availability, BugReport, BugReportStatus, Character, Guild, GuildBank, GuildData, GuildEvent, InGameRoster, KosKill, KosMark, Member, OfficerNote, Raid, Rank, Signup, Viewer } from '../types'
import { makeWebBugReportId, mergeImport, mergeRaid, viewerFrom, type BugReportInput, type KillInput, type MemberPatch, type Store } from './store'

// The live site: Supabase holds the data, Discord signs people in, and the row rules in
// supabase/schema.sql decide who may read and change what. Nothing here is trusted for that.

export class SupabaseStore implements Store {
  mode = 'live' as const
  private db: SupabaseClient
  private url: string

  constructor(url: string, anonKey: string) {
    this.db = createClient(url, anonKey)
    this.url = url.replace(/\/$/, '')
  }

  private async ok<T>(p: PromiseLike<{ data: T; error: { message: string } | null }>): Promise<T> {
    const { data, error } = await p
    if (error) throw new Error(error.message)
    return data
  }

  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  private async rows<R>(p: PromiseLike<{ data: any[] | null; error: { message: string } | null }>): Promise<R[]> {
    return ((await this.ok(p)) ?? []) as R[]
  }

  async viewer(): Promise<Viewer | null> {
    const { data } = await this.db.auth.getSession()
    const id = data.session?.user.id
    if (!id) return null
    const [members, ranks] = await Promise.all([
      this.rows<Member>(this.db.from('members').select('*').eq('id', id)),
      this.rows<Rank>(this.db.from('ranks').select('*')),
    ])
    return viewerFrom(id, { members, ranks })
  }

  onAuthChange(cb: () => void) {
    const { data } = this.db.auth.onAuthStateChange(() => cb())
    return () => data.subscription.unsubscribe()
  }

  async signIn() {
    const redirectTo = window.location.origin + window.location.pathname
    const { error } = await this.db.auth.signInWithOAuth({ provider: 'discord', options: { redirectTo } })
    if (error) throw new Error(error.message)
  }

  async signOut() {
    await this.db.auth.signOut()
  }

  async load(): Promise<GuildData> {
    const t = <R,>(name: string) => this.rows<R>(this.db.from(name).select('*'))
    // The kill-on-sight list arrived later (supabase/discord-bot.sql adds it): the site works without it.
    const kosList = this.rows<KosMark>(this.db.from('kos').select('*').order('created_at', { ascending: false })).catch((e: Error) => {
      console.warn('Kill on sight list unavailable (run supabase/discord-bot.sql):', e.message)
      return [] as KosMark[]
    })
    const killList = this.rows<KosKill>(this.db.from('kos_kills').select('*').order('killed_at'))
      .then((rows) => rows.map((x) => ({ ...x, party: x.party ?? [] }))) // party: a database from before group kills
      .catch(() => [] as KosKill[])
    // Bug reports arrived later (supabase/bug-reports.sql adds them): the site works without them.
    const bugReportList = this.rows<BugReport>(this.db.from('bug_reports').select('*').order('created_at', { ascending: false })).catch((e: Error) => {
      console.warn('Bug reports unavailable (run supabase/bug-reports.sql):', e.message)
      return [] as BugReport[]
    })
    const [guilds, ranks, members, characters, availability, events, signups, officerNotes, inGame, bank, raids, kos, kosKills, bugReports] = await Promise.all([
      t<Guild>('guild'), t<Rank>('ranks'), t<Member>('members'), t<Character>('characters'), t<Availability>('availability'),
      t<GuildEvent>('events'), t<Signup>('signups'), t<OfficerNote>('officer_notes'), t<InGameRoster>('ingame_roster'),
      t<GuildBank>('guild_bank'), t<Raid>('raids'), kosList, killList, bugReportList,
    ])
    if (!guilds[0]) throw new Error('The guild table is empty: run supabase/schema.sql in your Supabase project.')
    return { guild: guilds[0], ranks, members, characters, availability, events, signups, officerNotes, inGame: inGame[0] ?? null, bank: bank[0] ?? null, raids, kos, kosKills, bugReports }
  }

  async updateMember(memberId: string, patch: MemberPatch) {
    // Ask for the row back: the database's rules can quietly change nothing (or keep a rank), and then we say so.
    const rows = await this.ok(this.db.from('members').update(patch).eq('id', memberId).select('id, rank_id'))
    const row = (rows as { id: string; rank_id: number | null }[] | null)?.[0]
    if (!row) throw new Error("That change wasn't saved: the database didn't let you edit this member. Try signing out and back in.")
    if ('rank_id' in patch && row.rank_id !== patch.rank_id) {
      throw new Error("The rank wasn't changed: the database kept the old one. Only officers can change ranks, and nobody their own.")
    }
  }

  async removeMember(memberId: string) {
    await this.ok(this.db.rpc('remove_member', { target: memberId }))
  }

  async saveCharacter(c: Parameters<Store['saveCharacter']>[0]) {
    if (c.is_main) await this.ok(this.db.from('characters').update({ is_main: false }).eq('member_id', c.member_id))
    await this.ok(this.db.from('characters').upsert(c))
  }

  async deleteCharacter(id: string) {
    await this.ok(this.db.from('characters').delete().eq('id', id))
  }

  async setMain(memberId: string, characterId: string) {
    await this.ok(this.db.from('characters').update({ is_main: false }).eq('member_id', memberId))
    await this.ok(this.db.from('characters').update({ is_main: true }).eq('id', characterId))
  }

  async saveAvailability(memberId: string, slots: number[]) {
    await this.ok(this.db.from('availability').upsert({ member_id: memberId, slots }))
  }

  async saveEvent(e: Parameters<Store['saveEvent']>[0]) {
    await this.ok(this.db.from('events').upsert(e))
  }

  async deleteEvent(id: string) {
    await this.ok(this.db.from('events').delete().eq('id', id))
  }

  async saveSignup(s: Parameters<Store['saveSignup']>[0]) {
    await this.ok(this.db.from('signups').upsert(s))
  }

  async deleteSignup(eventId: string, memberId: string) {
    await this.ok(this.db.from('signups').delete().eq('event_id', eventId).eq('member_id', memberId))
  }

  async importCharacters(memberId: string, chars: Parameters<Store['importCharacters']>[1]) {
    const existing = await this.rows<Character>(this.db.from('characters').select('*').eq('member_id', memberId))
    const rows = mergeImport(existing, memberId, chars)
    const fresh = rows.filter((r) => !r.id)
    const known = rows.filter((r) => r.id)
    // A main chosen in game replaces the site's, even one on a character this file doesn't have.
    if (rows.some((r) => r.is_main) && existing.some((e) => e.is_main && !rows.some((r) => r.id === e.id && r.is_main))) {
      await this.ok(this.db.from('characters').update({ is_main: false }).eq('member_id', memberId))
    }
    if (known.length) await this.ok(this.db.from('characters').upsert(known))
    if (fresh.length) await this.ok(this.db.from('characters').insert(fresh))
  }

  async saveInGameRoster(r: Parameters<Store['saveInGameRoster']>[0]) {
    await this.ok(this.db.from('ingame_roster').upsert({ id: 1, ...r }))
  }

  async linkBattleNet() {
    const { data, error } = await this.db.rpc('bnet_link_start')
    if (error) throw new Error(error.message)
    window.location.href = `${this.url}/functions/v1/bnet-link?start=${encodeURIComponent(String(data))}`
  }

  async syncBattleNet() {
    await this.ok(this.db.rpc('blizzard_sync_now'))
  }

  async saveBank(b: Parameters<Store['saveBank']>[0]) {
    await this.ok(this.db.from('guild_bank').upsert({ id: 1, ...b }))
  }

  async importRaids(raids: Parameters<Store['importRaids']>[0]) {
    if (!raids.length) return
    const have = await this.rows<Raid>(this.db.from('raids').select('*').in('key', raids.map((r) => r.key)))
    const rows = raids.map((r) => {
      const old = have.find((x) => x.key === r.key)
      return old ? mergeRaid(old, r) : r
    })
    await this.ok(this.db.from('raids').upsert(rows))
  }

  async saveKos(k: Parameters<Store['saveKos']>[0]) {
    const { id, ...row } = k
    try {
      if (id) await this.ok(this.db.from('kos').update(row).eq('id', id))
      // no bounty, no bounty column sent: marking still works on a database from before contracts
      else {
        const { bounty, ...rest } = row
        await this.ok(this.db.from('kos').insert(bounty ? row : rest))
      }
    } catch (e) {
      // kos_one_active_mark: one active mark per name
      if (e instanceof Error && /kos_one_active_mark/.test(e.message)) throw new Error(`${row.name.trim()} is already kill on sight.`)
      throw e
    }
  }

  async clearKos(id: string) {
    // The database stamps who cleared it and when (public.kos_stamp).
    await this.ok(this.db.from('kos').update({ cleared_at: new Date().toISOString() }).eq('id', id))
  }

  async deleteKos(id: string) {
    await this.ok(this.db.from('kos').delete().eq('id', id))
  }

  async logKill(kosId: string, k: KillInput) {
    try {
      await this.ok(this.db.from('kos_kills').insert({ kos_id: kosId, zone: k.zone, note: k.note, ...(k.party.length ? { party: k.party } : {}) }))
    } catch (e) {
      // public.kos_kill_stamp's refusals
      if (e instanceof Error && /kos_kill_too_soon/.test(e.message)) throw new Error('A kill on them was logged a moment ago: join that one instead.')
      if (e instanceof Error && /kos_kill_not_wanted/.test(e.message)) throw new Error("They're no longer kill on sight.")
      throw e
    }
  }

  async deleteKill(id: string) {
    await this.ok(this.db.from('kos_kills').delete().eq('id', id))
  }

  async joinKill(id: string, party: string[]) {
    const { error } = await this.db.rpc('kos_join_kill', { p_kill: id, p_party: party })
    if (error) throw new Error(/kos_kill_too_late/.test(error.message) ? 'That kill is too long ago to join.' : /kos_kill_gone/.test(error.message) ? 'That kill was taken back.' : error.message)
  }

  async leaveKill(id: string) {
    const { error } = await this.db.rpc('kos_leave_kill', { p_kill: id })
    if (error) throw new Error(error.message)
  }

  async saveOfficerNote(memberId: string, note: string) {
    if (note.trim()) await this.ok(this.db.from('officer_notes').upsert({ member_id: memberId, note }))
    else await this.ok(this.db.from('officer_notes').delete().eq('member_id', memberId))
  }

  async saveRank(r: Parameters<Store['saveRank']>[0]) {
    await this.ok(this.db.from('ranks').upsert(r))
  }

  async deleteRank(id: number) {
    await this.ok(this.db.from('ranks').delete().eq('id', id))
  }

  async updateGuild(g: GuildData['guild']) {
    await this.ok(this.db.from('guild').update(g).eq('id', 1))
  }

  private bugRow(r: BugReportInput, id: string, defaultSource: 'addon_file' | 'web') {
    return {
      id,
      reported_at: r.reported_at ?? null,
      reporter: r.reporter.trim() || 'Unknown',
      addon_version: r.addon_version ?? null,
      character_name: r.character_name ?? null,
      character_class: r.character_class ?? null,
      character_race: r.character_race ?? null,
      voice: r.voice ?? null,
      zone: r.zone ?? null,
      note: r.note.trim(),
      payload: r.payload,
      source: r.source ?? defaultSource,
    }
  }

  private isMissingBugReportsTable(err: { code?: string; message: string }): boolean {
    return err.code === '42P01' || err.code === 'PGRST205' || /bug_reports/i.test(err.message) && /does not exist|not find the table|schema cache/i.test(err.message)
  }

  async upsertBugReports(reports: BugReportInput[]): Promise<number> {
    const byId = new Map<string, ReturnType<SupabaseStore['bugRow']>>()
    for (const r of reports) {
      const id = r.id?.trim()
      if (!id || byId.has(id)) continue
      byId.set(id, this.bugRow(r, id, 'addon_file'))
    }
    const rows = [...byId.values()]
    if (!rows.length) return 0
    const { data, error } = await this.db
      .from('bug_reports')
      .upsert(rows, { onConflict: 'id', ignoreDuplicates: true })
      .select('id')
    if (error) {
      if (this.isMissingBugReportsTable(error)) {
        console.warn('Bug reports unavailable (run supabase/bug-reports.sql):', error.message)
        return 0
      }
      throw new Error(error.message)
    }
    return Array.isArray(data) ? data.length : 0
  }

  async submitBugReport(report: BugReportInput): Promise<string> {
    const id = report.id?.trim() || makeWebBugReportId()
    const row = this.bugRow(report, id, 'web')
    const { error } = await this.db
      .from('bug_reports')
      .upsert([row], { onConflict: 'id', ignoreDuplicates: true })
    if (error) {
      if (this.isMissingBugReportsTable(error)) {
        throw new Error("Bug reports aren't set up in the database yet (run supabase/bug-reports.sql).")
      }
      throw new Error(error.message)
    }
    return id
  }

  async updateBugReportStatus(id: string, status: BugReportStatus): Promise<void> {
    const rows = await this.ok(this.db.from('bug_reports').update({ status }).eq('id', id).select('id'))
    if (!Array.isArray(rows) || !rows.length) {
      throw new Error("That status wasn't saved: only officers can update bug reports.")
    }
  }
}
