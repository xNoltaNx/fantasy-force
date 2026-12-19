-- FantasyForce WoW Forever Arcane/Fire (32/16/3) Troll Mage Combat Juice:
-- Balanced ARPG visual & audio feedback anchored to a single non-protected, click-through (EnableMouse(false))
-- HUD overlay frame (FantasyForceCombatJuiceHUD). Pure Lua OnUpdate with 0 idle CPU cost when inactive,
-- 100% combat-safe, 100% issecretvalue-guarded, 0 Blizzard frame taint.
--
-- Features tailored for WoW Forever 32/16/3 Troll Arcane/Fire + 32:9 ultrawide + HyperHDR backlight:
--   1. 32:9-safe center layout (strict pixel offsets from UIParent CENTER) + 4 flush 0px HyperHDR perimeter
--      gradient strips (TOP/BOTTOM/LEFT/RIGHT, 66px fade + 16px HyperHDR saturation boost rim) with live toggle.
--   2. Symmetric dual Forever build-up arcs:
--      - Arcane Blast Charge Gauge (1..4 violet-magenta pips below reticle; HARMFUL+HELPFUL aura + cast fallback,
--        <2.5s urgency pulse, 4-stack <35% mana-heat reminder, clears on Missiles/Wrath/Barrage or 8s)
--      - Heating Up -> Fast 1.5s Pyroblast (1..3 molten-amber pips upper-right — #1 Priority! 3/3 solar-gold flare +
--        molten-amber HyperHDR accent winning precedence over Missile Barrage + Fire Blast CD synergy glint)
--   3. Missile Barrage (Priority #3: electric-cyan/violet chime + pulsing side chevrons + Arcane Missiles rapid
--      spark channel progress arc with subtle 400ms SpellQueueWindow end timing tick)
--   4. Presence of Mind -> Arcane Wrath (PoM sigil + 3.5s deep-violet Arcane Wrath charge-up -> massive violet-gold
--      detonation + 4px recoil + HyperHDR flash + 6s CD ready glint at 3..4 AB stacks)
--   5. Troll Racials: Berserking (solo crimson-gold shimmer; stacked with Arcane Power -> OVERDRIVE electric
--      violet-crimson HyperHDR pulses) & Rapid Regeneration (6s jungle-emerald channel arc + emerald HyperHDR wash,
--      verdant finish burst vs early-break warning recoil, plus <35% HP off-CD emerald ready nudge)
--   6. Smart /stopcasting 0.10s macro pivot buffer: genuine enemy CLEU SPELL_INTERRUPT plays red recoil +
--      JuiceInterrupt.ogg; voluntary /stopcasting pivots dissolve into a sleek mana-save shimmer with 0 error shatter
--   7. Clearcasting, Fire Crit / Ignite / Impact, Low Mana (<20%), Low HP (<30%), Killing Blow streaks
--   8. /ff juice 10-button Forever audition & live control panel + /ff juiceprobe (events + player aura names)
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
  if cfg.hyperHdr == nil then cfg.hyperHdr = DEFAULTS.hyperHdr end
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

