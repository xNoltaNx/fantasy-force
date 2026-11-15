// discord-announce: the guild's own database calls it (a trigger through pg_net, and the reminder cron job)
// whenever an event or its sign-ups change, or a kill-on-sight mark is made, changed, cleared or killed. It keeps
// one Discord post per event, and one per mark, in step with the site, and announces each kill of a mark.
//
// Bursts are coalesced in the database (public.discord_claim_sync): at most one post or edit per event every
// few seconds; a change inside that gap makes one caller wait and then edit with everything, the rest skip.

import { eventMessage, isOver, kosKillEdit, kosKillMessage, kosMessage, reminderMessage, type EventView, type KosKillView, type KosView, type ReminderView } from './message.ts'
import { DiscordError, type Db, type Discord } from './rest.ts'

export type AnnounceBody =
  | { kind: 'event'; event_id: string } // created or edited on the site: post it if it isn't up yet
  | { kind: 'counts'; event_id: string } // a sign-up changed: edit the post's counts
  | { kind: 'delete'; message_id: string } // deleted on the site
  | { kind: 'reminders' } // the cron job saw an event starting soon
  | { kind: 'kos'; kos_id: string } // a kill-on-sight mark made, changed or cleared on the site
  | { kind: 'kos_delete'; message_id: string } // a mark deleted on the site
  | { kind: 'kos_kill'; kill_id: string } // a kill of a marked player logged (on the site or with the post's button)
  | { kind: 'kos_kill_edit'; kill_id: string } // someone joined or left a kill

export interface AnnounceDeps {
  db: Db
  discord: Discord
  channelId: string
  /** Where kill-on-sight marks go: their own channel, or the events' one. */
  kosChannelId: string
  /** A role pinged once by each new mark (DISCORD_KOS_ROLE_ID), if set. */
  kosRoleId?: string
  siteUrl: string
  now: () => number
  sleep: (ms: number) => Promise<void>
  log: (...a: unknown[]) => void
}

type Claim = { action: 'now'; post: boolean } | { action: 'wait'; wait_ms: number } | { action: 'skip' }

const MAX_WAITS = 5

export function parseAnnounceBody(x: unknown): AnnounceBody | null {
  if (!x || typeof x !== 'object') return null
  const b = x as Record<string, unknown>
  const str = (v: unknown) => typeof v === 'string' && v.length > 0 && v.length < 100
  if ((b.kind === 'event' || b.kind === 'counts') && str(b.event_id)) return { kind: b.kind, event_id: b.event_id as string }
  if (b.kind === 'delete' && str(b.message_id)) return { kind: 'delete', message_id: b.message_id as string }
  if (b.kind === 'reminders') return { kind: 'reminders' }
  if (b.kind === 'kos' && str(b.kos_id)) return { kind: 'kos', kos_id: b.kos_id as string }
  if (b.kind === 'kos_delete' && str(b.message_id)) return { kind: 'kos_delete', message_id: b.message_id as string }
  if ((b.kind === 'kos_kill' || b.kind === 'kos_kill_edit') && str(b.kill_id)) return { kind: b.kind, kill_id: b.kill_id as string }
  return null
}

/** Checks the caller is our database, then answers at once; the work carries on in `work`. */
export async function announceRequest(deps: AnnounceDeps, req: Request): Promise<{ response: Response; work?: Promise<void> }> {
  if (req.method !== 'POST') return { response: new Response('POST only', { status: 405 }) }
  const secret = req.headers.get('x-hook-secret') ?? ''
  if (!secret || !(await deps.db.rpc<boolean>('discord_hook_ok', { p_secret: secret }))) return { response: new Response('Unauthorized', { status: 401 }) }
  let body: AnnounceBody | null = null
  try { body = parseAnnounceBody(await req.json()) } catch { /* not JSON */ }
  if (!body) return { response: new Response('Bad request', { status: 400 }) }
  const work = handleAnnounce(deps, body).catch((e) => deps.log('discord-announce failed', body, e))
  return { response: new Response('Accepted', { status: 202 }), work }
}

export async function handleAnnounce(deps: AnnounceDeps, body: AnnounceBody): Promise<void> {
  if (body.kind === 'delete') return remove(deps, deps.channelId, body.message_id)
  if (body.kind === 'reminders') return remind(deps)
  if (body.kind === 'kos') return void (await syncKos(deps, body.kos_id))
  if (body.kind === 'kos_kill') return announceKill(deps, body.kill_id)
  if (body.kind === 'kos_kill_edit') return editKill(deps, body.kill_id)
  if (body.kind === 'kos_delete') return remove(deps, deps.kosChannelId, body.message_id)
  return sync(deps, body.event_id, body.kind === 'event')
}

async function sync(deps: AnnounceDeps, eventId: string, post: boolean): Promise<void> {
  for (let waits = 0; waits <= MAX_WAITS; waits++) {
    const claim = await deps.db.rpc<Claim>('discord_claim_sync', { p_event: eventId, p_post: post, p_waiter: waits > 0 })
    if (claim.action === 'skip') return
    if (claim.action === 'wait') {
      await deps.sleep(Math.min(20000, Math.max(250, claim.wait_ms)))
      continue
    }
    try {
      await syncNow(deps, eventId, claim.post)
    } finally {
      await deps.db.rpc('discord_sync_done', { p_event: eventId })
    }
    return
  }
  deps.log('discord-announce gave up waiting for its turn', eventId)
}

const gone = (e: unknown) => e instanceof DiscordError && e.status === 404

