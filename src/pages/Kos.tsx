import { useCallback, useEffect, useState } from 'react'
import { gold, killsText, kosCommand, kosMessage, kosWho, threat, THREATS, type KosView } from '../../supabase/functions/_shared/message'
import { readAddonFile, type ImportedKos } from '../addonFile'
import { useApp } from '../app'
import { DiscordMark, memberName } from '../bits'
import { DiscordMessage, previewSite } from '../discordPreview'
import { SAVED_FILE_READABLE } from '../SavedFileSync'
import { allowed, recall, remember } from '../savedFile'
import { store } from '../store'
import { activeKos, inOnKill, joinableKill, type KosInput } from '../store/store'
import type { GuildData, KosKill, KosMark } from '../types'
import { classById, CLASSES, raceName, racesFor } from '../wow'

// Kill on sight: the guild's list of enemy players to attack on sight. Marking one here broadcasts it to the
// guild's Discord (supabase/functions, the kos kind); the post follows every change, and a clear greys it out.
// Each mark is a contract filed by whoever made it, with a bounty if they offer one: kills are logged here or with
// the post's button, counted on the post, and each one is announced to the filer.
// The addon keeps its own list in game: each post and card gives the /ff kos line that adds the mark there.

const SKULL = `${import.meta.env.BASE_URL}discord/kos.png`
const AVATAR = `${import.meta.env.BASE_URL}discord/logo.jpg`

// Where they were seen: the open world's zones and towns, offered as the place is typed (anything else is fine).
const ZONES = [
  'Alterac Mountains', 'Arathi Highlands', 'Ashenvale', 'Azshara', 'Badlands', 'Blackrock Mountain', 'Blasted Lands',
  'Burning Steppes', 'Darkshore', 'Desolace', 'Dun Morogh', 'Duskwood', 'Dustwallow Marsh', 'Eastern Plaguelands',
  'Elwynn Forest', 'Felwood', 'Feralas', 'Hillsbrad Foothills', 'Loch Modan', 'Moonglade', 'Mulgore', 'Orgrimmar',
  'Redridge Mountains', 'Searing Gorge', 'Silithus', 'Silverpine Forest', 'Stonetalon Mountains', 'Stranglethorn Vale',
  'Swamp of Sorrows', 'Tanaris', 'Teldrassil', 'The Barrens', 'The Barrens, Crossroads', 'The Hinterlands', "Thousand Needles",
  'Thunder Bluff', 'Tirisfal Glades', 'Un\'Goro Crater', 'Undercity', 'Western Plaguelands', 'Westfall', 'Wetlands',
  'Winterspring', 'Booty Bay', 'Gadgetzan', 'Southshore', 'Tarren Mill', 'Ratchet',
]

/** The form's state: what a member types (the level as typed). */
interface Draft {
  id?: string
  name: string
  level: string
  race: string
  class_id: string
  guild: string
  zone: string
  reason: string
  danger: 1 | 2 | 3
  bounty: string // gold a kill, as typed
}

const blank = (): Draft => ({ name: '', level: '', race: '', class_id: '', guild: '', zone: '', reason: '', danger: 2, bounty: '' })
const fromMark = (k: KosMark, keepId: boolean): Draft => ({
  ...(keepId ? { id: k.id } : {}), name: k.name, level: k.level ? String(k.level) : '', race: k.race, class_id: k.class_id,
  guild: k.guild, zone: k.zone, reason: k.reason, danger: k.danger, bounty: k.bounty ? String(k.bounty) : '',
})
const fromAddon = (k: ImportedKos): Draft => ({
  name: k.name, level: k.level ? String(k.level) : '', race: k.race, class_id: k.class_id, guild: k.guild, zone: '', reason: k.reason, danger: 2, bounty: '',
})

function ago(iso: string): string {
  const min = Math.round((Date.now() - Date.parse(iso)) / 60000)
  if (min < 1) return 'just now'
  if (min < 60) return `${min} min ago`
  const h = Math.round(min / 60)
  if (h < 48) return `${h} h ago`
  return `${Math.round(h / 24)} days ago`
}

