-- FantasyForce Chase Loot Selector, Optional Read-Only OneForAll Bridge, and Clickable [Item Link] RP Weaving.
-- Loaded right after RpEnemyLore.lua in FantasyForce.toc so pure data, catalog, OneForAll bridge, and hyperlink-safe
-- formatting are available to RpLines.lua; UI creation resolves ns.ff / ns.rp lazily when opened.
--
-- Features:
--   1. Built-in per-character Chase List (FantasyForceCharDB.rpChase = { items = { ... }, useOneForAll = true }).
--   2. Curated Classic Boss-Loot Catalog (CL.CATALOG, 58 iconic Classic dungeon & raid drops) auto-tagging bossKey
--      (matching RpEnemyLore.lua EL.BOSSES) and zoneKey (matching RpZoneLines.lua ZL.LINES).
--   3. Optional Read-Only OneForAll Bridge (CL.readOneForAll) with zero hard dependency and zero mutation.
--   4. 13-voice hand-crafted RP pools (CL.LINES.boss & CL.LINES.wish) with {item} clickable hyperlink preservation:
--      race accents run ONLY on prose while {item} and {boss} remain untouched placeholders, then exact live raw
--      hyperlinks are substituted after accenting with safe byte-limit fallback to plain [Item Name].
--   5. /rp chase slash commands + lightweight Obsidian & Antique-Gold Chase List UI (Quick Pick + bag drag-drop).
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

local function normKey(s)
  return (strlower(trim(s)):gsub("%s+", " "))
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
  local clean = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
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
}

-- ============================================= CURATED CLASSIC LOOT CATALOG ==
-- Maps itemID (number) AND lowercase item name -> { itemID, name, bossKey, zoneKey, bossLabel, quality }.
-- bossKey aligns with RpEnemyLore.lua EL.BOSSES; zoneKey aligns with RpZoneLines.lua ZL.LINES.

