-- FantasyForce Warlock Soulstone Expiration & Smart Buffs Integration TDD Suite (run by kos.test.ts).
-- 1. Defaults, menu discovery (Warlock vs non-Warlock, low-level Warlock), zero premature DB writes.
-- 2. Solo Warlock lifecycle: Create Soulstone -> Use item -> active + 30m CD quiet -> expire -> subtle notice + recast.
-- 3. Party/raid healer default, all-DPS self fallback, out-of-range wait, target modes, /rp ss vs /rp soulstone.
-- 4. Early consumption (ally uses SS mid-CD): quiet on CD, alerts "Soulstone Ready" + re-arms badge when CD ends.
-- 5. Multi-healer & 2-Warlock coordination, lower Soulstone ranks (16892/5232), banked-only stone guard.
-- 6. Manual cast & /reload tracking, Smart Buff toggle silencing, hidden RP icon chat alert, combat & secret safety.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1799200000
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
local function same(got, want, msg)
  if got ~= want then error(msg .. ": wanted " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

local SS_ID = "buff:Soulstone Resurrection"
local SS_AURA = "Soulstone Resurrection"
local SHARD = 6265
local MAJOR_HS = 9421
local MAJOR_SS = 16896
local LESSER_SS = 16892

local LOCK_KNOWN = {
  ["Demon Armor"] = true,
  ["Create Healthstone (Major)"] = true,
  ["Create Soulstone (Major)"] = true,
}

local function m(name, class, more)
  local out = { name = name, class = class, auras = {} }
  for k, v in pairs(more or {}) do out[k] = v end
  return out
end

local function findEntry(list, id)
  for i, e in ipairs(list) do if e.id == id then return e, i end end
  return nil
end

local function hasChat(c, pat, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(pat, 1, true) then return true end
  end
  return false
end

local function removeBagItem(bags, itemId)
  local bag0 = bags and bags[0]
  if not bag0 then return end
  for i = #bag0, 1, -1 do
    if bag0[i] and bag0[i].id == itemId then
      table.remove(bag0, i)
      return true
    end
  end
end

local function mk(name, class, opts)
  opts = opts or {}
  timers = {}
  local bags = opts.bags or { [0] = {} }
  local c
  c = FakeGame.newClient({
    name = name,
    class = class,
    race = opts.race or { "Undead", "Scourge" },
    faction = "Horde",
    sources = SOURCES,
    db = opts.db or {},
    charDB = opts.charDB or { rpVoice = { voice = "grim" }, rpIcon = opts.rpIcon ~= false, rpRest = 0 },
    known = opts.known or LOCK_KNOWN,
    bags = bags,
    bank = opts.bank or {},
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function() return {} end,
    onCast = function(spell, unit)
      local itemId = tonumber(tostring(spell or ""):match("^item:(%d+)$"))
      if itemId and (itemId == MAJOR_SS or itemId == 16895 or itemId == 16893 or itemId == LESSER_SS or itemId == 5232) then
        local u = c.unit(unit or "player") or c.unit("player")
        if u.me then c.auras[SS_AURA] = 1800 else u.auras[SS_AURA] = 1800 end
        removeBagItem(bags, itemId)
        for _, sid in ipairs({ 16896, 16895, 16893, 16892, 5232 }) do
          c.itemCooldowns[sid] = { start = now, duration = 1800 }
        end
        c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast", 20763)
        c.fire("BAG_UPDATE_DELAYED")
        c.fire("BAG_UPDATE_COOLDOWN")
        c.fire("UNIT_AURA", u.me and "player" or unit)
        return
      end
      if spell == "Create Soulstone (Major)" then
        bags[0][#bags[0] + 1] = { id = MAJOR_SS, count = 1 }
        c.fire("BAG_UPDATE_DELAYED")
        return
      end
      if spell == "Demon Armor" then
        c.auras["Demon Armor"] = 1800
        c.fire("UNIT_AURA", "player")
      end
    end,
  })
  c.bagsRef = bags
  c.group = opts.group
  c.auras = opts.auras or {}
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  run(2)
  return c
end

local function clean(c, what)
  check(#(c.blocked or {}) == 0, what .. ": blocked " .. tostring((c.blocked or {})[1]))
  check(#(c.errors or {}) == 0, what .. ": errors " .. tostring((c.errors or {})[1]))
  check(#FakeGame.tainted(c) == 0, what .. ": taint " .. tostring(FakeGame.tainted(c)[1]))
  check(#(c.env.UISpecialFrames or {}) == 0, what .. ": UISpecialFrames")
end

-- ============================================================ 1. Discovery & Defaults ==
do
  local charDB = { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 }
  local W = mk("Guldan", "WARLOCK", {
    charDB = charDB,
    auras = { ["Demon Armor"] = 1800 },
    bags = { [0] = { { id = SHARD, count = 2 }, { id = MAJOR_HS, count = 1 } } },
  })
  local B = W.ns.rpBuffs
  local entries = B.menuEntries()
  local ssEntry, ssIdx = findEntry(entries, SS_ID)
  local conjEntry, conjIdx = findEntry(entries, "conjure:soulstone")
  check(ssEntry ~= nil, "1: Warlock has buff:Soulstone Resurrection in Smart Buffs")
  check(ssEntry.enabled == true, "1: Soulstone Resurrection is enabled by default")
  check(ssEntry.targetable == true, "1: Soulstone Resurrection is targetable")
  same(ssEntry.defaultTargetMode, "healers", "1: default target mode is healers (self solo)")
  check(ssEntry.skipOnCooldown == true, "1: skipOnCooldown is true")
  check(conjEntry ~= nil and ssIdx == conjIdx + 1, "1: Soulstone Resurrection sits directly after conjure:soulstone")
  B.up(true)
  W.ns.rpBuffBadge.scan()
  same(charDB.rpBuffPrefs, nil, "1: reading entries/up/scan writes nothing to rpBuffPrefs")

  -- Non-Warlock & low-level Warlock without Create Soulstone do not see it
  local M = mk("Jaina", "MAGE", { known = { ["Arcane Intellect"] = true } })
  check(findEntry(M.ns.rpBuffs.menuEntries(), SS_ID) == nil, "1: Mage has no Soulstone Resurrection entry")
  local Low = mk("ImpLock", "WARLOCK", { known = { ["Demon Skin"] = true } })
  check(findEntry(Low.ns.rpBuffs.menuEntries(), SS_ID) == nil, "1: low-level Warlock without Create Soulstone has no entry")
  clean(W, "1: discovery")
end

-- ============================================================ 2. Solo Warlock Full Lifecycle ==
do
  local bags = { [0] = { { id = SHARD, count = 3 }, { id = MAJOR_HS, count = 1 } } }
  local W = mk("Morlock", "WARLOCK", {
    auras = { ["Demon Armor"] = 1800 },
    bags = bags,
  })
  local B, BB = W.ns.rpBuffs, W.ns.rpBuffBadge

  -- No Soulstone in bags yet -> queues Create Soulstone (Major), does NOT double-count Soulstone Resurrection
  local st = BB.scan()
  check(st ~= nil and st.spellName == "Create Soulstone (Major)", "2: queues Create Soulstone first, got " .. tostring(st and st.spellName))
  same(#st.needs, 1, "2: does not double-count Soulstone Resurrection before stone exists")
  check(not (BB.ssNotice and BB.ssNotice:IsShown()), "2: no spurious expired notice on login")

  -- Click badge to conjure Major Soulstone -> stone lands in bags -> badge flips to Soulstone Resurrection on You
  FakeGame.click(W, BB.overlay, "LeftButton")
  run(0.5)
  st = BB.scan()
  check(st ~= nil and st.spellName == SS_AURA, "2: after conjuring stone, queues Soulstone Resurrection, got " .. tostring(st and st.spellName))
  same(st.nextPick.line, "/use [@player] item:16896", "2: solo macro uses Major Soulstone on player")
  same(st.nextPick.unit, "player", "2: solo target is player")
  same(BB.countText:GetText(), "!", "2: solo self Soulstone pill shows !")
  check(st.glowColor.r > 0.65 and st.glowColor.b > 0.90, "2: soul-violet glow color")

  -- Click badge to apply Soulstone on self -> buff lands + 30m CD starts
  FakeGame.click(W, BB.overlay, "LeftButton")
  run(0.5)
  check(W.auras[SS_AURA] == 1800, "2: Soulstone Resurrection aura applied to self")
  check(B.soulstoneCooldownLeft() > 1790, "2: 30m Soulstone item cooldown running")

  -- Conjure spare Major Soulstone into bags while active + on CD -> All buffed, badge hidden
  bags[0][#bags[0] + 1] = { id = MAJOR_SS, count = 1 }
  W.fire("BAG_UPDATE_DELAYED")
  run(0.5)
  same(B.up(true).why, B.ALL, "2: with Soulstone active + spare in bags on CD -> All buffed")
  check(not BB.badge:IsShown(), "2: badge hidden while Soulstone is active and on CD")

  -- Advance 29m50s (10s left on buff & CD): still quiet, no premature notice
  local chatBefore = #W.chat
  W.auras[SS_AURA] = 10
  run(1790)
  check(not BB.badge:IsShown(), "2: badge still hidden 10s before expiry")
  check(not hasChat(W, "Soulstone", chatBefore + 1), "2: no premature expiration chat line")
  check(not (BB.ssNotice and BB.ssNotice:IsShown()), "2: no premature zone notice")

  -- Advance past 30m: buff expires & CD reaches 0 -> notice + chat + badge pops back up!
  W.auras[SS_AURA] = nil
  W.fire("UNIT_AURA", "player")
  run(11)
  check(hasChat(W, "Soulstone expired", chatBefore + 1), "2: expiration chat line printed")
  check(BB.ssNotice and BB.ssNotice:IsShown(), "2: subtle zone-style expiration notice shown")
  check(not BB.ssNotice._mouse, "2: zone notice is click-through (EnableMouse false)")
  local ssPt, _, ssRel, ssX, ssY = BB.ssNotice:GetPoint(1)
  check(ssPt == "TOP" and ssRel == "TOP" and ssX == 0 and ssY <= -120 and ssY >= -145,
    "2: zone notice sits cleanly above Blizzard zone text, got y=" .. tostring(ssY))
  check(BB.badge:IsShown() and BB.state and BB.state.spellName == SS_AURA, "2: Smart Buff badge immediately pops up for recast")

  -- When Region/Gear Set banner is active, Soulstone notice stacks cleanly above it
  local RG = W.ns.regionGear
  if RG and RG.showBanner then
    RG.showBanner({ kind = "set", name = "Raid", detailPlain = "Equipped" })
    BB.showSoulstoneNotice("Soulstone Expired", "Ready to recast")
    local _, _, _, _, bY = RG.banner:GetPoint(1)
    local _, _, _, _, stackedY = BB.ssNotice:GetPoint(1)
    check(stackedY >= bY + 56 and stackedY <= -40,
      "2: Soulstone notice stacks cleanly above active gear banner: bY=" .. tostring(bY) .. " ssY=" .. tostring(stackedY))
    RG.hideBanner()
  end

  -- Anti-spam: repeated aura events while still un-recast must NOT duplicate expiration notice
  local chatAfter = #W.chat
  W.fire("UNIT_AURA", "player")
  run(1)
  check(not hasChat(W, "Soulstone expired", chatAfter + 1), "2: no duplicate expiration chat spam")

  -- Zone notice auto-hides cleanly after display duration
  run(8)
  check(not BB.ssNotice:IsShown(), "2: zone notice auto-hides cleanly")
  clean(W, "2: solo lifecycle")
end

-- ============================================================ 3. Party Healer Default, Modes & /rp ss ==
do
  local wulf, mags, pia = m("Wulf", "WARRIOR"), m("Mags", "MAGE"), m("Pia", "PRIEST")
  local bags = { [0] = { { id = SHARD, count = 2 }, { id = MAJOR_HS, count = 1 }, { id = MAJOR_SS, count = 1 } } }
  local W = mk("Neflock", "WARLOCK", {
    auras = { ["Demon Armor"] = 1800 },
    bags = bags,
    group = { members = { wulf, mags, pia } },
  })
  local B, BB = W.ns.rpBuffs, W.ns.rpBuffBadge

  -- Default healers mode picks Pia
  local pick = B.up(true)
  same(pick.spell, SS_AURA, "3: picks Soulstone Resurrection")
  same(pick.who, "Pia", "3: default healers mode picks Priest Pia")
  same(pick.line, "/use [@party3,help,nodead] item:16896", "3: macro targets party3 with help,nodead")
  same(BB.countText:GetText(), "1", "3: count pill is 1 for single ally Soulstone")

  -- Healer out of range -> waits (ALL_IN_REACH), does NOT silently blow SS on self!
  pia.far = true
  same(B.up(true).why, B.ALL_IN_REACH, "3: healer out of range waits instead of self-casting")
  pia.far = nil

  -- All-DPS party (no healers at all) -> falls back to self!
  W.group = { members = { wulf, mags } }
  same(B.up(true).unit, "player", "3: all-DPS party with no healers falls back to self")
  W.group = { members = { wulf, mags, pia } }

  -- /rp ss pins & modes work; /rp soulstone still speaks RP line
  FakeGame.runSlash(W, "/rp ss Wulf", W.chatBox)
  same(B.getBuffTarget(SS_ID).mode, "pinned", "3: /rp ss Wulf pins Wulf")
  same(B.up(true).who, "Wulf", "3: pinned Wulf is picked")
  FakeGame.runSlash(W, "/rp ss self", W.chatBox)
  same(B.up(true).unit, "player", "3: /rp ss self targets player")
  FakeGame.runSlash(W, "/rp ss clear", W.chatBox)
  same(B.getBuffTarget(SS_ID).mode, "healers", "3: /rp ss clear restores healers default")
  local saidBefore = #(W.said or {})
  FakeGame.runSlash(W, "/rp soulstone", W.chatBox)
  check(#(W.said or {}) == saidBefore + 1, "3: /rp soulstone still speaks RP line")

  -- Cast on Pia -> 30m later expires on Pia -> names Pia in notice & chat
  FakeGame.click(W, BB.overlay, "LeftButton")
  run(0.5)
  check(pia.auras[SS_AURA] == 1800, "3: Pia received Soulstone Resurrection")
  bags[0][#bags[0] + 1] = { id = MAJOR_SS, count = 1 }
  W.fire("BAG_UPDATE_DELAYED")
  run(1795)
  local chatMark = #W.chat
  pia.auras[SS_AURA] = nil
  W.fire("UNIT_AURA", "party3")
  run(6)
  check(hasChat(W, "Pia", chatMark + 1), "3: expiration chat line names Pia")
  check(BB.ssNotice and BB.ssNotice:IsShown(), "3: zone notice shown when ally Soulstone expires")
  check(BB.badge:IsShown() and BB.state.nextPick.who == "Pia", "3: badge queues recast on Pia")
  run(7)
  check(not BB.ssNotice:IsShown(), "3: ally zone notice auto-hides cleanly")
  clean(W, "3: party & /rp ss")
end

-- ============================================================ 4. Early Consumption (Ally Dies Mid-CD) ==
do
  local pia = m("Pia", "PRIEST")
  local bags = { [0] = { { id = SHARD, count = 2 }, { id = MAJOR_HS, count = 1 }, { id = MAJOR_SS, count = 1 } } }
  local W = mk("Kaelock", "WARLOCK", {
    auras = { ["Demon Armor"] = 1800 },
    bags = bags,
    group = { members = { pia } },
  })
  local B, BB = W.ns.rpBuffs, W.ns.rpBuffBadge
  FakeGame.click(W, BB.overlay, "LeftButton")
  run(0.5)
  bags[0][#bags[0] + 1] = { id = MAJOR_SS, count = 1 }
  W.fire("BAG_UPDATE_DELAYED")
  run(600) -- 10 minutes in

  -- Pia dies & consumes Soulstone while 20 minutes remain on item cooldown
  local chatMark = #W.chat
  pia.auras[SS_AURA] = nil
  W.fire("UNIT_AURA", "party1")
  run(1)
  check(not BB.badge:IsShown(), "4: badge stays hidden while item is still on 20m CD")
  check(not hasChat(W, "ready to recast", chatMark + 1), "4: does not falsely say ready while on CD")

  -- 20 minutes later: CD finishes -> alerts "Soulstone Ready" + re-arms badge automatically!
  run(1200)
  check(hasChat(W, "Soulstone", chatMark + 1), "4: alerts when Soulstone cooldown finishes")
  check(BB.ssNotice and BB.ssNotice:IsShown(), "4: zone notice fires when cooldown finishes")
  check(BB.badge:IsShown() and BB.state.nextPick.who == "Pia", "4: badge pops back up on CD completion")
  run(7)
  check(not BB.ssNotice:IsShown(), "4: cooldown-ready zone notice auto-hides cleanly")
  clean(W, "4: early consumption")
end

-- ============================================================ 5. Multi-Healer, 2-Warlock, Lower Rank, Banked ==
do
  -- 5a. Two healers: if another Warlock SS'd Pia and OUR stone is off CD -> we SS Sham!
  local pia, sham = m("Pia", "PRIEST", { auras = { [SS_AURA] = 1500 } }), m("Sham", "SHAMAN")
  local bags = { [0] = { { id = MAJOR_HS, count = 1 }, { id = MAJOR_SS, count = 1 } } }
  local W2 = mk("LockTwo", "WARLOCK", {
    auras = { ["Demon Armor"] = 1800 },
    bags = bags,
    group = { members = { pia, sham } },
  })
  same(W2.ns.rpBuffs.up(true).who, "Sham", "5a: second Warlock skips already-SS'd Pia and picks Sham")

  -- 5b. Once WE cast Soulstone on Sham, even if CD is cleared while Sham still has SS -> stay quiet (don't double-SS!)
  local B2 = W2.ns.rpBuffs
  FakeGame.click(W2, W2.ns.rpBuffBadge.overlay, "LeftButton")
  run(0.5)
  W2.itemCooldowns = {}
  bags[0][#bags[0] + 1] = { id = MAJOR_SS, count = 1 }
  pia.auras[SS_AURA] = nil -- Pia's fell off, Sham still has OUR Soulstone
  W2.fire("BAG_UPDATE_DELAYED")
  run(0.5)
  same(B2.up(true).why, B2.ALL, "5b: our own active Soulstone on Sham keeps Smart Buffs quiet")

  -- 5c. Lower-level Warlock with Lesser Soulstone (16892) uses item:16892
  local Low = mk("LesserLock", "WARLOCK", {
    known = { ["Demon Armor"] = true, ["Create Soulstone (Lesser)"] = true },
    auras = { ["Demon Armor"] = 1800 },
    bags = { [0] = { { id = LESSER_SS, count = 1 } } },
  })
  same(Low.ns.rpBuffs.up(true).line, "/use [@player] item:16892", "5c: uses Lesser Soulstone item:16892")

  -- 5d. Soulstone sitting only in bank is NOT usable in bags
  local Banked = mk("BankLock", "WARLOCK", {
    auras = { ["Demon Armor"] = 1800 },
    bags = { [0] = { { id = MAJOR_HS, count = 1 } } },
    bank = { { id = MAJOR_SS, count = 1 } },
  })
  same(Banked.ns.rpBuffs.up(true).why, Banked.ns.rpBuffs.ALL, "5d: banked Soulstone cannot be /used from bags")
  clean(W2, "5: multi-healer")
end

-- ============================================================ 6. Reload, Toggle, Hidden Icon, Combat & Secrets ==
do
  -- 6a. /reload while Pia already has Soulstone Resurrection -> still detects expiry later!
  local pia = m("Pia", "PRIEST", { auras = { [SS_AURA] = 300 } })
  local W = mk("ReloadLock", "WARLOCK", {
    auras = { ["Demon Armor"] = 1800 },
    bags = { [0] = { { id = MAJOR_HS, count = 1 }, { id = MAJOR_SS, count = 1 } } },
    group = { members = { pia } },
  })
  local B, BB = W.ns.rpBuffs, W.ns.rpBuffBadge
  W.itemCooldowns[MAJOR_SS] = { start = now - 1500, duration = 1800 }
  W.fire("BAG_UPDATE_COOLDOWN")
  run(1)
  local chatMark = #W.chat
  pia.auras[SS_AURA] = nil
  W.fire("UNIT_AURA", "party1")
  run(305)
  check(hasChat(W, "Soulstone", chatMark + 1), "6a: tracks active Soulstone across /reload and alerts on expiry")

  -- 6b. Disabling Soulstone Resurrection in Smart Buffs silences both badge and expiration alerts
  B.setBuffEnabled(SS_ID, false)
  pia.auras[SS_AURA] = 60
  W.fire("UNIT_AURA", "party1")
  run(1)
  local chatOff = #W.chat
  pia.auras[SS_AURA] = nil
  W.fire("UNIT_AURA", "party1")
  run(65)
  check(not BB.badge:IsShown(), "6b: disabled Soulstone hides badge")
  check(not hasChat(W, "Soulstone", chatOff + 1), "6b: disabled Soulstone silences expiration alerts")
  B.setBuffEnabled(SS_ID, true)

  -- 6c. Hidden RP icon (rpIcon = false): chat expiration alert still works
  local Hidden = mk("NoIconLock", "WARLOCK", {
    rpIcon = false,
    auras = { ["Demon Armor"] = 1800, [SS_AURA] = 60 },
    bags = { [0] = { { id = MAJOR_HS, count = 1 }, { id = MAJOR_SS, count = 1 } } },
  })
  run(1)
  local chatHidden = #Hidden.chat
  Hidden.auras[SS_AURA] = nil
  Hidden.fire("UNIT_AURA", "player")
  run(2)
  check(hasChat(Hidden, "Soulstone expired", chatHidden + 1), "6c: expiration alert fires even when RP icon is hidden")

  -- 6d. Combat & 12.0 secret values: zero false expiration, zero taint, zero blocked
  local SECRET = setmetatable({}, {
    __index = function() error("secret value touched") end,
    __lt = function() error("secret value touched") end,
    __concat = function() error("secret value touched") end,
  })
  pia.auras[SS_AURA] = 600
  W.fire("UNIT_AURA", "party1")
  run(1)
  FakeGame.enterCombat(W)
  local origAura = W.env.C_UnitAuras.GetAuraDataByIndex
  W.env.C_UnitAuras.GetAuraDataByIndex = function() return SECRET end
  W.env.issecretvalue = function(v) return rawequal(v, SECRET) end
  local chatCombat = #W.chat
  W.fire("UNIT_AURA", "party1")
  run(5)
  check(not hasChat(W, "Soulstone expired", chatCombat + 1), "6d: secret combat auras do NOT trigger false expiry")
  W.env.C_UnitAuras.GetAuraDataByIndex = origAura
  W.env.issecretvalue = nil
  FakeGame.leaveCombat(W)
  run(1)
  clean(W, "6: reload/combat/secrets")
  clean(Hidden, "6: hidden icon")
end

print("rp-warlock-soulstone: all checks passed")
