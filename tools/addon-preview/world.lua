-- The pretend guild the preview plays in: Fantasy Force, a Horde guild on WoW Forever. Names, characters and
-- recipes follow the website's example guild (src/store/seed.ts); items and icons are the real ones.
-- Returns world(now): what the pretend game knows (items, spells, the roster) and what the player's
-- account has recorded, plus the guildmates' accounts their addons share.

local GUILD = "Fantasy Force"

-- [id] = { name, quality, icon }
local ITEMS = {
  [118] = { "Minor Healing Potion", 1, "inv_potion_49" },
  [1251] = { "Linen Bandage", 1, "inv_misc_bandage_15" },
  [2304] = { "Light Armor Kit", 1, "inv_misc_armorkit_17" },
  [2459] = { "Swiftness Potion", 1, "inv_potion_95" },
  [2840] = { "Copper Bar", 1, "inv_ingot_02" },
  [2851] = { "Copper Chain Belt", 1, "inv_belt_02" },
  [2862] = { "Rough Sharpening Stone", 1, "inv_stone_sharpeningstone_01" },
  [2871] = { "Heavy Sharpening Stone", 1, "inv_stone_sharpeningstone_03" },
  [3575] = { "Iron Bar", 1, "inv_ingot_iron" },
  [3825] = { "Elixir of Fortitude", 1, "inv_potion_43" },
  [3860] = { "Mithril Bar", 1, "inv_ingot_06" },
  [4238] = { "Linen Bag", 1, "inv_misc_bag_01" },
  [4358] = { "Rough Dynamite", 1, "inv_misc_bomb_06" },
  [6948] = { "Hearthstone", 1, "inv_misc_rune_01" },
  [7068] = { "Elemental Fire", 1, "spell_fire_fire" },
  [7078] = { "Essence of Fire", 2, "spell_fire_volcano" },
  [7969] = { "Mithril Spurs", 2, "ability_rogue_sprint" },
  [8545] = { "Heavy Mageweave Bandage", 1, "inv_misc_bandage_20" },
  [10562] = { "Hi-Explosive Bomb", 1, "inv_misc_bomb_07" },
  [10646] = { "Goblin Sapper Charge", 1, "spell_fire_selfdestruct" },
  [11604] = { "Dark Iron Plate", 3, "inv_chest_plate08" },
  [12217] = { "Dragonbreath Chili", 1, "inv_drink_17" },
  [12359] = { "Thorium Bar", 1, "inv_ingot_07" },
  [12360] = { "Arcanite Bar", 2, "inv_misc_stonetablet_05" },
  [12404] = { "Dense Sharpening Stone", 1, "inv_stone_sharpeningstone_05" },
  [12640] = { "Lionheart Helm", 4, "inv_helmet_36" },
  [12643] = { "Dense Weightstone", 1, "inv_stone_weightstone_05" },
  [12784] = { "Arcanite Reaper", 3, "inv_axe_09" },
  [12811] = { "Righteous Orb", 2, "inv_misc_gem_pearl_03" },
  [13444] = { "Major Mana Potion", 1, "inv_potion_76" },
  [13446] = { "Major Healing Potion", 1, "inv_potion_54" },
  [13452] = { "Elixir of the Mongoose", 1, "inv_potion_32" },
  [13457] = { "Greater Fire Protection Potion", 1, "inv_potion_24" },
  [13468] = { "Black Lotus", 2, "inv_misc_herb_blacklotus" },
  [13510] = { "Flask of the Titans", 1, "inv_potion_62" },
  [13928] = { "Grilled Squid", 1, "inv_misc_fish_13" },
  [13931] = { "Nightfin Soup", 1, "inv_drink_17" },
  [14046] = { "Runecloth Bag", 1, "inv_misc_bag_19" },
  [14047] = { "Runecloth", 1, "inv_fabric_purplefire_01" },
  [14048] = { "Bolt of Runecloth", 1, "inv_fabric_purplefire_02" },
  [14152] = { "Robe of the Archmage", 4, "inv_chest_cloth_38" },
  [14154] = { "Truefaith Vestments", 4, "inv_chest_cloth_31" },
  [14155] = { "Mooncloth Bag", 2, "inv_misc_bag_14" },
  [14342] = { "Mooncloth", 1, "inv_fabric_moonrag_01" },
  [14344] = { "Large Brilliant Shard", 3, "inv_enchant_shardbrilliantlarge" },
  [16203] = { "Greater Eternal Essence", 2, "inv_enchant_essenceeternallarge" },
  [16204] = { "Illusion Dust", 1, "inv_enchant_dustillusion" },
  [14530] = { "Heavy Runecloth Bandage", 1, "inv_misc_bandage_12" },
  [15062] = { "Devilsaur Leggings", 3, "inv_pants_wolf" },
  [15063] = { "Devilsaur Gauntlets", 3, "inv_gauntlets_26" },
  [15417] = { "Devilsaur Leather", 1, "inv_misc_pelt_03" },
  [15564] = { "Rugged Armor Kit", 1, "inv_misc_armorkit_09" },
  [15993] = { "Thorium Grenade", 1, "inv_misc_bomb_08" },
  [16022] = { "Arcanite Dragonling", 3, "inv_misc_head_dragon_01" },
  [17010] = { "Fiery Core", 3, "spell_fire_flamebolt" },
  [17011] = { "Lava Core", 3, "spell_nature_earthquake" },
  [18251] = { "Core Armor Kit", 3, "inv_misc_armorkit_05" },
  [20452] = { "Smoked Desert Dumplings", 1, "inv_misc_food_64" },
  -- reagents
  [2589] = { "Linen Cloth", 1, "inv_fabric_linen_01" },
  [2770] = { "Copper Ore", 1, "inv_ore_copper_01" },
  [2772] = { "Iron Ore", 1, "inv_ore_iron_01" },
  [3858] = { "Mithril Ore", 1, "inv_ore_mithril_02" },
  [10620] = { "Thorium Ore", 1, "inv_ore_thorium_02" },
  [4338] = { "Mageweave Cloth", 1, "inv_fabric_mageweave_01" },
  [4357] = { "Rough Blasting Powder", 1, "inv_misc_dust_01" },
  [10560] = { "Unstable Trigger", 1, "inv_battery_01" },
  [10561] = { "Mithril Casing", 1, "inv_gizmo_mithrilcasing_01" },
  [15992] = { "Dense Blasting Powder", 1, "inv_misc_ammo_gunpowder_01" },
  [15994] = { "Thorium Widget", 1, "inv_gizmo_04" },
  -- herbs and alchemy reagents (the Tithe's asks, raid supplies and farm list)
  [2447] = { "Peacebloom", 1, "inv_misc_flower_02" },
  [2452] = { "Swiftthistle", 1, "inv_misc_herb_11" },
  [2450] = { "Briarthorn", 1, "inv_misc_root_01" },
  [13463] = { "Dreamfoil", 1, "inv_misc_herb_dreamfoil" },
  [13464] = { "Golden Sansam", 1, "inv_misc_herb_sansamroot" },
  [13465] = { "Mountain Silversage", 1, "inv_misc_herb_mountainsilversage" },
  [13466] = { "Plaguebloom", 1, "inv_misc_herb_plaguebloom" },
  [13467] = { "Icecap", 1, "inv_misc_herb_icecap" },
  [8846] = { "Gromsblood", 1, "inv_misc_herb_16" },
  [3371] = { "Empty Vial", 1, "inv_drink_06" },
  [8925] = { "Crystal Vial", 1, "inv_drink_06" },
  [3713] = { "Soothing Spices", 1, "inv_misc_food_wheat_02" },
  [13423] = { "Stonescale Oil", 1, "inv_potion_100" },
  [12363] = { "Arcane Crystal", 2, "inv_misc_gem_crystal_01" },
  [12365] = { "Dense Stone", 1, "inv_stone_10" },
}

-- Item classes, as GetItemInfoInstant gives them (0 consumable, 1 bag, 2 weapon, 4 armour, 7 trade goods,
-- 15 miscellaneous): [id] = { classID, subtype }; anything not listed is trade goods.
local CLASSES = {
  [118] = { 0 }, [1251] = { 0 }, [2304] = { 0 }, [2459] = { 0 }, [2862] = { 0 }, [2871] = { 0 }, [3825] = { 0 },
  [8545] = { 0 }, [12217] = { 0 }, [12404] = { 0 }, [12643] = { 0 }, [13444] = { 0 }, [13446] = { 0 }, [13452] = { 0 },
  [13457] = { 0 }, [13510] = { 0 }, [13928] = { 0 }, [13931] = { 0 }, [14530] = { 0 }, [15564] = { 0 }, [18251] = { 0 },
  [20452] = { 0 },
  [4238] = { 1, "Bag" }, [14046] = { 1, "Bag" }, [14155] = { 1, "Bag" },
  [12784] = { 2, "Two-Handed Axes" },
  [2851] = { 4, "Mail" }, [11604] = { 4, "Plate" }, [12640] = { 4, "Plate" }, [14152] = { 4, "Cloth" }, [14154] = { 4, "Cloth" },
  [15062] = { 4, "Leather" }, [15063] = { 4, "Leather" }, [16022] = { 4, "Miscellaneous" },
  [6948] = { 15, "Junk" },
  [2447] = { 7, "Herb" }, [2452] = { 7, "Herb" }, [2450] = { 7, "Herb" }, [13463] = { 7, "Herb" }, [13464] = { 7, "Herb" },
  [13465] = { 7, "Herb" }, [13466] = { 7, "Herb" }, [13467] = { 7, "Herb" }, [8846] = { 7, "Herb" }, [13468] = { 7, "Herb" },
  [12359] = { 7, "Metal & Stone" }, [12365] = { 7, "Metal & Stone" }, [12363] = { 7, "Metal & Stone" },
  [14047] = { 7, "Cloth" }, [4338] = { 7, "Cloth" }, [7068] = { 7, "Elemental" },
}

-- Subclass, equip slot and the special bags it fits, as GetItemInfoInstant and GetItemFamily give them:
-- [id] = { subclassID, equip, family } (trade goods 9 herb, 7 metal and stone, 5 cloth, 6 leather, 12 enchanting,
-- 10 elemental, 1 parts, 2 explosives; consumables 1 potion, 2 elixir, 3 flask, 5 food, 6 enhancement, 7 bandage;
-- families 32 herb bags, 64 enchanting bags). The bank's groups follow these, as they do in the game.
local SUBS = {
  [118] = { 1 }, [2459] = { 1 }, [13444] = { 1 }, [13446] = { 1 }, [13457] = { 1 }, [3825] = { 2 }, [13452] = { 2 },
  [13510] = { 3 }, [12217] = { 5 }, [13928] = { 5 }, [13931] = { 5 }, [20452] = { 5 }, [1251] = { 7 }, [8545] = { 7 },
  [14530] = { 7 }, [2304] = { 6 }, [2862] = { 6 }, [2871] = { 6 }, [12404] = { 6 }, [12643] = { 6 }, [15564] = { 6 },
  [18251] = { 6 }, [4238] = { 0 }, [14046] = { 0 }, [14155] = { 0 }, [12784] = { 1, "INVTYPE_2HWEAPON" },
  [2851] = { 3, "INVTYPE_WAIST" }, [11604] = { 4, "INVTYPE_CHEST" }, [12640] = { 4, "INVTYPE_HEAD" },
  [14152] = { 1, "INVTYPE_ROBE" }, [14154] = { 1, "INVTYPE_ROBE" }, [15062] = { 2, "INVTYPE_LEGS" },
  [15063] = { 2, "INVTYPE_HAND" }, [16022] = { 0, "INVTYPE_TRINKET" },
  [2447] = { 9, nil, 32 }, [2452] = { 9, nil, 32 }, [2450] = { 9, nil, 32 }, [13463] = { 9, nil, 32 },
  [13464] = { 9, nil, 32 }, [13465] = { 9, nil, 32 }, [13466] = { 9, nil, 32 }, [13467] = { 9, nil, 32 },
  [8846] = { 9, nil, 32 }, [13468] = { 9, nil, 32 },
  [2840] = { 7 }, [3575] = { 7 }, [3860] = { 7 }, [12359] = { 7 }, [12360] = { 7 }, [2770] = { 7 }, [2772] = { 7 },
  [3858] = { 7 }, [10620] = { 7 }, [12365] = { 7 }, [12363] = { 7 },
  [14047] = { 5 }, [14048] = { 5 }, [14342] = { 5 }, [2589] = { 5 }, [4338] = { 5 }, [15417] = { 6 },
  [14344] = { 12, nil, 64 }, [7068] = { 10 }, [7078] = { 10 }, [17010] = { 10 }, [17011] = { 10 },
  [10560] = { 1 }, [10561] = { 1 }, [15994] = { 1 }, [15992] = { 1 }, [4357] = { 1 },
  [4358] = { 2 }, [10562] = { 2 }, [15993] = { 2 }, [10646] = { 2 },
}
-- Soulbound wherever it is (it can't go in the mail).
local BOUND = { [6948] = true }

-- Required level and item level, as GetItemInfo gives them: [id] = { required, item level }; the rest 0, 0.
local LEVELS = {
  [118] = { 1, 5 }, [2459] = { 0, 10 }, [3825] = { 0, 20 }, [13457] = { 48, 58 }, [13452] = { 46, 56 }, [13446] = { 45, 55 },
  [13444] = { 49, 59 }, [13510] = { 50, 60 }, [12360] = { 0, 55 }, [2862] = { 0, 5 }, [2851] = { 2, 7 }, [2871] = { 0, 25 },
  [7969] = { 0, 40 }, [12643] = { 0, 55 }, [11604] = { 58, 63 }, [12640] = { 56, 61 }, [12784] = { 58, 63 }, [4238] = { 0, 10 },
  [14048] = { 0, 55 }, [14046] = { 0, 55 }, [14155] = { 0, 60 }, [14154] = { 57, 62 }, [14152] = { 57, 62 }, [2304] = { 1, 5 },
  [15564] = { 50, 60 }, [15063] = { 53, 58 }, [15062] = { 55, 60 }, [18251] = { 60, 65 }, [4358] = { 0, 10 }, [10562] = { 0, 47 },
  [15993] = { 0, 47 }, [10646] = { 0, 50 }, [16022] = { 0, 60 }, [13928] = { 40, 50 }, [13931] = { 45, 55 }, [20452] = { 45, 55 },
  [12217] = { 35, 45 }, [1251] = { 0, 5 }, [8545] = { 0, 40 }, [14530] = { 0, 58 }, [2840] = { 0, 10 }, [3575] = { 0, 20 },
  [3860] = { 0, 30 }, [12359] = { 0, 50 },
}

-- [id] = { name, icon }
local SPELLS = {
  [2657] = { "Smelt Copper", "inv_ingot_02" },
  [3307] = { "Smelt Iron", "inv_ingot_iron" },
  [10097] = { "Smelt Mithril", "inv_ingot_06" },
  [16153] = { "Smelt Thorium", "inv_ingot_07" },
  [13890] = { "Enchant Boots - Minor Speed", "spell_holy_greaterheal" },
  [20011] = { "Enchant Bracer - Superior Stamina", "spell_holy_greaterheal" },
  [20012] = { "Enchant Gloves - Greater Agility", "spell_holy_greaterheal" },
  [20026] = { "Enchant Chest - Major Health", "spell_holy_greaterheal" },
  [20034] = { "Enchant Weapon - Crusader", "spell_holy_greaterheal" },
  -- the professions themselves
  [2259] = { "Alchemy", "trade_alchemy" }, [2018] = { "Blacksmithing", "trade_blacksmithing" },
  [7411] = { "Enchanting", "trade_engraving" }, [4036] = { "Engineering", "trade_engineering" },
  [2108] = { "Leatherworking", "inv_misc_armorkit_17" }, [3908] = { "Tailoring", "trade_tailoring" },
  [2550] = { "Cooking", "inv_misc_food_15" }, [3273] = { "First Aid", "spell_holy_sealofsacrifice" },
  [2575] = { "Mining", "trade_mining" }, [2366] = { "Herb Gathering", "spell_nature_naturetouchgrow" },
  [8613] = { "Skinning", "inv_misc_pelt_wolf_01" }, [7620] = { "Fishing", "trade_fishing" },
}

-- What some recipes take, recorded with the player's own recipes: [made item] = { { item, count } }.
local REAGENTS = {
  [2840] = { { 2770, 1 } }, [3575] = { { 2772, 1 } }, [3860] = { { 3858, 1 } }, [12359] = { { 10620, 1 } },
  [4358] = { { 4357, 2 }, { 2589, 1 } },
  [10562] = { { 10561, 1 }, { 15992, 2 }, { 3860, 1 } },
  [15993] = { { 15994, 1 }, { 12359, 3 }, { 15992, 3 }, { 14047, 3 } },
  [10646] = { { 4338, 1 }, { 15992, 3 }, { 10560, 1 } },
  [16022] = { { 15994, 4 }, { 12360, 10 }, { 17010, 4 }, { 14047, 6 } },
}

-- Recipes by profession, low skill to high: a character knows the share their skill reaches.
-- { item } for crafts, { spell = id } for enchants and smelting.
local RECIPES = {
  Blacksmithing = { 2862, 2851, 2871, 7969, 12643, 11604, 12640, 12784 },
  Alchemy = { 118, 2459, 3825, 13457, 13452, 13446, 13444, 12360, 13510 },
  Enchanting = { { spell = 13890 }, { spell = 20011 }, { spell = 20012 }, { spell = 20026 }, { spell = 20034 } },
  Tailoring = { 4238, 14048, 14046, 14155, 14154, 14152 },
  Leatherworking = { 2304, 15564, 15063, 15062, 18251 },
  Engineering = { 4358, 10562, 15993, 10646, 16022 },
  Cooking = { 13928, 13931, 20452, 12217 },
  ["First Aid"] = { 1251, 8545, 14530 },
  Mining = { { spell = 2657, item = 2840 }, { spell = 3307, item = 3575 }, { spell = 10097, item = 3860 }, { spell = 16153, item = 12359 } },
}
local GATHERING = { Herbalism = true, Skinning = true, Fishing = true }

local function recipesAt(prof, skill)
  local all = RECIPES[prof]
  if not all then return nil end
  local n = math.max(1, math.floor(skill / 300 * #all + 0.5))
  local out = {}
  for i = 1, math.min(n, #all) do
    local r = all[i]
    if type(r) == "number" then
      out[#out + 1] = { item = r, name = ITEMS[r][1] }
    else
      out[#out + 1] = { id = r.spell, item = r.item, name = SPELLS[r.spell][1] }
    end
    local made = out[#out].item
    if REAGENTS[made] then
      out[#out].reagents = {}
      for _, g in ipairs(REAGENTS[made]) do table.insert(out[#out].reagents, { item = g[1], count = g[2] }) end
    end
  end
  return out
end

-- Guildmates' accounts (the first character is the main). Online characters marked with true.
-- { name, class, race, level, { { profession, skill } }, online, spec = talent tree, roles = their own pick }
-- Roles follow the spec (the website's rule) unless the player picked them.
local ACCOUNTS = {
  { { "Grukka Stonefist", "WARRIOR", "Orc", 60, { { "Blacksmithing", 300 }, { "Mining", 300 } }, true, spec = "Protection" },
    { "Ashka Stonefist", "PRIEST", "Troll", 34, { { "Tailoring", 165 }, { "First Aid", 225 } }, spec = "Shadow" },
    { "Fantasy Bankalt", "WARRIOR", "Undead", 5, {} } },
  { { "Morwen Hollowmere", "PRIEST", "Undead", 60, { { "Alchemy", 300 }, { "Herbalism", 300 } }, true, spec = "Holy" },
    { "Silt Hollowmere", "ROGUE", "Undead", 47, { { "Skinning", 220 }, { "Leatherworking", 210 } }, spec = "Combat" },
    { "Ember Hollowmere", "MAGE", "Undead", 19, { { "Enchanting", 90 } }, spec = "Frost" } },
  { { "Brakka Ironhide", "DRUID", "Tauren", 60, { { "Leatherworking", 300 }, { "Skinning", 300 } }, spec = "Feral (bear)", roles = { "tank", "dps" } },
    { "Brakka Longsight", "HUNTER", "Orc", 52, { { "Engineering", 240 }, { "Mining", 245 } }, true, spec = "Marksmanship" } },
  { { "Sunniva Windcaller", "SHAMAN", "Skyborne", 60, { { "Herbalism", 300 }, { "Alchemy", 295 }, { "Cooking", 300 } }, spec = "Restoration" },
    { "Sunclaw Windcaller", "DRUID", "Tauren", 41, { { "Fishing", 180 } }, spec = "Balance" } },
  { { "Vashir Nightshade", "ROGUE", "Troll", 60, { { "Alchemy", 260 }, { "Herbalism", 270 } }, spec = "Combat" },
    { "Vashir Dreadmoor", "WARLOCK", "Undead", 38, { { "Tailoring", 180 } }, true, spec = "Affliction" },
    { "Vashtusk Grimhorn", "WARRIOR", "Tauren", 26, { { "Mining", 110 } }, spec = "Protection" } },
  { { "Orla Tidesong", "SHAMAN", "Troll", 60, { { "Herbalism", 300 }, { "First Aid", 300 } }, true, spec = "Restoration" },
    { "Orla Stormcrest", "SHAMAN", "Skyborne", 44, { { "Enchanting", 200 }, { "Tailoring", 210 } }, spec = "Elemental" } },
  { { "Pip Ashwhistle", "MAGE", "Undead", 60, { { "Tailoring", 300 }, { "Enchanting", 290 } }, true, spec = "Frost" } },
  { { "Dunmore Blackthorn", "WARLOCK", "Undead", 60, { { "Tailoring", 285 }, { "Enchanting", 300 } }, spec = "Destruction" },
    { "Dunmore Ruttusk", "WARRIOR", "Orc", 30, { { "Blacksmithing", 140 }, { "Mining", 150 } }, spec = "Arms" } },
  { { "Yseth Moonhoof", "DRUID", "Tauren", 60, { { "Herbalism", 300 }, { "Alchemy", 300 } }, spec = "Restoration", roles = { "healer", "dps" } } },
  { { "Grell Bonechewer", "HUNTER", "Troll", 58, { { "Skinning", 280 }, { "Leatherworking", 270 } }, spec = "Beast Mastery" },
    { "Grell Hexmoor", "PRIEST", "Troll", 27, {}, spec = "Discipline" } },
  { { "Marrow Gravelkin", "WARRIOR", "Undead", 60, { { "Mining", 300 }, { "Blacksmithing", 290 }, { "Fishing", 300 } }, spec = "Arms", roles = { "tank", "dps" } } },
  { { "Tamsin Duskhorn", "DRUID", "Tauren", 56, { { "Cooking", 260 }, { "Fishing", 240 } }, spec = "Balance" },
    { "Tamsin Wraithe", "PRIEST", "Undead", 33, { { "Tailoring", 160 } }, spec = "Holy" } },
}

-- In the guild, without the addon (the guild list only): { name, class, level, online, note, days offline,
-- officer note, zone }. Some notes say whose alt it is ("alt of X", "X's alt", "main: X"), which the Guild tab guesses from.
local ROSTER_ONLY = {
  { "Hobb Quickfingers", "ROGUE", 49, false, "PvP mostly", 2 },
  { "Liora Skywhisper", "SHAMAN", 42, false, "Zug's alt", 1 },
  { "Quill Redmane", "WARRIOR", 37, false, "main: Zug", 4, "Asked about tanking" },
  { "Zug Bramblehoof", "SHAMAN", 60, true, "Resto, MC Thursdays", 0, "Trial ends 20 Nov", "Molten Core" },
  { "Krenn Saltfang", "MAGE", 45, true, "", 0, nil, "Tanaris" },
  { "Nyx Thistlewhip", "WARLOCK", 33, false, "alt of Hobb", 6 },
  { "Rurik Ashenmaul", "WARRIOR", 60, false, "back after the holidays", 143, "Kept on the list, ask before removing" },
  { "Tova Brightwool", "PRIEST", 18, false, "Pip alt", 3 },
}

-- The player's own account: the main the preview logs in as, and two alts (one with recipes not recorded yet).
local OWN = {
  { "Kettle Brewgut", "HUNTER", "Orc", 60, { { "Engineering", 300 }, { "Mining", 280 } }, true, spec = "Marksmanship" },
  { "Kettle Emberbrew", "SHAMAN", "Troll", 36, { { "Herbalism", 190 }, { "Alchemy", 175 } }, false, noRecipes = true, spec = "Restoration" },
  { "Kettle Duskhoof", "DRUID", "Tauren", 24, { { "Skinning", 110 }, { "Leatherworking", 105 } }, spec = "Feral (bear)" },
}

local function record(c, now, ago)
  local rec = { name = c[1], class = c[2], race = c[3], raceName = c[3], level = c[4], faction = "Horde",
    guild = GUILD, rank = "Raider", updated = now - ago, professions = {}, recipes = {}, spec = c.spec }
  if c.roles then rec.roles, rec.rolesSet = c.roles, true end
  for _, p in ipairs(c[5]) do
    rec.professions[#rec.professions + 1] = { name = p[1], skill = p[2], max = 300 }
    if not GATHERING[p[1]] and not c.noRecipes then rec.recipes[p[1]] = recipesAt(p[1], p[2]) end
  end
  return rec
end

local function raid(now, daysAgo, kills, loot, attendees)
  local start = now - daysAgo * 86400
  local bosses = { "Lucifron", "Magmadar", "Gehennas", "Garr", "Baron Geddon", "Shazzrah", "Sulfuron Harbinger",
    "Golemagg the Incinerator", "Majordomo Executus", "Ragnaros" }
  local r = { key = "Molten Core " .. os.date("!%Y-%m-%d", start), zone = "Molten Core", started = start,
    ended = start + (20 + kills * 17) * 60, by = "Kettle Brewgut", attendees = attendees, bosses = {}, loot = {} }
  for i = 1, kills do r.bosses[i] = { name = bosses[i], killed = start + (20 + i * 17) * 60, attendees = attendees } end
  for i, l in ipairs(loot) do
    r.loot[i] = { id = l[1], name = l[2], quality = 4, to = attendees[(i * 3) % #attendees + 1], at = start + (22 + l[3] * 17) * 60, boss = bosses[l[3] + 1] }
  end
  return r
end

return function(now)
  local W = { guild = GUILD, items = {}, spells = {}, accounts = {}, own = {}, roster = {} }
  for id, it in pairs(ITEMS) do
    local class = CLASSES[id] or { 7, "Trade Goods" }
    local lv = LEVELS[id] or { 0, 0 }
    local s = SUBS[id] or {}
    W.items[id] = { name = it[1], quality = it[2], icon = "Interface\\Icons\\" .. it[3], classID = class[1], sub = class[2],
      level = lv[1], ilvl = lv[2], subclassID = s[1], equip = s[2], family = s[3], bound = BOUND[id] }
  end
  for id, s in pairs(SPELLS) do W.spells[id] = { name = s[1], icon = "Interface\\Icons\\" .. s[2] } end

  for i, list in ipairs(ACCOUNTS) do
    local a = { id = "acct" .. i .. "x7q", main = list[1][1], records = {}, online = {}, updated = now - i * 2700 }
    for j, c in ipairs(list) do
      a.records[c[1]] = record(c, now, i * 3600 + j * 600)
      if c[6] then a.online[#a.online + 1] = c[1] end
      W.roster[#W.roster + 1] = { name = c[1], class = c[2], level = c[4], online = c[6] and true or false,
        rank = j == 1 and (i == 1 and "Guild Master" or i <= 3 and "Officer" or "Raider") or "Alt",
        rankIndex = j == 1 and (i == 1 and 0 or i <= 3 and 1 or 2) or 4, note = j == 1 and "" or ("alt of " .. list[1][1]:match("^%S+")) }
    end
    W.accounts[i] = a
  end
  for _, m in ipairs(ROSTER_ONLY) do
    W.roster[#W.roster + 1] = { name = m[1], class = m[2], level = m[3], online = m[4] and true or false, rank = "Member", rankIndex = 3,
      note = m[5], lastOnline = m[6], officerNote = m[7], zone = m[8] }
  end
  for i, c in ipairs(OWN) do
    W.own[c[1]] = record(c, now, i == 1 and 0 or i * 86400)
    W.roster[#W.roster + 1] = { name = c[1], class = c[2], level = c[4], online = i == 1, rank = i == 1 and "Raider" or "Alt", rankIndex = i == 1 and 2 or 4 }
  end
  W.player = { name = OWN[1][1], class = OWN[1][2], race = OWN[1][3], level = OWN[1][4], profs = W.own[OWN[1][1]].professions }

  -- the guild bank alt's bags and bank, shared by Grukka's account
  local function it(id, count) return { id = id, count = count, name = ITEMS[id][1], quality = ITEMS[id][2] } end
  W.bank = { source = "alt", by = "Fantasy Bankalt", updated = now - 26 * 3600, money = 4821537, sender = "Grukka Stonefist",
    tabs = {
      { name = "Bags", items = { it(13446, 60), it(13444, 45), it(13457, 38), it(13452, 12), it(13510, 3), it(12404, 80), it(6948, 1) } },
      { name = "Bank", items = { it(12359, 140), it(12360, 6), it(14047, 420), it(14342, 9), it(7078, 24), it(7068, 51),
        it(17010, 7), it(17011, 11), it(13468, 4), it(14344, 15), it(15417, 8), it(12811, 3), it(12784, 1), it(12640, 1) } },
    } }
  -- the scan before it, three days earlier: fewer potions and Runecloth, more Thorium, no Lionheart Helm yet
  W.bankBefore = { source = "alt", by = "Fantasy Bankalt", updated = now - 74 * 3600, money = 3950210, sender = "Grukka Stonefist",
    tabs = {
      { name = "Bags", items = { it(13446, 40), it(13444, 45), it(13457, 20), it(13452, 12), it(13510, 2), it(12404, 80), it(6948, 1) } },
      { name = "Bank", items = { it(12359, 160), it(12360, 6), it(14047, 400), it(14342, 9), it(7078, 24), it(7068, 51),
        it(17010, 5), it(17011, 11), it(13468, 4), it(14344, 15), it(15417, 8), it(12811, 3), it(12784, 1) } },
    } }

  local here = { "Kettle Brewgut", "Grukka Stonefist", "Morwen Hollowmere", "Brakka Ironhide", "Sunniva Windcaller",
    "Vashir Nightshade", "Orla Tidesong", "Pip Ashwhistle", "Dunmore Blackthorn", "Yseth Moonhoof", "Marrow Gravelkin" }
  W.raids = {
    raid(now, 12, 6, { { 16800, "Arcanist Boots", 0 }, { 16862, "Sabatons of Might", 2 } }, here),
    raid(now, 9, 8, { { 16796, "Arcanist Leggings", 1 }, { 16849, "Giantstalker's Boots", 2 }, { 16837, "Earthfury Boots", 4 } }, here),
    raid(now, 5, 10, { { 16805, "Felheart Gloves", 0 }, { 16829, "Cenarion Boots", 2 }, { 19147, "Ring of Spell Power", 8 } }, here),
  }

  -- the player's own characters' bags and banks (Bank tab, Mine): private to this account. Kettle Duskhoof
  -- has never opened a bank. Kettle Brewgut carries some nobody asked for that guildmates could use (Tithes to send's
  -- Guildmates could use): Peacebloom (the guild's alchemists), Linen Cloth (its tailors), Devilsaur Gauntlets
  -- (leather for a druid or rogue in their fifties).
  W.personal = {
    ["Kettle Brewgut"] = { class = "HUNTER", bagsAt = now - 60, bankAt = now - 2 * 86400,
      bags = { it(15993, 4), it(10562, 12), it(12359, 20), it(13446, 5), it(6948, 1), it(13463, 20), it(13463, 6),
        it(13464, 14), it(8846, 12), it(3713, 10), it(2447, 20), it(2589, 20), it(15063, 1) },
      bank = { it(15993, 10), it(12359, 60), it(14047, 40), it(7078, 3), it(13444, 8) } },
    ["Kettle Emberbrew"] = { class = "SHAMAN", bagsAt = now - 3 * 86400, bankAt = now - 3 * 86400,
      bags = { it(15993, 2), it(13446, 3), it(13457, 6) },
      bank = { it(13444, 2), it(12359, 15), it(13468, 1), it(14344, 2) } },
    ["Kettle Duskhoof"] = { class = "DRUID", bagsAt = now - 5 * 86400,
      bags = { it(12359, 4), it(14047, 12), it(6948, 1) } },
  }

  -- craft requests: two Kettle can make (Engineering), and one Kettle asked for that Pip has taken
  W.requests = {
    { asker = "Orla Tidesong", class = "SHAMAN", prof = "Engineering", key = "Engineering#i15993", item = 15993, qty = 10, mats = true,
      note = "For Ragnaros. I have the Thorium!", state = "open", created = now - 2 * 3600, sender = "Orla Tidesong" },
    { asker = "Pip Ashwhistle", class = "MAGE", prof = "Engineering", key = "Engineering#i10562", item = 10562, qty = 5, mats = false,
      note = "", state = "open", created = now - 25 * 60, sender = "Pip Ashwhistle" },
    { asker = "Kettle Brewgut", class = "HUNTER", prof = "Tailoring", key = "Tailoring#i14152", item = 14152, qty = 1, mats = true,
      note = "Mooncloth's in the bank", state = "claimed", claimer = "Pip Ashwhistle", created = now - 26 * 3600, sender = "Pip Ashwhistle" },
  }

  -- the Tithe: guildmates saving reagents for their professions, and the officers' raid supplies (the bank holds 60
  -- Major Healing Potions, 38 Greater Fire Protection and 3 Flasks of the Titans, so part of each is still to make)
  W.tithes = {
    { kind = "ask", by = "Morwen Hollowmere", prof = "Alchemy", item = 13463, qty = 60, have = 22,
      note = "Mana potions for the raid", created = now - 5 * 3600 },
    { kind = "ask", by = "Morwen Hollowmere", prof = "Alchemy", item = 13467, qty = 40, have = 8, note = "", created = now - 5 * 3600 },
    { kind = "ask", by = "Yseth Moonhoof", prof = "Alchemy", item = 8846, qty = 0, have = 45,
      note = "Flasks! Every Gromsblood helps", created = now - 30 * 3600 },
    { kind = "ask", by = "Brakka Longsight", prof = "Engineering", item = 12359, qty = 30, have = 12,
      note = "Thorium Grenades for MC", created = now - 3 * 86400 },
    { kind = "ask", by = "Tamsin Duskhorn", prof = "Cooking", item = 3713, qty = 40, have = 10, note = "", created = now - 2 * 86400 },
    { kind = "ask", by = "Pip Ashwhistle", prof = "Tailoring", item = 14047, qty = 120, have = 35,
      note = "Runecloth bags for the raid", created = now - 8 * 3600 },
    { kind = "ask", by = "Brakka Longsight", prof = "Engineering", item = 12365, qty = 40, have = 6,
      note = "Dense Blasting Powder", created = now - 20 * 3600 },
    { kind = "goal", by = "Grukka Stonefist", item = 13446, qty = 80, note = "Molten Core, Thursday", created = now - 26 * 3600 },
    { kind = "goal", by = "Grukka Stonefist", item = 13457, qty = 60, note = "Ragnaros", created = now - 26 * 3600 },
    { kind = "goal", by = "Morwen Hollowmere", item = 13510, qty = 6, to = "Morwen Hollowmere", note = "Main tanks first",
      created = now - 50 * 3600 },
  }
  -- toxic marks (the PvP tab's Toxic list)
  W.toxic = {
    { name = "Jerk Face", class = "ROGUE", race = "Orc", level = 60, by = "Orla Tidesong", added = now - 2 * 86400,
      reason = "ninja looted the Lionheart Helm" },
    { name = "Goldsy Spamz", class = "MAGE", race = "Undead", level = 12, by = "Pip Ashwhistle", added = now - 6 * 3600,
      reason = "gold seller, whispers everyone" },
  }

  -- the character page's Reputation and Skills tabs: the Director's own rows (their shots, 18 Dec), the skills as the
  -- game gives them (each profession twice, itself and its child line; the class skills at 1 / 1)
  local function rep(name, reaction, min, max, into, extra)
    local f = { name = name, reaction = reaction, min = min, max = max, value = min + into, canWar = true }
    for k, v in pairs(extra or {}) do f[k] = v end
    return f
  end
  W.factions = {
    { name = "Horde", header = true },
    rep("Darkspear Trolls", 6, 9000, 21000, 10044, { id = 530, canWar = false }), rep("Orgrimmar", 7, 21000, 42000, 3690, { id = 76, canWar = false }),
    rep("Thunder Bluff", 6, 9000, 21000, 7024, { id = 81, canWar = false }), rep("Undercity", 6, 9000, 21000, 6629, { id = 68, canWar = false }),
    { name = "Steamwheedle Cartel", header = true },
    rep("Booty Bay", 5, 3000, 9000, 3699, { id = 21 }), rep("Everlook", 5, 3000, 9000, 3058, { id = 577 }),
    rep("Gadgetzan", 5, 3000, 9000, 4523, { id = 369, description = "Capital of the Steamwheedle Cartel and home to goblinhood's finest engineers, alchemists and merchants." }),
    rep("Powderfuse", 5, 3000, 9000, 4098, { id = 2901 }), rep("Ratchet", 5, 3000, 9000, 4788, { id = 470 }),
    { name = "Other", header = true },
    rep("Argent Dawn", 7, 21000, 42000, 5386, { id = 529 }), rep("Barkskin Burrow", 4, 0, 3000, 1139, { id = 2902 }),
    rep("Bloodsail Buccaneers", 1, -42000, -6000, 28125, { id = 87, atWar = true }), rep("Bolder'ok Clan", 5, 3000, 9000, 361, { id = 2903 }),
    rep("Cenarion Circle", 4, 0, 3000, 1348, { id = 609, description = "Druids of Moonglade watching over Silithus and the natural balance." }), rep("Durotar Supply and Logistics", 6, 9000, 21000, 1350, { id = 2587 }),
    rep("Earthen Ring", 4, 0, 3000, 2100, { id = 2904 }), rep("Ravasaur Trainers", 4, 0, 3000, 51, { id = 2905 }), rep("Shen'dralar", 4, 0, 3000, 612, { id = 809 }),
    rep("Timbermaw Hold", 2, -3000, 0, 2375, { id = 576, atWar = true }),
  }
  W.skills = {
    { name = "Class Skills", header = true, id = 7 },
    { name = "Arcane", rank = 1, max = 1, id = 237, category = 7 }, { name = "Fire", rank = 1, max = 1, id = 8, category = 7 },
    { name = "Frost", rank = 1, max = 1, id = 6, category = 7 },
    { name = "Professions", header = true, id = 11 },
    { name = "Enchanting", rank = 300, max = 300, id = 333, category = 11 },
    { name = "Enchanting", rank = 300, max = 300, id = 2494, category = 11, parent = 333 },
    { name = "Tailoring", rank = 291, max = 300, id = 197, category = 11 },
    { name = "Tailoring", rank = 291, max = 300, id = 2540, category = 11, parent = 197 },
    { name = "Secondary Skills", header = true, id = 9 },
    { name = "Comprehension", rank = 281, max = 300, id = 2830, category = 9 },
    { name = "Cooking", rank = 300, max = 300, id = 185, category = 9 },
    { name = "Cooking", rank = 300, max = 300, id = 2548, category = 9, parent = 185 },
    { name = "First Aid", rank = 292, max = 300, id = 129, category = 9 },
    { name = "First Aid", rank = 292, max = 300, id = 2551, category = 9, parent = 129 },
    { name = "Fishing", rank = 248, max = 300, id = 356, category = 9 },
    { name = "Fishing", rank = 248, max = 300, id = 2591, category = 9, parent = 356 },
    { name = "Riding", rank = 75, max = 75, id = 762, category = 9 },
    { name = "Weapon Skills", header = true, id = 6 },
    { name = "Daggers", rank = 142, max = 300, id = 173, category = 6 }, { name = "Defense", rank = 299, max = 300, id = 95, category = 6 },
    { name = "Staves", rank = 112, max = 300, id = 136, category = 6 }, { name = "Swords", rank = 180, max = 300, id = 43, category = 6 },
    { name = "Wands", rank = 251, max = 300, id = 228, category = 6 },
  }
  W.statistics = {
    { id = 130, name = "Character", parent = -1, stats = {
      { id = 1001, name = "Quests completed", value = "486" },
      { id = 1002, name = "Total gold acquired", value = "1,412" },
      { id = 1003, name = "Mounts owned", value = "2" } } },
    { id = 122, name = "Deaths", parent = -1, stats = {
      { id = 1060, name = "Total deaths", value = "31" },
      { id = 1061, name = "Deaths from falling", value = "3" },
      { id = 1062, name = "Deaths in 5-player dungeons", value = "19" } } },
    { id = 14807, name = "Dungeons & Raids", parent = -1, stats = {
      { id = 1091, name = "Baron Rivendare kills", value = "47" },
      { id = 1092, name = "Ragnaros kills", value = "6" },
      { id = 1093, name = "Onyxia kills", value = "4" },
      { id = 1094, name = "Stratholme bosses killed", value = "162" } } },
    { id = 131, name = "Combat", parent = -1, stats = {
      { id = 1080, name = "Total kills", value = "14,280" },
      { id = 1081, name = "Largest hit dealt", value = "2,184" } } },
  }

  -- a few lines already in guild chat when the preview starts (alts get their main in front)
  W.guildChat = {
    { "Grukka Stonefist", "Raid invites at 7:15, bring fire resist." },
    { "Brakka Longsight", "Anyone need Thorium Grenades? I can make a stack." },
    { "Vashir Dreadmoor", "Logged my alt for a sec, back on Vashir soon." },
  }
  return W
end
