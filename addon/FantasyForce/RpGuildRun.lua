-- FantasyForce Guild-Run Awareness, 2-FF Wingman, Periodic Cooldown, Rapport Ladder & Living Guild Signals (RpGuildRun.lua):
-- Detects guild-majority runs, 2-FF wingman pairings, and recurring non-guild friends (dynamically reading the player's
-- own live guild via GetGuildInfo("player"), WoW Forever 12.0 issecretvalue-safe), enforces a periodic cooldown gate
-- (90s general / 45s guest, bypassed by manual /rp guildrun), tracks 4-tier character-to-character rapport in
-- FantasyForceCharDB.rpGuildBond, reads FantasyForceDB.goated / accounts / crafters strictly read-only, and supplies
-- 494 unique hand-crafted lines across all 13 RP voices x 13 pools:
--   guest_welcome, guest_farewell, guild_social, guild_battle, guild_victory, guild_farewell,
--   goated_guest, alt_banter, guild_tank, guild_healer, guild_crafter, familiar_friend, old_friends.
--
-- CRITICAL ACCENT SAFETY: Race words & race accents run FIRST via RpVoices.make while {guild}, {mate}, {mate2},
-- {mates}, {guest}, {main}, {tank}, {healer}, {prof}, and {ally} remain protected brace placeholders; exact raw names
-- are substituted AFTER accenting so guild, player, main, and profession names are never mutated.

local _, ns = ...
local GR = (type(ns) == "table" and ns.RpGuildRun) or {}
if type(ns) == "table" then ns.RpGuildRun = GR end

local type, ipairs, pairs, pcall, tostring, tonumber = type, ipairs, pairs, pcall, tostring, tonumber
local floor = math.floor
local sort = table.sort
local strlower, strupper, strsub = string.lower, string.upper, string.sub

GR.LIMIT = 253
GR.COOLDOWN = 90
GR.GUEST_COOLDOWN = 45
GR.CHANCE_GUEST = 0.60
GR.CHANCE_GOATED_GUEST = 0.75
GR.CHANCE_BANTER = 0.38
GR.CHANCE_WINGMAN = 0.25
GR.CHANCE_WINGMAN_WELCOME = 0.35
GR.CHANCE_ALT = 0.20
GR.CHANCE_ROLE = 0.25
GR.CHANCE_CRAFTER = 0.15
GR.CHANCE_OLD_FRIENDS = 0.25
GR.RAPPORT_CAP = 200
GR.RAID_ROSTER_DEBOUNCE = 2.5

