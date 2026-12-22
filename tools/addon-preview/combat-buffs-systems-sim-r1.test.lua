-- Combat / 12.0 secret-value / ADDON_ACTION_FORBIDDEN adversarial simulation (run by kos.test.ts).
-- 1. Forever boot hygiene, all 9 classes: no forbidden event (COMBAT_LOG_EVENT_UNFILTERED) registered on a client with
--    issecretvalue, zero taint, zero blocked, zero UISpecialFrames on the controller client with every window opened in
--    and out of combat, and zero globals leaked outside the FantasyForce names.
-- 2. Secret chaos, all 9 classes: every registered event fired with secret payloads, then plain payloads with every unit,
--    spell, aura, range and item API returning secrets, in and out of combat, with every /ff window opened: zero Lua
--    errors, and no secret error swallowed by a pcall in FishingMode.lua or FantasyForce.lua.
-- 3. Smart-buff badge desyncs with no game event to wake it: a buff dropping under the 3 minute refresh mark, the 5 s
--    skip lockout after a rejected cast running out, an ally walking back into range, an ally resurrected.
-- 4. A seeded fuzz of the double-tap T flow on all 9 classes (double tap, chain tap, done guard, flick to the pie,
--    3 s conjures landing late or interrupted, Soul Shards spent and looted, the bank, combat in and out mid-cast and
--    mid-hold, auras landing and dropping, allies far, dead and back), checking after each step that the floating badge
--    shows exactly what a fresh scan says and its secure overlay is shown only with it, out of combat.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[#SOURCES + 1] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end, bor = function(a, b) return a | b end }
CombatLogGetCurrentEventInfo = function() return nil end

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

-- ------------------------------------------------------------------ secrets --
-- A secret as 12.0 hands it to addon code: type() says what it holds, issecretvalue() says true, it may be stored,
-- passed on and concatenated, and comparing it, doing sums with it, taking its length or indexing it (string methods)
-- is an error.
local rawtype = type
local SECRET_KIND = setmetatable({}, { __mode = "k" })
local function secErr(what) return function() error("attempt to " .. what .. " a secret value", 2) end end
local SMT = {
  __index = secErr("index"), __newindex = secErr("index"), __len = secErr("get length of"),
  __add = secErr("perform arithmetic on"), __sub = secErr("perform arithmetic on"), __mul = secErr("perform arithmetic on"),
  __div = secErr("perform arithmetic on"), __mod = secErr("perform arithmetic on"), __unm = secErr("perform arithmetic on"),
  __pow = secErr("perform arithmetic on"), __idiv = secErr("perform arithmetic on"),
  __lt = secErr("compare"), __le = secErr("compare"), __call = secErr("call"),
  __tostring = function() return "<secret>" end,
}
local function mkSecret(kind)
  local s = setmetatable({}, SMT)
  SECRET_KIND[s] = kind
  return s
end
local SS, SN = mkSecret("string"), mkSecret("number")
SMT.__concat = function() return SS end
type = function(v)
  local k = SECRET_KIND[v]
  if k then return k end
  return rawtype(v)
end
-- Forever 1.60.1 / 12.0: the function is there from the first line of the first file
issecretvalue = function(v) return SECRET_KIND[v] ~= nil end

-- -------------------------------------------------------------- the clock --
local now = 1797000000
local timers = {}
local function after(sec, fn) timers[#timers + 1] = { at = now + sec, fn = fn } end
local uncaught = {}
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
    local ok, err = pcall(t.fn)
    if not ok then uncaught[#uncaught + 1] = "timer: " .. tostring(err) end
  end
  now = stop
end
local function tick(c, sec)
  local steps = math.max(1, math.floor(sec * 10 + 0.5))
  for _ = 1, steps do
    run(sec / steps)
    for f, fn in pairs(c.updaters) do
      if f._scripts.OnUpdate == fn and f:IsVisible() then
        local ok, err = pcall(fn, f, sec / steps)
        if not ok then uncaught[#uncaught + 1] = "OnUpdate: " .. tostring(err) end
      end
    end
  end
end

-- secret errors swallowed by the addon's own pcalls (the fight's feature silently off), by file
local swallowed = {}
local function watchPcall(fn, ...)
  local r = table.pack(pcall(fn, ...))
  if not r[1] then
    local m = tostring(r[2])
    if m:find("secret", 1, true) or m:find("got table", 1, true) then swallowed[#swallowed + 1] = m end
  end
  return table.unpack(r, 1, r.n)
end

local KNOWN = {
  MAGE = { "Arcane Intellect", "Mage Armor", "Ice Armor", "Frost Armor", "Conjure Mana Ruby", "Conjure Mana Citrine",
    "Conjure Water", "Conjure Food" },
  WARLOCK = { "Demon Armor", "Demon Skin", "Create Healthstone (Major)", "Create Soulstone (Major)", "Life Tap" },
  PRIEST = { "Power Word: Fortitude", "Divine Spirit", "Inner Fire", "Renew" },
  DRUID = { "Mark of the Wild", "Omen of Clarity", "Rejuvenation" },
  PALADIN = { "Blessing of Kings", "Blessing of Wisdom", "Devotion Aura" },
  SHAMAN = { "Lightning Shield", "Healing Wave" },
  HUNTER = { "Aspect of the Hawk", "Hunter's Mark" },
  WARRIOR = { "Battle Shout" },
  ROGUE = { "Sprint" },
}
local CLASSES = { "MAGE", "WARLOCK", "PRIEST", "DRUID", "PALADIN", "SHAMAN", "HUNTER", "WARRIOR", "ROGUE" }
local CONJURED = {
  ["Conjure Mana Ruby"] = 8008, ["Conjure Mana Citrine"] = 8007,
  ["Create Healthstone (Major)"] = 9421, ["Create Soulstone (Major)"] = 16896,
}
local SOUL_SHARD = 6265
local LONG = 1800

local function mk(class, opts)
  opts = opts or {}
  local known = {}
  for _, s in ipairs(KNOWN[class]) do known[s] = true end
  local c
  c = FakeGame.newClient({
    name = opts.name or ("Sim" .. class:sub(1, 1) .. class:sub(2):lower()), class = class, race = { "Troll", "Troll" },
    faction = "Horde", sources = SOURCES, db = {}, gamepad = opts.gamepad,
    charDB = { rpVoice = { voice = "jovial" }, rpIcon = opts.showIcon ~= false, rpRest = 0 },
    known = known, bags = opts.bags or { [0] = {} }, bank = opts.bank or {}, hardware = true, bindingsXml = BINDINGS_XML,
    talents = opts.talents, time = function() return now end, now = function() return now end, after = after,
    pcall = watchPcall,
    roster = function()
      return { { name = "SimLead", class = "PRIEST", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
    onCast = function(spell, unit)
      if c.miss then return end
      local item = CONJURED[spell]
      if item then
        -- a 3 s conjure: the item lands after the cast, the bag update a moment after that (unless interrupted)
        c.conjuring = { spell = spell, item = item, at = now + 3 }
        local mine = c.conjuring
        after(3, function()
          if c.conjuring ~= mine then return end
          c.conjuring = nil
          c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast", 1)
          after(0.25, function()
            local bag = c.bagsT[0]
            bag[#bag + 1] = { id = item, count = 1 }
            if c.class == "WARLOCK" then c.takeShard() end
            c.fire("BAG_UPDATE_DELAYED")
          end)
        end)
        return
      end
      local function land(m)
        m.auras = m.auras or {}
        m.auras[spell] = LONG
      end
      local m = c.unit(unit or "player")
      if not unit or unit == "player" or (m and m.me) then
        c.auras[spell] = LONG
        after(0.05, function() c.fire("UNIT_AURA", "player") end)
      elseif m then
        land(m)
        after(0.05, function() c.fire("UNIT_AURA", unit) end)
      end
    end,
  })
  c.class = class
  c.bagsT = opts.bags or c.opts.bags
  function c.takeShard()
    for _, s in ipairs(c.bagsT[0]) do
      if s.id == SOUL_SHARD and s.count > 0 then s.count = s.count - 1 return end
    end
  end
  if not c.bagsT[0] then c.bagsT[0] = {} end
  c.group = opts.group
  c.auras = opts.auras or {}
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  run(1)
  return c
end

local function tapKey(c, key)
  FakeGame.keyDown(c, key)
  run(0.05)
  FakeGame.keyUp(c, key)
end
local function doubleTap(c, key)
  tapKey(c, key)
  run(0.10)
  tapKey(c, key)
end

local function clean(c, label)
  check(#FakeGame.tainted(c) == 0, label .. ": zero taint: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#c.blocked == 0, label .. ": zero blocked: " .. table.concat(c.blocked, "; "))
  check(#uncaught == 0, label .. ": zero Lua errors: " .. table.concat(uncaught, " || "))
end

-- The floating badge says what a fresh scan says (shown with the same spell, or hidden), and its secure overlay is up
-- only with it, out of combat.
local function inSync(c, label)
  local BB = c.ns.rpBuffBadge
  local icon = c.env.FantasyForceRpIcon
  if not (BB and icon and icon:IsShown() and BB.isEnabled()) then return end
  local fresh = BB.scan()
  local shown = BB.badge:IsShown() and true or false
  check((fresh ~= nil) == shown, label .. ": badge " .. (shown and ("shows " .. tostring(BB.state and BB.state.spellName))
    or "is hidden") .. " but a fresh scan says " .. tostring(fresh and fresh.spellName or "nothing needed"))
  if fresh then
    check(BB.state and BB.state.spellName == fresh.spellName, label .. ": badge shows "
      .. tostring(BB.state and BB.state.spellName) .. ", fresh scan says " .. tostring(fresh.spellName))
  end
  local ov = c.env.FantasyForceRpBuffBadgeCast
  if ov and not c.combat then
    check((ov:IsShown() and true or false) == shown, label .. ": secure overlay "
      .. (ov:IsShown() and "shown" or "hidden") .. " while badge " .. (shown and "shown" or "hidden"))
  end
  if ov and c.combat then check(not ov:IsShown(), label .. ": secure overlay hidden in combat") end
end

-- ================================================================ PART 1 ==
-- Forever boot hygiene, every class: forbidden events, UISpecialFrames on the controller client, taint, blocked
do
  local FORBIDDEN = { COMBAT_LOG_EVENT_UNFILTERED = true, COMBAT_LOG_EVENT = true }
  local WINDOWS = { "", "char", "bank", "crafts", "guild", "kos", "ledger", "favors", "juice", "status", "cook",
    "firstaid", "track" }
  for _, class in ipairs(CLASSES) do
    local c = mk(class, { gamepad = true })
    for _, f in ipairs(c.eventFrames) do
      for ev in pairs(f._events) do
        check(not FORBIDDEN[ev], class .. ": " .. ev .. " registered on a client with issecretvalue (ADDON_ACTION_FORBIDDEN)")
      end
    end
    local function openAll(tag)
      for _, w in ipairs(WINDOWS) do
        local ok, err = pcall(c.slash, w)
        check(ok, class .. " " .. tag .. " /ff " .. w .. ": " .. tostring(err))
        tick(c, 0.2)
      end
      c.ns.rp.showIcon(true)
    end
    openAll("idle")
    FakeGame.enterCombat(c)
    openAll("combat")
    tick(c, 1)
    FakeGame.leaveCombat(c)
    openAll("after")
    tick(c, 1)
    check(#(c.env.UISpecialFrames or {}) == 0, class .. ": zero UISpecialFrames on the controller client, got "
      .. table.concat(c.env.UISpecialFrames or {}, ", "))
    clean(c, class .. " boot")
  end
end

-- ================================================================ PART 2 ==
-- Secret chaos: every registered event with secret payloads, then every unit/spell/aura/item API secret, in and out of
-- combat, with every /ff window opened.
local SECRET_APIS = { "UnitName", "UnitClass", "UnitAura", "UnitBuff", "UnitDebuff", "GetSpellCooldown", "IsSpellInRange",
  "UnitInRange", "GetSpellTexture", "IsSpellUsable", "IsUsableSpell", "UnitPowerType", "GetItemCount", "UnitExists",
  "UnitIsDeadOrGhost", "UnitHealth", "UnitHealthMax", "UnitPower", "UnitPowerMax", "UnitIsConnected", "UnitLevel",
  "UnitRace", "UnitGUID", "UnitIsPlayer", "UnitIsFriend", "UnitCanAttack", "UnitIsEnemy", "GetUnitName", "UnitFullName",
  "UnitCastingInfo", "UnitChannelInfo", "UnitIsUnit", "UnitCreatureType", "UnitClassification", "UnitReaction",
  "UnitIsDead", "UnitIsGhost", "UnitSex", "UnitIsVisible", "CheckInteractDistance", "GetShapeshiftFormID",
  "UnitIsAFK", "UnitIsTapDenied", "UnitPVPName", "GetGuildInfo", "UnitDetailedThreatSituation", "UnitThreatSituation" }
local SECRET_NS = { C_Spell = { "GetSpellCooldown", "IsSpellInRange", "GetSpellTexture", "IsSpellUsable", "GetSpellInfo",
  "GetSpellName" }, C_UnitAuras = { "GetAuraDataByIndex", "GetAuraDataBySpellName", "GetPlayerAuraBySpellID",
  "GetBuffDataByIndex", "GetDebuffDataByIndex", "GetAuraDataByAuraInstanceID" }, C_Item = { "GetItemCount" } }

local function secretize(c)
  local saved = {}
  local function sec() return SS, SS, SN, SN, SS, SN, SN, SS, SS, SN end
  for _, k in ipairs(SECRET_APIS) do
    if rawtype(c.env[k]) == "function" then saved[k] = c.env[k] c.env[k] = sec end
  end
  for t, list in pairs(SECRET_NS) do
    local tbl = c.env[t]
    if rawtype(tbl) == "table" then
      for _, k in ipairs(list) do
        if rawtype(tbl[k]) == "function" then saved[t .. "." .. k] = { tbl, k, tbl[k] } tbl[k] = sec end
      end
    end
  end
  return function()
    for k, v in pairs(saved) do
      if rawtype(v) == "table" then v[1][v[2]] = v[3] else c.env[k] = v end
    end
  end
end

local function fireEach(c, label, ev, ...)
  for _, f in ipairs(c.eventFrames) do
    if f._events[ev] and f._scripts.OnEvent then
      local ok, err = pcall(f._scripts.OnEvent, f, ev, ...)
      if not ok then uncaught[#uncaught + 1] = label .. " " .. ev .. ": " .. tostring(err) end
    end
  end
end

do
  local SLASHES = { "", "char", "bank", "crafts", "guild", "kos", "ledger", "favors", "juice", "track", "status",
    "cook", "firstaid" }
  local calls = 0
  for _, class in ipairs(CLASSES) do
    local c = mk(class, { group = { members = { { name = "Gar", class = "WARRIOR" }, { name = "Syl", class = "PRIEST" } } } })
    local evs, set = {}, {}
    for _, f in ipairs(c.eventFrames) do
      for ev in pairs(f._events) do if not set[ev] then set[ev] = true evs[#evs + 1] = ev end end
    end
    table.sort(evs)
    for _, ev in ipairs(evs) do
      if ev ~= "ADDON_ACTION_BLOCKED" and ev ~= "ADDON_ACTION_FORBIDDEN" then
        calls = calls + 1
        fireEach(c, class .. " secret payload", ev, SS, SS, SN, SS, SN, SS, SS, SN, SS, SS, SS, SS, SS, SS)
      end
    end
    tick(c, 2)
    local restore = secretize(c)
    for _, ev in ipairs(evs) do fireEach(c, class .. " secret api", ev, "player") end
    tick(c, 3)
    local BB = c.ns.rpBuffBadge
    check(pcall(BB.scan) and pcall(BB.refresh), class .. ": badge scan and refresh never error on secret APIs")
    for _, s in ipairs(SLASHES) do
      local ok, err = pcall(c.slash, s)
      check(ok, class .. " secret /ff " .. s .. ": " .. tostring(err))
      tick(c, 0.2)
    end
    FakeGame.enterCombat(c)
    for _, ev in ipairs(evs) do fireEach(c, class .. " combat secret api", ev, "player") end
    tick(c, 2)
    doubleTap(c, "T")
    tick(c, 1)
    FakeGame.leaveCombat(c)
    tick(c, 2)
    restore()
    tick(c, 1)
    clean(c, class .. " secret chaos")
  end
  check(calls > 1000, "the chaos reached every registered event, got " .. calls)
  local mine = {}
  for _, m in ipairs(swallowed) do
    if m:find("FishingMode.lua", 1, true) or m:find("FantasyForce.lua", 1, true) then mine[#mine + 1] = m end
  end
  check(#mine == 0, "no secret error swallowed in FishingMode.lua / FantasyForce.lua: " .. table.concat(mine, " || "))
end

-- ================================================================ PART 3 ==
-- The badge with no game event to wake it.
do
  -- 3a. A buff falling under the 3 minute refresh mark fires no UNIT_AURA: the badge still offers the refresh.
  local M = mk("MAGE", { auras = { ["Mage Armor"] = 1500, ["Arcane Intellect"] = 1500 },
    bags = { [0] = { { id = 8008, count = 1 } } }, talents = { 32, 16, 3 } })
  local BB = M.ns.rpBuffBadge
  check(not BB.badge:IsShown(), "3a: all buffed (Mage Armor and Arcane Intellect 25 min, a Ruby): badge hidden")
  M.auras["Arcane Intellect"] = 240 -- 4 min left (> default 3m): stays hidden
  run(12)
  check(not BB.badge:IsShown(), "3a: Arcane Intellect at 240s left (> default 3m) keeps badge hidden")
  M.auras["Arcane Intellect"] = 120 -- 2 min left (< default 3m), quietly
  run(12)
  check(BB.badge:IsShown() and BB.state and BB.state.spellName == "Arcane Intellect",
    "3a: Arcane Intellect under 3 min left shows on the badge within the idle recheck, got "
    .. tostring(BB.state and BB.state.spellName))
  inSync(M, "3a")
  -- the cause, proved on the same build: with the idle recheck off the badge stays hidden on the same quiet change
  local M0 = mk("MAGE", { auras = { ["Mage Armor"] = 1500, ["Arcane Intellect"] = 1500 },
    bags = { [0] = { { id = 8008, count = 1 } } }, talents = { 32, 16, 3 } })
  M0.ns.rpBuffBadge.schedulePoll = function() end
  M0.ns.rpBuffBadge.pollGen = M0.ns.rpBuffBadge.pollGen + 1 -- the one queued at login lapses too
  M0.auras["Arcane Intellect"] = 120
  run(60)
  check(not M0.ns.rpBuffBadge.badge:IsShown() and M0.ns.rpBuffBadge.scan() ~= nil,
    "3a control: without the idle recheck the badge is stale a whole minute (the bug this fixes)")

  -- 3b. A cast the game rejected (line of sight) skips that ally 5 s; when the lockout runs out the badge offers them
  -- again, with no event.
  local P = mk("PRIEST", { auras = { ["Power Word: Fortitude"] = LONG, ["Inner Fire"] = LONG, ["Divine Spirit"] = LONG },
    group = { members = { { name = "Lostsight", class = "WARRIOR", auras = { ["Divine Spirit"] = LONG } } } } })
  local PB = P.ns.rpBuffBadge
  check(PB.badge:IsShown() and PB.state.spellName == "Power Word: Fortitude", "3b: badge offers Fortitude on Lostsight")
  P.castBlocked = true -- the game says no (out of sight): nothing sent
  local ov = P.env.FantasyForceRpBuffBadgeCast
  FakeGame.click(P, ov, "LeftButton")
  P.castBlocked = false
  run(0.5)
  check(not PB.badge:IsShown(), "3b: the rejected ally is skipped a moment: badge hidden")
  run(5.5)
  check(PB.badge:IsShown() and PB.state and PB.state.spellName == "Power Word: Fortitude",
    "3b: once the 5 s lockout is over the badge offers Lostsight again, with no event")
  inSync(P, "3b")

  -- 3c. An ally out of range needing a buff walks back into range (no event in Classic): the badge offers them.
  local D = mk("DRUID", { auras = { ["Mark of the Wild"] = LONG, ["Omen of Clarity"] = LONG },
    group = { members = { { name = "Faraway", class = "ROGUE", far = true } } } })
  local DB = D.ns.rpBuffBadge
  check(not DB.badge:IsShown(), "3c: the only ally needing Mark of the Wild is out of reach: badge hidden")
  D.group.members[1].far = false
  run(12)
  check(DB.badge:IsShown() and DB.state and DB.state.spellName == "Mark of the Wild",
    "3c: the ally back in reach shows on the badge within the idle recheck")
  inSync(D, "3c")

  -- 3e. (fuzz, Priest step 39) A double tap's buff that never landed is skipped for the 2 s in-flight window; the fight
  -- starts inside it. When the window ends the dimmed badge names that buff again, not the next one.
  local Q = mk("PRIEST", { auras = { ["Divine Spirit"] = LONG, ["Power Word: Fortitude"] = LONG },
    group = { members = { { name = "Needsfort", class = "WARRIOR", auras = { ["Divine Spirit"] = LONG } } } } })
  local QB = Q.ns.rpBuffBadge
  check(QB.state and QB.state.spellName == "Inner Fire", "3e: badge starts on Inner Fire")
  Q.miss = true -- sent, but it never lands
  FakeGame.moveCursor(Q, 500, 400)
  doubleTap(Q, "T")
  Q.miss = false
  check(Q.casts[#Q.casts].spell == "Inner Fire", "3e: double tap cast Inner Fire")
  check(QB.state and QB.state.spellName == "Power Word: Fortitude", "3e: in flight: badge moves on to Fortitude")
  FakeGame.enterCombat(Q)
  run(2.5)
  check(QB.badge:IsShown() and QB.state and QB.state.spellName == "Inner Fire",
    "3e: in the fight, the in-flight window ended: the dimmed badge names Inner Fire again, got "
    .. tostring(QB.state and QB.state.spellName))
  inSync(Q, "3e")
  FakeGame.leaveCombat(Q)
  run(0.5)
  inSync(Q, "3e after")
  clean(Q, "3e")
  -- the cause, on the same build: with the in-fight lockout recheck off, the dimmed badge stays on Fortitude
  local Q0 = mk("PRIEST", { auras = { ["Divine Spirit"] = LONG, ["Power Word: Fortitude"] = LONG },
    group = { members = { { name = "Needsfort", class = "WARRIOR", auras = { ["Divine Spirit"] = LONG } } } } })
  local Q0B = Q0.ns.rpBuffBadge
  Q0B.nextPollDelay = function() return Q0B.IDLE_RECHECK, false end
  Q0.miss = true
  FakeGame.moveCursor(Q0, 500, 400)
  doubleTap(Q0, "T")
  Q0.miss = false
  FakeGame.enterCombat(Q0)
  run(2.5)
  check(Q0B.state and Q0B.state.spellName == "Power Word: Fortitude" and Q0B.scan().spellName == "Inner Fire",
    "3e control: without the in-fight lockout recheck the badge is stale (the bug this fixes)")
  FakeGame.leaveCombat(Q0)

  -- 3d. Hidden icon / disabled badge / combat: no idle recheck work at all.
  local H = mk("MAGE", { showIcon = false, auras = { ["Mage Armor"] = 1500, ["Arcane Intellect"] = 1500 } })
  local scans = 0
  local origScan = H.ns.rpBuffBadge.scan
  H.ns.rpBuffBadge.scan = function(...) scans = scans + 1 return origScan(...) end
  run(60)
  check(scans == 0, "3d: hidden RP icon: zero idle scans in a minute, got " .. scans)
  H.ns.rpBuffBadge.scan = origScan
  local I = mk("MAGE", { auras = { ["Mage Armor"] = 1500, ["Arcane Intellect"] = 1500 }, bags = { [0] = { { id = 8008, count = 1 } } } })
  local iscans = 0
  local iScan = I.ns.rpBuffBadge.scan
  I.ns.rpBuffBadge.scan = function(...) iscans = iscans + 1 return iScan(...) end
  FakeGame.enterCombat(I)
  run(60)
  check(iscans == 0, "3d: in combat: zero idle scans in a minute, got " .. iscans)
  FakeGame.leaveCombat(I)
  run(60)
  check(iscans >= 1 and iscans <= 8, "3d: out of combat and all buffed: a slow idle recheck (1..8 a minute), got " .. iscans)
  I.ns.rpBuffBadge.scan = iScan
  clean(M, "3a") clean(P, "3b") clean(D, "3c") clean(H, "3d") clean(I, "3d")
end

-- ================================================================ PART 4 ==
-- Seeded fuzz of the double-tap T flow, every class, checking the badge against a fresh scan after each step.
do
  -- Park-Miller in floats (fengari's integers are 32-bit: an integer LCG wraps and sticks)
  local seed = 20261221.0
  local function rnd(n)
    seed = (seed * 16807.0) % 2147483647.0
    return math.floor(seed / 2147483647.0 * n) + 1
  end
  local fuzzCasts, seenShown, seenHidden, seenNoIcon = 0, 0, 0, 0
  local PARTY = { { name = "Gar", class = "WARRIOR" }, { name = "Syl", class = "PRIEST" }, { name = "Thr", class = "SHAMAN" },
    { name = "Kel", class = "MAGE" } }
  for _, class in ipairs(CLASSES) do
    local members = {}
    for i, m in ipairs(PARTY) do members[i] = { name = m.name, class = m.class, auras = {} } end
    local bags = { [0] = { { id = SOUL_SHARD, count = class == "WARLOCK" and 2 or 0 } } }
    local c = mk(class, { group = { members = members }, bags = bags, talents = { 32, 16, 3 } })
    local BB = c.ns.rpBuffBadge
    local P = c.ns.rpPie
    local log = {}
    local spells = KNOWN[class]
    local function step(name, fn)
      log[#log + 1] = name
      if #log > 12 then table.remove(log, 1) end
      fn()
    end
    for i = 1, 70 do
      local a = rnd(18)
      local quiet = false
      if a == 17 or a == 18 then
        -- the fight starts with T held and the wheel open (a == 18: aimed at a slice, maybe a ring out), then let go
        step("combat starts mid-hold" .. (a == 18 and " (aimed)" or ""), function()
          if c.combat then FakeGame.leaveCombat(c) run(0.2) end
          FakeGame.moveCursor(c, 500, 400)
          FakeGame.keyDown(c, "T")
          tick(c, 0.3)
          if a == 18 then
            local ang = rnd(8) * math.pi / 4
            FakeGame.moveCursor(c, 500 + 90 * math.cos(ang), 400 + 90 * math.sin(ang))
            tick(c, 0.3)
          end
          FakeGame.enterCombat(c)
          tick(c, 0.3)
          FakeGame.keyUp(c, "T")
          tick(c, 0.3)
          check(not c.ns.rpWheel.isOpen or c.ns.rpWheel.held ~= true, "a wheel let go in combat isn't left held")
          if rnd(2) == 1 then FakeGame.leaveCombat(c) end -- a short pull
        end)
      elseif a <= 3 then
        step("double-tap T", function() FakeGame.moveCursor(c, 500, 400) doubleTap(c, "T") end)
      elseif a == 4 then
        step("chain tap T", function() tapKey(c, "T") end)
      elseif a == 5 then
        step("hold T and flick", function()
          FakeGame.moveCursor(c, 500, 400)
          FakeGame.keyDown(c, "T")
          tick(c, 0.1)
          FakeGame.moveCursor(c, 560, 400)
          tick(c, 0.3)
          FakeGame.keyUp(c, "T")
        end)
      elseif a == 6 then
        step("combat " .. (c.combat and "ends" or "starts"), function()
          if c.combat then FakeGame.leaveCombat(c) else FakeGame.enterCombat(c) end
        end)
      elseif a == 7 then
        local m = members[rnd(#members)]
        step(m.name .. " loses buffs (dispel)", function() m.auras = {} c.fire("UNIT_AURA", "party1") end)
      elseif a == 8 then
        local s = spells[rnd(#spells)]
        step("own " .. s .. " drops", function() c.auras[s] = nil c.fire("UNIT_AURA", "player") end)
      elseif a == 9 then
        local m = members[rnd(#members)]
        step(m.name .. (m.far and " comes back" or " runs off"), function() m.far = not m.far end)
        quiet = true
      elseif a == 10 then
        local m = members[rnd(#members)]
        step(m.name .. (m.dead and " is rezzed" or " dies"), function()
          m.dead = not m.dead
          if m.dead then m.auras = {} c.fire("UNIT_AURA", "party1") end
        end)
        quiet = not m.dead
      elseif a == 11 then
        step("conjured items used up", function()
          for j = #bags[0], 1, -1 do
            if bags[0][j].id ~= SOUL_SHARD then table.remove(bags[0], j) end
          end
          c.fire("BAG_UPDATE_DELAYED")
        end)
      elseif a == 12 then
        step("cast interrupted", function()
          c.conjuring = nil
          c.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "Cast", 1)
        end)
      elseif a == 13 then
        step("soul shard looted", function()
          bags[0][1].count = bags[0][1].count + 1
          c.fire("BAG_UPDATE_DELAYED")
        end)
      elseif a == 14 then
        -- buffs wear down: one falling under the refresh mark fires nothing; one running out fires UNIT_AURA
        local by = ({ 600, 1450, 1700 })[rnd(3)]
        step("buffs wear down " .. by .. " s", function()
          local function wear(auras, unit)
            local gone = false
            for s, left in pairs(auras or {}) do
              if rawtype(left) == "number" and left > 0 then
                if left - by <= 0 then auras[s] = nil gone = true else auras[s] = left - by end
              end
            end
            if gone then c.fire("UNIT_AURA", unit) end
          end
          wear(c.auras, "player")
          for _, m in ipairs(members) do wear(m.auras, "party1") end
          tick(c, 1)
        end)
        quiet = true
      elseif a == 15 then
        step("click the badge", function()
          local ov = c.env.FantasyForceRpBuffBadgeCast
          if ov and ov:IsShown() then FakeGame.click(c, ov, "LeftButton") end
        end)
      else
        step("raid roster storm", function()
          for _ = 1, 10 do c.fire("GROUP_ROSTER_UPDATE") c.fire("UNIT_AURA", "raid" .. rnd(40)) run(0.05) end
        end)
      end
      if quiet then run(11) else run(0.6) end
      -- a conjure in flight is optimistic for IN_FLIGHT: wait for it to settle before judging
      if c.conjuring then run(4) end
      -- by design nothing is read in a fight (a raid's auras change many times a second, and the badge can't be used
      -- there): the dimmed badge may be stale until PLAYER_REGEN_ENABLED, which must then set it right
      if not c.combat then
        local ok, err = pcall(inSync, c, class .. " step " .. i)
        check(ok, tostring(err) .. "\n  after: " .. table.concat(log, " > "))
      end
      local icon = c.env.FantasyForceRpIcon
      if not (icon and icon:IsShown()) then seenNoIcon = seenNoIcon + 1
      elseif BB.badge:IsShown() then seenShown = seenShown + 1 else seenHidden = seenHidden + 1 end
      -- a tap leaves the wheel open to click: the player closes it (Escape) before the next step
      if c.ns.rpWheel.isOpen and not c.combat then c.ns.rpWheel.close() run(0.3) end
      check(P.state == nil or P.state == "held" or P.state == "buff" or P.state == "done",
        class .. ": pie state sane, got " .. tostring(P.state))
    end
    if c.combat then FakeGame.leaveCombat(c) end
    run(3)
    check(P.button and P.button.castText == nil, class .. ": the key's secure button holds no stale cast after the fuzz")
    fuzzCasts = fuzzCasts + #(c.casts or {})
    clean(c, class .. " fuzz")
  end
  check(fuzzCasts >= 20, "the fuzz really cast through double taps, chain taps and badge clicks, got " .. fuzzCasts)
  check(seenShown >= 60 and seenHidden >= 60, "the fuzz saw the badge both shown and hidden often, got "
    .. seenShown .. " shown, " .. seenHidden .. " hidden, " .. seenNoIcon .. " with no RP icon")
end

-- ================================================================ PART 4b ==
-- 40-man raid storms: 400 UNIT_AURA on raid units, 60 BAG_UPDATE_DELAYED and 20 GROUP_ROSTER_UPDATE in 3 s cost the
-- badge a handful of scans, and the idle recheck stays slow.
do
  local raid = {}
  for i = 1, 39 do raid[i] = { name = "Raider" .. i, class = ({ "WARRIOR", "PRIEST", "MAGE", "ROGUE" })[i % 4 + 1],
    auras = { ["Arcane Intellect"] = LONG } } end
  local c = mk("MAGE", { auras = { ["Mage Armor"] = LONG, ["Arcane Intellect"] = LONG },
    bags = { [0] = { { id = 8008, count = 1 } } }, group = { raid = true, members = raid } })
  c.env.IsInRaid = function() return true end
  c.env.GetNumGroupMembers = function() return 40 end
  local BB = c.ns.rpBuffBadge
  local scans = 0
  local orig = BB.scan
  BB.scan = function(...) scans = scans + 1 return orig(...) end
  for k = 1, 30 do
    for j = 1, 13 do c.fire("UNIT_AURA", "raid" .. ((k * 13 + j) % 40 + 1)) end
    c.fire("BAG_UPDATE_DELAYED") c.fire("BAG_UPDATE_DELAYED")
    if k % 3 == 0 then c.fire("GROUP_ROSTER_UPDATE") end
    run(0.1)
  end
  run(1)
  check(scans >= 1 and scans <= 12, "4b: a 3 s raid storm costs the badge 1..12 scans, got " .. scans)
  scans = 0
  run(60)
  check(scans <= 8, "4b: quiet raid: the idle recheck stays slow (<= 8 scans a minute), got " .. scans)
  BB.scan = orig
  clean(c, "4b")
end
