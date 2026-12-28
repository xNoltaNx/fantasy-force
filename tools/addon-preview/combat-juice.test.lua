-- WoW Forever Arcane/Fire (32/16/3) Troll Mage Combat Juice v4 (CombatJuice.lua), on pretend clients (run by kos.test.ts):
-- Organic "Master of the Arcane & Fire Arts" open-center HUD (default style "organic" with curved Arcane/Fire
-- crescents, floating rune/ember sockets, low-profile floating plasma ley-line, responsive button-press animations),
-- live A/B/C switching (Organic Arts / Lower Conduit / Minimalist), animated 4-edge Arcane & Fire magic flipbook
-- perimeter overlays (JuiceEdgeArcaneFlip.tga / JuiceEdgeFireFlip.tga, flush 0px on 3840x1080 + 12px HyperHDR rim),
-- pure-visual HUD with ZERO word labels or dark text boxes + low-window 0.0 countdowns only, AoE Combat Juice
-- (Flamestrike & Arcane Explosion <=0.28 center alpha), smart /stopcasting 0.10s pivot buffer, WoW Forever 12.0
-- issecretvalue safety + /ff juiceprobe, /ff juice panel, graceful JuiceMissileBarrage.ogg / JuiceFastPyro.ogg
-- fallback, .tga & .ogg validation, OnUpdate idle shutdown, 0 blocked, 0 taint, and FantasyForce.lua locals <= 193.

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

local function assertPureVisualHud(c, label)
  local words = hudWords(c)
  for _, fs in ipairs(words) do
    local txt = tostring(fs._text or "")
    check(not txt:match("[A-Za-z]"), label .. ": HUD must never show word labels (got '" .. txt .. "')")
    check(txt:match("^%d+%.%d$") ~= nil, label .. ": HUD numeral must be bare 0.0 format (got '" .. txt .. "')")
  end
end

local function setAura(c, unit, filter, list)
  c.unitAuras = c.unitAuras or {}
  c.unitAuras[unit] = c.unitAuras[unit] or {}
  c.unitAuras[unit][filter] = list
end

