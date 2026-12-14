import { useEffect, useMemo, useRef, useState } from 'react'
import { useApp, useRoute } from '../app'
import { asCharacter, charSummary, memberName, unclaimed } from '../bits'
import {
  better, buildCrafts, forSlot, GROUPS, groupName, iconUrl, isMode, kindLabel, loadCatalogue, loadTooltips, matches, MODES, modeOf, SLOTS, slotName,
  subLine, words, type Catalogue, type Craft, type GroupKey, type Mode, type SlotKey, type TipLine,
} from '../recipes'
import type { Character } from '../types'
import { wowheadUrl } from '../wowhead'
import { classById, PROFESSIONS } from '../wow'

// Professions: the guild's recipe book. Every recipe WoW Forever has (Blizzard's catalogue, public/data/recipes.json)
// with the game's icons, quality colours and tooltips, and who in the guild can make each one. Browse by profession
// (#/professions/Tailoring), by equipment slot (#/professions/slot/head) or by kind of supply
// (#/professions/supplies/potions), or search. Gear by slot shows the pieces, or what goes on them: enchants, kits,
// or stones and oils (#/professions/enchants, #/professions/slot/chest/enchants). A recipe picked shows in the
// address (…/r9455), to share.

type View =
  | { kind: 'home'; mode: Mode }
  | { kind: 'profession'; name: string }
  | { kind: 'slot'; slot: SlotKey; mode: Mode }
  | { kind: 'supplies'; group: GroupKey }

const UNKNOWN_KEY = 'guild-roster-prof-unknown'
const base = '#/professions'
const modePart = (m: Mode) => (m === 'gear' ? '' : `/${m}`)
const homeHref = (m: Mode = 'gear') => `${base}${modePart(m)}`
const profHref = (name: string) => `${base}/${encodeURIComponent(name)}`
const slotHref = (k: SlotKey, m: Mode = 'gear') => `${base}/slot/${k}${modePart(m)}`
const groupHref = (k: GroupKey) => `${base}/supplies/${k}`
const ARMOR_ORDER = ['Cloth', 'Leather', 'Mail', 'Plate']
const sentence = (s: string) => s.charAt(0).toUpperCase() + s.slice(1)

function readView(parts: string[], professions: string[]): { view: View; pick?: string } {
  const [, a, b, c, d] = parts.map((p) => decodeURIComponent(p))
  if (a === 'slot' && SLOTS.some((s) => s.key === b)) {
    return isMode(c) ? { view: { kind: 'slot', slot: b as SlotKey, mode: c }, pick: d } : { view: { kind: 'slot', slot: b as SlotKey, mode: 'gear' }, pick: c }
  }
  if (a === 'supplies' && GROUPS.some((g) => g.key === b)) return { view: { kind: 'supplies', group: b as GroupKey }, pick: c }
  const name = a ? professions.find((p) => p.toLowerCase() === a.toLowerCase()) : undefined
  if (name) return { view: { kind: 'profession', name }, pick: b }
  return { view: { kind: 'home', mode: isMode(a) ? a : 'gear' } }
}
// The mode isn't part of the key: flipping between gear and enchants keeps what's typed in the search box.
const viewKey = (v: View) => (v.kind === 'home' ? 'home' : v.kind === 'profession' ? `p/${v.name}` : v.kind === 'slot' ? `s/${v.slot}` : `g/${v.group}`)
const viewHash = (v: View) => (v.kind === 'home' ? homeHref(v.mode) : v.kind === 'profession' ? profHref(v.name) : v.kind === 'slot' ? slotHref(v.slot, v.mode) : groupHref(v.group))
// Switching mode replaces the address rather than adding to history, so Back leaves the page instead of undoing a switch.
const switchTo = (hash: string) => { if (location.hash !== hash) location.replace(hash) }

function useCatalogue(): { cat: Catalogue | null; failed: boolean } {
  const [state, setState] = useState<{ cat: Catalogue | null; failed: boolean }>({ cat: null, failed: false })
  useEffect(() => {
    let live = true
    loadCatalogue().then((cat) => live && setState({ cat, failed: false }), () => live && setState({ cat: null, failed: true }))
    return () => { live = false }
  }, [])
  return state
}

const WIDE = '(min-width: 960px)'
function useWide(): boolean {
  const [wide, setWide] = useState(() => typeof matchMedia === 'function' && matchMedia(WIDE).matches)
  useEffect(() => {
    const m = matchMedia(WIDE)
    const on = () => setWide(m.matches)
    m.addEventListener('change', on)
    return () => m.removeEventListener('change', on)
  }, [])
  return wide
}

function readFlag(key: string): boolean {
  try { return localStorage.getItem(key) === '1' } catch { return false }
}
function writeFlag(key: string, on: boolean) {
  try { localStorage.setItem(key, on ? '1' : '0') } catch { /* a private window: it's only a preference */ }
}

