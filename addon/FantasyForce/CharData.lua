-- FantasyForce: the character panel's data (CharPanel.lua reads it). Plain tables only. Where each line comes from is
-- in docs/research/char-panel-data.md, by the source keys in brackets ([WH] and the rest).
local _, ns = ...
if type(ns) ~= "table" then return end
local D = {}
ns.charData = D

-- The slots, in the game's order (its character window, left column, right column, then the weapons). id: the game's
-- inventory slot. enchant: the kind of enchant that goes there, by Enchanting or an item ("weapon" and "offhand" are
-- worked out from the item: a two-hander takes 2H enchants, a shield shield ones, a held-in-off-hand item the off-hand
-- ones; "ranged" only a bow, gun or crossbow, never a wand). The head and legs take arcanums, the shoulders the Argent
-- Dawn's mantles [IE]; the belt's only enchants are Engineering's Tinkers, none open yet, so its chevron waits for one
-- that is. look: worn for its look (the shirt and tabard): round the hero, as the game's window has them, but not in
-- the list.
D.SLOTS = {
  { key = "head", id = 1, label = "Head", enchant = "head" },
  { key = "neck", id = 2, label = "Neck", enchant = "neck" },
  { key = "shoulder", id = 3, label = "Shoulders", enchant = "shoulder" },
  { key = "back", id = 15, label = "Back", enchant = "cloak" },
  { key = "chest", id = 5, label = "Chest", enchant = "chest" },
  { key = "shirt", id = 4, label = "Shirt", look = true },
  { key = "tabard", id = 19, label = "Tabard", look = true },
  { key = "wrist", id = 9, label = "Wrist", enchant = "bracer" },
  { key = "hands", id = 10, label = "Hands", enchant = "gloves" },
  { key = "waist", id = 6, label = "Waist", enchant = "waist" },
  { key = "legs", id = 7, label = "Legs", enchant = "legs" },
  { key = "feet", id = 8, label = "Feet", enchant = "boots" },
  { key = "finger1", id = 11, label = "Ring" },
  { key = "finger2", id = 12, label = "Ring" },
  { key = "trinket1", id = 13, label = "Trinket" },
  { key = "trinket2", id = 14, label = "Trinket" },
  { key = "mainhand", id = 16, label = "Main hand", enchant = "weapon" },
  { key = "offhand", id = 17, label = "Off hand", enchant = "offhand" },
  { key = "ranged", id = 18, label = "Ranged", enchant = "ranged" },
}

-- The words for each kind of slot, as the enchants' names say them ("best for your Bracers").
D.KIND_NAMES = { neck = "Necklace", cloak = "Cloak", chest = "Chest", bracer = "Bracers", gloves = "Gloves",
  boots = "Boots", weapon = "Weapon", ["2h"] = "Two-hander", shield = "Shield", offhand = "Off-hand",
  head = "Head", legs = "Legs", shoulder = "Shoulders", waist = "Belt", ranged = "Ranged weapon" }

-- The roles an enchant or a stat list is for. A character's role comes from its spec and the roles it set (CharPanel.lua's
-- roleFor); the panel lets them look at another of their class's roles.
D.ROLES = { caster = "Caster", healer = "Healer", tank = "Tank", melee = "Melee", agility = "Melee", hunter = "Hunter" }
D.CLASS_ROLES = {
  WARRIOR = { "melee", "tank" }, PALADIN = { "healer", "tank", "melee" }, HUNTER = { "hunter" }, ROGUE = { "agility" },
  PRIEST = { "healer", "caster" }, SHAMAN = { "healer", "caster", "melee" }, MAGE = { "caster" }, WARLOCK = { "caster" },
  DRUID = { "healer", "caster", "agility", "tank" },
}

-- The best enchants on Forever today, by the kind of slot. Only formulas someone can get now: Molten Core and
-- Ahn'Qiraj aren't open, so their formulas (Weapon Spell Power and Healing Power, the school gloves but these, Threat)
-- are left out [M] [RB-R], and so are the new ones with no known source [M] [W].
--   name, effect (Forever's numbers [RB]), recipe and spell (the Enchanting recipe, for the guild's crafters and the
--   craft request [WH] [WHF]), enchant (the id it puts on the item, the second number in a worn item's link: the page
--   tells what's on the gear by it [EID]), source (where its formula comes from), roles = { role = rank, 1 the best },
--   specs = { spec = rank } (a spec's own rank, over its role's: optional), classes (only for these), note (who it's
--   for, in a few words), new (added in Forever), src (keys in the doc).
-- The ranks count the formulas and the item enchants below together, with the research's fixes [IE-FIX].
-- Item enchants [IE] (you get an item and use it on your own gear: an arcanum, a mantle, a leatherworker's kit, an
-- engineer's scope) are rows in the same lists, with: item (the one you use), enchant, takes (the libram, if any, then
-- reagents = { { item, count, name } } and gold: what the turn-in or the craft takes), maker (the profession that makes
-- it: none for a turn-in), and open: "yes" when players can get it today; "unknown" (in the game, no source found) and
-- "no" (its content isn't open) are kept for when they are, and never shown.
-- otherOnly (weapon rows, no roles): the leveling, proc and slayer enchants, never recommended, only listed under the
-- tip's "Other enchants" (CharPanel.lua's otherEnchants), Molten Core's two among them, said to be not open yet: a
-- guildmate may have them one day.
local BENERIS = "Beneris, Crossroads camp: Honored, 240 Merchant's Favor"
local function R(item, count, name) return { item = item, count = count, name = name } end
-- an item enchant's row for one slot: its own roles there
local function on(base, roles)
  local t = {}
  for k, v in pairs(base) do t[k] = v end
  t.roles = roles
  return t
end
local ALL = function(n) return { caster = n, healer = n, tank = n, melee = n, agility = n, hunter = n } end

-- Arcanums, the head's and the legs' [IE]: a libram that drops, turned in with reagents to an NPC for the arcanum.
local LYDROS = "Lorekeeper Lydros, Dire Maul library: a turn-in, no gold. Elven Legends first"
local MATHREDIS = "Mathredis Firestar, Flame Crest, Burning Steppes: a turn-in, 30 gold"
local PBD, LBS, BD = "Pristine Black Diamond", "Large Brilliant Shard", "Black Diamond"
local LESSER = "level 48-58 humanoids"
local FOCUS = { name = "Arcanum of Focus", effect = "+8 Spell Damage and Healing", item = 18330, enchant = 2544, open = "yes",
  source = LYDROS, quest = 7484, libram = { item = 18333, name = "Libram of Focus", drops = "Dire Maul West" },
  reagents = { R(18335, 1, PBD), R(14344, 4, LBS), R(12753, 2, "Skin of Shadow") }, note = "Casters' and healers' best",
  src = "IE WHT WHQ WHB LP" }
local RAPIDITY = { name = "Arcanum of Rapidity", effect = "+1% melee and ranged attack speed, not casts", item = 18329,
  enchant = 2543, open = "yes", source = LYDROS, quest = 7483,
  libram = { item = 18332, name = "Libram of Rapidity", drops = "Dire Maul East" },
  reagents = { R(18335, 1, PBD), R(14344, 2, LBS), R(12938, 2, "Blood of Heroes") },
  note = "Its tooltip says haste: swings and shots only", src = "IE WHT DB2 LP WIL" }
local PROTECTION = { name = "Arcanum of Protection", effect = "+1% Dodge", item = 18331, enchant = 2545, open = "yes",
  source = LYDROS, quest = 7485, libram = { item = 18334, name = "Libram of Protection", drops = "Dire Maul North" },
  reagents = { R(18335, 1, PBD), R(14344, 2, LBS), R(12735, 1, "Frayed Abomination Stitching") }, src = "IE WHT WHQ" }
local VORACITY = { libram = { item = 11737, name = "Libram of Voracity", drops = LESSER }, quest = 4484, gold = 30,
  source = MATHREDIS .. ". Pick its stat at the turn-in", open = "yes",
  reagents = { R(11754, 1, BD), R(11951, 4, "Whipper Root Tuber"), R(11563, 4, "Crystal Force") }, src = "IE WHT WHQ" }
local function voracity(stat, item, enchant)
  local t = on(VORACITY)
  t.name, t.effect, t.item, t.enchant = "Lesser Arcanum of Voracity (" .. stat .. ")", "+8 " .. stat, item, enchant
  return t
end
local VOR_STR, VOR_STA, VOR_AGI = voracity("Strength", 11645, 1506), voracity("Stamina", 11646, 1507), voracity("Agility", 11647, 1508)
local VOR_INT, VOR_SPI = voracity("Intellect", 11648, 1509), voracity("Spirit", 11649, 1510)
local RUMINATION = { name = "Lesser Arcanum of Rumination", effect = "+150 Mana", item = 11622, enchant = 1483, open = "yes",
  source = MATHREDIS, quest = 4463, gold = 30, libram = { item = 11732, name = "Libram of Rumination", drops = LESSER },
  reagents = { R(11754, 1, BD), R(11752, 1, "Black Blood of the Tormented"), R(8424, 1, "Gizzard Gum") }, src = "IE WHT WHQ" }
local CONSTITUTION = { name = "Lesser Arcanum of Constitution", effect = "+150 Health", item = 11642, enchant = 1503,
  open = "yes", source = MATHREDIS, quest = 4481, gold = 30, libram = { item = 11733, name = "Libram of Constitution", drops = LESSER },
  reagents = { R(11754, 1, BD), R(8411, 1, "Lung Juice Cocktail"), R(11952, 4, "Night Dragon's Breath") },
  note = "Tanks, and everyone in PvP", src = "IE WHT WHQ WHB" }
local TENACITY = { name = "Lesser Arcanum of Tenacity", effect = "+125 Armor", item = 11643, enchant = 1504, open = "yes",
  source = MATHREDIS, quest = 4482, gold = 30, libram = { item = 11734, name = "Libram of Tenacity", drops = LESSER },
  reagents = { R(11754, 1, BD), R(11564, 4, "Crystal Ward"), R(11753, 1, "Eye of Kajal") }, src = "IE WHT WHQ" }
local RESILIENCE = { name = "Lesser Arcanum of Resilience", effect = "+20 Fire Resistance", item = 11644, enchant = 1505,
  open = "yes", source = MATHREDIS, quest = 4483, gold = 30, libram = { item = 11736, name = "Libram of Resilience", drops = LESSER },
  reagents = { R(11754, 1, BD), R(11567, 4, "Crystal Spire"), R(11751, 1, "Burning Essence") }, note = "Fire resistance sets",
  src = "IE WHT WHQ" }
local MATAUS = "Mataus the Wrathcaster, Light's Hope Chapel: 30 gold. Not confirmed open in Forever"
local ICE_GUARD = { name = "Ice Guard", effect = "+10 Frost Resistance", item = 22636, enchant = 2682, open = "unknown",
  source = MATAUS, gold = 30, reagents = { R(22524, 10, "Insignia of the Crusade") }, src = "IE CW-GRD" }
local SHADOW_GUARD = { name = "Shadow Guard", effect = "+10 Shadow Resistance", item = 22638, enchant = 2683, open = "unknown",
  source = MATAUS, gold = 30, reagents = { R(22524, 10, "Insignia of the Crusade") }, src = "IE CW-GRD" }

-- Leatherworkers' armor kits [IE]: anyone can use one on chest, legs, hands or feet (it replaces that slot's enchant).
local KIT = { R(15564, 1, "Rugged Armor Kit"), R(11176, 2, "Dream Dust") }
local MYSTIC = { name = "Mystic Rugged Armor Kit", effect = "+6 Spell Power, +40 Armor", item = 252487, enchant = 8492,
  new = true, open = "yes", maker = "Leatherworking",
  source = "Leatherworking 235. Pattern: Pawani, Durotar Supply and Logistics camp: Honored, 90 Merchant's Favor",
  reagents = { KIT[1], KIT[2], R(13444, 2, "Major Mana Potion"), R(249429, 1, "Pristine Scale"), R(248824, 1, "Fel Hide") },
  src = "IE WHT M-DSL M-LW WT-BAL" }