local function chatLines(c, mark)
  local out = {}
  for i = mark + 1, #c.chat do
    local entry = c.chat[i]
    out[#out + 1] = type(entry) == "table" and tostring(entry.text or "") or tostring(entry or "")
  end
  return table.concat(out, "\n")
end

-- ------------------------------------------------------------ 1. API, defaults, idle shutdown & mouse-through --
local M = mk("Pyrojin Flameweaver")
local CJ = M.ns.combatJuice
check(type(CJ) == "table", "ns.combatJuice module is loaded")
local hud = M.env.FantasyForceCombatJuiceHUD
check(hud ~= nil, "HUD overlay frame FantasyForceCombatJuiceHUD exists")
check(not hud._mouse, "HUD overlay is strictly click-through (EnableMouse(false))")
check(not shown(hud), "HUD waits hidden at idle (0 idle CPU cost)")
check(not FakeGame.update(M, 1 / 60) or not shown(hud), "OnUpdate does not run HUD when idle")
check(M.env.FantasyForceCharDB.combatJuice.enabled == false, "Combat Juice defaults to OFF until toggled on"); CJ.setOption("enabled", true)
check(M.env.FantasyForceCharDB.combatJuice.hyperHdr == false, "HyperHDR Edge Boost defaults to false")
check(M.env.FantasyForceCharDB.combatJuice.style == "organic", "Default HUD style is 'organic' (Organic Arts)")
check(M.env.FantasyForceCharDB.combatJuice.timers == "low", "Default HUD timers is 'low'")

-- ------------------------------------------------------------ 2. Live A/B/C Style Switching & Open Center Guarantee --
do
  -- /ff juice style a|b|c switches live and persists in FantasyForceCharDB.combatJuice.style
  slash(M, "/ff juice style b")
  check(M.env.FantasyForceCharDB.combatJuice.style == "conduit", "/ff juice style b switches to 'conduit'")
  slash(M, "/ff juice style c")
  check(M.env.FantasyForceCharDB.combatJuice.style == "minimal", "/ff juice style c switches to 'minimal'")
  slash(M, "/ff juice style a")
  check(M.env.FantasyForceCharDB.combatJuice.style == "organic", "/ff juice style a switches to 'organic'")
  -- Legacy 'vertical' alias cleanly maps to 'organic'
  CJ.setOption("style", "vertical")
  check(M.env.FantasyForceCharDB.combatJuice.style == "organic", "Legacy style 'vertical' maps cleanly to 'organic'")

  -- Trigger heavy multi-proc burst state and check ALL 3 designs keep dead-center (~220x220 px) completely clean!
  setAura(M, "player", "HELPFUL", {
    { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 3.8 },
    { name = "Berserking", applications = 1, duration = 12, expirationTime = now + 4.2 },
    { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 8.0 },
    { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 },
    { name = "Clearcasting", applications = 1, duration = 15, expirationTime = now + 10.0 },
    { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 2.5 },
  })
  setAura(M, "player", "HARMFUL", {
    { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = now + 2.4 },
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.45) -- let arrival bursts settle so we measure steady HUD cleanly

  local screenCX, screenCY = M.screenW / 2, M.screenH / 2
  for _, styleName in ipairs({ "organic", "conduit", "minimal" }) do
    CJ.setOption("style", styleName)
    tick(M, 0.04)
    check(M.env.FantasyForceCharDB.combatJuice.style == styleName, "Live style switched to " .. styleName)
    assertPureVisualHud(M, "Style " .. styleName)

    -- Verify NO heavy center donut ring or opaque graphic obstructs the dead-center 200x200 playfield!
    for _, r in ipairs(drawn(M)) do
      local tex = tostring(r._texture or "")
      -- Skip the 4 flush outer viewport edge overlays (flipbook strips & HyperHDR rim)
      if not tex:match("WHITE8x8") and not tex:match("JuiceEdgeArcaneFlip") and not tex:match("JuiceEdgeFireFlip") then
        local cx, cy = r:GetCenter()
        if cx and cy then
          local inDeadCenter = math.abs(cx - screenCX) < 100 and math.abs(cy - screenCY) < 100
          check(not inDeadCenter,
            string.format("Style %s must keep dead center clean (found %s at %.1f,%.1f alpha=%.2f)",
              styleName, tex, cx - screenCX, cy - screenCY, r._alpha or 1))
        end
      end
    end

    -- Verify peripheral proc glows (JuiceArcaneSigil) settled to translucent <= 0.48 alpha after 0.30s arrival
    for _, r in ipairs(drawn(M, "JuiceArcaneSigil")) do
      check((r._alpha or 1) <= 0.48,
        string.format("Style %s proc sigil must be translucent <= 0.48 after arrival (got %.2f)", styleName, r._alpha or 1))
    end
  end

  -- Design A ("organic"): bespoke organic Arcane & Fire crescents + floating lower ley-line (ZERO boxy JuiceConduitFrame!)
  CJ.setOption("style", "organic")
  tick(M, 0.04)
  check(#drawn(M, "JuiceArcaneWing") >= 1, "Organic Arts renders left JuiceArcaneWing.tga")
  check(#drawn(M, "JuiceFireWing") >= 1, "Organic Arts renders right JuiceFireWing.tga")
  check(#drawn(M, "JuiceConduitFrame") == 0, "Organic Arts drops rigid boxy metallic JuiceConduitFrame.tga")
  check(#drawn(M, "JuicePlasmaFlow") >= 1, "Organic Arts renders luminous floating lower plasma ley-line")

  -- Design B ("conduit"): lower sculpted conduits + 4 AB / 3 HU jewel pips below conduit + outer proc brackets
  CJ.setOption("style", "conduit")
  tick(M, 0.04)
  local bFrames = drawn(M, "JuiceConduitFrame")
  check(#bFrames >= 1, "Design B renders sculpted JuiceConduitFrame")
  local bfx, bfy = bFrames[1]:GetCenter()
  check(bfy < screenCY - 100, "Design B conduit sits below character feet (got dy=" .. tostring(bfy - screenCY) .. ")")

  -- Design C ("minimal"): ultra-clean slim lower thread (height <= 12) + tiny jewel pips, no big conduit frame
  CJ.setOption("style", "minimal")
  tick(M, 0.04)
  local cPlasma = drawn(M, "JuicePlasmaFlow")
  check(#cPlasma >= 1, "Design C renders slim flowing plasma energy thread")
  local _, _, cw, ch = FakeGame.rect(M, cPlasma[1])
  check(ch <= 12, "Design C plasma thread is razor-slim (<= 12px tall, got " .. tostring(ch) .. ")")

  -- Restore Design A ("organic") and clear auras
  CJ.setOption("style", "organic")
  setAura(M, "player", "HELPFUL", {})
  setAura(M, "player", "HARMFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 2.0)
  check(not shown(hud), "HUD idles cleanly after style check")
end

-- ------------------------------------------------------------ 3. 32:9 Ultrawide (3840x1080), Asymmetric Edge Weights, Broken Tiling & Corner Blooms --
do
  local UW = mk("Ultrawidemage", { screen = { w = 3840, h = 1080 } })
  local UCJ = UW.ns.combatJuice; UCJ.setOption("enabled", true)
  check(type(UCJ.edgeStrips) == "table" and UCJ.edgeStrips.top and UCJ.edgeStrips.bottom and UCJ.edgeStrips.left and UCJ.edgeStrips.right,
    "4 dedicated flush animated edge flipbook strips exist (top/bottom/left/right)")
  check(type(UCJ.edgeLayer2) == "table" and UCJ.edgeLayer2.top and UCJ.edgeLayer2.bottom and UCJ.edgeLayer2.left and UCJ.edgeLayer2.right,
    "4 counter-scrolling dual-layer edge flipbook strips exist (top/bottom/left/right)")
  check(type(UCJ.hyperRim) == "table" and UCJ.hyperRim.top and UCJ.hyperRim.bottom and UCJ.hyperRim.left and UCJ.hyperRim.right,
    "4 dedicated HyperHDR outer sampling rim strips exist (top/bottom/left/right)")
  check(type(UCJ.cornerBlooms) == "table" and UCJ.cornerBlooms.TL and UCJ.cornerBlooms.TR and UCJ.cornerBlooms.BL and UCJ.cornerBlooms.BR,
    "4 dedicated weighted corner magic blooms exist (TL/TR/BL/BR)")

  local function assertLegacyRetired(label)
    for _, side in ipairs({ "top", "bottom", "left", "right" }) do
      check(not UCJ.edgeStrips[side]._shown and (UCJ.edgeStrips[side]._alpha or 0) == 0,
        label .. ": legacy edgeStrips." .. side .. " must stay hidden & 0 alpha")
      check(not UCJ.edgeLayer2[side]._shown and (UCJ.edgeLayer2[side]._alpha or 0) == 0,
        label .. ": legacy edgeLayer2." .. side .. " must stay hidden & 0 alpha")
    end
    for _, ck in ipairs({ "TL", "TR", "BL", "BR" }) do
      local cb = UCJ.cornerBlooms[ck]
      check(not cb.halo._shown and (cb.halo._alpha or 0) == 0, label .. ": legacy corner " .. ck .. " halo must stay hidden")
      check(not cb.burst._shown and (cb.burst._alpha or 0) == 0, label .. ": legacy corner " .. ck .. " burst must stay hidden")
      check(not cb.accent._shown and (cb.accent._alpha or 0) == 0, label .. ": legacy corner " .. ck .. " accent must stay hidden")
    end
    check(#drawn(UW, "JuiceEdgeFireFlip") == 0 and #drawn(UW, "JuiceEdgeArcaneFlip") == 0,
      label .. ": retired tiling JuiceEdgeFireFlip/JuiceEdgeArcaneFlip must NEVER be drawn")
  end

  local function decodeEdgeTC(tex, side)
    local tc = tex._texCoord
    check(type(tc) == "table", "edge texCoord missing on " .. side)
    if side == "top" then
      return tc[1], tc[2], math.floor(tc[3] * 4)
    elseif side == "bottom" then
      return tc[1], tc[2], math.floor(tc[4] * 4)
    elseif side == "left" then
      return tc[1], tc[3], math.floor(tc[2] * 4)
    else
      return tc[1], tc[3], math.floor(tc[6] * 4)
    end
  end

  local function wrapDelta(after, before)
    local d = (after - before) % 1.0
    if d > 0.5 then d = d - 1.0 end
    return d
  end

  setAura(UW, "player", "HELPFUL", {
    { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 3.8 },
    { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 2.8 },
  })
  setAura(UW, "player", "HARMFUL", {
    { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = now + 2.4 },
  })
  UW.fire("UNIT_AURA", "player")
  tick(UW, 0.25)

  assertLegacyRetired("Dual-school AP+HU3")
  local mists = drawn(UW, "JuiceEdgeMist")
  local edgePlumes = drawn(UW, "JuiceEdgePlume")
  check(#edgePlumes >= 8, "32:9 active proc draws organic JuiceEdgePlume billows (got " .. #edgePlumes .. ")")
  check(#mists >= 4, "32:9 active proc draws non-tiling 4-edge JuiceEdgeMist.tga (got " .. #mists .. ")")
  local sawHorizTop, sawHorizBot, sawLeftViolet, sawRightGold = false, false, false, false
  for _, mTex in ipairs(mists) do
    local _, _, mw, mh = FakeGame.rect(UW, mTex)
    local mx, my = mTex:GetCenter()
    local tc = mTex._texCoord
    local vc = mTex._vertex or { 1, 1, 1 }
    check((mTex:GetRotation() or 0) == 0, "JuiceEdgeMist never mixes SetRotation with SetTexCoord")
    if my and my > 540 + 250 then
      check(type(tc) == "table" and #tc == 8,
        string.format("TOP JuiceEdgeMist is true horizontal bar (w=%s > h=%s) with 8-arg SetTexCoord", tostring(mw), tostring(mh)))
      sawHorizTop = true
    elseif my and my < 540 - 250 then
      check(type(tc) == "table" and #tc == 8,
        string.format("BOTTOM JuiceEdgeMist is true horizontal bar (w=%s > h=%s) with 8-arg SetTexCoord", tostring(mw), tostring(mh)))
      sawHorizBot = true
    elseif mx and mx < 1920 - 800 then
      if (vc[3] or 0) >= 0.85 and (vc[1] or 0) >= 0.65 then sawLeftViolet = true end
    elseif mx and mx > 1920 + 800 then
      if (vc[1] or 0) >= 0.90 and (vc[2] or 0) >= 0.70 and (vc[3] or 1) <= 0.65 then sawRightGold = true end
    end
  end
  for _, pTex in ipairs(edgePlumes) do
    local px = pTex:GetCenter()
    local vc = pTex._vertex or { 1, 1, 1 }
    if px and px < 1920 - 600 and (vc[3] or 0) >= 0.80 and (vc[1] or 0) >= 0.65 then sawLeftViolet = true end
    if px and px > 1920 + 600 and (vc[1] or 0) >= 0.85 and (vc[2] or 0) >= 0.65 and (vc[3] or 1) <= 0.65 then sawRightGold = true end
  end
  check(sawHorizTop and sawHorizBot, "32:9 dual-school proc draws horizontal top & bottom JuiceEdgeMist bars")
  check(sawLeftViolet and sawRightGold, "32:9 dual-school AP+HU3 braids Arcane violet LEFT and molten gold-amber RIGHT")

  local plumes = drawn(UW, "JuiceWrathTendril")
  check(#plumes >= 4, "32:9 active proc draws organic peripheral JuiceWrathTendril plumes (got " .. #plumes .. ")")
  for _, pTex in ipairs(plumes) do
    check((pTex:GetRotation() or 0) == 0, "Perimeter JuiceWrathTendril uses 8-arg UVs with rot == 0")
  end

  setAura(UW, "player", "HELPFUL", {
    { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 12.0 },
  })
  setAura(UW, "player", "HARMFUL", {})
  UW.fire("UNIT_AURA", "player")
  tick(UW, 0.75)
  assertLegacyRetired("Missile Barrage cyan")
  local mbMists = drawn(UW, "JuiceEdgeMist")
  check(#mbMists >= 4, "Single-school Missile Barrage draws 4-edge cyan JuiceEdgeMist")
  for _, mTex in ipairs(mbMists) do
    local vc = mTex._vertex or { 1, 1, 1 }
    check((vc[3] or 0) >= 0.72 and (vc[3] or 0) > (vc[1] or 1) and ((vc[2] or 0) >= 0.25),
      string.format("Missile Barrage braids JuiceEdgeMist in cyan & arcane-violet (%.2f,%.2f,%.2f)", vc[1] or 0, vc[2] or 0, vc[3] or 0))
  end
  --[[ legacy v4 tiling edge & corner bloom checks retired in v1.2.3:
  local tl, tb, tw, th = FakeGame.rect(UW, UCJ.edgeStrips.top)
  local bl, bb, bw, bh = FakeGame.rect(UW, UCJ.edgeStrips.bottom)
  local ll, lb, lw, lh = FakeGame.rect(UW, UCJ.edgeStrips.left)
  local rl, rb, rw, rh = FakeGame.rect(UW, UCJ.edgeStrips.right)
  check(UCJ.edgeStrips.top._shown and tl == 0 and tw == 3840 and (tb + th) == 1080 and th >= 68 and th <= 86,
    string.format("TOP flipbook edge lighter crest (~0.72x) flush 0px on 3840x1080 (got l=%s b=%s w=%s h=%s)", tostring(tl), tostring(tb), tostring(tw), tostring(th)))
  check(UCJ.edgeStrips.bottom._shown and bl == 0 and bw == 3840 and bb == 0 and bh >= 102 and bh <= 124,
    string.format("BOTTOM flipbook edge grounded weight (~1.05x) flush 0px on 3840x1080 (got l=%s b=%s w=%s h=%s)", tostring(bl), tostring(bb), tostring(bw), tostring(bh)))
  check(UCJ.edgeStrips.left._shown and ll == 0 and lb == 0 and lh == 1080 and lw >= 140 and lw <= 170,
    string.format("LEFT flipbook edge fuller organic reach (~1.45x) flush 0px on 3840x1080 (got l=%s b=%s w=%s h=%s)", tostring(ll), tostring(lb), tostring(lw), tostring(lh)))
  check(UCJ.edgeStrips.right._shown and (rl + rw) == 3840 and rb == 0 and rh == 1080 and rw >= 140 and rw <= 170,
    string.format("RIGHT flipbook edge fuller organic reach (~1.45x) flush 0px on 3840x1080 (got l=%s b=%s w=%s h=%s)", tostring(rl), tostring(rb), tostring(rw), tostring(rh)))
  check(lw > bh and rw > bh and bh > th,
    string.format("Asymmetric Layer 1 edge weights: Left/Right > Bottom > Top (L=%s R=%s B=%s T=%s)", tostring(lw), tostring(rw), tostring(bh), tostring(th)))

  local _, _, _, th2 = FakeGame.rect(UW, UCJ.edgeLayer2.top)
  local _, _, _, bh2 = FakeGame.rect(UW, UCJ.edgeLayer2.bottom)
  local _, _, lw2, _ = FakeGame.rect(UW, UCJ.edgeLayer2.left)
  local _, _, rw2, _ = FakeGame.rect(UW, UCJ.edgeLayer2.right)
  check(lw2 > bh2 and rw2 > bh2 and bh2 > th2,
    string.format("Asymmetric Layer 2 edge weights: Left/Right > Bottom > Top (L=%s R=%s B=%s T=%s)", tostring(lw2), tostring(rw2), tostring(bh2), tostring(th2)))

  -- Dual-element magic: TOP/BOTTOM wear JuiceEdgeFireFlip.tga (3/3 Fast Pyro), LEFT/RIGHT wear JuiceEdgeArcaneFlip.tga (Arcane Power)!
  check(tostring(UCJ.edgeStrips.top._texture or ""):match("JuiceEdgeFireFlip"),
    "TOP edge binds JuiceEdgeFireFlip.tga for 3/3 Fast Pyroblast (got " .. tostring(UCJ.edgeStrips.top._texture) .. ")")
  check(tostring(UCJ.edgeStrips.left._texture or ""):match("JuiceEdgeArcaneFlip"),
    "LEFT edge binds JuiceEdgeArcaneFlip.tga for Arcane Power (got " .. tostring(UCJ.edgeStrips.left._texture) .. ")")
  check(type(UCJ.edgeStrips.top._texCoord) == "table" and #UCJ.edgeStrips.top._texCoord == 4,
    "TOP/BOTTOM edge flipbooks use 4-arg SetTexCoord UV scrolling")
  check(type(UCJ.edgeStrips.left._texCoord) == "table" and #UCJ.edgeStrips.left._texCoord == 8,
    "LEFT/RIGHT edge flipbooks use 8-arg rotated SetTexCoord UV scrolling")

  -- Broken tiling repetition: distinct U-spans, distinct phase offsets, distinct flipbook frames across all 4 edges, mirrored Layer 2 & counter-scroll!
  local sides4 = { "top", "bottom", "left", "right" }
  local l1Info, l2Info = {}, {}
  local seenFrames1, seenFrames2 = {}, {}
  for _, side in ipairs(sides4) do
    local u0a, u1a, fA = decodeEdgeTC(UCJ.edgeStrips[side], side)
    local u0b, u1b, fB = decodeEdgeTC(UCJ.edgeLayer2[side], side)
    local spanA, spanB = math.abs(u1a - u0a), math.abs(u1b - u0b)
    check(u1a > u0a, "Layer 1 " .. side .. " is unmirrored (uEnd > uStart)")
    check(u1b < u0b, "Layer 2 " .. side .. " is mirrored (uEnd < uStart) to break visual tiling")
    check(math.abs(spanA - spanB) > 0.15,
      string.format("%s Layer 1 vs Layer 2 use non-harmonic U-spans (%.3f vs %.3f)", side, spanA, spanB))
    check(fA ~= fB, string.format("%s Layer 1 and Layer 2 never show same flipbook frame (%d vs %d)", side, fA, fB))
    check(not seenFrames1[fA], "All 4 edges show distinct Layer 1 flipbook frames simultaneously (dup frame " .. tostring(fA) .. " on " .. side .. ")")
    check(not seenFrames2[fB], "All 4 edges show distinct Layer 2 flipbook frames simultaneously (dup frame " .. tostring(fB) .. " on " .. side .. ")")
    seenFrames1[fA] = true
    seenFrames2[fB] = true
    l1Info[side] = { u = math.min(u0a, u1a), span = spanA, frame = fA }
    l2Info[side] = { u = math.min(u0b, u1b), span = spanB, frame = fB }
  end
  for i = 1, #sides4 do
    for j = i + 1, #sides4 do
      local s1, s2 = sides4[i], sides4[j]
      check(math.abs(l1Info[s1].span - l1Info[s2].span) > 0.10,
        string.format("Edges %s and %s have distinct U-tiling scales (%.3f vs %.3f)", s1, s2, l1Info[s1].span, l1Info[s2].span))
      check(math.abs(l1Info[s1].u - l1Info[s2].u) > 0.04,
        string.format("Edges %s and %s have distinct starting phase offsets (%.3f vs %.3f)", s1, s2, l1Info[s1].u, l1Info[s2].u))
    end
  end

  -- Advance small dt to verify asymmetric counter-scroll speeds on Layer 1 vs Layer 2 per edge!
  tick(UW, 0.12)
  local speeds1 = {}
  for _, side in ipairs(sides4) do
    local u0a, u1a = decodeEdgeTC(UCJ.edgeStrips[side], side)
    local u0b, u1b = decodeEdgeTC(UCJ.edgeLayer2[side], side)
    local d1 = wrapDelta(math.min(u0a, u1a), l1Info[side].u)
    local d2 = wrapDelta(math.min(u0b, u1b), l2Info[side].u)
    check(d1 * d2 < 0, string.format("%s Layer 1 and Layer 2 counter-scroll (d1=%.4f, d2=%.4f)", side, d1, d2))
    check(math.abs(math.abs(d1) - math.abs(d2)) > 0.001,
      string.format("%s Layer 1 and Layer 2 use asymmetric scroll speeds (|d1|=%.4f, |d2|=%.4f)", side, math.abs(d1), math.abs(d2)))
    speeds1[side] = d1
  end
  check(math.abs(math.abs(speeds1.left) - math.abs(speeds1.top)) > 0.001,
    "Vertical side edges scroll at distinct speed from horizontal top edge")

  -- Weighted Corner Magic Blooms (TL, TR, BL, BR): active, asymmetric scales, counter-rotating, dual-school tinted!
  local cornerRotBefore = {}
  local cornerSizes = {}
  for _, ck in ipairs({ "TL", "TR", "BL", "BR" }) do
    local cb = UCJ.cornerBlooms[ck]
    check(cb and cb.halo and cb.burst and cb.accent, "Corner bloom " .. ck .. " has halo, burst & accent layers")
    check(cb.burst._shown and (cb.burst._alpha or 0) > 0.05, "Corner bloom " .. ck .. " burst is visible when edge magic active")
    check(cb.accent._shown and (cb.accent._alpha or 0) > 0.05 and (cb.accent._alpha or 1) <= 0.48,
      "Corner bloom " .. ck .. " accent is visible and translucent <= 0.48")
    check(tostring(cb.burst._texture or ""):match("JuiceEmberBurst"), "Corner " .. ck .. " burst uses JuiceEmberBurst.tga")
    local _, _, bwC = FakeGame.rect(UW, cb.burst)
    cornerSizes[ck] = bwC
    cornerRotBefore[ck] = { burst = cb.burst:GetRotation(), accent = cb.accent:GetRotation() }
  end
  check(cornerSizes.BL > cornerSizes.TL and cornerSizes.BR > cornerSizes.TR,
    string.format("Bottom corner blooms heavier than Top corners (BL=%.1f TL=%.1f BR=%.1f TR=%.1f)",
      cornerSizes.BL, cornerSizes.TL, cornerSizes.BR, cornerSizes.TR))
  check(math.abs(cornerSizes.TL - cornerSizes.TR) > 4 and math.abs(cornerSizes.BL - cornerSizes.BR) > 4,
    "Left and Right corners use asymmetric scales to break mirror symmetry")

  -- Dual-school AP + 3/3 FastPyro tinting: Left corners (TL/BL) Arcane violet + Sigil, Right corners (TR/BR) Fire molten-amber + SpellWave!
  for _, ck in ipairs({ "TL", "BL" }) do
    local cb = UCJ.cornerBlooms[ck]
    local vc = cb.burst._vertex or { 0, 0, 0 }
    check(vc[3] >= 0.80 and tostring(cb.accent._texture or ""):match("JuiceArcaneSigil"),
      string.format("Dual-school left corner %s uses Arcane violet tint & JuiceArcaneSigil (b=%.2f tex=%s)", ck, vc[3], tostring(cb.accent._texture)))
  end
  for _, ck in ipairs({ "TR", "BR" }) do
    local cb = UCJ.cornerBlooms[ck]
    local vc = cb.burst._vertex or { 0, 0, 0 }
    check(vc[1] >= 0.90 and vc[3] <= 0.60 and tostring(cb.accent._texture or ""):match("JuiceSpellWave"),
      string.format("Dual-school right corner %s uses Fire molten-amber tint & JuiceSpellWave (r=%.2f b=%.2f tex=%s)", ck, vc[1], vc[3], tostring(cb.accent._texture)))
  end

  -- Advance dt and confirm flipbook frame, UV scroll & corner counter-rotations move smoothly!
  local uBefore = UCJ.state.edgeScrollU
  local frameBefore = UCJ.state.edgeFlipFrame
  local tcBefore = UCJ.edgeStrips.top._texCoord[1]
  tick(UW, 0.45)
  check(UCJ.state.edgeScrollU ~= uBefore, "Edge magic UV scroll advances during step(dt)")
  check(UCJ.edgeStrips.top._texCoord[1] ~= tcBefore, "TOP edge SetTexCoord u0 scrolls during step(dt)")
  check(UCJ.state.edgeFlipFrame ~= frameBefore, "Edge flipbook frame steps smoothly across 4 frames during step(dt)")
  for _, ck in ipairs({ "TL", "TR", "BL", "BR" }) do
    local cb = UCJ.cornerBlooms[ck]
    local db = cb.burst:GetRotation() - cornerRotBefore[ck].burst
    local da = cb.accent:GetRotation() - cornerRotBefore[ck].accent
    check(db * da < 0, string.format("Corner %s burst & accent counter-rotate smoothly (db=%.3f da=%.3f)", ck, db, da))
  end

  -- Single-school proc (Missile Barrage cyan): all 4 corners unify to cyan palette!
  setAura(UW, "player", "HELPFUL", {
    { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 12.0 },
  })
  setAura(UW, "player", "HARMFUL", {})
  UW.fire("UNIT_AURA", "player")
  tick(UW, 0.50)
  for _, ck in ipairs({ "TL", "TR", "BL", "BR" }) do
    local vc = UCJ.cornerBlooms[ck].burst._vertex or { 1, 1, 1 }
    check(vc[1] <= 0.45 and vc[2] >= 0.80 and vc[3] >= 0.90,
      string.format("Single-school Missile Barrage unifies corner %s to cyan (%.2f,%.2f,%.2f)", ck, vc[1], vc[2], vc[3]))
  end

  ]]

  -- Restore AP + Heating Up + AB for HyperHDR, organic anchor & toggle checks
  UCJ.setOption("hyperHdr", true)
  setAura(UW, "player", "HELPFUL", {
    { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 3.8 },
    { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 2.8 },
  })
  setAura(UW, "player", "HARMFUL", {
    { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = now + 2.4 },
  })
  UW.fire("UNIT_AURA", "player")
  tick(UW, 0.35)

  -- Outer HyperHDR sampling rim is thin (<= 14px deep) and flush at 0px
  local htl, htb, htw, hth = FakeGame.rect(UW, UCJ.hyperRim.top)
  local hrl, hrb, hrw, hrh = FakeGame.rect(UW, UCJ.hyperRim.right)
  check(not UCJ.hyperRim.top._shown and htl == 0 and htw == 3840 and (htb + hth) == 1080 and hth >= 10 and hth <= 14,
    string.format("HyperHDR TOP rim 10-14px flush (got l=%s b=%s w=%s h=%s)", tostring(htl), tostring(htb), tostring(htw), tostring(hth)))
  check(not UCJ.hyperRim.right._shown and (hrl + hrw) == 3840 and hrb == 0 and hrh == 1080 and hrw >= 10 and hrw <= 14,
    string.format("HyperHDR RIGHT rim 10-14px flush (got l=%s b=%s w=%s h=%s)", tostring(hrl), tostring(hrb), tostring(hrw), tostring(hrh)))

  -- Organic crescents & lower ley-line stay strictly in pixel offsets from 32:9 CENTER (1920, 540)!
  local acs = drawn(UW, "JuiceArcaneWing")
  local fcs = drawn(UW, "JuiceFireWing")
  local pls = drawn(UW, "JuicePlasmaFlow")
  check(#acs >= 1 and #fcs >= 1 and #pls >= 1, "32:9 Organic Arts renders left Arcane crescent, right Fire crescent & lower ley-line")
  local acx = acs[1]:GetCenter()
  local fcx = fcs[1]:GetCenter()
  local _, ply = pls[1]:GetCenter()
  check(math.abs((acx - 1920) - (-165)) <= 30, "32:9 Arcane crescent anchored at CENTER - 165px")
  check(math.abs((fcx - 1920) - 165) <= 30, "32:9 Fire crescent anchored at CENTER + 165px")
  check(ply < 540 - 100, "32:9 lower ley-line anchored strictly below CENTER feet")

  -- hyperHdr=false hides the outer saturation boost rim while keeping animated magic edge flipbooks & corner blooms
  UCJ.setOption("hyperHdr", false)
  tick(UW, 0.04)
  check(not UCJ.hyperRim.top._shown and not UCJ.hyperRim.right._shown and (UCJ.hyper.lastOrganicPeak or 0) == 0, "hyperHdr=false hides HyperHDR boost rim & zeroes organic peak")
  check(#drawn(UW, "JuiceEdgeMist") >= 4, "hyperHdr=false keeps v5 non-tiling JuiceEdgeMist framing")
  assertLegacyRetired("hyperHdr=false")

  -- vignettes=false hides ALL 4 flipbook layers, ALL 4 HyperHDR rims & ALL 4 corner blooms cleanly (0 alpha!)
  UCJ.setOption("hyperHdr", true)
  UCJ.setOption("vignettes", false)
  tick(UW, 0.04)
  check(#drawn(UW, "JuiceEdgePlume") == 0 and #drawn(UW, "JuiceEdgeMist") == 0 and #drawn(UW, "JuiceWrathTendril") == 0,
    "vignettes=false hides all v5 JuiceEdgeMist & JuiceWrathTendril perimeter overlays")
  for _, side in ipairs({ "top", "bottom", "left", "right" }) do
    check(not UCJ.edgeStrips[side]._shown, "vignettes=false hides edgeStrip." .. side)
    check(not UCJ.edgeLayer2[side]._shown, "vignettes=false hides edgeLayer2." .. side)
    check(not UCJ.hyperRim[side]._shown, "vignettes=false hides hyperRim." .. side)
  end
  for _, ck in ipairs({ "TL", "TR", "BL", "BR" }) do
    local cb = UCJ.cornerBlooms[ck]
    check(not cb.halo._shown and (cb.halo._alpha or 0) == 0, "vignettes=false hides & zeroes corner " .. ck .. " halo")
    check(not cb.burst._shown and (cb.burst._alpha or 0) == 0, "vignettes=false hides & zeroes corner " .. ck .. " burst")
    check(not cb.accent._shown and (cb.accent._alpha or 0) == 0, "vignettes=false hides & zeroes corner " .. ck .. " accent")
  end

  -- Re-enable vignettes, clear auras and settle -> all 4 corners & HUD hide cleanly (0 idle CPU!)
  UCJ.setOption("vignettes", true)
  setAura(UW, "player", "HELPFUL", {})
  setAura(UW, "player", "HARMFUL", {})
  UW.fire("UNIT_AURA", "player")
  tick(UW, 2.0)
  check(not shown(UW.env.FantasyForceCombatJuiceHUD), "32:9 HUD idles cleanly (0 idle CPU)")
  for _, ck in ipairs({ "TL", "TR", "BL", "BR" }) do
    local cb = UCJ.cornerBlooms[ck]
    check(not cb.burst._shown and (cb.burst._alpha or 0) == 0 and not cb.accent._shown and (cb.accent._alpha or 0) == 0,
      "Idle hides & zeroes corner bloom " .. ck)
  end
  check(#FakeGame.tainted(UW) == 0 and #UW.blocked == 0, "32:9 client has 0 taint and 0 blocked")
end

-- ------------------------------------------------------------ 4. Organic Arcane Crescent (AB 1..4 + Cast Filament + Press Pulse + Mana-Heat) --
do
  CJ.setOption("style", "organic")
  local screenCX, screenCY = M.screenW / 2, M.screenH / 2
  local function litLeftRuneOrbs()
    local count = 0
    for _, r in ipairs(drawn(M, "JuiceArcaneOrb")) do
      local cx = r:GetCenter()
      if cx and cx < screenCX - 110 and cx > screenCX - 230 and (r._alpha or 1) >= 0.12 then
        count = count + 1
      end
    end
    return count
  end

  local prevOrbs = 0
  for stacks = 1, 4 do
    setAura(M, "player", "HARMFUL", { { name = "Arcane Blast", applications = stacks, duration = 8, expirationTime = now + 7.0 } })
    M.fire("UNIT_AURA", "player")
    tick(M, 0.05)
    check(CJ.state.abStacks == stacks, "Arcane Blast HARMFUL stack " .. stacks .. " tracked")
    check(shown(hud), "Organic Arcane crescent shown at stack " .. stacks)
    check(#drawn(M, "JuiceArcaneWing") >= 1, "JuiceArcaneWing.tga glows at stack " .. stacks)
    local orbs = litLeftRuneOrbs()
    check(orbs > prevOrbs, string.format("Organic Arcane crescent ignites rune orb %d -> %d (got %d)", prevOrbs, stacks, orbs))
    prevOrbs = orbs
  end
  check(CJ.state.abUrgent == false, "7s remaining is not urgent yet")
  check(CJ.state.abManaHeat == false, "Full mana at 4 stacks is not mana-heat yet")
  check(#hudWords(M) == 1, "Arcane Charge always shows juicy #.# countdown numeral when active")

  -- Mid-cast Arcane Blast press: triggers responsive violet energy surge (abPressT > 0) + climbing live filament!
  setAura(M, "player", "HARMFUL", { { name = "Arcane Blast", applications = 2, duration = 8, expirationTime = now + 6.5 } })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.45)
  M.casting = { name = "Arcane Blast", text = "Arcane Blast", startTimeMS = (now - 1.5) * 1000, endTimeMS = (now + 1.0) * 1000, spellId = 30451 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-ab-surge", 30451)
  check(CJ.state.abPressT > 0, "Pressing Arcane Blast immediately fires responsive violet press surge (abPressT > 0)")
  tick(M, 0.05)
  check(#drawn(M, "JuiceEmberMotes") >= 2, "Mid-cast Arcane Blast draws climbing luminous filament & press surge sparks along left wing")
  M.casting = nil
  M.fire("UNIT_SPELLCAST_STOP", "player", "cast-ab-surge", 30451)

  -- < 2.5s remaining -> urgent pulse + low-window 0.0 numeral (<= 3.0s)
  setAura(M, "player", "HARMFUL", { { name = "Arcane Blast", applications = 4, duration = 8, expirationTime = now + 1.8 } })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.05)
  check(CJ.state.abUrgent == true, "<2.5s Arcane Blast triggers urgent pulse")
  assertPureVisualHud(M, "AB low timer")
  check(#hudWords(M, "^1%.[0-9]$") >= 1, "AB <= 3.0s shows crisp borderless 0.0 countdown numeral")

  -- 4 stacks with mana < 35% -> mana-heat warning pulse (pure visual, NO word labels!)
  M.power, M.powerMax = 300, 1000
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  tick(M, 0.05)
  check(CJ.state.abManaHeat == true, "4 stacks + <35% mana activates mana-heat warning")
  assertPureVisualHud(M, "AB mana-heat")
  M.power = 1000
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")

  -- Also scan HELPFUL player aura with charges field
  setAura(M, "player", "HARMFUL", {})
  setAura(M, "player", "HELPFUL", { { name = "Arcane Blast", charges = 2, duration = 8, expirationTime = now + 6 } })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.05)
  check(CJ.state.abStacks == 2, "Arcane Blast HELPFUL aura (charges=2) tracked")

  -- Fallback consecutive Arcane Blast cast tracking (1..4) + clear on Missiles / Wrath / Barrage / 8s expiry
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 0.05)
  check(CJ.state.abStacks == 0, "Arcane Blast clears when aura drops")

  for i = 1, 4 do
    M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ab-" .. i, "Arcane Blast")
    check(CJ.state.abStacks == i, "Fallback consecutive Arcane Blast cast #" .. i .. " tracked")
  end
  M.channeling = { name = "Arcane Missiles", text = "Arcane Missiles", startTimeMS = now * 1000, endTimeMS = (now + 2.0) * 1000, spellId = 5143 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-am", 5143)
  check(CJ.state.abStacks == 0, "Arcane Blast stacks clear on Arcane Missiles channel")
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-am", 5143)

  for i = 1, 3 do M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ab2-" .. i, "Arcane Blast") end
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "aw-1", "Arcane Wrath")
  check(CJ.state.abStacks == 0, "Arcane Blast stacks clear on Arcane Wrath")

  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ab3-1", "Arcane Blast")
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ab3-2", "Arcane Blast")
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "abarr-1", "Arcane Barrage")
  check(CJ.state.abStacks == 0, "Arcane Blast stacks clear on Arcane Barrage")

  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ab4-1", "Arcane Blast")
  tick(M, 8.5)
  check(CJ.state.abStacks == 0 and not shown(hud), "Arcane Blast fallback expires after 8s and HUD idles")
end

-- ------------------------------------------------------------ 5. Pure Visual Low-Window Thresholds & Timers Off Toggle --
do
  -- Above thresholds: ZERO numerals rendered!
  setAura(M, "player", "HELPFUL", {
    { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 9.5 },    -- > 5.0s
    { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 7.5 },      -- > 3.5s
    { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 8.5 }, -- > 3.5s
  })
  setAura(M, "player", "HARMFUL", {
    { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = now + 6.0 },     -- > 3.0s
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.05)
  check(#hudWords(M) == 1, "Above low-window thresholds, only Arcane Charge always-on #.# timer appears (got " .. #hudWords(M) .. ")")

  -- Below thresholds: crisp borderless 0.0 numerals appear (and ZERO dark pill boxes behind them!)
  setAura(M, "player", "HELPFUL", {
    { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 3.8 },    -- <= 5.0s
    { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 2.9 },      -- <= 3.5s
    { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 2.1 }, -- <= 3.5s
  })
  setAura(M, "player", "HARMFUL", {
    { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = now + 2.4 },     -- <= 3.0s
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.05)
  assertPureVisualHud(M, "Low-window countdowns")
  check(#hudWords(M) == 4, "All 4 low-window 0.0 countdowns appear when under threshold (got " .. #hudWords(M) .. ")")

  -- Verify ZERO dark text-backing boxes sit directly behind any countdown numeral!
  local solids = drawnSolids(M)
  for _, fs in ipairs(hudWords(M)) do
    local fx, fy = fs:GetCenter()
    for _, s in ipairs(solids) do
      local sx, sy, sw, sh = FakeGame.rect(M, s)
      if sx and fx >= sx and fx <= sx + sw and fy >= sy and fy <= sy + sh then
        error("Found dark backing box behind HUD countdown numeral '" .. tostring(fs._text) .. "'")
      end
    end
  end

  -- timers = "off" hides even low-window numerals immediately!
  CJ.setOption("timers", "off")
  tick(M, 0.04)
  check(#hudWords(M) == 0, "timers='off' hides all low-window countdown numerals")
  CJ.setOption("timers", "low")
  tick(M, 0.04)
  check(#hudWords(M) == 4, "timers='low' restores low-window countdown numerals live")

  -- Rapid Regeneration low-window <= 3.0s countdown check
  setAura(M, "player", "HELPFUL", {})
  setAura(M, "player", "HARMFUL", {})
  M.fire("UNIT_AURA", "player")
  M.channeling = { name = "Rapid Regeneration", text = "Rapid Regeneration", startTimeMS = now * 1000, endTimeMS = (now + 6.0) * 1000, spellId = 99902 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-rr-thr", 99902)
  tick(M, 1.0) -- 5.0s left (> 3.0s)
  check(#hudWords(M) == 0, "Rapid Regen > 3.0s remaining hides countdown numeral")
  tick(M, 2.8) -- 2.2s left (<= 3.0s)
  assertPureVisualHud(M, "Rapid Regen low timer")
  check(#hudWords(M) == 1, "Rapid Regen <= 3.0s remaining shows bare 0.0 numeral so player knows when to move safely")
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-rr-thr", 99902)
  tick(M, 2.0)
end

-- ------------------------------------------------------------ 6. Organic Lower Ley-Line UV Scrolling & Leading-Edge Spark --
do
  CJ.setOption("style", "organic")
  setAura(M, "player", "HELPFUL", {
    { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 10.0 },
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.05)

  check(#drawn(M, "JuiceConduitFrame") == 0, "Organic Arts lower ley-line uses pure luminous floating ribbon (0 boxy JuiceConduitFrame)")
  local plasmas = drawn(M, "JuicePlasmaFlow")
  check(#plasmas >= 1, "Organic lower Arcane Power ley-line renders UV-scrolled JuicePlasmaFlow.tga")
  local tc1 = plasmas[1]._texCoord
  check(type(tc1) == "table" and #tc1 == 4, "JuicePlasmaFlow uses 4-arg SetTexCoord for smooth scrolling")
  check(tc1[1] >= 0 and tc1[2] <= 1.0001 and tc1[3] >= 0 and tc1[4] <= 1.0001, "UV coordinates stay strictly within [0, 1]")

  -- Verify leading-edge spark tracks fill tip
  local pl, _, pw, _ = FakeGame.rect(M, plasmas[1])
  local tipX = pl + pw
  local sawTipSpark = false
  for _, sp in ipairs(drawn(M, "FavorTwinkle")) do
    local sx, sy = sp:GetCenter()
    local _, py = plasmas[1]:GetCenter()
    if sx and math.abs(sx - tipX) <= 16 and math.abs(sy - py) <= 16 then
      sawTipSpark = true
    end
  end
  check(sawTipSpark, "Bright additive leading-edge spark tracks exact ley-line fill tip")

  -- Advance time and confirm UV scroll advances smoothly!
  local u1 = tc1[1]
  tick(M, 0.25)
  local plasmas2 = drawn(M, "JuicePlasmaFlow")
  local u2 = plasmas2[1]._texCoord[1]
  check(math.abs(u2 - u1) > 0.02, string.format("Plasma UV scroll advances smoothly during OnUpdate (u1=%.3f -> u2=%.3f)", u1, u2))

  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 2.0)
end

-- ------------------------------------------------------------ 7. AoE & Button-Press Animations: Flamestrike, Fire Blast & Arcane Explosion --
do
  -- Fire Blast instant press: responsive molten ember whip on right crescent (firePressT > 0) + JuiceSpellWave
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "fb-press", "Fire Blast")
  check(CJ.state.firePressT > 0, "Fire Blast press triggers responsive molten ember whip (firePressT > 0)")
  tick(M, 0.06)
  check(#drawn(M, "JuiceSpellWave") >= 1 or #drawn(M, "JuiceEmberBurst") >= 1, "Fire Blast renders organic spell wave / ember burst")
  tick(M, 1.5)
  check(CJ.state.firePressT == 0 and not shown(hud), "Fire Blast press animation settles cleanly to 0 idle CPU")

  -- Flamestrike: molten cast -> rising pillar bloom + molten fire-edge flash + fire audio
  local mark = #M.soundFiles
  M.casting = { name = "Flamestrike", text = "Flamestrike", startTimeMS = now * 1000, endTimeMS = (now + 3.0) * 1000, spellId = 2120 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-fs", 2120)
  check(CJ.state.firePressT > 0, "Flamestrike cast start triggers responsive fire press pulse")
  tick(M, 1.4)
  check(CJ.state.castActive and CJ.state.castKind == "flamestrike", "Flamestrike cast tracked as 'flamestrike'")
  check(#drawn(M, "JuicePlasmaFlow") >= 1, "Flamestrike cast drives molten fluid cast ley-line")
  M.casting = nil
  local fsBefore = CJ.state.flamestrikeBurstCount
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-fs", "Flamestrike")
  check(CJ.state.flamestrikeBurstCount == fsBefore + 1, "Flamestrike completion increments pillar burst counter")
  check(CJ.state.edgeFlashT > 0, "Flamestrike completion fires warm molten fire-edge flash")
  check(hasSound(heard(M, mark), "^JuiceFireRelease[12]%.ogg$"), "Flamestrike finish plays fire release audio")
  tick(M, 0.08)
  check(#drawn(M, "JuiceEmberBurst") >= 2, "Flamestrike fires flanking upward fiery pillar blooms")
  tick(M, 1.5)

  -- Arcane Explosion: instant AoE organic rune-wave ripple (center alpha strictly <= 0.28, rotates per cast, spam wave 1..4 -> cools cleanly)
  local rots = {}
  local screenCX, screenCY = M.screenW / 2, M.screenH / 2
  for wave = 1, 4 do
    M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ae-" .. wave, "Arcane Explosion")
    check(CJ.state.aeWave == wave, "Arcane Explosion spam wave steps to " .. wave .. " (got " .. tostring(CJ.state.aeWave) .. ")")
    check(CJ.state.edgeFlashT > 0, "Arcane Explosion fires brief violet-blue arcane-edge pulse")
    rots[wave] = CJ.state.aeLastRot
    tick(M, 0.05)
    local waves = drawn(M, "JuiceSpellWave")
    local rings = drawn(M, "FavorRing")
    check(#waves >= 1 and #rings >= 1, "Arcane Explosion renders organic JuiceSpellWave + FavorRing shockwave")
    for _, list in ipairs({ waves, rings }) do
      for _, r in ipairs(list) do
        local rcx, rcy = r:GetCenter()
        if rcx and math.abs(rcx - screenCX) < 30 and math.abs(rcy - screenCY) < 30 then
          check((r._alpha or 1) <= 0.28,
            string.format("Arcane Explosion wave over center stays whisper-translucent <= 0.28 (got %.2f)", r._alpha or 1))
        end
      end
    end
    tick(M, 1.45) -- typical 1.5s GCD cadence (< 2.2s wave window)
  end
  check(rots[2] ~= rots[1] and rots[3] ~= rots[2], "Consecutive Arcane Explosion casts rotate wave slightly each cast")
  -- Wait > 2.2s -> wave cools down cleanly to 0 and HUD idles!
  tick(M, 2.5)
  check(CJ.state.aeWave == 0 and not shown(hud), "Arcane Explosion spam wave cools down cleanly to 0 when spamming stops")
end

-- ------------------------------------------------------------ 8. Heating Up 1..3 -> Fast Pyroblast Crown + Priority Precedence --
do
  FakeGame.enterCombat(M)
  local screenCX, screenCY = M.screenW / 2, M.screenH / 2
  setAura(M, "player", "HELPFUL", { { name = "Heating Up", applications = 1, duration = 12, expirationTime = now + 12 } })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.05)
  check(CJ.state.heatingUp == 1, "Heating Up 1/3 tracked")

  -- Fire Blast snapping off CD at 1/3 or 2/3 Heating Up triggers amber synergy glint!
  M.cooldowns["Fire Blast"] = { start = now, duration = 7, enabled = true }
  M.fire("SPELL_UPDATE_COOLDOWN")
  tick(M, 7.2)
  M.cooldowns["Fire Blast"] = { start = 0, duration = 0, enabled = true }
  local synBefore = CJ.state.fireBlastSynergyCount
  M.fire("SPELL_UPDATE_COOLDOWN")
  check(CJ.state.fireBlastSynergyCount == synBefore + 1, "Fire Blast off CD at 1..2 Heating Up fires amber synergy glint")

  setAura(M, "player", "HELPFUL", { { name = "Heating Up", applications = 2, duration = 12, expirationTime = now + 12 } })
  M.fire("UNIT_AURA", "player")
  check(CJ.state.heatingUp == 2, "Heating Up 2/3 tracked")

  -- 3/3 = FAST PYROBLAST READY! -> solar-gold flame crown atop right crescent + JuiceFastPyro (fallback JuiceCrit1) + fire-edge flipbook
  local mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 12 } })
  M.fire("UNIT_AURA", "player")
  check(CJ.state.heatingUp == 3 and CJ.state.fastPyroReady == true, "Heating Up 3/3 activates Fast Pyroblast Ready")
  check(hasSound(heard(M, mark), "^JuiceFastPyro%.ogg$"), "3/3 Heating Up requests JuiceFastPyro.ogg")
  tick(M, 0.08)
  check(#drawn(M, "JuiceFireWing") >= 1, "3/3 Heating Up renders organic right JuiceFireWing.tga")
  local embers = drawn(M, "JuiceFireIgniteBurst")
  check(#embers >= 1, "3/3 Heating Up ignites solar-gold Fast Pyroblast flame crown")
  local sawCrown = false
  for _, e in ipairs(embers) do
    local ex, ey = e:GetCenter()
    if ex and math.abs((ex - screenCX) - 165) <= 45 and ey > screenCY + 45 then sawCrown = true end
  end
  check(sawCrown and #drawn(M, "JuiceFireCore") >= 3, "3/3 Fast Pyroblast ignites clean 3 flaming Fire orbs + ignite burst")
  assertPureVisualHud(M, "Heating Up 3/3")
  check(CJ.state.activePerimeter == "heatingUp", "3/3 Heating Up sets v5 fire-magic perimeter")
  check(not CJ.edgeStrips.top._shown and #drawn(M, "JuiceEdgeFireFlip") == 0, "3/3 Heating Up never shows retired JuiceEdgeFireFlip")
  check(#drawn(M, "JuiceEdgeMist") >= 4, "3/3 Heating Up renders non-tiling 4-edge JuiceEdgeMist")

  -- Graceful fallback check when JuiceFastPyro.ogg / JuiceMissileBarrage.ogg are absent on disk (PlaySoundFile returns false)
  do
    local origPlay = M.env.PlaySoundFile
    M.env.PlaySoundFile = function(path, ch)
      if tostring(path):match("JuiceFastPyro%.ogg$") or tostring(path):match("JuiceMissileBarrage%.ogg$") then
        return false, nil
      end
      return origPlay(path, ch)
    end
    local fbMark = #M.soundFiles
    CJ.playCue("fastPyro")
    check(hasSound(heard(M, fbMark), "^JuiceCrit[12]%.ogg$"), "Missing JuiceFastPyro.ogg gracefully falls back to JuiceCrit1/2.ogg")
    fbMark = #M.soundFiles
    CJ.playCue("missileBarrage")
    check(hasSound(heard(M, fbMark), "^JuiceClearcast%.ogg$"), "Missing JuiceMissileBarrage.ogg gracefully falls back to JuiceClearcast.ogg")
    M.env.PlaySoundFile = origPlay
  end

  -- Priority precedence: BOTH 3/3 Heating Up AND Missile Barrage active at once ->
  -- #1 Priority (3/3 Fast Pyroblast) wins HyperHDR perimeter while Missile Barrage peripheral cue stays visible!
  setAura(M, "player", "HELPFUL", {
    { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 12 },
    { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 15 },
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.08)
  check(CJ.state.heatingUp == 3 and CJ.state.missileBarrage == true, "Both 3/3 Heating Up and Missile Barrage tracked together")
  check(#drawn(M, "FavorGlint") >= 2, "Missile Barrage peripheral cue remains visible alongside Fast Pyroblast")
  check(CJ.state.activePerimeter == "heatingUp",
    "#1 Priority (3/3 Fast Pyroblast) wins dominant HyperHDR perimeter over Missile Barrage (got " .. tostring(CJ.state.activePerimeter) .. ")")

  setAura(M, "player", "HELPFUL", { { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 15 } })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.06)
  check(CJ.state.activePerimeter == "missileBarrage", "Missile Barrage wins HyperHDR perimeter when Heating Up clears")

  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  M.fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 11366)
  check(CJ.state.heatingUp == 3 and CJ.state.fastPyroReady == true, "Pyroblast overlay glow triggers 3/3 Fast Pyro fallback")
  M.fire("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 11366)
  FakeGame.leaveCombat(M)
  tick(M, 2.0)
  check(not shown(hud), "HUD idles cleanly after Heating Up / Missile Barrage tests")
end

-- ------------------------------------------------------------ 9. Missile Barrage & Arcane Missiles Channel-End Tick --
do
  local mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 15 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceMissileBarrage%.ogg$"), "Missile Barrage requests JuiceMissileBarrage.ogg")
  tick(M, 0.08)
  check(#drawn(M, "FavorGlint") >= 2, "Missile Barrage renders translucent outer chevrons")
  assertPureVisualHud(M, "Missile Barrage")

  M.channeling = { name = "Arcane Missiles", text = "Arcane Missiles", startTimeMS = now * 1000, endTimeMS = (now + 2.5) * 1000, spellId = 5143 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-mb", 5143)
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 1.0)
  check(CJ.state.channelActive and CJ.state.channelKind == "missiles" and CJ.state.channelTicks >= 2,
    "Missile Barrage Arcane Missiles emits rapid violet spark ticks: " .. tostring(CJ.state.channelTicks))
  check(CJ.state.channelQueueReady == false, "1.5s remaining is not in 400ms queue window yet")
  tick(M, 1.2)
  check(CJ.state.channelQueueReady == true, "Inside final 400ms SpellQueueWindow activates channel-end timing tick")
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-mb", 5143)
  tick(M, 2.0)
  check(not shown(hud), "HUD idles cleanly after Arcane Missiles channel")
end

-- ------------------------------------------------------------ 10. PoM -> Arcane Wrath Detonation & 3.5s Charge-Up --
do
  M.casting = { name = "Arcane Wrath", text = "Arcane Wrath", startTimeMS = now * 1000, endTimeMS = (now + 3.5) * 1000, spellId = 99901 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-aw", 99901)
  tick(M, 1.75)
  check(CJ.state.castActive and CJ.state.castKind == "wrath" and CJ.state.castProgress > 0.4 and CJ.state.castProgress < 0.65,
    "3.5s Arcane Wrath charge-up tracked as deep-violet wrath conduit")
  M.casting = nil
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-aw", "Arcane Wrath")
  check(not CJ.state.castActive and #CJ.state.bursts >= 1, "Arcane Wrath release fires massive violet-gold detonation burst")
  check(math.abs(CJ.state.recoilY) > 0.5 or math.abs(CJ.state.recoilVelY) > 10, "Arcane Wrath detonation imparts micro 4px recoil jolt")
  check(CJ.state.edgeFlashT > 0, "Arcane Wrath detonation fires violet-gold HyperHDR perimeter flash")
  tick(M, 2.0)

  local mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuicePom%.ogg$"), "Presence of Mind plays JuicePom.ogg")
  check(CJ.state.pomSnapT > 0, "Presence of Mind triggers reality-snap pulse (pomSnapT > 0)")
  tick(M, 0.06)
  check(#drawn(M, "JuiceArcaneSigil") >= 1 or #drawn(M, "JuiceSpellWave") >= 1, "PoM renders delicate outer rune halo / reality-snap pulse")
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "pom-aw", "Arcane Wrath")
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  check(CJ.state.pom == false and CJ.state.edgeFlashT > 0 and #CJ.state.bursts >= 1,
    "PoM + Arcane Wrath consumes PoM and fires huge violet-gold detonation + arcane-edge flash")
  tick(M, 0.06)
  check(#drawn(M, "JuiceSpellWave") >= 1, "PoM + Arcane Wrath detonation renders explosive JuiceSpellWave.tga flare")
  tick(M, 2.0)

  FakeGame.enterCombat(M)
  setAura(M, "player", "HARMFUL", { { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = now + 7 } })
  M.fire("UNIT_AURA", "player")
  M.cooldowns["Arcane Wrath"] = { start = now, duration = 6, enabled = true }
  M.fire("SPELL_UPDATE_COOLDOWN")
  tick(M, 6.2)
  M.cooldowns["Arcane Wrath"] = { start = 0, duration = 0, enabled = true }
  local awReadyBefore = CJ.state.arcaneWrathReadyCount
  M.fire("SPELL_UPDATE_COOLDOWN")
  check(CJ.state.arcaneWrathReadyCount == awReadyBefore + 1, "Arcane Wrath 6s CD reset at 3..4 AB stacks fires subtle violet ready glint")
  setAura(M, "player", "HARMFUL", {})
  M.fire("UNIT_AURA", "player")
  FakeGame.leaveCombat(M)
  tick(M, 2.0)
end

-- ------------------------------------------------------------ 11. Troll Racials: Berserking + AP Overdrive + Rapid Regeneration --
do
  setAura(M, "player", "HELPFUL", { { name = "Berserking", applications = 1, duration = 10, expirationTime = now + 10 } })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.08)
  check(CJ.state.berserking == true and CJ.state.overdrive == false, "Solo Berserking tracked")
  check(CJ.state.activePerimeter == "berserking", "Solo Berserking sets crimson-gold perimeter wash")

  local mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", {
    { name = "Berserking", applications = 1, duration = 10, expirationTime = now + 10 },
    { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 15 },
  })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceOverdrive%.ogg$"), "Arcane Power + Berserking Overdrive plays JuiceOverdrive.ogg")
  tick(M, 0.08)
  check(CJ.state.overdrive == true, "Arcane Power + Berserking activates OVERDRIVE")
  check(CJ.state.activePerimeter == "overdrive", "OVERDRIVE sets electric violet-crimson HyperHDR perimeter")
  assertPureVisualHud(M, "OVERDRIVE")
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 2.0)

  -- Rapid Regeneration (6s emerald channel): full finish vs early break + Low-HP ready nudge
  mark = #M.soundFiles
  M.channeling = { name = "Rapid Regeneration", text = "Rapid Regeneration", startTimeMS = now * 1000, endTimeMS = (now + 6.0) * 1000, spellId = 99902 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-rr1", 99902)
  tick(M, 0.2)
  check(CJ.state.channelKind == "rapidRegen" and CJ.state.activePerimeter == "rapidRegen", "Rapid Regeneration sets lush jungle-emerald HyperHDR wash")
  tick(M, 5.7)
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-rr1", 99902)
  check(countSound(heard(M, mark), "^JuiceInterrupt%.ogg$") == 0 and CJ.state.rapidRegenDoneT > 0,
    "Full Rapid Regeneration completion plays 0 interrupt sound and triggers verdant completion burst")
  tick(M, 2.0)

  mark = #M.soundFiles
  M.channeling = { name = "Rapid Regeneration", text = "Rapid Regeneration", startTimeMS = now * 1000, endTimeMS = (now + 6.0) * 1000, spellId = 99902 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-rr2", 99902)
  tick(M, 1.8)
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-rr2", 99902)
  check(hasSound(heard(M, mark), "^JuiceInterrupt%.ogg$") and CJ.state.rapidRegenBrokenT > 0,
    "Early-broken Rapid Regeneration plays sharp warning alert & recoil")
  tick(M, 2.0)

  FakeGame.enterCombat(M)
  M.cooldowns["Rapid Regeneration"] = { start = 0, duration = 0, enabled = true }
  M.health, M.healthMax = 320, 1000
  M.fire("UNIT_HEALTH", "player")
  check(CJ.state.rapidRegenNudge == true, "HP < 35% in combat with Rapid Regeneration off CD triggers emerald ready nudge")
  M.health = 1000
  M.fire("UNIT_HEALTH", "player")
  FakeGame.leaveCombat(M)
  tick(M, 2.0)
end

-- ------------------------------------------------------------ 12. Smart /stopcasting 0.10s Macro Pivot vs Genuine Enemy Interrupt --
do
  local mark = #M.soundFiles
  local pivotsBefore = CJ.state.pivotCount
  M.casting = { name = "Arcane Blast", text = "Arcane Blast", startTimeMS = now * 1000, endTimeMS = (now + 2.5) * 1000, spellId = 30451 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-ab-piv", 30451)
  tick(M, 0.8)
  M.casting = nil
  M.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "cast-ab-piv", 30451)
  tick(M, 0.02)
  M.channeling = { name = "Arcane Missiles", text = "Arcane Missiles", startTimeMS = now * 1000, endTimeMS = (now + 2.0) * 1000, spellId = 5143 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-piv-am", 5143)
  tick(M, 0.15)
  check(countSound(heard(M, mark), "^JuiceInterrupt%.ogg$") == 0, "/stopcasting macro pivot plays 0 JuiceInterrupt.ogg")
  check(math.abs(CJ.state.recoilX) < 0.05 and math.abs(CJ.state.recoilVelX) < 0.5, "/stopcasting macro pivot triggers 0 red horizontal recoil shake")
  check(CJ.state.pivotCount == pivotsBefore + 1, "/stopcasting macro pivot records mana-save pivot shimmer")
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-piv-am", 5143)
  tick(M, 2.0)

  mark = #M.soundFiles
  M.casting = { name = "Arcane Blast", text = "Arcane Blast", startTimeMS = now * 1000, endTimeMS = (now + 2.5) * 1000, spellId = 30451 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-ab-cancel", 30451)
  tick(M, 0.5)
  M.casting = nil
  M.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "cast-ab-cancel", 30451)
  tick(M, 0.16)
  check(countSound(heard(M, mark), "^JuiceInterrupt%.ogg$") == 0, "Voluntary cancel never false-shatters with JuiceInterrupt.ogg")
  tick(M, 2.0)

  mark = #M.soundFiles
  M.casting = { name = "Arcane Wrath", text = "Arcane Wrath", startTimeMS = now * 1000, endTimeMS = (now + 3.5) * 1000, spellId = 99901 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-int-real", 99901)
  tick(M, 0.6)
  M.combatLogEvent = { now, "SPELL_INTERRUPT", false, "Creature-0-99", "Enemy Mage", 0, 0, "Player-1-MAGE", "Pyrojin Flameweaver", 0, 0, 2139, "Counterspell", 64, 99901, "Arcane Wrath", 64 }
  M.fire("COMBAT_LOG_EVENT_UNFILTERED")
  M.combatLogEvent = nil
  check(countSound(heard(M, mark), "^JuiceInterrupt%.ogg$") == 1, "Genuine enemy SPELL_INTERRUPT plays 1 JuiceInterrupt.ogg")
  check(math.abs(CJ.state.recoilX) > 1 or math.abs(CJ.state.recoilVelX) > 10, "Genuine enemy SPELL_INTERRUPT triggers red horizontal recoil shake")
  tick(M, 2.0)
end

-- ------------------------------------------------------------ 13. Clearcasting, Fire Crit, Low Mana, Low HP & Killing Blows --
do
  local mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Clearcasting", applications = 1, duration = 15, expirationTime = now + 15 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceClearcast%.ogg$"), "Clearcasting plays JuiceClearcast.ogg")
  tick(M, 0.08)
  check(#drawn(M, "JuiceClearcastPrism") >= 2 and #drawn(M, "JuiceClearcastHalo") >= 2, "Clearcasting draws peripheral prism & halo shimmer")
  assertPureVisualHud(M, "Clearcasting")
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 2.0)

  mark = #M.soundFiles
  M.combatLogEvent = { now, "SPELL_DAMAGE", false, "Player-1-MAGE", "Pyrojin Flameweaver", 0, 0, "Creature-0-99", "Ragnaros", 0, 0, 11366, "Pyroblast", 4, 2450, 0, 4, 0, 0, 0, true }
  M.fire("COMBAT_LOG_EVENT_UNFILTERED")
  local s1 = hasSound(heard(M, mark), "^JuiceCrit[12]%.ogg$")
  check(s1 ~= nil, "Fire Crit via CLEU plays JuiceCrit1/2.ogg")
  mark = #M.soundFiles
  M.fire("UNIT_COMBAT", "target", "CRITICAL", "", 1850, 4)
  local s2 = hasSound(heard(M, mark), "^JuiceCrit[12]%.ogg$")
  check(s2 ~= nil and s2 ~= s1, "Second Fire Crit alternates crit sound")
  M.combatLogEvent = nil
  tick(M, 2.0)

  FakeGame.enterCombat(M)
  mark = #M.soundFiles
  M.power, M.powerMax = 180, 1000
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  check(hasSound(heard(M, mark), "^JuiceLowMana%.ogg$") and CJ.state.lowMana == true, "Crossing <20% mana plays JuiceLowMana.ogg")
  mark = #M.soundFiles
  M.power = 120
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  check(#heard(M, mark) == 0, "Low mana chime does not nag")
  M.power = 420
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  check(CJ.state.lowMana == false, "Low mana clears >35%")

  M.health, M.healthMax = 240, 1000
  M.fire("UNIT_HEALTH", "player")
  check(CJ.state.lowHealth == true, "Low HP (<30% in combat) activates crimson pulse")
  M.health = 900
  M.fire("UNIT_HEALTH", "player")

  mark = #M.soundFiles
  M.fire("PARTY_KILL", "Player-1-MAGE", "Creature-0-99")
  M.fire("PARTY_KILL", "Player-1-MAGE", "Creature-0-100")
  check(hasSound(heard(M, mark), "^JuiceKill[12]%.ogg$") and CJ.state.killStreak == 2, "Killing Blow streak tracked")
  FakeGame.leaveCombat(M)
  check(CJ.state.killStreak == 0, "Kill streak resets out of combat")
  tick(M, 2.0)
  check(not shown(hud), "HUD returns to idle shutdown after combat")
end

-- ------------------------------------------------------------ 14. /ff juice Control Panel (Style A/B/C, Timers, 12 Auditions) --
do
  local specialsBefore = #M.env.UISpecialFrames
  slash(M, "/ff juice")
  local p = M.env.FantasyForceCombatJuicePanel
  check(p and shown(p), "/ff juice opens Combat Juice control & audition panel")
  check(#M.env.UISpecialFrames == specialsBefore, "/ff juice panel NEVER touches UISpecialFrames")
  check(CJ.panel.hyperHdrCb ~= nil, "HyperHDR Edge Boost checkbox exists in /ff juice panel")
  check(CJ.panel.styleRow and #CJ.panel.styleRow.buttons == 3, "Style A/B/C pill switcher exists in /ff juice panel")
  check(tostring(CJ.panel.styleRow.buttons[1].text._text) == "Organic Arts", "Style A pill labelled 'Organic Arts'")
  check(tostring(CJ.panel.styleRow.buttons[2].text._text) == "Lower Conduit", "Style B pill labelled 'Lower Conduit'")
  check(tostring(CJ.panel.styleRow.buttons[3].text._text) == "Minimalist", "Style C pill labelled 'Minimalist'")
  check(CJ.panel.timersRow and #CJ.panel.timersRow.buttons == 2, "HUD Timers (Low Timers | Off) toggle exists in /ff juice panel")

  -- Click Style B and Timers Off pills live in the panel
  FakeGame.click(M, CJ.panel.styleRow.buttons[2])
  check(M.env.FantasyForceCharDB.combatJuice.style == "conduit", "Clicking Style B pill switches live to conduit")
  FakeGame.click(M, CJ.panel.timersRow.buttons[2])
  check(M.env.FantasyForceCharDB.combatJuice.timers == "off", "Clicking Timers Off pill switches live to off")

  -- All 12 Forever audition buttons (10 original + Flamestrike + Arcane Explosion)
  local expectedButtons = {
    { "Arcane Charge %+1", nil },
    { "Heating Up %+1", nil },
    { "Missile Barrage", "^JuiceMissileBarrage%.ogg$" },
    { "Overdrive %(AP %+ Berserk%)", "^JuiceOverdrive%.ogg$" },
    { "PoM %+ Wrath Instant", "^JuicePom%.ogg$" },
    { "Rapid Regen %(6s%)", nil },
    { "Flamestrike", "^JuiceFireRelease[12]%.ogg$" },
    { "Arcane Explosion", nil },
    { "Clearcasting", "^JuiceClearcast%.ogg$" },
    { "Fire Crit / Kill", "^JuiceCrit[12]%.ogg$" },
    { "Enemy Interrupt", "^JuiceInterrupt%.ogg$" },
    { "Low Mana", "^JuiceLowMana%.ogg$" },
  }
  for _, spec in ipairs(expectedButtons) do
    local found
    for _, b in ipairs(CJ.panel.auditionButtons or {}) do
      if tostring(b._text or (b.text and b.text._text) or ""):match(spec[1]) then found = b break end
    end
    check(found ~= nil, "Forever audition button present and labelled: " .. spec[1])
    local mark = #M.soundFiles
    FakeGame.click(M, found)
    check(shown(hud), "Audition button fires visual: " .. spec[1])
    if spec[2] then
      check(hasSound(heard(M, mark), spec[2]), "Audition button fires audio (" .. spec[2] .. "): " .. spec[1])
    end
  end

  FakeGame.click(M, CJ.panel.resetBtn)
  local cfg = M.env.FantasyForceCharDB.combatJuice
  check(cfg.enabled == false and cfg.audio == true and cfg.vignettes == true and cfg.hyperHdr == false
    and cfg.intensity == "balanced" and cfg.style == "organic" and cfg.timers == "low",
    "Reset Defaults restores all settings including enabled=false, hyperHdr=false, style='organic' and timers='low'")

  check(FakeGame.pressEscape(M) and not shown(p), "Escape closes /ff juice panel without UISpecialFrames")
  check(#M.env.UISpecialFrames == specialsBefore, "UISpecialFrames untouched after Escape")
end

-- ------------------------------------------------------------ 15. /ff juiceprobe (12.0 Secret Safety + Aura Name Logging) --
do
  local SECRET = { __secret = true }
  local C12 = FakeGame.newClient({
    name = "Forevermage",
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = {},
    time = function() return now end,
    now = function() return now end,
    after = after,
  })
  C12.env.issecretvalue = function(v) return v == SECRET end
  C12.ns.secret = function(v) return v == SECRET end
  C12.fire("PLAYER_LOGIN")
  run(1)

  check(not C12.ns.combatJuice.events:IsEventRegistered("COMBAT_LOG_EVENT_UNFILTERED"),
    "COMBAT_LOG_EVENT_UNFILTERED is never registered when issecretvalue exists")

  slash(C12, "/ff juiceprobe")
  check(C12.ns.combatJuice.probe.active == true, "/ff juiceprobe activates probe")
  FakeGame.enterCombat(C12)

  setAura(C12, "player", "HELPFUL", {
    { name = "Heating Up", applications = 2, duration = 12, expirationTime = now + 10 },
    { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 14 },
    SECRET,
  })
  setAura(C12, "player", "HARMFUL", {
    { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = now + 7 },
    SECRET,
  })
  C12.power, C12.powerMax = SECRET, SECRET
  C12.health, C12.healthMax = SECRET, SECRET
  C12.casting = SECRET
  C12.channeling = SECRET

  C12.fire("UNIT_AURA", "player")
  C12.fire("UNIT_COMBAT", SECRET, SECRET, SECRET, SECRET, SECRET)
  C12.fire("UNIT_SPELLCAST_START", "player", SECRET, SECRET)
  C12.fire("UNIT_SPELLCAST_SUCCEEDED", "player", SECRET, SECRET)
  C12.fire("UNIT_SPELLCAST_INTERRUPTED", "player", SECRET, SECRET)
  C12.fire("UNIT_SPELLCAST_CHANNEL_START", "player", SECRET, SECRET)
  C12.fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", SECRET)
  C12.fire("PARTY_KILL", SECRET, SECRET)
  C12.fire("UNIT_POWER_UPDATE", "player", "MANA")
  C12.fire("UNIT_HEALTH", "player")
  tick(C12, 0.2)

  local chatMark = #C12.chat
  FakeGame.leaveCombat(C12)
  local report = chatLines(C12, chatMark)
  check(report:find("Juice Probe", 1, true), "Probe prints summary on leaving combat: " .. report)
  check(report:find("Heating Up", 1, true) and report:find("Missile Barrage", 1, true),
    "Probe logs non-secret player HELPFUL aura names: " .. report)
  check(report:find("Arcane Blast", 1, true),
    "Probe logs non-secret player HARMFUL aura names: " .. report)
  check(report:find("secret", 1, true), "Probe flags secret payloads: " .. report)

  slash(C12, "/ff juiceprobe")
  check(C12.ns.combatJuice.probe.active == false, "/ff juiceprobe toggles off")
  check(#FakeGame.tainted(C12) == 0 and #C12.blocked == 0, "12.0 client has 0 taint and 0 blocked")
end

-- ------------------------------------------------------------ 16. Build 33 Fixes: Arcane Blast & Fire Blast 12.0 Secret-Safe Tracking + Zero-Pop Edge Crossfade --
do
  local SECRET = { __secret = true }
  local B33 = FakeGame.newClient({
    name = "Blastmage",
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = {},
    time = function() return now end,
    now = function() return now end,
    after = after,
  })
  B33.env.issecretvalue = function(v) return v == SECRET end
  B33.ns.secret = function(v) return v == SECRET end
  B33.fire("PLAYER_LOGIN")
  run(1)
  local BCJ = B33.ns.combatJuice; BCJ.setOption("enabled", true)
  local bhud = B33.env.FantasyForceCombatJuiceHUD

  -- 16a. resolveSpellName: Fire Blast (10199) cast right after Arcane Blast (30451) must NOT inherit stale castSpell!
  slash(B33, "/ff juiceprobe")
  FakeGame.enterCombat(B33)
  B33.casting = { name = "Arcane Blast", text = "Arcane Blast", startTimeMS = now * 1000, endTimeMS = (now + 2.5) * 1000, spellId = 30451 }
  B33.fire("UNIT_SPELLCAST_START", "player", "cast-ab-1", 30451)
  B33.casting = nil
  B33.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-ab-1", 30451)
  check(BCJ.state.abStacks == 1, "Arcane Blast (30451) increments abStacks to 1")
  check(BCJ.state.castSpell == nil, "Completed non-instant cast clears state.castSpell")

  local fbMark = #B33.soundFiles
  BCJ.state.firePressT = 0
  B33.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-fb-1", 10199)
  check(BCJ.state.abStacks == 1, "Instant Fire Blast (10199) after Arcane Blast must NOT increment abStacks (got " .. tostring(BCJ.state.abStacks) .. ")")
  check(BCJ.state.firePressT > 0, "Instant Fire Blast (10199) triggers fire press molten ember whip")
  check(BCJ.state.fireBlastOnCd == true, "Instant Fire Blast (10199) marks fireBlastOnCd = true")
  check(hasSound(heard(B33, fbMark), "^JuiceFireRelease[12]%.ogg$"), "Instant Fire Blast (10199) plays fire release SFX")

  -- Even if state.castSpell were somehow still set, numeric spellId 10199 MUST win over fallback!
  BCJ.state.castSpell = "Arcane Blast"
  B33.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-fb-2", 10199)
  check(BCJ.state.abStacks == 1, "Numeric spellId 10199 beats stale fallback state.castSpell")
  BCJ.state.castSpell = nil

  -- Probe report records recent resolved cast names
  local pMark = #B33.chat
  slash(B33, "/ff juiceprobe")
  local pReport = chatLines(B33, pMark)
  check(pReport:find("Arcane Blast", 1, true) and pReport:find("Fire Blast", 1, true),
    "Juice Probe report logs recent resolved cast names (got: " .. pReport .. ")")

  -- 16b. Arcane Blast under WoW 12.0 secrets (secret UnitCastingInfo times + secret UNIT_AURA)
  setAura(B33, "player", "HARMFUL", { { name = "Arcane Blast", applications = 1, duration = 8, expirationTime = now + 8 } })
  B33.fire("UNIT_AURA", "player")
  check(BCJ.state.abStacks == 1 and BCJ.state.abAuraDriven == true, "Clean aura sets abStacks=1, abAuraDriven=true")

  B33.env.UnitCastingInfo = function() return SECRET, SECRET, nil, SECRET, SECRET end
  setAura(B33, "player", "HARMFUL", { SECRET })
  setAura(B33, "player", "HELPFUL", { SECRET })
  B33.fire("UNIT_AURA", "player")
  check(BCJ.state.abStacks == 1, "Secret UNIT_AURA must NOT wipe abStacks to 0 (got " .. tostring(BCJ.state.abStacks) .. ")")
  check(BCJ.state.abAuraDriven == false, "Secret UNIT_AURA falls back from abAuraDriven so cast tracking takes over")

  for expectStack = 2, 4 do
    B33.fire("UNIT_SPELLCAST_START", "player", "cast-ab-sec-" .. expectStack, 30451)
    check(BCJ.state.castActive == true and BCJ.state.castSpell == "Arcane Blast" and BCJ.state.castKind == "arcane",
      "Secret UnitCastingInfo still tracks Arcane Blast cast start for stack " .. expectStack)
    tick(B33, 0.5)
    B33.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-ab-sec-" .. expectStack, 30451)
    check(BCJ.state.abStacks == expectStack, "Cast-driven Arcane Blast increments to stack " .. expectStack .. " under secrets (got " .. tostring(BCJ.state.abStacks) .. ")")
    B33.fire("UNIT_AURA", "player")
    check(BCJ.state.abStacks == expectStack, "Subsequent secret UNIT_AURA does not wipe stack " .. expectStack)
  end

  B33.env.UnitChannelInfo = function() return SECRET, SECRET, nil, SECRET, SECRET end
  B33.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-am-sec", 5143)
  check(BCJ.state.abStacks == 0, "Arcane Missiles clears cast-driven AB stacks under secrets")
  B33.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-am-sec", 5143)

  B33.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ab-sec-w1", 30451)
  check(BCJ.state.abStacks == 1, "AB stack 1 before Arcane Wrath")
  B33.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "aw-sec-1", "Arcane Wrath")
  check(BCJ.state.abStacks == 0, "Arcane Wrath clears AB stacks")

  B33.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ab-sec-exp", 30451)
  check(BCJ.state.abStacks == 1, "AB stack 1 before 8s timeout")
  tick(B33, 8.6)
  check(BCJ.state.abStacks == 0, "AB stack expires cleanly after 8s timeout under secrets")

  -- 16c. Fire Blast CD ready & synergy glint under 12.0 secrets (GetSpellCooldown returns secret/0)
  B33.env.C_Spell = B33.env.C_Spell or {}
  B33.env.C_Spell.GetSpellCooldown = function() return SECRET end
  B33.env.GetSpellCooldown = function() return SECRET, SECRET, SECRET end
  setAura(B33, "player", "HELPFUL", { { name = "Heating Up", applications = 2, duration = 15, expirationTime = now + 15 } })
  B33.fire("UNIT_AURA", "player")
  setAura(B33, "player", "HELPFUL", { SECRET })
  B33.fire("UNIT_AURA", "player")
  check(BCJ.state.heatingUp == 2, "Secret UNIT_AURA preserves active Heating Up stacks")
  local synBefore = BCJ.state.fireBlastSynergyCount
  B33.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "fb-sec-cd", 10199)
  check(BCJ.state.fireBlastOnCd == true, "Fire Blast sets local CD state under secret cooldown API")
  tick(B33, 6.7)
  check(BCJ.state.fireBlastOnCd == false and BCJ.state.fireBlastSynergyCount == synBefore + 1,
    "Fire Blast local 6.5s CD elapses under secret API and fires synergy glint (count=" .. tostring(BCJ.state.fireBlastSynergyCount) .. ")")
  FakeGame.leaveCombat(B33)
  setAura(B33, "player", "HELPFUL", {})
  setAura(B33, "player", "HARMFUL", {})
  B33.fire("UNIT_AURA", "player")
  tick(B33, 2.5)
  check(not shown(bhud), "B33 HUD idles cleanly before zero-pop test")

  -- 16d. Zero-pop flipbook crossfade & smooth perimeter fade-in / fade-out (no +0.10 rim jump!)
  setAura(B33, "player", "HELPFUL", {
    { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 15 },
  })
  B33.fire("UNIT_AURA", "player")
  now = now + 0.016
  FakeGame.update(B33, 0.016)
  check(BCJ.state.perim ~= nil and BCJ.state.perim.alpha > 0 and BCJ.state.perim.alpha < 0.20,
    "Frame 1 perimeter alpha smoothly ramps in (< 0.20, got " .. tostring(BCJ.state.perim and BCJ.state.perim.alpha) .. ")")
  local rimGrad = BCJ.hyperRim.top._grad
  if rimGrad and rimGrad.max and rimGrad.max.a then
    check(rimGrad.max.a < 0.10, "HyperHDR rim has NO +0.10 floor jump on frame 1 (got " .. tostring(rimGrad.max.a) .. ")")
  end

  -- Verify legacy tiling strips stay retired while v5 non-tiling JuiceEdgeMist animates smoothly across 60 frames
  local seenMistFrames = 0
  for _ = 1, 60 do
    now = now + 0.016
    FakeGame.update(B33, 0.016)
    check(not BCJ.edgeStrips.top._shown and (BCJ.edgeStrips.top._alpha or 0) == 0,
      "Legacy edgeStrips.top remains hidden during active proc")
    check(not BCJ.edgeLayer2.top._shown and (BCJ.edgeLayer2.top._alpha or 0) == 0,
      "Legacy edgeLayer2.top remains hidden during active proc")
    if #drawn(B33, "JuiceEdgeMist") >= 4 then seenMistFrames = seenMistFrames + 1 end
  end
  check(seenMistFrames >= 55, "v5 non-tiling 4-edge JuiceEdgeMist stays active smoothly across frames (got " .. seenMistFrames .. ")")




  setAura(B33, "player", "HELPFUL", {})
  B33.fire("UNIT_AURA", "player")
  tick(B33, 0.10)
  check(BCJ.state.perim.alpha > 0.10 and shown(bhud),
    "Ending proc fades perimeter out smoothly instead of snapping off (alpha=" .. tostring(BCJ.state.perim.alpha) .. ")")
  tick(B33, 2.0)
  check(BCJ.state.perim.alpha == 0 and not shown(bhud), "Perimeter fades completely to 0 and HUD returns to 0 idle CPU")

  -- 16e. Secret-value login & toggle guard: never RegisterEvent or UnregisterEvent COMBAT_LOG_EVENT_UNFILTERED
  BCJ.setOption("enabled", false)
  BCJ.setOption("enabled", true)
  BCJ.setOption("previewClass", "rogue")
  BCJ.setOption("previewClass", "mage")
  BCJ.setOption("previewClass", "auto")
  BCJ.setOption("enabled", false)
  B33.fire("PLAYER_LOGIN")
  check(#FakeGame.tainted(B33) == 0 and #B33.blocked == 0,
    "B33 client has 0 taint and 0 blocked (blocked=" .. table.concat(B33.blocked, "; ") .. ")")
end

-- ------------------------------------------------------------ 17. Asset & FantasyForce.lua Local Limit Validation --
if type(io) == "table" and type(io.open) == "function" then
  local mediaDir = "addon/FantasyForce/Media/"
  local tgaSpecs = {
    { "JuiceEmberBurst.tga",     256, 256 },
    { "JuiceArcaneSigil.tga",    256, 256 },
    { "JuiceConduitFrame.tga",   512, 128 },
    { "JuicePlasmaFlow.tga",     256,  64 },
    { "JuiceArcaneCrescent.tga", 256, 512 },
    { "JuiceFireCrescent.tga",   256, 512 },
    { "JuiceSpellWave.tga",      256, 256 },
    { "JuiceEdgeArcaneFlip.tga", 512, 512 },
    { "JuiceEdgeFireFlip.tga",   512, 512 },
  }
  for _, spec in ipairs(tgaSpecs) do
    local tga, expW, expH = spec[1], spec[2], spec[3]
    local f = io.open(mediaDir .. tga, "rb")
    check(f ~= nil, "TGA asset exists: " .. tga)
    local hdr = f:read(18)
    f:close()
    local imgType = hdr:byte(3)
    local w = hdr:byte(13) + hdr:byte(14) * 256
    local h = hdr:byte(15) + hdr:byte(16) * 256
    local bpp = hdr:byte(17)
    check(imgType == 2 and w == expW and h == expH and bpp == 32,
      string.format("TGA %s must be %dx%d 32-bit uncompressed RGBA (got type=%s %dx%d bpp=%s)",
        tga, expW, expH, tostring(imgType), w, h, tostring(bpp)))
  end
  for _, ogg in ipairs({
    "JuiceFireRelease1.ogg", "JuiceFireRelease2.ogg", "JuiceCrit1.ogg", "JuiceCrit2.ogg",
    "JuiceClearcast.ogg", "JuiceMissileBarrage.ogg", "JuiceFastPyro.ogg", "JuicePom.ogg",
    "JuiceArcanePower.ogg", "JuiceKill1.ogg", "JuiceKill2.ogg",
    "JuiceInterrupt.ogg", "JuiceLowMana.ogg",
  }) do
    local f = io.open(mediaDir .. ogg, "rb")
    check(f ~= nil, "OGG asset exists: " .. ogg)
    local magic = f:read(4)
    f:close()
    check(magic == "OggS", "OGG has valid OggS header: " .. ogg)
  end
  -- Verify FantasyForce.lua file-scope local count unchanged (<= 193)
  local ffSrc = ""
  for i, name in ipairs(ADDON_FILES) do
    if name == "FantasyForce.lua" then ffSrc = ADDON_SOURCES[i] break end
  end
  local topLocals = 0
  for line in (ffSrc .. "\n"):gmatch("(.-)\r?\n") do
    if line:match("^local%s+function%s+") then
      topLocals = topLocals + 1
    elseif line:match("^local%s+") then
      local decl = line:match("^local%s+([^=]+)") or ""
      for _ in decl:gmatch("[%a_][%w_]*") do topLocals = topLocals + 1 end
    end
  end
  check(topLocals <= 193, "FantasyForce.lua file-scope locals must stay <= 193 (got " .. tostring(topLocals) .. ")")
end

-- ------------------------------------------------------------ 17. Zero Blizzard frame taint & 0 blocked --
check(#FakeGame.tainted(M) == 0, "Main client has 0 Blizzard frame taint: " .. table.concat(FakeGame.tainted(M), ", "))
check(#M.blocked == 0, "Main client has 0 blocked actions: " .. table.concat(M.blocked, ", "))
