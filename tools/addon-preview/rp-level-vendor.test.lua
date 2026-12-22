-- FantasyForce Build 38: Target Player Level-Tier RP Lines & Custom Vendor / Merchant NPC RP Lines.
-- Covers:
-- 1. Pure level-tier classification R.levelTier(myLvl, targetLvl, maxLvl) across all boundaries & secret guards.
-- 2. In-game rp.targetLevelTier(sit) & end-to-end R.next / rp.send for rookie, veteran, hero player targets.
-- 3. Vendor / merchant NPC detection (MERCHANT_SHOW, MERCHANT_CLOSED 20s grace, C_TooltipInfo subname keywords,
--    /rp vendor & aliases), zero auto-chat, zero MerchantFrame taint, player-target priority, secret-value safety.
-- 4. Exhaustive 560-line content audit of RpContextLines.lua (420 level + 140 vendor lines): counts, uniqueness,
--    pure 7-bit ASCII, gender-neutral, valid DoEmote, <= 253B thick accent across all races, single-send <= 255B.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1793000000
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
    level = 60, sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 },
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
local function matchesPool(out, pool, targetName)
  local R = pool._R
  for _, l in ipairs(pool) do
    local sub = targetName and R.withTarget(l.text, targetName) or l.text
    if out:find(sub, 1, true) then return true end
    local _, speech = R.split(l)
    if speech then
      local subS = targetName and R.withTarget(speech, targetName) or speech
      if out:find(subS, 1, true) then return true end
    end
  end
  return false
end

local MAGE = { ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true }
local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" }, { known = MAGE })
local V, R, CL, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpContextLines, Z.ns.rp

check(type(CL) == "table", "RpContextLines.lua loads and exports ns.RpContextLines")
check(type(R.levelTier) == "function", "R.levelTier exported")
check(R.LEVEL_TIER_CHANCE == 0.35, "R.LEVEL_TIER_CHANCE is 0.35: " .. tostring(R.LEVEL_TIER_CHANCE))
check(type(R.LEVEL_TIER_KIND) == "table", "R.LEVEL_TIER_KIND exported")
check(type(R.VENDOR_KIND) == "table", "R.VENDOR_KIND exported")
check(type(V.levelLines) == "function", "V.levelLines exported")
check(type(V.vendorLines) == "function", "V.vendorLines exported")
check(type(rp.targetLevelTier) == "function", "rp.targetLevelTier exported")
check(type(rp.vendorTargetFor) == "function", "rp.vendorTargetFor exported")

