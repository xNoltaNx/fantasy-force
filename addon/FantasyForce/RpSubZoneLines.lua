-- FantasyForce Deep Sub-Zone & Dungeon Wing Flair (RpSubZoneLines.lua): classifies the character's live sub-zone /
-- minimap zone into 35 iconic Classic dungeon wings, raid quarters, and capital city districts, plus dynamic {subzone}
-- landmark flair for unlisted named areas. Supplies 1,120 unique hand-crafted lines across 7 RP voices x 4 situation
-- groups (social, cheer, ease, battle; untargeted /rp lore draws from battle).
-- Plain Lua 5.1 with zero WoW API calls so it can be audited and tested outside the game.

local _, ns = ...
local SZ = (type(ns) == "table" and ns.RpSubZoneLines) or {}
if type(ns) == "table" then ns.RpSubZoneLines = SZ end

local type, ipairs, tostring = type, ipairs, tostring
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
  { key = "dm_east", zones = { "dire maul" }, terms = { "conservatory", "eldreth row" } },
  { key = "dm_west", zones = { "dire maul" }, terms = { "athenaeum", "highborne court" } },
  { key = "naxx_military", zones = { "naxxramas" }, terms = { "hall of death" } },
  { key = "mc_depths", zones = { "molten core" }, terms = { "core" } },
  { key = "zg_altar", zones = { "zul'gurub", "zulgurub" }, terms = { "pagle's pointe", "coil of the blood god", "shrine of bethekk" } },
  { key = "dm_cove", zones = { "deadmines" }, terms = { "goblin foundry", "mast room" } },
  { key = "uc_apothecarium", zones = { "undercity" }, terms = { "trade quarter", "rogues' quarter", "rogues quarter" } },
  { key = "tb_rises", zones = { "thunder bluff" }, terms = { "high rise" } },
  { key = "sw_districts", zones = { "stormwind" }, terms = { "the park", "canals", "stormwind keep" } },
  { key = "if_forge", zones = { "ironforge" }, terms = { "hall of arms", "high seat", "military ward", "the commons" } },
  { key = "darn_temple", zones = { "darnassus" }, terms = { "temple gardens", "tradesmen's terrace", "warrior's terrace" } },
}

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
  { key = "org_strength", terms = { "valley of strength", "the drag", "valley of honor" } },
  { key = "org_cleft", terms = { "cleft of shadow" } },
  { key = "org_spirits", terms = { "valley of spirits", "valley of wisdom", "grommash hold" } },
  { key = "uc_apothecarium", terms = { "apothecarium", "magic quarter", "war quarter", "royal quarter" } },
  { key = "tb_rises", terms = { "spirit rise", "elder rise", "hunter rise" } },
  { key = "sw_districts", terms = { "mage quarter", "cathedral square", "old town", "dwarven district", "trade district" } },
  { key = "if_forge", terms = { "great forge", "hall of explorers", "mystic ward", "tinker town" } },
  { key = "darn_temple", terms = { "temple of the moon", "cenarion enclave", "craftsmen's terrace", "craftsmens terrace" } },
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
      if exactOrHas(subZone, rule.terms) or exactOrHas(mini, rule.terms) then
        return rule.key
      end
    end
  end

  -- Pass 3: explicit wing-qualified zone names
  if zone ~= "" then
    for _, rule in ipairs(ZONE_WING_RULES) do
      if hasAny(zone, rule.terms) then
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
    UNSCOPED_RULES[#UNSCOPED_RULES + 1] = { key = key, terms = entry.terms }
  end
  if type(entry.zones) == "table" and #entry.zones > 0 then
    ZONE_WING_RULES[#ZONE_WING_RULES + 1] = { key = key, terms = entry.zones }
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
      { "say", "Shake it off, {pal}! Those Scarlet priests heal all day, so we can spare a heartbeat to catch our wind!", "CHEER" },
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
      { "say", "Into the Scarlet Bastion. Lock down the healers, drop the zealots, finish Balnazzar.", "ROAR" },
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
      { "say", "No sweat, {pal}! Everybody gets caught in a Stratholme gate trap once - shake it off and drink up!", "CHEER" },
      { "emote", "claps a hand down near the Service Entrance. \"Catch a breath, then we smash the next ziggurat!\"", "NOD" },
    },
    mystic = {
      { "say", "Breathe easy on Elders' Square, {pal}. Calm minds sever the ziggurat wards far faster than haste.", "NOD" },
      { "emote", "pauses by a quiet stone wall on Festival Lane. \"Stillness restores what the plague air drains.\"", "BOW" },
    },
    cunning = {
      { "say", "All good, {pal}. Watch the gargoyle patrol path while we drink and Festival Lane stays smooth.", "CHUCKLE" },
      { "emote", "glances up at the roofline above Elders' Square and nods. \"Sky is clear - take five.\"", "NOD" },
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
      { "say", "Wipe the abomination goo off your boots, {pal}! Catch a breath before we flatten Ramstein!", "CHEER" },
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
      { "say", "No harm done, {pal}! Take five in the Viewing Room - the class lecture can wait!", "CHEER" },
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
      { "say", "No worries, {pal}! Grab a sip between side rooms - Gandling cannot ring the bell till we say so!", "CHEER" },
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
      { "say", "Shake off the graveyard chill, {pal}! Those ghosts can wait while we catch our wind!", "CHEER" },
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
      { "say", "No worries, {pal}! Rest up in Huntsman's Cloister - the Scarlet books are not going anywhere!", "CHEER" },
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
      { "say", "Advance through the Scarlet Athenaeum! Silence the zealots and take the Scarlet Key from Arcanist Doan!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge through Huntsman's Cloister! Smash Loksey's kennels and blow right past Doan's fire bubble!", "ROAR" },
    },
    mystic = {
      { "say", "Watch Arcanist Doan's arcane detonation inside the Athenaeum! Step wide of the flame and counterspell clean!", "POINT" },
    },
    cunning = {
      { "say", "Stop the runners in the Gallery of Treasures, dodge Doan's blast behind a pillar, and grab the Scarlet Key!", "POINT" },
    },
    grim = {
      { "say", "Clear the kennels. Burn the arcanists. Take Doan's key from the back of the Athenaeum.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Scarlet Library, {pal}! Time to check out Arcanist Doan's treasure chest!", "CHEER" },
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
      { "say", "Shake out those arms, {pal}! A quick breather in the Armory keeps our swings twice as heavy!", "CHEER" },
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
      { "say", "March through the Hall of Champions! Meet Herod blade to blade and break the Scarlet Armory!", "SALUTE" },
    },
    boisterous = {
      { "say", "Storm the Training Grounds! Out-spin Herod, flatten the trainee swarm, and claim the Armory!", "ROAR" },
    },
    mystic = {
      { "say", "Step clear when Herod channels that crimson whirlwind in the Armory! Strike when the spin fades!", "POINT" },
    },
    cunning = {
      { "say", "Pull the Armory packs clean, back off during Herod's Whirlwind, and save area blasts for the trainee rush!", "POINT" },
    },
    grim = {
      { "say", "Through the Crusader's Armory. Step out of Herod's spin, finish the fight, sweep the trainees.", "ROAR" },
    },
    jovial = {
      { "say", "Onward up the Hall of Champions, {pal}! Time to see if Herod drops that famous spinning axe!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, advance through the Crusader's Armory and humble Herod's fury!", "SALUTE" },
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
      { "say", "No worries, {pal}! Catch your breath in the Monastery Courtyard before we kick open the main doors!", "CHEER" },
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
      { "say", "Open the doors of Scarlet Cathedral! Bring down Mograine and answer High Inquisitor Whitemane!", "SALUTE" },
    },
    boisterous = {
      { "say", "Storm the Scarlet Cathedral! Pull the courtyard clean, flatten Mograine, and stop Whitemane's rez!", "ROAR" },
    },
    mystic = {
      { "say", "Watch for Whitemane's Deep Sleep inside the Scarlet Cathedral! Lock down the healing casts immediately!", "POINT" },
    },
    cunning = {
      { "say", "Clear the courtyard before pulling Mograine, then save every kick for High Inquisitor Whitemane!", "POINT" },
    },
    grim = {
      { "say", "Into the Scarlet Cathedral. Drop Mograine, interrupt Whitemane, leave no crusader standing.", "ROAR" },
    },
    jovial = {
      { "say", "Onward into Scarlet Cathedral, {pal}! Remember - when Mograine falls, the real show is just starting!", "CHEER" },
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
      { "say", "Catch your breath by the kegs, {pal}! Nothing cures a rough BRD pull like a breather in the Grim Guzzler!", "CHEER" },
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
      { "say", "Shake the arena dust off, {pal}! Catch your wind - the Dark Iron spectators love a dramatic pause!", "CHEER" },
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
      { "say", "No worries, {pal}! Catch your wind by the Hall of Crafting - the Emperor's throne is not going anywhere!", "CHEER" },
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
      { "say", "Blast straight through the Lyceum! Grab the torches, torch the braziers, and knock Thaurissan off that throne!", "ROAR" },
    },
    mystic = {
      { "say", "Cut through the Lyceum's endless ranks! Hunt the Shadowforge Flamekeepers and unseal the Emperor's gate!", "POINT" },
    },
    cunning = {
      { "say", "Snipe the Flamekeepers in the Lyceum, loot the torches fast, light both braziers, and storm the Imperial Seat!", "POINT" },
    },
    grim = {
      { "say", "Do not stall in the Lyceum. Drop the Flamekeepers, light the braziers, take down Emperor Thaurissan.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Lyceum, {pal}! Grab a torch, dodge the fireballs, and let us meet the Emperor!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, march swiftly through the Lyceum and end Emperor Thaurissan's dark servitude!", "SALUTE" },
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
      { "say", "No harm done, {pal}! Even legends hatched a few extra whelps in the Rookery - shake it off!", "CHEER" },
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
      { "say", "No worries, {pal}! Take five in the Hall of Ascension - General Drakkisath can polish that shield while we drink!", "CHEER" },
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
      { "say", "No worries, {pal}! Catch your breath on the Conservatory ledge - those lashers are not going anywhere!", "CHEER" },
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
      { "say", "Purge the Warpwood Quarter! Corner Pusillin, break the satyr curse, and topple Alzzin the Wildshaper!", "SALUTE" },
    },
    boisterous = {
      { "say", "Hack through the Warpwood lashers! Squash Hydrospawn and kick open Alzzin's secret thorium tunnel!", "ROAR" },
    },
    mystic = {
      { "say", "Sever the fel growth choking the Shrine of Eldretharr! Dispel the satyr curses and watch Alzzin's forms!", "POINT" },
    },
    cunning = {
      { "say", "Clear the Conservatory cleanly, avoid the extra tree patrol, and burn Alzzin down before the imps overwhelm us!", "POINT" },
    },
    grim = {
      { "say", "Through the Warpwood Quarter. Cut the roots, drop the satyrs, end Alzzin in the hollow.", "ROAR" },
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
      { "say", "No worries, {pal}! Take five by the Athenaeum steps - Immol'thar is stuck behind that barrier till we say so!", "CHEER" },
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
      { "say", "Extinguish the five pylons across the Capital Gardens! Slay Immol'thar and confront Prince Tortheldrin!", "SALUTE" },
    },
    boisterous = {
      { "say", "Smash the crystal pylons and charge the Prison of Immol'thar! Show that mad Highborne prince how {folk} raid!", "ROAR" },
    },
    mystic = {
      { "say", "Unravel the five Shen'dralar pylons! Watch Immol'thar's floating eyes and banish the demon at the pit's heart!", "POINT" },
    },
    cunning = {
      { "say", "Clear each pylon pack cleanly, kill the eyes fast inside Immol'thar's prison, then march up to the Athenaeum for Tortheldrin!", "POINT" },
    },
    grim = {
      { "say", "Five pylons down. Drop Immol'thar in the pit. Finish Prince Tortheldrin in the Athenaeum.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Capital Gardens, {pal}! Five pylons to pop and a mad prince waiting in the library!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, break the dark pact binding Immol'thar and bring final rest to the Capital Gardens!", "SALUTE" },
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
      { "say", "No sweat, {pal}! Take five behind this pillar while Guard Fengus stomps past - easy Tribute!", "CHEER" },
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
      { "say", "Ascend to Gordok's Seat! Spare the captains where honor allows, then dethrone King Gordok cleanly!", "SALUTE" },
    },
    boisterous = {
      { "say", "Climb to Gordok's Seat! Dodge the guards, freeze Slip'kik, and knock King Gordok right off that throne!", "ROAR" },
    },
    mystic = {
      { "say", "Slip past the patrolling captains of Gordok Commons! Control Cho'Rush and claim King Gordok's crown!", "POINT" },
    },
    cunning = {
      { "say", "Skip Mol'dar, Fengus, and Slip'kik cleanly, sheep or tank Cho'Rush at the top, and take King Gordok's Tribute!", "POINT" },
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
      { "say", "Brush the cobwebs off your shoulders, {pal}! Catch your breath before we squash the next giant bug!", "CHEER" },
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
      { "say", "Shake off the blight, {pal}! Take five in the Plague Quarter and stretch those dancing legs for Heigan!", "CHEER" },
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
      { "say", "No worries, {pal}! Catch your wind in the Military Quarter - even death knights take a pause between drills!", "CHEER" },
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
      { "say", "Wipe the slime off your boots, {pal}! Catch your wind before we jump that Thaddius ledge!", "CHEER" },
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
      { "say", "Stamp the frost off your boots, {pal}! Catch your wind - Kel'Thuzad has waited years and can wait a minute more!", "CHEER" },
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
      { "say", "Wipe the sweat off your brow, {pal}! Catch your breath - the Firelord is still napping down in the magma!", "CHEER" },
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
      { "say", "Brush the goblin soot off, {pal}! Catch your wind in the Halls of Strife before we tackle the next drake!", "CHEER" },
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
      { "say", "No worries, {pal}! Take five by the Temple of Bethekk steps - Hakkar is not flying off that perch!", "CHEER" },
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
      { "say", "No worries, {pal}! Steady your sea legs in Ironclad Cove - those pirates cannot sail anywhere without us!", "CHEER" },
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
      { "say", "Board the juggernaut in Ironclad Cove! Overcome Mr. Smite and bring Edwin VanCleef to justice!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge up the gangplank of Ironclad Cove! Toss the Defias pirates overboard and claim VanCleef's ship!", "ROAR" },
    },
    mystic = {
      { "say", "Brace for Mr. Smite's stunning stomp on the ramp, then watch VanCleef's stealth guards up on the stern!", "POINT" },
    },
    cunning = {
      { "say", "Clear the pirate packs off the gangplank clean, survive Mr. Smite's chest swaps, and burn VanCleef on the top deck!", "POINT" },
    },
    grim = {
      { "say", "Up the ramp in Ironclad Cove. Drop Greenskin, drop Smite, finish VanCleef on the quarterdeck.", "ROAR" },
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
      { "say", "Shake the cave mist off, {pal}! Catch your breath by the waterfalls - Princess Theradras can wait!", "CHEER" },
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
      { "say", "Cross the pools of Earth Song Falls! Overcome Landslide and bring peace to Princess Theradras at Zaetar's Grave!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge across Earth Song Falls! Crack the rock giants and dodge Princess Theradras's giant fart cloud!", "ROAR" },
    },
    mystic = {
      { "say", "Step wide when Princess Theradras winds up Dust Field at Zaetar's Grave! Watch the fear and hold steady!", "POINT" },
    },
    cunning = {
      { "say", "Clear the cavern shore clean, dodge Theradras's Dust Field and boulders, and grab that Blackstone Ring!", "POINT" },
    },
    grim = {
      { "say", "Across Earth Song Falls to Zaetar's Grave. Dodge the knockbacks, drop the elementals, finish Theradras.", "ROAR" },
    },
    jovial = {
      { "say", "Onward to Zaetar's Grave, {pal}! Watch the flying rocks and let us go greet Princess Theradras!", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, step across Earth Song Falls and quiet the grieving fury of Princess Theradras!", "SALUTE" },
    },
  },
}