/** Make the event's post match the site: edit it, or post it when it isn't up (and the change allows posting). */
async function syncNow(deps: AnnounceDeps, eventId: string, mayPost: boolean): Promise<void> {
  const e = await deps.db.rpc<EventView | null>('discord_event_view', { p_event: eventId })
  if (!e) return
  const msg = eventMessage(e, deps.siteUrl, deps.now())
  if (e.discord_message_id) {
    try {
      await deps.discord.request('PATCH', `/channels/${deps.channelId}/messages/${e.discord_message_id}`, msg)
      return
    } catch (err) {
      if (!gone(err)) throw err
      // The post was deleted in Discord (or the channel changed): forget it; an edit on the site posts it again.
      await deps.db.rpc('discord_set_message', { p_event: eventId, p_message: null })
    }
  }
  if (!mayPost || isOver(e, deps.now())) return
  const sent = await deps.discord.request<{ id: string }>('POST', `/channels/${deps.channelId}/messages`, msg)
  await deps.db.rpc('discord_set_message', { p_event: eventId, p_message: sent.id })
}

async function remove(deps: AnnounceDeps, channelId: string, messageId: string): Promise<void> {
  try {
    await deps.discord.request('DELETE', `/channels/${channelId}/messages/${messageId}`)
  } catch (err) {
    if (!gone(err)) throw err
  }
}

async function remind(deps: AnnounceDeps): Promise<void> {
  const due = await deps.db.rpc<ReminderView[] | null>('discord_claim_reminders', {})
  for (const r of due ?? []) {
    try {
      await deps.discord.request('POST', `/channels/${deps.channelId}/messages`, reminderMessage(r))
    } catch (err) {
      deps.log('reminder failed', r.id, err)
      await deps.db.rpc('discord_unclaim_reminder', { p_event: r.id }) // the next tick tries again, until it starts
    }
  }
}

/**
 * Make a mark's post match the site. Marks change rarely, so instead of the events' coalescing a post is claimed
 * (public.discord_claim_kos_post) so two quick changes can't post it twice; the one posting looks again after,
 * and edits in any change that came while it was posting. Gives back the post's id, when there is one.
 */
async function syncKos(deps: AnnounceDeps, kosId: string): Promise<string | null> {
  const view = () => deps.db.rpc<KosView | null>('discord_kos_view', { p_kos: kosId })
  const k = await view()
  if (!k) return null
  const path = `/channels/${deps.kosChannelId}/messages`
  // post: false, so an edit pings nobody
  const edit = (x: KosView) => deps.discord.request('PATCH', `${path}/${x.discord_message_id}`, kosMessage(x, deps.siteUrl, { roleId: deps.kosRoleId, post: false }))
  if (k.discord_message_id) {
    try {
      await edit(k)
      return k.discord_message_id
    } catch (err) {
      if (!gone(err)) throw err
      await deps.db.rpc('discord_set_kos_message', { p_kos: kosId, p_message: null }) // deleted in Discord: post it again
    }
  }
  if (k.cleared_at) return null // never posted, and no longer kill on sight: nothing to say
  if (!(await deps.db.rpc<boolean>('discord_claim_kos_post', { p_kos: kosId }))) return null
  let sent: { id: string }
  try {
    sent = await deps.discord.request<{ id: string }>('POST', path, kosMessage(k, deps.siteUrl, { roleId: deps.kosRoleId, post: true }))
  } catch (err) {
    await deps.db.rpc('discord_set_kos_message', { p_kos: kosId, p_message: null }) // frees the claim
    throw err
  }
  await deps.db.rpc('discord_set_kos_message', { p_kos: kosId, p_message: sent.id })
  const now = await view()
  if (now && (now.updated_at !== k.updated_at || now.kills !== k.kills)) await edit({ ...now, discord_message_id: sent.id })
  return sent.id
}

const killView = (deps: AnnounceDeps, killId: string) => deps.db.rpc<KosKillView | null>('discord_kos_kill_view', { p_kill: killId })
const sameParty = (a: KosKillView, b: KosKillView) => (a.party ?? []).join('|') === (b.party ?? []).join('|')

/** The mark's post, brought up to date; a failure there doesn't stop the kill being told. */
async function syncKosQuietly(deps: AnnounceDeps, kosId: string, fallback: string | null): Promise<string | null> {
  try {
    return await syncKos(deps, kosId)
  } catch (err) {
    deps.log('kill: the post could not be updated', kosId, err)
    return fallback
  }
}

/**
 * A kill: bring the mark's post up to the new count, then reply to it with the news (pinging the contract's filer).
 * Anyone who joined the kill while it was being posted is edited in after.
 */
async function announceKill(deps: AnnounceDeps, killId: string): Promise<void> {
  const v = await killView(deps, killId)
  if (!v) return // taken back already
  const postId = await syncKosQuietly(deps, v.kos_id, v.kos_message_id)
  const path = `/channels/${deps.kosChannelId}/messages`
  const sent = await deps.discord.request<{ id: string }>('POST', path, kosKillMessage({ ...v, kos_message_id: postId }, deps.siteUrl))
  await deps.db.rpc('discord_set_kill_message', { p_kill: killId, p_message: sent.id })
  const now = await killView(deps, killId)
  if (now && !sameParty(now, v)) await deps.discord.request('PATCH', `${path}/${sent.id}`, kosKillEdit(now, deps.siteUrl))
}

/** Someone joined or left a kill: its announcement names who's in on it now, and the post who got the last kill. */
async function editKill(deps: AnnounceDeps, killId: string): Promise<void> {
  const v = await killView(deps, killId)
  if (!v) return
  await syncKosQuietly(deps, v.kos_id, null)
  if (!v.discord_message_id) return // still being posted: that edits it in
  try {
    await deps.discord.request('PATCH', `/channels/${deps.kosChannelId}/messages/${v.discord_message_id}`, kosKillEdit(v, deps.siteUrl))
  } catch (err) {
    if (!gone(err)) throw err // deleted in Discord: nothing to edit
  }
}
