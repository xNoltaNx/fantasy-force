# Force Favors, the guild currency

A currency the guild gives members for their deeds: tithing, killing kill-on-sight players, and crafting for
guildmates. Nothing spends it yet; it's for pride and roleplay. The Director's picks (14 Dec):
- **Given by:** the addon, for deeds it can see, plus officers by hand.
- **Receiving it:** a coin flight to the counter for every award, and a banner when you reach a new rank.
- **Extras:** ranks by lifetime total, deed lines, a guild leaderboard, and a weekly herald.

**Name:** Force Favors, "Favors" for short (the Director, 14 Dec). The coin carries the paw from the guild tabard, in its crimson and gold, hung on two ribbon tails the way a knight wore a lady's favor (`tools/make-favor-icon.mjs`, a placeholder until an art pass).

## Deeds and what they pay (first numbers, to tune)

Each award is vouched for by someone other than the one it pays, wherever the game allows it.

| Deed | Seen by | Pays | Limits |
|---|---|---|---|
| Mail that fills an open tithe ask or raid supply | the receiver's addon, when the mail is taken from the mailbox (sender and items are on the mail) | 1 per item kind in the mail that an open ask or goal wanted; 2 when it finishes an ask | counts only what was still wanted |
| A kill on a kill-on-sight player | the killer's addon: PARTY_KILL in the combat log, victim matching a mark's GUID or name (new: the addon doesn't watch for these yet) | 2 | once per marked player per hour |
| A craft request made and thanked, or marked done | the asker's addon, when they press Thank after the crafter's Made it, or Done | 2 | once per request |
| An officer's award | the officer's addon | any whole number, with a reason line | officers only (the roster's officer check) |

A kill is the one deed the earner vouches for themselves. Nothing spends the currency, so that's acceptable for
now; groupmates who see the same PARTY_KILL could co-sign it later.

## How it travels

- Each award is a record: `{ id, to, n, kind, line, by, at }`, synced to the guild like tithes, and stored by
  every member. A member's total is the sum of their records, so nobody can simply say "I have 500".
- Lifetime totals never expire. To keep saved data small, records older than about 60 days fold into one
  "earlier" total per member, the same on every client.

## Ranks (lifetime total)

| From | Title |
|---|---|
| 0 | Recruit |
| 10 | Squire |
| 40 | Knight of the Force |
| 120 | Champion of the Force |
| 300 | Hero of the Force |
| 750 | Legend of the Force |

The title shows on the Guild tab, in the player's tooltip and on the rank-up banner.

## Deed lines

Every award carries one short line in the guild's voice, kept in a Chronicle the member can read. Some examples:
- "Tithed 20 Peacebloom to the Alchemy cause."
- "Struck down Itz Shifty, marked kill on sight."
- "Made 10 Thorium Grenades for Grukka Bonesaw."
- "Honoured by Mira Dawnfeather for leading the Onyxia run."

## Receiving it

- **Every award:** the coin appears mid-screen, spins and flares, then flies into the counter on the /ff window
  header and the minimap icon, with a coin chime. It takes under a second, and it doesn't catch the mouse.
- **A new rank:** a banner across the top with the new title and the coin, for about 3 seconds.
- **Several at once** (logging in to a pile of awards): one flight carrying the total, not a stream.

## Where it shows

- **Counter:** an icon and a number on the /ff window header, and on the minimap button's tooltip.
- **Leaderboard:** a column on the Guild tab, sortable, with this week's and all-time totals.
- **Chronicle:** your deed lines, newest first, from the counter.
- **Weekly herald:** once a week, one online member's addon posts the top three givers in guild chat, in a
  herald's voice. Only one posts: the week is marked as heralded and shared, and the rest stand down.

## Open questions

- Whether the herald waits for an officer to be online, so it always speaks with an officer's addon.
