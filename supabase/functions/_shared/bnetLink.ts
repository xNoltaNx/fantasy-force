// bnet-link: "Link Battle.net" on My characters. The site asks the database for a one-time state
// (bnet_link_start), then sends the member's browser here with ?start=<state>; we send them on to Blizzard's
// login, and Blizzard sends them back here with ?code=&state=. Blizzard's answer is proof of which WoW Forever
// characters are theirs: those in the guild join their characters (bnet_link_finish), and their site rank then
// follows their in-game rank (bnet_apply_ranks, run again by every hourly sync). Back to the site with
// ?bnet=<outcome>#/me. Nothing of the member's Battle.net login is kept.

import { api, classId, fullName, raceId, runSync, slug, token, type ApiRosterMember, type BlizzardDeps, type SyncState } from './blizzard.ts'

export interface LinkDeps extends BlizzardDeps {
  /** This function's own address, as registered with Blizzard as a redirect URL. */
  selfUrl: string
  siteUrl: string
}

/** A character Blizzard says is the member's, and in the guild. */
export interface LinkedCharacter { bnet_id: number; name: string; level: number; class_id: string; race: string; rank_index: number }

interface UserCharacter { id: number; name: string; surname?: string; level: number; playable_class?: { id: number }; playable_race?: { id: number } }
interface UserProfile { wow_accounts?: { characters?: UserCharacter[] }[] }

export type LinkOutcome = 'linked' | 'none' | 'cancelled' | 'expired' | 'error'

/** The member's Forever characters that are in the guild's roster, with their in-game rank. */
export function guildCharacters(profile: UserProfile, roster: ApiRosterMember[]): LinkedCharacter[] {
  const rankOf = new Map(roster.filter((m) => m.character.id).map((m) => [m.character.id!, m.rank]))
  return (profile.wow_accounts ?? []).flatMap((a) => a.characters ?? [])
    .filter((c) => rankOf.has(c.id))
    .map((c) => ({
      bnet_id: c.id, name: fullName(c), level: c.level, class_id: classId(c.playable_class?.id), race: raceId(c.playable_race?.id),
      rank_index: rankOf.get(c.id)!,
    }))
}

export function backToSite(siteUrl: string, outcome: LinkOutcome, count = 0): Response {
  const u = new URL(siteUrl)
  u.searchParams.set('bnet', outcome)
  if (count) u.searchParams.set('n', String(count))
  u.hash = '#/me'
  return new Response(null, { status: 302, headers: { Location: u.href } })
}

const STATE = /^[0-9a-f]{32,128}$/

export async function linkRequest(deps: LinkDeps, req: Request): Promise<{ response: Response; work?: Promise<void> }> {
  if (req.method !== 'GET') return { response: new Response('GET only', { status: 405 }) }
  const q = new URL(req.url).searchParams

  // 1. From the site: on to Blizzard's login.
  const start = q.get('start')
  if (start) {
    if (!STATE.test(start)) return { response: new Response('Bad request', { status: 400 }) }
    const auth = new URL('https://oauth.battle.net/authorize')
    auth.search = new URLSearchParams({ client_id: deps.clientId, scope: 'wow.profile', state: start, redirect_uri: deps.selfUrl, response_type: 'code' }).toString()
    return { response: new Response(null, { status: 302, headers: { Location: auth.href } }) }
  }

  // 2. Back from Blizzard.
  if (q.get('error')) return { response: backToSite(deps.siteUrl, 'cancelled') }
  const code = q.get('code'), state = q.get('state') ?? ''
  if (!code || !STATE.test(state)) return { response: backToSite(deps.siteUrl, 'error') }
  try {
    const tok = await deps.fetch('https://oauth.battle.net/token', {
      method: 'POST',
      headers: { Authorization: `Basic ${btoa(`${deps.clientId}:${deps.clientSecret}`)}`, 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({ grant_type: 'authorization_code', code, redirect_uri: deps.selfUrl }).toString(),
    })
    const user = ((await tok.json().catch(() => ({}))) as { access_token?: string }).access_token
    if (!tok.ok || !user) throw new Error(`Battle.net login exchange failed (${tok.status})`)

    const state0 = await deps.db.rpc<SyncState>('blizzard_state', {})
    const region = (state0.guild.region || 'us').toLowerCase()
    const profile = await api(deps, region, user)<UserProfile>('/profile/user/wow')
    const roster = await api(deps, region, await token(deps))<{ members: ApiRosterMember[] }>(`/data/wow/guild/${encodeURIComponent(slug(state0.guild.name))}/roster`)
    const chars = guildCharacters(profile ?? {}, roster?.members ?? [])

    const done = await deps.db.rpc<{ ok: boolean; error?: string }>('bnet_link_finish', { p_state: state, p_characters: chars })
    if (!done?.ok) return { response: backToSite(deps.siteUrl, 'expired') }
    if (!chars.length) return { response: backToSite(deps.siteUrl, 'none') }
    // Their new characters' professions, and their rank, from a full sync in the background.
    const work = runSync(deps).then(() => {}, (e: unknown) => deps.log('bnet-link: sync after linking failed', e))
    return { response: backToSite(deps.siteUrl, 'linked', chars.length), work }
  } catch (e) {
    deps.log('bnet-link failed', e)
    return { response: backToSite(deps.siteUrl, 'error') }
  }
}
