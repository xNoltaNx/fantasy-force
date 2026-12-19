-- FantasyForce WoW Forever Arcane/Fire (32/16/3) Troll Mage Combat Juice v3:
-- Pure-visual ARPG feedback anchored to a single non-protected, click-through (EnableMouse(false)) HUD overlay
-- frame (FantasyForceCombatJuiceHUD). Pure Lua OnUpdate with 0 idle CPU cost when inactive, 100% combat-safe,
-- 100% issecretvalue-guarded, 0 Blizzard frame taint.
--
-- Combat Juice v3 upgrades:
--   1. Completely open dead-center playfield (~240x240 px around UIParent CENTER) so targets, floor AoE, and
--      nameplates stay 100% readable; all proc glows (Clearcasting, PoM, Missile Barrage) are wide, peripheral,
--      and translucent (~0.25-0.42 steady alpha after a brief 0.30s arrival pulse).
--   2. Three live-switchable A/B/C HUD designs (/ff juice Style pills + /ff juice style a|b|c, zero reload):
--      - Design A: Vertical Columns ("vertical", default) — left 4-notch vertical Arcane Blast plasma column
--        (with mid-cast rising surge & 4/4 mana-heat warning), right 3-notch molten Heating Up column -> 3/3
--        solar-gold Fast Pyroblast top crown, sculpted lower fluid Arcane Power + Cast/Channel conduits.
--      - Design B: Lower Conduit ("conduit") — open center & sides, sculpted lower fluid conduits + 4 AB / 3 HU
--        jewel pips below + translucent wide peripheral proc brackets.
--      - Design C: Minimalist Glow ("minimal", HyperHDR-first) — razor-slim flowing energy thread + tiny jewel
--        pips low beneath your feet, letting flush 4-edge HyperHDR + stereo audio + micro-sparks lead.
--   3. Pure visual HUD: ZERO dark text boxes and ZERO floating word labels. Shows ONLY crisp borderless
--      drop-shadowed 0.0 countdown numerals when a critical window is running low (<=5.0s AP/Overdrive, <=3.0s
--      Arcane Blast, <=3.5s Fast Pyroblast / Missile Barrage, <=3.0s Rapid Regen), with live Low Timers | Off toggle.
--   4. Sculpted antique-bronze fluid conduits (JuiceConduitFrame.tga + UV-scrolled JuicePlasmaFlow.tga +
--      bright additive leading-edge spark tracking the exact fill tip).
--   5. AoE Combat Juice: Flamestrike (molten conduit cast + rising flanking fiery pillar blooms + HyperHDR flash)
--      & Arcane Explosion (rhythmic low-alpha <=0.30 rotating shockwave ring + spam wave 1..4 cooling cleanly).
--
-- Loaded after FantasyForce.lua. Plain Lua 5.1; all API calls guarded.

local addonName, ns = ...
if type(ns) ~= "table" then ns = {} end

local CJ = {}
ns.combatJuice = CJ

local pcall, type, pairs, ipairs, tostring, tonumber = pcall, type, pairs, ipairs, tostring, tonumber
local sin, cos, abs, floor, max, min, pi = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local format, sort, concat = string.format, table.sort, table.concat

local MEDIA = "Interface\\AddOns\\" .. (type(addonName) == "string" and addonName or "FantasyForce") .. "\\Media\\"
local WHITE = "Interface\\Buttons\\WHITE8x8"
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

