-- FantasyForce Deep Sub-Zone & Dungeon Wing Flair (RpSubZoneLines.lua): classifies the character's live sub-zone /
-- minimap zone into 35 iconic Classic dungeon wings, raid quarters, and capital city districts, plus dynamic {subzone}
-- landmark flair for unlisted named areas. Supplies 1,120 unique hand-crafted lines across 7 RP voices x 4 situation
-- groups (social, cheer, ease, battle; untargeted /rp lore draws from battle).
-- Plain Lua 5.1 with zero WoW API calls so it can be audited and tested outside the game.

local _, ns = ...
local SZ = (type(ns) == "table" and ns.RpSubZoneLines) or {}
if type(ns) == "table" then ns.RpSubZoneLines = SZ end

local type, pairs, ipairs, tostring = type, pairs, ipairs, tostring
local strlower = string.lower

SZ.SUBZONES = {
  "strat_live", "strat_ud", "strat_slaughter",
  "scholo_reliquary", "scholo_study",
  "sm_graveyard", "sm_library", "sm_armory", "sm_cathedral",
  "brd_guzzler", "brd_arena", "brd_lyceum",
  "ubrs_rookery", "ubrs_stadium",
  "dm_east", "dm_west", "dm_north",
  "naxx_arachnid", "naxx_plague", "naxx_military", "naxx_construct", "naxx_frostwyrm",
  "mc_depths", "bwl_labs", "zg_altar", "dm_cove", "mara_falls",
  "org_strength", "org_cleft", "org_spirits", "uc_apothecarium", "tb_rises",
  "sw_districts", "if_forge", "darn_temple",
  -- district splits (M-3): one key per landmark so lines never name the wrong district
  "sw_trade", "sw_cathedral", "sw_mage", "sw_oldtown", "sw_dwarven", "sw_park", "sw_keep", "sw_harbor",
  "tb_hunter", "tb_spirit", "tb_elder",
  "uc_trade", "uc_royal", "uc_war", "uc_magic", "uc_rogues",
  "if_commons", "if_tinker", "if_mystic", "if_explorers", "if_arms",
  "darn_warrior", "darn_craft", "darn_enclave",
  "org_honor", "org_wisdom",
  -- starting areas and formerly unclassified sub-zones
  "dunmorogh_coldridge", "elwynn_northshire", "teldrassil_shadowglen", "tirisfal_deathknell",
  "mulgore_narache", "durotar_trials",
  "dustwallow_brackenwall", "azshara_valormok", "moonglade_nighthaven",
}
SZ.GROUPS = { "social", "cheer", "ease", "battle" }

local function trimStr(s)
  if type(s) ~= "string" then return "" end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function cleanStr(s)
  if type(s) ~= "string" then return "" end
  return strlower(trimStr(s))
end

local function hasAny(s, terms)
  if s == "" then return false end
  for _, term in ipairs(terms) do
    if s:find(term, 1, true) then return true end
  end
  return false
end

local function exactOrHas(s, terms)
  if s == "" then return false end
  for _, term in ipairs(terms) do
    if s == term or s:find(term, 1, true) then return true end
  end
  return false
end

-- Pass 1: zone-scoped rules (disambiguates subzone names shared across instances or cities, e.g. Athenaeum, Hall of Arms).
local SCOPED_RULES = {
  { key = "strat_live", zones = { "stratholme" }, terms = { "hall of arms", "crimson throne" } },
  { key = "strat_ud", zones = { "stratholme" }, terms = { "the gauntlet", "gauntlet", "the hoard", "plaguewood", "festering gate" } },
  { key = "strat_slaughter", zones = { "stratholme" }, terms = { "barony" } },
  { key = "scholo_reliquary", zones = { "scholomance" }, terms = { "reliquary", "the porch" } },
  { key = "sm_graveyard", zones = { "scarlet monastery" }, terms = { "graveyard", "torture chamber", "chamber of atonement" } },
  { key = "sm_library", zones = { "scarlet monastery" }, terms = { "athenaeum", "library" } },
  { key = "sm_armory", zones = { "scarlet monastery" }, terms = { "armory", "training grounds" } },
  { key = "sm_cathedral", zones = { "scarlet monastery" }, terms = { "cathedral", "crusader's chapel", "crusaders chapel" } },
  { key = "brd_lyceum", zones = { "blackrock depths", "blackrock" }, terms = { "the vault", "high seat", "domicile", "east garrison", "west garrison", "mold foundry", "manufactory", "shrine of thaurissan", "hall of the seven", "summoner's tomb" } },
  { key = "ubrs_stadium", zones = { "blackrock spire" }, terms = { "the furnace", "dragonspire hall", "hall of blackhand", "spire throne", "tazz'alor", "skitterweb tunnels", "halycon's lair" } },
  -- (the zone is only ever "Dire Maul": its wings are told apart by their rooms)
  { key = "dm_east", zones = { "dire maul" }, terms = { "warpwood quarter", "conservatory", "eldreth row", "hidden reach" } },
  { key = "dm_west", zones = { "dire maul" }, terms = { "capital gardens", "prison of immol'thar", "prison of immolthar", "court of the highborne",
    "athenaeum", "highborne court" } },
  { key = "dm_north", zones = { "dire maul" }, terms = { "gordok commons", "gordok's seat", "gordoks seat", "halls of destruction" } },
  { key = "naxx_military", zones = { "naxxramas" }, terms = { "hall of death" } },
  { key = "mc_depths", zones = { "molten core" }, terms = { "ragnaros' lair", "ragnaros lair", "the molten core depths" } },
  { key = "zg_altar", zones = { "zul'gurub", "zulgurub" }, terms = { "pagle's pointe", "coil of the blood god", "shrine of bethekk" } },
  { key = "dm_cove", zones = { "deadmines" }, terms = { "goblin foundry", "mast room" } },
  { key = "uc_trade", zones = { "undercity" }, terms = { "trade quarter" } },
  { key = "uc_rogues", zones = { "undercity" }, terms = { "rogues' quarter", "rogues quarter" } },
  { key = "tb_rises", zones = { "thunder bluff" }, terms = { "high rise" } },
  { key = "sw_keep", zones = { "stormwind" }, terms = { "stormwind keep", "royal gallery", "throne room", "petitioners' chamber", "petitioners chamber" } },
  { key = "sw_harbor", zones = { "stormwind" }, terms = { "stormwind harbor", "harbor" } },
  { key = "sw_park", zones = { "stormwind" }, terms = { "the park" } },
  { key = "sw_cathedral", zones = { "stormwind" }, terms = { "cathedral square", "cathedral of light" } },
  { key = "sw_mage", zones = { "stormwind" }, terms = { "mage quarter", "wizard's sanctum", "wizards sanctum" } },
  { key = "sw_oldtown", zones = { "stormwind" }, terms = { "old town", "si:7", "command center" } },
  { key = "sw_dwarven", zones = { "stormwind" }, terms = { "dwarven district" } },
  { key = "sw_trade", zones = { "stormwind" }, terms = { "trade district" } },
  { key = "if_arms", zones = { "ironforge" }, terms = { "hall of arms", "military ward" } }, -- (not the High Seat: these lines name the ward)
  { key = "if_commons", zones = { "ironforge" }, terms = { "the commons" } },
  { key = "darn_temple", zones = { "darnassus" }, terms = { "temple gardens" } },
  { key = "darn_warrior", zones = { "darnassus" }, terms = { "warrior's terrace", "warriors terrace" } },
}

-- Parent zone(s) per key (substring match on the lowercased current zone). Pass 2 only trusts a distinctive name when
-- the current zone agrees with its key's parent, so stale minimap text can never pull Stratholme lines into Thunder
-- Bluff. Keys with no entry (and an unknown/empty zone) keep the old name-only behaviour.
local PARENT_ZONES = {
  strat_live = { "stratholme" }, strat_ud = { "stratholme" }, strat_slaughter = { "stratholme" },
  scholo_reliquary = { "scholomance" }, scholo_study = { "scholomance" },
  sm_graveyard = { "scarlet monastery" }, sm_library = { "scarlet monastery" },
  sm_armory = { "scarlet monastery" }, sm_cathedral = { "scarlet monastery" },
  brd_guzzler = { "blackrock depths", "blackrock" }, brd_arena = { "blackrock depths", "blackrock" },
  brd_lyceum = { "blackrock depths", "blackrock" },
  ubrs_rookery = { "blackrock spire", "blackrock" }, ubrs_stadium = { "blackrock spire", "blackrock" },
  dm_east = { "dire maul" }, dm_west = { "dire maul" }, dm_north = { "dire maul" },
  naxx_arachnid = { "naxxramas" }, naxx_plague = { "naxxramas" }, naxx_military = { "naxxramas" },
  naxx_construct = { "naxxramas" }, naxx_frostwyrm = { "naxxramas" },
  mc_depths = { "molten core" }, bwl_labs = { "blackwing lair" },
  zg_altar = { "zul'gurub", "zulgurub", "zul gurub" },
  dm_cove = { "deadmines" }, mara_falls = { "maraudon" },
  org_strength = { "orgrimmar" }, org_honor = { "orgrimmar" }, org_cleft = { "orgrimmar" }, org_spirits = { "orgrimmar" }, org_wisdom = { "orgrimmar" },
  uc_apothecarium = { "undercity" }, uc_trade = { "undercity" }, uc_royal = { "undercity" },
  uc_war = { "undercity" }, uc_magic = { "undercity" }, uc_rogues = { "undercity" },
  tb_rises = { "thunder bluff" }, tb_hunter = { "thunder bluff" }, tb_spirit = { "thunder bluff" },
  tb_elder = { "thunder bluff" },
  sw_districts = { "stormwind" },
  sw_trade = { "stormwind" }, sw_cathedral = { "stormwind" }, sw_mage = { "stormwind" },
  sw_oldtown = { "stormwind" }, sw_dwarven = { "stormwind" }, sw_park = { "stormwind" },
  sw_keep = { "stormwind" }, sw_harbor = { "stormwind" },
  if_forge = { "ironforge" }, if_commons = { "ironforge" }, if_tinker = { "ironforge" },
  if_mystic = { "ironforge" }, if_explorers = { "ironforge" }, if_arms = { "ironforge" },
  darn_temple = { "darnassus" }, darn_warrior = { "darnassus" }, darn_craft = { "darnassus" },
  darn_enclave = { "darnassus" },
  dunmorogh_coldridge = { "dun morogh" }, elwynn_northshire = { "elwynn" },
  teldrassil_shadowglen = { "teldrassil" }, tirisfal_deathknell = { "tirisfal" },
  mulgore_narache = { "mulgore" }, durotar_trials = { "durotar" },
  dustwallow_brackenwall = { "dustwallow" }, azshara_valormok = { "azshara" },
  moonglade_nighthaven = { "moonglade" },
}
SZ.PARENT_ZONES = PARENT_ZONES

-- True when no zone is known, the key has no recorded parent, or the zone matches one of the key's parents.
local function zoneAgrees(zone, key)
  if zone == "" then return true end
  local parents = PARENT_ZONES[key]
  if type(parents) ~= "table" then return true end
  return hasAny(zone, parents)
end

-- Same check for an extension entry's own parentZones list (nil list = no constraint).
local function zoneAgreesList(zone, parents)
  if zone == "" or type(parents) ~= "table" or #parents == 0 then return true end
  return hasAny(zone, parents)
end

-- Pass 2: globally distinctive sub-zone / wing / district names (matched against subZone and minimapZone).
local UNSCOPED_RULES = {
  { key = "strat_slaughter", terms = { "slaughter square", "slaughter house", "slaughterhouse" } },
  { key = "strat_live", terms = { "crusaders' square", "crusaders square", "scarlet bastion", "king's square", "kings square", "market row" } },
  { key = "strat_ud", terms = { "festival lane", "elders' square", "elders square", "service entrance" } },
  { key = "scholo_reliquary", terms = { "the reliquary", "viewing room", "chamber of summoning", "barov family vault" } },
  { key = "scholo_study", terms = { "headmaster's study", "headmasters study", "hall of secrets", "hall of the damned", "vault of the ravenian", "the ossuary", "great ossuary", "butcher's sanctum" } },
  { key = "sm_graveyard", terms = { "forlorn cloister", "honor's tomb", "honors tomb" } },
  { key = "sm_library", terms = { "gallery of treasures", "huntsman's cloister", "huntsmans cloister" } },
  { key = "sm_armory", terms = { "hall of champions", "crusader's armory", "crusaders armory" } },
  { key = "sm_cathedral", terms = { "chapel gardens", "scarlet cathedral", "monastery courtyard" } },
  { key = "brd_guzzler", terms = { "grim guzzler" } },
  { key = "brd_arena", terms = { "ring of law" } },
  { key = "brd_lyceum", terms = { "the lyceum", "lyceum", "imperial seat", "throne of the emperor", "hall of crafting", "shadowforge city", "detention block", "black vault" } },
  { key = "ubrs_rookery", terms = { "the rookery", "rookery", "hall of binding", "father flame" } },
  { key = "ubrs_stadium", terms = { "blackhand's stadium", "blackhands stadium", "hall of ascension", "drakkisath's throne", "drakkisaths throne", "hordemar city" } },
  { key = "dm_east", terms = { "warpwood quarter", "shrine of eldretharr" } },
  { key = "dm_west", terms = { "capital gardens", "court of the highborne", "prison of immol'thar", "prison of immolthar" } },
  { key = "dm_north", terms = { "gordok commons", "gordok's seat", "gordoks seat", "broken commons", "hall of the gordok" } },
  { key = "naxx_arachnid", terms = { "arachnid quarter" } },
  { key = "naxx_plague", terms = { "plague quarter" } },
  { key = "naxx_military", terms = { "military quarter" } },
  { key = "naxx_construct", terms = { "construct quarter" } },
  { key = "naxx_frostwyrm", terms = { "frostwyrm lair", "sapphiron's lair", "sapphirons lair", "kel'thuzad chamber", "kelthuzad chamber", "kel'thuzad's chamber" } },
  { key = "mc_depths", terms = { "ragnaros' lair", "ragnaros's lair", "ragnaros lair", "firelord's throne", "firelords throne" } },
  { key = "bwl_labs", terms = { "crimson laboratories", "halls of strife", "dragonmaw garrison", "nefarian's lair", "nefarians lair", "shadow wing lair" } },
  { key = "zg_altar", terms = { "altar of the blood god", "edge of madness", "temple of bethekk" } },
  { key = "dm_cove", terms = { "ironclad cove" } },
  { key = "mara_falls", terms = { "earth song falls", "poison falls", "zaetar's grave", "zaetars grave", "foulspore cavern", "wicked grotto", "singing pools" } },
  { key = "org_strength", terms = { "valley of strength" } },
  { key = "org_honor", terms = { "valley of honor" } },
  { key = "org_cleft", terms = { "cleft of shadow" } },
  { key = "org_spirits", terms = { "valley of spirits" } },
  { key = "org_wisdom", terms = { "valley of wisdom", "grommash hold" } },
  { key = "uc_apothecarium", terms = { "apothecarium" } },
  { key = "uc_trade", terms = { "trade quarter" } },
  { key = "uc_royal", terms = { "royal quarter" } },
  { key = "uc_war", terms = { "war quarter" } },
  { key = "uc_magic", terms = { "magic quarter" } },
  { key = "uc_rogues", terms = { "rogues' quarter", "rogues quarter" } },
  { key = "tb_spirit", terms = { "spirit rise" } },
  { key = "tb_elder", terms = { "elder rise" } },
  { key = "tb_hunter", terms = { "hunter rise" } },
  { key = "sw_keep", terms = { "stormwind keep" } },
  { key = "sw_harbor", terms = { "stormwind harbor" } },
  { key = "sw_cathedral", terms = { "cathedral square" } },
  { key = "sw_mage", terms = { "mage quarter" } },
  { key = "sw_oldtown", terms = { "old town" } },
  { key = "sw_dwarven", terms = { "dwarven district" } },
  { key = "sw_trade", terms = { "trade district" } },
  { key = "if_forge", terms = { "great forge" } },
  { key = "if_explorers", terms = { "hall of explorers" } },
  { key = "if_mystic", terms = { "mystic ward" } },
  { key = "if_tinker", terms = { "tinker town" } },
  { key = "darn_temple", terms = { "temple of the moon" } },
  { key = "darn_enclave", terms = { "cenarion enclave" } },
  { key = "darn_craft", terms = { "craftsmen's terrace", "craftsmens terrace" } },
  -- starting areas and formerly unclassified sub-zones (own keys instead of the parent homeland fallback)
  { key = "dunmorogh_coldridge", terms = { "coldridge valley", "coldridge pass", "anvilmar" } },
  { key = "elwynn_northshire", terms = { "northshire" } },
  { key = "teldrassil_shadowglen", terms = { "shadowglen" } },
  { key = "tirisfal_deathknell", terms = { "deathknell" } },
  { key = "mulgore_narache", terms = { "camp narache" } },
  { key = "durotar_trials", terms = { "valley of trials" } },
  { key = "dustwallow_brackenwall", terms = { "brackenwall" } },
  { key = "azshara_valormok", terms = { "valormok" } },
  { key = "moonglade_nighthaven", terms = { "nighthaven" } },
}

-- Pass 3: explicit wing-qualified zone titles (if a server names the zone itself by wing).
local ZONE_WING_RULES = {
  { key = "sm_graveyard", terms = { "scarlet monastery graveyard", "scarlet monastery - graveyard" } },
  { key = "sm_library", terms = { "scarlet monastery library", "scarlet monastery - library" } },
  { key = "sm_armory", terms = { "scarlet monastery armory", "scarlet monastery - armory" } },
  { key = "sm_cathedral", terms = { "scarlet monastery cathedral", "scarlet monastery - cathedral" } },
  { key = "dm_east", terms = { "dire maul east", "dire maul - east" } },
  { key = "dm_west", terms = { "dire maul west", "dire maul - west" } },
  { key = "dm_north", terms = { "dire maul north", "dire maul - north" } },
  { key = "sw_districts", terms = { "stormwind" }, zoneFallback = true },
}

-- Classifies live location info ({ zone, subZone, minimapZone }) into one of 35 iconic sub-zone keys, or nil.
function SZ.classify(info)
  local zone, subZone, mini = "", "", ""
  if type(info) == "string" then
    subZone = cleanStr(info)
  elseif type(info) == "table" then
    zone = cleanStr(info.zone)
    subZone = cleanStr(info.subZone)
    mini = cleanStr(info.minimapZone)
  else
    return nil
  end

  -- Pass 1: zone-scoped sub-zone matching (handles shared names cleanly)
  if zone ~= "" and (subZone ~= "" or mini ~= "") then
    for _, rule in ipairs(SCOPED_RULES) do
      if hasAny(zone, rule.zones) and (exactOrHas(subZone, rule.terms) or exactOrHas(mini, rule.terms)) then
        return rule.key
      end
    end
  end

  -- Pass 2: globally distinctive sub-zones & districts
  if subZone ~= "" or mini ~= "" then
    for _, rule in ipairs(UNSCOPED_RULES) do
      if (exactOrHas(subZone, rule.terms) or exactOrHas(mini, rule.terms))
        and zoneAgrees(zone, rule.key) and zoneAgreesList(zone, rule.parents) then
        return rule.key
      end
    end
  end

  -- Pass 3: explicit wing-qualified zone names
  if zone ~= "" then
    for _, rule in ipairs(ZONE_WING_RULES) do
      if hasAny(zone, rule.terms) and (not rule.zoneFallback or subZone == "" or subZone == zone) then
        return rule.key
      end
    end
  end

  return nil
end

-- Returns the properly-cased local sub-zone / landmark name when non-empty and distinct from the parent zone, else nil.
function SZ.subZoneName(info)
  if type(info) == "string" then
    local s = trimStr(info)
    return s ~= "" and s or nil
  end
  if type(info) ~= "table" then return nil end
  local cand = trimStr(info.subZone)
  if cand == "" then cand = trimStr(info.minimapZone) end
  if cand == "" then return nil end
  local zone = cleanStr(info.zone)
  if zone ~= "" and strlower(cand) == zone then return nil end
  return cand
end

