// "Link Battle.net": the member's browser comes here from the site, goes on to Blizzard's login, and comes back
// here; we keep their guild characters as proven theirs and send them back to the site.

import { linkRequest } from '../_shared/bnetLink.ts'
import { linkDeps } from '../_shared/setup.ts'

Deno.serve(async (req) => {
  const { response, work } = await linkRequest(linkDeps((name) => Deno.env.get(name), fetch), req)
  if (work) {
    if (typeof EdgeRuntime !== 'undefined') EdgeRuntime.waitUntil(work)
    else await work
  }
  return response
})