export function Professions(_: { pick?: string }) {
  const { data, viewer } = useApp()
  const route = useRoute()
  const { cat, failed } = useCatalogue()
  const [mainsOnly, setMainsOnly] = useState(false)
  const [q, setQ] = useState('')
  const [showUnknown, setShowUnknownState] = useState(() => readFlag(UNKNOWN_KEY))
  const setShowUnknown = (on: boolean) => { writeFlag(UNKNOWN_KEY, on); setShowUnknownState(on) }
  const search = useRef<HTMLInputElement>(null)
  const keepQuery = useRef(false)

  // Approved members' characters, plus guildmates not on the site yet (from the in-game list): their recipes count too.
  const chars = useMemo(() => {
    const approved = new Set(data.members.filter((m) => m.rank_id !== null).map((m) => m.id))
    return [...data.characters.filter((c) => approved.has(c.member_id) && (!mainsOnly || c.is_main)), ...(mainsOnly ? [] : unclaimed(data).map(asCharacter))]
  }, [data, mainsOnly])
  const crafts = useMemo(() => buildCrafts(cat, chars), [cat, chars])
  const professions = useMemo(() => {
    const extra = chars.flatMap((c) => c.professions.map((p) => p.name)).filter((n) => !PROFESSIONS.some((p) => p.toLowerCase() === n.toLowerCase()))
    return [...new Set([...PROFESSIONS, ...extra])]
  }, [chars])
  const mine = useMemo(() => new Set(data.characters.filter((c) => c.member_id && c.member_id === viewer?.member?.id).map((c) => c.id)), [data, viewer])

  const { view, pick } = readView(route, professions)
  const key = viewKey(view)
  useEffect(() => {
    if (keepQuery.current) keepQuery.current = false
    else setQ('')
  }, [key])

  // "/" jumps to the search box.
  useEffect(() => {
    const on = (e: KeyboardEvent) => {
      const t = e.target as HTMLElement
      if (e.key === '/' && !e.ctrlKey && !e.metaKey && !/^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName) && !t.isContentEditable) {
        e.preventDefault()
        search.current?.focus()
      }
    }
    window.addEventListener('keydown', on)
    return () => window.removeEventListener('keydown', on)
  }, [])

  const scope = view.kind === 'profession' ? view.name : view.kind === 'slot' ? `${slotName(view.slot)}${view.mode === 'gear' ? '' : ` ${modeOf(view.mode).many}`}`
    : view.kind === 'supplies' ? groupName(view.group) : ''
  const known = crafts.filter((c) => c.who.length).length
  const searching = q.trim().length >= 2

  return (
    <section className="pf" aria-label="Professions">
      <div className="pf-search">
        <label className="pf-search-box">
          <svg className="pf-search-glass" viewBox="0 0 24 24" width="20" height="20" aria-hidden="true" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round">
            <circle cx="10.5" cy="10.5" r="6.5" /><path d="M15.5 15.5 21 21" />
          </svg>
          <span className="sr-only">{scope ? `Search ${scope}` : 'Search every recipe'}</span>
          <input ref={search} type="search" value={q} onChange={(e) => setQ(e.target.value)} autoComplete="off" spellCheck={false}
            placeholder={scope ? `Search ${scope}` : 'Who can make… try Arcanite Reaper'} />
          <kbd className="pf-kbd" aria-hidden="true">/</kbd>
        </label>
        <label className="check pf-mains"><input type="checkbox" checked={mainsOnly} onChange={(e) => setMainsOnly(e.target.checked)} /> Mains only</label>
      </div>
      {failed && <p className="notice-line pf-failed">The recipe book didn't load, so recipes show without their icons and details. Reload the page to try again.</p>}

      {!cat && !failed ? (
        <p className="pf-loading muted" role="status">Opening the recipe book…</p>
      ) : view.kind === 'home' ? (
        searching
          ? <SearchResults crafts={crafts} cat={cat} q={q} mine={mine} onClear={() => setQ('')} />
          : <Home crafts={crafts} cat={cat} chars={chars} professions={professions} known={known} mode={view.mode} />
      ) : (
        <Section key={key} view={view} pick={pick} crafts={crafts} cat={cat} chars={chars} q={q} mine={mine}
          showUnknown={showUnknown} setShowUnknown={setShowUnknown}
          searchEverywhere={() => { keepQuery.current = true; location.hash = base }} />
      )}
    </section>
  )
}

// ---------- Home: professions, the gear doll, supplies ----------

type Shelf = { known: Craft[]; all: Craft[]; enchants: number }
const groupOf = (c: Craft): GroupKey | undefined => (c.enchant ? 'enchants' : c.slot ? undefined : c.group)

/** Every slot's crafts in every mode: the pieces worn there, and the enchants, kits, stones and oils that go on it. */
function slotShelves(crafts: Craft[]): Map<Mode, Map<SlotKey, Shelf>> {
  const shelves = new Map(MODES.map((m) => [m.key, new Map<SlotKey, Shelf>(SLOTS.map((s) => [s.key, { known: [], all: [], enchants: 0 }]))]))
  for (const c of crafts) {
    for (const m of MODES) for (const s of SLOTS) {
      if (!forSlot(c, s.key, m.key)) continue
      const e = shelves.get(m.key)!.get(s.key)!
      e.all.push(c)
      if (c.who.length) e.known.push(c)
      if (m.key === 'enchants' && c.who.length) shelves.get('gear')!.get(s.key)!.enchants++
    }
  }
  for (const slots of shelves.values()) for (const e of slots.values()) { e.known.sort(better); e.all.sort(better) }
  return shelves
}

const BLURB: Record<Mode, string> = {
  gear: 'After an upgrade? Pick a slot to see every piece the guild can craft for it.',
  enchants: 'Pick a slot to see the enchants the guild can put on it, and who.',
  kits: 'Armor kits, and the scopes, shield spikes and spurs fitted for good.',
  stones: 'Sharpening stones, weightstones and oils for your weapons.',
}

/** Gear, Enchants, Kits, Stones & oils: one row of buttons. With counts (a slot's), a mode that can't go there is dimmed. */
function ModeSwitch({ mode, href, counts }: { mode: Mode; href: (m: Mode) => string; counts?: Record<Mode, number | null> }) {
  return (
    <div className="pf-modes" role="group" aria-label="Show">
      {MODES.map((m) => {
        const n = counts?.[m.key]
        return (
          <button key={m.key} type="button" aria-pressed={m.key === mode} className={n === null ? 'na' : undefined} onClick={() => switchTo(href(m.key))}
            title={n === null ? `The guild has no ${m.many} for this slot` : undefined}>
            {m.name}{counts && n !== null ? <span className="pf-mode-count">{n}</span> : null}
          </button>
        )
      })}
    </div>
  )
}