-- ------------------------------------------------------------------ safe helpers --
local function try(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d, e, f, g, h, i, j = pcall(fn, ...)
  if ok then return a, b, c, d, e, f, g, h, i, j end
  return nil
end

local function isSecret(v)
  if v == nil then return false end
  if type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, s = pcall(issecretvalue, v)
    if ok and s then return true end
  end
  return false
end

local function safeNum(v, default)
  if isSecret(v) then return default end
  local n = tonumber(v)
  if n == nil then return default end
  return n
end

local function safeStr(v)
  if isSecret(v) or type(v) ~= "string" then return nil end
  return v
end

local function nowTime()
  return safeNum(try(GetTime), 0)
end

local function inCombat()
  return (try(InCombatLockdown) or try(UnitAffectingCombat, "player")) and true or false
end

local function clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end
local function lerp(a, b, t) return a + (b - a) * t end
local function outCubic(u) return 1 - (1 - u) ^ 3 end
local function hash(x, y)
  local s = sin(x * 127.1 + (y or 0) * 311.7) * 43758.5453
  return s - floor(s)
end

local function makeColor(r, g, b, a)
  if type(CreateColor) == "function" then
    local c = try(CreateColor, r, g, b, a or 1)
    if c then return c end
  end
  return { r = r, g = g, b = b, a = a or 1 }
end

local function boostHyper(r, g, b)
  local avg = (r + g + b) / 3
  local sat = 1.45
  return clamp01(avg + (r - avg) * sat), clamp01(avg + (g - avg) * sat), clamp01(avg + (b - avg) * sat)
end

local function procAlpha(age, steady, breath)
  local s = steady * (1 + (breath or 0))
  if age < 0.30 then
    local u = 1 - (age / 0.30)
    return min(0.60, s + 0.22 * u * u)
  end
  return s
end

local function chatPrint(msg)
  if type(ns.print) == "function" then
    pcall(ns.print, msg)
  elseif DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
    pcall(DEFAULT_CHAT_FRAME.AddMessage, DEFAULT_CHAT_FRAME, "|cffffd100FantasyForce:|r " .. tostring(msg))
  end
end

-- ------------------------------------------------------------------ settings (live, per-character) --
local DEFAULTS = {
  enabled = true,
  audio = true,
  vignettes = true,
  hyperHdr = true,
  intensity = "balanced", -- "subtle" | "balanced" | "bold"
  style = "vertical",     -- "vertical" | "conduit" | "minimal"
  timers = "low",         -- "low" | "off"
}

local INTENSITY_SCALE = {
  subtle = 0.62,
  balanced = 1.0,
  bold = 1.38,
}

local STYLE_ALIASES = {
  a = "vertical",
  vertical = "vertical",
  b = "conduit",
  conduit = "conduit",
  c = "minimal",
  minimal = "minimal",
}

local VALID_TIMERS = {
  low = true,
  off = true,
}

local function charConfig()
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if type(FantasyForceCharDB.combatJuice) ~= "table" then FantasyForceCharDB.combatJuice = {} end
  local cfg = FantasyForceCharDB.combatJuice
  if cfg.enabled == nil then cfg.enabled = DEFAULTS.enabled end
  if cfg.audio == nil then cfg.audio = DEFAULTS.audio end
  if cfg.vignettes == nil then cfg.vignettes = DEFAULTS.vignettes end
  if cfg.hyperHdr == nil then cfg.hyperHdr = DEFAULTS.hyperHdr end
  if not INTENSITY_SCALE[cfg.intensity] then cfg.intensity = DEFAULTS.intensity end
  if not STYLE_ALIASES[cfg.style] then cfg.style = DEFAULTS.style end
  if not VALID_TIMERS[cfg.timers] then cfg.timers = DEFAULTS.timers end
  return cfg
end
CJ.config = charConfig

local function intensityMult()
  return INTENSITY_SCALE[charConfig().intensity] or 1.0
end

-- ------------------------------------------------------------------ custom audio cues --
local SOUND_CUES = {
  fireRelease = { "JuiceFireRelease1.ogg", "JuiceFireRelease2.ogg" },
  crit        = { "JuiceCrit1.ogg", "JuiceCrit2.ogg" },
  clearcast   = { "JuiceClearcast.ogg" },
  pom         = { "JuicePom.ogg" },
  arcanePower = { "JuiceArcanePower.ogg" },
  kill        = { "JuiceKill1.ogg", "JuiceKill2.ogg" },
  interrupt   = { "JuiceInterrupt.ogg" },
  lowMana     = { "JuiceLowMana.ogg" },
}
CJ.SOUNDS = SOUND_CUES

local lastTake = {}

local function sfxEnabled()
  for _, name in ipairs({ "Sound_EnableAllSound", "Sound_EnableSFX" }) do
    local v = try(GetCVar, name)
    if v ~= nil and not isSecret(v) and tostring(v) == "0" then return false end
  end
  return true
end

local function playCue(cueKey)
  local cfg = charConfig()
  if not cfg.enabled or not cfg.audio or not sfxEnabled() then return nil end
  local list = SOUND_CUES[cueKey]
  if not list or #list == 0 then return nil end
  local idx = 1
  if #list > 1 then
    local prev = lastTake[cueKey] or 0
    idx = (prev % #list) + 1
  end
  lastTake[cueKey] = idx
  local path = MEDIA .. list[idx]
  try(PlaySoundFile, path, "SFX")
  return path
end
CJ.playCue = playCue

-- ------------------------------------------------------------------ WoW Forever Arcane/Fire spell catalogs --
local CAST_SPELLS = {
  ["Arcane Wrath"] = { kind = "wrath",       dur = 3.5 },
  ["Arcane Blast"] = { kind = "arcane",      dur = 2.5 },
  ["Pyroblast"]    = { kind = "pyro",        dur = 1.5 },
  ["Fireball"]     = { kind = "fire",        dur = 3.0 },
  ["Scorch"]       = { kind = "scorch",      dur = 1.5 },
  ["Flamestrike"]  = { kind = "flamestrike", dur = 3.0 },
}

local PYRO_IDS = {
  [11366] = true, [12505] = true, [12522] = true, [12523] = true, [12524] = true,
  [12525] = true, [12526] = true, [18809] = true, [33938] = true, [42890] = true, [42891] = true,
}

local MISSILES_IDS = {
  [5143] = true, [5144] = true, [5145] = true, [8416] = true, [8417] = true,
  [10211] = true, [10212] = true, [25345] = true, [38699] = true, [38704] = true, [42843] = true, [42846] = true,
}

local SPELL_ID_NAMES = {
  [11366] = "Pyroblast", [12505] = "Pyroblast", [12522] = "Pyroblast", [12523] = "Pyroblast",
  [12524] = "Pyroblast", [12525] = "Pyroblast", [12526] = "Pyroblast", [18809] = "Pyroblast",
  [33938] = "Pyroblast", [42890] = "Pyroblast", [42891] = "Pyroblast",
  [133] = "Fireball", [143] = "Fireball", [145] = "Fireball", [3140] = "Fireball",
  [8400] = "Fireball", [8401] = "Fireball", [8402] = "Fireball", [10148] = "Fireball",
  [10149] = "Fireball", [10150] = "Fireball", [10151] = "Fireball", [25306] = "Fireball",
  [2948] = "Scorch", [8444] = "Scorch", [8445] = "Scorch", [8446] = "Scorch",
  [10205] = "Scorch", [10206] = "Scorch", [10207] = "Scorch",
  [2136] = "Fire Blast", [2137] = "Fire Blast", [2138] = "Fire Blast", [8412] = "Fire Blast",
  [8413] = "Fire Blast", [10197] = "Fire Blast", [10199] = "Fire Blast",
  [2120] = "Flamestrike", [2121] = "Flamestrike", [8422] = "Flamestrike", [8423] = "Flamestrike",
  [10215] = "Flamestrike", [10216] = "Flamestrike", [27086] = "Flamestrike", [42925] = "Flamestrike", [42926] = "Flamestrike",
  [1449] = "Arcane Explosion", [8437] = "Arcane Explosion", [8438] = "Arcane Explosion", [8439] = "Arcane Explosion",
  [10201] = "Arcane Explosion", [10202] = "Arcane Explosion", [27080] = "Arcane Explosion", [27082] = "Arcane Explosion",
  [42920] = "Arcane Explosion", [42921] = "Arcane Explosion",
  [5143] = "Arcane Missiles", [5144] = "Arcane Missiles", [5145] = "Arcane Missiles",
  [8416] = "Arcane Missiles", [8417] = "Arcane Missiles", [10211] = "Arcane Missiles",
  [10212] = "Arcane Missiles", [25345] = "Arcane Missiles", [38699] = "Arcane Missiles",
  [38704] = "Arcane Missiles", [42843] = "Arcane Missiles", [42846] = "Arcane Missiles",
  [30451] = "Arcane Blast", [42894] = "Arcane Blast", [42896] = "Arcane Blast", [42897] = "Arcane Blast",
  [44425] = "Arcane Barrage", [44780] = "Arcane Barrage", [44781] = "Arcane Barrage",
  [12051] = "Evocation",
  [12043] = "Presence of Mind",
  [12042] = "Arcane Power",
  [12536] = "Clearcasting",
  [26297] = "Berserking", [20554] = "Berserking", [26635] = "Berserking",
}

local function resolveSpellName(spellId, fallback)
  local direct = safeStr(spellId)
  if direct and direct ~= "" then return direct end
  local name = safeStr(fallback)
  if name and name ~= "" then return name end
  local id = safeNum(spellId)
  if id then
    if SPELL_ID_NAMES[id] then return SPELL_ID_NAMES[id] end
    if C_Spell and type(C_Spell.GetSpellName) == "function" then
      local n = safeStr(try(C_Spell.GetSpellName, id))
      if n and n ~= "" then return n end
    end
    local n = safeStr(try(GetSpellInfo, id))
    if n and n ~= "" then return n end
  end
  return nil
end

-- ------------------------------------------------------------------ state --
local state = {
  clock = 0,
  -- Persistent aura / buff states
  clearcasting = false,
  clearcastAge = 0,
  pom = false,
  pomAge = 0,
  arcanePower = false,
  apStart = 0,
  apDuration = 15,
  apEnd = 0,
  apRemaining = 0,
  apIntensify = false,
  -- Troll Berserking & Overdrive
  berserking = false,
  berserkDuration = 10,
  berserkEnd = 0,
  berserkRemaining = 0,
  overdrive = false,
  -- Arcane Blast 1..4 charge gauge
  abStacks = 0,
  abAuraDriven = false,
  abEnd = 0,
  abRemaining = 0,
  abUrgent = false,
  abManaHeat = false,
  abPulseT = 0,
  -- Heating Up 1..3 -> Fast 1.5s Pyroblast (#1 Priority!)
  heatingUp = 0,
  fastPyroReady = false,
  huEnd = 0,
  huRemaining = 0,
  huPulseT = 0,
  huGlowActive = false,
  -- Missile Barrage (Priority #3)
  missileBarrage = false,
  mbAge = 0,
  mbEnd = 0,
  mbRemaining = 0,
  mbGlowActive = false,
  -- Cast / Channel anticipation
  castActive = false,
  castSpell = nil,
  castKind = "fire",
  castStart = 0,
  castEnd = 0,
  castProgress = 0,
  channelActive = false,
  channelKind = nil,
  channelFast = false,
  channelStart = 0,
  channelEnd = 0,
  channelProgress = 0,
  channelNextTick = 0,
  channelTicks = 0,
  channelQueueReady = false,
  -- AoE Combat Juice (Flamestrike & Arcane Explosion)
  flamestrikeBurstCount = 0,
  aeWave = 0,
  aeLastTime = 0,
  aeCastCount = 0,
  aeLastRot = 0,
  -- Smart /stopcasting 0.10s macro pivot buffer
  pendingInterrupt = nil,
  pivotCount = 0,
  -- Rapid Regeneration completion / break / low-HP ready nudge
  rapidRegenDoneT = 0,
  rapidRegenBrokenT = 0,
  rapidRegenNudge = false,
  rapidRegenNudgeArmed = true,
  -- Cooldown ready tracking
  fireBlastOnCd = false,
  arcaneWrathOnCd = false,
  pomOnCd = false,
  apOnCd = false,
  burstReadyNotified = false,
  readyCueCount = 0,
  fireBlastSynergyCount = 0,
  arcaneWrathReadyCount = 0,
  -- Survival & mana
  manaFrac = 1.0,
  lowMana = false,
  lowManaArmed = true,
  lowHealth = false,
  -- Killing blow momentum & interrupt state
  killStreak = 0,
  interruptLabelT = 0,
  -- HyperHDR perimeter status & transient edge flash
  activePerimeter = nil,
  edgeFlashT = 0,
  edgeFlashDur = 0.45,
  edgeFlashR = 1,
  edgeFlashG = 0.72,
  edgeFlashB = 0.2,
  edgeFlashA = 0.55,
  -- Damped micro-spring recoil
  recoilX = 0,
  recoilY = 0,
  recoilVelX = 0,
  recoilVelY = 0,
  recoilScale = 0,
  recoilScaleVel = 0,
  -- Transient visual bursts & sparks
  bursts = {},
  -- Audition / preview expiration timers
  auditionClearcastEnd = 0,
  auditionPomEnd = 0,
  auditionApEnd = 0,
  auditionBerserkEnd = 0,
  auditionAbEnd = 0,
  auditionHuEnd = 0,
  auditionMbEnd = 0,
  auditionLowManaEnd = 0,
  auditionCastEnd = 0,
  auditionChannelEnd = 0,
}
CJ.state = state

-- ------------------------------------------------------------------ Forever 12.0 event & aura probe --
local PROBE_EVENTS = {
  "COMBAT_LOG_EVENT_UNFILTERED",
  "UNIT_COMBAT",
  "UNIT_AURA",
  "UNIT_SPELLCAST_START",
  "UNIT_SPELLCAST_SUCCEEDED",
  "UNIT_SPELLCAST_INTERRUPTED",
  "UNIT_SPELLCAST_CHANNEL_START",
  "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW",
  "PARTY_KILL",
  "UNIT_POWER_UPDATE",
  "UNIT_HEALTH",
}

local probe = {
  active = false,
  counts = {},
  auras = { HELPFUL = {}, HARMFUL = {} },
}
CJ.probe = probe

local function resetProbeCounts()
  probe.counts = {}
  probe.auras = { HELPFUL = {}, HARMFUL = {} }
  for _, ev in ipairs(PROBE_EVENTS) do
    probe.counts[ev] = { clean = 0, secret = 0 }
  end
end
resetProbeCounts()

local function recordProbe(event, hasSecret)
  if not probe.active then return end
  local c = probe.counts[event]
  if not c then
    c = { clean = 0, secret = 0 }
    probe.counts[event] = c
  end
  if hasSecret then c.secret = c.secret + 1 else c.clean = c.clean + 1 end
end

local function recordProbeAura(filter, name, stacks)
  if not probe.active or not name or name == "" then return end
  local bucket = probe.auras[filter]
  if not bucket then
    bucket = {}
    probe.auras[filter] = bucket
  end
  local prev = bucket[name] or 0
  local n = safeNum(stacks, 0)
  bucket[name] = n > prev and n or prev
end

local function formatAuraBucket(bucket)
  local keys = {}
  for name in pairs(bucket or {}) do keys[#keys + 1] = name end
  sort(keys)
  local parts = {}
  for _, name in ipairs(keys) do
    local s = bucket[name] or 0
    parts[#parts + 1] = s > 1 and format("%s (x%d)", name, s) or name
  end
  return concat(parts, ", ")
end

local function printProbeReport(reason)
  local lines = {}
  for _, ev in ipairs(PROBE_EVENTS) do
    local c = probe.counts[ev]
    if c and (c.clean > 0 or c.secret > 0) then
      local tag = c.secret > 0 and (c.clean > 0 and "mixed" or "secret") or "clean"
      lines[#lines + 1] = format("  %s: %d clean, %d secret (%s)", ev, c.clean, c.secret, tag)
    end
  end
  local helpfulStr = formatAuraBucket(probe.auras.HELPFUL)
  local harmfulStr = formatAuraBucket(probe.auras.HARMFUL)
  if helpfulStr ~= "" then lines[#lines + 1] = "  Player HELPFUL auras: " .. helpfulStr end
  if harmfulStr ~= "" then lines[#lines + 1] = "  Player HARMFUL auras: " .. harmfulStr end

  if #lines == 0 then
    chatPrint("Juice Probe (" .. tostring(reason or "done") .. "): no combat events or player auras recorded yet.")
  else
    chatPrint("Juice Probe (" .. tostring(reason or "report") .. ") — " .. #lines .. " entries:")
    for _, ln in ipairs(lines) do chatPrint(ln) end
  end
end

function CJ.toggleProbe(forceState)
  local want = forceState
  if want == nil then want = not probe.active end
  if want then
    resetProbeCounts()
    probe.active = true
    chatPrint("Juice Probe ON (/ff juiceprobe): recording clean vs secret events + non-secret player aura names in combat.")
  else
    probe.active = false
    printProbeReport("toggled off")
  end
  if CJ.refreshPanel then CJ.refreshPanel() end
  return probe.active
end

-- ------------------------------------------------------------------ HUD overlay, HyperHDR strips & pooled renderer --
local ADD_TEX = {
  JuiceEmberBurst = true,
  JuiceArcaneSigil = true,
  FavorGlow = true,
  FavorRing = true,
  FavorTwinkle = true,
  FavorGlint = true,
}

local LAYERS = { "BACKGROUND", "BORDER", "ARTWORK", "OVERLAY" }

local hud = try(CreateFrame, "Frame", "FantasyForceCombatJuiceHUD", UIParent)
if hud then
  hud:SetAllPoints(UIParent)
  try(hud.SetFrameStrata, hud, "LOW")
  try(hud.SetFrameLevel, hud, 20)
  try(hud.EnableMouse, hud, false)
  hud:Hide()
end
CJ.hud = hud

-- 4 flush 0px HyperHDR perimeter gradient strips (66px inward fade) + 16px outer HyperHDR saturation boost rim
local function makeEdgeSet(depth, sublevel)
  local set = {}
  if not hud or not UIParent then return set end
  local sides = { "top", "bottom", "left", "right" }
  for _, side in ipairs(sides) do
    local t = hud:CreateTexture(nil, "BACKGROUND", nil, sublevel)
    t:SetTexture(WHITE)
    try(t.SetBlendMode, t, "BLEND")
    t:ClearAllPoints()
    if side == "top" then
      t:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
      t:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", 0, 0)
      t:SetHeight(depth)
    elseif side == "bottom" then
      t:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
      t:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, 0)
      t:SetHeight(depth)
    elseif side == "left" then
      t:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
      t:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
      t:SetWidth(depth)
    else
      t:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", 0, 0)
      t:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, 0)
      t:SetWidth(depth)
    end
    t:Hide()
    set[side] = t
  end
  return set
end

local edgeStrips = makeEdgeSet(66, 1)
local hyperRim = makeEdgeSet(16, 2)
CJ.edgeStrips = edgeStrips
CJ.hyperRim = hyperRim

local function hidePerimeter()
  state.activePerimeter = nil
  for _, side in ipairs({ "top", "bottom", "left", "right" }) do
    if edgeStrips[side] then edgeStrips[side]:Hide() end
    if hyperRim[side] then hyperRim[side]:Hide() end
  end
end

local function applySideStrip(tex, side, r, g, b, a)
  if not tex or a <= 0.003 then
    if tex then tex:Hide() end
    return
  end
  local cOn = makeColor(r, g, b, clamp01(a))
  local cOff = makeColor(r, g, b, 0)
  if side == "top" then
    try(tex.SetGradient, tex, "VERTICAL", cOff, cOn)
  elseif side == "bottom" then
    try(tex.SetGradient, tex, "VERTICAL", cOn, cOff)
  elseif side == "left" then
    try(tex.SetGradient, tex, "HORIZONTAL", cOn, cOff)
  else
    try(tex.SetGradient, tex, "HORIZONTAL", cOff, cOn)
  end
  tex:SetAlpha(1)
  tex:Show()
end

-- Draws 4 flush 0px perimeter strips; optional side color lets TOP/BOTTOM hold #1 priority while LEFT/RIGHT hold Overdrive
local function drawPerimeter(tag, r, g, b, alpha, sr, sg, sb, salpha)
  local cfg = charConfig()
  if not hud or not cfg.vignettes or alpha <= 0.004 then
    hidePerimeter()
    return
  end
  state.activePerimeter = tag
  local hr, hg, hb = boostHyper(r, g, b)
  local hsr, hsg, hsb
  if sr then hsr, hsg, hsb = boostHyper(sr, sg, sb) end
  local boost = cfg.hyperHdr and true or false

  for _, side in ipairs({ "top", "bottom", "left", "right" }) do
    local isLR = side == "left" or side == "right"
    local cr, cg, cb, ca = r, g, b, alpha
    local br, bg, bb = hr, hg, hb
    if isLR and sr then
      cr, cg, cb, ca = sr, sg, sb, salpha or alpha
      br, bg, bb = hsr, hsg, hsb
    end
    applySideStrip(edgeStrips[side], side, cr, cg, cb, clamp01(ca))
    if boost then
      local rimA = clamp01(ca * 1.45 + 0.24)
      applySideStrip(hyperRim[side], side, br, bg, bb, rimA)
    elseif hyperRim[side] then
      hyperRim[side]:Hide()
    end
  end
end

local texPool = { list = {}, used = 0, lit = 0 }
local wordPool = { list = {}, used = 0, lit = 0 }

local function beginDraw()
  texPool.used = 0
  wordPool.used = 0
end

local function endDraw()
  for i = texPool.used + 1, texPool.lit do
    texPool.list[i].t:Hide()
  end
  texPool.lit = texPool.used
  for i = wordPool.used + 1, wordPool.lit do
    wordPool.list[i].fs:Hide()
  end
  wordPool.lit = wordPool.used
end

local function drawSprite(file, depth, x, y, w, h, alpha, rot, r, g, b, blendOverride, u0, u1, v0, v1)
  if not hud or alpha <= 0.003 then return nil end
  local aw, ah = abs(w), abs(h)
  if aw < 0.5 or ah < 0.5 then return nil end
  texPool.used = texPool.used + 1
  local slot = texPool.list[texPool.used]
  if not slot then
    slot = { t = hud:CreateTexture(nil, "ARTWORK"), hasTc = false }
    texPool.list[texPool.used] = slot
  end
  local t = slot.t
  if file == "SOLID" then
    try(t.SetColorTexture, t, r or 1, g or 1, b or 1, 1)
    slot.file = "SOLID"
  else
    if slot.file ~= file then
      t:SetTexture(MEDIA .. file)
      slot.file = file
    end
    t:SetVertexColor(r or 1, g or 1, b or 1, 1)
  end
  if u0 ~= nil then
    try(t.SetTexCoord, t, u0, u1, v0, v1)
    slot.hasTc = true
  elseif slot.hasTc then
    try(t.SetTexCoord, t, 0, 1, 0, 1)
    slot.hasTc = false
  end
  local blend = blendOverride or (ADD_TEX[file] and "ADD" or "BLEND")
  if slot.blend ~= blend then
    try(t.SetBlendMode, t, blend)
    slot.blend = blend
  end
  if slot.depth ~= depth then
    try(t.SetDrawLayer, t, LAYERS[floor(depth / 16) + 1] or "ARTWORK", (depth % 16) - 8)
    slot.depth = depth
  end
  t:ClearAllPoints()
  -- Strictly pixel offsets from UIParent CENTER: 32:9 ultrawide safe!
  t:SetPoint("CENTER", hud, "CENTER", x, y)
  t:SetSize(aw, ah)
  t:SetAlpha(alpha > 1 and 1 or alpha)
  try(t.SetRotation, t, rot or 0)
  t:Show()
  return t
end

-- Crisp borderless drop-shadowed 0.0 countdown numeral ONLY (zero backing boxes, zero words!)
local function drawCountdown(rem, x, y, size, r, g, b, alpha)
  if not hud or charConfig().timers ~= "low" then return nil end
  if not rem or rem <= 0 or (alpha or 1) <= 0.004 then return nil end
  local text = format("%.1f", max(0.1, rem))
  local a = (alpha or 1) > 1 and 1 or (alpha or 1)
  wordPool.used = wordPool.used + 1
  local slot = wordPool.list[wordPool.used]
  if not slot then
    local fs = hud:CreateFontString(nil, "OVERLAY")
    try(fs.SetDrawLayer, fs, "OVERLAY", 7)
    try(fs.SetShadowOffset, fs, 1, -1)
    try(fs.SetShadowColor, fs, 0, 0, 0, 0.96)
    slot = { fs = fs }
    wordPool.list[wordPool.used] = slot
  end
  local fs = slot.fs
  if slot.size ~= size then
    if not try(fs.SetFont, fs, FONT, size, "OUTLINE") then
      try(fs.SetFontObject, fs, NumberFontNormal)
    end
    slot.size = size
  end
  if slot.text ~= text then
    fs:SetText(text)
    slot.text = text
  end
  fs:ClearAllPoints()
  fs:SetPoint("CENTER", hud, "CENTER", x, y)
  fs:SetTextColor(r or 1, g or 0.95, b or 0.80, 1)
  fs:SetAlpha(a)
  fs:Show()
  return fs
end

-- Sculpted antique-bronze fluid horizontal conduit (JuiceConduitFrame.tga + UV-scrolled JuicePlasmaFlow.tga + tip spark)
local function drawHorizontalConduit(x, y, frameW, frameH, frac, r, g, b, alpha, scrollSpeed, queueFrac, queueReady, m)
  frac = clamp01(frac)
  local troughW = frameW * 0.70
  local troughH = frameH * 0.42
  local leftX = x - troughW * 0.5

  -- Recessed dark obsidian trough inside the hollow frame
  drawSprite("SOLID", 24, x, y, troughW + 2, troughH + 2, 0.88 * alpha, 0, 0.04, 0.02, 0.07, "BLEND")

  if frac > 0.005 then
    local fillW = max(3, troughW * frac)
    local fillX = leftX + fillW * 0.5
    -- Seamless horizontal UV scroll inside [0..0.5] window (2x horizontally tiled JuicePlasmaFlow.tga)
    local u0 = 0.5 - ((state.clock * (scrollSpeed or 0.28)) % 0.5)
    local uSpan = max(0.06, min(0.50, 0.50 * frac))
    local u1 = min(1.0, u0 + uSpan)
    drawSprite("JuicePlasmaFlow", 27, fillX, y, fillW, troughH, 0.96 * alpha, 0, r, g, b, "BLEND", u0, u1, 0.04, 0.96)
    drawSprite("JuicePlasmaFlow", 28, fillX, y, fillW, troughH * 0.72, 0.42 * alpha * m, 0,
      min(1, r + 0.22), min(1, g + 0.22), min(1, b + 0.22), "ADD", u0, u1, 0.14, 0.86)

    -- Bright additive leading-edge spark tracking exact fill tip
    local tipX = leftX + fillW
    drawSprite("FavorGlow", 34, tipX, y, 26 * m, troughH * 2.1 * m, 0.82 * alpha, 0,
      min(1, r + 0.20), min(1, g + 0.24), min(1, b + 0.24), "ADD")
    drawSprite("FavorTwinkle", 35, tipX, y, 18 * m, 18 * m, 0.95 * alpha, state.clock * 3.8,
      1.0, 0.96, 0.90, "ADD")
  end

  -- Optional 400ms SpellQueueWindow channel-end timing notch
  if queueFrac and queueFrac > 0.05 and queueFrac < 0.98 then
    local qx = leftX + troughW * queueFrac
    drawSprite("SOLID", 30, qx, y, 2, troughH + 2, queueReady and 0.98 or 0.60, 0,
      queueReady and 0.92 or 0.62, 1.0, 1.0, "BLEND")
    if queueReady then
      drawSprite("FavorGlow", 33, qx, y, 18 * m, troughH * 2.0 * m, 0.86, 0, 0.68, 0.98, 1.0, "ADD")
    end
  end

  -- Hand-painted dark antique-bronze & runic frame cleanly overlaid on top
  drawSprite("JuiceConduitFrame", 32, x, y, frameW, frameH, alpha, 0, 1.0, 0.98, 0.95, "BLEND")
end

-- Vertically UV-scrolled plasma fill rising bottom-to-top inside a vertical column (seamless wrap in [0..1])
local function drawVerticalPlasmaSlice(x, bottomY, w, h, alpha, r, g, b, blend, scrollSpeed, phaseOffset)
  if h < 1.5 or alpha <= 0.003 then return end
  local v0 = (state.clock * (scrollSpeed or 0.34) + (phaseOffset or 0)) % 1.0
  local vSpan = max(0.14, min(0.96, h / 145))
  local u0, u1 = 0.14, 0.28
  local depth = blend == "ADD" and 28 or 27
  if v0 + vSpan <= 1.0 then
    drawSprite("JuicePlasmaFlow", depth, x, bottomY + h * 0.5, w, h, alpha, 0, r, g, b, blend, u0, u1, v0, v0 + vSpan)
  else
    local fracA = (1.0 - v0) / vSpan
    local hA = h * fracA
    local hB = h - hA
    -- Upper segment (samples v0..1.0) + lower segment (samples 0.0..rem) for zero-seam continuous upward rise
    if hA >= 0.8 then
      drawSprite("JuicePlasmaFlow", depth, x, bottomY + hB + hA * 0.5, w, hA, alpha, 0, r, g, b, blend, u0, u1, v0, 1.0)
    end
    if hB >= 0.8 then
      drawSprite("JuicePlasmaFlow", depth, x, bottomY + hB * 0.5, w, hB, alpha, 0, r, g, b, blend, u0, u1, 0.0, (v0 + vSpan) - 1.0)
    end
  end
end

-- Sculpted antique-bronze vertical charge column (Design A: Left 4-notch Arcane Blast, Right 3-notch Heating Up)
local function drawVerticalColumn(x, y, colW, colH, frac, notches, litCount, r, g, b, alpha, scrollSpeed, surgeFrac, glowR, glowG, glowB, glowAlpha, m)
  frac = clamp01(frac)
  local troughW = colW - 6
  local troughH = colH - 10
  local bottomY = y - troughH * 0.5

  -- Optional outer overcharge / mana-heat column aura
  if glowAlpha and glowAlpha > 0.01 then
    drawSprite("FavorGlow", 18, x, y, colW * 2.8 * m, colH * 1.18, glowAlpha, 0, glowR or r, glowG or g, glowB or b, "ADD")
  end

  -- Sculpted dark antique-bronze outer bevel + gold highlight trim + dark obsidian trough
  drawSprite("SOLID", 22, x, y, colW + 4, colH + 4, 0.94 * alpha, 0, 0.14, 0.10, 0.06, "BLEND")
  drawSprite("SOLID", 23, x, y, colW + 2, colH + 2, 0.96 * alpha, 0, 0.54, 0.40, 0.20, "BLEND")
  drawSprite("SOLID", 24, x, y, colW - 2, colH - 4, 0.96 * alpha, 0, 0.24, 0.17, 0.09, "BLEND")
  drawSprite("SOLID", 25, x, y, troughW, troughH, 0.92 * alpha, 0, 0.04, 0.02, 0.07, "BLEND")

  -- Pointed bronze-and-crystal top & bottom column caps
  for _, sgn in ipairs({ -1, 1 }) do
    local capY = y + sgn * (colH * 0.5 + 4)
    drawSprite("SOLID", 31, x, capY, colW * 0.82, 5, 0.96 * alpha, 0, 0.58, 0.44, 0.22, "BLEND")
    drawSprite("FavorDisc", 32, x, capY + sgn * 4, 11, 11, 0.94 * alpha, 0, 0.46, 0.36, 0.22, "BLEND")
    drawSprite("FavorDisc", 33, x, capY + sgn * 4, 6.5, 6.5, 0.94 * alpha, 0,
      frac >= 0.99 and r or 0.44, frac >= 0.99 and g or 0.40, frac >= 0.99 and b or 0.56, "BLEND")
  end

  -- Mid-cast translucent rising surge (climbing smoothly toward next notch while casting Arcane Blast!)
  if surgeFrac and surgeFrac > frac + 0.01 then
    local sf = clamp01(surgeFrac)
    local surgeBaseY = bottomY + troughH * frac
    local surgeH = troughH * (sf - frac)
    drawVerticalPlasmaSlice(x, surgeBaseY, troughW, surgeH, 0.52 * alpha, min(1, r + 0.14), min(1, g + 0.22), 1.0, "BLEND", (scrollSpeed or 0.34) * 1.4, 0.27)
    local surgeTipY = bottomY + troughH * sf
    drawSprite("FavorGlow", 33, x, surgeTipY, troughW * 1.9 * m, 18 * m, 0.62 * alpha, 0, 0.88, 0.64, 1.0, "ADD")
  end

  -- Main flowing bottom-to-top UV-scrolled plasma fill
  if frac > 0.005 then
    local fillH = max(4, troughH * frac)
    drawVerticalPlasmaSlice(x, bottomY, troughW, fillH, 0.98 * alpha, r, g, b, "BLEND", scrollSpeed, 0)
    drawVerticalPlasmaSlice(x, bottomY, troughW * 0.78, fillH, 0.54 * alpha * m,
      min(1, r + 0.24), min(1, g + 0.24), min(1, b + 0.24), "ADD", scrollSpeed, 0.11)

    -- Crisp bright leading-edge spark tracking exact fill top
    local tipY = bottomY + fillH
    drawSprite("FavorGlow", 34, x, tipY, colW * 1.7 * m, 22 * m, 0.82 * alpha, 0,
      min(1, r + 0.20), min(1, g + 0.24), min(1, b + 0.24), "ADD")
    drawSprite("FavorTwinkle", 35, x, tipY, 18 * m, 18 * m, 0.94 * alpha, state.clock * 4.2,
      1.0, 0.96, 0.88, "ADD")
  end

  -- Distinct luminous notch dividers & outer side jewel pips (1..notches)
  local sideDir = x < 0 and -1 or 1
  for n = 1, notches do
    local tierY = bottomY + troughH * ((n - 0.5) / notches)
    local lit = n <= litCount
    if n < notches then
      local divY = bottomY + troughH * (n / notches)
      drawSprite("SOLID", 30, x, divY, troughW + 4, 2.5, 0.92 * alpha, 0, 0.16, 0.11, 0.07, "BLEND")
      drawSprite("SOLID", 31, x, divY + 1, troughW + 2, 1.0, 0.72 * alpha, 0,
        lit and min(1, r + 0.2) or 0.48, lit and min(1, g + 0.2) or 0.36, lit and min(1, b + 0.2) or 0.20, "BLEND")
    end
    local pipX = x + sideDir * (colW * 0.5 + 8)
    if lit then
      drawSprite("FavorDisc", 31, pipX, tierY, 7.5, 7.5, 0.96 * alpha, 0, r, g, b, "BLEND")
      drawSprite("FavorGlow", 32, pipX, tierY, 18 * m, 18 * m, 0.66 * alpha, 0, r, g, b, "ADD")
    else
      drawSprite("FavorDisc", 29, pipX, tierY, 5.5, 5.5, 0.42 * alpha, 0, 0.30, 0.24, 0.36, "BLEND")
    end
  end
end

-- Razor-slim UV-scrolled energy thread (Design C: Minimalist Glow, HyperHDR-first)
local function drawMinimalThread(x, y, threadW, threadH, frac, r, g, b, alpha, scrollSpeed, queueFrac, queueReady, m)
  frac = clamp01(frac)
  local leftX = x - threadW * 0.5
  drawSprite("SOLID", 24, x, y, threadW + 2, threadH + 2, 0.76 * alpha, 0, 0.04, 0.02, 0.07, "BLEND")
  if frac > 0.005 then
    local fillW = max(3, threadW * frac)
    local fillX = leftX + fillW * 0.5
    local u0 = 0.5 - ((state.clock * (scrollSpeed or 0.30)) % 0.5)
    local u1 = min(1.0, u0 + max(0.06, min(0.50, 0.50 * frac)))
    drawSprite("JuicePlasmaFlow", 27, fillX, y, fillW, threadH, 0.96 * alpha, 0, r, g, b, "BLEND", u0, u1, 0.16, 0.84)
    local tipX = leftX + fillW
    drawSprite("FavorGlow", 33, tipX, y, 18 * m, 14 * m, 0.78 * alpha, 0, min(1, r + 0.2), min(1, g + 0.2), min(1, b + 0.2), "ADD")
    drawSprite("FavorTwinkle", 34, tipX, y, 13 * m, 13 * m, 0.90 * alpha, state.clock * 4.2, 1.0, 0.96, 0.90, "ADD")
  end
  if queueFrac and queueFrac > 0.05 and queueFrac < 0.98 then
    local qx = leftX + threadW * queueFrac
    drawSprite("SOLID", 30, qx, y, 2, threadH + 2, queueReady and 0.96 or 0.55, 0, 0.80, 1.0, 1.0, "BLEND")
  end
end

-- ------------------------------------------------------------------ bursts, flash & spring recoil --
local function wakeHud()
  if not hud or not charConfig().enabled then return end
  if not hud:IsShown() then hud:Show() end
end

local function triggerEdgeFlash(r, g, b, dur, alpha)
  if not charConfig().enabled then return end
  state.edgeFlashR = r or 1
  state.edgeFlashG = g or 0.7
  state.edgeFlashB = b or 0.2
  state.edgeFlashDur = dur or 0.45
  state.edgeFlashT = state.edgeFlashDur
  state.edgeFlashA = alpha or 0.56
  wakeHud()
end

local function addBurst(kind, opts)
  if not charConfig().enabled then return end
  opts = opts or {}
  local m = intensityMult()
  local list = state.bursts
  if #list >= 28 then table.remove(list, 1) end
  list[#list + 1] = {
    kind = kind,
    age = 0,
    dur = opts.dur or 0.45,
    x = opts.x or 0,
    y = opts.y or 0,
    size = (opts.size or 160) * m,
    r = opts.r or 1,
    g = opts.g or 0.68,
    b = opts.b or 0.22,
    alpha = opts.alpha or 0.9,
    rot = opts.rot or (hash(state.clock * 17.3, #list) * 6.28),
    spin = opts.spin or 0.8,
    seed = opts.seed or (#list + floor(state.clock * 100)),
    sparks = opts.sparks or 0,
    wave = opts.wave or 1,
  }
  wakeHud()
end

local function impulseRecoil(vx, vy, vscale)
  if not charConfig().enabled then return end
  local m = intensityMult()
  state.recoilVelX = state.recoilVelX + (vx or 0) * m
  state.recoilVelY = state.recoilVelY + (vy or 0) * m
  state.recoilScaleVel = state.recoilScaleVel + (vscale or 0) * m
  wakeHud()
end

-- ------------------------------------------------------------------ trigger handlers --
local function updateOverdriveFlag()
  state.overdrive = (state.arcanePower and state.berserking) and true or false
end

local function updateManaHeatFlag()
  state.abManaHeat = (state.abStacks >= 4 and state.manaFrac < 0.35) and true or false
end

local function onClearcastGain(fromAudition)
  if not charConfig().enabled then return end
  local was = state.clearcasting
  state.clearcasting = true
  state.clearcastAge = 0
  if fromAudition then state.auditionClearcastEnd = nowTime() + 4.0 end
  if not was or fromAudition then
    playCue("clearcast")
    addBurst("periphArcane", { dur = 0.42, x = -205, y = -36, size = 110, r = 0.82, g = 0.52, b = 1.0, alpha = 0.56, spin = 1.2, sparks = 5 })
    addBurst("periphArcane", { dur = 0.42, x = 205, y = -36, size = 110, r = 0.82, g = 0.52, b = 1.0, alpha = 0.56, spin = -1.2, sparks = 5 })
    impulseRecoil(0, 0, 1.1)
  end
  wakeHud()
end

local function onClearcastSpend()
  if not state.clearcasting then return end
  state.clearcasting = false
  state.auditionClearcastEnd = 0
  addBurst("periphArcane", { dur = 0.36, x = 0, y = -140, size = 128, r = 0.92, g = 0.72, b = 1.0, alpha = 0.65, spin = -1.8, sparks = 6 })
  impulseRecoil(0, 0, 1.2)
  wakeHud()
end

local function onPomGain(fromAudition)
  if not charConfig().enabled then return end
  local was = state.pom
  state.pom = true
  state.pomAge = 0
  if fromAudition then state.auditionPomEnd = nowTime() + 4.5 end
  if not was or fromAudition then
    playCue("pom")
    addBurst("periphArcane", { dur = 0.45, x = -212, y = 48, size = 116, r = 1.0, g = 0.80, b = 0.48, alpha = 0.62, spin = -1.6, sparks = 5 })
    addBurst("periphArcane", { dur = 0.45, x = 212, y = 48, size = 116, r = 1.0, g = 0.80, b = 0.48, alpha = 0.62, spin = 1.6, sparks = 5 })
    impulseRecoil(0, 0, 1.3)
  end
  wakeHud()
end

local function onPomSpend()
  if not state.pom then return end
  state.pom = false
  state.auditionPomEnd = 0
  addBurst("periphArcane", { dur = 0.46, x = 0, y = -138, size = 156, r = 1.0, g = 0.84, b = 0.58, alpha = 0.78, spin = 2.2, sparks = 10 })
  impulseRecoil(0, -68, 2.0)
  wakeHud()
end

local function onArcanePowerGain(duration, expirationTime, fromAudition)
  if not charConfig().enabled then return end
  local t = nowTime()
  local dur = safeNum(duration, 15)
  if dur <= 0 then dur = 15 end
  local expT = safeNum(expirationTime, 0)
  if expT <= t then expT = t + dur end
  local was = state.arcanePower
  state.arcanePower = true
  state.apDuration = dur
  state.apStart = expT - dur
  state.apEnd = expT
  state.apRemaining = expT - t
  state.apIntensify = state.apRemaining <= 3.0
  updateOverdriveFlag()
  if fromAudition then state.auditionApEnd = expT end
  if not was or fromAudition then
    playCue("arcanePower")
    local r = state.overdrive and 0.98 or 0.72
    local g = state.overdrive and 0.22 or 0.36
    local b = state.overdrive and 0.76 or 1.0
    addBurst("periphArcane", { dur = 0.55, x = 0, y = -135, size = 160, r = r, g = g, b = b, alpha = 0.72, spin = 1.5, sparks = 10 })
    impulseRecoil(0, 0, 1.6)
  end
  wakeHud()
end

local function onArcanePowerEnd()
  state.arcanePower = false
  state.apRemaining = 0
  state.apIntensify = false
  state.auditionApEnd = 0
  updateOverdriveFlag()
end

local function onBerserkingGain(duration, expirationTime, fromAudition)
  if not charConfig().enabled then return end
  local t = nowTime()
  local dur = safeNum(duration, 10)
  if dur <= 0 then dur = 10 end
  local expT = safeNum(expirationTime, 0)
  if expT <= t then expT = t + dur end
  local was = state.berserking
  state.berserking = true
  state.berserkDuration = dur
  state.berserkEnd = expT
  state.berserkRemaining = expT - t
  updateOverdriveFlag()
  if fromAudition then state.auditionBerserkEnd = expT end
  if not was or fromAudition then
    addBurst("periphArcane", {
      dur = 0.48, x = 0, y = -135, size = 148,
      r = state.overdrive and 0.98 or 1.0,
      g = state.overdrive and 0.24 or 0.42,
      b = state.overdrive and 0.72 or 0.16,
      alpha = 0.70, spin = -1.8, sparks = 8,
    })
    impulseRecoil(0, 0, 1.5)
  end
  wakeHud()
end

local function onBerserkingEnd()
  state.berserking = false
  state.berserkRemaining = 0
  state.berserkEnd = 0
  state.auditionBerserkEnd = 0
  updateOverdriveFlag()
end

local function onArcaneBlastUpdate(stacks, expirationTime, fromAura, fromAudition)
  local prev = state.abStacks
  local t = nowTime()
  stacks = max(0, min(4, floor(safeNum(stacks, 0))))
  state.abStacks = stacks
  if fromAura ~= nil then state.abAuraDriven = fromAura and stacks > 0 end
  if stacks > 0 then
    local expT = safeNum(expirationTime, 0)
    if expT <= t then expT = t + 8.0 end
    state.abEnd = expT
    state.abRemaining = max(0, expT - t)
    state.abUrgent = state.abRemaining > 0 and state.abRemaining < 2.5
    if fromAudition then state.auditionAbEnd = t + 8.0 end
    if stacks > prev or fromAudition then
      state.abPulseT = 0.36
      local isVert = charConfig().style == "vertical"
      local pipX = isVert and -165 or (-96 + (stacks - 1) * 22)
      local pipY = isVert and (-70 + (stacks / 4) * 140) or -184
      addBurst("abPip", {
        dur = 0.28, x = pipX, y = pipY, size = stacks == 4 and 76 or 52,
        r = stacks == 4 and 1.0 or 0.84, g = stacks == 4 and 0.46 or 0.32, b = 1.0,
        alpha = 0.86, sparks = stacks == 4 and 6 or 3,
      })
    end
    updateManaHeatFlag()
    wakeHud()
  else
    state.abAuraDriven = false
    state.abEnd = 0
    state.abRemaining = 0
    state.abUrgent = false
    state.abManaHeat = false
    state.auditionAbEnd = 0
  end
end

local function onHeatingUpUpdate(stacks, expirationTime, fromAudition)
  local prev = state.heatingUp
  local t = nowTime()
  stacks = max(0, min(3, floor(safeNum(stacks, 0))))
  state.heatingUp = stacks
  state.fastPyroReady = stacks >= 3
  if stacks > 0 then
    local expT = safeNum(expirationTime, 0)
    if expT <= t then expT = t + 12.0 end
    state.huEnd = expT
    state.huRemaining = max(0, expT - t)
    if fromAudition then state.auditionHuEnd = t + 7.5 end
    if stacks > prev or (fromAudition and stacks == 3) then
      state.huPulseT = 0.38
      local isVert = charConfig().style == "vertical"
      local px = isVert and 165 or (42 + (stacks - 1) * 26)
      local py = isVert and (-60 + (stacks / 3) * 124) or -184
      if stacks >= 3 then
        playCue("fireRelease")
        addBurst("emberCrit", {
          dur = 0.54, x = px, y = isVert and 78 or py, size = 148,
          r = 1.0, g = 0.78, b = 0.16, alpha = 0.94, spin = 1.4, sparks = 10,
        })
        triggerEdgeFlash(1.0, 0.64, 0.08, 0.42, 0.58)
        impulseRecoil(0, -48, 1.4)
      else
        addBurst("huPip", {
          dur = 0.28, x = px, y = py, size = 54,
          r = 1.0, g = 0.58, b = 0.14, alpha = 0.84, sparks = 4,
        })
      end
    end
    wakeHud()
  else
    state.fastPyroReady = false
    state.huEnd = 0
    state.huRemaining = 0
    state.huGlowActive = false
    state.auditionHuEnd = 0
  end
end

local function onMissileBarrageGain(expirationTime, fromAudition)
  if not charConfig().enabled then return end
  local t = nowTime()
  local was = state.missileBarrage
  state.missileBarrage = true
  if not was or fromAudition then state.mbAge = 0 end
  local expT = safeNum(expirationTime, 0)
  if expT <= t then expT = t + (fromAudition and 5.0 or 15.0) end
  state.mbEnd = expT
  state.mbRemaining = max(0, expT - t)
  if fromAudition then state.auditionMbEnd = expT end
  if not was or fromAudition then
    playCue("clearcast")
    addBurst("periphArcane", {
      dur = 0.44, x = -210, y = -8, size = 112, r = 0.28, g = 0.86, b = 1.0, alpha = 0.62, spin = -1.6, sparks = 5,
    })
    addBurst("periphArcane", {
      dur = 0.44, x = 210, y = -8, size = 112, r = 0.28, g = 0.86, b = 1.0, alpha = 0.62, spin = 1.6, sparks = 5,
    })
    if not state.fastPyroReady then
      triggerEdgeFlash(0.16, 0.84, 1.0, 0.36, 0.48)
    end
    impulseRecoil(0, 0, 1.2)
  end
  wakeHud()
end

local function onMissileBarrageEnd()
  state.missileBarrage = false
  state.mbEnd = 0
  state.mbRemaining = 0
  state.mbGlowActive = false
  state.auditionMbEnd = 0
end

local function onFireCrit(isIgniteOrImpact)
  if not charConfig().enabled then return end
  local streakBoost = 1 + min(max(state.killStreak - 1, 0), 4) * 0.12
  if not isIgniteOrImpact then
    playCue("crit")
    impulseRecoil((hash(state.clock, 7) - 0.5) * 32, -88 * streakBoost, 2.2 * streakBoost)
  else
    impulseRecoil(0, -42, 1.1)
  end
  local rimAng = hash(state.clock * 13.7, #state.bursts + 3) * 2 * pi
  local rimR = 168
  addBurst("emberCrit", {
    dur = isIgniteOrImpact and 0.36 or 0.48,
    x = cos(rimAng) * rimR,
    y = sin(rimAng) * rimR,
    size = (isIgniteOrImpact and 98 or 136) * streakBoost,
    r = 1.0, g = isIgniteOrImpact and 0.62 or 0.76, b = 0.22,
    alpha = isIgniteOrImpact and 0.78 or 0.90,
    spin = 1.2,
    sparks = isIgniteOrImpact and 5 or 10,
  })
  wakeHud()
end

local function onFlamestrikeRelease()
  if not charConfig().enabled then return end
  state.flamestrikeBurstCount = state.flamestrikeBurstCount + 1
  playCue("fireRelease")
  -- Flanking upward fiery pillar blooms on the lower/side periphery (100% open center!)
  addBurst("flamestrikePillar", {
    dur = 0.62, x = -158, y = -58, size = 152,
    r = 1.0, g = 0.48, b = 0.10, alpha = 0.92, spin = 1.4, sparks = 8,
  })
  addBurst("flamestrikePillar", {
    dur = 0.62, x = 158, y = -58, size = 152,
    r = 1.0, g = 0.48, b = 0.10, alpha = 0.92, spin = -1.4, sparks = 8,
  })
  triggerEdgeFlash(1.0, 0.38, 0.08, 0.50, 0.62)
  impulseRecoil(0, -56, 1.4)
  wakeHud()
end

local function onArcaneExplosionRelease()
  if not charConfig().enabled then return end
  local t = nowTime()
  if state.aeLastTime > 0 and (t - state.aeLastTime) <= 2.2 then
    state.aeWave = min(4, state.aeWave + 1)
  else
    state.aeWave = 1
  end
  state.aeLastTime = t
  state.aeCastCount = state.aeCastCount + 1
  local rot = (state.aeCastCount * 0.58) % (2 * pi)
  state.aeLastRot = rot

  local wFrac = (state.aeWave - 1) / 3
  local cr = lerp(0.74, 0.42, wFrac)
  local cg = lerp(0.38, 0.78, wFrac)
  local cb = 1.0
  -- Crisp expanding arcane shockwave ring strictly capped <= 0.30 alpha over center so targets stay 100% visible!
  addBurst("arcaneExplosion", {
    dur = 0.36, x = 0, y = 0, size = 250 + state.aeWave * 10,
    r = cr, g = cg, b = cb,
    alpha = 0.22 + wFrac * 0.07,
    rot = rot, spin = 0.5, sparks = 4 + state.aeWave, wave = state.aeWave,
  })
  triggerEdgeFlash(lerp(0.62, 0.34, wFrac), lerp(0.28, 0.70, wFrac), 1.0, 0.30, 0.42 + wFrac * 0.12)
  impulseRecoil(0, 0, 0.55)
  wakeHud()
end

local function onPivotShimmer()
  if not charConfig().enabled then return end
  state.pivotCount = state.pivotCount + 1
  addBurst("pivotShimmer", {
    dur = 0.28, x = 0, y = -138, size = 104,
    r = 0.46, g = 0.88, b = 1.0, alpha = 0.70, sparks = 5,
  })
  wakeHud()
end

local function onEnemyInterrupt()
  if not charConfig().enabled then return end
  state.pendingInterrupt = nil
  state.castActive = false
  state.castProgress = 0
  state.channelActive = false
  state.channelKind = nil
  state.interruptLabelT = 0.95
  playCue("interrupt")
  impulseRecoil(110, 0, -0.8)
  addBurst("interrupt", { dur = 0.38, x = 0, y = -142, size = 165, r = 1.0, g = 0.22, b = 0.20, alpha = 0.88, sparks = 8 })
  triggerEdgeFlash(0.98, 0.14, 0.14, 0.36, 0.56)
  wakeHud()
end

local function onRapidRegenStop(wasEarly)
  state.channelActive = false
  state.channelKind = nil
  state.channelProgress = 0
  state.auditionChannelEnd = 0
  if wasEarly then
    state.rapidRegenBrokenT = 1.25
    playCue("interrupt")
    impulseRecoil(98, 0, -0.75)
    addBurst("interrupt", { dur = 0.40, x = 0, y = -142, size = 165, r = 1.0, g = 0.34, b = 0.18, alpha = 0.88, sparks = 8 })
    triggerEdgeFlash(0.98, 0.24, 0.14, 0.38, 0.54)
  else
    state.rapidRegenDoneT = 1.35
    addBurst("periphArcane", {
      dur = 0.58, x = 0, y = -142, size = 168, r = 0.16, g = 0.96, b = 0.46, alpha = 0.82, spin = 1.4, sparks = 10,
    })
    triggerEdgeFlash(0.10, 0.94, 0.42, 0.48, 0.58)
    impulseRecoil(0, 0, 1.5)
  end
  wakeHud()
end

local function onCastRelease(spellName, isInstant)
  if not charConfig().enabled then return end
  state.castActive = false
  state.castProgress = 0
  state.auditionCastEnd = 0

  if spellName == "Arcane Explosion" then
    onArcaneExplosionRelease()
    return
  end

  if spellName == "Flamestrike" then
    onFlamestrikeRelease()
    if isInstant and state.pom then onPomSpend() end
    return
  end

  if spellName == "Arcane Wrath" then
    local big = state.pom or state.arcanePower or state.overdrive
    onArcaneBlastUpdate(0, 0, false, false)
    playCue("crit")
    addBurst("periphArcane", {
      dur = big and 0.60 or 0.50, x = 0, y = -138,
      size = big and 195 or 165,
      r = 0.94, g = 0.66, b = 1.0,
      alpha = 0.92, spin = 2.2, sparks = big and 14 or 10,
    })
    addBurst("emberCrit", {
      dur = 0.46, x = -155, y = 40, size = big and 130 or 108,
      r = 1.0, g = 0.80, b = 0.36, alpha = 0.86, spin = -1.6, sparks = 6,
    })
    addBurst("emberCrit", {
      dur = 0.46, x = 155, y = 40, size = big and 130 or 108,
      r = 1.0, g = 0.80, b = 0.36, alpha = 0.86, spin = 1.6, sparks = 6,
    })
    impulseRecoil(0, big and -92 or -74, big and 2.4 or 1.8)
    triggerEdgeFlash(0.94, 0.68, 1.0, 0.48, big and 0.68 or 0.52)
    if state.pom then onPomSpend() end
    wakeHud()
    return
  end

  if spellName == "Arcane Blast" then
    if not state.abAuraDriven then
      onArcaneBlastUpdate(min(4, state.abStacks + 1), nowTime() + 8.0, false, false)
    end
    addBurst("arcaneAccent", {
      dur = 0.30, x = -165, y = 18, size = 104,
      r = 0.86, g = 0.42, b = 1.0, alpha = 0.76, spin = 1.8, sparks = state.overdrive and 8 or 5,
    })
    impulseRecoil(0, -34, 0.9)
    if isInstant and state.pom then onPomSpend() end
    wakeHud()
    return
  end

  if spellName == "Arcane Barrage" then
    onArcaneBlastUpdate(0, 0, false, false)
    addBurst("periphArcane", { dur = 0.40, x = -165, y = 0, size = 132, r = 0.78, g = 0.48, b = 1.0, alpha = 0.82, sparks = 8 })
    impulseRecoil(0, -44, 1.2)
    wakeHud()
    return
  end

  if spellName == "Berserking" then
    onBerserkingGain(10, nowTime() + 10, false)
    return
  end

  local isPyro = spellName == "Pyroblast"
  local isFireBlast = spellName == "Fire Blast"
  local isFire = isPyro or isFireBlast or spellName == "Scorch" or spellName == "Fireball"
  if isFire then
    playCue("fireRelease")
    local fastPyro = isPyro and state.fastPyroReady
    if isPyro and state.heatingUp > 0 then
      onHeatingUpUpdate(0, 0, false)
    end
    addBurst("fireRelease", {
      dur = (isPyro or fastPyro) and 0.50 or 0.34,
      x = 165, y = 42,
      size = fastPyro and 156 or (isPyro and 136 or (isFireBlast and 96 or 110)),
      r = 1.0, g = isPyro and 0.80 or 0.66, b = 0.22,
      alpha = isPyro and 0.92 or 0.80,
      sparks = fastPyro and 12 or (isPyro and 8 or 5),
    })
    if fastPyro then triggerEdgeFlash(1.0, 0.70, 0.14, 0.42, 0.58) end
    impulseRecoil(0, isPyro and -68 or -36, isPyro and 1.7 or 0.9)
  end
  if state.arcanePower or state.berserking then
    local ov = state.overdrive
    addBurst("arcaneAccent", {
      dur = 0.32, x = 0, y = -135, size = ov and 146 or 124,
      r = ov and 0.98 or (state.arcanePower and 0.78 or 1.0),
      g = ov and 0.28 or (state.arcanePower and 0.45 or 0.44),
      b = ov and 0.74 or (state.arcanePower and 1.0 or 0.18),
      alpha = ov and 0.78 or 0.64, spin = -2.0, sparks = ov and 8 or 5,
    })
  end
  if isInstant and state.pom then
    onPomSpend()
  end
  wakeHud()
end

local function onKillingBlow()
  if not charConfig().enabled then return end
  state.killStreak = state.killStreak + 1
  local boost = 1 + min(max(state.killStreak - 1, 0), 4) * 0.14
  playCue("kill")
  addBurst("killBlow", {
    dur = 0.58, x = -175, y = 60, size = 142 * boost, r = 1.0, g = 0.56, b = 0.18, alpha = 0.88, spin = 1.5, sparks = 8,
  })
  addBurst("killBlow", {
    dur = 0.58, x = 175, y = 60, size = 142 * boost, r = 1.0, g = 0.56, b = 0.18, alpha = 0.88, spin = -1.5, sparks = 8,
  })
  triggerEdgeFlash(1.0, 0.54, 0.14, 0.38, 0.52)
  impulseRecoil(0, -92 * boost, 2.2 * boost)
  wakeHud()
end

local function onReadyGlint(kind)
  if not charConfig().enabled then return end
  state.readyCueCount = state.readyCueCount + 1
  if kind == "fireBlastSynergy" then
    state.fireBlastSynergyCount = state.fireBlastSynergyCount + 1
    addBurst("readyGlint", {
      dur = 0.46, x = 165, y = 18, size = 98,
      r = 1.0, g = 0.74, b = 0.18, alpha = 0.90, sparks = 6,
    })
  elseif kind == "arcaneWrath" then
    state.arcaneWrathReadyCount = state.arcaneWrathReadyCount + 1
    addBurst("readyGlint", {
      dur = 0.46, x = -165, y = 84, size = 104,
      r = 0.86, g = 0.50, b = 1.0, alpha = 0.84, sparks = 6,
    })
  elseif kind == "rapidRegen" then
    addBurst("readyGlint", {
      dur = 0.50, x = -152, y = -118, size = 104,
      r = 0.16, g = 0.96, b = 0.46, alpha = 0.86, sparks = 5,
    })
  else
    local isBurst = kind == "burst"
    addBurst("readyGlint", {
      dur = 0.44,
      x = isBurst and 0 or 165,
      y = isBurst and -135 or -16,
      size = isBurst and 120 or 78,
      r = isBurst and 0.84 or 1.0,
      g = isBurst and 0.62 or 0.76,
      b = isBurst and 1.0 or 0.28,
      alpha = 0.78,
      sparks = isBurst and 6 or 3,
    })
  end
  wakeHud()
end

-- ------------------------------------------------------------------ unit & aura scanning (100% secret-safe) --
local function readAuras(unit, filter, logProbe)
  local found, sawSecret = {}, false
  if C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex) == "function" then
    for i = 1, 40 do
      local data = try(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
      if data == nil then break end
      if isSecret(data) or type(data) ~= "table" then
        sawSecret = true
      else
        local name = safeStr(data.name)
        if isSecret(data.name) then sawSecret = true end
        if name then
          local apps = safeNum(data.applications, 0)
          if apps == 0 then apps = safeNum(data.charges, 0) end
          found[name] = {
            stacks = apps,
            duration = safeNum(data.duration, 0),
            expirationTime = safeNum(data.expirationTime, 0),
          }
          if logProbe then recordProbeAura(filter, name, apps) end
        end
      end
    end
    return found, sawSecret
  end
  if type(UnitAura) == "function" then
    for i = 1, 40 do
      local name, _, apps, _, dur, expT = try(UnitAura, unit, i, filter)
      if name == nil then break end
      if isSecret(name) then
        sawSecret = true
      else
        local sname = safeStr(name)
        if sname then
          local st = safeNum(apps, 0)
          found[sname] = {
            stacks = st,
            duration = safeNum(dur, 0),
            expirationTime = safeNum(expT, 0),
          }
          if logProbe then recordProbeAura(filter, sname, st) end
        end
      end
    end
  end
  return found, sawSecret
end

local function scanPlayerAuras()
  local logAuras = probe.active and true or false
  local helpful, sawSecretH = readAuras("player", "HELPFUL", logAuras)
  local harmful, sawSecretD = readAuras("player", "HARMFUL", logAuras)
  local sawSecret = sawSecretH or sawSecretD
  if sawSecret then recordProbe("UNIT_AURA", true) end
  local t = nowTime()

  -- 1. Arcane Blast (scan BOTH HARMFUL and HELPFUL)
  local ab = harmful["Arcane Blast"] or helpful["Arcane Blast"]
  if ab then
    local st = ab.stacks > 0 and ab.stacks or 1
    onArcaneBlastUpdate(st, ab.expirationTime, true, false)
  elseif state.abAuraDriven and state.auditionAbEnd <= t then
    onArcaneBlastUpdate(0, 0, false, false)
  end

  -- 2. Heating Up / Warming Up (1..3) + Hot Streak / Pyroblast! fallback -> Fast 1.5s Pyroblast (#1 Priority!)
  local hs = helpful["Hot Streak"] or helpful["Pyroblast!"]
  local hu = helpful["Heating Up"] or helpful["Warming Up"] or harmful["Heating Up"] or harmful["Warming Up"]
  if hs then
    onHeatingUpUpdate(3, hs.expirationTime, false)
  elseif hu then
    local st = hu.stacks > 0 and hu.stacks or 1
    onHeatingUpUpdate(st, hu.expirationTime, false)
  elseif state.heatingUp > 0 and not state.huGlowActive and state.auditionHuEnd <= t then
    onHeatingUpUpdate(0, 0, false)
  end

  -- 3. Missile Barrage (Priority #3)
  local mb = helpful["Missile Barrage"]
  if mb then
    onMissileBarrageGain(mb.expirationTime, false)
  elseif state.missileBarrage and not state.mbGlowActive and state.auditionMbEnd <= t then
    onMissileBarrageEnd()
  end

  -- 4. Clearcasting
  if helpful["Clearcasting"] then
    onClearcastGain(false)
  elseif state.clearcasting and state.auditionClearcastEnd <= t then
    onClearcastSpend()
  end

  -- 5. Presence of Mind
  if helpful["Presence of Mind"] then
    onPomGain(false)
  elseif state.pom and state.auditionPomEnd <= t then
    onPomSpend()
  end

  -- 6. Arcane Power & Troll Berserking (Overdrive when stacked!)
  local ap = helpful["Arcane Power"]
  if ap then
    onArcanePowerGain(ap.duration, ap.expirationTime, false)
  elseif state.arcanePower and state.auditionApEnd <= t then
    onArcanePowerEnd()
  end

  local bk = helpful["Berserking"]
  if bk then
    onBerserkingGain(bk.duration, bk.expirationTime, false)
  elseif state.berserking and state.auditionBerserkEnd <= t then
    onBerserkingEnd()
  end

  return sawSecret
end

local function spellCooldownRemaining(spellName)
  local startT, dur = 0, 0
  if C_Spell and type(C_Spell.GetSpellCooldown) == "function" then
    local info = try(C_Spell.GetSpellCooldown, spellName)
    if type(info) == "table" and not isSecret(info) then
      startT = safeNum(info.startTime, 0)
      dur = safeNum(info.duration, 0)
    end
  elseif type(GetSpellCooldown) == "function" then
    local s, d = try(GetSpellCooldown, spellName)
    startT = safeNum(s, 0)
    dur = safeNum(d, 0)
  end
  if startT > 0 and dur > 1.5 then
    return max(0, (startT + dur) - nowTime())
  end
  return 0
end

local function checkVitals(fromEvent)
  local sawSecret = false
  local fighting = inCombat()
  local pRaw = try(UnitPower, "player", 0)
  local pmRaw = try(UnitPowerMax, "player", 0)
  if isSecret(pRaw) or isSecret(pmRaw) then
    sawSecret = true
  else
    local p, pm = safeNum(pRaw, 0), safeNum(pmRaw, 0)
    if pm > 0 then
      local frac = p / pm
      state.manaFrac = frac
      updateManaHeatFlag()
      if fighting and frac < 0.20 then
        state.lowMana = true
        if state.lowManaArmed then
          state.lowManaArmed = false
          playCue("lowMana")
        end
        wakeHud()
      else
        if frac > 0.35 then
          state.lowManaArmed = true
          if state.auditionLowManaEnd <= nowTime() then state.lowMana = false end
        elseif not fighting and state.auditionLowManaEnd <= nowTime() then
          state.lowMana = false
        end
      end
    end
  end
  local hRaw = try(UnitHealth, "player")
  local hmRaw = try(UnitHealthMax, "player")
  if isSecret(hRaw) or isSecret(hmRaw) then
    sawSecret = true
  else
    local h, hm = safeNum(hRaw, 0), safeNum(hmRaw, 0)
    if hm > 0 then
      local hfrac = h / hm
      if fighting and hfrac < 0.30 then
        state.lowHealth = true
        wakeHud()
      else
        state.lowHealth = false
      end
      if fighting and hfrac < 0.35 and spellCooldownRemaining("Rapid Regeneration") <= 0.2 then
        state.rapidRegenNudge = true
        if state.rapidRegenNudgeArmed then
          state.rapidRegenNudgeArmed = false
          onReadyGlint("rapidRegen")
        end
        wakeHud()
      elseif not fighting or hfrac > 0.45 then
        state.rapidRegenNudge = false
        state.rapidRegenNudgeArmed = true
      end
    end
  end
  if fromEvent then recordProbe(fromEvent, sawSecret) end
end

local function checkCooldowns()
  local fighting = inCombat()
  local fbRem = spellCooldownRemaining("Fire Blast")
  if fbRem > 0.2 then
    state.fireBlastOnCd = true
  elseif state.fireBlastOnCd then
    state.fireBlastOnCd = false
    if fighting then
      if state.heatingUp == 1 or state.heatingUp == 2 then
        onReadyGlint("fireBlastSynergy")
      else
        onReadyGlint("fireBlast")
      end
    end
  end

  local awRem = spellCooldownRemaining("Arcane Wrath")
  if awRem > 0.2 then
    state.arcaneWrathOnCd = true
  elseif state.arcaneWrathOnCd then
    state.arcaneWrathOnCd = false
    if fighting and state.abStacks >= 3 then
      onReadyGlint("arcaneWrath")
    end
  end

  local pomRem = spellCooldownRemaining("Presence of Mind")
  local apRem = spellCooldownRemaining("Arcane Power")
  if pomRem > 0.2 then state.pomOnCd = true; state.burstReadyNotified = false end
  if apRem > 0.2 then state.apOnCd = true; state.burstReadyNotified = false end
  if pomRem <= 0 and apRem <= 0 and (state.pomOnCd or state.apOnCd) then
    state.pomOnCd = false
    state.apOnCd = false
    if fighting and not state.burstReadyNotified then
      state.burstReadyNotified = true
      onReadyGlint("burst")
    end
  end
end

-- ------------------------------------------------------------------ rendering (OnUpdate) --
local function hasActiveWork()
  if not charConfig().enabled then return false end
  if state.clearcasting or state.pom or state.arcanePower or state.berserking then return true end
  if state.abStacks > 0 or state.heatingUp > 0 or state.missileBarrage then return true end
  if state.castActive or state.channelActive or state.pendingInterrupt then return true end
  if state.lowMana or state.lowHealth or state.rapidRegenNudge then return true end
  if state.edgeFlashT > 0 or state.rapidRegenDoneT > 0 or state.rapidRegenBrokenT > 0 then return true end
  if state.interruptLabelT > 0 or state.aeWave > 0 then return true end
  if #state.bursts > 0 then return true end
  if abs(state.recoilX) > 0.04 or abs(state.recoilY) > 0.04 or abs(state.recoilVelX) > 0.4 or abs(state.recoilVelY) > 0.4 then return true end
  if abs(state.recoilScale) > 0.004 or abs(state.recoilScaleVel) > 0.04 then return true end
  return false
end

local function activeCastColors()
  if state.castKind == "wrath" then return 0.90, 0.44, 1.0, 0.36
  elseif state.castKind == "arcane" then return 0.76, 0.38, 1.0, 0.34
  elseif state.castKind == "flamestrike" then return 1.0, 0.40, 0.12, 0.44
  else return 1.0, 0.68, 0.18, 0.36 end
end

local function activeChannelColors()
  if state.channelKind == "rapidRegen" then return 0.14, 0.95, 0.46, 0.24
  elseif state.channelKind == "evocation" then return 0.36, 0.78, 1.0, 0.28
  elseif state.channelFast then return 0.30, 0.88, 1.0, 0.46
  else return 0.78, 0.46, 1.0, 0.34 end
end

local function activeBurstColors()
  if state.overdrive then return 0.98, 0.26, 0.74, 0.42
  elseif not state.arcanePower then return 1.0, 0.38, 0.16, 0.36
  elseif state.apIntensify then return 1.0, 0.48, 1.0, 0.40
  else return 0.74, 0.36, 1.0, 0.30 end
end

local function stepAndDraw(dt)
  local cfg = charConfig()
  if not cfg.enabled then
    hidePerimeter()
    beginDraw()
    endDraw()
    if hud then hud:Hide() end
    return
  end
  dt = min(max(dt or 0, 0), 0.1)
  state.clock = state.clock + dt
  local t = nowTime()
  local m = intensityMult()

  -- Expire audition timers cleanly
  if state.auditionClearcastEnd > 0 and t >= state.auditionClearcastEnd then onClearcastSpend() end
  if state.auditionPomEnd > 0 and t >= state.auditionPomEnd then onPomSpend() end
  if state.auditionApEnd > 0 and t >= state.auditionApEnd then onArcanePowerEnd() end
  if state.auditionBerserkEnd > 0 and t >= state.auditionBerserkEnd then onBerserkingEnd() end
  if state.auditionAbEnd > 0 and t >= state.auditionAbEnd then onArcaneBlastUpdate(0, 0, false, false) end
  if state.auditionHuEnd > 0 and t >= state.auditionHuEnd then onHeatingUpUpdate(0, 0, false) end
  if state.auditionMbEnd > 0 and t >= state.auditionMbEnd then onMissileBarrageEnd() end
  if state.auditionLowManaEnd > 0 and t >= state.auditionLowManaEnd then state.lowMana = false; state.auditionLowManaEnd = 0 end
  if state.auditionChannelEnd > 0 and t >= state.auditionChannelEnd then
    if state.channelKind == "rapidRegen" then onRapidRegenStop(false) else state.channelActive = false; state.channelKind = nil; state.auditionChannelEnd = 0 end
  end

  -- Cool down Arcane Explosion spam rhythm wave cleanly after 2.2s pause
  if state.aeWave > 0 and (t - state.aeLastTime) > 2.2 then
    state.aeWave = 0
  end

  -- Resolve pending /stopcasting 0.10s pivot buffer (gentle cancel fade, NEVER false shatter!)
  if state.pendingInterrupt and t >= state.pendingInterrupt.expires then
    state.pendingInterrupt = nil
    addBurst("cancelFade", { dur = 0.24, x = 0, y = -138, size = 76, r = 0.72, g = 0.68, b = 0.84, alpha = 0.44, sparks = 2 })
  end

  -- Damped micro-spring recoil
  local k, damp = 360, 26
  local ax = -k * state.recoilX - damp * state.recoilVelX
  local ay = -k * state.recoilY - damp * state.recoilVelY
  state.recoilVelX = state.recoilVelX + ax * dt
  state.recoilVelY = state.recoilVelY + ay * dt
  state.recoilX = max(-7, min(7, state.recoilX + state.recoilVelX * dt))
  state.recoilY = max(-7, min(7, state.recoilY + state.recoilVelY * dt))
  if abs(state.recoilX) < 0.02 and abs(state.recoilVelX) < 0.25 then state.recoilX, state.recoilVelX = 0, 0 end
  if abs(state.recoilY) < 0.02 and abs(state.recoilVelY) < 0.25 then state.recoilY, state.recoilVelY = 0, 0 end

  local asc = -280 * state.recoilScale - 22 * state.recoilScaleVel
  state.recoilScaleVel = state.recoilScaleVel + asc * dt
  state.recoilScale = max(-0.12, min(0.18, state.recoilScale + state.recoilScaleVel * dt))
  if abs(state.recoilScale) < 0.002 and abs(state.recoilScaleVel) < 0.02 then state.recoilScale, state.recoilScaleVel = 0, 0 end

  -- Timers
  if state.clearcasting then state.clearcastAge = state.clearcastAge + dt end
  if state.pom then state.pomAge = state.pomAge + dt end
  if state.missileBarrage then
    state.mbAge = state.mbAge + dt
    if state.mbEnd > 0 and not state.mbGlowActive then
      state.mbRemaining = max(0, state.mbEnd - t)
      if state.mbRemaining <= 0 then onMissileBarrageEnd() end
    end
  end
  if state.interruptLabelT > 0 then state.interruptLabelT = max(0, state.interruptLabelT - dt) end
  if state.rapidRegenDoneT > 0 then state.rapidRegenDoneT = max(0, state.rapidRegenDoneT - dt) end
  if state.rapidRegenBrokenT > 0 then state.rapidRegenBrokenT = max(0, state.rapidRegenBrokenT - dt) end
  if state.abPulseT > 0 then state.abPulseT = max(0, state.abPulseT - dt) end
  if state.huPulseT > 0 then state.huPulseT = max(0, state.huPulseT - dt) end
  if state.edgeFlashT > 0 then state.edgeFlashT = max(0, state.edgeFlashT - dt) end

  if state.arcanePower then
    state.apRemaining = max(0, state.apEnd - t)
    state.apIntensify = state.apRemaining > 0 and state.apRemaining <= 3.0
    if state.apRemaining <= 0 then onArcanePowerEnd() end
  end
  if state.berserking then
    state.berserkRemaining = max(0, state.berserkEnd - t)
    if state.berserkRemaining <= 0 then onBerserkingEnd() end
  end
  if state.abStacks > 0 and state.abEnd > 0 then
    state.abRemaining = max(0, state.abEnd - t)
    state.abUrgent = state.abRemaining > 0 and state.abRemaining < 2.5
    updateManaHeatFlag()
    if state.abRemaining <= 0 then onArcaneBlastUpdate(0, 0, false, false) end
  end
  if state.heatingUp > 0 and state.huEnd > 0 and not state.huGlowActive then
    state.huRemaining = max(0, state.huEnd - t)
    if state.huRemaining <= 0 then onHeatingUpUpdate(0, 0, false) end
  end

  if state.castActive then
    local span = max(0.15, state.castEnd - state.castStart)
    state.castProgress = clamp01((t - state.castStart) / span)
    if state.auditionCastEnd > 0 and t >= state.auditionCastEnd then
      onCastRelease(state.castSpell or "Arcane Wrath", false)
    end
  end

  if state.channelActive then
    local span = max(0.2, state.channelEnd - state.channelStart)
    state.channelProgress = clamp01((t - state.channelStart) / span)
    local rem = max(0, state.channelEnd - t)
    state.channelQueueReady = (state.channelKind == "missiles" or state.channelKind == "evocation") and rem > 0 and rem <= 0.45
    if state.channelKind == "missiles" and t >= state.channelNextTick then
      state.channelTicks = state.channelTicks + 1
      state.channelNextTick = t + (state.channelFast and 0.30 or 0.55)
      local sgn = (state.channelTicks % 2 == 0) and 1 or -1
      addBurst("arcaneTick", {
        dur = 0.24, x = sgn * (155 + (state.channelTicks % 3) * 14), y = -110 + (state.channelTicks % 4) * 18,
        size = state.channelFast and 62 or 48,
        r = state.channelFast and 0.44 or 0.80, g = state.channelFast and 0.86 or 0.48, b = 1.0,
        alpha = 0.78, sparks = 3,
      })
    end
    if state.channelEnd > 0 and t >= state.channelEnd then
      if state.channelKind == "rapidRegen" then
        onRapidRegenStop(false)
      else
        state.channelActive = false
        state.channelKind = nil
        state.channelQueueReady = false
      end
    end
  else
    state.channelQueueReady = false
  end

  local i = 1
  while i <= #state.bursts do
    local b = state.bursts[i]
    b.age = b.age + dt
    if b.age >= b.dur then
      table.remove(state.bursts, i)
    else
      i = i + 1
    end
  end

  if not hasActiveWork() then
    hidePerimeter()
    beginDraw()
    endDraw()
    if hud then hud:Hide() end
    return
  end

  -- -------------------------------------------------------- draw active 32:9 open-center pure-visual HUD --
  beginDraw()
  local rx, ry = state.recoilX, state.recoilY
  local style = cfg.style or "vertical"

  -- 1. Flush 4-edge HyperHDR perimeter glow (priority-ordered, identical across A/B/C!)
  if cfg.vignettes then
    if state.channelActive and state.channelKind == "rapidRegen" then
      local pulse = 0.5 + 0.5 * sin(state.clock * 2.4)
      drawPerimeter("rapidRegen", 0.08, 0.90, 0.38, (0.34 + 0.12 * pulse) * m)
    elseif state.lowHealth then
      local pulse = 0.5 + 0.5 * sin(state.clock * 5.0)
      drawPerimeter("lowHealth", 0.96, 0.10, 0.14, (0.34 + 0.16 * pulse) * m)
    elseif state.fastPyroReady then
      local pulse = 0.5 + 0.5 * sin(state.clock * 5.6)
      local pa = (0.36 + 0.14 * pulse) * m
      if state.overdrive then
        local ovP = 0.5 + 0.5 * sin(state.clock * 4.4)
        drawPerimeter("heatingUp", 1.0, 0.62, 0.08, pa, 0.92, 0.16, 0.72, (0.34 + 0.14 * ovP) * m)
      elseif state.arcanePower then
        drawPerimeter("heatingUp", 1.0, 0.62, 0.08, pa, 0.62, 0.18, 1.0, (0.30 + 0.10 * pulse) * m)
      else
        drawPerimeter("heatingUp", 1.0, 0.62, 0.08, pa)
      end
    elseif state.missileBarrage then
      local pulse = 0.5 + 0.5 * sin(state.clock * 4.8)
      drawPerimeter("missileBarrage", 0.18, 0.82, 1.0, (0.32 + 0.12 * pulse) * m)
    elseif state.overdrive then
      local hz = state.apIntensify and 7.0 or 4.0
      local pulse = 0.5 + 0.5 * sin(state.clock * hz)
      local mix = 0.5 + 0.5 * sin(state.clock * 2.8)
      drawPerimeter("overdrive", lerp(0.76, 0.98, mix), lerp(0.18, 0.14, mix), lerp(1.0, 0.52, mix), (0.34 + 0.16 * pulse) * m)
    elseif state.arcanePower then
      local hz = state.apIntensify and 6.2 or 2.8
      local pulse = 0.5 + 0.5 * sin(state.clock * hz)
      drawPerimeter("arcanePower", 0.64, 0.18, 1.0, (state.apIntensify and (0.38 + 0.16 * pulse) or (0.28 + 0.10 * pulse)) * m)
    elseif state.berserking then
      local pulse = 0.5 + 0.5 * sin(state.clock * 4.2)
      drawPerimeter("berserking", 1.0, 0.30, 0.14, (0.28 + 0.12 * pulse) * m)
    elseif state.edgeFlashT > 0 then
      local u = clamp01(state.edgeFlashT / max(0.05, state.edgeFlashDur))
      drawPerimeter("flash", state.edgeFlashR, state.edgeFlashG, state.edgeFlashB, state.edgeFlashA * u * m)
    elseif state.lowMana then
      local pulse = 0.5 + 0.5 * sin(state.clock * 3.2)
      drawPerimeter("lowMana", 0.08, 0.44, 1.0, (0.28 + 0.12 * pulse) * m)
    elseif state.clearcasting then
      local pulse = 0.5 + 0.5 * sin(state.clock * 3.0)
      drawPerimeter("clearcasting", 0.72, 0.40, 1.0, (0.20 + 0.08 * pulse) * m)
    else
      hidePerimeter()
    end
  else
    hidePerimeter()
  end

  -- Shared burst / cast / channel values
  local showBurstBar = (state.arcanePower and state.apDuration > 0) or (state.berserking and state.berserkDuration > 0)
  local burstRem = state.arcanePower and state.apRemaining or state.berserkRemaining
  local burstDur = state.arcanePower and state.apDuration or state.berserkDuration
  local burstFrac = showBurstBar and clamp01(burstRem / max(0.1, burstDur)) or 0
  local showCastOrChan = state.castActive or state.channelActive
  local ccFrac, ccR, ccG, ccB, ccSpeed, ccQueueFrac, ccQueueReady, ccLowRem
  if state.channelActive then
    ccFrac = state.channelProgress
    ccR, ccG, ccB, ccSpeed = activeChannelColors()
    local span = max(0.2, state.channelEnd - state.channelStart)
    if state.channelKind == "missiles" or state.channelKind == "evocation" then
      ccQueueFrac = clamp01(1 - (0.40 / span))
      ccQueueReady = state.channelQueueReady
    end
    if state.channelKind == "rapidRegen" then
      local rrRem = max(0, state.channelEnd - t)
      if rrRem > 0 and rrRem <= 3.0 then ccLowRem = rrRem end
    end
  elseif state.castActive then
    ccFrac = state.castProgress
    ccR, ccG, ccB, ccSpeed = activeCastColors()
  end

  local castingAb = state.castActive and state.castSpell == "Arcane Blast"
  local urgentPulse = state.abUrgent and (0.78 + 0.22 * sin(state.clock * 9.0)) or 1.0
  local heatPulse = state.abManaHeat and (0.5 + 0.5 * sin(state.clock * 7.8)) or 0

  -- -------------------------------------------------------- DESIGN A: VERTICAL COLUMNS (default) --
  if style == "vertical" then
    -- Left (-165 px): Sculpted vertical 4-notch Arcane Blast column (22x150) + mid-cast surge + 4/4 mana-heat
    if state.abStacks > 0 or castingAb then
      local colX = rx - 165
      local abFrac = state.abStacks / 4
      local surgeFrac = castingAb and clamp01((state.abStacks + state.castProgress) / 4) or nil
      local ar = lerp(0.76, 1.0, abFrac)
      local ag = state.abManaHeat and lerp(0.36, 0.70, heatPulse) or lerp(0.36, 0.56, abFrac)
      local ab = state.abManaHeat and lerp(1.0, 0.30, heatPulse) or 1.0
      local glowA = 0.22 + (state.abStacks >= 4 and (state.abManaHeat and (0.24 + 0.20 * heatPulse) or (0.18 + 0.10 * sin(state.clock * 4.2))) or 0) * urgentPulse
      drawVerticalColumn(colX, ry, 22, 150, abFrac, 4, state.abStacks, ar, ag, ab, 0.96 * urgentPulse,
        0.34, surgeFrac, state.abManaHeat and 1.0 or 0.88, state.abManaHeat and 0.44 or 0.32, state.abManaHeat and 0.34 or 1.0, glowA, m)
      -- Bare borderless 0.0 countdown ONLY when <= 3.0s remaining!
      if state.abStacks > 0 and state.abRemaining > 0 and state.abRemaining <= 3.0 then
        drawCountdown(state.abRemaining, colX, ry - 94, 14, 0.96, 0.84, 1.0, 0.84 + 0.16 * urgentPulse)
      end
    end

    -- Right (+165 px): Mirrored vertical 3-notch molten Heating Up column (22x130) -> 3/3 solar-gold Pyro flame crown!
    if state.heatingUp > 0 then
      local colX = rx + 165
      local ready = state.fastPyroReady
      local flick = state.heatingUp == 2 and (0.78 + 0.22 * sin(state.clock * 12.0)) or 1.0
      local readyPulse = ready and (0.84 + 0.16 * sin(state.clock * 6.8)) or 1.0
      local hr = 1.0
      local hg = ready and 0.82 or (state.heatingUp == 2 and 0.62 or 0.48)
      local hb = ready and 0.20 or 0.10
      local glowA = ready and (0.42 + 0.16 * sin(state.clock * 6.8)) or nil
      drawVerticalColumn(colX, ry, 22, 130, state.heatingUp / 3, 3, state.heatingUp, hr, hg, hb, 0.96 * flick * readyPulse,
        0.40, nil, 1.0, 0.72, 0.14, glowA, m)
      if ready then
        -- Crisp solar-gold Fast Pyroblast flame crown right atop the right column cap!
        local crownY = ry + 78
        drawSprite("JuiceEmberBurst", 36, colX, crownY, 72 * readyPulse * m, 72 * readyPulse * m, 0.90 * readyPulse, state.clock * 1.4, 1.0, 0.78, 0.18, "ADD")
        drawSprite("FavorGlow", 35, colX, crownY, 54 * m, 54 * m, 0.64 * readyPulse, 0, 1.0, 0.84, 0.26, "ADD")
        drawSprite("FavorTwinkle", 37, colX, crownY + 2, 24 * m, 24 * m, 0.95, -state.clock * 3.2, 1.0, 0.96, 0.72, "ADD")
        -- Bare borderless 0.0 countdown ONLY when <= 3.5s remaining!
        if state.huRemaining > 0 and state.huRemaining <= 3.5 then
          drawCountdown(state.huRemaining, colX, ry - 84, 14, 1.0, 0.92, 0.62, 0.94)
        end
      end
    end

    -- Lower center (y = -135): Fluid sculpted Arcane Power / Overdrive conduit + Cast / Channel conduit beneath feet
    local lowerY = ry - 135
    if showBurstBar then
      local br, bg, bb, bSpd = activeBurstColors()
      local bPulse = (state.apIntensify or state.overdrive) and (0.82 + 0.18 * sin(state.clock * 8.0)) or 1.0
      drawHorizontalConduit(rx, lowerY, 228, 36, burstFrac, br, bg, bb, 0.96 * bPulse, bSpd, nil, false, m)
      -- Bare borderless 0.0 countdown ONLY when <= 5.0s remaining!
      if burstRem > 0 and burstRem <= 5.0 then
        drawCountdown(burstRem, rx + 132, lowerY, 14, 1.0, state.overdrive and 0.84 or 0.90, 1.0, 0.96)
      end
    end

    if showCastOrChan then
      local castY = showBurstBar and (lowerY - 34) or lowerY
      drawHorizontalConduit(rx, castY, 214, 32, ccFrac, ccR, ccG, ccB, 0.96, ccSpeed, ccQueueFrac, ccQueueReady, m)
      -- Flamestrike molten cast rising cinder shimmer along lower conduit
      if state.castActive and state.castKind == "flamestrike" then
        for s = 1, 5 do
          local ph = (state.clock * 1.8 + s * 0.21) % 1
          local cx = rx + (s - 3) * 34 + sin(state.clock * 6 + s) * 6
          local cy = castY + 6 + ph * 34
          drawSprite("FavorTwinkle", 34, cx, cy, (10 + 4 * (1 - ph)) * m, (10 + 4 * (1 - ph)) * m, (1 - ph) * 0.84, ph * 4, 1.0, 0.56, 0.16, "ADD")
        end
      end
      if ccLowRem then
        drawCountdown(ccLowRem, rx + 126, castY, 14, 0.64, 1.0, 0.78, 0.96)
      end
    end

    -- Whisper-soft translucent peripheral proc cues cleanly outside the vertical columns (|x| >= 208)
    if state.missileBarrage then
      local a = procAlpha(state.mbAge, 0.36, 0.08 * sin(state.clock * 5.8))
      local wob = sin(state.clock * 4.8) * 4
      for _, side in ipairs({ -1, 1 }) do
        local cx = rx + side * (212 + wob)
        local cy = ry - 8
        drawSprite("FavorGlint", 28, cx, cy + 12, 30 * m, 8 * m, a, side * -0.68, 0.30, 0.90, 1.0, "ADD")
        drawSprite("FavorGlint", 28, cx, cy - 12, 30 * m, 8 * m, a, side * 0.68, 0.64, 0.54, 1.0, "ADD")
        drawSprite("FavorGlow", 24, cx, cy, 46 * m, 56 * m, a * 0.72, 0, 0.24, 0.84, 1.0, "ADD")
      end
      if state.mbRemaining > 0 and state.mbRemaining <= 3.5 then
        drawCountdown(state.mbRemaining, rx - 214, ry - 42, 13, 0.74, 0.96, 1.0, 0.94)
      end
    end
    if state.pom then
      local a = procAlpha(state.pomAge, 0.36, 0.06 * sin(state.clock * 4.8))
      for _, side in ipairs({ -1, 1 }) do
        local px = rx + side * 216
        local py = ry + 48
        drawSprite("FavorGlow", 21, px, py, 64 * m, 64 * m, a * 0.65, 0, 1.0, 0.78, 0.42, "ADD")
        drawSprite("JuiceArcaneSigil", 22, px, py, 68 * m, 68 * m, a, side * state.clock * 0.6, 1.0, 0.84, 0.58, "ADD")
        drawSprite("FavorTwinkle", 24, px, py, 20 * m, 20 * m, min(0.55, a * 1.3), state.clock * 2.4, 1.0, 0.94, 0.72, "ADD")
      end
    end
    if state.clearcasting then
      local a = procAlpha(state.clearcastAge, 0.30, 0.07 * sin(state.clock * 3.8))
      for _, side in ipairs({ -1, 1 }) do
        local px = rx + side * 208
        local py = ry - 48
        drawSprite("JuiceArcaneSigil", 20, px, py, 60 * m, 60 * m, a, -side * state.clock * 0.45, 0.88, 0.64, 1.0, "ADD")
        drawSprite("FavorGlow", 19, px, py, 54 * m, 54 * m, a * 0.80, 0, 0.82, 0.54, 1.0, "ADD")
      end
    end

  -- -------------------------------------------------------- DESIGN B: LOWER CONDUIT --
  elseif style == "conduit" then
    local topY = ry - 128
    if showBurstBar then
      local br, bg, bb, bSpd = activeBurstColors()
      local bPulse = (state.apIntensify or state.overdrive) and (0.82 + 0.18 * sin(state.clock * 8.0)) or 1.0
      drawHorizontalConduit(rx, topY, 236, 36, burstFrac, br, bg, bb, 0.96 * bPulse, bSpd, nil, false, m)
      if burstRem > 0 and burstRem <= 5.0 then
        drawCountdown(burstRem, rx + 136, topY, 14, 1.0, state.overdrive and 0.84 or 0.90, 1.0, 0.96)
      end
    end
    if showCastOrChan then
      local castY = showBurstBar and (topY - 34) or (topY - 4)
      drawHorizontalConduit(rx, castY, 220, 32, ccFrac, ccR, ccG, ccB, 0.96, ccSpeed, ccQueueFrac, ccQueueReady, m)
      if state.castActive and state.castKind == "flamestrike" then
        for s = 1, 5 do
          local ph = (state.clock * 1.8 + s * 0.21) % 1
          local cx = rx + (s - 3) * 34
          drawSprite("FavorTwinkle", 34, cx, castY + 6 + ph * 30, 11 * m, 11 * m, (1 - ph) * 0.84, ph * 4, 1.0, 0.56, 0.16, "ADD")
        end
      end
      if ccLowRem then
        drawCountdown(ccLowRem, rx + 128, castY, 14, 0.64, 1.0, 0.78, 0.96)
      end
    end

    -- 4 Arcane Blast violet jewel pips (left below conduit) & 3 Heating Up molten jewel pips (right below conduit)
    local pipY = (showBurstBar and showCastOrChan) and (topY - 64) or (topY - 34)
    if state.abStacks > 0 or castingAb then
      for p = 1, 4 do
        local px = rx - 102 + (p - 1) * 24
        local lit = p <= state.abStacks
        local surging = castingAb and p == min(4, state.abStacks + 1)
        if lit then
          local pr = lerp(0.70, 1.0, (p - 1) / 3)
          local pg = state.abManaHeat and lerp(0.36, 0.68, heatPulse) or lerp(0.28, 0.52, (p - 1) / 3)
          local pb = state.abManaHeat and lerp(1.0, 0.30, heatPulse) or 1.0
          local sz = state.abStacks >= 4 and 14.5 or (11.5 + p * 0.5)
          drawSprite("FavorDisc", 28, px, pipY, sz, sz, 0.96 * urgentPulse, 0, pr, pg, pb, "BLEND")
          drawSprite("FavorGlow", 30, px, pipY, sz * 2.2, sz * 2.2, 0.68 * urgentPulse * m, 0, pr, pg, pb, "ADD")
        elseif surging then
          local sa = 0.28 + 0.56 * state.castProgress
          drawSprite("FavorDisc", 27, px, pipY, 11, 11, sa, 0, 0.88, 0.56, 1.0, "BLEND")
          drawSprite("FavorGlow", 29, px, pipY, 22, 22, sa * 0.7, 0, 0.88, 0.56, 1.0, "ADD")
        else
          drawSprite("FavorDisc", 26, px, pipY, 9, 9, 0.46, 0, 0.34, 0.24, 0.44, "BLEND")
        end
      end
      if state.abStacks > 0 and state.abRemaining > 0 and state.abRemaining <= 3.0 then
        drawCountdown(state.abRemaining, rx - 66, pipY - 20, 13, 0.96, 0.84, 1.0, 0.84 + 0.16 * urgentPulse)
      end
    end

    if state.heatingUp > 0 then
      local ready = state.fastPyroReady
      local readyPulse = ready and (0.84 + 0.16 * sin(state.clock * 7.0)) or 1.0
      if ready then
        drawSprite("JuiceEmberBurst", 26, rx + 68, pipY + 2, 76 * readyPulse * m, 76 * readyPulse * m, 0.84 * readyPulse, state.clock * 1.4, 1.0, 0.76, 0.16, "ADD")
      end
      for p = 1, 3 do
        local px = rx + 42 + (p - 1) * 26
        local lit = p <= state.heatingUp
        if lit then
          local pg = ready and 0.86 or (p == 2 and 0.66 or 0.52)
          local pb = ready and 0.22 or 0.10
          local sz = ready and 15 or (12 + p * 0.6)
          drawSprite("FavorDisc", 29, px, pipY, sz, sz, 0.96 * readyPulse, 0, 1.0, pg, pb, "BLEND")
          drawSprite("FavorGlow", 31, px, pipY, sz * 2.3, sz * 2.3, (ready and 0.82 or 0.58) * m, 0, 1.0, pg, pb, "ADD")
        else
          drawSprite("FavorDisc", 26, px, pipY, 9, 9, 0.40, 0, 0.32, 0.18, 0.10, "BLEND")
        end
      end
      if ready and state.huRemaining > 0 and state.huRemaining <= 3.5 then
        drawCountdown(state.huRemaining, rx + 68, pipY - 20, 13, 1.0, 0.92, 0.62, 0.94)
      end
    end

    -- Translucent wide peripheral proc brackets (±188 px, ~0.30 steady alpha)
    if state.missileBarrage then
      local a = procAlpha(state.mbAge, 0.32, 0.06 * sin(state.clock * 5.6))
      for _, side in ipairs({ -1, 1 }) do
        local bx = rx + side * 188
        drawSprite("FavorGlint", 28, bx, ry + 10, 30 * m, 8 * m, a, side * -0.68, 0.30, 0.90, 1.0, "ADD")
        drawSprite("FavorGlint", 28, bx, ry - 10, 30 * m, 8 * m, a, side * 0.68, 0.64, 0.54, 1.0, "ADD")
        drawSprite("FavorGlow", 24, bx, ry, 44 * m, 52 * m, a * 0.70, 0, 0.24, 0.84, 1.0, "ADD")
      end
      if state.mbRemaining > 0 and state.mbRemaining <= 3.5 then
        drawCountdown(state.mbRemaining, rx - 190, ry - 34, 13, 0.74, 0.96, 1.0, 0.94)
      end
    end
    if state.pom then
      local a = procAlpha(state.pomAge, 0.30, 0.06 * sin(state.clock * 4.8))
      for _, side in ipairs({ -1, 1 }) do
        drawSprite("JuiceArcaneSigil", 22, rx + side * 194, ry + 48, 62 * m, 62 * m, a, side * state.clock * 0.6, 1.0, 0.82, 0.56, "ADD")
      end
    end
    if state.clearcasting then
      local a = procAlpha(state.clearcastAge, 0.28, 0.06 * sin(state.clock * 3.8))
      for _, side in ipairs({ -1, 1 }) do
        drawSprite("JuiceArcaneSigil", 20, rx + side * 188, ry - 48, 56 * m, 56 * m, a, -side * state.clock * 0.45, 0.88, 0.64, 1.0, "ADD")
      end
    end

  -- -------------------------------------------------------- DESIGN C: MINIMALIST GLOW (HyperHDR-first) --
  else
    local baseY = ry - 155
    if showBurstBar then
      local br, bg, bb, bSpd = activeBurstColors()
      local yPos = showCastOrChan and (baseY + 7) or baseY
      drawMinimalThread(rx, yPos, 180, 7, burstFrac, br, bg, bb, 0.94, bSpd, nil, false, m)
      if burstRem > 0 and burstRem <= 5.0 then
        drawCountdown(burstRem, rx + 118, yPos, 13, 1.0, state.overdrive and 0.84 or 0.90, 1.0, 0.94)
      end
    end
    if showCastOrChan then
      local yPos = showBurstBar and (baseY - 7) or baseY
      drawMinimalThread(rx, yPos, 180, 7, ccFrac, ccR, ccG, ccB, 0.94, ccSpeed, ccQueueFrac, ccQueueReady, m)
      if ccLowRem then
        drawCountdown(ccLowRem, rx + 118, yPos, 13, 0.64, 1.0, 0.78, 0.94)
      end
    end

    -- Tiny jewel pips low beneath your feet (y = -176)
    local pipY = ry - 176
    if state.abStacks > 0 then
      for p = 1, 4 do
        local px = rx - 76 + (p - 1) * 16
        local lit = p <= state.abStacks
        if lit then
          local pr = lerp(0.72, 1.0, (p - 1) / 3)
          local pg = state.abManaHeat and lerp(0.36, 0.68, heatPulse) or 0.38
          local pb = state.abManaHeat and lerp(1.0, 0.30, heatPulse) or 1.0
          drawSprite("FavorDisc", 28, px, pipY, 8.5, 8.5, 0.94 * urgentPulse, 0, pr, pg, pb, "BLEND")
          drawSprite("FavorGlow", 29, px, pipY, 17, 17, 0.56 * urgentPulse * m, 0, pr, pg, pb, "ADD")
        else
          drawSprite("FavorDisc", 26, px, pipY, 6, 6, 0.36, 0, 0.34, 0.24, 0.44, "BLEND")
        end
      end
      if state.abRemaining > 0 and state.abRemaining <= 3.0 then
        drawCountdown(state.abRemaining, rx - 52, pipY - 16, 12, 0.96, 0.84, 1.0, 0.90)
      end
    end
    if state.heatingUp > 0 then
      local ready = state.fastPyroReady
      local readyPulse = ready and (0.84 + 0.16 * sin(state.clock * 7.0)) or 1.0
      for p = 1, 3 do
        local px = rx + 40 + (p - 1) * 17
        local lit = p <= state.heatingUp
        if lit then
          local pg = ready and 0.86 or 0.56
          drawSprite("FavorDisc", 29, px, pipY, ready and 9.5 or 8, ready and 9.5 or 8, 0.96 * readyPulse, 0, 1.0, pg, 0.16, "BLEND")
          drawSprite("FavorGlow", 30, px, pipY, 19 * m, 19 * m, (ready and 0.78 or 0.52) * m, 0, 1.0, pg, 0.16, "ADD")
        else
          drawSprite("FavorDisc", 26, px, pipY, 6, 6, 0.34, 0, 0.32, 0.18, 0.10, "BLEND")
        end
      end
      if ready then
        drawSprite("FavorTwinkle", 32, rx + 57, pipY + 2, 20 * m, 20 * m, 0.92 * readyPulse, state.clock * 3.0, 1.0, 0.92, 0.48, "ADD")
        if state.huRemaining > 0 and state.huRemaining <= 3.5 then
          drawCountdown(state.huRemaining, rx + 57, pipY - 16, 12, 1.0, 0.92, 0.62, 0.92)
        end
      end
    end
    -- Subtle micro-glints flanking thread ends for active procs (zero big mid-screen graphics!)
    if state.missileBarrage then
      local a = procAlpha(state.mbAge, 0.34, 0.06 * sin(state.clock * 5.4))
      for _, side in ipairs({ -1, 1 }) do
        drawSprite("FavorGlint", 28, rx + side * 112, baseY, 22 * m, 7 * m, a, side * 0.4, 0.30, 0.90, 1.0, "ADD")
      end
      if state.mbRemaining > 0 and state.mbRemaining <= 3.5 then
        drawCountdown(state.mbRemaining, rx - 118, baseY - 18, 12, 0.74, 0.96, 1.0, 0.92)
      end
    end
    if state.pom then
      local a = procAlpha(state.pomAge, 0.32, 0.06 * sin(state.clock * 4.8))
      drawSprite("FavorTwinkle", 28, rx - 104, baseY + 12, 16 * m, 16 * m, a, state.clock * 2.2, 1.0, 0.84, 0.52, "ADD")
      drawSprite("FavorTwinkle", 28, rx + 104, baseY + 12, 16 * m, 16 * m, a, -state.clock * 2.2, 1.0, 0.84, 0.52, "ADD")
    end
    if state.clearcasting then
      local a = procAlpha(state.clearcastAge, 0.28, 0.06 * sin(state.clock * 3.8))
      drawSprite("FavorGlow", 24, rx - 104, baseY - 10, 26 * m, 26 * m, a, 0, 0.84, 0.56, 1.0, "ADD")
      drawSprite("FavorGlow", 24, rx + 104, baseY - 10, 26 * m, 26 * m, a, 0, 0.84, 0.56, 1.0, "ADD")
    end
  end

  -- Low-HP Rapid Regeneration subtle emerald ready jewel (peripheral lower-left, zero text!)
  if state.rapidRegenNudge and not (state.channelActive and state.channelKind == "rapidRegen") then
    local ep = 0.62 + 0.38 * sin(state.clock * 5.2)
    drawSprite("FavorDisc", 28, rx - 152, ry - 122, 11, 11, 0.90 * ep, 0, 0.16, 0.96, 0.46, "BLEND")
    drawSprite("FavorGlow", 27, rx - 152, ry - 122, 34 * m, 34 * m, 0.44 * ep * m, 0, 0.14, 0.96, 0.46, "ADD")
  end

  -- 2. Transient bursts & sparks (peripheral by default; Arcane Explosion shockwave strictly <= 0.30 alpha!)
  for _, b in ipairs(state.bursts) do
    local u = clamp01(b.age / b.dur)
    local fade = (1 - u) * (1 - u)
    local grow = 0.62 + 0.52 * outCubic(u)
    local bx, by = rx + b.x, ry + b.y
    local sz = b.size * grow
    local a = b.alpha * fade

    if b.kind == "arcaneExplosion" then
      -- Whisper-clean translucent expanding shockwave ring over center (peak alpha strictly <= 0.30!)
      local ringSz = (128 + 165 * outCubic(u)) * (0.94 + 0.04 * (b.wave or 1))
      local ringA = min(0.30, a)
      drawSprite("FavorRing", 34, rx, ry, ringSz, ringSz, ringA, b.rot + b.age * b.spin, b.r, b.g, b.b, "ADD")
      for s = 1, b.sparks do
        local ang = b.rot + (s / max(1, b.sparks)) * 2 * pi
        local dist = 134 + 68 * outCubic(u)
        local spSz = (10 + 5 * hash(b.seed, s)) * (1 - u * 0.6) * m
        drawSprite("FavorTwinkle", 40, rx + cos(ang) * dist, ry + sin(ang) * dist, spSz, spSz, min(0.65, ringA * 2.1), ang + b.age * 3, b.r, min(1, b.g + 0.18), 1.0, "ADD")
      end
    elseif b.kind == "flamestrikePillar" then
      -- Upward fiery pillar bloom rising vertically along side periphery
      local riseY = by + 115 * outCubic(u)
      drawSprite("JuiceEmberBurst", 36, bx, riseY, sz * 0.82, sz * 1.18, a, b.rot + b.age * b.spin, b.r, b.g, b.b, "ADD")
      drawSprite("FavorGlow", 34, bx, riseY - 12, sz * 0.70, sz * 1.25, a * 0.54, 0, 1.0, 0.38, 0.08, "ADD")
      for s = 1, b.sparks do
        local ox = (hash(b.seed, s) - 0.5) * 64
        local oy = outCubic(u) * (95 + 85 * hash(s, b.seed))
        local spSz = (11 + 8 * hash(b.seed, s + 9)) * (1 - u * 0.6) * m
        drawSprite("FavorTwinkle", 42, bx + ox, by + oy, spSz, spSz, a * 0.92, b.age * 4 + s, 1.0, 0.72, 0.22, "ADD")
      end
    elseif b.kind == "emberCrit" or b.kind == "fireRelease" or b.kind == "killBlow" then
      drawSprite("JuiceEmberBurst", 36, bx, by, sz, sz, a, b.rot + b.age * b.spin, b.r, b.g, b.b, "ADD")
      for s = 1, b.sparks do
        local ang = (s / max(1, b.sparks)) * 2 * pi + hash(b.seed, s) * 0.6
        local dist = 28 + 56 * outCubic(u)
        local sx, sy = bx + cos(ang) * dist, by + sin(ang) * dist
        if abs(sx - rx) >= 120 or abs(sy - ry) >= 120 then
          local spSz = (10 + 8 * hash(b.seed, s + 19)) * (1 - u * 0.65) * m
          drawSprite("FavorTwinkle", 42, sx, sy, spSz, spSz, a * 0.9, ang + b.age * 4, b.r, min(1, b.g + 0.15), min(1, b.b + 0.15), "ADD")
        end
      end
    elseif b.kind == "periphArcane" then
      drawSprite("JuiceArcaneSigil", 36, bx, by, sz, sz, min(0.55, a), b.rot + b.age * b.spin, b.r, b.g, b.b, "ADD")
      for s = 1, b.sparks do
        local ang = (s / max(1, b.sparks)) * 2 * pi + hash(b.seed, s) * 0.5
        local dist = 24 + 48 * outCubic(u)
        local sx, sy = bx + cos(ang) * dist, by + sin(ang) * dist
        if abs(sx - rx) >= 120 or abs(sy - ry) >= 120 then
          local spSz = (9 + 6 * hash(b.seed, s + 11)) * (1 - u * 0.65) * m
          drawSprite("FavorTwinkle", 42, sx, sy, spSz, spSz, a * 0.85, ang + b.age * 3, b.r, min(1, b.g + 0.15), 1.0, "ADD")
        end
      end
    elseif b.kind == "interrupt" then
      drawSprite("FavorGlint", 40, bx, by, 140 * grow, 34 * grow, a * 0.88, 0.15, 1.0, 0.28, 0.24, "ADD")
      drawSprite("FavorGlow", 38, bx, by, 110 * grow, 44 * grow, a * 0.60, 0, 1.0, 0.18, 0.18, "ADD")
    else
      drawSprite("FavorGlow", 36, bx, by, sz, sz, a, 0, b.r, b.g, b.b, "ADD")
      drawSprite("FavorTwinkle", 38, bx, by, sz * 0.60, sz * 0.60, a, b.rot + b.age * 3, 1.0, 0.95, 0.82, "ADD")
    end
  end

  endDraw()
end

if hud then
  hud:SetScript("OnUpdate", function(_, elapsed)
    local ok, err = pcall(stepAndDraw, elapsed)
    if not ok then CJ.lastError = tostring(err) end
  end)
end

-- ------------------------------------------------------------------ combat & game event wiring --
local ev = try(CreateFrame, "Frame")
CJ.events = ev

local function handleCombatLog()
  if type(CombatLogGetCurrentEventInfo) ~= "function" then return end
  local ok, _, sub, _, srcGuid, _, _, _, dstGuid, _, _, _, spellId, spellName, _, _, _, _, _, _, _, critical = pcall(CombatLogGetCurrentEventInfo)
  if not ok then return end
  local sawSecret = isSecret(sub) or isSecret(srcGuid) or isSecret(dstGuid) or isSecret(spellName) or isSecret(critical)
  recordProbe("COMBAT_LOG_EVENT_UNFILTERED", sawSecret)
  if sawSecret then return end
  local me = safeStr(try(UnitGUID, "player"))
  if not me then return end
  local s = safeStr(sub)
  if s == "SPELL_INTERRUPT" and safeStr(dstGuid) == me then
    onEnemyInterrupt()
    return
  end
  if safeStr(srcGuid) ~= me then return end
  if s == "SPELL_DAMAGE" and critical == true then
    onFireCrit(false)
  elseif s == "SPELL_AURA_APPLIED" or s == "SPELL_AURA_REFRESH" then
    local an = resolveSpellName(spellId, spellName)
    if an == "Ignite" or an == "Impact" then
      onFireCrit(true)
    end
  end
end

local function consumePendingPivot()
  if state.pendingInterrupt then
    state.pendingInterrupt = nil
    onPivotShimmer()
    return true
  end
  return false
end

local function handleEvent(_, event, arg1, arg2, arg3, arg4)
  if event == "PLAYER_LOGIN" then
    charConfig()
    if ev and type(issecretvalue) == "function" and ev:IsEventRegistered("COMBAT_LOG_EVENT_UNFILTERED") then
      pcall(ev.UnregisterEvent, ev, "COMBAT_LOG_EVENT_UNFILTERED")
    end
    scanPlayerAuras()
    checkVitals(nil)
    return
  end

  if event == "PLAYER_REGEN_ENABLED" then
    state.killStreak = 0
    if state.auditionLowManaEnd <= nowTime() then state.lowMana = false end
    state.lowHealth = false
    state.rapidRegenNudge = false
    state.rapidRegenNudgeArmed = true
    if probe.active then printProbeReport("combat ended") end
    return
  end

  if event == "PLAYER_REGEN_DISABLED" then
    checkVitals(nil)
    return
  end

  if event == "COMBAT_LOG_EVENT_UNFILTERED" then
    handleCombatLog()
    return
  end

  if event == "UNIT_AURA" then
    if isSecret(arg1) then recordProbe("UNIT_AURA", true); return end
    local u = safeStr(arg1)
    if u == "player" then
      local s = scanPlayerAuras()
      if not s then recordProbe("UNIT_AURA", false) end
    end
    return
  end

  if event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
    local sawSecret = isSecret(arg1)
    recordProbe("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", sawSecret)
    if sawSecret then return end
    local id = safeNum(arg1)
    local sname = resolveSpellName(arg1)
    if (id and PYRO_IDS[id]) or sname == "Pyroblast" then
      state.huGlowActive = true
      onHeatingUpUpdate(3, nowTime() + 12, false)
    elseif (id and MISSILES_IDS[id]) or sname == "Arcane Missiles" then
      state.mbGlowActive = true
      onMissileBarrageGain(nowTime() + 15, false)
    else
      onClearcastGain(false)
    end
    return
  end

  if event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
    if isSecret(arg1) then return end
    local id = safeNum(arg1)
    local sname = resolveSpellName(arg1)
    if (id and PYRO_IDS[id]) or sname == "Pyroblast" then
      state.huGlowActive = false
      if state.auditionHuEnd <= nowTime() then onHeatingUpUpdate(0, 0, false) end
    elseif (id and MISSILES_IDS[id]) or sname == "Arcane Missiles" then
      state.mbGlowActive = false
      if state.auditionMbEnd <= nowTime() then onMissileBarrageEnd() end
    elseif state.clearcasting and state.auditionClearcastEnd <= nowTime() then
      onClearcastSpend()
    end
    return
  end

  if event == "UNIT_COMBAT" then
    local sawSecret = isSecret(arg1) or isSecret(arg2) or isSecret(arg4)
    recordProbe("UNIT_COMBAT", sawSecret)
    if isSecret(arg1) or isSecret(arg2) then return end
    local u, action = safeStr(arg1), safeStr(arg2)
    if (u == "target" or u == "player") and action == "CRITICAL" then
      onFireCrit(false)
    end
    return
  end

  if event == "UNIT_SPELLCAST_START" then
    local sawSecret = isSecret(arg1) or isSecret(arg2) or isSecret(arg3)
    recordProbe("UNIT_SPELLCAST_START", sawSecret)
    if isSecret(arg1) or safeStr(arg1) ~= "player" then return end
    consumePendingPivot()
    local cname, _, _, startMS, endMS = try(UnitCastingInfo, "player")
    if isSecret(cname) or isSecret(startMS) or isSecret(endMS) then
      recordProbe("UNIT_SPELLCAST_START", true)
      return
    end
    local sname = resolveSpellName(arg3, cname)
    local info = sname and CAST_SPELLS[sname]
    if info or sname then
      local t = nowTime()
      local sT = safeNum(startMS, 0) / 1000
      local eT = safeNum(endMS, 0) / 1000
      if eT <= sT then sT, eT = t, t + (info and info.dur or 2.0) end
      state.castActive = true
      state.castSpell = sname or "Spell"
      state.castKind = info and info.kind or "fire"
      state.castStart = sT
      state.castEnd = eT
      state.castProgress = clamp01((t - sT) / max(0.1, eT - sT))
      wakeHud()
    end
    return
  end

  if event == "UNIT_SPELLCAST_SUCCEEDED" then
    local sawSecret = isSecret(arg1) or isSecret(arg2) or isSecret(arg3)
    recordProbe("UNIT_SPELLCAST_SUCCEEDED", sawSecret)
    if isSecret(arg1) or safeStr(arg1) ~= "player" then return end
    consumePendingPivot()
    local sname = resolveSpellName(arg3, state.castSpell)
    local wasCast = state.castActive
    if sname then
      onCastRelease(sname, not wasCast)
    elseif wasCast then
      onCastRelease(state.castSpell or "Fireball", false)
    end
    return
  end

  if event == "UNIT_SPELLCAST_INTERRUPTED" then
    local sawSecret = isSecret(arg1) or isSecret(arg2) or isSecret(arg3)
    recordProbe("UNIT_SPELLCAST_INTERRUPTED", sawSecret)
    if isSecret(arg1) or safeStr(arg1) ~= "player" then return end
    if state.channelActive and state.channelKind == "rapidRegen" then
      local rem = max(0, state.channelEnd - nowTime())
      onRapidRegenStop(rem > 0.35)
      return
    end
    local cancelledSpell = state.castSpell
    state.castActive = false
    state.castProgress = 0
    if cancelledSpell == "Arcane Blast" and (state.missileBarrage or state.fastPyroReady or state.pom) then
      onPivotShimmer()
    else
      local t = nowTime()
      state.pendingInterrupt = { at = t, expires = t + 0.10, spell = cancelledSpell }
      wakeHud()
    end
    return
  end

  if event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" then
    if isSecret(arg1) or safeStr(arg1) ~= "player" then return end
    state.castActive = false
    state.castProgress = 0
    return
  end

  if event == "UNIT_SPELLCAST_CHANNEL_START" then
    local sawSecret = isSecret(arg1) or isSecret(arg2) or isSecret(arg3)
    recordProbe("UNIT_SPELLCAST_CHANNEL_START", sawSecret)
    if isSecret(arg1) or safeStr(arg1) ~= "player" then return end
    consumePendingPivot()
    local cname, _, _, startMS, endMS = try(UnitChannelInfo, "player")
    if isSecret(cname) or isSecret(startMS) or isSecret(endMS) then
      recordProbe("UNIT_SPELLCAST_CHANNEL_START", true)
      return
    end
    local sname = resolveSpellName(arg3, cname)
    local t = nowTime()
    local sT = safeNum(startMS, 0) / 1000
    local eT = safeNum(endMS, 0) / 1000
    if sname == "Rapid Regeneration" then
      if eT <= sT then sT, eT = t, t + 6.0 end
      state.channelActive = true
      state.channelKind = "rapidRegen"
      state.channelFast = false
      state.channelStart = sT
      state.channelEnd = eT
      state.channelProgress = 0
      wakeHud()
    elseif sname == "Arcane Missiles" then
      if eT <= sT then sT, eT = t, t + (state.missileBarrage and 2.5 or 4.0) end
      local wasMb = state.missileBarrage
      if wasMb then onMissileBarrageEnd() end
      onArcaneBlastUpdate(0, 0, false, false)
      state.channelActive = true
      state.channelKind = "missiles"
      state.channelFast = wasMb
      state.channelStart = sT
      state.channelEnd = eT
      state.channelProgress = 0
      state.channelTicks = 0
      state.channelNextTick = t + 0.08
      state.channelQueueReady = false
      wakeHud()
    elseif sname == "Evocation" then
      if eT <= sT then sT, eT = t, t + 8.0 end
      state.channelActive = true
      state.channelKind = "evocation"
      state.channelFast = false
      state.channelStart = sT
      state.channelEnd = eT
      state.channelProgress = 0
      state.channelQueueReady = false
      wakeHud()
    end
    return
  end

  if event == "UNIT_SPELLCAST_CHANNEL_STOP" then
    if isSecret(arg1) or safeStr(arg1) ~= "player" then return end
    if state.channelActive and state.channelKind == "rapidRegen" then
      local rem = max(0, state.channelEnd - nowTime())
      onRapidRegenStop(rem > 0.35)
    else
      state.channelActive = false
      state.channelKind = nil
      state.channelQueueReady = false
    end
    return
  end

  if event == "SPELL_UPDATE_COOLDOWN" then
    checkCooldowns()
    return
  end

  if event == "UNIT_POWER_UPDATE" then
    if isSecret(arg1) or safeStr(arg1) ~= "player" then return end
    checkVitals("UNIT_POWER_UPDATE")
    return
  end

  if event == "UNIT_HEALTH" then
    if isSecret(arg1) or safeStr(arg1) ~= "player" then return end
    checkVitals("UNIT_HEALTH")
    return
  end

  if event == "PARTY_KILL" then
    local sawSecret = isSecret(arg1) or isSecret(arg2)
    recordProbe("PARTY_KILL", sawSecret)
    if sawSecret then return end
    local me = safeStr(try(UnitGUID, "player"))
    if me and safeStr(arg1) == me then
      onKillingBlow()
    end
    return
  end
end

if ev then
  for _, e in ipairs({
    "PLAYER_LOGIN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "UNIT_AURA", "UNIT_COMBAT",
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
    "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE",
    "SPELL_UPDATE_COOLDOWN", "UNIT_POWER_UPDATE", "UNIT_HEALTH", "PARTY_KILL",
  }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  if type(issecretvalue) ~= "function" and type(CombatLogGetCurrentEventInfo) == "function" then
    pcall(ev.RegisterEvent, ev, "COMBAT_LOG_EVENT_UNFILTERED")
  end
  ev:SetScript("OnEvent", handleEvent)
end

-- ------------------------------------------------------------------ live options & auditions --
function CJ.setOption(key, value)
  local cfg = charConfig()
  if key == "enabled" then
    cfg.enabled = value and true or false
    if not cfg.enabled and hud then
      hidePerimeter()
      beginDraw()
      endDraw()
      hud:Hide()
    end
  elseif key == "audio" then
    cfg.audio = value and true or false
  elseif key == "vignettes" then
    cfg.vignettes = value and true or false
    if not cfg.vignettes then hidePerimeter() end
  elseif key == "hyperHdr" then
    cfg.hyperHdr = value and true or false
  elseif key == "intensity" and INTENSITY_SCALE[value] then
    cfg.intensity = value
  elseif key == "style" then
    local norm = STYLE_ALIASES[tostring(value or ""):lower()]
    if norm then
      cfg.style = norm
      if hud and hud:IsShown() then pcall(stepAndDraw, 0) end
    end
  elseif key == "timers" then
    local norm = tostring(value or ""):lower()
    if VALID_TIMERS[norm] then
      cfg.timers = norm
      if hud and hud:IsShown() then pcall(stepAndDraw, 0) end
    end
  end
  if CJ.refreshPanel then CJ.refreshPanel() end
  return cfg
end

function CJ.resetDefaults()
  local cfg = charConfig()
  cfg.enabled = DEFAULTS.enabled
  cfg.audio = DEFAULTS.audio
  cfg.vignettes = DEFAULTS.vignettes
  cfg.hyperHdr = DEFAULTS.hyperHdr
  cfg.intensity = DEFAULTS.intensity
  cfg.style = DEFAULTS.style
  cfg.timers = DEFAULTS.timers
  if hud and hud:IsShown() then pcall(stepAndDraw, 0) end
  if CJ.refreshPanel then CJ.refreshPanel() end
  return cfg
end

function CJ.audition(kind)
  if not charConfig().enabled then return false end
  local t = nowTime()
  if kind == "arcaneblast" then
    local nextS = (state.abStacks % 4) + 1
    onArcaneBlastUpdate(nextS, t + (nextS == 4 and 2.4 or 7.5), false, true)
    if nextS == 4 then state.abManaHeat = true end
  elseif kind == "heatingup" then
    local nextS = (state.heatingUp % 3) + 1
    onHeatingUpUpdate(nextS, t + (nextS == 3 and 3.2 or 10.0), true)
  elseif kind == "missilebarrage" then
    onMissileBarrageGain(t + 3.2, true)
  elseif kind == "overdrive" then
    onBerserkingGain(12, t + 4.8, true)
    onArcanePowerGain(15, t + 4.6, true)
  elseif kind == "pomwrath" then
    onPomGain(true)
    state.castActive = true
    state.castSpell = "Arcane Wrath"
    state.castKind = "wrath"
    state.castStart = t - 2.6
    state.castEnd = t + 0.65
    state.castProgress = 0.80
    state.auditionCastEnd = t + 0.65
    triggerEdgeFlash(0.94, 0.68, 1.0, 0.48, 0.62)
    wakeHud()
  elseif kind == "rapidregen" then
    state.channelActive = true
    state.channelKind = "rapidRegen"
    state.channelFast = false
    state.channelStart = t - 3.4
    state.channelEnd = t + 2.6
    state.channelProgress = 0.56
    state.auditionChannelEnd = t + 2.6
    wakeHud()
  elseif kind == "flamestrike" then
    onFlamestrikeRelease()
  elseif kind == "arcaneexplosion" then
    onArcaneExplosionRelease()
  elseif kind == "clearcast" then
    onClearcastGain(true)
  elseif kind == "critkill" then
    onFireCrit(false)
    onKillingBlow()
  elseif kind == "interrupt" then
    onEnemyInterrupt()
  elseif kind == "lowmana" then
    state.lowMana = true
    state.auditionLowManaEnd = t + 3.5
    playCue("lowMana")
    wakeHud()
  else
    return false
  end
  return true
end

-- ------------------------------------------------------------------ /ff juice Control & Audition Panel --
local AUDITION_SPECS = {
  { key = "arcaneblast",     label = "Arcane Blast +1 (1..4)",    tip = "Steps Arcane Blast charges 1..4 (4/4 mana-heat & <=3.0s low timer)." },
  { key = "heatingup",       label = "Heating Up +1 (1..3)",      tip = "#1 Priority: steps Heating Up 1..3 (3/3 Fast Pyroblast flame crown + HyperHDR flash)." },
  { key = "missilebarrage",  label = "Missile Barrage",           tip = "Priority #3: electric-cyan/violet chime, translucent outer chevrons & HyperHDR rim." },
  { key = "overdrive",       label = "Arcane Power + Berserking", tip = "OVERDRIVE: fluid magenta-crimson conduit, electric HyperHDR pulses & low timer." },
  { key = "pomwrath",        label = "PoM -> Arcane Wrath",       tip = "Presence of Mind wisps + 3.5s Arcane Wrath conduit -> violet-gold detonation." },
  { key = "rapidregen",      label = "Rapid Regen (6s)",          tip = "Troll 6s channeled heal: lush jade-emerald fluid conduit & emerald HyperHDR wash." },
  { key = "flamestrike",     label = "Flamestrike (AoE)",         tip = "Molten fiery flanking pillar blooms + rising embers + warm HyperHDR perimeter flash." },
  { key = "arcaneexplosion", label = "Arcane Explosion (AoE)",    tip = "Translucent rotating shockwave ring + violet-blue HyperHDR pulse (spam wave 1..4)." },
  { key = "clearcast",       label = "Clearcasting",              tip = "Arcane Concentration proc: translucent violet peripheral wisps + crystalline chime." },
  { key = "critkill",        label = "Fire Crit / Kill",          tip = "Solar-amber peripheral crit burst + Killing Blow streak & micro-spring recoil." },
  { key = "interrupt",       label = "Enemy Interrupt",           tip = "Genuine enemy interrupt shatter + JuiceInterrupt.ogg + red horizontal recoil." },
  { key = "lowmana",         label = "Low Mana",                  tip = "Deep ocean-sapphire HyperHDR breath + low-mana chime." },
}

local function makePillRow(parent, ui, labelText, yRow, pillW, gap, specs, onPick)
  local lbl = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  lbl:SetPoint("TOPLEFT", parent, "TOPLEFT", 14, yRow - 5)
  lbl:SetText(labelText)

  local row = { buttons = {} }
  for i, spec in ipairs(specs) do
    local pb = try(CreateFrame, "Button", nil, parent)
    if pb then
      pb:SetSize(pillW, 22)
      pb:SetPoint("TOPLEFT", parent, "TOPLEFT", 90 + (i - 1) * (pillW + gap), yRow)
      pb.border = pb:CreateTexture(nil, "BACKGROUND")
      pb.border:SetAllPoints()
      pb.bg = pb:CreateTexture(nil, "BORDER")
      pb.bg:SetPoint("TOPLEFT", pb, "TOPLEFT", 1, -1)
      pb.bg:SetPoint("BOTTOMRIGHT", pb, "BOTTOMRIGHT", -1, 1)
      pb.text = pb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      pb.text:SetPoint("CENTER")
      pb.text:SetText(spec[2])
      pb.value = spec[1]
      pb:SetScript("OnClick", function(self) onPick(self.value) end)
      ui.tip(pb, spec[2], spec[3])
      row.buttons[i] = pb
    end
  end
  function row.set(val)
    for _, pb in ipairs(row.buttons) do
      local active = pb.value == val
      if active then
        try(pb.border.SetColorTexture, pb.border, 0.90, 0.72, 0.24, 1)
        try(pb.bg.SetColorTexture, pb.bg, 0.34, 0.24, 0.07, 1)
        pb.text:SetTextColor(1.0, 0.94, 0.72, 1)
      else
        try(pb.border.SetColorTexture, pb.border, 0.34, 0.30, 0.26, 0.9)
        try(pb.bg.SetColorTexture, pb.bg, 0.11, 0.10, 0.09, 0.95)
        pb.text:SetTextColor(0.84, 0.80, 0.74, 1)
      end
    end
  end
  return row
end

local function buildPanel()
  if CJ.panel and CJ.panel.frame then return CJ.panel end
  local ui = ns.ff and ns.ff.ui
  if not ui or type(ui.makeChrome) ~= "function" then return nil end

  local W, H = 502, 500
  local f = ui.makeChrome("CombatJuicePanel", "Combat Juice — Arcane/Fire (32/16/3)", W, H, false)
  if not f then return nil end

  local p = { frame = f, auditionButtons = {} }
  CJ.panel = p

  -- Section 1: Live Toggles, Style A/B/C, HUD Timers & Intensity
  local topBox = try(CreateFrame, "Frame", nil, f)
  topBox:SetSize(W - 24, 180)
  topBox:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -32)
  ui.panel(topBox, ui.LOOK.side, 0, 22)

  local topHdr = topBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  topHdr:SetPoint("LEFT", topBox, "TOPLEFT", 10, -11)
  topHdr:SetText("Live Controls  (instant, no reload)")

  p.enabledCb = ui.check(topBox, 10, -26, "Enabled", function(on) CJ.setOption("enabled", on) end,
    "Turn Arcane/Fire Combat Juice visuals and audio on or off immediately.")
  p.audioCb = ui.check(topBox, 140, -26, "Custom Audio", function(on) CJ.setOption("audio", on) end,
    "Play custom multi-variant Arcane/Fire audio cues on SFX channel.")
  p.vignettesCb = ui.check(topBox, 294, -26, "Edge Vignettes", function(on) CJ.setOption("vignettes", on) end,
    "4 flush viewport-edge perimeter glows (off hides all 4 strips cleanly).")
  p.hyperHdrCb = ui.check(topBox, 10, -56, "HyperHDR Edge Boost", function(on) CJ.setOption("hyperHdr", on) end,
    "Boost outermost 16 px viewport edge saturation for HyperHDR ambient wall lighting.")

  p.styleRow = makePillRow(topBox, ui, "HUD Style:", -88, 120, 8, {
    { "vertical", "Vertical Columns", "Design A: Left 4-notch AB column, right 3-notch HU column + lower fluid conduits." },
    { "conduit",  "Lower Conduit",    "Design B: Open sides, sculpted lower fluid conduits + 4/3 jewel pips & outer brackets." },
    { "minimal",  "Minimalist Glow",  "Design C: HyperHDR-first slim lower energy thread + tiny jewel pips." },
  }, function(v) CJ.setOption("style", v) end)

  p.timersRow = makePillRow(topBox, ui, "HUD Timers:", -118, 120, 8, {
    { "low", "Low Timers", "Show bare borderless 0.0 numerals ONLY when a critical window is running low." },
    { "off", "Off",        "Pure visual HUD — hide even low-window countdown numerals." },
  }, function(v) CJ.setOption("timers", v) end)

  p.intensityRow = makePillRow(topBox, ui, "Intensity:", -148, 120, 8, {
    { "subtle",   "Subtle",   "Restrained bursts, smaller recoil, gentle perimeter wash." },
    { "balanced", "Balanced", "Clean ARPG feedback tuned for 32:9 raid & dungeon clarity." },
    { "bold",     "Bold",     "Larger bursts, punchier micro-recoil, richer HyperHDR wash." },
  }, function(v) CJ.setOption("intensity", v) end)

  -- Section 2: Live Audition Grid (2x6 grid — 12 Forever & AoE triggers, generous width, zero clipping)
  local audBox = try(CreateFrame, "Frame", nil, f)
  audBox:SetSize(W - 24, 232)
  audBox:SetPoint("TOPLEFT", topBox, "BOTTOMLEFT", 0, -8)
  ui.panel(audBox, ui.LOOK.side, 0, 22)

  local audHdr = audBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  audHdr:SetPoint("LEFT", audBox, "TOPLEFT", 10, -11)
  audHdr:SetText("Live Audition  (WoW Forever 32/16/3 + AoE preview in town)")

  local cols, btnW, btnH, gapX, gapY = 2, 221, 26, 12, 6
  local startX, startY = 12, -32
  for i, spec in ipairs(AUDITION_SPECS) do
    local col = (i - 1) % cols
    local row = floor((i - 1) / cols)
    local bx = startX + col * (btnW + gapX)
    local by = startY - row * (btnH + gapY)
    local b = ui.button(audBox, bx, by, btnW, spec.label, function()
      CJ.audition(spec.key)
    end, spec.tip)
    if b then
      b:SetHeight(btnH)
      p.auditionButtons[#p.auditionButtons + 1] = b
    end
  end

  -- Section 3: Bottom Utility Row (Forever Probe + Reset Defaults)
  local footY = -464
  p.probeBtn = ui.button(f, 12, footY, 244, "Forever Probe (/ff juiceprobe)", function()
    CJ.toggleProbe()
  end, "Record clean vs issecretvalue combat events and non-secret player aura names on WoW Forever 12.0.")
  if p.probeBtn then p.probeBtn:SetHeight(24) end

  p.resetBtn = ui.button(f, W - 132, footY, 120, "Reset Defaults", function()
    CJ.resetDefaults()
  end, "Restore Vertical Columns, Low Timers, HyperHDR Edge Boost and Balanced intensity.")
  if p.resetBtn then p.resetBtn:SetHeight(24) end

  ui.closeOnEscape(f, true)
  CJ.refreshPanel()
  return p
end

function CJ.refreshPanel()
  local p = CJ.panel
  if not p then return end
  local cfg = charConfig()
  if p.enabledCb then try(p.enabledCb.SetChecked, p.enabledCb, cfg.enabled) end
  if p.audioCb then try(p.audioCb.SetChecked, p.audioCb, cfg.audio) end
  if p.vignettesCb then try(p.vignettesCb.SetChecked, p.vignettesCb, cfg.vignettes) end
  if p.hyperHdrCb then try(p.hyperHdrCb.SetChecked, p.hyperHdrCb, cfg.hyperHdr) end
  if p.styleRow and p.styleRow.set then p.styleRow.set(cfg.style) end
  if p.timersRow and p.timersRow.set then p.timersRow.set(cfg.timers) end
  if p.intensityRow and p.intensityRow.set then p.intensityRow.set(cfg.intensity) end
  if p.probeBtn then
    p.probeBtn:SetText(probe.active and "Probe: ON (/ff juiceprobe)" or "Forever Probe (/ff juiceprobe)")
  end
end

function CJ.togglePanel()
  local p = buildPanel()
  if not p or not p.frame then return false end
  if p.frame:IsShown() then
    p.frame:Hide()
  else
    CJ.refreshPanel()
    p.frame:Show()
  end
  return true
end

-- Slash entrypoint called from FantasyForce.lua (/ff juice [style a|b|c|timers low|off|probe|on|off|subtle|balanced|bold|reset])
function CJ.command(rest)
  local arg = tostring(rest or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
  if arg == "" then
    CJ.togglePanel()
    return nil
  elseif arg == "probe" then
    CJ.toggleProbe()
    return nil
  elseif arg == "on" then
    CJ.setOption("enabled", true)
    return "Combat Juice enabled."
  elseif arg == "off" then
    CJ.setOption("enabled", false)
    return "Combat Juice disabled."
  elseif INTENSITY_SCALE[arg] then
    CJ.setOption("intensity", arg)
    return "Combat Juice intensity: " .. arg .. "."
  elseif arg == "reset" then
    CJ.resetDefaults()
    return "Combat Juice reset to defaults."
  end
  local styleArg = arg:match("^style%s+(%S+)$")
  if styleArg and STYLE_ALIASES[styleArg] then
    CJ.setOption("style", STYLE_ALIASES[styleArg])
    return "Combat Juice style: " .. STYLE_ALIASES[styleArg] .. "."
  end
  local timerArg = arg:match("^timers?%s+(%S+)$")
  if timerArg and VALID_TIMERS[timerArg] then
    CJ.setOption("timers", timerArg)
    return "Combat Juice timers: " .. timerArg .. "."
  end
  CJ.togglePanel()
  return nil
end
