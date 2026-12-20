-- FantasyForce Tavern Deathroll Table UI (RpDeathrollUI.lua):
-- Signature Obsidian & Antique-Gold Deathroll table opened from Gamble on the Talk Pie
-- or /rp gamble ui (or bare /rp gamble when idle). Features:
--   - Multi-digit cascading Obsidian & Carved Antique-Gold Visual Dice Tiles (1-4 tiles)
--     with smooth inward centering as ceiling drops (e.g. 1000 -> 500 -> 73 -> 7 -> 2)
--   - Single lightweight idle-pausing OnUpdate driving AAA juicy animations:
--     table open pop-in, cup-shake wind-up, staggered left-to-right digit lock-in with
--     elastic punch + FavorGlow + FavorRing ripple, escalating stakes atmosphere
--     (safe shimmer, tense amber heartbeat + micro-shake, 1-2 coinflip crimson-gold
--     breathing aura + rotating FavorRays), big WIN/BUST payoffs, and turn button pulse
--   - 10-Tier Visual Wager Coin-Stack Pot stage with spring pop-in, Pot Matched! shimmer,
--     and win/lose pot slide animation
--   - 100% nil-safe ns.RpDeathrollAudio.play hooks (12 cues) + header mute toggle
--   - Zero UISpecialFrames writes, zero Blizzard frame/global hooks, 100% combat-safe,
--     pure 7-bit ASCII, plain Lua 5.1.

local _, ns = ...
local UI = (type(ns) == "table" and ns.rpDeathrollUI) or {}
if type(ns) == "table" then ns.rpDeathrollUI = UI end

local type, ipairs, pairs, tostring, tonumber, pcall = type, ipairs, pairs, tostring, tonumber, pcall
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local sin, cos, pi = math.sin, math.cos, math.pi

UI.W = 368
UI.H = 434
UI.DEFAULT_CAP = 500
UI.OPEN_DUR = 0.22
UI.WINDUP_DUR = 0.10
UI.DIGIT_LOCK_DUR = 0.14
UI.DIGIT_FINAL_TENSE_DUR = 0.24
UI.ANIM_STEP = 0.038
UI.LAYOUT_DUR = 0.22
UI.WIN_DUR = 1.45
UI.BUST_DUR = 0.72
UI.MEDIA_BASE = "Interface\\AddOns\\FantasyForce\\Media\\"
UI.BG_TEX = UI.MEDIA_BASE .. "RpDrBg"
UI.CREST_TEX = UI.MEDIA_BASE .. "RpDrCrest"
UI.SIGN_TEX = UI.MEDIA_BASE .. "RpDrTopSign"
UI.DANGLE_TEX = UI.MEDIA_BASE .. "RpDrDangle"
UI.TILE_FONT = UI.MEDIA_BASE .. "CharHeading.ttf"

UI.PRESETS = {
  { key = "open", label = "Open", wager = "",     tip = "Leave wager blank so your opponent names the stakes." },
  { key = "10s",  label = "10s",  wager = "10s",  tip = "Set a 10 silver wager (Silver Purse)." },
  { key = "50s",  label = "50s",  wager = "50s",  tip = "Set a 50 silver wager (Heavy Silver)." },
  { key = "1g",   label = "1g",   wager = "1g",   tip = "Set a 1 gold wager (Gold Coin)." },
  { key = "2g",   label = "2g",   wager = "2g",   tip = "Set a 2 gold wager (Gold Stack)." },
  { key = "5g",   label = "5g",   wager = "5g",   tip = "Set a 5 gold wager (Five-Gold Pot)." },
  { key = "10g",  label = "10g",  wager = "10g",  tip = "Set a 10 gold wager (Ten-Gold Pot)." },
  { key = "25g",  label = "25g",  wager = "25g",  tip = "Set a 25 gold wager (High Stakes)." },
  { key = "50g",  label = "50g",  wager = "50g",  tip = "Set a 50 gold wager (Tavern Chest)." },
  { key = "100g", label = "100g", wager = "100g", tip = "Set a 100 gold wager (Dragon Hoard)." },
}

UI.CAP_PRESETS = {
  { key = "100",  label = "100",  cap = 100,  tip = "Set starting roll cap to 1-100 (3 dice tiles)." },
  { key = "500",  label = "500",  cap = 500,  tip = "Set starting roll cap to 1-500 (classic 3-tile Deathroll)." },
  { key = "1000", label = "1000", cap = 1000, tip = "Set starting roll cap to 1-1000 (4 dice tiles)." },
}

local STYLE = {
  panelFill   = { 0.042, 0.040, 0.028, 0.42 },
  panelEdge   = { 0.64,  0.48,  0.22,  1.00 },
  arenaFill   = { 0.045, 0.035, 0.025, 1.00 },
  arenaEdge   = { 0.76,  0.58,  0.26,  1.00 },
  wellFill    = { 0.032, 0.024, 0.018, 1.00 },
  wellEdge    = { 0.72,  0.54,  0.24,  1.00 },
  potFill     = { 0.042, 0.032, 0.022, 1.00 },
  potEdge     = { 0.66,  0.50,  0.22,  1.00 },
  tileFill    = { 0.082, 0.062, 0.042, 1.00 },
  tileBevel   = { 0.24,  0.17,  0.09,  0.90 },
  tileShadow  = { 0.02,  0.014, 0.010, 0.85 },
  dieEdge     = { 0.88,  0.70,  0.32,  1.00 },
  setupFill   = { 0.056, 0.042, 0.030, 1.00 },
  setupEdge   = { 0.54,  0.40,  0.20,  1.00 },
  pillFill    = { 0.10,  0.074, 0.046, 1.00 },
  pillEdge    = { 0.62,  0.46,  0.22,  1.00 },
  chipActive  = { fill = { 0.36, 0.13, 0.06, 1.00 }, edge = { 0.96, 0.74, 0.30, 1.00 }, text = { 1.00, 0.94, 0.62 } },
  chipIdle    = { fill = { 0.10, 0.074, 0.048, 1.00 }, edge = { 0.54, 0.40, 0.21, 1.00 }, text = { 0.92, 0.87, 0.78 } },
  btnHero     = { fill = { 0.40, 0.12, 0.06, 1.00 }, edge = { 0.98, 0.76, 0.30, 1.00 }, text = { 1.00, 0.95, 0.60 } },
  btnGold     = { fill = { 0.26, 0.16, 0.055, 1.00 }, edge = { 0.88, 0.68, 0.28, 1.00 }, text = { 1.00, 0.93, 0.62 } },
  btnEmerald  = { fill = { 0.08, 0.24, 0.12, 1.00 }, edge = { 0.42, 0.86, 0.52, 1.00 }, text = { 0.74, 1.00, 0.78 } },
  btnCrimson  = { fill = { 0.34, 0.08, 0.07, 1.00 }, edge = { 0.92, 0.42, 0.36, 1.00 }, text = { 1.00, 0.82, 0.78 } },
  btnBronze   = { fill = { 0.18, 0.12, 0.068, 1.00 }, edge = { 0.72, 0.54, 0.26, 1.00 }, text = { 0.98, 0.90, 0.64 } },
  btnDisabled = { fill = { 0.095, 0.078, 0.062, 1.00 }, edge = { 0.36, 0.30, 0.22, 1.00 }, text = { 0.66, 0.62, 0.56 } },
  goldText    = { 1.00, 0.88, 0.46 },
  ivoryText   = { 0.96, 0.92, 0.84 },
  mutedText   = { 0.80, 0.74, 0.64 },
  amberText   = { 1.00, 0.80, 0.26 },
  coinText    = { 1.00, 0.68, 0.18 },
  crimsonText = { 1.00, 0.42, 0.38 },
  emeraldText = { 0.44, 0.98, 0.58 },
}

local TILE_GEOM = {
  [1] = { w = 66, h = 68, gap = 0,  font = 38 },
  [2] = { w = 54, h = 62, gap = 10, font = 32 },
  [3] = { w = 48, h = 58, gap = 8,  font = 28 },
  [4] = { w = 42, h = 54, gap = 6,  font = 24 },
}

local SPARK_PRESETS = {
  { x0 = -76, vx = -10, vy = 52, size = 14, delay = 0.00 },
  { x0 = -52, vx =  8,  vy = 62, size = 16, delay = 0.08 },
  { x0 = -28, vx = -6,  vy = 56, size = 13, delay = 0.15 },
  { x0 =  -4, vx =  4,  vy = 68, size = 18, delay = 0.04 },
  { x0 =  22, vx = -8,  vy = 60, size = 15, delay = 0.12 },
  { x0 =  48, vx = 10,  vy = 54, size = 14, delay = 0.20 },
  { x0 =  74, vx = -4,  vy = 58, size = 16, delay = 0.06 },
  { x0 = -16, vx = 12,  vy = 64, size = 12, delay = 0.26 },
  { x0 =  36, vx = -10, vy = 66, size = 15, delay = 0.18 },
}

-- -------------------------------------------------------------- lazy deps --

local function deps()
  local ff = type(ns) == "table" and ns.ff or nil
  local ui = ff and ff.ui or nil
  local x = type(ns) == "table" and ns.ffx or nil
  local rp = type(ns) == "table" and ns.rp or nil
  local DR = type(ns) == "table" and ns.RpDeathroll or nil
  local bs = type(ns) == "table" and ns.btnSkin or nil
  return ui, x, rp, DR, bs
end

