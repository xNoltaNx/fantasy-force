-- FantasyForce Floating RP Icon Smart-Buff Badge TDD Suite (run by kos.test.ts).
-- Verifies RpBuffBadge.lua end-to-end:
-- 1. Multi-class live smart-buff scanning (Mage self + party + Arcane Brilliance group upgrade + <3m default refresh,
--    Priest, Druid, Paladin kin deduplication, Shaman, Warlock; Warrior & Rogue hidden matching RpBuffs B.up).
-- 2. Visual corner ability-icon badge, exact spell texture + fallback, class-colored rim glow & breathing pulse,
--    count pill ("!" for self-only, numeric count for multi-slot), and rich hover tooltip breakdown + RP icon hook.
-- 3. 1-click combat-safe secure cast on FantasyForceRpBuffBadgeCast (PreClick -> macro -> PostClick -> B.upDone),
--    advancing smoothly through each unbuffed party member and hiding completely once all buffed (0 idle CPU!).
-- 4. Event-driven 0.20s debounced refresh, BB.setEnabled/isEnabled persistence, main RP icon click preservation.
-- 5. Strict combat safety: ZERO SecureActionButtonTemplate descendants or anchors on FantasyForceRpIcon/BB.badge,
--    PLAYER_REGEN_DISABLED hides overlay & dims badge with "Available after combat", PLAYER_REGEN_ENABLED re-arms,
--    drag re-sync, issecretvalue guards, zero taint, zero blocked, zero UISpecialFrames.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()

local SOURCES = {}
local hasBadge = false
for i, name in ipairs(ADDON_FILES) do
  SOURCES[#SOURCES + 1] = { name = name, src = ADDON_SOURCES[i] }
  if name == "RpBuffBadge.lua" then hasBadge = true end
end

local now = 1796000000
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
  ["Arcane Intellect"] = 1800,
  ["Arcane Brilliance"] = 3600,
  ["Power Word: Fortitude"] = 1800,
  ["Prayer of Fortitude"] = 3600,
  ["Divine Spirit"] = 1800,
  ["Mage Armor"] = 1800,
  ["Ice Armor"] = 1800,
  ["Frost Armor"] = 1800,
  ["Inner Fire"] = 600,
  ["Demon Armor"] = 1800,
  ["Demon Skin"] = 1800,
  ["Lightning Shield"] = 600,
  ["Mark of the Wild"] = 1800,
  ["Gift of the Wild"] = 3600,
  ["Omen of Clarity"] = 600,
  ["Aspect of the Hawk"] = 0,
  ["Trueshot Aura"] = 0,
  ["Battle Shout"] = 120,
  ["Devotion Aura"] = 0,
  ["Righteous Fury"] = 1800,
  ["Blessing of Kings"] = 300,
  ["Blessing of Wisdom"] = 300,
  ["Blessing of Might"] = 300,
}

