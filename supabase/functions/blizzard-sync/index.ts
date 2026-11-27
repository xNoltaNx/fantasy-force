// Called only by the guild's own database (the hourly cron job, or an officer's "Sync from Battle.net", through
// pg_net), with the shared secret from public.discord_state. Answers at once and syncs in the background.

import { blizzardRequest } from '../_shared/blizzard.ts'
import { blizzardDeps } from '../_shared/setup.ts'

Deno.serve(async (req) => {
  const { response, work } = await blizzardRequest(blizzardDeps((name) => Deno.env.get(name), fetch), req)
  if (work) {
    if (typeof EdgeRuntime !== 'undefined') EdgeRuntime.waitUntil(work)
    else await work
  }
  return response
})