local FORCEFUL = { name = "Forceful Rugged Armor Kit", effect = "+10 Attack Power, +40 Armor", item = 252488, enchant = 8491,
  new = true, open = "yes", maker = "Leatherworking",
  source = "Leatherworking 235. Pattern: Jangdor Swiftstrider, Camp Mojache, Feralas (Alliance: Nioma, Hinterlands)",
  reagents = { KIT[1], KIT[2], R(9206, 2, "Elixir of Greater Strength"), R(249429, 1, "Pristine Scale"), R(248824, 1, "Fel Hide") },
  src = "IE WHT M-LW" }
local RUGGED = { name = "Rugged Armor Kit", effect = "+5 Stamina, +40 Armor", item = 15564, enchant = 8490, open = "yes",
  maker = "Leatherworking", source = "Leatherworking 225: the trainer's pattern", reagents = { R(8170, 5, "Rugged Leather") },
  note = "Cheap", src = "IE WHT M-LW" }
local WILD = { name = "Wild Leather Armor Kit", effect = "+4 Defense, +10 Stamina", item = 279258, enchant = 8719, new = true,
  open = "unknown", maker = "Leatherworking", source = "Leatherworking 300. Pattern: source unknown",
  reagents = { R(248825, 22, "Fel Leather"), R(14341, 3, "Rune Thread") }, src = "IE WHT M-LW" }

