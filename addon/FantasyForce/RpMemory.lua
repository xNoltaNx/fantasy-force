-- FantasyForce Lived-Experience Lore & History (RpMemory.lua):
-- Silent per-character journal in FantasyForceCharDB.rpMemory tracking boss kills/wipes, zone visits/deaths,
-- WoW Forever Statistics seeding, Classic attunements, Reputation standings, and a 2-minute hard-fight memory window.
-- Supplies 3 confidence tiers (veteran, grudge, blooded, unproven + race folk_lore & class scholar exceptions)
-- for lived-experience Boss Lore (enemy targeted) and Place History (no enemy targeted) across all 13 RP voices.
-- Plain Lua 5.1, pure 7-bit ASCII, secret-value-safe for WoW Forever 12.0, zero Blizzard frame/global writes.

local _, ns = ...
local M = (type(ns) == "table" and ns.RpMemory) or {}
if type(ns) == "table" then ns.RpMemory = M end

local type, pairs, ipairs, pcall, tostring, tonumber = type, pairs, ipairs, pcall, tostring, tonumber
local math_floor, math_max, math_min = math.floor, math.max, math.min
local strlower, strupper = string.lower, string.upper

M.DEDUP_WINDOW = 15
M.HARD_FIGHT_WINDOW = 120
M.LAST_BOSS_GRACE = 5

M._lastKillBySource = M._lastKillBySource or {}
M._lastWipeBySource = M._lastWipeBySource or {}
M._seeded = M._seeded or false

-- ========================================================== SECRET & SAFE HELPERS ==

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
  local ok, a, b, c, d, e, f, g, h, i, j, k, l, m, n = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c, d, e, f, g, h, i, j, k, l, m, n
end

local function safeNum(v, fallback)
  if isSecret(v) then return fallback end
  local n = tonumber(v)
  if type(n) == "number" and n == n then return n end
  return fallback
end

local function safeStr(v)
  if isSecret(v) or type(v) ~= "string" then return nil end
  if v == "" then return nil end
  return v
end

local function now()
  local t = safeNum(safeCall(GetTime), nil)
  if t then return t end
  return safeNum(safeCall(time), 0) or 0
end

local function hasBit(flags, mask)
  if type(flags) ~= "number" or flags < 0 then return false end
  return math_floor(flags / mask) % 2 == 1
end

local function normText(name)
  if type(name) ~= "string" then return "" end
  local EL = type(ns) == "table" and ns.RpEnemyLore
  if EL and type(EL.normName) == "function" then
    return EL.normName(name)
  end
  local s = strlower(name)
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  s = s:gsub("^the%s+", "")
  s = s:gsub("[^%w%s]", "")
  s = s:gsub("%s+", " ")
  return s
end

-- ============================================================ CHARACTER JOURNAL ==

function M.db()
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if type(FantasyForceCharDB.rpMemory) ~= "table" then FantasyForceCharDB.rpMemory = {} end
  local mem = FantasyForceCharDB.rpMemory
  if type(mem.bosses) ~= "table" then mem.bosses = {} end
  if type(mem.zones) ~= "table" then mem.zones = {} end
  if type(mem.attuned) ~= "table" then mem.attuned = {} end
  if type(mem.reps) ~= "table" then mem.reps = {} end
  return mem
end

function M.bossKeyOf(name)
  if isSecret(name) or type(name) ~= "string" then return nil end
  local EL = type(ns) == "table" and ns.RpEnemyLore
  if EL and type(EL.matchBoss) == "function" then
    local matched = EL.matchBoss(name)
    if matched then return matched end
  end
  local norm = normText(name)
  return norm ~= "" and norm or nil
end

function M.readLocation()
  local rawReal = safeStr(safeCall(GetRealZoneText))
  local zone = rawReal or safeStr(safeCall(GetZoneText))
  local subZone = safeStr(safeCall(GetSubZoneText))
  local rawInInst, rawInstType = safeCall(IsInInstance)
  local inInst = (not isSecret(rawInInst)) and rawInInst == true
  local instType = safeStr(rawInstType) or "none"
  local rawRest = safeCall(IsResting)
  local resting = (not isSecret(rawRest)) and rawRest == true
  local info = {
    zone = zone,
    subZone = subZone,
    inInstance = inInst,
    instType = instType,
    resting = resting,
  }
  local ZL = type(ns) == "table" and ns.RpZoneLines
  if ZL and type(ZL.classify) == "function" then
    info.key = ZL.classify(info)
  end
  return info
end

function M.zoneKeyOf(info)
  if type(info) == "string" then
    local ZL = type(ns) == "table" and ns.RpZoneLines
    local key = ZL and type(ZL.classify) == "function" and ZL.classify(info) or nil
    if key then return key, info end
    local norm = normText(info)
    return norm ~= "" and norm or nil, info
  end
  if type(info) ~= "table" then return nil, nil end
  if type(info.key) == "string" and info.key ~= "" then
    return info.key, info.zone
  end
  local ZL = type(ns) == "table" and ns.RpZoneLines
  local key = ZL and type(ZL.classify) == "function" and ZL.classify(info) or nil
  if key then return key, info.zone end
  local norm = normText(info.zone or info.subZone or "")
  return norm ~= "" and norm or nil, info.zone or info.subZone
end

local function bossEntry(mem, key, displayName)
  local rec = mem.bosses[key]
  if type(rec) ~= "table" then
    rec = { kills = 0, wipes = 0, name = displayName }
    mem.bosses[key] = rec
  elseif displayName and displayName ~= "" then
    rec.name = displayName
  end
  rec.kills = safeNum(rec.kills, 0) or 0
  rec.wipes = safeNum(rec.wipes, 0) or 0
  return rec
end

local function zoneEntry(mem, key)
  local rec = mem.zones[key]
  if type(rec) ~= "table" then
    rec = { visits = 0, deaths = 0 }
    mem.zones[key] = rec
  end
  rec.visits = safeNum(rec.visits, 0) or 0
  rec.deaths = safeNum(rec.deaths, 0) or 0
  return rec
end

-- H-4: adds and trash that wear a boss's name (Son of Hakkar, Shade of Jin'do, Maexxna Spiderling, Thaurissan Agent)
-- are never a boss kill.
M.ADD_NAME_PATTERNS = {
  "^son%s+of%s", "^sons%s+of%s", "^avatar%s+of%s", "^illusion%s+of%s", "^shade%s+of%s", "^eye%s+of%s", "^spawn%s+of%s",
  "^servant%s+of%s", "^image%s+of%s", "^echo%s+of%s", "^spirit%s+of%s", "^minion%s+of%s", "^guardian%s+of%s",
  "%sspiderling$", "%shatchling$", "%scrystal$", "%sagent$", "%sspy$", "%sfirewalker$", "%stotem$", "%sminion$",
  "%sadd$", "%sworshipper$", "%sfollower$", "%sunderstudy$",
}
function M.isAddName(name)
  if isSecret(name) or type(name) ~= "string" or name == "" then return false end
  local low = strlower(name)
  for _, pat in ipairs(M.ADD_NAME_PATTERNS) do
    if low:find(pat) then return true end
  end
  return false
end

-- H-4: whether a combat-log death of name may count as a boss kill: never an add or trash name, and when a unit of
-- that name is in view (target, focus, a boss frame, mouseover) it must be a boss or an elite, not a normal mob.
local BOSS_UNITS = { "target", "focus", "boss1", "boss2", "boss3", "boss4", "boss5", "mouseover", "targettarget" }
local BOSS_CLASS = { worldboss = true, elite = true, rareelite = true }
function M.mayCountBossKill(name)
  if M.isAddName(name) then return false end
  if type(UnitName) ~= "function" or type(UnitClassification) ~= "function" then return true end
  for _, u in ipairs(BOSS_UNITS) do
    local n = safeCall(UnitName, u)
    if not isSecret(n) and type(n) == "string" and n == name then
      local cls = safeCall(UnitClassification, u)
      if not isSecret(cls) and type(cls) == "string" and cls ~= "" then return BOSS_CLASS[cls] == true end
      return true
    end
  end
  return true
end

-- H-2: (others in your group, how many of them are alive) right now; (0, 0) solo.
function M.groupAlive()
  local inRaid = safeCall(IsInRaid)
  local prefix, n = "party", 4
  if not isSecret(inRaid) and inRaid == true then prefix, n = "raid", 40 end
  local total, alive = 0, 0
  for i = 1, n do
    local u = prefix .. i
    local ex = safeCall(UnitExists, u)
    if not isSecret(ex) and ex then
      local isMe = safeCall(UnitIsUnit, u, "player")
      local conn = safeCall(UnitIsConnected, u)
      if (isSecret(isMe) or not isMe) and (isSecret(conn) or conn ~= false) then
        total = total + 1
        local dead = safeCall(UnitIsDeadOrGhost, u)
        if isSecret(dead) or dead ~= true then alive = alive + 1 end
      end
    end
  end
  return total, alive
end

-- True when a wipe ended a fight within the last window seconds (H-2: no victory or "all good" cheer over it).
function M.recentWipe(window, nowOverride)
  local w = M.lastWipe
  if type(w) ~= "table" then return false end
  local t = safeNum(nowOverride, nil) or now()
  return (t - (w.at or 0)) >= 0 and (t - (w.at or 0)) <= (window or 120)
end

function M.recordBossKill(name, ts, source)
  if source == "cleu" and not M.mayCountBossKill(name) then return nil end
  local key = M.bossKeyOf(name)
  if not key then return nil end
  local t = safeNum(ts, nil) or now()
  local src = source or "unknown"
  local prev = M._lastKillBySource[key]
  if prev and prev.source ~= src and (t - prev.at) >= 0 and (t - prev.at) <= M.DEDUP_WINDOW then
    return nil
  end
  M._lastKillBySource[key] = { at = t, source = src }
  local rec = bossEntry(M.db(), key, safeStr(name))
  rec.kills = rec.kills + 1
  rec.lastKill = t
  M.lastWipe = nil
  return rec
end

function M.recordBossWipe(name, ts, source)
  local key = M.bossKeyOf(name)
  if not key then return nil end
  local t = safeNum(ts, nil) or now()
  local src = source or "unknown"
  local prev = M._lastWipeBySource[key]
  if prev and prev.source ~= src and (t - prev.at) >= 0 and (t - prev.at) <= M.DEDUP_WINDOW then
    return nil
  end
  M._lastWipeBySource[key] = { at = t, source = src }
  local rec = bossEntry(M.db(), key, safeStr(name))
  rec.wipes = rec.wipes + 1
  rec.lastWipe = t
  return rec
end

function M.recordZoneVisit(info, ts)
  local loc = info or M.readLocation()
  local zKey, rawZone = M.zoneKeyOf(loc)
  if not zKey then return nil end
  local sig = zKey .. "|" .. (normText(rawZone or ""))
  if M._lastZoneSig == sig then return nil end
  M._lastZoneSig = sig
  local t = safeNum(ts, nil) or now()
  local rec = zoneEntry(M.db(), zKey)
  rec.visits = rec.visits + 1
  rec.lastVisit = t
  return rec
