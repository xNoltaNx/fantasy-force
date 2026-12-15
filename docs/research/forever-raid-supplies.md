# WoW Forever: raid supplies research

Researched 14 Dec 2026. Item ids and professions come from the repo catalogue (`public/data/recipes.json`, generated 2026-11-27, namespace `static-forever-us`) unless a row says otherwise. No item in the tables below carries `x: 1` (the catalogue has 370 such recipes, none of them used here).

## 1. What Forever is

- **Launch:** 4 Nov 2026, 3:00 pm PST (23:00 UTC). Blizzard: https://worldofwarcraft.blizzard.com/en-us/news/24302093 ; wiki: https://warcraft.wiki.gg/wiki/WoW_Forever
- **Base:** a reimagined original Azeroth in the first year of the game (25 ADP), after Warcraft III Reforged: Forsaken Kingdom and before Molten Core; a permanent realm alongside retail and Classic. Level cap 60, no planned increase. (Blizzard, wiki.gg.)
- **Raids open now:** all three unlocked 9 Dec 2026, 23:00 UTC (wiki.gg):
  - Barrow Deeps (Mount Hyjal), new, **10-player**, 8 bosses.
  - Hyjal Summit (Mount Hyjal), new, **20-player**, 13 bosses.
  - Onyxia's Lair (Dustwallow Marsh), returning, **40-player**.
  - Molten Core, Blackwing Lair and the rest of the Classic raids are not in the launch list.