-- The Argent Dawn's Mantles of the Dawn, the shoulders' [IE]: from its quartermasters (Hasana at The Bulwark for the
-- Horde, Miranda Breechlock at Light's Hope) for Valor Tokens.
local function mantle(school, item, enchant, spell)
  return { name = school .. " Mantle of the Dawn", effect = "+5 " .. school .. " Resistance", item = item, enchant = enchant,
    open = "yes", source = "Argent Dawn Quartermaster: Revered, after the quest Mantles of the Dawn",
    reagents = { R(12844, 10, "Argent Dawn Valor Token") }, note = "For " .. school:lower() .. " fights", src = "IE M-AD CW-MAN" }
end
local CHROMATIC = { name = "Chromatic Mantle of the Dawn", effect = "+5 All Resistances", item = 18182, enchant = 2488,
  open = "yes", source = "Argent Dawn Quartermaster: Exalted, after the quest Chromatic Mantle of the Dawn",
  reagents = { R(12844, 25, "Argent Dawn Valor Token") }, note = "Nothing with power is open for shoulders yet",
  src = "IE M-AD CW-MAN" }

-- Engineering's belt Tinkers [IE]: an engineer's own belt only, and none can be had yet ("not available to players").
local TINKER = "Engineering 280: on your own belt. Schematic: no source yet"
local function tinker(what, effect, item, enchant, part)
  return { name = "Tinker: " .. what, effect = effect, item = item, enchant = enchant, open = "no", new = true,
    maker = "Engineering", engineerOnly = true, source = TINKER,
    reagents = { R(238737, 1, "Tinkerbox"), R(16006, 1, "Delicate Arcanite Converter"), part }, src = "IE WHT DB2 WHI" }
end

-- Engineers' scopes, for a bow, gun or crossbow [IE].
local SAFT = { name = "SAF-T Ultra Precision Scope", effect = "+2% Crit with your bow, gun or crossbow", item = 279272,
  enchant = 8720, new = true, open = "unknown", maker = "Engineering", source = "Engineering 300. Schematic: source unknown",
  reagents = { R(251290, 1, "Legionite Bar"), R(251291, 12, "Heavy Thorium Bar") }, src = "IE M-ENG" }
local SNIPER = { name = "Sniper Scope", effect = "+7 Damage", item = 10548, enchant = 664, open = "yes", maker = "Engineering",
  source = "Engineering 240. Schematic: a drop", reagents = { R(10559, 1, "Mithril Tube"), R(7910, 1, "Star Ruby"), R(6037, 2, "Truesilver Bar") },
  src = "IE M-ENG" }
local DEADLY = { name = "Deadly Scope", effect = "+5 Damage", item = 10546, enchant = 663, open = "yes", maker = "Engineering",
  source = "Engineering 210. Schematic: a vendor", reagents = { R(10559, 1, "Mithril Tube"), R(7909, 2, "Aquamarine"), R(4304, 2, "Thick Leather") },
  src = "IE M-ENG" }

local SHIELD_SPIKE = { name = "Thorium Shield Spike", effect = "Deals 20-30 damage on block", item = 12645, enchant = 1704,
  open = "yes", maker = "Blacksmithing", source = "Blacksmithing 250. Plans: world drop",
  reagents = { R(12359, 4, "Thorium Bar"), R(12644, 4, "Dense Grinding Stone"), R(7076, 2, "Essence of Earth") },
  note = "Threat and AoE damage", src = "GGS AUD" }

local CRUSADER = { name = "Crusader", effect = "Heals you and adds 100 Strength now and then", spell = 20034,
  recipe = "Enchant Weapon - Crusader", enchant = 1900, source = "Drop: Scarlet Spellbinder, Western Plaguelands", src = "W M" }
D.ENCHANTS = {
  cloak = {
    { name = "Greater Resistance", effect = "+5 All Resistances", spell = 20014, recipe = "Enchant Cloak - Greater Resistance",
      enchant = 1888, source = "Drop in Sunken Temple", roles = { caster = 1, healer = 1, melee = 3, agility = 3, hunter = 3, tank = 3 }, src = "W CW" },
    { name = "Superior Defense", effect = "+70 Armor", spell = 20015, recipe = "Enchant Cloak - Superior Defense", enchant = 1889,
      source = "Lorelae Wintersong, Moonglade", roles = { tank = 1, caster = 2, healer = 2 }, src = "M W AUD" },
    { name = "Resistance", effect = "+3 All Resistances", spell = 13794, recipe = "Enchant Cloak - Resistance", enchant = 903,
      source = "Enchanting trainer", roles = { caster = 3, healer = 3 }, note = "A cheap start", src = "M RB AUD" },
    { name = "Agility", effect = "+5 Agility", spell = 1219587, recipe = "Enchant Cloak - Agility", new = true, enchant = 7667,
      source = BENERIS, roles = { agility = 1, hunter = 1, melee = 1, tank = 2 }, src = "TS WHF" },
    { name = "Minor Agility", effect = "+3 Agility", spell = 13419, recipe = "Enchant Cloak - Minor Agility", enchant = 247,
      source = "Kulwia, Stonetalon Mountains", roles = { agility = 2, hunter = 2, melee = 2 }, note = "A cheap start", src = "W RB" },
    { name = "Greater Defense", effect = "+60 Armor", spell = 13746, recipe = "Enchant Cloak - Greater Defense", enchant = 884,
      source = "Enchanting trainer", roles = { tank = 4 }, src = "M RB AUD" },
  },
  chest = {
    on(MYSTIC, { caster = 1, healer = 1 }),
    { name = "Greater Stats", effect = "+4 All Stats", spell = 20025, recipe = "Enchant Chest - Greater Stats", enchant = 1891,
      source = "Rare world drop: buy it at the auction house", roles = { caster = 2, healer = 2, melee = 1, agility = 1, hunter = 1, tank = 2 },
      src = "W M IE-FIX AUD" },
    on(FORCEFUL, { melee = 2, agility = 2, hunter = 2 }),
    { name = "Major Intellect", effect = "+10 Intellect", spell = 20028, recipe = "Enchant Chest - Major Intellect", enchant = 1893,
      source = "Drop: Scarlet Enchanter, Eastern Plaguelands", roles = { caster = 3, healer = 3 }, src = "W WHF IE-FIX AUD" },
    { name = "Major Stamina", effect = "+10 Stamina", spell = 20026, recipe = "Enchant Chest - Major Stamina", enchant = 1892,
      source = "Qia, Winterspring", roles = { tank = 1, melee = 3, agility = 3, hunter = 3, caster = 4, healer = 4 },
      note = "Tanks, and everyone in PvP", src = "M W WHF IE-FIX AUD" },
    on(RUGGED, { tank = 3 }),
    on(WILD, { tank = 1 }),
  },
  bracer = {
    { name = "Greater Spellpower", effect = "+16 Spell Power", spell = 1220624, recipe = "Enchant Bracer - Greater Spellpower",
      enchant = 7665, new = true, source = BENERIS, roles = { caster = 1 }, specs = { Retribution = 2 }, src = "TS WHF AUD" },
    { name = "Healing Power", effect = "+24 Healing, +8 Spell Damage", spell = 23802, recipe = "Enchant Bracer - Healing Power",
      enchant = 2566, source = "Argent Dawn quartermasters: Revered", roles = { healer = 1 }, src = "W CC-AD RB" },
    { name = "Mana Regeneration", effect = "+4 Mana every 5 sec", spell = 23801, recipe = "Enchant Bracer - Mana Regeneration",
      enchant = 2565, source = "Argent Dawn quartermasters: Honored", roles = { healer = 2 }, src = "W CC-AD" },
    { name = "Superior Intellect", effect = "+9 Intellect", spell = 1248661, recipe = "Enchant Bracer - Superior Intellect",
      enchant = 1901, new = true, source = BENERIS, roles = { caster = 2, healer = 3, hunter = 1 },
      note = "Marksmanship hunters, with Careful Aim", src = "TS WHF M-BM" },
    { name = "Superior Strength", effect = "+9 Strength", spell = 20010, recipe = "Enchant Bracer - Superior Strength",
      enchant = 1885, source = "Drop: Deadwind Warlock, Deadwind Pass", roles = { melee = 1, agility = 1, tank = 3 }, src = "W CW-SS" },
    { name = "Greater Strength", effect = "+7 Strength", spell = 13939, recipe = "Enchant Bracer - Greater Strength",
      enchant = 927, source = "Enchanting trainer", roles = { melee = 2, agility = 2 }, note = "A cheap start", src = "M RB AUD" },
    { name = "Superior Stamina", effect = "+9 Stamina", spell = 20011, recipe = "Enchant Bracer - Superior Stamina",
      enchant = 1886, source = "World drop: buy it at the auction house", roles = { tank = 1, hunter = 2, agility = 3, melee = 3, caster = 4 },
      src = "CW W AUD" },
    { name = "Superior Deflection", effect = "+9 Defense", spell = 1248665, recipe = "Enchant Bracer - Superior Deflection",
      enchant = 8214, new = true, source = BENERIS, roles = { tank = 2 }, src = "TS WHF" },
    { name = "Greater Intellect", effect = "+7 Intellect", spell = 20008, recipe = "Enchant Bracer - Greater Intellect",
      enchant = 1883, source = "Drop: Vilebranch Shadowcaster, The Hinterlands", roles = { caster = 3, healer = 4, hunter = 3 }, src = "W M AUD" },
  },
  gloves = {
    -- Mystic kit (+6 SP, +40 Armor) boosts both damage and healing: best for healers, Shadow, Affliction/Demo and general casters;
    -- +20 school enchants win for matching specs, and Minor Haste wins for Fire/Frost Mage and Destruction Warlock [AUD]
    on(MYSTIC, { caster = 1, healer = 1 }),
    { name = "Holy Power", effect = "+20 Holy Damage", spell = 1213622, recipe = "Enchant Gloves - Holy Power", new = true,
      enchant = 7646, source = BENERIS, classes = { PALADIN = true, PRIEST = true }, roles = { melee = 1, tank = 1, caster = 3 },
      note = "Holy damage: Paladins, holy-damage priests", src = "TS WHF M-RET AUD" },
    { name = "Minor Haste", effect = "+1% Attack and Casting Speed", spell = 13948, recipe = "Enchant Gloves - Minor Haste",
      enchant = 931, source = "Enchanting trainer", roles = { caster = 2, healer = 2, melee = 3, agility = 2, hunter = 2 },
      specs = { Fire = 1, Frost = 1, Destruction = 1 }, note = "Faster casts and swings", src = "RB M WHF AUD" },
    -- Arcane spells: an Arcane mage's or a Balance druid's best [WT-BAL]
    { name = "Arcane Power", effect = "+20 Arcane Damage", spell = 1213626, recipe = "Enchant Gloves - Arcane Power", new = true,
      enchant = 7647, source = BENERIS, classes = { MAGE = true, DRUID = true }, roles = { caster = 3 },
      specs = { Arcane = 1, Balance = 1 }, note = "Arcane spells: Arcane mages, Balance druids", src = "TS WHF WT-BAL IE-FIX AUD" },
    { name = "Natural Power", effect = "+20 Nature Damage", spell = 1248645, recipe = "Enchant Gloves - Natural Power", new = true,
      enchant = 8213, source = BENERIS, classes = { SHAMAN = true, DRUID = true }, roles = { caster = 3 },
      specs = { Elemental = 1, Balance = 1 }, note = "Nature spells: Elemental shamans, Balance druids", src = "TS WHF AUD" },
    { name = "Superior Strength", effect = "+15 Strength", spell = 1248640, recipe = "Enchant Gloves - Superior Strength", new = true,
      enchant = 2563, source = BENERIS, roles = { melee = 1, tank = 1 }, specs = { ["Feral Combat"] = 1 }, src = "TS WHF IE-FIX AUD" },
    on(RUGGED, { tank = 2 }),
    { name = "Greater Agility", effect = "+10 Agility", spell = 20012, recipe = "Enchant Gloves - Greater Agility", enchant = 8206,
      source = "Drop: Legashi Rogue, Azshara", roles = { agility = 1, hunter = 1, melee = 2, tank = 3 },
      note = "Feral tanks may still want it", src = "W M WHF IE-FIX AUD" },
    on(FORCEFUL, { agility = 3, hunter = 3, melee = 4 }),
    on(WILD, { tank = 1 }),
  },
  boots = {
    on(MYSTIC, { caster = 1, healer = 1 }),
    on(FORCEFUL, { melee = 1, agility = 3, hunter = 3 }),
    { name = "Greater Agility", effect = "+7 Agility", spell = 20023, recipe = "Enchant Boots - Greater Agility", enchant = 1887,
      source = "Drop: Strashaz Hydra, Dustwallow Marsh", roles = { agility = 1, hunter = 1, melee = 2, tank = 4 }, src = "W AUD" },
    { name = "Greater Stamina", effect = "+7 Stamina", spell = 20020, recipe = "Enchant Boots - Greater Stamina", enchant = 929,
      source = "Drop: Krellack, Silithus", roles = { tank = 1, caster = 3, healer = 4 }, src = "W IE-FIX AUD" },
    { name = "Speed", effect = "+8% Run Speed", spell = 1328948, recipe = "Enchant Boots - Speed", new = true, enchant = 8737,
      source = "Beneris, Crossroads camp: Honored, 180 Merchant's Favor",
      roles = { caster = 2, healer = 2, agility = 2, hunter = 2, tank = 2, melee = 3 },
      note = "Movement fights, PvP and getting about", src = "BEN TS WHF AUD" },
    { name = "Spirit", effect = "+5 Spirit", spell = 20024, recipe = "Enchant Boots - Spirit", enchant = 851,
      source = "Drop: Hematos, Burning Steppes", roles = { healer = 3 }, src = "W AUD" },
    on(RUGGED, { tank = 3 }),
    on(WILD, { tank = 1 }),
  },
  weapon = {
    on(CRUSADER, { melee = 1, agility = 1, tank = 1 }),
    { name = "Agility", effect = "+15 Agility", spell = 23800, recipe = "Enchant Weapon - Agility", enchant = 2564,
      source = "Meilosh, Timbermaw Hold: Honored", roles = { agility = 2, hunter = 1, tank = 2, melee = 3 }, src = "CC-TH M IE-FIX" },
    { name = "Strength", effect = "+15 Strength", spell = 23799, recipe = "Enchant Weapon - Strength", enchant = 2563,
      source = "Lokhtos, Blackrock Depths: Thorium Brotherhood Friendly", roles = { melee = 2 }, src = "CC-TB M" },
    { name = "Recovery", effect = "Heals 5% of your health when you dodge or parry", spell = 1248760, recipe = "Enchant Weapon - Recovery",
      enchant = 8721, new = true, source = "Beneris, Crossroads camp: 45 Merchant's Favor", roles = { tank = 3 }, src = "TS WHF" },
    { name = "Mighty Intellect", effect = "+22 Intellect", spell = 23804, recipe = "Enchant Weapon - Mighty Intellect", enchant = 2568,
      source = "Lokhtos, Blackrock Depths: Thorium Brotherhood Revered", roles = { caster = 1, healer = 2, hunter = 2 }, src = "CC-TB M AUD" },
    { name = "Mighty Spirit", effect = "+22 Spirit", spell = 23803, recipe = "Enchant Weapon - Mighty Spirit", enchant = 2567,
      source = "Lokhtos, Blackrock Depths: Thorium Brotherhood Honored", roles = { healer = 1 }, src = "CC-TB M" },
    { name = "Revelation", effect = "Now and then, your next spell is sure to crit", spell = 1248805, recipe = "Enchant Weapon - Revelation",
      enchant = 8217, new = true, source = "Beneris, Crossroads camp: 45 Merchant's Favor", roles = { caster = 2 }, src = "TS CW-Rev WHF" },
    { name = "Insight", effect = "Now and then, doubles your Spirit for 10 sec", spell = 1248757, recipe = "Enchant Weapon - Insight",
      enchant = 8216, new = true, source = "Beneris, Crossroads camp: 45 Merchant's Favor", roles = { healer = 3 }, src = "TS WHF" },
    -- under Other enchants only [WHF] [IE-DB2], the best known first
    { name = "Fiery Weapon", effect = "Often hits for 40 more Fire damage", spell = 13898, recipe = "Enchant Weapon - Fiery Weapon",
      enchant = 803, source = "Drop: Pyromancer Loregrain, Blackrock Depths", roles = {}, otherOnly = true, src = "WHF M CW" },
    { name = "Lifestealing", effect = "Now and then, steals 30 health for you", spell = 20032, recipe = "Enchant Weapon - Lifestealing",
      enchant = 1898, source = "Drop: Spectral Researcher, Scholomance", roles = {}, otherOnly = true, src = "WHF M GG1" },
    { name = "Icy Chill", effect = "Now and then, slows the target's movement and attacks", spell = 20029,
      recipe = "Enchant Weapon - Icy Chill", enchant = 1894, source = "Drop: Anguished Highborne, Winterspring", roles = {},
      otherOnly = true, src = "WHF W" },
    { name = "Unholy Weapon", effect = "Now and then, a curse: the target hits for 15 less", spell = 20033,
      recipe = "Enchant Weapon - Unholy Weapon", enchant = 1899, source = "Drop: Thuzadin Shadowcaster, Stratholme", roles = {},
      otherOnly = true, src = "WHF GG1" },
    { name = "Superior Striking", effect = "+5 Weapon Damage", spell = 20031, recipe = "Enchant Weapon - Superior Striking",
      enchant = 1897, source = "Drop: Spirestone Warlord, Lower Blackrock Spire", roles = {}, otherOnly = true, src = "WHF M GG1" },
    { name = "Greater Striking", effect = "+4 Weapon Damage", spell = 13943, recipe = "Enchant Weapon - Greater Striking",
      enchant = 805, source = "Enchanting trainer", roles = {}, otherOnly = true, src = "WHF M W" },
    { name = "Striking", effect = "+3 Weapon Damage", spell = 13693, recipe = "Enchant Weapon - Striking",
      enchant = 943, source = "Enchanting trainer", roles = {}, otherOnly = true, src = "WHF M W" },
    { name = "Lesser Striking", effect = "+2 Weapon Damage", spell = 13503, recipe = "Enchant Weapon - Lesser Striking",
      enchant = 241, source = "Enchanting trainer", roles = {}, otherOnly = true, src = "WHF M W" },
    { name = "Demonslaying", effect = "Now and then, stuns a demon and hits it hard", spell = 13915,
      recipe = "Enchant Weapon - Demonslaying", enchant = 912, source = "Rare world drop: Emerald Ooze, The Hinterlands", roles = {},
      otherOnly = true, src = "WHF W" },
    { name = "Minor Beastslayer", effect = "+2 Damage to beasts", spell = 7786, recipe = "Enchant Weapon - Minor Beastslayer",
      enchant = 249, source = "Rare world drop: Takk the Leaper, The Barrens", roles = {}, otherOnly = true, src = "WHF W" },
    { name = "Winter's Might", effect = "+15 Frost Damage", spell = 21931, recipe = "Enchant Weapon - Winter's Might",
      enchant = 2443, source = "Feast of Winter Veil, 15 December to 2 January", roles = {}, otherOnly = true, src = "WHF WV" },
    { name = "Spell Power", effect = "+30 Spell Power", spell = 22749, recipe = "Enchant Weapon - Spell Power",
      enchant = 2504, source = "Drop in Molten Core: not open yet", roles = {}, otherOnly = true, src = "WHF W CW" },
    { name = "Healing Power", effect = "+55 Healing, +19 Spell Damage", spell = 22750, recipe = "Enchant Weapon - Healing Power",
      enchant = 2505, source = "Drop in Molten Core: not open yet", roles = {}, otherOnly = true, src = "WHF W CW" },
  },
  ["2h"] = {
    { name = "Spellblasting", effect = "+65 Spell Power", spell = 1219580, recipe = "Enchant 2H Weapon - Spellblasting", new = true,
      enchant = 7662, source = BENERIS, roles = { caster = 1 }, src = "TS RB WHF" },
    { name = "Mighty Healing Power", effect = "+100 Healing, +34 Spell Damage", spell = 1248636, enchant = 8212,
      recipe = "Enchant 2H Weapon - Mighty Healing Power", new = true, source = BENERIS, roles = { healer = 1 }, src = "TS M WHF" },
    -- a weapon enchant fits a two-hander too: Crusader is melee's best there [IE-FIX]
    on(CRUSADER, { melee = 1, agility = 1, tank = 2 }),
    { name = "Agility", effect = "+25 Agility", spell = 27837, recipe = "Enchant 2H Weapon - Agility", enchant = 2646,
      source = "Meilosh, Timbermaw Hold: Friendly", roles = { hunter = 1, tank = 1, agility = 2, melee = 2 }, src = "CC-TH M IE-FIX" },
    { name = "Superior Impact", effect = "+9 Weapon Damage", spell = 20030, recipe = "Enchant 2H Weapon - Superior Impact",
      enchant = 1896, source = "Drop: Blackhand Elite, Upper Blackrock Spire", roles = { melee = 3 }, src = "M" },
  },
  shield = {
    { name = "Greater Stamina", effect = "+9 Stamina", spell = 20017, recipe = "Enchant Shield - Greater Stamina", enchant = 1886,
      source = "Daniel Bartlett, Undercity (a few at a time)", roles = { tank = 1, healer = 1, caster = 1, melee = 1 }, src = "GGS W WHF" },
    { name = "Lesser Block", effect = "+2% Block", spell = 13689, recipe = "Enchant Shield - Lesser Block", enchant = 863,
      source = "Drop: Bloodscalp Hunter, Stranglethorn (or auction house)", roles = { tank = 2 }, src = "GGS W AUD" },
    on(SHIELD_SPIKE, { tank = 3, melee = 2 }),
    { name = "Superior Spirit", effect = "+9 Spirit", spell = 20016, recipe = "Enchant Shield - Superior Spirit", enchant = 1890,
      source = "Drop: Scarlet Warder, Eastern Plaguelands", roles = { healer = 2, caster = 2 }, src = "W M AUD" },
  },
  offhand = {
    { name = "Wisdom", effect = "+6 Intellect, +5 Spirit", spell = 1219579, recipe = "Enchant Off-Hand - Wisdom", new = true,
      enchant = 7661, source = BENERIS, roles = { caster = 1, healer = 1 }, src = "TS WHF" },
  },
  neck = {
    { name = "Spell Power", effect = "+6 Spell Power", spell = 1249057, recipe = "Enchant Necklace - Spell Power", new = true,
      enchant = 8218, source = "Beneris, Crossroads camp: Friendly, 120 Merchant's Favor", roles = { caster = 1 }, src = "TS WHF" },
    { name = "Healing Power", effect = "+11 Healing, +4 Spell Damage", spell = 1249058, recipe = "Enchant Necklace - Healing Power",
      enchant = 8219, new = true, source = "Beneris, Crossroads camp: Friendly, 120 Merchant's Favor", roles = { healer = 1 }, src = "TS WHF" },
    { name = "Strength", effect = "+5 Strength", spell = 1249019, recipe = "Enchant Necklace - Strength", new = true, enchant = 856,
      source = "Beneris, Crossroads camp: Friendly, 120 Merchant's Favor", roles = { melee = 1, agility = 2, tank = 3 }, src = "TS WHF AUD" },
    { name = "Agility", effect = "+5 Agility", spell = 1249059, recipe = "Enchant Necklace - Agility", new = true, enchant = 904,
      source = "Beneris, Crossroads camp: Friendly, 120 Merchant's Favor", roles = { agility = 1, hunter = 1, melee = 2, tank = 2 },
      src = "TS WHF" },
    { name = "Deflection", effect = "+5 Defense", spell = 1249060, recipe = "Enchant Necklace - Deflection", new = true, enchant = 925,
      source = "Beneris, Crossroads camp: Friendly, 120 Merchant's Favor", roles = { tank = 1 }, src = "TS WHF BW" },
  },
  -- the head and legs take the same arcanums, each slot its own; the legs a kit too [IE]
  head = {
    on(FOCUS, { caster = 1, healer = 1 }), on(RAPIDITY, { melee = 1, agility = 1, hunter = 1 }), on(PROTECTION, { tank = 1 }),
    on(VOR_INT, { caster = 2, healer = 2 }), on(VOR_SPI, { healer = 3 }), on(VOR_STR, { melee = 2, tank = 4 }),
    on(VOR_AGI, { agility = 2, hunter = 2, tank = 4 }), on(VOR_STA, { tank = 5 }), on(RUMINATION, { caster = 3, healer = 4 }),
    on(CONSTITUTION, { tank = 2, melee = 3, agility = 3, hunter = 3, caster = 4, healer = 5 }), on(TENACITY, { tank = 3 }),
    on(RESILIENCE, ALL(6)), on(ICE_GUARD, ALL(7)), on(SHADOW_GUARD, ALL(7)),
  },
  legs = {
    on(FOCUS, { caster = 1, healer = 1 }), on(RAPIDITY, { melee = 1, agility = 1, hunter = 1 }), on(PROTECTION, { tank = 1 }),
    on(MYSTIC, { caster = 2, healer = 2 }), on(FORCEFUL, { melee = 3, agility = 3, hunter = 3 }), on(RUGGED, { tank = 4 }), on(WILD, { tank = 1 }),
    on(VOR_INT, { caster = 3, healer = 3 }), on(VOR_SPI, { healer = 4 }), on(VOR_STR, { melee = 2, tank = 5 }),
    on(VOR_AGI, { agility = 2, hunter = 2, tank = 5 }), on(VOR_STA, { tank = 5 }), on(RUMINATION, { caster = 4, healer = 5 }),
    on(CONSTITUTION, { tank = 2, melee = 4, agility = 4, hunter = 4, caster = 5, healer = 6 }), on(TENACITY, { tank = 3 }),
    on(RESILIENCE, ALL(7)), on(ICE_GUARD, ALL(8)), on(SHADOW_GUARD, ALL(8)),
  },
  shoulder = {
    on(CHROMATIC, ALL(1)), on(mantle("Fire", 18169, 2483), ALL(2)), on(mantle("Frost", 18170, 2484), ALL(2)),
    on(mantle("Arcane", 18171, 2485), ALL(2)), on(mantle("Nature", 18172, 2486), ALL(2)), on(mantle("Shadow", 18173, 2487), ALL(2)),
  },
  -- kept for when Tinkers open: the belt shows a chevron only then
  waist = {
    on(tinker("Teleport", "Use: teleport forward 20 yards", 238786, 7919, R(15994, 1, "Thorium Widget")), ALL(1)),
    on(tinker("Nitro Boosts", "Use: up to 160% run speed for 8 sec", 238787, 7920, R(16000, 1, "Thorium Tube")), ALL(1)),
    on(tinker("Magnetic Displacement", "Use: knocks you and your enemy target apart", 238788, 7921, R(4387, 2, "Iron Strut")), ALL(2)),
  },
  ranged = { on(SAFT, { hunter = 1 }), on(SNIPER, { hunter = 2 }), on(DEADLY, { hunter = 3 }) },
}

-- Which of the guild's shared recipes go on each kind of slot, for the tip's Other enchants: a formula by how its name
-- starts (a two-hander takes any weapon's too), an item enchant by the words in its name and the profession that makes it.
local KITS = { prof = "Leatherworking", has = "Armor Kit" }
D.KIND_RECIPES = {
  weapon = { "Enchant Weapon - " }, ["2h"] = { "Enchant 2H Weapon - ", "Enchant Weapon - " },
  chest = { "Enchant Chest - ", item = KITS }, bracer = { "Enchant Bracer - " }, gloves = { "Enchant Gloves - ", item = KITS },
  boots = { "Enchant Boots - ", item = KITS }, cloak = { "Enchant Cloak - " },
  shield = { "Enchant Shield - ", item = { prof = "Blacksmithing", has = "Shield Spike" } },
  offhand = { "Enchant Off-Hand - " }, neck = { "Enchant Necklace - " }, legs = { item = KITS },
  ranged = { item = { prof = "Engineering", has = "Scope" } },
}
-- The kits and scopes with no row of their own above: item id = { name, what it gives }, from Forever's recipe data
-- (public/data/recipes.json). A shared recipe may carry only its item's id, which the game hasn't always loaded.
D.ITEM_RECIPES = {
  [2304] = { "Light Armor Kit", "+1 Stamina, +8 Armor" }, [2313] = { "Medium Armor Kit", "+2 Stamina, +16 Armor" },
  [252437] = { "Forceful Medium Armor Kit", "+4 Attack Power, +16 Armor" },
  [252436] = { "Mystic Medium Armor Kit", "+2 Spell Power, +16 Armor" }, [4265] = { "Heavy Armor Kit", "+3 Stamina, +24 Armor" },
  [252453] = { "Forceful Heavy Armor Kit", "+6 Attack Power, +24 Armor" },
  [252452] = { "Mystic Heavy Armor Kit", "+4 Spell Power, +24 Armor" }, [8173] = { "Thick Armor Kit", "+4 Stamina, +32 Armor" },
  [252463] = { "Forceful Thick Armor Kit", "+8 Attack Power, +32 Armor" },
  [252462] = { "Mystic Thick Armor Kit", "+5 Spell Power, +32 Armor" }, [18251] = { "Core Armor Kit", "+3 Defense" },
  [6042] = { "Iron Shield Spike", "Deals 8-12 damage on block" }, [7967] = { "Mithril Shield Spike", "Deals 16-20 damage on block" },
  [4405] = { "Crude Scope", "+1 Damage" }, [4406] = { "Standard Scope", "+2 Damage" }, [4407] = { "Accurate Scope", "+3 Damage" },
  [18283] = { "Biznicks 247x128 Accurascope", "+3% Hit" },
}

-- ------------------------------------------------------------------ stats --
-- Forever's stats [M-ITEM] [WT-STATS]: one Hit and one Crit for melee, ranged and spells; Haste (faster attacks and casts),
-- Expertise (in place of weapon skill) and Spell Piercing (in place of spell penetration) are new. Raid bosses are level
-- 63: 17% Hit for spells, 8% for attacks [M-CG]. Stamina gives 15 health a point above 20 since the 1 December hotfix [WT-HF1].
D.STAT_NAMES = { str = "Strength", agi = "Agility", sta = "Stamina", int = "Intellect", spi = "Spirit", armor = "Armor",
  ap = "Attack Power", rap = "Ranged AP", crit = "Crit", hit = "Hit", haste = "Haste", expertise = "Expertise",
  sp = "Spell Power", heal = "Healing", mp5 = "Mana Regen", pierce = "Spell Piercing", defense = "Defense",
  dodge = "Dodge", parry = "Parry", block = "Block", weapon = "Weapon DPS",
  -- the rest of the game's own sheet (its All stats)
  health = "Health", power = "Mana", speed = "Movement Speed", mainhand = "Main Hand", offhand = "Off Hand",
  ranged = "Ranged", armorpen = "Armor Pen" }
-- The game's own character sheet, in its order (Forever's PaperDollFrameStats): each heading and its stats. hideZero:
-- shown only when it's something (a ranged weapon's damage, block with a shield...), as the game's sheet.
D.ALL_STATS = {
  { head = "General", rows = { "health", "power", "speed" } },
  { head = "Attributes", rows = { "str", "agi", "sta", "int", "spi" } },
  { head = "Weapons", rows = { "mainhand", "offhand", "ranged", "ap", "rap" } },
  { head = "Modifiers", rows = { "hit", "crit", "haste", "expertise", "armorpen", "sp", "heal", "pierce", "mp5" } },
  { head = "Defense", rows = { "defense", "dodge", "parry", "block", "armor" } },
}
D.ALL_HIDE_ZERO = { offhand = true, ranged = true, rap = true, expertise = true, armorpen = true, parry = true, block = true }
-- the resistances on one line, by the game's index (UnitResistance)
D.RESISTANCES = { { 6, "Arcane" }, { 2, "Fire" }, { 4, "Frost" }, { 3, "Nature" }, { 5, "Shadow" } }
-- Each stat's little picture on the stats panel: a game icon that shows it (the buff or ability it's known by: Arcane
-- Intellect, Fortitude, Prayer of Spirit...).
D.STAT_ICONS = { str = "Spell_Nature_Strength", agi = "Ability_Rogue_Sprint", sta = "Spell_Holy_WordFortitude",
  int = "Spell_Holy_MagicalSentry", spi = "Spell_Holy_PrayerOfSpirit", armor = "Spell_Holy_DevotionAura",
  ap = "Ability_MeleeDamage", rap = "Ability_Hunter_SniperShot", crit = "Ability_Backstab", hit = "Ability_Marksmanship",
  haste = "INV_Misc_PocketWatch_01", expertise = "Spell_Holy_SealOfMight", sp = "Spell_Fire_FlameBolt",
  heal = "Spell_Holy_FlashHeal", mp5 = "Spell_Nature_ManaRegenTotem", pierce = "Spell_Arcane_StarFire",
  defense = "Ability_Defend", dodge = "Spell_Nature_Invisibilty", parry = "Ability_Parry", block = "INV_Shield_06",
  weapon = "INV_Sword_04" }