-- ================================================================ PART 1 ==
-- Pure R.levelTier(myLvl, targetLvl, maxLvl) boundary & secret-value tests
do
  -- Rookie: higher-level player talking to lower-level adventurer
  check(R.levelTier(60, 20, 60) == "rookie", "60 -> 20 is rookie")
  check(R.levelTier(60, 50, 60) == nil, "60 -> 50 is NOT rookie (M6 cap <= 40)")
  check(R.levelTier(56, 50, 60) == nil, "56 -> 50 is NOT rookie (M6)")
  check(R.levelTier(35, 20, 60) == nil, "35 -> 20 (my < 45) is NOT rookie (M6)")
  check(R.levelTier(20, 10, 60) == nil, "20 -> 10 (my < 45) is NOT rookie (M6)")
  check(R.levelTier(60, 40, 60) == "rookie", "60 -> 40 is rookie")
  check(R.levelTier(45, 30, 60) == "rookie", "45 -> 30 is rookie")

  -- Veteran: seasoned/max-level peer talking to max-level peer
  check(R.levelTier(60, 60, 60) == "veteran", "60 -> 60 is veteran")
  check(R.levelTier(56, 60, 60) == "veteran", "56 -> 60 is veteran")
  check(R.levelTier(55, 60, 60) == "veteran", "55 -> 60 is veteran")

  -- Hero: lower-level player talking UP to much higher-level / max-level hero
  check(R.levelTier(20, 60, 60) == "hero", "20 -> 60 is hero")
  check(R.levelTier(25, 42, 60) == "hero", "25 -> 42 (gap >= 10 and target >= 40) is hero")
  check(R.levelTier(50, 60, 60) == "hero", "50 -> 60 (target >= cap and my <= cap-10) is hero")
  check(R.levelTier(30, 40, 60) == "hero", "30 -> 40 (exact boundary) is hero")

  -- Nil: mid-tier peers, small gaps, low target, unknown/invalid/secret levels
  check(R.levelTier(30, 32, 60) == nil, "30 -> 32 is nil")
  check(R.levelTier(32, 30, 60) == nil, "32 -> 30 is nil")
  check(R.levelTier(15, 28, 60) == nil, "15 -> 28 (target < 40) is nil")
  check(R.levelTier(60, 54, 60) == nil, "60 -> 54 is nil")
  check(R.levelTier(54, 60, 60) == nil, "54 -> 60 is nil")
  check(R.levelTier(0, 60, 60) == nil, "0 -> 60 is nil")
  check(R.levelTier(-1, 60, 60) == nil, "-1 -> 60 is nil")
  check(R.levelTier(60, 0, 60) == nil, "60 -> 0 is nil")
  check(R.levelTier(60, -1, 60) == nil, "60 -> -1 is nil")
  check(R.levelTier(nil, 60, 60) == nil, "nil -> 60 is nil")
  check(R.levelTier(60, nil, 60) == nil, "60 -> nil is nil")
  check(R.levelTier("60", 20, 60) == nil, "non-number myLvl is nil")

  -- maxLvl defaults to 60 when nil or < 60, respects higher caps (e.g. 70)
  check(R.levelTier(60, 20) == "rookie", "nil maxLvl defaults to 60")
  check(R.levelTier(60, 60, 40) == "veteran", "maxLvl < 60 defaults to 60")
  check(R.levelTier(70, 70, 70) == "veteran", "70 -> 70 (cap 70) is veteran")
  check(R.levelTier(70, 58, 70) == nil, "70 -> 58 (cap 70) is NOT rookie (M6 cap <= 40)")
  check(R.levelTier(55, 70, 70) == "hero", "55 -> 70 (cap 70) is hero")
  check(R.levelTier(60, 60, 70) == nil, "60 -> 60 (cap 70) is nil")

  -- Secret-value guard in R.levelTier
  local sec = {}
  local prevSecret = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == sec end
  check(R.levelTier(sec, 20, 60) == nil, "secret myLvl -> nil")
  check(R.levelTier(60, sec, 60) == nil, "secret targetLvl -> nil")
  check(R.levelTier(60, 20, sec) == "rookie", "secret maxLvl falls back to 60")
  Z.env.issecretvalue = prevSecret

  -- All 23 required situation keys in R.LEVEL_TIER_KIND
  local expectedKinds = {
    hello = "hello", bye = "bye", thanks = "thanks", yw = "yw",
    grats = "grats", wish = "wish", rest = "rest", welcome = "welcome",
    intellect = "buff", fortitude = "buff", mark = "buff", motw = "buff",
    spirit = "buff", water = "water", food = "water", buff = "buff",
    kings = "buff", might = "buff", wisdom = "buff", portal = "buff",
    summon = "buff", heal = "buff", res = "buff",
  }
  for k, want in pairs(expectedKinds) do
    check(R.LEVEL_TIER_KIND[k] == want, "R.LEVEL_TIER_KIND." .. k .. " == " .. want .. ", got " .. tostring(R.LEVEL_TIER_KIND[k]))
  end
end

