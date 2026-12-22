-- FantasyForce Group Chat Memory & Inference Item-Link Resolution (RpGroupListen.lua).
-- Passively remembers what current party/raid teammates mention wanting in group chat (or /say from current groupmates),
-- resolves verified Classic & WoW Forever item links across 3 layers (explicit hyperlink, plain-text name, and
-- slot + dungeon + class inference), and supplies 13-voice RP callouts on manual /rp clicks.
--
-- Pure session memory (never persisted to SavedVariables, clears on GROUP_LEFT or solo roster, expires after 1800s).
-- Zero Blizzard frame/table/global writes, zero auto-sent chat messages, secret-value-safe for WoW Forever 12.0.

local _, ns = ...
local GL = (type(ns) == "table" and ns.RpGroupListen) or {}
if type(ns) == "table" then ns.RpGroupListen = GL end

local type, pairs, ipairs, tostring, tonumber, pcall = type, pairs, ipairs, tostring, tonumber, pcall
local strlower, strupper, strsub, strfind = string.lower, string.upper, string.sub, string.find
local tinsert, tremove, tsort = table.insert, table.remove, table.sort

-- ============================================================ CONSTANTS ==

GL.EXPIRE = 1800 -- 30 minutes
GL.MAX_WANTS = 5
GL.LIMIT = 253

GL.CHANCE = {
  wish_target = 0.80,
  wish_group = 0.45,
  social_wish_target = 0.45,
  social_wish_group = 0.25,
  boss_for_ally = 0.35,
  first_timer = 0.40,
  first_timer_target = 0.65,
  quest_helper = 0.35,
  quest_helper_target = 0.55,
}

GL.EVENTS = {
  "CHAT_MSG_PARTY",
  "CHAT_MSG_PARTY_LEADER",
  "CHAT_MSG_RAID",
  "CHAT_MSG_RAID_LEADER",
  "CHAT_MSG_INSTANCE_CHAT",
  "CHAT_MSG_INSTANCE_CHAT_LEADER",
  "CHAT_MSG_SAY",
  "GROUP_LEFT",
  "GROUP_ROSTER_UPDATE",
  "PARTY_MEMBERS_CHANGED",
  "RAID_ROSTER_UPDATE",
  "ZONE_CHANGED_NEW_AREA",
}

-- Session-only memory (never written to SavedVariables).
GL.notes = {}
GL.bagDB = {}

-- ======================================================= SECRET-SAFE API ==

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
  local ok, a, b, c = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c
end

local function nowTime()
  local t = safeCall(GetTime)
  if not isSecret(t) and type(t) == "number" then return t end
  return 0
end

local function trim(s)
  if type(s) ~= "string" then return "" end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Strips -Realm suffix and outer whitespace; returns nil if secret or empty.
function GL.shortName(raw)
  if isSecret(raw) or type(raw) ~= "string" then return nil end
  local s = trim((raw:gsub("%-.*$", "")))
  return s ~= "" and s or nil
end

-- Normalizes text for apostrophe/punctuation-tolerant matching.
function GL.normText(s)
  if isSecret(s) or type(s) ~= "string" then return "" end
  local out = strlower(s)
  out = out:gsub("'", "")
  out = out:gsub("[^%w%s]", " ")
  out = out:gsub("%s+", " ")
  return trim(out)
end

local function hasPhrase(padded, phrase)
  if padded == "" or phrase == "" then return false end
  return strfind(padded, " " .. phrase .. " ", 1, true) ~= nil
end

-- ================================================ VERIFIED LOOT CATALOG ==
-- Every Classic itemID verified against ClassicDB / Wowhead Classic.
-- Brand-new WoW Forever live items (Dec 2026) use id = nil and exact name,
-- resolved at runtime via GetItemInfo(name) with clean "[Exact Name]" fallback.

local ALL_CASTERS = { "MAGE", "PRIEST", "WARLOCK", "DRUID" }
local CLOTH_CASTERS = { "MAGE", "PRIEST", "WARLOCK" }
local HEALERS = { "PRIEST", "DRUID", "SHAMAN", "PALADIN" }
local MELEE_PHYS = { "WARRIOR", "ROGUE", "HUNTER", "DRUID", "SHAMAN", "PALADIN" }