-- ======================================= 28. ORGRIMMAR (VALLEY OF STRENGTH) ==
SZ.LINES.org_strength = {
  social = {
    honorable = {
      { "say", "Well met in the Valley of Strength, {pal}. Red sandstone, ringing anvils, and Horde pride fill this square.", "SALUTE" },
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
      { "say", "Good to see you in the Valley of Strength, {pal}. Sharpen steel in the Valley of Honor before we ride.", "NOD" },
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
      { "say", "A mighty cheer rings from the Valley of Strength all the way down the Valley of Honor! Lok'tar, {pal}!", "CHEER" },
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
      { "say", "Rest easy beside the forges of the Valley of Strength, {pal}. Leave the road's dust outside the gates.", "NOD" },
    },
    boisterous = {
      { "say", "Kick your boots up in the Valley of Strength, {pal}! Grab a skewer down the Drag and take it easy!", "CHEER" },
    },
    mystic = {
      { "say", "Let the steady hammer-beat of the Valley of Honor calm your thoughts, {pal}. Rest well between journeys.", "NOD" },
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
      { "say", "Rallying Cry won and blades honed in the Valley of Honor! March forth from the Valley of Strength!", "SALUTE" },
    },
    boisterous = {
      { "say", "Hop off the Valley of Strength bank roof! Buffs are hot, axes are sharp - time to smash something!", "ROAR" },
    },
    mystic = {
      { "say", "The dragon head's blessing hums across the Valley of Strength! Step out and seize our destiny!", "POINT" },
    },
    cunning = {
      { "say", "Consumables bought in the Drag, gear mended in the Valley of Honor - let us roll out before buffs tick down!", "POINT" },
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
      { "say", "No worries, {pal}! Cool off down in the Cleft of Shadow away from the Durotar sun!", "CHEER" },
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
      { "say", "Be at ease in the Cleft of Shadow, {pal}. {Spirits} light our path even underground.", "BOW" },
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

-- ===================================== 30. ORGRIMMAR (SPIRITS / WISDOM) ==
SZ.LINES.org_spirits = {
  social = {
    honorable = {
      { "say", "Well met in the Valley of Wisdom, {pal}. Grommash Hold and the Warchief's banners stand proud above us.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Through the Valley of Spirits and right up to Grommash Hold - Darkspear masks and Warchief drums, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Totems and shamanic incense scent the Valley of Spirits and Valley of Wisdom, {pal}. Ancient counsel lives here.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Valley of Spirits. Quietest mailbox in Orgrimmar, and right around the corner from the Warchief's hall.", "NOD" },
    },
    grim = {
      { "say", "Valley of Wisdom ahead, {pal}. Stand straight beneath the Warchief's standard.", "NOD" },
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
      { "say", "A proud cheer rises before Grommash Hold in the Valley of Wisdom! Honor to the Horde, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough for the Warchief inside Grommash Hold to hear us in the Valley of Wisdom!", "LAUGH" },
    },
    mystic = {
      { "say", "Warm omens curl like sage smoke across the Valley of Spirits - may bright fortune follow our path.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! Best quiet spot in the Valley of Spirits to enjoy a laugh without bank-roof crowds.", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the calm cheer in the Valley of Wisdom - rare enough before the next war march.", "CHUCKLE" },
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
      { "say", "No worries, {pal}! Kick back by the Darkspear fires in the Valley of Spirits and catch your breath!", "CHEER" },
    },
    mystic = {
      { "say", "Let the gentle chant of the Valley of Spirits soothe your mind, {pal}. Wisdom blooms in quiet moments.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Nice peaceful corner here in the Valley of Wisdom to sort gear and breathe.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quiet in the Valley of Spirits, {pal}. Save your strength for the frontline.", "NOD" },
    },
    jovial = {
      { "say", "Take it easy in the Valley of Spirits, {pal}! Best spot in Orgrimmar to unwind with friends!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in the Valley of Wisdom, {pal}. {Spirits} watch gently over these sacred totems.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Oaths sworn before Grommash Hold in the Valley of Wisdom! March forth for honor and glory!", "SALUTE" },
    },
    boisterous = {
      { "say", "Sound the drums in the Valley of Spirits! Warchief's blessing is up - let us charge!", "ROAR" },
    },
    mystic = {
      { "say", "The spirits of the Valley of Wisdom answer our call! Step forward and claim victory!", "POINT" },
    },
    cunning = {
      { "say", "Warchief's Blessing caught in the Valley of Wisdom - move fast and make every minute count!", "POINT" },
    },
    grim = {
      { "say", "Salute Grommash Hold and move out. Battle waits past the Valley of Wisdom.", "ROAR" },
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
      { "say", "Alchemical vapors rise thick from the Apothecarium and Magic Quarter, {pal}. Potent craft brews beneath Lordaeron.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Undercity's Apothecarium. Watch your cloak near the green canals - that goo eats right through wool.", "NOD" },
    },
    grim = {
      { "say", "The Apothecarium and Royal Quarter, {pal}. Keep your boots out of the slime and mind the elevators.", "NOD" },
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
      { "say", "A bright chime across the Magic Quarter and Apothecarium - may potent brews and fine fortune bless us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! Survive the Undercity elevators with all your bones intact and the day is already a win!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the chuckle in the Royal Quarter - the Apothecarium rarely hears a genuine laugh.", "CHUCKLE" },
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
      { "say", "No worries, {pal}! Catch your breath in the War Quarter - just do not drink anything glowing green!", "CHEER" },
    },
    mystic = {
      { "say", "Draw a steady breath near the Magic Quarter, {pal}. Calm focus unravels even the sharpest fumes.", "NOD" },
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
      { "say", "Be at ease beneath these ancient stones of the Royal Quarter, {pal}. {Spirits} keep us steady.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Flasks brewed in the Apothecarium and blades honed in the War Quarter! Ride forth with resolve!", "SALUTE" },
    },
    boisterous = {
      { "say", "Up the Undercity elevators from the War Quarter! Potions packed - time to unleash havoc!", "ROAR" },
    },
    mystic = {
      { "say", "Elixirs distilled in the Apothecarium and runes aligned in the Magic Quarter! Step forth to battle!", "POINT" },
    },
    cunning = {
      { "say", "Bags loaded with fresh potions from the Apothecarium - let us ride out and put them to profitable use!", "POINT" },
    },
    grim = {
      { "say", "Out of the Apothecarium and past the Royal Quarter. Our enemies will not like what we brewed.", "ROAR" },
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
      { "say", "Well met high upon Elder Rise, {pal}. The clean wind of Mulgore sweeps every bridge of Thunder Bluff.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Up on Spirit Rise and Hunter Rise! Best view in all of Kalimdor - just do not lean too far over the rope bridge, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Starlight and clear mountain air bless Elder Rise and Spirit Rise, {pal}. Ancient wisdom rests on these mesas.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Thunder Bluff's rises. Everything from forge to mailbox sits within ten paces - smartest city layout in Azeroth!", "NOD" },
    },
    grim = {
      { "say", "High above the plains on Hunter Rise, {pal}. Good ground to catch your breath before war.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Lovely day up on Spirit Rise - mind the elevator ledges on your way down!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you upon Spirit Rise, {pal}. May {spirits} fill your heart with the calm of Elder Rise.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer carries clear across Elder Rise and Mulgore's plains! Well met, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough for every wind rider circling Hunter Rise to hear us, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright omens ride the high drafts over Spirit Rise - may clean fortune attend every journey ahead.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! Quiet auction house, crisp view from Elder Rise, and zero bank-roof chaos!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the rare peace up on Hunter Rise - the wilds below stay loud enough.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! That laugh floated clean across the rope bridge from Spirit Rise to Elder Rise, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joyous fellowship high upon the sacred mesas of Spirit Rise!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Rest gently upon Elder Rise, {pal}. Let the wide sky of Mulgore mend every weary shoulder.", "NOD" },
    },
    boisterous = {
      { "say", "Take a load off on Hunter Rise, {pal}! Nothing cures a rough raid like fresh mesa air!", "CHEER" },
    },
    mystic = {
      { "say", "Breathe deep the clear air of Spirit Rise, {pal}. Serenity returns quickly so close to the clouds.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Rest easy on Elder Rise - just wait for the mesa lift instead of testing gravity.", "CHUCKLE" },
    },
    grim = {
      { "say", "Unwind upon Hunter Rise, {pal}. The plains stay quiet up here.", "NOD" },
    },
    jovial = {
      { "say", "Take it easy on Spirit Rise, {pal}! Best place in Azeroth to kick back and watch the clouds drift by!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace upon Elder Rise, {pal}. {Spirits} cradle every tired soul beneath these painted totems.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Blessings asked on Elder Rise and weapons ready on Hunter Rise! Descend to glory, {pal}!", "SALUTE" },
    },
    boisterous = {
      { "say", "Grab a wind rider off Hunter Rise! Rested, fed, and itching for a proper fight!", "ROAR" },
    },
    mystic = {
      { "say", "Spirit Rise has sharpened our vision! Step down from the mesas and meet our fate!", "POINT" },
    },
    cunning = {
      { "say", "Bags sorted on Elder Rise, flasks packed - hop the wyvern and let us go earn some treasure!", "POINT" },
    },
    grim = {
      { "say", "Time to leave Hunter Rise behind. Down the lift and back to the fight.", "ROAR" },
    },
    jovial = {
      { "say", "Off the mesas of Spirit Rise, {pal}! Let us carry a bit of Thunder Bluff calm into the next brawl!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} blessing us from Spirit Rise and Elder Rise, we march forth in harmony and strength!", "SALUTE" },
    },
  },
}

-- ========================================== 33. STORMWIND (DISTRICTS) ==
SZ.LINES.sw_districts = {
  social = {
    honorable = {
      { "say", "Well met between Cathedral Square and the Trade District, {pal}. Stormwind's bells ring proud today.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Look who wandered out of Old Town and straight into the Dwarven District - Stormwind just got livelier, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Arcane lanterns shimmer above the Mage Quarter canals, {pal}. Ancient towers keep watchful eyes over Stormwind.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Stormwind's districts. Watch your coin purse in Old Town and check the auction prices in the Trade District!", "NOD" },
    },
    grim = {
      { "say", "Trade District, Old Town, or Cathedral Square - keep gear mended before we ride out, {pal}.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Just hopping bridges from the Mage Quarter to Cathedral Square - lovely stroll today!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you near Cathedral Square, {pal}. May {spirits} bless these white spires and quiet canals.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A noble cheer echoes from the Trade District right up to Cathedral Square! Well met, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every ale mug down in Old Town and the Dwarven District, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright omens sparkle along the Mage Quarter's blue spires - may fair winds follow every portal.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! May your auctions clear fast in the Trade District and the SI:7 crowd look the other way in Old Town!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh by the Stormwind canals - the road outside the gate stays rough enough.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the stone lions guarding Stormwind's bridges wanted to smile at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joyful reunion beneath the golden bells of Cathedral Square!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Rest easy by the quiet fountain of Cathedral Square, {pal}. Leave the road's fatigue behind the walls.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Grab a fresh pastry in the Trade District and kick your boots up by the canal!", "CHEER" },
    },
    mystic = {
      { "say", "Let the calm water of the Mage Quarter canals steady your mind, {pal}. Peace restores sharp craft.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Repair armor in the Dwarven District, top off supplies, and take a relaxed pause.", "CHUCKLE" },
    },
    grim = {
      { "say", "Restock and mend in the Dwarven District, {pal}. Save the grit for past the gates.", "NOD" },
    },
    jovial = {
      { "say", "Take it easy in the Trade District, {pal}! Nothing beats a calm pause beside Stormwind's blue roofs!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease beside Cathedral Square, {pal}. {Spirits} grant quiet renewal within safe harbors.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Banners raised from Cathedral Square to the Trade District! Ride past Stormwind's gates with honor!", "SALUTE" },
    },
    boisterous = {
      { "say", "Steel forged in the Dwarven District and blades sharpened in Old Town - time to roll out and fight!", "ROAR" },
    },
    mystic = {
      { "say", "Tomes studied in the Mage Quarter and wards fresh! Step beyond Stormwind's bridges to victory!", "POINT" },
    },
    cunning = {
      { "say", "Auctions posted in the Trade District, poisons bought in Old Town - let us head out and claim real spoils!", "POINT" },
    },
    grim = {
      { "say", "Done resting in Stormwind's districts. Out the Valley of Heroes and into battle.", "ROAR" },
    },
    jovial = {
      { "say", "Time to trade Stormwind's cobbles for adventure, {pal}! Last one to the gryphon roost buys drinks!", "CHEER" },
    },
    spiritual = {
      { "say", "Blessed beside Cathedral Square, we march forth with {spirits} guarding every step!", "SALUTE" },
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
      { "say", "Ha! Feel the roar of the Great Forge! Sparks flying, gnomes tinkering in Tinker Town, and cold stout nearby, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Runes of the Mystic Ward and relics of the Hall of Explorers ring the Great Forge, {pal}. Deep craft endures here.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Great Forge. Mind the lava pit in the middle, check the Mystic Ward, and watch out for rogue gadgets from Tinker Town!", "NOD" },
    },
    grim = {
      { "say", "The Great Forge and Hall of Arms, {pal}. Solid rock overhead and fresh-tempered steel at hand.", "NOD" },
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
      { "say", "Hah! Laugh loud enough to rattle every brass gear spinning inside Tinker Town and the Great Forge!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright sparks leap from the Great Forge toward the Mystic Ward - a splendid omen for our journey.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! Warm anvils at the Great Forge, odd inventions in Tinker Town, and prime bargains right by the bridge!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the warm cheer by the Great Forge - Dun Morogh's snow outside bites fast.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the giant dinosaur skeleton in the Hall of Explorers rattled at that laugh, {pal}!", "LAUGH" },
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
      { "say", "No worries, {pal}! Kick back by the Great Forge anvils and thaw the frost off your boots!", "CHEER" },
    },
    mystic = {
      { "say", "Let the steady orange glow of the Great Forge calm your spirit, {pal}. Even mountain stone rests.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Grab a quick repair by the Great Forge, check the Hall of Explorers, and take five.", "CHUCKLE" },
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
      { "say", "Gear tuned in Tinker Town and axes fresh off the Great Forge - let us roll out and crack some skulls!", "ROAR" },
    },
    mystic = {
      { "say", "Wards refreshed in the Mystic Ward and charts read in the Hall of Explorers! Onward to battle!", "POINT" },
    },
    cunning = {
      { "say", "Tools oiled in Tinker Town and steel sharp at the Great Forge - hop the tram or gryphon and let us move!", "POINT" },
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
      { "say", "Ha! Strolling past the Cenarion Enclave and Temple of the Moon - quietest city in Azeroth until we show up, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Moonwell light ripples calmly across the Temple of the Moon and Cenarion Enclave, {pal}. Ancient grace lingers here.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Darnassus. Stock up on Craftsmen's Terrace, skip the crowded capitals, and enjoy the peaceful moonwells.", "NOD" },
    },
    grim = {
      { "say", "Temple of the Moon and Cenarion Enclave, {pal}. Quiet ground before the next march.", "NOD" },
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
      { "say", "Hah! Laugh loud enough to make every sleepy owl in the Cenarion Enclave ruffle its feathers, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Silver omens shimmer on the pools of the Temple of the Moon - may tranquil fortune guide our next delve.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Cheers, {pal}! Craftsmen's Terrace has the calmest bank and auction stalls on all of Kalimdor!", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the gentle grin by the Temple of the Moon - tranquility never lasts long.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the ancient protectors walking Craftsmen's Terrace paused to appreciate that laugh, {pal}!", "LAUGH" },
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
      { "say", "No worries, {pal}! Take five by the Cenarion Enclave pond - even wild fighters deserve a quiet pause!", "CHEER" },
    },
    mystic = {
      { "say", "Draw calm breath beside the moonwells of the Temple of the Moon, {pal}. Clarity blooms under ancient leaves.", "NOD" },
    },
    cunning = {
      { "say", "All good, {pal}. Unwind on Craftsmen's Terrace, sort your satchels, and enjoy the quiet.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quiet near the Cenarion Enclave, {pal}. The wilds wait beyond the portal.", "NOD" },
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
      { "say", "Blessed at the Temple of the Moon and poised at the Cenarion Enclave! Step forth with noble resolve!", "SALUTE" },
    },
    boisterous = {
      { "say", "Enough peaceful strolling by the Temple of the Moon! Through the pink portal and into the fray!", "ROAR" },
    },
    mystic = {
      { "say", "Starlight fills our focus from the Temple of the Moon! Advance beyond Teldrassil and prevail!", "POINT" },
    },
    cunning = {
      { "say", "Supplies packed on Craftsmen's Terrace and buffs fresh - step through the Rut'theran portal and let us roll!", "POINT" },
    },
    grim = {
      { "say", "Done resting in the Cenarion Enclave. Blades ready, move out.", "ROAR" },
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
      { "say", "Well met here in {subzone}, {pal}. Honor to cross paths on this ground.", "SALUTE" },
      { "emote", "offers a steady salute in {subzone}. \"Good company makes every mile worthwhile.\"", "BOW" },
    },
    boisterous = {
      { "say", "Ha! Look who turned up right here in {subzone} - things just got twice as lively, {pal}!", "WAVE" },
      { "emote", "waves broadly across {subzone}. \"Always better tackling this place with trusty friends!\"", "WAVE" },
    },
    mystic = {
      { "say", "Our threads cross cleanly here in {subzone}, {pal}. Stay mindful of what lingers around us.", "NOD" },
      { "emote", "glances thoughtfully across {subzone} and inclines the head. \"Well met on storied ground.\"", "BOW" },
    },
    cunning = {
      { "say", "Fancy meeting you in {subzone}, {pal}. Keep your wits sharp and watch the corners.", "NOD" },
      { "emote", "gives a smooth nod inside {subzone}. \"Smart travelers always know their surroundings.\"", "WAVE" },
    },
    grim = {
      { "say", "Still standing in {subzone}, {pal}. Stay sharp and watch your flank.", "NOD" },
      { "emote", "scans {subzone} with a curt nod. \"Good to have reliable steel right here.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Always a treat bumping into friendly faces here in {subzone}!", "WAVE" },
      { "emote", "grins warmly around {subzone} and waves. \"Glad you are along for this stretch!\"", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in {subzone}, {pal}. May {spirits} guide our steps across this ground.", "BOW" },
      { "emote", "bows serenely here in {subzone}. \"May kindness walk beside us today.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout laugh rings bright through {subzone}! May fair fortune reward us here, {pal}!", "CHEER" },
      { "emote", "laughs warmly across {subzone}. \"Good cheer strengthens every noble band!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough for every corner of {subzone} to know we are having a grand time, {pal}!", "LAUGH" },
      { "emote", "booms with laughter here in {subzone}. \"To lucky rolls and grand stories!\"", "CHEER" },
    },
    mystic = {
      { "say", "A bright omen echoes gently through {subzone} - may fortune turn kindly for us here.", "CHUCKLE" },
      { "emote", "chuckles softly in {subzone}. \"Mirth lights even the quietest corners of the world.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep smiling in {subzone}, {pal} - may the coin stay heavy and the trouble stay light!", "CHUCKLE" },
      { "emote", "smirks knowingly around {subzone}. \"Good humor is always a winning hand.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh here in {subzone}, {pal} - good moments are worth keeping.", "CHUCKLE" },
      { "emote", "cracks a rare grin in {subzone}. \"Good luck never hurts.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! That laugh just brightened the whole stretch of {subzone}, {pal}!", "LAUGH" },
      { "emote", "chuckles happily in {subzone}. \"Best crew anyone could ask for right here!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our glad fellowship here in {subzone} with warmth and bright fortune!", "CHEER" },
      { "emote", "smiles warmly amid {subzone}. \"Joyful hearts lift every place they touch.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath here in {subzone}, {pal}. No stumble can shake steady companions.", "NOD" },
      { "emote", "gives a calm nod in {subzone}. \"All is well - take the pause you need.\"", "NOD" },
    },
    boisterous = {
      { "say", "No worries at all, {pal}! Take five in {subzone} and we come back twice as strong!", "CHEER" },
      { "emote", "stretches out comfortably in {subzone} with a grin. \"Catch your wind, then we roll!\"", "NOD" },
    },
    mystic = {
      { "say", "Still your thoughts a heartbeat in {subzone}, {pal}. Patience restores every ounce of focus.", "NOD" },
      { "emote", "draws a quiet breath in {subzone}. \"Calm minds endure every trial.\"", "BOW" },
    },
    cunning = {
      { "say", "Easy, {pal} - {subzone} is not running off anywhere. Reset clean and carry on.", "CHUCKLE" },
      { "emote", "checks the surroundings of {subzone} with an easy nod. \"All clear for a quick breather.\"", "NOD" },
    },
    grim = {
      { "say", "Patch up and breathe in {subzone}, {pal}. Keep calm and stay ready.", "NOD" },
      { "emote", "gives a flat nod in {subzone}. \"Take a moment. Then we move.\"", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Quick breather here in {subzone} and we are right back at it!", "NOD" },
      { "emote", "offers a friendly smile in {subzone}. \"All good - glad to have you here!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Be at peace in {subzone}, {pal}. {Spirits} watch gently over every moment of rest.", "BOW" },
      { "emote", "inclines the head warmly in {subzone}. \"Rest well - we walk forward together.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward through {subzone}! Stand tall and meet whatever waits ahead!", "SALUTE" },
      { "emote", "raises steel in {subzone}. \"Hold the line - victory awaits our advance!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Charge through {subzone}! Show whatever lurks around the bend how {folk} fight!", "ROAR" },
      { "emote", "pounds a fist down in {subzone}. \"Ready to stir up some real action here!\"", "ROAR" },
    },
    mystic = {
      { "say", "Step forward across {subzone} with sharp focus! Every peril ahead will yield to our craft!", "POINT" },
      { "emote", "gathers focused power in {subzone}. \"Eyes keen - onward into the trial.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Watch the angles in {subzone}, pull clean, and claim everything worth taking!", "POINT" },
      { "emote", "motions forward through {subzone} with a sharp grin. \"Tight play, clean finish.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Eyes front in {subzone}. Clear what stands ahead and do not slow down.", "ROAR" },
      { "emote", "steps forward across {subzone}. \"Weapons up. Finish the job.\"", "NOD" },
    },
    jovial = {
      { "say", "Let us roll through {subzone}, {pal}! Adventure is waiting right up ahead!", "CHEER" },
      { "emote", "grins boldly in {subzone}. \"Time to make a story worth telling here!\"", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, advance through {subzone} with courage and clarity!", "SALUTE" },
      { "emote", "lifts a resolute gaze across {subzone}. \"Forward in strength - we shall prevail.\"", "NOD" },
    },
  },
}

return SZ
