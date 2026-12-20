-- FantasyForce Classic Warcraft Beveled & Riveted 9-Slice Button Kit (BtnSkin.lua):
-- Shared reusable button skinning engine for all 10 bespoke hand-painted panels
-- (Gone Fishin' Tacklebox + Cooler, Hearth & Kettle Cooking, Field Medic's Satchel First Aid,
-- and all 7 Primary Profession Studios).
-- Zero taint, zero UISpecialFrames, zero idle OnUpdate, 100% SecureActionButtonTemplate-safe
-- (strictly HookScript for tactile press-in, never SetScript). Plain Lua 5.1.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx then return end

local ui, x = ns.ff.ui, ns.ffx
local try, after = ns.try, ns.after
local num = x.num
local floor, max, min, sin, cos, exp, pi = math.floor, math.max, math.min, math.sin, math.cos, math.exp, math.pi
local type, pairs, ipairs, pcall, tostring, tonumber = type, pairs, ipairs, pcall, tostring, tonumber

local BS = {}
ns.btnSkin = BS

local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
BS.TEX_FRAME = MEDIA .. "BtnBevelFrame"
BS.TEX_FILL = MEDIA .. "BtnFill"
BS.TEX_PILL = MEDIA .. "BtnPillFrame"
BS.TEX_CLOSE = MEDIA .. "BtnClose"
BS.TEX_GLOW = MEDIA .. "BtnHoverGlow"
BS.TEX_CLOSE_GLOW = MEDIA .. "FavorGlow"
BS.TEX_BAR_FRAME = MEDIA .. "BarFrame"
BS.TEX_BAR_FILL = MEDIA .. "BarFill"
BS.HERO_FONT = "Fonts\\MORPHEUS.TTF"
BS.HERO_FONT_SIZE = 15

BS.DISABLED_EDGE = { 0.46, 0.44, 0.42, 0.90 }
BS.DISABLED_FILL = { 0.11, 0.10, 0.095, 0.94 }
BS.DISABLED_TEXT = { 0.72, 0.69, 0.64 }
BS.DEFAULT_EDGE = { 0.92, 0.74, 0.34, 0.98 }
BS.DEFAULT_FILL = { 0.32, 0.12, 0.08, 0.98 }
BS.DEFAULT_TEXT = { 1.00, 0.92, 0.52 }
BS.DEFAULT_BAR_TROUGH = { 0.034, 0.026, 0.020, 0.97 }
BS.DEFAULT_BAR_FILL = { 0.38, 0.16, 0.05, 0.98 }
BS.DEFAULT_PLAQUE_FILL = { 0.095, 0.068, 0.044, 0.96 }
BS.DEFAULT_PLAQUE_EDGE = { 0.76, 0.58, 0.28, 0.96 }
BS.DEFAULT_PLAQUE_TEXT = { 0.98, 0.92, 0.74 }

-- Geometry specs matching exact pixel slices in BtnBevelFrame.tga (128x64) & BtnPillFrame.tga (128x48)
local FRAME_SPEC = {
  button = {
    tex = BS.TEX_FRAME,
    u1 = 20 / 128, u2 = 108 / 128,
    v1 = 20 / 64,  v2 = 44 / 64,
    baseW = 10, baseH = 10,
    inset = 2,
    shadow = true,
    hoverAlpha = 0.34,
  },
  pill = {
    tex = BS.TEX_PILL,
    u1 = 14 / 128, u2 = 114 / 128,
    v1 = 14 / 48,  v2 = 34 / 48,
    baseW = 6, baseH = 6,
    hFrac = 0.34,
    inset = 1,
    shadow = false,
    hoverAlpha = 0.28,
  },
  chip = {
    tex = BS.TEX_PILL,
    u1 = 14 / 128, u2 = 114 / 128,
    v1 = 14 / 48,  v2 = 34 / 48,
    baseW = 6, baseH = 6,
    hFrac = 0.34,
    inset = 1,
    shadow = true,
    hoverAlpha = 0.28,
  },
}

local function clamp01(v)
  if v < 0 then return 0 end
  if v > 1 then return 1 end
  return v
end

-- Extract RGBA from flat {r,g,b,a} OR gradient {r,g,b,a, to={r2,g2,b2,a2}} tables cleanly.
local function unpackRGBA(c, fallback)
  local src = type(c) == "table" and c or fallback
  if type(src) ~= "table" then return 1, 1, 1, 1 end
  local r, g, b, a = num(src[1], 1), num(src[2], 1), num(src[3], 1), num(src[4], 1)
  if type(src.to) == "table" then
    r = (r + num(src.to[1], r)) * 0.5
    g = (g + num(src.to[2], g)) * 0.5
    b = (b + num(src.to[3], b)) * 0.5
    a = (a + num(src.to[4], a)) * 0.5
  end
  return clamp01(r), clamp01(g), clamp01(b), clamp01(a)
end

-- Lift rich dark jewel fills slightly so painted shading in BtnFill.tga pops while preserving >= 6:1 text contrast.
local function tuneFillRGBA(c, enabled)
  local r, g, b, a = unpackRGBA(c, enabled and BS.DEFAULT_FILL or BS.DISABLED_FILL)
  if not enabled then
    return clamp01(r * 1.05 + 0.015), clamp01(g * 1.05 + 0.015), clamp01(b * 1.05 + 0.015), clamp01(max(0.90, a))
  end
  local lr = clamp01(r * 1.12 + 0.01)
  local lg = clamp01(g * 1.12 + 0.01)
  local lb = clamp01(b * 1.12 + 0.01)
  -- Cap bright fills so golden/ivory button labels stay >= 6:1 contrast across the glossy top crown
  local lum = 0.2126 * lr + 0.7152 * lg + 0.0722 * lb
  if lum > 0.20 then
    local s = 0.20 / lum
    lr, lg, lb = lr * s, lg * s, lb * s
  end
  return lr, lg, lb, clamp01(max(0.95, a))
end

-- Harmonize metallic frame bevel tint: luminous gold-bronze/theme tint when enabled, hammered pewter when disabled.
local function tuneEdgeRGBA(c, enabled, isHero)
  if not enabled then
    local d = BS.DISABLED_EDGE
    return d[1], d[2], d[3], d[4]
  end
  local r, g, b, a = unpackRGBA(c, BS.DEFAULT_EDGE)
  local mult = isHero and 1.14 or 1.08
  local lr = clamp01(r * mult + (isHero and 0.08 or 0.06))
  local lg = clamp01(g * mult + (isHero and 0.06 or 0.05))
  local lb = clamp01(b * mult + (isHero and 0.04 or 0.04))
  return lr, lg, lb, clamp01(max(isHero and 0.96 or 0.92, a))
end

local function applyHeroFont(fs, size)
  if not fs then return false end
  local ok = false
  if type(fs.SetFont) == "function" then
    local res = try(fs.SetFont, fs, BS.HERO_FONT, num(size, BS.HERO_FONT_SIZE), "OUTLINE")
    if res ~= false then ok = true end
  end
  if type(fs.SetShadowOffset) == "function" then
    try(fs.SetShadowOffset, fs, 0, -1)
  end
  if type(fs.SetShadowColor) == "function" then
    try(fs.SetShadowColor, fs, 0.04, 0.02, 0.01, 0.94)
  end
  return ok
end

local function paintSolid(tex, r, g, b, a)
  if not tex then return end
  if type(tex.SetColorTexture) == "function" then
    tex:SetColorTexture(r, g, b, a)
  elseif ui and ui.paint then
    ui.paint(tex, { r, g, b, a })
  end
end

local function safeSize(frame)
  local w = num(try(frame.GetWidth, frame), 0)
  local h = num(try(frame.GetHeight, frame), 0)
  return w, h
end

