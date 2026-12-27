-- FantasyForce Chase Loot Selector, Optional Read-Only OneForAll Bridge, and Clickable [Item Link] RP Weaving.
-- Loaded right after RpEnemyLore.lua in FantasyForce.toc so pure data, catalog, OneForAll bridge, and hyperlink-safe
-- formatting are available to RpLines.lua; UI creation resolves ns.ff / ns.rp lazily when opened.
--
-- Features:
--   1. Built-in per-character Chase List (FantasyForceCharDB.rpChase = { items = { ... }, useOneForAll = true }).
--   2. Drop catalog (CL.CATALOG, 730+ drops): the curated iconic drops first, then every drop in RpBossLootDB.lua and
--      RpForeverBossDB.lua, and the game's own Encounter Journal when the client has one (read while the window is
--      open). Auto-tags bossKey (RpEnemyLore.lua EL.BOSSES) and zoneKey (RpZoneLines.lua ZL.LINES).
--   3. Optional Read-Only OneForAll Bridge (CL.readOneForAll) with zero hard dependency and zero mutation.
--   4. 13-voice hand-crafted RP pools (CL.LINES.boss & CL.LINES.wish) with {item} clickable hyperlink preservation:
--      race accents run ONLY on prose while {item} and {boss} remain untouched placeholders, then exact live raw
--      hyperlinks are substituted after accenting with safe byte-limit fallback to plain [Item Name].
--   5. /rp chase slash commands + lightweight Obsidian & Antique-Gold Chase List UI (Quick Pick + bag drag-drop).
--   6. Shift-click an item anywhere to fill the Add box while it has the keyboard: one post-hook on the game's
--      HandleModifiedItemClick (never the chat box's ChatEdit_*), and CL.takeLink for FantasyForce's own windows.
--
-- Plain Lua 5.1 compatible, pure 7-bit ASCII, gender-neutral, secret-value-safe, zero Blizzard frame taint.

local _, ns = ...
local CL = (type(ns) == "table" and ns.RpChaseLoot) or {}
if type(ns) == "table" then ns.RpChaseLoot = CL end

local type, pairs, ipairs, pcall, tostring, tonumber = type, pairs, ipairs, pcall, tostring, tonumber
local floor, max, min = math.floor, math.max, math.min
local strlower, strupper, strsub = string.lower, string.upper, string.sub

-- ============================================================ SECRET & UTILS ==

local function isSecret(v)
  if v == nil then return false end
  if type(ns) == "table" and type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, s = pcall(issecretvalue, v)
    if ok and s then return true end
  end
  return false
end

local function safeCall(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d, e, f, g, h, i, j = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c, d, e, f, g, h, i, j
end

local function trim(s)
  if isSecret(s) or type(s) ~= "string" then return "" end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- A name as it's compared: lowercase, single spaces, and a curly apostrophe (pasted from a web page) as a plain one.
local function normKey(s)
  return (strlower(trim(s)):gsub("\226\128\153", "'"):gsub("%s+", " "))
end

local function isValidItemLink(s)
  if isSecret(s) or type(s) ~= "string" or s == "" then return false end
  return s:find("|Hitem:%d+", 1, false) ~= nil and s:find("|h%[.-%]|h") ~= nil
end

local function extractLinkInfo(s)
  if not isValidItemLink(s) then return nil, nil, nil end
  local id = tonumber(s:match("|Hitem:(%d+)"))
  local name = s:match("|h%[(.-)%]|h")
  if name then name = trim(name) end
  if name == "" then name = nil end
  return id, name, s
end

local function stripColors(s)
  if isSecret(s) or type(s) ~= "string" then return "" end
  local inside = s:match("|h%[(.-)%]|h")
  if inside then return trim(inside) end
  local clean = s:gsub("|cn[^:|]*:", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  clean = clean:gsub("^%s*%[", ""):gsub("%]%s*$", "")
  return trim(clean)
end

-- =========================================================== ZONE LABELS ==

CL.ZONE_LABELS = {
  scholomance = "Scholomance",
  stratholme  = "Stratholme",
  blackrock   = "Blackrock",
  moltencore  = "Molten Core",
  dragonlair  = "Onyxia / BWL",
  trolltemple = "ZG / Sunken Temple",
  scarlet     = "Scarlet Monastery",
  ahnqiraj    = "Ahn'Qiraj",
  naxxramas   = "Naxxramas",
  dungeon     = "Classic Dungeon",
  shadowfang  = "Shadowfang Keep",
  deadmines   = "The Deadmines",
  maraudon    = "Maraudon",
  sunkentemple = "Sunken Temple",
}

-- ============================================= CURATED CLASSIC LOOT CATALOG ==
-- Maps itemID (number) AND lowercase item name -> { itemID, name, bossKey, zoneKey, bossLabel, quality, zone }.
-- bossKey aligns with RpEnemyLore.lua EL.BOSSES; zoneKey aligns with RpZoneLines.lua ZL.LINES.

local RAW_CATALOG = {
  -- Scholomance (Darkmaster Gandling)
  { 13937, "Headmaster's Charge",                        "gandling",           "scholomance", "Darkmaster Gandling",        4, "Scholomance" },
  { 13964, "Witchblade",                                 "gandling",           "scholomance", "Darkmaster Gandling",        3, "Scholomance" },

  -- Stratholme (Baron Rivendare)
  { 13335, "Deathcharger's Reins",                       "rivendare",          "stratholme",  "Baron Rivendare",            4, "Stratholme" },
  { 13505, "Runeblade of Baron Rivendare",               "rivendare",          "stratholme",  "Baron Rivendare",            4, "Stratholme" },
  { 13353, "Book of the Dead",                           "rivendare",          "stratholme",  "Baron Rivendare",            4, "Stratholme" },
  { 13340, "Cape of the Black Baron",                    "rivendare",          "stratholme",  "Baron Rivendare",            3, "Stratholme" },
  { 13375, "Crest of Retribution",                       "rivendare",          "stratholme",  "Baron Rivendare",            3, "Stratholme" },

  -- Blackrock Spire (Drakkisath & Rend)
  { 12592, "Blackblade of Shahram",                      "drakkisath",         "blackrock",   "General Drakkisath",         4, "Upper Blackrock Spire" },
  { 12602, "Draconian Deflector",                        "drakkisath",         "blackrock",   "General Drakkisath",         3, "Upper Blackrock Spire" },
  { 12939, "Dal'Rend's Tribal Guardian",                 "rend",               "blackrock",   "Warchief Rend Blackhand",    3, "Upper Blackrock Spire" },
  { 12940, "Dal'Rend's Sacred Charge",                   "rend",               "blackrock",   "Warchief Rend Blackhand",    3, "Upper Blackrock Spire" },
  { 12930, "Briarwood Reed",                             "rend",               "blackrock",   "Warchief Rend Blackhand",    3, "Upper Blackrock Spire" },

  -- Blackrock Depths (Emperor Dagran Thaurissan)
  { 11815, "Hand of Justice",                            "thaurissan",         "blackrock",   "Emperor Dagran Thaurissan",  3, "Blackrock Depths" },
  { 11726, "Savage Gladiator Chain",                     "thaurissan",         "blackrock",   "Emperor Dagran Thaurissan",  4, "Blackrock Depths" },
  { 11924, "Robes of the Royal Crown",                   "thaurissan",         "blackrock",   "Emperor Dagran Thaurissan",  3, "Blackrock Depths" },
  { 11684, "Ironfoe",                                    "thaurissan",         "blackrock",   "Emperor Dagran Thaurissan",  4, "Blackrock Depths" },

  -- Molten Core (Ragnaros / Garr / Baron Geddon / Magmadar / Majordomo)
  { 17103, "Azuresong Mageblade",                        "ragnaros",           "moltencore",  "Ragnaros",                   4, "Molten Core" },
  { 18820, "Talisman of Ephemeral Power",                "geddon",             "moltencore",  "Baron Geddon",               4, "Molten Core" },
  { 18842, "Staff of Dominance",                         "ragnaros",           "moltencore",  "Ragnaros",                   4, "Molten Core" },
  { 18832, "Brutality Blade",                            "garr",               "moltencore",  "Garr",                       4, "Molten Core" },
  { 17182, "Sulfuras, Hand of Ragnaros",                 "ragnaros",           "moltencore",  "Ragnaros",                   5, "Molten Core" },
  { 17204, "Eye of Sulfuras",                            "ragnaros",           "moltencore",  "Ragnaros",                   5, "Molten Core" },
  { 19019, "Thunderfury, Blessed Blade of the Windseeker", "garr",             "moltencore",  "Garr",                       5, "Molten Core" },
  { 18563, "Bindings of the Windseeker",                 "geddon",             "moltencore",  "Baron Geddon",               5, "Molten Core" },
  { 18564, "Bindings of the Windseeker (Right)",         "garr",               "moltencore",  "Garr",                       5, "Molten Core" },
  { 17076, "Bonereaver's Edge",                          "ragnaros",           "moltencore",  "Ragnaros",                   4, "Molten Core" },
  { 18822, "Obsidian Edged Blade",                       "magmadar",           "moltencore",  "Magmadar",                   4, "Molten Core" },
  { 18803, "Finkle's Lava Dredger",                      "majordomo",          "moltencore",  "Majordomo Executus",         4, "Molten Core" },

  -- Onyxia's Lair
  { 18422, "Head of Onyxia",                             "onyxia",             "dragonlair",  "Onyxia",                     4, "Onyxia's Lair" },
  { 17078, "Sapphiron Drape",                            "onyxia",             "dragonlair",  "Onyxia",                     4, "Onyxia's Lair" },
  { 16921, "Halo of Transcendence",                      "onyxia",             "dragonlair",  "Onyxia",                     4, "Onyxia's Lair" },
  { 17068, "Deathbringer",                               "onyxia",             "dragonlair",  "Onyxia",                     4, "Onyxia's Lair" },

  -- Blackwing Lair (Nefarian / Chromaggus / Vaelastrasz)
  { 19356, "Staff of the Shadow Flame",                  "nefarian",           "dragonlair",  "Nefarian",                   4, "Blackwing Lair" },
  { 19379, "Neltharion's Tear",                          "nefarian",           "dragonlair",  "Nefarian",                   4, "Blackwing Lair" },
  { 19360, "Lok'amir il Romathis",                       "nefarian",           "dragonlair",  "Nefarian",                   4, "Blackwing Lair" },
  { 19375, "Mish'undare, Circlet of the Mind Flayer",    "nefarian",           "dragonlair",  "Nefarian",                   4, "Blackwing Lair" },
  { 19364, "Ashkandi, Greatsword of the Brotherhood",    "nefarian",           "dragonlair",  "Nefarian",                   4, "Blackwing Lair" },
  { 19352, "Chromatically Tempered Sword",               "chromaggus",         "dragonlair",  "Chromaggus",                 4, "Blackwing Lair" },
  { 19387, "Chromatic Boots",                            "chromaggus",         "dragonlair",  "Chromaggus",                 4, "Blackwing Lair" },
  { 19339, "Mind Quickening Gem",                        "vaelastrasz",        "dragonlair",  "Vaelastrasz the Corrupt",    4, "Blackwing Lair" },

  -- Zul'Gurub (Hakkar & Bloodlord Mandokir)
  { 19854, "Zin'rokh, Destroyer of Worlds",              "hakkar",             "trolltemple", "Hakkar the Soulflayer",      4, "Zul'Gurub" },
  { 19857, "Cloak of Consumption",                       "hakkar",             "trolltemple", "Hakkar the Soulflayer",      4, "Zul'Gurub" },
  { 19872, "Swift Razzashi Raptor",                      "mandokir",           "trolltemple", "Bloodlord Mandokir",         4, "Zul'Gurub" },

  -- Ahn'Qiraj (C'Thun & Twin Emperors)
  { 21581, "Gauntlets of Annihilation",                  "cthun",              "ahnqiraj",    "C'Thun",                     4, "Temple of Ahn'Qiraj" },
  { 21273, "Blessed Qiraji Acolyte Staff",               "cthun",              "ahnqiraj",    "C'Thun",                     4, "Temple of Ahn'Qiraj" },
  { 22732, "Mark of C'Thun",                             "cthun",              "ahnqiraj",    "C'Thun",                     4, "Temple of Ahn'Qiraj" },
  { 21126, "Death's Sting",                              "cthun",              "ahnqiraj",    "C'Thun",                     4, "Temple of Ahn'Qiraj" },
  { 21620, "Ring of the Martyr",                         "twin_emperors",      "ahnqiraj",    "Twin Emperors",              4, "Temple of Ahn'Qiraj" },
  { 21597, "Royal Scepter of Vek'lor",                   "twin_emperors",      "ahnqiraj",    "Twin Emperors",              4, "Temple of Ahn'Qiraj" },

  -- Naxxramas (Kel'Thuzad / Sapphiron / Loatheb)
  { 22798, "Might of Menethil",                          "kelthuzad",          "naxxramas",   "Kel'Thuzad",                 4, "Naxxramas" },
  { 22800, "Brimstone Staff",                            "loatheb",            "naxxramas",   "Loatheb",                    4, "Naxxramas" },
  { 23054, "Gressil, Dawn of Ruin",                      "kelthuzad",          "naxxramas",   "Kel'Thuzad",                 4, "Naxxramas" },
  { 22589, "Atiesh, Greatstaff of the Guardian",         "kelthuzad",          "naxxramas",   "Kel'Thuzad",                 5, "Naxxramas" },
  { 23041, "Slayer's Crest",                             "sapphiron",          "naxxramas",   "Sapphiron",                  4, "Naxxramas" },
  { 23049, "Sapphiron's Left Eye",                       "sapphiron",          "naxxramas",   "Sapphiron",                  4, "Naxxramas" },
  { 22691, "Corrupted Ashbringer",                       "kelthuzad",          "naxxramas",   "Kel'Thuzad",                 4, "Naxxramas" },

  -- Iconic Leveling Dungeon Drops (SM, SFK, Deadmines, Maraudon, Sunken Temple)
  {  7717, "Ravager",                                    "herod",              "scarlet",     "Herod",                      3, "Scarlet Monastery" },
  {  7719, "Raging Berserker's Helm",                    "herod",              "scarlet",     "Herod",                      3, "Scarlet Monastery" },
  {  7720, "Whitemane's Chapeau",                        "mograine_whitemane", "scarlet",     "High Inquisitor Whitemane",  3, "Scarlet Monastery" },
  {  7722, "Triune Amulet",                              "mograine_whitemane", "scarlet",     "High Inquisitor Whitemane",  3, "Scarlet Monastery" },
  {  6324, "Robes of Arugal",                            "arugal",             "shadowfang",  "Archmage Arugal",            3, "Shadowfang Keep" },
  {  6220, "Meteor Shard",                               "arugal",             "shadowfang",  "Archmage Arugal",            3, "Shadowfang Keep" },
  {  5191, "Cruel Barb",                                 "vancleef",           "deadmines",   "Edwin VanCleef",             3, "The Deadmines" },
  { 10399, "Blackened Defias Armor",                     "vancleef",           "deadmines",   "Edwin VanCleef",             3, "The Deadmines" },
  { 17780, "Blade of Eternal Darkness",                  "theradras",          "maraudon",    "Princess Theradras",         4, "Maraudon" },
  { 17713, "Blackstone Ring",                            "theradras",          "maraudon",    "Princess Theradras",         3, "Maraudon" },
  { 10847, "Dragon's Call",                              "eranikus",           "sunkentemple", "Shade of Eranikus",         4, "Sunken Temple" },
}

-- Named drops of Wailing Caverns bosses that RpBossLootDB.lua doesn't list (WoW Forever loot table, wowtbc.gg,
-- Dec 2026). Only Tail Spike's itemID is verified (warcraft.wiki.gg); the rest are nil and resolve by exact name in
-- game, the convention RpForeverBossDB.lua uses. Rows: { itemID or false, name, quality or nil }.
local EXTRA_DROPS = {
  { boss = "Skum", zone = "Wailing Caverns", drops = {
    { 6448, "Tail Spike", 3 }, { false, "Glowing Lizardscale Cloak" }, { false, "Hulking Bands" }, { false, "Skum's Bucket" } } },
  { boss = "Lady Anacondra", zone = "Wailing Caverns", drops = {
    { false, "Serpent's Shoulders" }, { false, "Searing Blade" }, { false, "Bristlebark Boots" },
    { false, "Snake Eye Kaleidoscope" }, { false, "Belt of the Fang" } } },
  { boss = "Lord Cobrahn", zone = "Wailing Caverns", drops = {
    { false, "Cobrahn's Grasp" }, { false, "Robe of the Moccasin" }, { false, "Leggings of the Fang" } } },
  { boss = "Kresh", zone = "Wailing Caverns", drops = {
    { false, "Kresh's Back" }, { false, "Mystic's Robe" }, { false, "Cloak of Hermitic Bliss" }, { false, "Worn Turtle Shell Shield" } } },
  { boss = "Lord Pythas", zone = "Wailing Caverns", drops = {
    { false, "Stinging Viper" }, { false, "Armor of the Fang" }, { false, "Slither Cord" }, { false, "Stormbringer Belt" } } },
  { boss = "Lord Serpentis", zone = "Wailing Caverns", drops = {
    { false, "Venomstrike" }, { false, "Serpent Gloves" }, { false, "Savage Trodders" }, { false, "Footpads of the Fang" },
    { false, "Feral Buckler" } } },
  { boss = "Deviate Faerie Dragon", zone = "Wailing Caverns", drops = {
    { false, "Firebelcher" }, { false, "Feyscale Cloak" } } },
}

-- Classic raids not yet open on WoW Forever (Dec 2026: Barrow Deeps, Hyjal Summit, and Onyxia's Lair are live;
-- Molten Core opens Summer 2027, followed by BWL, ZG, AQ, and Naxx). In the Quick Pick after every live drop.
local UNRELEASED_ZONES = { moltencore = true, ahnqiraj = true, naxxramas = true }
local UNRELEASED_BOSSES = { nefarian = true, chromaggus = true, vaelastrasz = true, hakkar = true, mandokir = true }
local UNRELEASED_PLACES = { ["Molten Core"] = true, ["Blackwing Lair"] = true, ["Zul'Gurub"] = true,
  ["Ruins of Ahn'Qiraj"] = true, ["Temple of Ahn'Qiraj"] = true, ["Naxxramas"] = true }

-- The RpZoneLines.lua key of each place in the boss databases that has one of its own (that file loads after this
-- one). Places it only knows as a shared key ("dungeon", "haunted", "desert" ...) stay nil, so a Barrow Deeps drop is
-- never wished for as if it were in some other dungeon.
local PLACE_KEYS = {
  ["Scholomance"] = "scholomance", ["Stratholme"] = "stratholme", ["Scarlet Monastery"] = "scarlet",
  ["Blackrock Depths"] = "blackrock", ["Lower Blackrock Spire"] = "blackrock", ["Upper Blackrock Spire"] = "blackrock",
  ["Molten Core"] = "moltencore", ["Onyxia's Lair"] = "dragonlair", ["Blackwing Lair"] = "dragonlair",
  ["Zul'Gurub"] = "trolltemple", ["Ruins of Ahn'Qiraj"] = "ahnqiraj", ["Temple of Ahn'Qiraj"] = "ahnqiraj",
  ["Naxxramas"] = "naxxramas", ["Dire Maul"] = "diremaul", ["Zul'Farrak"] = "zulfarrak", ["Uldaman"] = "uldaman",
  ["Maraudon"] = "maraudon", ["Sunken Temple"] = "sunkentemple", ["Shadowfang Keep"] = "shadowfang",
  ["The Deadmines"] = "deadmines", ["Wailing Caverns"] = "wailing", ["Blackfathom Deeps"] = "blackfathom",
  ["Razorfen Downs"] = "razorfendowns", ["Riverglades"] = "riverglades", ["Mulgore"] = "mulgore",
  ["Elwynn Forest"] = "elwynn", ["Westfall"] = "westfall", ["Azshara"] = "azshara", ["Arathi Highlands"] = "arathi",
}

-- CL.CATALOG: itemID and lowercase name -> entry { itemID or nil, name, bossKey, bossLabel, zoneKey, zone, quality or
-- nil, unreleased, curated, search }. CL.CATALOG_LIST: each entry once, in browsing order.
CL.CATALOG = {}
CL.CATALOG_LIST = {}
CL.catalogRev = 0 -- goes up with every change, so the Quick Pick knows to filter again

-- Adds a drop, or folds it into the one already there by itemID or by name (first in wins; it only gains what it was
-- missing, and is found under every boss and place that drops it).
local function addDrop(d)
  local key = normKey(d.name)
  if key == "" then return nil end
  local e = (d.itemID and CL.CATALOG[d.itemID]) or CL.CATALOG[key]
  if e then
    e.itemID = e.itemID or d.itemID
    e.quality = e.quality or d.quality
    e.zone = e.zone or d.zone
    if not e.bossLabel then e.bossLabel, e.bossKey, e.zoneKey = d.bossLabel, d.bossKey, d.zoneKey end
    if not d.unreleased then e.unreleased = false end
  else
    e = d
    e.key, e.search = key, ""
    CL.CATALOG_LIST[#CL.CATALOG_LIST + 1] = e
  end
  if d.itemID and not CL.CATALOG[d.itemID] then CL.CATALOG[d.itemID] = e end
  if not CL.CATALOG[key] then CL.CATALOG[key] = e end
  for _, text in ipairs({ d.bossLabel or "", d.zone or CL.ZONE_LABELS[d.zoneKey or ""] or "" }) do
    text = normKey(text)
    if text ~= "" and not e.search:find("\n" .. text .. "\n", 1, true) then
      e.search = (e.search == "" and "\n" or e.search) .. text .. "\n"
    end
  end
  CL.catalogRev = CL.catalogRev + 1
  return e
end

for _, row in ipairs(RAW_CATALOG) do
  addDrop({
    itemID = row[1],
    name = row[2],
    bossKey = row[3],
    zoneKey = row[4],
    bossLabel = row[5],
    quality = row[6] or 4,
    zone = row[7],
    unreleased = (UNRELEASED_ZONES[row[4]] or UNRELEASED_BOSSES[row[3]]) and true or false,
    curated = true,
  })
end

local function bossKeyOf(label)
  local EL = type(ns) == "table" and ns.RpEnemyLore
  local key = type(EL) == "table" and safeCall(EL.matchBoss, label) or nil
  return type(key) == "string" and key or nil
end

-- Every drop in RpBossLootDB.lua and RpForeverBossDB.lua, plus EXTRA_DROPS: Forever's raids, its dungeons, Classic's
-- dungeons, the open world, then raids that aren't open yet; by place and boss within each.
do
  local CATEGORY = { forever_raid = 1, forever_dungeon = 2, open_world = 4 }
  local bosses, seen = {}, {}
  local function addBoss(key, b)
    if type(b) ~= "table" or type(b.drops) ~= "table" or type(b.name) ~= "string" or seen[b] then return end
    seen[b] = true
    local place = type(b.zone) == "string" and b.zone or ""
    local later = UNRELEASED_PLACES[place] == true
    bosses[#bosses + 1] = { key = key, name = b.name, zone = place, later = later, drops = b.drops,
      order = later and 5 or CATEGORY[b.category or ""] or 3 }
  end
  -- RpForeverBossDB.lua puts its bosses in RpBossLootDB's table as it loads: "seen" keeps each to one
  for _, db in ipairs({ type(ns) == "table" and ns.RpBossLootDB or false, type(ns) == "table" and ns.RpForeverBossDB or false }) do
    if type(db) == "table" and type(db.BOSSES) == "table" then
      for key, b in pairs(db.BOSSES) do addBoss(key, b) end
    end
  end
  for _, b in ipairs(EXTRA_DROPS) do
    local drops = {}
    for i, d in ipairs(b.drops) do drops[i] = { id = d[1] or nil, name = d[2], quality = d[3] } end
    addBoss(bossKeyOf(b.boss), { name = b.boss, zone = b.zone, drops = drops })
  end
  table.sort(bosses, function(a, b)
    if a.order ~= b.order then return a.order < b.order end
    if a.zone ~= b.zone then return a.zone < b.zone end
    return a.name < b.name
  end)
  for _, b in ipairs(bosses) do
    for _, d in ipairs(b.drops) do
      if type(d) == "table" and type(d.name) == "string" then
        addDrop({ itemID = tonumber(d.id), name = d.name, bossKey = b.key, bossLabel = b.name, quality = d.quality,
          zone = b.zone ~= "" and b.zone or nil, zoneKey = PLACE_KEYS[b.zone], unreleased = b.later })
      end
    end
  end
end

function CL.lookupCatalog(idOrName)
  if isSecret(idOrName) or idOrName == nil then return nil end
  local numId = tonumber(idOrName)
  if numId and CL.CATALOG[numId] then return CL.CATALOG[numId] end
  if type(idOrName) == "string" then
    local linkId, linkName = extractLinkInfo(idOrName)
    if linkId and CL.CATALOG[linkId] then return CL.CATALOG[linkId] end
    local k = normKey(linkName or stripColors(idOrName))
    if k ~= "" and CL.CATALOG[k] then return CL.CATALOG[k] end
  end
  return nil
end

-- ============================================ THE GAME'S ENCOUNTER JOURNAL ==
-- Where the client has one, its loot joins the catalog: read while the Chase Loot window is open, one instance a
-- moment, never at login or in a fight. The journal has one selection for the whole game (tier, instance, boss, loot
-- filters), so every read puts it back before returning, and nothing is read while the player has the journal open.

CL.EJ_GAP = 0.03 -- seconds between instances
local EJ_MAX = 60 -- instances in one tier's list, at most
local EJ_TRIES = 3 -- reads of an instance whose items the game was still loading
local journal = { left = nil, running = false }
CL.journal = journal

local function ejNumber(v)
  if isSecret(v) or type(v) ~= "number" then return nil end
  return v
end

local function ejText(v)
  if isSecret(v) or type(v) ~= "string" or trim(v) == "" then return nil end
  return trim(v)
end

local function ejReady()
  if type(EJ_SelectInstance) ~= "function" or type(EJ_GetNumLoot) ~= "function" or type(EJ_GetInstanceByIndex) ~= "function" then
    return false
  end
  return (type(C_EncounterJournal) == "table" and type(C_EncounterJournal.GetLootInfoByIndex) == "function")
    or type(EJ_GetLootInfoByIndex) == "function"
end

local function ejBusy()
  local fight = safeCall(InCombatLockdown)
  if isSecret(fight) or fight then return true end
  local f = EncounterJournal
  if type(f) ~= "table" then return false end
  local shown = safeCall(f.IsShown, f)
  return (isSecret(shown) or shown) and true or false
end

-- Runs fn with the journal's selection free to change, then puts it back as it was.
local function ejBorrow(fn)
  local C = type(C_EncounterJournal) == "table" and C_EncounterJournal or {}
  local tier = ejNumber(safeCall(EJ_GetCurrentTier))
  local class, spec = safeCall(EJ_GetLootFilter)
  class, spec = ejNumber(class), ejNumber(spec)
  local slot = ejNumber(safeCall(C.GetSlotFilter))
  local f = type(EncounterJournal) == "table" and EncounterJournal or {}
  local instance, encounter = ejNumber(f.instanceID), ejNumber(f.encounterID)
  if class and class ~= 0 then safeCall(EJ_ResetLootFilter) end
  if slot then safeCall(C.ResetSlotFilter) end
  local ok, result = pcall(fn)
  if class and class ~= 0 then safeCall(EJ_SetLootFilter, class, spec or 0) end
  if slot then safeCall(C.SetSlotFilter, slot) end
  if tier then safeCall(EJ_SelectTier, tier) end
  if instance then
    safeCall(EJ_SelectInstance, instance)
    if encounter then safeCall(EJ_SelectEncounter, encounter) end
  end
  return ok and result or nil
end

-- Every dungeon and raid in the journal: { { id, name, tier, tries } ... }.
local function ejInstances()
  local out, seen = {}, {}
  local tiers = ejNumber(safeCall(EJ_GetNumTiers)) or 0
  for tier = 1, max(1, tiers) do
    if tiers > 0 then safeCall(EJ_SelectTier, tier) end
    for _, raid in ipairs({ false, true }) do
      for i = 1, EJ_MAX do
        local id, name = safeCall(EJ_GetInstanceByIndex, i, raid)
        id = ejNumber(id)
        if not id then break end
        if not seen[id] then
          seen[id] = true
          out[#out + 1] = { id = id, name = ejText(name), tier = tiers > 0 and tier or nil, tries = 0 }
        end
      end
    end
  end
  return out
end

-- One instance's loot into the catalog. True when the game had every item's name.
local function ejRead(inst)
  if inst.tier then safeCall(EJ_SelectTier, inst.tier) end
  safeCall(EJ_SelectInstance, inst.id)
  local byTable = type(C_EncounterJournal) == "table" and C_EncounterJournal.GetLootInfoByIndex
  local whole = true
  for i = 1, ejNumber(safeCall(EJ_GetNumLoot)) or 0 do
    local info, boss, name = safeCall(byTable or EJ_GetLootInfoByIndex, i)
    local id = info
    if type(info) == "table" then id, boss, name = info.itemID, info.encounterID, info.name end
    id, boss, name = ejNumber(id), ejNumber(boss), ejText(name)
    if id and name then
      local label = boss and ejText((safeCall(EJ_GetEncounterInfo, boss))) or nil
      addDrop({ itemID = id, name = name, bossLabel = label, bossKey = label and bossKeyOf(label) or nil, zone = inst.name,
        zoneKey = PLACE_KEYS[inst.name or ""], unreleased = UNRELEASED_PLACES[inst.name or ""] == true, journal = true })
    else
      whole = false
    end
  end
  return whole
end

local function journalStep()
  journal.running = false
  local u = CL.ui
  if not (u and u.frame and u.frame:IsShown()) or ejBusy() then return end -- picked up when the window next opens
  local was = CL.catalogRev
  if not journal.left then
    journal.left = ejBorrow(ejInstances) or {}
  else
    local inst = table.remove(journal.left, 1)
    if inst then
      inst.tries = inst.tries + 1
      if not ejBorrow(function() return ejRead(inst) end) and inst.tries < EJ_TRIES then
        journal.again = journal.again or {}
        journal.again[#journal.again + 1] = inst
      end
    end
  end
  if CL.catalogRev ~= was then CL.drawUI() end
  if #journal.left > 0 then
    CL.readJournal()
  elseif journal.again then
    journal.left, journal.again = journal.again, nil -- their items load meanwhile: read at the next open
  end
end

-- Carries on reading the journal while there's any left to read. Called each time the window opens.
function CL.readJournal()
  if journal.running or (journal.left and #journal.left == 0) then return false end
  if not ejReady() or ejBusy() then return false end
  if type(C_Timer) ~= "table" or type(C_Timer.After) ~= "function" then return false end
  journal.running = pcall(C_Timer.After, CL.EJ_GAP, journalStep)
  return journal.running
end

-- =================================================== LIVE LINK RESOLUTION ==

local function liveItemInfo(idOrName)
  if isSecret(idOrName) or idOrName == nil then return nil, nil, nil, nil end
  local fn = (type(C_Item) == "table" and type(C_Item.GetItemInfo) == "function" and C_Item.GetItemInfo)
    or (type(GetItemInfo) == "function" and GetItemInfo)
  if not fn then return nil, nil, nil, nil end
  local name, link, quality, _, _, _, _, _, _, icon = safeCall(fn, idOrName)
  if isSecret(name) or type(name) ~= "string" or name == "" then name = nil end
  if not isValidItemLink(link) then link = nil end
  if isSecret(quality) or type(quality) ~= "number" then quality = nil end
  if isSecret(icon) or (type(icon) ~= "number" and type(icon) ~= "string") then icon = nil end
  return name, link, quality, icon
end

-- The game's own item of exactly this name (it answers for items it has met this session), else nil: never a
-- near miss. Returns name, link, quality, icon.
local function liveItemNamed(name)
  local key = normKey(name)
  if key == "" then return nil end
  local liveName, link, quality, icon = liveItemInfo(trim(name))
  if not liveName or normKey(liveName) ~= key then return nil end
  return liveName, link, quality, icon
end

-- A worn item, else one in the bags, of exactly this name: its itemID, name and link.
local function ownedItemNamed(name)
  local key = normKey(name)
  if key == "" then return nil end
  local function match(link)
    local id, linkName, raw = extractLinkInfo(link)
    if id and normKey(linkName) == key then return id, linkName, raw end
  end
  for slot = 1, 19 do
    local id, linkName, raw = match(safeCall(GetInventoryItemLink, "player", slot))
    if id then return id, linkName, raw end
  end
  local C = type(C_Container) == "table" and C_Container or {}
  local slots, getLink = C.GetContainerNumSlots or GetContainerNumSlots, C.GetContainerItemLink or GetContainerItemLink
  for bag = 0, 5 do
    local n = safeCall(slots, bag)
    if not isSecret(n) and type(n) == "number" then
      for slot = 1, n do
        local id, linkName, raw = match(safeCall(getLink, bag, slot))
        if id then return id, linkName, raw end
      end
    end
  end
  return nil
end

function CL.itemIcon(entry)
  local id = type(entry) == "table" and tonumber(entry.itemID) or tonumber(entry)
  if type(entry) == "table" and not id then
    local _, _, _, ic = liveItemNamed(entry.name)
    if ic then return ic end
  end
  if id then
    local getById = type(C_Item) == "table" and type(C_Item.GetItemIconByID) == "function" and C_Item.GetItemIconByID
    if getById then
      local ic = safeCall(getById, id)
      if not isSecret(ic) and (type(ic) == "number" or (type(ic) == "string" and ic ~= "")) then return ic end
    end
    local getInst = (type(C_Item) == "table" and type(C_Item.GetItemInfoInstant) == "function" and C_Item.GetItemInfoInstant)
      or (type(GetItemInfoInstant) == "function" and GetItemInfoInstant)
    if getInst then
      local _, _, _, _, ic = safeCall(getInst, id)
      if not isSecret(ic) and (type(ic) == "number" or (type(ic) == "string" and ic ~= "")) then return ic end
    end
    local _, _, _, ic = liveItemInfo(id)
    if ic then return ic end
  end
  return "Interface\\Icons\\INV_Misc_QuestionMark"
end

function CL.plainName(entry)
  local name
  if type(entry) == "table" then
    name = trim(entry.name)
    if name == "" and entry.link then
      local _, lName = extractLinkInfo(entry.link)
      name = trim(lName)
    end
    if name == "" and entry.itemID then
      local cat = CL.CATALOG[tonumber(entry.itemID)]
      if cat then name = cat.name end
    end
  elseif type(entry) == "string" then
    name = stripColors(entry)
  end
  if not name or name == "" then name = "that drop" end
  return "[" .. name .. "]"
end

-- Resolves the best chat representation of a chase item:
--   1. Live C_Item.GetItemInfo / GetItemInfo hyperlink (real clickable WoW item link), by exact name with no itemID
--   2. Stored entry.link when it is a valid |Hitem:...|h[...]|h hyperlink
--   3. Plain "[Item Name]" fallback
function CL.resolveLink(entry)
  if type(entry) ~= "table" then return CL.plainName(entry) end
  local id = tonumber(entry.itemID)
  if id then
    local _, liveLink = liveItemInfo(id)
    if isValidItemLink(liveLink) then return liveLink end
  end
  if isValidItemLink(entry.link) then return entry.link end
  if not id then
    local _, liveLink = liveItemNamed(entry.name)
    if liveLink then return liveLink end
  end
  return CL.plainName(entry)
end

-- ============================================== BUILT-IN CHASE LIST STORAGE ==

function CL.charStore(charDB)
  local c = charDB
  if type(c) ~= "table" then
    if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
    c = FantasyForceCharDB
  end
  if type(c.rpChase) ~= "table" then
    c.rpChase = { items = {}, useOneForAll = true }
  end
  local st = c.rpChase
  if type(st.items) ~= "table" then st.items = {} end
  if st.useOneForAll == nil then st.useOneForAll = true end
  return st
end

function CL.manualItems(charDB)
  return CL.charStore(charDB).items
end

function CL.isOneForAllEnabled(charDB)
  return CL.charStore(charDB).useOneForAll ~= false
end

function CL.setUseOneForAll(enabled, charDB)
  local st = CL.charStore(charDB)
  st.useOneForAll = enabled and true or false
  return st.useOneForAll
end

-- Does the catalog's itemID go with the name it's under? Only a loaded English item can say no.
local function idFitsName(id, name)
  local locale = safeCall(GetLocale)
  if type(locale) == "string" and locale:sub(1, 2) ~= "en" then return true end
  local liveName = liveItemInfo(id)
  if not liveName then return true end
  local live = normKey(liveName)
  return normKey(name):sub(1, #live) == live -- "Bindings of the Windseeker (Right)" is the game's "Bindings of ..."
end

-- What was given (a link, itemID, name, or an item table) as a chase entry. In order: the link's own item, the
-- itemID, then an item of exactly this name from the catalog, from what's worn or in the bags (opts.owned: a scan, so
-- only for the player adding something), and from the game. A name nothing knows is kept as typed, with no itemID.
-- Returns the entry, why not, and whether the item was recognised.
local function buildEntry(rawInput, opts)
  opts = type(opts) == "table" and opts or {}
  local itemID, link, name
  if type(rawInput) == "table" then
    itemID = tonumber(rawInput.itemID or rawInput.id or rawInput.itemId or rawInput.item)
    if isValidItemLink(rawInput.link) then
      local lid, lname, rawLink = extractLinkInfo(rawInput.link)
      itemID = itemID or lid
      name = name or lname
      link = rawLink
    end
    if type(rawInput.name) == "string" and not isSecret(rawInput.name) and trim(rawInput.name) ~= "" then
      name = trim(rawInput.name)
    end
  elseif type(rawInput) == "number" then
    itemID = floor(rawInput)
  elseif type(rawInput) == "string" then
    local s = trim(rawInput)
    if s == "" then return nil, "Provide an item link, item ID, or item name." end
    if isValidItemLink(s) then
      itemID, name, link = extractLinkInfo(s)
    elseif s:match("^%d+$") then
      itemID = tonumber(s)
    elseif s:match("|Hitem:%d+") or s:match("^item:%d+") then
      itemID = tonumber(s:match("item:(%d+)")) -- a link cut short, or a bare item string
    else
      local cleaned = stripColors(s)
      if cleaned == "" then return nil, "Provide an item link, item ID, or item name." end
      name = cleaned
    end
  else
    return nil, "Provide an item link, item ID, or item name."
  end

  local cat = CL.lookupCatalog(itemID) or CL.lookupCatalog(name)
  if cat then
    if not name or normKey(name) == cat.key then name = cat.name end -- its own capitals, however it was typed
    if not itemID and cat.itemID and idFitsName(cat.itemID, cat.name) then itemID = cat.itemID end
  end

  if not itemID and name and name ~= "" then
    local ownId, ownName, ownLink
    if opts.owned then ownId, ownName, ownLink = ownedItemNamed(name) end
    if not ownId then
      local liveName, liveLink = liveItemNamed(name)
      ownId, ownName, ownLink = extractLinkInfo(liveLink)
      ownName = liveName or ownName
    end
    if ownId then
      itemID, name, link = ownId, ownName or name, link or ownLink
      if not cat then cat = CL.CATALOG[itemID] end
    end
  end

  if itemID then
    local liveName, liveLink = liveItemInfo(itemID)
    if liveName and (not name or name == "") then name = liveName end
    if isValidItemLink(liveLink) and not isValidItemLink(link) then link = liveLink end
    if not name or name == "" then name = "Item #" .. tostring(itemID) end
  end

  if not name or name == "" then
    return nil, "Could not identify that item."
  end

  return {
    itemID = itemID,
    link = isValidItemLink(link) and link or nil,
    name = name,
    bossKey = opts.bossKey or (cat and cat.bossKey) or nil,
    zoneKey = opts.zoneKey or (cat and cat.zoneKey) or nil,
    bossLabel = opts.bossLabel or (cat and cat.bossLabel) or nil,
    zone = opts.zone or (cat and cat.zone) or nil,
  }, nil, (cat or itemID) and true or false
end

-- The catalog's drops with a word starting with this text (each once, in browsing order).
local function partialMatches(text)
  local q, out = normKey(text), {}
  if #q < 4 then return out end
  for _, e in ipairs(CL.CATALOG_LIST) do
    if e.key:sub(1, #q) == q or e.key:find(" " .. q, 1, true) then out[#out + 1] = e end
  end
  return out
end

local ENTRY_FIELDS = { "itemID", "bossKey", "zoneKey", "bossLabel", "zone" }

-- Adds an item by link, itemID or name. Part of a name adds the one drop it can only be; when it could be several,
-- opts.pick (the player is there to choose) adds nothing and returns them, else it's kept as typed, as is any name
-- nothing knows. A name in [brackets] is taken whole, never as part of another.
-- Returns the entry (nil: why not), the reason, whether it was there already, and the drops it could be (one: added).
function CL.addItem(rawInput, charDB, opts)
  local how = {}
  for k, v in pairs(type(opts) == "table" and opts or {}) do how[k] = v end
  how.owned = true
  local entry, err, known = buildEntry(rawInput, how)
  if not entry then return nil, err end
  local near
  if not known and type(rawInput) == "string" and not trim(rawInput):match("^%[.*%]$") then
    near = partialMatches(entry.name)
    if #near == 1 then
      entry = buildEntry(near[1].name, how)
    elseif #near > 1 and how.pick then
      return nil, "Several drops match \"" .. entry.name .. "\".", false, near
    else
      near = nil
    end
  end
  if entry.itemID and not entry.link and type(C_Item) == "table" then
    safeCall(C_Item.RequestLoadItemDataByID, entry.itemID) -- its link is ready by the time a line needs it
  end
  local items = CL.manualItems(charDB)
  local keyName = normKey(entry.name)
  for _, existing in ipairs(items) do
    local same
    if entry.itemID and existing.itemID then
      same = tonumber(existing.itemID) == tonumber(entry.itemID)
    else
      same = keyName ~= "" and normKey(existing.name) == keyName
    end
    if same then
      if isValidItemLink(entry.link) then existing.link = entry.link end
      for _, k in ipairs(ENTRY_FIELDS) do
        if existing[k] == nil then existing[k] = entry[k] end
      end
      return existing, nil, true, near
    end
  end
  items[#items + 1] = entry
  return entry, nil, false, near
end

function CL.removeItem(query, charDB)
  local items = CL.manualItems(charDB)
  if #items == 0 then return nil, "Your chase list is empty." end
  local idx = tonumber(query)
  if idx and floor(idx) == idx and idx >= 1 and idx <= #items then
    return table.remove(items, idx), nil
  end
  local linkId, linkName = extractLinkInfo(tostring(query or ""))
  local qNum = linkId or tonumber(tostring(query or ""):match("^%s*(%d+)%s*$"))
  local qLow = normKey(linkName or stripColors(tostring(query or "")))
  for i, it in ipairs(items) do
    if qNum and it.itemID and tonumber(it.itemID) == qNum then
      return table.remove(items, i), nil
    end
    if qLow ~= "" and normKey(it.name) == qLow then
      return table.remove(items, i), nil
    end
  end
  if qLow ~= "" then
    for i, it in ipairs(items) do
      if normKey(it.name):find(qLow, 1, true) then
        return table.remove(items, i), nil
      end
    end
  end
  return nil, "No matching manual chase item found."
end

function CL.clearManual(charDB)
  local st = CL.charStore(charDB)
  local count = #st.items
  st.items = {}
  return count
end

-- ======================================== OPTIONAL READ-ONLY ONEFORALL BRIDGE ==

local OFA_GLOBALS = { "OneForAllDB", "OneForAllCharDB", "OneForAll_DB", "OneForAll" }
local OFA_TARGET_KEYS = {
  wishlist = true, wishlists = true, wish = true,
  chase = true, chaselist = true,
  favorites = true, favourites = true, favoriteitems = true, favouriteitems = true,
  tracked = true, trackeditems = true,
  gearplanner = true, gearplan = true,
  bis = true, bislist = true, wanted = true,
  items = true, sets = true, lists = true,
}
local OFA_MIN_ITEM_ID = 100
local OFA_MAX_ITEM_ID = 500000
local OFA_MAX_DEPTH = 6
local OFA_MAX_NODES = 400
local OFA_MAX_ITEMS = 60

local function currentPlayerKeys()
  local rawName = safeCall(UnitName, "player")
  local name = (not isSecret(rawName) and type(rawName) == "string" and trim(rawName) ~= "") and trim(rawName) or nil
  local rawRealm = safeCall(GetRealmName)
  local realm = (not isSecret(rawRealm) and type(rawRealm) == "string" and trim(rawRealm) ~= "") and trim(rawRealm) or nil
  local keys = {}
  if name and realm then
    keys[strlower(name .. " - " .. realm)] = true
    keys[strlower(name .. "-" .. realm)] = true
  end
  if name then keys[strlower(name)] = true end
  return name, realm, keys
end

local function isValidItemID(v)
  if isSecret(v) or type(v) ~= "number" then return false end
  return floor(v) == v and v >= OFA_MIN_ITEM_ID and v <= OFA_MAX_ITEM_ID
end

-- Safely inspects read-only OneForAll globals when useOneForAll ~= false.
-- Never mutates any OneForAll table; bounded depth/node/item limits; cycle-safe and secret-safe.
function CL.readOneForAll(charDB)
  if not CL.isOneForAllEnabled(charDB) then return {} end
  local G = _G
  if type(G) ~= "table" then return {} end

  local playerName, playerRealm, playerKeys = currentPlayerKeys()
  local playerLow = playerName and strlower(playerName) or nil
  local realmLow = playerRealm and strlower(playerRealm) or nil

  local out = {}
  local seenId, seenName = {}, {}
  local visited = {}
  local nodes = 0

  local function recordRaw(raw)
    if #out >= OFA_MAX_ITEMS then return end
    if isSecret(raw) or raw == nil then return end
    local entry = buildEntry(raw)
    if not entry then return end
    if entry.itemID and seenId[entry.itemID] then return end
    local nk = normKey(entry.name)
    if nk ~= "" and seenName[nk] then return end
    entry.source = "oneforall"
    if entry.itemID then seenId[entry.itemID] = true end
    if nk ~= "" then seenName[nk] = true end
    out[#out + 1] = entry
  end

  local function matchCharKey(k)
    if isSecret(k) or type(k) ~= "string" then return false end
    local kl = strlower(trim(k))
    if playerKeys[kl] then return true end
    if playerLow and realmLow then
      return kl:find(playerLow, 1, true) ~= nil and kl:find(realmLow, 1, true) ~= nil
    end
    if playerLow then
      return kl == playerLow or kl:find("^" .. playerLow .. "%s*%-") ~= nil
    end
    return false
  end

  local function scanItemContainer(tbl, depth)
    if depth > OFA_MAX_DEPTH or nodes >= OFA_MAX_NODES or #out >= OFA_MAX_ITEMS then return end
    if isSecret(tbl) or type(tbl) ~= "table" or visited[tbl] then return end
    visited[tbl] = true
    nodes = nodes + 1

    -- Direct item object shape ({ itemID = 13937 } / { id = 13937 } / { link = "|Hitem:..." })
    local okObj, directId, directLink = pcall(function()
      return tbl.itemID or tbl.itemId or tbl.id or tbl.item, tbl.link or tbl.itemLink
    end)
    if okObj then
      if isValidItemLink(directLink) then
        recordRaw({ itemID = isValidItemID(directId) and directId or nil, link = directLink, name = tbl.name })
      elseif isValidItemID(directId) then
        recordRaw({ itemID = directId, name = tbl.name })
      end
    end

    local okPairs, iter, state, k = pcall(pairs, tbl)
    if not okPairs then return end
    while true do
      local okNext, nk, nv = pcall(iter, state, k)
      if not okNext or nk == nil then break end
      k = nk
      if nodes >= OFA_MAX_NODES or #out >= OFA_MAX_ITEMS then break end
      if not isSecret(nk) and not isSecret(nv) then
        local tKey = type(nk)
        local tVal = type(nv)
        if tKey == "number" and isValidItemID(nk) and (nv == true or tVal == "table" or tVal == "number" or tVal == "string") then
          if tVal == "table" then
            recordRaw({ itemID = nk, link = nv.link, name = nv.name })
          elseif tVal == "string" and isValidItemLink(nv) then
            recordRaw(nv)
          else
            recordRaw(nk)
          end
        elseif tKey == "string" and nk:match("^%d+$") and isValidItemID(tonumber(nk)) and (nv == true or tVal == "table") then
          recordRaw(tonumber(nk))
        elseif tVal == "number" and isValidItemID(nv) then
          local kLow = tKey == "string" and strlower(nk) or ""
          if kLow ~= "updatedat" and kLow ~= "timestamp" and kLow ~= "version" and kLow ~= "count" and kLow ~= "slot" then
            recordRaw(nv)
          end
        elseif tVal == "string" and isValidItemLink(nv) then
          recordRaw(nv)
        elseif tVal == "table" then
          scanItemContainer(nv, depth + 1)
        end
      end
    end
  end

  local function scanScope(tbl, depth)
    if depth > OFA_MAX_DEPTH or nodes >= OFA_MAX_NODES or #out >= OFA_MAX_ITEMS then return end
    if isSecret(tbl) or type(tbl) ~= "table" or visited[tbl] then return end
    visited[tbl] = true
    nodes = nodes + 1

    -- Resolve AceDB active profile key when present
    local activeProfile
    local okPK, pk = pcall(function() return tbl.profileKeys end)
    if okPK and type(pk) == "table" and not isSecret(pk) then
      local okIter, iter, st, k = pcall(pairs, pk)
      if okIter then
        while true do
          local okN, nk, nv = pcall(iter, st, k)
          if not okN or nk == nil then break end
          k = nk
          if matchCharKey(nk) and type(nv) == "string" and not isSecret(nv) then
            activeProfile = nv
            break
          end
        end
      end
    end

    local okPairs, iter, state, k = pcall(pairs, tbl)
    if not okPairs then return end
    while true do
      local okNext, nk, nv = pcall(iter, state, k)
      if not okNext or nk == nil then break end
      k = nk
      if nodes >= OFA_MAX_NODES or #out >= OFA_MAX_ITEMS then break end
      if not isSecret(nk) and not isSecret(nv) and type(nk) == "string" and type(nv) == "table" then
        local kl = strlower(nk)
        if OFA_TARGET_KEYS[kl] then
          scanItemContainer(nv, depth + 1)
        elseif kl == "profiles" then
          local chosen = activeProfile or "Default"
          local okP, profTbl = pcall(function() return nv[chosen] end)
          if okP and type(profTbl) == "table" and not isSecret(profTbl) then
            scanScope(profTbl, depth + 1)
          end
        elseif kl == "char" or kl == "characters" then
          local okC, ci, cs, ck = pcall(pairs, nv)
          if okC then
            while true do
              local okCN, cnk, cnv = pcall(ci, cs, ck)
              if not okCN or cnk == nil then break end
              ck = cnk
              if matchCharKey(cnk) and type(cnv) == "table" and not isSecret(cnv) then
                scanScope(cnv, depth + 1)
              end
            end
          end
        elseif kl == "global" or kl == "db" or kl == "data" then
          scanScope(nv, depth + 1)
        elseif realmLow and kl == realmLow then
          -- Realm-keyed table (db[realm][charName])
          local okR, ri, rs, rk = pcall(pairs, nv)
          if okR then
            while true do
              local okRN, rnk, rnv = pcall(ri, rs, rk)
              if not okRN or rnk == nil then break end
              rk = rnk
              if matchCharKey(rnk) and type(rnv) == "table" and not isSecret(rnv) then
                scanScope(rnv, depth + 1)
              end
            end
          end
        elseif matchCharKey(nk) then
          scanScope(nv, depth + 1)
        end
      end
    end
  end

  for _, gName in ipairs(OFA_GLOBALS) do
    local okG, root = pcall(function() return G[gName] end)
    if okG and type(root) == "table" and not isSecret(root) then
      scanScope(root, 1)
    end
  end
  return out
end

-- Combined deduplicated list of manual + OneForAll chase items (manual wins on duplicates; zero table mutation).
function CL.activeItems(charDB)
  local out = {}
  local seenId, seenName = {}, {}

  for i, it in ipairs(CL.manualItems(charDB)) do
    if type(it) == "table" then
      local copy = {
        itemID = it.itemID,
        link = it.link,
        name = it.name,
        bossKey = it.bossKey,
        zoneKey = it.zoneKey,
        bossLabel = it.bossLabel,
        zone = it.zone,
        source = "manual",
        manualIndex = i,
      }
      if not copy.bossLabel or not copy.zone then -- saved before the catalog knew its boss or exact place
        local cat = CL.lookupCatalog(copy.itemID) or CL.lookupCatalog(copy.name)
        for _, k in ipairs(cat and ENTRY_FIELDS or {}) do
          if copy[k] == nil and (k ~= "itemID" or not cat.itemID or idFitsName(cat.itemID, cat.name)) then copy[k] = cat[k] end
        end
      end
      if copy.itemID then seenId[tonumber(copy.itemID)] = true end
      local nk = normKey(copy.name)
      if nk ~= "" then seenName[nk] = true end
      out[#out + 1] = copy
    end
  end

  for _, it in ipairs(CL.readOneForAll(charDB)) do
    local id = it.itemID and tonumber(it.itemID) or nil
    local nk = normKey(it.name)
    if not (id and seenId[id]) and not (nk ~= "" and seenName[nk]) then
      if id then seenId[id] = true end
      if nk ~= "" then seenName[nk] = true end
      out[#out + 1] = it
    end
  end

  return out
end

-- ============================================= 13-VOICE CHASE RP LINE POOLS ==
-- Every line contains {item}; combo emotes always keep {item} inside the quoted speech so /say keeps clickable links.
-- Pure 7-bit ASCII, strictly gender-neutral, valid R.ANIMS tokens only, concise prose for <= 253B with full links.

CL.LINES = {
  boss = {
    honorable = {
      { "say", "Stand fast, allies - {boss} holds {item}, and tonight we claim it with honor!", "SALUTE" },
      { "say", "Long have I marched toward {boss} in pursuit of {item}. Let justice decide the loot!", "POINT" },
      { "emote", "raises steel toward {boss}. \"Yield {item} at last, and let our oath be answered!\"", "SALUTE" },
      { "say", "By courage and clean steel, may {boss} finally surrender {item} to our banner!", "CHEER" },
    },
    boisterous = {
      { "say", "HA! Hey {boss}, empty those pockets - I came all this way for {item}!", "ROAR" },
      { "say", "Drop {item} right now, {boss}, and maybe we will go easy on the hammering!", "LAUGH" },
      { "emote", "grins wide and points straight at {boss}. \"Tonight is the night {item} comes home!\"", "POINT" },
      { "say", "Make room in the bags - {boss} is finally coughing up {item} on this pull!", "CHEER" },
    },
    mystic = {
      { "say", "The threads of fate converge on {boss} - I sense {item} drawing near at last.", "NOD" },
      { "say", "Many runs have led to {boss}. May the omens unlock {item} from this vault.", "BOW" },
      { "emote", "gazes intently at {boss}. \"The arcane resonance of {item} hums right in front of us.\"", "POINT" },
      { "say", "Time to test destiny against {boss} and pry {item} free from the dark.", "NOD" },
    },
    spiritual = {
      { "say", "May {spirits} guide our strike against {boss} and bless us with {item} at last.", "BOW" },
      { "say", "With humble hearts we face {boss} - let {spirits} favor the drop of {item} tonight.", "NOD" },
      { "emote", "whispers a quiet blessing facing {boss}. \"May {spirits} deliver {item} into worthy hands.\"", "BOW" },
      { "say", "Patience and faith brought us to {boss}; may {item} be {spirits}' gift today.", "CHEER" },
    },
    cunning = {
      { "say", "Keep the pull clean on {boss} - I am not leaving without {item} in the loot window.", "POINT" },
      { "say", "Long odds or not, {boss} owes me {item} after all the repair bills.", "CHUCKLE" },
      { "emote", "eyes {boss} like a ledger coming due. \"Time to collect {item} with interest.\"", "CHUCKLE" },
      { "say", "Zero mistakes on {boss}, team - {item} is the whole reason we packed extra potions.", "NOD" },
    },
    grim = {
      { "say", "Enough waiting. Drop {boss}, pry loose {item}, and end this hunt.", "NOD" },
      { "say", "{boss} has kept {item} locked away long enough. Take it down.", "POINT" },
      { "emote", "grips steel tightly facing {boss}. \"One clean kill, and {item} is finally settled.\"", "NOD" },
      { "say", "No wasted swings on {boss} - we finish the fight and claim {item}.", "ROAR" },
    },
    jovial = {
      { "say", "I have been chasing {item} forever, {pal} - come on {boss}, be nice to us tonight!", "CHEER" },
      { "say", "Hey {boss}, how about we skip the drama and you just hand over {item}?", "LAUGH" },
      { "emote", "rubs both hands together eyeing {boss}. \"Today feels like the lucky {item} run, {pal}!\"", "CHEER" },
      { "say", "Cross your fingers, {pal} - {boss} is sitting right on top of {item}!", "POINT" },
    },
    explorer = {
      { "say", "My trail map ends right at {boss} - time to unearth {item} at last!", "POINT" },
      { "say", "Whole expedition led us to {boss}, {pal} - let us claim {item} tonight!", "CHEER" },
      { "emote", "points eagerly toward {boss}. \"Rare treasure ahead - drop {item} for us!\"", "POINT" },
      { "say", "Every clue pointed straight to {boss}'s vault and {item}!", "SALUTE" },
    },
    refined = {
      { "say", "Do be gracious, {boss}, and relinquish {item} without undue fuss.", "NOD" },
      { "say", "One has traveled far to relieve {boss} of {item} cleanly.", "SALUTE" },
      { "emote", "arches a cool brow at {boss}. \"Surely {item} belongs in finer hands.\"", "BOW" },
      { "say", "Let us conclude business with {boss} and collect {item} with poise.", "NOD" },
    },
    eccentric = {
      { "say", "Ooh! {boss} is hoarding {item} - time to liberate that shiny curiosity!", "CHEER" },
      { "say", "Hey {boss}, drop {item} right now so I can study its sparkle!", "LAUGH" },
      { "emote", "squints delightedly at {boss}. \"My compass says {item} is right there!\"", "POINT" },
      { "say", "Science and loot luck collide on {boss} - cough up {item}!", "CHUCKLE" },
    },
    zealous = {
      { "say", "The righteous claim {item}, and no tyrant like {boss} shall hold it back!", "ROAR" },
      { "say", "Cast down {boss} and seize {item} in blazing triumph!", "SALUTE" },
      { "emote", "points fiercely at {boss}. \"Yield {item} to our banner tonight!\"", "POINT" },
      { "say", "By steel and fire, {boss} surrenders {item} on this pull!", "ROAR" },
    },
    grizzled = {
      { "say", "Drop {boss}, grab {item}, get out. Simple.", "NOD" },
      { "say", "{boss} has sat on {item} long enough. Put it down.", "POINT" },
      { "emote", "checks steel eyeing {boss}. \"Clean kill, then {item} comes home.\"", "NOD" },
      { "say", "Stay tight on {boss}, {pal} - I want {item} in the bag tonight.", "SALUTE" },
    },
    humble = {
      { "say", "Oh, I have hoped to see {item} from {boss} for so long, {pal}!", "BOW" },
      { "say", "Best of luck against {boss}, everyone - maybe {item} will drop kindly!", "CHEER" },
      { "emote", "smiles hopefully toward {boss}. \"Wishing us gentle fortune for {item} today.\"", "BOW" },
      { "say", "Win or lose on {item}, glad to face {boss} beside you, {pal}.", "NOD" },
    },
  },
  wish = {
    honorable = {
      { "say", "May fortune reward our steadfast quest and grant {item} at long last!", "SALUTE" },
      { "say", "I ask only for a fair fight and the bright gleam of {item} when the dust clears.", "NOD" },
      { "emote", "salutes the road ahead. \"May honor and luck bring {item} into our grasp!\"", "SALUTE" },
      { "say", "Keep your resolve high, {pal} - every run brings us one step closer to {item}.", "CHEER" },
    },
    boisterous = {
      { "say", "Come on, lucky dice - let {item} drop so loud the whole raid cheers!", "ROAR" },
      { "say", "I have been hunting {item} for ages - tonight the loot gods owe us a big one!", "LAUGH" },
      { "emote", "shakes a clenched fist skyward. \"Give us {item} already and watch the celebration!\"", "CHEER" },
      { "say", "Big pulls, bigger luck - bring on {item}, {pal}!", "CHEER" },
    },
    mystic = {
      { "say", "I cast a quiet wish into the ley lines - may {item} reveal itself tonight.", "NOD" },
      { "say", "The stars tilt kindly when we least expect it; perhaps {item} awaits just ahead.", "BOW" },
      { "emote", "traces a subtle rune of fortune. \"May the veil part and grant {item} at last.\"", "NOD" },
      { "say", "Every omen points toward treasure - let this be the hour of {item}.", "CHUCKLE" },
    },
    spiritual = {
      { "say", "May {spirits} smile upon our hunt and guide {item} to our feet.", "BOW" },
      { "say", "A quiet prayer to {spirits} before the roll - may {item} bless our journey.", "NOD" },
      { "emote", "bows the head with calm hope. \"By {spirits}' grace, may {item} find us today.\"", "BOW" },
      { "say", "Walk in gratitude, {pal}, and perhaps {spirits} will answer our wish for {item}.", "CHEER" },
    },
    cunning = {
      { "say", "Come on, beat the drop table just once and hand over {item}.", "CHUCKLE" },
      { "say", "I have done the math on {item} - statistically, we are overdue for a win.", "NOD" },
      { "emote", "flips a lucky coin and catches it cleanly. \"Calling it now: {item} drops tonight.\"", "CHUCKLE" },
      { "say", "Here is hoping the next loot window flashes bright with {item}, {pal}.", "NOD" },
    },
    grim = {
      { "say", "One clean drop of {item}, and I can finally stop counting these runs.", "NOD" },
      { "say", "Luck rarely comes cheap, yet {item} is worth every scar along the way.", "NOD" },
      { "emote", "checks the straps with a dry sigh. \"Just let {item} drop so we can move on.\"", "CHUCKLE" },
      { "say", "Keep blades sharp and expectations low - maybe {item} surprises us tonight.", "NOD" },
    },
    jovial = {
      { "say", "I have been chasing {item} for so long, {pal} - send all your good luck vibes!", "CHEER" },
      { "say", "Sending a bright wish to the loot table: let {item} pop out with a sparkle!", "LAUGH" },
      { "emote", "crosses fingers with a hopeful grin. \"Come on, {item}, make our whole night!\"", "CHEER" },
      { "say", "Good company and a shot at {item} - cannot ask for a better run, {pal}!", "CHUCKLE" },
    },
    explorer = {
      { "say", "Here is hoping today's expedition finally unearths {item}, {pal}!", "CHEER" },
      { "say", "Been charting every run for {item} - maybe today marks the X on the map!", "POINT" },
      { "emote", "taps a lucky compass with a grin. \"Point us straight to {item}, {pal}!\"", "CHEER" },
      { "say", "Nothing thrills a trailblazer like spotting {item} in the chest!", "SALUTE" },
    },
    refined = {
      { "say", "One would be most gratified should {item} grace our loot today.", "BOW" },
      { "say", "Patience and poise, {pal} - surely {item} shall present itself in due course.", "NOD" },
      { "emote", "adjusts a cuff with quiet poise. \"A fine evening for {item} to appear.\"", "SALUTE" },
      { "say", "Let us hope fortune displays good taste and delivers {item} tonight.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Come on, loot cosmos - pop {item} out with extra sparkle tonight!", "CHEER" },
      { "say", "My lucky pocket gizmo is buzzing, {pal} - surely {item} drops soon!", "CHUCKLE" },
      { "emote", "wiggles fingers gleefully in the air. \"Manifesting {item} right now!\"", "LAUGH" },
      { "say", "Calling all improbable odds: send {item} straight into the loot window!", "CHEER" },
    },
    zealous = {
      { "say", "Let burning resolve carry us straight to {item} tonight!", "ROAR" },
      { "say", "No delay breaks our quest for {item}, {pal} - press onward!", "SALUTE" },
      { "emote", "lifts a bold fist skyward. \"May victory crown us with {item} today!\"", "CHEER" },
      { "say", "By fierce grit and fortune, {item} shall be ours before long!", "ROAR" },
    },
    grizzled = {
      { "say", "One drop of {item} and I can finally cross this grind off my list.", "NOD" },
      { "say", "Keep moving, {pal} - {item} will drop when it is good and ready.", "SALUTE" },
      { "emote", "grunts low checking the straps. \"Here is hoping {item} finally shows.\"", "NOD" },
      { "say", "No fancy luck chants - just clear clean and grab {item}.", "CHUCKLE" },
    },
    humble = {
      { "say", "Wishing gently that {item} might drop today - thank you for running with me, {pal}!", "BOW" },
      { "say", "It would be such a joy to spot {item}, though your company is already plenty!", "CHEER" },
      { "emote", "folds hands with a soft smile. \"Hoping kindly for {item} on this run.\"", "BOW" },
      { "say", "No pressure on the dice, {pal} - just grateful for another chance at {item}.", "NOD" },
    },
  },
}

-- ======================================= HYPERLINK-SAFE LINE FORMATTING ==

local function safeTrimPlain(text, limit)
  if #text <= limit then return text end
  local tail = strsub(text, -1)
  local close = (tail == '"' or tail == "*") and tail or ""
  local lim = limit - #close
  if lim < 1 then return strsub(text, 1, limit) end
  local cut = strsub(text, 1, lim)
  local sp = cut:match("^(.*)%s+%S*$")
  if sp and #sp >= lim - 32 then cut = sp end
  return cut .. close
end

-- Formats a raw { kind, text, anim } template for who + itemEntry + bossName.
-- CRITICAL: race accent runs BEFORE substituting {boss} and {item} so the raw clickable
-- |c...|Hitem:...|h[...]|h|r hyperlink is NEVER touched by Accent.lua, and if the full link
-- would exceed limit (253B), it falls back cleanly to plain [Item Name] instead of truncating
-- inside a WoW hyperlink escape sequence.
function CL.formatLine(template, who, itemEntry, bossName, limit)
  if type(template) ~= "table" then return nil end
  local kind = template.kind or template[1]
  local rawText = template.text or template[2]
  local anim = template.anim or template[3]
  if (kind ~= "say" and kind ~= "emote") or type(rawText) ~= "string" or rawText == "" then return nil end

  local V = type(ns) == "table" and ns.RpVoices
  local R = type(ns) == "table" and ns.RpLines
  local maxLen = tonumber(limit) or (R and R.LIMIT) or 253
  local w = (R and type(R.who) == "function") and R.who(who) or (type(who) == "table" and who or { race = "plain", strength = "light" })

  -- Step 1: Fill race tokens + run race accent while {item} and {boss} stay untouched placeholders.
  local shaped = rawText
  if V and type(V.make) == "function" then
    shaped = V.make(rawText, w.race, w.strength, w.raceName, w.spec, w.class)
  end

  -- Step 2: Substitute {boss} cleanly after accenting.
  local bName = trim(bossName)
  if bName == "" and type(itemEntry) == "table" then bName = trim(itemEntry.bossLabel) end
  if bName == "" then bName = "this boss" end
  shaped = shaped:gsub("{boss}", function() return bName end)
  shaped = shaped:gsub("{Boss}", function() return strupper(strsub(bName, 1, 1)) .. strsub(bName, 2) end)

  -- Step 3: Substitute {item} with exact raw live hyperlink; fall back to plain [Name] if > maxLen.
  local fullLink = CL.resolveLink(itemEntry)
  local plainLink = CL.plainName(itemEntry)
  local finalText = shaped:gsub("{item}", function() return fullLink end)
  if #finalText > maxLen then
    finalText = shaped:gsub("{item}", function() return plainLink end)
    if #finalText > maxLen then
      finalText = safeTrimPlain(finalText, maxLen)
    end
  end

  anim = type(anim) == "string" and anim ~= "" and strupper(anim) or nil
  if anim and R and R.TALK_ANIMS and R.TALK_ANIMS[anim] then anim = nil end
  return { kind = kind, text = finalText, anim = anim }
end

local function voicePool(byVoice, voice)
  if type(byVoice) ~= "table" then return nil end
  local V = type(ns) == "table" and ns.RpVoices
  local vDef = V and type(V.voice) == "function" and V.voice(voice)
  local list = byVoice[voice]
  if type(list) == "table" and #list > 0 then return list, voice end
  if vDef and vDef.near and type(byVoice[vDef.near]) == "table" and #byVoice[vDef.near] > 0 then
    return byVoice[vDef.near], vDef.near
  end
  local def = (V and V.DEFAULT) or "jovial"
  if type(byVoice[def]) == "table" and #byVoice[def] > 0 then return byVoice[def], def end
  return nil, nil
end

function CL.linesFor(who, poolKind, itemEntry, bossName)
  local R = type(ns) == "table" and ns.RpLines
  local w = (R and type(R.who) == "function") and R.who(who) or (type(who) == "table" and who or {})
  local byVoice = CL.LINES[poolKind == "boss" and "boss" or "wish"]
  local rawList, vKey = voicePool(byVoice, w.voice)
  if not rawList then return {} end
  local out = {}
  for i, tpl in ipairs(rawList) do
    local line = CL.formatLine(tpl, w, itemEntry, bossName)
    if line then
      line.id = "chase:" .. (poolKind == "boss" and "boss" or "wish") .. ":" .. tostring(vKey) .. ":" .. i
      out[#out + 1] = line
    end
  end
  return out
end

-- Secret-safe check whether the player already owns a chase item (equipped, in bags, or in bank).
-- Fail-safe: returns false when APIs are missing or return 12.0 secret values.
function CL.playerOwnsItem(it)
  if isSecret(it) or it == nil then return false end
  local id, name
  if type(it) == "table" then
    local rawId = it.itemID or it.id
    if not isSecret(rawId) then id = tonumber(rawId) end
    if not isSecret(it.name) and type(it.name) == "string" then name = trim(it.name) end
    if not id and isValidItemLink(it.link) then
      local lid, lname = extractLinkInfo(it.link)
      id = id or lid
      if (not name or name == "") and lname then name = lname end
    end
  elseif type(it) == "number" then
    id = floor(it)
  elseif type(it) == "string" then
    if isValidItemLink(it) then
      id, name = extractLinkInfo(it)
    else
      id = tonumber(it)
      if not id then name = stripColors(it) end
    end
  end
  if not id and (not name or name == "") then return false end

  local isEq = (type(C_Item) == "table" and type(C_Item.IsEquippedItem) == "function" and C_Item.IsEquippedItem)
    or (type(IsEquippedItem) == "function" and IsEquippedItem)
  if isEq then
    local eq = safeCall(isEq, id or name)
    if not isSecret(eq) and (eq == true or eq == 1) then return true end
  end

  if id and type(GetInventoryItemID) == "function" then
    for slot = 1, 19 do
      local eqId = safeCall(GetInventoryItemID, "player", slot)
      if not isSecret(eqId) and type(eqId) == "number" and eqId == id then return true end
    end
  elseif not id and name and name ~= "" and type(GetInventoryItemLink) == "function" then
    local want = normKey(name)
    for slot = 1, 19 do
      local _, eqName = extractLinkInfo(safeCall(GetInventoryItemLink, "player", slot))
      if eqName and normKey(eqName) == want then return true end
    end
  end

  local countFn = (type(C_Item) == "table" and type(C_Item.GetItemCount) == "function" and C_Item.GetItemCount)
    or (type(GetItemCount) == "function" and GetItemCount)
  if countFn and id then
    local n = safeCall(countFn, id, true, false, true)
    if not isSecret(n) and type(n) == "number" and n > 0 then return true end
  end

  return false
end

-- Canonical instance bucket for disambiguating shared zoneKeys (BRD vs UBRS/LBRS, Onyxia vs BWL, ZG vs ST)
-- and matching WoW Forever instances that have no dedicated RpZoneLines zoneKey.
local function instanceBucket(text)
  local s = normKey(text)
  if s == "" then return "" end
  if s:find("blackrock depths", 1, true) then return "brd" end
  if s:find("upper blackrock spire", 1, true) then return "ubrs" end
  if s:find("lower blackrock spire", 1, true) then return "lbrs" end
  if s:find("blackrock spire", 1, true) then return "brs" end
  if s:find("onyxia", 1, true) then return "onyxia" end
  if s:find("blackwing lair", 1, true) then return "bwl" end
  if s:find("zul'gurub", 1, true) or s:find("zulgurub", 1, true) then return "zg" end
  if s:find("sunken temple", 1, true) or s:find("atal'hakkar", 1, true) or s:find("atalhakkar", 1, true) then return "st" end
  if s:find("molten core", 1, true) then return "mc" end
  if s:find("scholomance", 1, true) then return "scholomance" end
  if s:find("stratholme", 1, true) then return "stratholme" end
  if s:find("ruins of ahn", 1, true) then return "aq20" end
  if s:find("ahn'qiraj", 1, true) or s:find("ahnqiraj", 1, true) then return "aq40" end
  if s:find("deadmines", 1, true) then return "deadmines" end
  return s
end

-- Narrows generic "Blackrock Spire" to "ubrs" or "lbrs" when the subzone clearly identifies the wing.
local function brsSubBucket(subLow)
  if subLow == "" then return nil end
  if subLow:find("upper blackrock spire", 1, true)
    or subLow:find("ubrs", 1, true)
    or subLow:find("rookery", 1, true)
    or subLow:find("blackrock stadium", 1, true)
    or subLow:find("blackhand's stadium", 1, true)
    or subLow:find("hall of ascension", 1, true)
    or subLow:find("hall of binding", 1, true)
    or subLow:find("drakkisath", 1, true) then
    return "ubrs"
  end
  if subLow:find("lower blackrock spire", 1, true)
    or subLow:find("lbrs", 1, true)
    or subLow:find("skitterweb", 1, true)
    or subLow:find("tazz'alor", 1, true)
    or subLow:find("tazzalor", 1, true)
    or subLow:find("spire throne", 1, true)
    or subLow:find("halycon", 1, true)
    or subLow:find("smolderthorn", 1, true) then
    return "lbrs"
  end
  return nil
end

local function zoneMatches(it, zoneKey, curBucket, zLow)
  local itemZone = normKey(it.zone or "")
  if itemZone ~= "" and zLow ~= "" then
    local itemBucket = instanceBucket(itemZone)
    if itemBucket == curBucket then return true end
    if curBucket == "brs" and (itemBucket == "ubrs" or itemBucket == "lbrs") then return true end
    if itemBucket == "brs" and (curBucket == "ubrs" or curBucket == "lbrs") then return true end
    return false
  end
  return (zoneKey and it.zoneKey and it.zoneKey == zoneKey) and true or false
end

local function isUntagged(it)
  local hasBoss = type(it.bossKey) == "string" and it.bossKey ~= ""
  local hasZoneKey = type(it.zoneKey) == "string" and it.zoneKey ~= ""
  local hasZone = type(it.zone) == "string" and trim(it.zone) ~= ""
  return not (hasBoss or hasZoneKey or hasZone)
end

-- Filters chase items into bossHits, exact-instance zoneHits, and untaggedHits (items with no drop location).
-- Backwards-compatible with 2-value callers and callers that omit zoneName / subZoneName.
function CL.matchingItems(items, bossKey, zoneKey, zoneName, subZoneName)
  local bossHits, zoneHits, untaggedHits = {}, {}, {}
  local zLow = normKey(zoneName or "")
  local subLow = normKey(subZoneName or "")
  local curBucket = instanceBucket(zLow)
  if curBucket == "brs" then
    curBucket = brsSubBucket(subLow) or curBucket
  end
  for _, it in ipairs(type(items) == "table" and items or {}) do
    if bossKey and it.bossKey and it.bossKey == bossKey then
      bossHits[#bossHits + 1] = it
    elseif zoneMatches(it, zoneKey, curBucket, zLow) then
      zoneHits[#zoneHits + 1] = it
    elseif isUntagged(it) then
      untaggedHits[#untaggedHits + 1] = it
    end
  end
  return bossHits, zoneHits, untaggedHits
end

-- True when the player is actively chasing an unowned drop from targetName (used by RpBossLootDB.hasChasePriority).
function CL.hasChaseForBoss(targetName)
  if isSecret(targetName) or type(targetName) ~= "string" or trim(targetName) == "" then return false end
  local bKey = bossKeyOf(targetName)
  if not bKey then return false end
  local cdb = type(FantasyForceCharDB) == "table" and FantasyForceCharDB or { rpChase = { items = {}, useOneForAll = true } }
  local items = CL.activeItems(cdb)
  if type(items) ~= "table" or #items == 0 then return false end
  for _, it in ipairs(items) do
    if it.bossKey == bKey and not CL.playerOwnsItem(it) then
      return true
    end
  end
  return false
end

-- ========================================================= SLASH COMMANDS ==

local function describeTag(entry)
  local parts = {}
  if entry.bossLabel and entry.bossLabel ~= "" then
    parts[#parts + 1] = entry.bossLabel
  elseif entry.bossKey and entry.bossKey ~= "" then
    parts[#parts + 1] = entry.bossKey
  end
  if entry.zone and entry.zone ~= "" then
    parts[#parts + 1] = entry.zone
  elseif entry.zoneKey and CL.ZONE_LABELS[entry.zoneKey] then
    parts[#parts + 1] = CL.ZONE_LABELS[entry.zoneKey]
  elseif entry.zoneKey and entry.zoneKey ~= "" then
    parts[#parts + 1] = entry.zoneKey
  end
  return #parts > 0 and table.concat(parts, ", ") or "General /rp wish"
end

-- What an added item was matched to: its boss and place, or that only its name is known.
local function describeAdd(entry)
  if not entry.itemID and not entry.bossLabel then return "by name only, not in the drop list" end
  return describeTag(entry)
end

function CL.slash(rest)
  local arg = trim(rest)
  if arg == "" then
    return CL.toggleUI()
  end
  local cmd, tail = arg:match("^(%S+)%s*(.*)$")
  local low = strlower(cmd or "")

  if low == "list" then
    local list = CL.activeItems()
    local print_ = type(ns) == "table" and ns.print
    if #list == 0 then
      return "Chase list is empty. Use /rp chase to open the selector or /rp chase <item> to add one."
    end
    local lines = {}
    for i, it in ipairs(list) do
      local badge = it.source == "oneforall" and " [OneForAll]" or ""
      local ln = i .. ". " .. CL.resolveLink(it) .. " (" .. describeTag(it) .. ")" .. badge
      if type(print_) == "function" then print_(ln) end
      lines[#lines + 1] = ln
    end
    return nil
  end

  if low == "clear" then
    local n = CL.clearManual()
    CL.drawUI()
    if n == 0 then return "Chase list is already empty." end
    return "Chase list: cleared " .. n .. " manual item" .. (n == 1 and "" or "s") .. "."
  end

  if low == "remove" or low == "del" or low == "rm" then
    if trim(tail) == "" then return "Usage: /rp chase remove <index or item name>" end
    local removed, err = CL.removeItem(tail)
    if not removed then return "Chase list: " .. tostring(err) end
    CL.drawUI()
    return "Chase list: removed " .. CL.resolveLink(removed) .. "."
  end

  -- Default: add item by link, itemID, or item name; part of a name several drops share opens the Quick Pick on them
  local entry, err, existed, near = CL.addItem(arg, nil, { pick = true })
  if not entry then
    if not near then return "Chase list: " .. tostring(err) end
    CL.showUI()
    CL.searchQuick(arg)
    return "Chase list: " .. err .. " Pick one, or use /rp chase [" .. stripColors(arg) .. "] to keep that name."
  end
  CL.drawUI()
  local verb = existed and "updated " or "added "
  return "Chase list: " .. verb .. CL.resolveLink(entry) .. " (" .. describeAdd(entry) .. ")."
end

-- ============================================== LIGHTWEIGHT CHASE LIST UI ==
-- Obsidian + antique-gold Warcraft panel matching RpWheelSpells.lua / RpChat.lua.
-- Opened via /rp chase or the "Chase Loot" button in the RP Editor. Zero UISpecialFrames writes; its one hook on the
-- game is CL.hookItemClicks's, made when the window first opens.

CL.UI_W = 392
CL.UI_H = 446
CL.PAD = 10
CL.QUICK_ROW = 22
CL.QUICK_VIS = 5
CL.QUICK_WHEEL = 3 -- rows a notch of the mouse wheel moves the Quick Pick
CL.ACTIVE_ROW = 26
CL.ACTIVE_VIS = 5

local QUALITY_COLORS = {
  [0] = { 0.70, 0.68, 0.64 },
  [1] = { 0.94, 0.90, 0.82 }, -- also an item whose quality the game hasn't said yet
  [2] = { 0.30, 0.96, 0.25 },
  [3] = { 0.40, 0.74, 1.00 },
  [4] = { 0.82, 0.56, 1.00 },
  [5] = { 1.00, 0.68, 0.22 },
}
local HOVER_FILL = { 0.66, 0.48, 0.15, 0.24, to = { 0.30, 0.22, 0.07, 0.06 }, across = true }
local HOVER_BAR  = { 0.95, 0.78, 0.30, 0.95 }
local RIM_GOLD   = { 0.78, 0.60, 0.26, 0.95 }

local function uiDeps()
  if type(ns) ~= "table" then return nil end
  local ff, x, rp = ns.ff, ns.ffx, ns.rp
  if not (ff and ff.ui and x and rp) then return nil end
  return ff.ui, x, rp
end

function CL.setStatus(msg)
  local u = CL.ui
  if u and u.status then
    u.status:SetText(msg or "Click a Quick Pick, Shift-click an item into the box, or drag one in.")
  end
end

-- An item's name colour: its quality from the catalog, else from the game.
local function qualityColor(entry)
  local cat = CL.lookupCatalog(entry.itemID) or CL.lookupCatalog(entry.name)
  local q = entry.quality or (cat and cat.quality)
  local id = tonumber(entry.itemID)
  if not q then
    local live, _
    if id then
      if type(C_Item) == "table" then live = safeCall(C_Item.GetItemQualityByID, id) end
    else
      _, _, live = liveItemNamed(entry.name)
    end
    if not isSecret(live) then q = live end
  end
  return QUALITY_COLORS[q or 1] or QUALITY_COLORS[1]
end

local function addedText(entry, existed, near)
  local verb = existed and "Already chasing " or near and "Closest match: added " or "Added "
  return verb .. entry.name .. " (" .. describeAdd(entry) .. ")."
end

-- ------------------------------------------------ Shift-click into the Add box --

-- Is the player typing in the Add box, so a shift-clicked item is meant for it?
function CL.wantsLink()
  local u = CL.ui
  if type(u) ~= "table" or not u.frame or not u.addBox then return false end
  if not safeCall(u.frame.IsShown, u.frame) then return false end
  return safeCall(u.addBox.HasFocus, u.addBox) and true or false
end

-- Puts a shift-clicked item (its link, or its name from a FantasyForce window) in the Add box, over what's there, if
-- the player is typing in it. True when it went in. FantasyForce's own windows ask this before they link in chat.
function CL.takeLink(link)
  if isSecret(link) or type(link) ~= "string" or trim(link) == "" or not CL.wantsLink() then return false end
  if link:find("|", 1, true) and not isValidItemLink(link) then return false end -- a spell's or recipe's
  local box = CL.ui.addBox
  box:SetText(link)
  safeCall(box.SetCursorPosition, box, #link)
  CL.setStatus(stripColors(link) .. " is in the box. Press Enter or Add to chase it.")
  return true
end

-- After the game's own handling of a modified click on any item (bags, worn gear, the bank, loot, a link in chat).
function CL.onItemClick(link)
  if not CL.wantsLink() or not isValidItemLink(link) then return false end
  local held
  if type(IsModifiedClick) == "function" then held = safeCall(IsModifiedClick, "CHATLINK") else held = safeCall(IsShiftKeyDown) end
  if isSecret(held) or not held then return false end
  return CL.takeLink(link)
end

-- Listens to the game's one handler of modified item clicks: a post-hook, which leaves the handler and the chat box
-- as they are. Made once, when the window first opens.
local hooked = false
function CL.hookItemClicks()
  if hooked then return true end
  if type(hooksecurefunc) ~= "function" or type(HandleModifiedItemClick) ~= "function" then return false end
  hooked = pcall(hooksecurefunc, "HandleModifiedItemClick", function(link) pcall(CL.onItemClick, link) end)
  return hooked
end

local function handleDropItem()
  local kind, id, link = safeCall(GetCursorInfo)
  if isSecret(kind) or kind ~= "item" then return false end
  if isSecret(id) then id = nil end
  if isSecret(link) then link = nil end
  local input = isValidItemLink(link) and link or tonumber(id)
  if not input then return false end
  local entry, err, existed = CL.addItem(input)
  safeCall(ClearCursor)
  if not entry then
    CL.setStatus(tostring(err or "Could not add dragged item."))
    return false
  end
  CL.drawUI()
  CL.setStatus(addedText(entry, existed))
  return true
end

-- How well a drop answers a search: 0 its whole name or itemID, 1 how its name starts, 2 how a word in it starts,
-- 3 anywhere in it, 4 its boss, dungeon or raid (or the start of its itemID); nil not at all.
local function matchRank(it, q)
  local id = it.itemID and tostring(it.itemID) or ""
  if it.key == q or id == q then return 0 end
  if it.key:sub(1, #q) == q then return 1 end
  if it.key:find(" " .. q, 1, true) then return 2 end
  if it.key:find(q, 1, true) then return 3 end
  if it.search:find(q, 1, true) or (#q >= 3 and id:sub(1, #q) == q) then return 4 end
  return nil
end

-- The drops a search finds, best first; within each rank live drops before raids that aren't open yet, and the
-- curated iconic ones before the rest. An empty search is every drop. Kept till the search or the catalog changes, so
-- scrolling doesn't search again.
local lastFilter = {}
function CL.filterCatalog(query)
  local q = normKey(stripColors(query))
  if lastFilter.q == q and lastFilter.rev == CL.catalogRev then return lastFilter.list end
  local groups = {}
  for _, it in ipairs(CL.CATALOG_LIST) do
    local rank = q == "" and 0 or matchRank(it, q)
    if rank then
      local g = rank * 4 + (it.unreleased and 2 or 0) + (it.curated and 0 or 1)
      groups[g] = groups[g] or {}
      groups[g][#groups[g] + 1] = it
    end
  end
  local list = {}
  for g = 0, 19 do
    for _, it in ipairs(groups[g] or {}) do list[#list + 1] = it end
  end
  lastFilter = { q = q, rev = CL.catalogRev, list = list }
  return list
end

-- Puts a search in the Quick Pick, as if typed.
function CL.searchQuick(text)
  local u = CL.ui
  if not u then return end
  u.quickQuery, u.quickOffset = trim(stripColors(text)), 0
  if u.quickSearch then u.quickSearch:SetText(u.quickQuery) end
  CL.drawUI()
end

local function placeBeside(win, beside)
  if not (win and beside) then return end
  local _, x = uiDeps()
  local num = x and x.num or function(v, d) return tonumber(v) or d end
  local sw = num(safeCall(UIParent and UIParent.GetWidth, UIParent), 1024)
  local br = num(safeCall(beside.GetRight, beside), 0)
  win:ClearAllPoints()
  if sw - br >= CL.UI_W + 12 then
    win:SetPoint("TOPLEFT", beside, "TOPRIGHT", 6, 0)
  else
    win:SetPoint("TOPRIGHT", beside, "TOPLEFT", -6, 0)
  end
end

function CL.makeUI()
  if CL.ui ~= nil then return CL.ui or nil end
  local ui, x, rp = uiDeps()
  if not ui then return nil end
  local newFrame, hideTooltip = x.newFrame, x.hideTooltip

  local win = ui.makeChrome("RpChaseLoot", "Chase Loot", CL.UI_W, CL.UI_H)
  if not win then CL.ui = false return nil end
  if ui.addDropShadow then ui.addDropShadow(win, { pad = 22, oy = -4, alpha = 0.62 }) end
  ui.closeOnEscape(win, true)
  win:HookScript("OnHide", function()
    local pnl = ns.ff and ns.ff.panel
    if pnl and type(pnl.sound) == "function" then
      pnl.sound("IG_MAINMENU_CLOSE", 851)
    else
      local kit = type(SOUNDKIT) == "table" and SOUNDKIT.IG_MAINMENU_CLOSE or 851
      pcall(PlaySound, kit, "SFX")
    end
  end)

  local pg = rp.page(win)
  local PAD = CL.PAD
  local innerW = CL.UI_W - 2 * PAD
  local u = {
    frame = win, page = pg,
    quickQuery = "", quickOffset = 0, quickFiltered = CL.CATALOG_LIST, quickRows = {},
    activeOffset = 0, activeList = {}, activeRows = {},
  }
  CL.ui = u

  -- 1. Top Add Bar: Input box + Add button + Bag Drag-and-Drop Slot
  local dropW, addW = 46, 48
  local inputW = innerW - addW - dropW - 12
  local addBox = ui.inputBox(pg, PAD, -30, inputW, 255,
    "Click here, then Shift-click an item in your bags, on your character, in chat or in a FantasyForce window. "
      .. "An item ID or a name works too.", "Add item")
  local asked -- a part of a name the player was shown several drops for: Add again keeps it as typed
  local function submitAdd()
    local raw = addBox and trim(safeCall(addBox.GetText, addBox)) or ""
    if raw == "" then
      CL.setStatus("Type an item name, ID, or paste a link first.")
      return
    end
    local entry, err, existed, near = CL.addItem(raw, nil, { pick = raw ~= asked })
    if not entry then
      if near then
        asked = raw
        CL.searchQuick(raw)
        err = err .. " Pick one, or Add again to keep it."
      end
      CL.setStatus(tostring(err))
      return
    end
    asked = nil
    if addBox then addBox:SetText("") end
    CL.drawUI()
    CL.setStatus(addedText(entry, existed, near))
  end
  if addBox then
    addBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() submitAdd() end)
  end
  u.addBox = addBox

  u.addBtn = ui.button(pg, PAD + inputW + 6, -30, addW, "Add", submitAdd,
    "Add the item link, ID, or name to your per-character Chase List.")

  local dropSlot = newFrame("Button", nil, pg)
  if dropSlot then
    dropSlot:SetSize(dropW, 22)
    dropSlot:SetPoint("TOPLEFT", pg, "TOPLEFT", PAD + inputW + addW + 12, -30)
    dropSlot:EnableMouse(true)
    dropSlot.border = dropSlot:CreateTexture(nil, "BACKGROUND")
    dropSlot.border:SetAllPoints()
    dropSlot.border:SetColorTexture(RIM_GOLD[1], RIM_GOLD[2], RIM_GOLD[3], RIM_GOLD[4])
    dropSlot.fill = dropSlot:CreateTexture(nil, "BORDER")
    dropSlot.fill:SetPoint("TOPLEFT", dropSlot, "TOPLEFT", 1, -1)
    dropSlot.fill:SetPoint("BOTTOMRIGHT", dropSlot, "BOTTOMRIGHT", -1, 1)
    dropSlot.fill:SetColorTexture(0.11, 0.085, 0.055, 1)
    dropSlot.label = dropSlot:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    dropSlot.label:SetPoint("CENTER", dropSlot, "CENTER", 0, 0)
    dropSlot.label:SetText("Drop")
    dropSlot.label:SetTextColor(1, 0.85, 0.42)
    dropSlot:SetScript("OnReceiveDrag", function() handleDropItem() end)
    dropSlot:SetScript("OnClick", function()
      if not handleDropItem() then
        CL.setStatus("Drag an item from your bags and drop it onto this slot.")
      end
    end)
    ui.tip(dropSlot, "Drop Item Here", "Drag any item from your bags onto this slot to add it to your Chase List.")
  end
  u.dropSlot = dropSlot

  -- 2. Searchable Quick Pick: every drop in the catalog
  local qHeadY = -60
  local qTitle = pg:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  qTitle:SetPoint("TOPLEFT", pg, "TOPLEFT", PAD + 2, qHeadY - 4)
  qTitle:SetText("Quick Pick (" .. #CL.CATALOG_LIST .. ")")
  qTitle:SetTextColor(0.95, 0.82, 0.45)
  u.quickHeader = qTitle

  local qSearch = ui.inputBox(pg, PAD + 158, qHeadY, innerW - 158, 60,
    "Find a drop by its name, its boss, or its dungeon or raid.", "Search drops")
  if qSearch then
    local function onFilter(self)
      local txt = trim(safeCall(self.GetText, self))
      if txt ~= u.quickQuery then
        u.quickQuery = txt
        u.quickOffset = 0
        CL.drawUI()
      end
    end
    qSearch:SetScript("OnTextChanged", onFilter)
    qSearch:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  end
  u.quickSearch = qSearch

  local qWellY = -86
  local qWellH = CL.QUICK_VIS * CL.QUICK_ROW + 4
  local qWell = newFrame("Frame", nil, pg)
  if qWell then
    qWell:SetPoint("TOPLEFT", pg, "TOPLEFT", PAD, qWellY)
    qWell:SetSize(innerW, qWellH)
    ui.panel(qWell, ui.LOOK.list, 0)
    safeCall(qWell.EnableMouseWheel, qWell, true)
    qWell:SetScript("OnMouseWheel", function(_, d)
      u.quickOffset = max(0, u.quickOffset - d * CL.QUICK_WHEEL)
      CL.drawUI()
    end)
  end
  u.quickWell = qWell or pg

  u.quickEmpty = ui.textIn(u.quickWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  u.quickEmpty:SetPoint("TOPLEFT", u.quickWell, "TOPLEFT", 10, -12)
  u.quickEmpty:SetWidth(innerW - 24)
  u.quickEmpty:SetJustifyH("LEFT")
  u.quickEmpty:SetText("No drop matches. Type its name in the box above to chase it anyway.")
  u.quickEmpty:Hide()

  local qSlider = ui.scrollBar(pg, function(o)
    if not u.drawing and o ~= u.quickOffset then
      u.quickOffset = o
      CL.drawUI()
    end
  end)
  if qSlider then
    qSlider:SetPoint("TOPRIGHT", u.quickWell, "TOPRIGHT", -3, -4)
    qSlider:SetPoint("BOTTOMRIGHT", u.quickWell, "BOTTOMRIGHT", -3, 4)
    qSlider:Hide()
  end
  u.quickSlider = qSlider

  for i = 1, CL.QUICK_VIS do
    local r = newFrame("Button", nil, u.quickWell)
    if r then
      r:SetSize(innerW - 22, CL.QUICK_ROW)
      r:SetPoint("TOPLEFT", u.quickWell, "TOPLEFT", 2, -2 - (i - 1) * CL.QUICK_ROW)
      ui.lookRow(r)
      safeCall(r.EnableMouseWheel, r, true)
      r.hoverFill = r:CreateTexture(nil, "BACKGROUND", nil, -5)
      r.hoverFill:SetAllPoints()
      ui.paint(r.hoverFill, HOVER_FILL)
      r.hoverFill:Hide()
      r.hoverBar = r:CreateTexture(nil, "BORDER", nil, 1)
      r.hoverBar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
      r.hoverBar:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", 2, 0)
      ui.paint(r.hoverBar, HOVER_BAR)
      r.hoverBar:Hide()
      r.nameText = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      r.nameText:SetPoint("LEFT", r, "LEFT", 6, 0)
      r.nameText:SetWidth(190)
      r.nameText:SetJustifyH("LEFT")
      safeCall(r.nameText.SetWordWrap, r.nameText, false)
      r.metaText = ui.textIn(r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
      r.metaText:SetPoint("LEFT", r.nameText, "RIGHT", 6, 0)
      r.metaText:SetPoint("RIGHT", r, "RIGHT", -42, 0)
      r.metaText:SetJustifyH("RIGHT")
      safeCall(r.metaText.SetWordWrap, r.metaText, false)
      r.plusText = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      r.plusText:SetPoint("RIGHT", r, "RIGHT", -6, 0)
      r.plusText:SetJustifyH("RIGHT")
      r:SetScript("OnEnter", function(self)
        self.hoverFill:Show()
        self.hoverBar:Show()
        local tt, it = GameTooltip, self.item
        if tt and it then
          safeCall(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
          safeCall(tt.SetText, tt, it.name)
          safeCall(tt.AddLine, tt, "Drops from: " .. describeTag(it), 1, 0.82, 0, true)
          if it.unreleased then safeCall(tt.AddLine, tt, "Not open on Forever yet.", 0.75, 0.85, 0.95, true) end
          safeCall(tt.Show, tt)
        end
      end)
      r:SetScript("OnLeave", function(self)
        self.hoverFill:Hide()
        self.hoverBar:Hide()
        hideTooltip()
      end)
      r:SetScript("OnMouseWheel", function(_, d)
        u.quickOffset = max(0, u.quickOffset - d * CL.QUICK_WHEEL)
        CL.drawUI()
      end)
      r:SetScript("OnClick", function(self)
        if not self.item then return end
        if safeCall(IsShiftKeyDown) and CL.takeLink(CL.resolveLink(self.item)) then return end
        local added, _, existed = CL.addItem(self.item.name)
        if added then
          CL.drawUI()
          CL.setStatus(addedText(added, existed))
        end
      end)
      u.quickRows[i] = r
    end
  end

  -- 3. Active Chase List Section
  local aHeadY = qWellY - qWellH - 10
  u.activeHeader = pg:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  u.activeHeader:SetPoint("TOPLEFT", pg, "TOPLEFT", PAD + 2, aHeadY - 4)
  u.activeHeader:SetText("Your Chase List (0)")
  u.activeHeader:SetTextColor(0.95, 0.82, 0.45)

  u.clearBtn = ui.button(pg, CL.UI_W - PAD - 56, aHeadY, 56, "Clear", function()
    local n = CL.clearManual()
    CL.drawUI()
    CL.setStatus(n > 0 and ("Cleared " .. n .. " manual chase item" .. (n == 1 and "" or "s") .. ".") or "No manual items to clear.")
  end, "Clear your manually added chase items (OneForAll wishlist items are read-only).")

  local aWellY = aHeadY - 26
  local aWellH = CL.ACTIVE_VIS * CL.ACTIVE_ROW + 4
  local aWell = newFrame("Frame", nil, pg)
  if aWell then
    aWell:SetPoint("TOPLEFT", pg, "TOPLEFT", PAD, aWellY)
    aWell:SetSize(innerW, aWellH)
    ui.panel(aWell, ui.LOOK.list, 0)
    safeCall(aWell.EnableMouseWheel, aWell, true)
    aWell:SetScript("OnMouseWheel", function(_, d)
      u.activeOffset = max(0, u.activeOffset - d)
      CL.drawUI()
    end)
  end
  u.activeWell = aWell or pg

  local aSlider = ui.scrollBar(pg, function(o)
    if not u.drawing and o ~= u.activeOffset then
      u.activeOffset = o
      CL.drawUI()
    end
  end)
  if aSlider then
    aSlider:SetPoint("TOPRIGHT", u.activeWell, "TOPRIGHT", -3, -4)
    aSlider:SetPoint("BOTTOMRIGHT", u.activeWell, "BOTTOMRIGHT", -3, 4)
    aSlider:Hide()
  end
  u.activeSlider = aSlider

  u.emptyText = ui.textIn(u.activeWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  u.emptyText:SetPoint("TOPLEFT", u.activeWell, "TOPLEFT", 10, -12)
  u.emptyText:SetWidth(innerW - 24)
  u.emptyText:SetJustifyH("LEFT")
  safeCall(u.emptyText.SetWordWrap, u.emptyText, true)
  u.emptyText:SetText("No chase items yet. Pick one above, paste a link, or drag an item from your bags.")

  for i = 1, CL.ACTIVE_VIS do
    local r = newFrame("Button", nil, u.activeWell)
    if r then
      r:SetSize(innerW - 22, CL.ACTIVE_ROW)
      r:SetPoint("TOPLEFT", u.activeWell, "TOPLEFT", 2, -2 - (i - 1) * CL.ACTIVE_ROW)
      ui.lookRow(r)
      safeCall(r.EnableMouseWheel, r, true)
      r.hoverFill = r:CreateTexture(nil, "BACKGROUND", nil, -5)
      r.hoverFill:SetAllPoints()
      ui.paint(r.hoverFill, HOVER_FILL)
      r.hoverFill:Hide()
      r.hoverBar = r:CreateTexture(nil, "BORDER", nil, 1)
      r.hoverBar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
      r.hoverBar:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", 2, 0)
      ui.paint(r.hoverBar, HOVER_BAR)
      r.hoverBar:Hide()

      r.iconBorder = r:CreateTexture(nil, "BORDER")
      r.iconBorder:SetSize(20, 20)
      r.iconBorder:SetPoint("LEFT", r, "LEFT", 5, 0)
      r.iconBorder:SetColorTexture(RIM_GOLD[1], RIM_GOLD[2], RIM_GOLD[3], RIM_GOLD[4])
      r.icon = r:CreateTexture(nil, "ARTWORK")
      r.icon:SetSize(18, 18)
      r.icon:SetPoint("CENTER", r.iconBorder, "CENTER", 0, 0)
      safeCall(r.icon.SetTexCoord, r.icon, 0.08, 0.92, 0.08, 0.92)

      r.nameText = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      r.nameText:SetPoint("TOPLEFT", r.iconBorder, "TOPRIGHT", 6, 1)
      r.nameText:SetWidth(230)
      r.nameText:SetJustifyH("LEFT")
      safeCall(r.nameText.SetWordWrap, r.nameText, false)

      r.tagText = ui.textIn(r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
      r.tagText:SetPoint("BOTTOMLEFT", r.iconBorder, "BOTTOMRIGHT", 6, -2)
      r.tagText:SetWidth(230)
      r.tagText:SetJustifyH("LEFT")
      safeCall(r.tagText.SetWordWrap, r.tagText, false)

      r.sourceTag = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      r.sourceTag:SetPoint("RIGHT", r, "RIGHT", -8, 0)
      r.sourceTag:SetText("OneForAll")
      r.sourceTag:SetTextColor(0.45, 0.82, 1.0)
      r.sourceTag:Hide()

      local del = ui.button(r, 0, 0, 20, "x", function()
        local entry = r.entry
        if not entry or entry.source == "oneforall" then return end
        local removed = CL.removeItem(entry.manualIndex or entry.itemID or entry.name)
        if removed then
          CL.drawUI()
          CL.setStatus("Removed " .. removed.name .. ".")
        end
      end, "Remove this item from your Chase List.")
      if del then
        del:ClearAllPoints()
        del:SetSize(20, 18)
        del:SetPoint("RIGHT", r, "RIGHT", -4, 0)
      end
      r.delBtn = del

      r:SetScript("OnEnter", function(self)
        self.hoverFill:Show()
        self.hoverBar:Show()
        local tt = GameTooltip
        if tt and self.entry then
          safeCall(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
          safeCall(tt.SetText, tt, self.entry.name)
          safeCall(tt.AddLine, tt, "Match: " .. describeTag(self.entry), 1, 0.82, 0, true)
          safeCall(tt.AddLine, tt,
            self.entry.source == "oneforall" and "Source: OneForAll wishlist (read-only)" or "Source: Built-in Chase List",
            0.75, 0.85, 0.95, true)
          safeCall(tt.Show, tt)
        end
      end)
      r:SetScript("OnLeave", function(self)
        self.hoverFill:Hide()
        self.hoverBar:Hide()
        hideTooltip()
      end)
      r:SetScript("OnMouseWheel", function(_, d)
        u.activeOffset = max(0, u.activeOffset - d)
        CL.drawUI()
      end)
      u.activeRows[i] = r
    end
  end

  -- 4. Footer: OneForAll checkbox + Status line
  local footY = aWellY - aWellH - 6
  u.ofaCheck = ui.check(pg, PAD - 2, footY, "Include OneForAll wishlist (if installed)", function(on)
    CL.setUseOneForAll(on)
    CL.drawUI()
    CL.setStatus(on and "OneForAll wishlist bridge enabled (read-only)." or "OneForAll wishlist bridge disabled.")
  end, "Safely read your OneForAll wishlist items without modifying OneForAll's data.")

  u.status = ui.textIn(pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  u.status:SetPoint("BOTTOMLEFT", pg, "BOTTOMLEFT", PAD + 2, 10)
  u.status:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", -PAD - 2, 10)
  u.status:SetJustifyH("LEFT")
  safeCall(u.status.SetWordWrap, u.status, false)
  CL.setStatus(nil)

  return u
end

function CL.drawUI()
  local u = CL.ui
  if not u or not u.frame then return end
  local ui = uiDeps()
  u.drawing = true

  -- Active Chase items first so Quick Pick knows which items are already tracked
  local active = CL.activeItems()
  u.activeList = active
  local trackedId, trackedName = {}, {}
  for _, it in ipairs(active) do
    if it.itemID then trackedId[tonumber(it.itemID)] = true end
    local nk = normKey(it.name)
    if nk ~= "" then trackedName[nk] = true end
  end

  -- Draw Quick Pick rows
  local qList = CL.filterCatalog(u.quickQuery)
  u.quickFiltered = qList
  if u.quickHeader then
    local total = #CL.CATALOG_LIST
    u.quickHeader:SetText("Quick Pick (" .. (#qList == total and total or #qList .. " of " .. total) .. ")")
  end
  if u.quickEmpty then u.quickEmpty:SetShown(#qList == 0) end
  local qMax = max(0, #qList - CL.QUICK_VIS)
  u.quickOffset = max(0, min(u.quickOffset or 0, qMax))
  if u.quickSlider then
    if qMax > 0 then
      u.quickSlider:SetMinMaxValues(0, qMax)
      u.quickSlider:SetValue(u.quickOffset)
      u.quickSlider:Show()
    else
      u.quickSlider:Hide()
    end
  end
  local qRowW = CL.UI_W - 2 * CL.PAD - (qMax > 0 and 22 or 4)
  for i, r in ipairs(u.quickRows) do
    local it = qList[u.quickOffset + i]
    r.item = it
    if it then
      r:SetWidth(qRowW)
      local qc = qualityColor(it)
      r.nameText:SetText(it.name)
      r.nameText:SetTextColor(qc[1], qc[2], qc[3])
      r.metaText:SetText(it.bossLabel or describeTag(it))
      local has = (it.itemID and trackedId[it.itemID]) or trackedName[it.key]
      r.plusText:SetText(has and "Added" or "+")
      if has then r.plusText:SetTextColor(0.50, 0.90, 0.50) else r.plusText:SetTextColor(1, 0.84, 0.32) end
      if ui and ui.markRow then ui.markRow(r, i % 2 == 0) end
      r:Show()
    else
      r:Hide()
    end
  end

  -- Draw Active Chase List rows
  if u.activeHeader then
    u.activeHeader:SetText("Your Chase List (" .. #active .. ")")
  end
  local aMax = max(0, #active - CL.ACTIVE_VIS)
  u.activeOffset = max(0, min(u.activeOffset or 0, aMax))
  if u.activeSlider then
    if aMax > 0 then
      u.activeSlider:SetMinMaxValues(0, aMax)
      u.activeSlider:SetValue(u.activeOffset)
      u.activeSlider:Show()
    else
      u.activeSlider:Hide()
    end
  end
  if u.emptyText then
    if #active == 0 then u.emptyText:Show() else u.emptyText:Hide() end
  end
  local aRowW = CL.UI_W - 2 * CL.PAD - (aMax > 0 and 22 or 4)
  for i, r in ipairs(u.activeRows) do
    local entry = active[u.activeOffset + i]
    r.entry = entry
    if entry then
      r:SetWidth(aRowW)
      r.icon:SetTexture(CL.itemIcon(entry))
      local qc = qualityColor(entry)
      r.nameText:SetText(entry.name)
      r.nameText:SetTextColor(qc[1], qc[2], qc[3])
      r.tagText:SetText(describeTag(entry))
      if entry.source == "oneforall" then
        if r.sourceTag then r.sourceTag:Show() end
        if r.delBtn then r.delBtn:Hide() end
      else
        if r.sourceTag then r.sourceTag:Hide() end
        if r.delBtn then r.delBtn:Show() end
      end
      if ui and ui.markRow then ui.markRow(r, i % 2 == 0) end
      r:Show()
    else
      r:Hide()
    end
  end

  if u.ofaCheck then
    u.ofaCheck:SetChecked(CL.isOneForAllEnabled())
  end
  u.drawing = false
end

function CL.toggleUI(beside)
  local u = CL.makeUI()
  if not u or not u.frame then return "Chase Loot window cannot be made here." end
  if u.frame:IsShown() then
    u.frame:Hide()
    return nil
  end
  return CL.showUI(beside)
end

-- Opens the window (beside another of ours) if it isn't open.
function CL.showUI(beside)
  local u = CL.makeUI()
  if not u or not u.frame then return "Chase Loot window cannot be made here." end
  if beside then placeBeside(u.frame, beside) end
  CL.hookItemClicks()
  CL.drawUI()
  u.frame:Show()
  CL.readJournal()
  return nil
end

return CL
