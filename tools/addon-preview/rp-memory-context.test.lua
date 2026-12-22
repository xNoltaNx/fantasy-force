-- FantasyForce Lived-Experience Lore & History (RpMemory.lua) + 6 Context-Aware RP Signals (RpContextSignals.lua).
-- Build 45 Workstream A TDD suite. Run by kos.test.ts.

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

local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" })
local V = Z.ns.RpVoices
local R = Z.ns.RpLines
local RL = Z.ns.RpRaceLines
local CL = Z.ns.RpContextLines
local EL = Z.ns.RpEnemyLore
local ZL = Z.ns.RpZoneLines
local M = Z.ns.RpMemory
local CS = Z.ns.RpContextSignals
local rp = Z.ns.rp

-- ================================================================ PART 1 ==
-- Module exports & FantasyForce.toc load order
do
  check(type(M) == "table", "RpMemory.lua loads and exports ns.RpMemory")
  check(type(CS) == "table", "RpContextSignals.lua loads and exports ns.RpContextSignals")
  check(type(M.db) == "function", "M.db exported")
  check(type(M.bossTier) == "function", "M.bossTier exported")
  check(type(M.zoneTier) == "function", "M.zoneTier exported")
  check(type(M.recentHardFight) == "function", "M.recentHardFight exported")
  check(type(M.seedFromGame) == "function", "M.seedFromGame exported")
  check(type(M.zoneReputation) == "function", "M.zoneReputation exported")
  check(type(M.bossLoreLines) == "function", "M.bossLoreLines exported")
  check(type(M.placeLoreLines) == "function", "M.placeLoreLines exported")
  check(type(CS.LINES) == "table", "CS.LINES exported")
  check(type(CS.isJustResurrected) == "function", "CS.isJustResurrected exported")
  check(type(CS.isClutch) == "function", "CS.isClutch exported")
  check(type(CS.lowHealerMana) == "function", "CS.lowHealerMana exported")
  check(type(CS.durabilityState) == "function", "CS.durabilityState exported")
  check(type(CS.reputationPride) == "function", "CS.reputationPride exported")
  check(type(CS.timeBucket) == "function", "CS.timeBucket exported")
  check(type(CS.timeClimateKey) == "function", "CS.timeClimateKey exported")
  check(type(CS.groupComposition) == "function", "CS.groupComposition exported")
  check(type(CS.collect) == "function", "CS.collect exported")

  -- Verify TOC order: RpEnemyLore.lua -> RpMemory.lua -> RpContextSignals.lua
  local idxEL, idxM, idxCS
  for i, f in ipairs(ADDON_FILES) do
    if f == "RpEnemyLore.lua" then idxEL = i
    elseif f == "RpMemory.lua" then idxM = i
    elseif f == "RpContextSignals.lua" then idxCS = i end
  end
  check(idxEL and idxM and idxCS and idxM > idxEL and idxCS > idxM,
    "FantasyForce.toc wires RpMemory.lua right after RpEnemyLore.lua and RpContextSignals.lua right after RpMemory.lua")
end

-- ================================================================ PART 2 ==
-- Silent per-character journal: ENCOUNTER_END, CLEU UNIT_DIED dedup, boss pulls, wipes, zone visits & deaths
do
  local C = mk("Jorok Tracker", "WARRIOR", { "Orc", "Orc" })
  local CM = C.ns.RpMemory
  local mem = CM.db()
  check(type(C.env.FantasyForceCharDB.rpMemory) == "table", "journal stored in FantasyForceCharDB.rpMemory")
  check(type(mem.bosses) == "table" and type(mem.zones) == "table", "bosses and zones tables initialized")

  -- 1. ENCOUNTER_END success == 1 increments kills under canonical bossKey
  C.fire("ENCOUNTER_END", 663, "Lucifron", 9, 40, 1)
  check(mem.bosses.lucifron and mem.bosses.lucifron.kills == 1, "ENCOUNTER_END success=1 records Lucifron kill")
  check(mem.bosses.lucifron.name == "Lucifron" and mem.bosses.lucifron.lastKill == now, "records boss display name & lastKill")

  -- 2. CLEU UNIT_DIED within 15s of ENCOUNTER_END is deduped (never double-counts)
  run(3)
  C.combatLogEvent = { now, "UNIT_DIED", false, "", nil, 0, 0, "Creature-0-0-0-0-12118-0", "Lucifron", 0x10a48, 0 }
  C.fire("COMBAT_LOG_EVENT_UNFILTERED")
  check(mem.bosses.lucifron.kills == 1, "CLEU UNIT_DIED within 15s of ENCOUNTER_END does not double-count: " .. tostring(mem.bosses.lucifron.kills))

  -- 3. Reverse order: CLEU UNIT_DIED first, then ENCOUNTER_END 2s later -> still counts once!
  run(20)
  C.combatLogEvent = { now, "UNIT_DIED", false, "", nil, 0, 0, "Creature-0-0-0-0-11502-0", "Ragnaros", 0x10a48, 0 }
  C.fire("COMBAT_LOG_EVENT_UNFILTERED")
  check(mem.bosses.ragnaros and mem.bosses.ragnaros.kills == 1, "CLEU UNIT_DIED on hostile canonical boss records kill")
  run(2)
  C.fire("ENCOUNTER_END", 672, "Ragnaros", 9, 40, 1)
  check(mem.bosses.ragnaros.kills == 1, "ENCOUNTER_END within 15s after CLEU UNIT_DIED does not double-count: " .. tostring(mem.bosses.ragnaros.kills))

  -- 4. After > 15s, a subsequent kill counts normally
  run(20)
  C.fire("ENCOUNTER_END", 672, "Ragnaros", 9, 40, 1)
  check(mem.bosses.ragnaros.kills == 2, "kill after >15s increments normally")

  -- 5. Unmapped custom boss via ENCOUNTER_END uses normalized name fallback
  C.fire("ENCOUNTER_END", 9999, "The Archon Malrik", 9, 40, 1)
  check(mem.bosses["archon malrik"] and mem.bosses["archon malrik"].kills == 1, "unmapped boss falls back to RpEnemyLore.normName")

  -- 6. ENCOUNTER_END success == 0 records wipe
  C.fire("ENCOUNTER_END", 1084, "Onyxia", 9, 40, 0)
  check(mem.bosses.onyxia and mem.bosses.onyxia.wipes == 1 and mem.bosses.onyxia.lastWipe == now, "ENCOUNTER_END success=0 records Onyxia wipe")

  -- 7. CLEU boss pull + PLAYER_DEAD records wipe & zone death, and ENCOUNTER_END(0) within 15s does not double-count wipe
  C.env.GetRealZoneText = function() return "Stratholme" end
  C.env.GetZoneText = function() return "Stratholme" end
  C.inInstance, C.instanceType = true, "party"
  C.fire("ZONE_CHANGED_NEW_AREA")
  check(mem.zones.stratholme and mem.zones.stratholme.visits == 1, "ZONE_CHANGED_NEW_AREA increments stratholme visits")
  -- Same zone again -> deduped!
  C.fire("ZONE_CHANGED_NEW_AREA")
  C.fire("PLAYER_ENTERING_WORLD")
  check(mem.zones.stratholme.visits == 1, "same-zone transition deduped: " .. tostring(mem.zones.stratholme.visits))
  -- Leave to Eastern Plaguelands and return -> increments to 2
  C.env.GetRealZoneText = function() return "Eastern Plaguelands" end
  C.env.GetZoneText = function() return "Eastern Plaguelands" end
  C.inInstance, C.instanceType = false, "none"
  C.fire("ZONE_CHANGED_NEW_AREA")
  check(mem.zones.haunted and mem.zones.haunted.visits == 1, "Eastern Plaguelands maps to haunted visits=1")
  C.env.GetRealZoneText = function() return "Stratholme" end
  C.env.GetZoneText = function() return "Stratholme" end
  C.inInstance, C.instanceType = true, "party"
  C.fire("ZONE_CHANGED_NEW_AREA")
  check(mem.zones.stratholme.visits == 2, "returning to Stratholme increments visits to 2")

  -- Engage Baron Rivendare via CLEU, then die
  C.fire("PLAYER_REGEN_DISABLED")
  C.combatLogEvent = { now, "SWING_DAMAGE", false, "Creature-10440", "Baron Rivendare", 0x10a48, 0, "Player-1", "Jorok Tracker", 0x511, 0 }
  C.fire("COMBAT_LOG_EVENT_UNFILTERED")
  C.fire("PLAYER_DEAD")
  check(mem.zones.stratholme.deaths == 1, "PLAYER_DEAD increments stratholme deaths")
  check(mem.bosses.rivendare and mem.bosses.rivendare.wipes == 1, "PLAYER_DEAD while engaged with boss increments rivendare wipes")
  run(2)
  C.fire("ENCOUNTER_END", 456, "Baron Rivendare", 1, 5, 0)
  check(mem.bosses.rivendare.wipes == 1, "ENCOUNTER_END wipe within 15s of PLAYER_DEAD does not double-count")

  -- Unclassified outdoor zone uses normalized zone name fallback
  -- (Elwynn Forest now has its own "elwynn" key, so use a zone with no key.)
  C.env.GetRealZoneText = function() return "Eversong Woods" end
  C.env.GetZoneText = function() return "Eversong Woods" end
  C.inInstance, C.instanceType, C.resting = false, "none", false
  C.fire("ZONE_CHANGED_NEW_AREA")
  check(mem.zones["eversong woods"] and mem.zones["eversong woods"].visits == 1, "unclassified outdoor zone uses normalized zone name fallback")
