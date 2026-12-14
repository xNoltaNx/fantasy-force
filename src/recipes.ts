import type { Character, Profession } from './types'
import { PROFESSIONS } from './wow'

// WoW Forever's recipe catalogue (public/data/recipes.json, made from Blizzard's game data by
// tools/recipe-catalogue.mjs), and the guild's recipes matched up with it: every recipe the guild knows gets its
// game icon, quality, slot, reagents and tooltip, and the ones nobody knows yet are there too, for crafters to learn.

/** A recipe as the catalogue has it (short keys keep the file small). */
export interface CatRecipe {
  id: number // Blizzard's recipe id (what the Battle.net sync keeps as Recipe.recipe)
  n: string // name
  p: string // profession
  c: string // the trade skill window's heading it's under
  ic: number // icon (Blizzard file id)
  i?: number // the item it makes
  q?: number // that item's quality, 0 poor … 5 legendary
  inv?: string // where it's worn (Blizzard's inventory type: HEAD, TWOHWEAPON…); none for things not worn
  cls?: number // item class: 0 consumable, 1 container, 2 weapon, 4 armour, 7 trade goods…
  sub?: string // item subclass: Cloth, Axe, Potions…
  il?: number // item level (enchants, which make no item: their best reagent's, so the better ones sort first)
  lv?: number // level required to use it
  d?: string // what it does: enchants (which make no item), and kits, stones, oils and the like (their Use line)
  m?: number // how many one craft makes, when more than one
  r?: [number, number][] // reagents: [item id, how many]
  x?: 1 // Forever doesn't seem to teach it (yet): shown only when someone in the guild knows it
}

export interface Catalogue {
  generated: string
  professions: Record<string, { id: number; icon: number; type: 'primary' | 'secondary'; cats: string[] }>
  recipes: CatRecipe[]
  reagents: Record<string, [name: string, quality: number, icon: number]>
}

/** A tooltip line as the game draws it: text, colour (g green, y gold, r red, q0 grey, or #rrggbb), right-hand text. */
export type TipLine = [text: string, colour?: string, right?: string]

export const QUESTION_ICON = 134400 // the game's question mark
export const iconUrl = (id: number | undefined) => `https://render.worldofwarcraft.com/forever-us/icons/56/${id || QUESTION_ICON}.jpg`

function fetchJson<T>(path: string): Promise<T> {
  return fetch(`${import.meta.env.BASE_URL}${path}`).then((r) => {
    if (!r.ok) throw new Error(`${path}: ${r.status}`)
    return r.json() as Promise<T>
  })
}
let catalogue: Promise<Catalogue> | null = null
let tooltips: Promise<Record<string, TipLine[]>> | null = null
/** The catalogue, fetched once (and again after a failure). */
export function loadCatalogue(): Promise<Catalogue> {
  return (catalogue ??= fetchJson<Catalogue>('data/recipes.json').catch((e) => { catalogue = null; throw e }))
}
/** Every recipe's tooltip lines, by recipe id: fetched the first time a recipe is opened. */
export function loadTooltips(): Promise<Record<string, TipLine[]>> {
  return (tooltips ??= fetchJson<Record<string, TipLine[]>>('data/recipe-tooltips.json').catch((e) => { tooltips = null; throw e }))
}

// ----- Slots and kinds -----

export type SlotKey = 'head' | 'neck' | 'shoulder' | 'back' | 'chest' | 'shirt' | 'wrist' | 'hands' | 'waist' | 'legs' | 'feet' | 'finger' | 'trinket'
  | 'bag' | 'main' | 'off' | 'ranged' | 'ammo'

