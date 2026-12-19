-- FantasyForce Arcane/Fire (32/16/3) Mage Combat Juice:
-- Balanced ARPG visual & audio feedback anchored to a single non-protected, click-through (EnableMouse(false))
-- HUD overlay frame (FantasyForceCombatJuiceHUD). Pure Lua OnUpdate with 0 idle CPU cost when inactive,
-- 100% combat-safe, 100% issecretvalue-guarded, 0 Blizzard frame taint.
--
-- Signals & build-ups:
--   1. Clearcasting (Arcane Concentration): swirling violet-gold rune ring, soft edge bloom, brief label, consume burst
--   2. Scorch / Fire Vulnerability (1..5 pips): compact curved ember gauge below reticle, 5/5 molten glow, <6s refresh pulse
--   3. Fire Crits / Ignite / Impact: solar-amber radial ember burst, alternating crit audio, damped 3-4px micro-spring recoil
--   4. Signature Burst Window: Presence of Mind ready sigil + discharge, Arcane Power 15s vignette + countdown + last-3s boost,
--      Fire Blast & PoM+AP ready glints (once per cooldown cycle)
--   5. Cast Anticipation -> Release: Pyroblast / Fireball / Scorch charge arc -> flame-snap release, Fire Blast pop,
--      Arcane Missiles channel ticks, Evocation inward mana shimmer, Interrupt shatter + red horizontal recoil
--   6. Mana, Survival & Killing Blow Momentum: <20% mana sapphire shimmer + chime (re-arms >35%), <30% HP crimson pulse,
--      Killing Blow burst + streak escalation (2x, 3x, 5x+, resets out of combat)
--   7. /ff juice live control & audition panel (ESC via ui.closeOnEscape(f, true), never UISpecialFrames)
--   8. /ff juiceprobe lightweight WoW Forever 12.0 event & secret-value diagnostic
--
-- Loaded after FantasyForce.lua. Plain Lua 5.1; all API calls guarded.

local addonName, ns = ...
if type(ns) ~= "table" then ns = {} end

local CJ = {}
ns.combatJuice = CJ

local pcall, type, pairs, ipairs, tostring, tonumber = pcall, type, pairs, ipairs, tostring, tonumber
local sin, cos, exp, abs, floor, max, min, pi = math.sin, math.cos, math.exp, math.abs, math.floor, math.max, math.min, math.pi
local format = string.format

local MEDIA = "Interface\\AddOns\\" .. (type(addonName) == "string" and addonName or "FantasyForce") .. "\\Media\\"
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
  intensity = "balanced", -- "subtle" | "balanced" | "bold"
}

local INTENSITY_SCALE = {
  subtle = 0.62,
  balanced = 1.0,
  bold = 1.38,
}

local function charConfig()
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if type(FantasyForceCharDB.combatJuice) ~= "table" then FantasyForceCharDB.combatJuice = {} end
  local cfg = FantasyForceCharDB.combatJuice
  if cfg.enabled == nil then cfg.enabled = DEFAULTS.enabled end
  if cfg.audio == nil then cfg.audio = DEFAULTS.audio end
  if cfg.vignettes == nil then cfg.vignettes = DEFAULTS.vignettes end
  if not INTENSITY_SCALE[cfg.intensity] then cfg.intensity = DEFAULTS.intensity end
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

-- ------------------------------------------------------------------ Arcane/Fire spell catalogs --
local FIRE_CAST_SPELLS = {
  ["Pyroblast"] = { kind = "pyro", dur = 6.0 },
  ["Fireball"]  = { kind = "fire", dur = 3.0 },
  ["Scorch"]    = { kind = "scorch", dur = 1.5 },
  ["Flamestrike"] = { kind = "fire", dur = 3.0 },
}

local SPELL_ID_NAMES = {
  [11366] = "Pyroblast", [12505] = "Pyroblast", [12522] = "Pyroblast", [12523] = "Pyroblast", [12524] = "Pyroblast", [12525] = "Pyroblast", [12526] = "Pyroblast", [18809] = "Pyroblast",
  [133] = "Fireball", [143] = "Fireball", [145] = "Fireball", [3140] = "Fireball", [8400] = "Fireball", [8401] = "Fireball", [8402] = "Fireball", [10148] = "Fireball", [10149] = "Fireball", [10150] = "Fireball", [10151] = "Fireball", [25306] = "Fireball",
  [2948] = "Scorch", [8444] = "Scorch", [8445] = "Scorch", [8446] = "Scorch", [10205] = "Scorch", [10206] = "Scorch", [10207] = "Scorch",
  [2136] = "Fire Blast", [2137] = "Fire Blast", [2138] = "Fire Blast", [8412] = "Fire Blast", [8413] = "Fire Blast", [10197] = "Fire Blast", [10199] = "Fire Blast",
  [5143] = "Arcane Missiles", [5144] = "Arcane Missiles", [5145] = "Arcane Missiles", [8416] = "Arcane Missiles", [8417] = "Arcane Missiles", [10211] = "Arcane Missiles", [10212] = "Arcane Missiles", [25345] = "Arcane Missiles",
  [12051] = "Evocation",
  [12043] = "Presence of Mind",
  [12042] = "Arcane Power",
  [12536] = "Clearcasting",
}

local function resolveSpellName(spellId, fallback)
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
  clearcastLabelT = 0,
  pom = false,
  pomAge = 0,
  pomLabelT = 0,
  arcanePower = false,
  apStart = 0,
  apDuration = 15,
  apEnd = 0,
  apRemaining = 0,
  apIntensify = false,
  -- Scorch / Fire Vulnerability
  scorchStacks = 0,
  scorchMaxed = false,
  scorchRemaining = 0,
  scorchEnd = 0,
  scorchWarning = false,
  scorchPulseT = 0,
  -- Cast / Channel anticipation
  castActive = false,
  castSpell = nil,
  castKind = "fire",
  castStart = 0,
  castEnd = 0,
  castProgress = 0,
  channelActive = false,
  channelKind = nil,
  channelStart = 0,
  channelEnd = 0,
  channelNextTick = 0,
  channelTicks = 0,
  -- Cooldown ready tracking
  fireBlastOnCd = false,
  pomOnCd = false,
  apOnCd = false,
  burstReadyNotified = false,
  readyCueCount = 0,
  -- Survival & mana
  lowMana = false,
  lowManaArmed = true,
  lowHealth = false,
  -- Killing blow momentum
  killStreak = 0,
  killLabelT = 0,
  -- Interrupt label
  interruptLabelT = 0,
  -- Damped micro-spring recoil (reticle ring)
  recoilX = 0,
  recoilY = 0,
  recoilVelX = 0,
  recoilVelY = 0,
  recoilScale = 0,
  recoilScaleVel = 0,
  -- Transient visual bursts & sparks
  bursts = {},
  -- Audition / preview expiration timers (so town previews auto-clean cleanly)
  auditionClearcastEnd = 0,
  auditionPomEnd = 0,
  auditionApEnd = 0,
  auditionScorchEnd = 0,
  auditionLowManaEnd = 0,
  auditionCastEnd = 0,
}
CJ.state = state

