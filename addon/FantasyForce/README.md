# FantasyForce

A small addon for World of Warcraft: Forever that quietly records your characters and your guild roster so the Fantasy Force website can import them. In game it shows the guild bank and your guildmates' crafting anywhere, puts a guildmate's main in front of what they say on an alt, can make you talk in your race's accent, and says in-character RP lines at a press. No chat spam.

## What it records

Per character on this account: name, level, class, race, faction, spec (the talent tree with the most points) and points per tree, every profession and secondary skill with its skill level, guild and guild rank.

Recipes: the game only lists them while a profession window is open, so open each profession once on each character (and again after learning new ones), with what each takes (its reagents and counts) where the game says. Only your own: a linked or guild recipe list is never recorded.

Roles: each character's Tank, Healer and Damage, set on the Options tab or by right-clicking your own character on the Guild tab. Until you pick, they follow the spec (the website's rule: Protection warriors and paladins and bear druids tank; Holy paladins and priests, Discipline priests, Restoration shamans and druids heal; any other spec is damage; no spec known, no roles).

Once a minute at most, when the server sends the guild roster: every member's name, rank, level, class, public note and online status (and days since last online). Zones and officer notes (the latter only if your rank may view them) are kept in memory for the Guild tab's tooltips and never saved.

Your own bags and banks: every character on this account, its bags on login and when they change (at most every 10 seconds) and its bank (and reagent bank, on clients that have one) when you open it and while it's open, for the Bank tab's Mine. Private: never sent to anyone unless that character is the bank alt, and kept in `FantasyForceDB.personal`, which the site ignores.

Item facts: the required level, item level and quality of items the windows sort, as the game answers (`FantasyForceDB.itemFacts[id] = { q, r, i }`), so sorting works after login before the game has them again.

Guild bank: when you open it (if this game has one), every tab you can view, with its items (stacks of one item combined per tab) and the gold. Forever may have no guild bank, so use a bank alt instead (below).

Bank alt: once an officer sets a character as the bank alt (Set bank alt, the Options tick or `/ff bankalt`, which ask first), its bags are recorded on login and when they change (at most every 10 seconds), and its bank each time you open it. Officers here means the character is one, or another character on the same account is ranked officer in the guild roster, so an officer's low-rank alt can be the bank alt. Mail it your guild's spare gear and the site shows the bank.

Raids: while you are in a raid group inside a raid instance, one record per raid per day: everyone seen in the raid (checked on entering, on every boss kill and every 10 minutes), each boss kill with who was there, and the loot. Loot is only epic (purple) or better by default; `/ff loot rare` also records rares, `/ff loot epic` goes back. Only the last 60 raids are kept.

## The window

`/ff` (or the round guild icon on the minimap) opens one window, anywhere, with the game's character window sounds as it opens and closes and as you switch tabs. Drag it to move it (it remembers where), and drag the grip in its bottom right corner to make the whole window bigger or smaller, 60% to 150% (it remembers that too; a double right-click on the grip, or `/ff scale`, puts it back to 100%), Escape or `/ff` closes it. On Forever, Escape closes it only outside a fight (in one, use its X): there the window holds the Escape key itself while it's open, because a name in the game's own Escape list breaks the controller. It's the game's own portrait window (gold trim, the guild's icon in the round portrait; on a game without that template, a plain window with the icon as a badge in a thin gold ring); the pages start below the portrait; the header has your character's name (a star on your main) and two small icons: the speech bubble turns your accent on or off (the same as `/accent`), the "i" shows every command. Tabs along the bottom:

Bank and Crafting share one shape, like the game's profession window: a list on the left, the items in the middle under foldable categories (from the item's class: Consumables, Trade goods, Armor by type, Weapons, Bags, Recipes, Quest; else from words in the name; Other last), and the picked one on the right. Both remember what was picked.

Both sort the same way: headers over the middle list, Name, Rarity, Level (required level, else item level; anything not an item last) and Crafters on Crafting or Count on Bank. Click one to sort, again to reverse; each tab remembers its own. Groups (on by default) keeps the categories; off makes one flat list. Each row shows its values in columns under the headers: the quality's word in its colour under Rarity ("Uncommon" in green), the level under Level, the count under Count or Crafters; one too long for its column ends in "...". Items the game hasn't loaded yet are asked for and the list re-sorts when they arrive, keeping the picked row in view. (No Skill sort: the game doesn't say a recipe's skill level.)