/** Equipment slots, laid out like the character window: left column, right column, then the weapons along the bottom. */
export const SLOTS: { key: SlotKey; name: string; inv: string[]; side: 'left' | 'right' | 'bottom' }[] = [
  { key: 'head', name: 'Head', inv: ['HEAD'], side: 'left' },
  { key: 'neck', name: 'Neck', inv: ['NECK'], side: 'left' },
  { key: 'shoulder', name: 'Shoulders', inv: ['SHOULDER'], side: 'left' },
  { key: 'back', name: 'Back', inv: ['CLOAK'], side: 'left' },
  { key: 'chest', name: 'Chest', inv: ['CHEST', 'ROBE'], side: 'left' },
  { key: 'shirt', name: 'Shirt', inv: ['BODY', 'TABARD'], side: 'left' },
  { key: 'wrist', name: 'Wrist', inv: ['WRIST'], side: 'left' },
  { key: 'hands', name: 'Hands', inv: ['HAND'], side: 'right' },
  { key: 'waist', name: 'Waist', inv: ['WAIST'], side: 'right' },
  { key: 'legs', name: 'Legs', inv: ['LEGS'], side: 'right' },
  { key: 'feet', name: 'Feet', inv: ['FEET'], side: 'right' },
  { key: 'finger', name: 'Finger', inv: ['FINGER'], side: 'right' },
  { key: 'trinket', name: 'Trinket', inv: ['TRINKET'], side: 'right' },
  { key: 'bag', name: 'Bags', inv: ['BAG', 'QUIVER'], side: 'right' },
  { key: 'main', name: 'Main hand', inv: ['WEAPON', 'TWOHWEAPON', 'WEAPONMAINHAND'], side: 'bottom' },
  { key: 'off', name: 'Off hand', inv: ['WEAPONOFFHAND', 'SHIELD', 'HOLDABLE'], side: 'bottom' },
  { key: 'ranged', name: 'Ranged', inv: ['RANGED', 'RANGEDRIGHT', 'THROWN', 'RELIC'], side: 'bottom' },
  { key: 'ammo', name: 'Ammo', inv: ['AMMO'], side: 'bottom' },
]
const SLOT_OF_INV = new Map(SLOTS.flatMap((s) => s.inv.map((i) => [i, s.key] as const)))
export const slotName = (k: SlotKey | undefined) => SLOTS.find((s) => s.key === k)?.name ?? ''

export type GroupKey = 'potions' | 'elixirs' | 'food' | 'bandages' | 'enchants' | 'enhance' | 'gadgets' | 'trade' | 'camping' | 'other'

/** Everything that isn't worn, the way someone shopping for it would ask. */
export const GROUPS: { key: GroupKey; name: string }[] = [
  { key: 'potions', name: 'Potions' },
  { key: 'elixirs', name: 'Elixirs and flasks' },
  { key: 'food', name: 'Food and drink' },
  { key: 'bandages', name: 'Bandages and cures' },
  { key: 'enchants', name: 'Enchants' },
  { key: 'enhance', name: 'Kits, stones and oils' },
  { key: 'gadgets', name: 'Gadgets and explosives' },
  { key: 'trade', name: 'Trade goods' },
  { key: 'camping', name: 'Camping' },
  { key: 'other', name: 'Fun and other' },
]
export const groupName = (k: GroupKey | undefined) => GROUPS.find((g) => g.key === k)?.name ?? ''

// ----- What goes on gear: enchants, kits, stones and oils, and the slots each goes on -----

/** Gear by slot shows the pieces themselves, or what the guild can put on them. */
export type Mode = 'gear' | 'enchants' | 'kits' | 'stones'
export type FxMode = Exclude<Mode, 'gear'>
export const MODES: { key: Mode; name: string; one: string; many: string; none: string }[] = [
  { key: 'gear', name: 'Gear', one: 'piece', many: 'pieces', none: 'not craftable' },
  { key: 'enchants', name: 'Enchants', one: 'enchant', many: 'enchants', none: 'no enchants' },
  // Armor kits, and the other things fitted for good: scopes, shield spikes, spurs, weapon chains, counterweights.
  { key: 'kits', name: 'Kits', one: 'kit', many: 'kits', none: 'no kits' },
  { key: 'stones', name: 'Stones & oils', one: 'stone or oil', many: 'stones & oils', none: 'weapons only' },
]
export const modeOf = (k: Mode) => MODES.find((m) => m.key === k)!
export const isMode = (s: string | undefined): s is Mode => MODES.some((m) => m.key === s)

