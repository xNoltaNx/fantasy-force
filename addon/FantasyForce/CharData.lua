-- FantasyForce: the character panel's data (CharPanel.lua reads it). Plain tables only. Where each line comes from is
-- in docs/research/char-panel-data.md, by the source keys in brackets ([WH] and the rest).
local _, ns = ...
if type(ns) ~= "table" then return end
local D = {}
ns.charData = D

-- The slots, in the game's order (its character window, left column, right column, then the weapons). id: the game's
-- inventory slot. enchant: what Enchanting puts there ("weapon" and "offhand" are worked out from the item: a
-- two-hander takes 2H enchants, a shield shield ones, a held-in-off-hand item the off-hand ones). Head, shoulders and
-- legs are left out: no Forever source for an enchant there that's open today [M]. look: worn for its look (the shirt
-- and tabard): round the hero, as the game's window has them, but not in the list.
D.SLOTS = {
  { key = "head", id = 1, label = "Head" },
  { key = "neck", id = 2, label = "Neck", enchant = "neck" },
  { key = "shoulder", id = 3, label = "Shoulders" },
  { key = "back", id = 15, label = "Back", enchant = "cloak" },
  { key = "chest", id = 5, label = "Chest", enchant = "chest" },
  { key = "shirt", id = 4, label = "Shirt", look = true },
  { key = "tabard", id = 19, label = "Tabard", look = true },
  { key = "wrist", id = 9, label = "Wrist", enchant = "bracer" },
  { key = "hands", id = 10, label = "Hands", enchant = "gloves" },
  { key = "waist", id = 6, label = "Waist" },
  { key = "legs", id = 7, label = "Legs" },
  { key = "feet", id = 8, label = "Feet", enchant = "boots" },
  { key = "finger1", id = 11, label = "Ring" },
  { key = "finger2", id = 12, label = "Ring" },
  { key = "trinket1", id = 13, label = "Trinket" },
  { key = "trinket2", id = 14, label = "Trinket" },
  { key = "mainhand", id = 16, label = "Main hand", enchant = "weapon" },
  { key = "offhand", id = 17, label = "Off hand", enchant = "offhand" },
  { key = "ranged", id = 18, label = "Ranged" },
}

