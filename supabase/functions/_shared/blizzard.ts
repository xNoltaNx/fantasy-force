// blizzard-sync: brings the guild in from Blizzard's API (the Armory's data) every hour, and when an officer
// presses "Sync from Battle.net". The in-game guild list (ingame_roster) becomes Blizzard's roster, with each
// character's race, portrait, last login and professions; characters already on the site get their level, race
// and professions brought up to date (matched by full name).
//
// WoW Forever's part of the API: namespace profile-forever-{region}, and characters have no realm: they are
// /profile/wow/character/{first}-{surname}, guilds /data/wow/guild/{guild-slug}. Blizzard updates a character
// when its player logs out, and has nothing for characters under level 10 (404): the roster still lists them.

import type { Db, Fetch } from './rest.ts'

export interface BlizzardDeps {
  db: Db
  fetch: Fetch
  clientId: string
  clientSecret: string
  now: () => number
  log: (...a: unknown[]) => void
}

export interface Recipe { name: string; spell?: number; item?: number; recipe?: number }
export interface Profession { name: string; skill: number; max: number; recipes?: Recipe[] }

/** A line of ingame_roster.members (src/types.ts InGameMember). */
export interface RosterMember {
  id?: number // Blizzard's character id (from the Battle.net sync)
  name: string
  rank: string
  rank_index: number
  level: number | null
  class_id: string
  note: string
  online: boolean
  last_online_days: number | null
  race?: string
  portrait?: string
  professions?: Profession[]
}

/** What blizzard_state() hands over: where to look, and what's on the site now. */
export interface SyncState {
  guild: { name: string; region: string }
  ingame: RosterMember[] | null
  characters: { id: string; name: string; level: number | null; race: string; professions: Profession[]; bnet_id?: number | null }[]
}

export interface CharacterUpdate { id: string; level: number | null; race: string; professions: Profession[] }

// ----- Blizzard's shapes (only what's used) -----

interface Ref { id: number }
export interface ApiRosterMember {
  character: { id?: number; name: string; surname?: string; slug?: string; level: number; playable_class: Ref; playable_race: Ref; key?: { href: string } }
  rank: number
}
export interface ApiCharacter { level?: number; race?: Ref; character_class?: Ref; last_login_timestamp?: number }
interface ApiTier { skill_points?: number; max_skill_points?: number; known_recipes?: { name: string; id?: number }[] }
interface ApiProfession { profession: { name: string }; tiers?: ApiTier[]; skill_points?: number; max_skill_points?: number }
export interface ApiProfessions { primaries?: ApiProfession[]; secondaries?: ApiProfession[] }
export interface ApiMedia { assets?: { key?: string; value: string }[] }

/** One guild member's extra detail (level 10 and up); null where Blizzard had nothing. */
export interface Detail { character: ApiCharacter | null; professions: ApiProfessions | null; media: ApiMedia | null }

// Forever's ids (static-forever namespace) to the site's (src/wow.ts).
const CLASSES: Record<number, string> = { 1: 'warrior', 2: 'paladin', 3: 'hunter', 4: 'rogue', 5: 'priest', 7: 'shaman', 8: 'mage', 9: 'warlock', 11: 'druid' }
const RACES: Record<number, string> = { 1: 'human', 2: 'orc', 3: 'dwarf', 4: 'nightelf', 5: 'undead', 6: 'tauren', 7: 'gnome', 8: 'troll', 95: 'skyborne', 96: 'skyborne' }

export const classId = (id: number | undefined) => CLASSES[id ?? 0] ?? ''
export const raceId = (id: number | undefined) => RACES[id ?? 0] ?? ''

