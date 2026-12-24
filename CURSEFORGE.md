# Fantasy Force

**A guild window for World of Warcraft: Forever.** It shows your guild's bank, who can craft what, and every guildmate's main and alts. It shows who the guild is saving which reagents for, and the raid supplies it's farming towards. It thanks members for their deeds in Force Favors. It keeps the guild's shared lists of players: kill on sight, toxic, and GOATED for the good ones. It can even rewrite your chat in your race's accent, and say in-character RP lines at a press. Open it anywhere with `/ff` or the minimap button.

Fantasy Force was made for the Horde guild of the same name, but it works in **any guild**. Each feature gets better as more of your guild installs it, because the addon shares information only with guildmates who also run it. It uses the guild's hidden addon channel and never whispers, public channels or other guilds.

### Quick start
1. Type `/ff` to open the window, or click the minimap button.
2. Open each of your professions once, so the guild can see what you make.
3. Type `/ff main` on your main.
4. Met someone worth remembering? Target them and type `/ff kos`, `/ff toxic` or `/ff goat`, and why.

Every command is at the bottom of this page, and in game with `/ff help`.

---

## What it does in game

### 🏦 Guild bank, from anywhere
Forever has no guild bank, so most guilds keep a **bank alt**. An officer presses **Set bank alt** on that character (or types `/ff bankalt`), confirms, and its bags and bank are shared with the whole guild. It works on an officer's alt too, so the bank alt needn't be an officer itself.
- Any guildmate can browse the bank at any time, even when the bank alt is offline. Items are grouped in one logical order, so the bank is easy to read: trade goods by profession (herbs, metal and stone, cloth, leather, enchanting, cooking, elemental), consumables by kind (flasks, elixirs, potions, food and drink, bandages, stones and oils, scrolls), weapons and then armour by slot, recipes by profession, bags, quest items and keys, other, and grey junk last. The **Guild Bank view** shows it as tabs down the side (Trade goods, Consumables, Gear, Recipes, Other, each with its count), each kind under its own small header, every item once as a big slot with its total; or switch to a list that sorts by name, rarity, level or count.
- **The Guild Bank window:** when the bank alt opens the bank, that same view opens right beside the game's bank window, in the game's own frame. Click an item to take a stack to your bags, drag one out, or drop things from your bags on it to put them in the bank; shift-click links, hover shows the tooltip, and a search box finds anything. It doesn't matter where things sit in the bank: the view stays tidy either way. It closes with the bank. In a fight it waits until you're out of combat to move anything. Untick **Open the Guild Bank view at the bank** in Options if you'd rather not have it.
- **Sort** keeps the bank alt's real bags and bank in that same order, so the window and the bags match: a broom beside the bags and bank windows (in the Guild Bank window's corner, on the Bank tab, or `/ff sort`) moves things into place one at a time, stacking partial stacks together and filling herb, enchanting and other special bags with what fits them first. Each kind (herbs, cloth, potions ...) starts its own row in the bags and the bank, so they read at a glance; when the bank is nearly full, the big sections keep their own rows first and the rest packs tight. Never in combat; it stops cleanly if you pick something up or close the bank. Tick **Sort the bank when I open it** in Options to have it sort itself each time the bank alt opens the bank.
- Each item shows how many there are, where they are (Bags 12, Bank 38) and what changed since the last scan ("+20 since 2 days ago").
- **Ask** on any item asks the bank alt for it by mail: say how many, and it's waiting at their next mailbox visit, ready to send with one click, even if they were offline when you asked.
- The **Mine** view adds up the bags and banks of every character on your account, so you can see which alt holds your Thorium Bars without logging in to each one. Mine is private and is never shared.

