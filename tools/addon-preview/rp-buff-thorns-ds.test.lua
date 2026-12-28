-- FantasyForce v1.2.6 Smart Buff: Druid Thorns Default ON + Damage Shield Conflict & Stronger-Spell Auto-Skip TDD Suite
-- (auto-discovered and run by kos.test.ts).
-- Verifies:
-- 1. Druid Mark of the Wild + Thorns default sequence (self & party), refresh=120 cap (no nag at 150s, refreshes at 90s),
--    and user rpBuffRefresh interaction (shorter 60s shrinks window, longer 300s stays capped at 120s).
-- 2. Proactive Damage Shield conflicts (Fire Shield, Crystal Spire): cleanly skipped in B.read/B.pick/B.up/RpBuffBadge,
--    immediately offered when DS fades; stacking shields (Retribution Aura, Lightning Shield, Blessing of Sanctuary,
--    Holy Shield, Oil of Immolation, Nature's Grasp) still receive Thorns.
-- 3. Reactive "A more powerful spell is already active" (SPELL_FAILED_AURA_BOUNCED):
--    - Both text message AND numeric messageType via GetGameMessageInfo("SPELL_FAILED_AURA_BOUNCED") + secret() safety.
--    - Both in-click (B.watching) AND post-click (B.sentPick within B.IN_FLIGHT).
--    - Suppresses retries past the 5s SKIP window for both missing Thorns (unknown custom DS) and < refresh Thorns
--      (stronger same-name Thorns), returning "All buffed." (away = false) and immediately advancing/hiding the badge.
--    - Does NOT prematurely unblock when unrelated short HoTs (12s Rejuvenation) or standard raid buffs drop off.
--    - DOES immediately unblock when the blocking unknown DS drops off, when stronger same-name Thorns drops off,
--      when the target dies, or after B.STRONGER_SKIP (180s) expires.
--    - Also respected by B.groupFor, B.selfPick, and evalSelfEntry.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798500000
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

local LANDS = {
  ["Mark of the Wild"] = 1800,
  ["Gift of the Wild"] = 3600,
  ["Thorns"] = 600,
  ["Power Word: Fortitude"] = 1800,
  ["Prayer of Fortitude"] = 3600,
  ["Mage Armor"] = 1800,
}

local function mk(name, class, opts)
  opts = opts or {}
  timers = {}
  local c
  local o = {
    name = name,
    class = class,
    race = opts.race or { "Tauren", "Tauren" },
    faction = opts.faction or "Horde",
    sources = SOURCES,
    db = opts.db or {},
    charDB = opts.charDB or { rpVoice = { voice = "jovial" }, rpIcon = true, rpRest = 0 },
    known = opts.known or {},
    bags = opts.bags,
    bank = opts.bank,
    talents = opts.talents,
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
    onCast = function(spell, unit)
      if opts.onCastHook then
        local handled = opts.onCastHook(c, spell, unit)
        if handled then return end
      end
      local secs = LANDS[spell]
      if not secs or c.miss then return end
      local m = c.unit(unit or "target") or c.unit("player")
      if not m then return end
      if m.me then
        c.auras = c.auras or {}
        c.auras[spell] = secs
      else
        m.auras = m.auras or {}
        m.auras[spell] = secs
      end
    end,
  }
  c = FakeGame.newClient(o)
  c.group = opts.group
  c.auras = opts.auras or {}
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

-- ============================================================ 1. Druid MotW + Thorns Default & refresh=120 ==
do
  local party = { members = {
    { name = "Grom", class = "WARRIOR", auras = {} },
    { name = "Sylvi", class = "PRIEST", auras = {} },
  } }
  local D = mk("Malfurion", "DRUID", {
    known = { ["Mark of the Wild"] = true, ["Thorns"] = true },
    group = party,
  })
  local B, BB = D.ns.rpBuffs, D.ns.rpBuffBadge
  local ov = BB.overlay

  -- Default sequence: Mark of the Wild (self -> Grom -> Sylvi), then Thorns (self -> Grom -> Sylvi) -> All buffed!
  local expected = {
    { "Mark of the Wild", "Malfurion" },
    { "Mark of the Wild", "Grom" },
    { "Mark of the Wild", "Sylvi" },
    { "Thorns", "Malfurion" },
    { "Thorns", "Grom" },
    { "Thorns", "Sylvi" },
  }
  for idx, exp in ipairs(expected) do
    local p = B.up(true)
    check(p and p.spell == exp[1] and p.who == exp[2],
      string.format("Step %d: expected %s on %s, got %s on %s", idx, exp[1], exp[2], tostring(p and p.spell), tostring(p and p.who)))
    if exp[1] == "Thorns" then
      check(BB.badge and BB.badge:IsShown() and BB.badge.icon:GetTexture() == "Interface\\Icons\\Spell_Nature_Thorns",
        "Badge displays Thorns icon on step " .. idx)
    end
    FakeGame.click(D, ov, "LeftButton")
    run(2.1)
  end
  check(B.up(true).why == B.ALL, "After MotW + Thorns on self & party: All buffed.")
  check(not BB.badge:IsShown(), "Badge hides once MotW + Thorns are up on everyone")

  -- refresh=120 cap: 150s left does NOT nag, 90s left DOES refresh!
  party.members[1].auras["Thorns"] = 150
  BB.refresh()
  check(B.up(true).why == B.ALL, "Thorns at 150s left (> 120s refresh) does not nag")
  check(not BB.badge:IsShown(), "Badge stays hidden at 150s left on Thorns")

  party.members[1].auras["Thorns"] = 90
  BB.refresh()
  local p90 = B.up(true)
  check(p90 and p90.spell == "Thorns" and p90.who == "Grom",
    "Thorns at 90s left (< 120s refresh) refreshes on Grom")
  check(BB.badge:IsShown(), "Badge shows for Thorns refresh at 90s left")

  -- Shorter user rpBuffRefresh (60s) shrinks Thorns refresh window; longer (300s) stays capped at 120s!
  B.setRefreshSeconds(60)
  check(B.up(true).why == B.ALL, "With rpBuffRefresh=60s, 90s Thorns does not nag")
  party.members[1].auras["Thorns"] = 45
  check(B.up(true).spell == "Thorns", "With rpBuffRefresh=60s, 45s Thorns refreshes")
  B.setRefreshSeconds(300)
  party.members[1].auras["Thorns"] = 150
  check(B.up(true).why == B.ALL, "With rpBuffRefresh=300s, Thorns stays capped at 120s (150s does not nag)")
  B.setRefreshSeconds(180)
  check(#D.blocked == 0 and #FakeGame.tainted(D) == 0, "Section 1: zero blocked, zero taint")
end

-- ============================================================ 2. Proactive DS Conflicts vs Stacking Shields ==
do
  local party = { members = {
    { name = "Alice", class = "WARLOCK", auras = { ["Mark of the Wild"] = 1800, ["Fire Shield"] = 180 } },
    { name = "Bob", class = "WARRIOR", auras = { ["Mark of the Wild"] = 1800, ["Crystal Spire"] = 600 } },
    { name = "Carol", class = "PALADIN", auras = { ["Mark of the Wild"] = 1800, ["Retribution Aura"] = 0, ["Blessing of Sanctuary"] = 300, ["Holy Shield"] = 10 } },
    { name = "Dave", class = "SHAMAN", auras = { ["Mark of the Wild"] = 1800, ["Lightning Shield"] = 600, ["Oil of Immolation"] = 15, ["Nature's Grasp"] = 45 } },
  } }
  local D = mk("Hamuul", "DRUID", {
    known = { ["Mark of the Wild"] = true, ["Thorns"] = true },
    group = party,
    auras = { ["Mark of the Wild"] = 1800, ["Thorns"] = 600 },
  })
  local B, BB = D.ns.rpBuffs, D.ns.rpBuffBadge

  -- Alice (Fire Shield) and Bob (Crystal Spire) are proactively blocked; Carol (Ret Aura/Sanctuary/Holy Shield)
  -- and Dave (Lightning Shield/Oil of Immolation/Nature's Grasp) MUST still receive Thorns!
  local rAlice = B.read("party1", D.ns.RpClasses.BUFFS["Thorns"], "Thorns")
  local rBob = B.read("party2", D.ns.RpClasses.BUFFS["Thorns"], "Thorns")
  check(rAlice and rAlice.blocked == true and rAlice.need == false and rAlice.left == nil,
    "Fire Shield proactively sets r.blocked=true, r.need=false, r.left=nil")
  check(rBob and rBob.blocked == true and rBob.need == false and rBob.left == nil,
    "Crystal Spire proactively sets r.blocked=true, r.need=false, r.left=nil")

  BB.refresh()
  check(BB.badge:IsShown() and BB.countText:GetText() == "2",
    "Badge counts only Carol & Dave (2), skipping Fire Shield & Crystal Spire: got " .. tostring(BB.countText:GetText()))

  local p1 = B.up(true)
  check(p1 and p1.spell == "Thorns" and p1.who == "Carol",
    "Skips Alice (Fire Shield) & Bob (Crystal Spire), casts Thorns on Carol (Retribution Aura): " .. tostring(p1 and p1.who))
  party.members[3].auras["Thorns"] = 600

  local p2 = B.up(true)
  check(p2 and p2.spell == "Thorns" and p2.who == "Dave",
    "Casts Thorns on Dave (Lightning Shield stacks with Thorns): " .. tostring(p2 and p2.who))
  party.members[4].auras["Thorns"] = 600

  -- Only Alice (Fire Shield) and Bob (Crystal Spire) lack Thorns -> cleanly All buffed (away=false) & badge hides!
  local pDone = B.pick({ spell = "Thorns" }, nil, true)
  check(pDone and pDone.line == nil and pDone.away == false and pDone.why == "Everyone has Thorns.",
    "With only DS-conflicted allies left: Everyone has Thorns (away=false), got " .. tostring(pDone and pDone.why))
  check(B.up(true).why == B.ALL, "B.up() returns All buffed when remaining allies have Fire Shield / Crystal Spire")
  BB.refresh()
  check(not BB.badge:IsShown(), "Badge hides when only Fire Shield / Crystal Spire allies lack Thorns")

  -- As soon as Fire Shield fades from Alice -> Smart Buff immediately offers Thorns on Alice!
  party.members[1].auras["Fire Shield"] = nil
  BB.refresh()
  local pAlice = B.up(true)
  check(pAlice and pAlice.spell == "Thorns" and pAlice.who == "Alice",
    "Once Fire Shield fades, Smart Buff immediately offers Thorns on Alice")
  check(BB.badge:IsShown() and BB.countText:GetText() == "1",
    "Badge immediately reappears with count 1 when Fire Shield fades")
  check(#D.blocked == 0 and #FakeGame.tainted(D) == 0, "Section 2: zero blocked, zero taint")
end

-- ============================================================ 3. Reactive Stronger-Spell (SPELL_FAILED_AURA_BOUNCED) ==
do
  -- 3a. In-click (B.watching) text error on unknown custom DS ("Molten Carapace" 300s) + short HoT ("Rejuvenation" 12s)
  --     + standard raid buff ("Power Word: Fortitude" 1800s)
  local party = { members = {
    { name = "Alice", class = "WARRIOR", auras = {
      ["Mark of the Wild"] = 1800,
      ["Power Word: Fortitude"] = 1800,
      ["Rejuvenation"] = 12,
      ["Molten Carapace"] = 300,
    } },
    { name = "Bob", class = "WARRIOR", auras = { ["Mark of the Wild"] = 1800 } },
  } }
  local bounceInClick = true
  local D = mk("Naralex", "DRUID", {
    known = { ["Mark of the Wild"] = true, ["Thorns"] = true },
    group = party,
    auras = { ["Mark of the Wild"] = 1800, ["Thorns"] = 600 },
    onCastHook = function(c, spell, unit)
      if bounceInClick and spell == "Thorns" and c.env.UnitName(unit or "target") == "Alice" then
        c.fire("UI_ERROR_MESSAGE", 0, "A more powerful spell is already active.")
        return true
      end
      return false
    end,
  })
  local B, BB = D.ns.rpBuffs, D.ns.rpBuffBadge
  local ov = BB.overlay

  BB.refresh()
  check(BB.badge:IsShown() and BB.countText:GetText() == "2", "Before bounce: badge counts Alice & Bob (2)")

  -- Click 1 targets Alice -> client rejects in-click during B.watching with "A more powerful spell is already active."
  FakeGame.click(D, ov, "LeftButton")
  check(B.strongerBlocked["Thorns|Alice"] ~= nil, "In-click bounce records B.strongerBlocked['Thorns|Alice']")
  check(B.triedAt["Thorns|Alice"] == nil, "In-click stronger bounce does NOT overwrite with 5s SKIP triedAt")
  check(BB.badge:IsShown() and BB.countText:GetText() == "1",
    "Badge immediately drops to 1 (Bob) after Alice bounces: got " .. tostring(BB.countText:GetText()))

  -- Advance 10s (past 5s SKIP window) -> Alice MUST STILL be skipped!
  run(10)
  local pNext = B.up(true)
  check(pNext and pNext.spell == "Thorns" and pNext.who == "Bob",
    "Past 5s SKIP window, Alice stays suppressed and Smart Buff picks Bob: " .. tostring(pNext and pNext.who))

  -- Buff Bob -> now only Alice (stronger-blocked) remains -> All buffed (away=false) and badge hides!
  FakeGame.click(D, ov, "LeftButton")
  run(2.1)
  local pAll = B.pick({ spell = "Thorns" }, nil, true)
  check(pAll and pAll.line == nil and pAll.away == false and pAll.why == "Everyone has Thorns.",
    "After Bob buffed, Alice suppressed -> Everyone has Thorns (away=false)")
  check(B.up(true).why == B.ALL, "B.up() returns All buffed (not All in reach buffed)")
  check(not BB.badge:IsShown(), "Badge hides immediately when only stronger-blocked ally remains")

  -- Dropping short 12s HoT (Rejuvenation) and standard raid buff (Fortitude) MUST NOT prematurely unblock Alice!
  party.members[1].auras["Rejuvenation"] = nil
  party.members[1].auras["Power Word: Fortitude"] = nil
  BB.refresh()
  check(B.up(true).why == B.ALL and not BB.badge:IsShown(),
    "Dropping short HoT (Rejuvenation) & standard raid buff (Fortitude) must NOT unblock Alice while Molten Carapace is active")

  -- Dropping the blocking unknown DS ("Molten Carapace") IMMEDIATELY unblocks Alice!
  party.members[1].auras["Molten Carapace"] = nil
  BB.refresh()
  local pUnblocked = B.up(true)
  check(pUnblocked and pUnblocked.spell == "Thorns" and pUnblocked.who == "Alice",
    "Dropping Molten Carapace immediately unblocks Alice for Thorns")
  check(BB.badge:IsShown() and BB.countText:GetText() == "1",
    "Badge immediately reappears when Molten Carapace drops off")

  -- 3b. Post-click server bounce via numeric messageType + GetGameMessageInfo("SPELL_FAILED_AURA_BOUNCED")
  --     with localized German text within B.IN_FLIGHT, PLUS secret() value safety!
  bounceInClick = false
  D.env.GetGameMessageInfo = function(id)
    if id == 77 then return "SPELL_FAILED_AURA_BOUNCED" end
    return nil
  end
  party.members[1].auras["Custom Forever DS"] = 240
  D.miss = true -- simulate cast sent to server, aura didn't land yet
  FakeGame.click(D, ov, "LeftButton")
  D.miss = false
  check(B.sentPick ~= nil and B.sentPick.who == "Alice", "Post-click cast records B.sentPick for Alice")
  run(0.3) -- within B.IN_FLIGHT (2s)
  D.fire("UI_ERROR_MESSAGE", 77, "Ein maechtigerer Zauber ist bereits aktiv.")
  check(B.strongerBlocked["Thorns|Alice"] ~= nil,
    "Post-click GetGameMessageInfo(77)=='SPELL_FAILED_AURA_BOUNCED' marks B.strongerBlocked")
  check(B.sentPick == nil and B.triedAt["Thorns|Alice"] == nil,
    "Post-click bounce clears B.sentPick and B.triedAt")
  check(not BB.badge:IsShown(), "Post-click bounce calls refreshBadge() and immediately hides badge")
  check(B.up(true).why == B.ALL, "Post-click bounce cleanly returns All buffed")

  -- Secret UI_ERROR_MESSAGE args must NEVER error!
  local SEC = {}
  local prevSec = D.env.issecretvalue
  D.env.issecretvalue = function(v) return v == SEC end
  D.fire("UI_ERROR_MESSAGE", SEC, SEC)
  D.env.issecretvalue = prevSec

  -- 3c. Stronger same-name Thorns (< refresh, e.g. 90s left) on target:
  --     suppressed past 5s SKIP, immediately unblocked when stronger Thorns falls off!
  party.members[1].auras["Custom Forever DS"] = nil
  party.members[1].auras["Thorns"] = 90
  B.strongerBlocked["Thorns|Alice"] = nil
  BB.refresh()
  check(B.up(true).spell == "Thorns" and B.up(true).who == "Alice", "90s left Thorns triggers refresh pick")
  bounceInClick = true
  FakeGame.click(D, ov, "LeftButton")
  bounceInClick = false
  check(B.strongerBlocked["Thorns|Alice"] and B.strongerBlocked["Thorns|Alice"].hadSame == true,
    "Bounce on < refresh stronger Thorns sets hadSame=true")
  run(15) -- well past 5s SKIP
  party.members[1].auras["Thorns"] = 75
  BB.refresh()
  check(B.up(true).why == B.ALL and not BB.badge:IsShown(),
    "Stronger same-name Thorns (< refresh) stays suppressed past 5s SKIP and hides badge")
  party.members[1].auras["Thorns"] = nil
  BB.refresh()
  check(B.up(true).spell == "Thorns" and B.up(true).who == "Alice",
    "Once stronger same-name Thorns drops off, Alice immediately unblocks")

  -- 3d. Fallback STRONGER_SKIP (180s) TTL & Target Death unblocking!
  -- Target has NO >45s non-standard candidates (only Mark of the Wild) -> relies on death or 180s TTL
  party.members[1].auras = { ["Mark of the Wild"] = 1800 }
  bounceInClick = true
  FakeGame.click(D, ov, "LeftButton")
  bounceInClick = false
  check(B.strongerBlocked["Thorns|Alice"] ~= nil and #B.strongerBlocked["Thorns|Alice"].candidates == 0,
    "No >45s non-standard auras yields empty candidate list (falls back to 180s TTL / death)")
  run(170)
  check(B.up(true).why == B.ALL, "At 170s (< 180s STRONGER_SKIP), Alice stays suppressed")
  run(15) -- total 185s >= 180s
  check(B.up(true).spell == "Thorns" and B.up(true).who == "Alice",
    "At 185s (>= 180s STRONGER_SKIP), fallback TTL expires and retries Alice")

  -- Target death immediately clears strongerBlocked
  bounceInClick = true
  FakeGame.click(D, ov, "LeftButton")
  bounceInClick = false
  check(B.strongerBlocked["Thorns|Alice"] ~= nil, "Alice marked strongerBlocked again")
  party.members[1].dead = true
  local rDead = B.read("party1", D.ns.RpClasses.BUFFS["Thorns"], "Thorns")
  check(B.isStrongerBlocked("Thorns", rDead, D.ns.RpClasses.BUFFS["Thorns"]) == false,
    "Target death immediately clears B.strongerBlocked")
  check(B.strongerBlocked["Thorns|Alice"] == nil, "strongerBlocked entry deleted on target death")
  party.members[1].dead = nil
  check(B.up(true).spell == "Thorns" and B.up(true).who == "Alice",
    "After resurrecting from death, Alice immediately receives Thorns")
  check(#D.blocked == 0 and #FakeGame.tainted(D) == 0, "Section 3a-3d: zero blocked, zero taint")
end

-- ============================================================ 4. B.groupFor, B.selfPick & evalSelfEntry Integration ==
do
  -- 4a. B.groupFor skips stronger-blocked teammates so a 3-person party with 1 stronger-blocked ally
  --     does NOT waste a Sacred Candle on Prayer of Fortitude (only 1 actual needer left < 2)!
  local party = { members = {
    { name = "Tank", class = "WARRIOR", auras = { ["Power Word: Fortitude"] = 120 } },
    { name = "Rogue", class = "ROGUE", auras = {} },
  } }
  local P = mk("Velen", "PRIEST", {
    known = { ["Power Word: Fortitude"] = true, ["Prayer of Fortitude"] = true },
    group = party,
    bags = { [0] = { { id = 17029, count = 10 } } },
    auras = { ["Power Word: Fortitude"] = 1800 },
  })
  local PB = P.ns.rpBuffs
  -- Without stronger block: Tank (<180s) + Rogue (missing) = 2 of 3 in-range; with 2 needed out of 3 (< GROUP_AT=3)
  -- Wait: add 3rd party member needing it so without block inRangeNeed=3 -> Prayer; with Tank blocked inRangeNeed=2 -> single!
  party.members[3] = { name = "Hunter", class = "HUNTER", auras = {} }
  local pBefore = PB.pick({ spell = "Power Word: Fortitude" }, nil, true)
  check(pBefore and pBefore.spell == "Prayer of Fortitude" and pBefore.group == true,
    "With 3 needing Fortitude, upgrades to Prayer of Fortitude: " .. tostring(pBefore and pBefore.spell))
  -- Mark Tank as stronger-blocked -> only 2 of 4 in-range need it (< GROUP_AT=3) -> casts single Fortitude!
  PB.markStronger({ base = "Power Word: Fortitude", who = "Tank", unit = "party1" })
  local pAfter = PB.pick({ spell = "Power Word: Fortitude" }, nil, true)
  check(pAfter and pAfter.spell == "Power Word: Fortitude" and pAfter.group == false,
    "With Tank stronger-blocked, B.groupFor skips Tank and avoids Prayer of Fortitude: " .. tostring(pAfter and pAfter.spell))

  -- 4b. B.selfPick and evalSelfEntry skip stronger-blocked self-buff
  local M = mk("Khadgar", "MAGE", {
    known = { ["Mage Armor"] = true },
    talents = { 32, 16, 3 },
    auras = { ["Mage Armor"] = 90 },
  })
  local MB = M.ns.rpBuffs
  check(MB.selfPick() and MB.selfPick().spell == "Mage Armor", "Before stronger block: B.selfPick offers Mage Armor")
  check(MB.up().spell == "Mage Armor", "Before stronger block: evalSelfEntry/B.up offers Mage Armor")
  MB.markStronger({ base = "Mage Armor", who = "Khadgar", unit = "player" })
  check(MB.selfPick() == nil, "After stronger block: B.selfPick skips Mage Armor")
  check(MB.up().why == MB.ALL, "After stronger block: evalSelfEntry/B.up skips Mage Armor and returns All buffed")
  check(#P.blocked == 0 and #FakeGame.tainted(P) == 0 and #M.blocked == 0 and #FakeGame.tainted(M) == 0,
    "Section 4: zero blocked, zero taint")
end