local RAW_CATALOG = {
  -- Scholomance (Darkmaster Gandling)
  { 13937, "Headmaster's Charge",                        "gandling",           "scholomance", "Darkmaster Gandling",        4 },
  { 13964, "Witchblade",                                 "gandling",           "scholomance", "Darkmaster Gandling",        3 },

  -- Stratholme (Baron Rivendare)
  { 13335, "Deathcharger's Reins",                       "rivendare",          "stratholme",  "Baron Rivendare",            4 },
  { 13505, "Runeblade of Baron Rivendare",               "rivendare",          "stratholme",  "Baron Rivendare",            4 },
  { 13353, "Book of the Dead",                           "rivendare",          "stratholme",  "Baron Rivendare",            4 },
  { 13340, "Cape of the Black Baron",                    "rivendare",          "stratholme",  "Baron Rivendare",            3 },
  { 13375, "Crest of Retribution",                       "rivendare",          "stratholme",  "Baron Rivendare",            3 },

  -- Blackrock Spire (Drakkisath & Rend)
  { 12592, "Blackblade of Shahram",                      "drakkisath",         "blackrock",   "General Drakkisath",         4 },
  { 12602, "Draconian Deflector",                        "drakkisath",         "blackrock",   "General Drakkisath",         3 },
  { 12939, "Dal'Rend's Tribal Guardian",                 "rend",               "blackrock",   "Warchief Rend Blackhand",    3 },
  { 12940, "Dal'Rend's Sacred Charge",                   "rend",               "blackrock",   "Warchief Rend Blackhand",    3 },
  { 12930, "Briarwood Reed",                             "rend",               "blackrock",   "Warchief Rend Blackhand",    3 },

  -- Blackrock Depths (Emperor Dagran Thaurissan)
  { 11815, "Hand of Justice",                            "thaurissan",         "blackrock",   "Emperor Dagran Thaurissan",  3 },
  { 11726, "Savage Gladiator Chain",                     "thaurissan",         "blackrock",   "Emperor Dagran Thaurissan",  4 },
  { 11924, "Robes of the Royal Crown",                   "thaurissan",         "blackrock",   "Emperor Dagran Thaurissan",  3 },
  { 11684, "Ironfoe",                                    "thaurissan",         "blackrock",   "Emperor Dagran Thaurissan",  4 },

  -- Molten Core (Ragnaros / Garr / Baron Geddon / Magmadar / Majordomo)
  { 17103, "Azuresong Mageblade",                        "ragnaros",           "moltencore",  "Ragnaros",                   4 },
  { 18820, "Talisman of Ephemeral Power",                "geddon",             "moltencore",  "Baron Geddon",               4 },
  { 18842, "Staff of Dominance",                         "ragnaros",           "moltencore",  "Ragnaros",                   4 },
  { 18832, "Brutality Blade",                            "garr",               "moltencore",  "Garr",                       4 },
  { 17182, "Sulfuras, Hand of Ragnaros",                 "ragnaros",           "moltencore",  "Ragnaros",                   5 },
  { 17204, "Eye of Sulfuras",                            "ragnaros",           "moltencore",  "Ragnaros",                   5 },
  { 19019, "Thunderfury, Blessed Blade of the Windseeker", "garr",             "moltencore",  "Garr",                       5 },
  { 18563, "Bindings of the Windseeker",                 "geddon",             "moltencore",  "Baron Geddon",               5 },
  { 18564, "Bindings of the Windseeker (Right)",         "garr",               "moltencore",  "Garr",                       5 },
  { 17076, "Bonereaver's Edge",                          "ragnaros",           "moltencore",  "Ragnaros",                   4 },
  { 18822, "Obsidian Edged Blade",                       "magmadar",           "moltencore",  "Magmadar",                   4 },
  { 18803, "Finkle's Lava Dredger",                      "majordomo",          "moltencore",  "Majordomo Executus",         4 },

  -- Onyxia's Lair
  { 18422, "Head of Onyxia",                             "onyxia",             "dragonlair",  "Onyxia",                     4 },
  { 17078, "Sapphiron Drape",                            "onyxia",             "dragonlair",  "Onyxia",                     4 },
  { 16921, "Halo of Transcendence",                      "onyxia",             "dragonlair",  "Onyxia",                     4 },
  { 17068, "Deathbringer",                               "onyxia",             "dragonlair",  "Onyxia",                     4 },

  -- Blackwing Lair (Nefarian / Chromaggus / Vaelastrasz)
  { 19356, "Staff of the Shadow Flame",                  "nefarian",           "dragonlair",  "Nefarian",                   4 },
  { 19379, "Neltharion's Tear",                          "nefarian",           "dragonlair",  "Nefarian",                   4 },
  { 19360, "Lok'amir il Romathis",                       "nefarian",           "dragonlair",  "Nefarian",                   4 },
  { 19375, "Mish'undare, Circlet of the Mind Flayer",    "nefarian",           "dragonlair",  "Nefarian",                   4 },
  { 19364, "Ashkandi, Greatsword of the Brotherhood",    "nefarian",           "dragonlair",  "Nefarian",                   4 },
  { 19352, "Chromatically Tempered Sword",               "chromaggus",         "dragonlair",  "Chromaggus",                 4 },
  { 19387, "Chromatic Boots",                            "chromaggus",         "dragonlair",  "Chromaggus",                 4 },
  { 19339, "Mind Quickening Gem",                        "vaelastrasz",        "dragonlair",  "Vaelastrasz the Corrupt",    4 },

  -- Zul'Gurub (Hakkar & Bloodlord Mandokir)
  { 19854, "Zin'rokh, Destroyer of Worlds",              "hakkar",             "trolltemple", "Hakkar the Soulflayer",      4 },
  { 19857, "Cloak of Consumption",                       "hakkar",             "trolltemple", "Hakkar the Soulflayer",      4 },
  { 19872, "Swift Razzashi Raptor",                      "mandokir",           "trolltemple", "Bloodlord Mandokir",         4 },

  -- Ahn'Qiraj (C'Thun & Twin Emperors)
  { 21581, "Gauntlets of Annihilation",                  "cthun",              "ahnqiraj",    "C'Thun",                     4 },
  { 21273, "Blessed Qiraji Acolyte Staff",               "cthun",              "ahnqiraj",    "C'Thun",                     4 },
  { 22732, "Mark of C'Thun",                             "cthun",              "ahnqiraj",    "C'Thun",                     4 },
  { 21126, "Death's Sting",                              "cthun",              "ahnqiraj",    "C'Thun",                     4 },
  { 21620, "Ring of the Martyr",                         "twin_emperors",      "ahnqiraj",    "Twin Emperors",              4 },
  { 21597, "Royal Scepter of Vek'lor",                   "twin_emperors",      "ahnqiraj",    "Twin Emperors",              4 },

  -- Naxxramas (Kel'Thuzad / Sapphiron / Loatheb)
  { 22798, "Might of Menethil",                          "kelthuzad",          "naxxramas",   "Kel'Thuzad",                 4 },
  { 22800, "Brimstone Staff",                            "loatheb",            "naxxramas",   "Loatheb",                    4 },
  { 23054, "Gressil, Dawn of Ruin",                      "kelthuzad",          "naxxramas",   "Kel'Thuzad",                 4 },
  { 22589, "Atiesh, Greatstaff of the Guardian",         "kelthuzad",          "naxxramas",   "Kel'Thuzad",                 5 },
  { 23041, "Slayer's Crest",                             "sapphiron",          "naxxramas",   "Sapphiron",                  4 },
  { 23049, "Sapphiron's Left Eye",                       "sapphiron",          "naxxramas",   "Sapphiron",                  4 },
  { 22691, "Corrupted Ashbringer",                       "kelthuzad",          "naxxramas",   "Kel'Thuzad",                 4 },

  -- Iconic Leveling Dungeon Drops (SM, SFK, Deadmines, Maraudon, Sunken Temple)
  {  7717, "Ravager",                                    "herod",              "scarlet",     "Herod",                      3 },
  {  7719, "Raging Berserker's Helm",                    "herod",              "scarlet",     "Herod",                      3 },
  {  7720, "Whitemane's Chapeau",                        "mograine_whitemane", "scarlet",     "High Inquisitor Whitemane",  3 },
  {  7722, "Triune Amulet",                              "mograine_whitemane", "scarlet",     "High Inquisitor Whitemane",  3 },
  {  6324, "Robes of Arugal",                            "arugal",             "dungeon",     "Archmage Arugal",            3 },
  {  6220, "Meteor Shard",                               "arugal",             "dungeon",     "Archmage Arugal",            3 },
  {  5191, "Cruel Barb",                                 "vancleef",           "dungeon",     "Edwin VanCleef",             3 },
  { 10399, "Blackened Defias Armor",                     "vancleef",           "dungeon",     "Edwin VanCleef",             3 },
  { 17780, "Blade of Eternal Darkness",                  "theradras",          "dungeon",     "Princess Theradras",         4 },
  { 17713, "Blackstone Ring",                            "theradras",          "dungeon",     "Princess Theradras",         3 },
  { 10847, "Dragon's Call",                              "eranikus",           "trolltemple", "Shade of Eranikus",          4 },
}