end

function M.recordZoneDeath(info, ts)
  local loc = info or M.readLocation()
  local zKey = M.zoneKeyOf(loc)
  if not zKey then return nil end
  local rec = zoneEntry(M.db(), zKey)
  rec.deaths = rec.deaths + 1
  return rec
end

-- ============================================== ATTUNEMENTS & REPUTATIONS ==

M.ATTUNEMENTS = {
  onyxia = { 6602, 6502 },
  moltencore = { 7848 },
  bwl = { 7761 },
  naxxramas = { 9121, 9122, 9123 },
  scholomance = { 5511 },
}

local BOSS_ATTUNE_MAP = {
  onyxia = "onyxia",
  lucifron = "moltencore", magmadar = "moltencore", garr = "moltencore",
  geddon = "moltencore", shazzrah = "moltencore", majordomo = "moltencore", ragnaros = "moltencore",
  razorgore = "bwl", vaelastrasz = "bwl", broodlord = "bwl",
  firemaw = "bwl", chromaggus = "bwl", nefarian = "bwl",
  anubrekhan = "naxxramas", maexxna = "naxxramas", heigan = "naxxramas", loatheb = "naxxramas",
  patchwerk = "naxxramas", thaddius = "naxxramas", sapphiron = "naxxramas", kelthuzad = "naxxramas",
  gandling = "scholomance",
}

local ZONE_ATTUNE_MAP = {
  moltencore = { "moltencore" },
  dragonlair = { "onyxia", "bwl" },
  naxxramas = { "naxxramas" },
  scholomance = { "scholomance" },
}