-- One plain line a stat: what it does, for a role (a class and role's own first: "MAGE caster", then the role's, then
-- any). Short enough for one line on the panel.
D.STAT_LINES = {
  hit = { caster = "Spells land: 17% means none miss a raid boss", healer = "Your damage spells land more often",
    hunter = "Shots land: 8% means none miss a raid boss",
    -- the ones one number doesn't cover: two weapons' swings, a hybrid's spells [ST]
    ["WARRIOR melee"] = "8% for strikes, 27% for two weapons' swings",
    ["ROGUE agility"] = "8% for strikes, 27% for two weapons' swings",
    ["SHAMAN melee"] = "8% for strikes, 17% for shocks",
    ["PALADIN melee"] = "8% for swings, 17% for Holy spells", ["PALADIN tank"] = "8% for swings, 17% for Holy spells",
    any = "Fewer misses: 8% means none against a raid boss" },
  sp = { caster = "More damage from every spell", healer = "A little more damage from your spells",
    ["PALADIN melee"] = "Harder Seals, Judgements and Holy spells", ["PALADIN tank"] = "More threat from your Holy spells",
    any = "More damage from your spells" },
  heal = { any = "Bigger heals from every spell" },
  crit = { caster = "More spells crit, for half again the damage", healer = "More heals crit, for half again as much",
    any = "More hits crit, for double damage" },
  haste = { caster = "Faster casts", healer = "Faster casts: more heals a fight", hunter = "Faster shots",
    any = "Faster swings" },
  int = { caster = "Bigger mana pool and more spell crit", healer = "Bigger mana pool and more spell crit",
    hunter = "Mana for your shots; with Careful Aim, attack power",
    ["SHAMAN melee"] = "Mana for your shocks, and spell crit", ["PALADIN melee"] = "Mana, and crit for your spells",
    any = "Mana, if you have any" },
  spi = { caster = "Mana back faster, most of all between casts", healer = "Mana back faster, most of all between casts",
    any = "Health back faster out of a fight" },
  mp5 = { any = "Mana back every 5 seconds, even while casting" },
  pierce = { any = "Spells get through the target's resistances" },
  sta = { tank = "More health: 15 a point. Your first stat", any = "More health: 15 a point" },
  armor = { tank = "Less damage from every physical hit", any = "Less damage from physical hits" },
  str = { melee = "Attack power: 2 a point", tank = "Attack power and shield block",
    agility = "A little attack power", ["DRUID agility"] = "Attack power: 2 a point in cat form",
    any = "Melee attack power; nothing for spells" },
  agi = { agility = "Attack power and crit", hunter = "Ranged attack power and crit", tank = "Armor, dodge and crit",
    melee = "Crit and armor", any = "Armor, and crit for attacks" },
  ap = { any = "More damage from every swing" },
  rap = { any = "More damage from every shot" },
  expertise = { any = "Fewer dodges and parries: 6.5% stops dodges" },
  weapon = { agility = "Your weapon's damage: the biggest lift you get", any = "Your weapon's damage, a hit" },
  defense = { any = "440 means a raid boss can't crit you" },
  dodge = { any = "Step out of a hit" },
  parry = { any = "Turn a hit aside, and swing sooner" },
  block = { any = "Your shield takes part of a hit" },
}