local function safeCall(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c
end

local function playDrSound(cue, meta)
  if type(ns) == "table" and ns.RpDeathrollAudio and type(ns.RpDeathrollAudio.play) == "function" then
    pcall(ns.RpDeathrollAudio.play, cue, meta)
  end
end

local function isAudioMuted()
  if type(ns) == "table" and ns.RpDeathrollAudio and type(ns.RpDeathrollAudio.isMuted) == "function" then
    local ok, v = pcall(ns.RpDeathrollAudio.isMuted)
    if ok then return v and true or false end
  end
  return UI._localMuted and true or false
end

local function isSecret(v)
  if v == nil then return false end
  if type(ns) == "table" and type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, s = pcall(issecretvalue, v)
    if ok and s then return true end
  end
  return false
end

local function trim(s)
  if isSecret(s) or type(s) ~= "string" then return "" end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local function lerp(a, b, t)
  return a + (b - a) * t
end

local function easeOutCubic(t)
  local u = 1 - clamp(t, 0, 1)
  return 1 - u * u * u
end

local function easeOutBack(t, overshoot)
  local c1 = overshoot or 1.70158
  local c3 = c1 + 1
  local u = clamp(t, 0, 1) - 1
  return 1 + c3 * u * u * u + c1 * u * u
end

local function paintTex(tex, c)
  if not (tex and type(c) == "table") then return end
  local r, g, b, a = c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1
  if tex.SetColorTexture then
    tex:SetColorTexture(r, g, b, a)
  else
    tex:SetTexture("Interface\\Buttons\\WHITE8X8")
    safeCall(tex.SetVertexColor, tex, r, g, b, a)
  end
end

local function paintEdges(edges, c)
  if type(edges) ~= "table" or type(c) ~= "table" then return end
  for _, e in ipairs(edges) do paintTex(e, c) end
end

local function paintPlate(frame, fillC, edgeC, sublevel)
  local bg = frame:CreateTexture(nil, "BACKGROUND", nil, sublevel or -6)
  bg:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
  bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
  paintTex(bg, fillC)
  local top = frame:CreateTexture(nil, "BORDER")
  top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  top:SetHeight(1)
  local bot = frame:CreateTexture(nil, "BORDER")
  bot:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  bot:SetHeight(1)
  local left = frame:CreateTexture(nil, "BORDER")
  left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
  left:SetWidth(1)
  local right = frame:CreateTexture(nil, "BORDER")
  right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  right:SetWidth(1)
  local edges = { top, bot, left, right }
  paintEdges(edges, edgeC)
  return bg, edges
end

local function addCornerPips(frame, color, size)
  local pips = {}
  local sz = size or 3
  for _, pt in ipairs({ { "TOPLEFT", 1, -1 }, { "TOPRIGHT", -1, -1 }, { "BOTTOMLEFT", 1, 1 }, { "BOTTOMRIGHT", -1, 1 } }) do
    local pip = frame:CreateTexture(nil, "OVERLAY")
    pip:SetSize(sz, sz)
    pip:SetPoint(pt[1], frame, pt[1], pt[2], pt[3])
    paintTex(pip, color or { 0.94, 0.76, 0.34, 1.0 })
    pips[#pips + 1] = pip
  end
  return pips
end

local function setAdditiveTex(tex, fileName)
  if not tex then return end
  safeCall(tex.SetTexture, tex, UI.MEDIA_BASE .. fileName)
  safeCall(tex.SetBlendMode, tex, "ADD")
  safeCall(tex.SetAlpha, tex, 0)
  tex:Hide()
end

local function applyBtnStyle(b, style, enabled)
  if not b then return end
  local st = enabled and (style or b._styleOn or STYLE.btnBronze) or STYLE.btnDisabled
  local _, _, _, _, bs = deps()
  if b._ffBtnSkin and bs and type(bs.setButtonStyle) == "function" then
    pcall(bs.setButtonStyle, b, st, enabled and true or false)
    return
  end
  paintTex(b.bg, st.fill)
  paintEdges(b.edges, st.edge)
  if b.labelText and st.text then
    b.labelText:SetTextColor(st.text[1], st.text[2], st.text[3])
  end
end

local function setBtnEnabled(b, on, styleOverride)
  if not b then return end
  if styleOverride then b._styleOn = styleOverride end
  local en = on and true or false
  if b.SetEnabled then
    safeCall(b.SetEnabled, b, en)
  elseif en then
    safeCall(b.Enable, b)
  else
    safeCall(b.Disable, b)
  end
  applyBtnStyle(b, b._styleOn, en)
end

local function makeBtn(parent, xPos, yPos, w, h, label, styleOn, onClick, tipTitle, tipText, kind, isHero)
  local ui, x, _, _, bs = deps()
  local b = x and x.newFrame("Button", nil, parent) or CreateFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(w, h)
  b:SetPoint("TOPLEFT", parent, "TOPLEFT", xPos, yPos)
  b._styleOn = styleOn or STYLE.btnBronze
  local font = isHero and "GameFontNormal" or "GameFontNormalSmall"
  local fs = b:CreateFontString(nil, "OVERLAY", font)
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetTextColor(b._styleOn.text[1], b._styleOn.text[2], b._styleOn.text[3])
  safeCall(fs.SetWordWrap, fs, false)
  fs:SetText(label)
  b.labelText = fs
  b.Text = fs
  if onClick then b:SetScript("OnClick", function() pcall(onClick) end) end
  if ui and ui.tip and tipTitle then ui.tip(b, tipTitle, tipText) end
  if bs and type(bs.skinButton) == "function" then
    pcall(bs.skinButton, b, {
      kind = kind or "button",
      hero = isHero and true or false,
      fill = b._styleOn.fill,
      edge = b._styleOn.edge,
      text = b._styleOn.text,
      label = fs,
    })
  else
    b.bg, b.edges = paintPlate(b, b._styleOn.fill, b._styleOn.edge, -4)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    paintTex(hl, { 1.0, 0.86, 0.42, 0.20 })
  end
  return b
end

-- --------------------------------------------------- multi-digit tile math --

function UI.tileCountForCap(cap)
  local c = floor(tonumber(cap) or UI.DEFAULT_CAP)
  if c >= 1000 then return 4 end
  if c >= 100 then return 3 end
  if c >= 10 then return 2 end
  return 1
end

local function splitDigits(val, count)
  local n = clamp(floor(tonumber(count) or 1), 1, 4)
  local s = tostring(floor(tonumber(val) or 0))
  local out = {}
  if #s > n then
    -- e.g. 5-digit value inside 4 tiles: pack leading digits in tile 1
    local lead = #s - (n - 1)
    out[1] = s:sub(1, lead)
    for i = 2, n do
      out[i] = s:sub(lead + i - 1, lead + i - 1)
    end
    return out
  end
  while #s < n do s = "0" .. s end
  for i = 1, n do
    out[i] = s:sub(i, i)
  end
  return out
end

local function tileTargetX(index, count)
  local g = TILE_GEOM[count] or TILE_GEOM[3]
  local totalW = count * g.w + (count - 1) * g.gap
  local left = -totalW * 0.5
  return left + (index - 1) * (g.w + g.gap) + g.w * 0.5
end

local function setTileFont(fs, size)
  if not fs then return end
  local ok = safeCall(fs.SetFont, fs, UI.TILE_FONT, size, "OUTLINE")
  if not ok then
    safeCall(fs.SetFont, fs, "Fonts\\FRIZQT__.TTF", size, "OUTLINE")
  end
end

local function diceColorFor(val, cap, isLoss, isWin)
  if isLoss then return STYLE.crimsonText, { 0.96, 0.36, 0.30, 1.0 } end
  if isWin then return STYLE.emeraldText, { 0.40, 0.94, 0.54, 1.0 } end
  local v = tonumber(val)
  if v == 1 then return STYLE.crimsonText, { 0.96, 0.36, 0.30, 1.0 } end
  if v == 2 then return STYLE.coinText, { 1.00, 0.58, 0.18, 1.0 } end
  if v and v <= 20 then return STYLE.amberText, { 1.00, 0.80, 0.26, 1.0 } end
  local c = tonumber(cap)
  if c == 2 then return STYLE.coinText, { 1.00, 0.58, 0.18, 1.0 } end
  if c and c <= 20 then return STYLE.amberText, { 1.00, 0.80, 0.26, 1.0 } end
  return STYLE.goldText, STYLE.dieEdge
end

local function positionTile(tile, xOff, yOff, w, h, scaleVal)
  if not (tile and UI.diceWell) then return end
  tile:SetSize(w, h)
  tile:ClearAllPoints()
  tile:SetPoint("CENTER", UI.diceWell, "CENTER", xOff, (yOff or 6))
  safeCall(tile.SetScale, tile, scaleVal or 1)
end

-- Forward declaration for unified OnUpdate scheduler
local ensureUpdate

local function applyTileLayout(count, animate)
  local n = clamp(floor(tonumber(count) or 3), 1, 4)
  local geom = TILE_GEOM[n] or TILE_GEOM[3]
  local prevCount = UI.activeTileCount or n
  UI.activeTileCount = n
  if not UI.diceTiles then return end

  local doSlide = animate and (prevCount ~= n) and UI.frame and UI.frame:IsShown()
  if doSlide then
    UI._anim.layout = { t = 0, dur = UI.LAYOUT_DUR, count = n, tiles = {} }
  else
    UI._anim.layout = nil
  end

  for i = 1, 4 do
    local tile = UI.diceTiles[i]
    if tile then
      if i <= n then
        local tx = tileTargetX(i, n)
        local sx = tile._curX
        local sw = tile._curW or geom.w
        local sh = tile._curH or geom.h
        if sx == nil then sx = tx end
        setTileFont(tile.digit, geom.font)
        tile:Show()
        if doSlide then
          UI._anim.layout.tiles[i] = {
            x0 = sx, x1 = tx,
            w0 = sw, w1 = geom.w,
            h0 = sh, h1 = geom.h,
          }
          positionTile(tile, sx, 6, sw, sh, tile._curScale or 1)
        else
          tile._curX, tile._curW, tile._curH, tile._curScale = tx, geom.w, geom.h, 1
          positionTile(tile, tx, 6, geom.w, geom.h, 1)
        end
      else
        tile:Hide()
        if tile.glow then tile.glow:Hide() end
        if tile.ring then tile.ring:Hide() end
      end
    end
  end
  if doSlide then ensureUpdate() end
end

local function setTilesDisplay(valNum, rangeCap, textRgb, edgeRgba, tileCountOverride, animateSlide)
  if not UI.frame then return end
  local displayCap = max(2, floor(tonumber(rangeCap) or UI.DEFAULT_CAP))
  local n = tileCountOverride or UI.tileCountForCap(valNum or displayCap)
  applyTileLayout(n, animateSlide)

  local shownStr = (valNum ~= nil) and tostring(floor(tonumber(valNum) or 0)) or tostring(displayCap)
  local digits = splitDigits(tonumber(shownStr) or displayCap, n)
  local c = textRgb or STYLE.goldText
  local e = edgeRgba or STYLE.dieEdge

  for i = 1, n do
    local tile = UI.diceTiles and UI.diceTiles[i]
    if tile then
      tile.digit:SetText(digits[i] or "-")
      tile.digit:SetTextColor(c[1], c[2], c[3])
      paintEdges(tile.edges, e)
    end
  end
  if UI.diceNum then
    UI.diceNum:SetText(shownStr)
    UI.diceNum:SetTextColor(c[1], c[2], c[3])
  end
  if UI.diceRange then
    UI.diceRange:SetText("1-" .. tostring(displayCap))
  end
end

function UI.getDisplayedNumber()
  if UI.diceNum then return UI.diceNum:GetText() end
  if not UI.diceTiles then return nil end
  local out = {}
  for i = 1, (UI.activeTileCount or 0) do
    local t = UI.diceTiles[i]
    if t and t.digit then out[#out + 1] = t.digit:GetText() or "" end
  end
  return table.concat(out)
end

-- -------------------------------------------- single idle-pausing OnUpdate --

UI._anim = UI._anim or {
  open = nil,
  layout = nil,
  roll = nil,
  tilePunches = {},
  wellShimmer = nil,
  shake = nil,
  winBurst = nil,
  bustBurst = nil,
  bannerPop = nil,
  potPop = nil,
  potMatch = nil,
  potSlide = nil,
  ambientTime = 0,
}

local function currentStakesMode()
  local _, _, _, DR = deps()
  local g = DR and DR.game or nil
  if not g then return "idle", false end
  if g.state == "won" or g.state == "lost" then return g.state, false end
  local cap = floor(tonumber(g.cap) or tonumber(g.startMax) or UI.DEFAULT_CAP)
  local myTurn = (g.state == "opening" or (g.state == "active" and g.turn == "me"))
  if cap == 2 then return "coinflip", myTurn end
  if cap <= 20 then return "tense", myTurn end
  return "safe", myTurn
end

local function hasTilePunches()
  for _ in pairs(UI._anim.tilePunches) do return true end
  return false
end

local function needsAmbientPulse()
  if not (UI.frame and UI.frame:IsShown()) then return false end
  local mode, myTurn = currentStakesMode()
  if myTurn then return true end
  if mode == "tense" or mode == "coinflip" then return true end
  return false
end

local function hasActiveTransientAnim()
  local a = UI._anim
  return (a.open ~= nil)
    or (a.layout ~= nil)
    or (a.roll ~= nil)
    or hasTilePunches()
    or (a.wellShimmer ~= nil)
    or (a.shake ~= nil)
    or (a.winBurst ~= nil)
    or (a.bustBurst ~= nil)
    or (a.bannerPop ~= nil)
    or (a.potPop ~= nil)
    or (a.potMatch ~= nil)
    or (a.potSlide ~= nil)
end

local function resetVisualFxToRest()
  if UI.frame then
    safeCall(UI.frame.SetAlpha, UI.frame, 1)
    safeCall(UI.frame.SetScale, UI.frame, UI._baseScale or 1)
  end
  if UI.arena then
    UI.arena:ClearAllPoints()
    UI.arena:SetPoint("TOPLEFT", UI.page, "TOPLEFT", 12, -30)
  end
  if UI.turnText then
    safeCall(UI.turnText.SetScale, UI.turnText, 1)
  end
  if UI.raysTex then
    safeCall(UI.raysTex.SetAlpha, UI.raysTex, 0)
    UI.raysTex:Hide()
  end
  if UI.shockRingA then
    safeCall(UI.shockRingA.SetAlpha, UI.shockRingA, 0)
    UI.shockRingA:Hide()
  end
  if UI.shockRingB then
    safeCall(UI.shockRingB.SetAlpha, UI.shockRingB, 0)
    UI.shockRingB:Hide()
  end
  if UI.emberTex then
    safeCall(UI.emberTex.SetAlpha, UI.emberTex, 0)
    UI.emberTex:Hide()
  end
  if UI.dimOverlay then
    local _, _, _, DR = deps()
    local isLost = DR and DR.game and DR.game.state == "lost"
    if isLost then
      paintTex(UI.dimOverlay, { 0.16, 0.02, 0.02, 0.24 })
      UI.dimOverlay:Show()
    else
      UI.dimOverlay:Hide()
    end
  end
  if UI.sparks then
    for _, sp in ipairs(UI.sparks) do
      safeCall(sp.SetAlpha, sp, 0)
      sp:Hide()
    end
  end
  if UI.potSparks then
    for _, sp in ipairs(UI.potSparks) do
      safeCall(sp.SetAlpha, sp, 0)
      sp:Hide()
    end
  end
  if UI.potGlow then
    safeCall(UI.potGlow.SetAlpha, UI.potGlow, 0)
    UI.potGlow:Hide()
  end
  if UI.rollPulseEdges then
    for _, e in ipairs(UI.rollPulseEdges) do e:Hide() end
  end
  if UI.diceTiles then
    for i = 1, (UI.activeTileCount or 0) do
      local t = UI.diceTiles[i]
      if t then
        t._curScale = 1
        safeCall(t.SetScale, t, 1)
        if t.glow then
          safeCall(t.glow.SetAlpha, t.glow, 0)
          t.glow:Hide()
        end
        if t.ring then
          safeCall(t.ring.SetAlpha, t.ring, 0)
          t.ring:Hide()
        end
      end
    end
  end
  if UI.wellEdges then
    paintEdges(UI.wellEdges, STYLE.wellEdge)
  end
end

local function stopAllAnimations(keepPotSlideEnd)
  local a = UI._anim
  a.open = nil
  a.layout = nil
  a.roll = nil
  a.tilePunches = {}
  a.wellShimmer = nil
  a.shake = nil
  a.winBurst = nil
  a.bustBurst = nil
  a.bannerPop = nil
  a.potPop = nil
  a.potMatch = nil
  a.potSlide = nil
  UI.animating = false
  UI.animState = nil
  if UI.animHost then
    UI.animHost:SetScript("OnUpdate", nil)
  end
  resetVisualFxToRest()
  if not keepPotSlideEnd and UI.potHolder then
    UI.potHolder:ClearAllPoints()
    UI.potHolder:SetPoint("TOP", UI.potStage, "TOP", 0, -6)
    safeCall(UI.potHolder.SetScale, UI.potHolder, 1)
    safeCall(UI.potHolder.SetAlpha, UI.potHolder, 1)
  end
end

local function triggerTileLockPunch(idx, isCrimson)
  UI._anim.tilePunches[idx] = {
    t = 0,
    punchDur = 0.15,
    glowDur = 0.28,
    ringDur = 0.30,
    isCrimson = isCrimson and true or false,
  }
end

local function triggerWinPayoff()
  local a = UI._anim
  a.winBurst = { t = 0, dur = UI.WIN_DUR }
  a.bannerPop = { t = 0, dur = 0.28, from = 0.65, peak = 1.18, mode = "win" }
  a.potSlide = { t = 0, dur = 0.55, dir = "win" }
  if UI.potMatchText then
    UI.potMatchText:SetText("POT WON!")
    UI.potMatchText:SetTextColor(STYLE.emeraldText[1], STYLE.emeraldText[2], STYLE.emeraldText[3])
  end
end

local function triggerBustPayoff()
  local a = UI._anim
  a.bustBurst = { t = 0, dur = UI.BUST_DUR }
  a.shake = { t = 0, dur = 0.35, amp = 6 }
  a.bannerPop = { t = 0, dur = 0.22, from = 1.45, peak = 1.0, mode = "bust" }
  a.potSlide = { t = 0, dur = 0.55, dir = "lose" }
  if UI.potMatchText then
    UI.potMatchText:SetText("POT LOST")
    UI.potMatchText:SetTextColor(STYLE.crimsonText[1], STYLE.crimsonText[2], STYLE.crimsonText[3])
  end
end

local function fireOutcomeSoundAndPayoff(val, maxCap, isLoss, isWin, withVisuals)
  if isWin then
    playDrSound("win", { val = val, cap = maxCap })
    if withVisuals then triggerWinPayoff() end
    return
  end
  if isLoss then
    playDrSound("lose", { val = val, cap = maxCap })
    if withVisuals then triggerBustPayoff() end
    return
  end
  if val == 2 then
    playDrSound("land_coinflip", { val = val, cap = maxCap })
    if withVisuals then
      UI._anim.shake = { t = 0, dur = 0.22, amp = 3 }
    end
  elseif val <= 20 then
    playDrSound("land_tense", { val = val, cap = maxCap })
    if withVisuals then
      UI._anim.shake = { t = 0, dur = 0.20, amp = 3 }
    end
  else
    playDrSound("land_safe", { val = val, cap = maxCap })
    if withVisuals then
      UI._anim.wellShimmer = { t = 0, dur = 0.30 }
    end
  end
end

local function stepAnimations(_, dt)
  if not (UI.frame and UI.frame:IsShown()) then
    stopAllAnimations(false)
    return
  end
  local d = tonumber(dt) or 0.016
  if d < 0 then d = 0 end
  if d > 0.1 then d = 0.1 end
  local a = UI._anim
  a.ambientTime = (a.ambientTime or 0) + d

  -- 1. Table Open Pop-In (0.22s: scale 0.88 -> 1.02 -> 1.0, alpha 0 -> 1)
  if a.open then
    a.open.t = a.open.t + d
    local p = clamp(a.open.t / a.open.dur, 0, 1)
    local base = UI._baseScale or 1
    local s
    if p < 0.72 then
      s = lerp(0.88, 1.02, easeOutCubic(p / 0.72))
    else
      s = lerp(1.02, 1.00, (p - 0.72) / 0.28)
    end
    safeCall(UI.frame.SetScale, UI.frame, base * s)
    safeCall(UI.frame.SetAlpha, UI.frame, easeOutCubic(p))
    if p >= 1 then
      safeCall(UI.frame.SetScale, UI.frame, base)
      safeCall(UI.frame.SetAlpha, UI.frame, 1)
      a.open = nil
    end
  end

  -- 2. Tile inward slide layout tween
  if a.layout then
    a.layout.t = a.layout.t + d
    local p = clamp(a.layout.t / a.layout.dur, 0, 1)
    local e = easeOutCubic(p)
    for i = 1, a.layout.count do
      local info = a.layout.tiles[i]
      local tile = UI.diceTiles and UI.diceTiles[i]
      if tile and info then
        local cx = lerp(info.x0, info.x1, e)
        local cw = lerp(info.w0, info.w1, e)
        local ch = lerp(info.h0, info.h1, e)
        tile._curX, tile._curW, tile._curH = cx, cw, ch
        positionTile(tile, cx, 6, cw, ch, tile._curScale or 1)
      end
    end
    if p >= 1 then
      a.layout = nil
    end
  end

  -- 3. Roll anticipation wind-up + staggered left-to-right digit lock-in
  if a.roll then
    local r = a.roll
    r.elapsed = r.elapsed + d
    r.stepAcc = r.stepAcc + d
    local geom = TILE_GEOM[r.nDigits] or TILE_GEOM[3]

    if r.elapsed < r.windup then
      -- Cup-shake wind-up: compress to 0.92 + subtle horizontal jitter
      local jitter = sin(r.elapsed * 95) * 2.5
      for i = 1, r.nDigits do
        local tile = UI.diceTiles and UI.diceTiles[i]
        if tile then
          local baseX = tile._curX or tileTargetX(i, r.nDigits)
          tile._curScale = 0.92
          positionTile(tile, baseX + jitter, 6, tile._curW or geom.w, tile._curH or geom.h, 0.92)
        end
      end
    else
      -- Restore wind-up compression on any unlocked tile; decelerate on final nail-biting digit
      local spinElapsed = r.elapsed - r.windup
      local stepTarget = UI.ANIM_STEP
      if r.lockedCount == r.nDigits - 1 then
        local prevT = (r.lockedCount > 0) and r.lockTimes[r.lockedCount] or 0
        local nextT = r.lockTimes[r.nDigits] or (prevT + UI.DIGIT_LOCK_DUR)
        local span = max(0.01, nextT - prevT)
        local prog = clamp((spinElapsed - prevT) / span, 0, 1)
        stepTarget = lerp(UI.ANIM_STEP, 0.095, prog * prog)
      end
      if r.stepAcc >= stepTarget then
        r.stepAcc = 0
        r.seed = (r.seed * 1103515245 + 12345) % 2147483648
        local pulse = (floor(spinElapsed / UI.ANIM_STEP) % 2 == 0)
        local ec = pulse and { 1.00, 0.86, 0.36, 1.0 } or { 0.82, 0.62, 0.24, 1.0 }
        for i = 1, r.nDigits do
          if i > r.lockedCount then
            local tile = UI.diceTiles and UI.diceTiles[i]
            if tile then
              local dVal = (floor(r.seed / (i * 7 + 1)) + i * 3) % 10
              if dVal == r.lastSpin[i] then dVal = (dVal + 1) % 10 end
              r.lastSpin[i] = dVal
              tile.digit:SetText(tostring(dVal))
              tile.digit:SetTextColor(STYLE.amberText[1], STYLE.amberText[2], STYLE.amberText[3])
              paintEdges(tile.edges, ec)
              tile._curScale = 1
              positionTile(tile, tile._curX or tileTargetX(i, r.nDigits), 6, tile._curW or geom.w, tile._curH or geom.h, 1)
            end
          end
        end
        if UI.diceNum and r.lockedCount < r.nDigits then
          local parts = {}
          for i = 1, r.nDigits do
            local t = UI.diceTiles and UI.diceTiles[i]
            parts[i] = t and t.digit:GetText() or "0"
          end
          UI.diceNum:SetText(table.concat(parts))
        end
      end

      -- Check left-to-right staggered digit locks
      while r.lockedCount < r.nDigits and spinElapsed >= r.lockTimes[r.lockedCount + 1] do
        r.lockedCount = r.lockedCount + 1
        local idx = r.lockedCount
        local tile = UI.diceTiles and UI.diceTiles[idx]
        local tc, ec = diceColorFor(r.val, r.cap, r.isLoss, r.isWin)
        if tile then
          tile.digit:SetText(r.digits[idx] or "0")
          tile.digit:SetTextColor(tc[1], tc[2], tc[3])
          paintEdges(tile.edges, ec)
        end
        playDrSound("tick", { digitIndex = idx, totalDigits = r.nDigits })
        triggerTileLockPunch(idx, r.isLoss or (r.val == 1))
      end

      if r.lockedCount >= r.nDigits then
        local tc, ec = diceColorFor(r.val, r.cap, r.isLoss, r.isWin)
        if UI.diceNum then
          UI.diceNum:SetText(tostring(r.val))
          UI.diceNum:SetTextColor(tc[1], tc[2], tc[3])
        end
        if UI.diceRange then
          UI.diceRange:SetText("1-" .. tostring(r.cap))
        end
        for i = 1, r.nDigits do
          local tile = UI.diceTiles and UI.diceTiles[i]
          if tile then
            tile.digit:SetText(r.digits[i] or "0")
            tile.digit:SetTextColor(tc[1], tc[2], tc[3])
            paintEdges(tile.edges, ec)
          end
        end
        local finalVal, finalCap, wasLoss, wasWin = r.val, r.cap, r.isLoss, r.isWin
        a.roll = nil
        UI.animating = false
        UI.animState = nil
        fireOutcomeSoundAndPayoff(finalVal, finalCap, wasLoss, wasWin, true)
      end
    end
  end

  -- 4. Per-tile lock-in elastic punch (1.24 -> 1.0) + FavorGlow + FavorRing ripple
  for idx, p in pairs(a.tilePunches) do
    p.t = p.t + d
    local tile = UI.diceTiles and UI.diceTiles[idx]
    local donePunch = p.t >= p.punchDur
    local doneGlow = p.t >= p.glowDur
    local doneRing = p.t >= p.ringDur
    if tile then
      if not donePunch then
        local u = p.t / p.punchDur
        local s = lerp(1.24, 1.00, easeOutBack(u, 1.2))
        tile._curScale = s
        safeCall(tile.SetScale, tile, s)
      else
        tile._curScale = 1
        safeCall(tile.SetScale, tile, 1)
      end
      if tile.glow then
        if not doneGlow then
          local gu = p.t / p.glowDur
          tile.glow:Show()
          if p.isCrimson then
            safeCall(tile.glow.SetVertexColor, tile.glow, 1.0, 0.25, 0.20, 1)
          else
            safeCall(tile.glow.SetVertexColor, tile.glow, 1.0, 0.84, 0.32, 1)
          end
          safeCall(tile.glow.SetAlpha, tile.glow, (1 - gu) * 0.90)
        else
          safeCall(tile.glow.SetAlpha, tile.glow, 0)
          tile.glow:Hide()
        end
      end
      if tile.ring then
        if not doneRing then
          local ru = p.t / p.ringDur
          local sz = lerp((tile._curW or 50) * 0.95, (tile._curW or 50) * 1.95, easeOutCubic(ru))
          tile.ring:Show()
          tile.ring:SetSize(sz, sz)
          if p.isCrimson then
            safeCall(tile.ring.SetVertexColor, tile.ring, 1.0, 0.30, 0.24, 1)
          else
            safeCall(tile.ring.SetVertexColor, tile.ring, 1.0, 0.86, 0.36, 1)
          end
          safeCall(tile.ring.SetAlpha, tile.ring, (1 - ru) * 0.80)
        else
          safeCall(tile.ring.SetAlpha, tile.ring, 0)
          tile.ring:Hide()
        end
      end
    end
    if donePunch and doneGlow and doneRing then
      a.tilePunches[idx] = nil
    end
  end

  -- 5. Safe border shimmer on land
  if a.wellShimmer then
    a.wellShimmer.t = a.wellShimmer.t + d
    local u = clamp(a.wellShimmer.t / a.wellShimmer.dur, 0, 1)
    local boost = sin(u * pi)
    paintEdges(UI.wellEdges, {
      lerp(STYLE.wellEdge[1], 1.00, boost),
      lerp(STYLE.wellEdge[2], 0.90, boost),
      lerp(STYLE.wellEdge[3], 0.44, boost),
      1.0,
    })
    if u >= 1 then
      paintEdges(UI.wellEdges, STYLE.wellEdge)
      a.wellShimmer = nil
    end
  end

  -- 6. Damped shake (3px tense micro-shake / 6px heavy bust shudder)
  if a.shake then
    a.shake.t = a.shake.t + d
    local u = clamp(a.shake.t / a.shake.dur, 0, 1)
    local decay = (1 - u) * (1 - u)
    local ox = sin(a.shake.t * 68) * a.shake.amp * decay
    local oy = cos(a.shake.t * 54) * (a.shake.amp * 0.35) * decay
    if UI.arena then
      UI.arena:ClearAllPoints()
      UI.arena:SetPoint("TOPLEFT", UI.page, "TOPLEFT", 12 + ox, -30 + oy)
    end
    if u >= 1 then
      if UI.arena then
        UI.arena:ClearAllPoints()
        UI.arena:SetPoint("TOPLEFT", UI.page, "TOPLEFT", 12, -30)
      end
      a.shake = nil
    end
  end

  -- 7. Banner pop (WIN spring pop / BUST stamp slam)
  if a.bannerPop and UI.turnText then
    a.bannerPop.t = a.bannerPop.t + d
    local u = clamp(a.bannerPop.t / a.bannerPop.dur, 0, 1)
    local s
    if a.bannerPop.mode == "win" then
      if u < 0.65 then
        s = lerp(a.bannerPop.from, a.bannerPop.peak, easeOutCubic(u / 0.65))
      else
        s = lerp(a.bannerPop.peak, 1.0, (u - 0.65) / 0.35)
      end
    else
      s = lerp(a.bannerPop.from, 1.0, easeOutCubic(u))
    end
    safeCall(UI.turnText.SetScale, UI.turnText, s)
    if u >= 1 then
      safeCall(UI.turnText.SetScale, UI.turnText, 1)
      a.bannerPop = nil
    end
  end

  -- 8. Big WIN Payoff: spinning gold FavorRays + double FavorRing shockwave + 9 rising FavorTwinkle sparks
  if a.winBurst then
    a.winBurst.t = a.winBurst.t + d
    local t = a.winBurst.t
    local u = clamp(t / a.winBurst.dur, 0, 1)
    if UI.raysTex then
      UI.raysTex:Show()
      safeCall(UI.raysTex.SetVertexColor, UI.raysTex, 1.0, 0.86, 0.32, 1)
      safeCall(UI.raysTex.SetRotation, UI.raysTex, t * 1.45)
      local alpha = u < 0.15 and (u / 0.15) * 0.72 or (1 - (u - 0.15) / 0.85) * 0.72
      safeCall(UI.raysTex.SetAlpha, UI.raysTex, max(0, alpha))
    end
    if UI.shockRingA then
      local ru = clamp(t / 0.55, 0, 1)
      if ru < 1 then
        local sz = lerp(42, 185, easeOutCubic(ru))
        UI.shockRingA:Show()
        UI.shockRingA:SetSize(sz, sz)
        safeCall(UI.shockRingA.SetVertexColor, UI.shockRingA, 1.0, 0.88, 0.36, 1)
        safeCall(UI.shockRingA.SetAlpha, UI.shockRingA, (1 - ru) * 0.85)
      else
        UI.shockRingA:Hide()
      end
    end
    if UI.shockRingB then
      local bt = t - 0.14
      if bt >= 0 and bt < 0.60 then
        local ru = bt / 0.60
        local sz = lerp(38, 196, easeOutCubic(ru))
        UI.shockRingB:Show()
        UI.shockRingB:SetSize(sz, sz)
        safeCall(UI.shockRingB.SetVertexColor, UI.shockRingB, 0.50, 1.00, 0.64, 1)
        safeCall(UI.shockRingB.SetAlpha, UI.shockRingB, (1 - ru) * 0.75)
      else
        UI.shockRingB:Hide()
      end
    end
    if UI.sparks then
      for i, sp in ipairs(UI.sparks) do
        local cfg = SPARK_PRESETS[i]
        local st = t - cfg.delay
        if st >= 0 and st < 1.05 then
          local su = st / 1.05
          sp:Show()
          sp:ClearAllPoints()
          sp:SetPoint("CENTER", UI.diceWell, "CENTER", cfg.x0 + cfg.vx * st, -28 + cfg.vy * st)
          local sa = su < 0.2 and (su / 0.2) or (1 - (su - 0.2) / 0.8)
          safeCall(sp.SetAlpha, sp, clamp(sa, 0, 1))
        else
          sp:Hide()
        end
      end
    end
    if UI.potSparks then
      for i, sp in ipairs(UI.potSparks) do
        local st = t - (i - 1) * 0.08
        if st >= 0 and st < 0.90 then
          local su = st / 0.90
          sp:Show()
          sp:ClearAllPoints()
          sp:SetPoint("CENTER", UI.potHolder, "CENTER", (i - 2.5) * 14, -10 + su * 36)
          safeCall(sp.SetAlpha, sp, (1 - su) * 0.95)
        else
          sp:Hide()
        end
      end
    end
    if u >= 1 then
      if UI.raysTex then UI.raysTex:Hide() end
      if UI.shockRingA then UI.shockRingA:Hide() end
      if UI.shockRingB then UI.shockRingB:Hide() end
      if UI.sparks then for _, sp in ipairs(UI.sparks) do sp:Hide() end end
      if UI.potSparks then for _, sp in ipairs(UI.potSparks) do sp:Hide() end end
      a.winBurst = nil
    end
  end

  -- 9. BUST / LOSE Payoff: crimson JuiceEmberBurst flash + crimson-charcoal dim-out
  if a.bustBurst then
    a.bustBurst.t = a.bustBurst.t + d
    local u = clamp(a.bustBurst.t / a.bustBurst.dur, 0, 1)
    if UI.emberTex then
      local eu = clamp(a.bustBurst.t / 0.48, 0, 1)
      if eu < 1 then
        local sz = lerp(56, 152, easeOutCubic(eu))
        UI.emberTex:Show()
        UI.emberTex:SetSize(sz, sz)
        safeCall(UI.emberTex.SetVertexColor, UI.emberTex, 1.0, 0.22, 0.16, 1)
        safeCall(UI.emberTex.SetAlpha, UI.emberTex, (1 - eu) * 0.92)
      else
        UI.emberTex:Hide()
      end
    end
    if UI.dimOverlay then
      local da = u < 0.25 and lerp(0, 0.42, u / 0.25) or lerp(0.42, 0.24, (u - 0.25) / 0.75)
      paintTex(UI.dimOverlay, { 0.16, 0.02, 0.02, da })
      UI.dimOverlay:Show()
    end
    if u >= 1 then
      if UI.emberTex then UI.emberTex:Hide() end
      a.bustBurst = nil
    end
  end

  -- 10. Wager Pot spring pop-in (0.84 -> 1.12 -> 1.0)
  if a.potPop and UI.potHolder then
    a.potPop.t = a.potPop.t + d
    local u = clamp(a.potPop.t / a.potPop.dur, 0, 1)
    local s
    if u < 0.58 then
      s = lerp(0.84, 1.12, easeOutCubic(u / 0.58))
    else
      s = lerp(1.12, 1.00, (u - 0.58) / 0.42)
    end
    safeCall(UI.potHolder.SetScale, UI.potHolder, s)
    if u >= 1 then
      safeCall(UI.potHolder.SetScale, UI.potHolder, 1)
      a.potPop = nil
    end
  end

  -- 11. Pot Matched! shimmer (1.18 -> 1.0 + FavorGlow)
  if a.potMatch and UI.potHolder then
    a.potMatch.t = a.potMatch.t + d
    local u = clamp(a.potMatch.t / a.potMatch.dur, 0, 1)
    local su = clamp(a.potMatch.t / 0.30, 0, 1)
    safeCall(UI.potHolder.SetScale, UI.potHolder, lerp(1.18, 1.00, easeOutCubic(su)))
    if UI.potGlow then
      local gu = clamp(a.potMatch.t / 0.55, 0, 1)
      if gu < 1 then
        UI.potGlow:Show()
        safeCall(UI.potGlow.SetVertexColor, UI.potGlow, 1.0, 0.86, 0.34, 1)
        safeCall(UI.potGlow.SetAlpha, UI.potGlow, (1 - gu) * 0.90)
      else
        UI.potGlow:Hide()
      end
    end
    if u >= 1 then
      safeCall(UI.potHolder.SetScale, UI.potHolder, 1)
      if UI.potGlow then UI.potGlow:Hide() end
      a.potMatch = nil
    end
  end

  -- 12. Win / Lose Pot Slide Animation
  if a.potSlide and UI.potHolder and UI.potStage then
    a.potSlide.t = a.potSlide.t + d
    local u = clamp(a.potSlide.t / a.potSlide.dur, 0, 1)
    local e = easeOutCubic(u)
    if a.potSlide.dir == "win" then
      UI.potHolder:ClearAllPoints()
      UI.potHolder:SetPoint("TOP", UI.potStage, "TOP", lerp(0, -16, e), lerp(-6, -2, e))
      safeCall(UI.potHolder.SetScale, UI.potHolder, lerp(1.0, 1.08, e))
      safeCall(UI.potHolder.SetAlpha, UI.potHolder, 1)
    else
      UI.potHolder:ClearAllPoints()
      UI.potHolder:SetPoint("TOP", UI.potStage, "TOP", lerp(0, 16, e), lerp(-6, -10, e))
      safeCall(UI.potHolder.SetScale, UI.potHolder, lerp(1.0, 0.90, e))
      safeCall(UI.potHolder.SetAlpha, UI.potHolder, lerp(1.0, 0.45, e))
    end
    if u >= 1 then
      a.potSlide = nil
    end
  end

  -- 13. Escalating Stakes Ambient Atmosphere & Turn Pulse
  local mode, myTurn = currentStakesMode()
  if mode == "coinflip" and not a.roll and not a.winBurst and not a.bustBurst then
    local pulse = 0.5 + 0.5 * sin(a.ambientTime * 4.4)
    paintEdges(UI.wellEdges, {
      lerp(0.92, 1.00, pulse),
      lerp(0.26, 0.68, pulse),
      lerp(0.18, 0.24, pulse),
      1.0,
    })
    -- Slow breathing scale pulse (1.0 <-> 1.035) on lone die tile
    local lone = UI.diceTiles and UI.diceTiles[1]
    if lone and not a.tilePunches[1] then
      local breath = 1.0 + 0.035 * (0.5 + 0.5 * sin(a.ambientTime * 3.1))
      safeCall(lone.SetScale, lone, breath)
    end
    -- Subtle rotating FavorRays behind the die
    if UI.raysTex then
      UI.raysTex:Show()
      safeCall(UI.raysTex.SetVertexColor, UI.raysTex, 1.0, 0.42, 0.20, 1)
      safeCall(UI.raysTex.SetRotation, UI.raysTex, a.ambientTime * 0.55)
      safeCall(UI.raysTex.SetAlpha, UI.raysTex, 0.22 + 0.14 * pulse)
    end
  elseif mode == "tense" and not a.wellShimmer and not a.roll then
    local beat = 0.5 + 0.5 * sin(a.ambientTime * 3.6)
    paintEdges(UI.wellEdges, {
      lerp(0.76, 1.00, beat),
      lerp(0.50, 0.78, beat),
      lerp(0.18, 0.28, beat),
      1.0,
    })
    if UI.raysTex and not a.winBurst then UI.raysTex:Hide() end
  else
    if not a.wellShimmer and UI.wellEdges then
      paintEdges(UI.wellEdges, STYLE.wellEdge)
    end
    if UI.raysTex and not a.winBurst then UI.raysTex:Hide() end
  end

  -- Soft pulsing gold border glow on primary Roll 1-<cap> button on your turn
  if UI.rollPulseEdges then
    if myTurn then
      local tp = 0.45 + 0.55 * (0.5 + 0.5 * sin(a.ambientTime * 4.2))
      for _, e in ipairs(UI.rollPulseEdges) do
        e:Show()
        paintTex(e, { 1.00, 0.86, 0.36, tp })
      end
    else
      for _, e in ipairs(UI.rollPulseEdges) do e:Hide() end
    end
  end

  -- Detach OnUpdate cleanly when no transient animation & no active ambient/turn pulse!
  if not hasActiveTransientAnim() and not needsAmbientPulse() then
    UI.animHost:SetScript("OnUpdate", nil)
  end
end

ensureUpdate = function()
  if not (UI.animHost and UI.frame and UI.frame:IsShown()) then return end
  if hasActiveTransientAnim() or needsAmbientPulse() then
    if UI.animHost:GetScript("OnUpdate") == nil then
      UI.animHost:SetScript("OnUpdate", stepAnimations)
    end
  else
    UI.animHost:SetScript("OnUpdate", nil)
  end
end

-- Triggers cup-shake wind-up + staggered left-to-right digit lock-in animation.
function UI.animateRoll(val, cap, who, isLoss, isWin)
  local finalVal = max(1, floor(tonumber(val) or 1))
  local maxCap = max(2, floor(tonumber(cap) or UI.DEFAULT_CAP))
  local _, _, rp, DR = deps()
  local me = DR and rp and DR.short(safeCall(rp.me)) or nil
  local roller = DR and DR.short(who) or who
  local isMe = (me and roller and string.lower(me) == string.lower(roller)) and true or false

  local resolvedLoss = (isLoss == true)
  local resolvedWin = (isWin == true)
  if finalVal == 1 and not resolvedLoss and not resolvedWin then
    if isMe then
      resolvedLoss = true
    elseif roller and me then
      resolvedWin = true
    else
      resolvedLoss = true
    end
  end

  if not UI.frame or not UI.frame:IsShown() then
    if UI.frame then
      local tc, ec = diceColorFor(finalVal, maxCap, resolvedLoss, resolvedWin)
      setTilesDisplay(finalVal, maxCap, tc, ec, UI.tileCountForCap(finalVal), false)
    end
    fireOutcomeSoundAndPayoff(finalVal, maxCap, resolvedLoss, resolvedWin, false)
    return true
  end

  local nDigits = UI.tileCountForCap(finalVal)
  local digits = splitDigits(finalVal, nDigits)
  applyTileLayout(nDigits, true)

  local lockTimes = {}
  local acc = 0
  local tenseFinal = (maxCap <= 20) or (maxCap == 2) or (finalVal <= 20)
  for i = 1, nDigits do
    local dur = (i == nDigits and tenseFinal) and UI.DIGIT_FINAL_TENSE_DUR or UI.DIGIT_LOCK_DUR
    acc = acc + dur
    lockTimes[i] = acc
  end

  local st = {
    elapsed = 0,
    stepAcc = 0,
    windup = UI.WINDUP_DUR,
    dur = UI.WINDUP_DUR + acc,
    val = finalVal,
    cap = maxCap,
    who = roller,
    isLoss = resolvedLoss,
    isWin = resolvedWin,
    nDigits = nDigits,
    digits = digits,
    lockTimes = lockTimes,
    lockedCount = 0,
    lastSpin = {},
    seed = (finalVal * 37 + maxCap * 13 + 7),
  }
  UI._anim.roll = st
  UI.animState = st
  UI.animating = true

  playDrSound("shake", { cap = maxCap, val = finalVal, digits = nDigits })
  if UI.diceRange then UI.diceRange:SetText("1-" .. tostring(maxCap)) end
  ensureUpdate()
  return true
end

function UI.triggerPotMatched()
  if not UI.frame then return end
  if UI.potMatchText then
    UI.potMatchText:SetText("Pot Matched!")
    UI.potMatchText:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
  end
  if UI.frame:IsShown() then
    UI._anim.potMatch = { t = 0, dur = 0.90 }
    ensureUpdate()
  end
end

-- ------------------------------------------------------- wager pot display --

local function updatePotVisual(wagerStr, animatePop)
  if not UI.frame then return end
  local _, _, _, DR = deps()
  local tierKey, info
  if DR and type(DR.wagerTier) == "function" then
    tierKey, info = DR.wagerTier(wagerStr)
  else
    tierKey, info = "none", { key = "none", tex = nil, path = nil, label = "Open Wager", copper = 0, tier = 0 }
  end
  local prevTier = UI.potTier
  local prevText = UI._potTextKey
  local wClean = trim(wagerStr or "")
  UI.potTier = tierKey
  UI.potInfo = info
  UI._potTextKey = wClean

  if UI.potTex then
    if info.path then
      safeCall(UI.potTex.SetTexture, UI.potTex, info.path)
      UI.potTex:Show()
      if UI.potTray then UI.potTray:Hide() end
    else
      safeCall(UI.potTex.SetTexture, UI.potTex, nil)
      UI.potTex:Hide()
      if UI.potTray then UI.potTray:Show() end
    end
  end
  if UI.potLabel then
    if wClean ~= "" then
      UI.potLabel:SetText(wClean)
      UI.potLabel:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
    else
      UI.potLabel:SetText("Open Wager")
      UI.potLabel:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
    end
  end
  if UI.potMatchText and not UI._anim.potMatch and not UI._anim.potSlide then
    local g = DR and DR.game or nil
    if g and g.state == "won" then
      UI.potMatchText:SetText("POT WON!")
      UI.potMatchText:SetTextColor(STYLE.emeraldText[1], STYLE.emeraldText[2], STYLE.emeraldText[3])
    elseif g and g.state == "lost" then
      UI.potMatchText:SetText("POT LOST")
      UI.potMatchText:SetTextColor(STYLE.crimsonText[1], STYLE.crimsonText[2], STYLE.crimsonText[3])
    elseif g and g.opponentAccepted then
      UI.potMatchText:SetText("Pot Matched!")
      UI.potMatchText:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
    else
      UI.potMatchText:SetText(tierKey == "none" and "Muted Tray" or info.label)
      UI.potMatchText:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
    end
  end
  if animatePop and (prevTier ~= tierKey or prevText ~= wClean) and UI.frame:IsShown() then
    UI._anim.potPop = { t = 0, dur = 0.24 }
    ensureUpdate()
  end
end

-- ---------------------------------------------------------- form & presets --

local function readSetup()
  local wagerRaw = UI.wagerBox and trim(safeCall(UI.wagerBox.GetText, UI.wagerBox)) or ""
  local capRaw = UI.capBox and trim(safeCall(UI.capBox.GetText, UI.capBox)) or ""
  local capVal = floor(tonumber(capRaw) or UI.DEFAULT_CAP)
  if capVal < 2 then capVal = 2 end
  if capVal > 100000 then capVal = 100000 end
  local wager = (wagerRaw ~= "") and wagerRaw or nil
  local openWager = (wager == nil)
  return wager, openWager, capVal
end

local function syncWagerHint()
  if not (UI.wagerBox and UI.wagerHint) then return end
  local txt = trim(safeCall(UI.wagerBox.GetText, UI.wagerBox))
  local focused = safeCall(UI.wagerBox.HasFocus, UI.wagerBox) == true
  if txt == "" and not focused then
    UI.wagerHint:Show()
  else
    UI.wagerHint:Hide()
  end
end

local function highlightPresets()
  if UI.presetBtns then
    local wRaw = UI.wagerBox and string.lower(trim(safeCall(UI.wagerBox.GetText, UI.wagerBox))) or ""
    for _, p in ipairs(UI.presetBtns) do
      local active = (wRaw == string.lower(p.spec.wager))
      applyBtnStyle(p.btn, active and STYLE.chipActive or STYLE.chipIdle, true)
    end
  end
  if UI.capPresetBtns then
    local cRaw = UI.capBox and trim(safeCall(UI.capBox.GetText, UI.capBox)) or ""
    for _, p in ipairs(UI.capPresetBtns) do
      local active = (cRaw == tostring(p.spec.cap))
      applyBtnStyle(p.btn, active and STYLE.chipActive or STYLE.chipIdle, true)
    end
  end
end

local function syncMuteButton()
  if not UI.muteBtn then return end
  local muted = isAudioMuted()
  UI.muteBtn.labelText:SetText(muted and "Muted" or "SFX")
  applyBtnStyle(UI.muteBtn, muted and STYLE.btnCrimson or STYLE.chipActive, true)
  local ui = deps()
  if ui and ui.tip then
    ui.tip(UI.muteBtn, muted and "Deathroll Sound: Muted" or "Deathroll Sound: On",
      muted and "Click to unmute Deathroll dice & coin sound effects." or "Click to mute Deathroll dice & coin sound effects.")
  end
end

function UI.toggleMute()
  local nextMuted = not isAudioMuted()
  UI._localMuted = nextMuted
  if type(ns) == "table" and ns.RpDeathrollAudio and type(ns.RpDeathrollAudio.setMuted) == "function" then
    pcall(ns.RpDeathrollAudio.setMuted, nextMuted)
  end
  syncMuteButton()
  return isAudioMuted()
end

function UI.applyPreset(key)
  local kLow = string.lower(tostring(key or ""))
  if kLow == "ask" then kLow = "open" end
  for _, spec in ipairs(UI.PRESETS) do
    if spec.key == kLow then
      if UI.wagerBox then UI.wagerBox:SetText(spec.wager) end
      syncWagerHint()
      highlightPresets()
      updatePotVisual(spec.wager, true)
      UI.refresh()
      return true
    end
  end
  return false
end

function UI.applyCapPreset(capVal)
  local c = clamp(floor(tonumber(capVal) or UI.DEFAULT_CAP), 2, 100000)
  if UI.capBox then UI.capBox:SetText(tostring(c)) end
  highlightPresets()
  UI.refresh(true)
  return true
end

local function formatChain(history, startMax)
  if type(history) ~= "table" or #history == 0 then
    return nil
  end
  local parts = {}
  if startMax then parts[#parts + 1] = tostring(floor(tonumber(startMax) or UI.DEFAULT_CAP)) end
  for _, h in ipairs(history) do
    parts[#parts + 1] = tostring(floor(tonumber(h.val) or 0))
  end
  return table.concat(parts, " -> ")
end

local function friendlyTargetShort()
  local _, _, rp, DR = deps()
  if not (rp and DR) then return nil end
  local t = safeCall(rp.target)
  if not t then return nil end
  local foe = safeCall(UnitCanAttack, "player", "target")
  if not isSecret(foe) and foe then return nil end
  local isSelf = safeCall(UnitIsUnit, "target", "player")
  if not isSecret(isSelf) and isSelf then return nil end
  return DR.short(t)
end

function UI.setStatus(msg)
  if UI.statusText then
    UI.statusText:SetText(msg or "Shift: Party/Raid   Alt: Emote   Esc: Close")
  end
end

-- -------------------------------------------------------------- UI actions --

local function resetPotHolderPose()
  UI._anim.potSlide = nil
  if UI.potHolder and UI.potStage then
    UI.potHolder:ClearAllPoints()
    UI.potHolder:SetPoint("TOP", UI.potStage, "TOP", 0, -6)
    safeCall(UI.potHolder.SetScale, UI.potHolder, 1)
    safeCall(UI.potHolder.SetAlpha, UI.potHolder, 1)
  end
  if UI.dimOverlay then UI.dimOverlay:Hide() end
end

function UI.doOfferOnly()
  local _, _, rp = deps()
  if not (rp and type(rp.sendGamble) == "function") then return end
  resetPotHolderPose()
  local wager, openWager, startMax = readSetup()
  local why = rp.sendGamble("", rp.shift(), rp.alt(), {
    forceAction = "offer_only",
    wager = wager,
    openWager = openWager,
    startMax = startMax,
  })
  if why then UI.setStatus(why) else UI.setStatus("Challenge sent! Roll or let them open.") end
  UI.refresh(true)
end

function UI.doOfferAndRoll()
  local _, _, rp = deps()
  if not (rp and type(rp.sendGamble) == "function") then return end
  resetPotHolderPose()
  local wager, openWager, startMax = readSetup()
  local why = rp.sendGamble("", rp.shift(), rp.alt(), {
    forceAction = "offer_roll",
    wager = wager,
    openWager = openWager,
    startMax = startMax,
  })
  if why then UI.setStatus(why) else UI.setStatus("Opening roll cast (1-" .. tostring(startMax) .. ")!") end
  UI.refresh(true)
end

function UI.doRoll()
  local _, _, rp, DR = deps()
  if not (rp and DR and type(rp.sendGamble) == "function") then return end
  local g = DR.game
  if not g or (g.state ~= "opening" and not (g.state == "active" and g.turn == "me")) then
    UI.setStatus("Wait for your turn or offer a new match.")
    return
  end
  local capNow = g.cap or g.startMax or UI.DEFAULT_CAP
  local why = rp.sendGamble("", rp.shift(), rp.alt(), { forceAction = "roll" })
  if why then
    UI.setStatus(why)
  else
    UI.setStatus("Rolling 1-" .. tostring(capNow) .. "...")
  end
  UI.refresh()
end

function UI.doNudge()
  local _, _, rp, DR = deps()
  if not (rp and DR and type(rp.sendGamble) == "function") then return end
  local g = DR.game
  if not (g and g.state == "active" and g.turn == "them") then return end
  local why = rp.sendGamble("", rp.shift(), rp.alt(), { forceAction = "nudge" })
  if why then UI.setStatus(why) else UI.setStatus("Nudged " .. tostring(g.opponent or "opponent") .. ".") end
  UI.refresh()
end

function UI.doReact()
  local _, _, rp, DR = deps()
  if not (rp and DR and type(rp.sendGamble) == "function") then return end
  local g = DR.game
  if not g or (g.state ~= "won" and g.state ~= "lost") then return end
  local act = g.state == "won" and "win" or "lose"
  local why = rp.sendGamble("", rp.shift(), rp.alt(), { forceAction = act })
  if why then UI.setStatus(why) else UI.setStatus(act == "win" and "Victory celebrated!" or "Paid up in style.") end
  resetPotHolderPose()
  UI.refresh()
end

function UI.doRematch()
  local _, _, rp, DR = deps()
  if not (rp and DR and type(rp.sendGamble) == "function") then return end
  resetPotHolderPose()
  local last = DR.lastMatch
  local wager, openWager, startMax = readSetup()
  local opp = friendlyTargetShort()
  if type(last) == "table" then
    if not opp and last.opponent then opp = last.opponent end
    if last.wager ~= nil then
      wager = last.wager
      openWager = false
    elseif last.openWager then
      wager = nil
      openWager = true
    end
    if last.startMax then startMax = last.startMax end
  end
  if UI.wagerBox then UI.wagerBox:SetText(wager or "") end
  if UI.capBox then UI.capBox:SetText(tostring(startMax)) end
  syncWagerHint()
  highlightPresets()
  local why = rp.sendGamble("", rp.shift(), rp.alt(), {
    forceAction = "rematch",
    opponent = opp,
    wager = wager,
    openWager = openWager,
    startMax = startMax,
  })
  if why then UI.setStatus(why) else UI.setStatus("Rematch offered!") end
  UI.refresh(true)
end

function UI.doReset()
  local _, _, _, DR = deps()
  stopAllAnimations(false)
  if DR and type(DR.reset) == "function" then
    DR.reset({ broadcast = true, clearRemote = true })
  end
  UI.setStatus("Table cleared.")
  UI.refresh()
end

-- --------------------------------------------------------------- refresh UI --

function UI.refresh(animateSlide)
  if not UI.frame then return end
  local _, _, _, DR = deps()
  local g = DR and DR.game or nil
  local rt = DR and DR.remoteTable or nil
  local setupWager, setupOpen, setupCap = readSetup()
  local targetShort = friendlyTargetShort()

  syncWagerHint()
  highlightPresets()
  syncMuteButton()

  if g then
    local cap = floor(tonumber(g.cap) or tonumber(g.startMax) or UI.DEFAULT_CAP)
    local opp = g.opponent or "challenger"
    local wagerLabel
    if g.wager and g.wager ~= "" then
      wagerLabel = "Wager: " .. g.wager
    elseif g.openWager then
      wagerLabel = "Wager: Open (they pick)"
    else
      wagerLabel = "Wager: Friendly"
    end
    UI.wagerPillText:SetText(wagerLabel)
    UI.targetText:SetText(g.opponent and ("Opponent: " .. g.opponent) or "Open Table (first roller joins)")
    updatePotVisual(g.wager or "", false)

    local chain = formatChain(g.history, g.startMax)
    UI.chainText:SetText(chain and ("Chain: " .. chain) or ("Start: 1-" .. tostring(g.startMax) .. " (awaiting opening roll)"))

    if g.state == "won" then
      local pot = (g.wager and g.wager ~= "") and (" (+" .. g.wager .. ")") or ""
      UI.turnText:SetText("YOU WIN!" .. pot)
      UI.turnText:SetTextColor(STYLE.emeraldText[1], STYLE.emeraldText[2], STYLE.emeraldText[3])
      if not UI.animating then
        local lastV = g.lastRoll and g.lastRoll.val or 1
        local lastC = g.lastRoll and g.lastRoll.cap or 2
        setTilesDisplay(lastV, lastC, STYLE.emeraldText, { 0.40, 0.94, 0.54, 1.0 }, 1, animateSlide)
      end
    elseif g.state == "lost" then
      UI.turnText:SetText("BUST - ROLLED 1")
      UI.turnText:SetTextColor(STYLE.crimsonText[1], STYLE.crimsonText[2], STYLE.crimsonText[3])
      if not UI.animating then
        local lastC = g.lastRoll and g.lastRoll.cap or cap
        setTilesDisplay(1, lastC, STYLE.crimsonText, { 0.96, 0.36, 0.30, 1.0 }, 1, animateSlide)
      end
    elseif g.state == "opening" or g.turn == "me" then
      UI.turnText:SetText("YOUR TURN - Roll 1-" .. tostring(cap))
      local tc = cap == 2 and STYLE.coinText or (cap <= 20 and STYLE.amberText or STYLE.goldText)
      UI.turnText:SetTextColor(tc[1], tc[2], tc[3])
      if not UI.animating then
        local disp = g.lastRoll and g.lastRoll.val or cap
        local cText, cEdge = diceColorFor(g.lastRoll and g.lastRoll.val, cap, false, false)
        setTilesDisplay(disp, cap, cText, cEdge, UI.tileCountForCap(cap), animateSlide)
      end
    else
      UI.turnText:SetText("Waiting on " .. opp .. " (1-" .. tostring(cap) .. ")...")
      UI.turnText:SetTextColor(STYLE.ivoryText[1], STYLE.ivoryText[2], STYLE.ivoryText[3])
      if not UI.animating then
        local disp = g.lastRoll and g.lastRoll.val or cap
        local cText, cEdge = diceColorFor(g.lastRoll and g.lastRoll.val or cap, cap, false, false)
        setTilesDisplay(disp, cap, cText, cEdge, UI.tileCountForCap(cap), animateSlide)
      end
    end

    local myTurn = (g.state == "opening" or (g.state == "active" and g.turn == "me"))
    local theirTurn = (g.state == "active" and g.turn == "them")
    local ended = (g.state == "won" or g.state == "lost")

    UI.rollBtn.labelText:SetText("Roll 1-" .. tostring(cap))
    setBtnEnabled(UI.rollBtn, myTurn, myTurn and STYLE.btnHero or STYLE.btnBronze)
    setBtnEnabled(UI.offerBtn, true, STYLE.btnGold)
    setBtnEnabled(UI.offerRollBtn, true, STYLE.btnGold)
    setBtnEnabled(UI.nudgeBtn, theirTurn, STYLE.btnBronze)
    if g.state == "won" then
      UI.reactBtn.labelText:SetText("Celebrate")
      setBtnEnabled(UI.reactBtn, true, STYLE.btnEmerald)
    elseif g.state == "lost" then
      UI.reactBtn.labelText:SetText("Pay Up")
      setBtnEnabled(UI.reactBtn, true, STYLE.btnCrimson)
    else
      UI.reactBtn.labelText:SetText("Celebrate")
      setBtnEnabled(UI.reactBtn, false, STYLE.btnBronze)
    end
    setBtnEnabled(UI.rematchBtn, ended or (DR.lastMatch ~= nil), STYLE.btnBronze)
    setBtnEnabled(UI.resetBtn, true, STYLE.btnBronze)
    ensureUpdate()
    return
  end

  -- Idle locally: check live peer addon sync table!
  if type(rt) == "table" then
    local last = rt.lastRoll
    updatePotVisual(rt.wager or "", false)
    if last then
      local tail = last.val == 1 and " (OUT!)" or ""
      UI.turnText:SetText("Watching: " .. tostring(last.who) .. " rolled " .. tostring(last.val) .. " (1-" .. tostring(last.cap) .. ")" .. tail)
      local tc = last.val == 1 and STYLE.crimsonText or STYLE.goldText
      UI.turnText:SetTextColor(tc[1], tc[2], tc[3])
      if not UI.animating then
        local dc, de = diceColorFor(last.val, last.cap, last.val == 1, false)
        setTilesDisplay(last.val, last.cap, dc, de, UI.tileCountForCap(last.val), animateSlide)
      end
    else
      local wStr = rt.wager and (" " .. rt.wager) or " open wager"
      UI.turnText:SetText("Watching: " .. tostring(rt.starter) .. " offered" .. wStr .. " (1-" .. tostring(rt.startMax) .. ")")
      UI.turnText:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
      if not UI.animating then
        setTilesDisplay(rt.startMax, rt.startMax, STYLE.goldText, STYLE.dieEdge, UI.tileCountForCap(rt.startMax), animateSlide)
      end
    end
    local wLabel = rt.wager and ("Live Sync: " .. rt.wager) or "Live Sync: Open wager"
    UI.wagerPillText:SetText(wLabel)
    UI.targetText:SetText(targetShort and ("Target: " .. targetShort) or ("Peer table (" .. tostring(rt.dist or "LIVE") .. ")"))
    local chain = formatChain(rt.history, rt.startMax)
    UI.chainText:SetText(chain and ("Chain: " .. chain) or "Watching live guild/party Deathroll...")
  else
    UI.turnText:SetText("Ready for a Deathroll")
    UI.turnText:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
    updatePotVisual(setupWager or "", false)
    if not UI.animating then
      setTilesDisplay(setupCap, setupCap, STYLE.goldText, STYLE.dieEdge, UI.tileCountForCap(setupCap), animateSlide)
    end
    UI.wagerPillText:SetText(setupOpen and "Wager: Open (they pick)" or ("Wager: " .. tostring(setupWager)))
    UI.targetText:SetText(targetShort and ("Target: " .. targetShort) or "Open Table (target a player)")
    UI.chainText:SetText("Click Offer Game or Offer & Roll to begin.")
  end

  UI.rollBtn.labelText:SetText("Roll 1-" .. tostring(setupCap))
  setBtnEnabled(UI.rollBtn, false, STYLE.btnBronze)
  setBtnEnabled(UI.offerBtn, true, STYLE.btnGold)
  setBtnEnabled(UI.offerRollBtn, true, STYLE.btnHero)
  setBtnEnabled(UI.nudgeBtn, false, STYLE.btnBronze)
  UI.reactBtn.labelText:SetText("Celebrate")
  setBtnEnabled(UI.reactBtn, false, STYLE.btnBronze)
  setBtnEnabled(UI.rematchBtn, DR and DR.lastMatch ~= nil, STYLE.btnBronze)
  setBtnEnabled(UI.resetBtn, true, STYLE.btnBronze)
  ensureUpdate()
end

-- ------------------------------------------------------------ build window --

function UI.make()
  if UI.frame ~= nil then return UI.frame or nil end
  local ui, x, rp = deps()
  if not (ui and type(ui.makeChrome) == "function") then return nil end

  local win = ui.makeChrome("RpDeathrollUI", "Tavern Deathroll", UI.W, UI.H)
  UI.frame = win or false
  if not win then return nil end
  UI._baseScale = (win.GetScale and safeCall(win.GetScale, win)) or 1
  if ui.addDropShadow then ui.addDropShadow(win, { pad = 28, oy = -4, alpha = 0.65 }) end
  -- Hand-painted Classic Warcraft Tavern Table 4-piece art skin (Bg, Crest, TopSign, Dangle)
  local bgWrap = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  bgWrap:SetPoint("TOPLEFT", win, "TOPLEFT", -14, 16)
  bgWrap:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", 14, -14)
  if bgWrap.EnableMouse then bgWrap:EnableMouse(false) end
  local baseLvl = (win.GetFrameLevel and safeCall(win.GetFrameLevel, win)) or 20
  if bgWrap.SetFrameLevel then safeCall(bgWrap.SetFrameLevel, bgWrap, max(1, baseLvl - 1)) end
  local bgTex = bgWrap:CreateTexture(nil, "BACKGROUND", nil, -7)
  bgTex:SetAllPoints(bgWrap)
  bgTex:SetTexture(UI.BG_TEX)
  UI.bgWrap, UI.bgTex = bgWrap, bgTex

  local crestWrap = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  crestWrap:SetSize(56, 56)
  crestWrap:SetPoint("TOPLEFT", win, "TOPLEFT", -26, 28)
  if crestWrap.EnableMouse then crestWrap:EnableMouse(false) end
  if crestWrap.SetFrameLevel then safeCall(crestWrap.SetFrameLevel, crestWrap, baseLvl + 8) end
  local crestTex = crestWrap:CreateTexture(nil, "OVERLAY")
  crestTex:SetAllPoints(crestWrap)
  crestTex:SetTexture(UI.CREST_TEX)
  UI.crestWrap, UI.crestTex = crestWrap, crestTex

  local topSignWrap = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  topSignWrap:SetSize(216, 108)
  topSignWrap:SetPoint("BOTTOM", win, "TOP", 0, 2)
  if topSignWrap.EnableMouse then topSignWrap:EnableMouse(false) end
  if topSignWrap.SetFrameLevel then safeCall(topSignWrap.SetFrameLevel, topSignWrap, baseLvl + 7) end
  local topSignTex = topSignWrap:CreateTexture(nil, "OVERLAY")
  topSignTex:SetAllPoints(topSignWrap)
  topSignTex:SetTexture(UI.SIGN_TEX)
  UI.topSignWrap, UI.topSignTex = topSignWrap, topSignTex

  local dangleWrap = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  dangleWrap:SetSize(78, 78)
  dangleWrap:SetPoint("TOPRIGHT", win, "TOPRIGHT", 30, 14)
  if dangleWrap.EnableMouse then dangleWrap:EnableMouse(false) end
  if dangleWrap.SetFrameLevel then safeCall(dangleWrap.SetFrameLevel, dangleWrap, baseLvl + 8) end
  local dangleTex = dangleWrap:CreateTexture(nil, "OVERLAY")
  dangleTex:SetAllPoints(dangleWrap)
  dangleTex:SetTexture(UI.DANGLE_TEX)
  UI.dangleWrap, UI.dangleTex = dangleWrap, dangleTex
  ui.closeOnEscape(win, true)

  local pg = (rp and type(rp.page) == "function") and rp.page(win) or win
  UI.page = pg

  -- Header Mute Toggle Button (cleanly clear of centered title & CloseButton)
  local muteBtn = makeBtn(win, UI.W - 82, -4, 44, 18, "SFX", STYLE.chipActive, UI.toggleMute,
    "Deathroll Sound: On", "Click to mute Deathroll dice & coin sound effects.", "pill", false)
  UI.muteBtn = muteBtn

  -- Solid obsidian interior frame with antique-gold inner trim
  local body = x and x.newFrame("Frame", nil, pg) or CreateFrame("Frame", nil, pg)
  body:SetPoint("TOPLEFT", pg, "TOPLEFT", 6, -26)
  body:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", -6, 6)
  paintPlate(body, STYLE.panelFill, STYLE.panelEdge, -8)
  UI.body = body

  -- 1. Top Live Dice & Wager Pot Arena Card (344 x 162 at y = -30)
  local arena = x and x.newFrame("Frame", nil, pg) or CreateFrame("Frame", nil, pg)
  arena:SetSize(344, 162)
  arena:SetPoint("TOPLEFT", pg, "TOPLEFT", 12, -30)
  paintPlate(arena, STYLE.arenaFill, STYLE.arenaEdge, -6)
  addCornerPips(arena, { 0.94, 0.76, 0.34, 1.0 })
  UI.arena = arena

  -- Dedicated OnUpdate host (attached ONLY while animating or active turn/tense pulse -> 0 idle CPU)
  local animHost = x and x.newFrame("Frame", nil, arena) or CreateFrame("Frame", nil, arena)
  animHost:SetSize(1, 1)
  animHost:SetPoint("TOPLEFT", arena, "TOPLEFT", 0, 0)
  UI.animHost = animHost

  -- Arena Turn / Outcome Banner (top strip inside arena: y = -8..-28)
  local turnText = arena:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  turnText:SetPoint("TOPLEFT", arena, "TOPLEFT", 10, -8)
  turnText:SetSize(324, 20)
  turnText:SetJustifyH("CENTER")
  turnText:SetJustifyV("MIDDLE")
  safeCall(turnText.SetWordWrap, turnText, false)
  turnText:SetText("Ready for a Deathroll")
  turnText:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
  UI.turnText = turnText

  -- 1A. Recessed Visual Dice Well (220 x 94 at x = 10, y = -32)
  local diceWell = x and x.newFrame("Frame", nil, arena) or CreateFrame("Frame", nil, arena)
  diceWell:SetSize(220, 94)
  diceWell:SetPoint("TOPLEFT", arena, "TOPLEFT", 10, -32)
  UI.wellBg, UI.wellEdges = paintPlate(diceWell, STYLE.wellFill, STYLE.wellEdge, -5)
  addCornerPips(diceWell, { 0.96, 0.78, 0.34, 1.0 })
  UI.diceWell = diceWell
  UI.dieFrame = diceWell

  -- Atmosphere & Payoff FX layers inside diceWell (nil-safe ADD blend)
  local raysTex = diceWell:CreateTexture(nil, "BACKGROUND", nil, -3)
  raysTex:SetSize(124, 124)
  raysTex:SetPoint("CENTER", diceWell, "CENTER", 0, 6)
  setAdditiveTex(raysTex, "FavorRays.tga")
  UI.raysTex = raysTex

  local shockRingA = diceWell:CreateTexture(nil, "ARTWORK", nil, -2)
  shockRingA:SetSize(64, 64)
  shockRingA:SetPoint("CENTER", diceWell, "CENTER", 0, 6)
  setAdditiveTex(shockRingA, "FavorRing.tga")
  UI.shockRingA = shockRingA

  local shockRingB = diceWell:CreateTexture(nil, "ARTWORK", nil, -2)
  shockRingB:SetSize(64, 64)
  shockRingB:SetPoint("CENTER", diceWell, "CENTER", 0, 6)
  setAdditiveTex(shockRingB, "FavorRing.tga")
  UI.shockRingB = shockRingB

  local emberTex = diceWell:CreateTexture(nil, "ARTWORK", nil, -1)
  emberTex:SetSize(92, 92)
  emberTex:SetPoint("CENTER", diceWell, "CENTER", 0, 6)
  setAdditiveTex(emberTex, "JuiceEmberBurst.tga")
  UI.emberTex = emberTex

  local dimOverlay = diceWell:CreateTexture(nil, "ARTWORK", nil, 0)
  dimOverlay:SetPoint("TOPLEFT", diceWell, "TOPLEFT", 1, -1)
  dimOverlay:SetPoint("BOTTOMRIGHT", diceWell, "BOTTOMRIGHT", -1, 1)
  paintTex(dimOverlay, { 0.16, 0.02, 0.02, 0.24 })
  dimOverlay:Hide()
  UI.dimOverlay = dimOverlay

  UI.sparks = {}
  for i, cfg in ipairs(SPARK_PRESETS) do
    local sp = diceWell:CreateTexture(nil, "OVERLAY")
    sp:SetSize(cfg.size, cfg.size)
    sp:SetPoint("CENTER", diceWell, "CENTER", cfg.x0, -24)
    setAdditiveTex(sp, "FavorTwinkle.tga")
    safeCall(sp.SetVertexColor, sp, 1.0, 0.90, 0.42, 1)
    UI.sparks[i] = sp
  end

  -- 4 Obsidian & Carved Antique-Gold Visual Dice Tiles
  UI.diceTiles = {}
  for i = 1, 4 do
    local tile = x and x.newFrame("Frame", nil, diceWell) or CreateFrame("Frame", nil, diceWell)
    tile:SetSize(48, 58)
    local glow = tile:CreateTexture(nil, "BACKGROUND", nil, -4)
    glow:SetSize(78, 78)
    glow:SetPoint("CENTER", tile, "CENTER", 0, 0)
    setAdditiveTex(glow, "FavorGlow.tga")
    tile.glow = glow

    local ring = tile:CreateTexture(nil, "BACKGROUND", nil, -3)
    ring:SetSize(64, 64)
    ring:SetPoint("CENTER", tile, "CENTER", 0, 0)
    setAdditiveTex(ring, "FavorRing.tga")
    tile.ring = ring

    tile.bg, tile.edges = paintPlate(tile, STYLE.tileFill, STYLE.dieEdge, -2)

    -- Carved recessed inner bevel & shadow strips
    local innerTop = tile:CreateTexture(nil, "ARTWORK")
    innerTop:SetPoint("TOPLEFT", tile, "TOPLEFT", 2, -2)
    innerTop:SetPoint("TOPRIGHT", tile, "TOPRIGHT", -2, -2)
    innerTop:SetHeight(4)
    paintTex(innerTop, STYLE.tileShadow)
    tile.innerTop = innerTop

    local innerBot = tile:CreateTexture(nil, "ARTWORK")
    innerBot:SetPoint("BOTTOMLEFT", tile, "BOTTOMLEFT", 2, 2)
    innerBot:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", -2, 2)
    innerBot:SetHeight(3)
    paintTex(innerBot, STYLE.tileBevel)
    tile.innerBot = innerBot

    tile.pips = addCornerPips(tile, { 0.96, 0.78, 0.36, 1.0 }, 2)

    local digit = tile:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    setTileFont(digit, 28)
    digit:SetPoint("CENTER", tile, "CENTER", 0, 0)
    digit:SetJustifyH("CENTER")
    digit:SetText("0")
    digit:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
    safeCall(digit.SetShadowOffset, digit, 1, -1)
    safeCall(digit.SetShadowColor, digit, 0, 0, 0, 0.95)
    tile.digit = digit

    UI.diceTiles[i] = tile
  end

  -- Hidden numeric mirror FontString for crisp programmatic readout
  local diceNum = diceWell:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
  diceNum:SetPoint("CENTER", diceWell, "CENTER", 0, 6)
  diceNum:SetText(tostring(UI.DEFAULT_CAP))
  diceNum:Hide()
  UI.diceNum = diceNum

  local diceRange = diceWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  diceRange:SetPoint("BOTTOM", diceWell, "BOTTOM", 0, 3)
  diceRange:SetSize(208, 12)
  diceRange:SetJustifyH("CENTER")
  diceRange:SetText("1-" .. tostring(UI.DEFAULT_CAP))
  diceRange:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
  UI.diceRange = diceRange

  -- 1B. Wager Coin-Stack Pot Stage (98 x 94 at x = 236, y = -32)
  local potStage = x and x.newFrame("Frame", nil, arena) or CreateFrame("Frame", nil, arena)
  potStage:SetSize(98, 94)
  potStage:SetPoint("TOPLEFT", arena, "TOPLEFT", 236, -32)
  UI.potBg, UI.potEdges = paintPlate(potStage, STYLE.potFill, STYLE.potEdge, -5)
  addCornerPips(potStage, { 0.88, 0.70, 0.30, 1.0 }, 2)
  UI.potStage = potStage

  local potHolder = x and x.newFrame("Frame", nil, potStage) or CreateFrame("Frame", nil, potStage)
  potHolder:SetSize(60, 60)
  potHolder:SetPoint("TOP", potStage, "TOP", 0, -6)
  UI.potHolder = potHolder

  local potGlow = potHolder:CreateTexture(nil, "BACKGROUND", nil, -2)
  potGlow:SetSize(82, 82)
  potGlow:SetPoint("CENTER", potHolder, "CENTER", 0, 0)
  setAdditiveTex(potGlow, "FavorGlow.tga")
  UI.potGlow = potGlow

  -- Empty muted brass tray shown when wager is blank / Open Wager
  local potTray = x and x.newFrame("Frame", nil, potHolder) or CreateFrame("Frame", nil, potHolder)
  potTray:SetSize(46, 32)
  potTray:SetPoint("CENTER", potHolder, "CENTER", 0, -2)
  paintPlate(potTray, { 0.08, 0.062, 0.042, 0.90 }, { 0.56, 0.44, 0.24, 0.85 }, -1)
  local trayText = potTray:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  trayText:SetPoint("CENTER", potTray, "CENTER", 0, 0)
  trayText:SetText("OPEN")
  trayText:SetTextColor(0.76, 0.66, 0.44)
  UI.potTray = potTray

  local potTex = potHolder:CreateTexture(nil, "ARTWORK")
  potTex:SetSize(56, 56)
  potTex:SetPoint("CENTER", potHolder, "CENTER", 0, 0)
  potTex:Hide()
  UI.potTex = potTex

  UI.potSparks = {}
  for i = 1, 4 do
    local sp = potHolder:CreateTexture(nil, "OVERLAY")
    sp:SetSize(13, 13)
    sp:SetPoint("CENTER", potHolder, "CENTER", 0, 0)
    setAdditiveTex(sp, "FavorTwinkle.tga")
    safeCall(sp.SetVertexColor, sp, 1.0, 0.90, 0.42, 1)
    UI.potSparks[i] = sp
  end

  local potLabel = potStage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  potLabel:SetPoint("BOTTOM", potStage, "BOTTOM", 0, 14)
  potLabel:SetSize(92, 14)
  potLabel:SetJustifyH("CENTER")
  safeCall(potLabel.SetWordWrap, potLabel, false)
  potLabel:SetText("Open Wager")
  potLabel:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
  UI.potLabel = potLabel

  local potMatchText = potStage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  potMatchText:SetPoint("BOTTOM", potStage, "BOTTOM", 0, 2)
  potMatchText:SetSize(92, 12)
  potMatchText:SetJustifyH("CENTER")
  safeCall(potMatchText.SetWordWrap, potMatchText, false)
  potMatchText:SetText("Muted Tray")
  potMatchText:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
  UI.potMatchText = potMatchText

  -- 1C. Target, Wager Summary & Live Roll Chain Strip (y = -130..-160)
  local targetText = arena:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  targetText:SetPoint("TOPLEFT", arena, "TOPLEFT", 10, -130)
  targetText:SetSize(160, 14)
  targetText:SetJustifyH("LEFT")
  safeCall(targetText.SetWordWrap, targetText, false)
  targetText:SetText("Open Table (target a player)")
  targetText:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
  UI.targetText = targetText

  local wagerPill = x and x.newFrame("Frame", nil, arena) or CreateFrame("Frame", nil, arena)
  wagerPill:SetSize(160, 14)
  wagerPill:SetPoint("TOPLEFT", arena, "TOPLEFT", 174, -130)
  paintPlate(wagerPill, STYLE.pillFill, STYLE.pillEdge, -4)
  local wagerPillText = wagerPill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  wagerPillText:SetPoint("RIGHT", wagerPill, "RIGHT", -5, 0)
  wagerPillText:SetWidth(150)
  wagerPillText:SetJustifyH("RIGHT")
  safeCall(wagerPillText.SetWordWrap, wagerPillText, false)
  wagerPillText:SetText("Wager: Open (they pick)")
  wagerPillText:SetTextColor(STYLE.ivoryText[1], STYLE.ivoryText[2], STYLE.ivoryText[3])
  UI.wagerPill = wagerPill
  UI.wagerPillText = wagerPillText

  local chainText = arena:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  chainText:SetPoint("TOPLEFT", arena, "TOPLEFT", 10, -146)
  chainText:SetSize(324, 14)
  chainText:SetJustifyH("LEFT")
  safeCall(chainText.SetWordWrap, chainText, false)
  chainText:SetText("Click Offer Game or Offer & Roll to begin.")
  chainText:SetTextColor(STYLE.ivoryText[1], STYLE.ivoryText[2], STYLE.ivoryText[3])
  UI.chainText = chainText

  -- 2. Wager & Cap Setup Card (344 x 134 at y = -198)
  local setupCard = x and x.newFrame("Frame", nil, pg) or CreateFrame("Frame", nil, pg)
  setupCard:SetSize(344, 134)
  setupCard:SetPoint("TOPLEFT", pg, "TOPLEFT", 12, -198)
  paintPlate(setupCard, STYLE.setupFill, STYLE.setupEdge, -6)
  UI.setupCard = setupCard

  local wagerLabel = setupCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  wagerLabel:SetPoint("TOPLEFT", setupCard, "TOPLEFT", 8, -12)
  wagerLabel:SetText("Wager")
  wagerLabel:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])

  local wagerBox = ui.inputBox(setupCard, 52, -9, 284, 24,
    "Enter gold/silver/copper stakes (e.g. 50s, 1g 50s, 5g), or leave blank for Open Wager.", "Wager")
  if wagerBox then
    wagerBox:SetText("")
    local wagerHint = wagerBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    wagerHint:SetPoint("LEFT", wagerBox, "LEFT", 6, 0)
    wagerHint:SetWidth(270)
    wagerHint:SetJustifyH("LEFT")
    safeCall(wagerHint.SetWordWrap, wagerHint, false)
    wagerHint:SetText("Blank = let them name wager")
    wagerHint:SetTextColor(0.68, 0.64, 0.56)
    UI.wagerHint = wagerHint
    wagerBox:SetScript("OnTextChanged", function()
      syncWagerHint()
      highlightPresets()
      updatePotVisual(trim(safeCall(wagerBox.GetText, wagerBox)), true)
      UI.refresh()
    end)
    wagerBox:SetScript("OnEditFocusGained", function() syncWagerHint() end)
    wagerBox:SetScript("OnEditFocusLost", function() syncWagerHint() end)
    wagerBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  end
  UI.wagerBox = wagerBox

  -- 10 Quick Wager Preset Chips in 2 tidy 5-chip rows (x = 9..335, y = -34..-86)
  UI.presetBtns = {}
  for i, spec in ipairs(UI.PRESETS) do
    local col = (i - 1) % 5
    local row = floor((i - 1) / 5)
    local px = 9 + col * 66
    local py = (row == 0) and -34 or -62
    local chip = makeBtn(setupCard, px, py, 62, 24, spec.label, STYLE.chipIdle, function()
      UI.applyPreset(spec.key)
    end, "Wager: " .. spec.label, spec.tip, "pill", false)
    UI.presetBtns[i] = { key = spec.key, spec = spec, btn = chip }
  end

  local setupRule = setupCard:CreateTexture(nil, "ARTWORK")
  setupRule:SetPoint("TOPLEFT", setupCard, "TOPLEFT", 9, -90)
  setupRule:SetPoint("TOPRIGHT", setupCard, "TOPRIGHT", -9, -90)
  setupRule:SetHeight(1)
  paintTex(setupRule, { 0.54, 0.40, 0.20, 0.75 })

  -- Roll Cap Input + Quick Cap Chips (100 / 500 / 1000)
  local capLabel = setupCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  capLabel:SetPoint("TOPLEFT", setupCard, "TOPLEFT", 8, -102)
  capLabel:SetText("Cap")
  capLabel:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])

  local capBox = ui.inputBox(setupCard, 44, -99, 74, 6,
    "Starting roll range (default 500 for 1-500). Click 100/500/1000 or type any cap.", "Starting Cap")
  if capBox then
    safeCall(capBox.SetNumeric, capBox, true)
    capBox:SetText(tostring(UI.DEFAULT_CAP))
    capBox:SetScript("OnTextChanged", function()
      highlightPresets()
      UI.refresh(true)
    end)
    capBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  end
  UI.capBox = capBox

  UI.capPresetBtns = {}
  for i, spec in ipairs(UI.CAP_PRESETS) do
    local px = 132 + (i - 1) * 70
    local chip = makeBtn(setupCard, px, -97, 64, 24, spec.label, STYLE.chipIdle, function()
      UI.applyCapPreset(spec.cap)
    end, "Roll Cap: 1-" .. spec.label, spec.tip, "pill", false)
    UI.capPresetBtns[i] = { key = spec.key, spec = spec, btn = chip }
  end

  -- 3. One-Click RP Action Buttons (2 clean rows, zero overlap)
  UI.offerBtn = makeBtn(pg, 12, -338, 104, 30, "Offer Game", STYLE.btnGold, UI.doOfferOnly,
    "Offer Game", "Send your 13-voice Deathroll challenge and rules without rolling yet.", "button", false)
  UI.offerRollBtn = makeBtn(pg, 122, -338, 108, 30, "Offer & Roll", STYLE.btnHero, UI.doOfferAndRoll,
    "Offer & Roll", "Send your Deathroll challenge and immediately cast the opening roll.", "button", false)
  UI.rollBtn = makeBtn(pg, 236, -338, 120, 30, "Roll 1-" .. tostring(UI.DEFAULT_CAP), STYLE.btnHero, UI.doRoll,
    "Roll", "Speak a stakes-aware Deathroll line and cast RandomRoll(1, cap).", "button", true)

  -- Pulsing antique-gold overlay border for Roll button when it is your turn
  if UI.rollBtn then
    local _, pEdges = paintPlate(UI.rollBtn, { 0, 0, 0, 0 }, { 1.00, 0.86, 0.36, 0.0 }, 2)
    for _, e in ipairs(pEdges) do e:Hide() end
    UI.rollPulseEdges = pEdges
  end

  UI.nudgeBtn = makeBtn(pg, 12, -374, 78, 26, "Nudge", STYLE.btnBronze, UI.doNudge,
    "Nudge Opponent", "Playfully remind your opponent to cast their roll.", "button", false)
  UI.reactBtn = makeBtn(pg, 96, -374, 94, 26, "Celebrate", STYLE.btnEmerald, UI.doReact,
    "Celebrate / Pay Up", "Speak your victory celebration or defeat reaction and close out the match.", "button", false)
  UI.rematchBtn = makeBtn(pg, 196, -374, 82, 26, "Rematch", STYLE.btnBronze, UI.doRematch,
    "Offer Rematch", "Invite your last opponent for another Deathroll at the same stakes.", "button", false)
  UI.resetBtn = makeBtn(pg, 284, -374, 72, 26, "Reset", STYLE.btnBronze, UI.doReset,
    "Reset Table", "Clear the active match and live sync display.", "button", false)

  local statusText = pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  statusText:SetPoint("TOPLEFT", pg, "TOPLEFT", 14, -408)
  statusText:SetSize(340, 14)
  statusText:SetJustifyH("LEFT")
  safeCall(statusText.SetWordWrap, statusText, false)
  statusText:SetText("Shift: Party/Raid   Alt: Emote   Esc: Close")
  statusText:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
  UI.statusText = statusText

  -- Lightweight target refresh ONLY while window is shown; audio hooks & clean OnUpdate teardown
  local tgtEv = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  tgtEv:SetScript("OnEvent", function()
    if UI.frame and UI.frame:IsShown() then UI.refresh() end
  end)
  win:HookScript("OnShow", function()
    safeCall(tgtEv.RegisterEvent, tgtEv, "PLAYER_TARGET_CHANGED")
    playDrSound("open", {})
    UI._anim.open = { t = 0, dur = UI.OPEN_DUR }
    safeCall(win.SetAlpha, win, 0)
    safeCall(win.SetScale, win, (UI._baseScale or 1) * 0.88)
    UI.refresh()
    ensureUpdate()
  end)
  win:HookScript("OnHide", function()
    stopAllAnimations(false)
    safeCall(tgtEv.UnregisterEvent, tgtEv, "PLAYER_TARGET_CHANGED")
    playDrSound("close", {})
  end)

  UI.refresh()
  return win
end

function UI.open()
  local win = UI.make()
  if not win then return false end
  if not win:IsShown() then
    win:Show()
  else
    UI.refresh()
  end
  return true
end

function UI.close()
  if UI.frame and UI.frame:IsShown() then
    UI.frame:Hide()
  else
    stopAllAnimations(false)
  end
  return true
end

function UI.toggle()
  if UI.frame and UI.frame:IsShown() then
    return UI.close()
  end
  return UI.open()
end

-- Subscribe to RpDeathroll state & live addon sync updates!
do
  local _, _, _, DR = deps()
  if DR and type(DR.listen) == "function" then
    DR.listen(function(event, payload)
      if event == "roll" and type(payload) == "table" and type(payload.roll) == "table" then
        if payload.isAccept then
          playDrSound("accept", { opponent = payload.roll.who, wager = payload.game and payload.game.wager or nil })
          UI.triggerPotMatched()
        end
        UI.refresh()
        UI.animateRoll(payload.roll.val, payload.roll.cap, payload.roll.who, payload.isLoss, payload.isWin)
      elseif event == "peer_roll" and type(payload) == "table" then
        UI.refresh()
        UI.animateRoll(payload.val, payload.cap, payload.roller, payload.isLoss, false)
      elseif event == "peer_offer" or event == "peer_reset" or event == "start" or event == "offer" or event == "reset" or event == "expired" then
        if event == "reset" or event == "start" then resetPotHolderPose() end
        UI.refresh(true)
      end
    end)
  end
end

return UI