/** Who marked or cleared a mark: their main, else their name, as the Discord post says it. */
function whoName(data: GuildData, id: string | null): string {
  if (!id) return 'Someone'
  return data.characters.find((c) => c.member_id === id && c.is_main)?.name ?? memberName(data, id)
}

const tidy = (s: string) => s.trim().replace(/\s+/g, ' ')

/** The threat as small skulls (the site's fonts have no skull of their own; Discord shows its emoji). */
function Skulls({ n, size = 14 }: { n: number; size?: number }) {
  return <span className="skull-row" aria-hidden="true">{Array.from({ length: n }, (_, i) => <img key={i} src={SKULL} alt="" width={size} height={size} />)}</span>
}

export function Kos({ pick }: { pick?: string }) {
  const { data, viewer } = useApp()
  const picked = data.kos.find((k) => k.id === pick)
  const [tab, setTab] = useState<'active' | 'cleared'>(picked?.cleared_at ? 'cleared' : 'active')
  const [form, setForm] = useState<{ draft: Draft; n: number } | null>(null)
  const [q, setQ] = useState('')
  useEffect(() => {
    if (pick) document.getElementById(`kos-${pick}`)?.scrollIntoView({ block: 'center' })
  }, [pick])

  if (!viewer?.isApproved) return <p className="muted">The kill-on-sight list is for guild members. Sign in, and once an officer approves you it's here.</p>

  const open = (draft: Draft) => {
    setForm((f) => ({ draft, n: (f?.n ?? 0) + 1 }))
    window.scrollTo({ top: 0, behavior: 'smooth' })
  }
  const active = data.kos.filter((k) => !k.cleared_at).sort((a, b) => b.danger - a.danger || b.created_at.localeCompare(a.created_at))
  const cleared = data.kos.filter((k) => k.cleared_at).sort((a, b) => b.cleared_at!.localeCompare(a.cleared_at!))
  const words = q.toLowerCase().split(/\s+/).filter(Boolean)
  const list = (tab === 'active' ? active : cleared).filter((k) => {
    const hay = [k.name, k.guild, k.zone, k.reason, kosWho(k), whoName(data, k.created_by)].join(' ').toLowerCase()
    return words.every((w) => hay.includes(w))
  })

  return (
    <section className="kos-page">
      <header className="kos-hero">
        <img className="kos-hero-skull" src={SKULL} alt="" width={96} height={96} />
        <div className="kos-hero-text">
          <h2>Kill on sight</h2>
          <p>Enemy players the guild attacks on sight. Mark one and you've filed a contract: it goes out to the guild's Discord with a skull on it, and every kill is counted and reported back to you. Put a bounty on their head if you like.</p>
        </div>
        <button className="button kos-button" onClick={() => open(blank())}><Skulls n={1} size={18} /> Mark someone</button>
      </header>

      <FromAddon onPick={(k) => open(fromAddon(k))} />
      {form && <KosForm key={form.n} draft={form.draft} done={() => setForm(null)} switchTo={open} />}

      <div className="filters">
        <div className="segmented">
          <button className={tab === 'active' ? 'on' : ''} onClick={() => setTab('active')}>Wanted ({active.length})</button>
          <button className={tab === 'cleared' ? 'on' : ''} onClick={() => setTab('cleared')}>Cleared ({cleared.length})</button>
        </div>
        <input placeholder="Search names, guilds, places, reasons" value={q} onChange={(e) => setQ(e.target.value)} aria-label="Search the list" />
      </div>
      {list.length === 0 && (
        <p className="muted">{q ? 'Nobody matches that.' : tab === 'active' ? 'Nobody is kill on sight. Peaceful times.' : 'No cleared marks yet.'}</p>
      )}
      <div className="wanted-grid">
        {list.map((k) => (
          <Wanted key={k.id} k={k} picked={k.id === pick} onEdit={() => open(fromMark(k, true))} onAgain={() => open(fromMark(k, false))} />
        ))}
      </div>
      <datalist id="kos-zones">{ZONES.map((z) => <option key={z} value={z} />)}</datalist>
    </section>
  )
}