-- ------------------------------------------------------------------ Forever 12.0 event probe --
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
}
CJ.probe = probe

local function resetProbeCounts()
  probe.counts = {}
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

local function printProbeReport(reason)
  local lines = {}
  for _, ev in ipairs(PROBE_EVENTS) do
    local c = probe.counts[ev]
    if c and (c.clean > 0 or c.secret > 0) then
      local tag = c.secret > 0 and (c.clean > 0 and "mixed" or "secret") or "clean"
      lines[#lines + 1] = format("  %s: %d clean, %d secret (%s)", ev, c.clean, c.secret, tag)
    end
  end
  if #lines == 0 then
    chatPrint("Juice Probe (" .. tostring(reason or "done") .. "): no combat events recorded yet.")
  else
    chatPrint("Juice Probe (" .. tostring(reason or "report") .. ") — " .. #lines .. " event types:")
    for _, ln in ipairs(lines) do chatPrint(ln) end
  end
end

function CJ.toggleProbe(forceState)
  local want = forceState
  if want == nil then want = not probe.active end
  if want then
    resetProbeCounts()
    probe.active = true
    chatPrint("Juice Probe ON (/ff juiceprobe): recording clean vs secret payloads during combat.")
  else
    probe.active = false
    printProbeReport("toggled off")
  end
  if CJ.refreshPanel then CJ.refreshPanel() end
  return probe.active
end

-- ------------------------------------------------------------------ HUD overlay & pooled renderer --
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

local function drawSprite(file, depth, x, y, w, h, alpha, rot, r, g, b, blendOverride)
  if not hud or alpha <= 0.003 then return nil end
  local aw, ah = abs(w), abs(h)
  if aw < 0.5 or ah < 0.5 then return nil end
  texPool.used = texPool.used + 1
  local slot = texPool.list[texPool.used]
  if not slot then
    slot = { t = hud:CreateTexture(nil, "ARTWORK") }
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
  t:SetPoint("CENTER", hud, "CENTER", x, y)
  t:SetSize(aw, ah)
  t:SetAlpha(alpha > 1 and 1 or alpha)
  try(t.SetRotation, t, rot or 0)
  t:Show()
  return t
end

local function drawEdgeVignette(r, g, b, alpha, widthFrac)
  if not hud or alpha <= 0.004 or not charConfig().vignettes then return end
  local sw = safeNum(try(UIParent.GetWidth, UIParent), 1440)
  local sh = safeNum(try(UIParent.GetHeight, UIParent), 870)
  local sideW = sw * (widthFrac or 0.24)
  local edgeH = sh * 0.92
  local a = clamp01(alpha)
  -- Soft radial blooms along left & right edges, leaving center completely clean
  drawSprite("FavorGlow", 2, -sw * 0.46, 0, sideW * 1.4, edgeH, a, 0, r, g, b, "ADD")
  drawSprite("FavorGlow", 2,  sw * 0.46, 0, sideW * 1.4, edgeH, a, 0, r, g, b, "ADD")
  drawSprite("FavorGlow", 2, 0,  sh * 0.47, sw * 0.72, sh * 0.24, a * 0.62, 0, r, g, b, "ADD")
  drawSprite("FavorGlow", 2, 0, -sh * 0.47, sw * 0.72, sh * 0.24, a * 0.62, 0, r, g, b, "ADD")
end

local function drawLabel(text, x, y, size, r, g, b, alpha)
  if not hud or not text or text == "" or alpha <= 0.004 then return nil end
  wordPool.used = wordPool.used + 1
  local slot = wordPool.list[wordPool.used]
  if not slot then
    local fs = hud:CreateFontString(nil, "OVERLAY")
    try(fs.SetDrawLayer, fs, "OVERLAY", 7)
    try(fs.SetShadowOffset, fs, 1, -1)
    try(fs.SetShadowColor, fs, 0, 0, 0, 0.95)
    slot = { fs = fs }
    wordPool.list[wordPool.used] = slot
  end
  local fs = slot.fs
  if slot.size ~= size then
    if not try(fs.SetFont, fs, FONT, size, "OUTLINE") then
      try(fs.SetFontObject, fs, GameFontNormal)
    end
    slot.size = size
  end
  if slot.text ~= text then
    fs:SetText(text)
    slot.text = text
  end
  fs:ClearAllPoints()
  fs:SetPoint("CENTER", hud, "CENTER", x, y)
  fs:SetTextColor(r or 1, g or 0.9, b or 0.6, 1)
  fs:SetAlpha(alpha > 1 and 1 or alpha)
  fs:Show()
  return fs
end

-- ------------------------------------------------------------------ bursts & spring recoil --
local function wakeHud()
  if not hud or not charConfig().enabled then return end
  if not hud:IsShown() then hud:Show() end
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
local function onClearcastGain(fromAudition)
  if not charConfig().enabled then return end
  local was = state.clearcasting
  state.clearcasting = true
  state.clearcastAge = 0
  state.clearcastLabelT = 1.6
  if fromAudition then state.auditionClearcastEnd = nowTime() + 4.0 end
  if not was or fromAudition then
    playCue("clearcast")
    addBurst("arcaneSigil", { dur = 0.55, size = 250, r = 0.82, g = 0.52, b = 1.0, alpha = 0.88, spin = 1.2, sparks = 8 })
    impulseRecoil(0, 0, 1.4)
  end
  wakeHud()
end

local function onClearcastSpend()
  if not state.clearcasting then return end
  state.clearcasting = false
  state.auditionClearcastEnd = 0
  addBurst("arcaneRelease", { dur = 0.48, size = 260, r = 0.92, g = 0.72, b = 1.0, alpha = 0.92, spin = -1.8, sparks = 10 })
  impulseRecoil(0, 0, 1.8)
  wakeHud()
end

local function onPomGain(fromAudition)
  if not charConfig().enabled then return end
  local was = state.pom
  state.pom = true
  state.pomAge = 0
  state.pomLabelT = 1.5
  if fromAudition then state.auditionPomEnd = nowTime() + 4.5 end
  if not was or fromAudition then
    playCue("pom")
    addBurst("pomReady", { dur = 0.50, size = 230, r = 1.0, g = 0.80, b = 0.48, alpha = 0.90, spin = -1.6, sparks = 6 })
    impulseRecoil(0, 0, 1.6)
  end
  wakeHud()
end

local function onPomSpend()
  if not state.pom then return end
  state.pom = false
  state.auditionPomEnd = 0
  addBurst("pomDischarge", { dur = 0.52, size = 270, r = 1.0, g = 0.84, b = 0.58, alpha = 0.96, spin = 2.4, sparks = 12 })
  impulseRecoil(0, -68, 2.2)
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
  if fromAudition then state.auditionApEnd = expT end
  if not was or fromAudition then
    playCue("arcanePower")
    addBurst("arcaneSurge", { dur = 0.65, size = 290, r = 0.72, g = 0.36, b = 1.0, alpha = 0.92, spin = 1.4, sparks = 12 })
    impulseRecoil(0, 0, 2.0)
  end
  wakeHud()
end

local function onArcanePowerEnd()
  state.arcanePower = false
  state.apRemaining = 0
  state.apIntensify = false
  state.auditionApEnd = 0
end

local function onFireCrit(isIgniteOrImpact)
  if not charConfig().enabled then return end
  local streakBoost = 1 + min(max(state.killStreak - 1, 0), 4) * 0.12
  if not isIgniteOrImpact then
    playCue("crit")
    -- Damped 3-4 px micro-spring recoil jolt on the reticle ring
    impulseRecoil((hash(state.clock, 7) - 0.5) * 32, -88 * streakBoost, 2.2 * streakBoost)
  else
    impulseRecoil(0, -42, 1.1)
  end
  -- Place fire crit ember burst on the reticle rim so the center character/target stays crystal-clear
  local rimAng = hash(state.clock * 13.7, #state.bursts + 3) * 2 * pi
  local rimR = 112
  addBurst("emberCrit", {
    dur = isIgniteOrImpact and 0.36 or 0.48,
    x = cos(rimAng) * rimR,
    y = sin(rimAng) * rimR,
    size = (isIgniteOrImpact and 108 or 146) * streakBoost,
    r = 1.0, g = isIgniteOrImpact and 0.62 or 0.76, b = 0.22,
    alpha = isIgniteOrImpact and 0.80 or 0.94,
    spin = 1.2,
    sparks = isIgniteOrImpact and 6 or 12,
  })
  wakeHud()
end

local function onScorchUpdate(stacks, expirationTime, fromAudition)
  local prev = state.scorchStacks
  local t = nowTime()
  stacks = max(0, min(5, floor(safeNum(stacks, 0))))
  state.scorchStacks = stacks
  state.scorchMaxed = stacks >= 5
  if stacks > 0 then
    local expT = safeNum(expirationTime, 0)
    if expT <= t then expT = t + 30 end
    state.scorchEnd = expT
    state.scorchRemaining = max(0, expT - t)
    state.scorchWarning = state.scorchRemaining > 0 and state.scorchRemaining < 6.0
    if fromAudition then state.auditionScorchEnd = t + 8.0 end
    if stacks > prev then
      state.scorchPulseT = 0.35
      -- Ascending spark tick at the newly lit ember pip
      local pipX = (stacks - 3) * 28
      local pipY = -114 - abs(stacks - 3) * 2
      addBurst("scorchPip", {
        dur = 0.30, x = pipX, y = pipY, size = stacks == 5 and 86 or 52,
        r = 1.0, g = stacks == 5 and 0.82 or 0.64, b = 0.18, alpha = 0.9, sparks = stacks == 5 and 6 or 3,
      })
    end
    wakeHud()
  else
    state.scorchRemaining = 0
    state.scorchEnd = 0
    state.scorchWarning = false
    state.auditionScorchEnd = 0
  end
end

local function onCastRelease(spellName, isInstant)
  if not charConfig().enabled then return end
  state.castActive = false
  state.castProgress = 0
  state.auditionCastEnd = 0
  local isPyro = spellName == "Pyroblast"
  local isFireBlast = spellName == "Fire Blast"
  local isScorch = spellName == "Scorch"
  local isFire = isPyro or isFireBlast or isScorch or spellName == "Fireball" or spellName == "Flamestrike"
  if isFire then
    playCue("fireRelease")
    addBurst("fireRelease", {
      dur = isPyro and 0.48 or 0.34,
      x = 0,
      y = 112,
      size = isPyro and 148 or (isFireBlast and 112 or 124),
      r = 1.0, g = isPyro and 0.78 or 0.66, b = 0.22,
      alpha = isPyro and 0.94 or 0.84,
      sparks = isPyro and 10 or 6,
    })
    impulseRecoil(0, isPyro and -66 or -36, isPyro and 1.6 or 0.9)
    if isScorch and state.scorchStacks < 5 and not (try(UnitExists, "target") and state.scorchEnd > nowTime() + 1) then
      -- Fallback build-up when target debuff payload is unavailable
      onScorchUpdate(state.scorchStacks + 1, nowTime() + 30, false)
    end
  end
  if state.arcanePower then
    -- Crackling arcane accent spark on casts during Arcane Power
    addBurst("arcaneAccent", {
      dur = 0.32, size = 195, r = 0.78, g = 0.45, b = 1.0, alpha = 0.72, spin = -2.2, sparks = 6,
    })
  end
  if isInstant and state.pom then
    onPomSpend()
  end
  wakeHud()
end

local function onInterrupt()
  if not charConfig().enabled then return end
  state.castActive = false
  state.castProgress = 0
  state.channelActive = false
  state.channelKind = nil
  state.interruptLabelT = 0.95
  playCue("interrupt")
  -- Crisp ~4 px red horizontal recoil shake
  impulseRecoil(110, 0, -0.8)
  addBurst("interrupt", { dur = 0.36, size = 210, r = 1.0, g = 0.24, b = 0.22, alpha = 0.88, sparks = 8 })
  wakeHud()
end

local function onKillingBlow()
  if not charConfig().enabled then return end
  state.killStreak = state.killStreak + 1
  state.killLabelT = 1.5
  local boost = 1 + min(max(state.killStreak - 1, 0), 4) * 0.14
  playCue("kill")
  addBurst("killBlow", {
    dur = 0.62, size = 275 * boost, r = 1.0, g = 0.56, b = 0.18, alpha = 0.95, spin = 1.5, sparks = 14,
  })
  impulseRecoil(0, -92 * boost, 2.5 * boost)
  wakeHud()
end

local function onReadyGlint(kind)
  if not charConfig().enabled then return end
  state.readyCueCount = state.readyCueCount + 1
  local isBurst = kind == "burst"
  addBurst("readyGlint", {
    dur = 0.44,
    x = isBurst and 0 or 98,
    y = isBurst and 96 or 0,
    size = isBurst and 145 or 84,
    r = isBurst and 0.84 or 1.0,
    g = isBurst and 0.62 or 0.76,
    b = isBurst and 1.0 or 0.28,
    alpha = 0.82,
    sparks = isBurst and 6 or 3,
  })
  wakeHud()
end

-- ------------------------------------------------------------------ unit & aura scanning (100% secret-safe) --
local function readAuras(unit, filter)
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
          found[name] = {
            stacks = safeNum(data.applications, 0),
            duration = safeNum(data.duration, 0),
            expirationTime = safeNum(data.expirationTime, 0),
          }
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
          found[sname] = {
            stacks = safeNum(apps, 0),
            duration = safeNum(dur, 0),
            expirationTime = safeNum(expT, 0),
          }
        end
      end
    end
  end
  return found, sawSecret
end

local function scanPlayerAuras()
  local auras, sawSecret = readAuras("player", "HELPFUL")
  if sawSecret then recordProbe("UNIT_AURA", true) end
  local t = nowTime()
  -- Clearcasting
  if auras["Clearcasting"] then
    onClearcastGain(false)
  elseif state.clearcasting and state.auditionClearcastEnd <= t then
    onClearcastSpend()
  end
  -- Presence of Mind
  if auras["Presence of Mind"] then
    onPomGain(false)
  elseif state.pom and state.auditionPomEnd <= t then
    onPomSpend()
  end
  -- Arcane Power
  local ap = auras["Arcane Power"]
  if ap then
    onArcanePowerGain(ap.duration, ap.expirationTime, false)
  elseif state.arcanePower and state.auditionApEnd <= t then
    onArcanePowerEnd()
  end
  return sawSecret
end

local function scanTargetDebuffs()
  if not try(UnitExists, "target") then
    if state.auditionScorchEnd <= nowTime() then onScorchUpdate(0, 0, false) end
    return false
  end
  local debuffs, sawSecret = readAuras("target", "HARMFUL")
  if sawSecret then recordProbe("UNIT_AURA", true) end
  local fv = debuffs["Fire Vulnerability"]
  if fv then
    onScorchUpdate(fv.stacks > 0 and fv.stacks or 1, fv.expirationTime, false)
  elseif state.auditionScorchEnd <= nowTime() then
    onScorchUpdate(0, 0, false)
  end
  return sawSecret
end

local function checkVitals(fromEvent)
  local sawSecret = false
  local fighting = inCombat()
  -- Mana (<20% in combat, re-arms >35%)
  local pRaw = try(UnitPower, "player", 0)
  local pmRaw = try(UnitPowerMax, "player", 0)
  if isSecret(pRaw) or isSecret(pmRaw) then
    sawSecret = true
  else
    local p, pm = safeNum(pRaw, 0), safeNum(pmRaw, 0)
    if pm > 0 then
      local frac = p / pm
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
  -- Health (<30% in combat)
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
    end
  end
  if fromEvent then recordProbe(fromEvent, sawSecret) end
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

local function checkCooldowns()
  local fighting = inCombat()
  local fbRem = spellCooldownRemaining("Fire Blast")
  if fbRem > 0.2 then
    state.fireBlastOnCd = true
  elseif state.fireBlastOnCd then
    state.fireBlastOnCd = false
    if fighting then onReadyGlint("fireBlast") end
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
  if state.clearcasting or state.pom or state.arcanePower then return true end
  if state.scorchStacks > 0 then return true end
  if state.castActive or state.channelActive then return true end
  if state.lowMana or state.lowHealth then return true end
  if state.clearcastLabelT > 0 or state.pomLabelT > 0 or state.killLabelT > 0 or state.interruptLabelT > 0 then return true end
  if #state.bursts > 0 then return true end
  if abs(state.recoilX) > 0.04 or abs(state.recoilY) > 0.04 or abs(state.recoilVelX) > 0.4 or abs(state.recoilVelY) > 0.4 then return true end
  if abs(state.recoilScale) > 0.004 or abs(state.recoilScaleVel) > 0.04 then return true end
  return false
end

local function stepAndDraw(dt)
  local cfg = charConfig()
  if not cfg.enabled then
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
  if state.auditionScorchEnd > 0 and t >= state.auditionScorchEnd then onScorchUpdate(0, 0, false) end
  if state.auditionLowManaEnd > 0 and t >= state.auditionLowManaEnd then state.lowMana = false; state.auditionLowManaEnd = 0 end

  -- Update damped micro-spring recoil (stiff spring k=360, damping c=26 -> snappy 3-4px jolt)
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
  if state.clearcastLabelT > 0 then state.clearcastLabelT = max(0, state.clearcastLabelT - dt) end
  if state.pomLabelT > 0 then state.pomLabelT = max(0, state.pomLabelT - dt) end
  if state.killLabelT > 0 then state.killLabelT = max(0, state.killLabelT - dt) end
  if state.interruptLabelT > 0 then state.interruptLabelT = max(0, state.interruptLabelT - dt) end
  if state.scorchPulseT > 0 then state.scorchPulseT = max(0, state.scorchPulseT - dt) end

  -- Arcane Power countdown
  if state.arcanePower then
    state.apRemaining = max(0, state.apEnd - t)
    state.apIntensify = state.apRemaining > 0 and state.apRemaining <= 3.0
    if state.apRemaining <= 0 then onArcanePowerEnd() end
  end

  -- Scorch timer & <6s refresh pulse
  if state.scorchStacks > 0 and state.scorchEnd > 0 then
    state.scorchRemaining = max(0, state.scorchEnd - t)
    state.scorchWarning = state.scorchRemaining > 0 and state.scorchRemaining < 6.0
    if state.scorchRemaining <= 0 then onScorchUpdate(0, 0, false) end
  end

  -- Cast anticipation progression
  if state.castActive then
    local span = max(0.15, state.castEnd - state.castStart)
    state.castProgress = clamp01((t - state.castStart) / span)
    if state.auditionCastEnd > 0 and t >= state.auditionCastEnd then
      onCastRelease(state.castSpell or "Pyroblast", false)
    end
  end

  -- Channel progression (Arcane Missiles rhythmic spark ticks / Evocation inward glow)
  if state.channelActive then
    if state.channelKind == "missiles" and t >= state.channelNextTick then
      state.channelTicks = state.channelTicks + 1
      state.channelNextTick = t + 0.65
      local ang = (state.channelTicks * 1.35) % (2 * pi)
      addBurst("arcaneTick", {
        dur = 0.28, x = cos(ang) * 98, y = sin(ang) * 98, size = 62,
        r = 0.80, g = 0.48, b = 1.0, alpha = 0.85, sparks = 3,
      })
    end
    if state.channelEnd > 0 and t >= state.channelEnd then
      state.channelActive = false
      state.channelKind = nil
    end
  end

  -- Step bursts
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

  -- Idle shutdown check: 0 idle CPU cost!
  if not hasActiveWork() then
    beginDraw()
    endDraw()
    if hud then hud:Hide() end
    return
  end

  -- -------------------------------------------------------- draw active ARPG HUD --
  beginDraw()
  local rx, ry = state.recoilX, state.recoilY
  local rScale = 1 + state.recoilScale

  -- 1. Subtle screen-edge vignettes (strictly perimeter, never center clutter)
  if cfg.vignettes then
    if state.arcanePower then
      local hz = state.apIntensify and 6.2 or 2.6
      local pulse = 0.5 + 0.5 * sin(state.clock * hz)
      local va = (state.apIntensify and (0.28 + 0.16 * pulse) or (0.18 + 0.08 * pulse)) * m
      drawEdgeVignette(0.68, 0.26, 1.0, va, state.apIntensify and 0.26 or 0.22)
    elseif state.clearcasting then
      local pulse = 0.5 + 0.5 * sin(state.clock * 3.0)
      drawEdgeVignette(0.76, 0.46, 1.0, (0.12 + 0.05 * pulse) * m, 0.19)
    end
    if state.lowMana then
      local pulse = 0.5 + 0.5 * sin(state.clock * 3.4)
      drawEdgeVignette(0.22, 0.52, 1.0, (0.16 + 0.09 * pulse) * m, 0.20)
    end
    if state.lowHealth then
      local pulse = 0.5 + 0.5 * sin(state.clock * 4.6)
      drawEdgeVignette(0.95, 0.16, 0.16, (0.18 + 0.10 * pulse) * m, 0.21)
    end
  end

  -- 2. Reticle framing ring (thin, luminous, wide open center!)
  local showReticle = state.clearcasting or state.pom or state.arcanePower or state.castActive or state.channelActive or state.scorchStacks > 0
  if showReticle then
    local ringS = 224 * rScale
    local rr, rg, rb = 1.0, 0.72, 0.34
    if state.arcanePower then rr, rg, rb = 0.78, 0.46, 1.0
    elseif state.clearcasting then rr, rg, rb = 0.86, 0.62, 1.0
    elseif state.interruptLabelT > 0 then rr, rg, rb = 1.0, 0.28, 0.24 end
    drawSprite("FavorRing", 12, rx, ry, ringS, ringS, 0.26 * m, 0, rr, rg, rb, "ADD")
  end

  -- 3. Clearcasting persistent violet-gold rune halo (open dark center!)
  if state.clearcasting then
    local pulse = 0.84 + 0.16 * sin(state.clock * 4.2)
    local sz = 258 * rScale * (0.985 + 0.02 * sin(state.clock * 3.0))
    drawSprite("JuiceArcaneSigil", 20, rx, ry, sz, sz, 0.78 * pulse * m, state.clock * 0.45, 0.94, 0.80, 1.0, "ADD")
    drawSprite("FavorRing", 18, rx, ry, sz * 0.92, sz * 0.92, 0.24 * pulse * m, -state.clock * 0.3, 1.0, 0.86, 0.48, "ADD")
  end

  -- 4. Presence of Mind glowing golden-violet ready sigil
  if state.pom then
    local pulse = 0.82 + 0.18 * sin(state.clock * 5.2)
    local sz = (state.clearcasting and 284 or 246) * rScale
    drawSprite("JuiceArcaneSigil", 22, rx, ry, sz, sz, 0.82 * pulse * m, -state.clock * 0.65, 1.0, 0.82, 0.56, "ADD")
    for k = 0, 3 do
      local ang = k * (pi * 0.5) + state.clock * 0.65
      drawSprite("FavorGlint", 24, rx + cos(ang) * (sz * 0.44), ry + sin(ang) * (sz * 0.44), 26, 26, 0.72 * pulse * m, ang, 1.0, 0.88, 0.58, "ADD")
    end
  end

  -- 5. Cast anticipation elemental charge arc (0% -> 100% along upper perimeter of reticle)
  if state.castActive then
    local p = state.castProgress
    local N = 15
    local R = 122 * rScale
    local startAng = pi * 0.83
    local endAng = pi * 0.17
    for idx = 1, N do
      local frac = (idx - 1) / (N - 1)
      local ang = lerp(startAng, endAng, frac)
      local px, py = rx + cos(ang) * R, ry + sin(ang) * R
      if frac <= p then
        local hot = frac > p - 0.15
        local sr = 1.0
        local sg = hot and 0.94 or lerp(0.54, 0.84, frac)
        local sb = hot and 0.68 or lerp(0.14, 0.34, frac)
        drawSprite("FavorDisc", 28, px, py, hot and 10 or 7.5, hot and 10 or 7.5, 0.92, 0, sr, sg, sb, "BLEND")
        drawSprite("FavorGlow", 29, px, py, hot and 30 or 20, hot and 30 or 20, (hot and 0.88 or 0.48) * m, 0, sr, sg, sb, "ADD")
      else
        drawSprite("FavorDisc", 26, px, py, 5.5, 5.5, 0.34, 0, 0.38, 0.26, 0.18, "BLEND")
      end
    end
    local tipAng = lerp(startAng, endAng, p)
    drawSprite("FavorTwinkle", 32, rx + cos(tipAng) * R, ry + sin(tipAng) * R, 28 * m, 28 * m, 0.95, state.clock * 4, 1.0, 0.94, 0.66, "ADD")
    local rem = max(0, state.castEnd - t)
    local cname = state.castSpell or "Cast"
    drawLabel(format("%s  %.1fs", cname, rem), rx, ry + 138, 12, 1.0, 0.90, 0.66, 0.96)
  end

  -- 6. Evocation inward mana shimmer / Arcane Missiles halo
  if state.channelActive then
    if state.channelKind == "evocation" then
      local phase = (state.clock * 1.4) % 1
      local rIn = lerp(152, 98, phase)
      drawSprite("FavorRing", 24, rx, ry, rIn * 2, rIn * 2, (1 - phase) * 0.65 * m, 0, 0.38, 0.72, 1.0, "ADD")
      drawLabel("EVOCATION", rx, ry + 138, 12, 0.68, 0.88, 1.0, 0.92)
    elseif state.channelKind == "missiles" then
      drawSprite("FavorRing", 24, rx, ry, 232 * rScale, 232 * rScale, 0.42 * m, state.clock * 1.5, 0.82, 0.52, 1.0, "ADD")
    end
  end

  -- 7. Arcane Power sleek countdown bar (cleanly spaced above labels, intensifies in final 3s)
  if state.arcanePower and state.apDuration > 0 then
    local frac = clamp01(state.apRemaining / state.apDuration)
    local barW, barH = 160, 8
    local barY = ry + 188
    -- Deep obsidian-violet frame & track
    drawSprite("SOLID", 28, rx, barY, barW + 6, barH + 6, 0.88, 0, 0.28, 0.16, 0.44, "BLEND")
    drawSprite("SOLID", 30, rx, barY, barW + 2, barH + 2, 0.92, 0, 0.08, 0.04, 0.14, "BLEND")
    local pulse = state.apIntensify and (0.74 + 0.26 * sin(state.clock * 9.0)) or 1.0
    local fw = max(2, barW * frac)
    drawSprite("SOLID", 32, rx - (barW - fw) * 0.5, barY, fw, barH, 0.96 * pulse, 0, state.apIntensify and 1.0 or 0.72, state.apIntensify and 0.44 or 0.34, 1.0, "BLEND")
    drawSprite("FavorGlow", 34, rx - barW * 0.5 + fw, barY, 32 * m, 24 * m, 0.90 * pulse, 0, 0.90, 0.62, 1.0, "ADD")
    local apText = format("ARCANE POWER  %.1fs", state.apRemaining)
    drawLabel(apText, rx, barY + 16, 12, state.apIntensify and 1.0 or 0.92, state.apIntensify and 0.78 or 0.80, 1.0, 0.98)
  end

  -- 8. Scorch / Fire Vulnerability 5-pip curved ember gauge cleanly below reticle
  if state.scorchStacks > 0 then
    local warnPulse = state.scorchWarning and (0.55 + 0.45 * sin(state.clock * 7.5)) or 1.0
    local maxed = state.scorchMaxed
    if maxed then
      drawSprite("FavorGlow", 18, rx, ry - 134, 184, 44, (0.34 + 0.10 * sin(state.clock * 3.5)) * warnPulse * m, 0, 1.0, 0.62, 0.14, "ADD")
    end
    for p = 1, 5 do
      local off = p - 3
      local px = rx + off * 28
      local py = ry - 136 + abs(off) * 3.5
      local lit = p <= state.scorchStacks
      if lit then
        local hot = maxed
        local pr = 1.0
        local pg = hot and 0.84 or 0.66
        local pb = hot and 0.28 or 0.16
        local pipS = (hot and 15 or 13) * (1 + (state.scorchPulseT > 0 and p == state.scorchStacks and state.scorchPulseT or 0))
        drawSprite("FavorDisc", 28, px, py, pipS, pipS, 0.95 * warnPulse, 0, pr, pg, pb, "BLEND")
        drawSprite("FavorGlow", 30, px, py, pipS * 2.5, pipS * 2.5, (hot and 0.78 or 0.54) * warnPulse * m, 0, 1.0, hot and 0.72 or 0.52, 0.14, "ADD")
      else
        drawSprite("FavorDisc", 26, px, py, 10, 10, 0.40, 0, 0.24, 0.16, 0.12, "BLEND")
      end
    end
    local scorchTxt
    if state.scorchWarning then
      scorchTxt = format("SCORCH %d/5  REFRESH %.0fs", state.scorchStacks, max(1, state.scorchRemaining))
      drawLabel(scorchTxt, rx, ry - 156, 11, 1.0, 0.78, 0.32, 0.75 + 0.25 * warnPulse)
    elseif maxed then
      scorchTxt = format("SCORCH 5/5  %.0fs", max(1, state.scorchRemaining))
      drawLabel(scorchTxt, rx, ry - 156, 11, 1.0, 0.86, 0.44, 0.94)
    else
      scorchTxt = format("SCORCH %d/5", state.scorchStacks)
      drawLabel(scorchTxt, rx, ry - 156, 11, 1.0, 0.80, 0.52, 0.88)
    end
  end

  -- 9. Transient radial bursts & spark particles (kept on perimeter so center stays clean!)
  for _, b in ipairs(state.bursts) do
    local u = clamp01(b.age / b.dur)
    local fade = (1 - u) * (1 - u)
    local grow = 0.62 + 0.52 * outCubic(u)
    local bx, by = rx + b.x, ry + b.y
    local sz = b.size * grow
    local a = b.alpha * fade
    if b.kind == "emberCrit" or b.kind == "fireRelease" or b.kind == "killBlow" then
      drawSprite("JuiceEmberBurst", 36, bx, by, sz, sz, a, b.rot + b.age * b.spin, b.r, b.g, b.b, "ADD")
      drawSprite("FavorRing", 34, rx, ry, (230 + 68 * u) * m, (230 + 68 * u) * m, a * 0.58, 0, b.r, b.g, b.b, "ADD")
    elseif b.kind == "arcaneSigil" or b.kind == "arcaneRelease" or b.kind == "pomReady" or b.kind == "pomDischarge" or b.kind == "arcaneSurge" then
      drawSprite("JuiceArcaneSigil", 36, rx, ry, (256 + 46 * u) * m, (256 + 46 * u) * m, a * 0.82, b.rot + b.age * b.spin, b.r, b.g, b.b, "ADD")
      drawSprite("FavorRing", 34, rx, ry, (240 + 70 * u) * m, (240 + 70 * u) * m, a * 0.52, 0, b.r, b.g, b.b, "ADD")
    elseif b.kind == "interrupt" then
      drawSprite("FavorRing", 38, rx, ry, (220 + 50 * u) * m, (220 + 50 * u) * m, a, 0, 1.0, 0.22, 0.20, "ADD")
      drawSprite("FavorGlint", 40, rx, ry + 114, 150 * grow, 42 * grow, a * 0.9, 0.15, 1.0, 0.35, 0.30, "ADD")
    else
      drawSprite("FavorGlow", 36, bx, by, sz, sz, a, 0, b.r, b.g, b.b, "ADD")
      drawSprite("FavorTwinkle", 38, bx, by, sz * 0.65, sz * 0.65, a, b.rot + b.age * 3, 1.0, 0.95, 0.82, "ADD")
    end
    for s = 1, b.sparks do
      local ang = (s / max(1, b.sparks)) * 2 * pi + hash(b.seed, s) * 0.6
      local dist = (96 + 72 * outCubic(u)) * (0.88 + 0.28 * hash(s, b.seed))
      local sx = rx + cos(ang) * dist
      local sy = ry + sin(ang) * dist
      local spSz = (12 + 10 * hash(b.seed, s + 19)) * (1 - u * 0.65) * m
      drawSprite("FavorTwinkle", 42, sx, sy, spSz, spSz, a * 0.95, ang + b.age * 4, b.r, min(1, b.g + 0.15), min(1, b.b + 0.15), "ADD")
    end
  end

  -- 10. Crisp brief callout labels (clean spacing above cast readout, never overlapping!)
  local labelY = ry + 158
  if state.clearcastLabelT > 0 then
    local a = clamp01(state.clearcastLabelT / 0.35)
    drawLabel("CLEARCASTING", rx, labelY, 15, 0.94, 0.82, 1.0, a)
    labelY = labelY + 18
  end
  if state.pomLabelT > 0 then
    local a = clamp01(state.pomLabelT / 0.35)
    drawLabel("PRESENCE OF MIND", rx, labelY, 14, 1.0, 0.86, 0.56, a)
    labelY = labelY + 18
  end
  if state.interruptLabelT > 0 then
    local a = clamp01(state.interruptLabelT / 0.25)
    drawLabel("INTERRUPTED", rx, labelY, 14, 1.0, 0.46, 0.42, a)
    labelY = labelY + 18
  end
  if state.killLabelT > 0 then
    local a = clamp01(state.killLabelT / 0.35)
    local txt = state.killStreak >= 2 and format("KILLING BLOW  %dx", state.killStreak) or "KILLING BLOW"
    drawLabel(txt, rx, ry - 176, 15, 1.0, 0.82, 0.38, a)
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
  local ok, _, sub, _, srcGuid, _, _, _, _, _, _, _, spellId, spellName, _, _, _, _, _, _, _, critical = pcall(CombatLogGetCurrentEventInfo)
  if not ok then return end
  local sawSecret = isSecret(sub) or isSecret(srcGuid) or isSecret(spellName) or isSecret(critical)
  recordProbe("COMBAT_LOG_EVENT_UNFILTERED", sawSecret)
  if sawSecret then return end
  local me = safeStr(try(UnitGUID, "player"))
  if not me or safeStr(srcGuid) ~= me then return end
  local s = safeStr(sub)
  if s == "SPELL_DAMAGE" and critical == true then
    onFireCrit(false)
  elseif s == "SPELL_AURA_APPLIED" or s == "SPELL_AURA_REFRESH" then
    local an = resolveSpellName(spellId, spellName)
    if an == "Ignite" or an == "Impact" then
      onFireCrit(true)
    end
  end
end

local function handleEvent(_, event, arg1, arg2, arg3, arg4, arg5)
  if event == "PLAYER_LOGIN" then
    charConfig()
    -- Re-check CLEU safety at login in case issecretvalue was injected after load
    if ev and type(issecretvalue) == "function" and ev:IsEventRegistered("COMBAT_LOG_EVENT_UNFILTERED") then
      pcall(ev.UnregisterEvent, ev, "COMBAT_LOG_EVENT_UNFILTERED")
    end
    scanPlayerAuras()
    scanTargetDebuffs()
    checkVitals(nil)
    return
  end

  if event == "PLAYER_REGEN_ENABLED" then
    state.killStreak = 0
    if state.auditionLowManaEnd <= nowTime() then state.lowMana = false end
    state.lowHealth = false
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
    elseif u == "target" then
      local s = scanTargetDebuffs()
      if not s then recordProbe("UNIT_AURA", false) end
    end
    return
  end

  if event == "PLAYER_TARGET_CHANGED" then
    scanTargetDebuffs()
    return
  end

  if event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
    local sawSecret = isSecret(arg1)
    recordProbe("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", sawSecret)
    if sawSecret then return end
    onClearcastGain(false)
    return
  end

  if event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
    if isSecret(arg1) then return end
    if state.clearcasting and state.auditionClearcastEnd <= nowTime() then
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
    local cname, _, _, startMS, endMS = try(UnitCastingInfo, "player")
    if isSecret(cname) or isSecret(startMS) or isSecret(endMS) then
      recordProbe("UNIT_SPELLCAST_START", true)
      return
    end
    local sname = resolveSpellName(arg3, cname)
    local info = sname and FIRE_CAST_SPELLS[sname]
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
    onInterrupt()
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
    local cname, _, _, startMS, endMS = try(UnitChannelInfo, "player")
    if isSecret(cname) or isSecret(startMS) or isSecret(endMS) then
      recordProbe("UNIT_SPELLCAST_CHANNEL_START", true)
      return
    end
    local sname = resolveSpellName(arg3, cname)
    local t = nowTime()
    local sT = safeNum(startMS, 0) / 1000
    local eT = safeNum(endMS, 0) / 1000
    if eT <= sT then sT, eT = t, t + 4.0 end
    if sname == "Arcane Missiles" then
      state.channelActive = true
      state.channelKind = "missiles"
      state.channelStart = sT
      state.channelEnd = eT
      state.channelTicks = 0
      state.channelNextTick = t + 0.1
      wakeHud()
    elseif sname == "Evocation" then
      state.channelActive = true
      state.channelKind = "evocation"
      state.channelStart = sT
      state.channelEnd = eT
      wakeHud()
    end
    return
  end

  if event == "UNIT_SPELLCAST_CHANNEL_STOP" then
    if isSecret(arg1) or safeStr(arg1) ~= "player" then return end
    state.channelActive = false
    state.channelKind = nil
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
    "PLAYER_LOGIN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED",
    "UNIT_AURA", "UNIT_COMBAT",
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
    "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE",
    "SPELL_UPDATE_COOLDOWN", "UNIT_POWER_UPDATE", "UNIT_HEALTH", "PARTY_KILL",
  }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  -- Never register COMBAT_LOG_EVENT_UNFILTERED on secret-value clients (WoW Forever 12.0)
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
      beginDraw()
      endDraw()
      hud:Hide()
    end
  elseif key == "audio" then
    cfg.audio = value and true or false
  elseif key == "vignettes" then
    cfg.vignettes = value and true or false
  elseif key == "intensity" and INTENSITY_SCALE[value] then
    cfg.intensity = value
  end
  if CJ.refreshPanel then CJ.refreshPanel() end
  return cfg
end

function CJ.resetDefaults()
  local cfg = charConfig()
  cfg.enabled = DEFAULTS.enabled
  cfg.audio = DEFAULTS.audio
  cfg.vignettes = DEFAULTS.vignettes
  cfg.intensity = DEFAULTS.intensity
  if CJ.refreshPanel then CJ.refreshPanel() end
  return cfg
end

function CJ.audition(kind)
  if not charConfig().enabled then return false end
  local t = nowTime()
  if kind == "clearcast" then
    onClearcastGain(true)
  elseif kind == "crit" then
    onFireCrit(false)
  elseif kind == "scorch" then
    local nextS = (state.scorchStacks % 5) + 1
    onScorchUpdate(nextS, t + (nextS == 5 and 5.2 or 26), true)
    playCue("fireRelease")
  elseif kind == "pom" then
    onPomGain(true)
  elseif kind == "arcanepower" then
    onArcanePowerGain(15, t + 15, true)
  elseif kind == "pyro" then
    state.castActive = true
    state.castSpell = "Pyroblast"
    state.castKind = "pyro"
    state.castStart = t - 1.2
    state.castEnd = t + 0.55
    state.castProgress = 0.68
    state.auditionCastEnd = t + 0.55
    playCue("fireRelease")
    addBurst("fireRelease", { dur = 0.44, size = 215, r = 1.0, g = 0.74, b = 0.22, alpha = 0.90, sparks = 9 })
    impulseRecoil(0, -54, 1.5)
    wakeHud()
  elseif kind == "kill" then
    onKillingBlow()
  elseif kind == "interrupt" then
    onInterrupt()
  elseif kind == "lowmana" then
    state.lowMana = true
    state.auditionLowManaEnd = t + 3.0
    playCue("lowMana")
    wakeHud()
  else
    return false
  end
  return true
end

-- ------------------------------------------------------------------ /ff juice Control & Audition Panel --
local AUDITION_SPECS = {
  { key = "clearcast",   label = "Clearcasting",  tip = "Arcane Concentration proc: violet-gold rune halo + chime." },
  { key = "crit",        label = "Fire Crit",     tip = "Solar-amber radial ember burst, recoil jolt + crit audio." },
  { key = "scorch",      label = "Scorch +1",     tip = "Steps Fire Vulnerability pips 1..5 (5/5 molten glow + refresh warning)." },
  { key = "pom",         label = "PoM Ready",     tip = "Presence of Mind ready sigil + time-snap chime." },
  { key = "arcanepower", label = "Arcane Power",  tip = "15s burst vignette + countdown bar + arcane surge." },
  { key = "pyro",        label = "Pyro Cast",     tip = "Pyroblast charge arc build-up -> flame-snap release." },
  { key = "kill",        label = "Killing Blow",  tip = "Golden-crimson kill burst, streak counter + low thump." },
  { key = "interrupt",   label = "Interrupt",     tip = "Crystalline spell shatter + red horizontal recoil shake." },
  { key = "lowmana",     label = "Low Mana",      tip = "Sapphire edge shimmer + gentle low-mana chime." },
}

local function buildPanel()
  if CJ.panel and CJ.panel.frame then return CJ.panel end
  local ui = ns.ff and ns.ff.ui
  if not ui or type(ui.makeChrome) ~= "function" then return nil end

  local W, H = 446, 356
  local f = ui.makeChrome("CombatJuicePanel", "Combat Juice — Arcane/Fire", W, H, false)
  if not f then return nil end

  local p = { frame = f, auditionButtons = {} }
  CJ.panel = p

  -- Section 1: Live Toggles & Intensity
  local topBox = try(CreateFrame, "Frame", nil, f)
  topBox:SetSize(W - 24, 96)
  topBox:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -32)
  ui.panel(topBox, ui.LOOK.side, 0, 22)

  local topHdr = topBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  topHdr:SetPoint("LEFT", topBox, "TOPLEFT", 10, -11)
  topHdr:SetText("Live Controls  (instant, no reload)")

  p.enabledCb = ui.check(topBox, 10, -28, "Enabled", function(on) CJ.setOption("enabled", on) end,
    "Turn Arcane/Fire Combat Juice visuals and audio on or off immediately.")
  p.audioCb = ui.check(topBox, 134, -28, "Custom Audio", function(on) CJ.setOption("audio", on) end,
    "Play custom multi-variant Arcane/Fire audio cues on SFX channel.")
  p.vignettesCb = ui.check(topBox, 276, -28, "Edge Vignettes", function(on) CJ.setOption("vignettes", on) end,
    "Subtle screen-edge blooms for Arcane Power, Clearcasting, Low Mana and Low HP.")

  local intLbl = topBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  intLbl:SetPoint("TOPLEFT", topBox, "TOPLEFT", 14, -66)
  intLbl:SetText("Intensity:")

  -- Crisp Warcraft Intensity pills (Subtle / Balanced / Bold) with clear active gold styling
  local pillSpecs = {
    { "subtle",   "Subtle",   "Restrained bursts, smaller recoil, gentle vignettes." },
    { "balanced", "Balanced", "Clean ARPG feedback tuned for raid & dungeon clarity." },
    { "bold",     "Bold",     "Larger bursts, punchier micro-recoil, richer edge bloom." },
  }
  local pillRow = { buttons = {} }
  for i, spec in ipairs(pillSpecs) do
    local pb = try(CreateFrame, "Button", nil, topBox)
    if pb then
      pb:SetSize(84, 22)
      pb:SetPoint("TOPLEFT", topBox, "TOPLEFT", 82 + (i - 1) * 92, -61)
      pb.border = pb:CreateTexture(nil, "BACKGROUND")
      pb.border:SetAllPoints()
      pb.bg = pb:CreateTexture(nil, "BORDER")
      pb.bg:SetPoint("TOPLEFT", pb, "TOPLEFT", 1, -1)
      pb.bg:SetPoint("BOTTOMRIGHT", pb, "BOTTOMRIGHT", -1, 1)
      pb.text = pb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      pb.text:SetPoint("CENTER")
      pb.text:SetText(spec[2])
      pb.value = spec[1]
      pb:SetScript("OnClick", function(self) CJ.setOption("intensity", self.value) end)
      ui.tip(pb, spec[2], spec[3])
      pillRow.buttons[i] = pb
    end
  end
  function pillRow.set(val)
    for _, pb in ipairs(pillRow.buttons) do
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
  p.intensityRow = pillRow

  -- Section 2: Live Audition Grid (every button clearly labelled by trigger)
  local audBox = try(CreateFrame, "Frame", nil, f)
  audBox:SetSize(W - 24, 158)
  audBox:SetPoint("TOPLEFT", topBox, "BOTTOMLEFT", 0, -8)
  ui.panel(audBox, ui.LOOK.side, 0, 22)

  local audHdr = audBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  audHdr:SetPoint("LEFT", audBox, "TOPLEFT", 10, -11)
  audHdr:SetText("Live Audition  (visual + audio preview in town)")

  local cols, btnW, btnH, gapX, gapY = 3, 126, 26, 10, 10
  local startX, startY = 12, -36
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
  local footY = -312
  p.probeBtn = ui.button(f, 14, footY, 210, "Forever Probe (/ff juiceprobe)", function()
    CJ.toggleProbe()
  end, "Record clean vs issecretvalue combat event payloads on WoW Forever 12.0.")
  if p.probeBtn then p.probeBtn:SetHeight(24) end

  p.resetBtn = ui.button(f, W - 134, footY, 120, "Reset Defaults", function()
    CJ.resetDefaults()
  end, "Restore Enabled, Custom Audio, Edge Vignettes and Balanced intensity.")
  if p.resetBtn then p.resetBtn:SetHeight(24) end

  -- Escape closes without EVER touching UISpecialFrames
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

-- Slash entrypoint called from FantasyForce.lua (/ff juice [probe|on|off|subtle|balanced|bold|reset])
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
  CJ.togglePanel()
  return nil
end
