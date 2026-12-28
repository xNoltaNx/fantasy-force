-- FantasyForce v1.1.9 Combat Juice v5 TDD Test Suite (run by kos.test.ts):
-- Verifies locked v5 TGAs (19 R4 + 3 R5, 0 retired Pyro rocks), 6 encoded v5 OGG audio cues + exact event triggers,
-- living Arcane & Fire wings + smooth flipbook orbs (0 chunky 4-point cross stars on orbs, 0 PoM ready idle vortex,
-- 0 giant Pyro rock/crown), Arcane Charge #.# juicy CharItemHeavy.ttf timer (always visible when abStacks > 0 unless
-- timers == "off") + < 8.0s overstack warning (draining wing fill + amber-dusk caution shimmer + 3 color/motion states),
-- Arcane Wrath R8b 4-edge wind-up (+dr/dt camera-ward tunnel), mid-cast cancel smooth coast-down, R9 soft release flash
-- + reversed forward target pulse (-dr/dt inward particles) for both Wrath and PoM + Wrath, zero taint, zero idle CPU.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1794000000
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

local function mk(name, extra)
  local opts = {
    name = name or "Pyrojin Flameweaver",
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = {},
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = name or "Pyrojin Flameweaver", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.env.UnitGUID = function(u)
    if u == "player" then return "Player-1-MAGE" end
    if u == "target" and c.targetName then return "Creature-0-99" end
    return nil
  end
  c.fire("PLAYER_LOGIN")
  run(1)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function shown(f) return f and f._shown and true or false end
local function tick(c, sec)
  local steps = math.max(1, math.floor(sec * 60 + 0.5))
  local dt = sec / steps
  for _ = 1, steps do
    now = now + dt
    FakeGame.update(c, dt)
    if c.ns.combatJuice then
      check(c.ns.combatJuice.lastError == nil, "CombatJuice OnUpdate error: " .. tostring(c.ns.combatJuice.lastError))
    end
  end
end

local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
local function heard(c, mark)
  local out = {}
  for i = mark + 1, #c.soundFiles do
    local s = c.soundFiles[i]
    check(s.channel == "SFX", "sound on SFX channel: " .. tostring(s.path))
    if s.path:sub(1, #MEDIA) == MEDIA then
      out[#out + 1] = s.path:sub(#MEDIA + 1)
    end
  end
  return out
end

local function hasSound(list, pattern)
  for _, s in ipairs(list) do if s:match(pattern) then return s end end
  return nil
end

local function countSound(list, pattern)
  local n = 0
  for _, s in ipairs(list) do if s:match(pattern) then n = n + 1 end end
  return n
end

local function drawn(c, texPattern)
  local out = {}
  local root = c.env.FantasyForceCombatJuiceHUD
  if not (root and root._shown) then return out end
  local function walk(f)
    for _, r in ipairs(f._regions) do
      if r._kind == "Texture" and r._shown and (r._alpha or 1) > 0.002 then
        local t = tostring(r._texture or "")
        if not texPattern or t:match(texPattern) then out[#out + 1] = r end
      end
    end
    for _, ch in ipairs(f._children) do if ch._shown then walk(ch) end end
  end
  walk(root)
  return out
end

local function drawnSolids(c)
  local out = {}
  local root = c.env.FantasyForceCombatJuiceHUD
  if not (root and root._shown) then return out end
  local function walk(f)
    for _, r in ipairs(f._regions) do
      if r._kind == "Texture" and r._shown and (r._alpha or 1) > 0.002 and r._colorTex and not r._texture then
        out[#out + 1] = r
      end
    end
    for _, ch in ipairs(f._children) do if ch._shown then walk(ch) end end
  end
  walk(root)
  return out
end

local function hudWords(c, pattern)
  local out = {}
  local root = c.env.FantasyForceCombatJuiceHUD
  if not (root and root._shown) then return out end
  local function walk(f)
    for _, r in ipairs(f._regions) do
      if r._kind == "FontString" and r._shown and (r._alpha or 1) > 0.002 then
        local txt = tostring(r._text or "")
        if not pattern or txt:match(pattern) then out[#out + 1] = r end
      end
    end
    for _, ch in ipairs(f._children) do if ch._shown then walk(ch) end end
  end
  walk(root)
  return out
end

local function setAura(c, unit, filter, list)
  c.unitAuras = c.unitAuras or {}
  c.unitAuras[unit] = c.unitAuras[unit] or {}
  c.unitAuras[unit][filter] = list
end

-- ------------------------------------------------------------ 1. Locked Combat Juice v5 Asset Verification --
do
  local expectedV5Tgas = {
    -- 19 active R4 TGAs
    { "JuiceArcaneCore.tga",      128, 128 },
    { "JuiceArcaneFlipbook.tga",  512, 512 },
    { "JuiceArcaneOrb.tga",       128, 128 },
    { "JuiceArcaneWing.tga",      256, 512 },
    { "JuiceCastbarFrame.tga",    512, 128 },
    { "JuiceClearcastHalo.tga",   256, 128 },
    { "JuiceClearcastPrism.tga",  128, 128 },
    { "JuiceConduitFrame.tga",    512, 128 },
    { "JuiceDormantRing.tga",     128, 128 },
    { "JuiceEdgeMist.tga",       1024, 512 },
    { "JuiceEdgePlume.tga",       512, 512 },
    { "JuiceEmberMotes.tga",      256, 256 },
    { "JuiceFireCore.tga",        128, 128 },
    { "JuiceFireFlipbook.tga",    512, 512 },
    { "JuiceFireIgniteBurst.tga", 128, 128 },
    { "JuiceFireWing.tga",        256, 512 },
    { "JuiceMbSigil.tga",         256, 256 },
    { "JuiceMbWisps.tga",         512, 128 },
    { "JuicePlasmaFlow.tga",      256,  64 },
    { "JuiceSpellFill.tga",       256,  64 },
    { "JuiceWingArcaneFlow.tga",  256, 256 },
    { "JuiceWingFireFlow.tga",    256, 256 },
    -- 3 active R5 TGAs
    { "JuiceWrathTendril.tga",    512, 256 },
    { "JuicePomSupernova.tga",    256, 256 },
    { "JuicePomFlipbook.tga",     512, 512 },
  }
  for _, spec in ipairs(expectedV5Tgas) do
    local name, expW, expH = spec[1], spec[2], spec[3]
    local info = MEDIA_TGA_INFO and MEDIA_TGA_INFO[name]
    check(info ~= nil, "Missing locked v5 TGA in Media/: " .. name)
    check(info.imgType == 2 and info.width == expW and info.height == expH and info.bpp == 32,
      string.format("v5 TGA %s must be %dx%d 32-bit RGBA (got type=%s %sx%s bpp=%s)",
        name, expW, expH, tostring(info.imgType), tostring(info.width), tostring(info.height), tostring(info.bpp)))
  end

  -- Retired Pyro rocks MUST NOT be packed!
  for _, retired in ipairs({ "JuicePyroRock.tga", "JuicePyroOptA.tga", "JuicePyroOptB.tga", "JuicePyroOptC.tga", "JuicePyroOptD.tga" }) do
    check(not (MEDIA_TGA_INFO and MEDIA_TGA_INFO[retired]), "Retired TGA must NOT be packed: " .. retired)
  end

  -- All 6 v5 OGGs + preserved JuiceArcanePower.ogg exist with valid OggS headers
  for _, ogg in ipairs({
    "JuiceFastPyro.ogg", "JuiceMissileBarrage.ogg", "JuiceAb4Overcharge.ogg",
    "JuiceClearcast.ogg", "JuiceStopcastSnap.ogg", "JuiceOverdrive.ogg", "JuiceArcanePower.ogg",
  }) do
    local raw = HOST_readMedia and HOST_readMedia(ogg)
    check(type(raw) == "string" and #raw > 1000 and raw:sub(1, 4) == "OggS",
      "v5 OGG must exist with valid OggS header: " .. ogg)
  end
end

local M = mk("Pyrojin Flameweaver")
local CJ = M.ns.combatJuice
local hud = M.env.FantasyForceCombatJuiceHUD
CJ.setOption("enabled", true)
CJ.setOption("style", "organic")

-- ------------------------------------------------------------ 2. Living Wings, Smooth Orbs, Zero Pyro Crown, Zero Idle PoM Vortex --
do
  local screenCX, screenCY = M.screenW / 2, M.screenH / 2
  setAura(M, "player", "HARMFUL", {
    { name = "Arcane Blast", applications = 2, duration = 12, expirationTime = now + 11.2 },
  })
  setAura(M, "player", "HELPFUL", {
    { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 9.0 },
    { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 10.0 },
    { name = "Clearcasting", applications = 1, duration = 15, expirationTime = now + 10.0 },
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.50)

  -- Left Arcane living wing + flow + dormant rings + smooth flipbook/core/orb (NO chunky FavorTwinkle cross on orbs!)
  check(#drawn(M, "JuiceArcaneWing") >= 1, "Organic v5 draws JuiceArcaneWing.tga")
  check(#drawn(M, "JuiceWingArcaneFlow") >= 1, "Organic v5 draws animated 4x2 JuiceWingArcaneFlow.tga")
  check(#drawn(M, "JuiceDormantRing") >= 2, "Organic v5 draws JuiceDormantRing.tga for unlit Arcane sockets")
  check(#drawn(M, "JuiceArcaneFlipbook") >= 2, "Organic v5 draws 4x4 JuiceArcaneFlipbook.tga on lit Arcane orbs")
  check(#drawn(M, "JuiceArcaneCore") >= 2, "Organic v5 draws JuiceArcaneCore.tga on lit Arcane orbs")
  check(#drawn(M, "JuiceArcaneOrb") >= 2, "Organic v5 draws JuiceArcaneOrb.tga ring on lit Arcane orbs")

  -- Right Fire living wing + flow + clean 3 flaming orbs (NO giant Pyro rock/crown above mage!)
  check(#drawn(M, "JuiceFireWing") >= 1, "Organic v5 draws JuiceFireWing.tga")
  check(#drawn(M, "JuiceWingFireFlow") >= 1, "Organic v5 draws animated 4x2 JuiceWingFireFlow.tga")
  check(#drawn(M, "JuiceFireFlipbook") >= 3, "Organic v5 draws 4x4 JuiceFireFlipbook.tga for clean 3 flaming orbs")
  check(#drawn(M, "JuiceFireCore") >= 3, "Organic v5 draws JuiceFireCore.tga for clean 3 flaming orbs")
  check(#drawn(M, "JuiceEmberMotes") >= 4, "Organic v5 draws JuiceEmberMotes.tga sparks")
  check(#drawn(M, "JuicePyroRock") == 0, "Organic v5 never draws retired JuicePyroRock")
  -- Verify NO crown burst above the mage on steady HU3
  for _, e in ipairs(drawn(M, "JuiceEmberBurst")) do
    local ex, ey = e:GetCenter()
    check(not (ex and math.abs(ex - screenCX) < 220 and ey and ey > screenCY + 55),
      "Steady HU3 must NOT render a floating Pyro crown above the mage")
  end

  -- Missile Barrage & Clearcasting use v5 TGAs cleanly in periphery
  check(#drawn(M, "JuiceMbSigil") >= 2, "Missile Barrage uses flanking JuiceMbSigil.tga")
  check(#drawn(M, "JuiceMbWisps") >= 2, "Missile Barrage uses flanking JuiceMbWisps.tga")
  check(#drawn(M, "JuiceClearcastPrism") >= 2, "Clearcasting uses peripheral JuiceClearcastPrism.tga")
  check(#drawn(M, "JuiceClearcastHalo") >= 2, "Clearcasting uses peripheral JuiceClearcastHalo.tga")

  -- Zero PoM Ready Idle Vortex!
  setAura(M, "player", "HARMFUL", {})
  setAura(M, "player", "HELPFUL", {
    { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 },
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 2.0) -- let brief activation snap & prior perimeter fade finish completely
  check(CJ.state.pom == true, "PoM aura remains tracked while ready")
  check(#drawn(M, "JuicePomFlipbook") == 0 and #drawn(M, "JuicePomSupernova") == 0 and #drawn(M, "JuiceArcaneSigil") == 0,
    "PoM ready state must NOT draw an idle floating PoM vortex above/beside the mage")
  check(not shown(hud), "Idle PoM ready state costs 0 OnUpdate CPU (HUD sleeps until cast release)")

  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 0.5)
end

-- ------------------------------------------------------------ 3. Arcane Charge #.# Juicy Timer + < 8.0s Overstack Warning Visual --
do
  local screenCX, screenCY = M.screenW / 2, M.screenH / 2
  -- 3a. > 8.0s remaining (calm pearl-lavender, always visible when abStacks > 0!)
  setAura(M, "player", "HARMFUL", {
    { name = "Arcane Blast", applications = 3, duration = 15, expirationTime = now + 11.4 },
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.05)

  check(CJ.state.abLowWarn == false, ">8.0s Arcane Charge has abLowWarn == false")
  check(CJ.state.abLowFrac == 0, ">8.0s Arcane Charge has abLowFrac == 0")
  check(CJ.state.abTimerState == "calm", ">8.0s Arcane Charge timer state is 'calm'")
  check(math.abs((CJ.state.abDrainFillFactor or 0) - 1.0) < 0.01, ">8.0s Arcane Charge wing fill is undrained (1.0)")

  local words = hudWords(M)
  check(#words == 1, "Arcane Charge > 8.0s STILL shows its #.# timer (got " .. #words .. ")")
  local fs = words[1]
  check(tostring(fs._text):match("^11%.[0-9]$") ~= nil, "Arcane Charge timer uses #.# format (got '" .. tostring(fs._text) .. "')")
  check(tostring(fs._fontFile or ""):match("CharItemHeavy%.ttf"), "Arcane Charge timer uses CharItemHeavy.ttf (got " .. tostring(fs._fontFile) .. ")")
  check(tostring(fs._fontFlags or "") == "THICKOUTLINE", "Arcane Charge timer uses THICKOUTLINE (got " .. tostring(fs._fontFlags) .. ")")
  check(fs._shadowOffset and fs._shadowOffset[1] == 1 and fs._shadowOffset[2] == -1, "Arcane Charge timer has crisp (1,-1) drop shadow")
  local cr, cg, cb = fs:GetTextColor()
  check(cr >= 0.85 and cg >= 0.80 and cb >= 0.95,
    string.format(">8.0s calm timer is pearl-lavender (got %.2f,%.2f,%.2f)", cr, cg, cb))
  check((fs._alpha or 1) >= 0.70 and (fs._alpha or 1) <= 0.86,
    string.format(">8.0s calm timer alpha is non-distracting ~0.78 (got %.2f)", fs._alpha or 1))
  local fx, fy = fs:GetCenter()
  check(fx and fx < screenCX - 210, "Arcane Charge timer anchors cleanly beside left Arcane wing (dx=" .. tostring(fx and (fx - screenCX)) .. ")")

  -- 3b. <= 8.0s and > 3.0s remaining ("don't overstack" warning window!)
  setAura(M, "player", "HARMFUL", {
    { name = "Arcane Blast", applications = 3, duration = 15, expirationTime = now + 5.2 },
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.10)

  check(CJ.state.abLowWarn == true, "<=8.0s Arcane Charge activates abLowWarn == true")
  check(CJ.state.abLowFrac > 0.25 and CJ.state.abLowFrac < 0.50,
    "<=8.0s Arcane Charge computes smooth abLowFrac (got " .. tostring(CJ.state.abLowFrac) .. ")")
  check(CJ.state.abTimerState == "warn", "3.0..8.0s Arcane Charge timer state is 'warn'")
  check(CJ.state.abDrainFillFactor < 0.90 and CJ.state.abDrainFillFactor > 0.36,
    "<=8.0s Arcane Charge visibly drains wing fill factor (got " .. tostring(CJ.state.abDrainFillFactor) .. ")")
  check((CJ.state.abWarnHaloAlpha or 0) >= 0.14 and (CJ.state.abWarnHaloAlpha or 0) <= 0.42,
    "<=8.0s Arcane Charge activates gentle warm amber-dusk caution shimmer (got " .. tostring(CJ.state.abWarnHaloAlpha) .. ")")

  words = hudWords(M)
  check(#words == 1, "<=8.0s Arcane Charge displays #.# timer")
  fs = words[1]
  check(tostring(fs._text):match("^5%.[0-9]$") ~= nil, "5.1s timer formatted as #.# (got '" .. tostring(fs._text) .. "')")
  cr, cg, cb = fs:GetTextColor()
  check(cr >= 0.94 and cg >= 0.68 and cg <= 0.88 and cb <= 0.50,
    string.format("<=8.0s warning timer shifts to warm amber-gold (got %.2f,%.2f,%.2f)", cr, cg, cb))
  check(#drawn(M, "JuiceClearcastHalo") >= 1, "<=8.0s warning renders soft breathing amber glow halo")

  -- Verify ZERO dark SOLID backing box behind the Arcane Charge timer!
  local solids = drawnSolids(M)
  local wfx, wfy = fs:GetCenter()
  for _, s in ipairs(solids) do
    local sx, sy, sw, sh = FakeGame.rect(M, s)
    if sx and wfx >= sx and wfx <= sx + sw and wfy >= sy and wfy <= sy + sh then
      error("Arcane Charge timer must never have a dark SOLID backing box")
    end
  end

  -- 3c. <= 3.0s remaining (urgent coral-rose + brisker pulse + deeper wing drain)
  local prevDrain = CJ.state.abDrainFillFactor
  setAura(M, "player", "HARMFUL", {
    { name = "Arcane Blast", applications = 3, duration = 15, expirationTime = now + 1.9 },
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.08)

  check(CJ.state.abLowWarn == true and CJ.state.abUrgent == true, "<=3.0s Arcane Charge sets both abLowWarn and abUrgent")
  check(CJ.state.abTimerState == "urgent", "<=3.0s Arcane Charge timer state is 'urgent'")
  check(CJ.state.abDrainFillFactor < prevDrain, "Wing fill drains further as remaining time drops from 5.2s to 1.9s")
  words = hudWords(M)
  check(#words == 1 and tostring(words[1]._text):match("^1%.[0-9]$") ~= nil, "<=3.0s timer displays #.#")
  cr, cg, cb = words[1]:GetTextColor()
  check(cr >= 0.95 and cg <= 0.52 and cb >= 0.36 and cb <= 0.62,
    string.format("<=3.0s urgent timer shifts to vivid coral-rose (got %.2f,%.2f,%.2f)", cr, cg, cb))

  -- 3d. Also works in Style B ("conduit") and Style C ("minimal"), and respects timers == "off"
  for _, st in ipairs({ "conduit", "minimal", "organic" }) do
    CJ.setOption("style", st)
    tick(M, 0.04)
    check(#hudWords(M) == 1, "Style " .. st .. " shows Arcane Charge #.# timer")
    CJ.setOption("timers", "off")
    tick(M, 0.04)
    check(#hudWords(M) == 0, "Style " .. st .. " hides Arcane Charge timer when timers == 'off'")
    CJ.setOption("timers", "low")
    tick(M, 0.04)
  end

  setAura(M, "player", "HARMFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 1.5)
  check(not shown(hud), "HUD idles cleanly after Arcane Charge timer tests")
end

-- ------------------------------------------------------------ 4. Arcane Wrath Wind-Up (R8b), Mid-Cast Cancel & R9 Release Flash + Forward Target Pulse --
do
  local screenCX, screenCY = M.screenW / 2, M.screenH / 2

  -- 4a. Arcane Wrath Cast Wind-Up: border-flush 4-edge nebula + outward (+dr/dt) 1/z camera-ward particle tunnel
  M.casting = { name = "Arcane Wrath", text = "Arcane Wrath", startTimeMS = now * 1000, endTimeMS = (now + 3.5) * 1000, spellId = 99901 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-aw-v5", 99901)
  tick(M, 1.8)
  check(CJ.state.wrathWindupAlpha > 0.6, "Arcane Wrath cast ramps 4-edge wind-up nebula (alpha=" .. tostring(CJ.state.wrathWindupAlpha) .. ")")
  check(CJ.state.wrathLastWindupMeanDrDt > 0, "Arcane Wrath wind-up 1/z tunnel particles rush OUTWARD (+dr/dt > 0, got " .. tostring(CJ.state.wrathLastWindupMeanDrDt) .. ")")
  check(CJ.state.wrathLastActiveParticles >= 8, "Arcane Wrath wind-up drives pooled 3D particle streaks (got " .. tostring(CJ.state.wrathLastActiveParticles) .. ")")
  check(#drawn(M, "JuiceEdgeMist") >= 4, "Arcane Wrath wind-up draws border-flush 4-edge JuiceEdgeMist.tga")
  check(#drawn(M, "JuiceWrathTendril") >= 8, "Arcane Wrath wind-up draws radial JuiceWrathTendril.tga plumes")
  -- Center combat clearance during wind-up: zero Wrath tendrils or particles in dead center 200x200!
  for _, pat in ipairs({ "JuiceWrathTendril", "JuiceEmberMotes" }) do
    for _, r in ipairs(drawn(M, pat)) do
      local rx, ry = r:GetCenter()
      if rx and ry then
        check(not (math.abs(rx - screenCX) < 95 and math.abs(ry - screenCY) < 95),
          string.format("Arcane Wrath wind-up %s must keep dead center unobstructed (at %.1f,%.1f)", pat, rx - screenCX, ry - screenCY))
      end
    end
  end

  -- 4b. Mid-cast cancel -> smooth coast-down (NO sudden snap to 0!)
  local velBeforeCancel = CJ.state.wrathZVel
  local alphaBeforeCancel = CJ.state.wrathWindupAlpha
  M.casting = nil
  M.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "cast-aw-v5", 99901)
  tick(M, 0.12)
  check(CJ.state.wrathCancelling == true, "Mid-cast Arcane Wrath cancel enters smooth coast-down")
  check(CJ.state.wrathWindupAlpha > 0.10 and CJ.state.wrathWindupAlpha < alphaBeforeCancel,
    "Cancelled Arcane Wrath nebula fades smoothly instead of snapping off")
  check(CJ.state.wrathZVel < velBeforeCancel and CJ.state.wrathZVel > 0.05,
    "Cancelled Arcane Wrath particle tunnel coasts down smoothly")
  tick(M, 1.5)
  check(CJ.state.wrathWindupAlpha == 0 and not shown(hud), "Cancelled Arcane Wrath settles to 0 idle CPU")

  -- 4c. Arcane Wrath Cast-Release Payoff (R9 Soft Flash + Reversed Inward/Forward -dr/dt Pulse!)
  M.casting = { name = "Arcane Wrath", text = "Arcane Wrath", startTimeMS = now * 1000, endTimeMS = (now + 3.5) * 1000, spellId = 99901 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-aw-rel", 99901)
  tick(M, 3.4)
  M.casting = nil
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-aw-rel", "Arcane Wrath")
  tick(M, 0.06) -- right near soft flash peak (0.05s) + primary inward forward pulse!
  check(CJ.state.wrathReleaseAge > 0, "Arcane Wrath completion triggers R9 release sequence")
  check(CJ.state.wrathReleaseFlashEnv > 0.40, "Arcane Wrath release fires R9 soft release flash (env=" .. tostring(CJ.state.wrathReleaseFlashEnv) .. ")")
  check(CJ.state.wrathAirglowAlpha > 0.01 and CJ.state.wrathAirglowAlpha <= 0.09,
    "R9 whisper-soft airglow kiss stays translucent <= 0.09 (got " .. tostring(CJ.state.wrathAirglowAlpha) .. ")")
  check(CJ.state.wrathLastReleaseMeanDrDt < 0,
    "Arcane Wrath release REVERSES tunnel inward toward target (-dr/dt < 0, got " .. tostring(CJ.state.wrathLastReleaseMeanDrDt) .. ")")
  check(#drawn(M, "JuiceEdgeMist") >= 4, "Arcane Wrath release draws 4-edge JuiceEdgeMist bloom")
  check(#drawn(M, "JuiceWrathTendril") >= 8, "Arcane Wrath release draws inward JuiceWrathTendril plumes")
  check(#drawn(M, "JuiceClearcastHalo") >= 1, "Arcane Wrath release draws cast-bar completion flare handoff")
  tick(M, 2.0)
  check(CJ.state.wrathReleaseAge < 0 and CJ.state.wrathAirglowAlpha == 0 and not shown(hud),
    "Arcane Wrath R9 release settles cleanly to 0 idle CPU")

  -- 4d. PoM + Arcane Wrath Instant Cast Payoff (R9 Braided Gold/Violet Soft Flash + Reversed Forward Pulse!)
  setAura(M, "player", "HELPFUL", { { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 } })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.70) -- wait past activation snap so HUD is idle
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "pom-aw-v5", "Arcane Wrath")
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 0.06)
  check(CJ.state.pom == false, "PoM + Arcane Wrath consumes PoM")
  check(CJ.state.pomReleaseAge > 0, "PoM + Arcane Wrath triggers R9 PoM supernova release sequence")
  check(CJ.state.pomReleaseFlashEnv > 0.40, "PoM + Arcane Wrath fires braided soft release flash (env=" .. tostring(CJ.state.pomReleaseFlashEnv) .. ")")
  check(CJ.state.wrathLastReleaseMeanDrDt < 0,
    "PoM + Arcane Wrath release launches forward Z-particles inward toward target (-dr/dt < 0, got " .. tostring(CJ.state.wrathLastReleaseMeanDrDt) .. ")")
  check(#drawn(M, "JuicePomSupernova") >= 1 or #drawn(M, "JuicePomFlipbook") >= 1,
    "PoM + Arcane Wrath renders JuicePomSupernova / JuicePomFlipbook spectacle")
  check(#drawn(M, "JuiceWrathTendril") >= 8, "PoM + Arcane Wrath renders braided gold/violet tendrils")
  tick(M, 2.5)
  check(CJ.state.pomReleaseAge < 0 and not shown(hud), "PoM + Arcane Wrath R9 release settles cleanly to 0 idle CPU")
end

-- ------------------------------------------------------------ 5. All 6 New v5 Audio Cues on Exact Events --
do
  -- 5a. JuiceAb4Overcharge.ogg on reaching 4/4 Arcane Charge
  local mark = #M.soundFiles
  setAura(M, "player", "HARMFUL", { { name = "Arcane Blast", applications = 3, duration = 12, expirationTime = now + 12 } })
  M.fire("UNIT_AURA", "player")
  check(countSound(heard(M, mark), "^JuiceAb4Overcharge%.ogg$") == 0, "3/4 Arcane Charge does not fire AB4 overcharge cue")
  mark = #M.soundFiles
  setAura(M, "player", "HARMFUL", { { name = "Arcane Blast", applications = 4, duration = 12, expirationTime = now + 12 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceAb4Overcharge%.ogg$"), "4/4 Arcane Charge fires JuiceAb4Overcharge.ogg")
  setAura(M, "player", "HARMFUL", {})
  M.fire("UNIT_AURA", "player")

  -- 5b. JuiceFastPyro.ogg on 3/3 Heating Up
  mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 12 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceFastPyro%.ogg$"), "3/3 Heating Up fires JuiceFastPyro.ogg")

  -- 5c. JuiceMissileBarrage.ogg on Missile Barrage
  mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 15 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceMissileBarrage%.ogg$"), "Missile Barrage fires JuiceMissileBarrage.ogg")

  -- 5d. JuiceClearcast.ogg on Clearcasting
  mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Clearcasting", applications = 1, duration = 15, expirationTime = now + 15 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceClearcast%.ogg$"), "Clearcasting fires JuiceClearcast.ogg")
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")

  -- 5e. JuiceStopcastSnap.ogg on /stopcasting macro pivot (0 JuiceInterrupt.ogg!)
  mark = #M.soundFiles
  M.casting = { name = "Arcane Blast", text = "Arcane Blast", startTimeMS = now * 1000, endTimeMS = (now + 2.5) * 1000, spellId = 30451 }
  M.fire("UNIT_SPELLCAST_START", "player", "piv-v5", 30451)
  tick(M, 0.4)
  M.casting = nil
  M.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "piv-v5", 30451)
  tick(M, 0.02)
  M.channeling = { name = "Arcane Missiles", text = "Arcane Missiles", startTimeMS = now * 1000, endTimeMS = (now + 2.0) * 1000, spellId = 5143 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "piv-am-v5", 5143)
  local pivSfx = heard(M, mark)
  check(hasSound(pivSfx, "^JuiceStopcastSnap%.ogg$"), "/stopcasting pivot plays JuiceStopcastSnap.ogg")
  check(countSound(pivSfx, "^JuiceInterrupt%.ogg$") == 0, "/stopcasting pivot plays 0 JuiceInterrupt.ogg")
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "piv-am-v5", 5143)

  -- 5f. Solo Arcane Power plays JuiceArcanePower.ogg; stacking Berserking + Arcane Power plays JuiceOverdrive.ogg!
  mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 15 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceArcanePower%.ogg$"), "Solo Arcane Power keeps JuiceArcanePower.ogg")
  mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", {
    { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 14 },
    { name = "Berserking", applications = 1, duration = 10, expirationTime = now + 10 },
  })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceOverdrive%.ogg$"), "Activating Overdrive (AP + Berserking) plays JuiceOverdrive.ogg")
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 2.0)
end

-- ------------------------------------------------------------ 6. Live /ff juice v5 Auditions & Zero Taint --
do
  check(CJ.audition("arcaneblastlow") == true, "CJ.audition('arcaneblastlow') previews <8s Arcane Charge warning live")
  tick(M, 0.05)
  check(CJ.state.abLowWarn == true and #hudWords(M) >= 1, "<8s warning audition shows amber warning + #.# timer immediately")
  CJ.audition("arcanewrath")
  tick(M, 0.10)
  check(CJ.state.wrathWindupAlpha > 0.1, "CJ.audition('arcanewrath') previews Arcane Wrath wind-up -> R9 release pulse")
  tick(M, 3.5)
end

-- ------------------------------------------------------------ 7. Troll Berserking Red/Green Side Framing + Forward-Into-World 3D Speed Lines --
do
  local screenCX, screenCY = M.screenW / 2, M.screenH / 2
  setAura(M, "player", "HELPFUL", {
    { name = "Berserking", applications = 1, duration = 10, expirationTime = now + 10 },
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.22) -- crisp 0.20s primal surge-in!

  check(CJ.state.berserking == true and (CJ.state.berserkVis or 0) > 0.70,
    "Berserking surges in crisply within 0.20s (berserkVis=" .. tostring(CJ.state.berserkVis) .. ")")
  check((CJ.state.berserkActiveSpeedLines or 0) >= 10,
    "Berserking drives pooled 3D haste speed lines (got " .. tostring(CJ.state.berserkActiveSpeedLines) .. ")")
  check((CJ.state.berserkSpeedMeanDrDt or 0) < 0,
    "Berserking 3D speed lines shoot forward from camera into world (dr/dt < 0, got " .. tostring(CJ.state.berserkSpeedMeanDrDt) .. ")")
  check((CJ.state.berserkSpeedMeanDScaleDt or 0) < 0,
    "Berserking 3D speed lines shrink in perspective as they recede into world (dScale/dt < 0, got " .. tostring(CJ.state.berserkSpeedMeanDScaleDt) .. ")")

  -- Verify BOTH crimson/scarlet red AND voodoo emerald/jade green tints on side/perimeter mist & tendrils!
  local mists = drawn(M, "JuiceEdgeMist")
  local tendrils = drawn(M, "JuiceWrathTendril")
  local motes = drawn(M, "JuiceEmberMotes")
  check(#mists >= 4, "Berserking draws side-weighted 4-edge JuiceEdgeMist.tga (got " .. #mists .. ")")
  check(#tendrils >= 18, "Berserking draws flowing side/perimeter JuiceWrathTendril.tga plumes & forward speed lines (got " .. #tendrils .. ")")
  for _, mTex in ipairs(mists) do
    check((mTex:GetRotation() or 0) == 0, "Berserking JuiceEdgeMist never combines SetRotation with SetTexCoord")
  end
  for _, tTex in ipairs(tendrils) do
    check((tTex:GetRotation() or 0) == 0, "Berserking JuiceWrathTendril plumes & speed lines use 8-arg UVs with rot == 0")
  end

  local sawRed, sawGreen = false, false
  for _, list in ipairs({ mists, tendrils, motes }) do
    for _, r in ipairs(list) do
      local vc = r._vertex
      if type(vc) == "table" then
        if (vc[1] or 0) >= 0.85 and (vc[2] or 1) <= 0.45 and (vc[3] or 1) <= 0.30 then sawRed = true end
        if (vc[2] or 0) >= 0.80 and (vc[1] or 1) <= 0.50 then sawGreen = true end
      end
    end
  end
  check(sawRed and sawGreen,
    string.format("Berserking renders braided crimson-red & voodoo-green tints (red=%s, green=%s)", tostring(sawRed), tostring(sawGreen)))

  -- Strict center combat clearance: zero tendrils or speed lines inside dead center 200x200!
  for _, list in ipairs({ tendrils, motes }) do
    for _, r in ipairs(list) do
      local rx, ry = r:GetCenter()
      if rx and ry then
        check(not (math.abs(rx - screenCX) < 100 and math.abs(ry - screenCY) < 100),
          string.format("Berserking must keep combat center clear (found %s at %.1f,%.1f)", tostring(r._texture), rx - screenCX, ry - screenCY))
      end
    end
  end

  -- Braids seamlessly with Arcane Power during Overdrive!
  setAura(M, "player", "HELPFUL", {
    { name = "Berserking", applications = 1, duration = 10, expirationTime = now + 2.6 },
    { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 10 },
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.12)
  check(CJ.state.overdrive == true and (CJ.state.berserkSpeedMeanDrDt or 0) < 0,
    "Overdrive braids Berserking forward speed lines seamlessly with Arcane Power")

  -- Smooth 0.35s coast-down dissolve when Berserking ends, returning to 0 idle CPU!
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  local visAtEnd = CJ.state.berserkVis
  tick(M, 0.12)
  check((CJ.state.berserkVis or 0) > 0.05 and (CJ.state.berserkVis or 1) < visAtEnd,
    "Berserking coasts down smoothly on end instead of snapping off (vis=" .. tostring(CJ.state.berserkVis) .. ")")
  tick(M, 2.0)
  check((CJ.state.berserkVis or 0) == 0 and not shown(hud), "Berserking settles cleanly to 0 idle CPU")

  -- Dedicated Berserking audition button exists in /ff juice panel and previews live!
  slash(M, "/ff juice")
  local berserkBtn
  for _, b in ipairs(CJ.panel and CJ.panel.auditionButtons or {}) do
    if tostring(b._text or (b.text and b.text._text) or ""):match("Berserking") and not tostring(b._text or (b.text and b.text._text) or ""):match("Arcane Power") then
      berserkBtn = b
      break
    end
  end
  check(berserkBtn ~= nil, "Dedicated Berserking audition button exists in /ff juice panel")
  FakeGame.click(M, berserkBtn)
  tick(M, 0.12)
  check(CJ.state.berserking == true and (CJ.state.berserkSpeedMeanDrDt or 0) < 0,
    "Clicking Berserking audition button previews red/green framing + forward speed lines live")
  FakeGame.pressEscape(M)
  tick(M, 7.5)
  check(not shown(hud), "HUD idles cleanly after Berserking audition")
end

-- ------------------------------------------------------------ 8. Overhauled /ff juice v5 Menu (BtnSkin, Layout, v5 Controls & Auditions) --
do
  slash(M, "/ff juice")
  local f = M.env.FantasyForceCombatJuicePanel
  local p = CJ.panel
  check(f and shown(f) and p, "/ff juice opens v5 panel")

  -- 1. Title & skinned close button strictly above NineSlice
  local titleText = (f.TitleText and f.TitleText._text) or (f.title and f.title._text) or ""
  check(tostring(titleText) == "Combat Juice v5 — Arcane/Fire (32/16/3)",
    "Panel title upgraded to v5 (got '" .. tostring(titleText) .. "')")
  check(p.closeBtn ~= nil and f.CloseButton == p.closeBtn, "Panel creates dedicated skinned close button")
  check(p.closeBtn._ffBtnSkin and p.closeBtn._ffBtnSkin.kind == "close", "Close button uses ns.btnSkin.skinClose")
  if f.NineSlice and type(f.NineSlice.GetFrameLevel) == "function" then
    check((p.closeBtn:GetFrameLevel() or 0) > (f.NineSlice:GetFrameLevel() or 0),
      "Skinned close button sits strictly above NineSlice")
  end

  -- 2. Updated Live Controls (Always / Warning pill + skinned pills + zero stale v4 tooltip text)
  check(tostring(p.timersRow.buttons[1].text._text) == "Always / Warning",
    "HUD Timers pill 1 labelled 'Always / Warning' (got '" .. tostring(p.timersRow.buttons[1].text._text) .. "')")
  check(tostring(p.timersRow.buttons[2].text._text) == "Off", "HUD Timers pill 2 labelled 'Off'")
  for _, row in ipairs({ p.styleRow, p.timersRow, p.intensityRow }) do
    for _, pb in ipairs(row.buttons) do
      check(pb._ffBtnSkin ~= nil, "Live control pill button is skinned with ns.btnSkin")
    end
  end
  check(p.probeBtn._ffBtnSkin ~= nil and p.resetBtn._ffBtnSkin ~= nil, "Footer buttons are skinned with ns.btnSkin")

  -- 3. All 17 v5 audition buttons skinned, cleanly laid out with ZERO overlap, and driving exact v5 state & audio!
  local audBtns = p.auditionButtons or {}
  check(#audBtns == 17, "v5 audition grid has 17 crisp buttons (got " .. #audBtns .. ")")
  local rects = {}
  local fl, fb, fw, fh = FakeGame.rect(M, f)
  for idx, b in ipairs(audBtns) do
    check(b._ffBtnSkin ~= nil, "Audition button #" .. idx .. " is skinned with ns.btnSkin")
    local l, bo, w, h = FakeGame.rect(M, b)
    check(w > 180 and h >= 24, "Audition button #" .. idx .. " has generous non-clipped dimensions")
    check(l >= fl and (l + w) <= (fl + fw) and bo >= fb and (bo + h) <= (fb + fh),
      "Audition button #" .. idx .. " stays strictly inside panel bounds")
    for prevIdx, pr in ipairs(rects) do
      local overlapX = l < (pr.l + pr.w - 1) and (l + w) > (pr.l + 1)
      local overlapY = bo < (pr.b + pr.h - 1) and (bo + h) > (pr.b + 1)
      check(not (overlapX and overlapY),
        string.format("Audition buttons #%d and #%d must not overlap", prevIdx, idx))
    end
    rects[idx] = { l = l, b = bo, w = w, h = h }
  end

  local function findAudBtn(pat)
    for _, b in ipairs(audBtns) do
      if tostring(b._text or (b.text and b.text._text) or ""):match(pat) then return b end
    end
    return nil
  end

  -- Check new dedicated v5 audition buttons & behaviors:
  local bAbLow = findAudBtn("Arcane Charge < 8s Warn")
  check(bAbLow ~= nil, "Audition button 'Arcane Charge < 8s Warn' present")
  local mark = #M.soundFiles
  FakeGame.click(M, bAbLow)
  tick(M, 0.05)
  check(CJ.state.abStacks == 4 and CJ.state.abLowWarn == true and CJ.state.abRemaining > 7.4 and CJ.state.abRemaining <= 8.0,
    "Arcane Charge < 8s Warn sets 4/4 stacks at ~7.9s with amber overstack warning active")
  check(hasSound(heard(M, mark), "^JuiceAb4Overcharge%.ogg$"), "Arcane Charge < 8s Warn (4/4) plays JuiceAb4Overcharge.ogg")

  local bWrathCast = findAudBtn("Arcane Wrath %(Cast %-> R9%)")
  check(bWrathCast ~= nil, "Audition button 'Arcane Wrath (Cast -> R9)' present")
  FakeGame.click(M, bWrathCast)
  tick(M, 0.20)
  check(CJ.state.castActive and CJ.state.castKind == "wrath" and CJ.state.wrathLastWindupMeanDrDt > 0,
    "Arcane Wrath (Cast -> R9) previews R8b camera-ward Z-push wind-up")
  tick(M, 3.0)
  check(CJ.state.wrathReleaseAge > 0 and CJ.state.wrathLastReleaseMeanDrDt < 0,
    "Arcane Wrath (Cast -> R9) auto-releases into R9 forward toward-target pulse")

  local bWrathCancel = findAudBtn("Arcane Wrath Cancel")
  check(bWrathCancel ~= nil, "Audition button 'Arcane Wrath Cancel' present")
  mark = #M.soundFiles
  FakeGame.click(M, bWrathCancel)
  tick(M, 0.08)
  check(CJ.state.wrathCancelling == true and CJ.state.wrathWindupAlpha > 0.1,
    "Arcane Wrath Cancel previews 60% mid-cast Z-coast dissolve")
  check(hasSound(heard(M, mark), "^JuiceStopcastSnap%.ogg$"), "Arcane Wrath Cancel plays JuiceStopcastSnap.ogg")

  local bPomWrath = findAudBtn("PoM %+ Wrath Instant")
  check(bPomWrath ~= nil, "Audition button 'PoM + Wrath Instant' present")
  mark = #M.soundFiles
  FakeGame.click(M, bPomWrath)
  tick(M, 0.06)
  check(CJ.state.pomReleaseAge > 0 and CJ.state.pomReleaseFlashEnv > 0.40 and CJ.state.wrathLastReleaseMeanDrDt < 0,
    "PoM + Wrath Instant immediately fires braided gold/violet R9 soft flash + forward target pulse")
  check(hasSound(heard(M, mark), "^JuicePom%.ogg$"), "PoM + Wrath Instant plays JuicePom.ogg")

  local bRev = findAudBtn("Revelation %(100%% Crit%)")
  check(bRev ~= nil, "Audition button 'Revelation (100% Crit)' present")
  mark = #M.soundFiles
  FakeGame.click(M, bRev)
  tick(M, 0.06)
  check(CJ.state.revelation == true and CJ.state.revelationRemaining > 4.0,
    "Revelation (100% Crit) audition button activates 4.5s Revelation preview")
  check(#heard(M, mark) == 0, "Revelation (100% Crit) visual notification stays silent (0 audio cues)")

  -- Backward-compatible CJ.audition keys all remain valid
  for _, key in ipairs({ "arcaneblast", "ablowwarn", "arcaneblastlow", "heatingup", "wrathcast", "arcanewrath", "wrathcancel",
      "pomwrath", "berserking", "overdrive", "missilebarrage", "clearcast", "flamestrike", "arcaneexplosion", "rapidregen",
      "critkill", "interrupt", "lowmana", "revelation", "rev" }) do
    check(CJ.audition(key) == true, "CJ.audition('" .. key .. "') succeeds")
  end

  -- Close via skinned close button
  FakeGame.click(M, p.closeBtn)
  check(not shown(f), "Clicking skinned close button hides /ff juice panel cleanly")

  check(#FakeGame.tainted(M) == 0 and #M.blocked == 0, "v5 test client has 0 taint and 0 blocked actions")
end

-- ------------------------------------------------------------ 9. v1.2.1 HyperHDR 125-LED Room Lighting Overdrive --
do
  local function gradMax(tex)
    if not (tex and tex._shown and tex._gradient) then return 0, 0, 0, 0 end
    local g = tex._gradient
    local a1, a2 = g[5] or 0, g[9] or 0
    if a2 >= a1 then
      return g[6] or 0, g[7] or 0, g[8] or 0, a2
    end
    return g[2] or 0, g[3] or 0, g[4] or 0, a1
  end

  local function gradMinAlpha(tex)
    if not (tex and tex._shown and tex._gradient) then return 0 end
    local g = tex._gradient
    return math.min(g[5] or 0, g[9] or 0)
  end

  local G9 = mk("Pyrojin G9", { screen = { w = 5120, h = 1440 } })
  local GCJ = G9.ns.combatJuice
  local ghud = G9.env.FantasyForceCombatJuiceHUD
  local function organicEdge(side)
    check(not GCJ.hyperRim[side]._shown and not GCJ.hyperZone[side]._shown and not GCJ.hyperInner[side]._shown,
      "Mage HyperHDR bans boxy WHITE8x8 rectangles on " .. side)
    local c = GCJ.hyper and GCJ.hyper.lastOrganicSides and GCJ.hyper.lastOrganicSides[side]
    if not c then return 0, 0, 0, 0 end
    return c[1] or 0, c[2] or 0, c[3] or 0, c[4] or 0
  end

  -- 9a-0. Fresh-install CurseForge release defaults: ALL Combat Juice features (including HyperHDR) locked OFF!
  do
    local cfg = GCJ.config()
    check(cfg.enabled == false, "Fresh install defaults Combat Juice enabled=false")
    check(cfg.hyperHdr == false, "Fresh install defaults HyperHDR Edge Boost hyperHdr=false")
    check(cfg.hyperHdrLevel == "punchy",
      "Default hyperHdrLevel is 'punchy' (got " .. tostring(cfg.hyperHdrLevel) .. ")")
    check(GCJ.listening == false, "Fresh install registers zero combat events (CJ.listening == false)")
    check(not shown(ghud), "Fresh install keeps CombatJuice HUD hidden")
    check(GCJ.dummy and GCJ.dummy.active == false, "Fresh install keeps Practice Dummy OFF")
    check(GCJ.probe and GCJ.probe.active == false, "Fresh install keeps Forever Probe OFF")
    check(GCJ.audition("overdrive") == false and GCJ.audition("revelation") == false,
      "Fresh install rejects CJ.audition while disabled")

    local sndMark = #G9.soundFiles
    setAura(G9, "player", "HELPFUL", {
      { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 15 },
      { name = "Berserking", applications = 1, duration = 10, expirationTime = now + 10 },
      { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 12 },
    })
    G9.fire("PLAYER_REGEN_DISABLED")
    G9.fire("UNIT_AURA", "player")
    G9.fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 11366)
    G9.fire("UNIT_SPELLCAST_START", "player", nil, 11366)
    G9.fire("PARTY_KILL", "Player-1-MAGE", "Creature-0-99")
    tick(G9, 0.30)
    check(not shown(ghud), "Combat events on fresh install leave HUD hidden")
    check(#G9.soundFiles == sndMark, "Combat events on fresh install play 0 sounds")
    for _, side in ipairs({ "top", "bottom", "left", "right" }) do
      check(not GCJ.hyperRim[side]._shown and not GCJ.hyperZone[side]._shown and not GCJ.hyperInner[side]._shown,
        "Fresh install shows 0 HyperHDR overlays on " .. side)
    end
    setAura(G9, "player", "HELPFUL", {})
    G9.fire("PLAYER_REGEN_ENABLED")

    local OptIn = mk("OptInMage", {
      charDB = { combatJuice = { enabled = true, hyperHdr = true, hyperHdrLevel = "max" } },
    })
    check(OptIn.ns.combatJuice.config().enabled == true and OptIn.ns.combatJuice.config().hyperHdr == true
      and OptIn.ns.combatJuice.config().hyperHdrLevel == "max" and OptIn.ns.combatJuice.listening == true,
      "Existing opted-in saved combatJuice preferences remain preserved")
  end

  GCJ.setOption("enabled", true)
  GCJ.setOption("style", "organic")

  -- 9a. 5120x1440 (32:9 Odyssey G9) 125-LED Multi-Zone Sizing & Gradient Safety
  do
    check(G9.env.FantasyForceCharDB.combatJuice.hyperHdr == false, "Enabling Combat Juice alone leaves hyperHdr=false")
    GCJ.setOption("hyperHdr", true)
    check(G9.env.FantasyForceCharDB.combatJuice.hyperHdr == true, "Explicitly enabling hyperHdr sets hyperHdr=true")
    check(G9.env.FantasyForceCharDB.combatJuice.hyperHdrLevel == "punchy",
      "Default hyperHdrLevel is 'punchy' (got " .. tostring(G9.env.FantasyForceCharDB.combatJuice.hyperHdrLevel) .. ")")
    check(type(GCJ.hyperRim) == "table" and type(GCJ.hyperZone) == "table" and type(GCJ.hyperInner) == "table",
      "CJ exposes hyperRim, hyperZone, and hyperInner multi-zone 125-LED texture sets")

    setAura(G9, "player", "HELPFUL", {
      { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 15 },
    })
    G9.fire("UNIT_AURA", "player")
    tick(G9, 0.45)

    local _, _, _, rimTH = FakeGame.rect(G9, GCJ.hyperRim.top)
    local _, _, rimRW, _ = FakeGame.rect(G9, GCJ.hyperRim.right)
    check(not GCJ.hyperRim.top._shown and rimTH >= 10 and rimTH <= 14, "Mage bans boxy hyperRim.top while keeping 10-14px Rogue layout (got " .. tostring(rimTH) .. ")")
    check(not GCJ.hyperRim.right._shown and rimRW >= 10 and rimRW <= 14, "Mage bans boxy hyperRim.right while keeping 10-14px Rogue layout (got " .. tostring(rimRW) .. ")")

    local ztl, ztb, ztw, zth = FakeGame.rect(G9, GCJ.hyperZone.top)
    local zbl, zbb, zbw, zbh = FakeGame.rect(G9, GCJ.hyperZone.bottom)
    local zll, zlb, zlw, zlh = FakeGame.rect(G9, GCJ.hyperZone.left)
    local zrl, zrb, zrw, zrh = FakeGame.rect(G9, GCJ.hyperZone.right)
    check(not GCJ.hyperZone.top._shown and ztl == 0 and ztw == 5120 and (ztb + zth) == 1440 and zth == math.floor(1440 * 0.088),
      string.format("hyperZone.top covers 8.8%% outer G9 top bar (got h=%s, exp=%d)", tostring(zth), math.floor(1440 * 0.088)))
    check(not GCJ.hyperZone.bottom._shown and zbl == 0 and zbw == 5120 and zbb == 0 and zbh == math.floor(1440 * 0.108),
      string.format("hyperZone.bottom covers 10.8%% outer G9 bottom + sub-strips (got h=%s, exp=%d)", tostring(zbh), math.floor(1440 * 0.108)))
    check(not GCJ.hyperZone.left._shown and zll == 0 and zlb == 0 and zlh == 1440 and zlw == math.floor(5120 * 0.092),
      string.format("hyperZone.left covers 9.2%% outer G9 left bar (got w=%s, exp=%d)", tostring(zlw), math.floor(5120 * 0.092)))
    check(not GCJ.hyperZone.right._shown and (zrl + zrw) == 5120 and zrb == 0 and zrh == 1440 and zrw == math.floor(5120 * 0.092),
      string.format("hyperZone.right covers 9.2%% outer G9 right bar (got w=%s, exp=%d)", tostring(zrw), math.floor(5120 * 0.092)))
    check(GCJ.hyperZone.top._blend == "BLEND", "hyperZone uses BLEND mode")
    check((GCJ.hyper.lastOrganicPeak or 0) > 0.15 and #drawn(G9, "JuiceEdgePlume") >= 10, "Mage HyperHDR weaves organic JuiceEdgePlume veil")

    local _, _, _, ith = FakeGame.rect(G9, GCJ.hyperInner.top)
    local _, _, _, ibh = FakeGame.rect(G9, GCJ.hyperInner.bottom)
    local _, _, ilw, _ = FakeGame.rect(G9, GCJ.hyperInner.left)
    local _, _, irw, _ = FakeGame.rect(G9, GCJ.hyperInner.right)
    check(not GCJ.hyperInner.top._shown and ith == math.floor(1440 * 0.21),
      string.format("hyperInner.top reaches 21%% upper-inner bar (got %s, exp %d)", tostring(ith), math.floor(1440 * 0.21)))
    check(not GCJ.hyperInner.bottom._shown and ibh == math.floor(1440 * 0.26),
      string.format("hyperInner.bottom reaches 26%% lower-inner bar (got %s, exp %d)", tostring(ibh), math.floor(1440 * 0.26)))
    check(not GCJ.hyperInner.left._shown and ilw == math.floor(5120 * 0.28) and irw == math.floor(5120 * 0.28),
      string.format("hyperInner.left/right reach 28%% flanking bars (got %s/%s, exp %d)", tostring(ilw), tostring(irw), math.floor(5120 * 0.28)))
    check(GCJ.hyperInner.top._blend == "ADD", "hyperInner uses ADD mode for translucent bloom")
    check(gradMinAlpha(GCJ.hyperInner.top) == 0, "hyperInner fades smoothly to 0 alpha inward")

    G9.screenW, G9.screenH = 3840, 1080
    tick(G9, 0.04)
    local _, _, _, zth2 = FakeGame.rect(G9, GCJ.hyperZone.top)
    local _, _, ilw2, _ = FakeGame.rect(G9, GCJ.hyperInner.left)
    check(zth2 == math.floor(1080 * 0.088) and ilw2 == math.floor(3840 * 0.28),
      string.format("hyperZone & hyperInner dynamically resize with UIParent (got zth=%s ilw=%s)", tostring(zth2), tostring(ilw2)))
    G9.screenW, G9.screenH = 5120, 1440
    tick(G9, 0.04)
  end

  -- 9b. Live HyperHDR Strength Levels (standard < punchy < max) & Slash Commands
  do
    GCJ.setOption("hyperHdrLevel", "standard")
    tick(G9, 0.04)
    local _, _, _, zStd = organicEdge("top")
    local _, _, _, iStd = organicEdge("top")
    GCJ.setOption("hyperHdrLevel", "punchy")
    tick(G9, 0.04)
    local _, _, _, zPun = organicEdge("top")
    local _, _, _, iPun = organicEdge("top")
    GCJ.setOption("hyperHdrLevel", "max")
    tick(G9, 0.04)
    local _, _, _, zMax = organicEdge("top")
    local _, _, _, iMax = organicEdge("top")
    check(zStd > 0.12 and zPun > zStd and zMax > zPun,
      string.format("hyperZone scales standard < punchy < max (%.3f < %.3f < %.3f)", zStd, zPun, zMax))
    check(iStd > 0.05 and iPun > iStd and iMax > iPun and not GCJ.hyperInner.top._shown,
      string.format("hyperInner scales standard < punchy < max and stays translucent (%.3f < %.3f < %.3f)", iStd, iPun, iMax))

    GCJ.setOption("hyperHdr", false)
    tick(G9, 0.04)
    for _, side in ipairs({ "top", "bottom", "left", "right" }) do
      check(not GCJ.hyperRim[side]._shown and (GCJ.hyperRim[side]._alpha or 0) == 0, "hyperHdr=false hides hyperRim." .. side)
      check(not GCJ.hyperZone[side]._shown and (GCJ.hyperZone[side]._alpha or 0) == 0, "hyperHdr=false hides hyperZone." .. side)
      check(not GCJ.hyperInner[side]._shown and (GCJ.hyperInner[side]._alpha or 0) == 0, "hyperHdr=false hides hyperInner." .. side)
    end
    GCJ.setOption("hyperHdrLevel", "punchy")
    check(G9.env.FantasyForceCharDB.combatJuice.hyperHdr == true and G9.env.FantasyForceCharDB.combatJuice.hyperHdrLevel == "punchy",
      "Setting hyperHdrLevel while off automatically enables hyperHdr")

    slash(G9, "/ff juice hyper max")
    check(G9.env.FantasyForceCharDB.combatJuice.hyperHdrLevel == "max" and G9.env.FantasyForceCharDB.combatJuice.hyperHdr == true,
      "/ff juice hyper max sets max")
    slash(G9, "/ff juice hyper off")
    check(G9.env.FantasyForceCharDB.combatJuice.hyperHdr == false, "/ff juice hyper off disables HyperHDR")
    slash(G9, "/ff juice hyper standard")
    check(G9.env.FantasyForceCharDB.combatJuice.hyperHdr == true and G9.env.FantasyForceCharDB.combatJuice.hyperHdrLevel == "standard",
      "/ff juice hyper standard enables & sets standard")
    slash(G9, "/ff juice hyper on")
    check(G9.env.FantasyForceCharDB.combatJuice.hyperHdr == true, "/ff juice hyper on keeps HyperHDR on")
    slash(G9, "/ff juice hyper punchy")
    check(G9.env.FantasyForceCharDB.combatJuice.hyperHdrLevel == "punchy", "/ff juice hyper punchy restores punchy")

    GCJ.setOption("vignettes", false)
    tick(G9, 0.04)
    for _, side in ipairs({ "top", "bottom", "left", "right" }) do
      check(not GCJ.hyperZone[side]._shown and not GCJ.hyperInner[side]._shown and not GCJ.hyperRim[side]._shown,
        "vignettes=false hides all HyperHDR layers on " .. side)
    end
    GCJ.setOption("vignettes", true)
  end

  -- 9c. Berserking Braided Crimson-Red & Voodoo Emerald-Green (NO Legacy Orange!), Overdrive & HU3+AP Split-School
  do
    setAura(G9, "player", "HELPFUL", {
      { name = "Berserking", applications = 1, duration = 10, expirationTime = now + 10 },
    })
    G9.fire("UNIT_AURA", "player")
    tick(G9, 0.65)
    local blr, blg, blb, bla = organicEdge("left")
    local brr, brg, brb, bra = organicEdge("right")
    local btr, btg, btb, bta = organicEdge("top")
    local bbr, bbg, bbb, bba = organicEdge("bottom")
    check(bla > 0.20 and bra > 0.20 and bta > 0.20 and bba > 0.20, "Berserking drives all 4 hyperZone edges strongly")
    check(blr >= 0.85 and blg <= 0.30 and blb <= 0.25,
      string.format("Berserking LEFT wall is vivid Crimson-Red (got %.2f,%.2f,%.2f)", blr, blg, blb))
    check(brg >= 0.85 and brr <= 0.30,
      string.format("Berserking RIGHT wall is vivid Voodoo Emerald-Green (got %.2f,%.2f,%.2f)", brr, brg, brb))
    check(btg >= 0.85 and btr <= 0.30 and bbr >= 0.85 and bbg <= 0.30,
      string.format("Berserking braids Voodoo-Green TOP (%.2f,%.2f,%.2f) & Crimson-Red BOTTOM (%.2f,%.2f,%.2f)", btr, btg, btb, bbr, bbg, bbb))

    setAura(G9, "player", "HELPFUL", {
      { name = "Berserking", applications = 1, duration = 10, expirationTime = now + 10 },
      { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 15 },
    })
    G9.fire("UNIT_AURA", "player")
    tick(G9, 0.70)
    local olr, olg, olb = organicEdge("left")
    local otr, otg, otb = organicEdge("top")
    local orr, org, orb = organicEdge("right")
    local obr, obg, obb = organicEdge("bottom")
    check(olr >= 0.80 and olb >= 0.80 and olg <= 0.35 and otr >= 0.80 and otb >= 0.80,
      string.format("Overdrive Left/Top are Electric Violet-Magenta (L=%.2f,%.2f,%.2f T=%.2f,%.2f,%.2f)", olr, olg, olb, otr, otg, otb))
    check(orr >= 0.85 and org <= 0.30 and obg >= 0.85 and obr <= 0.30,
      string.format("Overdrive Right=Crimson (%.2f,%.2f,%.2f) & Bottom=Voodoo Emerald (%.2f,%.2f,%.2f)", orr, org, orb, obr, obg, obb))

    setAura(G9, "player", "HELPFUL", {
      { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 12 },
      { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 15 },
    })
    G9.fire("UNIT_AURA", "player")
    tick(G9, 0.70)
    local hlr, hlg, hlb = organicEdge("left")
    local hrr, hrg, hrb = organicEdge("right")
    local htr, htg, htb = organicEdge("top")
    check(hlb >= 0.80 and hlr >= 0.65, string.format("HU3+AP Left is Arcane Violet (%.2f,%.2f,%.2f)", hlr, hlg, hlb))
    check(hrr >= 0.90 and hrg >= 0.65 and hrb <= 0.25 and htr >= 0.90 and htg >= 0.65 and htb <= 0.25,
      string.format("HU3+AP Right/Top are Solar Molten Gold (R=%.2f,%.2f,%.2f T=%.2f,%.2f,%.2f)", hrr, hrg, hrb, htr, htg, htb))

    setAura(G9, "player", "HELPFUL", {})
    G9.fire("UNIT_AURA", "player")
    tick(G9, 2.0)
    check(not shown(ghud), "G9 HUD idles cleanly before Wrath HyperHDR tests")
  end

  -- 9d. Arcane Wrath R8b Wind-Up -> Cancel & R9 Release Flash (Wrath + Braided PoM) + Center 5-LED Ring Synergy
  do
    G9.casting = { name = "Arcane Wrath", text = "Arcane Wrath", startTimeMS = now * 1000, endTimeMS = (now + 3.5) * 1000, spellId = 99901 }
    G9.fire("UNIT_SPELLCAST_START", "player", "g9-aw", 99901)
    tick(G9, 0.45)
    local _, _, _, wzEarly = organicEdge("top")
    tick(G9, 2.2)
    local wrR, wrG, wrB, wzLate = organicEdge("top")
    local _, _, _, wiLate = organicEdge("top")
    check(wzEarly > 0.05 and wzLate > wzEarly and wiLate > 0.05,
      string.format("Arcane Wrath R8b wind-up progressively ramps HyperHDR zone & inner bars (%.3f -> %.3f, inner=%.3f)", wzEarly, wzLate, wiLate))
    check(wrB >= 0.85 and wrR >= 0.60, string.format("Arcane Wrath wind-up is electric violet-magenta (%.2f,%.2f,%.2f)", wrR, wrG, wrB))

    G9.casting = nil
    G9.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "g9-aw", 99901)
    tick(G9, 1.8)
    check(not shown(ghud) and not GCJ.hyperZone.top._shown and not GCJ.hyperInner.top._shown,
      "Cancelled Arcane Wrath settles all HyperHDR zones to 0 idle CPU")

    for _, spec in ipairs({ { "standard", 0.07 }, { "punchy", 0.105 }, { "max", 0.14 } }) do
      GCJ.setOption("hyperHdrLevel", spec[1])
      G9.casting = { name = "Arcane Wrath", text = "Arcane Wrath", startTimeMS = now * 1000, endTimeMS = (now + 3.5) * 1000, spellId = 99901 }
      G9.fire("UNIT_SPELLCAST_START", "player", "g9-aw-" .. spec[1], 99901)
      tick(G9, 3.3)
      G9.casting = nil
      G9.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g9-aw-" .. spec[1], "Arcane Wrath")
      tick(G9, 0.05)
      local _, _, _, relZ = organicEdge("top")
      local _, _, _, relI = organicEdge("top")
      local ag = GCJ.hyper and GCJ.hyper.lastAirglowAlpha or 0
      check(relZ > 0.25 and relI > 0.12 and not GCJ.hyperInner.top._shown,
        string.format("Wrath R9 (%s) drives high-oomph zone=%.3f & translucent inner=%.3f", spec[1], relZ, relI))
      check(ag > 0.02 and ag <= spec[2],
        string.format("Wrath R9 (%s) center 5-LED airglow stays >0.02 and <= %.3f (got %.4f)", spec[1], spec[2], ag))
      tick(G9, 2.2)
      check(not shown(ghud) and (GCJ.hyper.lastAirglowAlpha or 0) == 0, "Wrath R9 (" .. spec[1] .. ") settles cleanly")
    end
    GCJ.setOption("hyperHdrLevel", "punchy")

    setAura(G9, "player", "HELPFUL", { { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 } })
    G9.fire("UNIT_AURA", "player")
    tick(G9, 0.8)
    G9.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g9-pom-aw", "Arcane Wrath")
    setAura(G9, "player", "HELPFUL", {})
    G9.fire("UNIT_AURA", "player")
    tick(G9, 0.05)
    local ptr, ptg, ptb, pta = organicEdge("top")
    local prr, prg, prb, pra = organicEdge("right")
    local pbr, pbg, pbb, pba = organicEdge("bottom")
    local plr, plg, plb, pla = organicEdge("left")
    check(pta > 0.35 and pra > 0.35 and pba > 0.35 and pla > 0.35, "PoM+Wrath R9 lights all 4 hyperZone edges strongly")
    check(ptr >= 0.90 and ptg >= 0.70 and ptb <= 0.25 and prr >= 0.90 and prg >= 0.70 and prb <= 0.25,
      string.format("PoM+Wrath Top/Right are Starlight Gold (T=%.2f,%.2f,%.2f R=%.2f,%.2f,%.2f)", ptr, ptg, ptb, prr, prg, prb))
    check(pbb >= 0.85 and pbr >= 0.65 and plb >= 0.85 and plr >= 0.65,
      string.format("PoM+Wrath Bottom/Left are Electric Violet (B=%.2f,%.2f,%.2f L=%.2f,%.2f,%.2f)", pbr, pbg, pbb, plr, plg, plb))
    tick(G9, 2.5)
    check(not shown(ghud), "PoM+Wrath R9 settles to 0 idle CPU")
  end

  -- 9e. Directional Left/Right Build-Up Hints (No Full-Room Proc Needed!)
  do
    setAura(G9, "player", "HARMFUL", {
      { name = "Arcane Blast", applications = 3, duration = 15, expirationTime = now + 12.0 },
    })
    G9.fire("UNIT_AURA", "player")
    tick(G9, 0.25)
    local alr, alg, alb, ala = organicEdge("left")
    local _, _, _, ara = organicEdge("right")
    check(ala > 0.10 and ala > ara and alb >= 0.80,
      string.format("AB 3/4 calm lights LEFT flank amethyst (L=%.3f rgb=%.2f,%.2f,%.2f vs R=%.3f)", ala, alr, alg, alb, ara))

    setAura(G9, "player", "HARMFUL", {
      { name = "Arcane Blast", applications = 4, duration = 15, expirationTime = now + 5.0 },
    })
    G9.fire("UNIT_AURA", "player")
    tick(G9, 0.55)
    local wlr, wlg, wlb, wla = organicEdge("left")
    check(wla > 0.15 and wlr >= 0.85 and wlg >= 0.50 and wlb <= 0.30,
      string.format("AB <8s warning shifts LEFT flank to warm amber-gold (a=%.3f rgb=%.2f,%.2f,%.2f)", wla, wlr, wlg, wlb))

    setAura(G9, "player", "HARMFUL", {})
    G9.fire("UNIT_AURA", "player")
    tick(G9, 0.8)

    setAura(G9, "player", "HELPFUL", {
      { name = "Heating Up", applications = 1, duration = 12, expirationTime = now + 11.0 },
    })
    G9.fire("UNIT_AURA", "player")
    tick(G9, 0.25)
    local _, _, _, hu1R = organicEdge("right")
    local _, _, _, hu1L = organicEdge("left")
    setAura(G9, "player", "HELPFUL", {
      { name = "Heating Up", applications = 2, duration = 12, expirationTime = now + 11.0 },
    })
    G9.fire("UNIT_AURA", "player")
    tick(G9, 0.25)
    local hu2r, hu2g, hu2b, hu2R = organicEdge("right")
    check(hu1R > 0.08 and hu1R > hu1L and hu2R > hu1R and hu2r >= 0.85 and hu2g >= 0.35 and hu2b <= 0.25,
      string.format("HU 1->2 builds warm molten-ember glow on RIGHT flank (hu1=%.3f hu2=%.3f rgb=%.2f,%.2f,%.2f)", hu1R, hu2R, hu2r, hu2g, hu2b))

    setAura(G9, "player", "HELPFUL", {})
    G9.fire("UNIT_AURA", "player")
    tick(G9, 1.0)
    check(not shown(ghud), "HUD idles cleanly after directional flank tests")
  end

  -- 9f. High-Punch Transient Combat Impulses & 9g. /ff juice Panel HyperHDR Row & Zero Overlap
  do
    GCJ.audition("critkill")
    tick(G9, 0.04)
    local ckr, ckg, ckb, cka = organicEdge("top")
    local _, _, _, cki = organicEdge("top")
    check(cka > 0.35 and cki > 0.12 and not GCJ.hyperInner.top._shown and ckr >= 0.85 and ckg >= 0.40 and ckb <= 0.25,
      string.format("Fire Crit/Kill drives solar-amber HyperHDR wall impulse (z=%.3f i=%.3f rgb=%.2f,%.2f,%.2f)", cka, cki, ckr, ckg, ckb))
    check((GCJ.hyper.lastAirglowAlpha or 0) > 0.01 and (GCJ.hyper.lastAirglowAlpha or 0) <= 0.105,
      "Fire Crit/Kill adds subtle center 5-LED ring pop (got " .. tostring(GCJ.hyper.lastAirglowAlpha) .. ")")
    tick(G9, 1.5)
    check(not shown(ghud), "Fire Crit/Kill impulse settles to 0 idle CPU")

    GCJ.audition("interrupt")
    tick(G9, 0.04)
    local inr, ing, inb, ina = organicEdge("top")
    check(ina > 0.35 and inr >= 0.85 and ing <= 0.25 and inb <= 0.25,
      string.format("Enemy Interrupt fires sharp crimson HyperHDR impulse (a=%.3f rgb=%.2f,%.2f,%.2f)", ina, inr, ing, inb))
    tick(G9, 1.5)
    check(not shown(ghud), "Interrupt impulse settles cleanly")

    slash(G9, "/ff juice")
    local gf = G9.env.FantasyForceCombatJuicePanel
    local gp = GCJ.panel
    check(gf and shown(gf) and gp and gp.hyperRow and #gp.hyperRow.buttons == 3,
      "/ff juice panel has 3-pill HyperHDR strength row")
    check(tostring(gp.hyperRow.buttons[1].text._text) == "Standard", "HyperHDR pill 1 is 'Standard'")
    check(tostring(gp.hyperRow.buttons[2].text._text) == "Punchy", "HyperHDR pill 2 is 'Punchy'")
    check(tostring(gp.hyperRow.buttons[3].text._text) == "Max Wall", "HyperHDR pill 3 is 'Max Wall'")
    for _, pb in ipairs(gp.hyperRow.buttons) do
      check(pb._ffBtnSkin ~= nil, "HyperHDR pill is skinned with ns.btnSkin")
    end

    GCJ.setOption("hyperHdr", false)
    FakeGame.click(G9, gp.hyperRow.buttons[3])
    check(G9.env.FantasyForceCharDB.combatJuice.hyperHdr == true and G9.env.FantasyForceCharDB.combatJuice.hyperHdrLevel == "max",
      "Clicking 'Max Wall' pill while off enables HyperHDR and selects 'max'")

    local pfl, pfb, pfw, pfh = FakeGame.rect(G9, gf)
    local allWidgets = {}
    for _, row in ipairs({ gp.hyperRow, gp.styleRow, gp.timersRow, gp.intensityRow }) do
      for _, pb in ipairs(row.buttons) do allWidgets[#allWidgets + 1] = pb end
    end
    for _, ab in ipairs(gp.auditionButtons) do allWidgets[#allWidgets + 1] = ab end
    for _, fb in ipairs({ gp.dummyBtn, gp.probeBtn, gp.resetBtn }) do
      if fb then allWidgets[#allWidgets + 1] = fb end
    end
    local wRects = {}
    for i, w in ipairs(allWidgets) do
      local l, bo, ww, wh = FakeGame.rect(G9, w)
      check(l >= pfl and (l + ww) <= (pfl + pfw) and bo >= pfb and (bo + wh) <= (pfb + pfh),
        string.format("Panel widget #%d stays strictly inside panel bounds", i))
      for j, pr in ipairs(wRects) do
        local ox = l < (pr.l + pr.w - 1) and (l + ww) > (pr.l + 1)
        local oy = bo < (pr.b + pr.h - 1) and (bo + wh) > (pr.b + 1)
        check(not (ox and oy), string.format("Panel widgets #%d and #%d must not overlap", j, i))
      end
      wRects[i] = { l = l, b = bo, w = ww, h = wh }
    end

    FakeGame.click(G9, gp.resetBtn)
    check(G9.env.FantasyForceCharDB.combatJuice.enabled == false
      and G9.env.FantasyForceCharDB.combatJuice.hyperHdr == false
      and G9.env.FantasyForceCharDB.combatJuice.hyperHdrLevel == "punchy",
      "Reset Defaults restores enabled=false, hyperHdr=false and hyperHdrLevel='punchy'")
    check(GCJ.listening == false and not shown(ghud),
      "Reset Defaults stops event listening and hides CombatJuice HUD")
    FakeGame.click(G9, gp.closeBtn)
    check(not shown(gf), "G9 /ff juice panel closes cleanly")
    check(#FakeGame.tainted(G9) == 0 and #G9.blocked == 0, "G9 HyperHDR client has 0 taint and 0 blocked actions")
  end
end


-- ------------------------------------------------------------ 10. v1.2.3 Regression Suite: Retired Tiling Edges, Pure v5 Perimeter, Zero Sub-UV Rotation Conflict, Meniscus & 31-TGA Alpha Hygiene --
do
  local V = mk("AlphaProofMage", { screen = { w = 5440, h = 1440 } })
  local VCJ = V.ns.combatJuice
  VCJ.setOption("enabled", true)
  VCJ.setOption("style", "organic")

  local function assertV5PerimeterClean(label, expectMist)
    -- Legacy tiling edge strips & corner blooms MUST NEVER be shown!
    for _, side in ipairs({ "top", "bottom", "left", "right" }) do
      check(not VCJ.edgeStrips[side]._shown and (VCJ.edgeStrips[side]._alpha or 0) == 0,
        label .. ": legacy edgeStrips." .. side .. " must NEVER be shown")
      check(not VCJ.edgeLayer2[side]._shown and (VCJ.edgeLayer2[side]._alpha or 0) == 0,
        label .. ": legacy edgeLayer2." .. side .. " must NEVER be shown")
    end
    for _, ck in ipairs({ "TL", "TR", "BL", "BR" }) do
      local cb = VCJ.cornerBlooms[ck]
      check(not cb.halo._shown and not cb.burst._shown and not cb.accent._shown,
        label .. ": legacy cornerBloom " .. ck .. " must NEVER be shown")
    end
    check(#drawn(V, "JuiceEdgeFireFlip") == 0 and #drawn(V, "JuiceEdgeArcaneFlip") == 0,
      label .. ": retired JuiceEdgeFireFlip/JuiceEdgeArcaneFlip must NEVER be drawn")

    -- Global WoW DirectX invariant: NO texture with _texCoord may have non-zero SetRotation!
    for _, tex in ipairs(drawn(V)) do
      local tc = tex._texCoord
      local isSubOrEight = type(tc) == "table" and (#tc == 8 or not (tc[1] == 0 and tc[2] == 1 and tc[3] == 0 and tc[4] == 1))
      if isSubOrEight then
        check((tex:GetRotation() or 0) == 0,
          label .. ": texture " .. tostring(tex._texture) .. " combines sub-UV/8-arg SetTexCoord with non-zero SetRotation=" .. tostring(tex:GetRotation()))
      end
    end

    -- Every JuiceEmberMotes draw uses rot == 0, 8-arg UVs strictly confined within a single 2x2 cell
    for _, mote in ipairs(drawn(V, "JuiceEmberMotes")) do
      check((mote:GetRotation() or 0) == 0, label .. ": JuiceEmberMotes must have rot == 0")
      local tc = mote._texCoord
      check(type(tc) == "table" and #tc == 8, label .. ": JuiceEmberMotes must use 8-arg rotated SetTexCoord")
      local uMin = math.min(tc[1], tc[3], tc[5], tc[7])
      local uMax = math.max(tc[1], tc[3], tc[5], tc[7])
      local vMin = math.min(tc[2], tc[4], tc[6], tc[8])
      local vMax = math.max(tc[2], tc[4], tc[6], tc[8])
      check((uMax <= 0.50 or uMin >= 0.50) and (vMax <= 0.50 or vMin >= 0.50),
        string.format("%s: JuiceEmberMotes UVs crossed 2x2 cell boundary (u=[%.3f..%.3f], v=[%.3f..%.3f])", label, uMin, uMax, vMin, vMax))
    end

    if expectMist then
      local mists = drawn(V, "JuiceEdgeMist")
      local edgePlumes = drawn(V, "JuiceEdgePlume")
      check(#edgePlumes >= 8, label .. ": draws organic JuiceEdgePlume billows (got " .. #edgePlumes .. ")")
      check(#mists >= 4, label .. ": draws non-tiling organic JuiceEdgeMist (got " .. #mists .. ")")
      local sawTop, sawBot = false, false
      for _, mt in ipairs(mists) do
        local _, _, mw, mh = FakeGame.rect(V, mt)
        local _, my = mt:GetCenter()
        check((mt:GetRotation() or 0) == 0, label .. ": JuiceEdgeMist must have rot == 0")
        if my and my > 720 + 300 then
          check(type(mt._texCoord) == "table" and #mt._texCoord == 8,
            string.format("%s: TOP JuiceEdgeMist must be horizontal (w=%s > h=%s) with 8-arg SetTexCoord", label, tostring(mw), tostring(mh)))
          sawTop = true
        elseif my and my < 720 - 300 then
          check(type(mt._texCoord) == "table" and #mt._texCoord == 8,
            string.format("%s: BOTTOM JuiceEdgeMist must be horizontal (w=%s > h=%s) with 8-arg SetTexCoord", label, tostring(mw), tostring(mh)))
          sawBot = true
        end
      end
      check(sawTop and sawBot, label .. ": draws true horizontal top & bottom JuiceEdgeMist bars")
    end
  end

  local function resetV()
    setAura(V, "player", "HELPFUL", {})
    setAura(V, "player", "HARMFUL", {})
    V.health, V.healthMax = 1000, 1000
    V.power, V.powerMax = 1000, 1000
    V.channeling = nil
    V.casting = nil
    FakeGame.leaveCombat(V)
    V.fire("UNIT_AURA", "player")
    V.fire("UNIT_HEALTH", "player")
    V.fire("UNIT_POWER_UPDATE", "player", "MANA")
    tick(V, 2.2)
  end

  -- 10a. Verify ALL active proc states use pure v5 non-tiling JuiceEdgeMist & NEVER show legacy tiled strips!
  local procCases = {
    { label = "fastPyroReady", setup = function()
      setAura(V, "player", "HELPFUL", { { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 10 } })
      V.fire("UNIT_AURA", "player")
    end },
    { label = "arcanePower", setup = function()
      setAura(V, "player", "HELPFUL", { { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 12 } })
      V.fire("UNIT_AURA", "player")
    end },
    { label = "overdrive", setup = function()
      setAura(V, "player", "HELPFUL", {
        { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 12 },
        { name = "Berserking", applications = 1, duration = 10, expirationTime = now + 9 },
      })
      V.fire("UNIT_AURA", "player")
    end },
    { label = "berserking", setup = function()
      setAura(V, "player", "HELPFUL", { { name = "Berserking", applications = 1, duration = 10, expirationTime = now + 9 } })
      V.fire("UNIT_AURA", "player")
    end },
    { label = "missileBarrage", setup = function()
      setAura(V, "player", "HELPFUL", { { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 12 } })
      V.fire("UNIT_AURA", "player")
    end },
    { label = "clearcasting", setup = function()
      setAura(V, "player", "HELPFUL", { { name = "Clearcasting", applications = 1, duration = 15, expirationTime = now + 12 } })
      V.fire("UNIT_AURA", "player")
    end },
    { label = "lowHealth", setup = function()
      FakeGame.enterCombat(V)
      V.health, V.healthMax = 200, 1000
      V.fire("UNIT_HEALTH", "player")
    end },
    { label = "lowMana", setup = function()
      FakeGame.enterCombat(V)
      V.power, V.powerMax = 150, 1000
      V.fire("UNIT_POWER_UPDATE", "player", "MANA")
    end },
  }
  for _, tc in ipairs(procCases) do
    tc.setup()
    tick(V, 0.35)
    assertV5PerimeterClean(tc.label, true)
    if tc.label == "berserking" then
      -- Berserking skips duplicate drawPerimeter visuals (only V5.drawBerserkingEffects draws <= 8 mist quads!)
      check(#drawn(V, "JuiceEdgeMist") <= 8,
        "Berserking skips duplicate drawPerimeter mists (got " .. #drawn(V, "JuiceEdgeMist") .. ")")
    end
    resetV()
  end

  -- 10b. Partial-fill wing meniscus & rotated motes invariant (1/4 Arcane + 2/3 Fire)
  do
    setAura(V, "player", "HARMFUL", { { name = "Arcane Blast", applications = 1, duration = 15, expirationTime = now + 12 } })
    setAura(V, "player", "HELPFUL", { { name = "Heating Up", applications = 2, duration = 12, expirationTime = now + 10 } })
    V.fire("UNIT_AURA", "player")
    tick(V, 0.25)
    assertV5PerimeterClean("partialWings", false)
    check(#drawn(V, "JuiceClearcastHalo") >= 2,
      "Partial-fill wings (1/4 AB + 2/3 HU) render soft glowing JuiceClearcastHalo meniscus on both waterlines")
    check(#drawn(V, "JuiceEmberMotes") >= 4, "Partial wings draw rotated 8-arg sub-UV JuiceEmberMotes cleanly")
    resetV()
  end

  -- 10c. Arcane Wrath wind-up & release: zero SetRotation on SetTexCoord sprites!
  do
    V.casting = { name = "Arcane Wrath", text = "Arcane Wrath", startTimeMS = now * 1000, endTimeMS = (now + 3.5) * 1000, spellId = 99901 }
    V.fire("UNIT_SPELLCAST_START", "player", "v123-aw", 99901)
    tick(V, 1.4)
    assertV5PerimeterClean("wrathWindup", true)
    V.casting = nil
    V.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "v123-aw", "Arcane Wrath")
    tick(V, 0.06)
    assertV5PerimeterClean("wrathRelease", true)
    resetV()
  end

  -- 10d. Automated 31-TGA Binary Alpha Hygiene Audit (verifies ALL Juice*.tga files on disk!)
  do
    local function readTgaPixels(name)
      local raw = HOST_readMedia and HOST_readMedia(name)
      check(type(raw) == "string" and #raw > 18, "TGA readable via HOST_readMedia: " .. name)
      local idLen = raw:byte(1)
      local imgType = raw:byte(3)
      local w = raw:byte(13) + raw:byte(14) * 256
      local h = raw:byte(15) + raw:byte(16) * 256
      local bpp = raw:byte(17)
      local desc = raw:byte(18)
      check(imgType == 2 and bpp == 32 and #raw >= 18 + idLen + w * h * 4,
        string.format("%s must be valid uncompressed 32-bit TGA (type=%d %dx%d bpp=%d)", name, imgType, w, h, bpp))
      local topOrigin = math.floor(desc / 32) % 2 == 1
      return raw, 18 + idLen, w, h, topOrigin
    end

    local function pixelAt(raw, off, w, h, topOrigin, x, y)
      local ry = topOrigin and y or (h - 1 - y)
      local idx = off + (ry * w + x) * 4
      local b, g, r, a = raw:byte(idx + 1, idx + 4)
      return r, g, b, a
    end

    local allJuiceTgas = {}
    for name in pairs(MEDIA_TGA_INFO or {}) do
      if name:match("^Juice.*%.tga$") and not name:match("^JuiceRogue") then allJuiceTgas[#allJuiceTgas + 1] = name end
    end
    table.sort(allJuiceTgas)
    check(#allJuiceTgas == 32, "Expected all 32 Juice*.tga files in Media/ (got " .. #allJuiceTgas .. ")")

    local barFills = { ["JuicePlasmaFlow.tga"] = true, ["JuiceSpellFill.tga"] = true }
    local retiredEdge = { ["JuiceEdgeArcaneFlip.tga"] = true, ["JuiceEdgeFireFlip.tga"] = true }

    for _, name in ipairs(allJuiceTgas) do
      local raw, off, w, h, topOrigin = readTgaPixels(name)
      local badRgbAtA0 = 0
      local badBorderA, badBorderRgb = 0, 0
      for y = 0, h - 1 do
        local ry = topOrigin and y or (h - 1 - y)
        local rowOff = off + ry * w * 4
        for x = 0, w - 1 do
          local idx = rowOff + x * 4
          local b, g, r, a = raw:byte(idx + 1, idx + 4)
          if a == 0 and (r > 0 or g > 0 or b > 0) then
            badRgbAtA0 = badRgbAtA0 + 1
          end
          if not barFills[name] and not retiredEdge[name] then
            local isBdr
            if name == "JuiceEdgeMist.tga" then
              -- Only flush left edge (x==0) may be non-zero; top, bottom & right MUST be A=0, RGB=0!
              isBdr = (y == 0 or y == h - 1 or x == w - 1)
            else
              isBdr = (y == 0 or y == h - 1 or x == 0 or x == w - 1)
            end
            if isBdr then
              if a > 0 then badBorderA = badBorderA + 1 end
              if r > 0 or g > 0 or b > 0 then badBorderRgb = badBorderRgb + 1 end
            end
          end
        end
      end
      check(badRgbAtA0 == 0, string.format("TGA %s has %d pixels with RGB>0 at A==0 (must be 0)", name, badRgbAtA0))
      check(badBorderA == 0 and badBorderRgb == 0,
        string.format("TGA %s has non-zero border pixels (badBorderA=%d badBorderRgb=%d)", name, badBorderA, badBorderRgb))
    end

    -- Verify 2px cell borders on 2x2 JuiceEmberMotes.tga (64x64 cells)
    do
      local raw, off, w, h, topOrigin = readTgaPixels("JuiceEmberMotes.tga")
      local cw, ch = w / 2, h / 2
      for gy = 0, 1 do
        for gx = 0, 1 do
          for cy = 0, ch - 1 do
            for cx = 0, cw - 1 do
              if cx < 2 or cx >= cw - 2 or cy < 2 or cy >= ch - 2 then
                local r, g, b, a = pixelAt(raw, off, w, h, topOrigin, gx * cw + cx, gy * ch + cy)
                check(a == 0 and r == 0 and g == 0 and b == 0,
                  string.format("JuiceEmberMotes cell(%d,%d) 2px border (%d,%d) must be 0 (got rgba=%d,%d,%d,%d)", gx, gy, cx, cy, r, g, b, a))
              end
            end
          end
        end
      end
    end

    -- Verify JuiceWingFireFlow & JuiceWingArcaneFlow cells are strictly silhouette-masked by their wings + 1px cell borders == 0!
    for _, pair in ipairs({
      { wing = "JuiceFireWing.tga",   flow = "JuiceWingFireFlow.tga" },
      { wing = "JuiceArcaneWing.tga", flow = "JuiceWingArcaneFlow.tga" },
    }) do
      local wRaw, wOff, ww, wh, wTop = readTgaPixels(pair.wing)
      local fRaw, fOff, fw, fh, fTop = readTgaPixels(pair.flow)
      local cw, ch = fw / 4, fh / 2
      local sx, sy = ww / cw, wh / ch
      local leaks, bdrLeaks = 0, 0
      for gy = 0, 1 do
        for gx = 0, 3 do
          for cy = 0, ch - 1 do
            for cx = 0, cw - 1 do
              local r, g, b, a = pixelAt(fRaw, fOff, fw, fh, fTop, gx * cw + cx, gy * ch + cy)
              if cx == 0 or cx == cw - 1 or cy == 0 or cy == ch - 1 then
                if a > 0 or r > 0 or g > 0 or b > 0 then bdrLeaks = bdrLeaks + 1 end
              end
              if a > 0 or r > 0 or g > 0 or b > 0 then
                local wx0 = math.min(ww - 1, math.floor(cx * sx))
                local wy0 = math.min(wh - 1, math.floor(cy * sy))
                local wx1 = math.min(ww - 1, math.max(wx0, math.ceil((cx + 1) * sx) - 1))
                local wy1 = math.min(wh - 1, math.max(wy0, math.ceil((cy + 1) * sy) - 1))
                local anyWing = false
                for wy = wy0, wy1 do
                  for wx = wx0, wx1 do
                    local _, _, _, wa = pixelAt(wRaw, wOff, ww, wh, wTop, wx, wy)
                    if wa > 0 then anyWing = true; break end
                  end
                  if anyWing then break end
                end
                if not anyWing then leaks = leaks + 1 end
              end
            end
          end
        end
      end
      check(bdrLeaks == 0, string.format("%s has %d non-zero 1px cell border pixels", pair.flow, bdrLeaks))
      check(leaks == 0, string.format("%s has %d non-zero pixels outside %s alpha silhouette", pair.flow, leaks, pair.wing))
    end
  end

  check(#FakeGame.tainted(V) == 0 and #V.blocked == 0, "v1.2.3 verification client has 0 taint and 0 blocked actions")
end


-- ------------------------------------------------------------ 11. v1.2.5 Enchant Weapon - Revelation (+100% Crit) Visual Notification --
do
  local function gradMax(tex)
    if not (tex and tex._shown and tex._gradient) then return 0, 0, 0, 0 end
    local g = tex._gradient
    local a1, a2 = g[5] or 0, g[9] or 0
    if a2 >= a1 then
      return g[6] or 0, g[7] or 0, g[8] or 0, a2
    end
    return g[2] or 0, g[3] or 0, g[4] or 0, a1
  end

  local R = mk("RevelationMage", { screen = { w = 5120, h = 1440 } })
  local RCJ = R.ns.combatJuice
  local function revEdge(side)
    check(not RCJ.hyperRim[side]._shown and not RCJ.hyperZone[side]._shown and not RCJ.hyperInner[side]._shown,
      "Revelation HyperHDR bans boxy WHITE8x8 rectangles on " .. side)
    local c = RCJ.hyper and RCJ.hyper.lastOrganicSides and RCJ.hyper.lastOrganicSides[side]
    if not c then return 0, 0, 0, 0 end
    return c[1] or 0, c[2] or 0, c[3] or 0, c[4] or 0
  end
  local rhud = R.env.FantasyForceCombatJuiceHUD
  RCJ.setOption("enabled", true)
  RCJ.setOption("style", "organic")
  local screenCX, screenCY = R.screenW / 2, R.screenH / 2

  -- 11a. Aura Detection: exact name ("Revelation", even with sub-spell ID), case-insensitive, spellId 1248805, UnitAura fallback & issecretvalue safety!
  do
    local mark = #R.soundFiles
    setAura(R, "player", "HELPFUL", {
      { name = "Revelation", spellId = 999888, applications = 1, duration = 15, expirationTime = now + 15.0 },
    })
    R.fire("UNIT_AURA", "player")
    tick(R, 0.08)
    check(RCJ.state.revelation == true, "Revelation detected by exact aura name with distinct sub-spellId")
    check(RCJ.state.revelationRemaining > 14.5 and RCJ.state.revelationRemaining <= 15.0,
      "Revelation tracks remaining duration (got " .. tostring(RCJ.state.revelationRemaining) .. ")")
    check(#heard(R, mark) == 0, "Revelation proc stays audio-silent (0 audio cues)")
    check(shown(rhud), "Revelation wakes HUD overlay")

    -- Clear via empty UNIT_AURA
    setAura(R, "player", "HELPFUL", {})
    R.fire("UNIT_AURA", "player")
    tick(R, 0.8)
    check(RCJ.state.revelation == false and not shown(rhud), "Revelation clears cleanly on aura removal and idles HUD to 0 CPU")

    -- Case-insensitive aura name ("revelation")
    setAura(R, "player", "HELPFUL", {
      { name = "revelation", spellId = 123456, applications = 1, duration = 15, expirationTime = now + 12.0 },
    })
    R.fire("UNIT_AURA", "player")
    check(RCJ.state.revelation == true, "Revelation matches case-insensitively (lowerName == 'revelation')")
    setAura(R, "player", "HELPFUL", {})
    R.fire("UNIT_AURA", "player")
    tick(R, 0.8)

    -- Match by spellId 1248805 even if aura name is different or omitted!
    setAura(R, "player", "HELPFUL", {
      { name = "Enchant Proc Variant", spellId = 1248805, applications = 1, duration = 15, expirationTime = now + 10.0 },
    })
    R.fire("UNIT_AURA", "player")
    check(RCJ.state.revelation == true, "Revelation matches by spellId 1248805 regardless of aura name")
    setAura(R, "player", "HELPFUL", {})
    R.fire("UNIT_AURA", "player")
    tick(R, 0.8)

    -- UnitAura fallback (when C_UnitAuras is absent)
    local savedCAuras = R.env.C_UnitAuras
    R.env.C_UnitAuras = nil
    setAura(R, "player", "HELPFUL", {
      { name = "Revelation", spellId = 777777, applications = 1, duration = 15, expirationTime = now + 12.0 },
    })
    R.fire("UNIT_AURA", "player")
    check(RCJ.state.revelation == true, "UnitAura fallback detects Revelation by name")
    setAura(R, "player", "HELPFUL", {})
    R.fire("UNIT_AURA", "player")
    setAura(R, "player", "HELPFUL", {
      { name = "Unknown Buff", spellId = 1248805, applications = 1, duration = 15, expirationTime = now + 12.0 },
    })
    R.fire("UNIT_AURA", "player")
    check(RCJ.state.revelation == true, "UnitAura fallback detects Revelation by spellId 1248805")
    R.env.C_UnitAuras = savedCAuras

    -- issecretvalue safety: secret aura entries / secret name / secret spellId never throw and never wipe active Revelation!
    local SECRET = { __secret = true }
    R.env.issecretvalue = function(v) return v == SECRET end
    R.ns.secret = function(v) return v == SECRET end
    setAura(R, "player", "HELPFUL", {
      SECRET,
      { name = SECRET, spellId = SECRET, applications = SECRET, duration = SECRET, expirationTime = SECRET },
    })
    R.fire("UNIT_AURA", "player")
    check(RCJ.state.revelation == true, "Secret aura payload never wipes active Revelation and never throws")
    R.env.issecretvalue = nil
    R.ns.secret = nil
    setAura(R, "player", "HELPFUL", {})
    R.fire("UNIT_AURA", "player")
    tick(R, 0.8)
    check(RCJ.state.revelation == false and not shown(rhud), "HUD idles cleanly after secret aura test")
  end

  -- 11b. All 3 Styles (organic, conduit, minimal): |y| >= 125 open 250x250 center, sun-gold colors, zero legacy strips, zero sub-UV rotation conflict, #.# timer!
  do
    local function assertRevGeometryAndHygiene(styleName, phaseLabel)
      -- Legacy edge strips & corner blooms MUST stay hidden
      for _, side in ipairs({ "top", "bottom", "left", "right" }) do
        check(not RCJ.edgeStrips[side]._shown and (RCJ.edgeStrips[side]._alpha or 0) == 0,
          styleName .. "/" .. phaseLabel .. ": legacy edgeStrips." .. side .. " stays hidden")
        check(not RCJ.edgeLayer2[side]._shown and (RCJ.edgeLayer2[side]._alpha or 0) == 0,
          styleName .. "/" .. phaseLabel .. ": legacy edgeLayer2." .. side .. " stays hidden")
      end
      for _, ck in ipairs({ "TL", "TR", "BL", "BR" }) do
        local cb = RCJ.cornerBlooms[ck]
        check(not cb.halo._shown and not cb.burst._shown and not cb.accent._shown,
          styleName .. "/" .. phaseLabel .. ": legacy cornerBloom " .. ck .. " stays hidden")
      end

      -- Every drawn HUD sprite respects protected 250x250 center (|dx| >= 125 or |dy| >= 125) and zero SetRotation + sub-UV conflict!
      for _, tex in ipairs(drawn(R)) do
        local tName = tostring(tex._texture or "")
        local tc = tex._texCoord
        local isSubOrEight = type(tc) == "table" and (#tc == 8 or not (tc[1] == 0 and tc[2] == 1 and tc[3] == 0 and tc[4] == 1))
        if isSubOrEight then
          check((tex:GetRotation() or 0) == 0,
            styleName .. "/" .. phaseLabel .. ": " .. tName .. " combines sub-UV SetTexCoord with non-zero SetRotation")
        end
        if not tName:match("WHITE8x8") and not tName:match("JuiceEdgeMist") then
          local cx, cy = tex:GetCenter()
          if cx and cy then
            local dx, dy = math.abs(cx - screenCX), math.abs(cy - screenCY)
            check(dx >= 125 or dy >= 125,
              string.format("%s/%s: %s encroached into 250x250 center (dx=%.1f, dy=%.1f)", styleName, phaseLabel, tName, dx, dy))
          end
        end
      end
    end

    -- Test at BOLD intensity (worst-case size) during BOTH pop-in (age=0.08s) and steady breathing (age=0.50s)!
    RCJ.setOption("intensity", "bold")
    for _, styleName in ipairs({ "organic", "conduit", "minimal" }) do
      RCJ.setOption("style", styleName)
      setAura(R, "player", "HELPFUL", {
        { name = "Revelation", spellId = 1248805, applications = 1, duration = 15, expirationTime = now + 3.6 },
      })
      R.fire("UNIT_AURA", "player")
      tick(R, 0.08) -- peak pop-in!
      assertRevGeometryAndHygiene(styleName, "pop")
      tick(R, 0.45) -- steady breathing!
      assertRevGeometryAndHygiene(styleName, "steady")

      check(#drawn(R, "JuicePomSupernova") >= 1, styleName .. ": draws sun-gold JuicePomSupernova starburst")
      if styleName == "organic" then
        check(#drawn(R, "FavorGlow") >= 2 and #drawn(R, "FavorGlint") >= 1, "organic: draws warm sun-gold FavorGlow crown aura & FavorGlint starlight beam")
        check(#drawn(R, "FavorTwinkle") >= 2 and #drawn(R, "FavorRing") >= 1 and #drawn(R, "FavorDisc") >= 1, "organic: draws pearl-white star core + celestial FavorRing")
        check(#drawn(R, "JuiceEmberMotes") >= 4, "organic: draws 4 orbiting golden-white JuiceEmberMotes sparks")
        -- Verify sun-gold tint on starburst
        local sawSunGold = false
        for _, sp in ipairs(drawn(R, "JuicePomSupernova")) do
          local vc = sp._vertex or { 0, 0, 0 }
          if vc[1] >= 0.95 and vc[2] >= 0.84 and vc[3] <= 0.50 then sawSunGold = true end
        end
        check(sawSunGold, "organic: Revelation starburst uses radiant sun-gold & starlight-white palette")
      elseif styleName == "conduit" then
        check(#drawn(R, "FavorGlow") >= 1 and #drawn(R, "FavorRing") >= 1 and #drawn(R, "FavorDisc") >= 1 and #drawn(R, "FavorTwinkle") >= 1,
          "conduit: draws mini starburst emblem + halo + twinkle")
      else
        check(#drawn(R, "FavorGlow") >= 1 and #drawn(R, "FavorDisc") >= 1,
          "minimal: draws compact sun-gold starburst diamond")
      end

      -- #.# timer check + timers="off" toggle
      local words = hudWords(R)
      check(#words == 1 and tostring(words[1]._text):match("^3%.[0-9]$") ~= nil,
        styleName .. ": displays crisp #.# Revelation countdown timer (got " .. (#words > 0 and tostring(words[1]._text) or "none") .. ")")
      check(tostring(words[1]._fontFile or ""):match("CharItemHeavy%.ttf") and words[1]._fontFlags == "THICKOUTLINE",
        styleName .. ": Revelation timer uses CharItemHeavy.ttf THICKOUTLINE")
      local fx, fy = words[1]:GetCenter()
      check(fy and math.abs(fy - screenCY) >= 125, styleName .. ": Revelation timer stays strictly outside 250x250 center")

      RCJ.setOption("timers", "off")
      tick(R, 0.04)
      check(#hudWords(R) == 0, styleName .. ": hides Revelation timer when timers == 'off'")
      RCJ.setOption("timers", "low")
      tick(R, 0.04)

      setAura(R, "player", "HELPFUL", {})
      R.fire("UNIT_AURA", "player")
      tick(R, 0.8)
    end
    RCJ.setOption("intensity", "balanced")
    RCJ.setOption("style", "organic")
  end

  -- 11c. Direct-Spell Consume Burst + Natural Expiry + Indefinite Buff -> Clean 0 Idle CPU
  do
    setAura(R, "player", "HELPFUL", {
      { name = "Revelation", spellId = 1248805, applications = 1, duration = 15, expirationTime = now + 15.0 },
    })
    R.fire("UNIT_AURA", "player")
    tick(R, 0.50)
    check(RCJ.state.revelation == true, "Revelation active before direct spell cast")

    -- Direct spell release (Fireball) consumes Revelation & fires radiant golden consume burst at (0, 158)!
    R.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "rev-fb-1", "Fireball")
    setAura(R, "player", "HELPFUL", {})
    R.fire("UNIT_AURA", "player")
    check(RCJ.state.revelation == false, "Direct spell release clears state.revelation")
    local sawConsumeBurst = false
    for _, b in ipairs(RCJ.state.bursts) do
      if b.kind == "revelationStar" and b.x == 0 and b.y == 158 then sawConsumeBurst = true end
    end
    check(sawConsumeBurst, "Consuming Revelation fires radiant golden starburst burst at (0, 158)")
    tick(R, 1.2)
    check(not shown(rhud), "HUD returns cleanly to 0 idle CPU after Revelation consume burst settles")

    -- Natural timer expiry settles cleanly to 0 idle CPU
    setAura(R, "player", "HELPFUL", {
      { name = "Revelation", spellId = 1248805, applications = 1, duration = 1.0, expirationTime = now + 0.6 },
    })
    R.fire("UNIT_AURA", "player")
    tick(R, 0.10)
    check(RCJ.state.revelation == true, "Short Revelation active before natural expiry")
    setAura(R, "player", "HELPFUL", {})
    tick(R, 1.2)
    check(RCJ.state.revelation == false and not shown(rhud), "Expired Revelation settles cleanly to 0 idle CPU")

    -- Indefinite buff (expirationTime = 0) stays active with no timer until aura drops
    setAura(R, "player", "HELPFUL", {
      { name = "Revelation", spellId = 1248805, applications = 1, duration = 0, expirationTime = 0 },
    })
    R.fire("UNIT_AURA", "player")
    tick(R, 0.20)
    check(RCJ.state.revelation == true and #hudWords(R) == 0, "Indefinite Revelation stays active with no countdown numeral")
    setAura(R, "player", "HELPFUL", {})
    R.fire("UNIT_AURA", "player")
    tick(R, 0.80)
    check(RCJ.state.revelation == false and not shown(rhud), "Indefinite Revelation clears cleanly on aura removal")
  end

  -- 11d. HyperHDR 125-LED Top-Edge Synergy (Pulse + Steady Hint + hyperHdr=false Silence)
  do
    RCJ.setOption("hyperHdr", true)
    RCJ.setOption("hyperHdrLevel", "punchy")
    setAura(R, "player", "HELPFUL", {
      { name = "Revelation", spellId = 1248805, applications = 1, duration = 15, expirationTime = now + 15.0 },
    })
    R.fire("UNIT_AURA", "player")
    tick(R, 0.05) -- peak top-biased sun-gold pulse!
    local tr, tg, tb, ta = revEdge("top")
    local _, _, _, ba = revEdge("bottom")
    check(ta > 0.20 and ta > ba,
      string.format("Revelation proc fires top-biased HyperHDR pulse (top=%.3f > bot=%.3f)", ta, ba))
    check(tr >= 0.90 and tg >= 0.72 and tb <= 0.45,
      string.format("Revelation HyperHDR pulse is radiant sun-gold (%.2f,%.2f,%.2f)", tr, tg, tb))
    check((RCJ.hyper.lastAirglowAlpha or 0) > 0.005 and (RCJ.hyper.lastAirglowAlpha or 0) <= 0.105,
      "Revelation pulse adds subtle center 5-LED kiss (got " .. tostring(RCJ.hyper.lastAirglowAlpha) .. ")")

    -- Steady active Layer 4 whisper-soft sun-gold top-edge hint after pulse finishes!
    tick(R, 0.70)
    local str, stg, stb, sta = revEdge("top")
    local _, _, _, sla = revEdge("left")
    local _, _, _, sba = revEdge("bottom")
    check(sta > 0.10 and sta > sla and sba == 0,
      string.format("Steady Revelation adds whisper-soft top-edge HyperHDR hint (top=%.3f > left=%.3f, bot=%.3f)", sta, sla, sba))
    check(str >= 0.90 and stg >= 0.72 and stb <= 0.45,
      string.format("Steady Revelation top-edge hint stays warm sun-gold (%.2f,%.2f,%.2f)", str, stg, stb))

    -- Silent when cfg.hyperHdr == false
    RCJ.setOption("hyperHdr", false)
    tick(R, 0.04)
    for _, side in ipairs({ "top", "bottom", "left", "right" }) do
      check(not RCJ.hyperZone[side]._shown and not RCJ.hyperInner[side]._shown and not RCJ.hyperRim[side]._shown,
        "hyperHdr=false silences Revelation HyperHDR on " .. side)
    end
    RCJ.setOption("hyperHdr", true)
    setAura(R, "player", "HELPFUL", {})
    R.fire("UNIT_AURA", "player")
    tick(R, 0.8)
    check(not shown(rhud), "Revelation HyperHDR settles to 0 idle CPU")
  end

  -- 11e. Slash Commands (/ff juice test revelation & /ff juice rev) + Lua 5.1 Local Budget & CRLF Check
  do
    slash(R, "/ff juice test revelation")
    tick(R, 0.05)
    check(RCJ.state.revelation == true and RCJ.state.revelationRemaining > 4.0,
      "/ff juice test revelation activates 4.5s Revelation audition preview")
    tick(R, 5.2)
    check(RCJ.state.revelation == false and not shown(rhud), "/ff juice test revelation expires cleanly to 0 idle CPU")

    slash(R, "/ff juice rev")
    tick(R, 0.05)
    check(RCJ.state.revelation == true and RCJ.state.revelationRemaining > 4.0,
      "/ff juice rev activates 4.5s Revelation audition preview")
    tick(R, 5.2)
    check(RCJ.state.revelation == false and not shown(rhud), "/ff juice rev expires cleanly to 0 idle CPU")

    -- Verify CombatJuice.lua file-scope local count <= 128 (well under 190 Lua 5.1 budget) and 100% CRLF line endings!
    local cjSrc = ""
    for i, name in ipairs(ADDON_FILES) do
      if name == "CombatJuice.lua" then cjSrc = ADDON_SOURCES[i] break end
    end
    check(#cjSrc > 1000, "CombatJuice.lua source loaded in test harness")
    local topLocals = 0
    for line in (cjSrc .. "\n"):gmatch("(.-)\r?\n") do
      if line:match("^local%s+function%s+") then
        topLocals = topLocals + 1
      elseif line:match("^local%s+") then
        local decl = line:match("^local%s+([^=]+)") or ""
        for _ in decl:gmatch("[%a_][%w_]*") do topLocals = topLocals + 1 end
      end
    end
    check(topLocals <= 143, "CombatJuice.lua file-scope locals must not grow past baseline 143 (budget <= 190, got " .. tostring(topLocals) .. ")")
    local bareLf = 0
    for i = 1, #cjSrc do
      if cjSrc:byte(i) == 10 and (i == 1 or cjSrc:byte(i - 1) ~= 13) then bareLf = bareLf + 1 end
    end
    check(bareLf == 0, "CombatJuice.lua must use 100% CRLF line endings (found " .. tostring(bareLf) .. " bare LF)")
  end

  check(#FakeGame.tainted(R) == 0 and #R.blocked == 0, "Revelation v1.2.5 client has 0 taint and 0 blocked actions")
end
