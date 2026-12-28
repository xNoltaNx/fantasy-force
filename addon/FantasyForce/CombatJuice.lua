-- FantasyForce WoW Forever Arcane/Fire (32/16/3) Troll Mage Combat Juice v5:
-- Organic "Master of the Arcane & Fire Arts" ARPG feedback anchored to a single non-protected,
-- click-through (EnableMouse(false)) HUD overlay frame (FantasyForceCombatJuiceHUD). Pure Lua OnUpdate with 0 idle
-- CPU cost when settled, 100% combat-safe, 100% issecretvalue-guarded, 0 Blizzard frame taint.
--
-- Combat Juice v5 upgrades:
--   1. Living Arcane & Fire Wings + Smooth Flipbook Orbs (default style "organic"): curved left Arcane wing
--      (JuiceArcaneWing.tga + 4x2 JuiceWingArcaneFlow.tga + 4 dormant rings + 4 tiered smooth 4x4 JuiceArcaneFlipbook
--      / JuiceArcaneCore / JuiceArcaneOrb orbs) and curved right Fire wing (JuiceFireWing.tga + 4x2 JuiceWingFireFlow
--      + clean 3 flaming 4x4 JuiceFireFlipbook / JuiceFireCore orbs + rising JuiceEmberMotes sparks, zero retired
--      Pyro rock/crown, zero idle PoM ready vortex) flanking a 100% open center playfield.
--   2. Arcane Charge #.# Juicy Timer (CharItemHeavy.ttf THICKOUTLINE) + < 8.0s Overstack Warning: always visible
--      while Arcane Charge is active (unless timers="off"), smoothly shifting calm pearl-lavender (>8.0s) -> warm
--      amber-gold with breathing halo, draining wing fill & amber-dusk caution shimmer (<=8.0s) -> coral-rose (<=3.0s).
--   3. Arcane Wrath 4-Edge Nebula Wind-Up (R8b +dr/dt camera-ward 1/z particle tunnel, smooth mid-cast cancel
--      coast-down) + Cast-Release Payoff (R9 soft 4-edge bloom, whisper-soft full-screen airglow kiss, cast-bar
--      flare handoff & reversed -dr/dt forward target pulse for both Arcane Wrath and braided gold/violet PoM + Wrath).
--   4. Locked v5 Audio Cues: JuiceFastPyro.ogg, JuiceMissileBarrage.ogg, JuiceAb4Overcharge.ogg, JuiceClearcast.ogg,
--      JuiceStopcastSnap.ogg, and JuiceOverdrive.ogg (preserving JuiceArcanePower.ogg for solo Arcane Power).
--   5. Live A/B/C Style Switching (/ff juice & /ff juice style a|b|c, zero reload):
--      - Style A: Organic Arts ("organic", default)
--      - Style B: Lower Conduit ("conduit")
--      - Style C: Minimalist ("minimal")
--
-- Loaded after FantasyForce.lua. Plain Lua 5.1; all API calls guarded.

local addonName, ns = ...
if type(ns) ~= "table" then ns = {} end

local CJ = { listening = false }
ns.combatJuice = CJ

local pcall, type, pairs, ipairs, tostring, tonumber = pcall, type, pairs, ipairs, tostring, tonumber
local sin, cos, abs, floor, max, min, pi, exp = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi, math.exp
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
  local sat = 1.65
  local sr = clamp01(avg + (r - avg) * sat)
  local sg = clamp01(avg + (g - avg) * sat)
  local sb = clamp01(avg + (b - avg) * sat)
  local peak = max(sr, sg, sb)
  local chroma = peak - min(sr, sg, sb)
  if peak > 0.05 and peak < 0.98 and chroma > 0.08 then
    local lift = min(1.18, 0.98 / peak)
    sr = clamp01(sr * lift)
    sg = clamp01(sg * lift)
    sb = clamp01(sb * lift)
  end
  return sr, sg, sb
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
  enabled = false,
  audio = true,
  vignettes = true,
  hyperHdr = false,
  hyperHdrLevel = "punchy", -- "standard" | "punchy" | "max"
  intensity = "balanced", -- "subtle" | "balanced" | "bold"
  style = "organic",      -- "organic" | "conduit" | "minimal"
  timers = "low",         -- "low" | "off"
}

-- Single file-scope table for v1.2.1 HyperHDR 125-LED Room Lighting Overdrive (preserves Lua 5.1 local budget)
local HYPER = {
  LEVEL_SCALE = {
    standard = 0.72,
    punchy   = 1.15,
    max      = 1.55,
  },
  AIRGLOW_CAP = {
    standard = 0.07,
    punchy   = 0.105,
    max      = 0.14,
  },
  AIRGLOW_MUL = {
    standard = 0.85,
    punchy   = 1.15,
    max      = 1.65,
  },
  zone = nil,
  inner = nil,
  lastW = 0,
  lastH = 0,
  impulseT = 0,
  impulseDur = 0,
  impulseAge = 0,
  impulseStr = 0,
  impulseR = 1, impulseG = 1, impulseB = 1,
  impulseR2 = nil, impulseG2 = nil, impulseB2 = nil,
  impulseCenter = 0,
  impulseSideBias = nil,
  impulseIsAura = false,
  edges = {
    top    = { r = 0, g = 0, b = 0, a = 0, rimA = 0, boost = 0 },
    bottom = { r = 0, g = 0, b = 0, a = 0, rimA = 0, boost = 0 },
    left   = { r = 0, g = 0, b = 0, a = 0, rimA = 0, boost = 0 },
    right  = { r = 0, g = 0, b = 0, a = 0, rimA = 0, boost = 0 },
  },
  lastAirglowAlpha = 0,
}
CJ.hyper = HYPER

local INTENSITY_SCALE = {
  subtle = 0.62,
  balanced = 1.0,
  bold = 1.38,
}

local STYLE_ALIASES = {
  a = "organic",
  organic = "organic",
  vertical = "organic", -- legacy v3 upgrade path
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
  if not HYPER.LEVEL_SCALE[cfg.hyperHdrLevel] then cfg.hyperHdrLevel = DEFAULTS.hyperHdrLevel end
  if not INTENSITY_SCALE[cfg.intensity] then cfg.intensity = DEFAULTS.intensity end
  local normStyle = STYLE_ALIASES[tostring(cfg.style or ""):lower()]
  cfg.style = normStyle or DEFAULTS.style
  if not VALID_TIMERS[cfg.timers] then cfg.timers = DEFAULTS.timers end
  return cfg
end
CJ.config = charConfig

local function intensityMult()
  return INTENSITY_SCALE[charConfig().intensity] or 1.0
end

-- ------------------------------------------------------------------ custom audio cues --
local SOUND_CUES = {
  fireRelease    = { "JuiceFireRelease1.ogg", "JuiceFireRelease2.ogg" },
  crit           = { "JuiceCrit1.ogg", "JuiceCrit2.ogg" },
  clearcast      = { "JuiceClearcast.ogg" },
  pom            = { "JuicePom.ogg" },
  arcanePower    = { "JuiceArcanePower.ogg" },
  overdrive      = { "JuiceOverdrive.ogg" },
  ab4Overcharge  = { "JuiceAb4Overcharge.ogg" },
  stopcastPivot  = { "JuiceStopcastSnap.ogg" },
  kill           = { "JuiceKill1.ogg", "JuiceKill2.ogg" },
  interrupt      = { "JuiceInterrupt.ogg" },
  lowMana        = { "JuiceLowMana.ogg" },
  missileBarrage = { "JuiceMissileBarrage.ogg" },
  fastPyro       = { "JuiceFastPyro.ogg" },
}
local SOUND_FALLBACKS = {
  missileBarrage = "clearcast",
  fastPyro       = "crit",
  overdrive      = "arcanePower",
  ab4Overcharge  = "clearcast",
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
  local willPlay = try(PlaySoundFile, path, "SFX")
  if not willPlay and SOUND_FALLBACKS[cueKey] then
    return playCue(SOUND_FALLBACKS[cueKey])
  end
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
  [8413] = "Fire Blast", [10197] = "Fire Blast", [10199] = "Fire Blast", [27078] = "Fire Blast",
  [27079] = "Fire Blast", [42872] = "Fire Blast", [42873] = "Fire Blast", [108853] = "Fire Blast",
  [319836] = "Fire Blast",
  [2120] = "Flamestrike", [2121] = "Flamestrike", [8422] = "Flamestrike", [8423] = "Flamestrike",
  [10215] = "Flamestrike", [10216] = "Flamestrike", [27086] = "Flamestrike", [42925] = "Flamestrike", [42926] = "Flamestrike",
  [1449] = "Arcane Explosion", [8437] = "Arcane Explosion", [8438] = "Arcane Explosion", [8439] = "Arcane Explosion",
  [10201] = "Arcane Explosion", [10202] = "Arcane Explosion", [27080] = "Arcane Explosion", [27082] = "Arcane Explosion",
  [42920] = "Arcane Explosion", [42921] = "Arcane Explosion",
  [5143] = "Arcane Missiles", [5144] = "Arcane Missiles", [5145] = "Arcane Missiles",
  [8416] = "Arcane Missiles", [8417] = "Arcane Missiles", [10211] = "Arcane Missiles",
  [10212] = "Arcane Missiles", [25345] = "Arcane Missiles", [38699] = "Arcane Missiles",
  [38704] = "Arcane Missiles", [42843] = "Arcane Missiles", [42846] = "Arcane Missiles",
  [30451] = "Arcane Blast", [36032] = "Arcane Blast", [42894] = "Arcane Blast", [42896] = "Arcane Blast", [42897] = "Arcane Blast",
  [44425] = "Arcane Barrage", [44780] = "Arcane Barrage", [44781] = "Arcane Barrage",
  [12051] = "Evocation",
  [12043] = "Presence of Mind",
  [12042] = "Arcane Power",
  [12536] = "Clearcasting",
  [26297] = "Berserking", [20554] = "Berserking", [26635] = "Berserking",
  [1248805] = "Revelation",
}

local function resolveSpellName(spellId, fallback)
  local direct = safeStr(spellId)
  if direct and direct ~= "" then return direct end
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
  local name = safeStr(fallback)
  if name and name ~= "" then return name end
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
  -- Arcane Blast 1..4 charge gauge + v5 <8.0s overstack warning
  abStacks = 0,
  abAuraDriven = false,
  abEnd = 0,
  abRemaining = 0,
  abUrgent = false,
  abLowWarn = false,
  abLowFrac = 0,
  abDrainFillFactor = 1.0,
  abWarnHaloAlpha = 0,
  abTimerState = "calm",
  abTimerScale = 1.0,
  abManaHeat = false,
  abPulseT = 0,
  -- v5 living wings & smooth orb flipbook/pop state
  abFbPhase = 0,
  huFbPhase = 0,
  abWingPhase = 0,
  huWingPhase = 0,
  abOrbVis = { 0, 0, 0, 0 },
  abGainAge = { 99, 99, 99, 99 },
  huOrbVis = { 0, 0, 0 },
  huGainAge = { 99, 99, 99 },
  -- v5 Arcane Wrath R8b wind-up / cancel coast-down & R9 cast-release flash + reversed forward Z-pulse
  wrathWindupAlpha = 0,
  wrathProg = 0,
  wrathCancelling = false,
  wrathCancelU = 0,
  wrathZPhase = 0,
  wrathZVel = 0,
  wrathWavePh = 0,
  wrathReleaseAge = -1,
  wrathReleaseFlashEnv = 0,
  pomReleaseAge = -1,
  pomReleaseFlashEnv = 0,
  castReleaseFlashT = 0,
  castReleaseFlashDur = 0.24,
  castReleaseFlashKind = "wrath",
  wrathAirglowAlpha = 0,
  wrathLastWindupMeanDrDt = 0,
  wrathLastReleaseMeanDrDt = 0,
  wrathLastActiveParticles = 0,
  -- v5 Troll Berserking red/green side framing & 3D forward-into-world speed lines
  berserkVis = 0,
  berserkZPhase = 0,
  berserkZVel = 0,
  berserkSpeedMeanDrDt = 0,
  berserkSpeedMeanDScaleDt = 0,
  berserkActiveSpeedLines = 0,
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
  -- Enchant Weapon - Revelation (+100% Crit on next direct spell!)
  revelation = false,
  revelationAge = 0,
  revelationEnd = 0,
  revelationRemaining = 0,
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
  fireBlastCdEnd = 0,
  fireBlastCdLocal = false,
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
  -- HyperHDR & animated flipbook magic edge perimeter state
  activePerimeter = nil,
  perim = {
    alpha = 0,
    salpha = 0,
    r = 0.84, g = 0.42, b = 1.0,
    sr = 0.84, sg = 0.42, sb = 1.0,
    kind = "arcane",
    skind = nil,
    tag = nil,
    isDual = false,
  },
  abVis = 0,
  huVis = 0,
  edgeFlipFrame = 0,
  edgeScrollU = 0,
  edgeFlashKind = "fire",
  edgeFlashT = 0,
  edgeFlashDur = 0.45,
  edgeFlashR = 1,
  edgeFlashG = 0.72,
  edgeFlashB = 0.2,
  edgeFlashA = 0.65,
  -- Tactile responsive button-press animation timers (0 when settled!)
  abPressT = 0,
  abPressDur = 0.36,
  firePressT = 0,
  firePressDur = 0.38,
  mbSparkT = 0,
  pomSnapT = 0,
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
  auditionRevelationEnd = 0,
  auditionLowManaEnd = 0,
  auditionCastEnd = 0,
  auditionChannelEnd = 0,
}
CJ.state = state

-- Single file-scope table for Practice Dummy Mode (/ff dummy) to preserve Lua 5.1 local budget
local DUMMY = {
  active = false,
  procMode = "high", -- "high" | "normal"
  fastTimer = false,
  boundList = {},
  boundMap = {},
  keyButtons = {},
  seqState = {},
  needsClearOnLeave = false,
  rngState = 1337,
}
CJ.dummy = DUMMY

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
  casts = {},
}
CJ.probe = probe

local function resetProbeCounts()
  probe.counts = {}
  probe.auras = { HELPFUL = {}, HARMFUL = {} }
  probe.casts = {}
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