-- ---------------------------------------------------------- 9-Slice Helper --
-- Builds 8 border slices (when hollow = true, zero center overdraw) or all 9 slices.
-- Dynamically clamps corner pixel sizes to min(baseCorner, floor(h * 0.44), floor(w * 0.34))
-- so 22x22 steppers, 20x20 pills, 188x32 hero buttons, and 258x24 bars all render seam-free.
function BS.makeNineSlice(parent, texPath, layer, sub, u1, u2, v1, v2, cW, cH, hollow, hFrac)
  if not parent then return nil end
  layer = layer or "BORDER"
  sub = sub or 2
  local baseW = max(2, floor(num(cW, 10)))
  local baseH = max(2, floor(num(cH, baseW)))
  local maxHFrac = num(hFrac, 0.44)

  local function mk(ul, ur, vt, vb)
    local t = parent:CreateTexture(nil, layer, nil, sub)
    t:SetTexture(texPath)
    t:SetTexCoord(ul, ur, vt, vb)
    return t
  end

  local tl = mk(0,  u1, 0,  v1)
  local t  = mk(u1, u2, 0,  v1)
  local tr = mk(u2, 1,  0,  v1)
  local l  = mk(0,  u1, v1, v2)
  local r  = mk(u2, 1,  v1, v2)
  local bl = mk(0,  u1, v2, 1)
  local b  = mk(u1, u2, v2, 1)
  local br = mk(u2, 1,  v2, 1)
  local c  = (not hollow) and mk(u1, u2, v1, v2) or nil

  local pieces = { tl, t, tr, l, r, bl, b, br }
  if c then pieces[#pieces + 1] = c end

  tl:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
  tr:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
  bl:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
  br:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)

  t:SetPoint("TOPLEFT", tl, "TOPRIGHT", 0, 0)
  t:SetPoint("TOPRIGHT", tr, "TOPLEFT", 0, 0)

  b:SetPoint("BOTTOMLEFT", bl, "BOTTOMRIGHT", 0, 0)
  b:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT", 0, 0)

  l:SetPoint("TOPLEFT", tl, "BOTTOMLEFT", 0, 0)
  l:SetPoint("BOTTOMLEFT", bl, "TOPLEFT", 0, 0)

  r:SetPoint("TOPRIGHT", tr, "BOTTOMRIGHT", 0, 0)
  r:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT", 0, 0)

  if c then
    c:SetPoint("TOPLEFT", tl, "BOTTOMRIGHT", 0, 0)
    c:SetPoint("BOTTOMRIGHT", br, "TOPLEFT", 0, 0)
  end

  local slice = {
    parent = parent,
    texPath = texPath,
    hollow = hollow and true or false,
    baseW = baseW,
    baseH = baseH,
    u1 = u1, u2 = u2, v1 = v1, v2 = v2,
    tl = tl, t = t, tr = tr, l = l, c = c, r = r, bl = bl, b = b, br = br,
    pieces = pieces,
    cw = baseW,
    ch = baseH,
  }

  function slice:Layout(w, h)
    local pw, ph = num(w, 0), num(h, 0)
    if pw <= 0 or ph <= 0 then
      local fw, fh = safeSize(self.parent)
      if pw <= 0 then pw = fw end
      if ph <= 0 then ph = fh end
    end
    local cw = self.baseW
    local ch = self.baseH
    if pw > 0 and ph > 0 then
      cw = max(2, min(self.baseW, floor(ph * maxHFrac), floor(pw * 0.34)))
      ch = max(2, min(self.baseH, floor(ph * maxHFrac), floor(pw * 0.34)))
    end
    self.cw, self.ch = cw, ch
    self.tl:SetSize(cw, ch)
    self.tr:SetSize(cw, ch)
    self.bl:SetSize(cw, ch)
    self.br:SetSize(cw, ch)
    self.t:SetHeight(ch)
    self.b:SetHeight(ch)
    self.l:SetWidth(cw)
    self.r:SetWidth(cw)
    return cw, ch
  end

  function slice:SetTint(red, green, blue, alpha)
    local rr, gg, bb, aa = clamp01(num(red, 1)), clamp01(num(green, 1)), clamp01(num(blue, 1)), clamp01(num(alpha, 1))
    self._tint = { rr, gg, bb, aa }
    for _, tex in ipairs(self.pieces) do
      tex:SetVertexColor(rr, gg, bb, aa)
    end
  end

  function slice:SetAlpha(alpha)
    local aa = clamp01(num(alpha, 1))
    for _, tex in ipairs(self.pieces) do
      tex:SetAlpha(aa)
    end
  end

  slice:Layout()

  if type(parent.HookScript) == "function" then
    pcall(parent.HookScript, parent, "OnSizeChanged", function(_, nw, nh)
      slice:Layout(nw, nh)
    end)
  end

  return slice
end

-- ---------------------------------------------------------- Press-In Helpers --
local function isButtonEnabled(btn, skin)
  if skin and skin.enabled == false then return false end
  if btn and type(btn.IsEnabled) == "function" then
    local ok, en = pcall(btn.IsEnabled, btn)
    if ok and en == false then return false end
  end
  return true
end

local function collectLabels(btn, skin)
  local list = {}
  local seen = {}
  local function add(fs)
    if fs and not seen[fs] then
      seen[fs] = true
      list[#list + 1] = fs
    end
  end
  if skin then
    if type(skin.labels) == "table" then
      for _, fs in ipairs(skin.labels) do add(fs) end
    end
    add(skin.label)
  end
  if btn then
    add(btn.labelText)
    add(btn.label)
    add(btn.nameText)
    add(btn.countText)
  end
  return list
end

local function captureAnchors(fs)
  local pts = {}
  if type(fs.GetPoint) == "function" then
    for i = 1, 8 do
      local pt, rel, rpt, ox, oy = fs:GetPoint(i)
      if not pt then break end
      pts[#pts + 1] = { pt, rel, rpt, num(ox, 0), num(oy, 0) }
    end
  end
  return pts
end

local function applyAnchors(fs, pts, dy)
  if not (fs and pts and #pts > 0) then return end
  fs:ClearAllPoints()
  for _, p in ipairs(pts) do
    fs:SetPoint(p[1], p[2], p[3], p[4], p[5] + dy)
  end
end

local function setPressedVisual(btn, skin, pressed)
  if not skin then return end
  if pressed then
    if skin.pressed then return end
    if not isButtonEnabled(btn, skin) then return end
    skin.pressed = true
    if skin.fillTex and skin._fillRGBA then
      local c = skin._fillRGBA
      skin.fillTex:SetVertexColor(c[1] * 0.76, c[2] * 0.76, c[3] * 0.76, c[4])
    end
    if skin.frameSlice and skin._edgeRGBA then
      local e = skin._edgeRGBA
      skin.frameSlice:SetTint(e[1] * 0.86, e[2] * 0.86, e[3] * 0.86, e[4])
    end
    if skin.closeTex then
      skin.closeTex:SetVertexColor(0.84, 0.82, 0.80, 1)
      if not skin._closePts then skin._closePts = captureAnchors(skin.closeTex) end
      applyAnchors(skin.closeTex, skin._closePts, -1)
    end
    skin._savedLabelPts = {}
    for _, fs in ipairs(collectLabels(btn, skin)) do
      local pts = captureAnchors(fs)
      if #pts > 0 then
        skin._savedLabelPts[#skin._savedLabelPts + 1] = { fs = fs, pts = pts }
        applyAnchors(fs, pts, -1)
      end
    end
  else
    if not skin.pressed then return end
    skin.pressed = false
    if skin.fillTex and skin._fillRGBA then
      local c = skin._fillRGBA
      skin.fillTex:SetVertexColor(c[1], c[2], c[3], c[4])
    end
    if skin.frameSlice and skin._edgeRGBA then
      local e = skin._edgeRGBA
      skin.frameSlice:SetTint(e[1], e[2], e[3], e[4])
    end
    if skin.closeTex then
      skin.closeTex:SetVertexColor(1, 1, 1, 1)
      if skin._closePts then applyAnchors(skin.closeTex, skin._closePts, 0) end
    end
    if type(skin._savedLabelPts) == "table" then
      for _, rec in ipairs(skin._savedLabelPts) do
        applyAnchors(rec.fs, rec.pts, 0)
      end
      skin._savedLabelPts = nil
    end
  end
end

local function attachPressHooks(btn, skin)
  if skin._hooksAttached or type(btn.HookScript) ~= "function" then return end
  skin._hooksAttached = true
  pcall(btn.HookScript, btn, "OnMouseDown", function(self)
    setPressedVisual(self, self._ffBtnSkin, true)
  end)
  pcall(btn.HookScript, btn, "OnMouseUp", function(self)
    setPressedVisual(self, self._ffBtnSkin, false)
  end)
  pcall(btn.HookScript, btn, "OnLeave", function(self)
    setPressedVisual(self, self._ffBtnSkin, false)
  end)
  pcall(btn.HookScript, btn, "OnHide", function(self)
    setPressedVisual(self, self._ffBtnSkin, false)
  end)
end

-- ---------------------------------------------------------- Public API --

-- Applies style ({ fill, edge, text, count }) and enabled flag cleanly in-place to a skinned button.
function BS.setButtonStyle(btn, style, enabled)
  if not (btn and btn._ffBtnSkin) then return false end
  local skin = btn._ffBtnSkin
  local en = (enabled == nil) and true or (enabled and true or false)
  skin.enabled = en

  if type(style) == "table" then
    skin.style = style
    if style.hero ~= nil then skin.hero = style.hero and true or false end
    if style.fontSize ~= nil then skin.fontSize = num(style.fontSize, BS.HERO_FONT_SIZE) end
  end
  local st = skin.style or {}

  -- Release pressed state cleanly if button became disabled
  if not en and skin.pressed then
    setPressedVisual(btn, skin, false)
  end

  local fr, fg, fb, fa = tuneFillRGBA(st.fill, en)
  skin._fillRGBA = { fr, fg, fb, fa }
  if skin.fillTex then
    local mul = skin.pressed and 0.76 or 1.0
    skin.fillTex:SetVertexColor(fr * mul, fg * mul, fb * mul, fa)
  end

  local er, eg, eb, ea = tuneEdgeRGBA(st.edge, en, skin.hero)
  skin._edgeRGBA = { er, eg, eb, ea }
  if skin.frameSlice then
    local mul = skin.pressed and 0.86 or 1.0
    skin.frameSlice:SetTint(er * mul, eg * mul, eb * mul, ea)
  end

  if skin.heroRim then
    skin.heroRim:SetVertexColor(er, eg, eb, en and 0.48 or 0.10)
  end
  if skin.heroShade then
    skin.heroShade:SetAlpha(en and 0.36 or 0.14)
  end

  if skin.hlTex then
    skin.hlTex:SetAlpha(en and (skin.hoverAlpha or 0.34) or 0)
  end

  local tc = (en and st.text) or (not en and (st.text or BS.DISABLED_TEXT)) or nil
  local primaryLabel = skin.label or btn.labelText or btn.label
  if primaryLabel then
    if skin.hero and not skin._heroFontApplied then
      skin._heroFontApplied = applyHeroFont(primaryLabel, skin.fontSize or BS.HERO_FONT_SIZE)
    end
    if type(tc) == "table" then
      primaryLabel:SetTextColor(tc[1], tc[2], tc[3])
    end
  end

  local iconTex = skin.icon or btn.iconTex
  if iconTex and type(iconTex.SetDesaturated) == "function" then
    try(iconTex.SetDesaturated, iconTex, not en)
  end

  return true
end

-- Skins any button (normal or SecureActionButtonTemplate) with Classic Warcraft beveled & riveted 9-slice art.
-- opts = { kind = "button"|"pill"|"chip", hero = bool, fontSize = num, fill = {...}, edge = {...}, text = {...}, label = fs, labels = {...}, icon = tex }
function BS.skinButton(btn, opts)
  if not btn then return nil end
  opts = type(opts) == "table" and opts or {}

  if btn._ffBtnSkin then
    if opts.label then btn._ffBtnSkin.label = opts.label end
    if opts.labels then btn._ffBtnSkin.labels = opts.labels end
    if opts.icon then btn._ffBtnSkin.icon = opts.icon end
    if opts.hero ~= nil then
      btn._ffBtnSkin.hero = opts.hero and true or false
      btn._ffBtnSkin._heroFontApplied = false
    end
    if opts.fontSize ~= nil then
      btn._ffBtnSkin.fontSize = num(opts.fontSize, BS.HERO_FONT_SIZE)
      btn._ffBtnSkin._heroFontApplied = false
    end
    BS.setButtonStyle(btn, opts, opts.enabled)
    return btn._ffBtnSkin
  end

  local kind = opts.kind
  if not FRAME_SPEC[kind] then kind = "button" end
  local spec = FRAME_SPEC[kind]
  local isHero = opts.hero and true or false
  local fontSize = num(opts.fontSize, BS.HERO_FONT_SIZE)

  local shadow
  if spec.shadow then
    shadow = btn:CreateTexture(nil, "BACKGROUND", nil, -8)
    shadow:SetPoint("TOPLEFT", btn, "TOPLEFT", -1, isHero and 1 or 0)
    shadow:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", isHero and 2 or 1, isHero and -3 or -2)
    paintSolid(shadow, 0.01, 0.008, 0.006, isHero and 0.68 or 0.56)
  end

  local fillTex = btn:CreateTexture(nil, "BACKGROUND", nil, -6)
  fillTex:SetPoint("TOPLEFT", btn, "TOPLEFT", spec.inset, -spec.inset)
  fillTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -spec.inset, spec.inset)
  fillTex:SetTexture(BS.TEX_FILL)

  local heroRim, heroShade
  if isHero then
    heroRim = btn:CreateTexture(nil, "BORDER", nil, 1)
    heroRim:SetPoint("TOPLEFT", btn, "TOPLEFT", 3, -3)
    heroRim:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -3, -3)
    heroRim:SetHeight(1)
    paintSolid(heroRim, 1.00, 0.88, 0.52, 0.48)

    heroShade = btn:CreateTexture(nil, "BORDER", nil, 1)
    heroShade:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 3, 3)
    heroShade:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -3, 3)
    heroShade:SetHeight(2)
    paintSolid(heroShade, 0.02, 0.01, 0.005, 0.36)
  end

  local frameSlice = BS.makeNineSlice(
    btn, spec.tex, "BORDER", 2,
    spec.u1, spec.u2, spec.v1, spec.v2,
    isHero and max(spec.baseW, 12) or spec.baseW,
    isHero and max(spec.baseH, 12) or spec.baseH,
    true, spec.hFrac
  )

  local hoverAlpha = isHero and max(spec.hoverAlpha, 0.42) or spec.hoverAlpha
  local hlTex = btn:CreateTexture(nil, "HIGHLIGHT", nil, 4)
  hlTex:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
  hlTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0)
  hlTex:SetTexture(BS.TEX_GLOW)
  try(hlTex.SetBlendMode, hlTex, "ADD")
  hlTex:SetVertexColor(1.00, 0.88, 0.48)
  hlTex:SetAlpha(hoverAlpha)

  local primaryLabel = opts.label or btn.labelText or btn.label
  local heroApplied = false
  if isHero and primaryLabel then
    heroApplied = applyHeroFont(primaryLabel, fontSize)
  end

  local skin = {
    kind = kind,
    hero = isHero,
    fontSize = fontSize,
    _heroFontApplied = heroApplied,
    shadow = shadow,
    fillTex = fillTex,
    heroRim = heroRim,
    heroShade = heroShade,
    frameSlice = frameSlice,
    hlTex = hlTex,
    hoverAlpha = hoverAlpha,
    label = primaryLabel,
    labels = opts.labels,
    icon = opts.icon or btn.iconTex,
    enabled = (opts.enabled == nil) and true or (opts.enabled and true or false),
    pressed = false,
    style = {
      fill = opts.fill or BS.DEFAULT_FILL,
      edge = opts.edge or BS.DEFAULT_EDGE,
      text = opts.text,
    },
  }
  btn._ffBtnSkin = skin
  if btn._secureOverlay then btn._secureOverlay._ffBtnSkin = skin end

  -- Keep legacy compatibility pointers cleanly referencing our new textures
  btn.bg = fillTex

  BS.setButtonStyle(btn, skin.style, skin.enabled)
  attachPressHooks(btn, skin)
  return skin