function Home({ crafts, cat, chars, professions, known, mode }: {
  crafts: Craft[]; cat: Catalogue | null; chars: Character[]; professions: string[]; known: number; mode: Mode
}) {
  const [peek, setPeek] = useState<SlotKey | null>(null)
  const slotsBy = useMemo(() => slotShelves(crafts), [crafts])
  const groups = useMemo(() => {
    const groups = new Map<GroupKey, Shelf>(GROUPS.map((g) => [g.key, { known: [], all: [], enchants: 0 }]))
    for (const c of crafts) {
      const g = groupOf(c)
      if (g) { const e = groups.get(g)!; e.all.push(c); if (c.who.length) e.known.push(c) }
    }
    for (const e of groups.values()) { e.known.sort(better); e.all.sort(better) }
    return groups
  }, [crafts])
  const m = modeOf(mode)
  const shelf = slotsBy.get(mode)!
  const peeked = peek ? shelf.get(peek) : undefined
  const peekBest = peeked ? (peeked.known[0] ?? peeked.all[0]) : undefined
  const covered = SLOTS.filter((s) => shelf.get(s.key)!.known.length).length
  const takes = SLOTS.filter((s) => shelf.get(s.key)!.all.length).length // slots this mode's things go on

  const slot = (s: (typeof SLOTS)[number]) => {
    const e = shelf.get(s.key)!
    const best = e.known[0] ?? e.all[0]
    const n = e.known.length
    const enchants = `${e.enchants} ${e.enchants === 1 ? 'enchant' : 'enchants'}`
    const count = mode === 'gear'
      ? (n ? `${n}${e.enchants ? ` + ${enchants}` : ''}` : e.enchants ? enchants : e.all.length ? 'none yet' : m.none)
      : n ? `${n} ${n === 1 ? m.one : m.many}` : e.all.length ? 'none yet' : m.none
    const na = mode !== 'gear' && !e.all.length
    return (
      <li key={s.key}>
        <a href={slotHref(s.key, mode)} className={`pf-slot ${n ? '' : 'empty'} ${na ? 'na' : ''}`}
          onMouseEnter={() => setPeek(s.key)} onMouseLeave={() => setPeek(null)} onFocus={() => setPeek(s.key)} onBlur={() => setPeek(null)}>
          <Icon craft={best} size={44} faded={!n} />
          <span className="pf-slot-text">
            <span className="pf-slot-name">{s.name}</span>
            <span className="pf-slot-count">{count}</span>
          </span>
        </a>
      </li>
    )
  }

  return (
    <div className="pf-home">
      <section aria-labelledby="pf-h-profs">
        <div className="pf-section-head">
          <h2 id="pf-h-profs">Professions</h2>
          <p className="muted">{known ? `Between them, the guild knows ${known.toLocaleString()} recipes.` : 'Recipes arrive from Battle.net every hour, and from the addon.'}</p>
        </div>
        <ul className="pf-prof-grid">
          {professions.map((name) => <ProfessionTile key={name} name={name} cat={cat} chars={chars} crafts={crafts} />)}
        </ul>
      </section>

      <div className="pf-home-split">
        <section aria-labelledby="pf-h-gear" className="pf-panel pf-doll-card">
          <div className="pf-doll-head">
            <h2 id="pf-h-gear">Gear by slot</h2>
            <ModeSwitch mode={mode} href={homeHref} />
            <p className="muted">{BLURB[mode]}</p>
          </div>
          <div className="pf-doll">
            <ul className="pf-doll-side pf-doll-left">{SLOTS.filter((s) => s.side === 'left').map(slot)}</ul>
            <div className="pf-doll-center" aria-hidden="true">
              {peeked && peekBest ? (
                <div className="pf-doll-peek">
                  <Icon craft={peekBest} size={64} faded={!peeked.known.length} />
                  <b className={`pf-name pq${peekBest.quality}`}>{peekBest.name}</b>
                  <span>{peeked.known.length ? (peeked.known.length > 1 ? `The best of ${peeked.known.length} the guild can make` : 'The guild can make it') : 'Nobody in the guild makes these yet'}</span>
                  {peeked.known[0] && <span className="pf-peek-who">{peeked.known[0].who.map((k) => k.c.name.split(' ')[0]).slice(0, 3).join(', ')}</span>}
                </div>
              ) : (
                <div className="pf-doll-idle">
                  <img src={`${import.meta.env.BASE_URL}logo-480.webp`} alt="" width={128} height={128} />
                  <span>{mode === 'gear' ? `${covered} of ${SLOTS.length} slots covered` : `${sentence(m.many)} for ${covered} of the ${takes} slots they go on`}</span>
                </div>
              )}
            </div>
            <ul className="pf-doll-side pf-doll-right">{SLOTS.filter((s) => s.side === 'right').map(slot)}</ul>
            <ul className="pf-doll-bottom">{SLOTS.filter((s) => s.side === 'bottom').map(slot)}</ul>
          </div>
        </section>

        <div className="pf-home-side">
        <section aria-labelledby="pf-h-supplies" className="pf-panel pf-supplies-card">
          <div className="pf-section-head">
            <h2 id="pf-h-supplies">Potions, food and more</h2>
            <p className="muted">Raid supplies, enchants and everything else that isn't worn.</p>
          </div>
          <ul className="pf-supplies">
            {GROUPS.map((g) => {
              const e = groups.get(g.key)!
              return (
                <li key={g.key}>
                  <a href={groupHref(g.key)} className={`pf-supply ${e.known.length ? '' : 'empty'}`}>
                    <Icon craft={e.known[0] ?? e.all[0]} size={40} faded={!e.known.length} />
                    <span className="pf-supply-text"><b>{g.name}</b><span className="muted small">{e.known.length ? `${e.known.length} the guild can make` : 'none yet'}</span></span>
                  </a>
                </li>
              )
            })}
          </ul>
        </section>
        <p className="pf-note">
          Missing a recipe you know? Professions come in from Battle.net every hour, a little after you log out, and from the
          addon's saved file once you've opened your profession windows in game.
        </p>
        </div>
      </div>
    </div>
  )
}

