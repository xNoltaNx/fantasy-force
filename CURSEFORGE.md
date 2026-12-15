# Fantasy Force

**A guild window for World of Warcraft: Forever.** It shows your guild's bank, who can craft what, and every guildmate's main and alts. It shows who the guild is saving which reagents for, and the raid supplies it's farming towards. It thanks members for their deeds in Force Favors. It keeps shared kill-on-sight and toxic lists of players, and it can rewrite your chat in your race's accent. Open it anywhere with `/ff` or the minimap button.

Fantasy Force was made for the Horde guild of the same name, but it works in **any guild**. Each feature gets better as more of your guild installs it, because the addon shares information only with guildmates who also run it. It uses the guild's hidden addon channel and never whispers, public channels or other guilds.

---

## What it does in game

### 🏦 Guild bank, from anywhere
Forever has no guild bank, so most guilds keep a **bank alt**. An officer presses **Set bank alt** on that character (or types `/ff bankalt`), confirms, and its bags and bank are shared with the whole guild. It works on an officer's alt too, so the bank alt needn't be an officer itself.
- Any guildmate can browse the bank at any time, even when the bank alt is offline. Items are sorted into categories (Consumables, Trade Goods, Armor, Weapons, Recipes...) and can be sorted by name, rarity, level or count, or shown as a grid of bag slots.
- Each item shows how many there are, where they are (Bags 12, Bank 38) and what changed since the last scan ("+20 since 2 days ago").
- **Ask** on any item asks the bank alt for it by mail: say how many, and it's waiting at their next mailbox visit, ready to send with one click, even if they were offline when you asked.
- The **Mine** view adds up the bags and banks of every character on your account, so you can see which alt holds your Thorium Bars without logging in to each one. Mine is private and is never shared.

### 🔨 Crafting: who can make what
Open each of your professions once and the addon shares your recipes with the guild.
- Browse every recipe anyone in the guild knows, grouped by profession and searchable by recipe or crafter.
- Each recipe shows its reagents and **everyone who can make it**: online crafters first, with their skill level, a green dot when someone is online, and a **Whisper** button that opens a whisper already asking for it ("Could you make [Thorium Grenade]?"), ready to edit and send. If a crafter is offline but on an alt, the whisper goes to the alt.
- **Craft requests:** ask the guild for something in three steps: pick the recipe, pick a crafter (or "anyone who can make it"), and set the quantity and whether you have the mats. Crafters who can make it get a small notice on screen ("Craft request: [Thorium Grenade] x10 from Grukka"). A crafter takes the job with **I'll make it**, and you're told when it's taken and when it's done. Requests reach crafters who log in later and expire after 7 days. Notices wait until you're out of combat.

### 👥 Guild roster with mains and alts
- A full guild list grouped by **main with its alts underneath**, with columns for role (Tank, Healer, DPS), class, level and rank. Filter by online, class, role or rank; your filters are remembered. Search by name, main, profession, zone or public note. With alts hidden, a player who's online on an alt still shows, under their main.
- Hover a name for professions and skill, zone or last seen, public note, and officer note (if your rank can see it). Click to whisper.
- **Mains in guild chat:** when a guildmate talks on an alt, your chat shows their main in front: `(Morwen) anyone up for Strat?`. Their message isn't changed for anyone else. Turn it off with `/ff tags off`.
- Hover a guildmate in the world and the tooltip adds "Alt of Morwen", or "Alts: Bob (60), Jim (42)", plus their professions.
- Set your main with `/ff main`. Until you do, the addon uses your highest-level character.