end

BS.skin = BS.skinButton
BS.setStyle = BS.setButtonStyle

-- Skins an X close button with the sculpted round forged crimson-gold Warcraft medallion (BtnClose.tga),
-- warm golden radial hover glow, and 1px tactile press-in (HookScript only, SecureActionButtonTemplate-safe!).
function BS.skinClose(btn, opts)
  if not btn then return nil end
  opts = type(opts) == "table" and opts or {}
  if btn._ffBtnSkin and btn._ffBtnSkin.kind == "close" then
    return btn._ffBtnSkin
  end

  local shadow = btn:CreateTexture(nil, "BACKGROUND", nil, -8)
  shadow:SetPoint("TOPLEFT", btn, "TOPLEFT", -1, 0)
  shadow:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 1, -2)
  shadow:SetTexture(BS.TEX_CLOSE_GLOW)
  shadow:SetVertexColor(0.01, 0.008, 0.006, 0.60)

  local closeTex = btn:CreateTexture(nil, "ARTWORK", nil, 2)
  closeTex:SetPoint("TOPLEFT", btn, "TOPLEFT", -1, 1)
  closeTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 1, -1)
  closeTex:SetTexture(BS.TEX_CLOSE)

  local hlTex = btn:CreateTexture(nil, "HIGHLIGHT", nil, 4)
  hlTex:SetPoint("TOPLEFT", btn, "TOPLEFT", -4, 4)
  hlTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 4, -4)
  hlTex:SetTexture(BS.TEX_CLOSE_GLOW)
  try(hlTex.SetBlendMode, hlTex, "ADD")
  hlTex:SetVertexColor(1.00, 0.84, 0.38)
  hlTex:SetAlpha(0.55)

  -- Hide any redundant plain text "X" while keeping btn.labelText safe if callers inspect it
  if btn.labelText and type(btn.labelText.Hide) == "function" then
    btn.labelText:Hide()
  end
  if type(btn.SetText) == "function" and not opts.keepText then
    try(btn.SetText, btn, "")
  end

  local skin = {
    kind = "close",
    shadow = shadow,
    closeTex = closeTex,
    hlTex = hlTex,
    hoverAlpha = 0.55,
    enabled = true,
    pressed = false,
  }
  btn._ffBtnSkin = skin
  if btn._secureOverlay then btn._secureOverlay._ffBtnSkin = skin end

  attachPressHooks(btn, skin)
  return skin
end


-- --------------------------------------- Classic Warcraft Progress Bar Skin --
-- Tunes bar fill RGBA for jewel-rich molten/arcane/emerald/crimson fills while capping luminance
-- so bright ivory bar labels maintain >= 6.5:1 WCAG AAA contrast across the highlight crown.
local function tuneBarFillRGBA(c)
  local r, g, b, a = unpackRGBA(c, BS.DEFAULT_BAR_FILL)
  local lr = clamp01(r * 1.18 + 0.015)
  local lg = clamp01(g * 1.18 + 0.012)
  local lb = clamp01(b * 1.18 + 0.012)
  local lum = 0.2126 * lr + 0.7152 * lg + 0.0722 * lb
  if lum > 0.24 then
    local s = 0.24 / lum
    lr, lg, lb = lr * s, lg * s, lb * s
  end
  return lr, lg, lb, clamp01(max(0.94, a))
end

local function tunePlaqueFillRGBA(c)
  local r, g, b, a = unpackRGBA(c, BS.DEFAULT_PLAQUE_FILL)
  local lr = clamp01(r * 0.92 + 0.012)
  local lg = clamp01(g * 0.92 + 0.010)
  local lb = clamp01(b * 0.92 + 0.010)
  local lum = 0.2126 * lr + 0.7152 * lg + 0.0722 * lb
  if lum > 0.13 then
    local s = 0.13 / lum
    lr, lg, lb = lr * s, lg * s, lb * s
  end
  return lr, lg, lb, clamp01(max(0.94, a))
end

local function styleCrispLabel(fs)
  if not fs then return end
  if type(fs.SetDrawLayer) == "function" then
    try(fs.SetDrawLayer, fs, "OVERLAY", 5)
  end
  if type(fs.SetShadowOffset) == "function" then
    try(fs.SetShadowOffset, fs, 1, -1)
  end
  if type(fs.SetShadowColor) == "function" then
    try(fs.SetShadowColor, fs, 0.02, 0.01, 0.005, 0.96)
  end
end