-- The words for each kind of slot, as the enchants' names say them ("best for your Bracers").
D.KIND_NAMES = { neck = "Necklace", cloak = "Cloak", chest = "Chest", bracer = "Bracers", gloves = "Gloves",
  boots = "Boots", weapon = "Weapon", ["2h"] = "Two-hander", shield = "Shield", offhand = "Off-hand" }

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
--   craft request [WH] [WHF]), source (where its formula comes from), roles = { role = rank, 1 the best },
--   classes (only for these), note (who it's for, in a few words), new (added in Forever), src (keys in the doc).
local BENERIS = "Beneris, Crossroads camp: Honored, 240 Merchant's Favor"
D.ENCHANTS = {
  cloak = {
    { name = "Greater Resistance", effect = "+5 All Resistances", spell = 20014, recipe = "Enchant Cloak - Greater Resistance",
      source = "Drop in Sunken Temple", roles = { caster = 1, healer = 1, melee = 3, agility = 3, hunter = 3, tank = 3 }, src = "W CW" },
    { name = "Superior Defense", effect = "+70 Armor", spell = 20015, recipe = "Enchant Cloak - Superior Defense",
      source = "Lorelae Wintersong, Moonglade", roles = { tank = 1 }, src = "M W" },
    { name = "Agility", effect = "+5 Agility", spell = 1219587, recipe = "Enchant Cloak - Agility", new = true,
      source = BENERIS, roles = { agility = 1, hunter = 1, melee = 1, tank = 2 }, src = "TS WHF" },
    { name = "Minor Agility", effect = "+3 Agility", spell = 13419, recipe = "Enchant Cloak - Minor Agility",
      source = "Kulwia, Stonetalon Mountains", roles = { agility = 2, hunter = 2, melee = 2 }, note = "A cheap start", src = "W RB" },
    { name = "Greater Defense", effect = "+60 Armor", spell = 13746, recipe = "Enchant Cloak - Greater Defense",
      source = "Enchanting trainer", roles = { tank = 3 }, src = "M RB" },
  },
  chest = {
    { name = "Greater Stats", effect = "+4 All Stats", spell = 20025, recipe = "Enchant Chest - Greater Stats",
      source = "Rare world drop: buy it at the auction house", roles = { caster = 1, healer = 1, melee = 1, agility = 1, hunter = 1, tank = 2 },
      src = "W M" },
    { name = "Major Intellect", effect = "+10 Intellect", spell = 20028, recipe = "Enchant Chest - Major Intellect",
      source = "Drop: Scarlet Enchanter, Eastern Plaguelands", roles = { caster = 2, healer = 2 }, src = "W WHF" },
    { name = "Major Stamina", effect = "+10 Stamina", spell = 20026, recipe = "Enchant Chest - Major Stamina",
      source = "Qia, Winterspring", roles = { tank = 1, melee = 2, agility = 2, hunter = 2, caster = 3, healer = 3 },
      note = "Tanks, and everyone in PvP", src = "M W WHF" },
  },
  bracer = {
    { name = "Greater Spellpower", effect = "+16 Spell Power", spell = 1220624, recipe = "Enchant Bracer - Greater Spellpower",
      new = true, source = BENERIS, roles = { caster = 1 }, src = "TS WHF" },
    { name = "Healing Power", effect = "+24 Healing, +8 Spell Damage", spell = 23802, recipe = "Enchant Bracer - Healing Power",
      source = "Argent Dawn quartermasters: Revered", roles = { healer = 1 }, src = "W CC-AD RB" },
    { name = "Mana Regeneration", effect = "+4 Mana every 5 sec", spell = 23801, recipe = "Enchant Bracer - Mana Regeneration",
      source = "Argent Dawn quartermasters: Honored", roles = { healer = 2 }, src = "W CC-AD" },
    { name = "Superior Intellect", effect = "+9 Intellect", spell = 1248661, recipe = "Enchant Bracer - Superior Intellect",
      new = true, source = BENERIS, roles = { caster = 2, healer = 3, hunter = 1 }, note = "Hunters with Careful Aim", src = "TS WHF M-BM" },
    { name = "Superior Strength", effect = "+9 Strength", spell = 20010, recipe = "Enchant Bracer - Superior Strength",
      source = "Drop: Deadwind Warlock, Deadwind Pass", roles = { melee = 1, agility = 1, tank = 3 }, src = "W CW-SS" },
    { name = "Superior Stamina", effect = "+9 Stamina", spell = 20011, recipe = "Enchant Bracer - Superior Stamina",
      source = "World drop: buy it at the auction house", roles = { tank = 1, hunter = 2, agility = 2, melee = 3, caster = 4 }, src = "CW W" },
    { name = "Superior Deflection", effect = "+9 Defense", spell = 1248665, recipe = "Enchant Bracer - Superior Deflection",
      new = true, source = BENERIS, roles = { tank = 2 }, src = "TS WHF" },
    { name = "Greater Intellect", effect = "+7 Intellect", spell = 20008, recipe = "Enchant Bracer - Greater Intellect",
      source = "Drop: Vilebranch Shadowcaster, The Hinterlands", roles = { caster = 3, healer = 4 }, src = "W M" },
  },
  gloves = {
    { name = "Holy Power", effect = "+20 Holy Damage", spell = 1213622, recipe = "Enchant Gloves - Holy Power", new = true,
      source = BENERIS, classes = { PALADIN = true, PRIEST = true }, roles = { melee = 1, caster = 3 },
      note = "Holy damage: Retribution, holy-damage priests", src = "TS WHF M-RET" },
    { name = "Minor Haste", effect = "+1% Attack and Casting Speed", spell = 13948, recipe = "Enchant Gloves - Minor Haste",
      source = "Enchanting trainer", roles = { caster = 1, healer = 1, melee = 3, agility = 2, hunter = 2 },
      note = "Faster casts and swings", src = "RB M WHF" },
    { name = "Arcane Power", effect = "+20 Arcane Damage", spell = 1213626, recipe = "Enchant Gloves - Arcane Power", new = true,
      source = BENERIS, classes = { MAGE = true, DRUID = true }, roles = { caster = 2 }, note = "Arcane spells", src = "TS WHF" },
    { name = "Natural Power", effect = "+20 Nature Damage", spell = 1248645, recipe = "Enchant Gloves - Natural Power", new = true,
      source = BENERIS, classes = { SHAMAN = true, DRUID = true }, roles = { caster = 2 }, note = "Nature spells", src = "TS WHF" },
    { name = "Superior Strength", effect = "+15 Strength", spell = 1248640, recipe = "Enchant Gloves - Superior Strength", new = true,
      source = BENERIS, roles = { melee = 1, tank = 2 }, src = "TS WHF" },
    { name = "Greater Agility", effect = "+10 Agility", spell = 20012, recipe = "Enchant Gloves - Greater Agility",
      source = "Drop: Legashi Rogue, Azshara", roles = { agility = 1, hunter = 1, tank = 1, melee = 2 }, src = "W M WHF" },
  },
  boots = {
    { name = "Speed", effect = "+8% Run Speed", spell = 1328948, recipe = "Enchant Boots - Speed", new = true,
      source = "Beneris, Crossroads camp: Honored, 180 Merchant's Favor", roles = { caster = 1, healer = 1, melee = 1, agility = 1, hunter = 1, tank = 1 },
      note = "PvP and getting about", src = "BEN TS WHF" },
    { name = "Greater Agility", effect = "+7 Agility", spell = 20023, recipe = "Enchant Boots - Greater Agility",
      source = "Drop: Strashaz Hydra, Dustwallow Marsh", roles = { melee = 2, agility = 2, hunter = 2, tank = 3 }, src = "W" },
    { name = "Greater Stamina", effect = "+7 Stamina", spell = 20020, recipe = "Enchant Boots - Greater Stamina",
      source = "Drop: Krellack, Silithus", roles = { caster = 2, healer = 3, tank = 2 }, src = "W" },
    { name = "Spirit", effect = "+5 Spirit", spell = 20024, recipe = "Enchant Boots - Spirit",
      source = "Drop: Hematos, Burning Steppes", roles = { healer = 2 }, src = "W" },
  },
  weapon = {
    { name = "Crusader", effect = "Heals you and adds 100 Strength now and then", spell = 20034, recipe = "Enchant Weapon - Crusader",
      source = "Drop: Scarlet Spellbinder, Western Plaguelands", roles = { melee = 1, agility = 1, tank = 2 }, src = "W M" },
    { name = "Agility", effect = "+15 Agility", spell = 23800, recipe = "Enchant Weapon - Agility",
      source = "Meilosh, Timbermaw Hold: Honored", roles = { agility = 2, hunter = 1, tank = 1, melee = 3 }, src = "CC-TH M" },
    { name = "Strength", effect = "+15 Strength", spell = 23799, recipe = "Enchant Weapon - Strength",
      source = "Lokhtos, Blackrock Depths: Thorium Brotherhood Friendly", roles = { melee = 2 }, src = "CC-TB M" },
    { name = "Recovery", effect = "Heals 5% of your health when you dodge or parry", spell = 1248760, recipe = "Enchant Weapon - Recovery",
      new = true, source = "Beneris, Crossroads camp: 45 Merchant's Favor", roles = { tank = 3 }, src = "TS WHF" },
    { name = "Mighty Intellect", effect = "+22 Intellect", spell = 23804, recipe = "Enchant Weapon - Mighty Intellect",
      source = "Lokhtos, Blackrock Depths: Thorium Brotherhood Revered", roles = { caster = 1, healer = 2 }, src = "CC-TB M" },
    { name = "Mighty Spirit", effect = "+22 Spirit", spell = 23803, recipe = "Enchant Weapon - Mighty Spirit",
      source = "Lokhtos, Blackrock Depths: Thorium Brotherhood Honored", roles = { healer = 1 }, src = "CC-TB M" },
    { name = "Revelation", effect = "Now and then, your next spell is sure to crit", spell = 1248805, recipe = "Enchant Weapon - Revelation",
      new = true, source = "Beneris, Crossroads camp: 45 Merchant's Favor", roles = { caster = 2 }, src = "TS CW-Rev WHF" },
    { name = "Insight", effect = "Now and then, doubles your Spirit for 10 sec", spell = 1248757, recipe = "Enchant Weapon - Insight",
      new = true, source = "Beneris, Crossroads camp: 45 Merchant's Favor", roles = { healer = 3 }, src = "TS WHF" },
  },
  ["2h"] = {
    { name = "Spellblasting", effect = "+65 Spell Power", spell = 1219580, recipe = "Enchant 2H Weapon - Spellblasting", new = true,
      source = BENERIS, roles = { caster = 1 }, src = "TS RB WHF" },
    { name = "Mighty Healing Power", effect = "+100 Healing, +34 Spell Damage", spell = 1248636,
      recipe = "Enchant 2H Weapon - Mighty Healing Power", new = true, source = BENERIS, roles = { healer = 1 }, src = "TS M WHF" },
    { name = "Agility", effect = "+25 Agility", spell = 27837, recipe = "Enchant 2H Weapon - Agility",
      source = "Meilosh, Timbermaw Hold: Friendly", roles = { agility = 1, hunter = 1, tank = 1, melee = 2 }, src = "CC-TH M" },
    { name = "Superior Impact", effect = "+9 Weapon Damage", spell = 20030, recipe = "Enchant 2H Weapon - Superior Impact",
      source = "Drop: Blackhand Elite, Upper Blackrock Spire", roles = { melee = 3 }, src = "M" },
  },
  shield = {
    { name = "Greater Stamina", effect = "+9 Stamina", spell = 20017, recipe = "Enchant Shield - Greater Stamina",
      source = "Daniel Bartlett, Undercity (a few at a time)", roles = { tank = 1, healer = 1, caster = 1, melee = 1 }, src = "GGS W WHF" },
    { name = "Superior Spirit", effect = "+9 Spirit", spell = 20016, recipe = "Enchant Shield - Superior Spirit",
      source = "Drop: Scarlet Warder, Eastern Plaguelands", roles = { healer = 2 }, src = "W M" },
  },
  offhand = {
    { name = "Wisdom", effect = "+6 Intellect, +5 Spirit", spell = 1219579, recipe = "Enchant Off-Hand - Wisdom", new = true,
      source = BENERIS, roles = { caster = 1, healer = 1 }, src = "TS WHF" },
  },
  neck = {
    { name = "Spell Power", effect = "+6 Spell Power", spell = 1249057, recipe = "Enchant Necklace - Spell Power", new = true,
      source = "Beneris, Crossroads camp: Friendly, 120 Merchant's Favor", roles = { caster = 1 }, src = "TS WHF" },
    { name = "Healing Power", effect = "+11 Healing, +4 Spell Damage", spell = 1249058, recipe = "Enchant Necklace - Healing Power",
      new = true, source = "Beneris, Crossroads camp: Friendly, 120 Merchant's Favor", roles = { healer = 1 }, src = "TS WHF" },
    { name = "Strength", effect = "+5 Strength", spell = 1249019, recipe = "Enchant Necklace - Strength", new = true,
      source = "Beneris, Crossroads camp: Friendly, 120 Merchant's Favor", roles = { melee = 1, tank = 3 }, src = "TS WHF" },
    { name = "Agility", effect = "+5 Agility", spell = 1249059, recipe = "Enchant Necklace - Agility", new = true,
      source = "Beneris, Crossroads camp: Friendly, 120 Merchant's Favor", roles = { agility = 1, hunter = 1, melee = 2, tank = 2 },
      src = "TS WHF" },
    { name = "Deflection", effect = "+5 Defense", spell = 1249060, recipe = "Enchant Necklace - Deflection", new = true,
      source = "Beneris, Crossroads camp: Friendly, 120 Merchant's Favor", roles = { tank = 1 }, src = "TS WHF BW" },
  },
}

-- ------------------------------------------------------------------ stats --
-- Forever's stats [M-ITEM] [WT-STATS]: one Hit and one Crit for melee, ranged and spells; Haste (faster attacks and casts),
-- Expertise (in place of weapon skill) and Spell Piercing (in place of spell penetration) are new. Raid bosses are level
-- 63: 17% Hit for spells, 8% for attacks [M-CG]. Stamina gives 15 health a point above 20 since the 1 December hotfix [WT-HF1].
D.STAT_NAMES = { str = "Strength", agi = "Agility", sta = "Stamina", int = "Intellect", spi = "Spirit", armor = "Armor",
  ap = "Attack Power", rap = "Ranged Attack Power", crit = "Crit", hit = "Hit", haste = "Haste", expertise = "Expertise",
  sp = "Spell Power", heal = "Healing", mp5 = "Mana regen", pierce = "Spell Piercing", defense = "Defense",
  dodge = "Dodge", parry = "Parry", block = "Block", weapon = "Weapon damage",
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
D.ENCHANT_SHORT = { ["+1% Attack and Casting Speed"] = "+1% Haste" }
D.ENCHANT_TEXT = {
  -- weapon
  [1900] = "Crusader", [2568] = "+22 Intellect", [2567] = "+22 Spirit", [2564] = "+15 Agility", [2563] = "+15 Strength",
  [1897] = "+5 Weapon Damage", [2504] = "+30 Spell Power", [2505] = "+55 Healing, +19 Spell Damage", [803] = "Fiery Weapon",
  [1894] = "Icy Chill", [1898] = "Lifestealing", [1899] = "Unholy Weapon", [8216] = "Insight", [8721] = "Recovery",
  [8217] = "Revelation", [943] = "+3 Weapon Damage", [805] = "+4 Weapon Damage",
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
  [1890] = "+9 Spirit",
  -- necklace, off-hand
  [8218] = "+6 Spell Power", [8219] = "+11 Healing, +4 Spell Damage", [7661] = "+6 Intellect, +5 Spirit",
}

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