GL.ITEMS = {
  -- ---------------------------------------- Scholomance (Tier 0 Helms + Iconic)
  { id = 16693, name = "Devout Crown", zone = "scholomance", bossKey = "gandling", slot = "head", classes = { "PRIEST" } },
  { id = 16686, name = "Magister's Crown", zone = "scholomance", bossKey = "gandling", slot = "head", classes = { "MAGE" } },
  { id = 16698, name = "Dreadmist Mask", zone = "scholomance", bossKey = "gandling", slot = "head", classes = { "WARLOCK" } },
  { id = 16707, name = "Shadowcraft Cap", zone = "scholomance", bossKey = "gandling", slot = "head", classes = { "ROGUE" } },
  { id = 16720, name = "Wildheart Cowl", zone = "scholomance", bossKey = "gandling", slot = "head", classes = { "DRUID" } },
  { id = 16667, name = "Coif of Elements", zone = "scholomance", bossKey = "gandling", slot = "head", classes = { "SHAMAN" } },
  { id = 16727, name = "Lightforge Helm", zone = "scholomance", bossKey = "gandling", slot = "head", classes = { "PALADIN" } },
  { id = 16677, name = "Beaststalker's Cap", zone = "scholomance", bossKey = "gandling", slot = "head", classes = { "HUNTER" } },
  { id = 16731, name = "Helm of Valor", zone = "scholomance", bossKey = "gandling", slot = "head", classes = { "WARRIOR" } },
  { id = 13937, name = "Headmaster's Charge", zone = "scholomance", bossKey = "gandling", slot = "staff", classes = ALL_CASTERS, aliases = { "headmaster charge", "gandling staff" } },
  { id = 13964, name = "Witchblade", zone = "scholomance", bossKey = "gandling", slot = "dagger", classes = CLOTH_CASTERS },
  { id = 13938, name = "Bonecreeper Stylus", zone = "scholomance", bossKey = "gandling", slot = "wand", classes = CLOTH_CASTERS },
  { id = 18681, name = "Burial Shawl", zone = "scholomance", bossKey = nil, slot = "shoulders", classes = CLOTH_CASTERS },
  { id = 14637, name = "Cadaverous Armor", zone = "scholomance", bossKey = nil, slot = "chest", classes = { "ROGUE", "DRUID", "HUNTER", "WARRIOR" } },

  -- ---------------------------------------- Stratholme (Tier 0 Legs + Iconic)
  { id = 13335, name = "Deathcharger's Reins", zone = "stratholme", bossKey = "rivendare", slot = "mount", classes = { "ANY" }, aliases = { "barons mount", "baron mount", "rivendare mount", "deathcharger", "baron horse" } },
  { id = 13340, name = "Cape of the Black Baron", zone = "stratholme", bossKey = "rivendare", slot = "cloak", classes = { "ROGUE", "HUNTER", "WARRIOR", "DRUID", "SHAMAN" }, aliases = { "baron cape", "black baron cape" } },
  { id = 13346, name = "Robes of the Exalted", zone = "stratholme", bossKey = "rivendare", slot = "chest", classes = { "PRIEST", "DRUID", "PALADIN", "SHAMAN", "MAGE" } },
  { id = 18723, name = "Animated Chain Necklace", zone = "stratholme", bossKey = "ramstein", slot = "neck", classes = HEALERS },
  { id = 12103, name = "Star of Mystaria", zone = "stratholme", bossKey = "balnazzar", slot = "neck", classes = { "MAGE", "WARLOCK" } },
  { id = 13385, name = "Tome of Knowledge", zone = "stratholme", bossKey = "galford", slot = "offhand", classes = ALL_CASTERS },
  { id = 13397, name = "Stoneskin Gargoyle Cape", zone = "stratholme", bossKey = "stonespine", slot = "cloak", classes = { "PALADIN" } },
  { id = 16694, name = "Devout Skirt", zone = "stratholme", bossKey = "rivendare", slot = "legs", classes = { "PRIEST" } },
  { id = 16687, name = "Magister's Leggings", zone = "stratholme", bossKey = "rivendare", slot = "legs", classes = { "MAGE" } },
  { id = 16699, name = "Dreadmist Leggings", zone = "stratholme", bossKey = "rivendare", slot = "legs", classes = { "WARLOCK" } },
  { id = 16709, name = "Shadowcraft Pants", zone = "stratholme", bossKey = "rivendare", slot = "legs", classes = { "ROGUE" } },
  { id = 16719, name = "Wildheart Kilt", zone = "stratholme", bossKey = "rivendare", slot = "legs", classes = { "DRUID" } },
  { id = 16668, name = "Kilt of Elements", zone = "stratholme", bossKey = "rivendare", slot = "legs", classes = { "SHAMAN" } },
  { id = 16728, name = "Lightforge Legplates", zone = "stratholme", bossKey = "rivendare", slot = "legs", classes = { "PALADIN" } },
  { id = 16678, name = "Beaststalker's Pants", zone = "stratholme", bossKey = "rivendare", slot = "legs", classes = { "HUNTER" } },
  { id = 16732, name = "Legplates of Valor", zone = "stratholme", bossKey = "rivendare", slot = "legs", classes = { "WARRIOR" } },

  -- ---------------------------------- Blackrock Spire (Tier 0 Chests + Iconic)
  { id = 16690, name = "Devout Robe", zone = "blackrock_spire", bossKey = "drakkisath", slot = "chest", classes = { "PRIEST" } },
  { id = 16688, name = "Magister's Robes", zone = "blackrock_spire", bossKey = "drakkisath", slot = "chest", classes = { "MAGE" } },
  { id = 16700, name = "Dreadmist Robe", zone = "blackrock_spire", bossKey = "drakkisath", slot = "chest", classes = { "WARLOCK" } },
  { id = 16721, name = "Shadowcraft Tunic", zone = "blackrock_spire", bossKey = "drakkisath", slot = "chest", classes = { "ROGUE" } },
  { id = 16706, name = "Wildheart Vest", zone = "blackrock_spire", bossKey = "drakkisath", slot = "chest", classes = { "DRUID" } },
  { id = 16666, name = "Vest of Elements", zone = "blackrock_spire", bossKey = "drakkisath", slot = "chest", classes = { "SHAMAN" } },
  { id = 16726, name = "Lightforge Breastplate", zone = "blackrock_spire", bossKey = "drakkisath", slot = "chest", classes = { "PALADIN" } },
  { id = 16674, name = "Beaststalker's Tunic", zone = "blackrock_spire", bossKey = "drakkisath", slot = "chest", classes = { "HUNTER" } },
  { id = 16730, name = "Breastplate of Valor", zone = "blackrock_spire", bossKey = "drakkisath", slot = "chest", classes = { "WARRIOR" } },
  { id = 12930, name = "Briarwood Reed", zone = "blackrock_spire", bossKey = "jed", slot = "trinket", classes = { "MAGE", "PRIEST", "WARLOCK", "DRUID", "SHAMAN", "PALADIN" }, aliases = { "briarwood", "jed trinket" } },
  { id = 12940, name = "Dal'Rend's Sacred Charge", zone = "blackrock_spire", bossKey = "rend", slot = "sword", classes = { "WARRIOR", "ROGUE", "HUNTER" }, aliases = { "dal rend", "dalrends", "dal rend mh", "sacred charge" } },
  { id = 12939, name = "Dal'Rend's Tribal Guardian", zone = "blackrock_spire", bossKey = "rend", slot = "offhand", classes = { "WARRIOR", "ROGUE" }, aliases = { "dal rend oh", "tribal guardian" } },
  { id = 12590, name = "Felstriker", zone = "blackrock_spire", bossKey = "rend", slot = "dagger", classes = { "ROGUE", "WARRIOR" } },
  { id = 12592, name = "Blackblade of Shahram", zone = "blackrock_spire", bossKey = "drakkisath", slot = "sword", classes = { "PALADIN" }, aliases = { "shahram" } },
  { id = 12602, name = "Draconian Deflector", zone = "blackrock_spire", bossKey = "drakkisath", slot = "shield", classes = { "WARRIOR", "PALADIN", "SHAMAN" } },
  { id = 12927, name = "Truestrike Shoulders", zone = "blackrock_spire", bossKey = "emberseer", slot = "shoulders", classes = { "ROGUE", "WARRIOR", "HUNTER", "DRUID", "SHAMAN" }, aliases = { "truestrike" } },

  -- -------------------------------------------------------- Blackrock Depths
  { id = 11815, name = "Hand of Justice", zone = "brd", bossKey = "thaurissan", slot = "trinket", classes = MELEE_PHYS, aliases = { "hoj" } },
  { id = 11726, name = "Savage Gladiator Chain", zone = "brd", bossKey = "gorosh", slot = "chest", classes = { "WARRIOR", "HUNTER", "SHAMAN" }, aliases = { "savage gladiator", "sgc" } },
  { id = 11684, name = "Ironfoe", zone = "brd", bossKey = "thaurissan", slot = "mace", classes = { "WARRIOR", "ROGUE", "PALADIN", "SHAMAN" } },
  { id = 11923, name = "The Hammer of Grace", zone = "brd", bossKey = nil, slot = "mace", classes = { "PRIEST", "DRUID" }, aliases = { "hammer of grace" } },
  { id = 11932, name = "Guiding Stave of Wisdom", zone = "brd", bossKey = "thaurissan", slot = "staff", classes = ALL_CASTERS },
  { id = 11822, name = "Omnicast Boots", zone = "brd", bossKey = "argelmach", slot = "boots", classes = CLOTH_CASTERS },
  { id = 11810, name = "Force of Will", zone = "brd", bossKey = "angerforge", slot = nil, classes = {} },

  -- --------------------------------------------------------------- Dire Maul
  { id = 18500, name = "Tarnished Elven Ring", zone = "dire_maul", bossKey = "gordok", slot = "ring", classes = { "HUNTER", "ROGUE", "WARRIOR", "DRUID", "SHAMAN" }, aliases = { "elven ring", "tribute ring" } },
  { id = 18534, name = "Rod of the Ogre Magi", zone = "dire_maul", bossKey = "gordok", slot = "staff", classes = ALL_CASTERS, aliases = { "ogre magi staff" } },
  { id = 18523, name = "Brightly Glowing Stone", zone = "dire_maul", bossKey = "gordok", slot = "offhand", classes = { "PRIEST", "MAGE", "WARLOCK", "DRUID", "PALADIN", "SHAMAN" } },
  { id = 18499, name = "Barrier Shield", zone = "dire_maul", bossKey = "gordok", slot = "shield", classes = { "WARRIOR", "PALADIN", "SHAMAN" } },
  { id = 18371, name = "Mindtap Talisman", zone = "dire_maul", bossKey = "kalendris", slot = "trinket", classes = { "PRIEST", "MAGE", "WARLOCK", "DRUID", "SHAMAN", "PALADIN" } },
  { id = 18520, name = "Barbarous Blade", zone = "dire_maul", bossKey = "gordok", slot = "sword", classes = { "WARRIOR", "HUNTER", "PALADIN" } },

  -- -------------------------------------------------------- Scarlet Monastery
  { id = 7720, name = "Whitemane's Chapeau", zone = "scarlet", bossKey = "mograine_whitemane", slot = "head", classes = ALL_CASTERS, aliases = { "whitemane hat", "whitemane helm" } },
  { id = 7719, name = "Raging Berserker's Helm", zone = "scarlet", bossKey = "herod", slot = "head", classes = { "WARRIOR", "PALADIN", "SHAMAN", "HUNTER" }, aliases = { "herod helm" } },
  { id = 7718, name = "Herod's Shoulder", zone = "scarlet", bossKey = "herod", slot = "shoulders", classes = { "WARRIOR", "PALADIN", "SHAMAN", "HUNTER" }, aliases = { "herod shoulders" } },
  { id = 7717, name = "Ravager", zone = "scarlet", bossKey = "herod", slot = "axe", classes = { "WARRIOR", "PALADIN", "SHAMAN", "HUNTER" } },
  { id = 7713, name = "Illusionary Rod", zone = "scarlet", bossKey = "doan", slot = "staff", classes = ALL_CASTERS },
  { id = 7722, name = "Triune Amulet", zone = "scarlet", bossKey = "mograine_whitemane", slot = "neck", classes = { "PRIEST", "MAGE", "WARLOCK", "DRUID", "SHAMAN", "PALADIN" } },

  -- ------------------------------------ SFK, Deadmines, Maraudon, Sunken Temple
  { id = 6324, name = "Robes of Arugal", zone = "sfk", bossKey = "arugal", slot = "chest", classes = ALL_CASTERS, aliases = { "arugal robe", "arugal robes" } },
  { id = 6318, name = "Odo's Ley Staff", zone = "sfk", bossKey = "odo", slot = "staff", classes = ALL_CASTERS },
  { id = 5191, name = "Cruel Barb", zone = "deadmines", bossKey = "vancleef", slot = "sword", classes = { "ROGUE", "WARRIOR", "HUNTER" } },
  { id = 5201, name = "Emberstone Staff", zone = "deadmines", bossKey = "greenskin", slot = "staff", classes = ALL_CASTERS },
  { id = 5193, name = "Cape of the Brotherhood", zone = "deadmines", bossKey = "vancleef", slot = "cloak", classes = { "ROGUE", "HUNTER", "DRUID", "WARRIOR" } },
  { id = 17780, name = "Blade of Eternal Darkness", zone = "maraudon", bossKey = "theradras", slot = "dagger", classes = CLOTH_CASTERS, aliases = { "boed", "eternal darkness" } },
  { id = 17713, name = "Blackstone Ring", zone = "maraudon", bossKey = "theradras", slot = "ring", classes = MELEE_PHYS },
  { id = 10847, name = "Dragon's Call", zone = "sunken_temple", bossKey = "eranikus", slot = "sword", classes = { "WARRIOR", "ROGUE", "PALADIN" } },

  -- -------------------------------------------------- Onyxia's Lair (Tier 2)
  { id = 16921, name = "Halo of Transcendence", zone = "onyxia", bossKey = "onyxia", slot = "head", classes = { "PRIEST" } },
  { id = 16914, name = "Netherwind Crown", zone = "onyxia", bossKey = "onyxia", slot = "head", classes = { "MAGE" } },
  { id = 16929, name = "Nemesis Skullcap", zone = "onyxia", bossKey = "onyxia", slot = "head", classes = { "WARLOCK" } },
  { id = 16908, name = "Bloodfang Hood", zone = "onyxia", bossKey = "onyxia", slot = "head", classes = { "ROGUE" } },
  { id = 16900, name = "Stormrage Cover", zone = "onyxia", bossKey = "onyxia", slot = "head", classes = { "DRUID" } },
  { id = 16947, name = "Helmet of Ten Storms", zone = "onyxia", bossKey = "onyxia", slot = "head", classes = { "SHAMAN" } },
  { id = 16955, name = "Judgement Crown", zone = "onyxia", bossKey = "onyxia", slot = "head", classes = { "PALADIN" } },
  { id = 16939, name = "Dragonstalker's Helm", zone = "onyxia", bossKey = "onyxia", slot = "head", classes = { "HUNTER" } },
  { id = 16963, name = "Helm of Wrath", zone = "onyxia", bossKey = "onyxia", slot = "head", classes = { "WARRIOR" } },
  { id = 17075, name = "Vis'kag the Bloodletter", zone = "onyxia", bossKey = "onyxia", slot = "sword", classes = { "WARRIOR", "ROGUE", "PALADIN" }, aliases = { "viskag" } },
  { id = 17068, name = "Deathbringer", zone = "onyxia", bossKey = "onyxia", slot = "axe", classes = { "WARRIOR", "SHAMAN" } },
  { id = 17078, name = "Sapphiron Drape", zone = "onyxia", bossKey = "onyxia", slot = "cloak", classes = ALL_CASTERS },

  -- ---------------------------- WoW Forever (Dec 2026 live: id = nil, GetItemInfo(name))
  -- Blackmaw Hold
  { id = nil, name = "Cowl of Dark Ambition", zone = "blackmaw_hold", bossKey = "unbound_spirit", slot = "head", classes = CLOTH_CASTERS },
  { id = nil, name = "Impish Chain Hood", zone = "blackmaw_hold", bossKey = "impaan", slot = "head", classes = { "SHAMAN", "HUNTER" } },
  { id = nil, name = "Horns of Varrox", zone = "blackmaw_hold", bossKey = "varrox", slot = "head", classes = { "DRUID", "ROGUE" } },
  { id = nil, name = "Robes of Dark Summons", zone = "blackmaw_hold", bossKey = "impaan", slot = "chest", classes = CLOTH_CASTERS },
  { id = nil, name = "Burnished Pridescales", zone = "blackmaw_hold", bossKey = "unbound_spirit", slot = "chest", classes = { "WARRIOR", "PALADIN" } },
  { id = nil, name = "Bleak Eye Shoulderplates", zone = "blackmaw_hold", bossKey = "varrox", slot = "shoulders", classes = { "WARRIOR", "PALADIN" } },
  { id = nil, name = "Trousers of the Ebon Giant", zone = "blackmaw_hold", bossKey = "blackmaw_behemoth", slot = "legs", classes = CLOTH_CASTERS },
  { id = nil, name = "Flameslash Crescent", zone = "blackmaw_hold", bossKey = "impaan", slot = "axe", classes = { "WARRIOR", "PALADIN", "SHAMAN" } },
  { id = nil, name = "Flamebreak Talisman", zone = "blackmaw_hold", bossKey = "unbound_spirit", slot = "trinket", classes = ALL_CASTERS },
  { id = nil, name = "Behemoth Bones", zone = "blackmaw_hold", bossKey = "blackmaw_behemoth", slot = "trinket", classes = { "WARRIOR", "ROGUE", "HUNTER", "SHAMAN", "PALADIN" } },
  { id = nil, name = "Truesight Rifle", zone = "blackmaw_hold", bossKey = nil, slot = "gun", classes = { "HUNTER" } },

  -- Shaper's Terrace
  { id = nil, name = "Nanaya's Control Spire", zone = "shapers_terrace", bossKey = "nanaya", slot = "staff", classes = ALL_CASTERS, aliases = { "control spire", "nanaya spire" } },
  { id = nil, name = "Tooth of the Matriarch", zone = "shapers_terrace", bossKey = "direhorn_matriarch", slot = "dagger", classes = { "ROGUE", "HUNTER", "DRUID" } },
  { id = nil, name = "Deep Jungle Rifle", zone = "shapers_terrace", bossKey = "thunderhoof", slot = "gun", classes = { "HUNTER" } },
  { id = nil, name = "Bolt's Charged Eyeball", zone = "shapers_terrace", bossKey = "bolt", slot = "trinket", classes = { "MAGE", "PRIEST", "WARLOCK", "SHAMAN", "DRUID" } },
  { id = nil, name = "Regal Direhorn Drape", zone = "shapers_terrace", bossKey = "direhorn_matriarch", slot = "cloak", classes = { "WARRIOR", "ROGUE", "HUNTER", "PALADIN" } },
  { id = nil, name = "Scaleguard Scimitar", zone = "shapers_terrace", bossKey = nil, slot = "sword", classes = { "WARRIOR", "ROGUE", "PALADIN" } },
  { id = nil, name = "Legplates of Reinforced Crystal", zone = "shapers_terrace", bossKey = nil, slot = "legs", classes = { "WARRIOR", "PALADIN" } },
  { id = nil, name = "Leggings of Curation", zone = "shapers_terrace", bossKey = nil, slot = "legs", classes = { "PRIEST", "DRUID", "SHAMAN", "MAGE" } },
  { id = nil, name = "Sparklance Wand", zone = "shapers_terrace", bossKey = nil, slot = "wand", classes = CLOTH_CASTERS },

  -- Barrow Deeps
  { id = nil, name = "Crystalstring Hornbow", zone = "barrow_deeps", bossKey = "chillhowl", slot = "bow", classes = { "HUNTER" } },
  { id = nil, name = "Ring of Violet Diamonds", zone = "barrow_deeps", bossKey = "amethrax", slot = "ring", classes = { "MAGE", "PRIEST", "WARLOCK", "DRUID", "SHAMAN" } },
  { id = nil, name = "Crystalline Rampart", zone = "barrow_deeps", bossKey = "amethrax", slot = "shield", classes = { "WARRIOR", "PALADIN", "SHAMAN" } },
  { id = nil, name = "Breastplate of the Drowned Moon", zone = "barrow_deeps", bossKey = "well_of_sorrow", slot = "chest", classes = { "WARRIOR", "PALADIN" } },
  { id = nil, name = "Garb of Endless Gleam", zone = "barrow_deeps", bossKey = "amethrax", slot = "chest", classes = CLOTH_CASTERS },
  { id = nil, name = "Blackmaw Chopper", zone = "barrow_deeps", bossKey = "tangleclaw", slot = "axe", classes = { "WARRIOR", "SHAMAN" } },
  { id = nil, name = "Broodweaver's Sabatons", zone = "barrow_deeps", bossKey = "khalith", slot = "boots", classes = { "WARRIOR", "PALADIN", "HUNTER", "SHAMAN" } },

  -- Hyjal Summit
  { id = nil, name = "Taldramir, the Whispering Wood", zone = "hyjal_summit", bossKey = nil, slot = "staff", classes = { "PRIEST", "DRUID", "SHAMAN" }, aliases = { "taldramir" } },
  { id = nil, name = "Dreamcaller's Visage", zone = "hyjal_summit", bossKey = nil, slot = "head", classes = ALL_CASTERS },
  { id = nil, name = "Ironoak Breastplate", zone = "hyjal_summit", bossKey = "bandalar", slot = "chest", classes = { "WARRIOR", "PALADIN" } },
  { id = nil, name = "Moonwoven Leggings", zone = "hyjal_summit", bossKey = nil, slot = "legs", classes = ALL_CASTERS },
  { id = nil, name = "Starbreaker Gauntlets", zone = "hyjal_summit", bossKey = nil, slot = "gloves", classes = { "WARRIOR", "PALADIN", "ROGUE" } },
  { id = nil, name = "Votive Ring", zone = "hyjal_summit", bossKey = "bandalar", slot = "ring", classes = { "PRIEST", "MAGE", "WARLOCK", "DRUID", "SHAMAN" } },
  { id = nil, name = "Seed of Eternity", zone = "hyjal_summit", bossKey = "bandalar", slot = "trinket", classes = { "PRIEST", "DRUID", "SHAMAN", "MAGE", "WARLOCK" } },
}

