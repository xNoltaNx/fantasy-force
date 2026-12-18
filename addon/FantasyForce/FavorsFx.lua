-- FantasyForce Force Favors: the receive moment and the rank banner. A coin pops up in the upper middle, sways,
-- glints and flies into the purse (the minimap button, or the /ff window's counter) with a chime; a new rank lifts
-- it to a crest over a crimson banner. In combat it's a small hop in the corner. A chip under the minimap shows the
-- total rolling up and the deed line. The spec is docs/design/favors/receive-build-notes.md and the mock that
-- rendered the approved video is receive-mock.mjs beside it: every curve here is the mock's, by the same names.
--   ns.favorsFx.play(moment)  moment = { awards = { { n, line }, ... }, from, total, rank = nil or title,
--                                        quiet = true for the corner hop out of combat (Quiet Favors) }
--   ns.favorsFx.test(kind)    a made-up moment (kind nil, "rank", "combat" or "many"); touches no data
-- One frame on UIParent, shown only while something plays, drives it all from one OnUpdate: textures from a pool,
-- placed, sized, turned, faded and tinted each frame. Nothing takes the mouse, nothing is hooked, and no game
-- frame is written to (Forever's controller interface). Loaded after FantasyForce.lua, before Favors.lua.
-- Plain Lua 5.1; API calls are guarded.

local addonName, ns = ...
if type(ns) ~= "table" then ns = {} end

local fx = {}
ns.favorsFx = fx

local pcall, type, ipairs, tostring = pcall, type, ipairs, tostring
local sin, cos, exp, abs, floor, max, min, pi = math.sin, math.cos, math.exp, math.abs, math.floor, math.max, math.min, math.pi
local unpack = unpack or table.unpack

local MEDIA = "Interface\\AddOns\\" .. (type(addonName) == "string" and addonName or "FantasyForce") .. "\\Media\\"
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
-- The mock's px (1280x720) to UI units (UIParent is 768 u tall at UI scale 1). Everything below is in mock px,
-- relative to the screen's centre with y running down, as in the mock; sprite() and word() turn it into the game's.
local PX = 768 / 720

-- ------------------------------------------------------------------ curves --
local function clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end
local function seg(t, a, b) return clamp01((t - a) / (b - a)) end -- progress of t through [a, b]
local function lerp(a, b, t) return a + (b - a) * t end
local function smooth(a, b, x) local u = clamp01((x - a) / (b - a)) return u * u * (3 - 2 * u) end
local function outBack(u, k) k = k or 1.70158; u = u - 1; return 1 + (k + 1) * u * u * u + k * u * u end
local function outCubic(u) return 1 - (1 - u) ^ 3 end
local function inCubic(u) return u * u * u end
local function inOutSine(u) return 0.5 - 0.5 * cos(pi * u) end
local function launch(u) return 0.3 * u + 0.7 * u * u end -- leaves moving, accelerates in
local function sway(t, a, k, hz) return -a * exp(-t * k) * cos(2 * pi * hz * t) end
local function punch(t, a) return 1 + a * exp(-t * 11) * cos(t * 24) end
local function hash(x, y) local s = sin(x * 127.1 + (y or 0) * 311.7) * 43758.5453 return s - floor(s) end

-- the logo's pastel rainbow, for sparkles; warm glows
local PASTELS = { { 0.957, 0.533, 0.62 }, { 0.976, 0.698, 0.478 }, { 0.969, 0.863, 0.51 }, { 0.624, 0.851, 0.643 },
  { 0.549, 0.784, 0.933 }, { 0.737, 0.651, 0.902 } }
local WARM = { 1, 0.84, 0.52 }
local GOLD = { 1, 0.83, 0.42 }

-- ------------------------------------------------------------------ timings --
local S0 = 112 -- the coin sprite, px
local DISC_CY, DISC_R = 0.445, 0.339 -- the coin's disc within its sprite: centre y and radius, as fractions
local SPARKLE_X, SPARKLE_Y = 0.78, 0.17 -- the coin's own sparkle
local C0X, C0Y = 0, -160 -- the coin's pin (its disc's centre): (0, +171 u)
local CRX, CRY, CREST_S = 0, -254, 1.2 -- the crest: (0, +271 u)
local BANX, BANY, BANW, BANH, TAIL, DROP, TUCK = 0, -160, 600, 112, 74, 18, 24 -- the banner
local R = { pop = 0.2, glint = { 0.22, 0.46 }, twinkle = { 0.3, 0.6 }, labelIn = 0.1, antic = { 0.62, 0.7 },
  fly = { 0.7, 1.1 }, stagger = 0.06 }
local FAN = { { dx = -30, dy = 7, rot = -0.24, s = 0.84, shade = 0.8 }, { dx = 30, dy = 7, rot = 0.24, s = 0.84, shade = 0.8 } }
local Q = { dx = -68, dy = -4, s = 0.36, pop = 0.15, hop = { 0.3, 0.55 } } -- combat: a small coin beside the target
local K = { lift = { 0.6, 0.95 }, burst = 0.95, unfurl = { 0.95, 1.3 }, kicker = { 1.12, 1.27 }, title = { 1.15, 1.4 },
  sweep = { 1.5, 2.1 }, out = { 4.25, 4.4 }, furl = { 4.32, 4.58 }, pulse = { 4.5, 4.7 }, fly = { 4.68, 5.1 } }
local CHIP = { hold = 3.0, fade = 0.3 }
local NEXT_AFTER = 0.15 -- a queued moment starts this long after the landing before it
local TAIL_AFTER = 0.35 -- a moment's wake and dust linger this long after its last landing

-- ------------------------------------------------------------------ helpers --
local function try(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d = pcall(fn, ...)
  if ok then return a, b, c, d end
  return nil
end

local function fighting()
  return (try(InCombatLockdown) or try(UnitAffectingCombat, "player")) and true or false
end

-- A game sound by its SOUNDKIT name (the next name, then an id, when this client's SOUNDKIT lacks it).
local function sound(name, orName, id)
  local kits = type(SOUNDKIT) == "table" and SOUNDKIT or {}
  local kit = kits[name] or (orName and kits[orName]) or id
  if kit then try(PlaySound, kit, "SFX") end
end
-- Stock sounds until the chime is made: the loot window's coin; the softer coin pick-up in combat and for the
-- earlier landings of several; the quest-complete jingle as the banner unfurls.
local function chime() sound("LOOT_WINDOW_COIN_SOUND", nil, 120) end
local function softChime() sound("IG_BACKPACK_COIN_SELECT", "LOOT_WINDOW_COIN_SOUND", 120) end
local function fanfare() sound("IG_QUEST_LIST_COMPLETE", nil, 878) end

local function plural(n, one, many) return n == 1 and one or many end
local function whole(n) return string.format("%d", floor(n + 0.5)) end -- a count as the game shows one
local function withSign(n) return (n < 0 and "-" or "+") .. whole(abs(n)) end

-- ------------------------------------------------------------------ frames --
local root, stage, chip -- the moment's frame, the layer its textures draw on, the chip under the minimap

local function newFrame(kind, name, parent, template)
  local ok, f = pcall(CreateFrame, kind, name, parent, template)
  if ok and f then return f end
  return nil
end

-- ------------------------------------------------------------------ the pool --
-- Each texture file's blend and texture coordinates (the part of the file the picture fills).
local ADD = { FavorGlow = true, FavorRing = true, FavorTwinkle = true, FavorRays = true, FavorGlint = true, FavorSweep = true }
-- shared with the character panel's hero page (CharPanel.lua): the same files, by path, and which add their light
fx.MEDIA, fx.ADD = MEDIA, ADD
local COORDS = { FavorBanner = { 0, 600 / 1024, 0, 112 / 128 }, FavorBannerEnd = { 0, 98 / 128, 0, 90 / 128 },
  FavorBannerFold = { 0, 24 / 32, 0, 18 / 32 } }
local FULL = { 0, 1, 0, 1 }
-- Depths: what draws over what. 0-15 BACKGROUND, 16-31 BORDER, 32-47 ARTWORK, 48-63 OVERLAY.
local D = { rays = 1, flare = 2, ring = 4, wake = 18, dustGlow = 20, dust = 21, coin = 32, glint = 41, sparkle = 42,
  tail = 43, fold = 44, band = 45, sweep = 46, rule = 47, burstGlow = 48, burst = 49, banTwinkle = 50,
  landGlow = 52, landRing = 53, landTwinkle = 54 }
local LAYERS = { "BACKGROUND", "BORDER", "ARTWORK", "OVERLAY" }

-- Two layers of pooled textures: over (the stage, over the game's UI) and under (just beneath the minimap button,
-- for the landing's halo behind it). Each: its frame, its textures, how many are used this frame and last.
local over, under = { list = {}, used = 0, lit = 0 }, { list = {}, used = 0, lit = 0 }
local layer = over -- where sprite() draws

-- Draws a texture centred at (x, y), w x h px (a negative w mirrors it), turned rot radians clockwise as the mock
-- turns, with an alpha and a tint. Returns the texture, or nil when there's nothing to see.
local function sprite(file, depth, x, y, w, h, alpha, rot, r, g, b)
  if alpha <= 0.003 then return nil end
  local aw, ah = abs(w), abs(h)
  if aw < 0.5 or ah < 0.5 then return nil end
  local pool = layer.list
  layer.used = layer.used + 1
  local p = pool[layer.used]
  if not p then
    p = { t = layer.frame:CreateTexture(nil, "ARTWORK") }
    pool[layer.used] = p
  end
  local t = p.t
  if p.file ~= file then
    t:SetTexture(MEDIA .. file)
    local blend = ADD[file] and "ADD" or "BLEND"
    if p.blend ~= blend then try(t.SetBlendMode, t, blend) p.blend = blend end
    p.file = file
  end
  if p.depth ~= depth then
    try(t.SetDrawLayer, t, LAYERS[floor(depth / 16) + 1], depth % 16 - 8)
    p.depth = depth
  end
  t:SetPoint("CENTER", layer.frame, "CENTER", x * PX, -y * PX)
  t:SetSize(aw * PX, ah * PX)
  t:SetAlpha(alpha > 1 and 1 or alpha)
  -- the game turns counter-clockwise for a positive angle, the mock clockwise
  try(t.SetRotation, t, -(rot or 0))
  local c = COORDS[file] or FULL
  if w < 0 then t:SetTexCoord(c[2], c[1], c[3], c[4]) else t:SetTexCoord(c[1], c[2], c[3], c[4]) end
  t:SetVertexColor(r or 1, g or 1, b or 1)
  t:Show()
  return t
end

-- Words: Friz, by style. size is the font's in u; px the mock's, for placing by the baseline.
local STYLES = {
  label = { size = 30, px = 30, flags = "OUTLINE", color = GOLD },
  deeds = { size = 18, px = 17, flags = "OUTLINE", color = { 0.96, 0.92, 0.85 } },
  plus = { size = 21, px = 20, flags = "OUTLINE", color = GOLD },
  kicker = { size = 16, px = 15, shadow = true, color = { 0.96, 0.89, 0.72 } },
  title = { size = 44, px = 42, flags = "OUTLINE", color = GOLD },
}
local wordPools = {}
for k in pairs(STYLES) do wordPools[k] = { used = 0, lit = 0 } end

local function fontString(parent, size, flags, shadow)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  if not try(fs.SetFont, fs, FONT, size, flags or "") then try(fs.SetFontObject, fs, GameFontNormal) end
  if shadow then
    try(fs.SetShadowOffset, fs, 1, -1)
    try(fs.SetShadowColor, fs, 0, 0, 0, 0.9)
  end
  return fs
end

-- Draws a line of words centred on x with its baseline at y, scaled about its middle (a stamp).
local function word(style, text, x, y, alpha, scale)
  if alpha <= 0.003 then return nil end
  local st, wp = STYLES[style], wordPools[style]
  wp.used = wp.used + 1
  local e = wp[wp.used]
  if not e then
    e = { fs = fontString(stage, st.size, st.flags, st.shadow) }
    try(e.fs.SetDrawLayer, e.fs, "OVERLAY", 6)
    e.fs:SetTextColor(st.color[1], st.color[2], st.color[3])
    wp[wp.used] = e
  end
  local fs = e.fs
  if e.text ~= text then fs:SetText(text) e.text = text end
  local h = st.size * (scale or 1)
  if e.h ~= h then try(fs.SetTextHeight, fs, h) e.h = h end
  fs:SetPoint("CENTER", stage, "CENTER", x * PX, -(y - 0.33 * st.px) * PX)
  fs:SetAlpha(alpha > 1 and 1 or alpha)
  fs:Show()
  return fs
end

local function beginFrame()
  over.used, under.used, layer = 0, 0, over
  for _, wp in pairs(wordPools) do wp.used = 0 end
end

local function endFrame()
  for _, l in ipairs({ over, under }) do
    for i = l.used + 1, l.lit do l.list[i].t:Hide() end
    l.lit = l.used
  end
  for _, wp in pairs(wordPools) do
    for i = wp.used + 1, wp.lit do wp[i].fs:Hide() end
    wp.lit = wp.used
  end
end

-- ------------------------------------------------------------------ where --
-- A frame's centre in mock px from the screen's centre, y down; nil when it isn't laid out.
local function where(f)
  local x, y = try(f.GetCenter, f)
  local ux, uy = try(UIParent.GetCenter, UIParent)
  if not (x and ux) then return nil end
  -- a texture's scale is its frame's (the /ff window can be scaled), should this client's textures not say
  local parent = try(f.GetParent, f)
  local own = try(f.GetEffectiveScale, f) or (type(parent) == "table" and try(parent.GetEffectiveScale, parent)) or 1
  local s = own / (try(UIParent.GetEffectiveScale, UIParent) or 1)
  return (x * s - ux) / PX, -(y * s - uy) / PX
end

local function visible(f)
  return type(f) == "table" and type(f.IsVisible) == "function" and try(f.IsVisible, f) and true or false
end

-- Where the coin flies: the counter on the /ff window's header while that's open, else the minimap button, else
-- the window's portrait, else the chip's icon. Returns x, y (mock px), and what it is and its frame.
local TX, TY, TKIND, TFRAME = 0, 0, nil, nil
local function findTarget()
  local favors = ns.favors
  local counter = type(favors) == "table" and favors.counter or nil
  if visible(counter) then
    local spot = type(counter.icon) == "table" and counter.icon or counter
    local x, y = where(spot)
    if x then return x, y, "counter", spot end
  end
  local ui = ns.ff and ns.ff.ui
  local button = ui and ui.minimapButton
  if visible(button) then
    local x, y = where(button)
    if x then return x, y, "button", button end
  end
  local panel = ns.ff and ns.ff.panel
  if panel and visible(panel.frame) then
    -- the window's round guild portrait (the game's portrait, or the addon's own badge), else its header line
    local spot = ui and try(ui.portraitOf, panel.frame) or panel.badge or panel.header
    if type(spot) == "table" then
      local x, y = where(spot)
      if x then return x, y, "window", panel.frame end
    end
  end
  if chip then
    local x, y = where(chip.icon)
    if x then return x, y, "chip", chip end
  end
  -- the chip not placed yet: just under the minimap, near where its icon will be
  if Minimap then
    local mx, my = where(Minimap)
    if mx then return mx, my + 100, "corner", nil end
  end
  return 560, -260, "corner", nil
end

-- ------------------------------------------------------------------ the coin --
-- Where coin i (1 = back left, the last = the front) of moment m is at tau: x, y (its disc's centre), s (scale of
-- S0), phi (spin), rot (sway), alpha, shade, flying (nil, or how far along its flight); nil when it isn't there.
local function arc(fx0, fy0, u)
  local px, py = lerp(fx0, TX, 0.55), min(fy0, TY) - 140
  local a, b, c = (1 - u) * (1 - u), 2 * (1 - u) * u, u * u
  return a * fx0 + b * px + c * TX, a * fy0 + b * py + c * TY
end

local function coinAt(m, tau, i)
  if tau < 0 then return nil end
  if m.kind == "combat" then
    local u = seg(tau, 0, Q.pop)
    local ax, ay = TX + Q.dx, TY + Q.dy
    local s, alpha = Q.s * (0.4 + 0.6 * outBack(u, 2.4)), clamp01(0.4 + tau / 0.05)
    if tau < Q.hop[1] then return ax, ay, s, 0, sway(tau, 0.25, 7, 2.6), alpha, 1, nil end
    if tau >= Q.hop[2] then return nil end
    local v = seg(tau, Q.hop[1], Q.hop[2])
    local e = launch(v)
    return lerp(ax, TX, e), lerp(ay, TY, e) - 26 * sin(pi * v), lerp(Q.s, 0.24, e), 0, 0.3 * e, alpha, 1, e
  end
  -- the pop: drops in from 14 px above with an overshoot, swaying on its pin; coins behind fan out
  local x, y, s, rot, alpha, shade
  if m.crest then
    -- a banner held back by combat: the coin pops in at the crest as the moment starts (at the lift's time)
    local t = tau - K.lift[1]
    local u = seg(t, 0, R.pop)
    x, y, s, rot, alpha, shade = CRX, CRY, CREST_S * (0.4 + 0.6 * outBack(u, 2.4)), sway(t, 0.3, 5.5, 2.3), clamp01(0.4 + t / 0.05), 1
  else
    local u = seg(tau, 0, R.pop)
    x, y = C0X, C0Y - 14 * (1 - outBack(u, 1.5))
    s, rot, alpha, shade = 0.4 + 0.6 * outBack(u, 2.4), sway(tau, 0.3, 5.5, 2.3), clamp01(0.4 + tau / 0.05), 1
  end
  local coin = m.coins[i]
  if coin.fan then
    local f = outBack(seg(tau, coin.fanAt, coin.fanAt + 0.2), 2)
    local fan = coin.fan
    x, y, rot = x + fan.dx * f, y + fan.dy * f, rot * 0.5 + fan.rot * f
    s, shade, alpha = s * lerp(0.9, fan.s, f), lerp(0.6, fan.shade, f), alpha * clamp01(f * 3)
  end
  local function fly(fx0, fy0, fromS, fromRot, f0, f1)
    if tau >= f1 then return nil end
    local w = launch(seg(tau, f0, f1))
    local ax, ay = arc(fx0, fy0, w)
    return ax, ay, lerp(fromS, 0.24, w), 0, lerp(fromRot, 0.35, w), alpha, lerp(shade, 1, w), w
  end
  if m.kind ~= "rank" then
    if tau < R.antic[1] then return x, y, s, 0, rot, alpha, shade, nil end
    -- the wind-up: a dip and a squeeze, held until this coin's turn to leave
    local w = inOutSine(seg(tau, R.antic[1], R.antic[2]))
    y, s, rot = y + 8 * w, s * (1 - 0.12 * w), rot - 0.08 * w
    local f0 = R.fly[1] + (i - 1) * R.stagger
    if tau < f0 then return x, y, s, 0, rot, alpha, shade, nil end
    return fly(x, y, s, rot, f0, f0 + R.fly[2] - R.fly[1])
  end
  if tau < K.lift[1] then return x, y, s, 0, rot, alpha, shade, nil end
  if tau < K.fly[1] then
    -- the lift to the crest with one full turn landing face-on, a gentle bob, then a breath as the banner furls
    local v = m.crest and 1 or seg(tau, K.lift[1], K.lift[2])
    local e = outCubic(v)
    local bob = 2 * sin((tau - K.lift[2]) * 2.4) * seg(tau, K.lift[2], K.lift[2] + 0.4)
    local pv = seg(tau, K.pulse[1], K.pulse[2])
    local breath = 0.1 * sin(pi * min(pv / 0.6, 1)) - 0.08 * smooth(0.6, 1, pv)
    local base = m.crest and s or lerp(1, CREST_S, e)
    return lerp(x, CRX, e), lerp(y, CRY, e) + bob, base * (1 + breath), m.crest and 0 or 2 * pi * inOutSine(v),
      m.crest and rot or rot * (1 - v), alpha, shade, nil
  end
  return fly(CRX, CRY, CREST_S * 0.92, 0, K.fly[1], K.fly[2])
end

-- A coin: its far face and rim while it turns, then its face, hung from its pin. slot 0, 1 for the coins behind,
-- 2 for the front one (what draws over what).
local function drawCoin(x, y, s, phi, rot, alpha, shade, slot)
  local S = S0 * s
  local dd = (0.5 - DISC_CY) * S
  local cx, cy = x - sin(rot) * dd, y + cos(rot) * dd -- the sprite's centre, hung from the pin
  local c, sn = cos(phi), sin(phi)
  local T, Dm = S * 0.07, 2 * DISC_R * S
  local near = c >= 0 and 1 or -1
  local depth = D.coin + slot * 3
  if abs(sn) > 0.02 then
    sprite("FavorDisc", depth, x - near * (T / 2) * sn, y, Dm * abs(c), Dm, alpha)
    sprite("FavorEdge", depth + 1, x, y, T * abs(sn) + 1, Dm * 0.98, alpha)
  end
  local sh = (0.62 + 0.38 * abs(c)) * shade
  sprite("Favor256", depth + 2, cx + near * (T / 2) * sn, cy, near * S * abs(c), S, alpha, rot, sh, sh, sh * (near > 0 and 1 or 0.9))
end

-- ------------------------------------------------------------------ state --
local active, queue, flashes = {}, {}, {} -- moments playing, moments waiting, landings flashing
local clock = 0
local lastLanding = -10 -- the clock at the latest landing
local pendingBanner -- a rank's banner held back by combat

-- The wake of coin i: a short comet of soft glows along the last 0.09 s of its path (the curve evaluated a little
-- earlier: no history kept), and pastel stars shed off it that drift, fall and fade.
local function drawTrail(m, tau, i, f0, f1)
  for k = 1, 12 do
    local te = tau - k * 0.0075
    if te >= f0 and te < f1 then
      local x, y, s = coinAt(m, te, i)
      if x then
        local f = 1 - k / 13
        local z = (34 * s + 12) * f
        sprite("FavorGlow", D.wake, x, y, z, z, 0.42 * f, 0, WARM[1], WARM[2], WARM[3])
      end
    end
  end
  local k, te = 0, f0 + 0.03
  while te < f1 do
    local seed = k + (i - 1) * 50
    local age, life = tau - te, 0.16 + 0.12 * hash(seed, 11)
    if age >= 0 and age <= life then
      local x, y, s = coinAt(m, te, i)
      if x then
        local q = age / life
        local col = PASTELS[floor(hash(seed, 13) * 6) + 1]
        local dx = x + (hash(seed, 1) - 0.5) * 26 + (hash(seed, 3) - 0.5) * 140 * age
        local dy = y + (hash(seed, 5) - 0.5) * 26 + (hash(seed, 4) - 0.3) * 100 * age + 160 * age * age
        local sz = (6 + 10 * hash(seed, 7)) * (0.5 + 0.5 * s) * (1 - q) ^ 0.7
        sprite("FavorStar", D.dust, dx, dy, sz, sz, 1 - q, hash(seed, 9) * 1.5 + age * 5, col[1], col[2], col[3])
        sprite("FavorGlow", D.dustGlow, dx, dy, sz * 2.4, sz * 2.4, 0.3 * (1 - q), 0, col[1], col[2], col[3])
      end
    end
    k, te = k + 1, te + 1 / 30
  end
end

-- A landing: the target flashes, a ring and six pastel twinkles fly out, and the last landing floats "+n".
local function drawFlash(L, it)
  local big = L.big
  -- the glow and ring behind the minimap button, a halo; over the window's counter and the chip (a layer under
  -- those would be hidden by the window's or the chip's own background)
  if L.kind == "button" then layer = under end
  sprite("FavorGlow", D.landGlow, TX, TY, 100 * big, 100 * big, 1.1 * (1 - seg(it, 0, 0.4)) ^ 2, 0, WARM[1], WARM[2], WARM[3])
  local ru = seg(it, 0, 0.36)
  if ru < 1 then
    local z = (30 + 90 * outCubic(ru)) * big
    sprite("FavorRing", D.landRing, TX, TY, z, z, 0.8 * (1 - ru) ^ 1.5, 0, WARM[1], WARM[2], WARM[3])
  end
  layer = over
  local u = seg(it, 0, 0.38)
  if u < 1 then
    for k = 0, 5 do
      local ang, rr, z = k * pi / 3 + 0.3 + L.from, (14 + 34 * outCubic(u)) * big, 14 * (1 - u)
      local col = PASTELS[k + 1]
      sprite("FavorTwinkle", D.landTwinkle, TX + cos(ang) * rr, TY + sin(ang) * rr, z, z, 1 - u, 0, col[1], col[2], col[3])
    end
  end
  local pu = seg(it, 0, 0.9)
  if L.plus and pu < 1 then
    word("plus", L.plus, TX, TY - 24 - 26 * outCubic(pu), seg(it, 0, 0.06) * (1 - seg(it, 0.6, 0.9)))
  end
end

-- ------------------------------------------------------------------ the punch --
-- The target punches as a coin lands: its textures grow and settle about its middle, moved and sized, and put
-- back exactly after. Never SetScale on the button (it's anchored to the minimap), and only on the addon's own
-- frames (the minimap button, the window's counter; the chip's icon is sized directly).
local punched -- { frame, about (the frame they're placed on), list = { { r, points, w, h, dx, dy } } }

local function punchOff()
  if not punched then return end
  for _, e in ipairs(punched.list) do
    local r = e.r
    try(r.ClearAllPoints, r)
    for _, p in ipairs(e.points) do try(r.SetPoint, r, unpack(p, 1, 5)) end
    try(r.SetSize, r, e.w, e.h)
  end
  punched = nil
end

-- f: a frame (all its textures punch about its middle) or one texture (it punches about its own middle).
local function punchOn(f)
  local single = try(f.GetObjectType, f) == "Texture"
  local about = single and try(f.GetParent, f) or f
  local ax, ay = try(about.GetCenter, about)
  local px, py = try(f.GetCenter, f) -- the middle they grow from
  if not (ax and px) then return end
  local list = {}
  for _, r in ipairs(single and { f } or { try(f.GetRegions, f) }) do
    if type(r) == "table" and try(r.GetObjectType, r) == "Texture" then
      local rx, ry = try(r.GetCenter, r)
      local w, h = try(r.GetWidth, r), try(r.GetHeight, r)
      local n = try(r.GetNumPoints, r) or 0
      if rx and w and h and w > 0 and n > 0 then
        local points = {}
        for i = 1, n do points[i] = { r:GetPoint(i) } end
        list[#list + 1] = { r = r, points = points, w = w, h = h, dx = rx - px, dy = ry - py }
      end
    end
  end
  punched = { frame = f, about = about, px = px - ax, py = py - ay, list = list }
end

local function punchTo(f, s)
  if punched and punched.frame ~= f then punchOff() end
  if not punched then punchOn(f) end
  if not punched then return end
  for _, e in ipairs(punched.list) do
    local r = e.r
    r:ClearAllPoints()
    r:SetPoint("CENTER", punched.about, "CENTER", punched.px + e.dx * s, punched.py + e.dy * s)
    r:SetSize(e.w * s, e.h * s)
  end
end

-- ------------------------------------------------------------------ the chip --
-- Under the minimap: the disc, the total rolling up at each landing, "Force Favors"; the deed line; a third row
-- when there's more to say. It slides in at the first landing and holds 3 s after the latest.
local CREAM, LINE, GREY, PALE = { 0.96, 0.92, 0.85 }, { 0.85, 0.82, 0.75 }, { 0.72, 0.69, 0.63 }, { 1, 0.97, 0.8 }
local chipState = {} -- shownAt, lastAt, rollAt, from, to, line, prevLine, lineAt, extra, extraGold, extraAt, hold

local function makeChip()
  local f = newFrame("Frame", "FantasyForceFavorChip", root, "BackdropTemplate") or newFrame("Frame", "FantasyForceFavorChip", root)
  if not f then return nil end
  f:Hide()
  try(f.EnableMouse, f, false)
  try(f.SetClampedToScreen, f, true)
  try(f.SetFrameLevel, f, (try(root.GetFrameLevel, root) or 1) + 1)
  if f.SetBackdrop then
    pcall(f.SetBackdrop, f, { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1.5 * PX })
    try(f.SetBackdropColor, f, 0.05, 0.04, 0.06, 0.88)
    try(f.SetBackdropBorderColor, f, 0.66, 0.5, 0.24, 1)
  end
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetTexture(MEDIA .. "Favor256")
  f.icon:SetTexCoord(0.156, 0.844, 0.102, 0.789) -- the coin's disc alone
  f.icon:SetSize(20 * PX, 20 * PX)
  f.icon:SetPoint("CENTER", f, "TOPLEFT", 21 * PX, -20 * PX)
  local function text(size, color)
    local fs = fontString(f, size, nil, true)
    fs:SetTextColor(color[1], color[2], color[3])
    return fs
  end
  f.numOld, f.numNew, f.label = text(21, GOLD), text(21, GOLD), text(16, CREAM)
  f.label:SetText("Force Favors")
  f.lineOld, f.lineNew, f.extra = text(15, LINE), text(15, LINE), text(14, GREY)
  return f
end

-- Places a line of the chip's words by its baseline, px from the chip's top left; anchor LEFT or RIGHT at x.
local function chipText(fs, anchor, x, base, sizePx, alpha)
  if alpha <= 0.003 then fs:Hide() return end
  fs:SetPoint(anchor, chip, "TOPLEFT", x * PX, -(base - 0.33 * sizePx) * PX)
  fs:SetAlpha(alpha > 1 and 1 or alpha)
  fs:Show()
end

local function widthOf(fs) return (try(fs.GetStringWidth, fs) or 0) / PX end

local function chipUp() return chipState.shownAt ~= nil end

local function chipShow(at)
  if not chipState.shownAt then chipState.shownAt, chipState.prevLine = at, nil end
end

local function chipLine(m, at)
  if m.line ~= chipState.line then
    chipState.prevLine = chipState.line ~= nil and chipState.shownAt ~= at and chipState.line or nil
    chipState.line, chipState.lineAt = m.line, at
  end
  if m.extra ~= chipState.extra then chipState.extra, chipState.extraGold, chipState.extraAt = m.extra, m.extraGold, at end
end

-- The chip shows before the coin lands when it's the coin's target (the button off, the window shut).
local function chipReveal(m, at)
  if not chip then return end
  if not chipState.shownAt then
    chipShow(at)
    chipState.from, chipState.to, chipState.rollAt = m.from, m.from, -100
    chipState.line, chipState.lineAt, chipState.extra, chipState.extraAt = nil, -100, nil, -100
  end
  chipLine(m, at)
  chipState.hold = m
end

-- A landing: the count rolls; an award's first landing brings its line.
local function chipLand(m, L, at)
  if not chip then return end
  chipShow(at)
  chipState.lastAt, chipState.rollAt, chipState.from, chipState.to = at, at, L.from, L.to
  if L == m.landings[1] then chipLine(m, at) end
  if chipState.hold == m then chipState.hold = nil end
end

local function drawChip()
  if not chip then return end
  if not chipState.shownAt then
    if chip:IsShown() then chip:Hide() end
    return
  end
  local since = chipState.hold and 0 or clock - (chipState.lastAt or clock)
  if since >= CHIP.hold + CHIP.fade then
    chipState.shownAt, chipState.line, chipState.extra, chipState.prevLine = nil, nil, nil, nil
    chip:Hide()
    return
  end
  local e = outCubic(seg(clock - chipState.shownAt, 0, 0.2))
  chip:SetAlpha(e * (1 - seg(since, CHIP.hold, CHIP.hold + CHIP.fade)))
  -- the total: the old number moves up and fades as the new one rises into place, pale settling to gold
  local rs = clock - chipState.rollAt
  local roll = chipState.from == chipState.to and 1 or outCubic(seg(rs, 0.02, 0.26))
  local old, new = whole(chipState.from), whole(chipState.to)
  if chip.numOld:GetText() ~= old then chip.numOld:SetText(old) end
  if chip.numNew:GetText() ~= new then chip.numNew:SetText(new) end
  local numW = max(widthOf(chip.numOld), widthOf(chip.numNew))
  local nx = 11 + 20 + 7 + numW
  chipText(chip.numOld, "RIGHT", nx, 27 - 12 * roll, 20, 1 - roll)
  chipText(chip.numNew, "RIGHT", nx, 27 + 12 * (1 - roll), 20, roll)
  local g = seg(rs, 0.05, 0.45)
  chip.numNew:SetTextColor(lerp(PALE[1], GOLD[1], g), lerp(PALE[2], GOLD[2], g), lerp(PALE[3], GOLD[3], g))
  chipText(chip.label, "LEFT", nx + 6, 27, 15, 1)
  -- the deed line: the old lifts out, then the new rises in; they never overlap
  local ls = clock - chipState.lineAt
  local prevW = 0
  if chipState.prevLine and ls < 0.12 then
    local o = seg(ls, 0, 0.12)
    if chip.lineOld:GetText() ~= chipState.prevLine then chip.lineOld:SetText(chipState.prevLine) end
    chipText(chip.lineOld, "LEFT", 11, 51 - 5 * o, 14, 1 - o)
  else
    chip.lineOld:Hide()
  end
  if chipState.prevLine and ls < 0.25 then prevW = widthOf(chip.lineOld) end
  local li = chipState.prevLine and seg(ls, 0.1, 0.25) or 1
  if chip.lineNew:GetText() ~= (chipState.line or "") then chip.lineNew:SetText(chipState.line or "") end
  chipText(chip.lineNew, "LEFT", 11, 51 + 5 * (1 - li), 14, chipState.line and li or 0)
  local extraW = 0
  if chipState.extra then
    if chip.extra:GetText() ~= chipState.extra then chip.extra:SetText(chipState.extra) end
    local c = chipState.extraGold and GOLD or GREY
    chip.extra:SetTextColor(c[1], c[2], c[3])
    chipText(chip.extra, "LEFT", 11, 70, 13, seg(clock - chipState.extraAt, 0.15, 0.3))
    extraW = widthOf(chip.extra)
  else
    chip.extra:Hide()
  end
  local row1 = 20 + 7 + numW + 6 + widthOf(chip.label)
  local w = max(row1, chipState.line and widthOf(chip.lineNew) or 0, extraW, prevW) + 22
  chip:SetSize(w * PX, (chipState.extra and 80 or 62) * PX)
  -- it slides in 14 px from the right
  chip:ClearAllPoints()
  if Minimap then
    chip:SetPoint("TOPRIGHT", Minimap, "BOTTOMRIGHT", 10 + 14 * PX * (1 - e), -14)
  else
    chip:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -20 + 14 * PX * (1 - e), -200)
  end
  if not chip:IsShown() then chip:Show() end
end

-- ------------------------------------------------------------------ the banner --
-- ws: the band's width as a share of full (scaled out from the middle); hs: its height share. The ends ride on
-- the band's edges, dropped and tucked behind it, with the folds under its corners.
local function drawBanner(ws, hs, alpha, tailAlpha)
  if ws <= 0 or alpha <= 0 then return end
  local half, bh = (BANW / 2) * ws, BANH * hs
  local top, tailH, drop, tw = BANY - bh / 2, bh * 0.8, DROP * hs, TAIL + TUCK
  for side = -1, 1, 2 do
    sprite("FavorBannerEnd", D.tail, BANX + side * (half - TUCK + tw / 2), top + bh - tailH / 2 + drop, side * tw, tailH, tailAlpha)
    sprite("FavorBannerFold", D.fold, BANX + side * (half - TUCK / 2), top + bh + drop / 2, side * TUCK, drop, tailAlpha)
  end
  sprite("FavorBanner", D.band, BANX, BANY, BANW * ws, bh, alpha)
end

local TWINKLES = { { -280, -40, 0.0 }, { 300, -46, 0.7 }, { -160, 58, 1.4 }, { 190, 62, 2.1 }, { 345, 22, 0.35 },
  { -350, 10, 1.75 }, { -90, -60, 2.6 }, { 110, -64, 1.1 } }

local function drawRank(m, tau)
  -- rays and a glow behind the crest
  local ra = 0.32 * seg(tau, 0.9, 1.3) * (1 - seg(tau, K.furl[1], K.furl[2]))
  if ra > 0 then
    sprite("FavorRays", D.rays, CRX, CRY, 340, 340, ra, tau * 0.2, 1, 0.82, 0.45)
    sprite("FavorGlow", D.flare, CRX, CRY, 220, 220, ra * 1.2, 0, 1, 0.8, 0.45)
  end
  -- light from behind the medal: a flash as it lands at the crest, and one as it takes the banner in
  local bt, pv = tau - K.burst, seg(tau, K.pulse[1], K.pulse[2])
  if bt > 0 and bt < 0.35 then sprite("FavorGlow", D.flare, CRX, CRY, 230, 230, 0.8 * (1 - seg(bt, 0, 0.35)) ^ 2, 0, WARM[1], WARM[2], WARM[3]) end
  if pv > 0 and pv < 1 then sprite("FavorGlow", D.flare, CRX, CRY, 200, 200, 0.8 * sin(pi * pv), 0, WARM[1], WARM[2], WARM[3]) end
  -- the band unfurls from the coin's width with a little give in its height; it furls back with its ends folding
  -- away first, so the band collapses alone into the coin
  local ws, hs, ba, ta = 0, 1, 1, 1
  if tau >= K.unfurl[1] and tau < K.furl[1] then
    local u = seg(tau, K.unfurl[1], K.unfurl[2])
    ws, hs = lerp(0.16, 1, outBack(u, 1.2)), lerp(0.7, 1, outBack(u, 2.2))
    ba = seg(u, 0, 0.2)
    ta = ba
  elseif tau >= K.furl[1] and tau < K.furl[2] then
    local lin = seg(tau, K.furl[1], K.furl[2])
    local u = inCubic(lin)
    ws, hs = lerp(1, 0.14, u), lerp(1, 0.75, u)
    ba = 1 - seg(u, 0.55, 1)
    ta = ba * (1 - seg(lin, 0, 0.5))
  end
  drawBanner(ws, hs, ba, ta)
  -- the pastel burst from the crest's rim as the coin lands face-on
  if bt > 0 and bt < 1.6 then
    local r0 = DISC_R * S0 * CREST_S
    for k = 0, 21 do
      local life = 1.0 + 0.5 * hash(k, 1)
      local q = bt / life
      if q < 1 then
        local ang, sp = -pi / 2 + (hash(k, 2) - 0.5) * 3.4, 170 + 190 * hash(k, 4)
        local x = CRX + cos(ang) * (r0 + sp * bt)
        local y = CRY + sin(ang) * (r0 + sp * bt) + 360 * bt * bt
        local sz, col, fin = (10 + 9 * hash(k, 6)) * (1 - q * q), PASTELS[k % 6 + 1], seg(bt, 0, 0.06)
        sprite("FavorStar", D.burst, x, y, sz, sz, fin * (1 - q * q), bt * (hash(k, 8) - 0.5) * 8, col[1], col[2], col[3])
        sprite("FavorGlow", D.burstGlow, x, y, sz * 2.2, sz * 2.2, fin * 0.3 * (1 - q), 0, col[1], col[2], col[3])
      end
    end
  end
  -- NEW RANK between two gold rules growing outward, the title stamped in under it
  local wa = 1 - seg(tau, K.out[1], K.out[2])
  local ka = seg(tau, K.kicker[1], K.kicker[2]) * wa
  local kicker = word("kicker", "NEW RANK", BANX, BANY - 18, ka)
  if kicker then
    local rl, kw = 54 * outCubic(seg(tau, K.kicker[1], K.kicker[2] + 0.15)), widthOf(kicker)
    for side = -1, 1, 2 do
      local inner = BANX + side * (kw / 2 + 10)
      sprite("FavorRule", D.rule, inner + side * rl / 2, BANY - 23, side * rl, 3, ka)
    end
  end
  local tla = seg(tau, K.title[1], K.title[1] + 0.1) * wa
  word("title", m.rank, BANX, BANY + 24, tla, 1 + 0.35 * (1 - outBack(seg(tau, K.title[1], K.title[2]))))
  -- a light sweep across the band, once
  local su = seg(tau, K.sweep[1], K.sweep[2])
  if su > 0 and su < 1 then
    sprite("FavorSweep", D.sweep, lerp(BANX - BANW / 2 + 40, BANX + BANW / 2 - 40, inOutSine(su)), BANY, 80, BANH - 4, 0.32 * sin(pi * su))
  end
  -- twinkles around the banner while it holds
  if tau > K.title[1] and tau < K.out[2] then
    for k, tw in ipairs(TWINKLES) do
      local p = max(0, sin((tau - K.title[1]) * 3.2 + tw[3] * 2.7)) ^ 6
      local col = PASTELS[(k - 1) % 6 + 1]
      sprite("FavorTwinkle", D.banTwinkle, BANX + tw[1], BANY + tw[2], 22 * p, 22 * p, p * wa, 0, col[1], col[2], col[3])
    end
  end
end

-- A light band sweeping across the coin's disc: a flipbook of 8 frames, the two nearest blended.
local function drawGlint(x, y, s, pos, a)
  if a <= 0 then return end
  local z = 2 * DISC_R * S0 * s * 0.93
  local f = (pos + 1.4) / 2.8 * 7
  local f0 = floor(f)
  local fr = f - f0
  for j = 0, 1 do
    local k, wgt = f0 + j, j == 0 and 1 - fr or fr
    if k >= 0 and k <= 7 and wgt > 0 then
      local t = sprite("FavorGlint", D.glint, x, y, z, z, a * wgt)
      if t then
        local col, row = k % 4, floor(k / 4)
        t:SetTexCoord(col / 4, (col + 1) / 4, row / 2, (row + 1) / 2)
      end
    end
  end
end

-- ------------------------------------------------------------------ a moment --
local function flightOf(m, i)
  if m.kind == "rank" then return K.fly[1], K.fly[2] end
  local f0 = R.fly[1] + (i - 1) * R.stagger
  return f0, f0 + R.fly[2] - R.fly[1]
end

local function drawMoment(m, tau)
  local front = #m.coins
  local x, y, s, phi, rot, alpha, shade, flying = coinAt(m, tau, front)
  if m.kind == "combat" then
    if x and not flying then
      sprite("FavorGlow", D.flare, x, y, 70, 70, 0.6 * exp(-((tau - 0.06) / 0.12) ^ 2) + 0.2, 0, WARM[1], WARM[2], WARM[3])
    end
    if x then drawCoin(x, y, s, phi, rot, alpha, shade, 2) end
    return
  end
  -- the flare behind the pop, peaking a frame after the coin shows, and a ring spreading from its pin
  if tau < 1.0 and x and not flying then
    local ga = 0.8 * exp(-((tau - 0.08) / 0.12) ^ 2) + 0.28 * seg(tau, 0, 0.15) * (1 - seg(tau, 0.5, 0.7))
    sprite("FavorGlow", D.flare, x, y, 230, 230, ga, 0, 1, 0.8, 0.45)
  end
  local ru = seg(tau, 0.03, 0.28)
  if ru > 0 and ru < 1 then
    local z = S0 * (0.8 + 0.85 * outCubic(ru))
    sprite("FavorRing", D.ring, C0X, C0Y, z, z, 0.55 * (1 - ru) ^ 2, 0, 1, 0.85, 0.55)
  end
  if m.kind == "rank" then drawRank(m, tau) end
  for i = 1, front do
    drawTrail(m, tau, i, flightOf(m, i))
    local cx, cy, cscale, cphi, crot, calpha, cshade = coinAt(m, tau, i)
    if cx then drawCoin(cx, cy, cscale, cphi, crot, calpha, cshade, i == front and 2 or i - 1) end
  end
  -- the front coin's glint, and its own sparkle twinkling
  if x then
    local g = seg(tau, R.glint[1], R.glint[2])
    if g > 0 and g < 1 then drawGlint(x, y, s, lerp(-1.4, 1.4, inOutSine(g)), 0.6 * sin(pi * g)) end
    local tw = seg(tau, R.twinkle[1], R.twinkle[2])
    if tw > 0 and tw < 1 then
      local S = S0 * s
      local ox, oy = (SPARKLE_X - 0.5) * S, (SPARKLE_Y - DISC_CY) * S
      local c, sn, z = cos(rot), sin(rot), 34 * sin(pi * tw)
      sprite("FavorTwinkle", D.sparkle, x + c * ox - sn * oy, y + sn * ox + c * oy, z, z, 0.95, tw * 0.8)
    end
  end
  -- "+n Favor(s)" under the coin, stamped in; "for 3 deeds" under it when several came at once
  if not m.crest then
    local lin = seg(tau, R.labelIn, R.labelIn + 0.08)
    local outAt = m.kind == "rank" and K.lift[1] or R.antic[1]
    local lout = seg(tau, outAt, outAt + 0.12)
    if lin > 0 and lout < 1 then
      local sc = 1 + 0.3 * (1 - outBack(seg(tau, m.labelAt, m.labelAt + 0.2)))
      word("label", m.label, C0X, C0Y + 98 - 6 * lout, lin * (1 - lout), sc)
      if #m.awards > 1 then
        word("deeds", "for " .. #m.awards .. " deeds", C0X, C0Y + 120 - 6 * lout,
          seg(tau, m.deedsAt + 0.08, m.deedsAt + 0.18) * (1 - lout))
      end
    end
  end
end

-- The /ff window's counter (Favors.lua's): it shows the count as the coins land, and its own true total after.
local function counterSet(n)
  local favors = ns.favors
  local counter = type(favors) == "table" and favors.counter or nil
  local text = type(counter) == "table" and counter.text or nil
  if type(text) == "table" then try(text.SetText, text, whole(n)) end
end

local function counterRefresh()
  local favors = ns.favors
  if type(favors) == "table" then try(favors.refreshCounter) end
end

-- A coin reaches the purse: the count ticks, the target flashes and the chime plays.
local function land(m, L, at)
  flashes[#flashes + 1] = { at = at, big = L.big, punch = L.punch, from = L.from, plus = L.plus, kind = TKIND, frame = TFRAME }
  lastLanding = at
  counterSet(L.to)
  chipLand(m, L, at)
  if m.kind == "combat" or not L.last then softChime() else chime() end
end

-- ------------------------------------------------------------------ building a moment --
local function newCoin(i, k, fanAt)
  return { fan = i < k and FAN[i] or nil, fanAt = fanAt or 0.06 }
end

-- What each coin carries and when each lands: one deed per coin behind, the front coin the rest.
local function plan(m)
  local k = #m.coins
  local carried = 0
  m.landings = {}
  for i = 1, k do
    local n = i < k and (tonumber(m.awards[i].n) or 0) or (m.total - m.from - carried)
    local t
    if m.kind == "combat" then t = Q.hop[2]
    elseif m.kind == "rank" then t = K.fly[2]
    else t = R.fly[2] + (i - 1) * R.stagger end
    local last = i == k
    m.landings[i] = { t = t, from = m.from + carried, to = m.from + carried + n, last = last,
      big = m.kind == "combat" and 0.75 or (last and 1 or 0.7), punch = m.kind == "combat" and 0.28 or (last and 0.38 or 0.22),
      plus = last and not m.crest and withSign(m.total - m.from) or nil }
    carried = carried + n
  end
  m.li = 1
  m.ends = m.landings[k].t + TAIL_AFTER
end

local function normalise(moment)
  if type(moment) ~= "table" then return nil end
  local awards = {}
  for _, a in ipairs(type(moment.awards) == "table" and moment.awards or {}) do
    if type(a) == "table" then awards[#awards + 1] = { n = tonumber(a.n) or 0, line = type(a.line) == "string" and a.line or "" } end
  end
  if #awards == 0 then return nil end
  local sum = 0
  for _, a in ipairs(awards) do sum = sum + a.n end
  local from = tonumber(moment.from) or 0
  local total = tonumber(moment.total) or (from + sum)
  return { awards = awards, from = from, total = total, rank = type(moment.rank) == "string" and moment.rank ~= "" and moment.rank or nil,
    quiet = moment.quiet and true or nil, combat = moment.combat }
end

local dress -- the moment's words and landings, from its awards (below)

-- A rank reached in a fight: its banner waits for the fight's end (fightEnds, below).
local function holdBanner(m)
  pendingBanner = { awards = m.awards, from = m.total, total = m.total, rank = m.rank, kind = "rank", crest = true }
end

local function start(m)
  if m.kind == nil then
    local corner = m.combat or fighting() or (m.quiet and not m.rank)
    if corner then
      if m.rank then
        holdBanner(m) -- the banner waits for the fight's end, then plays from the crest
        m.rank = nil
      end
      m.kind = "combat"
    else
      m.kind = m.rank and "rank" or "award"
    end
  end
  local k = (m.kind == "award") and min(3, #m.awards) or 1
  m.coins = {}
  for i = 1, k do m.coins[i] = newCoin(i, k) end
  m.labelAt, m.deedsAt = R.labelIn, R.labelIn
  dress(m)
  m.start = clock - (m.crest and K.lift[1] or 0)
  active[#active + 1] = m
  counterSet(m.from)
end

-- What an award arriving while m plays does: joins it before the wind-up (an award, or a rank's pop with its one
-- coin), else waits.
local function canJoin(m, new, tau)
  if m.crest or m.kind == "combat" or tau >= R.antic[1] then return false end
  if m.kind == "rank" or new.rank then return #m.coins == 1 and tau < K.lift[1] end
  return true
end

local function join(m, new, tau)
  for _, a in ipairs(new.awards) do m.awards[#m.awards + 1] = a end
  m.total = new.total
  if new.rank then m.rank, m.kind = new.rank, "rank" end
  local k = m.kind == "award" and min(3, #m.awards) or 1
  while #m.coins < k do
    local i = #m.coins -- a new coin behind: the front one stays last
    table.insert(m.coins, i, { fan = FAN[i], fanAt = tau })
  end
  if #m.awards == 2 then m.deedsAt = tau end
  m.labelAt = tau -- the label re-stamps
  dress(m)
end

-- Awards waiting together make one moment.
local function append(m, new)
  for _, a in ipairs(new.awards) do m.awards[#m.awards + 1] = a end
  m.total = new.total
  m.rank = new.rank or m.rank
  m.combat = m.combat or new.combat
  m.quiet = m.quiet and new.quiet
end

function dress(m)
  local n = m.total - m.from
  m.label = withSign(n) .. " " .. plural(abs(n), "Favor", "Favors")
  -- the chip's rows: the newest deed's line, then the new rank, or how many more deeds came with it
  m.line = m.awards[#m.awards].line
  if m.rank then
    m.extra, m.extraGold = "New rank: " .. m.rank, true
  elseif #m.awards > 1 then
    local more = #m.awards - 1
    m.extra, m.extraGold = "and " .. more .. " more " .. plural(more, "deed", "deeds") .. " in your Chronicle", nil
  else
    m.extra, m.extraGold = nil, nil
  end
  m.revealAt = m.kind == "combat" and 0 or (m.kind == "rank" and K.fly[1] or R.fly[1]) - 0.2
  plan(m)
end

-- ------------------------------------------------------------------ the driver --
local step

local function wake()
  if root and not root:IsShown() then
    clock, lastLanding = 0, -10
    root:Show()
  end
end

function step(_, elapsed)
  local dt = tonumber(elapsed) or 0
  if dt > 0.1 then dt = 0.1 end -- a hitch slows the moment rather than skipping it
  clock = clock + dt
  beginFrame()
  TX, TY, TKIND, TFRAME = findTarget()
  if TKIND == "button" and under.host ~= TFRAME then
    under.host = TFRAME
    try(under.frame.SetFrameStrata, under.frame, try(TFRAME.GetFrameStrata, TFRAME) or "MEDIUM")
    try(under.frame.SetFrameLevel, under.frame, max(0, (try(TFRAME.GetFrameLevel, TFRAME) or 1) - 1))
  end
  if queue[1] and clock >= lastLanding + NEXT_AFTER then
    local landed = true
    for _, m in ipairs(active) do
      if m.landings[m.li] then landed = false end
    end
    if landed then start(table.remove(queue, 1)) end
  end
  for i = #active, 1, -1 do
    local m = active[i]
    local tau = clock - m.start
    if (TKIND == "chip" or TKIND == "corner") and not m.revealed and tau >= m.revealAt and m.li == 1 then
      m.revealed = true
      chipReveal(m, clock)
      drawChip() -- shown and placed now, so the coin aims at its icon from this frame
      TX, TY, TKIND, TFRAME = findTarget()
    end
    if m.kind == "rank" and not m.burst and tau >= K.burst then
      m.burst = true
      fanfare()
    end
    while m.landings[m.li] and tau >= m.landings[m.li].t do
      local L = m.landings[m.li]
      m.li = m.li + 1
      land(m, L, clock - (tau - L.t))
    end
    drawMoment(m, tau)
    if tau >= m.ends then
      table.remove(active, i)
      counterRefresh()
    end
  end
  for i = #flashes, 1, -1 do
    local it = clock - flashes[i].at
    if it >= 1.2 then table.remove(flashes, i) else drawFlash(flashes[i], it) end
  end
  -- the punch: each landing in the last second adds its damped bounce
  local bs, pf, pk = 1, nil, nil
  for _, fl in ipairs(flashes) do
    local it = clock - fl.at
    if it < 1 and fl.frame and (fl.kind == "button" or fl.kind == "counter" or fl.kind == "chip") then
      bs, pf, pk = bs + punch(it, fl.punch) - 1, fl.frame, fl.kind
    end
  end
  if pk == "chip" then
    punchOff()
    chip.icon:SetSize(20 * PX * bs, 20 * PX * bs)
  elseif pf then
    punchTo(pf, bs)
  else
    punchOff()
    if chip then chip.icon:SetSize(20 * PX, 20 * PX) end
  end
  endFrame()
  drawChip()
  if #active == 0 and not queue[1] and not flashes[1] and not chipUp() then root:Hide() end
end

-- ------------------------------------------------------------------ fights --
local function enqueue(m)
  wake()
  if #active == 0 and not queue[1] then start(m) else queue[#queue + 1] = m end
end

-- A fight starts: a rank still at its pop flies as an award (its banner waits); a banner up cuts to the furl.
local function fightStarts()
  for _, m in ipairs(active) do
    if m.kind == "rank" then
      local tau = clock - m.start
      if not m.crest and tau < K.lift[1] then
        holdBanner(m)
        m.rank, m.kind = nil, "award"
        dress(m)
      elseif tau < K.out[1] then
        m.start = clock - (tau < K.unfurl[1] and K.furl[2] or K.out[1])
        m.burst = true
      end
    end
  end
end

-- The fight's over: a banner held back plays a second later, from the crest.
local waiting = false
local function fightEnds()
  if not pendingBanner or waiting then return end
  local function go()
    waiting = false
    if pendingBanner and not fighting() then
      local m = pendingBanner
      pendingBanner = nil
      enqueue(m)
    end
  end
  if C_Timer and C_Timer.After then
    waiting = true
    C_Timer.After(1, function() pcall(go) end)
  else
    go()
  end
end

-- ------------------------------------------------------------------ setup --
root = newFrame("Frame", "FantasyForceFavorFX", UIParent)
if root then
  root:Hide()
  root:SetAllPoints(UIParent)
  try(root.SetFrameStrata, root, "HIGH") -- over the action bars, under dialogs
  try(root.EnableMouse, root, false)
  stage = newFrame("Frame", nil, root)
  stage:SetAllPoints(root)
  try(stage.EnableMouse, stage, false)
  try(stage.SetFrameLevel, stage, (try(root.GetFrameLevel, root) or 1) + 3)
  over.frame = stage
  -- the halo's layer: its strata and level follow the minimap button's (one below it)
  under.frame = newFrame("Frame", nil, root)
  under.frame:SetAllPoints(root)
  try(under.frame.EnableMouse, under.frame, false)
  chip = makeChip()
  try(root.RegisterEvent, root, "PLAYER_REGEN_DISABLED")
  try(root.RegisterEvent, root, "PLAYER_REGEN_ENABLED")
  root:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then pcall(fightStarts) else pcall(fightEnds) end
  end)
  root:SetScript("OnUpdate", function(self, elapsed)
    local ok, err = pcall(step, self, elapsed)
    if not ok then
      -- never leave a broken moment on screen: drop everything, the chip too, and give the counter its true
      -- total back (the error is kept for /dump and the tests)
      fx.lastError = err
      active, queue, flashes = {}, {}, {}
      for k in pairs(chipState) do chipState[k] = nil end
      pcall(punchOff)
      pcall(beginFrame)
      pcall(endFrame)
      if chip then pcall(chip.Hide, chip) end
      pcall(counterRefresh)
      self:Hide()
    end
  end)
end

-- ------------------------------------------------------------------ API --
function fx.play(moment)
  if not root then return false end
  local m = normalise(moment)
  if not m then return false end
  wake()
  local cur = active[#active]
  if cur and not queue[1] and canJoin(cur, m, clock - cur.start) then
    join(cur, m, clock - cur.start)
  elseif queue[#queue] and not queue[#queue].crest then
    append(queue[#queue], m)
  elseif #active == 0 and not queue[1] then
    start(m)
  else
    queue[#queue + 1] = m
  end
  return true
end

local TESTS = {
  award = { awards = { { n = 1, line = "Tithed 20 Peacebloom to the Alchemy cause." } }, from = 12, total = 13 },
  combat = { awards = { { n = 2, line = "Struck down Itz Shifty, marked kill on sight." } }, from = 13, total = 15, combat = true },
  many = { awards = { { n = 2, line = "Tithed 20 Peacebloom to the Alchemy cause." }, { n = 1, line = "Struck down Itz Shifty, marked kill on sight." },
    { n = 2, line = "Honoured by Mira Dawnfeather for leading the Onyxia run." } }, from = 33, total = 38 },
  rank = { awards = { { n = 2, line = "Made 10 Thorium Grenades for Grukka Bonesaw." } }, from = 38, total = 40, rank = "Knight of the Force" },
}

-- A made-up moment to watch (kind nil, "rank", "combat" or "many"); false for an unknown kind.
function fx.test(kind)
  local t = TESTS[kind or "award"]
  if not t then return false end
  return fx.play(t)
end