- **Bank** (`/ff bank`): the guild bank. Left: All, then each tab (Bags and Bank for a bank alt) with its item count, and the gold. Middle: each item once with its icon, name in its quality colour and count; the small icon beside the search box switches to bag slots and back (the backpack: bag slots; a note: the list; its tooltip says which). Right: the item, how many and where (Bags 12, Bank 38), when it was recorded and by whom, what changed since the scan before ("+20 since 2 days ago"), a real guild bank's last deposits and withdrawals, and Ask. On a bank alt's item, Ask opens a small form (How many, 1 to start; Ask or Cancel) and asks the guild bank by mail: the bank alt's Tithes to send then has a row for you with those items, ready to send, whether or not they were online when you asked (for a real guild bank, Ask starts a whisper to the guild master with the item's link). Hover for the item's tooltip; shift-click links it. On the bank alt's account it shows your own record, otherwise the newest one shared by the guild. The left list has two groups. Guild is the guild bank ("No bank alt yet" until someone sets one). Mine is your own account: All mine (every character's things added up), then each character in its class colour with its item count; hover one for when its bank was last seen, or "Open your bank once". An item's detail there says who has it where ("Kettle: Bags 4, Bank 10; Ember: Bags 2"), and search covers Mine too. At the bottom of the left list, officers have Set bank alt: it asks first ("Share Mira Dawnfeather's bags, bank and gold as the guild bank?", with Confirm and Cancel, naming the bank alt it replaces if there is one), then makes this character the bank alt (Bank alt and a tick when it is; the bank alt keeps the button even if it isn't an officer, and pressing it stops sharing at once), the same as `/ff bankalt` and the Options tick. Members don't see it, and an empty Bank tab tells them "Ask an officer to set the bank alt."
- **Crafting** (`/ff crafts`): who in the guild can make what. Left: All, then each profession with its icon and recipe count. Middle: the recipes with how many can make them (a green dot when one is online); search finds recipes and crafters, Online keeps what someone online can make (remembered). Right: the recipe, what it takes, and everyone who can make it, online first, with level, skill and Whisper (a speech bubble), which opens a whisper already written, "Could you make [Thorium Grenade]?" (with how many when you've requested some), to edit before Enter. Someone offline whose alt is online is whispered on the alt ("... on Pip Ashwhistle?"). Shift-click links. A detail too long for the pane gets a scroll bar beside it.
- **Craft requests** (on Crafting): New request, at the top of the Requests list, walks you through asking the guild in three steps, on a small panel over the right-hand side (the lists stay usable): 1 Recipe (everything someone else in the guild can make, with a search box and a row of professions; online crafters first, each with how many can make it and a green dot when one is online), 2 Crafter ("Anyone who can make it", or one of them: name in class colour, online dot, level and skill, when they were last seen; "Nobody online now: they'll see it when they log in" when nobody is), 3 Details (how many with - and +, 1 to 200; "I have mats"; a short note; a summary line such as "Thorium Grenade x10, mats ready, to Pip"). Back keeps every choice; Send asks. Request, on its own line above a recipe's crafters ("Want it made?"), opens it on step 2 with that recipe picked. One request per recipe per character at a time: asking again for one you've asked for says Update request and changes it (the recipe says Requested, with Cancel). A request to one crafter alerts only them and shows under their For you; others who can make it see it greyed under For others (they can still offer); the asker can change it to everyone with Ask anyone. Requests sits at the top of Crafting's left list: under For you what your characters can make, under For others what was asked of someone else, under Being made what someone has taken, under Yours your own (waiting, to whom, or who's making it). Pick one for I'll make it (everyone sees who took it), Whisper (written: "I can make [Thorium Grenade] x10 for you." when you can), and for the asker Cancel and Done; whoever took it can press Made it. Done or cancelled ones go from every list, but one your crafter marked made stays under Yours for 7 days: "Pip made it." with Thank (2 Force Favors for them, once), then "Thanked". The minimap button and the Crafting tab show how many open requests you can make.
- **Request alerts:** when a request comes in that one of your characters can make, one chat line ("Craft request: [Thorium Grenade] x10 from Grukka, /ff crafts") and a small notice at the top of the screen, below the zone text: the recipe's icon, "Craft request", "Thorium Grenade x10 from Grukka" (a tick when they have the mats). It fades after 8 seconds (not while the mouse is on it); Open shows that request on Crafting > Requests, the X dismisses it. Drag it by its title line to move the notices (they're remembered there); everywhere but its title and buttons, clicks go through to the world. Up to three show at once, the rest as "+2 more requests" (and in chat, three lines then "+2 more craft requests"). The asker gets the same when someone takes theirs ("Pip will make your Robe of the Archmage") and when they've made it ("Pip made your Robe of the Archmage"); the made-it notice has Thank (2 Force Favors for the crafter), and its chat line ends "Thank them: /ff crafts", which opens on that request. In the first minutes after login, new requests make one line instead ("2 craft requests: /ff crafts"). Never in combat: the notices and their sound wait for the fight to end. Each request alerts once. Options > Chat: Request alerts (the notices; the chat line always comes) and Alert sound (a soft sound with them), both on. A request goes to whoever is online and is passed on to crafters who log in later, like the rest; it's dropped after 7 days.
- **Guild** (`/ff guild`): the whole guild, like the game's roster, with what guildmates' addons add: Name, Role, Class, Level and Rank columns (click to sort, again to reverse; remembered; Rank sorts in the guild's rank order), each main with its alts under it. Members without the addon have a grey "no addon" mark (hover: "No addon: game info only"); their main and alts are guessed only from a plain public note ("alt of Zug", "Zug alt", "Zug's alt", "main: Zug", naming someone in the guild), and the tooltip says it's from their note. Filters in one row: Online, the nine classes, the three roles (none picked means all), and Alts (off lists mains only, each standing for the player: listed as online when any of their characters is, with "on Bob" after the name when it's an alt; click whispers that alt); More folds out a filter by rank, onto as many rows as the ranks need. The filters are remembered. Search finds a character by name, by its main's name (so a main's name shows all the player's characters), professions, public note, or zone while online. The footer counts everyone: "34 players, 9 online" (with filters, "5 of 34"). Hover for level, rank, roles and professions, the zone (online) or when they were last seen, the public note, and the officer note if your rank may see it; click to whisper; right-click your own character to set its roles. The roster is kept between sessions, so the list is there at login; while it's more than 5 minutes old the footer says "Updated 2 hours ago".
- **Tithe** (`/ff tithe`): who the guild is saving what for, and the raid supplies it's farming towards (see Tithe below).
- **Marked** (`/ff marked`, or `/ff kos` with no enemy targeted): who attacked you, and the guild's kill-on-sight, toxic and GOATED lists. Under Attacked you, the enemy players who attacked you since you logged in and aren't marked yet (killed you or attacked you, how long ago). Under Kill on sight, everyone marked, newest first: name in class colour, their guild, and the reason (or who marked them and when). Under Toxic, everyone marked toxic, the same way, and under GOATED everyone marked GOATED. A player on more than one list shows each mark, with who made it, on the right. Headings fold. Search finds names, guilds, reasons and markers. Click a player to see them on the right: who they are, who marked them and when, the reason (type in the box and press Enter to change it for the guild), and which guildmates they've killed. For an attacker there are Mark kill on sight and Mark toxic; for a mark, Clear. The three icons beside the search box (GOATED, kill on sight, toxic) filter the list: click one to show only that list, click more to show those too, and click a lit one to take it off. With none picked every list shows; a picked icon is bright with a ring, and the others are dim. Attacked you shows with no filter or with the skull. The filters are remembered, and the footer says what's filtered ("Showing GOATED only"). If you mark someone from the pane, or choose Add a reason, on a list the filter leaves out, that list joins the filter so you can see them.
- **Website** (`/ff site`): three steps to put your characters on the site: 1 Save (reloads, so the game writes the file), 2 the file's path to copy, 3 drop it on My characters at the site's address (to copy). Under them, this account's characters: a star on the main, a warning when a profession's recipes aren't recorded yet (hover: "Open Tailoring once"). Officers also see what else their file carries (guild list, bank, raids).
- **Options** (`/ff options`): Character ("Main: Kettle" with Set main, and under it "Your other characters are its alts."; Roles, Bank alt, Minimap button; More: raid loot), Chat (Mains in chat, Request alerts, Alert sound, Tithe tooltips, Kill-on-sight alerts, Toxic alerts, GOATED alerts), Accent (the accent, Light or Thick, Shift+Enter, a one-line preview; More: which chats). Each control does what its command does, and the window follows the commands too.

## Kill on sight

Guildmates mark enemy players to be killed on sight, and everyone in the guild with the addon sees the mark.

- **Marking:** target them and type `/ff kos` (or click the faded skull on their portrait, press the "Mark target kill on sight" key in Key Bindings > Fantasy Force, or Mark kill on sight in the target's right-click menu, on game versions that let addons add to it; not Forever, where a line of ours in the game's menus blocked the controller's actions on a selected player, and the menu's own Invite, until /reload). Anything you add is the reason: `/ff kos ganks lowbies at the Crossroads` (a dash before it works too). Someone else by name: `/ff kos Itz Shifty - ganker` (any case). With someone targeted, words count as a name only before a dash (one or two of them), or when they're your target's name or a player the addon knows (a guildmate, someone marked whose class it saw, someone who attacked you); with nobody targeted, more than two words without a dash mark nobody and say to target a player. `/ff toxic` and `/ff goat` read the same way. Marking someone already marked with a reason changes the reason. You can't mark yourself or anyone in your guild, and kill on sight is for enemies only: a friendly player targeted gets "isn't an enemy" (and a bare `/ff kos` opens the Marked tab). The other faction counts as enemy even when they aren't flagged for PvP.
- **Attacked:** when an enemy player hurts you (or misses, or puts something on you), a notice drops in at the top of the screen, "Attacked by Itz Shifty" with what's known of them (level, race, class, guild) and a **Mark KOS** button that works mid-fight. If they kill you it says "Killed by". Drag it by its title line to move it (it's remembered there); everywhere but its title and buttons, clicks go through to the world. One chat line says the same, and `/ff kos last` (or the "Mark last attacker kill on sight" key) marks the last one. Each attacker is offered once a minute; already marked ones get the kill-on-sight warning instead. On game versions that keep the combat log from addons (Forever among them), the game doesn't say who hurt you, so the addon guesses: an enemy player in view (target, focus, mouseover or nameplate) who has you targeted and is in combat. While a hostile creature in view has you targeted, it offers nobody, since the hit may be the creature's; an enemy player's pet counts as theirs. Not in battlegrounds or arenas. Duels don't count (from a challenge until the duel ends, at most 3 minutes, since the game doesn't always say when a challenge is declined).
- **Seeing them:** a marked player wears the skull (a skull on a red crosshair, `Media/Kos.tga`) with a pulsing red glow on the target and focus frames' portrait and above their nameplate, and their tooltip says "Kill on sight", who marked them, when and why. The first time you see one in 5 minutes (target, focus, mouseover or nameplate), chat says "Kill on sight: Itz Shifty (32 Night Elf Druid, <DYNASTY>) is here: ganker" with the raid warning sound; `/ff kos alerts off` (or Kill-on-sight alerts on Options) stops those lines and the attacked-by line and notice (the skulls stay).
- **The dread skull:** each time a marked player kills a guildmate with the addon, it counts on the mark for the whole guild (each guildmate counts their own deaths; deaths told at the same moment all count). At 5 kills the skull turns to the dread skull (`Media/KosDread.tga`: burnt black, eyes alight, crossbones behind), a little bigger and pulsing faster, and chat says "Itz Shifty has now killed guildmates 5 times". Their tooltip and the Marked tab say how many times and whom ("Killed guildmates 6 times: Azujin 4, Grukka 2"), and the "is here" line adds the count. Kills while they weren't marked count too once you mark them from the Killed by notice or the Marked tab (this session only). Clearing a mark keeps its kills, so marking them again picks up where it left off. Not in battlegrounds or arenas, like the rest.
- **Clearing:** `/ff kos clear Itz Shifty` (or `/ff kos clear` with them targeted, or Clear on the Marked tab). Anyone in the guild may mark or clear; the mark says who did.
- **Names:** WoW Forever's names are "First Last". A mark typed by name matches the player when the game gives their full name, or their first name alone when only one mark starts with it (and the class agrees once known). The first time someone with the addon sees a typed mark's player, the mark learns their class, race, level, guild and character id, and passes them on.
- When a guildmate marks someone, a chat line says so (marks passed on at login, older than 10 minutes, don't).

## Toxic

A list of its own beside kill on sight, for players who are toxic (rude, ninja looters, scammers, gold sellers), of either faction: anyone outside your guild.

- **Marking:** target them and type `/ff toxic`, or `/ff toxic ninja looted the Lionheart Helm` with a reason, or `/ff toxic Jerk Face - spams trade` by name. Also the "Mark target toxic" key in Key Bindings > Fantasy Force, the Fantasy Force tag menu below, Mark toxic in the Marked tab's pane for someone who attacked you, and Mark toxic in the target's right-click menu where the game allows it (not Forever). A player can be both kill on sight and toxic.
- **Seeing them:** the toxic badge (`Media/Toxic.tga`: a black biohazard sign on acid green, stink rising off it, slime dripping) with a green glow, low on the target and focus portraits' ring (so a skull can show too) and over their nameplate; their tooltip says "Toxic", who marked them, when and why.
- **Nearby:** when you target, focus or mouse over a toxic player, their nameplate shows, they join your group (or you join theirs), or your combat log names them, coughing and a short, foul "womp womp" play (`Media/Toxic.ogg` with the game's own coughs, on the sound effects channel) and chat says "Toxic: Jerk Face (60 Orc Rogue) is near: ninja looter (marked by Grukka)", or "is in your group". Once an hour at most for each player (joining your group always says so), remembered across /reload; several at once get a line each and one sound. Nothing at your own marking. Toxic alerts on Options turns it off; joining your group then warns with the raid warning sound instead. On game versions that keep the combat log from addons (Forever among them), the combat log doesn't count.
- **On contact:** a chat line when a toxic player whispers you (once every 5 minutes each; the whisper itself wears the badge) or invites you to a group (with the raid warning sound), Toxic alerts on or off.
- **Clearing:** `/ff toxic clear Jerk Face` (or `/ff toxic clear` with them targeted, or Clear on the Marked tab). `/ff toxic list` lists them in chat. Shared, marked and cleared like kill on sight.

## GOATED

A list for quality players outside the guild: someone you grouped or quested with, or just a good person, so the whole guild knows them (WoW Forever has no shared friends list).

- **Marking:** target them and type `/ff goat` (or `/ff goated`), or `/ff goat healed us through BRD` with a reason, or `/ff goat Pip Swiftwind - healed us through BRD` by name. Also the "Mark target GOATED" key in Key Bindings > Fantasy Force, and the Fantasy Force tag menu below. Any member may mark, with their name on the mark; anyone may clear it. Guildmates and your own characters are refused ("Pip is in Fantasy Force already."). A player may be both GOATED and toxic if two members disagree.
- **Nearby:** when you target, focus or mouse over a GOATED player, their nameplate shows, they join your group, or your combat log names them, a goat bleats (`Media/Goat.ogg`, on the sound effects channel) and chat says "Pip Swiftwind is GOATED: healed us through BRD (Kettle)." Once an hour at most for each player, remembered across /reload. No bleat at your own marking. GOATED alerts on Options turns the bleat and the line off. On game versions that keep the combat log from addons (Forever among them), the combat log doesn't count.
- **Seeing them:** the golden goat (`Media/Goat.tga`) at the top right of the target and focus portraits and over their nameplate, and "GOATED: reason (who)" on their tooltip.
- **Clearing:** `/ff goat clear Pip Swiftwind` (or with them targeted, or Clear on the Marked tab). `/ff goat list` lists them in chat. Shared like kill on sight, on a list of its own.

## The Fantasy Force tag menu

One menu with every mark for a player: Mark or Clear kill on sight (enemies only), toxic and GOATED, and "Add a reason...", which opens the Marked tab on them with the reason box ready.

- **Where the game allows it:** a "Fantasy Force" submenu in the right-click menu of the target, focus and players.
- **On Forever** (the controller interface), where lines of ours in the game's menus blocked the controller's actions until /reload: our own button on the target and focus portraits, top left, over the badge when there is one. It opens a menu of our own; click it again or press Escape (outside a fight) to close. It also closes on a click elsewhere, when a fight starts, and after 10 seconds with the mouse off it. The "Tag menu for target" key in Key Bindings > Fantasy Force opens it too. The rest of the portrait stays the game's.

## Tithe

Who the guild is saving reagents for, so you know who to send what, and the raid supplies the guild is farming towards. The Tithe tab is shaped like Crafting: on the left For you, Saving for, Raid supplies, Farm list and Bags and bank, then By profession (each profession the guild's crafters have); the items in the middle under headers, most needed first, in three columns: Name, For (who it's for; the header sorts A to Z) and Need (Have on Bags and bank, Crafters on a profession); the picked item on the right.

- **For you:** what the guild still needs that this character can get, from its professions, their skill and its level: what your recipes make (raid supplies, and asks for things you craft), what you can gather at your skill (herbs at your Herbalism, ores and stone at your Mining, leather at your Skinning, fish if you fish, enchanting materials if you enchant), and cloth from mobs your level. Each says why ("You can pick it: Herbalism 275, it takes 260.") and who it's for. The skills each herb, ore and leather takes are in `TitheData.lua`'s gather table (from `tools/tithe-data.mjs`). It's where the tab opens while it has anything.

- **Saving for:** guildmates' asks, under each guildmate and the profession it's for: Peacebloom, for Morwen, need 28 ("any" for any amount). An ask says how many they want (or "any amount") and how many they have; their addon keeps that count up to date from their bags and bank. Ask for an item with New ask (bottom left), Ask on any item's detail, or `/ff tithe ask <item> [count] [- note]` (shift-click the item in, or type its name); it's for the profession of yours that uses it. Done (or `/ff tithe done <item>`) takes it off the list. An ask of the guild bank (Ask on the Bank tab) shows here only for you and the bank alt ("from the guild bank"), with Done and Edit (how many); nobody else is asked to save or farm it, and it's done by itself once you have what you asked for.
- **Raid supplies:** officers' goals: how many of a potion, flask or food the guild should have, counted against the guild bank ("38 / 60"). Each says what it still takes and where its reagents go: to the crafter the officer named, else to the bank alt (with the best guild crafter who knows it, online first, as a suggested maker). With no bank alt set, its detail says "No bank alt is set to mail reagents to." and nobody is offered its reagents to mail. Officers set one with New goal, Goal on an item's detail, or `/ff tithe goal <item> <count> [- note]`, and Close it when it's stocked. **Built in:** the common raid supplies for Forever's open raids (Barrow Deeps, Hyjal Summit, Onyxia's Lair) are there from the start for everyone, 27 of them: the flasks, elixirs, food, potions, weapon stones, oils and bandages each class's main raid roles use (no explosives, second-best or one-fight items: an officer adds those with New goal), each with a count to stock for a week of a 20-player raid and who it's for (`tools/raid-supplies.mjs`, written into `TitheData.lua` by `tools/tithe-data.mjs`; `docs/research/forever-raid-supplies.md` in the repo says where each came from). An officer's own count or Close of one is shared and wins over the built-in one, and a closed one stays closed.
- **Farm list:** every reagent the raid supplies and asks still need, all told, minus what the guild bank holds, under the kind of item (Herb, Metal & Stone...), with who to send it to.
- **Bags and bank:** what you carry or keep in your bank that someone asks for, a raid supply needs, or a guild crafter uses: "x12  bank 40", and who it's for. Your bank is counted as it was on your last visit to a banker.
- **By profession:** every reagent the guild's crafters of that profession use (from the recipes they know), how many crafters, and "asked" when someone is saving it.
- **The detail:** who is saving it (has, wants, why), the raid supplies it goes into, and the guild's crafters who use it under each profession, each with Whisper (a speech bubble: the whisper starts written, "I have [Peacebloom] for your Alchemy ask", to edit before Enter), or Mail (an envelope) while a mailbox is open: it mails them that item from your bags straight away (what's still wanted, or all you carry for "any amount"). The item's line under the name says how many you carry, your bank holds and the guild bank holds.
- **Tithes to send** (at a mailbox): a list beside the mail window, one row per guildmate who wants something you carry, with those items. **Send** mails that row (exact counts: whole stacks, then part of one; a note in the letter says what each is for). **Send all** mails every row, one after another. Click an item to leave it out (it greys; click again to put it back). Asks get theirs first, oldest first, then raid supplies: their reagents to the crafter an officer named, else to the bank alt (less the guild bank's stock, one entry for a reagent several supplies share), and finished potions, flasks and food to the bank alt. On the bank alt, whose bags are the guild's, asks of the guild bank get theirs and guildmates' own asks don't. What you've sent counts as on its way until their count (or the guild bank's) shows it, or a day passes, so it isn't offered twice. It closes with the mailbox, or with its X for that visit; if your bank holds things they want, it says to take them out at a banker first. It's never taller than the mail window: more rows than fit scroll (a scroll bar, or the wheel), and Send all stays at its foot.
- **Tooltips:** hover any item (bags, bank, mail, links) and its tooltip says who it's for: "Saving for Morwen (Alchemy), 28 more", the raid supplies that need it, and the guild's crafters by profession ("Guild Alchemy: Morwen, Yseth"). `/ff tithe tips off` (or Tithe tooltips on Options) hides those lines.
- What each recipe takes comes from `TitheData.lua`, every WoW Forever recipe (built by `tools/tithe-data.mjs` from the site's catalogue), since the guild channel only says which recipes guildmates know. Asks and goals are shared like craft requests; done or cancelled ones go after 7 days, open ones after 60 days without a change.

## Mains and alts

Each player's addon tells the guild which of their characters belong together and which one is the main.

- Your main is the character you typed `/ff main` on (per guild). Until you do, it's your highest-level character in the guild (on a tie, the one you played last).
- Guild and officer chat: when someone speaks on an alt you see their main in front, `(Morwen) anyone up for Strat?`. Nothing changes when they're on their main. Only your own chat window changes: the message others see is exactly what was typed. `/ff tags off` turns this off, `/ff tags on` back on.
- Hovering a guildmate (their character in the world, or their portrait) adds "Alt of Morwen" on an alt, or "Alts: Bob (60), Jim (42)" on a main, and their professions with skill.
- Like crafting, you only see this for guildmates who run the addon too, and offline members' links are passed on by whoever is online.

## Sharing with the guild

The windows show what guildmates' addons share over the guild's hidden addon channel (guild only: never whispers, never other channels, never other guilds). You see someone's crafting only if both of you run the addon.

- Each player's addon shares its own account's characters that are in this guild: their professions with skill, and their recipes (as spell and item ids). A character in another guild is never shared.
- The bank alt's addon shares the bank: tab names, each item and count, the gold, and when it was recorded.
- Each account shares its characters in this guild (name, class, level, professions with skill, roles) and which is the main. Roles go last as letters (`=TD`); an addon from before roles shows them as an odd extra profession until it's updated.
- Craft requests: each one is a single short message (the note is cut to fit; the crafter asked, if any, goes after it, which an addon from before ignores), sent when it's asked, changed, taken, done or cancelled, and passed on like the rest. An addon from before requests ignores them.
- Kill-on-sight marks: one short message each (the reason is cut to fit; a long list of kills can take a second), sent when someone marks, changes or clears one, and passed on like the rest; a clear is kept 30 days so a late copy of the mark can't bring it back. An addon from before KOS ignores them. A mark's kills are joined by the higher count per guildmate, whichever copy is newer, so an addon from before kills (which sends none) loses none.
- When: shortly after you log in (a random 5 to 20 seconds, only what changed since it last went out), 10 seconds after something changes (a profession window opened, the bank alt's bags or bank changed), and when someone asks. About a minute after you log in, and when you open a window, the addon asks the guild for anything newer than what you have, at most once an hour.
- Anyone online can answer for someone who's offline, so you see the bank even when the bank alt isn't on. Only one copy goes out: whoever starts first, the others stay quiet.
- Sending is paced at about one short message a second (the game's own limit), so it never floods or gets you disconnected. A big recipe list is 5 to 8 messages.
- What you've been sent is kept in your saved file, so the windows work right after login before anyone answers. Crafters not heard from in 60 days are dropped.

## Accents

Talk like your race, for fun. Off until you pick one; it's saved per character. Pick it on the Options tab, or:

- `/accent` turns it on or off, remembering which accent and strength you had (the very first time: your race's). The speech bubble in the window does the same. `/accent status` says what's on and whether this game lets it change chat.
- `/accent troll` (or `orc`, `tauren`, `undead`, `skyborne`), `/accent auto` (your character's race: Troll, Orc, Tauren, Forsaken, Skyborne; Alliance races stay plain), `/accent off`.
- `/accent light` swaps a few words; `/accent thick` swaps more and now and then adds a closing line ("Ya mon!", "Lok'tar!", "Walk with the Earth Mother.").
- Where you talk in it: the accent's own chat line. Press Shift+Enter, click the speech bubble by your chat tab (shown while an accent is on), or set a key in Key Bindings > Fantasy Force. It opens where the chat box sits, on the chat the game's box is on (`/s`, `/g`, `/w Name` at its start switch it, as in the game's box; `/w Azujin` whispers Azujin Rimetusk when the guild has only one Azujin), and Enter (or Shift+Enter) sends it in your accent. The addon's Whisper and Ask buttons open it too, and shift-clicked links go into it.
- Shift+Enter: while an accent is on, Shift+Enter opens the accent line; Enter, `/` and Reply stay the game's chat box. If you've bound Shift+Enter to something yourself in Key Bindings, it stays yours (the accent line's own key binding still works). Turn it off with the Options tick "Shift+Enter". In combat the key only changes once combat ends. A `/command` typed in the accent line isn't sent; it says "Commands: press / to type them in the game's chat box."
- The game's own chat box is never touched, so what you type there goes out as typed. On newer game versions an addon that hooks or writes to the chat box gets the game's own chat and slash commands blocked ("FantasyForce has been blocked from an action only available to the Blizzard UI"), so this addon doesn't.
- It converts say, yell, guild, officer, party, raid and whispers. `/accent chat <type> on|off` changes the list (e.g. `/accent chat whisper off`). Never channels like Trade.
- `/accent debug` says what's in (the line, the bubble, no chat box hooks), what Shift+Enter does ("Shift+Enter: opens the line" or "the game's"), and the last few actions the game blocked for any addon, as "Blocked: <addon>: <function>" (or "Blocked: nothing"), then how the next line you send went.
- `/troll` turns troll on and off; `/troll <message>` sends that one message in troll to the chat you're typing in, whatever your accent is.
- Mail: the send mail window has an Accent button in the corner of the letter. It rewrites the letter (and its subject, lightly) in your accent (or your race's, if you haven't picked one). Press it again within 10 seconds to undo.
- Never changed: item, spell and quest links, coloured text, player names in links, `/commands`, raid icons like `{skull}`, `[anything in brackets]`, `@names`, web addresses and numbers (300g, 3:30, 10x). A message that would go past chat's 255 letters drops its closing line, then goes light, then goes as typed.
- The word lists are tables at the top of `Accent.lua`, easy to edit. Skyborne is new in Forever, so its accent (sky, wind and wings) is a placeholder until the race has a voice of its own.
- If the game ever blocks the addon, one line says what it blocked and the accent line sends as typed; `/troll <message>` and the mail button still work.

## RP lines

One press says an in-character line for a situation, in your character's own voice and your race's words: a random one, or one you pick from the list. Situations with a spell cast it too.

- **Your voice:** one of six, each with its own lines for every situation: Honorable, Boisterous, Mystic, Cunning, Grim and Jovial (the default; the troll lines the addon first shipped). A short wizard finds yours, saved for each character: the first time a character opens the wheel, from the editor's Voice button, or `/rp voice`.
  - **The wizard:** your race first (yours picked; Troll, Orc, Tauren, Forsaken, Skyborne or Other), then four questions of four picture cards (In battle, By the fire, Held dear, Facing death). Each card leans to a voice and a second one; the most points wins, a tie going to your latest answer.
  - **The result:** the voice's name over its portrait and two of its lines in your race's words. There you can switch the accent's Light or Thick (the accent's own setting: the lines change at once), Keep, Try again, or look at any voice from the row of six. Closing it without Keep keeps the default voice, and it doesn't open by itself again.
  - **The pictures:** for now, stand-ins under the final file names (`Media/RpCard*.tga`, `Media/RpVoice*.tga`). The paintings drop in over them with a `/reload`.
- **Your race's words:** a line's words for spirits, home, people, friend, war cry, farewell and the like are your race's, filled in once when the set is made, then the race's accent (Light or Thick, as the accent's setting) over them. That's da loa and Echo Isles for a troll; the ancestors and Orgrimmar for an orc; the Earth Mother and Thunder Bluff for a tauren; the shadows and the Undercity for the Forsaken; the winds and the high nest for the Skyborne. Any other race gets plain words.
- **Race flair:** a race's own lines for a situation, in your voice (`RpRaceLines.lua`), join that situation's lines, so one press in four or so carries it.
- **The situations:** Hello, Bye, Thanks, Group (joining one), Fight (pulling, going in), Victory, Death (dying, being rezzed), Welcome (a new guildmate), Recruit (for Fantasy Force) and Taunt (the Alliance), for everyone. Each class has its own set besides (`RpClasses.lua`), for example a mage's Mage (offering a mage's services), Water (Conjure Water), Portal (Orgrimmar, Undercity, Thunder Bluff) and Intellect (Arcane Intellect). A warlock gets Summon, Healthstone, Soulstone and Demons; a warrior gets Shouts, Stances, Aggro and Charge; and so on for every class.
- **A line** is spoken (`/say`) or an emote (`/e`, after your name: "Kettle taps a tusk and grins."), and may play one of the game's animated emotes (bow, wave, laugh, flex...) a moment after it, with the game's own line for it ("Kettle waves."). The other faction can't read Orcish `/say`, and sees a custom emote only as "makes some strange gestures", so every taunt plays an animation they can see ("Kettle laughs at you.").
- **The icon:** `/rp` shows one round Fantasy Force icon that floats on the screen (off until you ask for it; shown or not is kept per character). Drag it anywhere; it stays where you drop it, for the account. Hover it for how to use it; right-click it for the editor.
- **The wheel:** click the icon and the situations fan out round it, each a round button with the game's picture for it: Hello a raised hand (`Spell_Holy_LayOnHands`), Bye the Hearthstone (`INV_Misc_Rune_01`), Thanks a heart (`INV_ValentinesCard01`), Group the group sign (`INV_Misc_GroupNeedMore`), Fight crossed swords (`Ability_DualWield`), Victory a crown (`INV_Crown_02`), Death a skull (`INV_Misc_Bone_HumanSkull_01`), Welcome the guild tabard (`INV_Shirt_GuildTabard_01`), Recruit the Horde banner (`INV_BannerPVP_01`), Taunt Battle Shout (`Ability_Warrior_BattleShout`); a class's own wear their spells' icons (a mage's Water is Conjured Crystal Water, `INV_Drink_18`). Under the mouse a button grows a little and shows its name, with a tooltip beside the wheel: its name, its first line, what it casts, and what each click does. Near the screen's edge the buttons fan out on the open side (in two or three arcs), always whole on the screen.
- **Casting:** a situation with a spell casts it and says its line from the same click. That's Water casting Conjure Water, and Intellect casting Arcane Intellect on your friendly target, else on you; a warrior's Charge goes at your hostile target, and with none, it only speaks. Out of combat only: the game lets addons cast only through its secure buttons, and changes them only out of combat. In a fight a click only speaks, and the tooltip says "Casts out of combat". A spell not learned yet: it only speaks, and its tooltip says so. A spell the game names by rank casts the best one you know.
- **Fly-outs:** some situations hold 2 to 5 spells, for example a mage's Portal (Orgrimmar, Undercity, Thunder Bluff, each with its city's portal) or a warlock's Demons. Click one and its spells fly out in a row just past it. Each casts its spell and says one of its own lines. A spell not learned yet (a city, a talent such as Demonic Sacrifice) is greyed, and a click says why. Clicking the situation again folds them back; right-clicking a spell shows its lines to pick from.
- **Action bars:** Put on action bar (the last row of every picker, the editor's To action bar) makes a macro of your character's, with the situation's picture, and puts it on your cursor to drop on a bar. For a mage's Water that's `RP water`, which casts Conjure Water and then says `/rp water`. A key on it casts and speaks from the one press, with Shift and Alt working as they do on the wheel. Doing it again uses the same macro; the macro picks up a better rank once you learn it. When your character's 18 macros are full it says so and makes none, and it makes none in a fight.
- **Clicks:** click a situation for a random line (every line of a situation comes once before any comes again, never the same one twice in a row), and the wheel closes. It goes to the chat the game's chat box is on: say, yell, party, raid, guild or officer (raid chat in a party goes to party; party or raid with no group, or guild with no guild, goes to `/say`); a whisper, Trade, General or anything else goes to `/say`. **Shift**-click: `/say`, whatever the chat box is on. **Alt**-click: the emote only, never a chat bubble. **Right-click** for the situation's lines as they read in chat, beside the wheel, and click one to say it (Shift and Alt work there too). Escape, the icon again or a click anywhere else closes the wheel; it stays open in a fight.
- **Action and speech:** most lines are both, an action and what's said: the action goes as `/e` ("Kettle taps a tusk and grins."), then the speech as its own `/say` (or `/yell`), a chat bubble over you, from the same click. In party, raid, guild or officer chat it's one message: `*taps a tusk and grins.* Water, bread, portals.` A few lines are an action alone (taunts the Alliance can read); with Alt, a line that's only speech takes one of its situation's actions instead.
- **Your target:** with a player targeted, a line naming them comes first (`%t` in a line, their name put in: "Good to see you, Brightly."); with nobody targeted, or a creature, never.
- **Macros:** `/rp mage` says a random Mage line, `/rp mage 3` its third. Put either in a macro for an action bar or a key; with Shift held it goes to `/say`, with Alt held the emote only. Each situation's command is in its tooltip (the first word of its name); a unique start works too (`/rp int`). `/rplines` does the same as `/rp`, in case another addon has `/rp`.
- **When it can't:** a press always says something: the line, or one short line on why not (no such situation or line, no lines yet, a line naming your target with nobody targeted, the game blocking the send). Lines go in a fight too: fight lines are for fights.
- **The editor** (`/rp edit`, or right-click the icon): it edits your voice's lines. Situations on the left, with New situation, Restore built-in and Voice under them. On the right: the picked situation's name, its command, To action bar, its picture, what it casts (Casts: one of your class's spells, or nothing; a fly-out names its spells), and its lines; under them a form for one line: Say or Emote, an animation (blank for none), the text; Save, Delete, New line. Click the picture to pick another from 32 of the game's icons. New situation adds one of your own (its command is the first word of its name, kept when you rename it, so macros keep working; its picture is one no other situation has); the red X deletes one (it asks first). Restore built-in puts the shipped lines and pictures back (it asks first; so does `/rp restore`, or type it twice). A line that can't be kept says why (empty, longer than chat takes, an animation the game doesn't have, there already).
- **As written:** RP lines go out exactly as written, never through your accent (they're in voice already), straight from the click, key or macro: the game lets an addon `/say` outside instances only from one. Never through the game's chat box.
- **Personal:** your lines are yours, never shared with the guild. Restore built-in puts back your voice's lines. The built-in lines are plain tables, easy to edit: the voices' shared lines in `RpVoiceLines.lua`, each class's set in `RpClasses.lua` (its format is at the top), and race flair in `RpRaceLines.lua`. The race words are in `RpVoices.lua`.

## Names

On WoW Forever characters have a first and a last name, and the guild roster, chat and whispers use both ("Azujin Rimetusk"). Everything the addon records and shares uses the full name: the saved file's characters, mains, roles, requests and banks, and what goes over the guild channel. The game's own name functions may give the first name alone, so the addon takes the full name from the first one that gives it, else from the guild roster (the online member with your first name, class and level), and remembers it per character; until it's known, nothing is shared. Records an older version kept under a first name alone move to the full name at login (yours) or when the roster comes (a guildmate's, when only one member has that first name). The site's import matches names case-insensitively, as full names.

## Where the data lives

The game writes it when you log out or `/reload`:

```
World of Warcraft\_forever_\WTF\Account\<ACCOUNT>\SavedVariables\FantasyForce.lua
```

Drag that file onto the guild website to import. (The beta client used `_classic_beta_` instead of `_forever_`; if neither exists, use Battle.net's gear icon > Show in Explorer and look for `WTF\Account`.)

Mains and alts in the saved file, for the site:

```lua
FantasyForceDB.mains = { ["Fantasy Force"] = "Morwen" }       -- this account's /ff main, per guild (absent: highest level)
FantasyForceDB.mainOf = { Morwen = "Morwen", Bob = "Morwen", Kettle = "Kettle" }  -- every character known (yours and guildmates') to its main
FantasyForceDB.shared.accounts = {                            -- what guildmates' addons shared, one entry per account
  ["tni7nu7mo5sq"] = { main = "Morwen", updated = 1793000500, from = "Bob", heard = 1793000510,
    chars = { { name = "Morwen", class = "PRIEST", level = 60, profs = { { name = "Tailoring", skill = 300 } } },
              { name = "Bob", class = "ROGUE", level = 42, profs = {} } } },
}
```

Roles, for the site, on each of this account's characters (always the roles in effect: the player's pick, else the spec's):

```lua
FantasyForceDB.characters["Morwen"].roles = { "healer", "dps" }  -- any of "tank", "healer", "dps", in that order
FantasyForceDB.characters["Morwen"].rolesSet = true             -- picked by the player (absent: from the spec)
```

Guildmates' roles are in `shared.accounts` too, as `roles` on each of their `chars`.

Kill-on-sight marks, everyone's this account has heard, by lower-case name (marks never expire; cleared ones go 30 days after they were cleared):

```lua
FantasyForceDB.kos["itz shifty"] = {
  name = "Itz Shifty", state = "kos",       -- "kos" or "cleared"
  by = "Azujin Rimetusk", added = 1793000000, -- who marked them (on a cleared mark: who cleared it) and when
  class = "DRUID", race = "Night Elf", level = 32, guild = "DYNASTY", guid = "Player-...", -- what the game showed
  reason = "ganks lowbies at the Crossroads",
  updated = 1793000400, from = "Grukka Bonesaw", heard = 1793000401,
}
FantasyForceDB.kosAlerts = false            -- /ff kos alerts off (absent: on)
FantasyForceDB.toxic["jerk face"] = { name = "Jerk Face", state = "toxic", ... }  -- toxic marks: as kos, state "toxic" or "cleared"
FantasyForceDB.goated["pip swiftwind"] = { name = "Pip Swiftwind", state = "goated", ... }  -- GOATED marks, the same
FantasyForceDB.goatSeen["pip swiftwind"] = 1793000000  -- when this account was last told they're near
FantasyForceDB.goatAlerts = false            -- the GOATED alerts switch off (absent: on)
FantasyForceDB.toxicSeen["jerk face"] = 1793000000  -- the same two for toxic players
FantasyForceDB.toxicAlerts = false
```

Tithes, everyone's in the guild that this account has heard, by id (`a:<asker>@<item>` for an ask, `g:<item>` for a raid supply):

```lua
FantasyForceDB.tithes["a:Morwen Hollowmere@13463"] = {
  kind = "ask", by = "Morwen Hollowmere", prof = "Alchemy", item = 13463,  -- Dreamfoil
  qty = 60, have = 22,                       -- qty 0: as many as anyone can spare; have: kept current by the asker's addon
  state = "open", created = 1793000000, note = "Mana potions for the raid", updated = 1793000100,
}
FantasyForceDB.tithes["g:13446"] = { kind = "goal", by = "Grukka Stonefist", item = 13446, qty = 80, to = nil,  -- to: who makes it
  state = "open", created = 1793000000, note = "Molten Core, Thursday", updated = 1793000000 }
FantasyForceDB.titheTips = false             -- /ff tithe tips off (absent: on)
FantasyForceDB.titheSent["Grukka Bonesaw|2447"] = { n = 28, at = 1793000000, have = 12 }  -- mailed, not yet arrived
```

Craft requests, everyone's in the guild that this account has heard (open, claimed, and done or cancelled ones until they're 7 days old), by id (`asker@recipeKey`; the key is the profession, `#`, then `s` and the spell id, `i` and the item id, or `n` and the name):

```lua
FantasyForceDB.requests["Mira@Engineering#s19790"] = {
  asker = "Mira", class = "PRIEST", prof = "Engineering", key = "Engineering#s19790",
  spell = 19790, item = 15993,             -- the recipe (name = "..." only when it has neither id)
  qty = 5, mats = true, note = "for Molten Core, thanks!",
  to = "Brakka",                           -- the crafter asked (absent: anyone who can make it)
  state = "claimed", claimer = "Brakka",   -- "open", "claimed", "done" or "cancelled"; claimer only once claimed
  created = 1793000000, updated = 1793000400, from = "Brakka", heard = 1793000401,
}
```

`mainOf` is the simple one to read: this account's characters in the current guild plus every guildmate who runs the addon, rebuilt whenever something changes. `shared.accounts` has the details (`from` is who passed it on, `heard` when; account ids are random and only group characters together). If two accounts list the same character (it moved), the newer `updated` wins.

Your own characters' bags and banks (the Bank tab's Mine) are under a key of their own that the site ignores; they never leave this account unless the character is the bank alt:

```lua
FantasyForceDB.personal["Kettle"] = { class = "HUNTER",
  bags = { { id = 15993, name = "Thorium Grenade", count = 4, quality = 1 } }, bagsAt = 1793000000,
  bank = { { id = 12359, name = "Thorium Bar", count = 60, quality = 1 } }, bankAt = 1792800000 }  -- no bank: never opened
```

The Guild tab reads the same guild roster record the site imports (`FantasyForceDB.guild.members`; zones and officer notes are never in it). `FantasyForceDB.itemFacts` holds item facts for sorting; the site doesn't need it.

RP lines you've edited, by voice, race and class (`voice:race:class`; absent: the built-in lines), with each situation's picture (an icon's file name), what it casts, each situation's shuffle bag (the lines still to come this round, by text, and the last one said; lines naming the target have their own, `key@target`), and where the RP lines icon sits; the site ignores them. A set edited before voices (`troll`) becomes that race's Jovial mage set:

```lua
FantasyForceDB.rpLines.sets["grim:troll:mage"] = { { key = "water", label = "Water", icon = "INV_Drink_18",
  action = { spell = "Conjure Water" },
  lines = { { kind = "emote", text = "sets out a jug. \"Water. Take it.\"", anim = "NOD" } } } }
FantasyForceDB.rpLines.bags["grim:troll:mage"].water = { left = { "...", "..." }, last = "..." }
FantasyForceDB.windows.RpIcon = { point = "TOPLEFT", relPoint = "BOTTOMLEFT", x = 196, y = 539 }
```

Accent settings are in a second, per-character file, `WTF\Account\<ACCOUNT>\<Realm>\<Character>\SavedVariables\FantasyForce.lua` (`FantasyForceCharDB`), with whether the RP lines icon is up (`rpIcon`), the voice kept in the wizard (`rpVoice = { voice = "grim", race = "troll" }`), whether the wizard has been seen (`rpWizardSeen`), and the action bar macros made for RP lines (`rpMacros = { water = "RP water" }`); the site doesn't need it.

## Install

Put the `FantasyForce` folder in `World of Warcraft\_forever_\Interface\AddOns\`, or install from CurseForge.

To try the window without the game, `npm run addon-preview` (in the repo) builds `tools/addon-preview/dist/index.html`: these Lua files running in a browser against a pretend game and guild.

## Commands

`/ff help` prints this list in game; the window's "i" icon shows the same list.

- `/ff` opens or closes the window; `/ff bank`, `/ff crafts`, `/ff guild`, `/ff site`, `/ff options` open it on that tab.
- `/ff status` prints how many characters, guild members and raids are recorded, how many guildmates' crafters were shared, the last update, and whether this character is a bank alt.
- `/ff main` makes this character your main in this guild; `/ff tags off|on` hides or shows mains in front of alts in guild chat.
- `/ff kos` marks your target kill on sight (no enemy targeted: opens the Marked tab); `/ff kos <reason>` with a reason; `/ff kos <name> [- <reason>]` by name; `/ff kos last [- <reason>]` the last enemy player who attacked you; `/ff kos clear [<name>]` clears one; `/ff kos list` lists them in chat; `/ff kos alerts off|on`.
- `/ff toxic` marks your target toxic (no target: opens the Marked tab); `/ff toxic <reason>` with a reason; `/ff toxic <name> [- <reason>]` by name; `/ff toxic clear [<name>]`; `/ff toxic list`.
- `/ff goat` (or `/ff goated`) marks your target GOATED (no target: opens the Marked tab); `/ff goat <reason>` with a reason; `/ff goat <name> [- <reason>]` by name; `/ff goat clear [<name>]`; `/ff goat list`.
- `/ff tithe` opens the Tithe tab; `/ff tithe ask <item> [count] [- <note>]` asks the guild to save an item for you (shift-click it in, or its name); `/ff tithe done <item>` and `/ff tithe cancel <item>` take your ask off; officers: `/ff tithe goal <item> <count> [- <note>]` sets a raid supply; `/ff tithe list` lists the asks in chat; `/ff tithe tips off|on` hides or shows the Tithe lines on item tooltips.
- `/ff bankalt` makes this character the guild's bank alt (officers; it asks first: press Confirm, or type it again within a minute), or on the bank alt turns it off at once.
- `/ff loot rare` records rare (blue) raid loot too; `/ff loot epic` returns to epic only.
- `/ff minimap off|on` hides or shows the minimap button.
- `/ff scale` puts the window back to its usual size (the grip in its bottom right corner scales it).
- `/ff reset` clears everything recorded, and what guildmates shared. It asks first: press Confirm, or type `/ff reset` again within a minute.
- `/accent` turns your accent on or off; `/accent status`, `/accent help`, `/accent <name>`, `/accent light|thick`, `/accent chat <type> on|off`, and `/troll ...`: see Accents above.
- `/rp` shows or hides the RP lines icon (`/rp show`, `/rp hide`); `/rp <situation>` says a random line (`/rp mage`, `/rp water`; with Shift held, to `/say`; with Alt held, the emote only); `/rp <situation> <n>` its nth line; a fly-out spell by name too (`/rp thunderbluff`); `/rp list` names your situations; `/rp edit` opens the editor; `/rp voice` opens the voice wizard; `/rp restore` puts the built-in lines back (it asks first); `/rp help` lists these. `/rplines` is the same. See RP lines above.