-- Classic raids not yet open on WoW Forever (Dec 2026: Barrow Deeps, Hyjal Summit, and Onyxia's Lair are live;
-- Molten Core opens Summer 2027, followed by BWL, ZG, AQ, and Naxx). Kept in CL.CATALOG for lookup/search, hidden
-- from default Quick Pick browsing so only live drops appear first.
local UNRELEASED_ZONES = { moltencore = true, ahnqiraj = true, naxxramas = true }
local UNRELEASED_BOSSES = { nefarian = true, chromaggus = true, vaelastrasz = true, hakkar = true, mandokir = true }

CL.CATALOG = {}
CL.CATALOG_LIST = {}
for _, row in ipairs(RAW_CATALOG) do
  local entry = {
    itemID = row[1],
    name = row[2],
    bossKey = row[3],
    zoneKey = row[4],
    bossLabel = row[5],
    quality = row[6] or 4,
    unreleased = (UNRELEASED_ZONES[row[4]] or UNRELEASED_BOSSES[row[3]]) and true or false,
  }
  if entry.itemID then CL.CATALOG[entry.itemID] = entry end
  CL.CATALOG[strlower(entry.name)] = entry
  CL.CATALOG_LIST[#CL.CATALOG_LIST + 1] = entry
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

function CL.itemIcon(entry)
  local id = type(entry) == "table" and tonumber(entry.itemID) or tonumber(entry)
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
--   1. Live C_Item.GetItemInfo / GetItemInfo hyperlink (real clickable WoW item link)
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
    itemID = itemID or cat.itemID
    name = name or cat.name
  end

  if itemID then
    local liveName, liveLink = liveItemInfo(itemID)
    if liveName and (not name or name == "") then name = liveName end
    if isValidItemLink(liveLink) and not isValidItemLink(link) then link = liveLink end
    if not name or name == "" then name = "Item #" .. tostring(itemID) end
  elseif name and name ~= "" then
    local liveName, liveLink = liveItemInfo(name)
    if isValidItemLink(liveLink) then
      local lid, lname = extractLinkInfo(liveLink)
      itemID = itemID or lid
      name = liveName or lname or name
      link = link or liveLink
      if not cat and itemID then cat = CL.CATALOG[itemID] end
    end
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
  }, nil
