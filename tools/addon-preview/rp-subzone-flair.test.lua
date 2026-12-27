-- FantasyForce Deep Sub-Zone & Dungeon Wing Flair (Build 45 Workstream E).
-- Covers RpSubZoneLines.lua (SZ.classify across 35 iconic Classic sub-zones/wings/districts, SZ.subZoneName,
-- SZ.LINES, SZ.GENERIC_SUBZONE), RpVoices.lua (V.subZoneLines, V.genericSubZoneLines), RpLines.lua
-- (R.SUBZONE_CHANCE, R.SUBZONE_GENERIC_CHANCE, R.SUBZONE_KIND, {subzone} in R.withTarget, R.next priority &
-- dedicated shuffle bags), and RpChat.lua (secret-safe GetMinimapZoneText + info.subKey + end-to-end flows).
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1797000000
local timers = {}
local function after(sec, fn) timers[#timers + 1] = { at = now + sec, fn = fn } end
local function run(sec)
  local stop = now + sec
  while true do
    local pick
    for i, t in ipairs(timers) do
      if t.at <= stop and (not pick or t.at < timers[pick].at) then pick = i end
    end
    if not pick then break end
    local t = table.remove(timers, pick)
    if t.at > now then now = t.at end
    t.fn()
  end
  now = stop
end

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

local function mk(name, class, race, extra)
  local opts = { name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    level = 60, sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function sent(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg end
  return out
end

local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" })
-- whole pools are counted here: with the weapon not known, no line is left out for it (rp-context-smart.test.lua tests that)
Z.ns.rpContextSmart.equipment = function() return { kind = "unknown" } end
local V, R, RL, CL, EL, ZL, SZ, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines, Z.ns.RpContextLines, Z.ns.RpEnemyLore, Z.ns.RpZoneLines, Z.ns.RpSubZoneLines, Z.ns.rp

-- ================================================================ PART 1 ==
-- Module exports, constants, and TOC load order
do
  check(type(SZ) == "table", "RpSubZoneLines.lua loads and exports ns.RpSubZoneLines")
  check(type(SZ.SUBZONES) == "table" and #SZ.SUBZONES >= 30, "SZ.SUBZONES lists >= 30 sub-zones, got " .. tostring(type(SZ.SUBZONES) == "table" and #SZ.SUBZONES or nil))
  check(type(SZ.GROUPS) == "table" and #SZ.GROUPS == 4, "SZ.GROUPS has 4 groups")
  check(type(SZ.LINES) == "table", "SZ.LINES exported")
  check(type(SZ.GENERIC_SUBZONE) == "table", "SZ.GENERIC_SUBZONE exported")
  check(type(SZ.classify) == "function", "SZ.classify exported")
  check(type(SZ.subZoneName) == "function", "SZ.subZoneName exported")
  check(type(V.subZoneLines) == "function", "V.subZoneLines exported")
  check(type(V.genericSubZoneLines) == "function", "V.genericSubZoneLines exported")
  check(R.SUBZONE_CHANCE == 0.55, "R.SUBZONE_CHANCE == 0.55, got " .. tostring(R.SUBZONE_CHANCE))
  check(R.SUBZONE_GENERIC_CHANCE == 0.25, "R.SUBZONE_GENERIC_CHANCE == 0.25, got " .. tostring(R.SUBZONE_GENERIC_CHANCE))
  check(type(R.SUBZONE_KIND) == "table", "R.SUBZONE_KIND exported")

  local wantKinds = {
    hello = "social", welcome = "social",
    -- laugh removed: Laugh reacts to something funny, never sub-zone cheers
    allgood = "ease", rest = "ease",
    onward = "battle", fight = "battle", taunt = "battle",
    lore = "battle",
  }
  check(R.SUBZONE_KIND.joke == nil, "a Joke press takes no sub-zone line: those answer a joke and tell none")
  check(R.SUBZONE_KIND.laugh == nil, "a Laugh press takes no sub-zone line: Laugh reacts to something funny, never zone-clear cheers")
  for sitKey, wantGroup in pairs(wantKinds) do
    check(R.SUBZONE_KIND[sitKey] == wantGroup,
      "R.SUBZONE_KIND." .. sitKey .. " == " .. wantGroup .. ", got " .. tostring(R.SUBZONE_KIND[sitKey]))
  end

  -- TOC order: RpZoneLines.lua, its extension, RpSubZoneLines.lua, its extension, one right after another, before RpLines.lua
  local idx = {}
  for i, name in ipairs(ADDON_FILES) do idx[name] = i end
  local idxZL, idxZE, idxSZ, idxSE, idxRL = idx["RpZoneLines.lua"], idx["RpZoneLinesExt.lua"], idx["RpSubZoneLines.lua"],
    idx["RpSubZoneLinesExt.lua"], idx["RpLines.lua"]
  check(idxZL and idxZE and idxSZ and idxSE and idxRL and idxZE == idxZL + 1 and idxSZ == idxZE + 1 and idxSE == idxSZ + 1 and idxSE < idxRL,
    "TOC order: RpZoneLines, RpZoneLinesExt, RpSubZoneLines, RpSubZoneLinesExt, then RpLines (ZL=" .. tostring(idxZL) .. ", ZE=" .. tostring(idxZE)
      .. ", SZ=" .. tostring(idxSZ) .. ", SE=" .. tostring(idxSE) .. ", RL=" .. tostring(idxRL) .. ")")
end

-- ================================================================ PART 2 ==
-- Deep SZ.classify(info) across all 35 iconic Classic sub-zones + disambiguation + SZ.subZoneName
do
  local cases = {
    -- Stratholme (3 contrasting wings)
    { { zone = "Stratholme", subZone = "Crusaders' Square" }, "strat_live" },
    { { zone = "Stratholme", subZone = "The Scarlet Bastion" }, "strat_live" },
    { { zone = "Stratholme", subZone = "King's Square" }, "strat_live" },
    { { zone = "Stratholme", subZone = "Market Row" }, "strat_live" },
    { { zone = "Stratholme", subZone = "Hall of Arms" }, "strat_live" },
    { { zone = "Stratholme", subZone = "Festival Lane" }, "strat_ud" },
    { { zone = "Stratholme", subZone = "Elders' Square" }, "strat_ud" },
    { { zone = "Stratholme", subZone = "The Gauntlet" }, "strat_ud" },
    { { zone = "Stratholme", subZone = "The Hoard" }, "strat_ud" },
    { { zone = "Stratholme", subZone = "Service Entrance" }, "strat_ud" },
    { { zone = "Stratholme", subZone = "Plaguewood" }, "strat_ud" },
    { { zone = "Stratholme", subZone = "Slaughter Square" }, "strat_slaughter" },
    { { zone = "Stratholme", subZone = "The Slaughter House" }, "strat_slaughter" },
    { { zone = "Stratholme", subZone = "Barony" }, "strat_slaughter" },
    -- Scholomance (2 halves)
    { { zone = "Scholomance", subZone = "The Reliquary" }, "scholo_reliquary" },
    { { zone = "Scholomance", subZone = "The Viewing Room" }, "scholo_reliquary" },
    { { zone = "Scholomance", subZone = "Chamber of Summoning" }, "scholo_reliquary" },
    { { zone = "Scholomance", subZone = "Barov Family Vault" }, "scholo_reliquary" },
    { { zone = "Scholomance", subZone = "Headmaster's Study" }, "scholo_study" },
    { { zone = "Scholomance", subZone = "Hall of Secrets" }, "scholo_study" },
    { { zone = "Scholomance", subZone = "Hall of the Damned" }, "scholo_study" },
    { { zone = "Scholomance", subZone = "Vault of the Ravenian" }, "scholo_study" },
    { { zone = "Scholomance", subZone = "The Ossuary" }, "scholo_study" },
    -- Scarlet Monastery (4 wings)
    { { zone = "Scarlet Monastery", subZone = "Forlorn Cloister" }, "sm_graveyard" },
    { { zone = "Scarlet Monastery", subZone = "Graveyard" }, "sm_graveyard" },
    { { zone = "Scarlet Monastery", subZone = "Honor's Tomb" }, "sm_graveyard" },
    { { zone = "Scarlet Monastery", subZone = "Athenaeum" }, "sm_library" },
    { { zone = "Scarlet Monastery", subZone = "Library" }, "sm_library" },
    { { zone = "Scarlet Monastery", subZone = "Gallery of Treasures" }, "sm_library" },
    { { zone = "Scarlet Monastery", subZone = "Huntsman's Cloister" }, "sm_library" },
    { { zone = "Scarlet Monastery", subZone = "Armory" }, "sm_armory" },
    { { zone = "Scarlet Monastery", subZone = "Hall of Champions" }, "sm_armory" },
    { { zone = "Scarlet Monastery", subZone = "Crusader's Armory" }, "sm_armory" },
    { { zone = "Scarlet Monastery", subZone = "Training Grounds" }, "sm_armory" },
    { { zone = "Scarlet Monastery", subZone = "Cathedral" }, "sm_cathedral" },
    { { zone = "Scarlet Monastery", subZone = "Chapel Gardens" }, "sm_cathedral" },
    { { zone = "Scarlet Monastery", subZone = "Scarlet Cathedral" }, "sm_cathedral" },
    { { zone = "Scarlet Monastery", subZone = "Monastery Courtyard" }, "sm_cathedral" },
    -- Blackrock Depths (3 iconic zones)
    { { zone = "Blackrock Depths", subZone = "The Grim Guzzler" }, "brd_guzzler" },
    { { zone = "Blackrock Depths", subZone = "Ring of Law" }, "brd_arena" },
    { { zone = "Blackrock Depths", subZone = "The Lyceum" }, "brd_lyceum" },
    { { zone = "Blackrock Depths", subZone = "Imperial Seat" }, "brd_lyceum" },
    { { zone = "Blackrock Depths", subZone = "Throne of the Emperor" }, "brd_lyceum" },
    { { zone = "Blackrock Depths", subZone = "Hall of Crafting" }, "brd_lyceum" },
    { { zone = "Blackrock Depths", subZone = "Shadowforge City" }, "brd_lyceum" },
    { { zone = "Blackrock Depths", subZone = "Detention Block" }, "brd_lyceum" },
    { { zone = "Blackrock Depths", subZone = "The Vault" }, "brd_lyceum" },
    -- Blackrock Spire (LBRS / UBRS)
    { { zone = "Blackrock Spire", subZone = "The Rookery" }, "ubrs_rookery" },
    { { zone = "Blackrock Spire", subZone = "Hall of Binding" }, "ubrs_rookery" },
    { { zone = "Blackrock Spire", subZone = "Blackhand's Stadium" }, "ubrs_stadium" },
    { { zone = "Blackrock Spire", subZone = "Hall of Ascension" }, "ubrs_stadium" },
    { { zone = "Blackrock Spire", subZone = "Drakkisath's Throne" }, "ubrs_stadium" },
    { { zone = "Blackrock Spire", subZone = "Hordemar City" }, "ubrs_stadium" },
    -- Dire Maul (East / West / North)
    { { zone = "Dire Maul", subZone = "Warpwood Quarter" }, "dm_east" },
    { { zone = "Dire Maul", subZone = "Conservatory" }, "dm_east" },
    { { zone = "Dire Maul", subZone = "Shrine of Eldretharr" }, "dm_east" },
    { { zone = "Dire Maul", subZone = "Capital Gardens" }, "dm_west" },
    { { zone = "Dire Maul", subZone = "Court of the Highborne" }, "dm_west" },
    { { zone = "Dire Maul", subZone = "Prison of Immol'thar" }, "dm_west" },
    { { zone = "Dire Maul", subZone = "Athenaeum" }, "dm_west" },
    { { zone = "Dire Maul", subZone = "Gordok Commons" }, "dm_north" },
    { { zone = "Dire Maul", subZone = "Gordok's Seat" }, "dm_north" },
    -- Naxxramas (5 quarters)
    { { zone = "Naxxramas", subZone = "The Arachnid Quarter" }, "naxx_arachnid" },
    { { zone = "Naxxramas", subZone = "The Plague Quarter" }, "naxx_plague" },
    { { zone = "Naxxramas", subZone = "The Military Quarter" }, "naxx_military" },
    { { zone = "Naxxramas", subZone = "The Construct Quarter" }, "naxx_construct" },
    { { zone = "Naxxramas", subZone = "Frostwyrm Lair" }, "naxx_frostwyrm" },
    { { zone = "Naxxramas", subZone = "Sapphiron's Lair" }, "naxx_frostwyrm" },
    { { zone = "Naxxramas", subZone = "Kel'Thuzad Chamber" }, "naxx_frostwyrm" },
    -- Iconic Raid Chambers & Classic Dungeons
    { { zone = "Molten Core", subZone = "Ragnaros' Lair" }, "mc_depths" },
    { { zone = "Molten Core", subZone = "Firelord's Throne" }, "mc_depths" },
    { { zone = "Molten Core", subZone = "The Molten Core Depths" }, "mc_depths" },
    { { zone = "Molten Core", subZone = "", minimapZone = "Molten Core" }, nil },
    { { zone = "Blackwing Lair", subZone = "Crimson Laboratories" }, "bwl_labs" },
    { { zone = "Blackwing Lair", subZone = "Halls of Strife" }, "bwl_labs" },
    { { zone = "Blackwing Lair", subZone = "Dragonmaw Garrison" }, "bwl_labs" },
    { { zone = "Blackwing Lair", subZone = "Nefarian's Lair" }, "bwl_labs" },
    { { zone = "Zul'Gurub", subZone = "Altar of the Blood God" }, "zg_altar" },
    { { zone = "Zul'Gurub", subZone = "Edge of Madness" }, "zg_altar" },
    { { zone = "Zul'Gurub", subZone = "Temple of Bethekk" }, "zg_altar" },
    { { zone = "The Deadmines", subZone = "Ironclad Cove" }, "dm_cove" },
    { { zone = "Maraudon", subZone = "Earth Song Falls" }, "mara_falls" },
    { { zone = "Maraudon", subZone = "Poison Falls" }, "mara_falls" },
    { { zone = "Maraudon", subZone = "Zaetar's Grave" }, "mara_falls" },
    -- Capital City Districts (Horde & Alliance)
    { { zone = "Orgrimmar", subZone = "Valley of Strength" }, "org_strength" },
    { { zone = "Orgrimmar", subZone = "The Drag" }, nil }, -- not the Valley of Strength (audit R4, P0-2)
    { { zone = "Orgrimmar", subZone = "Valley of Honor" }, "org_honor" },
    { { zone = "Orgrimmar", subZone = "Cleft of Shadow" }, "org_cleft" },
    { { zone = "Orgrimmar", subZone = "Valley of Spirits" }, "org_spirits" },
    { { zone = "Orgrimmar", subZone = "Valley of Wisdom" }, "org_wisdom" },
    { { zone = "Undercity", subZone = "The Apothecarium" }, "uc_apothecarium" },
    { { zone = "Undercity", subZone = "Magic Quarter" }, "uc_magic" },
    { { zone = "Undercity", subZone = "War Quarter" }, "uc_war" },
    { { zone = "Undercity", subZone = "Royal Quarter" }, "uc_royal" },
    { { zone = "Undercity", subZone = "Trade Quarter" }, "uc_trade" },
    { { zone = "Undercity", subZone = "Rogues' Quarter" }, "uc_rogues" },
    { { zone = "Thunder Bluff", subZone = "Spirit Rise" }, "tb_spirit" },
    { { zone = "Thunder Bluff", subZone = "Elder Rise" }, "tb_elder" },
    { { zone = "Thunder Bluff", subZone = "Hunter Rise" }, "tb_hunter" },
    { { zone = "Thunder Bluff", subZone = "High Rise" }, "tb_rises" },
    -- L-9: a stale minimap name never pulls another zone's lines in (zone must agree with the key's parent)
    { { zone = "Thunder Bluff", subZone = "", minimapZone = "Slaughter Square" }, nil },
    { { zone = "Thunder Bluff", subZone = "Slaughter Square" }, nil },
    { { zone = "Stratholme", subZone = "Slaughter Square" }, "strat_slaughter" },
    { { zone = "Stormwind City", subZone = "Mage Quarter" }, "sw_mage" },
    { { zone = "Stormwind City", subZone = "Cathedral Square" }, "sw_cathedral" },
    { { zone = "Stormwind City", subZone = "Old Town" }, "sw_oldtown" },
    { { zone = "Stormwind City", subZone = "Dwarven District" }, "sw_dwarven" },
    { { zone = "Stormwind City", subZone = "Trade District" }, "sw_trade" },
    { { zone = "Stormwind City", subZone = "The Park" }, "sw_park" },
    { { zone = "Stormwind City", subZone = "Stormwind Keep" }, "sw_keep" },
    { { zone = "Stormwind City", subZone = "Stormwind Harbor" }, "sw_harbor" },
    { { zone = "Stormwind City", subZone = "" }, "sw_districts" },
    { { zone = "Ironforge", subZone = "The Great Forge" }, "if_forge" },
    { { zone = "Ironforge", subZone = "Hall of Explorers" }, "if_explorers" },
    { { zone = "Ironforge", subZone = "Mystic Ward" }, "if_mystic" },
    { { zone = "Ironforge", subZone = "Tinker Town" }, "if_tinker" },
    { { zone = "Ironforge", subZone = "Hall of Arms" }, "if_arms" },
    { { zone = "Ironforge", subZone = "The Commons" }, "if_commons" },
    { { zone = "Darnassus", subZone = "Temple of the Moon" }, "darn_temple" },
    { { zone = "Darnassus", subZone = "Cenarion Enclave" }, "darn_enclave" },
    { { zone = "Darnassus", subZone = "Craftsmen's Terrace" }, "darn_craft" },
    { { zone = "Darnassus", subZone = "Warrior's Terrace" }, "darn_warrior" },
    { { zone = "Moonglade", subZone = "Nighthaven" }, "moonglade_nighthaven" },
    { { zone = "Azshara", subZone = "Valormok" }, "azshara_valormok" },
    { { zone = "Dustwallow Marsh", subZone = "Brackenwall Village" }, "dustwallow_brackenwall" },
    -- minimapZone fallback when subZone is empty
    { { zone = "Blackrock Depths", subZone = "", minimapZone = "The Grim Guzzler" }, "brd_guzzler" },
    { { zone = "Blackrock Spire", subZone = nil, minimapZone = "The Rookery" }, "ubrs_rookery" },
    -- Plain string input
    { "The Grim Guzzler", "brd_guzzler" },
    -- Disambiguation & negative cases (must return nil!)
    { { zone = "Stratholme", subZone = "" }, nil },
    { { zone = "Molten Core", subZone = "" }, nil },
    { { zone = "Eastern Plaguelands", subZone = "Plaguewood" }, nil },
    { { zone = "Eastern Plaguelands", subZone = "Crown Guard Tower" }, nil },
    { { zone = "The Barrens", subZone = "Lushwater Oasis" }, nil },
    { { zone = "Hillsbrad Foothills", subZone = "Durnholde Keep" }, nil },
    { { zone = "Tanaris", subZone = "Noonshade Ruins" }, nil },
    { { zone = "Stranglethorn Vale", subZone = "Kurzen's Compound" }, nil },
    { { zone = "Duskwood", subZone = "Manor Mistmantle" }, nil },
    { { zone = "", subZone = "" }, nil },
    { nil, nil },
  }
  for i, tc in ipairs(cases) do
    local got = SZ.classify(tc[1])
    local desc = type(tc[1]) == "table" and (tostring(tc[1].zone) .. " / " .. tostring(tc[1].subZone or tc[1].minimapZone)) or tostring(tc[1])
    check(got == tc[2], "SZ.classify #" .. i .. " (" .. desc .. "): expected " .. tostring(tc[2]) .. ", got " .. tostring(got))
  end

  -- SZ.subZoneName returns clean proper name only when distinct from zone
  check(SZ.subZoneName({ zone = "The Barrens", subZone = "The Crossroads" }) == "The Crossroads", "SZ.subZoneName Crossroads")
  check(SZ.subZoneName({ zone = "Eastern Plaguelands", subZone = "Light's Hope Chapel" }) == "Light's Hope Chapel", "SZ.subZoneName Light's Hope")
  check(SZ.subZoneName({ zone = "Hillsbrad Foothills", subZone = "", minimapZone = "Tarren Mill" }) == "Tarren Mill", "SZ.subZoneName minimapZone fallback")
  check(SZ.subZoneName({ zone = "Orgrimmar", subZone = "Orgrimmar" }) == nil, "SZ.subZoneName nil when subZone == zone")
  check(SZ.subZoneName({ zone = "Orgrimmar", subZone = "orgrimmar" }) == nil, "SZ.subZoneName case-insensitive equality")
  check(SZ.subZoneName({ zone = "Elwynn Forest", subZone = "" }) == nil, "SZ.subZoneName nil when empty")
  check(SZ.subZoneName(nil) == nil, "SZ.subZoneName(nil) -> nil")
end

-- ================================================================ PART 3 ==
-- {subzone} & {Subzone} token expansion & post-accent preservation
do
  local shaped = V.make("Good to see the road clear through {subzone}, {pal}!", "troll", "thick", "Troll")
  check(shaped:find("{subzone}", 1, true) ~= nil, "V.make preserves {subzone} token for post-accent substitution: " .. shaped)
  local expanded = R.withTarget(shaped, nil, nil, { zone = "The Barrens", subZone = "The Crossroads", inInstance = false })
  check(expanded:find("The Crossroads", 1, true) ~= nil, "proper place name 'The Crossroads' not mangled by Troll accent: " .. expanded)
  check(not expanded:find("da Crossroads", 1, true) and not expanded:find("[{}]"), "no accent mangling or raw braces: " .. expanded)

  local cap = R.withTarget("{Subzone} keeps us sharp!", nil, nil, { zone = "", subZone = "", inInstance = true })
  check(not cap:find("[{}]") and cap:sub(1, 1) == "T", "{Subzone} empty instance fallback capitalized cleanly: " .. cap)
  local outFb = R.withTarget("Standing in {subzone} right now.", nil, nil, { zone = "", subZone = "", inInstance = false })
  check(not outFb:find("[{}]") and outFb:find("this place", 1, true), "empty outdoor {subzone} fallback: " .. outFb)
  local nilFb = R.withTarget("Here at {subzone}.", nil, nil, nil)
  check(not nilFb:find("[{}]"), "nil zoneInfo {subzone} fallback leaks zero braces: " .. nilFb)
end

-- ================================================================ PART 4 ==
-- Exhaustive audit of ALL 35 sub-zones x 4 groups x 7 voices + SZ.GENERIC_SUBZONE
do
  local REQUIRED_SUBZONES = {
    "strat_live", "strat_ud", "strat_slaughter",
    "scholo_reliquary", "scholo_study",
    "sm_graveyard", "sm_library", "sm_armory", "sm_cathedral",
    "brd_guzzler", "brd_arena", "brd_lyceum",
    "ubrs_rookery", "ubrs_stadium",
    "dm_east", "dm_west", "dm_north",
    "naxx_arachnid", "naxx_plague", "naxx_military", "naxx_construct", "naxx_frostwyrm",
    "mc_depths", "bwl_labs", "zg_altar", "dm_cove", "mara_falls",
    "org_strength", "org_cleft", "org_spirits", "uc_apothecarium", "tb_rises",
    "sw_districts", "sw_trade", "sw_cathedral", "sw_mage", "sw_oldtown", "sw_dwarven", "sw_park", "sw_keep", "sw_harbor", "if_forge", "darn_temple",
  }
  local TWO_PER_VOICE = {
    strat_live = true, strat_ud = true, strat_slaughter = true,
  }
  local INSTANCE_SUBZONES = {
    strat_live = true, strat_ud = true, strat_slaughter = true,
    scholo_reliquary = true, scholo_study = true,
    sm_graveyard = true, sm_library = true, sm_armory = true, sm_cathedral = true,
    brd_guzzler = true, brd_arena = true, brd_lyceum = true,
    ubrs_rookery = true, ubrs_stadium = true,
    dm_east = true, dm_west = true, dm_north = true,
    naxx_arachnid = true, naxx_plague = true, naxx_military = true, naxx_construct = true, naxx_frostwyrm = true,
    mc_depths = true, bwl_labs = true, zg_altar = true, dm_cove = true, mara_falls = true,
  }
  local GROUPS = { "social", "cheer", "ease", "battle" }
  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }

  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }

  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  VALID_TOKENS.spec = true
  VALID_TOKENS.school = true
  VALID_TOKENS.zone = true
  VALID_TOKENS.subzone = true

  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
  local QUOTE = '"'
  local TARGET12 = "Kargathblade"
  local SUBZONE28 = "Altar of the Blood God Grand" -- exact 28-char {subzone}
  check(#SUBZONE28 == 28, "28-char {subzone} stress string")

  -- Collect all existing lines across V.LINES, RL, CL, EL, ZL for global uniqueness
  local existingGlobal = {}
  for vKey, sits in pairs(V.LINES or {}) do
    for sKey, list in pairs(sits) do
      if type(list) == "table" then
        for _, e in ipairs(list) do
          if type(e) == "table" and type(e[2]) == "string" then
            existingGlobal[e[2]] = "V.LINES." .. vKey .. "." .. sKey
          end
        end
      end
    end
  end
  for scope, sits in pairs(RL and RL.RACE_LINES or {}) do
    for sKey, races in pairs(sits) do
      if type(races) == "table" then
        for rKey, voices in pairs(races) do
          if type(voices) == "table" then
            for vKey, list in pairs(voices) do
              if type(list) == "table" then
                for _, e in ipairs(list) do
                  if type(e) == "table" and type(e[2]) == "string" then
                    existingGlobal[e[2]] = "RL." .. scope .. "." .. sKey .. "." .. rKey .. "." .. vKey
                  end
                end
              end
            end
          end
        end
      end
    end
  end
  if CL then
    for tier, byKind in pairs(CL.LEVEL_LINES or {}) do
      for kind, byVoice in pairs(byKind) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.LEVEL." .. tier .. "." .. kind .. "." .. voice end
        end
      end
    end
    for kind, byVoice in pairs(CL.VENDOR_LINES or {}) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.VENDOR." .. kind .. "." .. voice end
      end
    end
    for bucket, byKind in pairs(CL.TITLE_LINES or {}) do
      for kind, byVoice in pairs(byKind) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.TITLE." .. bucket .. "." .. kind .. "." .. voice end
        end
      end
    end
  end
  if EL then
    for bKey, byVoice in pairs(EL.BOSSES or {}) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do existingGlobal[e[2]] = "EL.BOSS." .. bKey .. "." .. voice end
      end
    end
  end
  if ZL then
    for zKey, byGroup in pairs(ZL.LINES or {}) do
      for grp, byVoice in pairs(byGroup) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "ZL." .. zKey .. "." .. grp .. "." .. voice end
        end
      end
    end
  end

  local seenSZ = {}
  local totalLines = 0
  local genericLines = 0

  local function auditEntry(loc, e, forbidOutdoor, requireSubzoneToken)
    local kind, text, anim = e[1], e[2], e[3]
    check(kind == "say" or kind == "emote", loc .. ": kind must be say or emote")
    check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
    check(not seenSZ[text], loc .. ": duplicate line (also in " .. tostring(seenSZ[text]) .. "): " .. text)
    check(not existingGlobal[text], loc .. ": collides with existing line (" .. tostring(existingGlobal[text]) .. "): " .. text)
    seenSZ[text] = loc

    if requireSubzoneToken then
      check(text:find("{subzone}", 1, true) ~= nil or text:find("{Subzone}", 1, true) ~= nil,
        loc .. ": generic landmark line must include {subzone}: " .. text)
    end
    if forbidOutdoor then
      check(R.isOutdoorLine(text) == false, loc .. ": instance/generic line must not trigger R.isOutdoorLine: " .. text)
    end
    for b = 1, #text do
      local code = string.byte(text, b)
      check(code >= 32 and code <= 126, loc .. ": pure 7-bit printable ASCII only (byte " .. code .. "): " .. text)
    end
    for tok in text:gmatch("{(%a+)}") do
      check(VALID_TOKENS[tok:lower()], loc .. ": unknown token {" .. tok .. "}: " .. text)
    end
    local padded = " " .. text .. " "
    for _, pat in ipairs(GENDERED) do
      check(not padded:find("[^%a']" .. pat .. "[^%a']"), loc .. ": gender-neutral violation (" .. pat .. "): " .. text)
    end
    if kind == "emote" then
      check(text:match("^%l"), loc .. ": emote starts lowercase: " .. text)
      local q = select(2, text:gsub(QUOTE, ""))
      check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), loc .. ": valid emote quotes: " .. text)
    end
    if anim ~= nil then
      check(type(anim) == "string" and anim == anim:upper(), loc .. ": uppercase anim: " .. tostring(anim))
      check(not BAD_ANIM[anim], loc .. ": banned TALK_ANIMS token: " .. tostring(anim))
      check(ANIM_OK[anim], loc .. ": anim must be in R.ANIMS: " .. tostring(anim))
    end

    for _, race in ipairs(RACES) do
      for _, strength in ipairs({ "light", "thick" }) do
        local shaped = V.make(text, race, strength, "Human")
        local expanded = R.withTarget(shaped, TARGET12, nil, { zone = "Eastern Plaguelands", subZone = SUBZONE28, inInstance = forbidOutdoor })
        check(not expanded:find("[{}]"), loc .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. expanded)
        for b = 1, #expanded do
          local code = string.byte(expanded, b)
          check(code >= 32 and code <= 126, loc .. " (" .. race .. "/" .. strength .. "): ASCII after shaping: " .. expanded)
        end
        check(#expanded <= R.LIMIT, loc .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #expanded .. "): " .. expanded)
        local lineObj = { kind = kind, text = expanded, anim = anim }
        check(R.problem(lineObj) == nil, loc .. " (" .. race .. "/" .. strength .. "): R.problem failed: " .. tostring(R.problem(lineObj)))
        for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
          local outTalk = R.outgoing(lineObj, chatType, false, false)
          check(#outTalk == 1 and #outTalk[1].text <= R.CHAT_LIMIT,
            loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): talk strictly 1 msg <= 255B")
          local outCast = R.outgoing(lineObj, chatType, false, true)
          check(#outCast == 1 and #outCast[1].text <= R.CHAT_LIMIT,
            loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): cast strictly 1 msg <= 255B")
        end
      end
    end
  end

  for _, szKey in ipairs(REQUIRED_SUBZONES) do
    local byGroup = SZ.LINES[szKey]
    check(type(byGroup) == "table", "SZ.LINES." .. szKey .. " exists")
    local minN = TWO_PER_VOICE[szKey] and 2 or 1
    for _, grp in ipairs(GROUPS) do
      local byVoice = byGroup[grp]
      check(type(byVoice) == "table", "SZ.LINES." .. szKey .. "." .. grp .. " exists")
      for _, vKey in ipairs(VOICES) do
        local list = byVoice[vKey]
        local where = "SZ." .. szKey .. "." .. grp .. "." .. vKey
        check(type(list) == "table" and #list >= minN,
          where .. ": need >= " .. minN .. " lines, got " .. tostring(type(list) == "table" and #list or nil))
        for i, e in ipairs(list) do
          totalLines = totalLines + 1
          auditEntry(where .. "[" .. i .. "]", e, INSTANCE_SUBZONES[szKey] == true, false)
        end
      end
    end
  end

  for _, grp in ipairs(GROUPS) do
    local byVoice = SZ.GENERIC_SUBZONE[grp]
    check(type(byVoice) == "table", "SZ.GENERIC_SUBZONE." .. grp .. " exists")
    for _, vKey in ipairs(VOICES) do
      local list = byVoice[vKey]
      local where = "SZ.GENERIC." .. grp .. "." .. vKey
      check(type(list) == "table" and #list >= 2,
        where .. ": need >= 2 generic {subzone} lines, got " .. tostring(type(list) == "table" and #list or nil))
      for i, e in ipairs(list) do
        genericLines = genericLines + 1
        totalLines = totalLines + 1
        auditEntry(where .. "[" .. i .. "]", e, true, true)
      end
    end
  end

  check(genericLines >= 56, "at least 56 generic {subzone} lines, got " .. genericLines)
  check(totalLines >= 1100, "at least 1100 unique sub-zone & wing flair lines, got " .. totalLines)
end

-- ================================================================ PART 5 ==
-- V.subZoneLines & V.genericSubZoneLines shaping & voice fallback
do
  local who = R.who({ voice = "mystic", race = "troll", strength = "thick", class = "MAGE" })
  local rook = V.subZoneLines(who, "ubrs_rookery", "battle")
  check(#rook >= 1, "V.subZoneLines returns lines for ubrs_rookery battle")
  local fb = V.subZoneLines({ voice = "nonexistent", race = "plain", strength = "light" }, "brd_guzzler", "social")
  check(#fb >= 1, "V.subZoneLines falls back cleanly to default voice")
  check(#V.subZoneLines(who, "no_such_wing", "battle") == 0, "V.subZoneLines returns {} for unknown subKey")
  check(#V.subZoneLines(who, "brd_guzzler", "bad_group") == 0, "V.subZoneLines returns {} for unknown group")

  local gen = V.genericSubZoneLines(who, "social")
  check(#gen >= 2, "V.genericSubZoneLines returns >= 2 lines")
  check(gen[1].text:find("{subzone}", 1, true) ~= nil or gen[1].text:find("{Subzone}", 1, true) ~= nil,
    "V.genericSubZoneLines keeps {subzone} token intact before R.withTarget")
  check(#V.genericSubZoneLines(who, "bad_group") == 0, "V.genericSubZoneLines returns {} for unknown group")
end

-- ================================================================ PART 6 ==
-- End-to-end in-game integration: Strat Live vs Slaughter, UBRS Rookery untargeted lore,
-- Grim Guzzler minimapZone fallback, unlisted landmark {subzone}, shuffle bags, <= 1 send
do
  local origReal = Z.env.GetRealZoneText
  local origZone = Z.env.GetZoneText
  local origSub = Z.env.GetSubZoneText
  local origMini = Z.env.GetMinimapZoneText

  -- 1. Stratholme Live (Crusaders' Square) vs Slaughter Square produce distinct sub-zone lines
  rp.setVoice("honorable")
  Z.env.GetRealZoneText = function() return "Stratholme" end
  Z.env.GetZoneText = function() return "Stratholme" end
  Z.env.GetSubZoneText = function() return "Crusaders' Square" end
  Z.env.GetMinimapZoneText = function() return "Crusaders' Square" end
  Z.inInstance, Z.instanceType, Z.resting = true, "party", false

  local liveInfo = rp.locationInfo()
  check(liveInfo.key == "stratholme" and liveInfo.subKey == "strat_live" and liveInfo.minimapZone == "Crusaders' Square",
    "rp.locationInfo classifies Crusaders' Square -> strat_live")

  local whoH = rp.who()
  local livePool = {}
  for _, l in ipairs(V.subZoneLines(whoH, "strat_live", "battle")) do
    livePool[l.text] = true
    local _, speech = R.split(l)
    if speech then livePool[speech] = true end
  end
  local liveHits = 0
  for i = 1, 100 do
    local before = #(Z.said or {})
    check(slash(Z, "/rp onward"), "Strat Live /rp onward #" .. i .. " succeeds")
    local out = sent(Z, before)
    check(#out == 1, "1 SendChatMessage per RP click, got " .. #out)
    check(not R.isOutdoorLine(out[1]), "zero outdoor leaks in Strat Live: " .. out[1])
    local body = out[#out]:gsub("^%u+:%s*", "")
    if livePool[body] then liveHits = liveHits + 1 end
  end
  check(liveHits >= 35 and liveHits <= 75,
    "Strat Live bespoke sub-zone blend rate in ~55% band (35..75/100), got " .. liveHits .. "/100")
  local db = Z.env.FantasyForceDB
  check(type(db.rpLines.bags[R.setKey(whoH)]["@subzone:strat_live:battle"]) == "table",
    "uses dedicated @subzone:strat_live:battle shuffle bag")

  -- 2. Shuffle-bag cycling on strat_slaughter battle (2 lines -> visits both, zero back-to-back repeats)
  Z.env.GetSubZoneText = function() return "Slaughter Square" end
  Z.env.GetMinimapZoneText = function() return "Slaughter Square" end
  local slInfo = rp.locationInfo()
  check(slInfo.subKey == "strat_slaughter", "Slaughter Square -> strat_slaughter")
  local dbBag, onwardSit = {}, R.find(rp.all(), "onward")
  local seenSl, lastSl = {}, nil
  local lowRng = function() return 0.1 end
  for i = 1, 4 do
    local l = R.next(dbBag, whoH, onwardSit, lowRng, nil, nil, nil, nil, nil, nil, nil, slInfo)
    check(l ~= nil and l.text ~= lastSl, "strat_slaughter draw " .. i .. " non-nil and no back-to-back repeat")
    lastSl = l.text
    seenSl[l.text] = true
  end
  local uniqSl = 0
  for _ in pairs(seenSl) do uniqSl = uniqSl + 1 end
  check(uniqSl == 2, "strat_slaughter shuffle bag visits both lines, got " .. uniqSl)
  check(type(dbBag.rpLines.bags[R.setKey(whoH)]["@subzone:strat_slaughter:battle"]) == "table",
    "strat_slaughter uses clean @subzone:strat_slaughter:battle bag")

  -- 3. UBRS The Rookery: untargeted /rp lore fires Rookery flair; targeted boss lore still wins!
  rp.setVoice("jovial")
  Z.env.GetRealZoneText = function() return "Blackrock Spire" end
  Z.env.GetZoneText = function() return "Blackrock Spire" end
  Z.env.GetSubZoneText = function() return "The Rookery" end
  Z.env.GetMinimapZoneText = function() return "The Rookery" end
  local rookInfo = rp.locationInfo()
  check(rookInfo.subKey == "ubrs_rookery", "The Rookery -> ubrs_rookery")
  local whoJ = rp.who()
  local loreSit = R.find(rp.all(), "lore")
  local rookUnpPick = R.next({}, whoJ, loreSit, lowRng, nil, nil, nil, nil, nil, nil, nil, rookInfo)
  local rookUnpPool = Z.ns.RpMemory.placeLoreLines(whoJ, "unproven")
  local matchedUnpRook = false
  for _, l in ipairs(rookUnpPool) do
    if rookUnpPick and rookUnpPick.text == l.text then matchedUnpRook = true end
  end
  check(matchedUnpRook, "brand-new unproven character in The Rookery speaks unproven discovery lore: " .. tostring(rookUnpPick and rookUnpPick.text))
  -- Seed visits=2 in Blackrock Spire -> experienced character unlocks ubrs_rookery flair!
  Z.ns.RpMemory.db().zones.blackrock = { visits = 2, deaths = 0 }
  local rookPick = R.next({}, whoJ, loreSit, lowRng, nil, nil, nil, nil, nil, nil, nil, rookInfo)
  local rookPool = V.subZoneLines(whoJ, "ubrs_rookery", "battle")
  local matchedRook = false
  for _, l in ipairs(rookPool) do
    if rookPick and rookPick.text == l.text then matchedRook = true end
  end
  check(matchedRook, "untargeted /rp lore in The Rookery picks ubrs_rookery flair line: " .. tostring(rookPick and rookPick.text))

  -- Targeted boss lore (General Drakkisath) still beats sub-zone flair!
  local drakEnemy = { name = "General Drakkisath", creatureType = "Dragonkin", classification = "worldboss", level = -1, isSkull = true }
  Z.ns.RpMemory.recordBossKill("General Drakkisath", now, "encounter")
  local bossPick = R.next({}, whoJ, loreSit, function() return 0.9 end, "General Drakkisath", nil, nil, nil, nil, nil, drakEnemy, rookInfo)
  local drakPool = V.enemyLoreLines(whoJ, "boss:drakkisath")
  local matchedDrak = false
  for _, l in ipairs(drakPool) do
    if bossPick and bossPick.text == l.text then matchedDrak = true end
  end
  check(matchedDrak, "targeted boss lore beats sub-zone flair: " .. tostring(bossPick and bossPick.text))

  -- 4. BRD The Grim Guzzler via GetMinimapZoneText fallback (when GetSubZoneText is empty)
  Z.env.GetRealZoneText = function() return "Blackrock Depths" end
  Z.env.GetZoneText = function() return "Blackrock Depths" end
  Z.env.GetSubZoneText = function() return "" end
  Z.env.GetMinimapZoneText = function() return "The Grim Guzzler" end
  local guzInfo = rp.locationInfo()
  check(guzInfo.subZone == nil and guzInfo.minimapZone == "The Grim Guzzler" and guzInfo.subKey == "brd_guzzler",
    "GetMinimapZoneText fallback classifies The Grim Guzzler -> brd_guzzler")

  -- 5. Unlisted landmark: Eastern Plaguelands / Crown Guard Tower -> ~25% {subzone} flair with intact proper name
  Z.env.GetRealZoneText = function() return "Eastern Plaguelands" end
  Z.env.GetZoneText = function() return "Eastern Plaguelands" end
  Z.env.GetSubZoneText = function() return "Crown Guard Tower" end
  Z.env.GetMinimapZoneText = function() return "Crown Guard Tower" end
  Z.inInstance, Z.instanceType, Z.resting = false, "none", false
  local lhInfo = rp.locationInfo()
  check(lhInfo.key == "haunted" and lhInfo.subKey == nil and SZ.subZoneName(lhInfo) == "Crown Guard Tower",
    "Crown Guard Tower unlisted -> subKey=nil, subZoneName='Crown Guard Tower'")

  local lhHits = 0
  for i = 1, 100 do
    local before = #(Z.said or {})
    check(slash(Z, "/rp hello"), "Light's Hope /rp hello #" .. i .. " succeeds")
    local out = sent(Z, before)
    check(#out == 1, "1 message in Light's Hope")
    check(not out[1]:find("[{}]"), "zero raw braces in Light's Hope: " .. out[1])
    if table.concat(out, " "):find("Crown Guard Tower", 1, true) then lhHits = lhHits + 1 end
  end
  check(lhHits >= 10 and lhHits <= 45,
    "unlisted landmark {subzone} hit rate in ~25% band (10..45/100), got " .. lhHits .. "/100")

  -- 6. Unclassified zone + unlisted landmark: Eversong Woods / Moonbrook (no broad zoneKey!)
  -- (Westfall now has its own "westfall" key, so use a zone with no key.)
  Z.env.GetRealZoneText = function() return "Eversong Woods" end
  Z.env.GetZoneText = function() return "Eversong Woods" end
  Z.env.GetSubZoneText = function() return "Moonbrook" end
  Z.env.GetMinimapZoneText = function() return "Moonbrook" end
  local nvInfo = rp.locationInfo()
  check(nvInfo.key == nil and nvInfo.subKey == nil and SZ.subZoneName(nvInfo) == "Moonbrook",
    "Moonbrook has nil key, nil subKey, clean subZoneName")
  local nvPick = R.next({}, whoJ, R.find(rp.all(), "hello"), lowRng, nil, nil, nil, nil, nil, nil, nil, nvInfo)
  check(nvPick and (nvPick.text:find("{subzone}", 1, true) or nvPick.text:find("{Subzone}", 1, true)),
    "unclassified zone landmark uses {subzone} generic pool on low roll")
  local nvExp = R.withTarget(nvPick.text, nil, nil, nvInfo)
  check(nvExp:find("Moonbrook", 1, true) and not nvExp:find("[{}]"),
    "Moonbrook expanded cleanly without accent mangling: " .. nvExp)

  -- 7. Priority: cross-race banter still takes priority over sub-zone flair when targeting a player
  local helloSit = R.find(rp.all(), "hello")
  local dbPrio = {}
  local bPick = R.next(dbPrio, whoH, helloSit, lowRng, "Grom", "orc", nil, nil, nil, nil, nil, liveInfo)
  check(bPick ~= nil and type(dbPrio.rpLines.bags[R.setKey(whoH)]["hello@banter:orc"]) == "table",
    "cross-race banter beats sub-zone flair")
  check(dbPrio.rpLines.bags[R.setKey(whoH)]["@subzone:strat_live:social"] == nil,
    "sub-zone bag untouched when banter won")

  Z.env.GetRealZoneText = origReal
  Z.env.GetZoneText = origZone
  Z.env.GetSubZoneText = origSub
  Z.env.GetMinimapZoneText = origMini
  Z.inInstance, Z.instanceType, Z.resting = false, "none", false
end

-- ================================================================ PART 7 ==
-- Secret-value resilience on GetMinimapZoneText & all location APIs + zero taint
do
  local sec = { __secret = true }
  local prevSecret = Z.env.issecretvalue
  local origReal = Z.env.GetRealZoneText
  local origZone = Z.env.GetZoneText
  local origSub = Z.env.GetSubZoneText
  local origMini = Z.env.GetMinimapZoneText
  local origInst = Z.env.IsInInstance
  local origRest = Z.env.IsResting

  Z.env.issecretvalue = function(v) return v == sec end
  Z.env.GetRealZoneText = function() return sec end
  Z.env.GetZoneText = function() return sec end
  Z.env.GetSubZoneText = function() return sec end
  Z.env.GetMinimapZoneText = function() return sec end
  Z.env.IsInInstance = function() return sec, sec end
  Z.env.IsResting = function() return sec end

  local sInfo = rp.locationInfo()
  check(sInfo.zone == nil and sInfo.subZone == nil and sInfo.minimapZone == nil and sInfo.subKey == nil and sInfo.key == nil,
    "all secret location APIs (including GetMinimapZoneText) degrade safely")

  -- Secret GetSubZoneText falls back cleanly to clean GetMinimapZoneText
  Z.env.GetZoneText = function() return "Blackrock Depths" end
  Z.env.GetSubZoneText = function() return sec end
  Z.env.GetMinimapZoneText = function() return "The Grim Guzzler" end
  Z.env.IsInInstance = function() return true, "party" end
  local fb = rp.locationInfo()
  check(fb.subZone == nil and fb.minimapZone == "The Grim Guzzler" and fb.subKey == "brd_guzzler",
    "secret GetSubZoneText falls back cleanly to GetMinimapZoneText")

  -- Throwing GetMinimapZoneText guarded by pcall
  Z.env.GetMinimapZoneText = function() error("boom") end
  local errInfo = rp.locationInfo()
  check(errInfo.minimapZone == nil and errInfo.subKey == nil, "throwing GetMinimapZoneText guarded safely")

  Z.env.issecretvalue = prevSecret
  Z.env.GetRealZoneText = origReal
  Z.env.GetZoneText = origZone
  Z.env.GetSubZoneText = origSub
  Z.env.GetMinimapZoneText = origMini
  Z.env.IsInInstance = origInst
  Z.env.IsResting = origRest
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(type(Z.env.UISpecialFrames) ~= "table" or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames")
