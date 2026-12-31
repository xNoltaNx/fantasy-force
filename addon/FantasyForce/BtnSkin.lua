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
local floor, ceil, max, min, sin, cos, exp, pi = math.floor, math.ceil, math.max, math.min, math.sin, math.cos, math.exp, math.pi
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
BS.TEX_FAV_STAR = MEDIA .. "FavStar"
BS.TEX_BAR_FRAME = MEDIA .. "BarFrame"
BS.TEX_BAR_FILL = MEDIA .. "BarFill"
BS.TEX_SUBPANEL = MEDIA .. "SubPanelFrame"
BS.TEX_SUBPANEL_BG = MEDIA .. "SubPanelBg"
BS.TEX_PANEL_SHADOW = MEDIA .. "PanelShadow"
BS.TITLE_FONT = "Fonts\\MORPHEUS.TTF"
BS.HERO_FONT = "Fonts\\MORPHEUS.TTF"
BS.GAME_FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
BS.NUNITO_FONT = MEDIA .. "CharItemBold.ttf"
BS.HERO_BTN_FONT = BS.GAME_FONT
BS.HERO_FONT_SIZE = 15
BS.HERO_TEXT = { 1.00, 0.955, 0.824 }

BS.DISABLED_EDGE = { 0.46, 0.44, 0.42, 0.90 }
BS.DISABLED_FILL = { 0.11, 0.10, 0.095, 0.94 }
BS.DISABLED_TEXT = { 0.72, 0.69, 0.64 }
BS.DEFAULT_EDGE = { 0.82, 0.66, 0.34, 0.96 }
BS.DEFAULT_FILL = { 0.32, 0.12, 0.08, 0.98 }
BS.DEFAULT_TEXT = { 1.00, 0.95, 0.82 }
BS.DEFAULT_BAR_TROUGH = { 0.034, 0.026, 0.020, 0.97 }
BS.DEFAULT_BAR_FILL = { 0.38, 0.16, 0.05, 0.98 }
BS.DEFAULT_PLAQUE_FILL = { 0.095, 0.068, 0.044, 0.96 }
BS.DEFAULT_PLAQUE_EDGE = { 0.72, 0.56, 0.30, 0.94 }
BS.DEFAULT_PLAQUE_TEXT = { 0.98, 0.92, 0.74 }

-- Slimmed geometry specs matching refined pixel slices in BtnBevelFrame.tga (128x64) & BtnPillFrame.tga (128x48)
local FRAME_SPEC = {
  button = {
    tex = BS.TEX_FRAME,
    u1 = 16 / 128, u2 = 112 / 128,
    v1 = 16 / 64,  v2 = 48 / 64,
    baseW = 7, baseH = 7,
    inset = 1,
    shadow = true,
    hoverAlpha = 0.28,
  },
  pill = {
    tex = BS.TEX_PILL,
    u1 = 12 / 128, u2 = 116 / 128,
    v1 = 12 / 48,  v2 = 36 / 48,
    baseW = 5, baseH = 5,
    hFrac = 0.28,
    inset = 1,
    shadow = false,
    hoverAlpha = 0.24,
  },
  chip = {
    tex = BS.TEX_PILL,
    u1 = 12 / 128, u2 = 116 / 128,
    v1 = 12 / 48,  v2 = 36 / 48,
    baseW = 5, baseH = 5,
    hFrac = 0.28,
    inset = 1,
    shadow = true,
    hoverAlpha = 0.24,
  },
}

-- ------------------------------------------- Modern Forever Slate Palette --
-- Shared design tokens for all FantasyForce profession panels (Option B).
BS.SLATE = {
  winW        = 840,
  winH        = 592,
  headerH     = 62,
  stripY      = -64,
  stripH      = 36,
  paneY       = -108,
  paneH       = 470,
  leftX       = 14,
  leftW       = 344,
  rightX      = 370,
  rightW      = 456,
  shellBg     = { 0.078, 0.090, 0.118, 0.98 }, -- #14171e
  shellEdge   = { 0.490, 0.410, 0.270, 0.96 }, -- #7d6945 antique gold/bronze 1px outer border
  innerSheen  = { 1.000, 1.000, 1.000, 0.06 }, -- 1px inner sheen
  headerBg    = { 0.094, 0.110, 0.145, 0.98 }, -- #181c25
  stripBg     = { 0.067, 0.078, 0.102, 0.98 }, -- #11141a
  stripEdge   = { 0.149, 0.173, 0.220, 1.00 }, -- #262c38
  leftBg      = { 0.059, 0.071, 0.094, 0.98 }, -- #0f1218
  leftEdge    = { 0.153, 0.176, 0.227, 1.00 }, -- #272d3a
  rightBg     = { 0.086, 0.102, 0.137, 0.98 }, -- #161a23
  rightEdge   = { 0.157, 0.184, 0.243, 1.00 }, -- #282f3e
  rowBg       = { 0.047, 0.059, 0.078, 0.96 }, -- #0c0f14 reagent row fill
  rowEdge     = { 0.141, 0.169, 0.220, 1.00 }, -- #242b38 reagent row edge
  rowAlt      = { 0.075, 0.090, 0.125, 0.36 }, -- subtle alternating recipe row tint
  rowZero     = { 0.059, 0.071, 0.094, 0.00 }, -- clean transparent odd row
  hoverFill   = { 1.000, 1.000, 1.000, 0.055 },
  catBg       = { 0.082, 0.098, 0.133, 0.96 }, -- #151922
  catEdge     = { 0.133, 0.157, 0.212, 1.00 }, -- #222836
  catText     = { 0.576, 0.627, 0.722 },       -- #93a0b8
  footerRule  = { 0.157, 0.188, 0.251, 1.00 }, -- #283040
  titleText   = { 0.949, 0.957, 0.976 },       -- #f2f4f9
  subText     = { 0.612, 0.651, 0.729 },       -- #9ca6ba
  rowText     = { 0.902, 0.922, 0.961 },       -- #e6ebf5
  rowTextTriv = { 0.549, 0.584, 0.651 },       -- #8c95a6
  reagentText = { 0.910, 0.929, 0.969 },       -- #e8edf7
  countText   = { 0.604, 0.643, 0.722 },       -- #9aa4b8
  readyText   = { 0.427, 0.890, 0.596 },       -- #6de398
  missingText = { 1.000, 0.490, 0.439 },       -- #ff7d70
  adBg        = { 0.149, 0.176, 0.239, 0.96 }, -- #262d3d
  adEdge      = { 0.231, 0.275, 0.369, 0.96 },
  adText      = { 0.847, 0.753, 0.478 },       -- #d8c07a
  inputBg     = { 0.055, 0.067, 0.090, 0.98 }, -- #0e1117
  inputEdge   = { 0.165, 0.196, 0.259, 1.00 }, -- #2a3242
  pillBg      = { 0.098, 0.114, 0.153, 0.96 }, -- #191d27
  pillEdge    = { 0.180, 0.212, 0.278, 0.96 }, -- #2e3647
  pillText    = { 0.667, 0.714, 0.800 },       -- #aab6cc
  tabIdleBg   = { 0.071, 0.082, 0.110, 0.98 }, -- #12151c
  tabIdleEdge = { 0.235, 0.259, 0.322, 0.96 }, -- #3c4252
  tabActBg    = { 0.118, 0.137, 0.180, 0.99 }, -- #1e232e
  scrollTrack = { 0.047, 0.059, 0.078, 0.94 }, -- #0c0f14
  scrollEdge  = { 0.137, 0.161, 0.212, 0.92 }, -- #232936
  scrollThumb = { 0.231, 0.271, 0.349, 0.96 }, -- #3b4559
  barTrough   = { 0.043, 0.051, 0.071, 0.96 },
  barEdge     = { 0.322, 0.365, 0.451, 0.96 },
  diffPips = {
    optimal = { 1.000, 0.541, 0.204 }, -- #ff8a34
    medium  = { 0.949, 0.827, 0.286 }, -- #f2d349
    easy    = { 0.298, 0.788, 0.439 }, -- #4cc970
    trivial = { 0.427, 0.459, 0.522 }, -- #6d7585
  },
  accents = {
    alchemy        = { 0.275, 0.788, 0.471 }, -- #46c978 emerald
    blacksmithing  = { 0.910, 0.541, 0.220 }, -- #e88a38 ember
    enchanting     = { 0.706, 0.478, 1.000 }, -- #b47aff arcane violet
    engineering    = { 0.235, 0.831, 0.941 }, -- #3cd4f0 cyan
    tailoring      = { 0.878, 0.322, 0.424 }, -- #e0526c crimson
    leatherworking = { 0.831, 0.604, 0.314 }, -- #d49a50 amber
    smelting       = { 0.941, 0.604, 0.227 }, -- #f09a3a forge orange
    poisons        = { 0.322, 0.851, 0.392 }, -- #52d964 venom green
    cooking        = { 1.000, 0.549, 0.220 }, -- #ff8c38 hearth orange
    firstaid       = { 0.902, 0.314, 0.314 }, -- #e65050 medic crimson
    overview       = { 0.824, 0.690, 0.376 }, -- #d2b060 warm bronze-gold
  },
}

function BS.slateAccent(key)
  local k = type(key) == "string" and key:lower() or ""
  return BS.SLATE.accents[k] or BS.SLATE.accents.overview
end

function BS.slateButtonStyles(accentRgb)
  local a = type(accentRgb) == "table" and accentRgb or BS.SLATE.accents.overview
  local ar, ag, ab = a[1] or 0.5, a[2] or 0.6, a[3] or 0.8
  local S = BS.SLATE
  return {
    accent     = { ar, ag, ab },
    pillIdle   = { fill = S.pillBg, edge = S.pillEdge, text = S.pillText, active = false },
    pillActive = { fill = { ar * 0.22 + 0.07, ag * 0.22 + 0.08, ab * 0.22 + 0.11, 0.98 }, edge = { ar, ag, ab, 0.96 }, text = { 1.00, 1.00, 1.00 }, active = true },
    pillQuiet  = { fill = { 0.125, 0.149, 0.196, 0.96 }, edge = { 0.310, 0.365, 0.471, 0.96 }, text = { 0.86, 0.89, 0.95 }, active = true },
    btnPrimary = { fill = { ar * 0.36 + 0.06, ag * 0.36 + 0.07, ab * 0.36 + 0.09, 0.98 }, edge = { ar, ag, ab, 0.98 }, text = { 0.98, 0.99, 1.00 } },
    btnSecond  = { fill = { 0.118, 0.141, 0.188, 0.98 }, edge = { 0.243, 0.286, 0.376, 0.96 }, text = { 0.88, 0.91, 0.96 } },
    btnDim     = { fill = { 0.075, 0.090, 0.118, 0.94 }, edge = { 0.165, 0.192, 0.247, 0.88 }, text = { 0.58, 0.63, 0.72 } },
    chipReady  = { fill = { 0.086, 0.102, 0.137, 0.96 }, edge = { 0.184, 0.216, 0.282, 0.96 }, text = { 0.86, 0.90, 0.96 }, count = { ar * 0.55 + 0.45, ag * 0.55 + 0.45, ab * 0.55 + 0.45 } },
    chipPicked = { fill = { ar * 0.22 + 0.07, ag * 0.22 + 0.08, ab * 0.22 + 0.11, 0.98 }, edge = { ar, ag, ab, 0.96 }, text = { 1.00, 1.00, 1.00 }, count = { 1.00, 1.00, 1.00 } },
    chipEmpty  = { fill = { 0.059, 0.071, 0.094, 0.92 }, edge = { 0.145, 0.169, 0.220, 0.86 }, text = { 0.58, 0.63, 0.72 }, count = { 0.58, 0.63, 0.72 } },
    pickFill   = { ar, ag, ab, 0.16 },
    pickBar    = { ar, ag, ab, 0.96 },
    badgeReady = { fill = { 0.067, 0.149, 0.106, 0.96 }, edge = { 0.251, 0.620, 0.400, 0.92 }, text = S.readyText },
    badgeZero  = { fill = { 0.098, 0.114, 0.153, 0.96 }, edge = { 0.188, 0.220, 0.286, 0.92 }, text = S.subText },
    badgeShort = { fill = { 0.180, 0.082, 0.086, 0.96 }, edge = { 0.620, 0.267, 0.259, 0.92 }, text = S.missingText },
    diff = {
      optimal = { label = "Optimal", fill = { 0.200, 0.114, 0.055, 0.96 }, edge = { 0.800, 0.451, 0.188, 0.92 }, text = { 1.000, 0.722, 0.451 } },
      medium  = { label = "Medium",  fill = { 0.188, 0.165, 0.059, 0.96 }, edge = { 0.761, 0.659, 0.227, 0.92 }, text = { 0.976, 0.886, 0.451 } },
      easy    = { label = "Easy",    fill = { 0.067, 0.153, 0.102, 0.96 }, edge = { 0.259, 0.647, 0.376, 0.92 }, text = { 0.478, 0.910, 0.612 } },
      trivial = { label = "Trivial", fill = { 0.102, 0.118, 0.153, 0.96 }, edge = { 0.247, 0.282, 0.353, 0.92 }, text = S.subText },
    },
  }
end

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

-- Harmonize metallic frame bevel tint: warm muted antique-gold/theme metallic when enabled, hammered pewter when disabled.
local function tuneEdgeRGBA(c, enabled, isHero)
  if not enabled then
    local d = BS.DISABLED_EDGE
    return d[1], d[2], d[3], d[4]
  end
  local r, g, b, a = unpackRGBA(c, BS.DEFAULT_EDGE)
  local mult = isHero and 0.94 or 0.86
  local lr = clamp01(r * mult + (isHero and 0.03 or 0.02))
  local lg = clamp01(g * mult + (isHero and 0.02 or 0.015))
  local lb = clamp01(b * mult + (isHero and 0.015 or 0.01))
  return lr, lg, lb, clamp01(max(isHero and 0.95 or 0.90, a))
end

-- Harmonize hover highlight tint with the button's own metallic bezel palette (55% toward warm ivory),
-- so emerald buttons gleam mint-ivory, crimson gleam ruby-gold, arcane gleam violet-ivory, gold gleam warm gold.
local function tuneHoverRGBA(c)
  local r, g, b = unpackRGBA(c, BS.DEFAULT_EDGE)
  local hr = clamp01(r * 0.45 + 1.00 * 0.55)
  local hg = clamp01(g * 0.45 + 0.98 * 0.55)
  local hb = clamp01(b * 0.45 + 0.92 * 0.55)
  return hr, hg, hb
end

local function applyHeroFont(fs, size)
  if not fs then return false end
  if BS.styleText then
    return BS.styleText(fs, "heroBtn", { size = num(size, BS.HERO_FONT_SIZE) })
  end
  local ok = false
  if type(fs.SetFont) == "function" then
    local res = try(fs.SetFont, fs, BS.GAME_FONT, num(size, BS.HERO_FONT_SIZE), "")
    if res ~= false then ok = true end
  end
  if type(fs.SetShadowOffset) == "function" then
    try(fs.SetShadowOffset, fs, 1, -1)
  end
  if type(fs.SetShadowColor) == "function" then
    try(fs.SetShadowColor, fs, 0, 0, 0, 0.98)
  end
  return ok
end
BS.styleHeroFont = applyHeroFont

local function paintSolid(tex, r, g, b, a)
  if not tex then return end
  if type(tex.SetColorTexture) == "function" then
    local aa = a == nil and 1 or a
    if tex._ffColR == r and tex._ffColG == g and tex._ffColB == b and tex._ffColA == aa and not tex._ffColGrad then
      return
    end
    tex._ffColR, tex._ffColG, tex._ffColB, tex._ffColA, tex._ffColGrad = r, g, b, aa, false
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
    if self._laidCW == cw and self._laidCH == ch then return cw, ch end
    self._laidCW, self._laidCH = cw, ch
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
    local prev = self._tint
    if prev and prev[1] == rr and prev[2] == gg and prev[3] == bb and prev[4] == aa then return end
    self._tint = { rr, gg, bb, aa }
    for _, tex in ipairs(self.pieces) do
      tex:SetVertexColor(rr, gg, bb, aa)
    end
  end

  function slice:SetAlpha(alpha)
    local aa = clamp01(num(alpha, 1))
    if self._alpha == aa then return end
    self._alpha = aa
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

local function applyButtonVisualState(btn, skin)
  if not skin then return end
  local en = skin.enabled ~= false
  local hovered = en and (skin.hovered == true) and (not skin.pressed)
  local pressed = en and (skin.pressed == true)

  if skin.underlineBar then
    local st = skin.style or {}
    local isAct = st.active == true
    if skin.fillTex then
      if pressed then
        paintSolid(skin.fillTex, 1, 1, 1, 0.14)
      elseif hovered then
        paintSolid(skin.fillTex, 1, 1, 1, 0.08)
      else
        paintSolid(skin.fillTex, 0, 0, 0, 0)
      end
    end
    if isAct and skin._edgeRGBA then
      local e = skin._edgeRGBA
      paintSolid(skin.underlineBar, e[1], e[2], e[3], e[4] or 1)
      skin.underlineBar:Show()
    else
      skin.underlineBar:Hide()
    end
  elseif skin.slateEdges then
    if skin.fillTex and skin._fillRGBA then
      local c = skin._fillRGBA
      if pressed then
        paintSolid(skin.fillTex, c[1] * 0.72, c[2] * 0.72, c[3] * 0.72, c[4])
      elseif hovered then
        paintSolid(skin.fillTex, clamp01(c[1] * 1.42 + 0.070), clamp01(c[2] * 1.42 + 0.070), clamp01(c[3] * 1.42 + 0.090), c[4])
      else
        paintSolid(skin.fillTex, c[1], c[2], c[3], c[4])
      end
    end
    if skin._edgeRGBA then
      local e = skin._edgeRGBA
      local r, g, b, a = e[1], e[2], e[3], e[4]
      if pressed then
        r, g, b = r * 0.76, g * 0.76, b * 0.76
      elseif hovered then
        r, g, b, a = clamp01(r * 1.38 + 0.16), clamp01(g * 1.38 + 0.16), clamp01(b * 1.38 + 0.18), 1.00
      end
      for _, ed in ipairs(skin.slateEdges) do
        paintSolid(ed, r, g, b, a)
      end
    end
  else
    if skin.fillTex and skin._fillRGBA then
      local c = skin._fillRGBA
      if pressed then
        skin.fillTex:SetVertexColor(c[1] * 0.76, c[2] * 0.76, c[3] * 0.76, c[4])
      elseif hovered then
        skin.fillTex:SetVertexColor(clamp01(c[1] * 1.18 + 0.03), clamp01(c[2] * 1.18 + 0.03), clamp01(c[3] * 1.18 + 0.03), c[4])
      else
        skin.fillTex:SetVertexColor(c[1], c[2], c[3], c[4])
      end
    end

    if skin.frameSlice and skin._edgeRGBA then
      local e = skin._edgeRGBA
      if pressed then
        skin.frameSlice:SetTint(e[1] * 0.86, e[2] * 0.86, e[3] * 0.86, e[4])
      elseif hovered then
        skin.frameSlice:SetTint(clamp01(e[1] * 1.20 + 0.04), clamp01(e[2] * 1.20 + 0.04), clamp01(e[3] * 1.20 + 0.04), clamp01(e[4] + 0.04))
      else
        skin.frameSlice:SetTint(e[1], e[2], e[3], e[4])
      end
    end
  end

  if skin.heroRim and skin._edgeRGBA then
    if hovered and skin._hoverRGB then
      local h = skin._hoverRGB
      skin.heroRim:SetVertexColor(h[1], h[2], h[3], 0.62)
    else
      local e = skin._edgeRGBA
      skin.heroRim:SetVertexColor(e[1], e[2], e[3], en and 0.28 or 0.08)
    end
  end

  if skin.hoverWash then
    if hovered and skin._hoverRGB then
      local h = skin._hoverRGB
      skin.hoverWash:SetVertexColor(h[1], h[2], h[3])
      skin.hoverWash:SetAlpha(skin.hoverWashAlpha or skin.hoverAlpha or 0.28)
      skin.hoverWash:Show()
    else
      skin.hoverWash:Hide()
    end
  end

  local primaryLabel = skin.label or (btn and (btn.labelText or btn.label))
  if primaryLabel and skin._textRGB then
    local t = skin._textRGB
    if hovered then
      primaryLabel:SetTextColor(
        clamp01(t[1] + (1 - t[1]) * 0.28),
        clamp01(t[2] + (1 - t[2]) * 0.28),
        clamp01(t[3] + (1 - t[3]) * 0.22)
      )
    else
      primaryLabel:SetTextColor(t[1], t[2], t[3])
    end
  end
end

local function setHoveredVisual(btn, skin, hovered)
  if not skin then return end
  if hovered then
    if not isButtonEnabled(btn, skin) then return end
    if skin.hovered then return end
    skin.hovered = true
    applyButtonVisualState(btn, skin)
  else
    if not skin.hovered then return end
    skin.hovered = false
    applyButtonVisualState(btn, skin)
  end
end

local function setPressedVisual(btn, skin, pressed)
  if not skin then return end
  if pressed then
    if skin.pressed then return end
    if not isButtonEnabled(btn, skin) then return end
    skin.pressed = true
    applyButtonVisualState(btn, skin)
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
    applyButtonVisualState(btn, skin)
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
  pcall(btn.HookScript, btn, "OnEnter", function(self)
    setHoveredVisual(self, self._ffBtnSkin, true)
  end)
  pcall(btn.HookScript, btn, "OnMouseDown", function(self)
    setPressedVisual(self, self._ffBtnSkin, true)
  end)
  pcall(btn.HookScript, btn, "OnMouseUp", function(self)
    setPressedVisual(self, self._ffBtnSkin, false)
  end)
  pcall(btn.HookScript, btn, "OnLeave", function(self)
    setPressedVisual(self, self._ffBtnSkin, false)
    setHoveredVisual(self, self._ffBtnSkin, false)
  end)
  pcall(btn.HookScript, btn, "OnHide", function(self)
    setPressedVisual(self, self._ffBtnSkin, false)
    setHoveredVisual(self, self._ffBtnSkin, false)
  end)
end

-- ---------------------------------------------------------- Public API --

-- Applies style ({ fill, edge, text, count }) and enabled flag cleanly in-place to a skinned button.
function BS.setButtonStyle(btn, style, enabled)
  if not (btn and btn._ffBtnSkin) then return false end
  local skin = btn._ffBtnSkin
  local en = (enabled == nil) and true or (enabled and true or false)
  local effStyle = type(style) == "table" and style or skin.style
  if skin._lastStyleApplied and skin._lastStyleRef == effStyle and skin._lastEnabled == en
    and not skin.hovered and not skin.pressed then
    return true
  end
  skin.enabled = en
  skin._lastStyleApplied = true
  skin._lastStyleRef = effStyle
  skin._lastEnabled = en

  if type(style) == "table" then
    skin.style = style
    if style.hero ~= nil then skin.hero = style.hero and true or false end
    if style.fontSize ~= nil then skin.fontSize = num(style.fontSize, BS.HERO_FONT_SIZE) end
  end
  local st = skin.style or {}

  -- Release pressed & hover states cleanly if button became disabled; keep hover synced across redraws
  if not en then
    if skin.pressed then setPressedVisual(btn, skin, false) end
    skin.hovered = false
  elseif not skin.hovered and type(btn.IsMouseOver) == "function" and try(btn.IsMouseOver, btn) == true then
    skin.hovered = true
  end

  if skin.slate or skin.underline then
    local fr, fg, fb, fa = unpackRGBA(st.fill, en and BS.SLATE.pillBg or BS.DISABLED_FILL)
    if not en then fr, fg, fb, fa = fr * 0.78, fg * 0.78, fb * 0.78, clamp01(max(0.86, fa)) end
    skin._fillRGBA = { fr, fg, fb, fa }
    local er, eg, eb, ea = unpackRGBA(st.edge, en and BS.SLATE.pillEdge or BS.DISABLED_EDGE)
    if not en then er, eg, eb, ea = er * 0.70, eg * 0.70, eb * 0.70, clamp01(ea * 0.85) end
    skin._edgeRGBA = { er, eg, eb, ea }
    skin._hoverRGB = { clamp01(er * 0.5 + 0.5), clamp01(eg * 0.5 + 0.5), clamp01(eb * 0.5 + 0.5) }
  else
    local fr, fg, fb, fa = tuneFillRGBA(st.fill, en)
    skin._fillRGBA = { fr, fg, fb, fa }

    local er, eg, eb, ea = tuneEdgeRGBA(st.edge, en, skin.hero)
    skin._edgeRGBA = { er, eg, eb, ea }

    local hr, hg, hb = tuneHoverRGBA(st.edge)
    skin._hoverRGB = { hr, hg, hb }
  end
  local hr, hg, hb = skin._hoverRGB[1], skin._hoverRGB[2], skin._hoverRGB[3]

  if skin.heroShade then
    skin.heroShade:SetAlpha(en and 0.26 or 0.10)
  end

  if skin.hlTex then
    skin.hlTex:SetVertexColor(hr, hg, hb)
    if skin.slate then
      skin.hlTex:SetAlpha(en and (skin.hero and 0.18 or 0.13) or 0)
    elseif skin.underline then
      skin.hlTex:SetAlpha(en and 0.10 or 0)
    else
      skin.hlTex:SetAlpha(en and ((skin.hoverAlpha or 0.28) * 0.35) or 0)
    end
  end
  if skin.hoverWash then
    skin.hoverWash:SetVertexColor(hr, hg, hb)
    skin.hoverWash:SetAlpha(en and (skin.hoverWashAlpha or skin.hoverAlpha or 0.28) or 0)
  end

  local tc = (en and st.text) or (not en and (st.text or BS.DISABLED_TEXT)) or nil
  local primaryLabel = skin.label or btn.labelText or btn.label
  if primaryLabel then
    if skin.hero and not skin._heroFontApplied then
      skin._heroFontApplied = applyHeroFont(primaryLabel, skin.fontSize or BS.HERO_FONT_SIZE)
    end
    if type(tc) == "table" then
      if skin.hero and en then
        skin._textRGB = { max(tc[1], 0.96), max(tc[2], 0.94), max(tc[3], 0.80) }
      else
        skin._textRGB = { tc[1], tc[2], tc[3] }
      end
    elseif skin.hero and en then
      skin._textRGB = { BS.HERO_TEXT[1], BS.HERO_TEXT[2], BS.HERO_TEXT[3] }
    else
      skin._textRGB = nil
    end
  end

  applyButtonVisualState(btn, skin)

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
  local isSlate = opts.slate and true or false
  local isUnderline = opts.underline and true or false
  local fontSize = num(opts.fontSize, BS.HERO_FONT_SIZE)

  local shadow, fillTex, heroRim, heroShade, frameSlice, slateEdges, underlineBar, hoverWash, hlTex
  local hoverAlpha = isHero and max(spec.hoverAlpha, 0.36) or spec.hoverAlpha
  if isUnderline then
    fillTex = btn:CreateTexture(nil, "BACKGROUND", nil, -6)
    fillTex:SetAllPoints(btn)
    paintSolid(fillTex, 0, 0, 0, 0)
    underlineBar = btn:CreateTexture(nil, "ARTWORK", nil, 3)
    underlineBar:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 2, 0)
    underlineBar:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 0)
    underlineBar:SetHeight(2)
    underlineBar:Hide()
    hoverAlpha = 0.10
    hlTex = btn:CreateTexture(nil, "HIGHLIGHT", nil, 4)
    hlTex:SetAllPoints(btn)
    paintSolid(hlTex, 1.00, 1.00, 1.00, 1.00)
    try(hlTex.SetBlendMode, hlTex, "ADD")
    hlTex:SetAlpha(0.10)
  elseif isSlate then
    fillTex = btn:CreateTexture(nil, "BACKGROUND", nil, -6)
    fillTex:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    fillTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    paintSolid(fillTex, BS.SLATE.pillBg[1], BS.SLATE.pillBg[2], BS.SLATE.pillBg[3], BS.SLATE.pillBg[4])
    local function mkSlateEdge()
      return btn:CreateTexture(nil, "BORDER", nil, 2)
    end
    local eT, eB, eL, eR = mkSlateEdge(), mkSlateEdge(), mkSlateEdge(), mkSlateEdge()
    eT:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
    eT:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0)
    eT:SetHeight(1)
    eB:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0)
    eB:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0)
    eB:SetHeight(1)
    eL:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
    eL:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0)
    eL:SetWidth(1)
    eR:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0)
    eR:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0)
    eR:SetWidth(1)
    slateEdges = { eT, eB, eL, eR }
    if isHero then
      heroRim = btn:CreateTexture(nil, "BORDER", nil, 1)
      heroRim:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
      heroRim:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -1, -1)
      heroRim:SetHeight(1)
      paintSolid(heroRim, 1.00, 1.00, 1.00, 1.00)
    end
    hoverAlpha = isHero and 0.18 or 0.13
    hlTex = btn:CreateTexture(nil, "HIGHLIGHT", nil, 4)
    hlTex:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    hlTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    paintSolid(hlTex, 1.00, 1.00, 1.00, 1.00)
    try(hlTex.SetBlendMode, hlTex, "ADD")
    hlTex:SetAlpha(hoverAlpha)
  else
    if spec.shadow then
      shadow = btn:CreateTexture(nil, "BACKGROUND", nil, -8)
      shadow:SetPoint("TOPLEFT", btn, "TOPLEFT", -1, isHero and 1 or 0)
      shadow:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", isHero and 2 or 1, isHero and -3 or -2)
      paintSolid(shadow, 0.01, 0.008, 0.006, isHero and 0.68 or 0.56)
    end

    fillTex = btn:CreateTexture(nil, "BACKGROUND", nil, -6)
    fillTex:SetPoint("TOPLEFT", btn, "TOPLEFT", spec.inset, -spec.inset)
    fillTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -spec.inset, spec.inset)
    fillTex:SetTexture(BS.TEX_FILL)

    if isHero then
      heroRim = btn:CreateTexture(nil, "BORDER", nil, 1)
      heroRim:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
      heroRim:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, -2)
      heroRim:SetHeight(1)
      paintSolid(heroRim, 1.00, 0.88, 0.56, 0.28)

      heroShade = btn:CreateTexture(nil, "BORDER", nil, 1)
      heroShade:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 2, 2)
      heroShade:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
      heroShade:SetHeight(1)
      paintSolid(heroShade, 0.02, 0.01, 0.005, 0.26)
    end

    frameSlice = BS.makeNineSlice(
      btn, spec.tex, "BORDER", 2,
      spec.u1, spec.u2, spec.v1, spec.v2,
      isHero and max(spec.baseW, 8) or spec.baseW,
      isHero and max(spec.baseH, 8) or spec.baseH,
      true, spec.hFrac
    )

    local hr, hg, hb = tuneHoverRGBA(opts.edge or BS.DEFAULT_EDGE)
    hoverWash = btn:CreateTexture(nil, "ARTWORK", nil, 4)
    hoverWash:SetPoint("TOPLEFT", btn, "TOPLEFT", spec.inset, -spec.inset)
    hoverWash:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -spec.inset, spec.inset)
    hoverWash:SetTexture(BS.TEX_GLOW)
    try(hoverWash.SetBlendMode, hoverWash, "ADD")
    hoverWash:SetVertexColor(hr, hg, hb)
    hoverWash:SetAlpha(hoverAlpha)
    hoverWash:Hide()

    hlTex = btn:CreateTexture(nil, "HIGHLIGHT", nil, 4)
    hlTex:SetPoint("TOPLEFT", btn, "TOPLEFT", spec.inset, -spec.inset)
    hlTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -spec.inset, spec.inset)
    hlTex:SetTexture(BS.TEX_GLOW)
    try(hlTex.SetBlendMode, hlTex, "ADD")
    hlTex:SetVertexColor(hr, hg, hb)
    hlTex:SetAlpha(hoverAlpha * 0.35)
  end

  local primaryLabel = opts.label or btn.labelText or btn.label
  local heroApplied = false
  if isHero and primaryLabel then
    heroApplied = applyHeroFont(primaryLabel, fontSize)
  elseif BS.styleText then
    local role = (kind == "chip" or kind == "pill") and "chip" or "button"
    if primaryLabel and not (BS._styledTexts and BS._styledTexts[primaryLabel]) then
      BS.styleText(primaryLabel, role)
    end
    if type(opts.labels) == "table" then
      for _, lfs in ipairs(opts.labels) do
        if lfs and not (BS._styledTexts and BS._styledTexts[lfs]) then
          BS.styleText(lfs, role)
        end
      end
    end
  end

  local skin = {
    kind = kind,
    hero = isHero,
    slate = isSlate,
    underline = isUnderline,
    fontSize = fontSize,
    _heroFontApplied = heroApplied,
    shadow = shadow,
    fillTex = fillTex,
    heroRim = heroRim,
    heroShade = heroShade,
    frameSlice = frameSlice,
    slateEdges = slateEdges,
    underlineBar = underlineBar,
    hlTex = hlTex,
    hoverWash = hoverWash,
    hoverAlpha = hoverAlpha,
    hoverWashAlpha = hoverAlpha,
    inset = spec.inset,
    label = primaryLabel,
    labels = opts.labels,
    icon = opts.icon or btn.iconTex,
    enabled = (opts.enabled == nil) and true or (opts.enabled and true or false),
    pressed = false,
    hovered = false,
    style = {
      fill = opts.fill or BS.DEFAULT_FILL,
      edge = opts.edge or BS.DEFAULT_EDGE,
      text = opts.text,
      active = opts.active,
    },
  }
  btn._ffBtnSkin = skin
  if btn._secureOverlay then btn._secureOverlay._ffBtnSkin = skin end

  -- Keep legacy compatibility pointers cleanly referencing our new textures
  btn.bg = fillTex

  -- Ensure full bounding box receives hover and click cleanly
  try(btn.EnableMouse, btn, true)
  try(btn.SetMouseClickEnabled, btn, true)
  try(btn.SetMouseMotionEnabled, btn, true)
  if not opts.keepHitRect then
    try(btn.SetHitRectInsets, btn, 0, 0, 0, 0)
  end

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
  if BS.styleText and not (BS._styledTexts and BS._styledTexts[fs]) then
    BS.styleText(fs, "bar")
    return
  end
  if type(fs.SetShadowOffset) == "function" then
    try(fs.SetShadowOffset, fs, 1, -1)
  end
  if type(fs.SetShadowColor) == "function" then
    try(fs.SetShadowColor, fs, 0.02, 0.01, 0.005, 0.96)
  end