end

function CL.addItem(rawInput, charDB, opts)
  local entry, err = buildEntry(rawInput, opts)
  if not entry then return nil, err end
  local items = CL.manualItems(charDB)
  local keyName = normKey(entry.name)
  for _, existing in ipairs(items) do
    local sameId = entry.itemID and existing.itemID and tonumber(existing.itemID) == tonumber(entry.itemID)
    local sameName = keyName ~= "" and normKey(existing.name) == keyName
    if sameId or sameName then
      if isValidItemLink(entry.link) then existing.link = entry.link end
      if entry.itemID and not existing.itemID then existing.itemID = entry.itemID end
      if entry.bossKey and not existing.bossKey then existing.bossKey = entry.bossKey end
      if entry.zoneKey and not existing.zoneKey then existing.zoneKey = entry.zoneKey end
      if entry.bossLabel and not existing.bossLabel then existing.bossLabel = entry.bossLabel end
      return existing, nil, true
    end
  end
  items[#items + 1] = entry
  return entry, nil, false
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
        source = "manual",
        manualIndex = i,
      }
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

-- Helper to filter chase items matching a bossKey or zoneKey.
function CL.matchingItems(items, bossKey, zoneKey)
  local bossHits, zoneHits = {}, {}
  for _, it in ipairs(type(items) == "table" and items or {}) do
    if bossKey and it.bossKey and it.bossKey == bossKey then
      bossHits[#bossHits + 1] = it
    elseif zoneKey and it.zoneKey and it.zoneKey == zoneKey then
      zoneHits[#zoneHits + 1] = it
    end
  end
  return bossHits, zoneHits
end

-- ========================================================= SLASH COMMANDS ==

local function describeTag(entry)
  local parts = {}
  if entry.bossLabel and entry.bossLabel ~= "" then
    parts[#parts + 1] = entry.bossLabel
  elseif entry.bossKey and entry.bossKey ~= "" then
    parts[#parts + 1] = entry.bossKey
  end
  if entry.zoneKey and CL.ZONE_LABELS[entry.zoneKey] then
    parts[#parts + 1] = CL.ZONE_LABELS[entry.zoneKey]
  elseif entry.zoneKey and entry.zoneKey ~= "" then
    parts[#parts + 1] = entry.zoneKey
  end
  return #parts > 0 and table.concat(parts, ", ") or "General /rp wish"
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

  -- Default: add item by link, itemID, or item name
  local entry, err, existed = CL.addItem(arg)
  if not entry then return "Chase list: " .. tostring(err) end
  CL.drawUI()
  local verb = existed and "updated " or "added "
  return "Chase list: " .. verb .. CL.resolveLink(entry) .. " (" .. describeTag(entry) .. ")."
end

-- ============================================== LIGHTWEIGHT CHASE LIST UI ==
-- Obsidian + antique-gold Warcraft panel matching RpWheelSpells.lua / RpChat.lua.
-- Opened via /rp chase or the "Chase Loot" button in the RP Editor. Zero UISpecialFrames writes, zero Blizzard hooks.

CL.UI_W = 392
CL.UI_H = 446
CL.PAD = 10
CL.QUICK_ROW = 22
CL.QUICK_VIS = 5
CL.ACTIVE_ROW = 26
CL.ACTIVE_VIS = 5

local QUALITY_COLORS = {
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
    u.status:SetText(msg or "Click a Quick Pick, paste a link, or drag an item from your bags.")
  end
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
  CL.setStatus((existed and "Already chasing " or "Added ") .. entry.name .. " (" .. describeTag(entry) .. ").")
  return true
end

local function filterCatalog(query)
  local q = normKey(query)
  local live, later = {}, {}
  for _, it in ipairs(CL.CATALOG_LIST) do
    local ok = (q == "" and not it.unreleased)
    if q ~= "" then
      local zoneName = CL.ZONE_LABELS[it.zoneKey] or it.zoneKey or ""
      ok = strlower(it.name):find(q, 1, true)
        or strlower(it.bossLabel or ""):find(q, 1, true)
        or strlower(zoneName):find(q, 1, true)
        or (it.itemID and tostring(it.itemID):find(q, 1, true))
    end
    if ok then
      if it.unreleased then later[#later + 1] = it else live[#live + 1] = it end
    end
  end
  for _, it in ipairs(later) do live[#live + 1] = it end
  return live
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
    "Paste or Shift-click an item link, enter an item ID (e.g. 13937), or type an item name.", "Add item")
  local function submitAdd()
    local raw = addBox and trim(safeCall(addBox.GetText, addBox)) or ""
    if raw == "" then
      CL.setStatus("Type an item name, ID, or paste a link first.")
      return
    end
    local entry, err, existed = CL.addItem(raw)
    if not entry then
      CL.setStatus(tostring(err))
      return
    end
    if addBox then addBox:SetText("") end
    CL.drawUI()
    CL.setStatus((existed and "Updated " or "Added ") .. entry.name .. " (" .. describeTag(entry) .. ").")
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

  -- 2. Searchable Quick Pick Classic Drops
  local qHeadY = -60
  local qTitle = pg:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  qTitle:SetPoint("TOPLEFT", pg, "TOPLEFT", PAD + 2, qHeadY - 4)
  qTitle:SetText("Quick Pick Classic Drops")
  qTitle:SetTextColor(0.95, 0.82, 0.45)

  local qSearch = ui.inputBox(pg, PAD + 158, qHeadY, innerW - 158, 60,
    "Filter iconic Classic drops by item, boss, or dungeon.", "Filter drops")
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
      u.quickOffset = max(0, u.quickOffset - d)
      CL.drawUI()
    end)
  end
  u.quickWell = qWell or pg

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
      r.metaText:SetPoint("RIGHT", r, "RIGHT", -36, 0)
      r.metaText:SetJustifyH("RIGHT")
      r.plusText = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      r.plusText:SetPoint("RIGHT", r, "RIGHT", -6, 0)
      r.plusText:SetJustifyH("RIGHT")
      r:SetScript("OnEnter", function(self)
        self.hoverFill:Show()
        self.hoverBar:Show()
      end)
      r:SetScript("OnLeave", function(self)
        self.hoverFill:Hide()
        self.hoverBar:Hide()
        hideTooltip()
      end)
      r:SetScript("OnMouseWheel", function(_, d)
        u.quickOffset = max(0, u.quickOffset - d)
        CL.drawUI()
      end)
      r:SetScript("OnClick", function(self)
        if not self.item then return end
        local added, _, existed = CL.addItem(self.item.itemID or self.item.name)
        if added then
          CL.drawUI()
          CL.setStatus((existed and "Already chasing " or "Added ") .. added.name .. " (" .. describeTag(added) .. ").")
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
  local qList = filterCatalog(u.quickQuery)
  u.quickFiltered = qList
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
      local qc = QUALITY_COLORS[it.quality] or QUALITY_COLORS[4]
      r.nameText:SetText(it.name)
      r.nameText:SetTextColor(qc[1], qc[2], qc[3])
      r.metaText:SetText(it.bossLabel or describeTag(it))
      local has = trackedId[it.itemID] or trackedName[normKey(it.name)]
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
      local cat = CL.lookupCatalog(entry.itemID or entry.name)
      local qc = QUALITY_COLORS[(cat and cat.quality) or 4] or QUALITY_COLORS[4]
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
  if beside then placeBeside(u.frame, beside) end
  CL.drawUI()
  u.frame:Show()
  return nil
end

return CL