/** An enchant, kit, stone or oil: which slots it goes on, what it is ("Armor kit") and what it fits ("bladed weapons"). */
export interface Fx { mode: FxMode; on: SlotKey[]; noun: string; fits: string }

// What the game's text names, and the slots that means. First match wins, so the narrower come first.
const TARGETS: [RegExp, SlotKey[], one: string, many: string][] = [
  [/\b(?:2h|two-handed) (?:weapon|sword|mace|axe|polearm)/i, ['main'], 'two-hand weapon', 'two-hand weapons'],
  [/\bsharp weapon/i, ['main', 'off'], 'bladed weapon', 'bladed weapons'],
  [/\bblunt weapon/i, ['main', 'off'], 'blunt weapon', 'blunt weapons'],
  [/\bmelee weapon/i, ['main', 'off'], 'melee weapon', 'melee weapons'],
  [/\bweapon/i, ['main', 'off'], 'weapon', 'any weapon'],
  [/\boff-?hand/i, ['off'], 'off-hand', 'off-hand items'],
  [/\bshield/i, ['off'], 'shield', 'shields'],
  [/\b(?:bow|gun|crossbow)\b/i, ['ranged'], 'bow or gun', 'bows and guns'],
  [/\bbracers?\b/i, ['wrist'], 'bracer', 'bracers'],
  [/\bchest\b/i, ['chest'], 'chest', 'chest armor'],
  [/\bcloaks?\b/i, ['back'], 'cloak', 'cloaks'],
  [/\bboots\b/i, ['feet'], 'boots', 'boots'],
  [/\bgloves\b/i, ['hands'], 'gloves', 'gloves'],
  [/\b(?:necklace|amulet)s?\b/i, ['neck'], 'necklace', 'necklaces'],
  [/\brings?\b/i, ['finger'], 'ring', 'rings'],
  [/\b(?:helm|head)\b/i, ['head'], 'helm', 'helms'],
  [/\b(?:legs|leggings|pants)\b/i, ['legs'], 'legs', 'legs'],
  [/\bshoulders?\b/i, ['shoulder'], 'shoulders', 'shoulders'],
]
// "…an item worn on the chest, legs, hands or feet": the game's words for slots.
const WORN: Record<string, SlotKey> = {
  head: 'head', neck: 'neck', shoulder: 'shoulder', shoulders: 'shoulder', back: 'back', chest: 'chest', wrist: 'wrist', wrists: 'wrist',
  hands: 'hands', waist: 'waist', legs: 'legs', feet: 'feet',
}
const target = (text: string) => TARGETS.find(([re]) => re.test(text))
const listed = (words: string[]) => (words.length > 1 ? `${words.slice(0, -1).join(', ')} or ${words.at(-1)}` : words[0] ?? '')
const sentence = (s: string) => s.charAt(0).toUpperCase() + s.slice(1)
// "Armor Kits" → "Armor kit"; a heading that says nothing ("Miscellaneous") gives way to what the thing does.
const nounOf = (heading: string, fallback: string) => (/^(misc|other|season|$)/i.test(heading) ? fallback : sentence(heading.replace(/s$/, '').toLowerCase()))

/**
 * Whether a recipe makes something put on gear, and which slots it goes on, read from the catalogue's own words:
 * an enchant by the slot its name gives ("Enchant 2H Weapon - …", "Enchant Boots - …"), the rest by what their Use
 * line says (armor kits "…an item worn on the chest, legs, hands or feet", stones "…sharp weapon…", scopes
 * "Attaches a permanent scope to a bow or gun"). Kits and attachments last; stones and oils last 30 minutes.
 */