-- ================================================================ PART 2 ==
-- rp.targetLevelTier(sit), R.next shuffle-bag & priority, and end-to-end rp.send
do
  local myLvl, tgtLvl = 60, 20
  local partyLvls = { party1 = 18 }
  local origUnitLevel = Z.env.UnitLevel
  Z.env.UnitLevel = function(unit)
    if unit == "player" or unit == nil then return myLvl end
    if unit == "target" then return tgtLvl end
    return partyLvls[unit]
  end

  local hello = R.find(rp.list(), "hello")
  local intellect = R.find(rp.list(), "intellect")

  -- Rookie, Veteran, Hero, Mid-tier peer
  Z.targetName, Z.targetRace, Z.targetNpc, Z.targetHostile = "Pip", nil, nil, nil
  myLvl, tgtLvl = 60, 20
  check(rp.targetLevelTier(hello) == "rookie", "60 targeting 20 -> rookie")
  myLvl, tgtLvl = 60, 60
  check(rp.targetLevelTier(hello) == "veteran", "60 targeting 60 -> veteran")
  myLvl, tgtLvl = 18, 60
  check(rp.targetLevelTier(hello) == "hero", "18 targeting 60 -> hero")
  myLvl, tgtLvl = 30, 32
  check(rp.targetLevelTier(hello) == nil, "30 targeting 32 -> nil")

  -- Never fires on NPC, self, hostile player, or nil target
  myLvl, tgtLvl = 60, 20
  Z.targetNpc = true
  check(rp.targetLevelTier(hello) == nil, "NPC target -> nil")
  Z.targetNpc = nil

  Z.targetName = Z.name
  check(rp.targetLevelTier(hello) == nil, "self target -> nil")
  Z.targetName = "Pip"

  Z.targetHostile = true
  check(rp.targetLevelTier(hello) == nil, "hostile target -> nil")
  Z.targetHostile = nil

  Z.targetName = nil
  check(rp.targetLevelTier(hello) == nil, "no target -> nil")

  -- Smart-buff rp.castOn works on party1, ignores self-cast player
  Z.party = { { name = "Pip", race = { "Troll", "Troll" } } }
  rp.castOn = { unit = "party1", name = "Pip" }
  check(rp.targetLevelTier(intellect) == "rookie", "smart-buff party1 level 18 -> rookie")
  rp.castOn = { unit = "player" }
  check(rp.targetLevelTier(intellect) == nil, "smart-buff self -> nil")
  rp.castOn = nil

  -- Secret UnitLevel values never crash
  local secLvl = {}
  Z.env.issecretvalue = function(v) return v == secLvl end
  Z.targetName = "Pip"
  myLvl, tgtLvl = secLvl, 20
  check(rp.targetLevelTier(hello) == nil, "secret player level -> nil")
  myLvl, tgtLvl = 60, secLvl
  check(rp.targetLevelTier(hello) == nil, "secret target level -> nil")
  Z.env.issecretvalue = nil

  -- MAX_PLAYER_LEVEL and GetMaxPlayerLevel
  myLvl, tgtLvl = 70, 70
  Z.env.MAX_PLAYER_LEVEL = 70
  check(rp.targetLevelTier(hello) == "veteran", "respects MAX_PLAYER_LEVEL = 70")
  Z.env.MAX_PLAYER_LEVEL = nil
  Z.env.GetMaxPlayerLevel = function() return 70 end
  check(rp.targetLevelTier(hello) == "veteran", "respects GetMaxPlayerLevel() = 70")
  Z.env.GetMaxPlayerLevel = nil
  myLvl, tgtLvl = 60, 20

  -- Direct R.next with targetLevelTier: shuffle bag, @tier:<tier> key (no double @target), no back-to-back repeat
  local rngLow = function(n) if n then return 1 end return 0.1 end
  local rngHigh = function(n) if n then return 1 end return 0.9 end
  local who = R.who({ voice = "honorable", race = "orc", strength = "thick", class = "MAGE" })
  local sitHello = R.find(R.builtin(who), "hello")
  for _, tier in ipairs({ "rookie", "veteran", "hero" }) do
    local pool = V.levelLines(who, tier, "hello")
    check(#pool == 2, tier .. " hello pool has 2 lines, got " .. #pool)
    local inPool = {}
    for _, l in ipairs(pool) do inPool[l.text] = true end
    local db = {}
    local seen, last = {}, nil
    for i = 1, 4 do
      local l = R.next(db, who, sitHello, rngLow, "Pip", nil, nil, tier)
      check(l and inPool[l.text], tier .. " draw " .. i .. " comes from levelLines pool: " .. tostring(l and l.text))
      check(l.text:find("%%t") ~= nil, tier .. " line contains %t")
      check(l.text ~= last, tier .. " no back-to-back repeat")
      last = l.text
      seen[l.text] = true
    end
    local count = 0
    for _ in pairs(seen) do count = count + 1 end
    check(count == 2, tier .. " visits both lines")
    local bagKey = "hello@tier:" .. tier
    check(type(db.rpLines.bags[R.setKey(who)][bagKey]) == "table", "uses bag key " .. bagKey)
    check(db.rpLines.bags[R.setKey(who)][bagKey .. "@target"] == nil, "does NOT double-suffix @target")

    -- rng >= 0.35 falls back to normal %t line
    local std = R.next(db, who, sitHello, rngHigh, "Pip", nil, nil, tier)
    check(std and not inPool[std.text], tier .. " rng >= 0.35 falls back to normal pool")
  end

  -- Non-interference with restmana caster-smart Break!
  local sitRest = R.find(R.builtin(who), "rest")
  Z.targetName, Z.targetClass = "Vexa", "PRIEST"
  local restManaPool = {}
  for _, l in ipairs(V.lines("restmana", who)) do restManaPool[l.text] = true end
  local origUP, origUPM = Z.env.UnitPower, Z.env.UnitPowerMax
  Z.env.UnitPower = function() return 400 end
  Z.env.UnitPowerMax = function() return 1000 end
  local rmLine = R.next({}, who, sitRest, rngLow, "Vexa", nil, nil, "rookie")
  Z.env.UnitPower, Z.env.UnitPowerMax = origUP, origUPM
  check(rmLine and restManaPool[rmLine.text], "rest with mana-using caster target still picks restmana before levelTier")
  -- Non-mana rookie Warrior target can trigger rookie rest line!
  Z.targetClass = "WARRIOR"
  local origPowerType = Z.env.UnitPowerType
  Z.env.UnitPowerType = function() return 1 end -- Rage
  local rookieRestPool = {}
  for _, l in ipairs(V.levelLines(who, "rookie", "rest")) do rookieRestPool[l.text] = true end
  local rrLine = R.next({}, who, sitRest, rngLow, "Grom", nil, nil, "rookie")
  check(rrLine and rookieRestPool[rrLine.text], "rest with non-mana rookie Warrior target picks rookie rest line")
  Z.env.UnitPowerType = origPowerType
  Z.targetClass = nil

  -- End-to-end rp.send for hello, grats, water, intellect across rookie, veteran, hero
  local origRandom = math.random
  math.random = function(n) if n then return 1 end return 0.05 end
  local ok, err = pcall(function()
    local cases = {
      { my = 60, tgt = 18, tier = "rookie", sit = "hello", kind = "hello" },
      { my = 60, tgt = 60, tier = "veteran", sit = "grats", kind = "grats" },
      { my = 60, tgt = 22, tier = "rookie", sit = "water", kind = "water" },
      { my = 18, tgt = 60, tier = "hero", sit = "intellect", kind = "buff" },
    }
    for _, tc in ipairs(cases) do
      myLvl, tgtLvl = tc.my, tc.tgt
      Z.targetName, Z.targetRace, Z.targetAuras, Z.targetNpc, Z.targetHostile = "Baine", nil, nil, nil, nil
      local n = #(Z.said or {})
      check(slash(Z, "/rp " .. tc.sit), "/rp " .. tc.sit .. " succeeds for " .. tc.tier)
      local out = table.concat(sent(Z, n), " / ")
      local pool = V.levelLines(rp.who(), tc.tier, tc.kind)
      pool._R = R
      check(out:find("Baine", 1, true), tc.tier .. " " .. tc.sit .. " substitutes Baine: " .. out)
      check(matchesPool(out, pool, "Baine"), tc.tier .. " " .. tc.sit .. " emitted level-tier line: " .. out)
    end
    -- Explicit /rp hello 1 is NEVER overridden by level-tier
    myLvl, tgtLvl = 60, 18
    Z.targetName = "Baine"
    local hSit = R.find(rp.list(), "hello")
    local n = #(Z.said or {})
    slash(Z, "/rp hello 1")
    local out = table.concat(sent(Z, n), " / ")
    check(not matchesPool(out, setmetatable(V.levelLines(rp.who(), "rookie", "hello"), { __index = { _R = R } }), "Baine"),
      "/rp hello 1 sends exact line 1, not level-tier")
  end)
  math.random = origRandom
  Z.env.UnitLevel = origUnitLevel
  Z.targetName = nil
  check(ok, tostring(err))
end

-- ================================================================ PART 3 ==
-- Vendor / Merchant NPC Detection, Grace Window, Tooltip Keywords, /rp vendor & Zero Taint
do
  -- Create a MerchantFrame game frame (write-protected by FakeGame gameMt taint detector!)
  local merchantFrame = Z.mock("Frame", "MerchantFrame", Z.env.UIParent)
  merchantFrame:Hide()
  -- Put MerchantFrame under FakeGame's game-frame metatable if possible, and attach to Z.env
  Z.env.MerchantFrame = merchantFrame
  local origUnitName = Z.env.UnitName
  local origUnitIsFriend = Z.env.UnitIsFriend
  local npcName = nil
  local targetFriendly = true
  Z.env.UnitName = function(unit)
    if unit == "npc" then return npcName end
    return origUnitName(unit)
  end
  Z.env.UnitIsFriend = function(a, b)
    if b == "target" then return targetFriendly end
    return true
  end

  local function assertVendorSend(cmd, kind, expectName)
    local n = #(Z.said or {})
    check(slash(Z, "/rp " .. cmd), "/rp " .. cmd .. " runs")
    local out = table.concat(sent(Z, n), " / ")
    local pool = V.vendorLines(rp.who(), kind)
    pool._R = R
    if expectName then
      check(out:find(expectName, 1, true), cmd .. " names vendor " .. expectName .. ": " .. out)
    else
      check(not out:find("%%t", 1, true), cmd .. " untargeted has no %t: " .. out)
    end
    check(matchesPool(out, pool, expectName), cmd .. " emitted vendor " .. kind .. " line: " .. out)
    -- Solo vendor line goes to SAY or EMOTE, never PARTY/RAID
    local last = Z.said[#Z.said]
    check(last.chatType == "SAY" or last.chatType == "EMOTE", cmd .. " solo uses SAY/EMOTE, got " .. tostring(last.chatType))
  end

  -- 1. MERCHANT_SHOW fires ZERO auto-chat and ZERO taint
  Z.targetName, Z.targetNpc = "Innkeeper Gryshka", true
  npcName = "Innkeeper Gryshka"
  local saidBefore = #(Z.said or {})
  merchantFrame:Show()
  Z.fire("MERCHANT_SHOW")
  run(1)
  check(#(Z.said or {}) == saidBefore, "ZERO auto-chat on MERCHANT_SHOW")
  check(rp.merchantOpen == true and rp.merchantName == "Innkeeper Gryshka", "tracks merchantOpen and merchantName")

  -- 2. While merchant is open, hello/thanks/bye/sorry all emit vendor RP naming the NPC
  assertVendorSend("hello", "hello", "Innkeeper Gryshka")
  assertVendorSend("thanks", "thanks", "Innkeeper Gryshka")
  assertVendorSend("bye", "bye", "Innkeeper Gryshka")
  assertVendorSend("sorry", "sorry", "Innkeeper Gryshka")

  -- 3. MERCHANT_CLOSED starts 20s grace window
  merchantFrame:Hide()
  npcName = nil
  Z.fire("MERCHANT_CLOSED")
  check(rp.merchantOpen == false and rp.lastMerchantName == "Innkeeper Gryshka", "tracks lastMerchantName on close")

  -- Within 20s with nil target -> still emits vendor thanks/bye naming lastMerchantName!
  Z.targetName, Z.targetNpc = nil, nil
  run(10)
  assertVendorSend("thanks", "thanks", "Innkeeper Gryshka")
  run(9)
  assertVendorSend("bye", "bye", "Innkeeper Gryshka")

  -- Within 20s with DIFFERENT non-vendor NPC targeted -> does NOT emit vendor RP for old merchant
  Z.targetName, Z.targetNpc = "Grunt Korja", true
  check(rp.vendorTargetFor(R.find(rp.list(), "bye")) == nil, "different non-vendor NPC does not inherit lastMerchantName")

  -- Within 20s with friendly PLAYER targeted -> player target ALWAYS takes priority over vendor grace!
  Z.targetName, Z.targetNpc = "Baine", nil
  check(rp.vendorTargetFor(R.find(rp.list(), "thanks")) == nil, "player target takes priority over vendor grace")

  -- Also player target takes priority even if MerchantFrame is shown
  merchantFrame:Show()
  Z.fire("MERCHANT_SHOW")
  check(rp.vendorTargetFor(R.find(rp.list(), "hello")) == nil, "player target takes priority over open merchant")
  merchantFrame:Hide()
  Z.fire("MERCHANT_CLOSED")
  Z.targetName, Z.targetNpc = nil, nil

  -- After >20s grace expires -> normal untargeted lines return
  run(25)
  check(rp.vendorTargetFor(R.find(rp.list(), "bye")) == nil, "grace window expires cleanly after >20s")

  -- 4. MerchantFrame:IsShown() alone (without MERCHANT_SHOW event) activates vendor RP
  Z.targetName, Z.targetNpc = "Borya", true
  merchantFrame:Show()
  check(rp.vendorTargetFor(R.find(rp.list(), "hello")) == "Borya", "MerchantFrame:IsShown() activates vendor RP")
  merchantFrame:Hide()

  -- 5. C_TooltipInfo.GetUnit("target") vendor subname keyword detection (never touches GameTooltip!)
  local gtTouched = false
  local origGtSetUnit = Z.tooltip.SetUnit
  Z.tooltip.SetUnit = function(...) gtTouched = true end
  local tipSubname = nil
  Z.env.C_TooltipInfo = {
    GetUnit = function(unit)
      if unit ~= "target" or not tipSubname then return nil end
      return { lines = { { leftText = Z.targetName }, { leftText = tipSubname } } }
    end,
  }
  Z.targetName, Z.targetNpc, Z.targetDead = "Gorina", true, nil
  targetFriendly = true
  for _, sub in ipairs({ "<Innkeeper>", "Trade Supplies", "Reagent Vendor", "Blacksmithing Supplies", "General Goods", "Armor & Weapon Merchant", "Fisherman" }) do
    tipSubname = sub
    check(rp.vendorTargetFor(R.find(rp.list(), "hello")) == "Gorina", "tooltip subname '" .. sub .. "' detected as vendor")
  end
  assertVendorSend("hello", "hello", "Gorina")
  check(not gtTouched, "C_TooltipInfo vendor detection NEVER touches GameTooltip")

  -- Non-vendor NPC, dead vendor NPC, hostile NPC -> nil
  tipSubname = "<Quest Giver>"
  check(rp.vendorTargetFor(R.find(rp.list(), "hello")) == nil, "Quest Giver is not a vendor")
  tipSubname = "<Innkeeper>"
  Z.targetDead = true
  check(rp.vendorTargetFor(R.find(rp.list(), "hello")) == nil, "dead vendor NPC -> nil")
  Z.targetDead = nil
  targetFriendly = false
  check(rp.vendorTargetFor(R.find(rp.list(), "hello")) == nil, "non-friendly NPC -> nil")
  targetFriendly = true
  Z.tooltip.SetUnit = origGtSetUnit

  -- 6. Standalone /rp vendor & aliases (with NPC target and without any target)
  local vendorAliases = { "vendor", "shop", "merchant", "shopkeep", "haggle", "buy", "sell" }
  for _, alias in ipairs(vendorAliases) do
    if alias ~= "vendor" then
      check(R.ALIASES[alias] == "vendor", "R.ALIASES." .. alias .. " == vendor")
    end
    local sit = rp.find(alias)
    check(sit and sit.key == "vendor" and R.iconOf(sit) == R.ICON_DIR .. "INV_Misc_Coin_01",
      "rp.find('" .. alias .. "') returns vendor situation with INV_Misc_Coin_01 icon")
  end

  -- With vendor NPC targeted: named vendor line
  Z.targetName, Z.targetNpc = "Gorina", true
  tipSubname = "General Goods"
  for _, cmd in ipairs({ "/rp vendor", "/rp shop", "/rp haggle" }) do
    local n = #(Z.said or {})
    check(slash(Z, cmd), cmd .. " executes")
    local out = table.concat(sent(Z, n), " / ")
    local pool = V.vendorLines(rp.who(), "vendor")
    pool._R = R
    check(out:find("Gorina", 1, true) and matchesPool(out, pool, "Gorina"), cmd .. " with vendor target names Gorina: " .. out)
  end

  -- With NO target and NO merchant open: untargeted vendor line
  Z.targetName, Z.targetNpc, tipSubname = nil, nil, nil
  for _, cmd in ipairs({ "/rp vendor", "/rp merchant", "/rp buy", "/rp sell" }) do
    local n = #(Z.said or {})
    check(slash(Z, cmd), cmd .. " executes untargeted")
    local out = table.concat(sent(Z, n), " / ")
    local pool = V.vendorLines(rp.who(), "vendor")
    pool._R = R
    check(not out:find("%%t", 1, true) and matchesPool(out, pool, nil), cmd .. " untargeted emits clean vendor line: " .. out)
  end

  -- 7. Secret-value resilience across UnitName("npc"), UnitName("target"), and C_TooltipInfo.GetUnit
  local secVal = { __secret = true }
  Z.env.issecretvalue = function(v) return v == secVal end
  npcName = secVal
  Z.targetName, Z.targetNpc = secVal, true
  Z.env.C_TooltipInfo = { GetUnit = function() return { lines = { { leftText = secVal }, { leftText = secVal } } } end }
  merchantFrame:Show()
  Z.fire("MERCHANT_SHOW")
  check(rp.merchantName == nil, "secret npc/target name stored as nil, never leaks")
  check(rp.vendorTargetFor(R.find(rp.list(), "hello")) == true, "open merchant with secret name returns true (untargeted vendor RP)")
  assertVendorSend("hello", "hello", nil)
  merchantFrame:Hide()
  Z.fire("MERCHANT_CLOSED")
  -- Also test C_TooltipInfo error resilience
  Z.env.C_TooltipInfo = { GetUnit = function() error("secret tooltip boom") end }
  Z.targetName, Z.targetNpc = "Gorina", true
  check(rp.vendorTargetFor(R.find(rp.list(), "hello")) == nil, "pcall catches C_TooltipInfo.GetUnit errors cleanly")

  Z.env.issecretvalue = nil
  Z.env.C_TooltipInfo = nil
  Z.env.UnitName = origUnitName
  Z.env.UnitIsFriend = origUnitIsFriend
  Z.env.MerchantFrame = nil
  Z.targetName, Z.targetNpc = nil, nil
end

-- ================================================================ PART 4 ==
-- Exhaustive 560-line content audit of RpContextLines.lua
do
  check(type(CL.LEVEL_LINES) == "table", "CL.LEVEL_LINES exists")
  check(type(CL.VENDOR_LINES) == "table", "CL.VENDOR_LINES exists")

  local TIERS = { "rookie", "veteran", "hero" }
  local LEVEL_KINDS = { "hello", "bye", "thanks", "yw", "grats", "wish", "rest", "welcome", "buff", "water" }
  local VENDOR_KINDS = { "hello", "thanks", "bye", "sorry", "vendor" }
  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
  local QUOTE = '"'
  local globalSeen = {}

  local function auditLine(where, e, requireTarget)
    local lkind, text, anim = e[1], e[2], e[3]
    check(lkind == "say" or lkind == "emote", where .. ": kind must be say or emote")
    check(type(text) == "string" and text ~= "", where .. ": non-empty text")
    check(not globalSeen[text], where .. ": duplicate line text across RpContextLines: " .. text)
    globalSeen[text] = where
    if requireTarget == true then
      check(text:find("%%t") ~= nil, where .. ": must contain %t: " .. text)
    elseif requireTarget == false then
      check(text:find("%%t") == nil, where .. ": untargeted line must not contain %t: " .. text)
    end
    for b = 1, #text do
      local code = string.byte(text, b)
      check(code >= 32 and code <= 126, where .. ": pure 7-bit printable ASCII only (byte " .. code .. "): " .. text)
    end
    local padded = " " .. text .. " "
    for _, pat in ipairs(GENDERED) do
      check(not padded:find("[^%a']" .. pat .. "[^%a']"), where .. ": must be gender-neutral (" .. pat .. "): " .. text)
    end
    if anim ~= nil then
      check(type(anim) == "string" and anim ~= "", where .. ": non-empty anim when provided")
      check(not BAD_ANIM[anim:upper()], where .. ": banned talk anim: " .. tostring(anim))
      check(ANIM_OK[anim:upper()], where .. ": anim must be in R.ANIMS: " .. tostring(anim))
    end
    if lkind == "emote" then
      check(text:match("^%l"), where .. ": emote must start lowercase: " .. text)
      local q = select(2, text:gsub(QUOTE, ""))
      check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), where .. ": valid emote quote pairing: " .. text)
    end
    for _, r in ipairs(RACES) do
      for _, strg in ipairs({ "light", "thick" }) do
        local shaped = V.make(text, r, strg, "Human")
        check(not shaped:find("[{}]"), where .. " (" .. r .. "/" .. strg .. "): unfilled token: " .. shaped)
        for b = 1, #shaped do
          local code = string.byte(shaped, b)
          check(code >= 32 and code <= 126, where .. " (" .. r .. "/" .. strg .. "): ASCII after shaping: " .. shaped)
        end
        local expanded = shaped:gsub("%%t", "Zuljin Ashtusk")
        check(#expanded <= R.LIMIT, where .. " (" .. r .. "/" .. strg .. "): <= 253B (" .. #expanded .. "): " .. expanded)
        local lineObj = { kind = lkind, text = shaped, anim = anim }
        check(R.problem(lineObj) == nil, where .. " (" .. r .. "/" .. strg .. "): R.problem failed: " .. tostring(R.problem(lineObj)))
        local expandedObj = { kind = lkind, text = expanded, anim = anim }
        for _, chatType in ipairs({ "SAY", "PARTY", "GUILD" }) do
          local out = R.outgoing(expandedObj, chatType)
          check(#out >= 1 and #out <= 2,
            where .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing 1..2 (got " .. #out .. ")")
          for _, m in ipairs(out) do
            check(#m.text <= 255,
              where .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing <= 255B (len " .. #m.text .. ")")
          end
          local outOne = R.outgoing(expandedObj, "GUILD")
          check(#outOne == 1 and #outOne[1].text <= 255,
            where .. " (" .. r .. "/" .. strg .. "/GUILD): single-send <= 255B (got " .. #outOne .. ", len " .. tostring(outOne[1] and #outOne[1].text) .. ")")
        end
      end
    end
  end

  local levelCount = 0
  for _, tier in ipairs(TIERS) do
    local byKind = CL.LEVEL_LINES[tier]
    check(type(byKind) == "table", "CL.LEVEL_LINES." .. tier .. " exists")
    for _, kind in ipairs(LEVEL_KINDS) do
      local byVoice = byKind[kind]
      check(type(byVoice) == "table", "CL.LEVEL_LINES." .. tier .. "." .. kind .. " exists")
      for _, voice in ipairs(VOICES) do
        local list = byVoice[voice]
        local where = "LEVEL." .. tier .. "." .. kind .. "." .. voice
        check(type(list) == "table" and #list == 2, where .. ": exact 2 lines, got " .. tostring(list and #list))
        for i, e in ipairs(list) do
          levelCount = levelCount + 1
          auditLine(where .. "[" .. i .. "]", e, true)
        end
      end
    end
  end
  check(levelCount == 420, "exact 420 level-tier lines: got " .. levelCount)

  local vendorCount = 0
  for _, kind in ipairs(VENDOR_KINDS) do
    local byVoice = CL.VENDOR_LINES[kind]
    check(type(byVoice) == "table", "CL.VENDOR_LINES." .. kind .. " exists")
    for _, voice in ipairs(VOICES) do
      local list = byVoice[voice]
      local where = "VENDOR." .. kind .. "." .. voice
      local want = kind == "vendor" and 6 or 4
      check(type(list) == "table" and #list == want, where .. ": exact " .. want .. " lines, got " .. tostring(list and #list))
      local namedN, plainN = 0, 0
      for i, e in ipairs(list) do
        vendorCount = vendorCount + 1
        local hasT = type(e[2]) == "string" and e[2]:find("%%t") ~= nil
        if hasT then namedN = namedN + 1 else plainN = plainN + 1 end
        auditLine(where .. "[" .. i .. "]", e, nil)
      end
      check(namedN >= 2 and plainN >= 2, where .. ": at least 2 named and 2 untargeted lines (got " .. namedN .. "/" .. plainN .. ")")
    end
  end
  check(vendorCount == 154, "exact 154 vendor lines: got " .. vendorCount)
  check(levelCount + vendorCount == 574, "total 574 unique context lines")
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
