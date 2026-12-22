-- FantasyForce Earned-Knowledge Lore Gating + Race Homelands & Alien-Place Wonder Reactions (Build 45 Workstream L).
-- Covers RpRaceWorldLore.lua, RpMemory.lua (map exploration, expanded folk lore, unproven vs earned boss blend),
-- and RpLines.lua (untargeted /rp lore alien-wonder + homeland + subzone gating). Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798000000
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
  local opts = {
    name = name,
    class = class or "MAGE",
    race = race or { "Troll", "Troll" },
    faction = "Horde",
    guild = "Fantasy Force",
    level = 60,
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(5)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function sent(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg end
  return out
end

local function poolLookup(lines, R, targetName, zoneInfo, ctxInfo)
  local set = {}
  for _, l in ipairs(lines or {}) do
    local expanded = R.withTarget(l.text, targetName, nil, zoneInfo, ctxInfo)
    set[expanded] = true
    local _, speech = R.split({ kind = l.kind, text = expanded, anim = l.anim })
    if speech then set[speech] = true end
  end
  return set
end

local function matchesPool(outList, lookup)
  for _, lineOut in ipairs(outList) do
    local body = lineOut:gsub("^%u+:%s*", "")
    if lookup[body] then return true end
  end
  return false
end

local Z = mk("Zuljin Worldwalker", "MAGE", { "Troll", "Troll" })
local V = Z.ns.RpVoices
local R = Z.ns.RpLines
local RL = Z.ns.RpRaceLines
local CL = Z.ns.RpContextLines
local EL = Z.ns.RpEnemyLore
local ZL = Z.ns.RpZoneLines
local SZ = Z.ns.RpSubZoneLines
local M = Z.ns.RpMemory
local CS = Z.ns.RpContextSignals
local RWL = Z.ns.RpRaceWorldLore
local rp = Z.ns.rp

-- ================================================================ PART 1 ==
-- Module exports & FantasyForce.toc relative load order
do
  check(type(RWL) == "table", "RpRaceWorldLore.lua loads and exports ns.RpRaceWorldLore")
  check(type(RWL.raceKey) == "function", "RWL.raceKey exported")
  check(type(RWL.isHomeland) == "function", "RWL.isHomeland exported")
  check(type(RWL.alienKey) == "function", "RWL.alienKey exported")
  check(type(RWL.linesFor) == "function", "RWL.linesFor exported")
  check(type(RWL.HOMELANDS) == "table", "RWL.HOMELANDS exported")
  check(type(RWL.ALIEN_MATCH) == "table", "RWL.ALIEN_MATCH exported")
  check(type(RWL.LINES) == "table", "RWL.LINES exported")
  check(type(RWL.PAIRS) == "table" and #RWL.PAIRS == 14, "RWL.PAIRS lists all 14 iconic race-place pairs")
  check(type(M.isZoneExplored) == "function", "M.isZoneExplored exported")
  check(type(M.FOLK_LORE_BY_RACE) == "table", "M.FOLK_LORE_BY_RACE exported")
  check(type(M.BOSS_EXPERIENCED_MEMORY_CHANCE) == "number", "M.BOSS_EXPERIENCED_MEMORY_CHANCE exported")

  -- Relative load order in FantasyForce.toc: RpMemory.lua < RpRaceWorldLore.lua < RpLines.lua
  local memIdx, rwlIdx, rlIdx
  for i, f in ipairs(ADDON_FILES) do
    if f == "RpMemory.lua" then memIdx = i
    elseif f == "RpRaceWorldLore.lua" then rwlIdx = i
    elseif f == "RpLines.lua" then rlIdx = i end
  end
  check(memIdx and rwlIdx and rlIdx and rwlIdx > memIdx and rwlIdx < rlIdx,
    "FantasyForce.toc relative load order: RpRaceWorldLore.lua after RpMemory.lua and before RpLines.lua (mem="
    .. tostring(memIdx) .. ", rwl=" .. tostring(rwlIdx) .. ", rl=" .. tostring(rlIdx) .. ")")
end

-- ================================================================ PART 2 ==
-- Race normalization (RWL.raceKey) across all 9 playable races + plain-race raceName fallback
do
  local cases = {
    { { race = "troll", raceName = "Troll" }, "troll" },
    { { race = "orc", raceName = "Orc" }, "orc" },
    { { race = "tauren", raceName = "Tauren" }, "tauren" },
    { { race = "undead", raceName = "Undead" }, "undead" },
    { { race = "Scourge", raceName = "Undead" }, "undead" },
    { { race = "plain", raceName = "Forsaken" }, "undead" },
    { { race = "plain", raceName = "Human" }, "human" },
    { { race = "plain", raceName = "Dwarf" }, "dwarf" },
    { { race = "plain", raceName = "Gnome" }, "gnome" },
    { { race = "plain", raceName = "Night Elf" }, "nightelf" },
    { { race = "NightElf" }, "nightelf" },
    { { race = "skyborne", raceName = "Skyborne" }, "skyborne" },
    { { race = "plain", raceName = "Skyborne" }, "skyborne" },
    { "Night Elf", "nightelf" },
    { "Scourge", "undead" },
    { "Skyborne", "skyborne" },
  }
  for _, c in ipairs(cases) do
    local got = RWL.raceKey(c[1])
    check(got == c[2], "RWL.raceKey expected " .. tostring(c[2]) .. ", got " .. tostring(got))
  end
  check(RWL.raceKey({ race = "plain" }) == nil, "plain without raceName resolves to nil")
  -- nil falls back to live UnitRace("player") on Z (Troll)
  check(RWL.raceKey(nil) == "troll", "RWL.raceKey(nil) reads UnitRace('player') -> troll")
end

-- ================================================================ PART 3 ==
-- Race Homelands (RWL.isHomeland) across all 9 races + visit #1 blooded tier
do
  local homeTests = {
    { { race = "troll" }, "Durotar", true },
    { { race = "troll" }, "Stranglethorn Vale", true },
    { { race = "troll" }, "Zul'Gurub", true },
    { { race = "troll" }, "Zul'Farrak", true },
    { { race = "troll" }, "Sunken Temple", true },
    { { race = "troll" }, "The Drowned City", true },
    { { race = "troll" }, "Mount Hyjal", false },
    { { race = "orc" }, "Orgrimmar", true },
    { { race = "orc" }, "Blackrock Spire", true },
    { { race = "orc" }, "Blasted Lands", true },
    { { race = "orc" }, "Swamp of Sorrows", true },
    { { race = "orc" }, "Darnassus", false },
    { { race = "tauren" }, "Mulgore", true },
    { { race = "tauren" }, "Thunder Bluff", true },
    { { race = "tauren" }, "Thousand Needles", true },
    { { race = "tauren" }, "Undercity", false },
    { { race = "undead" }, "Tirisfal Glades", true },
    { { race = "undead" }, "Ruins of Lordaeron", true },
    { { race = "undead" }, "Eastern Plaguelands", true },
    { { race = "undead" }, "Stratholme", true },
    { { race = "undead" }, "Scholomance", true },
    { { race = "undead" }, "Scarlet Monastery", true },
    { { race = "undead" }, "Mount Hyjal", false },
    { { race = "plain", raceName = "Human" }, "Elwynn Forest", true },
    { { race = "plain", raceName = "Human" }, "Stormwind City", true },
    { { race = "plain", raceName = "Human" }, "Deadmines", true },
    { { race = "plain", raceName = "Human" }, "City of Dalaran", true },
    { { race = "plain", raceName = "Human" }, "Riverglades", true },
    { { race = "plain", raceName = "Human" }, "Orgrimmar", false },
    { { race = "plain", raceName = "Dwarf" }, "Dun Morogh", true },
    { { race = "plain", raceName = "Dwarf" }, "Ironforge", true },
    { { race = "plain", raceName = "Dwarf" }, "Blackrock Depths", true },
    { { race = "plain", raceName = "Dwarf" }, "Hall of Thanes", true },
    { { race = "plain", raceName = "Dwarf" }, "Excavation Site", true },
    { { race = "plain", raceName = "Dwarf" }, "Uldaman", true },
    { { race = "plain", raceName = "Dwarf" }, "Stranglethorn Vale", false },
    { { race = "plain", raceName = "Gnome" }, "Gnomeregan", true },
    { { race = "plain", raceName = "Gnome" }, "Shaper's Terrace", true },
    { { race = "plain", raceName = "Gnome" }, "Gadgetzan", true },
    { { race = "plain", raceName = "Gnome" }, "Stratholme", false },
    { { race = "plain", raceName = "Night Elf" }, "Teldrassil", true },
    { { race = "plain", raceName = "Night Elf" }, "Mount Hyjal", true },
    { { race = "plain", raceName = "Night Elf" }, "Hyjal Summit", true },
    { { race = "plain", raceName = "Night Elf" }, "Barrow Deeps", true },
    { { race = "plain", raceName = "Night Elf" }, "Shen'Dralas", true },
    { { race = "plain", raceName = "Night Elf" }, "Dire Maul", true },
    { { race = "plain", raceName = "Night Elf" }, "Orgrimmar", false },
    { { race = "skyborne", raceName = "Skyborne" }, "Zephras Isle", true },
    { { race = "skyborne", raceName = "Skyborne" }, "Mount Hyjal", true },
    { { race = "skyborne", raceName = "Skyborne" }, "Hyjal Summit", true },
    { { race = "skyborne", raceName = "Skyborne" }, "Thunder Bluff", true },
    { { race = "skyborne", raceName = "Skyborne" }, "Barrow Deeps", false },
  }
  for _, tc in ipairs(homeTests) do
    local got = RWL.isHomeland(tc[1], { zone = tc[2] })
    check(got == tc[3], "isHomeland(" .. tostring(RWL.raceKey(tc[1])) .. ", " .. tc[2] .. ") expected "
      .. tostring(tc[3]) .. ", got " .. tostring(got))
  end

  -- Homeland visit #1 counts as blooded (NOT unproven!) in M.zoneTier
  local C = mk("Taz Home", "SHAMAN", { "Troll", "Troll" })
  local CM = C.ns.RpMemory
  local whoT = C.ns.rp.who()
  check(CM.zoneTier("trolltemple", whoT, { zone = "Zul'Gurub", key = "trolltemple", inInstance = true }) == "blooded",
    "Troll in Zul'Gurub on visit #1 is blooded (homeland), not unproven")
  check(CM.zoneTier("mount hyjal", whoT, { zone = "Mount Hyjal", inInstance = false }) == "unproven",
    "Troll in Mount Hyjal on visit #1 is unproven")
end

-- ================================================================ PART 4 ==
-- All 12 Alien / Uncanny / Fascinating Race-x-Place Pairings (RWL.alienKey)
do
  local alienTests = {
    { { race = "troll" }, { zone = "Mount Hyjal" }, "troll_hyjal" },
    { { race = "troll" }, { zone = "Hyjal Summit" }, "troll_hyjal" },
    { { race = "troll" }, { zone = "Barrow Deeps", inInstance = true }, "troll_hyjal" },
    { { race = "troll" }, { zone = "Darnassus" }, "troll_hyjal" },
    { { race = "troll" }, { zone = "Teldrassil" }, "troll_hyjal" },
    { { race = "troll" }, { zone = "Shen'Dralas" }, "troll_hyjal" },
    { { race = "troll" }, { zone = "Winterspring" }, "troll_frozen" },
    { { race = "troll" }, { zone = "Dun Morogh" }, "troll_frozen" },
    { { race = "troll" }, { zone = "Alterac Mountains" }, "troll_frozen" },
    { { race = "troll" }, { zone = "Ironforge" }, "troll_frozen" },
    { { race = "troll" }, { zone = "Shaper's Terrace" }, "troll_titan" },
    { { race = "troll" }, { zone = "Uldaman", inInstance = true }, "troll_titan" },
    { { race = "troll" }, { zone = "Gnomeregan", inInstance = true }, "troll_titan" },
    { { race = "troll" }, { zone = "Zephras Isle" }, "troll_sky" },
    { { race = "troll" }, { zone = "Durotar" }, nil },
    { { race = "undead" }, { zone = "Mount Hyjal" }, "undead_sacred_green" },
    { { race = "undead" }, { zone = "Thunder Bluff" }, "undead_sacred_green" },
    { { race = "undead" }, { zone = "Mulgore" }, "undead_sacred_green" },
    { { race = "undead" }, { zone = "Darnassus" }, "undead_sacred_green" },
    { { race = "undead" }, { zone = "Teldrassil" }, "undead_sacred_green" },
    { { race = "undead" }, { zone = "Undercity" }, nil },
    { { race = "tauren" }, { zone = "Undercity" }, "tauren_underground" },
    { { race = "tauren" }, { zone = "Scholomance", inInstance = true }, "tauren_underground" },
    { { race = "tauren" }, { zone = "Stratholme", inInstance = true }, "tauren_underground" },
    { { race = "tauren" }, { zone = "Blackrock Depths", inInstance = true }, "tauren_underground" },
    { { race = "tauren" }, { zone = "Barrow Deeps", inInstance = true }, "tauren_underground" },
    { { race = "tauren" }, { zone = "Gnomeregan", inInstance = true }, "tauren_underground" },
    { { race = "tauren" }, { zone = "Ironforge" }, "tauren_underground" },
    { { race = "tauren" }, { zone = "Mulgore" }, nil },
    { { race = "orc" }, { zone = "Mount Hyjal" }, "orc_elven_arcane" },
    { { race = "orc" }, { zone = "Barrow Deeps", inInstance = true }, "orc_elven_arcane" },
    { { race = "orc" }, { zone = "City of Dalaran" }, "orc_elven_arcane" },
    { { race = "orc" }, { zone = "Shen'Dralas" }, "orc_elven_arcane" },
    { { race = "orc" }, { zone = "Zephras Isle" }, "orc_elven_arcane" },
    { { race = "orc" }, { zone = "Orgrimmar" }, nil },
    { { race = "plain", raceName = "Night Elf" }, { zone = "Orgrimmar" }, "nightelf_scorch_forge" },
    { { race = "plain", raceName = "Night Elf" }, { zone = "Durotar" }, "nightelf_scorch_forge" },
    { { race = "plain", raceName = "Night Elf" }, { zone = "Blackrock Spire", inInstance = true }, "nightelf_scorch_forge" },
    { { race = "plain", raceName = "Night Elf" }, { zone = "Searing Gorge" }, "nightelf_scorch_forge" },
    { { race = "plain", raceName = "Night Elf" }, { zone = "Burning Steppes" }, "nightelf_scorch_forge" },
    { { race = "plain", raceName = "Night Elf" }, { zone = "Tanaris" }, "nightelf_scorch_forge" },
    { { race = "plain", raceName = "Night Elf" }, { zone = "Ironforge" }, "nightelf_scorch_forge" },
    { { race = "plain", raceName = "Night Elf" }, { zone = "Ashenvale" }, nil },
    { { race = "plain", raceName = "Dwarf" }, { zone = "Stranglethorn Vale" }, "dwarf_jungle_barrows" },
    { { race = "plain", raceName = "Dwarf" }, { zone = "Un'Goro Crater" }, "dwarf_jungle_barrows" },
    { { race = "plain", raceName = "Dwarf" }, { zone = "Swamp of Sorrows" }, "dwarf_jungle_barrows" },
    { { race = "plain", raceName = "Dwarf" }, { zone = "Barrow Deeps", inInstance = true }, "dwarf_jungle_barrows" },
    { { race = "plain", raceName = "Dwarf" }, { zone = "Mount Hyjal" }, "dwarf_jungle_barrows" },
    { { race = "plain", raceName = "Dwarf" }, { zone = "The Drowned City", inInstance = true }, "dwarf_jungle_barrows" },
    { { race = "plain", raceName = "Dwarf" }, { zone = "Dun Morogh" }, nil },
    { { race = "plain", raceName = "Gnome" }, { zone = "Shaper's Terrace" }, "gnome_titan_wonder" },
    { { race = "plain", raceName = "Gnome" }, { zone = "Uldaman", inInstance = true }, "gnome_titan_wonder" },
    { { race = "plain", raceName = "Gnome" }, { zone = "Blackrock Depths", inInstance = true }, "gnome_titan_wonder" },
    { { race = "plain", raceName = "Gnome" }, { zone = "Zephras Isle" }, "gnome_titan_wonder" },
    { { race = "plain", raceName = "Human" }, { zone = "Mount Hyjal" }, "human_kalimdor_wild" },
    { { race = "plain", raceName = "Human" }, { zone = "Blackmaw Hold", inInstance = true }, "human_kalimdor_wild" },
    { { race = "plain", raceName = "Human" }, { zone = "Shaper's Terrace" }, "human_kalimdor_wild" },
    { { race = "plain", raceName = "Human" }, { zone = "Zephras Isle" }, "human_zephras" },
    { { race = "plain", raceName = "Human" }, { zone = "Orgrimmar" }, "human_kalimdor_wild" },
    { { race = "plain", raceName = "Human" }, { zone = "Thunder Bluff" }, "human_kalimdor_wild" },
    { { race = "plain", raceName = "Human" }, { zone = "Elwynn Forest" }, nil },
    { { race = "skyborne", raceName = "Skyborne" }, { zone = "Barrow Deeps", inInstance = true }, "skyborne_underground" },
    { { race = "skyborne", raceName = "Skyborne" }, { zone = "Blackrock Depths", inInstance = true }, "skyborne_underground" },
    { { race = "skyborne", raceName = "Skyborne" }, { zone = "Scholomance", inInstance = true }, "skyborne_underground" },
    { { race = "skyborne", raceName = "Skyborne" }, { zone = "Stratholme", inInstance = true }, "skyborne_underground" },
    { { race = "skyborne", raceName = "Skyborne" }, { zone = "Undercity" }, "skyborne_underground" },
    { { race = "skyborne", raceName = "Skyborne" }, { zone = "Blackmaw Hold", inInstance = true }, "skyborne_underground" },
    { { race = "skyborne", raceName = "Skyborne" }, { zone = "Ironforge" }, "skyborne_underground" },
    { { race = "skyborne", raceName = "Skyborne" }, { zone = "Dire Maul", inInstance = true }, "skyborne_eldrethalas" },
    { { race = "skyborne", raceName = "Skyborne" }, { zone = "Shen'Dralas" }, "skyborne_eldrethalas" },
    { { race = "skyborne", raceName = "Skyborne" }, { zone = "Zephras Isle" }, nil },
  }
  for _, tc in ipairs(alienTests) do
    local got = RWL.alienKey(tc[1], tc[2])
    check(got == tc[3], "alienKey(" .. tostring(RWL.raceKey(tc[1])) .. ", " .. tc[2].zone .. ") expected "
      .. tostring(tc[3]) .. ", got " .. tostring(got))
  end
end

-- ================================================================ PART 5 ==
-- Map Exploration Signal (M.isZoneExplored) -> promotes unproven zone to blooded
do
  local E = mk("Scout Explorer", "HUNTER", { "Orc", "Orc" })
  local EM = E.ns.RpMemory
  local whoO = E.ns.rp.who()
  local zWin = { zone = "Winterspring", key = "snow", inInstance = false }

  -- Fresh unexplored zone -> false -> unproven
  check(EM.isZoneExplored(zWin) == false, "unexplored zone without visits or map API returns false")
  check(EM.zoneTier("snow", whoO, zWin) == "unproven", "unexplored Winterspring starts unproven")

  -- Live C_Map + C_MapExplorationInfo returning explored area IDs -> true -> blooded!
  E.env.C_Map = {
    GetBestMapForUnit = function(u) return u == "player" and 1452 or nil end,
    GetPlayerMapPosition = function(mapID, u) return (mapID == 1452 and u == "player") and { x = 0.45, y = 0.52 } or nil end,
  }
  E.env.C_MapExplorationInfo = {
    GetExploredAreaIDsAtPosition = function(mapID, pos)
      if mapID == 1452 and type(pos) == "table" then return { 618, 2241 } end
      return nil
    end,
  }
  check(EM.isZoneExplored(zWin) == true, "C_MapExplorationInfo non-empty areaIDs -> explored=true")
  check(EM.zoneTier("snow", whoO, zWin) == "blooded", "explored Winterspring promotes to blooded")

  -- Empty explored area IDs -> false -> back to unproven
  E.env.C_MapExplorationInfo.GetExploredAreaIDsAtPosition = function() return {} end
  check(EM.isZoneExplored(zWin) == false, "empty explored areaIDs -> explored=false")
  check(EM.zoneTier("snow", whoO, zWin) == "unproven", "unexplored Winterspring returns unproven")

  -- Exploration achievement completed (Explore Winterspring = 857) -> true -> blooded!
  E.env.GetAchievementInfo = function(id)
    if id == 857 then return 857, "Explore Winterspring", 10, true end
    return nil
  end
  check(EM.isZoneExplored(zWin) == true, "completed Explore achievement promotes zone to explored=true")
  check(EM.zoneTier("snow", whoO, zWin) == "blooded", "completed Explore achievement promotes zoneTier to blooded")
  E.env.GetAchievementInfo = nil

  -- Journal visits >= 2 fallback -> true
  EM.db().zones.snow = { visits = 2, deaths = 0 }
  check(EM.isZoneExplored(zWin) == true, "visits >= 2 counts as explored")
end

-- ================================================================ PART 6 ==
-- Earned-Knowledge Boss /rp lore Gating + 50/50 Experienced Blend + Expanded WoW Forever Folk Lore
do
  local B = mk("Rookie Grunt", "WARRIOR", { "Orc", "Orc" })
  local BM, BR, BV, Brp = B.ns.RpMemory, B.ns.RpLines, B.ns.RpVoices, B.ns.rp
  local whoOrc = Brp.who()
  local loreSit = BR.find(Brp.all(), "lore")

  -- 1. Unproven Orc Warrior targeting Baron Geddon (0 kills, 0 wipes, not folk_lore, not scholar):
  --    MUST speak honest first-sight unproven lore, NEVER veteran RpEnemyLore tactics!
  local geddonEnemy = { name = "Baron Geddon", creatureType = "Elemental", classification = "worldboss", level = -1, isSkull = true }
  local selUnproven = BM.loreSelection(whoOrc, geddonEnemy, { zone = "Molten Core", key = "moltencore", inInstance = true })
  check(selUnproven ~= nil and selUnproven.tier == "unproven",
    "unproven boss returns tier='unproven' selection, got " .. tostring(selUnproven and selUnproven.tier))
  local unprovenPool = poolLookup(BM.bossLoreLines(whoOrc, "unproven"), BR, "Baron Geddon")
  local geddonSpecific = poolLookup(BV.enemyLoreLines(whoOrc, "boss:geddon"), BR, "Baron Geddon")
  for i = 1, 20 do
    local pick = BR.next({}, whoOrc, loreSit, nil, "Baron Geddon", nil, nil, nil, nil, nil, geddonEnemy, { zone = "Molten Core", inInstance = true })
    local exp = BR.withTarget(pick.text, "Baron Geddon")
    check(unprovenPool[exp], "unproven boss draw #" .. i .. " speaks honest first-sight unproven line: " .. exp)
    check(not geddonSpecific[exp], "unproven boss draw #" .. i .. " NEVER leaks veteran Baron Geddon tactics: " .. exp)
  end

  -- 2. Once Blooded (1 kill), experienced boss blends ~50% lived-experience tier lines + ~50% RpEnemyLore specific boss lore!
  BM.recordBossKill("Baron Geddon", now, "encounter")
  local lowRng = function() return 0.1 end
  local highRng = function() return 0.9 end
  local selMem = BM.loreSelection(whoOrc, geddonEnemy, nil, lowRng)
  local selSpec = BM.loreSelection(whoOrc, geddonEnemy, nil, highRng)
  check(selMem and selMem.tier == "blooded" and selMem.bagKey == "@lore:mem:blooded",
    "blooded boss with low rng picks lived-experience @lore:mem:blooded")
  check(selSpec and selSpec.tier == "blooded" and selSpec.bagKey == "@lore:boss:geddon",
    "blooded boss with high rng picks specific @lore:boss:geddon")

  local bloodedPool = poolLookup(BM.bossLoreLines(whoOrc, "blooded"), BR, "Baron Geddon")
  local memHits, specHits, dropHits = 0, 0, 0
  for i = 1, 120 do
    local pick = BR.next({}, whoOrc, loreSit, nil, "Baron Geddon", nil, nil, nil, nil, nil, geddonEnemy)
    local exp = BR.withTarget(pick.text, "Baron Geddon")
    if bloodedPool[exp] then memHits = memHits + 1
    elseif geddonSpecific[exp] then specHits = specHits + 1
    elseif B.ns.RpBossLootDB and exp:find("Baron Geddon", 1, true) then
      local isDrop = false
      for _, d in ipairs(B.ns.RpBossLootDB.usefulDrops("Baron Geddon", whoOrc)) do
        if exp:find(d.name, 1, true) then isDrop = true break end
      end
      check(isDrop, "unexpected line in experienced boss blend: " .. exp)
      dropHits = dropHits + 1
    else check(false, "unexpected line in experienced boss blend: " .. exp) end
  end
  check(memHits >= 15 and specHits >= 15 and (not B.ns.RpBossLootDB or dropHits >= 15),
    "experienced boss blend hits lived-experience, specific lore, and drop tips (mem=" .. memHits .. ", specific=" .. specHits .. ", drops=" .. dropHits .. ")")

  -- 3. Expanded WoW Forever FOLK_LORE_BY_RACE / zone ties:
  local whoNE = BR.who({ voice = "mystic", race = "plain", raceName = "Night Elf", class = "WARRIOR", strength = "light" })
  local whoTroll = BR.who({ voice = "jovial", race = "troll", raceName = "Troll", class = "WARRIOR", strength = "light" })
  local whoUD = BR.who({ voice = "grim", race = "undead", raceName = "Undead", class = "WARRIOR", strength = "light" })
  local whoDwarf = BR.who({ voice = "boisterous", race = "plain", raceName = "Dwarf", class = "WARRIOR", strength = "light" })
  local whoTauren = BR.who({ voice = "spiritual", race = "tauren", raceName = "Tauren", class = "WARRIOR", strength = "light" })

  check(BM.bossTier("custom_hyjal_lord", whoNE, { name = "Archimonde's Herald", zone = "Hyjal Summit" }) == "folk_lore",
    "Night Elf in Hyjal Summit gets folk_lore on boss")
  check(BM.bossTier("custom_barrow_warden", whoNE, { name = "Corrupted Keeper", zone = "Barrow Deeps" }) == "folk_lore",
    "Night Elf in Barrow Deeps gets folk_lore on boss")
  check(BM.bossTier("custom_drowned_loa", whoTroll, { name = "Drowned Priest", zone = "The Drowned City" }) == "folk_lore",
    "Troll in The Drowned City gets folk_lore on boss")
  check(BM.bossTier("custom_lordaeron_shade", whoUD, { name = "Lordaeron Wraith", zone = "Ruins of Lordaeron" }) == "folk_lore",
    "Undead in Ruins of Lordaeron gets folk_lore on boss")
  check(BM.bossTier("custom_thane_boss", whoDwarf, { name = "Iron Thane", zone = "Hall of Thanes" }) == "folk_lore",
    "Dwarf in Hall of Thanes gets folk_lore on boss")
  check(BM.bossTier("custom_excavation_golem", whoDwarf, { name = "Runed Colossus", zone = "Excavation Site" }) == "folk_lore",
    "Dwarf in Excavation Site gets folk_lore on boss")
  check(BM.bossTier("custom_blackmaw_chief", whoTauren, { name = "Blackmaw Ravager", zone = "Blackmaw Hold" }) == "folk_lore",
    "Tauren in Blackmaw Hold gets folk_lore on boss")
  check(BM.bossTier("custom_hyjal_lord", whoTroll, { name = "Archimonde's Herald", zone = "Hyjal Summit" }) == "unproven",
    "Troll in Hyjal Summit does NOT get Night Elf folk_lore (stays unproven)")
end

-- ================================================================ PART 7 ==
-- Untargeted Place / Sub-Zone /rp lore: Alien Wonder (65% unproven / 25% experienced) + Sub-Zone Gating
do
  -- A. Brand-new Troll in Mount Hyjal -> ~65% troll_hyjal wonder, ~35% unproven Place History
  local T = mk("Voljin Firststep", "WARRIOR", { "Troll", "Troll" })
  local TM, TR, TRWL, Trp = T.ns.RpMemory, T.ns.RpLines, T.ns.RpRaceWorldLore, T.ns.rp
  local whoT = Trp.who()
  local loreSit = TR.find(Trp.all(), "lore")
  local hyjalInfo = { zone = "Mount Hyjal", inInstance = false }

  local hyjalAlienPool = poolLookup(TRWL.linesFor(whoT, "troll_hyjal"), TR, nil, hyjalInfo)
  local hyjalUnprovenPool = poolLookup(TM.placeLoreLines(whoT, "unproven"), TR, nil, hyjalInfo)
  local alienHits, unpHits = 0, 0
  local dbT = {}
  for i = 1, 100 do
    local pick = TR.next(dbT, whoT, loreSit, nil, nil, nil, nil, nil, nil, nil, nil, hyjalInfo)
    local exp = TR.withTarget(pick.text, nil, nil, hyjalInfo)
    if hyjalAlienPool[exp] then alienHits = alienHits + 1
    elseif hyjalUnprovenPool[exp] then unpHits = unpHits + 1
    else check(false, "unproven Troll in Hyjal spoke unexpected line: " .. exp) end
  end
  check(alienHits >= 45 and alienHits <= 85,
    "unproven Troll in Hyjal alien-wonder rate in ~65% band (45..85/100), got " .. alienHits)
  check(unpHits >= 15 and unpHits <= 55,
    "unproven Troll in Hyjal discovery fallback rate in ~35% band (15..55/100), got " .. unpHits)
  check(type(dbT.rpLines.bags[TR.setKey(whoT)]["@rwl:troll_hyjal"]) == "table",
    "uses dedicated @rwl:troll_hyjal shuffle bag")

  -- B. Experienced Troll in Mount Hyjal (visits = 3 -> blooded) -> ~25% troll_hyjal wonder, ~75% blooded Place History
  TM.db().zones["mount hyjal"] = { visits = 3, deaths = 0 }
  -- R2 E-3: Mount Hyjal is its own zone key now ("hyjal"); its visit history files there.
  TM.db().zones["hyjal"] = { visits = 3, deaths = 0 }
  local hyjalBloodedPool = poolLookup(TM.placeLoreLines(whoT, "blooded"), TR, nil, hyjalInfo)
  if T.ns.RpVoices and T.ns.RpVoices.subZoneLines then
    local hyjalSubPool = poolLookup(T.ns.RpVoices.subZoneLines(whoT, "ow_mount_hyjal", "battle"), TR, nil, hyjalInfo)
    for k, v in pairs(hyjalSubPool) do hyjalBloodedPool[k] = v end
  end
  local expAlienHits, expBloodedHits = 0, 0
  for i = 1, 100 do
    local pick = TR.next({}, whoT, loreSit, nil, nil, nil, nil, nil, nil, nil, nil, hyjalInfo)
    local exp = TR.withTarget(pick.text, nil, nil, hyjalInfo)
    if hyjalAlienPool[exp] then expAlienHits = expAlienHits + 1
    elseif hyjalBloodedPool[exp] then expBloodedHits = expBloodedHits + 1
    else check(false, "experienced Troll in Hyjal spoke unexpected line: " .. exp) end
  end
  check(expAlienHits >= 10 and expAlienHits <= 45,
    "experienced Troll in Hyjal still remarks on weirdness ~25% (10..45/100), got " .. expAlienHits)
  check(expBloodedHits >= 55 and expBloodedHits <= 90,
    "experienced Troll in Hyjal speaks blooded Place History ~75% (55..90/100), got " .. expBloodedHits)

  -- C. Brand-new Troll in UBRS The Rookery (0 visits, non-homeland, non-alien) -> unproven discovery, NOT veteran Rookery lore!
  local rookInfo = { zone = "Blackrock Spire", subZone = "The Rookery", key = "blackrock", subKey = "ubrs_rookery", inInstance = true }
  local rookUnpPool = poolLookup(TM.placeLoreLines(whoT, "unproven"), TR, nil, rookInfo)
  local rookSubPool = poolLookup(T.ns.RpVoices.subZoneLines(whoT, "ubrs_rookery", "battle"), TR, nil, rookInfo)
  for i = 1, 10 do
    local pick = TR.next({}, whoT, loreSit, function() return 0.1 end, nil, nil, nil, nil, nil, nil, nil, rookInfo)
    local exp = TR.withTarget(pick.text, nil, nil, rookInfo)
    check(rookUnpPool[exp], "unproven Troll in The Rookery speaks unproven discovery line: " .. exp)
    check(not rookSubPool[exp], "unproven Troll in The Rookery NEVER leaks veteran Rookery wing lore: " .. exp)
  end

  -- D. Experienced Troll in The Rookery (visits = 2) -> unlocks 55% ubrs_rookery wing lore + 45% blooded Place History!
  TM.db().zones.blackrock = { visits = 2, deaths = 0 }
  local rookPick = TR.next({}, whoT, loreSit, function() return 0.1 end, nil, nil, nil, nil, nil, nil, nil, rookInfo)
  check(rookSubPool[TR.withTarget(rookPick.text, nil, nil, rookInfo)],
    "experienced Troll (visits=2) in The Rookery unlocks ubrs_rookery bespoke wing lore")

  -- E. Brand-new Dwarf in The Rookery (homeland: Blackrock!) -> visit #1 immediately unlocks ubrs_rookery wing lore!
  local D = mk("Thane Stonebeard", "WARRIOR", { "Dwarf", "Dwarf" }, { faction = "Alliance" })
  local DR, DV, Drp = D.ns.RpLines, D.ns.RpVoices, D.ns.rp
  local whoD = Drp.who()
  local dRookPool = poolLookup(DV.subZoneLines(whoD, "ubrs_rookery", "battle"), DR, nil, rookInfo)
  local dPick = DR.next({}, whoD, DR.find(Drp.all(), "lore"), function() return 0.1 end, nil, nil, nil, nil, nil, nil, nil, rookInfo)
  check(dRookPool[DR.withTarget(dPick.text, nil, nil, rookInfo)],
    "brand-new Dwarf in Blackrock Spire (homeland) unlocks ubrs_rookery wing lore on visit #1")

  -- F. End-to-end /rp lore slash checks across races (strictly <= 1 SendChatMessage, zero braces, indoor-safe!)
  local e2eCases = {
    { name = "Zulhyjal", race = { "Troll", "Troll" }, faction = "Horde", zone = "Mount Hyjal", inInst = false },
    { name = "Morbane", race = { "Undead", "Scourge" }, faction = "Horde", zone = "Darnassus", inInst = false },
    { name = "Baine", race = { "Tauren", "Tauren" }, faction = "Horde", zone = "Undercity", inInst = true },
    { name = "Zephyr", race = { "Skyborne", "Skyborne" }, faction = "Horde", zone = "Barrow Deeps", inInst = true },
    { name = "Sprocket", race = { "Gnome", "Gnome" }, faction = "Alliance", zone = "Shaper's Terrace", inInst = false },
  }
  for _, tc in ipairs(e2eCases) do
    local C = mk(tc.name, "MAGE", tc.race, { faction = tc.faction })
    C.env.GetRealZoneText = function() return tc.zone end
    C.env.GetZoneText = function() return tc.zone end
    C.inInstance = tc.inInst
    C.instanceType = tc.inInst and "party" or "none"
    local before = #(C.said or {})
    check(slash(C, "/rp lore"), "end-to-end /rp lore for " .. tc.name .. " in " .. tc.zone .. " succeeds")
    local out = sent(C, before)
    check(#out >= 1 and #out <= 2, tc.name .. " emits 1-2 SendChatMessage, got " .. #out)
    check(not out[1]:find("[{}]"), tc.name .. " has zero raw braces: " .. out[1])
    check(not out[1]:find("%%t"), tc.name .. " has zero raw %t: " .. out[1])
    if tc.inInst then
      check(not C.ns.RpLines.isOutdoorLine(out[1]), tc.name .. " indoor-safe in " .. tc.zone .. ": " .. out[1])
    end
  end
end

-- ================================================================ PART 8 ==
-- Exhaustive Audit of ALL RWL.LINES (12 pairs x 7 voices x >= 2 lines = >= 168 lines)
do
  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }

  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  VALID_TOKENS.spec = true
  VALID_TOKENS.school = true
  VALID_TOKENS.zone = true

  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
  local FAKE_DIALECT = {
    "%f[%a]mon%f[%A]", "%f[%a]da%f[%A]", "%f[%a]dis%f[%A]", "%f[%a]dat%f[%A]",
    "%f[%a]dey%f[%A]", "%f[%a]ya%f[%A]", "%f[%a]t'ing%f[%A]", "%f[%a]ting%f[%A]",
    "%f[%a]brudda%f[%A]", "%f[%a]sista%f[%A]",
  }
  local PAIR_TEST_RACE = {
    troll_hyjal = { race = "troll", raceName = "Troll" },
    troll_frozen = { race = "troll", raceName = "Troll" },
    troll_titan = { race = "troll", raceName = "Troll" },
    troll_sky = { race = "troll", raceName = "Troll" },
    undead_sacred_green = { race = "undead", raceName = "Undead" },
    tauren_underground = { race = "tauren", raceName = "Tauren" },
    orc_elven_arcane = { race = "orc", raceName = "Orc" },
    nightelf_scorch_forge = { race = "plain", raceName = "Night Elf" },
    dwarf_jungle_barrows = { race = "plain", raceName = "Dwarf" },
    gnome_titan_wonder = { race = "plain", raceName = "Gnome" },
    human_kalimdor_wild = { race = "plain", raceName = "Human" },
    human_zephras = { race = "plain", raceName = "Human" },
    skyborne_underground = { race = "skyborne", raceName = "Skyborne" },
    skyborne_eldrethalas = { race = "skyborne", raceName = "Skyborne" },
  }

  -- Collect existing global lines for collision detection
  local existing = {}
  local function addPool(tbl, tag)
    if type(tbl) ~= "table" then return end
    for k, v in pairs(tbl) do
      if type(v) == "table" then
        if type(v[1]) == "string" and type(v[2]) == "string" then
          existing[v[2]] = tag .. "." .. tostring(k)
        else
          addPool(v, tag .. "." .. tostring(k))
        end
      end
    end
  end
  addPool(V.LINES, "V.LINES")
  addPool(RL and RL.RACE_LINES, "RL")
  addPool(CL and CL.LEVEL_LINES, "CL.LEVEL")
  addPool(CL and CL.VENDOR_LINES, "CL.VENDOR")
  addPool(CL and CL.TITLE_LINES, "CL.TITLE")
  addPool(EL and EL.BOSSES, "EL.BOSS")
  addPool(ZL and ZL.LINES, "ZL")
  addPool(SZ and SZ.LINES, "SZ")
  addPool(M and M.BOSS_LORE, "M.BOSS")
  addPool(M and M.PLACE_LORE, "M.PLACE")
  addPool(CS and CS.LINES, "CS")

  local QUOTE = '"'
  local ZONE28 = "The Temple of Atal'Hakkar Jr"
  local seen = {}
  local total = 0

  for _, pairKey in ipairs(RWL.PAIRS) do
    local byVoice = RWL.LINES[pairKey]
    check(type(byVoice) == "table", "RWL.LINES." .. pairKey .. " exists")
    local rSpec = PAIR_TEST_RACE[pairKey]
    check(rSpec ~= nil, "test race spec exists for " .. pairKey)

    for _, voice in ipairs(VOICES) do
      local list = byVoice[voice]
      check(type(list) == "table" and #list >= 2, "RWL.LINES." .. pairKey .. "." .. voice .. " needs >= 2 lines")
      for i, e in ipairs(list) do
        local loc = "RWL.LINES." .. pairKey .. "." .. voice .. "[" .. i .. "]"
        total = total + 1
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", loc .. ": kind must be say or emote")
        check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
        check(not seen[text], loc .. ": duplicate line (also in " .. tostring(seen[text]) .. "): " .. text)
        check(not existing[text], loc .. ": collides with existing line (" .. tostring(existing[text]) .. "): " .. text)
        seen[text] = loc

        -- Pure 7-bit printable ASCII
        for b = 1, #text do
          local code = string.byte(text, b)
          check(code >= 32 and code <= 126, loc .. ": 7-bit ASCII only (byte " .. code .. "): " .. text)
        end
        -- Valid tokens only, no %t
        for tok in text:gmatch("{(%a+)}") do
          check(VALID_TOKENS[tok:lower()], loc .. ": unknown token {" .. tok .. "}: " .. text)
        end
        check(text:find("%%t") == nil, loc .. ": untargeted place wonder must not contain %t: " .. text)

        -- Gender-neutral
        local padded = " " .. text .. " "
        for _, pat in ipairs(GENDERED) do
          check(not padded:find("[^%a']" .. pat .. "[^%a']"), loc .. ": gender-neutral violation (" .. pat .. "): " .. text)
        end
        -- Plain English for troll_* (no baked fake dialect)
        if pairKey:sub(1, 6) == "troll_" then
          local low = string.lower(text)
          for _, pat in ipairs(FAKE_DIALECT) do
            check(not low:find(pat), loc .. ": troll_* source must be plain English, no baked dialect (" .. pat .. "): " .. text)
          end
        end
        -- Indoor-safe
        check(R.isOutdoorLine(text) == false, loc .. ": must be indoor-safe (no outdoor/camp/tavern words): " .. text)

        -- Emote formatting
        if kind == "emote" then
          check(text:match("^%l"), loc .. ": emote starts lowercase: " .. text)
          local q = select(2, text:gsub(QUOTE, ""))
          check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), loc .. ": valid emote quotes: " .. text)
        end
        -- Valid anim token
        if anim ~= nil then
          check(type(anim) == "string" and anim == anim:upper(), loc .. ": uppercase anim: " .. tostring(anim))
          check(not BAD_ANIM[anim], loc .. ": banned TALK_ANIMS: " .. tostring(anim))
          check(ANIM_OK[anim], loc .. ": anim must be in R.ANIMS: " .. tostring(anim))
        end

        -- Accent shaping & byte limits under light + thick strength
        for _, strength in ipairs({ "light", "thick" }) do
          local shaped = V.make(text, rSpec.race, strength, rSpec.raceName)
          local expanded = R.withTarget(shaped, nil, nil, ZONE28)
          check(not expanded:find("[{}]"), loc .. " (" .. strength .. "): unresolved token: " .. expanded)
          for b = 1, #expanded do
            local code = string.byte(expanded, b)
            check(code >= 32 and code <= 126, loc .. " (" .. strength .. "): ASCII after shaping: " .. expanded)
          end
          check(#expanded <= R.LIMIT, loc .. " (" .. strength .. "): <= 253B (" .. #expanded .. "): " .. expanded)
          local lineObj = { kind = kind, text = expanded, anim = anim }
          check(R.problem(lineObj) == nil, loc .. " (" .. strength .. "): R.problem: " .. tostring(R.problem(lineObj)))
          for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
            for _, single in ipairs({ false, true }) do
              local out = R.outgoing(lineObj, chatType, false, single)
              check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT),
                loc .. " (" .. strength .. "/" .. chatType .. "): strictly 1 msg <= 255B (" .. tostring(out[1] and #out[1].text) .. ")")
            end
          end
        end
      end
    end
  end

  check(total >= 168, "expected >= 168 original race-world wonder lines, got " .. total)
end

-- ================================================================ PART 9 ==
-- Secret-value resilience & zero taint / zero blocked actions / zero UISpecialFrames
do
  local S = mk("Secret Worldwalker", "MAGE", { "Troll", "Troll" })
  local sec = { __secret = true }
  S.env.issecretvalue = function(v) return v == sec end
  S.env.UnitRace = function() return sec, sec end
  S.env.C_Map = {
    GetBestMapForUnit = function() return sec end,
    GetPlayerMapPosition = function() return sec end,
  }
  S.env.C_MapExplorationInfo = {
    GetExploredAreaIDsAtPosition = function() return sec end,
  }
  S.env.GetAchievementInfo = function() return sec, sec, sec, sec end

  local SRWL, SM = S.ns.RpRaceWorldLore, S.ns.RpMemory
  check(SRWL.raceKey(nil) == nil, "secret UnitRace degrades safely to nil")
  check(SRWL.raceKey({ race = sec, raceName = sec }) == nil, "secret who.race/raceName degrades safely to nil")
  check(SRWL.isHomeland({ race = sec }, { zone = sec }) == false, "secret isHomeland degrades safely to false")
  check(SRWL.alienKey({ race = sec }, { zone = sec }) == nil, "secret alienKey degrades safely to nil")
  check(SM.isZoneExplored({ zone = "Winterspring", key = "snow" }) == false, "secret C_Map/Exploration degrades safely to false")

  local b4 = #(S.said or {})
  check(slash(S, "/rp lore"), "/rp lore succeeds cleanly under secret APIs")
  check(#sent(S, b4) >= 1 and #sent(S, b4) <= 2, "/rp lore emits 1-2 messages under secret APIs")
  check(#S.blocked == 0, "zero blocked actions under secret APIs")
  check(#FakeGame.tainted(S) == 0, "zero taint under secret APIs: " .. table.concat(FakeGame.tainted(S), "; "))
end

check(#Z.blocked == 0, "zero blocked actions on main client")
check(#FakeGame.tainted(Z) == 0, "zero taint on main client: " .. table.concat(FakeGame.tainted(Z), "; "))
check(type(Z.env.UISpecialFrames) ~= "table" or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames")