export function fxOf(r: Pick<CatRecipe, 'c' | 'i' | 'inv' | 'd'> & { n?: string }): Fx | undefined {
  if (!r.i) {
    const named = r.n?.match(/^Enchant (.+?) - /)?.[1]
    if (!named) return undefined
    const t = target(named) ?? (r.d ? target(r.d) : undefined)
    if (!t) return undefined
    const [, on, one, many] = t
    const noun = on.length === 1 && !['main', 'off', 'ranged'].includes(on[0]!) ? `${slotName(on[0])} enchant` : `${sentence(one)} enchant`
    return { mode: 'enchants', on, noun, fits: many }
  }
  const d = r.d
  if (!d || r.inv) return undefined
  const worn = d.match(/worn on (?:the |an? )?([a-z ,]+?)(?= by\b|\.|$)/i)
  if (worn) {
    const on = [...new Set(worn[1]!.split(/\s*,\s*(?:or\s+|and\s+)?|\s+(?:or|and)\s+/).map((w) => WORN[w.toLowerCase()]).filter((s): s is SlotKey => !!s))]
    if (on.length) return { mode: 'kits', on, noun: nounOf(r.c, 'Kit'), fits: listed(on.map((s) => slotName(s).toLowerCase())) }
  }
  const lasting = /^(?:permanently|attaches)\b/i.test(d)
  const t = target(lasting ? (d.match(/\bto (.+)/i)?.[1] ?? d) : d)
  if (!t || (!lasting && !/\b\d+ min|\blasts\b/i.test(d))) return undefined
  return lasting
    ? { mode: 'kits', on: t[1], noun: nounOf(r.c, 'Attachment'), fits: t[3] }
    : { mode: 'stones', on: t[1], noun: nounOf(r.c, 'Weapon coating'), fits: t[3] }
}

/** Whether a recipe belongs in gear by slot's view of a slot, in a mode: a piece worn there, or something that goes on it. */
export function forSlot(c: Craft, slot: SlotKey, mode: Mode): boolean {
  return mode === 'gear' ? c.slot === slot && !c.fx : c.fx?.mode === mode && c.fx.on.includes(slot)
}

/** Enchants make no item: when the name doesn't say which slot one goes on, the heading it's under does. */
const ENCHANT_SLOT: Record<string, SlotKey> = {
  'Bracer Enchants': 'wrist', 'Chest Enchants': 'chest', 'Cloak Enchants': 'back', 'Weapon Enchants': 'main', 'Two-Handed Weapon Enchants': 'main',
  'Boots Enchants': 'feet', 'Shield Enchants': 'off', 'Glove Enchants': 'hands', 'Off-Hand Enchants': 'off', 'Amulet Enchants': 'neck',
}

/** Where a recipe belongs when browsing: the slot it's worn in (or enchants), or the kind of supply it is. */
export function kindOf(r: Pick<CatRecipe, 'p' | 'c' | 'i' | 'inv' | 'cls' | 'sub' | 'd'> & { n?: string }): { slot?: SlotKey; group?: GroupKey; enchant?: boolean; fx?: Fx } {
  if (r.c === 'Camping') return { group: 'camping' }
  const fx = fxOf(r)
  if (fx?.mode === 'enchants') return { slot: fx.on[0], group: 'enchants', enchant: true, fx }
  const enchantSlot = ENCHANT_SLOT[r.c]
  if (enchantSlot && !r.i) {
    const s = slotName(enchantSlot).toLowerCase()
    return { slot: enchantSlot, group: 'enchants', enchant: true, fx: { mode: 'enchants', on: [enchantSlot], noun: `${sentence(s)} enchant`, fits: s } }
  }
  if (fx) return { group: 'enhance', fx }
  const slot = r.inv ? SLOT_OF_INV.get(r.inv) : undefined
  if (slot) return { slot }
  if (/stones|oils|armor kits|scopes/i.test(r.c) || r.sub === 'Permanent' || r.sub === 'Temporary') return { group: 'enhance' }
  if (r.p === 'First Aid' && /bandages|curatives/i.test(r.c)) return { group: 'bandages' }
  if (r.cls === 0) {
    if (r.sub === 'Potions') return { group: 'potions' }
    if (r.sub === 'Elixirs' || r.sub === 'Flasks') return { group: 'elixirs' }
    if (r.sub === 'Food & Drink') return { group: 'food' }
    if (r.sub === 'Bandages') return { group: 'bandages' }
    if (r.sub === 'Explosives' || r.sub === 'Device') return { group: 'gadgets' }
  }
  if (r.p === 'Engineering' && (r.cls === 15 || r.cls === 0)) return { group: 'gadgets' }
  if (r.cls === 7 || r.cls === 9) return { group: 'trade' }
  return { group: 'other' }
}

