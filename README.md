# Fantasy Force

The website of Fantasy Force, a Horde guild in World of Warcraft: Forever: who's in it, their mains and alts, professions, events with sign-ups, when everyone plays, and how the classes and roles balance out. Members sign in with Discord and bring their characters in from the Fantasy Force addon (or add them by hand). Officers approve newcomers, set ranks, post events and keep private notes.

## Pages

- **Roster:** everyone, with their main and alts, level, rank, professions and local time. Search and filter by class, role or rank.
- **Kill on sight** (members): the guild's list of enemy players to attack on sight, as wanted posters with a threat level (Pest, Menace, Public enemy), where they were last seen and why. Marking one broadcasts it to the guild's Discord, previewed live as you type; changing it edits the post and clearing it greys the post out. Marks you make in game (`/ff kos`) go out by themselves the next time the site reads your remembered saved file (after a `/reload` or logging out, with the site open; a checkbox on the page turns this off). Older marks, and guildmates' marks your addon synced, are offered for one-click broadcast instead, and each card copies the `/ff kos` line that adds the mark to your addon. Each mark is a contract filed by whoever made it, with an optional bounty in gold a kill: kills are logged on the card (**Got 'em**) or with the post's **I killed them** button in Discord, counted on the card and the post, and each one is announced as a reply to the post that pings the contract's filer (with the bounty owed). A group kill counts once and credits everyone: name who was with you when logging it (or add the same group as last time in one click), and anyone else in on it presses **I was in on it** within half an hour, or **I killed them** in Discord within a few minutes, to join it rather than log another. A kill can be taken back by its killer or an officer, and anyone credited can say **Not me**. Anyone may change or clear a mark; its marker or an officer may delete it.
- **Raids** (members): attendance over the last 4, 8 or all raids, and each raid's bosses and loot, from the addon. Pick a member to see their loot.
- **Professions:** a recipe book in the game's own look: every recipe with its real icon and quality colour, and the game's tooltip (stats, reagents, and who in the guild can make it, with their skill). Browse by profession, by gear slot (a character-window layout: what the guild can craft for your Head, Chest or Main hand), or potions, food and other supplies; search every recipe and reagent; show the recipes nobody knows yet. A picked recipe's link can be shared. Guildmates not on the site yet count too.
- **Guild bank** (members): the guild bank or bank alt's bags and bank, searchable by tab, with gold.
- **Links:** the Discord invite and handy guides, guild rules and loot policy; officers edit them in place.
- **Events:** raids and other events. Members sign up with a character and a role (Going, Maybe or Can't make it), and each event shows tanks, healers and DPS against what's needed. The event form previews the Discord post.
- **Availability:** each member paints the hours they usually play. The guild heat map and the best three-hour raid times show in each viewer's own time zone.
- **Class balance:** tanks, healers and DPS among mains, how many players can fill each role on any character, and every class's mains and alts.
- **My characters:** your profile (name, time zone) and characters. Drop the addon's saved file here to bring every character in, with level, race, spec and professions. Pick one as your main.
- **Officers:** approve or turn away new sign-ins, set ranks and join dates, keep officer-only notes, see the in-game guild list (and who isn't on the site yet), edit ranks and guild settings.

## The addon

`addon/FantasyForce/` is a small addon for WoW Forever. It records each character you log in on (level, class, race, spec, professions, guild rank) and the guild's in-game roster into its saved file, `World of Warcraft\_forever_\WTF\Account\<ACCOUNT>\SavedVariables\FantasyForce.lua`, written when you log out or type `/reload`. `/ff` opens its window (guild bank, crafting, guild, kill on sight); it talks only to guildmates' addons, over the guild's hidden addon channel. In game it also keeps the guild's kill-on-sight list: `/ff kos` marks your target (or an enemy player who just attacked you, from the notice that pops up), and every guildmate with the addon sees a skull on that player's portrait and nameplate. It never records officer notes. `addon/example-FantasyForce.lua` is a sample file for trying the import.

**Force Favors** (`addon/FantasyForce/Favors.lua`, design in `docs/design/guild-currency.md`) is the guild's currency for deeds, for pride and roleplay: nothing spends it. Each award is vouched for by someone other than the one it pays: the receiver's addon credits a Tithe mail it takes from the mailbox (1 per item kind an open ask or raid supply wanted, 2 for the one that finishes an ask), the asker's addon credits the crafter for a craft request made and thanked, or marked done (2: the asker's Thank button after the crafter's Made it, or their own Done), an officer awards any member with `/ff favors give <name> <n> - <reason>` or the Guild tab's right-click, and a kill of a kill-on-sight player pays its killer 2 (once an hour each). Every award is a record with a deed line, shared with the guild like the Tithe (the `F` payload in `Sync.lua`), so a member's total is the sum of their records; records older than about 60 days fold into one earlier total per member, at the same weekly reset on every client. Ranks run by lifetime total from Recruit to Legend of the Force. The total shows on the window's header (click it for the Chronicle, `/ff favors`), the minimap button's tooltip and the Guild tab's Favors and This week columns; after each Tuesday reset one online officer's addon heralds the week's top three in guild chat (Options switches it off for the guild). The coin and rank banner that play as awards arrive are `FavorsFx.lua`.

**Publishing it on CurseForge** (once): create a CurseForge account and a new WoW project named Fantasy Force, and note its project id. Under the GitHub repo's Settings > Secrets and variables > Actions, add the variable `CF_PROJECT_ID` and the secret `CF_API_KEY` (a CurseForge API token, from your CurseForge account's API tokens page). Then each release is a tag: `git tag addon-v1.0.0 && git push --tags`, and the workflow packages the addon and uploads it, so members' CurseForge app updates it.

## Try the demo

```
npm install
npm run dev
```

Without Supabase settings the site runs as a demo: an example guild kept in your browser. Use "Viewing as" in the top bar to see it as a visitor, a member, an officer, or someone waiting for approval.

## Going live

It's free: Supabase's free tier holds the data and handles Discord sign-in, and GitHub Pages hosts the site.

1. **Supabase project.** Sign up at supabase.com, then create a new project. Under **SQL Editor**, paste all of `supabase/schema.sql` and press Run. Under **Project Settings > API**, copy the **Project URL** and the **anon public** key.
2. **Discord app.** At discord.com/developers/applications, create a New Application. Under **OAuth2**, copy the Client ID and reset/copy the Client Secret, then add this redirect: `https://YOUR-PROJECT.supabase.co/auth/v1/callback`.
3. **Discord in Supabase.** In Supabase under **Authentication > Sign In / Providers > Discord**, turn it on and paste the Client ID and Secret.
4. **Your site's address.** In Supabase under **Authentication > URL Configuration**, set the Site URL to where the site will live (for example `https://yourname.github.io/guild-roster/`) and add it to the Redirect URLs.
5. **Publish.** Push this folder to a GitHub repo. Under **Settings > Pages**, set Source to **GitHub Actions**. Under **Settings > Secrets and variables > Actions > Variables**, add `SUPABASE_URL` and `SUPABASE_ANON_KEY`. Each push to `master` then rebuilds the site.
6. **Make yourself Guild Master.** Sign in on the site once, then run in Supabase's SQL Editor:
   ```sql
   update public.members set rank_id = (select id from public.ranks order by sort limit 1)
   where display_name = 'YourDiscordName';
   ```
   Everything else (guild name, realm, ranks, approving members) is done on the site's Officers page.
7. **Discord bot** (optional). Events post themselves in a Discord channel with **Tank**, **Healer**, **DPS** and **Can't make it** buttons, keep their sign-up counts up to date, and get a reminder reply an hour before they start that pings everyone going. Kill-on-sight marks made on the site are broadcast too. It reuses the sign-in Discord app. In short: make the app's bot and invite it to your server; copy the channel id; add the `SUPABASE_ACCESS_TOKEN` GitHub secret and the four `DISCORD_*` Supabase secrets; run the **Deploy the Discord bot and Battle.net sync** workflow; set the app's Interactions Endpoint URL; paste `supabase/discord-bot.sql` into the SQL Editor. Step by step, with every button's name: [`supabase/DISCORD-SETUP.md`](supabase/DISCORD-SETUP.md).
8. **Battle.net sync** (optional, after the Discord bot). Every hour the site reads the guild from Blizzard's API: the Officers page's in-game guild list becomes Blizzard's roster (with race, portrait, last login and professions), and characters on the site get their level, race and professions, matched by full name. Officers can also press **Sync from Battle.net**. Guildmates not on the site yet show at the bottom of the Roster (to members), and their recipes count on Professions. Members press **Link Battle.net** on My characters and log in with Blizzard: their characters in the guild come in by themselves, proven theirs, and their site rank follows their in-game rank (officers pick which in-game rank each site rank stands for, on the Officers page). To switch it on: at develop.battle.net > **API Access** > **Create Client**, make a client, with the redirect URL `https://YOUR-PROJECT.supabase.co/functions/v1/bnet-link`; in Supabase under **Edge Functions > Secrets** add `BLIZZARD_CLIENT_ID` and `BLIZZARD_CLIENT_SECRET`; run the **Deploy the Discord bot and Battle.net sync** workflow; paste `supabase/blizzard-sync.sql` into the SQL Editor. The guild's name and region on the Officers page must match the game. Blizzard updates a character when its player logs out, and has nothing for characters under level 10 (they still show, with level and class). The addon still brings what Blizzard doesn't have: the guild bank, raids, kill on sight, and public notes.

## Who can see and change what

The rules live in the database (`supabase/schema.sql`), so they hold whatever the website does.

- **Anyone:** the guild, approved members and their characters, availability, events and sign-ups.
- **Signed in:** your own profile, characters and week. Once approved, you can sign up for events with your own characters.
- **Officers** (any rank marked Officer): all of the above for anyone, plus approvals, ranks, events, and officer notes. Only officers can read officer notes.
- Nobody can change their own rank.

## Code

Vite, React and TypeScript. `src/store/` is the one data layer, with two backends: `demo.ts` (the browser) and `supabase.ts` (live). `src/wow.ts` holds classes, specs, roles and class colours. `npm test` runs the unit tests and `npm run build` makes `dist/`.

The Discord bot is two Supabase Edge Functions, no always-on server: `supabase/functions/discord-interactions` (Discord's Interactions Endpoint: checks Discord's signature, turns a button press into a sign-up) and `supabase/functions/discord-announce` (posts, edits and deletes the event and kill-on-sight posts and sends reminders; only the guild's own database may call it, with the secret in `discord_state`). Database triggers call it through `pg_net` when an event, a sign-up or a kill-on-sight mark changes, and a `pg_cron` job every 5 minutes for reminders; edits are held to one per event every 5 seconds. The logic is in `supabase/functions/_shared/`, plain TypeScript the functions import and vitest tests (the site imports `message.ts` too, so its Discord previews are the real payloads); `npm run check:functions` type-checks it. Its SQL is in `supabase/discord-bot.sql` and, the same, in `schema.sql`. `.github/workflows/deploy-functions.yml` deploys the functions when they change on `master`.

The Battle.net sync is two more Edge Functions: `supabase/functions/blizzard-sync` (logic in `_shared/blizzard.ts`), called the same way: a `pg_cron` job every hour and the officers' `blizzard_sync_now()`, both through `pg_net` with the secret in `discord_state`. It uses WoW Forever's part of Blizzard's API: namespace `profile-forever-{region}`, characters with no realm (`/profile/wow/character/{first}-{surname}`), guilds at `/data/wow/guild/{guild-slug}/roster`. `supabase/functions/bnet-link` (`_shared/bnetLink.ts`) is "Link Battle.net": the site gets a one-time state from `bnet_link_start()` and sends the member there; it sends them to Blizzard's login (scope `wow.profile`), and with Blizzard's answer (`/profile/user/wow`) keeps their characters in the guild with Blizzard's id (`characters.bnet_id`, which only the functions may set) and gives them the site rank for their in-game rank (`ranks.game_rank`, `bnet_apply_ranks()`, again after every hourly sync). Its SQL is in `supabase/blizzard-sync.sql` and, the same, in `schema.sql`.

The Professions page's recipe catalogue (every WoW Forever recipe with its item, icon, reagents and tooltip) is in `public/data/`, built by `node tools/recipe-catalogue.mjs` from Blizzard's game data (`static-forever-us`, with the `BLIZZARD_*` keys from `.env.local`). Run it again when Forever adds recipes; `src/recipes.ts` reads it.