/** Marks in the member's own addon (its remembered saved file) that aren't on the site yet: one click to broadcast. */
function FromAddon({ onPick }: { onPick: (k: ImportedKos) => void }) {
  const { data, viewer } = useApp()
  const memberId = viewer?.member?.id
  const [marks, setMarks] = useState<ImportedKos[]>([])
  const [auto, setAuto] = useState<boolean | null>(null) // null: no saved file remembered in this browser
  const read = useCallback(async () => {
    const r = memberId ? await recall(memberId) : null
    setAuto(r ? r.kosAuto !== false : null)
    // Not allowed yet: the bar at the top (SavedFileSync) asks, and says when it may be read.
    if (!r || !(await allowed(r.handle, false))) return setMarks([])
    try { setMarks(readAddonFile(await (await r.handle.getFile()).text()).kos) } catch { setMarks([]) }
  }, [memberId])
  const toggle = async (on: boolean) => {
    const r = memberId ? await recall(memberId) : null
    if (!r) return
    // Turned back on, it starts afresh: marks made while it was off stay chips below rather than all going out.
    await remember(memberId!, { ...r, kosAuto: on, ...(on ? { kosSince: Math.floor(Date.now() / 1000) } : {}) })
    setAuto(on)
  }
  useEffect(() => {
    void read()
    const again = () => void read()
    window.addEventListener(SAVED_FILE_READABLE, again)
    return () => window.removeEventListener(SAVED_FILE_READABLE, again)
  }, [read])

  const fresh = marks.filter((m) => !activeKos(data.kos, m.name)).slice(0, 12)
  const autoLine = auto !== null && (
    <label className="kos-auto">
      <input type="checkbox" checked={auto} onChange={(e) => void toggle(e.target.checked)} />
      <span>Send marks I make in game to Discord by themselves <span className="muted small">(after a /reload or logging out, while the site is open)</span></span>
    </label>
  )
  if (!fresh.length) return autoLine || null
  return (
    <div className="card kos-addon">
      <h3>Marked in your addon, not broadcast yet</h3>
      <p className="muted small">From your saved file, as the game last wrote it (on logging out or /reload). Pick one to send it to Discord.</p>
      {autoLine}
      <div className="kos-chips">
        {fresh.map((m) => (
          <button key={m.name} className="kos-chip" onClick={() => onPick(m)} style={{ '--cls': classById(m.class_id)?.color ?? 'var(--muted)' } as React.CSSProperties}>
            <img src={SKULL} alt="" width={18} height={18} />
            <b className="cls-name">{m.name}</b>
            {kosWho(m) && <span className="muted">{kosWho(m)}</span>}
          </button>
        ))}
      </div>
    </div>
  )
}