// ----- The guild's recipes, matched to the catalogue -----

export interface Known { c: Character; p: Profession }

/** A recipe as the page shows it: the catalogue's entry (or what a member's game told us, if it isn't there), and who in the guild knows it. */
export interface Craft {
  key: string // 'r' + recipe id for the catalogue's; 'u:' + profession + name for the rest
  id?: number
  name: string
  profession: string
  category: string
  icon: number
  quality: number
  item?: number
  spell?: number // from the addon: what Wowhead links to for enchants
  slot?: SlotKey
  group?: GroupKey
  enchant?: boolean
  fx?: Fx // an enchant, kit, stone or oil: the slots it goes on
  inv?: string
  sub?: string
  armor?: boolean // armour of a type (cloth, leather, mail, plate)
  level?: number
  ilvl?: number
  text?: string // what it does, for recipes that make no item
  makes?: number
  reagents: [number, number][]
  catalogued: boolean
  who: Known[] // highest skill first
}

const lower = (s: string) => s.trim().toLowerCase()
// Abilities the game lists among a profession's recipes; not things anyone crafts.
const NOT_RECIPES = new Set(['disenchant', 'smelting', 'prospecting', 'find fish', 'find herbs', 'find minerals', ...PROFESSIONS.map(lower)])

function fromCatalogue(r: CatRecipe): Craft {
  const k = kindOf(r)
  return {
    key: `r${r.id}`, id: r.id, name: r.n, profession: r.p, category: r.c, icon: r.ic, quality: r.q ?? 1, item: r.i, ...k,
    inv: r.inv, sub: r.sub, armor: r.cls === 4 && ['Cloth', 'Leather', 'Mail', 'Plate'].includes(r.sub ?? ''), level: r.lv, ilvl: r.il,
    text: r.i ? undefined : r.d, makes: r.m, reagents: r.r ?? [], catalogued: true, who: [],
  }
}

/** Find a member's recipe in the catalogue: by Blizzard's recipe id, then the item it makes, then its name. */
export function matcher(cat: Catalogue | null) {
  const byId = new Map<number, CatRecipe>()
  const byItem = new Map<number, CatRecipe[]>()
  const byName = new Map<string, CatRecipe[]>()
  for (const r of cat?.recipes ?? []) {
    byId.set(r.id, r)
    if (r.i) byItem.set(r.i, [...(byItem.get(r.i) ?? []), r])
    byName.set(lower(r.n), [...(byName.get(lower(r.n)) ?? []), r])
  }
  // Among namesakes: the same profession's, then one Forever teaches.
  const pick = (list: CatRecipe[] | undefined, profession: string) => list?.slice()
    .sort((a, b) => Number(b.p === profession) - Number(a.p === profession) || Number(!!a.x) - Number(!!b.x))[0]
  return (r: { name: string; recipe?: number; item?: number }, profession: string): CatRecipe | undefined =>
    (r.recipe ? byId.get(r.recipe) : undefined) ?? (r.item ? pick(byItem.get(r.item), profession) : undefined) ?? pick(byName.get(lower(r.name)), profession)
}

/**
 * Every recipe to show: the whole catalogue (but what Forever doesn't teach) with who in the guild knows each, plus
 * the guild's recipes the catalogue doesn't have. Catalogue order: profession, the game's headings, level.
 */