function ProfIcon({ cat, name, size }: { cat: Catalogue | null; name: string; size: number }) {
  const icon = cat?.professions[name]?.icon
  return (
    <span className="pf-icon pf-icon-prof" style={{ '--size': `${size}px` } as React.CSSProperties}>
      {icon ? <img src={iconUrl(icon)} alt="" width={size} height={size} /> : null}
    </span>
  )
}

function ProfessionTile({ name, cat, chars, crafts }: { name: string; cat: Catalogue | null; chars: Character[]; crafts: Craft[] }) {
  const people = chars.flatMap((c) => c.professions.filter((p) => p.name.toLowerCase() === name.toLowerCase()).map((p) => ({ c, p }))).sort((a, b) => b.p.skill - a.p.skill)
  const own = crafts.filter((c) => c.profession === name)
  const known = own.filter((c) => c.who.length).length
  const top = people[0]
  return (
    <li>
      <a className={`pf-prof ${people.length ? '' : 'empty'}`} href={profHref(name)}>
        <ProfIcon cat={cat} name={name} size={46} />
        <span className="pf-prof-text">
          <b className="pf-prof-name">{name}</b>
          <span className="muted small">
            {!people.length ? 'Nobody yet' : own.length > 3 ? <>{people.length} {people.length === 1 ? 'crafter' : 'crafters'}<span className="pf-prof-known">, {known} of {own.length} known</span></> : `${people.length} in the guild`}
          </span>
          {top && (
            <span className="pf-prof-top" title={`Highest: ${top.c.name}, ${top.p.skill}`}>
              <span className="skill-bar"><span style={{ width: `${Math.min(100, (top.p.skill / 300) * 100)}%` }} /></span>
              <span className="skill">{top.p.skill}</span>
            </span>
          )}
        </span>
      </a>
    </li>
  )
}

// ---------- A profession, slot or kind of supply ----------

interface SectionProps {
  view: Exclude<View, { kind: 'home' }>
  pick?: string
  crafts: Craft[]
  cat: Catalogue | null
  chars: Character[]
  q: string
  mine: Set<string>
  showUnknown: boolean
  setShowUnknown: (on: boolean) => void
  searchEverywhere: () => void
}

const kindOfRow = (c: Craft) => (c.armor ? c.sub! : c.fx ? c.fx.noun : kindLabel(c))