end

-- ================================================================ PART 3 ==
-- WoW Forever Statistics Seeding (2-arg + 1-arg fallback) + Attunements + Reputation
do
  local statsData = {
    {
      id = 14807,
      name = "Dungeons & Raids",
      stats = {
        { id = 1001, name = "Darkmaster Gandling kills", value = "7" },
        { id = 1002, name = "Ragnaros defeated", value = "12" },
        { id = 1003, name = "Times killed Onyxia", value = "4" },
        { id = 1004, name = "Kel'Thuzad kills", value = "1,002" },
        { id = 1005, name = "Deaths to Ragnaros", value = "99" },
        { id = 1006, name = "Highest damage done to Onyxia", value = "5400" },
        { id = 1007, name = "Baron Rivendare kills", value = "--" },
        { id = 1008, name = "Lucifron kills", value = "2" },
      },
    },
  }
  local S = mk("Tazdingo Seeder", "MAGE", { "Troll", "Troll" }, {
    charDB = { rpVoice = { voice = "honorable" }, rpMemory = { bosses = { lucifron = { kills = 5, wipes = 0 } } } },
    statistics = statsData,
    completedQuests = { [6602] = true, [7848] = true, [5511] = true },
    factions = {
      { name = "Classic", header = true },
      { name = "Argent Dawn", reaction = 8, min = 0, max = 1000, value = 999 },
      { name = "Hydraxian Waterlords", reaction = 7, min = 0, max = 21000, value = 5000 },
      { name = "Zandalar Tribe", reaction = 6, min = 0, max = 12000, value = 4000 },
    },
  })
  S.fire("PLAYER_ENTERING_WORLD")
  local SM = S.ns.RpMemory
  local mem = SM.db()

  check(mem.bosses.gandling and mem.bosses.gandling.kills == 7, "Forever 2-arg Statistics seeded Gandling kills=7, got " .. tostring(mem.bosses.gandling and mem.bosses.gandling.kills))
  check(mem.bosses.ragnaros and mem.bosses.ragnaros.kills == 12, "Forever Statistics seeded Ragnaros=12 (ignored Deaths to Ragnaros=99), got " .. tostring(mem.bosses.ragnaros and mem.bosses.ragnaros.kills))
  check(mem.bosses.onyxia and mem.bosses.onyxia.kills == 4, "Forever Statistics seeded Onyxia=4 (ignored Highest damage=5400), got " .. tostring(mem.bosses.onyxia and mem.bosses.onyxia.kills))
  check(mem.bosses.kelthuzad and mem.bosses.kelthuzad.kills == 1002, "Comma-formatted numeric stat parsed to 1002")
  check(mem.bosses.rivendare == nil, "'--' stat value ignored cleanly")
  check(mem.bosses.lucifron and mem.bosses.lucifron.kills == 5, "math.max preserves higher existing kill count (5 > 2)")

  -- Attunements seeded
  check(mem.attuned.onyxia == true, "Onyxia Horde attunement (6602) seeded")
  check(mem.attuned.moltencore == true, "Molten Core attunement (7848) seeded")
  check(mem.attuned.scholomance == true, "Scholomance Skeleton Key (5511) seeded")
  check(not mem.attuned.bwl and not mem.attuned.naxxramas, "incomplete attunements not set")

  -- Reputation standings & zoneReputation
  local repStrat = SM.zoneReputation({ zone = "Stratholme", key = "stratholme", inInstance = true })
  check(repStrat and repStrat.key == "argent_dawn" and repStrat.standing == 8 and repStrat.exalted == true,
    "Argent Dawn Exalted matched in Stratholme")
  local repMC = SM.zoneReputation({ zone = "Molten Core", key = "moltencore", inInstance = true })
  check(repMC and repMC.key == "hydraxian" and repMC.standing == 7 and repMC.exalted == false,
    "Hydraxian Waterlords Revered matched in Molten Core")
  local repZG = SM.zoneReputation({ zone = "Zul'Gurub", key = "trolltemple", inInstance = true })
  check(repZG == nil, "Honored (6) Zandalar Tribe does NOT trigger Revered+ pride")

  -- Standard 1-arg GetStatistic(statID) fallback
  local S2 = mk("Legacy Seeder", "PRIEST", { "Undead", "Scourge" })
  S2.env.GetStatisticsCategoryList = function() return { 900 } end
  S2.env.GetCategoryNumAchievements = function(cid) return cid == 900 and 1 or 0 end
  S2.env.GetAchievementInfo = function(a, b)
    if a == 900 and b == 1 then return 5050, "Nefarian kills" end
    if a == 5050 and b == nil then return 5050, "Nefarian kills" end
  end
  S2.env.GetStatistic = function(a, b)
    if b ~= nil then return nil end -- simulate standard client ignoring 2-arg call
    if a == 5050 then return "6" end
    return nil
  end
  S2.ns.RpMemory._seeded = false
  S2.fire("PLAYER_ENTERING_WORLD")
  check(S2.ns.RpMemory.db().bosses.nefarian and S2.ns.RpMemory.db().bosses.nefarian.kills == 6,
    "standard 1-arg GetStatistic(statID) fallback seeds Nefarian kills=6")