-- Syncs leading-edge spark pip visibility & color cleanly: shown only on partial fills (6px .. trackW - 4px).
function BS.syncBarEdge(bar, fillW, trackW)
  local skin = bar and bar._ffBarSkin
  if not skin then return false end
  local fw = num(fillW, skin.fillTex and num(try(skin.fillTex.GetWidth, skin.fillTex), 0) or 0)
  local tw = num(trackW, 0)
  if tw <= 0 then
    local bw = safeSize(bar)
    tw = max(2, floor(bw - (skin.insetX or 3) * 2))
  end
  local fillShown = (skin.fillTex ~= nil) and (type(skin.fillTex.IsShown) ~= "function" or try(skin.fillTex.IsShown, skin.fillTex) ~= false)
  local fillAlpha = (skin.fillTex and type(skin.fillTex.GetAlpha) == "function") and num(try(skin.fillTex.GetAlpha, skin.fillTex), 1) or 1
  local showPip = fillShown and (fillAlpha >= 0.45) and (fw >= 6) and (fw <= (tw - 4))
  if skin.fillEdge then
    if showPip then skin.fillEdge:Show() else skin.fillEdge:Hide() end
  end
  if skin.fillEdgeGlow then
    if showPip then skin.fillEdgeGlow:Show() else skin.fillEdgeGlow:Hide() end
  end
  return showPip
end

-- Sets progress bar fill fraction (0..1), clipping UV cleanly and syncing the leading-edge spark pip.
function BS.setBarProgress(bar, frac, opts)
  local skin = bar and bar._ffBarSkin
  if not (skin and skin.fillTex) then return 0 end
  opts = type(opts) == "table" and opts or {}
  local p = clamp01(num(frac, 0))
  local bw = safeSize(bar)
  local tw = num(opts.trackW, max(2, floor(bw - (skin.insetX or 3) * 2)))
  if p <= 0 or opts.hide then
    skin.fillTex:SetWidth(0)
    skin.fillTex:Hide()
    BS.syncBarEdge(bar, 0, tw)
    return 0
  end
  local fw = max(2, min(tw, floor(tw * p + 0.5)))
  skin.fillTex:SetWidth(fw)
  try(skin.fillTex.SetTexCoord, skin.fillTex, 0, max(0.05, p), 0, 1)
  if opts.alpha ~= nil then
    skin.fillTex:SetAlpha(clamp01(num(opts.alpha, 1)))
  end
  skin.fillTex:Show()
  BS.syncBarEdge(bar, fw, tw)
  return fw
end

-- Updates fill / edge / trough / spark colors in-place on a skinned progress bar (zero texture leaks).
function BS.setBarStyle(bar, opts)
  local skin = bar and bar._ffBarSkin
  if not skin then return false end
  opts = type(opts) == "table" and opts or {}
  if opts.fillColor ~= nil then
    local fr, fg, fb, fa = tuneBarFillRGBA(opts.fillColor)
    skin._fillRGBA = { fr, fg, fb, fa }
    if skin.fillTex then
      skin.fillTex:SetVertexColor(fr, fg, fb, fa)
    end
    local sr = clamp01(fr * 0.55 + 0.62)
    local sg = clamp01(fg * 0.55 + 0.56)
    local sb = clamp01(fb * 0.55 + 0.36)
    if skin.fillEdge then
      paintSolid(skin.fillEdge, sr, sg, sb, 0.78)
    end
    if skin.fillEdgeGlow then
      skin.fillEdgeGlow:SetVertexColor(sr, sg, sb)
    end
  end
  if opts.edgeColor ~= nil then
    local er, eg, eb, ea = tuneEdgeRGBA(opts.edgeColor, true, false)
    skin._edgeRGBA = { er, eg, eb, ea }
    if skin.frameSlice then
      skin.frameSlice:SetTint(er, eg, eb, ea)
    end
  end
  if opts.troughColor ~= nil and skin.troughTex then
    local tr, tg, tb, ta = unpackRGBA(opts.troughColor, BS.DEFAULT_BAR_TROUGH)
    paintSolid(skin.troughTex, tr, tg, tb, ta)
  end
  if opts.sparkColor ~= nil then
    local sr, sg, sb = unpackRGBA(opts.sparkColor, { 1.00, 0.90, 0.56, 1 })
    if skin.fillEdge then paintSolid(skin.fillEdge, sr, sg, sb, 0.80) end
    if skin.fillEdgeGlow then skin.fillEdgeGlow:SetVertexColor(sr, sg, sb) end
  end
  return true
end

-- Skins any horizontal Skill Bar or Cast/Progress Bar with Classic Warcraft riveted beveled metalwork:
-- recessed carved trough + painted BarFill.tga + luminous leading-edge pip + 9-slice BarFrame.tga bezel
-- + crisp drop-shadowed OVERLAY label. Zero taint, zero idle OnUpdate.
function BS.skinBar(bar, fillTex, opts)
  if not bar then return nil end
  opts = type(opts) == "table" and opts or {}
  if bar._ffBarSkin then
    if opts.label then
      bar._ffBarSkin.label = opts.label
      styleCrispLabel(opts.label)
    end
    BS.setBarStyle(bar, opts)
    return bar._ffBarSkin
  end

  local insetX = floor(num(opts.insetX, 3))
  local insetY = floor(num(opts.insetY, 2))
  local bw, bh = safeSize(bar)

  local shadow
  if opts.shadow ~= false then
    shadow = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
    shadow:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 0)
    shadow:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -2)
    paintSolid(shadow, 0.01, 0.008, 0.006, 0.58)
  end

  -- Deep recessed dark trough carved into the panel
  local troughTex = bar:CreateTexture(nil, "BACKGROUND", nil, -7)
  troughTex:SetPoint("TOPLEFT", bar, "TOPLEFT", insetX, -insetY)
  troughTex:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -insetX, insetY)
  local tr, tg, tb, ta = unpackRGBA(opts.troughColor, BS.DEFAULT_BAR_TROUGH)
  paintSolid(troughTex, tr, tg, tb, ta)

  -- Top carved inner shadow & delicate bottom inner rim catchlight
  local troughShade = bar:CreateTexture(nil, "BACKGROUND", nil, -5)
  troughShade:SetPoint("TOPLEFT", bar, "TOPLEFT", insetX, -insetY)
  troughShade:SetPoint("TOPRIGHT", bar, "TOPRIGHT", -insetX, -insetY)
  troughShade:SetHeight(4)
  paintSolid(troughShade, 0.004, 0.003, 0.002, 0.66)

  local troughLip = bar:CreateTexture(nil, "BACKGROUND", nil, -5)
  troughLip:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", insetX, insetY)
  troughLip:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -insetX, insetY)
  troughLip:SetHeight(1)
  paintSolid(troughLip, 0.36, 0.28, 0.18, 0.24)

  -- Painterly BarFill.tga on fillTex (create one cleanly if caller omitted it)
  if not fillTex then
    fillTex = bar:CreateTexture(nil, "BACKGROUND", nil, -3)
    fillTex:SetWidth(0)
  else
    if type(fillTex.SetDrawLayer) == "function" then
      try(fillTex.SetDrawLayer, fillTex, "BACKGROUND", -3)
    end
  end
  fillTex:ClearAllPoints()
  fillTex:SetPoint("TOPLEFT", bar, "TOPLEFT", insetX, -insetY)
  fillTex:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", insetX, insetY)
  fillTex:SetTexture(BS.TEX_BAR_FILL)

  -- Subtle luminous leading-edge pip + soft additive spark anchored to RIGHT of fillTex
  local fillEdge = bar:CreateTexture(nil, "ARTWORK", nil, 1)
  fillEdge:SetPoint("TOPRIGHT", fillTex, "TOPRIGHT", 0, -1)
  fillEdge:SetPoint("BOTTOMRIGHT", fillTex, "BOTTOMRIGHT", 0, 1)
  fillEdge:SetWidth(2)
  paintSolid(fillEdge, 1.00, 0.92, 0.62, 0.92)
  fillEdge:Hide()

  local fillEdgeGlow = bar:CreateTexture(nil, "ARTWORK", nil, 2)
  fillEdgeGlow:SetPoint("CENTER", fillTex, "RIGHT", 0, 0)
  fillEdgeGlow:SetSize(16, max(12, (bh > 0 and bh or 24) - 2))
  fillEdgeGlow:SetTexture(BS.TEX_CLOSE_GLOW)
  try(fillEdgeGlow.SetBlendMode, fillEdgeGlow, "ADD")
  fillEdgeGlow:SetVertexColor(1.00, 0.86, 0.48)
  fillEdgeGlow:SetAlpha(0.38)
  fillEdgeGlow:Hide()

  -- 9-slice riveted antique-bronze/forged-metal BarFrame.tga perimeter (256x32; 20px caps, 6px rails)
  local frameSlice = BS.makeNineSlice(
    bar, BS.TEX_BAR_FRAME, "ARTWORK", 4,
    20 / 256, 236 / 256, 6 / 32, 26 / 32,
    16, 5, true, 0.66
  )

  local label = opts.label or bar.label or bar.labelText
  styleCrispLabel(label)

  local skin = {
    kind = "bar",
    bar = bar,
    shadow = shadow,
    troughTex = troughTex,
    troughShade = troughShade,
    troughLip = troughLip,
    fillTex = fillTex,
    fillEdge = fillEdge,
    fillEdgeGlow = fillEdgeGlow,
    frameSlice = frameSlice,
    label = label,
    insetX = insetX,
    insetY = insetY,
  }
  function skin:GetTrackWidth()
    local w = safeSize(self.bar)
    return max(2, floor(w - self.insetX * 2))
  end
  function skin:SetProgress(frac, pOpts)
    return BS.setBarProgress(self.bar, frac, pOpts)
  end
  function skin:SyncEdge(fw, tw)
    return BS.syncBarEdge(self.bar, fw, tw)
  end
  function skin:SetStyle(sOpts)
    return BS.setBarStyle(self.bar, sOpts)
  end

  bar._ffBarSkin = skin
  BS.setBarStyle(bar, {
    fillColor = opts.fillColor or BS.DEFAULT_BAR_FILL,
    edgeColor = opts.edgeColor or BS.DEFAULT_EDGE,
    sparkColor = opts.sparkColor,
  })
  BS.syncBarEdge(bar)
  return skin