function Section({ view, pick, crafts, cat, chars, q, mine, showUnknown, setShowUnknown, searchEverywhere }: SectionProps) {
  const { data } = useApp()
  const [who, setWho] = useState<string | null>(null)
  const [heading, setHeading] = useState('')
  // A kind picked (Plate, Shield enchant…) belongs to the mode it was picked in. The section stays mounted across a
  // mode switch, so the switch keeps keyboard focus.
  const modeKey = view.kind === 'slot' ? view.mode : ''
  const [picked, setPicked] = useState({ modeKey, sub: '' })
  if (picked.modeKey !== modeKey) setPicked({ modeKey, sub: '' }) // switched: start from All again
  const sub = picked.modeKey === modeKey ? picked.sub : ''
  const setSub = (s: string) => setPicked({ modeKey, sub: s })
  const inView = useMemo(() => crafts.filter((c) =>
    view.kind === 'profession' ? c.profession === view.name : view.kind === 'slot' ? forSlot(c, view.slot, view.mode) : groupOf(c) === view.group,
  ), [crafts, view])
  // A slot in each mode: how many the guild knows, or null when nothing of that kind goes on it.
  const slot = view.kind === 'slot' ? view.slot : undefined
  const slotModes = useMemo(() => {
    if (!slot) return undefined
    const counts = {} as Record<Mode, number | null>
    for (const m of MODES) {
      const all = crafts.filter((c) => forSlot(c, slot, m.key))
      counts[m.key] = all.length ? all.filter((c) => c.who.length).length : null
    }
    return counts
  }, [crafts, slot])
  const mode = view.kind === 'slot' ? modeOf(view.mode) : undefined
  const people = view.kind === 'profession'
    ? chars.flatMap((c) => c.professions.filter((p) => p.name.toLowerCase() === view.name.toLowerCase()).map((p) => ({ c, p })))
      .sort((a, b) => b.p.skill - a.p.skill || a.c.name.localeCompare(b.c.name))
    : []
  const unknownCount = inView.filter((c) => !c.who.length).length
  const knownCount = inView.length - unknownCount
  const w = words(q)
  const visible = (c: Craft) => showUnknown || c.who.length > 0 || c.key === pick
  const subs = view.kind === 'profession' ? [] : [...new Set(inView.filter(visible).map(kindOfRow))]
    .sort((a, b) => ARMOR_ORDER.indexOf(a) - ARMOR_ORDER.indexOf(b) || a.localeCompare(b))
  const headings = view.kind === 'profession' ? (cat?.professions[view.name]?.cats ?? []) : []

  let list = inView.filter((c) => visible(c) && (!w.length || matches(c.name, w)) && (!who || c.who.some((k) => k.c.id === who)))
  if (heading) list = list.filter((c) => c.category === heading)
  if (sub) list = list.filter((c) => kindOfRow(c) === sub)
  if (view.kind !== 'profession') list = [...list].sort((a, b) => Number(b.who.length > 0) - Number(a.who.length > 0) || better(a, b))

  const groups: { name: string; crafts: Craft[] }[] = []
  if (view.kind === 'profession') {
    const byHeading = new Map<string, Craft[]>()
    for (const c of list) byHeading.set(c.category || 'Other', [...(byHeading.get(c.category || 'Other') ?? []), c])
    for (const h of [...headings, ...[...byHeading.keys()].filter((h) => !headings.includes(h))]) if (byHeading.get(h)) groups.push({ name: h, crafts: byHeading.get(h)! })
  } else if (view.kind === 'slot') {
    const where = `for the ${slotName(view.slot).toLowerCase()} slot`
    if (list.length) groups.push({ name: view.mode === 'gear' ? sentence(where) : `${sentence(mode!.many)} ${where}`, crafts: list })
  } else if (list.length) {
    groups.push({ name: groupName(view.group), crafts: list })
  }
  const elsewhere = w.length && !list.length ? crafts.filter((c) => matches(c.name, w)).length : 0

  const best = [...inView].sort((a, b) => Number(b.who.length > 0) - Number(a.who.length > 0) || better(a, b))[0]
  const title = view.kind === 'profession' ? view.name : view.kind === 'slot' ? slotName(view.slot) : groupName(view.group)
  const enchantsKnown = slotModes?.enchants ?? 0
  const summary = view.kind === 'profession'
    ? `${people.length ? `${people.length} in the guild ${people.length === 1 ? 'has' : 'have'} it. ` : 'Nobody in the guild has it yet. '}${inView.length > 3 && people.length ? `${people.length > 1 ? 'Between them they know' : 'They know'} ${knownCount} of its ${inView.length} recipes.` : ''}`
    : view.kind === 'slot' && view.mode === 'gear'
      ? `${knownCount ? `The guild can craft ${knownCount} ${knownCount === 1 ? 'piece' : 'pieces'} for this slot` : 'Nobody in the guild crafts for this slot yet'}${enchantsKnown ? `, and knows ${enchantsKnown} ${enchantsKnown === 1 ? 'enchant' : 'enchants'} for it.` : '.'}`
      : view.kind === 'slot'
        ? !inView.length ? `No ${mode!.one} the guild could learn goes on this slot.`
          : knownCount ? `The guild knows ${knownCount} ${knownCount === 1 ? mode!.one : mode!.many} for this slot.` : `Nobody in the guild makes ${mode!.many} for this slot yet.`
        : knownCount ? `The guild can make ${knownCount} of these.` : 'Nobody in the guild makes these yet.'
  // Where this mode's things do go, for a slot they don't.
  const goesOn = view.kind === 'slot' && view.mode !== 'gear' && !inView.length ? SLOTS.filter((s) => crafts.some((c) => forSlot(c, s.key, view.mode))) : []

  return (
    <div className="pf-section">
      <header className="pf-head">
        {view.kind === 'profession' ? <ProfIcon cat={cat} name={view.name} size={60} /> : <Icon craft={best} size={60} faded={!knownCount} />}
        <div className="pf-head-text">
          <a className="pf-back" href={view.kind === 'slot' ? homeHref(view.mode) : base}>All professions and slots</a>
          <h2>{title}</h2>
          <p className="muted">{summary}</p>
        </div>
      </header>

      {view.kind === 'slot' && (
        <Strip label="Slots" current={view.slot} dimEmpty={view.mode !== 'gear'}
          items={SLOTS.map((s) => ({ key: s.key, name: s.name, href: slotHref(s.key, view.mode), crafts: crafts.filter((c) => forSlot(c, s.key, view.mode)) }))} />
      )}
      {view.kind === 'supplies' && <Strip label="Supplies" items={GROUPS.map((g) => ({ key: g.key, name: g.name, href: groupHref(g.key), crafts: crafts.filter((c) => groupOf(c) === g.key) }))} current={view.group} />}
      {view.kind === 'profession' && (
        <nav className="pf-strip" aria-label="Professions">
          {PROFESSIONS.map((p) => (
            <a key={p} href={profHref(p)} aria-current={p === view.name ? 'page' : undefined}>
              <ProfIcon cat={cat} name={p} size={34} /><span>{p}</span>
            </a>
          ))}
        </nav>
      )}

      {people.length > 0 && (
        <div className="pf-crafters-wrap">
          <h3 className="pf-sub-head">Crafters <span className="muted small">highest skill first{people.some((k) => (k.p.recipes?.length ?? 0) > 0) ? ', pick one to see only their recipes' : ''}</span></h3>
          <ul className="pf-crafters">
            {people.map(({ c, p }) => {
              const n = inView.filter((x) => x.who.some((k) => k.c.id === c.id)).length
              return (
                <li key={c.id}>
                  <button className={`pf-crafter ${mine.has(c.id) ? 'mine' : ''}`} aria-pressed={who === c.id} disabled={!n} onClick={() => setWho(who === c.id ? null : c.id)}
                    title={charSummary(data, c, p)}>
                    <span className="pf-crafter-name"><b className="cls-name" style={{ '--cls': classById(c.class_id)?.color } as React.CSSProperties}>{c.name}</b></span>
                    <span className="pf-crafter-who muted small">{mine.has(c.id) ? 'you' : c.member_id ? memberName(data, c.member_id) : 'not on the site yet'}{n ? `, ${n} recipes` : ''}</span>
                    <span className="pf-crafter-skill"><span className="skill-bar"><span style={{ width: `${Math.min(100, (p.skill / 300) * 100)}%` }} /></span><span className="skill">{p.skill || ''}</span></span>
                  </button>
                </li>
              )
            })}
          </ul>
        </div>
      )}

      <div className="pf-tools">
        {view.kind === 'slot' && <ModeSwitch mode={view.mode} href={(m) => slotHref(view.slot, m)} counts={slotModes} />}
        {headings.length > 1 && (
          <label className="pf-heading-pick"><span className="sr-only">Heading</span>
            <select value={heading} onChange={(e) => setHeading(e.target.value)}>
              <option value="">Every heading</option>
              {headings.map((h) => {
                const n = inView.filter((c) => c.category === h && visible(c)).length
                return n ? <option key={h} value={h}>{h} ({n})</option> : null
              })}
            </select>
          </label>
        )}
        {subs.length > 1 && (
          <div className="pf-chips" role="group" aria-label="Kind">
            <button aria-pressed={!sub} onClick={() => setSub('')}>All</button>
            {subs.map((s) => <button key={s} aria-pressed={sub === s} onClick={() => setSub(sub === s ? '' : s)}>{s}</button>)}
          </div>
        )}
        {who && (
          <button className="pf-clear" onClick={() => setWho(null)}>
            Only {chars.find((c) => c.id === who)?.name}'s recipes <span aria-hidden="true">×</span><span className="sr-only">: show everyone's</span>
          </button>
        )}
        {unknownCount > 0 && (
          <label className="check pf-unknown-toggle">
            <input type="checkbox" checked={showUnknown} onChange={(e) => setShowUnknown(e.target.checked)} />
            Show the {unknownCount} nobody knows yet
          </label>
        )}
      </div>

      {groups.length ? (
        <Browser key={modeKey} groups={groups} cat={cat} mine={mine} pick={pick} hashBase={viewHash(view)} />
      ) : (
        <div className="pf-empty">
          {goesOn.length
            ? <p>{sentence(mode!.many)} go on {goesOn.map((s, i) => (
                <span key={s.key}>{i ? (i === goesOn.length - 1 ? ' and ' : ', ') : ''}<a href={slotHref(s.key, view.kind === 'slot' ? view.mode : 'gear')}>{s.name.toLowerCase()}</a></span>
              ))}.</p>
            : w.length
            ? <p>Nothing called "{q.trim()}" here.{elsewhere ? <> <button className="linkish" onClick={searchEverywhere}>Search everywhere</button> for {elsewhere} {elsewhere === 1 ? 'match' : 'matches'}.</> : ''}</p>
            : knownCount === 0 && unknownCount > 0
              ? <p>Nobody in the guild knows any of these yet. <button className="linkish" onClick={() => setShowUnknown(true)}>Show all {unknownCount}</button> to see what there is to learn.</p>
              : <p>No recipes here yet. They arrive from Battle.net every hour once someone has the profession, and from the addon.</p>}
        </div>
      )}
    </div>
  )
}