### 🔨 Crafting: who can make what
Open each of your professions once and the addon shares your recipes with the guild.
- Browse every recipe anyone in the guild knows, grouped by profession and searchable by recipe or crafter.
- Each recipe shows its reagents and **everyone who can make it**: online crafters first, with their skill level, a green dot when someone is online, and a **Whisper** button that opens a whisper already asking for it ("Could you make [Thorium Grenade]?"), ready to edit and send. If a crafter is offline but on an alt, the whisper goes to the alt.
- **Craft requests:** ask the guild for something in three steps: pick the recipe, pick a crafter (or "anyone who can make it"), and set the quantity and whether you have the mats. Crafters who can make it get a pop-up near the top of the screen in the game's own crafting toast: the recipe's icon big in its socket, "Craft request" (or "Request for you" when you were the one asked), what and who, with the alert's glow and the recipe toast's sound, plus a chat line ("Craft request: [Thorium Grenade] x10 from Grukka"). Click it to open the request; left alone, it fades after 25 seconds into a glowing count on the minimap button, so nothing is missed. They stack, three at a time. A crafter takes the job with **I'll make it**, and you're told when it's taken ("Claimed") and when it's done ("Made"). Requests reach crafters who log in later and expire after 7 days. Pop-ups wait until you're out of combat; turn them off in Options (the chat line stays).
- **Track mats:** press **Track mats** on a recipe (or `/ff track <recipe>`) and what it takes goes on a tracker under the game's quest tracker, in its look: "Mats", the craft, and each reagent with its icon as have/need ("3/5 Strange Dust"), ticked once you have enough. It counts your bags and bank as you loot. Hover a reagent to see **where to get it**: how many the guild bank holds, your alts' bags and banks, who in the guild makes it, and who can gather or disenchant it (online first). Click a missing one the bank holds to ask the guild bank for it. Once everything's in hand it says **All mats in hand** with an **Ask** button that asks the crafter to make it with your mats; it stays tracked until they've made it. Done with one? The small **X** beside its name takes it off. It folds away like the quest tracker, and each character keeps its own.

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
Mark the ninja looters, scammers and gold sellers on your side, the players you'd rather not group with, with `/ff toxic` on your target, or `/ff toxic ninja looter` to say why (by name: `/ff toxic Jerk Face - ninja looter`).
- Every guildmate with the addon sees a **green toxic badge** on that player's portrait, nameplate and tooltip, with who marked them and why.
- When one is nearby, you **hear coughing and a sad "womp womp"** and chat says who and why: at most once an hour for each player (Options turns it off).
- You're warned when a toxic player **whispers you, invites you, or joins your group**.

### 🐐 GOATED players
Met a great healer, a patient questing partner, or just a good person? Target them and type `/ff goat healed us through BRD`, and the whole guild knows them (by name: `/ff goat Pip Swiftwind - healed us through BRD`).
- A **golden goat** shows on their portrait, nameplate and tooltip, with who marked them and why.
- When one is nearby, a **goat bleats** and chat says why: at most once an hour for each player (Options turns it off).