export function buildCrafts(cat: Catalogue | null, chars: Character[]): Craft[] {
  const find = matcher(cat)
  const crafts = new Map<string, Craft>()
  for (const r of cat?.recipes ?? []) if (!r.x) crafts.set(`r${r.id}`, fromCatalogue(r))
  const extra: Craft[] = []
  for (const c of chars) for (const p of c.professions) for (const r of p.recipes ?? []) {
    const hit = find(r, p.name)
    let craft: Craft | undefined
    if (hit) {
      craft = crafts.get(`r${hit.id}`)
      if (!craft) crafts.set(`r${hit.id}`, (craft = fromCatalogue(hit))) // one Forever doesn't seem to teach, yet someone knows it
    } else {
      if (NOT_RECIPES.has(lower(r.name))) continue
      const key = `u:${lower(p.name)}|${lower(r.name)}`
      craft = crafts.get(key)
      if (!craft) {
        craft = { key, name: r.name, profession: p.name, category: '', icon: 0, quality: 1, item: r.item, group: 'other', reagents: [], catalogued: false, who: [] }
        crafts.set(key, craft)
        extra.push(craft)
      }
    }
    if (r.spell && !craft.spell) craft.spell = r.spell
    if (r.item && !craft.item) craft.item = r.item
    if (!craft.who.some((k) => k.c.id === c.id)) craft.who.push({ c, p })
  }
  const order = [...crafts.values()]
  for (const cr of order) cr.who.sort((a, b) => b.p.skill - a.p.skill || Number(b.c.is_main) - Number(a.c.is_main) || a.c.name.localeCompare(b.c.name))
  return order
}

// ----- Words -----

const ARMOR_NOUN: Partial<Record<SlotKey, string>> = {
  head: 'helm', neck: 'necklace', shoulder: 'shoulders', back: 'cloak', chest: 'chest', shirt: 'shirt', wrist: 'bracers', hands: 'gloves',
  waist: 'belt', legs: 'legs', feet: 'boots', finger: 'ring', trinket: 'trinket',
}
const HAND: Record<string, string> = { WEAPON: 'One-hand', TWOHWEAPON: 'Two-hand', WEAPONMAINHAND: 'Main hand', WEAPONOFFHAND: 'Off hand' }

/** What it is, in a few words: "Plate helm", "Two-hand axe", "Wrist enchant", "Weapon stone for blunt weapons", "Agility Food". */
export function kindLabel(c: Craft): string {
  if (c.fx) return c.fx.mode === 'enchants' ? c.fx.noun : `${c.fx.noun} for ${c.fx.fits}`
  if (c.slot) {
    const sub = c.sub && c.sub !== 'Miscellaneous' ? c.sub : ''
    if (c.armor) return `${sub} ${ARMOR_NOUN[c.slot] ?? slotName(c.slot).toLowerCase()}`
    if (c.inv && HAND[c.inv]) return `${HAND[c.inv]} ${(sub || 'weapon').toLowerCase()}`
    if (c.slot === 'off') return c.inv === 'SHIELD' ? 'Shield' : 'Held in off hand'
    if (c.slot === 'ammo') return sub ? `${sub}s` : 'Ammo'
    if (sub) return sub
    const noun = ARMOR_NOUN[c.slot]
    return noun ? noun[0]!.toUpperCase() + noun.slice(1) : slotName(c.slot)
  }
  return c.category || c.profession
}

/** The line under a recipe's name: what it is, the level it needs, how many it makes. */
export function subLine(c: Craft): string {
  return [kindLabel(c), c.level ? `level ${c.level}` : '', c.makes ? `makes ${c.makes}` : ''].filter(Boolean).join(', ')
}

/** Best first: rarer, then higher item level. */
export function better(a: Craft, b: Craft): number {
  return b.quality - a.quality || (b.ilvl ?? b.level ?? 0) - (a.ilvl ?? a.level ?? 0) || a.name.localeCompare(b.name)
}

/** Lower-case words, for search; recipes match when every word is found in the name. */
export function matches(name: string, words: string[]): boolean {
  const n = name.toLowerCase()
  return words.every((w) => n.includes(w))
}
export const words = (q: string) => q.toLowerCase().split(/\s+/).filter(Boolean)