local function mk(name, class, opts)
  opts = opts or {}
  timers = {}
  local c
  local o = {
    name = name,
    class = class,
    race = opts.race or { "Troll", "Troll" },
    faction = opts.faction or "Horde",
    sources = SOURCES,
    db = opts.db or {},
    charDB = opts.charDB or { rpVoice = { voice = "jovial" }, rpIcon = opts.showIcon ~= false, rpRest = 0 },
    known = opts.known,
    noMana = opts.noMana,
    spellTextures = opts.spellTextures,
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
      local secs = LANDS[spell]
      if not secs or c.miss then return end
      if spell == "Arcane Brilliance" or spell == "Prayer of Fortitude" or spell == "Gift of the Wild" then
        c.auras = c.auras or {}
        c.auras[spell] = secs
        for _, m in ipairs((c.group and c.group.members) or {}) do
          if not m.far and not m.dead then
            m.auras = m.auras or {}
            m.auras[spell] = secs
          end
        end
        return
      end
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
  if not hasBadge then
    local fn = assert(loadfile("addon/FantasyForce/RpBuffBadge.lua", "t", c.env))
    fn("FantasyForce", c.ns)
  end
  c.group = opts.group
  c.auras = opts.auras or {}
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  run(1)
  return c
end

local function tick(c, sec)
  local steps = math.max(1, math.floor(sec * 30 + 0.5))
  for _ = 1, steps do
    run(sec / steps)
    FakeGame.update(c, sec / steps)
  end
end

local function tipLines(c)
  local out = {}
  if c.tooltip._text and c.tooltip._text ~= "" then out[#out + 1] = c.tooltip._text end
  for _, l in ipairs(c.tooltip._lines or {}) do out[#out + 1] = tostring(l) end
  return table.concat(out, "\n")
end

local function collectDescendants(root)
  local set, list = {}, {}
  local function walk(f)
    if not f or set[f] then return end
    set[f] = true
    list[#list + 1] = f
    for _, ch in ipairs(f._children or {}) do walk(ch) end
  end
  walk(root)
  return set, list
end

local function auditCleanTree(c, root, label)
  check(root ~= nil, label .. ": root frame must exist")
  local descSet, descList = collectDescendants(root)
  for _, node in ipairs(descList) do
    check(not rawget(node, "_secure"), label .. ": found forbidden SecureActionButtonTemplate descendant: "
      .. tostring(rawget(node, "_name") or node._kind))
  end
  for _, f in pairs(c.frames) do
    if rawget(f, "_secure") then
      for _, pt in ipairs(f._points or {}) do
        check(not (pt.rel and descSet[pt.rel]),
          label .. ": forbidden secure anchor from " .. tostring(rawget(f, "_name") or "secure")
          .. " onto " .. tostring(pt.rel and rawget(pt.rel, "_name") or "descendant"))
      end
    end
  end
end

-- ============================================================================
-- 1. MAGE: SELF-BUFF + PARTY OF 3 + EXACT ICON + CLASS GLOW + TOOLTIP + 1-CLICK
-- ============================================================================
do
  local group = {
    members = {
      { name = "Garrosh", class = "WARRIOR" },
      { name = "Sylvi", class = "PRIEST" },
      { name = "Thrall", class = "SHAMAN" },
    },
  }
  local Z = mk("Jaina", "MAGE", {
    known = { ["Ice Armor"] = true, ["Frost Armor"] = true, ["Arcane Intellect"] = true },
    talents = { 0, 10, 41 }, -- Frost -> Ice Armor
    group = group,
    spellTextures = {
      ["Ice Armor"] = "Interface\\Icons\\Spell_Frost_FrostArmor02",
      ["Arcane Intellect"] = "Interface\\Icons\\Spell_Holy_MagicalSentry",
    },
  })
  local BB = Z.ns.rpBuffBadge
  check(type(BB) == "table", "ns.rpBuffBadge module must load")
  local icon = Z.env.FantasyForceRpIcon
  check(icon ~= nil and icon:IsShown(), "FantasyForceRpIcon should be shown")
  check(BB.badge ~= nil and BB.badge:IsShown(), "BB.badge must be shown when buffs are needed")
  check(BB.glow ~= nil and BB.glow:IsShown(), "BB.glow must be shown when buffs are needed")

  -- Verify structured scan output
  local st = BB.scan()
  check(st ~= nil, "BB.scan() should return summary when buffs needed")
  check(st.spellName == "Ice Armor", "Frost Mage self-buff first: expected Ice Armor, got " .. tostring(st.spellName))
  check(st.nextLine == "/cast [@player] Ice Armor", "exact macro line: " .. tostring(st.nextLine))
  check(st.nextPick and st.nextPick.spell == "Ice Armor" and st.nextPick.unit == "player", "nextPick populated")
  check(st.spellIcon == "Interface\\Icons\\Spell_Frost_FrostArmor02", "exact spell icon: " .. tostring(st.spellIcon))
  check(st.classFile == "MAGE", "classFile MAGE")
  check(st.classColor and math.abs(st.classColor.r - 0.25) < 0.02 and math.abs(st.classColor.b - 0.92) < 0.02,
    "Mage classColor from RAID_CLASS_COLORS")
  check(st.missingTotal == 4, "missingTotal = 1 Ice Armor + 3 Arcane Intellect (skips Warrior), got " .. tostring(st.missingTotal))
  check(#st.needs == 2, "two distinct needed abilities (Ice Armor + Arcane Intellect), got " .. tostring(#st.needs))
  check(st.needs[1].spell == "Ice Armor" and st.needs[1].isSelf == true and st.needs[1].count == 1
    and st.needs[1].targets[1] == "You", "needs[1] is Ice Armor on You")
  check(st.needs[2].spell == "Arcane Intellect" and st.needs[2].isSelf == false and st.needs[2].count == 3,
    "needs[2] is Arcane Intellect for 3 mana users")

  -- Visuals: badge icon texture, count pill, class-tinted breathing glow
  check(BB.badge.icon:GetTexture() == "Interface\\Icons\\Spell_Frost_FrostArmor02",
    "badge displays Ice Armor texture")
  check(BB.countText:GetText() == "4", "count pill displays 4, got " .. tostring(BB.countText:GetText()))
  check(BB.badge:GetScript("OnUpdate") ~= nil, "breathing pulse OnUpdate runs while buff needed")

  -- Verify smooth breathing throb: expands & contracts child textures + halos cleanly while keeping badge frame 24x24 (scale 1, zero overlay drift)
  local iconSz = Z.ns.rpWheel.ICON or 48
  local restBg = BB.BADGE_SIZE
  local restIc = BB.ICON_SIZE
  local restPg = BB.BADGE_SIZE * 1.05
  local restGlow = iconSz * 1.72
  local restRing = iconSz * 1.12
  local ov = Z.env.FantasyForceRpBuffBadgeCast
  check(ov ~= nil and ov:IsShown(), "FantasyForceRpBuffBadgeCast overlay must be shown out of combat")
  check(ov:GetParent() == Z.env.UIParent, "overlay must live strictly on UIParent")
  check(BB.badge.pulseGlow ~= nil and BB.badge.pulseGlow:IsShown(), "badge.pulseGlow additive halo must be shown while pulsing")
  check(BB.badge.pulseGlow._blend == "ADD", "badge.pulseGlow uses ADD blend mode")
  check(BB.badge.pulseGlow._layer == "BACKGROUND" and BB.badge.pulseGlow._sublevel == -1,
    "badge.pulseGlow sits on BACKGROUND sublevel -1 behind badge")
  check(BB.badge.pulseGlow._vertex ~= nil, "badge.pulseGlow is tinted with class glow color")
  for _, part in ipairs({ "icon", "ring", "bg", "pulseGlow" }) do
    local t = BB.badge[part]
    check(t._filter ~= "TRILINEAR" and t._snap == false and t._snapBias == 0, "badge." .. part .. " draws smooth without TRILINEAR")
  end

  local minA, maxA = 2, -1
  local minRingA, maxRingA = 2, -1
  local minPgA, maxPgA = 2, -1
  local maxBgW, maxIcW, maxRingBadgeW, maxPgW, maxGlowW, maxGlowRingW = 0, 0, 0, 0, 0, 0
  local minBgAfterPeak, minGlowAfterPeak = 999, 999
  local peaked = false
  local bxStart, byStart = BB.badge:GetCenter()
  for _ = 1, 45 do
    tick(Z, 0.05)
    local a = BB.glow:GetAlpha()
    local ra = BB.glowRing:GetAlpha()
    local pga = BB.badge.pulseGlow:GetAlpha()
    if a < minA then minA = a end
    if a > maxA then maxA = a end
    if ra < minRingA then minRingA = ra end
    if ra > maxRingA then maxRingA = ra end
    if pga < minPgA then minPgA = pga end
    if pga > maxPgA then maxPgA = pga end

    local bgW = BB.badge.bg:GetWidth()
    local icW = BB.badge.icon:GetWidth()
    local brW = BB.badge.ring:GetWidth()
    local pgW = BB.badge.pulseGlow:GetWidth()
    local glW = BB.glow:GetWidth()
    local grW = BB.glowRing:GetWidth()
    if bgW > maxBgW then maxBgW = bgW end
    if icW > maxIcW then maxIcW = icW end
    if brW > maxRingBadgeW then maxRingBadgeW = brW end
    if pgW > maxPgW then maxPgW = pgW end
    if glW > maxGlowW then maxGlowW = glW end
    if grW > maxGlowRingW then maxGlowRingW = grW end
    if bgW > restBg * 1.10 then peaked = true end
    if peaked then
      if bgW < minBgAfterPeak then minBgAfterPeak = bgW end
      if glW < minGlowAfterPeak then minGlowAfterPeak = glW end
    end

    -- Badge frame itself NEVER scales or resizes (keeps UIParent secure overlay pixel-aligned)
    local bw, bh = BB.badge:GetSize()
    check(bw == BB.BADGE_SIZE and bh == BB.BADGE_SIZE, "badge frame stays locked at 24x24 during throb")
    check(BB.badge:GetScale() == 1, "badge frame scale stays strictly 1 during throb")
    local bxNow, byNow = BB.badge:GetCenter()
    local oxNow, oyNow = ov:GetCenter()
    check(math.abs(bxNow - bxStart) <= 0.01 and math.abs(byNow - byStart) <= 0.01
      and math.abs(bxNow - oxNow) <= 1 and math.abs(byNow - oyNow) <= 1,
      "badge and secure overlay experience zero drift during throb")
  end
  check(minA >= BB.PULSE_MIN - 0.01 and maxA <= BB.PULSE_MAX + 0.01 and (maxA - minA) > 0.50,
    string.format("glow pulse must breathe cleanly in [%.2f, %.2f], got [%.3f, %.3f]", BB.PULSE_MIN, BB.PULSE_MAX, minA, maxA))
  check(minRingA >= 0.34 and maxRingA <= 0.97 and (maxRingA - minRingA) > 0.45,
    string.format("glowRing alpha breathes in [0.35, 0.96], got [%.3f, %.3f]", minRingA, maxRingA))
  check(minPgA >= 0.11 and maxPgA <= 0.61 and (maxPgA - minPgA) > 0.35,
    string.format("badge.pulseGlow alpha breathes in [0.12, 0.60], got [%.3f, %.3f]", minPgA, maxPgA))
  check(maxBgW > restBg * 1.12 and maxBgW <= restBg * 1.135,
    string.format("badge.bg throbs up to ~1.13x (%.2f), got %.2f", restBg * 1.13, maxBgW))
  check(maxRingBadgeW > restBg * 1.12 and maxRingBadgeW <= restBg * 1.135,
    string.format("badge.ring throbs up to ~1.13x (%.2f), got %.2f", restBg * 1.13, maxRingBadgeW))
  check(maxIcW > restIc * 1.12 and maxIcW <= restIc * 1.135,
    string.format("badge.icon throbs up to ~1.13x (%.2f), got %.2f", restIc * 1.13, maxIcW))
  check(maxPgW > BB.BADGE_SIZE * 1.48 and maxPgW <= BB.BADGE_SIZE * 1.505,
    string.format("badge.pulseGlow expands up to 1.50x (%.2f), got %.2f", BB.BADGE_SIZE * 1.50, maxPgW))
  check(maxGlowW > iconSz * 2.15 and maxGlowW <= iconSz * 2.185,
    string.format("BB.glow expands up to 2.18x (%.2f), got %.2f", iconSz * 2.18, maxGlowW))
  check(maxGlowRingW > iconSz * 1.23 and maxGlowRingW <= iconSz * 1.245,
    string.format("BB.glowRing expands up to 1.24x (%.2f), got %.2f", iconSz * 1.24, maxGlowRingW))
  check(peaked and minBgAfterPeak < restBg * 1.02 and minGlowAfterPeak < iconSz * 1.75,
    string.format("throb contracts smoothly back toward rest after peak: bg=%.2f glow=%.2f", minBgAfterPeak, minGlowAfterPeak))

  -- Verify rich hover breakdown tooltip via secure overlay
  ov._scripts.OnEnter(ov)
  local txt = tipLines(Z)
  check(txt:find("Smart Buff Needed (Mage)", 1, true), "tooltip header: " .. txt)
  check(txt:find("Ice Armor", 1, true) and txt:find("You", 1, true), "tooltip lists Ice Armor — You: " .. txt)
  check(txt:find("Arcane Intellect", 1, true) and txt:find("Sylvi", 1, true) and txt:find("Thrall", 1, true),
    "tooltip lists Arcane Intellect targets: " .. txt)
  check(txt:find("Click badge to cast Ice Armor on You", 1, true), "tooltip click cue: " .. txt)
  check(txt:find("Double-tap T also smart-buffs", 1, true), "tooltip wheel key cue: " .. txt)
  ov._scripts.OnLeave(ov)

  -- Verify main FantasyForceRpIcon tooltip appends buff cue without breaking existing lines
  icon._scripts.OnEnter(icon)
  local iconTip = tipLines(Z)
  check(iconTip:find("Fantasy Force", 1, true), "main icon keeps Fantasy Force header")
  check(iconTip:find("Double-tap: your next buff.", 1, true), "main icon keeps existing wheel key tip")
  check(iconTip:find("Buff needed: Ice Armor (4)", 1, true), "main icon appends buff cue: " .. iconTip)
  icon._scripts.OnLeave(icon)

  -- Main FantasyForceRpIcon left-click STILL opens the RP wheel normally!
  FakeGame.click(Z, icon, "LeftButton")
  check(Z.ns.rpWheel.isOpen == true, "left-clicking FantasyForceRpIcon still opens the RP wheel")
  Z.ns.rpWheel.close(true)
  tick(Z, 0.25)

  -- 1-Click Cast sequence: Click 1 -> Ice Armor -> Click 2 -> AI (You) -> Click 3 -> AI (Sylvi) -> Click 4 -> AI (Thrall) -> Hidden!
  FakeGame.click(Z, ov, "LeftButton")
  check(Z.casts[#Z.casts].spell == "Ice Armor", "Click 1 casts Ice Armor")
  check(BB.badge:IsShown(), "badge stays shown for remaining Arcane Intellect buffs")
  check(BB.badge.icon:GetTexture() == "Interface\\Icons\\Spell_Holy_MagicalSentry",
    "badge updates immediately to Arcane Intellect icon")
  check(BB.countText:GetText() == "3", "count pill updates to 3, got " .. tostring(BB.countText:GetText()))
  run(2.1) -- past GCD/IN_FLIGHT

  local saidBefore = #(Z.said or {})
  FakeGame.click(Z, ov, "LeftButton")
  check(Z.casts[#Z.casts].spell == "Arcane Intellect" and Z.casts[#Z.casts].unit == "player",
    "Click 2 casts Arcane Intellect on player")
  check(#(Z.said or {}) > saidBefore, "B.upDone delivers RP buff line on cast")
  check(BB.countText:GetText() == "2", "count pill updates to 2, got " .. tostring(BB.countText:GetText()))
  run(2.1)

  FakeGame.click(Z, ov, "LeftButton")
  check(Z.casts[#Z.casts].spell == "Arcane Intellect" and Z.env.UnitName(Z.casts[#Z.casts].unit) == "Sylvi",
    "Click 3 casts Arcane Intellect on Sylvi")
  check(BB.countText:GetText() == "1", "count pill updates to 1, got " .. tostring(BB.countText:GetText()))
  run(2.1)

  FakeGame.click(Z, ov, "LeftButton")
  check(Z.casts[#Z.casts].spell == "Arcane Intellect" and Z.env.UnitName(Z.casts[#Z.casts].unit) == "Thrall",
    "Click 4 casts Arcane Intellect on Thrall")
  run(0.5)

  -- Everyone buffed -> badge, glow, overlay hidden, textures snapped to rest sizes, AND OnUpdate cleared (0 idle CPU!)
  check(BB.scan() == nil, "BB.scan() returns nil when all buffed")
  check(not BB.badge:IsShown(), "badge hidden when all buffed")
  check(not BB.glow:IsShown(), "glow hidden when all buffed")
  check(not BB.badge.pulseGlow:IsShown(), "badge.pulseGlow hidden when all buffed")
  check(not ov:IsShown(), "secure overlay hidden when all buffed")
  check(BB.badge:GetScript("OnUpdate") == nil, "OnUpdate MUST be nil when all buffed (0 idle CPU!)")
  check(math.abs(BB.badge.bg:GetWidth() - restBg) < 0.01 and math.abs(BB.badge.ring:GetWidth() - restBg) < 0.01
    and math.abs(BB.badge.icon:GetWidth() - restIc) < 0.01
    and math.abs(BB.badge.pulseGlow:GetWidth() - restPg) < 0.01
    and math.abs(BB.glow:GetWidth() - restGlow) < 0.01
    and math.abs(BB.glowRing:GetWidth() - restRing) < 0.01,
    "all pulse textures snap cleanly back to rest sizes when buffs are cleared")

  -- Main icon tooltip has NO buff cue when all buffed
  icon._scripts.OnEnter(icon)
  local cleanTip = tipLines(Z)
  check(not cleanTip:find("Buff needed:", 1, true), "no buff cue when all buffed: " .. cleanTip)
  icon._scripts.OnLeave(icon)

  -- Self-buff only -> count pill shows "!"
  Z.auras["Ice Armor"] = nil
  Z.fire("UNIT_AURA", "player")
  run(0.25) -- 0.20s debounce
  check(BB.badge:IsShown(), "UNIT_AURA debounced refresh shows badge again")
  check(BB.countText:GetText() == "!", "self-only missing buff displays '!' pill, got " .. tostring(BB.countText:GetText()))

  -- Refresh window default B.REFRESH = 180 (3m): 240s stays hidden, 120s triggers refresh
  local B = Z.ns.rpBuffs
  check(B.REFRESH == 180 and B.refreshSeconds() == 180 and B.refreshLabel() == "3m",
    "default refresh threshold is 180s (3m)")
  Z.auras["Ice Armor"] = 240
  Z.fire("UNIT_AURA", "player")
  run(0.25)
  check(not BB.badge:IsShown(), "240s left (> 180s default 3m REFRESH) keeps badge hidden")
  Z.auras["Ice Armor"] = 120
  Z.fire("UNIT_AURA", "player")
  run(0.25)
  check(BB.badge:IsShown(), "120s left (< 180s default 3m REFRESH) shows badge for refresh")

  -- Live threshold adjustment: setRefreshSeconds(300) persists & immediately shows 240s buff; setRefreshSeconds(60) hides immediately!
  Z.auras["Ice Armor"] = 240
  Z.fire("UNIT_AURA", "player")
  run(0.25)
  check(not BB.badge:IsShown(), "240s left hidden at 3m before live threshold change")
  check(B.setRefreshSeconds(300) == 300 and Z.env.FantasyForceDB.rpBuffRefresh == 300,
    "B.setRefreshSeconds(300) persists to FantasyForceDB.rpBuffRefresh")
  check(BB.badge:IsShown() and BB.state and BB.state.spellName == "Ice Armor",
    "B.setRefreshSeconds(300) immediately shows 240s-left buff on BB.badge (live in place)")
  check(B.setRefreshSeconds(60) == 60 and Z.env.FantasyForceDB.rpBuffRefresh == 60,
    "B.setRefreshSeconds(60) persists 60")
  check(not BB.badge:IsShown() and BB.state == nil,
    "B.setRefreshSeconds(60) immediately hides 240s-left buff on BB.badge (live in place)")
  check(B.setRefreshSeconds(180) == 180 and Z.env.FantasyForceDB.rpBuffRefresh == nil,
    "B.setRefreshSeconds(180) resets to default (nil in DB)")
  Z.auras["Ice Armor"] = 120
  BB.refresh()
  check(BB.badge:IsShown(), "restored 120s-left badge shown")

  -- Audit combat-safe tree, zero taint, zero blocked, zero UISpecialFrames
  auditCleanTree(Z, icon, "Mage FantasyForceRpIcon")
  auditCleanTree(Z, BB.badge, "Mage BB.badge")
  check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
  check(#Z.blocked == 0, "zero blocked: " .. table.concat(Z.blocked, "; "))
  for _, n in ipairs(Z.env.UISpecialFrames or {}) do
    check(n ~= "FantasyForceRpBuffBadge" and n ~= "FantasyForceRpBuffBadgeCast", "no UISpecialFrames entry")
  end
end

-- ============================================================================
-- 2. GROUP-BUFF UPGRADE (ARCANE BRILLIANCE, POWDER CARRIED, 3+ NEEDING IT, ALL IN RANGE) & TOOLTIP +MORE
-- ============================================================================
do
  local group = {
    members = {
      { name = "Kaelor", class = "PRIEST" },
      { name = "Thrall", class = "SHAMAN" },
      { name = "Velen", class = "DRUID" },
      { name = "Medivh", class = "WARLOCK" },
    },
  }
  local M = mk("Archmage", "MAGE", {
    known = { ["Arcane Intellect"] = true, ["Arcane Brilliance"] = true },
    group = group,
    bags = { [0] = { { id = 17020, count = 5 } } }, -- Arcane Powder
  })
  local BB = M.ns.rpBuffBadge
  local st = BB.scan()
  check(st ~= nil and st.spellName == "Arcane Brilliance",
    "3+ mana users with Arcane Powder upgrades to Arcane Brilliance, got " .. tostring(st and st.spellName))
  check(st.missingTotal == 5, "5 mana users need buff, got " .. tostring(st.missingTotal))
  -- Fallback icon works even without spellTextures set
  check(type(st.spellIcon) == "string" and st.spellIcon:find("Interface\\Icons\\", 1, true) ~= nil,
    "R.iconPath fallback resolves real icon texture: " .. tostring(st.spellIcon))
  -- Tooltip truncates 4+ targets neatly with (+N more)
  local ov = M.env.FantasyForceRpBuffBadgeCast
  ov._scripts.OnEnter(ov)
  local txt = tipLines(M)
  check(txt:find("(+3 more)", 1, true), "5 targets formats as 2 names + (+3 more): " .. txt)
  check(txt:find("Click badge to cast Arcane Brilliance (group)", 1, true), "the click line says it's the group's: " .. txt)
  ov._scripts.OnLeave(ov)
  -- 1-click casts Arcane Brilliance and buffs whole party -> badge hides!
  FakeGame.click(M, ov, "LeftButton")
  check(M.casts[#M.casts].spell == "Arcane Brilliance", "casts Arcane Brilliance")
  run(0.3)
  check(not BB.badge:IsShown(), "Arcane Brilliance buffs everyone -> badge hides")
end

-- ============================================================================
-- 3. MULTI-CLASS COVERAGE: PRIEST, DRUID, PALADIN, SHAMAN, WARLOCK, WARRIOR, ROGUE
-- ============================================================================
do
  -- Priest: Power Word: Fortitude (on self + warrior!)
  local P = mk("Anduin", "PRIEST", {
    known = { ["Power Word: Fortitude"] = true },
    group = { members = { { name = "Grom", class = "WARRIOR" } } },
  })
  local stP = P.ns.rpBuffBadge.scan()
  check(stP and stP.spellName == "Power Word: Fortitude" and stP.missingTotal == 2 and stP.classFile == "PRIEST",
    "Priest Fortitude on You + Warrior")
  check(P.ns.rpBuffBadge.badge:IsShown() and P.ns.rpBuffBadge.countText:GetText() == "2", "Priest badge shows 2")

  -- Druid: Mark of the Wild (Orange class color)
  local D = mk("Malfurion", "DRUID", {
    known = { ["Mark of the Wild"] = true },
  })
  local stD = D.ns.rpBuffBadge.scan()
  check(stD and stD.spellName == "Mark of the Wild" and stD.classFile == "DRUID",
    "Druid Mark of the Wild")
  check(math.abs(stD.classColor.r - 1) < 0.02 and math.abs(stD.classColor.g - 0.49) < 0.02, "Druid class color")

  -- Paladin: Blessings kin deduplication (Kings covers Wisdom & Might -> no double-count!)
  local Pal = mk("Uther", "PALADIN", {
    known = { ["Blessing of Kings"] = true, ["Blessing of Wisdom"] = true, ["Blessing of Might"] = true },
    group = { members = { { name = "Garrosh", class = "WARRIOR" }, { name = "Sylvi", class = "PRIEST" } } },
  })
  local stPal = Pal.ns.rpBuffBadge.scan()
  check(stPal and stPal.spellName == "Blessing of Kings" and stPal.missingTotal == 3 and #stPal.needs == 1,
    "Paladin with Kings does not double-count Wisdom/Might: total=" .. tostring(stPal and stPal.missingTotal)
    .. " needs=" .. tostring(stPal and #stPal.needs))

  -- Paladin without Kings: Wisdom for mana + Might for warrior -> 2 distinct needs, total 3!
  local Pal2 = mk("Tirion", "PALADIN", {
    known = { ["Blessing of Wisdom"] = true, ["Blessing of Might"] = true },
    group = { members = { { name = "Garrosh", class = "WARRIOR" }, { name = "Sylvi", class = "PRIEST" } } },
  })
  local stPal2 = Pal2.ns.rpBuffBadge.scan()
  check(stPal2 and stPal2.spellName == "Blessing of Wisdom" and stPal2.missingTotal == 3 and #stPal2.needs == 2,
    "Paladin without Kings splits Wisdom (2) + Might (1): total=" .. tostring(stPal2 and stPal2.missingTotal))

  -- Shaman: Lightning Shield (dark blue class color blended bright for glow!)
  local S = mk("Rehgar", "SHAMAN", { known = { ["Lightning Shield"] = true } })
  local stS = S.ns.rpBuffBadge.scan()
  check(stS and stS.spellName == "Lightning Shield" and S.ns.rpBuffBadge.badge:IsShown(), "Shaman Lightning Shield")
  local gv = S.ns.rpBuffBadge.glow._vertex
  check(gv and gv[1] > 0.15 and gv[3] > 0.65, "Shaman glow blends blue with warm gold for legibility")

  -- Warlock: Demon Armor
  local Wl = mk("Guldan", "WARLOCK", { known = { ["Demon Armor"] = true } })
  check(Wl.ns.rpBuffBadge.scan().spellName == "Demon Armor" and Wl.ns.rpBuffBadge.badge:IsShown(), "Warlock Demon Armor")

  -- Warrior: Battle Shout is rage-gated: at 0 rage (noMana) badge stays hidden; with rage it lights up & casts!
  local War = mk("Grom", "WARRIOR", { known = { ["Battle Shout"] = true }, noMana = { ["Battle Shout"] = true }, talents = { 31, 0, 0 } })
  check(War.ns.rpBuffBadge.scan() == nil, "Warrior at 0 rage has no smart buff (never nags out of combat)")
  check(not War.ns.rpBuffBadge.badge:IsShown() and not War.ns.rpBuffBadge.glow:IsShown(), "Warrior at 0 rage: badge & glow hidden")
  check(War.ns.rpBuffBadge.badge:GetScript("OnUpdate") == nil, "Warrior at 0 rage: 0 idle OnUpdate")
  War.noMana["Battle Shout"] = nil
  War.fire("UNIT_POWER_UPDATE", "player", "RAGE")
  run(0.30)
  local stWar = War.ns.rpBuffBadge.state
  check(stWar and stWar.spellName == "Battle Shout" and War.ns.rpBuffBadge.badge:IsShown(),
    "Warrior with rage shows Battle Shout badge")
  check(War.ns.rpBuffBadge.countText:GetText() == "!", "Warrior solo Battle Shout shows '!' pill")

  -- Hunter: Marksmanship with Aspect of the Hawk + Trueshot Aura shows both in badge needs!
  local Hnt = mk("Sylvanas", "HUNTER", { known = { ["Aspect of the Hawk"] = true, ["Trueshot Aura"] = true }, talents = { 0, 31, 0 } })
  local stHnt = Hnt.ns.rpBuffBadge.scan()
  check(stHnt and stHnt.spellName == "Aspect of the Hawk" and stHnt.missingTotal == 2 and #stHnt.needs == 2
    and stHnt.needs[2].spell == "Trueshot Aura", "Hunter badge lists Aspect of the Hawk + Trueshot Aura")
  Hnt.auras["Aspect of the Hawk"] = 1800
  local stHnt2 = Hnt.ns.rpBuffBadge.scan()
  check(stHnt2 and stHnt2.spellName == "Trueshot Aura" and tostring(stHnt2.spellIcon):find("Ability_TrueShot", 1, true),
    "Hunter next buff is Trueshot Aura with Ability_TrueShot icon: " .. tostring(stHnt2 and stHnt2.spellIcon))

  -- Druid: Omen of Clarity is passive -> badge skips it straight to Mark of the Wild!
  local Dru = mk("Hamuul", "DRUID", { known = { ["Omen of Clarity"] = true, ["Mark of the Wild"] = true }, talents = { 31, 0, 0 } })
  local stDru = Dru.ns.rpBuffBadge.scan()
  check(stDru and stDru.spellName == "Mark of the Wild",
    "Druid with Omen of Clarity shows Mark of the Wild, never stuck on Omen: " .. tostring(stDru and stDru.spellName))

  -- Paladin: Salvation / Light / Sanctuary + Greater versions icons & colors in RpBuffBadge
  local PBB = Pal.ns.rpBuffBadge
  for _, sp in ipairs({ "Blessing of Salvation", "Greater Blessing of Salvation",
    "Blessing of Light", "Greater Blessing of Light",
    "Blessing of Sanctuary", "Greater Blessing of Sanctuary" }) do
    check(PBB.SPELL_ICONS[sp] ~= nil and PBB.SPELL_COLORS[sp] ~= nil, sp .. " has icon and glow color in RpBuffBadge")
  end

  -- Rogue: no smart buffs -> badge stays hidden!
  local Rog = mk("Valeera", "ROGUE", { known = { ["Sinister Strike"] = true } })
  check(Rog.ns.rpBuffBadge.scan() == nil, "Rogue has no smart buffs")
  check(not Rog.ns.rpBuffBadge.badge:IsShown() and not Rog.ns.rpBuffBadge.glow:IsShown(), "Rogue badge & glow hidden")
  check(Rog.ns.rpBuffBadge.badge:GetScript("OnUpdate") == nil, "Rogue has 0 idle OnUpdate")
end

-- ============================================================================
-- 4. COMBAT SAFETY, DRAG RE-SYNC, ENABLE TOGGLE & SECRET VALUE GUARDS
-- ============================================================================
do
  local Z = mk("Khadgar", "MAGE", {
    known = { ["Ice Armor"] = true, ["Arcane Intellect"] = true },
    talents = { 0, 0, 41 },
  })
  local BB = Z.ns.rpBuffBadge
  local icon = Z.env.FantasyForceRpIcon
  local ov = Z.env.FantasyForceRpBuffBadgeCast
  check(BB.badge:IsShown() and ov:IsShown(), "out of combat: badge and secure overlay shown")

  -- Drag FantasyForceRpIcon -> overlay stays synced to BB.badge screen center!
  local bx0, by0 = BB.badge:GetCenter()
  local ox0, oy0 = ov:GetCenter()
  check(math.abs(bx0 - ox0) <= 1 and math.abs(by0 - oy0) <= 1, "overlay aligned to badge initially")

  icon._scripts.OnDragStart(icon)
  icon:ClearAllPoints()
  icon:SetPoint("CENTER", Z.env.UIParent, "BOTTOMLEFT", 640, 520)
  icon._scripts.OnDragStop(icon)
  local bx1, by1 = BB.badge:GetCenter()
  local ox1, oy1 = ov:GetCenter()
  check(math.abs(bx1 - bx0) > 100, "icon moved significantly")
  check(math.abs(bx1 - ox1) <= 1 and math.abs(by1 - oy1) <= 1,
    string.format("overlay re-synced after drag: badge=(%.1f,%.1f) ov=(%.1f,%.1f)", bx1, by1, ox1, oy1))

  -- Tick pulse to mid-swell before entering combat so we prove combat entry snaps all textures cleanly back to rest
  local cIconSz = Z.ns.rpWheel.ICON or 48
  tick(Z, 0.95)
  check(BB.badge.bg:GetWidth() > BB.BADGE_SIZE * 1.08 and BB.badge.pulseGlow:IsShown(),
    "pre-combat throb is visibly expanded before entering combat")

  -- Enter combat: overlay hides cleanly BEFORE lockdown, badge stays visible dimmed at static rest sizes, OnUpdate stops
  FakeGame.enterCombat(Z)
  check(not ov:IsShown(), "PLAYER_REGEN_DISABLED hides secure overlay cleanly")
  check((ov:GetAttribute("macrotext") or "") == "", "macrotext cleared on combat entry")
  check(BB.badge:IsShown(), "badge remains visible in combat as calm dimmed visual reminder")
  check(BB.badge:GetAlpha() < 0.75, "badge dimmed in combat: " .. tostring(BB.badge:GetAlpha()))
  check(BB.badge:GetScript("OnUpdate") == nil, "pulse OnUpdate stopped during combat")
  check(not BB.badge.pulseGlow:IsShown(), "badge.pulseGlow hidden during combat")
  check(math.abs(BB.badge.bg:GetWidth() - BB.BADGE_SIZE) < 0.01
    and math.abs(BB.badge.ring:GetWidth() - BB.BADGE_SIZE) < 0.01
    and math.abs(BB.badge.icon:GetWidth() - BB.ICON_SIZE) < 0.01
    and math.abs(BB.badge.pulseGlow:GetWidth() - BB.BADGE_SIZE * 1.05) < 0.01
    and math.abs(BB.glow:GetWidth() - cIconSz * 1.72) < 0.01
    and math.abs(BB.glowRing:GetWidth() - cIconSz * 1.12) < 0.01,
    "entering combat snaps all pulse textures cleanly back to exact rest sizes")

  -- Hovering BB.badge in combat shows "Available after combat"
  BB.badge._scripts.OnEnter(BB.badge)
  local cTip = tipLines(Z)
  check(cTip:find("Available after combat", 1, true), "combat tooltip shows Available after combat: " .. cTip)
  BB.badge._scripts.OnLeave(BB.badge)

  -- Clicking BB.badge in combat prints calm message with zero errors/blocks
  local chatBefore = #Z.chat
  FakeGame.click(Z, BB.badge, "LeftButton")
  check(#Z.chat > chatBefore, "combat fallback click prints notice")

  -- Dragging & hiding FantasyForceRpIcon in combat works with ZERO ADDON_ACTION_BLOCKED!
  icon:StartMoving()
  icon:StopMovingOrSizing()
  icon:Hide()
  icon:Show()
  check(#Z.blocked == 0, "combat move/hide/show of FantasyForceRpIcon caused ZERO blocks: " .. table.concat(Z.blocked, "; "))

  -- Leave combat: overlay re-arms immediately, badge restores full alpha & pulse, clicking casts cleanly!
  FakeGame.leaveCombat(Z)
  check(ov:IsShown(), "PLAYER_REGEN_ENABLED re-arms secure overlay")
  check(BB.badge:GetAlpha() >= 0.99, "badge restores full alpha after combat")
  check(BB.badge:GetScript("OnUpdate") ~= nil, "pulse resumes after combat")
  FakeGame.click(Z, ov, "LeftButton")
  check(Z.casts[#Z.casts].spell == "Ice Armor", "post-combat 1-click casts Ice Armor cleanly")

  -- BB.setEnabled / BB.isEnabled persistence
  check(BB.isEnabled() == true, "enabled by default")
  BB.setEnabled(false)
  check(BB.isEnabled() == false and Z.env.FantasyForceDB.rpBuffBadge == false, "disabled persisted in FantasyForceDB")
  check(not BB.badge:IsShown() and not BB.glow:IsShown() and not ov:IsShown(), "disabled hides badge, glow, overlay")
  check(BB.badge:GetScript("OnUpdate") == nil, "disabled clears OnUpdate")
  BB.setEnabled(true)
  check(BB.isEnabled() == true and BB.badge:IsShown() and ov:IsShown(), "re-enabling restores badge and overlay")

  -- Hiding FantasyForceRpIcon clears OnUpdate & hides overlay
  Z.ns.rp.showIcon(false)
  check(not ov:IsShown(), "hiding icon hides overlay")
  check(BB.badge:GetScript("OnUpdate") == nil, "hiding icon clears OnUpdate (0 idle CPU)")
  Z.ns.rp.showIcon(true)
  check(BB.badge:IsShown() and ov:IsShown(), "showing icon restores badge & overlay")

  -- issecretvalue resilience test (WoW 12.0 / Forever)
  local SECRET = { __secret = true }
  Z.env.issecretvalue = function(v) return v == SECRET end
  local origUnitClass = Z.env.UnitClass
  local origGetSpellTex = Z.env.C_Spell.GetSpellTexture
  Z.env.UnitClass = function() return SECRET, SECRET end
  Z.env.C_Spell.GetSpellTexture = function() return SECRET end
  Z.fire("UNIT_AURA", SECRET)
  local okScan = pcall(BB.scan)
  local okRefresh = pcall(BB.refresh)
  Z.env.UnitClass = origUnitClass
  Z.env.C_Spell.GetSpellTexture = origGetSpellTex
  Z.env.issecretvalue = nil
  check(okScan and okRefresh, "secret values from UnitClass / C_Spell.GetSpellTexture / UNIT_AURA never error")

  auditCleanTree(Z, icon, "Final FantasyForceRpIcon")
  auditCleanTree(Z, BB.badge, "Final BB.badge")
  check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
  check(#Z.blocked == 0, "zero blocked: " .. table.concat(Z.blocked, "; "))
end

-- ============================================================================
-- 5. LATE ICON CREATION IN COMBAT, UNRELATED UNIT FILTER, OUT-OF-RANGE & CONJURE
-- ============================================================================
do
  -- Late icon creation inside combat -> zero blocks, lazy overlay created on PLAYER_REGEN_ENABLED
  local L = mk("LateMage", "MAGE", {
    showIcon = false,
    known = { ["Mage Armor"] = true, ["Arcane Intellect"] = true, ["Conjure Mana Ruby"] = true },
    talents = { 32, 16, 3 },
  })
  local BB = L.ns.rpBuffBadge
  check(L.env.FantasyForceRpIcon == nil, "icon not yet created when showIcon=false")
  FakeGame.enterCombat(L)
  L.ns.rp.showIcon(true)
  local icon = L.env.FantasyForceRpIcon
  check(icon ~= nil and icon:IsShown(), "icon created safely inside combat")
  check(BB.badge ~= nil and not BB.badge:IsShown() and BB.state == nil,
    "badge attached inside combat but hidden: nothing was asked before the fight, and nothing is read in it")
  check(L.env.FantasyForceRpBuffBadgeCast == nil, "secure overlay deferred until combat ends")
  check(#L.blocked == 0, "zero blocked during combat icon creation")
  FakeGame.leaveCombat(L)
  local ov = L.env.FantasyForceRpBuffBadgeCast
  check(ov ~= nil and ov:IsShown() and BB.overlay == ov, "secure overlay lazily created & wired after combat")

  -- Unrelated UNIT_AURA units (boss1, pet) do NOT schedule debounced refreshes
  BB.refreshPending = false
  L.fire("UNIT_AURA", "boss1")
  L.fire("UNIT_AURA", "pet")
  check(BB.refreshPending == false, "unrelated UNIT_AURA units ignored")

  -- Conjure Mana Ruby shows when armor & AI are up and no Mana Ruby is carried
  L.auras["Mage Armor"] = 1500
  L.auras["Arcane Intellect"] = 1500
  BB.refresh()
  local stConj = BB.scan()
  check(stConj and stConj.spellName == "Conjure Mana Ruby" and BB.countText:GetText() == "!",
    "Conjure Mana Ruby surfaces when buffs up and gem missing")
  ov._scripts.OnEnter(ov)
  local conjTip = tipLines(L)
  check(conjTip:find("Click badge to cast Conjure Mana Ruby", 1, true), "conjure click cue: " .. conjTip)
  ov._scripts.OnLeave(ov)

  -- Out-of-range party members do not keep the badge stuck visible
  local O = mk("RangeMage", "MAGE", {
    known = { ["Arcane Intellect"] = true },
    auras = { ["Arcane Intellect"] = 1500 },
    group = { members = { { name = "FarPriest", class = "PRIEST", far = true } } },
  })
  check(O.ns.rpBuffBadge.scan() == nil and not O.ns.rpBuffBadge.badge:IsShown(),
    "out-of-range allies leave badge cleanly hidden")

  -- [HIGH-2] Hidden RP icon skips GROUP_ROSTER_UPDATE scans (0 UnitExists calls); visible icon coalesces raid bursts!
  local H = mk("HiddenRaidMage", "MAGE", {
    showIcon = false,
    known = { ["Arcane Intellect"] = true },
  })
  H.env.IsInRaid = function() return true end
  H.env.GetNumGroupMembers = function() return 40 end
  local hiddenExists = 0
  local origHUE = H.env.UnitExists
  H.env.UnitExists = function(...) hiddenExists = hiddenExists + 1 return origHUE(...) end
  for _ = 1, 20 do H.fire("GROUP_ROSTER_UPDATE") run(0.25) end
  run(5)
  H.env.UnitExists = origHUE
  check(hiddenExists == 0, "hidden RP icon makes 0 UnitExists calls during 40-man raid roster storm, got " .. hiddenExists)

  local R40 = mk("RaidBuffMage", "MAGE", {
    showIcon = true,
    known = { ["Arcane Intellect"] = true },
    auras = { ["Arcane Intellect"] = 1500 },
  })
  R40.env.IsInRaid = function() return true end
  R40.env.GetNumGroupMembers = function() return 40 end
  local raidScans = 0
  local origScan = R40.ns.rpBuffBadge.scan
  R40.ns.rpBuffBadge.scan = function(...) raidScans = raidScans + 1 return origScan(...) end
  for _ = 1, 20 do R40.fire("GROUP_ROSTER_UPDATE") run(0.20) end
  run(3)
  R40.ns.rpBuffBadge.scan = origScan
  check(raidScans >= 1 and raidScans <= 4,
    "visible RP icon coalesces 20 raid GROUP_ROSTER_UPDATE events over 4s to <=4 scans, got " .. raidScans)

  auditCleanTree(L, icon, "LateMage FantasyForceRpIcon")
  check(#FakeGame.tainted(L) == 0, "zero taint on late creation")
  check(#L.blocked == 0, "zero blocked on late creation")
end


-- ============================================================================
-- 6. DOUBLE-TAP WHEEL KEY (T) & BAG_UPDATE_DELAYED SYNC (CONJURE MANA RUBY)
-- ============================================================================
do
  local function tapKey(c, key)
    FakeGame.moveCursor(c, 500, 400)
    FakeGame.keyDown(c, key)
    run(0.05)
    FakeGame.keyUp(c, key)
  end

  local function doubleTapKey(c, key)
    tapKey(c, key)
    run(0.10)
    tapKey(c, key)
  end

  -- Mage with self/group buffs up, missing Conjure Mana Ruby
  local rubyBags = {}
  local M = mk("RubyMage", "MAGE", {
    known = { ["Mage Armor"] = true, ["Arcane Intellect"] = true, ["Conjure Mana Ruby"] = true },
    talents = { 32, 16, 3 },
    auras = { ["Mage Armor"] = 1500, ["Arcane Intellect"] = 1500 },
    bags = rubyBags,
  })
  local BB = M.ns.rpBuffBadge
  check(BB.badge:IsShown() and BB.state and BB.state.spellName == "Conjure Mana Ruby",
    "badge shows Conjure Mana Ruby before double-tap T")

  -- Double-tap T casts Conjure Mana Ruby -> floating badge updates IMMEDIATELY (before bag update/UNIT_AURA)!
  doubleTapKey(M, "T")
  check(M.casts[#M.casts] and M.casts[#M.casts].spell == "Conjure Mana Ruby",
    "double-tap T cast Conjure Mana Ruby")
  check(not BB.badge:IsShown() and not BB.glow:IsShown(),
    "floating smart-buff badge hides immediately after double-tap T casts Conjure Mana Ruby")
  check(BB.badge:GetScript("OnUpdate") == nil,
    "pulse OnUpdate stops immediately after double-tap T hides badge")

  -- Simulate 3s cast completing where UNIT_SPELLCAST_SUCCEEDED fires BEFORE bag packet arrives:
  -- IN_FLIGHT (2s) has expired by t+3.0s, so UNIT_SPELLCAST_SUCCEEDED sees bag empty -> badge reappears;
  -- then Ruby lands in bags and BAG_UPDATE_DELAYED fires -> badge MUST hide cleanly!
  run(3.0)
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player")
  run(0.30)
  check(BB.badge:IsShown(), "before Ruby enters bags, badge still shows Conjure Mana Ruby")

  rubyBags[0] = { { id = 8008, count = 1 } }
  M.fire("BAG_UPDATE_DELAYED")
  run(0.30)
  check(not BB.badge:IsShown() and not BB.glow:IsShown() and BB.state == nil,
    "BAG_UPDATE_DELAYED hides floating badge once Mana Ruby lands in bags")
  check(BB.badge:GetScript("OnUpdate") == nil,
    "pulse OnUpdate stays stopped after Ruby lands in bags")

  -- Consuming/using Mana Ruby -> BAG_UPDATE_DELAYED brings badge right back!
  rubyBags[0] = {}
  M.fire("BAG_UPDATE_DELAYED")
  run(0.30)
  check(BB.badge:IsShown() and BB.state and BB.state.spellName == "Conjure Mana Ruby",
    "BAG_UPDATE_DELAYED re-shows floating badge when Mana Ruby is consumed")

  -- Cancelled/interrupted conjure cast: double-tap T hides badge optimistically, then player moves mid-cast
  -- (UNIT_SPELLCAST_INTERRUPTED) without receiving Ruby -> badge returns cleanly after IN_FLIGHT expires!
  doubleTapKey(M, "T")
  check(not BB.badge:IsShown(), "badge hides optimistically when conjure starts")
  run(0.50)
  M.fire("UNIT_SPELLCAST_INTERRUPTED", "player")
  run(2.50)
  check(BB.badge:IsShown() and BB.state and BB.state.spellName == "Conjure Mana Ruby",
    "UNIT_SPELLCAST_INTERRUPTED restores floating badge when conjure is cancelled mid-cast")

  -- Multi-buff queue via double-tap T + chain single-tap T: badge advances immediately on each tap
  local Q = mk("ChainMage", "MAGE", {
    known = { ["Ice Armor"] = true, ["Arcane Intellect"] = true, ["Conjure Mana Ruby"] = true },
    talents = { 0, 10, 41 },
    group = { members = { { name = "Sylvi", class = "PRIEST" } } },
    bags = { [0] = { { id = 8008, count = 1 } } }, -- the gem comes before Intellect: carried here
  })
  local QBB = Q.ns.rpBuffBadge
  check(QBB.badge:IsShown() and QBB.state.spellName == "Ice Armor", "queue starts with Ice Armor")
  -- Suppress onCast aura landing to verify immediate UI update even before UNIT_AURA arrives
  Q.miss = true
  doubleTapKey(Q, "T")
  check(Q.casts[#Q.casts].spell == "Ice Armor", "double-tap T cast Ice Armor")
  check(QBB.badge:IsShown() and QBB.state and QBB.state.spellName == "Arcane Intellect",
    "badge immediately advances to Arcane Intellect after double-tap T (before UNIT_AURA)")
  Q.miss = false
  run(0.50)
  -- Chain single-tap T casts Arcane Intellect on player -> badge advances to Sylvi
  Q.auras["Ice Armor"] = 1800
  tapKey(Q, "T")
  check(Q.casts[#Q.casts].spell == "Arcane Intellect", "chain tap T cast Arcane Intellect")
  check(QBB.badge:IsShown() and QBB.state and QBB.state.nextPick and QBB.state.nextPick.who == "Sylvi",
    "badge immediately advances to Sylvi after chain tap T: " .. tostring(QBB.state and QBB.state.nextPick and QBB.state.nextPick.who))

  check(#FakeGame.tainted(M) == 0 and #FakeGame.tainted(Q) == 0, "zero taint in double-tap / bag sync tests")
  check(#M.blocked == 0 and #Q.blocked == 0, "zero blocked in double-tap / bag sync tests")
end

-- ============================================================================
-- 7. SMART BUFF REFRESH: PALADIN 60s CAP & /ff OPTIONS -> ROLEPLAY UI BUTTON
-- ============================================================================
do
  -- Paladin Blessing row.refresh = 60 stays capped at 60s even when user sets 300s or 600s
  local Pal = mk("Palcap", "PALADIN", {
    known = { ["Blessing of Kings"] = true },
    auras = { ["Blessing of Kings"] = 90 },
  })
  local PB, PBB = Pal.ns.rpBuffs, Pal.ns.rpBuffBadge
  check(not PBB.badge:IsShown(), "Paladin Kings at 90s left hidden at default 3m (capped at 60s)")
  PB.setRefreshSeconds(300)
  check(not PBB.badge:IsShown(), "Paladin Kings at 90s left stays hidden even at 5m (300s) setting")
  PB.setRefreshSeconds(600)
  check(not PBB.badge:IsShown(), "Paladin Kings at 90s left stays hidden even at 10m (600s) setting")
  Pal.auras["Blessing of Kings"] = 45
  PBB.refresh()
  check(PBB.badge:IsShown() and PBB.state and PBB.state.spellName == "Blessing of Kings",
    "Paladin Kings at 45s left (< 60s cap) shows badge")
  PB.setRefreshSeconds(30)
  check(not PBB.badge:IsShown(), "Paladin Kings at 45s left hides when user sets 30s (< 60s cap)")
  PB.setRefreshSeconds(180)
  check(PBB.badge:IsShown(), "Paladin Kings at 45s left shows again at default 3m")

  -- /ff Options -> Roleplay o.buffRefresh button: label, cycle, right-click reset, tooltip, live badge sync, layout bounds
  local U = mk("OptMage", "MAGE", {
    known = { ["Ice Armor"] = true, ["Arcane Intellect"] = true },
    talents = { 0, 0, 41 },
    auras = { ["Ice Armor"] = 240, ["Arcane Intellect"] = 1500 },
  })
  local UB, UBB = U.ns.rpBuffs, U.ns.rpBuffBadge
  check(not UBB.badge:IsShown(), "OptMage 240s left starts hidden at default 3m")

  U.slash("options")
  local o = U.ns.ff.panel.options
  local sec = o.roleplaySection
  local btn = o.buffRefresh
  check(btn ~= nil and btn:IsVisible(), "Options -> Roleplay has visible o.buffRefresh button")
  local function btnText(b) return (b.text and b.text:GetText()) or b:GetText() end
  check(btnText(btn) == "Smart buff: 3m", "default button label is 'Smart buff: 3m', got " .. tostring(btnText(btn)))

  -- Tooltip check
  btn._scripts.OnEnter(btn)
  local bTip = tipLines(U)
  check(bTip:find("Smart buff refresh", 1, true) and bTip:find("default 3m", 1, true)
    and bTip:find("1m, 2m, 3m, 5m, 10m", 1, true) and bTip:find("right-click to reset to 3m", 1, true),
    "o.buffRefresh tooltip matches spec: " .. bTip)
  btn._scripts.OnLeave(btn)

  -- Left-click cycle: 3m -> 5m -> 10m -> 1m -> 2m -> 3m (live badge sync on 5m & 1m!)
  FakeGame.click(U, btn, "LeftButton")
  check(btnText(btn) == "Smart buff: 5m" and UB.refreshSeconds() == 300 and U.env.FantasyForceDB.rpBuffRefresh == 300,
    "click 1 cycles 3m -> 5m: " .. tostring(btnText(btn)))
  check(UBB.badge:IsShown() and UBB.state and UBB.state.spellName == "Ice Armor",
    "cycling to 5m immediately shows 240s-left buff on badge")

  FakeGame.click(U, btn, "LeftButton")
  check(btnText(btn) == "Smart buff: 10m" and UB.refreshSeconds() == 600 and U.env.FantasyForceDB.rpBuffRefresh == 600,
    "click 2 cycles 5m -> 10m: " .. tostring(btnText(btn)))

  FakeGame.click(U, btn, "LeftButton")
  check(btnText(btn) == "Smart buff: 1m" and UB.refreshSeconds() == 60 and U.env.FantasyForceDB.rpBuffRefresh == 60,
    "click 3 wraps 10m -> 1m: " .. tostring(btnText(btn)))
  check(not UBB.badge:IsShown(), "cycling to 1m immediately hides 240s-left buff on badge")

  FakeGame.click(U, btn, "LeftButton")
  check(btnText(btn) == "Smart buff: 2m" and UB.refreshSeconds() == 120 and U.env.FantasyForceDB.rpBuffRefresh == 120,
    "click 4 cycles 1m -> 2m: " .. tostring(btnText(btn)))

  FakeGame.click(U, btn, "LeftButton")
  check(btnText(btn) == "Smart buff: 3m" and UB.refreshSeconds() == 180 and U.env.FantasyForceDB.rpBuffRefresh == nil,
    "click 5 cycles 2m -> 3m (nil in DB): " .. tostring(btnText(btn)))

  -- Right-click resets from 10m directly to 3m (and RegisterForClicks includes RightButtonUp!)
  FakeGame.click(U, btn, "LeftButton") -- 5m
  FakeGame.click(U, btn, "LeftButton") -- 10m
  check(btnText(btn) == "Smart buff: 10m", "at 10m before right-click reset")
  local hasRightClick = false
  for _, ck in ipairs(btn._clicks or {}) do
    if ck == "RightButtonUp" or ck == "AnyUp" then hasRightClick = true end
  end
  check(hasRightClick, "o.buffRefresh registers RightButtonUp clicks")
  FakeGame.click(U, btn, "RightButton")
  check(btnText(btn) == "Smart buff: 3m" and UB.refreshSeconds() == 180 and U.env.FantasyForceDB.rpBuffRefresh == nil,
    "right-click resets directly to 3m (nil in DB): " .. tostring(btnText(btn)))

  -- panel.refreshOptions() syncs button text if changed externally
  UB.setRefreshSeconds(600)
  U.ns.ff.panel.refreshOptions()
  check(btnText(btn) == "Smart buff: 10m", "panel.refreshOptions() syncs o.buffRefresh text: " .. tostring(btnText(btn)))
  UB.setRefreshSeconds(180)
  U.ns.ff.panel.refreshOptions()
  check(btnText(btn) == "Smart buff: 3m", "panel.refreshOptions() restores 'Smart buff: 3m'")

  -- Layout: strictly inside roleplaySection with real margin and zero overlap with o.autoYell or other controls
  local function rectOf(f)
    local l, b, w, h = FakeGame.rect(U, f)
    return { l = l, b = b, r = l + w, t = b + h }
  end
  local function within(f, g, what)
    local a, z = rectOf(f), rectOf(g)
    check(a.l >= z.l and a.r <= z.r and a.b >= z.b and a.t <= z.t,
      string.format("%s: (%.1f..%.1f, %.1f..%.1f) inside (%.1f..%.1f, %.1f..%.1f)", what, a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
  end
  local function apart(f, g, what)
    local a, z = rectOf(f), rectOf(g)
    check(a.r <= z.l or z.r <= a.l or a.t <= z.b or z.t <= a.b,
      string.format("%s: (%.1f..%.1f, %.1f..%.1f) vs (%.1f..%.1f, %.1f..%.1f)", what, a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
  end
  within(btn, sec, "o.buffRefresh inside roleplaySection")
  local br, sr = rectOf(btn), rectOf(sec)
  check(sr.r - br.r >= 8 and br.b - sr.b >= 4, "o.buffRefresh keeps clean margin from section edges")
  for name, other in pairs({
    title = sec.title, voice = o.voice, changeVoice = o.changeVoice,
    wheelKey = o.wheelKey, wheelKeyName = o.wheelKey and o.wheelKey.label,
    chatWay = o.chatWay, wheelSpells = o.wheelSpells,
    autoYell = o.autoYell, autoYellLabel = o.autoYell and o.autoYell.label,
  }) do
    if other then apart(btn, other, "o.buffRefresh clear of " .. name) end
  end

  check(#FakeGame.tainted(Pal) == 0 and #FakeGame.tainted(U) == 0, "zero taint in smart-buff refresh tests")
  check(#Pal.blocked == 0 and #U.blocked == 0, "zero blocked in smart-buff refresh tests")
end

-- ============================================================================
-- 8. SPELL-MATCHED GLOW/RING COLORS (BB.SPELL_COLORS & BB.spellColor)
-- ============================================================================
do
  local function nearColor(actual, r, g, b, label)
    check(actual ~= nil, label .. ": color table/vertex missing")
    local ar = actual.r or actual[1]
    local ag = actual.g or actual[2]
    local ab = actual.b or actual[3]
    check(math.abs(ar - r) < 0.02 and math.abs(ag - g) < 0.02 and math.abs(ab - b) < 0.02,
      string.format("%s: expected (%.2f, %.2f, %.2f), got (%.2f, %.2f, %.2f)", label, r, g, b, ar, ag, ab))
  end

  -- Mage: Mage Armor (purple) -> Conjure Mana Ruby (ruby magenta) -> Arcane Intellect (cyan-blue)
  local colorBags = { [0] = {} }
  local M = mk("ColorMage", "MAGE", {
    known = { ["Mage Armor"] = true, ["Arcane Intellect"] = true, ["Conjure Mana Ruby"] = true },
    talents = { 32, 16, 3 },
    bags = colorBags,
  })
  local MBB = M.ns.rpBuffBadge
  check(MBB.state and MBB.state.spellName == "Mage Armor", "Mage starts missing Mage Armor")
  nearColor(MBB.state.glowColor, 0.78, 0.42, 1.00, "Mage Armor glowColor is arcane violet")
  nearColor(MBB.glow._vertex, 0.78, 0.42, 1.00, "BB.glow tinted arcane violet for Mage Armor")
  nearColor(MBB.glowRing._vertex, 0.78, 0.42, 1.00, "BB.glowRing tinted arcane violet for Mage Armor")
  nearColor(MBB.badge.pulseGlow._vertex, 0.78, 0.42, 1.00, "badge.pulseGlow tinted arcane violet for Mage Armor")
  nearColor(MBB.badge.ring._vertex, 0.78, 0.42, 1.00, "badge.ring tinted arcane violet for Mage Armor")
  nearColor(MBB.badge.hl._vertex, 0.78, 0.42, 1.00, "badge.hl tinted arcane violet for Mage Armor")
  nearColor(MBB.countBadge.ring._vertex, 0.78, 0.42, 1.00, "countBadge.ring tinted arcane violet for Mage Armor")

  -- Mage Armor up -> Conjure Mana Ruby shifts badge glow to ruby magenta
  M.auras["Mage Armor"] = 1800
  MBB.refresh()
  check(MBB.state and MBB.state.spellName == "Conjure Mana Ruby", "next needed is Conjure Mana Ruby, before Intellect")
  nearColor(MBB.state.glowColor, 0.96, 0.32, 0.52, "Conjure Mana Ruby glowColor is ruby magenta")
  nearColor(MBB.glow._vertex, 0.96, 0.32, 0.52, "BB.glow shifts to ruby magenta for Conjure Mana Ruby")
  nearColor(MBB.badge.pulseGlow._vertex, 0.96, 0.32, 0.52, "badge.pulseGlow shifts to ruby magenta")

  -- Mana Ruby carried -> Arcane Intellect shifts badge glow to arcane cyan-blue
  colorBags[0][1] = { id = 8008, count = 1 }
  MBB.refresh()
  check(MBB.state and MBB.state.spellName == "Arcane Intellect", "next missing buff is Arcane Intellect")
  nearColor(MBB.state.glowColor, 0.30, 0.78, 1.00, "Arcane Intellect glowColor is arcane cyan-blue")
  nearColor(MBB.glow._vertex, 0.30, 0.78, 1.00, "BB.glow shifts to arcane cyan-blue for Arcane Intellect")
  nearColor(MBB.badge.ring._vertex, 0.30, 0.78, 1.00, "badge.ring shifts to arcane cyan-blue")

  -- Priest: Power Word: Fortitude (ivory-gold) vs Shadow Protection (shadow purple)
  local P = mk("ColorPriest", "PRIEST", {
    known = { ["Power Word: Fortitude"] = true, ["Shadow Protection"] = true },
  })
  local PBB = P.ns.rpBuffBadge
  check(PBB.state and PBB.state.spellName == "Power Word: Fortitude", "Priest missing Fortitude")
  nearColor(PBB.state.glowColor, 0.96, 0.92, 0.76, "Power Word: Fortitude glowColor is radiant ivory-gold")
  nearColor(PBB.glow._vertex, 0.96, 0.92, 0.76, "BB.glow tinted ivory-gold for Fortitude")
  nearColor(PBB.spellColor("Shadow Protection", nil, PBB.state.classColor), 0.74, 0.36, 0.98,
    "Shadow Protection resolves to shadow purple")
  nearColor(PBB.spellColor("Prayer of Shadow Protection", "Shadow Protection", PBB.state.classColor), 0.74, 0.36, 0.98,
    "Prayer of Shadow Protection resolves to shadow purple")

  -- Druid: Mark of the Wild (nature emerald) while keeping classColor orange intact
  local D = mk("ColorDruid", "DRUID", {
    known = { ["Mark of the Wild"] = true },
  })
  local DBB = D.ns.rpBuffBadge
  nearColor(DBB.state.classColor, 1.00, 0.49, 0.04, "Druid classColor stays intact")
  nearColor(DBB.state.glowColor, 0.34, 0.92, 0.48, "Mark of the Wild glowColor is nature emerald")
  nearColor(DBB.glow._vertex, 0.34, 0.92, 0.48, "BB.glow tinted nature emerald for Mark of the Wild")

  -- Warlock: Healthstone (fel emerald) vs Soulstone (soul violet) + ranked/substring matching
  local W = mk("ColorLock", "WARLOCK", {
    known = {
      ["Demon Armor"] = true,
      ["Create Healthstone (Major)"] = true,
      ["Create Soulstone (Major)"] = true,
    },
    auras = { ["Demon Armor"] = 1800 },
    bags = { [0] = { { id = 6265, count = 2 } } }, -- Soul Shards
  })
  local WBB = W.ns.rpBuffBadge
  check(WBB.state and WBB.state.spellName == "Create Healthstone (Major)", "Warlock missing Healthstone")
  nearColor(WBB.state.glowColor, 0.28, 0.96, 0.44, "Healthstone glowColor is fel emerald")
  nearColor(WBB.glow._vertex, 0.28, 0.96, 0.44, "BB.glow tinted fel emerald for Healthstone")

  W.opts.bags[0][2] = { id = 9421, count = 1 } -- Major Healthstone in bags -> Soulstone next
  WBB.refresh()
  check(WBB.state and WBB.state.spellName == "Create Soulstone (Major)", "Warlock next missing Soulstone")
  nearColor(WBB.state.glowColor, 0.72, 0.44, 1.00, "Soulstone glowColor is soul violet")
  nearColor(WBB.glow._vertex, 0.72, 0.44, 1.00, "BB.glow shifts to soul violet for Soulstone")

  -- Substring matching for ranked conjure stones/gems + clean fallback to classColor on unknown spells
  nearColor(WBB.spellColor("Create Master Healthstone", nil, WBB.state.classColor), 0.28, 0.96, 0.44,
    "Healthstone substring fallback")
  nearColor(WBB.spellColor("Create Master Soulstone", nil, WBB.state.classColor), 0.72, 0.44, 1.00,
    "Soulstone substring fallback")
  nearColor(WBB.spellColor("Create Firestone (Major)", nil, WBB.state.classColor), 1.00, 0.52, 0.18,
    "Firestone substring fallback")
  nearColor(WBB.spellColor("Create Spellstone (Greater)", nil, WBB.state.classColor), 0.48, 0.62, 1.00,
    "Spellstone substring fallback")
  nearColor(MBB.spellColor("Conjure Mana Citrine (Rank 2)", nil, MBB.state.classColor), 1.00, 0.78, 0.26,
    "Mana Citrine substring fallback")
  nearColor(MBB.spellColor("Conjure Mana Jade (Rank 2)", nil, MBB.state.classColor), 0.32, 0.92, 0.54,
    "Mana Jade substring fallback")
  nearColor(MBB.spellColor("Conjure Mana Agate (Rank 2)", nil, MBB.state.classColor), 0.32, 0.86, 0.88,
    "Mana Agate substring fallback")

  local customFallback = { r = 0.25, g = 0.78, b = 0.92 }
  nearColor(MBB.spellColor("Some Unknown Buff", nil, customFallback), 0.25, 0.78, 0.92,
    "unknown spell falls back cleanly to classColor")
  nearColor(MBB.spellColor("Some Unknown Buff", "Arcane Intellect", customFallback), 0.30, 0.78, 1.00,
    "baseSpell lookup succeeds when spellName is unrecognized")

  check(#FakeGame.tainted(M) == 0 and #FakeGame.tainted(P) == 0 and #FakeGame.tainted(D) == 0 and #FakeGame.tainted(W) == 0,
    "zero taint in spell-color tests")
  check(#M.blocked == 0 and #P.blocked == 0 and #D.blocked == 0 and #W.blocked == 0,
    "zero blocked in spell-color tests")
end

-- ============================================================================
-- 9. AURAS THE GAME HIDES IN A FIGHT (WoW 12.0 / Forever): THE BADGE KEEPS ITS PRE-COMBAT ANSWER
-- ============================================================================
do
  local SECRET = setmetatable({}, {
    __index = function() error("secret value touched") end,
    __lt = function() error("secret value touched") end,
    __concat = function() error("secret value touched") end,
  })
  -- In a fight every aura is hidden: "data" (the whole entry is secret), "name" (its fields are), "legacy" (UnitAura's
  -- answers are), "gone" (the game lists none at all).
  local function hideAurasInCombat(c, how)
    c.env.issecretvalue = function(v) return rawequal(v, SECRET) end
    local byIndex, unitAura = c.env.C_UnitAuras.GetAuraDataByIndex, c.env.UnitAura
    if how == "legacy" then
      c.env.C_UnitAuras = nil
      c.env.UnitAura = function(unit, i, filter)
        local n, icon, count, kind, dur, ends = unitAura(unit, i, filter)
        if n ~= nil and c.combat then return SECRET, SECRET, SECRET, SECRET, SECRET, SECRET end
        return n, icon, count, kind, dur, ends
      end
      return
    end
    c.env.C_UnitAuras.GetAuraDataByIndex = function(unit, i, filter)
      local d = byIndex(unit, i, filter)
      if d == nil or not c.combat then return d end
      if how == "gone" then return nil end
      if how == "data" then return SECRET end
      return { name = SECRET, expirationTime = SECRET, duration = SECRET }
    end
  end
  local function countScans(BB)
    local n, orig = { 0 }, BB.scan
    BB.scan = function(...) n[1] = n[1] + 1 return orig(...) end
    return n
  end

  -- The Director's: Mage Armor cast, then the fight starts inside its in-flight window, with the party fully buffed
  for _, how in ipairs({ "data", "name", "legacy", "gone" }) do
    local M = mk("Nolta", "MAGE", {
      known = { ["Mage Armor"] = true, ["Arcane Intellect"] = true },
      talents = { 32, 16, 3 },
      auras = { ["Arcane Intellect"] = 1500 },
      group = { members = {
        { name = "Mob", class = "PRIEST", auras = { ["Arcane Intellect"] = 1500 } },
        { name = "Pooter", class = "MAGE", auras = { ["Arcane Intellect"] = 1500 } },
      } },
    })
    hideAurasInCombat(M, how)
    local B, BB = M.ns.rpBuffs, M.ns.rpBuffBadge
    check(BB.badge:IsShown() and BB.state.spellName == "Mage Armor", how .. ": badge offers Mage Armor before the fight")
    FakeGame.click(M, M.env.FantasyForceRpBuffBadgeCast, "LeftButton")
    check(M.casts[#M.casts].spell == "Mage Armor", how .. ": Mage Armor cast")
    check(B.triedAt["Mage Armor|Nolta"] ~= nil, how .. ": the cast is in its in-flight window")
    run(0.5)
    check(not BB.badge:IsShown() and BB.state == nil, how .. ": all buffed: badge hidden")

    local scans = countScans(BB)
    FakeGame.enterCombat(M)
    for _ = 1, 40 do
      run(0.25)
      M.fire("UNIT_AURA", "player")
      check(not BB.badge:IsShown() and not BB.glow:IsShown() and BB.state == nil,
        how .. ": badge stays hidden all through the fight, got " .. tostring(BB.state and BB.state.spellName))
    end
    BB.refresh()
    check(BB.state == nil and not BB.badge:IsShown(), how .. ": a refresh asked for in the fight changes nothing")

    if how ~= "gone" then
      check(B.selfPick() == nil, how .. ": no self-buff claimed missing")
      local ai = B.pick({ spell = "Arcane Intellect" })
      check(ai and not ai.line, how .. ": Arcane Intellect claimed missing on nobody, got " .. tostring(ai and ai.line))
      check(B.up().why == "All buffed.", how .. ": B.up says All buffed., got " .. tostring(B.up().line))
    end

    -- neither tooltip reads auras in the fight to say what's missing
    M.tooltip._text, M.tooltip._lines = nil, {}
    BB.showTooltip(BB.badge)
    check(not tipLines(M):find("Smart Buff Needed", 1, true), how .. ": no badge tooltip in the fight: " .. tipLines(M))
    local icon = M.env.FantasyForceRpIcon
    icon._scripts.OnEnter(icon)
    check(not tipLines(M):find("Buff needed", 1, true), how .. ": RP icon tooltip claims nothing: " .. tipLines(M))
    icon._scripts.OnLeave(icon)
    check(scans[1] == 0, how .. ": zero scans in the fight, got " .. scans[1])

    FakeGame.leaveCombat(M)
    check(scans[1] >= 1 and not BB.badge:IsShown(), how .. ": the fight over: scanned again, all buffed, hidden")
    M.group.members[2].auras = {}
    M.fire("UNIT_AURA", "party2")
    run(0.5)
    check(BB.badge:IsShown() and BB.state.spellName == "Arcane Intellect" and BB.state.nextPick.who == "Pooter",
      how .. ": after the fight a buff really missing shows as usual")
    check(#FakeGame.tainted(M) == 0 and #M.blocked == 0, how .. ": zero taint, zero blocked")
  end

  -- A buff really missing before the fight: the dimmed badge keeps saying so, whatever the game hides, till it's over
  for _, how in ipairs({ "data", "name", "legacy", "gone" }) do
    local M = mk("Nolta", "MAGE", {
      known = { ["Mage Armor"] = true, ["Arcane Intellect"] = true },
      talents = { 32, 16, 3 },
      auras = { ["Mage Armor"] = 1500, ["Arcane Intellect"] = 1500 },
      group = { members = {
        { name = "Mob", class = "PRIEST", auras = { ["Arcane Intellect"] = 1500 } },
        { name = "Pooter", class = "MAGE", auras = { ["Renew"] = 15 } },
      } },
    })
    hideAurasInCombat(M, how)
    local B, BB = M.ns.rpBuffs, M.ns.rpBuffBadge
    B.triedAt["Arcane Intellect|Mob"] = now - 3 -- a lockout that runs out in the fight
    BB.refresh()
    check(BB.badge:IsShown() and BB.state.missingTotal == 1, how .. ": Pooter's Arcane Intellect missing before the fight")
    FakeGame.enterCombat(M)
    run(20)
    BB.refresh()
    M.ns.rp.showIcon(false)
    M.ns.rp.showIcon(true)
    check(BB.badge:IsShown() and BB.badge:GetAlpha() < 0.75, how .. ": still shown, dimmed, in the fight")
    check(BB.state.spellName == "Arcane Intellect" and BB.state.missingTotal == 1 and BB.state.inCombat == true
      and BB.countText:GetText() == "1", how .. ": still Arcane Intellect for one, in the fight")
    BB.badge._scripts.OnEnter(BB.badge)
    local tip = tipLines(M)
    check(tip:find("Arcane Intellect - Pooter", 1, true) and tip:find("Available after combat", 1, true)
      and not tip:find("Mob", 1, true) and not tip:find("Mage Armor", 1, true),
      how .. ": the tooltip names Pooter only, after combat: " .. tip)
    BB.badge._scripts.OnLeave(BB.badge)
    M.group.members[2].auras["Arcane Intellect"] = 1800
    FakeGame.leaveCombat(M)
    check(not BB.badge:IsShown() and BB.state == nil, how .. ": buffed by the fight's end: badge clears")
    check(#FakeGame.tainted(M) == 0 and #M.blocked == 0, how .. ": zero taint, zero blocked (missing)")
  end

  -- The Director's dungeon pull (23 Dec): the pull is on (UnitAffectingCombat, or an encounter's begun) before
  -- PLAYER_REGEN_DISABLED, the auras already hidden, and a refresh comes in. sees: what says so first.
  local function party(pooter)
    return mk("Nolta", "MAGE", {
      known = { ["Mage Armor"] = true, ["Arcane Intellect"] = true },
      talents = { 32, 16, 3 },
      auras = { ["Mage Armor"] = 1500, ["Arcane Intellect"] = 1500 },
      group = { members = {
        { name = "Mob", class = "PRIEST", auras = { ["Arcane Intellect"] = 1500 } },
        { name = "Pooter", class = "MAGE", auras = pooter },
      } },
    })
  end
  for _, sees in ipairs({ "UnitAffectingCombat", "IsEncounterInProgress" }) do
    local M = party({ ["Arcane Intellect"] = 1500 })
    local BB = M.ns.rpBuffBadge
    check(BB.state == nil and not BB.badge:IsShown() and not BB.inCombat(), sees .. ": all buffed before the pull")
    local pulled, orig, byIndex = false, M.env[sees], M.env.C_UnitAuras.GetAuraDataByIndex
    M.env[sees] = function(u) return pulled or (orig ~= nil and orig(u)) or false end
    M.env.C_UnitAuras.GetAuraDataByIndex = function(...)
      if pulled then return nil end -- (hidden without a word: the worst case)
      return byIndex(...)
    end
    local scans = countScans(BB)
    pulled = true
    check(not M.env.InCombatLockdown() and not BB.combatMode and BB.inCombat() == true, sees .. ": counts as in combat")
    BB.refresh()
    M.fire("UNIT_AURA", "party1")
    run(12) -- the debounce and the idle recheck both come due
    M.ns.rp.showIcon(false)
    M.ns.rp.showIcon(true)
    check(scans[1] == 0 and BB.state == nil and not BB.badge:IsShown() and not BB.glow:IsShown(),
      sees .. ": the pull before the lockdown: no scan, badge hidden, got " .. scans[1])
    FakeGame.enterCombat(M)
    BB.refresh()
    run(5)
    check(scans[1] == 0 and not BB.badge:IsShown(), sees .. ": and all through the fight")
    -- the fight ends but the encounter (or the flag) lasts a while longer: still nothing read, then read by itself
    FakeGame.leaveCombat(M)
    run(5)
    check(scans[1] == 0 and not BB.badge:IsShown(), sees .. ": still counted as in combat after the lockdown: no scan")
    M.group.members[2].auras = {}
    pulled = false
    run(1.1)
    check(scans[1] >= 1 and BB.badge:IsShown() and BB.badge:GetAlpha() >= 0.99 and BB.state.nextPick.who == "Pooter",
      sees .. ": over with no event: the badge reads afresh within a second")
    check(M.env.FantasyForceRpBuffBadgeCast:IsShown(), sees .. ": and can be clicked")
    check(#FakeGame.tainted(M) == 0 and #M.blocked == 0, sees .. ": zero taint, zero blocked")
  end

  -- A buff really missing: dimmed from the pull itself, its click overlay gone, and kept so through the fight
  do
    local M = party({})
    local BB = M.ns.rpBuffBadge
    local ov = M.env.FantasyForceRpBuffBadgeCast
    check(BB.state and BB.state.missingTotal == 1 and BB.badge:GetAlpha() >= 0.99 and ov:IsShown(), "Pooter lacks it")
    local scans, pulled = countScans(BB), true
    local orig = M.env.UnitAffectingCombat
    M.env.UnitAffectingCombat = function(u) return pulled or orig(u) end
    BB.refresh()
    local function dimmed(label)
      check(BB.badge:IsShown() and math.abs(BB.badge:GetAlpha() - BB.COMBAT_ALPHA) < 0.001
        and BB.badge:GetScript("OnUpdate") == nil and BB.countText:GetText() == "1" and scans[1] == 0 and not ov:IsShown(),
        label .. ": shown at COMBAT_ALPHA, still, its count kept, no scan, no overlay")
    end
    dimmed("the pull")
    FakeGame.enterCombat(M)
    dimmed("the fight")
    run(15)
    BB.refresh()
    dimmed("15 s in")
    pulled = false
    FakeGame.leaveCombat(M)
    check(scans[1] == 1 and BB.badge:GetAlpha() >= 0.99 and BB.badge:GetScript("OnUpdate") ~= nil and ov:IsShown(),
      "the fight over: scanned at once, full again, clickable")
    run(0.3)
    check(scans[1] == 2, "and once more a quarter second on, settled, got " .. scans[1])
  end

  -- The auras come back a tick after PLAYER_REGEN_ENABLED, the game refusing the read with an error till then: never a
  -- phantom need, and the settle refresh shows what's really missing
  do
    local M = party({})
    local B, BB = M.ns.rpBuffs, M.ns.rpBuffBadge
    local byIndex, refuse = M.env.C_UnitAuras.GetAuraDataByIndex, false
    M.env.C_UnitAuras.GetAuraDataByIndex = function(...)
      if refuse then error("auras are restricted") end
      return byIndex(...)
    end
    FakeGame.enterCombat(M)
    refuse = true
    local _, saw = B.auras("player")
    check(saw == true and B.selfPick() == nil and B.up().why == "All buffed.", "refused reads: nobody claimed missing a buff")
    FakeGame.leaveCombat(M)
    check(BB.state == nil and not BB.badge:IsShown(), "still refused as the fight ends: no phantom 5")
    refuse = false
    run(0.3)
    check(BB.badge:IsShown() and BB.state.missingTotal == 1 and BB.state.nextPick.who == "Pooter",
      "settled: Pooter's Arcane Intellect, alone")
  end
end

-- ============================================================================
-- 10. RC25 REGRESSIONS: POST-GROUP SMART BUFF BADGE & P1-4 MOUSEOVER/FOCUS ENEMY MACRO
-- ============================================================================
do
  -- 10a. Solo player targeting a friendly passerby / ex-party member:
  --      Passive corner badge MUST stay hidden (groupOnly = true omits non-group target & party1..4 when solo),
  --      while explicit Smart Buff (B.upNow() / double-tap T) STILL buffs the friendly target!
  local M = mk("PostGroupMage", "MAGE", {
    known = { ["Ice Armor"] = true, ["Arcane Intellect"] = true },
    talents = { 0, 0, 41 },
    auras = { ["Ice Armor"] = 1800, ["Arcane Intellect"] = 1800 },
    group = { members = { { name = "ExMate", class = "PRIEST", auras = {} } } },
  })
  local B, BB = M.ns.rpBuffs, M.ns.rpBuffBadge
  check(BB.badge:IsShown() and BB.state and BB.state.nextPick and BB.state.nextPick.who == "ExMate",
    "in group: badge alerts for unbuffed party member ExMate")

  -- Player leaves group, while STILL targeting ExMate!
  M.group = nil
  M.targetName, M.targetHostile, M.targetClass, M.targetAuras = "ExMate", false, "PRIEST", {}
  M.fire("GROUP_LEFT")
  run(0.30)
  check(not BB.badge:IsShown() and BB.state == nil,
    "after GROUP_LEFT (even still targeting ExMate): passive corner badge MUST hide cleanly")

  -- Check B.units(true) omits both target and party1..4 when solo
  local gUnits = B.units(true)
  check(#gUnits == 1 and gUnits[1] == "player", "B.units(true) when solo only scans player, got #" .. #gUnits)
  -- Explicit Smart Buff (B.upNow() / double-tap T) still sees friendly target ExMate
  local explicitLine, explicitPick = B.upNow()
  check(explicitPick and explicitPick.unit == "target" and explicitLine and explicitLine:find("Arcane Intellect", 1, true),
    "explicit B.upNow() STILL buffs targeted friendly passerby ExMate")

  -- PLAYER_TARGET_CHANGED registered on BB.eventFrame
  check(BB.eventFrame and BB.eventFrame._events and BB.eventFrame._events["GROUP_LEFT"]
    and BB.eventFrame._events["PLAYER_TARGET_CHANGED"],
    "RpBuffBadge registers GROUP_LEFT and PLAYER_TARGET_CHANGED")

  -- 10b. P1-4: Instant-cast @mouseover / Shift @focus enemy macros are NOT falsely silenced by B.cannotCast(s, true)
  local Hunt = mk("MarkHunter", "HUNTER", {
    known = { ["Hunter's Mark"] = true },
  })
  local HB, HA, Hrp = Hunt.ns.rpBuffs, Hunt.ns.rpActions, Hunt.ns.rp
  local sMark = Hrp.find("huntersmark")
  check(sMark ~= nil, "Hunter has huntersmark")
  -- No current target, but mouseover is a living attackable enemy
  Hunt.targetName, Hunt.targetHostile = nil, nil
  local origExists = Hunt.env.UnitExists
  local origAttack = Hunt.env.UnitCanAttack
  local origDead = Hunt.env.UnitIsDeadOrGhost
  Hunt.env.UnitExists = function(u) if u == "mouseover" or u == "focus" then return true end return origExists(u) end
  Hunt.env.UnitCanAttack = function(a, u) if u == "mouseover" or u == "focus" then return true end return origAttack(a, u) end
  Hunt.env.UnitIsDeadOrGhost = function(u) if u == "mouseover" or u == "focus" then return false end return origDead(u) end

  -- Default (target only): still blocked when no target
  HA.setMacroOpts("huntersmark", { target = "" })
  check(HB.cannotCast(sMark, true) == true, "target-only enemy macro blocked when no target")
  -- @mouseover macro: allowed when mouseover is a living enemy
  HA.setMacroOpts("huntersmark", { target = "mouseover" })
  check(HB.cannotCast(sMark, true) == false, "@mouseover enemy macro NOT falsely silenced by cannotCast")
  -- Shift @focus macro: allowed when focus is a living enemy
  HA.setMacroOpts("huntersmark", { target = "focus" })
  check(HB.cannotCast(sMark, true) == false, "Shift @focus enemy macro NOT falsely silenced by cannotCast")
  -- Non-macro (pie click): still checks target only
  check(HB.cannotCast(sMark, false) == true, "non-macro click still requires hostile target")
end