/** "Fantasy Force" -> "fantasy-force", as Blizzard slugs names. */
export function slug(name: string): string {
  return name.trim().toLowerCase().replace(/['’]/g, '').replace(/\s+/g, '-')
}

export const fullName = (c: { name: string; surname?: string }) => `${c.name} ${c.surname ?? ''}`.trim()

/** A character's professions, recipes by name with Blizzard's recipe id: not Wowhead's spell id, but the key into the
 *  site's recipe catalogue (public/data/recipes.json), which has each one's item, icon and reagents. */
export function professionsFrom(p: ApiProfessions | null): Profession[] | null {
  if (!p) return null
  return [...(p.primaries ?? []), ...(p.secondaries ?? [])].map((x) => {
    const tiers = x.tiers ?? []
    const top = tiers.reduce<ApiTier | undefined>((a, t) => (!a || (t.max_skill_points ?? 0) > (a.max_skill_points ?? 0) ? t : a), undefined)
    const known = new Map<string, Recipe>()
    for (const r of tiers.flatMap((t) => t.known_recipes ?? [])) if (r.name && !known.has(r.name)) known.set(r.name, { name: r.name, ...(r.id ? { recipe: r.id } : {}) })
    const recipes = [...known.values()].sort((a, b) => a.name.localeCompare(b.name))
    return {
      name: x.profession.name,
      skill: top?.skill_points ?? x.skill_points ?? 0,
      max: top?.max_skill_points ?? x.max_skill_points ?? 0,
      ...(recipes.length ? { recipes } : {}),
    }
  })
}

/** Blizzard's professions over what the site had: Blizzard's skills and list; recipes the addon knew stay (with their
 *  Wowhead ids), and get Blizzard's recipe id when Blizzard lists them too. */
export function mergeProfessions(old: Profession[], fresh: Profession[]): Profession[] {
  return fresh.map((f) => {
    const o = old.find((x) => x.name.toLowerCase() === f.name.toLowerCase())
    if (!o?.recipes?.length) return f
    const byName = new Map(o.recipes.map((r) => [r.name.toLowerCase(), r]))
    for (const r of f.recipes ?? []) {
      const had = byName.get(r.name.toLowerCase())
      byName.set(r.name.toLowerCase(), had ? { ...had, ...(r.recipe ? { recipe: r.recipe } : {}) } : r)
    }
    return { ...f, recipes: [...byName.values()].sort((a, b) => a.name.localeCompare(b.name)) }
  })
}

const DAY = 86_400_000

/** Blizzard's roster as the site's in-game guild list. Rank names and public notes come from the addon's last list. */
export function rosterFrom(members: ApiRosterMember[], details: Map<string, Detail>, old: RosterMember[] | null, now: number): RosterMember[] {
  const before = new Map((old ?? []).map((m) => [m.name.toLowerCase(), m]))
  const rankNames = new Map((old ?? []).map((m) => [m.rank_index, m.rank]))
  return members.map((m) => {
    const name = fullName(m.character)
    const was = before.get(name.toLowerCase())
    const d = details.get(name.toLowerCase())
    const login = d?.character?.last_login_timestamp
    const portrait = d?.media?.assets?.find((a) => a.key === 'avatar' || /-avatar\.jpg$/.test(a.value))?.value
    const professions = professionsFrom(d?.professions ?? null) ?? was?.professions
    return {
      ...(m.character.id ? { id: m.character.id } : {}),
      name,
      rank: rankNames.get(m.rank) || (m.rank === 0 ? 'Guild Master' : `Rank ${m.rank}`),
      rank_index: m.rank,
      level: m.character.level ?? null,
      class_id: classId(m.character.playable_class?.id),
      note: was?.note ?? '',
      online: false, // Blizzard doesn't say who's online
      last_online_days: login ? Math.max(0, Math.floor((now - login) / DAY)) : (was?.last_online_days ?? null),
      race: raceId(m.character.playable_race?.id) || was?.race || '',
      ...(portrait || was?.portrait ? { portrait: portrait ?? was?.portrait } : {}),
      ...(professions ? { professions } : {}),
    }
  })
}

/** The site's characters that Blizzard knows better (by Blizzard id once linked, else by full name): level, race and professions; only those that changed. */
export function characterUpdates(chars: SyncState['characters'], roster: RosterMember[], details: Map<string, Detail>): CharacterUpdate[] {
  const byName = new Map(roster.map((m) => [m.name.toLowerCase(), m]))
  const byId = new Map(roster.filter((m) => m.id).map((m) => [m.id!, m]))
  const out: CharacterUpdate[] = []
  for (const c of chars) {
    const m = (c.bnet_id ? byId.get(c.bnet_id) : undefined) ?? byName.get(c.name.trim().toLowerCase())
    if (!m) continue
    const fresh = professionsFrom(details.get(m.name.toLowerCase())?.professions ?? null)
    const u: CharacterUpdate = {
      id: c.id,
      level: m.level ?? c.level,
      race: m.race || c.race,
      professions: fresh ? mergeProfessions(c.professions ?? [], fresh) : (c.professions ?? []),
    }
    if (u.level !== c.level || u.race !== c.race || JSON.stringify(u.professions) !== JSON.stringify(c.professions ?? [])) out.push(u)
  }
  return out
}

// ----- Talking to Blizzard -----

export class BlizzardError extends Error {
  readonly status: number
  constructor(status: number, message: string) {
    super(message)
    this.status = status
  }
}

export async function token(deps: Pick<BlizzardDeps, 'fetch' | 'clientId' | 'clientSecret'>): Promise<string> {
  const res = await deps.fetch('https://oauth.battle.net/token', {
    method: 'POST',
    headers: { Authorization: `Basic ${btoa(`${deps.clientId}:${deps.clientSecret}`)}`, 'Content-Type': 'application/x-www-form-urlencoded' },
    body: 'grant_type=client_credentials',
  })
  const body = (await res.json().catch(() => ({}))) as { access_token?: string }
  if (!res.ok || !body.access_token) {
    throw new BlizzardError(res.status, res.status === 401 ? 'Battle.net turned down the client id and secret: check BLIZZARD_CLIENT_ID and BLIZZARD_CLIENT_SECRET.' : `Battle.net sign-in failed (${res.status}).`)
  }
  return body.access_token
}

export function api(deps: Pick<BlizzardDeps, 'fetch'>, region: string, bearer: string) {
  const host = `https://${region}.api.blizzard.com`
  const namespace = `profile-forever-${region}`
  /** The JSON, or null on a 404 (Blizzard has nothing there). */
  return async <T>(path: string): Promise<T | null> => {
    for (let attempt = 0; ; attempt++) {
      const res = await deps.fetch(`${host}${path}?namespace=${namespace}&locale=en_US`, { headers: { Authorization: `Bearer ${bearer}` } })
      if (res.status === 404) return null
      if (res.status === 429 && attempt < 2) { await new Promise((r) => setTimeout(r, 1000)); continue }
      if (!res.ok) throw new BlizzardError(res.status, `Battle.net ${res.status} on ${path}`)
      return (await res.json()) as T
    }
  }
}

/** Runs `fn` over `items`, `width` at a time. */
async function pool<T, R>(items: T[], width: number, fn: (x: T) => Promise<R>): Promise<R[]> {
  const out: R[] = new Array(items.length)
  let next = 0
  await Promise.all(Array.from({ length: Math.min(width, items.length) }, async () => {
    while (next < items.length) { const i = next++; out[i] = await fn(items[i]!) }
  }))
  return out
}

/** Below this Blizzard keeps no character profile. */
export const MIN_PROFILE_LEVEL = 10

export async function runSync(deps: BlizzardDeps): Promise<{ members: number; detailed: number; characters: number }> {
  const state = await deps.db.rpc<SyncState>('blizzard_state', {})
  const region = (state.guild.region || 'us').toLowerCase()
  const get = api(deps, region, await token(deps))
  const guildSlug = slug(state.guild.name)
  const roster = await get<{ members: ApiRosterMember[] }>(`/data/wow/guild/${encodeURIComponent(guildSlug)}/roster`)
  if (!roster) throw new BlizzardError(404, `Battle.net has no guild "${state.guild.name}" (${region.toUpperCase()}). Check the guild's name and region on the Officers page.`)

  const details = new Map<string, Detail>()
  await pool(roster.members.filter((m) => m.character.level >= MIN_PROFILE_LEVEL), 4, async (m) => {
    const s = m.character.slug ?? slug(fullName(m.character))
    const base = `/profile/wow/character/${encodeURIComponent(s)}`
    const [character, professions, media] = await Promise.all([
      get<ApiCharacter>(base), get<ApiProfessions>(`${base}/professions`), get<ApiMedia>(`${base}/character-media`),
    ])
    details.set(fullName(m.character).toLowerCase(), { character, professions, media })
  })

  const members = rosterFrom(roster.members, details, state.ingame, deps.now())
  const characters = characterUpdates(state.characters, members, details)
  await deps.db.rpc('blizzard_save', { p_members: members, p_characters: characters })
  return { members: members.length, detailed: [...details.values()].filter((d) => d.character).length, characters: characters.length }
}

/** Checks the caller is the guild's database (the hourly job or an officer's "Sync now"), answers at once, syncs in `work`. */
export async function blizzardRequest(deps: BlizzardDeps, req: Request): Promise<{ response: Response; work?: Promise<void> }> {
  if (req.method !== 'POST') return { response: new Response('POST only', { status: 405 }) }
  const secret = req.headers.get('x-hook-secret') ?? ''
  if (!secret || !(await deps.db.rpc<boolean>('discord_hook_ok', { p_secret: secret }))) return { response: new Response('Unauthorized', { status: 401 }) }
  const work = runSync(deps)
    .then((r) => deps.log('blizzard-sync', r))
    .catch(async (e: unknown) => {
      deps.log('blizzard-sync failed', e)
      const message = e instanceof Error ? e.message : String(e)
      await deps.db.rpc('blizzard_failed', { p_message: message.slice(0, 500) }).catch((x: unknown) => deps.log('blizzard_failed failed', x))
    })
  return { response: new Response('Syncing', { status: 202 }), work }
}