-- ------------------------------------------------------------------ WoW Forever Arcane/Fire spell catalogs --
local CAST_SPELLS = {
  ["Arcane Wrath"] = { kind = "wrath",  dur = 3.5 },
  ["Arcane Blast"] = { kind = "arcane", dur = 2.5 },
  ["Pyroblast"]    = { kind = "pyro",   dur = 1.5 },
  ["Fireball"]     = { kind = "fire",   dur = 3.0 },
  ["Scorch"]       = { kind = "scorch", dur = 1.5 },
  ["Flamestrike"]  = { kind = "fire",   dur = 3.0 },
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
  -- Killing blow momentum
  killStreak = 0,
  killLabelT = 0,
  -- Interrupt label
  interruptLabelT = 0,
  -- HyperHDR perimeter status & transient edge flash
  activePerimeter = nil,
  edgeFlashT = 0,
  edgeFlashDur = 0.45,
  edgeFlashR = 1,
  edgeFlashG = 0.72,
  edgeFlashB = 0.2,
  edgeFlashA = 0.55,
  -- Damped micro-spring recoil (reticle ring)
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
  -- Strictly pixel offsets from UIParent CENTER: 32:9 ultrawide safe!
  t:SetPoint("CENTER", hud, "CENTER", x, y)
  t:SetSize(aw, ah)
  t:SetAlpha(alpha > 1 and 1 or alpha)
  try(t.SetRotation, t, rot or 0)
  t:Show()
  return t
end

local function drawLabel(text, x, y, size, r, g, b, alpha, noPill)
  if not hud or not text or text == "" or alpha <= 0.004 then return nil end
  local a = alpha > 1 and 1 or alpha
  -- Dark obsidian scrim pill guarantees crisp readability & >= 4.5:1 contrast over bright effects or raid terrain
  if not noPill then
    local pw = max(84, floor(#text * size * 0.64) + 18)
    local ph = size + 8
    drawSprite("SOLID", 45, x, y, pw, ph, 0.78 * a, 0, 0.04, 0.03, 0.07, "BLEND")
  end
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
  fs:SetTextColor(r or 1, g or 0.92, b or 0.68, 1)
  fs:SetAlpha(a)
  fs:Show()
  return fs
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
  addBurst("pomDischarge", { dur = 0.54, size = 280, r = 1.0, g = 0.84, b = 0.58, alpha = 0.96, spin = 2.4, sparks = 12 })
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
  updateOverdriveFlag()
  if fromAudition then state.auditionApEnd = expT end
  if not was or fromAudition then
    playCue("arcanePower")
    local r = state.overdrive and 0.98 or 0.72
    local g = state.overdrive and 0.22 or 0.36
    local b = state.overdrive and 0.76 or 1.0
    addBurst("arcaneSurge", { dur = 0.65, size = 290, r = r, g = g, b = b, alpha = 0.94, spin = 1.5, sparks = 12 })
    impulseRecoil(0, 0, 2.0)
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
    addBurst("berserkSurge", {
      dur = 0.56, size = 260,
      r = state.overdrive and 0.98 or 1.0,
      g = state.overdrive and 0.24 or 0.42,
      b = state.overdrive and 0.72 or 0.16,
      alpha = 0.90, spin = -1.8, sparks = 10,
    })
    impulseRecoil(0, 0, 1.8)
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
      local pipX = (stacks - 2.5) * 32
      local pipY = -138 + abs(stacks - 2.5) * 4
      addBurst("abPip", {
        dur = 0.30, x = pipX, y = pipY, size = stacks == 4 and 84 or 54,
        r = stacks == 4 and 1.0 or 0.84, g = stacks == 4 and 0.46 or 0.32, b = 1.0,
        alpha = 0.92, sparks = stacks == 4 and 6 or 3,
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
      local ang = (0.28 + (stacks - 1) * 0.24)
      local px, py = cos(ang) * 164, sin(ang) * 164
      if stacks >= 3 then
        playCue("fireRelease")
        addBurst("emberCrit", {
          dur = 0.56, x = px, y = py, size = 165,
          r = 1.0, g = 0.78, b = 0.16, alpha = 0.96, spin = 1.4, sparks = 12,
        })
        triggerEdgeFlash(1.0, 0.64, 0.08, 0.42, 0.58)
        impulseRecoil(0, -52, 1.5)
      else
        addBurst("huPip", {
          dur = 0.28, x = px, y = py, size = 58,
          r = 1.0, g = 0.58, b = 0.14, alpha = 0.88, sparks = 4,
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

local function onMissileBarrageGain(fromAudition)
  if not charConfig().enabled then return end
  local was = state.missileBarrage
  state.missileBarrage = true
  state.mbAge = 0
  if fromAudition then state.auditionMbEnd = nowTime() + 5.0 end
  if not was or fromAudition then
    playCue("clearcast")
    addBurst("arcaneSigil", {
      dur = 0.50, size = 236, r = 0.28, g = 0.86, b = 1.0, alpha = 0.88, spin = -1.6, sparks = 8,
    })
    -- Only flash cyan-violet perimeter if #1 Priority (3/3 Heating Up) isn't already dominating
    if not state.fastPyroReady then
      triggerEdgeFlash(0.16, 0.84, 1.0, 0.36, 0.48)
    end
    impulseRecoil(0, 0, 1.4)
  end
  wakeHud()
end

local function onMissileBarrageEnd()
  state.missileBarrage = false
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

local function onPivotShimmer()
  if not charConfig().enabled then return end
  state.pivotCount = state.pivotCount + 1
  -- Sleek subtle mana-save pivot shimmer straight into proc spell (0 error shake, 0 JuiceInterrupt.ogg!)
  addBurst("pivotShimmer", {
    dur = 0.28, x = 0, y = 116, size = 118,
    r = 0.46, g = 0.88, b = 1.0, alpha = 0.74, sparks = 5,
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
  addBurst("interrupt", { dur = 0.38, size = 216, r = 1.0, g = 0.22, b = 0.20, alpha = 0.90, sparks = 8 })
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
    addBurst("interrupt", { dur = 0.40, size = 210, r = 1.0, g = 0.34, b = 0.18, alpha = 0.90, sparks = 8 })
    triggerEdgeFlash(0.98, 0.24, 0.14, 0.38, 0.54)
  else
    state.rapidRegenDoneT = 1.35
    addBurst("rapidRegenComplete", {
      dur = 0.62, size = 265, r = 0.16, g = 0.96, b = 0.46, alpha = 0.92, spin = 1.4, sparks = 12,
    })
    triggerEdgeFlash(0.10, 0.94, 0.42, 0.48, 0.58)
    impulseRecoil(0, 0, 1.8)
  end
  wakeHud()
end

local function onCastRelease(spellName, isInstant)
  if not charConfig().enabled then return end
  state.castActive = false
  state.castProgress = 0
  state.auditionCastEnd = 0

  if spellName == "Arcane Wrath" then
    local big = state.pom or state.arcanePower or state.overdrive
    onArcaneBlastUpdate(0, 0, false, false)
    playCue("crit")
    addBurst("pomDischarge", {
      dur = big and 0.64 or 0.52,
      size = big and 300 or 255,
      r = 0.94, g = 0.66, b = 1.0,
      alpha = 0.98, spin = 2.2, sparks = big and 16 or 12,
    })
    addBurst("emberCrit", {
      dur = 0.48, x = 0, y = 112,
      size = big and 168 or 136,
      r = 1.0, g = 0.80, b = 0.36,
      alpha = 0.95, spin = -1.6, sparks = big and 10 or 6,
    })
    impulseRecoil(0, big and -92 or -74, big and 2.5 or 1.9)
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
      dur = 0.32, x = 0, y = 112, size = 135,
      r = 0.86, g = 0.42, b = 1.0, alpha = 0.84, spin = 1.8, sparks = state.overdrive and 10 or 6,
    })
    impulseRecoil(0, -34, 0.9)
    if isInstant and state.pom then onPomSpend() end
    wakeHud()
    return
  end

  if spellName == "Arcane Barrage" then
    onArcaneBlastUpdate(0, 0, false, false)
    addBurst("arcaneRelease", { dur = 0.42, size = 210, r = 0.78, g = 0.48, b = 1.0, alpha = 0.88, sparks = 8 })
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
  local isFire = isPyro or isFireBlast or spellName == "Scorch" or spellName == "Fireball" or spellName == "Flamestrike"
  if isFire then
    playCue("fireRelease")
    local fastPyro = isPyro and state.fastPyroReady
    if isPyro and state.heatingUp > 0 then
      onHeatingUpUpdate(0, 0, false)
    end
    addBurst("fireRelease", {
      dur = (isPyro or fastPyro) and 0.52 or 0.34,
      x = 0,
      y = 112,
      size = fastPyro and 172 or (isPyro and 148 or (isFireBlast and 112 or 124)),
      r = 1.0, g = isPyro and 0.80 or 0.66, b = 0.22,
      alpha = isPyro and 0.96 or 0.84,
      sparks = fastPyro and 14 or (isPyro and 10 or 6),
    })
    if fastPyro then triggerEdgeFlash(1.0, 0.70, 0.14, 0.42, 0.58) end
    impulseRecoil(0, isPyro and -68 or -36, isPyro and 1.7 or 0.9)
  end
  if state.arcanePower or state.berserking then
    local ov = state.overdrive
    addBurst("arcaneAccent", {
      dur = 0.34, size = ov and 225 or 195,
      r = ov and 0.98 or (state.arcanePower and 0.78 or 1.0),
      g = ov and 0.28 or (state.arcanePower and 0.45 or 0.44),
      b = ov and 0.74 or (state.arcanePower and 1.0 or 0.18),
      alpha = ov and 0.86 or 0.72, spin = -2.2, sparks = ov and 10 or 6,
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
  if kind == "fireBlastSynergy" then
    state.fireBlastSynergyCount = state.fireBlastSynergyCount + 1
    addBurst("readyGlint", {
      dur = 0.46, x = 152, y = 78, size = 112,
      r = 1.0, g = 0.74, b = 0.18, alpha = 0.92, sparks = 6,
    })
  elseif kind == "arcaneWrath" then
    state.arcaneWrathReadyCount = state.arcaneWrathReadyCount + 1
    addBurst("readyGlint", {
      dur = 0.46, x = 0, y = 118, size = 128,
      r = 0.86, g = 0.50, b = 1.0, alpha = 0.88, sparks = 6,
    })
  elseif kind == "rapidRegen" then
    addBurst("readyGlint", {
      dur = 0.50, x = -112, y = -86, size = 118,
      r = 0.16, g = 0.96, b = 0.46, alpha = 0.88, sparks = 5,
    })
  else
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
  if helpful["Missile Barrage"] then
    onMissileBarrageGain(false)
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
  -- Mana (<20% low-mana breath; <35% at 4 Arcane Blast stacks -> mana-heat warning)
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
  -- Health (<30% crimson pulse; <35% with Rapid Regeneration off CD -> subtle emerald ready nudge!)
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
  if state.clearcastLabelT > 0 or state.pomLabelT > 0 or state.killLabelT > 0 or state.interruptLabelT > 0 then return true end
  if #state.bursts > 0 then return true end
  if abs(state.recoilX) > 0.04 or abs(state.recoilY) > 0.04 or abs(state.recoilVelX) > 0.4 or abs(state.recoilVelY) > 0.4 then return true end
  if abs(state.recoilScale) > 0.004 or abs(state.recoilScaleVel) > 0.04 then return true end
  return false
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

  -- Resolve pending /stopcasting 0.10s pivot buffer (no follow-up spell -> gentle cancel fade, NEVER false shatter!)
  if state.pendingInterrupt and t >= state.pendingInterrupt.expires then
    state.pendingInterrupt = nil
    addBurst("cancelFade", { dur = 0.24, x = 0, y = 114, size = 84, r = 0.72, g = 0.68, b = 0.84, alpha = 0.48, sparks = 2 })
  end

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
  if state.missileBarrage then state.mbAge = state.mbAge + dt end
  if state.clearcastLabelT > 0 then state.clearcastLabelT = max(0, state.clearcastLabelT - dt) end
  if state.pomLabelT > 0 then state.pomLabelT = max(0, state.pomLabelT - dt) end
  if state.killLabelT > 0 then state.killLabelT = max(0, state.killLabelT - dt) end
  if state.interruptLabelT > 0 then state.interruptLabelT = max(0, state.interruptLabelT - dt) end
  if state.rapidRegenDoneT > 0 then state.rapidRegenDoneT = max(0, state.rapidRegenDoneT - dt) end
  if state.rapidRegenBrokenT > 0 then state.rapidRegenBrokenT = max(0, state.rapidRegenBrokenT - dt) end
  if state.abPulseT > 0 then state.abPulseT = max(0, state.abPulseT - dt) end
  if state.huPulseT > 0 then state.huPulseT = max(0, state.huPulseT - dt) end
  if state.edgeFlashT > 0 then state.edgeFlashT = max(0, state.edgeFlashT - dt) end

  -- Arcane Power & Berserking countdowns
  if state.arcanePower then
    state.apRemaining = max(0, state.apEnd - t)
    state.apIntensify = state.apRemaining > 0 and state.apRemaining <= 3.0
    if state.apRemaining <= 0 then onArcanePowerEnd() end
  end
  if state.berserking then
    state.berserkRemaining = max(0, state.berserkEnd - t)
    if state.berserkRemaining <= 0 then onBerserkingEnd() end
  end

  -- Arcane Blast timer & <2.5s urgency
  if state.abStacks > 0 and state.abEnd > 0 then
    state.abRemaining = max(0, state.abEnd - t)
    state.abUrgent = state.abRemaining > 0 and state.abRemaining < 2.5
    updateManaHeatFlag()
    if state.abRemaining <= 0 then onArcaneBlastUpdate(0, 0, false, false) end
  end

  -- Heating Up timer
  if state.heatingUp > 0 and state.huEnd > 0 and not state.huGlowActive then
    state.huRemaining = max(0, state.huEnd - t)
    if state.huRemaining <= 0 then onHeatingUpUpdate(0, 0, false) end
  end

  -- Cast anticipation progression
  if state.castActive then
    local span = max(0.15, state.castEnd - state.castStart)
    state.castProgress = clamp01((t - state.castStart) / span)
    if state.auditionCastEnd > 0 and t >= state.auditionCastEnd then
      onCastRelease(state.castSpell or "Arcane Wrath", false)
    end
  end

  -- Channel progression (Arcane Missiles / Evocation / Rapid Regeneration)
  if state.channelActive then
    local span = max(0.2, state.channelEnd - state.channelStart)
    state.channelProgress = clamp01((t - state.channelStart) / span)
    local rem = max(0, state.channelEnd - t)
    state.channelQueueReady = (state.channelKind == "missiles" or state.channelKind == "evocation") and rem > 0 and rem <= 0.45
    if state.channelKind == "missiles" and t >= state.channelNextTick then
      state.channelTicks = state.channelTicks + 1
      state.channelNextTick = t + (state.channelFast and 0.30 or 0.55)
      local ang = (state.channelTicks * 1.35) % (2 * pi)
      addBurst("arcaneTick", {
        dur = 0.26, x = cos(ang) * 102, y = sin(ang) * 102, size = state.channelFast and 72 or 58,
        r = state.channelFast and 0.44 or 0.80, g = state.channelFast and 0.86 or 0.48, b = 1.0,
        alpha = 0.88, sparks = 3,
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
    hidePerimeter()
    beginDraw()
    endDraw()
    if hud then hud:Hide() end
    return
  end

  -- -------------------------------------------------------- draw active 32:9 ARPG HUD --
  beginDraw()
  local rx, ry = state.recoilX, state.recoilY
  local rScale = 1 + state.recoilScale

  -- 1. Flush 4-edge HyperHDR perimeter glow (priority-ordered, never muddy RGB mixing)
  if cfg.vignettes then
    if state.channelActive and state.channelKind == "rapidRegen" then
      local pulse = 0.5 + 0.5 * sin(state.clock * 2.4)
      drawPerimeter("rapidRegen", 0.08, 0.90, 0.38, (0.34 + 0.12 * pulse) * m)
    elseif state.lowHealth then
      local pulse = 0.5 + 0.5 * sin(state.clock * 5.0)
      drawPerimeter("lowHealth", 0.96, 0.10, 0.14, (0.34 + 0.16 * pulse) * m)
    elseif state.fastPyroReady then
      -- #1 Priority (3/3 Fast Pyroblast): molten-amber/gold dominates HyperHDR perimeter (beats Missile Barrage!)
      -- If Overdrive/AP is also active, LEFT/RIGHT carry the Overdrive/AP side accent so both read cleanly!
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

  -- 2. Reticle framing ring (thin, luminous, wide-open 200px center!)
  local showReticle = state.clearcasting or state.pom or state.arcanePower or state.berserking
    or state.castActive or state.channelActive or state.abStacks > 0 or state.heatingUp > 0 or state.missileBarrage
  if showReticle then
    local ringS = 224 * rScale
    local rr, rg, rb = 1.0, 0.72, 0.34
    if state.channelActive and state.channelKind == "rapidRegen" then rr, rg, rb = 0.18, 0.94, 0.46
    elseif state.overdrive then rr, rg, rb = 0.98, 0.28, 0.76
    elseif state.fastPyroReady then rr, rg, rb = 1.0, 0.76, 0.18
    elseif state.missileBarrage then rr, rg, rb = 0.32, 0.86, 1.0
    elseif state.arcanePower then rr, rg, rb = 0.78, 0.46, 1.0
    elseif state.berserking then rr, rg, rb = 1.0, 0.40, 0.18
    elseif state.clearcasting then rr, rg, rb = 0.86, 0.62, 1.0
    elseif state.interruptLabelT > 0 then rr, rg, rb = 1.0, 0.28, 0.24 end
    drawSprite("FavorRing", 12, rx, ry, ringS, ringS, 0.28 * m, 0, rr, rg, rb, "ADD")
  end

  -- 3. Clearcasting persistent violet-gold rune halo (open center)
  if state.clearcasting then
    local pulse = 0.84 + 0.16 * sin(state.clock * 4.2)
    local sz = 258 * rScale * (0.985 + 0.02 * sin(state.clock * 3.0))
    drawSprite("JuiceArcaneSigil", 20, rx, ry, sz, sz, 0.78 * pulse * m, state.clock * 0.45, 0.94, 0.80, 1.0, "ADD")
    drawSprite("FavorRing", 18, rx, ry, sz * 0.92, sz * 0.92, 0.24 * pulse * m, -state.clock * 0.3, 1.0, 0.86, 0.48, "ADD")
  end

  -- 4. Presence of Mind glowing golden-violet ready sigil
  if state.pom then
    local pulse = 0.82 + 0.18 * sin(state.clock * 5.2)
    local sz = (state.clearcasting and 284 or 248) * rScale
    drawSprite("JuiceArcaneSigil", 22, rx, ry, sz, sz, 0.84 * pulse * m, -state.clock * 0.65, 1.0, 0.82, 0.56, "ADD")
    for k = 0, 3 do
      local ang = k * (pi * 0.5) + state.clock * 0.65
      drawSprite("FavorGlint", 24, rx + cos(ang) * (sz * 0.44), ry + sin(ang) * (sz * 0.44), 26, 26, 0.72 * pulse * m, ang, 1.0, 0.88, 0.58, "ADD")
    end
  end

  -- 5. Cast anticipation arc (Arcane Wrath deep-violet 3.5s charge-up, Arcane Blast violet, Fire/Pyro molten-gold)
  if state.castActive then
    local p = state.castProgress
    local N = 15
    local R = 122 * rScale
    local startAng, endAng = pi * 0.80, pi * 0.20
    local isWrath = state.castKind == "wrath"
    local isArc = state.castKind == "arcane"
    for idx = 1, N do
      local frac = (idx - 1) / (N - 1)
      local ang = lerp(startAng, endAng, frac)
      local px, py = rx + cos(ang) * R, ry + sin(ang) * R
      if frac <= p then
        local hot = frac > p - 0.16
        local sr, sg, sb
        if isWrath then
          sr = hot and 1.0 or lerp(0.62, 0.98, frac)
          sg = hot and 0.86 or lerp(0.22, 0.56, frac)
          sb = hot and 0.64 or 1.0
        elseif isArc then
          sr = hot and 0.96 or lerp(0.66, 0.92, frac)
          sg = hot and 0.78 or lerp(0.32, 0.54, frac)
          sb = 1.0
        else
          sr = 1.0
          sg = hot and 0.94 or lerp(0.54, 0.84, frac)
          sb = hot and 0.68 or lerp(0.14, 0.34, frac)
        end
        drawSprite("FavorDisc", 28, px, py, hot and 10.5 or 7.5, hot and 10.5 or 7.5, 0.94, 0, sr, sg, sb, "BLEND")
        drawSprite("FavorGlow", 29, px, py, hot and 32 or 20, hot and 32 or 20, (hot and 0.90 or 0.48) * m, 0, sr, sg, sb, "ADD")
      else
        drawSprite("FavorDisc", 26, px, py, 5.5, 5.5, 0.34, 0, 0.30, 0.22, 0.36, "BLEND")
      end
    end
    local tipAng = lerp(startAng, endAng, p)
    drawSprite("FavorTwinkle", 32, rx + cos(tipAng) * R, ry + sin(tipAng) * R, 28 * m, 28 * m, 0.95, state.clock * 4,
      isWrath and 1.0 or 1.0, isWrath and 0.84 or 0.94, isWrath and 0.72 or 0.66, "ADD")
    local rem = max(0, state.castEnd - t)
    local cname = state.castSpell or "Cast"
    drawLabel(format("%s  %.1fs", cname, rem), rx, ry + 144, 12,
      isWrath and 0.96 or 1.0, isWrath and 0.82 or 0.92, isWrath and 1.0 or 0.68, 0.98)
  end

  -- 6. Channel progress arc (Arcane Missiles + 400ms SpellQueueWindow end tick / Evocation / Rapid Regeneration)
  if state.channelActive then
    local p = state.channelProgress
    local span = max(0.2, state.channelEnd - state.channelStart)
    local rem = max(0, state.channelEnd - t)
    local isRegen = state.channelKind == "rapidRegen"
    local isEvo = state.channelKind == "evocation"
    local isMissiles = state.channelKind == "missiles"
    local N = 15
    local R = 122 * rScale
    local startAng, endAng = pi * 0.80, pi * 0.20
    local queueFrac = clamp01(1 - (0.40 / span))

    for idx = 1, N do
      local frac = (idx - 1) / (N - 1)
      local ang = lerp(startAng, endAng, frac)
      local px, py = rx + cos(ang) * R, ry + sin(ang) * R
      if frac <= p then
        local cr, cg, cb = 0.78, 0.48, 1.0
        if isRegen then cr, cg, cb = 0.14, 0.95, 0.44
        elseif isEvo then cr, cg, cb = 0.36, 0.78, 1.0
        elseif state.channelFast then cr, cg, cb = 0.34, 0.88, 1.0 end
        drawSprite("FavorDisc", 28, px, py, 8.5, 8.5, 0.94, 0, cr, cg, cb, "BLEND")
        drawSprite("FavorGlow", 29, px, py, 24, 24, 0.60 * m, 0, cr, cg, cb, "ADD")
      else
        drawSprite("FavorDisc", 26, px, py, 5.5, 5.5, 0.34, 0, 0.24, 0.26, 0.32, "BLEND")
      end
    end

    -- Subtle 400ms SpellQueueWindow timing notch on Arcane Missiles / Evocation channel arc
    if isMissiles or isEvo then
      local qAng = lerp(startAng, endAng, queueFrac)
      local qx, qy = rx + cos(qAng) * (R + 2), ry + sin(qAng) * (R + 2)
      local lit = state.channelQueueReady
      drawSprite("FavorGlint", 34, qx, qy, lit and 26 or 14, lit and 10 or 6, lit and 0.98 or 0.65, qAng + pi * 0.5,
        lit and 0.96 or 0.68, lit and 1.0 or 0.90, 1.0, "ADD")
    end

    if isEvo then
      local phase = (state.clock * 1.4) % 1
      local rIn = lerp(152, 98, phase)
      drawSprite("FavorRing", 24, rx, ry, rIn * 2, rIn * 2, (1 - phase) * 0.65 * m, 0, 0.38, 0.72, 1.0, "ADD")
      drawLabel(format("EVOCATION  %.1fs", rem), rx, ry + 144, 12, 0.72, 0.92, 1.0, 0.96)
    elseif isRegen then
      local pulse = 0.80 + 0.20 * sin(state.clock * 3.6)
      drawSprite("FavorRing", 24, rx, ry, 236 * rScale, 236 * rScale, 0.52 * pulse * m, state.clock * 0.8, 0.16, 0.96, 0.46, "ADD")
      drawLabel(format("RAPID REGEN  %.1fs", rem), rx, ry + 144, 12, 0.56, 1.0, 0.72, 0.98)
    elseif isMissiles then
      drawSprite("FavorRing", 24, rx, ry, 232 * rScale, 232 * rScale, 0.44 * m, state.clock * 1.6,
        state.channelFast and 0.36 or 0.82, state.channelFast and 0.86 or 0.52, 1.0, "ADD")
      drawLabel(format("ARCANE MISSILES  %.1fs", rem), rx, ry + 144, 12, 0.80, 0.90, 1.0, 0.96)
    end
  end

  -- 7. Arcane Power / Berserking / OVERDRIVE countdown bar cleanly above cast readout
  local showBurstBar = (state.arcanePower and state.apDuration > 0) or (state.berserking and state.berserkDuration > 0)
  if showBurstBar then
    local rem = state.arcanePower and state.apRemaining or state.berserkRemaining
    local dur = state.arcanePower and state.apDuration or state.berserkDuration
    local frac = clamp01(rem / max(0.1, dur))
    local barW, barH = 176, 8
    local barY = ry + 190
    drawSprite("SOLID", 28, rx, barY, barW + 6, barH + 6, 0.90, 0,
      state.overdrive and 0.46 or 0.28, state.overdrive and 0.12 or 0.16, state.overdrive and 0.38 or 0.44, "BLEND")
    drawSprite("SOLID", 30, rx, barY, barW + 2, barH + 2, 0.94, 0, 0.08, 0.04, 0.14, "BLEND")
    local pulse = (state.apIntensify or state.overdrive) and (0.76 + 0.24 * sin(state.clock * 8.5)) or 1.0
    local fw = max(2, barW * frac)
    local fr, fg, fb = 0.72, 0.34, 1.0
    local labelTxt = format("ARCANE POWER  %.1fs", rem)
    if state.overdrive then
      fr, fg, fb = 0.98, 0.26, 0.72
      labelTxt = format("OVERDRIVE  %.1fs", rem)
    elseif not state.arcanePower then
      fr, fg, fb = 1.0, 0.36, 0.18
      labelTxt = format("BERSERKING  %.1fs", rem)
    elseif state.apIntensify then
      fr, fg, fb = 1.0, 0.46, 1.0
    end
    drawSprite("SOLID", 32, rx - (barW - fw) * 0.5, barY, fw, barH, 0.96 * pulse, 0, fr, fg, fb, "BLEND")
    drawSprite("FavorGlow", 34, rx - barW * 0.5 + fw, barY, 32 * m, 24 * m, 0.88 * pulse, 0, fr, min(1, fg + 0.2), fb, "ADD")
    drawLabel(labelTxt, rx, barY + 18, 12, 1.0, state.overdrive and 0.86 or 0.90, 1.0, 0.98)
  end

  -- 8. Arcane Blast 1..4 violet-magenta curved pip gauge cleanly below reticle
  if state.abStacks > 0 then
    local urgentPulse = state.abUrgent and (0.52 + 0.48 * sin(state.clock * 9.0)) or 1.0
    local heatPulse = state.abManaHeat and (0.55 + 0.45 * sin(state.clock * 7.5)) or 0
    if state.abStacks >= 4 then
      drawSprite("FavorGlow", 18, rx, ry - 135, 178, 44,
        (0.36 + 0.12 * sin(state.clock * 4.0)) * urgentPulse * m, 0,
        state.abManaHeat and 1.0 or 0.90, state.abManaHeat and 0.46 or 0.32, state.abManaHeat and 0.58 or 1.0, "ADD")
    end
    for p = 1, 4 do
      local off = p - 2.5
      local px = rx + off * 32
      local py = ry - 138 + abs(off) * 4
      local lit = p <= state.abStacks
      if lit then
        local hot = state.abStacks >= 4
        local pr = lerp(0.68, 1.0, (p - 1) / 3)
        local pg = state.abManaHeat and lerp(0.36, 0.68, heatPulse) or lerp(0.28, 0.54, (p - 1) / 3)
        local pb = state.abManaHeat and lerp(1.0, 0.34, heatPulse) or 1.0
        local pipS = (hot and 16 or (12.5 + p * 0.7)) * (1 + (state.abPulseT > 0 and p == state.abStacks and state.abPulseT or 0))
        drawSprite("FavorDisc", 28, px, py, pipS, pipS, 0.96 * urgentPulse, 0, pr, pg, pb, "BLEND")
        drawSprite("FavorGlow", 30, px, py, pipS * 2.4, pipS * 2.4, (hot and 0.80 or 0.56) * urgentPulse * m, 0, pr, pg, pb, "ADD")
      else
        drawSprite("FavorDisc", 26, px, py, 10.5, 10.5, 0.58, 0, 0.38, 0.28, 0.48, "BLEND")
      end
    end
    local abTxt
    if state.abManaHeat then
      abTxt = format("ARCANE BLAST 4/4  DUMP MANA %.1fs", max(0.1, state.abRemaining))
      drawLabel(abTxt, rx, ry - 164, 11, 1.0, 0.78, 0.48, 0.82 + 0.18 * heatPulse)
    elseif state.abUrgent then
      abTxt = format("ARCANE BLAST %d/4  %.1fs!", state.abStacks, max(0.1, state.abRemaining))
      drawLabel(abTxt, rx, ry - 164, 11, 1.0, 0.76, 1.0, 0.78 + 0.22 * urgentPulse)
    else
      abTxt = format("ARCANE BLAST %d/4  %.1fs", state.abStacks, max(0.1, state.abRemaining))
      drawLabel(abTxt, rx, ry - 164, 11, 0.94, 0.82, 1.0, 0.95)
    end
  end

  -- 9. Heating Up 1..3 molten-amber pips upper-right of reticle (#1 Priority -> Fast 1.5s Pyroblast!)
  if state.heatingUp > 0 then
    local ready = state.fastPyroReady
    local flick = state.heatingUp == 2 and (0.76 + 0.24 * sin(state.clock * 12.0)) or 1.0
    local readyPulse = ready and (0.82 + 0.18 * sin(state.clock * 7.2)) or 1.0
    local R = 164 * rScale
    if ready then
      local midAng = 0.52
      local mx, my = rx + cos(midAng) * R, ry + sin(midAng) * R
      drawSprite("JuiceEmberBurst", 24, mx, my, 128 * readyPulse * m, 128 * readyPulse * m, 0.88 * readyPulse, state.clock * 1.2, 1.0, 0.76, 0.16, "ADD")
    end
    for p = 1, 3 do
      local ang = 0.28 + (p - 1) * 0.24
      local px, py = rx + cos(ang) * R, ry + sin(ang) * R
      local lit = p <= state.heatingUp
      if lit then
        local pr = 1.0
        local pg = ready and 0.88 or (p == 2 and 0.68 or 0.54)
        local pb = ready and 0.24 or 0.12
        local pipS = (ready and 16.5 or (12.5 + p)) * (1 + (state.huPulseT > 0 and p == state.heatingUp and state.huPulseT or 0))
        drawSprite("FavorDisc", 30, px, py, pipS, pipS, 0.96 * flick * readyPulse, 0, pr, pg, pb, "BLEND")
        drawSprite("FavorGlow", 31, px, py, pipS * 2.5, pipS * 2.5, (ready and 0.86 or 0.58) * flick * m, 0, 1.0, pg, pb, "ADD")
      else
        drawSprite("FavorDisc", 26, px, py, 10, 10, 0.42, 0, 0.30, 0.18, 0.10, "BLEND")
      end
    end
    if ready then
      drawLabel("FAST PYROBLAST!", rx + 262, ry + 84, 13, 1.0, 0.92, 0.44, 0.98)
    else
      drawLabel(format("HEATING UP %d/3", state.heatingUp), rx + 248, ry + 84, 11, 1.0, 0.84, 0.46, 0.94)
    end
  end

  -- 10. Missile Barrage pulsing electric-cyan/violet side chevrons (Priority #3 — readable alongside Heating Up!)
  if state.missileBarrage then
    local pulse = 0.74 + 0.26 * sin(state.clock * 6.5)
    local wobble = sin(state.clock * 5.2) * 5
    for _, side in ipairs({ -1, 1 }) do
      local cx = rx + side * (162 + wobble)
      local cy = ry - 12
      -- Two angled strokes forming a crisp luminous chevron pointing inward toward reticle
      drawSprite("FavorGlint", 30, cx, cy + 12, 34 * m, 10 * m, 0.92 * pulse, side * -0.68, 0.32, 0.90, 1.0, "ADD")
      drawSprite("FavorGlint", 30, cx, cy - 12, 34 * m, 10 * m, 0.92 * pulse, side * 0.68, 0.68, 0.56, 1.0, "ADD")
      drawSprite("FavorGlow", 26, cx, cy, 58 * m, 68 * m, 0.42 * pulse * m, 0, 0.24, 0.84, 1.0, "ADD")
    end
    drawLabel("MISSILE BARRAGE", rx - 246, ry - 12, 12, 0.66, 0.95, 1.0, 0.96)
  end

  -- 11. Low-HP Rapid Regeneration ready nudge indicator (subtle emerald icon glow left-bottom)
  if state.rapidRegenNudge and not (state.channelActive and state.channelKind == "rapidRegen") then
    local ep = 0.65 + 0.35 * sin(state.clock * 5.5)
    drawSprite("FavorGlow", 26, rx - 132, ry - 92, 46 * m, 46 * m, 0.54 * ep * m, 0, 0.14, 0.96, 0.46, "ADD")
    drawLabel("RAPID REGEN READY", rx - 196, ry - 92, 11, 0.54, 1.0, 0.70, 0.86 + 0.14 * ep)
  end

  -- 12. Transient radial bursts & spark particles (kept on perimeter so center stays clean!)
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
    elseif b.kind == "arcaneSigil" or b.kind == "arcaneRelease" or b.kind == "pomReady" or b.kind == "pomDischarge"
      or b.kind == "arcaneSurge" or b.kind == "berserkSurge" or b.kind == "rapidRegenComplete" then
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

  -- 13. Crisp brief callout labels (strictly non-overlapping with cast readout and AP/Overdrive bar!)
  local labelY = showBurstBar and (ry + 242) or (ry + 172)
  if state.clearcastLabelT > 0 then
    local a = clamp01(state.clearcastLabelT / 0.35)
    drawLabel("CLEARCASTING", rx, labelY, 14, 0.94, 0.84, 1.0, a)
    labelY = labelY + 24
  end
  if state.pomLabelT > 0 then
    local a = clamp01(state.pomLabelT / 0.35)
    drawLabel("PRESENCE OF MIND", rx, labelY, 14, 1.0, 0.88, 0.56, a)
    labelY = labelY + 24
  end
  if state.interruptLabelT > 0 then
    local a = clamp01(state.interruptLabelT / 0.25)
    drawLabel("INTERRUPTED", rx, labelY, 14, 1.0, 0.54, 0.50, a)
    labelY = labelY + 24
  end
  if state.rapidRegenBrokenT > 0 then
    local a = clamp01(state.rapidRegenBrokenT / 0.30)
    drawLabel("REGEN BROKEN!", rx, labelY, 14, 1.0, 0.60, 0.44, a)
    labelY = labelY + 24
  elseif state.rapidRegenDoneT > 0 then
    local a = clamp01(state.rapidRegenDoneT / 0.35)
    drawLabel("REGEN COMPLETE", rx, labelY, 14, 0.56, 1.0, 0.72, a)
    labelY = labelY + 24
  end
  if state.killLabelT > 0 then
    local a = clamp01(state.killLabelT / 0.35)
    local txt = state.killStreak >= 2 and format("KILLING BLOW  %dx", state.killStreak) or "KILLING BLOW"
    drawLabel(txt, rx, ry - 190, 14, 1.0, 0.86, 0.44, a)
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
  -- Genuine enemy SPELL_INTERRUPT targeting the player -> immediate red recoil + JuiceInterrupt.ogg shatter!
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
      onMissileBarrageGain(false)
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
    -- Smart /stopcasting macro pivot: if high-priority proc is active while dropping Arcane Blast, pivot cleanly now;
    -- otherwise hold in 0.10s pivot buffer so macro follow-ups NEVER false-shatter!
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
  if CJ.refreshPanel then CJ.refreshPanel() end
  return cfg
end

function CJ.audition(kind)
  if not charConfig().enabled then return false end
  local t = nowTime()
  if kind == "arcaneblast" then
    local nextS = (state.abStacks % 4) + 1
    onArcaneBlastUpdate(nextS, t + (nextS == 4 and 2.2 or 7.5), false, true)
    if nextS == 4 then state.abManaHeat = true end
  elseif kind == "heatingup" then
    local nextS = (state.heatingUp % 3) + 1
    onHeatingUpUpdate(nextS, t + 10, true)
  elseif kind == "missilebarrage" then
    onMissileBarrageGain(true)
  elseif kind == "overdrive" then
    onBerserkingGain(12, t + 12, true)
    onArcanePowerGain(15, t + 15, true)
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
    state.channelStart = t
    state.channelEnd = t + 6.0
    state.channelProgress = 0.15
    state.auditionChannelEnd = t + 6.0
    wakeHud()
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
  { key = "arcaneblast",    label = "Arcane Blast +1 (1..4)",     tip = "Steps Arcane Blast charges 1..4 (4/4 mana-heat & <2.5s urgency pulse)." },
  { key = "heatingup",      label = "Heating Up +1 (1..3)",       tip = "#1 Priority: steps Heating Up 1..3 (3/3 Fast Pyroblast solar-gold flare + HyperHDR flash)." },
  { key = "missilebarrage", label = "Missile Barrage",            tip = "Priority #3: electric-cyan/violet chime, pulsing side chevrons & HyperHDR rim." },
  { key = "overdrive",      label = "Arcane Power + Berserking",  tip = "OVERDRIVE: electric violet-crimson HyperHDR pulses + haste cast sparks." },
  { key = "pomwrath",       label = "PoM -> Arcane Wrath",        tip = "Presence of Mind sigil + 3.5s deep-violet Arcane Wrath charge -> violet-gold detonation." },
  { key = "rapidregen",     label = "Rapid Regen (6s)",           tip = "Troll 6s channeled heal: jungle-emerald channel arc & lush emerald HyperHDR wash." },
  { key = "clearcast",      label = "Clearcasting",               tip = "Arcane Concentration proc: violet-gold rune halo + crystalline chime." },
  { key = "critkill",       label = "Fire Crit / Kill",           tip = "Solar-amber crit burst + Killing Blow streak & micro-spring recoil." },
  { key = "interrupt",      label = "Enemy Interrupt",            tip = "Genuine enemy interrupt shatter + JuiceInterrupt.ogg + red horizontal recoil." },
  { key = "lowmana",        label = "Low Mana",                   tip = "Deep ocean-sapphire HyperHDR breath + low-mana chime." },
}

local function buildPanel()
  if CJ.panel and CJ.panel.frame then return CJ.panel end
  local ui = ns.ff and ns.ff.ui
  if not ui or type(ui.makeChrome) ~= "function" then return nil end

  local W, H = 486, 424
  local f = ui.makeChrome("CombatJuicePanel", "Combat Juice — Arcane/Fire (32/16/3)", W, H, false)
  if not f then return nil end

  local p = { frame = f, auditionButtons = {} }
  CJ.panel = p

  -- Section 1: Live Toggles, HyperHDR Edge Boost & Intensity
  local topBox = try(CreateFrame, "Frame", nil, f)
  topBox:SetSize(W - 24, 126)
  topBox:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -32)
  ui.panel(topBox, ui.LOOK.side, 0, 22)

  local topHdr = topBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  topHdr:SetPoint("LEFT", topBox, "TOPLEFT", 10, -11)
  topHdr:SetText("Live Controls  (instant, no reload)")

  p.enabledCb = ui.check(topBox, 10, -26, "Enabled", function(on) CJ.setOption("enabled", on) end,
    "Turn Arcane/Fire Combat Juice visuals and audio on or off immediately.")
  p.audioCb = ui.check(topBox, 138, -26, "Custom Audio", function(on) CJ.setOption("audio", on) end,
    "Play custom multi-variant Arcane/Fire audio cues on SFX channel.")
  p.vignettesCb = ui.check(topBox, 290, -26, "Edge Vignettes", function(on) CJ.setOption("vignettes", on) end,
    "4 flush viewport-edge perimeter glows (off hides all 4 strips cleanly).")
  p.hyperHdrCb = ui.check(topBox, 10, -59, "HyperHDR Edge Boost", function(on) CJ.setOption("hyperHdr", on) end,
    "Boost outermost 16 px viewport edge saturation for HyperHDR ambient wall lighting.")

  local intLbl = topBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  intLbl:SetPoint("TOPLEFT", topBox, "TOPLEFT", 14, -98)
  intLbl:SetText("Intensity:")

  local pillSpecs = {
    { "subtle",   "Subtle",   "Restrained bursts, smaller recoil, gentle perimeter wash." },
    { "balanced", "Balanced", "Clean ARPG feedback tuned for 32:9 raid & dungeon clarity." },
    { "bold",     "Bold",     "Larger bursts, punchier micro-recoil, richer HyperHDR wash." },
  }
  local pillRow = { buttons = {} }
  for i, spec in ipairs(pillSpecs) do
    local pb = try(CreateFrame, "Button", nil, topBox)
    if pb then
      pb:SetSize(94, 22)
      pb:SetPoint("TOPLEFT", topBox, "TOPLEFT", 88 + (i - 1) * 104, -93)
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

  -- Section 2: Live Audition Grid (2x5 grid — 10 Forever rotation triggers, generous width, zero clipping)
  local audBox = try(CreateFrame, "Frame", nil, f)
  audBox:SetSize(W - 24, 212)
  audBox:SetPoint("TOPLEFT", topBox, "BOTTOMLEFT", 0, -8)
  ui.panel(audBox, ui.LOOK.side, 0, 22)

  local audHdr = audBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  audHdr:SetPoint("LEFT", audBox, "TOPLEFT", 10, -11)
  audHdr:SetText("Live Audition  (WoW Forever 32/16/3 preview in town)")

  local cols, btnW, btnH, gapX, gapY = 2, 213, 28, 12, 6
  local startX, startY = 12, -34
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

  -- Section 3: Bottom Utility Row (Forever Probe + Reset Defaults — full 12px panel margin!)
  local footY = -386
  p.probeBtn = ui.button(f, 12, footY, 236, "Forever Probe (/ff juiceprobe)", function()
    CJ.toggleProbe()
  end, "Record clean vs issecretvalue combat events and non-secret player aura names on WoW Forever 12.0.")
  if p.probeBtn then p.probeBtn:SetHeight(24) end

  p.resetBtn = ui.button(f, W - 132, footY, 120, "Reset Defaults", function()
    CJ.resetDefaults()
  end, "Restore Enabled, Custom Audio, Edge Vignettes, HyperHDR Edge Boost and Balanced intensity.")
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
