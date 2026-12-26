# The character panel's data: where each line comes from

`addon/FantasyForce/CharData.lua` holds the character panel's data: the enchants by slot and role, each enchant id's
wording, the stats by class and role, and the hero page's looks. Each enchant entry's `src` names the keys below; the
comments in the file name them too. Researched 16 December 2026 for WoW Forever patch 1.60.1, from web sources only.
Nothing here was checked in the game.

## Enchants: which are open today, what they give, where the formula comes from

- **Open today only** (what's recommended). Molten Core and Ahn'Qiraj aren't open on Forever yet [RB-R], so formulas that drop only there are
  left out: Weapon Spell Power and Healing Power, the school gloves (Fire, Frost, Shadow Power, Healing Power), Threat.
  So are the new formulas with no known source [M] [W].
- **Numbers** are Forever's where it changed them [RB]: Minor Haste is +1% attack *and casting* speed; the healing
  enchants now also give spell damage (bracers +24 healing +8 damage, weapon +55 +19); Mighty Spirit +22; Boots Speed
  +8% run speed; Gloves Greater Agility and Greater Strength +10.
- **Recipe spell ids** (for the guild's crafting data and the craft request) are Wowhead's Classic spell pages for the
  old formulas [WH] and its Forever pages for the new ones [WHF]. Forever keeps the Classic spell id for every changed
  recipe we checked.
- **Where the formula comes from** (the tip's grey line) is from the guild enchanter's recipe research
  (`E:\Proofer\output\wow-enchanting\enchanting-recipes.md`, its keys kept here): Beneris at the Crossroads camp sells
  the new ones for Merchant's Favor at Honored [BEN] [TS]; reputation quartermasters [CC-AD] [CC-TB] [CC-TH]; drops
  [W] [CW].
- **Which role each suits** (the ranks) follows the class guides' stat lists below [M-CG] and the enchant guides
  [M] [TS] [GGS]. Two narrow ones carry a note on the tip: Bracer Superior Intellect is for hunters with Careful Aim
  (Intellect becomes attack power) [M-BM] [TS-MM]; Gloves Holy Power is holy damage for Retribution and holy priests
  [M-RET].
- **Necklace enchants** are new in Forever and sold by Beneris [BEN] [TS] [WHF], so the necklace counts as an
  enchantable slot.
- **Item enchants** (17 Dec 2026) [IE]: you get an item and use it on your own gear. They're rows in the same lists
  (`D.ENCHANTS`), each with its item, the enchant id it puts on, what it takes (the libram and reagents, gold) and its
  maker's profession where someone makes it:
  - **Head and legs:** arcanums. Lorekeeper Lydros in Dire Maul gives Focus, Rapidity and Protection; Mathredis
    Firestar in Burning Steppes the lesser ones, 30 gold each. The five Voracity arcanums share one game name, so each
    shows its stat. Rapidity is attack speed only, not casts [IE].
  - **Shoulders:** the Argent Dawn's Mantles of the Dawn, at Revered and Exalted for Valor Tokens.
  - **Chest, legs, hands and feet:** leatherworkers' armor kits, Forever's Mystic (+6 spell power) and Forceful
    (+10 attack power) among them. **Ranged:** engineers' scopes, for a bow, gun or crossbow (never a wand).
  - **Belt:** only Engineering's Tinkers, none open (no source yet), so the belt shows no chevron until one is.
  - Only rows marked `open = "yes"` show; Ice Guard, Shadow Guard, the Wild Leather kit and the SAF-T scope wait.
- **The ranks count formulas and items together**, with the research's fixes [IE-FIX] and the 25 December 2026 full-slot
  audit [AUD]:
  - **Unified Spell Power and Armor Kits first when best [AUD]:** in Forever, generic `Spell Power` boosts both spell
    damage and healing, so `Mystic Rugged Armor Kit` (+6 Spell Power, +40 Armor) ranks first for both casters and
    healers on **chest** (ahead of Greater Stats and Major Intellect) and **boots** (ahead of Speed, which moves to
    second as the movement/PvP pick), and second on **legs** behind `Arcanum of Focus` (+8 Spell Damage and Healing).
    On **gloves**, `Mystic Rugged Armor Kit` ranks first for all four healers (ahead of `Minor Haste`, so Priest,
    Paladin, Shaman and Druid healers all see multiple glove recommendations), for Shadow Priests and
    Affliction/Demonology Warlocks (whose DoTs and cooldowns scale poorly with 1% haste), and for general casters;
    `Minor Haste` (+1% Attack and Casting Speed) ranks first via `specs` for Fire/Frost Mages and Destruction Warlocks
    (with `Mystic Rugged Armor Kit` second, never behind off-school enchants); `+20` school enchants rank first for
    matching specs (`Arcane Power` for Arcane Mage and Balance Druid, `Natural Power` for Elemental Shaman and Balance
    Druid, `Holy Power` for Retribution and Protection Paladins).
  - **Physical and tank Armor Kits [AUD]:** `Forceful Rugged Armor Kit` (+10 Attack Power, +40 Armor; pattern sold by
    Jangdor Swiftstrider in Feralas and Nioma in The Hinterlands) ranks first on **boots** for Strength-based `melee`
    (Warriors, Retribution Paladins, Enhancement Shamans — where `+7 Agility` grants 0 AP) and second on **chest** for
    all physical DPS behind `Greater Stats` (ahead of `Major Stamina`). `Rugged Armor Kit` (+5 Stamina = 75 HP after
    the 1 Dec Stamina hotfix, +40 Armor / +184 in Dire Bear Form) ranks second on **gloves** and third on **boots** for
    tanks. `Superior Strength` (+15 Strength = +30 AP in Cat Form) also ranks first on **gloves** for `Feral Combat`
    Druids.
  - **Coverage gaps closed across all 9 classes [AUD]:** added open, verified options wherever roles had only one
    recommendation despite real open alternatives: Cloak `Superior Defense` (+70 Armor) and trainer `Resistance` (+3 All
    Resistances, spell 13794 / enchant 903) for casters and healers; Bracer trainer `Greater Strength` (+7 Strength,
    spell 13939 / enchant 927) for melee/agility, `Greater Spellpower` second for Retribution Paladins, and `Greater
    Intellect` third for hunters; Shield `Lesser Block` (+2% Block, spell 13689 / enchant 863) and Blacksmithing's
    `Thorium Shield Spike` (item 12645 / enchant 1704) for tanks/melee, plus `Superior Spirit` second for caster
    shields; Weapon `Mighty Intellect` second for hunters (Careful Aim); Necklace `Strength` second for agility.
  - **Crusader and Feral forms:** Crusader procs in Forever's Cat and Bear forms (and fits two-handers for melee and
    tanks alongside `+25 Agility`). `Wild Leather Armor Kit` (+4 Defense, +10 Stamina) and `SAF-T Ultra Precision Scope`
    remain `open = "unknown"` until their live drop sources are confirmed.
- **Other enchants** (23 Dec 2026): thirteen weapon rows marked `otherOnly` (Fiery Weapon to Healing Power) have no role
  ranks, so the tip never recommends them; they show under its Other enchants button. Spell ids and effects are from
  Wowhead's Forever tooltips [WHF], enchant ids from Forever's own table [IE-DB2] (Winter's Might is +15 Frost there,
  Classic's +7), sources from the guild enchanter's recipe research. Weapon Spell Power and Healing Power are among them,
  their source saying Molten Core isn't open yet. `D.KIND_RECIPES` says which of the guild's shared recipes go on each
  slot, and `D.ITEM_RECIPES` names the kits and scopes that have no row (`public/data/recipes.json`).

## Enchant ids (the second number in an item link)

The panel reads the enchant from the item's link (`item:ITEMID:ENCHANTID:...`). `D.ENCHANT_TEXT` maps an id to the
green line the enchant puts on the item, as Forever words it; an id whose Forever wording no page gives is left out,
and the panel reads that line off the item's own tooltip instead (a hidden tooltip of the addon's own).

- Ids from the "Enchant Item: ... (id)" line of each Wowhead spell page [WH] [WHF].
- Ids Forever changed: Gloves Greater Agility 8206, Gloves Greater Strength 8207, Shield Greater Stamina 1886, Shield
  Stamina 929. Ids kept with new numbers: Mighty Spirit 2567, Chest Major Stamina 1892 and Major Intellect 1893,
  Bracer Deflection 923, Minor Haste 931, Minor Speed 911, Cloak Greater Defense 884, Cloak Minor Agility 247 [WHF].
- New ids: Spellblasting 7662, Bracer Greater Spellpower 7665, Bracer Superior Deflection 8214, Cloak Agility 7667,
  Boots Speed 8737, Necklace Spell Power 8218 and Healing Power 8219, Off-hand Wisdom 7661, the school gloves
  7646/7647/8213 [WHF].
- Left out on purpose: 1901 (Wowhead's page for Bracer Superior Intellect shows it, but it's an old weapon id; the
  tooltip is read instead), 925 and the other ids several recipes share with different Forever wording.
- **Each enchant row carries its id** (`enchant`), so the page tells what's on a worn item by the link's id and marks
  that row "On it" in the tip [EID]. A shared id is matched only within the slot's own list (1901 among the bracers).
- Every item enchant's id is worded from its row (`effect`). 913 is Forever's +8 Intellect (Classic's +65 Mana), from
  the game's own table [IE-DB2]; it's on the Director's chest.

## Stats

Forever changed the stats [M-ITEM] [WT-STATS]:

- One Hit and one Crit for melee, ranged and spells (unless an item says otherwise).
- **Expertise** replaces weapon skill: 10 = 1% less dodge and parry; 6.5% stops dodges [M-ITEM] [M-CG]. Parries stop at
  16.5% by Forever's own melee tooltip; Method says 14% [ST].
- **Haste** is new: faster swings, shots and casts. Blizzard hasn't said how much rating makes 1% [RB-H].
- **Spell Piercing** replaces spell penetration [M-CG].
- Healing power is its own stat; healing gear and enchants also give some spell damage [M-ITEM] [RB].
- **Stamina** gives 15 health a point above 20 since the 1 December 2026 hotfix (was 10) [WT-HF1].
- Raid bosses are level 63: 17% Hit stops spells missing, 8% attacks; 440 Defense stops their crits [M-CG] [WT-STATS].
- HoTs and DoTs can crit [M-CG].

**Best stats by class and role** (`D.BEST_STATS`), each from that spec's Method class guide [M-CG] unless said:

| Class | Role | Order | Guide |
|---|---|---|---|
| Mage | caster | Hit, Spell Power, Crit, Haste, Intellect, Spirit | Fire, Frost, Arcane (2 Dec 2026) |
| Warlock | caster | Hit, Spell Power, Spell Piercing, Crit, Intellect, Haste | Affliction, Destruction (29 Nov 2026) |
| Priest | healer | Healing, Spirit, Mana regen, Intellect, Crit | Holy, Discipline (16 Dec 2026) |
| Priest | caster | Hit, Spell Power, Crit, Intellect, Spirit | Shadow (4 Dec 2026) |
| Paladin | healer | Healing, Intellect, Crit, Mana regen, Spirit, Haste | Holy (30 Nov 2026) |
| Paladin | tank | Defense, Stamina, Hit, Expertise, Spell Power, Block | Protection (1 Dec 2026, "early") |
| Paladin | melee | Hit, Expertise, Spell Power, Strength, Intellect, Crit | Retribution (9 Nov 2026) [M-RET] |
| Hunter | hunter | Hit, Crit, Haste, Agility, Intellect, Ranged AP | Marksmanship [TS-MM] (5 Dec 2026); BM [M-BM] |
| Rogue | melee (Agility) | Weapon damage, Hit, Expertise, Agility, Crit, Strength | Subtlety (10 Dec 2026) |
| Shaman | healer | Healing, Crit, Intellect, Mana regen, Spirit | Restoration (3 Dec 2026) |
| Shaman | caster | Hit, Spell Power, Haste, Crit, Intellect, Mana regen | Elemental (8 Dec 2026) |
| Shaman | melee | Hit, Strength, Intellect, Crit, Agility | Enhancement (3 Dec 2026) |
| Warrior | melee | Hit, Crit, Haste, Strength, Agility | Arms (14 Dec 2026) |
| Warrior | tank | Stamina, Expertise, Hit, Defense, Armor, Crit | Protection (14 Dec 2026) |
| Druid | healer | Healing, Intellect, Spirit, Mana regen, Crit, Haste | Restoration (13 Dec 2026) |
| Druid | caster | Hit, Haste, Spell Power, Crit, Intellect, Mana regen | Balance (30 Nov 2026; Spell Pierce left out: it needs one of two items) |
| Druid | melee (Agility) | Hit, Expertise, Strength, Agility, Crit, Haste | Feral DPS (2 Dec 2026; the guide lists but doesn't rank) |
| Druid | tank | Expertise, Hit, Crit, Defense, Dodge, Stamina | Feral tank, by its EP weights (11 Dec 2026) |

**The one-line meanings** (`D.STAT_LINES`) are written from the same pages: Stamina's 15 health, Hit's 17% and 8%,
Expertise's 6.5%, Defense's 440, Strength's 2 attack power for warriors, paladins, shamans and druids, Intellect's
mana and spell crit, Careful Aim's Intellect to attack power [WT-STATS] [M-CG] [TS-MM].

Not settled anywhere we read: whether paladins' "Spell Power" and casters' "Spell Damage" are one stat. The panel
shows the game's own values, so nothing there depends on it. (Haste's rating and the dual-wield cap: see Stat
targets below [ST].)

### Stat targets (`D.STAT_TARGETS`)

Each best stat with something worth reaching shows a bar: its value, the target beside it ("11% / 17%"), its
breakpoints as ticks (named on hover), and what's to go [ST]:

- **Caps** are the game's own rules, drawn in the stat's colour (`D.STAT_COLORS`): spell Hit 4% (players) and 17% (a
  raid boss), Forever's own tooltip's numbers; attack Hit 5% and 8%; Expertise 6.5% (a raid boss's dodges); Defense
  440 (a raid boss can't crit you).
- **Guides** are a Method gear list's totals, drawn quieter: Spell Power 377 pre-raid (Fire mage; a shadow priest 376,
  a warlock 429), Healing 673 pre-raid and 854 raid gear (Holy priest). A healer aims at the next one up.
- **What's to go** is in percent and in rating (`D.RATING`, Forever's level-60 table: 10 hit or haste or expertise a
  1%, 14 crit), "Capped" or "Reached" once there. Forever's items show percents, so the rating is the second word.
- **Two weapons:** a warrior's or rogue's swings miss a raid boss till 27% (`IsDualWielding`); their line says so.
- **Hybrids:** a paladin's Hit has a second bar for its Holy spells (17%, Divine Precision's 4% a rank on it) and an
  Enhancement shaman's for its shocks.
- **Talents the sheet leaves out** (they help some spells only): Arcane Focus (1% a rank, Arcane spells), Shadow Focus
  (1% a rank, Shadow), Divine Precision (4% a rank, Holy) come from the talent window (`C_Traits`: each node's rank
  and the spell its entry teaches), read out of a fight. A mage's or shadow priest's bar draws it as a lighter fill and
  names the schools apart: "Fire 11% · Arcane 16% of 17%" (the rest named for the base tree with more points).
- **Left off until a check in game settles them:** the level-62 boss's caps (no in-game read), a raid boss's parries at
  16.5% Expertise (Method says 14%), armor's 75% at 17,265.
- **Reads** as Forever's own sheet: Defense is `UnitDefenseSkill`'s base plus its modifier (`UnitDefense` is only an
  event there); Haste by role (`UnitSpellHaste`, `GetRangedHaste` with the ammo's, `GetMeleeHaste`), never `GetHaste`.
  In a fight the bars keep the last values read; their marks never move.

## The hero page

- **Spec:** the talent tree with the most points, by its place in the talent window (`D.SPECS`), so it works in any
  language; under level 10, with no points, or with two trees level, the class's look (`D.CLASS_LOOK`).
- **Race paintings:** one a race: Troll, Orc, Tauren, Forsaken, Skyborne, and a neutral one for the rest. The Skyborne's
  home is Zephras Isle, a floating island in Skywall, the Elemental Plane of Air, with elemental pylons [SKY]. The
  paintings are wholly original: no Blizzard places, characters or screenshots (see `Media/SOURCES.md`).
- **Looks and moods** (`D.SPEC_LOOK`, `D.MOODS`) are our own design: no source.

## Sources

| Key | URL | Date |
|---|---|---|
| [M] | https://www.method.gg/wow-forever/all-enchanting-recipes-and-best-enchants-in-wow-forever | 10 Dec 2026 |
| [M-CG] | Method's Forever class guides, `https://www.method.gg/wow-forever/class-guides/<spec>-<class>/bis-gear-and-stats` (e.g. fire-mage, holy-priest, protection-warrior, feral-tank-druid) | 9 Nov – 16 Dec 2026 |
| [M-BM] | https://www.method.gg/wow-forever/class-guides/beast-mastery-hunter/bis-gear-and-stats | 29 Nov 2026 |
| [M-RET] | https://www.method.gg/wow-forever/class-guides/retribution-paladin/bis-gear-and-stats | 9 Nov 2026 |
| [M-ITEM] | https://www.method.gg/wow-forever/itemization-updates-in-world-of-warcraft-forever-expertise-spell-damage-more | 15 Sep 2026 |
| [W] | https://wow.gg/professions/forever/enchanting | 8 Nov 2026 |
| [RB] | https://rankedboost.com/world-of-warcraft/forever/enchants/new-and-changed/ · https://rankedboost.com/world-of-warcraft/forever/enchants/recipes/ | 13–14 Nov 2026 (data 10 Dec) |
| [RB-R] | https://rankedboost.com/world-of-warcraft/forever/raids/ | 10 Dec 2026 |
| [RB-H] | https://rankedboost.com/world-of-warcraft/forever/stats/haste/ | 12 Dec 2026 |
| [TS] | https://timesaver.gg/tools/wow-forever/merchants-favor/enchanting | 16 Dec 2026 |
| [TS-MM] | https://timesaver.gg/guides/wow-forever/hunter/marksmanship/stats | 5 Dec 2026 |
| [BEN] | https://warcraft.wiki.gg/wiki/Beneris | 22 Nov 2026 |
| [BW] | https://blizzardwatch.com/2026/09/21/every-new-enchant-world-warcraft-forever/ | 21 Sep 2026 |
| [CC-AD] | https://conquestcapped.com/guides/wow-forever/wow-forever-argent-dawn-reputation/ | 14 Nov 2026 |
| [CC-TB] | https://conquestcapped.com/guides/wow-forever/wow-forever-thorium-brotherhood-reputation/ | 14 Nov 2026 |
| [CC-TH] | https://conquestcapped.com/guides/wow-forever/wow-forever-timbermaw-hold-reputation/ | 16 Nov 2026 |
| [GGS] | https://games.gg/world-of-warcraft/guides/wow-forever-shield-enchants/ | 10 Dec 2026 |
| [CW] | warcraft.wiki.gg formula pages (Classic Era data), e.g. https://warcraft.wiki.gg/wiki/Formula:_Enchant_Weapon_-_Crusader | various |
| [CW-SS] | https://warcraft.wiki.gg/wiki/Formula:_Enchant_Bracer_-_Superior_Strength | — |
| [CW-Rev] | https://warcraft.wiki.gg/wiki/Enchant_Weapon_-_Revelation | — |
| [WH] | Wowhead Classic spell pages, `https://www.wowhead.com/classic/spell=<recipe spell id>` | 16 Dec 2026 |
| [WHF] | Wowhead Forever spell pages and tooltips, `https://www.wowhead.com/forever/spell=<recipe spell id>`, `https://nether.wowhead.com/forever/tooltip/spell/<id>` | 16 Dec 2026 |
| [WT-STATS] | https://www.warcrafttavern.com/forever/guides/stats/ | 2026 |
| [WT-HF1] | https://www.warcrafttavern.com/forever/news/stamina-now-grants-more-health-per-point-wow-forever-hotfixes-for-december-1/ | 1 Dec 2026 |
| [SKY] | https://worldofwarcraft.blizzard.com/en-us/news/24302071/wow-forever-meet-the-new-skyborne · https://warcraft.wiki.gg/wiki/Zephras | 16 Dec 2026 |
| [IE] | The item-enchant research, `E:\Proofer\Scratch\wow-mage-macros\2026-12-17-item-enchants\item-enchants.md` and `.json` (its own sources: wago.tools db2 for Forever 1.60.1.71542, Wowhead Forever tooltips and quests, Method, warcraft.wiki.gg, RankedBoost) | 17 Dec 2026 |
| [IE-FIX] | The same research's audit of these formulas' ranks, `enchant-fixes.json` | 17 Dec 2026 |
| [IE-DB2] | Forever's SpellItemEnchantment table (wago.tools, build 1.60.1.71542), in the research's `db2\` | 17 Dec 2026 |
| [EID] | The guild's enchant-id research, `E:\Proofer\Scratch\wow-mage-macros\2026-12-16-char-panel\research\enchant-ids.md` (Wowhead Classic and Forever spell pages) | 16 Dec 2026 |
| [ST] | The stat-target research, `E:\Proofer\Scratch\wow-mage-macros\2026-12-17-stat-targets\stat-targets.md` and `.json` (its own sources: Forever's client strings and combat-ratings table, its PaperDollFrameStats.lua, Wowhead Forever, Method, Warcraft Tavern) | 17 Dec 2026 |
| [AUD] | Full WoW Forever 1.60.1 recommended-enchants audit across all 9 classes, roles, specs and slots against `public/data/recipes.json`, `E:\Proofer\output\wow-enchanting\enchanting-recipes.md`, and live Forever database/guide checks (RankedBoost, MetaForge, ForeverChanges, Method, Timesaver, Games.gg) | 25 Dec 2026 |