- **Schedule (wiki.gg, from Blizzard roadmap):** Hardcore mode winter 2026/27. Spring 2027: 2 new raids, 2 new dungeons, legendary questline. Summer 2027: a revamped iconic raid, a new raid, profession and Legacy updates.
- **Skyborne:** new neutral playable race (starts on Zephras Isle, paid unlock). No consumable effect found.
- **Changes that touch consumables:**
  - World buffs fall off on entering a raid instance (wiki.gg, skycoach). Chronoboon Displacer and Cozy Sleeping Bag carry over from Season of Discovery.
  - Basic healing potions moved from Alchemy to First Aid. The catalogue agrees: Major Healing Potion is First Aid.
  - Many recipes are new or updated. Some are vendor-sold; high-end ones need Merchant's Favor plus reputation. The catalogue holds Forever-only items with ids 246xxx to 274xxx.
  - Flasks last 2 h and survive death; only one flask at a time. Elixirs are one per category and are lost on death (skycoach). Potions share a 2 minute cooldown; runes, healthstones and mana gems share a separate cooldown. Engineering explosives share a 1 minute cooldown.
  - Well Fed lasts 15 minutes; the Gourmand Legacy talent doubles it (skycoach).
  - Protection potions are said to last shorter than in Classic (skycoach).
  - New "Natural" flasks: 30 Stamina plus 2% of a stat, only active in Mount Hyjal, Hyjal Summit and Barrow Deeps. Recipes drop in the new raids and bind on pickup, so they are not craftable yet (Wowhead guide summary; conquestcapped; rankedboost).
  - Hotfix 1 Dec: healing potions, bandages and food restore 25% more Health; bandages are worth using (skycoach).
  - Hotfix 11 Dec (https://www.warcrafttavern.com/forever/news/alchemy-supply-crate-changes-wow-forever-hotfixes-for-december-11/): 30 minute stat elixirs now last 1 hour; Winterfall and Distilled Firewater 30 min; several flask and elixir recipes cheaper; Damaged Undermine Supply Crate yields more herbs, Dark Rune and Death Lotus. Reagent counts in the catalogue (generated 27 Nov) are therefore stale for these recipes; re-pull before relying on them.
  - Hotfix 10 Dec: Barrow Deeps and Hyjal Summit enemies deal 25% less melee damage plus health cuts (warcrafttavern). Raids are still being retuned, so expect consumable demand to change.
- **Source quality:** the Wowhead Forever consumables guide (https://www.wowhead.com/forever/guide/consumables-elixirs-stacking-overview-guide, patch 1.60.1, updated 9 Dec) exists but its body is client-rendered and could not be read; only its search snippet was seen. Item lists below come from community guides (conquestcapped.com, rankedboost.com, skycoach.gg) and wiki.gg, and every name and id was checked against the catalogue. Wowhead's boss-by-boss data was not available, so per-raid damage schools are unconfirmed.

## 2. Stock reasoning

Basis: a full 20-player Hyjal Summit roster (about 4 tanks/melee-front, 8 melee/hunters, 6 casters, 4 healers is not fixed; the table uses a rough 6 tank+melee, 6 caster, 4 healer, plus 4 flex), two raid nights of 3 hours each per week, with prog wipes. Numbers are per week and are a starting point. Scale: Barrow Deeps (10) is about half; Onyxia (40) about double for food, elixirs and potions, but protection potions are per tank/healer, not per raider. Skycoach's per-night checklist (20 flasks-equivalent not given) was used for ratios: 2 flasks, 10-15 primary elixirs, 20-30 food, 5-10 healing potions, 10-20 mana potions, 5-10 combat potions, 5-10 protection potions, 10-20 bandages, per raider per 3 h session. Stocks here are per guild per week, so each is that per-raider ratio times the roster share that uses the item, rounded.

## 3. Tables

Columns: Item name | Item id | Profession | Suggested stock | Raids/role | Source | Notes.

### Flasks

| Item name | Item id | Profession | Suggested stock | Raids/role | Source | Notes |
|---|---|---|---|---|---|---|
| Flask of the Titans | 13510 | Alchemy | 12 | All raids; tanks, melee, hunters | catalogue; conquestcapped | Black Lotus recipe; 1,200 max health. Hotfix 11 Dec cut reagents (20 Gromsblood, 6 Stonescale Oil), catalogue may be stale. |
| Flask of Supreme Power | 13512 | Alchemy | 10 | Hyjal Summit, Barrow Deeps; casters, Ret/Prot paladin | catalogue; conquestcapped | Black Lotus; 150 spell damage. |
| Flask of Distilled Wisdom | 13511 | Alchemy | 6 | Hyjal Summit, Barrow Deeps; healers | catalogue; conquestcapped | Black Lotus; 2,000 max mana. |
| Flask of Chromatic Resistance | 13513 | Alchemy | 6 | Onyxia's Lair; tanks, fire-heavy fights | catalogue; skycoach | Black Lotus; 25 all resistances. Use instead of Natural flasks in Onyxia (their bonus is inactive there). |
| Flask of Natural Aggression | 274274 | Alchemy | 0 (optional) | Hyjal zones only; melee, hunters | catalogue; conquestcapped | Death Lotus, Imbued Vial, Demonsage. Recipe is a raid drop, bind on pickup; not craftable yet. Skip until someone learns it. |
| Flask of Natural Accuracy | 274273 | Alchemy | 0 (optional) | Hyjal zones; melee below hit cap | catalogue; conquestcapped | As above. |
| Flask of Natural Precision | 274275 | Alchemy | 0 (optional) | Hyjal zones; tanks, front-line melee | catalogue; conquestcapped | As above; Marefoil instead of Demonsage. |
| Flask of Natural Swiftness | 274276 | Alchemy | 0 (optional) | Hyjal zones; melee, hunters | catalogue; conquestcapped | As above. Sources disagree on the level requirement (50 vs 55). |

### Elixirs

| Item name | Item id | Profession | Suggested stock | Raids/role | Source | Notes |
|---|---|---|---|---|---|---|
| Elixir of the Mongoose | 13452 | Alchemy | 40 | All; agility melee, hunters | catalogue; conquestcapped | 25 Agi, 2% crit. |
| Elixir of the Grizzly | 250351 | Alchemy | 30 | All; strength melee | catalogue; conquestcapped | Forever-added recipe. |
| Elixir of Ferocity | 250350 | Alchemy | 10 | All; melee | catalogue; conquestcapped | 18 Str 18 Agi. |
| Elixir of Cunning | 250328 | Alchemy | 10 | All; hunters | catalogue; conquestcapped | 25 Agi 25 Int. |
| Elixir of Greater Strength | 9206 | Alchemy | 10 | All; tanks, melee | catalogue; rankedboost | Cheap fill-in. |
| Elixir of Greater Agility | 9187 | Alchemy | 10 | All; melee | catalogue; rankedboost | Cheap fill-in. |
| Elixir of Brute Force | 13453 | Alchemy | 10 | All; tanks | catalogue; conquestcapped | |
| Greater Arcane Elixir | 13454 | Alchemy | 30 | Hyjal Summit, Barrow Deeps; casters | catalogue; conquestcapped | 35 spell damage. |
| Elixir of Shadow Power | 9264 | Alchemy | 10 | Casters (warlocks) | catalogue; conquestcapped | |
| Elixir of Nature Power | 250343 | Alchemy | 10 | Casters (nature spec) | catalogue; conquestcapped | Forever recipe. |
| Elixir of Frost Power | 17708 | Alchemy | 10 | Mages | catalogue; conquestcapped | Low value (15). |
| Elixir of Fire Power | 6373 | Alchemy | 0 | Not recommended | catalogue | Low value (10). Skip. |
| Elixir of Holy Power | 21546 | Alchemy | 6 | Holy casters, healers | catalogue; rankedboost | Not in conquestcapped list; low confidence. |
| Elixir of the Owl | 250337 | Alchemy | 20 | Casters, healers | catalogue; conquestcapped | 25 Int, 2% crit. |
| Greater Mageblood Elixir | 250341 | Alchemy | 30 | Healers, casters | catalogue; conquestcapped | 20 mp5. |
| Mageblood Elixir | 20007 | Alchemy | 0 | Lower rank | catalogue | Skip. |
| Greater Cleric's Elixir | 250333 | Alchemy | 20 | Healers | catalogue; conquestcapped | 40 healing. |
| Elixir of Sages | 250338 | Alchemy | 12 | Healers | catalogue; conquestcapped | Different item from "Elixir of the Sages" (13447). |
| Elixir of the Whale | 250348 | Alchemy | 8 | Healers | catalogue; rankedboost | |
| Elixir of Greater Spirit | 250347 | Alchemy | 0 | Healers | catalogue; rankedboost | Weak; skip unless wanted. |
| Elixir of the Phalanx | 250329 | Alchemy | 12 | All; tanks | catalogue; conquestcapped | 400 hp, 500 armor. |
| Elixir of Greater Fortitude | 250335 | Alchemy | 12 | All; tanks | catalogue; conquestcapped | 400 hp. |
| Elixir of Greater Defense | 13445 | Alchemy | 8 | All; tanks | catalogue; conquestcapped | |
| Major Troll's Blood Elixir | 20004 | Alchemy | 8 | All; tanks | catalogue; conquestcapped | |
| Elixir of Wicked Regeneration | 250336 | Alchemy | 0 | Tanks | catalogue; rankedboost | Skip. |
| Gift of Arthas | 9088 | Alchemy | 10 | Tanks, melee; shadow-damage fights | catalogue; conquestcapped | |
| Distilled Firewater | 246948 | Alchemy | 20 | All; melee | catalogue; conquestcapped | 35 attack power; 30 min after 11 Dec hotfix. |

### Food

| Item name | Item id | Profession | Suggested stock | Raids/role | Source | Notes |
|---|---|---|---|---|---|---|
| Steaming Stag Steak | 250071 | Cooking | 40 | All; strength melee | catalogue; conquestcapped | 20 Str. |
| Bear Bruscitti | 250070 | Cooking | 20 | All; strength melee | catalogue; conquestcapped | 20 Str. |
| Smoked Desert Dumplings | 20452 | Cooking | 20 | All; strength melee | catalogue; conquestcapped | |
| Swiftstrike Steak | 250072 | Cooking | 40 | All; agility melee, hunters | catalogue; conquestcapped | 20 Agi. |
| Mightfish Steak | 13934 | Cooking | 20 | All; physical DPS | catalogue; conquestcapped | 40 AP or 1% crit. |
| Grilled Squid | 13928 | Cooking | 20 | All; physical DPS | catalogue; conquestcapped | |
| Baked Salmon | 13935 | Cooking | 30 | All; casters | catalogue; conquestcapped | 28 spell damage. |
| Lobster Stew | 13933 | Cooking | 30 | All; casters | catalogue; conquestcapped | |
| Sage's Tea | 249870 | Cooking | 30 | All; healers | catalogue; conquestcapped | |
| Soaring Pamplona | 250066 | Cooking | 20 | All; healers | catalogue; conquestcapped | Same effect as Sage's Tea. |
| Bat Hachee | 250067 | Cooking | 20 | All; healers | catalogue; conquestcapped | |
| Dirge's Kickin' Chimaerok Chops | 21023 | Cooking | 30 | All; tanks | catalogue; conquestcapped | 25 Stamina. |
| Savory Turtle Stew | 250068 | Cooking | 20 | All; tanks | catalogue; conquestcapped | 20 Stamina. |
| Dragonbreath Chili | 12217 | Cooking | 0 | Utility | catalogue; conquestcapped | Novelty; skip. |

### Potions

| Item name | Item id | Profession | Suggested stock | Raids/role | Source | Notes |
|---|---|---|---|---|---|---|
| Major Healing Potion | 13446 | First Aid | 60 | All; everyone | catalogue; conquestcapped | Forever moved basic healing potions to First Aid; catalogue confirms. |
| Major Mana Potion | 13444 | Alchemy | 80 | All; mana users | catalogue; conquestcapped | |
| Superior Mana Potion | 13443 | Alchemy | 0 | Fallback | catalogue | Skip. |
| Mighty Rage Potion | 13442 | Alchemy | 20 | All; warriors, feral druids | catalogue; conquestcapped | |
| Major Frenzy Potion | 250943 | Alchemy | 40 | Hyjal Summit; physical DPS | catalogue; conquestcapped | Forever recipe; 80 AP. |
| Major Spellblasting Potion | 250937 | Alchemy | 30 | Hyjal Summit; casters | catalogue; conquestcapped | Forever recipe. |
| Major Mender's Potion | 250949 | Alchemy | 20 | Hyjal Summit; healers | catalogue; conquestcapped | Forever recipe. |
| Greater Stoneshield Potion | 13455 | Alchemy | 20 | All; tanks | catalogue; conquestcapped | |
| Free Action Potion | 5634 | Alchemy | 10 | Situational | catalogue; conquestcapped | |
| Limited Invulnerability Potion | 3387 | Alchemy | 6 | Situational | catalogue; conquestcapped | |
| Purification Potion | 13462 | Alchemy | 10 | Barrow Deeps, Hyjal; dispel gaps | catalogue; skycoach | |
| Swiftness Potion | 2459 | Alchemy | 0 | | catalogue | Listed only by rankedboost; skip. |
| Magic Resistance Potion | 9036 | Alchemy | 0 | | catalogue | Listed only by rankedboost; skip. |

### Protection potions

| Item name | Item id | Profession | Suggested stock | Raids/role | Source | Notes |
|---|---|---|---|---|---|---|
| Greater Fire Protection Potion | 13457 | Alchemy | 40 | Onyxia's Lair (40-player); tanks, healers; Hyjal fire fights | catalogue; skycoach | Skycoach's main Onyxia pick. Time to incoming damage. |
| Greater Nature Protection Potion | 13458 | Alchemy | 20 | Barrow Deeps, Hyjal Summit | catalogue; skycoach | Situational. |
| Greater Frost Protection Potion | 13456 | Alchemy | 20 | Barrow Deeps, Hyjal Summit | catalogue; skycoach | Situational. |
| Greater Shadow Protection Potion | 13459 | Alchemy | 20 | Barrow Deeps, Hyjal Summit | catalogue; skycoach | Situational. |
| Greater Arcane Protection Potion | 13461 | Alchemy | 10 | Hyjal Summit | catalogue; conquestcapped | Situational. |

### Weapon stones and oils

| Item name | Item id | Profession | Suggested stock | Raids/role | Source | Notes |
|---|---|---|---|---|---|---|
| Elemental Sharpening Stone | 18262 | Blacksmithing | 30 | All; melee | catalogue; conquestcapped | 2% crit. About 2 per melee per night. |
| Dense Sharpening Stone | 12404 | Blacksmithing | 20 | All; sword/axe/dagger users | catalogue; conquestcapped | Cheap alternative. |
| Dense Weightstone | 12643 | Blacksmithing | 10 | All; mace/staff users | catalogue; conquestcapped | |
| Brilliant Wizard Oil | 20749 | Enchanting | 30 | All; casters | catalogue; rankedboost | Preferred over Wizard Oil. |
| Wizard Oil | 20750 | Enchanting | 0 | Fallback | catalogue; conquestcapped | Leveling grade; skip. |
| Brilliant Mana Oil | 20748 | Enchanting | 20 | All; healers | catalogue; rankedboost | |
| Lesser Mana Oil | 20747 | Enchanting | 0 | Fallback | catalogue; conquestcapped | Skip. |

### Bandages and engineering

| Item name | Item id | Profession | Suggested stock | Raids/role | Source | Notes |
|---|---|---|---|---|---|---|
| Heavy Runecloth Bandage | 14530 | First Aid | 80 | All; everyone (Barrow Deeps pick) | catalogue; skycoach | Skycoach: 10-20 per progression raider session. Stocked for tanks and melee only. |
| Runecloth Bandage | 14529 | First Aid | 0 | Fallback | catalogue | Skip. |
| Goblin Sapper Charge | 10646 | Engineering | 40 | Hyjal Summit; all melee/casters willing | catalogue; conquestcapped | Damages the user. |
| Dense Dynamite | 18641 | Engineering | 40 | Hyjal Summit | catalogue; conquestcapped | |
| EZ-Thro Thorium Grenade | 260816 | Engineering | 20 | Hyjal Summit, trash packs | catalogue; conquestcapped | Forever recipe. |
| Thorium Grenade | 15993 | Engineering | 0 | Classic version | catalogue | Skip. |

### Not craftable here (not in the catalogue)

| Item name | Item id | Profession | Suggested stock | Raids/role | Source | Notes |
|---|---|---|---|---|---|---|
| Dark Rune | 20520 | none known | none | Mana users, Hyjal Summit | conquestcapped | Not in catalogue. Drops; hotfix 11 Dec says Undermine crates can hold it. Do not add as a goal. |
| Demonic Rune | 12662 | none known | none | Mana users | conquestcapped | Not in catalogue. |
| Major Healthstone | 9421 | Warlock spell | none | Everyone | conquestcapped | Not in catalogue. |
| Winterfall Firewater | 12820 | none | none | Melee | conquestcapped | Not in catalogue; loot item. |
| Consecrated Sharpening Stone | 23122 | none | none | Undead fights | conquestcapped | Not in catalogue; not a Forever raid need. |
| Juju Ember / Power / Might / Guile | 12455 / 12451 / 12460 / (n/a) | none | none | Fire resistance, melee, casters | conquestcapped; rankedboost | Not in catalogue; reputation or drop items. |
| Gordok Green Grog, Rumsey Rum Black Label, Kreeg's Stout Beatdown | 18269 / 21151 / 18284 | none | none | Optional | conquestcapped | Not in catalogue; drinks from vendors/drops. |

## 4. Open questions

1. The Wowhead Forever consumables guide (patch 1.60.1) and raid pages could not be read (JavaScript-rendered). Someone should open them to confirm role lists and per-boss damage schools.
2. Which Forever recipes are still obtainable? Natural flasks are raid-drop, bind-on-pickup. Flasks of the Titans etc. need Black Lotus; check its source (Undermine crate, node) before setting those stocks.
3. Flask level requirement (50 vs 55) is disputed between sources.
4. Do protection potions really last shorter in Forever, and how much? Only skycoach says so.
5. Catalogue reagent counts date from 27 Nov and pre-date the 11 Dec recipe hotfix; re-pull before farming.
6. Stock counts are judgement, not measured. The raid roster split and number of nights per week are assumed; adjust per guild.
7. Hyjal Summit is a 13-boss raid; its per-boss resistances are unknown. Fire protection is assumed Onyxia-only (assumed from Classic Era for Onyxia fire breath; skycoach agrees).
8. Molten Core is not in Forever's launch schedule; the "Molten Core" example in the brief does not apply yet.

## 5. What's built in (trimmed 14 Dec 2026)

The addon first shipped all 64 items stocked above. The Director asked for "common raid/grouping items not random off/joke items", keeping what each class needs ("so we know how to share reagents") without "random off spec things". `tools/raid-supplies.mjs` now holds 27; an officer can still add any other with New goal.

- **Kept:** the three role flasks; one main elixir per role, plus Shadow Power (warlocks, shadow priests); one food per role; healing, mana, rage, Frenzy, Spellblasting, Mender's and Stoneshield potions; Fire Protection (Onyxia); Elemental Sharpening Stone and the two Brilliant oils; Heavy Runecloth Bandage.
- **Cut, explosives:** Goblin Sapper Charge, Dense Dynamite, EZ-Thro Thorium Grenade.
- **Cut, second-best or the same effect as one kept:** Ferocity, Cunning, Greater Strength, Greater Agility, Brute Force, the Owl, Sages, the Whale, Greater Fortitude, Greater Defense, Major Troll's Blood, Distilled Firewater; Bear Bruscitti, Smoked Desert Dumplings, Mightfish Steak, Grilled Squid, Lobster Stew, Soaring Pamplona, Bat Hachee, Dirge's Kickin' Chimaerok Chops; Dense Sharpening Stone, Dense Weightstone.
- **Cut, one spec or low value:** Nature Power, Frost Power, Holy Power.
- **Cut, one odd fight (no boss confirmed to need it):** Flask of Chromatic Resistance, Gift of Arthas, Free Action, Limited Invulnerability, Purification, and Nature, Frost, Shadow and Arcane Protection.