local function questCompleted(qid)
  local fn = (type(C_QuestLog) == "table" and C_QuestLog.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted
  if type(fn) ~= "function" then return false end
  local res = safeCall(fn, qid)
  if isSecret(res) then return false end
  return res == true
end

function M.seedAttunements()
  local mem = M.db()
  for key, ids in pairs(M.ATTUNEMENTS) do
    for _, qid in ipairs(ids) do
      if questCompleted(qid) then
        mem.attuned[key] = true
        break
      end
    end
  end
  return mem.attuned
end

function M.isBossAttuned(bossKey)
  local ak = bossKey and BOSS_ATTUNE_MAP[bossKey]
  if not ak then return false end
  return M.db().attuned[ak] == true
end

function M.isZoneAttuned(zoneKey)
  local list = zoneKey and ZONE_ATTUNE_MAP[zoneKey]
  if not list then return false end
  local att = M.db().attuned
  for _, ak in ipairs(list) do
    if att[ak] == true then return true end
  end
  return false
end

M.FACTION_MATCHERS = {
  { key = "argent_dawn", name = "Argent Dawn", terms = { "argent dawn" } },
  { key = "hydraxian", name = "Hydraxian Waterlords", terms = { "hydraxian waterlords", "hydraxian" } },
  { key = "thorium", name = "Thorium Brotherhood", terms = { "thorium brotherhood" } },
  { key = "zandalar", name = "Zandalar Tribe", terms = { "zandalar tribe", "zandalar" } },
  { key = "cenarion", name = "Cenarion Circle", terms = { "cenarion circle", "brood of nozdormu" } },
  { key = "frostwolf", name = "Frostwolf Clan", terms = { "frostwolf clan", "frostwolf" } },
  { key = "warsong", name = "Warsong Outriders", terms = { "warsong outriders", "warsong" } },
  { key = "defilers", name = "The Defilers", terms = { "the defilers", "defilers" } },
  { key = "stormpike", name = "Stormpike Guard", terms = { "stormpike guard", "stormpike" } },
  { key = "silverwing", name = "Silverwing Sentinels", terms = { "silverwing sentinels", "silverwing" } },
  { key = "arathor", name = "The League of Arathor", terms = { "league of arathor" } },
  { key = "orgrimmar", name = "Orgrimmar", terms = { "orgrimmar" } },
  { key = "thunder_bluff", name = "Thunder Bluff", terms = { "thunder bluff" } },
  { key = "undercity", name = "Undercity", terms = { "undercity" } },
  { key = "darkspear", name = "Darkspear Trolls", terms = { "darkspear trolls", "darkspear" } },
  { key = "stormwind", name = "Stormwind", terms = { "stormwind" } },
  { key = "ironforge", name = "Ironforge", terms = { "ironforge" } },
  { key = "darnassus", name = "Darnassus", terms = { "darnassus" } },
  { key = "gnomeregan", name = "Gnomeregan Exiles", terms = { "gnomeregan exiles", "gnomeregan" } },
  { key = "watchers", name = "The Watchers", terms = { "the watchers", "watchers" } },
  { key = "timbermaw", name = "Timbermaw Hold", terms = { "timbermaw hold", "timbermaw" } },
}

local function matchFactionKey(rawName)
  local low = strlower(rawName or "")
  if low == "" then return nil, nil end
  for _, entry in ipairs(M.FACTION_MATCHERS) do
    for _, term in ipairs(entry.terms) do
      if low:find(term, 1, true) then
        return entry.key, rawName
      end
    end
  end
  return nil, nil
end

-- Reads live faction standings from C_Reputation (Forever/modern) or GetFactionInfo (Classic), secret-safe.
function M.readReputations()
  local found = {}
  local function record(name, standing, isHeader, hasRep)
    local sName = safeStr(name)
    local sRank = safeNum(standing, nil)
    if not sName or not sRank then return end
    if isHeader == true and hasRep ~= true then return end
    local fKey = matchFactionKey(sName)
    if fKey then
      local cur = found[fKey]
      if not cur or sRank > cur.standing then
        found[fKey] = { key = fKey, name = sName, standing = sRank }
      end
    end
  end

  local used = false
  if type(C_Reputation) == "table" and type(C_Reputation.GetNumFactions) == "function"
    and type(C_Reputation.GetFactionDataByIndex) == "function" then
    local n = safeNum(safeCall(C_Reputation.GetNumFactions), 0) or 0
    if n > 0 then
      used = true
      for i = 1, n do
        local f = safeCall(C_Reputation.GetFactionDataByIndex, i)
        if not isSecret(f) and type(f) == "table" then
          local okN, fn = pcall(function() return f.name end)
          local okR, fr = pcall(function() return f.reaction end)
          local okH, fh = pcall(function() return f.isHeader end)
          local okHR, fhr = pcall(function() return f.isHeaderWithRep end)
          if okN and okR then
            record(fn, fr, okH and not isSecret(fh) and fh, okHR and not isSecret(fhr) and fhr)
          end
        end
      end
    end
  end

  if not used and type(GetNumFactions) == "function" and type(GetFactionInfo) == "function" then
    local n = safeNum(safeCall(GetNumFactions), 0) or 0
    for i = 1, n do
      local name, _, standing, _, _, _, _, _, isHeader, _, hasRep = safeCall(GetFactionInfo, i)
      record(name, standing, (not isSecret(isHeader)) and isHeader, (not isSecret(hasRep)) and hasRep)
    end
  end

  local mem = M.db()
  for fKey, info in pairs(found) do
    mem.reps[fKey] = { name = info.name, standing = info.standing }
  end
  return found
end

local function zoneFactionKeys(zoneInfo)
  if type(zoneInfo) ~= "table" then return nil end
  local zKey = zoneInfo.key
  if not zKey then
    zKey = M.zoneKeyOf(zoneInfo)
  end
  local zLow = strlower(safeStr(zoneInfo.zone) or "")
  local subLow = strlower(safeStr(zoneInfo.subZone) or "")

  if zKey == "stratholme" or zKey == "scholomance" or zKey == "naxxramas" or zLow:find("plaguelands", 1, true) then
    return { "argent_dawn" }
  end
  if zKey == "moltencore" or zKey == "blackrock" or zKey == "volcanic" then
    return { "hydraxian", "thorium" }
  end
  if zKey == "trolltemple" or zLow:find("zul'gurub", 1, true) or zLow:find("zulgurub", 1, true)
    or zLow:find("stranglethorn", 1, true) then
    return { "zandalar" }
  end
  if zKey == "ahnqiraj" or zLow:find("silithus", 1, true) then
    return { "cenarion" }
  end
  if zLow:find("alterac", 1, true) then
    return { "frostwolf", "stormpike" }
  end
  if zLow:find("warsong", 1, true) then
    return { "warsong", "silverwing" }
  end
  if zLow:find("arathi", 1, true) then
    return { "defilers", "arathor" }
  end
  if zLow:find("barrow deeps", 1, true) or zLow:find("hyjal", 1, true) or subLow:find("nordrassil", 1, true) then
    return { "watchers", "cenarion", "timbermaw" }
  end
  if zLow:find("felwood", 1, true) or zLow:find("winterspring", 1, true) or subLow:find("timbermaw", 1, true) then
    return { "timbermaw" }
  end
  if zLow:find("orgrimmar", 1, true) or subLow:find("orgrimmar", 1, true)
    or zLow:find("durotar", 1, true) or subLow:find("sen'jin", 1, true) or subLow:find("echo isles", 1, true) then
    return { "orgrimmar", "darkspear" }
  end
  if zLow:find("thunder bluff", 1, true) or subLow:find("thunder bluff", 1, true) then
    return { "thunder_bluff" }
  end
  if zLow:find("undercity", 1, true) or subLow:find("undercity", 1, true) then
    return { "undercity" }
  end
  if zLow:find("stormwind", 1, true) or subLow:find("stormwind", 1, true) then
    return { "stormwind" }
  end
  if zLow:find("ironforge", 1, true) or subLow:find("ironforge", 1, true) then
    return { "ironforge", "gnomeregan" }
  end
  if zLow:find("darnassus", 1, true) or subLow:find("darnassus", 1, true) then
    return { "darnassus" }
  end
  return nil
end

-- Returns { key, name, standing, exalted, label } when Revered (7) or Exalted (8) with a faction matching zoneInfo.
function M.zoneReputation(zoneInfo)
  local keys = zoneFactionKeys(zoneInfo)
  if not keys then return nil end
  local live = M.readReputations()
  local best
  for _, fKey in ipairs(keys) do
    local entry = live[fKey]
    if entry and entry.standing and entry.standing >= 7 then
      if not best or entry.standing > best.standing then
        best = entry
      end
    end
  end
  if not best then return nil end
  return {
    key = best.key,
    name = best.name,
    standing = best.standing,
    exalted = best.standing >= 8,
    label = best.standing >= 8 and "Exalted" or "Revered",
  }
end

-- ============================================== WOW FOREVER STATISTICS SEEDING ==

local EXCLUDE_STAT_WORDS = {
  "deaths", "died", "killed by", "damage", "healing", "fastest", "longest", "highest", "largest",
}
local KILL_STAT_WORDS = {
  "kill", "defeat", "slain", "slay", "vanquish", "victor", "down",
}

function M.parseBossKillStat(statName, rawValue)
  local name = safeStr(statName)
  if not name then return nil, nil end
  if isSecret(rawValue) or rawValue == nil then return nil, nil end
  local vStr = tostring(rawValue):gsub(",", ""):gsub("^%s+", ""):gsub("%s+$", "")
  if vStr == "" or vStr == "--" then return nil, nil end
  local count = tonumber(vStr)
  if type(count) ~= "number" or count < 1 then return nil, nil end
  count = math_floor(count)

  local low = strlower(name)
  for _, bad in ipairs(EXCLUDE_STAT_WORDS) do
    if low:find(bad, 1, true) then return nil, nil end
  end
  local isKill = false
  for _, good in ipairs(KILL_STAT_WORDS) do
    if low:find(good, 1, true) then isKill = true break end
  end
  if not isKill then return nil, nil end

  local EL = type(ns) == "table" and ns.RpEnemyLore
  local bossKey = EL and type(EL.matchBoss) == "function" and EL.matchBoss(name) or nil
  if not bossKey then return nil, nil end
  return bossKey, count
end

function M.seedStatistics()
  if type(GetStatisticsCategoryList) ~= "function"
    or type(GetCategoryNumAchievements) ~= "function"
    or type(GetStatistic) ~= "function"
    or type(GetAchievementInfo) ~= "function" then
    return 0
  end
  local cats = safeCall(GetStatisticsCategoryList)
  if isSecret(cats) or type(cats) ~= "table" then return 0 end
  local mem = M.db()
  local seeded = 0

  for _, catID in ipairs(cats) do
    if not isSecret(catID) and type(catID) == "number" then
      local numStats = safeNum(safeCall(GetCategoryNumAchievements, catID), 0) or 0
      for i = 1, numStats do
        -- Primary: WoW Forever 2-arg signature GetStatistic(catID, i) -> value, skip, statID
        local value, skip, statID = safeCall(GetStatistic, catID, i)
        local statName
        if not isSecret(skip) and not skip and not isSecret(statID) and type(statID) == "number" then
          local _, sname = safeCall(GetAchievementInfo, statID)
          statName = safeStr(sname)
        else
          -- Fallback: Standard 1-arg GetStatistic(statID) via GetAchievementInfo(catID, i) -> statID, statName
          local sid, sname = safeCall(GetAchievementInfo, catID, i)
          if not isSecret(sid) and type(sid) == "number" then
            statName = safeStr(sname)
            value = safeCall(GetStatistic, sid)
          end
        end
        if statName then
          local bossKey, count = M.parseBossKillStat(statName, value)
          if bossKey and count then
            local rec = bossEntry(mem, bossKey, nil)
            if count > rec.kills then
              rec.kills = count
              seeded = seeded + 1
            end
          end
        end
      end
    end
  end
  return seeded
end

function M.seedFromGame()
  M.seedStatistics()
  M.seedAttunements()
  M.readReputations()
end

-- ============================================== 2-MINUTE HARD-FIGHT MEMORY ==

local function unitHealthPct(unit)
  if type(UnitHealth) ~= "function" or type(UnitHealthMax) ~= "function" then return nil end
  local hp = safeNum(safeCall(UnitHealth, unit), nil)
  local mx = safeNum(safeCall(UnitHealthMax, unit), nil)
  if not hp or not mx or mx <= 0 then return nil end
  if hp < 0 then hp = 0 end
  return (hp / mx) * 100
end

local function isBossOrEliteTarget()
  if type(UnitExists) == "function" then
    local ex = safeCall(UnitExists, "target")
    if isSecret(ex) or not ex then return false, nil, nil end
  end
  local isP = safeCall(UnitIsPlayer, "target")
  if isSecret(isP) or isP then return false, nil, nil end
  local tName = safeStr(safeCall(UnitName, "target"))
  if not tName then return false, nil, nil end
  local EL = type(ns) == "table" and ns.RpEnemyLore
  local bKey = EL and type(EL.matchBoss) == "function" and EL.matchBoss(tName) or nil
  local cls = safeStr(safeCall(UnitClassification, "target"))
  local lvl = safeNum(safeCall(UnitLevel, "target"), nil)
  local isHard = (bKey ~= nil) or (cls == "worldboss") or (cls == "elite") or (cls == "rareelite") or (lvl == -1)
  return isHard, tName, bKey
end

local function sampleFightHealth()
  local f = M._fight
  if not f then return end
  local sp = unitHealthPct("player")
  if sp and sp < f.minSelfPct then f.minSelfPct = sp end

  local inRaid = (not isSecret(safeCall(IsInRaid))) and safeCall(IsInRaid) == true
  local inGroup = inRaid or ((not isSecret(safeCall(IsInGroup))) and safeCall(IsInGroup) == true)
  if inGroup then
    local prefix = inRaid and "raid" or "party"
    local limit = inRaid and 40 or 4
    for i = 1, limit do
      local u = prefix .. i
      local ex = safeCall(UnitExists, u)
      if not isSecret(ex) and ex then
        local isMe = safeCall(UnitIsUnit, u, "player")
        if isSecret(isMe) or not isMe then
          local gp = unitHealthPct(u)
          if gp and gp < f.minGroupPct then f.minGroupPct = gp end
        end
      end
    end
  end
end

function M.recentHardFight(windowSec, nowOverride)
  local hf = M.lastHardFight
  if type(hf) ~= "table" or type(hf.at) ~= "number" then return nil end
  local win = safeNum(windowSec, M.HARD_FIGHT_WINDOW) or M.HARD_FIGHT_WINDOW
  local t = safeNum(nowOverride, nil) or now()
  local dt = t - hf.at
  if dt >= 0 and dt <= win then return hf end
  return nil
end

-- ============================================== CONFIDENCE TIERS (/rp lore) ==

M.BOSS_EXPERIENCED_MEMORY_CHANCE = 0.50

-- Ancestral / homeland dungeon ties for live WoW Forever bosses outside Classic's 49 iconic keys.
M.FOLK_LORE_ZONES_BY_RACE = {
  nightelf = { "hyjal summit", "mount hyjal", "barrow deeps", "shen'dralas", "shendralas", "dire maul" },
  troll = { "zul'gurub", "zulgurub", "zul'farrak", "zulfarrak", "sunken temple", "atal'hakkar", "atalhakkar", "troll temple", "the drowned city", "drowned city" },
  undead = { "stratholme", "scholomance", "ruins of lordaeron", "scarlet monastery" },
  dwarf = { "blackrock", "hall of thanes", "excavation site", "uldaman" },
  tauren = { "blackmaw hold", "maraudon" },
  orc = { "blackrock spire", "blackrock mountain" },
  human = { "deadmines", "scarlet monastery", "stormwind", "stockade", "riverglades" },
  gnome = { "gnomeregan", "shaper's terrace", "shapers terrace", "uldaman" },
  skyborne = { "zephras isle", "zephras", "hyjal summit", "mount hyjal", "thendal", "shen'dar", "valanaar", "gustberry",
    "shadowgale", "skywall", "dalaran" },
}

local EXPLORE_ACHIEVEMENTS = {
  ["elwynn forest"] = 776, ["durotar"] = 728, ["the barrens"] = 750, ["barrens"] = 750,
  ["mulgore"] = 736, ["tirisfal glades"] = 768, ["dun morogh"] = 627, ["teldrassil"] = 842,
  ["ashenvale"] = 845, ["stranglethorn vale"] = 781, ["stranglethorn"] = 781,
  ["eastern plaguelands"] = 771, ["western plaguelands"] = 770, ["winterspring"] = 857,
  ["tanaris"] = 851, ["un'goro crater"] = 854, ["ungoro crater"] = 854, ["silithus"] = 856,
  ["felwood"] = 853, ["feralas"] = 849, ["burning steppes"] = 775, ["searing gorge"] = 774,
  ["duskwood"] = 778, ["hillsbrad foothills"] = 772, ["alterac mountains"] = 760,
  ["westfall"] = 802, ["redridge mountains"] = 780, ["loch modan"] = 779, ["wetlands"] = 841,
  ["badlands"] = 765, ["blasted lands"] = 766, ["swamp of sorrows"] = 782,
  ["silverpine forest"] = 769, ["stonetalon mountains"] = 847, ["thousand needles"] = 846,
  ["darkshore"] = 844, ["desolace"] = 848, ["azshara"] = 852, ["dustwallow marsh"] = 850,
  ["arathi highlands"] = 761, ["the hinterlands"] = 773, ["deadwind pass"] = 777,
}

-- Secret-safe map exploration check: live C_Map + C_MapExplorationInfo, Explore achievement, or visits >= 2.
function M.isZoneExplored(zoneInfo)
  if type(C_Map) == "table" and type(C_Map.GetBestMapForUnit) == "function"
    and type(C_MapExplorationInfo) == "table" and type(C_MapExplorationInfo.GetExploredAreaIDsAtPosition) == "function" then
    local mapID = safeNum(safeCall(C_Map.GetBestMapForUnit, "player"), nil)
    if mapID then
      local pos
      if type(C_Map.GetPlayerMapPosition) == "function" then
        local rawPos = safeCall(C_Map.GetPlayerMapPosition, mapID, "player")
        if not isSecret(rawPos) and type(rawPos) == "table" then
          pos = rawPos
        end
      else
        pos = { x = 0.5, y = 0.5 }
      end
      if pos then
        local areas = safeCall(C_MapExplorationInfo.GetExploredAreaIDsAtPosition, mapID, pos)
        if not isSecret(areas) and type(areas) == "table" and #areas > 0 then
          for i = 1, #areas do
            if not isSecret(areas[i]) and areas[i] ~= nil then
              return true
            end
          end
        end
      end
    end
  end

  if type(GetAchievementInfo) == "function" and type(zoneInfo) == "table" then
    local achID = safeNum(zoneInfo.exploreAchievementID, nil)
    if not achID then
      local zName = safeStr(zoneInfo.zone)
      if zName then
        achID = EXPLORE_ACHIEVEMENTS[strlower(zName)]
      end
    end
    if achID then
      local _, _, _, completed = safeCall(GetAchievementInfo, achID)
      if not isSecret(completed) and completed == true then
        return true
      end
    end
  end

  local zKey = zoneInfo and M.zoneKeyOf(zoneInfo) or nil
  if zKey then
    local rec = M.db().zones[zKey]
    if type(rec) == "table" and (safeNum(rec.visits, 0) or 0) >= 2 then
      return true
    end
  end
  return false
end

M.FOLK_LORE_BY_RACE = {
  troll = { mandokir = true, hakkar = true, eranikus = true },
  orc = { rend = true, drakkisath = true, kazzak = true },
  tauren = { theradras = true, smite = true },
  undead = { rivendare = true, gandling = true, arugal = true, kelthuzad = true, morladim = true, herod = true, mograine_whitemane = true },
  dwarf = { thaurissan = true, archaedas = true, ragnaros = true, majordomo = true },
  gnome = { archaedas = true, thaurissan = true },
  nightelf = { eranikus = true, nightmare_dragon = true, ossirian = true, azuregos = true },
  human = { vancleef = true, hogger = true, stitches = true, morladim = true, herod = true, mograine_whitemane = true, onyxia = true },
  skyborne = { azuregos = true, nightmare_dragon = true },
}

local SCHOLAR_BY_CLASS = {
  MAGE = {
    azuregos = true, shazzrah = true, arugal = true, gandling = true,
    kelthuzad = true, sapphiron = true, kazzak = true,
  },
  WARLOCK = {
    kazzak = true, gandling = true, kelthuzad = true, cthun = true, hakkar = true, arugal = true,
  },
  PRIEST = {
    rivendare = true, gandling = true, kelthuzad = true, heigan = true, loatheb = true,
    morladim = true, mograine_whitemane = true, cthun = true,
  },
  DRUID = { eranikus = true, nightmare_dragon = true, theradras = true, ossirian = true },
  SHAMAN = { ragnaros = true, garr = true, geddon = true, theradras = true, ossirian = true },
  PALADIN = { rivendare = true, kelthuzad = true, morladim = true, mograine_whitemane = true, kazzak = true },
}

local function raceKeyOf(who)
  local RWL = type(ns) == "table" and ns.RpRaceWorldLore
  if RWL and type(RWL.raceKey) == "function" then
    return RWL.raceKey(who)
  end
  if type(who) ~= "table" then return nil end
  if type(who.race) == "string" and who.race ~= "" and who.race ~= "plain" then
    return strlower(who.race)
  end
  if type(who.raceName) == "string" and who.raceName ~= "" then
    return strlower(who.raceName):gsub("[^a-z]", "")
  end
  return nil
end

-- Returns tier ("veteran", "grudge", "blooded", "folk_lore", "scholar", "unproven") and boss record.
local function matchesFolkLoreZone(rk, enemyInfo, zoneInfo)
  local terms = rk and M.FOLK_LORE_ZONES_BY_RACE[rk]
  if type(terms) ~= "table" then return false end
  local hay = {}
  if type(enemyInfo) == "table" then
    local ez = safeStr(enemyInfo.zone)
    if ez then hay[#hay + 1] = strlower(ez) end
  end
  if type(zoneInfo) == "table" then
    for _, field in ipairs({ "zone", "subZone", "minimapZone" }) do
      local zs = safeStr(zoneInfo[field])
      if zs then hay[#hay + 1] = strlower(zs) end
    end
  elseif type(zoneInfo) == "string" then
    local zs = safeStr(zoneInfo)
    if zs then hay[#hay + 1] = strlower(zs) end
  end
  for _, text in ipairs(hay) do
    for _, term in ipairs(terms) do
      if text:find(term, 1, true) then return true end
    end
  end
  return false
end

function M.bossTier(bossKey, who, enemyInfo, zoneInfo)
  local mem = M.db()
  local rec = bossKey and mem.bosses[bossKey] or nil
  local kills = rec and safeNum(rec.kills, 0) or 0
  local wipes = rec and safeNum(rec.wipes, 0) or 0
  local attuned = M.isBossAttuned(bossKey)

  if kills >= 3 or (attuned and kills >= 1) then
    return "veteran", rec
  end
  if wipes >= 2 and kills == 0 then
    return "grudge", rec
  end
  if kills >= 1 or wipes >= 1 then
    return "blooded", rec
  end

  local rk = raceKeyOf(who)
  if rk and ((bossKey and M.FOLK_LORE_BY_RACE[rk] and M.FOLK_LORE_BY_RACE[rk][bossKey]) or matchesFolkLoreZone(rk, enemyInfo, zoneInfo)) then
    return "folk_lore", rec
  end

  local cls = type(who) == "table" and type(who.class) == "string" and strupper(who.class) or nil
  if cls and SCHOLAR_BY_CLASS[cls] then
    if bossKey and SCHOLAR_BY_CLASS[cls][bossKey] then
      return "scholar", rec
    end
    local ct = type(enemyInfo) == "table" and type(enemyInfo.creatureType) == "string" and strlower(enemyInfo.creatureType) or nil
    if (cls == "MAGE" or cls == "WARLOCK" or cls == "PRIEST") and (ct == "undead" or ct == "demon") then
      -- Only apply scholar creature-type exception for unknown/non-iconic bosses, preserving iconic boss callouts.
      local EL = type(ns) == "table" and ns.RpEnemyLore
      local isIconic = bossKey and EL and type(EL.BOSSES) == "table" and EL.BOSSES[bossKey] ~= nil
      if not isIconic then
        return "scholar", rec
      end
    end
  end

  return "unproven", rec
end

-- Returns tier ("veteran", "blooded", "unproven") and zone record.
function M.zoneTier(zoneKey, who, zoneInfo)
  local mem = M.db()
  local rec = zoneKey and mem.zones[zoneKey] or nil
  local visits = rec and safeNum(rec.visits, 0) or 0
  local deaths = rec and safeNum(rec.deaths, 0) or 0
  local attuned = M.isZoneAttuned(zoneKey)
  local rep = zoneInfo and M.zoneReputation(zoneInfo) or nil

  if visits >= 5 or deaths >= 3 or attuned or (rep and rep.standing >= 7) then
    return "veteran", rec
  end
  local RWL = type(ns) == "table" and ns.RpRaceWorldLore
  if visits >= 2 or deaths >= 1 or (zoneInfo and ((RWL and type(RWL.isHomeland) == "function" and RWL.isHomeland(who, zoneInfo)) or M.isZoneExplored(zoneInfo))) then
    return "blooded", rec
  end
  return "unproven", rec
end

-- ======================================= LIVED-EXPERIENCE LORE LINES (234) ==
-- 6 boss tiers x 13 voices x 2 lines = 156 lines (all %t, indoor-safe, 7-bit ASCII, gender-neutral).
-- 3 place tiers x 13 voices x 2 lines = 78 lines (all {zone}, no %t, indoor-safe, 7-bit ASCII, gender-neutral).

M.BOSS_LORE = {
  veteran = {
    honorable = {
      { "emote", "salutes cleanly toward %t with quiet certainty. \"I have felled %t before. Hold the formation, respect every cue, and victory is ours again.\"", "SALUTE" },
      { "say", "We know %t's measure from past victories, {pal}. Discipline beats this foe every time.", "POINT" },
    },
    boisterous = {
      { "emote", "grins wide and cracks the knuckles facing %t. \"Hah! Old friend %t again! We have flattened this brute before and we are doing it twice as fast today!\"", "ROAR" },
      { "say", "Remember how loud %t dropped last time, {pal}? Same plan: hit hard and collect the loot!", "CHEER" },
    },
    mystic = {
      { "emote", "watches %t with calm mastery. \"I have unraveled %t's pattern in battles past. Read the rhythm and step cleanly through every snare.\"", "NOD" },
      { "say", "Nothing in %t's repertoire is hidden from me anymore. Stay poised and break the sequence.", "POINT" },
    },
    cunning = {
      { "say", "I know every dirty trick %t carries from past clears. Keep positions sharp and this turns into an easy payday.", "POINT" },
      { "emote", "taps the hilt knowingly while eyeing %t. \"Been here, looted %t, kept the scars. Play it clean and we walk out rich.\"", "NOD" },
    },
    grim = {
      { "emote", "levels an unblinking stare at %t. \"I have put %t in the dirt before. Stay focused - arrogance is the only thing that kills veterans here.\"", "NOD" },
      { "say", "We already proved %t bleeds. Execute the fundamentals and finish it.", "POINT" },
    },
    jovial = {
      { "emote", "waves cheerfully across the room at %t. \"Look who is back for another round, {pal}! We know %t's dance steps by heart by now!\"", "CHEER" },
      { "say", "Classic rematch with %t! Keep your boots moving and let us make this our cleanest kill yet!", "POINT" },
    },
    spiritual = {
      { "emote", "inclines the head steadily toward %t. \"By {spirits}, we have overcome %t before. Carry that calm wisdom into the clash once more.\"", "NOD" },
      { "say", "Past trials against %t taught us patience and unity. May {spirits} guide our hands again.", "SALUTE" },
    },
    explorer = {
      { "emote", "flips open a dog-eared field journal facing %t. \"Oh, I have mapped %t's whole pattern from past expeditions! Follow my markers!\"", "POINT" },
      { "say", "We have charted %t's every move before, {pal} - watch the big cues and enjoy the rematch!", "CHEER" },
    },
    refined = {
      { "emote", "adjusts a cuff with effortless poise facing %t. \"Ah, %t once more. We are thoroughly acquainted with its dreary tricks.\"", "NOD" },
      { "say", "Having dispatched %t before, {pal}, one hardly expects surprises. Let us conclude this with grace.", "SALUTE" },
    },
    eccentric = {
      { "emote", "taps a wildly annotated notebook aimed at %t. \"Aha! Specimen %t! I already diagrammed its tantrum frequency three visits ago!\"", "POINT" },
      { "say", "Oh, I know %t's wobble physics by heart, {pal} - dodge the sparkly bits and collect the shiny science!", "CHEER" },
    },
    zealous = {
      { "emote", "raises a blazing gaze upon %t. \"We have cast %t down before! Rise with righteous fire and break it anew!\"", "ROAR" },
      { "say", "%t has already tasted our judgment, {pal}. Strike with fierce ardor and finish this crusade!", "POINT" },
    },
    grizzled = {
      { "emote", "spits once and squares up on %t. \"Put %t down plenty of times. Same drills, no heroics, clean kill.\"", "NOD" },
      { "say", "Know %t's moves cold, {pal}. Stick to basics and drop it.", "POINT" },
    },
    humble = {
      { "emote", "offers a gentle, steady nod facing %t. \"We have come through %t's fight together before, {pal}. Stay close and we will manage kindly.\"", "BOW" },
      { "say", "Past runs taught us what %t can do, {pal}. Watch out for one another and we will be fine.", "NOD" },
    },
  },
  grudge = {
    honorable = {
      { "emote", "grips steel tightly facing %t. \"%t has broken our line more than once, yet we stand unbroken. Today we settle that debt with honor!\"", "SALUTE" },
      { "say", "We owe %t a reckoning for past falls, {pal}. Tighten every call and end this streak right now.", "POINT" },
    },
    boisterous = {
      { "emote", "bellows fiercely across the floor at %t. \"YOU AGAIN, %t! You owe me a pile of repair gold and I am collecting with interest tonight!\"", "ROAR" },
      { "say", "No more wiping to %t, {pal}! Patch the sloppy spots and knock that grin straight off its face!", "ROAR" },
    },
    mystic = {
      { "emote", "narrows the eyes at %t's aura. \"Defeat by %t carved hard lessons into memory. Now we see the flaw in its craft - strike true.\"", "NOD" },
      { "say", "%t humbled us before, yet every failed pull revealed another seam. Today the pattern breaks.", "POINT" },
    },
    cunning = {
      { "say", "%t has cost me enough repair bills to buy a mount. Respect the lethal cues this time and let us finally cash in.", "POINT" },
      { "emote", "eyes %t with razor focus. \"Twice burned by %t, never thrice. Tight kicks, clean footing, zero greed.\"", "NOD" },
    },
    grim = {
      { "emote", "plants the boots firmly facing %t. \"%t buried us before. Remember exactly what killed us and do not repeat it.\"", "NOD" },
      { "say", "This one is personal. %t does not leave us on the floor again.", "POINT" },
    },
    jovial = {
      { "emote", "rolls both shoulders and points at %t with fiery cheer. \"Third time is the charm on %t, {pal}! Let us turn all those repair bills into a victory story!\"", "CHEER" },
      { "say", "Alright %t, we practiced enough on the floor! Time to show you we learned every single trick!", "POINT" },
    },
    spiritual = {
      { "emote", "breathes deep while facing %t. \"Past falls to %t tested our resolve. May {spirits} turn old wounds into iron clarity today.\"", "NOD" },
      { "say", "Even bitter defeats against %t were teachers, {pal}. Stand united and let {spirits} carry us past this wall.", "SALUTE" },
    },
    explorer = {
      { "emote", "circles a red smudge on a trail map facing %t. \"%t sent our last expedition packing! Time to finish that trail note with a victory!\"", "POINT" },
      { "say", "We have a score to settle with %t, {pal} - every wipe taught us the route past it!", "CHEER" },
    },
    refined = {
      { "emote", "arches a cool brow toward %t. \"%t has already proven terribly rude twice over. Tonight we correct its manners permanently.\"", "NOD" },
      { "say", "One tolerates only so much insolence from %t, {pal}. Keep composure immaculate and settle the ledger.", "SALUTE" },
    },
    eccentric = {
      { "emote", "shakes a singed quill at %t. \"%t ruined two perfectly good hypotheses! Hold still while we test victory theory number three!\"", "POINT" },
      { "say", "My goggles are STILL crooked from %t's last ambush, {pal} - let us invert its luck right now!", "ROAR" },
    },
    zealous = {
      { "emote", "points sternly at %t with fierce resolve. \"%t dared defy our banner twice! By sacred fire, this tyrant falls tonight!\"", "ROAR" },
      { "say", "No more setbacks before %t, {pal}! Burn away doubt and deliver overdue reckoning!", "POINT" },
    },
    grizzled = {
      { "emote", "tightens the straps staring down %t. \"%t put us in the dirt twice. Learn from the bruises and finish it.\"", "NOD" },
      { "say", "Owe %t a proper payback, {pal}. Tight pulls, no sloppy feet.", "POINT" },
    },
    humble = {
      { "emote", "takes a calm, determined breath facing %t. \"%t bested us before, yet we are wiser now, {pal}. Together we can get past this.\"", "NOD" },
      { "say", "We stumbled against %t earlier, {pal}, so let us look after each other closely and win this time.", "BOW" },
    },
  },
  blooded = {
    honorable = {
      { "emote", "raises a watchful hand toward %t. \"I have traded blows with %t before. Respect its tempo, keep our spacing clean, and stay alert.\"", "POINT" },
      { "say", "I remember the sting of %t's opening moves, {pal}. Stay disciplined and we have this.", "SALUTE" },
    },
    boisterous = {
      { "emote", "slaps a fist into an open palm facing %t. \"Hey, I tangled with %t before! Hits like a runaway ram, so keep your heels nimble!\"", "ROAR" },
      { "say", "Got a taste of %t last run, {pal} - loud, mean, and totally beatable once we lock in!", "CHEER" },
    },
    mystic = {
      { "emote", "recalls the cadence of %t's strikes. \"One prior clash with %t was enough to read its pulse. Watch the sudden shifts and stay centered.\"", "NOD" },
      { "say", "I have felt %t's power firsthand. Do not let the first surge catch anyone off balance.", "POINT" },
    },
    cunning = {
      { "say", "Fought %t once already - enough to know where the traps hide. Stay sharp on transitions and keep cooldowns smart.", "POINT" },
      { "emote", "nods sharply toward %t. \"I have seen %t's opener before. Play clean and do not hand it free kills.\"", "NOD" },
    },
    grim = {
      { "emote", "checks the weapon edge while sizing up %t. \"Crossed blades with %t once. It hits hard when people get sloppy. Stay tight.\"", "NOD" },
      { "say", "I know just enough about %t to respect it. Keep healers safe and focus.", "POINT" },
    },
    jovial = {
      { "emote", "points at %t with a knowing grin. \"Oh, I remember %t! Keeps you on your toes, {pal}, so stay bouncy and watch the big hits!\"", "POINT" },
      { "say", "Round two with %t! We already got the introductions out of the way - now let us win!", "CHEER" },
    },
    spiritual = {
      { "emote", "steadies the breath facing %t. \"Having met %t once before, I counsel patience. Let {spirits} steady our hearts through every surge.\"", "NOD" },
      { "say", "My first encounter with %t proved its fierceness. Watch over one another and move as one.", "POINT" },
    },
    explorer = {
      { "emote", "checks a fresh sketch while sizing up %t. \"Oh! I tangled with %t once before - hits fast, so keep your footing nimble, {pal}!\"", "POINT" },
      { "say", "Had one lively run-in with %t already, {pal} - watch its opening surge and we can topple it!", "CHEER" },
    },
    refined = {
      { "emote", "observes %t with polished recollection. \"One prior exchange with %t sufficed to note its crude vigor. Maintain proper spacing.\"", "NOD" },
      { "say", "I have crossed paths with %t once before, {pal}; brisk discipline keeps its temper well contained.", "SALUTE" },
    },
    eccentric = {
      { "emote", "snaps both fingers grinning at %t. \"Oh! I remember %t's loud bursts! Almost singed my eyebrows last run - watch the sparks!\"", "POINT" },
      { "say", "Met %t once already, {pal} - fascinatingly chaotic, wildly loud, and totally beatable!", "CHUCKLE" },
    },
    zealous = {
      { "emote", "sets a resolute stance facing %t. \"I have tested %t's fury once before! Stand firm in conviction and break its charge!\"", "ROAR" },
      { "say", "Having clashed with %t once, {pal}, I know its wrath - answer it with fiercer resolve!", "POINT" },
    },
    grizzled = {
      { "emote", "rolls a scarred shoulder eyeing %t. \"Traded licks with %t once. Hits hard if you blink. Stay tight.\"", "NOD" },
      { "say", "Seen %t's opening swing before, {pal}. Respect it and stay upright.", "POINT" },
    },
    humble = {
      { "emote", "glances gently around the group facing %t. \"I met %t once before, {pal}, and it hits quite hard. Let us watch our spacing carefully.\"", "NOD" },
      { "say", "From my first clash with %t, {pal}, staying steady and helping each other makes all the difference.", "BOW" },
    },
  },
  folk_lore = {
    honorable = {
      { "emote", "raises a proud salute facing %t. \"Our elders spoke of %t in the halls of {home}. Even before first steel, {folk} know what malice stands here.\"", "SALUTE" },
      { "say", "Songs of {folk} have warned of %t for generations. We meet an old legend with steady steel.", "POINT" },
    },
    boisterous = {
      { "emote", "grins fiercely at %t. \"Every child of {home} grew up hearing tall tales about %t! Wait till {folk} hear we actually fought it!\"", "ROAR" },
      { "say", "Ha! %t straight out of our old {folk} war stories! Let us give the bards a fresh ending!", "CHEER" },
    },
    mystic = {
      { "emote", "murmurs an old phrase in {tongue} while studying %t. \"The chronicles of {home} named %t long ago. Tread with reverence and sharp wards.\"", "NOD" },
      { "say", "Old {folk} lore remembers %t's shadow well. Listen to the warnings handed down by our elders.", "POINT" },
    },
    cunning = {
      { "say", "I have never fought %t myself, yet every scout from {home} knows its name. Treat old {folk} warnings as survival tips.", "POINT" },
      { "emote", "tilts the head studying %t. \"Heard plenty of {folk} stories about %t - the smart ones always mention dodging first.\"", "NOD" },
    },
    grim = {
      { "emote", "stares hard at %t. \"Our elders in {home} never spoke %t's name lightly. Whatever the tales say, expect worse.\"", "NOD" },
      { "say", "{Folk} remember %t in blood and ash. Keep your guard up.", "POINT" },
    },
    jovial = {
      { "emote", "eyes %t with bright fascination. \"Whoa - the real %t from all those {home} stories, {pal}! Bet it is even uglier up close than the elders said!\"", "POINT" },
      { "say", "Never thought I would meet %t in person after hearing {folk} tales all my life! Let us win this!", "CHEER" },
    },
    spiritual = {
      { "emote", "bows the head briefly while regarding %t. \"The old chants of {folk} speak of %t's dark legacy. May {spirits} shield us as lore turns real.\"", "NOD" },
      { "say", "Ancestral memory of {home} warns us against %t. Walk with {spirits} and hold steadfast.", "SALUTE" },
    },
    explorer = {
      { "emote", "gasps with bright wonder facing %t. \"No way - the real %t from the old {home} legends! Wait till I write this entry up!\"", "POINT" },
      { "say", "Every traveler from {home} heard {folk} tales of %t, {pal} - seeing it live is incredible!", "CHEER" },
    },
    refined = {
      { "emote", "inclines the chin coolly toward %t. \"The histories of {home} spoke of %t in hushed salons. Far less imposing in person.\"", "NOD" },
      { "say", "Old {folk} annals warned of %t, {pal}. Naturally, our poise shall outshine mere folklore.", "SALUTE" },
    },
    eccentric = {
      { "emote", "bounces eagerly while squinting at %t. \"OH! %t from the old {home} bedtime stories! Wonder if it drops antique souvenirs!\"", "POINT" },
      { "say", "I heard {folk} rumors about %t since forever, {pal} - let us poke the legend and take notes!", "CHUCKLE" },
    },
    zealous = {
      { "emote", "lifts a fervent hand toward %t. \"The chronicles of {home} named %t a scourge upon {folk}! Today we answer history in fire!\"", "ROAR" },
      { "say", "{Folk} remembered %t's shadow for ages, {pal} - strike hard and end that dark tale!", "POINT" },
    },
    grizzled = {
      { "emote", "grunts low sizing up %t. \"Old {folk} stories from {home} warned about %t. Tales usually leave out the worst bites.\"", "NOD" },
      { "say", "Grew up hearing {home} warnings about %t, {pal}. Keep your guard high.", "POINT" },
    },
    humble = {
      { "emote", "gazes at %t with quiet awe. \"Our elders in {home} spoke softly of %t, {pal}. May we honor {folk} by standing bravely together.\"", "BOW" },
      { "say", "I only ever knew %t from {folk} stories, {pal}. Thank goodness I have fine friends beside me now.", "NOD" },
    },
  },
  scholar = {
    honorable = {
      { "emote", "points crisply at %t. \"My studies of forbidden lore documented %t well. Expect potent magic, disciplined counters, and swift disruption.\"", "POINT" },
      { "say", "Though I face %t for the first time, my order's texts mapped its dark arts. Watch every cast!", "SALUTE" },
    },
    boisterous = {
      { "emote", "taps a temple and grins at %t. \"Hah! Read three dusty chapters on %t! Big fancy spells, zero manners - let us interrupt it into next week!\"", "CHEER" },
      { "say", "All those late-night tomes finally paid off, {pal} - I know the exact dark magic %t is brewing!", "ROAR" },
    },
    mystic = {
      { "emote", "traces a luminous sigil while reading %t's aura. \"Grimoires spoke of %t's resonance. Prepare wards, break its invocations, and stay unshaken.\"", "NOD" },
      { "say", "I have studied %t's craft in ancient manuscripts. Respect the weave around it and counter with precision.", "POINT" },
    },
    cunning = {
      { "say", "Never traded blows with %t yet, though my spellbooks flag it bright red. Watch the cast bars and strip any dark buffs fast.", "POINT" },
      { "emote", "scans %t with scholarly sharpness. \"Textbook arcane peril in %t. Kick the big casts and keep cleanses rolling.\"", "NOD" },
    },
    grim = {
      { "emote", "studies the dark currents curling off %t. \"The archives warn that %t shreds careless casters. Interrupt fast and keep wards tight.\"", "NOD" },
      { "say", "I know %t from the forbidden ledgers. Do not let a single major invocation finish.", "POINT" },
    },
    jovial = {
      { "emote", "grins brightly while pointing at %t. \"Hey, I actually studied %t in the library, {pal}! Pop quiz: dodge the glowy stuff and kick the big casts!\"", "POINT" },
      { "say", "Straight off page forty of the monster grimoire - it is %t! Let us test theory against practice!", "CHEER" },
    },
    spiritual = {
      { "emote", "raises a calm ward facing %t. \"Sacred and arcane chronicles alike warn of %t's shadow. Cleanse swiftly and trust {spirits} to anchor us.\"", "NOD" },
      { "say", "My studies prepared my spirit for %t's dark craft. Stay mindful of curses and stand united.", "POINT" },
    },
    explorer = {
      { "emote", "flips excitedly to a bookmarked sketch of %t. \"Hey, I read field monographs on %t! Watch the big casts and keep moving!\"", "POINT" },
      { "say", "My study notes flagged %t's arcane tricks, {pal} - interrupt the heavy spells and stay nimble!", "CHEER" },
    },
    refined = {
      { "emote", "inspects %t with crisp scholarly poise. \"The academy treatises catalogued %t's crude sorcery thoroughly. Disrupt its chants cleanly.\"", "NOD" },
      { "say", "Our order's archives detailed %t's dark craft, {pal}. Precision and swift counters will prevail.", "SALUTE" },
    },
    eccentric = {
      { "emote", "waves a scribbled diagram at %t. \"EUREKA! Chapter nine warned about %t's weird flux! Kick the glowy casts before things go pop!\"", "POINT" },
      { "say", "I memorized three dusty footnotes on %t, {pal} - expect wild magic and interrupt everything shiny!", "CHUCKLE" },
    },
    zealous = {
      { "emote", "points boldly at %t's dark aura. \"The sacred archives exposed %t's forbidden arts! Shatter its foul spells and purge this room!\"", "ROAR" },
      { "say", "Study armed us against %t's heresy, {pal}! Break every dark cast without hesitation!", "POINT" },
    },
    grizzled = {
      { "emote", "eyes the crackling glare around %t. \"Read the order's briefings on %t. Nasty spells. Kick fast or eat dirt.\"", "NOD" },
      { "say", "Archives say %t shreds careless casters, {pal}. Interrupts first, questions later.", "POINT" },
    },
    humble = {
      { "emote", "recalls old studies with a calm nod toward %t. \"My books warned gently of %t's magic, {pal}. Let us interrupt what we can and stay safe.\"", "NOD" },
      { "say", "I read a little about %t in my studies, {pal} - watching its big casts should keep everyone whole.", "BOW" },
    },
  },
  unproven = {
    honorable = {
      { "emote", "levels a steady gaze at %t. \"I have not crossed blades with %t before. Test its opening carefully, protect our healers, and adapt fast.\"", "POINT" },
      { "say", "First time facing %t, {pal} - let caution and sharp teamwork guide our opening.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins boldly at %t. \"Never met %t before! Means fresh glory and fresh stories when we knock it flat!\"", "ROAR" },
      { "say", "First scrap with %t, {pal}! Keep your chin tucked and see how hard this beast swings!", "CHEER" },
    },
    mystic = {
      { "emote", "reads the unfamiliar currents swirling around %t. \"An untested adversary stands in %t. Observe the first pulse before committing everything.\"", "NOD" },
      { "say", "%t is new to my eyes. Stay measured and read its magic as the battle unfolds.", "POINT" },
    },
    cunning = {
      { "say", "No personal notes on %t yet, so expect dirty tricks: watch cleaves, interrupt casts, and leave room to pivot.", "POINT" },
      { "emote", "sizes up %t carefully. \"Fresh mark in %t. Keep eyes peeled for surprise bursts.\"", "NOD" },
    },
    grim = {
      { "emote", "eyes %t without blinking. \"Never fought %t. Assume it kills the sloppy and play clean from second one.\"", "NOD" },
      { "say", "Uncharted fight against %t. Stay sharp and watch the floor.", "POINT" },
    },
    jovial = {
      { "emote", "points eagerly at %t. \"Brand-new challenger in %t, {pal}! Let us keep light on our feet and see what tricks it packed!\"", "POINT" },
      { "say", "First time meeting %t! Hope there is shiny loot to match that scary grin!", "CHEER" },
    },
    spiritual = {
      { "emote", "centers the breath while observing %t. \"We meet %t for the first time. May {spirits} grant us swift insight and steady hands.\"", "NOD" },
      { "say", "Though %t is unknown to my path, {spirits} walk beside us. Step forward with calm eyes.", "POINT" },
    },
    explorer = {
      { "emote", "leans forward with sparkling curiosity facing %t. \"Ooh, an uncharted encounter with %t! Let us read its first move and make history!\"", "POINT" },
      { "say", "Brand-new discovery in %t, {pal}! Stay sharp, watch every cue, and see what it can do!", "CHEER" },
    },
    refined = {
      { "emote", "appraises %t with measured elegance. \"We have not yet been formally introduced to %t. Observe its opening with utmost poise.\"", "NOD" },
      { "say", "%t is a novel acquaintance, {pal}. A prudent opening reveals far more than rash haste.", "SALUTE" },
    },
    eccentric = {
      { "emote", "squints excitedly through imaginary spectacles at %t. \"Ooh, a mystery boss! Wonder how many surprise tricks %t hid up its sleeves!\"", "POINT" },
      { "say", "Never seen %t before, {pal}! Fresh data, wild guesses, and hopefully fabulous loot!", "CHUCKLE" },
    },
    zealous = {
      { "emote", "steps forward boldly facing %t. \"Unknown or legendary, %t still stands in our righteous path! Test its might and cast it down!\"", "ROAR" },
      { "say", "First clash with %t, {pal} - let fierce courage answer whatever tricks it unleashes!", "POINT" },
    },
    grizzled = {
      { "emote", "sizes up %t with a weathered squint. \"Never fought %t. Treat it like it hits twice as hard as it looks.\"", "NOD" },
      { "say", "New target in %t, {pal}. Watch the floor, guard healers, adapt fast.", "POINT" },
    },
    humble = {
      { "emote", "offers a warm, steady glance to the team facing %t. \"I have not met %t before, {pal}. Let us take it carefully and look out for one another.\"", "BOW" },
      { "say", "First time facing %t for me, {pal} - glad to be learning alongside such kind company.", "NOD" },
    },
  },
}

M.PLACE_LORE = {
  veteran = {
    honorable = {
      { "emote", "surveys {zone} with a veteran's calm eye. \"I have walked {zone} many times over. Every corner holds a lesson earned in steel.\"", "SALUTE" },
      { "say", "{Zone} holds few secrets from me now, {pal}. Follow steady lines and watch the familiar choke points.", "NOD" },
    },
    boisterous = {
      { "emote", "laughs warmly while glancing around {zone}. \"Haha, {zone} practically has my bootprints carved into the stone by now!\"", "CHEER" },
      { "say", "Back in {zone} again, {pal}! I know every ambush spot and shortcut in this whole place!", "ROAR" },
    },
    mystic = {
      { "emote", "traces the familiar echoes lingering across {zone}. \"Many journeys through {zone} have tuned my senses to its pulse. Nothing here surprises me.\"", "NOD" },
      { "say", "I have walked {zone} enough times to hear its warnings before trouble even stirs.", "NOD" },
    },
    cunning = {
      { "say", "Ran {zone} so many times I could map the patrols blindfolded. Stick close and we dodge every pricey mistake.", "NOD" },
      { "emote", "glances knowingly across {zone}. \"Old stomping grounds here in {zone}. Watch the corners I still have scars from.\"", "CHUCKLE" },
    },
    grim = {
      { "emote", "scans {zone} with quiet familiarity. \"I have bled in {zone} enough times to know every trap by heart. Stay tight.\"", "NOD" },
      { "say", "{Zone} punishes comfort, even for veterans. Keep your eyes up.", "NOD" },
    },
    jovial = {
      { "emote", "gestures around {zone} like a proud tour guide. \"Welcome back to {zone}, {pal}! Practically my second home after all these visits!\"", "WAVE" },
      { "say", "Oh, I know {zone} like the back of my hand! Stick with me and we will cruise right through!", "CHEER" },
    },
    spiritual = {
      { "emote", "bows gently in quiet recognition of {zone}. \"Many steps have brought me back to {zone}. May {spirits} honor the wisdom we gathered here.\"", "BOW" },
      { "say", "Long memory ties my path to {zone}. Walk mindfully, {pal}, and heed what these stones teach.", "NOD" },
    },
    explorer = {
      { "emote", "unrolls a well-worn chart of {zone} with a proud grin. \"I have mapped every passage and shortcut in {zone}! Stick with your guide!\"", "WAVE" },
      { "say", "Know {zone} down to the last mossy turn, {pal} - let me show you the smoothest route!", "CHEER" },
    },
    refined = {
      { "emote", "glances smoothly across the familiar halls of {zone}. \"I know {zone} rather intimately by now. Every dreary ambush sits right where expected.\"", "NOD" },
      { "say", "{Zone} holds no surprises left for a seasoned guest, {pal}. Proceed with effortless poise.", "SALUTE" },
    },
    eccentric = {
      { "emote", "taps a compass spinning merrily inside {zone}. \"Oh, I practically own a reserved corner in {zone}! Even the rocks recognize my boots!\"", "CHUCKLE" },
      { "say", "Mapped {zone} upside-down and backwards, {pal} - mind the wobbly tiles and the sneaky patrols!", "WAVE" },
    },
    zealous = {
      { "emote", "surveys {zone} with fierce, seasoned pride. \"Many campaigns have carried our banner across {zone}! March onward in unshaken triumph!\"", "SALUTE" },
      { "say", "We have conquered {zone} time and again, {pal}. Let every hall remember our resolve!", "ROAR" },
    },
    grizzled = {
      { "emote", "scans the corners of {zone} with practiced eyes. \"Walked {zone} enough to know where every bad pull hides. Stay sharp.\"", "NOD" },
      { "say", "Been through {zone} plenty, {pal}. Watch the choke points and keep moving.", "NOD" },
    },
    humble = {
      { "emote", "smiles warmly around {zone}. \"I have walked {zone} many times before, {pal}. Happy to share the safer paths if it helps.\"", "BOW" },
      { "say", "Many journeys brought me through {zone}, {pal}. Stay close and we will navigate it gently.", "NOD" },
    },
  },
  blooded = {
    honorable = {
      { "emote", "looks down the path of {zone} with measured recall. \"I have trodden {zone} before - enough to respect its hazards and keep formation crisp.\"", "NOD" },
      { "say", "My earlier visits to {zone} taught me not to rush. Watch our spacing, {pal}.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins as {zone} opens ahead. \"Been through {zone} a time or two already! Rough corners, good fights, and plenty of excitement!\"", "CHEER" },
      { "say", "I remember {zone} from before, {pal} - keeps your boots busy and your weapons warm!", "ROAR" },
    },
    mystic = {
      { "emote", "listens to the familiar hush of {zone}. \"I recognize the weight in {zone}'s air from earlier travels. Stay watchful as the shadows shift.\"", "NOD" },
      { "say", "Prior steps through {zone} left sharp impressions. Keep wards ready and move deliberately.", "NOD" },
    },
    cunning = {
      { "say", "Been in {zone} before - learned a couple hard lessons on those turns. Keep patrols spotted and we stay ahead.", "NOD" },
      { "emote", "eyes the layout of {zone} carefully. \"Recognize this stretch of {zone}. Do not trust quiet corners.\"", "CHUCKLE" },
    },
    grim = {
      { "emote", "checks the flanks along {zone}. \"Walked {zone} before. It has teeth if you get careless. Keep moving clean.\"", "NOD" },
      { "say", "I remember how fast {zone} turns ugly. Stay sharp.", "NOD" },
    },
    jovial = {
      { "emote", "smiles in recognition across {zone}. \"Hey, I remember {zone}! Last time kept things lively, {pal}, so keep your eyes open!\"", "WAVE" },
      { "say", "Back in {zone} for another tour! Already know a few of its tricks this time around!", "CHEER" },
    },
    spiritual = {
      { "emote", "pauses with calm awareness inside {zone}. \"Earlier journeys through {zone} tempered my footing. May {spirits} guide us safely onward.\"", "NOD" },
      { "say", "I remember the trials of {zone} well enough to tread gently. Stay close, {pal}.", "BOW" },
    },
    explorer = {
      { "emote", "points excitedly down a familiar corridor of {zone}. \"Hey, I have trekked {zone} before! Watch the sneaky bends ahead, {pal}!\"", "POINT" },
      { "say", "Been through {zone} once or twice already, {pal} - still plenty of adventure tucked in its corners!", "CHEER" },
    },
    refined = {
      { "emote", "surveys {zone} with calm recognition. \"Earlier visits to {zone} taught one where the rougher corners lie. Keep spacing civil.\"", "NOD" },
      { "say", "I recall {zone}'s hazards well enough from prior travels, {pal}. Measured steps serve best.", "SALUTE" },
    },
    eccentric = {
      { "emote", "squints cheerfully around {zone}. \"Ooh, I remember {zone}! Last trip left soot on my cloak and a marvelous story in my pack!\"", "CHUCKLE" },
      { "say", "Visited {zone} before, {pal} - watch the tricky corners where trouble likes to bounce out!", "WAVE" },
    },
    zealous = {
      { "emote", "nods sternly along the stretch of {zone}. \"Past trials in {zone} forged our grit! Advance with steady hearts and bright steel!\"", "SALUTE" },
      { "say", "I know the bite of {zone} from earlier marches, {pal} - press forward and hold firm!", "ROAR" },
    },
    grizzled = {
      { "emote", "checks the angles along {zone}. \"Ran {zone} before. Gets messy quick if folks wander. Stick tight.\"", "NOD" },
      { "say", "Remember {zone} well enough, {pal}. Keep corners clean and eyes up.", "NOD" },
    },
    humble = {
      { "emote", "looks gently ahead through {zone}. \"I walked {zone} once before, {pal}, so I remember a few tricky spots. Let us look after each other.\"", "BOW" },
      { "say", "Earlier steps in {zone} taught me to stay careful, {pal}. Glad we are walking it together.", "NOD" },
    },
  },
  unproven = {
    honorable = {
      { "emote", "scans {zone} with keen first-time focus. \"Fresh ground lies before us in {zone}. Scout carefully and guard each flank.\"", "POINT" },
      { "say", "My first march through {zone}, {pal}. Stay disciplined and read every turn ahead.", "SALUTE" },
    },
    boisterous = {
      { "emote", "looks around {zone} with eager energy. \"First time setting boot in {zone}! Let us see what kind of trouble lives here!\"", "CHEER" },
      { "say", "Brand-new ground in {zone}, {pal}! Eyes wide and packs tight for adventure!", "CHEER" },
    },
    mystic = {
      { "emote", "studies the unfamiliar aura of {zone}. \"These stones of {zone} are new to my path. Step lightly and read every omen.\"", "NOD" },
      { "say", "{Zone} is uncharted to my eyes. Observe closely before disturbing what sleeps here.", "POINT" },
    },
    cunning = {
      { "say", "First visit to {zone} - no shortcuts memorized yet, so check corners and watch for sneaky patrols.", "POINT" },
      { "emote", "surveys {zone} with cautious curiosity. \"New turf in {zone}. Keep exits spotted and bags ready.\"", "NOD" },
    },
    grim = {
      { "emote", "eyes the unfamiliar stretches of {zone}. \"Never walked {zone} before. Assume every corner hides a blade.\"", "NOD" },
      { "say", "Unfamiliar ground in {zone}. Stay quiet, stay sharp.", "NOD" },
    },
    jovial = {
      { "emote", "gazes around {zone} with bright curiosity. \"Ooh, first time seeing {zone}, {pal}! Keep your eyes wide so we do not miss a thing!\"", "WAVE" },
      { "say", "Fresh map to explore in {zone}! Stick together and let us see what stories wait ahead!", "CHEER" },
    },
    spiritual = {
      { "emote", "pauses respectfully on entering {zone}. \"New ground welcomes our footsteps in {zone}. May {spirits} guide every unfamiliar turn.\"", "BOW" },
      { "say", "I walk {zone} for the first time today. Keep open eyes and peaceful resolve, {pal}.", "NOD" },
    },
    explorer = {
      { "emote", "pulls out a crisp blank map inside {zone} with shining eyes. \"Uncharted territory in {zone}! Every corner here is a brand-new discovery!\"", "CHEER" },
      { "say", "First expedition into {zone}, {pal}! Keep eyes wide for hidden turns and rare finds!", "POINT" },
    },
    refined = {
      { "emote", "takes in the unfamiliar expanse of {zone} with poised curiosity. \"My first visit to {zone}. Let us explore its passages with due discretion.\"", "NOD" },
      { "say", "{Zone} is altogether new to me, {pal}. Prudent scouting never goes out of fashion.", "SALUTE" },
    },
    eccentric = {
      { "emote", "spins eagerly on a heel inside {zone}. \"Ooh, brand-new terrain in {zone}! Everything here smells like mystery and shiny surprises!\"", "CHEER" },
      { "say", "Never set foot in {zone} before, {pal}! Dibs on sketching the weirdest statue we pass!", "CHUCKLE" },
    },
    zealous = {
      { "emote", "gazes boldly down the untested path of {zone}. \"For the first time our banner enters {zone}! Let courage light every shadowed turn!\"", "ROAR" },
      { "say", "Fresh ground in {zone}, {pal}! Step forth boldly and claim this path!", "POINT" },
    },
    grizzled = {
      { "emote", "reads the floor of {zone} with a sharp squint. \"First time in {zone}. No map beats slow pulls and clean sightlines.\"", "NOD" },
      { "say", "New ground in {zone}, {pal}. Watch every approach and stay close.", "POINT" },
    },
    humble = {
      { "emote", "looks around {zone} with gentle wonder. \"My very first time in {zone}, {pal}. I hope to learn its ways kindly.\"", "BOW" },
      { "say", "Everything in {zone} is new to my eyes, {pal}, so I will take each step with care.", "NOD" },
    },
  },
}

local function shapePool(byVoice, who)
  local V = type(ns) == "table" and ns.RpVoices
  if not (V and type(byVoice) == "table") then return {} end
  local w = type(who) == "table" and who or { voice = V.DEFAULT or "jovial", race = "plain", strength = "light" }
  local voice = w.voice or V.DEFAULT or "jovial"
  local vInfo = V.voice and V.voice(voice)
  local raw = byVoice[voice] or (vInfo and vInfo.near and byVoice[vInfo.near]) or byVoice[V.DEFAULT or "jovial"]
  if type(raw) ~= "table" or #raw == 0 then return {} end
  local out = {}
  for _, e in ipairs(raw) do
    local anim = type(e[3]) == "string" and e[3] ~= "" and strupper(e[3]) or nil
    out[#out + 1] = {
      kind = e[1],
      text = V.make(e[2], w.race, w.strength, w.raceName, w.spec, w.class),
      anim = anim,
    }
  end
  return out
end

function M.bossLoreLines(who, tier)
  local byVoice = M.BOSS_LORE[tier]
  return byVoice and shapePool(byVoice, who) or {}
end

function M.placeLoreLines(who, tier)
  local byVoice = M.PLACE_LORE[tier]
  return byVoice and shapePool(byVoice, who) or {}
end

-- Pure selector for /rp lore:
--   - Enemy targeted & boss: returns lived-experience / folk_lore / scholar pool when tier ~= "unproven"
--     (preserving RpEnemyLore's 49 iconic boss callouts & worldboss lines on first unproven encounter).
--   - No enemy targeted & known zone: returns Place History pool for zoneTier.
function M.loreSelection(who, enemyInfo, zoneInfo, rng)
  if type(enemyInfo) == "table" then
    local EL = type(ns) == "table" and ns.RpEnemyLore
    local matchedBoss = EL and type(EL.matchBoss) == "function" and EL.matchBoss(enemyInfo.name) or nil
    local cls = type(enemyInfo.classification) == "string" and strlower(enemyInfo.classification) or ""
    local isBoss = (matchedBoss ~= nil) or (cls == "worldboss") or (enemyInfo.isSkull == true) or (enemyInfo.level == -1)
    if not isBoss then return nil end
    local bossKey = matchedBoss or M.bossKeyOf(enemyInfo.name)
    local tier = M.bossTier(bossKey, who, enemyInfo, zoneInfo)
    if tier == "unproven" then
      local uLines = M.bossLoreLines(who, "unproven")
      if #uLines > 0 then
        return { bagKey = "@lore:mem:unproven", lines = uLines, tier = "unproven", kind = "boss" }
      end
      return nil
    end
    if tier == "veteran" or tier == "grudge" or tier == "blooded" or tier == "folk_lore" or tier == "scholar" then
      local V = type(ns) == "table" and ns.RpVoices
      local bossLines = (matchedBoss and V and type(V.enemyLoreLines) == "function")
        and V.enemyLoreLines(who, "boss:" .. matchedBoss) or nil
      if type(bossLines) == "table" and #bossLines > 0 then
        local rollVal = type(rng) == "function" and rng() or math.random()
        if rollVal >= (M.BOSS_EXPERIENCED_MEMORY_CHANCE or 0.50) then
          return { bagKey = "@lore:boss:" .. matchedBoss, lines = bossLines, tier = tier, kind = "boss", specific = true }
        end
      end
      local lines = M.bossLoreLines(who, tier)
      if #lines > 0 then
        return { bagKey = "@lore:mem:" .. tier, lines = lines, tier = tier, kind = "boss" }
      end
    end
    return nil
  end

  if type(zoneInfo) == "table" and (safeStr(zoneInfo.zone) or safeStr(zoneInfo.key)) then
    local zKey = M.zoneKeyOf(zoneInfo)
    if zKey then
      local tier = M.zoneTier(zKey, who, zoneInfo)
      local lines = M.placeLoreLines(who, tier)
      if #lines > 0 then
        return { bagKey = "@lore:place:" .. zKey .. ":" .. tier, lines = lines, tier = tier, kind = "place" }
      end
    end
  end
  return nil
end

-- ============================================== LIGHTWEIGHT EVENT TRACKING ==

local function isHostileFlags(flags)
  if type(flags) ~= "number" then return true end
  -- REACTION_FRIENDLY = 0x10; REACTION_NEUTRAL = 0x20; REACTION_HOSTILE = 0x40
  if hasBit(flags, 0x40) or hasBit(flags, 0x20) then return true end
  if hasBit(flags, 0x10) then return false end
  return true
end

local function isFriendlyGroupPlayer(destFlags, destName)
  if type(destFlags) == "number" then
    -- AFFILIATION_MINE (0x1) | PARTY (0x2) | RAID (0x4), TYPE_PLAYER (0x400)
    local inGrp = hasBit(destFlags, 0x1) or hasBit(destFlags, 0x2) or hasBit(destFlags, 0x4)
    local isPlr = hasBit(destFlags, 0x400)
    if inGrp and isPlr then return true end
  end
  if type(destName) == "string" and destName ~= "" then
    local meName = safeStr(safeCall(UnitName, "player"))
    if meName and destName == meName then return true end
    local inRaid = (not isSecret(safeCall(IsInRaid))) and safeCall(IsInRaid) == true
    local inGroup = inRaid or ((not isSecret(safeCall(IsInGroup))) and safeCall(IsInGroup) == true)
    if inGroup then
      local prefix = inRaid and "raid" or "party"
      local limit = inRaid and 40 or 4
      for i = 1, limit do
        local n = safeStr(safeCall(UnitName, prefix .. i))
        if n and n == destName then return true end
      end
    end
  end
  return false
end

local function onEvent(_, event, a1, a2, a3, a4, a5)
  if event == "PLAYER_ENTERING_WORLD" then
    if not M._seeded then
      M._seeded = true
      pcall(M.seedFromGame)
    end
    pcall(M.recordZoneVisit)
    return
  end

  if event == "ZONE_CHANGED_NEW_AREA" then
    M.lastHardFight = nil
    pcall(M.recordZoneVisit)
    return
  end

  if event == "UPDATE_FACTION" then
    pcall(M.readReputations)
    return
  end

  if event == "ENCOUNTER_END" then
    local encounterName = safeStr(a2)
    local success = (not isSecret(a5)) and (a5 == 1 or a5 == true)
    local failed = (not isSecret(a5)) and (a5 == 0 or a5 == false)
    if encounterName then
      if success then
        M.recordBossKill(encounterName, now(), "encounter")
      elseif failed then
        M.recordBossWipe(encounterName, now(), "encounter")
      end
    end
    return
  end

  if event == "PLAYER_REGEN_DISABLED" then
    local t = now()
    M.lastHardFight = nil
    M._fight = {
      startedAt = t,
      minSelfPct = 100,
      minGroupPct = 100,
      groupDeaths = 0,
      hadBossOrElite = false,
      foeName = nil,
    }
    sampleFightHealth()
    local isHard, tName, bKey = isBossOrEliteTarget()
    if isHard then
      M._fight.hadBossOrElite = true
      M._fight.foeName = tName
    end
    if bKey and tName then
      M.combatBoss = { key = bKey, name = tName, at = t }
    end
    return
  end

  if event == "UNIT_HEALTH" or event == "UNIT_HEALTH_FREQUENT" then
    if not M._fight then return end
    local unit = safeStr(a1)
    if not unit then return end
    if unit == "player" then
      local pct = unitHealthPct("player")
      if pct and pct < M._fight.minSelfPct then M._fight.minSelfPct = pct end
    elseif unit:match("^party%d+$") or unit:match("^raid%d+$") then
      local pct = unitHealthPct(unit)
      if pct and pct < M._fight.minGroupPct then M._fight.minGroupPct = pct end
    end
    return
  end

  if event == "COMBAT_LOG_EVENT_UNFILTERED" then
    if type(CombatLogGetCurrentEventInfo) ~= "function" then return end
    local _, subevent, _, _, srcName, srcFlags, _, _, destName, destFlags = safeCall(CombatLogGetCurrentEventInfo)
    local sub = safeStr(subevent)
    if not sub then return end
    local sName = safeStr(srcName)
    local dName = safeStr(destName)
    local sFlags = safeNum(srcFlags, nil)
    local dFlags = safeNum(destFlags, nil)
    local EL = type(ns) == "table" and ns.RpEnemyLore
    local matchBoss = EL and type(EL.matchBoss) == "function" and EL.matchBoss or nil
    local t = now()

    if sub == "UNIT_DIED" then
      if M._fight and isFriendlyGroupPlayer(dFlags, dName) then
        M._fight.groupDeaths = (M._fight.groupDeaths or 0) + 1
      elseif dName and matchBoss and isHostileFlags(dFlags) then
        local bKey = matchBoss(dName)
        if bKey then
          M.recordBossKill(dName, t, "cleu")
        end
      end
      return
    end

    if matchBoss then
      local bKey, bName
      if sName and isHostileFlags(sFlags) then
        bKey = matchBoss(sName)
        if bKey then bName = sName end
      end
      if not bKey and dName and isHostileFlags(dFlags) then
        bKey = matchBoss(dName)
        if bKey then bName = dName end
      end
      if bKey and bName then
        M.combatBoss = { key = bKey, name = bName, at = t }
        if M._fight then
          M._fight.hadBossOrElite = true
          M._fight.foeName = bName
        end
      end
    end
    return
  end

  if event == "PLAYER_DEAD" then
    local t = now()
    pcall(M.recordZoneDeath, nil, t)
    if M._fight then
      M._fight.minSelfPct = 0
      M._fight.groupDeaths = (M._fight.groupDeaths or 0) + 1
    end
    local cb = M.combatBoss
    if not cb and M._lastCombatBoss and (t - M._lastCombatBoss.at) <= M.LAST_BOSS_GRACE then
      cb = M._lastCombatBoss
    end
    if cb and cb.name then
      M.recordBossWipe(cb.name, t, "dead")
    end
    return
  end

  if event == "PLAYER_REGEN_ENABLED" then
    local t = now()
    sampleFightHealth()
    local f = M._fight
    if f then
      local dur = math_max(0, t - (f.startedAt or t))
      local deadNow = safeCall(UnitIsDeadOrGhost, "player")
      local playerDied = (f.minSelfPct <= 0) or (not isSecret(deadNow) and deadNow == true)
      -- H-2: the whole rest of the group lying dead is a wipe even when you lived through it (Ice Block, Feign
      -- Death, Vanish, Divine Shield): never a "clutch finish".
      local groupSize, aliveOthers = M.groupAlive()
      -- A group wipe means no teammates are left alive; dying solo is a solo wipe.
      -- Dying in a group fight while teammates stay up and win is NOT a wipe, and any won fight clears an earlier wipe.
      local wiped = (groupSize > 0 and aliveOthers == 0) or (groupSize == 0 and playerDied)
      if wiped then
        M.lastWipe = { at = t, survived = not playerDied, groupSize = groupSize }
        M.lastHardFight = nil
      else
        M.lastWipe = nil
      end
      if not wiped and (f.minSelfPct <= 25 or f.minGroupPct <= 15 or (f.groupDeaths or 0) >= 1 or (dur >= 45 and f.hadBossOrElite)) then
        M.lastHardFight = {
          at = t,
          minSelfPct = f.minSelfPct,
          minGroupPct = f.minGroupPct,
          groupDeaths = f.groupDeaths or 0,
          duration = dur,
          foe = f.foeName,
        }
      end
    end
    if M.combatBoss then
      M._lastCombatBoss = { key = M.combatBoss.key, name = M.combatBoss.name, at = t }
    end
    M._fight = nil
    M.combatBoss = nil
    return
  end
end

do
  if not M.frame and type(CreateFrame) == "function" then
    local ok, f = pcall(CreateFrame, "Frame")
    if ok and f then
      M.frame = f
      for _, ev in ipairs({
        "PLAYER_ENTERING_WORLD",
        "ZONE_CHANGED_NEW_AREA",
        "UPDATE_FACTION",
        "ENCOUNTER_END",
        "PLAYER_REGEN_DISABLED",
        "PLAYER_REGEN_ENABLED",
        "UNIT_HEALTH",
        "UNIT_HEALTH_FREQUENT",
        "PLAYER_DEAD",
      }) do
        pcall(f.RegisterEvent, f, ev)
      end
      -- Match FantasyForce.lua & CombatJuice.lua: never register COMBAT_LOG_EVENT_UNFILTERED on
      -- secret-value engines (WoW Forever 1.60.1), which raises ADDON_ACTION_FORBIDDEN at login.
      if type(issecretvalue) ~= "function" and type(CombatLogGetCurrentEventInfo) == "function" then
        pcall(f.RegisterEvent, f, "COMBAT_LOG_EVENT_UNFILTERED")
      end
      f:SetScript("OnEvent", function(self, event, ...)
        pcall(onEvent, self, event, ...)
      end)
    end
  end
end

return M
