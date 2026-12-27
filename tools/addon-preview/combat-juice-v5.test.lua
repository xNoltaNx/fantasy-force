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
    { "JuiceArcaneWing.tga",      128, 256 },
    { "JuiceCastbarFrame.tga",    512, 128 },
    { "JuiceClearcastHalo.tga",   256, 128 },
    { "JuiceClearcastPrism.tga",  128, 128 },
    { "JuiceDormantRing.tga",     128, 128 },
    { "JuiceEdgeMist.tga",        128,  64 },
    { "JuiceEmberMotes.tga",      128, 128 },
    { "JuiceFireCore.tga",        128, 128 },
    { "JuiceFireFlipbook.tga",    512, 512 },
    { "JuiceFireIgniteBurst.tga", 128, 128 },
    { "JuiceFireWing.tga",        128, 256 },
    { "JuiceMbSigil.tga",         256, 256 },
    { "JuiceMbWisps.tga",         512, 128 },
    { "JuiceSpellFill.tga",       256,  64 },
    { "JuiceWingArcaneFlow.tga",  256, 256 },
    { "JuiceWingFireFlow.tga",    256, 256 },
    -- 3 active R5 TGAs
    { "JuiceWrathTendril.tga",    512, 128 },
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
  check(#tendrils >= 8, "Berserking draws flowing side/perimeter JuiceWrathTendril.tga plumes (got " .. #tendrils .. ")")
  check(#motes >= 10, "Berserking draws JuiceEmberMotes.tga forward speed lines (got " .. #motes .. ")")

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

  -- 3. All 16 v5 audition buttons skinned, cleanly laid out with ZERO overlap, and driving exact v5 state & audio!
  local audBtns = p.auditionButtons or {}
  check(#audBtns == 16, "v5 audition grid has 16 crisp 2x8 buttons (got " .. #audBtns .. ")")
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

  -- Backward-compatible CJ.audition keys all remain valid
  for _, key in ipairs({ "arcaneblast", "ablowwarn", "arcaneblastlow", "heatingup", "wrathcast", "arcanewrath", "wrathcancel",
      "pomwrath", "berserking", "overdrive", "missilebarrage", "clearcast", "flamestrike", "arcaneexplosion", "rapidregen",
      "critkill", "interrupt", "lowmana" }) do
    check(CJ.audition(key) == true, "CJ.audition('" .. key .. "') succeeds")
  end

  -- Close via skinned close button
  FakeGame.click(M, p.closeBtn)
  check(not shown(f), "Clicking skinned close button hides /ff juice panel cleanly")

  check(#FakeGame.tainted(M) == 0 and #M.blocked == 0, "v5 test client has 0 taint and 0 blocked actions")
end