-- Build lookup indexes: GL.INFER_BY_NAME, GL.INFER_BY_ID, GL.INFER_SLOT, and sorted name keys.
GL.INFER_BY_NAME = {}
GL.INFER_BY_ID = {}
GL.INFER_SLOT = {}
local NAME_KEYS = {}

do
  local seenKey = {}
  local function addNameKey(k, entry)
    local nk = GL.normText(k)
    if nk == "" or seenKey[nk] then return end
    seenKey[nk] = true
    GL.INFER_BY_NAME[nk] = entry
    NAME_KEYS[#NAME_KEYS + 1] = nk
  end

  for _, item in ipairs(GL.ITEMS) do
    if item.id then GL.INFER_BY_ID[item.id] = item end
    addNameKey(item.name, item)
    for _, alias in ipairs(item.aliases or {}) do
      addNameKey(alias, item)
    end
    if item.zone and item.slot and type(item.classes) == "table" then
      GL.INFER_SLOT[item.zone] = GL.INFER_SLOT[item.zone] or {}
      local byZone = GL.INFER_SLOT[item.zone]
      for _, cls in ipairs(item.classes) do
        byZone[cls] = byZone[cls] or {}
        if not byZone[cls][item.slot] then
          byZone[cls][item.slot] = item
        end
      end
    end
  end

  tsort(NAME_KEYS, function(a, b)
    if #a ~= #b then return #a > #b end
    return a < b
  end)
end

-- ======================================= DUNGEON, BOSS & SLOT MATCHING ==

GL.DUNGEON_ALIASES = {
  { key = "scholomance", terms = { "scholomance", "scholo", "gandling" } },
  { key = "stratholme", terms = { "stratholme", "ud strat", "live strat", "strat", "rivendare", "baron run", "ramstein", "balnazzar" } },
  { key = "blackrock_spire", terms = { "upper blackrock spire", "lower blackrock spire", "blackrock spire", "ubrs", "lbrs", "spire", "drakkisath", "drakk", "rend" } },
  { key = "brd", terms = { "blackrock depths", "brd", "thaurissan", "angerforge", "gorosh" } },
  { key = "dire_maul", terms = { "dire maul", "dm north", "dm west", "dm east", "dmn", "dmw", "dme", "tribute", "king gordok", "kalendris" } },
  { key = "scarlet", terms = { "scarlet monastery", "scarlet", "cathedral", "cath", "armory", "library", "sm cath", "sm arm", "sm lib", "sm gy", "whitemane", "herod" } },
  { key = "sfk", terms = { "shadowfang keep", "shadowfang", "sfk", "arugal" } },
  { key = "deadmines", terms = { "the deadmines", "deadmines", "vancleef" } },
  { key = "maraudon", terms = { "maraudon", "mara", "theradras" } },
  { key = "sunken_temple", terms = { "temple of atalhakkar", "sunken temple", "atalhakkar", "sunken", "eranikus", "st" } },
  { key = "zul_farrak", terms = { "zul farrak", "zulfarrak", "zf", "ukorz", "gahzrilla", "sandscalp" } },
  { key = "ragefire", terms = { "ragefire chasm", "ragefire", "rfc", "taragaman", "bazzalan" } },
  { key = "wailing_caverns", terms = { "wailing caverns", "wc", "mutanus", "naralex" } },
  { key = "uldaman", terms = { "uldaman", "uld", "ulda", "archaedas" } },
  { key = "gnomeregan", terms = { "gnomeregan", "gnomer", "gnomers", "thermaplugg" } },
  { key = "razorfen_kraul", terms = { "razorfen kraul", "rfk", "charlga" } },
  { key = "razorfen_downs", terms = { "razorfen downs", "rfd", "amnennar" } },
  { key = "blackfathom", terms = { "blackfathom deeps", "blackfathom", "bfd", "akumai" } },
  { key = "stockade", terms = { "the stockade", "stockade", "stocks" } },
  { key = "blackmaw_hold", terms = { "blackmaw hold", "blackmaw", "varrox", "impaan" } },
  { key = "shapers_terrace", terms = { "the shapers terrace", "shapers terrace", "shapers", "terrace", "nanaya", "direhorn matriarch" } },
  { key = "barrow_deeps", terms = { "the barrow deeps", "barrow deeps", "barrow", "chillhowl", "amethrax", "khalith" } },
  { key = "hyjal_summit", terms = { "hyjal summit", "mount hyjal", "hyjal", "bandalar" } },
  { key = "onyxia", terms = { "onyxias lair", "onyxia", "ony" } },
  { key = "molten_core", terms = { "molten core", "mc", "ragnaros", "majordomo", "sulfuron", "garr", "baron geddon" } },
  { key = "bwl", terms = { "blackwing lair", "bwl", "nefarian", "vaelastrasz", "chromaggus", "razorgore" } },
  -- H-4: whole boss names only (Son of Hakkar, the Avatar of Hakkar and the Shade of Jin'do are not ZG's bosses).
  { key = "zul_gurub", terms = { "zulgurub", "zul gurub", "zg", "hakkar the soulflayer", "soulflayer", "mandokir", "jindo the hexxer", "hexxer" } },
  { key = "aq20", terms = { "ruins of ahnqiraj", "ruins of ahn qiraj", "aq20", "ossirian the unscarred", "unscarred" } },
  { key = "aq40", terms = { "temple of ahnqiraj", "temple of ahn qiraj", "ahnqiraj", "aq40", "aq", "cthun" } },
  { key = "naxxramas", terms = { "naxxramas", "naxx", "kelthuzad", "sapphiron", "loatheb", "thaddius" } },
}

local EXTRA_BOSSES = {
  { key = "jed", terms = { "jed runewatcher" } },
  { key = "emberseer", terms = { "pyroguard emberseer", "emberseer" } },
  { key = "gorosh", terms = { "gorosh the dervish", "gorosh" } },
  { key = "angerforge", terms = { "general angerforge", "angerforge" } },
  { key = "argelmach", terms = { "golem lord argelmach", "argelmach" } },
  { key = "ramstein", terms = { "ramstein the gorger", "ramstein" } },
  { key = "balnazzar", terms = { "balnazzar" } },
  { key = "galford", terms = { "archivist galford", "galford" } },
  { key = "stonespine", terms = { "stonespine" } },
  { key = "gordok", terms = { "king gordok" } },
  { key = "kalendris", terms = { "magister kalendris", "kalendris" } },
  { key = "doan", terms = { "arcanist doan", "doan" } },
  { key = "odo", terms = { "odo the blindwatcher" } },
  { key = "greenskin", terms = { "captain greenskin", "greenskin" } },
  { key = "unbound_spirit", terms = { "unbound spirit" } },
  { key = "impaan", terms = { "impaan the imprisoner", "impaan" } },
  { key = "varrox", terms = { "varrox bleakhoof", "varrox" } },
  { key = "blackmaw_behemoth", terms = { "blackmaw behemoth" } },
  { key = "nanaya", terms = { "nanaya" } },
  { key = "direhorn_matriarch", terms = { "direhorn matriarch" } },
  { key = "thunderhoof", terms = { "thunderhoof" } },
  { key = "chillhowl", terms = { "chillhowl" } },
  { key = "khalith", terms = { "khalith the dreadspinner", "khalith" } },
  { key = "amethrax", terms = { "amethrax" } },
  { key = "tangleclaw", terms = { "elder tangleclaw", "tangleclaw" } },
  { key = "well_of_sorrow", terms = { "well of sorrow" } },
  { key = "bandalar", terms = { "bandalar" } },
}

local EXACT_BOSSES = {
  bolt = "bolt",
}

function GL.matchBoss(name)
  if isSecret(name) or type(name) ~= "string" or name == "" then return nil end
  local EL = type(ns) == "table" and ns.RpEnemyLore
  if EL and type(EL.matchBoss) == "function" then
    local hit = EL.matchBoss(name)
    if hit then return hit end
  end
  local norm = GL.normText(name)
  if norm == "" then return nil end
  if EXACT_BOSSES[norm] then return EXACT_BOSSES[norm] end
  local padded = " " .. norm .. " "
  for _, entry in ipairs(EXTRA_BOSSES) do
    for _, term in ipairs(entry.terms) do
      if norm == term or hasPhrase(padded, term) then return entry.key end
    end
  end
  return nil
end

function GL.detectDungeon(text)
  local norm = GL.normText(text)
  if norm == "" then return nil end
  local padded = " " .. norm .. " "
  for _, entry in ipairs(GL.DUNGEON_ALIASES) do
    for _, term in ipairs(entry.terms) do
      if hasPhrase(padded, term) then return entry.key end
    end
  end
  return nil
end

local SLOT_RULES = {
  { slot = "head", words = { "helm", "helmet", "headpiece", "head", "hat", "crown", "cowl", "cap", "hood", "mask", "coif", "chapeau", "visage" } },
  { slot = "chest", words = { "chestguard", "breastplate", "chest", "robes", "robe", "tunic", "vest", "garb" } },
  { slot = "shoulders", words = { "shoulderplates", "shoulders", "shoulder", "pauldrons", "mantle", "shawl" } },
  { slot = "legs", words = { "legplates", "leggings", "trousers", "legs", "pants", "kilt", "skirt" } },
  { slot = "boots", words = { "sabatons", "boots", "feet", "treads", "sandals" } },
  { slot = "gloves", words = { "gauntlets", "gloves", "hands" } },
  { slot = "belt", words = { "girdle", "belt", "waist", "sash", "cord" } },
  { slot = "wrist", words = { "wristguards", "armbraces", "bracers", "wrists", "wrist" } },
  { slot = "cloak", words = { "cloak", "cape", "drape" } },
  { slot = "ring", words = { "signet", "ring", "band" } },
  { slot = "neck", words = { "necklace", "amulet", "pendant", "neck" } },
  { slot = "trinket", words = { "trinket", "talisman", "reed" } },
  { slot = "staff", words = { "staff", "stave", "spire", "rod" } },
  { slot = "wand", words = { "wand", "stylus" } },
  { slot = "dagger", words = { "dagger", "fang" } },
  { slot = "sword", words = { "scimitar", "claymore", "sword", "blade" } },
  { slot = "axe", words = { "chopper", "ravager", "axe" } },
  { slot = "mace", words = { "hammer", "mace" } },
  { slot = "bow", words = { "hornbow", "bow" } },
  { slot = "gun", words = { "rifle", "gun" } },
  { slot = "shield", words = { "deflector", "rampart", "shield" } },
  { slot = "offhand", words = { "offhand", "off hand", "tome", "orb" } },
  { slot = "mount", words = { "deathcharger", "charger", "mount", "horse", "reins", "steed" } },
}

function GL.detectSlot(text)
  local norm = GL.normText(text)
  if norm == "" then return nil, nil end
  local padded = " " .. norm .. " "
  for _, rule in ipairs(SLOT_RULES) do
    for _, w in ipairs(rule.words) do
      if hasPhrase(padded, w) then return rule.slot, w end
    end
  end
  return nil, nil
end

-- ============================================== INTENT & BONUS CUES ==

local INTENT_WORDS = {
  "here for", "still need", "looking for", "hoping for", "fingers crossed",
  "need", "needs", "want", "wants", "chasing", "chase", "hoping", "hope",
  "farm", "farming", "lf", "looking", "drop", "drops", "wish", "wishing",
  "after", "bis", "upgrade", "hunting", "hunt", "pray", "praying",
}

local NEGATIVE_INTENT = {
  "already got", "already have", "dont need", "do not need", "no longer need",
  "already won", "wts", "selling", "vendor", "disenchant", "pass on",
  -- L-10: an offer ("anyone need the cloak?") is someone giving loot away, not wanting it.
  "anyone need", "anybody need", "any1 need", "anyone needs", "does anyone need", "who needs", "who wants",
  "anyone want", "anybody want", "up for grabs", "free to", "anyone use", "anybody use", "can anyone use",
}

local FIRST_TIME_CUES = {
  "first time", "1st time", "first run", "1st run", "never been here", "never ran",
  "never done this", "new here", "dont know the fights", "do not know the fights",
  "idk the fights", "explain the fights",
}

local QUEST_CUES = {
  "here for quest", "for my quest", "for a quest", "for the quest", "need quest",
  "on a quest", "quest here", "for attune", "attunement", "attune quest",
  "need the key", "for the key",
}

local function hasAnyCue(padded, list)
  for _, cue in ipairs(list) do
    if hasPhrase(padded, cue) then return true end
  end
  return false
end

-- ================================================= LINK RESOLUTION ==

-- Resolves a live clickable WoW hyperlink via C_Item.GetItemInfo / GetItemInfo (secret-safe).
-- Supports numeric itemID (Classic) and exact itemName (WoW Forever live items with id = nil).
function GL.resolveLink(itemID, itemName)
  local getInfo = (type(C_Item) == "table" and type(C_Item.GetItemInfo) == "function" and C_Item.GetItemInfo)
    or (type(GetItemInfo) == "function" and GetItemInfo)
  local arg = (type(itemID) == "number" and itemID > 0) and itemID or (type(itemName) == "string" and itemName ~= "" and itemName or nil)
  if getInfo and arg then
    local name, link = safeCall(getInfo, arg)
    if not isSecret(link) and type(link) == "string" and strfind(link, "|Hitem:", 1, true) then
      local cleanName = (not isSecret(name) and type(name) == "string" and name ~= "") and name or itemName
      return link, cleanName and ("[" .. cleanName .. "]") or nil
    end
  end
  if type(itemID) == "number" and itemID > 0 and type(C_Item) == "table" and type(C_Item.RequestLoadItemDataByID) == "function" then
    pcall(C_Item.RequestLoadItemDataByID, itemID)
  end
  return nil, (type(itemName) == "string" and itemName ~= "") and ("[" .. itemName .. "]") or nil
end

-- Optional lookup in ns.RpBossLootDB if a sibling workstream populated it.
local function matchBossLootDB(padded)
  local db = type(ns) == "table" and ns.RpBossLootDB
  if type(db) ~= "table" then return nil end
  local best, bestLen = nil, 0
  local function consider(drop, bossKey, bossZone)
    if type(drop) ~= "table" or type(drop.name) ~= "string" then return end
    if type(drop.drops) == "table" then return end
    local nk = GL.normText(drop.name)
    if #nk > bestLen and hasPhrase(padded, nk) then
      bestLen = #nk
      best = {
        id = drop.id,
        name = drop.name,
        slot = drop.slot,
        zone = drop.zone or bossZone,
        bossKey = drop.bossKey or bossKey,
      }
    end
  end
  if type(db.BOSSES) == "table" then
    for bossKey, boss in pairs(db.BOSSES) do
      if type(boss) == "table" and type(boss.drops) == "table" then
        for _, drop in ipairs(boss.drops) do
          consider(drop, bossKey, boss.zone)
        end
      end
    end
  else
    for _, item in ipairs(db) do
      consider(item)
    end
  end
  return best
end

-- ================================================ 3-LAYER PARSER ==

function GL.parseMessage(text, senderName, senderClass, currentZone)
  if isSecret(text) or type(text) ~= "string" or text == "" then return nil end
  if isSecret(senderName) then senderName = nil end
  if isSecret(senderClass) then senderClass = nil end
  if isSecret(currentZone) then currentZone = nil end

  local norm = GL.normText(text)
  local padded = norm ~= "" and (" " .. norm .. " ") or ""
  local firstTime = hasAnyCue(padded, FIRST_TIME_CUES) or nil
  local quest = hasAnyCue(padded, QUEST_CUES) or nil

  local wants = {}
  -- Strip hyperlinks when checking plain-text intent words so item names like "For..." do not fake intent.
  local stripped = text:gsub("|c[^|]+|Hitem:[^|]+|h%[.-%]|h|r", " ")
  local normStripped = GL.normText(stripped)
  local paddedStripped = normStripped ~= "" and (" " .. normStripped .. " ") or ""

  local hasNeg = hasAnyCue(paddedStripped, NEGATIVE_INTENT)
  local hasIntent = (not hasNeg) and hasAnyCue(paddedStripped, INTENT_WORDS)
  if not hasIntent and not hasNeg and hasPhrase(paddedStripped, "for") then
    local _, slotWord = GL.detectSlot(text)
    if slotWord and (hasPhrase(paddedStripped, "for " .. slotWord)
      or hasPhrase(paddedStripped, "for my " .. slotWord)
      or hasPhrase(paddedStripped, "for the " .. slotWord)
      or hasPhrase(paddedStripped, "for a " .. slotWord)) then
      hasIntent = true
    end
  end

  if hasIntent then
    -- Layer 1: Explicit Hyperlink + Intent (100% confidence)
    for rawLink, idStr, linkName in text:gmatch("(|c[^|]+|Hitem:(%d+):[^|]*|h%[(.-)%]|h|r)") do
      local itemID = tonumber(idStr)
      local known = (itemID and GL.INFER_BY_ID[itemID]) or GL.INFER_BY_NAME[GL.normText(linkName)]
      wants[#wants + 1] = {
        text = text,
        link = rawLink,
        itemID = itemID,
        itemName = linkName,
        fallback = "[" .. linkName .. "]",
        slot = known and known.slot or nil,
        zone = (known and known.zone) or GL.detectDungeon(text) or GL.detectDungeon(currentZone),
        bossKey = known and known.bossKey or nil,
        layer = 1,
      }
    end

    -- Layer 2: Plain-Text Item Name Match + Intent (GL.INFER_BY_NAME + optional ns.RpBossLootDB)
    if #wants == 0 then
      local matched
      for _, nk in ipairs(NAME_KEYS) do
        if hasPhrase(padded, nk) then
          matched = GL.INFER_BY_NAME[nk]
          break
        end
      end
      if not matched then
        matched = matchBossLootDB(padded)
      end
      if matched then
        local link, plain = GL.resolveLink(matched.id, matched.name)
        wants[#wants + 1] = {
          text = text,
          link = link,
          itemID = matched.id,
          itemName = matched.name,
          fallback = plain or ("[" .. matched.name .. "]"),
          slot = matched.slot,
          zone = matched.zone or GL.detectDungeon(text) or GL.detectDungeon(currentZone),
          bossKey = matched.bossKey,
          layer = 2,
        }
      end
    end

    -- Layer 3: Slot + Dungeon + Class Inference
    if #wants == 0 then
      local slot, slotWord = GL.detectSlot(text)
      local dungeon = GL.detectDungeon(text) or GL.detectDungeon(currentZone)
      if slot and dungeon then
        local cls = (type(senderClass) == "string" and senderClass ~= "") and strupper(senderClass) or nil
        local byZone = GL.INFER_SLOT[dungeon]
        local entry = byZone and ((cls and byZone[cls] and byZone[cls][slot]) or (byZone.ANY and byZone.ANY[slot])) or nil
        if entry then
          local link, plain = GL.resolveLink(entry.id, entry.name)
          wants[#wants + 1] = {
            text = text,
            link = link,
            itemID = entry.id,
            itemName = entry.name,
            fallback = plain or ("[" .. entry.name .. "]"),
            slot = slot,
            zone = dungeon,
            bossKey = entry.bossKey,
            layer = 3,
          }
        else
          wants[#wants + 1] = {
            text = text,
            link = nil,
            itemID = nil,
            itemName = nil,
            fallback = "that " .. (slotWord or slot),
            slot = slot,
            zone = dungeon,
            bossKey = nil,
            layer = 3,
          }
        end
      end
    end
  end

  if #wants == 0 and not firstTime and not quest then return nil end
  return {
    wants = #wants > 0 and wants or nil,
    firstTime = firstTime,
    quest = quest,
  }
end

-- ============================================ SESSION STORE MANAGEMENT ==

function GL.clear()
  GL.notes = {}
end

function GL.prune(now)
  now = tonumber(now) or nowTime()
  for key, note in pairs(GL.notes) do
    if type(note) ~= "table" then
      GL.notes[key] = nil
    else
      if type(note.wants) == "table" then
        for i = #note.wants, 1, -1 do
          local w = note.wants[i]
          if type(w) ~= "table" or (now - (tonumber(w.at) or 0)) > GL.EXPIRE then
            tremove(note.wants, i)
          end
        end
      end
      if note.firstTime and (now - (tonumber(note.firstTime) or 0)) > GL.EXPIRE then
        note.firstTime = nil
      end
      if note.quest and (now - (tonumber(note.quest) or 0)) > GL.EXPIRE then
        note.quest = nil
      end
      local hasWants = type(note.wants) == "table" and #note.wants > 0
      if (not hasWants and not note.firstTime and not note.quest) or (now - (tonumber(note.lastSeen) or 0)) > GL.EXPIRE then
        GL.notes[key] = nil
      end
    end
  end
end

function GL.getNote(name, now)
  local short = GL.shortName(name)
  if not short then return nil end
  GL.prune(now)
  if GL.notes[short] then return GL.notes[short] end
  local low = strlower(short)
  for k, v in pairs(GL.notes) do
    if strlower(k) == low then return v end
  end
  return nil
end

local function sameWant(a, b)
  if a.itemID and b.itemID then return a.itemID == b.itemID end
  if a.itemName and b.itemName then return strlower(a.itemName) == strlower(b.itemName) end
  return a.zone == b.zone and a.slot == b.slot and a.fallback == b.fallback
end

function GL.recordMessage(text, senderName, senderClass, currentZone, now)
  local short = GL.shortName(senderName)
  if not short then return nil end
  now = tonumber(now) or nowTime()
  GL.prune(now)

  local parsed = GL.parseMessage(text, short, senderClass, currentZone)
  if not parsed then return nil end

  local note = GL.notes[short]
  if not note then
    note = { name = short, class = nil, wants = {}, firstTime = nil, quest = nil, lastSeen = now }
    GL.notes[short] = note
  end
  if not isSecret(senderClass) and type(senderClass) == "string" and senderClass ~= "" then
    note.class = strupper(senderClass)
  end
  note.lastSeen = now
  if parsed.firstTime then note.firstTime = now end
  if parsed.quest then note.quest = now end

  if type(parsed.wants) == "table" then
    for _, w in ipairs(parsed.wants) do
      w.at = now
      for i = #note.wants, 1, -1 do
        if sameWant(note.wants[i], w) then tremove(note.wants, i) end
      end
      note.wants[#note.wants + 1] = w
      while #note.wants > GL.MAX_WANTS do tremove(note.wants, 1) end
    end
  end
  return note
end

-- ============================================ SAFE GROUP CHAT LISTENER ==

function GL.lookupGroupMember(shortName)
  if not shortName or shortName == "" then return false, nil end
  local targetLow = strlower(shortName)

  local function scan(prefix, count)
    for i = 1, count do
      local unit = prefix .. i
      local rawName = safeCall(UnitName, unit)
      if not isSecret(rawName) and type(rawName) == "string" and rawName ~= "" then
        local uShort = GL.shortName(rawName)
        if uShort and strlower(uShort) == targetLow then
          local _, cls = safeCall(UnitClass, unit)
          if isSecret(cls) or type(cls) ~= "string" or cls == "" then cls = nil end
          return true, cls and strupper(cls) or nil
        end
      end
    end
    return false, nil
  end

  local inRaid = safeCall(IsInRaid)
  if not isSecret(inRaid) and inRaid then
    local found, cls = scan("raid", 40)
    if found then return true, cls end
  end
  local found, cls = scan("party", 4)
  if found then return true, cls end
  -- Fallback scan raid1..40 when IsInRaid is stubbed nil in older clients
  local rFound, rCls = scan("raid", 40)
  if rFound then return true, rCls end
  return false, nil
end

function GL.isSolo()
  local n = safeCall(GetNumGroupMembers)
  if isSecret(n) then return false end
  if type(n) == "number" then return n == 0 end
  local inG = safeCall(IsInGroup)
  local inR = safeCall(IsInRaid)
  if isSecret(inG) or isSecret(inR) then return false end
  return (not inG) and (not inR)
end

local function liveZone()
  local z = safeCall(GetRealZoneText)
  if not isSecret(z) and type(z) == "string" and z ~= "" then return z end
  z = safeCall(GetZoneText)
  if not isSecret(z) and type(z) == "string" and z ~= "" then return z end
  return nil
end

function GL.onEvent(event, text, author)
  if event == "GROUP_LEFT" then
    GL.clear()
    return
  end
  if event == "ZONE_CHANGED_NEW_AREA" then
    local rest = type(IsResting) == "function" and safeCall(IsResting) or false
    local inInst = type(IsInInstance) == "function" and safeCall(IsInInstance) or false
    local isRestingTown = (not isSecret(rest) and rest == true) and not (not isSecret(inInst) and inInst == true)
    local curDung = GL.detectDungeon(liveZone())
    for k, note in pairs(GL.notes) do
      if type(note) == "table" and type(note.wants) == "table" then
        for i = #note.wants, 1, -1 do
          local w = note.wants[i]
          if isRestingTown or (w.zone and w.zone ~= curDung) then
            table.remove(note.wants, i)
          end
        end
        if #note.wants == 0 and not note.firstTime and not note.quest then
          GL.notes[k] = nil
        end
      end
    end
    return
  end
  if event == "GROUP_ROSTER_UPDATE" or event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE" then
    if GL.isSolo() then
      GL.clear()
    else
      for k, note in pairs(GL.notes) do
        local nm = (type(note) == "table" and note.name) or k
        local inRoster = GL.lookupGroupMember(nm)
        if not inRoster then GL.notes[k] = nil end
      end
    end
    return
  end
  if isSecret(text) or isSecret(author) then return end
  if type(text) ~= "string" or text == "" then return end
  local short = GL.shortName(author)
  if not short then return end

  -- Ignore our own messages.
  local myRaw = safeCall(UnitName, "player")
  if isSecret(myRaw) then return end
  local myShort = GL.shortName(myRaw)
  if myShort and strlower(short) == strlower(myShort) then return end

  local inRoster, senderClass = GL.lookupGroupMember(short)
  -- CHAT_MSG_SAY only accepts senders currently in our party or raid.
  if event == "CHAT_MSG_SAY" and not inRoster then return end

  GL.recordMessage(text, short, senderClass, liveZone(), nowTime())
end

-- Attach private listener frame (zero Blizzard hooks or globals modified).
do
  local ok, f = pcall(function()
    if type(CreateFrame) == "function" then return CreateFrame("Frame") end
    return nil
  end)
  if ok and f then
    for _, ev in ipairs(GL.EVENTS) do
      pcall(f.RegisterEvent, f, ev)
    end
    pcall(f.SetScript, f, "OnEvent", function(_, event, ...)
      pcall(GL.onEvent, event, ...)
    end)
    GL._frame = f
  end
end

-- ============================================= 13-VOICE CALLOUT POOLS ==
-- Pure 7-bit ASCII, gender-neutral, valid R.ANIMS uppercase tokens only, zero outdoor imagery.
-- Every emote combo places {ally}, {item} (and %t for boss_for_ally) inside the spoken quote so
-- Talk /say speech bubbles always carry the teammate name and clickable item link.

GL.LINES = {
  teammate_wish = {
    honorable = {
      { "say", "May {spirits} favor you, {ally} - we shall claim {item} for you tonight!", "SALUTE" },
      { "emote", "raises a steadfast salute. \"Stand tall, {ally}! Fortune owes you {item} on this run!\"", "SALUTE" },
      { "say", "By my oath, {ally}, we do not leave until {item} shines in your hands!", "CHEER" },
    },
    boisterous = {
      { "say", "Ha! Hear that, {ally}? Tonight is the night {item} finally drops for you!", "CHEER" },
      { "emote", "grins wide and pumps a fist. \"Stay sharp, {ally} - we are shaking {item} loose right now!\"", "ROAR" },
      { "say", "Luck of {folk} upon you, {ally}! Let us pry {item} out of these halls!", "LAUGH" },
    },
    mystic = {
      { "say", "The threads align for you, {ally} - I foresee {item} answering our call tonight.", "NOD" },
      { "emote", "traces a bright omen in the air. \"Watch closely, {ally}: fate leans toward {item} this run.\"", "BOW" },
      { "say", "Keep your spirit steady, {ally}; {item} waits just beyond the next shadow.", "NOD" },
    },
    cunning = {
      { "say", "Fingers crossed, {ally} - if {item} drops tonight, we call this delve pure profit.", "CHUCKLE" },
      { "emote", "flashes a sharp grin. \"Keep your bags tidy, {ally} - we are liberating {item} from this place.\"", "CHUCKLE" },
      { "say", "Odds look sweeter with this crew, {ally}. Let us collect {item} and stroll out.", "NOD" },
    },
    grim = {
      { "say", "Stay alive, {ally}, and we will tear {item} straight out of these halls.", "NOD" },
      { "emote", "gives a quiet, iron nod. \"No wasted pulls, {ally}. We take {item} and walk out clean.\"", "NOD" },
      { "say", "Luck is earned in steel, {ally} - let us carve a path straight to {item}.", "SALUTE" },
    },
    jovial = {
      { "say", "May {spirits} smile on you, {ally} - let us pry {item} out of this place tonight!", "CHEER" },
      { "emote", "beams warmly with lucky flair. \"Good vibes only, {ally}! Tonight {item} has your name on it!\"", "CHEER" },
      { "say", "Rooting for you, {ally}! Let us see {item} pop right out of the next chest!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless your path, {ally}, and guide {item} safely into your keeping.", "BOW" },
      { "emote", "bows with quiet grace. \"Peace and bright fortune to you, {ally} - may {item} be granted tonight.\"", "BOW" },
      { "say", "I ask {spirits} to smile upon {ally} and reward our fellowship with {item}.", "NOD" },
    },
    explorer = {
      { "say", "Fingers crossed on the trail, {ally} - let us unearth {item} for you tonight!", "CHEER" },
      { "emote", "taps a compass brightly. \"This expedition has {item} written all over it for {ally}!\"", "POINT" },
      { "say", "Rooting for a rare discovery tonight, {ally} - bring home {item}!", "SALUTE" },
    },
    refined = {
      { "say", "May fortune show impeccable taste, {ally}, and present {item} to you shortly.", "BOW" },
      { "emote", "offers a poised, encouraging nod. \"Surely {item} shall grace your hands tonight, {ally}.\"", "SALUTE" },
      { "say", "Wishing you every civil blessing of luck, {ally} - may {item} drop cleanly.", "NOD" },
    },
    eccentric = {
      { "say", "Sending sparkling probability waves your way, {ally} - pop out {item} tonight!", "CHEER" },
      { "emote", "wiggles both eyebrows gleefully. \"My lucky hunch says {item} is calling {ally}'s name!\"", "CHUCKLE" },
      { "say", "Come on, shiny loot engine - deliver {item} straight to {ally}!", "LAUGH" },
    },
    zealous = {
      { "say", "Stand fierce, {ally}! By grit and fire we shall claim {item} for you tonight!", "ROAR" },
      { "emote", "salutes with blazing conviction. \"Tonight fate yields {item} to {ally}!\"", "SALUTE" },
      { "say", "No vault in these halls withholds {item} from {ally} for long!", "CHEER" },
    },
    grizzled = {
      { "say", "Stay alive, {ally}, and we will pry {item} loose for you tonight.", "NOD" },
      { "emote", "gives a solid, gruff nod. \"Keep moving, {ally} - let us get {item} dropped.\"", "SALUTE" },
      { "say", "Clean clears get loot, {ally} - here is hoping {item} shows up.", "NOD" },
    },
    humble = {
      { "say", "Oh, I am cheering so warmly for you, {ally} - I hope {item} drops for you tonight!", "CHEER" },
      { "emote", "clasps hands with a kind smile. \"Wishing you all the gentle luck for {item}, {ally}!\"", "BOW" },
      { "say", "It would make my whole night seeing {item} drop for {ally}!", "NOD" },
    },
  },

  boss_for_ally = {
    honorable = {
      { "say", "Yield {item}, %t - {ally} marched through every hall here to claim it!", "POINT" },
      { "emote", "points a firm weapon forward. \"Answer for your hoard, %t! {ally} comes for {item}!\"", "SALUTE" },
      { "say", "Your reign ends here, %t! Surrender {item} to {ally} with honor!", "ROAR" },
    },
    boisterous = {
      { "say", "Hand over {item}, %t - {ally} did not march all this way for nothing!", "ROAR" },
      { "emote", "lets out a booming challenge. \"Empty your pockets, %t! {ally} wants {item} right now!\"", "POINT" },
      { "say", "Drop {item} for {ally}, %t, and we will make this brawl quick!", "LAUGH" },
    },
    mystic = {
      { "say", "Your ward is broken, %t - release {item} to {ally} as fate decrees!", "POINT" },
      { "emote", "fixes a keen gaze ahead. \"Time runs short, %t. Yield {item} into {ally}'s hands.\"", "NOD" },
      { "say", "The omen is sealed, %t: {ally} walks out of this chamber bearing {item}.", "POINT" },
    },
    cunning = {
      { "say", "Make this easy, %t - drop {item} for {ally} and save us all a second trip.", "CHUCKLE" },
      { "emote", "taps a gloved knuckle with a smirk. \"Nice vault, %t, though {item} clearly belongs to {ally}.\"", "POINT" },
      { "say", "Clock is ticking, %t. Fork over {item} for {ally} before we ruin your hall.", "CHUCKLE" },
    },
    grim = {
      { "say", "Drop {item} for {ally}, %t. We are not leaving empty-handed.", "POINT" },
      { "emote", "levels a cold glare forward. \"One way or another, %t, {ally} takes {item} off you tonight.\"", "NOD" },
      { "say", "No mercy until {item} hits the floor for {ally}, %t.", "ROAR" },
    },
    jovial = {
      { "say", "Hey %t, be a sport and drop {item} for {ally} - we came all this way!", "POINT" },
      { "emote", "grins brightly and points ahead. \"No hoarding, %t! Hand {item} straight over to {ally}!\"", "CHEER" },
      { "say", "Time to pay up, %t! {ally} has been waiting patiently for {item}!", "LAUGH" },
    },
    spiritual = {
      { "say", "By {spirits}, %t, lay down your pride and yield {item} to {ally}!", "POINT" },
      { "emote", "lifts a calm, resolute gaze. \"Your hoard ends here, %t - let {item} pass to {ally}.\"", "NOD" },
      { "say", "May {spirits} guide our strikes against %t until {item} belongs to {ally}!", "SALUTE" },
    },
    explorer = {
      { "say", "End of the treasure trail, %t - drop {item} for {ally} right now!", "POINT" },
      { "emote", "points boldly ahead. \"Our expedition came for {item}, %t - hand it to {ally}!\"", "CHEER" },
      { "say", "Cough up {item} for {ally}, %t, and make this delve legendary!", "SALUTE" },
    },
    refined = {
      { "say", "Do be civil, %t, and surrender {item} to {ally} without a scene.", "NOD" },
      { "emote", "raises a poised brow ahead. \"Kindly relinquish {item} to {ally}, %t.\"", "BOW" },
      { "say", "{ally} has waited quite patiently, %t - yield {item} with grace.", "SALUTE" },
    },
    eccentric = {
      { "say", "Hey %t, empty those pockets! {ally} needs {item} for science and glory!", "POINT" },
      { "emote", "bounces excitedly pointing ahead. \"Drop {item} for {ally}, %t - no hoarding shiny loot!\"", "LAUGH" },
      { "say", "Time to shake {item} loose for {ally}, %t - hold still!", "CHEER" },
    },
    zealous = {
      { "say", "Tremble, %t! Yield {item} to {ally} before righteous fire!", "ROAR" },
      { "emote", "levels a blazing challenge forward. \"Your hoard ends here, %t - {ally} claims {item}!\"", "POINT" },
      { "say", "No tyrant holds {item} back from {ally}, %t - strike true!", "SALUTE" },
    },
    grizzled = {
      { "say", "Drop {item} for {ally}, %t, and save us another run.", "POINT" },
      { "emote", "squares up eyeing the boss. \"Put %t down and hand {item} to {ally}.\"", "NOD" },
      { "say", "{ally} came here for {item}, %t. Time to pay up.", "ROAR" },
    },
    humble = {
      { "say", "Please be kind, %t, and drop {item} for our dear friend {ally}!", "BOW" },
      { "emote", "raises a warm cheer ahead. \"Come on, %t - let {ally} take {item} home today!\"", "CHEER" },
      { "say", "We marched all this way together, %t - give {item} to {ally}!", "NOD" },
    },
  },

  first_timer = {
    honorable = {
      { "say", "Welcome to the run, {ally}! Stay close to our line and we will guide you through every fight.", "SALUTE" },
      { "emote", "offers an encouraging salute. \"No fear on a first delve, {ally} - we watch your back every step.\"", "NOD" },
      { "say", "Every veteran began with a first run, {ally}. Ask anything at all, and enjoy the adventure!", "BOW" },
    },
    boisterous = {
      { "say", "First time here, {ally}? Lucky you - you get the grand tour with the finest crew around!", "CHEER" },
      { "emote", "grins huge and waves forward. \"Stick with us, {ally}! By the end you will run this place in your sleep!\"", "WAVE" },
      { "say", "Do not sweat a single pull, {ally} - follow our lead and soak in the glory!", "LAUGH" },
    },
    mystic = {
      { "say", "Walk at ease, {ally}. Every hall is a mystery once, and we shall light the way for you.", "BOW" },
      { "emote", "inclines the head with calm warmth. \"Watch the rhythm of each pull, {ally} - we guide your steps.\"", "NOD" },
      { "say", "A first passage brings the sharpest wonder, {ally}. Trust our pace and enjoy the journey.", "BOW" },
    },
    cunning = {
      { "say", "First trip through, {ally}? Easy - stay off the front cleats, follow marks, and look like a pro.", "CHUCKLE" },
      { "emote", "gives a relaxed nod. \"No stress, {ally}. We know every sneaky patrol in here and we got you covered.\"", "NOD" },
      { "say", "Relax, {ally} - half the fun of a first run is watching the surprises from behind the tank.", "CHUCKLE" },
    },
    grim = {
      { "say", "First time is fine, {ally}. Watch our footing, hug corners when called, and we walk out alive.", "NOD" },
      { "emote", "gives a steady, reassuring nod. \"No shame in learning, {ally}. Follow my lead and stay sharp.\"", "NOD" },
      { "say", "Keep your eyes open and stick close, {ally} - we will get you through your first clear clean.", "SALUTE" },
    },
    jovial = {
      { "say", "Welcome aboard for your first run, {ally}! Zero pressure - we will call out the tricks as we go!", "WAVE" },
      { "emote", "flashes an easy, welcoming grin. \"Glad to share your first trip here, {ally}! Just stick with us and have fun!\"", "CHEER" },
      { "say", "No worries at all, {ally}! First runs are the best kind - we have your back the whole way!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} calm your steps on this first delve, {ally}. We walk together and leave none behind.", "BOW" },
      { "emote", "bows gently with reassuring grace. \"Be at peace, {ally} - our fellowship will guide you safely through.\"", "BOW" },
      { "say", "Every path begins with one brave step, {ally}. Take heart; we stand beside you on every pull.", "NOD" },
    },
    explorer = {
      { "say", "First expedition here, {ally}? Oh, you are in for a treat - stick with us and enjoy every turn!", "CHEER" },
      { "emote", "waves eagerly with a trail guide's grin. \"Welcome to the map, {ally} - I will point out every twist!\"", "WAVE" },
      { "say", "Nothing beats the thrill of a first delve, {ally}! Ask anything and soak up the adventure!", "SALUTE" },
    },
    refined = {
      { "say", "Welcome on your maiden tour, {ally}. Do stay at ease; we shall guide you with impeccable care.", "BOW" },
      { "emote", "offers a gracious, reassuring nod. \"Every fine traveler begins once, {ally} - follow our pace calmly.\"", "NOD" },
      { "say", "No cause for unease on a first visit, {ally}; civilized company always watches over newcomers.", "SALUTE" },
    },
    eccentric = {
      { "say", "Ooh, a brand-new visitor - welcome, {ally}! Buckle up - we will call out all the weird traps for you!", "CHEER" },
      { "emote", "grins brightly and waves ahead. \"First runs are pure magic, {ally} - stick close and watch the fireworks!\"", "CHUCKLE" },
      { "say", "Zero stress, {ally}! Half the fun of a first trip is discovering which lever NOT to pull!", "LAUGH" },
    },
    zealous = {
      { "say", "Welcome to the crusade, {ally}! March beside us with bold heart and we shall guide every step!", "SALUTE" },
      { "emote", "salutes firmly with fierce warmth. \"Fear nothing on your first foray, {ally} - we hold the line!\"", "CHEER" },
      { "say", "Every champion starts with a first hall, {ally}! Follow our banner into glory!", "ROAR" },
    },
    grizzled = {
      { "say", "First run is nothing to worry over, {ally}. Watch our corners, follow calls, and stay sharp.", "NOD" },
      { "emote", "gives a steady, veteran nod. \"Stick close to the squad, {ally} - we will walk you through clean.\"", "SALUTE" },
      { "say", "Everybody was new once, {ally}. Keep eyes up and you will do fine.", "NOD" },
    },
    humble = {
      { "say", "Welcome along on your first visit, {ally}! Please ask anything at all - we are so happy to help!", "WAVE" },
      { "emote", "smiles warmly with gentle kindness. \"No pressure at all, {ally} - we will take good care of you!\"", "BOW" },
      { "say", "So glad to share your first trip here, {ally}! Just stay cozy with us and enjoy!", "CHEER" },
    },
  },

  quest_helper = {
    honorable = {
      { "say", "We shall see your quest fulfilled, {ally}! Point the way whenever an objective draws near.", "SALUTE" },
      { "emote", "nods firmly in support. \"A comrade's errand is our errand, {ally} - we finish your quest today!\"", "NOD" },
      { "say", "Speak up if we near your quest mark, {ally} - no ally leaves a task half done!", "CHEER" },
    },
    boisterous = {
      { "say", "Quest night for {ally}! Sing out if we pass anything shiny you need to smash or grab!", "CHEER" },
      { "emote", "laughs heartily and raises a fist. \"We are knocking {ally}'s quest clean off the log tonight!\"", "ROAR" },
      { "say", "Lead us right to your quest target, {ally} - nothing stands in our way!", "LAUGH" },
    },
    mystic = {
      { "say", "Every errand carries purpose, {ally}. Tell us when your quest draws close and we shall aid you.", "NOD" },
      { "emote", "offers a calm nod. \"We shall see your task completed before these halls close behind us, {ally}.\"", "BOW" },
      { "say", "Keep watch for your mark, {ally} - together we turn this delve into a finished quest.", "NOD" },
    },
    cunning = {
      { "say", "Call out your quest spots, {ally} - no sense running this place twice when we can clear it now.", "CHUCKLE" },
      { "emote", "gives a brisk nod. \"Always happy to help cross off a quest, {ally}. Ping us before we pass it.\"", "NOD" },
      { "say", "Stay loud if you need a side room for that quest, {ally} - clean sweep, full rewards.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mark your quest target when we reach it, {ally}. We get it done in one clean push.", "NOD" },
      { "emote", "gives a firm nod. \"Tell us where your task leads, {ally} - we leave no loose ends behind.\"", "NOD" },
      { "say", "Stay on pace, {ally}, and we will finish your quest before the dust settles.", "SALUTE" },
    },
    jovial = {
      { "say", "Let us knock out that quest for {ally}! Shout if you spot anything you need to click or loot!", "CHEER" },
      { "emote", "grins cheerfully. \"Quest completion squad reporting in, {ally} - we got your back on this one!\"", "WAVE" },
      { "say", "Keep your eyes peeled for quest goodies, {ally} - we are getting that checkmark tonight!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} guide us to fulfill your quest, {ally}. Call upon us whenever your task nears.", "BOW" },
      { "emote", "bows warmly in fellowship. \"We walk in aid of your errand, {ally} - may fortune crown your quest.\"", "BOW" },
      { "say", "Speak freely when your objective appears, {ally}; it is a joy to help see your quest complete.", "NOD" },
    },
    explorer = {
      { "say", "Let us check off your quest objective too, {ally}! Holler whenever a marker pops up!", "CHEER" },
      { "emote", "taps a map enthusiastically. \"Side detours for {ally}'s quest are half the adventure!\"", "POINT" },
      { "say", "Keep your eyes peeled for your quest spot, {ally} - we will make sure you finish it!", "SALUTE" },
    },
    refined = {
      { "say", "Do inform us as your quest objective nears, {ally}; we shall see your errand concluded neatly.", "BOW" },
      { "emote", "inclines the chin courteously. \"A comrade's commission is our pleasure to assist, {ally}.\"", "NOD" },
      { "say", "Speak promptly when we pass your quest mark, {ally}, so nothing is overlooked.", "SALUTE" },
    },
    eccentric = {
      { "say", "Quest hunt for {ally}! Shout if you spot any glowy crates, keys, or weird widgets to poke!", "CHEER" },
      { "emote", "beams eagerly. \"Operation finish {ally}'s quest is officially underway - ping us anytime!\"", "CHUCKLE" },
      { "say", "Do not let us zoom past your quest objective, {ally} - we love shiny checkmarks!", "WAVE" },
    },
    zealous = {
      { "say", "No sworn task goes unfinished, {ally}! Call out your quest mark and we shall conquer it!", "ROAR" },
      { "emote", "salutes with blazing resolve. \"We march to fulfill {ally}'s quest as well!\"", "SALUTE" },
      { "say", "Point the way to your quest target, {ally} - we leave zero objectives standing!", "CHEER" },
    },
    grizzled = {
      { "say", "Speak up when your quest target is near, {ally}. Knock it out in one trip.", "NOD" },
      { "emote", "gives a sharp, practical nod. \"Call your quest room, {ally} - we will clear it clean.\"", "SALUTE" },
      { "say", "No point coming back twice, {ally}. Flag your quest spot and we get it done.", "NOD" },
    },
    humble = {
      { "say", "Please let us know whenever your quest objective comes up, {ally} - happy to help!", "WAVE" },
      { "emote", "smiles kindly. \"We would love to make sure your quest gets finished today, {ally}.\"", "BOW" },
      { "say", "Just call out if you need a detour for your quest, {ally} - we are glad to lend a hand!", "NOD" },
    },
  },
}

-- ======================================== HYPERLINK-SAFE RENDER & PICK ==

-- Renders a raw GL.LINES entry for `who`, running race accenting on the prose FIRST while
-- {ally}, {item}, and %t remain protected placeholders, THEN substituting exact names and
-- clickable hyperlinks afterward. Enforces R.LIMIT (253B) by falling back to plain [Item Name]
-- rather than ever truncating inside a hyperlink.
function GL.renderLine(entry, who, ctx)
  if type(entry) ~= "table" or type(entry[2]) ~= "string" then return nil end
  ctx = type(ctx) == "table" and ctx or {}
  local V = type(ns) == "table" and ns.RpVoices
  local R = type(ns) == "table" and ns.RpLines
  local limit = (R and R.LIMIT) or GL.LIMIT
  local kind = entry[1] == "emote" and "emote" or "say"
  local anim = type(entry[3]) == "string" and entry[3] ~= "" and strupper(entry[3]) or nil
  local w = (R and type(R.who) == "function") and R.who(who) or (type(who) == "table" and who or { voice = "jovial", race = "plain", strength = "light", class = "" })

  local prose = (V and type(V.make) == "function")
    and V.make(entry[2], w.race, w.strength, w.raceName, w.spec, w.class)
    or entry[2]

  local ally = tostring(ctx.ally or "friend")
  local boss = tostring(ctx.bossName or "")
  local plain = tostring(ctx.itemPlain or ctx.fallback or "that drop")
  local link = (type(ctx.itemLink) == "string" and strfind(ctx.itemLink, "|Hitem:", 1, true)) and ctx.itemLink or nil

  local function substitute(template, itemText)
    local s = template
    s = s:gsub("{ally}", function() return ally end)
    s = s:gsub("{item}", function() return itemText end)
    if boss ~= "" then
      s = s:gsub("%%t", function() return boss end)
    end
    return s
  end

  local finalText
  if link then
    local withLink = substitute(prose, link)
    if #withLink <= limit then
      finalText = withLink
    end
  end
  if not finalText then
    finalText = substitute(prose, plain)
  end
  if #finalText > limit then
    -- Fallback to unaccented template with plain name before any length trim.
    local unaccented = (V and type(V.fill) == "function")
      and V.fill(entry[2], w.race, w.raceName, w.spec, w.class)
      or entry[2]
    finalText = substitute(unaccented, plain)
  end
  if #finalText > limit then
    local cut = strsub(finalText, 1, limit)
    local sp = cut:match("^(.*)%s+%S*$")
    finalText = (sp and #sp >= limit - 30) and sp or cut
  end

  return {
    kind = kind,
    text = finalText,
    anim = anim,
    id = ctx.id,
    groupListen = true,
    category = ctx.category,
    ally = ally,
  }
end

local function refreshWantItem(w)
  if type(w) ~= "table" then return nil, "that drop" end
  local link = w.link
  local plain = w.fallback or (w.itemName and ("[" .. w.itemName .. "]")) or "that drop"
  if not link and (w.itemID or w.itemName) then
    local resolved, resolvedPlain = GL.resolveLink(w.itemID, w.itemName)
    if resolved then
      w.link = resolved
      link = resolved
    end
    if resolvedPlain then plain = resolvedPlain end
  end
  return link, plain
end

local function latestWant(note, preferredBoss, preferredZone)
  if type(note) ~= "table" or type(note.wants) ~= "table" or #note.wants == 0 then return nil, 0 end
  local best, bestScore = nil, -1
  for _, w in ipairs(note.wants) do
    local skip = (preferredZone and w.zone and w.zone ~= preferredZone)
    if not skip then
      local score = 1
      if preferredBoss and w.bossKey == preferredBoss then
        score = 3
      elseif preferredZone and w.zone == preferredZone then
        score = 2
      end
      if score > bestScore or (score == bestScore and (w.at or 0) >= (best and best.at or 0)) then
        best, bestScore = w, score
      end
    end
  end
  return best, bestScore
end

local function findBestBossAlly(bossKey, currentDungeon)
  local bestNote, bestWant, bestScore = nil, nil, 0
  for _, note in pairs(GL.notes) do
    local w, score = latestWant(note, bossKey, currentDungeon)
    if w and score >= 2 then
      if score > bestScore or (score == bestScore and (w.at or 0) > (bestWant and bestWant.at or 0)) then
        bestNote, bestWant, bestScore = note, w, score
      end
    end
  end
  return bestNote, bestWant
end

local function findBestGroupWant(currentDungeon)
  local bestNote, bestWant, bestScore = nil, nil, 0
  for _, note in pairs(GL.notes) do
    local w, score = latestWant(note, nil, currentDungeon)
    if w then
      if score > bestScore or (score == bestScore and (w.at or 0) > (bestWant and bestWant.at or 0)) then
        bestNote, bestWant, bestScore = note, w, score
      end
    end
  end
  return bestNote, bestWant
end

local function findBestCueAlly(field)
  local bestNote, bestTs = nil, -1
  for _, note in pairs(GL.notes) do
    local ts = note[field]
    if type(ts) == "number" and ts > bestTs then
      bestNote, bestTs = note, ts
    end
  end
  return bestNote
end

local function rollPass(chance, rng, force)
  if force then return true end
  if not chance or chance <= 0 then return false end
  if chance >= 1 then return true end
  return (rng or math.random)() < chance
end

local function pickFromCategory(category, who, ctx, db, rng)
  local byVoice = GL.LINES[category]
  if type(byVoice) ~= "table" then return nil end
  local R = type(ns) == "table" and ns.RpLines
  local V = type(ns) == "table" and ns.RpVoices
  local w = (R and type(R.who) == "function") and R.who(who) or (type(who) == "table" and who or { voice = "jovial", race = "plain", strength = "light", class = "" })
  local voice = w.voice or "jovial"
  local rawList = byVoice[voice]
  if type(rawList) ~= "table" or #rawList == 0 then
    local vInfo = V and type(V.voice) == "function" and V.voice(voice)
    rawList = (vInfo and vInfo.near and byVoice[vInfo.near]) or byVoice.jovial
  end
  if type(rawList) ~= "table" or #rawList == 0 then return nil end

  local made = {}
  for i, entry in ipairs(rawList) do
    local c = {}
    for k, v in pairs(ctx) do c[k] = v end
    c.category = category
    c.id = "gl:" .. category .. ":" .. voice .. ":" .. i
    local line = GL.renderLine(entry, w, c)
    if line then made[#made + 1] = line end
  end
  if #made == 0 then return nil end

  if R and type(R.next) == "function" then
    return R.next(db or GL.bagDB, w, { key = "@grouplisten:" .. category, lines = made }, rng)
  end
  return made[1]
end

local BOSS_SITS = { wish = true, lore = true, taunt = true, fight = true }
local FIRST_TIME_SITS = { welcome = true, allgood = true, comfort = true, onward = true }
local QUEST_SITS = { wish = true, onward = true, victory = true }

-- Context-aware group-memory RP picker with its own dedicated shuffle bag.
-- sitKey: situation key ("wish", "lore", "taunt", "fight", "welcome", "allgood", "comfort", "onward", "grats", "victory")
-- targetName: current target's name (friendly player or hostile boss), or nil
-- isHostile: true when target is hostile/attackable
-- targetIsBoss: true when target is a dungeon/raid boss
-- who: speaker profile (R.who shape)
-- opts (optional): { now, rng, zone, bossKey, db, force }
function GL.pickLine(sitKey, targetName, isHostile, targetIsBoss, who, opts)
  if type(sitKey) ~= "string" or sitKey == "" then return nil end
  opts = type(opts) == "table" and opts or {}
  local now = tonumber(opts.now) or nowTime()
  GL.prune(now)
  if next(GL.notes) == nil then return nil end

  local rng = opts.rng
  local force = opts.force == true
  local rawRest = type(IsResting) == "function" and safeCall(IsResting) or false
  local rawInst = type(IsInInstance) == "function" and safeCall(IsInInstance) or false
  if (not isSecret(rawRest) and rawRest == true) and not (not isSecret(rawInst) and rawInst == true) then
    return nil
  end
  local db = opts.db or (type(ns) == "table" and ns.ffx and type(ns.ffx.initDB) == "function" and ns.ffx.initDB()) or GL.bagDB
  local currentDungeon = GL.detectDungeon(opts.zone or liveZone())
  local bossKey = opts.bossKey or (targetIsBoss and GL.matchBoss(targetName)) or nil

  -- 1. Targeting a hostile boss when a groupmate wants a drop from this boss or dungeon
  if isHostile and targetIsBoss and BOSS_SITS[sitKey] and type(targetName) == "string" and targetName ~= "" then
    local allyNote, want = findBestBossAlly(bossKey, currentDungeon)
    if allyNote and want and rollPass(GL.CHANCE.boss_for_ally, rng, force) then
      local link, plain = refreshWantItem(want)
      return pickFromCategory("boss_for_ally", who, {
        ally = allyNote.name,
        itemLink = link,
        itemPlain = plain,
        bossName = targetName,
      }, db, rng)
    end
  end

  -- 2. Targeting a friendly groupmate who has recorded memory
  local tNote = (not isHostile and type(targetName) == "string" and targetName ~= "") and GL.getNote(targetName, now) or nil
  if tNote then
    local w = latestWant(tNote, nil, currentDungeon)
    if sitKey == "wish" and w and rollPass(GL.CHANCE.wish_target, rng, force) then
      local link, plain = refreshWantItem(w)
      return pickFromCategory("teammate_wish", who, { ally = tNote.name, itemLink = link, itemPlain = plain }, db, rng)
    end
    if sitKey == "onward" and w and rollPass(GL.CHANCE.social_wish_target, rng, force) then
      local link, plain = refreshWantItem(w)
      return pickFromCategory("teammate_wish", who, { ally = tNote.name, itemLink = link, itemPlain = plain }, db, rng)
    end
    if FIRST_TIME_SITS[sitKey] and tNote.firstTime and rollPass(GL.CHANCE.first_timer_target, rng, force) then
      return pickFromCategory("first_timer", who, { ally = tNote.name }, db, rng)
    end
    if QUEST_SITS[sitKey] and tNote.quest and rollPass(GL.CHANCE.quest_helper_target, rng, force) then
      return pickFromCategory("quest_helper", who, { ally = tNote.name }, db, rng)
    end
  end

  -- 3. Untargeted group callouts (never hijack an explicitly targeted ally with a different teammate's want)
  if not isHostile and (type(targetName) ~= "string" or targetName == "") then
    if sitKey == "wish" then
      local allyNote, want = findBestGroupWant(currentDungeon)
      if allyNote and want and rollPass(GL.CHANCE.wish_group, rng, force) then
        local link, plain = refreshWantItem(want)
        return pickFromCategory("teammate_wish", who, { ally = allyNote.name, itemLink = link, itemPlain = plain }, db, rng)
      end
    elseif sitKey == "onward" then
      local allyNote, want = findBestGroupWant(currentDungeon)
      if allyNote and want and rollPass(GL.CHANCE.social_wish_group, rng, force) then
        local link, plain = refreshWantItem(want)
        return pickFromCategory("teammate_wish", who, { ally = allyNote.name, itemLink = link, itemPlain = plain }, db, rng)
      end
    end

    if FIRST_TIME_SITS[sitKey] then
      local ftNote = findBestCueAlly("firstTime")
      if ftNote and rollPass(GL.CHANCE.first_timer, rng, force) then
        return pickFromCategory("first_timer", who, { ally = ftNote.name }, db, rng)
      end
    end

    if QUEST_SITS[sitKey] then
      local qNote = findBestCueAlly("quest")
      if qNote and rollPass(GL.CHANCE.quest_helper, rng, force) then
        return pickFromCategory("quest_helper", who, { ally = qNote.name }, db, rng)
      end
    end
  end

  return nil
end

return GL