end

-- ================================================================ PART 4 ==
-- 2-Minute Hard-Fight Memory Window (Director's exact scenario: healed to 100%, 60-115s later still knows!)
do
  local H = mk("Zuljin Clutch", "MAGE", { "Troll", "Troll" }, { health = 4000, healthMax = 4000 })
  local HM, HCS, Hrp = H.ns.RpMemory, H.ns.RpContextSignals, H.ns.rp

  -- Scenario A: Player drops to 18% HP mid-fight, then finishes fight and heals back to 100%
  H.fire("PLAYER_REGEN_DISABLED")
  H.health = 720 -- 18%
  H.fire("UNIT_HEALTH", "player")
  run(12)
  H.health = 4000 -- healed to 100% before combat ends
  H.fire("UNIT_HEALTH", "player")
  H.fire("PLAYER_REGEN_ENABLED")

  local hf = HM.recentHardFight(120)
  check(hf ~= nil and hf.minSelfPct <= 25, "hard fight recorded when minSelfPct <= 25: " .. tostring(hf and hf.minSelfPct))

  -- 90 seconds later at 100% HP: still within 2-minute window!
  run(90)
  check(HM.recentHardFight(120) ~= nil, "90s later at 100% HP: recentHardFight(120) is STILL active")
  check(HCS.isClutch() == true, "90s later at 100% HP: CS.isClutch() is STILL true")

  -- Victory, All Good, and Rest all speak clutch lines at 90s even at 100% HP!
  local whoH = Hrp.who()
  for _, sitKey in ipairs({ "victory", "allgood", "rest" }) do
    local pool = HCS.linesFor(whoH, "clutch_" .. sitKey)
    check(#pool >= 2, "clutch_" .. sitKey .. " has >= 2 lines")
    local lookup = poolLookup(pool, H.ns.RpLines)
    local before = #(H.said or {})
    check(slash(H, "/rp " .. sitKey), "healed-up 90s clutch /rp " .. sitKey .. " runs")
    local out = sent(H, before)
    check(#out >= 1 and #out <= 2, "clutch /rp " .. sitKey .. " emits 1-2 messages")
    check(matchesPool(out, lookup), "90s post-hard-fight /rp " .. sitKey .. " spoke clutch line: " .. table.concat(out, " / "))
  end

  -- At 125 seconds total -> expired!
  run(35)
  check(HM.recentHardFight(120) == nil, "125s later: recentHardFight(120) expired cleanly")
  check(HCS.isClutch() == false, "125s later at 100% HP: CS.isClutch() is false")

  -- Scenario B: New fight starts -> clears previous lastHardFight immediately
  H.fire("PLAYER_REGEN_DISABLED")
  H.health = 800 -- 20%
  H.fire("UNIT_HEALTH", "player")
  H.health = 4000
  H.fire("PLAYER_REGEN_ENABLED")
  check(HM.recentHardFight(120) ~= nil, "hard fight recorded")
  H.fire("PLAYER_REGEN_DISABLED")
  check(HM.recentHardFight(120) == nil, "starting a new fight clears previous lastHardFight")
  -- Short easy fight (10s, stayed at 95% HP) does NOT record lastHardFight
  H.health = 3800
  H.fire("UNIT_HEALTH", "player")
  run(10)
  H.fire("PLAYER_REGEN_ENABLED")
  check(HM.recentHardFight(120) == nil, "easy short fight does not set lastHardFight")

  -- Scenario C: Group member drops <= 15% HP
  H.group = { raid = false, members = { { name = "Bram", class = "WARRIOR", health = 1000, healthMax = 1000 } } }
  H.fire("PLAYER_REGEN_DISABLED")
  H.group.members[1].health = 100 -- 10%
  H.fire("UNIT_HEALTH", "party1")
  H.group.members[1].health = 1000
  H.fire("PLAYER_REGEN_ENABLED")
  check(HM.recentHardFight(120) ~= nil and HM.lastHardFight.minGroupPct <= 15, "party member <= 15% triggers hard fight")

  -- Scenario D: Group death via CLEU UNIT_DIED
  H.fire("PLAYER_REGEN_DISABLED")
  H.combatLogEvent = { now, "UNIT_DIED", false, "", nil, 0, 0, "Player-2", "Bram", 0x512, 0 }
  H.fire("COMBAT_LOG_EVENT_UNFILTERED")
  H.fire("PLAYER_REGEN_ENABLED")
  check(HM.recentHardFight(120) ~= nil and HM.lastHardFight.groupDeaths >= 1, "group death triggers hard fight")

  -- Scenario E: >= 45s boss/elite fight
  H.targetName, H.targetNpc, H.targetHostile = "Baron Geddon", true, true
  H.env.UnitClassification = function(u) return u == "target" and "worldboss" or "normal" end
  H.fire("PLAYER_REGEN_DISABLED")
  run(50)
  H.fire("PLAYER_REGEN_ENABLED")
  check(HM.recentHardFight(120) ~= nil and HM.lastHardFight.duration >= 45, "50s boss fight triggers hard fight")
  H.targetName, H.targetNpc, H.targetHostile = nil, nil, nil
  H.group = nil
end

-- ================================================================ PART 5 ==
-- 3 Confidence Tiers + Folk Lore + Scholar for /rp lore (Boss Lore & Place History)
do
  local L = mk("Voljin Lorekeeper", "MAGE", { "Troll", "Troll" }, {
    completedQuests = { [7848] = true }, -- MC attuned
    factions = {
      { name = "Argent Dawn", reaction = 7, min = 0, max = 21000, value = 1000 },
    },
  })
  local LM, Lrp, LR = L.ns.RpMemory, L.ns.rp, L.ns.RpLines
  L.fire("PLAYER_ENTERING_WORLD")
  local mem = LM.db()
  local whoTrollMage = Lrp.who()

  -- Boss tiers
  mem.bosses.ragnaros = { kills = 3, wipes = 0, name = "Ragnaros" }
  check(LM.bossTier("ragnaros", whoTrollMage) == "veteran", "3+ kills -> veteran")

  mem.bosses.lucifron = { kills = 1, wipes = 0, name = "Lucifron" } -- attuned to MC + 1 kill -> veteran
  check(LM.bossTier("lucifron", whoTrollMage) == "veteran", "attuned + 1 kill -> veteran")

  mem.bosses.nefarian = { kills = 0, wipes = 2, name = "Nefarian" }
  check(LM.bossTier("nefarian", whoTrollMage) == "grudge", "2+ wipes & 0 kills -> grudge")

  mem.bosses.vancleef = { kills = 1, wipes = 0, name = "Edwin VanCleef" }
  check(LM.bossTier("vancleef", whoTrollMage) == "blooded", "1 kill -> blooded")

  mem.bosses.arugal = { kills = 0, wipes = 1, name = "Archmage Arugal" }
  check(LM.bossTier("arugal", whoTrollMage) == "blooded", "1 wipe -> blooded")

  -- Folk lore exception: Troll knows Hakkar / Mandokir even with 0 kills, 0 wipes
  check(LM.bossTier("hakkar", whoTrollMage) == "folk_lore", "Troll with 0 kills knows Hakkar as folk_lore")
  check(LM.bossTier("mandokir", whoTrollMage) == "folk_lore", "Troll with 0 kills knows Mandokir as folk_lore")

  -- Scholar exception: Mage knows Azuregos / Kazzak / Kel'Thuzad even with 0 kills, 0 wipes
  check(LM.bossTier("azuregos", whoTrollMage) == "scholar", "Mage with 0 kills knows Azuregos as scholar")
  check(LM.bossTier("kazzak", whoTrollMage) == "scholar", "Mage with 0 kills knows Kazzak as scholar")
  check(LM.bossTier("kelthuzad", whoTrollMage) == "scholar", "Mage with 0 kills knows Kel'Thuzad as scholar")

  -- Unproven: Orc Warrior with 0 kills on Azuregos
  local whoOrcWar = LR.who({ voice = "grim", race = "orc", class = "WARRIOR", strength = "light" })
  check(LM.bossTier("azuregos", whoOrcWar) == "unproven", "Orc Warrior with 0 kills on Azuregos -> unproven")

  -- Zone tiers
  mem.zones.blackrock = { visits = 5, deaths = 0 }
  check(LM.zoneTier("blackrock", whoTrollMage) == "veteran", "5+ visits -> zone veteran")
  mem.zones.scholomance = { visits = 1, deaths = 3 }
  check(LM.zoneTier("scholomance", whoTrollMage) == "veteran", "3+ deaths -> zone veteran")
  check(LM.zoneTier("moltencore", whoTrollMage) == "veteran", "attuned zone (moltencore) -> zone veteran")
  check(LM.zoneTier("stratholme", whoTrollMage, { zone = "Stratholme", key = "stratholme", inInstance = true }) == "veteran",
    "Revered rep zone (stratholme / Argent Dawn) -> zone veteran")
  mem.zones.scarlet = { visits = 2, deaths = 0 }
  check(LM.zoneTier("scarlet", whoTrollMage) == "blooded", "2 visits -> zone blooded")
  mem.zones.ahnqiraj = { visits = 1, deaths = 1 }
  check(LM.zoneTier("ahnqiraj", whoTrollMage) == "blooded", "1 death -> zone blooded")
  check(LM.zoneTier("dragonlair", whoTrollMage) == "unproven", "first visit -> zone unproven")

  -- End-to-end /rp lore with enemy targeted: Veteran (Ragnaros), Grudge (Nefarian), Folk Lore (Hakkar), Scholar (Azuregos)
  L.env.UnitReaction = function(u) return u == "target" and 2 or 5 end
  L.env.UnitClassification = function(u) return u == "target" and "worldboss" or "normal" end
  L.env.UnitLevel = function(u) return u == "target" and -1 or 60 end

  local function testBossLore(targetName, expectTier, bossKey)
    L.targetName, L.targetNpc, L.targetHostile = targetName, true, true
    local pool = LM.bossLoreLines(Lrp.who(), expectTier)
    local lookup = poolLookup(pool, LR, targetName)
    if bossKey then
      local specLookup = poolLookup(L.ns.RpVoices.enemyLoreLines(Lrp.who(), "boss:" .. bossKey), LR, targetName)
      for k, v in pairs(specLookup) do lookup[k] = v end
    end
    -- target & blended lookup set above
    -- pool built above
    -- lookup built above
    local before = #(L.said or {})
    check(slash(L, "/rp lore"), "/rp lore on " .. targetName .. " (" .. expectTier .. ") succeeds")
    local out = sent(L, before)
    check(#out >= 1 and #out <= 2, "/rp lore emits 1-2 messages")
    local okBoss = matchesPool(out, lookup)
    if not okBoss and bossKey and L.ns.RpBossLootDB then
      local joined = table.concat(out, " / ")
      if joined:find(targetName, 1, true) then
        for _, d in ipairs(L.ns.RpBossLootDB.usefulDrops(targetName, Lrp.who())) do
          if joined:find(d.name, 1, true) then okBoss = true break end
        end
      end
    end
    check(okBoss, "/rp lore on " .. targetName .. " spoke " .. expectTier .. " line: " .. table.concat(out, " / "))
    check(not table.concat(out, " "):find("%%t"), "no raw %t leak on " .. targetName)
  end
  testBossLore("Ragnaros", "veteran", "ragnaros")
  testBossLore("Nefarian", "grudge", "nefarian")
  testBossLore("Hakkar the Soulflayer", "folk_lore", "hakkar")
  testBossLore("Azuregos", "scholar", "azuregos")
  -- Unproven iconic boss (0 kills, 0 wipes, not folk_lore, not scholar) -> honest first-sight unproven lore only!
  testBossLore("Onyxia", "unproven", nil)

  -- End-to-end /rp lore with NO enemy targeted -> Place History!
  L.targetName, L.targetNpc, L.targetHostile = nil, nil, nil
  L.env.GetRealZoneText = function() return "Scarlet Monastery" end
  L.env.GetZoneText = function() return "Scarlet Monastery" end
  L.inInstance, L.instanceType = true, "party"
  local placePool = LM.placeLoreLines(Lrp.who(), "blooded")
  local placeLookup = poolLookup(placePool, LR, nil, { zone = "Scarlet Monastery", inInstance = true })
  local beforeP = #(L.said or {})
  check(slash(L, "/rp lore"), "untargeted /rp lore in Scarlet Monastery succeeds")
  local outP = sent(L, beforeP)
  check(#outP >= 1 and #outP <= 2, "untargeted /rp lore emits 1-2 messages")
  check(matchesPool(outP, placeLookup), "untargeted /rp lore spoke blooded Place History naming Scarlet Monastery: " .. table.concat(outP, " / "))
  check(not table.concat(outP, " "):find("[{}]"), "zero raw braces in Place History")
end

-- ================================================================ PART 6 ==
-- All 6 Context-Aware RP Signals end-to-end
do
  local C = mk("Kaelor Signal", "MAGE", { "Troll", "Troll" }, {
    guild = "Fantasy Force",
    health = 4000,
    healthMax = 4000,
    equipped = { [1] = { 12640 }, [5] = { 14047 } },
    items = { [12640] = { name = "Helm" }, [14047] = { name = "Chest" } },
    durability = { [1] = { 80, 80 }, [5] = { 100, 100 } },
    factions = {
      { name = "Argent Dawn", reaction = 8, min = 0, max = 1000, value = 999 },
      { name = "Orgrimmar", reaction = 7, min = 0, max = 21000, value = 5000 },
      { name = "Frostwolf Clan", reaction = 8, min = 0, max = 1000, value = 999 },
    },
    gameTime = { 12, 0 },
  })
  local CCS, Crp, CR = C.ns.RpContextSignals, C.ns.rp, C.ns.RpLines
  C.fire("PLAYER_ENTERING_WORLD")

  -- Signal 1: Just-Resurrected Thanks (within 60s of PLAYER_DEAD -> PLAYER_ALIVE)
  C.fire("PLAYER_DEAD")
  run(5)
  C.fire("PLAYER_ALIVE")
  check(CCS.isJustResurrected() == false, "H7: solo corpse run without RESURRECT_REQUEST does NOT set justResurrected")
  C.fire("PLAYER_DEAD")
  run(2)
  C.fire("RESURRECT_REQUEST", "Mirabel")
  run(3)
  C.fire("PLAYER_ALIVE")
  check(CCS.isJustResurrected() == true, "just resurrected active right after PLAYER_DEAD -> RESURRECT_REQUEST -> PLAYER_ALIVE")
  local resPool = CCS.linesFor(Crp.who(), "just_resurrected")
  local resLookup = poolLookup(resPool, CR)
  local n1 = #(C.said or {})
  check(slash(C, "/rp thanks"), "just-resurrected /rp thanks runs")
  local out1 = sent(C, n1)
  check(#out1 >= 1 and #out1 <= 2 and matchesPool(out1, resLookup), "just-resurrected /rp thanks spoke back-from-the-dead line: " .. table.concat(out1, " / "))
  -- Targeted thanks to healer who rezzed us
  C.targetName, C.targetNpc = "Mirabel", nil
  local resLookupT = poolLookup(resPool, CR, "Mirabel")
  n1 = #(C.said or {})
  check(slash(C, "/rp thanks"), "targeted just-resurrected /rp thanks runs")
  out1 = sent(C, n1)
  check(#out1 >= 1 and #out1 <= 2 and matchesPool(out1, resLookupT) and table.concat(out1, " "):find("Mirabel", 1, true),
    "targeted just-resurrected /rp thanks names Mirabel: " .. table.concat(out1, " / "))
  C.targetName = nil
  -- After 65s -> expired
  run(65)
  check(CCS.isJustResurrected() == false, "just-resurrected expires after 60s")

  -- Signal 2: Live low-HP Clutch (<= 35% HP) on Victory / All Good / Rest
  C.health = 1000 -- 25% of 4000
  check(CCS.isClutch() == true, "live 25% HP triggers clutch")
  local n2 = #(C.said or {})
  check(slash(C, "/rp victory"), "low-HP /rp victory runs")
  local out2 = sent(C, n2)
  check(#out2 >= 1 and #out2 <= 2 and matchesPool(out2, poolLookup(CCS.linesFor(Crp.who(), "clutch_victory"), CR)),
    "live low-HP /rp victory emits clutch_victory line: " .. table.concat(out2, " / "))
  C.health = 4000
  check(CCS.isClutch() == false, "100% HP without recent hard fight clears clutch")

  -- Signal 3: Healer-Mana-Aware Onward (< 35% mana on alive nearby healer)
  C.group = {
    raid = false,
    members = {
      { name = "Seraphina", class = "PRIEST", power = 900, powerMax = 5000, powerType = 0, dead = false, far = false },
      { name = "Grommash", class = "WARRIOR", power = 10, powerMax = 100, powerType = 1, dead = false, far = false },
    },
  }
  local hm = CCS.lowHealerMana()
  check(hm ~= nil and hm.name == "Seraphina" and hm.pct < 35, "lowHealerMana detects OOM Priest Seraphina")
  local n3 = #(C.said or {})
  -- R2 H-1: the healer-mana call is a dungeon/raid call only.
  local wasInst = C.inInstance
  C.inInstance = true
  check(slash(C, "/rp onward"), "healer-OOM /rp onward runs")
  C.inInstance = wasInst
  local out3 = sent(C, n3)
  check(#out3 >= 1 and #out3 <= 2 and matchesPool(out3, poolLookup(CCS.linesFor(Crp.who(), "healer_mana"), CR)),
    "healer-OOM /rp onward spoke considerate hold-for-mana line: " .. table.concat(out3, " / "))
  -- Dead healer or high-mana healer -> nil
  C.group.members[1].dead = true
  check(CCS.lowHealerMana() == nil, "dead healer ignored by lowHealerMana")
  C.group.members[1].dead = false
  C.group.members[1].far = true
  check(CCS.lowHealerMana() == nil, "far/out-of-range healer ignored by lowHealerMana")
  C.group.members[1].far = false
  C.group.members[1].power = 4000 -- 80%
  check(CCS.lowHealerMana() == nil, "80% mana healer does not trigger lowHealerMana")
  -- [MEDIUM-3] Explicit DAMAGER / TANK hybrid (Shadow Priest, Ret Paladin, Ele Shaman, Bear Druid) NOT flagged as healer!
  C.group.members = {
    { name = "Shadowkin", class = "PRIEST", role = "DAMAGER", power = 500, powerMax = 5000, powerType = 0, dead = false, far = false },
    { name = "Bearbro", class = "DRUID", role = "TANK", power = 500, powerMax = 5000, powerType = 0, dead = false, far = false },
  }
  check(CCS.lowHealerMana() == nil, "explicit DAMAGER Priest / TANK Druid ignored by lowHealerMana")
  C.group.members[3] = { name = "RealHeals", class = "PALADIN", role = "HEALER", power = 600, powerMax = 5000, powerType = 0, dead = false, far = false }
  local hmRole = CCS.lowHealerMana()
  check(hmRole ~= nil and hmRole.name == "RealHeals", "explicit HEALER Paladin still detected by lowHealerMana")
  C.group = nil

  -- Signal 4: Battle-Worn Durability (< 35%) on Rest, Comfort, Onward
  check(CCS.durabilityState() == nil, "100% durability does not trigger worn-armor signal")
  C.opts.durability[1] = { 16, 80 } -- 20% on helm!
  local ds = CCS.durabilityState()
  check(ds and ds.low == true and ds.minPct <= 20, "durabilityState detects piece below 35%")
  local duraLookup = poolLookup(CCS.linesFor(Crp.who(), "durability"), CR)
  local sawDura = false
  local restSit = CR.find(Crp.all(), "rest")
  local sigsDura = CCS.collect(restSit, nil, Crp.locationInfo())
  local pickDura = CR.next({}, Crp.who(), restSit, function() return 0.1 end, nil, nil, nil, nil, nil, nil, nil, Crp.locationInfo(), sigsDura)
  check(pickDura and duraLookup[pickDura.text], "low durability weaves worn-armor line on rest")
  for _ = 1, 20 do
    local b4 = #(C.said or {})
    slash(C, "/rp rest")
    if matchesPool(sent(C, b4), duraLookup) then sawDura = true break end
  end
  check(sawDura, "end-to-end /rp rest with <35% durability emits battle-worn line (H13: rest-only)")
  C.opts.durability[1] = { 80, 80 }

  -- Signal 5: Reputation Pride (Argent Dawn in Stratholme, Orgrimmar in Orgrimmar, Frostwolf in AV)
  C.env.GetRealZoneText = function() return "Stratholme" end
  C.env.GetZoneText = function() return "Stratholme" end
  C.inInstance, C.instanceType = true, "party"
  local stratInfo = Crp.locationInfo()
  local rpInfo = CCS.reputationPride(stratInfo)
  check(rpInfo and rpInfo.name == "Argent Dawn" and rpInfo.exalted == true, "Reputation Pride detects Exalted Argent Dawn in Stratholme")
  local helloSit = CR.find(Crp.all(), "hello")
  local sigsRep = CCS.collect(helloSit, nil, stratInfo)
  local pickRep = CR.next({}, Crp.who(), helloSit, function() return 0.1 end, nil, nil, nil, nil, nil, nil, nil, stratInfo, sigsRep)
  local expRep = CR.withTarget(pickRep.text, nil, nil, stratInfo, sigsRep)
  check(expRep:find("Argent Dawn", 1, true) and not expRep:find("[{}]"),
    "Reputation Pride expands {faction} to Argent Dawn without raw braces: " .. expRep)
  -- Home capital pride in Orgrimmar
  C.env.GetRealZoneText = function() return "Orgrimmar" end
  C.env.GetZoneText = function() return "Orgrimmar" end
  C.inInstance, C.instanceType, C.resting = false, "none", true
  local orgRep = CCS.reputationPride(Crp.locationInfo())
  check(orgRep and orgRep.name == "Orgrimmar" and orgRep.standing == 7, "Home capital Revered pride in Orgrimmar")
  -- BG faction pride in Alterac Valley
  C.env.GetRealZoneText = function() return "Alterac Valley" end
  C.env.GetZoneText = function() return "Alterac Valley" end
  C.inInstance, C.instanceType, C.resting = true, "pvp", false
  local avRep = CCS.reputationPride(Crp.locationInfo())
  check(avRep and avRep.name == "Frostwolf Clan" and avRep.exalted == true, "BG Exalted pride in Alterac Valley")

  -- Signal 6A: Time-of-Day Mood + Zone Climate (strictly truthful time + biome, NEVER fake weather)
  C.gameTime = { 6, 30 }
  check(CCS.timeBucket() == "dawn", "06:30 -> dawn")
  C.gameTime = { 13, 0 }
  check(CCS.timeBucket() == "midday", "13:00 -> midday")
  C.gameTime = { 19, 15 }
  check(CCS.timeBucket() == "dusk", "19:15 -> dusk")
  C.gameTime = { 23, 45 }
  check(CCS.timeBucket() == "night", "23:45 -> night")
  C.gameTime = { 2, 10 }
  check(CCS.timeBucket() == "night", "02:10 -> night")

  check(CCS.timeClimateKey({ zone = "Winterspring", key = "snow", inInstance = false }, 22) == "climate_snow_night",
    "snow zone at night -> climate_snow_night")
  check(CCS.timeClimateKey({ zone = "Tanaris", key = "desert", inInstance = false }, 13) == "climate_desert_midday",
    "desert zone at midday -> climate_desert_midday")
  check(CCS.timeClimateKey({ zone = "Duskwood", key = "haunted", inInstance = false }, 19) == "climate_eerie_night",
    "haunted zone at dusk -> climate_eerie_night")
  check(CCS.timeClimateKey({ zone = "Stratholme", key = "stratholme", inInstance = true }, 23) == "climate_late_dungeon",
    "dungeon at night -> climate_late_dungeon")
  check(CCS.timeClimateKey({ zone = "Stratholme", key = "stratholme", inInstance = true }, 13) == nil,
    "dungeon at midday -> nil (no outdoor sun/time leak in dungeon)")
  check(CCS.timeClimateKey({ zone = "Elwynn Forest", key = nil, inInstance = false }, 7) == "time_dawn",
    "outdoor zone at dawn -> time_dawn")
  -- [MEDIUM-3] Indoors shelter guard: never emit outdoor sky emotes inside inns, caves, Undercity, Ironforge
  check(CCS.timeClimateKey({ zone = "Elwynn Forest", key = nil, inInstance = false, indoors = true }, 7) == nil,
    "indoors zoneInfo at dawn -> nil")
  check(CCS.timeClimateKey({ zone = "Undercity", key = nil, inInstance = false, indoors = true }, 23) == nil,
    "indoors zoneInfo at night -> nil")
  local origIndoors = C.env.IsIndoors
  C.env.IsIndoors = function() return true end
  check(CCS.timeClimateKey({ zone = "Ironforge", key = nil, inInstance = false }, 19) == nil,
    "live IsIndoors() == true suppresses dusk sky key")
  check(CCS.timeClimateKey({ zone = "Elwynn Forest", key = nil, inInstance = false }, 7) == nil,
    "live IsIndoors() == true suppresses dawn sky key")
  local SEC_IN = { __sec = true }
  local origSec = C.env.issecretvalue
  C.env.issecretvalue = function(v) return v == SEC_IN end
  C.env.IsIndoors = function() return SEC_IN end
  check(CCS.timeClimateKey({ zone = "Elwynn Forest", key = nil, inInstance = false }, 7) == "time_dawn",
    "secret IsIndoors() fails open safely without error")
  C.env.issecretvalue = origSec
  C.env.IsIndoors = origIndoors

  -- [ITEM-8] Expanded R.isOutdoorLine patterns + IsIndoors() / zoneInfo.indoors filtering in R.next
  for _, outdoorText in ipairs({
    "opens both hands to the sky.",
    "points at %t, then at the sky.",
    "dreams of a nap under the stars.",
    "points a glowing staff toward the clouds.",
    "stretches toward the pale dawn sky.",
    "smiles toward the warm sunset sky.",
    "waves beneath the starry sky.",
    "watches the sunrise over the ridge.",
    "eyes the fading sunset.",
    "listens to the wind in the leaves.",
  }) do
    check(CR.isOutdoorLine(outdoorText) == true, "R.isOutdoorLine detects outdoor imagery: " .. outdoorText)
  end
  for _, indoorText in ipairs({
    "Skyborne blades never yield.",
    "Starfire hits hard inside this crypt.",
    "Keep the campaign moving forward.",
  }) do
    check(CR.isOutdoorLine(indoorText) == false, "R.isOutdoorLine allows safe indoor line: " .. indoorText)
  end
  local testIndoorSit = {
    key = "test_indoor_filter",
    lines = {
      { kind = "emote", text = "opens both hands to the sky." },
      { kind = "say", text = "Steady steel, steady nerves." },
    },
  }
  local bagIndoor = {}
  for _ = 1, 6 do
    local p1 = CR.next(bagIndoor, Crp.who(), testIndoorSit, nil, nil, nil, nil, nil, nil, nil, nil, { zone = "Undercity", inInstance = false, indoors = true })
    check(p1 and p1.text == "Steady steel, steady nerves.", "R.next filters outdoor lines when zoneInfo.indoors == true")
  end
  C.env.IsIndoors = function() return true end
  local bagLiveIndoor = {}
  for _ = 1, 6 do
    local p2 = CR.next(bagLiveIndoor, Crp.who(), testIndoorSit, nil, nil, nil, nil, nil, nil, nil, nil, { zone = "Ironforge", inInstance = false })
    check(p2 and p2.text == "Steady steel, steady nerves.", "R.next filters outdoor lines when live IsIndoors() == true")
  end
  C.env.IsIndoors = origIndoors

  -- Signal 6B: Guild vs PUG Camaraderie
  C.group = {
    raid = false,
    members = {
      { name = "Vexa", class = "MAGE", inMyGuild = true },
      { name = "Bram", class = "WARRIOR", inMyGuild = true },
      { name = "Stranger", class = "ROGUE", inMyGuild = false },
    },
  }
  local gb = CCS.groupComposition()
  check(gb and gb.kind == "guild" and gb.guildName == "Fantasy Force", "majority guildmates -> guild run")
  local guildSigs = { groupBond = gb }
  local pickGuild = CR.next({}, Crp.who(), helloSit, function() return 0.1 end, nil, nil, nil, nil, nil, nil, nil, { zone = "Elwynn Forest", inInstance = false }, guildSigs)
  local expGuild = CR.withTarget(pickGuild.text, nil, nil, nil, guildSigs)
  check(expGuild:find("Fantasy Force", 1, true) and not expGuild:find("[{}]"),
    "Guild Camaraderie expands {guild} to Fantasy Force: " .. expGuild)

  C.group = {
    raid = false,
    members = {
      { name = "Stranger1", class = "MAGE", inMyGuild = false },
      { name = "Stranger2", class = "PRIEST", inMyGuild = false },
      { name = "Vexa", class = "MAGE", inMyGuild = true },
    },
  }
  local pug = CCS.groupComposition()
  check(pug and pug.kind == "pug", "mostly non-guild -> pug run")
  local pugPool = poolLookup(CCS.linesFor(Crp.who(), "group_pug"), CR)
  local pickPug = CR.next({}, Crp.who(), helloSit, function() return 0.1 end, nil, nil, nil, nil, nil, nil, nil, { zone = "Elwynn Forest", inInstance = false }, { groupBond = pug })
  check(pickPug and pugPool[pickPug.text], "PUG Camaraderie emits friendly stranger line")
  C.group = nil
end

-- ================================================================ PART 7 ==
-- Exhaustive audit of ALL lines in RpMemory.lua & RpContextSignals.lua
do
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
  VALID_TOKENS.faction = true
  VALID_TOKENS.guild = true

  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
  local FAKE_WEATHER = {
    "%f[%a]rain%f[%A]", "%f[%a]raining%f[%A]", "%f[%a]rainy%f[%A]",
    "%f[%a]downpour%f[%A]", "%f[%a]drizzle%f[%A]", "%f[%a]snowing%f[%A]",
    "%f[%a]snowfall%f[%A]", "%f[%a]thunderstorm%f[%A]", "%f[%a]hail%f[%A]",
  }
  local QUOTE = '"'
  local TARGET18 = "High Inquisitor Sr"
  local ZONE28 = "The Temple of Atal'Hakkar Jr"
  local CTX_SAMPLE = { faction = "Hydraxian Waterlords", guild = "Fantasy Force" }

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
    for zKey, byGrp in pairs(ZL.LINES or {}) do
      for grp, byVoice in pairs(byGrp) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "ZL." .. zKey .. "." .. grp .. "." .. voice end
        end
      end
    end
  end

  local seenNew = {}
  local totalNew = 0
  local function auditLine(loc, e, opts)
    opts = opts or {}
    totalNew = totalNew + 1
    local kind, text, anim = e[1], e[2], e[3]
    check(kind == "say" or kind == "emote", loc .. ": kind must be say or emote")
    check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
    check(not seenNew[text], loc .. ": duplicate line (also in " .. tostring(seenNew[text]) .. "): " .. text)
    check(not existingGlobal[text], loc .. ": collides with existing line (" .. tostring(existingGlobal[text]) .. "): " .. text)
    seenNew[text] = loc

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
    if opts.indoorSafe then
      check(R.isOutdoorLine(text) == false, loc .. ": indoor-eligible line must not contain outdoor/camp/tavern words: " .. text)
    end
    if opts.noFakeWeather then
      local low = string.lower(text)
      for _, pat in ipairs(FAKE_WEATHER) do
        check(not low:find(pat), loc .. ": must not invent fake weather (" .. pat .. "): " .. text)
      end
    end
    if opts.requireTarget == true then
      check(text:find("%%t") ~= nil, loc .. ": must contain %t: " .. text)
    elseif opts.requireTarget == false then
      check(text:find("%%t") == nil, loc .. ": must not contain %t: " .. text)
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
        local expanded = R.withTarget(shaped, TARGET18, nil, ZONE28, CTX_SAMPLE)
        check(not expanded:find("[{}]"), loc .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. expanded)
        for b = 1, #expanded do
          local code = string.byte(expanded, b)
          check(code >= 32 and code <= 126, loc .. " (" .. race .. "/" .. strength .. "): ASCII after shaping: " .. expanded)
        end
        check(#expanded <= R.LIMIT, loc .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #expanded .. "): " .. expanded)
        local lineObj = { kind = kind, text = expanded, anim = anim }
        check(R.problem(lineObj) == nil, loc .. " (" .. race .. "/" .. strength .. "): R.problem failed: " .. tostring(R.problem(lineObj)))
        for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
          for _, single in ipairs({ false, true }) do
            local out = R.outgoing(lineObj, chatType, false, single)
            local maxParts = chatType == "GUILD" and 1 or 2
            check(#out >= 1 and #out <= maxParts and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT),
              loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): 1-" .. maxParts .. " msgs <= 255B (" .. tostring(#out) .. ")")
          end
        end
      end
    end
  end

  -- Audit RpMemory.BOSS_LORE
  for _, tier in ipairs({ "veteran", "grudge", "blooded", "folk_lore", "scholar", "unproven" }) do
    check(type(M.BOSS_LORE[tier]) == "table", "M.BOSS_LORE." .. tier .. " exists")
    for _, v in ipairs(VOICES) do
      local list = M.BOSS_LORE[tier][v]
      check(type(list) == "table" and #list >= 2, "M.BOSS_LORE." .. tier .. "." .. v .. " needs >= 2 lines")
      for i, e in ipairs(list) do
        auditLine("M.BOSS_LORE." .. tier .. "." .. v .. "[" .. i .. "]", e, { indoorSafe = true, requireTarget = true })
      end
    end
  end

  -- Audit RpMemory.PLACE_LORE
  for _, tier in ipairs({ "veteran", "blooded", "unproven" }) do
    check(type(M.PLACE_LORE[tier]) == "table", "M.PLACE_LORE." .. tier .. " exists")
    for _, v in ipairs(VOICES) do
      local list = M.PLACE_LORE[tier][v]
      check(type(list) == "table" and #list >= 2, "M.PLACE_LORE." .. tier .. "." .. v .. " needs >= 2 lines")
      for i, e in ipairs(list) do
        auditLine("M.PLACE_LORE." .. tier .. "." .. v .. "[" .. i .. "]", e, { indoorSafe = true, requireTarget = false })
      end
    end
  end

  -- Audit RpContextSignals.LINES (all 6 signals across all 7 voices, >= 2 lines/voice)
  local INDOOR_SIGNALS = {
    just_resurrected = true, clutch_victory = true, clutch_allgood = true, clutch_rest = true,
    healer_mana = true, durability = true, rep_pride = true, climate_late_dungeon = true,
    group_guild = true, group_pug = true,
  }
  local TIME_SIGNALS = {
    time_dawn = true, time_midday = true, time_dusk = true, time_night = true,
    climate_late_dungeon = true, climate_snow_night = true, climate_desert_midday = true, climate_eerie_night = true,
  }
  local REQUIRED_SIGNALS = {
    "just_resurrected", "clutch_victory", "clutch_allgood", "clutch_rest",
    "healer_mana", "durability", "rep_pride",
    "time_dawn", "time_midday", "time_dusk", "time_night",
    "climate_late_dungeon", "climate_snow_night", "climate_desert_midday", "climate_eerie_night",
    "group_guild", "group_pug",
  }
  for _, sig in ipairs(REQUIRED_SIGNALS) do
    check(type(CS.LINES[sig]) == "table", "CS.LINES." .. sig .. " exists")
    for _, v in ipairs(VOICES) do
      local list = CS.LINES[sig][v]
      check(type(list) == "table" and #list >= 2, "CS.LINES." .. sig .. "." .. v .. " needs >= 2 lines")
      for i, e in ipairs(list) do
        auditLine("CS.LINES." .. sig .. "." .. v .. "[" .. i .. "]", e, {
          indoorSafe = INDOOR_SIGNALS[sig] == true,
          noFakeWeather = TIME_SIGNALS[sig] == true,
        })
      end
    end
  end

  check(totalNew >= 350, "rich original line pool >= 350 lines, got " .. totalNew)
end

-- ================================================================ PART 8 ==
-- Secret-value resilience (WoW Forever 12.0) on EVERY WoW API read by RpMemory & RpContextSignals
do
  local S = mk("Secret Tester", "MAGE", { "Troll", "Troll" })
  local sec = { __secret = true }
  S.env.issecretvalue = function(v) return v == sec end

  S.env.GetGameTime = function() return sec, sec end
  S.env.GetInventoryItemDurability = function() return sec, sec end
  S.env.GetNumFactions = function() return sec end
  S.env.GetFactionInfo = function() return sec, sec, sec end
  S.env.C_Reputation = { GetNumFactions = function() return sec end, GetFactionDataByIndex = function() return sec end }
  S.env.UnitIsInMyGuild = function() return sec end
  S.env.UnitHealth = function() return sec end
  S.env.UnitHealthMax = function() return sec end
  S.env.UnitPower = function() return sec end
  S.env.UnitPowerMax = function() return sec end
  S.env.UnitClass = function() return sec, sec end
  S.env.UnitIsDeadOrGhost = function() return sec end
  S.env.UnitInRange = function() return sec, sec end
  S.env.UnitGroupRolesAssigned = function() return sec end
  S.env.GetGuildInfo = function() return sec end
  S.env.C_QuestLog = { IsQuestFlaggedCompleted = function() return sec end }
  S.env.IsQuestFlaggedCompleted = function() return sec end
  S.env.GetStatisticsCategoryList = function() return sec end
  S.env.GetStatistic = function() return sec, sec, sec end
  S.env.GetAchievementInfo = function() return sec, sec end
  S.env.CombatLogGetCurrentEventInfo = function() return sec, sec, sec, sec, sec, sec, sec, sec, sec, sec, sec end

  -- Fire all events and call all readers under secret values -> zero Lua errors!
  S.ns.RpMemory._seeded = false
  S.fire("PLAYER_ENTERING_WORLD")
  S.fire("ZONE_CHANGED_NEW_AREA")
  S.fire("ENCOUNTER_END", sec, sec, sec, sec, sec)
  S.fire("PLAYER_REGEN_DISABLED")
  S.fire("UNIT_HEALTH", sec)
  S.fire("UNIT_HEALTH", "player")
  S.fire("COMBAT_LOG_EVENT_UNFILTERED")
  S.fire("PLAYER_DEAD")
  S.fire("PLAYER_ALIVE")
  S.fire("PLAYER_REGEN_ENABLED")

  local SM, SCS = S.ns.RpMemory, S.ns.RpContextSignals
  check(SCS.timeBucket() == nil, "secret GetGameTime degrades to nil")
  check(SCS.durabilityState() == nil, "secret GetInventoryItemDurability degrades to nil")
  check(SM.zoneReputation({ zone = "Stratholme", key = "stratholme" }) == nil, "secret reputation degrades to nil")
  check(SCS.lowHealerMana() == nil, "secret healer mana degrades to nil")
  check(SCS.groupComposition() == nil, "secret group composition degrades to nil")
  check(SCS.playerHealthPct() == nil, "secret player health pct degrades to nil")
  SM.lastHardFight = nil
  check(SCS.isClutch() == false, "secret player health degrades to false")

  -- Slash /rp commands still succeed cleanly with <= 1 message under secret APIs!
  local b4 = #(S.said or {})
  check(slash(S, "/rp hello"), "/rp hello succeeds cleanly under secret APIs")
  check(#sent(S, b4) >= 1 and #sent(S, b4) <= 2, "/rp hello emits 1-2 messages under secret APIs")
  check(#S.blocked == 0, "zero blocked actions under secret APIs")
  check(#FakeGame.tainted(S) == 0, "zero taint under secret APIs: " .. table.concat(FakeGame.tainted(S), "; "))
end

-- ================================================================ PART 9 ==
-- Forever 1.60.1 (secret-value engine) login guard: RpMemory must NOT register COMBAT_LOG_EVENT_UNFILTERED
do
  local seen = {}
  local secEnv = setmetatable({
    issecretvalue = function() return false end,
    CombatLogGetCurrentEventInfo = function() return nil end,
    CreateFrame = function()
      return {
        RegisterEvent = function(_, ev) seen[ev] = true end,
        SetScript = function() end,
      }
    end,
  }, { __index = _G })
  local rpMemSrc
  for _, src in ipairs(SOURCES) do
    if src.name == "RpMemory.lua" then rpMemSrc = src.src break end
  end
  check(rpMemSrc ~= nil, "found RpMemory.lua source")
  local fn = assert(load(rpMemSrc, "@RpMemory.lua", "t", secEnv))
  local tmpNs = {}
  fn("FantasyForce", tmpNs)
  check(seen["ENCOUNTER_END"] == true, "RpMemory still registers ENCOUNTER_END on secret-value clients")
  check(not seen["COMBAT_LOG_EVENT_UNFILTERED"], "RpMemory must NOT register COMBAT_LOG_EVENT_UNFILTERED when issecretvalue exists")
end

-- Zero taint, zero blocked actions, zero UISpecialFrames on main client
check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(type(Z.env.UISpecialFrames) ~= "table" or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames")
