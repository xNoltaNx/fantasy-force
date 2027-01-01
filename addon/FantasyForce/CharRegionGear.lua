-- FantasyForce: Smart Region Gear (automatic region & biome trinket / slot overrides for WoW Forever).
-- Layered cleanly on top of combat Equipment Sets:
--   * Scans bag & equipped tooltips via C_TooltipInfo (with hidden GameTooltip fallback) to auto-detect WoW Forever
--     biome, zone, and water conditional bonuses.
--   * Smart dual-trinket (slots 14 -> 13) & dual-ring (12 -> 11) allocation, explicit slot overrides, and full
--     support for any equippable slot (Cloak, Boots, Weapons, Armor, etc.).
--   * Optional per-rule Equipment Set filter ("All combat sets" or specific chosen sets); yields cleanly to Combat,
--     Dead/Casting, Mounted set swaps, Fishing Mode, and Profession sets; preserves original base items across
--     region-to-region chains and /reload; respects hand-swapped gear in any slot.
--   * Subtle 1-click Discovery Toast when entering a region carrying an unconfigured matching item (zero OnUpdate).
--   * Character Panel -> Sets -> Region drawer + subtle emerald-gold RG paperdoll slot badges & tooltip lines.
-- Loaded after CharSheet.lua, before CharTabs.lua. Plain Lua 5.1; 7-bit ASCII; zero taint; zero UISpecialFrames.

local _, ns = ...
if type(ns) ~= "table" or not ns.char or not ns.ff or not ns.ffx then return end
local C, ff, x = ns.char, ns.ff, ns.ffx
local ui = ff.ui
local try, str = ns.try, ns.str
local num = x.num
local type, pcall, ipairs, pairs, next, tostring, tonumber = type, pcall, ipairs, pairs, next, tostring, tonumber
local floor, max, min = math.floor, math.max, math.min
local sort = table.sort

local RG = {
  pending = false,
  _swapping = false,
  _bagRev = 0,
  _scanCache = nil,
  _scanRev = -1,
  _toastDismissed = {},
  _toastGen = 0,
  _bannerGen = 0,
  _nextId = 1,
}
ns.regionGear = RG
ff.regionGear = RG
C.regionGear = RG

-- ------------------------------------------------------- WoW Forever 10-biome map --
RG.BIOMES = {
  { key = "forest",     label = "Forest & Grassland",   short = "Forest" },
  { key = "marsh",      label = "Marsh & Swamp",        short = "Marsh" },
  { key = "wasteland",  label = "Wasteland",            short = "Wasteland" },
  { key = "desert",     label = "Desert",               short = "Desert" },
  { key = "snowy",      label = "Snowy",                short = "Snowy" },
  { key = "mountain",   label = "Mountainous",          short = "Mountain" },
  { key = "haunted",    label = "Haunted",              short = "Haunted" },
  { key = "cavern",     label = "Cavernous",            short = "Cavern" },
  { key = "stronghold", label = "Strongholds & Cities", short = "Stronghold" },
  { key = "volcanic",   label = "Volcanic",             short = "Volcanic" },
}

local BIOME_BY_KEY = {}
for _, b in ipairs(RG.BIOMES) do BIOME_BY_KEY[b.key] = b end

-- Situational creature-type & instance/context triggers (Undead, Dragonkin, Demons, Beasts, etc.)
RG.CREATURES = {
  { key = "undead",     label = "Undead",     short = "Undead" },
  { key = "dragonkin",  label = "Dragonkin",  short = "Dragonkin" },
  { key = "demon",      label = "Demons",     short = "Demon" },
  { key = "beast",      label = "Beasts",     short = "Beast" },
  { key = "elemental",  label = "Elementals", short = "Elemental" },
  { key = "giant",      label = "Giants",     short = "Giant" },
  { key = "humanoid",   label = "Humanoids",  short = "Humanoid" },
  { key = "mechanical", label = "Mechanical", short = "Mechanical" },
}

local CREATURE_BY_KEY = {}
for _, c in ipairs(RG.CREATURES) do CREATURE_BY_KEY[c.key] = c end

RG.CONTEXTS = {
  { key = "bg",       label = "Battlegrounds", short = "Battleground" },
  { key = "dungeon",  label = "Dungeons",      short = "Dungeon" },
  { key = "raid",     label = "Raids",         short = "Raid" },
  { key = "outdoors", label = "Outdoors",      short = "Outdoors" },
  { key = "indoors",  label = "Indoors",       short = "Indoors" },
}

local CONTEXT_BY_KEY = {}
for _, ctx in ipairs(RG.CONTEXTS) do CONTEXT_BY_KEY[ctx.key] = ctx end

-- Distinct, high-contrast Warcraft colors for every WoW Forever biome, creature type, context, water, zone, and base-gear revert.
RG.REGION_COLORS = {
  forest     = { 0.36, 0.88, 0.48, hex = "5ce07a" },
  marsh      = { 0.32, 0.84, 0.70, hex = "52d6b3" },
  wasteland  = { 0.88, 0.56, 0.34, hex = "e08f57" },
  desert     = { 0.98, 0.82, 0.40, hex = "fad166" },
  snowy      = { 0.62, 0.90, 1.00, hex = "9ee6ff" },
  mountain   = { 0.74, 0.82, 0.92, hex = "bdd1eb" },
  haunted    = { 0.76, 0.56, 0.98, hex = "c28ffa" },
  cavern     = { 0.56, 0.68, 0.98, hex = "8fadfa" },
  stronghold = { 0.96, 0.78, 0.32, hex = "f5c752" },
  volcanic   = { 1.00, 0.44, 0.24, hex = "ff703d" },
  undead     = { 0.64, 0.92, 0.46, hex = "a3eb75" },
  dragonkin  = { 1.00, 0.54, 0.34, hex = "ff8a57" },
  demon      = { 0.86, 0.44, 1.00, hex = "db70ff" },
  beast      = { 0.94, 0.72, 0.36, hex = "f0b85c" },
  elemental  = { 0.40, 0.86, 1.00, hex = "66dbff" },
  giant      = { 0.84, 0.74, 0.60, hex = "d6bd99" },
  humanoid   = { 0.92, 0.82, 0.66, hex = "ebd1a8" },
  mechanical = { 0.74, 0.84, 0.90, hex = "bdd6e6" },
  bg         = { 1.00, 0.38, 0.38, hex = "ff6161" },
  dungeon    = { 0.52, 0.82, 1.00, hex = "85d1ff" },
  raid       = { 0.98, 0.76, 0.30, hex = "fac24d" },
  outdoors   = { 0.56, 0.90, 0.56, hex = "8fe68f" },
  indoors    = { 0.76, 0.76, 0.86, hex = "c2c2db" },
  water      = { 0.28, 0.74, 1.00, hex = "47bdff" },
  zone       = { 0.95, 0.85, 0.56, hex = "f2d98f" },
  revert     = { 0.78, 0.80, 0.84, hex = "c7ccd6" },
}

function RG.regionColor(key)
  if type(key) == "string" then
    local low = key:lower():gsub("^%s+", ""):gsub("%s+$", "")
    if RG.REGION_COLORS[low] then return RG.REGION_COLORS[low] end
    for _, b in ipairs(RG.BIOMES) do
      if b.short:lower() == low or b.label:lower() == low then
        return RG.REGION_COLORS[b.key]
      end
    end
    for _, c in ipairs(RG.CREATURES) do
      if c.short:lower() == low or c.label:lower() == low then
        return RG.REGION_COLORS[c.key]
      end
    end
    for _, ctx in ipairs(RG.CONTEXTS) do
      if ctx.short:lower() == low or ctx.label:lower() == low then
        return RG.REGION_COLORS[ctx.key]
      end
    end
  end
  return RG.REGION_COLORS.zone
end

function RG.rulePrimaryColor(rule)
  if type(rule) == "table" then
    if type(rule.biomes) == "table" then
      for _, b in ipairs(RG.BIOMES) do
        if rule.biomes[b.key] then return RG.REGION_COLORS[b.key] end
      end
    end
    if type(rule.creatures) == "table" then
      for _, c in ipairs(RG.CREATURES) do
        if rule.creatures[c.key] then return RG.REGION_COLORS[c.key] end
      end
    end
    if type(rule.contexts) == "table" then
      for _, ctx in ipairs(RG.CONTEXTS) do
        if rule.contexts[ctx.key] then return RG.REGION_COLORS[ctx.key] end
      end
    end
    if rule.water then return RG.REGION_COLORS.water end
    if type(rule.zones) == "table" and next(rule.zones) ~= nil then
      return RG.REGION_COLORS.zone
    end
  end
  return RG.REGION_COLORS.forest
end

-- Multi-biome map for Classic + WoW Forever zones, cities, dungeons, raids, and battlegrounds.
RG.ZONE_BIOMES = {
  -- Forest & Grassland
  ["elwynn forest"] = { "forest" },
  ["westfall"] = { "forest" },
  ["ashenvale"] = { "forest" },
  ["teldrassil"] = { "forest" },
  ["mulgore"] = { "forest" },
  ["darkshore"] = { "forest" },
  ["hillsbrad foothills"] = { "forest" },
  ["arathi highlands"] = { "forest" },
  ["the hinterlands"] = { "forest", "mountain" },
  ["hinterlands"] = { "forest", "mountain" },
  ["stranglethorn vale"] = { "forest" },
  ["un'goro crater"] = { "forest" },
  ["feralas"] = { "forest" },
  ["felwood"] = { "forest", "haunted" },
  ["azshara"] = { "forest" },
  ["moonglade"] = { "forest" },
  ["riverglades"] = { "forest" },
  ["shen'dralas"] = { "forest" },
  ["shendralas"] = { "forest" },
  ["warsong gulch"] = { "forest" },
  ["arathi basin"] = { "forest" },
  ["zul'gurub"] = { "forest" },
  ["dire maul"] = { "stronghold", "forest" },
  -- Marsh & Swamp
  ["wetlands"] = { "marsh" },
  ["swamp of sorrows"] = { "marsh" },
  ["dustwallow marsh"] = { "marsh" },
  ["wailing caverns"] = { "marsh", "cavern" },
  ["maraudon"] = { "marsh", "cavern" },
  ["the temple of atal'hakkar"] = { "marsh", "cavern" },
  ["sunken temple"] = { "marsh", "cavern" },
  ["blackfathom deeps"] = { "marsh", "cavern" },
  ["the drowned city"] = { "marsh", "cavern" },
  ["drowned city"] = { "marsh", "cavern" },
  -- Wasteland
  ["blasted lands"] = { "wasteland" },
  ["badlands"] = { "wasteland", "desert" },
  ["desolace"] = { "wasteland" },
  ["eastern plaguelands"] = { "wasteland", "haunted" },
  ["western plaguelands"] = { "wasteland", "haunted" },
  ["the barrens"] = { "wasteland", "desert" },
  ["barrens"] = { "wasteland", "desert" },
  ["silithus"] = { "desert", "wasteland" },
  ["razorfen kraul"] = { "wasteland", "cavern" },
  ["razorfen downs"] = { "wasteland", "cavern", "haunted" },
  -- Desert
  ["tanaris"] = { "desert" },
  ["thousand needles"] = { "desert" },
  ["durotar"] = { "desert" },
  ["uldaman"] = { "desert", "cavern" },
  ["zul'farrak"] = { "desert" },
  ["ruins of ahn'qiraj"] = { "desert", "stronghold" },
  ["ahn'qiraj"] = { "desert", "cavern" },
  ["temple of ahn'qiraj"] = { "desert", "cavern" },
  -- Snowy
  ["dun morogh"] = { "snowy", "mountain" },
  ["alterac mountains"] = { "snowy", "mountain" },
  ["winterspring"] = { "snowy" },
  ["alterac valley"] = { "snowy", "forest" },
  -- Mountainous
  ["redridge mountains"] = { "mountain" },
  ["loch modan"] = { "mountain" },
  ["stonetalon mountains"] = { "mountain" },
  ["mount hyjal"] = { "forest", "mountain" },
  ["hyjal"] = { "forest", "mountain" },
  ["mt. hyjal"] = { "forest", "mountain" },
  ["hyjal summit"] = { "forest", "mountain" },
  ["the hyjal summit"] = { "forest", "mountain" },
  ["zephras isle"] = { "mountain" },
  ["skywall"] = { "mountain" },
  ["blackrock mountain"] = { "volcanic", "mountain" },
  -- Haunted
  ["duskwood"] = { "haunted" },
  ["tirisfal glades"] = { "haunted" },
  ["silverpine forest"] = { "haunted", "forest" },
  ["deadwind pass"] = { "haunted" },
  ["gilneas"] = { "haunted" },
  ["scholomance"] = { "haunted", "stronghold" },
  ["scarlet monastery"] = { "haunted", "stronghold" },
  ["stratholme"] = { "haunted", "stronghold", "wasteland" },
  ["shadowfang keep"] = { "haunted", "stronghold", "forest" },
  ["naxxramas"] = { "haunted", "stronghold" },
  ["karazhan crypts"] = { "haunted", "cavern" },
  ["ruins of lordaeron"] = { "haunted", "stronghold" },
  -- Cavernous & Underground
  ["the deadmines"] = { "cavern" },
  ["deadmines"] = { "cavern" },
  ["ragefire chasm"] = { "cavern", "volcanic" },
  ["gnomeregan"] = { "cavern", "stronghold" },
  ["onyxia's lair"] = { "cavern" },
  ["barrow deeps"] = { "cavern", "snowy" },
  ["vord'anaar prison"] = { "cavern", "stronghold" },
  ["caverns of time"] = { "cavern" },
  ["excavation site"] = { "cavern" },
  ["the excavation site"] = { "cavern" },
  ["excavation site: wetlands"] = { "marsh", "cavern" },
  ["blackmaw hold"] = { "cavern", "stronghold" },
  ["shaper's terrace"] = { "forest", "mountain" },
  ["shapers terrace"] = { "forest", "mountain" },
  ["the stockade"] = { "cavern", "stronghold" },
  ["stormwind stockade"] = { "cavern", "stronghold" },
  ["deeprun tram"] = { "cavern" },
  -- Strongholds & Cities
  ["stormwind city"] = { "stronghold" },
  ["stormwind"] = { "stronghold" },
  ["ironforge"] = { "stronghold", "cavern" },
  ["darnassus"] = { "stronghold", "forest" },
  ["orgrimmar"] = { "stronghold" },
  ["undercity"] = { "stronghold", "cavern", "haunted" },
  ["thunder bluff"] = { "stronghold" },
  ["city of dalaran"] = { "stronghold" },
  ["dalaran"] = { "stronghold" },
  ["hall of thanes"] = { "stronghold", "cavern" },
  ["krol'dok stronghold"] = { "stronghold" },
  ["krol'dok"] = { "stronghold" },
  ["kroldok"] = { "stronghold" },
  ["alcaz prison"] = { "stronghold" },
  ["alcaz island prison"] = { "stronghold" },
  -- Volcanic
  ["searing gorge"] = { "volcanic" },
  ["burning steppes"] = { "volcanic" },
  ["molten core"] = { "volcanic", "cavern" },
  ["blackrock depths"] = { "cavern", "volcanic", "stronghold" },
  ["blackrock spire"] = { "stronghold", "cavern", "volcanic", "mountain" },
  ["lower blackrock spire"] = { "stronghold", "cavern", "mountain" },
  ["upper blackrock spire"] = { "stronghold", "cavern", "volcanic" },
  ["blackwing lair"] = { "stronghold", "volcanic" },
}

RG.SUBZONE_BIOMES = {
  ["fire plume ridge"] = { "volcanic" },
  ["chillhowl cavern"] = { "snowy", "cavern" },
  ["chillhowl"] = { "snowy" },
  ["the great forge"] = { "cavern", "stronghold", "volcanic" },
  ["timbermaw hold"] = { "cavern" },
  ["booty bay"] = { "stronghold" },
  ["gadgetzan"] = { "stronghold", "desert" },
  ["everlook"] = { "stronghold", "snowy" },
  ["ratchet"] = { "stronghold" },
  ["theramore isle"] = { "stronghold" },
  ["blackrock spire"] = { "stronghold", "cavern", "volcanic" },
  ["the cauldron"] = { "volcanic" },
  ["slitherblade shore"] = { "marsh" },
  ["nordrassil"] = { "forest", "mountain" },
}

-- High-confidence dungeon / raid / zone creature-type affinities (layered with live out-of-combat target type).
RG.ZONE_CREATURES = {
  ["stratholme"] = { "undead" },
  ["scholomance"] = { "undead" },
  ["naxxramas"] = { "undead" },
  ["razorfen downs"] = { "undead" },
  ["karazhan crypts"] = { "undead" },
  ["eastern plaguelands"] = { "undead" },
  ["western plaguelands"] = { "undead" },
  ["ruins of lordaeron"] = { "undead" },
  ["duskwood"] = { "undead" },
  ["onyxia's lair"] = { "dragonkin" },
  ["blackwing lair"] = { "dragonkin" },
  ["upper blackrock spire"] = { "dragonkin" },
  ["blasted lands"] = { "demon" },
  ["dire maul"] = { "demon" },
  ["molten core"] = { "elemental" },
  ["gnomeregan"] = { "mechanical" },
}

RG.SUBZONE_CREATURES = {
  ["graveyard"] = { "undead" },
  ["wyrmbog"] = { "dragonkin" },
  ["mazthoril"] = { "dragonkin" },
  ["dreadmaul rock"] = { "dragonkin" },
  ["grim batol"] = { "dragonkin" },
  ["blackwing"] = { "dragonkin" },
  ["darkwhisper gorge"] = { "demon" },
  ["jaedenar"] = { "demon" },
  ["shadow hold"] = { "demon" },
  ["tainted scar"] = { "demon" },
}

-- Keyword patterns used inside conditional tooltip lines to map WoW Forever text -> biome keys.
local BIOME_KEYWORDS = {
  { key = "forest",     words = { "forest and grassland", "forests and grasslands", "forest", "grassland", "woodland", "jungle" } },
  { key = "marsh",      words = { "marsh and swamp", "marshes and swamps", "marsh", "swamp", "wetland", "bog", "mire" } },
  { key = "wasteland",  words = { "wasteland", "plagueland", "blighted" } },
  { key = "desert",     words = { "desert", "arid", "sand dune" } },
  { key = "snowy",      words = { "snowy", "tundra", "arctic", "frozen", "snow" } },
  { key = "mountain",   words = { "mountainous", "mountain", "highland", "crag" } },
  { key = "haunted",    words = { "haunted", "cursed land", "undead-infested" } },
  { key = "cavern",     words = { "cavernous and underground", "cavernous", "underground", "subterranean", "cavern", "cave" } },
  { key = "stronghold", words = { "strongholds and cities", "stronghold", "citadel", "fortress", "cities", "city" } },
  { key = "volcanic",   words = { "volcanic", "volcano", "lava", "magma" } },
}

local CREATURE_KEYWORDS = {
  { key = "undead",     words = { "undead", "scourge", "scourgestone", "scourgestones" } },
  { key = "dragonkin",  words = { "dragonkin", "dragons", "dragon", "drake", "wyrm", "shadow flame" } },
  { key = "demon",      words = { "demons", "demon", "demonic" } },
  { key = "beast",      words = { "beasts", "beast" } },
  { key = "elemental",  words = { "elementals", "elemental" } },
  { key = "giant",      words = { "giants", "giant" } },
  { key = "humanoid",   words = { "humanoids", "humanoid" } },
  { key = "mechanical", words = { "mechanicals", "mechanical" } },
}

local CONTEXT_KEYWORDS = {
  { key = "bg",       words = { "battlegrounds", "battleground", "in pvp", "against players", "enemy players" } },
  { key = "dungeon",  words = { "in dungeons", "in a dungeon", "5-player", "party instances" } },
  { key = "raid",     words = { "in raids", "in a raid", "raid instances" } },
  { key = "outdoors", words = { "while outdoors", "when outdoors", "in outdoor" } },
  { key = "indoors",  words = { "while indoors", "when indoors", "in indoor" } },
}

local COND_PATTERNS = {
  "while in ", "when in ", "while inside ", "when inside ",
  "while fighting in ", "when fighting in ", "while exploring ",
  "in or on water", "in or near water", "while swimming", "while in water", "when in water",
  "underwater", "swim speed",
  "areas", "zones", "regions", "environments", "biome",
  "bonus in ", "increased in ", "doubled in ", "tripled in ", "stronger in ", "empowered in ",
  "only works in ", "only usable in ", "active in ",
  "battleground", "in dungeons", "in a dungeon", "in raids", "in a raid", "outdoors", "indoors",
}