-- What each wing of Dire Maul has for itself. In one wing, a line about the whole place that names another wing's is
-- out of place: SZ.namesOtherWing(line, the wing's key). Smart Context and Setting both ask it.
SZ.WING_NAMES = {
  dm_east = { "alzzin", "pusillin", "zevrim", "lethtendris", "hydrospawn", "satyr", "conservatory" },
  dm_west = { "immol'thar", "tortheldrin", "pylon", "tendris", "eye spawn", "eye patrol" },
  dm_north = { "gordok", "ogre", "cho'rush", "mol'dar", "fengus", "slip'kik", "thimblejack", "tribute" },
}
function SZ.namesOtherWing(line, subKey)
  if type(subKey) ~= "string" or not SZ.WING_NAMES[subKey] then return false end
  local text = type(line) == "table" and (line.text or line[2]) or line
  if type(text) ~= "string" then return false end
  local low = strlower(text)
  if low:find("east, west", 1, true) then return true end
  for wing, names in pairs(SZ.WING_NAMES) do
    if wing ~= subKey and hasAny(low, names) then return true end
  end
  return false
end

-- Registers an extension sub-zone, dungeon, raid, or open-world sub-region into SZ's classifiers and SZ.LINES.
-- entry = { key = "fw_...", scoped = { { zones = {...}, terms = {...} } }, terms = {...}, zones = {...} }
function SZ.registerSubZone(entry, lines)
  if type(entry) ~= "table" or type(entry.key) ~= "string" or entry.key == "" then return false end
  local key = entry.key
  local exists = false
  for _, k in ipairs(SZ.SUBZONES) do
    if k == key then exists = true break end
  end
  if not exists then
    SZ.SUBZONES[#SZ.SUBZONES + 1] = key
  end
  if type(entry.scoped) == "table" then
    for _, r in ipairs(entry.scoped) do
      if type(r) == "table" and type(r.zones) == "table" and type(r.terms) == "table" then
        SCOPED_RULES[#SCOPED_RULES + 1] = { key = key, zones = r.zones, terms = r.terms }
      end
    end
  end
  if type(entry.terms) == "table" and #entry.terms > 0 then
    local parents = nil
    if type(entry.parentZones) == "table" then
      parents = {}
      for _, p in ipairs(entry.parentZones) do parents[#parents + 1] = cleanStr(p) end
    end
    UNSCOPED_RULES[#UNSCOPED_RULES + 1] = { key = key, terms = entry.terms, parents = parents }
  end
  if type(entry.zones) == "table" and #entry.zones > 0 then
    ZONE_WING_RULES[#ZONE_WING_RULES + 1] = { key = key, terms = entry.zones, zoneFallback = entry.zoneFallback == true }
  end
  if type(lines) == "table" then
    SZ.LINES[key] = lines
  end
  return true
end

SZ.LINES = {}

-- =================================================== 1. STRATHOLME (LIVE) ==
SZ.LINES.strat_live = {
  social = {
    honorable = {
      { "say", "Well met in Crusaders' Square, {pal}. Keep your shield raised against these Scarlet zealots.", "SALUTE" },
      { "emote", "salutes beneath the crimson banners of the Scarlet Bastion. \"Fanatics hold this side, yet our honor stands firmer.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Scarlet banners on every wall in Crusaders' Square - time to crash their crusade, {pal}!", "WAVE" },
      { "emote", "waves loudly down Market Row with a broad grin. \"The live side of Stratholme always starts with a proper brawl!\"", "WAVE" },
    },
    mystic = {
      { "say", "Madness wears bright crimson along King's Square, {pal}. Watch for hidden shadows behind the Bastion's zeal.", "NOD" },
      { "emote", "eyes the Scarlet pennants in Crusaders' Square and bows. \"Something far darker pulls these crusaders' strings.\"", "BOW" },
    },
    cunning = {
      { "say", "Welcome to the Scarlet side of Stratholme. Clear the patrols tight - those crusaders love calling friends.", "NOD" },
      { "emote", "glances down Market Row with a wry grin. \"Orbs in their pockets, fire in the streets - stay sharp.\"", "WAVE" },
    },
    grim = {
      { "say", "Scarlet Bastion ahead, {pal}. Fanatics swing harder than ghouls - stay awake.", "NOD" },
      { "emote", "nods sharply beneath the scarlet standards of Crusaders' Square. \"Watch the couriers and keep moving.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to the Scarlet side - all the burning roofs of Stratholme, plus extra righteous yelling!", "WAVE" },
      { "emote", "waves cheerfully beside the fountains of Crusaders' Square. \"Think the Scarlet Bastion serves refreshments?\"", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in Crusaders' Square, {pal}. May {spirits} spare us from the blind fury of the Scarlet Crusade.", "BOW" },
      { "emote", "bows gently beneath the torn crimson banners of Stratholme. \"Zeal without mercy breeds only ruin.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A steadfast heart outshines every crimson tabard in the Scarlet Bastion! Well done, {pal}!", "CHEER" },
      { "emote", "laughs clearly across Crusaders' Square. \"May Righteous Orbs fall freely to worthy hands!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to make every Scarlet archivist drop their books in the Bastion!", "LAUGH" },
      { "emote", "booms with laughter along Market Row. \"Those crusaders preach all day, and we still hit harder!\"", "CHEER" },
    },
    mystic = {
      { "say", "A bright omen in Crusaders' Square - may Righteous Orbs gleam in our packs before Balnazzar falls.", "CHUCKLE" },
      { "emote", "chuckles softly by the Scarlet Bastion gate. \"Even fanatics cannot snuff out clear fortune.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - every Righteous Orb on the live side pays for a week of flasks!", "CHUCKLE" },
      { "emote", "smirks along King's Square. \"Scarlet crusaders carry the best coin in all of Stratholme.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in Crusaders' Square - the Bastion's halls have none to spare.", "CHUCKLE" },
      { "emote", "cracks a terse grin by Market Row. \"Good luck beats a Scarlet patrol pull.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! Even Timmy the Cruel could not keep a straight face at that one in Crusaders' Square, {pal}!", "LAUGH" },
      { "emote", "chuckles brightly under the crimson arches of the Scarlet Bastion. \"Live side, best laughs!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness here in Crusaders' Square and guide our rolls toward bright orbs!", "CHEER" },
      { "emote", "smiles warmly beside the charred stones of Market Row. \"Kind mirth disarms even zealotry.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your footing in Crusaders' Square, {pal}. The Scarlet patrols press hard, yet our resolve holds.", "NOD" },
      { "emote", "offers a calm salute near the Scarlet Bastion archway. \"No fault taken - breathe and mend your line.\"", "NOD" },
    },
    boisterous = {
      { "say", "Shake it off, {pal}! Those Scarlet priests heal all day, so we can spare a moment to regroup!", "NOD" },
      { "emote", "claps a hand down along Market Row with a grin. \"Drink up - the Bastion is not running off!\"", "NOD" },
    },
    mystic = {
      { "say", "Let the clamor of Crusaders' Square settle, {pal}. Stillness sees through the Bastion's dread deception.", "NOD" },
      { "emote", "pauses beside a scorched pillar on King's Square. \"Gather focus; their fanatical haste is their flaw.\"", "BOW" },
    },
    cunning = {
      { "say", "Easy, {pal}. One stray Scarlet patrol in Market Row happens to everyone - reset and pull clean.", "CHUCKLE" },
      { "emote", "checks the corner toward the Scarlet Bastion and nods. \"All clear for a breather; patch up.\"", "NOD" },
    },
    grim = {
      { "say", "Dust off, {pal}. The Scarlet Bastion punishes sloppy pulls, not a calm pause.", "NOD" },
      { "emote", "gives a flat nod in the smoke of Crusaders' Square. \"Breathe now. Interrupts ready next room.\"", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Take a quick sip in Crusaders' Square before the crusaders start preaching again!", "NOD" },
      { "emote", "gives an easy thumbs-up near Market Row. \"All good - we have plenty of steam for the Bastion!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Rest a moment in Crusaders' Square, {pal}. May {spirits} grant us steady hands and gentle hearts.", "BOW" },
      { "emote", "folds hands calmly near the Scarlet Bastion steps. \"Peace to you - we walk through this together.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Advance into the Scarlet Bastion! Unmask the corruption festering behind their crimson banners!", "SALUTE" },
      { "emote", "raises steel across Crusaders' Square. \"Break the Scarlet blockade and expose their Grand Crusader!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Kick down the doors of the Scarlet Bastion! Show these red-cloaked zealots how {folk} brawl!", "ROAR" },
      { "emote", "bellows down Market Row with a fierce grin. \"Interrupt the battle mages and smash straight through!\"", "ROAR" },
    },
    mystic = {
      { "say", "A dreadlord's shadow lurks inside the Scarlet Bastion! Dispel their fervor and strike true!", "POINT" },
      { "emote", "traces an arcane ward along Crusaders' Square. \"Dathrohan's false light ends behind these doors.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Line-of-sight the Scarlet casters, burn the priests first, and strip the Bastion clean of Righteous Orbs!", "POINT" },
      { "emote", "signals down King's Square with a sharp grin. \"Watch the runners - do not let them pull the next pack.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Into the Scarlet Bastion. Lock down the healers, drop the zealots, clear the next room clean.", "ROAR" },
      { "emote", "stares down the crimson hall of the Bastion. \"No mercy for fanatics or dreadlords.\"", "NOD" },
    },
    jovial = {
      { "say", "Onward through Crusaders' Square, {pal}! Let us knock on the Scarlet Bastion and collect our orbs!", "CHEER" },
      { "emote", "grins boldly down Market Row. \"Time to see what Grand Crusader Dathrohan is really hiding!\"", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, march into the Scarlet Bastion and cleanse the demonic deceit wearing the Light's cloak!", "SALUTE" },
      { "emote", "lifts a resolute gaze toward the Bastion gates. \"May truth shatter every false crusade.\"", "NOD" },
    },
  },
}

-- ================================================= 2. STRATHOLME (UNDEAD) ==
SZ.LINES.strat_ud = {
  social = {
    honorable = {
      { "say", "Well met on the Undead side of Stratholme, {pal}. Watch the ziggurats along Festival Lane.", "SALUTE" },
      { "emote", "salutes past the rusted Service Entrance gate. \"Three ziggurats stand between us and Baron Rivendare.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Through the Service Entrance and straight into Scourge turf - now the bone-bashing begins, {pal}!", "WAVE" },
      { "emote", "waves cheerfully down Festival Lane. \"Mind the eye of Naxxramas overhead or we get extra dance partners!\"", "WAVE" },
    },
    mystic = {
      { "say", "Necromantic crystals pulse inside these ziggurats along Elders' Square, {pal}. Keep your senses keen.", "NOD" },
      { "emote", "inclines the head near the Service Entrance. \"Cold plague magic hangs thick over Festival Lane.\"", "BOW" },
    },
    cunning = {
      { "say", "Welcome to the back-door Baron run. Kill the Eyes of Naxxramas fast and skip the extra skellies.", "NOD" },
      { "emote", "eyes the narrow cobbles of Festival Lane with a quick nod. \"Watch for gargoyles circling overhead.\"", "WAVE" },
    },
    grim = {
      { "say", "Service Entrance behind us, Scourge ahead, {pal}. Keep your back off the side alleys.", "NOD" },
      { "emote", "gives a tight nod along Elders' Square. \"Drop the Eyes fast and clear the ziggurats.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing says fine sightseeing like the Service Entrance and three spooky ziggurats!", "WAVE" },
      { "emote", "waves warmly down Festival Lane. \"Stick close - those portcullis rat traps love stragglers!\"", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you on Festival Lane, {pal}. May {spirits} shield us as we quiet these dark ziggurats.", "BOW" },
      { "emote", "bows quietly beside Elders' Square. \"May the restless dead of this quarter find mercy at last.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Brave cheer breaks the gloom of Elders' Square! May victory crown our march to the Baron!", "CHEER" },
      { "emote", "laughs warmly beside a cleared Stratholme ziggurat. \"Even Scourge wards crumble before stout hearts!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every gargoyle right off Festival Lane's eaves, {pal}!", "LAUGH" },
      { "emote", "roars with mirth past the Service Entrance. \"Baron Rivendare's dead horse is practically ours already!\"", "CHEER" },
    },
    mystic = {
      { "say", "A bright spark of mirth along Festival Lane - may rare fortune attend us past the three ziggurats.", "CHUCKLE" },
      { "emote", "chuckles softly near Elders' Square. \"Even necropolis runes dim beside living wit.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep grinning, {pal} - with luck, tonight is the night the Baron's charger finally drops!", "CHUCKLE" },
      { "emote", "smirks beside the Service Entrance gate. \"Fast ziggurats, clean pulls, zero rat traps.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Laugh quick on Festival Lane - the Scourge never stay quiet for long.", "CHUCKLE" },
      { "emote", "allows a dry grin by Elders' Square. \"Take the luck; we still have three ziggurats to burn.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! That laugh echoed right past all three ziggurats on Festival Lane, {pal}!", "LAUGH" },
      { "emote", "grins wide near the Service Entrance. \"Best crew anyone could ask for on a Baron run!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless that bright laugh along Elders' Square - living joy weakens the Scourge's chill!", "CHEER" },
      { "emote", "smiles serenely down Festival Lane. \"Warm hearts mend the shadow over these streets.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your breath along Festival Lane, {pal}. The Scourge ambushes come swift, yet our line holds.", "NOD" },
      { "emote", "offers a reassuring nod by Elders' Square. \"Regroup cleanly - the ziggurats will wait.\"", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Everybody gets caught in a Stratholme gate trap once - shake it off and drink up!", "NOD" },
      { "emote", "claps a hand down near the Service Entrance. \"Catch a breath, then we smash the next ziggurat!\"", "NOD" },
    },
    mystic = {
      { "say", "Breathe easy on Elders' Square, {pal}. Calm minds sever the ziggurat wards far faster than haste.", "NOD" },
      { "emote", "pauses by a quiet stone wall on Festival Lane. \"Stillness restores what the plague air drains.\"", "BOW" },
    },
    cunning = {
      { "say", "All good, {pal}. Watch the gargoyle patrol path while we drink and Festival Lane stays smooth.", "CHUCKLE" },
      { "emote", "glances up at the roofline above Elders' Square and nods. \"Lane is clear - take five.\"", "NOD" },
    },
    grim = {
      { "say", "Patch up and breathe, {pal}. Rushing into a Scourge patrol on Festival Lane helps nobody.", "NOD" },
      { "emote", "gives a curt nod beside a dark ziggurat. \"Drink fast. Eyes on the gargoyles.\"", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather on Festival Lane beats pulling an extra crypt fiend!", "NOD" },
      { "emote", "gives a friendly grin near Elders' Square. \"No worries - we are cruising right along!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Be at ease on Festival Lane, {pal}. {Spirits} watch over us through every shadowed lane.", "BOW" },
      { "emote", "folds hands briefly near Elders' Square. \"Peace to your spirit - take the rest you need.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press down Festival Lane! Shatter every ziggurat crystal and open the path to Slaughter Square!", "SALUTE" },
      { "emote", "points steel down Elders' Square. \"Drop the Eyes of Naxxramas before they call the gargoyles!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Storm the ziggurats on Festival Lane! Crush the banshees and kick open the gate to the Baron!", "ROAR" },
      { "emote", "bellows down the Undead side of Stratholme. \"Burn down those floating eyes and roll on through!\"", "ROAR" },
    },
    mystic = {
      { "say", "Sever the dark conduits inside these three ziggurats! Only then will the Slaughter Gate unseal!", "POINT" },
      { "emote", "weaves a bright counter-ward along Elders' Square. \"Quiet the banshees and unravel their spells!\"", "SALUTE" },
    },
    cunning = {
      { "say", "Pop the Eyes of Naxxramas on sight, clear the acolytes inside each ziggurat, and keep the pace tight!", "POINT" },
      { "emote", "motions swiftly down Festival Lane. \"Three ziggurats down, one Baron to go - move clean!\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Eyes of Naxxramas first. Ziggurat acolytes next. Cut straight down Festival Lane.", "ROAR" },
      { "emote", "steps into the blue ziggurat glare on Elders' Square. \"Break the seals. Reach the Baron.\"", "NOD" },
    },
    jovial = {
      { "say", "Onward down Festival Lane, {pal}! Three ziggurats to clear and a shiny skeletal steed waiting ahead!", "CHEER" },
      { "emote", "grins fiercely under the eerie glow of Elders' Square. \"Let us pop those floating eyes!\"", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, push through Festival Lane and shatter the dark crystals binding these souls!", "SALUTE" },
      { "emote", "advances steadily toward the next ziggurat. \"May every broken seal bring peace to this ruin.\"", "NOD" },
    },
  },
}

-- ============================================== 3. STRATHOLME (SLAUGHTER) ==
SZ.LINES.strat_slaughter = {
  social = {
    honorable = {
      { "say", "We stand in Slaughter Square at last, {pal}. Steady ranks - Baron Rivendare's abominations hold this yard.", "SALUTE" },
      { "emote", "salutes before the iron doors of the Slaughter House. \"The final trial of Stratholme lies right before us.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Slaughter Square! Look at all those stitched-up abominations waddling around waiting for a beating, {pal}!", "WAVE" },
      { "emote", "waves cheerfully across the abomination yard of Slaughter Square. \"Big uglies first, then we knock on the Baron's door!\"", "WAVE" },
    },
    mystic = {
      { "say", "Slaughter Square reeks of stitched necromancy, {pal}. Once the abominations fall, Ramstein will answer.", "NOD" },
      { "emote", "studies the rune-carved Slaughter House doors and bows. \"Baron Rivendare waits just past that threshold.\"", "BOW" },
    },
    cunning = {
      { "say", "Welcome to Slaughter Square. Pull the abominations back to the gate one by one - never rush the middle.", "NOD" },
      { "emote", "eyes the lumbering venom belchers in Slaughter Square with a nod. \"Clean pulls here save ten minutes.\"", "WAVE" },
    },
    grim = {
      { "say", "Slaughter Square, {pal}. Bile spewers, Ramstein, then the Baron. Stay sharp till the end.", "NOD" },
      { "emote", "gives a cold nod at the Slaughter House entrance. \"Clear the yard. Finish Rivendare.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Slaughter Square - mind your boots, the bile spewers are messy neighbors!", "WAVE" },
      { "emote", "waves with a bright grin at the edge of Slaughter Square. \"Almost at the Baron's front porch!\"", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you at Slaughter Square, {pal}. May {spirits} lend us strength for this final dark courtyard.", "BOW" },
      { "emote", "bows solemnly before the Slaughter House gates. \"Soon we bring quiet to Baron Rivendare's cruelty.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "High spirits in Slaughter Square itself! Not even Rivendare's horde can dim our resolve, {pal}!", "CHEER" },
      { "emote", "laughs proudly as the Slaughter House doors loom ahead. \"Victory is within arm's reach!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to wake Ramstein the Gorger right out of the Slaughter House, {pal}!", "LAUGH" },
      { "emote", "booms with laughter across Slaughter Square. \"Drop the fat constructs and claim the Baron's mount!\"", "CHEER" },
    },
    mystic = {
      { "say", "A bright chime of cheer in Slaughter Square - may fortune smile when the Slaughter House doors swing wide.", "CHUCKLE" },
      { "emote", "chuckles quietly before Baron Rivendare's sanctum. \"The last omen turns in our favor.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Fingers crossed, {pal} - one Deathcharger's Reins from the Slaughter House makes every abomination worth it!", "CHUCKLE" },
      { "emote", "grins slyly across Slaughter Square. \"Clear Ramstein, loot the Baron, roll high.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the laugh in Slaughter Square - the Slaughter House gets loud the second that gate lifts.", "CHUCKLE" },
      { "emote", "cracks a rare smile facing the Slaughter House. \"One last push and this city is done.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! Even the abominations in Slaughter Square paused to hear that laugh, {pal}!", "LAUGH" },
      { "emote", "chuckles happily outside the Slaughter House. \"Come on, Rivendare - cough up the shiny loot!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our fellowship in Slaughter Square and crown our final stand with grace!", "CHEER" },
      { "emote", "smiles warmly at the threshold of the Slaughter House. \"Courage and joy carry us home.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady breath by the Slaughter Square gate, {pal}. Drink full before Ramstein charges out.", "NOD" },
      { "emote", "offers a calm salute inside Slaughter Square. \"No hurry - full strength for the Slaughter House.\"", "NOD" },
    },
    boisterous = {
      { "say", "Wipe the abomination goo off your boots, {pal}! Steady up before we flatten Ramstein!", "NOD" },
      { "emote", "stretches both arms wide in Slaughter Square with a grin. \"Drink up - the Baron can wait a minute!\"", "NOD" },
    },
    mystic = {
      { "say", "Gather your mana and calm in Slaughter Square, {pal}. Baron Rivendare's dark aura tests the weary.", "NOD" },
      { "emote", "breathes smoothly beside the Slaughter Square wall. \"Poise before the final threshold.\"", "BOW" },
    },
    cunning = {
      { "say", "All good, {pal}. Remember the wave of skeletons right after Ramstein falls - drink fast when you can.", "CHUCKLE" },
      { "emote", "glances at the Slaughter House doors and nods. \"Take five while the courtyard is quiet.\"", "NOD" },
    },
    grim = {
      { "say", "Top off health and mana in Slaughter Square, {pal}. No sloppy wipes at the finish line.", "NOD" },
      { "emote", "gives a curt nod outside the Slaughter House. \"Rest now. Baron's room locks behind us.\"", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Take a breather in Slaughter Square - nobody wants to meet Ramstein on an empty stomach!", "NOD" },
      { "emote", "gives an encouraging grin in Slaughter Square. \"All good - one more room to victory!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Rest easy a heartbeat in Slaughter Square, {pal}. {Spirits} steady our hands before the Baron's dark hall.", "BOW" },
      { "emote", "inclines the head gently near the Slaughter House. \"Peace and clarity for the final battle.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Clear Slaughter Square and storm the Slaughter House! Baron Rivendare answers for Stratholme today!", "SALUTE" },
      { "emote", "raises a weapon toward the Slaughter House doors. \"Stand firm against Ramstein and the death knight!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Smash every abomination in Slaughter Square and drag Baron Rivendare off that bone throne!", "ROAR" },
      { "emote", "roars across Slaughter Square. \"Bring out Ramstein - we are kicking down the Slaughter House!\"", "ROAR" },
    },
    mystic = {
      { "say", "Watch the mind-numbing waves in Slaughter Square! Purge the constructs and unmake Rivendare inside!", "POINT" },
      { "emote", "gathers focused power before the Slaughter House. \"Burn the black guards and break the Baron's pact!\"", "SALUTE" },
    },
    cunning = {
      { "say", "Pull the abominations clean to the archway, brace for Ramstein's stun, then rush the Slaughter House!", "POINT" },
      { "emote", "signals toward the Slaughter House with a sharp grin. \"Save cooldowns for Rivendare's healing skeletons!\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Drop the abominations. Kill Ramstein. Walk into the Slaughter House and put Rivendare down.", "ROAR" },
      { "emote", "steps forward across Slaughter Square. \"No backing out once the Slaughter House gates shut.\"", "NOD" },
    },
    jovial = {
      { "say", "Final push through Slaughter Square, {pal}! Let us flatten Ramstein and pay Baron Rivendare a visit!", "CHEER" },
      { "emote", "grins boldly at the Slaughter House doors. \"Time to see if the Baron left the horse keys out!\"", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our strike, cleanse Slaughter Square and end Baron Rivendare's reign of sorrow!", "SALUTE" },
      { "emote", "lifts a resolute chin before the Slaughter House. \"Light claims this courtyard at last.\"", "NOD" },
    },
  },
}

-- ============================================== 4. SCHOLOMANCE (RELIQUARY) ==
SZ.LINES.scholo_reliquary = {
  social = {
    honorable = {
      { "say", "Well met in the Reliquary of Scholomance, {pal}. Hold close along these upper balconies.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Into the Reliquary and the Viewing Room - look at all those dark cultists taking notes on us, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Forbidden ledgers and summoning circles crowd the Reliquary, {pal}. Step lightly past the Barov vaults.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Scholomance's Reliquary. Watch the ledges in the Viewing Room - falling down pulls half the school.", "NOD" },
    },
    grim = {
      { "say", "The Reliquary ahead, {pal}. Cultists, welps, and tight halls - keep pulls clean.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing like browsing the Viewing Room in Scholomance - worst classroom seats in Azeroth!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you within the Reliquary, {pal}. May {spirits} shield our minds from these dark teachings.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A clear laugh cuts right through the dusty dread of the Reliquary! Well met, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to interrupt every necromancer's lecture in the Viewing Room, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright spark inside the Barov Family Vault - may rare Dark Runes favor our search.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep smiling, {pal} - every Dark Rune in the Reliquary is pure gold in our pockets!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the grin in the Viewing Room - the lower crypts have no humor left.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the dusty skeletons in the Reliquary rattled at that joke, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness inside the Reliquary and keep our hearts untouched by shadow!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your footing in the Reliquary, {pal}. Scholomance's cramped halls punish haste, never care.", "NOD" },
    },
    boisterous = {
      { "say", "No harm done, {pal}! Take five in the Viewing Room - the class lecture can wait!", "NOD" },
    },
    mystic = {
      { "say", "Gather calm beside the Reliquary arches, {pal}. Clear focus unravels every Barov hex.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Grab a drink back from the Viewing Room balcony so nobody pulls the floor below.", "CHUCKLE" },
    },
    grim = {
      { "say", "Breathe and mend in the Reliquary, {pal}. Save the nerves for the necromancers.", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Quick recess in the Viewing Room before we flunk the rest of these cultists!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in the Reliquary, {pal}. {Spirits} grant us patience in these shadowed vaults.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Advance through the Reliquary! Break the Chamber of Summoning and silence the Cult of the Damned!", "SALUTE" },
    },
    boisterous = {
      { "say", "Crash the Viewing Room! Show Vectus and every cultist in the Reliquary how {folk} grade a test!", "ROAR" },
    },
    mystic = {
      { "say", "Disrupt the dark wards in the Chamber of Summoning! Lock down the necromancers before they raise the dead!", "POINT" },
    },
    cunning = {
      { "say", "Pull the Viewing Room packs back around the corner, kick the shadow bolts, and claim the Dark Runes!", "POINT" },
    },
    grim = {
      { "say", "Clear the Reliquary. Silence the casters, drop the constructs, press down toward the study.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Viewing Room, {pal}! Time to hand these dark acolytes a failing grade!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, sweep through the Reliquary and free the Barov vaults from necromancy!", "SALUTE" },
    },
  },
}

-- ================================================== 5. SCHOLOMANCE (STUDY) ==
SZ.LINES.scholo_study = {
  social = {
    honorable = {
      { "say", "We stand before the Headmaster's Study, {pal}. Six dark chambers ring this hall - we clear them all.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Welcome to the Headmaster's Study - six spooky classrooms and a moody dean waiting at the end, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "The Ossuary and Hall of Secrets converge right here in the Headmaster's Study, {pal}. Feel the wards humming.", "NOD" },
    },
    cunning = {
      { "say", "Headmaster's Study at last. Watch the exploding zombies in the Hall of Secrets and keep one eye on Gandling's teleports.", "NOD" },
    },
    grim = {
      { "say", "Six rooms around the Headmaster's Study, {pal}. Clear every last one, then Gandling shows.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Ready for final exams in the Headmaster's Study? Hope nobody gets sent to detention!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Headmaster's Study, {pal}. May {spirits} guard us through the Hall of the Damned.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A bold laugh rings proud beneath the vaulted ceiling of the Headmaster's Study! Well met, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every bone in the Ossuary and wake Darkmaster Gandling early!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright mirth in the Hall of Secrets - a fine omen before Darkmaster Gandling takes the floor.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep grinning, {pal} - six mini-bosses in the Study means six chances at sweet tier loot!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh before the last room clears - Gandling hates a quiet floor.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! If Gandling teleports us into a side room, at least we are bringing the best jokes, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our fellowship in the Headmaster's Study and keep every soul whole!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath in the center of the Headmaster's Study, {pal}. Six chambers take patience and grit.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Grab a sip between side rooms - Gandling cannot ring the bell till we say so!", "NOD" },
    },
    mystic = {
      { "say", "Steady your mana in the Headmaster's Study, {pal}. Calm focus counters every foul alchemy in the Hall of Secrets.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Cleanse the diseases from the Hall of Secrets and top off before the next door.", "CHUCKLE" },
    },
    grim = {
      { "say", "Drink and reset in the Study, {pal}. Nobody walks into the Butcher's room half-ready.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick study break in the Headmaster's Study - even star pupils need a breather!", "NOD" },
    },
    spiritual = {
      { "say", "Rest calmly in the Headmaster's Study, {pal}. {Spirits} mend our weariness before the final bell.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Sweep the six chambers of the Headmaster's Study! Draw Darkmaster Gandling out and end this dark school!", "SALUTE" },
    },
    boisterous = {
      { "say", "Smash through the Ossuary and Hall of Secrets! Tell Darkmaster Gandling school is canceled for good!", "ROAR" },
    },
    mystic = {
      { "say", "Unseal the six inner rooms of the Headmaster's Study! Prepare for Gandling's teleport wards!", "POINT" },
    },
    cunning = {
      { "say", "Watch the exploding corpses in the Hall of Secrets, clear the Vault of the Ravenian, and burn Gandling down!", "POINT" },
    },
    grim = {
      { "say", "Six rooms. Six instructors. Then Darkmaster Gandling. Move clean and leave nothing standing.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Headmaster's Study, {pal}! Time to graduate Scholomance with full pockets!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, cleanse the Hall of the Damned and silence Darkmaster Gandling's cruel lessons forever!", "SALUTE" },
    },
  },
}

-- ========================================== 6. SCARLET MONASTERY (GRAVEYARD) ==
SZ.LINES.sm_graveyard = {
  social = {
    honorable = {
      { "say", "Well met in the Forlorn Cloister, {pal}. Tread with respect among the tombs of Scarlet Graveyard.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Into the Scarlet Graveyard - ghosts, interrogators, and grave-moss everywhere, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Cold mist clings to the tombstones of Honor's Tomb, {pal}. Restless spirits linger near these iron gates.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Forlorn Cloister. Watch for rare ghosts wandering the yard - they drop the good stuff.", "NOD" },
    },
    grim = {
      { "say", "Scarlet torture cells behind us, Honor's Tomb ahead, {pal}. Keep steel out.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Spooky fog in the Forlorn Cloister, yet nothing a bright crew cannot handle!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Forlorn Cloister, {pal}. May {spirits} comfort the souls bound in Honor's Tomb.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout laugh warms even the cold mist of the Forlorn Cloister! Stand proud, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every iron gate in Honor's Tomb, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A warm spark in the Graveyard fog - may Bloodmage Thalnos leave rare trinkets behind.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep grinning, {pal} - with luck, Ironspine or Azshir pops right out of the Forlorn Cloister for us!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in the Graveyard - the crypts below have none.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the restless ghosts in Honor's Tomb cracked a grin at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our living cheer amidst the quiet gravestones of the Forlorn Cloister!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your footing by the Forlorn Cloister wall, {pal}. Take a breath before we enter the tomb.", "NOD" },
    },
    boisterous = {
      { "say", "Shake off the graveyard chill, {pal}! Those ghosts can wait while we regroup!", "NOD" },
    },
    mystic = {
      { "say", "Let the fog of Honor's Tomb drift past, {pal}. Calm hearts resist every dark shadow bolt.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Quick breather between headstones keeps us clear of extra patrols.", "CHUCKLE" },
    },
    grim = {
      { "say", "Breathe and mend in the Cloister, {pal}. Thalnos waits inside the crypt.", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Quick sip in the Forlorn Cloister - even tomb-delvers need a pause!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in the Forlorn Cloister, {pal}. {Spirits} guard every kind heart in dark yards.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March through the Forlorn Cloister! Free these tortured halls and put Bloodmage Thalnos to rest!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge into Honor's Tomb! Smash the torture cells and show Thalnos how {folk} clear a crypt!", "ROAR" },
    },
    mystic = {
      { "say", "Break the blood magic swirling inside Honor's Tomb! Advance and silence Thalnos's dark chants!", "POINT" },
    },
    cunning = {
      { "say", "Clear the courtyard patrols clean, check for rare spawns, and drop Bloodmage Thalnos fast!", "POINT" },
    },
    grim = {
      { "say", "Through the Forlorn Cloister. Cut down the ghosts and finish Thalnos in the vault.", "ROAR" },
    },
    jovial = {
      { "say", "Onward into Honor's Tomb, {pal}! Let us quiet the Scarlet Graveyard and snag some treasure!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, walk into Honor's Tomb and grant eternal peace to every bound soul here!", "SALUTE" },
    },
  },
}

-- ============================================ 7. SCARLET MONASTERY (LIBRARY) ==
SZ.LINES.sm_library = {
  social = {
    honorable = {
      { "say", "Well met in the Scarlet Athenaeum, {pal}. Mind the cloister hounds and zealous arcanists ahead.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Into the Scarlet Library - nothing says quiet study like smashing past Huntsman's Cloister, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Ancient tomes line the Gallery of Treasures and the Athenaeum, {pal}. Arcanist Doan hoards fierce fire here.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Scarlet Library. Grab the Scarlet Key out of Doan's chest and watch the patrol hounds.", "NOD" },
    },
    grim = {
      { "say", "Huntsman's Cloister and the Athenaeum ahead, {pal}. Watch the casters and stay tight.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Shhh - we are in the Scarlet Library! Try not to wake Houndmaster Loksey!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Scarlet Athenaeum, {pal}. May {spirits} guide our steps past pride and flame.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A merry echo through the Gallery of Treasures! May fine tomes and keys reward our valor, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to make every Scarlet scholar shush us down the entire Athenaeum!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright omen in the Scarlet Athenaeum - wisdom and fortune favor our delve today.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - one Illusionary Rod from the Athenaeum pays for the whole library fine!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the chuckle in the Gallery of Treasures - Doan's chamber gets loud fast.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Pretty sure we just got banned from the Scarlet Library for laughing too loud, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joyful company beneath the high bookshelves of the Athenaeum!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady breath by the Athenaeum shelves, {pal}. We face Arcanist Doan at full strength.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Rest up in Huntsman's Cloister - the Scarlet books are not going anywhere!", "NOD" },
    },
    mystic = {
      { "say", "Calm your breathing amid the Gallery of Treasures, {pal}. Clear focus outlasts Doan's detonation.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Watch the hallway runners while we drink so we do not pull the whole Athenaeum.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up in the Library, {pal}. Keep a step clear for Doan's fire burst.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick reading break in the Athenaeum before we borrow the Scarlet Key!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently in the Scarlet Athenaeum, {pal}. {Spirits} bring calm even to restless halls.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Advance through the Scarlet Library! Clear the next cloister cleanly and hold formation with honor!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge down the Scarlet Library's arched halls! Next pack of zealots and hounds is ours for the taking!", "ROAR" },
    },
    mystic = {
      { "say", "Interrupt the Scarlet arcanists ahead in the Library! Unravel their fiery chants before the next pack rallies!", "POINT" },
    },
    cunning = {
      { "say", "Stop the runners along these Scarlet Library aisles, cut off the casters first, and keep every pull tight!", "POINT" },
    },
    grim = {
      { "say", "Push through the Scarlet Library. Drop the hounds, burn the casters, clear the next alcove.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Scarlet Library, {pal}! Let us keep these cloisters lively and clear the next hall!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, march through the Athenaeum and quench the wrathful flames guarding these halls!", "SALUTE" },
    },
  },
}

-- ============================================= 8. SCARLET MONASTERY (ARMORY) ==
SZ.LINES.sm_armory = {
  social = {
    honorable = {
      { "say", "Well met in the Hall of Champions, {pal}. Steel rings loud in the Crusader's Armory - stand ready.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Racks of gleaming blades in the Scarlet Armory - and Herod spinning like a top right down the hall, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Statues of fallen crusaders watch the Hall of Champions, {pal}. Fierce martial pride echoes off every wall.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Scarlet Armory. Stay sharp on the staircase and do not hug Herod when the axe starts spinning.", "NOD" },
    },
    grim = {
      { "say", "Crusader's Armory ahead, {pal}. Heavy plates, tight corners, and Herod at the summit.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to the Hall of Champions - hope you brought shiny boots for Herod's arena!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Hall of Champions, {pal}. May {spirits} temper strength with wisdom in this armory.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A gallant cheer through the Hall of Champions! May Ravager and Scarlet mail grace worthy hands, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to drown out Herod yelling about the Light down in the Armory!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright omens gleam off the shields of the Hall of Champions - fine steel awaits at the top.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep grinning, {pal} - Herod's Shoulder and Ravager turn any warrior into a happy camper in seconds!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the grin in the Armory - Herod's spinning axe leaves zero room for laughs.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the stone statues in the Hall of Champions wanted to applaud that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our fellowship in the Crusader's Armory and grant us a clean victory!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your stance in the Hall of Champions, {pal}. Catch your breath before we challenge Herod.", "NOD" },
    },
    boisterous = {
      { "say", "Shake out those arms, {pal}! A quick pause in the Armory keeps our swings twice as heavy!", "NOD" },
    },
    mystic = {
      { "say", "Pause beside the pillars of the Crusader's Armory, {pal}. Stillness reads a berserker's rhythm cleanly.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Heal up before Herod's doors - remember the swarm of trainees rushing in right after!", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend up in the Hall of Champions, {pal}. Herod hits hard and the recruits swarm after.", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Take five in the Armory - Herod can polish that helmet while we catch our breath!", "NOD" },
    },
    spiritual = {
      { "say", "Rest calmly in the Hall of Champions, {pal}. {Spirits} renew our vigor before the clash.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March through the Scarlet Armory! Clear the next vaulted hall cleanly and hold our ground with honor!", "SALUTE" },
    },
    boisterous = {
      { "say", "Storm down the Scarlet Armory's halls! Next pack of red-cloaked guards is about to hit the flagstones!", "ROAR" },
    },
    mystic = {
      { "say", "Watch the Scarlet casters along the Armory corridors! Cut off their chants and push through the next doorway!", "POINT" },
    },
    cunning = {
      { "say", "Pull the Scarlet Armory packs back around the corners, stop the runners early, and clear the next hall clean!", "POINT" },
    },
    grim = {
      { "say", "Through the Crusader's Armory. Watch the side alcoves, drop the healers, clear the next room.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Scarlet Armory, {pal}! Plenty of shiny crimson guards left down the next hall!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, advance through the Crusader's Armory with steady hearts and clear resolve!", "SALUTE" },
    },
  },
}

-- ========================================== 9. SCARLET MONASTERY (CATHEDRAL) ==
SZ.LINES.sm_cathedral = {
  social = {
    honorable = {
      { "say", "Well met in the Chapel Gardens, {pal}. The Scarlet Cathedral rises ahead - keep faith and steel ready.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Look at the fancy fountain in the Monastery Courtyard - shame we have to wreck the whole Cathedral, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Incense and twisted fervor fill the Chapel Gardens, {pal}. Mograine and Whitemane wait behind those tall doors.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Scarlet Cathedral. Clear the courtyard packs neat before opening the big doors, or the whole yard joins in.", "NOD" },
    },
    grim = {
      { "say", "Chapel Gardens clear, Cathedral doors ahead, {pal}. Watch the healers and stay sharp.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Lovely flowers in the Chapel Gardens - shame the neighbors inside are so dramatic!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Chapel Gardens, {pal}. May {spirits} guard us from the false pride inside this Cathedral.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A bright cheer rings across the Monastery Courtyard! May justice triumph inside the Scarlet Cathedral!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every stained-glass window in Scarlet Cathedral, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Good omens ripple across the Chapel Gardens fountain - may Whitemane's finest relics fall to us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep smiling, {pal} - one Whitemane's Chapeau from the Cathedral and everyone walks out in style!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh by the fountain - the sanctuary inside gets nasty fast.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even High Inquisitor Whitemane heard that laugh from behind the Cathedral altar, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our glad fellowship amid the stone arches of the Chapel Gardens!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady breath beside the Chapel Gardens fountain, {pal}. Full strength before we face Mograine.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take a moment in the Monastery Courtyard before we kick open the main doors!", "NOD" },
    },
    mystic = {
      { "say", "Rest a heartbeat in the Chapel Gardens, {pal}. Whitemane's slumber spell rewards calm preparation.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Top off outside the Cathedral doors - once Mograine falls, Whitemane storms right out.", "CHUCKLE" },
    },
    grim = {
      { "say", "Drink full in the Courtyard, {pal}. Interrupt Whitemane's heal or we fight Mograine twice.", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Quick breather by the Chapel Gardens fountain before the big Cathedral finale!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in the Chapel Gardens, {pal}. {Spirits} calm our minds before the sanctuary doors.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward through the Scarlet Cathedral grounds! Clear the next archway cleanly and hold formation!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge across the Scarlet Cathedral courtyard! Next pack of red-cloaked zealots does not stand a chance!", "ROAR" },
    },
    mystic = {
      { "say", "Lock down the Scarlet priests and casters ahead in the Cathedral grounds! Break their chants before they spread!", "POINT" },
    },
    cunning = {
      { "say", "Watch the patrolling packs in the Scarlet Cathedral courtyard, cut off the healers first, and stop every runner!", "POINT" },
    },
    grim = {
      { "say", "Across the Scarlet Cathedral grounds. Drop the healers, watch the patrols, clear the next stretch.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Scarlet Cathedral grounds, {pal}! Let us keep rolling through the next pack together!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, step into the Scarlet Cathedral and shatter the Crusade's arrogance at its altar!", "SALUTE" },
    },
  },
}

-- ============================================== 10. BRD (THE GRIM GUZZLER) ==
SZ.LINES.brd_guzzler = {
  social = {
    honorable = {
      { "say", "Well met in the Grim Guzzler, {pal}. Keep one hand near your hilt - Dark Iron tempers run hot here.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! The Grim Guzzler! Dark Iron kegs, flying mugs, and the rowdiest barroom brawl under Blackrock, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Smoke, sour Dark Iron brew, and simmering grudges fill the Grim Guzzler, {pal}. Tread lightly past the barrels.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Grim Guzzler. Do not touch Plugger's mugs unless you want every dwarf on the floor swinging!", "NOD" },
    },
    grim = {
      { "say", "The Grim Guzzler, {pal}. Half the room is drunk, all of them carry axes. Watch your elbows.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Pull up a barstool in the Grim Guzzler - just do not steal the bartender's ale!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you inside the Grim Guzzler, {pal}. May {spirits} keep cooler heads than these Dark Iron patrons.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Raise a mug to fine company inside the Grim Guzzler! May our venture under Blackrock prosper, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every Dark Iron ale keg stacked in the Grim Guzzler, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A merry chime amid the clatter of the Grim Guzzler - may rare plans and lucky rolls find us here.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! Buy a few mugs off Plugger, check Lokhtos's wares, and maybe swipe a Barman Shanker!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the laugh in the Grim Guzzler before somebody kicks over a keg and starts a riot.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Best subterranean bar in all of Azeroth - and the Grim Guzzler's patrons barely even threw a stool!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our warm mirth even inside the smoky halls of the Grim Guzzler!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Rest easy by the upper rail of the Grim Guzzler, {pal}. A calm pause serves us well before the door.", "NOD" },
    },
    boisterous = {
      { "say", "Take a moment by the kegs, {pal}! Nothing cures a rough BRD pull like a pause in the Grim Guzzler!", "NOD" },
    },
    mystic = {
      { "say", "Settle your focus above the clamor of the Grim Guzzler, {pal}. Patience avoids an unnecessary brawl.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Keep your hands off the bar counter while we drink and the Grim Guzzler stays friendly.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up and breathe in the Grim Guzzler, {pal}. Do not bump any Dark Iron drinkers.", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Grab a cool sip in the Grim Guzzler - just skip the suspicious glowing brew!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in the Grim Guzzler, {pal}. {Spirits} grant quiet strength even in rowdy rooms.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Stand ready in the Grim Guzzler! If the Dark Iron barroom wants a fight, we meet them square!", "SALUTE" },
    },
    boisterous = {
      { "say", "Smash the Thunderbrew kegs and let the Grim Guzzler brawl begin! Watch out, Hurley Blackbreath!", "ROAR" },
    },
    mystic = {
      { "say", "Control the Grim Guzzler floor before every patron rushes the stairs! Focus Plugger and hold the doorway!", "POINT" },
    },
    cunning = {
      { "say", "Pull the Grim Guzzler trouble upstairs away from the neutral drinkers, grab the Barman Shanker, and move on!", "POINT" },
    },
    grim = {
      { "say", "Lock down the Grim Guzzler doorway. Drop the brawlers, blow the back door, keep pushing.", "ROAR" },
    },
    jovial = {
      { "say", "Time to turn the Grim Guzzler upside down, {pal}! Last one to dodge a flying mug buys the next round!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} steadying our footing, clear the Grim Guzzler's fury and open the road deeper!", "SALUTE" },
    },
  },
}

-- =============================================== 11. BRD (RING OF LAW) ==
SZ.LINES.brd_arena = {
  social = {
    honorable = {
      { "say", "Well met inside the Ring of Law, {pal}. Dark Iron spectators jeer above, yet our honor holds the sand.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! The Ring of Law! An entire stadium of angry Dark Iron dwarves watching us put on a show, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Ancient grates circle the Ring of Law, {pal}. Fate decides which beast steps out of the shadows next.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Ring of Law. Pray for Gorosh the Dervish - that Savage Gladiator Chain is worth every drop of sweat.", "NOD" },
    },
    grim = {
      { "say", "Ring of Law sand under our boots, {pal}. Gate locks behind us once the trial begins.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Wave to the cheering Dark Iron crowd in the Ring of Law - we are the main event!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Ring of Law, {pal}. May {spirits} guide our blades through this harsh trial.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Let our bold cheer echo to the top tier of the Ring of Law! Victory belongs to the steadfast, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Hear that roar in the Ring of Law? Even High Justice Grimstone knows we own this arena!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright omen over the Ring of Law - may the rarest champion step forth with grand spoils.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Fingers crossed, {pal} - may the Ring of Law serve up Gorosh and drop purple mail right at our boots!", "CHUCKLE" },
    },
    grim = {
      { "say", "Smile for the bleachers in the Ring of Law - the next wave hits hard.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Give the Ring of Law spectators a show they will talk about all week, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our courage in the Ring of Law and reward our trial with bright fortune!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath in the center of the Ring of Law, {pal}. Reset clean before the iron gate rises.", "NOD" },
    },
    boisterous = {
      { "say", "Shake the arena dust off, {pal}! Steady up - the Dark Iron spectators love a dramatic pause!", "NOD" },
    },
    mystic = {
      { "say", "Center your focus on the Ring of Law's sand, {pal}. Poise wins every arena trial.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Top off before High Justice Grimstone calls the next challenger out of the tunnel.", "CHUCKLE" },
    },
    grim = {
      { "say", "Breathe and mend in the Ring of Law, {pal}. The gates open again in moments.", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Quick water break in the Ring of Law - even arena champions hydrate!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in the Ring of Law, {pal}. {Spirits} steady every heartbeat inside this circle.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold the center of the Ring of Law! Answer High Justice Grimstone's trial with steel and courage!", "SALUTE" },
    },
    boisterous = {
      { "say", "Bring out the next challenger in the Ring of Law! Show these Dark Iron spectators how {folk} fight!", "ROAR" },
    },
    mystic = {
      { "say", "Watch the gated tunnels of the Ring of Law! Burn the wave cleanly before the arena boss emerges!", "POINT" },
    },
    cunning = {
      { "say", "Stay clear of the spectator balcony, burn down the trash wave fast, and crush whatever boss opens that gate!", "POINT" },
    },
    grim = {
      { "say", "Eyes on the iron grate in the Ring of Law. Clear the wave, kill the champion, walk out alive.", "ROAR" },
    },
    jovial = {
      { "say", "Showtime in the Ring of Law, {pal}! Let us make the crowd drop their snacks!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, stand tall in the Ring of Law and emerge triumphant from every trial!", "SALUTE" },
    },
  },
}

-- ============================================== 12. BRD (LYCEUM / THRONE) ==
SZ.LINES.brd_lyceum = {
  social = {
    honorable = {
      { "say", "Well met deep within Shadowforge City, {pal}. From the Lyceum to the Imperial Seat, stay shoulder to shoulder.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Deep inside Shadowforge City - lava chutes, iron bridges, and an Emperor waiting up the stairs, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Volcanic heat and dark runeforges hum through the Lyceum and Hall of Crafting, {pal}. Keep your wards bright.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the heart of Shadowforge. In the Lyceum, grab those two torches fast - the dwarves respawn nonstop!", "NOD" },
    },
    grim = {
      { "say", "The Lyceum and Imperial Seat ahead, {pal}. Fast feet, sharp eyes, zero stragglers.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing like a brisk jog through the Lyceum with a hundred angry Dark Iron citizens!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in Shadowforge City, {pal}. May {spirits} guide our steps up to the Imperial Seat.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "High spirits ring bold beneath the arches of Shadowforge City! The Imperial Seat awaits our victory, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to make Emperor Thaurissan spill that royal goblet in the Imperial Seat!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright fortune glows stronger than the braziers of the Lyceum - may grand treasures crown our run.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep smiling, {pal} - Hand of Justice and Ironfoe are sitting right up there on the Throne of the Emperor!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh before the Lyceum sprint - once we step in, nobody stops.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the Flamekeepers in the Lyceum could not keep up with this crew's spirit, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness through Shadowforge City and reward our perseverance!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath clear of the Lyceum crowd, {pal}. Full mana before we light the twin braziers.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take five by the Hall of Crafting - the Emperor's throne is not going anywhere!", "NOD" },
    },
    mystic = {
      { "say", "Steady your breathing amid Shadowforge's heat, {pal}. Calm haste carries us cleanly past the Lyceum.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Drink fast at the archway - remember to spare Princess Moira up at the Imperial Seat if needed.", "CHUCKLE" },
    },
    grim = {
      { "say", "Top off before the Lyceum, {pal}. Once we push for the braziers, keep moving.", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Quick breather in Shadowforge City before we go crash the Emperor's throne room!", "NOD" },
    },
    spiritual = {
      { "say", "Rest calmly beneath Blackrock's vaults, {pal}. {Spirits} cool our brows and steady our pace.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Drive through the Lyceum! Claim the Flamekeepers' torches, light the braziers, and storm the Imperial Seat!", "SALUTE" },
    },
    boisterous = {
      { "say", "Blast straight into the next pack in the Lyceum! Keep moving and scatter these Shadowforge guards!", "ROAR" },
    },
    mystic = {
      { "say", "Cut through the Lyceum's endless ranks! Hunt the Shadowforge Flamekeepers and unseal the Emperor's gate!", "POINT" },
    },
    cunning = {
      { "say", "Snipe the Flamekeepers in the Lyceum, loot the torches fast, light both braziers, and storm the Imperial Seat!", "POINT" },
    },
    grim = {
      { "say", "Do not stall in the Lyceum. Drop the Flamekeepers, clear the lane ahead, keep pushing.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Lyceum, {pal}! Grab a torch, dodge the fireballs, and let us meet the Emperor!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, march swiftly through the Lyceum and stand unbroken against the next wave!", "SALUTE" },
    },
  },
}

-- ============================================== 13. UBRS (THE ROOKERY) ==
SZ.LINES.ubrs_rookery = {
  social = {
    honorable = {
      { "say", "Well met above the Rookery, {pal}. Mind every footstep - dragon eggs blanket the entire floor below.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! The Rookery! Hundreds of black dragon eggs - whatever you do, do NOT sprint in yelling your own name, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Warm shells pulse with black dragonflight fire across the Rookery, {pal}. One careless step hatches a swarm.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Rookery. Hug the wall, dodge the eggs, and nobody pulls a legendary wipe today.", "NOD" },
    },
    grim = {
      { "say", "The Rookery, {pal}. Watch where you put your boots. Crack two eggs and we drown in whelps.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to the Rookery - let us stick to the plan and keep our chicken ready!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the Rookery, {pal}. May {spirits} grant us light footsteps past these dragon nests.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Good cheer keeps nerves steady over the Rookery! Stick to our formation and triumph awaits, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Thirty-two point three three percent chance of survival? I like our odds way better in the Rookery, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright omen above the Hall of Binding - may calm calculation outwit every whelp in the Rookery.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep grinning, {pal} - as long as nobody charges the Rookery early, our repair bills stay spotless!", "CHUCKLE" },
    },
    grim = {
      { "say", "Laugh quiet in the Rookery - loud boots wake fifty black dragon whelps.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Best plan in the Rookery: do not step on the eggs, and definitely keep snacks on hand, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our lighthearted fellowship above the dragon nests of the Rookery!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Pause on the stone ledge above the Rookery, {pal}. Plan clean, step careful, and no egg need crack.", "NOD" },
    },
    boisterous = {
      { "say", "No harm done, {pal}! Even legends hatched a few extra whelps in the Rookery - shake it off!", "NOD" },
    },
    mystic = {
      { "say", "Gather stillness beside the Hall of Binding, {pal}. Haste in the Rookery wakes needless flame.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Back up onto solid stone while we drink - stay clear of the egg clusters.", "CHUCKLE" },
    },
    grim = {
      { "say", "Catch your breath off the Rookery floor, {pal}. Check your footing before we move.", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Take five by the Rookery wall - at least we did not pull the entire room!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease beside the Rookery, {pal}. {Spirits} steady hurried feet and calm anxious hearts.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold tight formation across the Rookery! Watch the egg clusters and quell the Father Flame cleanly!", "SALUTE" },
    },
    boisterous = {
      { "say", "Time's up - let us do this! Hug the Rookery wall, toast any stray whelps, and crush Solakar Flamewreath!", "ROAR" },
    },
    mystic = {
      { "say", "Mind the dragon eggs across the Rookery floor! Keep area blasts disciplined and extinguish the Father Flame!", "POINT" },
    },
    cunning = {
      { "say", "Stay off the eggs in the Rookery, stack on the wall for the Father Flame waves, and nobody gets feared into whelps!", "POINT" },
    },
    grim = {
      { "say", "Hug the edge of the Rookery. Avoid the eggs. Drop the hatchlings fast and finish Solakar.", "ROAR" },
    },
    jovial = {
      { "say", "Forward through the Rookery, {pal}! Careful feet, big spells, and zero accidental omelet pulls!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, walk with discipline through the Rookery and break the black flight's brood here!", "SALUTE" },
    },
  },
}

-- ============================================== 14. UBRS (STADIUM / THRONE) ==
SZ.LINES.ubrs_stadium = {
  social = {
    honorable = {
      { "say", "Well met in the upper halls of Blackrock Spire, {pal}. Rend's arena and Drakkisath's throne lie ahead.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Blackhand's Stadium and the Hall of Ascension! Time to show the Dark Horde how real champions raid, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Chromatic dragonkin prowl the Hall of Ascension, {pal}. Feel Nefarian's dark experiments echoing from the Spire.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Blackhand's Stadium. Survive Rend's gauntlet waves, skin the Beast, and watch Drakkisath's Conflagrate.", "NOD" },
    },
    grim = {
      { "say", "Hordemar City behind us, Drakkisath's Throne ahead, {pal}. Keep shields up and threat clean.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Look at Rend Blackhand up on that balcony acting tough - let us go say hello!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Hall of Ascension, {pal}. May {spirits} shield us from the Spire's dragonfire.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A mighty cheer shakes Blackhand's Stadium! May Dal'Rend's blades and valor's prize be ours, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle Lord Victor Nefarius right off the Stadium balcony, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright omens circle the Hall of Ascension - may General Drakkisath yield rare treasures tonight.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep grinning, {pal} - Dal'Rend's swords and Drakkisath's blood are worth every bruise in the Spire!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the grin in the Stadium - the chromatic drakes in the next hall do not joke.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Gyth the drake flinched at that roar inside Blackhand's Stadium, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our camaraderie in the Hall of Ascension and crown our raid with fortune!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your stance in Blackhand's Stadium, {pal}. Catch your breath before the iron gate drops.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take five in the Hall of Ascension - General Drakkisath can polish that shield while we drink!", "NOD" },
    },
    mystic = {
      { "say", "Draw a cool breath near Drakkisath's Throne, {pal}. Clear minds handle Conflagrate without panic.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Drink full between Rend's arena waves and keep off-tanks ready for the dragonkin guards.", "CHUCKLE" },
    },
    grim = {
      { "say", "Top off in the Stadium, {pal}. Once Rend's gate closes, there is no stepping out.", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Quick breather in the Hall of Ascension before we topple the Spire's general!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently in the Hall of Ascension, {pal}. {Spirits} restore our strength before the throne.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Stand firm in Blackhand's Stadium! Unseat Warchief Rend and storm General Drakkisath's Throne!", "SALUTE" },
    },
    boisterous = {
      { "say", "Smash the Dark Horde waves in Blackhand's Stadium! Drag Gyth from the sky and flatten Drakkisath!", "ROAR" },
    },
    mystic = {
      { "say", "Watch the dragonspawn flames in the Hall of Ascension! Kite Drakkisath cleanly and burn the guards first!", "POINT" },
    },
    cunning = {
      { "say", "Clear Rend's arena waves clean, kite Drakkisath out of the throne room while we drop the guards, and claim the loot!", "POINT" },
    },
    grim = {
      { "say", "Hold the floor of Blackhand's Stadium. Drop Rend, clear the Beast, end Drakkisath on that throne.", "ROAR" },
    },
    jovial = {
      { "say", "Onward to Drakkisath's Throne, {pal}! Let us show Blackrock Spire who really runs this mountain!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, march through the Hall of Ascension and break the Dark Horde's grip on the Spire!", "SALUTE" },
    },
  },
}

-- ==================================================== 15. DIRE MAUL (EAST) ==
SZ.LINES.dm_east = {
  social = {
    honorable = {
      { "say", "Well met in the Warpwood Quarter, {pal}. Corrupted lashers and satyrs choke these ancient elven walks.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Into the Warpwood Quarter! Chasing that pesky imp Pusillin through a jungle of angry ferns, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Fel-tainted vines twist around the Conservatory and Shrine of Eldretharr, {pal}. Feel the nature magic warped.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Dire Maul East. Grab the herbs, jump clean off the balcony, and mine the Rich Thorium behind Alzzin!", "NOD" },
    },
    grim = {
      { "say", "Warpwood Quarter ahead, {pal}. Watch the stealth satyrs and the lasher packs.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Careful in the Warpwood Quarter - the houseplants here bite back!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Warpwood Quarter, {pal}. May {spirits} heal these overgrown stones from fel corruption.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout laugh rings clear through the Conservatory! May the Crescent Key and fine spoils be ours, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to make Pusillin drop the Crescent Key and run straight into our blades, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright fortune blooms amid the Warpwood Quarter - may rare herbs and Arcane Crystals bless this run.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep smiling, {pal} - one Arcane Crystal in Alzzin's tunnel pays for the whole jump run!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the grin in the Conservatory - the satyrs up the ramp hit hard.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the grumpy ancients in the Warpwood Quarter cracked a twig smiling at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joyful band beneath the tangled vines of the Warpwood Quarter!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady breath beside the Warpwood arches, {pal}. Watch the roaming trees while we mend.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take five on the Conservatory ledge - those lashers are not going anywhere!", "NOD" },
    },
    mystic = {
      { "say", "Still your breathing near the Shrine of Eldretharr, {pal}. Calm eyes spot every stealth satyr.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Rest back from the patrol tree's path and save cooldowns for Alzzin the Wildshaper.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up in the Warpwood Quarter, {pal}. Keep off the patrolling lashers.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather before we go weed the rest of the Conservatory!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in the Warpwood Quarter, {pal}. {Spirits} bring quiet balance even to tangled ruins.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward through the Warpwood Quarter! Clear the next overgrown archway and hold our line with honor!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge through the Warpwood Quarter's tangled halls! Next pack of snapping lashers and satyrs gets flattened!", "ROAR" },
    },
    mystic = {
      { "say", "Sever the fel growth ahead in the Warpwood Quarter! Dispel the satyr curses and break the next pack!", "POINT" },
    },
    cunning = {
      { "say", "Watch the roaming tree patrols in the Warpwood Quarter, drop the satyr casters first, and keep every pull clean!", "POINT" },
    },
    grim = {
      { "say", "Through the Warpwood Quarter. Cut the roots, drop the satyrs, clear the next bend.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through Dire Maul East, {pal}! Time to do some extreme gardening in the Warpwood Quarter!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, cleanse the Conservatory and free the Warpwood Quarter from demonic blight!", "SALUTE" },
    },
  },
}

-- ==================================================== 16. DIRE MAUL (WEST) ==
SZ.LINES.dm_west = {
  social = {
    honorable = {
      { "say", "Well met in the Capital Gardens, {pal}. Five arcane pylons hold back the nightmare inside Immol'thar's prison.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Into the Capital Gardens! Ghostly Highborne, glowing mana pylons, and a giant eyeball demon locked downstairs, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Ancient Shen'dralar sorcery still hums through the Court of the Highborne and the Athenaeum, {pal}. Tread wisely.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Dire Maul West. Shut down all five pylons, mind the mana bursts, and turn in your librams at the Athenaeum.", "NOD" },
    },
    grim = {
      { "say", "Capital Gardens ahead, {pal}. Restless ghosts, crystal pylons, and Immol'thar waiting below.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Fancy marble everywhere in the Court of the Highborne - mind the floating mana ghosts!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Capital Gardens, {pal}. May {spirits} quiet the sorrowful spirits of Eldre'Thalas.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A clear laugh echoes across the Court of the Highborne! May noble relics reward our discipline, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every dusty book inside the Shen'dralar Athenaeum, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright arcane harmony shines in the Capital Gardens - may Eldre'Thalas yield its finest librams today.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep grinning, {pal} - one good class book in the Athenaeum and we walk out richer than the Highborne!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the chuckle in the Capital Gardens - the Prison of Immol'thar has none.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Prince Tortheldrin cracked a smile up in the Athenaeum after that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our warm fellowship amidst the faded marble of the Capital Gardens!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your mana beside the Capital Gardens pillars, {pal}. Full resolve before we drop the last pylon.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take five by the Athenaeum steps - Immol'thar is stuck behind that barrier till we say so!", "NOD" },
    },
    mystic = {
      { "say", "Draw a calm breath in the Court of the Highborne, {pal}. Unhurried focus masters rogue arcane bursts.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Drink full clear of the patrolling Tendris Warpwood packs and check our pylon count.", "CHUCKLE" },
    },
    grim = {
      { "say", "Top off before the Prison of Immol'thar, {pal}. Watch the portals once the barrier drops.", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Quick study break in the Capital Gardens before we unplug the giant demon downstairs!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in the Court of the Highborne, {pal}. {Spirits} bring peace to weary minds.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward across the Capital Gardens! Clear the next arcane hall cleanly and hold our line with honor!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge across the Capital Gardens! Next pack of haunted guardians and arcane beasts is going straight down!", "ROAR" },
    },
    mystic = {
      { "say", "Unravel the restless arcane wards ahead in the Capital Gardens! Break their dark casts on this next pull!", "POINT" },
    },
    cunning = {
      { "say", "Watch the ghostly patrol loops in the Capital Gardens, drop the arcane elementals first, and pull every room clean!", "POINT" },
    },
    grim = {
      { "say", "Through the Capital Gardens. Watch the patrols, silence the casters, clear the next hall.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Capital Gardens, {pal}! Five pylons to pop and a mad prince waiting in the library!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, bring quiet rest to the troubled halls of the Capital Gardens as we clear the next stretch!", "SALUTE" },
    },
  },
}

-- =================================================== 17. DIRE MAUL (NORTH) ==
SZ.LINES.dm_north = {
  social = {
    honorable = {
      { "say", "Well met in Gordok Commons, {pal}. Walk sharp - spare the ogre guards if we aim for the King's Tribute!", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Gordok Commons! Dodge the guards, crown a new Ogre King, and raid the Gordok Tribute chest, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Crude ogre banners drape ancient elven arches across Gordok Commons, {pal}. Clever footsteps earn royal blessings.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Dire Maul North. Do NOT kill Guard Mol'dar, Fengus, or Slip'kik - we want the full Tribute buffs!", "NOD" },
    },
    grim = {
      { "say", "Gordok Commons, {pal}. Hug the walls, skip the guards, take King Gordok's crown.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Who is ready to tip-toe past three giant ogre guards and become King of the Gordok?", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in Gordok Commons, {pal}. May {spirits} guide our subtle path to Gordok's Seat.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Long live our triumphant band in Gordok Commons! May the Tribute chest and royal buffs honor us all, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Soon every ogre in Gordok Commons will bow and hand us free crit, stamina, and spell power, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A cunning omen over Gordok's Seat - may Fengus, Mol'dar, and Slip'kik bestow their richest blessings.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep smiling, {pal} - full Gordok Tribute loot plus world buffs beats hacking every guard any day!", "CHUCKLE" },
    },
    grim = {
      { "say", "Save the victory roar for Gordok's Seat - then the whole clan calls us King.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Nothing beats wearing the Gordok crown while an ogre captain hands you a shiny Tribute chest, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our clever harmony in Gordok Commons and crown our journey with abundance!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Hold steady off the ogre patrol lanes in Gordok Commons, {pal}. Patience preserves our Tribute run.", "NOD" },
    },
    boisterous = {
      { "say", "No trouble, {pal}! Take five behind this pillar while Guard Fengus stomps past - easy Tribute!", "NOD" },
    },
    mystic = {
      { "say", "Wait quietly beside the arches of Gordok Commons, {pal}. Timing is the truest key to Gordok's Seat.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Let the guard patrol clear, check our ogre tannin and trap mats, and keep the Tribute alive.", "CHUCKLE" },
    },
    grim = {
      { "say", "Hold still until the guard turns in Gordok Commons, {pal}. Do not spoil the Tribute.", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Quick crouch-and-sip break in Gordok Commons while the big lugs walk by!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in Gordok Commons, {pal}. {Spirits} reward patience and gentle footsteps.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward through Gordok Commons! Clear the next archway cleanly and hold formation with honor!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge through Gordok Commons! Next pack of lumbering ogres and snarling hyenas is going straight down!", "ROAR" },
    },
    mystic = {
      { "say", "Watch the patrolling ogres across Gordok Commons! Cut off their casters and sweep the next pull clean!", "POINT" },
    },
    cunning = {
      { "say", "Time the patrol loops across Gordok Commons, lock down the ogre mages first, and keep every pull tight!", "POINT" },
    },
    grim = {
      { "say", "Eyes on the patrol routes in Gordok Commons. Reach Gordok's Seat, drop the King, take the Tribute.", "ROAR" },
    },
    jovial = {
      { "say", "Onward to Gordok's Seat, {pal}! One ogre king standing between us and the best buffs in Azeroth!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our steps, climb Gordok Commons and win the crown with wisdom over slaughter!", "SALUTE" },
    },
  },
}

-- ============================================== 18. NAXXRAMAS (ARACHNID) ==
SZ.LINES.naxx_arachnid = {
  social = {
    honorable = {
      { "say", "Well met inside the Arachnid Quarter, {pal}. Keep your blade ready - silk webs hang from every rafter.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! The Arachnid Quarter! Giant crypt fiends and spider webs thicker than anchor rope - let us squash them, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Chittering echoes fill the Arachnid Quarter, {pal}. Anub'Rekhan, Faerlina, and Maexxna weave venom deep within.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Arachnid Quarter. Mind the locust swarms, save poison cleanses, and break web wraps fast.", "NOD" },
    },
    grim = {
      { "say", "The Arachnid Quarter, {pal}. Webs overhead, poison underfoot, Maexxna at the back.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Hope nobody is afraid of eight-legged neighbors here in the Arachnid Quarter!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Arachnid Quarter, {pal}. May {spirits} keep our footing clear of every dark web.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Stout cheer cuts right through the gloomy silk of the Arachnid Quarter! Stand proud, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to shake every spiderling right out of the Arachnid Quarter rafters, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright omen amid the webs of the Arachnid Quarter - may Maexxna yield rare treasures tonight.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep smiling, {pal} - the Arachnid Quarter is always the smoothest loot wing in all of Naxxramas!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in the Arachnid Quarter before Maexxna pins half the raid to the wall.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Grand Widow Faerlina lost concentration hearing a laugh like that in the Arachnid Quarter, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joyful bond amidst the shadowed silk of the Arachnid Quarter!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your breath in the Arachnid Quarter, {pal}. Cleanse the venom and hold tight formation.", "NOD" },
    },
    boisterous = {
      { "say", "Brush the cobwebs off your shoulders, {pal}! Take five before we squash the next giant bug!", "NOD" },
    },
    mystic = {
      { "say", "Clear the spider venom and center your focus in the Arachnid Quarter, {pal}. Poise breaks every snare.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Top off poison cleanses and heal-over-time wards before we step into Maexxna's web room.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up in the Arachnid Quarter, {pal}. Keep eyes on the ceiling and blades sharp for web wraps.", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Quick breather in the Arachnid Quarter - just do not lean on any sticky walls!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in the Arachnid Quarter, {pal}. {Spirits} wash away every sting and weariness.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press deep into the Arachnid Quarter! Outlast Anub'Rekhan's swarm, humble Faerlina, and sever Maexxna's web!", "SALUTE" },
    },
    boisterous = {
      { "say", "Stomp straight through the Arachnid Quarter! Burn the web wraps and squish Maexxna flat!", "ROAR" },
    },
    mystic = {
      { "say", "Kite Anub'Rekhan's Locust Swarm clean, silence Faerlina's frenzy, and shatter Maexxna's cocoons on sight!", "POINT" },
    },
    cunning = {
      { "say", "Stay spread for Web Spray, pre-hot the tank before Maexxna's stun, and nuke every cocoon on the wall!", "POINT" },
    },
    grim = {
      { "say", "Into the Arachnid Quarter. Cut the webs, purge the venom, crush Maexxna at the end.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Arachnid Quarter, {pal}! Bring big boots - we have giant spiders to flatten!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, march through the Arachnid Quarter and sweep this venomous dark from the citadel!", "SALUTE" },
    },
  },
}

-- ================================================ 19. NAXXRAMAS (PLAGUE) ==
SZ.LINES.naxx_plague = {
  social = {
    honorable = {
      { "say", "Well met in the Plague Quarter, {pal}. Hold steady against the foul vapors and keep decurses sharp.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! The Plague Quarter! Bubbling cauldrons, dancing floors, and a giant angry mushroom waiting at the end, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Blighted spores drift thick across the Plague Quarter, {pal}. Noth, Heigan, and Loatheb test every ward we weave.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Plague Quarter. Bring your best dancing shoes for Heigan and stack shadow pots for Loatheb!", "NOD" },
    },
    grim = {
      { "say", "The Plague Quarter, {pal}. Decurse fast, dance clean, count every heal on Loatheb.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Hold your breath in the Plague Quarter - and practice that safety dance before Heigan!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Plague Quarter, {pal}. May {spirits} purify the air around our fellowship.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "High spirits defy the foul miasma of the Plague Quarter! Clean feet and stout hearts win this wing, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! If we dance past Heigan's eruptions without losing a soul, the Plague Quarter owes us double loot, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright omen through the Plague Quarter's haze - may crisp curses and spore buffs carry us to victory.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep smiling, {pal} - grab Loatheb's spore crit buff and watch those numbers explode across the Plague Quarter!", "CHUCKLE" },
    },
    grim = {
      { "say", "Smile before the safety dance starts - nobody laughs while standing in Heigan's green fire.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Best footwork in the Plague Quarter right here - even Heigan is jealous of our dance moves, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our bright fellowship and keep every heart untouched by the Plague Quarter's rot!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath clear of the green slime in the Plague Quarter, {pal}. Reset clean and check potions.", "NOD" },
    },
    boisterous = {
      { "say", "Shake off the blight, {pal}! Take five in the Plague Quarter and stretch those dancing legs for Heigan!", "NOD" },
    },
    mystic = {
      { "say", "Draw a clean breath in the Plague Quarter, {pal}. Calm rhythm conquers both Heigan's floor and Loatheb's clock.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Check Shadow Protection potions and healing rotation before stepping into Loatheb's hall.", "CHUCKLE" },
    },
    grim = {
      { "say", "Cleanse up and drink in the Plague Quarter, {pal}. Watch the slime pools on the floor.", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Quick breather in the Plague Quarter - wipe the green goo off your boots and grin!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in the Plague Quarter, {pal}. {Spirits} mend what blight seeks to wither.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Advance through the Plague Quarter! Break Noth's curses, dance clean past Heigan, and topple Loatheb!", "SALUTE" },
    },
    boisterous = {
      { "say", "Dance straight through Heigan's eruptions and smash Loatheb's spores! The Plague Quarter falls tonight!", "ROAR" },
    },
    mystic = {
      { "say", "Decurse Noth immediately, read Heigan's safe zones with precision, and time every spore buff on Loatheb!", "POINT" },
    },
    cunning = {
      { "say", "Decurse fast on Noth, follow the safety dance on Heigan, and respect the healer rotation on Loatheb!", "POINT" },
    },
    grim = {
      { "say", "Into the Plague Quarter. Zero missed decurses, zero dead dancers, clean burn on Loatheb.", "ROAR" },
    },
    jovial = {
      { "say", "Time to dance through the Plague Quarter, {pal}! Watch the glowing floor and bring down Loatheb!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, march through the Plague Quarter and cleanse this festering blight from the sky!", "SALUTE" },
    },
  },
}

-- ============================================== 20. NAXXRAMAS (MILITARY) ==
SZ.LINES.naxx_military = {
  social = {
    honorable = {
      { "say", "Well met in the Military Quarter, {pal}. Fallen knights and the Four Horsemen await - steel meets steel.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! The Military Quarter! Death knights drilling in formation, Gothik's split room, and the Four Horsemen ahead, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Runeblades hum cold through the Military Quarter, {pal}. Mind-control wards and corner rotations rule this hall.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Military Quarter. Watch the Understudies on Razuvious, hold your side on Gothik, and count marks on Horsemen!", "NOD" },
    },
    grim = {
      { "say", "The Military Quarter, {pal}. Razuvious, Gothik, then the Four Horsemen. Zero room for sloppy footwork.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Ready to crash death knight drill hall here in the Military Quarter?", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Military Quarter, {pal}. May {spirits} guide these fallen knights to honorable rest.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A warrior's proud cheer rings down the Military Quarter! Even the Four Horsemen respect true valor, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle Instructor Razuvious right off that training platform, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright omens gleam across the Military Quarter - may Corrupted Ashbringer and noble spoils await ahead.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep grinning, {pal} - one clean Four Horsemen kill in the Military Quarter puts us in legendary company!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh before Razuvious shouts - the Military Quarter hits harder than iron.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the Four Horsemen paused their corner drills to hear that cheer in the Military Quarter, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our steadfast brotherhood in the Military Quarter and grant us clean victory!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your ranks in the Military Quarter, {pal}. Review the corners and breathe before the horn sounds.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take a pause in the Military Quarter - even death knights take a break between drills!", "NOD" },
    },
    mystic = {
      { "say", "Center your mind in the Military Quarter, {pal}. Calm discipline solves both Gothik's gate and Horsemen marks.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Double-check your rotation corners and tank swaps before we pull the Four Horsemen.", "CHUCKLE" },
    },
    grim = {
      { "say", "Reset clean in the Military Quarter, {pal}. Know your mark count before we step in.", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Quick roll-call breather in the Military Quarter - we have this formation down!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in the Military Quarter, {pal}. {Spirits} steady our resolve before these grim champions.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March into the Military Quarter! Break Razuvious's drill, hold Gothik's hall, and vanquish the Four Horsemen!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge the Military Quarter! Out-brawl Razuvious, crush Gothik's dead, and unhorse all Four Horsemen!", "ROAR" },
    },
    mystic = {
      { "say", "Hold crisp Mind Controls on Razuvious, balance Gothik's twin sides, and rotate strictly on three Horsemen marks!", "POINT" },
    },
    cunning = {
      { "say", "Mind-control clean on Razuvious, manage Gothik's live and dead gates, and NEVER take a fourth mark on Horsemen!", "POINT" },
    },
    grim = {
      { "say", "Into the Military Quarter. Crisp swaps, strict mark counts, drop all Four Horsemen.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Military Quarter, {pal}! Time to teach these death knights a brand-new drill!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, advance through the Military Quarter and grant final peace to the Four Horsemen!", "SALUTE" },
    },
  },
}

-- ============================================== 21. NAXXRAMAS (CONSTRUCT) ==
SZ.LINES.naxx_construct = {
  social = {
    honorable = {
      { "say", "Well met in the Construct Quarter, {pal}. Patchwerk, Grobbulus, and Thaddius test every ounce of our might.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! The Construct Quarter! Stitched-up giants, slime pipes, and Patchwerk itching to play, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Crackling lightning and alchemical slime pulse through the Construct Quarter, {pal}. Mind your charges on Thaddius.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Construct Quarter. Watch the Frogger slime run after Patchwerk and know your left from right on Thaddius!", "NOD" },
    },
    grim = {
      { "say", "The Construct Quarter, {pal}. Heavy swings, green slime, polarity shifts. Stay awake.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Watch your step in the Construct Quarter - Patchwerk just wants to play, very violently!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Construct Quarter, {pal}. May {spirits} deliver these twisted constructs into quiet rest.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A mighty cheer shakes the Construct Quarter! Neither Hateful Strike nor lightning can break our raid, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every slime vat from Patchwerk's bridge straight to Thaddius, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Charged omens spark bright in the Construct Quarter - may flawless polarity bring towering power.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep grinning, {pal} - survive the slime Frogger gauntlet without a wipe and the Construct Quarter is ours!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh before Thaddius flips polarity - one wrong jump fries the room.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Positive on the left, negative on the right, and good laughs all across the Construct Quarter, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our united hearts amid the cold steel and lightning of the Construct Quarter!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your footing clear of the slime channels in the Construct Quarter, {pal}. Full strength before Patchwerk.", "NOD" },
    },
    boisterous = {
      { "say", "Wipe the slime off your boots, {pal}! Steady up before we jump that Thaddius ledge!", "NOD" },
    },
    mystic = {
      { "say", "Ground your energy in the Construct Quarter, {pal}. Clear focus masters both Grobbulus's clouds and Thaddius's sparks.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Top off tanks and healers before Patchwerk - Hateful Strikes come fast and nonstop.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up and breathe in the Construct Quarter, {pal}. Do not miss the jump to Thaddius.", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Quick breather in the Construct Quarter - double-check your plus and minus signs!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in the Construct Quarter, {pal}. {Spirits} calm the storm inside these grim laboratories.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Drive deep into the Construct Quarter! Withstand Patchwerk, clear Grobbulus and Gluth, and silence Thaddius!", "SALUTE" },
    },
    boisterous = {
      { "say", "Meet Patchwerk head-on! Dodge the slime blobs, kite Gluth's zombies, and blow Thaddius's fuses!", "ROAR" },
    },
    mystic = {
      { "say", "Pour steady heals through Patchwerk's strikes, drop Grobbulus clouds cleanly, and respect Thaddius's polarity!", "POINT" },
    },
    cunning = {
      { "say", "Burn Patchwerk hard, time the slime gauntlet clean, kite Gluth's chow, and NEVER cross charges on Thaddius!", "POINT" },
    },
    grim = {
      { "say", "Into the Construct Quarter. Heavy heals on Patchwerk, clean kiting on Gluth, sharp polarity on Thaddius.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Construct Quarter, {pal}! Patchwerk wants to play - let us show how {folk} play back!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, march through the Construct Quarter and free the anguished souls bound inside Thaddius!", "SALUTE" },
    },
  },
}

-- ============================================== 22. NAXXRAMAS (FROSTWYRM) ==
SZ.LINES.naxx_frostwyrm = {
  social = {
    honorable = {
      { "say", "We stand at the summit of Naxxramas - Frostwyrm Lair itself, {pal}. Honor to face Sapphiron and Kel'Thuzad beside you.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Frostwyrm Lair! A frozen bone dragon, the Archlich's throne, and the coldest wind in Azeroth, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Biting frost binds the bones of Sapphiron's Lair, {pal}. Just past these ice blocks waits Kel'Thuzad's Chamber.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Frostwyrm Lair. Frost resist gear on, hide behind the ice blocks on Sapphiron, and spread tight for Kel'Thuzad!", "NOD" },
    },
    grim = {
      { "say", "Frostwyrm Lair, {pal}. Sapphiron first, Kel'Thuzad last. Everything we worked for ends in this chamber.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Brrr - hope you packed warm mittens for Sapphiron's Lair and Kel'Thuzad's parlor!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you inside Frostwyrm Lair, {pal}. May {spirits} keep our hearts blazing against this final winter.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Our proud cheer thaws even the eternal ice of Frostwyrm Lair! Legends are forged right here, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to crack every icicle hanging over Kel'Thuzad's Chamber, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A radiant omen shines in Sapphiron's Lair - Atiesh splinters and crowning glory await our triumph.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep smiling, {pal} - Kel'Thuzad's loot table inside this chamber is worth every single frost potion!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in Frostwyrm Lair - once Sapphiron takes flight, only the ice blocks save you.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Mr. Bigglesworth would purr at the spirit of this crew inside Frostwyrm Lair, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our fellowship at the pinnacle of Frostwyrm Lair and crown our stand with light!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your breath inside Frostwyrm Lair, {pal}. Check frost wards and flasks before we wake Sapphiron.", "NOD" },
    },
    boisterous = {
      { "say", "Stamp the frost off your boots, {pal}! Take five - Kel'Thuzad has waited years and can wait a minute more!", "NOD" },
    },
    mystic = {
      { "say", "Center your focus against the glacial chill of Sapphiron's Lair, {pal}. Calm minds read every Frost Blast cleanly.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Check Frost Protection potions, decurse assignments, and kick teams before Kel'Thuzad's Chamber.", "CHUCKLE" },
    },
    grim = {
      { "say", "Top off and check frost gear in Frostwyrm Lair, {pal}. Zero careless pulls at the summit.", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Warm your hands for a second in Frostwyrm Lair before we thaw out the Archlich!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in Frostwyrm Lair, {pal}. {Spirits} warm every steadfast soul facing the coldest dark.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Stand unbroken in Frostwyrm Lair! Shatter Sapphiron's winter and cast Kel'Thuzad down from this citadel!", "SALUTE" },
    },
    boisterous = {
      { "say", "Shatter the skeletal wyrm and storm Kel'Thuzad's Chamber! Frostwyrm Lair belongs to us tonight!", "ROAR" },
    },
    mystic = {
      { "say", "Shelter behind the frozen ice blocks when Sapphiron rises, then interrupt every Frostbolt in Kel'Thuzad's Chamber!", "POINT" },
    },
    cunning = {
      { "say", "Hide behind ice blocks on Sapphiron's Frost Breath, spread ten yards for Kel'Thuzad's Frost Blast, and dodge Void Zones!", "POINT" },
    },
    grim = {
      { "say", "Ice blocks on Sapphiron. Kicks and spacing on Kel'Thuzad. End Naxxramas right here.", "ROAR" },
    },
    jovial = {
      { "say", "Final bosses in Frostwyrm Lair, {pal}! Dodge the ice bombs, kick the Archlich, and claim Naxxramas!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, break Sapphiron's frozen sorrow and end Kel'Thuzad's dark dominion over Azeroth!", "SALUTE" },
    },
  },
}

-- ============================================== 23. MOLTEN CORE (DEPTHS) ==
SZ.LINES.mc_depths = {
  social = {
    honorable = {
      { "say", "We stand before Ragnaros' Lair, {pal}. The Firelord's magma ring burns bright - hold your ground.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Ragnaros' Lair at last! Nothing beats standing on a ring of lava waiting for the Firelord to pop up, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Primordial flame swirls around the Firelord's Throne, {pal}. Majordomo's summoning stirs the deep magma.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Ragnaros' Lair. Spread wide on the basalt ledges so Wrath of Ragnaros does not send us swimming!", "NOD" },
    },
    grim = {
      { "say", "Firelord's Throne ahead, {pal}. Fire pots ready, backs to the rock, eyes on the lava.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Ragnaros' Lair - mind the boiling moat, the water is a bit spicy!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you at Ragnaros' Lair, {pal}. May {spirits} shield our souls against the Firelord's fury.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Our bold cheer rises higher than the magma plumes of Ragnaros' Lair! Glory awaits this raid, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to make Majordomo Executus wake Ragnaros early again, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A glowing omen circles the Firelord's Throne - may Sulfuras's Eye and tier crowns reward our triumph.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep grinning, {pal} - one Eye of Sulfuras from Ragnaros' Lair makes every fire potion worth double!", "CHUCKLE" },
    },
    grim = {
      { "say", "Smile before the Firelord rises - nobody grins while flying into the lava.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Ragnaros paused mid-speech to hear a cheer like that in the Firelord's Throne, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our steadfast joy here at the fiery brink of Ragnaros' Lair!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your footing on the solid basalt of Ragnaros' Lair, {pal}. Refresh fire wards before the call.", "NOD" },
    },
    boisterous = {
      { "say", "Brush the ash off your shoulders, {pal}! Take five - the Firelord is still napping down in the magma!", "NOD" },
    },
    mystic = {
      { "say", "Draw cool calm beside the Firelord's Throne, {pal}. Measured poise endures the fiercest blaze.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Pre-pop Greater Fire Protection potions and check your knockback ledges before the pull.", "CHUCKLE" },
    },
    grim = {
      { "say", "Check fire pots and positioning at Ragnaros' Lair, {pal}. Do not land in the lava.", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Grab a cool drink at Ragnaros' Lair - it is roasting hot in this lava bowl!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease beside the Firelord's Throne, {pal}. {Spirits} cool our brows before the final trial.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Face the Firelord's Throne! Endure the magma blasts, banish the Sons of Flame, and cast Ragnaros back!", "SALUTE" },
    },
    boisterous = {
      { "say", "Wake the Firelord in Ragnaros' Lair! Dodge the knockbacks, smash the fire elementals, and douse Sulfuras!", "ROAR" },
    },
    mystic = {
      { "say", "Hold your spacing around Ragnaros' Lair! Control the Sons of Flame with frost and stun before they drain our mana!", "POINT" },
    },
    cunning = {
      { "say", "Melee out before Wrath of Ragnaros, ranged spread clean, and burn the Firelord down before submerge!", "POINT" },
    },
    grim = {
      { "say", "Hold the rock ledges of Ragnaros' Lair. Watch knockback timers, burn the adds, drown the Firelord.", "ROAR" },
    },
    jovial = {
      { "say", "Too soon? Never too soon, {pal}! Let us send Ragnaros right back into the lava tub!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, stand fast at the Firelord's Throne and return Ragnaros to the elemental deep!", "SALUTE" },
    },
  },
}

-- ============================================== 24. BLACKWING LAIR (LABS) ==
SZ.LINES.bwl_labs = {
  social = {
    honorable = {
      { "say", "Well met in the Crimson Laboratories, {pal}. Nefarian's twisted brood awaits along the Halls of Strife.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! The Crimson Laboratories! Goblin technicians tossing bombs, Suppression traps, and drakes around every corner, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Draconic alchemy and shadowflame saturate the Crimson Laboratories, {pal}. Even the air tastes of chromatic experiments.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Crimson Laboratories. Watch those goblin technician packs, keep Onyxia Scale Cloaks handy, and brew flasks at the lab!", "NOD" },
    },
    grim = {
      { "say", "Halls of Strife and Crimson Laboratories ahead, {pal}. Watch the ledges, watch Shadow Flame, stay alive.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Anyone need to craft a flask in the Crimson Laboratories while we dodge goblin dynamite?", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you inside the Crimson Laboratories, {pal}. May {spirits} spare us from Nefarian's cruel craft.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A triumphant cheer rings down the Halls of Strife! Not even Nefarian's drakes can halt our march, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to make every goblin technician in the Crimson Laboratories drop those bombs!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright omens shimmer through the Crimson Laboratories - may Tier Two relics and Sandglass drops favor us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep grinning, {pal} - Elementium Ore and Chromaggus loot right up these stairs pay for everything!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the grin in the Laboratories - Firemaw's hallway wipes careless raids in seconds.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Best alchemy lab in Azeroth - sure, there are three angry dragons next door, yet the vibe is unbeatable, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our united courage through the Halls of Strife and up to Nefarian's Lair!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your line behind the doorway of the Crimson Laboratories, {pal}. Check scale cloaks before we pull.", "NOD" },
    },
    boisterous = {
      { "say", "Brush the goblin soot off, {pal}! Take five in the Halls of Strife before we tackle the next drake!", "NOD" },
    },
    mystic = {
      { "say", "Reset your flame stacks and calm your breath in the Crimson Laboratories, {pal}. Patience tames every drake.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Equip your Onyxia Scale Cloak, stock Hourglass Sand, and watch the Dragonmaw packs.", "CHUCKLE" },
    },
    grim = {
      { "say", "Drop your Flame Buffet stacks and mend in the Laboratories, {pal}. Scale cloaks on.", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Quick breather behind the corner in the Crimson Laboratories - zero Shadow Flame here!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in the Crimson Laboratories, {pal}. {Spirits} restore our calm between draconic storms.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Advance through the Crimson Laboratories! Break Firemaw, Chromaggus, and storm Nefarian's Lair!", "SALUTE" },
    },
    boisterous = {
      { "say", "Blast the goblin technicians and charge through the Halls of Strife! Nefarian's Lair is next!", "ROAR" },
    },
    mystic = {
      { "say", "Use the stone corners of the Crimson Laboratories to break Firemaw's Flame Buffet, and dispel Chromaggus fast!", "POINT" },
    },
    cunning = {
      { "say", "Watch the Suppression traps, line-of-sight Firemaw's buffet, tranquilize Flamegor, and keep scale cloaks on for Nefarian!", "POINT" },
    },
    grim = {
      { "say", "Clean corners in the Laboratories. Scale cloaks on, dispels sharp, push straight to Nefarian's Lair.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Crimson Laboratories, {pal}! Watch the dragon breath and let us go topple Nefarian!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, march through the Crimson Laboratories and end Nefarian's wicked experiments for good!", "SALUTE" },
    },
  },
}

-- ============================================== 25. ZUL'GURUB (ALTAR) ==
SZ.LINES.zg_altar = {
  social = {
    honorable = {
      { "say", "Well met below the Altar of the Blood God, {pal}. Climb these crimson steps with steadfast resolve.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! The Altar of the Blood God! Jungle drums pounding, serpents hissing, and Hakkar perched right up top, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Dark loa blood-magic thrums around the Altar of the Blood God and the Edge of Madness, {pal}. Keep your mind shielded.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Altar of the Blood God. Clear the five high priests first, or Hakkar keeps every nasty aspect!", "NOD" },
    },
    grim = {
      { "say", "Altar of the Blood God ahead, {pal}. Watch the Sons of Hakkar and spread clean.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Quite a climb up the Altar of the Blood God - hope Hakkar appreciates the visit!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you before the Altar of the Blood God, {pal}. May {spirits} guard us from the Soulflayer's hunger.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A fierce cheer rings over the Altar of the Blood God! Even the Soulflayer cannot dim our spirit, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh louder than every Gurubashi war drum around the Temple of Bethekk and the Altar, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright omens circle the Altar of the Blood God - may the Heart of Hakkar and rare idols bless our raid.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep smiling, {pal} - Heart of Hakkar, idols, and jungle mounts make every step up this altar pay off!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh on the steps - once Hakkar pulls Blood Siphon, nobody jokes.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the blood-trolls at the Edge of Madness heard a laugh that grand, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joyful courage before the ancient stones of the Altar of the Blood God!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath on the lower terrace of the Altar of the Blood God, {pal}. Ready clean before the pull.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take five by the Temple of Bethekk steps - Hakkar is not flying off that perch!", "NOD" },
    },
    mystic = {
      { "say", "Calm your breathing below the Altar of the Blood God, {pal}. Disciplined poison timing beats Blood Siphon.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Check sheep assignments for mind-controlled allies and time the winged serpent poison right.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up on the terrace, {pal}. Keep sheep ready and watch the Corrupted Blood.", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Quick breather on the Altar steps - those Gurubashi stairs are a workout!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease beneath the Altar of the Blood God, {pal}. {Spirits} keep our hearts pure against dark blood.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ascend the Altar of the Blood God! Break Hakkar the Soulflayer and free Zul'Gurub from blood-madness!", "SALUTE" },
    },
    boisterous = {
      { "say", "Storm the Altar of the Blood God! Poison the Soulflayer's siphon and knock Hakkar out of the sky!", "ROAR" },
    },
    mystic = {
      { "say", "Drop a winged serpent right before Blood Siphon on the Altar! Sheep the mind-controlled and keep Corrupted Blood spread!", "POINT" },
    },
    cunning = {
      { "say", "Time the Hakkar serpent poison cloud for Blood Siphon, crowd-control the mind-controls, and claim the Heart of Hakkar!", "POINT" },
    },
    grim = {
      { "say", "Up the Altar of the Blood God. Poison the siphon, control the mind-controls, end Hakkar.", "ROAR" },
    },
    jovial = {
      { "say", "Charge up the Altar of the Blood God, {pal}! Time to serve Hakkar a taste of sour blood!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, climb the Altar of the Blood God and banish the Soulflayer's curse from this jungle!", "SALUTE" },
    },
  },
}

-- ============================================== 26. DEADMINES (IRONCLAD) ==
SZ.LINES.dm_cove = {
  social = {
    honorable = {
      { "say", "Well met in Ironclad Cove, {pal}. A massive Defias warship looms in this cavern - prepare to board!", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Ironclad Cove! A secret pirate juggernaut hidden inside a cave - now THIS is an adventure, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Salt mist and cannon powder hang over Ironclad Cove, {pal}. Edwin VanCleef watches from that high quarterdeck.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Ironclad Cove. Watch Mr. Smite's weapon swaps on the ramp, and do not forget Cookie's stirring rod!", "NOD" },
    },
    grim = {
      { "say", "Ironclad Cove, {pal}. Pirates on the docks, Smite on the gangplank, VanCleef up top.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Ahoy from Ironclad Cove - who knew pirates built a whole battleship underground?", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you along Ironclad Cove, {pal}. May {spirits} steady our footing on these timber docks.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A hearty cheer echoes across Ironclad Cove! The Defias juggernaut will never sail against Westfall, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every cannonball stacked on the deck of Ironclad Cove, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright omen over the dark waters of Ironclad Cove - may Cruel Barb and fine steel reward our boarding.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep grinning, {pal} - Smite's Mighty Hammer and Cruel Barb are waiting right up that gangplank!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh on the dock - VanCleef's rogues love jumping from the shadows.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Cookie dropped the soup ladle hearing a laugh like that in Ironclad Cove, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our bright crew beside the lapping cavern waters of Ironclad Cove!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath on the timber pier of Ironclad Cove, {pal}. Regroup clean before we storm the deck.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Steady your sea legs in Ironclad Cove - those pirates cannot sail anywhere without us!", "NOD" },
    },
    mystic = {
      { "say", "Pause beside the lanterns of Ironclad Cove, {pal}. Calm eyes catch every Defias ambush on the gangplank.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Heal up before boarding the ship - Mr. Smite's stomp stun catches careless groups off guard.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up on the dock in Ironclad Cove, {pal}. Clear the deck slow so nobody falls overboard.", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Quick breather in Ironclad Cove - watch out for rogue parrots while we drink!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease beside the water of Ironclad Cove, {pal}. {Spirits} guide our step onto the ship.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward across Ironclad Cove! Clear the next dockside ramp cleanly and hold formation with honor!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge along the timber docks of Ironclad Cove! Toss the next pack of Defias pirates overboard!", "ROAR" },
    },
    mystic = {
      { "say", "Watch the wooden ramps and dark corners of Ironclad Cove! Cut off the Defias casters on this next pull!", "POINT" },
    },
    cunning = {
      { "say", "Pull the pirate packs off the ramps cleanly in Ironclad Cove, drop the casters first, and keep our footing tight!", "POINT" },
    },
    grim = {
      { "say", "Along the timber docks in Ironclad Cove. Watch the patrols, drop the pirates, clear the next ramp.", "ROAR" },
    },
    jovial = {
      { "say", "All aboard in Ironclad Cove, {pal}! Time to take over this pirate ship and raid the captain's chest!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, board the warship of Ironclad Cove and end the Defias Brotherhood's vengeance!", "SALUTE" },
    },
  },
}

-- ============================================== 27. MARAUDON (FALLS) ==
SZ.LINES.mara_falls = {
  social = {
    honorable = {
      { "say", "Well met beside Earth Song Falls, {pal}. Crystal cascades hide deep peril along Zaetar's Grave.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Earth Song Falls! Sparkling waterfalls, giant stone turtles, and Princess Theradras waiting on that rock island, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Ancient earth-song vibrates through Poison Falls and Zaetar's Grave, {pal}. Primal stone magic runs deep here.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Earth Song Falls. Grab the Scepter shortcut, watch Landslide's trample, and kite Princess Theradras wide!", "NOD" },
    },
    grim = {
      { "say", "Earth Song Falls and Zaetar's Grave ahead, {pal}. Watch the slime pools and the falling rock.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Honestly, Earth Song Falls has the prettiest view of any dungeon in Azeroth - mind the rock elementals!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside Earth Song Falls, {pal}. May {spirits} honor Zaetar's memory beneath these luminous waters.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A clear laugh blends with the roar of Earth Song Falls! May Blackstone Ring and noble spoils grace us, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh louder than the crashing cascades of Earth Song Falls, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright mist shimmers above Zaetar's Grave - a fine omen for rare stone-forged treasures ahead.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep smiling, {pal} - Blackstone Ring from Princess Theradras makes every swim through Maraudon pay off!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the view at Earth Song Falls - Princess Theradras's boulders hit like an avalanche.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Rotgrip the giant croc perked up at a laugh like that in Earth Song Falls, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our serene gladness amidst the glowing waterfalls of Earth Song Falls!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Rest beside the crystal pools of Earth Song Falls, {pal}. Gather strength before we cross to Zaetar's Grave.", "NOD" },
    },
    boisterous = {
      { "say", "Shake the cave mist off, {pal}! Take five by the waterfalls - Princess Theradras can wait!", "NOD" },
    },
    mystic = {
      { "say", "Listen to the rushing cadence of Earth Song Falls, {pal}. Calm minds read every quake before it lands.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Drink full on dry stone before engaging Theradras - nobody likes getting punted into the water.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend up by Earth Song Falls, {pal}. Stay clear of Poison Falls's oozes.", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Take a breather by Earth Song Falls - best waterfall picnic spot underground!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease beside Earth Song Falls, {pal}. {Spirits} wash our fatigue away like clear mountain water.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward past the crystal pools of Earth Song Falls! Clear the next cavern ledge cleanly with honor!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge across Earth Song Falls! Next pack of rumbling rock giants and cavern beasts gets smashed flat!", "ROAR" },
    },
    mystic = {
      { "say", "Watch the rumbling earth elementals beside Earth Song Falls! Keep footing steady and unravel their casts!", "POINT" },
    },
    cunning = {
      { "say", "Clear the cavern shore cleanly beside Earth Song Falls, watch the roaming rock packs, and mind the water's edge!", "POINT" },
    },
    grim = {
      { "say", "Along the pools of Earth Song Falls. Watch your footing on the ledges, drop the elementals, keep moving.", "ROAR" },
    },
    jovial = {
      { "say", "Onward past Earth Song Falls, {pal}! Let us keep rolling along these glowing pools and clear the next ledge!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, step steady beside Earth Song Falls and bring calm to the next cavern passage!", "SALUTE" },
    },
  },
}

-- ======================================= 28. ORGRIMMAR (VALLEY OF STRENGTH) ==
SZ.LINES.org_strength = {
  social = {
    honorable = {
      { "say", "Well met in the Valley of Strength, {pal}. Red sandstone, ringing anvils, and Horde pride fill this quarter.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Look who is strolling past the bank roof in the Valley of Strength - the whole Drag just got louder, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Travelers from every corner of Kalimdor cross paths in the Valley of Strength and the Drag, {pal}. Well met.", "NOD" },
    },
    cunning = {
      { "say", "Fancy catching you by the Valley of Strength auction house. Snagging bargains, or showing off on the bank roof?", "NOD" },
    },
    grim = {
      { "say", "Good to see you in the Valley of Strength, {pal}. Sharpen steel at the forges before we ride.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing beats hanging out by the Orgrimmar bank in the Valley of Strength!", "WAVE" },
    },
    spiritual = {
      { "say", "Blessings upon you in the Valley of Strength, {pal}. May {spirits} honor every strong hand gathered here.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A mighty cheer rings from the Valley of Strength all the way down the Drag! Lok'tar, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every spike on the Orgrimmar bank roof in the Valley of Strength!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright chime of fortune along the Drag - may Onyxia's Rallying Cry bless the Valley of Strength soon.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! May your auctions fly off the board in the Valley of Strength and your world buffs drop right on time!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the cheer in the Valley of Strength while the dragon head hangs high.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! You just made half the crowd jumping on the Valley of Strength bank roof crack a grin, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our glad reunion beneath the red banners of the Valley of Strength!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Rest easy beside the forges of the Valley of Strength, {pal}. Leave the road's dust behind us.", "NOD" },
    },
    boisterous = {
      { "say", "Kick your boots up in the Valley of Strength, {pal}! Grab a skewer down the Drag and take it easy!", "NOD" },
    },
    mystic = {
      { "say", "Let the steady hammer-beat of the Valley of Strength calm your thoughts, {pal}. Rest well between journeys.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Park in the shade along the Drag, sort your bags, and let the world-buff crowd pass.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend armor and restock in the Valley of Strength, {pal}. Save your edge for the field.", "NOD" },
    },
    jovial = {
      { "say", "Take it easy in the Valley of Strength, {pal}! Plenty of room on the bank roof to catch our breath!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in the Valley of Strength, {pal}. {Spirits} grant shelter beneath these iron walls.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Rallying Cry won and gear honed in the Valley of Strength! March forth with pride!", "SALUTE" },
    },
    boisterous = {
      { "say", "Hop off the Valley of Strength bank roof! Buffs are hot, spirits are high - time to smash something!", "ROAR" },
    },
    mystic = {
      { "say", "The dragon head's blessing hums across the Valley of Strength! Step out and seize our destiny!", "POINT" },
    },
    cunning = {
      { "say", "Consumables bought in the Drag, gear mended at the forges - let us roll out before buffs tick down!", "POINT" },
    },
    grim = {
      { "say", "Done waiting in the Valley of Strength. Weapons drawn, head for the gate.", "ROAR" },
    },
    jovial = {
      { "say", "Last call in the Valley of Strength, {pal}! Time to take this Horde pride out on an adventure!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} blessing our banners in the Valley of Strength, we ride out fearless!", "SALUTE" },
    },
  },
}

-- ======================================== 29. ORGRIMMAR (CLEFT OF SHADOW) ==
SZ.LINES.org_cleft = {
  social = {
    honorable = {
      { "say", "Well met in the Cleft of Shadow, {pal}. Keep your wits sharp in these dark cavern alcoves.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Down in the Cleft of Shadow! Warlocks, rogues, and Ragefire Chasm rumbling right under our boots, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Fel embers and whispered secrets drift through the Cleft of Shadow, {pal}. Strange magic gathers beneath Orgrimmar.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Cleft of Shadow. Best spot in Orgrimmar for poisons, portals, and quiet deals out of sight.", "NOD" },
    },
    grim = {
      { "say", "Cleft of Shadow, {pal}. Watch the warlock trainers and mind the chasm ledge.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Cozy down here in the Cleft of Shadow - nothing like lava glow and shifty neighbors!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you within the Cleft of Shadow, {pal}. May {spirits} keep our hearts clear amid fel whispers.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Bright cheer warms even the dim stone caves of the Cleft of Shadow! Well met, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to echo straight down into Ragefire Chasm from the Cleft of Shadow, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "An unexpected spark of mirth in the Cleft of Shadow - even the shadow trainers paused to listen.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! Nothing beats a sly laugh down in the Cleft of Shadow where nobody asks too many questions.", "CHUCKLE" },
    },
    grim = {
      { "say", "A quiet grin fits the Cleft of Shadow - keep it low near the warlocks.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the grumpy imps in the Cleft of Shadow cracked a smile at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our warm mirth even inside the shadowed caverns of the Cleft of Shadow!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath in the cool shade of the Cleft of Shadow, {pal}. Calm counsel serves us well.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Cool off down in the Cleft of Shadow away from the Durotar sun!", "NOD" },
    },
    mystic = {
      { "say", "Gather stillness beside the purple torches of the Cleft of Shadow, {pal}. Quiet reflection sharpens craft.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Restock poisons, check the trainers in the Cleft of Shadow, and take your time.", "CHUCKLE" },
    },
    grim = {
      { "say", "Unwind in the Cleft of Shadow, {pal}. Fewer eyes down here.", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Nice cool cavern shade down here in the Cleft of Shadow!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in the Cleft of Shadow, {pal}. {Spirits} guide our path even underground.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Step up from the Cleft of Shadow! Whether into Ragefire Chasm or far beyond, we march with honor!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out of the Cleft of Shadow and into the fray! Show Azeroth what hides beneath Orgrimmar!", "ROAR" },
    },
    mystic = {
      { "say", "Wards charged and dark craft studied in the Cleft of Shadow! Step forth and bend the battle!", "POINT" },
    },
    cunning = {
      { "say", "Blades oiled and portals primed in the Cleft of Shadow - time to strike from the dark and claim the loot!", "POINT" },
    },
    grim = {
      { "say", "Done skulking in the Cleft of Shadow. Into the fire.", "ROAR" },
    },
    jovial = {
      { "say", "Up and out of the Cleft of Shadow, {pal}! Adventure is waiting right outside this cave!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guarding our resolve, rise from the Cleft of Shadow and meet the fight!", "SALUTE" },
    },
  },
}

-- ============================================== 30. ORGRIMMAR (SPIRITS) ==
SZ.LINES.org_spirits = {
  social = {
    honorable = {
      { "say", "Well met in the Valley of Spirits, {pal}. Darkspear masks and Horde banners stand proud above us.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Right through the heart of the Valley of Spirits - Darkspear masks and thundering drums, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Carved totems and sweet incense scent the Valley of Spirits, {pal}. Ancient counsel lives here.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Valley of Spirits. Quietest corner in Orgrimmar, and the Darkspear miss nothing that walks past.", "NOD" },
    },
    grim = {
      { "say", "Valley of Spirits, {pal}. Stand straight and mind the Darkspear masks. They are watching.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Always good vibes down by the Darkspear huts in the Valley of Spirits!", "WAVE" },
    },
    spiritual = {
      { "say", "Blessings upon you in the Valley of Spirits, {pal}. May {spirits} speak kindly beside these totems.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer rises between the huts of the Valley of Spirits! Honor to the Horde, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every Darkspear mask in the Valley of Spirits!", "LAUGH" },
    },
    mystic = {
      { "say", "Warm omens curl like sage smoke across the Valley of Spirits - may bright fortune follow our path.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! Best quiet spot in the Valley of Spirits to enjoy a laugh without bank-roof crowds.", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the calm cheer in the Valley of Spirits - rare enough before the next war march.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! The Darkspear drums in the Valley of Spirits just picked up a livelier beat for that laugh, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joyful fellowship amid the totems of the Valley of Spirits!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Rest easy by the waters of the Valley of Spirits, {pal}. Wise leaders mend their strength before marching.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Kick back by the Darkspear fires in the Valley of Spirits and take it easy!", "NOD" },
    },
    mystic = {
      { "say", "Let the gentle chant of the Valley of Spirits soothe your mind, {pal}. Wisdom blooms in quiet moments.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Nice peaceful corner here in the Valley of Spirits to sort gear and breathe.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quiet in the Valley of Spirits, {pal}. Save your strength for the frontline.", "NOD" },
    },
    jovial = {
      { "say", "Take it easy in the Valley of Spirits, {pal}! Best spot in Orgrimmar to unwind with friends!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in the Valley of Spirits, {pal}. {Spirits} watch gently over these sacred totems.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Oaths sworn beside the totems of the Valley of Spirits! March forth for honor and glory!", "SALUTE" },
    },
    boisterous = {
      { "say", "Sound the drums in the Valley of Spirits! Warchief's blessing is up - let us charge!", "ROAR" },
    },
    mystic = {
      { "say", "The old ones of the Valley of Spirits answer our call! Step forward and claim victory!", "POINT" },
    },
    cunning = {
      { "say", "Packs sorted and blessings caught in the Valley of Spirits - move fast and make every minute count!", "POINT" },
    },
    grim = {
      { "say", "Salute the ancestors and move out. Battle waits past the Valley of Spirits.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from the Valley of Spirits, {pal}! Let us make the Warchief proud out there!", "CHEER" },
    },
    spiritual = {
      { "say", "Blessed by {spirits} in the Valley of Spirits, we march out united and unyielding!", "SALUTE" },
    },
  },
}

-- ===================================== 31. UNDERCITY (THE APOTHECARIUM) ==
SZ.LINES.uc_apothecarium = {
  social = {
    honorable = {
      { "say", "Well met in the Apothecarium, {pal}. Tread carefully past those bubbling green vats and Forsaken banners.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! The Apothecarium! Glowing green slime rivers, bubbling flasks, and not a single safety railing in sight, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Alchemical vapors rise thick from the Apothecarium, {pal}. Potent craft brews beneath Lordaeron.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Undercity's Apothecarium. Watch your cloak near the green canals - that goo eats right through wool.", "NOD" },
    },
    grim = {
      { "say", "The Apothecarium, {pal}. Keep your boots out of the slime and mind the elevators.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Smell that? Either the Apothecarium brewed a new plague or dinner is burning!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beneath the arches of the Apothecarium, {pal}. May {spirits} temper dark alchemy with mercy.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Warm cheer echoes bravely through the green-lit vaults of the Apothecarium! Well met, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to make every glass beaker rattle along the Apothecarium shelves, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright chime across the Apothecarium - may potent brews and fine fortune bless us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! Survive the Undercity elevators with all your bones intact and the day is already a win!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the chuckle in the Apothecarium - these vats rarely hear a genuine laugh.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Master Apothecary Faranell cracked a bony grin down in the Apothecarium, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our living mirth beneath the vaulted crypts of the Apothecarium!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Rest calmly clear of the glowing vats in the Apothecarium, {pal}. Take your time before the next ride.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take a pause in the Apothecarium - just do not drink anything glowing green!", "NOD" },
    },
    mystic = {
      { "say", "Settle your nerves near the vats, {pal}. Calm focus unravels even the sharpest fumes.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Brew your potions in the Apothecarium, skip the suspicious flasks, and take five.", "CHUCKLE" },
    },
    grim = {
      { "say", "Restock vials in the Apothecarium, {pal}. Wait for the elevator door instead of jumping.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather by the Apothecarium bridges - watch your step over the slime!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease beneath these ancient stones of the Apothecarium, {pal}. {Spirits} keep us steady.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Flasks brewed in the Apothecarium and blades honed for the road! Ride forth with resolve!", "SALUTE" },
    },
    boisterous = {
      { "say", "Up the Undercity elevators from the Apothecarium! Potions packed - time to unleash havoc!", "ROAR" },
    },
    mystic = {
      { "say", "Elixirs distilled in the Apothecarium and bags packed for the road! Step forth to battle!", "POINT" },
    },
    cunning = {
      { "say", "Bags loaded with fresh potions from the Apothecarium - let us ride out and put them to profitable use!", "POINT" },
    },
    grim = {
      { "say", "Out of the Apothecarium and into the fight. Our enemies will not like what we brewed.", "ROAR" },
    },
    jovial = {
      { "say", "Time to leave the glowing green vats of the Apothecarium behind, {pal}! Let us go make some noise!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding us out from the vaults of Undercity, march forward with clear purpose!", "SALUTE" },
    },
  },
}

-- ========================================= 32. THUNDER BLUFF (THE RISES) ==
SZ.LINES.tb_rises = {
  social = {
    honorable = {
      { "say", "Well met high upon {subzone}, {pal}. The clean wind of Mulgore sweeps every bridge of Thunder Bluff.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Up on the high rise of Thunder Bluff! Best view in all of Kalimdor - just do not lean too far over the rope bridge, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Starlight and clear mountain air bless the high mesas of Thunder Bluff, {pal}. Ancient wisdom rests on these rises.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Thunder Bluff's rises. Everything from forge to mailbox sits within ten paces - smartest city layout in Azeroth!", "NOD" },
    },
    grim = {
      { "say", "High above the plains on {subzone}, {pal}. Good ground to catch a quiet pause before moving on.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Lovely day up on {subzone} - mind the elevator ledges on your way down!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you upon the high rise, {pal}. May {spirits} fill your heart with the calm of these mesas.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer carries clear across the high rise and Mulgore's plains! Well met, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough for every wind rider circling the high rise to hear us, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright omens ride the high drafts over Thunder Bluff - may clean fortune attend every journey ahead.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! Quiet auction house, crisp view from the high rise, and zero bank-roof chaos!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the rare peace up on the high rise - the wilds below stay loud enough.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! That laugh floated clean across the rope bridges of Thunder Bluff, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joyous fellowship high upon the sacred mesas of Thunder Bluff!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Rest gently upon {subzone}, {pal}. Let the wide sky of Mulgore mend every weary shoulder.", "NOD" },
    },
    boisterous = {
      { "say", "Take a load off on {subzone}, {pal}! Nothing restores the spirit like fresh mesa air!", "NOD" },
    },
    mystic = {
      { "say", "Take in the clear air of {subzone}, {pal}. Serenity returns quickly so close to the clouds.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Rest easy on {subzone} - just wait for the mesa lift instead of testing gravity.", "CHUCKLE" },
    },
    grim = {
      { "say", "Unwind upon {subzone}, {pal}. The plains stay quiet up here.", "NOD" },
    },
    jovial = {
      { "say", "Take it easy on {subzone}, {pal}! Best place in Azeroth to kick back and watch the clouds drift by!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace upon {subzone}, {pal}. {Spirits} cradle every tired soul beneath these painted totems.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Blessings asked and weapons ready atop {subzone}! Descend to glory, {pal}!", "SALUTE" },
    },
    boisterous = {
      { "say", "Grab a wind rider off {subzone}! Rested, fed, and itching for a proper fight!", "ROAR" },
    },
    mystic = {
      { "say", "{subzone} has sharpened our vision! Step down from the mesas and meet our fate!", "POINT" },
    },
    cunning = {
      { "say", "Bags sorted on {subzone}, flasks packed - hop the wyvern and let us go earn some treasure!", "POINT" },
    },
    grim = {
      { "say", "Time to leave {subzone} behind. Down the lift and back to the fight.", "ROAR" },
    },
    jovial = {
      { "say", "Off the mesa of {subzone}, {pal}! Let us carry a bit of Thunder Bluff calm into the next brawl!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} blessing us from {subzone}, we march forth in harmony and strength!", "SALUTE" },
    },
  },
}

-- ========================================== 33. STORMWIND (DISTRICTS) ==
SZ.LINES.sw_districts = {
  social = {
    honorable = {
      { "say", "Well met beneath Stormwind's blue banners, {pal}. The white stone walls stand proud today.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Look who strolled across Stormwind's stone bridges - the whole city just got livelier, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Blue tiled roofs and lantern light reflect across Stormwind's stone waterways, {pal}. Old wards watch quietly.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Stormwind's broad avenues, {pal}. Keep your purse tucked and your ears open for good bargains!", "NOD" },
    },
    grim = {
      { "say", "Stormwind's walls keep the trouble outside, {pal}. Keep your kit mended before we ride out.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Just hopping Stormwind's stone bridges and enjoying the grand city sights today!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beneath Stormwind's white spires, {pal}. May {spirits} bless these quiet stone bridges.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A noble cheer echoes across Stormwind's white stone bridges! Well met, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to shake every golden lion banner in Stormwind, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright omens shimmer along Stormwind's blue spires - may fair winds follow every step.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! May your coin purse grow heavy and Stormwind's guards stay cheerful!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Stormwind's walls - the road outside the gate stays rough enough.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the stone lions flanking Stormwind's gates wanted to smile at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joyful reunion beneath the golden bells of Stormwind!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Rest easy inside Stormwind's white stone walls, {pal}. Leave the road's fatigue behind the gates.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Grab a warm pastry along Stormwind's cobbles and kick your boots up!", "NOD" },
    },
    mystic = {
      { "say", "Let Stormwind's quiet stone courtyards steady your mind, {pal}. Peace restores sharp craft.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Mend your gear inside Stormwind, top off supplies, and take a relaxed pause.", "CHUCKLE" },
    },
    grim = {
      { "say", "Restock and mend inside Stormwind, {pal}. Save the grit for past the gates.", "NOD" },
    },
    jovial = {
      { "say", "Take it easy beneath Stormwind's blue roofs, {pal}! Nothing beats a calm pause inside the walls!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease inside Stormwind's walls, {pal}. {Spirits} grant quiet renewal behind strong stone.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Banners raised high across Stormwind's gates! Ride past the white walls with honor!", "SALUTE" },
    },
    boisterous = {
      { "say", "Gear mended and packs strapped tight inside Stormwind - time to roll out and fight!", "ROAR" },
    },
    mystic = {
      { "say", "Wards fresh and preparations set inside Stormwind! Step beyond the city bridges to victory!", "POINT" },
    },
    cunning = {
      { "say", "Bags cleared and supplies tucked tight inside Stormwind - let us head out and claim real spoils!", "POINT" },
    },
    grim = {
      { "say", "Done resting inside Stormwind's walls. Out the great gates and into battle.", "ROAR" },
    },
    jovial = {
      { "say", "Time to trade Stormwind's cobbles for adventure, {pal}! Last one to the gryphon roost buys drinks!", "CHEER" },
    },
    spiritual = {
      { "say", "Blessed within Stormwind's white walls, we march forth with {spirits} guarding every step!", "SALUTE" },
    },
  },
}

-- ============================================ 34. IRONFORGE (GREAT FORGE) ==
SZ.LINES.if_forge = {
  social = {
    honorable = {
      { "say", "Well met beside the Great Forge, {pal}. Molten iron and ancient stone stand unbroken inside Ironforge.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Feel the roar of the Great Forge! Sparks flying, anvils ringing, and cold stout nearby, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Runes of the old dwarven smiths ring the Great Forge, {pal}. Deep craft endures here.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Great Forge. Mind the lava pit in the middle and watch out for stray sparks!", "NOD" },
    },
    grim = {
      { "say", "The Great Forge, {pal}. Solid rock overhead and fresh-tempered steel at hand.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing keeps the Dun Morogh chill away like standing next to the Great Forge!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the Great Forge, {pal}. May {spirits} bless the craft and wisdom of these mountain halls.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A mighty cheer rings louder than every hammer striking the Great Forge! Well met, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every anvil around the Great Forge!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright sparks leap from the Great Forge - a splendid omen for our journey.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! Warm anvils at the Great Forge and prime bargains right by the bridge!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the warm cheer by the Great Forge - Dun Morogh's snow outside bites fast.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the old hammers racked by the Great Forge rattled at that laugh, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our hearty mirth beneath the glowing dome of the Great Forge!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Warm your hands near the Great Forge, {pal}. Good dwarven stone keeps the winter wind far away.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Kick back by the Great Forge anvils and thaw the frost off your boots!", "NOD" },
    },
    mystic = {
      { "say", "Let the steady orange glow of the Great Forge calm your spirit, {pal}. Even mountain stone rests.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Grab a quick repair by the Great Forge and take five.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend plate at the Great Forge, {pal}. Keep gear tight before we step back into the snow.", "NOD" },
    },
    jovial = {
      { "say", "Take it easy beside the Great Forge, {pal}! Just do not lean on a glowing anvil while we chat!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease beside the Great Forge, {pal}. {Spirits} warm every weary traveler under the mountain.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Blades tempered at the Great Forge and courage steady! March out from Ironforge to glory!", "SALUTE" },
    },
    boisterous = {
      { "say", "Axes fresh off the Great Forge - let us roll out and crack some skulls!", "ROAR" },
    },
    mystic = {
      { "say", "Steel sharp from the Great Forge and packs full! Onward to battle!", "POINT" },
    },
    cunning = {
      { "say", "Tools oiled and steel sharp at the Great Forge - hop the tram or gryphon and let us move!", "POINT" },
    },
    grim = {
      { "say", "Done warming up by the Great Forge. Out through the mountain gates.", "ROAR" },
    },
    jovial = {
      { "say", "Last spark at the Great Forge, {pal}! Time to take this dwarven grit out into the wilds!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} steadying our craft from the Great Forge, we march forth unshaken!", "SALUTE" },
    },
  },
}

-- ======================================= 35. DARNASSUS (TEMPLE OF THE MOON) ==
SZ.LINES.darn_temple = {
  social = {
    honorable = {
      { "say", "Well met beneath the Temple of the Moon, {pal}. Silver starlight and ancient boughs keep quiet watch here.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Strolling past the Temple of the Moon - quietest city in Azeroth until we show up, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Moonwell light ripples calmly across the Temple of the Moon, {pal}. Ancient grace lingers here.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Temple of the Moon. Skip the crowded capitals and enjoy the peaceful moonwells.", "NOD" },
    },
    grim = {
      { "say", "The Temple of the Moon, {pal}. Quiet ground before the next march.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing like purple boughs and silver pools around the Temple of the Moon!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the Temple of the Moon, {pal}. May {spirits} bless these timeless silver waters.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A graceful cheer echoes across the marble steps of the Temple of the Moon! Well met, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to make every sleepy owl by the Temple of the Moon ruffle its feathers, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Silver omens shimmer on the pools of the Temple of the Moon - may tranquil fortune guide our next delve.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! The Temple of the Moon has the calmest steps and moonwells on all of Kalimdor!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the gentle grin by the Temple of the Moon - tranquility never lasts long.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the ancient priestesses of the Temple of the Moon paused to appreciate that laugh, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our bright fellowship beneath the serene canopy of the Temple of the Moon!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Rest gently beside the Temple of the Moon, {pal}. Let these silver waters restore your strength.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take five by the temple pool - even wild fighters deserve a quiet pause!", "NOD" },
    },
    mystic = {
      { "say", "Draw calm breath beside the moonwells of the Temple of the Moon, {pal}. Clarity blooms under ancient leaves.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Unwind in the Temple of the Moon, sort your satchels, and enjoy the quiet.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quiet in the Temple of the Moon, {pal}. The wilds wait beyond the portal.", "NOD" },
    },
    jovial = {
      { "say", "Take it easy around the Temple of the Moon, {pal}! Most relaxing shade in the whole world!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace before the Temple of the Moon, {pal}. {Spirits} mend weary hearts beside still waters.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Blessed at the Temple of the Moon and poised for the road! Step forth with noble resolve!", "SALUTE" },
    },
    boisterous = {
      { "say", "Enough peaceful strolling by the Temple of the Moon! Through the pink portal and into the fray!", "ROAR" },
    },
    mystic = {
      { "say", "Starlight fills our focus from the Temple of the Moon! Advance beyond Teldrassil and prevail!", "POINT" },
    },
    cunning = {
      { "say", "Supplies packed and buffs fresh - step through the Rut'theran portal and let us roll!", "POINT" },
    },
    grim = {
      { "say", "Done resting in the Temple of the Moon. Blades ready, move out.", "ROAR" },
    },
    jovial = {
      { "say", "Off from the Temple of the Moon, {pal}! Time to take a bit of starlight into our next adventure!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} shining from the Temple of the Moon, we stride forth in calm and courage!", "SALUTE" },
    },
  },
}

-- ==================================== DYNAMIC {subzone} LANDMARK POOL ==
-- Used when standing in any unlisted named landmark (subZone ~= "" and subZone ~= zone), such as The Crossroads,
-- Tarren Mill, Light's Hope Chapel, Gadgetzan, Booty Bay, Raven Hill, or custom dungeon rooms.
-- Zero outdoor-only imagery so it stays safe inside unlisted dungeon/raid sub-zones too.
SZ.GENERIC_SUBZONE = {
  social = {
    honorable = {
      { "say", "Well met here near {subzone}, {pal}. Honor to cross paths on this ground.", "SALUTE" },
      { "emote", "offers a steady salute near {subzone}. \"Good company makes every mile worthwhile.\"", "BOW" },
    },
    boisterous = {
      { "say", "Ha! Look who turned up right here near {subzone} - things just got twice as lively, {pal}!", "WAVE" },
      { "emote", "waves broadly across {subzone}. \"Always better tackling this place with trusty friends!\"", "WAVE" },
    },
    mystic = {
      { "say", "Our threads cross cleanly here near {subzone}, {pal}. Stay mindful of what lingers around us.", "NOD" },
      { "emote", "glances thoughtfully across {subzone} and inclines the head. \"Well met on storied ground.\"", "BOW" },
    },
    cunning = {
      { "say", "Fancy meeting you near {subzone}, {pal}. Keep your wits sharp and watch the corners.", "NOD" },
      { "emote", "gives a smooth nod near {subzone}. \"Smart travelers always know their surroundings.\"", "WAVE" },
    },
    grim = {
      { "say", "Still standing near {subzone}, {pal}. Stay sharp and watch your flank.", "NOD" },
      { "emote", "scans {subzone} with a curt nod. \"Good to have reliable steel right here.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Always a treat bumping into friendly faces here near {subzone}!", "WAVE" },
      { "emote", "grins warmly around {subzone} and waves. \"Glad you are along for this stretch!\"", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you near {subzone}, {pal}. May {spirits} guide our steps across this ground.", "BOW" },
      { "emote", "bows serenely here near {subzone}. \"May kindness walk beside us today.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout laugh rings bright through {subzone}! May fair fortune reward us here, {pal}!", "CHEER" },
      { "emote", "laughs warmly across {subzone}. \"Good cheer strengthens every noble band!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough for every corner of {subzone} to know we are having a grand time, {pal}!", "LAUGH" },
      { "emote", "booms with laughter here near {subzone}. \"To lucky rolls and grand stories!\"", "CHEER" },
    },
    mystic = {
      { "say", "A bright omen echoes gently through {subzone} - may fortune turn kindly for us here.", "CHUCKLE" },
      { "emote", "chuckles softly near {subzone}. \"Mirth lights even the quietest corners of the world.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep smiling near {subzone}, {pal} - may the coin stay heavy and the trouble stay light!", "CHUCKLE" },
      { "emote", "smirks knowingly around {subzone}. \"Good humor is always a winning hand.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh here near {subzone}, {pal} - good moments are worth keeping.", "CHUCKLE" },
      { "emote", "cracks a rare grin near {subzone}. \"Good luck never hurts.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! That laugh just brightened the whole stretch of {subzone}, {pal}!", "LAUGH" },
      { "emote", "chuckles happily near {subzone}. \"Best crew anyone could ask for right here!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our glad fellowship here near {subzone} with warmth and bright fortune!", "CHEER" },
      { "emote", "smiles warmly amid {subzone}. \"Joyful hearts lift every place they touch.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath here near {subzone}, {pal}. No stumble can shake steady companions.", "NOD" },
      { "emote", "gives a calm nod near {subzone}. \"All is well - take the pause you need.\"", "NOD" },
    },
    boisterous = {
      { "say", "No worries at all, {pal}! Take five near {subzone} and we come back twice as strong!", "NOD" },
      { "emote", "stretches out comfortably near {subzone} with a grin. \"Catch your wind, then we roll!\"", "NOD" },
    },
    mystic = {
      { "say", "Still your thoughts a moment near {subzone}, {pal}. Patience restores every ounce of focus.", "NOD" },
      { "emote", "draws a quiet breath near {subzone}. \"Calm minds endure every trial.\"", "BOW" },
    },
    cunning = {
      { "say", "Easy, {pal} - {subzone} is not running off anywhere. Reset clean and carry on.", "CHUCKLE" },
      { "emote", "checks the surroundings of {subzone} with an easy nod. \"All clear for a quick breather.\"", "NOD" },
    },
    grim = {
      { "say", "Patch up and breathe near {subzone}, {pal}. Keep calm and stay ready.", "NOD" },
      { "emote", "gives a flat nod near {subzone}. \"Take a moment. Then we move.\"", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Quick breather here near {subzone} and we are right back at it!", "NOD" },
      { "emote", "offers a friendly smile near {subzone}. \"All good - glad to have you here!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Be at peace near {subzone}, {pal}. {Spirits} watch gently over every moment of rest.", "BOW" },
      { "emote", "inclines the head warmly near {subzone}. \"Rest well - we walk forward together.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward through {subzone}! Stand tall and meet whatever waits ahead!", "SALUTE" },
      { "emote", "steps forward with steady resolve. \"Hold the line through {subzone} - onward!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Charge through {subzone}! Show whatever lurks around the bend how {folk} fight!", "ROAR" },
      { "emote", "pounds a fist down with a fierce grin. \"Ready to stir up some real action in {subzone}!\"", "ROAR" },
    },
    mystic = {
      { "say", "Step forward across {subzone} with sharp focus! Every peril ahead will yield to our craft!", "POINT" },
      { "emote", "gathers focused power with calm poise. \"Eyes keen - onward through {subzone}.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Watch the angles near {subzone}, pull clean, and claim everything worth taking!", "POINT" },
      { "emote", "motions forward with a sharp grin. \"Next pull in {subzone} - tight play, clean finish.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Eyes front near {subzone}. Clear what stands ahead and do not slow down.", "ROAR" },
      { "emote", "steps forward with a flat glare. \"Stay sharp. Clear the next stretch of {subzone}.\"", "NOD" },
    },
    jovial = {
      { "say", "Let us roll through {subzone}, {pal}! Adventure is waiting right up ahead!", "CHEER" },
      { "emote", "grins boldly and waves everyone forward. \"Time to make a story worth telling in {subzone}!\"", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, advance through {subzone} with courage and clarity!", "SALUTE" },
      { "emote", "lifts a resolute gaze ahead. \"Forward through {subzone} in strength - we shall prevail.\"", "NOD" },
    },
  },
}

-- ============================================================ BUILD 46 VOICES ==
-- Adds the 6 Build 46 RP voices (explorer, refined, eccentric, zealous, grizzled, humble)
-- across all 35 Classic sub-zones + GENERIC_SUBZONE (960 unique hand-crafted lines).
local pairs = pairs
local function addVoices(dst, extra)
  if type(dst) ~= "table" then return end
  for grp, byVoice in pairs(extra) do
    local dstGrp = dst[grp]
    if type(dstGrp) == "table" then
      for vKey, list in pairs(byVoice) do
        dstGrp[vKey] = list
      end
    end
  end
end

addVoices(SZ.LINES.strat_live, {
  social = {
    explorer = {
      { "say", "Look at Crusaders' Square beneath these Scarlet banners, {pal}! I am sketching every barricaded archway toward the Bastion!", "WAVE" },
      { "emote", "unfolds a neat street sketch along Market Row. \"Crimson stonework, hidden alleys, prime Living Side exploration!\"", "WAVE" },
    },
    refined = {
      { "say", "Good day in Crusaders' Square, {pal}. Bold crimson tapestries along the Scarlet Bastion, though terribly shrill hosts.", "BOW" },
      { "emote", "adjusts a cuff calmly beside King's Square's cobbles. \"One refuses to drop standards merely for Scarlet zealots.\"", "BOW" },
    },
    eccentric = {
      { "say", "Well met on the Living Side, {pal}! Notice how Scarlet shields clang a full half-step sharper inside Crusaders' Square?", "WAVE" },
      { "emote", "peers eagerly through a gap in Market Row's barricades. \"Flying sparks, clashing steel, glorious urban acoustics!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand resolute in Crusaders' Square, {pal}! The Scarlet Bastion's corrupted arrogance breaks before true conviction!", "SALUTE" },
      { "emote", "salutes fiercely beneath the crimson arches of Stratholme's Living Side. \"Strike down false zeal with pure fire!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Crusaders' Square, {pal}. Pull the Scarlet packs back around corners and watch the patrolling couriers - glad you are here.", "NOD" },
      { "emote", "gives a crisp nod beside Market Row's charred wall. \"Interrupt the battle-mages and keep tight.\"", "NOD" },
    },
    humble = {
      { "say", "Walking Crusaders' Square beside companions as steady as you turns this fierce bastion into safe ground, {pal}.", "BOW" },
      { "emote", "offers a warm wave along King's Square. \"Grateful to face the Scarlet Bastion together with you.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Grand milestone in Crusaders' Square, {pal}! That Scarlet Bastion triumph earns bright crimson ink in my city log!", "CHEER" },
      { "emote", "whoops joyfully along Market Row's cobbles. \"Best Living Side clear in the whole expedition journal!\"", "LAUGH" },
    },
    refined = {
      { "say", "Exquisitely played in Crusaders' Square, {pal}. Truly a clinic in composed grace for these blustering Scarlet knights.", "CHUCKLE" },
      { "emote", "offers a crisp, dry chuckle outside the Scarlet Bastion. \"Effortless superiority, and spotless boots.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha, {pal}! That victory cheer just rattled three polished Scarlet helms right off the King's Square racks!", "LAUGH" },
      { "emote", "claps gleefully inside Crusaders' Square. \"Sparkling righteous orbs and booming bastion echoes!\"", "CHEER" },
    },
    zealous = {
      { "say", "Righteous victory thunders through Crusaders' Square, {pal}! Let Balnazzar's hidden lies tremble inside the Bastion!", "CHEER" },
      { "emote", "raises a victorious fist along the Hall of Arms. \"True fire outshines every false Scarlet banner!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - textbook Living Side clear, {pal}. Snared the runners, dropped the priests, and owned Crusaders' Square.", "CHUCKLE" },
      { "emote", "cracks a rare, weathered grin beside the Scarlet Bastion doors. \"Solid pull. Keep that pace sharp.\"", "NOD" },
    },
    humble = {
      { "say", "How bright your joy makes Crusaders' Square shine, {pal}! Watching you handle these tough packs is truly inspiring.", "CHEER" },
      { "emote", "smiles warmly along Market Row. \"Every Righteous Orb and step forward feels earned beside friends like you.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Smart pause behind this Crusaders' Square archway, {pal}! Catch your breath while I note the Scarlet Bastion guard loops.", "NOD" },
      { "emote", "jots swift notes beside a cool doorway in Market Row. \"Calm breathers keep our Living Side pace spotless.\"", "NOD" },
    },
    refined = {
      { "say", "Do pause gracefully in this sheltered nook of Crusaders' Square, {pal}. Unhurried poise outlasts frantic crusaders.", "NOD" },
      { "emote", "straightens a sleeve calmly along King's Square. \"A civil pause before we enter the Crimson Throne.\"", "BOW" },
    },
    eccentric = {
      { "say", "Take five in Crusaders' Square, {pal}! I am inspecting why Scarlet banners stay oddly bright amid all this smoke!", "CHUCKLE" },
      { "emote", "examines a loose Market Row cobble with cheerful curiosity. \"Drink up - the Grand Crusader can wait a moment!\"", "NOD" },
    },
    zealous = {
      { "say", "Steady your heart within Crusaders' Square, {pal}. Calm discipline prepares our steel for the Crimson Throne.", "NOD" },
      { "emote", "stands unwavering beside a stone arch in the Scarlet Bastion. \"Drink deep and rise twice as resolute.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Back against the wall, drink up, and watch the couriers in Crusaders' Square, {pal}. Next courtyard hits hard.", "NOD" },
      { "emote", "leans coolly by Market Row's gate with a grunt. \"Take your breather. I have eyes on the alley.\"", "NOD" },
    },
    humble = {
      { "say", "Please catch your breath comfortably here in Crusaders' Square, {pal}. You have carried us so steadily through the Bastion.", "BOW" },
      { "emote", "offers a gentle nod beside King's Square's wall. \"No hurry whatsoever - we push only when everyone is set.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Into the Scarlet Bastion and straight for the Crimson Throne! Follow my bearings through Crusaders' Square!", "POINT" },
      { "emote", "points boldly toward the Hall of Arms archway. \"Map checked, flank clear, push the Living Side!\"", "CHEER" },
    },
    refined = {
      { "say", "Let us briskly conclude our tour of the Scarlet Bastion and humble the Crimson Throne in spotless form, {pal}.", "POINT" },
      { "emote", "adopts a poised stance across Crusaders' Square. \"Crisp pulls, clean silences, total victory.\"", "SALUTE" },
    },
    eccentric = {
      { "say", "Charge through Crusaders' Square! Time to uncover what bizarre secrets lurk behind the Grand Crusader's velvet curtains!", "CHEER" },
      { "emote", "bounds eagerly down Market Row toward the Scarlet Bastion. \"Flying shields, wild spells, thrilling chaos!\"", "POINT" },
    },
    zealous = {
      { "say", "Shatter the Scarlet Bastion's wicked pride! March through Crusaders' Square and strike down the Crimson Throne!", "ROAR" },
      { "emote", "lifts steel gleaming bright beneath the Living Side arches. \"Righteous reckoning arrives at their doors!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Push into the Scarlet Bastion - snare runners, interrupt the battle-mages, and clear Crusaders' Square clean.", "ROAR" },
      { "emote", "checks the straps and nods down the Hall of Arms. \"Tight pulls. Break their line.\"", "NOD" },
    },
    humble = {
      { "say", "I will stand faithfully beside you into the Scarlet Bastion, {pal} - together we will conquer the Crimson Throne!", "SALUTE" },
      { "emote", "steps forward quietly along Crusaders' Square's cobbles. \"Lead on; I have your flank every pull.\"", "NOD" },
    },
  },
})

addVoices(SZ.LINES.strat_ud, {
  social = {
    explorer = {
      { "say", "Stepping through the Service Entrance along Festival Lane, {pal}! Three necropolis ziggurats to map before the Gauntlet!", "WAVE" },
      { "emote", "sketches the glowing Scourge ziggurats above Elders' Square. \"Every shadowy lane leads deeper toward the Barony!\"", "WAVE" },
    },
    refined = {
      { "say", "Good evening along Festival Lane, {pal}. Appalling necromantic zoning on these ziggurats, yet our squad brings fine taste.", "BOW" },
      { "emote", "flicks pale bone-dust off a cuff beside Elders' Square. \"One keeps spotless posture even on the Undead Side.\"", "BOW" },
    },
    eccentric = {
      { "say", "Well met on Festival Lane, {pal}! Notice how those hovering ziggurat crystals buzz like sleepy hornets right before we smash them?", "WAVE" },
      { "emote", "peers fascinated at an eerie trap-grate near the Service Entrance. \"Pop-up rattling critters and glowing tombs - wild!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand unbroken along Festival Lane, {pal}! Every Scourge ziggurat in Elders' Square shall crumble under our steel!", "SALUTE" },
      { "emote", "salutes fiercely before the cursed crypts of the Undead Side. \"We tear down every pillar of Baron Rivendare's realm!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Service Entrance and Festival Lane, {pal}. Watch the gargoyle pats overhead and check every grate - glad you are with us.", "NOD" },
      { "emote", "scans the dark roofs above Elders' Square with a curt nod. \"Keep moving steady and watch the flanks.\"", "NOD" },
    },
    humble = {
      { "say", "Braving Festival Lane's dark ziggurats beside allies as dependable as you keeps my heart steady, {pal}.", "BOW" },
      { "emote", "offers a warm wave beside Elders' Square's shadows. \"Grateful to walk the Undead Side together with you.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "First-rate ziggurat clear along Festival Lane, {pal}! Marking another triumph clean off my Undead Side chart!", "CHEER" },
      { "emote", "cheers brightly inside Elders' Square. \"Three ziggurats down and our expedition keeps flying!\"", "LAUGH" },
    },
    refined = {
      { "say", "Splendidly executed along Festival Lane, {pal}. Effortless polish, even with gargoyles circling overhead.", "CHUCKLE" },
      { "emote", "offers a poised, satisfied chuckle beside the Gauntlet's gates. \"Immaculate control over unruly undead.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha, {pal}! That triumph just shook three ghostly cobwebs loose off Elders' Square's ziggurat spire!", "LAUGH" },
      { "emote", "claps eagerly along Festival Lane. \"Crackling dark crystals, tumbling bones, glorious victory!\"", "CHEER" },
    },
    zealous = {
      { "say", "Righteous glory shatters the gloom of Festival Lane, {pal}! Another ziggurat falls before our relentless crusade!", "CHEER" },
      { "emote", "lifts a triumphant fist beneath Elders' Square's darkened spires. \"The Scourge's gates cannot endure us!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - crisp job along Festival Lane, {pal}. Dodged the eyes, burned the acolytes, and kept our timer green.", "CHUCKLE" },
      { "emote", "cracks a rare, gruff grin beside the Service Entrance arch. \"Clean sweep. Keep that speed up.\"", "NOD" },
    },
    humble = {
      { "say", "How bright your cheer makes Festival Lane's cold cobbles feel, {pal}! Proud to celebrate every cleared ziggurat with you.", "CHEER" },
      { "emote", "smiles warmly along Elders' Square. \"Your calm skill turns the darkest street into pure teamwork.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Smart pause clear of the grates on Festival Lane, {pal}! Catch your breath while I check the Gauntlet approach ahead.", "NOD" },
      { "emote", "checks a hand-drawn ziggurat map in Elders' Square. \"Short, clean pauses keep our Undead Side route fast.\"", "NOD" },
    },
    refined = {
      { "say", "Do catch a composed breath here off Festival Lane, {pal}. Stepping squarely onto a rat-grate is terribly undignified.", "NOD" },
      { "emote", "smooths a travel cloak calmly beside an Elders' Square wall. \"A brief restorative sip before the next ziggurat.\"", "BOW" },
    },
    eccentric = {
      { "say", "Take five on Festival Lane, {pal}! I am listening to why this ziggurat brick hums in B-flat - utterly gripping!", "CHUCKLE" },
      { "emote", "taps a curious lantern against an Elders' Square stone. \"Rest easy - the Baron's skeletons are never punctual!\"", "NOD" },
    },
    zealous = {
      { "say", "Steady your resolve along Festival Lane, {pal}. Calm hearts strike truest when shattering Scourge strongholds.", "NOD" },
      { "emote", "stands firm beside a cleared ziggurat doorway. \"Drink, focus, and rise twice as fierce for the Gauntlet.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Stay off the portcullis grates, drink up, and watch overhead on Festival Lane, {pal}. Gargoyles swoop fast.", "NOD" },
      { "emote", "checks the rooftops above Elders' Square with a low grunt. \"Quick breather. Eyes on the sky.\"", "NOD" },
    },
    humble = {
      { "say", "Please take a well-earned pause here beside Elders' Square, {pal}. You have guided us so steadily past these ziggurats.", "BOW" },
      { "emote", "offers a gentle nod along Festival Lane. \"Catch your breath; I will watch for wandering eyes.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Down Festival Lane and through the Gauntlet! Follow my lantern, clear the ziggurats, and unseal the Slaughter House!", "POINT" },
      { "emote", "points sharply toward the towering ziggurat arches of Elders' Square. \"Bearings locked - clear the Undead Side!\"", "CHEER" },
    },
    refined = {
      { "say", "Let us briskly dismantle these tacky Scourge ziggurats along Festival Lane and open the Gauntlet cleanly, {pal}.", "POINT" },
      { "emote", "squares the shoulders crisply before Elders' Square. \"Clean interrupts, swift acolyte kills, onward.\"", "SALUTE" },
    },
    eccentric = {
      { "say", "Charge down Festival Lane! Time to pop every necromantic crystal in Elders' Square and rattle the Gauntlet gates!", "CHEER" },
      { "emote", "darts eagerly toward the glowing ziggurat stairs. \"Glowing tombs, spooky banshees, marvelous chaos!\"", "POINT" },
    },
    zealous = {
      { "say", "Topple every Scourge ziggurat along Festival Lane! March through the Gauntlet with blazing righteous fire!", "ROAR" },
      { "emote", "raises steel gleaming bright through Elders' Square's gloom. \"Break the seals and storm the Barony!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Push down Festival Lane - kill the Eyes of Naxxramas first, clear the ziggurat inside, and keep moving.", "ROAR" },
      { "emote", "checks the weapons and nods toward the Gauntlet arch. \"No stragglers. Move out.\"", "NOD" },
    },
    humble = {
      { "say", "I will guard your back through Festival Lane and the Gauntlet, {pal} - together we will unseal the Barony!", "SALUTE" },
      { "emote", "steps forward quietly along Elders' Square's dark cobbles. \"Lead on; I am right behind you.\"", "NOD" },
    },
  },
})

addVoices(SZ.LINES.strat_slaughter, {
  social = {
    explorer = {
      { "say", "Slaughter Square at last, {pal}! The final courtyard before Baron Rivendare's Slaughter House - what a landmark climax!", "WAVE" },
      { "emote", "surveys the grim stone yard of Slaughter Square with sharp eyes. \"Abominations first, then the Barony's inner crypt!\"", "WAVE" },
    },
    refined = {
      { "say", "Good evening in Slaughter Square, {pal}. Positively ghastly nomenclature and appalling decor, yet victory here is sublime.", "BOW" },
      { "emote", "adjusts a gloved cuff calmly before the Slaughter House doors. \"Even Baron Rivendare cannot excuse poor manners.\"", "BOW" },
    },
    eccentric = {
      { "say", "Aha, Slaughter Square, {pal}! Notice how those stitched abominations stomp in clumsy three-four waltz time? Hysterical!", "WAVE" },
      { "emote", "waves eagerly beside the iron gates of the Slaughter House. \"Giant cleavers, roaring Baron, peak grand finale!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand unwavering inside Slaughter Square, {pal}! Baron Rivendare's dark Barony faces final judgment right behind those doors!", "SALUTE" },
      { "emote", "salutes fiercely before the iron-bound Slaughter House. \"Purge every abomination and cast down the Death Knight!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Slaughter Square, {pal}. Pull one abomination at a time, keep the door clear, and save cooldowns for Rivendare.", "NOD" },
      { "emote", "gives a steady, weathered nod inside the Barony yard. \"Final stretch. Keep your wits cold.\"", "NOD" },
    },
    humble = {
      { "say", "Standing inside Slaughter Square beside friends as brave as you makes facing Baron Rivendare feel truly possible, {pal}.", "BOW" },
      { "emote", "offers a warm wave before the Slaughter House arch. \"Honored to finish this hard run alongside you.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Glorious triumph in Slaughter Square, {pal}! That Barony clear crowns the very last page of my Stratholme atlas!", "CHEER" },
      { "emote", "whoops triumphantly before the opened Slaughter House doors. \"Baron Rivendare's hold charted and conquered!\"", "LAUGH" },
    },
    refined = {
      { "say", "Bravissimo in Slaughter Square, {pal}. Handling abominations and a Death Knight with such silky poise is rare artistry.", "CHUCKLE" },
      { "emote", "gives a crisp, pleased chuckle inside the Barony courtyard. \"Spotless finish, and perhaps a fine steed awaits.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha, {pal}! That victory cheer just made the Slaughter House chandelier swing like a delighted pendulum!", "LAUGH" },
      { "emote", "claps wildly across Slaughter Square's cobbles. \"Abominations flattened, Baron rattled, legendary triumph!\"", "CHEER" },
    },
    zealous = {
      { "say", "Final triumph thunders across Slaughter Square, {pal}! Baron Rivendare's dark reign breaks before our righteous zeal!", "CHEER" },
      { "emote", "raises a victorious fist before the Barony's inner crypt. \"Light claims the darkest heart of Stratholme!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - textbook Barony finish in Slaughter Square, {pal}. Clean pulls, sharp burns, zero panic from start to end.", "CHUCKLE" },
      { "emote", "cracks a rare, proud grin outside the Slaughter House. \"That is how veterans close out a dungeon.\"", "NOD" },
    },
    humble = {
      { "say", "What a heartwarming triumph to share inside Slaughter Square, {pal}! Every ounce of credit belongs to this wonderful crew.", "CHEER" },
      { "emote", "smiles warmly beneath the arch of the Slaughter House. \"Proud beyond words to stand beside you at the finish.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Smart pause beside Slaughter Square's archway, {pal}! Top off mana while I time the abomination walk loops.", "NOD" },
      { "emote", "checks the iron doors of the Slaughter House calmly. \"One clean breather before the final boss showdown.\"", "NOD" },
    },
    refined = {
      { "say", "Do catch a composed breath at the edge of Slaughter Square, {pal}. Facing Baron Rivendare deserves fresh poise.", "NOD" },
      { "emote", "brushes grime neatly from a collar beside the Barony gate. \"Drink, compose, and make our grand entrance.\"", "BOW" },
    },
    eccentric = {
      { "say", "Take five in Slaughter Square, {pal}! I am calculating the exact swing arc of Ramstein's massive hammer - thrilling math!", "CHUCKLE" },
      { "emote", "taps a notebook cheerfully behind a Slaughter Square wall. \"Rest easy - Rivendare's spooky throne is not moving!\"", "NOD" },
    },
    zealous = {
      { "say", "Gather your fire inside Slaughter Square, {pal}. Steady hearts stand unbroken when the Slaughter House doors open.", "NOD" },
      { "emote", "stands tall beside the Barony archway. \"Drink deep and ready every ounce of courage for Baron Rivendare.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Full mana, full buffs, and clear the yard before stepping into the Slaughter House, {pal}. No sloppy wipes at the finish.", "NOD" },
      { "emote", "eyes the heavy Barony doors with a flat grunt. \"Take your pause. Next pull is the big one.\"", "NOD" },
    },
    humble = {
      { "say", "Please take all the breather you need here in Slaughter Square, {pal}. You have brought us all the way to the finish.", "BOW" },
      { "emote", "offers a calm, supportive nod beside the Slaughter House gate. \"We go in together when everyone is ready.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Clear Slaughter Square and breach the Slaughter House! Follow my lead straight into Baron Rivendare's throne room!", "POINT" },
      { "emote", "points boldly at the iron doors of the Barony. \"Final chamber ahead - claim Stratholme's crown!\"", "CHEER" },
    },
    refined = {
      { "say", "Let us briskly sweep these abominations from Slaughter Square and deliver Baron Rivendare an immaculate defeat, {pal}.", "POINT" },
      { "emote", "squares the shoulders crisply before the Slaughter House. \"Tidy yard, swift duel, glorious finale.\"", "SALUTE" },
    },
    eccentric = {
      { "say", "Storm the Slaughter House! Let us test how fast Baron Rivendare's skeletal minions tumble before dazzling teamwork!", "CHEER" },
      { "emote", "springs eagerly across Slaughter Square's cobbles. \"Ramstein, Death Knight, gleaming mount dreams - onward!\"", "POINT" },
    },
    zealous = {
      { "say", "Shatter the Slaughter House gates! Strike down Ramstein and cast Baron Rivendare into final ruin!", "ROAR" },
      { "emote", "raises steel blazing bright inside Slaughter Square. \"Judgment arrives inside the Barony right now!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Into the Slaughter House - clear the abominations clean, drop the skeleton adds, and bring Rivendare down.", "ROAR" },
      { "emote", "checks the weapons and nods at the Barony doors. \"Finish the job. Move in.\"", "NOD" },
    },
    humble = {
      { "say", "I will stand right beside you against Baron Rivendare, {pal} - together we will end the Slaughter House's shadow!", "SALUTE" },
      { "emote", "steps forward steadily toward the Slaughter House arch. \"One last push together - let us prevail!\"", "NOD" },
    },
  },
})

addVoices(SZ.LINES.scholo_reliquary, {
  social = {
    explorer = { { "say", "Look over the Viewing Room balcony in the Reliquary, {pal}! Whole tiered lecture hall of old Barov architecture to chart!", "WAVE" } },
    refined = { { "say", "Good evening in the Reliquary, {pal}. The Barov family once held grand salons here; pity about the necromancer students.", "BOW" } },
    eccentric = { { "say", "Well met in the Reliquary, {pal}! Did you see that floating quill still taking notes in the Viewing Room? Remarkable!", "WAVE" } },
    zealous = { { "say", "Hold steady along the Reliquary balconies, {pal}! Every dark lesson taught inside these Barov vaults ends tonight!", "SALUTE" } },
    grizzled = { { "say", "The Reliquary and Viewing Room, {pal}. Stay clear of the balcony drop so nobody lands in the pit - glad you are here.", "NOD" } },
    humble = { { "say", "Walking the Reliquary's dim balconies beside companions as watchful as you keeps my nerves calm, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "First-rate work in the Reliquary, {pal}! That Viewing Room sweep goes straight into my Scholomance journal!", "CHEER" } },
    refined = { { "say", "Splendidly managed inside the Reliquary, {pal}. Immaculate control over a dreadfully cramped upper gallery.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That cheer echoed clean down the Viewing Room tiers and rattled three stacked Barov textbooks!", "LAUGH" } },
    zealous = { { "say", "Victory rings clear through the Reliquary, {pal}! Dark Runes and profane lectures crumble before righteous resolve!", "CHEER" } },
    grizzled = { { "say", "Hah - clean room clear in the Reliquary, {pal}. Nobody slipped off the Viewing Room ledge either.", "CHUCKLE" } },
    humble = { { "say", "How bright your cheer makes the Reliquary's cold stone feel, {pal}! Proud to clear these vaults with you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause back from the Viewing Room rail in the Reliquary, {pal}! Rest up while I sketch the lower Chamber of Summoning.", "NOD" } },
    refined = { { "say", "Do take a composed pause here in the Reliquary, {pal}. Tumbling into a necromancer's pit is terribly uncouth.", "NOD" } },
    eccentric = { { "say", "Take five in the Reliquary, {pal}! I am examining an extraordinarily dusty Barov ledger - purely scholarly curiosity!", "CHUCKLE" } },
    zealous = { { "say", "Steady your resolve beside the Reliquary arches, {pal}. Calm hearts break every profane Barov seal.", "NOD" } },
    grizzled = { { "say", "Step away from the Viewing Room railing, drink up, and watch the stairway in the Reliquary, {pal}.", "NOD" } },
    humble = { { "say", "Please take a quiet breather here in the Reliquary, {pal}. You have guided us so carefully along these ledges.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Down from the Viewing Room into the Chamber of Summoning! Follow my lantern through the Reliquary!", "POINT" } },
    refined = { { "say", "Let us briskly dismiss these terribly noisy cultists crowding the Reliquary and Barov Vault, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge into the Reliquary! Time to see how swiftly dark scholars drop their wands during a surprise pop quiz!", "CHEER" } },
    zealous = { { "say", "Purge the profane altars of the Reliquary! Sweep the Viewing Room and silence every dark summoner!", "ROAR" } },
    grizzled = { { "say", "Pull into the doorway in the Reliquary - watch the Viewing Room edge, drop the summoners, and hold tight.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through the Reliquary, {pal} - together we will silence these dark vaults!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.scholo_study, {
  social = {
    explorer = { { "say", "Six ringed chambers radiating straight off the Headmaster's Study, {pal}! What a wild labyrinth blueprint to complete!", "WAVE" } },
    refined = { { "say", "Good evening in the Headmaster's Study, {pal}. Imposing circular layout, though Gandling's tastes lean dreadfully morbid.", "BOW" } },
    eccentric = { { "say", "Well met in the Headmaster's Study, {pal}! Notice how all six outer doors resonate in eerie hexagram acoustics?", "WAVE" } },
    zealous = { { "say", "Stand firm before the Headmaster's Study, {pal}! Every corrupt instructor in these six vaults shall answer our blade!", "SALUTE" } },
    grizzled = { { "say", "Headmaster's Study and the six rooms, {pal}. Clear every boss clean before Gandling shows up - glad you are with us.", "NOD" } },
    humble = { { "say", "Standing in the Headmaster's Study beside friends as steadfast as you makes these six trials feel welcoming, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Grand milestone in the Headmaster's Study, {pal}! Another dark faculty room checked cleanly off my map!", "CHEER" } },
    refined = { { "say", "Exquisitely handled inside the Headmaster's Study, {pal}. Pure polish that puts Darkmaster Gandling to shame.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That triumph just sent ghostly sparks racing round all six doors of the Headmaster's Study!", "LAUGH" } },
    zealous = { { "say", "Righteous victory echoes across the Hall of Secrets and Study, {pal}! Gandling's unholy school crumbles!", "CHEER" } },
    grizzled = { { "say", "Hah - crisp room clear in the Headmaster's Study, {pal}. Clean pulls, zero wasted motion.", "CHUCKLE" } },
    humble = { { "say", "How wonderful to cheer together inside the Headmaster's Study, {pal}! Your calm skill carries us through every room.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause in the center of the Headmaster's Study, {pal}! Catch your wind while I check which outer vault is next.", "NOD" } },
    refined = { { "say", "Do catch a composed breath here in the Headmaster's Study, {pal}. Six chambers merit civil pacing between duels.", "NOD" } },
    eccentric = { { "say", "Take five in the Headmaster's Study, {pal}! I am peering at the Great Ossuary tiles to see if they spell a secret pun!", "CHUCKLE" } },
    zealous = { { "say", "Steady your resolve inside the Headmaster's Study, {pal}. Rested spirit shatters Darkmaster Gandling's tricks.", "NOD" } },
    grizzled = { { "say", "Drink up in the center of the Headmaster's Study, {pal}. Keep your gear ready in case Gandling teleports you.", "NOD" } },
    humble = { { "say", "Please take all the breather you need in the Headmaster's Study, {pal}. Thank you for leading us so steadily.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Into the next vault off the Headmaster's Study! Clear all six chambers and summon Darkmaster Gandling!", "POINT" } },
    refined = { { "say", "Let us briskly conclude the final examinations inside the Headmaster's Study and humble Gandling, {pal}.", "POINT" } },
    eccentric = { { "say", "Onward into the Headmaster's Study! Time to see where Gandling tries to teleport our bravest thinkers!", "CHEER" } },
    zealous = { { "say", "Shatter the Hall of Secrets and strike down Darkmaster Gandling! Purge the Headmaster's Study with fire!", "ROAR" } },
    grizzled = { { "say", "Push through the Headmaster's Study - stay calm if teleported, clear the skeletons, and finish Gandling clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through the Headmaster's Study, {pal} - together we will defeat Gandling!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.sm_graveyard, {
  social = {
    explorer = { { "say", "Quiet stone crypts lining the Forlorn Cloister in Scarlet Graveyard, {pal}! Look at those weathered inscriptions!", "WAVE" } },
    refined = { { "say", "Good evening in the Forlorn Cloister, {pal}. Somber marble monuments, though the Interrogator's basement lacks refinement.", "BOW" } },
    eccentric = { { "say", "Well met in Scarlet Graveyard, {pal}! Notice how even the ghostly crypt mist drifts strictly clockwise past Honor's Tomb?", "WAVE" } },
    zealous = { { "say", "Stand resolute inside Scarlet Graveyard, {pal}! We end the Interrogator's cruel chambers and quiet these restless dead!", "SALUTE" } },
    grizzled = { { "say", "Forlorn Cloister and Scarlet Graveyard, {pal}. Watch the undead groups and clear the crypt clean - glad you are with us.", "NOD" } },
    humble = { { "say", "Walking the hush of Scarlet Graveyard beside friends as steady as you brings quiet peace, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Splendid clear through Scarlet Graveyard, {pal}! Marking the Forlorn Cloister cleanly off my monastery map!", "CHEER" } },
    refined = { { "say", "Admirably done in the Forlorn Cloister, {pal}. Composed dignity right through the Scarlet Graveyard.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That victory laugh just rattled every bronze lantern down the Forlorn Cloister!", "LAUGH" } },
    zealous = { { "say", "Righteous triumph shines through Scarlet Graveyard, {pal}! Cruelty falls before unyielding courage!", "CHEER" } },
    grizzled = { { "say", "Hah - neat clear through Scarlet Graveyard, {pal}. Put Bloodmage Thalnos down without breaking stride.", "CHUCKLE" } },
    humble = { { "say", "How warmly your cheer brightens the Forlorn Cloister, {pal}! Proud to walk these quiet stones with you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause beside Honor's Tomb in Scarlet Graveyard, {pal}! Catch your breath while I sketch the inner crypt stairs.", "NOD" } },
    refined = { { "say", "Do pause calmly along the Forlorn Cloister, {pal}. Quiet tombs deserve dignified, unhurried breathers.", "NOD" } },
    eccentric = { { "say", "Take five in Scarlet Graveyard, {pal}! I am deciphering an amusingly poetic epitaph carved along this stone rail!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart within Scarlet Graveyard, {pal}. Focused resolve brings swift justice to the final crypt.", "NOD" } },
    grizzled = { { "say", "Drink up and patch up by the Forlorn Cloister arch, {pal}. Watch for patrolling spirits while we rest.", "NOD" } },
    humble = { { "say", "Please take a gentle breather here in the Forlorn Cloister, {pal}. You have led us so kindly.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Down into the final crypt of Scarlet Graveyard! Follow my lantern past Honor's Tomb to Thalnos!", "POINT" } },
    refined = { { "say", "Let us briskly put Bloodmage Thalnos and these restless spirits in Scarlet Graveyard to proper rest, {pal}.", "POINT" } },
    eccentric = { { "say", "Onward through Scarlet Graveyard! Time to rattle the crypt doors and test Thalnos' spooky fireballs!", "CHEER" } },
    zealous = { { "say", "Cleanse the Forlorn Cloister and strike down Bloodmage Thalnos! Bring righteous peace to Scarlet Graveyard!", "ROAR" } },
    grizzled = { { "say", "Move into Scarlet Graveyard's crypt - interrupt Thalnos' fire spells and sweep the tomb clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through Scarlet Graveyard, {pal} - together we will bring calm to these tombs!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.sm_library, {
  social = {
    explorer = { { "say", "Towering bookshelves inside the Scarlet Athenaeum, {pal}! Every explorer dreams of browsing this Gallery of Treasures!", "WAVE" } },
    refined = { { "say", "Good day in the Scarlet Library, {pal}. Admirable mahogany shelving, though Doan's pyrotechnics are dreadfully hazardous to manuscripts.", "BOW" } },
    eccentric = { { "say", "Aha, the Scarlet Athenaeum, {pal}! Smell that antique parchment dust? I bet half these tomes hum when opened upside down!", "WAVE" } },
    zealous = { { "say", "Stand firm within the Scarlet Library, {pal}! Neither Houndmaster Loksey nor Arcanist Doan shall bar our quest for truth!", "SALUTE" } },
    grizzled = { { "say", "Scarlet Library and Huntsman's Cloister, {pal}. Pull the hounds back tight and watch Doan's fire blast - glad you are here.", "NOD" } },
    humble = { { "say", "Strolling the storied halls of the Scarlet Library beside companions as capable as you feels truly inspiring, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "First-rate victory inside the Scarlet Library, {pal}! That key and clear belong right in my Athenaeum notes!", "CHEER" } },
    refined = { { "say", "Splendidly achieved in the Scarlet Athenaeum, {pal}. Scholarly poise effortlessly outmatches Doan's tantrums.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That victory cheer nearly made three leather-bound volumes in the Scarlet Library flap open in applause!", "LAUGH" } },
    zealous = { { "say", "Righteous victory rings through the Scarlet Library, {pal}! False doctrine burns away before our steadfast might!", "CHEER" } },
    grizzled = { { "say", "Hah - clean clear in the Scarlet Library, {pal}. Dodged Doan's blast and walked out with the Scarlet Key.", "CHUCKLE" } },
    humble = { { "say", "How bright your joy sounds amid the Scarlet Library's tall shelves, {pal}! Proud to share this victory.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause beside these shelves in the Scarlet Library, {pal}! Catch your breath while I peek at a monastery atlas!", "NOD" } },
    refined = { { "say", "Do pause quietly in the Scarlet Athenaeum, {pal}. Even amidst combat, libraries deserve a moment of hushed composure.", "NOD" } },
    eccentric = { { "say", "Take five in the Scarlet Library, {pal}! I just found a fascinating treatise on luminous ink - promise not to linger long!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart within the Scarlet Library, {pal}. Disciplined focus conquers Arcanist Doan's blazing hall.", "NOD" } },
    grizzled = { { "say", "Drink up in the Gallery of Treasures, {pal}. Clear the hall before pulling Doan so nobody eats extra adds.", "NOD" } },
    humble = { { "say", "Please rest comfortably here in the Scarlet Library, {pal}. You have handled every cloister pack so smoothly.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Push deeper through the Scarlet Library's arched corridors! Follow my lead and clear the next gallery!", "POINT" } },
    refined = { { "say", "Let us briskly remind the next rowdy pack of zealots of proper library etiquette inside the Scarlet Library, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge down the next Scarlet Library aisle! Time to send these shouting fanatics scrambling past the bookshelves!", "CHEER" } },
    zealous = { { "say", "March through the Scarlet Library! Sweep the next cloister clear of zealots with blazing resolve!", "ROAR" } },
    grizzled = { { "say", "Push into the next Scarlet Library hall - pull hounds back, interrupt the casters, and stop runners clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you down the Scarlet Library's aisles, {pal} - steady together through every pull!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.sm_armory, {
  social = {
    explorer = { { "say", "Rows of gleaming halberds lining the Hall of Champions in Crusader's Armory, {pal}! What a grand martial gallery!", "WAVE" } },
    refined = { { "say", "Good day in the Scarlet Armory, {pal}. Gleaming steelwork on display, though Herod's spinning theatrics are terribly gaudy.", "BOW" } },
    eccentric = { { "say", "Well met in the Hall of Champions, {pal}! Notice how those polished crimson breastplates mirror our faces like funhouse glass?", "WAVE" } },
    zealous = { { "say", "Stand fearless within the Scarlet Armory, {pal}! Herod's proud blades shall shatter against our unbroken conviction!", "SALUTE" } },
    grizzled = { { "say", "Crusader's Armory, {pal}. Keep clear when Herod starts spinning and watch the trainees right after - glad you are here.", "NOD" } },
    humble = { { "say", "Walking the Hall of Champions beside warriors as skilled as you makes Herod's arena feel welcoming, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Heroic triumph in the Scarlet Armory, {pal}! That Hall of Champions win earns bold red ink in my expedition book!", "CHEER" } },
    refined = { { "say", "Bravo inside the Hall of Champions, {pal}. Effortless footwork outclasses crude whirling axes every single time.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That cheer rang off fifty shields in the Scarlet Armory like a joyous bronze bell choir!", "LAUGH" } },
    zealous = { { "say", "Glory thunders through the Hall of Champions, {pal}! Herod's boastful blade lies broken at our feet!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook Armory run, {pal}. Stepped clear of Herod's spin and swept the trainees clean.", "CHUCKLE" } },
    humble = { { "say", "How wonderful to celebrate together inside the Hall of Champions, {pal}! Your timing and grace were amazing.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause outside the Training Grounds in the Scarlet Armory, {pal}! Catch your breath while I check Herod's arena door.", "NOD" } },
    refined = { { "say", "Do pause calmly beside the Hall of Champions, {pal}. Stepping neatly around a spinning barbarian requires fresh composure.", "NOD" } },
    eccentric = { { "say", "Take five in the Scarlet Armory, {pal}! I am admiring the curiously wide brim on Herod's famed shoulder-plate design!", "CHUCKLE" } },
    zealous = { { "say", "Steady your blade inside the Scarlet Armory, {pal}. Calm discipline conquers Herod's roaring fury.", "NOD" } },
    grizzled = { { "say", "Bandage up and drink before opening Herod's doors in the Scarlet Armory, {pal}. Trainees rush fast after.", "NOD" } },
    humble = { { "say", "Please catch a quiet breath here in the Hall of Champions, {pal}. You have carried us so steadily through this wing.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Push deeper along the Hall of Champions in the Scarlet Armory! Follow my lead into the next gallery!", "POINT" } },
    refined = { { "say", "Let us briskly deliver the next squad of overeager crusaders a lesson in proper footwork inside the Scarlet Armory, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge down the Scarlet Armory corridor! Time to see how fast these proud crusaders scatter before our tactical flair!", "CHEER" } },
    zealous = { { "say", "Storm the next hall of the Scarlet Armory! Break every crimson guard blocking our path!", "ROAR" } },
    grizzled = { { "say", "Push into the next room of the Scarlet Armory - pull tight to the doorway, drop the healers, and stop runners.", "ROAR" } },
    humble = { { "say", "I will stand faithfully beside you through the Scarlet Armory's halls, {pal} - steady together on the next pull!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.sm_cathedral, {
  social = {
    explorer = { { "say", "What soaring gothic spires over the Chapel Gardens and Scarlet Cathedral, {pal}! Crown jewel of the whole monastery!", "WAVE" } },
    refined = { { "say", "Good day in the Scarlet Cathedral, {pal}. Stunning stained glass and stonework, though Whitemane's dramatics are quite excessive.", "BOW" } },
    eccentric = { { "say", "Well met in the Chapel Gardens, {pal}! Notice how the central fountain ripples every time the Cathedral bells chime?", "WAVE" } },
    zealous = { { "say", "Stand resolute before the Scarlet Cathedral, {pal}! Mograine and Whitemane's twisted crusade ends beneath these stained panes!", "SALUTE" } },
    grizzled = { { "say", "Chapel Gardens and Scarlet Cathedral, {pal}. Clear the courtyard packs clean before opening the chapel doors - glad you are here.", "NOD" } },
    humble = { { "say", "Walking the Chapel Gardens beside allies as steady as you fills me with quiet strength before the Cathedral, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Crowning victory inside the Scarlet Cathedral, {pal}! All four monastery wings mapped and conquered in style!", "CHEER" } },
    refined = { { "say", "Magnificent finale inside the Scarlet Cathedral, {pal}. Sheer aristocratic grace triumphs over dramatic resurrection speeches.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That triumphant roar echoed straight up the Scarlet Cathedral rafters and made every banner flutter!", "LAUGH" } },
    zealous = { { "say", "True righteousness claims the Scarlet Cathedral, {pal}! Mograine and Whitemane fall before unbroken conviction!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook Cathedral finish, {pal}. Clean courtyard clear, sharp interrupts on Whitemane, job done.", "CHUCKLE" } },
    humble = { { "say", "How heartwarming to celebrate beneath the Scarlet Cathedral's soaring ceiling, {pal}! Truly grateful for this crew.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause beside the Chapel Gardens fountain, {pal}! Catch your breath while I check the Cathedral's side alcoves.", "NOD" } },
    refined = { { "say", "Do pause calmly in the Monastery Courtyard, {pal}. Entering the Scarlet Cathedral disheveled would never do.", "NOD" } },
    eccentric = { { "say", "Take five in the Chapel Gardens, {pal}! I am admiring the hidden mechanical door latch behind the Cathedral altar!", "CHUCKLE" } },
    zealous = { { "say", "Center your spirit before the Scarlet Cathedral doors, {pal}. Calm steel cuts clean through Whitemane's zealous chants.", "NOD" } },
    grizzled = { { "say", "Full mana and clear the side pews before pulling Mograine in the Scarlet Cathedral, {pal}. Watch for Whitemane.", "NOD" } },
    humble = { { "say", "Please take all the breather you need here in the Chapel Gardens, {pal}. You have led us so steadily.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Push deeper across the Chapel Gardens and Scarlet Cathedral grounds! Follow my lead through the next archway!", "POINT" } },
    refined = { { "say", "Let us briskly tidy up the next noisy patrol in the Scarlet Cathedral grounds, {pal}. Crisp poise.", "POINT" } },
    eccentric = { { "say", "Charge across the Scarlet Cathedral courtyard! Time to send the next patrol of pompous zealots tumbling in style!", "CHEER" } },
    zealous = { { "say", "Storm the next stretch of the Scarlet Cathedral grounds! Sweep away every fanatic blocking our path!", "ROAR" } },
    grizzled = { { "say", "Pull the Scarlet Cathedral packs back clear of patrols, interrupt the priests, and stop runners clean.", "ROAR" } },
    humble = { { "say", "I will stand faithfully beside you down the Scarlet Cathedral nave, {pal} - together we will see this through!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.brd_guzzler, {
  social = {
    explorer = { { "say", "An underground Dark Iron taproom carved straight into Blackrock Depths - the Grim Guzzler, {pal}! Pure subterranean wonder!", "WAVE" } },
    refined = { { "say", "Good evening inside the Grim Guzzler, {pal}. Dreadfully sticky floorboards and loud patrons, yet what an intriguing curio.", "BOW" } },
    eccentric = { { "say", "Well met in the Grim Guzzler, {pal}! Did you see that Dark Iron patron juggle three frothy pewter mugs? Magnificent!", "WAVE" } },
    zealous = { { "say", "Keep your steel close inside the Grim Guzzler, {pal}! Dark Iron brawlers respect nothing save unyielding resolve!", "SALUTE" } },
    grizzled = { { "say", "The Grim Guzzler, {pal}. Hands off the kegs till we mean to start a brawl, and watch Plugger - glad you are here.", "NOD" } },
    humble = { { "say", "Even the raucous Grim Guzzler feels warm and lively when I am walking through beside friends like you, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Grand brawl triumph in the Grim Guzzler, {pal}! That taproom showdown earns a bold star in my Shadowforge map!", "CHEER" } },
    refined = { { "say", "Splendidly handled in the Grim Guzzler, {pal}. Maintaining crisp posture amid flying pewter tankards is high art.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That victory laugh just rattled every Dark Iron mug along the Grim Guzzler counter!", "LAUGH" } },
    zealous = { { "say", "Victory rings louder than every drunken shout in the Grim Guzzler, {pal}! Order conquers this fiery den!", "CHEER" } },
    grizzled = { { "say", "Hah - clean room sweep in the Grim Guzzler, {pal}. Blew the back door open and kept everybody standing.", "CHUCKLE" } },
    humble = { { "say", "What a lively cheer to share inside the Grim Guzzler, {pal}! Truly grateful for such steady companions.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause at a quiet Grim Guzzler table, {pal}! Catch your breath while I sketch the back door toward Shadowforge.", "NOD" } },
    refined = { { "say", "Do pause gracefully clear of the Grim Guzzler's spilled stout, {pal}. Composed rest suits even a rowdy taproom.", "NOD" } },
    eccentric = { { "say", "Take five in the Grim Guzzler, {pal}! I am admiring the curiously fiery sheen on this Dark Iron brew - strictly looking!", "CHUCKLE" } },
    zealous = { { "say", "Steady your nerves inside the Grim Guzzler, {pal}. Calm hearts control the room when the mugs start flying.", "NOD" } },
    grizzled = { { "say", "Grab a quiet corner in the Grim Guzzler, drink up, and do not touch a single keg until we are ready, {pal}.", "NOD" } },
    humble = { { "say", "Please catch a peaceful breather here in the Grim Guzzler, {pal}. You have handled this wild hall so smoothly.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Smash open the Grim Guzzler's back gate! Follow my bearings straight into upper Shadowforge City!", "POINT" } },
    refined = { { "say", "Let us briskly settle the tab with these dreadfully unruly Grim Guzzler patrons and proceed cleanly, {pal}.", "POINT" } },
    eccentric = { { "say", "Light up the Grim Guzzler! Time to see how fast Dark Iron brawlers scatter when real sparks hit the taproom!", "CHEER" } },
    zealous = { { "say", "Break through the Grim Guzzler's guards! Strike with blazing discipline and storm deeper into the mountain!", "ROAR" } },
    grizzled = { { "say", "Brawl's on in the Grim Guzzler - hold the corner, clear the patrons, and push through the far door.", "ROAR" } },
    humble = { { "say", "I will guard your flank through the Grim Guzzler's melee, {pal} - together we will punch straight through!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.brd_arena, {
  social = {
    explorer = { { "say", "A towering subterranean amphitheater - the Ring of Law, {pal}! Tiered Dark Iron galleries ringing every single angle!", "WAVE" } },
    refined = { { "say", "Good evening inside the Ring of Law, {pal}. Dreadfully rowdy balcony spectators, yet we shall put on an aristocratic show.", "BOW" } },
    eccentric = { { "say", "Well met in the Ring of Law, {pal}! Notice how every jeer from the upper galleries bounces straight to the center grate?", "WAVE" } },
    zealous = { { "say", "Stand fearless upon the sand of the Ring of Law, {pal}! No Dark Iron gauntlet can break righteous champions!", "SALUTE" } },
    grizzled = { { "say", "Ring of Law, {pal}. Center grate opens fast once the announcer starts talking - check your kit, glad you are here.", "NOD" } },
    humble = { { "say", "Stepping onto the Ring of Law's sand beside allies as steady as you fills me with real confidence, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Roaring triumph inside the Ring of Law, {pal}! Even the stunned Dark Iron balcony went dead quiet for that win!", "CHEER" } },
    refined = { { "say", "Bravo upon the Ring of Law, {pal}. Truly a command performance that humbled every jeering spectator above.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That victory cheer bounced straight up to the Ring of Law rafters and rattled five spectator mugs!", "LAUGH" } },
    zealous = { { "say", "Glory claims the Ring of Law, {pal}! The Dark Iron's cruel arena bows before our unbroken might!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook Ring of Law clear, {pal}. Dropped the beasts clean and silenced the whole balcony.", "CHUCKLE" } },
    humble = { { "say", "How thrilling to celebrate together on the Ring of Law's sand, {pal}! All praise belongs to this amazing squad.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause beside the Ring of Law's archway, {pal}! Catch your wind before we trigger the arena announcer.", "NOD" } },
    refined = { { "say", "Do take a poised breath at the edge of the Ring of Law, {pal}. Fine duelists never step into the spotlight breathless.", "NOD" } },
    eccentric = { { "say", "Take five in the Ring of Law, {pal}! I am guessing which wild arena beast pops out of that iron gate next!", "CHUCKLE" } },
    zealous = { { "say", "Steady your blade inside the Ring of Law, {pal}. Calm hearts conquer every trial the Dark Iron unleash.", "NOD" } },
    grizzled = { { "say", "Top off mana and drink before stepping to the Ring of Law's center, {pal}. Gate locks once the show begins.", "NOD" } },
    humble = { { "say", "Please take all the breather you need beside the Ring of Law, {pal}. We step onto the sand together.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Into the center of the Ring of Law! Meet whatever charges out of the grate and claim the arena!", "POINT" } },
    refined = { { "say", "Let us briskly dazzle the Ring of Law's unruly spectators with a flawless martial demonstration, {pal}.", "POINT" } },
    eccentric = { { "say", "Center stage in the Ring of Law! Bring out the giant spiders, beasts, or gladiators - let the wild show begin!", "CHEER" } },
    zealous = { { "say", "Conquer the Ring of Law! Break every monster loosed upon this sand and prove our unyielding strength!", "ROAR" } },
    grizzled = { { "say", "Hold the floor in the Ring of Law - clear the early wave fast and drop the arena boss clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you in the Ring of Law, {pal} - together we will win every cheer in this hall!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.brd_lyceum, {
  social = {
    explorer = { { "say", "Deep inside Shadowforge City's grandest halls - the Lyceum and Imperial Seat, {pal}! What monumental dwarven stonework!", "WAVE" } },
    refined = { { "say", "Good evening in Shadowforge City, {pal}. Truly regal dark-iron architecture around the Imperial Seat, despite the emperor's politics.", "BOW" } },
    eccentric = { { "say", "Aha, the Lyceum, {pal}! Notice how those shadowforge braziers light up twice as bright when you dash past with a torch?", "WAVE" } },
    zealous = { { "say", "Stand resolute within Shadowforge City, {pal}! Emperor Thaurissan's fiery tyranny ends right at the Imperial Seat!", "SALUTE" } },
    grizzled = { { "say", "The Lyceum and Imperial Seat, {pal}. Move sharp, light both braziers fast, and watch respawns - glad you are with us.", "NOD" } },
    humble = { { "say", "Reaching the heart of Shadowforge City beside allies as capable as you fills me with real pride, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Monumental triumph in the Imperial Seat, {pal}! The deepest chamber of Shadowforge City mapped and conquered!", "CHEER" } },
    refined = { { "say", "Exquisitely played inside Shadowforge City, {pal}. Outmatching Emperor Thaurissan with such silky elegance is rare.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! Both Lyceum braziers flared sky-high and echoed our triumph straight to the Throne of the Emperor!", "LAUGH" } },
    zealous = { { "say", "Righteous victory claims the Imperial Seat, {pal}! Emperor Thaurissan's dark forge bows before our fire!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook Lyceum sprint and Imperial Seat finish, {pal}. Nobody lagged and the throne fell clean.", "CHUCKLE" } },
    humble = { { "say", "How wonderful to celebrate inside the Imperial Seat together, {pal}! Every step through Shadowforge paid off.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause before crossing the Lyceum, {pal}! Catch your breath while I verify both brazier corners on my map.", "NOD" } },
    refined = { { "say", "Do pause gracefully at the threshold of the Lyceum, {pal}. Torch-bearing sprints require crisp, composed timing.", "NOD" } },
    eccentric = { { "say", "Take five in Shadowforge City, {pal}! I am admiring the exquisitely forged dark-iron hinges on these Vault doors!", "CHUCKLE" } },
    zealous = { { "say", "Gather your fire before the Imperial Seat, {pal}. Steady hearts shatter every guard standing before the Emperor.", "NOD" } },
    grizzled = { { "say", "Full mana before stepping into the Lyceum, {pal}. Once we grab those torches, we do not stop moving.", "NOD" } },
    humble = { { "say", "Please catch a quiet breath here in Shadowforge City, {pal}. You have led us so steadfastly this whole delve.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Sprint through the Lyceum and keep our pace sharp! Follow my lead through the next Shadowforge pack!", "POINT" } },
    refined = { { "say", "Let us briskly sweep the next Shadowforge pack across the Lyceum in crisp, unhurried form, {pal}.", "POINT" } },
    eccentric = { { "say", "Dash onward through the Lyceum! Scatter the next pack of Shadowforge guards and keep moving in grand style!", "CHEER" } },
    zealous = { { "say", "Drive forward through the Lyceum! Break every Shadowforge guard ahead with blazing resolve!", "ROAR" } },
    grizzled = { { "say", "Move fast through the Lyceum - focus torch-bearers, light both braziers, and push straight into the Imperial Seat.", "ROAR" } },
    humble = { { "say", "I will stay right at your shoulder across the Lyceum, {pal} - together we will conquer the Imperial Seat!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.ubrs_rookery, {
  social = {
    explorer = { { "say", "Look down into the Rookery, {pal}! Hundreds of black dragon eggs blanketing the stone floor - what a breathtaking sight!", "WAVE" } },
    refined = { { "say", "Good evening above the Rookery, {pal}. Dreadfully delicate dragon eggs underfoot; do try to step with aristocratic precision.", "BOW" } },
    eccentric = { { "say", "Aha, the Rookery, {pal}! Have you ever wondered how many angry whelps hatch if one clumsy boot scuffs two eggs? Too many!", "WAVE" } },
    zealous = { { "say", "Hold steady above the Rookery, {pal}! Not one twisted spawn of the black dragonflight shall survive our advance!", "SALUTE" } },
    grizzled = { { "say", "The Rookery and Hall of Binding, {pal}. Stick to the wall, do not crack a single egg, and watch your feet - glad you are here.", "NOD" } },
    humble = { { "say", "Crossing the Rookery's fragile floor feels far calmer beside companions as careful as you, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Clean crossing through the Rookery, {pal}! Barely an eggshell cracked and every hatchling handled in style!", "CHEER" } },
    refined = { { "say", "Immaculately navigated across the Rookery, {pal}. Sheer balletic poise amidst a sea of temperamental dragon eggs.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! Even the Father Flame flickered bright gold at how brilliantly we survived the Rookery!", "LAUGH" } },
    zealous = { { "say", "Victory shines clear across the Rookery, {pal}! Neither hatching whelps nor Pyroguard Emberseer breaks our line!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook Rookery clear, {pal}. Nobody charged in shouting and everyone walked out unscathed.", "CHUCKLE" } },
    humble = { { "say", "How wonderful to cheer together past the Rookery's eggs, {pal}! Your calm focus kept every one of us safe.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause on the upper ledge above the Rookery, {pal}! Catch your wind while I chart the safe wall path below.", "NOD" } },
    refined = { { "say", "Do pause calmly clear of the Rookery's egg clusters, {pal}. Haste on this floor leads to truly regrettable headlines.", "NOD" } },
    eccentric = { { "say", "Take five above the Rookery, {pal}! I am counting the shimmering obsidian flecks on that distant Father Flame pillar!", "CHUCKLE" } },
    zealous = { { "say", "Steady your footing above the Rookery, {pal}. Disciplined steps conquer even the dragonflight's hatchery.", "NOD" } },
    grizzled = { { "say", "Check your boots and drink up on the Rookery balcony, {pal}. Hug the wall once we drop down.", "NOD" } },
    humble = { { "say", "Please take a quiet breather here above the Rookery, {pal}. We will cross carefully together when you are set.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Hug the wall across the Rookery straight toward the Hall of Binding! Follow my footsteps cleanly!", "POINT" } },
    refined = { { "say", "Let us briskly neutralize the Rookery's guardians and silence the Father Flame with spotless footwork, {pal}.", "POINT" } },
    eccentric = { { "say", "Tiara-straight down the Rookery edge! Dodge the eggs, burn the whelps, and awaken the Father Flame!", "CHEER" } },
    zealous = { { "say", "Purge the Rookery's dark brood! Advance with blazing discipline and shatter the Hall of Binding!", "ROAR" } },
    grizzled = { { "say", "Move across the Rookery - hug the stone edge, burn any loose whelps fast, and hold tight at the far door.", "ROAR" } },
    humble = { { "say", "I will match your every careful step across the Rookery, {pal} - together we will clear it cleanly!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.ubrs_stadium, {
  social = {
    explorer = { { "say", "Blackhand's Stadium stretching below us and Drakkisath's Throne up the Spire, {pal}! What a colossal fortress arena!", "WAVE" } },
    refined = { { "say", "Good evening in Blackhand's Stadium, {pal}. Rather barbaric arena seating, yet Rend Blackhand's downfall will be exquisite.", "BOW" } },
    eccentric = { { "say", "Well met above Blackhand's Stadium, {pal}! Notice how Victor Nefarius watches from that balcony like a moody theater critic?", "WAVE" } },
    zealous = { { "say", "Stand fearless in Blackhand's Stadium, {pal}! Warchief Rend and General Drakkisath shall fall before our righteous raid!", "SALUTE" } },
    grizzled = { { "say", "Blackhand's Stadium and Hall of Ascension, {pal}. Pace the arena waves, watch the Beast, and save fire gear for Drakkisath.", "NOD" } },
    humble = { { "say", "Facing the upper Spire beside allies as steady as you makes even Drakkisath's Throne feel conquerable, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Colossal victory in Blackhand's Stadium, {pal}! Upper Blackrock Spire charted and crowned from balcony to throne!", "CHEER" } },
    refined = { { "say", "Bravissimo inside Blackhand's Stadium, {pal}. Even Nefarius up on the balcony looked thoroughly scandalized by our poise.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That victory cheer shook every spiked chandelier from Blackhand's Stadium to Drakkisath's Throne!", "LAUGH" } },
    zealous = { { "say", "Righteous glory crowns the Hall of Ascension, {pal}! Rend Blackhand and Drakkisath lie shattered before us!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook Spire clear, {pal}. Clean arena waves, crisp kite on Drakkisath, job done.", "CHUCKLE" } },
    humble = { { "say", "How thrilling to cheer together inside Blackhand's Stadium, {pal}! Proud beyond words to raid alongside you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart breather above Blackhand's Stadium, {pal}! Catch your breath while I check the tunnel toward Drakkisath's Throne.", "NOD" } },
    refined = { { "say", "Do pause calmly in the Hall of Ascension, {pal}. Entering Rend's arena or Drakkisath's throne room breathless is poor form.", "NOD" } },
    eccentric = { { "say", "Take five in Blackhand's Stadium, {pal}! I am estimating how far Gyth's wing-gust blows loose helmets across the sand!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart within the Hall of Ascension, {pal}. Calm warriors stand unbroken before General Drakkisath.", "NOD" } },
    grizzled = { { "say", "Drink up and check your kiting path before pulling Drakkisath's Throne, {pal}. No rushing the final boss.", "NOD" } },
    humble = { { "say", "Please take all the breather you need here in Blackhand's Stadium, {pal}. You have led us so steadily.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Drop into Blackhand's Stadium and march to Drakkisath's Throne! Follow my lead across the Spire!", "POINT" } },
    refined = { { "say", "Let us briskly dismantle Rend's arena waves and conclude General Drakkisath's reign with spotless flair, {pal}.", "POINT" } },
    eccentric = { { "say", "Into Blackhand's Stadium! Ride the waves, dodge Gyth's flame, and dazzle Drakkisath right off that throne!", "CHEER" } },
    zealous = { { "say", "Conquer Blackhand's Stadium and storm Drakkisath's Throne! Crush the Dark Horde with blazing fury!", "ROAR" } },
    grizzled = { { "say", "Push through Blackhand's Stadium - stay stacked on waves, kite clean at Drakkisath, and finish the Spire.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through Blackhand's Stadium and Drakkisath's hall, {pal} - onward together!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.dm_east, {
  social = {
    explorer = { { "say", "Overgrown Highborne arches choking with living vines in the Warpwood Quarter, {pal}! What a wild botanical ruin to map!", "WAVE" } },
    refined = { { "say", "Good day in the Warpwood Quarter, {pal}. Lovely ancient elven colonnades, though rogue satyrs and lashers are dreadful gardeners.", "BOW" } },
    eccentric = { { "say", "Well met in Dire Maul East, {pal}! Notice how those giant lasher petals twitch right before you step past? Cheeky flora!", "WAVE" } },
    zealous = { { "say", "Stand resolute inside the Warpwood Quarter, {pal}! Purge every demonic satyr tainting these ancient elven walks!", "SALUTE" } },
    grizzled = { { "say", "Warpwood Quarter, {pal}. Watch the roaming trees, clear the satyrs clean, and check Alzzin's chamber - glad you are here.", "NOD" } },
    humble = { { "say", "Walking Warpwood Quarter's overgrown cloisters beside allies as watchful as you keeps every step calm, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Splendid clear through the Warpwood Quarter, {pal}! Every vine-draped vault in Dire Maul East neatly charted!", "CHEER" } },
    refined = { { "say", "Bravo in the Warpwood Quarter, {pal}. Immaculate pruning of those terribly unruly lashers and satyrs.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That cheer just shook luminescent spores right off the Conservatory's carved ceiling!", "LAUGH" } },
    zealous = { { "say", "Victory shines bright across the Warpwood Quarter, {pal}! Alzzin's demonic taint crumbles before righteous steel!", "CHEER" } },
    grizzled = { { "say", "Hah - crisp Dire Maul East run, {pal}. Kept clear of wandering trees and dropped Alzzin clean.", "CHUCKLE" } },
    humble = { { "say", "How joyful to celebrate amidst the Warpwood Quarter's ancient stone with you, {pal}! Wonderful work.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart breather on this clear ledge in the Warpwood Quarter, {pal}! Catch your wind while I check the Shrine of Eldretharr.", "NOD" } },
    refined = { { "say", "Do pause gracefully beside the Warpwood Quarter's pillars, {pal}. Brushing thorns from velvet merits a composed moment.", "NOD" } },
    eccentric = { { "say", "Take five in the Warpwood Quarter, {pal}! I am sketching a curiously spiky lasher pod - staying well out of bite range!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart within the Warpwood Quarter, {pal}. Calm focus purges every creeping fel root.", "NOD" } },
    grizzled = { { "say", "Drink up clear of the patrolling lashers in the Warpwood Quarter, {pal}. Watch the ledges before dropping down.", "NOD" } },
    humble = { { "say", "Please take a quiet breather here in the Warpwood Quarter, {pal}. You have led us through these vines so kindly.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Push deeper through the Conservatory and tangled arches of the Warpwood Quarter! Follow my compass!", "POINT" } },
    refined = { { "say", "Let us briskly clear the next tangle of foul satyrs and lashers inside the Warpwood Quarter, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge through the next Warpwood Quarter archway! Time to trim back these overgrown lashers and prowling satyrs!", "CHEER" } },
    zealous = { { "say", "Cleanse the next chamber of the Warpwood Quarter! Sweep away every corrupted foe from these ancient elven halls!", "ROAR" } },
    grizzled = { { "say", "Push into the Warpwood Quarter - watch the roaming ancients, interrupt the satyrs, and pull the next pack clean.", "ROAR" } },
    humble = { { "say", "I will guard your flank through the Warpwood Quarter, {pal} - together we will heal these overgrown halls!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.dm_west, {
  social = {
    explorer = { { "say", "Soaring marble vaults and five glowing arcane pylons inside Capital Gardens, {pal}! What a grand Shen'dralar relic to map!", "WAVE" } },
    refined = { { "say", "Good evening in Capital Gardens, {pal}. Exquisite Highborne masonry, though Prince Tortheldrin's obsession with Immol'thar is tacky.", "BOW" } },
    eccentric = { { "say", "Aha, Dire Maul West, {pal}! Notice how those five arcane pylons hum in five distinct harmonies? Pure mathematical magic!", "WAVE" } },
    zealous = { { "say", "Stand unbroken inside Capital Gardens, {pal}! Shatter the twisted pylons and slay the demon Immol'thar!", "SALUTE" } },
    grizzled = { { "say", "Capital Gardens and Highborne Court, {pal}. Drop all five pylons clean before facing Immol'thar - glad you are with us.", "NOD" } },
    humble = { { "say", "Walking the haunted elegance of Capital Gardens beside allies as steady as you gives me quiet strength, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Grand victory in Capital Gardens, {pal}! Five pylons shattered, Immol'thar vanquished, and every Shen'dralar hall mapped!", "CHEER" } },
    refined = { { "say", "Splendidly executed in Capital Gardens, {pal}. Highborne elegance matched - and decisively surpassed - by our crew.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That triumph just sent violet sparks dancing across the whole Prison of Immol'thar!", "LAUGH" } },
    zealous = { { "say", "Righteous fire claims Capital Gardens, {pal}! Immol'thar and Prince Tortheldrin fall before true resolve!", "CHEER" } },
    grizzled = { { "say", "Hah - crisp Dire Maul West clear, {pal}. Dropped the pylons fast and handled the demon clean.", "CHUCKLE" } },
    humble = { { "say", "How wonderful to cheer together inside the Court of the Highborne, {pal}! Your focus and poise shone bright.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause beside this quiet pylon in Capital Gardens, {pal}! Catch your breath while I note the Athenaeum stairways.", "NOD" } },
    refined = { { "say", "Do pause calmly in the Court of the Highborne, {pal}. Facing an ancient demon prison merits unhurried composure.", "NOD" } },
    eccentric = { { "say", "Take five in Capital Gardens, {pal}! I am inspecting a flickering arcane crystal - promise not to re-energize the prison!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart within Capital Gardens, {pal}. Clear resolve breaks every dark Shen'dralar ward.", "NOD" } },
    grizzled = { { "say", "Drink up clear of the ghostly patrols in Capital Gardens, {pal}. Check every pylon before stepping into the pit.", "NOD" } },
    humble = { { "say", "Please take a peaceful breather here in Capital Gardens, {pal}. You have guided us so steadily past these pylons.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Push deeper across the marble galleries of Capital Gardens! Follow my bearings through the next archway!", "POINT" } },
    refined = { { "say", "Let us briskly restore calm to the next haunted gallery in Capital Gardens in crisp form, {pal}.", "POINT" } },
    eccentric = { { "say", "Onward through Capital Gardens! Time to outsparkle these floating arcane elementals and restless ghosts!", "CHEER" } },
    zealous = { { "say", "Storm the next marble gallery of Capital Gardens! Sweep away every arcane foe blocking our advance!", "ROAR" } },
    grizzled = { { "say", "Move through Capital Gardens - watch the ghostly patrols, interrupt the arcane casters, and clear the next hall clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through Capital Gardens' next hall, {pal} - steady together around every corner!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.dm_north, {
  social = {
    explorer = { { "say", "Gordok Commons stretching wide ahead, {pal}! Secret shortcuts, locked gates, and the legendary Tribute crown to claim!", "WAVE" } },
    refined = { { "say", "Good day in Gordok Commons, {pal}. Rather boisterous ogre architecture, yet claiming King Gordok's Tribute is supreme finesse.", "BOW" } },
    eccentric = { { "say", "Well met in Dire Maul North, {pal}! Did you know sparing the ogre guards lets you wear an actual oversized Tribute crown?", "WAVE" } },
    zealous = { { "say", "Stand tall inside Gordok Commons, {pal}! Discipline and skill shall topple King Gordok and win our rightful Tribute!", "SALUTE" } },
    grizzled = { { "say", "Gordok Commons, {pal}. Hands off the guard bosses if we want full Tribute, and mind the hyenas - glad you are here.", "NOD" } },
    humble = { { "say", "Walking Gordok Commons beside companions as clever and steady as you makes the Tribute run feel effortless, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Hail the new Monarch of Gordok Commons, {pal}! Full Tribute chest unlocked and every secret trap charted!", "CHEER" } },
    refined = { { "say", "Bravo in Gordok Commons, {pal}. Claiming the King's Tribute with spare guards intact is sheer aristocratic mastery.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! Every spared ogre guard in Gordok Commons is bowing low and handing over shiny Tribute buffs!", "LAUGH" } },
    zealous = { { "say", "Victory crowns us atop Gordok's Seat, {pal}! King Gordok falls and the whole hall honors our might!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook Tribute run in Gordok Commons, {pal}. Spared the guards, dropped the King, fat chest waiting.", "CHUCKLE" } },
    humble = { { "say", "How wonderful to claim the Gordok Tribute together, {pal}! Every single clever step paid off thanks to you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause tucked out of patrol sight in Gordok Commons, {pal}! Catch your breath while I time Guard Mol'dar's loop.", "NOD" } },
    refined = { { "say", "Do pause quietly behind this pillar in Gordok Commons, {pal}. Dodging lumbering ogre guards requires serene timing.", "NOD" } },
    eccentric = { { "say", "Take five in Gordok Commons, {pal}! I am inspecting that marvelous goblin frost-trap recipe for Slip'kik!", "CHUCKLE" } },
    zealous = { { "say", "Steady your resolve inside Gordok Commons, {pal}. Patient discipline wins the King's Throne with full honor.", "NOD" } },
    grizzled = { { "say", "Drink up behind the wall in Gordok Commons, {pal}. Let the patrolling ogre guard walk clear before we move.", "NOD" } },
    humble = { { "say", "Please catch a quiet breath here in Gordok Commons, {pal}. Thank you for guiding our Tribute path so carefully.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Push deeper through Gordok Commons! Watch the patrol paths and follow my lead through the next courtyard!", "POINT" } },
    refined = { { "say", "Let us briskly clear the next rather boisterous band of ogres in Gordok Commons in fine style, {pal}.", "POINT" } },
    eccentric = { { "say", "Up the stairs to Gordok's Seat! Dodge the guards, freeze Slip'kik, and claim the shiniest ogre crown in Azeroth!", "CHEER" } },
    zealous = { { "say", "Storm the next courtyard of Gordok Commons! Break every ogre line blocking our path with blazing resolve!", "ROAR" } },
    grizzled = { { "say", "Move tight through Gordok Commons - watch the roaming patrols, interrupt the mages, and pull the next pack clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you on Gordok's Seat, {pal} - together we will earn every piece of the Tribute!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.naxx_arachnid, {
  social = {
    explorer = { { "say", "Towering silk cathedrals inside Naxxramas' Arachnid Quarter, {pal}! Terrifyingly huge webs, yet what wild structure to map!", "WAVE" } },
    refined = { { "say", "Good evening in the Arachnid Quarter, {pal}. Positively appalling cobweb housekeeping; Maexxna clearly dismissed the staff.", "BOW" } },
    eccentric = { { "say", "Well met in the Arachnid Quarter, {pal}! Notice how those giant ceiling webs vibrate like colossal harp strings when spiders scuttle?", "WAVE" } },
    zealous = { { "say", "Stand fearless within the Arachnid Quarter, {pal}! Anub'Rekhan, Faerlina, and Maexxna shall burn before our resolve!", "SALUTE" } },
    grizzled = { { "say", "Arachnid Quarter, {pal}. Poison cleanses ready, watch Anub's locusts, and burn Maexxna's web wraps - glad you are here.", "NOD" } },
    humble = { { "say", "Stepping into the Arachnid Quarter's eerie webs feels far braver beside raid friends as steady as you, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "First-rate clear through the Arachnid Quarter, {pal}! Maexxna's silk cavern charted and conquered clean!", "CHEER" } },
    refined = { { "say", "Splendidly managed inside the Arachnid Quarter, {pal}. Not a speck of spider silk left upon our lapels.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That triumph just shook three glowing web strands clean loose across the Arachnid Quarter!", "LAUGH" } },
    zealous = { { "say", "Righteous fire claims the Arachnid Quarter, {pal}! Not even Maexxna's brood withstands our crusade!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook Arachnid Quarter sweep, {pal}. Crisp dispels, fast web breaks, zero casualties.", "CHUCKLE" } },
    humble = { { "say", "How heartwarming to cheer together inside the Arachnid Quarter, {pal}! Your calm focus carried us past every web.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause clear of the ceiling webs in the Arachnid Quarter, {pal}! Catch your breath while I check the tunnel to Faerlina.", "NOD" } },
    refined = { { "say", "Do pause composedly here in the Arachnid Quarter, {pal}. Checking one's poison wards before Maexxna is pure common sense.", "NOD" } },
    eccentric = { { "say", "Take five in the Arachnid Quarter, {pal}! I am inspecting the tensile strength of this stray silk strand - wildly bouncy!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart within the Arachnid Quarter, {pal}. Disciplined poise shatters Faerlina's frenzy and Maexxna's snare.", "NOD" } },
    grizzled = { { "say", "Drink up and check your nature pots in the Arachnid Quarter, {pal}. Web sprays punish anyone out of position.", "NOD" } },
    humble = { { "say", "Please catch a quiet breath here in the Arachnid Quarter, {pal}. Thank you for keeping everyone freed and safe.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Deeper into the Arachnid Quarter! Clear Anub'Rekhan and Faerlina and storm Maexxna's lair!", "POINT" } },
    refined = { { "say", "Let us briskly sweep these dreadfully oversized arachnids from the Arachnid Quarter in spotless form, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge through the Arachnid Quarter! Dodge the locusts, free the web-cocoons, and topple giant Maexxna!", "CHEER" } },
    zealous = { { "say", "Purge the Arachnid Quarter with blazing steel! Break Faerlina's cult and slay Maexxna!", "ROAR" } },
    grizzled = { { "say", "Push into the Arachnid Quarter - keep cleanses crisp, break web wraps instantly, and burn Maexxna down.", "ROAR" } },
    humble = { { "say", "I will stand faithfully beside you through the Arachnid Quarter, {pal} - together no web can hold us!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.naxx_plague, {
  social = {
    explorer = { { "say", "Glowing green cauldrons and rhythmic eruption corridors in the Plague Quarter, {pal}! Wild hazards to time and map!", "WAVE" } },
    refined = { { "say", "Good evening in the Plague Quarter, {pal}. Dreadfully pungent blight fumes; Heigan's ballroom desperately needs ventilation.", "BOW" } },
    eccentric = { { "say", "Aha, the Plague Quarter, {pal}! Did you know Heigan's eruption floor follows a delightful four-beat ballroom waltz? Watch my feet!", "WAVE" } },
    zealous = { { "say", "Stand unbroken inside the Plague Quarter, {pal}! Noth, Heigan, and Loatheb's vile contagion breaks against our faith!", "SALUTE" } },
    grizzled = { { "say", "Plague Quarter, {pal}. Decurses crisp on Noth, learn the safety dance on Heigan, and time your spores on Loatheb.", "NOD" } },
    humble = { { "say", "Walking the Plague Quarter's glowing corridors beside teammates as steady as you eases every worry, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Flawless victory through the Plague Quarter, {pal}! Every safe tile on Heigan's floor mapped to perfection!", "CHEER" } },
    refined = { { "say", "Bravissimo in the Plague Quarter, {pal}. Dancing across Heigan's floor without scuffing a heel was sheer artistry.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That safety dance through the Plague Quarter was the liveliest choreography in all of Naxxramas!", "LAUGH" } },
    zealous = { { "say", "Righteous resolve conquers the Plague Quarter, {pal}! Loatheb's shadow withers before our radiant triumph!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook Plague Quarter clear, {pal}. Nobody ate a green eruption and Loatheb hit the tiles.", "CHUCKLE" } },
    humble = { { "say", "How joyful to celebrate clean through the Plague Quarter with you, {pal}! Watching everyone nail that dance was amazing.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause outside Heigan's hall in the Plague Quarter, {pal}! Catch your breath while I trace all four safe floor zones.", "NOD" } },
    refined = { { "say", "Do pause calmly clear of the Plague Quarter's vats, {pal}. Graceful footwork on Heigan requires unhurried poise.", "NOD" } },
    eccentric = { { "say", "Take five in the Plague Quarter, {pal}! I am practicing my left-right-left waltz step before Heigan wakes up!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart inside the Plague Quarter, {pal}. Calm discipline outlasts Loatheb's darkest necrotic aura.", "NOD" } },
    grizzled = { { "say", "Check shadow pots, decurses, and bandage timers here in the Plague Quarter, {pal}. Loatheb forgives zero slips.", "NOD" } },
    humble = { { "say", "Please take a quiet breather here in the Plague Quarter, {pal}. Thank you for keeping our steps synchronized.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Step crisp through Heigan's dance and onward to Loatheb! Follow my footing across the Plague Quarter!", "POINT" } },
    refined = { { "say", "Let us briskly waltz past Heigan's eruptions and conclude Loatheb's dreary gloom in crisp style, {pal}.", "POINT" } },
    eccentric = { { "say", "Dance into the Plague Quarter! Left, center, right, grab a glowing Loatheb spore, and watch the fireworks!", "CHEER" } },
    zealous = { { "say", "Purge every drop of blight in the Plague Quarter! Smash Noth, conquer Heigan, and cast down Loatheb!", "ROAR" } },
    grizzled = { { "say", "Into the Plague Quarter - decurse fast, watch Heigan's floor lines, and burn Loatheb clean.", "ROAR" } },
    humble = { { "say", "I will match your every step through the Plague Quarter, {pal} - together we will outlast Loatheb!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.naxx_military, {
  social = {
    explorer = { { "say", "Tiers of fallen knights and Deathcharger stables inside the Military Quarter, {pal}! What a fierce martial wing to chart!", "WAVE" } },
    refined = { { "say", "Good evening in the Military Quarter, {pal}. Impressive armory arches, though the Four Horsemen show terribly grim hospitality.", "BOW" } },
    eccentric = { { "say", "Well met in the Military Quarter, {pal}! Notice how those ghostly warhorses click their hooves in strict parade cadence?", "WAVE" } },
    zealous = { { "say", "Raise your steel inside the Military Quarter, {pal}! Razuvious, Gothik, and the Four Horsemen meet true champions today!", "SALUTE" } },
    grizzled = { { "say", "Military Quarter, {pal}. Mind your rotations on the Four Horsemen and keep both sides balanced at Gothik - glad you are here.", "NOD" } },
    humble = { { "say", "Facing the storied knights of the Military Quarter beside allies as steady as you fills me with real honor, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Historic victory in the Military Quarter, {pal}! The Four Horsemen conquered and every hall logged in golden ink!", "CHEER" } },
    refined = { { "say", "Masterfully fought inside the Military Quarter, {pal}. Textbook corner rotations that outclassed the Four Horsemen themselves.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That triumph just sent four spectral banners fluttering right off the Military Quarter rafters!", "LAUGH" } },
    zealous = { { "say", "Glory thunders through the Military Quarter, {pal}! Even the Four Horsemen kneel before righteous conviction!", "CHEER" } },
    grizzled = { { "say", "Hah - veteran execution in the Military Quarter, {pal}. Crisp mark swaps and zero panic under pressure.", "CHUCKLE" } },
    humble = { { "say", "How thrilling to celebrate victory over the Military Quarter together, {pal}! Every corner rotation was pure teamwork.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause before the Four Horsemen's hall in the Military Quarter, {pal}! Catch your breath while I double-check the corner map.", "NOD" } },
    refined = { { "say", "Do pause composedly here in the Military Quarter, {pal}. Facing legendary knights deserves fresh breath and sharp focus.", "NOD" } },
    eccentric = { { "say", "Take five in the Military Quarter, {pal}! I am sketching a neat little diagram of our four-corner Horsemen waltz!", "CHUCKLE" } },
    zealous = { { "say", "Center your courage inside the Military Quarter, {pal}. Disciplined hearts endure every mark of the Four Horsemen.", "NOD" } },
    grizzled = { { "say", "Review your corner rotation, check flasks, and breathe easy in the Military Quarter, {pal}. Count your marks sharp.", "NOD" } },
    humble = { { "say", "Please take a quiet breather here in the Military Quarter, {pal}. Knowing you have my corner makes all the difference.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Through Razuvious and Gothik straight to the Four Horsemen! Hit every corner mark cleanly in the Military Quarter!", "POINT" } },
    refined = { { "say", "Let us briskly school Instructor Razuvious and outmaneuver the Four Horsemen in the Military Quarter, {pal}.", "POINT" } },
    eccentric = { { "say", "March into the Military Quarter! Rotate corners like clockwork and dazzle all Four Horsemen at once!", "CHEER" } },
    zealous = { { "say", "Break the fallen knights of the Military Quarter! Conquer Gothik and shatter the Four Horsemen!", "ROAR" } },
    grizzled = { { "say", "Into the Military Quarter - watch your mark stacks, swap corners on time, and bring all four down.", "ROAR" } },
    humble = { { "say", "I will hold my corner faithfully beside you in the Military Quarter, {pal} - together we will prevail!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.naxx_construct, {
  social = {
    explorer = { { "say", "Crackling lightning coils and bubbling slime chutes inside the Construct Quarter, {pal}! Pure mad-science architecture to chart!", "WAVE" } },
    refined = { { "say", "Good evening in the Construct Quarter, {pal}. Positively ghastly alchemy labs; Patchwerk clearly skipped finishing school.", "BOW" } },
    eccentric = { { "say", "Aha, the Construct Quarter, {pal}! Feel Thaddius' positive and negative charges tingling right through the floor tiles? Electrifying!", "WAVE" } },
    zealous = { { "say", "Stand unyielding in the Construct Quarter, {pal}! Patchwerk, Grobbulus, Gluth, and Thaddius shall shatter before our steel!", "SALUTE" } },
    grizzled = { { "say", "Construct Quarter, {pal}. Healers sharp on Patchwerk, kite clean on Gluth, and know left from right on Thaddius.", "NOD" } },
    humble = { { "say", "Walking the Construct Quarter's thunderous halls beside allies as steady as you keeps my nerves rock-solid, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Electrifying triumph in the Construct Quarter, {pal}! Patchwerk to Thaddius conquered and charted to the last coil!", "CHEER" } },
    refined = { { "say", "Splendidly executed inside the Construct Quarter, {pal}. Mastering Thaddius' polarity shifts without a single spark astray!", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! Positive on left, negative on right, and dazzling victory straight across the Construct Quarter!", "LAUGH" } },
    zealous = { { "say", "Righteous might shatters the Construct Quarter, {pal}! No stitched horror or living storm endures our fire!", "CHEER" } },
    grizzled = { { "say", "Hah - crisp Construct Quarter sweep, {pal}. Clean polarity swaps on Thaddius and Patchwerk dropped fast.", "CHUCKLE" } },
    humble = { { "say", "How thrilling to celebrate together amidst the Construct Quarter's humming coils, {pal}! Every swap was wonderful.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause clear of the slime pipes in the Construct Quarter, {pal}! Catch your breath before we jump Thaddius' gap.", "NOD" } },
    refined = { { "say", "Do pause calmly here in the Construct Quarter, {pal}. Checking one's polarity assignments calmly avoids shocking mishaps.", "NOD" } },
    eccentric = { { "say", "Take five in the Construct Quarter, {pal}! I am testing which hand is left and which is right twice before Thaddius!", "CHUCKLE" } },
    zealous = { { "say", "Steady your stance inside the Construct Quarter, {pal}. Calm hearts endure Patchwerk's heaviest blows.", "NOD" } },
    grizzled = { { "say", "Top off flasks, watch the jump to Thaddius, and remember your polarity side in the Construct Quarter, {pal}.", "NOD" } },
    humble = { { "say", "Please catch a quiet breath here in the Construct Quarter, {pal}. Thank you for holding us steady through every boss.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Past Patchwerk and Grobbulus straight to Thaddius' platform! Nail the jump and claim the Construct Quarter!", "POINT" } },
    refined = { { "say", "Let us briskly disassemble these dreadful creations across the Construct Quarter with immaculate timing, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge into the Construct Quarter! Dodge Grobbulus' clouds, leap the gap, and spark Thaddius into retirement!", "CHEER" } },
    zealous = { { "say", "Smash every monstrosity in the Construct Quarter! Bring down Patchwerk, Gluth, and Thaddius with blazing might!", "ROAR" } },
    grizzled = { { "say", "Push through the Construct Quarter - watch your polarity debuff on Thaddius and burn clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through the Construct Quarter, {pal} - together even Thaddius cannot break us!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.naxx_frostwyrm, {
  social = {
    explorer = { { "say", "Frostwyrm Lair at the very apex of Naxxramas, {pal}! Facing Sapphiron and Kel'Thuzad - the grandest summit in Azeroth!", "WAVE" } },
    refined = { { "say", "Good evening in Frostwyrm Lair, {pal}. Bitingly cold reception hall, yet defeating Archlich Kel'Thuzad demands supreme poise.", "BOW" } },
    eccentric = { { "say", "Well met inside Frostwyrm Lair, {pal}! Look at that crystal frost twinkling around Sapphiron's ribs - terrifyingly magnificent!", "WAVE" } },
    zealous = { { "say", "Stand fearless inside Frostwyrm Lair, {pal}! Sapphiron and Archlich Kel'Thuzad meet final righteous judgment tonight!", "SALUTE" } },
    grizzled = { { "say", "Frostwyrm Lair, {pal}. Frost gear on for Sapphiron, spread tight for Kel'Thuzad's frost tombs - proud to stand here with you.", "NOD" } },
    humble = { { "say", "Reaching Frostwyrm Lair beside champions as brave and kind as you is the greatest honor of my journey, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "IMMORTAL TRIUMPH in Frostwyrm Lair, {pal}! Kel'Thuzad conquered and Naxxramas' highest summit charted forever!", "CHEER" } },
    refined = { { "say", "Utterly peerless inside Frostwyrm Lair, {pal}. Toppling Sapphiron and Kel'Thuzad with such effortless elegance is pure legend.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That victory roar cracked every frost block in Frostwyrm Lair and left Kel'Thuzad's phylactery ringing!", "LAUGH" } },
    zealous = { { "say", "GLORY CROWNS FROSTWYRM LAIR, {pal}! The Archlich Kel'Thuzad falls before the blazing fire of our raid!", "CHEER" } },
    grizzled = { { "say", "Hah - we actually did it in Frostwyrm Lair, {pal}. Sapphiron and Kel'Thuzad down. Best squad I ever marched with.", "CHUCKLE" } },
    humble = { { "say", "Tears of pure joy inside Frostwyrm Lair, {pal}! Standing beside you when Kel'Thuzad fell is a memory I will treasure forever.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart final pause at the threshold of Frostwyrm Lair, {pal}! Check frost gear while I trace our Kel'Thuzad spread spots.", "NOD" } },
    refined = { { "say", "Do take a calm, regal breath inside Frostwyrm Lair, {pal}. History remembers heroes who face Archliches completely composed.", "NOD" } },
    eccentric = { { "say", "Take five in Frostwyrm Lair, {pal}! I am double-checking my spacing circle so nobody shares an icy tomb on Kel'Thuzad!", "CHUCKLE" } },
    zealous = { { "say", "Steel your heart beneath Frostwyrm Lair's ice, {pal}. Unbroken resolve conquers both Sapphiron and Kel'Thuzad.", "NOD" } },
    grizzled = { { "say", "Check frost resist, flasks, and spread assignments in Frostwyrm Lair, {pal}. One clean pull takes the crown.", "NOD" } },
    humble = { { "say", "Please take a quiet breath here in Frostwyrm Lair, {pal}. Whatever happens next, I am so proud to stand beside you.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Duck behind the ice blocks on Sapphiron and storm Kel'Thuzad's chamber! Claim the summit of Frostwyrm Lair!", "POINT" } },
    refined = { { "say", "Let us briskly shatter Sapphiron and deliver Archlich Kel'Thuzad a historic defeat inside Frostwyrm Lair, {pal}.", "POINT" } },
    eccentric = { { "say", "Into Frostwyrm Lair! Hide behind giant ice cubes, kick Frostbolts, and topple Kel'Thuzad in legendary fashion!", "CHEER" } },
    zealous = { { "say", "Strike down Sapphiron and shatter Archlich Kel'Thuzad! Let blazing victory claim Frostwyrm Lair!", "ROAR" } },
    grizzled = { { "say", "Engage Frostwyrm Lair - line-of-sight the frost bomb, spread on Kel'Thuzad, interrupt Frostbolts, and finish Naxxramas.", "ROAR" } },
    humble = { { "say", "I will give every last spark beside you inside Frostwyrm Lair, {pal} - together we will bring Kel'Thuzad down!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.mc_depths, {
  social = {
    explorer = { { "say", "Standing on the basalt lip of Ragnaros' Lair, {pal}! A literal elemental volcano throne simmering right beneath our boots!", "WAVE" } },
    refined = { { "say", "Good evening at Ragnaros' Lair, {pal}. Positively incandescent centerpiece, though the Firelord displays shocking table manners.", "BOW" } },
    eccentric = { { "say", "Aha, Ragnaros' Lair, {pal}! Notice how the lava swirl spins faster right before Executus yells that famous line?", "WAVE" } },
    zealous = { { "say", "Hold fearless around Ragnaros' Lair, {pal}! Majordomo Executus and the mighty Firelord face righteous reckoning today!", "SALUTE" } },
    grizzled = { { "say", "Ragnaros' Lair, {pal}. Fire resist on, backs to rock walls against knockback, and spread clean - glad you are here.", "NOD" } },
    humble = { { "say", "Facing the Firelord's blazing ring beside raid allies as steady as you fills me with quiet courage, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Volcanic triumph at Ragnaros' Lair, {pal}! The Firelord banished and Sulfuras' chamber charted forever!", "CHEER" } },
    refined = { { "say", "Bravissimo at the Firelord's Throne, {pal}. Banishing Ragnaros without mussing a single lapel is peerless craft.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! Ragnaros splashed straight back down into the magma and left a dazzling pile of shiny epics!", "LAUGH" } },
    zealous = { { "say", "Righteous victory quenches Ragnaros' Lair, {pal}! Even the Firelord bows before our blazing raid!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook Ragnaros kill, {pal}. Nobody flew into the lava and the Sons dropped before the submerge ended.", "CHUCKLE" } },
    humble = { { "say", "How wonderful to cheer together beside Ragnaros' cooled magma ring, {pal}! Honored to stand by your side.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause on solid basalt around Ragnaros' Lair, {pal}! Check fire gear while I map every safe knockback ledge.", "NOD" } },
    refined = { { "say", "Do take a poised, cooling breath beside Ragnaros' Lair, {pal}. Facing an elemental lord warrants crisp hydration.", "NOD" } },
    eccentric = { { "say", "Take five at Ragnaros' Lair, {pal}! I am calculating exact knockback trajectories off this rock wall - thrilling physics!", "CHUCKLE" } },
    zealous = { { "say", "Steel your spirit beside the Firelord's Throne, {pal}. Unshaken hearts endure Ragnaros' fiercest eruption.", "NOD" } },
    grizzled = { { "say", "Fire pots ready, backs against rock, and spread out around Ragnaros' Lair, {pal}. Take your pause before Executus.", "NOD" } },
    humble = { { "say", "Please catch a quiet breath here at Ragnaros' Lair, {pal}. Thank you for carrying us straight to the Firelord.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Fan around the basalt ring of Ragnaros' Lair! Quench the Sons of Flame and banish the Firelord!", "POINT" } },
    refined = { { "say", "Let us briskly demonstrate to Ragnaros at the Firelord's Throne that we arrived precisely on schedule, {pal}.", "POINT" } },
    eccentric = { { "say", "Wake up Ragnaros' Lair! Dodge the magma splashes, banish the fire-adds, and send Sulfuras tumbling!", "CHEER" } },
    zealous = { { "say", "Cast Ragnaros back beneath the mountain! Strike with unstoppable resolve across the Firelord's Throne!", "ROAR" } },
    grizzled = { { "say", "Hold the ring in Ragnaros' Lair - watch knockbacks, burn the Sons of Flame fast, and drop the Firelord.", "ROAR" } },
    humble = { { "say", "I will stand faithfully beside you at Ragnaros' Lair, {pal} - together we will extinguish the Firelord's wrath!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.bwl_labs, {
  social = {
    explorer = { { "say", "Bubbling chromatic alembics lining the Crimson Laboratories, {pal}! Nefarian's twisted halls along the Halls of Strife!", "WAVE" } },
    refined = { { "say", "Good evening in the Crimson Laboratories, {pal}. Dreadfully unethical alchemy benches, yet we bring impeccable poise to Blackwing Lair.", "BOW" } },
    eccentric = { { "say", "Aha, the Crimson Laboratories, {pal}! Look at those glowing draconic flasks fizzing in three colors - delightfully mad!", "WAVE" } },
    zealous = { { "say", "Stand fearless within the Crimson Laboratories, {pal}! Chromaggus and Nefarian's twisted schemes shall crumble before us!", "SALUTE" } },
    grizzled = { { "say", "Crimson Laboratories and Halls of Strife, {pal}. Onyx scale cloaks checked, watch the Suppression Room, and pull technicians tight.", "NOD" } },
    humble = { { "say", "Walking the Crimson Laboratories beside raid companions as calm and steady as you eases every nerve, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Glorious victory across the Crimson Laboratories, {pal}! From Chromaggus to Nefarian's Lair, every chamber charted and won!", "CHEER" } },
    refined = { { "say", "Exquisitely played inside Nefarian's Lair, {pal}. Sheer aristocratic discipline outshone even Lord Victor's grandest tricks.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That triumph just made every chromatic beaker in the Crimson Laboratories chime a joyous fanfare!", "LAUGH" } },
    zealous = { { "say", "Righteous victory thunders through the Halls of Strife, {pal}! Nefarian's wicked flight lies shattered at our feet!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook Crimson Laboratories clear, {pal}. Clean technician bombs, crisp dispels on Chromaggus, Nefarian flat.", "CHUCKLE" } },
    humble = { { "say", "How heartwarming to cheer together inside Nefarian's Lair, {pal}! Proud beyond words to raid alongside such heroes.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause beside these stone pillars in the Crimson Laboratories, {pal}! Check cloaks while I note the lab patrol loops.", "NOD" } },
    refined = { { "say", "Do pause calmly inside the Crimson Laboratories, {pal}. Fastening one's Onyxia Scale Cloak properly is essential etiquette.", "NOD" } },
    eccentric = { { "say", "Take five in the Crimson Laboratories, {pal}! I am inspecting a suspiciously iridescent hourglass sand vial - strictly looking!", "CHUCKLE" } },
    zealous = { { "say", "Steady your resolve along the Halls of Strife, {pal}. Calm hearts endure Shadow Flame and Chromaggus' fierce breaths.", "NOD" } },
    grizzled = { { "say", "Check Onyxia cloaks, hourglass sand, and potions in the Crimson Laboratories, {pal}. Next boss punishes sloppy gear.", "NOD" } },
    humble = { { "say", "Please catch a quiet breath here in the Crimson Laboratories, {pal}. Thank you for guiding us cleanly through the labs.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Through the Crimson Laboratories straight into Nefarian's Lair! Follow my bearings and conquer Blackwing's apex!", "POINT" } },
    refined = { { "say", "Let us briskly dismantle Chromaggus and conclude Lord Nefarian's theatrical reign in spotless style, {pal}.", "POINT" } },
    eccentric = { { "say", "Onward through the Crimson Laboratories! Dodge the technician bombs, outsmart Chromaggus, and rattle Nefarian's throne!", "CHEER" } },
    zealous = { { "say", "Smash the wicked experiments of the Crimson Laboratories! Cast down Chromaggus and Nefarian with blazing might!", "ROAR" } },
    grizzled = { { "say", "Push through the Crimson Laboratories - line-of-sight the breaths, cleanse fast on Chromaggus, and drop Nefarian clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through the Crimson Laboratories and Nefarian's Lair, {pal} - onward together!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.zg_altar, {
  social = {
    explorer = { { "say", "Towering mossy ziggurat steps climbing straight to the Altar of the Blood God, {pal}! Pure ancient Gurubashi grandeur!", "WAVE" } },
    refined = { { "say", "Good evening below the Altar of the Blood God, {pal}. Dramatic stepped masonry, though Hakkar's rituals are dreadfully uncouth.", "BOW" } },
    eccentric = { { "say", "Aha, the Altar of the Blood God, {pal}! Notice how those carved stone serpents gleam emerald whenever the drums roll?", "WAVE" } },
    zealous = { { "say", "Ascend the Altar of the Blood God with blazing heart, {pal}! Hakkar the Soulflayer's dark hunger ends on these steps!", "SALUTE" } },
    grizzled = { { "say", "Altar of the Blood God, {pal}. Clear the high priests first, watch the Sons of Hakkar poison, and keep tight - glad you are here.", "NOD" } },
    humble = { { "say", "Climbing the Altar of the Blood God beside twenty allies as steady as you fills me with quiet strength, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Glorious triumph atop the Altar of the Blood God, {pal}! Hakkar vanquished and every Gurubashi shrine charted!", "CHEER" } },
    refined = { { "say", "Bravo atop the Altar of the Blood God, {pal}. Outmatching an ancient Blood God with such serene poise is sublime.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That victory roar rolled straight off the Altar of the Blood God and set every jungle idol grinning!", "LAUGH" } },
    zealous = { { "say", "Righteous triumph claims the Altar of the Blood God, {pal}! Hakkar the Soulflayer shatters before our devotion!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook Hakkar finish at the Altar of the Blood God, {pal}. Clean poison dips, crisp mind-control sheep, done.", "CHUCKLE" } },
    humble = { { "say", "How thrilling to cheer together atop the Altar of the Blood God, {pal}! Every priest and step was pure teamwork.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause at the foot of the Altar of the Blood God, {pal}! Catch your breath while I verify our priest-shrine sweep.", "NOD" } },
    refined = { { "say", "Do pause calmly on the weathered steps of the Altar of the Blood God, {pal}. Facing a Blood God merits crisp composure.", "NOD" } },
    eccentric = { { "say", "Take five below the Altar of the Blood God, {pal}! I am inspecting a mossy Gurubashi coin wedged between two stones!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart below the Altar of the Blood God, {pal}. Calm warriors stand unbroken against Hakkar's siphon.", "NOD" } },
    grizzled = { { "say", "Drink up and check your crowd-control marks before climbing the Altar of the Blood God, {pal}. Keep poison clean.", "NOD" } },
    humble = { { "say", "Please catch a quiet breath here below the Altar of the Blood God, {pal}. You have led our twenty so steadily.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Up the crimson stairs of the Altar of the Blood God! Follow my lead and bring Hakkar the Soulflayer down!", "POINT" } },
    refined = { { "say", "Let us briskly conclude Hakkar's dreadfully messy blood-rites atop the Altar of the Blood God, {pal}.", "POINT" } },
    eccentric = { { "say", "Storm the Altar of the Blood God! Dip in the snake poison right on cue and spoil Hakkar's grand siphon!", "CHEER" } },
    zealous = { { "say", "Cast down Hakkar the Soulflayer atop the Altar of the Blood God! Purge the Edge of Madness with righteous fire!", "ROAR" } },
    grizzled = { { "say", "Climb the Altar of the Blood God - pull the poison serpent on timer, control mind-controlled allies, and finish Hakkar.", "ROAR" } },
    humble = { { "say", "I will stand faithfully beside you atop the Altar of the Blood God, {pal} - together we will vanquish Hakkar!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.dm_cove, {
  social = {
    explorer = { { "say", "A colossal Defias juggernaut anchored right inside a secret cavern - Ironclad Cove, {pal}! What a jaw-dropping discovery!", "WAVE" } },
    refined = { { "say", "Good evening in Ironclad Cove, {pal}. Shockingly audacious shipbuilding inside a cave, though VanCleef's pirates lack manners.", "BOW" } },
    eccentric = { { "say", "Aha, Ironclad Cove, {pal}! Notice how the ship's brass cannon glints like giant teeth across the dark cavern water? Wild!", "WAVE" } },
    zealous = { { "say", "Stand fearless on the docks of Ironclad Cove, {pal}! Edwin VanCleef's outlaw warship ends right here before it ever sails!", "SALUTE" } },
    grizzled = { { "say", "Ironclad Cove, {pal}. Watch the gangplank patrols, mind Mr. Smite's weapon swaps, and clear the deck clean - glad you are here.", "NOD" } },
    humble = { { "say", "Stepping onto the docks of Ironclad Cove beside allies as brave as you makes boarding that warship exciting, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Grand boarding triumph in Ironclad Cove, {pal}! Edwin VanCleef defeated and the secret Defias juggernaut charted!", "CHEER" } },
    refined = { { "say", "Splendidly boarded in Ironclad Cove, {pal}. Sending VanCleef's brigands overboard with dry boots is supreme elegance.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That victory cheer bounced straight off the juggernaut's wooden hull and startled Cookie's stewpot!", "LAUGH" } },
    zealous = { { "say", "Justice claims the deck of Ironclad Cove, {pal}! VanCleef's treacherous armada sinks before righteous courage!", "CHEER" } },
    grizzled = { { "say", "Hah - clean deck sweep in Ironclad Cove, {pal}. Handled Smite, Greenskin, and VanCleef without a hitch.", "CHUCKLE" } },
    humble = { { "say", "How thrilling to cheer together atop the juggernaut in Ironclad Cove, {pal}! Every gangplank fight was amazing.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause on Ironclad Cove's pier, {pal}! Catch your breath while I sketch the ship's upper decks and rigging.", "NOD" } },
    refined = { { "say", "Do pause calmly on the wooden dock of Ironclad Cove, {pal}. Boarding an outlaw warship deserves poised preparation.", "NOD" } },
    eccentric = { { "say", "Take five in Ironclad Cove, {pal}! I am inspecting that delightfully oversized Goblin Foundry cannon right behind us!", "CHUCKLE" } },
    zealous = { { "say", "Steady your steel on Ironclad Cove's pier, {pal}. Calm focus shatters VanCleef's hidden guards on the quarterdeck.", "NOD" } },
    grizzled = { { "say", "Drink up and clear the lower planks before pulling Mr. Smite in Ironclad Cove, {pal}. Watch the stun swaps.", "NOD" } },
    humble = { { "say", "Please catch a quiet breath here on Ironclad Cove's dock, {pal}. You have led us safely all the way to the ship.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Push deeper along the timber walkways of Ironclad Cove! Follow my lead up the next ramp!", "POINT" } },
    refined = { { "say", "Let us briskly tidy up the next unruly band of Defias buccaneers inside Ironclad Cove, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge along the creaking planks of Ironclad Cove! Time to surprise the next deck crew with dazzling footwork!", "CHEER" } },
    zealous = { { "say", "Storm the next timber ramp in Ironclad Cove! Break every Defias pirate standing in our path!", "ROAR" } },
    grizzled = { { "say", "Move up the planks in Ironclad Cove - pull the pirates back off the ramp, watch patrols, and burn clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you along Ironclad Cove's walkways, {pal} - steady together on the next pull!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.mara_falls, {
  social = {
    explorer = { { "say", "Crystal cascades plunging into glowing emerald pools at Earth Song Falls, {pal}! Maraudon's inner cavern is pure paradise!", "WAVE" } },
    refined = { { "say", "Good day beside Earth Song Falls, {pal}. Positively breathtaking subterranean waterfalls - almost makes one forgive Princess Theradras.", "BOW" } },
    eccentric = { { "say", "Well met at Earth Song Falls, {pal}! Notice how the mist over Zaetar's Grave sparkles like crushed diamond dust? Marvelous!", "WAVE" } },
    zealous = { { "say", "Stand resolute beside Earth Song Falls, {pal}! Cleanse the creeping blight around Zaetar's Grave and subdue Theradras!", "SALUTE" } },
    grizzled = { { "say", "Earth Song Falls and Zaetar's Grave, {pal}. Watch the ledges on Princess Theradras' knockback and mind Rotgrip - glad you are here.", "NOD" } },
    humble = { { "say", "Walking beside the crystal waters of Earth Song Falls with friends as steady as you fills me with quiet wonder, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Radiant victory beside Earth Song Falls, {pal}! Zaetar's Grave charted and Princess Theradras conquered in grand style!", "CHEER" } },
    refined = { { "say", "Splendidly managed at Earth Song Falls, {pal}. Gracefully dodging earth-shaking boulders right beside crystal waterfalls.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That triumphant cheer sent rainbows dancing clean across the Singing Pools of Maraudon!", "LAUGH" } },
    zealous = { { "say", "Righteous triumph rings over Earth Song Falls, {pal}! Peace returns at last to Zaetar's Grave!", "CHEER" } },
    grizzled = { { "say", "Hah - crisp clear around Earth Song Falls, {pal}. Handled Rotgrip and Theradras without a single wet boot.", "CHUCKLE" } },
    humble = { { "say", "How heartwarming to celebrate beside the shimmering pools of Earth Song Falls, {pal}! Wonderful teamwork.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause beside these crystal cascades at Earth Song Falls, {pal}! Catch your breath while I sketch the island path ahead.", "NOD" } },
    refined = { { "say", "Do pause serenely beside the Singing Pools at Earth Song Falls, {pal}. Even deep caverns grant moments of exquisite calm.", "NOD" } },
    eccentric = { { "say", "Take five at Earth Song Falls, {pal}! I am admiring a wonderfully translucent pink crystal sticking out of the cavern wall!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart beside Earth Song Falls, {pal}. Calm discipline conquers Princess Theradras' rumbling stone.", "NOD" } },
    grizzled = { { "say", "Drink up on dry rock beside Earth Song Falls, {pal}. Keep clear of the water edge before we pull Rotgrip.", "NOD" } },
    humble = { { "say", "Please rest gently beside Earth Song Falls' glowing pools, {pal}. You have led us so steadily through Maraudon.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Push deeper past the glowing pools of Earth Song Falls! Follow my lead across the next stone bridge!", "POINT" } },
    refined = { { "say", "Let us briskly clear the next unruly elemental pack beside Earth Song Falls in crisp form, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge along the shimmering pools of Earth Song Falls! Time to outdance the next pack of lumbering rock giants!", "CHEER" } },
    zealous = { { "say", "Advance past the crystal cascades of Earth Song Falls! Shatter every corrupted foe blocking our path!", "ROAR" } },
    grizzled = { { "say", "Move across Earth Song Falls - keep your backs clear of the water's edge, watch patrols, and pull clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you at Zaetar's Grave and Earth Song Falls, {pal} - together we will prevail!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.org_strength, {
  social = {
    explorer = { { "say", "Always electric stepping into Orgrimmar's Valley of Strength, {pal}! Roofs packed with heroes swapping wild raid routes!", "WAVE" } },
    refined = { { "say", "Good day in the Valley of Strength, {pal}. Boldly dramatic iron spikes and red sandstone - Orgrimmar certainly makes a statement.", "BOW" } },
    eccentric = { { "say", "Well met in the Valley of Strength, {pal}! Did you know the bank roof has the absolute finest acoustics for yelling trade puns?", "WAVE" } },
    zealous = { { "say", "Stand proud beneath the soaring war-banners of the Valley of Strength, {pal}! The heart of Horde resolve beats right here!", "SALUTE" } },
    grizzled = { { "say", "Valley of Strength, {pal}. Repair at the anvil, check the auction house, and watch the Drag crowds - good seeing you in town.", "NOD" } },
    humble = { { "say", "How heartwarming to bump into a friendly face amid the ringing anvils of the Valley of Strength, {pal}!", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Grand cheer echoing off the Valley of Strength's crimson towers, {pal}! Even the wyvern riders overhead heard that one!", "CHEER" } },
    refined = { { "say", "Splendidly done in the Valley of Strength, {pal}. Cultured brilliance shining right beside Orgrimmar's busiest square.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That triumphant cheer just made half the folks perched on Orgrimmar's bank roof hop in unison!", "LAUGH" } },
    zealous = { { "say", "Victory roars proud across the Valley of Strength, {pal}! Let every banner in Orgrimmar salute our triumph!", "CHEER" } },
    grizzled = { { "say", "Hah - good cheer in the Valley of Strength, {pal}. Earned yourself a cold mug down in the Drag.", "CHUCKLE" } },
    humble = { { "say", "Sharing such a warm laugh right here in the Valley of Strength makes Orgrimmar feel like home, {pal}!", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart supply pause in the Valley of Strength, {pal}! Catch your breath while I check the latest Drag merchant charts.", "NOD" } },
    refined = { { "say", "Do pause composedly near the Valley of Strength's shaded alcoves, {pal}. Even bustling capitals reward a calm breath.", "NOD" } },
    eccentric = { { "say", "Take five in the Valley of Strength, {pal}! I am counting how many kodos fit on the bank steps without bumping horns!", "CHUCKLE" } },
    zealous = { { "say", "Hone your steel and center your fire in the Valley of Strength, {pal}. Orgrimmar's anvils forge champions.", "NOD" } },
    grizzled = { { "say", "Repair your gear and top off flasks here in the Valley of Strength, {pal}. Rest easy while inside solid walls.", "NOD" } },
    humble = { { "say", "Please take a peaceful breather here in the Valley of Strength, {pal}. Always a joy sharing town time with you.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Packs stocked in the Valley of Strength! Out Orgrimmar's great iron gates, {pal} - new horizons await!", "POINT" } },
    refined = { { "say", "Errands concluded in the Valley of Strength. Shall we depart Orgrimmar's gates in impeccable form, {pal}?", "POINT" } },
    eccentric = { { "say", "Off the bank roof and out the Valley of Strength! Time to take our wildest new gear into glorious field trials!", "CHEER" } },
    zealous = { { "say", "March forth from the Valley of Strength! Carry Orgrimmar's blazing pride beyond the gates to victory!", "ROAR" } },
    grizzled = { { "say", "Done shopping in the Valley of Strength - weapons sharp, potions stocked, out the gate.", "ROAR" } },
    humble = { { "say", "Rested and ready beside you in the Valley of Strength, {pal} - lead on beyond Orgrimmar's gates!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.org_cleft, {
  social = {
    explorer = { { "say", "Secret tunnels and hidden canyon caverns inside the Cleft of Shadow, {pal}! Even Ragefire's fiery mouth glows right below!", "WAVE" } },
    refined = { { "say", "Good evening in the Cleft of Shadow, {pal}. Terribly moody subterranean lighting, though discreet alcoves have their uses.", "BOW" } },
    eccentric = { { "say", "Aha, the Cleft of Shadow, {pal}! Notice how green torches and Ragefire magma tint these cave walls electric violet? Neat!", "WAVE" } },
    zealous = { { "say", "Keep your resolve clear inside the Cleft of Shadow, {pal}! Even among whispered schemes, true conviction never wavers!", "SALUTE" } },
    grizzled = { { "say", "Cleft of Shadow, {pal}. Keep one hand on your coin purse and eyes past the pillars - good seeing a friend down here.", "NOD" } },
    humble = { { "say", "Even the hush of the Cleft of Shadow feels warm and reassuring when I run into a friend like you, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Clever milestone in the Cleft of Shadow, {pal}! That cheer echoed clean down to the Ragefire chasm ledge!", "CHEER" } },
    refined = { { "say", "Splendidly done inside the Cleft of Shadow, {pal}. Velvet-gloved wit fits these dimly lit caverns like a charm.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That laugh bounced off four shadowed alcoves in the Cleft of Shadow and startled a floating imp!", "LAUGH" } },
    zealous = { { "say", "Bright courage rings clear even inside the Cleft of Shadow, {pal}! No dim cavern hides true triumph!", "CHEER" } },
    grizzled = { { "say", "Hah - sharp job down in the Cleft of Shadow, {pal}. Good seeing folk keep their heads sharp down here.", "CHUCKLE" } },
    humble = { { "say", "How bright your warm cheer makes the Cleft of Shadow feel, {pal}! Glad to share a smile in these caves.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart quiet pause in the Cleft of Shadow, {pal}! Cool cave air beats the midday Durotar glare while I sort my maps.", "NOD" } },
    refined = { { "say", "Do pause calmly in the cool hush of the Cleft of Shadow, {pal}. Quiet shadows offer welcome relief from market noise.", "NOD" } },
    eccentric = { { "say", "Take five in the Cleft of Shadow, {pal}! I am studying why these cavern braziers crackle faintly blue - marvelous!", "CHUCKLE" } },
    zealous = { { "say", "Center your thoughts inside the Cleft of Shadow, {pal}. Disciplined focus sees straight through every whisper.", "NOD" } },
    grizzled = { { "say", "Cool shade and quiet corners in the Cleft of Shadow, {pal}. Restock reagents and stay sharp.", "NOD" } },
    humble = { { "say", "Please rest comfortably here in the cool quiet of the Cleft of Shadow, {pal}. No hurry at all.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Out of the Cleft of Shadow or straight down into Ragefire Chasm! Follow my lantern into adventure!", "POINT" } },
    refined = { { "say", "Reagents secured in the Cleft of Shadow. Shall we step back into the fray with crisp elegance, {pal}?", "POINT" } },
    eccentric = { { "say", "Up from the Cleft of Shadow! Fresh arcane curiosities packed and itching for a grand field test!", "CHEER" } },
    zealous = { { "say", "Step forth from the Cleft of Shadow with blazing resolve! Let every foe beyond these caverns tremble!", "ROAR" } },
    grizzled = { { "say", "Done lurking in the Cleft of Shadow - kit checked, steel sharp, move out.", "ROAR" } },
    humble = { { "say", "Ready whenever you are here in the Cleft of Shadow, {pal} - I will gladly walk beside you anywhere!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.org_spirits, {
  social = {
    explorer = { { "say", "Peaceful ponds and thatched Darkspear huts all across the Valley of Spirits, {pal}! Pure Horde heritage!", "WAVE" } },
    refined = { { "say", "Good day in the Valley of Spirits, {pal}. Dignified tranquility beside the Darkspear ponds - refreshingly civil.", "BOW" } },
    eccentric = { { "say", "Well met in the Valley of Spirits, {pal}! Notice how the drumbeats bounce cleanly off the canyon ponds?", "WAVE" } },
    zealous = { { "say", "Salute the ancestors beside these totems, {pal}! Honor and blazing purpose anchor the Valley of Spirits!", "SALUTE" } },
    grizzled = { { "say", "Valley of Spirits, {pal}. Quietest ground in Orgrimmar to sharpen blades and clear your head - glad you are here.", "NOD" } },
    humble = { { "say", "How serene it feels to cross the Valley of Spirits, {pal}. I could listen to those drums all day.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Grand cheer rising from the Valley of Spirits clear up to the canyon rim, {pal}! What a proud Horde moment!", "CHEER" } },
    refined = { { "say", "Splendidly carried off in the Valley of Spirits, {pal}. Composed grace worthy of a Darkspear elder.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! Even the painted spirit-totems in the Valley of Spirits seemed to grin wider at that celebration!", "LAUGH" } },
    zealous = { { "say", "Victory rings proud between the carved totems, {pal}! Honor shines across the Valley of Spirits!", "CHEER" } },
    grizzled = { { "say", "Hah - solid cheer in the Valley of Spirits, {pal}. Good hearing honest pride over the Darkspear drums.", "CHUCKLE" } },
    humble = { { "say", "Sharing warm joy beside the Valley of Spirits' tranquil ponds makes my heart glow, {pal}! Well done.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Peaceful breather beside the Valley of Spirits' cool waters, {pal}! Catch your breath while I tidy my Kalimdor notes.", "NOD" } },
    refined = { { "say", "Do pause calmly in the Valley of Spirits, {pal}. Tranquil ponds and steady shade invite poised restoration.", "NOD" } },
    eccentric = { { "say", "Take five in the Valley of Spirits, {pal}! I am admiring the glowing ripples under that thatched Darkspear awning!", "CHUCKLE" } },
    zealous = { { "say", "Center your spirit beside these totems, {pal}. Quiet wisdom forges the fiercest courage in battle.", "NOD" } },
    grizzled = { { "say", "Take a quiet minute by the Valley of Spirits' water, {pal}. Good spot to breathe before the next march.", "NOD" } },
    humble = { { "say", "Please enjoy a gentle rest here in the Valley of Spirits, {pal}. You have earned every peaceful moment.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "From the Valley of Spirits straight out onto the frontier! Follow my compass into fresh adventure!", "POINT" } },
    refined = { { "say", "Composed and ready beneath the Valley of Spirits' carved masks. Let us march forth with impeccable resolve, {pal}.", "POINT" } },
    eccentric = { { "say", "Out from the Valley of Spirits! Spirits bright, packs full, and wild discoveries waiting right beyond the ridge!", "CHEER" } },
    zealous = { { "say", "Answer the drums of the Valley of Spirits! March forth with blazing honor and conquer!", "ROAR" } },
    grizzled = { { "say", "Done resting in the Valley of Spirits - gear tight, blades up, back to the front.", "ROAR" } },
    humble = { { "say", "Rested and grateful beside the Darkspear ponds, {pal} - I will walk right beside you wherever duty calls!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.uc_apothecarium, {
  social = {
    explorer = { { "say", "Glowing green canals and towering underground vaults inside the Apothecarium, {pal}! What a wild subterranean metropolis!", "WAVE" } },
    refined = { { "say", "Good evening in the Apothecarium, {pal}. Dreadfully sharp alchemy fumes, yet Undercity's gothic vaults hold grand symmetry.", "BOW" } },
    eccentric = { { "say", "Aha, the Apothecarium, {pal}! Look at those giant bubbling emerald vats - do you think they glow brighter if you hum to them?", "WAVE" } },
    zealous = { { "say", "Stand sharp beneath Undercity's banners in the Apothecarium, {pal}! Relentless will outlives every trial!", "SALUTE" } },
    grizzled = { { "say", "Undercity's Apothecarium, {pal}. Watch the green slime canals and mind the elevators on your way out - glad you are here.", "NOD" } },
    humble = { { "say", "Even the eerie green glow of the Apothecarium feels warm when I cross paths with a friend like you, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Brilliant cheer ringing through the Apothecarium's vaulted rings, {pal}! Even the vats bubbled over that triumph!", "CHEER" } },
    refined = { { "say", "Exquisitely done in the Apothecarium, {pal}. Immaculate wit shining brightly over Undercity's glowing green canals.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That joyful laugh just sent emerald bubbles popping in rhythmic triplets across the Apothecarium!", "LAUGH" } },
    zealous = { { "say", "Triumph echoes across the Apothecarium, {pal}! Unyielding hearts claim victory everywhere!", "CHEER" } },
    grizzled = { { "say", "Hah - crisp job in Undercity, {pal}. Even the Apothecarium alchemists gave a nod to that one.", "CHUCKLE" } },
    humble = { { "say", "How warmly your smile brightens the Apothecarium's pale stone, {pal}! Always a joy celebrating with you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart stop along the Apothecarium, {pal}! Restock vials while I check the eastern crypt maps.", "NOD" } },
    refined = { { "say", "Do pause calmly clear of the Apothecarium's splashes, {pal}. One must guard fine lace around bubbling flasks.", "NOD" } },
    eccentric = { { "say", "Take five in the Apothecarium, {pal}! I am admiring a wonderfully luminous glass alembic - strictly hands-off!", "CHUCKLE" } },
    zealous = { { "say", "Steady your resolve inside Undercity's vaults, {pal}. Calm discipline prepares us for every clash beyond the elevators.", "NOD" } },
    grizzled = { { "say", "Top off potions in the Apothecarium and catch your breath, {pal}. Wait for the elevator door instead of jumping.", "NOD" } },
    humble = { { "say", "Please take a quiet breather here in Undercity, {pal}. It is good to rest a while.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Up the Undercity lifts from the Apothecarium and out into Tirisfal! New eastern trails await!", "POINT" } },
    refined = { { "say", "Elixirs packed in the Apothecarium. Shall we ascend to the surface and conduct business in crisp style, {pal}?", "POINT" } },
    eccentric = { { "say", "Out of the Apothecarium and up the lifts! Fresh flasks rattling and grand field experiments awaiting!", "CHEER" } },
    zealous = { { "say", "Ride forth from the Apothecarium! Carry unbroken resolve across the Eastern Kingdoms!", "ROAR" } },
    grizzled = { { "say", "Potions stocked in the Apothecarium - take the lift clean and move out.", "ROAR" } },
    humble = { { "say", "Restocked and grateful here in the Apothecarium, {pal} - I will gladly march beside you into the world!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.tb_rises, {
  social = {
    explorer = { { "say", "Soaring rope bridges linking the rises of Thunder Bluff, {pal}! Best bird's-eye view in all Kalimdor!", "WAVE" } },
    refined = { { "say", "Good day atop Thunder Bluff's rises, {pal}. Crisp open air and sweeping horizons - positively grand sky-balconies.", "BOW" } },
    eccentric = { { "say", "Well met on {subzone}, {pal}! Have you noticed the painted totems sing a gentle woodwind chord whenever clouds drift past?", "WAVE" } },
    zealous = { { "say", "Stand tall atop Thunder Bluff's proud mesas, {pal}! From the high rise, honor watches over the plains!", "SALUTE" } },
    grizzled = { { "say", "Thunder Bluff's rises, {pal}. Mind the bridge rails and wait for the lift platforms - always good seeing you up here.", "NOD" } },
    humble = { { "say", "What quiet peace to meet a dear friend high upon {subzone}, {pal}. Thunder Bluff's open sky heals the soul.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Soaring cheer sweeping across the high rise, {pal}! Even Mulgore below heard our joy!", "CHEER" } },
    refined = { { "say", "Gracefully done upon Thunder Bluff's rises, {pal}. Truly an achievement worthy of these majestic sky-mesas.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That bright laugh made every colorful wind-chime on the high rise tinkle in joyful harmony!", "LAUGH" } },
    zealous = { { "say", "Triumph rings across every high mesa of Thunder Bluff, {pal}! Righteous hearts soar above the clouds!", "CHEER" } },
    grizzled = { { "say", "Hah - good cheer atop the high rise, {pal}. Best view in the Horde for celebrating a job done clean.", "CHUCKLE" } },
    humble = { { "say", "How heartwarming to celebrate beneath Thunder Bluff's vast sky with you, {pal}! Your spirit lifts the air here.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Peaceful breather on {subzone}, {pal}! Enjoy the Mulgore panorama while I sketch the wind-rider routes.", "NOD" } },
    refined = { { "say", "Do unwind serenely atop {subzone}, {pal}. Clean mountain air and gentle views restore impeccable composure.", "NOD" } },
    eccentric = { { "say", "Take five on Thunder Bluff's rises, {pal}! I am watching cloud shadows race across Mulgore's golden hills below!", "CHUCKLE" } },
    zealous = { { "say", "Gather calm focus atop {subzone}, {pal}. Grounded wisdom builds unstoppable courage before we descend.", "NOD" } },
    grizzled = { { "say", "Kick back on {subzone} and mend your kit, {pal}. Calm up here beats rushing down the lifts.", "NOD" } },
    humble = { { "say", "Please take all the peaceful rest you wish here on {subzone}, {pal}. Such a blessing sharing this view with you.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Down the Thunder Bluff lifts from {subzone} and out onto Kalimdor's grand trails! Adventure calls!", "POINT" } },
    refined = { { "say", "Refreshed atop {subzone}. Shall we descend gracefully and bring crisp order to the frontier below, {pal}?", "POINT" } },
    eccentric = { { "say", "Off {subzone} and onto the wind-riders! Sky-high inspiration ready for daring fieldwork below!", "CHEER" } },
    zealous = { { "say", "Ride forth from Thunder Bluff's rises! Carry steadfast strength across every plain and peak ahead!", "ROAR" } },
    grizzled = { { "say", "Done resting on {subzone} - gear mended, take the lift down, and move out.", "ROAR" } },
    humble = { { "say", "Rested and thankful atop Thunder Bluff, {pal} - I will gladly journey beside you wherever the wind leads!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.sw_districts, {
  social = {
    explorer = { { "say", "White stone arches and blue tiled spires across Stormwind, {pal}! Every ward here holds a grand story!", "WAVE" } },
    refined = { { "say", "Charmed to meet you beneath Stormwind's marble arches, {pal}. Immaculate masonry and royal banners - true civilization.", "BOW" } },
    eccentric = { { "say", "Well met along Stormwind's grand avenues, {pal}! Did you hear the city bells chime in perfect fifths?", "WAVE" } },
    zealous = { { "say", "Stand proud beneath Stormwind's golden lions, {pal}! Shining duty guards every stone of this city!", "SALUTE" } },
    grizzled = { { "say", "Stormwind's walls, {pal}. Mend your kit, restock your pack, and stay sharp - glad you are here.", "NOD" } },
    humble = { { "say", "What a lovely day to walk Stormwind's stone avenues beside a friend as kind as you, {pal}!", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Capital cheer echoing clean across Stormwind's white towers, {pal}! What a glorious city celebration!", "CHEER" } },
    refined = { { "say", "Bravo in Stormwind, {pal}. Effortless elegance that would turn heads right along the grand stone promenade.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That bright laugh sent sparkling ripples clean down Stormwind's stone waterways!", "LAUGH" } },
    zealous = { { "say", "Righteous joy rings beneath Stormwind's golden bells, {pal}! Let the city's proud banners shine for our triumph!", "CHEER" } },
    grizzled = { { "say", "Hah - fine cheer inside Stormwind's walls, {pal}. Earned a warm mug after that kind of work.", "CHUCKLE" } },
    humble = { { "say", "How heartwarming to share a happy smile along Stormwind's white stone avenues with you, {pal}! Truly wonderful.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause beside Stormwind's stone bridges, {pal}! Rest easy while I check my eastern kingdom charts.", "NOD" } },
    refined = { { "say", "Do pause gracefully along Stormwind's marble walkways, {pal}. Fine city stonework invites a calm stroll.", "NOD" } },
    eccentric = { { "say", "Take five beside Stormwind's cobbled arches, {pal}! I am admiring the carved lion medallions along every parapet!", "CHUCKLE" } },
    zealous = { { "say", "Rest steady beside Stormwind's bright stone walls, {pal}. Quiet reflection strengthens our resolve for the road ahead.", "NOD" } },
    grizzled = { { "say", "Mend your gear and unwind inside Stormwind's stone walls, {pal}. Good rest while safe in the capital.", "NOD" } },
    humble = { { "say", "Please enjoy a peaceful rest beneath Stormwind's gentle blue roofs, {pal}. Always a treat spending town time with you.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Out through Stormwind's grand gates! Follow my compass onto the storied roads of the Eastern Kingdoms!", "POINT" } },
    refined = { { "say", "Supplies immaculate across Stormwind's districts. Shall we ride past the grand gates in crisp style, {pal}?", "POINT" } },
    eccentric = { { "say", "March out past Stormwind's stone bridges! Bags bursting with curiosities and bold adventures waiting beyond the gates!", "CHEER" } },
    zealous = { { "say", "Stride forth beneath Stormwind's golden lions! Carry blazing honor beyond these white walls!", "ROAR" } },
    grizzled = { { "say", "Kit mended inside Stormwind - out the main gates and back to business.", "ROAR" } },
    humble = { { "say", "Rested and grateful here in Stormwind, {pal} - I will stand right beside you wherever the road leads!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.if_forge, {
  social = {
    explorer = { { "say", "The Great Forge glowing at Ironforge's heart, {pal}! Pure paradise!", "WAVE" } },
    refined = { { "say", "Good day beside the Great Forge, {pal}. Monumental dwarven stonecraft - warmly lit, solid, and wonderfully impervious to snow.", "BOW" } },
    eccentric = { { "say", "Aha, the Great Forge, {pal}! Three whistling bellows, two steam-clocks, pure heaven!", "WAVE" } },
    zealous = { { "say", "Stand unyielding beside the Great Forge, {pal}! Ironforge's eternal flames temper the sharpest courage in the realm!", "SALUTE" } },
    grizzled = { { "say", "The Great Forge, {pal}. Fix your plate, warm your boots by the lava ring, and stay sharp - glad you are here.", "NOD" } },
    humble = { { "say", "How cozy it feels to meet a dear friend amid the warm glow of Ironforge's Great Forge, {pal}!", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Roaring triumph echoing from the Great Forge, {pal}! Worthy of a museum plaque!", "CHEER" } },
    refined = { { "say", "Splendidly executed beside the Great Forge, {pal}. Polished excellence gleaming brighter than freshly hammered gold.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That cheer rattled every gleaming brass cog clear across the Great Forge!", "LAUGH" } },
    zealous = { { "say", "Victory rings louder than every hammer on the Great Forge, {pal}! Steadfast might shines through the mountain!", "CHEER" } },
    grizzled = { { "say", "Hah - sturdy cheer by the Great Forge, {pal}. Best warm stone in Khaz Modan for a well-earned grin.", "CHUCKLE" } },
    humble = { { "say", "Sharing warm laughter beside the Great Forge's glowing rings makes Ironforge feel truly welcoming, {pal}!", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart stop beside the Great Forge, {pal}! Warm up while I copy a few mountain charts.", "NOD" } },
    refined = { { "say", "Do pause comfortably beside the Great Forge's warm glow, {pal}. Unhurried elegance beats shivering outside in Dun Morogh.", "NOD" } },
    eccentric = { { "say", "Take five near the Great Forge, {pal}! I am inspecting a wonderfully whirring bellows - zero explosions so far!", "CHUCKLE" } },
    zealous = { { "say", "Warm your hands and center your resolve by the Great Forge, {pal}. Tempered steel holds firm on every ridge.", "NOD" } },
    grizzled = { { "say", "Repair at the Great Forge anvils and thaw your boots, {pal}. Cold mountain road outside.", "NOD" } },
    humble = { { "say", "Please take a cozy breather beside the Great Forge, {pal}. Always a comfort sharing warmth with you.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Out from the Great Forge and through Ironforge's colossal mountain gates! New trails await!", "POINT" } },
    refined = { { "say", "Steel honed at the Great Forge. Shall we step out past Ironforge's gates in spotless form, {pal}?", "POINT" } },
    eccentric = { { "say", "Charge out from the Great Forge! Fresh gadgets ticking and grand discoveries outside!", "CHEER" } },
    zealous = { { "say", "March forth from the Great Forge! Carry mountain-forged courage into battle!", "ROAR" } },
    grizzled = { { "say", "Armor mended at the Great Forge - out Ironforge's gates and into the snow.", "ROAR" } },
    humble = { { "say", "Warmed and ready beside the Great Forge, {pal} - I will stand right with you wherever our trail climbs!", "SALUTE" } },
  },
})

addVoices(SZ.LINES.darn_temple, {
  social = {
    explorer = { { "say", "Silver moonwells beneath the Temple of the Moon and its ancient boughs, {pal}! Pure living legend!", "WAVE" } },
    refined = { { "say", "Good evening by the Temple of the Moon, {pal}. Exquisite alabaster arches and serene twilight - truly Darnassus' finest view.", "BOW" } },
    eccentric = { { "say", "Well met beside the Temple of the Moon, {pal}! Notice how starlight shimmers across the temple ponds in spiral waves?", "WAVE" } },
    zealous = { { "say", "Stand steadfast before the Temple of the Moon, {pal}! Ancient grace and unbroken devotion guard these silver halls!", "SALUTE" } },
    grizzled = { { "say", "Temple of the Moon, {pal}. Quietest stone in Kalimdor to check your gear - good seeing you here.", "NOD" } },
    humble = { { "say", "How peaceful it feels to meet a trusted friend beside the Temple of the Moon's glowing waters, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Graceful cheer rising above the Temple of the Moon, {pal}! Even the soaring hippogryphs wheeled in salute!", "CHEER" } },
    refined = { { "say", "Exquisitely done beside the Temple of the Moon, {pal}. Pure timeless poise fitting Darnassus' marble halls.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That bright laugh sent silvery ripples dancing across every moonwell near the Temple of the Moon!", "LAUGH" } },
    zealous = { { "say", "Bright triumph shines beneath the Temple of the Moon, {pal}! Radiant resolve illuminates every silver bough!", "CHEER" } },
    grizzled = { { "say", "Hah - fine cheer by the Temple of the Moon, {pal}. Even these serene halls appreciate solid work.", "CHUCKLE" } },
    humble = { { "say", "Sharing warm joy beneath the Temple of the Moon's silver boughs fills my heart with gratitude, {pal}!", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Serene pause beside the Temple of the Moon's calm pool, {pal}! Catch your breath while I update my Kalimdor charts.", "NOD" } },
    refined = { { "say", "Do pause calmly in the Temple of the Moon, {pal}. Such serenity restores flawless poise.", "NOD" } },
    eccentric = { { "say", "Take five by the Temple of the Moon, {pal}! I am counting the glowing silver fireflies hovering over the moonwell!", "CHUCKLE" } },
    zealous = { { "say", "Draw calm breath before the Temple of the Moon, {pal}. Quiet devotion fortifies every champion before departure.", "NOD" } },
    grizzled = { { "say", "Rest easy in the Temple of the Moon's quiet stone, {pal}. Check your pack before stepping through the pink portal.", "NOD" } },
    humble = { { "say", "Please enjoy a gentle breather here beside the Temple of the Moon, {pal}. Always peaceful sharing time with you.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Through the shimmering Rut'theran portal from the Temple of the Moon! Fresh horizons across Kalimdor await!", "POINT" } },
    refined = { { "say", "Composed and ready at the Temple of the Moon. Shall we step through the portal with timeless grace, {pal}?", "POINT" } },
    eccentric = { { "say", "Onward past the Temple of the Moon! Starlight charged, satchels rattling, and grand discoveries waiting beyond!", "CHEER" } },
    zealous = { { "say", "Stride forth from the Temple of the Moon! Carry radiant resolve beyond Teldrassil into every trial!", "ROAR" } },
    grizzled = { { "say", "Done resting by the Temple of the Moon - gear set, step through the portal, move out.", "ROAR" } },
    humble = { { "say", "Refreshed and grateful beneath the Temple of the Moon, {pal} - I will stand right beside you wherever we go!", "SALUTE" } },
  },
})

addVoices(SZ.GENERIC_SUBZONE, {
  social = {
    explorer = {
      { "say", "What a great landmark to cross paths in - right here near {subzone}, {pal}! Already sketching every corner onto my chart!", "WAVE" },
      { "emote", "unrolls a neat pocket map near {subzone}. \"New ground, fresh landmarks, and prime company for the journey!\"", "WAVE" },
    },
    refined = {
      { "say", "How pleasant to meet you here near {subzone}, {pal}. One always appreciates encountering poised company on storied ground.", "BOW" },
      { "emote", "inclines the head with crisp aristocratic charm near {subzone}. \"A well-timed introduction elevates any surroundings.\"", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Fancy bumping into each other right near {subzone} - notice the wonderfully peculiar acoustics around us?", "WAVE" },
      { "emote", "glances cheerfully across every corner of {subzone} and waves. \"Curious stones, odd echoes, splendid company!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand resolute here near {subzone}, {pal}! Wherever our path leads, burning conviction anchors every step we take!", "SALUTE" },
      { "emote", "salutes with fiery purpose near {subzone}. \"Together we bring unyielding strength to this ground!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Good catching you here near {subzone}, {pal}. Check your corners, watch the floor, and keep tight - glad you are with me.", "NOD" },
      { "emote", "gives a crisp, weathered nod across {subzone}. \"Stay alert and keep your weapons loose.\"", "NOD" },
    },
    humble = {
      { "say", "What a place to walk beside companions as capable as you, {pal}! {Subzone} feels brighter just sharing it together.", "BOW" },
      { "emote", "offers a warm, gentle wave near {subzone}. \"I am truly grateful to share this stretch with you.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Splendid milestone right here near {subzone}, {pal}! That triumph earns a bright gold star in my travel journal!", "CHEER" },
      { "emote", "whoops happily near {subzone}. \"Every expedition dreams of moments like this one!\"", "LAUGH" },
    },
    refined = {
      { "say", "Bravissimo here near {subzone}, {pal}. Such effortless grace makes every triumph look positively effortless.", "CHUCKLE" },
      { "emote", "offers a poised, velvet-gloved chuckle near {subzone}. \"Impeccable execution from start to finish.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha, {pal}! That bright cheer bounced clean across {subzone} and sparked three brand-new ideas at once!", "LAUGH" },
      { "emote", "claps gleefully near {subzone}. \"Glorious luck, marvelous echoes, sheer brilliance!\"", "CHEER" },
    },
    zealous = {
      { "say", "Triumph rings loud and proud through {subzone}, {pal}! Let every shadow hear the roar of steadfast hearts!", "CHEER" },
      { "emote", "raises a victorious fist near {subzone}. \"Courage and conviction claim the moment!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - clean work here near {subzone}, {pal}. Solid timing, zero wasted motion; makes an old hand proud.", "CHUCKLE" },
      { "emote", "cracks a rare, approving grin near {subzone}. \"Not half bad. Keep that pace sharp.\"", "NOD" },
    },
    humble = {
      { "say", "How wonderful to celebrate together here near {subzone}, {pal}! All the praise belongs to your steady skill.", "CHEER" },
      { "emote", "smiles warmly near {subzone}. \"Moments of joy like this mean the world beside friends like you.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Smart breather here near {subzone}, {pal}! Catch your breath while I verify our bearings for the next stretch.", "NOD" },
      { "emote", "jots neat margin notes calmly near {subzone}. \"Even the boldest explorers pause to pace the journey.\"", "NOD" },
    },
    refined = {
      { "say", "Do take a composed pause here near {subzone}, {pal}. Unhurried dignity keeps every endeavor running smoothly.", "NOD" },
      { "emote", "smooths a cuff cleanly near {subzone}. \"A brief restorative interlude suits us admirably.\"", "BOW" },
    },
    eccentric = {
      { "say", "Take five near {subzone}, {pal}! I am inspecting an unusually symmetrical corner stone right beside our boots!", "CHUCKLE" },
      { "emote", "taps a pocket notebook happily near {subzone}. \"Rest easy - genius loves a calm snack break!\"", "NOD" },
    },
    zealous = {
      { "say", "Steady your breath here near {subzone}, {pal}. Disciplined calm tempers our blade for whatever waits ahead.", "NOD" },
      { "emote", "stands firm and watchful near {subzone}. \"Drink deep and rise with renewed conviction.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Sit, drink, and mend up here near {subzone}, {pal}. I will keep eyes on the approach until you are set.", "NOD" },
      { "emote", "gives a steady nod near {subzone}. \"Take your breather. Smart crews pace themselves.\"", "NOD" },
    },
    humble = {
      { "say", "Please take all the rest you need here near {subzone}, {pal}. You have earned it.", "BOW" },
      { "emote", "offers a gentle, reassuring nod near {subzone}. \"No rush at all - we move together when you are ready.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Bearings set straight through {subzone}! Follow my lead, chart every turn, and conquer what waits ahead!", "POINT" },
      { "emote", "points boldly forward. \"Stride sharp, eyes wide - onward through {subzone}!\"", "CHEER" },
    },
    refined = {
      { "say", "Let us briskly bring spotless order to whatever waits ahead near {subzone}, {pal}. Crisp, decisive finesse.", "POINT" },
      { "emote", "squares the shoulders crisply. \"Clean strikes, immaculate timing - onward through {subzone}.\"", "SALUTE" },
    },
    eccentric = {
      { "say", "Charge through {subzone}! Time to test our most dazzling ideas on whoever blocks the passage ahead!", "CHEER" },
      { "emote", "springs eagerly forward. \"Wild sparks, clever angles - onward through {subzone}!\"", "POINT" },
    },
    zealous = {
      { "say", "Press onward through {subzone} with blazing resolve! Shatter every shadow standing before our banner!", "ROAR" },
      { "emote", "steps forward with blazing resolve. \"Forward through {subzone}! Leave zero opposition standing!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Move out through {subzone} - check your corners, watch the floor, and clear what waits ahead.", "ROAR" },
      { "emote", "checks the straps and nods forward. \"Stay tight through {subzone}. Clear the next pull clean.\"", "NOD" },
    },
    humble = {
      { "say", "I will stand faithfully beside you across {subzone}, {pal} - together we can handle anything ahead!", "SALUTE" },
      { "emote", "steps forward quietly. \"Lead on through {subzone}; I have your back every single step.\"", "NOD" },
    },
  },
})

-- ============================================================ DISTRICT SPLITS ==
-- M-3: the merged keys above now name only their own landmark; every other district has its own key. These keys carry
-- the default "jovial" voice in all 4 groups (V.subZoneLines falls back near-voice, then jovial, for other voices).
local function jov(social, cheer, ease, battle)
  return {
    social = { jovial = social }, cheer = { jovial = cheer },
    ease = { jovial = ease }, battle = { jovial = battle },
  }
end

-- ---- Thunder Bluff rises
SZ.LINES.tb_hunter = jov({
  { "say", "Well met on Hunter Rise, {pal}! The Hunter's Hall is the finest place on the bluff to trade tracking tales.", "WAVE" },
  { "emote", "tips a hat toward the Hunter's Hall on Hunter Rise. \"Fine ground for a quiet word, {pal}.\"", "NOD" },
}, {
  { "say", "Ha! Even the kodo hands on Hunter Rise heard that one, {pal}! Well struck!", "LAUGH" },
  { "emote", "grins beside the Hunter's Hall. \"Sharp eyes and steady hands - that is how Hunter Rise does it!\"", "CHEER" },
}, {
  { "say", "Take a pause on Hunter Rise, {pal}. The hunters here know the value of a quiet moment before the trail.", "NOD" },
  { "emote", "leans on a rope rail along Hunter Rise. \"Rest your pack and mend what needs mending.\"", "NOD" },
}, {
  { "say", "Down the lift from Hunter Rise and out to the hunt, {pal}! Keep a steady aim!", "ROAR" },
  { "emote", "checks a bowstring beneath Hunter Rise's banners. \"Mark your target and strike true.\"", "SALUTE" },
})

SZ.LINES.tb_spirit = jov({
  { "say", "Well met on Spirit Rise, {pal}. The Earth Mother's blessings are strong beside these totems.", "NOD" },
  { "emote", "rests a hand on a carved totem on Spirit Rise. \"May {spirits} walk gently here.\"", "BOW" },
}, {
  { "say", "Hah! Joy like that carries well on Spirit Rise, {pal}! Even the totems look pleased!", "LAUGH" },
  { "emote", "smiles beneath the painted totems of Spirit Rise. \"Good fortune finds a glad heart!\"", "CHUCKLE" },
}, {
  { "say", "Rest a while on Spirit Rise, {pal}. Let {spirits} mend what the road has worn.", "BOW" },
  { "emote", "settles beside a still totem on Spirit Rise. \"Quiet is a blessing too.\"", "NOD" },
}, {
  { "say", "Carry the Earth Mother's strength down from Spirit Rise, {pal}! Strike with a steady heart!", "SALUTE" },
  { "emote", "touches a spirit totem on Spirit Rise. \"{spirits}, walk with us into the fight!\"", "NOD" },
})

SZ.LINES.tb_elder = jov({
  { "say", "Well met on Elder Rise, {pal}. Cairne Bloodhoof's hall deserves hushed voices and honest greetings.", "BOW" },
  { "emote", "glances toward the Hall of Elders on Elder Rise. \"Wisdom sits heavy on these stones, {pal}.\"", "NOD" },
}, {
  { "say", "Hah! Even the elders on Elder Rise might crack a smile at that, {pal}!", "LAUGH" },
  { "emote", "grins near the Hall of Elders. \"Cairne himself would raise a horn to that!\"", "CHUCKLE" },
}, {
  { "say", "A quiet moment on Elder Rise suits us, {pal}. Rest, and let the old stories settle.", "NOD" },
  { "emote", "settles on the steps of Elder Rise. \"There is no hurry in a place this old.\"", "BOW" },
}, {
  { "say", "Carry the elders' blessing off Elder Rise, {pal}! The Bloodhoof name is proud today!", "SALUTE" },
  { "emote", "straightens beneath the banners of Elder Rise. \"For Cairne and the tribes!\"", "ROAR" },
})

-- ---- Undercity quarters (indoors: no sky, weather or dungeon talk)
SZ.LINES.uc_trade = jov({
  { "say", "Well met in the Trade Quarter, {pal}. Bank, auction house and a hundred coin-counting Forsaken - mind your purse.", "NOD" },
  { "emote", "weighs a coin purse beside the bank counters of the Trade Quarter. \"Fine business, fine company.\"", "BOW" },
}, {
  { "say", "Ha! That earned a few coins' worth of goodwill in the Trade Quarter, {pal}!", "LAUGH" },
  { "emote", "grins past the auction counters. \"The Trade Quarter pays well for good news!\"", "CHEER" },
}, {
  { "say", "Take a pause in the Trade Quarter, {pal}. Sort your bags and let the bank queue pass.", "NOD" },
  { "emote", "leans against a stone pillar near the bank. \"Rest while the merchants haggle.\"", "NOD" },
}, {
  { "say", "Bags sorted and coin spent in the Trade Quarter! Out the lifts and into the fight, {pal}!", "POINT" },
  { "emote", "tightens a pack strap beside the auction house. \"Business is done - time for the field.\"", "SALUTE" },
})

SZ.LINES.uc_royal = jov({
  { "say", "Well met in the Royal Quarter, {pal}. The Dark Lady's court keeps its own quiet watch.", "SALUTE" },
  { "emote", "glances toward the throne chambers of the Royal Quarter. \"Speak softly where Sylvanas holds court.\"", "NOD" },
}, {
  { "say", "Ha! Even the stern guards of the Royal Quarter might allow a smile at that, {pal}!", "CHUCKLE" },
  { "emote", "grins beneath the stone arches. \"Good cheer is rare in the Royal Quarter, so take it!\"", "CHUCKLE" },
}, {
  { "say", "A quiet moment in the Royal Quarter, {pal}. The old stone keeps its secrets, and ours.", "NOD" },
  { "emote", "settles near a dim lantern in the Royal Quarter. \"Rest here - the guards are watchful.\"", "BOW" },
}, {
  { "say", "For the Banshee Queen, out of the Royal Quarter and into battle, {pal}!", "SALUTE" },
  { "emote", "squares up before the throne halls. \"Let the Forsaken answer to no one but Sylvanas!\"", "ROAR" },
})

SZ.LINES.uc_war = jov({
  { "say", "Well met in the War Quarter, {pal}. The Forsaken drill here until the bones ache.", "NOD" },
  { "emote", "watches the sparring grounds of the War Quarter. \"Fine form on display today.\"", "SALUTE" },
}, {
  { "say", "Hah! That blow would earn a trainer's grunt of approval in the War Quarter, {pal}!", "LAUGH" },
  { "emote", "claps a gauntlet against a shield rack. \"The War Quarter knows a strong arm!\"", "CHEER" },
}, {
  { "say", "Catch your footing in the War Quarter, {pal}. Even the best fighters rest between drills.", "NOD" },
  { "emote", "hangs a weapon on a rack in the War Quarter. \"Rest now, drill later.\"", "NOD" },
}, {
  { "say", "From the War Quarter to the front lines, {pal}! The Forsaken do not retreat!", "ROAR" },
  { "emote", "grips a weapon beneath the War Quarter's banners. \"Teach them what the Undercity trains.\"", "SALUTE" },
})

SZ.LINES.uc_magic = jov({
  { "say", "Well met in the Magic Quarter, {pal}. Mind the arcane residue on the floor, and the mages who made it.", "WAVE" },
  { "emote", "studies a glowing rune in the Magic Quarter. \"Strange energies hum along these arches.\"", "NOD" },
}, {
  { "say", "Ha! Sparks from the Magic Quarter are nothing beside that one, {pal}!", "LAUGH" },
  { "emote", "smirks at a flickering ward in the Magic Quarter. \"Even the wards seem impressed!\"", "CHUCKLE" },
}, {
  { "say", "Let the Magic Quarter's quiet hold a while, {pal}. Reagents sorted, mind at rest.", "NOD" },
  { "emote", "adjusts a satchel of reagents beside the Magic Quarter's trainers. \"A short pause suits a spent spellcaster.\"", "BOW" },
}, {
  { "say", "Spellbooks closed and mana full - out of the Magic Quarter and onward, {pal}!", "ROAR" },
  { "emote", "traces a ward over the Magic Quarter floor. \"Let the arcane lead us!\"", "SALUTE" },
})

SZ.LINES.uc_rogues = jov({
  { "say", "Well met in the Rogues' Quarter, {pal}. Quiet footsteps, quieter secrets.", "NOD" },
  { "emote", "slips a blade back into a sleeve in the Rogues' Quarter. \"Friendly faces are rare here.\"", "WAVE" },
}, {
  { "say", "Ha! Even the shadows of the Rogues' Quarter grinned at that, {pal}!", "LAUGH" },
  { "emote", "smirks in the dim corners of the Rogues' Quarter. \"A good score deserves a quiet grin.\"", "CHUCKLE" },
}, {
  { "say", "Take a pause in the Rogues' Quarter, {pal}. The shadows keep watch for us.", "NOD" },
  { "emote", "settles into a dark alcove. \"Rest here - the Rogues' Quarter guards its own.\"", "BOW" },
}, {
  { "say", "Out of the Rogues' Quarter and into the dark, {pal} - strike first, strike quiet.", "POINT" },
  { "emote", "tests the edge of a dagger. \"Quiet steel for a quiet finish.\"", "SALUTE" },
})

-- ---- Ironforge districts (indoors: no sky, weather or dungeon talk)
SZ.LINES.if_commons = jov({
  { "say", "Well met in the Commons, {pal}. Half of Ironforge passes through here sooner or later.", "NOD" },
  { "emote", "weaves between merchant stalls in the Commons. \"Always a crowd, always a bargain.\"", "WAVE" },
}, {
  { "say", "Ha! The whole Commons will hear about that one, {pal}!", "LAUGH" },
  { "emote", "grins beside a stall in the Commons. \"Gold or gossip, this place trades in both!\"", "CHEER" },
}, {
  { "say", "Take a bench in the Commons, {pal}. Let the stalls go by a while.", "NOD" },
  { "emote", "leans against a stall post in the Commons. \"A quiet corner is worth its weight in gold.\"", "NOD" },
}, {
  { "say", "Packs stocked in the Commons, {pal}! Out the gates and into the fight!", "ROAR" },
  { "emote", "tightens a belt buckle by the Commons. \"Shopping done - time for battle.\"", "SALUTE" },
})

SZ.LINES.if_tinker = jov({
  { "say", "Well met in Tinker Town, {pal}. Mind the gears - the gnomes built them to bite.", "WAVE" },
  { "emote", "ducks under a whirring pipe in Tinker Town. \"Every gadget here is half finished and fully loud.\"", "NOD" },
}, {
  { "say", "Ha! Even the clanking gizmos of Tinker Town applaud that one, {pal}!", "LAUGH" },
  { "emote", "grins as a nearby contraption clatters. \"Sprockets and sparks - Tinker Town approves!\"", "CHEER" },
}, {
  { "say", "Take five in Tinker Town, {pal}. Nothing has exploded yet - a fine place to rest.", "NOD" },
  { "emote", "perches on a crate beside a humming gizmo. \"Rest easy, but keep clear of the red lever.\"", "BOW" },
}, {
  { "say", "Gadgets oiled in Tinker Town and steel sharp - let us roll out, {pal}!", "CHEER" },
  { "emote", "pats a gnome-made trinket and straightens. \"May it hold together this once!\"", "SALUTE" },
})

SZ.LINES.if_mystic = jov({
  { "say", "Well met in the Mystic Ward, {pal}. Candles, runes and priests muttering over old tomes.", "BOW" },
  { "emote", "traces a faint rune glowing in the Mystic Ward. \"The old magics linger here.\"", "NOD" },
}, {
  { "say", "Ha! That drew a rare smile from the robed trainers of the Mystic Ward, {pal}!", "LAUGH" },
  { "emote", "smirks beneath a rune-etched arch in the Mystic Ward. \"Even the runes seem pleased!\"", "CHUCKLE" },
}, {
  { "say", "Let the Mystic Ward's hush settle on you, {pal}. Peace comes easy among candles and tomes.", "NOD" },
  { "emote", "settles near a candle-lit alcove. \"A still mind mends faster than a hurried one.\"", "BOW" },
}, {
  { "say", "Wards freshened in the Mystic Ward, {pal}! Out we go to meet whatever waits!", "POINT" },
  { "emote", "taps a warding charm and squares up. \"Hold the line, and let the runes hold the rest.\"", "SALUTE" },
})

SZ.LINES.if_explorers = jov({
  { "say", "Well met in the Hall of Explorers, {pal}. Maps, relics and the League's finest tall tales.", "WAVE" },
  { "emote", "studies a fossil display in the Hall of Explorers. \"Every bone here has a story and a sponsor.\"", "NOD" },
}, {
  { "say", "Ha! That is a tale worthy of the Explorers' League, {pal}!", "LAUGH" },
  { "emote", "grins beneath the map-covered walls of the Hall of Explorers. \"Add that to the record!\"", "CHEER" },
}, {
  { "say", "Take a quiet pause among the relics of the Hall of Explorers, {pal}. History keeps no hurry.", "NOD" },
  { "emote", "unrolls a worn map on a bench and smooths the corners. \"Plan the next journey slowly.\"", "NOD" },
}, {
  { "say", "Maps marked and packs full from the Hall of Explorers - onward to discovery, {pal}!", "POINT" },
  { "emote", "tucks a chart into a satchel. \"The League's work calls us out the gates.\"", "SALUTE" },
})

SZ.LINES.if_arms = jov({
  { "say", "Well met in the Hall of Arms, {pal}. The High Seat of the Bronzebeards watches over this ward.", "SALUTE" },
  { "emote", "admires a rack of dwarven weapons in the Military Ward. \"Good steel, honestly made.\"", "NOD" },
}, {
  { "say", "Hah! A toast from the Military Ward to that one, {pal}!", "LAUGH" },
  { "emote", "slaps the arm of a stone chair. \"Magni himself would grin at that!\"", "CHEER" },
}, {
  { "say", "Ease down in the Military Ward, {pal}. Even the finest soldiers sit a while.", "NOD" },
  { "emote", "sets a shield against the wall of the Hall of Arms. \"Rest a spell; the ward is well guarded.\"", "BOW" },
}, {
  { "say", "By the Bronzebeards, out of the Military Ward and into battle, {pal}!", "ROAR" },
  { "emote", "raises a hammer in the Hall of Arms. \"For Ironforge and the clans!\"", "SALUTE" },
})

-- ---- Darnassus terraces
SZ.LINES.darn_warrior = jov({
  { "say", "Well met on Warrior's Terrace, {pal}. The Sentinels train hard and speak softly.", "SALUTE" },
  { "emote", "watches the Sentinels drill upon Warrior's Terrace. \"Quiet discipline, and a blade for every need.\"", "NOD" },
}, {
  { "say", "Ha! Even the stern Sentinels on Warrior's Terrace let a grin slip at that, {pal}!", "LAUGH" },
  { "emote", "smiles beside a practice dummy. \"A strong arm and a light heart - that is Warrior's Terrace.\"", "CHUCKLE" },
}, {
  { "say", "Rest a while on Warrior's Terrace, {pal}. The drills can wait for another watch.", "NOD" },
  { "emote", "sets a blade across the knees on a terrace bench. \"Whet the edge later; rest now.\"", "BOW" },
}, {
  { "say", "From Warrior's Terrace to the fight, {pal}! Elune guide your blade!", "ROAR" },
  { "emote", "grips a glaive on Warrior's Terrace. \"For Teldrassil and Darnassus!\"", "SALUTE" },
})

SZ.LINES.darn_craft = jov({
  { "say", "Well met on Craftsmen's Terrace, {pal}. The bank and auction stalls keep a steady hum.", "NOD" },
  { "emote", "browses a stall of woven goods on Craftsmen's Terrace. \"Lovely craft, and fair prices.\"", "WAVE" },
}, {
  { "say", "Ha! That would fetch a high price on Craftsmen's Terrace, {pal}!", "LAUGH" },
  { "emote", "grins beside a loom. \"Skill like that deserves its own stall!\"", "CHEER" },
}, {
  { "say", "Settle on Craftsmen's Terrace, {pal}. Sort your bags while the market goes quiet.", "NOD" },
  { "emote", "leans against a carved bench. \"A moment's rest is the best kind of craftsmanship.\"", "BOW" },
}, {
  { "say", "Bags packed on Craftsmen's Terrace - let us step through the portal, {pal}!", "POINT" },
  { "emote", "closes a satchel and straightens. \"Trades done. To the road!\"", "SALUTE" },
})

SZ.LINES.darn_enclave = jov({
  { "say", "Well met at the Cenarion Enclave, {pal}. The druids here tend more than gardens.", "BOW" },
  { "emote", "gazes toward the great boughs of the Cenarion Enclave. \"Fandral's circle keeps old promises.\"", "NOD" },
}, {
  { "say", "Hah! Even the quiet druids of the Cenarion Enclave would smile at that, {pal}!", "LAUGH" },
  { "emote", "smiles beneath the boughs of the Enclave. \"May the Emerald Dream bless that moment!\"", "CHEER" },
}, {
  { "say", "A still moment at the Cenarion Enclave, {pal}. Let nature's calm do its work.", "NOD" },
  { "emote", "sits beside a small pool at the Enclave. \"Rest; the wild will wait.\"", "BOW" },
}, {
  { "say", "With the Cenarion Circle's blessing, out we go, {pal}!", "SALUTE" },
  { "emote", "sets a hand on a living branch at the Enclave. \"Let the grove lend us strength.\"", "NOD" },
})

-- ---- Orgrimmar, Valley of Honor
SZ.LINES.org_honor = jov({
  { "say", "Well met in the Valley of Honor, {pal}. The warriors here train hard and boast harder.", "SALUTE" },
  { "emote", "passes beneath the Hall of the Brave in the Valley of Honor. \"Many strong arms stood here.\"", "NOD" },
}, {
  { "say", "Hah! That would earn a roaring toast in the Valley of Honor, {pal}!", "LAUGH" },
  { "emote", "grins at the warriors drilling nearby. \"Honor and good humor, Lok'tar!\"", "CHEER" },
}, {
  { "say", "Rest your bones in the Valley of Honor, {pal}. Even the bravest sharpen their axes sitting down.", "NOD" },
  { "emote", "sets a heavy axe against a wall in the Valley of Honor. \"Rest now, fight later.\"", "BOW" },
}, {
  { "say", "From the Valley of Honor to glory, {pal}! {warcry}", "ROAR" },
  { "emote", "grips a weapon beneath the banners of the Valley of Honor. \"Honor demands we win!\"", "SALUTE" },
})

-- ============================================================ STARTING AREAS ==
-- Own keys so a starting valley no longer borrows its parent town's lines (Kharanos, Goldshire, Dolanaar, Brill,
-- Bloodhoof, Razor Hill). Outdoor valleys, jovial voice; other voices fall back through V.subZoneLines.
SZ.LINES.dunmorogh_coldridge = jov({
  { "say", "Well met in Coldridge Valley, {pal}. Anvilmar is just ahead - mind the Frostmane trolls.", "WAVE" },
  { "emote", "stamps cold boots in Coldridge Valley. \"Crisp frost, fresh adventures, {pal}!\"", "NOD" },
}, {
  { "say", "Ha! Even the Frostmane trolls would grin at that, {pal}!", "LAUGH" },
  { "emote", "grins beside the forge fires of Anvilmar. \"A fine start, a finer finish!\"", "CHEER" },
}, {
  { "say", "Warm up beside the fires of Anvilmar, {pal}. Coldridge Valley can bite.", "NOD" },
  { "emote", "rubs cold hands near an Anvilmar brazier. \"A short rest does a body good.\"", "BOW" },
}, {
  { "say", "Grab your weapon and out of Coldridge Valley, {pal}! The Frostmane trolls will not clear themselves!", "ROAR" },
  { "emote", "tightens a pack beside the road from Anvilmar. \"On to Kharanos and beyond!\"", "SALUTE" },
})

SZ.LINES.elwynn_northshire = jov({
  { "say", "Well met in Northshire Valley, {pal}. Marshal McBride's recruits are always eager.", "WAVE" },
  { "emote", "glances toward Northshire Abbey. \"Peaceful, until the kobolds come calling.\"", "NOD" },
}, {
  { "say", "Ha! Even the kobolds of Echo Ridge Mine would grin at that, {pal}!", "LAUGH" },
  { "emote", "smiles in the shadow of Northshire Abbey. \"A fine first victory!\"", "CHEER" },
}, {
  { "say", "Rest near Northshire Abbey, {pal}. The valley is calm for now.", "NOD" },
  { "emote", "sits on the Abbey steps. \"A moment's peace before the next errand.\"", "BOW" },
}, {
  { "say", "Out of Northshire Valley and into the fray, {pal}! The kobolds do not pay rent!", "ROAR" },
  { "emote", "settles a new sword on a hip beside the Abbey. \"For Stormwind!\"", "SALUTE" },
})

SZ.LINES.teldrassil_shadowglen = jov({
  { "say", "Elune's grace in Shadowglen, {pal}. Aldrassil rises above us in silent watch.", "BOW" },
  { "emote", "gazes up at the boughs of Aldrassil. \"Home stands tall around us.\"", "NOD" },
}, {
  { "say", "Ha! Even the wisps of Shadowglen dance for that one, {pal}!", "LAUGH" },
  { "emote", "smiles beside a glowing moonwell. \"Elune smiles on us!\"", "CHEER" },
}, {
  { "say", "Rest by the moonwell in Shadowglen, {pal}. Aldrassil's shade is kind.", "NOD" },
  { "emote", "rests against a silver-barked trunk. \"A quiet grove mends a weary heart.\"", "BOW" },
}, {
  { "say", "Out of Shadowglen and into the wilds, {pal}! Elune guide your aim!", "ROAR" },
  { "emote", "grips a bow at the edge of Shadowglen. \"For Teldrassil!\"", "SALUTE" },
})

SZ.LINES.tirisfal_deathknell = jov({
  { "say", "Greetings in Deathknell, {pal}. Fresh from the grave and already looking for work.", "WAVE" },
  { "emote", "shuffles stiffly through the Deathknell graveyard. \"The Dark Lady's work begins here.\"", "NOD" },
}, {
  { "say", "Ha! Even the grave-dirt of Deathknell shakes with laughter, {pal}!", "LAUGH" },
  { "emote", "rattles with grim glee near Deathknell's crypt. \"A fine first victory!\"", "CHEER" },
}, {
  { "say", "Sit a while among the headstones of Deathknell, {pal}. The dead are patient.", "NOD" },
  { "emote", "leans on a mossy headstone. \"Even the risen need a moment's rest.\"", "BOW" },
}, {
  { "say", "Out of Deathknell and into the glades, {pal}! The Scarlet Crusade has earned our answer.", "ROAR" },
  { "emote", "grips a rusted blade at the graveyard gate. \"For the Forsaken!\"", "SALUTE" },
})

SZ.LINES.mulgore_narache = jov({
  { "say", "Well met at Camp Narache, {pal}. The Earth Mother watches over this valley of tents.", "NOD" },
  { "emote", "greets the elders by the tents of Camp Narache. \"Strong roots make for strong hunters.\"", "WAVE" },
}, {
  { "say", "Hah! Even the plainstriders of Camp Narache skipped at that one, {pal}!", "LAUGH" },
  { "emote", "grins beside a cook-fire at Camp Narache. \"A fine start, young hunter!\"", "CHEER" },
}, {
  { "say", "Rest by the fire at Camp Narache, {pal}. The plains are wide, and the road is long.", "NOD" },
  { "emote", "settles on a hide mat. \"The Earth Mother gives rest to the weary.\"", "BOW" },
}, {
  { "say", "Out of Camp Narache and onto the plains, {pal}! The quillboar will meet our spears!", "ROAR" },
  { "emote", "grips a spear by the camp's edge. \"For the Earth Mother and the tribes!\"", "SALUTE" },
})

SZ.LINES.durotar_trials = jov({
  { "say", "Lok'tar in the Valley of Trials, {pal}! Prove yourself to the Horde.", "SALUTE" },
  { "emote", "dusts off red-clay boots in the Valley of Trials. \"Hot ground makes hard hunters.\"", "NOD" },
}, {
  { "say", "Ha! Even the scorpids of the Valley of Trials flinched at that, {pal}!", "LAUGH" },
  { "emote", "grins beside a cracked Horde banner. \"A fine first trial passed!\"", "CHEER" },
}, {
  { "say", "Find some shade in the Valley of Trials, {pal}. Rest now - the sand will still be hot.", "NOD" },
  { "emote", "settles in the shade of a canyon wall. \"Even the hardiest hunter drinks and rests.\"", "BOW" },
}, {
  { "say", "Out of the Valley of Trials and toward Razor Hill, {pal}! Show them the Horde's mettle!", "ROAR" },
  { "emote", "grips a weapon at the valley's edge. \"For the Horde!\"", "SALUTE" },
})

-- ======================================================== FORMERLY NIL SUBZONES ==
SZ.LINES.dustwallow_brackenwall = jov({
  { "say", "Well met in Brackenwall Village, {pal}. The marsh is damp, but the Horde holds firm here.", "NOD" },
  { "emote", "scrapes marsh mud off a boot at Brackenwall Village. \"Keep your feet dry if you can.\"", "WAVE" },
}, {
  { "say", "Ha! Even the marsh crocolisks would snap in applause at that one, {pal}!", "LAUGH" },
  { "emote", "grins near the stockade of Brackenwall Village. \"A fine tale for the evening fire!\"", "CHEER" },
}, {
  { "say", "Rest a moment in Brackenwall Village, {pal}. The mud will keep.", "NOD" },
  { "emote", "settles on a barrel inside Brackenwall's walls. \"Dry boots are a luxury here.\"", "BOW" },
}, {
  { "say", "Out of Brackenwall Village and into the marsh, {pal}! The Alliance patrols will not turn themselves around!", "ROAR" },
  { "emote", "checks a weapon at the gates of Brackenwall Village. \"For the Horde!\"", "SALUTE" },
})

SZ.LINES.azshara_valormok = jov({
  { "say", "Well met in Valormok, {pal}. The Horde keeps a hard-won foothold in Azshara.", "NOD" },
  { "emote", "looks out from the Valormok palisade toward the ruined coast. \"The old elven ruins are watchful.\"", "WAVE" },
}, {
  { "say", "Hah! The Valormok watchfires burn brighter for that one, {pal}!", "LAUGH" },
  { "emote", "grins by a Valormok watchfire. \"A fine tale for the long night!\"", "CHEER" },
}, {
  { "say", "Rest by the Valormok fires, {pal}. Azshara's ruins will still be there.", "NOD" },
  { "emote", "settles against a palisade post. \"Even scouts need a rest.\"", "BOW" },
}, {
  { "say", "Out of Valormok and into the ruins, {pal}! The satyrs and naga will not wait!", "ROAR" },
  { "emote", "tightens a strap at the Valormok gate. \"For the Horde!\"", "SALUTE" },
})

SZ.LINES.moonglade_nighthaven = jov({
  { "say", "Elune's grace in Nighthaven, {pal}. Moonglade is quiet, and the Circle welcomes all.", "BOW" },
  { "emote", "walks along the lake shore at Nighthaven. \"No banners matter here.\"", "NOD" },
}, {
  { "say", "Hah! Even the druids of Nighthaven allow a smile at that, {pal}!", "LAUGH" },
  { "emote", "smiles by the still water of Lake Elune'ara. \"Joy is welcome in Moonglade.\"", "CHEER" },
}, {
  { "say", "Rest in Nighthaven, {pal}. Lake Elune'ara soothes every weary traveler.", "NOD" },
  { "emote", "sits beside the quiet lake. \"The Cenarion Circle keeps this peace.\"", "BOW" },
}, {
  { "say", "With the Circle's blessing, out of Nighthaven, {pal}! The wild needs defenders.", "SALUTE" },
  { "emote", "touches a moss-covered stone in Nighthaven. \"Elune, light our path.\"", "NOD" },
})

return SZ