function KosForm({ draft, done, switchTo }: { draft: Draft; done: () => void; switchTo: (d: Draft) => void }) {
  const { data, viewer, act } = useApp()
  const [f, setF] = useState(draft)
  const set = <K extends keyof Draft>(k: K, v: Draft[K]) => setF((x) => ({ ...x, [k]: v }))
  const enemy = data.guild.faction === 'horde' ? 'alliance' : data.guild.faction === 'alliance' ? 'horde' : ''
  const races = racesFor(enemy)
  const original = data.kos.find((k) => k.id === f.id)

  const name = tidy(f.name)
  const level = f.level.trim() ? Number(f.level) : null
  const levelOk = level === null || (Number.isInteger(level) && level >= 1 && level <= 63)
  const bounty = f.bounty.trim() ? Number(f.bounty) : 0
  const bountyOk = Number.isInteger(bounty) && bounty >= 0 && bounty <= 100000
  const clash = name.length >= 2 ? activeKos(data.kos, name) : undefined
  const blocked = !!clash && clash.id !== f.id
  const ok = name.length >= 2 && levelOk && bountyOk && !blocked

  const input: KosInput = {
    ...(f.id ? { id: f.id } : {}),
    name, level: levelOk ? level : null, race: f.race, class_id: f.class_id,
    guild: tidy(f.guild), zone: tidy(f.zone), reason: f.reason.trim(), danger: f.danger, bounty: bountyOk ? bounty : 0,
  }
  const kills = original ? data.kosKills.filter((x) => x.kos_id === original.id) : []
  const last = kills[kills.length - 1]
  const view: KosView = {
    ...input, id: f.id ?? '00000000-0000-4000-8000-000000000000', name: name || 'Their name',
    created_at: original?.created_at ?? new Date().toISOString(), updated_at: '', cleared_at: null, cleared_by: null,
    marked_by: whoName(data, original?.created_by ?? viewer?.id ?? null), discord_message_id: null, guild_name: data.guild.name,
    kills: kills.length, last_kill_at: last?.killed_at ?? null, last_killer: last ? whoName(data, last.killer_id) : null,
  }
  const save = async () => {
    if (ok && (await act(() => store.saveKos(input)))) done()
  }

  return (
    <div className="card form kos-form">
      <div className="kos-form-grid">
        <div>
          <h2>{f.id ? `Change the mark on ${original?.name ?? name}` : 'Mark someone kill on sight'}</h2>
          <label>Name
            <input autoFocus value={f.name} maxLength={48} onChange={(e) => set('name', e.target.value)} placeholder="Their character's name" />
          </label>
          {blocked && (
            <p className="error-line row">
              <span>{clash.name} is already kill on sight.</span>
              <button className="button ghost small" onClick={() => switchTo(fromMark(clash, true))}>Change that mark</button>
            </p>
          )}
          <div className="row">
            <label className="kos-level">Level
              <input type="number" min={1} max={63} value={f.level} onChange={(e) => set('level', e.target.value)} placeholder="??" aria-invalid={!levelOk} />
            </label>
            <label>Race
              <select value={f.race} onChange={(e) => set('race', e.target.value)}>
                <option value="">Not sure</option>
                {races.map((r) => <option key={r.id} value={r.id}>{r.name}</option>)}
                {f.race && !races.some((r) => r.id === f.race) && <option value={f.race}>{raceName(f.race) || f.race}</option>}
              </select>
            </label>
            <label>Class
              <select value={f.class_id} onChange={(e) => set('class_id', e.target.value)}>
                <option value="">Not sure</option>
                {CLASSES.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
              </select>
            </label>
          </div>
          <div className="row">
            <label>Their guild <input value={f.guild} maxLength={48} onChange={(e) => set('guild', e.target.value)} placeholder="None, or the name" /></label>
            <label>Last seen <input value={f.zone} maxLength={80} list="kos-zones" onChange={(e) => set('zone', e.target.value)} placeholder="The Barrens, Crossroads" /></label>
          </div>
          <div className="kos-threat-label">Threat</div>
          <div className="kos-threat" role="radiogroup" aria-label="Threat">
            {THREATS.map((t) => (
              <button key={t.level} type="button" role="radio" aria-checked={f.danger === t.level}
                className={`threat-pick threat-${t.level} ${f.danger === t.level ? 'on' : ''}`} onClick={() => set('danger', t.level)}>
                <Skulls n={t.level} size={18} />{t.name}
              </button>
            ))}
          </div>
          <label>Why
            <textarea rows={3} maxLength={500} value={f.reason} onChange={(e) => set('reason', e.target.value)} placeholder="Ganks lowbies at the Crossroads flight master" />
          </label>
          <label className="kos-bounty">Bounty <span className="muted small">(optional: gold you'll pay for each kill)</span>
            <span className="kos-bounty-input">
              <input type="number" min={0} max={100000} step={1} value={f.bounty} onChange={(e) => set('bounty', e.target.value)} placeholder="None" aria-invalid={!bountyOk} />
              <span>g a kill</span>
            </span>
          </label>
          <div className="row">
            <button className="button kos-button" disabled={!ok} onClick={save}>{f.id ? 'Save and update the post' : <><Skulls n={1} size={18} /> File the contract</>}</button>
            <button className="button ghost" onClick={done}>Cancel</button>
            {store.mode === 'demo' && <span className="muted small">Demo: kept in this browser, nothing goes to Discord.</span>}
          </div>
        </div>
        <div className="kos-preview">
          <div className="kos-preview-label">{f.id ? 'The post, once saved' : 'What lands in Discord'}</div>
          <DiscordMessage msg={kosMessage(view, previewSite(), { post: !f.id })} botName={data.guild.name} avatar={AVATAR} />
        </div>
      </div>
    </div>
  )
}

function Wanted({ k, picked, onEdit, onAgain }: { k: KosMark; picked: boolean; onEdit: () => void; onAgain: () => void }) {
  const { data, viewer, act } = useApp()
  const [copied, setCopied] = useState(false)
  const [killing, setKilling] = useState(false)
  const t = threat(k.danger)
  const cls = classById(k.class_id)
  const mayDelete = viewer?.isOfficer || (!!k.created_by && k.created_by === viewer?.id)
  const kills = data.kosKills.filter((x) => x.kos_id === k.id)
  const copy = async () => {
    try {
      await navigator.clipboard.writeText(kosCommand(k))
      setCopied(true)
      setTimeout(() => setCopied(false), 1800)
    } catch { /* no clipboard: the title shows the line */ }
  }

  return (
    <article id={`kos-${k.id}`} className={`wanted threat-${k.danger} ${k.cleared_at ? 'cleared' : ''} ${picked ? 'picked' : ''}`}
      style={{ '--cls': cls?.color ?? '#a08a98' } as React.CSSProperties}>
      <div className="wanted-badge">
        <img src={SKULL} alt="" width={60} height={60} />
        {kills.length > 0 && <span className="wanted-tally" title={killsText(kills.length)}>{kills.length}</span>}
      </div>
      <div className="wanted-body">
        <div className="wanted-top">
          <h3 className="cls-name">{k.name}</h3>
          <span className="wanted-threat" title={`Threat: ${t.name}`}><Skulls n={t.level} /> {t.name}</span>
        </div>
        <div className="wanted-who">
          {kosWho(k) || <span className="muted">Level, race and class unknown</span>}
          {k.guild && <span className="wanted-guild"> &lt;{k.guild}&gt;</span>}
        </div>
        {k.reason && <p className="wanted-reason">{k.reason}</p>}
        <div className="wanted-contract">
          {k.bounty > 0 && <span className="wanted-bounty">💰 {gold(k.bounty)} a kill</span>}
          <span className="wanted-kills">💀 {kills.length ? killsText(kills.length) : 'No kills yet'}</span>
        </div>
        <div className="wanted-meta">
          {k.zone && <span>📍 {k.zone}</span>}
          <span>Contract by <b>{whoName(data, k.created_by)}</b> {ago(k.created_at)}</span>
          {k.cleared_at && <span>Cleared by <b>{whoName(data, k.cleared_by)}</b> {ago(k.cleared_at)}</span>}
          {store.mode === 'live' && <DiscordMark posted={!!k.discord_message_id} />}
        </div>
        {killing && <KillForm k={k} done={() => setKilling(false)} />}
        <div className="wanted-actions">
          {!k.cleared_at && !killing && <button className="button kos-button small" onClick={() => setKilling(true)}>💀 Got 'em</button>}
          {!k.cleared_at && <button className="button ghost small" onClick={onEdit}>Change</button>}
          {!k.cleared_at && (
            <button className="button ghost small" onClick={() => confirm(`Clear ${k.name}? They're no longer kill on sight, and the Discord post greys out.`) && act(() => store.clearKos(k.id))}>Clear</button>
          )}
          {k.cleared_at && !activeKos(data.kos, k.name) && <button className="button ghost small" onClick={onAgain}>Mark again</button>}
          {!k.cleared_at && (
            <button className="button ghost small" onClick={copy} title={`Copy the line that adds this mark to your addon: ${kosCommand(k)}`}>
              {copied ? 'Copied' : 'Copy /ff kos'}
            </button>
          )}
          {mayDelete && (
            <button className="button ghost small" onClick={() => confirm(`Delete the contract on ${k.name}, with its ${killsText(kills.length)}? Its Discord post is deleted too.`) && act(() => store.deleteKos(k.id))}>Delete</button>
          )}
        </div>
        {kills.length > 0 && <KillLog kills={kills} />}
      </div>
    </article>
  )
}

/** Logging a kill: where (it becomes where they were last seen) and a word about it, both optional. */
// The group last logged with, so the next kill with the same people is one click (this browser only).
const PARTY_KEY = 'ff-kos-party'
function lastParty(): string[] {
  try { return JSON.parse(localStorage.getItem(PARTY_KEY) ?? '[]') as string[] } catch { return [] }
}
function keepParty(ids: string[]) {
  try { localStorage.setItem(PARTY_KEY, JSON.stringify(ids)) } catch { /* private window: not remembered */ }
}

/** Guildmates for the party picker: approved members by the name the posts use, not the viewer. */
function useMates() {
  const { data, viewer } = useApp()
  return data.members
    .filter((m) => m.rank_id !== null && m.id !== viewer?.id)
    .map((m) => ({ id: m.id, name: whoName(data, m.id) }))
    .sort((a, b) => a.name.localeCompare(b.name))
}

/** Who else was there: chips, a name box offering guildmates, and the last group in one click. */
function PartyPicker({ value, onChange, exclude = [] }: { value: string[]; onChange: (ids: string[]) => void; exclude?: string[] }) {
  const mates = useMates().filter((m) => !exclude.includes(m.id))
  const [typed, setTyped] = useState('')
  const name = (id: string) => mates.find((m) => m.id === id)?.name ?? '?'
  const add = (text: string) => {
    const m = mates.find((x) => x.name.toLowerCase() === text.trim().toLowerCase())
    if (!m) return false
    if (!value.includes(m.id)) onChange([...value, m.id])
    setTyped('')
    return true
  }
  const last = lastParty().filter((id) => mates.some((m) => m.id === id))
  const offerLast = last.length > 0 && last.some((id) => !value.includes(id))
  return (
    <div className="party">
      <div className="party-label">With <span className="muted small">(a group kill counts once, and credits everyone)</span></div>
      <div className="party-box">
        {value.map((id) => (
          <span key={id} className="party-chip">{name(id)}
            <button type="button" aria-label={`Remove ${name(id)}`} onClick={() => onChange(value.filter((x) => x !== id))}>×</button>
          </span>
        ))}
        <input value={typed} list="kos-mates" placeholder={value.length ? 'Anyone else?' : 'Type a guildmate'} aria-label="Add who was with you"
          onChange={(e) => { if (!add(e.target.value)) setTyped(e.target.value) }}
          onKeyDown={(e) => {
            if (e.key === 'Enter') { e.preventDefault(); add(typed) }
            if (e.key === 'Backspace' && !typed && value.length) onChange(value.slice(0, -1))
          }} />
      </div>
      {offerLast && (
        <button type="button" className="button ghost small party-last" onClick={() => onChange([...new Set([...value, ...last])])}>
          + Same group as last time: {last.map(name).join(', ')}
        </button>
      )}
      <datalist id="kos-mates">{mates.filter((m) => !value.includes(m.id)).map((m) => <option key={m.id} value={m.name} />)}</datalist>
    </div>
  )
}

/** Logging a kill: who else was there, where (it becomes where they were last seen) and a word about it. A kill on
 *  them logged in the last half hour by someone else is offered to join instead: the same fight counts once. */
function KillForm({ k, done }: { k: KosMark; done: () => void }) {
  const { data, viewer, act } = useApp()
  const [zone, setZone] = useState('')
  const [note, setNote] = useState('')
  const [party, setParty] = useState<string[]>([])
  const recent = joinableKill(data.kosKills, k.id)
  const joinable = recent && !inOnKill(recent, viewer?.id) ? recent : undefined
  const own = k.created_by === viewer?.id || (!!k.created_by && party.includes(k.created_by))
  const crew = party.length + 1
  const save = async () => {
    if (await act(() => store.logKill(k.id, { zone: tidy(zone), note: note.trim(), party }))) {
      if (party.length) keepParty(party)
      done()
    }
  }
  const join = async () => {
    if (joinable && (await act(() => store.joinKill(joinable.id, party)))) {
      if (party.length) keepParty(party)
      done()
    }
  }
  return (
    <div className="kill-form">
      {joinable && (
        <div className="kill-join">
          <span>💀 <b>{whoName(data, joinable.killer_id)}</b>{joinable.party.length > 0 && <> and {joinable.party.length} more</>} logged a kill on {k.name} {ago(joinable.killed_at)}. Same fight?</span>
          <button className="button kos-button small" onClick={join}>I was in on it{party.length > 0 && ` (with ${party.length} more)`}</button>
        </div>
      )}
      <PartyPicker value={party} onChange={setParty} />
      <div className="row">
        <label>Where <input value={zone} maxLength={80} list="kos-zones" onChange={(e) => setZone(e.target.value)} placeholder={k.zone || 'Optional'} /></label>
        <label>How it went <input value={note} maxLength={200} onChange={(e) => setNote(e.target.value)} placeholder="Optional" onKeyDown={(e) => e.key === 'Enter' && void save()} /></label>
      </div>
      <div className="row">
        <button className="button kos-button small" onClick={save}>{joinable ? 'No, log a new kill' : crew > 1 ? `Log the kill for ${crew}` : 'Log the kill'}</button>
        <button className="button ghost small" onClick={done}>Cancel</button>
        <span className="muted small">
          {own
            ? 'Your own contract: it counts, and goes in Discord.'
            : `${whoName(data, k.created_by)} gets a ping in Discord${k.bounty ? `, and owes ${crew > 1 ? `${gold(k.bounty)}, to split ${crew} ways` : `you ${gold(k.bounty)}`}` : ''}.`}
        </span>
      </div>
    </div>
  )
}

/** Who killed them, newest first. A kill can be taken back by its killer or an officer; anyone in on it may leave
 *  it, and anyone may join it for half an hour. */
function KillLog({ kills }: { kills: KosKill[] }) {
  const { data, viewer, act } = useApp()
  const shown = [...kills].reverse()
  const me = viewer?.id
  return (
    <details className="kill-log">
      <summary>Kills ({kills.length})</summary>
      <ol>
        {shown.map((x, i) => (
          <li key={x.id}>
            <span className="kill-n">#{kills.length - i}</span>
            <span>
              <b>{whoName(data, x.killer_id)}</b>
              {x.party.length > 0 && <> with {x.party.map((p) => whoName(data, p)).join(', ')}</>}
              {' '}{ago(x.killed_at)}{x.zone && <> in {x.zone}</>}{x.note && <span className="muted">: {x.note}</span>}
            </span>
            <span className="kill-log-actions">
              {!inOnKill(x, me) && joinableKill(kills, x.kos_id)?.id === x.id && (
                <button className="button ghost small" onClick={() => act(() => store.joinKill(x.id, []))}>I was in on it</button>
              )}
              {!!me && x.party.includes(me) && (
                <button className="button ghost small" onClick={() => act(() => store.leaveKill(x.id))}>Not me</button>
              )}
              {(viewer?.isOfficer || (!!x.killer_id && x.killer_id === me)) && (
                <button className="button ghost small" onClick={() => confirm('Take this kill back? The count on the Discord post goes down.') && act(() => store.deleteKill(x.id))}>Take back</button>
              )}
            </span>
          </li>
        ))}
      </ol>
    </details>
  )
}