-- ----------------------------------------------------------- stat targets --
-- What a stat is worth reaching, by role [ST] (stat-targets.md and .json, from Forever's own client text and Method's
-- guides): unit ("%", or "" for whole points), target (what to aim for at the guild's stage: Onyxia, Hyjal, the Barrow
-- Deeps) and marks, the breakpoints on its bar, each { value, label, kind }: "cap" (the game's own rules: past it the
-- stat does nothing more there) or "guide" (a guide's gear list at a stage: what to aim for, not a cap). when = "dual":
-- a mark that counts only with two weapons.
--   extra: a talent the sheet's number leaves out because it helps some spells only ({ label, spell (its first rank),
--   perRank }): a lighter fill on the bar, and the schools named apart: base (the trees, by their place in the talent
--   window, the rest of your spells are named for: the one with more points) or baseLabel.
--   second: another bar on the same row, for a hybrid's spells ({ label, read (the role whose read it is), unit,
--   target, marks, extra }).
-- Left off until a check in game settles them [ST]: a level-62 boss (6% for spells and 5.4% for attacks in the
-- client's unused table; Method 11% and 6%), a raid boss's parries at 16.5% Expertise (Method 14%; FF16) and armor's
-- 75% at 17,265 (FF14). Talents the sheet already counts (Precision, Suppression, Surefooted...) need nothing here.
local function cap(value, label, when) return { value = value, label = label, kind = "cap", when = when } end
local function guide(value, label) return { value = value, label = label, kind = "guide" } end
local function also(base, more)
  local t = {}
  for k, v in pairs(base) do t[k] = v end
  for k, v in pairs(more) do t[k] = v end
  return t
end
local SPELL_HIT = { unit = "%", target = 17, marks = { cap(4, "Players"), cap(17, "Raid boss") } }
local MELEE_HIT = { unit = "%", target = 8, marks = { cap(5, "Players"), cap(8, "Raid boss") } }
local TWO_WEAPONS = also(MELEE_HIT, { marks = { cap(5, "Players"), cap(8, "Raid boss"),
  cap(27, "Raid boss, two weapons' swings", "dual") } })
local EXPERTISE = { unit = "%", target = 6.5, marks = { cap(6.5, "Raid boss dodges") } }
local DEFENSE = { unit = "", target = 440, marks = { cap(440, "Raid boss can't crit you") } }
local DIVINE_PRECISION = { label = "Holy", spell = 1310904, perRank = 4 }
D.STAT_TARGETS = {
  caster = { hit = SPELL_HIT, sp = { unit = "", target = 377, marks = { guide(377, "Pre-raid gear") } } },
  healer = { heal = { unit = "", target = 854, marks = { guide(673, "Pre-raid gear"), guide(854, "Raid gear") } } },
  tank = { defense = DEFENSE, hit = MELEE_HIT, expertise = EXPERTISE },
  melee = { hit = MELEE_HIT, expertise = EXPERTISE },
  agility = { hit = MELEE_HIT, expertise = EXPERTISE },
  hunter = { hit = MELEE_HIT },
  -- a class and role's own, over its role's (the stat's whole entry)
  ["MAGE caster"] = { hit = also(SPELL_HIT, { extra = { label = "Arcane", spell = 11222, perRank = 1 }, base = { 2, 3 },
    baseLabel = "Fire and Frost" }) },
  ["PRIEST caster"] = { hit = also(SPELL_HIT, { extra = { label = "Shadow", spell = 15260, perRank = 1 },
    baseLabel = "Other spells" }), sp = { unit = "", target = 376, marks = { guide(376, "Pre-raid gear") } } },
  ["WARLOCK caster"] = { sp = { unit = "", target = 429, marks = { guide(429, "Pre-raid gear") } } },
  ["PALADIN melee"] = { hit = also(MELEE_HIT, { second = also(SPELL_HIT, { label = "Holy spells", read = "caster",
    extra = DIVINE_PRECISION }) }) },
  ["PALADIN tank"] = { hit = also(MELEE_HIT, { second = { label = "Holy spells", read = "caster", unit = "%", target = 17,
    marks = { cap(17, "Raid boss") }, extra = DIVINE_PRECISION } }) },
  ["SHAMAN melee"] = { hit = also(MELEE_HIT, { second = { label = "Shocks", read = "caster", unit = "%", target = 17,
    marks = { cap(17, "Raid boss") } } }) },
  ["WARRIOR melee"] = { hit = TWO_WEAPONS },
  ["ROGUE agility"] = { hit = TWO_WEAPONS },
}
-- Rating for 1% at level 60, Forever's combat-ratings table [ST]: what "to go" costs on gear. Defense is a point a point.
D.RATING = { hit = 10, crit = 14, haste = 10, expertise = 10 }
-- Each stat's colour on its bar: its fill and its caps (a guide's marks quieter, in the page's ink).
D.STAT_COLORS = { hit = { 0.98, 0.8, 0.3 }, sp = { 1, 0.5, 0.2 }, heal = { 0.35, 0.9, 0.45 }, defense = { 0.45, 0.7, 1 },
  expertise = { 0.9, 0.62, 0.35 } }

-- The stats each role sees at all; the rest of the five base stats show faded as "little use".
D.STAT_POOLS = {
  caster = { "hit", "sp", "crit", "haste", "pierce", "int", "spi", "mp5", "sta", "armor" },
  healer = { "heal", "int", "spi", "mp5", "crit", "haste", "sta", "armor" },
  melee = { "hit", "expertise", "str", "agi", "ap", "crit", "haste", "weapon", "sp", "int", "sta", "armor" },
  agility = { "weapon", "hit", "expertise", "agi", "ap", "crit", "haste", "str", "sta", "armor" },
  hunter = { "hit", "agi", "rap", "crit", "haste", "int", "spi", "sta", "armor" },
  tank = { "defense", "sta", "armor", "expertise", "hit", "dodge", "parry", "block", "str", "agi", "crit", "haste", "sp" },
}

-- Classes without mana, for whom the spell and mana stats do little.
D.NO_MANA = { WARRIOR = true, ROGUE = true }
D.MANA_STATS = { int = true, spi = true, mp5 = true, sp = true, heal = true, pierce = true }

-- Each class's best stats for a role, best first, from Forever guides [M-CG] (Timesaver for Marksmanship [TS-MM]).
D.BEST_STATS = {
  MAGE = { caster = { "hit", "sp", "crit", "haste", "int", "spi" } },
  WARLOCK = { caster = { "hit", "sp", "pierce", "crit", "int", "haste" } },
  PRIEST = { healer = { "heal", "spi", "mp5", "int", "crit" }, caster = { "hit", "sp", "crit", "int", "spi" } },
  PALADIN = { healer = { "heal", "int", "crit", "mp5", "spi", "haste" },
    tank = { "defense", "sta", "hit", "expertise", "sp", "block" },
    melee = { "hit", "expertise", "sp", "str", "int", "crit" } },
  HUNTER = { hunter = { "hit", "crit", "haste", "agi", "int", "rap" } },
  ROGUE = { agility = { "weapon", "hit", "expertise", "agi", "crit", "str" } },
  SHAMAN = { healer = { "heal", "crit", "int", "mp5", "spi" }, caster = { "hit", "sp", "haste", "crit", "int", "mp5" },
    melee = { "hit", "str", "int", "crit", "agi" } },
  WARRIOR = { melee = { "hit", "crit", "haste", "str", "agi" },
    tank = { "sta", "expertise", "hit", "defense", "armor", "crit" } },
  DRUID = { healer = { "heal", "int", "spi", "mp5", "crit", "haste" }, caster = { "hit", "haste", "sp", "crit", "int", "mp5" },
    agility = { "hit", "expertise", "str", "agi", "crit", "haste" },
    tank = { "expertise", "hit", "crit", "defense", "dodge", "sta" } },
}

-- An enchant's id (the second number in an item link) to the green line it puts on the item, as Forever words it.
-- Wowhead's Classic and Forever spell pages give each id [WH] [WHF]; Forever's own numbers where it changed them [RB].
-- An id whose Forever wording no page gives is left out: the panel reads it off the item's tooltip instead.
-- The PvP ranks 1 to 14 by faction, as the game's honor system named them (their badges are
-- Interface\PvPRankBadges\PvPRank01 to 14): the PvP page names Forever's season rank with them.
D.PVP_RANKS = {
  Horde = { "Scout", "Grunt", "Sergeant", "Senior Sergeant", "First Sergeant", "Stone Guard", "Blood Guard",
    "Legionnaire", "Centurion", "Champion", "Lieutenant General", "General", "Warlord", "High Warlord" },
  Alliance = { "Private", "Corporal", "Sergeant", "Master Sergeant", "Sergeant Major", "Knight", "Knight-Lieutenant",
    "Knight-Captain", "Knight-Champion", "Lieutenant Commander", "Commander", "Marshal", "Field Marshal", "Grand Marshal" },
}

-- The few too long for a slot's one line round the hero, said shorter there (the full words stay everywhere else).
D.ENCHANT_SHORT = { ["+1% Attack and Casting Speed"] = "+1% Haste", ["+8 Spell Damage and Healing"] = "+8 Spell Power",
  ["+1% melee and ranged attack speed, not casts"] = "+1% Attack Speed", ["+6 Spell Power, +40 Armor"] = "+6 Spell Power",
  ["+10 Attack Power, +40 Armor"] = "+10 Attack Power", ["+5 Stamina, +40 Armor"] = "+5 Stamina",
  ["+4 Defense, +10 Stamina"] = "+4 Defense", ["+20 Fire Resistance"] = "+20 Fire Resist",
  ["+10 Frost Resistance"] = "+10 Frost Resist", ["+10 Shadow Resistance"] = "+10 Shadow Resist",
  ["+5 Arcane Resistance"] = "+5 Arcane Resist", ["+5 Nature Resistance"] = "+5 Nature Resist",
  ["+5 Shadow Resistance"] = "+5 Shadow Resist", ["+5 Frost Resistance"] = "+5 Frost Resist",
  ["+5 Fire Resistance"] = "+5 Fire Resist", ["+2% Crit with your bow, gun or crossbow"] = "+2% Ranged Crit",
  ["+24 Healing, +8 Spell Damage"] = "+24 Healing", ["+11 Healing, +4 Spell Damage"] = "+11 Healing",
  ["+100 Healing, +34 Spell Damage"] = "+100 Healing", ["+55 Healing, +19 Spell Damage"] = "+55 Healing",
  ["Deals 20-30 damage on block"] = "20-30 block dmg" }
D.ENCHANT_TEXT = {
  -- weapon
  [1900] = "Crusader", [2568] = "+22 Intellect", [2567] = "+22 Spirit", [2564] = "+15 Agility", [2563] = "+15 Strength",
  [1897] = "+5 Weapon Damage", [2504] = "+30 Spell Power", [2505] = "+55 Healing, +19 Spell Damage", [803] = "Fiery Weapon",
  [1894] = "Icy Chill", [1898] = "Lifestealing", [1899] = "Unholy Weapon", [8216] = "Insight", [8721] = "Recovery",
  [8217] = "Revelation", [943] = "+3 Weapon Damage", [805] = "+4 Weapon Damage",
  [241] = "+2 Weapon Damage", [912] = "Demonslaying", [249] = "+2 Damage to beasts", [2443] = "+15 Frost Damage",
  -- two-hander
  [2646] = "+25 Agility", [1896] = "+9 Weapon Damage", [1904] = "+9 Intellect", [1903] = "+9 Spirit",
  [7662] = "+65 Spell Power", [8211] = "+55 Spell Power", [8212] = "+100 Healing, +34 Spell Damage", [963] = "+7 Weapon Damage",
  -- chest
  [928] = "+3 All Stats", [1891] = "+4 All Stats", [1892] = "+10 Stamina", [1893] = "+10 Intellect", [8220] = "Absorption",
  -- bracers
  [2566] = "+24 Healing, +8 Spell Damage", [2565] = "+4 Mana every 5 sec", [1885] = "+9 Strength", [1886] = "+9 Stamina",
  [1884] = "+9 Spirit", [1883] = "+7 Intellect", [929] = "+7 Stamina", [927] = "+7 Strength", [923] = "+7 Defense",
  [905] = "+5 Intellect", [856] = "+5 Strength", [852] = "+5 Stamina", [7665] = "+16 Spell Power", [8214] = "+9 Defense",
  [851] = "+5 Spirit", [907] = "+7 Spirit",
  -- gloves
  [931] = "+1% Attack and Casting Speed", [8206] = "+10 Agility", [8207] = "+10 Strength", [904] = "+5 Agility",
  [2616] = "+20 Fire Damage", [2615] = "+20 Frost Damage", [2614] = "+20 Shadow Damage",
  [2617] = "+35 Healing, +12 Spell Damage", [2613] = "+2% Threat", [7647] = "+20 Arcane Damage", [8213] = "+20 Nature Damage",
  [7646] = "+20 Holy Damage",
  -- boots
  [911] = "+4% Run Speed", [1887] = "+7 Agility", [8737] = "+8% Run Speed",
  -- cloak
  [1888] = "+5 All Resistances", [1889] = "+70 Armor", [884] = "+60 Armor", [903] = "+3 All Resistances", [247] = "+3 Agility",
  [849] = "+3 Agility", [2619] = "+15 Fire Resistance", [2620] = "+15 Nature Resistance", [7667] = "+5 Agility",
  -- shield
  [1890] = "+9 Spirit", [863] = "+2% Block",
  -- necklace, off-hand
  [8218] = "+6 Spell Power", [8219] = "+11 Healing, +4 Spell Damage", [7661] = "+6 Intellect, +5 Spirit",
  -- Forever's own record for 913 (Classic's +65 Mana) [IE-DB2]
  [913] = "+8 Intellect",
}
-- every item enchant's id, in its own words (an arcanum, a mantle, a kit, a scope: D.ENCHANTS' item rows)
for _, list in pairs(D.ENCHANTS) do
  for _, e in ipairs(list) do
    if e.item and e.enchant and not D.ENCHANT_TEXT[e.enchant] then D.ENCHANT_TEXT[e.enchant] = e.effect end
  end