### 🖱️ Three ways to mark someone
- **Type it.** With a player targeted, everything after `/ff kos`, `/ff toxic` or `/ff goat` is the reason: `/ff toxic ninja looted the Lionheart Helm`. With nobody targeted, give their name, then a dash, then why: `/ff toxic Jerk Face - ninja looter`.
- **Click it.** Their portrait has small faded buttons: a friendly player gets the **toxic** badge at the top left and the **goat** at the top right, an enemy the **skull** at the top left (enemies get kill on sight, never toxic). Click one, type why (or don't), press Enter. Click a badge later to change why or clear it. A **Fantasy Force** menu also marks or clears all three: in the right-click menu where the game allows it, and from its key.
- **Press a key.** Set one for each kind of mark under Key Bindings > Fantasy Force.

### 🌿 Tithe: who the guild is saving what for
The Tithe tab shows who in the guild is saving which reagents, and what the guild is farming for raids.
- **Saving for:** guildmates ask the guild to save items for their professions ("Peacebloom x40, for my Alchemy"), and the count of what they still need keeps itself up to date.
- **Raid supplies:** the consumables every class's main raid roles use in Forever's raids (Barrow Deeps, Hyjal Summit, Onyxia) come built in: flasks, elixirs, food buffs, potions, sharpening stones, oils and bandages, each with a count to stock. Officers change or close any of them, or add their own ("80 Major Healing Potions for Thursday"), all counted against the guild bank.
- **Farm list:** every herb and reagent the goals and asks still need, minus the bank's stock, with who to send each one to: the crafter an officer named, else the bank alt.
- **For you:** what the guild needs that *you* can get: herbs and ores at your gathering skill, leather you can skin, cloth from mobs your level, and supplies your recipes make.
- **Bags and bank:** what you carry or bank that a guildmate wants, and who it's for.
- **Tithes to send:** at a mailbox, a window opens beside the mail window, in the game's own frame, whenever a guildmate wants something you carry: one row each, with their items and why ("asked", "raid supplies"). One click mails each guildmate their items, exact counts, with a note saying what each is for; the big **Send all** at its foot mails everyone in turn. On the bank alt, it lists what guildmates asked the bank for. Close it and a tab on the mail window brings it back.
- **Guildmates could use:** under the rows, the other things you carry that someone in the guild could likely use, even though nobody asked: herbs and cloth an Alchemist or Tailor in the guild works with, armour and weapons a guildmate's class can wear near its level. Click one to pick who gets it.
- **Send anything, to whoever could use it:** at a mailbox, Alt-click any item in your bags (or click one under Guildmates could use) and a small picker opens by it, listing who could likely use it, best first, each with a few words of why: "asked 20", "Alchemist, uses it", "Mage 28, can wear it". Whoever asked comes first and is already picked; online guildmates come before offline ones; never you or your own alts. Nobody likely? It says so, and you can type any guildmate's name instead. Set how many and **Send**: it's mailed with a short note saying what it's for. Soulbound and quest items are never offered.
- **Hover any item in your bags** and its tooltip says who it's for: who's saving it, which raid supply needs it, and the guild's crafters who use it by profession.

### 🪙 Force Favors: the guild's thanks
**Force Favors** ("Favors") are the guild's currency for deeds. Nothing spends them: they're for pride and roleplay. Each one is vouched for by someone other than the player it pays, and comes with a short line in the guild's voice.
- **Tithe:** when a guildmate takes your Tithe mail from their mailbox, their addon credits you: 1 Favor for each item kind their ask (or the raid supplies) still wanted, 2 for the one that finishes an ask. A mail sent back pays nothing.
- **Kill on sight:** strike down a player marked kill on sight and earn 2 (once an hour for each marked player). *"Struck down Itz Shifty, marked kill on sight."*
- **Craft requests:** a request made and thanked, or marked done, pays whoever took the job 2. When your crafter presses **Made it**, a **Thank** button shows on the "Made" pop-up and on the request; if you get it first, press **Done**. *"Made 10 Thorium Grenades for Grukka Bonesaw."*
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

### 🎭 RP lines
One press says an in-character line for the moment, in your character's own voice and your race's words, and casts the spell that goes with it.
- **Your voice:** a short picture wizard finds it: Honorable, Boisterous, Mystic, Spiritual, Cunning, Grim or Jovial. You hear each one as you pick, in your own race's words. Troll, Orc, Tauren, Forsaken and Skyborne each get their own words and accent (da loa, the ancestors, the Earth Mother...), and every class has its own situations besides Hello, Bye, Thanks, Group, Fight, Victory, Grats, Death, Welcome, Recruit and Taunt. Grats congratulates your friendly target by name, or else whoever near you, in your group or in the guild just earned an achievement or a rare drop.
- `/rp` shows one round Fantasy Force icon you can drag anywhere. **Click it** and the situations fan out round it, each with its own game icon: the Hearthstone for Bye, Conjured Crystal Water for a mage's Water, a portal for Portal.
- **The Wheel key:** your RP wheel at the mouse, bound to **T** by default (or **G** if T is taken; never overwrites a key in use). Change it on the voice wizard's last screen, in `/ff options` (Roleplay), in `/rp edit`, or in Key Bindings > Fantasy Force > RP wheel. **Hold it**: the situations fan out round your mouse. Move toward one and let go to say it, with its spell out of combat. Let go in the middle for nothing. **Tap it** and it stays open to click.
- **Casting:** out of combat, Water casts Conjure Water and Intellect casts Arcane Intellect, each saying its own line. In a fight the game blocks addon chat, so spells stay quiet and lines wait till it's over.
- **Nested choices:** Portal opens Orgrimmar, Undercity and Thunder Bluff in a bubble of their own out past the slice, the pie faded behind; a warlock's Demons, a warrior's Stances and your equipment Sets do the same. Hold the wheel key, flick to Portal, on to a city and let go: the portal and its line (in a fight, the portal alone). Or click Portal, then a city. Prefer them round the slice itself? Set Nested choices to Ring in `/rp edit`.
- **Professions:** one slice holds your own: Alchemy, Blacksmithing, Enchanting (and Disenchant), Engineering, Leatherworking, Tailoring, Smelting for a miner, Cooking, First Aid, Fishing and a rogue's Lockpicking, only the ones you know. Flick or click one and its window opens (Fishing and Lockpicking cast), with a line of its own in your voice.
- **Wheel spells:** choose what your pie and wheel hold. **Wheel spells** in `/ff options` (Roleplay) or `/rp edit` lists your spells, each with a tick: untick one and it's off both, its lines kept; tick it and it's back as it was. Untick Professions to take the whole slice off. A few spells left off for room wait there unticked, a hunter's Aspect of the Beast and Track Demons among them. Kept per character.
- **Action bars:** put any situation on a bar as a macro, then a key casts and speaks at once.
- **Buff up:** double-tap the Wheel key and it casts the next buff you need, one each double tap: your own first (a mage's Mage Armor, Ice Armor for Frost; a priest's Inner Fire; a paladin's aura, or Righteous Fury for Protection; then a missing Mana Gem, Healthstone or Soulstone), then your group's (Arcane Intellect on whoever lacks it, or Arcane Brilliance when the whole group is in range and you carry its reagent or have Reagent Economy). Nothing needed: "All buffed." Out of combat only. Want a key just for it? Set **Smart buff key** in `/ff options` (Roleplay), `/rp edit` or Key Bindings; it has none until you do.
- **Click** a situation for a random line (every line comes once before any repeats). **Shift-click** sends it the other way (below), **Alt-click** sends the emote only, and **right-click** picks one from the list.
- **Say or Group:** your lines go to `/say` to start; flip to Group and they go to your party's chat in a party, the raid's in a raid. Click the small chip under the middle ring when you tap your **Wheel key** (not shown on the floating icon's wheel), or flip **Lines to** in `/ff options` (Roleplay) or `/rp edit` (it reads Say, Party or Raid). Kept per character.
- Most lines are an action and speech: the action as an emote ("Kettle taps a tusk and grins."), then the words in a chat bubble over you. With a player targeted, lines that name them come first.
- Lines are spoken or emoted, and many play an animation too (bow, wave, laugh, flex). Taunts always play one, so the Alliance can see it.
- `/rp mage` in a macro says a random Mage line.
- Write your own lines and situations in the editor (`/rp edit`, or right-click the icon), pick each one's icon, and put the built-in ones back any time. Your lines are yours alone.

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
Type `/ff help` to see these in game. `<name>` and `<item>` are yours to fill in, and anything in `[brackets]` is optional. Shift-click an item to put it in a command.

### The window
| Command | What it does |
|---|---|
| `/ff` | Open or close the window |
| `/ff bank` | The guild bank |
| `/ff crafts` | Who can make what, and craft requests |
| `/ff track <recipe>` | Track what a guild craft takes, under the quest tracker (`/ff untrack <recipe>` stops) |
| `/ff guild` | Guildmates and their alts |
| `/ff tithe` | Who the guild is saving what for, and raid supplies |
| `/ff marked` | Who attacked you, and the kill on sight, toxic and GOATED lists |
| `/ff favors` | Your Force Favors and their Chronicle |
| `/ff site` | Put your characters on the guild website |
| `/ff options` | Options |
| `/ff scale` | Put the window back to its usual size (drag its bottom right corner to resize it) |
| `/ff help` | List every command in chat |

### 💀 Kill on sight
| Command | What it does |
|---|---|
| `/ff kos [reason]` | Mark the enemy player you're targeting |
| `/ff kos <name> - <reason>` | Mark a player by name |
| `/ff kos last` | Mark the last enemy player who attacked you |
| `/ff kos clear [name]` | Clear a mark (no name: your target's) |
| `/ff kos list` | List everyone marked kill on sight, in chat |
| `/ff kos alerts off` or `on` | Turn the warnings off or on: a marked player is near, or an enemy attacks you |

### ☣️ Toxic
| Command | What it does |
|---|---|
| `/ff toxic [reason]` | Mark the player you're targeting |
| `/ff toxic <name> - <reason>` | Mark a player by name |
| `/ff toxic clear [name]` | Clear a mark (no name: your target's) |
| `/ff toxic list` | List everyone marked toxic, in chat |

### 🐐 GOATED
| Command | What it does |
|---|---|
| `/ff goat [reason]` | Mark the player you're targeting |
| `/ff goat <name> - <reason>` | Mark a player by name |
| `/ff goat clear [name]` | Clear a mark (no name: your target's) |
| `/ff goat list` | List everyone marked GOATED, in chat |

### 🌿 Tithe
| Command | What it does |
|---|---|
| `/ff tithe ask <item> [count]` | Ask the guild to save an item for you |
| `/ff tithe done <item>` | Got enough: take your ask off the list |
| `/ff tithe cancel <item>` | Changed your mind: take your ask off the list |
| `/ff tithe list` | List everyone's asks, in chat |
| `/ff tithe tips off` or `on` | Hide or show who an item is for, on its tooltip |
| `/ff tithe goal <item> <count>` | Set a raid supply to stock (officers) |

### 🪙 Force Favors
| Command | What it does |
|---|---|
| `/ff favors` | Your Chronicle: every deed, newest first |
| `/ff favors top` | This week's leaders, shown only to you |
| `/ff favors test` | See the animation that plays when Favors arrive |
| `/ff favors give <name> <n> - <reason>` | Award Force Favors (officers) |
| `/ff favors herald off` or `on` | Turn the weekly top three in guild chat off or on (officers) |

### 🗣️ Accents
| Command | What it does |
|---|---|
| `/accent` | Turn your accent on or off |
| `/accent troll`, `orc`, `tauren`, `undead` or `skyborne` | Pick an accent |
| `/accent auto` | Match your character's race |
| `/accent light` or `thick` | How strong it is |
| `/accent chat <type> on` or `off` | Which chats it changes: `say`, `yell`, `guild`, `officer`, `party`, `raid` or `whisper` |
| `/accent status` | Your accent settings, in chat |
| `/accent help` | List the accent commands, in chat |
| `/accent debug` | Details to send us if the accent isn't working |
| `/troll` | Turn the troll accent on or off |
| `/troll <message>` | Say one thing in troll |

### 🎭 RP lines
| Command | What it does |
|---|---|
| `/rp` | Show or hide the RP lines icon |
| `/rp <situation>` | Say a random line: `/rp mage`, `/rp water` (hold Shift: the other chat; hold Alt: the emote only) |
| `/rp <situation> <n>` | Say that situation's line number n |
| `/rp list` | Your situations, in chat |
| `/rp edit` | Add, change or delete lines and situations |
| `/rp voice` | Find your character's voice: Honorable, Boisterous, Mystic, Spiritual, Cunning, Grim or Jovial |
| `/rp restore` | Put the built-in lines back (it asks first) |

### ⚙️ Your character and settings
| Command | What it does |
|---|---|
| `/ff main` | Make this character your main |
| `/ff bankalt` | Make this character the guild bank alt, or stop (officers; it asks first) |
| `/ff sort` | On the bank alt: sort your bags, and your bank while it's open, into the guild bank's order |
| `/ff tags off` or `on` | Hide or show mains in guild chat |
| `/ff minimap off` or `on` | Hide or show the minimap button |
| `/ff loot rare` or `epic` | The lowest quality of raid loot to record |
| `/ff status` | A summary of what's recorded, in chat |
| `/ff reset` | Clear everything the addon has recorded (it asks first) |

### ⌨️ Keys
**Shift+Enter** opens a chat line in your accent while one is on. Set the rest under **Key Bindings > Fantasy Force**: Open Fantasy Force, Mark target kill on sight, Mark last attacker kill on sight, Mark target toxic, Mark target GOATED, Tag menu for target, Accent chat line, and RP wheel.
