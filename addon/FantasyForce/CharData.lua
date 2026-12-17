-- FantasyForce: the character panel's data (CharPanel.lua reads it). Plain tables only. Where each line comes from is
-- in docs/research/char-panel-data.md, by the source keys in brackets ([WH] and the rest).
local _, ns = ...
if type(ns) ~= "table" then return end
local D = {}
ns.charData = D

-- The slots, in the game's order (its character window, left column, right column, then the weapons). id: the game's
-- inventory slot. enchant: what Enchanting puts there ("weapon" and "offhand" are worked out from the item: a
-- two-hander takes 2H enchants, a shield shield ones, a held-in-off-hand item the off-hand ones). Head, shoulders and
-- legs are left out: no Forever source for an enchant there that's open today [M].
D.SLOTS = {
  { key = "head", id = 1, label = "Head" },
  { key = "neck", id = 2, label = "Neck", enchant = "neck" },
  { key = "shoulder", id = 3, label = "Shoulders" },
  { key = "back", id = 15, label = "Back", enchant = "cloak" },
  { key = "chest", id = 5, label = "Chest", enchant = "chest" },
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

-- An enchant's id (the second number in an item link) to the green line it puts on the item, as Forever words it.
-- Wowhead's Classic and Forever spell pages give each id [WH] [WHF]; Forever's own numbers where it changed them [RB].
-- An id whose Forever wording no page gives is left out: the panel reads it off the item's tooltip instead.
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