function Strip<K extends string>({ label, items, current, dimEmpty = false }: {
  label: string; items: { key: K; name: string; href: string; crafts: Craft[] }[]; current: K; dimEmpty?: boolean
}) {
  // On a narrow screen the strip scrolls sideways: bring the current one into view (Main hand is off to the right).
  const ref = useRef<HTMLElement>(null)
  useEffect(() => {
    const nav = ref.current
    const on = nav?.querySelector<HTMLElement>('[aria-current="page"]')
    if (nav && on && nav.scrollWidth > nav.clientWidth) {
      nav.scrollLeft += on.getBoundingClientRect().left - nav.getBoundingClientRect().left - (nav.clientWidth - on.offsetWidth) / 2
    }
  }, [current])
  return (
    <nav className="pf-strip" aria-label={label} ref={ref}>
      {items.map((s) => {
        const list = [...s.crafts].sort(better)
        const known = list.find((c) => c.who.length)
        return (
          <a key={s.key} href={s.href} aria-current={s.key === current ? 'page' : undefined} className={dimEmpty && !list.length ? 'na' : undefined}>
            <Icon craft={known ?? list[0]} size={34} faded={!known} /><span>{s.name}</span>
          </a>
        )
      })}
    </nav>
  )
}

// ---------- Search everything ----------

function SearchResults({ crafts, cat, q, mine, onClear }: { crafts: Craft[]; cat: Catalogue | null; q: string; mine: Set<string>; onClear: () => void }) {
  const [all, setAll] = useState(false)
  const w = words(q)
  const hits = crafts.filter((c) => matches(c.name, w)).sort((a, b) => Number(b.who.length > 0) - Number(a.who.length > 0) || better(a, b))
  // Recipes the guild knows that take a matching reagent ("arcanite bar"): what can be made with it.
  const reagentIds = new Set(Object.entries(cat?.reagents ?? {}).filter(([, [name]]) => matches(name, w)).map(([id]) => Number(id)))
  const named = new Set(hits.map((c) => c.key))
  const usedIn = reagentIds.size ? crafts.filter((c) => c.who.length && !named.has(c.key) && c.reagents.some(([id]) => reagentIds.has(id))).sort(better) : []
  const LIMIT = 60
  const shown = all ? hits : hits.slice(0, LIMIT)
  const byProf = new Map<string, Craft[]>()
  for (const c of shown) byProf.set(c.profession, [...(byProf.get(c.profession) ?? []), c])
  const groups = [...byProf.entries()].map(([name, list]) => ({ name, crafts: list, href: profHref(name) }))
  const oneReagent = reagentIds.size === 1 ? cat?.reagents[[...reagentIds][0]!]?.[0] : undefined
  if (usedIn.length) groups.push({ name: `Made with ${oneReagent ?? `"${q.trim()}"`}`, crafts: usedIn.slice(0, 40), href: '' })
  const knownHits = hits.filter((c) => c.who.length).length

  return (
    <div className="pf-results">
      <p className="pf-results-head" role="status">
        {hits.length
          ? <>{hits.length} {hits.length === 1 ? 'recipe matches' : 'recipes match'} "{q.trim()}". {knownHits ? (knownHits === hits.length ? (hits.length === 1 ? 'The guild knows it.' : 'The guild knows them all.') : `The guild knows ${knownHits}.`) : (hits.length === 1 ? 'Nobody in the guild knows it yet.' : 'Nobody in the guild knows them yet.')}</>
          : usedIn.length ? <>No recipe is called "{q.trim()}", but the guild can make things with it.</> : <>No recipe matches "{q.trim()}". Try part of a name, like "runecloth" or "healing".</>}
        {' '}<button className="linkish" onClick={onClear}>Clear the search</button>
      </p>
      {groups.length > 0 && <Browser groups={groups} cat={cat} mine={mine} showProfession />}
      {!all && hits.length > LIMIT && <p><button className="button ghost small" onClick={() => setAll(true)}>Show all {hits.length}</button></p>}
    </div>
  )
}