end

-- Syncs leading-edge spark pip (or Blizzard profession flare) visibility & color cleanly: shown only on partial fills (6px .. trackW - 4px).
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
  local flare = skin.gameArt and skin.gameArt.flare
  if flare then
    if skin.fillEdge then skin.fillEdge:Hide() end
    if skin.fillEdgeGlow then skin.fillEdgeGlow:Hide() end
    if showPip and fw >= 14 then
      local baseW = min(30, max(14, floor(tw * 0.16 + 0.5)))
      local w = min(baseW, max(2, fw))
      flare:SetWidth(w)
      flare:Show()
    else
      flare:Hide()
    end
    return showPip
  end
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
  local hideFlag = (p <= 0 or opts.hide) and true or false
  local alphaOpt = opts.alpha ~= nil and clamp01(num(opts.alpha, 1)) or nil
  if skin._lastBarHide == hideFlag and skin._lastBarTw == tw and skin._lastBarP == p and skin._lastBarAlpha == alphaOpt then
    return skin._lastBarFw or 0
  end
  skin._lastBarHide, skin._lastBarTw, skin._lastBarP, skin._lastBarAlpha = hideFlag, tw, p, alphaOpt
  if hideFlag then
    skin._lastBarFw = 0
    skin.fillTex:SetWidth(0)
    skin.fillTex:Hide()
    BS.syncBarEdge(bar, 0, tw)
    return 0
  end
  local fw = max(2, min(tw, floor(tw * p + 0.5)))
  skin._lastBarFw = fw
  skin.fillTex:SetWidth(fw)
  local tc = skin.fillCoords -- the game's fill: its own piece of a bigger picture
  if tc then
    try(skin.fillTex.SetTexCoord, skin.fillTex, tc[1], tc[1] + (tc[2] - tc[1]) * max(0.05, p), tc[3], tc[4])
  else
    try(skin.fillTex.SetTexCoord, skin.fillTex, 0, max(0.05, p), 0, 1)
  end
  if alphaOpt ~= nil then
    skin.fillTex:SetAlpha(alphaOpt)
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
      if skin.gameArt and skin.gameArt.ownFill then
        skin.fillTex:SetVertexColor(1, 1, 1, 1)
      elseif skin.gameArt and skin.gameArt.defaultFill then
        skin.fillTex:SetVertexColor(clamp01(fr * 2), clamp01(fg * 2), clamp01(fb * 2), 1)
      else
        skin.fillTex:SetVertexColor(fr, fg, fb, fa)
      end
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
    if skin.gameArt and skin.gameArt.bezelSlice then
      skin.gameArt.bezelSlice:SetTint(er, eg, eb, ea)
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

  local insetX = floor(num(opts.insetX, 2))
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

  -- 9-slice slimmed antique-bronze/forged-metal BarFrame.tga perimeter (256x32; 14px caps, 6px rails)
  local frameSlice = BS.makeNineSlice(
    bar, BS.TEX_BAR_FRAME, "ARTWORK", 4,
    14 / 256, 242 / 256, 6 / 32, 26 / 32,
    10, 4, true, 0.36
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
    edgeColor = opts.edgeColor or (opts.slate and BS.SLATE.barEdge or BS.DEFAULT_EDGE),
    troughColor = opts.troughColor or (opts.slate and BS.SLATE.barTrough or nil),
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
  local pf = skin._fillRGBA
  if not (pf and pf[1] == fr and pf[2] == fg and pf[3] == fb and pf[4] == fa) then
    skin._fillRGBA = { fr, fg, fb, fa }
    if skin.fillTex then
      skin.fillTex:SetVertexColor(fr, fg, fb, fa)
    end
  end
  local er, eg, eb, ea = tuneEdgeRGBA(st.edge or BS.DEFAULT_PLAQUE_EDGE, true, false)
  local pe = skin._edgeRGBA
  if not (pe and pe[1] == er and pe[2] == eg and pe[3] == eb and pe[4] == ea) then
    skin._edgeRGBA = { er, eg, eb, ea }
    if skin.frameSlice then
      skin.frameSlice:SetTint(er, eg, eb, ea)
    end
  end
  if skin.label and type(st.text) == "table" then
    local tr, tg, tb = st.text[1], st.text[2], st.text[3]
    local pt = skin._txtRGBA
    if not (pt and pt[1] == tr and pt[2] == tg and pt[3] == tb) then
      skin._txtRGBA = { tr, tg, tb }
      skin.label:SetTextColor(tr, tg, tb)
    end
  end
  return true
end

-- Updates plaque text, optional style, and auto-sizes width cleanly with generous rivet clearance.
function BS.setPlaqueText(frame, text, style, opts)
  local skin = frame and frame._ffPlaqueSkin
  if not skin then return 0 end
  opts = type(opts) == "table" and opts or {}
  local txt = tostring(text or "")
  local txtChanged = skin._txt ~= txt
  if txtChanged then
    skin._txt = txt
    if skin.label then
      skin.label:SetText(txt)
    end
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
  if not txtChanged and skin._lastWantW and skin._lastPadX == padX and skin._lastMinW == minW and skin._lastMaxW == maxW then
    return skin._lastWantW
  end
  skin._lastPadX, skin._lastMinW, skin._lastMaxW = padX, minW, maxW
  local measured = skin.label and num(try(skin.label.GetStringWidth, skin.label), 0) or 0
  local approx = #txt * 6.0
  local wantW = max(minW, min(maxW, floor(max(measured, approx) + padX + 0.5)))
  if skin._lastWantW ~= wantW then
    skin._lastWantW = wantW
    frame:SetWidth(wantW)
    local _, fh = safeSize(frame)
    if skin.frameSlice then
      skin.frameSlice:Layout(wantW, fh)
    end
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

  local inset = floor(num(opts.inset, 1))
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

  -- Slimmed BtnPillFrame.tga 9-slice perimeter (128x48; 12px corners -> 5px rendered)
  local frameSlice = BS.makeNineSlice(
    frame, BS.TEX_PILL, "ARTWORK", 2,
    12 / 128, 116 / 128, 12 / 48, 36 / 48,
    5, 5, true, 0.30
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
--
-- opts.frameValue: how bright the painted frame is. The profession windows' is 75% and the crest, sign and dangle on it
-- a little brighter, so the borders sit back and what's in them doesn't (the Director, 23 Dec, picked 75 on a slider
-- from 100% to 45%).
BS.PROF_FRAME_VALUE, BS.PROF_DECO_VALUE = 0.75, 0.87

-- The painted pieces paintSplitBg gave frame (never its flat mat and shadows), at value.
function BS.applyFrameValue(frame, value)
  local art = frame and frame._ffBgArt
  if type(art) ~= "table" then return false end
  local v = clamp01(num(value, BS.PROF_FRAME_VALUE))
  for _, t in ipairs(art) do t:SetVertexColor(v, v, v, 1) end
  frame._ffFrameValue = v
  return true
end

-- What hangs on that frame.
function BS.applyDecoValue(value, ...)
  local v = clamp01(num(value, BS.PROF_DECO_VALUE))
  for i = 1, select("#", ...) do
    local t = select(i, ...)
    if t then t:SetVertexColor(v, v, v, 1) end
  end
end

function BS.paintSplitBg(f, texPath, opts)
  if not (f and texPath) then return nil end
  opts = type(opts) == "table" and opts or {}
  local splitV = num(opts.splitV, 0.30)
  local topH = floor(num(opts.topH, 0))
  local fw, fh = safeSize(f)
  if topH <= 0 then topH = floor(fh * splitV + 0.5) end

  local art = {}
  local function mk(u0, u1, v0, v1, subLvl)
    local t = f:CreateTexture(nil, "BACKGROUND", nil, subLvl or -7)
    t:SetTexture(texPath)
    t:SetTexCoord(u0, u1, v0, v1)
    art[#art + 1] = t
    return t
  end

  local frameSub = (opts.mode == "cleanFrame") and -5 or -7
  local top = mk(0, 1, 0, splitV, frameSub)
  top:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  top:SetHeight(topH)

  local pieces = { top }
  if opts.mode == "healedFrame" then
    -- Healed 1024x512 *Bg.tga with vertical center spine cleanly removed at 1:1 native scale.
    -- Full-width (u=0..1) vertical band mapping keeps top header exact, preserves warm painted cavity walls,
    -- Engineering bottom-corner brass gears & First Aid crimson cloth trim, and guarantees ZERO bottom-rail seam.
    local botV = num(opts.botV, 0.91)
    local botH = (botV < 0.999) and floor(num(opts.botH, fh * (1 - botV) + 0.5)) or 0
    if botH > 0 and botV < 0.999 then
      local mid = mk(0, 1, splitV, botV, -7)
      mid:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -topH)
      mid:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, botH)
      pieces[#pieces + 1] = mid

      local bot = mk(0, 1, botV, 1, -7)
      bot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
      bot:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, botH)
      pieces[#pieces + 1] = bot
    else
      local body = mk(0, 1, splitV, 1, -7)
      body:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -topH)
      body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
      pieces[#pieces + 1] = body
    end
    f._ffBgHealedFrame = true
    f._ffBgCleanFrame = true
  elseif opts.mode == "cleanFrame" then
    local botV = num(opts.botV, 0.91)
    local botH = (botV < 0.999) and floor(num(opts.botH, fh * (1 - botV) + 0.5)) or 0
    local uL = num(opts.uLeftBorder, 0.065)
    local uR = num(opts.uRightBorder, 0.935)
    local xL = floor(num(opts.leftBorderW, fw * uL + 0.5))
    local xR = floor(num(opts.rightBorderW, fw * (1 - uR) + 0.5))
    local uBotCL = num(opts.uBotCornerL, uL)
    local uBotCR = num(opts.uBotCornerR, uR)
    local bxL = floor(fw * uBotCL + 0.5)
    local bxR = floor(fw * (1 - uBotCR) + 0.5)
    local uBot0 = num(opts.uBotClean0, max(uBotCL + 0.02, num(opts.uSpine1, 0.45) + 0.03))
    local uBot1 = num(opts.uBotClean1, min(uBotCR - 0.02, 0.86))
    if uBot1 <= uBot0 + 0.04 then uBot0, uBot1 = uL, uR end

    -- Clean recessed dark workbench mat at -8 BEHIND the painted outer walls (ZERO ghost spine, ZERO corner chop!)
    local mat = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    mat:SetPoint("TOPLEFT", f, "TOPLEFT", max(0, xL - 10), -max(0, topH - 10))
    mat:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -max(0, xR - 10), max(0, botH - 10))
    local mr, mg, mb, ma = unpackRGBA(opts.cavityColor, { 0.024, 0.020, 0.017, 0.98 })
    paintSolid(mat, mr, mg, mb, ma)
    pieces[#pieces + 1] = mat
    f._ffCavityMat = mat

    -- Soft perimeter inner cast shadows at -7 (ABOVE mat, BELOW -5 outer walls so corner ornaments stay 100% crisp)
    local shTop = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    shTop:SetPoint("TOPLEFT", f, "TOPLEFT", xL - 2, -topH)
    shTop:SetPoint("TOPRIGHT", f, "TOPRIGHT", -(xR - 2), -topH)
    shTop:SetHeight(12)
    paintSolid(shTop, 0.004, 0.003, 0.002, 0.68)
    pieces[#pieces + 1] = shTop

    local shBot = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    shBot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", xL - 2, botH)
    shBot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(xR - 2), botH)
    shBot:SetHeight(10)
    paintSolid(shBot, 0.004, 0.003, 0.002, 0.60)
    pieces[#pieces + 1] = shBot

    local shLeft = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    shLeft:SetPoint("TOPLEFT", f, "TOPLEFT", xL, -topH)
    shLeft:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", xL, botH)
    shLeft:SetWidth(9)
    paintSolid(shLeft, 0.004, 0.003, 0.002, 0.62)
    pieces[#pieces + 1] = shLeft

    local shRight = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    shRight:SetPoint("TOPRIGHT", f, "TOPRIGHT", -xR, -topH)
    shRight:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -xR, botH)
    shRight:SetWidth(9)
    paintSolid(shRight, 0.004, 0.003, 0.002, 0.62)
    pieces[#pieces + 1] = shRight

    -- Left & right painted outer frame walls intact at -5 (exact horizontal UV alignment with top!)
    local leftWall = mk(0, uL, splitV, botV, frameSub)
    leftWall:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -topH)
    leftWall:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", xL, botH)
    pieces[#pieces + 1] = leftWall

    local rightWall = mk(uR, 1, splitV, botV, frameSub)
    rightWall:SetPoint("TOPLEFT", f, "TOPLEFT", fw - xR, -topH)
    rightWall:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", fw, botH)
    pieces[#pieces + 1] = rightWall

    -- Continuous bottom painted rail at -5 (full intact corner ornaments + clean middle rail skipping spine footplate)
    if botH > 0 then
      local botCols = {
        { 0,      uBotCL, 0,        bxL },
        { uBot0,  uBot1,  bxL,      fw - bxR },
        { uBotCR, 1,      fw - bxR, fw },
      }
      for _, c in ipairs(botCols) do
        local bt = mk(c[1], c[2], botV, 1, frameSub)
        bt:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", c[3], 0)
        bt:SetPoint("TOPRIGHT", f, "BOTTOMLEFT", c[4], botH)
        pieces[#pieces + 1] = bt
      end
    end
    f._ffBgCleanFrame = true
  elseif opts.mode == "split5" then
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

  f._ffBgSlices, f._ffBgArt = pieces, art
  if opts.frameValue then BS.applyFrameValue(f, opts.frameValue) end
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
local itemLinkPending = {}
local itemCache = {}
local itemListeners = {}
local itemNotifyQueued = false
BS._itemPending = itemPending
BS._itemLinkPending = itemLinkPending
BS._itemCache = itemCache

BS._arrivedItems = {}
BS._bagRev = 1
BS._equipRev = 1
BS._bagSnap = nil
BS._bagSnapRev = nil

function BS.getBagRev() return BS._bagRev or 1 end
function BS.getEquipRev() return BS._equipRev or 1 end
function BS.bumpBagRev()
  BS._bagRev = (BS._bagRev or 1) + 1
  BS._bagSnap = nil
  BS._bagSnapRev = nil
  return BS._bagRev
end
function BS.bumpEquipRev()
  BS._equipRev = (BS._equipRev or 1) + 1
  return BS._equipRev
end

-- Single-pass O(bags) bag-count snapshot shared across profession modules (avoids hundreds of C++ GetItemCount calls).
function BS.buildBagCountCache(reuseShared)
  local rev = BS._bagRev or 1
  if reuseShared and BS._bagSnap and BS._bagSnapRev == rev then
    return BS._bagSnap
  end
  local getSlots = (type(C_Container) == "table" and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local getModern = type(C_Container) == "table" and C_Container.GetContainerItemInfo or nil
  local getLegacy = GetContainerItemInfo
  if type(getSlots) ~= "function" or (type(getModern) ~= "function" and type(getLegacy) ~= "function") then
    return nil
  end
  local maxBag = num(NUM_BAG_SLOTS, 4)
  if type(NUM_REAGENTBAG_SLOTS) == "number" and NUM_REAGENTBAG_SLOTS > 0 then
    maxBag = maxBag + NUM_REAGENTBAG_SLOTS
  end
  local counts = {}
  local sawSlot, sawItem = false, false
  for bag = 0, maxBag do
    local slots = floor(num(try(getSlots, bag), 0))
    if slots > 0 then
      sawSlot = true
      for slot = 1, slots do
        local itemID, stack
        if getModern then
          local info = try(getModern, bag, slot)
          if type(info) == "table" and not isSecretVal(info) then
            itemID = not isSecretVal(info.itemID) and tonumber(info.itemID) or nil
            stack = not isSecretVal(info.stackCount) and num(info.stackCount, 1) or 1
          end
        elseif getLegacy then
          local _, cnt, _, _, _, _, _, _, _, id = try(getLegacy, bag, slot)
          itemID = not isSecretVal(id) and tonumber(id) or nil
          stack = not isSecretVal(cnt) and num(cnt, 1) or 1
        end
        if itemID then
          sawItem = true
          counts[itemID] = (counts[itemID] or 0) + max(0, floor(stack))
        end
      end
    end
  end
  if not sawSlot then return nil end
  counts._fromBags = true
  counts._sawItem = sawItem
  BS._bagSnap = counts
  BS._bagSnapRev = rev
  return counts
end

function BS.getBagCount(id, cache)
  if not id then return 0 end
  local nid = tonumber(id) or id
  if cache then
    local v = cache[nid]
    if v ~= nil then return v end
    if cache._fromBags and cache._sawItem then
      return 0
    end
    local fn = (type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount
    v = (type(fn) == "function") and max(0, floor(num(try(fn, nid, false), 0))) or 0
    cache[nid] = v
    return v
  end
  local fn = (type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount
  if type(fn) ~= "function" then return 0 end
  return max(0, floor(num(try(fn, nid, false), 0)))
end

local function fireItemListeners()
  itemNotifyQueued = false
  local arrived = BS._arrivedItems
  BS._arrivedItems = {}
  for _, fn in pairs(itemListeners) do
    if type(fn) == "function" then pcall(fn, arrived) end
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
function BS.itemInfo(itemID, fallbackName, fallbackIcon, liveName, liveIcon, liveLink)
  local id = (not isSecretVal(itemID)) and tonumber(itemID) or nil
  local name = cleanStr(liveName)
  if isPlaceholderName(name) then name = "" end
  local icon = (not isPlaceholderIcon(liveIcon)) and liveIcon or nil
  local link, quality, ilvl, reqLv = cleanStr(liveLink), 1, 0, 0
  local hasLiveName = (name ~= "")
  local hasLiveIcon = (icon ~= nil)

  if id then
    local cached = itemCache[id]
    if cached then
      if not hasLiveName and cached.name and not isPlaceholderName(cached.name) then name = cached.name; hasLiveName = true end
      if not hasLiveIcon and not isPlaceholderIcon(cached.icon) then icon = cached.icon; hasLiveIcon = true end
      if link == "" then link = cleanStr(cached.link) end
      quality = cached.quality or 1
      ilvl = cached.ilvl or 0
      reqLv = cached.reqLv or 0
    end

    local needFull = not (hasLiveName and hasLiveIcon)
    local needLink = (link == "") and not itemLinkPending[id]
    if needFull or needLink then
      -- 2. GetItemInfo / C_Item.GetItemInfo (also populates hyperlink even when liveName & liveIcon were passed)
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

      -- Memoize only fully resolved results WITH a real hyperlink; never freeze empty link permanently
      if hasLiveName and hasLiveIcon and link ~= "" then
        itemLinkPending[id] = nil
        itemPending[id] = nil
        itemCache[id] = {
          name = name,
          icon = icon,
          link = link,
          quality = quality,
          ilvl = ilvl,
          reqLv = reqLv,
        }
      elseif hasLiveName and hasLiveIcon then
        if not itemLinkPending[id] then
          itemLinkPending[id] = true
          if type(C_Item) == "table" and type(C_Item.RequestLoadItemDataByID) == "function" then
            try(C_Item.RequestLoadItemDataByID, id)
          end
        end
      else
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
  pcall(itemEvFrame.RegisterEvent, itemEvFrame, "BAG_UPDATE_DELAYED")
  pcall(itemEvFrame.RegisterEvent, itemEvFrame, "PLAYER_EQUIPMENT_CHANGED")
  itemEvFrame:SetScript("OnEvent", function(_, event, itemID, success)
    if event == "BAG_UPDATE_DELAYED" then
      BS.bumpBagRev()
      return
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
      BS.bumpEquipRev()
      return
    end
    if event ~= "GET_ITEM_INFO_RECEIVED" then return end
    if isSecretVal(itemID) or type(itemID) ~= "number" then return end
    if not itemPending[itemID] and not itemLinkPending[itemID] then return end
    itemPending[itemID] = nil
    itemLinkPending[itemID] = nil
    itemCache[itemID] = nil
    if success == false then return end
    BS._arrivedItems[itemID] = true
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
  poisons        = { open = { "IG_ABILITY_OPEN", 836 },        close = { "IG_ABILITY_CLOSE", 837 } },
  blacksmithing  = { open = { "IG_CHARACTER_INFO_OPEN", 839 }, close = { "IG_CHARACTER_INFO_CLOSE", 840 } },
  smelting       = { open = { "IG_CHARACTER_INFO_OPEN", 839 }, close = { "IG_CHARACTER_INFO_CLOSE", 840 } },
  tailoring      = { open = { "IG_QUEST_LOG_OPEN", 844 },      close = { "IG_QUEST_LOG_CLOSE", 845 } },
  firstaid       = { open = { "IG_QUEST_LOG_OPEN", 844 },      close = { "IG_QUEST_LOG_CLOSE", 845 } },
  leatherworking = { open = { "IG_BACKPACK_OPEN", 862 },       close = { "IG_BACKPACK_CLOSE", 863 } },
  cooking        = { open = { "IG_BACKPACK_OPEN", 862 },       close = { "IG_BACKPACK_CLOSE", 863 } },
  engineering    = { open = { "IG_MAINMENU_OPTION", 852 },     close = { "IG_MAINMENU_CLOSE", 851 } },
  fishing        = { open = { "IG_BACKPACK_OPEN", 862 },       close = { "IG_BACKPACK_CLOSE", 863 } },
  overview       = { open = { "IG_SPELLBOOK_OPEN", 829 },      close = { "IG_SPELLBOOK_CLOSE", 830 } },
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
local function resolveTargetScale(frame, st)
  if st and type(st.targetScale) == "number" and st.targetScale > 0 then
    return st.targetScale
  end
  if frame and type(frame._ffTargetScale) == "number" and frame._ffTargetScale > 0 then
    return frame._ffTargetScale
  end
  if frame and frame._ffScaleKey and BS.getWindowScale then
    return BS.getWindowScale(frame, frame._ffScaleKey)
  end
  return 1.0
end

local function settleOpenAnim(frame)
  local st = frame and frame._ffOpenAnim
  if not st then return end
  st.active = false
  st.seq = (st.seq or 0) + 1
  if st.driver then st.driver:SetScript("OnUpdate", nil) end
  local targetScale = resolveTargetScale(frame, st)
  try(frame.SetScale, frame, targetScale)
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
  if BS.snapFrame then
    pcall(BS.snapFrame, frame)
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
  local targetScale = resolveTargetScale(frame, st)
  local scale = targetScale * (0.86 + 0.14 * outBack)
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

-- Whether what's opening now was picked on the T pie: it's up, or still folding away. Only then does a profession
-- window play its opening (the Director, 23 Dec: none on K); from anywhere else it's there at once. Read it as the
-- game's window opens, before any wait: the pie is gone a moment later.
function BS.isFromPie()
  local wheel = ns.rpWheel
  if type(wheel) ~= "table" then return false end
  return wheel.isOpen == true or (type(wheel.frame) == "table" and try(wheel.frame.IsShown, wheel.frame) == true)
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
  st.targetScale = (frame._ffTargetScale and frame._ffTargetScale > 0) and frame._ffTargetScale
    or (frame._ffScaleKey and BS.getWindowScale and BS.getWindowScale(frame, frame._ffScaleKey))
    or 1.0
  st.dur = max(0.08, num(st.opts.dur, 0.24))
  st.t = 0
  st.active = true
  st.seq = (st.seq or 0) + 1
  local seq = st.seq

  applyOpenFrame(frame, st)

  if st.driver then
    if not st.onUpdate then
      st.onUpdate = function(_, dt)
        BS.stepOpenAnim(frame, min(max(num(dt, 0), 0), 0.05))
      end
    end
    st.driver:SetScript("OnUpdate", st.onUpdate)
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
-- or its descendants) inherits combat lockdown protection - blocking both :Hide() and :StartMoving()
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
    setHoveredVisual(visualBtn, visualBtn._ffBtnSkin, false)
    try(visualBtn.UnlockHighlight, visualBtn)
    local fn = visualBtn.GetScript and visualBtn:GetScript("OnLeave")
    if type(fn) == "function" then pcall(fn, visualBtn) end
  end)
  ov:SetScript("OnMouseDown", function(_, button)
    if visualBtn._ffBtnSkin then
      setPressedVisual(visualBtn, visualBtn._ffBtnSkin, true)
    else
      local fn = visualBtn.GetScript and visualBtn:GetScript("OnMouseDown")
      if type(fn) == "function" then pcall(fn, visualBtn, button) end
    end
  end)
  ov:SetScript("OnMouseUp", function(_, button)
    if visualBtn._ffBtnSkin then
      setPressedVisual(visualBtn, visualBtn._ffBtnSkin, false)
    else
      local fn = visualBtn.GetScript and visualBtn:GetScript("OnMouseUp")
      if type(fn) == "function" then pcall(fn, visualBtn, button) end
    end
  end)
  ov:SetScript("OnHide", function()
    setPressedVisual(visualBtn, visualBtn._ffBtnSkin, false)
    setHoveredVisual(visualBtn, visualBtn._ffBtnSkin, false)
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

  if type(opts.onDragStart) == "function" then
    try(ov.RegisterForDrag, ov, "LeftButton")
    ov:SetScript("OnDragStart", function(self)
      pcall(opts.onDragStart, self, visualBtn)
    end)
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

  if type(ov.SetEnabled) == "function" and ov._ffOvEn ~= en then
    ov._ffOvEn = en
    try(ov.SetEnabled, ov, en)
  end

  local hostStrata = type(hostWin.GetFrameStrata) == "function" and try(hostWin.GetFrameStrata, hostWin) or nil
  local strata = opts.strata or (type(hostStrata) == "string" and hostStrata ~= "" and hostStrata) or "DIALOG"
  local hostLvl = num(try(hostWin.GetFrameLevel, hostWin), 1)
  local visLvl = num(try(visualBtn.GetFrameLevel, visualBtn), 1)
  local lvl = opts.level or max(10, hostLvl + 20, visLvl + 10)
  if ov._ffOvStrata ~= strata then
    ov._ffOvStrata = strata
    try(ov.SetFrameStrata, ov, strata)
  end
  if ov._ffOvLvl ~= lvl then
    ov._ffOvLvl = lvl
    try(ov.SetFrameLevel, ov, lvl)
  end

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
    local hostUp = isFrameVisible(hostWin)
    if not hostUp then
      if hostWin._ffOvAllHidden then return end
      for _, rec in ipairs(list) do
        if rec.ov and rec.ov:IsShown() then
          setPressedVisual(rec.visualBtn, rec.visualBtn and rec.visualBtn._ffBtnSkin, false)
          try(rec.visualBtn.UnlockHighlight, rec.visualBtn)
          try(rec.ov.Hide, rec.ov)
        end
      end
      hostWin._ffOvAllHidden = true
      return
    end
    hostWin._ffOvAllHidden = false
    for _, rec in ipairs(list) do
      syncOverlayRec(rec)
    end
    return
  end
  for hw, list in pairs(secHosts) do
    local hostUp = isFrameVisible(hw)
    if not hostUp then
      if not hw._ffOvAllHidden then
        for _, rec in ipairs(list) do
          if rec.ov and rec.ov:IsShown() then
            setPressedVisual(rec.visualBtn, rec.visualBtn and rec.visualBtn._ffBtnSkin, false)
            try(rec.visualBtn.UnlockHighlight, rec.visualBtn)
            try(rec.ov.Hide, rec.ov)
          end
        end
        hw._ffOvAllHidden = true
      end
    else
      hw._ffOvAllHidden = false
      for _, rec in ipairs(list) do
        syncOverlayRec(rec)
      end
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
    if isFrameVisible(hostWin) then
      hostWin._ffOvAllHidden = false
      syncOverlayRec(existing)
    end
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

  -- Hook visualBtn show/hide so overlay visibility tracks it automatically (single-rec fast path!)
  if type(visualBtn.HookScript) == "function" then
    local function syncVis()
      if secInLockdown() then return end
      if not isFrameVisible(hostWin) then
        if rec.ov and rec.ov:IsShown() then try(rec.ov.Hide, rec.ov) end
        return
      end
      hostWin._ffOvAllHidden = false
      pcall(syncOverlayRec, rec)
    end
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
  if isFrameVisible(hostWin) then
    hostWin._ffOvAllHidden = false
    syncOverlayRec(rec)
  elseif rec.ov and rec.ov:IsShown() then
    try(rec.ov.Hide, rec.ov)
  end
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


-- --------------------------------------- Shared Panel Typography Engine (SLUG) --
-- Director-approved panel typography: Larger Text + WoW 12.0 GPU vector SLUG + Pixel Snap.
-- Three live-switchable modes (/ff uifont friz|nunito|crisp or /ffuifont), persisted in
-- FantasyForceDB.uiFont, with graceful fallback on clients without SLUG support.
BS.FONT_MODE_DEFAULT = "friz"
BS.FONT_MODES = {
  friz = {
    key = "friz",
    name = "Friz Quadrata + SLUG (default)",
    bodyFile = BS.GAME_FONT,
    bodyFlags = "SLUG",
    heroFile = BS.GAME_FONT,
    heroFlags = "SLUG",
    titleFile = BS.TITLE_FONT,
    titleFlags = "OUTLINE, SLUG",
  },
  nunito = {
    key = "nunito",
    name = "Nunito Bold + SLUG (Character Panel match)",
    bodyFile = BS.NUNITO_FONT,
    bodyFlags = "SLUG",
    heroFile = BS.NUNITO_FONT,
    heroFlags = "SLUG",
    titleFile = BS.TITLE_FONT,
    titleFlags = "OUTLINE, SLUG",
  },
  crisp = {
    key = "crisp",
    name = "Native hinted Friz Quadrata (no SLUG)",
    bodyFile = BS.GAME_FONT,
    bodyFlags = "",
    heroFile = BS.GAME_FONT,
    heroFlags = "",
    titleFile = BS.TITLE_FONT,
    titleFlags = "OUTLINE",
  },
}

BS.TEXT_ROLES = {
  title       = { kind = "title", size = 18, shadowX = 1, shadowY = -1, shadowA = 0.96 },
  heroName    = { kind = "body",  size = 16, shadowX = 1, shadowY = -1, shadowA = 0.96 },
  heroBtn     = { kind = "hero",  size = 15, shadowX = 1, shadowY = -1, shadowA = 0.98 },
  rowName     = { kind = "body",  size = 12, shadowX = 1, shadowY = -1, shadowA = 0.96 },
  reagentName = { kind = "body",  size = 12, shadowX = 1, shadowY = -1, shadowA = 0.96 },
  section     = { kind = "body",  size = 12, shadowX = 1, shadowY = -1, shadowA = 0.95 },
  req         = { kind = "body",  size = 12, shadowX = 1, shadowY = -1, shadowA = 0.96 },
  body        = { kind = "body",  size = 12, shadowX = 1, shadowY = -1, shadowA = 0.94 },
  rowSub      = { kind = "body",  size = 11, shadowX = 1, shadowY = -1, shadowA = 0.94 },
  chip        = { kind = "body",  size = 11, shadowX = 1, shadowY = -1, shadowA = 0.95 },
  badge       = { kind = "body",  size = 11, shadowX = 1, shadowY = -1, shadowA = 0.96 },
  button      = { kind = "body",  size = 11, shadowX = 1, shadowY = -1, shadowA = 0.95 },
  bar         = { kind = "body",  size = 11, shadowX = 1, shadowY = -1, shadowA = 0.96 },
}

BS._styledTexts = setmetatable({}, { __mode = "k" })

local function resolveFontMode(mode)
  local k = type(mode) == "string" and mode:lower():gsub("^%s+", ""):gsub("%s+$", "") or nil
  if k and BS.FONT_MODES[k] then return BS.FONT_MODES[k] end
  local saved = type(FantasyForceDB) == "table" and type(FantasyForceDB.uiFont) == "string" and FantasyForceDB.uiFont:lower() or nil
  if saved and BS.FONT_MODES[saved] then return BS.FONT_MODES[saved] end
  return BS.FONT_MODES[BS.FONT_MODE_DEFAULT]
end

function BS.getFontMode()
  return resolveFontMode(nil).key
end

local function stripSlugFlag(flags)
  local s = tostring(flags or "")
  s = s:gsub(",?%s*SLUG", ""):gsub("SLUG%s*,?", ""):gsub("^%s+", ""):gsub("%s+$", "")
  return s
end

local function applyStyledRecord(fs, rec, modeSpec)
  if not (fs and rec) then return false end
  local spec = modeSpec or resolveFontMode(nil)
  local roleSpec = BS.TEXT_ROLES[rec.role] or BS.TEXT_ROLES.body
  local kind = roleSpec.kind or "body"
  local file, flags
  if kind == "title" then
    file, flags = spec.titleFile, spec.titleFlags
  elseif kind == "hero" then
    file, flags = spec.heroFile, spec.heroFlags
  else
    file, flags = spec.bodyFile, spec.bodyFlags
    if rec.outline then
      flags = (flags ~= "") and ("OUTLINE, " .. flags) or "OUTLINE"
    end
  end
  local sz = max(11, num(rec.size, roleSpec.size or 12))
  local ok = false
  if type(fs.SetFont) == "function" then
    local callOk, res = pcall(fs.SetFont, fs, file, sz, flags)
    if not callOk or res == false then
      local noSlugFlags = stripSlugFlag(flags)
      if noSlugFlags ~= flags then
        BS.noSlug = true
        callOk, res = pcall(fs.SetFont, fs, file, sz, noSlugFlags)
      end
      if (not callOk or res == false) and file ~= BS.GAME_FONT then
        callOk, res = pcall(fs.SetFont, fs, BS.GAME_FONT, sz, noSlugFlags)
      end
    end
    ok = (callOk and res ~= false) and true or false
  end
  if type(fs.SetShadowOffset) == "function" then
    try(fs.SetShadowOffset, fs, num(rec.shadowX, roleSpec.shadowX or 1), num(rec.shadowY, roleSpec.shadowY or -1))
  end
  if type(fs.SetShadowColor) == "function" then
    try(fs.SetShadowColor, fs, 0, 0, 0, clamp01(num(rec.shadowA, roleSpec.shadowA or 0.96)))
  end
  return ok
end

-- Styles and registers a FontString so live /ff uifont switches update every open panel in place.
function BS.styleText(fs, role, opts)
  if not fs then return false end
  opts = type(opts) == "table" and opts or {}
  local r = (type(role) == "string" and BS.TEXT_ROLES[role]) and role or "body"
  local rec = {
    role = r,
    size = opts.size,
    outline = opts.outline and true or false,
    shadowX = opts.shadowX,
    shadowY = opts.shadowY,
    shadowA = opts.shadowA,
  }
  BS._styledTexts[fs] = rec
  return applyStyledRecord(fs, rec, resolveFontMode(nil))
end

function BS.setFontMode(mode)
  local k = type(mode) == "string" and mode:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
  local spec = BS.FONT_MODES[k]
  if not spec then return nil end
  if type(FantasyForceDB) ~= "table" then FantasyForceDB = {} end
  FantasyForceDB.uiFont = spec.key
  for fs, rec in pairs(BS._styledTexts) do
    applyStyledRecord(fs, rec, spec)
  end
  return spec.key
end

function BS.uiFontCmd(rest)
  local arg = cleanStr(rest):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if arg ~= "" and BS.FONT_MODES[arg] then
    local picked = BS.setFontMode(arg)
    local spec = BS.FONT_MODES[picked]
    local line = "Panel font switched live to " .. spec.key .. " (" .. spec.name .. ")."
    if BS.noSlug and spec.key ~= "crisp" then
      line = line .. " (This client lacks SLUG vector rendering; fell back cleanly.)"
    end
    return line
  end
  local cur = resolveFontMode(nil)
  return "Panel font: " .. cur.key .. " (" .. cur.name .. "). Switch live: /ff uifont friz | nunito | crisp"
end
ns.uiFontCmd = BS.uiFontCmd

-- Hook /ff uifont cleanly onto SlashCmdList["FANTASYFORCE"] without touching FantasyForce.lua,
-- plus register standalone /ffuifont slash helper.
if type(SlashCmdList) == "table" then
  local origFF = SlashCmdList["FANTASYFORCE"]
  if type(origFF) == "function" and not BS._ffSlashHooked then
    BS._ffSlashHooked = true
    SlashCmdList["FANTASYFORCE"] = function(msg)
      local typed = cleanStr(msg):gsub("^%s+", ""):gsub("%s+$", "")
      local low = typed:lower()
      if low == "uifont" or low:sub(1, 7) == "uifont " then
        local line = BS.uiFontCmd(typed:sub(8))
        if line and type(ns.print) == "function" then ns.print(line) end
        return
      end
      return origFF(msg)
    end
  end
  SLASH_FFUIFONT1 = "/ffuifont"
  SlashCmdList["FFUIFONT"] = function(msg)
    local line = BS.uiFontCmd(msg)
    if line and type(ns.print) == "function" then ns.print(line) end
  end
end

-- ------------------------------------------- Physical Monitor Pixel Snapping --
-- Snaps a window's SetPoint anchor offsets onto exact physical monitor pixel boundaries
-- so borders, hairline dividers, and glyphs never land on blurry .5px sub-pixels.
function BS.snapFrame(frame)
  if not frame then return nil end
  local _, physH = try(GetPhysicalScreenSize)
  physH = num(physH, 1080)
  if physH <= 0 then physH = 1080 end
  local effScale = num(try(frame.GetEffectiveScale, frame), 0)
  if effScale <= 0 then
    local fScale = num(try(frame.GetScale, frame), 1)
    local uScale = num(try(UIParent and UIParent.GetEffectiveScale, UIParent), 1)
    effScale = max(0.01, fScale * max(0.01, uScale))
  end
  local px = (768 / physH) / effScale
  if px <= 0 then px = 1 end
  local pt, rel, rpt, ox, oy = try(frame.GetPoint, frame, 1)
  if not pt then return nil, nil, px end
  ox = num(ox, 0)
  oy = num(oy, 0)
  local sx = floor(ox / px + 0.5) * px
  local sy = floor(oy / px + 0.5) * px
  if math.abs(sx - ox) > 0.0001 or math.abs(sy - oy) > 0.0001 then
    local isProt = type(frame.IsProtected) == "function" and try(frame.IsProtected, frame) == true
    if not (isProt and secInLockdown()) then
      pcall(frame.ClearAllPoints, frame)
      pcall(frame.SetPoint, frame, pt, rel, rpt, sx, sy)
    end
  end
  return sx, sy, px
end

-- ------------------------------------------- Native WoW Hover Tooltips --
local function tooltipPopulated(tt)
  if not tt then return false end
  if type(tt._text) == "string" and tt._text ~= "" then return true end
  if type(tt.NumLines) == "function" then
    local n = num(try(tt.NumLines, tt), 0)
    if n > 0 then return true end
  end
  return false
end

-- Displays full native WoW hover tooltip for any recipe (Classic TradeSkill, Classic Craft Enchanting,
-- Modern C_TradeSkillUI, ItemID, Hyperlink, or fallback) + station requirements + Shift-click hint.
function BS.showRecipeTooltip(owner, recipe, opts)
  if not (owner and recipe and GameTooltip) then return false end
  opts = type(opts) == "table" and opts or {}
  local tt = GameTooltip
  try(tt.SetOwner, tt, owner, opts.anchor or "ANCHOR_RIGHT")

  local api = recipe.api
  local populated = false
  if api == "craft" and recipe.index and type(tt.SetCraftSpell) == "function" then
    local ok = pcall(tt.SetCraftSpell, tt, recipe.index)
    populated = ok and tooltipPopulated(tt)
  elseif (api == "classic" or api == nil) and recipe.index and type(tt.SetTradeSkillItem) == "function" then
    local ok = pcall(tt.SetTradeSkillItem, tt, recipe.index)
    populated = ok and tooltipPopulated(tt)
  elseif api == "modern" and recipe.recipeID and type(tt.SetRecipeResultItem) == "function" then
    local ok = pcall(tt.SetRecipeResultItem, tt, recipe.recipeID)
    populated = ok and tooltipPopulated(tt)
  end

  if not populated then
    local link = cleanStr(recipe.itemLink)
    if link == "" then link = cleanStr(recipe.recipeLink) end
    if recipe.itemID and type(tt.SetItemByID) == "function" then
      local ok = pcall(tt.SetItemByID, tt, recipe.itemID)
      populated = ok and tooltipPopulated(tt)
    end
    if not populated and link ~= "" and type(tt.SetHyperlink) == "function" then
      local ok = pcall(tt.SetHyperlink, tt, link)
      populated = ok and tooltipPopulated(tt)
    end
    if not populated then
      try(tt.SetText, tt, cleanStr(recipe.name) ~= "" and recipe.name or "Recipe", 1.00, 0.90, 0.48)
      local sum = cleanStr(recipe.summary or recipe.buffNote)
      if sum ~= "" then
        try(tt.AddLine, tt, sum, 0.94, 0.90, 0.82, true)
      end
    end
  end

  -- Append station / tool requirement lines cleanly
  local tools = recipe.tools
  if type(tools) == "table" and type(tools.list) == "table" and #tools.list > 0 then
    for _, rq in ipairs(tools.list) do
      if rq.met then
        try(tt.AddLine, tt, "Requires: " .. tostring(rq.name) .. " (Ready)", 0.44, 0.96, 0.58, false)
      else
        try(tt.AddLine, tt, "Requires: " .. tostring(rq.name) .. " (Missing)", 1.00, 0.42, 0.36, false)
      end
    end
  end

  if type(opts.extraLines) == "table" then
    for _, el in ipairs(opts.extraLines) do
      if type(el) == "table" and el[1] then
        try(tt.AddLine, tt, el[1], el[2] or 0.90, el[3] or 0.88, el[4] or 0.80, el[5] ~= false)
      end
    end
  end

  try(tt.AddLine, tt, "Shift-click to link / search", 0.78, 0.72, 0.56, false)
  try(tt.Show, tt)
  return true
end

-- Secret-safe live item resolver shared by reagent tooltips and Shift-click item linking.
-- Tries: existing link/ID -> live TradeSkill/Craft reagent link -> GetItemInfo(id) ->
-- GetItemInfo(name) -> player bag scan (case-insensitive name match), caching back onto reagent.
local function resolveLiveItem(link, name, itemID, recipe, reagentIdx, reagentTbl)
  local cleanLink = cleanStr(link)
  local cleanName = cleanStr(name)
  local id = (not isSecretVal(itemID)) and tonumber(itemID) or nil
  if not id and cleanLink ~= "" then
    id = tonumber(cleanLink:match("Hitem:(%d+)"))
  end

  -- 2. Live TradeSkill / Craft reagent link
  if cleanLink == "" and type(recipe) == "table" and recipe.index and reagentIdx then
    local liveL = ""
    if recipe.api == "classic" and type(GetTradeSkillReagentItemLink) == "function" then
      liveL = cleanStr(try(GetTradeSkillReagentItemLink, recipe.index, reagentIdx))
    elseif recipe.api == "craft" and type(GetCraftReagentItemLink) == "function" then
      liveL = cleanStr(try(GetCraftReagentItemLink, recipe.index, reagentIdx))
    end
    if liveL ~= "" then
      cleanLink = liveL
      if not id then id = tonumber(cleanLink:match("Hitem:(%d+)")) end
    end
  end

  local getInfo = (type(C_Item) == "table" and C_Item.GetItemInfo) or GetItemInfo

  -- 3. GetItemInfo(id)
  if (cleanLink == "" or cleanName == "") and id and type(getInfo) == "function" then
    local gn, gl = try(getInfo, id)
    if cleanLink == "" then cleanLink = cleanStr(gl) end
    local cgn = cleanStr(gn)
    if cleanName == "" and not isPlaceholderName(cgn) then cleanName = cgn end
  end

  -- 4. GetItemInfo(name) (works immediately in WoW for items in bags/cache like Spider's Silk)
  if (cleanLink == "" or not id) and cleanName ~= "" and not isPlaceholderName(cleanName) and type(getInfo) == "function" then
    local gn, gl = try(getInfo, cleanName)
    local cgl = cleanStr(gl)
    if cleanLink == "" and cgl ~= "" then cleanLink = cgl end
    local cgn = cleanStr(gn)
    if cleanName == "" and not isPlaceholderName(cgn) then cleanName = cgn end
    if not id and cleanLink ~= "" then id = tonumber(cleanLink:match("Hitem:(%d+)")) end
  end

  -- 5. Player bag scan matching item name case-insensitively
  if cleanLink == "" and cleanName ~= "" and not isPlaceholderName(cleanName) then
    local numSlotsFn = (type(C_Container) == "table" and C_Container.GetContainerNumSlots) or GetContainerNumSlots
    local itemLinkFn = (type(C_Container) == "table" and C_Container.GetContainerItemLink) or GetContainerItemLink
    if type(numSlotsFn) == "function" and type(itemLinkFn) == "function" then
      local wantLower = string.lower(cleanName)
      local maxBag = (type(NUM_BAG_SLOTS) == "number" and not isSecretVal(NUM_BAG_SLOTS)) and NUM_BAG_SLOTS or 4
      for bag = 0, maxBag do
        local slots = num(try(numSlotsFn, bag), 0)
        for slot = 1, slots do
          local bl = cleanStr(try(itemLinkFn, bag, slot))
          if bl ~= "" then
            local bn = bl:match("|h%[(.-)%]|h")
            if bn and string.lower(bn) == wantLower then
              cleanLink = bl
              break
            end
          end
        end
        if cleanLink ~= "" then break end
      end
    end
  end

  -- 6. Parse itemID / name from resolved link and cache back onto reagent table when present
  if not id and cleanLink ~= "" then
    id = tonumber(cleanLink:match("Hitem:(%d+)"))
  end
  if cleanName == "" and cleanLink ~= "" then
    cleanName = cleanLink:match("|h%[(.-)%]|h") or ""
  end

  local targetReg = type(reagentTbl) == "table" and reagentTbl or nil
  if not targetReg and type(recipe) == "table" and type(recipe.reagents) == "table" and reagentIdx then
    local cand = recipe.reagents[reagentIdx]
    if type(cand) == "table" then targetReg = cand end
  end
  if targetReg then
    if cleanLink ~= "" and cleanStr(targetReg.link) == "" then targetReg.link = cleanLink end
    if id and not targetReg.id then targetReg.id = id end
  end

  return cleanLink, cleanName, id
end

-- Displays full native WoW hover tooltip for any reagent or material chip + bag count + Shift-click hint.
function BS.showReagentTooltip(owner, reagent, opts)
  if not (owner and reagent and GameTooltip) then return false end
  opts = type(opts) == "table" and opts or {}
  local tt = GameTooltip
  try(tt.SetOwner, tt, owner, opts.anchor or "ANCHOR_RIGHT")

  local recipe = opts.recipe
  local link, name, id = resolveLiveItem(reagent.link, reagent.name, reagent.id, recipe, reagent.index, reagent)
  local populated = false
  if recipe and recipe.api == "classic" and recipe.index and reagent.index and type(tt.SetTradeSkillItem) == "function" then
    local ok = pcall(tt.SetTradeSkillItem, tt, recipe.index, reagent.index)
    populated = ok and tooltipPopulated(tt)
  elseif recipe and recipe.api == "craft" and recipe.index and reagent.index and type(tt.SetCraftItem) == "function" then
    local ok = pcall(tt.SetCraftItem, tt, recipe.index, reagent.index)
    populated = ok and tooltipPopulated(tt)
  end

  if not populated then
    if id and type(tt.SetItemByID) == "function" then
      local ok = pcall(tt.SetItemByID, tt, id)
      populated = ok and tooltipPopulated(tt)
    end
    if not populated and link ~= "" and type(tt.SetHyperlink) == "function" then
      local ok = pcall(tt.SetHyperlink, tt, link)
      populated = ok and tooltipPopulated(tt)
    end
    if not populated and id and type(tt.SetHyperlink) == "function" then
      local ok = pcall(tt.SetHyperlink, tt, "item:" .. tostring(id))
      populated = ok and tooltipPopulated(tt)
    end
    if not populated then
      try(tt.SetText, tt, (name ~= "") and name or "Reagent", 1.00, 0.90, 0.48)
      if id and type(C_Item) == "table" and type(C_Item.RequestLoadItemDataByID) == "function" then
        try(C_Item.RequestLoadItemDataByID, id)
      end
    end
  end

  local have = reagent.have
  local need = reagent.need or reagent.count
  if have ~= nil then
    if need ~= nil then
      try(tt.AddLine, tt, "In bags: " .. tostring(have) .. "  (need " .. tostring(need) .. ")", 0.92, 0.92, 0.86, false)
    else
      try(tt.AddLine, tt, "In bags: " .. tostring(have), 0.94, 0.92, 0.84, false)
    end
  end

  if type(opts.extraLines) == "table" then
    for _, el in ipairs(opts.extraLines) do
      if type(el) == "table" and el[1] then
        try(tt.AddLine, tt, el[1], el[2] or 0.88, el[3] or 0.84, el[4] or 0.72, el[5] ~= false)
      end
    end
  end

  try(tt.AddLine, tt, "Shift-click to link / search", 0.78, 0.72, 0.56, false)
  try(tt.Show, tt)
  return true
end

-- ------------------------------------------- Shift-Click Link & AH Search Paste --
-- Handles Shift-click (link into chat OR paste item name into Auction House / Bank / panel EditBox)
-- and Ctrl-click (DressUpItemLink). Returns true when handled so normal click action is suppressed.
function BS.handleItemClick(link, name, itemID, recipe, reagentIdx)
  local cleanLink, cleanName, id = resolveLiveItem(link, name, itemID, recipe, reagentIdx)
  if cleanLink == "" and id and cleanName ~= "" and not isPlaceholderName(cleanName) then
    cleanLink = "|cffffffff|Hitem:" .. tostring(id) .. "::::::::::|h[" .. cleanName .. "]|h|r"
  end

  if try(IsShiftKeyDown) then
    local CL = type(ns) == "table" and ns.RpChaseLoot -- its Add box has the keyboard: the item is meant for it
    if CL and CL.takeLink and (CL.takeLink(cleanLink) or CL.takeLink(cleanName)) then return true end
    local focus = try(GetCurrentKeyBoardFocus)
    local inserted = false
    if cleanLink ~= "" then
      local insertFn = (type(ChatEdit_InsertLink) == "function" and ChatEdit_InsertLink)
        or (type(ChatFrameUtil) == "table" and type(ChatFrameUtil.InsertLink) == "function" and ChatFrameUtil.InsertLink)
        or nil
      if insertFn then
        local ok, res = pcall(insertFn, cleanLink)
        if ok and res then inserted = true end
      end
    end
    if not inserted and focus and type(focus.Insert) == "function" then
      local vis = (type(focus.IsVisible) ~= "function") or (try(focus.IsVisible, focus) ~= false)
      if vis then
        local paste = (cleanName ~= "") and cleanName or cleanLink
        if paste ~= "" then
          pcall(focus.Insert, focus, paste)
          inserted = true
        end
      end
    end
    if not inserted and cleanLink ~= "" and type(HandleModifiedItemClick) == "function" then
      pcall(HandleModifiedItemClick, cleanLink)
      inserted = true
    end
    return true
  end

  if try(IsControlKeyDown) and cleanLink ~= "" then
    if type(DressUpItemLink) == "function" then
      pcall(DressUpItemLink, cleanLink)
      return true
    elseif type(HandleModifiedItemClick) == "function" then
      pcall(HandleModifiedItemClick, cleanLink)
      return true
    end
  end

  return false
end

-- ------------------------------------------- Crafting Station & Tool Requirements --
-- Secret-safe reader across Classic TradeSkill (GetTradeSkillTools), Classic Craft (GetCraftSpellFocus),
-- and Modern C_TradeSkillUI (GetRecipeRequirements).
local EMPTY_TOOLS = {
  list = {},
  missing = {},
  allMet = true,
  summary = "",
  missingSummary = "",
}

function BS.readTools(mode, idxOrID, toolCache)
  local list, missing, names
  local cacheKey
  local function push(rawName, met)
    local plain = cleanStr(rawName):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if plain == "" then return end
    if not list then list, missing, names = {}, {}, {} end
    local ok = met and true or false
    list[#list + 1] = { name = plain, met = ok }
    names[#names + 1] = plain
    if not ok then missing[#missing + 1] = plain end
  end

  local function parsePairs(fn, arg)
    if type(fn) ~= "function" or arg == nil then return nil end
    local ok, v1, v2, v3, v4, v5, v6, v7, v8, v9, v10 = pcall(fn, arg)
    if not ok or v1 == nil then return EMPTY_TOOLS end
    if toolCache and v3 == nil and v4 == nil and not isSecretVal(v1) and type(v1) == "string" then
      local k2 = (not isSecretVal(v2)) and tostring(v2) or "?"
      cacheKey = v1 .. "\31" .. k2
      local hit = toolCache[cacheKey]
      if hit then return hit end
    end
    local vals = { v1, v2, v3, v4, v5, v6, v7, v8, v9, v10 }
    local i = 1
    while i <= 10 do
      local v = vals[i]
      if v == nil then
        i = i + 1
      elseif not isSecretVal(v) and type(v) == "string" and v ~= "" then
        local nxt = vals[i + 1]
        local met
        if nxt ~= nil and not isSecretVal(nxt) and (type(nxt) == "boolean" or type(nxt) == "number") then
          met = (nxt == true) or (type(nxt) == "number" and nxt ~= 0)
          i = i + 2
        else
          local rHex, gHex, bHex = v:match("|c%x%x(%x%x)(%x%x)(%x%x)")
          if rHex then
            local rr = tonumber(rHex, 16) or 255
            local gg = tonumber(gHex, 16) or 255
            local bb = tonumber(bHex, 16) or 255
            met = not (rr >= 180 and gg <= 96 and bb <= 96)
          else
            -- Classic GetTradeSkillTools returns (name, nil) when missing, (name, 1) when met
            met = false
          end
          i = i + 1
        end
        push(v, met)
      else
        i = i + 1
      end
    end
    return nil
  end

  if mode == "modern" then
    if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetRecipeRequirements) == "function" and idxOrID ~= nil then
      local reqs = try(C_TradeSkillUI.GetRecipeRequirements, idxOrID)
      if type(reqs) == "table" and not isSecretVal(reqs) then
        if #reqs == 0 then return EMPTY_TOOLS end
        if toolCache and #reqs == 1 and type(reqs[1]) == "table" and not isSecretVal(reqs[1])
          and not isSecretVal(reqs[1].name) and type(reqs[1].name) == "string" then
          local m1 = (not isSecretVal(reqs[1].met) and reqs[1].met == true) and "1" or "0"
          cacheKey = "m\31" .. reqs[1].name .. "\31" .. m1
          local hit = toolCache[cacheKey]
          if hit then return hit end
        end
        for _, rq in ipairs(reqs) do
          if type(rq) == "table" and not isSecretVal(rq) then
            local met = rq.met -- may be secret in combat, and a secret can't be compared
            push(rq.name, not isSecretVal(met) and met == true)
          end
        end
      end
    end
  elseif mode == "craft" then
    local cached = parsePairs(GetCraftSpellFocus, idxOrID)
    if cached then return cached end
  else
    local cached = parsePairs(GetTradeSkillTools, idxOrID)
    if cached then return cached end
  end

  if not list then return EMPTY_TOOLS end
  local res = {
    list = list,
    missing = missing,
    allMet = (#missing == 0),
    summary = table.concat(names, ", "),
    missingSummary = table.concat(missing, " & "),
  }
  if toolCache and cacheKey then toolCache[cacheKey] = res end
  return res
end

-- What a recipe still needs, by name: the tools and stations missing, never the ones at hand.
function BS.missingTools(tools)
  if type(tools) ~= "table" then return "Tool" end
  if type(tools.missingSummary) == "string" and tools.missingSummary ~= "" then return tools.missingSummary end
  return type(tools.summary) == "string" and tools.summary ~= "" and tools.summary or "Tool"
end

-- The recipe a workbench shows (ProfStudio, CookingUI, FirstAidUI): the one picked (isPick(recipe)), else the list's
-- first. A pick that drops out of the list by itself (Ready, and its last materials just went into it) stays, so the
-- next click on Craft can't spend another recipe's; it goes once the player changes the view: view is their filter
-- ("auto" while the window picks it), search and tab, as one string. w._pickView = nil: a window just opened. The list's
-- first is the best one not folded away (w.catList.best), if there is one.
function BS.pickedRecipe(w, visible, all, isPick, view)
  local function find(list)
    for _, r in ipairs(list or {}) do if isPick(r) then return r end end
  end
  local sel = find(visible)
  if not sel and w._pickView == view then sel = find(all) end
  w._pickView = view
  return sel or (w.catList and w.catList.best) or visible[1]
end

-- Shared unmistakable riveted Requirement Strip widget for ProfStudio, CookingUI, and FirstAidUI.
function BS.makeReqStrip(parent, w, h)
  if not parent then return nil end
  local f = x.newFrame("Frame", nil, parent)
  if not f then return nil end
  f:SetSize(num(w, 320), num(h, 24))
  local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  fs:SetPoint("LEFT", f, "LEFT", 12, 0)
  fs:SetPoint("RIGHT", f, "RIGHT", -12, 0)
  fs:SetJustifyH("LEFT")
  try(fs.SetWordWrap, fs, false)
  BS.styleText(fs, "req")
  f.label = fs
  f.text = fs
  BS.skinPlaque(f, {
    fill = { 0.34, 0.08, 0.05, 0.98 },
    edge = { 1.00, 0.44, 0.24, 1.00 },
    text = { 1.00, 0.92, 0.62 },
    label = fs,
    fixedWidth = true,
    shadow = false,
  })
  f:Hide()
  return f, fs
end

BS._reqStyleMet = {
  fill = { 0.06, 0.16, 0.10, 0.95 },
  edge = { 0.38, 0.78, 0.50, 0.94 },
  text = { 0.66, 0.98, 0.74 },
}
BS._reqStyleMiss = {
  fill = { 0.34, 0.08, 0.05, 0.98 },
  edge = { 1.00, 0.44, 0.24, 1.00 },
  text = { 1.00, 0.92, 0.62 },
}

function BS.updateReqStrip(strip, tools)
  if not strip then return false end
  if not (type(tools) == "table" and type(tools.list) == "table" and #tools.list > 0) then
    if strip._lastReqShown ~= false then
      strip._lastReqShown = false
      strip._lastReqSum = nil
      strip._lastReqMet = nil
      strip:Hide()
    end
    return false
  end
  local met = tools.allMet and true or false
  local sum = tools.summary or ""
  if strip._lastReqShown == true and strip._lastReqMet == met and strip._lastReqSum == sum then
    return true
  end
  strip._lastReqShown = true
  strip._lastReqMet = met
  strip._lastReqSum = sum
  if met then
    BS.setPlaqueStyle(strip, BS._reqStyleMet)
    if strip.label then
      strip.label:SetText("Requires: " .. sum)
      strip.label:SetTextColor(0.66, 0.98, 0.74)
    end
  else
    BS.setPlaqueStyle(strip, BS._reqStyleMiss)
    if strip.label then
      strip.label:SetText("Requires: " .. sum)
      strip.label:SetTextColor(1.00, 0.92, 0.62)
    end
  end
  strip:Show()
  return true
end

-- ------------------------------------- Proportional Corner-Drag Resize Grip --
BS.SCALE_MIN = 0.70
BS.SCALE_MAX = 1.45
BS.PROF_SCALE_KEY = "prof_shared"
local syncAllProfScales

local function isProfScaleKey(frame, saveKey)
  if frame and frame._ffProfTabs then return true end
  return saveKey == "cooking" or saveKey == "firstaid" or saveKey == "prof_overview"
    or (type(saveKey) == "string" and saveKey:find("^prof_") ~= nil)
end

local function clampScale(s)
  s = num(s, 1.0)
  if s < BS.SCALE_MIN then return BS.SCALE_MIN end
  if s > BS.SCALE_MAX then return BS.SCALE_MAX end
  return floor(s * 100 + 0.5) / 100
end

function BS.getWindowScale(frame, saveKey)
  if isProfScaleKey(frame, saveKey) and type(FantasyForceDB) == "table" and type(FantasyForceDB.windowScales) == "table" then
    local shared = FantasyForceDB.windowScales[BS.PROF_SCALE_KEY]
    if type(shared) == "number" and shared > 0 then
      return clampScale(shared)
    end
  end
  if saveKey and type(FantasyForceDB) == "table" and type(FantasyForceDB.windowScales) == "table" then
    local sv = FantasyForceDB.windowScales[saveKey]
    if type(sv) == "number" and sv > 0 then
      return clampScale(sv)
    end
  end
  if frame and type(frame._ffTargetScale) == "number" and frame._ffTargetScale > 0 then
    return clampScale(frame._ffTargetScale)
  end
  return 1.0
end

function BS.setWindowScale(frame, saveKey, scale, opts)
  if not frame then return 1.0 end
  opts = type(opts) == "table" and opts or (frame._ffResizeOpts or {})
  local newScale = clampScale(scale)
  local oldScale = num(try(frame.GetScale, frame), 1.0)
  if oldScale <= 0 then oldScale = 1.0 end
  local left, top = try(frame.GetLeft, frame), try(frame.GetTop, frame)

  frame._ffTargetScale = newScale
  if saveKey then
    frame._ffScaleKey = saveKey
    if type(FantasyForceDB) ~= "table" then FantasyForceDB = {} end
    if type(FantasyForceDB.windowScales) ~= "table" then FantasyForceDB.windowScales = {} end
    FantasyForceDB.windowScales[saveKey] = newScale
    if isProfScaleKey(frame, saveKey) then
      FantasyForceDB.windowScales[BS.PROF_SCALE_KEY] = newScale
      if syncAllProfScales then syncAllProfScales(newScale, frame) end
    end
    if opts.legacyWinKey then
      if type(FantasyForceDB.windows) ~= "table" then FantasyForceDB.windows = {} end
      if type(FantasyForceDB.windows[opts.legacyWinKey]) ~= "table" then FantasyForceDB.windows[opts.legacyWinKey] = {} end
      FantasyForceDB.windows[opts.legacyWinKey].scale = newScale ~= 1.0 and newScale or nil
    end
  end

  try(frame.SetScale, frame, newScale)
  if left and top and opts.pinTopLeft ~= false then
    local screenL = left * oldScale
    local screenT = top * oldScale
    pcall(frame.ClearAllPoints, frame)
    pcall(frame.SetPoint, frame, "TOPLEFT", UIParent, "BOTTOMLEFT", screenL / newScale, screenT / newScale)
  end

  BS.snapFrame(frame)
  if frame._ffProfTabs and BS.saveProfPos then BS.saveProfPos(frame) end
  if not secInLockdown() and BS.syncSecureOverlays then
    pcall(BS.syncSecureOverlays, frame)
  end
  if type(opts.onResize) == "function" then
    pcall(opts.onResize, newScale, frame)
  end
  return newScale
end

-- Adds a crisp brass/gold 16x16 BOTTOMRIGHT proportional resize grip with top-left pinning,
-- right-click reset to 1.00, 0 idle OnUpdate, combat safety, and automatic saved scale restore.
function BS.addResizeGrip(frame, saveKey, opts)
  if not frame then return nil end
  if frame._ffResizeGrip then return frame._ffResizeGrip end
  opts = type(opts) == "table" and opts or {}
  frame._ffScaleKey = saveKey
  frame._ffResizeOpts = opts

  local savedScale = BS.getWindowScale(frame, saveKey)
  frame._ffTargetScale = savedScale
  if savedScale ~= 1.0 then
    try(frame.SetScale, frame, savedScale)
  end

  local g = x.newFrame("Button", nil, frame)
  if not g then return nil end
  g:SetSize(16, 16)
  local ox = num(opts.offsetX, -4)
  local oy = num(opts.offsetY, 4)
  g:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", ox, oy)
  try(g.SetFrameLevel, g, num(try(frame.GetFrameLevel, frame), 20) + 20)
  try(g.EnableMouse, g, true)

  -- Crisp 3-notch antique-brass corner grip geometry (zero external texture dependency, razor-sharp at every scale)
  local notches = {
    { len = 11, off = 2 },
    { len = 7,  off = 2 },
    { len = 3,  off = 2 },
  }
  local bars = {}
  for idx, n in ipairs(notches) do
    local d = (idx - 1) * 4
    local hBar = g:CreateTexture(nil, "ARTWORK", nil, 2)
    hBar:SetSize(n.len, 2)
    hBar:SetPoint("BOTTOMRIGHT", g, "BOTTOMRIGHT", -n.off, n.off + d)
    paintSolid(hBar, 0.88, 0.72, 0.34, 0.85)
    local vBar = g:CreateTexture(nil, "ARTWORK", nil, 2)
    vBar:SetSize(2, n.len)
    vBar:SetPoint("BOTTOMRIGHT", g, "BOTTOMRIGHT", -(n.off + d), n.off)
    paintSolid(vBar, 0.88, 0.72, 0.34, 0.85)
    bars[#bars + 1] = hBar
    bars[#bars + 1] = vBar
  end
  local hl = g:CreateTexture(nil, "HIGHLIGHT", nil, 4)
  hl:SetAllPoints(g)
  paintSolid(hl, 1.00, 0.88, 0.48, 0.24)
  g._bars = bars

  if ui and ui.tip then
    ui.tip(g, "Resize", "Drag to resize - Right-click to reset")
  end

  local function cursorXY()
    local cx, cy = try(GetCursorPosition)
    local uScale = num(try(UIParent and UIParent.GetEffectiveScale, UIParent), 1)
    if uScale <= 0 then uScale = 1 end
    return num(cx, 0) / uScale, num(cy, 0) / uScale
  end

  local function stopDrag()
    if not g._drag then return end
    g._drag = nil
    g:SetScript("OnUpdate", nil)
    BS.snapFrame(frame)
    if frame._ffProfTabs and BS.saveProfPos then BS.saveProfPos(frame) end
    if isProfScaleKey(frame, saveKey) and syncAllProfScales then
      syncAllProfScales(frame._ffTargetScale or 1.0, frame)
    end
    if not secInLockdown() and BS.syncSecureOverlays then
      pcall(BS.syncSecureOverlays, frame)
    end
    if type(opts.onDragStop) == "function" then
      pcall(opts.onDragStop, frame._ffTargetScale or 1.0, frame)
    end
  end

  g:SetScript("OnMouseDown", function(_, button)
    if button == "RightButton" then
      stopDrag()
      BS.setWindowScale(frame, saveKey, 1.0, opts)
      return
    end
    if button ~= "LeftButton" then return end
    local s = num(try(frame.GetScale, frame), 1.0)
    if s <= 0 then s = 1.0 end
    local left, top = try(frame.GetLeft, frame), try(frame.GetTop, frame)
    if not left or not top then return end
    local cx, cy = cursorXY()
    local reach = (cx - left * s) + (top * s - cy)
    if reach <= 20 then
      local fw, fh = safeSize(frame)
      reach = max(40, (fw + fh) * s)
    end
    g._drag = { scale = s, screenL = left * s, screenT = top * s, reach = reach }
    if x.hideTooltip then x.hideTooltip() end
    g:SetScript("OnUpdate", function()
      local d = g._drag
      if not d then g:SetScript("OnUpdate", nil); return end
      local nx, ny = cursorXY()
      local curReach = (nx - d.screenL) + (d.screenT - ny)
      if curReach <= 20 then return end
      local want = clampScale(d.scale * (curReach / d.reach))
      if math.abs(want - num(try(frame.GetScale, frame), 1.0)) < 0.005 then return end
      frame._ffTargetScale = want
      try(frame.SetScale, frame, want)
      pcall(frame.ClearAllPoints, frame)
      pcall(frame.SetPoint, frame, "TOPLEFT", UIParent, "BOTTOMLEFT", d.screenL / want, d.screenT / want)
      if saveKey then
        if type(FantasyForceDB) ~= "table" then FantasyForceDB = {} end
        if type(FantasyForceDB.windowScales) ~= "table" then FantasyForceDB.windowScales = {} end
        FantasyForceDB.windowScales[saveKey] = want
        if isProfScaleKey(frame, saveKey) then FantasyForceDB.windowScales[BS.PROF_SCALE_KEY] = want end
      end
      if type(opts.onResize) == "function" then
        pcall(opts.onResize, want, frame)
      end
    end)
  end)

  g:SetScript("OnMouseUp", function(_, button)
    if button == "LeftButton" then stopDrag() end
  end)
  g:SetScript("OnHide", stopDrag)

  if type(frame.HookScript) == "function" then
    pcall(frame.HookScript, frame, "OnHide", stopDrag)
    pcall(frame.HookScript, frame, "OnShow", function(self)
      local sv = BS.getWindowScale(self, saveKey)
      self._ffTargetScale = sv
      if not (self._ffOpenAnim and self._ffOpenAnim.active) then
        try(self.SetScale, self, sv)
        BS.snapFrame(self)
      end
    end)
  end

  frame._ffResizeGrip = g
  return g
end

-- --------------------------------------- Shared Batch Remaining Time Helpers --
function BS.formatRemaining(sec)
  local raw = max(0, num(sec, 0))
  local s = raw <= 0.05 and 0 or max(1, ceil(raw - 0.05))
  if s < 60 then
    return tostring(s) .. "s left"
  end
  local m = floor(s / 60)
  local r = s - m * 60
  return string.format("%dm %02ds left", m, r)
end

function BS.formatBatchProgress(batch, castRemaining, verb)
  if type(batch) ~= "table" or not batch.active or num(batch.total, 0) <= 1 then return nil end
  local total = max(1, floor(num(batch.total, 1)))
  local done = max(0, min(total, floor(num(batch.done, 0))))
  local cur = min(total, done + 1)
  local castDur = max(0.3, num(batch.castDur, 2.0))
  local curRem = max(0, num(castRemaining, castDur))
  local afterCur = max(0, total - done - 1)
  local totalRem = curRem + afterCur * castDur
  local label = (type(verb) == "string" and verb ~= "") and verb or "Crafting"
  return label .. " " .. tostring(cur) .. "/" .. tostring(total) .. " - " .. BS.formatRemaining(totalRem)
end

-- --------------------------------------- Shared Per-Character Recipe Favorites --
function BS.recipeFavKey(recipe)
  if type(recipe) == "string" then
    local low = recipe:lower():gsub("^%s+", ""):gsub("%s+$", "")
    return low ~= "" and ("name:" .. low) or nil
  end
  if type(recipe) ~= "table" then return nil end
  local rid = (not isSecretVal(recipe.recipeID)) and tonumber(recipe.recipeID) or nil
  if rid and rid > 0 then
    return "id:" .. tostring(rid)
  end
  local nm = cleanStr(recipe.name):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if nm ~= "" then
    return "name:" .. nm
  end
  return nil
end

local function favBucket(profKey, create)
  local pk = cleanStr(profKey):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if pk == "" then return nil end
  if type(FantasyForceCharDB) ~= "table" then
    if not create then return nil end
    FantasyForceCharDB = {}
  end
  if type(FantasyForceCharDB.profFavs) ~= "table" then
    if not create then return nil end
    FantasyForceCharDB.profFavs = {}
  end
  if type(FantasyForceCharDB.profFavs[pk]) ~= "table" then
    if not create then return nil end
    FantasyForceCharDB.profFavs[pk] = {}
  end
  return FantasyForceCharDB.profFavs[pk]
end

function BS.isRecipeFavorite(profKey, recipe)
  local b = favBucket(profKey, false)
  if not b then return false end
  local key = BS.recipeFavKey(recipe)
  if key and b[key] == true then return true end
  if type(recipe) == "table" then
    local nm = cleanStr(recipe.name):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if nm ~= "" and b["name:" .. nm] == true then return true end
  end
  return false
end

function BS.toggleRecipeFavorite(profKey, recipe)
  local key = BS.recipeFavKey(recipe)
  if not key then return false end
  local b = favBucket(profKey, true)
  if not b then return false end
  local was = BS.isRecipeFavorite(profKey, recipe)
  local nowFav = not was
  if nowFav then
    b[key] = true
  else
    b[key] = nil
    if type(recipe) == "table" then
      local nm = cleanStr(recipe.name):lower():gsub("^%s+", ""):gsub("%s+$", "")
      if nm ~= "" then b["name:" .. nm] = nil end
    end
  end
  if type(recipe) == "table" then recipe.isFav = nowFav end
  return nowFav
end

function BS.countFavorites(profKey, recipes)
  local n = 0
  for _, r in ipairs(recipes or {}) do
    local fav = BS.isRecipeFavorite(profKey, r)
    r.isFav = fav
    if fav then n = n + 1 end
  end
  return n
end

function BS.setFavStarState(btn, isFav)
  if not (btn and btn.starTex) then return end
  local flag = isFav and true or false
  local hov = btn._hovered and true or false
  btn._isFav = flag
  if btn._lastStarFav == flag and btn._lastStarHov == hov then return end
  btn._lastStarFav, btn._lastStarHov = flag, hov
  if flag then
    btn.starTex:SetVertexColor(1.00, 0.84, 0.24, 1.00)
    btn.starTex:SetAlpha(1.00)
  elseif hov then
    btn.starTex:SetVertexColor(0.96, 0.86, 0.52, 0.92)
    btn.starTex:SetAlpha(0.92)
  else
    btn.starTex:SetVertexColor(0.64, 0.60, 0.52, 0.48)
    btn.starTex:SetAlpha(0.48)
  end
end

function BS.makeFavStar(parent, size, onToggle)
  if not parent then return nil end
  local sz = max(14, floor(num(size, 16)))
  local b = x.newFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(sz, sz)
  local glow = b:CreateTexture(nil, "BACKGROUND", nil, 1)
  glow:SetPoint("CENTER", b, "CENTER", 0, 0)
  glow:SetSize(sz + 8, sz + 8)
  glow:SetTexture(BS.TEX_CLOSE_GLOW)
  try(glow.SetBlendMode, glow, "ADD")
  glow:SetVertexColor(1.00, 0.84, 0.28)
  glow:SetAlpha(0.45)
  glow:Hide()
  b.hoverGlow = glow

  local star = b:CreateTexture(nil, "ARTWORK", nil, 4)
  star:SetPoint("CENTER", b, "CENTER", 0, 0)
  star:SetSize(sz - 2, sz - 2)
  star:SetTexture(BS.TEX_FAV_STAR)
  b.starTex = star
  b._isFav = false
  b._hovered = false
  BS.setFavStarState(b, false)

  b:SetScript("OnEnter", function(self)
    self._hovered = true
    if self.hoverGlow then self.hoverGlow:Show() end
    BS.setFavStarState(self, self._isFav)
    if GameTooltip then
      try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_RIGHT")
      if self._isFav then
        try(GameTooltip.SetText, GameTooltip, "Remove from Favorites", 1.00, 0.88, 0.40)
        try(GameTooltip.AddLine, GameTooltip, "Click to unpin this recipe from your Favorites filter.", 0.90, 0.88, 0.82, true)
      else
        try(GameTooltip.SetText, GameTooltip, "Favorite recipe", 1.00, 0.90, 0.48)
        try(GameTooltip.AddLine, GameTooltip, "Click to pin to your Favorites filter.", 0.90, 0.88, 0.82, true)
      end
      try(GameTooltip.Show, GameTooltip)
    end
  end)
  b:SetScript("OnLeave", function(self)
    self._hovered = false
    if self.hoverGlow then self.hoverGlow:Hide() end
    BS.setFavStarState(self, self._isFav)
    if x.hideTooltip then x.hideTooltip() elseif GameTooltip then try(GameTooltip.Hide, GameTooltip) end
  end)
  b:SetScript("OnClick", function(self)
    if type(onToggle) == "function" then pcall(onToggle, self) end
  end)
  return b
end

function BS.setFavFilterBtn(btn, active, count, styleIdle, styleActive)
  if not btn then return end
  local n = max(0, floor(num(count, 0)))
  local act = active and true or false
  local st = act and styleActive or styleIdle
  btn._active = act
  btn._favCount = n
  if btn._lastFavAct == act and btn._lastFavN == n and btn._lastFavSt == st then
    return
  end
  btn._lastFavAct, btn._lastFavN, btn._lastFavSt = act, n, st
  if btn._ffBtnSkin and st then
    BS.setButtonStyle(btn, st, true)
  end
  local txt = n > 0 and ("Favs (" .. tostring(n) .. ")") or "Favs"
  if btn.label then
    btn.label:SetText(txt)
    if st and st.text then
      btn.label:SetTextColor(st.text[1], st.text[2], st.text[3])
    end
  end
  if btn.starTex then
    local bw = num(try(btn.GetWidth, btn), 60)
    local tw = btn.label and num(try(btn.label.GetStringWidth, btn.label), #txt * 5.2) or (#txt * 5.2)
    local starW, gap = 11, 2
    local padL = max(4, floor((bw - (starW + gap + tw)) * 0.5))
    if btn._lastFavPadL ~= padL then
      btn._lastFavPadL = padL
      btn.starTex:ClearAllPoints()
      btn.starTex:SetPoint("LEFT", btn, "LEFT", padL, 0)
      if btn.label then
        btn.label:ClearAllPoints()
        btn.label:SetPoint("LEFT", btn.starTex, "RIGHT", gap, 0)
        btn.label:SetPoint("RIGHT", btn, "RIGHT", -3, 0)
        btn.label:SetJustifyH("LEFT")
      end
    end
    if act or n > 0 then
      btn.starTex:SetVertexColor(1.00, 0.86, 0.28, 1.00)
      btn.starTex:SetAlpha(1.00)
    else
      btn.starTex:SetVertexColor(0.86, 0.80, 0.68, 0.82)
      btn.starTex:SetAlpha(0.82)
    end
  end
end

function BS.makeFavFilterBtn(parent, width, height, styleIdle, styleActive, onClick, opts)
  if not parent then return nil end
  opts = type(opts) == "table" and opts or {}
  local w = max(24, floor(num(width, 60)))
  local h = max(18, floor(num(height, 20)))
  local b = x.newFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(w, h)
  b.starTex = b:CreateTexture(nil, "ARTWORK", nil, 4)
  b.starTex:SetSize(11, 11)
  b.starTex:SetPoint("LEFT", b, "LEFT", 5, 0)
  b.starTex:SetTexture(BS.TEX_FAV_STAR)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.label:SetPoint("LEFT", b.starTex, "RIGHT", 2, 0)
  b.label:SetPoint("RIGHT", b, "RIGHT", -3, 0)
  b.label:SetJustifyH("LEFT")
  try(b.label.SetWordWrap, b.label, false)
  b.label:SetText("Favs")
  b:SetScript("OnClick", function(self)
    if type(onClick) == "function" then pcall(onClick, self) end
  end)
  if ui and ui.tip then
    ui.tip(b, function()
      local n = b._favCount or 0
      return n > 0 and ("Favorites (" .. tostring(n) .. ")") or "Favorites"
    end, "Show only your starred favorite recipes for this character.")
  end
  BS.skinButton(b, {
    kind = "pill",
    slate = opts.slate and true or false,
    fill = styleIdle and styleIdle.fill or nil,
    edge = styleIdle and styleIdle.edge or nil,
    text = styleIdle and styleIdle.text or nil,
    label = b.label,
  })
  BS.setFavFilterBtn(b, false, 0, styleIdle, styleActive)
  return b
end


-- ----------------------------------------- Sculpted Sub-Panel Card Framing --
-- Preserves 85%+ of each profession's true metallic material tint (arcane silver-violet,
-- forged gunmetal-iron, brushed steel-copper, apothecary brass, gilded gold, hearth-copper)
-- with a light 15% warm-pewter lift so sculpted highlights stay crisp without a generic yellow wash.
local function tuneSubPanelEdge(c)
  local r, g, b, a = unpackRGBA(c, BS.DEFAULT_EDGE)
  local wr, wg, wb = 0.94, 0.90, 0.84
  local er = clamp01(r * 0.85 + wr * 0.15)
  local eg = clamp01(g * 0.85 + wg * 0.15)
  local eb = clamp01(b * 0.85 + wb * 0.15)
  return er, eg, eb, clamp01(max(0.96, a))
end

-- Derives a subtle high-value multiplicative tint for SubPanelBg.tga (which already carries
-- center lum ~26 and smooth edge vignette ~10) so each profession gets a refined dark stone/parchment
-- hue (indigo-slate, walnut, crimson-umber, oiled steel) while guaranteeing >10:1 text contrast.
local function tuneSubPanelBgTint(c, isNested)
  local r, g, b, a = unpackRGBA(c, { 0.056, 0.048, 0.044, 0.96 })
  local mx = max(r, g, b)
  local tr, tg, tb
  if mx >= 0.45 then
    -- Caller supplied an explicit multiplicative bgTint in [0.5..1.0]
    tr, tg, tb = r, g, b
  elseif mx > 0.001 then
    -- Normalize dark trayFill into a subtle hue direction blended 42% with neutral white
    local nr, ng, nb = r / mx, g / mx, b / mx
    tr = clamp01(0.58 + 0.42 * nr)
    tg = clamp01(0.58 + 0.42 * ng)
    tb = clamp01(0.58 + 0.42 * nb)
  else
    tr, tg, tb = 0.96, 0.94, 0.92
  end
  if isNested then
    tr, tg, tb = tr * 0.88, tg * 0.88, tb * 0.88
  end
  return clamp01(tr), clamp01(tg), clamp01(tb), clamp01(max(0.95, a))
end

-- Skins Left Recipe List, Right Detail Panel, and nested Reagents wells with bespoke 256x256
-- sculpted 9-slice Warcraft sub-panel border art (SubPanelFrame.tga), subtle textured dark
-- vignette interior (SubPanelBg.tga), and soft PanelShadow.tga ambient-occlusion drop shadow.
function BS.skinSubPanel(frame, opts)
  if not frame then return nil end
  opts = type(opts) == "table" and opts or {}
  if frame._ffSubPanelSkin then
    local sk = frame._ffSubPanelSkin
    if (opts.bgTint or opts.fill) and sk.fillTex then
      local tr, tg, tb, ta = tuneSubPanelBgTint(opts.bgTint or opts.fill, sk.isNested)
      sk.fillTex:SetVertexColor(tr, tg, tb, ta)
    end
    if opts.edge and sk.frameSlice then
      local er, eg, eb, ea = tuneSubPanelEdge(opts.edge)
      sk.frameSlice:SetTint(er, eg, eb, ea)
      sk.edgeRGBA = { er, eg, eb, ea }
    end
    return sk
  end

  local corner = max(6, floor(num(opts.cornerSize, 18)))
  local isNested = (opts.nested == true) or (corner <= 13)
  local inset = max(2, floor(num(opts.inset, corner >= 15 and 6 or (corner >= 10 and 4 or 3))))

  -- Soft Gaussian ambient-occlusion cast shadow onto the painted workbench backing (PanelShadow.tga)
  local shadow, shadowSlice
  if opts.shadow ~= false then
    local shHost = x.newFrame("Frame", nil, frame)
    if shHost then
      try(shHost.EnableMouse, shHost, false)
      local lvl = num(try(frame.GetFrameLevel, frame), 4)
      try(shHost.SetFrameLevel, shHost, max(0, lvl - 1))
      shHost:SetPoint("TOPLEFT", frame, "TOPLEFT", -7, 5)
      shHost:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 7, -9)
      shadowSlice = BS.makeNineSlice(
        shHost, BS.TEX_PANEL_SHADOW, "BACKGROUND", -8,
        36 / 128, 92 / 128, 36 / 128, 92 / 128,
        14, 14, false, 0.44
      )
      if shadowSlice then
        shadowSlice:SetTint(1, 1, 1, num(opts.shadowAlpha, 0.72))
      end
      shHost.texPath = BS.TEX_PANEL_SHADOW
      shadow = shHost
    end
  end

  -- Subtle dark textured stone/parchment/woven interior with soft edge vignette (SubPanelBg.tga)
  local fillTex = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
  fillTex:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
  fillTex:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
  fillTex:SetTexture(BS.TEX_SUBPANEL_BG)
  local tr, tg, tb, ta = tuneSubPanelBgTint(opts.bgTint or opts.fill, isNested)
  fillTex:SetVertexColor(tr, tg, tb, ta)

  -- Bespoke 256x256 sculpted beveled Warcraft metallic frame with 36x36 riveted corner armor plates
  local frameSlice = BS.makeNineSlice(
    frame, BS.TEX_SUBPANEL, "BORDER", 3,
    36 / 256, 220 / 256, 36 / 256, 220 / 256,
    corner, corner, true, 0.44
  )
  local er, eg, eb, ea = tuneSubPanelEdge(opts.edge)
  frameSlice:SetTint(er, eg, eb, ea)

  local skin = {
    kind = "subpanel",
    frame = frame,
    shadow = shadow,
    shadowSlice = shadowSlice,
    fillTex = fillTex,
    frameSlice = frameSlice,
    cornerSize = corner,
    inset = inset,
    isNested = isNested,
    edgeRGBA = { er, eg, eb, ea },
    bgTintRGBA = { tr, tg, tb, ta },
  }
  function skin:SetTint(edgeC)
    local rr, gg, bb, aa = tuneSubPanelEdge(edgeC)
    self.edgeRGBA = { rr, gg, bb, aa }
    if self.frameSlice then self.frameSlice:SetTint(rr, gg, bb, aa) end
  end

  frame._ffSubPanelSkin = skin
  frame.bg = fillTex
  return skin
end

-- ------------------------------------------- Modern Forever Slate Shell --
-- Flat crisp 1px-bordered slate inner pane (replaces chunky 9-slice gold wells on profession panels).
function BS.skinSlatePane(frame, opts)
  if frame and frame._ffSlatePane then
    local sk = frame._ffSlatePane
    opts = type(opts) == "table" and opts or {}
    if opts.fill and sk.fillTex then paintSolid(sk.fillTex, opts.fill[1], opts.fill[2], opts.fill[3], opts.fill[4] or 0.98) end
    if opts.edge and sk.edges then
      for _, e in ipairs(sk.edges) do paintSolid(e, opts.edge[1], opts.edge[2], opts.edge[3], opts.edge[4] or 1) end
    end
    return sk
  end
  if not frame then return nil end
  opts = type(opts) == "table" and opts or {}
  local S = BS.SLATE
  local fill = opts.fill or S.leftBg
  local edge = opts.edge or S.leftEdge
  local bg = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
  bg:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
  bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
  paintSolid(bg, fill[1], fill[2], fill[3], fill[4] or 0.98)

  local function mkEdge()
    local t = frame:CreateTexture(nil, "BORDER", nil, 2)
    paintSolid(t, edge[1], edge[2], edge[3], edge[4] or 1)
    return t
  end
  local eT, eB, eL, eR = mkEdge(), mkEdge(), mkEdge(), mkEdge()
  eT:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  eT:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  eT:SetHeight(1)
  eB:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
  eB:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  eB:SetHeight(1)
  eL:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  eL:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
  eL:SetWidth(1)
  eR:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  eR:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  eR:SetWidth(1)

  local ambientGlow
  if type(opts.glowRgb) == "table" then
    local g = opts.glowRgb
    ambientGlow = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
    ambientGlow:SetSize(num(opts.glowW, 220), num(opts.glowH, 180))
    ambientGlow:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    ambientGlow:SetTexture(BS.TEX_FAVOR_GLOW)
    try(ambientGlow.SetTexCoord, ambientGlow, 0, 0.65, 0, 0.65)
    try(ambientGlow.SetBlendMode, ambientGlow, "ADD")
    ambientGlow:SetVertexColor(g[1] or 0.5, g[2] or 0.6, g[3] or 0.8)
    ambientGlow:SetAlpha(num(opts.glowAlpha, 0.08))
  end

  local skin = {
    slate = true,
    fillTex = bg,
    edges = { eT, eB, eL, eR },
    ambientGlow = ambientGlow,
  }
  frame._ffSlatePane = skin
  frame.bg = bg
  return skin
end

-- Shared 840x592 Modern Forever Slate window shell used by ALL profession windows
-- (ProfStudio, CookingUI, FirstAidUI, and ProfOverview).
function BS.paintProfSlateFrame(f, opts)
  if not f then return nil end
  opts = type(opts) == "table" and opts or {}
  local S = BS.SLATE
  local accent = type(opts.accentRgb) == "table" and opts.accentRgb or BS.slateAccent(opts.key)
  local ar, ag, ab = accent[1] or 0.5, accent[2] or 0.6, accent[3] or 0.8

  -- Outer shell fill (#14171e)
  local shellBg = f:CreateTexture(nil, "BACKGROUND", nil, -8)
  shellBg:SetAllPoints(f)
  paintSolid(shellBg, S.shellBg[1], S.shellBg[2], S.shellBg[3], S.shellBg[4])

  -- Crisp 1px antique-gold/bronze outer border (#7d6945) and 1px inner sheen
  local function mkRim(layer, sub, col, inset)
    local function seg()
      local t = f:CreateTexture(nil, layer, nil, sub)
      paintSolid(t, col[1], col[2], col[3], col[4] or 1)
      return t
    end
    local t, b, l, r = seg(), seg(), seg(), seg()
    t:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
    t:SetPoint("TOPRIGHT", f, "TOPRIGHT", -inset, -inset)
    t:SetHeight(1)
    b:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", inset, inset)
    b:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
    b:SetHeight(1)
    l:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
    l:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", inset, inset)
    l:SetWidth(1)
    r:SetPoint("TOPRIGHT", f, "TOPRIGHT", -inset, -inset)
    r:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
    r:SetWidth(1)
    return { t, b, l, r }
  end
  local outerBorder = mkRim("BORDER", 6, S.shellEdge, 0)
  local innerSheen = mkRim("BORDER", 5, S.innerSheen, 1)

  -- Header band (y = 0..-62, h = 62): #181c25 + soft top-left radial glow + 2px accent rule
  local headerBg = f:CreateTexture(nil, "BACKGROUND", nil, -6)
  headerBg:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  headerBg:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
  headerBg:SetHeight(S.headerH - 1)
  paintSolid(headerBg, S.headerBg[1], S.headerBg[2], S.headerBg[3], S.headerBg[4])

  local headerGlow = f:CreateTexture(nil, "BACKGROUND", nil, -5)
  headerGlow:SetSize(240, S.headerH - 2)
  headerGlow:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  headerGlow:SetTexture(BS.TEX_FAVOR_GLOW)
  try(headerGlow.SetTexCoord, headerGlow, 0.38, 1.00, 0.38, 1.00)
  try(headerGlow.SetBlendMode, headerGlow, "ADD")
  headerGlow:SetVertexColor(ar, ag, ab)
  headerGlow:SetAlpha(0.18)

  local accentRule = f:CreateTexture(nil, "BORDER", nil, 3)
  accentRule:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -S.headerH)
  accentRule:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -S.headerH)
  accentRule:SetHeight(2)
  if ui and ui.paint then
    ui.paint(accentRule, { ar, ag, ab, 0.96, to = { ar * 0.38, ag * 0.38, ab * 0.38, 0.16 }, across = true })
  else
    paintSolid(accentRule, ar, ag, ab, 0.92)
  end

  -- Filter/utility strip band (y = -64..-100, h = 36): #11141a + 1px #262c38 divider
  local stripBg, stripDivider
  if not opts.overview then
    stripBg = f:CreateTexture(nil, "BACKGROUND", nil, -6)
    stripBg:SetPoint("TOPLEFT", f, "TOPLEFT", 1, S.stripY)
    stripBg:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, S.stripY)
    stripBg:SetHeight(S.stripH)
    paintSolid(stripBg, S.stripBg[1], S.stripBg[2], S.stripBg[3], S.stripBg[4])

    stripDivider = f:CreateTexture(nil, "BORDER", nil, 2)
    stripDivider:SetPoint("TOPLEFT", f, "TOPLEFT", 1, S.stripY - S.stripH)
    stripDivider:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, S.stripY - S.stripH)
    stripDivider:SetHeight(1)
    paintSolid(stripDivider, S.stripEdge[1], S.stripEdge[2], S.stripEdge[3], S.stripEdge[4])
  end

  local shell = {
    slate = true,
    accentRgb = { ar, ag, ab },
    shellBg = shellBg,
    outerBorder = outerBorder,
    innerSheen = innerSheen,
    headerBg = headerBg,
    headerGlow = headerGlow,
    accentRule = accentRule,
    stripBg = stripBg,
    stripDivider = stripDivider,
  }
  f._ffProfSlate = true
  f._ffSlateShell = shell
  f._ffSlateFrame = shell
  return shell
end

-- Little flourish divider: thin horizontal hairline fading softly outward with a centered
-- 7x7 rotated profession-accent diamond gem.
function BS.makeFlourishDivider(parent, accentRgb)
  if not parent then return nil end
  local a = type(accentRgb) == "table" and accentRgb or BS.SLATE.accents.overview
  local ar, ag, ab = a[1] or 0.5, a[2] or 0.6, a[3] or 0.8
  local div = x.newFrame("Frame", nil, parent)
  if not div then return nil end
  div:SetHeight(11)
  div:EnableMouse(false)

  local leftLine = div:CreateTexture(nil, "ARTWORK", nil, 1)
  leftLine:SetPoint("LEFT", div, "LEFT", 0, 0)
  leftLine:SetPoint("RIGHT", div, "CENTER", -9, 0)
  leftLine:SetHeight(1)
  if ui and ui.paint then
    ui.paint(leftLine, { 0.157, 0.188, 0.251, 0.18, to = { ar, ag, ab, 0.58 }, across = true })
  else
    paintSolid(leftLine, ar, ag, ab, 0.36)
  end

  local rightLine = div:CreateTexture(nil, "ARTWORK", nil, 1)
  rightLine:SetPoint("LEFT", div, "CENTER", 9, 0)
  rightLine:SetPoint("RIGHT", div, "RIGHT", 0, 0)
  rightLine:SetHeight(1)
  if ui and ui.paint then
    ui.paint(rightLine, { ar, ag, ab, 0.58, to = { 0.157, 0.188, 0.251, 0.18 }, across = true })
  else
    paintSolid(rightLine, ar, ag, ab, 0.36)
  end

  local gem = div:CreateTexture(nil, "ARTWORK", nil, 2)
  gem:SetSize(7, 7)
  gem:SetPoint("CENTER", div, "CENTER", 0, 0)
  paintSolid(gem, ar, ag, ab, 0.96)
  try(gem.SetRotation, gem, pi / 4)

  div.leftLine = leftLine
  div.rightLine = rightLine
  div.gem = gem
  return div
end


-- ----------------------------------- Crisp Beveled Brass/Gold Scrollbar --
-- Interactive vertical Warcraft Slider with dark recessed carved track, antique bronze rim,
-- and high-contrast proportional warm-gold beveled thumb. Auto-hides when total <= visible.
function BS.makeScrollBar(parent, opts)
  if not parent then return nil end
  opts = type(opts) == "table" and opts or {}
  local isSlate = opts.slate and true or false
  local w = max(8, floor(num(opts.width, isSlate and 8 or 10)))
  local onScroll = type(opts.onScroll) == "function" and opts.onScroll or nil

  local sl = x.newFrame("Slider", nil, parent)
  if not sl then return nil end
  sl:SetOrientation("VERTICAL")
  sl:SetWidth(w)
  sl:EnableMouse(true)
  try(sl.EnableMouseWheel, sl, true)

  local trackBg = sl:CreateTexture(nil, "BACKGROUND", nil, -6)
  trackBg:SetAllPoints(sl)
  local tr, tg, tb, ta = unpackRGBA(opts.track, isSlate and BS.SLATE.scrollTrack or { 0.025, 0.020, 0.016, 0.96 })
  paintSolid(trackBg, tr, tg, tb, ta)

  local er, eg, eb, ea
  if isSlate then
    er, eg, eb, ea = unpackRGBA(opts.edge, BS.SLATE.scrollEdge)
  else
    er, eg, eb, ea = tuneSubPanelEdge(opts.edge or { 0.74, 0.58, 0.30, 0.92 })
  end
  local function mkEdge()
    local t = sl:CreateTexture(nil, "BORDER", nil, 2)
    paintSolid(t, er, eg, eb, ea)
    return t
  end
  local eTop, eBot, eLeft, eRight = mkEdge(), mkEdge(), mkEdge(), mkEdge()
  eTop:SetPoint("TOPLEFT", sl, "TOPLEFT", 0, 0)
  eTop:SetPoint("TOPRIGHT", sl, "TOPRIGHT", 0, 0)
  eTop:SetHeight(1)
  eBot:SetPoint("BOTTOMLEFT", sl, "BOTTOMLEFT", 0, 0)
  eBot:SetPoint("BOTTOMRIGHT", sl, "BOTTOMRIGHT", 0, 0)
  eBot:SetHeight(1)
  eLeft:SetPoint("TOPLEFT", sl, "TOPLEFT", 0, 0)
  eLeft:SetPoint("BOTTOMLEFT", sl, "BOTTOMLEFT", 0, 0)
  eLeft:SetWidth(1)
  eRight:SetPoint("TOPRIGHT", sl, "TOPRIGHT", 0, 0)
  eRight:SetPoint("BOTTOMRIGHT", sl, "BOTTOMRIGHT", 0, 0)
  eRight:SetWidth(1)

  -- Invisible native drag handle so WoW Slider click-and-drag works out of the box
  if type(sl.SetThumbTexture) == "function" then
    try(sl.SetThumbTexture, sl, "Interface\\Buttons\\WHITE8X8")
    local nt = try(sl.GetThumbTexture, sl)
    if nt then
      nt:SetSize(w, 28)
      try(nt.SetAlpha, nt, 0)
    end
  end

  -- Sculpted high-contrast proportional warm-gold thumb
  local thumb = sl:CreateTexture(nil, "ARTWORK", nil, 4)
  local thr, thg, thb, tha = unpackRGBA(opts.thumb, isSlate and BS.SLATE.scrollThumb or { 0.92, 0.74, 0.32, 0.98 })
  if isSlate then
    paintSolid(thumb, thr, thg, thb, tha)
  else
    thumb:SetTexture(BS.TEX_BAR_FILL)
    thumb:SetVertexColor(thr, thg, thb, tha)
  end
  thumb:SetWidth(max(4, w - 2))
  thumb:SetHeight(28)
  thumb:SetPoint("TOP", sl, "TOP", 0, -1)

  local thumbHi = sl:CreateTexture(nil, "ARTWORK", nil, 5)
  thumbHi:SetPoint("TOPLEFT", thumb, "TOPLEFT", 0, 0)
  thumbHi:SetPoint("TOPRIGHT", thumb, "TOPRIGHT", 0, 0)
  thumbHi:SetHeight(isSlate and 1 or 2)
  if isSlate then
    paintSolid(thumbHi, 0.55, 0.62, 0.76, 0.45)
  else
    paintSolid(thumbHi, 1.00, 0.95, 0.70, 0.88)
  end

  local thumbBot = sl:CreateTexture(nil, "ARTWORK", nil, 5)
  thumbBot:SetPoint("BOTTOMLEFT", thumb, "BOTTOMLEFT", 0, 0)
  thumbBot:SetPoint("BOTTOMRIGHT", thumb, "BOTTOMRIGHT", 0, 0)
  thumbBot:SetHeight(1)
  paintSolid(thumbBot, 0.24, 0.16, 0.05, 0.92)

  local thumbGrip1 = sl:CreateTexture(nil, "OVERLAY", nil, 2)
  thumbGrip1:SetSize(max(3, w - 4), 1)
  thumbGrip1:SetPoint("CENTER", thumb, "CENTER", 0, 2)
  paintSolid(thumbGrip1, 0.22, 0.15, 0.05, 0.75)

  local thumbGrip2 = sl:CreateTexture(nil, "OVERLAY", nil, 2)
  thumbGrip2:SetSize(max(3, w - 4), 1)
  thumbGrip2:SetPoint("CENTER", thumb, "CENTER", 0, -2)
  paintSolid(thumbGrip2, 0.22, 0.15, 0.05, 0.75)

  sl._ffMaxOff = 0
  sl._ffOffset = 0
  sl._ffVis = 8
  sl._ffTotal = 8
  sl._ffSuppress = false

  local function updateThumb()
    local _, sh = safeSize(sl)
    if sh <= 4 then sh = 240 end
    local innerH = max(24, floor(sh - 2))
    local maxOff = max(0, floor(num(sl._ffMaxOff, 0)))
    local vis = max(1, floor(num(sl._ffVis, 8)))
    local total = max(vis + maxOff, floor(num(sl._ffTotal, vis + maxOff)))
    local cur = max(0, min(maxOff, floor(num(sl._ffOffset, 0))))
    local ratio = (total > 0) and (vis / total) or 1
    local thumbH = max(24, min(innerH, floor(innerH * ratio + 0.5)))
    local travel = max(0, innerH - thumbH)
    local thumbY = (maxOff > 0) and floor(travel * (cur / maxOff) + 0.5) or 0
    if sl._ffLastThumbH == thumbH and sl._ffLastThumbY == thumbY then return end
    sl._ffLastThumbH, sl._ffLastThumbY = thumbH, thumbY
    thumb:SetSize(max(4, w - 2), thumbH)
    thumb:ClearAllPoints()
    thumb:SetPoint("TOP", sl, "TOP", 0, -1 - thumbY)
    local nt = type(sl.GetThumbTexture) == "function" and try(sl.GetThumbTexture, sl) or nil
    if nt then nt:SetSize(w, thumbH) end
  end

  local origMinMax = sl.SetMinMaxValues
  local origSetVal = sl.SetValue

  sl:SetValueStep(1)
  try(sl.SetObeyStepOnDrag, sl, true)
  if origMinMax then origMinMax(sl, 0, 0) end
  if origSetVal then origSetVal(sl, 0) end

  function sl:SetMinMaxValues(lo, hi)
    self._ffMaxOff = max(0, floor(num(hi, 0) + 0.5))
    self._ffTotal = max(self._ffVis + self._ffMaxOff, self._ffVis)
    if origMinMax then origMinMax(self, lo, hi) end
    updateThumb()
  end

  function sl:SetValue(v)
    local nv = max(0, min(self._ffMaxOff, floor(num(v, 0) + 0.5)))
    self._ffOffset = nv
    self._ffSuppress = true
    if origSetVal then origSetVal(self, nv) end
    self._ffSuppress = false
    updateThumb()
  end

  function sl:SetRange(offset, visible, total)
    local vis = max(1, floor(num(visible, self._ffVis or 8)))
    local tot = max(0, floor(num(total, 0)))
    local maxOff = max(0, tot - vis)
    local cur = max(0, min(maxOff, floor(num(offset, 0))))
    self._ffVis = vis
    self._ffTotal = tot
    self._ffMaxOff = maxOff
    self._ffOffset = cur
    self._ffSuppress = true
    if origMinMax then origMinMax(self, 0, maxOff) end
    if origSetVal then origSetVal(self, cur) end
    self._ffSuppress = false
    if maxOff > 0 then
      updateThumb()
      self:Show()
    else
      self:Hide()
    end
  end

  -- Legacy CookingUI compatibility alias: sl.set(offset, maxOff, visible)
  sl.set = function(offset, maxOff, visible)
    local vis = max(1, floor(num(visible, sl._ffVis or 6)))
    sl:SetRange(offset, vis, vis + max(0, floor(num(maxOff, 0))))
  end

  sl:SetScript("OnValueChanged", function(self, v)
    local nv = max(0, min(self._ffMaxOff, floor(num(v, 0) + 0.5)))
    self._ffOffset = nv
    updateThumb()
    if not self._ffSuppress and onScroll then
      onScroll(nv)
    end
  end)
  sl:SetScript("OnMouseWheel", function(self, delta)
    if self._ffMaxOff <= 0 then return end
    local nxt = max(0, min(self._ffMaxOff, (self._ffOffset or 0) - num(delta, 0)))
    if nxt ~= self._ffOffset then
      self:SetValue(nxt)
      if onScroll then onScroll(nxt) end
    end
  end)
  if type(sl.HookScript) == "function" then
    pcall(sl.HookScript, sl, "OnSizeChanged", updateThumb)
    pcall(sl.HookScript, sl, "OnShow", updateThumb)
  end

  sl._ffScrollSkin = {
    kind = "scrollbar",
    width = w,
    trackBg = trackBg,
    trackEdges = { eTop, eBot, eLeft, eRight },
    thumb = thumb,
    thumbHi = thumbHi,
    thumbBot = thumbBot,
    thumbGrip1 = thumbGrip1,
    thumbGrip2 = thumbGrip2,
    updateThumb = updateThumb,
  }
  updateThumb()
  return sl
end


-- ------------------------------ the game's profession windows, away while ours is up --
-- One store for the three modules (ProfStudio, CookingUI, FirstAidUI), which can all put away the same
-- ProfessionsFrame. It's faded out, and it and every frame in it are off the mouse; its scale, strata, parent and
-- points are never touched. (Its strata: SetFrameStrata resets every part's own, which buried the skill bars until a
-- reload. Its scale: the game lays its crafting page out by its effective scale, so at almost none the bottom bar came
-- back wider than the screen. The Director, 23 Dec, both.) Never in a fight. who: the module; only the last one to put
-- a frame away brings it back, so one closing can't bring it up over another's window.
local AWAY_DEPTH = 20
local away = {} -- [frame] = { who, alpha, kids = { [frame or one in it] = { mouse, clicks, motion, wheel } } }

local function flag(f, method)
  local v
  if type(f[method]) == "function" then v = try(f[method], f) end
  return v == nil or (v and true or false)
end

local function forbidden(f)
  return type(f.IsForbidden) == "function" and try(f.IsForbidden, f) == true
end

-- f and what's in it, off the mouse. What each took before is kept the first time only: a second call finds the frames
-- the game made since.
local function mouseOff(f, kids, seen, depth)
  if type(f) ~= "table" or seen[f] or forbidden(f) then return end
  seen[f] = true
  if not kids[f] then
    kids[f] = { mouse = flag(f, "IsMouseEnabled"), clicks = flag(f, "IsMouseClickEnabled"),
      motion = flag(f, "IsMouseMotionEnabled"), wheel = flag(f, "IsMouseWheelEnabled") }
  end
  if type(f.IsMouseEnabled) ~= "function" or try(f.IsMouseEnabled, f) ~= false then try(f.EnableMouse, f, false) end
  if type(f.IsMouseClickEnabled) ~= "function" or try(f.IsMouseClickEnabled, f) ~= false then try(f.SetMouseClickEnabled, f, false) end
  if type(f.IsMouseMotionEnabled) ~= "function" or try(f.IsMouseMotionEnabled, f) ~= false then try(f.SetMouseMotionEnabled, f, false) end
  if type(f.IsMouseWheelEnabled) ~= "function" or try(f.IsMouseWheelEnabled, f) ~= false then try(f.EnableMouseWheel, f, false) end
  if depth >= AWAY_DEPTH or type(f.GetChildren) ~= "function" then return end
  local nKids = type(f.GetNumChildren) == "function" and try(f.GetNumChildren, f) or nil
  if type(nKids) == "number" and nKids == 0 then return end
  local inside = { pcall(f.GetChildren, f) } -- (try gives back eleven at most)
  if not inside[1] then return end
  for i = 2, #inside do mouseOff(inside[i], kids, seen, depth + 1) end
end

function BS.hideBlizzard(f, who, force)
  if type(f) ~= "table" or secInLockdown() then return false end
  local nowT = num(try(GetTime), 0)
  local st = away[f]
  if not st then
    local alpha = num(try(f.GetAlpha, f), 1)
    st = { alpha = alpha > 0 and alpha or 1, kids = {} }
    away[f] = st
  elseif st.who == who and num(try(f.GetAlpha, f), 1) == 0
    and (type(f.IsMouseEnabled) ~= "function" or try(f.IsMouseEnabled, f) == false) then
    if not force or (st.sweptAt and (nowT - st.sweptAt) < 0.025) then
      return true
    end
  end
  st.who = who
  st.sweptAt = nowT
  try(f.SetAlpha, f, 0)
  mouseOff(f, st.kids, {}, 0)
  return true
end

function BS.restoreBlizzard(f, who)
  local st = type(f) == "table" and away[f]
  if not st or st.who ~= who or secInLockdown() then return false end
  away[f] = nil
  try(f.SetAlpha, f, st.alpha)
  for ch, was in pairs(st.kids) do
    if not forbidden(ch) then
      try(ch.EnableMouse, ch, was.mouse)
      try(ch.SetMouseClickEnabled, ch, was.clicks)
      try(ch.SetMouseMotionEnabled, ch, was.motion)
      try(ch.EnableMouseWheel, ch, was.wheel)
    end
  end
  return true
end

function BS.isBlizzardHidden(f, who)
  local st = type(f) == "table" and away[f]
  return st and st.who == who and num(try(f.GetAlpha, f), 1) == 0 or false
end

-- -------------------------------------------- "FF UI": back from the game's window --
-- Over the game's window's top right corner while the player's on it for this visit: one click is back to ours. It's
-- ours, on UIParent, only placed by the game's window; it goes when that window does, and for a fight.
local backs, backWatched = {}, {}

local function visible(f) return type(f) == "table" and try(f.IsVisible, f) == true end

local function drawBack(b)
  if visible(b.over) and not secInLockdown() then b:Show() else b:Hide() end
end

function BS.makeBackButton(name, title, onClick)
  local b = x.newFrame("Button", name, UIParent)
  if not b then return nil end
  b:Hide()
  b:SetSize(74, 24)
  try(b.SetFrameStrata, b, "MEDIUM")
  try(b.SetFrameLevel, b, 40)
  try(b.SetClampedToScreen, b, true) -- a window at the screen's top: over its corner instead
  b.icon = b:CreateTexture(nil, "ARTWORK", nil, 2)
  b.icon:SetSize(16, 16)
  b.icon:SetPoint("LEFT", b, "LEFT", 7, 0)
  b.icon:SetTexture(MEDIA .. "Icon")
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.label:SetPoint("LEFT", b.icon, "RIGHT", 5, 0)
  b.label:SetText("FF UI")
  BS.skinButton(b, { kind = "button", hero = false, fill = BS.DEFAULT_FILL, edge = BS.DEFAULT_EDGE,
    text = BS.DEFAULT_TEXT, icon = b.icon, label = b.label })
  b.title = title
  ui.tip(b, function() return b.title end, "Back to FantasyForce's window.")
  b:SetScript("OnClick", function()
    if not secInLockdown() then pcall(onClick) end
  end)
  backs[#backs + 1] = b
  return b
end

-- Over frame's top right corner, or gone (nil).
function BS.placeBackButton(b, frame)
  if not b then return end
  b.over = visible(frame) and frame or nil
  if b.over then
    for _, o in ipairs(backs) do -- one at a time in that corner: the last one put there
      if o ~= b and o.over == frame then
        o.over = nil
        o:Hide()
      end
    end
    local strata = try(frame.GetFrameStrata, frame)
    if type(strata) ~= "string" or strata == "" then strata = "MEDIUM" end
    try(b.SetFrameStrata, b, strata)
    try(b.SetFrameLevel, b, max(40, num(try(frame.GetFrameLevel, frame), 20) + 25))
    b:ClearAllPoints()
    b:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", -4, 2)
    if not backWatched[frame] and type(frame.HookScript) == "function" then
      backWatched[frame] = true
      pcall(frame.HookScript, frame, "OnHide", function(self)
        for _, o in ipairs(backs) do
          if o.over == self then o:Hide() end
        end
      end)
    end
  end
  drawBack(b)
end

local backFight = x.newFrame("Frame")
if backFight then
  pcall(backFight.RegisterEvent, backFight, "PLAYER_REGEN_DISABLED")
  pcall(backFight.RegisterEvent, backFight, "PLAYER_REGEN_ENABLED")
  backFight:SetScript("OnEvent", function(_, event)
    for _, b in ipairs(backs) do
      if event == "PLAYER_REGEN_DISABLED" then b:Hide() else drawBack(b) end
    end
  end)
end

-- ------------------------------------------------- recipe difficulty on a list row --
-- As the game's own recipe list: an orange, yellow or green recipe still gives skill, so it has three, two or one
-- chevrons before its name; a grey one has none. The name takes the same colour, dimmer while its mats are short.
BS.SKILL_UPS = {
  optimal = { atlas = "Professions-Icon-Skill-High", chevrons = 3, color = { 1.00, 0.58, 0.26 } },
  medium = { atlas = "Professions-Icon-Skill-Medium", chevrons = 2, color = { 1.00, 0.88, 0.30 } },
  easy = { atlas = "Professions-Icon-Skill-Low", chevrons = 1, color = { 0.47, 0.86, 0.42 } },
  trivial = { chevrons = 0, color = { 0.80, 0.76, 0.68 } },
}
BS.SKILL_UP_W = 14 -- what the chevrons take off a name's width
-- How far a list's names move right for them, all alike so they line up: nothing once every recipe is grey.
function BS.skillUpsRoom(list, field)
  for _, r in ipairs(list) do
    local up = BS.SKILL_UPS[r[field]]
    if up and up.chevrons > 0 then return BS.SKILL_UP_W end
  end
  return 0
end
local SKILL_UP_SIZE, SKILL_UP_DIM, SKILL_UP_DIM_PICKED = 12, 0.74, 0.86

-- The chevrons' place on a row, before its name at x, y. Our own three, stacked, are for a client without the game's.
function BS.makeSkillUps(row, px, py)
  local s = { x = px, y = py, own = {} }
  s.icon = row:CreateTexture(nil, "ARTWORK", nil, 3)
  s.icon:SetSize(SKILL_UP_SIZE, SKILL_UP_SIZE)
  s.icon:SetPoint("TOPLEFT", row, "TOPLEFT", px - 1, py)
  s.icon:Hide()
  for i = 1, 3 do
    local t = row:CreateTexture(nil, "ARTWORK", nil, 3)
    t:SetSize(10, 10)
    t:SetTexture(MEDIA .. "CharChevron")
    try(t.SetSnapToPixelGrid, t, false)
    try(t.SetTexelSnappingBias, t, 0)
    try(t.SetTexCoord, t, 1, 0, 0, 0, 1, 1, 0, 1) -- it points right: a quarter turn, to point up
    t:Hide()
    s.own[i] = t
  end
  row.skillUps = s
  return s
end

-- A row's chevrons and its name's colour, for a recipe's difficulty.
function BS.setSkillUps(row, diff, craftable, picked)
  local up = BS.SKILL_UPS[diff] or BS.SKILL_UPS.trivial
  local cr = craftable and true or false
  local pk = picked and true or false
  if row._lastSkillUp == up and row._lastSkillCr == cr and row._lastSkillPk == pk then
    return
  end
  row._lastSkillUp, row._lastSkillCr, row._lastSkillPk = up, cr, pk
  local k = cr and 1 or (pk and SKILL_UP_DIM_PICKED or SKILL_UP_DIM)
  local c, s = up.color, row.skillUps
  row.name:SetTextColor(c[1] * k, c[2] * k, c[3] * k)
  if not s then return end
  if s.shown ~= up then
    s.shown = up
    local info = up.atlas and s.icon.SetAtlas and type(C_Texture) == "table" and try(C_Texture.GetAtlasInfo, up.atlas)
    local ok, set = false, nil
    if info then ok, set = pcall(s.icon.SetAtlas, s.icon, up.atlas) end
    s.atlas = ok and set ~= false
    if s.atlas then s.icon:Show() else s.icon:Hide() end
    for i, t in ipairs(s.own) do
      if not s.atlas and i <= up.chevrons then
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", row, "TOPLEFT", s.x, s.y - 1 + (up.chevrons - 1) * 1.5 - (i - 1) * 3)
        t:SetVertexColor(c[1], c[2], c[3])
        t:Show()
      else
        t:Hide()
      end
    end
  end
  -- the game's picture has its own colour; short of mats, both dim with the name
  local a = cr and 1 or 0.7
  if s._lastAlpha ~= a then
    s._lastAlpha = a
    s.icon:SetAlpha(a)
    for _, t in ipairs(s.own) do t:SetAlpha(a) end
  end
end

-- ------------------------------------------------ a recipe list in folding categories --
-- The three modules' recipe lists by the game's own categories (Leather Gauntlets, Cloaks, Reagents ...), each under a
-- line that folds it (the Director, 23 Dec: "Foldable headers inside the list"). Only once two or more are in view; a
-- list of one kind is a plain list.
-- Modern Forever Slate 3x14 vertical difficulty pip on single-line 24px recipe rows.
function BS.makeDiffPip(row, px)
  if not row then return nil end
  local pip = row:CreateTexture(nil, "ARTWORK", nil, 2)
  pip:SetSize(3, 14)
  pip:SetPoint("LEFT", row, "LEFT", num(px, 6), 0)
  paintSolid(pip, BS.SLATE.diffPips.trivial[1], BS.SLATE.diffPips.trivial[2], BS.SLATE.diffPips.trivial[3], 1)
  row.diffPip = pip
  return pip
end

function BS.setDiffPip(row, diff, craftable, picked)
  if not row then return end
  local key = (type(diff) == "string" and BS.SLATE.diffPips[diff]) and diff or "trivial"
  local c = BS.SLATE.diffPips[key]
  local pipA = craftable and 1.0 or (picked and 0.85 or 0.55)
  if row.diffPip then
    paintSolid(row.diffPip, c[1], c[2], c[3], pipA)
    row.diffPip:Show()
  end
  if row.name then
    local nc = picked and { 1.00, 1.00, 1.00 } or (key == "trivial" and BS.SLATE.rowTextTriv or BS.SLATE.rowText)
    BS.setColorIf(row.name, nc[1], nc[2], nc[3])
    row.name:SetAlpha(craftable and 1.0 or (picked and 0.88 or 0.55))
  end
end

BS.CAT_ROW_H = 22
local CAT_NAME, CAT_COUNT = BS.SLATE.catText, "|cff8f9ab0"
local CAT_LAST = 1e6

-- The game's recipe category cid: its name, and its place in the game's order as { its top parent's, ..., its own }.
-- cache: one table for a whole list.
function BS.recipeCategory(cid, cache)
  if cid == nil or isSecretVal(cid) then return "", nil end
  local c = cache[cid]
  if c then return c.name, c.path end
  c = { name = "" }
  cache[cid] = c
  local get = type(C_TradeSkillUI) == "table" and C_TradeSkillUI.GetCategoryInfo
  local id = cid
  for up = 0, 5 do
    local ci = type(get) == "function" and id and try(get, id)
    if type(ci) ~= "table" or isSecretVal(ci) then break end
    if up == 0 then c.name, c.path = cleanStr(ci.name), {} end
    table.insert(c.path, 1, isSecretVal(ci.uiOrder) and CAT_LAST or num(ci.uiOrder, CAT_LAST))
    id = ci.parentCategoryID
    if isSecretVal(id) or id == 0 or id == cid then id = nil end
  end
  return c.name, c.path
end

local function pathOrder(a, b)
  if not (a and b) then return a and -1 or b and 1 or 0 end
  for i = 1, max(#a, #b) do
    local l, r = a[i] or -1, b[i] or -1
    if l ~= r then return l < r and -1 or 1 end
  end
  return 0
end

-- Gives each recipe just read, still in the game's order, its category: r.cat and r.catRank (its place), from r.header
-- and r.headerPath. By the game's own order where it says, else as first seen; one without a category is Other, last.
function BS.tagCategories(list)
  local cats, byName, named = {}, {}, false
  for _, r in ipairs(list) do
    if cleanStr(r.header) ~= "" then named = true break end
  end
  for i, r in ipairs(list) do
    local name = cleanStr(r.header)
    local blank = name == ""
    if blank then name = named and "Other" or "General" end
    local c = byName[name]
    if not c then
      c = { path = r.headerPath, first = i, blank = blank }
      byName[name] = c
      cats[#cats + 1] = c
    elseif pathOrder(r.headerPath, c.path) < 0 then
      c.path = r.headerPath
    end
    r.cat = name
  end
  table.sort(cats, function(a, b)
    if a.blank ~= b.blank then return b.blank end
    local o = pathOrder(a.path, b.path)
    if o ~= 0 then return o < 0 end
    return a.first < b.first
  end)
  for i, c in ipairs(cats) do c.rank = i end
  for _, r in ipairs(list) do r.catRank = byName[r.cat].rank end
  return list
end

-- The list's rows as shown: { kind = "header", cat, count, collapsed } and { kind = "recipe", recipe }. Each category
-- keeps vis's own order. open: every one unfolded (a search: a hit is never hidden).
function BS.displayRows(vis, collapsed, open)
  local cats, byName = {}, {}
  for i, r in ipairs(vis) do
    local name = r.cat or "General"
    local c = byName[name]
    if not c then
      c = { cat = name, rank = num(r.catRank, CAT_LAST), first = i, list = {} }
      byName[name] = c
      cats[#cats + 1] = c
    end
    c.list[#c.list + 1] = r
  end
  local rows = {}
  if #cats < 2 then
    for i, r in ipairs(vis) do rows[i] = { kind = "recipe", recipe = r } end
    return rows
  end
  table.sort(cats, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    return a.first < b.first
  end)
  for _, c in ipairs(cats) do
    local shut = not open and collapsed[c.cat] == true
    rows[#rows + 1] = { kind = "header", cat = c.cat, count = #c.list, collapsed = shut }
    if not shut then
      for _, r in ipairs(c.list) do rows[#rows + 1] = { kind = "recipe", recipe = r } end
    end
  end
  return rows
end

-- A category's line: a small box with a minus (open) or a plus (folded), its name in gold and how many are in it.
BS.CAT_NEST_INSET = 8

BS._nestedColors = setmetatable({}, { __mode = "k" })

function BS.nestedRowColor(c, nested)
  if not nested or type(c) ~= "table" then return c end
  local hit = BS._nestedColors[c]
  if hit then return hit end
  local f = 0.54
  local out = {
    clamp01(num(c[1], 0) * f),
    clamp01(num(c[2], 0) * f),
    clamp01(num(c[3], 0) * f),
    clamp01(min(0.98, num(c[4], 0.92) + 0.06)),
  }
  if type(c.to) == "table" then
    out.to = {
      clamp01(num(c.to[1], 0) * f),
      clamp01(num(c.to[2], 0) * f),
      clamp01(num(c.to[3], 0) * f),
      clamp01(min(0.98, num(c.to[4], 0.92) + 0.06)),
    }
    out.across = c.across
  end
  BS._nestedColors[c] = out
  return out
end

local function makeCatRow(list, st)
  local b = x.newFrame("Button", nil, list.parent)
  if not b then return nil end
  b:SetHeight(BS.CAT_ROW_H)
  b:EnableMouse(true)
  b.bg = b:CreateTexture(nil, "BACKGROUND", nil, -7)
  b.bg:SetAllPoints()
  paintSolid(b.bg, BS.SLATE.catBg[1], BS.SLATE.catBg[2], BS.SLATE.catBg[3], BS.SLATE.catBg[4])
  local topRule = b:CreateTexture(nil, "BACKGROUND", nil, -5)
  topRule:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  topRule:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
  topRule:SetHeight(1)
  paintSolid(topRule, 0, 0, 0, 0)
  local accent = b:CreateTexture(nil, "BORDER", nil, 1)
  accent:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  accent:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
  accent:SetWidth(2)
  paintSolid(accent, 0, 0, 0, 0)
  local rule = b:CreateTexture(nil, "BACKGROUND", nil, -5)
  rule:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
  rule:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
  rule:SetHeight(1)
  paintSolid(rule, BS.SLATE.catEdge[1], BS.SLATE.catEdge[2], BS.SLATE.catEdge[3], BS.SLATE.catEdge[4])
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  ui.paint(hl, st.hoverFill)
  local function bar(sub, w, h, r, g, bl)
    local t = b:CreateTexture(nil, "ARTWORK", nil, sub)
    t:SetSize(w, h)
    t:SetPoint("CENTER", b, "LEFT", 13, 0)
    paintSolid(t, r, g, bl, 1)
    return t
  end
  b.box = bar(1, 13, 13, 0, 0, 0)
  b.box:SetAlpha(0)
  b.boxIn = bar(2, 11, 11, 0, 0, 0)
  b.boxIn:SetAlpha(0)
  b.minus = bar(3, 7, 1, CAT_NAME[1], CAT_NAME[2], CAT_NAME[3])
  b.plus = bar(3, 1, 7, CAT_NAME[1], CAT_NAME[2], CAT_NAME[3])
  b.name = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.name:SetPoint("LEFT", b, "LEFT", 26, 0)
  b.name:SetPoint("RIGHT", b, "RIGHT", -8, 0)
  b.name:SetJustifyH("LEFT")
  try(b.name.SetWordWrap, b.name, false)
  BS.styleText(b.name, "section")
  b.name:SetTextColor(CAT_NAME[1], CAT_NAME[2], CAT_NAME[3])
  b:SetScript("OnClick", function(self) if self.cat then list:Toggle(self.cat) end end)
  return b
end

-- The scrolling list of w (a window of the three modules): w.catList. w.listOffset counts its rows, of either kind.
-- opts: parent, x, y (its first row's place), count, rowH, gap (as many recipe rows as w.recipeRows), style, draw() (the
-- window's own redraw), sound(). Folded categories are w.collapsedCats[name], for as long as the window is there.
function BS.makeCatList(w, opts)
  local list = { rows = {}, heads = {}, rails = {}, parent = opts.parent }
  local viewH = opts.count * opts.rowH + (opts.count - 1) * opts.gap
  w.collapsedCats = w.collapsedCats or {}
  w.catList = list

  local function height(row) return row.kind == "header" and BS.CAT_ROW_H or opts.rowH end
  -- the last row that still fits with off rows scrolled away
  local function lastFrom(off)
    local y = 0
    for i = off + 1, #list.rows do
      y = y + height(list.rows[i])
      if y > viewH then return i - 1 end
      y = y + opts.gap
    end
    return #list.rows
  end
  local function clampOff() w.listOffset = max(0, min(list.maxOff or 0, floor(num(w.listOffset, 0)))) end

  -- The recipes in view, sorted, and what's searched for. list.best: the first of them not folded away.
  function list:Set(vis, query)
    self.searching = query ~= nil and query ~= ""
    self.rows = BS.displayRows(vis, w.collapsedCats, self.searching)
    self.best = nil
    local headed = self.rows[1] and self.rows[1].kind == "header"
    for _, r in ipairs(vis) do
      if not (headed and not self.searching and w.collapsedCats[r.cat]) then self.best = r break end
    end
    local y, off = 0, #self.rows
    for i = #self.rows, 1, -1 do
      y = y + height(self.rows[i])
      if y > viewH then break end
      off, y = i - 1, y + opts.gap
    end
    self.maxOff = off
    clampOff()
  end

  -- What the scroll bar takes: how far, how many it shows, how many there are.
  function list:Range() return w.listOffset, max(1, #self.rows - self.maxOff), #self.rows end

  -- Scrolls until the recipe isIt(r) says is in view, its category's line with it when both fit.
  function list:Reveal(isIt)
    local at
    for i, row in ipairs(self.rows) do
      if row.recipe and isIt(row.recipe) then at = i break end
    end
    if not at then return false end
    if at <= w.listOffset or at > lastFrom(w.listOffset) then
      local head = at
      while head > 1 and self.rows[head].kind ~= "header" do head = head - 1 end
      w.listOffset = lastFrom(head - 1) >= at and head - 1 or at - 1
      clampOff()
    end
    return true
  end

  -- Lays the rows in view out, the category lines too: the recipes for w.recipeRows, and each one's number in the list.
  function list:Place(rowW)
    local recipes, nums, heads, railIdx, y = {}, {}, 0, 0, 0
    local nested = self.rows[1] and self.rows[1].kind == "header" and true or false
    local indent = nested and BS.CAT_NEST_INSET or 0
    local itemW = max(80, rowW - indent)
    for i = w.listOffset + 1, lastFrom(w.listOffset) do
      local row = self.rows[i]
      local f
      if row.kind == "header" then
        heads = heads + 1
        f = self.heads[heads] or makeCatRow(self, opts.style)
        self.heads[heads] = f
        if f then
          f.cat = row.cat
          local txt = row.cat .. "  " .. CAT_COUNT .. "(" .. row.count .. ")|r"
          if f._ffCatTxt ~= txt then
            f._ffCatTxt = txt
            f.name:SetText(txt)
          end
          local collapsed = row.collapsed and true or false
          if f.collapsed ~= collapsed then
            f.collapsed = collapsed
            if collapsed then f.plus:Show() else f.plus:Hide() end
          end
          if f._ffCatW ~= rowW then
            f._ffCatW = rowW
            f:SetWidth(rowW)
          end
          if not f:IsShown() then f:Show() end
        end
      else
        recipes[#recipes + 1], nums[#nums + 1] = row.recipe, i
        f = w.recipeRows[#recipes]
      end
      if f then
        local px = opts.x + (row.kind == "header" and 0 or indent)
        local py = opts.y - y
        if f._ffCatPx ~= px or f._ffCatPy ~= py or f._ffCatPar ~= self.parent then
          f._ffCatPx, f._ffCatPy, f._ffCatPar = px, py, self.parent
          f:ClearAllPoints()
          f:SetPoint("TOPLEFT", self.parent, "TOPLEFT", px, py)
        end
      end
      if nested and row.kind ~= "header" and self.parent and self.parent.CreateTexture then
        railIdx = railIdx + 1
        local rail = self.rails[railIdx]
        if not rail then
          rail = self.parent:CreateTexture(nil, "BORDER", nil, 1)
          paintSolid(rail, 0.149, 0.173, 0.220, 0.65)
          self.rails[railIdx] = rail
        end
        local rx, ry, rh = opts.x + 2, opts.y - y, opts.rowH + opts.gap
        if rail._ffRx ~= rx or rail._ffRy ~= ry then
          rail._ffRx, rail._ffRy = rx, ry
          rail:ClearAllPoints()
          rail:SetPoint("TOPLEFT", self.parent, "TOPLEFT", rx, ry)
        end
        if rail._ffRh ~= rh then
          rail._ffRh = rh
          rail:SetSize(2, rh)
        end
        if not rail:IsShown() then rail:Show() end
      end
      y = y + height(row) + opts.gap
    end
    for i = heads + 1, #self.heads do
      if self.heads[i]:IsShown() then self.heads[i]:Hide() end
    end
    for i = railIdx + 1, #self.rails do
      if self.rails[i]:IsShown() then self.rails[i]:Hide() end
    end
    return recipes, nums, itemW, nested
  end

  function list:Hide()
    for _, f in ipairs(self.heads) do
      if f:IsShown() then f:Hide() end
    end
    for _, r in ipairs(self.rails) do
      if r:IsShown() then r:Hide() end
    end
  end

  function list:Scroll(delta)
    local prev = w.listOffset
    w.listOffset = w.listOffset - num(delta, 0)
    clampOff()
    if w.listOffset == prev then return end
    opts.draw(true)
  end

  -- Folds or unfolds one; nothing while searching, when all are open.
  function list:Toggle(cat)
    if self.searching then return end
    if opts.sound then opts.sound() end
    w.collapsedCats[cat] = not w.collapsedCats[cat] or nil
    opts.draw()
  end
  return list
end

-- Shared dirty-checked widget mutators used across profession panels to skip redundant C++ layout/text work.
function BS.setTextIf(fs, txt)
  if not fs then return false end
  local s = txt == nil and "" or tostring(txt)
  if fs._ffTxt == s then return false end
  fs._ffTxt = s
  fs:SetText(s)
  return true
end

function BS.setTexIf(tex, path)
  if not tex then return false end
  if tex._ffTex == path then return false end
  tex._ffTex = path
  tex._ffColR = nil
  tex:SetTexture(path)
  return true
end

function BS.setColorIf(fs, r, g, b, a)
  if not fs then return false end
  local aa = a == nil and 1 or a
  if fs._ffCr == r and fs._ffCg == g and fs._ffCb == b and fs._ffCa == aa then return false end
  fs._ffCr, fs._ffCg, fs._ffCb, fs._ffCa = r, g, b, aa
  if a == nil then fs:SetTextColor(r, g, b) else fs:SetTextColor(r, g, b, a) end
  return true
end

function BS.setWidthIf(f, w)
  if not f or f._ffW == w then return false end
  f._ffW = w
  f:SetWidth(w)
  return true
end

function BS.setHeightIf(f, h)
  if not f or f._ffH == h then return false end
  f._ffH = h
  f:SetHeight(h)
  return true
end

function BS.setSizeIf(f, w, h)
  if not f or (f._ffW == w and f._ffH == h) then return false end
  f._ffW, f._ffH = w, h
  f:SetSize(w, h)
  return true
end

function BS.setPointIf(f, pt, rel, relPt, x, y)
  if not f then return false end
  local ox, oy = x or 0, y or 0
  if f._ffPt == pt and f._ffRel == rel and f._ffRelPt == relPt and f._ffPx == ox and f._ffPy == oy then
    return false
  end
  f._ffPt, f._ffRel, f._ffRelPt, f._ffPx, f._ffPy = pt, rel, relPt, ox, oy
  f:ClearAllPoints()
  f:SetPoint(pt, rel, relPt, ox, oy)
  return true
end

-- What's searched for in w's list, in small letters.
function BS.searchText(w)
  local s = w.search and cleanStr(try(w.search.GetText, w.search)) or ""
  return (s:lower():gsub("^%s+", ""):gsub("%s+$", ""))
end

-- The search box changed: true when the player typed, false when it's what BS.clearSearch did (the game may say so a
-- moment later, when the list has already scrolled to what it was cleared for).
function BS.searchTyped(w)
  local s = BS.searchText(w)
  local prev = w._searchText or ""
  if prev == s then return false end
  if prev == "" or s == "" then
    w._searchExplicitFilter = nil
    w._searchExplicitWbTab = nil
  end
  w._searchText = s
  return true
end

function BS.clearSearch(w)
  w._searchExplicitFilter = nil
  w._searchExplicitWbTab = nil
  if not w.search or BS.searchText(w) == "" then
    w._searchText = ""
    return
  end
  w._searchText = ""
  try(w.search.SetText, w.search, "")
end

-- Effective filter and optional workbench tab while searching:
-- Typing a non-empty query negates all filters ("all") and workbench tabs ("all") ONLY while searching,
-- without modifying the user's saved w.filter / w.workbenchTab, unless the user explicitly clicked a pill/tab
-- during the active search. Clearing the search immediately restores the user's saved filter & tab.
function BS.effectiveSearchFilters(w, q, hasWbTabs)
  local query = q ~= nil and q or BS.searchText(w)
  local savedFilter = (w and w.filter) or "all"
  local savedWb = hasWbTabs and ((w and w.workbenchTab) or "all") or nil
  if query == "" then
    if w then
      w._searchExplicitFilter = nil
      w._searchExplicitWbTab = nil
    end
    return savedFilter, savedWb
  end
  local effFilter = (w and w._searchExplicitFilter) and savedFilter or "all"
  local effWb = hasWbTabs and ((w and w._searchExplicitWbTab) and savedWb or "all") or nil
  return effFilter, effWb
end

function BS.noteFilterPick(w)
  if not w then return end
  if BS.searchText(w) ~= "" then
    w._searchExplicitFilter = true
  else
    w._searchExplicitFilter = nil
  end
end

function BS.noteWbTabPick(w)
  if not w then return end
  if BS.searchText(w) ~= "" then
    w._searchExplicitWbTab = true
  else
    w._searchExplicitWbTab = nil
  end
end

-- -------------------------- Shared Condensed Blizzard UI Icon & Skill Cartouche --
-- Compact 22x22 icon-only Blizzard UI fallback button tucked beside the X close medallion.
function BS.makeBlizzardIconBtn(parent, opts)
  if not parent then return nil end
  opts = type(opts) == "table" and opts or {}
  local btn = x.newFrame("Button", nil, parent)
  if not btn then return nil end
  btn:SetSize(22, 22)
  if opts.anchorTo then
    btn:SetPoint("RIGHT", opts.anchorTo, "LEFT", num(opts.gap, -6), 0)
  end
  local rawSt = opts.style or {}
  local isSlate = opts.slate and true or false
  local st = {
    fill = rawSt.fill or { 0.13, 0.10, 0.075, 0.96 },
    edge = (isSlate and (rawSt.edge or BS.SLATE.pillEdge)) or { 0.86, 0.70, 0.36, 0.98 },
    text = rawSt.text or { 0.96, 0.92, 0.80 },
  }
  btn._styleOn = st
  local ic = btn:CreateTexture(nil, "ARTWORK", nil, 2)
  ic:SetSize(16, 16)
  ic:SetPoint("CENTER", btn, "CENTER", 0, 0)
  ic:SetTexCoord(0.06, 0.94, 0.06, 0.94)
  ic:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
  btn.iconTex = ic
  if type(opts.onClick) == "function" then
    btn:SetScript("OnClick", function() pcall(opts.onClick) end)
  end
  if ui and ui.tip then
    ui.tip(btn, opts.tipTitle or "Blizzard UI", opts.tipText or "Switch to the default Blizzard profession window for this session.")
  end
  BS.skinButton(btn, {
    kind = "button",
    hero = false,
    slate = isSlate,
    fill = st.fill,
    edge = st.edge,
    text = st.text,
    icon = ic,
  })
  return btn
end

-- Sculpted inline header Skill Level bar (340x30, "300 / 300") seated in Header Row 1 beside the Blizzard UI icon,
-- drawn with the game's own profession skill bar art where the client has it (the Director, 23 Dec / 28 Dec).
-- opts.key: the profession, for the game's fill for it. opts.anchorTo/gap/offsetY: inline header anchoring beside a
-- right-hand button (compensating for Blizzard's bottom drop-shadow padding so the visible bezel centers cleanly).
-- opts.w, h, fontSize: another size (e.g. Leatherworking beside its center buckle, or the overview's cards).
BS.SKILL_BAR_W, BS.SKILL_BAR_H = 340, 30
local SKILL_BAR_DROP = 6 -- fallback offset when called without opts.anchorTo
local SKILL_ART = "Professions-skillbar-"

local function atlasInfo(name)
  local info = type(C_Texture) == "table" and try(C_Texture.GetAtlasInfo, name)
  return type(info) == "table" and info or nil
end

-- One of the game's bar pieces across the bar. It's much longer than ours: its round ends are kept, only its middle
-- shortened (a client without texture slices squeezes it).
local function barPiece(tex, bar, name, info)
  if not (tex.SetAtlas and pcall(tex.SetAtlas, tex, name)) then return false end
  tex:ClearAllPoints()
  tex:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
  tex:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
  local w, h = num(info.width, 0), num(info.height, 0)
  local bw, bh = safeSize(bar)
  if h > 0 and w / h > bw / max(1, bh) * 1.05 then
    local cap = min(h * 0.7, bw * 0.3)
    try(tex.SetTextureSliceMargins, tex, cap, 0, cap, 0)
  end
  return true
end

-- The game's art on a skinned bar: its trough and frame in place of ours, its fill for this profession if there is one,
-- else ours or its plain one in the profession's colour. The fill stops short of the frame's round corners, under its
-- rim, so nothing clips it: a mask here came out a 2 px slit in Forever's client, and the fill with it (the Director,
-- 23 Dec). False: our own art stays.
local SKILL_ART_INSET = 4
local SKILL_ART_KEY = { smelting = "mining" } -- the game's name for a profession, where it isn't ours
local SKILL_ART_KIT = {
  alchemy        = "Alchemy",
  archaeology    = "Archaeology",
  blacksmithing  = "Blacksmithing",
  cooking        = "Cooking",
  enchanting     = "Enchanting",
  engineering    = "Engineering",
  firstaid       = "FirstAid",
  fishing        = "Fishing",
  herbalism      = "Herbalism",
  inscription    = "Inscription",
  jewelcrafting  = "Jewelcrafting",
  leatherworking = "Leatherworking",
  mining         = "Mining",
  poisons        = "Alchemy",
  skinning       = "Skinning",
  smelting       = "Mining",
  tailoring      = "Tailoring",
}
local SKILL_FLIPBOOK_FRAME_H = 34
-- Professions-skillbar-frame (451x29) carries ~31% transparent drop-shadow padding below its bottom silver rim.
-- Keeping bg/fill/flare inside [insetTop, bh - insetBot] eliminates bottom overflow at every bar height (22px cards & 36px top bars).
local function gameBarVerticalInsets(bh)
  bh = num(bh, 24)
  local insetTop = max(3, floor(bh * 0.12 + 0.5))
  local insetBot = max(6, ceil(bh * 0.31))
  if bh - insetTop - insetBot < 8 then
    insetTop, insetBot = 2, max(4, bh - 10)
  end
  return insetTop, insetBot
end
function BS.dressSkillBar(bar, key)
  local skin = bar and bar._ffBarSkin
  local bgInfo, frInfo = atlasInfo(SKILL_ART .. "bg"), atlasInfo(SKILL_ART .. "frame")
  if not (skin and bgInfo and frInfo) or skin.gameArt then return false end
  local bg = bar:CreateTexture(nil, "BACKGROUND", nil, -6)
  local fr = bar:CreateTexture(nil, "ARTWORK", nil, 5)
  if not (barPiece(bg, bar, SKILL_ART .. "bg", bgInfo) and barPiece(fr, bar, SKILL_ART .. "frame", frInfo)) then
    bg:Hide()
    fr:Hide()
    return false
  end
  skin.gameArt = { bg = bg, frame = fr }
  for _, t in ipairs({ skin.troughTex, skin.troughShade, skin.troughLip, skin.shadow }) do t:Hide() end
  for _, t in ipairs(skin.frameSlice.pieces) do t:Hide() end

  local _, bh = safeSize(bar)
  local insetTop, insetBot = gameBarVerticalInsets(bh)
  local fill, tint, inset = skin.fillTex, skin._fillRGBA, SKILL_ART_INSET
  skin.insetX, skin.insetY = inset, insetTop
  skin.insetTop, skin.insetBot = insetTop, insetBot
  bg:ClearAllPoints()
  bg:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -(insetTop - 1))
  bg:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -1, insetBot - 1)
  -- Sculpted riveted outer bezel wrapping Blizzard's thin silver skillbar rim so every skill bar sits grounded in a frame
  local pad = bh >= 30 and 4 or 3
  local bezel = x.newFrame("Frame", nil, bar)
  if bezel then
    bezel:EnableMouse(false)
    try(bezel.SetFrameLevel, bezel, num(try(bar.GetFrameLevel, bar), 20))
    bezel:SetPoint("TOPLEFT", bar, "TOPLEFT", 1 - pad, -(insetTop - 1) + pad)
    bezel:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -1 + pad, (insetBot - 1) - pad)
    local bezelShadow = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
    bezelShadow:SetPoint("TOPLEFT", bezel, "TOPLEFT", -1, 0)
    bezelShadow:SetPoint("BOTTOMRIGHT", bezel, "BOTTOMRIGHT", 1, -2)
    paintSolid(bezelShadow, 0.01, 0.008, 0.006, 0.72)
    local bezelMat = bar:CreateTexture(nil, "BACKGROUND", nil, -7)
    bezelMat:SetPoint("TOPLEFT", bezel, "TOPLEFT", 2, -2)
    bezelMat:SetPoint("BOTTOMRIGHT", bezel, "BOTTOMRIGHT", -2, 2)
    paintSolid(bezelMat, 0.035, 0.028, 0.022, 0.94)
    local bezelSlice = BS.makeNineSlice(
      bezel, BS.TEX_BAR_FRAME, "ARTWORK", 6,
      14 / 256, 242 / 256, 6 / 32, 26 / 32,
      bh >= 30 and 10 or 8, bh >= 30 and 4 or 3, true, 0.36
    )
    if bezelSlice then
      local ec = skin._edgeRGBA or { 0.90, 0.74, 0.38, 0.98 }
      bezelSlice:SetTint(ec[1], ec[2], ec[3], ec[4])
    end
    skin.gameArt.bezel = bezel
    skin.gameArt.bezelSlice = bezelSlice
    skin.gameArt.bezelShadow = bezelShadow
    skin.gameArt.bezelMat = bezelMat
  end
  fill:ClearAllPoints()
  fill:SetPoint("TOPLEFT", bar, "TOPLEFT", inset, -insetTop)
  fill:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", inset, insetBot)
  local innerH = max(10, bh - insetTop - insetBot)
  skin.fillEdgeGlow:SetHeight(innerH)
  if skin.label then
    skin.label:ClearAllPoints()
    skin.label:SetPoint("CENTER", bar, "CENTER", 0, floor((insetBot - insetTop) / 2 + 0.5))
  end

  local lk = key and string.lower(tostring(key)) or nil
  local kit = lk and SKILL_ART_KIT[lk] or nil
  local art = lk and (SKILL_ART_KEY[lk] or lk) or nil
  -- Blizzard_ProfessionsRankBar uses Skillbar_Fill_Flipbook_<Enum.Profession> (2-col x N-row flipbook, 34px frame height)
  -- and Skillbar_Flare_<Enum.Profession>; fall back to DefaultBlue or legacy static atlases when present.
  local fillAtlas, info, own, isFlipbook
  if kit then
    local fbName = "Skillbar_Fill_Flipbook_" .. kit
    local fbInfo = atlasInfo(fbName)
    if fbInfo then fillAtlas, info, own, isFlipbook = fbName, fbInfo, true, true end
  end
  if not info and art then
    local stName = SKILL_ART .. "fill-" .. art
    local stInfo = atlasInfo(stName)
    if stInfo then fillAtlas, info, own, isFlipbook = stName, stInfo, true, false end
  end
  if not info then
    local fbDef = "Skillbar_Fill_Flipbook_DefaultBlue"
    local fbInfo = atlasInfo(fbDef)
    if fbInfo then fillAtlas, info, own, isFlipbook = fbDef, fbInfo, false, true end
  end
  if not info then
    local stDef = SKILL_ART .. "fill-default"
    local stInfo = atlasInfo(stDef)
    if stInfo then fillAtlas, info, own, isFlipbook = stDef, stInfo, false, false end
  end

  if info and pcall(fill.SetAtlas, fill, fillAtlas) then
    try(fill.SetHorizTile, fill, false)
    try(fill.SetVertTile, fill, false)
    local u0, u1 = num(info.leftTexCoord, 0), num(info.rightTexCoord, 1)
    local v0, v1 = num(info.topTexCoord, 0), num(info.bottomTexCoord, 1)
    if isFlipbook then
      local ih = num(info.height, 0)
      local rows = ih >= (SKILL_FLIPBOOK_FRAME_H * 2) and max(1, floor(ih / SKILL_FLIPBOOK_FRAME_H + 0.5)) or 1
      local cols = rows >= 2 and 2 or 1
      u1 = u0 + (u1 - u0) / cols
      v1 = v0 + (v1 - v0) / rows
    end
    skin.fillCoords = { u0, u1, v0, v1 }
    try(fill.SetTexCoord, fill, u0, u1, v0, v1)
    if own then
      skin.gameArt.ownFill = true
      try(fill.SetDesaturated, fill, false)
      fill:SetVertexColor(1, 1, 1, 1)
    else
      skin.gameArt.defaultFill = true
      try(fill.SetDesaturated, fill, true)
      if tint then fill:SetVertexColor(clamp01(tint[1] * 2), clamp01(tint[2] * 2), clamp01(tint[3] * 2), 1) end
    end
    if own and kit then
      local flareAtlas = "Skillbar_Flare_" .. kit
      local flareInfo = atlasInfo(flareAtlas)
      if flareInfo then
        local flare = bar:CreateTexture(nil, "ARTWORK", nil, 2)
        if flare.SetAtlas and pcall(flare.SetAtlas, flare, flareAtlas) then
          try(flare.SetBlendMode, flare, "ADD")
          flare:SetVertexColor(1, 1, 1, 1)
          flare:SetAlpha(0.70)
          flare:SetPoint("TOPRIGHT", fill, "TOPRIGHT", 0, 0)
          flare:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
          flare:SetWidth(24)
          flare:Hide()
          skin.gameArt.flare = flare
          if skin.fillEdge then skin.fillEdge:Hide() end
          if skin.fillEdgeGlow then skin.fillEdgeGlow:Hide() end
        else
          flare:Hide()
        end
      end
    end
  end
  return true
end

-- A skill-up on the top skill bar: a band of light runs along the fill, the glow behind it swells and the words flash.
-- Its OnUpdate is there only while it plays. (The Director, 23 Dec: "We should do a flash/animation on the skill bar".)
BS.SKILL_FLASH_DUR = 0.85
local SKILL_TEXT, SKILL_TEXT_LIT = { 1.00, 0.96, 0.88 }, { 1.00, 0.96, 0.55 }
local SKILL_AURA, SKILL_AURA_LIT, SHIMMER_W = 0.24, 0.85, 72

local function setSkillText(bar, k)
  local a, b = SKILL_TEXT, SKILL_TEXT_LIT
  bar._ffBarSkin.label:SetTextColor(a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k)
end

function BS.stopSkillFlash(bar)
  local fl = bar and bar._ffSkillFlash
  if not (fl and fl.t) then return end
  fl.t = nil
  bar:SetScript("OnUpdate", nil)
  fl.band:Hide()
  bar.auraTex:SetAlpha(SKILL_AURA)
  setSkillText(bar, 0)
end

-- One step of it; false once it's over.
function BS.stepSkillFlash(bar, dt)
  local fl = bar and bar._ffSkillFlash
  if not (fl and fl.t) then return false end
  fl.t = fl.t + max(0, num(dt, 0))
  local u = fl.t / BS.SKILL_FLASH_DUR
  if u >= 1 then
    BS.stopSkillFlash(bar)
    return false
  end
  local swell = sin(u * pi)
  bar.auraTex:SetAlpha(SKILL_AURA + (SKILL_AURA_LIT - SKILL_AURA) * swell)
  setSkillText(bar, 1 - u * u)
  -- the band, cut off at the fill's own ends
  local skin = bar._ffBarSkin
  local fw = num(try(skin.fillTex.GetWidth, skin.fillTex), 0)
  local from = -SHIMMER_W + (fw + SHIMMER_W) * u
  local x0, x1 = max(0, from), min(fw, from + SHIMMER_W)
  if x1 - x0 < 1 then
    fl.band:Hide()
  else
    fl.band:ClearAllPoints()
    fl.band:SetPoint("TOPLEFT", skin.fillTex, "TOPLEFT", x0, 0)
    fl.band:SetPoint("BOTTOMLEFT", skin.fillTex, "BOTTOMLEFT", x0, 0)
    fl.band:SetWidth(x1 - x0)
    fl.band:SetTexCoord((x0 - from) / SHIMMER_W, (x1 - from) / SHIMMER_W, 0.25, 0.75)
    fl.band:SetAlpha(min(1, 1.5 * swell))
    fl.band:Show()
  end
  return true
end

function BS.flashSkillBar(bar)
  if not (bar and bar._ffCartouche and isFrameVisible(bar)) then return false end
  local fl = bar._ffSkillFlash
  if not fl then
    fl = { count = 0, band = bar:CreateTexture(nil, "ARTWORK", nil, 3) }
    fl.band:SetTexture(BS.TEX_CLOSE_GLOW)
    try(fl.band.SetBlendMode, fl.band, "ADD")
    fl.band:SetVertexColor(1.00, 0.93, 0.66)
    fl.band:Hide()
    fl.onUpdate = function(_, dt) BS.stepSkillFlash(bar, min(num(dt, 0), 0.05)) end
    if type(bar.HookScript) == "function" then
      pcall(bar.HookScript, bar, "OnHide", function() BS.stopSkillFlash(bar) end)
    end
    bar._ffSkillFlash = fl
  end
  fl.t, fl.count = 0, fl.count + 1
  BS.stepSkillFlash(bar, 0)
  bar:SetScript("OnUpdate", fl.onUpdate)
  return true
end

-- The skill a window has just drawn: a flash when it's more than the last one drawn since the window opened.
function BS.noteSkill(bar, skill)
  if not bar then return false end
  local last = bar._ffSkill
  bar._ffSkill = num(skill, 0)
  if last and last > 0 and bar._ffSkill > last then return BS.flashSkillBar(bar) end
  return false
end

function BS.makeSkillCartouche(parent, opts)
  if not parent then return nil end
  opts = type(opts) == "table" and opts or {}
  local baseLvl = num(opts.baseLvl, num(try(parent.GetFrameLevel, parent), 28))
  local skillBar = x.newFrame("Frame", nil, parent)
  if not skillBar then return nil end
  local barW, barH = num(opts.w, BS.SKILL_BAR_W), num(opts.h, BS.SKILL_BAR_H)
  skillBar:SetSize(barW, barH)
  try(skillBar.SetFrameLevel, skillBar, baseLvl + 8)

  local gc = opts.glowColor or { 0.92, 0.82, 0.48 }
  local skillAura = skillBar:CreateTexture(nil, "BACKGROUND", nil, -8)
  skillAura:SetPoint("CENTER", skillBar, "CENTER", 0, 0)
  skillAura:SetSize(barW + 40, barH + 22)
  skillAura:SetTexture(opts.glowTex or BS.TEX_CLOSE_GLOW)
  try(skillAura.SetBlendMode, skillAura, "ADD")
  skillAura:SetVertexColor(gc[1], gc[2], gc[3])
  skillAura:SetAlpha(0.24)
  skillBar.auraTex = skillAura

  local skillFill = skillBar:CreateTexture(nil, "BACKGROUND", nil, -3)
  if ui and ui.tip and opts.spell then
    ui.tip(skillBar, opts.spell .. " Skill", "Your current " .. opts.spell .. " proficiency level.")
  end

  local skillText = skillBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  skillText:SetPoint("CENTER", skillBar, "CENTER", 0, 0)
  skillText:SetText(opts.initialText or opts.spell or "300 / 300")
  skillText:SetTextColor(1.00, 0.96, 0.88)
  if BS.styleText then BS.styleText(skillText, "chip", { size = num(opts.fontSize, 14) }) end

  local sk = BS.skinBar(skillBar, skillFill, {
    insetX = 3, insetY = 3,
    fillColor = opts.fillColor or BS.DEFAULT_BAR_FILL,
    edgeColor = opts.edgeColor or (opts.slate and BS.SLATE.barEdge or BS.DEFAULT_EDGE),
    troughColor = opts.troughColor or (opts.slate and BS.SLATE.barTrough or nil),
    slate = opts.slate,
    sparkColor = opts.sparkColor or { 1.00, 0.90, 0.56 },
    label = skillText,
  })
  BS.dressSkillBar(skillBar, opts.key)
  local visOffY = (sk and sk.gameArt) and floor(((sk.insetBot or 10) - (sk.insetTop or 4)) / 2 + 0.5) or 0
  local visH = (sk and sk.gameArt) and max(10, barH - (sk.insetTop or 4) - (sk.insetBot or 10)) or barH
  skillAura:ClearAllPoints()
  skillAura:SetPoint("CENTER", skillBar, "CENTER", 0, visOffY)
  skillAura:SetSize(barW + 24, visH + 16)
  if opts.anchorTo then
    skillBar:SetPoint("RIGHT", opts.anchorTo, "LEFT", num(opts.gap, -16), num(opts.offsetY, 0) - visOffY)
  elseif opts.centerUnderTop then
    skillBar:SetPoint("CENTER", parent, "TOP", num(opts.offsetX, 0), num(opts.centerY, -36) - visOffY)
  else
    skillBar:SetPoint("CENTER", parent, "TOP", num(opts.offsetX, 0), num(opts.offsetY, -2) - SKILL_BAR_DROP)
  end
  local skillTrackW = sk:GetTrackWidth()
  skillBar._ffCartouche = true
  pcall(parent.HookScript, parent, "OnHide", function()
    BS.stopSkillFlash(skillBar)
    skillBar._ffSkill = nil -- the next visit's first skill is no skill-up
  end)
  return skillBar, skillFill, skillText, skillTrackW
end

-- -------------------------------------- the profession tabs down a window's left edge --
-- One set for all nine windows and the page with all professions, whose tab comes first: a tab for each profession the
-- character has (one is enough), the window's own lit, a click on another opens that one (in town with its tagged set
-- and look too: CharSheet.lua's profTownMacro). A window with a secure
-- button in it can't be moved or closed in a fight, so each tab is a plain button and the secure one that casts lies
-- over it on UIParent (BS.attachSecureOverlay). Nothing is made or aimed in a fight: that waits until it's over.
BS.PROF_TAB_SIZE, BS.PROF_TAB_GAP = 36, 4
BS.PROF_TABS_Y = -114
BS.PROF_POS_KEY = "ProfPanel"
local PROF_LEGACY_POS_KEYS = {
  "ProfOverview", "CookingUI", "FirstAidUI",
  "ProfStudio_alchemy", "ProfStudio_blacksmithing", "ProfStudio_enchanting",
  "ProfStudio_engineering", "ProfStudio_leatherworking", "ProfStudio_poisons", "ProfStudio_smelting", "ProfStudio_tailoring",
}
local PROF_TAB_ICON, PROF_TAB_TUCK = 26, 2
local PROF_TABS = {
  { key = "alchemy", name = "Alchemy", spell = 2259, icon = "Trade_Alchemy" },
  { key = "blacksmithing", name = "Blacksmithing", spell = 2018, icon = "Trade_BlackSmithing" },
  { key = "enchanting", name = "Enchanting", spell = 7411, icon = "Trade_Engraving" },
  { key = "engineering", name = "Engineering", spell = 4036, icon = "Trade_Engineering" },
  { key = "leatherworking", name = "Leatherworking", spell = 2108, icon = "INV_Misc_ArmorKit_17" },
  { key = "tailoring", name = "Tailoring", spell = 3908, icon = "Trade_Tailoring" },
  { key = "smelting", name = "Smelting", spell = 2656, icon = "Spell_Fire_FlameBlades", skill = { name = "Mining", spell = 2575 } },
  { key = "cooking", name = "Cooking", spell = 2550, icon = "INV_Misc_Food_15" },
  { key = "firstaid", name = "First Aid", spell = 3273, icon = "Spell_Holy_SealOfSacrifice" },
  { key = "poisons", name = "Poisons", spell = 2842, icon = "Trade_BrewPoison", class = "ROGUE" },
  { key = "runeforging", name = "Runeforging", spell = 53428, icon = "Spell_DeathKnight_FrozenRuneWeapon", class = "DEATHKNIGHT" },
}
-- The page with all of them (ProfThemes.lua's overview), first on every strip.
local OVERVIEW_TAB = { key = "overview", name = "All Professions", icon = "INV_Misc_Book_09" }
local TAB_ON = { fill = BS.SLATE.tabActBg, edge = { 0.824, 0.690, 0.376, 1 } }
local TAB_OFF = { fill = BS.SLATE.tabIdleBg, edge = BS.SLATE.tabIdleEdge }
local profStrips = {}

-- A spell's name in this client's language, by its number.
local function spellNameOf(id)
  if id == nil then return nil end
  local n = cleanStr(try(C_Spell and C_Spell.GetSpellName, id))
  if n == "" then
    local info = try(C_Spell and C_Spell.GetSpellInfo, id)
    n = cleanStr(type(info) == "table" and info.name or nil)
  end
  if n == "" then n = cleanStr((try(GetSpellInfo, id))) end
  return n ~= "" and n or nil
end

-- The profession's spell name when the character has it, else nil. By name, the game only answers for a spell in the
-- spellbook; by number it knows the first rank alone, which a trained character no longer has.
local function knownProf(p)
  if p.class then
    local _, class = try(UnitClass, "player")
    if class ~= p.class then return nil end
  end
  local localName = spellNameOf(p.spell)
  for _, n in ipairs({ localName or p.name, p.name }) do
    if cleanStr((try(GetSpellInfo, n))) ~= "" or type(try(C_Spell and C_Spell.GetSpellInfo, n)) == "table" then return n end
  end
  for _, has in ipairs({ C_SpellBook and C_SpellBook.IsSpellKnown or false, IsSpellKnown or false, IsPlayerSpell or false }) do
    local yes = has and p.spell and try(has, p.spell)
    if yes and not isSecretVal(yes) then return localName or p.name end
  end
  return nil
end

-- One-pass snapshot of all player skill lines so callers like All Professions Overview
-- scan C_SkillInfo / GetProfessions / GetNumSkillLines once instead of 13 times.
function BS.skillRankSnapshot()
  local byName, byId = {}, {}
  local function take(name, rank, most, id)
    local nm = cleanStr(name)
    if isSecretVal(rank) or isSecretVal(most) then return end
    local r, m = num(rank, 0), num(most, 0)
    if m <= 0 then return end
    local rec = { rank = r, most = m, name = nm }
    if nm ~= "" and not byName[nm] then byName[nm] = rec end
    if id and not isSecretVal(id) and not byId[id] then byId[id] = rec end
  end
  local S = type(C_SkillInfo) == "table" and C_SkillInfo or {}
  for i = 1, num(try(S.GetNumSkillLines), 0) do
    local l = try(S.GetSkillLineInfo, i)
    if type(l) == "table" and not l.isHeader then
      take(l.name, l.rank, l.maxRank, l.skillID or l.skillLineID)
    end
  end
  local slots = { try(GetProfessions) }
  for i = 1, 6 do
    if type(slots[i]) == "number" then
      local name, _, rank, most, _, _, id = try(GetProfessionInfo, slots[i])
      take(name, rank, most, id)
    end
  end
  for i = 1, num(try(GetNumSkillLines), 0) do
    local name, header, _, rank, _, _, most = try(GetSkillLineInfo, i)
    if not header then
      take(name, rank, most)
    end
  end
  return { byName = byName, byId = byId }
end

-- The skill the game's skill list has under one of these names (want: { [name] = true }), or under the game's number for
-- it (line, when given), the most it can be, and its name; nil where it doesn't say.
local function profRank(want, line, snap)
  if type(snap) == "table" then
    for k in pairs(want) do
      local hit = snap.byName and snap.byName[k]
      if hit then return hit.rank, hit.most, hit.name end
    end
    if line and snap.byId and snap.byId[line] then
      local hit = snap.byId[line]
      return hit.rank, hit.most, hit.name
    end
    return nil
  end
  local function good(name, rank, most, id)
    if (want[cleanStr(name)] or (line and not isSecretVal(id) and id == line))
      and not isSecretVal(rank) and not isSecretVal(most) and num(most, 0) > 0 then
      return num(rank, 0), num(most, 0), cleanStr(name)
    end
  end
  local S = type(C_SkillInfo) == "table" and C_SkillInfo or {}
  for i = 1, num(try(S.GetNumSkillLines), 0) do
    local l = try(S.GetSkillLineInfo, i)
    if type(l) == "table" and not l.isHeader then
      local rank, most, name = good(l.name, l.rank, l.maxRank, l.skillID or l.skillLineID)
      if rank then return rank, most, name end
    end
  end
  local slots = { try(GetProfessions) }
  for i = 1, 6 do
    if type(slots[i]) == "number" then
      local name, _, rank, most, _, _, id = try(GetProfessionInfo, slots[i])
      rank, most, name = good(name, rank, most, id)
      if rank then return rank, most, name end
    end
  end
  for i = 1, num(try(GetNumSkillLines), 0) do
    local name, header, _, rank, _, _, most = try(GetSkillLineInfo, i)
    if not header then
      rank, most, name = good(name, rank, most)
      if rank then return rank, most, name end
    end
  end
  return nil
end

-- The names a profession's skill goes by: its spell's here, and Mining for Smelting.
local function skillNames(name)
  local want = { [name] = true }
  for _, p in ipairs(PROF_TABS) do
    if p.name == name or spellNameOf(p.spell) == name then
      local s = p.skill or p
      want[s.name], want[spellNameOf(s.spell) or s.name] = true, true
    end
  end
  return want
end

local function othersProfession()
  local T = type(C_TradeSkillUI) == "table" and C_TradeSkillUI or {}
  return try(T.IsTradeSkillLinked) == true or try(T.IsTradeSkillGuild) == true or try(T.IsNPCCrafting) == true
    or try(IsTradeSkillLinked) == true
end

-- The open profession's skill right now. The game's answers catch up with a skill-up one by one (GetBaseProfessionInfo
-- can be the last), so: the highest of them, and that one's most. name, skill, most: what the window has read. Another
-- player's profession (a link) is as read.
function BS.liveSkill(name, skill, most)
  skill, most = num(skill, 0), num(most, 0)
  if cleanStr(name) == "" or othersProfession() then return skill, most end
  local want = skillNames(name)
  local function take(rank, cap)
    if isSecretVal(rank) or isSecretVal(cap) then return end
    rank, cap = num(rank, 0), num(cap, 0)
    if cap > 0 and (rank > skill or (rank == skill and cap > most)) then skill, most = rank, cap end
  end
  if type(C_TradeSkillUI) == "table" then
    for _, fn in ipairs({ "GetBaseProfessionInfo", "GetChildProfessionInfo" }) do
      local info = try(C_TradeSkillUI[fn])
      if type(info) == "table" and not isSecretVal(info)
        and (want[cleanStr(info.professionName)] or want[cleanStr(info.parentProfessionName)]) then
        take(info.skillLevel, info.maxSkillLevel)
      end
    end
  end
  local line, rank, cap = try(GetTradeSkillLine)
  if want[cleanStr(line)] then take(rank, cap) end
  take(profRank(want))
  return skill, most
end

-- What a secure button over btn (BS.attachSecureOverlay) does with a click: kind "macro" or "spell" and its text; nil,
-- nothing. Written only when it changes, and out of a fight.
function BS.aimSecure(btn, kind, body)
  if secInLockdown() or (btn.aimKind == kind and btn.aimBody == body) then return end
  btn.aimKind, btn.aimBody = kind, body
  btn:SetAttribute("type", kind)
  btn:SetAttribute("macrotext", kind == "macro" and body or nil)
  btn:SetAttribute("spell", kind == "spell" and body or nil)
end

-- What opens a profession (key, its spell's name here): its town macro, or its spell alone.
function BS.profClick(key, spellName)
  local ok, macro = false, nil
  if type(ns.ff.profTownMacro) == "function" then ok, macro = pcall(ns.ff.profTownMacro, key, spellName) end
  if ok and type(macro) == "string" and macro ~= "" then return "macro", macro end
  return "spell", spellName
end

-- What a click on a tab does: nothing for the window's own, and the overview's casts nothing (makeProfTab).
local function aimProfTab(tab)
  if tab.prof == OVERVIEW_TAB then return end
  if tab.active then
    BS.aimSecure(tab)
  else
    BS.aimSecure(tab, BS.profClick(tab.prof.key, tab.spellName))
  end
end

-- For the overview page (ProfThemes.lua). A spell of the character's, as knownProf: { name, spell, class } or nil.
BS.knownSpell = knownProf
function BS.profTabSpec(key)
  for _, p in ipairs(PROF_TABS) do if p.key == key then return p end end
end
-- A skill by its names (English, and the client's by a spell's number) and the game's own number for it: its rank, the
-- most it can be, and its name here; nil when the character hasn't it.
function BS.skillRank(name, spell, line, snap)
  local want = skillNames(name)
  local here = spellNameOf(spell)
  if here then want[here] = true end
  return profRank(want, line, snap)
end

-- The window's own tab lit and a little into the frame; the others quiet, and grey in a fight.
local function paintProfTab(tab, fight)
  local on = tab.active
  local acc = on and BS.slateAccent(tab.prof and tab.prof.key) or nil
  local onStyle = acc and { fill = BS.SLATE.tabActBg, edge = { acc[1], acc[2], acc[3], 1.0 } } or TAB_ON
  BS.setButtonStyle(tab, on and onStyle or TAB_OFF, true)
  if on then
    local ac = acc or { 0.824, 0.690, 0.376 }
    paintSolid(tab.rim, ac[1], ac[2], ac[3], 1)
    tab.shine:SetVertexColor(ac[1], ac[2], ac[3])
    tab.shine:SetAlpha(0.28)
    tab.shine:Show()
  else
    paintSolid(tab.rim, 0.055, 0.067, 0.090, 1)
    tab.shine:Hide()
  end
  local off = fight and not on
  local k = on and 1 or (off and 0.50 or 0.84)
  try(tab.icon.SetDesaturated, tab.icon, off and true or false)
  tab.icon:SetVertexColor(k, k, k)
end

local function paintProfTabs(strip, fight)
  for _, tab in pairs(strip.tabs) do paintProfTab(tab, fight) end
end

function BS.isPlayerDead()
  local d = try(UnitIsDeadOrGhost, "player")
  return not isSecretVal(d) and d == true
end

function BS.hasProfWindow(key)
  local k = key and string.lower(tostring(key)) or nil
  if not k then return false end
  if k == "cooking" then return type(ns.cookingUI) == "table" and type(ns.cookingUI.open) == "function" end
  if k == "firstaid" then return type(ns.firstAidUI) == "table" and type(ns.firstAidUI.open) == "function" end
  return type(ns.profStudio) == "table" and type(ns.profStudio.open) == "function"
    and type(ns.profThemes) == "table" and ns.profThemes[k] ~= nil
end

-- Opens one of our custom profession windows directly in read-only browse/preview mode (no /cast, so swapping
-- panels while dead works cleanly without triggering WoW's "You are dead" spell error).
function BS.openProfBrowse(key, fromFrame)
  local k = key and string.lower(tostring(key)) or nil
  if not (k and BS.hasProfWindow(k)) or secInLockdown() then return false end
  if fromFrame and BS.saveProfPos then BS.saveProfPos(fromFrame) end
  if k == "cooking" then
    local ok, res = pcall(ns.cookingUI.open)
    return ok and res ~= false
  elseif k == "firstaid" then
    local ok, res = pcall(ns.firstAidUI.open)
    return ok and res ~= false
  else
    local ok, res = pcall(ns.profStudio.open, k)
    return ok and res ~= false
  end
end

-- ----------------------------------- Per-Character Profession Recipe Cache --
-- Compact, serialization-safe snapshot of known recipes saved on live scans so
-- profession panels can browse all recipes + live bag counts while dead (or offline),
-- with zero-setup fallback to FantasyForceDB.characters[me].recipes for existing characters.
local function isViewingOtherTradeskill()
  if type(C_TradeSkillUI) == "table" then
    local a = try(C_TradeSkillUI.IsTradeSkillLinked)
    if not isSecretVal(a) and a then return true end
    local b = try(C_TradeSkillUI.IsTradeSkillGuild)
    if not isSecretVal(b) and b then return true end
    local c = try(C_TradeSkillUI.IsNPCCrafting)
    if not isSecretVal(c) and c then return true end
  end
  if type(IsTradeSkillLinked) == "function" then
    local d = try(IsTradeSkillLinked)
    if not isSecretVal(d) and d then return true end
  end
  return false
end

local function cacheStr(v)
  local s = cleanStr(v)
  return s ~= "" and s or nil
end

local function cacheNum(v)
  if isSecretVal(v) or type(v) ~= "number" then return nil end
  return v
end

local function cacheIcon(v)
  if isSecretVal(v) then return nil end
  if type(v) == "number" and v > 0 then return v end
  if type(v) == "string" and v ~= "" then return v end
  return nil
end

local function spellIconSafe(idOrName)
  if idOrName == nil then return nil end
  if type(C_Spell) == "table" and type(C_Spell.GetSpellTexture) == "function" then
    local ic = try(C_Spell.GetSpellTexture, idOrName)
    if not isPlaceholderIcon(ic) then return ic end
  end
  if type(GetSpellTexture) == "function" then
    local ic = try(GetSpellTexture, idOrName)
    if not isPlaceholderIcon(ic) then return ic end
  end
  return nil
end

-- ----------------------------------- Shared Single-Pass Open Profession Snapshot --
-- FantasyForce.lua (DB recording), RpTradeAd.lua (Trade Ad BoP/CD stamping), and
-- ProfStudio/CookingUI/FirstAidUI (UI list) all react to the same TRADE_SKILL_SHOW / CRAFT_SHOW
-- burst. Reading the live WoW profession API once into a short-lived snapshot (valid for the open
-- burst, invalidated on close/NEW_RECIPE_LEARNED or any fingerprint/count/skill mismatch) cuts
-- 3x-10x duplicate scans down to 1x, with 0 tools/tooltip queries during bulk scan.
local function parseSnapItemId(link)
  local s = cleanStr(link)
  if s == "" then return nil end
  return tonumber(s:match("item:(%d+)"))
end

local function parseSnapSpellId(link)
  local s = cleanStr(link)
  if s == "" then return nil end
  return tonumber(s:match("enchant:(%d+)")) or tonumber(s:match("spell:(%d+)"))
end

function BS.rawProfCount(api)
  if api == "craft" then
    return type(GetNumCrafts) == "function" and floor(num(try(GetNumCrafts), 0)) or 0, nil
  elseif api == "modern" then
    if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function" then
      local ids = try(C_TradeSkillUI.GetAllRecipeIDs)
      if type(ids) == "table" and not isSecretVal(ids) then
        return #ids, ids
      end
    end
    return 0, nil
  else
    return type(GetNumTradeSkills) == "function" and floor(num(try(GetNumTradeSkills), 0)) or 0, nil
  end
end

function BS.profFingerprint(api, prof, rawCount, ids)
  rawCount = floor(num(rawCount, 0))
  if rawCount <= 0 then return "" end
  if api == "modern" then
    if type(ids) ~= "table" then
      rawCount, ids = BS.rawProfCount("modern")
    end
    if type(ids) ~= "table" or #ids == 0 then return "" end
    local n = #ids
    local mid = floor((n + 1) / 2)
    return tostring(prof or "") .. "|m|" .. tostring(n) .. "|" .. tostring(ids[1] or "") .. ":" .. tostring(ids[mid] or "") .. ":" .. tostring(ids[n] or "")
  end
  local nowT = num(try(GetTime), 0)
  local c = BS._profFpCache
  if c and c.api == api and c.prof == prof and c.rawCount == rawCount and (nowT - c.at) <= 0.05 then
    return c.fp
  end
  local fp = ""
  if api == "craft" then
    if type(GetCraftInfo) ~= "function" then return "" end
    local mid = floor((rawCount + 1) / 2)
    local function tag(idx)
      local nm, _, st = try(GetCraftInfo, idx)
      return cleanStr(nm) .. "/" .. cleanStr(st), cleanStr(st)
    end
    local p1, st1 = tag(1)
    local p2 = (mid ~= 1 and mid ~= rawCount) and (tag(mid)) or ""
    local p3 = (rawCount ~= 1) and (tag(rawCount)) or ""
    local rIdx = ((st1 == "header" or st1 == "subheader") and rawCount >= 2) and 2 or 1
    local rl1 = type(GetCraftReagentItemLink) == "function" and cleanStr(try(GetCraftReagentItemLink, rIdx, 1)) or ""
    fp = tostring(prof or "") .. "|c|" .. tostring(rawCount) .. "|" .. p1 .. ":" .. p2 .. ":" .. p3 .. "|" .. rl1
  else
    if type(GetTradeSkillInfo) ~= "function" then return "" end
    local mid = floor((rawCount + 1) / 2)
    local function tag(idx)
      local nm, st = try(GetTradeSkillInfo, idx)
      return cleanStr(nm) .. "/" .. cleanStr(st), cleanStr(st)
    end
    local p1, st1 = tag(1)
    local p2 = (mid ~= 1 and mid ~= rawCount) and (tag(mid)) or ""
    local p3 = (rawCount ~= 1) and (tag(rawCount)) or ""
    local rIdx = ((st1 == "header" or st1 == "subheader") and rawCount >= 2) and 2 or 1
    local rl1 = type(GetTradeSkillReagentItemLink) == "function" and cleanStr(try(GetTradeSkillReagentItemLink, rIdx, 1)) or ""
    fp = tostring(prof or "") .. "|t|" .. tostring(rawCount) .. "|" .. p1 .. ":" .. p2 .. ":" .. p3 .. "|" .. rl1
  end
  BS._profFpCache = { api = api, prof = prof, rawCount = rawCount, at = nowT, fp = fp }
  return fp
end

function BS.invalidateOpenProfSnapshot()
  BS._openScanSnap = nil
  BS._profFpCache = nil
end

local function readOpenProfHeader(preferCraft, isCraftOnly)
  local function readCraft()
    if type(GetCraftDisplaySkillLine) == "function" then
      local ln, ls, lm = try(GetCraftDisplaySkillLine)
      local pn = cleanStr(ln)
      if pn ~= "" then return pn, num(ls, 0), num(lm, 0), "craft" end
    end
    if type(GetCraftName) == "function" then
      local pn = cleanStr(try(GetCraftName))
      if pn ~= "" then return pn, 0, 0, "craft" end
    end
    return nil
  end
  local function readTrade()
    local isModern = (type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function")
    if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetBaseProfessionInfo) == "function" then
      local info = try(C_TradeSkillUI.GetBaseProfessionInfo)
      if type(info) == "table" and not isSecretVal(info) then
        local pn = cleanStr(info.professionName)
        if pn == "" then pn = cleanStr(info.parentProfessionName) end
        if pn ~= "" then
          return pn, num(info.skillLevel, 0), num(info.maxSkillLevel, 0), isModern and "modern" or "classic"
        end
      end
    end
    if type(GetTradeSkillLine) == "function" then
      local ln, ls, lm = try(GetTradeSkillLine)
      local pn = cleanStr(ln)
      if pn ~= "" and pn ~= "UNKNOWN" then
        return pn, num(ls, 0), num(lm, 0), isModern and "modern" or "classic"
      end
    end
    if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetChildProfessionInfo) == "function" then
      local info = try(C_TradeSkillUI.GetChildProfessionInfo)
      if type(info) == "table" and not isSecretVal(info) then
        local pn = cleanStr(info.professionName)
        if pn == "" then pn = cleanStr(info.parentProfessionName) end
        if pn ~= "" then
          return pn, num(info.skillLevel, 0), num(info.maxSkillLevel, 0), isModern and "modern" or "classic"
        end
      end
    end
    return nil
  end
  if isCraftOnly then
    return readCraft()
  elseif preferCraft then
    local n, s, m, a = readCraft()
    if n then return n, s, m, a end
    return readTrade()
  else
    local n, s, m, a = readTrade()
    if n then return n, s, m, a end
    return readCraft()
  end
end

function BS.readOpenProfSnapshot(opts)
  opts = type(opts) == "table" and opts or {}
  local prof, skill, maxSkill, api = readOpenProfHeader(opts.preferCraft == true or opts.isCraft == true, opts.isCraft == true)
  if opts.api then api = opts.api end
  if not api then
    if opts.isCraft then api = "craft"
    elseif type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function" then api = "modern"
    elseif type(GetNumTradeSkills) == "function" then api = "classic"
    elseif type(GetNumCrafts) == "function" then api = "craft"
    else return nil end
  end
  prof = cleanStr(opts.prof or prof)
  skill = num(skill, 0)
  maxSkill = num(maxSkill, 0)
  local rawCount, ids = BS.rawProfCount(api)
  local isOther = isViewingOtherTradeskill()
  local nowT = num(try(GetTime), 0)
  local fp = BS.profFingerprint(api, prof, rawCount, ids)
  local prev = BS._openScanSnap
  if not opts.force and not isOther and prev
    and prev.api == api and prev.prof == prof and prev.rawCount == rawCount and prev.fp == fp
    and prev.skill == skill and prev.maxSkill == maxSkill
    and rawCount > 0 and (nowT - prev.at) <= 0.05 then
    return prev
  end

  local entries = {}
  if api == "craft" then
    if type(GetCraftInfo) ~= "function" then return nil end
    local hasIcon = type(GetCraftIcon) == "function"
    local hasItemLink = type(GetCraftItemLink) == "function"
    local hasRecipeLink = type(GetCraftRecipeLink) == "function"
    local hasNumReg = type(GetCraftNumReagents) == "function"
    local hasRegInfo = type(GetCraftReagentInfo) == "function"
    local hasRegLink = type(GetCraftReagentItemLink) == "function"
    local curHeader = ""
    for i = 1, rawCount do
      local name, _, skillType, numAvail = try(GetCraftInfo, i)
      name = cleanStr(name)
      skillType = cleanStr(skillType)
      if skillType == "header" or skillType == "subheader" then
        curHeader = name
      elseif name ~= "" then
        local itemLink = hasItemLink and cleanStr(try(GetCraftItemLink, i)) or ""
        local recipeLink = hasRecipeLink and cleanStr(try(GetCraftRecipeLink, i)) or ""
        local rLinkEff = recipeLink ~= "" and recipeLink or itemLink
        local icon = hasIcon and try(GetCraftIcon, i) or nil
        if isSecretVal(icon) then icon = nil end
        local regs = {}
        local nReg = hasNumReg and floor(num(try(GetCraftNumReagents, i), 0)) or 0
        for j = 1, nReg do
          local rName, rTex, rCount, rHave
          if hasRegInfo then rName, rTex, rCount, rHave = try(GetCraftReagentInfo, i, j) end
          local rLink = hasRegLink and cleanStr(try(GetCraftReagentItemLink, i, j)) or ""
          regs[#regs + 1] = {
            index = j,
            id = parseSnapItemId(rLink),
            name = cleanStr(rName),
            icon = (not isSecretVal(rTex)) and rTex or nil,
            count = max(1, floor(num(rCount, 1))),
            have = max(0, floor(num(rHave, 0))),
            link = rLink,
          }
        end
        entries[#entries + 1] = {
          api = "craft",
          index = i,
          header = curHeader,
          name = name,
          skillType = skillType,
          numAvailable = isSecretVal(numAvail) and nil or tonumber(numAvail),
          icon = icon,
          itemLink = itemLink,
          recipeLink = rLinkEff,
          itemID = parseSnapItemId(itemLink),
          recipeID = parseSnapSpellId(rLinkEff) or parseSnapSpellId(itemLink),
          reagents = regs,
        }
      end
    end
  elseif api == "modern" then
    if type(ids) ~= "table" then return nil end
    local hasInfo = type(C_TradeSkillUI.GetRecipeInfo) == "function"
    local hasSchem = type(C_TradeSkillUI.GetRecipeSchematic) == "function"
    local hasItemLink = type(C_TradeSkillUI.GetRecipeItemLink) == "function"
    local cats = {}
    for idx, rid in ipairs(ids) do
      local info = hasInfo and try(C_TradeSkillUI.GetRecipeInfo, rid) or nil
      if type(info) == "table" and not isSecretVal(info) and info.learned ~= false then
        local name = cleanStr(info.name)
        if name ~= "" then
          local hdr, hdrPath = BS.recipeCategory(info.categoryID, cats)
          local schem = hasSchem and try(C_TradeSkillUI.GetRecipeSchematic, rid, false) or nil
          if isSecretVal(schem) or type(schem) ~= "table" then schem = nil end
          local itemLink = cleanStr(info.hyperlink)
          if itemLink == "" and hasItemLink then
            itemLink = cleanStr(try(C_TradeSkillUI.GetRecipeItemLink, rid))
          end
          local rawItem = (schem and not isSecretVal(schem.outputItemID) and schem.outputItemID)
            or (not isSecretVal(info.outputItemID) and info.outputItemID)
            or (not isSecretVal(info.itemID) and info.itemID)
            or nil
          local itemID = tonumber(rawItem) or parseSnapItemId(itemLink)
          if itemID and itemID <= 0 then itemID = nil end
          local regs = {}
          if schem and not isSecretVal(schem.reagentSlotSchematics) and type(schem.reagentSlotSchematics) == "table" then
            for _, slot in ipairs(schem.reagentSlotSchematics) do
              if type(slot) == "table" and not isSecretVal(slot)
                and not isSecretVal(slot.reagents) and type(slot.reagents) == "table"
                and type(slot.reagents[1]) == "table" and not isSecretVal(slot.reagents[1]) then
                local rgId = tonumber(not isSecretVal(slot.reagents[1].itemID) and slot.reagents[1].itemID or nil)
                if rgId and rgId > 0 then
                  local reqFlag = isSecretVal(slot.required) or (slot.required ~= false)
                  local rType = (not isSecretVal(slot.reagentType)) and slot.reagentType or nil
                  regs[#regs + 1] = {
                    index = #regs + 1,
                    id = rgId,
                    count = max(1, floor(num(slot.quantityRequired, 1))),
                    required = reqFlag,
                    reagentType = rType,
                  }
                end
              end
            end
          end
          local icon = (not isSecretVal(info.icon) and info.icon and info.icon ~= "") and info.icon
            or (schem and not isSecretVal(schem.icon) and schem.icon and schem.icon ~= "" and schem.icon) or nil
          local schemType = (schem and not isSecretVal(schem.recipeType)) and tonumber(schem.recipeType) or nil
          local infoType = (not isSecretVal(info.recipeType)) and tonumber(info.recipeType) or nil
          local isBop = ((not isSecretVal(info.bop) and info.bop == true)
            or (schem and not isSecretVal(schem.bop) and schem.bop == true)) and true or nil
          entries[#entries + 1] = {
            api = "modern",
            index = idx,
            header = hdr,
            headerPath = hdrPath,
            recipeID = (not isSecretVal(rid)) and rid or nil,
            name = name,
            learned = (not isSecretVal(info.learned)) and info.learned or nil,
            difficulty = cleanStr(info.difficulty),
            relativeDifficulty = (not isSecretVal(info.relativeDifficulty)) and tonumber(info.relativeDifficulty) or nil,
            numAvailable = isSecretVal(info.numAvailable) and nil or tonumber(info.numAvailable),
            icon = icon,
            itemID = itemID,
            itemLink = itemLink,
            recipeLink = cleanStr(info.hyperlink),
            description = cleanStr(info.description),
            recipeType = schemType or infoType,
            isEnchantingRecipe = (not isSecretVal(info.isEnchantingRecipe) and info.isEnchantingRecipe == true) or false,
            alternateVerb = cleanStr(info.alternateVerb),
            bop = isBop,
            reagents = regs,
          }
        end
      end
    end
  else
    if type(GetTradeSkillInfo) ~= "function" then return nil end
    local hasIcon = type(GetTradeSkillIcon) == "function"
    local hasItemLink = type(GetTradeSkillItemLink) == "function"
    local hasRecipeLink = type(GetTradeSkillRecipeLink) == "function"
    local hasNumReg = type(GetTradeSkillNumReagents) == "function"
    local hasRegInfo = type(GetTradeSkillReagentInfo) == "function"
    local hasRegLink = type(GetTradeSkillReagentItemLink) == "function"
    local curHeader = ""
    for i = 1, rawCount do
      local name, skillType, numAvail, _, altVerb = try(GetTradeSkillInfo, i)
      name = cleanStr(name)
      skillType = cleanStr(skillType)
      if skillType == "header" or skillType == "subheader" then
        curHeader = name
      elseif name ~= "" then
        local itemLink = hasItemLink and cleanStr(try(GetTradeSkillItemLink, i)) or ""
        local recipeLink = hasRecipeLink and cleanStr(try(GetTradeSkillRecipeLink, i)) or ""
        local icon = hasIcon and try(GetTradeSkillIcon, i) or nil
        if isSecretVal(icon) then icon = nil end
        local regs = {}
        local nReg = hasNumReg and floor(num(try(GetTradeSkillNumReagents, i), 0)) or 0
        for j = 1, nReg do
          local rName, rTex, rCount, rHave
          if hasRegInfo then rName, rTex, rCount, rHave = try(GetTradeSkillReagentInfo, i, j) end
          local rLink = hasRegLink and cleanStr(try(GetTradeSkillReagentItemLink, i, j)) or ""
          regs[#regs + 1] = {
            index = j,
            id = parseSnapItemId(rLink),
            name = cleanStr(rName),
            icon = (not isSecretVal(rTex)) and rTex or nil,
            count = max(1, floor(num(rCount, 1))),
            have = max(0, floor(num(rHave, 0))),
            link = rLink,
          }
        end
        entries[#entries + 1] = {
          api = "classic",
          index = i,
          header = curHeader,
          name = name,
          skillType = skillType,
          numAvailable = isSecretVal(numAvail) and nil or tonumber(numAvail),
          alternateVerb = cleanStr(altVerb),
          icon = icon,
          itemLink = itemLink,
          recipeLink = recipeLink,
          itemID = parseSnapItemId(itemLink),
          recipeID = parseSnapSpellId(recipeLink),
          reagents = regs,
        }
      end
    end
  end

  local snap = {
    api = api,
    prof = prof,
    skill = skill,
    maxSkill = maxSkill,
    rawCount = rawCount,
    fp = fp,
    at = nowT,
    isOther = isOther,
    entries = entries,
  }
  if not isOther and rawCount > 0 then
    BS._openScanSnap = snap
  end
  return snap
end

BS._savedProfCacheSig = BS._savedProfCacheSig or {}

function BS.saveProfCache(profKey, recipes, skill, maxSkill)
  local k = type(profKey) == "string" and profKey:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
  if k == "" or type(recipes) ~= "table" or #recipes == 0 then return false end
  if isViewingOtherTradeskill() then return false end
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if type(FantasyForceCharDB.profRecipeCache) ~= "table" then FantasyForceCharDB.profRecipeCache = {} end
  local skN = max(0, floor(num(skill, 0)))
  local mskN = max(0, floor(num(maxSkill, 0)))
  local nRec = #recipes
  local firstNm = type(recipes[1]) == "table" and cleanStr(recipes[1].name) or ""
  local lastNm = type(recipes[nRec]) == "table" and cleanStr(recipes[nRec].name) or ""
  local sig = tostring(nRec) .. ":" .. tostring(skN) .. ":" .. tostring(mskN) .. ":" .. firstNm .. ":" .. lastNm
  local existing = FantasyForceCharDB.profRecipeCache[k]
  if type(existing) == "table" and type(existing.recipes) == "table" and #existing.recipes == nRec
    and existing.skill == skN and existing.maxSkill == mskN
    and BS._savedProfCacheSig[k] == sig then
    return true
  end
  local out = {}
  for _, r in ipairs(recipes) do
    if type(r) == "table" then
      local name = cacheStr(r.name)
      if name then
        local hp
        if type(r.headerPath) == "table" and not isSecretVal(r.headerPath) and #r.headerPath > 0 then
          hp = {}
          for i, v in ipairs(r.headerPath) do
            if not isSecretVal(v) and (type(v) == "number" or type(v) == "string") then
              hp[i] = v
            end
          end
          if #hp == 0 then hp = nil end
        end
        local tools
        if type(r.tools) == "table" and not isSecretVal(r.tools) then
          local tSum = cacheStr(r.tools.summary)
          local tList = {}
          if type(r.tools.list) == "table" then
            for _, t in ipairs(r.tools.list) do
              local tn = type(t) == "table" and cacheStr(t.name) or cacheStr(t)
              if tn then tList[#tList + 1] = { name = tn } end
            end
          end
          if #tList > 0 or tSum then
            tools = { summary = tSum or "", list = tList }
          end
        end
        local regs = {}
        if type(r.reagents) == "table" then
          for _, rg in ipairs(r.reagents) do
            if type(rg) == "table" then
              local rid = cacheNum(tonumber(rg.id))
              local rname = cacheStr(rg.name)
              if rid or rname then
                regs[#regs + 1] = {
                  id = rid,
                  name = rname,
                  icon = cacheIcon(rg.icon),
                  count = max(1, floor(num(rg.count or rg.need, 1))),
                  link = cacheStr(rg.link),
                }
              end
            end
          end
        end
        local isEnch = (r.isEnchant == true or r.isEnchantingRecipe == true or r.hasEnchantTarget == true) or nil
        local isBoP = (r.isBoP == true or r._isBoP == true) or nil
        out[#out + 1] = {
          name = name,
          icon = cacheIcon(r.icon),
          skillType = cacheStr(r.skillType) or cacheStr(r.diff),
          diff = cacheStr(r.diff),
          isSkillUp = (r.isSkillUp == true) or nil,
          isCategory = (r.isCategory == true) or nil,
          catKey = cacheStr(r.catKey),
          category = cacheStr(r.category),
          subCategory = cacheStr(r.subCategory),
          header = cacheStr(r.header),
          headerPath = hp,
          catId = cacheNum(r.catId),
          recipeID = cacheNum(r.recipeID),
          itemID = cacheNum(r.itemID),
          itemLink = cacheStr(r.itemLink),
          link = cacheStr(r.link),
          recipeLink = cacheStr(r.recipeLink),
          summary = cacheStr(r.summary),
          buffNote = cacheStr(r.buffNote),
          isBuffFood = (r.isBuffFood == true) or nil,
          isBandage = (r.isBandage == true) or nil,
          numMade = cacheNum(r.numMade),
          minMade = cacheNum(r.minMade),
          maxMade = cacheNum(r.maxMade),
          alternateVerb = cacheStr(r.alternateVerb),
          isEnchant = isEnch,
          isOilOrStone = (r.isOilOrStone == true) or nil,
          isBoP = isBoP,
          quality = cacheNum(r.quality),
          tools = tools,
          reagents = regs,
        }
      end
    end
  end
  if #out == 0 then return false end
  local stamp = type(time) == "function" and num(try(time), 0) or 0
  if stamp <= 0 then stamp = num(try(GetTime), 0) end
  FantasyForceCharDB.profRecipeCache[k] = {
    recipes = out,
    skill = skN,
    maxSkill = mskN,
    updatedAt = stamp,
  }
  BS._savedProfCacheSig[k] = sig
  return true
end

local function findFallbackCharRecipes(profKey, profSpellName)
  if type(FantasyForceDB) ~= "table" or type(FantasyForceDB.characters) ~= "table" then return nil end
  local pName = cleanStr(try(UnitName, "player"))
  if pName == "" then return nil end
  local shortName = pName:match("^([^%-]+)") or pName
  local chars = FantasyForceDB.characters
  local rec = chars[pName] or chars[shortName]
  if type(rec) ~= "table" then
    local lowP, lowS = pName:lower(), shortName:lower()
    for cn, cr in pairs(chars) do
      if type(cn) == "string" and type(cr) == "table" then
        local lcn = cn:lower()
        if lcn == lowP or lcn == lowS then rec = cr; break end
      end
    end
  end
  if type(rec) ~= "table" or type(rec.recipes) ~= "table" then return nil end
  local spec = BS.profTabSpec and BS.profTabSpec(profKey) or nil
  local spellName = cacheStr(profSpellName) or (spec and cacheStr(spec.name)) or profKey
  local rawList = rec.recipes[spellName]
  if type(rawList) ~= "table" then
    local wantSpell = spellName:lower()
    local wantKey = profKey:lower()
    for pk, pl in pairs(rec.recipes) do
      if type(pk) == "string" and type(pl) == "table" then
        local lpk = pk:lower()
        if lpk == wantSpell or lpk == wantKey then rawList = pl; break end
      end
    end
  end
  if type(rawList) ~= "table" or #rawList == 0 then return nil end
  local sk, msk = 0, 0
  if type(rec.professions) == "table" then
    local wantSpell = spellName:lower()
    for _, p in ipairs(rec.professions) do
      if type(p) == "table" and cleanStr(p.name):lower() == wantSpell then
        sk = max(0, floor(num(p.skill, 0)))
        msk = max(0, floor(num(p.max, p.maxSkill or 0)))
        break
      end
    end
  end
  if msk <= 0 and BS.skillRank then
    local sr, sm = BS.skillRank(spellName)
    if sr and sm and sm > 0 then sk, msk = sr, sm end
  end
  return rawList, sk, msk
end

function BS.loadProfCache(profKey, profSpellName)
  local k = type(profKey) == "string" and profKey:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
  if k == "" then return nil end

  local entry = type(FantasyForceCharDB) == "table"
    and type(FantasyForceCharDB.profRecipeCache) == "table"
    and FantasyForceCharDB.profRecipeCache[k] or nil

  if type(entry) == "table" and type(entry.recipes) == "table" and #entry.recipes > 0 then
    local countCache = BS.buildBagCountCache(false) or {}
    local out = {}
    for idx, src in ipairs(entry.recipes) do
      if type(src) == "table" and cacheStr(src.name) then
        local hp
        if type(src.headerPath) == "table" and #src.headerPath > 0 then
          hp = {}
          for i, v in ipairs(src.headerPath) do hp[i] = v end
        end
        local tools
        if type(src.tools) == "table" then
          local tList = {}
          for _, t in ipairs(src.tools.list or {}) do
            local tn = type(t) == "table" and cacheStr(t.name) or cacheStr(t)
            if tn then tList[#tList + 1] = { name = tn, met = true } end
          end
          local tSum = cacheStr(src.tools.summary)
          if not tSum and #tList > 0 then
            local nms = {}
            for i, t in ipairs(tList) do nms[i] = t.name end
            tSum = table.concat(nms, ", ")
          end
          if #tList > 0 or tSum then
            tools = { list = tList, missing = {}, allMet = true, summary = tSum or "", missingSummary = "" }
          end
        end
        local regs = {}
        local best = nil
        for j, rg in ipairs(src.reagents or {}) do
          if type(rg) == "table" then
            local rid = cacheNum(tonumber(rg.id))
            local cnt = max(1, floor(num(rg.count or rg.need, 1)))
            local have = rid and BS.getBagCount(rid, countCache) or 0
            local rName = cacheStr(rg.name)
            local rIcon = cacheIcon(rg.icon)
            local rLink = cacheStr(rg.link)
            if rid and (not rName or isPlaceholderName(rName) or isPlaceholderIcon(rIcon) or not rLink) then
              local nm, ic, lk = BS.itemInfo(rid, rName or ("Reagent " .. tostring(j)), rIcon, rName, rIcon, rLink)
              if nm and nm ~= "" then rName = nm end
              if not isPlaceholderIcon(ic) then rIcon = ic end
              if lk and lk ~= "" then rLink = lk end
            end
            regs[#regs + 1] = {
              index = j,
              id = rid,
              name = rName or ("Reagent " .. tostring(j)),
              icon = rIcon or x.QUESTION_ICON,
              count = cnt,
              need = cnt,
              have = have,
              link = rLink or "",
            }
            local n = floor(have / cnt)
            best = best and min(best, n) or n
          end
        end
        local icon = cacheIcon(src.icon)
        local itemLink = cacheStr(src.itemLink) or ""
        local quality = cacheNum(src.quality)
        if src.itemID and (isPlaceholderIcon(icon) or itemLink == "") then
          local _, ic, lk, q = BS.itemInfo(src.itemID, src.name, icon, src.name, icon, itemLink)
          if isPlaceholderIcon(icon) and not isPlaceholderIcon(ic) then icon = ic end
          if itemLink == "" and lk and lk ~= "" then itemLink = lk end
          if not quality and q then quality = q end
        end
        if isPlaceholderIcon(icon) then
          icon = spellIconSafe(src.recipeID) or spellIconSafe(src.name) or icon
        end
        out[#out + 1] = {
          index = idx,
          name = src.name,
          icon = icon,
          skillType = cacheStr(src.skillType) or cacheStr(src.diff) or "trivial",
          diff = cacheStr(src.diff) or cacheStr(src.skillType) or "trivial",
          isSkillUp = src.isSkillUp == true or nil,
          isCategory = src.isCategory == true or nil,
          catKey = cacheStr(src.catKey),
          category = cacheStr(src.category),
          subCategory = cacheStr(src.subCategory),
          header = cacheStr(src.header) or "",
          headerPath = hp,
          catId = cacheNum(src.catId),
          recipeID = cacheNum(src.recipeID),
          itemID = cacheNum(src.itemID),
          itemLink = itemLink,
          link = cacheStr(src.link) or itemLink,
          recipeLink = cacheStr(src.recipeLink) or "",
          summary = cacheStr(src.summary),
          buffNote = cacheStr(src.buffNote),
          isBuffFood = src.isBuffFood == true or nil,
          isBandage = src.isBandage == true or nil,
          numMade = cacheNum(src.numMade),
          minMade = cacheNum(src.minMade),
          maxMade = cacheNum(src.maxMade),
          alternateVerb = cacheStr(src.alternateVerb) or "",
          isEnchant = src.isEnchant == true or nil,
          isEnchantingRecipe = src.isEnchant == true or nil,
          hasEnchantTarget = src.isEnchant == true or nil,
          isOilOrStone = src.isOilOrStone == true or nil,
          isBoP = src.isBoP == true or nil,
          quality = quality or 1,
          tools = tools,
          reagents = regs,
          numAvailable = (#regs > 0) and max(0, best or 0) or 0,
          _isCached = true,
        }
      end
    end
    if #out > 0 then
      return {
        recipes = out,
        skill = cacheNum(entry.skill) or 0,
        maxSkill = cacheNum(entry.maxSkill) or 0,
        fromFallback = false,
        countCache = countCache,
      }
    end
  end

  -- Zero-setup fallback: FantasyForceDB.characters[playerName].recipes[profSpellName]
  local rawList, sk, msk = findFallbackCharRecipes(k, profSpellName)
  if not rawList then return nil end
  local countCache = BS.buildBagCountCache(false) or {}
  local out = {}
  for idx, src in ipairs(rawList) do
    if type(src) == "table" then
      local name = cacheStr(src.name)
      if name then
        local rid = cacheNum(tonumber(src.id))
        local iid = cacheNum(tonumber(src.item))
        local icon, itemLink, quality = nil, "", 1
        if iid then
          local _, ic, lk, q = BS.itemInfo(iid, name, nil, name, nil, nil)
          if not isPlaceholderIcon(ic) then icon = ic end
          if lk and lk ~= "" then itemLink = lk end
          if q then quality = q end
        end
        if isPlaceholderIcon(icon) then
          icon = spellIconSafe(rid) or spellIconSafe(name)
        end
        local regs = {}
        local best = nil
        for j, rg in ipairs(type(src.reagents) == "table" and src.reagents or {}) do
          if type(rg) == "table" then
            local rgId = cacheNum(tonumber(rg.item or rg.id))
            local cnt = max(1, floor(num(rg.count, 1)))
            local have = rgId and BS.getBagCount(rgId, countCache) or 0
            local fbName = cacheStr(rg.name)
            local rName, rIcon, rLink = BS.itemInfo(rgId, fbName or ("Reagent " .. tostring(j)), nil, fbName, nil, nil)
            regs[#regs + 1] = {
              index = j,
              id = rgId,
              name = rName,
              icon = rIcon,
              count = cnt,
              need = cnt,
              have = have,
              link = rLink or "",
            }
            local n = floor(have / cnt)
            best = best and min(best, n) or n
          end
        end
        out[#out + 1] = {
          index = idx,
          name = name,
          icon = icon,
          skillType = "trivial",
          diff = "trivial",
          header = "",
          recipeID = rid,
          itemID = iid,
          itemLink = itemLink,
          link = itemLink,
          recipeLink = "",
          alternateVerb = "",
          quality = quality,
          reagents = regs,
          numAvailable = (#regs > 0) and max(0, best or 0) or 0,
          _isCached = true,
        }
      end
    end
  end
  if #out == 0 then return nil end
  return {
    recipes = out,
    skill = sk,
    maxSkill = msk,
    fromFallback = true,
    countCache = countCache,
  }
end

local function tipProfTab(tab)
  aimProfTab(tab) -- a set tagged since the window opened
  local tt = GameTooltip
  if not tt then return end
  local all = tab.prof == OVERVIEW_TAB
  local rank, most
  if not all then rank, most = profRank(skillNames(tab.spellName)) end
  try(tt.SetOwner, tt, tab, "ANCHOR_RIGHT")
  try(tt.SetText, tt, tab.spellName .. (rank and (" (" .. rank .. " / " .. most .. ")") or ""), 1.00, 0.82, 0.00)
  if tab.active then
    try(tt.AddLine, tt, all and "Current page" or "Current profession", 0.92, 0.88, 0.80)
  elseif secInLockdown() then
    try(tt.AddLine, tt, "Unavailable in combat", 1.00, 0.50, 0.44)
  elseif not all and BS.isPlayerDead() then
    if BS.hasProfWindow(tab.prof.key) then
      try(tt.AddLine, tt, "Click to preview (cannot craft while dead)", 0.92, 0.88, 0.80)
    else
      try(tt.AddLine, tt, "Unavailable while dead", 1.00, 0.50, 0.44)
    end
  else
    try(tt.AddLine, tt, all and "Click to see them all" or "Click to switch", 0.92, 0.88, 0.80)
  end
  try(tt.Show, tt)
end

local function makeProfTab(strip, p)
  local f = strip.frame
  local tab = x.newFrame("Button", nil, f)
  if not tab then return nil end
  tab:Hide()
  tab.prof = p
  tab:SetSize(BS.PROF_TAB_SIZE, BS.PROF_TAB_SIZE)
  try(tab.SetFrameLevel, tab, num(try(f.GetFrameLevel, f), 28) + 3)
  tab.shine = tab:CreateTexture(nil, "BACKGROUND", nil, -7)
  tab.shine:SetPoint("CENTER", tab, "CENTER", 0, 0)
  tab.shine:SetSize(BS.PROF_TAB_SIZE + 22, BS.PROF_TAB_SIZE + 22)
  tab.shine:SetTexture(BS.TEX_CLOSE_GLOW)
  try(tab.shine.SetBlendMode, tab.shine, "ADD")
  tab.shine:SetVertexColor(1.00, 0.76, 0.34)
  tab.shine:SetAlpha(0.55)
  tab.rim = tab:CreateTexture(nil, "ARTWORK", nil, 1)
  tab.rim:SetSize(PROF_TAB_ICON + 2, PROF_TAB_ICON + 2)
  tab.rim:SetPoint("CENTER", tab, "CENTER", 0, 0)
  tab.icon = tab:CreateTexture(nil, "ARTWORK", nil, 2)
  tab.icon:SetSize(PROF_TAB_ICON, PROF_TAB_ICON)
  tab.icon:SetPoint("CENTER", tab, "CENTER", 0, 0)
  tab.icon:SetTexture("Interface\\Icons\\" .. p.icon)
  tab.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  tab:SetScript("OnEnter", tipProfTab)
  tab:SetScript("OnLeave", function() x.hideTooltip() end)
  local skin = BS.skinButton(tab, { kind = "button", slate = true, fill = TAB_OFF.fill, edge = TAB_OFF.edge })
  skin.labels = { tab.rim, tab.icon } -- pressed in with the button
  if p == OVERVIEW_TAB then -- it casts nothing, so its click is its own
    tab:SetScript("OnClick", function()
      if tab.active then return end
      if secInLockdown() then
        if ns.print then ns.print("Profession tabs wait until combat ends.") end
      elseif type(ns.profOverview) == "table" then
        if BS.saveProfPos then BS.saveProfPos(f) end
        pcall(ns.profOverview.open, f)
      end
    end)
  end
  return tab
end

-- The secure button over a tab, once it's one to click.
local function armProfTab(strip, tab)
  if tab.armed then return end
  tab.armed = true
  BS.attachSecureOverlay(strip.frame, tab, "FantasyForceProfTab_" .. strip.id .. "_" .. tab.prof.key, {
    clicks = "LeftButtonUp",
    dragHandles = strip.dragHandles,
    shouldShow = function() return not tab.active and not BS.isPlayerDead() end,
    preClick = function()
      ns.ff._inSecureClick = true
      BS.releaseProfessions()
      BS.clearBlizzardWanted()
      if ns.profStudio and ns.profStudio.session then ns.profStudio.session.blizzardFallback = false end
      if ns.cookingUI then ns.cookingUI.blizzardFallback = false end
      if ns.firstAidUI then ns.firstAidUI.blizzardFallback = false end
      BS.noteProfSwap()
      if BS.saveProfPos then BS.saveProfPos(strip.frame) end
      strip.leftAt = num(try(GetTime), 0) -- before the click: the game can open the other one within it
    end,
    postClick = function() ns.ff._inSecureClick = false end,
    onCombatClick = function(_, button)
      if secInLockdown() then
        if not tab.active and ns.print then ns.print("Profession tabs wait until combat ends.") end
      elseif not tab.active and BS.isPlayerDead() and (button == nil or button == "LeftButton") then
        if not BS.openProfBrowse(tab.prof.key, strip.frame) and ns.print then
          ns.print("Cannot open " .. tostring(tab.spellName or tab.prof.name or "profession") .. " while dead.")
        end
      end
    end,
  })
end

local function refreshProfTabs(strip)
  if secInLockdown() then
    strip.dirty = true
    strip._lastTabSig = nil
    paintProfTabs(strip, true)
    return false
  end
  strip.dirty = false
  local have, sigParts = {}, { tostring(strip.active or ""), BS.isPlayerDead() and "D" or "A" }
  for _, p in ipairs(PROF_TABS) do
    local name = knownProf(p)
    if name then
      have[#have + 1] = { p = p, name = name }
      sigParts[#sigParts + 1] = p.key .. "=" .. name
    end
  end
  if #have > 0 then table.insert(have, 1, { p = OVERVIEW_TAB, name = OVERVIEW_TAB.name }) end
  local sig = table.concat(sigParts, "|")
  if strip._lastTabSig == sig then
    for _, tab in pairs(strip.tabs) do aimProfTab(tab) end
    if strip.frame then
      try(strip.frame.SetClampRectInsets, strip.frame, 0, #have > 0 and BS.PROF_TAB_SIZE - strip.offsetX or 0, 0, 0)
    end
    return true
  end
  strip._lastTabSig = sig
  local f, shown = strip.frame, {}
  for i, h in ipairs(have) do
    local tab = strip.tabs[h.p.key] or makeProfTab(strip, h.p)
    if tab then
      strip.tabs[h.p.key], shown[h.p.key] = tab, true
      tab.spellName, tab.active = h.name, h.p.key == strip.active
      tab:ClearAllPoints()
      tab:SetPoint("TOPLEFT", f, "TOPRIGHT", -(strip.offsetX + (tab.active and PROF_TAB_TUCK or 0)),
        strip.startY - (i - 1) * (BS.PROF_TAB_SIZE + BS.PROF_TAB_GAP))
      if not (tab.active or h.p == OVERVIEW_TAB) then armProfTab(strip, tab) end
      aimProfTab(tab)
      tab:Show()
    end
  end
  for key, tab in pairs(strip.tabs) do
    if not shown[key] then tab:Hide() end
  end
  paintProfTabs(strip, false)
  -- the tabs are kept on the screen with their window
  try(f.SetClampRectInsets, f, 0, #have > 0 and BS.PROF_TAB_SIZE - strip.offsetX or 0, 0, 0)
  if isFrameVisible(f) then
    BS.syncSecureOverlays(f)
  end
  return true
end

-- Shared screen position across every profession window (All Professions, ProfStudio x7, Cooking, First Aid):
-- pinned by the visible right wall + first tab top (rightWallX, tabTopY in UIParent space) so swapping tabs never
-- jumps the window or shifts the tab rail under the mouse regardless of differing window widths or padding.
local function profStripMetrics(frame)
  local strip = frame and frame._ffProfTabs
  return num(strip and strip.offsetX, 0), num(strip and strip.startY, BS.PROF_TABS_Y)
end

local function profFrameScale(frame)
  local s = num(try(frame.GetScale, frame), 1)
  return s > 0.01 and s or 1
end

local function profFrameWidth(frame)
  local fw = num(try(frame and frame.GetWidth, frame), 0)
  return fw > 0 and fw or 840
end

function BS.saveProfPos(frame)
  if not frame then return nil end
  local left, top = try(frame.GetLeft, frame), try(frame.GetTop, frame)
  if not (type(left) == "number" and type(top) == "number") then return nil end
  local s = profFrameScale(frame)
  local fw = profFrameWidth(frame)
  local ox, sy = profStripMetrics(frame)
  local rightWallX = (left + fw - ox) * s
  local tabTopY = (top + sy) * s
  local anchor = { rightWallX = rightWallX, tabTopY = tabTopY }
  BS._profPos = anchor
  if type(FantasyForceDB) ~= "table" then FantasyForceDB = {} end
  if type(FantasyForceDB.windows) ~= "table" then FantasyForceDB.windows = {} end
  FantasyForceDB.windows[BS.PROF_POS_KEY] = {
    point = "TOPLEFT", relPoint = "BOTTOMLEFT",
    x = left, y = top,
    rightWallX = rightWallX, tabTopY = tabTopY,
  }
  return anchor
end

local function readSavedProfPos()
  local dbWin = type(FantasyForceDB) == "table" and type(FantasyForceDB.windows) == "table"
    and FantasyForceDB.windows[BS.PROF_POS_KEY] or nil
  if type(dbWin) == "table" and type(dbWin.rightWallX) == "number" and type(dbWin.tabTopY) == "number" then
    return dbWin
  end
  if type(BS._profPos) == "table" and type(BS._profPos.rightWallX) == "number" and type(BS._profPos.tabTopY) == "number" then
    return BS._profPos
  end
  return nil
end

local function readLegacyProfPos(legacyKey)
  local wins = type(FantasyForceDB) == "table" and type(FantasyForceDB.windows) == "table" and FantasyForceDB.windows or nil
  if not wins then return nil end
  local shared = wins[BS.PROF_POS_KEY]
  if type(shared) == "table" and type(shared.point) == "string" then
    return shared
  end
  if type(legacyKey) == "string" and type(wins[legacyKey]) == "table" and type(wins[legacyKey].point) == "string" then
    return wins[legacyKey]
  end
  for _, k in ipairs(PROF_LEGACY_POS_KEYS) do
    local p = wins[k]
    if type(p) == "table" and type(p.point) == "string" then return p end
  end
  return nil
end

syncAllProfScales = function(scale, sourceFrame)
  if type(FantasyForceDB) == "table" then
    if type(FantasyForceDB.windowScales) ~= "table" then FantasyForceDB.windowScales = {} end
    FantasyForceDB.windowScales[BS.PROF_SCALE_KEY] = scale
  end
  for _, st in ipairs(profStrips) do
    local f = st.frame
    if f then
      f._ffTargetScale = scale
      if f._ffScaleKey and type(FantasyForceDB) == "table" and type(FantasyForceDB.windowScales) == "table" then
        FantasyForceDB.windowScales[f._ffScaleKey] = scale
      end
      if f ~= sourceFrame and not (f._ffOpenAnim and f._ffOpenAnim.active) then
        try(f.SetScale, f, scale)
      end
    end
  end
end

function BS.placeProfWindow(frame, fromFrame, legacyKey)
  if not frame then return false end
  if fromFrame and fromFrame ~= frame and isFrameVisible(fromFrame) then
    BS.saveProfPos(fromFrame)
  else
    for _, st in ipairs(profStrips) do
      if st.frame and st.frame ~= frame and isFrameVisible(st.frame) then
        BS.saveProfPos(st.frame)
        break
      end
    end
  end
  local wantScale = BS.getWindowScale(frame, frame._ffScaleKey)
  frame._ffTargetScale = wantScale
  if not (frame._ffOpenAnim and frame._ffOpenAnim.active) then
    try(frame.SetScale, frame, wantScale)
  end
  local pos = readSavedProfPos()
  if pos then
    local s = profFrameScale(frame)
    local fw = profFrameWidth(frame)
    local ox, sy = profStripMetrics(frame)
    pcall(frame.ClearAllPoints, frame)
    pcall(frame.SetPoint, frame, "TOPLEFT", UIParent, "BOTTOMLEFT", pos.rightWallX / s - fw + ox, pos.tabTopY / s - sy)
    BS.snapFrame(frame)
    if isFrameVisible(frame) and not secInLockdown() and BS.syncSecureOverlays then pcall(BS.syncSecureOverlays, frame) end
    return true
  end
  local leg = readLegacyProfPos(legacyKey)
  if leg then
    pcall(frame.ClearAllPoints, frame)
    pcall(frame.SetPoint, frame, leg.point, UIParent, leg.relPoint or leg.point, num(leg.x, 0), num(leg.y, 0))
    BS.snapFrame(frame)
    BS.saveProfPos(frame)
    if isFrameVisible(frame) and not secInLockdown() and BS.syncSecureOverlays then pcall(BS.syncSecureOverlays, frame) end
    return true
  end
  local uiW = num(try(UIParent and UIParent.GetWidth, UIParent), 0)
  local uiH = num(try(UIParent and UIParent.GetHeight, UIParent), 0)
  if uiW > 0 and uiH > 0 then
    local s = profFrameScale(frame)
    local fw = profFrameWidth(frame)
    local ox, sy = profStripMetrics(frame)
    local rightWallX = floor(uiW / 2 + 420 + 0.5)
    local tabTopY = floor(uiH / 2 + 296 + 0.5) + BS.PROF_TABS_Y
    pcall(frame.ClearAllPoints, frame)
    pcall(frame.SetPoint, frame, "TOPLEFT", UIParent, "BOTTOMLEFT", rightWallX / s - fw + ox, tabTopY / s - sy)
    BS.snapFrame(frame)
    BS.saveProfPos(frame)
    if isFrameVisible(frame) and not secInLockdown() and BS.syncSecureOverlays then pcall(BS.syncSecureOverlays, frame) end
    return true
  end
  pcall(frame.ClearAllPoints, frame)
  pcall(frame.SetPoint, frame, "CENTER", UIParent, "CENTER", 0, 0)
  BS.snapFrame(frame)
  return true
end

-- The tabs on frame, a window of ours for activeKey's profession. opts: offsetX, how far in from the frame's right the
-- painted wall ends; startY, the first tab's top (under each panel's right-side art flourish); dragHandles, what else
-- moves the window; close(), for when another profession opened from a tab and the window is still up.
function BS.attachProfTabs(frame, activeKey, opts)
  if not frame then return nil end
  opts = type(opts) == "table" and opts or {}
  local strip = frame._ffProfTabs
  local isNew = strip == nil
  if not strip then
    strip = { frame = frame, id = tostring(activeKey), tabs = {}, offsetX = num(opts.offsetX, 0), startY = num(opts.startY, BS.PROF_TABS_Y),
      dragHandles = opts.dragHandles, close = opts.close, hide = opts.hide, legacyPosKey = opts.legacyPosKey }
    function strip:Refresh() self._lastTabSig = nil; return refreshProfTabs(self) end
    frame._ffProfTabs = strip
    profStrips[#profStrips + 1] = strip
    pcall(frame.HookScript, frame, "OnShow", function() refreshProfTabs(strip) end)
  end
  strip.active = activeKey
  if isNew then BS.placeProfWindow(frame, nil, opts.legacyPosKey) end
  refreshProfTabs(strip)
  return strip
end

local profTabEvents = x.newFrame("Frame")
if profTabEvents then
  for _, ev in ipairs({ "SKILL_LINES_CHANGED", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "TRADE_SKILL_SHOW", "CRAFT_SHOW",
    "TRADE_SKILL_CLOSE", "CRAFT_CLOSE", "NEW_RECIPE_LEARNED", "EQUIPMENT_SETS_CHANGED", "PLAYER_TALENT_UPDATE" }) do
    pcall(profTabEvents.RegisterEvent, profTabEvents, ev)
  end
  profTabEvents:SetScript("OnEvent", function(_, event)
    if event == "TRADE_SKILL_CLOSE" or event == "CRAFT_CLOSE" or event == "NEW_RECIPE_LEARNED" then
      BS.invalidateOpenProfSnapshot()
      return
    end
    for _, strip in ipairs(profStrips) do
      if event == "TRADE_SKILL_SHOW" or event == "CRAFT_SHOW" then
        -- The one clicked has opened. A window only closes itself for its own kind of session (a trade skill's, or
        -- Enchanting's craft one), so one of the other kind, or opened with none, is closed here.
        local left = strip.leftAt
        strip.leftAt = nil
        if left and num(try(GetTime), 0) - left < 3 and type(strip.close) == "function" then
          after(0.1, function()
            if isFrameVisible(strip.frame) and not secInLockdown() then pcall(strip.close) end
          end)
        end
      elseif event == "EQUIPMENT_SETS_CHANGED" or event == "PLAYER_TALENT_UPDATE" then
        strip._lastTabSig = nil
        if isFrameVisible(strip.frame) then refreshProfTabs(strip) end
      elseif isFrameVisible(strip.frame) then -- (one that isn't is refreshed as it opens)
        if event == "PLAYER_REGEN_DISABLED" then
          paintProfTabs(strip, true)
        elseif event ~= "PLAYER_REGEN_ENABLED" or strip.dirty then
          refreshProfTabs(strip)
        else
          paintProfTabs(strip, false)
        end
      elseif event == "SKILL_LINES_CHANGED" or event == "SPELLS_CHANGED" or event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
        strip._lastTabSig = nil
      end
    end
  end)
end

-- ------------------------------------------------ Compact Trade Ad Icon Badge --
-- Shared 13x13 icon badge on recipe rows (ProfStudio, CookingUI, FirstAidUI) so Trade Ad marks
-- never collide vertically with the TOPRIGHT craftable count badge or steal row clicks.
BS.TRADE_AD_BADGE_SIZE = 13
BS.TRADE_AD_BADGE_ICON = "Interface\\Icons\\INV_Misc_Coin_01"
BS.TRADE_AD_BADGE_ACTIVE = { fill = { 0.24, 0.16, 0.05, 0.94 }, edge = { 0.96, 0.78, 0.30, 0.96 } }
BS.TRADE_AD_BADGE_MUTED  = { fill = { 0.11, 0.090, 0.070, 0.78 }, edge = { 0.58, 0.46, 0.28, 0.64 } }

function BS.styleTradeAdBadge(badge, activeStyle, inAdTab)
  if badge and badge._slateAd then
    local S = BS.SLATE
    local inTab = inAdTab and true or false
    if badge._lastAdTab == inTab then return badge:GetWidth() end
    badge._lastAdTab = inTab
    if badge.bg then paintSolid(badge.bg, S.adBg[1], S.adBg[2], S.adBg[3], S.adBg[4]) end
    local ec = inTab and { S.adText[1], S.adText[2], S.adText[3], 0.90 } or S.adEdge
    for _, e in ipairs(badge.edges or {}) do paintSolid(e, ec[1], ec[2], ec[3], ec[4]) end
    if badge.text then BS.setColorIf(badge.text, S.adText[1], S.adText[2], S.adText[3]) end
    badge:SetAlpha(inTab and 1.0 or 0.78)
    return badge:GetWidth()
  end
  if not badge then return 0 end
  local st = inAdTab and (activeStyle or BS.TRADE_AD_BADGE_ACTIVE) or BS.TRADE_AD_BADGE_MUTED
  local inTab = inAdTab and true or false
  if badge._lastAdSt == st and badge._lastAdTab == inTab then
    return BS.TRADE_AD_BADGE_SIZE
  end
  badge._lastAdSt, badge._lastAdTab = st, inTab
  if badge.bg and st.fill then
    paintSolid(badge.bg, st.fill[1], st.fill[2], st.fill[3], st.fill[4] or 1)
  end
  if st.edge then
    for _, e in ipairs(badge.edges or {}) do
      paintSolid(e, st.edge[1], st.edge[2], st.edge[3], st.edge[4] or 1)
    end
  end
  badge:SetAlpha(inAdTab and 1.0 or 0.68)
  return BS.TRADE_AD_BADGE_SIZE
end

function BS.makeTradeAdBadge(parent, size, opts)
  opts = type(opts) == "table" and opts or {}
  if opts.slate then
    local f = x.newFrame("Frame", nil, parent)
    if not f then return nil end
    f:SetSize(22, 14)
    if type(f.IsMouseEnabled) ~= "function" or try(f.IsMouseEnabled, f) ~= false then try(f.EnableMouse, f, false) end
    f._slateAd = true
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    f.bg = bg
    local top = f:CreateTexture(nil, "BORDER")
    top:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    top:SetHeight(1)
    local bot = f:CreateTexture(nil, "BORDER")
    bot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
    bot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    bot:SetHeight(1)
    local lft = f:CreateTexture(nil, "BORDER")
    lft:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    lft:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
    lft:SetWidth(1)
    local rgt = f:CreateTexture(nil, "BORDER")
    rgt:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    rgt:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    rgt:SetWidth(1)
    f.edges = { top, bot, lft, rgt }
    local txt = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    txt:SetPoint("CENTER", f, "CENTER", 0, 0)
    txt:SetText("AD")
    if BS.styleText then BS.styleText(txt, "badge", { size = 11 }) end
    f.text = txt
    f.label = txt
    BS.styleTradeAdBadge(f, nil, false)
    f:Hide()
    return f
  end
  local sz = size or BS.TRADE_AD_BADGE_SIZE
  local f = x.newFrame("Frame", nil, parent)
  if not f then return nil end
  f:SetSize(sz, sz)
  if type(f.IsMouseEnabled) ~= "function" or try(f.IsMouseEnabled, f) ~= false then try(f.EnableMouse, f, false) end
  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  f.bg = bg
  local top = f:CreateTexture(nil, "BORDER")
  top:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  top:SetHeight(1)
  local bot = f:CreateTexture(nil, "BORDER")
  bot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  bot:SetHeight(1)
  local lft = f:CreateTexture(nil, "BORDER")
  lft:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  lft:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
  lft:SetWidth(1)
  local rgt = f:CreateTexture(nil, "BORDER")
  rgt:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  rgt:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  rgt:SetWidth(1)
  f.edges = { top, bot, lft, rgt }
  local icon = f:CreateTexture(nil, "ARTWORK")
  icon:SetSize(sz - 2, sz - 2)
  icon:SetPoint("CENTER", f, "CENTER", 0, 0)
  icon:SetTexture(BS.TRADE_AD_BADGE_ICON)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  f.icon = icon
  BS.styleTradeAdBadge(f, nil, false)
  f:Hide()
  return f
end

-- ------------------------------------------------ K: remember last opened crafting menu --
-- Classic/Forever skillLineIDs used by C_TradeSkillUI.OpenTradeSkill when K re-opens the last panel.
BS.PROF_SKILL_LINES = {
  poisons        = 40,
  blacksmithing  = 164,
  leatherworking = 165,
  alchemy        = 171,
  cooking        = 185,
  smelting       = 186,
  tailoring      = 197,
  engineering    = 202,
  enchanting     = 333,
  firstaid       = 129,
}

local switchedOutKey, switchedOutAt
local profGen = 0

function BS.profGen()
  return profGen
end

function BS.bumpProfGen()
  profGen = profGen + 1
  return profGen
end

function BS.setLastProfPanel(key)
  switchedOutKey, switchedOutAt = nil, nil
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if key == nil or key == false then
    FantasyForceCharDB.lastProfPanel = nil
    return nil
  end
  local k = cleanStr(key)
  if k == "" then return nil end
  k = string.lower(k)
  FantasyForceCharDB.lastProfPanel = k
  if type(ns.profOverview) == "table" then ns.profOverview._blizzardBookOpen = false end
  return k
end

function BS.getLastProfPanel()
  if type(FantasyForceCharDB) ~= "table" then return nil end
  local k = cleanStr(FantasyForceCharDB.lastProfPanel)
  if k == "" then return nil end
  return string.lower(k)
end

function BS.activeProfPanel()
  if type(ns.profStudio) == "table" and type(ns.profStudio.activeKey) == "function" then
    local pk = ns.profStudio.activeKey()
    if pk then return pk end
  end
  if type(ns.cookingUI) == "table" and type(ns.cookingUI.isOpen) == "function" and ns.cookingUI.isOpen() then
    return "cooking"
  end
  if type(ns.firstAidUI) == "table" and type(ns.firstAidUI.isOpen) == "function" and ns.firstAidUI.isOpen() then
    return "firstaid"
  end
  if type(ns.fishingMode) == "table" then
    if type(ns.fishingMode.isOpen) == "function" then
      if ns.fishingMode.isOpen() then return "fishing" end
    elseif ns.fishingMode.frame and isFrameVisible(ns.fishingMode.frame) then
      return "fishing"
    end
  end
  if type(ns.profOverview) == "table" and type(ns.profOverview.isOpen) == "function" and ns.profOverview.isOpen() then
    return "overview"
  end
  return nil
end

-- The game's own profession book opens the last profession on K, and says so a moment later. For that moment the three
-- modules leave a profession that opens alone, and the overview (ProfThemes.lua) closes it. Any profession asked for
-- since ends it at once: a tab, a button of ours, a recipe another addon opens, a spell cast.
local heldAt, heldUntil, heldKeep

function BS.noteProfSwitchedOut(key)
  switchedOutKey = key
  switchedOutAt = num(try(GetTime), 0)
end

function BS.takeProfSwitchedOut()
  local k, at = switchedOutKey, switchedOutAt
  switchedOutKey, switchedOutAt = nil, nil
  if k and at then
    local dt = num(try(GetTime), 0) - at
    if dt >= 0 and dt <= 0.08 then return k end
  end
  return nil
end

function BS.holdProfessions(sec, keepKey)
  heldAt = num(try(GetTime), 0)
  heldUntil = heldAt + sec
  heldKeep = keepKey or nil
end

function BS.releaseProfessions()
  heldAt, heldUntil, heldKeep = nil, nil, nil
end

function BS.professionsHeldKeep()
  if not BS.professionsHeld() then return nil end
  return heldKeep
end

-- How long ago K was pressed, while it still holds; else nil.
function BS.professionsHeld()
  if not heldUntil then return nil end
  local t = num(try(GetTime), 0)
  if t >= heldUntil or t < heldAt then
    BS.releaseProfessions()
    return nil
  end
  return t - heldAt
end

-- Seamless profession window handoff: while switching via tabs or All Professions, keep the outgoing window
-- visible and Blizzard's panel faded across the 1-frame after(0) open, then hide the outgoing window on the
-- exact frame the incoming window shows (zero empty-world flash, zero Blizzard alpha=1 flash).
local swapUntil
function BS.noteProfSwap(sec)
  swapUntil = num(try(GetTime), 0) + num(sec, 1.5)
end
function BS.profSwapping()
  return swapUntil ~= nil and num(try(GetTime), 0) < swapUntil
end
function BS.closeOtherProfWindows(keepFrame)
  for _, st in ipairs(profStrips) do
    if st.frame and st.frame ~= keepFrame and isFrameVisible(st.frame) then
      if type(st.hide) == "function" then
        pcall(st.hide)
      else
        pcall(st.frame.Hide, st.frame)
      end
    end
  end
end

-- "Blizzard UI" on the overview: on a client whose book is its last profession, that one is wanted as the game draws it.
local plainUntil
function BS.wantBlizzard(sec) plainUntil = num(try(GetTime), 0) + sec end
function BS.clearBlizzardWanted() plainUntil = nil end
function BS.blizzardWanted() return plainUntil ~= nil and num(try(GetTime), 0) < plainUntil end

-- -------------------------------------------- a recipe asked for from outside our windows --
-- Another addon (OneForAll), a recipe link or the game's tracker opens a profession at a recipe. The game picks it in
-- its own window, which ours stands in for, so ours opened at its own first pick, and Craft made the wrong thing (the
-- Director, 23 Dec). Here what was asked for is kept until the window that has it draws, then it's picked there. Only
-- post-hooks (hooksecurefunc): nothing of the game's is written.
-- The game also picks a recipe itself each time its window opens or refreshes, through the same calls. That's no
-- request, or our own first pick would never stand: SelectRecipe and the older two count only from another addon.
local RECIPE_ASK_LIFE, RECIPE_ASK_ECHO = 10, 3
local ask, lastAsk -- { id, name, index, at }
local askListeners = {}

-- fn(): a recipe was just asked for; the open window draws, and takes it if it's one of its own.
function BS.onRecipeAsk(fn) askListeners[#askListeners + 1] = fn end

local function plain(v, kind)
  if isSecretVal(v) or type(v) ~= kind or v == "" then return nil end
  return v
end

function BS.askRecipe(id, name, index, echo)
  id, name, index = plain(id, "number"), plain(name, "string"), plain(index, "number")
  local t = num(try(GetTime), 0)
  if id and not name then name = spellNameOf(id) end
  if index and not name then
    local n, kind = try(GetTradeSkillInfo, index)
    if cleanStr(kind) == "header" or cleanStr(kind) == "subheader" then return false end
    name = plain(n, "string")
  end
  -- the game's answer to one we've had already: the player may have picked another since
  if echo and lastAsk and lastAsk.id == id and t >= lastAsk.at and t - lastAsk.at < RECIPE_ASK_ECHO then return false end
  ask = { id = id, name = name, index = index, at = t }
  lastAsk = ask
  BS.releaseProfessions()
  for _, fn in ipairs(askListeners) do pcall(fn) end
  return true
end

-- What the game's own window has picked: its recipe's number and name, or its place in the older list.
function BS.gameRecipe()
  local page = type(ProfessionsFrame) == "table" and ProfessionsFrame.CraftingPage
  local form = type(page) == "table" and page.SchematicForm
  if type(form) == "table" and type(form.GetRecipeInfo) == "function" then
    local info = try(form.GetRecipeInfo, form)
    if type(info) == "table" and not isSecretVal(info) then
      return plain(info.recipeID, "number"), plain(info.name, "string")
    end
  end
  local index = plain(try(GetTradeSkillSelectionIndex), "number")
  return nil, nil, index and index > 0 and index or nil
end

-- The one asked for, if list (a window's recipes) has it, once: by its number, its name, then its place in the game's
-- older list. An ask that came with none of them is for what the game's window has picked.
function BS.takeAskedRecipe(list)
  if not ask or #(list or {}) == 0 then return nil end
  local t = num(try(GetTime), 0)
  if t - ask.at > RECIPE_ASK_LIFE or t < ask.at then
    ask = nil
    return nil
  end
  local id, name, index = ask.id, ask.name, ask.index
  if not (id or name or index) then id, name, index = BS.gameRecipe() end
  local function find(is)
    for _, r in ipairs(list) do if is(r) then return r end end
  end
  local hit = (id and find(function(r) return r.recipeID == id end))
    or (name and find(function(r) return r.name == name end))
    or (index and find(function(r) return r.api ~= "modern" and r.index == index end)) or nil
  if hit then ask = nil end
  return hit
end

-- Whether another addon is behind the call being hooked: one of its files is on the stack. (Ours always is, and the
-- game's own are Blizzard_...) A client that can't say: no.
local function calledByAddon()
  local s = type(debugstack) == "function" and try(debugstack, 1, 40, 40)
  if type(s) ~= "string" or isSecretVal(s) then return false end
  for name in s:gmatch("[Aa]dd[Oo]ns[/\\]+([^/\\%]\"]+)") do
    if name ~= "FantasyForce" and not name:find("^Blizzard_") then return true end
  end
  return false
end

local askHooked = {}
local function hookOnce(what, tbl, key, fn)
  if askHooked[what] or type(hooksecurefunc) ~= "function" then return end
  if tbl then
    askHooked[what] = type(tbl[key]) == "function" and pcall(hooksecurefunc, tbl, key, fn) or nil
  else
    askHooked[what] = pcall(hooksecurefunc, key, fn) or nil
  end
end

local function askByInfo(info)
  if type(info) ~= "table" or isSecretVal(info) then return end
  if calledByAddon() then BS.askRecipe(info.recipeID, info.name) end
end
local function askByIndex(index)
  if calledByAddon() then BS.askRecipe(nil, nil, index) end
end

-- What of it the client has by now: its windows are loaded the first time they're used.
function BS.hookRecipeAsks()
  if type(C_TradeSkillUI) == "table" then
    hookOnce("OpenRecipe", C_TradeSkillUI, "OpenRecipe", function(id) BS.askRecipe(id) end)
  end
  local page = type(ProfessionsFrame) == "table" and ProfessionsFrame.CraftingPage
  if type(page) == "table" then
    hookOnce("SelectRecipe", page, "SelectRecipe", function(_, info) askByInfo(info) end)
  end
  if type(TradeSkillFrame_SetSelection) == "function" then
    hookOnce("SetSelection", nil, "TradeSkillFrame_SetSelection", askByIndex)
  end
  if type(SelectTradeSkill) == "function" then hookOnce("SelectTradeSkill", nil, "SelectTradeSkill", askByIndex) end
  -- its list says what was picked in it, too
  if not askHooked.registry and type(EventRegistry) == "table" and type(EventRegistry.RegisterCallback) == "function" then
    askHooked.registry = pcall(EventRegistry.RegisterCallback, EventRegistry, "ProfessionsRecipeListMixin.Event.OnRecipeSelected",
      function(_, info) askByInfo(info) end, askHooked)
  end
end

local askEvents = x.newFrame("Frame")
if askEvents then
  for _, ev in ipairs({ "PLAYER_LOGIN", "ADDON_LOADED", "TRADE_SKILL_SHOW", "OPEN_RECIPE_RESPONSE" }) do
    pcall(askEvents.RegisterEvent, askEvents, ev)
  end
  askEvents:SetScript("OnEvent", function(_, event, arg1)
    if event == "OPEN_RECIPE_RESPONSE" then
      BS.askRecipe(arg1, nil, nil, true) -- the game answering an OpenRecipe, one that went round our hook too
    elseif event ~= "ADDON_LOADED" or arg1 == "Blizzard_Professions" or arg1 == "Blizzard_TradeSkillUI" then
      BS.hookRecipeAsks()
    end
  end)
end
BS.hookRecipeAsks()