end


-- --------------------------------------- Classic Warcraft Recessed Plaque Skin --
-- Updates colors in-place on a skinned plaque (session counter, craft toast, status badge).
function BS.setPlaqueStyle(frame, style)
  local skin = frame and frame._ffPlaqueSkin
  if not skin then return false end
  if type(style) == "table" then
    skin.style = style
  end
  local st = skin.style or {}
  local fr, fg, fb, fa = tunePlaqueFillRGBA(st.fill or BS.DEFAULT_PLAQUE_FILL)
  skin._fillRGBA = { fr, fg, fb, fa }
  if skin.fillTex then
    skin.fillTex:SetVertexColor(fr, fg, fb, fa)
  end
  local er, eg, eb, ea = tuneEdgeRGBA(st.edge or BS.DEFAULT_PLAQUE_EDGE, true, false)
  skin._edgeRGBA = { er, eg, eb, ea }
  if skin.frameSlice then
    skin.frameSlice:SetTint(er, eg, eb, ea)
  end
  if skin.label and type(st.text) == "table" then
    skin.label:SetTextColor(st.text[1], st.text[2], st.text[3])
  end
  return true
end

-- Updates plaque text, optional style, and auto-sizes width cleanly with generous rivet clearance.
function BS.setPlaqueText(frame, text, style, opts)
  local skin = frame and frame._ffPlaqueSkin
  if not skin then return 0 end
  opts = type(opts) == "table" and opts or {}
  local txt = tostring(text or "")
  if skin.label then
    skin.label:SetText(txt)
  end
  if type(style) == "table" then
    BS.setPlaqueStyle(frame, style)
  end
  local fixedW = opts.fixedWidth
  if fixedW == nil then fixedW = skin.fixedWidth end
  if fixedW then
    local curW = safeSize(frame)
    return curW
  end
  local padX = num(opts.padX, skin.padX or 28)
  local minW = num(opts.minW, skin.minW or 60)
  local maxW = num(opts.maxW, skin.maxW or 320)
  local measured = skin.label and num(try(skin.label.GetStringWidth, skin.label), 0) or 0
  local approx = #txt * 6.0
  local wantW = max(minW, min(maxW, floor(max(measured, approx) + padX + 0.5)))
  frame:SetWidth(wantW)
  local _, fh = safeSize(frame)
  if skin.frameSlice then
    skin.frameSlice:Layout(wantW, fh)
  end
  return wantW
end

-- Skins session counter badges, floating craft toasts, and inset status plaques with riveted
-- BtnPillFrame.tga 9-slice metalwork + dark recessed engraved BtnFill.tga interior + crisp OVERLAY text.
function BS.skinPlaque(frame, opts)
  if not frame then return nil end
  opts = type(opts) == "table" and opts or {}
  if frame._ffPlaqueSkin then
    if opts.label then
      frame._ffPlaqueSkin.label = opts.label
      styleCrispLabel(opts.label)
    end
    if opts.padX ~= nil then frame._ffPlaqueSkin.padX = num(opts.padX, 28) end
    if opts.minW ~= nil then frame._ffPlaqueSkin.minW = num(opts.minW, 60) end
    if opts.maxW ~= nil then frame._ffPlaqueSkin.maxW = num(opts.maxW, 320) end
    if opts.fixedWidth ~= nil then frame._ffPlaqueSkin.fixedWidth = opts.fixedWidth and true or false end
    BS.setPlaqueStyle(frame, opts)
    if opts.text ~= nil and type(opts.text) == "string" then
      BS.setPlaqueText(frame, opts.text)
    end
    return frame._ffPlaqueSkin
  end

  local inset = floor(num(opts.inset, 2))
  local shadow
  if opts.shadow ~= false then
    shadow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    shadow:SetPoint("TOPLEFT", frame, "TOPLEFT", -1, 0)
    shadow:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 1, -2)
    paintSolid(shadow, 0.01, 0.008, 0.006, 0.56)
  end

  -- Dark beveled recessed interior using BtnFill.tga + engraved top recess shadow
  local fillTex = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
  fillTex:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
  fillTex:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
  fillTex:SetTexture(BS.TEX_FILL)

  local recessTop = frame:CreateTexture(nil, "BACKGROUND", nil, -4)
  recessTop:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
  recessTop:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -inset, -inset)
  recessTop:SetHeight(2)
  paintSolid(recessTop, 0.005, 0.004, 0.003, 0.64)

  local recessBot = frame:CreateTexture(nil, "BACKGROUND", nil, -4)
  recessBot:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", inset, inset)
  recessBot:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
  recessBot:SetHeight(1)
  paintSolid(recessBot, 0.42, 0.32, 0.18, 0.24)

  -- Riveted BtnPillFrame.tga 9-slice perimeter (128x48; 14px corners)
  local frameSlice = BS.makeNineSlice(
    frame, BS.TEX_PILL, "ARTWORK", 2,
    14 / 128, 114 / 128, 14 / 48, 34 / 48,
    7, 7, true, 0.38
  )

  local label = opts.label or frame.label or frame.labelText
  styleCrispLabel(label)

  local textColor = type(opts.textColor) == "table" and opts.textColor or (type(opts.text) == "table" and opts.text or BS.DEFAULT_PLAQUE_TEXT)
  local skin = {
    kind = "plaque",
    frame = frame,
    shadow = shadow,
    fillTex = fillTex,
    recessTop = recessTop,
    recessBot = recessBot,
    frameSlice = frameSlice,
    label = label,
    padX = num(opts.padX, 28),
    minW = num(opts.minW, 60),
    maxW = num(opts.maxW, 320),
    fixedWidth = opts.fixedWidth and true or false,
    style = {
      fill = opts.fill or BS.DEFAULT_PLAQUE_FILL,
      edge = opts.edge or BS.DEFAULT_PLAQUE_EDGE,
      text = textColor,
    },
  }
  function skin:SetStyle(st)
    return BS.setPlaqueStyle(self.frame, st)
  end
  function skin:SetText(txt, st, tOpts)
    return BS.setPlaqueText(self.frame, txt, st, tOpts)
  end

  frame._ffPlaqueSkin = skin
  frame.bg = fillTex
  BS.setPlaqueStyle(frame, skin.style)
  if type(opts.text) == "string" then
    BS.setPlaqueText(frame, opts.text)
  end
  return skin
end