// ---------- The list and the tooltip beside it ----------

function Browser({ groups, cat, mine, pick, hashBase, showProfession = false }: {
  groups: { name: string; crafts: Craft[]; href?: string }[]; cat: Catalogue | null; mine: Set<string>; pick?: string; hashBase?: string; showProfession?: boolean
}) {
  const wide = useWide()
  const all = groups.flatMap((g) => g.crafts)
  const [sel, setSel] = useState<string | null>(() => (pick && all.some((c) => c.key === pick) ? pick : null))
  const listRef = useRef<HTMLDivElement>(null)
  const picked = sel ? all.find((c) => c.key === sel) : undefined
  // On a wide screen the first recipe shows beside the list until one is picked.
  const shown = picked ?? (wide ? all[0] : undefined)

  // The recipe picked goes in the address (replacing it, so no history entry per click): a link to share.
  useEffect(() => {
    if (!hashBase) return
    const next = sel?.startsWith('r') ? `${hashBase}/${sel}` : hashBase
    if (location.hash !== next) history.replaceState(null, '', next)
  }, [sel, hashBase])
  // Opened from a shared link: bring the recipe into view.
  useEffect(() => {
    if (pick) listRef.current?.querySelector<HTMLElement>(`[data-key="${CSS.escape(pick)}"]`)?.scrollIntoView({ block: 'center' })
  }, []) // eslint-disable-line react-hooks/exhaustive-deps

  const onKey = (e: React.KeyboardEvent) => {
    const rows = [...(listRef.current?.querySelectorAll<HTMLButtonElement>('.pf-row') ?? [])]
    const i = rows.indexOf(document.activeElement as HTMLButtonElement)
    if (i < 0) return
    if (e.key === 'Escape' && sel) { setSel(null); return }
    const j = e.key === 'ArrowDown' ? i + 1 : e.key === 'ArrowUp' ? i - 1 : e.key === 'Home' ? 0 : e.key === 'End' ? rows.length - 1 : null
    if (j === null || j < 0 || j >= rows.length) return
    e.preventDefault()
    rows[j]!.focus()
    if (wide) setSel(rows[j]!.dataset.key ?? null)
  }

  return (
    <div className="pf-browser">
      <div className="pf-list" ref={listRef} onKeyDown={onKey}>
        {groups.map((g) => (
          <section key={g.name} className="pf-group" aria-label={g.name}>
            <h3 className="pf-group-head">
              {g.href ? <a href={g.href}>{g.name}</a> : g.name} <span className="pf-group-count">{g.crafts.length}</span>
            </h3>
            <ul>
              {g.crafts.map((c) => (
                <li key={c.key}>
                  <Row craft={c} mine={mine} on={shown?.key === c.key} expanded={sel === c.key} showProfession={showProfession} controls={wide ? 'pf-detail' : `pf-inline-${c.key}`}
                    onClick={() => setSel(sel === c.key && !wide ? null : c.key)} />
                  {!wide && sel === c.key && <div className="pf-inline" id={`pf-inline-${c.key}`}><Detail craft={c} cat={cat} mine={mine} /></div>}
                </li>
              ))}
            </ul>
          </section>
        ))}
      </div>
      {wide && (
        <aside className="pf-detail" id="pf-detail" aria-label="Recipe details">
          {shown ? <Detail craft={shown} cat={cat} mine={mine} /> : null}
        </aside>
      )}
    </div>
  )
}

function Row({ craft: c, mine, on, expanded, showProfession, controls, onClick }: {
  craft: Craft; mine: Set<string>; on: boolean; expanded: boolean; showProfession: boolean; controls: string; onClick: () => void
}) {
  const who = [...c.who].sort((a, b) => Number(mine.has(b.c.id)) - Number(mine.has(a.c.id)))
  const MAX = 3
  return (
    <button className={`pf-row pq${c.quality} ${c.who.length ? '' : 'unknown'} ${on ? 'on' : ''}`} data-key={c.key} aria-expanded={expanded} aria-controls={controls} onClick={onClick}>
      <Icon craft={c} size={38} faded={!c.who.length} />
      <span className="pf-row-text">
        <span className={`pf-name pq${c.quality}`}>{c.name}</span>
        <span className="pf-row-sub">{showProfession ? `${c.profession}, ` : ''}{subLine(c)}</span>
      </span>
      <span className="pf-row-who">
        {who.length === 0 && <span className="pf-nobody">Nobody yet</span>}
        {who.slice(0, MAX).map(({ c: ch }) => (
          <span key={ch.id} className={`pf-who ${mine.has(ch.id) ? 'mine' : ''} ${ch.member_id ? '' : 'guest'}`} style={{ '--cls': classById(ch.class_id)?.color } as React.CSSProperties}>
            <i aria-hidden="true" />{ch.name.split(' ')[0]}{mine.has(ch.id) ? <span className="sr-only"> (yours)</span> : null}
          </span>
        ))}
        {who.length > MAX && <span className="pf-who more">+{who.length - MAX}<span className="sr-only"> more</span></span>}
      </span>
    </button>
  )
}