### 💀 Kill on sight (world PvP)
Keep a guild-wide list of the enemy players who keep ganking you.
- **Mark someone:** target them and type `/ff kos`, or add why: `/ff kos ganks lowbies at the Crossroads`. By name: `/ff kos Itz Shifty - ganker`. You can also use a key binding, the Fantasy Force tag menu, or the Marked tab's list of who attacked you. Only enemies can be marked.
- **Get attacked:** when an enemy player hits you, a notice appears ("Attacked by Itz Shifty", with level, race, class and guild) and its **Mark KOS** button works during the fight. `/ff kos last` or its key marks whoever attacked you last. Drag the notice where you like; clicks elsewhere on it go through to the world. Battlegrounds, arenas and duels are ignored.
- **See them coming:** every guildmate with the addon sees a **red skull** on that player's portrait and nameplate. The tooltip says who marked them and why. The first time a marked player shows up, a chat warning plays with the raid warning sound: *"Kill on sight: Itz Shifty (32 Night Elf Druid, <DYNASTY>) is here: ganker"*.
- The Marked tab lists who attacked you this session, the guild's full KOS list, its toxic list and its GOATED list, searchable by name, guild, reason or who marked them. The three icons at the top filter it to the lists you pick. Click a player to see the details, edit the reason, or mark or clear them.

### ☣️ Toxic players
Mark the ninja looters, scammers and gold sellers, of either faction, with `/ff toxic` on your target, or `/ff toxic ninja looter` to say why (by name: `/ff toxic Jerk Face - ninja looter`).
- Every guildmate with the addon sees a **green toxic badge** on that player's portrait, nameplate and tooltip, with who marked them and why.
- When one is nearby, you **hear coughing and a sad "womp womp"** and chat says who and why: at most once an hour for each player (Options turns it off).
- You're warned when a toxic player **whispers you, invites you, or joins your group**.

### 🐐 GOATED players
Met a great healer, a patient questing partner, or just a good person? Target them and type `/ff goat healed us through BRD`, and the whole guild knows them (by name: `/ff goat Pip Swiftwind - healed us through BRD`).
- A **golden goat** shows on their portrait, nameplate and tooltip, with who marked them and why.
- When one is nearby, a **goat bleats** and chat says why: at most once an hour for each player (Options turns it off).

### 🖱️ Tag anyone from their portrait
A **Fantasy Force** menu marks or clears kill on sight, toxic and GOATED, and adds a reason: in the right-click menu where the game allows it, and on Forever from a small button on their portrait.

### 🌿 Tithe: who the guild is saving what for
The Tithe tab shows who in the guild is saving which reagents, and what the guild is farming for raids.
- **Saving for:** guildmates ask the guild to save items for their professions ("Peacebloom x40, for my Alchemy"), and the count of what they still need keeps itself up to date.
- **Raid supplies:** the consumables every class's main raid roles use in Forever's raids (Barrow Deeps, Hyjal Summit, Onyxia) come built in: flasks, elixirs, food buffs, potions, sharpening stones, oils and bandages, each with a count to stock. Officers change or close any of them, or add their own ("80 Major Healing Potions for Thursday"), all counted against the guild bank.
- **Farm list:** every herb and reagent the goals and asks still need, minus the bank's stock, with who to send each one to: the crafter an officer named, else the bank alt.
- **For you:** what the guild needs that *you* can get: herbs and ores at your gathering skill, leather you can skin, cloth from mobs your level, and supplies your recipes make.
- **Bags and bank:** what you carry or bank that a guildmate wants, and who it's for.
- **Tithes to send:** at a mailbox, a list beside the mail window of who wants what you carry. One click mails each guildmate their items, exact counts, with a note saying what each is for; **Send all** mails everyone in turn. On the bank alt, it lists what guildmates asked the bank for. A long list scrolls, so it never grows past the mail window.
- **Hover any item in your bags** and its tooltip says who it's for: who's saving it, which raid supply needs it, and the guild's crafters who use it by profession.