end

-- ------------------------------------------------------------ the hero page --
-- Three layers: the race picks the painting (RACE_ART), the spec the light and effects over it (SPEC_LOOK, the class's
-- CLASS_LOOK under level 10 or with two trees level), the RP voice the mood (MOODS). Colours are 0-1 RGB.

-- Each class's talent trees, in the talent window's order (GetTalentTabInfo's index).
D.SPECS = {
  WARRIOR = { "Arms", "Fury", "Protection" }, PALADIN = { "Holy", "Protection", "Retribution" },
  HUNTER = { "Beast Mastery", "Marksmanship", "Survival" }, ROGUE = { "Assassination", "Combat", "Subtlety" },
  PRIEST = { "Discipline", "Holy", "Shadow" }, SHAMAN = { "Elemental", "Enhancement", "Restoration" },
  MAGE = { "Arcane", "Fire", "Frost" }, WARLOCK = { "Affliction", "Demonology", "Destruction" },
  DRUID = { "Balance", "Feral Combat", "Restoration" },
}

-- The race's paintings: the real places of its home, the first the race's own (a race with more than one has a switch on
-- the hero page, kept per character). Each: a key, the file (Media, 512 x 512), the fog colour the model and the haze
-- take from it (the painting's own haze), and the place's name. Skyborne: Zephras Isle, their home, floats in the Plane
-- of Air [SKY]. Any other race: the neutral painting.
D.RACE_ART = {
  Troll = {
    { key = "senjin", file = "CharLandTroll", fog = { 0.90, 0.76, 0.62 }, name = "Sen'jin Village" },
    { key = "stranglethorn", file = "CharLandTrollStranglethorn", fog = { 0.57, 0.55, 0.39 }, name = "Stranglethorn's troll ruins" },
  },
  Orc = { { key = "durotar", file = "CharLandOrc", fog = { 0.85, 0.7, 0.55 }, name = "Razor Hill, Durotar" } },
  Tauren = { { key = "mulgore", file = "CharLandTauren", fog = { 0.76, 0.65, 0.5 }, name = "Mulgore and Thunder Bluff" } },
  Scourge = { { key = "tirisfal", file = "CharLandForsaken", fog = { 0.38, 0.42, 0.35 }, name = "Tirisfal Glades" } },
  Skyborne = { { key = "zephras", file = "CharLandSkyborne", fog = { 0.85, 0.84, 0.75 }, name = "Zephras Isle" } },
  neutral = { { key = "stonetalon", file = "CharLandNeutral", fog = { 0.70, 0.53, 0.47 }, name = "The Stonetalon Mountains at dusk" } },
}
D.RACE_ART.Undead = D.RACE_ART.Scourge

-- The spec's light and effects. tint: the light all round the model, the rim glow, the rune ring and the particles
-- (partTint for the particles alone); grade: a colour wash over the painting { r, g, b, alpha }; parts: the particles
-- (motes, sparks, embers, snow, smoke, wisps); rate: particles a second; rays and glow: the god rays' and rim glow's
-- strength; runes: a slow rune ring at the feet; mist: low mist round the feet (mistTint); burst: a ring of light now and
-- then; smoke: the smoke's colour.
local function look(t) return t end
D.SPEC_LOOK = {
  MAGE = {
    Arcane = look { tint = { 0.72, 0.5, 1 }, grade = { 0.32, 0.14, 0.55, 0.2 }, parts = { "motes", "sparks" }, rate = 3,
      rays = 0.25, glow = 0.45, runes = true },
    Fire = look { tint = { 1, 0.52, 0.16 }, grade = { 0.6, 0.2, 0.04, 0.2 }, parts = { "embers", "embers", "wisps" },
      partTint = { 1, 0.6, 0.2 }, rate = 6, rays = 0.18, glow = 0.5 },
    Frost = look { tint = { 0.62, 0.86, 1 }, grade = { 0.2, 0.4, 0.7, 0.22 }, parts = { "snow" }, rate = 4, rays = 0.15,
      glow = 0.4, mist = true, mistTint = { 0.78, 0.92, 1 } },
  },
  WARLOCK = {
    Affliction = look { tint = { 0.56, 0.9, 0.3 }, grade = { 0.18, 0.32, 0.05, 0.22 }, parts = { "smoke", "wisps" },
      smoke = { 0.08, 0.14, 0.04 }, rate = 2, rays = 0.08, glow = 0.35, mist = true, mistTint = { 0.45, 0.7, 0.25 } },
    Demonology = look { tint = { 0.72, 0.32, 1 }, grade = { 0.32, 0.08, 0.42, 0.22 }, parts = { "embers", "motes" },
      partTint = { 0.62, 1, 0.32 }, rate = 3, rays = 0.12, glow = 0.45, runes = true },
    Destruction = look { tint = { 0.55, 1, 0.25 }, grade = { 0.22, 0.38, 0.04, 0.2 }, parts = { "embers" }, rate = 6,
      rays = 0.12, glow = 0.5, burst = true },
  },
  PRIEST = {
    Discipline = look { tint = { 1, 0.95, 0.8 }, grade = { 0.45, 0.42, 0.3, 0.12 }, parts = { "motes", "sparks" }, rate = 2.5,
      rays = 0.35, glow = 0.45, runes = true },
    Holy = look { tint = { 1, 0.86, 0.46 }, grade = { 0.55, 0.46, 0.2, 0.15 }, parts = { "motes" }, rate = 2.5, rays = 0.6,
      raysTint = { 1, 0.9, 0.62 }, glow = 0.55 },
    Shadow = look { tint = { 0.6, 0.36, 0.95 }, grade = { 0.24, 0.05, 0.4, 0.3 }, parts = { "smoke", "wisps" },
      smoke = { 0.12, 0.04, 0.2 }, rate = 2, rays = 0.06, glow = 0.4, mist = true, mistTint = { 0.36, 0.16, 0.56 } },
  },
  PALADIN = {
    Holy = look { tint = { 1, 0.88, 0.52 }, grade = { 0.55, 0.45, 0.18, 0.14 }, parts = { "motes" }, rate = 2.5, rays = 0.55,
      glow = 0.5 },
    Protection = look { tint = { 0.76, 0.86, 1 }, grade = { 0.3, 0.36, 0.5, 0.14 }, parts = { "sparks", "motes" }, rate = 2,
      rays = 0.3, glow = 0.45, runes = true },
    Retribution = look { tint = { 1, 0.62, 0.26 }, grade = { 0.5, 0.26, 0.06, 0.16 }, parts = { "embers", "sparks" }, rate = 3,
      rays = 0.35, glow = 0.5, burst = true },
  },
  DRUID = {
    Balance = look { tint = { 0.58, 0.62, 1 }, grade = { 0.18, 0.2, 0.5, 0.2 }, parts = { "sparks", "motes" }, rate = 3,
      rays = 0.25, raysTint = { 0.8, 0.85, 1 }, glow = 0.45 },
    ["Feral Combat"] = look { tint = { 0.96, 0.66, 0.3 }, grade = { 0.45, 0.25, 0.05, 0.18 }, parts = { "motes" },
      partTint = { 1, 0.78, 0.4 }, rate = 2, rays = 0.15, glow = 0.4 },
    Restoration = look { tint = { 0.52, 1, 0.5 }, grade = { 0.15, 0.42, 0.15, 0.15 }, parts = { "motes", "wisps" }, rate = 2.5,
      rays = 0.3, glow = 0.45 },
  },
  SHAMAN = {
    Elemental = look { tint = { 0.46, 0.7, 1 }, grade = { 0.1, 0.2, 0.5, 0.22 }, parts = { "sparks" }, rate = 5, rays = 0.15,
      glow = 0.5, burst = true },
    Enhancement = look { tint = { 0.42, 0.86, 1 }, grade = { 0.12, 0.3, 0.45, 0.18 }, parts = { "wisps", "sparks" }, rate = 3,
      rays = 0.18, glow = 0.45 },
    Restoration = look { tint = { 0.36, 0.86, 0.9 }, grade = { 0.08, 0.35, 0.4, 0.18 }, parts = { "motes", "wisps" },
      rate = 2.5, rays = 0.25, glow = 0.45, mist = true, mistTint = { 0.5, 0.85, 0.9 } },
  },
  HUNTER = {
    ["Beast Mastery"] = look { tint = { 0.96, 0.72, 0.36 }, grade = { 0.4, 0.26, 0.08, 0.16 }, parts = { "motes" }, rate = 2,
      rays = 0.2, glow = 0.4 },
    Marksmanship = look { tint = { 0.86, 0.9, 1 }, grade = { 0.25, 0.3, 0.4, 0.14 }, parts = { "sparks" }, rate = 2,
      rays = 0.4, glow = 0.4 },
    Survival = look { tint = { 0.62, 0.86, 0.4 }, grade = { 0.18, 0.32, 0.1, 0.16 }, parts = { "motes", "wisps" }, rate = 2,
      rays = 0.15, glow = 0.4, mist = true, mistTint = { 0.6, 0.75, 0.5 } },
  },
  ROGUE = {
    Assassination = look { tint = { 0.56, 0.96, 0.36 }, grade = { 0.12, 0.28, 0.06, 0.2 }, parts = { "wisps", "motes" },
      rate = 2, rays = 0.08, glow = 0.35 },
    Combat = look { tint = { 1, 0.76, 0.36 }, grade = { 0.4, 0.28, 0.08, 0.15 }, parts = { "sparks" }, rate = 3, rays = 0.2,
      glow = 0.45, burst = true },
    Subtlety = look { tint = { 0.52, 0.46, 0.76 }, grade = { 0.1, 0.08, 0.2, 0.32 }, parts = { "smoke" },
      smoke = { 0.05, 0.04, 0.1 }, rate = 1.5, rays = 0.04, glow = 0.3, mist = true, mistTint = { 0.3, 0.28, 0.45 } },
  },
  WARRIOR = {
    Arms = look { tint = { 0.96, 0.56, 0.3 }, grade = { 0.4, 0.22, 0.08, 0.16 }, parts = { "embers", "motes" }, rate = 2.5,
      rays = 0.2, glow = 0.45 },
    Fury = look { tint = { 1, 0.3, 0.2 }, grade = { 0.5, 0.08, 0.04, 0.2 }, parts = { "embers" }, rate = 6, rays = 0.15,
      glow = 0.5, burst = true },
    Protection = look { tint = { 0.72, 0.8, 0.96 }, grade = { 0.25, 0.3, 0.42, 0.14 }, parts = { "sparks" }, rate = 2,
      rays = 0.3, glow = 0.45, runes = true },
  },
}

-- The class's look, for no spec (under level 10, or two trees level): its colour, gently.
D.CLASS_LOOK = {
  MAGE = look { tint = { 0.46, 0.72, 1 }, grade = { 0.15, 0.25, 0.5, 0.16 }, parts = { "motes" }, rate = 2, rays = 0.2, glow = 0.4 },
  WARLOCK = look { tint = { 0.48, 1, 0.36 }, grade = { 0.15, 0.3, 0.08, 0.18 }, parts = { "motes" }, rate = 2, rays = 0.12, glow = 0.4 },
  PRIEST = look { tint = { 1, 0.94, 0.74 }, grade = { 0.4, 0.38, 0.28, 0.12 }, parts = { "motes" }, rate = 2, rays = 0.35, glow = 0.4 },
  PALADIN = look { tint = { 1, 0.84, 0.42 }, grade = { 0.45, 0.36, 0.14, 0.14 }, parts = { "motes" }, rate = 2, rays = 0.4, glow = 0.45 },
  DRUID = look { tint = { 0.52, 0.96, 0.46 }, grade = { 0.15, 0.36, 0.12, 0.15 }, parts = { "motes" }, rate = 2, rays = 0.2, glow = 0.4 },
  SHAMAN = look { tint = { 0.36, 0.66, 1 }, grade = { 0.1, 0.22, 0.45, 0.16 }, parts = { "sparks" }, rate = 2, rays = 0.2, glow = 0.4 },
  HUNTER = look { tint = { 0.72, 0.9, 0.42 }, grade = { 0.22, 0.3, 0.1, 0.14 }, parts = { "motes" }, rate = 2, rays = 0.2, glow = 0.4 },
  ROGUE = look { tint = { 0.96, 0.88, 0.45 }, grade = { 0.15, 0.13, 0.1, 0.2 }, parts = { "motes" }, rate = 1.5, rays = 0.1, glow = 0.35 },
  WARRIOR = look { tint = { 1, 0.5, 0.32 }, grade = { 0.4, 0.15, 0.08, 0.15 }, parts = { "motes" }, rate = 2, rays = 0.2, glow = 0.45 },
  default = look { tint = { 1, 0.86, 0.6 }, grade = { 0.3, 0.25, 0.15, 0.12 }, parts = { "motes" }, rate = 2, rays = 0.2, glow = 0.4 },
}

-- The RP voice's mood (the voice picked in the RP voice wizard). key and keyPower: the key light's colour and strength;
-- ambient: how much of the spec's colour lights the model; rim: the glow and rays' colour (else the spec's); speed and
-- rate: how fast effects move and how many come; bright: the effects' strength; rays, grade and vignette: multiply the
-- spec's; parts: particles added to the spec's; runes, mist, bursts: added effects.
D.MOODS = {
  neutral = { key = { 1, 0.88, 0.7 }, keyPower = 1.1, ambient = 0.55 },
  honorable = { key = { 1, 0.9, 0.72 }, keyPower = 1.15, ambient = 0.55, rim = { 1, 0.8, 0.4 }, rays = 2, speed = 0.7,
    rate = 0.9 },
  boisterous = { key = { 1, 0.86, 0.62 }, keyPower = 1.25, ambient = 0.6, speed = 1.5, rate = 1.5, bright = 1.25,
    bursts = true },
  mystic = { key = { 0.86, 0.86, 1 }, keyPower = 1, ambient = 0.6, runes = true, parts = { "sparks" }, speed = 0.8 },
  cunning = { key = { 0.74, 0.84, 1 }, keyPower = 0.85, ambient = 0.4, rays = 0.4, vignette = 1.3, mist = true },
  grim = { key = { 0.78, 0.78, 0.78 }, keyPower = 0.7, ambient = 0.35, parts = { "smoke" }, bright = 0.75, rays = 0.5,
    grade = 1.4, vignette = 1.4 },
  jovial = { key = { 1, 0.84, 0.58 }, keyPower = 1.2, ambient = 0.65, rim = { 1, 0.76, 0.46 }, parts = { "motes" },
    rate = 1.3, speed = 1.2, bright = 1.15 },
  -- faith and praise: a calm dawn light falling from above, slow motes rising like offerings
  spiritual = { key = { 1, 0.93, 0.8 }, keyPower = 1.15, ambient = 0.6, rim = { 1, 0.9, 0.62 }, rays = 1.8,
    parts = { "motes" }, speed = 0.6, rate = 0.8 },
}

-- The line under the name for each RP voice.
D.EPITHETS = { honorable = "the Honorable", boisterous = "the Boisterous", mystic = "the Mystic", cunning = "the Cunning",
  grim = "the Grim", jovial = "the Jovial", spiritual = "the Spiritual" }