local CREATURE_LINE_PATTERNS = {
  "against ", "done to ", "dealt to ", "damage to ", "healing to ", "when fighting ", "while fighting ",
  "when attacking ", "while attacking ", "when battling ", "while battling ",
  "when in combat with ", "while in combat with ",
  "versus ", "vs ", "vs. ", "from the undead", "from undead", "from dragon", "from demon",
  "from beast", "from elemental", "from giant", "from humanoid", "from mechanical",
  "to the undead", "to undead", "to dragon", "to demon", "to beast", "to elemental",
  "to giant", "to humanoid", "to mechanical",
  "slaying", "scourgestone", "shadow flame", "silithid", "qiraji",
}

local REJECT_PATTERNS = {
  "teleport", "returns you to", "transports",
  "summons a", "summons an", "activates your", "calls forth",
  "creates a", "conjures a", "transforms you", "teaches you", "companion",
}

local WATER_PATTERNS = {
  "in or on water", "in or near water", "while swimming", "while in water", "when in water",
  "underwater", "swim speed",
}

local SLOT_SHORT = {
  [1] = "Head", [2] = "Neck", [3] = "Shldr", [5] = "Chest", [6] = "Waist", [7] = "Legs",
  [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Ring 1", [12] = "Ring 2",
  [13] = "T1", [14] = "T2", [15] = "Back", [16] = "Main", [17] = "Off", [18] = "Ranged",
}

local SLOT_FULL = {
  [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist", [7] = "Legs",
  [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Finger 1", [12] = "Finger 2",
  [13] = "Trinket 1", [14] = "Trinket 2", [15] = "Back", [16] = "Main Hand", [17] = "Off Hand", [18] = "Ranged",
}

local STYLE = {
  emText = { 0.34, 0.92, 0.66 },
  emFill = { 0.06, 0.17, 0.12, 0.95 },
  emEdge = { 0.30, 0.85, 0.60, 0.95 },
  offFill = { 0.06, 0.055, 0.05, 0.94 },
  offEdge = { 0.42, 0.35, 0.22, 0.72 },
  goldFill = { 0.18, 0.14, 0.07, 0.95 },
  goldEdge = { 0.90, 0.74, 0.36, 0.95 },
  cardFill = { 0.075, 0.070, 0.064, 0.96 },
  cardActFill = { 0.065, 0.125, 0.098, 0.96 },
  cardEdge = { 0.44, 0.36, 0.22, 0.75 },
  wellFill = { 0.036, 0.035, 0.040, 0.96 },
}

-- ------------------------------------------------------- safe primitives --
local function isSec(v)
  return C.secret and C.secret(v) or (type(issecretvalue) == "function" and issecretvalue(v) and true or false)
end

local function sstr(v)
  if v == nil or isSec(v) or type(v) ~= "string" then return "" end
  return v
end

local function trim(s)
  return (sstr(s):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function norm(s)
  return trim(s):lower():gsub("%s+", " ")
end

local function linkSig(link)
  if type(link) ~= "string" or isSec(link) then return nil end
  local id, ench = link:match("item:(%d+):(%d*)")
  if not id then return nil end
  return id .. ":" .. (ench ~= "" and ench or "0")
end

local function wornItem(slot)
  if type(GetInventoryItemID) ~= "function" then return nil end
  local ok, id = pcall(GetInventoryItemID, "player", slot)
  if not ok or isSec(id) then return nil end
  return tonumber(id) or 0
end

local function wornSig(slot)
  if type(GetInventoryItemLink) ~= "function" then return nil end
  local ok, link = pcall(GetInventoryItemLink, "player", slot)
  if not ok or isSec(link) then return nil end
  return linkSig(link)
end

local function bagLink(bag, bagSlot)
  if type(C_Container) == "table" and type(C_Container.GetContainerItemLink) == "function" then
    local ok, link = pcall(C_Container.GetContainerItemLink, bag, bagSlot)
    if ok and not isSec(link) and type(link) == "string" then return link end
  end
  if type(GetContainerItemLink) == "function" then
    local ok, link = pcall(GetContainerItemLink, bag, bagSlot)
    if ok and not isSec(link) and type(link) == "string" then return link end
  end
  return nil
end

local function itemMeta(itemID, fallbackLink)
  itemID = tonumber(itemID)
  if not itemID or itemID <= 0 then return nil end
  local infoFn = (type(C_Item) == "table" and C_Item.GetItemInfo) or GetItemInfo
  local instFn = (type(C_Item) == "table" and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  local name, quality, equipLoc, icon
  if type(infoFn) == "function" then
    local ok, a, _, c, _, _, _, _, _, i, j = pcall(infoFn, fallbackLink or itemID)
    if ok then
      if not isSec(a) and type(a) == "string" and a ~= "" then name = a end
      if not isSec(c) and type(c) == "number" then quality = c end
      if not isSec(i) and type(i) == "string" and i ~= "" then equipLoc = i end
      if not isSec(j) and j ~= nil and j ~= "" then icon = j end
    end
  end
  if (not equipLoc or not icon) and type(instFn) == "function" then
    local ok2, _, _, _, eq2, ic2 = pcall(instFn, itemID)
    if ok2 then
      if not equipLoc and not isSec(eq2) and type(eq2) == "string" and eq2 ~= "" then equipLoc = eq2 end
      if not icon and not isSec(ic2) and ic2 ~= nil and ic2 ~= "" then icon = ic2 end
    end
  end
  if not name and type(fallbackLink) == "string" and not isSec(fallbackLink) then
    name = fallbackLink:match("|h%[(.-)%]|h")
  end
  local slots = equipLoc and C.FITS and C.FITS[equipLoc] or nil
  if not slots or #slots == 0 then return nil end
  return {
    itemID = itemID,
    name = name or ("Item " .. tostring(itemID)),
    quality = quality or 1,
    equipLoc = equipLoc,
    slots = slots,
    icon = icon or x.QUESTION_ICON,
  }
end

local function qualColor(q, bg)
  local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q or 1]
  if c then return ui.legible(c.r, c.g, c.b, bg or C.INK.card) end
  return C.INK.text[1], C.INK.text[2], C.INK.text[3]
end

local function rgbHex(r, g, b)
  return string.format("%02x%02x%02x",
    floor(max(0, min(1, r or 1)) * 255 + 0.5),
    floor(max(0, min(1, g or 1)) * 255 + 0.5),
    floor(max(0, min(1, b or 1)) * 255 + 0.5))
end

local function copyMap(t)
  local out = {}
  if type(t) == "table" then
    for k, v in pairs(t) do if v then out[k] = v end end
  end
  return out
end

local function mapEmpty(t)
  return type(t) ~= "table" or next(t) == nil
end

-- ------------------------------------------------------- persistence --
function RG.db()
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  local d = FantasyForceCharDB.regionGear
  if type(d) ~= "table" then
    d = { enabled = true, toastEnabled = true, rules = {}, ignored = {}, swap = {} }
    FantasyForceCharDB.regionGear = d
  end
  if d.enabled == nil then d.enabled = true end
  if d.toastEnabled == nil then d.toastEnabled = true end
  if type(d.rules) ~= "table" then d.rules = {} end
  if type(d.ignored) ~= "table" then d.ignored = {} end
  if type(d.swap) ~= "table" then d.swap = {} end
  for _, r in ipairs(d.rules) do
    local n = type(r.id) == "string" and tonumber(r.id:match("^rg(%d+)$")) or 0
    if n >= RG._nextId then RG._nextId = n + 1 end
  end
  return d
end

local function nextRuleId()
  local id = "rg" .. tostring(RG._nextId)
  RG._nextId = RG._nextId + 1
  return id
end

-- ------------------------------------------------------- location, creature & context classifier --
local TARGET_CREATURE_MAP = {
  undead = "undead",
  dragonkin = "dragonkin",
  demon = "demon",
  beast = "beast",
  elemental = "elemental",
  giant = "giant",
  humanoid = "humanoid",
  mechanical = "mechanical",
}

local function nowTime()
  return type(GetTime) == "function" and tonumber(try(GetTime)) or 0
end

local function inCombatNow()
  local lk = type(InCombatLockdown) == "function" and try(InCombatLockdown) or false
  if not isSec(lk) and lk then return true end
  local af = type(UnitAffectingCombat) == "function" and try(UnitAffectingCombat, "player") or false
  if not isSec(af) and af then return true end
  return false
end

local function inFlightNow()
  if type(UnitOnTaxi) == "function" then
    local taxi = try(UnitOnTaxi, "player")
    if not isSec(taxi) and taxi then return true end
  end
  if type(IsFlying) == "function" then
    local fly = try(IsFlying)
    if not isSec(fly) and fly then return true end
  end
  return false
end

local function currentHostileTargetCreature()
  if type(UnitExists) ~= "function" or type(UnitCanAttack) ~= "function" or type(UnitCreatureType) ~= "function" then
    return nil, false
  end
  local exists = try(UnitExists, "target")
  if isSec(exists) or not exists then return nil, false end
  local canAtk = try(UnitCanAttack, "player", "target")
  if isSec(canAtk) or not canAtk then return nil, false end
  if type(UnitIsDeadOrGhost) == "function" then
    local dead = try(UnitIsDeadOrGhost, "target")
    if isSec(dead) or dead then return nil, false end
  end
  if type(UnitIsPlayer) == "function" then
    local isPlr = try(UnitIsPlayer, "target")
    if isSec(isPlr) or isPlr then return nil, true end
  end
  local raw = try(UnitCreatureType, "target")
  if isSec(raw) or type(raw) ~= "string" then return nil, true end
  return TARGET_CREATURE_MAP[norm(raw)], true
end

function RG.currentLocation()
  local rawReal = type(GetRealZoneText) == "function" and try(GetRealZoneText) or nil
  local zone = trim(rawReal)
  if zone == "" and type(GetZoneText) == "function" then
    zone = trim(try(GetZoneText))
  end
  local subZone = type(GetSubZoneText) == "function" and trim(try(GetSubZoneText)) or ""
  local water = type(IsSwimming) == "function" and (not isSec(try(IsSwimming)) and try(IsSwimming) and true or false) or false
  local zKey, sKey = norm(zone), norm(subZone)
  local biomes, biomeList = {}, {}
  local function addBiome(k)
    if k and BIOME_BY_KEY[k] and not biomes[k] then
      biomes[k] = true
      biomeList[#biomeList + 1] = k
    end
  end
  for _, b in ipairs(RG.ZONE_BIOMES[zKey] or {}) do addBiome(b) end
  for _, b in ipairs(RG.SUBZONE_BIOMES[sKey] or {}) do addBiome(b) end
  -- Partial fallback if subzone contains a known subzone key (e.g. "Chillhowl Depths")
  if sKey ~= "" and not RG.SUBZONE_BIOMES[sKey] then
    for k, list in pairs(RG.SUBZONE_BIOMES) do
      if sKey:find(k, 1, true) then
        for _, b in ipairs(list) do addBiome(b) end
      end
    end
  end
  -- Creature-type affinities: zone + subzone + live/sticky out-of-combat hostile target
  local creatures, creatureList = {}, {}
  local function addCreature(k)
    if k and CREATURE_BY_KEY[k] and not creatures[k] then
      creatures[k] = true
      creatureList[#creatureList + 1] = k
    end
  end
  for _, cKey in ipairs(RG.ZONE_CREATURES[zKey] or {}) do addCreature(cKey) end
  for _, cKey in ipairs(RG.SUBZONE_CREATURES[sKey] or {}) do addCreature(cKey) end
  if sKey ~= "" and not RG.SUBZONE_CREATURES[sKey] then
    for k, list in pairs(RG.SUBZONE_CREATURES) do
      if sKey:find(k, 1, true) then
        for _, cKey in ipairs(list) do addCreature(cKey) end
      end
    end
  end
  local resting = type(IsResting) == "function" and (not isSec(try(IsResting)) and try(IsResting) and true or false) or false
  if resting or (RG._targetZone and RG._targetZone ~= zKey) then
    RG._targetCreature, RG._targetZone = nil, nil
  end
  if not inCombatNow() then
    local tgtC, isHostile = currentHostileTargetCreature()
    if isHostile then
      if tgtC then
        RG._targetCreature, RG._targetZone = tgtC, zKey
      else
        RG._targetCreature, RG._targetZone = nil, nil
      end
    end
  end
  if RG._targetCreature and not resting then addCreature(RG._targetCreature) end
  -- Instance / outdoor / indoor contexts
  local contexts = {}
  if type(IsInInstance) == "function" then
    local okI, inInst, instType = pcall(IsInInstance)
    if okI and not isSec(inInst) and inInst and not isSec(instType) then
      if instType == "pvp" then contexts.bg = true
      elseif instType == "party" then contexts.dungeon = true
      elseif instType == "raid" then contexts.raid = true end
    end
  end
  if zKey == "warsong gulch" or zKey == "arathi basin" or zKey == "alterac valley" then
    contexts.bg = true
  end
  if type(IsOutdoors) == "function" then
    local okO, v = pcall(IsOutdoors)
    if okO and not isSec(v) and v then contexts.outdoors = true end
  end
  if type(IsIndoors) == "function" then
    local okIn, v = pcall(IsIndoors)
    if okIn and not isSec(v) and v then contexts.indoors = true end
  end
  local parts = {}
  for _, k in ipairs(biomeList) do parts[#parts + 1] = BIOME_BY_KEY[k].short end
  if water then parts[#parts + 1] = "Water" end
  return {
    zone = zone,
    subZone = subZone,
    zoneKey = zKey,
    subZoneKey = sKey,
    biomes = biomes,
    biomeList = biomeList,
    creatures = creatures,
    creatureList = creatureList,
    contexts = contexts,
    water = water,
    biomeSummary = #parts > 0 and table.concat(parts, " \194\183 ") or "No biome match",
  }
end

-- ------------------------------------------------------- tooltip scanner --
local function isRejectedLine(low)
  if low == "" then return true end
  if low:sub(1, 1) == '"' or low:sub(1, 1) == "'" then return true end
  if low:find("^requires ") or low:find("^quest item") or low:find("^binds ")
    or low:find("^classes:") or low:find("^races:") or low:find("^unique") or low:find("^set:") then
    return true
  end
  for _, pat in ipairs(REJECT_PATTERNS) do
    if low:find(pat, 1, true) then return true end
  end
  return false
end

local function isConditionalLine(low)
  if isRejectedLine(low) then return false end
  for _, pat in ipairs(COND_PATTERNS) do
    if low:find(pat, 1, true) then return true end
  end
  return false
end

local function isCreatureLine(low)
  if isRejectedLine(low) then return false end
  for _, pat in ipairs(CREATURE_LINE_PATTERNS) do
    if low:find(pat, 1, true) then return true end
  end
  return false
end

-- Word-boundary-safe check so "cave" does not match "scavenger" or "snow" inside another word.
local function hasPhrase(low, phrase)
  local pat = "%f[%a]" .. phrase:gsub("([^%w%s])", "%%%1") .. "%f[%A]"
  return low:find(pat) ~= nil
end

function RG.parseTooltipLines(lines)
  local biomes, zones, creatures, contexts, water, bonusText = {}, {}, {}, {}, false, nil
  local matched = false
  if type(lines) ~= "table" then
    return { biomes = biomes, zones = zones, creatures = creatures, contexts = contexts,
      water = false, bonusText = nil, matched = false }
  end
  for i = 2, #lines do
    local raw = trim(lines[i])
    local low = raw:lower()
    if not isRejectedLine(low) then
      local lineHit = false
      local condLine = isConditionalLine(low)
      local creatLine = isCreatureLine(low)
      if condLine then
        for _, wp in ipairs(WATER_PATTERNS) do
          if low:find(wp, 1, true) then
            water = true
            lineHit = true
            break
          end
        end
        for _, entry in ipairs(BIOME_KEYWORDS) do
          for _, word in ipairs(entry.words) do
            if hasPhrase(low, word) then
              biomes[entry.key] = true
              lineHit = true
              break
            end
          end
        end
        for _, entry in ipairs(CONTEXT_KEYWORDS) do
          for _, word in ipairs(entry.words) do
            if hasPhrase(low, word) then
              contexts[entry.key] = true
              lineHit = true
              break
            end
          end
        end
        -- Match explicit zone/dungeon/raid names after "in " / "inside "
        if low:find(" in ", 1, true) or low:find("^in ", 1, true) or low:find("inside ", 1, true) then
          for zKey in pairs(RG.ZONE_BIOMES) do
            if #zKey >= 6 and (low:find("in " .. zKey, 1, true) or low:find("in the " .. zKey, 1, true)
              or low:find("inside " .. zKey, 1, true) or low:find("inside the " .. zKey, 1, true)) then
              local disp = zKey:gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end)
              zones[zKey] = disp
              lineHit = true
            end
          end
        end
      end
      if creatLine then
        for _, entry in ipairs(CREATURE_KEYWORDS) do
          for _, word in ipairs(entry.words) do
            if hasPhrase(low, word) then
              creatures[entry.key] = true
              lineHit = true
              break
            end
          end
        end
        if low:find("shadow flame", 1, true) then
          creatures.dragonkin = true
          zones["onyxia's lair"] = "Onyxia's Lair"
          zones["blackwing lair"] = "Blackwing Lair"
          lineHit = true
        end
        if hasPhrase(low, "silithid") or hasPhrase(low, "qiraji") then
          zones["silithus"] = "Silithus"
          zones["ruins of ahn'qiraj"] = "Ruins of Ahn'Qiraj"
          zones["temple of ahn'qiraj"] = "Temple of Ahn'Qiraj"
          lineHit = true
        end
      end
      if lineHit then
        matched = true
        if not bonusText then bonusText = raw end
      end
    end
  end
  return { biomes = biomes, zones = zones, creatures = creatures, contexts = contexts,
    water = water, bonusText = bonusText, matched = matched }
end

local function readTooltipLines(bag, bagSlot, invSlot)
  if type(C_TooltipInfo) == "table" then
    local data
    if bag ~= nil and bagSlot ~= nil and type(C_TooltipInfo.GetBagItem) == "function" then
      data = try(C_TooltipInfo.GetBagItem, bag, bagSlot)
    elseif invSlot ~= nil and type(C_TooltipInfo.GetInventoryItem) == "function" then
      data = try(C_TooltipInfo.GetInventoryItem, "player", invSlot)
    end
    if data and not isSec(data) and type(data) == "table" and type(data.lines) == "table" and not isSec(data.lines) then
      local out = {}
      for i = 1, #data.lines do
        local ln = data.lines[i]
        if type(ln) == "table" and not isSec(ln) then
          local txt = sstr(ln.leftText)
          if txt ~= "" then out[#out + 1] = txt end
        end
      end
      if #out > 0 then return out end
    end
  end
  -- Fallback hidden scanning GameTooltip (zero GameTooltip mutation, zero taint)
  local tip = RG._scanTip
  if not tip then
    local ok, f = pcall(CreateFrame, "GameTooltip", "FantasyForceRegionScan", UIParent, "GameTooltipTemplate")
    if not ok or not f then return nil end
    tip, RG._scanTip = f, f
  end
  try(tip.SetOwner, tip, UIParent, "ANCHOR_NONE")
  try(tip.ClearLines, tip)
  if bag ~= nil and bagSlot ~= nil then
    try(tip.SetBagItem, tip, bag, bagSlot)
  elseif invSlot ~= nil then
    try(tip.SetInventoryItem, tip, "player", invSlot)
  else
    return nil
  end
  local n = num(try(tip.NumLines, tip), 0)
  if n < 2 then return nil end
  local out = {}
  for i = 1, n do
    local fs = _G["FantasyForceRegionScanTextLeft" .. i]
    local txt = fs and sstr(try(fs.GetText, fs)) or ""
    if txt ~= "" then out[#out + 1] = txt end
  end
  return out
end

function RG.scanItem(itemID, bag, bagSlot, invSlot, link)
  local meta = itemMeta(itemID, link)
  if not meta then return nil end
  local lines = readTooltipLines(bag, bagSlot, invSlot)
  local parsed = RG.parseTooltipLines(lines)
  meta.biomes = parsed.biomes
  meta.zones = parsed.zones
  meta.creatures = parsed.creatures
  meta.contexts = parsed.contexts
  meta.water = parsed.water
  meta.bonusText = parsed.bonusText
  meta.matched = parsed.matched
  meta.bag, meta.bagSlot, meta.invSlot = bag, bagSlot, invSlot
  meta.sig = linkSig(link) or (tostring(itemID) .. ":0")
  return meta
end

function RG.scanInventory(force)
  if not force and RG._scanCache and RG._scanRev == RG._bagRev then
    return RG._scanCache
  end
  local seen = {}
  local detected, equippable = {}, {}
  local function consider(itemID, bag, bagSlot, invSlot, link)
    itemID = tonumber(itemID)
    if not itemID or itemID <= 0 or seen[itemID] then return end
    local rec = RG.scanItem(itemID, bag, bagSlot, invSlot, link)
    if not rec then return end
    seen[itemID] = true
    equippable[#equippable + 1] = rec
    if rec.matched then detected[#detected + 1] = rec end
  end
  -- Scan bags 0..4 first (preferred source for new overrides), then equipped slots 1..19
  local numSlotsFn = (type(C_Container) == "table" and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local idFn = (type(C_Container) == "table" and C_Container.GetContainerItemID) or GetContainerItemID
  if type(numSlotsFn) == "function" and type(idFn) == "function" then
    for bag = 0, num(NUM_BAG_SLOTS, 4) do
      local n = num(try(numSlotsFn, bag), 0)
      for bs = 1, n do
        local id = try(idFn, bag, bs)
        if id and not isSec(id) then
          consider(id, bag, bs, nil, bagLink(bag, bs))
        end
      end
    end
  end
  for slot = 1, 19 do
    local id = wornItem(slot)
    if id and id > 0 then
      local link = type(GetInventoryItemLink) == "function" and try(GetInventoryItemLink, "player", slot) or nil
      consider(id, nil, nil, slot, link)
    end
  end
  local function sortItems(list)
    sort(list, function(a, b)
      local ta = a.equipLoc == "INVTYPE_TRINKET" and 0 or 1
      local tb = b.equipLoc == "INVTYPE_TRINKET" and 0 or 1
      if ta ~= tb then return ta < tb end
      local da = a.matched and 0 or 1
      local db2 = b.matched and 0 or 1
      if da ~= db2 then return da < db2 end
      return a.name:lower() < b.name:lower()
    end)
  end
  sortItems(detected)
  sortItems(equippable)
  RG._scanCache = { detected = detected, equippable = equippable }
  RG._scanRev = RG._bagRev
  return RG._scanCache
end

-- ------------------------------------------------------- rule labels & management --
function RG.regionLabel(rule)
  local parts = {}
  for _, b in ipairs(RG.BIOMES) do
    if rule.biomes and rule.biomes[b.key] then parts[#parts + 1] = b.short end
  end
  for _, c in ipairs(RG.CREATURES) do
    if rule.creatures and rule.creatures[c.key] then parts[#parts + 1] = c.short end
  end
  for _, ctx in ipairs(RG.CONTEXTS) do
    if rule.contexts and rule.contexts[ctx.key] then parts[#parts + 1] = ctx.short end
  end
  if type(rule.zones) == "table" then
    local zList = {}
    for _, disp in pairs(rule.zones) do zList[#zList + 1] = tostring(disp) end
    sort(zList)
    for _, z in ipairs(zList) do parts[#parts + 1] = z end
  end
  if rule.water then parts[#parts + 1] = "Water" end
  if #parts == 0 then return "Pick region..." end
  return table.concat(parts, " \194\183 ")
end

function RG.slotLabel(rule)
  if rule.slotMode == "auto" or rule.slotMode == nil then
    if rule.equipLoc == "INVTYPE_TRINKET" then return "Auto T" end
    if rule.equipLoc == "INVTYPE_FINGER" then return "Auto R" end
    local slots = rule.equipLoc and C.FITS and C.FITS[rule.equipLoc] or nil
    if slots and slots[1] then return SLOT_SHORT[slots[1]] or "Auto" end
    return "Auto"
  end
  return SLOT_SHORT[tonumber(rule.slotMode) or 0] or "Auto"
end

function RG.setsLabel(rule)
  if mapEmpty(rule.sets) then return "All combat sets" end
  local names = {}
  for _, nm in pairs(rule.sets) do names[#names + 1] = tostring(nm) end
  sort(names)
  if #names == 1 then return names[1] end
  return tostring(#names) .. " sets"
end

function RG.findRule(ruleId)
  local d = RG.db()
  for i, r in ipairs(d.rules) do
    if r.id == ruleId then return r, i end
  end
  return nil, nil
end

function RG.ruleForItem(itemID)
  itemID = tonumber(itemID)
  if not itemID then return nil end
  for _, r in ipairs(RG.db().rules) do
    if r.itemID == itemID then return r end
  end
  return nil
end

function RG.addRule(spec)
  if type(spec) ~= "table" then return nil end
  local itemID = tonumber(spec.itemID)
  if not itemID then return nil end
  local meta = itemMeta(itemID) or {}
  local existing = RG.ruleForItem(itemID)
  if existing then
    existing.enabled = true
    if type(spec.biomes) == "table" then existing.biomes = copyMap(spec.biomes) end
    if type(spec.zones) == "table" then existing.zones = copyMap(spec.zones) end
    if type(spec.creatures) == "table" then existing.creatures = copyMap(spec.creatures) end
    if type(spec.contexts) == "table" then existing.contexts = copyMap(spec.contexts) end
    if spec.water ~= nil then existing.water = spec.water and true or false end
    if spec.slotMode ~= nil then existing.slotMode = spec.slotMode end
    if spec.sets ~= nil then existing.sets = mapEmpty(spec.sets) and nil or copyMap(spec.sets) end
    RG.db().ignored[itemID] = nil
    RG.evaluate("rule-update")
    return existing
  end
  local r = {
    id = nextRuleId(),
    itemID = itemID,
    name = spec.name or meta.name or ("Item " .. tostring(itemID)),
    icon = spec.icon or meta.icon or x.QUESTION_ICON,
    quality = spec.quality or meta.quality or 1,
    equipLoc = spec.equipLoc or meta.equipLoc or "INVTYPE_TRINKET",
    slotMode = spec.slotMode or "auto",
    biomes = copyMap(spec.biomes),
    zones = copyMap(spec.zones),
    creatures = copyMap(spec.creatures),
    contexts = copyMap(spec.contexts),
    water = spec.water and true or false,
    sets = (type(spec.sets) == "table" and not mapEmpty(spec.sets)) and copyMap(spec.sets) or nil,
    enabled = spec.enabled ~= false,
    autoDetected = spec.autoDetected and true or false,
    bonusText = spec.bonusText,
  }
  local d = RG.db()
  d.rules[#d.rules + 1] = r
  d.ignored[itemID] = nil
  if RG.toast and RG.toast:IsShown() and RG.toast.item and RG.toast.item.itemID == itemID then
    RG.hideToast()
  end
  RG.evaluate("rule-add")
  return r
end

function RG.removeRule(ruleId)
  local r, idx = RG.findRule(ruleId)
  if not idx then return false end
  table.remove(RG.db().rules, idx)
  RG.evaluate("rule-remove")
  return true
end

function RG.toggleRule(ruleId, on)
  local r = RG.findRule(ruleId)
  if not r then return false end
  if on == nil then r.enabled = not r.enabled else r.enabled = on and true or false end
  RG.evaluate("rule-toggle")
  return r.enabled
end

function RG.moveRule(ruleId, delta)
  local d = RG.db()
  local _, idx = RG.findRule(ruleId)
  if not idx then return false end
  local target = idx + (delta or 0)
  if target < 1 or target > #d.rules then return false end
  d.rules[idx], d.rules[target] = d.rules[target], d.rules[idx]
  RG.evaluate("rule-move")
  return true
end

function RG.cycleRuleSlot(ruleId)
  local r = RG.findRule(ruleId)
  if not r then return nil end
  local slots = r.equipLoc and C.FITS and C.FITS[r.equipLoc] or nil
  if not slots or #slots <= 1 then
    r.slotMode = "auto"
    return r.slotMode
  end
  if r.slotMode == "auto" or r.slotMode == nil then
    r.slotMode = slots[1]
  else
    local nextSlot = "auto"
    for i, s in ipairs(slots) do
      if s == r.slotMode and slots[i + 1] then nextSlot = slots[i + 1] break end
    end
    r.slotMode = nextSlot
  end
  RG.evaluate("rule-slot")
  return r.slotMode
end

function RG.setRuleSets(ruleId, setsMap)
  local r = RG.findRule(ruleId)
  if not r then return false end
  r.sets = (type(setsMap) == "table" and not mapEmpty(setsMap)) and copyMap(setsMap) or nil
  RG.evaluate("rule-sets")
  return true
end

function RG.setRuleRegions(ruleId, biomes, zones, water, creatures, contexts)
  local r = RG.findRule(ruleId)
  if not r then return false end
  r.biomes = copyMap(biomes)
  r.zones = copyMap(zones)
  r.water = water and true or false
  if creatures ~= nil then r.creatures = copyMap(creatures) end
  if contexts ~= nil then r.contexts = copyMap(contexts) end
  RG.evaluate("rule-regions")
  return true
end

function RG.ignoreItem(itemID)
  itemID = tonumber(itemID)
  if not itemID then return end
  RG.db().ignored[itemID] = true
  RG.hideToast()
  if C.drawRegionDrawer then pcall(C.drawRegionDrawer) end
end

function RG.setEnabled(on)
  local d = RG.db()
  d.enabled = on and true or false
  RG.evaluate("master-toggle")
end

-- ------------------------------------------------------- bag & equip helpers --
local function findBagItem(itemID, wantSig)
  local numSlotsFn = (type(C_Container) == "table" and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local idFn = (type(C_Container) == "table" and C_Container.GetContainerItemID) or GetContainerItemID
  if type(numSlotsFn) ~= "function" or type(idFn) ~= "function" then return nil, nil end
  local fbBag, fbSlot
  for bag = 0, num(NUM_BAG_SLOTS, 4) do
    local n = num(try(numSlotsFn, bag), 0)
    for bs = 1, n do
      local id = try(idFn, bag, bs)
      if id and not isSec(id) and tonumber(id) == itemID then
        local sig = linkSig(bagLink(bag, bs))
        if wantSig and sig == wantSig then return bag, bs end
        if not fbBag then fbBag, fbSlot = bag, bs end
      end
    end
  end
  return fbBag, fbSlot
end

local function isInvSlotLocked(slot)
  if type(IsInventoryItemLocked) ~= "function" then return false end
  local v = try(IsInventoryItemLocked, slot)
  return (not isSec(v)) and v and true or false
end

local function isBagSlotLocked(bag, bs)
  if type(C_Container) == "table" and type(C_Container.GetContainerItemInfo) == "function" then
    local info = try(C_Container.GetContainerItemInfo, bag, bs)
    if type(info) == "table" and not isSec(info) and not isSec(info.isLocked) then
      return info.isLocked and true or false
    end
  elseif type(GetContainerItemInfo) == "function" then
    local _, _, locked = try(GetContainerItemInfo, bag, bs)
    if not isSec(locked) then return locked and true or false end
  end
  return false
end

local function equipToSlot(slot, itemID, wantSig)
  if not slot or not itemID or itemID <= 0 then return false, nil, false end
  local curId, curSig = wornItem(slot), wornSig(slot)
  if curId == itemID and (not wantSig or not curSig or curSig == wantSig) then
    return true, curSig, false
  end
  if isInvSlotLocked(slot) then return false, nil, false end
  local bag, bs = findBagItem(itemID, wantSig)
  if bag == nil or bs == nil then return false, nil, false end
  if isBagSlotLocked(bag, bs) then return false, nil, false end
  local newSig = linkSig(bagLink(bag, bs)) or (tostring(itemID) .. ":0")
  local pickupBag = (type(C_Container) == "table" and C_Container.PickupContainerItem) or PickupContainerItem
  if type(pickupBag) == "function" then
    try(ClearCursor)
    try(pickupBag, bag, bs)
    if type(EquipCursorItem) == "function" then
      try(EquipCursorItem, slot)
    elseif type(PickupInventoryItem) == "function" then
      try(PickupInventoryItem, slot)
    end
    try(ClearCursor)
    return true, newSig, true
  end
  if type(EquipItemByName) == "function" then
    try(EquipItemByName, itemID, slot)
    return true, newSig, true
  end
  return false, nil, false
end

local function unequipSlot(slot)
  if wornItem(slot) == 0 then return true, false end
  if isInvSlotLocked(slot) then return false, false end
  if type(C.takeOff) == "function" then
    pcall(C.takeOff, { data = { slot = slot, item = true } })
    return true, true
  end
  return wornItem(slot) == 0, false
end

local function isCombatEquipmentSet(set)
  if type(set) ~= "table" or set.id == nil then return false end
  if type(C.isMountedSet) == "function" and C.isMountedSet(set.id) then return false end
  if type(C.setProfession) == "function" and C.setProfession(set.id) ~= nil then return false end
  if ns.fishingMode and type(ns.fishingMode.isFishingSet) == "function" then
    local ok, isFish = pcall(ns.fishingMode.isFishingSet, set)
    if ok and isFish then return false end
  end
  return true
end

local function combatSetSlotItem(slot, activeSet)
  if type(C_EquipmentSet) ~= "table" or type(C_EquipmentSet.GetItemIDs) ~= "function" then return nil end
  local seen, cands = {}, {}
  local function addCand(s)
    if type(s) == "table" and s.id ~= nil and not seen[s.id] and isCombatEquipmentSet(s) then
      seen[s.id] = true
      cands[#cands + 1] = s
    end
  end
  addCand(activeSet)
  if type(C.chosenSet) == "function" then addCand(C.chosenSet()) end
  local allSets = type(C.equipmentSets) == "function" and C.equipmentSets() or {}
  if C.lastSet ~= nil then
    for _, s in ipairs(allSets) do
      if type(s) == "table" and s.id == C.lastSet then addCand(s) break end
    end
  end
  -- Fallback when a Region Gear override makes Blizzard's isEquipped=false and no set was clicked yet:
  -- pick the best-matching combat set (most currently worn pieces, at least half its slots worn).
  local group = type(C.activeTalents) == "function" and C.activeTalents() or nil
  local best, bestScore = nil, -1
  for _, s in ipairs(allSets) do
    if type(s) == "table" and s.id ~= nil and not seen[s.id] and isCombatEquipmentSet(s) then
      local items, on = tonumber(s.items) or 0, tonumber(s.on) or 0
      if items > 0 and on > 0 and (on * 2 >= items) then
        local tie = type(C.setTalents) == "function" and C.setTalents(s.id) or nil
        if not tie or not group or tie.group == group then
          local score = on * 100 - (items - on)
          if score > bestScore then best, bestScore = s, score end
        end
      end
    end
  end
  if best then addCand(best) end
  for _, s in ipairs(cands) do
    local ok, ids = pcall(C_EquipmentSet.GetItemIDs, s.id)
    if ok and type(ids) == "table" and not isSec(ids) then
      local id = tonumber(ids[slot])
      if id and id > 0 and not isSec(id) then
        local r = RG.ruleForItem(id)
        if not (r and r.enabled ~= false) then
          return id
        end
      end
    end
  end
  return nil
end

-- Never record or restore another enabled Region Gear rule item (e.g. Rune of the Dawn) as base gear
-- when the player's combat Equipment Set defines a real non-region base item (e.g. Jewel of the Guard).
local function resolveBaseItem(slot, curId, curSig, curName, activeSet)
  local r = curId and curId > 0 and RG.ruleForItem(curId) or nil
  if not (r and r.enabled ~= false) then
    return curId, curSig, curName
  end
  local baseId = combatSetSlotItem(slot, activeSet)
  if baseId and baseId ~= curId then
    local b, bs = findBagItem(baseId)
    local isWorn = wornItem(slot) == baseId
    if isWorn or (b ~= nil and bs ~= nil) then
      local sig = isWorn and wornSig(slot) or linkSig(bagLink(b, bs)) or (tostring(baseId) .. ":0")
      local m = itemMeta(baseId, (b ~= nil and bs ~= nil) and bagLink(b, bs) or nil)
      return baseId, sig, (m and m.name) or ("Item " .. tostring(baseId))
    end
  end
  return curId, curSig, curName
end

local function inNonCombatMode()
  if inFlightNow() then return "flight" end
  if type(C.mountSwapped) == "function" and C.mountSwapped() then return "mounted" end
  if ns.fishingMode and type(ns.fishingMode.isActive) == "function" and ns.fishingMode.isActive() then return "fishing" end
  local active = type(C.activeSet) == "function" and C.activeSet() or nil
  if active and not isCombatEquipmentSet(active) then return "prof-set" end
  return nil
end

local function ruleMatchesLocation(rule, loc)
  if rule.water and loc.water then return true, "Water", "water" end
  if type(rule.zones) == "table" then
    if loc.zoneKey ~= "" and rule.zones[loc.zoneKey] then
      return true, tostring(rule.zones[loc.zoneKey]), "zone"
    end
    if loc.subZoneKey ~= "" and rule.zones[loc.subZoneKey] then
      return true, tostring(rule.zones[loc.subZoneKey]), "zone"
    end
  end
  if type(rule.creatures) == "table" and type(loc.creatures) == "table" then
    for _, c in ipairs(RG.CREATURES) do
      if rule.creatures[c.key] and loc.creatures[c.key] then
        return true, c.short, c.key
      end
    end
  end
  if type(rule.contexts) == "table" and type(loc.contexts) == "table" then
    for _, ctx in ipairs(RG.CONTEXTS) do
      if rule.contexts[ctx.key] and loc.contexts[ctx.key] then
        return true, ctx.short, ctx.key
      end
    end
  end
  if type(rule.biomes) == "table" then
    for _, b in ipairs(RG.BIOMES) do
      if rule.biomes[b.key] and loc.biomes[b.key] then
        return true, b.short, b.key
      end
    end
  end
  return false, nil, nil
end

local function ruleMatchesSet(rule, activeSet)
  if mapEmpty(rule.sets) then return true end
  if not activeSet or activeSet.id == nil then return false end
  if rule.sets[activeSet.id] then return true end
  if activeSet.name then
    local low = activeSet.name:lower()
    for _, nm in pairs(rule.sets) do
      if tostring(nm):lower() == low then return true end
    end
  end
  return false
end

local function slotsForRule(rule)
  local fits = rule.equipLoc and C.FITS and C.FITS[rule.equipLoc] or nil
  if not fits or #fits == 0 then
    local meta = itemMeta(rule.itemID)
    fits = meta and meta.slots or {}
  end
  -- Prefer Trinket 2 (14) before Trinket 1 (13) and Ring 2 (12) before Ring 1 (11) for "auto"
  if rule.slotMode == "auto" or rule.slotMode == nil then
    if #fits == 2 and ((fits[1] == 13 and fits[2] == 14) or (fits[1] == 11 and fits[2] == 12)) then
      return { fits[2], fits[1] }
    end
    return fits
  end
  local want = tonumber(rule.slotMode)
  if want then return { want } end
  return fits
end

local SWAP_INFLIGHT_GRACE = 1.5

local function stillPut(slot, sw)
  if type(sw) ~= "table" then return false end
  local curId = wornItem(slot)
  if curId == sw.putId then
    local curSig = wornSig(slot)
    if sw.putSig and curSig and curSig ~= sw.putSig then return false end
    return true
  end
  if sw.at and curId == sw.prevId and (nowTime() - sw.at) < SWAP_INFLIGHT_GRACE then
    return true
  end
  return false
end

-- Returns currently verified active swaps ({ [slot] = swapRec }).
function RG.activeSwaps()
  local d = RG.db()
  local out = {}
  for slot, sw in pairs(d.swap) do
    local s = tonumber(slot)
    if s and stillPut(s, sw) then
      out[s] = sw
    end
  end
  return out
end

function RG.activeCount()
  local n = 0
  for _ in pairs(RG.activeSwaps()) do n = n + 1 end
  return n
end

-- ------------------------------------------------------- layered override engine --
local function syncUI()
  if C.paintRegionBadges then pcall(C.paintRegionBadges) end
  if C.syncRegionButton then pcall(C.syncRegionButton) end
  if C.drawRegionDrawer then pcall(C.drawRegionDrawer) end
  if RG.refreshBagIcons then pcall(RG.refreshBagIcons) end
end

local function checkDiscoveryToast(loc)
  local d = RG.db()
  if not d.toastEnabled then return end
  if type(C.swapBlock) == "function" and C.swapBlock() ~= nil then return end
  if inNonCombatMode() ~= nil then return end
  local inv = RG.scanInventory(false)
  for _, item in ipairs(inv.detected) do
    if not RG.ruleForItem(item.itemID) and not d.ignored[item.itemID] and not RG._toastDismissed[item.itemID] then
      local ok, matchedLabel, matchedKey = ruleMatchesLocation(item, loc)
      if ok and item.bag ~= nil then
        RG.showToast(item, matchedLabel, matchedKey)
        return
      end
    end
  end
end

function RG.evaluate(reason)
  if RG._swapping then return end
  local d = RG.db()
  local loc = RG.currentLocation()

  -- Yield cleanly during Flight/Taxi, Mounted, Fishing Mode, or non-combat Profession sets
  local pausedBy = inNonCombatMode()
  if pausedBy then
    if pausedBy == "mounted" or pausedBy == "flight" then RG._targetCreature, RG._targetZone = nil, nil end
    RG.pending = true
    RG.hideToast()
    syncUI()
    return
  end

  -- Yield cleanly during combat, death, or casting (ff.swapWaits re-runs us automatically!)
  if type(C.swapBlock) == "function" and C.swapBlock() ~= nil then
    RG.pending = true
    RG.hideToast()
    syncUI()
    return
  end

  RG.pending = false
  local activeSet = type(C.activeSet) == "function" and C.activeSet() or nil

  -- Clean up any stale swap records where the player manually replaced the slot's item
  for slot, sw in pairs(d.swap) do
    local s = tonumber(slot)
    if not s or not stillPut(s, sw) then
      d.swap[slot] = nil
    end
  end

  -- Plan desired overrides: slot -> { rule, regionLabel, regionKey, order }
  local want = {}
  local usedItem = {}
  if d.enabled then
    -- Pass 1: explicit slot rules first, then "auto" rules, each in priority order
    local ordered = {}
    for _, r in ipairs(d.rules) do
      if r.enabled and r.slotMode ~= "auto" and r.slotMode ~= nil then ordered[#ordered + 1] = r end
    end
    for _, r in ipairs(d.rules) do
      if r.enabled and (r.slotMode == "auto" or r.slotMode == nil) then ordered[#ordered + 1] = r end
    end
    for idx, r in ipairs(ordered) do
      if not usedItem[r.itemID] and ruleMatchesSet(r, activeSet) then
        local okLoc, matchedLabel, matchedKey = ruleMatchesLocation(r, loc)
        if okLoc then
          local cands = slotsForRule(r)
          local allFits = (r.equipLoc and C.FITS and C.FITS[r.equipLoc]) or cands
          -- Check if item is already worn in ANY compatible slot (non-override base vs active swap)
          local baseWornSlot, swapWornSlot = nil, nil
          for _, s in ipairs(allFits) do
            if wornItem(s) == r.itemID then
              if d.swap[s] and d.swap[s].putId == r.itemID then swapWornSlot = s else baseWornSlot = s end
            end
          end
          local bag = findBagItem(r.itemID)
          if baseWornSlot then
            -- Already worn as base gear in a compatible slot: reserve that slot so no lower rule overwrites it!
            want[baseWornSlot] = { rule = r, regionLabel = matchedLabel, regionKey = matchedKey, order = idx, alreadyBase = true }
            usedItem[r.itemID] = true
          elseif bag ~= nil or swapWornSlot ~= nil then
            -- Pick first compatible slot not already claimed by a higher-priority rule
            local picked
            for _, s in ipairs(cands) do
              if not want[s] then picked = s break end
            end
            if picked then
              want[picked] = { rule = r, regionLabel = matchedLabel, regionKey = matchedKey, order = idx }
              usedItem[r.itemID] = true
            end
          end
        end
      end
    end
  end

  RG._swapping = true
  local equipped, reverted = {}, {}
  local function revertSlot(slot, recordRevert)
    local sw = d.swap[slot]
    if not sw then return end
    if stillPut(slot, sw) then
      if sw.hadId and sw.hadId > 0 then
        local restoreId, restoreSig, restoreName = resolveBaseItem(slot, sw.hadId, sw.hadSig, sw.hadName, activeSet)
        if equipToSlot(slot, restoreId, restoreSig) and recordRevert then
          local m = itemMeta(restoreId)
          reverted[#reverted + 1] = {
            slot = slot,
            itemID = restoreId,
            name = (m and m.name) or restoreName or ("Item " .. tostring(restoreId)),
            quality = (m and m.quality) or 1,
            icon = (m and m.icon) or x.QUESTION_ICON,
          }
        end
      elseif sw.hadId == 0 then
        if unequipSlot(slot) and recordRevert then
          reverted[#reverted + 1] = {
            slot = slot,
            itemID = 0,
            name = (SLOT_FULL[slot] or ("Slot " .. tostring(slot))) .. " cleared",
            quality = 1,
            icon = nil,
          }
        end
      end
    end
    d.swap[slot] = nil
  end

  -- Step 1: Revert active swap slots that are no longer wanted, OR hold an item that needs to move to a different slot
  local wantByItem = {}
  for s, w in pairs(want) do
    if not w.alreadyBase then wantByItem[w.rule.itemID] = s end
  end
  local swapSlots = {}
  for slot in pairs(d.swap) do
    local s = tonumber(slot)
    if s then swapSlots[#swapSlots + 1] = s end
  end
  sort(swapSlots)
  for _, s in ipairs(swapSlots) do
    local sw = d.swap[s]
    if sw then
      local w = want[s]
      local needsRevert = (not w) or w.alreadyBase
        or (sw.putId ~= w.rule.itemID and wantByItem[sw.putId] ~= nil and wantByItem[sw.putId] ~= s)
      if needsRevert then
        revertSlot(s, (not w) or w.alreadyBase)
      end
    end
  end

  -- Step 2: Apply desired overrides in deterministic priority order (preserving original base item across chains!)
  local wantSlots = {}
  for slot in pairs(want) do wantSlots[#wantSlots + 1] = slot end
  sort(wantSlots, function(a, b)
    local oa, ob = want[a].order or 999, want[b].order or 999
    if oa ~= ob then return oa < ob end
    return a < b
  end)
  for _, slot in ipairs(wantSlots) do
    local w = want[slot]
    if not w.alreadyBase then
      local r = w.rule
      local prev = d.swap[slot]
      if prev and prev.putId == r.itemID and stillPut(slot, prev) then
        prev.ruleId = r.id
        prev.regionLabel = w.regionLabel
        prev.regionKey = w.regionKey
      else
        -- If r.itemID is currently in another active-swap slot, revert that slot first so item returns to bags
        for otherSlot, osw in pairs(copyMap(d.swap)) do
          local os = tonumber(otherSlot)
          if os and os ~= slot and osw.putId == r.itemID then
            revertSlot(os, false)
          end
        end
        local hadId, hadSig, hadName
        if prev and stillPut(slot, prev) then
          -- Chaining directly Region A -> Region B in the same slot: preserve the original base item!
          hadId, hadSig, hadName = resolveBaseItem(slot, prev.hadId, prev.hadSig, prev.hadName, activeSet)
        else
          hadId = wornItem(slot) or 0
          hadSig = hadId > 0 and wornSig(slot) or nil
          if hadId > 0 then
            local m = itemMeta(hadId, type(GetInventoryItemLink) == "function" and try(GetInventoryItemLink, "player", slot) or nil)
            hadName = m and m.name or ("Item " .. tostring(hadId))
            hadId, hadSig, hadName = resolveBaseItem(slot, hadId, hadSig, hadName, activeSet)
          else
            hadName = "Empty slot"
          end
        end
        local prevWorn = wornItem(slot) or 0
        local okEq, newSig = equipToSlot(slot, r.itemID)
        if okEq then
          local settled = wornItem(slot) == r.itemID
          local m = itemMeta(r.itemID)
          d.swap[slot] = {
            putId = r.itemID,
            putSig = (settled and wornSig(slot)) or newSig or (tostring(r.itemID) .. ":0"),
            putName = r.name,
            hadId = hadId,
            hadSig = hadSig,
            hadName = hadName,
            prevId = prevWorn,
            ruleId = r.id,
            regionLabel = w.regionLabel,
            regionKey = w.regionKey,
            at = (not settled) and nowTime() or nil,
          }
          equipped[#equipped + 1] = {
            slot = slot,
            itemID = r.itemID,
            name = (m and m.name) or r.name or ("Item " .. tostring(r.itemID)),
            quality = (m and m.quality) or r.quality or 1,
            icon = (m and m.icon) or r.icon or x.QUESTION_ICON,
            regionLabel = w.regionLabel,
            regionKey = w.regionKey,
          }
        end
      end
    end
  end

  RG._swapping = false
  RG._bagRev = RG._bagRev + 1
  if C.frame and C.frame:IsVisible() and C.refreshSoon then pcall(C.refreshSoon) end
  syncUI()
  if #equipped > 0 then
    RG._lastSwap = { reason = tostring(reason or "?"), kind = "equip", name = equipped[1].name, at = nowTime() }
    local pending = RG._pendingSetBanner
    RG._pendingSetBanner = nil
    local bInfo = { kind = "equip", items = equipped }
    if pending and pending.name and pending.name ~= "" then
      bInfo.setName = pending.name
      bInfo.setColor = pending.accentCol
      local t = nowTime()
      RG._lastSetBannerKey = pending.dedupeKey
      RG._lastSetBannerAt = t
    end
    RG.showBanner(bInfo)
  elseif #reverted > 0 then
    RG._lastSwap = { reason = tostring(reason or "?"), kind = "revert", name = reverted[1].name, at = nowTime() }
    RG.showBanner({ kind = "revert", items = reverted })
  end
  checkDiscoveryToast(loc)
end

function RG.onContextChanged(reason)
  RG.evaluate(reason or "context")
end

function RG.onSetChanged(setId)
  if RG._swapping then return end
  if type(C.isMountSwap) == "function" and setId ~= nil and C.isMountSwap(setId) then return end
  if inNonCombatMode() ~= nil then
    RG.pending = true
    return
  end
  -- Any slot whose override item was replaced by the newly equipped set drops cleanly before re-evaluating
  local d = RG.db()
  for slot, sw in pairs(copyMap(d.swap)) do
    local s = tonumber(slot)
    if s and not stillPut(s, sw) then
      d.swap[slot] = nil
    end
  end
  RG.evaluate("set-change")
end

-- Register deferred combat/dead/cast retry with CharSheet's shared ff.swapWaits
ff.swapWaits = type(ff.swapWaits) == "table" and ff.swapWaits or {}
table.insert(ff.swapWaits, {
  waiting = function() return RG.pending and inNonCombatMode() == nil end,
  go = function() RG.evaluate("deferred") end,
})

-- ------------------------------------------------------- mini-chip & UI helpers --
local function makeChip(parent, w, h, label, onClick)
  local b = x.newFrame("Button", nil, parent)
  b:SetSize(w, h)
  b.bg = C.tex(b, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
  b.bg:SetAllPoints(b)
  b.edges = {}
  for idx, pts in ipairs({
    { "TOPLEFT", "TOPRIGHT", nil, 1 },
    { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
    { "TOPLEFT", "BOTTOMLEFT", 1, nil },
    { "TOPRIGHT", "BOTTOMRIGHT", 1, nil },
  }) do
    local e = C.tex(b, "BORDER", 0, "Interface\\Buttons\\WHITE8X8")
    e:SetPoint(pts[1], b, pts[1], 0, 0)
    e:SetPoint(pts[2], b, pts[2], 0, 0)
    if pts[3] then e:SetWidth(pts[3]) end
    if pts[4] then e:SetHeight(pts[4]) end
    b.edges[idx] = e
  end
  local hl = C.tex(b, "HIGHLIGHT", 0, "Interface\\Buttons\\WHITE8X8")
  hl:SetAllPoints(b)
  hl:SetVertexColor(1, 0.92, 0.72, 0.12)
  b.text = C.text(b, "body", 10, C.INK.text)
  b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.text:SetWidth(max(12, w - 6))
  b.text:SetJustifyH("CENTER")
  try(b.text.SetWordWrap, b.text, false)
  b.text:SetText(label or "")
  if onClick then b:SetScript("OnClick", onClick) end
  return b
end

local function paintChip(b, fill, edge, textColor)
  b.bg:SetVertexColor(fill[1], fill[2], fill[3], fill[4] or 0.94)
  for _, e in ipairs(b.edges) do e:SetVertexColor(edge[1], edge[2], edge[3], edge[4] or 0.9) end
  b.text:SetTextColor(textColor[1], textColor[2], textColor[3])
end

-- ------------------------------------------------------- zone-style messages & deep-link --
local BANNER_BG = { 0.03, 0.04, 0.06 }
local BANNER_CONTRAST_BG = { 0.10, 0.11, 0.14 }
local LINK_MUTED = { 0.58, 0.62, 0.70 }
local LINK_HOVER = { 0.98, 0.86, 0.52 }
local LINK_EQUIP = { 0.36, 0.92, 0.66 }
local LINK_EQUIP_HOVER = { 0.64, 1.00, 0.82 }
local LINK_SEP = { 0.55, 0.58, 0.65 }

function RG.openSettings()
  RG.hideBanner()
  RG.hideToast()
  if type(C.open) == "function" then pcall(C.open) end
  if type(C.setColumn) == "function" then pcall(C.setColumn, "sets") end
  if type(C.openRegionDrawer) == "function" then pcall(C.openRegionDrawer) end
end

function RG.openSets()
  RG.hideBanner()
  RG.hideToast()
  if type(C.open) == "function" then pcall(C.open) end
  if type(C.setColumn) == "function" then pcall(C.setColumn, "sets") end
  if type(C.closeRegionDrawer) == "function" then pcall(C.closeRegionDrawer) end
end

local function setBannerFade(t, c, a, way)
  local solid = CreateColor and CreateColor(c[1], c[2], c[3], a)
  local clear = CreateColor and CreateColor(c[1], c[2], c[3], 0)
  local ok = solid and clear and t.SetGradient and pcall(
    t.SetGradient, t, "HORIZONTAL",
    way == "right" and solid or clear,
    way == "right" and clear or solid
  )
  if not ok then t:SetColorTexture(c[1], c[2], c[3], a * 0.5) end
end

local function makeTaperStrip(parent, layer, sub, h, insetX, wingW, ptA, ptB)
  local l = C.tex(parent, layer, sub, "Interface\\Buttons\\WHITE8X8")
  local c = C.tex(parent, layer, sub, "Interface\\Buttons\\WHITE8X8")
  local r = C.tex(parent, layer, sub, "Interface\\Buttons\\WHITE8X8")
  if h then
    l:SetPoint(ptA, parent, ptA, insetX, 0)
    l:SetSize(wingW, h)
    c:SetPoint(ptA, parent, ptA, insetX + wingW, 0)
    c:SetPoint(ptB, parent, ptB, -(insetX + wingW), 0)
    c:SetHeight(h)
    r:SetPoint(ptB, parent, ptB, -insetX, 0)
    r:SetSize(wingW, h)
  else
    l:SetPoint("TOPLEFT", parent, "TOPLEFT", insetX, 0)
    l:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", insetX, 0)
    l:SetWidth(wingW)
    c:SetPoint("TOPLEFT", parent, "TOPLEFT", insetX + wingW, 0)
    c:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -(insetX + wingW), 0)
    r:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -insetX, 0)
    r:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -insetX, 0)
    r:SetWidth(wingW)
  end
  return { l = l, c = c, r = r }
end

local function paintTaperStrip(s, col, alpha)
  setBannerFade(s.l, col, alpha, "left")
  s.c:SetVertexColor(col[1], col[2], col[3], alpha)
  setBannerFade(s.r, col, alpha, "right")
end

local function makeInlineLink(parent, label, baseCol, hoverCol, tipText, onClick)
  local b = x.newFrame("Button", nil, parent)
  b:SetHeight(16)
  try(b.EnableMouse, b, true)
  b.text = C.text(b, "body", 10.5, baseCol)
  b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
  try(b.text.SetWordWrap, b.text, false)
  try(b.text.SetShadowOffset, b.text, 1, -1)
  try(b.text.SetShadowColor, b.text, 0, 0, 0, 0.95)
  b.text:SetText(label)
  local tw = num(try(b.text.GetStringWidth, b.text), 0)
  if tw <= 0 then tw = #label * 5.8 end
  b:SetWidth(max(24, floor(tw + 6)))

  b.line = C.tex(b, "OVERLAY", 0, "Interface\\Buttons\\WHITE8X8")
  b.line:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 2, 1)
  b.line:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 1)
  b.line:SetHeight(1)
  b.line:SetVertexColor(hoverCol[1], hoverCol[2], hoverCol[3], 0.78)
  b.line:Hide()

  b:SetScript("OnEnter", function(self)
    self.text:SetTextColor(hoverCol[1], hoverCol[2], hoverCol[3])
    self.line:Show()
    if tipText and GameTooltip and GameTooltip.SetOwner then
      GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
      GameTooltip:SetText(tipText, 0.95, 0.92, 0.85, 1, true)
      GameTooltip:Show()
    end
  end)
  b:SetScript("OnLeave", function(self)
    self.text:SetTextColor(baseCol[1], baseCol[2], baseCol[3])
    self.line:Hide()
    if GameTooltip and GameTooltip.Hide then pcall(GameTooltip.Hide, GameTooltip) end
  end)
  if onClick then b:SetScript("OnClick", onClick) end
  return b
end

local function makeDotSep(parent)
  local fs = C.text(parent, "body", 10.5, LINK_SEP)
  try(fs.SetWordWrap, fs, false)
  try(fs.SetShadowOffset, fs, 1, -1)
  try(fs.SetShadowColor, fs, 0, 0, 0, 0.95)
  fs:SetText("\194\183")
  return fs
end

local BANNER_TOP_Y = -132
local TOAST_STACK_Y = -64

local function makeZonePlate(name, headSize)
  local f = x.newFrame("Frame", name, UIParent)
  if not f then return nil end
  f:SetSize(440, 60)
  f:SetPoint("TOP", UIParent, "TOP", 0, BANNER_TOP_Y)
  try(f.SetFrameStrata, f, "LOW")
  try(f.SetClampedToScreen, f, true)
  try(f.EnableMouse, f, false)

  f.bgStrip = makeTaperStrip(f, "BACKGROUND", 0, nil, 0, 118)
  paintTaperStrip(f.bgStrip, BANNER_BG, 0.72)

  f.glowStrip = makeTaperStrip(f, "BACKGROUND", 1, nil, 0, 118)
  f.topRule = makeTaperStrip(f, "BORDER", 0, 1, 20, 120, "TOPLEFT", "TOPRIGHT")
  f.botRule = makeTaperStrip(f, "BORDER", 0, 1, 48, 106, "BOTTOMLEFT", "BOTTOMRIGHT")

  f.headline = C.text(f, "heading", headSize or 16, C.INK.text)
  f.headline:SetPoint("TOP", f, "TOP", 0, -9)
  f.headline:SetJustifyH("CENTER")
  try(f.headline.SetWordWrap, f.headline, false)
  try(f.headline.SetShadowOffset, f.headline, 1, -1)
  try(f.headline.SetShadowColor, f.headline, 0, 0, 0, 0.95)

  local row = x.newFrame("Frame", nil, f)
  row:SetHeight(18)
  row:SetWidth(240)
  row:SetPoint("BOTTOM", f, "BOTTOM", 0, 10)
  try(row.EnableMouse, row, false)
  f.detailRow = row

  f.icon = C.tex(row, "ARTWORK", 0)
  f.icon:SetSize(16, 16)
  f.icon:SetPoint("LEFT", row, "LEFT", 0, 0)
  try(f.icon.SetTexCoord, f.icon, 0.08, 0.92, 0.08, 0.92)

  f.iconEdge = C.tex(row, "ARTWORK", 1, "Interface\\Common\\WhiteIconFrame")
  f.iconEdge:SetSize(18, 18)
  f.iconEdge:SetPoint("CENTER", f.icon, "CENTER", 0, 0)
  return f
end

-- ------------------------------------------------------- bag discovery zone message --
function RG.ensureToast()
  if RG.toast then return RG.toast end
  local f = makeZonePlate("FantasyForceRegionToast", 15)
  if not f then return nil end
  local row = f.detailRow

  f.name = C.text(row, "body", 11.5, C.INK.text)
  f.name:SetPoint("LEFT", f.icon, "RIGHT", 6, 0)
  try(f.name.SetWordWrap, f.name, false)
  try(f.name.SetShadowOffset, f.name, 1, -1)
  try(f.name.SetShadowColor, f.name, 0, 0, 0, 0.95)

  f.sep1 = makeDotSep(row)
  f.enableBtn = makeInlineLink(row, "Equip", LINK_EQUIP, LINK_EQUIP_HOVER,
    "Enable automatic swapping for this item in its matching region and equip it now.",
    function()
      local it = f.item
      RG.hideToast()
      if not it then return end
      RG.addRule({
        itemID = it.itemID,
        name = it.name,
        icon = it.icon,
        quality = it.quality,
        equipLoc = it.equipLoc,
        slotMode = "auto",
        biomes = it.biomes,
        zones = it.zones,
        creatures = it.creatures,
        contexts = it.contexts,
        water = it.water,
        autoDetected = true,
        bonusText = it.bonusText,
      })
    end)

  f.sep2 = makeDotSep(row)
  f.settingsBtn = makeInlineLink(row, "Settings", LINK_MUTED, LINK_HOVER,
    "Open Region Gear settings.",
    function() RG.openSettings() end)

  f.sep3 = makeDotSep(row)
  f.ignoreBtn = makeInlineLink(row, "Ignore", LINK_MUTED, LINK_HOVER,
    "Never prompt for this item again.",
    function()
      local it = f.item
      if it then RG.ignoreItem(it.itemID) else RG.hideToast() end
    end)

  f.sep1:SetPoint("LEFT", f.name, "RIGHT", 7, 0)
  f.enableBtn:SetPoint("LEFT", f.sep1, "RIGHT", 4, 0)
  f.sep2:SetPoint("LEFT", f.enableBtn, "RIGHT", 3, 0)
  f.settingsBtn:SetPoint("LEFT", f.sep2, "RIGHT", 3, 0)
  f.sep3:SetPoint("LEFT", f.settingsBtn, "RIGHT", 3, 0)
  f.ignoreBtn:SetPoint("LEFT", f.sep3, "RIGHT", 3, 0)

  local ag = try(f.CreateAnimationGroup, f)
  if ag then
    local aIn = try(ag.CreateAnimation, ag, "Alpha")
    if aIn then
      try(aIn.SetOrder, aIn, 1)
      try(aIn.SetFromAlpha, aIn, 0)
      try(aIn.SetToAlpha, aIn, 1)
      try(aIn.SetDuration, aIn, 0.25)
      try(aIn.SetSmoothing, aIn, "OUT")
    end
    f.anim = ag
  end

  f:Hide()
  RG.toast = f
  return f
end

function RG.showToast(item, matchedLabel, matchedKey)
  if not item then return end
  local f = RG.ensureToast()
  if not f then return end
  f.item = item

  local label = tostring(matchedLabel or RG.regionLabel(item))
  local rcol = RG.regionColor(matchedKey or label)
  paintTaperStrip(f.glowStrip, rcol, 0.09)
  paintTaperStrip(f.topRule, rcol, 0.80)
  paintTaperStrip(f.botRule, rcol, 0.42)
  f.headline:SetText("|cff" .. rcol.hex .. label .. "|r |cfff2e8d5Gear in Bags|r")

  local r, g, b = qualColor(item.quality, BANNER_CONTRAST_BG)
  local itemName = tostring(item.name or "Region Item")
  f.icon:SetTexture(item.icon or x.QUESTION_ICON)
  f.iconEdge:SetVertexColor(r, g, b, 0.92)
  f.name:SetWidth(0)
  f.name:SetText(itemName)
  f.name:SetTextColor(r, g, b)

  local nw = num(try(f.name.GetStringWidth, f.name), 0)
  if nw <= 0 then nw = #itemName * 6.2 end
  nw = min(210, max(24, floor(nw + 2)))
  if nw >= 210 then f.name:SetWidth(210) end

  local totalW = 16 + 6 + nw + 7 + 5 + 4
    + f.enableBtn:GetWidth() + 3 + 5 + 3
    + f.settingsBtn:GetWidth() + 3 + 5 + 3
    + f.ignoreBtn:GetWidth()
  f.detailRow:SetWidth(totalW)

  -- Stack cleanly above active swap banner if both appear on the same zone transition
  local yOff = (RG.banner and RG.banner:IsShown()) and TOAST_STACK_Y or BANNER_TOP_Y
  f:ClearAllPoints()
  f:SetPoint("TOP", UIParent, "TOP", 0, yOff)

  if f.anim then try(f.anim.Stop, f.anim) end
  try(f.SetAlpha, f, 1)
  f:Show()
  if f.anim then try(f.anim.Play, f.anim) end

  RG._toastGen = RG._toastGen + 1
  local gen = RG._toastGen
  if ns.after then
    ns.after(10, function()
      if RG._toastGen == gen and RG.toast and RG.toast:IsShown() then
        RG.hideToast()
      end
    end)
  end
end

function RG.hideToast()
  local f = RG.toast
  if not f then return end
  if f.anim then try(f.anim.Stop, f.anim) end
  try(f.SetAlpha, f, 1)
  if f:IsShown() then f:Hide() end
end

-- ------------------------------------------------------- zone-style swap banner --
local SET_BANNER_COLORS = {
  combat   = { 0.96, 0.78, 0.34, hex = "f5c754" },
  mount    = { 0.94, 0.72, 0.34, hex = "f0b857" },
  fishing  = RG.REGION_COLORS.water,
  prof     = { 0.92, 0.64, 0.34, hex = "eba357" },
  dismount = RG.REGION_COLORS.revert,
}

local PROF_DISPLAY = {
  fishing        = "Fishing",
  cooking        = "Cooking",
  firstaid       = "First Aid",
  alchemy        = "Alchemy",
  enchanting     = "Enchanting",
  engineering    = "Engineering",
  blacksmithing  = "Blacksmithing",
  tailoring      = "Tailoring",
  leatherworking = "Leatherworking",
  smelting       = "Smelting",
}

local function formatSetHeadline(name, hex)
  local clean = trim(name)
  if clean == "" then return "|cff" .. hex .. "Gear Set|r" end
  local low = clean:lower()
  if low:match("%f[%a]gear$") or low:match("%f[%a]set$") then
    return "|cff" .. hex .. clean .. "|r"
  end
  return "|cff" .. hex .. clean .. "|r |cfff2e8d5Gear|r"
end

local function setBannerLink(f, label, tip, action)
  local b = f and f.settingsBtn
  if not b then return end
  b.text:SetText(label)
  local tw = num(try(b.text.GetStringWidth, b.text), 0)
  if tw <= 0 then tw = #label * 5.8 end
  b:SetWidth(max(24, floor(tw + 6)))
  f._bannerTip = tip
  f._bannerAction = action
end

function RG.ensureBanner()
  if RG.banner then return RG.banner end
  local f = makeZonePlate("FantasyForceRegionBanner", 16)
  if not f then return nil end
  local row = f.detailRow

  f.detail = C.text(row, "body", 11.5, C.INK.text)
  f.detail:SetPoint("LEFT", f.icon, "RIGHT", 6, 0)
  try(f.detail.SetWordWrap, f.detail, false)
  try(f.detail.SetShadowOffset, f.detail, 1, -1)
  try(f.detail.SetShadowColor, f.detail, 0, 0, 0, 0.95)

  f.sep = makeDotSep(row)
  f._bannerTip = "Open Region Gear settings."
  f._bannerAction = RG.openSettings
  f.settingsBtn = makeInlineLink(row, "Settings", LINK_MUTED, LINK_HOVER, nil,
    function()
      if type(f._bannerAction) == "function" then f._bannerAction() end
    end)
  f.settingsBtn:SetScript("OnEnter", function(self)
    self.text:SetTextColor(LINK_HOVER[1], LINK_HOVER[2], LINK_HOVER[3])
    self.line:Show()
    if f._bannerTip and GameTooltip and GameTooltip.SetOwner then
      GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
      GameTooltip:SetText(f._bannerTip, 0.95, 0.92, 0.85, 1, true)
      GameTooltip:Show()
    end
  end)
  f.sep:SetPoint("LEFT", f.detail, "RIGHT", 7, 0)
  f.settingsBtn:SetPoint("LEFT", f.sep, "RIGHT", 4, 0)

  -- Smooth native WoW fade-in / hold / fade-out (zero OnUpdate scripts)
  local ag = try(f.CreateAnimationGroup, f)
  if ag then
    local aIn = try(ag.CreateAnimation, ag, "Alpha")
    if aIn then
      try(aIn.SetOrder, aIn, 1)
      try(aIn.SetFromAlpha, aIn, 0)
      try(aIn.SetToAlpha, aIn, 1)
      try(aIn.SetDuration, aIn, 0.25)
      try(aIn.SetSmoothing, aIn, "OUT")
    end
    local aOut = try(ag.CreateAnimation, ag, "Alpha")
    if aOut then
      try(aOut.SetOrder, aOut, 2)
      try(aOut.SetStartDelay, aOut, 2.8)
      try(aOut.SetFromAlpha, aOut, 1)
      try(aOut.SetToAlpha, aOut, 0)
      try(aOut.SetDuration, aOut, 0.65)
      try(aOut.SetSmoothing, aOut, "IN")
    end
    try(ag.SetScript, ag, "OnFinished", function()
      f:Hide()
      try(f.SetAlpha, f, 1)
    end)
    f.anim = ag
  end

  f:Hide()
  RG.banner = f
  return f
end

function RG.hideBanner()
  local f = RG.banner
  if not f then return end
  if f.anim then try(f.anim.Stop, f.anim) end
  try(f.SetAlpha, f, 1)
  if f:IsShown() then f:Hide() end
end

function RG.showBanner(info)
  if type(info) ~= "table" then return end
  local kind = info.kind or "equip"
  if kind ~= "set" and (type(info.items) ~= "table" or #info.items == 0) then return end
  local f = RG.ensureBanner()
  if not f then return end

  local accentCol, headText, detailText, plainLen
  local iconTex, edgeR, edgeG, edgeB
  local soft = false

  if kind == "set" then
    accentCol = info.accentCol or SET_BANNER_COLORS.combat
    soft = info.soft and true or false
    headText = info.headline or formatSetHeadline(info.name, accentCol.hex)
    local plain = tostring(info.detailPlain or "Equipped")
    detailText = info.detailText or ("|cffd8d2c6" .. plain .. "|r")
    plainLen = #plain
    iconTex = info.icon
    edgeR, edgeG, edgeB = accentCol[1], accentCol[2], accentCol[3]
    setBannerLink(f, "Sets", "Open Equipment Sets.", RG.openSets)
  else
    local items = info.items
    if kind == "revert" then
      accentCol = RG.REGION_COLORS.revert
      soft = true
      headText = "|cff" .. accentCol.hex .. "Base Gear Restored|r"
    else
      local regs, seen = {}, {}
      for _, it in ipairs(items) do
        local lbl = tostring(it.regionLabel or "Region")
        local key = it.regionKey or lbl
        local sig = lbl:lower()
        if not seen[sig] then
          seen[sig] = true
          regs[#regs + 1] = { label = lbl, col = RG.regionColor(key) }
        end
      end
      accentCol = (regs[1] and regs[1].col) or RG.REGION_COLORS.zone
      local parts = {}
      for _, reg in ipairs(regs) do
        parts[#parts + 1] = "|cff" .. reg.col.hex .. reg.label .. "|r"
      end
      local regHead = table.concat(parts, "|cffb8b0a0 & |r") .. " |cfff2e8d5Gear|r"
      if type(info.setName) == "string" and info.setName ~= "" then
        local sCol = info.setColor or SET_BANNER_COLORS.combat
        headText = "|cff" .. sCol.hex .. info.setName .. "|r |cffb8b0a0+|r " .. regHead
      else
        headText = regHead
      end
    end

    local first = items[1]
    local r1, g1, b1 = qualColor(first.quality, BANNER_CONTRAST_BG)
    local hex1 = rgbHex(r1, g1, b1)
    local n1 = tostring(first.name or "Item")
    if #items == 1 then
      detailText = "|cff" .. hex1 .. n1 .. "|r"
      plainLen = #n1
    elseif #items == 2 then
      local second = items[2]
      local n2 = tostring(second.name or "Item")
      if (#n1 + #n2) <= 36 then
        local r2, g2, b2 = qualColor(second.quality, BANNER_CONTRAST_BG)
        detailText = "|cff" .. hex1 .. n1 .. "|r|cff8e929c \194\183 |r|cff" .. rgbHex(r2, g2, b2) .. n2 .. "|r"
        plainLen = #n1 + #n2 + 3
      else
        detailText = "|cff" .. hex1 .. n1 .. "|r |cffb5bcc8(+1 more)|r"
        plainLen = #n1 + 10
      end
    else
      local extra = " (+" .. tostring(#items - 1) .. " more)"
      detailText = "|cff" .. hex1 .. n1 .. "|r|cffb5bcc8" .. extra .. "|r"
      plainLen = #n1 + #extra
    end
    iconTex = first.icon
    edgeR, edgeG, edgeB = r1, g1, b1
    setBannerLink(f, "Settings", "Open Region Gear settings.", RG.openSettings)
  end

  paintTaperStrip(f.glowStrip, accentCol, soft and 0.04 or 0.09)
  paintTaperStrip(f.topRule, accentCol, soft and 0.56 or 0.84)
  paintTaperStrip(f.botRule, accentCol, soft and 0.30 or 0.46)
  f.headline:SetText(headText)

  f.detail:SetWidth(0)
  f.detail:SetText(detailText)
  local tw = num(try(f.detail.GetStringWidth, f.detail), 0)
  if tw <= 0 then tw = plainLen * 6.4 end
  tw = min(296, max(16, floor(tw + 2)))
  if tw >= 296 then f.detail:SetWidth(296) end

  local setExtra = 7 + 5 + 4 + f.settingsBtn:GetWidth()
  if iconTex then
    f.icon:SetTexture(iconTex)
    f.icon:Show()
    f.iconEdge:SetVertexColor(edgeR, edgeG, edgeB, 0.92)
    f.iconEdge:Show()
    f.detail:ClearAllPoints()
    f.detail:SetPoint("LEFT", f.icon, "RIGHT", 6, 0)
    f.detailRow:SetWidth(16 + 6 + tw + setExtra)
  else
    f.icon:Hide()
    f.iconEdge:Hide()
    f.detail:ClearAllPoints()
    f.detail:SetPoint("LEFT", f.detailRow, "LEFT", 0, 0)
    f.detailRow:SetWidth(tw + setExtra)
  end

  if f.anim then try(f.anim.Stop, f.anim) end
  try(f.SetAlpha, f, 1)
  f:Show()
  if f.anim then try(f.anim.Play, f.anim) end

  -- If a discovery toast is already open at BANNER_TOP_Y, bump it above the banner cleanly
  if RG.toast and RG.toast:IsShown() then
    RG.toast:ClearAllPoints()
    RG.toast:SetPoint("TOP", UIParent, "TOP", 0, TOAST_STACK_Y)
  end

  RG._bannerGen = RG._bannerGen + 1
  local gen = RG._bannerGen
  if ns.after then
    ns.after(3.8, function()
      if RG._bannerGen == gen and RG.banner and RG.banner:IsShown() then
        RG.hideBanner()
      end
    end)
  end
end

function RG.resolveSetBanner(info)
  if type(info) ~= "table" then return nil end
  local reason = info.reason or "equip"
  local sid = (info.id ~= nil and not isSec(info.id)) and tonumber(info.id) or nil
  local name = (type(info.name) == "string" and not isSec(info.name) and trim(info.name) ~= "") and trim(info.name) or nil
  local icon = (not isSec(info.icon)) and info.icon or nil
  if sid ~= nil and (not name or not icon) then
    local E = C_EquipmentSet
    if type(E) == "table" and type(E.GetEquipmentSetInfo) == "function" then
      local sName, sIcon = try(E.GetEquipmentSetInfo, sid)
      if not name and type(sName) == "string" and not isSec(sName) and trim(sName) ~= "" then
        name = trim(sName)
      end
      if not icon and sIcon and not isSec(sIcon) then
        icon = sIcon
      end
    end
  end
  if sid == nil and not name and reason ~= "dismount" then return nil end

  local isMount = (reason == "mount") or (sid ~= nil and type(C.isMountedSet) == "function" and C.isMountedSet(sid))
  local prof = sid ~= nil and type(C.setProfession) == "function" and C.setProfession(sid) or nil
  local isFish = (prof == "fishing")
  if not isFish and sid ~= nil and ns.fishingMode and type(ns.fishingMode.isFishingSet) == "function" then
    local ok, f = pcall(ns.fishingMode.isFishingSet, { id = sid, name = name })
    if ok and f then isFish = true end
  end

  local accentCol, headline, detailPlain, soft
  if reason == "dismount" then
    if name then
      accentCol = isFish and SET_BANNER_COLORS.fishing or (prof and SET_BANNER_COLORS.prof or SET_BANNER_COLORS.combat)
      headline = formatSetHeadline(name, accentCol.hex)
      detailPlain = "Dismounted"
    else
      accentCol = SET_BANNER_COLORS.dismount
      headline = "|cff" .. accentCol.hex .. "Base Gear Restored|r"
      detailPlain = "Dismounted"
      soft = true
    end
  elseif isMount then
    accentCol = SET_BANNER_COLORS.mount
    headline = formatSetHeadline(name or "Riding", accentCol.hex)
    detailPlain = "Mounted"
  elseif isFish then
    accentCol = SET_BANNER_COLORS.fishing
    headline = formatSetHeadline(name or "Fishing", accentCol.hex)
    detailPlain = "Fishing Mode"
  elseif prof then
    accentCol = SET_BANNER_COLORS.prof
    headline = formatSetHeadline(name or (PROF_DISPLAY[prof] or prof), accentCol.hex)
    detailPlain = PROF_DISPLAY[prof] or prof
  else
    accentCol = SET_BANNER_COLORS.combat
    headline = formatSetHeadline(name, accentCol.hex)
    detailPlain = "Equipped"
  end

  return {
    kind = "set",
    id = sid,
    name = name,
    icon = icon,
    reason = reason,
    accentCol = accentCol,
    headline = headline,
    detailPlain = detailPlain,
    detailText = "|cffd8d2c6" .. detailPlain .. "|r",
    soft = soft,
    force = info.force and true or false,
    dedupeKey = reason .. ":" .. tostring(sid or name or "base"),
  }
end

function RG.showSetBanner(info)
  local spec = (type(info) == "table" and info.kind == "set" and info.dedupeKey) and info or RG.resolveSetBanner(info)
  if not spec then return false end
  local t = type(GetTime) == "function" and tonumber(try(GetTime)) or 0
  if not spec.force and RG._lastSetBannerKey == spec.dedupeKey
    and RG._lastSetBannerAt and (t - RG._lastSetBannerAt) < 1.5 then
    return false
  end
  RG._lastSetBannerKey = spec.dedupeKey
  RG._lastSetBannerAt = t
  RG.showBanner(spec)
  return true
end

function RG.queueSetBanner(info)
  RG._pendingSetBanner = RG.resolveSetBanner(info)
end

function RG.flushSetBanner()
  local pending = RG._pendingSetBanner
  RG._pendingSetBanner = nil
  if pending then
    RG.showSetBanner(pending)
  end
end

-- ------------------------------------------------------- paperdoll slot badges --
local function ensureSlotBadge(w)
  if w.regionBadge then return w.regionBadge end
  local b = x.newFrame("Frame", nil, w)
  local isList = w.slot ~= nil
  b:SetSize(isList and 16 or 22, isList and 11 or 13)
  b:SetPoint("BOTTOMRIGHT", w.icon, "BOTTOMRIGHT", 1, -1)
  try(b.SetFrameLevel, b, num(try(w.GetFrameLevel, w), 1) + 6)
  try(b.EnableMouse, b, false)
  b.bg = C.tex(b, "ARTWORK", 0, "Interface\\Buttons\\WHITE8X8")
  b.bg:SetAllPoints(b)
  b.bg:SetVertexColor(STYLE.emFill[1], STYLE.emFill[2], STYLE.emFill[3], 0.96)
  for _, pts in ipairs({
    { "TOPLEFT", "TOPRIGHT", nil, 1 },
    { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
    { "TOPLEFT", "BOTTOMLEFT", 1, nil },
    { "TOPRIGHT", "BOTTOMRIGHT", 1, nil },
  }) do
    local e = C.tex(b, "OVERLAY", 0, "Interface\\Buttons\\WHITE8X8")
    e:SetPoint(pts[1], b, pts[1], 0, 0)
    e:SetPoint(pts[2], b, pts[2], 0, 0)
    if pts[3] then e:SetWidth(pts[3]) end
    if pts[4] then e:SetHeight(pts[4]) end
    e:SetVertexColor(STYLE.emEdge[1], STYLE.emEdge[2], STYLE.emEdge[3], 0.96)
  end
  b.text = C.text(b, "body", isList and 8 or 9, STYLE.emText)
  b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.text:SetText("RG")
  b:Hide()
  w.regionBadge = b
  return b
end

function C.paintRegionBadges()
  local active = RG.activeSwaps()
  for _, w in ipairs(C.allSlots or {}) do
    local slot = w.data and w.data.slot
    local sw = slot and active[slot] or nil
    if sw then
      local b = ensureSlotBadge(w)
      b:Show()
    elseif w.regionBadge then
      w.regionBadge:Hide()
    end
  end
end

local function hasRegionTipLine(tt)
  if not tt then return false end
  if type(tt._lines) == "table" then
    local n = #tt._lines
    for i = max(1, n - 5), n do
      local s = tt._lines[i]
      if type(s) == "string" and s:find("Region Gear", 1, true) then return true end
    end
    return false
  end
  local numFn = tt.NumLines
  local getName = tt.GetName
  if type(numFn) == "function" and type(getName) == "function" then
    local n = num(try(numFn, tt), 0)
    local base = sstr(try(getName, tt))
    if base ~= "" and n > 0 then
      for i = max(1, n - 5), n do
        local fs = _G and _G[base .. "TextLeft" .. tostring(i)]
        if fs and type(fs.GetText) == "function" then
          local txt = sstr(try(fs.GetText, fs))
          if txt:find("Region Gear", 1, true) then return true end
        end
      end
    end
  end
  return false
end

local function formatRuleRegions(rule, colored)
  local parts = {}
  for _, b in ipairs(RG.BIOMES) do
    if rule.biomes and rule.biomes[b.key] then
      if colored then
        parts[#parts + 1] = "|cff" .. RG.regionColor(b.key).hex .. b.short .. "|r"
      else
        parts[#parts + 1] = b.short
      end
    end
  end
  for _, c in ipairs(RG.CREATURES) do
    if rule.creatures and rule.creatures[c.key] then
      if colored then
        parts[#parts + 1] = "|cff" .. RG.regionColor(c.key).hex .. c.short .. "|r"
      else
        parts[#parts + 1] = c.short
      end
    end
  end
  for _, ctx in ipairs(RG.CONTEXTS) do
    if rule.contexts and rule.contexts[ctx.key] then
      if colored then
        parts[#parts + 1] = "|cff" .. RG.regionColor(ctx.key).hex .. ctx.short .. "|r"
      else
        parts[#parts + 1] = ctx.short
      end
    end
  end
  if type(rule.zones) == "table" then
    local zList = {}
    for _, disp in pairs(rule.zones) do zList[#zList + 1] = tostring(disp) end
    sort(zList)
    local zHex = RG.regionColor("zone").hex
    for _, z in ipairs(zList) do
      parts[#parts + 1] = colored and ("|cff" .. zHex .. z .. "|r") or z
    end
  end
  if rule.water then
    parts[#parts + 1] = colored and ("|cff" .. RG.regionColor("water").hex .. "Water|r") or "Water"
  end
  if #parts == 0 then return nil, false end
  return table.concat(parts, colored and "|cffb8b0a0, |r" or ", "), true
end

local function formatRuleSets(setsMap)
  if mapEmpty(setsMap) then return nil end
  local names = {}
  for _, nm in pairs(setsMap) do names[#names + 1] = tostring(nm) end
  sort(names)
  return table.concat(names, ", ")
end

local function resolveActiveSwapForTip(tt, itemID, explicitSlot)
  local active = RG.activeSwaps()
  if explicitSlot ~= nil then
    local sw = active[tonumber(explicitSlot) or 0]
    if sw and (not itemID or sw.putId == itemID) then return sw end
    return nil
  end
  if tt == ItemRefTooltip then return nil end
  local owner = type(tt.GetOwner) == "function" and try(tt.GetOwner, tt) or nil
  if type(owner) == "table" and not isSec(owner) then
    if owner.ffEquippedSlot and type(owner.data) == "table" and owner.data.slot then
      local sw = active[tonumber(owner.data.slot) or 0]
      if sw and (not itemID or sw.putId == itemID) then return sw end
      return nil
    end
    local oname = type(owner.GetName) == "function" and sstr(try(owner.GetName, owner)) or ""
    if oname:match("^Character.*Slot$") and type(owner.GetID) == "function" then
      local sid = tonumber(try(owner.GetID, owner))
      local sw = sid and active[sid] or nil
      if sw and (not itemID or sw.putId == itemID) then return sw end
      return nil
    end
    if (type(owner.GetBagID) == "function" and tonumber(try(owner.GetBagID, owner)) ~= nil)
      or oname:find("Bag", 1, true) or oname:find("ContainerFrame", 1, true) then
      return nil
    end
  end
  if tt._bagItem ~= nil then return nil end
  if tt._invSlot ~= nil then
    local sw = active[tonumber(tt._invSlot) or 0]
    if sw and (not itemID or sw.putId == itemID) then return sw end
    return nil
  end
  if itemID then
    for _, sw in pairs(active) do
      if sw.putId == itemID and findBagItem(itemID) == nil then
        return sw
      end
    end
  end
  return nil
end

function RG.tooltip(tt, itemID, explicitSlot)
  if not tt or isSec(tt) then return end
  if isSec(itemID) then return end
  itemID = tonumber(itemID)
  local sw = resolveActiveSwapForTip(tt, itemID, explicitSlot)
  local rule = itemID and RG.ruleForItem(itemID) or nil
  if not sw and not rule then return end
  if hasRegionTipLine(tt) then return end

  local emHex = rgbHex(STYLE.emText[1], STYLE.emText[2], STYLE.emText[3])
  try(tt.AddLine, tt, " ", 1, 1, 1)
  if sw then
    local regLbl = tostring(sw.regionLabel or "Active")
    local regCol = RG.regionColor(sw.regionKey or regLbl)
    try(tt.AddLine, tt,
      "|cff" .. emHex .. "Region Gear:|r Active (|cff" .. regCol.hex .. regLbl .. "|r)",
      1, 1, 1)
    if sw.hadName and sw.hadName ~= "" then
      try(tt.AddLine, tt, "Reverts to: " .. tostring(sw.hadName), 0.78, 0.78, 0.78)
    end
  elseif rule then
    local d = RG.db()
    local paused = (not d.enabled) or (not rule.enabled)
    local regs, hasAny = formatRuleRegions(rule, not paused)
    if paused then
      try(tt.AddLine, tt, "Region Gear (Paused): " .. (hasAny and regs or "No region set"), 0.62, 0.65, 0.70, true)
    elseif hasAny then
      try(tt.AddLine, tt, "|cff" .. emHex .. "Region Gear:|r Auto-equip in " .. regs, 0.88, 0.90, 0.94, true)
    else
      try(tt.AddLine, tt, "|cff" .. emHex .. "Region Gear:|r No region set", 0.72, 0.74, 0.78, true)
    end
  end
  if rule then
    local setTxt = formatRuleSets(rule.sets)
    if setTxt then
      try(tt.AddLine, tt, "Sets: " .. setTxt, 0.72, 0.74, 0.78, true)
    end
  end
  try(tt.Show, tt)
end

function RG.hookTooltips()
  if RG._tooltipsHooked then return end
  local P = TooltipDataProcessor
  local itemType = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
  if not (P and type(P.AddTooltipPostCall) == "function" and itemType ~= nil) then return end
  local ok = pcall(P.AddTooltipPostCall, itemType, function(tt, data)
    if tt ~= GameTooltip and tt ~= ItemRefTooltip then return end
    if type(data) ~= "table" or isSec(data) then return end
    local id = not isSec(data.id) and tonumber(data.id) or nil
    if not id then return end
    pcall(RG.tooltip, tt, id)
  end)
  if ok then RG._tooltipsHooked = true end
end

function C.regionSlotTip(tt, slot)
  if not tt or not slot then return end
  local s = tonumber(slot)
  if not s then return end
  RG.tooltip(tt, wornItem(s), s)
end

RG.hookTooltips()

-- ------------------------------------------------------- bag & bank corner icons --
local CORNER_RING_TEX = "Interface\\AddOns\\FantasyForce\\Media\\CharBadge"
local CORNER_STAR_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FavorStar"
local CORNER_SIZE = 14
local CORNER_STAR_SIZE = 10
local bagOverlays = {}

local function makeCornerBadge(parent)
  if not parent then return nil end
  local f = x.newFrame("Frame", nil, parent)
  if not f then return nil end
  f:SetSize(CORNER_SIZE, CORNER_SIZE)
  try(f.EnableMouse, f, false)
  f.ring = C.tex(f, "OVERLAY", 5, CORNER_RING_TEX)
  f.ring:SetAllPoints(f)
  f.star = C.tex(f, "OVERLAY", 6, CORNER_STAR_TEX)
  f.star:SetSize(CORNER_STAR_SIZE, CORNER_STAR_SIZE)
  f.star:SetPoint("CENTER", f, "CENTER", 0, 0)
  f.ffRegionCornerBadge = true
  f:Hide()
  return f
end

local function paintCornerBadge(badge, rule, paused)
  if not badge then return end
  if paused then
    try(badge.SetAlpha, badge, 0.55)
    badge.ring:SetVertexColor(0.75, 0.78, 0.84, 1)
    badge.star:SetVertexColor(0.72, 0.76, 0.82, 1)
  else
    local col = RG.rulePrimaryColor(rule)
    try(badge.SetAlpha, badge, 1)
    badge.ring:SetVertexColor(1, 1, 1, 1)
    badge.star:SetVertexColor(col[1], col[2], col[3], 1)
  end
end

local function baganatorItemID(details)
  if type(details) ~= "table" or isSec(details) then return nil end
  local rawId = details.itemID
  if rawId ~= nil and not isSec(rawId) then
    local id = tonumber(rawId)
    if id and id > 0 then return id end
  end
  local link = details.itemLink
  if type(link) == "string" and not isSec(link) then
    local id = tonumber(link:match("item:(%d+)"))
    if id and id > 0 then return id end
  end
  return nil
end

local function onBaganatorInit(itemButton)
  local badge = makeCornerBadge(itemButton)
  if badge then
    try(badge.SetFrameLevel, badge, num(try(itemButton.GetFrameLevel, itemButton), 1) + 4)
  end
  return badge
end

local function onBaganatorUpdate(cornerFrame, details)
  local itemID = baganatorItemID(details)
  if not itemID then return false end
  local rule = RG.ruleForItem(itemID)
  if not rule or rule.enabled == false then return false end
  paintCornerBadge(cornerFrame, rule, not RG.db().enabled)
  local p = type(cornerFrame.GetParent) == "function" and try(cornerFrame.GetParent, cornerFrame) or nil
  if p then
    try(cornerFrame.SetFrameLevel, cornerFrame, num(try(p.GetFrameLevel, p), 1) + 4)
  end
  return true
end

local function refreshBaganatorWidgets()
  local B = _G and _G.Baganator
  if type(B) ~= "table" or type(B.API) ~= "table" then return end
  if type(B.API.RequestItemButtonsRefresh) ~= "function" then return end
  local reason = type(B.Constants) == "table" and type(B.Constants.RefreshReason) == "table"
    and B.Constants.RefreshReason.ItemWidgets
  if reason ~= nil then
    pcall(B.API.RequestItemButtonsRefresh, { reason })
  else
    pcall(B.API.RequestItemButtonsRefresh)
  end
end

function RG.registerBaganator()
  if RG._baganatorRegistered then return true end
  local B = _G and _G.Baganator
  if type(B) ~= "table" or type(B.API) ~= "table" or type(B.API.RegisterCornerWidget) ~= "function" then
    return false
  end
  local ok = pcall(B.API.RegisterCornerWidget,
    "Region Gear",
    "ff_region_gear",
    onBaganatorUpdate,
    onBaganatorInit,
    { corner = "top_right", priority = 1 },
    true
  )
  if ok then
    RG._baganatorRegistered = true
    refreshBaganatorWidgets()
    return true
  end
  return false
end

local function containerItemID(bag, slot)
  if bag == nil or slot == nil then return nil end
  local idFn = (type(C_Container) == "table" and C_Container.GetContainerItemID) or GetContainerItemID
  if type(idFn) ~= "function" then return nil end
  local raw = try(idFn, bag, slot)
  if raw == nil or isSec(raw) then return nil end
  local id = tonumber(raw)
  return (id and id > 0) and id or nil
end

local function updateBlizzSlot(btn, paused, explicitBag, explicitSlot)
  if type(btn) ~= "table" or isSec(btn) then return end
  local bag = explicitBag
  if bag == nil and type(btn.GetBagID) == "function" then
    bag = tonumber(try(btn.GetBagID, btn))
  end
  if bag == nil and type(btn.GetBankTabID) == "function" then
    bag = tonumber(try(btn.GetBankTabID, btn))
  end
  if bag == nil and type(btn.GetParent) == "function" then
    local p = try(btn.GetParent, btn)
    if type(p) == "table" and type(p.GetID) == "function" then
      bag = tonumber(try(p.GetID, p))
    end
  end
  local slot = explicitSlot
  if slot == nil and type(btn.GetContainerSlotID) == "function" then
    slot = tonumber(try(btn.GetContainerSlotID, btn))
  end
  if slot == nil and type(btn.GetID) == "function" then
    slot = tonumber(try(btn.GetID, btn))
  end
  local itemID = (bag ~= nil and slot ~= nil and slot > 0) and containerItemID(bag, slot) or nil
  local rule = itemID and RG.ruleForItem(itemID) or nil
  if rule and rule.enabled ~= false then
    local badge = bagOverlays[btn]
    if not badge then
      badge = makeCornerBadge(btn)
      if not badge then return end
      badge:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, -2)
      bagOverlays[btn] = badge
    end
    try(badge.SetFrameLevel, badge, num(try(btn.GetFrameLevel, btn), 1) + 5)
    paintCornerBadge(badge, rule, paused)
    badge:Show()
  elseif bagOverlays[btn] then
    bagOverlays[btn]:Hide()
  end
end

local function scanContainerFrame(f, paused)
  if type(f) ~= "table" or not try(f.IsShown, f) then return end
  if type(f.EnumerateValidItems) == "function" then
    local ok, iter, state, init = pcall(f.EnumerateValidItems, f)
    if ok and type(iter) == "function" then
      for a, b in iter, state, init do
        local btn = type(b) == "table" and b or a
        if type(btn) == "table" then updateBlizzSlot(btn, paused) end
      end
      return
    end
  end
  if type(f.Items) == "table" then
    for _, btn in ipairs(f.Items) do
      updateBlizzSlot(btn, paused)
    end
    return
  end
  local fname = type(f.GetName) == "function" and sstr(try(f.GetName, f)) or ""
  if fname ~= "" and type(_G) == "table" then
    local bagId = type(f.GetID) == "function" and tonumber(try(f.GetID, f)) or nil
    local maxSlots = num(f.size, 36)
    for j = 1, maxSlots do
      local btn = _G[fname .. "Item" .. tostring(j)]
      if btn then updateBlizzSlot(btn, paused, bagId, nil) end
    end
  end
end

local function refreshBlizzBags()
  local paused = not RG.db().enabled
  if _G and _G.ContainerFrameCombinedBags then
    scanContainerFrame(_G.ContainerFrameCombinedBags, paused)
  end
  local nFrames = num(_G and _G.NUM_CONTAINER_FRAMES, 13)
  for i = 1, nFrames do
    local f = _G and _G["ContainerFrame" .. tostring(i)]
    if f then scanContainerFrame(f, paused) end
  end
  if _G and _G.BankPanel and try(_G.BankPanel.IsShown, _G.BankPanel) then
    scanContainerFrame(_G.BankPanel, paused)
  end
  local bf = _G and _G.BankFrame
  if bf and try(bf.IsShown, bf) then
    local bankBag = num(_G and _G.BANK_CONTAINER, -1)
    for j = 1, 88 do
      local btn = _G and _G["BankFrameItem" .. tostring(j)]
      if btn then
        local b = type(btn.GetBagID) == "function" and tonumber(try(btn.GetBagID, btn)) or bankBag
        local s = type(btn.GetID) == "function" and tonumber(try(btn.GetID, btn)) or j
        updateBlizzSlot(btn, paused, b, s)
      elseif j > 28 then
        break
      end
    end
    local bsf = _G and _G.BankSlotsFrame
    if type(bsf) == "table" then
      for j = 1, 28 do
        local btn = bsf["Item" .. tostring(j)]
        if btn then updateBlizzSlot(btn, paused, bankBag, j) end
      end
    end
  end
end

function RG.refreshBagIcons()
  refreshBaganatorWidgets()
  refreshBlizzBags()
end

function RG.hookBagFrames()
  if RG._blizzBagsHooked then return end
  RG._blizzBagsHooked = true
  local function soon()
    pcall(RG.refreshBagIcons)
    if ns.after then ns.after(0.05, function() pcall(RG.refreshBagIcons) end) end
  end
  if type(EventRegistry) == "table" and type(EventRegistry.RegisterCallback) == "function" then
    local owner = {}
    for _, ev in ipairs({ "ContainerFrame.OpenBag", "ContainerFrame.OpenAllBags" }) do
      pcall(EventRegistry.RegisterCallback, EventRegistry, ev, soon, owner)
    end
  end
  if type(hooksecurefunc) == "function" then
    if _G and type(_G.ContainerFrameCombinedBags) == "table"
      and type(_G.ContainerFrameCombinedBags.UpdateItems) == "function" then
      pcall(hooksecurefunc, _G.ContainerFrameCombinedBags, "UpdateItems", function() pcall(refreshBlizzBags) end)
    end
    if _G and type(_G.ContainerFrame_Update) == "function" then
      pcall(hooksecurefunc, "ContainerFrame_Update", function(f) pcall(scanContainerFrame, f, not RG.db().enabled) end)
    end
    if _G and type(_G.BankFrameItemButton_Update) == "function" then
      pcall(hooksecurefunc, "BankFrameItemButton_Update", function(btn)
        pcall(updateBlizzSlot, btn, not RG.db().enabled)
      end)
    end
  end
end

RG.registerBaganator()
RG.hookBagFrames()

-- ------------------------------------------------------- Sets -> Region Drawer UI --
function C.syncRegionButton()
  local S = C.setsSheet
  if not (S and S.regionBtn) then return end
  local n = RG.activeCount()
  S.regionBtn:SetText(n > 0 and ("Region (" .. tostring(n) .. ")") or "Region")
end

local function closePickers()
  local S = C.setsSheet
  if not S then return false end
  local closed = false
  for _, key in ipairs({ "regionAddPicker", "regionZonePicker", "regionSetPicker" }) do
    if S[key] and S[key]:IsShown() then
      S[key]:Hide()
      closed = true
    end
  end
  return closed
end

function C.hideRegionLayers()
  closePickers()
  local S = C.setsSheet
  if S and S.regionDrawer and S.regionDrawer:IsShown() then
    S.regionDrawer:Hide()
  end
end

function C.openRegionDrawer()
  local S = C.setsSheet
  if not (S and S.regionDrawer) then return end
  RG.hideToast()
  if C.hideSetLayers then C.hideSetLayers() end
  RG.scanInventory(true)
  S.regionDrawer:Show()
  C.drawRegionDrawer()
  if C.syncSetsEquip then pcall(C.syncSetsEquip) end
end

function C.closeRegionDrawer()
  closePickers()
  local S = C.setsSheet
  if S and S.regionDrawer then S.regionDrawer:Hide() end
  if C.syncSetsEquip then pcall(C.syncSetsEquip) end
end

-- Inline Add Bag Item picker (Trinkets sorted first)
local function makeAddPicker(S, drawer)
  local f = x.newFrame("Frame", nil, drawer)
  ui.panel(f, { fill = C.INK.tip, edge = STYLE.goldEdge }, 0)
  try(f.SetFrameLevel, f, num(try(drawer.GetFrameLevel, drawer), 1) + 12)
  f:SetPoint("TOPLEFT", drawer, "TOPLEFT", 6, -6)
  f:SetPoint("BOTTOMRIGHT", drawer, "BOTTOMRIGHT", -6, 6)
  try(f.EnableMouse, f, true)

  f.title = C.text(f, "heading", 14, C.INK.gold)
  f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -10)
  f.title:SetText("Add item from bags")

  f.closeBtn = makeChip(f, 44, 18, "Back", function() f:Hide() end)
  f.closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -9)
  paintChip(f.closeBtn, STYLE.offFill, STYLE.offEdge, C.INK.text)

  local clip = x.newFrame("Frame", nil, f)
  clip:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -34)
  clip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 10)
  clip.view = 434
  f.list = x.newFrame("Frame", nil, clip)
  f.list:SetSize(210, 10)
  C.scrolls(clip, f.list)
  f.clip, f.rows = clip, {}

  f.empty = C.text(f.list, "body", 11, C.INK.quiet)
  f.empty:SetPoint("TOP", f.list, "TOP", 0, -12)
  f.empty:SetWidth(196)
  f.empty:SetJustifyH("CENTER")
  f.empty:SetText("No unconfigured equippable gear found in your bags.")
  f:Hide()
  S.regionAddPicker = f
  return f
end

local function openAddPicker()
  local S = C.setsSheet
  local f = S and S.regionAddPicker
  if not f then return end
  closePickers()
  local inv = RG.scanInventory(true)
  local loc = RG.currentLocation()
  local items = {}
  for _, it in ipairs(inv.equippable) do
    if not RG.ruleForItem(it.itemID) then
      items[#items + 1] = it
    end
  end
  local y = -2
  for i, it in ipairs(items) do
    local r = f.rows[i]
    if not r then
      r = x.newFrame("Button", nil, f.list)
      r:SetSize(206, 36)
      C.addRowHover(r)
      r.icon = C.tex(r, "ARTWORK", 0)
      r.icon:SetSize(24, 24)
      r.icon:SetPoint("LEFT", r, "LEFT", 4, 0)
      r.name = C.text(r, "body", 12, C.INK.text)
      r.name:SetPoint("TOPLEFT", r, "TOPLEFT", 34, -4)
      r.name:SetWidth(166)
      try(r.name.SetWordWrap, r.name, false)
      r.sub = C.text(r, "body", 10, C.INK.quiet)
      r.sub:SetPoint("TOPLEFT", r, "TOPLEFT", 34, -19)
      r.sub:SetWidth(166)
      try(r.sub.SetWordWrap, r.sub, false)
      r:SetScript("OnClick", function(self)
        local d = self.data
        if not d then return end
        local biomes, zones = copyMap(d.biomes), copyMap(d.zones)
        local creatures, contexts = copyMap(d.creatures), copyMap(d.contexts)
        local water = d.water and true or false
        if mapEmpty(biomes) and mapEmpty(zones) and mapEmpty(creatures) and mapEmpty(contexts) and not water then
          if loc.zoneKey ~= "" then
            zones[loc.zoneKey] = loc.zone
          end
        end
        RG.addRule({
          itemID = d.itemID,
          name = d.name,
          icon = d.icon,
          quality = d.quality,
          equipLoc = d.equipLoc,
          slotMode = "auto",
          biomes = biomes,
          zones = zones,
          creatures = creatures,
          contexts = contexts,
          water = water,
          autoDetected = d.matched and true or false,
          bonusText = d.bonusText,
        })
        f:Hide()
      end)
      f.rows[i] = r
    end
    r.data = it
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", f.list, "TOPLEFT", 2, y)
    r.icon:SetTexture(it.icon or x.QUESTION_ICON)
    local qr, qg, qb = qualColor(it.quality)
    r.name:SetText(it.name)
    r.name:SetTextColor(qr, qg, qb)
    local slotTxt = (it.slots and SLOT_FULL[it.slots[1]]) or "Gear"
    if it.equipLoc == "INVTYPE_TRINKET" then slotTxt = "Trinket"
    elseif it.equipLoc == "INVTYPE_FINGER" then slotTxt = "Ring" end
    local extra = it.matched and (" \194\183 " .. RG.regionLabel(it)) or ""
    r.sub:SetText(slotTxt .. extra)
    if it.matched then
      r.sub:SetTextColor(STYLE.emText[1], STYLE.emText[2], STYLE.emText[3])
    else
      r.sub:SetTextColor(C.INK.quiet[1], C.INK.quiet[2], C.INK.quiet[3])
    end
    r:Show()
    y = y - 38
  end
  for i = #items + 1, #f.rows do f.rows[i]:Hide() f.rows[i].data = nil end
  f.empty:SetShown(#items == 0)
  f.list.length = -y + 6
  f.clip.scrollTo(0)
  f:Show()
end

-- Inline Region / Biome / Current Zone picker for a rule
local function makeZonePicker(S, drawer)
  local f = x.newFrame("Frame", nil, drawer)
  ui.panel(f, { fill = C.INK.tip, edge = STYLE.emEdge }, 0)
  try(f.SetFrameLevel, f, num(try(drawer.GetFrameLevel, drawer), 1) + 12)
  f:SetPoint("TOPLEFT", drawer, "TOPLEFT", 6, -6)
  f:SetPoint("BOTTOMRIGHT", drawer, "BOTTOMRIGHT", -6, 6)
  try(f.EnableMouse, f, true)

  f.title = C.text(f, "heading", 14, C.INK.gold)
  f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -10)
  f.title:SetText("Match regions")

  f.doneBtn = makeChip(f, 46, 18, "Done", function() f:Hide() end)
  f.doneBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -9)
  paintChip(f.doneBtn, STYLE.emFill, STYLE.emEdge, STYLE.emText)

  local clip = x.newFrame("Frame", nil, f)
  clip:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -34)
  clip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 10)
  clip.view = 434
  f.list = x.newFrame("Frame", nil, clip)
  f.list:SetSize(210, 10)
  C.scrolls(clip, f.list)
  f.clip, f.rows = clip, {}
  f:Hide()
  S.regionZonePicker = f
  return f
end

local function openZonePicker(ruleId)
  local S = C.setsSheet
  local f = S and S.regionZonePicker
  local rule = RG.findRule(ruleId)
  if not (f and rule) then return end
  closePickers()
  f.ruleId = ruleId
  local loc = RG.currentLocation()

  local entries = {}
  if loc.zoneKey ~= "" then
    entries[#entries + 1] = { kind = "zone", key = loc.zoneKey, label = "Zone: " .. loc.zone, disp = loc.zone }
  end
  for zKey, disp in pairs(rule.zones or {}) do
    if zKey ~= loc.zoneKey then
      entries[#entries + 1] = { kind = "zone", key = zKey, label = "Zone: " .. tostring(disp), disp = tostring(disp) }
    end
  end
  entries[#entries + 1] = { kind = "water", key = "water", label = "In or on water" }
  for _, b in ipairs(RG.BIOMES) do
    entries[#entries + 1] = { kind = "biome", key = b.key, label = b.label }
  end
  for _, c in ipairs(RG.CREATURES) do
    entries[#entries + 1] = { kind = "creature", key = c.key, label = "Enemy: " .. c.label }
  end
  for _, ctx in ipairs(RG.CONTEXTS) do
    entries[#entries + 1] = { kind = "context", key = ctx.key, label = ctx.label }
  end

  local function isChecked(e)
    local r = RG.findRule(f.ruleId)
    if not r then return false end
    if e.kind == "zone" then return r.zones and r.zones[e.key] ~= nil end
    if e.kind == "water" then return r.water and true or false end
    if e.kind == "creature" then return r.creatures and r.creatures[e.key] == true end
    if e.kind == "context" then return r.contexts and r.contexts[e.key] == true end
    return r.biomes and r.biomes[e.key] == true
  end

  local y = -2
  for i, e in ipairs(entries) do
    local row = f.rows[i]
    if not row then
      row = x.newFrame("Button", nil, f.list)
      row:SetSize(206, 26)
      C.addRowHover(row)
      row.check = C.tex(row, "OVERLAY", 0, "Interface\\Buttons\\UI-CheckBox-Check")
      row.check:SetSize(16, 16)
      row.check:SetPoint("LEFT", row, "LEFT", 4, 0)
      row.name = C.text(row, "body", 12, C.INK.text)
      row.name:SetPoint("LEFT", row, "LEFT", 24, 0)
      row.name:SetWidth(176)
      try(row.name.SetWordWrap, row.name, false)
      row:SetScript("OnClick", function(self)
        local r = RG.findRule(f.ruleId)
        local ed = self.entry
        if not (r and ed) then return end
        local bMap = copyMap(r.biomes)
        local zMap = copyMap(r.zones)
        local cMap = copyMap(r.creatures)
        local ctxMap = copyMap(r.contexts)
        local wat = r.water and true or false
        if ed.kind == "zone" then
          if zMap[ed.key] then zMap[ed.key] = nil else zMap[ed.key] = ed.disp end
        elseif ed.kind == "water" then
          wat = not wat
        elseif ed.kind == "creature" then
          if cMap[ed.key] then cMap[ed.key] = nil else cMap[ed.key] = true end
        elseif ed.kind == "context" then
          if ctxMap[ed.key] then ctxMap[ed.key] = nil else ctxMap[ed.key] = true end
        else
          if bMap[ed.key] then bMap[ed.key] = nil else bMap[ed.key] = true end
        end
        RG.setRuleRegions(r.id, bMap, zMap, wat, cMap, ctxMap)
        openZonePicker(r.id)
      end)
      f.rows[i] = row
    end
    row.entry = e
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", f.list, "TOPLEFT", 2, y)
    row.name:SetText(e.label)
    local on = isChecked(e)
    row.check:SetShown(on)
    if on then
      row.name:SetTextColor(STYLE.emText[1], STYLE.emText[2], STYLE.emText[3])
    else
      row.name:SetTextColor(C.INK.text[1], C.INK.text[2], C.INK.text[3])
    end
    row:Show()
    y = y - 28
  end
  for i = #entries + 1, #f.rows do f.rows[i]:Hide() f.rows[i].entry = nil end
  f.list.length = -y + 6
  f.clip.scrollTo(f.clip.offset or 0)
  f:Show()
end

-- Inline Equipment Set filter picker for a rule
local function makeSetPicker(S, drawer)
  local f = x.newFrame("Frame", nil, drawer)
  ui.panel(f, { fill = C.INK.tip, edge = STYLE.goldEdge }, 0)
  try(f.SetFrameLevel, f, num(try(drawer.GetFrameLevel, drawer), 1) + 12)
  f:SetPoint("TOPLEFT", drawer, "TOPLEFT", 6, -6)
  f:SetPoint("BOTTOMRIGHT", drawer, "BOTTOMRIGHT", -6, 6)
  try(f.EnableMouse, f, true)

  f.title = C.text(f, "heading", 14, C.INK.gold)
  f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -10)
  f.title:SetText("Apply on sets")

  f.doneBtn = makeChip(f, 46, 18, "Done", function() f:Hide() end)
  f.doneBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -9)
  paintChip(f.doneBtn, STYLE.goldFill, STYLE.goldEdge, C.INK.gold)

  local clip = x.newFrame("Frame", nil, f)
  clip:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -34)
  clip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 10)
  clip.view = 434
  f.list = x.newFrame("Frame", nil, clip)
  f.list:SetSize(210, 10)
  C.scrolls(clip, f.list)
  f.clip, f.rows = clip, {}
  f:Hide()
  S.regionSetPicker = f
  return f
end

local function openSetPicker(ruleId)
  local S = C.setsSheet
  local f = S and S.regionSetPicker
  local rule = RG.findRule(ruleId)
  if not (f and rule) then return end
  closePickers()
  f.ruleId = ruleId

  local entries = { { all = true, label = "All combat sets" } }
  for _, set in ipairs(type(C.equipmentSets) == "function" and C.equipmentSets() or {}) do
    if isCombatEquipmentSet(set) then
      entries[#entries + 1] = { id = set.id, label = set.name, icon = set.icon }
    end
  end

  local y = -2
  for i, e in ipairs(entries) do
    local row = f.rows[i]
    if not row then
      row = x.newFrame("Button", nil, f.list)
      row:SetSize(206, 28)
      C.addRowHover(row)
      row.check = C.tex(row, "OVERLAY", 0, "Interface\\Buttons\\UI-CheckBox-Check")
      row.check:SetSize(16, 16)
      row.check:SetPoint("LEFT", row, "LEFT", 4, 0)
      row.name = C.text(row, "body", 12, C.INK.text)
      row.name:SetPoint("LEFT", row, "LEFT", 24, 0)
      row.name:SetWidth(176)
      try(row.name.SetWordWrap, row.name, false)
      row:SetScript("OnClick", function(self)
        local r = RG.findRule(f.ruleId)
        local ed = self.entry
        if not (r and ed) then return end
        if ed.all then
          RG.setRuleSets(r.id, nil)
        else
          local nextMap = copyMap(r.sets)
          if nextMap[ed.id] then nextMap[ed.id] = nil else nextMap[ed.id] = ed.label end
          RG.setRuleSets(r.id, nextMap)
        end
        openSetPicker(r.id)
      end)
      f.rows[i] = row
    end
    row.entry = e
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", f.list, "TOPLEFT", 2, y)
    row.name:SetText(e.label)
    local on = e.all and mapEmpty(rule.sets) or (not e.all and rule.sets and rule.sets[e.id] ~= nil)
    row.check:SetShown(on)
    local col = on and C.INK.gold or C.INK.text
    row.name:SetTextColor(col[1], col[2], col[3])
    row:Show()
    y = y - 30
  end
  for i = #entries + 1, #f.rows do f.rows[i]:Hide() f.rows[i].entry = nil end
  f.list.length = -y + 6
  f.clip.scrollTo(0)
  f:Show()
end

-- Rule card row factory inside S.regionDrawer
local function ensureRuleRow(D, i)
  local r = D.ruleRows[i]
  if r then return r end
  r = x.newFrame("Frame", nil, D.list)
  r:SetSize(214, 62)
  r.bg = C.tex(r, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
  r.bg:SetAllPoints(r)
  r.edges = {}
  for idx, pts in ipairs({
    { "TOPLEFT", "TOPRIGHT", nil, 1 },
    { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
    { "TOPLEFT", "BOTTOMLEFT", 1, nil },
    { "TOPRIGHT", "BOTTOMRIGHT", 1, nil },
  }) do
    local e = C.tex(r, "BORDER", 0, "Interface\\Buttons\\WHITE8X8")
    e:SetPoint(pts[1], r, pts[1], 0, 0)
    e:SetPoint(pts[2], r, pts[2], 0, 0)
    if pts[3] then e:SetWidth(pts[3]) end
    if pts[4] then e:SetHeight(pts[4]) end
    r.edges[idx] = e
  end
  r.icon = C.tex(r, "ARTWORK", 0)
  r.icon:SetSize(22, 22)
  r.icon:SetPoint("TOPLEFT", r, "TOPLEFT", 6, -6)
  r.name = C.text(r, "body", 12, C.INK.text)
  r.name:SetPoint("TOPLEFT", r, "TOPLEFT", 33, -5)
  r.name:SetWidth(124)
  try(r.name.SetWordWrap, r.name, false)

  r.onBtn = makeChip(r, 32, 16, "ON", function() if r.ruleId then RG.toggleRule(r.ruleId) end end)
  r.onBtn:SetPoint("TOPRIGHT", r, "TOPRIGHT", -24, -5)
  r.delBtn = makeChip(r, 16, 16, "x", function() if r.ruleId then RG.removeRule(r.ruleId) end end)
  r.delBtn:SetPoint("TOPRIGHT", r, "TOPRIGHT", -5, -5)
  paintChip(r.delBtn, STYLE.offFill, STYLE.offEdge, C.INK.quiet)

  r.regionBtn = x.newFrame("Button", nil, r)
  r.regionBtn:SetSize(174, 15)
  r.regionBtn:SetPoint("TOPLEFT", r, "TOPLEFT", 33, -22)
  r.regionText = C.text(r.regionBtn, "body", 10, STYLE.emText)
  r.regionText:SetPoint("LEFT", r.regionBtn, "LEFT", 0, 0)
  r.regionText:SetWidth(174)
  try(r.regionText.SetWordWrap, r.regionText, false)
  r.regionBtn:SetScript("OnClick", function() if r.ruleId then openZonePicker(r.ruleId) end end)
  ui.tip(r.regionBtn, "Regions & Biomes", "Click to pick which biomes, zones, or water trigger this item.")

  r.slotBtn = makeChip(r, 50, 16, "Auto T", function() if r.ruleId then RG.cycleRuleSlot(r.ruleId) end end)
  r.slotBtn:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 6, 5)
  ui.tip(r.slotBtn, "Target slot", "Click to cycle slot (Auto prefers Trinket 2 / Ring 2 first).")

  r.setsBtn = makeChip(r, 108, 16, "All combat sets", function() if r.ruleId then openSetPicker(r.ruleId) end end)
  r.setsBtn:SetPoint("LEFT", r.slotBtn, "RIGHT", 4, 0)
  ui.tip(r.setsBtn, "Equipment Set filter", "Click to apply on all combat sets or only chosen sets.")

  r.upBtn = makeChip(r, 16, 16, "^", function() if r.ruleId then RG.moveRule(r.ruleId, -1) end end)
  r.upBtn:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -24, 5)
  paintChip(r.upBtn, STYLE.offFill, STYLE.offEdge, C.INK.text)

  r.dnBtn = makeChip(r, 16, 16, "v", function() if r.ruleId then RG.moveRule(r.ruleId, 1) end end)
  r.dnBtn:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -5, 5)
  paintChip(r.dnBtn, STYLE.offFill, STYLE.offEdge, C.INK.text)

  D.ruleRows[i] = r
  return r
end

local function ensureDetRow(D, i)
  local r = D.detRows[i]
  if r then return r end
  r = x.newFrame("Frame", nil, D.list)
  r:SetSize(214, 42)
  r.bg = C.tex(r, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
  r.bg:SetAllPoints(r)
  r.bg:SetVertexColor(STYLE.cardFill[1], STYLE.cardFill[2], STYLE.cardFill[3], 0.90)
  for _, pts in ipairs({
    { "TOPLEFT", "TOPRIGHT", nil, 1 },
    { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
    { "TOPLEFT", "BOTTOMLEFT", 1, nil },
    { "TOPRIGHT", "BOTTOMRIGHT", 1, nil },
  }) do
    local e = C.tex(r, "BORDER", 0, "Interface\\Buttons\\WHITE8X8")
    e:SetPoint(pts[1], r, pts[1], 0, 0)
    e:SetPoint(pts[2], r, pts[2], 0, 0)
    if pts[3] then e:SetWidth(pts[3]) end
    if pts[4] then e:SetHeight(pts[4]) end
    e:SetVertexColor(STYLE.cardEdge[1], STYLE.cardEdge[2], STYLE.cardEdge[3], 0.65)
  end
  r.icon = C.tex(r, "ARTWORK", 0)
  r.icon:SetSize(22, 22)
  r.icon:SetPoint("LEFT", r, "LEFT", 6, 0)
  r.name = C.text(r, "body", 11, C.INK.text)
  r.name:SetPoint("TOPLEFT", r, "TOPLEFT", 33, -6)
  r.name:SetWidth(98)
  try(r.name.SetWordWrap, r.name, false)
  r.sub = C.text(r, "body", 10, STYLE.emText)
  r.sub:SetPoint("TOPLEFT", r, "TOPLEFT", 33, -22)
  r.sub:SetWidth(98)
  try(r.sub.SetWordWrap, r.sub, false)
  r.addBtn = makeChip(r, 56, 18, "+ Enable", function()
    local d = r.data
    if not d then return end
    RG.addRule({
      itemID = d.itemID, name = d.name, icon = d.icon, quality = d.quality,
      equipLoc = d.equipLoc, slotMode = "auto", biomes = d.biomes, zones = d.zones,
      creatures = d.creatures, contexts = d.contexts,
      water = d.water, autoDetected = true, bonusText = d.bonusText,
    })
  end)
  r.addBtn:SetPoint("RIGHT", r, "RIGHT", -24, 0)
  paintChip(r.addBtn, STYLE.emFill, STYLE.emEdge, STYLE.emText)
  r.ignBtn = makeChip(r, 16, 18, "x", function() if r.data then RG.ignoreItem(r.data.itemID) end end)
  r.ignBtn:SetPoint("RIGHT", r, "RIGHT", -5, 0)
  paintChip(r.ignBtn, STYLE.offFill, STYLE.offEdge, C.INK.quiet)
  D.detRows[i] = r
  return r
end

function C.makeRegionUI(s)
  local S = C.setsSheet
  if not (S and s) then return end

  -- Compact Region button right beside Equip & Save on the Sets tab
  local rb = ui.button(S, 0, 0, 82, "Region", function() C.openRegionDrawer() end,
    "Automatic region & biome trinket and gear overrides layered on top of your combat sets.")
  rb:ClearAllPoints()
  rb:SetPoint("TOPLEFT", s, "TOPLEFT", C.STATS.pad + 148, -40 + C.STATS.top)
  S.regionBtn = rb

  -- Dedicated Region drawer inside C.setsSheet (same footprint as S.card)
  local D = x.newFrame("Frame", nil, S)
  ui.panel(D, { fill = C.INK.tip, edge = C.INK.edge }, 0)
  try(D.SetFrameLevel, D, num(try(S.GetFrameLevel, S), 1) + 16)
  D:SetPoint("TOPLEFT", s, "TOPLEFT", 10, C.STATS.top - 6)
  D:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", -10, 14)
  try(D.EnableMouse, D, true)

  D.backBtn = makeChip(D, 44, 20, "< Back", function() C.closeRegionDrawer() end)
  D.backBtn:SetPoint("TOPLEFT", D, "TOPLEFT", 10, -10)
  paintChip(D.backBtn, STYLE.offFill, STYLE.offEdge, C.INK.text)

  D.autoBtn = makeChip(D, 54, 20, "Auto ON", function() RG.setEnabled(not RG.db().enabled) end)
  D.autoBtn:SetPoint("TOPRIGHT", D, "TOPRIGHT", -10, -10)
  ui.tip(D.autoBtn, "Auto-swap", "Turn automatic region gear swapping ON or OFF. Turning OFF reverts active overrides.")

  D.title = C.text(D, "heading", 13, C.INK.gold)
  D.title:SetPoint("LEFT", D.backBtn, "RIGHT", 4, 0)
  D.title:SetPoint("RIGHT", D.autoBtn, "LEFT", -4, 0)
  D.title:SetJustifyH("CENTER")
  try(D.title.SetWordWrap, D.title, false)
  D.title:SetText("Region gear")

  -- Live location strip
  local locBox = x.newFrame("Frame", nil, D)
  locBox:SetPoint("TOPLEFT", D, "TOPLEFT", 10, -36)
  locBox:SetPoint("TOPRIGHT", D, "TOPRIGHT", -10, -36)
  locBox:SetHeight(36)
  locBox.bg = C.tex(locBox, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
  locBox.bg:SetAllPoints(locBox)
  locBox.bg:SetVertexColor(STYLE.wellFill[1], STYLE.wellFill[2], STYLE.wellFill[3], 0.96)
  locBox.zone = C.text(locBox, "body", 11, C.INK.gold)
  locBox.zone:SetPoint("TOPLEFT", locBox, "TOPLEFT", 8, -5)
  locBox.zone:SetWidth(202)
  try(locBox.zone.SetWordWrap, locBox.zone, false)
  locBox.biomes = C.text(locBox, "body", 10, STYLE.emText)
  locBox.biomes:SetPoint("TOPLEFT", locBox, "TOPLEFT", 8, -20)
  locBox.biomes:SetWidth(202)
  try(locBox.biomes.SetWordWrap, locBox.biomes, false)
  D.locBox = locBox

  -- Scrollable rules + detected items well
  local clip = x.newFrame("Frame", nil, D)
  clip:SetPoint("TOPLEFT", D, "TOPLEFT", 8, -78)
  clip:SetPoint("BOTTOMRIGHT", D, "BOTTOMRIGHT", -8, 40)
  clip.view = 380
  D.list = x.newFrame("Frame", nil, clip)
  D.list:SetSize(222, 10)
  C.scrolls(clip, D.list)
  D.clip = clip
  D.ruleRows, D.detRows = {}, {}

  D.detHead = C.text(D.list, "body", 11, C.INK.gold)
  D.detHead:SetWidth(214)
  D.detHead:SetText("Detected in bags")
  D.detHead:Hide()

  D.empty = C.text(D.list, "body", 11, C.INK.quiet)
  D.empty:SetWidth(206)
  D.empty:SetJustifyH("CENTER")
  D.empty:SetText("Carry a Forever region trinket to auto-detect it, or add any bag item below.")
  D.empty:Hide()

  -- Footer buttons
  D.addBtn = ui.button(D, 0, 0, 114, "+ Add item", function() openAddPicker() end,
    "Pick any equippable item from your bags to auto-swap in a biome or zone.")
  D.addBtn:ClearAllPoints()
  D.addBtn:SetPoint("BOTTOMLEFT", D, "BOTTOMLEFT", 10, 10)

  D.scanBtn = ui.button(D, 0, 0, 96, "Scan bags", function()
    RG._toastDismissed = {}
    RG.scanInventory(true)
    RG.evaluate("manual-scan")
  end, "Rescan bag tooltips for Forever region items and re-apply rules now.")
  D.scanBtn:ClearAllPoints()
  D.scanBtn:SetPoint("BOTTOMRIGHT", D, "BOTTOMRIGHT", -10, 10)

  D:HookScript("OnShow", function() if C.syncSetsEquip then pcall(C.syncSetsEquip) end end)
  D:HookScript("OnHide", function() closePickers() if C.syncSetsEquip then pcall(C.syncSetsEquip) end end)
  D:Hide()
  S.regionDrawer = D

  makeAddPicker(S, D)
  makeZonePicker(S, D)
  makeSetPicker(S, D)
  C.syncRegionButton()
end

function C.drawRegionDrawer()
  local S = C.setsSheet
  local D = S and S.regionDrawer
  if not (D and D:IsShown()) then return end
  local d = RG.db()
  local loc = RG.currentLocation()
  local activeSwaps = RG.activeSwaps()
  local activeRuleIds = {}
  for _, sw in pairs(activeSwaps) do
    if sw.ruleId then activeRuleIds[sw.ruleId] = true end
  end

  if d.enabled then
    D.autoBtn.text:SetText("Auto ON")
    paintChip(D.autoBtn, STYLE.emFill, STYLE.emEdge, STYLE.emText)
  else
    D.autoBtn.text:SetText("Auto OFF")
    paintChip(D.autoBtn, STYLE.offFill, STYLE.offEdge, C.INK.quiet)
  end

  local locTitle = loc.zone ~= "" and loc.zone or "Unknown zone"
  if loc.subZone ~= "" and loc.subZone ~= loc.zone then
    locTitle = locTitle .. " \194\183 " .. loc.subZone
  end
  D.locBox.zone:SetText(locTitle)
  D.locBox.biomes:SetText(loc.biomeSummary)

  local y = -2
  local rules = d.rules
  for i, rule in ipairs(rules) do
    local row = ensureRuleRow(D, i)
    row.ruleId = rule.id
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", D.list, "TOPLEFT", 4, y)
    local isAct = activeRuleIds[rule.id] and true or false
    local bg = isAct and STYLE.cardActFill or STYLE.cardFill
    local ed = isAct and STYLE.emEdge or STYLE.cardEdge
    row.bg:SetVertexColor(bg[1], bg[2], bg[3], bg[4])
    for _, e in ipairs(row.edges) do e:SetVertexColor(ed[1], ed[2], ed[3], ed[4]) end
    row.icon:SetTexture(rule.icon or x.QUESTION_ICON)
    local qr, qg, qb = qualColor(rule.quality, bg)
    row.name:SetText(rule.name)
    if rule.enabled then
      row.name:SetTextColor(qr, qg, qb)
      row.onBtn.text:SetText("ON")
      paintChip(row.onBtn, STYLE.emFill, STYLE.emEdge, STYLE.emText)
    else
      row.name:SetTextColor(C.INK.quiet[1], C.INK.quiet[2], C.INK.quiet[3])
      row.onBtn.text:SetText("OFF")
      paintChip(row.onBtn, STYLE.offFill, STYLE.offEdge, C.INK.quiet)
    end
    local regTxt = RG.regionLabel(rule) .. (isAct and " \194\183 Active" or "")
    row.regionText:SetText(regTxt)
    if isAct then
      row.regionText:SetTextColor(STYLE.emText[1], STYLE.emText[2], STYLE.emText[3])
    else
      row.regionText:SetTextColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3])
    end
    row.slotBtn.text:SetText(RG.slotLabel(rule))
    paintChip(row.slotBtn, STYLE.offFill, STYLE.offEdge, C.INK.text)
    row.setsBtn.text:SetText(RG.setsLabel(rule))
    if mapEmpty(rule.sets) then
      paintChip(row.setsBtn, STYLE.offFill, STYLE.offEdge, C.INK.quiet)
    else
      paintChip(row.setsBtn, STYLE.goldFill, STYLE.goldEdge, C.INK.gold)
    end
    row.upBtn:SetShown(#rules > 1 and i > 1)
    row.dnBtn:SetShown(#rules > 1 and i < #rules)
    row:Show()
    y = y - 66
  end
  for i = #rules + 1, #D.ruleRows do D.ruleRows[i]:Hide() D.ruleRows[i].ruleId = nil end

  -- Unconfigured detected region-bonus items in bags
  local inv = RG.scanInventory(false)
  local unconf = {}
  for _, it in ipairs(inv.detected) do
    if not RG.ruleForItem(it.itemID) and not d.ignored[it.itemID] then
      unconf[#unconf + 1] = it
    end
  end
  if #unconf > 0 then
    y = y - 4
    D.detHead:ClearAllPoints()
    D.detHead:SetPoint("TOPLEFT", D.list, "TOPLEFT", 6, y)
    D.detHead:Show()
    y = y - 18
    for i, it in ipairs(unconf) do
      local row = ensureDetRow(D, i)
      row.data = it
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", D.list, "TOPLEFT", 4, y)
      row.icon:SetTexture(it.icon or x.QUESTION_ICON)
      local qr, qg, qb = qualColor(it.quality)
      row.name:SetText(it.name)
      row.name:SetTextColor(qr, qg, qb)
      row.sub:SetText(RG.regionLabel(it))
      row:Show()
      y = y - 46
    end
  else
    D.detHead:Hide()
  end
  for i = #unconf + 1, #D.detRows do D.detRows[i]:Hide() D.detRows[i].data = nil end

  if #rules == 0 and #unconf == 0 then
    D.empty:ClearAllPoints()
    D.empty:SetPoint("TOP", D.list, "TOP", 0, -18)
    D.empty:Show()
    y = -70
  else
    D.empty:Hide()
  end
  D.list.length = -y + 6
  D.clip.scrollTo(D.clip.offset or 0)
end

-- Hook into CharSheet & CharPanel lifecycle cleanly
C.sheetMakers = C.sheetMakers or {}
C.sheetMakers[#C.sheetMakers + 1] = function(s)
  C.makeRegionUI(s)
end

table.insert(C.hooks.refresh, function()
  pcall(C.paintRegionBadges)
  pcall(C.syncRegionButton)
  pcall(C.drawRegionDrawer)
end)

table.insert(C.hooks.hide, function()
  C.hideRegionLayers()
end)

if type(C.closeLayer) == "function" then
  local origClose = C.closeLayer
  C.closeLayer = function(...)
    if closePickers() then return true end
    local S = C.setsSheet
    if S and S.regionDrawer and S.regionDrawer:IsShown() then
      C.closeRegionDrawer()
      return true
    end
    return origClose(...)
  end
end

-- ------------------------------------------------------- slash command /ff region --
function RG.command(rest)
  local arg = norm(rest)
  if arg == "on" then
    RG.setEnabled(true)
    return "Region Gear: auto-swap ON (" .. tostring(RG.activeCount()) .. " active)."
  elseif arg == "off" then
    RG.setEnabled(false)
    return "Region Gear: auto-swap OFF (overridden slots reverted)."
  elseif arg == "open" then
    RG.openSettings()
    return nil
  elseif arg == "scan" then
    RG._toastDismissed = {}
    local inv = RG.scanInventory(true)
    RG.evaluate("slash-scan")
    return "Region Gear: scanned bags (" .. tostring(#inv.detected) .. " region items detected, "
      .. tostring(RG.activeCount()) .. " active)."
  elseif arg == "debug" or arg == "status" then
    local loc = RG.currentLocation()
    local d = RG.db()
    local ls = RG._lastSwap
    local lastTxt = ls and (ls.kind .. ":" .. tostring(ls.name or "?") .. "@" .. tostring(ls.reason or "?")) or "none"
    return "Region debug: on=" .. tostring(d.enabled)
      .. " pending=" .. tostring(RG.pending == true)
      .. " zone=" .. (loc.zone ~= "" and loc.zone or "?")
      .. " target=" .. tostring(RG._targetCreature or "none")
      .. " active=" .. tostring(RG.activeCount())
      .. " lastSwap=" .. lastTxt
  elseif arg == "unignore" then
    RG.db().ignored = {}
    RG._toastDismissed = {}
    RG.evaluate("unignore")
    return "Region Gear: cleared ignored items."
  elseif arg == "banner" or arg:sub(1, 7) == "banner " then
    local which = norm(arg:sub(8))
    if which == "set" then
      local cur = type(C.activeSet) == "function" and C.activeSet() or nil
      if not cur and type(C.equipmentSets) == "function" then
        local list = C.equipmentSets()
        cur = list and list[1] or nil
      end
      RG.showSetBanner({
        id = cur and cur.id or nil,
        name = (cur and cur.name) or "Frost",
        icon = (cur and cur.icon) or "Interface\\Icons\\INV_Staff_13",
        reason = "equip",
        force = true,
      })
      return "Region Gear: previewing Gear Set banner."
    elseif which == "revert" or which == "restore" then
      local worn = wornItem(14) or wornItem(13)
      local m = worn and worn > 0 and itemMeta(worn) or nil
      RG.showBanner({
        kind = "revert",
        items = { {
          name = (m and m.name) or "Blackhand's Breadth",
          quality = (m and m.quality) or 3,
          icon = (m and m.icon) or "Interface\\Icons\\INV_Misc_ArmorKit_09",
        } },
      })
      return "Region Gear: previewing Base Gear Restored banner."
    end
    local loc = RG.currentLocation()
    local key, label
    if which == "" then
      if loc.water then
        key, label = "water", "Water"
      else
        for _, b in ipairs(RG.BIOMES) do
          if loc.biomes[b.key] then key, label = b.key, b.short break end
        end
        if not key then key, label = "volcanic", "Volcanic" end
      end
    elseif which == "water" then
      key, label = "water", "Water"
    elseif which == "zone" then
      key, label = "zone", (loc.zone ~= "" and loc.zone or "Blackrock Depths")
    elseif BIOME_BY_KEY[which] then
      key, label = which, BIOME_BY_KEY[which].short
    else
      for _, b in ipairs(RG.BIOMES) do
        if b.short:lower() == which or b.label:lower():find(which, 1, true) then
          key, label = b.key, b.short
          break
        end
      end
      if not key then key, label = "volcanic", "Volcanic" end
    end
    local sampleName, sampleQual, sampleIcon = label .. " Talisman", 3, "Interface\\Icons\\INV_Jewelry_Talisman_07"
    for _, r in ipairs(RG.db().rules) do
      if (key == "water" and r.water) or (type(r.biomes) == "table" and r.biomes[key]) then
        local m = itemMeta(r.itemID)
        sampleName = (m and m.name) or r.name or sampleName
        sampleQual = (m and m.quality) or r.quality or sampleQual
        sampleIcon = (m and m.icon) or r.icon or sampleIcon
        break
      end
    end
    RG.showBanner({
      kind = "equip",
      items = { {
        name = sampleName,
        quality = sampleQual,
        icon = sampleIcon,
        regionLabel = label,
        regionKey = key,
      } },
    })
    return "Region Gear: previewing " .. label .. " banner."
  end
  local loc = RG.currentLocation()
  local d = RG.db()
  return "Region Gear (" .. (d.enabled and "ON" or "OFF") .. "): "
    .. (loc.zone ~= "" and loc.zone or "Unknown") .. " [" .. loc.biomeSummary .. "] \194\183 "
    .. tostring(#d.rules) .. " rules, " .. tostring(RG.activeCount()) .. " active. "
    .. "Use /ff region open | on | off | scan | unignore | banner."
end

if type(SlashCmdList) == "table" and type(SlashCmdList["FANTASYFORCE"]) == "function" then
  local prevSlash = SlashCmdList["FANTASYFORCE"]
  SlashCmdList["FANTASYFORCE"] = function(msg)
    local typed = trim(msg)
    local low = typed:lower()
    if low == "region" or low:sub(1, 7) == "region " then
      local out = RG.command(typed:sub(8))
      if out then ns.print(out) end
      return
    end
    return prevSlash(msg)
  end
end

-- ------------------------------------------------------- event watcher --
RG.watch = x.newFrame("Frame", nil, UIParent)
if RG.watch then
  for _, ev in ipairs({
    "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD",
    "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
    "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED",
    "PLAYERBANKSLOTS_CHANGED", "BANKFRAME_OPENED",
    "MIRROR_TIMER_START", "MIRROR_TIMER_STOP",
    "PLAYER_TARGET_CHANGED", "PLAYER_UPDATE_RESTING",
    "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED",
    "PLAYER_REGEN_DISABLED",
  }) do
    pcall(RG.watch.RegisterEvent, RG.watch, ev)
  end
  RG.watch:SetScript("OnEvent", function(_, ev, arg1)
    if ev == "ADDON_LOADED" then
      if not RG._baganatorRegistered and (arg1 == "Baganator" or (_G and _G.Baganator)) then
        pcall(RG.registerBaganator)
      end
      return
    end
    if ev == "PLAYER_REGEN_DISABLED" then
      RG.hideToast()
      return
    end
    if ev == "PLAYER_CONTROL_LOST" then
      if inFlightNow() then
        RG._targetCreature, RG._targetZone = nil, nil
        RG.pending = true
        RG.hideToast()
      end
      return
    end
    if ev == "PLAYER_CONTROL_GAINED" then
      pcall(RG.evaluate, "flight-land")
      if ns.after then
        ns.after(0.4, function() pcall(RG.evaluate, "flight-land") end)
      end
      return
    end
    if ev == "PLAYERBANKSLOTS_CHANGED" or ev == "BANKFRAME_OPENED" then
      pcall(RG.refreshBagIcons)
      if ev == "BANKFRAME_OPENED" and ns.after then
        ns.after(0.05, function() pcall(RG.refreshBagIcons) end)
      end
      return
    end
    if ev == "BAG_UPDATE_DELAYED" or ev == "PLAYER_EQUIPMENT_CHANGED" then
      RG._bagRev = RG._bagRev + 1
      if ev == "PLAYER_EQUIPMENT_CHANGED" then
        local d = RG.db()
        for slot, sw in pairs(d.swap) do
          local s = tonumber(slot)
          if s and type(sw) == "table" and sw.at and wornItem(s) == sw.putId then
            sw.at = nil
          end
        end
      end
      if not RG._swapping then
        pcall(C.paintRegionBadges)
        pcall(C.syncRegionButton)
        pcall(C.drawRegionDrawer)
        pcall(RG.refreshBagIcons)
      end
      return
    end
    if ev == "PLAYER_TARGET_CHANGED" then
      if inCombatNow() or (type(C.swapBlock) == "function" and C.swapBlock() ~= nil) then
        return
      end
      pcall(RG.evaluate, ev)
      return
    end
    if ev == "PLAYER_LOGIN" then
      RG.db()
      pcall(RG.registerBaganator)
      pcall(RG.hookBagFrames)
      pcall(RG.refreshBagIcons)
      return
    end
    if ev == "PLAYER_ENTERING_WORLD" then
      RG._bagRev = RG._bagRev + 1
      RG._targetCreature, RG._targetZone = nil, nil
      pcall(RG.refreshBagIcons)
      if ns.after then
        ns.after(0.8, function() pcall(RG.evaluate, "world-enter") end)
      else
        pcall(RG.evaluate, "world-enter")
      end
      return
    end
    if ev == "ZONE_CHANGED_NEW_AREA" or ev == "ZONE_CHANGED" then
      RG._targetCreature, RG._targetZone = nil, nil
    end
    pcall(RG.evaluate, ev)
  end)
end
