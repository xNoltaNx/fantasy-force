-- FantasyForce Classic Warcraft Beveled & Riveted 9-Slice Button Kit (BtnSkin.lua):
-- Shared reusable button skinning engine for all 10 bespoke hand-painted panels
-- (Gone Fishin' Tacklebox + Cooler, Hearth & Kettle Cooking, Field Medic's Satchel First Aid,
-- and all 7 Primary Profession Studios).
-- Zero taint, zero UISpecialFrames, zero idle OnUpdate, 100% SecureActionButtonTemplate-safe
-- (strictly HookScript for tactile press-in, never SetScript). Plain Lua 5.1.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx then return end

local ui, x = ns.ff.ui, ns.ffx
local try = ns.try
local num = x.num
local floor, max, min = math.floor, math.max, math.min
local type, ipairs, pcall = type, ipairs, pcall

local BS = {}
ns.btnSkin = BS

local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
BS.TEX_FRAME = MEDIA .. "BtnBevelFrame"
BS.TEX_FILL = MEDIA .. "BtnFill"
BS.TEX_PILL = MEDIA .. "BtnPillFrame"
BS.TEX_CLOSE = MEDIA .. "BtnClose"
BS.TEX_GLOW = MEDIA .. "BtnHoverGlow"
BS.TEX_CLOSE_GLOW = MEDIA .. "FavorGlow"

BS.DISABLED_EDGE = { 0.46, 0.44, 0.42, 0.90 }
BS.DISABLED_FILL = { 0.11, 0.10, 0.095, 0.94 }
BS.DISABLED_TEXT = { 0.72, 0.69, 0.64 }
BS.DEFAULT_EDGE = { 0.92, 0.74, 0.34, 0.98 }
BS.DEFAULT_FILL = { 0.32, 0.12, 0.08, 0.98 }
BS.DEFAULT_TEXT = { 1.00, 0.92, 0.52 }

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
local function tuneEdgeRGBA(c, enabled)
  if not enabled then
    local d = BS.DISABLED_EDGE
    return d[1], d[2], d[3], d[4]
  end
  local r, g, b, a = unpackRGBA(c, BS.DEFAULT_EDGE)
  local lr = clamp01(r * 1.08 + 0.06)
  local lg = clamp01(g * 1.08 + 0.05)
  local lb = clamp01(b * 1.08 + 0.04)
  return lr, lg, lb, clamp01(max(0.92, a))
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

  local er, eg, eb, ea = tuneEdgeRGBA(st.edge, en)
  skin._edgeRGBA = { er, eg, eb, ea }
  if skin.frameSlice then
    local mul = skin.pressed and 0.86 or 1.0
    skin.frameSlice:SetTint(er * mul, eg * mul, eb * mul, ea)
  end

  if skin.hlTex then
    skin.hlTex:SetAlpha(en and (skin.hoverAlpha or 0.34) or 0)
  end

  local tc = (en and st.text) or (not en and (st.text or BS.DISABLED_TEXT)) or nil
  local primaryLabel = skin.label or btn.labelText or btn.label
  if primaryLabel and type(tc) == "table" then
    primaryLabel:SetTextColor(tc[1], tc[2], tc[3])
  end

  local iconTex = skin.icon or btn.iconTex
  if iconTex and type(iconTex.SetDesaturated) == "function" then
    try(iconTex.SetDesaturated, iconTex, not en)
  end

  return true
end

-- Skins any button (normal or SecureActionButtonTemplate) with Classic Warcraft beveled & riveted 9-slice art.
-- opts = { kind = "button"|"pill"|"chip", fill = {...}, edge = {...}, text = {...}, label = fs, labels = {...}, icon = tex }
function BS.skinButton(btn, opts)
  if not btn then return nil end
  opts = type(opts) == "table" and opts or {}

  if btn._ffBtnSkin then
    if opts.label then btn._ffBtnSkin.label = opts.label end
    if opts.labels then btn._ffBtnSkin.labels = opts.labels end
    if opts.icon then btn._ffBtnSkin.icon = opts.icon end
    BS.setButtonStyle(btn, opts, opts.enabled)
    return btn._ffBtnSkin
  end

  local kind = opts.kind
  if not FRAME_SPEC[kind] then kind = "button" end
  local spec = FRAME_SPEC[kind]

  local shadow
  if spec.shadow then
    shadow = btn:CreateTexture(nil, "BACKGROUND", nil, -8)
    shadow:SetPoint("TOPLEFT", btn, "TOPLEFT", -1, 0)
    shadow:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 1, -2)
    paintSolid(shadow, 0.01, 0.008, 0.006, 0.56)
  end

  local fillTex = btn:CreateTexture(nil, "BACKGROUND", nil, -6)
  fillTex:SetPoint("TOPLEFT", btn, "TOPLEFT", spec.inset, -spec.inset)
  fillTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -spec.inset, spec.inset)
  fillTex:SetTexture(BS.TEX_FILL)

  local frameSlice = BS.makeNineSlice(
    btn, spec.tex, "BORDER", 2,
    spec.u1, spec.u2, spec.v1, spec.v2,
    spec.baseW, spec.baseH, true, spec.hFrac
  )

  local hlTex = btn:CreateTexture(nil, "HIGHLIGHT", nil, 4)
  hlTex:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
  hlTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0)
  hlTex:SetTexture(BS.TEX_GLOW)
  try(hlTex.SetBlendMode, hlTex, "ADD")
  hlTex:SetVertexColor(1.00, 0.88, 0.48)
  hlTex:SetAlpha(spec.hoverAlpha)

  local skin = {
    kind = kind,
    shadow = shadow,
    fillTex = fillTex,
    frameSlice = frameSlice,
    hlTex = hlTex,
    hoverAlpha = spec.hoverAlpha,
    label = opts.label or btn.labelText or btn.label,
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

  -- Keep legacy compatibility pointers cleanly referencing our new textures
  btn.bg = fillTex

  BS.setButtonStyle(btn, skin.style, skin.enabled)
  attachPressHooks(btn, skin)
  return skin
end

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

  attachPressHooks(btn, skin)
  return skin
end