-- -------------------------------------------------- Split-Spine Background --
-- Keeps painted header bars/clasps centered while aligning the lower vertical
-- divider spine cleanly to the gutter between widened leftWell & rightWell.
-- Always returns the top slice first (assigned to w.bgTex) so GetTexture() stays intact.
function BS.paintSplitBg(f, texPath, opts)
  if not (f and texPath) then return nil end
  opts = type(opts) == "table" and opts or {}
  local splitV = num(opts.splitV, 0.30)
  local topH = floor(num(opts.topH, 0))
  local fw, fh = safeSize(f)
  if topH <= 0 then topH = floor(fh * splitV + 0.5) end

  local function mk(u0, u1, v0, v1)
    local t = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    t:SetTexture(texPath)
    t:SetTexCoord(u0, u1, v0, v1)
    return t
  end

  local top = mk(0, 1, 0, splitV)
  top:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  top:SetHeight(topH)

  local pieces = { top }
  if opts.mode == "split5" then
    local botV = num(opts.botV, 1)
    local botH = (botV < 0.999) and floor(num(opts.botH, fh * (1 - botV) + 0.5)) or 0
    local uL = num(opts.uLeftBorder, 0.08)
    local uS0 = num(opts.uSpine0, 0.36)
    local uS1 = num(opts.uSpine1, 0.43)
    local uR = num(opts.uRightBorder, 0.92)
    local xL = floor(num(opts.leftBorderW, fw * uL))
    local xS0 = floor(num(opts.spineX0, fw * 0.45))
    local xS1 = floor(num(opts.spineX1, fw * 0.50))
    local xR = floor(num(opts.rightBorderW, fw * (1 - uR)))
    local cols = {
      { 0,   uL,  0,        xL },
      { uL,  uS0, xL,       xS0 },
      { uS0, uS1, xS0,      xS1 },
      { uS1, uR,  xS1,      fw - xR },
      { uR,  1,   fw - xR,  fw },
    }
    for _, c in ipairs(cols) do
      local t = mk(c[1], c[2], splitV, botV)
      t:SetPoint("TOPLEFT", f, "TOPLEFT", c[3], -topH)
      t:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", c[4], botH)
      pieces[#pieces + 1] = t
    end
    if botH > 0 then
      -- Bottom rail uses the same symmetric 5-column horizontal mapping so bottom corner plates never distort
      for _, c in ipairs(cols) do
        local bt = mk(c[1], c[2], botV, 1)
        bt:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", c[3], 0)
        bt:SetPoint("TOPRIGHT", f, "BOTTOMLEFT", c[4], botH)
        pieces[#pieces + 1] = bt
      end
    end
  else
    local srcU = num(opts.srcSplitU, 0.41)
    local destX = floor(num(opts.destSplitX, fw * 0.48))
    local left = mk(0, srcU, splitV, 1)
    left:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -topH)
    left:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", destX, 0)
    local right = mk(srcU, 1, splitV, 1)
    right:SetPoint("TOPLEFT", f, "TOPLEFT", destX, -topH)
    right:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    pieces[#pieces + 1] = left
    pieces[#pieces + 1] = right
  end

  f._ffBgSlices = pieces
  return top, pieces
end

-- ------------------------------------------- Live Item Cache & Async Loader --
local function isSecretVal(v)
  if v == nil then return false end
  if type(ns.secret) == "function" then
    local ok, res = pcall(ns.secret, v)
    if ok and res then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, res = pcall(issecretvalue, v)
    if ok and res then return true end
  end
  return false
end

local function cleanStr(v)
  if isSecretVal(v) or type(v) ~= "string" then return "" end
  return v
end

local function isPlaceholderName(s)
  if type(s) ~= "string" or s == "" then return true end
  if s:match("^Item%s+%d+$") ~= nil then return true end
  if s:match("^Reagent%s+%d+$") ~= nil then return true end
  return false
end

local function isPlaceholderIcon(ic)
  if ic == nil or isSecretVal(ic) then return true end
  if ic == "" or ic == 0 or ic == 134400 then return true end
  if x.QUESTION_ICON and ic == x.QUESTION_ICON then return true end
  return false
end

local itemPending = {}
local itemListeners = {}
local itemNotifyQueued = false
BS._itemPending = itemPending

local function fireItemListeners()
  itemNotifyQueued = false
  for _, fn in pairs(itemListeners) do
    if type(fn) == "function" then pcall(fn) end
  end
end

function BS.onItemInfo(key, fn)
  if key == nil then return end
  itemListeners[key] = type(fn) == "function" and fn or nil
end

-- Resolves live item name & icon cleanly, queuing C_Item.RequestLoadItemDataByID
-- whenever an item is not yet in the client cache so open crafting panels auto-refresh.
-- Resolution order:
--   1. Non-placeholder liveName / liveIcon already returned by GetTradeSkillReagentInfo / GetCraftReagentInfo
--   2. GetItemInfo(itemID) / C_Item.GetItemInfo(itemID)
--   3. C_Item.GetItemNameByID & C_Item.GetItemIconByID / GetItemIcon / GetItemInfoInstant
--   4. Known fallback map (ns.tithe.itemName + caller's fallbackName / fallbackIcon)
function BS.itemInfo(itemID, fallbackName, fallbackIcon, liveName, liveIcon)
  local id = (not isSecretVal(itemID)) and tonumber(itemID) or nil
  local name = cleanStr(liveName)
  if isPlaceholderName(name) then name = "" end
  local icon = (not isPlaceholderIcon(liveIcon)) and liveIcon or nil
  local link, quality, ilvl, reqLv = "", 1, 0, 0
  local hasLiveName = (name ~= "")
  local hasLiveIcon = (icon ~= nil)

  if id then
    -- 2. GetItemInfo / C_Item.GetItemInfo
    local getInfo = (type(C_Item) == "table" and C_Item.GetItemInfo) or GetItemInfo
    if type(getInfo) == "function" then
      local gn, gl, gq, gi, gr, _, _, _, _, gic = try(getInfo, id)
      local cgn = cleanStr(gn)
      if not hasLiveName and not isPlaceholderName(cgn) then
        name = cgn
        hasLiveName = true
      end
      if not hasLiveIcon and not isPlaceholderIcon(gic) then
        icon = gic
        hasLiveIcon = true
      end
      local cgl = cleanStr(gl)
      if cgl ~= "" then link = cgl end
      if not isSecretVal(gq) and type(gq) == "number" then quality = gq end
      if not isSecretVal(gi) and type(gi) == "number" then ilvl = gi end
      if not isSecretVal(gr) and type(gr) == "number" then reqLv = gr end
    end

    -- 3. Synchronous WoW 12.0 C_Item.GetItemNameByID / GetItemIconByID / GetItemIcon / GetItemInfoInstant
    if not hasLiveName and type(C_Item) == "table" and type(C_Item.GetItemNameByID) == "function" then
      local sn = cleanStr(try(C_Item.GetItemNameByID, id))
      if not isPlaceholderName(sn) then
        name = sn
        hasLiveName = true
      end
    end
    if not hasLiveIcon then
      if type(C_Item) == "table" and type(C_Item.GetItemIconByID) == "function" then
        local sic = try(C_Item.GetItemIconByID, id)
        if not isPlaceholderIcon(sic) then icon = sic; hasLiveIcon = true end
      end
      if not hasLiveIcon and type(GetItemIcon) == "function" then
        local gic = try(GetItemIcon, id)
        if not isPlaceholderIcon(gic) then icon = gic; hasLiveIcon = true end
      end
      if not hasLiveIcon then
        local getInst = (type(C_Item) == "table" and C_Item.GetItemInfoInstant) or GetItemInfoInstant
        if type(getInst) == "function" then
          local _, _, _, _, instIcon = try(getInst, id)
          if not isPlaceholderIcon(instIcon) then icon = instIcon; hasLiveIcon = true end
        end
      end
    end

    -- If live name or icon is still missing, request async load from server
    if not hasLiveName or not hasLiveIcon then
      itemPending[id] = true
      if type(C_Item) == "table" and type(C_Item.RequestLoadItemDataByID) == "function" then
        try(C_Item.RequestLoadItemDataByID, id)
      end
    end

    -- 4. Known fallback map (ns.tithe.itemName + caller fallbackName/fallbackIcon)
    if not hasLiveName and type(ns.tithe) == "table" and type(ns.tithe.itemName) == "function" then
      local tn = cleanStr(try(ns.tithe.itemName, id))
      if not isPlaceholderName(tn) then name = tn end
    end
  end

  if name == "" then
    local fb = cleanStr(fallbackName)
    if fb ~= "" then
      name = fb
    elseif id then
      name = "Item " .. tostring(id)
    end
  end
  if not icon then
    if not isPlaceholderIcon(fallbackIcon) then
      icon = fallbackIcon
    else
      icon = x.QUESTION_ICON
    end
  end

  return name, icon, link, quality, ilvl, reqLv, (id ~= nil and itemPending[id] == true)
end

local itemEvFrame = CreateFrame and CreateFrame("Frame") or nil
BS.itemEventFrame = itemEvFrame
if itemEvFrame then
  pcall(itemEvFrame.RegisterEvent, itemEvFrame, "GET_ITEM_INFO_RECEIVED")
  itemEvFrame:SetScript("OnEvent", function(_, event, itemID, success)
    if event ~= "GET_ITEM_INFO_RECEIVED" then return end
    if isSecretVal(itemID) or type(itemID) ~= "number" then return end
    if not itemPending[itemID] then return end
    itemPending[itemID] = nil
    if success == false then return end
    if not itemNotifyQueued then
      itemNotifyQueued = true
      if type(after) == "function" then
        after(0.05, fireItemListeners)
      else
        fireItemListeners()
      end
    end
  end)
end

-- ------------------------------------------- Themed Open/Close Panel SFX --
BS.PANEL_SOUNDS = {
  enchanting     = { open = { "IG_SPELLBOOK_OPEN", 829 },      close = { "IG_SPELLBOOK_CLOSE", 830 } },
  alchemy        = { open = { "IG_ABILITY_OPEN", 836 },        close = { "IG_ABILITY_CLOSE", 837 } },
  blacksmithing  = { open = { "IG_CHARACTER_INFO_OPEN", 839 }, close = { "IG_CHARACTER_INFO_CLOSE", 840 } },
  smelting       = { open = { "IG_CHARACTER_INFO_OPEN", 839 }, close = { "IG_CHARACTER_INFO_CLOSE", 840 } },
  tailoring      = { open = { "IG_QUEST_LOG_OPEN", 844 },      close = { "IG_QUEST_LOG_CLOSE", 845 } },
  firstaid       = { open = { "IG_QUEST_LOG_OPEN", 844 },      close = { "IG_QUEST_LOG_CLOSE", 845 } },
  leatherworking = { open = { "IG_BACKPACK_OPEN", 862 },       close = { "IG_BACKPACK_CLOSE", 863 } },
  cooking        = { open = { "IG_BACKPACK_OPEN", 862 },       close = { "IG_BACKPACK_CLOSE", 863 } },
  engineering    = { open = { "IG_MAINMENU_OPTION", 852 },     close = { "IG_MAINMENU_CLOSE", 851 } },
  fishing        = { open = { "IG_BACKPACK_OPEN", 862 },       close = { "IG_BACKPACK_CLOSE", 863 } },
}

local soundStamp = {}

function BS.playPanelSound(kind, isOpen)
  local k = type(kind) == "string" and kind:lower() or ""
  local spec = BS.PANEL_SOUNDS[k]
  if not spec then return nil end
  local dir = isOpen and "open" or "close"
  local pair = spec[dir]
  if not pair then return nil end
  local now = num(try(GetTime), 0)
  local stampKey = k .. ":" .. dir
  local prev = soundStamp[stampKey]
  if prev and now >= prev and (now - prev) < 0.12 then
    return nil
  end
  soundStamp[stampKey] = now
  if ui and type(ui.gameSound) == "function" then
    return ui.gameSound(pair[1], nil, pair[2])
  end
  local kit = (type(SOUNDKIT) == "table" and SOUNDKIT[pair[1]]) or pair[2]
  if kit then try(PlaySound, kit, "SFX") end
  return kit
end

-- ------------------------------------------- ~0.24s Panel Opening Animation --
-- Smooth damped spring scale (0.86 -> 1.02 -> 1.00) + alpha (0 -> 1) + topper sign nod
-- + hanging dangle follow-through sway + warm crest glint. Runs on its own lightweight child
-- driver so module animFrames stay untouched, and guarantees 0 idle CPU on settle or OnHide.
local function settleOpenAnim(frame)
  local st = frame and frame._ffOpenAnim
  if not st then return end
  st.active = false
  st.seq = (st.seq or 0) + 1
  if st.driver then st.driver:SetScript("OnUpdate", nil) end
  try(frame.SetScale, frame, 1.0)
  try(frame.SetAlpha, frame, 1.0)
  local o = st.opts or {}
  if o.signWrap and o.signBase and (not o.isSignBusy or not o.isSignBusy()) then
    o.signWrap:ClearAllPoints()
    o.signWrap:SetPoint(o.signBase[1], o.signBase[2], o.signBase[3], o.signBase[4], o.signBase[5])
    if o.signTex then try(o.signTex.SetRotation, o.signTex, 0) end
  end
  if o.dangleWrap and o.dangleBase and (not o.isDangleBusy or not o.isDangleBusy()) then
    o.dangleWrap:ClearAllPoints()
    o.dangleWrap:SetPoint(o.dangleBase[1], o.dangleBase[2], o.dangleBase[3], o.dangleBase[4], o.dangleBase[5])
    if o.dangleTex then try(o.dangleTex.SetRotation, o.dangleTex, 0) end
  end
  if o.crestGlow and (not o.isCrestBusy or not o.isCrestBusy()) then
    o.crestGlow:SetAlpha(0)
    o.crestGlow:Hide()
  end
  if BS.syncSecureOverlays then
    pcall(BS.syncSecureOverlays, frame)
  end
end

local function applyOpenFrame(frame, st)
  local u = clamp01(st.t / max(0.05, st.dur))
  local C = ui and ui.curves
  local outBack = (C and C.outBack) and C.outBack(u, 2.35) or (1 + 3.35 * (u - 1) ^ 3 + 2.35 * (u - 1) ^ 2)
  local outCubic = (C and C.outCubic) and C.outCubic(clamp01(u / 0.75)) or (1 - (1 - clamp01(u / 0.75)) ^ 3)
  local scale = 0.86 + 0.14 * outBack
  try(frame.SetScale, frame, scale)
  try(frame.SetAlpha, frame, outCubic)

  local o = st.opts or {}
  if o.signWrap and o.signBase and (not o.isSignBusy or not o.isSignBusy()) then
    -- Playful settling nod (-6px -> +2px -> 0px) + gentle ~3 deg rock
    local dy = -6.0 * (1 - u) * cos(u * pi * 1.45) * exp(-1.8 * u)
    local rot = 0.054 * sin(u * pi * 2.0) * (1 - u)
    o.signWrap:ClearAllPoints()
    o.signWrap:SetPoint(o.signBase[1], o.signBase[2], o.signBase[3], o.signBase[4], o.signBase[5] + dy)
    if o.signTex then try(o.signTex.SetRotation, o.signTex, rot) end
  end
  if o.dangleWrap and o.dangleBase and (not o.isDangleBusy or not o.isDangleBusy()) then
    -- Follow-through pendulum sway settling cleanly to rest
    local decay = exp(-2.6 * u) * (1 - u)
    local sw = sin(u * pi * 2.5) * decay
    o.dangleWrap:ClearAllPoints()
    o.dangleWrap:SetPoint(o.dangleBase[1], o.dangleBase[2], o.dangleBase[3], o.dangleBase[4] + 4.4 * sw, o.dangleBase[5])
    if o.dangleTex then try(o.dangleTex.SetRotation, o.dangleTex, 0.085 * sw) end
  end
  if o.crestGlow and (not o.isCrestBusy or not o.isCrestBusy()) then
    local ga = sin(u * pi) * 0.72
    if ga > 0.02 then
      o.crestGlow:SetAlpha(ga)
      o.crestGlow:Show()
    else
      o.crestGlow:SetAlpha(0)
      o.crestGlow:Hide()
    end
  end
end

function BS.stepOpenAnim(frame, dt)
  local st = frame and frame._ffOpenAnim
  if not (st and st.active) then return false end
  if not frame:IsShown() then
    settleOpenAnim(frame)
    return false
  end
  st.t = st.t + max(num(dt, 0), 0)
  if st.t >= st.dur then
    settleOpenAnim(frame)
    return false
  end
  applyOpenFrame(frame, st)
  return true
end

function BS.stopOpenAnim(frame)
  settleOpenAnim(frame)
end

function BS.playOpenAnim(frame, opts)
  if not frame then return false end
  local st = frame._ffOpenAnim
  if not st then
    local driver = x.newFrame("Frame", nil, frame)
    if driver then driver:EnableMouse(false) end
    st = { driver = driver, seq = 0, active = false }
    frame._ffOpenAnim = st
    if type(frame.HookScript) == "function" then
      pcall(frame.HookScript, frame, "OnHide", function(self)
        settleOpenAnim(self)
      end)
    end
  end
  st.opts = type(opts) == "table" and opts or {}
  st.dur = max(0.08, num(st.opts.dur, 0.24))
  st.t = 0
  st.active = true
  st.seq = (st.seq or 0) + 1
  local seq = st.seq

  applyOpenFrame(frame, st)

  if st.driver then
    st.driver:SetScript("OnUpdate", function(_, dt)
      BS.stepOpenAnim(frame, min(max(num(dt, 0), 0), 0.05))
    end)
  end
  -- Safety settle so frames always land at exact rest even if client ticks timers without OnUpdate
  if type(after) == "function" then
    after(st.dur + 0.08, function()
      if st.active and st.seq == seq then
        settleOpenAnim(frame)
      end
    end)
  end
  return true
end

-- --------------------------------- Combat-Safe UIParent Secure Overlay Engine --
-- In WoW, ANY window holding a SecureActionButtonTemplate child (or with one anchored to it
-- or its descendants) inherits combat lockdown protection — blocking both :Hide() and :StartMoving()
-- during combat. This shared engine keeps every custom window 100% free of protected descendants
-- by floating transparent UIParent-parented, UIParent-coordinate-aligned SecureActionButtonTemplate
-- click-catchers strictly out of combat, hiding them cleanly on PLAYER_REGEN_DISABLED, and
-- re-creating/re-aligning them on PLAYER_REGEN_ENABLED. Zero taint, zero UISpecialFrames, zero idle OnUpdate.
local secHosts = {}
local secHostHooked = {}
local secDragHooked = {}
local secByVisual = {}
local secEnteringCombat = false

local function secInLockdown()
  if type(InCombatLockdown) == "function" then
    local ok, res = pcall(InCombatLockdown)
    if ok and res then return true end
  end
  return false
end

local function secIsCombat()
  return secEnteringCombat or secInLockdown()
end

local function isFrameVisible(f)
  if not f then return false end
  if type(f.IsShown) == "function" and not f:IsShown() then return false end
  if type(f.IsVisible) == "function" and not f:IsVisible() then return false end
  return true
end

local function mirrorOverlayFields(ov, visualBtn, opts)
  if not (ov and visualBtn) then return end
  ov._visualBtn = visualBtn
  ov._ffBtnSkin = visualBtn._ffBtnSkin
  if type(opts.mirrorFields) == "table" then
    for _, key in ipairs(opts.mirrorFields) do
      if visualBtn[key] ~= nil then
        ov[key] = visualBtn[key]
      end
    end
  end
end

local function applyPendingAttrs(rec)
  if not (rec and rec.ov and rec.attrsDirty) then return end
  if secInLockdown() then return end
  for k, v in pairs(rec.attrs) do
    try(rec.ov.SetAttribute, rec.ov, k, v)
  end
  rec.attrsDirty = false
end

local function ensureOverlay(rec)
  if not rec then return nil end
  if rec.ov then return rec.ov end
  if secIsCombat() then return nil end
  local opts = rec.opts
  local visualBtn = rec.visualBtn
  local hostWin = rec.hostWin
  local ov = x.newFrame("Button", rec.globalName, UIParent, "SecureActionButtonTemplate")
  if not ov then return nil end
  ov:Hide()
  try(ov.EnableMouse, ov, true)

  local clicks = opts.clicks
  if type(clicks) == "table" then
    try(ov.RegisterForClicks, ov, clicks[1], clicks[2], clicks[3], clicks[4])
  else
    try(ov.RegisterForClicks, ov, clicks or "AnyUp")
  end
  if opts.useOnKeyDown ~= true then
    try(ov.SetAttribute, ov, "useOnKeyDown", false)
  end

  for k, v in pairs(rec.attrs) do
    try(ov.SetAttribute, ov, k, v)
  end
  rec.attrsDirty = false

  -- Forward hover highlight, tooltip scripts, and 1px tactile press-in to the visual button
  ov:SetScript("OnEnter", function()
    try(visualBtn.LockHighlight, visualBtn)
    local fn = visualBtn.GetScript and visualBtn:GetScript("OnEnter")
    if type(fn) == "function" then pcall(fn, visualBtn) end
  end)
  ov:SetScript("OnLeave", function()
    setPressedVisual(visualBtn, visualBtn._ffBtnSkin, false)
    try(visualBtn.UnlockHighlight, visualBtn)
    local fn = visualBtn.GetScript and visualBtn:GetScript("OnLeave")
    if type(fn) == "function" then pcall(fn, visualBtn) end
  end)
  ov:SetScript("OnMouseDown", function()
    setPressedVisual(visualBtn, visualBtn._ffBtnSkin, true)
  end)
  ov:SetScript("OnMouseUp", function()
    setPressedVisual(visualBtn, visualBtn._ffBtnSkin, false)
  end)
  ov:SetScript("OnHide", function()
    setPressedVisual(visualBtn, visualBtn._ffBtnSkin, false)
    try(visualBtn.UnlockHighlight, visualBtn)
  end)

  if type(opts.preClick) == "function" then
    ov:SetScript("PreClick", function(self, button, down)
      opts.preClick(self, button, down)
    end)
  end
  if type(opts.postClick) == "function" then
    ov:SetScript("PostClick", function(self, button, down)
      opts.postClick(self, button, down)
    end)
  end

  if opts.mirrorText then
    ov.SetText = function(_, txt)
      if type(visualBtn.SetText) == "function" then
        return try(visualBtn.SetText, visualBtn, txt)
      end
    end
    ov.GetText = function()
      if type(visualBtn.GetText) == "function" then
        return try(visualBtn.GetText, visualBtn)
      end
      return ""
    end
  end

  ov._hostWin = hostWin
  visualBtn._secureOverlay = ov
  mirrorOverlayFields(ov, visualBtn, opts)

  local vw, vh = safeSize(visualBtn)
  if vw > 0 and vh > 0 then
    ov:SetSize(vw, vh)
  end

  rec.ov = ov
  if type(opts.onCreated) == "function" then
    pcall(opts.onCreated, ov, visualBtn)
  end
  return ov
end

local function syncOverlayRec(rec)
  if not rec then return end
  if secInLockdown() then return end
  local opts = rec.opts
  local visualBtn = rec.visualBtn
  local hostWin = rec.hostWin

  if secEnteringCombat then
    local ov = rec.ov
    if ov then
      setPressedVisual(visualBtn, visualBtn._ffBtnSkin, false)
      try(visualBtn.UnlockHighlight, visualBtn)
      if opts.clearMacroOnCombat then
        try(ov.SetAttribute, ov, "macrotext", "")
      end
      if ov:IsShown() then
        try(ov.Hide, ov)
      end
      ov._ffOvAt = nil
    end
    return
  end

  local ov = rec.ov or ensureOverlay(rec)
  if not ov then return end
  mirrorOverlayFields(ov, visualBtn, opts)
  applyPendingAttrs(rec)

  local hostUp = isFrameVisible(hostWin)
  local visUp = isFrameVisible(visualBtn)
  local en = isButtonEnabled(visualBtn, visualBtn._ffBtnSkin)
  local extraOk = true
  if type(opts.shouldShow) == "function" then
    local ok, res = pcall(opts.shouldShow, hostWin, visualBtn, ov)
    extraOk = ok and (res and true or false)
  end
  local want = hostUp and visUp and (opts.showWhenDisabled or en) and extraOk

  if type(ov.SetEnabled) == "function" then
    try(ov.SetEnabled, ov, en)
  end

  local strata = opts.strata or "DIALOG"
  local hostLvl = num(try(hostWin.GetFrameLevel, hostWin), 1)
  local visLvl = num(try(visualBtn.GetFrameLevel, visualBtn), 1)
  local lvl = opts.level or max(10, hostLvl + 20, visLvl + 10)
  try(ov.SetFrameStrata, ov, strata)
  try(ov.SetFrameLevel, ov, lvl)

  if hostUp and visUp then
    local cx, cy = try(visualBtn.GetCenter, visualBtn)
    local w, h = safeSize(visualBtn)
    if cx and cy and w > 0 and h > 0 then
      local vScale = num(try(visualBtn.GetEffectiveScale, visualBtn), 1)
      local uScale = num(try(UIParent.GetEffectiveScale, UIParent), 1)
      if uScale <= 0 then uScale = 1 end
      local ratio = vScale / uScale
      local px, py = cx * ratio, cy * ratio
      local pw, ph = w * ratio, h * ratio
      local at = floor(px + 0.5) .. ":" .. floor(py + 0.5) .. ":" .. floor(pw + 0.5) .. ":" .. floor(ph + 0.5)
      if ov._ffOvAt ~= at then
        ov._ffOvAt = at
        ov:ClearAllPoints()
        ov:SetSize(pw, ph)
        ov:SetPoint("CENTER", UIParent, "BOTTOMLEFT", px, py)
      end
    elseif w > 0 and h > 0 then
      ov:SetSize(w, h)
    end
  end

  if want then
    if not ov:IsShown() then
      try(ov.Show, ov)
    end
  else
    if ov:IsShown() then
      setPressedVisual(visualBtn, visualBtn._ffBtnSkin, false)
      try(visualBtn.UnlockHighlight, visualBtn)
      try(ov.Hide, ov)
    end
  end
end

-- Syncs all secure overlays registered for hostWin (or every registered window when hostWin is nil).
function BS.syncSecureOverlays(hostWin)
  if secInLockdown() then return end
  if hostWin then
    local list = secHosts[hostWin]
    if not list then return end
    for _, rec in ipairs(list) do
      syncOverlayRec(rec)
    end
    return
  end
  for _, list in pairs(secHosts) do
    for _, rec in ipairs(list) do
      syncOverlayRec(rec)
    end
  end
end

function BS.getSecureOverlay(visualBtn)
  local rec = visualBtn and secByVisual[visualBtn]
  return rec and rec.ov or nil
end

-- Attaches a UIParent-parented, UIParent-coordinate-positioned SecureActionButtonTemplate overlay
-- over a normal visual button inside hostWin so hostWin stays 100% free of protected descendants.
function BS.attachSecureOverlay(hostWin, visualBtn, globalName, opts)
  if not (hostWin and visualBtn) then return nil end
  opts = type(opts) == "table" and opts or {}

  local existing = secByVisual[visualBtn]
  if existing then
    BS.syncSecureOverlays(hostWin)
    return existing.ov, existing
  end

  local attrs = {}
  if type(opts.attrs) == "table" then
    for k, v in pairs(opts.attrs) do attrs[k] = v end
  end

  local rec = {
    hostWin = hostWin,
    visualBtn = visualBtn,
    globalName = globalName,
    opts = opts,
    attrs = attrs,
    attrsDirty = false,
    ov = nil,
  }
  secByVisual[visualBtn] = rec
  if not secHosts[hostWin] then secHosts[hostWin] = {} end
  secHosts[hostWin][#secHosts[hostWin] + 1] = rec

  -- Forward SetAttribute / GetAttribute on visualBtn transparently to the UIParent overlay
  visualBtn.SetAttribute = function(_, k, v)
    rec.attrs[k] = v
    if rec.ov and not secInLockdown() then
      try(rec.ov.SetAttribute, rec.ov, k, v)
    else
      rec.attrsDirty = true
    end
  end
  visualBtn.GetAttribute = function(_, k)
    if rec.ov and type(rec.ov.GetAttribute) == "function" then
      local v = rec.ov:GetAttribute(k)
      if v ~= nil then return v end
    end
    return rec.attrs[k]
  end

  -- Combat fallback click on the visual button (runs when overlay is hidden during combat)
  if type(opts.onCombatClick) == "function" then
    local hookOrSet = visualBtn.HookScript or visualBtn.SetScript
    pcall(hookOrSet, visualBtn, "OnClick", function(self, button, down)
      pcall(opts.onCombatClick, self, button, down)
    end)
  end

  -- Hook visualBtn show/hide so overlay visibility tracks it automatically
  if type(visualBtn.HookScript) == "function" then
    local function syncVis() pcall(BS.syncSecureOverlays, hostWin) end
    pcall(visualBtn.HookScript, visualBtn, "OnShow", syncVis)
    pcall(visualBtn.HookScript, visualBtn, "OnHide", syncVis)
  end

  -- Hook hostWin lifecycle once (HookScript ONLY, never SetScript!)
  if not secHostHooked[hostWin] and type(hostWin.HookScript) == "function" then
    secHostHooked[hostWin] = true
    local function syncHost() pcall(BS.syncSecureOverlays, hostWin) end
    pcall(hostWin.HookScript, hostWin, "OnShow", syncHost)
    pcall(hostWin.HookScript, hostWin, "OnHide", syncHost)
    pcall(hostWin.HookScript, hostWin, "OnDragStop", syncHost)
    pcall(hostWin.HookScript, hostWin, "OnSizeChanged", syncHost)
  end

  -- Hook any child drag handles (e.g. header drag bar, hanging topper sign) so overlay re-aligns after drag
  if type(opts.dragHandles) == "table" then
    for _, dh in ipairs(opts.dragHandles) do
      if dh and not secDragHooked[dh] and type(dh.HookScript) == "function" then
        secDragHooked[dh] = true
        pcall(dh.HookScript, dh, "OnDragStop", function()
          pcall(BS.syncSecureOverlays, hostWin)
        end)
      end
    end
  end

  ensureOverlay(rec)
  BS.syncSecureOverlays(hostWin)
  return rec.ov, rec
end

-- Single lightweight shared combat-event frame for all secure overlays across FantasyForce
local secEvFrame = CreateFrame and CreateFrame("Frame") or nil
BS.secureEventFrame = secEvFrame
if secEvFrame then
  pcall(secEvFrame.RegisterEvent, secEvFrame, "PLAYER_REGEN_DISABLED")
  pcall(secEvFrame.RegisterEvent, secEvFrame, "PLAYER_REGEN_ENABLED")
  secEvFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
      secEnteringCombat = true
      if not secInLockdown() then
        for _, list in pairs(secHosts) do
          for _, rec in ipairs(list) do
            syncOverlayRec(rec)
          end
        end
      end
    elseif event == "PLAYER_REGEN_ENABLED" then
      secEnteringCombat = false
      BS.syncSecureOverlays()
    end
  end)
end