### 🪙 Force Favors: the guild's thanks
**Force Favors** ("Favors") are the guild's currency for deeds. Nothing spends them: they're for pride and roleplay. Each one is vouched for by someone other than the player it pays, and comes with a short line in the guild's voice.
- **Tithe:** when a guildmate takes your Tithe mail from their mailbox, their addon credits you: 1 Favor for each item kind their ask (or the raid supplies) still wanted, 2 for the one that finishes an ask. A mail sent back pays nothing.
- **Kill on sight:** strike down a player marked kill on sight and earn 2 (once an hour for each marked player). *"Struck down Itz Shifty, marked kill on sight."*
- **Craft requests:** a request made and thanked, or marked done, pays whoever took the job 2. When your crafter presses **Made it**, a **Thank** button shows on the notice and on the request; if you get it first, press **Done**. *"Made 10 Thorium Grenades for Grukka Bonesaw."*
- **Officers** honour a member by hand: `/ff favors give Grukka 5 - leading the Onyxia run`, or right-click them on the Guild tab.
- Favors belong to the player, whichever of their characters earned them. A coin flies to your counter as they arrive, and **ranks** come with your lifetime total: Recruit, Squire (10), Knight of the Force (40), Champion of the Force (120), Hero of the Force (300) and Legend of the Force (750).
- Your total sits on the window's header and the minimap button's tooltip; click it for your **Chronicle**, every deed line newest first. The Guild tab shows everyone's Favors, all time and this week, and a guildmate's tooltip shows their title.
- **The weekly herald:** after Tuesday's reset, one online officer's addon names the week's top three in guild chat. Officers can switch it off for the guild in Options.

### 🗣️ Race accents (just for fun)
Talk like your race. Choose **Troll, Orc, Tauren, Forsaken** or **Skyborne**, in **Light** (a few words swapped) or **Thick** (more words, and now and then a closing line like *"Ya mon!"*, *"Lok'tar!"* or *"Walk with the Earth Mother."*).
- "Hello, are you going to the dungeon?" becomes "Hey mon, are ya goin' to da dungeon?"
- Press **Shift+Enter** to type a line in your accent. Your normal chat box is never touched, so regular chat and slash commands work exactly as before.
- Item links, player names, numbers, raid icons and web addresses are never changed.
- The mail window gets an **Accent** button that rewrites your letter. `/troll <message>` sends a single message in troll.

### 📋 Raid records
While you're in a raid, the addon records attendance, boss kills with who was present, and epic loot (or rares too, with `/ff loot rare`). It keeps the last 60 raids. It stays out of your way while you fight: bag changes, guild messages and skill-ups are gathered and handled a few seconds apart, not each as it comes.

---

## Fantasy Force members: the guild website
The addon also saves your characters (level, class, race, spec, professions, recipes and roles) to its saved-variables file. The **Website** tab (`/ff site`) walks you through bringing that file to the Fantasy Force guild website in three steps, which fills in your roster entry, professions and characters for you. Members of other guilds can skip this tab; everything else works without it.

---

## Good to know
- **No chat spam.** Guild sharing is limited to about one short message a second, so it can't flood the channel or disconnect you.
- **Officer notes are never saved or shared.**
- Your own bags and banks stay private unless that character is the bank alt.
- Recipes only appear after you open each profession window once. The game only lists recipes while that window is open.
- Built for WoW: Forever's "First Last" character names.

## Commands
| Command | What it does |
|---|---|
| `/ff` | Open or close the window |
| `/ff bank` · `/ff crafts` · `/ff guild` · `/ff tithe` · `/ff marked` | Open a specific tab |
| `/ff kos [reason]` · `/ff kos <name> - <reason>` · `/ff kos last` | Mark a player kill on sight |
| `/ff kos clear <name>` | Remove a mark |
| `/ff toxic [reason]` · `/ff toxic <name> - <reason>` · `/ff toxic clear <name>` | Mark (or clear) a toxic player |
| `/ff goat [reason]` · `/ff goat <name> - <reason>` · `/ff goat clear <name>` | Mark (or clear) a GOATED player |
| `/ff tithe ask <item> [count]` | Ask the guild to save an item for you |
| `/ff favors` · `/ff favors top` | Your Force Favors and their Chronicle; this week's leaders, to you only |
| `/ff favors give <name> <n> - <reason>` | Award Force Favors (officers) |
| `/ff main` | Make this character your main |
| `/ff bankalt` | Make this character the guild bank alt (officers; it asks first) |
| `/ff tags off/on` | Hide or show mains in guild chat |
| `/ff minimap off/on` | Hide or show the minimap button |
| `/accent` · `/accent troll` · `/accent thick` | Turn on or set up your accent |
| `/ff help` | List every command in game |