/** A game icon in its frame, rimmed in the item's quality colour; greyed when nobody in the guild makes it. */
function Icon({ craft, size, faded = false }: { craft: Craft | undefined; size: number; faded?: boolean }) {
  return (
    <span className={`pf-icon pq${craft?.quality ?? 1} ${faded ? 'faded' : ''}`} style={{ '--size': `${size}px` } as React.CSSProperties}>
      {craft && <img src={iconUrl(craft.icon)} alt="" width={size} height={size} loading="lazy" decoding="async" />}
    </span>
  )
}

const TIP_COLOURS: Record<string, string> = { g: '#1eff00', y: '#ffd100', r: '#ff2020', q0: '#9d9d9d' }

/** The recipe as the game's tooltip shows it, then its reagents and who can make it. */
function Detail({ craft: c, cat, mine }: { craft: Craft; cat: Catalogue | null; mine: Set<string> }) {
  const { data } = useApp()
  const [tips, setTips] = useState<Record<string, TipLine[]> | null>(null)
  const [tipFail, setTipFail] = useState(false)
  useEffect(() => {
    let live = true
    if (c.id) loadTooltips().then((t) => live && setTips(t), () => live && setTipFail(true))
    return () => { live = false }
  }, [c.id])
  // Reagents a profession makes link to that recipe.
  const makers = useMemo(() => {
    const m = new Map<number, { key: string; profession: string }>()
    for (const r of cat?.recipes ?? []) if (r.i && !r.x && !m.has(r.i)) m.set(r.i, { key: `r${r.id}`, profession: r.p })
    return m
  }, [cat])
  const lines: TipLine[] = (c.id ? tips?.[c.id] : undefined) ?? (c.text ? [[c.text, 'y']] : [])
  const waiting = !!c.id && !tips && !tipFail && !c.text
  const who = [...c.who].sort((a, b) => Number(mine.has(b.c.id)) - Number(mine.has(a.c.id)) || b.p.skill - a.p.skill)

  return (
    <article className={`pf-tip pq${c.quality}`} aria-label={c.name}>
      <header className="pf-tip-head">
        <Icon craft={c} size={52} />
        <div>
          <h3 className={`pf-tip-name pq${c.quality}`}>{c.name}</h3>
          <div className="pf-tip-from">{c.profession}{c.category ? `, ${c.category}` : ''}</div>
        </div>
      </header>
      <div className="pf-tip-lines">
        {waiting && <div className="pf-tip-line pf-tip-wait">Reading the tooltip…</div>}
        {lines.map(([text, colour, right], i) => (
          <div key={i} className={`pf-tip-line ${right ? 'split' : ''}`} style={colour ? { color: TIP_COLOURS[colour] ?? colour } : undefined}>
            <span>{text}</span>{right ? <span>{right}</span> : null}
          </div>
        ))}
        {c.makes ? <div className="pf-tip-line">Makes {c.makes} at a time</div> : null}
        {!c.catalogued && <div className="pf-tip-line" style={{ color: TIP_COLOURS.q0 }}>The game named this recipe, but Blizzard's recipe data has nothing by that name.</div>}
      </div>

      {c.reagents.length > 0 && (
        <section className="pf-tip-section">
          <h4>Reagents</h4>
          <ul className="pf-reagents">
            {c.reagents.map(([id, n]) => {
              const r = cat?.reagents[id]
              const made = makers.get(id)
              const inner = (
                <>
                  <span className={`pf-icon pq${r?.[1] ?? 1}`} style={{ '--size': '32px' } as React.CSSProperties}>
                    <img src={iconUrl(r?.[2])} alt="" width={32} height={32} loading="lazy" />
                    {n > 1 && <span className="pf-icon-count" aria-hidden="true">{n}</span>}
                  </span>
                  <span className={`pf-reagent-name pq${r?.[1] ?? 1}`}>{n > 1 ? <span className="sr-only">{n} </span> : null}{r?.[0] ?? `Item ${id}`}</span>
                </>
              )
              return (
                <li key={id}>
                  {made
                    ? <a className="pf-reagent" href={`${profHref(made.profession)}/${made.key}`} title={`Made with ${made.profession}: see the recipe`}>{inner}</a>
                    : <span className="pf-reagent">{inner}</span>}
                </li>
              )
            })}
          </ul>
        </section>
      )}

      <section className="pf-tip-section">
        <h4>{who.length > 1 ? `Who can make it (${who.length})` : 'Who can make it'}</h4>
        {who.length ? (
          <ul className="pf-makers">
            {who.map(({ c: ch, p }) => (
              <li key={ch.id} title={charSummary(data, ch, p)}>
                <span className="pf-maker-name" style={{ '--cls': classById(ch.class_id)?.color } as React.CSSProperties}>{ch.name}</span>
                <span className="pf-maker-skill">{p.skill || ''}</span>
                <span className="pf-maker-player">{mine.has(ch.id) ? 'you' : ch.member_id ? memberName(data, ch.member_id) : 'not on the site yet'}</span>
              </li>
            ))}
          </ul>
        ) : (
          <p className="pf-tip-none">Nobody in the guild knows this yet.</p>
        )}
      </section>

      <a className="pf-tip-wowhead" href={wowheadUrl({ item: c.item, spell: c.spell, name: c.name })} target="_blank" rel="noreferrer">
        {c.who.length ? 'More on Wowhead' : 'Where to learn it, on Wowhead'}
      </a>
    </article>
  )
}