local function recordProbeCast(evTag, rawId, resolvedName)
  if not probe.active then return end
  local idStr = isSecret(rawId) and "secret" or tostring(rawId or "nil")
  local nameStr = resolvedName or "nil"
  local list = probe.casts
  list[#list + 1] = format("%s[%s->%s]", evTag, idStr, nameStr)
  if #list > 6 then table.remove(list, 1) end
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
  if #(probe.casts or {}) > 0 then
    lines[#lines + 1] = "  Recent casts: " .. concat(probe.casts, ", ")
  end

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
  if CJ.syncEvents then CJ.syncEvents() end
  if CJ.refreshPanel then CJ.refreshPanel() end
  return probe.active
end

-- ------------------------------------------------------------------ HUD overlay, animated flipbook edges & pooled renderer --
local ADD_TEX = {
  JuiceEmberBurst = true,
  JuiceArcaneSigil = true,
  JuiceArcaneCrescent = true,
  JuiceFireCrescent = true,
  JuiceSpellWave = true,
  JuiceEdgeArcaneFlip = true,
  JuiceEdgeFireFlip = true,
  JuiceArcaneFlipbook = true,
  JuiceFireFlipbook = true,
  JuiceWingArcaneFlow = true,
  JuiceWingFireFlow = true,
  JuiceFireIgniteBurst = true,
  JuiceClearcastHalo = true,
  JuiceClearcastPrism = true,
  JuiceMbSigil = true,
  JuiceMbWisps = true,
  JuiceWrathTendril = true,
  JuicePomSupernova = true,
  JuicePomFlipbook = true,
  JuiceEmberMotes = true,
  JuiceEdgeMist = true,
  JuiceEdgePlume = true,
  JuiceRogueAsh = true,
  JuiceRogueBreak = true,
  JuiceRogueSlash = true,
  JuiceRogueStreak = true,
  JuiceRogueThread = true,
  FavorGlow = true,
  FavorRing = true,
  FavorTwinkle = true,
  FavorGlint = true,
}

local V5 = {
  JUICY_FONT = MEDIA .. "CharItemHeavy.ttf",
  ARCANE_INTENSITY = { [0] = 0.12, 0.36, 0.54, 0.74, 1.18 },
  ARCANE_FILL_FRAC = { [0] = 0.00, 0.30, 0.56, 0.80, 1.00 },
  ARCANE_ORB_SCALE = { 0.60, 0.73, 0.86, 1.00 },
  ARCANE_FB_FPS    = { [0] = 4.0,  6.5,  12.0, 18.5, 27.0 },
  ARCANE_FLOW_FPS  = { [0] = 2.4,  4.0,  6.4,  9.2,  13.0 },
  ARCANE_ORBS      = {
    { x = -164, y = -104 },
    { x = -206, y =  -36 },
    { x = -206, y =   36 },
    { x = -164, y =  104 },
  },
  FIRE_INTENSITY = { [0] = 0.12, 0.38, 0.62, 1.22 },
  FIRE_FILL_FRAC = { [0] = 0.00, 0.36, 0.68, 1.00 },
  FIRE_ORB_SCALE = { 0.64, 0.82, 1.00 },
  FIRE_FB_FPS    = { [0] = 4.0,  6.5,  12.0, 27.0 },
  FIRE_FLOW_FPS  = { [0] = 2.4,  4.4,  7.6,  13.5 },
  FIRE_ORBS      = {
    { x = 174, y = -94 },
    { x = 214, y =  -2 },
    { x = 174, y =  90 },
  },
  MOTE_UV = {
    spark   = { 0.015, 0.485, 0.015, 0.485 },
    coal    = { 0.515, 0.985, 0.015, 0.485 },
    wisp    = { 0.015, 0.485, 0.515, 0.985 },
    droplet = { 0.515, 0.985, 0.515, 0.985 },
  },
  INV_SQRT2 = 0.70710678,
  _tc8 = { 0, 0, 0, 1, 1, 0, 1, 1 },
  -- 8-arg SetTexCoord for horizontal top/bottom JuiceEdgeMist (rot = 0, flush u=0 on screen border, fading inward to u=1)
  MIST_UV_TOP = { 0, 1, 1, 1, 0, 0, 1, 0 },
  MIST_UV_BOT = { 1, 0, 0, 0, 1, 1, 0, 1 },
  PERIM_PLUME_ANGLES = { 0.08, 0.21, 0.79, 0.92, -0.08, -0.21, -0.79, -0.92 },
  DIRECT_SPELLS = {
    ["Arcane Wrath"] = true,
    ["Arcane Blast"] = true,
    ["Arcane Barrage"] = true,
    ["Arcane Explosion"] = true,
    ["Pyroblast"] = true,
    ["Fireball"] = true,
    ["Scorch"] = true,
    ["Fire Blast"] = true,
    ["Flamestrike"] = true,
    ["Frostbolt"] = true,
    ["Cone of Cold"] = true,
    ["Blast Wave"] = true,
    ["Dragon's Breath"] = true,
  },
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

-- Asymmetric per-side perimeter weights & non-harmonic tiling profiles:
--   Left & Right (~1.45x): fuller, dramatic organic vertical reach on 32:9 ultrawide periphery
--   Bottom (~1.05x):       medium-grounded weight framing lower action area
--   Top (~0.72x):          lighter, sleeker crest keeping top nameplates/sky airy
--   Distinct prime-like tile ratios, starting U phases, flipbook frame offsets (0/1/2/3),
--   and asymmetric counter-scroll speeds (with mirrored Layer 2) break visual tiling repetition.
local EDGE_SIDES = { "top", "bottom", "left", "right" }
local EDGE_PROFILE = {
  top = {
    depth1 = 76,  depth2 = 66,  rim = 10, alphaWeight = 0.88,
    tileRatioA = 6.13, tileRatioB = 4.57,
    phaseA = 0.07, phaseB = 0.61,
    speedA =  0.115, speedB = -0.079,
    frameOff = 0, breathHz = 1.73, breathPhase = 0.00,
  },
  bottom = {
    depth1 = 112, depth2 = 98,  rim = 11, alphaWeight = 1.00,
    tileRatioA = 5.23, tileRatioB = 3.79,
    phaseA = 0.43, phaseB = 0.19,
    speedA = -0.137, speedB =  0.091,
    frameOff = 2, breathHz = 1.49, breathPhase = 2.09,
  },
  left = {
    depth1 = 154, depth2 = 134, rim = 13, alphaWeight = 1.12,
    tileRatioA = 3.47, tileRatioB = 2.63,
    phaseA = 0.71, phaseB = 0.37,
    speedA =  0.173, speedB = -0.113,
    frameOff = 1, breathHz = 1.91, breathPhase = 1.17,
  },
  right = {
    depth1 = 154, depth2 = 134, rim = 13, alphaWeight = 1.12,
    tileRatioA = 4.19, tileRatioB = 2.93,
    phaseA = 0.29, phaseB = 0.83,
    speedA = -0.159, speedB =  0.127,
    frameOff = 3, breathHz = 1.61, breathPhase = 3.84,
  },
}

-- 4 weighted corner-anchored magic blooms (TL, TR, BL, BR):
-- Asymmetric sizes & tuck offsets visually tie the fuller sides into top/bottom edges
-- and break the uniform wallpaper-strip look; hidden & 0 alpha when idle.
local CORNER_KEYS = { "TL", "TR", "BL", "BR" }
local CORNER_SPECS = {
  TL = {
    point = "TOPLEFT",     ox =  28, oy = -22, side = "left",
    haloSz = 242, burstSz = 182, accentSz = 144,
    rotBurst =  0.21, rotAccent = -0.34,
    breathHz = 1.63, breathPhase = 0.00, alphaWeight = 0.86,
  },
  TR = {
    point = "TOPRIGHT",    ox = -32, oy = -24, side = "right",
    haloSz = 268, burstSz = 202, accentSz = 160,
    rotBurst = -0.25, rotAccent =  0.39,
    breathHz = 1.87, breathPhase = 1.72, alphaWeight = 0.90,
  },
  BL = {
    point = "BOTTOMLEFT",  ox =  40, oy =  34, side = "left",
    haloSz = 324, burstSz = 244, accentSz = 192,
    rotBurst = -0.18, rotAccent =  0.29,
    breathHz = 1.41, breathPhase = 3.14, alphaWeight = 1.06,
  },
  BR = {
    point = "BOTTOMRIGHT", ox = -36, oy =  30, side = "right",
    haloSz = 294, burstSz = 222, accentSz = 176,
    rotBurst =  0.23, rotAccent = -0.32,
    breathHz = 1.71, breathPhase = 4.65, alphaWeight = 1.02,
  },
}

-- 4 flush 0px animated flipbook magic edge overlays (primary + mirrored counter-scrolling layer) + thin outer HyperHDR rim
local function makeEdgeSet(depthField, sublevel, isMagic)
  local set = {}
  if not hud or not UIParent then return set end
  for _, side in ipairs(EDGE_SIDES) do
    local prof = EDGE_PROFILE[side]
    local depth = type(depthField) == "string" and prof[depthField] or depthField
    local t = hud:CreateTexture(nil, "BACKGROUND", nil, sublevel)
    if isMagic then
      t:SetTexture(MEDIA .. "JuiceEdgeArcaneFlip")
      try(t.SetBlendMode, t, "ADD")
    else
      t:SetTexture(WHITE)
      try(t.SetBlendMode, t, "BLEND")
    end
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
    t:SetAlpha(0)
    t:Hide()
    set[side] = t
  end
  return set
end

local function makeCornerBlooms()
  local set = {}
  if not hud or not UIParent then return set end
  for _, key in ipairs(CORNER_KEYS) do
    local spec = CORNER_SPECS[key]
    local function mkTex(file, sublevel, sz)
      local t = hud:CreateTexture(nil, "BACKGROUND", nil, sublevel)
      t:SetTexture(MEDIA .. file)
      t._boundPath = MEDIA .. file
      try(t.SetBlendMode, t, "ADD")
      t:ClearAllPoints()
      t:SetPoint("CENTER", UIParent, spec.point, spec.ox, spec.oy)
      t:SetSize(sz, sz)
      t:SetAlpha(0)
      t:Hide()
      return t
    end
    set[key] = {
      halo   = mkTex("FavorGlow", 3, spec.haloSz),
      burst  = mkTex("JuiceEmberBurst", 4, spec.burstSz),
      accent = mkTex("JuiceArcaneSigil", 5, spec.accentSz),
    }
  end
  return set
end

local hyperRim = makeEdgeSet("rim", 0, false)
HYPER.zone = makeEdgeSet(80, -2, false)
HYPER.inner = makeEdgeSet(160, -1, false)
for _, side in ipairs(EDGE_SIDES) do
  if HYPER.inner[side] then try(HYPER.inner[side].SetBlendMode, HYPER.inner[side], "ADD") end
end
function HYPER.syncLayout(sw, sh)
  sw = safeNum(sw, 1440)
  sh = safeNum(sh, 900)
  if sw == HYPER.lastW and sh == HYPER.lastH then return end
  HYPER.lastW, HYPER.lastH = sw, sh
  local zTop = max(40, floor(sh * 0.088))
  local zBot = max(48, floor(sh * 0.108))
  local zLR  = max(60, floor(sw * 0.092))
  local iTop = max(90, floor(sh * 0.21))
  local iBot = max(110, floor(sh * 0.26))
  local iLR  = max(140, floor(sw * 0.28))
  if HYPER.zone then
    if HYPER.zone.top    then HYPER.zone.top:SetHeight(zTop) end
    if HYPER.zone.bottom then HYPER.zone.bottom:SetHeight(zBot) end
    if HYPER.zone.left   then HYPER.zone.left:SetWidth(zLR) end
    if HYPER.zone.right  then HYPER.zone.right:SetWidth(zLR) end
  end
  if HYPER.inner then
    if HYPER.inner.top    then HYPER.inner.top:SetHeight(iTop) end
    if HYPER.inner.bottom then HYPER.inner.bottom:SetHeight(iBot) end
    if HYPER.inner.left   then HYPER.inner.left:SetWidth(iLR) end
    if HYPER.inner.right  then HYPER.inner.right:SetWidth(iLR) end
  end
end
HYPER.syncLayout(UIParent and try(UIParent.GetWidth, UIParent), UIParent and try(UIParent.GetHeight, UIParent))
local edgeStrips = makeEdgeSet("depth1", 1, true)
local edgeLayer2 = makeEdgeSet("depth2", 2, true)
local cornerBlooms = makeCornerBlooms()
if hud and UIParent then
  local ag = hud:CreateTexture(nil, "BACKGROUND", nil, 6)
  ag:SetTexture(WHITE)
  try(ag.SetBlendMode, ag, "ADD")
  ag:SetAllPoints(UIParent)
  ag:SetAlpha(0)
  ag:Hide()
  V5.airglowTex = ag
end
CJ.edgeStrips = edgeStrips
CJ.edgeLayer2 = edgeLayer2
CJ.hyperRim = hyperRim
CJ.hyperZone = HYPER.zone
CJ.hyperInner = HYPER.inner
CJ.cornerBlooms = cornerBlooms

function HYPER.hideAll(clearImpulse)
  for _, side in ipairs(EDGE_SIDES) do
    if hyperRim[side] then hyperRim[side]:SetAlpha(0); hyperRim[side]:Hide() end
    if HYPER.zone and HYPER.zone[side] then HYPER.zone[side]:SetAlpha(0); HYPER.zone[side]:Hide() end
    if HYPER.inner and HYPER.inner[side] then HYPER.inner[side]:SetAlpha(0); HYPER.inner[side]:Hide() end
    local e = HYPER.edges[side]
    if e then e.r, e.g, e.b, e.a, e.rimA, e.boost = 0, 0, 0, 0, 0, 0 end
  end
  if V5.airglowTex then V5.airglowTex:SetAlpha(0); V5.airglowTex:Hide() end
  HYPER.lastAirglowAlpha = 0
  HYPER.lastOrganicPeak = 0
  HYPER.lastOrganicSides = nil
  if clearImpulse then
    HYPER.impulseT = 0
    HYPER.impulseAge = 0
    HYPER.impulseDur = 0
    HYPER.impulseStr = 0
    HYPER.impulseCenter = 0
    HYPER.impulseSideBias = nil
    HYPER.impulseIsAura = false
  end
end

local function hidePerimeter()
  state.activePerimeter = nil
  state.wrathAirglowAlpha = 0
  HYPER.hideAll(false)
  if state.perim then
    state.perim.alpha = 0
    state.perim.salpha = 0
    state.perim.tag = nil
    state.perim.isDual = false
  end
  for _, side in ipairs(EDGE_SIDES) do
    if edgeStrips[side] then edgeStrips[side]:SetAlpha(0); edgeStrips[side]:Hide() end
    if edgeLayer2[side] then edgeLayer2[side]:SetAlpha(0); edgeLayer2[side]:Hide() end
    if hyperRim[side] then hyperRim[side]:SetAlpha(0); hyperRim[side]:Hide() end
  end
  for _, key in ipairs(CORNER_KEYS) do
    local cb = cornerBlooms[key]
    if cb then
      if cb.halo then cb.halo:SetAlpha(0); cb.halo:Hide() end
      if cb.burst then cb.burst:SetAlpha(0); cb.burst:Hide() end
      if cb.accent then cb.accent:SetAlpha(0); cb.accent:Hide() end
    end
  end
end

local function applyRimStrip(tex, side, r, g, b, a)
  if not tex or a <= 0.003 then
    if tex then tex:SetAlpha(0); tex:Hide() end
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

-- Maps a 4x1 seamless animated magic flipbook band onto any of the 4 screen edges with optional U-mirroring
local function applyMagicEdge(tex, side, kind, frameIdx, uOff, uSpan, r, g, b, a, mirrorU)
  if not tex or a <= 0.003 then
    if tex then tex:SetAlpha(0); tex:Hide() end
    return
  end
  local file = kind == "fire" and "JuiceEdgeFireFlip" or "JuiceEdgeArcaneFlip"
  local path = MEDIA .. file
  if tex._boundPath ~= path then
    if not try(tex.SetTexture, tex, path, "REPEAT", "CLAMP") then
      tex:SetTexture(path)
    end
    tex._boundPath = path
  end
  local vOuter = frameIdx * 0.25 + 0.004
  local vInner = (frameIdx + 1) * 0.25 - 0.004
  local u0 = (uOff or 0) % 1.0
  local u1 = u0 + max(0.5, uSpan or 1.0)
  local uStart, uEnd = u0, u1
  if mirrorU then uStart, uEnd = u1, u0 end
  if side == "top" then
    try(tex.SetTexCoord, tex, uStart, uEnd, vOuter, vInner)
  elseif side == "bottom" then
    try(tex.SetTexCoord, tex, uStart, uEnd, vInner, vOuter)
  elseif side == "left" then
    try(tex.SetTexCoord, tex, uStart, vOuter, uEnd, vOuter, uStart, vInner, uEnd, vInner)
  else
    try(tex.SetTexCoord, tex, uStart, vInner, uEnd, vInner, uStart, vOuter, uEnd, vOuter)
  end
  tex:SetVertexColor(r, g, b, 1)
  tex:SetAlpha(clamp01(a))
  tex:Show()
end

-- Updates one corner-anchored additive magic bloom cluster (halo + EmberBurst + SpellWave/ArcaneSigil)
local function applyCornerBloom(cb, spec, cKind, r, g, b, alpha, baseScale, isDualSchool)
  if not cb or alpha <= 0.003 then
    if cb then
      if cb.halo then cb.halo:SetAlpha(0); cb.halo:Hide() end
      if cb.burst then cb.burst:SetAlpha(0); cb.burst:Hide() end
      if cb.accent then cb.accent:SetAlpha(0); cb.accent:Hide() end
    end
    return
  end
  local breath = 1 + 0.032 * sin(state.clock * spec.breathHz + spec.breathPhase)
  local scale = baseScale * breath
  local counterScale = baseScale * (2 - breath)
  local wA = clamp01(alpha * spec.alphaWeight)

  if cb.halo then
    local hs = spec.haloSz * scale
    cb.halo:SetSize(hs, hs)
    cb.halo:SetVertexColor(r, g, b, 1)
    cb.halo:SetAlpha(clamp01(wA * 0.42))
    cb.halo:Show()
  end
  if cb.burst then
    local bs = spec.burstSz * scale
    cb.burst:SetSize(bs, bs)
    try(cb.burst.SetRotation, cb.burst, state.clock * spec.rotBurst + spec.breathPhase)
    cb.burst:SetVertexColor(r, g, b, 1)
    cb.burst:SetAlpha(clamp01(wA * 0.56))
    cb.burst:Show()
  end
  if cb.accent then
    local accentFile = cKind == "fire" and "JuiceSpellWave" or "JuiceArcaneSigil"
    local accentPath = MEDIA .. accentFile
    if cb.accent._boundPath ~= accentPath then
      cb.accent:SetTexture(accentPath)
      cb.accent._boundPath = accentPath
    end
    local as = spec.accentSz * counterScale
    cb.accent:SetSize(as, as)
    try(cb.accent.SetRotation, cb.accent, state.clock * spec.rotAccent - spec.breathPhase)
    -- Subtle violet-gold highlight on Arcane corners during dual-school procs, molten gold on Fire
    local ar = min(1, r + 0.14)
    local ag = min(1, g + ((cKind == "arcane" and isDualSchool) and 0.26 or 0.10))
    local ab = (cKind == "arcane" and isDualSchool) and max(0.58, b - 0.16) or min(1, b + 0.08)
    cb.accent:SetVertexColor(ar, ag, ab, 1)
    -- Cap JuiceArcaneSigil/accent alpha <= 0.42 to stay softly translucent at every intensity
    cb.accent:SetAlpha(min(0.42, clamp01(wA * 0.44)))
    cb.accent:Show()
  end
end

-- Combat Juice v5 Organic Non-Tiling Edge Framing:
-- Legacy v3/v4 tiling JuiceEdgeFireFlip/JuiceEdgeArcaneFlip strips and old cornerBlooms are permanently retired
-- (kept hidden at 0 alpha). Visual framing uses pure v5 non-tiling JuiceEdgeMist + subtle peripheral JuiceWrathTendril
-- plumes via V5.drawPerimeterVisuals, while state.perim continues feeding HYPER.render (125-LED Odyssey G9 lighting).
local function drawPerimeter(tag, kind, r, g, b, alpha, skind, sr, sg, sb, salpha)
  local cfg = charConfig()
  if not hud or not cfg.vignettes or alpha <= 0.004 then
    hidePerimeter()
    return
  end
  state.activePerimeter = tag

  -- Guarantee legacy tiling edge strips and old corner blooms stay strictly retired (hidden, 0 alpha)
  for _, side in ipairs(EDGE_SIDES) do
    if edgeStrips[side] then edgeStrips[side]:SetAlpha(0); edgeStrips[side]:Hide() end
    if edgeLayer2[side] then edgeLayer2[side]:SetAlpha(0); edgeLayer2[side]:Hide() end
  end
  for _, key in ipairs(CORNER_KEYS) do
    local cb = cornerBlooms[key]
    if cb then
      if cb.halo then cb.halo:SetAlpha(0); cb.halo:Hide() end
      if cb.burst then cb.burst:SetAlpha(0); cb.burst:Hide() end
      if cb.accent then cb.accent:SetAlpha(0); cb.accent:Hide() end
    end
  end

  -- Berserking already renders its bespoke crimson-red & voodoo-green 4-edge mist, plumes & 3D speed lines
  -- in V5.drawBerserkingEffects (skip duplicate visuals here while keeping state.perim intact for HYPER.render!)
  if tag == "berserking" then return end

  if V5.drawPerimeterVisuals then
    V5.drawPerimeterVisuals(tag, kind, r, g, b, alpha, skind, sr, sg, sb, salpha)
  end
end

-- Smooth exponential attack/release envelope + color & texture-kind crossfade for the entire perimeter
local function updatePerimeter(dt, tag, kind, r, g, b, alpha, skind, sr, sg, sb, salpha)
  local cfg = charConfig()
  local p = state.perim
  if not hud or not cfg.vignettes then
    hidePerimeter()
    return
  end

  local wantActive = tag ~= nil and (alpha or 0) > 0.004
  if not wantActive then
    if dt > 0 then
      local rel = 1 - exp(-dt / 0.28)
      p.alpha = p.alpha * (1 - rel)
      p.salpha = p.salpha * (1 - rel)
    end
    if max(p.alpha, p.salpha) <= 0.004 then
      hidePerimeter()
      return
    end
    drawPerimeter(p.tag, p.kind, p.r, p.g, p.b, p.alpha,
      p.isDual and p.skind or nil,
      p.isDual and p.sr or nil, p.isDual and p.sg or nil, p.isDual and p.sb or nil,
      p.isDual and p.salpha or nil)
    return
  end

  local tKind = kind or "arcane"
  local tAlpha = alpha or 0
  local hasDual = sr ~= nil
  local tSAlpha = hasDual and (salpha or tAlpha) or 0
  p.tag = tag

  -- Texture-kind switch ("arcane" <-> "fire") while visibly glowing: dip smoothly down before swapping texture
  if p.alpha > 0.08 and p.kind ~= tKind then
    if dt > 0 then
      local dip = 1 - exp(-dt / 0.09)
      p.alpha = p.alpha * (1 - dip)
      p.salpha = p.salpha * (1 - dip)
    end
    if p.alpha <= 0.08 then
      p.kind = tKind
      p.r, p.g, p.b = r, g, b
      p.isDual = hasDual
      if hasDual then
        p.skind, p.sr, p.sg, p.sb = skind, sr, sg, sb
      else
        p.skind, p.sr, p.sg, p.sb = nil, r, g, b
      end
    end
  else
    if p.alpha <= 0.005 then
      -- Fading up from invisible: snap target color & kind immediately so fresh proc never flashes old color
      p.kind = tKind
      p.r, p.g, p.b = r, g, b
      p.isDual = hasDual
      if hasDual then
        p.skind, p.sr, p.sg, p.sb = skind, sr, sg, sb
      else
        p.skind, p.sr, p.sg, p.sb = nil, r, g, b
      end
    else
      p.kind = tKind
      if dt > 0 then
        local cRate = 1 - exp(-dt / 0.16)
        p.r = lerp(p.r, r, cRate)
        p.g = lerp(p.g, g, cRate)
        p.b = lerp(p.b, b, cRate)
        if hasDual then
          if not p.isDual or p.salpha <= 0.005 then
            p.sr, p.sg, p.sb = sr, sg, sb
          else
            p.sr = lerp(p.sr, sr, cRate)
            p.sg = lerp(p.sg, sg, cRate)
            p.sb = lerp(p.sb, sb, cRate)
          end
          p.skind = skind
          p.isDual = true
        else
          p.isDual = false
          p.skind = nil
          p.sr, p.sg, p.sb = p.r, p.g, p.b
        end
      end
    end
    if dt > 0 then
      local aRate = (tAlpha >= p.alpha) and (1 - exp(-dt / 0.18)) or (1 - exp(-dt / 0.28))
      p.alpha = lerp(p.alpha, tAlpha, aRate)
      local saRate = (tSAlpha >= p.salpha) and (1 - exp(-dt / 0.18)) or (1 - exp(-dt / 0.28))
      p.salpha = lerp(p.salpha, tSAlpha, saRate)
    end
  end

  if max(p.alpha, p.salpha) <= 0.004 then
    state.activePerimeter = tag
    return
  end
  drawPerimeter(p.tag, p.kind, p.r, p.g, p.b, p.alpha,
    p.isDual and p.skind or nil,
    p.isDual and p.sr or nil, p.isDual and p.sg or nil, p.isDual and p.sb or nil,
    p.isDual and p.salpha or nil)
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
    slot = { t = hud:CreateTexture(nil, "ARTWORK"), hasTc = false, rot = 0 }
    texPool.list[texPool.used] = slot
  end
  local t = slot.t
  local isEightArg = type(u0) == "table"
  if file == "SOLID" then
    try(t.SetColorTexture, t, r or 1, g or 1, b or 1, 1)
    slot.file = "SOLID"
    slot.wrap = nil
  else
    local wantWrap = isEightArg and u0.wrap or nil
    if slot.file ~= file or slot.wrap ~= wantWrap then
      if wantWrap then
        if not try(t.SetTexture, t, MEDIA .. file, wantWrap, wantWrap) then
          t:SetTexture(MEDIA .. file)
        end
      else
        t:SetTexture(MEDIA .. file)
      end
      slot.file = file
      slot.wrap = wantWrap
    end
    t:SetVertexColor(r or 1, g or 1, b or 1, 1)
  end
  -- UVs and rotation applied after layout below (WoW DirectX SetRotation/SetTexCoord order)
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
  -- WoW DirectX safety: SetRotation resets/overrides SetTexCoord!
  -- For any sub-UV or 8-arg UV draw (u0 ~= nil), reset prior rotation to 0 FIRST, apply SetTexCoord,
  -- and NEVER call SetRotation afterwards. Only full-texture draws (u0 == nil) call SetRotation(rot).
  if u0 ~= nil then
    if (slot.rot or 0) ~= 0 then
      try(t.SetRotation, t, 0)
      slot.rot = 0
    end
    if isEightArg then
      try(t.SetTexCoord, t, u0[1], u0[2], u0[3], u0[4], u0[5], u0[6], u0[7], u0[8])
    else
      try(t.SetTexCoord, t, u0, u1, v0, v1)
    end
    slot.hasTc = true
  else
    if slot.hasTc then
      try(t.SetTexCoord, t, 0, 1, 0, 1)
      slot.hasTc = false
    end
    local rVal = rot or 0
    if rVal ~= (slot.rot or 0) then
      try(t.SetRotation, t, rVal)
      slot.rot = rVal
    end
  end
  t:Show()
  return t
end

-- Crisp borderless drop-shadowed 0.0 countdown numeral ONLY (zero backing boxes, zero words!)
local function drawCountdown(rem, x, y, size, r, g, b, alpha, fontPath, flags)
  if not hud or charConfig().timers ~= "low" then return nil end
  if not rem or rem <= 0 or (alpha or 1) <= 0.004 then return nil end
  local text = format("%.1f", max(0.1, rem))
  local a = (alpha or 1) > 1 and 1 or (alpha or 1)
  local useFont = fontPath or FONT
  local useFlags = flags or "OUTLINE"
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
  if slot.size ~= size or slot.fontPath ~= useFont or slot.flags ~= useFlags then
    if not try(fs.SetFont, fs, useFont, size, useFlags) then
      if not try(fs.SetFont, fs, FONT, size, useFlags) then
        try(fs.SetFontObject, fs, NumberFontNormal)
      end
    end
    slot.size = size
    slot.fontPath = useFont
    slot.flags = useFlags
  end
  if slot.text ~= text then
    fs:SetText(text)
    slot.text = text
  end
  fs:ClearAllPoints()
  fs:SetPoint("CENTER", hud, "CENTER", x, y)
  if slot.justifyH ~= "CENTER" then
    try(fs.SetJustifyH, fs, "CENTER")
    slot.justifyH = "CENTER"
  end
  fs:SetTextColor(r or 1, g or 0.95, b or 0.80, 1)
  fs:SetAlpha(a)
  fs:Show()
  return fs
end

-- Shared aligned label helper (reuses wordPool for Rogue #.# and xN timers; respects timers == "low")
function CJ.drawLabel(text, x, y, size, r, g, b, alpha, fontPath, flags, anchorPoint)
  if not hud or charConfig().timers ~= "low" then return nil end
  if not text or text == "" or (alpha or 1) <= 0.004 then return nil end
  local a = (alpha or 1) > 1 and 1 or (alpha or 1)
  local useFont = fontPath or V5.JUICY_FONT or FONT
  local useFlags = flags or "THICKOUTLINE"
  local pt = anchorPoint or "CENTER"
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
  if slot.size ~= size or slot.fontPath ~= useFont or slot.flags ~= useFlags then
    if not try(fs.SetFont, fs, useFont, size, useFlags) then
      if not try(fs.SetFont, fs, FONT, size, useFlags) then
        try(fs.SetFontObject, fs, NumberFontNormal)
      end
    end
    slot.size = size
    slot.fontPath = useFont
    slot.flags = useFlags
  end
  if slot.text ~= text then
    fs:SetText(text)
    slot.text = text
  end
  fs:ClearAllPoints()
  fs:SetPoint(pt, hud, "CENTER", x, y)
  local jh = (pt == "LEFT" or pt == "RIGHT") and pt or "CENTER"
  if slot.justifyH ~= jh then
    try(fs.SetJustifyH, fs, jh)
    slot.justifyH = jh
  end
  fs:SetTextColor(r or 1, g or 0.95, b or 0.80, 1)
  fs:SetAlpha(a)
  fs:Show()
  return fs
end

-- Sculpted antique-bronze fluid horizontal conduit (JuiceConduitFrame.tga + UV-scrolled JuicePlasmaFlow.tga + tip spark)
local function drawHorizontalConduit(x, y, frameW, frameH, frac, r, g, b, alpha, scrollSpeed, queueFrac, queueReady, m, frameTex)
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
  drawSprite(frameTex or "JuiceConduitFrame", 32, x, y, frameW, frameH, alpha, 0, 1.0, 0.98, 0.95, "BLEND")
end

-- Measured normalized socket coordinates inside JuiceArcaneCrescent.tga & JuiceFireCrescent.tga (256x512, WoW +Y up)
local ARCANE_SOCKETS = {
  { dx = -0.055, dy = -0.242 }, -- AB 1 (bottom crystal)
  { dx = -0.162, dy = -0.075 }, -- AB 2 (lower-mid crystal)
  { dx = -0.153, dy =  0.101 }, -- AB 3 (upper-mid crystal)
  { dx = -0.061, dy =  0.250 }, -- AB 4 (top crystal)
}

local FIRE_SOCKETS = {
  { dx =  0.128, dy = -0.231 }, -- HU 1 (lower ember)
  { dx =  0.227, dy = -0.027 }, -- HU 2 (mid ember)
  { dx =  0.141, dy =  0.172 }, -- HU 3 (upper ember)
}
local FIRE_CROWN = { dx = -0.038, dy = 0.306 } -- Top solar-flare crown

local function socketPos(cx, cy, w, h, node)
  return cx + node.dx * w, cy + node.dy * h
end

-- ------------------------------------------------------------------ Combat Juice v5 Helpers & Renderers --
V5.sqrt = math.sqrt
V5.atan2 = math.atan2 or math.atan

function V5.smoothstep(e0, e1, x)
  if abs(e1 - e0) < 1e-6 then return x >= e1 and 1 or 0 end
  local t = clamp01((x - e0) / (e1 - e0))
  return t * t * (3 - 2 * t)
end

function V5.flashScalePop(age)
  if not age or age < 0 or age >= 0.34 then return 1.0 end
  if age < 0.10 then
    local u = age / 0.10
    return 0.25 + (1.42 - 0.25) * (1 - (1 - u) ^ 2.4)
  elseif age < 0.26 then
    local u = (age - 0.10) / 0.16
    local ease = u * u * (3 - 2 * u)
    return 1.42 + (0.96 - 1.42) * ease
  end
  local u = (age - 0.26) / 0.08
  local ease = u * u * (3 - 2 * u)
  return 0.96 + (1.00 - 0.96) * ease
end

function V5.computeSoftFlashEnv(age, dur, decayTau)
  if not age or age < 0 or age >= dur then return 0 end
  if age <= 0.05 then return V5.smoothstep(0, 0.05, age) end
  local tail = exp(-(age - 0.05) / max(decayTau or 0.14, 0.001))
  local endFade = 1 - V5.smoothstep(dur * 0.72, dur, age)
  return clamp01(tail * endFade)
end

function V5.flipbookUV(cols, rows, idx, flipX)
  local total = cols * rows
  local f = floor(idx) % total
  local col = f % cols
  local row = floor(f / cols)
  local u0 = col / cols + 0.002
  local u1 = (col + 1) / cols - 0.002
  local v0 = row / rows + 0.002
  local v1 = (row + 1) / rows - 0.002
  if flipX then return u1, u0, v0, v1 end
  return u0, u1, v0, v1
end

function V5.rayToEdge(halfW, halfH, ox, oy, ct, st)
  local rx = ((ct >= 0 and (halfW - ox)) or (halfW + ox)) / max(abs(ct), 1e-4)
  local ry = ((st >= 0 and (halfH - oy)) or (halfH + oy)) / max(abs(st), 1e-4)
  return min(rx, ry)
end

function V5.centerClearAlpha(dx, dy, sw, sh)
  local nxIn = dx / max(1, sw * 0.265)
  local nyIn = dy / max(1, sh * 0.338)
  local dIn = V5.sqrt(nxIn * nxIn + nyIn * nyIn)
  if dIn <= 1.0 then return 0 end
  local nxOut = dx / max(1, sw * 0.485)
  local nyOut = dy / max(1, sh * 0.500)
  local dOut = V5.sqrt(nxOut * nxOut + nyOut * nyOut)
  if dOut >= 1.0 then return 1 end
  local t = clamp01((dIn - 1.0) / max(dIn - dOut, 1e-5))
  local ss = t * t * (3 - 2 * t)
  return ss ^ 1.65
end

-- Exact aspect-preserving rotated standalone sprite (rot = 0, tight AABB + 8-arg SetTexCoord).
-- Safe for non-square textures like JuiceWrathTendril & JuiceMbWisps at any angle 0..2pi (zero WoW SetRotation distortion!).
function V5.drawRotatedSprite(file, depth, x, y, w, h, alpha, rot, r, g, b, blend, flipX)
  local ang = rot or 0
  if abs(ang) < 1e-4 then
    if flipX then
      return drawSprite(file, depth, x, y, w, h, alpha, 0, r, g, b, blend, 1, 0, 0, 1)
    end
    return drawSprite(file, depth, x, y, w, h, alpha, 0, r, g, b, blend)
  end
  local aw, ah = abs(w), abs(h)
  if aw < 0.5 or ah < 0.5 then return nil end
  local c, s = cos(ang), sin(ang)
  local boxW = abs(aw * c) + abs(ah * s)
  local boxH = abs(aw * s) + abs(ah * c)
  local hw, hh = boxW * 0.5, boxH * 0.5
  local invW = (flipX and -1 or 1) / aw
  local invH = 1 / ah
  local tc = V5._tc8
  tc[1] = 0.5 + (-hw * c + hh * s) * invW
  tc[2] = 0.5 - ( hw * s + hh * c) * invH
  tc[3] = 0.5 + (-hw * c - hh * s) * invW
  tc[4] = 0.5 - ( hw * s - hh * c) * invH
  tc[5] = 0.5 + ( hw * c + hh * s) * invW
  tc[6] = 0.5 - (-hw * s + hh * c) * invH
  tc[7] = 0.5 + ( hw * c - hh * s) * invW
  tc[8] = 0.5 - (-hw * s - hh * c) * invH
  tc.wrap = (blend == "BLEND") and "CLAMPTOBLACK" or "CLAMPTOBLACKADDITIVE"
  return drawSprite(file, depth, x, y, boxW, boxH, alpha, 0, r, g, b, blend, tc)
end

function V5.drawMote(moteKey, depth, x, y, w, h, alpha, rot, r, g, b, blend)
  local aw, ah = abs(w), abs(h)
  -- Elongated directional streaks (Wrath 3D comets & Berserking 3D forward speed lines):
  -- render standalone JuiceWrathTendril with aspect-preserving 8-arg rotated UVs (zero atlas bleed, zero distortion!)
  if aw > ah * 1.25 then
    return V5.drawRotatedSprite("JuiceWrathTendril", depth, x, y, aw, max(4, ah * 1.15), alpha, rot, r, g, b, blend or "ADD")
  end
  -- Symmetric/round motes inside 2x2 JuiceEmberMotes atlas:
  -- NEVER pass non-zero SetRotation on a sub-UV! Compute rotated 8-arg SetTexCoord strictly inside [u0, u1] x [v0, v1].
  local uv = V5.MOTE_UV[moteKey] or V5.MOTE_UV.spark
  local uc = (uv[1] + uv[2]) * 0.5
  local vc = (uv[3] + uv[4]) * 0.5
  local ru = (uv[2] - uv[1]) * 0.5 * V5.INV_SQRT2
  local rv = (uv[4] - uv[3]) * 0.5 * V5.INV_SQRT2
  local ang = rot or 0
  local c, s = cos(ang), sin(ang)
  local tc = V5._tc8
  tc[1] = max(uv[1], min(uv[2], uc + (-c + s) * ru))
  tc[2] = max(uv[3], min(uv[4], vc + (-s - c) * rv))
  tc[3] = max(uv[1], min(uv[2], uc + (-c - s) * ru))
  tc[4] = max(uv[3], min(uv[4], vc + (-s + c) * rv))
  tc[5] = max(uv[1], min(uv[2], uc + ( c + s) * ru))
  tc[6] = max(uv[3], min(uv[4], vc + ( s - c) * rv))
  tc[7] = max(uv[1], min(uv[2], uc + ( c - s) * ru))
  tc[8] = max(uv[3], min(uv[4], vc + ( s + c) * rv))
  tc.wrap = nil
  return drawSprite("JuiceEmberMotes", depth, x, y, aw, ah, alpha, 0, r, g, b, blend or "ADD", tc)
end

function V5.updateAbWarnState()
  if state.abStacks > 0 and state.abRemaining > 0 then
    local rem = state.abRemaining
    state.abLowWarn = rem <= 8.0
    state.abLowFrac = state.abLowWarn and clamp01((8.0 - rem) / 8.0) or 0
    state.abDrainFillFactor = state.abLowWarn and lerp(1.0, 0.36, state.abLowFrac ^ 1.35) or 1.0
    state.abUrgent = rem < 2.5
    if rem <= 3.0 then
      state.abTimerState = "urgent"
    elseif rem <= 8.0 then
      state.abTimerState = "warn"
    else
      state.abTimerState = "calm"
    end
  else
    state.abLowWarn = false
    state.abLowFrac = 0
    state.abDrainFillFactor = 1.0
    state.abWarnHaloAlpha = 0
    state.abUrgent = false
    state.abTimerState = "calm"
    state.abTimerScale = 1.0
  end
end

-- Renders a living curved wing (dormant silhouette + vertically-cropped lit wing + C1-crossfaded 4x2 flow flipbook)
function V5.drawLivingWing(wingFile, flowFile, cx, cy, w, h, fillFrac, intensity, va, flowPhase, cr, cg, cb, dr, dg, db, m)
  local dormA = (0.18 + 0.10 * min(intensity, 1.0)) * va
  drawSprite(wingFile, 22, cx, cy, w, h, dormA, 0, dr, dg, db, "BLEND")

  local ff = clamp01(fillFrac)
  if ff <= 0.005 or va <= 0.004 then return end

  local cropH = max(4, h * ff)
  local cropY = cy - (h - cropH) * 0.5
  local v0 = 1.0 - ff
  local litA = min(0.96, (0.34 + 0.54 * min(intensity, 1.15))) * va
  drawSprite(wingFile, 24, cx, cropY, w, cropH, litA, 0, cr, cg, cb, "BLEND", 0, 1, v0, 1)

  -- Smooth C1-crossfaded 4x2 (8-frame) animated wing flow overlaid strictly inside the active fill height
  local fIdx0 = floor(flowPhase) % 8
  local fIdx1 = (fIdx0 + 1) % 8
  local fFrac = flowPhase - floor(flowPhase)
  local flowGain = min(0.86, (0.20 + 0.52 * (min(intensity, 1.30) ^ 1.35))) * va * m
  for pass = 0, 1 do
    local idx = pass == 0 and fIdx0 or fIdx1
    local wA = flowGain * (pass == 0 and (1 - fFrac) or fFrac)
    if wA > 0.005 then
      local u0, u1, cv0, cv1 = V5.flipbookUV(4, 2, idx, false)
      local cropCv0 = lerp(cv1, cv0, ff)
      drawSprite(flowFile, 25 + pass, cx, cropY, w, cropH, wA, 0, min(1, cr + 0.12), min(1, cg + 0.14), min(1, cb + 0.12), "ADD", u0, u1, cropCv0, cv1)
    end
  end

  local addA = min(0.72, (0.14 + 0.40 * (min(intensity, 1.25) ^ 1.4))) * va * m
  drawSprite(wingFile, 27, cx, cropY, w * 1.02, cropH * 1.01, addA, 0, min(1, cr + 0.16), min(1, cg + 0.16), min(1, cb + 0.14), "ADD", 0, 1, v0, 1)

  -- Soft glowing meniscus at partial fill waterline so cropped wings read as organic rising energy (not a hard horizontal slice!)
  if ff > 0.02 and ff < 0.98 then
    local waterY = cropY + cropH * 0.5
    local sf = sin(ff * pi)
    local curveDx = (wingFile == "JuiceArcaneWing") and ((0.34 - 0.46 * sf) * w) or ((-0.54 + 0.78 * sf) * w)
    local menW = w * (0.42 + 0.12 * sf)
    local menH = max(14, h * 0.085)
    local menA = min(0.32, (0.14 + 0.18 * min(intensity, 1.15))) * va * m
    drawSprite("FavorGlow", 27, cx + curveDx, waterY, menW * 1.35, max(24, h * 0.14), min(0.46, menA * 1.30), 0,
      min(1, cr + 0.14), min(1, cg + 0.14), min(1, cb + 0.10), "ADD")
    drawSprite("JuiceClearcastHalo", 28, cx + curveDx, waterY, menW, menH, menA, 0,
      min(1, cr + 0.18), min(1, cg + 0.18), min(1, cb + 0.14), "ADD")
  end
end

-- Juicy CharItemHeavy.ttf #.# Arcane Charge timer (always visible while abStacks > 0 unless timers == "off")
function V5.drawArcaneChargeTimer(x, y, baseSize, m)
  if state.abStacks <= 0 or state.abRemaining <= 0 then return nil end
  if charConfig().timers == "off" then return nil end
  local rem = state.abRemaining
  local tr, tg, tb, ta, scale, haloA, hr, hg, hb
  if rem <= 3.0 then
    -- Urgent dropping soon: vivid coral-rose + brisk ~2.4 Hz pulse
    local p = 0.5 + 0.5 * sin(state.clock * 2 * pi * 2.4)
    tr, tg, tb = 1.00, 0.38, 0.50
    ta = 0.94 + 0.06 * p
    scale = 1.00 + 0.10 * p
    haloA = (0.28 + 0.18 * p) * m
    hr, hg, hb = 1.00, 0.36, 0.44
  elseif rem <= 8.0 then
    -- < 8.0s "don't overstack" warning window: warm amber-gold + soft ~1.1 Hz breathing glow halo
    local blendIn = V5.smoothstep(8.0, 7.2, rem)
    local p = 0.5 + 0.5 * sin(state.clock * 2 * pi * 1.1)
    tr = lerp(0.92, 1.00, blendIn)
    tg = lerp(0.87, 0.78, blendIn)
    tb = lerp(1.00, 0.34, blendIn)
    ta = lerp(0.84, 0.92 + 0.04 * p, blendIn)
    scale = 1.00 + 0.07 * p * blendIn
    haloA = (0.22 + 0.16 * p) * blendIn * m
    hr, hg, hb = 1.00, 0.72, 0.28
  else
    -- > 8.0s safe / calm: non-distracting translucent pearl-lavender
    tr, tg, tb = 0.92, 0.87, 1.00
    ta = 0.78
    scale = 1.00
    haloA = 0
  end
  state.abTimerScale = scale
  if haloA and haloA > 0.01 then
    local hs = baseSize * (3.8 + 0.5 * (scale - 1.0) * 10)
    drawSprite("JuiceClearcastHalo", 34, x, y, hs, hs * 0.62, min(0.55, haloA), 0, hr, hg, hb, "ADD")
  end
  local drawSize = floor((baseSize * scale) * 2 + 0.5) * 0.5
  return drawCountdown(rem, x, y, drawSize, tr, tg, tb, ta, V5.JUICY_FONT, "THICKOUTLINE")
end

-- Organic Left Arcane Living Wing & 4 Tiered Smooth Orbs (v5 R4-R6 + <8.0s Overstack Warning!)
local function drawOrganicArcaneCrescent(cx, cy, stacks, castingAb, castProg, urgentPulse, manaHeat, heatPulse, pressT, pressDur, m, visAlpha)
  local va = clamp01(visAlpha or 1)
  if va <= 0.004 then
    state.abWarnHaloAlpha = 0
    return
  end
  local rx = cx + 165
  local ry = cy - 4
  local wx, wy = rx - 162, ry + 2
  local ww, wh = 130, 272
  local lvl = max(0, min(4, stacks))
  local abInt = V5.ARCANE_INTENSITY[lvl] or 0.12
  local baseFill = V5.ARCANE_FILL_FRAC[lvl] or 0
  if castingAb and lvl == 0 then baseFill = max(baseFill, 0.22 * clamp01(castProg)) end
  local effFill = baseFill * (state.abDrainFillFactor or 1.0)

  local pressU = (pressT > 0 and pressDur > 0) and (1 - clamp01(pressT / pressDur)) or nil
  local pressGlow = pressU and sin(pressU * pi) or 0
  local breath = 1 + 0.014 * sin(state.clock * 3.2) + 0.028 * pressGlow

  local cr = manaHeat and lerp(0.92, 1.00, heatPulse) or lerp(0.76, 0.98, lvl / 4)
  local cg = manaHeat and lerp(0.38, 0.68, heatPulse) or lerp(0.46, 0.80, lvl / 4)
  local cb = manaHeat and lerp(1.00, 0.36, heatPulse) or 1.00

  V5.drawLivingWing("JuiceArcaneWing", "JuiceWingArcaneFlow", wx, wy, ww * breath, wh * breath,
    effFill, abInt + 0.28 * pressGlow, va * urgentPulse, state.abWingPhase, cr, cg, cb, 0.42, 0.30, 0.58, m)

  -- < 8.0s overstack warning: warm amber-dusk caution shimmer rim around the Arcane wing & active orb rims!
  local warnHaloA = 0
  if state.abLowWarn then
    local hz = state.abRemaining <= 3.0 and 2.4 or 1.1
    local wp = 0.5 + 0.5 * sin(state.clock * 2 * pi * hz)
    local lowBoost = 0.18 + 0.12 * state.abLowFrac + 0.08 * wp
    warnHaloA = clamp01(min(0.38, lowBoost)) * va
    local wr, wg, wb = 1.00, state.abRemaining <= 3.0 and 0.54 or 0.72, 0.28
    drawSprite("JuiceClearcastHalo", 28, wx - 4, wy, ww * 1.48, wh * 0.96, warnHaloA, 0, wr, wg, wb, "ADD")
  end
  state.abWarnHaloAlpha = warnHaloA

  -- Rising smooth arcane wisps along the filled wing height
  if effFill > 0.04 then
    for k = 1, 6 do
      local ph = (state.clock * 0.55 + k / 6) % 1
      local uB = 0.04 + ph * max(0.20, effFill * 0.96)
      local my = (wy - wh * 0.5) + uB * wh
      local mx = wx - sin(uB * pi) * 24 + sin(state.clock * 4.2 + k * 2.1) * 7
      local ma = sin(ph * pi) * min(0.85, 0.16 + 0.52 * abInt) * va
      local msz = (8 + (k % 3) * 2.5) * m
      V5.drawMote("wisp", 29, mx, my, msz, msz, ma, state.clock * 0.7 + k, 0.94, 0.72, 1.00, "ADD")
    end
  end

  -- 4 tiered smooth Arcane orbs (4x4 JuiceArcaneFlipbook + JuiceArcaneOrb + JuiceArcaneCore, ZERO chunky + cross stars!)
  for n = 1, 4 do
    local node = V5.ARCANE_ORBS[n]
    local ox, oy = rx + node.x, ry + node.y
    local tierSc = V5.ARCANE_ORB_SCALE[n]
    local ringSz = 56 * tierSc
    local orbSzBase = 76 * tierSc
    local ovis = clamp01(state.abOrbVis[n] or (n <= stacks and 1 or 0)) * va
    local isTopLit = n == stacks and stacks > 0
    if isTopLit and pressGlow > 0.01 then
      ox = ox - pressGlow * 3.0 * m
      oy = oy + pressGlow * 1.2 * m
    end

    local dormVis = (1 - ovis) * va
    if dormVis > 0.005 then
      drawSprite("JuiceDormantRing", 26, ox, oy, ringSz, ringSz, (0.18 + 0.06 * min(1, lvl / 2)) * dormVis,
        state.clock * 0.11 + n * 0.78, 0.56, 0.30, 0.90, "BLEND")
    end

    if ovis > 0.005 then
      local age = state.abGainAge[n] or 99
      local pop = V5.flashScalePop(age)
      local dissolveSc = 0.86 + 0.14 * ovis
      local sz = orbSzBase * pop * dissolveSc
      local flick = (0.94 + 0.06 * sin(state.clock * 9.5 + n * 2.3)) * urgentPulse

      -- Warm amber-dusk caution rim on active orbs when < 8.0s remaining
      if warnHaloA > 0.01 then
        drawSprite("JuiceClearcastHalo", 28, ox, oy, sz * 1.50, sz * 1.24, warnHaloA * 0.88 * ovis, 0,
          1.00, state.abRemaining <= 3.0 and 0.52 or 0.72, 0.28, "ADD")
      end

      -- Smooth 4x4 Arcane flipbook (BLEND + ADD bloom)
      local fbU0, fbU1, fbV0, fbV1 = V5.flipbookUV(4, 4, state.abFbPhase + n * 3.7, (n % 2 == 0))
      drawSprite("JuiceArcaneFlipbook", 29, ox, oy, sz * 1.14, sz * 1.14, min(0.96, 0.52 + 0.40 * abInt) * ovis, 0, cr, cg, cb, "BLEND", fbU0, fbU1, fbV0, fbV1)
      drawSprite("JuiceArcaneFlipbook", 30, ox, oy, sz * 1.18, sz * 1.18, min(0.84, 0.10 + 0.44 * abInt) * flick * ovis * m, 0, min(1, cr + 0.12), min(1, cg + 0.14), 1.0, "ADD", fbU0, fbU1, fbV0, fbV1)

      -- Smooth counter-rotating outer etched Arcane orb ring + smooth inner Arcane core
      local ringRot = state.clock * (n % 2 == 1 and -0.45 or 0.45) + n * 0.7
      drawSprite("JuiceArcaneOrb", 31, ox, oy, sz * 1.02, sz * 1.02, min(0.92, 0.36 + 0.44 * abInt) * ovis, ringRot, cr, cg, cb, "BLEND")
      drawSprite("JuiceArcaneCore", 32, ox, oy, sz * 0.84, sz * 0.84, min(0.98, 0.66 + 0.28 * abInt) * ovis, -ringRot * 0.55, cr, cg, cb, "BLEND")
      drawSprite("JuiceArcaneCore", 33, ox, oy, sz * (0.58 + 0.14 * (lvl / 4)), sz * (0.58 + 0.14 * (lvl / 4)),
        min(0.92, (0.24 + 0.52 * (lvl / 4))) * flick * ovis * m, ringRot * 0.4, 1.0, 0.90, 1.0, "ADD")

      -- Orbiting smooth sparks/wisps (JuiceEmberMotes, escalating with stacks)
      local spCnt = lvl >= 4 and 4 or (lvl >= 2 and 2 or 1)
      for k = 1, spCnt do
        local ang = state.clock * (2.4 * (k % 2 == 0 and -0.85 or 1.0)) + (k / spCnt) * 2 * pi + n * 1.1
        local rad = sz * (0.34 + 0.12 * ((k * 3) % 4) / 3)
        local sx = ox + cos(ang) * rad
        local sy = oy + sin(ang) * rad
        local ssz = (6.5 + (k % 2) * 2.4) * (0.70 + 0.30 * tierSc) * m
        V5.drawMote(k % 2 == 0 and "wisp" or "spark", 34, sx, sy, ssz, ssz, 0.68 * ovis, ang, 0.98, 0.80, 1.00, "ADD")
      end

      -- Crisp pop flash on stack gain
      if age >= 0 and age < 0.36 then
        local uG = age / 0.36
        local bsz = orbSzBase * (0.70 + 1.25 * (1 - (1 - uG) ^ 2.4))
        drawSprite("JuicePomSupernova", 35, ox, oy, bsz, bsz, ((1 - uG) ^ 1.25) * 0.82 * ovis, uG * 0.6 + n, 0.86, 0.54, 1.00, "ADD")
      end
    end
  end

  -- Responsive violet plasma pulse surging upward along the wing on Arcane Blast press
  if pressU then
    local topIdx = max(1, min(4, stacks > 0 and stacks or 1))
    local segPos = 1 + (topIdx - 1) * outCubic(pressU)
    local i0 = max(1, min(4, floor(segPos)))
    local i1 = max(1, min(4, i0 + 1))
    local f = segPos - i0
    local n0, n1 = V5.ARCANE_ORBS[i0], V5.ARCANE_ORBS[i1]
    local px, py = rx + lerp(n0.x, n1.x, f), ry + lerp(n0.y, n1.y, f)
    local pa = (1 - pressU) * 0.88 * va
    drawSprite("JuiceArcaneCore", 35, px, py, (34 + 22 * pressU) * m, (34 + 22 * pressU) * m, pa * 0.78, state.clock * 4.0, 0.90, 0.58, 1.0, "ADD")
    V5.drawMote("spark", 36, px, py, 20 * m, 20 * m, pa, -state.clock * 5.0, 1.0, 0.94, 1.0, "ADD")
  end

  -- Mid-cast live glowing filament climbing organically toward the next Arcane orb
  if castingAb then
    local fromIdx = max(1, min(4, stacks > 0 and stacks or 1))
    local toIdx = min(4, stacks + 1)
    local n0, n1 = V5.ARCANE_ORBS[fromIdx], V5.ARCANE_ORBS[toIdx]
    local x0, y0 = rx + n0.x, ry + n0.y
    local x1, y1 = rx + n1.x, ry + n1.y
    if fromIdx == toIdx then y0 = y0 - 24 end
    local prog = clamp01(castProg)
    for s = 0, 3 do
      local tp = clamp01(prog - s * 0.08)
      local fx = lerp(x0, x1, tp) - sin(tp * pi) * 5
      local fy = lerp(y0, y1, tp)
      local fa = (1 - s * 0.24) * (0.55 + 0.42 * prog) * va
      local sz = (s == 0 and 20 or (14 - s * 2)) * m
      drawSprite("JuiceClearcastHalo", 33, fx, fy, sz * 1.9, sz * 1.4, fa * 0.62, 0, 0.86, 0.54, 1.0, "ADD")
      V5.drawMote("spark", 35, fx, fy, sz, sz, fa, state.clock * 4.2 + s, 1.0, 0.92, 1.0, "ADD")
    end
  end
end

-- Organic Right Fire Living Wing & Clean 3 Flaming Orbs (v5 R4-R6, ZERO retired Pyro rock/crown!)
local function drawOrganicFireCrescent(cx, cy, stacks, ready, pressT, pressDur, m, visAlpha)
  local va = clamp01(visAlpha or 1)
  if va <= 0.004 then return end
  local rx = cx - 165
  local ry = cy - 4
  local wx, wy = rx + 162, ry + 2
  local ww, wh = 136, 276
  local lvl = max(0, min(3, stacks))
  local huInt = V5.FIRE_INTENSITY[lvl] or 0.12
  local fillFrac = V5.FIRE_FILL_FRAC[lvl] or 0
  if lvl == 0 and pressT > 0 then fillFrac = 0.22 end

  local pressU = (pressT > 0 and pressDur > 0) and (1 - clamp01(pressT / pressDur)) or nil
  local pressGlow = pressU and sin(pressU * pi) or 0
  local readyPulse = ready and (0.90 + 0.10 * sin(state.clock * 6.4)) or 1.0
  local breath = 1 + 0.016 * sin(state.clock * 4.0 + 1.1) + 0.032 * pressGlow

  local hr = 1.00
  local hg = ready and 0.90 or (lvl == 2 and 0.72 or 0.56)
  local hb = ready and 0.38 or 0.18

  V5.drawLivingWing("JuiceFireWing", "JuiceWingFireFlow", wx, wy, ww * breath, wh * breath,
    fillFrac, huInt + 0.30 * pressGlow, va * readyPulse, state.huWingPhase, hr, hg, hb, 0.48, 0.24, 0.18, m)

  -- Rising fiery ember motes along the Fire wing
  if fillFrac > 0.04 then
    for k = 1, 7 do
      local ph = (state.clock * 0.64 + k / 7) % 1
      local uB = 0.04 + ph * max(0.24, fillFrac * 0.98)
      local my = (wy - wh * 0.5) + uB * wh
      local mx = wx + sin(uB * pi) * 26 + sin(state.clock * 5.0 + k * 2.1) * 8
      local ma = sin(ph * pi) * min(0.90, 0.18 + 0.58 * huInt) * va
      local msz = (8.5 + (k % 3) * 2.6) * m
      local isHot = ready and (k % 2 == 0)
      V5.drawMote(k % 2 == 0 and "spark" or "coal", 29, mx, my, msz, msz, ma, k * 0.7 + state.clock,
        1.0, isHot and 0.94 or 0.52, isHot and 0.56 or 0.10, "ADD")
    end
  end

  -- Clean 3 blazing Fire orbs (4x4 JuiceFireFlipbook + JuiceFireCore + rising JuiceEmberMotes, ZERO floating Pyro rock!)
  for n = 1, 3 do
    local node = V5.FIRE_ORBS[n]
    local ox, oy = rx + node.x, ry + node.y
    local tierSc = V5.FIRE_ORB_SCALE[n]
    local ringSz = 58 * tierSc
    local orbSzBase = 82 * tierSc
    local ovis = clamp01(state.huOrbVis[n] or (n <= stacks and 1 or 0)) * va
    local isTopLit = n == stacks and stacks > 0
    if isTopLit and pressGlow > 0.01 then
      ox = ox + pressGlow * 3.2 * m
      oy = oy + pressGlow * 1.4 * m
    end

    local dormVis = (1 - ovis) * va
    if dormVis > 0.005 then
      drawSprite("JuiceDormantRing", 26, ox, oy, ringSz, ringSz, (0.18 + 0.06 * min(1, lvl / 2)) * dormVis,
        -state.clock * 0.11 + n * 1.05, 0.78, 0.28, 0.10, "BLEND")
    end

    if ovis > 0.005 then
      local age = state.huGainAge[n] or 99
      local pop = V5.flashScalePop(age)
      local dissolveSc = 0.86 + 0.14 * ovis
      local sz = orbSzBase * pop * dissolveSc
      local flick = (0.90 + 0.10 * sin(state.clock * 14.0 + n * 2.3)) * readyPulse

      -- Rising 4x4 Fire flipbook flame body (BLEND + ADD bloom)
      local fbW = sz * (1.20 + 0.14 * min(huInt, 1.25))
      local fbH = sz * (1.36 + 0.20 * min(huInt, 1.25))
      local fbY = oy + 0.14 * fbH
      local fbU0, fbU1, fbV0, fbV1 = V5.flipbookUV(4, 4, state.huFbPhase + n * 4.3, (n % 2 == 0))
      drawSprite("JuiceFireFlipbook", 29, ox, fbY, fbW, fbH, min(0.98, 0.56 + 0.38 * huInt) * ovis, 0, hr, hg, hb, "BLEND", fbU0, fbU1, fbV0, fbV1)
      drawSprite("JuiceFireFlipbook", 30, ox, fbY, fbW * 1.04, fbH * 1.04, min(0.84, 0.10 + 0.46 * huInt) * flick * ovis * m, 0, 1.0, min(1, hg + 0.12), min(1, hb + 0.14), "ADD", fbU0, fbU1, fbV0, fbV1)

      -- Blazing Fire orb core
      drawSprite("JuiceFireCore", 32, ox, oy, sz * 0.84, sz * 0.84, min(0.98, 0.68 + 0.28 * huInt) * ovis, 0, hr, hg, hb, "BLEND")
      drawSprite("JuiceFireCore", 33, ox, oy, sz * (0.56 + 0.18 * (lvl / 3)), sz * (0.56 + 0.18 * (lvl / 3)),
        min(0.96, (0.24 + 0.56 * (lvl / 3))) * flick * ovis * m, 0, 1.0, ready and 0.96 or 0.78, ready and 0.74 or 0.26, "ADD")

      -- Rising ember motes from each active flaming orb
      local spCnt = ready and 4 or (lvl >= 2 and 2 or 1)
      for k = 1, spCnt do
        local ph = (state.clock * 0.75 + n * 0.37 + k / spCnt) % 1
        local ex = ox + sin(state.clock * 4.2 + k * 2.3 + n) * (10 + 6 * ph) * tierSc
        local ey = oy + 8 * tierSc + ph * (34 + 22 * huInt)
        local esz = (7.5 + (k % 2) * 2.8) * (1 - 0.25 * ph) * m
        V5.drawMote(k % 2 == 0 and "spark" or "coal", 34, ex, ey, esz, esz, sin(ph * pi) * 0.76 * ovis, k * 0.7 + state.clock,
          1.0, (ph < 0.45 and ready) and 0.95 or 0.54, (ph < 0.45 and ready) and 0.58 or 0.10, "ADD")
      end

      -- Ignition pop burst on Heating Up stack gain
      if age >= 0 and age < 0.36 then
        local uG = age / 0.36
        local bsz = orbSzBase * (0.72 + 1.20 * (1 - (1 - uG) ^ 2.2))
        drawSprite("JuiceFireIgniteBurst", 35, ox, oy, bsz, bsz, ((1 - uG) ^ 1.2) * 0.90 * ovis, -uG * 0.7 + n, 1.0, 0.84, 0.34, "ADD")
      end
    end
  end

  -- Responsive molten ember whip streaking upward along the Fire wing on Fire press
  if pressU then
    local segPos = 1 + 2.0 * outCubic(pressU)
    local i0 = max(1, min(3, floor(segPos)))
    local i1 = min(3, i0 + 1)
    local f = segPos - i0
    local n0, n1 = V5.FIRE_ORBS[i0], V5.FIRE_ORBS[i1]
    local px, py = rx + lerp(n0.x, n1.x, f), ry + lerp(n0.y, n1.y, f)
    local pa = (1 - pressU) * 0.92 * va
    drawSprite("JuiceFireIgniteBurst", 35, px, py, (38 + 26 * pressU) * m, (38 + 26 * pressU) * m, pa * 0.82, -state.clock * 4.5, 1.0, 0.72, 0.20, "ADD")
    V5.drawMote("spark", 36, px, py, 22 * m, 22 * m, pa, state.clock * 5.8, 1.0, 0.95, 0.68, "ADD")
  end
end

-- Organic Screen-Edge & Side-Art Motion Overhaul (zero new top-level locals):
-- Weighted asymmetric 18-plume JuiceEdgePlume + scalloped JuiceEdgeMist constellation,
-- multi-depth corner curling eddies, and sinuous curved JuiceWrathTendril flows.
V5.ORGANIC_PLUMES = {
  -- 8 weighted asymmetric corner plumes (2 counter-rotating depths per corner, never symmetric!)
  -- { edge, nx, ny, kind, sx, sy, baseRot, rotSpd, rotAmp, breathHz, phase, dx, dy, weight, cBias }
  -- kind = "plume" (512x512 square JuiceEdgePlume) or "mist" (1024x512 scalloped JuiceEdgeMist)
  { edge="left",   side2="top",    nx=-0.462, ny= 0.448, kind="plume", sx=0.45, sy=0.45, baseRot= 0.42, rotSpd= 0.22, rotAmp=0.14, breathHz=1.28, phase=0.20, dx=0.018, dy=0.022, weight=1.02, cBias=0.14 },
  { edge="top",    side2="left",   nx=-0.384, ny= 0.428, kind="plume", sx=0.33, sy=0.33, baseRot= 2.15, rotSpd=-0.28, rotAmp=0.18, breathHz=1.82, phase=2.15, dx=0.024, dy=0.020, weight=0.78, cBias=0.74 },

  { edge="right",  side2="top",    nx= 0.470, ny= 0.438, kind="plume", sx=0.47, sy=0.47, baseRot=-0.68, rotSpd=-0.20, rotAmp=0.15, breathHz=1.18, phase=1.55, dx=0.020, dy=0.024, weight=1.05, cBias=0.86 },
  { edge="top",    side2="right",  nx= 0.392, ny= 0.396, kind="plume", sx=0.31, sy=0.31, baseRot= 1.24, rotSpd= 0.31, rotAmp=0.16, breathHz=2.04, phase=3.85, dx=0.022, dy=0.018, weight=0.76, cBias=0.26 },

  { edge="left",   side2="bottom", nx=-0.468, ny=-0.444, kind="plume", sx=0.48, sy=0.48, baseRot= 1.92, rotSpd=-0.23, rotAmp=0.16, breathHz=1.42, phase=4.40, dx=0.021, dy=0.022, weight=1.04, cBias=0.20 },
  { edge="bottom", side2="left",   nx=-0.376, ny=-0.408, kind="plume", sx=0.34, sy=0.34, baseRot=-1.38, rotSpd= 0.26, rotAmp=0.19, breathHz=1.94, phase=0.92, dx=0.024, dy=0.020, weight=0.80, cBias=0.80 },

  { edge="right",  side2="bottom", nx= 0.462, ny=-0.456, kind="plume", sx=0.44, sy=0.44, baseRot= 2.86, rotSpd= 0.21, rotAmp=0.15, breathHz=1.32, phase=5.30, dx=0.019, dy=0.023, weight=1.00, cBias=0.82 },
  { edge="bottom", side2="right",  nx= 0.386, ny=-0.420, kind="plume", sx=0.32, sy=0.32, baseRot=-0.46, rotSpd=-0.29, rotAmp=0.17, breathHz=1.76, phase=2.82, dx=0.023, dy=0.019, weight=0.75, cBias=0.30 },

  -- 3 staggered Left-Flank organic billowing mist & plumes (asymmetric depth & tilt)
  { edge="left",   side2=nil,      nx=-0.442, ny= 0.162, kind="mist",  sx=0.26, sy=0.50, baseRot=-0.16, rotSpd= 0.00, rotAmp=0.09, breathHz=1.48, phase=1.10, dx=0.018, dy=0.032, weight=0.88, cBias=0.16 },
  { edge="left",   side2=nil,      nx=-0.466, ny=-0.148, kind="plume", sx=0.38, sy=0.38, baseRot= 0.88, rotSpd= 0.24, rotAmp=0.16, breathHz=1.64, phase=3.42, dx=0.020, dy=0.030, weight=0.84, cBias=0.70 },
  { edge="left",   side2=nil,      nx=-0.486, ny= 0.022, kind="plume", sx=0.35, sy=0.35, baseRot=-2.10, rotSpd=-0.18, rotAmp=0.14, breathHz=1.38, phase=5.72, dx=0.016, dy=0.028, weight=0.76, cBias=0.34 },

  -- 3 staggered Right-Flank organic billowing mist & plumes (deliberately NOT mirrored from Left!)
  { edge="right",  side2=nil,      nx= 0.446, ny=-0.158, kind="mist",  sx=0.27, sy=0.52, baseRot= 3.30, rotSpd= 0.00, rotAmp=0.09, breathHz=1.40, phase=2.65, dx=0.018, dy=0.034, weight=0.90, cBias=0.84 },
  { edge="right",  side2=nil,      nx= 0.462, ny= 0.144, kind="plume", sx=0.40, sy=0.40, baseRot=-1.75, rotSpd=-0.22, rotAmp=0.15, breathHz=1.56, phase=4.95, dx=0.020, dy=0.030, weight=0.84, cBias=0.28 },
  { edge="right",  side2=nil,      nx= 0.488, ny=-0.032, kind="plume", sx=0.34, sy=0.34, baseRot= 0.54, rotSpd= 0.20, rotAmp=0.14, breathHz=1.72, phase=0.65, dx=0.016, dy=0.028, weight=0.76, cBias=0.74 },

  -- 4 light asymmetric Top & Bottom organic wave bridges (zero straight horizontal wall!)
  { edge="top",    side2=nil,      nx=-0.155, ny= 0.456, kind="mist",  sx=0.24, sy=0.38, baseRot=-1.44, rotSpd= 0.00, rotAmp=0.09, breathHz=1.30, phase=3.15, dx=0.030, dy=0.015, weight=0.64, cBias=0.64 },
  { edge="top",    side2=nil,      nx= 0.168, ny= 0.468, kind="plume", sx=0.36, sy=0.36, baseRot= 1.12, rotSpd= 0.17, rotAmp=0.14, breathHz=1.46, phase=1.88, dx=0.028, dy=0.016, weight=0.62, cBias=0.24 },
  { edge="bottom", side2=nil,      nx= 0.152, ny=-0.458, kind="mist",  sx=0.25, sy=0.40, baseRot= 1.45, rotSpd= 0.00, rotAmp=0.09, breathHz=1.36, phase=5.20, dx=0.030, dy=0.015, weight=0.66, cBias=0.36 },
  { edge="bottom", side2=nil,      nx=-0.165, ny=-0.470, kind="plume", sx=0.37, sy=0.37, baseRot=-0.92, rotSpd=-0.19, rotAmp=0.14, breathHz=1.52, phase=4.18, dx=0.028, dy=0.016, weight=0.62, cBias=0.76 },
}

-- Core living organic perimeter veil renderer (BLEND pigment under-cloud + ADD billowing highlight + soft asymmetric corner sub-surface glow)
function V5.drawOrganicVeil(depth, sw, sh, sideCols, altCols, speedMul, pushFrac, blendGain, addGain, mode)
  local clk = state.clock or 0
  local spd = speedMul or 1.0
  local pPush = pushFrac or 0
  local bGain = blendGain or 0.62
  local aGain = addGain or 0.56
  local plumes = V5.ORGANIC_PLUMES

  -- Whisper-soft asymmetric sub-surface glow tucked behind the 4 primary corner plume clusters (zero flat band!)
  if mode ~= "BLEND_ONLY" and aGain > 0.05 then
    for ci = 1, 7, 2 do
      local p = plumes[ci]
      local c1 = sideCols[p.edge]
      local c2 = p.side2 and sideCols[p.side2] or c1
      local a1 = c1 and c1[4] or 0
      local a2 = c2 and c2[4] or 0
      local baseA = a1 * 0.58 + a2 * 0.42
      if baseA > 0.02 then
        local r = lerp(c1[1], c2[1], 0.42)
        local g = lerp(c1[2], c2[2], 0.42)
        local b = lerp(c1[3], c2[3], 0.42)
        local th = clk * (p.breathHz * 0.8 * spd) + p.phase
        local gx = (p.nx * 1.04 + 0.014 * sin(th)) * sw
        local gy = (p.ny * 1.04 + 0.014 * cos(th * 0.9)) * sh
        local gsz = p.sx * sh * (1.22 + 0.10 * sin(th))
        local ga = min(0.24, baseA * aGain * 0.42)
        drawSprite("FavorGlow", max(4, depth - 1), gx, gy, gsz, gsz, ga, 0, r, g, b, "ADD")
      end
    end
  end

  for i = 1, #plumes do
    local p = plumes[i]
    local c1 = sideCols[p.edge]
    local c2 = p.side2 and sideCols[p.side2] or c1
    local a1 = c1 and c1[4] or 0
    local a2 = c2 and c2[4] or 0
    local baseA = p.side2 and (a1 * 0.58 + a2 * 0.42) or a1
    if baseA > 0.004 then
      local r, g, b
      if p.side2 and a2 > 0.004 and a1 > 0.004 then
        local w2 = (a2 * 0.42) / (a1 * 0.58 + a2 * 0.42)
        r = lerp(c1[1], c2[1], w2)
        g = lerp(c1[2], c2[2], w2)
        b = lerp(c1[3], c2[3], w2)
      elseif a1 >= a2 and c1 then
        r, g, b = c1[1], c1[2], c1[3]
      elseif c2 then
        r, g, b = c2[1], c2[2], c2[3]
      else
        r, g, b = 1, 1, 1
      end

      -- Organic travelling color wave braiding for dual/tri-school states (never a rigid split wall!)
      local ph = p.phase
      local waveT = clk * (0.95 * spd) + ph
      if altCols then
        local ac = altCols[p.edge] or altCols.default
        if ac then
          local cWave = clamp01(p.cBias + 0.34 * sin(clk * 1.15 * spd + ph * 1.37))
          r = lerp(r, ac[1], cWave)
          g = lerp(g, ac[2], cWave)
          b = lerp(b, ac[3], cWave)
        end
      end

      -- Multi-speed asynchronous breathing scale, billowing undulation, and organic opacity swell
      local th = clk * (p.breathHz * spd) + ph
      local th2 = clk * (p.breathHz * 0.63 * spd) - ph * 1.4
      local breath = 1.0 + 0.11 * sin(th) + 0.05 * cos(th2)
      local swell = 0.74 + 0.26 * (0.5 + 0.5 * sin(th * 0.85 + 0.7))

      -- Position with gentle billowing wave drift + optional radial push (windup/release surge)
      local nx = p.nx * (1.0 - pPush * 0.14) + p.dx * sin(waveT)
      local ny = p.ny * (1.0 - pPush * 0.14) + p.dy * cos(waveT * 0.88 + 0.5)
      local px = nx * sw
      local py = ny * sh

      -- Guarantee zero intrusion into the protected 250x250 open center
      local rot = p.baseRot + p.rotSpd * clk * spd + p.rotAmp * sin(th * 0.75)
      local wA = baseA * p.weight * swell

      if p.kind == "plume" then
        local sz = p.sx * sh * breath
        if bGain > 0.004 and mode ~= "ADD_ONLY" then
          -- Deep rich pigment base (reads lush on Bright Durotar AND anchors Dark Raid)
          local ba = min(0.68, wA * bGain)
          if ba > 0.004 then
            drawSprite("JuiceEdgePlume", depth, px, py, sz * 1.04, sz * 1.04, ba, rot,
              r * 0.82, g * 0.82, b * 0.82, "BLEND")
          end
        end
        if aGain > 0.004 and mode ~= "BLEND_ONLY" then
          -- Luminous counter-drifting billowing inner curl highlight
          local aa = min(0.56, wA * aGain)
          if aa > 0.004 then
            local offX = (p.nx < 0 and 1 or -1) * (10 + 14 * sin(th)) * (sh / 1080)
            local offY = (p.ny < 0 and 1 or -1) * (8 + 12 * cos(th2)) * (sh / 1080)
            drawSprite("JuiceEdgePlume", depth + 1, px + offX, py + offY, sz * 0.90, sz * 0.90, aa,
              rot * -0.65 + ph, min(1, r + 0.16), min(1, g + 0.14), min(1, b + 0.14), "ADD")
          end
        end
      else
        -- Scalloped organic JuiceEdgeMist billowing tongue (aspect-preserving 8-arg rotated UVs, NEVER a flat wall!)
        local mw, mh
        if p.edge == "left" or p.edge == "right" then
          mw = p.sx * sw * breath
          mh = p.sy * sh * (1.0 + 0.08 * cos(th2))
        else
          mw = p.sx * sh * breath
          mh = p.sy * sw * (1.0 + 0.08 * cos(th2))
        end
        if bGain > 0.004 and mode ~= "ADD_ONLY" then
          local ba = min(0.64, wA * bGain * 0.92)
          if ba > 0.004 then
            V5.drawRotatedSprite("JuiceEdgeMist", depth, px, py, mw, mh, ba, rot,
              r * 0.84, g * 0.84, b * 0.84, "BLEND")
          end
        end
        if aGain > 0.004 and mode ~= "BLEND_ONLY" then
          local aa = min(0.52, wA * aGain * 0.90)
          if aa > 0.004 then
            local waveIn = (8 + 16 * (0.5 + 0.5 * sin(th))) * (sh / 1080)
            local inX = (p.edge == "left" and waveIn) or (p.edge == "right" and -waveIn) or 0
            local inY = (p.edge == "bottom" and waveIn) or (p.edge == "top" and -waveIn) or 0
            V5.drawRotatedSprite("JuiceEdgeMist", depth + 1, px + inX, py + inY, mw * 0.94, mh * 0.96, aa,
              rot + 0.08 * sin(th2), min(1, r + 0.16), min(1, g + 0.14), min(1, b + 0.14), "ADD")
          end
        end
      end
    end
  end
end

-- Helper to draw sinuous, organically curving JuiceWrathTendril streams around perimeter & flanks
function V5.drawCurvedTendril(depth, px, py, vx, vy, pw, ph, alpha, r, g, b, flipX)
  if alpha <= 0.005 then return end
  local ang = V5.atan2(vy, vx)
  V5.drawRotatedSprite("JuiceWrathTendril", depth, px, py, pw, ph, alpha, ang, r, g, b, "ADD", flipX)
end

-- Organic billowing plume constellation helper (replaces flat 4-edge mist walls)
function V5.drawFourEdgeMist(depth, sw, sh, pushX, pushY, alpha, r, g, b, blend, r2, g2, b2, tbWeight)
  if alpha <= 0.004 then return end
  local br2, bg2, bb2 = r2 or r, g2 or g, b2 or b
  local tbW = tbWeight or 0.86
  local sideCols = {
    left   = { r,   g,   b,   alpha },
    right  = { br2, bg2, bb2, alpha },
    top    = { r,   g,   b,   alpha * tbW },
    bottom = { br2, bg2, bb2, alpha * tbW },
  }
  local altCols = r2 and { default = { br2, bg2, bb2 } } or nil
  local pushFrac = clamp01(((pushX or 0) + (pushY or 0)) / max(1, sw * 0.12))
  if blend == "ADD" then
    V5.drawOrganicVeil(depth, sw, sh, sideCols, altCols, 1.15, pushFrac, 0, 0.92, "ADD_ONLY")
  else
    V5.drawOrganicVeil(depth, sw, sh, sideCols, altCols, 1.0, pushFrac, 0.92, 0.34)
  end
end

-- Upgraded Organic Non-Tiling Screen-Edge Perimeter Framing (Heating Up / Hot Streak, Clearcasting,
-- Missile Barrage, Arcane Power, Overdrive) — zero boxy strips, rich living organic billows!
function V5.drawPerimeterVisuals(tag, kind, r, g, b, alpha, skind, sr, sg, sb, salpha)
  if alpha <= 0.004 then return end
  local sw = safeNum(UIParent and try(UIParent.GetWidth, UIParent), 1440)
  local sh = safeNum(UIParent and try(UIParent.GetHeight, UIParent), 900)
  local halfW, halfH = sw * 0.5, sh * 0.5
  local scale = sh / 1080
  local m = intensityMult()
  local isOverdrive = (tag == "overdrive")
  local isDual = sr ~= nil

  local lr, lg, lb, la = r, g, b, alpha
  local rr, rg, rb, ra = r, g, b, alpha
  local tr, tg, tb, ta = r, g, b, alpha * 0.82
  local br, bg, bb, ba = r, g, b, alpha * 0.86
  local altCols = nil

  if isDual then
    if tag == "heatingUp" then
      lr, lg, lb, la = sr, sg, sb, salpha or alpha
      altCols = { left = { r, g, b }, right = { sr, sg, sb }, top = { sr, sg, sb }, bottom = { r, g, b } }
    elseif isOverdrive then
      -- Braids lush electric royal-violet plumes seamlessly into Berserking's crimson & jade
      la = alpha * 0.62
      ta = alpha * 0.58
      ra = alpha * 0.44
      ba = alpha * 0.42
      rr, rg, rb = lerp(r, sr, 0.45), lerp(g, sg, 0.45), lerp(b, sb, 0.45)
      br, bg, bb = sr, sg, sb
      altCols = { default = { 0.92, 0.34, 1.00 } }
    else
      lr, lg, lb, la = sr, sg, sb, salpha or alpha
      altCols = { default = { sr, sg, sb } }
    end
  elseif tag == "heatingUp" then
    -- Warm fiery amber-crimson braided with blazing solar gold!
    altCols = { default = { 1.00, 0.44, 0.12 } }
  elseif tag == "missileBarrage" then
    altCols = { default = { 0.62, 0.34, 1.00 } }
  elseif tag == "arcanePower" then
    altCols = { default = { 0.54, 0.22, 1.00 } }
  end

  local gain = isOverdrive and 0.44 or ((tag == "heatingUp" or tag == "arcanePower") and 0.58 or 0.48)
  local sideCols = {
    left   = { lr, lg, lb, min(0.74, la * gain * m) },
    right  = { rr, rg, rb, min(0.74, ra * gain * m) },
    top    = { tr, tg, tb, min(0.62, ta * gain * m) },
    bottom = { br, bg, bb, min(0.66, ba * gain * m) },
  }
  local spd = (tag == "heatingUp" or tag == "missileBarrage" or isOverdrive) and 1.35 or 0.92
  V5.drawOrganicVeil(8, sw, sh, sideCols, altCols, spd, 0, 0.66, 0.54)

  -- Sinuous sweeping curved JuiceWrathTendril flank & corner currents (organic S-arc trajectories)
  local plumeGain = isOverdrive and 0.32 or ((tag == "heatingUp" or tag == "arcanePower" or tag == "missileBarrage") and 0.44 or 0.30)
  local nCurr = 10
  for j = 1, nCurr do
    local hj1 = hash(j * 2.31, 7.3)
    local hj2 = hash(j * 4.17, 15.9)
    local hj3 = hash(j * 6.07, 29.3)
    local baseAng = ((j - 1) / nCurr) * 2 * pi + 0.19 + (hj1 - 0.5) * 0.24
    local pPhase = (state.clock * (0.34 + 0.14 * hj2) * spd + j * 0.29 + hj3) % 1.0
    local pEnv = sin(pPhase * pi)
    local curlSign = (j % 2 == 0) and 1 or -1
    -- Curved angular sweep as tendril glides inward along a living arc
    local theta = baseAng + curlSign * (0.20 * pPhase + 0.08 * sin(pPhase * pi * 2))
    local ct, st = cos(theta), sin(theta)
    local rBorder = V5.rayToEdge(halfW, halfH, 0, 0, ct, st)
    local rNow = rBorder * lerp(1.03, 0.72 + 0.06 * hj2, pPhase)
    local px, py = ct * rNow, st * rNow
    local clr = V5.centerClearAlpha(px, py, sw, sh)
    if clr > 0.05 then
      local useLeft = ct < 0
      local pr = useLeft and lr or rr
      local pg = useLeft and lg or rg
      local pb = useLeft and lb or rb
      local pBaseA = useLeft and la or ra
      local pa = min(0.50, pBaseA * plumeGain * (0.28 + 0.72 * pEnv) * clr * m)
      if pa > 0.008 then
        -- Instantaneous curve tangent: inward radial + tangential swirl
        local vx = -ct * 0.85 - st * curlSign * 0.52
        local vy = -st * 0.85 + ct * curlSign * 0.52
        local pw = (176 + 52 * hj1) * scale * (0.86 + 0.24 * pEnv)
        local ph = (78 + 26 * hj2) * scale * (0.86 + 0.20 * pEnv)
        V5.drawCurvedTendril(11, px, py, vx, vy, pw, ph, pa,
          min(1, pr + 0.12), min(1, pg + 0.10), min(1, pb + 0.10), (j % 3 == 0))
      end
    end
  end

  -- Organic drifting peripheral ember/arcane motes riding corner wind eddies (8 motes)
  for k = 1, 8 do
    local hk1 = hash(k * 3.13, 17.7)
    local hk2 = hash(k * 5.71, 41.3)
    local u = (state.clock * (0.38 + 0.18 * hk1) * spd + hk2) % 1.0
    local side = (k % 2 == 0) and 1 or -1
    local topS = (k <= 4) and 1 or -1
    local sx = side * halfW * lerp(0.96, 0.68 + 0.08 * hk1, u) + sin(u * pi * 2 + k) * 24 * scale
    local sy = topS * halfH * lerp(0.92, 0.56 + 0.12 * hk2, u) + cos(u * pi * 2 + k * 1.7) * 20 * scale
    local clr = V5.centerClearAlpha(sx, sy, sw, sh)
    if clr > 0.05 then
      local ma = min(0.56, alpha * 0.46 * sin(u * pi) * clr * m)
      if ma > 0.01 then
        local msz = (14 + 10 * hk1) * scale
        local mr = side < 0 and lr or rr
        local mg = side < 0 and lg or rg
        local mb = side < 0 and lb or rb
        V5.drawMote(k % 2 == 0 and "wisp" or "spark", 12, sx, sy, msz, msz, ma, state.clock * 1.6 * side + k,
          min(1, mr + 0.18), min(1, mg + 0.16), min(1, mb + 0.16), "ADD")
      end
    end
  end
end

-- Upgraded Arcane Wrath Wind-Up & Release + Presence of Mind Organic Cosmic Eddies
function V5.drawWrathEffects(rx, ry, m)
  state.wrathLastWindupMeanDrDt = 0
  state.wrathLastReleaseMeanDrDt = 0
  state.wrathLastActiveParticles = 0
  state.wrathAirglowAlpha = 0

  local hasWindup = state.wrathWindupAlpha > 0.004
  local hasWrathRel = state.wrathReleaseAge >= 0 and state.wrathReleaseAge < 1.52
  local hasPomRel = state.pomReleaseAge >= 0 and state.pomReleaseAge < 1.38
  local hasCastFlare = state.castReleaseFlashT > 0
  if not (hasWindup or hasWrathRel or hasPomRel or hasCastFlare) then
    if V5.airglowTex then V5.airglowTex:SetAlpha(0); V5.airglowTex:Hide() end
    return
  end

  local sw = safeNum(UIParent and try(UIParent.GetWidth, UIParent), 1440)
  local sh = safeNum(UIParent and try(UIParent.GetHeight, UIParent), 900)
  local halfW, halfH = sw * 0.5, sh * 0.5
  local scale = sh / 1080
  local cfg = charConfig()

  -- 1. Arcane Wrath Cast Wind-Up: Billowing cosmic violet nebula plumes + spiraling curved tendrils
  if hasWindup and cfg.vignettes then
    local a = state.wrathWindupAlpha
    local p = clamp01(state.wrathProg)
    local cu = clamp01(state.wrathCancelU)
    local tension = 0.50 + 0.50 * (p ^ 1.05)
    local coolMix = cu * 0.48
    local mr = lerp(0.58, 0.50, coolMix)
    local mg = lerp(0.20, 0.46, coolMix)
    local mb = lerp(0.98, 0.76, coolMix)
    local ar = lerp(0.86, 0.54, coolMix)
    local ag = lerp(0.36, 0.50, coolMix)
    local ab = lerp(1.00, 0.80, coolMix)

    local va = min(0.76, a * tension * 0.68 * m)
    local sideCols = {
      left   = { mr, mg, mb, va },
      right  = { mr, mg, mb, va },
      top    = { mr, mg, mb, va * 0.82 },
      bottom = { mr, mg, mb, va * 0.84 },
    }
    V5.drawOrganicVeil(10, sw, sh, sideCols, { default = { ar, ag, ab } }, 1.0 + 0.85 * p, -0.05 * cu, 0.66, 0.56)

    -- 14 sinuous spiraling JuiceWrathTendril streams around perimeter & corners
    local nPlumes = 14
    local origY = -sh * 0.025
    for j = 1, nPlumes do
      local hj1 = hash(j * 2.13, 3.7)
      local hj2 = hash(j * 4.37, 9.1)
      local swirlDir = (j % 2 == 0) and 1 or -1
      local phase = (state.wrathWavePh * 0.16 * (0.85 + 0.35 * hj2) + j * 0.21) % 1.0
      local theta = ((j - 1) / nPlumes) * 2 * pi + (hj1 - 0.5) * 0.22 + swirlDir * 0.24 * sin(phase * pi)
      local ct, st = cos(theta), sin(theta)
      local rBorder = V5.rayToEdge(halfW, halfH, 0, origY, ct, st)
      local rMid = rBorder * (0.84 + 0.14 * hj2 + 0.06 * sin(phase * pi * 2))
      local px, py = ct * rMid, origY + st * rMid
      local clr = V5.centerClearAlpha(px, py, sw, sh)
      if clr > 0.04 then
        local pw = (195 + 56 * hj1) * scale * (0.96 + 0.20 * p)
        local ph = (88 + 26 * hj2) * scale * (0.96 + 0.16 * p)
        local streamP = 0.64 + 0.36 * sin(state.wrathWavePh * 0.85 + j * 1.4)
        local pa = a * tension * streamP * clr * (0.48 + 0.22 * p) * m
        local vx = ct * 0.72 - st * swirlDir * 0.68
        local vy = st * 0.72 + ct * swirlDir * 0.68
        V5.drawCurvedTendril(12, px, py, vx, vy, pw, ph, min(0.78, pa),
          lerp(0.80, 0.52, coolMix), lerp(0.40, 0.48, coolMix), lerp(1.00, 0.78, coolMix), (j % 2 == 0))
      end
    end

    -- 28 pooled 3D 1/z camera-ward particle comet-streaks (+dr/dt > 0)
    local sumDr, cntDr = 0, 0
    local zVel = max(0.02, state.wrathZVel)
    local velNorm = clamp01(zVel / 1.32)
    for idx = 1, 28 do
      local tier = idx <= 12 and 0 or 1
      local zFar = tier == 0 and 2.80 or 1.85
      local zNear = tier == 0 and 1.15 or 0.52
      local zSpan = zFar - zNear
      local h1 = hash(idx * 1.31, tier * 17.3)
      local h2 = hash(idx * 2.77, tier * 29.1)
      local h3 = hash(idx * 4.19, tier * 43.7)
      local h4 = hash(idx * 6.07, tier * 59.3)
      local theta = ((idx - 1) / 28) * 2 * pi + (h1 - 0.5) * 0.24 + tier * 0.39
      local vMul = (tier == 0 and 0.70 or 0.94) + 0.30 * h3
      local uZ = (state.wrathZPhase * vMul * 0.50 + h4) % 1.0
      local bend = ((idx % 2 == 0) and 1 or -1) * 0.14 * sin(uZ * pi)
      local ct, st = cos(theta + bend), sin(theta + bend)
      local rEdge = V5.rayToEdge(halfW, halfH, 0, origY, ct, st)
      local r3d = rEdge * ((tier == 0 and 1.75 or 1.08) + 0.22 * h2)
      local z = zFar - uZ * zSpan
      local invZ = 1.0 / max(z, 0.22)
      local rPx = r3d * invZ
      local dx, dy = ct * rPx, st * rPx
      local sx, sy = dx, origY + dy
      if abs(sx) <= halfW + 90 and abs(sy) <= halfH + 90 then
        local clr = V5.centerClearAlpha(sx, sy, sw, sh)
        if clr > 0.05 then
          local dzDt = -(zVel * vMul * 0.50) * zSpan
          local drDt = rPx * (-dzDt) * invZ
          sumDr = sumDr + drDt
          cntDr = cntDr + 1
          local zEnv = V5.smoothstep(0, 0.16, uZ) * (1 - V5.smoothstep(0.84, 1.0, uZ))
          local pa = zEnv * a * clr * (0.58 + 0.30 * p) * (1 - 0.32 * cu) * m
          if pa > 0.01 then
            local bsz = (18 * invZ) * scale * (0.84 + 0.32 * h1)
            local stretch = min(4.6, 1.6 + velNorm * (1.7 + 0.8 * invZ))
            local ang = V5.atan2(dy, dx) + bend * 0.4
            V5.drawMote(tier == 0 and "wisp" or "spark", 14, sx, sy, bsz * stretch, bsz * 0.82, min(0.88, pa), ang,
              lerp(0.86, 0.56, coolMix), lerp(0.56, 0.52, coolMix), lerp(1.00, 0.78, coolMix), "ADD")
          end
        end
      end
    end
    if cntDr > 0 then
      state.wrathLastWindupMeanDrDt = sumDr / cntDr
      state.wrathLastActiveParticles = state.wrathLastActiveParticles + cntDr
    end
  end

  -- 2. Cast-Release Payoff: Arcane Wrath Finish OR PoM Instant Cast!
  local relIsPom = hasPomRel
  local relAge = relIsPom and state.pomReleaseAge or (hasWrathRel and state.wrathReleaseAge or -1)
  local relDur = relIsPom and 1.38 or 1.52
  if relAge >= 0 and cfg.vignettes then
    local u = clamp01(relAge / relDur)
    local env = V5.smoothstep(0, 0.03, u) * ((1 - u) ^ 1.05)
    local vpY = sh * 0.045

    local baseA = env * 0.62 * ((1 - u) ^ 0.55) * m
    if relIsPom then
      V5.drawFourEdgeMist(10, sw, sh, 0, 0, baseA, 0.96, 0.72, 0.24, "BLEND", 0.76, 0.34, 1.00)
    else
      V5.drawFourEdgeMist(10, sw, sh, 0, 0, baseA, 0.66, 0.26, 0.98, "BLEND", 0.88, 0.44, 1.00)
    end
    if relAge < 0.48 then
      local uSw = relAge / 0.48
      local inX = (135 * (1 - (1 - uSw) ^ 1.35)) * scale
      local inY = (96 * (1 - (1 - uSw) ^ 1.35)) * scale
      local swA = env * 0.54 * V5.smoothstep(0, 0.14, uSw) * (1 - V5.smoothstep(0.55, 1.0, uSw)) * m
      if relIsPom then
        V5.drawFourEdgeMist(11, sw, sh, inX, inY, swA, 1.00, 0.82, 0.36, "ADD", 0.82, 0.42, 1.00)
      else
        V5.drawFourEdgeMist(11, sw, sh, inX, inY, swA, 0.86, 0.52, 1.00, "ADD")
      end
    end

    -- 16 curved forward-launching JuiceWrathTendril ribbons sweeping organically inward
    local nPlumes = 16
    local w1u = clamp01(relAge / (relIsPom and 0.62 or 0.55))
    local w2u = clamp01(max(0, relAge - 0.14) / (relIsPom and 0.92 or 0.82))
    for j = 1, nPlumes do
      local isWave1 = (j % 2 == 1)
      local wu = isWave1 and w1u or w2u
      if (isWave1 or relAge >= 0.14) and wu < 0.99 then
        local hj1 = hash(j * 2.51, 19.3)
        local hj2 = hash(j * 4.19, 31.7)
        local curveDir = (j % 2 == 0) and 1 or -1
        local rush = 1 - (1 - wu) ^ 1.35
        local theta = ((j - 1) / nPlumes) * 2 * pi + (hj1 - 0.5) * 0.20 + curveDir * 0.22 * rush
        local ct, st = cos(theta), sin(theta)
        local rBorder = V5.rayToEdge(halfW, halfH, 0, vpY, ct, st)
        local rNow = rBorder * lerp(1.06 + 0.06 * hj1, 0.58 + 0.06 * hj2, rush)
        local px, py = ct * rNow, vpY + st * rNow
        local clr = V5.centerClearAlpha(px, py, sw, sh)
        if clr > 0.04 then
          local wGain = isWave1 and (1 - V5.smoothstep(0.72, 1.0, wu)) or (V5.smoothstep(0, 0.12, wu) * (1 - V5.smoothstep(0.70, 1.0, wu)))
          local pa = env * wGain * clr * (isWave1 and 0.74 or 0.60) * m
          if pa > 0.01 then
            local shrink = lerp(1.20, 0.66, rush)
            local pw = (192 + 44 * hj1) * scale * shrink
            local ph = (82 + 24 * hj2) * scale * shrink
            local isGold = relIsPom and isWave1
            local tr = isGold and 1.00 or 0.86
            local tg = isGold and 0.82 or 0.50
            local tb = isGold and 0.36 or 1.00
            local vx = -ct - st * curveDir * 0.38
            local vy = -st + ct * curveDir * 0.38
            V5.drawCurvedTendril(12, px, py, vx, vy, pw, ph, min(0.84, pa), tr, tg, tb, (j % 3 == 0))
          end
        end
      end
    end

    -- PoM asymmetric drifting cosmic eddies (varied scales/offsets, dissolves cleanly by 1.38s!)
    if relIsPom then
      local pomEddies = {
        { -halfW * 0.80,  halfH * 0.74, 1.15,  1.2, true  },
        {  halfW * 0.72,  halfH * 0.62, 0.86, -1.4, false },
        { -halfW * 0.70, -halfH * 0.60, 0.92, -1.1, false },
        {  halfW * 0.82, -halfH * 0.72, 1.08,  1.3, true  },
      }
      local pfbU0, pfbU1, pfbV0, pfbV1 = V5.flipbookUV(4, 4, relAge * 14.0, false)
      for ci, cp in ipairs(pomEddies) do
        local driftX = sin(relAge * 1.8 + ci * 1.7) * 28 * scale
        local driftY = cos(relAge * 1.5 + ci * 2.1) * 22 * scale
        local csz = (155 + 80 * outCubic(u)) * cp[3] * scale * m
        local ca = env * 0.46 * ((1 - u) ^ 0.85)
        local isG = cp[5]
        local cx, cy = cp[1] + driftX, cp[2] + driftY
        drawSprite("JuiceEdgePlume", 12, cx, cy, csz * 1.25, csz * 1.25, ca * 0.72, cp[4] * relAge * 0.8 + ci,
          isG and 1.00 or 0.80, isG and 0.78 or 0.40, isG and 0.32 or 1.00, "ADD")
        drawSprite("JuicePomSupernova", 13, cx, cy, csz * 0.82, csz * 0.82, ca * 0.78, cp[4] * relAge + ci,
          isG and 1.00 or 0.84, isG and 0.84 or 0.46, isG and 0.40 or 1.00, "ADD")
        drawSprite("JuicePomFlipbook", 13, cx, cy, csz * 0.78, csz * 0.78, ca * 0.68, 0,
          isG and 1.00 or 0.88, isG and 0.88 or 0.56, isG and 0.50 or 1.00, "ADD", pfbU0, pfbU1, pfbV0, pfbV1)
      end
    end

    -- 32 pooled 3D 1/z REVERSED Forward-Launch Comet-Streaks (-dr/dt < 0, shrinking as 1/z recedes toward target!)
    local sumDr, cntDr = 0, 0
    for k = 1, 32 do
      local h1 = hash(k * 1.73, 11.1)
      local h2 = hash(k * 3.17, 23.7)
      local h3 = hash(k * 5.41, 37.3)
      local isWaveB = k > 22
      local delay = isWaveB and (0.12 + h3 * 0.28) or (h3 * 0.09)
      local localT = relAge - delay
      local life = isWaveB and (0.76 + 0.30 * h2) or (0.54 + 0.24 * h2)
      if localT > 0 and localT < life then
        local pu = localT / life
        local ease = 1 - (1 - pu) ^ 1.32
        local deaseDt = (1.32 * ((1 - pu) ^ 0.32)) / life
        local isNear = (k % 3 == 0)
        local zStart = isNear and 0.42 or 0.70
        local zEnd = isNear and 1.24 or 2.10
        local z = zStart + (zEnd - zStart) * ease
        local invZ = 1.0 / max(z, 0.26)
        local dzDt = (zEnd - zStart) * deaseDt
        local bend = ((k % 2 == 0) and 1 or -1) * 0.12 * sin(pu * pi)
        local theta = ((k - 1) / 32) * 2 * pi + (h1 - 0.5) * 0.18 + bend
        local ct, st = cos(theta), sin(theta)
        local rEdge = V5.rayToEdge(halfW, halfH, 0, vpY, ct, st)
        local r3d = rEdge * (isNear and (0.46 + 0.10 * h2) or (0.78 + 0.16 * h2))
        local rPx = r3d * invZ
        local dx, dy = ct * rPx, st * rPx
        local sx, sy = dx, vpY + dy
        if abs(sx) <= halfW + 90 and abs(sy) <= halfH + 90 then
          local clr = V5.centerClearAlpha(sx, sy, sw, sh)
          if clr > 0.05 then
            local drDt = -rPx * dzDt * invZ -- strictly < 0 (racing INWARD toward target vanishing point!)
            sumDr = sumDr + drDt
            cntDr = cntDr + 1
            local pEnv = V5.smoothstep(0, 0.08, pu) * (1 - V5.smoothstep(0.66, 1.0, pu))
            local pa = pEnv * env * clr * 0.86 * m
            if pa > 0.01 then
              local bsz = (18 * invZ) * scale * (0.85 + 0.30 * h1)
              local velMag = min(1.70, dzDt / 1.50)
              local stretch = min(4.8, 2.0 + velMag * (2.0 + 0.7 * invZ))
              local ang = V5.atan2(-dy, -dx) + bend * 0.4
              local isGold = relIsPom and (k % 3 ~= 2)
              local tr = isGold and 1.00 or (k % 2 == 0 and 0.96 or 0.82)
              local tg = isGold and 0.84 or (k % 2 == 0 and 0.82 or 0.46)
              local tb = isGold and 0.38 or 1.00
              V5.drawMote("spark", 15, sx, sy, bsz * stretch, bsz * 0.78, min(0.90, pa), ang, tr, tg, tb, "ADD")
            end
          end
        end
      end
    end
    if cntDr > 0 then
      state.wrathLastReleaseMeanDrDt = sumDr / cntDr
      state.wrathLastActiveParticles = state.wrathLastActiveParticles + cntDr
    end
  end

  -- 3. Soft Release Flash (organic plume bloom + whisper-soft translucent airglow kiss <= 0.06)
  local flashEnv = max(state.wrathReleaseFlashEnv or 0, state.pomReleaseFlashEnv or 0)
  local flashPom = (state.pomReleaseFlashEnv or 0) >= (state.wrathReleaseFlashEnv or 0) and (state.pomReleaseFlashEnv or 0) > 0.004
  if flashEnv > 0.004 and cfg.vignettes then
    if flashPom then
      V5.drawFourEdgeMist(16, sw, sh, 0, 0, min(0.42, flashEnv * 0.34 * m), 1.00, 0.84, 0.44, "ADD", 0.86, 0.54, 1.00)
    else
      V5.drawFourEdgeMist(16, sw, sh, 0, 0, min(0.42, flashEnv * 0.36 * m), 0.88, 0.60, 1.00, "ADD")
    end
    local agA = min(0.06, flashEnv * 0.055 * min(1.15, m))
    state.wrathAirglowAlpha = agA
    if V5.airglowTex then
      if flashPom then
        V5.airglowTex:SetVertexColor(0.96, 0.78, 0.64, 1)
      else
        V5.airglowTex:SetVertexColor(0.88, 0.64, 1.00, 1)
      end
      V5.airglowTex:SetAlpha(agA)
      V5.airglowTex:Show()
    end
  else
    if V5.airglowTex then V5.airglowTex:SetAlpha(0); V5.airglowTex:Hide() end
  end

  -- 4. R9 Cast-Bar Completion Flare Handoff (JuiceClearcastHalo expanding softly over lower ley-line!)
  if hasCastFlare then
    local cfU = 1 - clamp01(state.castReleaseFlashT / max(0.05, state.castReleaseFlashDur))
    local cfEnv = (1 - cfU) ^ 1.35
    local isPomF = state.castReleaseFlashKind == "pom"
    drawSprite("JuiceClearcastHalo", 37, rx, ry - 135, (238 + 56 * cfU) * m, (52 + 24 * cfU) * m,
      min(0.76, cfEnv * 0.72), 0, isPomF and 1.00 or 0.96, isPomF and 0.76 or 0.56, isPomF and 0.22 or 1.00, "ADD")
  end
end

-- Troll Berserking Side-Weighted Red/Green Perimeter Framing + 3D Forward-Into-World Haste Speed Lines
function V5.drawBerserkingEffects(m)
  state.berserkSpeedMeanDrDt = 0
  state.berserkSpeedMeanDScaleDt = 0
  state.berserkActiveSpeedLines = 0

  local vis = state.berserkVis or 0
  local cfg = charConfig()
  if vis <= 0.004 or not cfg.vignettes then return end

  local sw = safeNum(UIParent and try(UIParent.GetWidth, UIParent), 1440)
  local sh = safeNum(UIParent and try(UIParent.GetHeight, UIParent), 900)
  local halfW, halfH = sw * 0.5, sh * 0.5
  local scale = sh / 1080
  local vpY = sh * 0.045 -- horizon vanishing point (0.50w, 0.455h)
  local isOverdrive = state.overdrive and true or false
  local ovMix = isOverdrive and 0.84 or 1.00
  local lowEnd = state.berserking and state.berserkRemaining > 0 and state.berserkRemaining <= 3.0
  local pulse = lowEnd and (0.86 + 0.14 * sin(state.clock * 2 * pi * 2.2)) or (0.93 + 0.07 * sin(state.clock * 3.8))
  local zPhase = state.berserkZPhase or 0
  local zVel = max(0.04, state.berserkZVel or 0.04)
  local velNorm = clamp01(zVel / 1.40)

  -- 1. 18-Plume Living Organic Crimson-Blood & Voodoo-Jade Billowing Perimeter Veil
  -- Braided organically across all corners & flanks (ZERO rigid straight walls, ZERO mirrored blobs!)
  local baseA = min(0.76, vis * pulse * 0.68 * ovMix * m)
  local sideCols = {
    left   = { 0.94, 0.16, 0.16, baseA * 1.04 },
    right  = { 0.16, 0.90, 0.44, baseA * 1.04 },
    top    = { 0.24, 0.88, 0.42, baseA * 0.72 },
    bottom = { 0.92, 0.20, 0.18, baseA * 0.76 },
  }
  local altCols = {
    left   = isOverdrive and { 0.86, 0.28, 1.00 } or { 0.18, 0.92, 0.46 },
    right  = isOverdrive and { 0.96, 0.22, 0.18 } or { 0.98, 0.22, 0.16 },
    top    = isOverdrive and { 0.88, 0.34, 1.00 } or { 0.98, 0.30, 0.16 },
    bottom = isOverdrive and { 0.20, 0.94, 0.50 } or { 0.22, 0.94, 0.48 },
  }
  V5.drawOrganicVeil(9, sw, sh, sideCols, altCols, 1.55, 0.06 * sin(zPhase * 0.9), 0.70, 0.66)

  -- 2. Asymmetric Multi-Depth Corner Curling Eddies (4 distinct swirling cloud clusters, NOT 4 pasted circles!)
  local cornerEddies = {
    { nx=-0.415, ny= 0.382, sz=285, spd= 0.72, ph=0.4, r=0.98, g=0.22, b=0.16, r2=0.20, g2=0.94, b2=0.46 },
    { nx= 0.428, ny= 0.368, sz=315, spd=-0.64, ph=2.1, r=0.18, g=0.94, b=0.46, r2=0.98, g2=0.26, b2=0.16 },
    { nx=-0.424, ny=-0.372, sz=305, spd=-0.68, ph=4.3, r=0.96, g=0.18, b=0.18, r2=0.28, g2=0.96, b2=0.52 },
    { nx= 0.412, ny=-0.392, sz=275, spd= 0.76, ph=5.6, r=0.22, g=0.92, b=0.48, r2=0.98, g2=0.22, b2=0.14 },
  }
  for ci = 1, 4 do
    local ce = cornerEddies[ci]
    local drift = state.clock * 1.45 + ce.ph
    local ex = ce.nx * sw + 22 * scale * sin(drift)
    local ey = ce.ny * sh + 18 * scale * cos(drift * 0.82)
    local sc = ce.sz * scale * (0.90 + 0.14 * sin(drift * 1.15))
    local ea = min(0.52, vis * pulse * 0.44 * ovMix * m)
    local rr = isOverdrive and ci % 2 == 1 and 0.88 or ce.r
    local rg = isOverdrive and ci % 2 == 1 and 0.32 or ce.g
    local rb = isOverdrive and ci % 2 == 1 and 1.00 or ce.b
    drawSprite("JuiceEdgePlume", 11, ex, ey, sc, sc, ea, state.clock * ce.spd + ce.ph, rr, rg, rb, "ADD")
    drawSprite("JuiceEdgePlume", 11, ex - ce.nx * 36 * scale, ey - ce.ny * 28 * scale, sc * 0.74, sc * 0.74,
      ea * 0.80, -state.clock * ce.spd * 1.35 + ce.ph * 2, ce.r2, ce.g2, ce.b2, "ADD")
  end

  -- 3. 16 Sinuous Sweeping Flank & Corner JuiceWrathTendril Currents (fluid curved vortex arcs erupting from the mist!)
  local nPlumes = 16
  for j = 1, nPlumes do
    local hj1 = hash(j * 2.27, 13.7)
    local hj2 = hash(j * 4.53, 27.1)
    local hj3 = hash(j * 7.19, 41.9)
    local isRight = (j % 2 == 1)
    local sideSlot = floor((j - 1) / 2) -- 0..7 per side
    -- Asymmetric flank + corner distribution with organic jitter
    local spread = ((sideSlot / 7) - 0.5) * (pi * 0.84) + (hj1 - 0.5) * 0.20 + (isRight and 0.06 or -0.05)
    local baseTheta = isRight and spread or (pi - spread)
    local rushU = (zPhase * (0.52 + 0.22 * hj2) + j * 0.17 + hj3 * 0.35) % 1.0
    local curveDir = ((j % 3 == 0) and 1 or -1) * (isRight and 1 or -1)
    -- Sweep along a living curved S-arc toward the inner arena while bending tangentially
    local arcBend = curveDir * (0.26 * rushU + 0.09 * sin(rushU * pi * 2 + j))
    local theta = baseTheta + arcBend
    local ct, st = cos(theta), sin(theta)
    local rBorder = V5.rayToEdge(halfW, halfH, 0, vpY, ct, st)
    local rNow = rBorder * lerp(1.06 + 0.04 * hj1, 0.70 + 0.07 * hj2, rushU ^ 0.90)
    local px, py = ct * rNow, vpY + st * rNow
    local clr = V5.centerClearAlpha(px, py, sw, sh)
    if clr > 0.04 then
      local sideWeight = 0.78 + 0.32 * abs(ct)
      local pEnv = sin(rushU * pi)
      local pa = min(0.80, vis * pulse * sideWeight * (0.28 + 0.56 * pEnv) * clr * ovMix * m)
      if pa > 0.01 then
        local shrink = lerp(1.22, 0.72, rushU)
        local pw = (204 + 54 * hj1) * scale * shrink
        local ph = (92 + 28 * hj2) * scale * shrink
        -- Curve velocity tangent vector (inward radial + swirling tangential curl!)
        local swirl = curveDir * (0.48 + 0.24 * cos(rushU * pi))
        local vx = -ct - st * swirl
        local vy = -st + ct * swirl
        local tr, tg, tb
        if isOverdrive and (j % 4 == 0) then
          tr, tg, tb = 0.88, 0.36, 1.00
        elseif j % 2 == 0 then
          tr, tg, tb = (j % 4 == 2) and 0.18 or 0.38, (j % 4 == 2) and 0.94 or 1.00, (j % 4 == 2) and 0.46 or 0.58
        else
          tr, tg, tb = (j % 4 == 1) and 0.98 or 1.00, (j % 4 == 1) and 0.20 or 0.38, (j % 4 == 1) and 0.14 or 0.18
        end
        V5.drawCurvedTendril(12, px, py, vx, vy, pw, ph, pa, tr, tg, tb, (j % 3 == 1))
        -- Soft trailing ember spark riding behind the tendril curl
        if j % 2 == 0 then
          local mx = px - vx * 34 * scale
          local my = py - vy * 34 * scale
          V5.drawMote("spark", 13, mx, my, 18 * scale, 18 * scale, pa * 0.72, state.clock * 2.4 + j,
            min(1, tr + 0.18), min(1, tg + 0.18), min(1, tb + 0.18), "ADD")
        end
      end
    end
  end

  -- 4. 26 Pooled 3D Forward-Into-World Haste Embers & Streaks (subtle organic wind-curl, 100% open center!)
  local sumDr, sumDScale, cnt = 0, 0, 0
  for k = 1, 26 do
    local h1 = hash(k * 1.67, 19.1)
    local h2 = hash(k * 3.11, 31.7)
    local h3 = hash(k * 5.23, 47.3)
    local h4 = hash(k * 6.83, 61.9)
    local isNear = (k % 3 == 0)
    local zNear = isNear and 0.38 or 0.58
    local zFar = isNear and 1.24 or 2.04
    local zSpan = zFar - zNear

    local theta
    if k <= 22 then
      local isRight = (k % 2 == 1)
      local slot = floor((k - 1) / 2)
      local spread = ((slot / 10) - 0.5) * (pi * 0.78) + (h1 - 0.5) * 0.16
      theta = isRight and spread or (pi - spread)
    else
      local corners = { 0.32 * pi, 0.68 * pi, -0.35 * pi, -0.65 * pi }
      theta = corners[k - 22] + (h1 - 0.5) * 0.16
    end
    local vMul = (isNear and 1.02 or 0.84) + 0.32 * h3
    local uZ = (zPhase * vMul * 0.54 + h4) % 1.0
    -- Gentle organic wind-swirl bend along trajectory
    local bend = ((k % 2 == 0) and 1 or -1) * 0.12 * sin(uZ * pi * 1.5 + h2 * 4)
    local ct, st = cos(theta + bend), sin(theta + bend)
    local rEdge = V5.rayToEdge(halfW, halfH, 0, vpY, ct, st)
    local r3d = rEdge * (isNear and (0.43 + 0.10 * h2) or (0.72 + 0.14 * h2))
    local z = zNear + uZ * zSpan
    local invZ = 1.0 / max(z, 0.24)
    local rPx = r3d * invZ
    local dx, dy = ct * rPx, st * rPx
    local sx, sy = dx, vpY + dy

    if abs(sx) <= halfW + 90 and abs(sy) <= halfH + 90 then
      local clr = V5.centerClearAlpha(sx, sy, sw, sh)
      if clr > 0.05 then
        local dzDt = (zVel * vMul * 0.54) * zSpan
        local drDt = -rPx * dzDt * invZ -- strictly < 0 (shooting forward/inward toward world horizon!)
        local dScaleDt = -dzDt * (invZ * invZ) -- strictly < 0 (shrinking 1/z perspective scale!)
        sumDr = sumDr + drDt
        sumDScale = sumDScale + dScaleDt
        cnt = cnt + 1

        local zEnv = V5.smoothstep(0, 0.12, uZ) * (1 - V5.smoothstep(0.74, 1.0, uZ))
        local pa = min(0.82, zEnv * vis * pulse * clr * (0.68 + 0.18 * velNorm) * ovMix * m)
        if pa > 0.01 then
          local bsz = (16 * invZ) * scale * (0.84 + 0.30 * h1)
          local stretch = min(4.8, 1.9 + velNorm * (2.0 + 0.7 * invZ))
          local ang = V5.atan2(-dy, -dx) + bend * 0.45
          local tr, tg, tb
          if isOverdrive and (k % 4 == 0) then
            tr, tg, tb = 0.88, 0.44, 1.00
          elseif k % 2 == 0 then
            tr, tg, tb = (k % 4 == 2) and 0.20 or 0.42, (k % 4 == 2) and 0.96 or 1.00, (k % 4 == 2) and 0.46 or 0.56
          else
            tr, tg, tb = (k % 4 == 1) and 0.98 or 1.00, (k % 4 == 1) and 0.22 or 0.38, (k % 4 == 1) and 0.14 or 0.16
          end
          if k % 3 == 1 then
            V5.drawMote("wisp", 14, sx, sy, bsz * 1.45, bsz * 1.45, pa * 0.88, ang, tr, tg, tb, "ADD")
          else
            V5.drawMote("spark", 15, sx, sy, bsz * stretch, bsz * 0.78, pa, ang, tr, tg, tb, "ADD")
          end
        end
      end
    end
  end
  if cnt > 0 then
    state.berserkSpeedMeanDrDt = sumDr / cnt
    state.berserkSpeedMeanDScaleDt = sumDScale / cnt
    state.berserkActiveSpeedLines = cnt
  end
end

-- Enchant Weapon - Revelation (+100% Crit): Radiant Sun-Gold & Starlight-White Upper Crown Celestial Starburst
-- Strictly above the protected 250x250 center playfield (|y| >= 142 across Organic / Conduit / Minimal) with zero clutter.
function V5.drawRevelation(style, rx, ry, m)
  if not state.revelation then return end
  local age = state.revelationAge or 0
  local pop = V5.flashScalePop(age)
  local breath = 0.5 + 0.5 * sin(state.clock * 3.8)
  local rem = state.revelationRemaining or 0
  local showTimer = rem > 0 and charConfig().timers ~= "off"

  if style == "conduit" then
    local cx, cy = rx, ry + 148
    if age >= 0 and age < 0.34 then
      local uPop = age / 0.34
      local ringSz = (50 + 68 * outCubic(uPop)) * m
      drawSprite("FavorRing", 36, cx, cy, ringSz, ringSz, ((1 - uPop) ^ 1.25) * 0.86, age * 1.4, 1.00, 0.94, 0.58, "ADD")
    end
    drawSprite("FavorGlow", 28, cx, cy, 108 * pop * m, 44 * pop * m, 0.38 + 0.12 * breath, 0, 1.00, 0.88, 0.36, "ADD")
    drawSprite("JuicePomSupernova", 31, cx, cy, 58 * pop * m, 58 * pop * m, min(0.95, 0.80 + 0.12 * breath), state.clock * 0.55, 1.00, 0.86, 0.28, "ADD")
    drawSprite("FavorRing", 32, cx, cy, 36 * pop * m, 36 * pop * m, 0.62 + 0.16 * breath, -state.clock * 0.35, 1.00, 0.94, 0.58, "ADD")
    drawSprite("FavorDisc", 33, cx, cy, 18 * pop * m, 18 * pop * m, 0.82, 0, 1.00, 0.92, 0.52, "BLEND")
    drawSprite("FavorTwinkle", 34, cx, cy, 34 * pop * m, 34 * pop * m, 0.92 + 0.08 * breath, -state.clock * 0.65, 1.00, 0.98, 0.88, "ADD")
    if showTimer then
      local low = rem <= 4.0
      local lp = low and (0.5 + 0.5 * sin(state.clock * 2 * pi * 1.8)) or 0
      local tSz = floor((14 * (1 + 0.08 * lp)) * 2 + 0.5) * 0.5
      drawCountdown(rem, cx + 42, cy, tSz, 1.00, low and lerp(0.94, 0.80, lp) or 0.96, low and lerp(0.76, 0.42, lp) or 0.76, low and (0.90 + 0.10 * lp) or 0.88, V5.JUICY_FONT, "THICKOUTLINE")
    end
    return
  elseif style == "minimal" then
    local cx, cy = rx, ry + 142
    drawSprite("FavorGlow", 28, cx, cy, 52 * pop * m, 52 * pop * m, 0.40 + 0.12 * breath, 0, 1.00, 0.88, 0.36, "ADD")
    drawSprite("JuicePomSupernova", 31, cx, cy, 42 * pop * m, 42 * pop * m, min(0.94, 0.78 + 0.14 * breath), state.clock * 0.45, 1.00, 0.86, 0.28, "ADD")
    drawSprite("FavorDisc", 33, cx, cy, 12 * pop * m, 12 * pop * m, 0.88, 0, 1.00, 0.94, 0.62, "BLEND")
    drawSprite("FavorTwinkle", 34, cx, cy, 24 * pop * m, 24 * pop * m, 0.92, state.clock * 0.60, 1.00, 0.98, 0.88, "ADD")
    if showTimer then
      local low = rem <= 4.0
      local lp = low and (0.5 + 0.5 * sin(state.clock * 2 * pi * 1.8)) or 0
      local tSz = floor((13 * (1 + 0.08 * lp)) * 2 + 0.5) * 0.5
      drawCountdown(rem, cx + 34, cy, tSz, 1.00, low and lerp(0.94, 0.80, lp) or 0.96, low and lerp(0.76, 0.42, lp) or 0.76, low and (0.90 + 0.10 * lp) or 0.88, V5.JUICY_FONT, "THICKOUTLINE")
    end
    return
  end

  -- Style A ("organic", default): Upper Crown Celestial Starburst at (rx, ry + 158)
  local cx, cy = rx, ry + 158
  if age >= 0 and age < 0.34 then
    local uPop = age / 0.34
    local ringSz = (60 + 88 * outCubic(uPop)) * m
    drawSprite("FavorRing", 36, cx, cy, ringSz, ringSz, ((1 - uPop) ^ 1.25) * 0.90, age * 1.4, 1.00, 0.95, 0.62, "ADD")
    drawSprite("JuicePomSupernova", 35, cx, cy, ringSz * 1.05, ringSz * 1.05, ((1 - uPop) ^ 1.35) * 0.76, -age * 1.2, 1.00, 0.88, 0.30, "ADD")
  end
  drawSprite("FavorGlow", 27, cx, cy, 136 * pop * m, 54 * pop * m, 0.38 + 0.14 * breath, 0, 1.00, 0.88, 0.36, "ADD")
  drawSprite("FavorGlint", 28, cx, cy, 128 * pop * m, 28 * pop * m, 0.56 + 0.16 * breath, 0, 1.00, 0.94, 0.64, "ADD")
  local starSz = 76 * pop * m
  drawSprite("JuicePomSupernova", 30, cx, cy, starSz, starSz, min(0.96, 0.82 + 0.14 * breath), state.clock * 0.55, 1.00, 0.86, 0.26, "ADD")
  drawSprite("JuicePomSupernova", 31, cx, cy, starSz * 0.76, starSz * 0.76, min(0.88, 0.60 + 0.14 * breath), -state.clock * 0.42 + 0.785, 1.00, 0.92, 0.42, "ADD")
  drawSprite("FavorRing", 32, cx, cy, 46 * pop * m, 46 * pop * m, 0.66 + 0.16 * breath, state.clock * 0.32, 1.00, 0.94, 0.58, "ADD")
  -- Grounded warm-gold disc base + incandescent pearl-white star core (crisp on BOTH Dark Raid & Bright Durotar!)
  drawSprite("FavorDisc", 33, cx, cy, 22 * pop * m, 22 * pop * m, 0.80, 0, 1.00, 0.90, 0.48, "BLEND")
  drawSprite("FavorGlow", 34, cx, cy, 34 * pop * m, 34 * pop * m, min(0.98, 0.84 + 0.14 * breath), 0, 1.00, 0.98, 0.86, "ADD")
  drawSprite("FavorTwinkle", 35, cx, cy, 44 * pop * m, 44 * pop * m, min(1.00, 0.88 + 0.12 * breath), state.clock * 0.48, 1.00, 0.99, 0.92, "ADD")
  drawSprite("FavorTwinkle", 36, cx, cy, 30 * pop * m, 30 * pop * m, 0.78 + 0.16 * breath, -state.clock * 0.62 + 0.785, 1.00, 0.95, 0.68, "ADD")
  local sparkScale = min(1.15, pop) * min(1.15, m)
  for k = 1, 4 do
    local ang = state.clock * (k % 2 == 0 and -1.85 or 2.15) + (k / 4) * 2 * pi
    local radX = (32 + (k % 2) * 8) * sparkScale
    local radY = (16 + (k % 2) * 4) * sparkScale
    local sx = cx + cos(ang) * radX
    local sy = cy + sin(ang) * radY
    local ssz = (8.5 + (k % 2) * 2.5) * m
    V5.drawMote("spark", 35, sx, sy, ssz, ssz, 0.80 + 0.16 * breath, ang, 1.00, 0.96, 0.72, "ADD")
  end
  if showTimer then
    local low = rem <= 4.0
    local lp = low and (0.5 + 0.5 * sin(state.clock * 2 * pi * 1.8)) or 0
    local tSz = floor((15 * (1 + 0.08 * lp)) * 2 + 0.5) * 0.5
    drawCountdown(rem, cx + 52, cy, tSz, 1.00, low and lerp(0.94, 0.80, lp) or 0.96, low and lerp(0.76, 0.42, lp) or 0.76, low and (0.90 + 0.10 * lp) or 0.88, V5.JUICY_FONT, "THICKOUTLINE")
  end
end

-- Low-Profile Organic Lower Ley-Line (pure luminous UV-scrolled plasma ribbon + v5 JuiceSpellFill + organic spark head — ZERO boxy metal frame!)
local function drawOrganicLeyLine(x, y, ribbonW, ribbonH, frac, r, g, b, alpha, scrollSpeed, queueFrac, queueReady, m, isEmerald)
  frac = clamp01(frac)
  local leftX = x - ribbonW * 0.5

  -- Faint feathered translucent rune mist & whisper guide glow beneath ribbon (zero dark opaque rectangle!)
  drawSprite("FavorGlow", 22, x, y, ribbonW * 1.26, ribbonH * 4.4, 0.30 * alpha, 0, r * 0.55, g * 0.55, b * 0.65, "ADD")
  drawSprite("FavorGlow", 24, x, y, ribbonW * 1.04, max(4, ribbonH * 0.65), 0.24 * alpha, 0, r * 0.72, g * 0.72, b * 0.78, "ADD")

  if frac > 0.005 then
    local fillW = max(4, ribbonW * frac)
    local fillX = leftX + fillW * 0.5
    local u0 = 0.5 - ((state.clock * (scrollSpeed or 0.32)) % 0.5)
    local uSpan = max(0.06, min(0.50, 0.50 * frac))
    local u1 = min(1.0, u0 + uSpan)

    -- Soft glowing plasma ribbon + v5 JuiceSpellFill luminous overlay + bright hot core
    drawSprite("JuicePlasmaFlow", 27, fillX, y, fillW, ribbonH, 0.90 * alpha, 0, r, g, b, "BLEND", u0, u1, 0.08, 0.92)
    drawSprite("JuiceSpellFill", 28, fillX, y, fillW, ribbonH * 0.88, 0.68 * alpha * m, 0,
      min(1, r + 0.18), min(1, g + 0.18), min(1, b + 0.18), "ADD", u0, u1, 0.12, 0.88)
    drawSprite("JuicePlasmaFlow", 29, fillX, y, fillW, ribbonH * 0.68, 0.56 * alpha * m, 0,
      min(1, r + 0.25), min(1, g + 0.25), min(1, b + 0.25), "ADD", u0, u1, 0.18, 0.82)

    -- Soft origin ember & bright organic spell-spark head tracking exact fill tip
    drawSprite("FavorGlow", 30, leftX + 2, y, 16 * m, ribbonH * 2.0 * m, 0.55 * alpha, 0, r, g, b, "ADD")
    local tipX = leftX + fillW
    drawSprite("FavorGlow", 34, tipX, y, 30 * m, ribbonH * 3.0 * m, 0.84 * alpha, 0,
      min(1, r + 0.20), min(1, g + 0.22), min(1, b + 0.22), "ADD")
    V5.drawMote("spark", 35, tipX, y, 22 * m, ribbonH * 2.2 * m, 0.82 * alpha, 0, 1.0, 0.96, 0.92, "ADD")
    drawSprite("FavorTwinkle", 36, tipX, y, 16 * m, 16 * m, 0.92 * alpha, -state.clock * 4.2,
      1.0, 0.97, 0.92, "ADD")
  end

  -- Rising verdant organic tendrils when channeling Troll Rapid Regeneration (6s)
  if isEmerald then
    for s = 1, 5 do
      local ph = (state.clock * 1.4 + s * 0.23) % 1
      local sx = x + (s - 3) * 38 + sin(state.clock * 4.5 + s * 1.7) * 8
      local sy = y + 4 + ph * 34
      drawSprite("FavorGlow", 32, sx, sy, 14 * (1 - ph * 0.4) * m, 22 * (1 - ph * 0.3) * m, (1 - ph) * 0.56, 0, 0.14, 0.98, 0.48, "ADD")
      drawSprite("FavorTwinkle", 33, sx, sy + 3, 10 * (1 - ph * 0.5) * m, 10 * (1 - ph * 0.5) * m, (1 - ph) * 0.82, ph * 4, 0.56, 1.0, 0.76, "ADD")
    end
  end

  -- 400ms SpellQueueWindow glowing diamond spark on Arcane Missiles / Evocation channel
  if queueFrac and queueFrac > 0.05 and queueFrac < 0.98 then
    local qx = leftX + ribbonW * queueFrac
    drawSprite("FavorGlint", 32, qx, y, 16 * m, 5 * m, queueReady and 0.98 or 0.56, 1.57,
      queueReady and 0.72 or 0.54, 1.0, 1.0, "ADD")
    if queueReady then
      drawSprite("FavorGlow", 33, qx, y, 22 * m, 22 * m, 0.88, 0, 0.56, 0.96, 1.0, "ADD")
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

-- Unified 125-LED Room Lighting Engine (Odyssey G9 32:9: 62 outer + 58 interior bars + 5 center ring)
function HYPER.pulse(r, g, b, strength, dur, r2, g2, b2, centerBoost, opts)
  local cfg = charConfig()
  if not cfg.enabled then return end
  local str = clamp01(strength or 0.80)
  local d = max(0.12, dur or 0.42)
  local curRem = HYPER.impulseT > 0 and (HYPER.impulseStr * clamp01(HYPER.impulseT / max(0.05, HYPER.impulseDur))) or 0
  if str < curRem * 0.72 then return end
  HYPER.impulseR = r or 1
  HYPER.impulseG = g or 1
  HYPER.impulseB = b or 1
  HYPER.impulseR2 = r2
  HYPER.impulseG2 = g2
  HYPER.impulseB2 = b2
  HYPER.impulseStr = str
  HYPER.impulseDur = d
  HYPER.impulseT = d
  HYPER.impulseAge = 0
  HYPER.impulseCenter = clamp01(centerBoost or 0)
  HYPER.impulseSideBias = opts and opts.sideBias or nil
  HYPER.impulseIsAura = (opts and opts.isAura) and true or false
  wakeHud()
end

function HYPER.blendEdge(side, r, g, b, a, rimFactor, innerBoost)
  if a <= 0.002 then return end
  local e = HYPER.edges[side]
  if not e then return end
  local prevA = e.a
  local rf = rimFactor or 1
  if prevA <= 0.002 then
    e.r, e.g, e.b = r, g, b
    e.a = a
    e.rimA = a * rf
    e.boost = innerBoost or 0
  else
    local w = a / (prevA + a)
    e.r = lerp(e.r, r, w)
    e.g = lerp(e.g, g, w)
    e.b = lerp(e.b, b, w)
    e.a = min(1.0, max(prevA, a) + min(prevA, a) * 0.35)
    local rAdd = a * rf
    e.rimA = min(1.0, max(e.rimA, rAdd) + min(e.rimA, rAdd) * 0.35)
    e.boost = max(e.boost, innerBoost or 0)
  end
end

function HYPER.render(dt, m)
  local impEnv = 0
  if HYPER.impulseT > 0 then
    HYPER.impulseAge = HYPER.impulseAge + (dt or 0)
    HYPER.impulseT = max(0, HYPER.impulseT - (dt or 0))
    if HYPER.impulseT > 0 then
      local att = clamp01(HYPER.impulseAge / 0.03)
      local decay = exp(-max(0, HYPER.impulseAge - 0.03) / max(0.06, HYPER.impulseDur * 0.36))
      local tailFade = clamp01(HYPER.impulseT / min(0.08, HYPER.impulseDur * 0.25))
      impEnv = att * decay * tailFade
    else
      HYPER.impulseAge = 0
      HYPER.impulseStr = 0
      HYPER.impulseCenter = 0
    end
  end

  local cfg = charConfig()
  if not hud or not cfg.vignettes or not cfg.hyperHdr then
    HYPER.lastOrganicPeak = 0
    HYPER.hideAll(false)
    return
  end

  local sw = safeNum(UIParent and try(UIParent.GetWidth, UIParent), 1440)
  local sh = safeNum(UIParent and try(UIParent.GetHeight, UIParent), 900)
  HYPER.syncLayout(sw, sh)
  if HYPER._rogueInnerTex then
    for _, sKey in ipairs({ "top", "bottom" }) do
      local t = HYPER.inner and HYPER.inner[sKey]
      if t then
        t:SetTexture(WHITE)
        try(t.SetTexCoord, t, 0, 1, 0, 1)
      end
    end
    HYPER._rogueInnerTex = false
    HYPER.lastW, HYPER.lastH = 0, 0
    HYPER.syncLayout(sw, sh)
  end

  for _, side in ipairs(EDGE_SIDES) do
    local e = HYPER.edges[side]
    e.r, e.g, e.b, e.a, e.rimA, e.boost = 0, 0, 0, 0, 0, 0
  end

  local blend = HYPER.blendEdge
  local p = state.perim
  local pTag = p and p.tag or nil
  local pA = p and p.alpha or 0
  local pSA = p and p.salpha or 0
  local pMaxA = max(pA, pSA)
  local hasWrathRel = state.wrathReleaseAge >= 0 and state.wrathReleaseAge < 1.52
  local hasPomRel = state.pomReleaseAge >= 0 and state.pomReleaseAge < 1.38
  local skipFlashBase = (pTag == "flash") and ((hasPomRel and state.pomReleaseAge < 0.75) or (hasWrathRel and state.wrathReleaseAge < 0.75))

  -- Layer 1: Base perimeter states (split-school & braided Troll Berserking / Overdrive / HU3+AP)
  if pMaxA > 0.004 and not skipFlashBase then
    if pTag == "berserking" then
      local bWaveA = 0.86 + 0.14 * sin(state.clock * 4.2)
      local bWaveB = 0.86 + 0.14 * sin(state.clock * 4.2 + pi)
      blend("left",   0.98, 0.14, 0.12, pA * bWaveA, 1, 0)
      blend("bottom", 0.98, 0.14, 0.12, pA * bWaveA, 1, 0)
      blend("right",  0.14, 0.98, 0.42, pA * bWaveB, 1, 0)
      blend("top",    0.14, 0.98, 0.42, pA * bWaveB, 1, 0)
    elseif pTag == "overdrive" then
      local sa = pSA > 0.004 and pSA or pA
      blend("left",   0.96, 0.30, 1.00, pA, 1, 0)
      blend("top",    0.96, 0.30, 1.00, pA, 1, 0)
      blend("right",  0.98, 0.16, 0.14, sa, 1, 0)
      blend("bottom", 0.14, 0.98, 0.42, sa, 1, 0)
    elseif pTag == "heatingUp" and (state.arcanePower or state.overdrive or p.isDual) then
      local lr = state.overdrive and 0.96 or (p.isDual and p.sr or 0.84)
      local lg = state.overdrive and 0.30 or (p.isDual and p.sg or 0.38)
      local lb = state.overdrive and 1.00 or (p.isDual and p.sb or 1.00)
      local la = pSA > 0.004 and pSA or pA
      blend("left",   lr,   lg,   lb,   la, 1, 0)
      blend("right",  1.00, 0.78, 0.16, pA, 1, 0)
      blend("top",    1.00, 0.78, 0.16, pA, 1, 0)
      blend("bottom", 1.00, 0.78, 0.16, pA, 1, 0)
    else
      for _, side in ipairs(EDGE_SIDES) do
        local isLR = side == "left" or side == "right"
        if isLR and p.isDual then
          blend(side, p.sr, p.sg, p.sb, pSA, 1, 0)
        else
          blend(side, p.r, p.g, p.b, pA, 1, 0)
        end
      end
    end
  elseif (state.berserkVis or 0) > 0.01 and not state.overdrive and not skipFlashBase then
    local bv = state.berserkVis * 0.72 * m
    local bWaveA = 0.86 + 0.14 * sin(state.clock * 4.2)
    local bWaveB = 0.86 + 0.14 * sin(state.clock * 4.2 + pi)
    blend("left",   0.98, 0.14, 0.12, bv * bWaveA, 1, 0)
    blend("bottom", 0.98, 0.14, 0.12, bv * bWaveA, 1, 0)
    blend("right",  0.14, 0.98, 0.42, bv * bWaveB, 1, 0)
    blend("top",    0.14, 0.98, 0.42, bv * bWaveB, 1, 0)
  end

  -- Layer 2: Arcane Wrath R8b Cast Wind-Up (electric-violet -> magenta ramp; cools on mid-cast cancel)
  if state.wrathWindupAlpha > 0.004 then
    local wp = clamp01(state.wrathProg)
    local cu = clamp01(state.wrathCancelU)
    local wr = lerp(lerp(0.68, 0.92, wp), 0.48, cu * 0.55)
    local wg = lerp(lerp(0.20, 0.38, wp), 0.46, cu * 0.55)
    local wb = lerp(1.00, 0.76, cu * 0.55)
    local wa = state.wrathWindupAlpha * (0.42 + 0.56 * wp) * m
    for _, side in ipairs(EDGE_SIDES) do
      blend(side, wr, wg, wb, wa, 1, wa * 0.08)
    end
  end

  -- Layer 3: Arcane Wrath & PoM R9 Release Flash + Forward Target Pulse Tail
  local wrEnv = state.wrathReleaseFlashEnv or 0
  local pmEnv = state.pomReleaseFlashEnv or 0
  if hasPomRel then
    local tail = state.pomReleaseAge < 1.35 and (((1 - state.pomReleaseAge / 1.35) ^ 1.5) * 0.36) or 0
    local pa = clamp01(max(pmEnv * 0.98, tail)) * m
    if pa > 0.004 then
      local ib = pmEnv * 0.18
      blend("top",    1.00, 0.84, 0.22, pa, 1, ib)
      blend("right",  1.00, 0.84, 0.22, pa, 1, ib)
      blend("bottom", 0.86, 0.32, 1.00, pa, 1, ib)
      blend("left",   0.86, 0.32, 1.00, pa, 1, ib)
    end
  elseif hasWrathRel then
    local tail = state.wrathReleaseAge < 1.10 and (((1 - state.wrathReleaseAge / 1.10) ^ 1.5) * 0.34) or 0
    local wa = clamp01(max(wrEnv * 0.96, tail)) * m
    if wa > 0.004 then
      local ib = wrEnv * 0.16
      for _, side in ipairs(EDGE_SIDES) do
        blend(side, 0.92, 0.44, 1.00, wa, 1, ib)
      end
    end
  end

  -- Layer 4: Directional Left/Right Build-Up Hints (even with zero full-room proc active!)
  if state.abStacks >= 3 and (state.abVis or 0) > 0.05 then
    local vis = state.abVis
    local lr, lg, lb, la
    if state.abLowWarn then
      local hz = state.abUrgent and 9.0 or 4.6
      local pw = 0.5 + 0.5 * sin(state.clock * hz)
      if state.abUrgent then
        lr, lg, lb = 1.00, 0.42, 0.20
        la = vis * (0.46 + 0.22 * pw) * m
      else
        lr, lg, lb = 1.00, 0.72, 0.16
        la = vis * (0.36 + 0.16 * pw) * m
      end
    else
      lr, lg, lb = 0.74, 0.32, 1.00
      la = vis * (state.abStacks >= 4 and 0.44 or 0.28) * m
    end
    blend("left",   lr, lg, lb, la,        1, 0)
    blend("top",    lr, lg, lb, la * 0.26, 1, 0)
    blend("bottom", lr, lg, lb, la * 0.26, 1, 0)
  end
  if (state.heatingUp == 1 or state.heatingUp == 2) and (state.huVis or 0) > 0.05 then
    local ra = state.huVis * (state.heatingUp == 2 and 0.44 or 0.24) * m
    blend("right",  1.00, 0.54, 0.12, ra,        1, 0)
    blend("bottom", 1.00, 0.54, 0.12, ra * 0.28, 1, 0)
  end
  if state.revelation then
    local rp = 0.86 + 0.14 * sin(state.clock * 4.4)
    local hasMajor = state.fastPyroReady or state.arcanePower or state.berserking or state.overdrive
    local ta = (hasMajor and 0.16 or 0.34) * rp * m
    blend("top",   1.00, 0.88, 0.34, ta,        1, 0)
    blend("left",  1.00, 0.88, 0.34, ta * 0.22, 1, 0)
    blend("right", 1.00, 0.88, 0.34, ta * 0.22, 1, 0)
  end

  -- Layer 5: High-Punch Transient Combat Impulses (0.03s fast attack -> smooth exponential decay)
  if impEnv > 0.003 and HYPER.impulseStr > 0 then
    local impA = impEnv * HYPER.impulseStr * m
    local rimFac = HYPER.impulseIsAura and V5.smoothstep(0.018, 0.048, HYPER.impulseAge) or 1.0
    local ib = impEnv * HYPER.impulseStr * 0.16
    local r1, g1, b1 = HYPER.impulseR, HYPER.impulseG, HYPER.impulseB
    local r2 = HYPER.impulseR2 or r1
    local g2 = HYPER.impulseG2 or g1
    local b2 = HYPER.impulseB2 or b1
    if HYPER.impulseSideBias == "left" then
      blend("left",   r1, g1, b1, impA,        rimFac, ib)
      blend("top",    r1, g1, b1, impA * 0.48, rimFac, ib * 0.5)
      blend("bottom", r1, g1, b1, impA * 0.48, rimFac, ib * 0.5)
      blend("right",  r2, g2, b2, impA * 0.24, rimFac, ib * 0.25)
    elseif HYPER.impulseSideBias == "right" then
      blend("right",  r1, g1, b1, impA,        rimFac, ib)
      blend("top",    r1, g1, b1, impA * 0.48, rimFac, ib * 0.5)
      blend("bottom", r1, g1, b1, impA * 0.48, rimFac, ib * 0.5)
      blend("left",   r2, g2, b2, impA * 0.24, rimFac, ib * 0.25)
    elseif HYPER.impulseSideBias == "top" then
      blend("top",    r1, g1, b1, impA,        rimFac, ib)
      blend("left",   r1, g1, b1, impA * 0.42, rimFac, ib * 0.45)
      blend("right",  r1, g1, b1, impA * 0.42, rimFac, ib * 0.45)
      blend("bottom", r2, g2, b2, impA * 0.16, rimFac, ib * 0.15)
    else
      blend("top",    r1, g1, b1, impA, rimFac, ib)
      blend("left",   r1, g1, b1, impA, rimFac, ib)
      blend("bottom", r2, g2, b2, impA, rimFac, ib)
      blend("right",  r2, g2, b2, impA, rimFac, ib)
    end
  end

  -- Layer 6: Ban boxy WHITE8x8 screen-wall rectangles (hyperRim, HYPER.zone, HYPER.inner stay hidden);
  -- weave rich saturated outer-border HyperHDR LED color seamlessly into organic border-straddling plumes!
  local lvl = cfg.hyperHdrLevel or "punchy"
  local hScale = HYPER.LEVEL_SCALE[lvl] or 1.15
  local sideCols = {}
  local anyLit = false
  local activeMajor = (state.berserkVis or 0) > 0.08 or (state.wrathWindupAlpha or 0) > 0.08
    or (state.perim and (state.perim.alpha or 0) > 0.08)
  local depthFactor = activeMajor and 0.42 or 0.76
  HYPER.lastOrganicPeak = 0
  for _, side in ipairs(EDGE_SIDES) do
    if hyperRim and hyperRim[side] then hyperRim[side]:SetAlpha(0); hyperRim[side]:Hide() end
    if HYPER.zone and HYPER.zone[side] then HYPER.zone[side]:SetAlpha(0); HYPER.zone[side]:Hide() end
    if HYPER.inner and HYPER.inner[side] then HYPER.inner[side]:SetAlpha(0); HYPER.inner[side]:Hide() end
    local e = HYPER.edges[side]
    if e and e.a > 0.004 then
      anyLit = true
      local br, bg, bb = boostHyper(e.r, e.g, e.b)
      local ea = clamp01(e.a * depthFactor * hScale)
      if ea > HYPER.lastOrganicPeak then HYPER.lastOrganicPeak = ea end
      sideCols[side] = { br, bg, bb, ea }
    else
      sideCols[side] = { 0, 0, 0, 0 }
    end
  end
  HYPER.lastOrganicSides = sideCols
  if anyLit then
    -- Border-straddling organic plumes (pushFrac = -0.14 hugs HyperHDR's outer LED capture zone while inner silhouette stays billowing!)
    V5.drawOrganicVeil(6, sw, sh, sideCols, nil, 0.86, -0.14, 0.62, 0.52)
  end

  -- Layer 7: Center 5-LED Ring (V5.airglowTex) Synergy (strictly capped by hyperHdrLevel, 0 when idle!)
  local flashEnv = max(wrEnv, pmEnv)
  local impCenter = impEnv * (HYPER.impulseCenter or 0)
  local agCap = HYPER.AIRGLOW_CAP[lvl] or 0.105
  local agMul = HYPER.AIRGLOW_MUL[lvl] or 1.15
  local mCap = min(1.25, m)
  local agA = 0
  local agR, agG, agB = 0.88, 0.64, 1.00
  if flashEnv > 0.004 then
    agA = min(agCap, flashEnv * 0.072 * agMul * mCap)
    if pmEnv >= wrEnv and pmEnv > 0.004 then
      agR, agG, agB = 1.00, 0.82, 0.44
    else
      agR, agG, agB = 0.90, 0.54, 1.00
    end
    state.wrathAirglowAlpha = agA
  end
  if impCenter > 0.01 then
    local iAg = min(agCap, impCenter * 0.085 * agMul * mCap)
    if iAg > agA then
      agA = iAg
      agR, agG, agB = boostHyper(HYPER.impulseR, HYPER.impulseG, HYPER.impulseB)
    end
  end
  HYPER.lastAirglowAlpha = agA
  if V5.airglowTex then
    if agA > 0.003 then
      V5.airglowTex:SetVertexColor(agR, agG, agB, 1)
      V5.airglowTex:SetAlpha(agA)
      V5.airglowTex:Show()
    else
      V5.airglowTex:SetAlpha(0)
      V5.airglowTex:Hide()
    end
  end
end

-- Profile-specific 125-LED HyperHDR compositor (seamless split horizontal bars via JuiceEdgeMist + ultrawide flank clamp + exact center-cap enforcement)
function HYPER.renderProfile(pf, m)
  local cfg = charConfig()
  if not hud or not cfg.vignettes or not cfg.hyperHdr or not pf then
    HYPER.hideAll(false)
    return
  end
  local sw = safeNum(UIParent and try(UIParent.GetWidth, UIParent), 1440)
  local sh = safeNum(UIParent and try(UIParent.GetHeight, UIParent), 900)
  HYPER.syncLayout(sw, sh)

  -- Ultrawide (sw/sh >= 2.1) flank extension clamped strictly outside safeCenterHalfX + 48
  local isUltrawide = (sh > 0) and ((sw / sh) >= 2.1)
  local maxFlank = max(80, floor(sw * 0.5) - 125 - 48)
  local iLR = isUltrawide and min(floor(sw * 0.39), maxFlank) or min(floor(sw * 0.28), maxFlank)
  if HYPER.inner then
    if HYPER.inner.left  then HYPER.inner.left:SetWidth(iLR) end
    if HYPER.inner.right then HYPER.inner.right:SetWidth(iLR) end
  end

  local lvl = cfg.hyperHdrLevel or "punchy"
  local hScale = HYPER.LEVEL_SCALE[lvl] or 1.15
  local agCap = HYPER.AIRGLOW_CAP[lvl] or 0.105

  local function applyHBar(tex, side, cL, cR, alpha, useMist)
    if not tex or alpha <= 0.003 then
      if tex then tex:SetAlpha(0); tex:Hide() end
      return
    end
    local rL, gL, bL = boostHyper(cL[1], cL[2], cL[3])
    local rR, gR, bR = boostHyper(cR[1], cR[2], cR[3])
    if useMist then
      local mistPath = MEDIA .. "JuiceEdgeMist"
      if tex._boundPath ~= mistPath or not HYPER._rogueInnerTex then
        tex:SetTexture(mistPath)
        tex._boundPath = mistPath
      end
      local uv = (side == "top") and V5.MIST_UV_TOP or V5.MIST_UV_BOT
      try(tex.SetTexCoord, tex, uv[1], uv[2], uv[3], uv[4], uv[5], uv[6], uv[7], uv[8])
      try(tex.SetGradient, tex, "HORIZONTAL", makeColor(rL, gL, bL, clamp01(alpha)), makeColor(rR, gR, bR, clamp01(alpha)))
      tex:SetAlpha(1)
      tex:Show()
      HYPER._rogueInnerTex = true
    else
      local mr, mg, mb = (rL + rR) * 0.5, (gL + gR) * 0.5, (bL + bR) * 0.5
      applyRimStrip(tex, side, mr, mg, mb, alpha)
    end
  end

  local topL = pf.topL or pf.left or { 0.22, 0.20, 0.41 }
  local topR = pf.topR or pf.right or topL
  local botL = pf.botL or pf.left or topL
  local botR = pf.botR or pf.right or topR
  local leftC = pf.left or topL
  local rightC = pf.right or topR
  local leftA = clamp01((pf.leftA or pf.alpha or 0) * (m or 1))
  local rightA = clamp01((pf.rightA or pf.alpha or 0) * (m or 1))
  local topA = clamp01((pf.topA or pf.alpha or 0) * (m or 1))
  local botA = clamp01((pf.botA or pf.alpha or 0) * (m or 1))
  local ib = (pf.innerBoost or 0) * min(1.35, hScale)

  local lBr, lBg, lBb = boostHyper(leftC[1], leftC[2], leftC[3])
  local rBr, rBg, rBb = boostHyper(rightC[1], rightC[2], rightC[3])
  applyRimStrip(hyperRim.left,    "left",   lBr, lBg, lBb, clamp01(leftA  * 0.88 * hScale))
  applyRimStrip(HYPER.zone.left,  "left",   lBr, lBg, lBb, clamp01(leftA  * 0.56 * hScale))
  applyRimStrip(HYPER.inner.left, "left",   lBr, lBg, lBb, clamp01(min(0.38, leftA  * 0.24 * hScale + ib)))

  applyRimStrip(hyperRim.right,    "right", rBr, rBg, rBb, clamp01(rightA * 0.88 * hScale))
  applyRimStrip(HYPER.zone.right,  "right", rBr, rBg, rBb, clamp01(rightA * 0.56 * hScale))
  applyRimStrip(HYPER.inner.right, "right", rBr, rBg, rBb, clamp01(min(0.38, rightA * 0.24 * hScale + ib)))

  applyHBar(hyperRim.top,    "top",    topL, topR, clamp01(topA * 0.88 * hScale), false)
  applyHBar(HYPER.zone.top,  "top",    topL, topR, clamp01(topA * 0.56 * hScale), false)
  applyHBar(HYPER.inner.top, "top",    topL, topR, clamp01(min(0.38, topA * 0.24 * hScale + ib)), true)

  applyHBar(hyperRim.bottom,    "bottom", botL, botR, clamp01(botA * 0.88 * hScale), false)
  applyHBar(HYPER.zone.bottom,  "bottom", botL, botR, clamp01(botA * 0.56 * hScale), false)
  applyHBar(HYPER.inner.bottom, "bottom", botL, botR, clamp01(min(0.38, botA * 0.24 * hScale + ib)), true)

  local cFrac = clamp01(pf.centerFrac or 0)
  local cEnv = clamp01(pf.centerEnv or 0)
  local agA = 0
  if cFrac > 0.001 and cEnv > 0.001 then
    agA = min(agCap, agCap * cFrac * cEnv)
  end
  HYPER.lastAirglowAlpha = agA
  if V5.airglowTex then
    if agA > 0.002 then
      local cr, cg, cb = boostHyper(pf.centerR or 0.85, pf.centerG or 0.95, pf.centerB or 1.0)
      V5.airglowTex:SetVertexColor(cr, cg, cb, 1)
      V5.airglowTex:SetAlpha(agA)
      V5.airglowTex:Show()
    else
      V5.airglowTex:SetAlpha(0)
      V5.airglowTex:Hide()
    end
  end
end

local function triggerEdgeFlash(r, g, b, dur, alpha, kind)
  if not charConfig().enabled then return end
  state.edgeFlashR = r or 1
  state.edgeFlashG = g or 0.7
  state.edgeFlashB = b or 0.2
  state.edgeFlashDur = dur or 0.45
  state.edgeFlashT = state.edgeFlashDur
  state.edgeFlashA = alpha or 0.68
  state.edgeFlashKind = kind or ((b or 0) > (r or 0) * 0.72 and "arcane" or "fire")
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
    HYPER.pulse(0.86, 0.62, 1.00, 0.72, 0.36, nil, nil, nil, 0.25, { isAura = true })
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
  state.pomSnapT = 0.42
  if fromAudition then state.auditionPomEnd = nowTime() + 4.5 end
  if not was or fromAudition then
    playCue("pom")
    addBurst("spellWave", { dur = 0.42, x = -216, y = 48, size = 108, r = 1.0, g = 0.82, b = 0.52, alpha = 0.52, spin = -2.4, sparks = 5 })
    addBurst("spellWave", { dur = 0.42, x = 216, y = 48, size = 108, r = 1.0, g = 0.82, b = 0.52, alpha = 0.52, spin = 2.4, sparks = 5 })
    impulseRecoil(0, 0, 1.3)
  end
  wakeHud()
end

local function onPomSpend()
  if not state.pom then return end
  state.pom = false
  state.auditionPomEnd = 0
  state.pomSnapT = 0.36
  addBurst("spellWave", { dur = 0.48, x = 0, y = -138, size = 166, r = 1.0, g = 0.84, b = 0.58, alpha = 0.82, spin = 2.8, sparks = 10 })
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
  local wasOverdrive = state.overdrive
  state.arcanePower = true
  state.apDuration = dur
  state.apStart = expT - dur
  state.apEnd = expT
  state.apRemaining = expT - t
  state.apIntensify = state.apRemaining <= 3.0
  updateOverdriveFlag()
  if fromAudition then state.auditionApEnd = expT end
  if not was or fromAudition then
    if state.overdrive and (not wasOverdrive or fromAudition) then
      playCue("overdrive")
    else
      playCue("arcanePower")
    end
    local r = state.overdrive and 0.98 or 0.72
    local g = state.overdrive and 0.22 or 0.36
    local b = state.overdrive and 0.76 or 1.0
    addBurst("periphArcane", { dur = 0.55, x = 0, y = -135, size = 160, r = r, g = g, b = b, alpha = 0.72, spin = 1.5, sparks = 10 })
    if state.overdrive then
      HYPER.pulse(0.96, 0.30, 1.00, 0.96, 0.52, 0.98, 0.16, 0.14, 0.80, { isAura = true })
    else
      HYPER.pulse(0.84, 0.36, 1.00, 0.86, 0.45, nil, nil, nil, 0.45, { isAura = true })
    end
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
  local wasOverdrive = state.overdrive
  state.berserking = true
  state.berserkDuration = dur
  state.berserkEnd = expT
  state.berserkRemaining = expT - t
  updateOverdriveFlag()
  if fromAudition then state.auditionBerserkEnd = expT end
  if not was or fromAudition then
    if state.overdrive and not wasOverdrive and not fromAudition then
      playCue("overdrive")
    end
    addBurst("periphArcane", {
      dur = 0.48, x = 0, y = -135, size = 148,
      r = state.overdrive and 0.98 or 1.0,
      g = state.overdrive and 0.24 or 0.42,
      b = state.overdrive and 0.72 or 0.16,
      alpha = 0.70, spin = -1.8, sparks = 8,
    })
    if state.overdrive then
      HYPER.pulse(0.96, 0.30, 1.00, 0.96, 0.52, 0.14, 0.98, 0.42, 0.80, { isAura = true })
    else
      HYPER.pulse(0.98, 0.14, 0.12, 0.90, 0.48, 0.14, 0.98, 0.42, 0.50, { isAura = true })
    end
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
    V5.updateAbWarnState()
    if fromAudition then state.auditionAbEnd = expT end
    if stacks > prev or fromAudition then
      for idx = max(1, prev + 1), stacks do
        state.abGainAge[idx] = 0
      end
      if fromAudition and state.abGainAge[stacks] then state.abGainAge[stacks] = 0 end
      state.abPulseT = 0.36
      state.abPressDur = 0.36
      state.abPressT = 0.36
      if stacks == 4 and (prev < 4 or fromAudition) then
        playCue("ab4Overcharge")
        HYPER.pulse(0.84, 0.30, 1.00, 0.82, 0.40, nil, nil, nil, 0.20, { sideBias = "left", isAura = true })
      end
      local isOrg = charConfig().style == "organic"
      local pipX, pipY
      if isOrg then
        local node = V5.ARCANE_ORBS[stacks] or V5.ARCANE_ORBS[1]
        pipX, pipY = node.x, node.y
      else
        pipX, pipY = -96 + (stacks - 1) * 22, -184
      end
      addBurst("spellWave", {
        dur = 0.32, x = pipX, y = pipY, size = stacks == 4 and 84 or 56,
        r = stacks == 4 and 1.0 or 0.86, g = stacks == 4 and 0.50 or 0.42, b = 1.0,
        alpha = 0.82, spin = 3.2, sparks = stacks == 4 and 6 or 3,
      })
    end
    updateManaHeatFlag()
    wakeHud()
  else
    state.abAuraDriven = false
    state.abEnd = 0
    state.abRemaining = 0
    V5.updateAbWarnState()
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
      state.firePressDur = 0.38
      state.firePressT = 0.38
      for idx = max(1, prev + 1), stacks do
        state.huGainAge[idx] = 0
      end
      if fromAudition and state.huGainAge[stacks] then state.huGainAge[stacks] = 0 end
      local isOrg = charConfig().style == "organic"
      local px, py
      if isOrg then
        local node = V5.FIRE_ORBS[stacks] or V5.FIRE_ORBS[1]
        px, py = node.x, node.y
      else
        px, py = 42 + (stacks - 1) * 26, -184
      end
      if stacks >= 3 then
        playCue("fastPyro")
        addBurst("fireIgnite", {
          dur = 0.44, x = px, y = py, size = 112,
          r = 1.0, g = 0.82, b = 0.24, alpha = 0.92, spin = 1.6, sparks = 8,
        })
        triggerEdgeFlash(1.0, 0.70, 0.18, 0.44, 0.74, "fire")
        HYPER.pulse(1.00, 0.78, 0.16, 0.92, 0.48, nil, nil, nil, 0.75, { isAura = true })
        impulseRecoil(0, -48, 1.4)
      else
        addBurst("fireIgnite", {
          dur = 0.30, x = px, y = py, size = 62,
          r = 1.0, g = 0.64, b = 0.18, alpha = 0.84, spin = -2.4, sparks = 4,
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
  state.mbSparkT = 0.42
  if not was or fromAudition then state.mbAge = 0 end
  local expT = safeNum(expirationTime, 0)
  if expT <= t then expT = t + (fromAudition and 5.0 or 15.0) end
  state.mbEnd = expT
  state.mbRemaining = max(0, expT - t)
  if fromAudition then state.auditionMbEnd = expT end
  if not was or fromAudition then
    playCue("missileBarrage")
    addBurst("spellWave", {
      dur = 0.44, x = -210, y = -8, size = 112, r = 0.28, g = 0.90, b = 1.0, alpha = 0.66, spin = -2.6, sparks = 6,
    })
    addBurst("spellWave", {
      dur = 0.44, x = 210, y = -8, size = 112, r = 0.28, g = 0.90, b = 1.0, alpha = 0.66, spin = 2.6, sparks = 6,
    })
    if not state.fastPyroReady then
      triggerEdgeFlash(0.24, 0.88, 1.0, 0.38, 0.66, "arcane")
    end
    HYPER.pulse(0.24, 0.92, 1.00, 0.84, 0.42, 0.76, 0.38, 1.00, 0.35, { isAura = true })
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

function V5.onRevelationGain(expirationTime, fromAudition)
  if not charConfig().enabled then return end
  local t = nowTime()
  local was = state.revelation
  state.revelation = true
  if not was or fromAudition then state.revelationAge = 0 end
  local expT = safeNum(expirationTime, 0)
  if fromAudition and expT <= t then expT = t + 4.5 end
  state.revelationEnd = expT
  state.revelationRemaining = expT > t and max(0, expT - t) or 0
  if fromAudition then state.auditionRevelationEnd = expT > t and expT or (t + 4.5) end
  if not was or fromAudition then
    -- Visual-only notification (no audio chime hijack)
    addBurst("revelationStar", {
      dur = 0.44, x = 0, y = 158, size = 118,
      r = 1.00, g = 0.92, b = 0.52, alpha = 0.86, spin = 1.6, sparks = 8,
    })
    HYPER.pulse(1.00, 0.88, 0.34, 0.72, 0.45, nil, nil, nil, 0.35, { sideBias = "top", isAura = true })
    impulseRecoil(0, 0, 0.9)
  end
  wakeHud()
end

function V5.onRevelationSpend()
  if not state.revelation then return end
  state.revelation = false
  state.revelationEnd = 0
  state.revelationRemaining = 0
  state.auditionRevelationEnd = 0
  addBurst("revelationStar", {
    dur = 0.34, x = 0, y = 158, size = 104,
    r = 1.00, g = 0.96, b = 0.72, alpha = 0.82, spin = -2.2, sparks = 8,
  })
  impulseRecoil(0, 0, 0.8)
  wakeHud()
end

function V5.onRevelationEnd()
  if not state.revelation then return end
  state.revelation = false
  state.revelationEnd = 0
  state.revelationRemaining = 0
  state.auditionRevelationEnd = 0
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
  HYPER.pulse(1.00, 0.64, 0.12, isIgniteOrImpact and 0.60 or 0.84, isIgniteOrImpact and 0.26 or 0.38, nil, nil, nil, isIgniteOrImpact and 0.25 or 0.65)
  wakeHud()
end

local function onFlamestrikeRelease()
  if not charConfig().enabled then return end
  state.flamestrikeBurstCount = state.flamestrikeBurstCount + 1
  state.firePressDur = 0.42
  state.firePressT = 0.42
  playCue("fireRelease")
  -- Flanking upward fiery pillar blooms + organic spell wave plume on the side periphery (100% open center!)
  addBurst("flamestrikePillar", {
    dur = 0.62, x = -158, y = -58, size = 152,
    r = 1.0, g = 0.48, b = 0.10, alpha = 0.92, spin = 1.4, sparks = 8,
  })
  addBurst("flamestrikePillar", {
    dur = 0.62, x = 158, y = -58, size = 152,
    r = 1.0, g = 0.48, b = 0.10, alpha = 0.92, spin = -1.4, sparks = 8,
  })
  addBurst("spellWave", {
    dur = 0.46, x = 0, y = -135, size = 156,
    r = 1.0, g = 0.56, b = 0.14, alpha = 0.78, spin = 2.4, sparks = 8,
  })
  triggerEdgeFlash(1.0, 0.48, 0.14, 0.50, 0.78, "fire")
  HYPER.pulse(1.00, 0.52, 0.10, 0.88, 0.48, 1.00, 0.72, 0.16, 0.55)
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
  local cr = lerp(0.76, 0.42, wFrac)
  local cg = lerp(0.42, 0.80, wFrac)
  local cb = 1.0
  -- Whisper-translucent rotating organic rune-wave ripple strictly capped <= 0.28 center alpha!
  addBurst("arcaneExplosion", {
    dur = 0.36, x = 0, y = 0, size = 250 + state.aeWave * 10,
    r = cr, g = cg, b = cb,
    alpha = 0.20 + wFrac * 0.06,
    rot = rot, spin = 0.6, sparks = 4 + state.aeWave, wave = state.aeWave,
  })
  triggerEdgeFlash(lerp(0.70, 0.36, wFrac), lerp(0.36, 0.76, wFrac), 1.0, 0.32, 0.56 + wFrac * 0.14, "arcane")
  HYPER.pulse(cr, cg, cb, 0.72 + wFrac * 0.18, 0.32, 0.56, 0.34, 1.00, 0.30)
  impulseRecoil(0, 0, 0.55)
  wakeHud()
end

local function onPivotShimmer()
  if not charConfig().enabled then return end
  state.pivotCount = state.pivotCount + 1
  playCue("stopcastPivot")
  addBurst("spellWave", {
    dur = 0.28, x = 0, y = -135, size = 104,
    r = 0.46, g = 0.90, b = 1.0, alpha = 0.68, spin = -2.8, sparks = 5,
  })
  HYPER.pulse(0.62, 0.86, 1.00, 0.62, 0.18, 0.80, 0.52, 1.00, 0)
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
  HYPER.pulse(1.00, 0.12, 0.10, 0.92, 0.42, nil, nil, nil, 0.45)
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
    HYPER.pulse(1.00, 0.12, 0.10, 0.88, 0.42, nil, nil, nil, 0.40)
  else
    state.rapidRegenDoneT = 1.35
    addBurst("periphArcane", {
      dur = 0.58, x = 0, y = -142, size = 168, r = 0.16, g = 0.96, b = 0.46, alpha = 0.82, spin = 1.4, sparks = 10,
    })
    triggerEdgeFlash(0.10, 0.94, 0.42, 0.48, 0.58)
    HYPER.pulse(0.14, 0.98, 0.44, 0.76, 0.46, nil, nil, nil, 0.30)
    impulseRecoil(0, 0, 1.5)
  end
  wakeHud()
end

local spellCooldownRemaining

local function onCastRelease(spellName, isInstant)
  if not charConfig().enabled then return end
  state.castActive = false
  state.castProgress = 0
  state.auditionCastEnd = 0
  if not isInstant then state.castSpell = nil end
  if state.revelation and spellName and V5.DIRECT_SPELLS[spellName] then
    V5.onRevelationSpend()
  end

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
    local hadPom = state.pom and true or false
    local big = hadPom or state.arcanePower or state.overdrive
    state.wrathWindupAlpha = 0
    state.wrathCancelling = false
    state.wrathCancelU = 0
    state.wrathZVel = 0
    if hadPom then
      state.pomReleaseAge = 0
      state.pomReleaseFlashEnv = V5.computeSoftFlashEnv(0.01, 0.44, 0.17)
      state.castReleaseFlashKind = "pom"
    else
      state.wrathReleaseAge = 0
      state.wrathReleaseFlashEnv = V5.computeSoftFlashEnv(0.01, 0.38, 0.14)
      state.castReleaseFlashKind = "wrath"
    end
    state.castReleaseFlashT = state.castReleaseFlashDur
    onArcaneBlastUpdate(0, 0, false, false)
    state.abPressDur = 0.40
    state.abPressT = 0.40
    playCue("crit")
    addBurst("spellWave", {
      dur = big and 0.60 or 0.50, x = 0, y = -135,
      size = big and 205 or 172,
      r = 0.94, g = 0.68, b = 1.0,
      alpha = 0.94, spin = 2.8, sparks = big and 14 or 10,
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
    triggerEdgeFlash(0.94, 0.68, 1.0, 0.50, big and 0.82 or 0.66, "arcane")
    if hadPom then onPomSpend() end
    wakeHud()
    return
  end

  if spellName == "Arcane Blast" then
    state.abPressDur = 0.36
    state.abPressT = 0.36
    if not state.abAuraDriven then
      onArcaneBlastUpdate(min(4, state.abStacks + 1), nowTime() + 8.0, false, false)
    end
    addBurst("spellWave", {
      dur = 0.32, x = -165, y = 18, size = 104,
      r = 0.88, g = 0.48, b = 1.0, alpha = 0.78, spin = 2.4, sparks = state.overdrive and 8 or 5,
    })
    impulseRecoil(0, -34, 0.9)
    if isInstant and state.pom then onPomSpend() end
    wakeHud()
    return
  end

  if spellName == "Arcane Barrage" then
    state.abPressDur = 0.36
    state.abPressT = 0.36
    onArcaneBlastUpdate(0, 0, false, false)
    addBurst("spellWave", { dur = 0.40, x = -165, y = 0, size = 132, r = 0.78, g = 0.48, b = 1.0, alpha = 0.82, spin = 2.6, sparks = 8 })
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
    if isFireBlast then
      local tNow = nowTime()
      local cdRem = spellCooldownRemaining and spellCooldownRemaining("Fire Blast") or 0
      state.fireBlastOnCd = true
      state.fireBlastCdEnd = tNow + (cdRem > 1.5 and cdRem or 6.5)
      state.fireBlastCdLocal = true
    end
    state.firePressDur = (isPyro or isFireBlast) and 0.40 or 0.34
    state.firePressT = state.firePressDur
    playCue("fireRelease")
    local fastPyro = isPyro and state.fastPyroReady
    if isPyro and state.heatingUp > 0 then
      onHeatingUpUpdate(0, 0, false)
    end
    addBurst("fireRelease", {
      dur = (isPyro or fastPyro) and 0.50 or 0.36,
      x = 165, y = 42,
      size = fastPyro and 156 or (isPyro and 136 or (isFireBlast and 104 or 110)),
      r = 1.0, g = isPyro and 0.80 or 0.66, b = 0.22,
      alpha = isPyro and 0.92 or 0.82,
      sparks = fastPyro and 12 or (isPyro and 8 or 5),
    })
    addBurst("spellWave", {
      dur = 0.32, x = 165, y = 26,
      size = isPyro and 132 or 96,
      r = 1.0, g = 0.68, b = 0.18, alpha = 0.78, spin = -2.8, sparks = 4,
    })
    if fastPyro then triggerEdgeFlash(1.0, 0.72, 0.18, 0.44, 0.76, "fire") end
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
  HYPER.pulse(1.00, 0.66, 0.14, 0.92, 0.46, 1.00, 0.42, 0.10, 0.78)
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
        local sid = safeNum(data.spellId, 0)
        if isSecret(data.spellId) then sawSecret = true end
        local isRev = (name and name:lower() == "revelation") or sid == 1248805
        if name or isRev then
          local apps = safeNum(data.applications, 0)
          if apps == 0 then apps = safeNum(data.charges, 0) end
          local entry = {
            stacks = apps,
            duration = safeNum(data.duration, 0),
            expirationTime = safeNum(data.expirationTime, 0),
            spellId = sid,
          }
          if name then
            found[name] = entry
            if logProbe then recordProbeAura(filter, name, apps) end
          end
          if isRev then
            found._revelation = entry
            if logProbe and not name then recordProbeAura(filter, "Revelation", apps) end
          end
        end
      end
    end
    return found, sawSecret
  end
  if type(UnitAura) == "function" then
    for i = 1, 40 do
      local name, _, apps, _, dur, expT, _, _, _, spellId = try(UnitAura, unit, i, filter)
      if name == nil and spellId == nil then break end
      if isSecret(name) then sawSecret = true end
      if isSecret(spellId) then sawSecret = true end
      local sname = safeStr(name)
      local sid = safeNum(spellId, 0)
      local isRev = (sname and sname:lower() == "revelation") or sid == 1248805
      if sname or isRev then
        local st = safeNum(apps, 0)
        local entry = {
          stacks = st,
          duration = safeNum(dur, 0),
          expirationTime = safeNum(expT, 0),
          spellId = sid,
        }
        if sname then
          found[sname] = entry
          if logProbe then recordProbeAura(filter, sname, st) end
        end
        if isRev then
          found._revelation = entry
          if logProbe and not sname then recordProbeAura(filter, "Revelation", st) end
        end
      end
    end
  end
  return found, sawSecret
end

local function scanPlayerAuras()
  if DUMMY.active then return false end
  local logAuras = probe.active and true or false
  local helpful, sawSecretH = readAuras("player", "HELPFUL", logAuras)
  local harmful, sawSecretD = readAuras("player", "HARMFUL", logAuras)
  local sawSecret = sawSecretH or sawSecretD
  if sawSecret then recordProbe("UNIT_AURA", true) end
  local t = nowTime()

  -- 1. Arcane Blast / Arcane Charge (scan BOTH HARMFUL and HELPFUL; never wipe on secret scan!)
  local ab = harmful["Arcane Blast"] or helpful["Arcane Blast"] or harmful["Arcane Charge"] or helpful["Arcane Charge"]
  if ab then
    local st = ab.stacks > 0 and ab.stacks or 1
    onArcaneBlastUpdate(st, ab.expirationTime, true, false)
  elseif state.abAuraDriven and state.auditionAbEnd <= t then
    if not sawSecret then
      onArcaneBlastUpdate(0, 0, false, false)
    else
      state.abAuraDriven = false
    end
  end

  -- 2. Heating Up / Warming Up (1..3) + Hot Streak / Pyroblast! fallback -> Fast 1.5s Pyroblast (#1 Priority!)
  local hs = helpful["Hot Streak"] or helpful["Pyroblast!"]
  local hu = helpful["Heating Up"] or helpful["Warming Up"] or harmful["Heating Up"] or harmful["Warming Up"]
  if hs then
    onHeatingUpUpdate(3, hs.expirationTime, false)
  elseif hu then
    local st = hu.stacks > 0 and hu.stacks or 1
    onHeatingUpUpdate(st, hu.expirationTime, false)
  elseif not sawSecret and state.heatingUp > 0 and not state.huGlowActive and state.auditionHuEnd <= t then
    onHeatingUpUpdate(0, 0, false)
  end

  -- 3. Missile Barrage (Priority #3)
  local mb = helpful["Missile Barrage"]
  if mb then
    onMissileBarrageGain(mb.expirationTime, false)
  elseif not sawSecret and state.missileBarrage and not state.mbGlowActive and state.auditionMbEnd <= t then
    onMissileBarrageEnd()
  end

  -- 4. Clearcasting
  if helpful["Clearcasting"] then
    onClearcastGain(false)
  elseif not sawSecret and state.clearcasting and state.auditionClearcastEnd <= t then
    onClearcastSpend()
  end

  -- 5. Presence of Mind
  if helpful["Presence of Mind"] then
    onPomGain(false)
  elseif not sawSecret and state.pom and state.auditionPomEnd <= t then
    onPomSpend()
  end

  -- 6. Arcane Power & Troll Berserking (Overdrive when stacked!)
  local ap = helpful["Arcane Power"]
  if ap then
    onArcanePowerGain(ap.duration, ap.expirationTime, false)
  elseif not sawSecret and state.arcanePower and state.auditionApEnd <= t then
    onArcanePowerEnd()
  end

  local bk = helpful["Berserking"]
  if bk then
    onBerserkingGain(bk.duration, bk.expirationTime, false)
  elseif not sawSecret and state.berserking and state.auditionBerserkEnd <= t then
    onBerserkingEnd()
  end

  -- 7. Enchant Weapon - Revelation (+100% Crit on next direct spell!)
  local rev = helpful._revelation or helpful["Revelation"]
  if rev then
    V5.onRevelationGain(rev.expirationTime, false)
  elseif not sawSecret and state.revelation and state.auditionRevelationEnd <= t then
    if state.castActive then V5.onRevelationSpend() else V5.onRevelationEnd() end
  end

  return sawSecret
end

spellCooldownRemaining = function(spellName)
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
  local tNow = nowTime()
  local fbRem = spellCooldownRemaining("Fire Blast")
  if fbRem > 0.2 then
    state.fireBlastOnCd = true
    state.fireBlastCdEnd = tNow + fbRem
  elseif state.fireBlastOnCd then
    if state.fireBlastCdLocal and state.fireBlastCdEnd > 0 and tNow < state.fireBlastCdEnd - 0.05 then
      -- Secret/0 cooldown API while local fallback CD is still ticking
    else
      state.fireBlastOnCd = false
      state.fireBlastCdEnd = 0
      state.fireBlastCdLocal = false
      if fighting then
        if state.heatingUp == 1 or state.heatingUp == 2 then
          onReadyGlint("fireBlastSynergy")
        else
          onReadyGlint("fireBlast")
        end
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
  if state.clearcasting or state.arcanePower or state.berserking or state.revelation then return true end
  if state.abStacks > 0 or state.heatingUp > 0 or state.missileBarrage then return true end
  if state.castActive or state.channelActive or state.pendingInterrupt then return true end
  if state.lowMana or state.lowHealth or state.rapidRegenNudge then return true end
  if state.edgeFlashT > 0 or state.rapidRegenDoneT > 0 or state.rapidRegenBrokenT > 0 then return true end
  if state.abPressT > 0 or state.firePressT > 0 or state.mbSparkT > 0 or state.pomSnapT > 0 then return true end
  if state.wrathWindupAlpha > 0.004 or state.wrathReleaseAge >= 0 or state.pomReleaseAge >= 0 or state.castReleaseFlashT > 0 or (state.berserkVis or 0) > 0.004 then return true end
  if state.interruptLabelT > 0 or state.aeWave > 0 then return true end
  if #state.bursts > 0 then return true end
  if abs(state.recoilX) > 0.04 or abs(state.recoilY) > 0.04 or abs(state.recoilVelX) > 0.4 or abs(state.recoilVelY) > 0.4 then return true end
  if abs(state.recoilScale) > 0.004 or abs(state.recoilScaleVel) > 0.04 then return true end
  if state.perim and (state.perim.alpha > 0.004 or state.perim.salpha > 0.004) then return true end
  if HYPER.impulseT > 0 then return true end
  if state.abVis > 0.005 or state.huVis > 0.005 then return true end
  if inCombat() and state.fireBlastOnCd and state.fireBlastCdLocal and state.fireBlastCdEnd > 0 then return true end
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

-- Multi-class profile registry & safe class dispatch (zero extra file-scope locals)
CJ.profiles = CJ.profiles or {}
CJ.previewClass = "auto"

function CJ.detectedClass()
  local _, cls = try(UnitClass, "player")
  if isSecret(cls) or type(cls) ~= "string" or cls == "" then return nil end
  return cls:upper()
end

function CJ.activeClass()
  if CJ.previewClass == "MAGE" or CJ.previewClass == "ROGUE" then
    return CJ.previewClass
  end
  local det = CJ.detectedClass()
  if det == nil then return "MAGE" end
  return det
end

function CJ.activeProfile()
  local cls = CJ.activeClass()
  if cls == "MAGE" then return nil end
  if CJ.profiles[cls] then return CJ.profiles[cls] end
  return false -- dormant class (e.g. WARRIOR)
end

function CJ.setPreviewClass(mode)
  if inCombat() then
    chatPrint("Cannot switch Combat Juice preview class while in combat.")
    return CJ.previewClass
  end
  local m = tostring(mode or "auto"):lower()
  if m == "rogue" then
    CJ.previewClass = "ROGUE"
  elseif m == "mage" then
    CJ.previewClass = "MAGE"
  else
    CJ.previewClass = "auto"
  end
  if DUMMY.active and CJ.stopDummy then CJ.stopDummy("Class preview changed — Practice Dummy exited.") end
  hidePerimeter()
  HYPER.hideAll(true)
  beginDraw()
  endDraw()
  if hud then hud:Hide() end
  CJ.syncEvents(true)
  if CJ.refreshPanel then CJ.refreshPanel() end
  return CJ.previewClass
end

local function stepAndDraw(dt)
  local cfg = charConfig()
  local prof = CJ.activeProfile()
  if not cfg.enabled or prof == false then
    hidePerimeter()
    HYPER.hideAll(true)
    beginDraw()
    endDraw()
    if hud then hud:Hide() end
    return
  end
  if type(prof) == "table" and prof.stepAndDraw then
    dt = min(max(dt or 0, 0), 0.1)
    state.clock = state.clock + dt
    prof.stepAndDraw(dt, cfg, intensityMult())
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
  if state.auditionRevelationEnd > 0 and t >= state.auditionRevelationEnd then V5.onRevelationEnd() end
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
    local wasSnapped = state.pendingInterrupt.alreadySnapped
    state.pendingInterrupt = nil
    if not wasSnapped then
      addBurst("cancelFade", { dur = 0.24, x = 0, y = -138, size = 76, r = 0.72, g = 0.68, b = 0.84, alpha = 0.44, sparks = 2 })
    end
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
  if state.revelation then
    state.revelationAge = state.revelationAge + dt
    if state.revelationEnd > 0 then
      state.revelationRemaining = max(0, state.revelationEnd - t)
      if state.revelationRemaining <= 0 then V5.onRevelationEnd() end
    end
  end
  if state.interruptLabelT > 0 then state.interruptLabelT = max(0, state.interruptLabelT - dt) end
  if state.rapidRegenDoneT > 0 then state.rapidRegenDoneT = max(0, state.rapidRegenDoneT - dt) end
  if state.rapidRegenBrokenT > 0 then state.rapidRegenBrokenT = max(0, state.rapidRegenBrokenT - dt) end
  if state.abPulseT > 0 then state.abPulseT = max(0, state.abPulseT - dt) end
  if state.huPulseT > 0 then state.huPulseT = max(0, state.huPulseT - dt) end
  if state.abPressT > 0 then state.abPressT = max(0, state.abPressT - dt) end
  if state.firePressT > 0 then state.firePressT = max(0, state.firePressT - dt) end
  if state.mbSparkT > 0 then state.mbSparkT = max(0, state.mbSparkT - dt) end
  if state.pomSnapT > 0 then state.pomSnapT = max(0, state.pomSnapT - dt) end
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
    V5.updateAbWarnState()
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
    if DUMMY.active and DUMMY.simCast and t >= DUMMY.simCast.endT then
      DUMMY.completeSimCast()
    elseif state.auditionCastEnd > 0 and t >= state.auditionCastEnd then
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
      state.mbSparkT = 0.28
      local nodeIdx = ((state.channelTicks - 1) % 4) + 1
      local sx, sy = socketPos(-165, 4, 118, 236, ARCANE_SOCKETS[nodeIdx])
      addBurst("arcaneTick", {
        dur = 0.26, x = sx - 8, y = sy,
        size = state.channelFast and 64 or 50,
        r = state.channelFast and 0.36 or 0.80, g = state.channelFast and 0.90 or 0.48, b = 1.0,
        alpha = 0.82, sparks = 4,
      })
    end
    if state.channelEnd > 0 and t >= state.channelEnd then
      DUMMY.channelSpell = nil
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

  -- Fire Blast local 6.5s CD fallback (WoW 12.0 secret cooldown API protection)
  if state.fireBlastOnCd and state.fireBlastCdLocal and state.fireBlastCdEnd > 0 and t >= state.fireBlastCdEnd then
    local fbRem = spellCooldownRemaining("Fire Blast")
    if fbRem <= 0.2 then
      state.fireBlastOnCd = false
      state.fireBlastCdEnd = 0
      state.fireBlastCdLocal = false
      if inCombat() then
        if state.heatingUp == 1 or state.heatingUp == 2 then
          onReadyGlint("fireBlastSynergy")
        else
          onReadyGlint("fireBlast")
        end
      end
    else
      state.fireBlastCdEnd = t + fbRem
    end
  end

  local castingAb = state.castActive and state.castSpell == "Arcane Blast"
  local castingWrath = state.castActive and state.castKind == "wrath"
  local castingFire = state.castActive and (state.castKind == "fire" or state.castKind == "pyro" or state.castKind == "scorch" or state.castKind == "flamestrike")

  -- v5 living wings, smooth orb flipbooks, pop-in ages & Arcane Wrath R8b/R9 progression
  if dt > 0 then
    state.abFbPhase = (state.abFbPhase + dt * (V5.ARCANE_FB_FPS[state.abStacks] or 4.0)) % 16
    state.huFbPhase = (state.huFbPhase + dt * (V5.FIRE_FB_FPS[state.heatingUp] or 4.0)) % 16
    state.abWingPhase = (state.abWingPhase + dt * (V5.ARCANE_FLOW_FPS[state.abStacks] or 2.4)) % 8
    state.huWingPhase = (state.huWingPhase + dt * (V5.FIRE_FLOW_FPS[state.heatingUp] or 2.4)) % 8
    for idx = 1, 4 do
      local tgt = idx <= state.abStacks and 1 or 0
      local tau = tgt > (state.abOrbVis[idx] or 0) and 0.06 or 0.14
      local v = lerp(state.abOrbVis[idx] or 0, tgt, 1 - exp(-dt / tau))
      if tgt == 0 and v <= 0.005 then v = 0 end
      state.abOrbVis[idx] = v
      if (state.abGainAge[idx] or 99) < 9.0 then state.abGainAge[idx] = state.abGainAge[idx] + dt end
    end
    for idx = 1, 3 do
      local tgt = idx <= state.heatingUp and 1 or 0
      local tau = tgt > (state.huOrbVis[idx] or 0) and 0.06 or 0.14
      local v = lerp(state.huOrbVis[idx] or 0, tgt, 1 - exp(-dt / tau))
      if tgt == 0 and v <= 0.005 then v = 0 end
      state.huOrbVis[idx] = v
      if (state.huGainAge[idx] or 99) < 9.0 then state.huGainAge[idx] = state.huGainAge[idx] + dt end
    end

    if castingWrath then
      state.wrathCancelling = false
      state.wrathCancelU = 0
      state.wrathProg = state.castProgress
      state.wrathWindupAlpha = lerp(state.wrathWindupAlpha, 1.0, 1 - exp(-dt / 0.22))
      local tgtVel = 0.35 + 1.10 * (state.wrathProg ^ 1.15)
      state.wrathZVel = lerp(state.wrathZVel, tgtVel, 1 - exp(-dt / 0.18))
      state.wrathZPhase = state.wrathZPhase + dt * state.wrathZVel
      state.wrathWavePh = state.wrathWavePh + dt * (3.2 + 2.4 * state.wrathProg)
    elseif state.wrathWindupAlpha > 0.004 then
      state.wrathCancelling = true
      state.wrathCancelU = clamp01(state.wrathCancelU + dt / 0.55)
      state.wrathZVel = state.wrathZVel * exp(-dt / 0.22)
      state.wrathZPhase = state.wrathZPhase + dt * state.wrathZVel
      state.wrathWavePh = state.wrathWavePh + dt * (1.8 * (1 - 0.7 * state.wrathCancelU))
      state.wrathWindupAlpha = state.wrathWindupAlpha * exp(-dt / 0.22)
      if state.wrathWindupAlpha <= 0.004 then
        state.wrathWindupAlpha = 0
        state.wrathCancelling = false
        state.wrathCancelU = 0
        state.wrathZVel = 0
      end
    end

    if state.wrathReleaseAge >= 0 then
      state.wrathReleaseAge = state.wrathReleaseAge + dt
      state.wrathReleaseFlashEnv = V5.computeSoftFlashEnv(state.wrathReleaseAge, 0.42, 0.15)
      if state.wrathReleaseAge >= 1.52 then
        state.wrathReleaseAge = -1
        state.wrathReleaseFlashEnv = 0
      end
    else
      state.wrathReleaseFlashEnv = 0
    end

    if state.pomReleaseAge >= 0 then
      state.pomReleaseAge = state.pomReleaseAge + dt
      state.pomReleaseFlashEnv = V5.computeSoftFlashEnv(state.pomReleaseAge, 0.52, 0.19)
      if state.pomReleaseAge >= 1.38 then
        state.pomReleaseAge = -1
        state.pomReleaseFlashEnv = 0
      end
    else
      state.pomReleaseFlashEnv = 0
    end

    if state.castReleaseFlashT > 0 then
      state.castReleaseFlashT = max(0, state.castReleaseFlashT - dt)
    end

    -- Troll Berserking crisp 0.20s primal surge-in & smooth 0.35s coast-down dissolve
    if state.berserking then
      local lowEnd = state.berserkRemaining > 0 and state.berserkRemaining <= 3.0
      state.berserkVis = lerp(state.berserkVis or 0, 1.0, 1 - exp(-dt / 0.075))
      local tgtVel = lowEnd and 1.56 or 1.32
      state.berserkZVel = lerp(state.berserkZVel or 0, tgtVel, 1 - exp(-dt / 0.09))
      state.berserkZPhase = (state.berserkZPhase or 0) + dt * state.berserkZVel
    elseif (state.berserkVis or 0) > 0.004 then
      state.berserkVis = state.berserkVis * exp(-dt / 0.14)
      state.berserkZVel = (state.berserkZVel or 0) * exp(-dt / 0.16)
      state.berserkZPhase = (state.berserkZPhase or 0) + dt * state.berserkZVel
      if state.berserkVis <= 0.004 then
        state.berserkVis = 0
        state.berserkZVel = 0
      end
    end
  end
  local wantAbVis = (state.abStacks > 0 or castingAb or state.abPressT > 0 or state.mbSparkT > 0) and 1 or 0
  local wantHuVis = (state.heatingUp > 0 or castingFire or state.firePressT > 0) and 1 or 0
  if dt > 0 then
    local abTau = wantAbVis > state.abVis and 0.038 or 0.08
    state.abVis = lerp(state.abVis, wantAbVis, 1 - exp(-dt / abTau))
    if wantAbVis == 0 and state.abVis <= 0.005 then state.abVis = 0 end
    local huTau = wantHuVis > state.huVis and 0.038 or 0.08
    state.huVis = lerp(state.huVis, wantHuVis, 1 - exp(-dt / huTau))
    if wantHuVis == 0 and state.huVis <= 0.005 then state.huVis = 0 end
  else
    if wantAbVis > 0 and state.abVis <= 0.005 then state.abVis = 1 end
    if wantHuVis > 0 and state.huVis <= 0.005 then state.huVis = 1 end
  end

  if not hasActiveWork() then
    hidePerimeter()
    HYPER.hideAll(true)
    state.abVis = 0
    state.huVis = 0
    beginDraw()
    endDraw()
    if hud then hud:Hide() end
    return
  end

  -- -------------------------------------------------------- draw active 32:9 open-center pure-visual HUD --
  beginDraw()
  local rx, ry = state.recoilX, state.recoilY
  local style = cfg.style or "organic"

  -- 1. Flush 4-edge animated Arcane/Fire magic flipbook framing + 12px HyperHDR boost rim (identical across A/B/C!)
  if cfg.vignettes then
    if state.channelActive and state.channelKind == "rapidRegen" then
      local pulse = 0.5 + 0.5 * sin(state.clock * 2.4)
      updatePerimeter(dt, "rapidRegen", "arcane", 0.14, 1.0, 0.46, (0.66 + 0.18 * pulse) * m)
    elseif state.lowHealth then
      local pulse = 0.5 + 0.5 * sin(state.clock * 5.0)
      updatePerimeter(dt, "lowHealth", "fire", 1.0, 0.16, 0.14, (0.64 + 0.22 * pulse) * m)
    elseif state.fastPyroReady then
      local pulse = 0.5 + 0.5 * sin(state.clock * 5.2)
      local pa = (0.72 + 0.18 * pulse) * m
      if state.overdrive then
        local ovP = 0.5 + 0.5 * sin(state.clock * 4.4)
        updatePerimeter(dt, "heatingUp", "fire", 1.0, 0.82, 0.42, pa, "arcane", 0.96, 0.36, 1.0, (0.70 + 0.18 * ovP) * m)
      elseif state.arcanePower then
        updatePerimeter(dt, "heatingUp", "fire", 1.0, 0.82, 0.42, pa, "arcane", 0.82, 0.42, 1.0, (0.66 + 0.16 * pulse) * m)
      else
        updatePerimeter(dt, "heatingUp", "fire", 1.0, 0.84, 0.46, pa)
      end
    elseif state.missileBarrage then
      local pulse = 0.5 + 0.5 * sin(state.clock * 4.8)
      updatePerimeter(dt, "missileBarrage", "arcane", 0.24, 0.92, 1.0, (0.68 + 0.18 * pulse) * m)
    elseif state.overdrive then
      local hz = state.apIntensify and 6.8 or 3.8
      local pulse = 0.5 + 0.5 * sin(state.clock * hz)
      updatePerimeter(dt, "overdrive", "arcane", 0.96, 0.30, 1.0, (0.70 + 0.20 * pulse) * m, "fire", 0.98, 0.16, 0.14, (0.66 + 0.18 * pulse) * m)
    elseif state.arcanePower then
      local hz = state.apIntensify and 6.0 or 2.8
      local pulse = 0.5 + 0.5 * sin(state.clock * hz)
      updatePerimeter(dt, "arcanePower", "arcane", 0.84, 0.42, 1.0, (state.apIntensify and (0.76 + 0.18 * pulse) or (0.62 + 0.16 * pulse)) * m)
    elseif state.berserking then
      local pulse = 0.5 + 0.5 * sin(state.clock * 4.2)
      local ba = (0.66 + 0.18 * pulse) * m
      updatePerimeter(dt, "berserking", "fire", 0.98, 0.14, 0.12, ba, "arcane", 0.14, 0.98, 0.42, ba)
    elseif state.edgeFlashT > 0 then
      local u = clamp01(state.edgeFlashT / max(0.05, state.edgeFlashDur))
      updatePerimeter(dt, "flash", state.edgeFlashKind or "fire", state.edgeFlashR, state.edgeFlashG, state.edgeFlashB, state.edgeFlashA * u * m)
    elseif state.lowMana then
      local pulse = 0.5 + 0.5 * sin(state.clock * 3.2)
      updatePerimeter(dt, "lowMana", "arcane", 0.18, 0.56, 1.0, (0.60 + 0.16 * pulse) * m)
    elseif state.clearcasting then
      local pulse = 0.5 + 0.5 * sin(state.clock * 3.0)
      updatePerimeter(dt, "clearcasting", "arcane", 0.84, 0.56, 1.0, (0.48 + 0.14 * pulse) * m)
    else
      updatePerimeter(dt, nil)
    end
  else
    hidePerimeter()
  end

  -- 1b. Combat Juice v5 Arcane Wrath R8b/R9 + Troll Berserking Red/Green Side Framing & Forward Speed Lines
  V5.drawWrathEffects(rx, ry, m)
  V5.drawBerserkingEffects(m)
  HYPER.render(dt, m)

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

  local urgentPulse = state.abUrgent and (0.78 + 0.22 * sin(state.clock * 9.0)) or 1.0
  local heatPulse = state.abManaHeat and (0.5 + 0.5 * sin(state.clock * 7.8)) or 0

  -- -------------------------------------------------------- DESIGN A: ORGANIC ARTS (default) --
  if style == "organic" then
    -- Left (-165 px): Organic curving Arcane spellcraft crescent + 4 crystalline rune sockets + cast filament + press surge!
    if wantAbVis > 0 or state.abVis > 0.005 then
      local cx, cy = rx - 165, ry + 4
      drawOrganicArcaneCrescent(cx, cy, state.abStacks, castingAb, state.castProgress, urgentPulse,
        state.abManaHeat, heatPulse, state.abPressT, state.abPressDur, m, state.abVis)
      -- Kinetic cyan-violet sparks firing rapidly along the left arc during Missile Barrage / Arcane Missiles!
      if state.mbSparkT > 0 or (state.channelActive and state.channelKind == "missiles") then
        for s = 1, 3 do
          local ph = (state.clock * 3.8 + s * 0.33) % 1
          local seg = 1 + ph * 3
          local i0 = max(1, min(4, floor(seg)))
          local i1 = max(1, min(4, i0 + 1))
          local x0, y0 = socketPos(cx, cy, 118, 236, ARCANE_SOCKETS[i0])
          local x1, y1 = socketPos(cx, cy, 118, 236, ARCANE_SOCKETS[i1])
          local sx, sy = lerp(x0, x1, seg - i0) - 10, lerp(y0, y1, seg - i0)
          drawSprite("FavorTwinkle", 35, sx, sy, 14 * m, 14 * m, sin(ph * pi) * 0.90, state.clock * 6 + s, 0.34, 0.92, 1.0, "ADD")
        end
      end
      -- Juicy CharItemHeavy.ttf #.# Arcane Charge timer (always visible while abStacks > 0 unless timers == "off"!)
      if state.abStacks > 0 and state.abRemaining > 0 then
        V5.drawArcaneChargeTimer(rx - 246, ry + 90, 18, m)
      end
    end

    -- Right (+165 px): Organic curving Fire spellcraft crescent + 3 rising ember sockets + molten whip + 3/3 solar crown!
    if wantHuVis > 0 or state.huVis > 0.005 then
      local cx, cy = rx + 165, ry + 4
      drawOrganicFireCrescent(cx, cy, state.heatingUp, state.fastPyroReady, state.firePressT, state.firePressDur, m, state.huVis)
      -- Bare shadowed 0.0 countdown ONLY when <= 3.5s remaining!
      if state.fastPyroReady and state.huRemaining > 0 and state.huRemaining <= 3.5 then
        drawCountdown(state.huRemaining, rx + 246, ry + 90, 18, 1.0, 0.86, 0.44, 0.96, V5.JUICY_FONT, "THICKOUTLINE")
      end
    end

    -- Lower center (y = -135): Low-profile floating organic plasma ley-line (ZERO boxy metallic frame!)
    local lowerY = ry - 135
    if showBurstBar then
      local br, bg, bb, bSpd = activeBurstColors()
      local bPulse = (state.apIntensify or state.overdrive) and (0.84 + 0.16 * sin(state.clock * 8.0)) or 1.0
      drawOrganicLeyLine(rx, lowerY, 218, 11, burstFrac, br, bg, bb, 0.96 * bPulse, bSpd, nil, false, m, false)
      -- Overdrive dual magenta-gold energy motes shimmering along the ley-line
      if state.overdrive then
        for s = 1, 4 do
          local ph = (state.clock * 2.2 + s * 0.25) % 1
          local mx = rx - 105 + ph * 210 * max(0.2, burstFrac)
          local my = lowerY + sin(state.clock * 7 + s * 1.9) * 8
          drawSprite("FavorTwinkle", 35, mx, my, 12 * m, 12 * m, sin(ph * pi) * 0.86, state.clock * 5 + s, 1.0, 0.72, 0.32, "ADD")
        end
      end
      if burstRem > 0 and burstRem <= 5.0 then
        drawCountdown(burstRem, rx + 128, lowerY, 14, 1.0, state.overdrive and 0.86 or 0.92, 1.0, 0.96)
      end
    end

    if showCastOrChan then
      local castY = showBurstBar and (lowerY - 26) or lowerY
      local isEmerald = state.channelActive and state.channelKind == "rapidRegen"
      drawOrganicLeyLine(rx, castY, 202, 9, ccFrac, ccR, ccG, ccB, 0.96, ccSpeed, ccQueueFrac, ccQueueReady, m, isEmerald)
      -- Flamestrike molten cast rising cinder wisps along lower ley-line
      if state.castActive and state.castKind == "flamestrike" then
        for s = 1, 5 do
          local ph = (state.clock * 1.9 + s * 0.21) % 1
          local cx = rx + (s - 3) * 36 + sin(state.clock * 6 + s) * 6
          local cy = castY + 5 + ph * 34
          drawSprite("FavorTwinkle", 35, cx, cy, (10 + 4 * (1 - ph)) * m, (10 + 4 * (1 - ph)) * m, (1 - ph) * 0.86, ph * 4, 1.0, 0.58, 0.16, "ADD")
        end
      end
      if ccLowRem then
        drawCountdown(ccLowRem, rx + 122, castY, 14, 0.64, 1.0, 0.78, 0.96)
      end
    end

    -- Whisper-soft translucent peripheral proc cues cleanly outside the organic crescents (|x| >= 210)
    if state.missileBarrage then
      local a = procAlpha(state.mbAge, 0.36, 0.08 * sin(state.clock * 5.8))
      local wob = sin(state.clock * 4.8) * 4
      for _, side in ipairs({ -1, 1 }) do
        local cx = rx + side * (226 + wob)
        local cy = ry - 8
        V5.drawRotatedSprite("JuiceMbWisps", 25, cx + side * 8, cy, 86 * m, 36 * m, min(0.40, a * 0.92), side * 0.10, 0.34, 0.90, 1.0, "ADD", side > 0)
        drawSprite("JuiceMbSigil", 27, cx, cy, 62 * m, 62 * m, min(0.42, a), side * state.clock * 0.65, 0.36, 0.92, 1.0, "ADD")
        drawSprite("FavorGlint", 28, cx, cy + 12, 26 * m, 6 * m, min(0.32, a * 0.72), side * -0.68, 0.30, 0.92, 1.0, "ADD")
      end
      if state.mbRemaining > 0 and state.mbRemaining <= 3.5 then
        drawCountdown(state.mbRemaining, rx - 222, ry - 44, 13, 0.74, 0.96, 1.0, 0.94)
      end
    end
    -- Zero idle PoM ready vortex (Director tracks PoM readiness in CDM; PoM fires R9 spectacle on cast release!)
    if state.clearcasting then
      local a = min(0.36, procAlpha(state.clearcastAge, 0.28, 0.06 * sin(state.clock * 3.8)))
      local bob = sin(state.clock * 3.2) * 3.5
      for _, side in ipairs({ -1, 1 }) do
        local px = rx + side * 222
        local py = ry - 60 + bob
        drawSprite("JuiceClearcastHalo", 19, px, py, 74 * m, 44 * m, a * 0.82, 0, 0.80, 0.62, 1.0, "ADD")
        drawSprite("JuiceClearcastPrism", 21, px, py, 44 * m, 44 * m, min(0.38, a * 1.12), -side * state.clock * 0.42, 0.90, 0.78, 1.0, "ADD")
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
      drawHorizontalConduit(rx, castY, 220, 32, ccFrac, ccR, ccG, ccB, 0.96, ccSpeed, ccQueueFrac, ccQueueReady, m, "JuiceCastbarFrame")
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
      if state.abStacks > 0 and state.abRemaining > 0 then
        V5.drawArcaneChargeTimer(rx - 66, pipY - 20, 15, m)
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
      if state.abRemaining > 0 then
        V5.drawArcaneChargeTimer(rx - 52, pipY - 16, 14, m)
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
    if state.clearcasting then
      local a = procAlpha(state.clearcastAge, 0.28, 0.06 * sin(state.clock * 3.8))
      drawSprite("FavorGlow", 24, rx - 104, baseY - 10, 26 * m, 26 * m, a, 0, 0.84, 0.56, 1.0, "ADD")
      drawSprite("FavorGlow", 24, rx + 104, baseY - 10, 26 * m, 26 * m, a, 0, 0.84, 0.56, 1.0, "ADD")
    end
  end

  -- Enchant Weapon - Revelation (+100% Crit) upper-crown sun-gold starburst (all 3 styles, 100% open 250x250 center!)
  V5.drawRevelation(style, rx, ry, m)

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
      -- Whisper-translucent rotating organic rune-wave ripple over center (peak alpha strictly <= 0.28!)
      local ringSz = (132 + 170 * outCubic(u)) * (0.94 + 0.04 * (b.wave or 1))
      local ringA = min(0.28, a)
      drawSprite("JuiceSpellWave", 33, rx, ry, ringSz * 1.06, ringSz * 1.06, min(0.26, ringA * 0.96), b.rot + b.age * (b.spin + 0.8), b.r, b.g, b.b, "ADD")
      drawSprite("FavorRing", 34, rx, ry, ringSz, ringSz, ringA, b.rot - b.age * b.spin, b.r, b.g, b.b, "ADD")
      for s = 1, b.sparks do
        local ang = b.rot + (s / max(1, b.sparks)) * 2 * pi
        local dist = 136 + 68 * outCubic(u)
        local spSz = (10 + 5 * hash(b.seed, s)) * (1 - u * 0.6) * m
        drawSprite("FavorTwinkle", 40, rx + cos(ang) * dist, ry + sin(ang) * dist, spSz, spSz, min(0.62, ringA * 2.1), ang + b.age * 3, b.r, min(1, b.g + 0.18), 1.0, "ADD")
      end
    elseif b.kind == "spellWave" then
      drawSprite("JuiceSpellWave", 36, bx, by, sz, sz, a, b.rot + b.age * b.spin, b.r, b.g, b.b, "ADD")
      drawSprite("FavorGlow", 35, bx, by, sz * 0.72, sz * 0.72, a * 0.48, 0, b.r, b.g, b.b, "ADD")
      for s = 1, b.sparks do
        local ang = (s / max(1, b.sparks)) * 2 * pi + hash(b.seed, s) * 0.6
        local dist = 24 + 54 * outCubic(u)
        local sx, sy = bx + cos(ang) * dist, by + sin(ang) * dist
        if abs(sx - rx) >= 120 or abs(sy - ry) >= 120 then
          local spSz = (9 + 7 * hash(b.seed, s + 13)) * (1 - u * 0.65) * m
          drawSprite("FavorTwinkle", 42, sx, sy, spSz, spSz, a * 0.88, ang + b.age * 4, b.r, min(1, b.g + 0.16), min(1, b.b + 0.16), "ADD")
        end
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
    elseif b.kind == "fireIgnite" then
      drawSprite("JuiceFireIgniteBurst", 36, bx, by, sz, sz, a, b.rot + b.age * b.spin, b.r, b.g, b.b, "ADD")
      for s = 1, b.sparks do
        local ang = (s / max(1, b.sparks)) * 2 * pi + hash(b.seed, s) * 0.6
        local dist = 20 + 46 * outCubic(u)
        local sx, sy = bx + cos(ang) * dist, by + sin(ang) * dist
        if abs(sx - rx) >= 120 or abs(sy - ry) >= 120 then
          local spSz = (9 + 7 * hash(b.seed, s + 17)) * (1 - u * 0.65) * m
          V5.drawMote("spark", 42, sx, sy, spSz, spSz, a * 0.92, ang + b.age * 4, 1.0, 0.84, 0.34, "ADD")
        end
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
    elseif b.kind == "revelationStar" then
      drawSprite("JuicePomSupernova", 36, bx, by, sz, sz, a, b.rot + b.age * b.spin, b.r, b.g, b.b, "ADD")
      drawSprite("FavorGlow", 35, bx, by, sz * 1.25, sz * 0.60, a * 0.68, 0, 1.00, 0.90, 0.42, "ADD")
      for s = 1, b.sparks do
        local ang = (s / max(1, b.sparks)) * 2 * pi + hash(b.seed, s) * 0.5
        local dist = 20 + 46 * outCubic(u)
        local sx, sy = bx + cos(ang) * dist, by + sin(ang) * dist
        if abs(sx - rx) >= 125 or abs(sy - ry) >= 125 then
          local spSz = (9 + 6 * hash(b.seed, s + 23)) * (1 - u * 0.65) * m
          V5.drawMote("spark", 42, sx, sy, spSz, spSz, a * 0.92, ang + b.age * 4, 1.00, 0.96, 0.74, "ADD")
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
    for _, prof in pairs(CJ.profiles or {}) do
      if type(prof) == "table" and prof.refreshCapabilities then
        pcall(prof.refreshCapabilities)
      end
    end
    CJ.syncEvents(true)
    return
  end

  local prof = CJ.activeProfile()
  if type(prof) == "table" and prof.onEvent then
    prof.onEvent(event, arg1, arg2, arg3, arg4)
    return
  elseif prof == false then
    return
  end

  if event == "PLAYER_REGEN_ENABLED" then
    state.killStreak = 0
    if state.auditionLowManaEnd <= nowTime() then state.lowMana = false end
    state.lowHealth = false
    state.rapidRegenNudge = false
    state.rapidRegenNudgeArmed = true
    state.fireBlastCdLocal = false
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
    end
    local sname = resolveSpellName(arg3, cname)
    recordProbeCast("START", arg3, sname)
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
      -- Tactile immediate button-press reaction the instant a cast starts!
      if state.castKind == "arcane" or state.castKind == "wrath" then
        state.abPressDur = 0.36
        state.abPressT = 0.36
        if state.castKind == "wrath" then
          state.wrathCancelling = false
          state.wrathCancelU = 0
          state.wrathProg = state.castProgress
          state.wrathWindupAlpha = max(state.wrathWindupAlpha, 0.08)
          state.wrathZVel = max(state.wrathZVel, 0.35)
        end
      elseif state.castKind == "fire" or state.castKind == "pyro" or state.castKind == "scorch" or state.castKind == "flamestrike" then
        state.firePressDur = 0.38
        state.firePressT = 0.38
      end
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
    recordProbeCast("OK", arg3, sname)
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
    if (state.castKind == "wrath" or cancelledSpell == "Arcane Wrath") and state.wrathWindupAlpha > 0.02 then
      state.wrathCancelling = true
      wakeHud()
    end
    state.castActive = false
    state.castSpell = nil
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
    if not isSecret(arg1) and safeStr(arg1) == "player" and (state.castKind == "wrath" or state.castSpell == "Arcane Wrath") and state.wrathWindupAlpha > 0.02 then
      state.wrathCancelling = true
      wakeHud()
    end
    if isSecret(arg1) or safeStr(arg1) ~= "player" then return end
    state.castActive = false
    state.castSpell = nil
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

-- The game's events, heard only while it's on (or the probe counts them): off, as it is to begin with, it costs nothing.
CJ.EVENTS = {
  "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
  "UNIT_AURA", "UNIT_COMBAT",
  "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED",
  "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
  "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
  "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE",
  "SPELL_UPDATE_COOLDOWN", "UNIT_POWER_UPDATE", "UNIT_HEALTH", "PARTY_KILL",
}
function CJ.syncEvents(force)
  if not ev then return end
  local on = charConfig().enabled or probe.active
  local cls = CJ.activeClass()
  local targetProf = nil
  if on then
    if cls == "MAGE" then
      targetProf = "MAGE"
    elseif CJ.profiles[cls] then
      targetProf = cls
    else
      targetProf = "DORMANT"
    end
  end
  local wantListen = (targetProf ~= nil and targetProf ~= "DORMANT")
  if not force and wantListen == (CJ.listening or false) and targetProf == CJ.listeningProfile then return end
  CJ.listening = wantListen
  CJ.listeningProfile = targetProf

  -- Unregister all Mage and profile event sets cleanly before registering active set.
  -- Never RegisterEvent or UnregisterEvent COMBAT_LOG_EVENT_UNFILTERED on secret-value engines
  -- (WoW Forever 1.60.1 / 12.0, where issecretvalue exists): touching it raises ADDON_ACTION_FORBIDDEN at login.
  for _, e in ipairs(CJ.EVENTS) do pcall(ev.UnregisterEvent, ev, e) end
  if type(issecretvalue) ~= "function" and type(CombatLogGetCurrentEventInfo) == "function" then
    pcall(ev.UnregisterEvent, ev, "COMBAT_LOG_EVENT_UNFILTERED")
  end
  for _, prof in pairs(CJ.profiles or {}) do
    if type(prof) == "table" and type(prof.EVENTS) == "table" then
      for _, e in ipairs(prof.EVENTS) do pcall(ev.UnregisterEvent, ev, e) end
    end
  end

  if targetProf == "MAGE" then
    for _, e in ipairs(CJ.EVENTS) do pcall(ev.RegisterEvent, ev, e) end
    if type(issecretvalue) ~= "function" and type(CombatLogGetCurrentEventInfo) == "function" then
      pcall(ev.RegisterEvent, ev, "COMBAT_LOG_EVENT_UNFILTERED")
    end
    state.castActive, state.channelActive, state.channelKind, state.killStreak = false, false, nil, 0
    scanPlayerAuras()
    checkVitals(nil)
  elseif targetProf and CJ.profiles[targetProf] then
    local prof = CJ.profiles[targetProf]
    for _, e in ipairs(prof.EVENTS or {}) do pcall(ev.RegisterEvent, ev, e) end
    if prof.onActivate then pcall(prof.onActivate) end
  end
end

if ev then
  pcall(ev.RegisterEvent, ev, "PLAYER_LOGIN")
  ev:SetScript("OnEvent", handleEvent)
end

-- ------------------------------------------------------------------ live options & auditions --
function CJ.setOption(key, value)
  local cfg = charConfig()
  if key == "enabled" then
    cfg.enabled = value and true or false
    if not cfg.enabled and CJ.stopDummy then CJ.stopDummy() end
    if not cfg.enabled and hud then
      hidePerimeter()
      beginDraw()
      endDraw()
      hud:Hide()
    end
    CJ.syncEvents(true)
  elseif key == "audio" then
    cfg.audio = value and true or false
  elseif key == "vignettes" then
    cfg.vignettes = value and true or false
    if not cfg.vignettes then hidePerimeter() end
  elseif key == "hyperHdr" then
    cfg.hyperHdr = value and true or false
    if not cfg.hyperHdr then HYPER.hideAll(false) end
    if hud and hud:IsShown() then pcall(stepAndDraw, 0) end
  elseif key == "hyperHdrLevel" then
    local norm = tostring(value or ""):lower()
    if HYPER.LEVEL_SCALE[norm] then
      cfg.hyperHdrLevel = norm
      cfg.hyperHdr = true
      if hud and hud:IsShown() then pcall(stepAndDraw, 0) end
    end
  elseif key == "intensity" and INTENSITY_SCALE[value] then
    cfg.intensity = value
  elseif key == "style" then
    local norm = STYLE_ALIASES[tostring(value or ""):lower()]
    if norm then
      cfg.style = norm
      if not cfg.enabled and hud then hidePerimeter(); beginDraw(); endDraw(); hud:Hide() elseif hud and hud:IsShown() then pcall(stepAndDraw, 0) end
    end
  elseif key == "timers" then
    local norm = tostring(value or ""):lower()
    if VALID_TIMERS[norm] then
      cfg.timers = norm
      if not cfg.enabled and hud then hidePerimeter(); beginDraw(); endDraw(); hud:Hide() elseif hud and hud:IsShown() then pcall(stepAndDraw, 0) end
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
  cfg.hyperHdrLevel = DEFAULTS.hyperHdrLevel
  cfg.intensity = DEFAULTS.intensity
  cfg.style = DEFAULTS.style
  cfg.timers = DEFAULTS.timers
  if not cfg.enabled and CJ.stopDummy then CJ.stopDummy() end
  local prof = CJ.activeProfile()
  if type(prof) == "table" and prof.reset then prof.reset("defaults") end
  CJ.syncEvents(true)
  if not cfg.enabled and hud then hidePerimeter(); beginDraw(); endDraw(); hud:Hide() elseif hud and hud:IsShown() then pcall(stepAndDraw, 0) end
  if CJ.refreshPanel then CJ.refreshPanel() end
  return cfg
end

function CJ.audition(kind)
  if not charConfig().enabled then return false end
  local prof = CJ.activeProfile()
  if prof == false then return false end
  if type(prof) == "table" and prof.audition then
    return prof.audition(kind)
  end
  local t = nowTime()
  if kind == "arcaneblast" then
    local nextS = (state.abStacks % 4) + 1
    onArcaneBlastUpdate(nextS, t + (({ 11.5, 7.4, 5.2, 2.6 })[nextS] or 7.5), false, true)
    if nextS == 4 then state.abManaHeat = true end
  elseif kind == "ablowwarn" or kind == "arcaneblastlow" then
    onArcaneBlastUpdate(4, t + 7.9, false, true)
  elseif kind == "wrathcast" or kind == "arcanewrath" then
    state.pom = false
    state.castActive = true
    state.castSpell = "Arcane Wrath"
    state.castKind = "wrath"
    state.castStart = t
    state.castEnd = t + 3.1
    state.castProgress = 0.02
    state.auditionCastEnd = t + 3.1
    state.wrathCancelling = false
    state.wrathCancelU = 0
    state.wrathProg = 0.02
    state.wrathWindupAlpha = max(state.wrathWindupAlpha, 0.16)
    state.wrathZVel = max(state.wrathZVel, 0.42)
    wakeHud()
  elseif kind == "wrathcancel" then
    state.castActive = false
    state.castSpell = nil
    state.castProgress = 0
    state.auditionCastEnd = 0
    state.wrathProg = 0.60
    state.wrathWindupAlpha = 0.88
    state.wrathZVel = 0.95
    state.wrathCancelling = true
    state.wrathCancelU = 0
    onPivotShimmer()
    wakeHud()
  elseif kind == "heatingup" then
    local nextS = (state.heatingUp % 3) + 1
    onHeatingUpUpdate(nextS, t + (nextS == 3 and 3.2 or 10.0), true)
  elseif kind == "missilebarrage" then
    onMissileBarrageGain(t + 3.2, true)
  elseif kind == "berserking" then
    onArcanePowerEnd()
    onBerserkingGain(10, t + 5.5, true)
  elseif kind == "overdrive" then
    onBerserkingGain(12, t + 4.8, true)
    onArcanePowerGain(15, t + 4.6, true)
  elseif kind == "pomwrath" then
    onPomGain(true)
    onCastRelease("Arcane Wrath", true)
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
  elseif kind == "revelation" or kind == "rev" then
    V5.onRevelationGain(t + 4.5, true)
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

-- ------------------------------------------------------------------ Practice Dummy Mode (/ff dummy) --
DUMMY.SPELLS = {
  ["arcane blast"]       = "Arcane Blast",
  ["arcane wrath"]       = "Arcane Wrath",
  ["arcane missiles"]    = "Arcane Missiles",
  ["arcane barrage"]     = "Arcane Barrage",
  ["arcane explosion"]   = "Arcane Explosion",
  ["fireball"]           = "Fireball",
  ["scorch"]             = "Scorch",
  ["fire blast"]         = "Fire Blast",
  ["pyroblast"]          = "Pyroblast",
  ["flamestrike"]        = "Flamestrike",
  ["presence of mind"]   = "Presence of Mind",
  ["arcane power"]       = "Arcane Power",
  ["berserking"]         = "Berserking",
  ["evocation"]          = "Evocation",
  ["rapid regeneration"] = "Rapid Regeneration",
  ["counterspell"]       = "Counterspell",
  ["blink"]              = "Blink",
  ["ice block"]          = "Ice Block",
  ["cold snap"]          = "Cold Snap",
  ["combustion"]         = "Combustion",
}

DUMMY.EXTRA_SPELL_IDS = {
  [2139]  = "Counterspell",
  [1953]  = "Blink",
  [45438] = "Ice Block",
  [11958] = "Cold Snap",
  [11129] = "Combustion",
  [28682] = "Combustion",
}

DUMMY.OFF_GCD = {
  ["Presence of Mind"] = true,
  ["Arcane Power"]     = true,
  ["Berserking"]       = true,
  ["Combustion"]       = true,
  ["Cold Snap"]        = true,
  ["Counterspell"]     = true,
  ["Ice Block"]        = true,
}

function DUMMY.rand()
  if type(DUMMY.forceRoll) == "function" then return DUMMY.forceRoll() end
  if type(DUMMY.forceRoll) == "number" then return DUMMY.forceRoll end
  DUMMY.rngState = (DUMMY.rngState * 1103515245 + 12345) % 2147483648
  return (DUMMY.rngState / 2147483648)
end

function DUMMY.maybeProcRevelation(t)
  if state.revelation then return false end
  local chance = DUMMY.procMode == "high" and 0.35 or 0.22
  if DUMMY.rand() < chance then
    V5.onRevelationGain((t or nowTime()) + 15.0, false)
    return true
  end
  return false
end

function DUMMY.cleanSpellTarget(raw)
  local s = safeStr(raw)
  if not s then return nil end
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  if s:sub(1, 1) == "!" then s = s:sub(2):gsub("^%s+", "") end
  s = s:gsub("%s*%(%s*[Rr]ank[^%)]*%)", "")
  s = s:gsub("%s*%(%s*%)", "")
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  return s ~= "" and s or nil
end

function DUMMY.matchSpellName(raw)
  local cleaned = DUMMY.cleanSpellTarget(raw)
  if not cleaned then return nil end
  return DUMMY.SPELLS[cleaned:lower()]
end

function DUMMY.resolveActionSpell(id)
  if isSecret(id) or id == nil then return nil end
  local numId = safeNum(id)
  if numId and DUMMY.EXTRA_SPELL_IDS[numId] then
    return DUMMY.EXTRA_SPELL_IDS[numId]
  end
  local name = resolveSpellName(id)
  return DUMMY.matchSpellName(name)
end

function DUMMY.readMacro(idOrName)
  if isSecret(idOrName) or idOrName == nil then return nil, nil end
  local mName, _, mBody = try(GetMacroInfo, idOrName)
  mName = safeStr(mName)
  mBody = safeStr(mBody)
  local idx = safeNum(idOrName)
  if (not mBody or mBody == "") and type(idOrName) == "string" and type(GetMacroIndexByName) == "function" then
    local foundIdx = safeNum(try(GetMacroIndexByName, idOrName), 0)
    if foundIdx > 0 then
      idx = foundIdx
      local n2, _, b2 = try(GetMacroInfo, foundIdx)
      mName = mName or safeStr(n2)
      mBody = safeStr(b2)
    end
  end
  if (not mBody or mBody == "") and type(GetMacroBody) == "function" then
    local b3 = safeStr(try(GetMacroBody, idx or idOrName))
    if b3 and b3 ~= "" then mBody = b3 end
  end
  return mName, mBody
end

function DUMMY.macroHasRelevantSpell(body)
  local txt = safeStr(body)
  if not txt or txt == "" then return false end
  for rawLine in (txt .. "\n"):gmatch("([^\r\n]*)\r?\n") do
    local line = rawLine:gsub("^%s+", ""):gsub("%s+$", "")
    if line ~= "" and line:sub(1, 1) ~= "#" then
      local cmd, rest = line:match("^(/%S+)%s*(.-)%s*$")
      if cmd then
        cmd = cmd:lower()
        if cmd == "/stopcasting" then return true end
        if cmd == "/cast" or cmd == "/castrandom" or cmd == "/castsequence" or cmd == "/use" then
          for clause in (rest .. ";"):gmatch("([^;]*);") do
            local s = clause
            while s:match("^%s*%[") do
              local after = s:match("^%s*%[.-%]%s*(.*)$")
              if not after then break end
              s = after
            end
            s = s:gsub("^%s+", ""):gsub("%s+$", "")
            if cmd == "/castsequence" then
              s = s:gsub("^[Rr][Ee][Ss][Ee][Tt]=%S+%s*", "")
            end
            if cmd == "/castrandom" or cmd == "/castsequence" then
              for part in (s .. ","):gmatch("([^,]*),") do
                if DUMMY.matchSpellName(part) then return true end
              end
            else
              if DUMMY.matchSpellName(s) then return true end
            end
          end
        end
      end
    end
  end
  return false
end

function DUMMY.slotCommands(slot)
  local cmds = {}
  if slot >= 1 and slot <= 12 then
    cmds[#cmds + 1] = "ACTIONBUTTON" .. slot
  elseif slot >= 25 and slot <= 36 then
    cmds[#cmds + 1] = "MULTIACTIONBAR3BUTTON" .. (slot - 24)
  elseif slot >= 37 and slot <= 48 then
    cmds[#cmds + 1] = "MULTIACTIONBAR4BUTTON" .. (slot - 36)
  elseif slot >= 49 and slot <= 60 then
    cmds[#cmds + 1] = "MULTIACTIONBAR2BUTTON" .. (slot - 48)
  elseif slot >= 61 and slot <= 72 then
    cmds[#cmds + 1] = "MULTIACTIONBAR1BUTTON" .. (slot - 60)
  elseif slot >= 145 and slot <= 156 then
    cmds[#cmds + 1] = "MULTIACTIONBAR5BUTTON" .. (slot - 144)
  elseif slot >= 157 and slot <= 168 then
    cmds[#cmds + 1] = "MULTIACTIONBAR6BUTTON" .. (slot - 156)
  elseif slot >= 169 and slot <= 180 then
    cmds[#cmds + 1] = "MULTIACTIONBAR7BUTTON" .. (slot - 168)
  end
  if slot >= 1 and slot <= 120 then
    cmds[#cmds + 1] = "CLICK BT4Button" .. slot .. ":LeftButton"
    cmds[#cmds + 1] = "CLICK DominosActionButton" .. slot .. ":LeftButton"
    local bar = floor((slot - 1) / 12) + 1
    local btn = ((slot - 1) % 12) + 1
    cmds[#cmds + 1] = "CLICK ElvUI_Bar" .. bar .. "Button" .. btn .. ":LeftButton"
  end
  return cmds
end

function DUMMY.registerKey(key, entry)
  local ks = safeStr(key)
  if not ks or ks == "" then return end
  local uk = ks:upper()
  if uk == "ESCAPE" then return end
  if DUMMY.boundMap[uk] then return end
  DUMMY.boundMap[uk] = entry
  DUMMY.boundList[#DUMMY.boundList + 1] = { key = uk, entry = entry }
end

function DUMMY.registerKeysForCommand(cmd, entry)
  if type(GetBindingKey) ~= "function" then return 0 end
  local k1, k2, k3, k4, k5 = try(GetBindingKey, cmd)
  local added = 0
  for _, k in ipairs({ k1, k2, k3, k4, k5 }) do
    if k then
      local ks = safeStr(k)
      if ks and ks ~= "" then
        DUMMY.registerKey(ks, entry)
        added = added + 1
      end
    end
  end
  return added
end

function DUMMY.scanSlotRange(fromSlot, toSlot)
  if type(GetActionInfo) ~= "function" then return end
  for slot = fromSlot, toSlot do
    local actionType, id = try(GetActionInfo, slot)
    if not isSecret(actionType) and not isSecret(id) then
      local at = safeStr(actionType)
      if at == "spell" then
        local canon = DUMMY.resolveActionSpell(id)
        if canon then
          local entry = { kind = "spell", spell = canon, label = canon, slot = slot }
          for _, cmd in ipairs(DUMMY.slotCommands(slot)) do
            DUMMY.registerKeysForCommand(cmd, entry)
          end
        end
      elseif at == "macro" then
        local mName, mBody = DUMMY.readMacro(id)
        if (not mBody or mBody == "") and type(GetActionText) == "function" then
          local atxt = safeStr(try(GetActionText, slot))
          if atxt and atxt ~= "" then mName, mBody = DUMMY.readMacro(atxt) end
        end
        if mBody and DUMMY.macroHasRelevantSpell(mBody) then
          local label = mName or ("Macro " .. tostring(id))
          local entry = { kind = "macro", name = label, body = mBody, label = label, slot = slot }
          for _, cmd in ipairs(DUMMY.slotCommands(slot)) do
            DUMMY.registerKeysForCommand(cmd, entry)
          end
        end
      end
    end
  end
end

function DUMMY.scanKeybinds()
  DUMMY.boundMap = {}
  DUMMY.boundList = {}

  -- 1. Action Bar Slots (1..120 standard + addon bars, plus 145..180 modern extra bars)
  DUMMY.scanSlotRange(1, 120)
  DUMMY.scanSlotRange(145, 180)

  -- 2. Direct Key Bindings (GetNumBindings / GetBinding) for MACRO <name> and SPELL <name>
  if type(GetNumBindings) == "function" and type(GetBinding) == "function" then
    local total = safeNum(try(GetNumBindings), 0)
    for i = 1, total do
      local cmd, a, b, c, d, e = try(GetBinding, i)
      cmd = safeStr(cmd)
      if cmd and cmd ~= "" then
        local macroName = cmd:match("^[Mm][Aa][Cc][Rr][Oo]%s+(.+)$")
        local spellName = (not macroName) and cmd:match("^[Ss][Pp][Ee][Ll][Ll]%s+(.+)$") or nil
        local entry = nil
        if macroName then
          local mName, mBody = DUMMY.readMacro(macroName)
          if mBody and DUMMY.macroHasRelevantSpell(mBody) then
            local label = mName or macroName
            entry = { kind = "macro", name = label, body = mBody, label = label, direct = true }
          end
        elseif spellName then
          local canon = DUMMY.matchSpellName(spellName)
          if canon then
            entry = { kind = "spell", spell = canon, label = canon, direct = true }
          end
        end
        if entry then
          local found = DUMMY.registerKeysForCommand(cmd, entry)
          if found == 0 then
            for _, rawKey in ipairs({ a, b, c, d, e }) do
              local ks = safeStr(rawKey)
              if ks and ks ~= "" and not ks:match("^BINDING_HEADER_") and not ks:match("^BINDING_CATEGORY_") and not ks:match("%s") then
                DUMMY.registerKey(ks, entry)
              end
            end
          end
        end
      end
    end
  end

  sort(DUMMY.boundList, function(x, y) return x.key < y.key end)
  return #DUMMY.boundList
end

function DUMMY.ensureOwner()
  if DUMMY.owner then return DUMMY.owner end
  local owner = try(CreateFrame, "Frame", "FantasyForceJuiceDummyOwner", UIParent)
  if not owner then return nil end
  DUMMY.owner = owner
  pcall(owner.RegisterEvent, owner, "PLAYER_REGEN_DISABLED")
  pcall(owner.RegisterEvent, owner, "PLAYER_REGEN_ENABLED")
  pcall(owner.RegisterEvent, owner, "PLAYER_LEAVING_WORLD")
  owner:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
      if DUMMY.active then
        DUMMY.stop("Entered combat — Practice Dummy exited.")
      else
        DUMMY.disarmBindings()
      end
    elseif event == "PLAYER_REGEN_ENABLED" then
      if DUMMY.needsClearOnLeave then
        DUMMY.disarmBindings()
      end
    elseif event == "PLAYER_LEAVING_WORLD" then
      if DUMMY.active then
        DUMMY.stop()
      else
        DUMMY.disarmBindings()
      end
    end
  end)

  local esc = try(CreateFrame, "Button", "FantasyForceJuiceDummyEsc", owner)
  if esc then
    try(esc.RegisterForClicks, esc, "AnyDown", "AnyUp")
    esc:SetScript("OnClick", function(self, _, down)
      if down then
        self._ateDown = true
        DUMMY.onEscapePressed()
      elseif self._ateDown then
        self._ateDown = false
      else
        DUMMY.onEscapePressed()
      end
    end)
    DUMMY.escBtn = esc
  end
  return owner
end

function DUMMY.armBindings()
  if inCombat() then return false end
  local owner = DUMMY.ensureOwner()
  if not owner then return false end
  if type(ClearOverrideBindings) == "function" then
    try(ClearOverrideBindings, owner)
  end
  DUMMY.needsClearOnLeave = false
  if type(SetOverrideBindingClick) ~= "function" then return false end

  for i, item in ipairs(DUMMY.boundList) do
    local btn = DUMMY.keyButtons[i]
    if not btn then
      btn = try(CreateFrame, "Button", "FantasyForceJuiceDummyKey" .. i, owner)
      if btn then
        try(btn.RegisterForClicks, btn, "AnyDown", "AnyUp")
        btn:SetScript("OnClick", function(self, _, down)
          if down then
            self._ateDown = true
            DUMMY.onKeyPressed(self._dummyEntry)
          elseif self._ateDown then
            self._ateDown = false
          else
            DUMMY.onKeyPressed(self._dummyEntry)
          end
        end)
        DUMMY.keyButtons[i] = btn
      end
    end
    if btn then
      btn._dummyEntry = item.entry
      btn._ateDown = false
      try(SetOverrideBindingClick, owner, true, item.key, btn:GetName(), "LeftButton")
    end
  end
  if DUMMY.escBtn then
    DUMMY.escBtn._ateDown = false
    try(SetOverrideBindingClick, owner, true, "ESCAPE", DUMMY.escBtn:GetName(), "LeftButton")
  end
  return true
end

function DUMMY.disarmBindings()
  if not DUMMY.owner then return end
  if try(InCombatLockdown) then
    DUMMY.needsClearOnLeave = true
    return
  end
  if type(ClearOverrideBindings) == "function" then
    try(ClearOverrideBindings, DUMMY.owner)
  end
  DUMMY.needsClearOnLeave = false
  if DUMMY.escBtn then DUMMY.escBtn._ateDown = false end
  for _, btn in ipairs(DUMMY.keyButtons) do
    btn._ateDown = false
  end
end

function DUMMY.activeChannelSpell()
  if not state.channelActive then return nil end
  if DUMMY.channelSpell then return DUMMY.channelSpell end
  if state.channelKind == "missiles" then return "Arcane Missiles"
  elseif state.channelKind == "evocation" then return "Evocation"
  elseif state.channelKind == "rapidRegen" then return "Rapid Regeneration" end
  return nil
end

function DUMMY.evalBracket(inner)
  local txt = tostring(inner or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if txt == "" then return true end
  local sh = try(IsShiftKeyDown) and true or false
  local ct = try(IsControlKeyDown) and true or false
  local al = try(IsAltKeyDown) and true or false
  local anyMod = sh or ct or al

  for rawTerm in (txt .. ","):gmatch("([^,]*),") do
    local term = rawTerm:gsub("^%s+", ""):gsub("%s+$", ""):lower()
    if term ~= "" then
      if term:sub(1, 1) == "@" or term:sub(1, 7) == "target=" then
        -- virtual target / cursor / mouseover always valid in practice dummy
      elseif term == "mod" or term == "modifier" then
        if not anyMod then return false end
      elseif term == "nomod" or term == "nomodifier" then
        if anyMod then return false end
      elseif term:sub(1, 4) == "mod:" or term:sub(1, 9) == "modifier:" then
        local vals = term:match(":(.*)$") or ""
        local hit = false
        for mv in (vals .. "/"):gmatch("([^/]*)/") do
          mv = mv:gsub("^%s+", ""):gsub("%s+$", "")
          if (mv == "shift" and sh) or (mv == "ctrl" and ct) or (mv == "alt" and al) then
            hit = true
            break
          end
        end
        if not hit then return false end
      elseif term:sub(1, 6) == "nomod:" or term:sub(1, 11) == "nomodifier:" then
        local vals = term:match(":(.*)$") or ""
        for mv in (vals .. "/"):gmatch("([^/]*)/") do
          mv = mv:gsub("^%s+", ""):gsub("%s+$", "")
          if (mv == "shift" and sh) or (mv == "ctrl" and ct) or (mv == "alt" and al) then
            return false
          end
        end
      elseif term == "channeling" then
        if not state.channelActive then return false end
      elseif term:sub(1, 11) == "channeling:" then
        if not state.channelActive then return false end
        local cur = tostring(DUMMY.activeChannelSpell() or ""):lower()
        local vals = term:match(":(.*)$") or ""
        local hit = false
        for sp in (vals .. "/"):gmatch("([^/]*)/") do
          sp = sp:gsub("^%s+", ""):gsub("%s+$", "")
          if sp ~= "" and cur == sp then hit = true; break end
        end
        if not hit then return false end
      elseif term == "nochanneling" then
        if state.channelActive then return false end
      elseif term:sub(1, 13) == "nochanneling:" then
        if state.channelActive then
          local cur = tostring(DUMMY.activeChannelSpell() or ""):lower()
          local vals = term:match(":(.*)$") or ""
          for sp in (vals .. "/"):gmatch("([^/]*)/") do
            sp = sp:gsub("^%s+", ""):gsub("%s+$", "")
            if sp ~= "" and cur == sp then return false end
          end
        end
      elseif term == "combat" or term == "exists" or term == "harm" or term == "nodead" then
        -- true in Practice Dummy
      elseif term == "nocombat" or term == "noexists" or term == "help" or term == "dead" then
        return false
      end
    end
  end
  return true
end

function DUMMY.evalClauseList(rest)
  for clause in (tostring(rest or "") .. ";"):gmatch("([^;]*);") do
    local s = clause
    local hasBrackets, matched = false, false
    while s:match("^%s*%[") do
      local blk, after = s:match("^%s*%[(.-)%]%s*(.*)$")
      if not blk then break end
      hasBrackets = true
      if DUMMY.evalBracket(blk) then matched = true end
      s = after
    end
    if (not hasBrackets) or matched then
      local trimmed = s:gsub("^%s+", ""):gsub("%s+$", "")
      if trimmed ~= "" then return trimmed end
      return nil
    end
  end
  return nil
end

function DUMMY.hasteMult()
  return state.berserking and 0.78 or 1.0
end

function DUMMY.stopCasting()
  local wasActive = state.castActive or state.channelActive
  local cancelledSpell = state.castSpell or DUMMY.activeChannelSpell()
  local wasWrath = state.castActive and (state.castKind == "wrath" or state.castSpell == "Arcane Wrath")
  local wasRapid = state.channelActive and state.channelKind == "rapidRegen"

  DUMMY.simCast = nil
  DUMMY.channelSpell = nil
  state.castActive = false
  state.castSpell = nil
  state.castProgress = 0
  state.auditionCastEnd = 0

  if wasRapid then
    onRapidRegenStop(true)
  elseif state.channelActive then
    state.channelActive = false
    state.channelKind = nil
    state.channelQueueReady = false
    state.auditionChannelEnd = 0
  end

  if wasWrath then
    state.wrathWindupAlpha = max(state.wrathWindupAlpha, 0.35)
    state.wrathZVel = max(state.wrathZVel, 0.50)
    state.wrathCancelling = true
    state.wrathCancelU = 0
    wakeHud()
  end

  if wasActive then
    local t = nowTime()
    onPivotShimmer()
    state.pendingInterrupt = { at = t, expires = t + 0.10, spell = cancelledSpell, alreadySnapped = true }
    wakeHud()
  end
  return wasActive
end

function DUMMY.startCast(spell, kind, dur)
  local t = nowTime()
  dur = max(0.2, dur or 2.0)
  state.castActive = true
  state.castSpell = spell
  state.castKind = kind
  state.castStart = t
  state.castEnd = t + dur
  state.castProgress = 0.01
  state.auditionCastEnd = 0
  DUMMY.simCast = { spell = spell, kind = kind, startT = t, endT = t + dur }

  if kind == "arcane" or kind == "wrath" then
    state.abPressDur = 0.36
    state.abPressT = 0.36
    if kind == "wrath" then
      state.wrathCancelling = false
      state.wrathCancelU = 0
      state.wrathProg = 0.02
      state.wrathWindupAlpha = max(state.wrathWindupAlpha, 0.14)
      state.wrathZVel = max(state.wrathZVel, 0.38)
    end
  elseif kind == "fire" or kind == "pyro" or kind == "scorch" or kind == "flamestrike" then
    state.firePressDur = 0.38
    state.firePressT = 0.38
  end
  wakeHud()
end

function DUMMY.finishCast(spell, isInstant)
  local t = nowTime()
  DUMMY.simCast = nil
  local hadRev = state.revelation and true or false
  if state.clearcasting then onClearcastSpend() end

  if spell == "Arcane Blast" then
    local nextS = min(4, state.abStacks + 1)
    local abDur = DUMMY.fastTimer and 10.0 or 15.0
    onArcaneBlastUpdate(nextS, t + abDur, false, false)
    local prevDriven = state.abAuraDriven
    state.abAuraDriven = true
    onCastRelease("Arcane Blast", isInstant)
    state.abAuraDriven = prevDriven
    local procChance = DUMMY.procMode == "high" and 0.60 or 0.25
    if DUMMY.rand() < procChance and not state.clearcasting then
      onClearcastGain(false)
    end
    if DUMMY.rand() < procChance then
      onMissileBarrageGain(t + 15.0, false)
    end
    if hadRev then
      onFireCrit(false)
    else
      local abCritChance = DUMMY.procMode == "high" and 0.55 or 0.35
      if DUMMY.rand() >= abCritChance then
        DUMMY.maybeProcRevelation(t)
      end
    end
    return
  end

  if spell == "Arcane Wrath" then
    onCastRelease("Arcane Wrath", isInstant)
    if hadRev then
      onFireCrit(false)
    else
      local awCritChance = DUMMY.procMode == "high" and 0.55 or 0.35
      if DUMMY.rand() >= awCritChance then
        DUMMY.maybeProcRevelation(t)
      end
    end
    return
  end

  if spell == "Pyroblast" then
    onCastRelease("Pyroblast", isInstant)
    local critChance = DUMMY.procMode == "high" and 0.80 or 0.45
    if hadRev or DUMMY.rand() < critChance then
      onFireCrit(false)
    else
      DUMMY.maybeProcRevelation(t)
    end
    return
  end

  if spell == "Fireball" or spell == "Scorch" or spell == "Fire Blast" then
    onCastRelease(spell, isInstant)
    local critChance = DUMMY.procMode == "high" and 0.80 or 0.45
    if hadRev or DUMMY.rand() < critChance then
      onFireCrit(false)
      local nextHu = min(3, state.heatingUp + 1)
      onHeatingUpUpdate(nextHu, t + 12.0, false)
    else
      DUMMY.maybeProcRevelation(t)
    end
    return
  end

  if spell == "Flamestrike" then
    onCastRelease("Flamestrike", isInstant)
    return
  end

  onCastRelease(spell, isInstant)
end

function DUMMY.completeSimCast()
  local sim = DUMMY.simCast
  if not sim then return end
  DUMMY.simCast = nil
  DUMMY.finishCast(sim.spell, false)
end

function DUMMY.castSpell(spell)
  if not DUMMY.active or not charConfig().enabled then return false end
  local t = nowTime()
  if state.pendingInterrupt then
    if not state.pendingInterrupt.alreadySnapped then
      consumePendingPivot()
    else
      state.pendingInterrupt = nil
    end
  end

  local haste = DUMMY.hasteMult()

  -- Off-GCD buffs & utility
  if spell == "Presence of Mind" then
    onPomGain(false)
    return true
  elseif spell == "Arcane Power" then
    onArcanePowerGain(15, t + 15, false)
    return true
  elseif spell == "Berserking" then
    onBerserkingGain(10, t + 10, false)
    return true
  elseif spell == "Combustion" then
    triggerEdgeFlash(1.0, 0.56, 0.16, 0.42, 0.68, "fire")
    addBurst("fireIgnite", { dur = 0.44, x = 165, y = 24, size = 112, r = 1.0, g = 0.64, b = 0.16, alpha = 0.88, spin = 1.8, sparks = 8 })
    impulseRecoil(0, -32, 1.1)
    if state.heatingUp < 3 then onHeatingUpUpdate(state.heatingUp + 1, t + 12.0, false) end
    wakeHud()
    return true
  elseif spell == "Counterspell" then
    playCue("stopcastPivot")
    addBurst("spellWave", { dur = 0.30, x = 0, y = -135, size = 118, r = 0.52, g = 0.78, b = 1.0, alpha = 0.76, spin = -3.0, sparks = 6 })
    wakeHud()
    return true
  elseif spell == "Ice Block" then
    if state.castActive or state.channelActive then DUMMY.stopCasting() end
    triggerEdgeFlash(0.42, 0.86, 1.0, 0.55, 0.72, "arcane")
    addBurst("periphArcane", { dur = 0.50, x = 0, y = -135, size = 152, r = 0.52, g = 0.90, b = 1.0, alpha = 0.80, spin = 1.2, sparks = 8 })
    wakeHud()
    return true
  elseif spell == "Cold Snap" then
    addBurst("readyGlint", { dur = 0.44, x = -165, y = 24, size = 104, r = 0.52, g = 0.92, b = 1.0, alpha = 0.86, sparks = 6 })
    wakeHud()
    return true
  elseif spell == "Blink" then
    addBurst("periphArcane", { dur = 0.36, x = 0, y = -135, size = 136, r = 0.66, g = 0.52, b = 1.0, alpha = 0.78, spin = 2.4, sparks = 6 })
    impulseRecoil(0, -28, 0.9)
    wakeHud()
    return true
  end

  -- Instant GCD spells
  if spell == "Fire Blast" then
    DUMMY.finishCast("Fire Blast", true)
    return true
  elseif spell == "Arcane Barrage" then
    local hadRev = state.revelation and true or false
    if state.clearcasting then onClearcastSpend() end
    onCastRelease("Arcane Barrage", true)
    if hadRev then
      onFireCrit(false)
    else
      local abCritChance = DUMMY.procMode == "high" and 0.55 or 0.35
      if DUMMY.rand() >= abCritChance then
        DUMMY.maybeProcRevelation(t)
      end
    end
    return true
  elseif spell == "Arcane Explosion" then
    if state.clearcasting then onClearcastSpend() end
    onCastRelease("Arcane Explosion", true)
    return true
  end

  -- Channeled spells
  if spell == "Arcane Missiles" then
    if state.clearcasting then onClearcastSpend() end
    local wasMb = state.missileBarrage and true or false
    if wasMb then onMissileBarrageEnd() end
    onArcaneBlastUpdate(0, 0, false, false)
    local dur = (wasMb and 2.5 or 4.0) * haste
    state.channelActive = true
    state.channelKind = "missiles"
    state.channelFast = wasMb
    state.channelStart = t
    state.channelEnd = t + dur
    state.channelProgress = 0
    state.channelTicks = 0
    state.channelNextTick = t + 0.08
    state.channelQueueReady = false
    DUMMY.channelSpell = "Arcane Missiles"
    wakeHud()
    return true
  elseif spell == "Evocation" then
    local dur = 8.0 * haste
    state.channelActive = true
    state.channelKind = "evocation"
    state.channelFast = false
    state.channelStart = t
    state.channelEnd = t + dur
    state.channelProgress = 0
    state.channelQueueReady = false
    state.lowMana = false
    DUMMY.channelSpell = "Evocation"
    wakeHud()
    return true
  elseif spell == "Rapid Regeneration" then
    state.channelActive = true
    state.channelKind = "rapidRegen"
    state.channelFast = false
    state.channelStart = t
    state.channelEnd = t + 6.0
    state.channelProgress = 0
    state.lowHealth = false
    DUMMY.channelSpell = "Rapid Regeneration"
    wakeHud()
    return true
  end

  -- Casted spells (honoring PoM instant & Fast 1.5s Pyroblast!)
  if spell == "Arcane Blast" then
    if state.pom then
      DUMMY.finishCast("Arcane Blast", true)
    else
      DUMMY.startCast("Arcane Blast", "arcane", 2.5 * haste)
    end
    return true
  elseif spell == "Arcane Wrath" then
    if state.pom then
      DUMMY.finishCast("Arcane Wrath", true)
    else
      DUMMY.startCast("Arcane Wrath", "wrath", 3.1 * haste)
    end
    return true
  elseif spell == "Fireball" then
    if state.pom then
      DUMMY.finishCast("Fireball", true)
    else
      DUMMY.startCast("Fireball", "fire", 2.5 * haste)
    end
    return true
  elseif spell == "Scorch" then
    if state.pom then
      DUMMY.finishCast("Scorch", true)
    else
      DUMMY.startCast("Scorch", "scorch", 1.5 * haste)
    end
    return true
  elseif spell == "Pyroblast" then
    if state.pom then
      DUMMY.finishCast("Pyroblast", true)
    elseif state.fastPyroReady then
      DUMMY.startCast("Pyroblast", "pyro", 1.5 * haste)
    else
      DUMMY.startCast("Pyroblast", "pyro", 3.5 * haste)
    end
    return true
  elseif spell == "Flamestrike" then
    if state.pom then
      DUMMY.finishCast("Flamestrike", true)
    else
      DUMMY.startCast("Flamestrike", "flamestrike", 3.0 * haste)
    end
    return true
  end
  return false
end

function DUMMY.execMacro(body)
  local txt = safeStr(body)
  if not txt or txt == "" then return end
  local gcdUsed = false
  local lineIdx = 0
  for rawLine in (txt .. "\n"):gmatch("([^\r\n]*)\r?\n") do
    lineIdx = lineIdx + 1
    local line = rawLine:gsub("^%s+", ""):gsub("%s+$", "")
    if line ~= "" and line:sub(1, 1) ~= "#" then
      local cmd, rest = line:match("^(/%S+)%s*(.-)%s*$")
      if cmd then
        cmd = cmd:lower()
        if cmd == "/stopcasting" then
          local allow = true
          if rest ~= "" and rest:match("^%s*%[") then
            local matched = false
            local s = rest
            while s:match("^%s*%[") do
              local blk, after = s:match("^%s*%[(.-)%]%s*(.*)$")
              if not blk then break end
              if DUMMY.evalBracket(blk) then matched = true end
              s = after
            end
            allow = matched
          end
          if allow then DUMMY.stopCasting() end
        elseif cmd == "/cast" or cmd == "/castrandom" or cmd == "/castsequence" or cmd == "/use" then
          local picked = DUMMY.evalClauseList(rest)
          if picked then
            local targetSpell = nil
            if cmd == "/castsequence" then
              local seqStr = picked:gsub("^[Rr][Ee][Ss][Ee][Tt]=%S+%s*", "")
              local list = {}
              for part in (seqStr .. ","):gmatch("([^,]*),") do
                local cleaned = DUMMY.cleanSpellTarget(part)
                if cleaned then list[#list + 1] = cleaned end
              end
              if #list > 0 then
                local seqKey = txt .. "#" .. lineIdx
                local idx = ((DUMMY.seqState[seqKey] or 0) % #list) + 1
                DUMMY.seqState[seqKey] = idx
                targetSpell = DUMMY.matchSpellName(list[idx])
              end
            elseif cmd == "/castrandom" then
              local list = {}
              for part in (picked .. ","):gmatch("([^,]*),") do
                local canon = DUMMY.matchSpellName(part)
                if canon then list[#list + 1] = canon end
              end
              if #list > 0 then
                local idx = min(#list, floor(DUMMY.rand() * #list) + 1)
                targetSpell = list[idx]
              end
            else
              targetSpell = DUMMY.matchSpellName(picked)
            end

            if targetSpell then
              if DUMMY.OFF_GCD[targetSpell] then
                DUMMY.castSpell(targetSpell)
              elseif not gcdUsed then
                if not (state.castActive or state.channelActive) then
                  DUMMY.castSpell(targetSpell)
                end
                gcdUsed = true
              end
            end
          end
        end
      end
    end
  end
end

function DUMMY.onKeyPressed(entry)
  if not DUMMY.active or not entry then return end
  if inCombat() then
    DUMMY.stop("Entered combat — Practice Dummy exited.")
    return
  end
  if entry.kind == "macro" and entry.body then
    DUMMY.execMacro(entry.body)
  elseif entry.kind == "spell" and entry.spell then
    if not DUMMY.OFF_GCD[entry.spell] and (state.castActive or state.channelActive) then return end
    DUMMY.castSpell(entry.spell)
  end
end

function DUMMY.onEscapePressed()
  if not DUMMY.active then return end
  if state.castActive or state.channelActive then
    DUMMY.stopCasting()
  else
    DUMMY.stop()
  end
end

function DUMMY.resetState()
  DUMMY.simCast = nil
  DUMMY.channelSpell = nil
  DUMMY.seqState = {}
  state.castActive = false
  state.castSpell = nil
  state.castProgress = 0
  state.auditionCastEnd = 0
  state.channelActive = false
  state.channelKind = nil
  state.channelQueueReady = false
  state.auditionChannelEnd = 0
  state.pendingInterrupt = nil
  state.wrathWindupAlpha = 0
  state.wrathCancelling = false
  state.wrathCancelU = 0
  state.wrathZVel = 0
  state.wrathReleaseAge = -1
  state.wrathReleaseFlashEnv = 0
  state.pomReleaseAge = -1
  state.pomReleaseFlashEnv = 0
  state.castReleaseFlashT = 0
  state.berserkVis = 0
  state.berserkZVel = 0
  state.fireBlastOnCd = false
  state.fireBlastCdEnd = 0
  state.fireBlastCdLocal = false
  state.edgeFlashT = 0
  state.lowMana = false
  state.lowHealth = false
  state.bursts = {}
  onArcaneBlastUpdate(0, 0, false, false)
  onHeatingUpUpdate(0, 0, false)
  onMissileBarrageEnd()
  V5.onRevelationEnd()
  if state.clearcasting then state.clearcasting = false; state.auditionClearcastEnd = 0 end
  if state.pom then state.pom = false; state.auditionPomEnd = 0 end
  onArcanePowerEnd()
  onBerserkingEnd()
  pcall(stepAndDraw, 0)
end

function DUMMY.jumpAbWarn()
  if not charConfig().enabled then return end
  local stacks = state.abStacks > 0 and state.abStacks or 4
  onArcaneBlastUpdate(stacks, nowTime() + 7.9, false, false)
  V5.updateAbWarnState()
  wakeHud()
end

function DUMMY.refreshBar()
  local bar = DUMMY.bar
  if not bar then return end
  local n = #(DUMMY.boundList or {})
  if bar.statusText then
    bar.statusText:SetText(format("PRACTICE DUMMY · %d hotkey%s live", n, n == 1 and "" or "s"))
  end
  if bar.procBtn then
    local lbl = DUMMY.procMode == "high" and "Procs: High" or "Procs: Normal"
    bar.procBtn:SetText(lbl)
    if bar.procBtn.labelText then bar.procBtn.labelText:SetText(lbl) end
  end
end

function DUMMY.buildBar()
  if DUMMY.bar then return DUMMY.bar end
  local bar = try(CreateFrame, "Frame", "FantasyForceJuiceDummyBar", UIParent)
  if not bar then return nil end
  local ui = ns.ff and ns.ff.ui
  local bs = ns.btnSkin

  bar:SetSize(568, 34)
  bar:SetPoint("TOP", UIParent, "TOP", 0, -26)
  try(bar.SetFrameStrata, bar, "MEDIUM")
  try(bar.SetFrameLevel, bar, 30)
  try(bar.SetMovable, bar, true)
  try(bar.SetClampedToScreen, bar, true)
  try(bar.EnableMouse, bar, true)
  try(bar.RegisterForDrag, bar, "LeftButton")
  bar:SetScript("OnDragStart", function(self) try(self.StartMoving, self) end)
  bar:SetScript("OnDragStop", function(self) try(self.StopMovingOrSizing, self) end)

  local border = bar:CreateTexture(nil, "BACKGROUND")
  border:SetAllPoints(bar)
  try(border.SetColorTexture, border, 0.78, 0.62, 0.26, 0.96)
  local bg = bar:CreateTexture(nil, "BORDER")
  bg:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -1)
  bg:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -1, 1)
  try(bg.SetColorTexture, bg, 0.08, 0.06, 0.06, 0.94)
  if ui and ui.addDropShadow then ui.addDropShadow(bar, { pad = 16, oy = -3, alpha = 0.55 }) end

  -- Status badge (hover tooltip shows every detected hotkey -> spell/macro!)
  local statusBtn = try(CreateFrame, "Button", nil, bar)
  statusBtn:SetSize(228, 22)
  statusBtn:SetPoint("LEFT", bar, "LEFT", 8, 0)
  local statusText = statusBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  statusText:SetPoint("LEFT", statusBtn, "LEFT", 4, 0)
  statusText:SetTextColor(0.98, 0.86, 0.44, 1)
  bar.statusBtn = statusBtn
  bar.statusText = statusText
  statusBtn:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:SetText("Practice Dummy — Live Hotkeys", 1, 0.86, 0.36)
    local list = DUMMY.boundList or {}
    if #list == 0 then
      GameTooltip:AddLine("No Mage spell or macro hotkeys found on action bars or keybinds.", 0.85, 0.82, 0.76, true)
    else
      for _, item in ipairs(list) do
        local tag = item.entry.kind == "macro" and ("[Macro] " .. tostring(item.entry.label)) or tostring(item.entry.label)
        GameTooltip:AddDoubleLine(item.key, tag, 1, 0.92, 0.62, 0.84, 0.92, 1)
      end
    end
    GameTooltip:AddDoubleLine("ESCAPE", "Cancel Cast / Exit Dummy", 1, 0.64, 0.56, 0.90, 0.86, 0.80)
    GameTooltip:Show()
  end)
  statusBtn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

  local pillStyle = {
    kind = "pill",
    fill = { 0.16, 0.13, 0.11, 0.96 },
    edge = { 0.68, 0.54, 0.26, 0.96 },
    text = { 0.96, 0.90, 0.76, 1.00 },
  }
  local exitStyle = {
    kind = "pill",
    fill = { 0.30, 0.10, 0.10, 0.96 },
    edge = { 0.86, 0.44, 0.30, 0.98 },
    text = { 1.00, 0.88, 0.82, 1.00 },
  }

  local function mkPill(x, w, label, styleSpec, onClick, tipTitle, tipBody)
    local b = try(CreateFrame, "Button", nil, bar)
    if not b then return nil end
    b:SetSize(w, 22)
    b:SetPoint("LEFT", bar, "LEFT", x, 0)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER")
    fs:SetText(label)
    b.labelText = fs
    b:SetText(label)
    if bs and type(bs.skinButton) == "function" then
      bs.skinButton(b, {
        kind = styleSpec.kind,
        label = fs,
        fill = styleSpec.fill,
        edge = styleSpec.edge,
        text = styleSpec.text,
      })
    end
    b:SetScript("OnClick", onClick)
    if ui and ui.tip then ui.tip(b, tipTitle, tipBody) end
    return b
  end

  bar.procBtn = mkPill(242, 92, "Procs: High", pillStyle, function()
    DUMMY.procMode = DUMMY.procMode == "high" and "normal" or "high"
    DUMMY.refreshBar()
  end, "Proc & Crit Rate", "Toggle simulated proc/crit frequency live: High (~60% procs / 80% crits) vs Normal (~25% procs / 45% crits).")

  bar.abWarnBtn = mkPill(340, 76, "AB -> 7.9s", pillStyle, function()
    DUMMY.jumpAbWarn()
  end, "Arcane Charge < 8s Warning", "Jump active Arcane Charge timer to 7.9s (or set 4 stacks at 7.9s if idle) to test the < 8.0s amber drain warning.")

  bar.resetBtn = mkPill(422, 56, "Reset", pillStyle, function()
    DUMMY.resetState()
  end, "Reset Dummy State", "Clear all simulated stacks, buffs, active casts, and timers cleanly.")

  bar.exitBtn = mkPill(484, 76, "Exit (Esc)", exitStyle, function()
    DUMMY.stop()
  end, "Exit Practice Dummy", "Restore all normal WoW keybinds and exit Practice Dummy mode (or press Esc while idle).")

  bar:Hide()
  bar:SetScript("OnHide", function()
    if DUMMY.active then DUMMY.stop() end
  end)
  DUMMY.bar = bar
  DUMMY.refreshBar()
  return bar
end

function DUMMY.start()
  if inCombat() then
    chatPrint("Cannot start Practice Dummy while in combat.")
    return false
  end
  if not charConfig().enabled then
    CJ.setOption("enabled", true)
  end
  local count = DUMMY.scanKeybinds()
  DUMMY.active = true
  DUMMY.armBindings()
  local bar = DUMMY.buildBar()
  DUMMY.refreshBar()
  if bar then bar:Show() end
  if CJ.refreshPanel then CJ.refreshPanel() end
  chatPrint(format("Practice Dummy ON — %d hotkey%s live (press Esc to cancel cast or exit).", count, count == 1 and "" or "s"))
  return true
end

function DUMMY.stop(reason)
  local was = DUMMY.active
  DUMMY.active = false
  DUMMY.simCast = nil
  DUMMY.channelSpell = nil
  DUMMY.disarmBindings()
  if DUMMY.bar and DUMMY.bar:IsShown() then
    DUMMY.bar:Hide()
  end
  if was then
    state.castActive = false
    state.castSpell = nil
    state.castProgress = 0
    state.channelActive = false
    state.channelKind = nil
    state.channelQueueReady = false
    state.revelation = false
    state.revelationEnd = 0
    state.revelationRemaining = 0
    state.auditionRevelationEnd = 0
    scanPlayerAuras()
    if CJ.refreshPanel then CJ.refreshPanel() end
    chatPrint(reason or "Practice Dummy exited — normal keybinds restored.")
  end
  return false
end

function DUMMY.toggle()
  if DUMMY.active then return DUMMY.stop() end
  return DUMMY.start()
end

function CJ.startDummy(arg)
  local a = tostring(arg or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
  local rp = CJ.profiles and CJ.profiles.ROGUE
  if a:match("^rogue") then
    local preset = a:match("26") and "26" or (a:match("60") and "60" or nil)
    if CJ.activeClass() ~= "ROGUE" and not inCombat() then
      CJ.setPreviewClass("rogue")
    end
    if rp and rp.startDummy then return rp.startDummy(preset) end
  elseif a == "mage" then
    if CJ.activeClass() ~= "MAGE" and not inCombat() then
      CJ.setPreviewClass("mage")
    end
    return DUMMY.start()
  end
  local prof = CJ.activeProfile()
  if type(prof) == "table" and prof.startDummy then
    return prof.startDummy(a ~= "" and a or nil)
  end
  return DUMMY.start()
end

function CJ.stopDummy(reason)
  local rp = CJ.profiles and CJ.profiles.ROGUE
  if rp and rp.isDummyActive and rp.isDummyActive() and rp.stopDummy then
    return rp.stopDummy(reason)
  end
  return DUMMY.stop(reason)
end

function CJ.toggleDummy(arg)
  local a = tostring(arg or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
  if a ~= "" then
    if a == "off" then return CJ.stopDummy() end
    return CJ.startDummy(a)
  end
  local rp = CJ.profiles and CJ.profiles.ROGUE
  if rp and rp.isDummyActive and rp.isDummyActive() and rp.stopDummy then
    return rp.stopDummy()
  end
  if DUMMY.active then return DUMMY.stop() end
  return CJ.startDummy()
end

-- ------------------------------------------------------------------ /ff juice Control & Audition Panel --
local AUDITION_SPECS = {
  { key = "arcaneblast",     label = "Arcane Charge +1 (1..4)",  tip = "Steps Arcane Charge 1..4 with living Arcane wing, smooth 4x4 orbs, #.# timer & JuiceAb4Overcharge.ogg at 4/4." },
  { key = "ablowwarn",       label = "Arcane Charge < 8s Warn",  tip = "Sets 4/4 Arcane Charge at 7.9s remaining: amber #.# timer, draining wing fill & amber-violet overstack warning." },
  { key = "wrathcast",       label = "Arcane Wrath (Cast -> R9)",tip = "Full 3.1s Arcane Wrath R8b camera-ward 3D Z-push cast -> R9 soft release flash & forward toward-target Z-launch pulse." },
  { key = "wrathcancel",     label = "Arcane Wrath Cancel",      tip = "Mid-cast Arcane Wrath cancel at 60% with smooth Z-coast dissolve & JuiceStopcastSnap.ogg." },
  { key = "heatingup",       label = "Heating Up +1 (1..3)",     tip = "#1 Priority: steps Heating Up 1..3 with living Fire wing, clean 3 flaming orbs, bare #.# timer & JuiceFastPyro.ogg at 3/3." },
  { key = "missilebarrage",  label = "Missile Barrage",          tip = "Priority #3: v5 JuiceMbSigil & JuiceMbWisps flanking cues + JuiceMissileBarrage.ogg." },
  { key = "berserking",      label = "Berserking (Speed Lines)",  tip = "Troll Berserking: red & voodoo-green side framing + 3D forward-into-world haste speed lines." },
  { key = "overdrive",       label = "Overdrive (AP + Berserk)", tip = "Arcane Power + Berserking braided Overdrive + JuiceOverdrive.ogg." },
  { key = "pomwrath",        label = "PoM + Wrath Instant",      tip = "Instant braided starlight-gold & electric-violet R9 soft release flash & forward target pulse." },
  { key = "rapidregen",      label = "Rapid Regen (6s)",          tip = "Troll 6s channeled heal: lush jade-emerald fluid conduit & emerald HyperHDR wash." },
  { key = "flamestrike",     label = "Flamestrike (AoE)",         tip = "Molten fiery flanking pillar blooms + rising embers + warm HyperHDR perimeter flash." },
  { key = "arcaneexplosion", label = "Arcane Explosion (AoE)",    tip = "Translucent rotating shockwave ring + violet-blue HyperHDR pulse (spam wave 1..4)." },
  { key = "clearcast",       label = "Clearcasting",             tip = "v5 JuiceClearcastPrism & JuiceClearcastHalo peripheral cues + JuiceClearcast.ogg." },
  { key = "critkill",        label = "Fire Crit / Kill",          tip = "Solar-amber peripheral crit burst + Killing Blow streak & micro-spring recoil." },
  { key = "interrupt",       label = "Enemy Interrupt",           tip = "Genuine enemy interrupt shatter + JuiceInterrupt.ogg + red horizontal recoil." },
  { key = "lowmana",         label = "Low Mana",                  tip = "Deep ocean-sapphire HyperHDR breath + low-mana chime." },
  { key = "revelation",      label = "Revelation (100% Crit)",    tip = "Enchant Weapon - Revelation proc: radiant sun-gold upper-crown starburst (+100% Crit on next direct spell) + subtle top-edge HyperHDR kiss." },
}

local function makePillRow(parent, ui, labelText, yRow, pillW, gap, specs, onPick)
  local lbl = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  lbl:SetPoint("TOPLEFT", parent, "TOPLEFT", 14, yRow - 5)
  lbl:SetText(labelText)

  local bs = ns.btnSkin
  local pillOnStyle = {
    fill = { 0.36, 0.25, 0.08, 0.98 },
    edge = { 0.94, 0.76, 0.28, 1.00 },
    text = { 1.00, 0.95, 0.76, 1.00 },
  }
  local pillOffStyle = {
    fill = { 0.13, 0.11, 0.10, 0.95 },
    edge = { 0.42, 0.36, 0.28, 0.92 },
    text = { 0.84, 0.80, 0.74, 1.00 },
  }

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
      if bs and type(bs.skinButton) == "function" then
        pb.border:Hide()
        pb.bg:Hide()
        bs.skinButton(pb, {
          kind = "pill",
          label = pb.text,
          fill = pillOffStyle.fill,
          edge = pillOffStyle.edge,
          text = pillOffStyle.text,
        })
      end
      pb.value = spec[1]
      pb:SetScript("OnClick", function(self) onPick(self.value) end)
      ui.tip(pb, spec[2], spec[3])
      row.buttons[i] = pb
    end
  end
  function row.set(val)
    for _, pb in ipairs(row.buttons) do
      local active = pb.value == val
      if pb._ffBtnSkin and bs and type(bs.setButtonStyle) == "function" then
        bs.setButtonStyle(pb, active and pillOnStyle or pillOffStyle, true)
      elseif active then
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

  local W, H = 502, 654
  local f = ui.makeChrome("CombatJuicePanel", "Combat Juice v5 — Arcane/Fire (32/16/3)", W, H, false)
  if not f then return nil end
  if ui and ui.addDropShadow then ui.addDropShadow(f, { pad = 22, oy = -4, alpha = 0.62 }) end

  local bs = ns.btnSkin
  local p = { frame = f, auditionButtons = {}, W = W, mageSpecs = AUDITION_SPECS }
  CJ.panel = p

  -- Dedicated skinned forged crimson-gold close button strictly above NineSlice
  local rawClose = f.CloseButton
  local closeBtn = try(CreateFrame, "Button", nil, f)
  if closeBtn then
    closeBtn:SetSize(20, 20)
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -2)
    closeBtn:SetScript("OnClick", function() f:Hide() end)
    ui.tip(closeBtn, "Close", "Close Combat Juice v5 panel.")
    if bs and type(bs.skinClose) == "function" then
      bs.skinClose(closeBtn)
    else
      local lbl = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
      lbl:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
      lbl:SetText("X")
      closeBtn.labelText = lbl
    end
    local baseLvl = safeNum(try(f.GetFrameLevel, f), 1)
    local nineLvl = f.NineSlice and safeNum(try(f.NineSlice.GetFrameLevel, f.NineSlice), 0) or 0
    local prevCloseLvl = rawClose and safeNum(try(rawClose.GetFrameLevel, rawClose), 0) or 0
    try(closeBtn.SetFrameLevel, closeBtn, max(baseLvl + 15, nineLvl + 15, prevCloseLvl + 5))
    if rawClose and rawClose ~= closeBtn then rawClose:Hide() end
    f.CloseButton = closeBtn
    p.closeBtn = closeBtn
  end

  local audBtnStyle = {
    kind = "button",
    fill = { 0.18, 0.13, 0.10, 0.96 },
    edge = { 0.72, 0.56, 0.26, 0.96 },
    text = { 0.96, 0.90, 0.76, 1.00 },
  }
  local footBtnStyle = {
    kind = "button",
    fill = { 0.15, 0.12, 0.10, 0.96 },
    edge = { 0.64, 0.50, 0.24, 0.95 },
    text = { 0.94, 0.88, 0.74, 1.00 },
  }

  -- Section 1: Live Toggles, Style A/B/C, HUD Timers & Intensity
  local topBox = try(CreateFrame, "Frame", nil, f)
  topBox:SetSize(W - 24, 238)
  topBox:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -32)
  ui.panel(topBox, ui.LOOK.side, 0, 22)
  p.topBox = topBox
  p.audBtnStyle = audBtnStyle
  p.footBtnStyle = footBtnStyle

  local topHdr = topBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  topHdr:SetPoint("LEFT", topBox, "TOPLEFT", 10, -11)
  topHdr:SetText("Live Controls  (instant, no reload)")

  p.enabledCb = ui.check(topBox, 10, -26, "Enabled", function(on) CJ.setOption("enabled", on) end,
    "Turn Arcane/Fire Combat Juice visuals and audio on or off immediately.")
  p.audioCb = ui.check(topBox, 140, -26, "Custom Audio", function(on) CJ.setOption("audio", on) end,
    "Play custom multi-variant Arcane/Fire audio cues on SFX channel.")
  p.vignettesCb = ui.check(topBox, 294, -26, "Edge Magic", function(on) CJ.setOption("vignettes", on) end,
    "Border-flush 4-edge organic nebula, Arcane Wrath 3D Z-forward camera push, R9 soft release flash & target pulse, and Berserking forward speed lines.")
  p.hyperHdrCb = ui.check(topBox, 10, -56, "HyperHDR Edge Boost", function(on) CJ.setOption("hyperHdr", on) end,
    "Drive 125-LED 32:9 HyperHDR room lighting across the outer frame, interior horizontal/flanking bars, and center 5-LED ring.")

  p.hyperRow = makePillRow(topBox, ui, "HyperHDR:", -88, 120, 8, {
    { "standard", "Standard", "Balanced HyperHDR wall ambience with gentle interior reach." },
    { "punchy",   "Punchy",   "Default: strong 125-LED outer frame + interior bar punch tuned for 32:9 G9 clarity." },
    { "max",      "Max Wall", "Maximum room-light spectacle across all 125 LEDs + punchier release flashes." },
  }, function(v) CJ.setOption("hyperHdrLevel", v) end)

  p.styleRow = makePillRow(topBox, ui, "HUD Style:", -118, 120, 8, {
    { "organic", "Organic Arts",  "Style A (default): Living curved Arcane & Fire wings, smooth 4x4 flipbook orbs, Arcane Charge #.# timer + <8s drain warning, and floating lower plasma ley-line." },
    { "conduit", "Lower Conduit", "Style B: Open sides, sculpted antique-bronze lower fluid conduits + 4/3 jewel pips & outer brackets." },
    { "minimal", "Minimalist",    "Style C: HyperHDR-first slim lower energy thread + tiny jewel pips." },
  }, function(v) CJ.setOption("style", v) end)

  p.timersRow = makePillRow(topBox, ui, "HUD Timers:", -148, 120, 8, {
    { "low", "Always / Warning", "Arcane Charge #.# timer always shown with <8.0s amber drain warning & <=3.0s coral alert; HU3, Burst & Missile Barrage timers shown cleanly." },
    { "off", "Off",              "Pure visual HUD — hide all HUD countdown numerals." },
  }, function(v) CJ.setOption("timers", v) end)

  p.intensityRow = makePillRow(topBox, ui, "Intensity:", -178, 120, 8, {
    { "subtle",   "Subtle",   "Restrained bursts, smaller recoil, gentle perimeter wash." },
    { "balanced", "Balanced", "Clean ARPG feedback tuned for 32:9 raid & dungeon clarity." },
    { "bold",     "Bold",     "Larger bursts, punchier micro-recoil, richer HyperHDR wash." },
  }, function(v) CJ.setOption("intensity", v) end)

  p.profileRow = makePillRow(topBox, ui, "Class:", -208, 120, 8, {
    { "auto",  "Auto",  "Automatically match your live character class (Mage or Rogue)." },
    { "MAGE",  "Mage",  "Out-of-combat preview: Arcane/Fire Mage Combat Juice v5." },
    { "ROGUE", "Rogue", "Out-of-combat preview: Subtlety Rogue Combat Juice v5." },
  }, function(v) CJ.setPreviewClass(v) end)

  -- Section 2: Live Audition Grid (2-column grid, generous width, zero clipping)
  local audBox = try(CreateFrame, "Frame", nil, f)
  audBox:SetSize(W - 24, 328)
  audBox:SetPoint("TOPLEFT", topBox, "BOTTOMLEFT", 0, -8)
  ui.panel(audBox, ui.LOOK.side, 0, 22)
  p.audBox = audBox

  local audHdr = audBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  audHdr:SetPoint("LEFT", audBox, "TOPLEFT", 10, -11)
  audHdr:SetText("Live Audition  (Combat Juice v5 preview in town)")
  p.audHdr = audHdr

  local cols, btnW, btnH, gapX, gapY = 2, 221, 26, 12, 6
  local startX, startY = 12, -32
  for i, spec in ipairs(AUDITION_SPECS) do
    local col = (i - 1) % cols
    local row = floor((i - 1) / cols)
    local bx = startX + col * (btnW + gapX)
    local by = startY - row * (btnH + gapY)
    local b
    b = ui.button(audBox, bx, by, btnW, spec.label, function()
      if b and b._cjKey then
        CJ.audition(b._cjKey)
      else
        CJ.audition(spec.key)
      end
    end, spec.tip)
    if b then
      b._cjKey = spec.key
      b._cjTipTitle = spec.label
      b._cjTipBody = spec.tip
      b:SetHeight(btnH)
      if bs and type(bs.skinButton) == "function" then bs.skinButton(b, audBtnStyle) end
      p.auditionButtons[#p.auditionButtons + 1] = b
    end
  end

  -- Section 3: Bottom Utility Row (Practice Dummy + Forever Probe + Reset Defaults)
  local footY = -590
  local dummyBtnStyle = {
    kind = "button",
    fill = { 0.28, 0.19, 0.08, 0.98 },
    edge = { 0.90, 0.72, 0.28, 0.98 },
    text = { 1.00, 0.94, 0.74, 1.00 },
  }
  p.dummyBtn = ui.button(f, 12, footY, 200, "Practice Dummy (/ff dummy)", function()
    CJ.toggleDummy()
  end, "Practice Combat Juice v5 out of combat with your exact live hotkeys & custom macros (Esc to cancel cast or exit).")
  if p.dummyBtn then
    p.dummyBtn:SetHeight(26)
    p.dummyBtn:ClearAllPoints()
    p.dummyBtn:SetPoint("TOPLEFT", audBox, "BOTTOMLEFT", 0, -8)
    if bs and type(bs.skinButton) == "function" then bs.skinButton(p.dummyBtn, dummyBtnStyle) end
  end

  p.probeBtn = ui.button(f, 220, footY, 154, "Forever Probe", function()
    CJ.toggleProbe()
  end, "Record clean vs issecretvalue combat events and non-secret player aura names on WoW Forever 12.0 (/ff juiceprobe).")
  if p.probeBtn then
    p.probeBtn:SetHeight(26)
    p.probeBtn:ClearAllPoints()
    p.probeBtn:SetPoint("TOPLEFT", audBox, "BOTTOMLEFT", 208, -8)
    if bs and type(bs.skinButton) == "function" then bs.skinButton(p.probeBtn, footBtnStyle) end
  end

  p.resetBtn = ui.button(f, 382, footY, 108, "Reset Defaults", function()
    CJ.resetDefaults()
  end, "Restore defaults: Combat Juice off, HyperHDR Edge Boost off, Organic Arts, Always / Warning timers, and Balanced intensity.")
  if p.resetBtn then
    p.resetBtn:SetHeight(26)
    p.resetBtn:ClearAllPoints()
    p.resetBtn:SetPoint("TOPLEFT", audBox, "BOTTOMLEFT", 370, -8)
    if bs and type(bs.skinButton) == "function" then bs.skinButton(p.resetBtn, footBtnStyle) end
  end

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
  if p.hyperRow and p.hyperRow.set then p.hyperRow.set(cfg.hyperHdrLevel) end
  if p.styleRow and p.styleRow.set then p.styleRow.set(cfg.style) end
  if p.timersRow and p.timersRow.set then p.timersRow.set(cfg.timers) end
  if p.intensityRow and p.intensityRow.set then p.intensityRow.set(cfg.intensity) end
  if p.profileRow and p.profileRow.set then p.profileRow.set(CJ.previewClass or "auto") end
  local rp = CJ.profiles and CJ.profiles.ROGUE
  local rogueOn = (CJ.activeClass() == "ROGUE") and rp ~= nil
  if rp and rp.syncPanel then
    rp.syncPanel(p, rogueOn)
  end
  local anyDummy = DUMMY.active or (rp and rp.isDummyActive and rp.isDummyActive())
  if p.dummyBtn then
    p.dummyBtn:SetText(anyDummy and "Stop Dummy (/ff dummy)" or "Practice Dummy (/ff dummy)")
  end
  if p.probeBtn then
    p.probeBtn:SetText(probe.active and "Probe: ON" or "Forever Probe")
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
  elseif arg == "dummy" then
    CJ.toggleDummy()
    return nil
  elseif arg == "dummy on" then
    CJ.startDummy()
    return nil
  elseif arg == "dummy off" then
    CJ.stopDummy()
    return nil
  elseif arg:sub(1, 6) == "dummy " then
    CJ.startDummy(arg:sub(7))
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
  elseif arg == "rogue" or arg == "mage" or arg == "auto" then
    CJ.setPreviewClass(arg)
    return "Combat Juice class profile: " .. tostring(CJ.activeClass()) .. "."
  elseif INTENSITY_SCALE[arg] then
    CJ.setOption("intensity", arg)
    return "Combat Juice intensity: " .. arg .. "."
  elseif arg == "reset" then
    CJ.resetDefaults()
    return "Combat Juice reset to defaults."
  elseif arg == "rev" or arg == "revelation" then
    if CJ.audition("revelation") then return "Combat Juice audition: Revelation (100% Crit)." end
    return "Combat Juice is off (/ff juice on)."
  end
  local testArg = arg:match("^test%s+(%S+)$")
  if testArg then
    if CJ.audition(testArg) then return "Combat Juice audition: " .. testArg .. "." end
    return "Combat Juice is off or unknown audition: " .. testArg .. "."
  end
  local profArg = arg:match("^profile%s+(%S+)$") or arg:match("^class%s+(%S+)$")
  if profArg and (profArg == "auto" or profArg == "mage" or profArg == "rogue") then
    CJ.setPreviewClass(profArg)
    return "Combat Juice class profile: " .. tostring(CJ.activeClass()) .. "."
  end
  local presetArg = arg:match("^preset%s+(%S+)$")
  if presetArg and CJ.profiles and CJ.profiles.ROGUE and CJ.profiles.ROGUE.setPreset then
    local applied = CJ.profiles.ROGUE.setPreset(presetArg)
    if applied then return "Combat Juice Rogue preset: " .. applied .. "." end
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
  local hyperArg = arg:match("^hyper%s+(%S+)$")
  if hyperArg then
    if hyperArg == "on" then
      CJ.setOption("hyperHdr", true)
      return "Combat Juice HyperHDR: on (" .. charConfig().hyperHdrLevel .. ")."
    elseif hyperArg == "off" then
      CJ.setOption("hyperHdr", false)
      return "Combat Juice HyperHDR: off."
    elseif HYPER.LEVEL_SCALE[hyperArg] then
      CJ.setOption("hyperHdrLevel", hyperArg)
      return "Combat Juice HyperHDR: " .. hyperArg .. "."
    end
  end
  CJ.togglePanel()
  return nil
end

-- Shared core primitives exposed to class profile modules (CombatJuiceRogue.lua, CombatJuiceRoguePractice.lua)
CJ.core = {
  MEDIA = MEDIA,
  WHITE = WHITE,
  FONT = FONT,
  try = try,
  isSecret = isSecret,
  safeNum = safeNum,
  safeStr = safeStr,
  nowTime = nowTime,
  inCombat = inCombat,
  clamp01 = clamp01,
  lerp = lerp,
  outCubic = outCubic,
  hash = hash,
  makeColor = makeColor,
  boostHyper = boostHyper,
  chatPrint = chatPrint,
  sfxEnabled = sfxEnabled,
  intensityMult = intensityMult,
  wakeHud = wakeHud,
  beginDraw = beginDraw,
  endDraw = endDraw,
  drawSprite = drawSprite,
  drawCountdown = drawCountdown,
  drawLabel = CJ.drawLabel,
  hidePerimeter = hidePerimeter,
  V5 = V5,
  HYPER = HYPER,
  DUMMY = DUMMY,
  hud = hud,
  state = state,
  probe = probe,
  recordProbe = recordProbe,
  makePillRow = makePillRow,
  buildPanel = buildPanel,
  stepAndDraw = stepAndDraw,
}