GR.VOICES = {
  "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim",
  "jovial", "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}

GR.POOLS = {
  "guest_welcome", "guest_farewell", "guild_social", "guild_battle", "guild_victory", "guild_farewell",
  "goated_guest", "wingman_welcome", "alt_banter", "guild_tank", "guild_healer", "guild_crafter", "familiar_friend", "old_friends",
}

GR.GUEST_SITS = {
  hello = "guest_welcome",
  welcome = "guest_welcome",
  bye = "guest_farewell",
}

GR.BANTER_SITS = {
  hello = "guild_social",
  onward = "guild_battle",
  fight = "guild_battle",
  taunt = "guild_battle",
  victory = "guild_victory",
  cheers = "guild_victory",
  grats = "guild_victory",
  bye = "guild_farewell",
}

local HOSTILE_BLOCKED_SITS = {
  hello = true,
  welcome = true,
  bye = true,
  thanks = true,
  comfort = true,
  rest = true,
  allgood = true,
  cheers = true,
  grats = true,
  wish = true,
  victory = true,
}

local GUEST_POOLS = {
  guest_welcome = true,
  guest_farewell = true,
  goated_guest = true,
  wingman_welcome = true,
}

local ALT_SITS = {
  hello = true,
  laugh = true,
  comfort = true,
  rest = true,
  allgood = true,
  victory = true,
  cheers = true,
  grats = true,
  wish = true,
}

local CRAFTER_SITS = {
  rest = true,
  victory = true,
  wish = true,
}

local RAPPORT_SITS = {
  hello = true,
  welcome = true,
  victory = true,
  cheers = true,
  grats = true,
}

local ROLE_SITS = {
  onward = "tank",
  fight = "tank",
  taunt = "tank",
  victory = "either",
  cheers = "either",
  grats = "either",
}

local CRAFT_PROFS = {
  alchemy = "Alchemy",
  enchanting = "Enchanting",
  blacksmithing = "Blacksmithing",
  tailoring = "Tailoring",
  engineering = "Engineering",
  leatherworking = "Leatherworking",
  cooking = "Cooking",
}
GR.CRAFT_PROFS = CRAFT_PROFS

-- Session-only shuffle bags so repeated calls rotate naturally across guildmates and guests.
GR._mateBag = { left = {}, last = nil }
GR._guestBag = { left = {}, last = nil }
GR._tankBag = { left = {}, last = nil }
GR._healerBag = { left = {}, last = nil }
GR._friendBag = { left = {}, last = nil }
GR._lastAutoAt = nil
GR._lastGuestAt = nil
GR._sessionSeen = {}
GR._instanceSeen = {}
GR._lastInstanceZone = nil


local function trim(s)
  if type(s) ~= "string" then return "" end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function stripRealm(name)
  if type(name) ~= "string" then return nil end
  local clean = trim((name:gsub("%-.*$", "")))
  return clean ~= "" and clean or nil
end

local function safeCall(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c
end

function GR.isSecret(v)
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

local function safeNum(v, fallback)
  if GR.isSecret(v) then return fallback end
  local n = tonumber(v)
  if type(n) == "number" and n == n then return n end
  return fallback
end

local function groupScanSpec()
  local inRaid = safeCall(IsInRaid)
  if not GR.isSecret(inRaid) and inRaid == true then
    return "raid", 40
  end
  local nRaid = safeNum(safeCall(GetNumRaidMembers), 0) or 0
  if nRaid > 0 then
    return "raid", 40
  end
  local inGroup = safeCall(IsInGroup)
  if not GR.isSecret(inGroup) and inGroup == true then
    return "party", 4
  end
  local nGroup = safeNum(safeCall(GetNumGroupMembers), 0) or 0
  if nGroup > 0 then
    return "party", 4
  end
  local nParty = safeNum(safeCall(GetNumPartyMembers), 0) or 0
  if nParty > 0 then
    return "party", 4
  end
  return nil, 0
end

local function roll(rng, n)
  if n <= 1 then return 1 end
  local v = (rng or math.random)(n)
  if type(v) ~= "number" then return 1 end
  if v >= 0 and v < 1 then return floor(v * n) + 1 end
  v = floor(v)
  return v < 1 and 1 or (v > n and n or v)
end

local function shuffled(list, rng)
  local out = {}
  for i, v in ipairs(list) do out[i] = v end
  for i = #out, 2, -1 do
    local j = roll(rng, i)
    out[i], out[j] = out[j], out[i]
  end
  return out
end

local function drawFromBag(bag, items, rng)
  if type(items) ~= "table" or #items == 0 then return nil end
  if #items == 1 then
    bag.left = {}
    bag.last = items[1]
    return items[1]
  end
  local present = {}
  for _, v in ipairs(items) do present[v] = true end
  local left = {}
  for _, v in ipairs(bag.left or {}) do
    if present[v] then left[#left + 1] = v end
  end
  if #left == 0 then
    left = shuffled(items, rng)
    if #left > 1 and left[1] == bag.last then
      local j = 1 + roll(rng, #left - 1)
      left[1], left[j] = left[j], left[1]
    end
  end
  local picked = table.remove(left, 1)
  bag.left = left
  bag.last = picked
  return picked
end

function GR.resetBags()
  GR._mateBag = { left = {}, last = nil }
  GR._guestBag = { left = {}, last = nil }
  GR._tankBag = { left = {}, last = nil }
  GR._healerBag = { left = {}, last = nil }
  GR._friendBag = { left = {}, last = nil }
end

function GR.resetCooldown()
  GR._lastAutoAt = nil
  GR._lastGuestAt = nil
end

function GR.resetSession()
  GR._sessionSeen = {}
  GR._instanceSeen = {}
  GR._lastInstanceZone = nil
  GR._raidRosterGen = (GR._raidRosterGen or 0) + 1
end

local function getSync()
  if type(ns) == "table" then
    return ns.Sync or ns.sync
  end
  return nil
end

local function nowSec()
  return safeNum(safeCall(GetTime), 0) or 0
end

local function epochNow()
  local t = safeNum(safeCall(time), nil)
  if type(t) == "number" and t > 0 then return t end
  return nowSec()
end

local function currentZoneName()
  local z = safeCall(GetRealZoneText)
  if not GR.isSecret(z) and type(z) == "string" and trim(z) ~= "" then return trim(z) end
  local z2 = safeCall(GetZoneText)
  if not GR.isSecret(z2) and type(z2) == "string" and trim(z2) ~= "" then return trim(z2) end
  return nil
end

local function charDB(create)
  if type(ns) == "table" and ns.rp and type(ns.rp.charDB) == "function" then
    local ok, cdb = pcall(ns.rp.charDB)
    if ok and type(cdb) == "table" then return cdb end
  end
  if type(ns) == "table" and ns.AccentChat and type(ns.AccentChat.charDB) == "function" then
    local ok, cdb = pcall(ns.AccentChat.charDB)
    if ok and type(cdb) == "table" then return cdb end
  end
  if type(FantasyForceCharDB) == "table" then return FantasyForceCharDB end
  if create then
    FantasyForceCharDB = {}
    return FantasyForceCharDB
  end
  return nil
end

-- Opt-out toggle persisted in FantasyForceCharDB.rpGuildRun (default true unless explicitly false).
function GR.enabled()
  local cdb = charDB(false)
  if type(cdb) == "table" and cdb.rpGuildRun == false then return false end
  return true
end

function GR.setEnabled(on)
  local cdb = charDB(true)
  local flag = (on ~= false) and true or false
  if type(cdb) == "table" then cdb.rpGuildRun = flag end
  return flag
end

function GR.slashToggle(arg)
  local sub = strlower(trim(arg))
  if sub == "on" or sub == "1" or sub == "true" then
    GR.setEnabled(true)
    return "Guild-run banter is ON: periodic guild camaraderie and guest welcomes are active."
  elseif sub == "off" or sub == "0" or sub == "false" then
    GR.setEnabled(false)
    return "Guild-run banter is OFF: automatic guild-run blending is paused (/rp guildrun still works on demand)."
  elseif sub == "status" then
    return GR.enabled()
      and "Guild-run banter is ON: periodic guild camaraderie and guest welcomes are active."
      or "Guild-run banter is OFF: automatic guild-run blending is paused (/rp guildrun still works on demand)."
  end
  return "Usage: /rp guildrun [on|off] (currently " .. (GR.enabled() and "ON" or "OFF") .. ")."
end

-- Periodic cooldown gate (90s general / 45s guest pools); manual /rp guildrun bypasses this gate.
function GR.cooldownLeft(poolKey, t)
  local nowT = type(t) == "number" and t or nowSec()
  local isGuest = GUEST_POOLS[poolKey] == true
  local cd = isGuest and (tonumber(GR.GUEST_COOLDOWN) or 45) or (tonumber(GR.COOLDOWN) or 90)
  local last
  if isGuest then
    if type(GR._lastGuestAt) == "number" and type(GR._lastAutoAt) == "number" then
      last = GR._lastGuestAt > GR._lastAutoAt and GR._lastGuestAt or GR._lastAutoAt
    else
      last = GR._lastGuestAt or GR._lastAutoAt
    end
  else
    last = GR._lastAutoAt
  end
  if type(last) ~= "number" then return 0 end
  local dt = nowT - last
  if dt < 0 then return 0 end
  if dt < cd then return cd - dt end
  return 0
end

function GR.markAutoFired(poolKey, t)
  local nowT = type(t) == "number" and t or nowSec()
  GR._lastAutoAt = nowT
  if GUEST_POOLS[poolKey] == true then
    GR._lastGuestAt = nowT
  end
end

-- ========================================================== RAPPORT LADDER ==
-- Silently tracks character-to-character group history in FantasyForceCharDB.rpGuildBond
-- for BOTH guildmates and recurring non-guild friends, capped at GR.RAPPORT_CAP (200) entries.

local function bondDB(create)
  local cdb = charDB(create)
  if type(cdb) ~= "table" then return nil end
  if type(cdb.rpGuildBond) ~= "table" then
    if not create then return nil end
    cdb.rpGuildBond = {}
  end
  return cdb.rpGuildBond
end

local function trimBondCap(bonds)
  if type(bonds) ~= "table" then return end
  local cap = tonumber(GR.RAPPORT_CAP) or 200
  local keys = {}
  for k, v in pairs(bonds) do
    if type(k) == "string" and type(v) == "table" then
      keys[#keys + 1] = k
    else
      bonds[k] = nil
    end
  end
  if #keys <= cap then return end
  sort(keys, function(a, b)
    local ta = tonumber(bonds[a] and bonds[a].lastSeen) or 0
    local tb = tonumber(bonds[b] and bonds[b].lastSeen) or 0
    if ta ~= tb then return ta < tb end
    return a < b
  end)
  local drop = #keys - cap
  for i = 1, drop do
    bonds[keys[i]] = nil
  end
end

local function ensureBondRecord(bonds, name, stamp, zone)
  local rec = bonds[name]
  if type(rec) ~= "table" then
    rec = { groups = 0, runs = 0, bosses = 0, lastSeen = stamp, lastZone = zone }
    bonds[name] = rec
  else
    rec.groups = tonumber(rec.groups) or 0
    rec.runs = tonumber(rec.runs) or 0
    rec.bosses = tonumber(rec.bosses) or 0
    rec.lastSeen = stamp
    if zone then rec.lastZone = zone end
  end
  return rec
end

local function scanTeammateNames()
  local prefix, limit = groupScanSpec()
  if not prefix or limit <= 0 then return nil end
  local names, seen = {}, {}
  if prefix == "raid" and type(GetRaidRosterInfo) == "function" then
    local rawMe = safeCall(UnitName, "player")
    local meClean = (not GR.isSecret(rawMe)) and stripRealm(rawMe) or nil
    local meLow = meClean and strlower(meClean) or nil
    for i = 1, limit do
      local ok, rawName, _, _, _, _, _, _, online = pcall(GetRaidRosterInfo, i)
      if ok and not GR.isSecret(rawName) and type(rawName) == "string" then
        local conn = (GR.isSecret(online) or online ~= false)
        if conn then
          local clean = stripRealm(rawName)
          if clean and (not meLow or strlower(clean) ~= meLow) and not seen[clean] then
            seen[clean] = true
            names[#names + 1] = clean
          end
        end
      end
    end
    return names
  end
  for i = 1, limit do
    local u = prefix .. i
    local ex = safeCall(UnitExists, u)
    if not GR.isSecret(ex) and ex then
      local isSelf = safeCall(UnitIsUnit, u, "player")
      if not GR.isSecret(isSelf) and not isSelf then
        local conn = true
        if type(UnitIsConnected) == "function" then
          local c = safeCall(UnitIsConnected, u)
          if GR.isSecret(c) or c == false then conn = false end
        end
        if conn then
          local rawName = safeCall(UnitName, u)
          local clean = (not GR.isSecret(rawName)) and stripRealm(rawName) or nil
          if clean and not seen[clean] then
            seen[clean] = true
            names[#names + 1] = clean
          end
        end
      end
    end
  end
  return names
end

function GR.rapportRecord(name)
  if GR.isSecret(name) or type(name) ~= "string" then return nil end
  local clean = stripRealm(name)
  if not clean then return nil end
  local bonds = bondDB(false)
  if type(bonds) ~= "table" then return nil end
  local rec = bonds[clean]
  return type(rec) == "table" and rec or nil
end

function GR.rapportTier(name)
  local rec = GR.rapportRecord(name)
  if type(rec) ~= "table" then return "stranger" end
  local g = tonumber(rec.groups) or 0
  local b = tonumber(rec.bosses) or 0
  if g >= 8 or b >= 15 then return "ride_or_die" end
  if g >= 4 or b >= 6 then return "trusted" end
  if g >= 2 or b >= 2 then return "familiar" end
  return "stranger"
end

local function processRosterUpdate()
  local nGroup = safeNum(safeCall(GetNumGroupMembers), nil)
  if nGroup ~= nil and nGroup == 0 then
    GR.resetSession()
    return
  end
  local names = scanTeammateNames()
  if not names or #names == 0 then
    GR.resetSession()
    return
  end
  local bonds = bondDB(true)
  if not bonds then return end
  local stamp, zone = epochNow(), currentZoneName()
  local changed = false
  for _, nm in ipairs(names) do
    if not GR._sessionSeen[nm] then
      GR._sessionSeen[nm] = true
      local rec = ensureBondRecord(bonds, nm, stamp, zone)
      rec.groups = rec.groups + 1
      changed = true
    end
  end
  if changed then trimBondCap(bonds) end
end

function GR.onEvent(event, a1, a2, a3, a4, a5)
  if event == "GROUP_LEFT" then
    GR.resetSession()
    return
  end
  if event == "GROUP_ROSTER_UPDATE" then
    local nGroup = safeNum(safeCall(GetNumGroupMembers), nil)
    if nGroup ~= nil and nGroup == 0 then
      GR.resetSession()
      return
    end
    local inRaid = safeCall(IsInRaid)
    if not GR.isSecret(inRaid) and inRaid == true then
      GR._raidRosterGen = (GR._raidRosterGen or 0) + 1
      local gen = GR._raidRosterGen
      local delay = tonumber(GR.RAID_ROSTER_DEBOUNCE) or 2.5
      local function runDebounced()
        if gen ~= GR._raidRosterGen then return end
        processRosterUpdate()
      end
      if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
        pcall(C_Timer.After, delay, runDebounced)
      elseif type(ns) == "table" and type(ns.after) == "function" then
        pcall(ns.after, delay, runDebounced)
      else
        runDebounced()
      end
      return
    end
    processRosterUpdate()
    return
  end
  if event == "ZONE_CHANGED_NEW_AREA" then
    local inInst = safeCall(IsInInstance)
    if GR.isSecret(inInst) or inInst ~= true then
      GR._instanceSeen = {}
      GR._lastInstanceZone = nil
      return
    end
    local zone = currentZoneName()
    if zone ~= GR._lastInstanceZone then
      GR._instanceSeen = {}
      GR._lastInstanceZone = zone
    end
    local names = scanTeammateNames()
    if not names or #names == 0 then return end
    local bonds = bondDB(true)
    if not bonds then return end
    local stamp = epochNow()
    local changed = false
    for _, nm in ipairs(names) do
      if not GR._instanceSeen[nm] then
        GR._instanceSeen[nm] = true
        local rec = ensureBondRecord(bonds, nm, stamp, zone)
        rec.runs = rec.runs + 1
        changed = true
      end
    end
    if changed then trimBondCap(bonds) end
    return
  end
  if event == "ENCOUNTER_END" then
    if GR.isSecret(a5) or (a5 ~= 1 and a5 ~= true) then return end
    local names = scanTeammateNames()
    if not names or #names == 0 then return end
    local bonds = bondDB(true)
    if not bonds then return end
    local stamp, zone = epochNow(), currentZoneName()
    for _, nm in ipairs(names) do
      local rec = ensureBondRecord(bonds, nm, stamp, zone)
      rec.bosses = rec.bosses + 1
    end
    trimBondCap(bonds)
    return
  end
end

-- Single lightweight read-only addon event frame (zero Blizzard global/frame writes, zero auto-chat).
do
  if not GR._eventFrame and type(CreateFrame) == "function" then
    local ok, f = pcall(CreateFrame, "Frame")
    if ok and f then
      for _, ev in ipairs({ "GROUP_ROSTER_UPDATE", "GROUP_LEFT", "ZONE_CHANGED_NEW_AREA", "ENCOUNTER_END" }) do
        pcall(f.RegisterEvent, f, ev)
      end
      pcall(f.SetScript, f, "OnEvent", function(_, event, a1, a2, a3, a4, a5)
        pcall(GR.onEvent, event, a1, a2, a3, a4, a5)
      end)
      GR._eventFrame = f
    end
  end
end

-- =============================================== LIVING GUILD SIGNALS (RO) ==
-- Strictly read-only lookups against FantasyForceDB (zero mutation of FantasyForceDB!).

local function readGuildDB(dbOverride)
  if type(dbOverride) == "table" then return dbOverride end
  if type(FantasyForceDB) == "table" then return FantasyForceDB end
  return nil
end

local function collectAccountsRO(db)
  if type(db) ~= "table" then return nil end
  local merged, any = {}, false
  if type(db.shared) == "table" and type(db.shared.accounts) == "table" then
    for id, a in pairs(db.shared.accounts) do
      merged[id] = a
      any = true
    end
  end
  if type(db.accounts) == "table" then
    for id, a in pairs(db.accounts) do
      merged[id] = a
      any = true
    end
  end
  return any and merged or nil
end

local function lookupIndexEntry(index, clean)
  if type(index) ~= "table" or not clean then return nil end
  local e = index[clean]
  if type(e) == "table" then return e end
  local low = strlower(clean)
  for k, v in pairs(index) do
    if type(k) == "string" and strlower(k) == low and type(v) == "table" then return v end
  end
  return nil
end

local function buildMainIndexRO(db)
  local S = getSync()
  local accounts = collectAccountsRO(db)
  if not accounts then return nil end
  if S and type(S.mainIndex) == "function" then
    local ok, idx = pcall(S.mainIndex, accounts)
    if ok and type(idx) == "table" then return idx end
  end
  local idx = {}
  for id, a in pairs(accounts) do
    if type(a) == "table" and type(a.chars) == "table" then
      for _, c in ipairs(a.chars) do
        if type(c) == "table" and type(c.name) == "string" and c.name ~= "" then
          idx[c.name] = { main = a.main, account = id, char = c }
        end
      end
    end
  end
  return idx
end

-- True when non-guild player has an active GOATED mark in FantasyForceDB.goated (strictly read-only).
function GR.isGoated(name, dbOverride)
  if GR.isSecret(name) or type(name) ~= "string" then return false end
  local clean = stripRealm(name)
  if not clean then return false end
  local db = readGuildDB(dbOverride)
  if type(db) ~= "table" or type(db.goated) ~= "table" then return false end
  local g = db.goated
  local low = strlower(clean)
  local S = getSync()
  local kKey = (S and type(S.kosKey) == "function") and safeCall(S.kosKey, clean) or nil
  local entry = g[clean]
  if entry == nil then entry = g[low] end
  if entry == nil and type(kKey) == "string" and kKey ~= "" then entry = g[kKey] end
  if entry == true then return true end
  if type(entry) == "table" then
    local st = type(entry.state) == "string" and strlower(entry.state) or ""
    if st == "goated" or st == "g" then return true end
  end
  return false
end

local function buildGuildRosterNoteMap()
  local S = getSync()
  if not (S and type(S.mainFromNote) == "function") then return nil end
  if type(GetNumGuildMembers) ~= "function" or type(GetGuildRosterInfo) ~= "function" then return nil end
  local total = safeNum(safeCall(GetNumGuildMembers), 0) or 0
  if total <= 0 then return nil end
  local names, notes = {}, {}
  for i = 1, total do
    local ok, rawName, _, _, _, _, _, rawNote = pcall(GetGuildRosterInfo, i)
    if ok and not GR.isSecret(rawName) and type(rawName) == "string" then
      local nm = stripRealm(rawName)
      if nm then
        names[#names + 1] = nm
        if not GR.isSecret(rawNote) and type(rawNote) == "string" and trim(rawNote) ~= "" then
          notes[strlower(nm)] = rawNote
        end
      end
    end
  end
  return { names = names, notes = notes }
end

local function resolveMainIndex(db, cache)
  if type(cache) == "table" then
    if not cache.idxBuilt then
      cache.idx = buildMainIndexRO(db)
      cache.idxBuilt = true
    end
    return cache.idx
  end
  return buildMainIndexRO(db)
end

local function mainFromGuildRosterNote(clean, cache)
  local S = getSync()
  if not (S and type(S.mainFromNote) == "function") then return nil end
  local rosterMap
  if type(cache) == "table" then
    if not cache.rosterBuilt then
      cache.rosterMap = buildGuildRosterNoteMap()
      cache.rosterBuilt = true
    end
    rosterMap = cache.rosterMap
  else
    rosterMap = buildGuildRosterNoteMap()
  end
  if not rosterMap then return nil end
  local targetLow = strlower(clean)
  local note = rosterMap.notes[targetLow]
  if not note then return nil end
  local okM, found = pcall(S.mainFromNote, note, rosterMap.names, clean)
  if okM and type(found) == "string" then
    local m = stripRealm(found)
    if m and m ~= "" and strlower(m) ~= targetLow then return m end
  end
  return nil
end

-- Returns main character name when `name` is an alt of another main (strictly read-only), else nil.
function GR.mainOf(name, dbOverride, cache)
  if GR.isSecret(name) or type(name) ~= "string" then return nil end
  local clean = stripRealm(name)
  if not clean then return nil end
  local cleanLow = strlower(clean)
  local db = readGuildDB(dbOverride)
  local idx = resolveMainIndex(db, cache)
  local entry = lookupIndexEntry(idx, clean)
  if entry and type(entry.main) == "string" then
    local m = stripRealm(entry.main)
    if m and m ~= "" and strlower(m) ~= cleanLow then return m end
  end
  if type(db) == "table" and type(db.mainOf) == "table" then
    local mRaw = db.mainOf[clean]
    if type(mRaw) == "string" then
      local m = stripRealm(mRaw)
      if m and m ~= "" and strlower(m) ~= cleanLow then return m end
    end
  end
  return mainFromGuildRosterNote(clean, cache)
end

local function extractRoleFromList(roles)
  if type(roles) ~= "table" then return nil end
  local hasTank, hasHealer = false, false
  for _, r in ipairs(roles) do
    if type(r) == "string" then
      local rl = strlower(r)
      if rl == "tank" then hasTank = true
      elseif rl == "healer" then hasHealer = true end
    end
  end
  if hasTank then return "tank" end
  if hasHealer then return "healer" end
  return nil
end

-- Detects a guildmate's active tank or healer role via UnitGroupRolesAssigned or synced account roles (read-only).
function GR.roleFor(name, unit, dbOverride, cache)
  if type(unit) == "string" and unit ~= "" and type(UnitGroupRolesAssigned) == "function" then
    local r = safeCall(UnitGroupRolesAssigned, unit)
    if not GR.isSecret(r) and type(r) == "string" then
      local ru = strupper(r)
      if ru == "TANK" then return "tank" end
      if ru == "HEALER" then return "healer" end
      if ru == "DAMAGER" then return nil end
    end
  end
  if GR.isSecret(name) or type(name) ~= "string" then return nil end
  local clean = stripRealm(name)
  if not clean then return nil end
  local db = readGuildDB(dbOverride)
  local S = getSync()
  local idx = resolveMainIndex(db, cache)
  local entry = lookupIndexEntry(idx, clean)
  if entry and type(entry.char) == "table" then
    local direct = extractRoleFromList(entry.char.roles)
    if direct then return direct end
    if S and type(S.rolesFor) == "function" then
      local ok, rr = pcall(S.rolesFor, entry.char)
      if ok then
        local derived = extractRoleFromList(rr)
        if derived then return derived end
      end
    end
  end
  if type(db) == "table" and type(db.characters) == "table" and type(db.characters[clean]) == "table" then
    local rec = db.characters[clean]
    if S and type(S.rolesFor) == "function" then
      local ok, rr = pcall(S.rolesFor, rec)
      if ok then
        local derived = extractRoleFromList(rr)
        if derived then return derived end
      end
    end
    local direct = extractRoleFromList(rec.roles)
    if direct then return direct end
  end
  return nil
end

local function bestCraftProf(bestName, bestSkill, profName, skill)
  if type(profName) ~= "string" then return bestName, bestSkill end
  local canon = CRAFT_PROFS[strlower(trim(profName))]
  if not canon then return bestName, bestSkill end
  local sk = tonumber(skill) or 0
  if not bestName or sk > bestSkill or (sk == bestSkill and canon < bestName) then
    return canon, sk
  end
  return bestName, bestSkill
end

local function scanProfList(list, bestName, bestSkill)
  if type(list) ~= "table" then return bestName, bestSkill end
  for k, v in pairs(list) do
    if type(v) == "table" then
      if type(v.name) == "string" then
        bestName, bestSkill = bestCraftProf(bestName, bestSkill, v.name, v.skill)
      elseif type(k) == "string" then
        bestName, bestSkill = bestCraftProf(bestName, bestSkill, k, v.skill)
      end
    elseif type(v) == "string" then
      bestName, bestSkill = bestCraftProf(bestName, bestSkill, v, 0)
    elseif type(k) == "string" and (type(v) == "number" or v == true) then
      bestName, bestSkill = bestCraftProf(bestName, bestSkill, k, type(v) == "number" and v or 0)
    end
  end
  return bestName, bestSkill
end

-- Returns a guildmate's primary crafting profession from FantasyForceDB.accounts / crafters (strictly read-only).
function GR.professionOf(name, dbOverride, cache)
  if GR.isSecret(name) or type(name) ~= "string" then return nil end
  local clean = stripRealm(name)
  if not clean then return nil end
  local db = readGuildDB(dbOverride)
  if type(db) ~= "table" then return nil end
  local bestName, bestSkill = nil, -1

  local idx = resolveMainIndex(db, cache)
  local entry = lookupIndexEntry(idx, clean)
  if entry and type(entry.char) == "table" then
    bestName, bestSkill = scanProfList(entry.char.profs, bestName, bestSkill)
    bestName, bestSkill = scanProfList(entry.char.professions, bestName, bestSkill)
  end

  local function checkCrafters(tbl)
    if type(tbl) ~= "table" then return end
    local rec = tbl[clean]
    if rec == nil then
      local low = strlower(clean)
      for k, v in pairs(tbl) do
        if type(k) == "string" and strlower(k) == low then rec = v; break end
      end
    end
    if type(rec) == "table" then
      bestName, bestSkill = scanProfList(rec.professions or rec.profs or rec, bestName, bestSkill)
    end
  end
  checkCrafters(type(db.shared) == "table" and db.shared.crafters or nil)
  checkCrafters(db.crafters)

  if type(db.characters) == "table" and type(db.characters[clean]) == "table" then
    bestName, bestSkill = scanProfList(db.characters[clean].professions, bestName, bestSkill)
  end
  return bestName
end

-- Formats up to maxCount (default 3) names cleanly: "A", "A and B", or "A, B, and C".
function GR.formatList(names, maxCount)
  if type(names) ~= "table" or #names == 0 then return nil end
  local lim = type(maxCount) == "number" and maxCount > 0 and maxCount or 3
  local list = {}
  local seen = {}
  for _, n in ipairs(names) do
    if type(n) == "string" and n ~= "" and not seen[n] then
      seen[n] = true
      list[#list + 1] = n
      if #list >= lim then break end
    end
  end
  local count = #list
  if count == 0 then return nil end
  if count == 1 then return list[1] end
  if count == 2 then return list[1] .. " and " .. list[2] end
  return list[1] .. ", " .. list[2] .. ", and " .. list[3]
end

-- Secret-safe live guild-majority roster scanner (WoW Forever 12.0 issecretvalue-guarded).
-- Scans party1..4 (or raid1..40 in a raid), skips self, offline/unconnected, and secret values,
-- strips -Realm suffixes, and classifies fellow guildmates vs guests for the player's own live guild.
function GR.scanGroup(targetUnit)
  local rawGuild = safeCall(GetGuildInfo, "player")
  local playerGuild
  if not GR.isSecret(rawGuild) and type(rawGuild) == "string" then
    local g = trim(rawGuild)
    if g ~= "" then playerGuild = g end
  end

  local guildMates, guests = {}, {}
  local mateSet, guestSet, mateUnit, seen = {}, {}, {}, {}

  local prefix, limit = groupScanSpec()
  if prefix and limit > 0 then
    for i = 1, limit do
      local u = prefix .. i
      local ex = safeCall(UnitExists, u)
      if not GR.isSecret(ex) and ex then
        local isSelf = safeCall(UnitIsUnit, u, "player")
        if not GR.isSecret(isSelf) and not isSelf then
          local conn = true
          if type(UnitIsConnected) == "function" then
            local c = safeCall(UnitIsConnected, u)
            if GR.isSecret(c) or c == false then conn = false end
          end
          if conn then
            local rawName = safeCall(UnitName, u)
            local clean = (not GR.isSecret(rawName)) and stripRealm(rawName) or nil
            if clean and not seen[clean] then
              local inG, uGuild
              local secretGuild = false
              if type(UnitIsInMyGuild) == "function" then
                inG = safeCall(UnitIsInMyGuild, u)
                if GR.isSecret(inG) then secretGuild = true end
              end
              if not secretGuild and inG ~= true and type(GetGuildInfo) == "function" then
                uGuild = safeCall(GetGuildInfo, u)
                if GR.isSecret(uGuild) then secretGuild = true end
              end
              if not secretGuild then
                seen[clean] = true
                local isMate = (inG == true)
                  or (playerGuild ~= nil and type(uGuild) == "string" and trim(uGuild) == playerGuild)
                if isMate then
                  guildMates[#guildMates + 1] = clean
                  mateSet[clean] = true
                  mateUnit[clean] = u
                else
                  guests[#guests + 1] = clean
                  guestSet[clean] = true
                end
              end
            end
          end
        end
      end
    end
  end

  local totalMembers = 1 + #guildMates + #guests
  local guildCount = 1 + #guildMates
  local hasGuild = (playerGuild ~= nil and playerGuild ~= "")
  local isGuildMajority = (hasGuild and #guildMates >= 1 and (guildCount * 2 > totalMembers)) and true or false
  local isGuildWingman = (hasGuild and #guildMates >= 1 and not isGuildMajority) and true or false
  local hasGuests = #guests >= 1
  local allGuild = (hasGuild and #guildMates >= 1 and #guests == 0)

  local rawRest = safeCall(IsResting)
  local isResting = (not GR.isSecret(rawRest) and rawRest == true) and true or false
  local rawInst = safeCall(IsInInstance)
  local inInstance = (not GR.isSecret(rawInst) and rawInst == true) and true or false
  local inTown = (isResting and not inInstance) and true or false

  local targetGuest, targetMate, targetIsGuildmate, targetIsHostile = nil, nil, false, false
  local hasTarget, targetIsFriendlyNpc, targetOutsideGroup = false, false, false
  local tu = (type(targetUnit) == "string" and targetUnit ~= "") and targetUnit or "target"
  local tEx = safeCall(UnitExists, tu)
  if not GR.isSecret(tEx) and tEx then
    hasTarget = true
    local tIsP = safeCall(UnitIsPlayer, tu)
    local tCanAtk = safeCall(UnitCanAttack, "player", tu)
    local tReact = type(UnitReaction) == "function" and safeCall(UnitReaction, tu, "player") or nil
    if (not GR.isSecret(tCanAtk) and tCanAtk == true)
      or (not GR.isSecret(tIsP) and not tIsP and not GR.isSecret(tReact) and type(tReact) == "number" and tReact <= 4) then
      targetIsHostile = true
    elseif not GR.isSecret(tIsP) and not tIsP then
      targetIsFriendlyNpc = true
    elseif not GR.isSecret(tIsP) and tIsP then
      local tSelf = safeCall(UnitIsUnit, tu, "player")
      local tDead = safeCall(UnitIsDeadOrGhost, tu)
      if not GR.isSecret(tSelf) and not tSelf
        and not GR.isSecret(tDead) and tDead ~= true
        and not GR.isSecret(tCanAtk) and tCanAtk ~= true then
        local tRaw = safeCall(UnitName, tu)
        local tClean = (not GR.isSecret(tRaw)) and stripRealm(tRaw) or nil
        if tClean then
          if guestSet[tClean] then
            targetGuest = tClean
          elseif mateSet[tClean] then
            targetMate = tClean
            targetIsGuildmate = true
          else
            targetOutsideGroup = true
            if hasGuild then
              local tInG = type(UnitIsInMyGuild) == "function" and safeCall(UnitIsInMyGuild, tu) or nil
              if not GR.isSecret(tInG) and tInG == true then
                targetIsGuildmate = true
              elseif not GR.isSecret(tInG) and type(GetGuildInfo) == "function" then
                local tGuild = safeCall(GetGuildInfo, tu)
                if not GR.isSecret(tGuild) and type(tGuild) == "string" and trim(tGuild) == playerGuild then
                  targetIsGuildmate = true
                end
              end
            end
          end
        end
      end
    end
  end

  -- Living guild signals (strictly read-only)
  local goatedGuests, goatedSet = {}, {}
  for _, g in ipairs(guests) do
    if GR.isGoated(g) then
      goatedGuests[#goatedGuests + 1] = g
      goatedSet[g] = true
    end
  end
  local goatedGuest = (targetGuest and goatedSet[targetGuest]) and targetGuest or goatedGuests[1]

  local altMates, guildTanks, guildHealers, crafterMates = {}, {}, {}, {}
  local tankSet, healerSet = {}, {}
  local scanCache = {}
  for _, m in ipairs(guildMates) do
    local mainName = GR.mainOf(m, nil, scanCache)
    if mainName then
      altMates[#altMates + 1] = { mate = m, main = mainName }
    end
    local role = GR.roleFor(m, mateUnit[m], nil, scanCache)
    if role == "tank" then
      guildTanks[#guildTanks + 1] = m
      tankSet[m] = true
    elseif role == "healer" then
      guildHealers[#guildHealers + 1] = m
      healerSet[m] = true
    end
    local prof = GR.professionOf(m, nil, scanCache)
    if prof then
      crafterMates[#crafterMates + 1] = { mate = m, prof = prof }
    end
  end
  local guildTank = (targetMate and tankSet[targetMate]) and targetMate or guildTanks[1]
  local guildHealer = (targetMate and healerSet[targetMate]) and targetMate or guildHealers[1]

  -- Rapport recognition across BOTH guildmates and recurring non-guild friends
  local oldFriends, familiarFriends = {}, {}
  local function checkRapport(nm)
    local tier = GR.rapportTier(nm)
    if tier == "trusted" or tier == "ride_or_die" then
      oldFriends[#oldFriends + 1] = nm
    elseif tier == "familiar" then
      familiarFriends[#familiarFriends + 1] = nm
    end
  end
  for _, m in ipairs(guildMates) do checkRapport(m) end
  for _, g in ipairs(guests) do checkRapport(g) end
  local hasRapport = (#oldFriends > 0 or #familiarFriends > 0)

  return {
    guild = playerGuild,
    guildMates = guildMates,
    guests = guests,
    totalMembers = totalMembers,
    guildCount = guildCount,
    isGuildMajority = isGuildMajority,
    isGuildWingman = isGuildWingman,
    hasGuests = hasGuests,
    allGuild = allGuild,
    targetGuest = targetGuest,
    targetMate = targetMate,
    targetIsGuildmate = targetIsGuildmate,
    targetIsHostile = targetIsHostile,
    hasTarget = hasTarget,
    targetIsFriendlyNpc = targetIsFriendlyNpc,
    targetOutsideGroup = targetOutsideGroup,
    isResting = isResting,
    inInstance = inInstance,
    inTown = inTown,
    goatedGuests = goatedGuests,
    goatedGuest = goatedGuest,
    altMates = altMates,
    guildTanks = guildTanks,
    guildTank = guildTank,
    guildHealers = guildHealers,
    guildHealer = guildHealer,
    crafterMates = crafterMates,
    oldFriends = oldFriends,
    familiarFriends = familiarFriends,
    hasRapport = hasRapport,
  }
end

local function pickPair(pairsList, preferredMate, rng)
  if type(pairsList) ~= "table" or #pairsList == 0 then return nil end
  if type(preferredMate) == "string" and preferredMate ~= "" then
    for _, item in ipairs(pairsList) do
      if type(item) == "table" and item.mate == preferredMate then return item end
    end
  end
  return pairsList[roll(rng, #pairsList)]
end

local function listContains(list, val)
  if type(list) ~= "table" or not val then return false end
  for _, v in ipairs(list) do
    if v == val then return true end
  end
  return false
end

-- Picks rotated guildmate, guest, and living-signal names for a guild-run line:
--   guild, mate, mate2, mates, guest, main, tank, healer, prof, ally.
function GR.pickNames(ctx, rng, poolKey)
  if type(ctx) ~= "table" then return {} end
  local guild = (not GR.isSecret(ctx.guild) and type(ctx.guild) == "string" and trim(ctx.guild) ~= "")
    and trim(ctx.guild) or nil
  local matesList = type(ctx.guildMates) == "table" and ctx.guildMates or {}
  local guestList = type(ctx.guests) == "table" and ctx.guests or {}

  local mate
  if type(ctx.targetMate) == "string" and ctx.targetMate ~= "" then
    mate = ctx.targetMate
    GR._mateBag.last = mate
  elseif #matesList > 0 then
    mate = drawFromBag(GR._mateBag, matesList, rng)
  end

  local orderedMates = {}
  if mate then orderedMates[1] = mate end
  if #matesList >= 2 then
    local others = {}
    for _, m in ipairs(matesList) do
      if m ~= mate then others[#others + 1] = m end
    end
    local rem = shuffled(others, rng)
    for _, m in ipairs(rem) do
      orderedMates[#orderedMates + 1] = m
      if #orderedMates >= 3 then break end
    end
  end

  local mate2 = orderedMates[2]
  local mates = GR.formatList(orderedMates, 3)

  local guest
  if poolKey == "goated_guest" then
    local ggList = type(ctx.goatedGuests) == "table" and ctx.goatedGuests or {}
    if type(ctx.targetGuest) == "string" and listContains(ggList, ctx.targetGuest) then
      guest = ctx.targetGuest
    elseif #ggList > 0 then
      guest = drawFromBag(GR._guestBag, ggList, rng)
    elseif type(ctx.goatedGuest) == "string" and ctx.goatedGuest ~= "" then
      guest = ctx.goatedGuest
    end
  end
  if not guest then
    if type(ctx.targetGuest) == "string" and ctx.targetGuest ~= "" then
      guest = ctx.targetGuest
      GR._guestBag.last = guest
    elseif #guestList > 0 then
      guest = drawFromBag(GR._guestBag, guestList, rng)
    end
  end

  local altPair = pickPair(ctx.altMates, ctx.targetMate, rng)
  local craftPair = pickPair(ctx.crafterMates, ctx.targetMate, rng)
  local mainName = altPair and altPair.main or nil
  local profName = craftPair and craftPair.prof or nil

  local tank
  local tankList = type(ctx.guildTanks) == "table" and ctx.guildTanks or {}
  if type(ctx.targetMate) == "string" and listContains(tankList, ctx.targetMate) then
    tank = ctx.targetMate
  elseif #tankList > 0 then
    tank = drawFromBag(GR._tankBag, tankList, rng)
  elseif type(ctx.guildTank) == "string" and ctx.guildTank ~= "" then
    tank = ctx.guildTank
  end

  local healer
  local healerList = type(ctx.guildHealers) == "table" and ctx.guildHealers or {}
  if type(ctx.targetMate) == "string" and listContains(healerList, ctx.targetMate) then
    healer = ctx.targetMate
  elseif #healerList > 0 then
    healer = drawFromBag(GR._healerBag, healerList, rng)
  elseif type(ctx.guildHealer) == "string" and ctx.guildHealer ~= "" then
    healer = ctx.guildHealer
  end

  local ally = mate
  if poolKey == "alt_banter" and altPair then
    mate = altPair.mate
    mainName = altPair.main
    ally = mate
  elseif poolKey == "guild_crafter" and craftPair then
    mate = craftPair.mate
    profName = craftPair.prof
    ally = mate
  elseif poolKey == "old_friends" then
    local ofList = type(ctx.oldFriends) == "table" and ctx.oldFriends or {}
    local pref = (ctx.targetMate and listContains(ofList, ctx.targetMate) and ctx.targetMate)
      or (ctx.targetGuest and listContains(ofList, ctx.targetGuest) and ctx.targetGuest)
      or nil
    local picked = pref or (#ofList > 0 and drawFromBag(GR._friendBag, ofList, rng)) or mate
    if picked then mate, ally = picked, picked end
  elseif poolKey == "familiar_friend" then
    local ffList = type(ctx.familiarFriends) == "table" and ctx.familiarFriends or {}
    local pref = (ctx.targetMate and listContains(ffList, ctx.targetMate) and ctx.targetMate)
      or (ctx.targetGuest and listContains(ffList, ctx.targetGuest) and ctx.targetGuest)
      or nil
    local picked = pref or (#ffList > 0 and drawFromBag(GR._friendBag, ffList, rng)) or mate
    if picked then mate, ally = picked, picked end
  end

  return {
    guild = guild,
    mate = mate,
    mate2 = mate2,
    mates = mates,
    guest = guest,
    main = mainName,
    tank = tank,
    healer = healer,
    prof = profName,
    ally = ally,
  }
end

-- Resolves which guild-run pool and blend probability apply for sitKey under ctx, or nil, 0 when inactive.
-- Only guest_welcome / guest_farewell / goated_guest host lines require strict guild majority;
-- 2-FF wingman groups trigger named guildmate banter at GR.CHANCE_WINGMAN (0.25), and recurring
-- non-guild friends trigger familiar_friend / old_friends rapport recognition even in PUGs.
function GR.poolFor(sitKey, ctx)
  if type(sitKey) ~= "string" or type(ctx) ~= "table" then
    return nil, 0
  end
  -- Never fire dungeon/group "run" lines while resting in town, or when targeting a vendor/friendly NPC or non-group player.
  -- M-4: and never out in the open world either: run talk ("bringing me along on a run", "the final boss") belongs
  -- inside a dungeon or raid. Questing together outside has its own lines (RpContextSignals' group_questing).
  if ctx.inTown == true or (ctx.isResting == true and ctx.inInstance ~= true) or ctx.inInstance == false
    or ctx.targetIsFriendlyNpc == true or ctx.targetOutsideGroup == true then
    return nil, 0
  end
  local key = strlower(sitKey)
  local hasGoated = (type(ctx.goatedGuest) == "string" and ctx.goatedGuest ~= "")
    or (type(ctx.goatedGuests) == "table" and #ctx.goatedGuests > 0)
  local targetingMate = (ctx.targetIsGuildmate == true) or (type(ctx.targetMate) == "string" and ctx.targetMate ~= "")
  local allowGuestTarget = (not targetingMate)
    and ((type(ctx.targetGuest) == "string" and ctx.targetGuest ~= "") or ctx.hasTarget ~= true)

  if ctx.isGuildMajority == true then
    local guestPool = GR.GUEST_SITS[key]
    if guestPool and ctx.hasGuests == true and ctx.targetIsHostile ~= true and allowGuestTarget then
      if hasGoated and guestPool == "guest_welcome" then
        return "goated_guest", GR.CHANCE_GOATED_GUEST
      end
      return guestPool, GR.CHANCE_GUEST
    end
    local banterPool = GR.BANTER_SITS[key]
    if banterPool then
      if banterPool == "guild_farewell" and ctx.allGuild ~= true then
        return nil, 0
      end
      if HOSTILE_BLOCKED_SITS[key] and ctx.targetIsHostile == true then
        return nil, 0
      end
      if banterPool == "guild_victory" and ctx.hasGuests == true and hasGoated and not targetingMate then
        return "goated_guest", GR.CHANCE_GOATED_GUEST
      end
      return banterPool, GR.CHANCE_BANTER
    end
    return nil, 0
  end

  if ctx.isGuildWingman == true then
    if key == "welcome" and ctx.hasGuests == true and ctx.targetIsHostile ~= true and allowGuestTarget then
      if hasGoated then
        return "goated_guest", GR.CHANCE_GOATED_GUEST
      end
      return "wingman_welcome", GR.CHANCE_WINGMAN_WELCOME
    end
    local banterPool = GR.BANTER_SITS[key]
    if banterPool then
      if banterPool == "guild_farewell" then
        return nil, 0
      end
      if HOSTILE_BLOCKED_SITS[key] and ctx.targetIsHostile == true then
        return nil, 0
      end
      return banterPool, GR.CHANCE_WINGMAN
    end
    return nil, 0
  end

  if ctx.hasRapport == true and RAPPORT_SITS[key] and ctx.targetIsHostile ~= true then
    if type(ctx.oldFriends) == "table" and #ctx.oldFriends > 0 then
      return "old_friends", GR.CHANCE_OLD_FRIENDS
    end
    if type(ctx.familiarFriends) == "table" and #ctx.familiarFriends > 0 then
      return "familiar_friend", GR.CHANCE_OLD_FRIENDS
    end
  end

  return nil, 0
end

local function hasListOrVal(list, val)
  return (type(list) == "table" and #list > 0) or (type(val) == "string" and val ~= "")
end

-- Optionally upgrades a base guild banter pool into one of the living guild / rapport bonus pools:
--   old_friends / familiar_friend (25%), alt_banter (20%), guild_tank / guild_healer (25%), guild_crafter (15%).
-- Never upgrades guest host pools (guest_welcome, guest_farewell, goated_guest).
function GR.spicePool(sitKey, basePool, ctx, rng)
  if type(sitKey) ~= "string" or type(basePool) ~= "string" or type(ctx) ~= "table" then
    return basePool
  end
  if GUEST_POOLS[basePool] or basePool == "old_friends" or basePool == "familiar_friend" then
    return basePool
  end
  -- Never fire dungeon/group "run" lines while resting in town (IsResting() == true and not inInstance).
  if ctx.inTown == true or (ctx.isResting == true and ctx.inInstance ~= true) then
    return basePool
  end
  local key = strlower(sitKey)
  local cands = {}

  if ctx.targetIsHostile ~= true then
    if RAPPORT_SITS[key] then
      if type(ctx.oldFriends) == "table" and #ctx.oldFriends > 0 then
        cands[#cands + 1] = { pool = "old_friends", weight = GR.CHANCE_OLD_FRIENDS }
      elseif type(ctx.familiarFriends) == "table" and #ctx.familiarFriends > 0 then
        cands[#cands + 1] = { pool = "familiar_friend", weight = GR.CHANCE_OLD_FRIENDS }
      end
    end
    if ALT_SITS[key] and type(ctx.altMates) == "table" and #ctx.altMates > 0 then
      cands[#cands + 1] = { pool = "alt_banter", weight = GR.CHANCE_ALT }
    end
    if CRAFTER_SITS[key] and type(ctx.crafterMates) == "table" and #ctx.crafterMates > 0 then
      cands[#cands + 1] = { pool = "guild_crafter", weight = GR.CHANCE_CRAFTER }
    end
  end

  local rolePref = ROLE_SITS[key]
  if rolePref and (not HOSTILE_BLOCKED_SITS[key] or ctx.targetIsHostile ~= true) then
    local hasTank = hasListOrVal(ctx.guildTanks, ctx.guildTank)
    local hasHealer = hasListOrVal(ctx.guildHealers, ctx.guildHealer)
    local rolePool
    if rolePref == "tank" then
      rolePool = hasTank and "guild_tank" or (hasHealer and "guild_healer" or nil)
    elseif rolePref == "healer" then
      rolePool = hasHealer and "guild_healer" or (hasTank and "guild_tank" or nil)
    else
      if hasTank and hasHealer then
        rolePool = (roll(rng, 2) == 1) and "guild_tank" or "guild_healer"
      elseif hasTank then
        rolePool = "guild_tank"
      elseif hasHealer then
        rolePool = "guild_healer"
      end
    end
    if rolePool then
      cands[#cands + 1] = { pool = rolePool, weight = GR.CHANCE_ROLE }
    end
  end

  if #cands == 0 then return basePool end
  local r = (rng or math.random)()
  if type(r) ~= "number" then return basePool end
  local acc = 0
  for _, c in ipairs(cands) do
    acc = acc + c.weight
    if r < acc then return c.pool end
  end
  return basePool
end

local QUOTE = '"'

-- Post-accent safe substitution of {guild}, {Guild}, {mate}, {mate2}, {mates}, {guest} with exact raw names,
-- clamping cleanly to <= limit (default 253B) while preserving closing quote or asterisk delimiters.
function GR.applyNames(text, names, limit)
  local s = tostring(text or "")
  local n = type(names) == "table" and names or {}
  local gRaw = (not GR.isSecret(n.guild) and type(n.guild) == "string" and trim(n.guild) ~= "") and trim(n.guild) or "the guild"
  local gCap = strupper(strsub(gRaw, 1, 1)) .. strsub(gRaw, 2)
  local mRaw = (not GR.isSecret(n.mate) and type(n.mate) == "string" and trim(n.mate) ~= "") and trim(n.mate) or "our crew"
  local m2Raw = (not GR.isSecret(n.mate2) and type(n.mate2) == "string" and trim(n.mate2) ~= "") and trim(n.mate2) or mRaw
  local msRaw = (not GR.isSecret(n.mates) and type(n.mates) == "string" and trim(n.mates) ~= "") and trim(n.mates) or mRaw
  local guRaw = (not GR.isSecret(n.guest) and type(n.guest) == "string" and trim(n.guest) ~= "") and trim(n.guest) or "friend"
  local mnRaw = (not GR.isSecret(n.main) and type(n.main) == "string" and trim(n.main) ~= "") and trim(n.main) or mRaw
  local tkRaw = (not GR.isSecret(n.tank) and type(n.tank) == "string" and trim(n.tank) ~= "") and trim(n.tank) or mRaw
  local hlRaw = (not GR.isSecret(n.healer) and type(n.healer) == "string" and trim(n.healer) ~= "") and trim(n.healer) or mRaw
  local prRaw = (not GR.isSecret(n.prof) and type(n.prof) == "string" and trim(n.prof) ~= "") and trim(n.prof) or "craft"
  local alRaw = (not GR.isSecret(n.ally) and type(n.ally) == "string" and trim(n.ally) ~= "") and trim(n.ally) or mRaw

  s = s:gsub("{guild}", function() return gRaw end)
  s = s:gsub("{Guild}", function() return gCap end)
  s = s:gsub("{mate2}", function() return m2Raw end)
  s = s:gsub("{mates}", function() return msRaw end)
  s = s:gsub("{mate}", function() return mRaw end)
  s = s:gsub("{guest}", function() return guRaw end)
  s = s:gsub("{main}", function() return mnRaw end)
  s = s:gsub("{tank}", function() return tkRaw end)
  s = s:gsub("{healer}", function() return hlRaw end)
  s = s:gsub("{prof}", function() return prRaw end)
  s = s:gsub("{ally}", function() return alRaw end)

  local lim = type(limit) == "number" and limit > 0 and limit or (type(ns) == "table" and ns.RpLines and ns.RpLines.LIMIT) or GR.LIMIT
  if #s <= lim then return s end
  local tail = s:sub(-1)
  local close = (tail == QUOTE or tail == "*") and tail or ""
  local maxLen = lim - #close
  if maxLen < 1 then return s:sub(1, lim) end
  local cut = s:sub(1, maxLen)
  local sp = cut:match("^(.*)%s+%S*$")
  if sp and #sp >= maxLen - 40 then cut = sp end
  return cut .. close
end

-- Looks up a raw line list from GR.LINES[poolKey][voice] with near/default voice fallback.
function GR.pool(poolKey, voice)
  local byVoice = type(GR.LINES) == "table" and GR.LINES[poolKey]
  if type(byVoice) ~= "table" then return nil end
  local V = type(ns) == "table" and ns.RpVoices or nil
  local vKey = type(voice) == "string" and voice or (V and V.DEFAULT or "jovial")
  local vObj = V and type(V.voice) == "function" and V.voice(vKey) or nil
  local order = { vKey, vObj and vObj.near, (V and V.DEFAULT) or "jovial" }
  for _, k in ipairs(order) do
    local list = k and byVoice[k]
    if type(list) == "table" and #list > 0 then return list end
  end
  return nil
end

-- Builds accent-shaped lines for who and poolKey, running V.make FIRST while brace placeholders are protected,
-- then applying raw names AFTER accenting when names is given. Preserves id = shaped for shuffle-bag dedupe.
function GR.lines(who, poolKey, names)
  if type(who) ~= "table" or type(poolKey) ~= "string" then return {} end
  local raw = GR.pool(poolKey, who.voice)
  if not raw then return {} end
  local V = type(ns) == "table" and ns.RpVoices or nil
  local hasNames = type(names) == "table"
  local out = {}
  for _, e in ipairs(raw) do
    local skip = hasNames and e[2]:find("{mate2}", 1, true) and (type(names.mate2) ~= "string" or names.mate2 == "")
    if not skip then
      local shaped = V and type(V.make) == "function"
        and V.make(e[2], who.race, who.strength, who.raceName, who.spec, who.class)
        or e[2]
      local anim = type(e[3]) == "string" and e[3] ~= "" and strupper(e[3]) or nil
      local finalText = hasNames and GR.applyNames(shaped, names, GR.LIMIT) or shaped
      out[#out + 1] = { kind = e[1], text = finalText, anim = anim, id = shaped }
    end
  end
  return out
end

-- ================================================================= LINES ==
-- 312 unique hand-crafted lines across 13 RP voices x 6 pools x 4 lines each:
--   guest_welcome  (52): welcoming {guest} into {guild}'s run with friendly nods to {mate}
--   guest_farewell (52): thanking {guest} for joining {guild} for the run
--   guild_social   (52): guild-insider banter naming {mate} / {mates} and {guild}
--   guild_battle   (52): squad callouts rallying {guild} and naming {mate} / {mates}
--   guild_victory  (52): victory & loot celebration with {guild} and {mate} / {mates}
--   guild_farewell (52): full-guild sign-off shouting out {mate} / {mates} and {guild}
-- Pure 7-bit ASCII, gender-neutral, indoor-safe, valid R.ANIMS only, zero TALK anims.

GR.LINES = {}

-- ========================================================= GUEST WELCOME ==
GR.LINES.guest_welcome = {
  honorable = {
    { "say", "Well met, {guest}! Thank you for marching alongside {guild} today - {mate} and I will keep your flank steady.", "SALUTE" },
    { "emote", "offers a crisp salute. \"Honor to have you riding with {guild}, {guest}! Ignore {mate} bragging about last week's pulls.\"", "BOW" },
    { "say", "Welcome to the run alongside {guild}, {guest}. Stand tall beside us and share the glory!", "WAVE" },
    { "emote", "clasps a gauntleted hand in welcome. \"You are in steadfast company with {guild}, {guest} - {mates} will guard this line.\"", "NOD" },
  },
  boisterous = {
    { "say", "HA! Welcome aboard {guild}'s war party, {guest}! Do not let {mate} scare you off before the first pull!", "CHEER" },
    { "emote", "claps loudly with a booming grin. \"Glad you jumped in with {guild}, {guest}! Just watch out when {mate} gets excited!\"", "LAUGH" },
    { "say", "Big cheers for joining {guild} on this run, {guest}! We swing loud and share the spoils!", "BOW" },
    { "emote", "pumps a fist in hearty welcome. \"You picked the loudest crew in {guild}, {guest} - {mates} will keep the thunder rolling!\"", "FLEX" },
  },
  mystic = {
    { "say", "Well met, {guest}. Your thread joins the weave of {guild} today - {mate} assures me the omens are bright.", "BOW" },
    { "emote", "inclines the head with calm warmth. \"Welcome to the party for {guild}'s venture, {guest}; {mate} is far gentler than the rumors.\"", "NOD" },
    { "say", "Fine fortune brings you beside {guild} on this run, {guest}. May our paths move in harmony.", "WAVE" },
    { "emote", "traces a courteous greeting in the air. \"A welcome resonance with {guild}, {guest} - {mates} will keep the weave unbroken.\"", "BOW" },
  },
  spiritual = {
    { "say", "Peace and warm welcome to {guild}'s run, {guest}! May {spirits} bless every step beside {mate} and our kin.", "BOW" },
    { "emote", "lifts an open palm in gentle greeting. \"Thank you for walking with {guild} today, {guest} - {mate} saves the finest blessings for guests!\"", "WAVE" },
    { "say", "Grateful you answered {guild}'s call for this venture, {guest}. May {spirits} keep us all whole.", "THANK" },
    { "emote", "bows with serene kindness. \"You are family under {guild}'s roof for this run, {guest}, surrounded by {mates}.\"", "NOD" },
  },
  cunning = {
    { "say", "Smart choice running with {guild}, {guest} - {mate} handles the heavy lifting while we keep the pace sharp.", "CHUCKLE" },
    { "emote", "tips a sly, welcoming grin. \"Welcome aboard this run with {guild}'s crew, {guest}. Fair warning: never wager dice against {mate}!\"", "WAVE" },
    { "say", "Glad to have you along on {guild}'s run, {guest}. Reliable company always tilts the odds our way.", "NOD" },
    { "emote", "gives a crisp approving wink. \"You landed a sweet spot with {guild}, {guest} - {mates} know every trick in this place.\"", "SALUTE" },
  },
  grim = {
    { "say", "Glad you joined {guild} for this run, {guest}. Stick near {mate} when the blades come out and we will be fine.", "NOD" },
    { "emote", "offers a brief, steady nod. \"Welcome to the run beside {guild}, {guest}. {mate} talks a lot, yet still pulls weight when it counts.\"", "SALUTE" },
    { "say", "Good having extra steel beside {guild} today, {guest}. Let us get through this clean.", "NOD" },
    { "emote", "checks the straps with quiet regard. \"No panic with {guild}, {guest} - {mates} have survived far uglier fights.\"", "NOD" },
  },
  jovial = {
    { "say", "Hey {guest}, huge welcome to {guild}'s run! Promise {mate} only bites the bosses!", "WAVE" },
    { "emote", "beams brightly across the squad. \"So glad you joined {guild}'s run today, {guest}! {mate} already promised to share snacks!\"", "CHEER" },
    { "say", "Awesome having you tag along with {guild}, {guest}! Let us make this run a blast!", "APPLAUD" },
    { "emote", "gives an upbeat two-finger salute. \"Welcome to the {guild} crew for the run, {guest} - {mates} make every pull fun!\"", "LAUGH" },
  },
  explorer = {
    { "say", "Welcome to {guild}'s expedition, {guest}! {mate} and I already charted half the shortcuts in here!", "WAVE" },
    { "emote", "waves a rolled chart with bright energy. \"Thrilled to have you exploring with {guild}, {guest} - just keep {mate} off the tripwires!\"", "CHEER" },
    { "say", "Great company for a {guild} run, {guest}! Fresh faces always bring the best luck!", "SALUTE" },
    { "emote", "grins eagerly at the squad. \"Ready for a grand trek with {guild}, {guest}? {mates} never miss a hidden chest!\"", "NOD" },
  },
  refined = {
    { "say", "Charmed to welcome you to {guild}'s outing, {guest}; I do hope {mate} remembers basic table manners today.", "BOW" },
    { "emote", "offers a poised, gracious salute. \"How lovely to host you with {guild}, {guest} - do pay no mind to {mate}'s theatricality.\"", "SALUTE" },
    { "say", "Thank you for gracing {guild}'s run with your presence, {guest}. Expect sterling standards throughout.", "NOD" },
    { "emote", "inclines the chin with velvet poise. \"Welcome to this outing with {guild}, {guest}; {mates} shall keep our venture impeccably smooth.\"", "BOW" },
  },
  eccentric = {
    { "say", "Ooh, a guest star for {guild}'s run! Welcome, {guest} - {mate} promised zero unscheduled explosions today!", "WAVE" },
    { "emote", "claps eagerly with sparkling eyes. \"Delighted to have you in {guild}'s experiment, {guest}! Watch {mate} for unexpected brilliance!\"", "CHEER" },
    { "say", "Huzzah for {guest} joining {guild} on this run! Our odds of glorious mischief just tripled!", "CHUCKLE" },
    { "emote", "scribbles an excited note in the air. \"Welcome to the party with {guild}, {guest} - {mates} will keep this run delightfully lively!\"", "APPLAUD" },
  },
  zealous = {
    { "say", "Hail, {guest}! Stand fierce beside {guild} today - {mate} and I shall blaze the trail ahead!", "SALUTE" },
    { "emote", "strikes a fervent salute. \"Welcome beneath {guild}'s banner for this charge, {guest}! Match {mate}'s fire and nothing stands!\"", "BOW" },
    { "say", "Noble ally {guest}, thank you for marching under {guild}'s standard on this run!", "CHEER" },
    { "emote", "plants a proud fist over the chest. \"No shadow endures {guild}, {guest} - {mates} bring unyielding flame!\"", "SALUTE" },
  },
  grizzled = {
    { "say", "Good having you with {guild}, {guest}. Stay close to {mate} and we will clear this without fuss.", "NOD" },
    { "emote", "gives a curt, seasoned salute. \"Welcome aboard for this run with {guild}, {guest}. {mate} looks rowdy, yet knows the job cold.\"", "SALUTE" },
    { "say", "Appreciate you filling out the party with {guild}, {guest}. Solid boots are always welcome on a run.", "NOD" },
    { "emote", "checks the grip with calm assurance. \"Easy run ahead with {guild}, {guest} - {mates} hold steady under pressure.\"", "NOD" },
  },
  humble = {
    { "say", "Warmest welcome to {guild}'s run, {guest}! So kind of you to join {mate} and our little crew today.", "WAVE" },
    { "emote", "bows softly with genuine warmth. \"Thank you for coming along with {guild}, {guest} - {mate} and I are happy to help anytime!\"", "BOW" },
    { "say", "What a lovely treat having you run with {guild}, {guest}. Wishing us all a gentle, lucky clear!", "THANK" },
    { "emote", "smiles kindly toward the group. \"Make yourself right at home on this run with {guild}, {guest}; {mates} will take great care of us.\"", "NOD" },
  },
}

-- ======================================================== GUEST FAREWELL ==
GR.LINES.guest_farewell = {
  honorable = {
    { "say", "Our deepest thanks for fighting beside {guild}, {guest}! {mate} and I would gladly share a shield-wall with you again.", "SALUTE" },
    { "emote", "offers a crisp parting bow. \"Thank you for joining {guild} for this run, {guest} - you are welcome under our banner anytime!\"", "BOW" },
    { "say", "{Farewell}, {guest}! {mates} and all of {guild} salute your valor today!", "THANK" },
    { "emote", "raises a proud salute in parting. \"Fine work alongside {guild}, {guest}; tell {mate} whenever you seek another noble run!\"", "SALUTE" },
  },
  boisterous = {
    { "say", "HUGE thanks for tearing it up with {guild}, {guest}! {mate} already wants a rematch with the next dungeon!", "WAVE" },
    { "emote", "gives a booming round of applause. \"Thanks for joining {guild} for the run, {guest} - you fit right in with our madness!\"", "APPLAUD" },
    { "say", "Catch you on the next brawl, {guest}! {mates} and the whole {guild} crew had a blast!", "WAVE" },
    { "emote", "claps heartily with a wide grin. \"Anytime you want more {guild} thunder, {guest}, just holler at me or {mate}!\"", "LAUGH" },
  },
  mystic = {
    { "say", "Gratitude for weaving your strength into {guild}'s run, {guest}. Even {mate} spoke warmly of your timing.", "BOW" },
    { "emote", "bows serenely in farewell. \"Thank you for joining {guild} today, {guest} - may bright omens guide our paths back together.\"", "THANK" },
    { "say", "{Farewell}, {guest}. {mates} and {guild} will remember this smooth venture fondly.", "WAVE" },
    { "emote", "traces a calm parting sign. \"Until our threads cross with {guild} once more, {guest} - {mate} and I wish you clear paths.\"", "NOD" },
  },
  spiritual = {
    { "say", "Blessed thanks for walking with {guild} today, {guest}! May {spirits} reward your kindness beside {mate} and us all.", "THANK" },
    { "emote", "presses a palm to the heart in parting. \"Thank you for joining {guild} for the run, {guest} - walk in peace until we meet again.\"", "BOW" },
    { "say", "{Farewell}, {guest}! {mates} and all of {guild} send warm blessings down every trail ahead.", "WAVE" },
    { "emote", "bows softly with thankful grace. \"Our doors in {guild} stay open for you, {guest} - {mate} and I are grateful for your company.\"", "BOW" },
  },
  cunning = {
    { "say", "Smooth work running with {guild}, {guest}! {mate} says you earned first call next time we need a sharp hand.", "THANK" },
    { "emote", "tips two fingers to the brow. \"Thanks for joining {guild} for this run, {guest} - clean clears and zero drama, just how we like it.\"", "SALUTE" },
    { "say", "Catch you next lockout, {guest}! {mates} and {guild} always keep room for reliable talent.", "WAVE" },
    { "emote", "flashes a satisfied parting smirk. \"Pleasure doing business with you in {guild}, {guest}; {mate} approves too!\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Appreciate you holding the line with {guild}, {guest}. {mate} and I would run with you again without blinking.", "NOD" },
    { "emote", "gives a curt, respectful salute. \"Thanks for joining {guild} for the run, {guest}. Clean steel, zero nonsense.\"", "SALUTE" },
    { "say", "{Farewell}, {guest}. {mates} and {guild} respect someone who pulls their weight.", "THANK" },
    { "emote", "offers a rare, steady parting nod. \"Good run with {guild}, {guest} - whisper me or {mate} whenever you want another.\"", "NOD" },
  },
  jovial = {
    { "say", "Thanks a ton for joining {guild} for the run, {guest}! Even {mate} behaved almost the whole time!", "THANK" },
    { "emote", "waves happily with a huge grin. \"So glad you ran with {guild}, {guest} - come hang out with us again real soon!\"", "WAVE" },
    { "say", "Take care, {guest}! {mates} and all of {guild} had such a great time with you!", "WAVE" },
    { "emote", "claps cheerfully in farewell. \"Big cheers for {guest} running with {guild}! Ping me or {mate} anytime for round two!\"", "APPLAUD" },
  },
  explorer = {
    { "say", "Awesome expedition with {guild}, {guest}! {mate} already added your name to our favorite trail partners!", "WAVE" },
    { "emote", "waves a compass warmly in farewell. \"Thanks for joining {guild} on this run, {guest} - happy trails until our next map!\"", "WAVE" },
    { "say", "Safe journeys, {guest}! {mates} and {guild} loved blazing through this place with you!", "THANK" },
    { "emote", "salutes with bright parting energy. \"Anytime you crave another {guild} adventure, {guest}, flag down {mate} or me!\"", "SALUTE" },
  },
  refined = {
    { "say", "My sincere gratitude for accompanying {guild} today, {guest}; even {mate} was impressed by your poise.", "BOW" },
    { "emote", "offers an elegant parting bow. \"Thank you for joining {guild} for this run, {guest} - you are welcome in our company anytime.\"", "THANK" },
    { "say", "{Farewell}, {guest}. {mates} and {guild} consider this outing an unmitigated delight.", "WAVE" },
    { "emote", "inclines the chin graciously. \"Splendid work with {guild}, {guest}; do send word to {mate} or me for our next excursion.\"", "BOW" },
  },
  eccentric = {
    { "say", "Bravo and thanks for surviving {guild}'s run, {guest}! {mate} says you passed our top-secret friendship test!", "WAVE" },
    { "emote", "waves both hands enthusiastically. \"Thank you for joining {guild} today, {guest} - ten out of ten, would adventure again!\"", "WAVE" },
    { "say", "Toodle-oo, {guest}! {mates} and {guild} officially award you an honorary sparkle badge!", "APPLAUD" },
    { "emote", "claps brightly with a quirky grin. \"Wonderful run with {guild}, {guest}! Tell {mate} whenever you want more glorious chaos!\"", "CHUCKLE" },
  },
  zealous = {
    { "say", "Honor and thanks to you for marching with {guild}, {guest}! {mate} and I salute your fierce resolve!", "SALUTE" },
    { "emote", "strikes a proud parting salute. \"Thank you for joining {guild} for this crusade, {guest} - stand victorious until we rally again!\"", "THANK" },
    { "say", "Go forth in glory, {guest}! {mates} and {guild} will gladly sound the horn beside you anytime!", "WAVE" },
    { "emote", "raises a bold fist in farewell. \"True valor alongside {guild}, {guest} - call on {mate} or me for the next clash!\"", "WAVE" },
  },
  grizzled = {
    { "say", "Thanks for running with {guild}, {guest}. {mate} and I do not hand out compliments lightly - solid work.", "NOD" },
    { "emote", "gives a crisp veteran salute. \"Appreciate you joining {guild} for the run, {guest}. Smooth and steady.\"", "SALUTE" },
    { "say", "Watch your step out there, {guest}. {mates} and {guild} would take you along again anytime.", "THANK" },
    { "emote", "nods once in gruff approval. \"Good boots beside {guild}, {guest} - hit up {mate} or me next time.\"", "NOD" },
  },
  humble = {
    { "say", "Heartfelt thanks for joining {guild} for the run, {guest}! {mate} and I really appreciated your kind company.", "THANK" },
    { "emote", "bows gently with a warm smile. \"Thank you so much for running with {guild}, {guest} - you are always welcome back with us!\"", "BOW" },
    { "say", "Safe travels, {guest}! {mates} and everyone in {guild} wish you the very best luck ahead!", "WAVE" },
    { "emote", "waves softly in farewell. \"Such a lovely clear with {guild}, {guest} - please message {mate} or me anytime!\"", "NOD" },
  },
}

-- ========================================================== GUILD SOCIAL ==
GR.LINES.guild_social = {
  honorable = {
    { "say", "Proud to share this line with {mate} under {guild}'s banner - steady hearts make every mile lighter.", "SALUTE" },
    { "emote", "chuckles warmly under the helm. \"Do not tell {mate}, yet {guild} truly runs smoother whenever we squad up!\"", "CHUCKLE" },
    { "say", "No finer comrades in {guild} than {mates} - together our word and steel never falter.", "NOD" },
    { "emote", "offers a friendly salute across the group. \"Keep that oath sharp, {mate} - {guild} counts on our best today!\"", "SALUTE" },
  },
  boisterous = {
    { "say", "HA! Somebody keep an eye on {mate} before we turn this {guild} run into a full-blown legend!", "LAUGH" },
    { "emote", "booms with laughter and flexes. \"Classic {guild} night - {mate} brings the chaos and I bring the noise!\"", "FLEX" },
    { "say", "Nothing beats rolling deep with {mates} - {guild} owns every hall we walk into!", "CHEER" },
    { "emote", "slaps a knee with a roaring grin. \"Hey {mate}, bet you one shiny copper {guild} clears this faster than last week!\"", "LAUGH" },
  },
  mystic = {
    { "say", "The threads of {guild} hum cleanly on this run - even {mate} seems unusually focused.", "CHUCKLE" },
    { "emote", "smiles knowingly across the circle. \"Funny how {guild} always draws the strangest omens whenever {mate} tags along.\"", "NOD" },
    { "say", "Rare balance gathers when {mates} walk together beneath the sigil of {guild}.", "BOW" },
    { "emote", "tilts the head in quiet amusement. \"Read the signs, {mate} - {guild} is bound for a memorable story on this run.\"", "CHUCKLE" },
  },
  spiritual = {
    { "say", "My spirit lifts whenever {mate} walks beside me under {guild}'s warm banner.", "BOW" },
    { "emote", "smiles with gentle humor. \"May {spirits} grant {guild} patience - and grant {mate} soft landings today!\"", "CHUCKLE" },
    { "say", "True kinship shines when {mates} gather in {guild}'s name.", "NOD" },
    { "emote", "offers a warm, serene nod. \"Blessings on our {guild} family - especially {mate} for keeping our spirits high!\"", "THANK" },
  },
  cunning = {
    { "say", "I have seen {mate} pull off wilder stunts in {guild} - relax, we have this wired.", "CHUCKLE" },
    { "emote", "flashes a knowing smirk across the crew. \"Rule one of {guild}: never blink when {mate} spots a treasure chest!\"", "LAUGH" },
    { "say", "With {mates} on the roster, {guild} hardly needs luck - though I will still take it.", "NOD" },
    { "emote", "taps the side of the nose slyly. \"Relax, {mate} - {guild} always splits the laughs right down the middle.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "If {mate} is still cracking jokes, {guild} must be in good shape today.", "NOD" },
    { "emote", "lets out a dry, rare chuckle. \"Could be worse - at least I am stuck in {guild} with {mate} instead of strangers.\"", "CHUCKLE" },
    { "say", "I trust {mates} at my back more than any armor in {guild}'s vault.", "SALUTE" },
    { "emote", "gives a weathered nod toward the crew. \"Stay upright, {mate} - {guild} hates filling out extra paperwork.\"", "NOD" },
  },
  jovial = {
    { "say", "Hey {mate}, remember our last {guild} run? Let us aim for half the chaos and twice the loot!", "LAUGH" },
    { "emote", "grins ear to ear at the squad. \"Seriously, {guild} runs with {mate} are always my favorite part of the week!\"", "CHEER" },
    { "say", "Hanging out with {mates} is why {guild} stays the best crew in Azeroth!", "APPLAUD" },
    { "emote", "chuckles happily while stretching. \"No worries at all, {mate} - {guild} laughs off the bumps together!\"", "CHUCKLE" },
  },
  explorer = {
    { "say", "Every {guild} trek with {mate} turns into a tale worth scribbling in the chronicle!", "CHEER" },
    { "emote", "taps a compass with a bright grin. \"Still not sure how {mate} finds shortcuts nobody else in {guild} knows!\"", "CHUCKLE" },
    { "say", "Best expedition team in {guild} right here with {mates} along for the ride!", "WAVE" },
    { "emote", "laughs lightly checking the pack. \"Pace looks great, {mate} - {guild} scouts never lose their spark!\"", "LAUGH" },
  },
  refined = {
    { "say", "Do try to uphold {guild}'s impeccable reputation today, {mate} - I brought my finest tea composure.", "CHUCKLE" },
    { "emote", "adjusts a cuff with dry wit. \"One always anticipates lively commentary whenever {mate} joins a {guild} outing.\"", "NOD" },
    { "say", "Truly distinguished company today - {mates} embody the very best of {guild}.", "BOW" },
    { "emote", "offers an amused, poised nod. \"Splendid spirits as ever, {mate}; {guild} would be terribly dull without you.\"", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Hypothesis confirmed: {guild} runs with {mate} produce ninety percent more giggles per pull!", "LAUGH" },
    { "emote", "wiggles fingers excitedly. \"Psst, {mate}, act natural - {guild} is about to make history again!\"", "CHUCKLE" },
    { "say", "Put {mates} in one {guild} squad and the realm's whimsy meter practically explodes!", "CHEER" },
    { "emote", "giggles while jotting invisible notes. \"Never change, {mate} - {guild} runs on pure chaotic brilliance!\"", "LAUGH" },
  },
  zealous = {
    { "say", "Our spirits burn brighter whenever {mate} rallies beside me for {guild}!", "CHEER" },
    { "emote", "lets out a fierce, proud laugh. \"Hear that resolve, {mate}? {guild}'s flame never dims even between clashes!\"", "LAUGH" },
    { "say", "United with {mates}, {guild} carries unstoppable conviction through every trial!", "SALUTE" },
    { "emote", "strikes a resolute fist to the chest. \"Keep the fire stoked, {mate} - {guild} stands fearless!\"", "NOD" },
  },
  grizzled = {
    { "say", "Still standing beside {mate} after all these {guild} runs - must be doing something right.", "NOD" },
    { "emote", "grunts with quiet amusement. \"Easy now, {mate} - save some energy for the bosses, {guild} needs both your legs.\"", "CHUCKLE" },
    { "say", "Good boots in the squad today - {mates} never leave {guild} hanging.", "SALUTE" },
    { "emote", "checks the gear with a gruff smirk. \"Not bad, {mate}. {guild} runs cleanest when we keep it loose.\"", "NOD" },
  },
  humble = {
    { "say", "Always makes me smile seeing {mate} in the group - {guild} feels like home wherever we go.", "WAVE" },
    { "emote", "chuckles warmly with a gentle grin. \"So lucky to share {guild} with {mate} - you always keep everyone smiling!\"", "CHUCKLE" },
    { "say", "Thankful for sweet company like {mates} - {guild} has the kindest folks around.", "THANK" },
    { "emote", "nods softly with quiet cheer. \"Take all the time you need, {mate}; {guild} never rushes its own.\"", "NOD" },
  },
}

-- ========================================================== GUILD BATTLE ==
GR.LINES.guild_battle = {
  honorable = {
    { "say", "Forward for {guild}! {mate}, hold the flank with me and break their line!", "ROAR" },
    { "emote", "raises steel high in rally. \"Stand firm, {mate}! Let them feel the full mettle of {guild}!\"", "SALUTE" },
    { "say", "Beside {mates}, {guild} yields not a single step - onward into battle!", "CHEER" },
    { "emote", "plants the boots squarely. \"Watch my lead, {mate} - {guild} strikes as one! {Warcry}\"", "POINT" },
  },
  boisterous = {
    { "say", "CHARGE! Try to keep up with {mate} and me - {guild} is coming through like a landslide!", "ROAR" },
    { "emote", "flexes with a fierce grin. \"Hey {mate}, last one from {guild} to land a hit buys the next round!\"", "FLEX" },
    { "say", "Make room for {mates}! {guild} is about to rattle every stone in this place!", "CHEER" },
    { "emote", "points boldly into the fray. \"Unleash the thunder, {mate} - show them how {guild} fights! {Warcry}\"", "POINT" },
  },
  mystic = {
    { "say", "Advance for {guild}! {mate}, keep your focus sharp while we unravel their guard.", "POINT" },
    { "emote", "traces a crackling arc forward. \"Time to test our weave, {mate} - {guild} strikes with precision!\"", "NOD" },
    { "say", "With {mates} aligned, {guild}'s momentum cannot be turned aside - press on!", "SALUTE" },
    { "emote", "steps forward with cool poise. \"Cover the seam, {mate}; {guild} will bend this clash to our will.\"", "POINT" },
  },
  spiritual = {
    { "say", "By {spirits}, march strong for {guild}! I have {mate}'s back through every blow!", "SALUTE" },
    { "emote", "lifts a steadying hand to the squad. \"Fear nothing, {mate} - {spirits} and {guild} stand guard beside us!\"", "CHEER" },
    { "say", "Together with {mates}, {guild} walks fearless into the storm - onward!", "ROAR" },
    { "emote", "draws a calm breath before the pull. \"Stay close, {mate}; {guild} endures every trial as one.\"", "NOD" },
  },
  cunning = {
    { "say", "Eyes up, {guild} - {mate}, you draw the glare and we will clean out their pockets!", "CHUCKLE" },
    { "emote", "points sharply toward the next pack. \"Keep it tight, {mate} - {guild} pulls clean and hits dirty!\"", "POINT" },
    { "say", "With {mates} backing this play, {guild} already holds every winning card - move in!", "SALUTE" },
    { "emote", "grins wickedly before the clash. \"Watch the flank, {mate}; {guild} never lets a mark slip away!\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Move up, {guild}. {mate}, stay sharp - we cut through them and keep walking.", "NOD" },
    { "emote", "tightens the grip without flinching. \"I have your flank, {mate}. Show them {guild} does not bend.\"", "POINT" },
    { "say", "With {mates} holding the ground, {guild} finishes every fight we start.", "SALUTE" },
    { "emote", "steps into the breach steadily. \"Keep breathing, {mate} - {guild} hits harder than they do.\"", "ROAR" },
  },
  jovial = {
    { "say", "Let us go, {guild}! Somebody keep {mate} out of trouble - or at least make it look cool!", "CHEER" },
    { "emote", "pumps a fist with a bright grin. \"Ready to roll, {mate}? {guild} is about to make this look easy!\"", "FLEX" },
    { "say", "Onward with {mates}! Nothing stops the {guild} express once we get moving!", "ROAR" },
    { "emote", "points eagerly down the corridor. \"Right behind you, {mate} - let us show them {guild} spirit!\"", "POINT" },
  },
  explorer = {
    { "say", "Onward for {guild}! {mate}, race you to the next landmark - watch for ambushes!", "CHEER" },
    { "emote", "points briskly ahead. \"Trail is hot, {mate}! Let us push forward and claim this ground for {guild}!\"", "POINT" },
    { "say", "With {mates} on point, {guild} blazes right through whatever waits ahead!", "ROAR" },
    { "emote", "salutes sharply before the pull. \"Keep pace, {mate} - {guild} scouts never back down!\"", "SALUTE" },
  },
  refined = {
    { "say", "Shall we proceed, {guild}? {mate}, do try to keep the carnage reasonably tidy.", "SALUTE" },
    { "emote", "gestures smoothly toward the foe. \"After you, {mate} - let us demonstrate {guild}'s superior form!\"", "POINT" },
    { "say", "With {mates} in formation, {guild} shall dispatch this rabble effortlessly.", "NOD" },
    { "emote", "lifts the chin with cool poise. \"Precision and flair, {mate} - show them {guild}'s caliber!\"", "SALUTE" },
  },
  eccentric = {
    { "say", "Full speed ahead, {guild}! {mate}, test the shiny buttons - for science and glory!", "CHEER" },
    { "emote", "points wildly into the fray. \"Charge, {mate}! Let us see how fast {guild} can turn them into loot!\"", "POINT" },
    { "say", "With {mates} unleashed, {guild} is basically an unstoppable force of weirdness - onward!", "ROAR" },
    { "emote", "grins mischievously before the pull. \"Watch this trick, {mate} - {guild} style! {Warcry}\"", "CHUCKLE" },
  },
  zealous = {
    { "say", "Strike true for {guild}! {mate}, burn through their ranks and spare no shadow!", "ROAR" },
    { "emote", "points with blazing conviction. \"Forward, {mate}! Carry the unyielding fire of {guild} into the clash!\"", "POINT" },
    { "say", "Beside {mates}, {guild} marches like righteous thunder - shatter them!", "CHEER" },
    { "emote", "raises a defiant fist. \"Hold nothing back, {mate} - glory awaits {guild}! {Warcry}\"", "ROAR" },
  },
  grizzled = {
    { "say", "Tighten up, {guild}. {mate}, watch the corners and we will chew right through them.", "NOD" },
    { "emote", "signals forward with a crisp gesture. \"On my mark, {mate} - {guild} gets it done clean.\"", "POINT" },
    { "say", "With {mates} on the line, {guild} does not need speeches - move in.", "SALUTE" },
    { "emote", "sets a steady stance. \"Cover my blind side, {mate}; {guild} owns this floor.\"", "NOD" },
  },
  humble = {
    { "say", "Ready whenever you are, {guild}! Stay safe up there, {mate} - I am right behind you!", "SALUTE" },
    { "emote", "nods with quiet courage. \"We can do this together, {mate} - {guild} always pulls through!\"", "CHEER" },
    { "say", "Side by side with {mates}, {guild} can face anything ahead - let us go!", "NOD" },
    { "emote", "raises a steady hand in support. \"Got your back all the way, {mate}; onward for {guild}!\"", "SALUTE" },
  },
}

-- ========================================================= GUILD VICTORY ==
GR.LINES.guild_victory = {
  honorable = {
    { "say", "A proud triumph for {guild}! Well fought, {mate} - may fortune crown your rolls!", "CONGRATULATE" },
    { "emote", "salutes the squad proudly. \"Splendid steel, {mate}! {guild} wears another clean victory today!\"", "SALUTE" },
    { "say", "Glory to {mates} and the banner of {guild} - every strike rang true!", "CHEER" },
    { "emote", "applauds with steady honor. \"Well earned, {mate}! May the spoils bless {guild} richly!\"", "APPLAUD" },
  },
  boisterous = {
    { "say", "BOOM! Another boss flattened by {guild}! Way to crush it, {mate}!", "CHEER" },
    { "emote", "roars with pride and claps loud. \"HAHA! Look at {mate} tearing it up for {guild} - bring on the shiny loot!\"", "APPLAUD" },
    { "say", "HUGE cheers for {mates}! {guild} stays undefeated and loud!", "ROAR" },
    { "emote", "flexes triumphantly toward the crew. \"High fives all around, {mate} - nobody tops {guild}!\"", "CONGRATULATE" },
  },
  mystic = {
    { "say", "A luminous win for {guild}! Fine craft, {mate} - may high omens bless the spoils.", "APPLAUD" },
    { "emote", "bows with quiet delight. \"Well woven, {mate} - {guild}'s constellation shines brighter after that fight.\"", "CONGRATULATE" },
    { "say", "With {mates} moving in harmony, {guild} turns every trial into triumph.", "CHEER" },
    { "emote", "applauds softly across the room. \"May fortune smile on {mate} and every hand of {guild} on this run.\"", "BOW" },
  },
  spiritual = {
    { "say", "Praise {spirits} for a clean {guild} victory! Well done, {mate} - may blessings fill your bags!", "CONGRATULATE" },
    { "emote", "lifts open hands in joyful thanks. \"Grace shone upon {guild} through {mate} and our whole circle today!\"", "CHEER" },
    { "say", "Joy and fortune to {mates} - {spirits} smiled warmly on {guild}!", "APPLAUD" },
    { "emote", "bows in grateful celebration. \"What a blessing to share that win with {mate} and {guild}!\"", "THANK" },
  },
  cunning = {
    { "say", "Clean kill, heavy pockets - classic {guild}! Nice work, {mate}, hope your dice run hot!", "APPLAUD" },
    { "emote", "claps twice with a sly grin. \"Textbook {guild} execution, {mate} - now let us see what shiny loot dropped!\"", "CHUCKLE" },
    { "say", "Score another win in {guild}'s ledger for {mates} - smooth as silk!", "CONGRATULATE" },
    { "emote", "tips a sharp salute to the squad. \"Top-shelf work, {mate}! May the loot table spoil {guild} on this run.\"", "SALUTE" },
  },
  grim = {
    { "say", "Down they go. Good work, {mate} - {guild} earned every copper of that kill.", "NOD" },
    { "emote", "gives a rare, proud nod. \"Clean fight, {mate}. That is how {guild} gets results.\"", "CONGRATULATE" },
    { "say", "Still standing beside {mates} - another solid mark for {guild}.", "SALUTE" },
    { "emote", "wipes the dust off calmly. \"Hope the drops treat {mate} and {guild} better than that boss did.\"", "NOD" },
  },
  jovial = {
    { "say", "WOOHOO! Way to go, {guild}! Huge props to {mate} - fingers crossed for shiny drops!", "CHEER" },
    { "emote", "cheers and claps eagerly. \"Yes! Crushed it, {mate} - {guild} runs just keep getting better!\"", "APPLAUD" },
    { "say", "Big grats and high fives to {mates} - {guild} nailed that fight!", "CONGRATULATE" },
    { "emote", "grins brightly across the group. \"Lucky rolls to {mate} and all of {guild} - we earned it!\"", "CHEER" },
  },
  explorer = {
    { "say", "What a milestone for {guild}! Brilliant work out there, {mate} - check the loot!", "CHEER" },
    { "emote", "applauds with sparkling trail pride. \"Another trophy for {guild}'s chronicle, {mate}! Wishing you rare finds!\"", "APPLAUD" },
    { "say", "Bravo to {mates}! {guild} just conquered another page on the map!", "CONGRATULATE" },
    { "emote", "pumps a fist cheerfully. \"Clean sweep, {mate} - may the treasure chest spoil {guild} rotten!\"", "CHEER" },
  },
  refined = {
    { "say", "Exquisite execution, {guild}! My compliments, {mate} - effortless poise from start to finish.", "APPLAUD" },
    { "emote", "offers crisp, polished applause. \"Magnificently handled, {mate}; {guild} claims victory with unmatched grace.\"", "CONGRATULATE" },
    { "say", "My warmest felicitations to {mates} - another sterling triumph for {guild}.", "BOW" },
    { "emote", "inclines the head approvingly. \"May the spoils prove worthy of {mate} and {guild}'s fine form.\"", "SALUTE" },
  },
  eccentric = {
    { "say", "EUREKA! {guild} triumphs again! Gold star for {mate} and maximum luck on the loot!", "CHEER" },
    { "emote", "claps wildly with a huge grin. \"Magnificent chaos, {mate}! Put another sparkle in {guild}'s trophy log!\"", "APPLAUD" },
    { "say", "Huzzah for {mates}! {guild} just broke the awesomeness scale!", "CONGRATULATE" },
    { "emote", "bounces lightly in celebration. \"Quick, {mate}, rub the lucky charm - {guild} deserves purple sparkles!\"", "DANCE" },
  },
  zealous = {
    { "say", "GLORY to {guild}! Fierce strike, {mate} - our banner rises higher in triumph!", "ROAR" },
    { "emote", "raises a blazing cheer. \"Victory belongs to {guild}! Well conquered, {mate} - claim the spoils!\"", "CHEER" },
    { "say", "Unstoppable beside {mates} - another righteous victory for {guild}!", "CONGRATULATE" },
    { "emote", "salutes with fervent pride. \"May fortune bless {mate} and all of {guild} for that blazing win!\"", "SALUTE" },
  },
  grizzled = {
    { "say", "Clean kill, {guild}. Solid work, {mate} - grab the loot and check your gear.", "NOD" },
    { "emote", "gives a crisp nod of approval. \"Textbook job, {mate}. {guild} made short work of them.\"", "CONGRATULATE" },
    { "say", "Good hustle from {mates} - {guild} keeps the streak rolling.", "SALUTE" },
    { "emote", "claps once with gruff satisfaction. \"Well earned, {mate}. Hope the drops pay out for {guild}.\"", "APPLAUD" },
  },
  humble = {
    { "say", "Oh, wonderful job, {guild}! So proud of you, {mate} - wishing everyone lucky rolls!", "CONGRATULATE" },
    { "emote", "claps warmly with beaming pride. \"Hooray for {mate} and all of {guild} - that went so smoothly!\"", "APPLAUD" },
    { "say", "Heartfelt cheers to {mates}! What a joyful victory to share in {guild}!", "CHEER" },
    { "emote", "smiles gently at the squad. \"May the sweetest treasures drop for {mate} and our dear {guild} family!\"", "THANK" },
  },
}

-- ======================================================== GUILD FAREWELL ==
GR.LINES.guild_farewell = {
  honorable = {
    { "say", "{Farewell}, {guild}! An honor marching beside {mate} - see you in guild chat!", "SALUTE" },
    { "emote", "offers a crisp parting salute. \"Fine campaign, {mate} - keep {guild}'s crest shining till we rally again!\"", "BOW" },
    { "say", "Thank you for a noble run, {mates}! Proud to wear the colors of {guild} with you all.", "THANK" },
    { "emote", "bows with steady camaraderie. \"Safe roads ahead, {mate} - {guild} stands ready whenever you call!\"", "WAVE" },
  },
  boisterous = {
    { "say", "Later, {guild}! Catch you in guild chat, {mate} - save some thunder for tomorrow!", "WAVE" },
    { "emote", "waves a big fist in farewell. \"Killer run, {mate}! Nobody throws down like a full {guild} crew!\"", "BOW" },
    { "say", "Massive thanks to {mates} - full {guild} runs hit ten times harder!", "LAUGH" },
    { "emote", "claps heartily at the squad. \"Holler anytime for round two, {mate} - {guild} forever!\"", "APPLAUD" },
  },
  mystic = {
    { "say", "{Farewell}, {guild}. A pleasure sharing the weave with {mate} today.", "BOW" },
    { "emote", "inclines the head serenely in parting. \"Walk in balance, {mate} - until {guild}'s circle gathers once more.\"", "WAVE" },
    { "say", "Gratitude to {mates} for a harmonious {guild} venture - peace on every path ahead.", "THANK" },
    { "emote", "traces a gentle parting sign. \"Clear omens to {mate} and all of {guild} until our next run.\"", "NOD" },
  },
  spiritual = {
    { "say", "{Farewell}, {guild}! May {spirits} bless {mate} and keep our whole family safe.", "BOW" },
    { "emote", "presses a palm to the heart in parting. \"Thank you for walking beside me, {mate} - peace upon {guild}!\"", "THANK" },
    { "say", "Deepest gratitude to {mates} for such a warm {guild} run - walk gently!", "WAVE" },
    { "emote", "bows with soft blessing. \"May {spirits} guard {mate} and bring {guild} back together in joy.\"", "BOW" },
  },
  cunning = {
    { "say", "Catch you in guild chat, {mate} - another clean payday for {guild}!", "WAVE" },
    { "emote", "gives a crisp parting wink. \"Stay sharp out there, {mate}; {guild} runs best when we squad up.\"", "CHUCKLE" },
    { "say", "Props to {mates} - smooth work all around for {guild}, see you next lockout!", "THANK" },
    { "emote", "taps two fingers to the brow. \"Good hustle, {mate}. Keep {guild}'s coin purse heavy till next time!\"", "SALUTE" },
  },
  grim = {
    { "say", "{Farewell}, {guild}. Good running beside you, {mate} - come back in one piece.", "NOD" },
    { "emote", "gives a brief, steady parting salute. \"Solid work, {mate}. Same time next run for {guild}.\"", "SALUTE" },
    { "say", "Appreciate the backup, {mates}. Full {guild} runs mean fewer headaches.", "THANK" },
    { "emote", "nods once before turning away. \"Stay upright, {mate} - {guild} still needs you.\"", "NOD" },
  },
  jovial = {
    { "say", "See you in guild chat, {mate}! Best time ever running with the {guild} crew!", "WAVE" },
    { "emote", "waves happily with a wide grin. \"Thanks for the laughs, {mate} - love our full {guild} runs!\"", "BOW" },
    { "say", "Huge thanks to {mates} - {guild} nights with you all never disappoint!", "THANK" },
    { "emote", "claps cheerfully in farewell. \"Catch you real soon, {mate} - ping {guild} anytime for another!\"", "APPLAUD" },
  },
  explorer = {
    { "say", "Happy trails, {guild}! Bring back fresh stories for guild chat, {mate}!", "WAVE" },
    { "emote", "waves a rolled map cheerfully. \"What a blast, {mate} - can not wait for {guild}'s next expedition!\"", "BOW" },
    { "say", "Thanks for blazing the path, {mates}! Full {guild} treks are pure gold!", "THANK" },
    { "emote", "salutes with upbeat parting energy. \"See you at the next frontier, {mate} - onward, {guild}!\"", "SALUTE" },
  },
  refined = {
    { "say", "Until we reconvene in {guild}, {mate} - a thoroughly splendid outing as always.", "BOW" },
    { "emote", "offers a graceful parting bow. \"My warmest thanks, {mate}; {guild} truly sets the gold standard.\"", "THANK" },
    { "say", "{Farewell}, {mates}. Sharing a full {guild} excursion with you all is a genuine pleasure.", "WAVE" },
    { "emote", "inclines the chin smoothly. \"Do travel in style, {mate} - see you back in {guild} chat.\"", "NOD" },
  },
  eccentric = {
    { "say", "Catch you in {guild} chat, {mate}! Save any weird trinkets for guild show-and-tell!", "WAVE" },
    { "emote", "waves both hands with a sparkling grin. \"Ten out of ten run, {mate} - {guild} strikes gold again!\"", "CHUCKLE" },
    { "say", "Toodle-oo and huge thanks to {mates} - full {guild} squads are pure magic!", "WAVE" },
    { "emote", "claps eagerly in farewell. \"Stay wonderfully chaotic, {mate} - until {guild}'s next experiment!\"", "APPLAUD" },
  },
  zealous = {
    { "say", "March fierce, {guild}! Proud to carry the flame beside {mate} - until our next rally!", "SALUTE" },
    { "emote", "salutes boldly in parting. \"Stay unyielding, {mate} - {guild} shall triumph again soon!\"", "WAVE" },
    { "say", "Honor and thanks to {mates}! A full {guild} charge leaves only victory behind!", "WAVE" },
    { "emote", "plants a firm fist to the chest. \"Carry {guild}'s fire onward, {mate} - see you at muster!\"", "SALUTE" },
  },
  grizzled = {
    { "say", "Good run, {guild}. Watch your back out there, {mate} - catch you in guild chat.", "NOD" },
    { "emote", "gives a curt veteran parting salute. \"Clean job, {mate}. Always easier with full {guild}.\"", "SALUTE" },
    { "say", "Thanks for holding steady, {mates}. {guild} gets work done right.", "THANK" },
    { "emote", "nods once with gruff warmth. \"Keep your gear mended, {mate} - see you at the next {guild} pull.\"", "NOD" },
  },
  humble = {
    { "say", "Take good care, {mate}! Always so grateful to share {guild} runs with you!", "WAVE" },
    { "emote", "bows softly with a warm smile. \"Thank you for such a lovely time, {mate} - see you back in {guild}!\"", "THANK" },
    { "say", "Warmest thanks to {mates}! Full {guild} runs with kind friends mean the world.", "BOW" },
    { "emote", "waves gently in farewell. \"Wishing sweet luck to {mate} and all of {guild} until next time!\"", "NOD" },
  },
}

-- ========================================================== GOATED GUEST ==
-- 26 lines (13 voices x 2): recognizing a GOATED-marked {guest} running with {guild}.
GR.LINES.goated_guest = {
  honorable = {
    { "say", "Word of your valor precedes you across {guild}, {guest} - an honor to fight beside a proven legend!", "SALUTE" },
    { "emote", "offers a deep salute of respect. \"All of {guild} speaks highly of {guest} - our ranks shine brighter today!\"", "BOW" },
  },
  boisterous = {
    { "say", "OH YEAH! {guild} remembers how {guest} crushes dungeons - this run is already in the bag!", "CHEER" },
    { "emote", "booms with applause and flexes. \"Look who {guild} landed today - {guest} is certified legendary!\"", "APPLAUD" },
  },
  mystic = {
    { "say", "Bright renown follows {guest} through the halls of {guild} - rare harmony meets our banner today.", "BOW" },
    { "emote", "inclines the head with luminous regard. \"{guild} holds {guest} in highest esteem; the omens approve!\"", "NOD" },
  },
  spiritual = {
    { "say", "May {spirits} bless {guest} tenfold - {guild} still remembers the grace you brought to our line!", "THANK" },
    { "emote", "presses a grateful palm to the chest. \"Every tale in {guild} praises {guest} - blessed company indeed!\"", "BOW" },
  },
  cunning = {
    { "say", "Top-tier company already - {guild} keeps a short list of legends, and {guest} is right at the top!", "SALUTE" },
    { "emote", "flashes an impressed grin. \"Relax, folks - {guild} already vetted {guest}, and the odds just spiked!\"", "CHUCKLE" },
  },
  grim = {
    { "say", "{guild} does not hand out high marks lightly, {guest}. Glad to see your steel on our side again.", "NOD" },
    { "emote", "gives a crisp, seasoned salute. \"Everyone in {guild} knows {guest} delivers when it gets ugly.\"", "SALUTE" },
  },
  jovial = {
    { "say", "WHOA, {guest} is with us! Everyone in {guild} raves about running with you - this is gonna rule!", "CHEER" },
    { "emote", "beams and claps happily. \"Instant good vibes when {guild} gets to run with a star like {guest}!\"", "APPLAUD" },
  },
  explorer = {
    { "say", "Famous trailblazer alert! {guild}'s chronicles already have gold marks next to {guest}'s name!", "CHEER" },
    { "emote", "salutes eagerly with sparkling eyes. \"Best news all day for {guild} - {guest} is back on the expedition!\"", "SALUTE" },
  },
  refined = {
    { "say", "Ah, the celebrated {guest}! {guild} speaks of your exemplary form with genuine admiration.", "BOW" },
    { "emote", "offers refined, approving applause. \"Sterling reputation across {guild}, {guest} - a privilege as always.\"", "APPLAUD" },
  },
  eccentric = {
    { "say", "SOUND THE TRUMPETS! {guild}'s official Hall of Awesome has {guest} framed in pure glitter!", "CHEER" },
    { "emote", "bounces eagerly with sparkling eyes. \"Scientific fact in {guild}: adding {guest} doubles the magic!\"", "APPLAUD" },
  },
  zealous = {
    { "say", "Hail to {guest}, whose fierce deeds echo through {guild}! Together we shall blaze through every foe!", "BOW" },
    { "emote", "strikes a fervent salute. \"{guild} salutes a true champion in {guest} - glory rides beside us!\"", "SALUTE" },
  },
  grizzled = {
    { "say", "Heard plenty of good words about {guest} back in {guild}. Solid hands make clean runs.", "NOD" },
    { "emote", "nods with gruff veteran respect. \"Rare to earn {guild}'s gold seal, {guest} - glad you are here.\"", "SALUTE" },
  },
  humble = {
    { "say", "Oh, how wonderful to run with {guest}! Everyone in {guild} says the kindest things about you!", "WAVE" },
    { "emote", "bows with beaming admiration. \"What a blessing for {guild} to share another run with the amazing {guest}!\"", "THANK" },
  },
}

-- ======================================================= WINGMAN WELCOME ==
-- 26 lines (13 voices x 2): light friendly 2-FF wingman welcome naming {guest} and guildmate {mate} for the run.
GR.LINES.wingman_welcome = {
  honorable = {
    { "say", "Glad to have you along for this run, {guest}! {mate} and I will keep your flank steady.", "SALUTE" },
    { "emote", "offers a crisp nod of welcome. \"Welcome aboard the party, {guest} - {mate} and I have your back.\"", "BOW" },
  },
  boisterous = {
    { "say", "Welcome to the run, {guest}! Stick with me and {mate} and we will tear right through this place!", "CHEER" },
    { "emote", "grins wide and claps once. \"Glad you jumped into the party, {guest} - {mate} and I are ready to roll!\"", "LAUGH" },
  },
  mystic = {
    { "say", "Well met for this venture, {guest}. {mate} and I are glad to share the path with you.", "BOW" },
    { "emote", "inclines the head warmly. \"Welcome to the group, {guest} - {mate} and I foresee a smooth run.\"", "NOD" },
  },
  spiritual = {
    { "say", "Warm welcome to our party, {guest}! May {spirits} bless this run beside {mate} and you.", "BOW" },
    { "emote", "lifts an open hand in gentle welcome. \"Grateful to share this journey with you and {mate}, {guest}.\"", "WAVE" },
  },
  cunning = {
    { "say", "Welcome aboard for this run, {guest}! Between you, me, and {mate}, the odds look mighty fine.", "CHUCKLE" },
    { "emote", "tips a friendly wink. \"Glad you joined the party, {guest} - just keep an eye on {mate}'s loot luck!\"", "WAVE" },
  },
  grim = {
    { "say", "Welcome to the party, {guest}. {mate} and I hold our ground; stick close and we clear this clean.", "NOD" },
    { "emote", "gives a steady nod of greeting. \"Good to have you on this run, {guest} - {mate} pulls weight too.\"", "SALUTE" },
  },
  jovial = {
    { "say", "Hey {guest}, welcome to the group! {mate} and I are stoked to tackle this run with you!", "WAVE" },
    { "emote", "beams brightly at the squad. \"So glad you hopped in, {guest} - promise {mate} behaves on the first pull!\"", "CHEER" },
  },
  explorer = {
    { "say", "Welcome aboard this expedition, {guest}! {mate} and I are ready to chart every corner with you!", "CHEER" },
    { "emote", "waves a rolled map in greeting. \"Awesome having you in the party, {guest} - {mate} knows the shortcuts!\"", "WAVE" },
  },
  refined = {
    { "say", "Charmed to have you in the party for this outing, {guest}; {mate} and I anticipate sterling work.", "BOW" },
    { "emote", "offers a poised, welcoming nod. \"Welcome to our venture, {guest} - {mate} is surprisingly dependable.\"", "SALUTE" },
  },
  eccentric = {
    { "say", "Huzzah, welcome to the party, {guest}! {mate} and I were just warming up for some glorious mischief!", "CHEER" },
    { "emote", "claps brightly with sparkling eyes. \"Delighted to run with you, {guest} - watch {mate} for surprises!\"", "WAVE" },
  },
  zealous = {
    { "say", "Hail and welcome to the charge, {guest}! Stand fierce beside {mate} and me on this run!", "SALUTE" },
    { "emote", "strikes a resolute salute. \"Glad to march with you, {guest} - {mate} and I bring full fire!\"", "BOW" },
  },
  grizzled = {
    { "say", "Welcome to the lineup, {guest}. {mate} and I keep it steady - let us get this run done clean.", "NOD" },
    { "emote", "offers a curt, friendly salute. \"Good having you along, {guest} - {mate} watches the corners.\"", "SALUTE" },
  },
  humble = {
    { "say", "Warmest welcome to the group, {guest}! {mate} and I are so glad to share this run with you.", "WAVE" },
    { "emote", "smiles kindly toward the party. \"So lovely having you along, {guest} - {mate} and I are happy to help!\"", "BOW" },
  },
}

-- ============================================================ ALT BANTER ==
-- 26 lines (13 voices x 2): playful alt-to-main banter naming {mate}, {main}, and {guild}.
GR.LINES.alt_banter = {
  honorable = {
    { "say", "Fine steel on {mate} today - though {guild} knows {main} taught those instincts well!", "SALUTE" },
    { "emote", "chuckles warmly beneath the helm. \"Do not tell {main}, yet {mate} might steal {guild}'s spotlight today!\"", "CHUCKLE" },
  },
  boisterous = {
    { "say", "HAHA! Good seeing {mate} stretch those legs for {guild} - do not tell {main} we are having more fun!", "LAUGH" },
    { "emote", "roars with a wide grin. \"Look out {guild}, {mate} is out of the stables while {main} takes a nap!\"", "CHEER" },
  },
  mystic = {
    { "say", "A different mask in {guild}'s weave, yet {mate} moves with the unmistakable cadence of {main}.", "CHUCKLE" },
    { "emote", "smiles knowingly across the squad. \"New guise on {mate}, same clever spark {guild} knows from {main}.\"", "NOD" },
  },
  spiritual = {
    { "say", "May {spirits} bless {mate} just as warmly as {guild} blesses {main} on every venture!", "BOW" },
    { "emote", "smiles gently at the squad. \"Different name on {mate}, same generous heart {guild} cherishes in {main}.\"", "CHUCKLE" },
  },
  cunning = {
    { "say", "Clever disguise, {mate} - though nobody in {guild} is fooled when you pull the exact tricks {main} uses!", "CHUCKLE" },
    { "emote", "winks slyly across the party. \"Careful, {mate} - gear up too fast and {guild} will bench {main}!\"", "LAUGH" },
  },
  grim = {
    { "say", "New armor on {mate}, same steady grit {guild} counts on from {main}. Works for me.", "NOD" },
    { "emote", "lets out a dry smirk. \"Keep {mate} alive - {guild} does not want {main} grumbling later.\"", "CHUCKLE" },
  },
  jovial = {
    { "say", "Yay, {mate} gets to play today! Shh, {guild} - nobody tell {main} who the favorite really is!", "LAUGH" },
    { "emote", "grins cheekily at the party. \"Loving the {mate} tour for {guild} - tell {main} we said hi!\"", "WAVE" },
  },
  explorer = {
    { "say", "Fresh boots on {mate}, same fearless trail sense {guild} loves whenever {main} leads the way!", "CHEER" },
    { "emote", "chuckles while tapping a map. \"Careful, {mate} - explore too well and {guild} will promote you past {main}!\"", "CHUCKLE" },
  },
  refined = {
    { "say", "What a delightful change of wardrobe, {mate} - though {guild} still detects {main}'s signature flair.", "CHUCKLE" },
    { "emote", "offers an amused, poised nod. \"Do assure {main} that {mate} is upholding {guild}'s standards admirably.\"", "BOW" },
  },
  eccentric = {
    { "say", "Plot twist in {guild}! {mate} sneaks onto the roster while {main} is totally not watching!", "LAUGH" },
    { "emote", "giggles behind an open hand. \"Secret {guild} poll: {mate} is winning best alternate identity over {main}!\"", "CHUCKLE" },
  },
  zealous = {
    { "say", "New vessel, same unyielding flame! {mate} carries the fierce spirit {guild} honors in {main}!", "SALUTE" },
    { "emote", "salutes with blazing pride. \"Whether as {main} or {mate}, your resolve strengthens {guild}!\"", "CHEER" },
  },
  grizzled = {
    { "say", "Bringing {mate} off the bench for {guild}? Good call - keeps {main}'s gear from getting all the dents.", "NOD" },
    { "emote", "grunts with gruff amusement. \"Different name on {mate}, same sharp habits {guild} knows from {main}.\"", "CHUCKLE" },
  },
  humble = {
    { "say", "So fun seeing {mate} out on a {guild} run - {main} must be proud watching you shine!", "WAVE" },
    { "emote", "smiles warmly at the group. \"Lucky {guild} gets both {main} and {mate} brightening our adventures!\"", "CHUCKLE" },
  },
}

-- ============================================================ GUILD TANK ==
-- 26 lines (13 voices x 2): guildmate tank callouts naming {tank} and {guild}.
GR.LINES.guild_tank = {
  honorable = {
    { "say", "Hold the vanguard, {tank}! Behind your steadfast shield, {guild} fears no foe!", "SALUTE" },
    { "emote", "salutes the front line firmly. \"With {tank} anchoring our wall, {guild} shall never break!\"", "NOD" },
  },
  boisterous = {
    { "say", "SMASH RIGHT IN, {tank}! Let them bounce off {guild}'s toughest iron wall!", "ROAR" },
    { "emote", "flexes with booming confidence. \"Point {tank} at the biggest monster and watch {guild} flatten the room!\"", "FLEX" },
  },
  mystic = {
    { "say", "Steady anchor in the storm, {tank} - while you hold their wrath, {guild} unravels them cleanly.", "NOD" },
    { "emote", "traces a ward of focus. \"Let {tank} draw the tempest; {guild} strikes with serene precision.\"", "SALUTE" },
  },
  spiritual = {
    { "say", "May {spirits} fortify {tank}'s shield as {guild} marches unafraid into the fray!", "BOW" },
    { "emote", "lifts a blessing hand toward the front. \"Stand strong, {tank} - {spirits} and {guild} guard your back!\"", "SALUTE" },
  },
  cunning = {
    { "say", "Keep their eyes glued on you, {tank} - the rest of {guild} will handle the dirty work behind them!", "CHUCKLE" },
    { "emote", "smirks toward the vanguard. \"Best job in {guild}: let {tank} take the punches while we collect the glory!\"", "POINT" },
  },
  grim = {
    { "say", "Your pull, {tank}. Hold them steady and {guild} will put them in the dirt.", "NOD" },
    { "emote", "checks the stance behind the vanguard. \"Clean threat from {tank}, clean finish from {guild}.\"", "SALUTE" },
  },
  jovial = {
    { "say", "Lead the charge, {tank}! Nobody holds a line like {guild}'s unstoppable frontliner!", "CHEER" },
    { "emote", "pumps a fist eagerly. \"All aboard the {tank} train - {guild} is rolling right behind you!\"", "POINT" },
  },
  explorer = {
    { "say", "Blaze the trail up front, {tank}! With you on point, {guild} can chart any dungeon!", "CHEER" },
    { "emote", "points briskly past the vanguard. \"You break the path, {tank}, and {guild} clears every corner!\"", "SALUTE" },
  },
  refined = {
    { "say", "Impeccable poise on the vanguard, {tank} - do hold their attention while {guild} dismantles them.", "SALUTE" },
    { "emote", "inclines the chin approvingly. \"With {tank} commanding the front, {guild} operates like clockwork.\"", "NOD" },
  },
  eccentric = {
    { "say", "Release the mighty {tank}! Go soak the bonks while {guild} unleashes shiny mayhem!", "CHEER" },
    { "emote", "points dramatically forward. \"Step one of {guild}'s master plan: {tank} stands tall and wins!\"", "POINT" },
  },
  zealous = {
    { "say", "Unbreakable bulwark of {guild}, {tank}! Hold fast and let our righteous fury shatter them!", "ROAR" },
    { "emote", "strikes the chest in fierce salute. \"Stand like iron, {tank} - {guild} storms forward behind you!\"", "SALUTE" },
  },
  grizzled = {
    { "say", "Good positioning, {tank}. Keep them facing away and {guild} will chew right through.", "NOD" },
    { "emote", "gives a curt nod to the front line. \"Solid steel up front from {tank} - {guild} is in safe hands.\"", "SALUTE" },
  },
  humble = {
    { "say", "Thank you for keeping us safe up front, {tank} - {guild} always feels braver behind you!", "THANK" },
    { "emote", "salutes warmly toward the vanguard. \"Watch your footing, {tank} - all of {guild} is cheering you on!\"", "CHEER" },
  },
}

-- ========================================================== GUILD HEALER ==
-- 26 lines (13 voices x 2): guildmate healer callouts naming {healer} and {guild}.
GR.LINES.guild_healer = {
  honorable = {
    { "say", "Guard {healer} and keep their mana full - {guild} stands unbroken through their steady hand!", "SALUTE" },
    { "emote", "bows gratefully toward the backline. \"Our deepest gratitude, {healer} - {guild} fights bold knowing you watch over us!\"", "THANK" },
  },
  boisterous = {
    { "say", "NOBODY TOUCH {healer}! Keep our lifeline happy and {guild} can brawl all night!", "ROAR" },
    { "emote", "cheers loud toward the backline. \"Big shoutout to {healer} for keeping {guild} standing through our wild pulls!\"", "CHEER" },
  },
  mystic = {
    { "say", "Preserve {healer}'s clarity and {guild}'s thread shall never fray - pure balance in motion.", "BOW" },
    { "emote", "offers a serene nod of thanks. \"Quiet mastery from {healer} keeps every pulse of {guild} aligned.\"", "THANK" },
  },
  spiritual = {
    { "say", "May {spirits} replenish {healer}'s wellspring - {guild} is truly blessed by your mending!", "THANK" },
    { "emote", "bows with heartfelt reverence. \"Every life saved by {healer} shines as grace upon {guild}.\"", "BOW" },
  },
  cunning = {
    { "say", "Rule two of {guild}: tip {healer} well and never pull while they are drinking!", "CHUCKLE" },
    { "emote", "tips a sly salute to the backline. \"Keep {healer} cozy and {guild} basically cheats mortality!\"", "SALUTE" },
  },
  grim = {
    { "say", "Let {healer} drink. As long as {healer} breathes, {guild} finishes this run.", "NOD" },
    { "emote", "offers a rare, grateful nod. \"Good saves, {healer}. You keep {guild} out of the graveyard.\"", "THANK" },
  },
  jovial = {
    { "say", "Huge hugs and high fives for {healer}! Keep that mana topped and {guild} is unstoppable!", "CHEER" },
    { "emote", "applauds brightly toward the backline. \"MVP alert - {healer} is carrying {guild}'s health bars like a pro!\"", "APPLAUD" },
  },
  explorer = {
    { "say", "Give {healer} a breather whenever needed - {guild} goes twice as far with a fresh lifeline!", "SALUTE" },
    { "emote", "waves cheerfully to the backline. \"Thanks for patching up {guild}'s scrapes on the trail, {healer}!\"", "THANK" },
  },
  refined = {
    { "say", "Do afford {healer} a moment of tranquility; {guild} owes its crisp survival to their artistry.", "BOW" },
    { "emote", "offers graceful applause. \"Exquisite triage as ever, {healer} - {guild} remains forever in your debt.\"", "APPLAUD" },
  },
  eccentric = {
    { "say", "Protect {healer} at all costs! Without those sparkly mends, {guild} turns into floor confetti!", "CHEER" },
    { "emote", "claps wildly with grateful energy. \"Gold medal to {healer} for gluing {guild} back together in record time!\"", "APPLAUD" },
  },
  zealous = {
    { "say", "Honor {healer}, the lifeblood of {guild}! Let no shadow lay a finger on our mender!", "SALUTE" },
    { "emote", "salutes fiercely toward the backline. \"Your mending fuels {guild}'s relentless crusade, {healer}!\"", "THANK" },
  },
  grizzled = {
    { "say", "Check {healer}'s mana before the next pull. Keep them standing and {guild} walks out clean.", "NOD" },
    { "emote", "gives a gruff, appreciative salute. \"Sharp heals, {healer} - you earn your keep in {guild}.\"", "THANK" },
  },
  humble = {
    { "say", "Thank you so much for watching over {guild}, {healer} - please take all the mana breaks you need!", "THANK" },
    { "emote", "bows softly with warm gratitude. \"{guild} is so lucky to have a kind, steady mender like {healer}!\"", "BOW" },
  },
}

-- ========================================================= GUILD CRAFTER ==
-- 26 lines (13 voices x 2): guildmate crafter shout-outs naming {mate}, {prof}, and {guild}.
GR.LINES.guild_crafter = {
  honorable = {
    { "say", "Keep {mate} whole through every clash - {guild} relies on that noble {prof} craft!", "SALUTE" },
    { "emote", "offers an admiring nod. \"May rare {prof} patterns bless {mate} and enrich all of {guild}!\"", "BOW" },
  },
  boisterous = {
    { "say", "HEY, PROTECT {mate}! {guild} needs our resident {prof} master in one glorious piece!", "CHEER" },
    { "emote", "claps loud with a huge grin. \"If a rare {prof} drop hits the floor, {guild} knows it belongs to {mate}!\"", "LAUGH" },
  },
  mystic = {
    { "say", "May subtle fortunes bring rare {prof} secrets to {mate} for the greater craft of {guild}.", "BOW" },
    { "emote", "inclines the head with quiet appreciation. \"True mastery in {prof} keeps {guild} prepared - well done, {mate}.\"", "NOD" },
  },
  spiritual = {
    { "say", "May {spirits} bless {mate}'s hands in {prof} - every craft strengthens our {guild} family!", "THANK" },
    { "emote", "smiles warmly at the artisan. \"Grateful for {mate}'s tireless {prof} gifts shared across {guild}!\"", "BOW" },
  },
  cunning = {
    { "say", "Stay friendly with {mate} - smart folks in {guild} never upset their go-to {prof} specialist!", "CHUCKLE" },
    { "emote", "winks smoothly across the squad. \"Keep {mate} alive; {guild} still needs that sweet {prof} discount!\"", "LAUGH" },
  },
  grim = {
    { "say", "Keep {mate} breathing. Good {prof} work keeps {guild} armed and standing.", "NOD" },
    { "emote", "gives a curt nod of respect. \"Solid {prof} craft pays off in blood saved, {mate} - {guild} remembers.\"", "SALUTE" },
  },
  jovial = {
    { "say", "Fingers crossed for shiny {prof} drops for {mate} - {guild}'s favorite artisan deserves the best!", "CHEER" },
    { "emote", "grins brightly at the party. \"Keep {mate} safe, everyone - {guild} runs on their {prof} magic!\"", "APPLAUD" },
  },
  explorer = {
    { "say", "Eyes peeled for rare {prof} finds for {mate} - {guild}'s finest crafter keeps our expeditions rolling!", "CHEER" },
    { "emote", "taps a pack with bright enthusiasm. \"Nothing beats adventuring alongside {guild}'s own {prof} pro, {mate}!\"", "SALUTE" },
  },
  refined = {
    { "say", "Do take care of {mate} - {guild} depends upon their exquisite {prof} craftsmanship.", "BOW" },
    { "emote", "offers poised, warm applause. \"May only the finest {prof} treasures grace {mate} and {guild} today.\"", "APPLAUD" },
  },
  eccentric = {
    { "say", "Bubble-wrap {mate} immediately! {guild} cannot risk losing our brilliant {prof} mastermind!", "LAUGH" },
    { "emote", "claps eagerly with sparkling eyes. \"Crossing fingers for wild {prof} loot for {mate} and {guild}!\"", "CHEER" },
  },
  zealous = {
    { "say", "Guard {mate} fiercely - their {prof} mastery forges the might that carries {guild} to glory!", "SALUTE" },
    { "emote", "salutes with proud fervor. \"May rare {prof} boons crown {mate}'s service to {guild}!\"", "CHEER" },
  },
  grizzled = {
    { "say", "Watch {mate}'s flank - {guild} needs a sharp {prof} hand back in town after this clear.", "NOD" },
    { "emote", "grunts approvingly at the artisan. \"Good {prof} work keeps {guild} alive, {mate} - respect.\"", "SALUTE" },
  },
  humble = {
    { "say", "Hoping the sweetest {prof} treasures drop for {mate} - you help {guild} so generously!", "THANK" },
    { "emote", "smiles kindly toward the crafter. \"So thankful {guild} has {mate}'s wonderful {prof} talent on our side!\"", "BOW" },
  },
}

-- ======================================================= FAMILIAR FRIEND ==
-- 26 lines (13 voices x 2): warm "familiar" rapport tier recognition for recurring {mate} (guildmate or friend).
GR.LINES.familiar_friend = {
  honorable = {
    { "say", "Good to stand beside {mate} once more - our paths cross well when steel is drawn!", "SALUTE" },
    { "emote", "offers a warm nod of recognition. \"Always a welcome sight finding {mate} in the ranks again!\"", "NOD" },
  },
  boisterous = {
    { "say", "HEY, {mate} IS BACK! Last run together was a blast - ready to top it?!", "CHEER" },
    { "emote", "grins wide and waves heartily. \"Always good news spotting {mate} on the roster again!\"", "WAVE" },
  },
  mystic = {
    { "say", "Our threads weave together once more, {mate} - a familiar cadence bodes well for this venture.", "BOW" },
    { "emote", "inclines the head with gentle recognition. \"Good fortune brings {mate} back into our circle again.\"", "NOD" },
  },
  spiritual = {
    { "say", "May {spirits} smile on this reunion, {mate} - walking beside a familiar friend lifts the heart!", "WAVE" },
    { "emote", "bows with warm, peaceful cheer. \"What a gentle blessing to share another path with {mate}!\"", "BOW" },
  },
  cunning = {
    { "say", "Look who popped back into the squad - running with {mate} again already tilts the odds!", "CHUCKLE" },
    { "emote", "tips a friendly wink across the group. \"Good seeing {mate} again - I already know you pull your weight.\"", "SALUTE" },
  },
  grim = {
    { "say", "Running with {mate} again. Good - saves me wondering if my flank will hold.", "NOD" },
    { "emote", "offers a brief, approving nod. \"Familiar face in {mate}. Makes this job cleaner.\"", "SALUTE" },
  },
  jovial = {
    { "say", "Oh awesome, {mate} is in the group again! Already know this run is gonna be smooth!", "WAVE" },
    { "emote", "beams happily across the party. \"Love bumping into {mate} on another adventure - great sign already!\"", "CHEER" },
  },
  explorer = {
    { "say", "Fancy meeting {mate} on the trail again! Ready to chart another clean clear together?", "WAVE" },
    { "emote", "salutes with bright recognition. \"Always a treat spotting a familiar partner like {mate} in the squad!\"", "SALUTE" },
  },
  refined = {
    { "say", "How pleasant to cross paths with {mate} once more - proven company always elevates the outing.", "BOW" },
    { "emote", "offers a gracious nod of recognition. \"Delighted to run alongside {mate} again; our last venture was quite smooth.\"", "NOD" },
  },
  eccentric = {
    { "say", "Ooh, a returning guest star! Seeing {mate} in the group again means bonus sparkles for everyone!", "CHEER" },
    { "emote", "waves eagerly with a bright grin. \"Twice the runs with {mate} means twice the glorious luck!\"", "WAVE" },
  },
  zealous = {
    { "say", "Well met once more, {mate}! Glad to rally beside a fierce ally I already know!", "SALUTE" },
    { "emote", "salutes proudly in recognition. \"Stronger already with {mate} marching beside us again!\"", "CHEER" },
  },
  grizzled = {
    { "say", "Good seeing {mate} in the lineup again. Nice not starting from scratch with strangers.", "NOD" },
    { "emote", "gives a gruff nod of recognition. \"Ran with {mate} before - steady boots, zero fuss.\"", "SALUTE" },
  },
  humble = {
    { "say", "Oh, how lovely running into {mate} again! Always brightens my day seeing a friendly face!", "WAVE" },
    { "emote", "smiles warmly with gentle cheer. \"So glad we get to share another run together, {mate}!\"", "BOW" },
  },
}

-- =========================================================== OLD FRIENDS ==
-- 26 lines (13 voices x 2): deep "trusted" / "ride_or_die" rapport lines for veteran partner {mate} (guild or non-guild).
GR.LINES.old_friends = {
  honorable = {
    { "say", "After all the battles we have weathered together, {mate}, I would trust you with my life!", "SALUTE" },
    { "emote", "clasps a gauntleted fist over the heart. \"Never have to second-guess a pull with {mate} at my shoulder.\"", "BOW" },
  },
  boisterous = {
    { "say", "LOST COUNT OF HOW MANY BOSSES WE CRUSHED TOGETHER, {mate} - STILL NEVER GETS OLD!", "ROAR" },
    { "emote", "laughs loud and pumps a fist. \"Name a better duo than me and {mate} - I dare anybody to try!\"", "CHEER" },
  },
  mystic = {
    { "say", "Countless halls and trials woven side by side, {mate} - we move in unspoken harmony now.", "BOW" },
    { "emote", "smiles with deep, tranquil trust. \"Few bonds endure like the rhythm {mate} and I have forged.\"", "NOD" },
  },
  spiritual = {
    { "say", "May {spirits} forever honor the kinship we have built across so many runs, {mate}!", "THANK" },
    { "emote", "bows with heartfelt gratitude. \"Every dungeon we have walked together has made {mate} true family.\"", "BOW" },
  },
  cunning = {
    { "say", "We have pulled off so many clean runs together, {mate}, we barely even need to call targets anymore!", "CHUCKLE" },
    { "emote", "flashes an easy, battle-tested grin. \"Old rhythm never fades - me and {mate} read every room like a book.\"", "SALUTE" },
  },
  grim = {
    { "say", "Been through enough blood and dust with {mate} to know one thing: you never fold.", "NOD" },
    { "emote", "offers a rare, deeply steady salute. \"Would march into any pit in Azeroth if {mate} is watching my back.\"", "SALUTE" },
  },
  jovial = {
    { "say", "Lost count of how many halls we have cleared together, {mate} - still would not trade this partnership for anything!", "CHEER" },
    { "emote", "beams with pure old-friends joy. \"Absolute ride-or-die energy whenever {mate} is in the party!\"", "APPLAUD" },
  },
  explorer = {
    { "say", "Half the maps in my pack have {mate}'s footprints right beside mine - here is to another legend!", "CHEER" },
    { "emote", "salutes warmly with trail-worn pride. \"No corner of Azeroth I would rather brave than side by side with {mate}!\"", "SALUTE" },
  },
  refined = {
    { "say", "Through countless excursions together, {mate}, our partnership remains utterly peerless.", "BOW" },
    { "emote", "offers a poised, deeply sincere salute. \"There is no finer companion to share a perilous hall with than {mate}.\"", "THANK" },
  },
  eccentric = {
    { "say", "After all our glorious escapades together, {mate}, we basically share one chaotic braincell!", "LAUGH" },
    { "emote", "claps wildly with beaming affection. \"Certified lifelong adventure buddy status unlocked with {mate}!\"", "CHEER" },
  },
  zealous = {
    { "say", "Forged through a dozen blazing triumphs together, {mate} - our bond stands unbreakable!", "ROAR" },
    { "emote", "strikes a fierce, proud salute. \"Side by side through every storm, {mate} - nothing can divide our line!\"", "SALUTE" },
  },
  grizzled = {
    { "say", "Enough bosses dropped between us that I do not even look back anymore, {mate} - I know you are there.", "NOD" },
    { "emote", "gives a quiet, ironclad veteran salute. \"Rare finding a partner as solid as {mate}. Glad you are here.\"", "SALUTE" },
  },
  humble = {
    { "say", "All the runs we have shared mean the world to me, {mate} - so grateful to call you a true friend!", "THANK" },
    { "emote", "bows with genuine, beaming warmth. \"No matter how fierce the dungeon, everything feels brighter beside {mate}!\"", "BOW" },
  },
}

return GR
