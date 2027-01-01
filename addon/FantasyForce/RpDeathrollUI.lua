-- FantasyForce Tavern Deathroll Table UI (RpDeathrollUI.lua):
-- Hand-painted Classic Warcraft Tavern Deathroll Table opened from Gamble on the Talk Pie
-- or /rp gamble ui (or bare /rp gamble when idle). Features:
--   - Full-interior hand-painted Warcraft Tavern Gambling Tabletop (RpDrTableStage.tga)
--     nested inside the 4-piece tavern frame (RpDrBg, RpDrCrest, RpDrTopSign, RpDrDangle)
--   - Ornate riveted ironwood & antique-brass Mechanical Roller Housing (RpDrRollerFrame.tga)
--     holding 1-4 Faceted Polished Volcanic Obsidian Spinners (RpDrTile.tga) with glossy
--     candlelight reflections, diagonal lock-in specular flash, and smooth inward centering
--   - Large physically seated 10-Tier Bounty Coin Stack on the tabletop's inlaid brass circle
--     with grounded contact shadow, warm tabletop glow, spring pop-in, Pot Matched! shimmer,
--     and directional win/lose pot slide
--   - Compact utility bar + collapsible Wager & Starting Cap Drawer (hidden by default)
--   - Big full-RP-art Hero Roll Button (RpDrRollBtn.tga) straddling the bottom center rim
--     with context-smart label (OFFER / ACCEPT / ROLL 1-cap / WAITING... / REMATCH)
--   - Single lightweight idle-pausing OnUpdate (0 idle CPU), 12 nil-safe audio cues,
--     zero UISpecialFrames writes, zero Blizzard frame/global hooks, 100% combat-safe,
--     pure 7-bit ASCII, plain Lua 5.1.

local _, ns = ...
local UI = (type(ns) == "table" and ns.rpDeathrollUI) or {}
if type(ns) == "table" then ns.rpDeathrollUI = UI end

local type, ipairs, pairs, tostring, tonumber, pcall = type, ipairs, pairs, tostring, tonumber, pcall
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local sin, cos, pi = math.sin, math.cos, math.pi

UI.W = 388
UI.H = 468
UI.DEFAULT_CAP = 500
UI.OPEN_DUR = 0.22
UI.WINDUP_DUR = 0.10
UI.DIGIT_LOCK_DUR = 0.14
UI.DIGIT_FINAL_TENSE_DUR = 0.24
UI.ANIM_STEP = 0.038
UI.LAYOUT_DUR = 0.22
UI.WIN_DUR = 1.60
UI.BUST_DUR = 1.15

UI.MEDIA_BASE = "Interface\\AddOns\\FantasyForce\\Media\\"
UI.BG_TEX = UI.MEDIA_BASE .. "RpDrBg"
UI.CREST_TEX = UI.MEDIA_BASE .. "RpDrCrest"
UI.SIGN_TEX = UI.MEDIA_BASE .. "RpDrTopSign"
UI.DANGLE_TEX = UI.MEDIA_BASE .. "RpDrDangle"
UI.TABLE_STAGE_TEX = UI.MEDIA_BASE .. "RpDrTableStage"
UI.ROLLER_FRAME_TEX = UI.MEDIA_BASE .. "RpDrRollerFrame"
UI.TILE_TEX = UI.MEDIA_BASE .. "RpDrTile"
UI.ROLL_BTN_TEX = UI.MEDIA_BASE .. "RpDrRollBtn"
UI.STATUS_RIBBON_TEX = UI.MEDIA_BASE .. "RpDrStatusRibbon"
UI.BOUNTY_PLAQUE_TEX = UI.MEDIA_BASE .. "RpDrBountyPlaque"
UI.OUTCOME_STAMP_TEX = UI.MEDIA_BASE .. "RpDrOutcomeStamp"
UI.COIN_SPRITE_TEX = UI.MEDIA_BASE .. "RpDrCoinSprite"
UI.RULE_ROLL_TEX = UI.MEDIA_BASE .. "RpDrRuleRoll.tga"
UI.RULE_BUST_TEX = UI.MEDIA_BASE .. "RpDrRuleBust.tga"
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
  { key = "100",  label = "100",  cap = 100,  tip = "Set starting roll cap to 1-100 (3 obsidian spinners)." },
  { key = "500",  label = "500",  cap = 500,  tip = "Set starting roll cap to 1-500 (classic 3-tile Deathroll)." },
  { key = "1000", label = "1000", cap = 1000, tip = "Set starting roll cap to 1-1000 (4 obsidian spinners)." },
}

local ARENA_X = 12
local ARENA_Y = -50
local ARENA_W = 364
local ARENA_H = 326
local TILE_Y_OFF = 0
local POT_BASE_Y = -2

local STYLE = {
  arenaEdge   = { 0.44,  0.30,  0.14,  0.90 },
  ribbonFill  = { 0.05,  0.025, 0.018, 0.84 },
  ribbonEdge  = { 0.68,  0.50,  0.22,  0.88 },
  plaqueFill  = { 0.06,  0.036, 0.024, 0.90 },
  plaqueEdge  = { 0.72,  0.54,  0.24,  0.92 },
  footerFill  = { 0.08,  0.042, 0.026, 0.86 },
  footerEdge  = { 0.56,  0.40,  0.18,  0.76 },
  drawerFill  = { 0.11,  0.068, 0.042, 0.98 },
  drawerEdge  = { 0.54,  0.39,  0.18,  0.98 },
  drawerInlay = { 0.78,  0.60,  0.28,  0.68 },
  dieEdge     = { 0.94,  0.76,  0.34,  0.00 },
  chipActive  = { fill = { 0.36, 0.13, 0.06, 1.00 }, edge = { 0.96, 0.74, 0.30, 1.00 }, text = { 1.00, 0.94, 0.62 } },
  chipIdle    = { fill = { 0.12, 0.082, 0.052, 1.00 }, edge = { 0.56, 0.42, 0.22, 1.00 }, text = { 0.94, 0.88, 0.78 } },
  stakesPill  = { fill = { 0.18, 0.105, 0.052, 1.00 }, edge = { 0.84, 0.64, 0.26, 1.00 }, text = { 1.00, 0.92, 0.66 } },
  stakesOpen  = { fill = { 0.34, 0.14, 0.062, 1.00 }, edge = { 1.00, 0.80, 0.34, 1.00 }, text = { 1.00, 0.96, 0.72 } },
  btnHero     = { fill = { 0.40, 0.12, 0.06, 1.00 }, edge = { 0.98, 0.76, 0.30, 1.00 }, text = { 1.00, 0.95, 0.66 } },
  btnGold     = { fill = { 0.24, 0.145, 0.055, 1.00 }, edge = { 0.86, 0.66, 0.28, 1.00 }, text = { 1.00, 0.92, 0.64 } },
  btnEmerald  = { fill = { 0.08, 0.26, 0.12, 1.00 }, edge = { 0.42, 0.88, 0.52, 1.00 }, text = { 0.76, 1.00, 0.80 } },
  btnCrimson  = { fill = { 0.36, 0.08, 0.07, 1.00 }, edge = { 0.94, 0.42, 0.36, 1.00 }, text = { 1.00, 0.84, 0.78 } },
  btnBronze   = { fill = { 0.16, 0.105, 0.062, 1.00 }, edge = { 0.70, 0.52, 0.25, 1.00 }, text = { 0.96, 0.89, 0.68 } },
  btnDisabled = { fill = { 0.095, 0.076, 0.060, 1.00 }, edge = { 0.36, 0.29, 0.21, 1.00 }, text = { 0.64, 0.60, 0.54 } },
  goldText    = { 1.00, 0.90, 0.48 },
  ivoryText   = { 0.97, 0.93, 0.85 },
  mutedText   = { 0.84, 0.77, 0.66 },
  amberText   = { 1.00, 0.82, 0.28 },
  coinText    = { 1.00, 0.66, 0.20 },
  crimsonText = { 1.00, 0.42, 0.38 },
  emeraldText = { 0.44, 0.98, 0.58 },
  brassInk    = { 0.12, 0.07, 0.03 },
}

-- Faceted obsidian spinner dimensions tuned to fit strictly inside RpDrRollerFrame.tga's dark recessed
-- drum opening (33.5px..96.5px in 276x130 diceWell) with clean 4.5-8px top/bottom clearance even on punch!
local TILE_GEOM = {
  [1] = { w = 44, h = 54, gap = 0,  font = 30, punch = 1.12 },
  [2] = { w = 42, h = 52, gap = 12, font = 27, punch = 1.14 },
  [3] = { w = 40, h = 50, gap = 10, font = 25, punch = 1.15 },
  [4] = { w = 37, h = 47, gap = 8,  font = 22, punch = 1.16 },
}

local SPARK_PRESETS = {
  { x0 = -86, vx = -10, vy = 56, size = 14, delay = 0.00 },
  { x0 = -58, vx =  8,  vy = 66, size = 16, delay = 0.08 },
  { x0 = -32, vx = -6,  vy = 60, size = 13, delay = 0.15 },
  { x0 =  -4, vx =  4,  vy = 72, size = 18, delay = 0.04 },
  { x0 =  24, vx = -8,  vy = 64, size = 15, delay = 0.12 },
  { x0 =  54, vx = 10,  vy = 58, size = 14, delay = 0.20 },
  { x0 =  84, vx = -4,  vy = 62, size = 16, delay = 0.06 },
  { x0 = -18, vx = 12,  vy = 68, size = 12, delay = 0.26 },
  { x0 =  40, vx = -10, vy = 70, size = 15, delay = 0.18 },
}

-- 14 pooled tumbling gold coins for the WIN coin shower (staggered rain -> bounce near medallion -> fade)
local WIN_COIN_PRESETS = {
  { x0 = -126, y0 = -18, vx =  18, vy0 = -30, g = 460, floorY = -246, size = 24, delay = 0.00, spin =  5.4, flip = 6.2 },
  { x0 =  -96, y0 = -26, vx =  14, vy0 = -10, g = 490, floorY = -258, size = 26, delay = 0.05, spin = -6.1, flip = 7.4 },
  { x0 =  -64, y0 = -14, vx =   8, vy0 = -25, g = 470, floorY = -240, size = 22, delay = 0.10, spin =  4.8, flip = 5.8 },
  { x0 =  -34, y0 = -22, vx =  -6, vy0 = -15, g = 510, floorY = -264, size = 28, delay = 0.02, spin = -5.2, flip = 6.8 },
  { x0 =   -6, y0 = -16, vx =   4, vy0 = -35, g = 480, floorY = -250, size = 25, delay = 0.14, spin =  6.5, flip = 7.1 },
  { x0 =   26, y0 = -24, vx =  -8, vy0 = -20, g = 500, floorY = -260, size = 27, delay = 0.07, spin = -4.9, flip = 6.4 },
  { x0 =   58, y0 = -15, vx = -12, vy0 = -18, g = 475, floorY = -244, size = 23, delay = 0.12, spin =  5.8, flip = 7.6 },
  { x0 =   92, y0 = -22, vx = -16, vy0 = -28, g = 485, floorY = -256, size = 26, delay = 0.04, spin = -6.3, flip = 5.9 },
  { x0 =  124, y0 = -18, vx = -20, vy0 = -12, g = 465, floorY = -248, size = 24, delay = 0.16, spin =  4.6, flip = 6.7 },
  { x0 = -108, y0 = -30, vx =  22, vy0 = -20, g = 515, floorY = -268, size = 21, delay = 0.24, spin =  7.0, flip = 8.0 },
  { x0 =  -48, y0 = -20, vx =  10, vy0 = -14, g = 495, floorY = -254, size = 25, delay = 0.28, spin = -5.7, flip = 6.5 },
  { x0 =   14, y0 = -28, vx =  -4, vy0 = -24, g = 505, floorY = -266, size = 23, delay = 0.21, spin =  6.2, flip = 7.3 },
  { x0 =   72, y0 = -18, vx = -14, vy0 = -16, g = 480, floorY = -252, size = 25, delay = 0.32, spin = -6.0, flip = 6.9 },
  { x0 =  110, y0 = -28, vx = -18, vy0 = -22, g = 510, floorY = -262, size = 22, delay = 0.36, spin =  5.3, flip = 7.8 },
}

-- 10 scattered tarnished coins bursting off the bounty medallion on BUST / LOSE
local LOSE_COIN_PRESETS = {
  { x0 = -18, y0 = -212, vx = -115, vy0 =  135, g = 540, size = 23, delay = 0.00, spin = -8.4, flip = 7.5 },
  { x0 =  16, y0 = -214, vx =  128, vy0 =  145, g = 550, size = 24, delay = 0.02, spin =  8.8, flip = 8.0 },
  { x0 =  -8, y0 = -206, vx =  -74, vy0 =  168, g = 560, size = 22, delay = 0.04, spin = -7.2, flip = 6.8 },
  { x0 =  10, y0 = -208, vx =   86, vy0 =  160, g = 555, size = 23, delay = 0.05, spin =  7.6, flip = 7.2 },
  { x0 = -26, y0 = -220, vx = -138, vy0 =   92, g = 520, size = 20, delay = 0.07, spin = -9.1, flip = 8.4 },
  { x0 =  24, y0 = -222, vx =  146, vy0 =   98, g = 525, size = 21, delay = 0.08, spin =  9.4, flip = 7.9 },
  { x0 =  -2, y0 = -216, vx =  -44, vy0 =  122, g = 530, size = 22, delay = 0.11, spin = -6.5, flip = 6.4 },
  { x0 =   4, y0 = -218, vx =   58, vy0 =  116, g = 535, size = 21, delay = 0.13, spin =  6.9, flip = 7.1 },
  { x0 = -14, y0 = -226, vx =  -96, vy0 =   72, g = 510, size = 19, delay = 0.16, spin = -7.8, flip = 8.2 },
  { x0 =  20, y0 = -224, vx =  108, vy0 =   80, g = 515, size = 20, delay = 0.18, spin =  8.2, flip = 7.6 },
}

-- 12 glowing crimson embers & ash sparks scattering downward across tabletop on BUST / LOSE
local LOSE_EMBER_PRESETS = {
  { x0 = -105, y0 =  -84, vx = -34, vy0 = -42, g = 140, size = 16, delay = 0.00, r = 1.00, gC = 0.30, b = 0.12 },
  { x0 =  -72, y0 =  -92, vx = -22, vy0 = -36, g = 155, size = 18, delay = 0.04, r = 1.00, gC = 0.48, b = 0.16 },
  { x0 =  -38, y0 =  -88, vx = -14, vy0 = -50, g = 135, size = 14, delay = 0.08, r = 0.98, gC = 0.24, b = 0.10 },
  { x0 =   -6, y0 =  -82, vx =   8, vy0 = -44, g = 160, size = 19, delay = 0.02, r = 1.00, gC = 0.36, b = 0.14 },
  { x0 =   28, y0 =  -90, vx =  18, vy0 = -38, g = 150, size = 16, delay = 0.06, r = 1.00, gC = 0.54, b = 0.18 },
  { x0 =   64, y0 =  -86, vx =  28, vy0 = -48, g = 145, size = 17, delay = 0.10, r = 0.96, gC = 0.22, b = 0.10 },
  { x0 =  102, y0 =  -94, vx =  36, vy0 = -34, g = 138, size = 15, delay = 0.05, r = 1.00, gC = 0.40, b = 0.14 },
  { x0 =  -88, y0 = -114, vx = -26, vy0 = -54, g = 128, size = 13, delay = 0.14, r = 1.00, gC = 0.28, b = 0.12 },
  { x0 =  -24, y0 = -108, vx = -10, vy0 = -58, g = 142, size = 15, delay = 0.18, r = 1.00, gC = 0.50, b = 0.16 },
  { x0 =   18, y0 = -112, vx =  12, vy0 = -52, g = 136, size = 14, delay = 0.16, r = 0.98, gC = 0.26, b = 0.10 },
  { x0 =   54, y0 = -118, vx =  24, vy0 = -46, g = 148, size = 16, delay = 0.20, r = 1.00, gC = 0.38, b = 0.14 },
  { x0 =   88, y0 = -104, vx =  30, vy0 = -40, g = 132, size = 13, delay = 0.24, r = 1.00, gC = 0.44, b = 0.16 },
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

local function inCombat()
  if type(InCombatLockdown) ~= "function" then return false end
  local ok, v = pcall(InCombatLockdown)
  if not ok or isSecret(v) then return false end
  return v and true or false
end

local function printLocal(msg)
  if type(msg) ~= "string" or msg == "" then return end
  if type(ns) == "table" and type(ns.print) == "function" then
    pcall(ns.print, msg)
    return
  end
  if type(DEFAULT_CHAT_FRAME) == "table" and type(DEFAULT_CHAT_FRAME.AddMessage) == "function" then
    pcall(DEFAULT_CHAT_FRAME.AddMessage, DEFAULT_CHAT_FRAME, msg)
  end
end

function UI.isSocialEnabled()
  if type(FantasyForceCharDB) == "table" and type(FantasyForceCharDB.rpDeathrollSocial) == "boolean" then
    return FantasyForceCharDB.rpDeathrollSocial
  end
  if UI._localSocial ~= nil then return UI._localSocial and true or false end
  return true
end

function UI.setSocialEnabled(on)
  local state = on and true or false
  UI._localSocial = state
  if type(FantasyForceCharDB) == "table" then
    FantasyForceCharDB.rpDeathrollSocial = state
  end
  return state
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

local function setTileFont(fs, size)
  if not fs then return end
  local ok = safeCall(fs.SetFont, fs, UI.TILE_FONT, size, "OUTLINE")
  if not ok then
    safeCall(fs.SetFont, fs, "Fonts\\FRIZQT__.TTF", size, "OUTLINE")
  end
end

local function isBtnEnabled(b)
  if not b then return false end
  if type(b.IsEnabled) == "function" then
    local ok, en = pcall(b.IsEnabled, b)
    if ok then return en and true or false end
  end
  if b._ffBtnSkin and b._ffBtnSkin.enabled == false then return false end
  return true
end

local function refreshBtnHoverVisual(b, enabledOverride)
  if not b or b._isRpHeroBtn then return end
  local en = (enabledOverride ~= nil) and (enabledOverride and true or false) or isBtnEnabled(b)
  local hov = en and (b._hovered and true or false) or false
  local prs = en and (b._pressed and true or false) or false
  if b.hoverGlow then
    if hov then
      b.hoverGlow:Show()
      safeCall(b.hoverGlow.SetVertexColor, b.hoverGlow, 1.00, prs and 0.78 or 0.90, prs and 0.30 or 0.44, 1)
      safeCall(b.hoverGlow.SetAlpha, b.hoverGlow, prs and 0.24 or 0.46)
    else
      safeCall(b.hoverGlow.SetAlpha, b.hoverGlow, 0)
      b.hoverGlow:Hide()
    end
  end
  if b.hoverEdges then
    local edgeC = prs and { 1.00, 0.80, 0.34, 0.92 } or { 1.00, 0.92, 0.48, 0.98 }
    for _, e in ipairs(b.hoverEdges) do
      if hov then
        paintTex(e, edgeC)
        e:Show()
      else
        e:Hide()
      end
    end
  end
  if hov then
    if b._ffBtnSkin and b._ffBtnSkin.frameSlice and b._ffBtnSkin.frameSlice.SetTint then
      safeCall(b._ffBtnSkin.frameSlice.SetTint, b._ffBtnSkin.frameSlice, 1.00, 0.88, 0.44, 1.00)
    elseif b.edges then
      paintEdges(b.edges, { 1.00, 0.88, 0.44, 1.00 })
    end
    if b.labelText then
      b.labelText:SetTextColor(1.00, 0.99, 0.84)
    end
  end
end

local function applyHeroHoverVisual(b, enabled)
  if not (b and b._isRpHeroBtn) then return end
  local en = (enabled ~= nil) and (enabled and true or false) or isBtnEnabled(b)
  local hov = en and (b._hovered and true or false) or false
  local prs = en and (b._pressed and true or false) or false
  local hT = en and (b._hoverT or (hov and 1 or 0)) or 0
  if b.artTex then
    if not en then
      safeCall(b.artTex.SetVertexColor, b.artTex, 0.58, 0.52, 0.48, 0.92)
    elseif prs then
      safeCall(b.artTex.SetVertexColor, b.artTex, 0.94, 0.84, 0.74, 1.00)
    else
      safeCall(b.artTex.SetVertexColor, b.artTex, 1.00, 1.00, 1.00, 1.00)
    end
  end
  if b.sheenTex then
    if en and (hT > 0.01 or prs) then
      b.sheenTex:Show()
      if prs then
        safeCall(b.sheenTex.SetVertexColor, b.sheenTex, 1.00, 0.56, 0.24, 1)
        safeCall(b.sheenTex.SetAlpha, b.sheenTex, 0.58)
      else
        safeCall(b.sheenTex.SetVertexColor, b.sheenTex, 1.00, 0.88, 0.38, 1)
        safeCall(b.sheenTex.SetAlpha, b.sheenTex, 0.46 * hT)
      end
    else
      safeCall(b.sheenTex.SetAlpha, b.sheenTex, 0)
      b.sheenTex:Hide()
    end
  end
  if b.rimGlow then
    if en and (hT > 0.01 or prs) then
      b.rimGlow:Show()
      if prs then
        safeCall(b.rimGlow.SetVertexColor, b.rimGlow, 1.00, 0.50, 0.20, 1)
        safeCall(b.rimGlow.SetAlpha, b.rimGlow, 0.62)
      else
        safeCall(b.rimGlow.SetVertexColor, b.rimGlow, 1.00, 0.90, 0.42, 1)
        safeCall(b.rimGlow.SetAlpha, b.rimGlow, 0.54 * hT)
      end
    else
      safeCall(b.rimGlow.SetAlpha, b.rimGlow, 0)
      b.rimGlow:Hide()
    end
  end
  if b.labelText then
    if not en then
      b.labelText:SetTextColor(0.68, 0.62, 0.56)
    elseif hov or hT > 0.25 then
      b.labelText:SetTextColor(1.00, 0.99, 0.86)
    else
      local c = (b._styleOn and b._styleOn.text) or STYLE.btnHero.text
      b.labelText:SetTextColor(c[1], c[2], c[3])
    end
  end
end

local function applyBtnStyle(b, style, enabled)
  if not b then return end
  if style then b._styleOn = style end
  if b._isRpHeroBtn then
    if not enabled then
      b._hovered = false
      b._pressed = false
      b._hoverT = 0
      safeCall(b.SetScale, b, 1.0)
      if UI.frame then
        b:ClearAllPoints()
        b:SetPoint("CENTER", UI.frame, "BOTTOM", 0, 8)
      end
    end
    applyHeroHoverVisual(b, enabled)
    return
  end
  local st = enabled and (style or b._styleOn or STYLE.btnBronze) or STYLE.btnDisabled
  local _, _, _, _, bs = deps()
  if b._ffBtnSkin and bs and type(bs.setButtonStyle) == "function" then
    pcall(bs.setButtonStyle, b, st, enabled and true or false)
  else
    paintTex(b.bg, st.fill)
    paintEdges(b.edges, st.edge)
    if b.labelText and st.text then
      b.labelText:SetTextColor(st.text[1], st.text[2], st.text[3])
    end
  end
  if not enabled then
    b._hovered = false
    b._pressed = false
  end
  refreshBtnHoverVisual(b, enabled)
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

local function hookOrSet(frame, script, fn)
  if not (frame and type(fn) == "function") then return end
  if type(frame.HookScript) == "function" then
    local ok = pcall(frame.HookScript, frame, script, fn)
    if ok then return end
  end
  local prev = frame.GetScript and safeCall(frame.GetScript, frame, script) or nil
  frame:SetScript(script, function(self, ...)
    if type(prev) == "function" then pcall(prev, self, ...) end
    fn(self, ...)
  end)
end

local function makeBtn(parent, xPos, yPos, w, h, label, styleOn, onClick, tipTitle, tipText, kind, isHero, clickCue)
  local ui, x, _, _, bs = deps()
  local b = x and x.newFrame("Button", nil, parent) or CreateFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(w, h)
  b:SetPoint("TOPLEFT", parent, "TOPLEFT", xPos, yPos)
  b._styleOn = styleOn or STYLE.btnBronze
  b._clickCue = clickCue or "ui_click"
  b._hovered = false
  b._pressed = false
  local font = isHero and "GameFontNormal" or "GameFontNormalSmall"
  local fs = b:CreateFontString(nil, "OVERLAY", font)
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetTextColor(b._styleOn.text[1], b._styleOn.text[2], b._styleOn.text[3])
  safeCall(fs.SetWordWrap, fs, false)
  fs:SetText(label)
  b.labelText = fs
  b.Text = fs
  if onClick then
    b:SetScript("OnClick", function(self)
      if self._clickCue and self._clickCue ~= "none" then
        (self._play or playDrSound)(self._clickCue, { button = label })
      end
      pcall(onClick)
    end)
  end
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
  end

  -- Real ARTWORK/OVERLAY hover glow + golden rim (renders in BOTH real WoW and preview renderer!)
  local hGlow = b:CreateTexture(nil, "ARTWORK", nil, 4)
  hGlow:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  hGlow:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  setAdditiveTex(hGlow, "BtnHoverGlow.tga")
  b.hoverGlow = hGlow

  local hTop = b:CreateTexture(nil, "OVERLAY", nil, 2)
  hTop:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  hTop:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
  hTop:SetHeight(1)
  local hBot = b:CreateTexture(nil, "OVERLAY", nil, 2)
  hBot:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
  hBot:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
  hBot:SetHeight(1)
  local hLeft = b:CreateTexture(nil, "OVERLAY", nil, 2)
  hLeft:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  hLeft:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
  hLeft:SetWidth(1)
  local hRight = b:CreateTexture(nil, "OVERLAY", nil, 2)
  hRight:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
  hRight:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
  hRight:SetWidth(1)
  b.hoverEdges = { hTop, hBot, hLeft, hRight }
  for _, e in ipairs(b.hoverEdges) do e:Hide() end

  hookOrSet(b, "OnEnter", function(self)
    if not isBtnEnabled(self) then return end
    self._hovered = true
    refreshBtnHoverVisual(self, true)
    local play = self._play or playDrSound
    play("ui_hover", { button = label })
  end)
  hookOrSet(b, "OnLeave", function(self)
    self._hovered = false
    self._pressed = false
    applyBtnStyle(self, self._styleOn, isBtnEnabled(self))
  end)
  hookOrSet(b, "OnMouseDown", function(self)
    if not isBtnEnabled(self) then return end
    self._pressed = true
    if not self._ffBtnSkin and self.labelText then
      self.labelText:ClearAllPoints()
      self.labelText:SetPoint("CENTER", self, "CENTER", 0, -1)
    end
    refreshBtnHoverVisual(self, true)
  end)
  hookOrSet(b, "OnMouseUp", function(self)
    self._pressed = false
    if not self._ffBtnSkin and self.labelText then
      self.labelText:ClearAllPoints()
      self.labelText:SetPoint("CENTER", self, "CENTER", 0, 0)
    end
    applyBtnStyle(self, self._styleOn, isBtnEnabled(self))
  end)
  hookOrSet(b, "OnHide", function(self)
    self._hovered = false
    self._pressed = false
    applyBtnStyle(self, self._styleOn, isBtnEnabled(self))
  end)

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

local function diceColorFor(val, cap, isLoss, isWin, isSpectator)
  if isLoss then return STYLE.crimsonText, { 0.98, 0.34, 0.28, 0.82 } end
  if isWin then return STYLE.emeraldText, { 0.42, 0.96, 0.56, 0.82 } end
  local v = tonumber(val)
  if v == 1 and isSpectator then return STYLE.goldText, STYLE.dieEdge end
  if v == 1 then return STYLE.crimsonText, { 0.98, 0.34, 0.28, 0.82 } end
  if v == 2 then return STYLE.coinText, { 1.00, 0.56, 0.18, 0.78 } end
  if v and v <= 20 then return STYLE.amberText, { 1.00, 0.80, 0.26, 0.65 } end
  local c = tonumber(cap)
  if c == 2 then return STYLE.coinText, { 1.00, 0.56, 0.18, 0.78 } end
  if c and c <= 20 then return STYLE.amberText, { 1.00, 0.80, 0.26, 0.65 } end
  return STYLE.goldText, STYLE.dieEdge
end

local function positionTile(tile, xOff, yOff, w, h, scaleVal)
  if not (tile and UI.diceWell) then return end
  tile:SetSize(w, h)
  tile:ClearAllPoints()
  tile:SetPoint("CENTER", UI.diceWell, "CENTER", xOff, (yOff or TILE_Y_OFF))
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
          positionTile(tile, sx, TILE_Y_OFF, sw, sh, tile._curScale or 1)
        else
          tile._curX, tile._curW, tile._curH, tile._curScale = tx, geom.w, geom.h, 1
          positionTile(tile, tx, TILE_Y_OFF, geom.w, geom.h, 1)
        end
      else
        tile:Hide()
        if tile.glow then tile.glow:Hide() end
        if tile.stateGlow then tile.stateGlow:Hide() end
        if tile.ring then tile.ring:Hide() end
      end
    end
  end
  if doSlide then ensureUpdate() end
end

local function paintTileTrim(tile, edgeRgba)
  if not tile then return end
  -- Keep rectangular pixel edges hidden so chamfered octagonal obsidian silhouette shines cleanly!
  if tile.edges then
    for _, e in ipairs(tile.edges) do e:Hide() end
  end
  -- Reflect roll/stakes state through soft radial glow behind the faceted obsidian spinner
  if tile.stateGlow and type(edgeRgba) == "table" then
    local a = edgeRgba[4] or 0
    if a <= 0.05 then
      tile.stateGlow:Hide()
    else
      tile.stateGlow:Show()
      safeCall(tile.stateGlow.SetVertexColor, tile.stateGlow, edgeRgba[1] or 1, edgeRgba[2] or 0.8, edgeRgba[3] or 0.3, 1)
      safeCall(tile.stateGlow.SetAlpha, tile.stateGlow, min(0.55, a * 0.55))
    end
  end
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
      paintTileTrim(tile, e)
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
  winCoins = nil,
  bustBurst = nil,
  loseCoins = nil,
  bannerPop = nil,
  outcomePop = nil,
  potPop = nil,
  potMatch = nil,
  potSlide = nil,
  rollHover = nil,
  ambientTime = 0,
}

local function setStatusGlow(mode)
  if not UI.statusGlowTex then return end
  if mode == "win" then
    UI.statusGlowTex:Show()
    safeCall(UI.statusGlowTex.SetVertexColor, UI.statusGlowTex, 0.36, 0.96, 0.54, 1)
    safeCall(UI.statusGlowTex.SetAlpha, UI.statusGlowTex, 0.44)
  elseif mode == "lose" then
    UI.statusGlowTex:Show()
    safeCall(UI.statusGlowTex.SetVertexColor, UI.statusGlowTex, 1.00, 0.24, 0.18, 1)
    safeCall(UI.statusGlowTex.SetAlpha, UI.statusGlowTex, 0.48)
  elseif mode == "coinflip" then
    UI.statusGlowTex:Show()
    safeCall(UI.statusGlowTex.SetVertexColor, UI.statusGlowTex, 1.00, 0.38, 0.14, 1)
    safeCall(UI.statusGlowTex.SetAlpha, UI.statusGlowTex, 0.44)
  elseif mode == "tense" then
    UI.statusGlowTex:Show()
    safeCall(UI.statusGlowTex.SetVertexColor, UI.statusGlowTex, 1.00, 0.72, 0.20, 1)
    safeCall(UI.statusGlowTex.SetAlpha, UI.statusGlowTex, 0.34)
  elseif mode == "rolling" then
    UI.statusGlowTex:Show()
    safeCall(UI.statusGlowTex.SetVertexColor, UI.statusGlowTex, 1.00, 0.80, 0.28, 1)
    safeCall(UI.statusGlowTex.SetAlpha, UI.statusGlowTex, 0.30)
  elseif mode == "waiting" then
    UI.statusGlowTex:Show()
    safeCall(UI.statusGlowTex.SetVertexColor, UI.statusGlowTex, 0.86, 0.78, 0.62, 1)
    safeCall(UI.statusGlowTex.SetAlpha, UI.statusGlowTex, 0.18)
  else
    UI.statusGlowTex:Show()
    safeCall(UI.statusGlowTex.SetVertexColor, UI.statusGlowTex, 1.00, 0.82, 0.32, 1)
    safeCall(UI.statusGlowTex.SetAlpha, UI.statusGlowTex, 0.24)
  end
end

local function hideOutcomeStamp()
  UI._anim.outcomePop = nil
  if UI.outcomeStamp then
    safeCall(UI.outcomeStamp.SetAlpha, UI.outcomeStamp, 0)
    safeCall(UI.outcomeStamp.SetScale, UI.outcomeStamp, 1)
    UI.outcomeStamp:Hide()
  end
  if UI.outcomeAura then
    safeCall(UI.outcomeAura.SetAlpha, UI.outcomeAura, 0)
    UI.outcomeAura:Hide()
  end
end

local function showOutcomeStamp(mode, text, animate, autoHideDur)
  if not UI.outcomeStamp then return end
  UI.outcomeStamp:Show()
  safeCall(UI.outcomeStamp.SetAlpha, UI.outcomeStamp, 1)
  if UI.outcomeTitle then
    UI.outcomeTitle:SetText(text or "")
  end
  if mode == "win" then
    if UI.outcomeBg then safeCall(UI.outcomeBg.SetVertexColor, UI.outcomeBg, 1.00, 0.94, 0.68, 1) end
    if UI.outcomeTitle then UI.outcomeTitle:SetTextColor(1.00, 0.97, 0.68) end
    if UI.outcomeAura then
      UI.outcomeAura:Show()
      safeCall(UI.outcomeAura.SetVertexColor, UI.outcomeAura, 0.56, 1.00, 0.50, 1)
      safeCall(UI.outcomeAura.SetAlpha, UI.outcomeAura, 0.74)
    end
  elseif mode == "lose" then
    if UI.outcomeBg then safeCall(UI.outcomeBg.SetVertexColor, UI.outcomeBg, 1.00, 0.50, 0.44, 1) end
    if UI.outcomeTitle then UI.outcomeTitle:SetTextColor(1.00, 0.46, 0.36) end
    if UI.outcomeAura then
      UI.outcomeAura:Show()
      safeCall(UI.outcomeAura.SetVertexColor, UI.outcomeAura, 1.00, 0.18, 0.12, 1)
      safeCall(UI.outcomeAura.SetAlpha, UI.outcomeAura, 0.78)
    end
  else
    if UI.outcomeBg then safeCall(UI.outcomeBg.SetVertexColor, UI.outcomeBg, 1.00, 0.90, 0.56, 1) end
    if UI.outcomeTitle then UI.outcomeTitle:SetTextColor(1.00, 0.95, 0.58) end
    if UI.outcomeAura then
      UI.outcomeAura:Show()
      safeCall(UI.outcomeAura.SetVertexColor, UI.outcomeAura, 1.00, 0.84, 0.28, 1)
      safeCall(UI.outcomeAura.SetAlpha, UI.outcomeAura, 0.72)
    end
  end
  if animate and UI.frame and UI.frame:IsShown() then
    UI._anim.outcomePop = {
      t = 0,
      popDur = (mode == "lose") and 0.24 or 0.30,
      autoHideDur = autoHideDur,
      mode = mode,
    }
    safeCall(UI.outcomeStamp.SetScale, UI.outcomeStamp, (mode == "lose") and 1.48 or 0.60)
    ensureUpdate()
  else
    UI._anim.outcomePop = nil
    safeCall(UI.outcomeStamp.SetScale, UI.outcomeStamp, 1)
  end
end

local function hideCoinAndEmberPools()
  if UI.winCoins then
    for _, c in ipairs(UI.winCoins) do
      safeCall(c.SetAlpha, c, 0)
      safeCall(c.SetRotation, c, 0)
      c:Hide()
    end
  end
  if UI.loseEmbers then
    for _, em in ipairs(UI.loseEmbers) do
      safeCall(em.SetAlpha, em, 0)
      em:Hide()
    end
  end
  if UI.flashWash then
    safeCall(UI.flashWash.SetAlpha, UI.flashWash, 0)
    UI.flashWash:Hide()
  end
  if UI.flashSolid then
    safeCall(UI.flashSolid.SetAlpha, UI.flashSolid, 0)
    UI.flashSolid:Hide()
  end
end

local function triggerHeroHoverTween()
  if not (UI.rollBtn and UI.frame and UI.frame:IsShown()) then return end
  UI._anim.rollHover = { active = true }
  ensureUpdate()
end

local function currentStakesMode()
  local _, _, _, DR = deps()
  local g = DR and DR.game or nil
  if not g then return "idle", false end
  if g.state == "won" or g.state == "lost" then return g.state, false end
  local cap = floor(tonumber(g.cap) or tonumber(g.startMax) or UI.DEFAULT_CAP)
  local myTurn = ((g.state == "opening" and (not g.offerOnly or g.opponentAccepted)) or (g.state == "active" and g.turn == "me")) and not g.rollPending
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
  if UI.animating then return true end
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
    or (a.winCoins ~= nil)
    or (a.bustBurst ~= nil)
    or (a.loseCoins ~= nil)
    or (a.bannerPop ~= nil)
    or (a.outcomePop ~= nil)
    or (a.potPop ~= nil)
    or (a.potMatch ~= nil)
    or (a.potSlide ~= nil)
    or (a.rollHover ~= nil)
end

local function resetVisualFxToRest()
  if UI.frame then
    safeCall(UI.frame.SetAlpha, UI.frame, 1)
    safeCall(UI.frame.SetScale, UI.frame, UI._baseScale or 1)
  end
  if UI.arena then
    UI.arena:ClearAllPoints()
    UI.arena:SetPoint("TOPLEFT", UI.page, "TOPLEFT", ARENA_X, ARENA_Y)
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
  hideCoinAndEmberPools()
  if UI.dimOverlay then
    local _, _, _, DR = deps()
    local shown = DR and DR.current() or nil
    local isLost = shown and shown.state == "lost"
    if isLost then
      paintTex(UI.dimOverlay, { 0.16, 0.015, 0.015, 0.24 })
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
  if UI.rollBtnGlow and not (UI.rollBtn and UI.rollBtn._hovered) then
    safeCall(UI.rollBtnGlow.SetAlpha, UI.rollBtnGlow, 0)
    UI.rollBtnGlow:Hide()
  end
  if UI.rollerAura then
    safeCall(UI.rollerAura.SetAlpha, UI.rollerAura, 0)
    UI.rollerAura:Hide()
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
        if t.glint then
          safeCall(t.glint.SetAlpha, t.glint, 0.22)
        end
      end
    end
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
  a.winCoins = nil
  a.bustBurst = nil
  a.loseCoins = nil
  a.bannerPop = nil
  a.outcomePop = nil
  a.potPop = nil
  a.potMatch = nil
  a.potSlide = nil
  a.rollHover = nil
  UI.animating = false
  UI.animState = nil
  if UI.animHost then
    UI.animHost:SetScript("OnUpdate", nil)
  end
  resetVisualFxToRest()
  if not keepPotSlideEnd then
    hideOutcomeStamp()
    if UI.potHolder and UI.potStage then
      UI.potHolder:ClearAllPoints()
      UI.potHolder:SetPoint("TOP", UI.potStage, "TOP", 0, POT_BASE_Y)
      safeCall(UI.potHolder.SetScale, UI.potHolder, 1)
      safeCall(UI.potHolder.SetAlpha, UI.potHolder, 1)
    end
  end
end

local function triggerTileLockPunch(idx, isCrimson)
  local geom = TILE_GEOM[UI.activeTileCount or 3] or TILE_GEOM[3]
  UI._anim.tilePunches[idx] = {
    t = 0,
    punchDur = 0.16,
    glowDur = 0.30,
    ringDur = 0.32,
    peakScale = geom.punch or 1.14,
    isCrimson = isCrimson and true or false,
  }
end

local function triggerWinPayoff()
  local a = UI._anim
  local _, _, _, DR = deps()
  local g = DR and DR.current() or nil
  local wagerLabel = (g and g.wager and g.wager ~= "") and ("+" .. g.wager .. " WON!") or "VICTORY!"
  a.winBurst = { t = 0, dur = UI.WIN_DUR }
  a.winCoins = { t = 0, dur = 1.56 }
  a.loseCoins = nil
  a.bannerPop = { t = 0, dur = 0.28, from = 0.72, peak = 1.14, mode = "win" }
  a.potSlide = { t = 0, dur = 0.50, dir = "win" }
  setStatusGlow("win")
  showOutcomeStamp("win", wagerLabel, true, nil)
  if UI.potMatchText then
    UI.potMatchText:SetText("POT WON!")
    UI.potMatchText:SetTextColor(STYLE.emeraldText[1], STYLE.emeraldText[2], STYLE.emeraldText[3])
  end
end

local function triggerBustPayoff()
  local a = UI._anim
  local _, _, _, DR = deps()
  local g = DR and DR.current() or nil
  local bustLabel = (g and g.wager and g.wager ~= "") and "POT LOST" or "BUSTED!"
  a.bustBurst = { t = 0, dur = UI.BUST_DUR }
  a.loseCoins = { t = 0, dur = 1.12 }
  a.winCoins = nil
  a.shake = { t = 0, dur = 0.35, amp = 6 }
  a.bannerPop = { t = 0, dur = 0.22, from = 1.32, peak = 1.0, mode = "bust" }
  a.potSlide = { t = 0, dur = 0.50, dir = "lose" }
  setStatusGlow("lose")
  showOutcomeStamp("lose", bustLabel, true, nil)
  if UI.potMatchText then
    UI.potMatchText:SetText("POT LOST")
    UI.potMatchText:SetTextColor(STYLE.crimsonText[1], STYLE.crimsonText[2], STYLE.crimsonText[3])
  end
end

local function fireOutcomeSoundAndPayoff(val, maxCap, isLoss, isWin, withVisuals)
  if isWin then
    playDrSound("win", { val = val, cap = maxCap })
    playDrSound("win_coins", { val = val, cap = maxCap })
    if withVisuals then triggerWinPayoff() end
    return
  end
  if isLoss then
    playDrSound("lose", { val = val, cap = maxCap })
    playDrSound("lose_coins", { val = val, cap = maxCap })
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
      UI._anim.wellShimmer = { t = 0, dur = 0.34 }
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

  -- 2. Tile inward slide layout tween (4 -> 3 -> 2 -> 1 obsidian spinners)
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
        positionTile(tile, cx, TILE_Y_OFF, cw, ch, tile._curScale or 1)
      end
    end
    if p >= 1 then
      a.layout = nil
    end
  end

  -- 3. Roll anticipation wind-up + staggered left-to-right obsidian digit lock-in
  if a.roll then
    local r = a.roll
    r.elapsed = r.elapsed + d
    r.stepAcc = r.stepAcc + d
    local geom = TILE_GEOM[r.nDigits] or TILE_GEOM[3]

    if r.elapsed < r.windup then
      local jitter = sin(r.elapsed * 95) * 2.5
      for i = 1, r.nDigits do
        local tile = UI.diceTiles and UI.diceTiles[i]
        if tile then
          local baseX = tile._curX or tileTargetX(i, r.nDigits)
          tile._curScale = 0.92
          positionTile(tile, baseX + jitter, TILE_Y_OFF, tile._curW or geom.w, tile._curH or geom.h, 0.92)
        end
      end
    else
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
        local ec = pulse and { 1.00, 0.86, 0.36, 0.65 } or { 0.82, 0.62, 0.24, 0.35 }
        for i = 1, r.nDigits do
          if i > r.lockedCount then
            local tile = UI.diceTiles and UI.diceTiles[i]
            if tile then
              local dVal = (floor(r.seed / (i * 7 + 1)) + i * 3) % 10
              if dVal == r.lastSpin[i] then dVal = (dVal + 1) % 10 end
              r.lastSpin[i] = dVal
              tile.digit:SetText(tostring(dVal))
              tile.digit:SetTextColor(STYLE.amberText[1], STYLE.amberText[2], STYLE.amberText[3])
              paintTileTrim(tile, ec)
              if tile.glint then
                safeCall(tile.glint.SetAlpha, tile.glint, pulse and 0.44 or 0.18)
              end
              tile._curScale = 1
              positionTile(tile, tile._curX or tileTargetX(i, r.nDigits), TILE_Y_OFF, tile._curW or geom.w, tile._curH or geom.h, 1)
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

      -- Left-to-right staggered digit locks
      while r.lockedCount < r.nDigits and spinElapsed >= r.lockTimes[r.lockedCount + 1] do
        r.lockedCount = r.lockedCount + 1
        local idx = r.lockedCount
        local tile = UI.diceTiles and UI.diceTiles[idx]
        local tc, ec = diceColorFor(r.val, r.cap, r.isLoss, r.isWin, r.isSpectator)
        if tile then
          tile.digit:SetText(r.digits[idx] or "0")
          tile.digit:SetTextColor(tc[1], tc[2], tc[3])
          paintTileTrim(tile, ec)
        end
        playDrSound("tick", { digitIndex = idx, totalDigits = r.nDigits })
        triggerTileLockPunch(idx, r.isLoss or (r.val == 1 and not r.isSpectator))
      end

      if r.lockedCount >= r.nDigits then
        local tc, ec = diceColorFor(r.val, r.cap, r.isLoss, r.isWin, r.isSpectator)
        if UI.diceNum then
          UI.diceNum:SetText(tostring(r.val))
          UI.diceNum:SetTextColor(tc[1], tc[2], tc[3])
        end
        if UI.diceRange then
          local _, _, _, DR = deps()
          local nextCap = (DR and DR.game and DR.game.state == "active" and DR.game.cap) or r.cap
          UI.diceRange:SetText("1-" .. tostring(nextCap))
        end
        for i = 1, r.nDigits do
          local tile = UI.diceTiles and UI.diceTiles[i]
          if tile then
            tile.digit:SetText(r.digits[i] or "0")
            tile.digit:SetTextColor(tc[1], tc[2], tc[3])
            paintTileTrim(tile, ec)
          end
        end
        local finalVal, finalCap, wasLoss, wasWin = r.val, r.cap, r.isLoss, r.isWin
        local fromEvent = r.fromEvent
        a.roll = nil
        UI.animating = false
        UI.animState = nil
        -- Reveal outcome banner, chain, and hero button ONLY AFTER lock-in completes!
        if fromEvent then
          UI.refresh(false, true)
        end
        fireOutcomeSoundAndPayoff(finalVal, finalCap, wasLoss, wasWin, true)
      end
    end
  end

  -- 4. Per-tile lock-in elastic punch (1.24 -> 1.0) + specular obsidian glint flash + FavorGlow + FavorRing
  for idx, p in pairs(a.tilePunches) do
    p.t = p.t + d
    local tile = UI.diceTiles and UI.diceTiles[idx]
    local donePunch = p.t >= p.punchDur
    local doneGlow = p.t >= p.glowDur
    local doneRing = p.t >= p.ringDur
    if tile then
      if not donePunch then
        local u = p.t / p.punchDur
        local peak = p.peakScale or 1.14
        local s = lerp(peak, 1.00, easeOutBack(u, 1.1))
        tile._curScale = s
        safeCall(tile.SetScale, tile, s)
      else
        tile._curScale = 1
        safeCall(tile.SetScale, tile, 1)
      end
      if tile.glint then
        if not doneGlow then
          local gu = p.t / p.glowDur
          safeCall(tile.glint.SetAlpha, tile.glint, lerp(0.88, 0.22, easeOutCubic(gu)))
        else
          safeCall(tile.glint.SetAlpha, tile.glint, 0.22)
        end
      end
      if tile.glow then
        if not doneGlow then
          local gu = p.t / p.glowDur
          tile.glow:Show()
          if p.isCrimson then
            safeCall(tile.glow.SetVertexColor, tile.glow, 1.0, 0.25, 0.20, 1)
          else
            safeCall(tile.glow.SetVertexColor, tile.glow, 1.0, 0.84, 0.34, 1)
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
          local sz = lerp((tile._curW or 52) * 0.95, (tile._curW or 52) * 2.05, easeOutCubic(ru))
          tile.ring:Show()
          tile.ring:SetSize(sz, sz)
          if p.isCrimson then
            safeCall(tile.ring.SetVertexColor, tile.ring, 1.0, 0.30, 0.24, 1)
          else
            safeCall(tile.ring.SetVertexColor, tile.ring, 1.0, 0.86, 0.38, 1)
          end
          safeCall(tile.ring.SetAlpha, tile.ring, (1 - ru) * 0.82)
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

  -- 5. Safe roller aura shimmer on land
  if a.wellShimmer then
    a.wellShimmer.t = a.wellShimmer.t + d
    local u = clamp(a.wellShimmer.t / a.wellShimmer.dur, 0, 1)
    if UI.rollerAura then
      UI.rollerAura:Show()
      safeCall(UI.rollerAura.SetVertexColor, UI.rollerAura, 1.0, 0.86, 0.36, 1)
      safeCall(UI.rollerAura.SetAlpha, UI.rollerAura, sin(u * pi) * 0.55)
    end
    if u >= 1 then
      if UI.rollerAura then UI.rollerAura:Hide() end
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
      UI.arena:SetPoint("TOPLEFT", UI.page, "TOPLEFT", ARENA_X + ox, ARENA_Y + oy)
    end
    if u >= 1 then
      if UI.arena then
        UI.arena:ClearAllPoints()
        UI.arena:SetPoint("TOPLEFT", UI.page, "TOPLEFT", ARENA_X, ARENA_Y)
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
      local alpha = u < 0.15 and (u / 0.15) * 0.78 or (1 - (u - 0.15) / 0.85) * 0.78
      safeCall(UI.raysTex.SetAlpha, UI.raysTex, max(0, alpha))
    end
    if UI.shockRingA then
      local ru = clamp(t / 0.55, 0, 1)
      if ru < 1 then
        local sz = lerp(48, 224, easeOutCubic(ru))
        UI.shockRingA:Show()
        UI.shockRingA:SetSize(sz, sz)
        safeCall(UI.shockRingA.SetVertexColor, UI.shockRingA, 1.0, 0.88, 0.36, 1)
        safeCall(UI.shockRingA.SetAlpha, UI.shockRingA, (1 - ru) * 0.86)
      else
        UI.shockRingA:Hide()
      end
    end
    if UI.shockRingB then
      local bt = t - 0.14
      if bt >= 0 and bt < 0.60 then
        local ru = bt / 0.60
        local sz = lerp(44, 236, easeOutCubic(ru))
        UI.shockRingB:Show()
        UI.shockRingB:SetSize(sz, sz)
        safeCall(UI.shockRingB.SetVertexColor, UI.shockRingB, 0.50, 1.00, 0.64, 1)
        safeCall(UI.shockRingB.SetAlpha, UI.shockRingB, (1 - ru) * 0.76)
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
          sp:SetPoint("CENTER", UI.potHolder, "CENTER", (i - 2.5) * 24, -12 + su * 52)
          safeCall(sp.SetAlpha, sp, (1 - su) * 0.96)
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

  -- 8b. WIN Payoff: Warm golden tabletop flash/fade wash + 14 falling/bouncing gleaming gold coins!
  if a.winCoins then
    a.winCoins.t = a.winCoins.t + d
    local t = a.winCoins.t
    local dur = a.winCoins.dur
    local u = clamp(t / dur, 0, 1)
    if UI.flashSolid then
      local fu = clamp(t / 0.72, 0, 1)
      if fu < 1 then
        local fa = fu < 0.14 and lerp(0, 0.34, fu / 0.14) or lerp(0.34, 0, easeOutCubic((fu - 0.14) / 0.86))
        paintTex(UI.flashSolid, { 1.00, 0.86, 0.32, fa })
        UI.flashSolid:Show()
      else
        UI.flashSolid:Hide()
      end
    end
    if UI.flashWash then
      local wu = clamp(t / 1.15, 0, 1)
      if wu < 1 then
        local wa = wu < 0.16 and lerp(0, 0.78, wu / 0.16) or lerp(0.78, 0, easeOutCubic((wu - 0.16) / 0.84))
        UI.flashWash:Show()
        safeCall(UI.flashWash.SetVertexColor, UI.flashWash, 1.00, 0.88, 0.36, 1)
        safeCall(UI.flashWash.SetAlpha, UI.flashWash, max(0, wa))
      else
        UI.flashWash:Hide()
      end
    end
    if UI.winCoins and UI.showerLayer then
      for i, cfg in ipairs(WIN_COIN_PRESETS) do
        local coin = UI.winCoins[i]
        if coin then
          local ct = t - cfg.delay
          local life = dur - cfg.delay
          if ct >= 0 and ct < life then
            local cu = ct / max(0.01, life)
            local x = cfg.x0 + cfg.vx * ct
            local y = cfg.y0 + cfg.vy0 * ct - 0.5 * cfg.g * ct * ct
            local bounced = false
            if y < cfg.floorY then
              local dist = max(1, cfg.y0 - cfg.floorY)
              local tHit = math.sqrt(2 * dist / cfg.g)
              local bt = max(0, ct - tHit)
              local vBounce = cfg.g * tHit * 0.42
              y = cfg.floorY + vBounce * bt - 0.5 * cfg.g * bt * bt
              if y < cfg.floorY then y = cfg.floorY end
              bounced = (bt < 0.18)
            end
            local flipW = max(0.28, abs(cos(ct * cfg.flip + i * 0.7)))
            local w = max(6, floor(cfg.size * flipW + 0.5))
            local ca = cu < 0.08 and (cu / 0.08) or (cu > 0.74 and (1 - (cu - 0.74) / 0.26) or 1)
            coin:Show()
            coin:SetSize(w, cfg.size)
            coin:ClearAllPoints()
            coin:SetPoint("TOP", UI.showerLayer, "TOP", x, y)
            safeCall(coin.SetRotation, coin, ct * cfg.spin)
            if bounced then
              safeCall(coin.SetVertexColor, coin, 1.00, 0.98, 0.72, 1)
            else
              safeCall(coin.SetVertexColor, coin, 1.00, 0.94, 0.68, 1)
            end
            safeCall(coin.SetAlpha, coin, clamp(ca, 0, 1))
          else
            coin:Hide()
          end
        end
      end
    end
    if u >= 1 then
      hideCoinAndEmberPools()
      a.winCoins = nil
    end
  end

  -- 9. BUST / LOSE Payoff: crimson JuiceEmberBurst flash + crimson-charcoal dim-out
  if a.bustBurst then
    a.bustBurst.t = a.bustBurst.t + d
    local u = clamp(a.bustBurst.t / a.bustBurst.dur, 0, 1)
    if UI.emberTex then
      local eu = clamp(a.bustBurst.t / 0.48, 0, 1)
      if eu < 1 then
        local sz = lerp(64, 178, easeOutCubic(eu))
        UI.emberTex:Show()
        UI.emberTex:SetSize(sz, sz)
        safeCall(UI.emberTex.SetVertexColor, UI.emberTex, 1.0, 0.22, 0.16, 1)
        safeCall(UI.emberTex.SetAlpha, UI.emberTex, (1 - eu) * 0.92)
      else
        UI.emberTex:Hide()
      end
    end
    if UI.dimOverlay then
      local da = u < 0.25 and lerp(0, 0.46, u / 0.25) or lerp(0.46, 0.28, (u - 0.25) / 0.75)
      paintTex(UI.dimOverlay, { 0.18, 0.02, 0.02, da })
      UI.dimOverlay:Show()
    end
    if u >= 1 then
      if UI.emberTex then UI.emberTex:Hide() end
      a.bustBurst = nil
    end
  end

  -- 9b. BUST / LOSE Payoff: Crimson-ember flash/fade + scattered tumbling coins & falling glowing embers!
  if a.loseCoins then
    a.loseCoins.t = a.loseCoins.t + d
    local t = a.loseCoins.t
    local dur = a.loseCoins.dur
    local u = clamp(t / dur, 0, 1)
    if UI.flashSolid then
      local fu = clamp(t / 0.78, 0, 1)
      if fu < 1 then
        local fa = fu < 0.14 and lerp(0, 0.36, fu / 0.14) or lerp(0.36, 0, easeOutCubic((fu - 0.14) / 0.86))
        paintTex(UI.flashSolid, { 0.88, 0.10, 0.08, fa })
        UI.flashSolid:Show()
      else
        UI.flashSolid:Hide()
      end
    end
    if UI.flashWash then
      local wu = clamp(t / 0.95, 0, 1)
      if wu < 1 then
        local wa = wu < 0.14 and lerp(0, 0.74, wu / 0.14) or lerp(0.74, 0, easeOutCubic((wu - 0.14) / 0.86))
        UI.flashWash:Show()
        safeCall(UI.flashWash.SetVertexColor, UI.flashWash, 1.00, 0.18, 0.10, 1)
        safeCall(UI.flashWash.SetAlpha, UI.flashWash, max(0, wa))
      else
        UI.flashWash:Hide()
      end
    end
    if UI.winCoins and UI.showerLayer then
      for i = 1, #UI.winCoins do
        local coin = UI.winCoins[i]
        local cfg = LOSE_COIN_PRESETS[i]
        if coin and cfg then
          local ct = t - cfg.delay
          local life = dur - cfg.delay
          if ct >= 0 and ct < life then
            local cu = ct / max(0.01, life)
            local x = cfg.x0 + cfg.vx * ct
            local y = cfg.y0 + cfg.vy0 * ct - 0.5 * cfg.g * ct * ct
            if y < -316 then y = -316 end
            local flipW = max(0.28, abs(cos(ct * cfg.flip + i * 0.9)))
            local w = max(6, floor(cfg.size * flipW + 0.5))
            local ca = cu < 0.08 and (cu / 0.08) or (cu > 0.62 and (1 - (cu - 0.62) / 0.38) or 1)
            coin:Show()
            coin:SetSize(w, cfg.size)
            coin:ClearAllPoints()
            coin:SetPoint("TOP", UI.showerLayer, "TOP", x, y)
            safeCall(coin.SetRotation, coin, ct * cfg.spin)
            safeCall(coin.SetVertexColor, coin, 0.78, 0.54, 0.42, 1)
            safeCall(coin.SetAlpha, coin, clamp(ca, 0, 1))
          else
            coin:Hide()
          end
        elseif coin then
          coin:Hide()
        end
      end
    end
    if UI.loseEmbers and UI.showerLayer then
      for i, cfg in ipairs(LOSE_EMBER_PRESETS) do
        local em = UI.loseEmbers[i]
        if em then
          local et = t - cfg.delay
          local life = dur - cfg.delay
          if et >= 0 and et < life then
            local eu = et / max(0.01, life)
            local x = cfg.x0 + cfg.vx * et + sin(et * 9 + i) * 6
            local y = cfg.y0 + cfg.vy0 * et - 0.5 * cfg.g * et * et
            if y < -312 then y = -312 end
            local flicker = 0.72 + 0.28 * sin(et * 22 + i * 1.7)
            local ea = (eu < 0.12 and (eu / 0.12) or (1 - (eu - 0.12) / 0.88)) * flicker
            em:Show()
            em:SetSize(cfg.size + 6, cfg.size + 6)
            em:ClearAllPoints()
            em:SetPoint("TOP", UI.showerLayer, "TOP", x, y)
            safeCall(em.SetVertexColor, em, cfg.r, cfg.gC, cfg.b, 1)
            safeCall(em.SetAlpha, em, clamp(ea * 1.15, 0, 1))
          else
            em:Hide()
          end
        end
      end
    end
    if u >= 1 then
      hideCoinAndEmberPools()
      a.loseCoins = nil
    end
  end

  -- 9c. High-Impact Outcome Ribbon / Seal Stamp pop & optional auto-fade (POT MATCHED!)
  if a.outcomePop and UI.outcomeStamp then
    a.outcomePop.t = a.outcomePop.t + d
    local op = a.outcomePop
    local pu = clamp(op.t / op.popDur, 0, 1)
    local s
    if op.mode == "lose" then
      s = lerp(1.48, 1.00, easeOutBack(pu, 1.1))
    else
      if pu < 0.65 then
        s = lerp(0.60, 1.14, easeOutCubic(pu / 0.65))
      else
        s = lerp(1.14, 1.00, (pu - 0.65) / 0.35)
      end
    end
    safeCall(UI.outcomeStamp.SetScale, UI.outcomeStamp, s)
    if op.autoHideDur then
      if op.t >= op.autoHideDur then
        hideOutcomeStamp()
        a.outcomePop = nil
      elseif op.t > op.autoHideDur - 0.32 then
        local fa = clamp((op.autoHideDur - op.t) / 0.32, 0, 1)
        safeCall(UI.outcomeStamp.SetAlpha, UI.outcomeStamp, fa)
        if UI.outcomeAura then safeCall(UI.outcomeAura.SetAlpha, UI.outcomeAura, fa * 0.72) end
      end
    elseif pu >= 1 then
      safeCall(UI.outcomeStamp.SetScale, UI.outcomeStamp, 1)
      a.outcomePop = nil
    end
  end

  -- 10. Wager Pot spring pop-in (0.82 -> 1.14 -> 1.0)
  if a.potPop and UI.potHolder then
    a.potPop.t = a.potPop.t + d
    local u = clamp(a.potPop.t / a.potPop.dur, 0, 1)
    local s
    if u < 0.58 then
      s = lerp(0.82, 1.14, easeOutCubic(u / 0.58))
    else
      s = lerp(1.14, 1.00, (u - 0.58) / 0.42)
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
      local gu = clamp(a.potMatch.t / 0.58, 0, 1)
      if gu < 1 then
        UI.potGlow:Show()
        safeCall(UI.potGlow.SetVertexColor, UI.potGlow, 1.0, 0.86, 0.34, 1)
        safeCall(UI.potGlow.SetAlpha, UI.potGlow, (1 - gu) * 0.92)
      else
        UI.potGlow:Hide()
      end
    end
    if UI.potSparks and not a.winBurst then
      for i, sp in ipairs(UI.potSparks) do
        local st = a.potMatch.t - (i - 1) * 0.08
        if st >= 0 and st < 0.85 then
          local su2 = st / 0.85
          sp:Show()
          sp:ClearAllPoints()
          sp:SetPoint("CENTER", UI.potHolder, "CENTER", (i - 2.5) * 26, -10 + su2 * 56)
          safeCall(sp.SetAlpha, sp, (1 - su2) * 0.96)
        else
          sp:Hide()
        end
      end
    end
    if u >= 1 then
      safeCall(UI.potHolder.SetScale, UI.potHolder, 1)
      if UI.potGlow then UI.potGlow:Hide() end
      if UI.potSparks and not a.winBurst then
        for _, sp in ipairs(UI.potSparks) do sp:Hide() end
      end
      a.potMatch = nil
    end
  end

  -- 12. Win / Lose Seated Tabletop Bounty Slide Animation
  if a.potSlide and UI.potHolder and UI.potStage then
    a.potSlide.t = a.potSlide.t + d
    local u = clamp(a.potSlide.t / a.potSlide.dur, 0, 1)
    local e = easeOutCubic(u)
    if a.potSlide.dir == "win" then
      UI.potHolder:ClearAllPoints()
      UI.potHolder:SetPoint("TOP", UI.potStage, "TOP", lerp(0, -14, e), lerp(POT_BASE_Y, POT_BASE_Y - 4, e))
      safeCall(UI.potHolder.SetScale, UI.potHolder, lerp(1.0, 1.08, e))
      safeCall(UI.potHolder.SetAlpha, UI.potHolder, 1)
    else
      UI.potHolder:ClearAllPoints()
      UI.potHolder:SetPoint("TOP", UI.potStage, "TOP", lerp(0, 12, e), lerp(POT_BASE_Y, POT_BASE_Y + 3, e))
      safeCall(UI.potHolder.SetScale, UI.potHolder, lerp(1.0, 0.92, e))
      safeCall(UI.potHolder.SetAlpha, UI.potHolder, lerp(1.0, 0.68, e))
    end
    if u >= 1 then
      a.potSlide = nil
    end
  end

  -- 12b. Smooth Eased Hover & Press Tween for Big Hero Roll Button (0 idle CPU once settled!)
  if a.rollHover and UI.rollBtn then
    local rb = UI.rollBtn
    local en = isBtnEnabled(rb)
    local targetScale = (not en) and 1.00 or (rb._pressed and 0.95 or (rb._hovered and 1.055 or 1.00))
    local targetHoverT = (en and (rb._hovered or rb._pressed)) and 1.0 or 0.0
    local targetY = (en and rb._pressed) and 6 or 8
    local curScale = rb._curScale or 1.0
    local curHoverT = rb._hoverT or 0.0
    local curY = rb._curY or 8
    local k = min(1, d * 18)
    curScale = lerp(curScale, targetScale, k)
    curHoverT = lerp(curHoverT, targetHoverT, k)
    curY = lerp(curY, targetY, k)
    if abs(curScale - targetScale) < 0.002 and abs(curHoverT - targetHoverT) < 0.006 and abs(curY - targetY) < 0.08 then
      curScale, curHoverT, curY = targetScale, targetHoverT, targetY
      a.rollHover = nil
    end
    rb._curScale, rb._hoverT, rb._curY = curScale, curHoverT, curY
    safeCall(rb.SetScale, rb, curScale)
    if UI.frame then
      rb:ClearAllPoints()
      rb:SetPoint("CENTER", UI.frame, "BOTTOM", 0, curY)
    end
    applyHeroHoverVisual(rb, en)
  end

  -- 13. Escalating Stakes Ambient Atmosphere & Hero Roll Button Breathing Pulse
  local mode, myTurn = currentStakesMode()
  if mode == "coinflip" and not a.roll and not a.winBurst and not a.bustBurst then
    local pulse = 0.5 + 0.5 * sin(a.ambientTime * 4.4)
    if UI.rollerAura and not a.wellShimmer then
      UI.rollerAura:Show()
      safeCall(UI.rollerAura.SetVertexColor, UI.rollerAura, 1.0, 0.34, 0.16, 1)
      safeCall(UI.rollerAura.SetAlpha, UI.rollerAura, 0.24 + 0.26 * pulse)
    end
    local lone = UI.diceTiles and UI.diceTiles[1]
    if lone and not a.tilePunches[1] then
      local breath = 1.0 + 0.038 * (0.5 + 0.5 * sin(a.ambientTime * 3.1))
      safeCall(lone.SetScale, lone, breath)
    end
    if UI.raysTex then
      UI.raysTex:Show()
      safeCall(UI.raysTex.SetVertexColor, UI.raysTex, 1.0, 0.42, 0.20, 1)
      safeCall(UI.raysTex.SetRotation, UI.raysTex, a.ambientTime * 0.55)
      safeCall(UI.raysTex.SetAlpha, UI.raysTex, 0.26 + 0.16 * pulse)
    end
  elseif mode == "tense" and not a.wellShimmer and not a.roll then
    local beat = 0.5 + 0.5 * sin(a.ambientTime * 3.6)
    if UI.rollerAura then
      UI.rollerAura:Show()
      safeCall(UI.rollerAura.SetVertexColor, UI.rollerAura, 1.0, 0.72, 0.20, 1)
      safeCall(UI.rollerAura.SetAlpha, UI.rollerAura, 0.14 + 0.20 * beat)
    end
    if UI.raysTex and not a.winBurst then UI.raysTex:Hide() end
  else
    if not a.wellShimmer and UI.rollerAura then UI.rollerAura:Hide() end
    if UI.raysTex and not a.winBurst then UI.raysTex:Hide() end
  end

  -- Radiant golden FavorGlow behind Hero RP Roll button when hovered OR breathing on your turn
  if UI.rollBtnGlow and UI.rollBtn then
    local rb = UI.rollBtn
    local en = isBtnEnabled(rb)
    local hT = en and (rb._hoverT or (rb._hovered and 1 or 0)) or 0
    if en and hT > 0.02 then
      local ga = 0.88 * hT
      if rb._pressed then
        safeCall(UI.rollBtnGlow.SetVertexColor, UI.rollBtnGlow, 1.00, 0.52, 0.18, 1)
        ga = 0.94
      else
        safeCall(UI.rollBtnGlow.SetVertexColor, UI.rollBtnGlow, 1.00, 0.88, 0.36, 1)
      end
      UI.rollBtnGlow:SetSize(lerp(244, 272, hT), lerp(86, 98, hT))
      UI.rollBtnGlow:Show()
      safeCall(UI.rollBtnGlow.SetAlpha, UI.rollBtnGlow, ga)
    elseif myTurn and not UI.animating then
      local tp = 0.32 + 0.42 * (0.5 + 0.5 * sin(a.ambientTime * 4.2))
      UI.rollBtnGlow:SetSize(244, 86)
      UI.rollBtnGlow:Show()
      safeCall(UI.rollBtnGlow.SetVertexColor, UI.rollBtnGlow, 1.00, 0.84, 0.34, 1)
      safeCall(UI.rollBtnGlow.SetAlpha, UI.rollBtnGlow, tp)
    else
      UI.rollBtnGlow:SetSize(244, 86)
      UI.rollBtnGlow:Hide()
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

-- Triggers cup-shake wind-up + staggered left-to-right obsidian digit lock-in animation.
function UI.animateRoll(val, cap, who, isLoss, isWin, fromEvent, isPeer, isOwn)
  local finalVal = max(1, floor(tonumber(val) or 1))
  local maxCap = max(2, floor(tonumber(cap) or UI.DEFAULT_CAP))
  local _, _, rp, DR = deps()
  local me = DR and rp and DR.short(safeCall(rp.me)) or nil
  local roller = DR and DR.short(who) or who
  local isMe = (me and roller and string.lower(me) == string.lower(roller)) and true or false
  if isOwn ~= nil then isMe = isOwn end

  local resolvedLoss = (isLoss == true)
  local resolvedWin = (isWin == true)
  if finalVal == 1 and not resolvedLoss and not resolvedWin and not isPeer then
    if isMe then
      resolvedLoss = true
    elseif roller and me then
      resolvedWin = true
    else
      resolvedLoss = true
    end
  end

  if not UI.frame or not UI.frame:IsShown() then
    if isPeer then return false end
    if UI.frame then
      local tc, ec = diceColorFor(finalVal, maxCap, resolvedLoss, resolvedWin)
      setTilesDisplay(finalVal, maxCap, tc, ec, UI.tileCountForCap(finalVal), false)
    end
    if DR and DR.game then
      fireOutcomeSoundAndPayoff(finalVal, maxCap, resolvedLoss, resolvedWin, false)
    end
    return true
  end

  local nDigits = UI.tileCountForCap(finalVal)
  local digits = splitDigits(finalVal, nDigits)
  -- Slide smoothly from previous tile count -> new tile count BEFORE updating outcome!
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
    isMe = isMe,
    isLoss = resolvedLoss,
    isWin = resolvedWin,
    isSpectator = (isPeer and not resolvedLoss and not resolvedWin) and true or false,
    fromEvent = fromEvent and true or false,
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

  -- Suspenseful non-spoiler banner & hero button state while rollers spin!
  if UI.turnText then
    if isMe or not roller then
      UI.turnText:SetText("ROLLING 1-" .. tostring(maxCap) .. "...")
      local tc = maxCap == 2 and STYLE.coinText or STYLE.goldText
      UI.turnText:SetTextColor(tc[1], tc[2], tc[3])
    else
      UI.turnText:SetText(tostring(roller) .. " ROLLING 1-" .. tostring(maxCap) .. "...")
      UI.turnText:SetTextColor(STYLE.ivoryText[1], STYLE.ivoryText[2], STYLE.ivoryText[3])
    end
    setStatusGlow(maxCap == 2 and "coinflip" or "rolling")
  end
  if UI.rollBtn then
    UI.rollBtn.labelText:SetText("ROLLING...")
    setBtnEnabled(UI.rollBtn, false, STYLE.btnHero)
  end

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
    UI._anim.potMatch = { t = 0, dur = 1.05 }
    showOutcomeStamp("matched", "POT MATCHED!", true, 1.25)
    ensureUpdate()
  end
end

-- ------------------------------------------------------- wager pot display --

local function updatePotVisual(wagerStr, animatePop, friendly)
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

  local hasCoins = (info.path ~= nil)
  if UI.potTex then
    if hasCoins then
      safeCall(UI.potTex.SetTexture, UI.potTex, info.path)
      UI.potTex:Show()
      if UI.potShadow then UI.potShadow:Show() end
      if UI.potTableGlow then
        UI.potTableGlow:Show()
        local ga = 0.24 + min(0.28, (info.tier or 1) * 0.028)
        safeCall(UI.potTableGlow.SetAlpha, UI.potTableGlow, ga)
      end
      if UI.potTray then UI.potTray:Hide() end
    else
      safeCall(UI.potTex.SetTexture, UI.potTex, nil)
      UI.potTex:Hide()
      if UI.potShadow then UI.potShadow:Hide() end
      if UI.potTableGlow then UI.potTableGlow:Hide() end
      if UI.potTray then UI.potTray:Show() end
    end
  end
  if UI.potLabel then
    if wClean ~= "" then
      UI.potLabel:SetText(wClean .. " - " .. tostring(info.label or "Bounty"))
      UI.potLabel:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
    else
      UI.potLabel:SetText(friendly and "Friendly Stakes" or "Open Stakes")
      UI.potLabel:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
    end
  end
  if UI.potMatchText and not UI._anim.potMatch and not UI._anim.potSlide then
    local g = DR and DR.current() or nil
    if g and g.state == "won" and not UI.animating then
      UI.potMatchText:SetText("POT WON!")
      UI.potMatchText:SetTextColor(STYLE.emeraldText[1], STYLE.emeraldText[2], STYLE.emeraldText[3])
    elseif g and g.state == "lost" and not UI.animating then
      UI.potMatchText:SetText("POT LOST")
      UI.potMatchText:SetTextColor(STYLE.crimsonText[1], STYLE.crimsonText[2], STYLE.crimsonText[3])
    elseif g and g.opponentAccepted then
      UI.potMatchText:SetText("Pot Matched!")
      UI.potMatchText:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
    else
      UI.potMatchText:SetText(friendly and "For Fun" or tierKey == "none" and wClean == "" and "Opponent Picks" or "On The Table")
      UI.potMatchText:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
    end
  end
  if animatePop and (prevTier ~= tierKey or prevText ~= wClean) and UI.frame:IsShown() then
    UI._anim.potPop = { t = 0, dur = 0.24 }
    ensureUpdate()
  end
end

-- ----------------------------------------- collapsible stakes drawer & form --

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

local function syncStakesButton()
  if not UI.stakesBtn then return end
  local _, _, _, DR = deps()
  local g = DR and (DR.game or DR.stalled) or nil
  if g and (g.state == "won" or g.state == "lost") then g = nil end
  if not g and DR and not DR.current() then g = DR.invite() end
  local setupWager, setupOpen, setupCap = readSetup()
  local wText, cVal
  if g then
    if g.stagedSet then
      wText = (g.stagedWager and g.stagedWager ~= "") and g.stagedWager or (g.stagedFriendly and "Friendly" or "Open")
    else
      wText = (g.wager and g.wager ~= "") and g.wager or (g.openWager and "Open" or "Friendly")
    end
    cVal = floor(tonumber(g.startMax) or setupCap)
  else
    wText = setupOpen and "Open" or tostring(setupWager)
    cVal = setupCap
  end
  if #wText > 12 then wText = wText:sub(1, 10) .. ".." end
  local arrow = UI.isStakesDrawerOpen() and "^" or "v"
  UI.stakesBtn.labelText:SetText("Stakes: " .. wText .. " | 1-" .. tostring(cVal) .. " " .. arrow)
  local promptStakes = g ~= nil and g.openWager and not g.wager and not g.stagedSet
    and ((g.rolls or 0) == 0) and (g == (DR and DR.invite()) or g.opponentAccepted)
  applyBtnStyle(UI.stakesBtn, (UI.isStakesDrawerOpen() or promptStakes) and STYLE.stakesOpen or STYLE.stakesPill, true)
end

function UI.isStakesDrawerOpen()
  return (UI.setupCard and UI.setupCard:IsShown()) and true or false
end

local function syncGuideButton()
  if not UI.guideBtn then return end
  local open = (UI.guideFrame and UI.guideFrame:IsShown()) and true or false
  applyBtnStyle(UI.guideBtn, open and STYLE.chipActive or STYLE.chipIdle, true)
  local ui = deps()
  if ui and ui.tip then
    ui.tip(UI.guideBtn, open and "Hide Rules" or "How to Play",
      open and "Return to the Deathroll table." or "Open illustrated Deathroll rules with roll examples.")
  end
end

function UI.isGuideOpen()
  return (UI.guideFrame and UI.guideFrame:IsShown()) and true or false
end

function UI.closeGuide()
  if not UI.guideFrame then return false end
  UI.guideFrame:Hide()
  if UI.rollBtn then UI.rollBtn:Show() end
  syncGuideButton()
  return true
end

function UI.openGuide()
  if not UI.guideFrame then return false end
  UI.closeStakesDrawer()
  UI.guideFrame:Show()
  if UI.rollBtn then UI.rollBtn:Hide() end
  syncGuideButton()
  return true
end

function UI.toggleGuide()
  if UI.isGuideOpen() then
    return UI.closeGuide()
  end
  return UI.openGuide()
end

function UI.openStakesDrawer()
  if not UI.setupCard then return false end
  if UI.isGuideOpen() then UI.closeGuide() end
  UI.setupCard:Show()
  syncWagerHint()
  syncStakesButton()
  return true
end

function UI.closeStakesDrawer()
  if not UI.setupCard then return false end
  if UI.wagerBox then safeCall(UI.wagerBox.ClearFocus, UI.wagerBox) end
  if UI.capBox then safeCall(UI.capBox.ClearFocus, UI.capBox) end
  UI.setupCard:Hide()
  syncStakesButton()
  return true
end

function UI.toggleStakesDrawer()
  if UI.isStakesDrawerOpen() then
    return UI.closeStakesDrawer()
  end
  return UI.openStakesDrawer()
end

local nameOpenStake, stageOfferWager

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

local function isTavernMusicMuted()
  if type(ns) == "table" and ns.RpDeathrollAudio and type(ns.RpDeathrollAudio.isMusicMuted) == "function" then
    local ok, v = pcall(ns.RpDeathrollAudio.isMusicMuted)
    if ok then return v and true or false end
  end
  return false
end

local function syncMusicButton()
  if not UI.musicBtn then return end
  local muted = isTavernMusicMuted()
  UI.musicBtn.labelText:SetText("Music")
  applyBtnStyle(UI.musicBtn, muted and STYLE.chipIdle or STYLE.chipActive, true)
  local ui = deps()
  if ui and ui.tip then
    ui.tip(UI.musicBtn, muted and "Tavern Music: Off" or "Tavern Music: On",
      muted and "Click to turn on cozy hearth fire & quiet tavern lute."
        or "Click to turn off tavern hearth & lute background music.")
  end
end

function UI.toggleMusic()
  local DRA = type(ns) == "table" and ns.RpDeathrollAudio or nil
  if DRA and type(DRA.setMusicMuted) == "function" then
    pcall(DRA.setMusicMuted, not isTavernMusicMuted())
  end
  playDrSound("ui_click", {})
  syncMusicButton()
end

local function syncSocialButton()
  if not UI.socialBtn then return end
  local on = UI.isSocialEnabled()
  UI.socialBtn.labelText:SetText(on and "Social" or "Solo")
  applyBtnStyle(UI.socialBtn, on and STYLE.chipActive or STYLE.btnBronze, true)
  local ui = deps()
  if ui and ui.tip then
    ui.tip(UI.socialBtn, on and "Social Badge: On" or "Social Badge: Off",
      on and "Show a clickable Tavern Dice badge when a group Deathroll is nearby. Click to turn off."
        or "Hide nearby group Deathroll badges. Direct offers to you still open.")
  end
end

local function shortTabCoin(copper)
  local DR = ns.RpDeathroll
  local a = math.abs(math.floor(tonumber(copper) or 0))
  if a >= 10000 and a % 10000 == 0 then return math.floor(a / 10000) .. "g" end
  if a >= 100000 then return math.floor(a / 10000) .. "g" end
  if DR and type(DR.money) == "function" then return DR.money(a) end
  return math.floor(a / 10000) .. "g"
end

local function syncTabButton()
  if not UI.tabBtn then return end
  local TL = ns.tradeLedger
  local DR = ns.RpDeathroll
  local g = DR and DR.current and DR.current() or nil
  local opp = g and (g.opponentFull or g.opponent) or nil
  local sum = (TL and type(TL.gameSummary) == "function") and TL.gameSummary(opp) or nil
  local label = "Tab"
  local style = STYLE.chipIdle
  local tipTitle = "Game Tab"
  local tipBody = "No open game debts. Click to open Trade Ledger (/ff ledger)."
  if sum then
    local bal = sum.focusBalance ~= 0 and sum.focusBalance or sum.net
    if bal < 0 then
      label = "Tab -" .. shortTabCoin(-bal)
      style = STYLE.btnCrimson
      tipTitle = "Game Tab: You Owe " .. shortTabCoin(-bal)
      tipBody = "Click to open Trade Ledger, start trade, and pay with 1 click."
    elseif bal > 0 then
      label = "Tab +" .. shortTabCoin(bal)
      style = STYLE.chipActive
      tipTitle = "Game Tab: Owed " .. shortTabCoin(bal)
      tipBody = "Click to view your tavern tally in Trade Ledger."
    elseif sum.debtors > 0 then
      label = "Tab (" .. sum.debtors .. ")"
      style = STYLE.chipActive
      tipTitle = "Game Tab: " .. sum.debtors .. " Open"
      tipBody = "Click to view and settle your Deathroll and Liar's Dice tabs."
    end
  end
  UI.tabBtn.labelText:SetText(label)
  applyBtnStyle(UI.tabBtn, style, true)
  local ui = deps()
  if ui and ui.tip then ui.tip(UI.tabBtn, tipTitle, tipBody) end
end

function UI.toggleSocial()
  local nextOn = not UI.isSocialEnabled()
  UI.setSocialEnabled(nextOn)
  syncSocialButton()
  if not nextOn and UI.watchBadge and UI.watchBadge:IsShown() and not UI.watchBadge._directOffer then
    UI.hideWatchBadge()
  end
  UI.setStatus(nextOn and "Social badge ON: nearby group Deathrolls show a clickable dice icon."
    or "Social badge OFF: nearby group badges hidden (direct offers still open).")
  return UI.isSocialEnabled()
end

function UI.toggleMute()
  local wasMuted = isAudioMuted()
  local nextMuted = not wasMuted
  if not wasMuted then playDrSound("ui_click", { button = "SFX" }) end
  UI._localMuted = nextMuted
  if type(ns) == "table" and ns.RpDeathrollAudio and type(ns.RpDeathrollAudio.setMuted) == "function" then
    pcall(ns.RpDeathrollAudio.setMuted, nextMuted)
  end
  if not nextMuted then playDrSound("ui_click", { button = "SFX" }) end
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
      stageOfferWager(spec.wager)
      UI.refresh()
      nameOpenStake(spec.wager)
      return true
    end
  end
  return false
end
UI.applyWagerPreset = UI.applyPreset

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
  -- Keep compact display if very long
  if #parts > 6 then
    local trimmed = { parts[1], "..." }
    for i = #parts - 3, #parts do
      trimmed[#trimmed + 1] = parts[i]
    end
    return table.concat(trimmed, " -> ")
  end
  return table.concat(parts, " -> ")
end

local function friendlyTargetShort()
  local _, _, _, DR = deps()
  return DR and DR.short(safeCall(DR.friendlyTarget)) or nil
end

function UI.setStatus(msg)
  if UI.statusText then
    UI.statusText:SetText(msg or "Shift: Party/Raid  |  Alt: Emote  |  Esc: Close")
  end
end

-- The big button's label, in a size its art holds ("ACCEPT & ROLL 1-1000" is a long one).
local function setHeroLabel(text)
  if not UI.rollBtn then return end
  local n = #text
  local size = n <= 13 and 17 or n <= 15 and 14 or n > 21 and 10 or (n > 16 and not text:find("^ACCEPT")) and 11 or 12
  if UI._heroSize ~= size then
    UI._heroSize = size
    setTileFont(UI.rollBtn.labelText, size)
  end
  UI.rollBtn.labelText:SetText(text)
end

local function setHero(text, on, style)
  setHeroLabel(text)
  setBtnEnabled(UI.rollBtn, on, style or (on and STYLE.btnHero or STYLE.btnBronze))
end

local function nowSec()
  return tonumber(safeCall(GetTime)) or 0
end

-- A press that changes what the big button does holds it for a moment, so a double-click never also rolls.
UI.HERO_HOLD = 0.5
local function holdHero()
  UI._heroHeldUntil = nowSec() + UI.HERO_HOLD
end

-- The match's stake and cap into the drawer's boxes, where Rematch reads them.
local function setBoxes(m)
  if type(m) ~= "table" then return end
  UI._syncingBoxes = true
  if UI.wagerBox then UI.wagerBox:SetText(m.wager or (m.friendly and "friendly") or "") end
  if UI.capBox and m.startMax then UI.capBox:SetText(("%.0f"):format(m.startMax)) end
  UI._syncingBoxes = false
  syncWagerHint()
  highlightPresets()
end

-- A stake picked while an open wager is on the table names it, once, for both players.
stageOfferWager = function(text)
  local _, _, _, DR = deps()
  if not DR or DR.current() then return end
  local offer = DR.invite()
  if not (offer and (offer.rolls or 0) == 0) then return end
  text = trim(text)
  if text == "" then
    offer.stagedSet, offer.stagedWager, offer.stagedOpen, offer.stagedFriendly = nil, nil, nil, nil
    return
  end
  if select(2, DR.parseStake(text)) then return end
  local w, openW, fr = DR.readWager(text, true)
  if openW then
    offer.stagedSet, offer.stagedWager, offer.stagedOpen, offer.stagedFriendly = nil, nil, nil, nil
  else
    offer.stagedSet, offer.stagedWager, offer.stagedOpen, offer.stagedFriendly = true, w, false, fr
  end
end

nameOpenStake = function(text)
  local _, _, _, DR = deps()
  text = trim(text)
  if not (DR and type(DR.setStake) == "function") or text == "" then return end
  if not DR.game then
    local offer = DR.invite()
    if offer and (offer.rolls or 0) == 0 then
      if select(2, DR.parseStake(text)) then
        UI.setStatus(DR.STAKE_HELP)
      else
        stageOfferWager(text)
        UI.refresh()
        UI.setStatus("Wager staged: " .. tostring(offer.stagedWager or "friendly") .. ". Click Accept to lock in.")
      end
    end
    return
  end
  local ok, why = DR.setStake(text)
  if ok then
    UI.refresh()
    UI.setStatus("Stake set: " .. (DR.game and DR.game.wager or "friendly") .. ".")
  elseif why then
    UI.setStatus(why)
  end
end

function UI.doneWithStakes()
  if UI.wagerBox then nameOpenStake(safeCall(UI.wagerBox.GetText, UI.wagerBox)) end
  UI.closeStakesDrawer()
end

-- -------------------------------------------------------------- UI actions --

local function resetPotHolderPose()
  UI._anim.potSlide = nil
  UI._anim.winCoins = nil
  UI._anim.loseCoins = nil
  hideOutcomeStamp()
  hideCoinAndEmberPools()
  if UI.potHolder and UI.potStage then
    UI.potHolder:ClearAllPoints()
    UI.potHolder:SetPoint("TOP", UI.potStage, "TOP", 0, POT_BASE_Y)
    safeCall(UI.potHolder.SetScale, UI.potHolder, 1)
    safeCall(UI.potHolder.SetAlpha, UI.potHolder, 1)
  end
  if UI.dimOverlay then UI.dimOverlay:Hide() end
end

-- Sends a gamble action. When it can't go, the status line says why and the table stays as it was.
local function send(action, opts, done)
  local _, _, rp = deps()
  if not (rp and type(rp.sendGamble) == "function") then return false end
  opts = opts or {}
  opts.forceAction = action
  local why = rp.sendGamble("", rp.shift(), rp.alt(), opts)
  if not why then UI.closeStakesDrawer() end
  UI.refresh(true)
  UI.setStatus(why or done)
  return not why
end

local function setupOpts(opponent)
  local wager, openWager, startMax = readSetup()
  return { wager = wager, openWager = openWager, startMax = startMax, opponent = opponent }
end

-- Offer; while a roll waits for your word it's Skip instead.
function UI.doOfferOnly()
  local _, _, _, DR = deps()
  if DR and DR.claim() then
    DR.claimNo()
    holdHero()
    UI.refresh()
    return
  end
  send("offer_only", setupOpts(), "Offer sent - waiting to accept & set wager.")
end

function UI.doSecondaryAction()
  local _, _, _, DR = deps()
  if DR and DR.claim() then
    DR.claimNo()
    holdHero()
    UI.refresh()
    return
  end
  local g = DR and DR.game or nil
  if g and g.state == "opening" and g.offerOnly and not g.opponentAccepted then
    UI.doRoll()
    return
  end
  UI.doOfferOnly()
end

function UI.doOfferAndRoll()
  local opts = setupOpts()
  UI.doOfferOnly()
end

function UI.doAccept()
  local _, _, _, DR = deps()
  local offer = DR and DR.invite() or nil
  if not offer then return end
  local takeover = (offer.lastRoll ~= nil and #(offer.history or {}) > 1)
  if takeover then
    send("accept", { takeover = true }, "Rolling 1-" .. tostring(offer.cap) .. "...")
    return
  end
  local opts = {}
  if offer.stagedSet then
    opts.wager, opts.friendly, opts.wagerChanged = offer.stagedWager, offer.stagedFriendly, true
  elseif UI.isStakesDrawerOpen() and UI.wagerBox then
    local txt = trim(safeCall(UI.wagerBox.GetText, UI.wagerBox))
    if txt ~= "" and txt ~= (offer.wager or "") then
      if select(2, DR.parseStake(txt)) then UI.setStatus(DR.STAKE_HELP) return end
      local w, openW, fr = DR.readWager(txt, true)
      if not openW then opts.wager, opts.friendly, opts.wagerChanged = w, fr, true end
    end
  end
  local done = (offer.openWager and not offer.wager and not opts.wagerChanged)
    and "Accepted! Set the wager, then Roll"
    or ("Accepted! Ready to roll 1-" .. tostring(offer.cap) .. ".")
  send("accept", opts, done)
end

function UI.doRoll()
  local _, _, _, DR = deps()
  if not DR then return end
  local g = DR.game or DR.stalled
  if not g or (g.state ~= "opening" and not (g.state == "active" and g.turn == "me")) then
    UI.setStatus("Wait for your turn or offer a new match.")
    return
  end
  send("roll", nil, "Rolling 1-" .. tostring(g.cap or g.startMax or UI.DEFAULT_CAP) .. "...")
end

function UI.doClaim()
  local _, _, _, DR = deps()
  if not (DR and DR.claim()) then return end
  UI.closeStakesDrawer()
  DR.claimYes()
end

local function isOver(g)
  return g ~= nil and (g.state == "won" or g.state == "lost")
end

-- What the big button would do now: "claim", "accept", "rematch", "roll", "offer", or "wait" when it isn't your move.
-- An offer that names you comes before a rematch; an open one doesn't take a result off the table.
local function heroAction(DR)
  local g = DR.current()
  if DR.claim() then return "claim" end
  local offer, named, myRoll = DR.invite()
  if offer and (named or not g) then return myRoll and "accept" or "wait", offer end
  if not g then return "offer" end
  if isOver(g) then return "rematch" end
  if DR.rollPending() then return "wait" end
  if g.state == "opening" and g.offerOnly and not g.opponentAccepted then return "wait" end
  return (g.state == "opening" or g.turn == "me") and "roll" or "wait"
end

function UI.doHeroAction()
  local _, _, _, DR = deps()
  if not DR or nowSec() < (UI._heroHeldUntil or 0) then return end
  local act = heroAction(DR)
  if act == "claim" then UI.doClaim()
  elseif act == "accept" then UI.doAccept()
  elseif act == "rematch" then UI.doRematch()
  elseif act == "roll" then UI.doRoll()
  elseif act == "offer" then UI.doOfferOnly() end
  if act ~= "wait" then holdHero() end
end

function UI.doNudge()
  local _, _, _, DR = deps()
  local g = DR and (DR.game or DR.stalled) or nil
  if not (g and g.state == "active" and g.turn == "them") then return end
  send("nudge", nil, "Nudged " .. tostring(g.opponent or "opponent") .. ".")
end

-- Celebrate, or Concede: says it aloud and closes the match. The result stays up; no gold moves.
function UI.doReact()
  local _, _, _, DR = deps()
  local g = DR and DR.current() or nil
  if not isOver(g) or g.settled then return end
  local won = g.state == "won"
  send(won and "win" or "lose", nil, won and "Victory celebrated!" or DR.lossText(g))
end

-- The last opponent again, whoever is targeted now, for what the boxes say.
function UI.doRematch()
  local _, _, _, DR = deps()
  local last = DR and DR.lastMatch or nil
  if type(last) ~= "table" then return end
  send("rematch", setupOpts(last.opponentFull or last.opponent), "Rematch offered!")
end

-- Reset asks once before it throws away a result you haven't reacted to.
UI.RESET_ASK = 5
function UI.doReset()
  local _, _, _, DR = deps()
  if not DR then return end
  local g = DR.current()
  if isOver(g) and not g.settled and nowSec() > (UI._resetAskUntil or 0) then
    UI._resetAskUntil = nowSec() + UI.RESET_ASK
    UI.refresh()
    UI.setStatus(g.state == "won" and "Clear this win? Click again." or "Clear this loss? Click again.")
    return
  end
  UI._resetAskUntil = nil
  UI.closeStakesDrawer()
  local _, named = DR.invite()
  DR.reset({ broadcast = true, clearRemote = not (g and named) })
  UI.setStatus("Table cleared.")
end

-- --------------------------------------------------------------- refresh UI --

local function stakeWords(m)
  return m.wager or (m.friendly and "friendly stakes") or "an open wager"
end

local function setTurn(text, color)
  UI.turnText:SetText(text)
  UI.turnText:SetTextColor(color[1], color[2], color[3])
end

-- A finished match: yours to see until you clear it or start another.
local function drawResult(g, keepTiles, animateSlide)
  local won = g.state == "won"
  local staked = g.wager and g.wager ~= ""
  if won then
    setTurn("YOU WIN!" .. (staked and (" (+" .. g.wager .. ")") or ""), STYLE.emeraldText)
  else
    setTurn("BUST - ROLLED 1", STYLE.crimsonText)
  end
  local _, _, _, DR = deps()
  if g.settled then
    UI.setStatus(won and "Victory celebrated!" or DR.lossText(g))
  elseif won then
    UI.setStatus("Victory! Celebrate or click Rematch.")
  else
    UI.setStatus((staked and g.opponent) and ("You owe " .. g.opponent .. " " .. g.wager .. ". Concede or click Rematch.") or "Concede or click Rematch.")
  end
  setStatusGlow(won and "win" or "lose")
  if UI.outcomeStamp and not UI.outcomeStamp:IsShown() then
    showOutcomeStamp(won and "win" or "lose", won and (staked and ("+" .. g.wager .. " WON!") or "VICTORY!") or (staked and "POT LOST" or "BUSTED!"), false, nil)
  end
  if not keepTiles then
    local last = g.lastRoll
    if won then
      setTilesDisplay(last and last.val or 1, last and last.cap or 2, STYLE.emeraldText, { 0.42, 0.96, 0.56, 0.82 }, 1, animateSlide)
    else
      setTilesDisplay(1, last and last.cap or 2, STYLE.crimsonText, { 0.98, 0.34, 0.28, 0.82 }, 1, animateSlide)
    end
  end
end

-- Your match: whose turn, a roll waiting for your word, or gone quiet.
local function drawMatch(g, claim, keepTiles, animateSlide)
  local cap = floor(tonumber(g.cap) or tonumber(g.startMax) or UI.DEFAULT_CAP)
  local capStr = ("%.0f"):format(cap)
  local opp = g.opponent or "challenger"
  local mine = g.state == "opening" or g.turn == "me"
  local range = nil
  if claim then
    local who, val = string.upper(claim.line.who), ("%.0f"):format(claim.line.val)
    if claim.kind == "seat" then
      setTurn(who .. " ROLLED " .. val, STYLE.goldText)
      UI.setStatus("Seat " .. claim.line.who .. " if that roll was for your table, or skip it.")
    else
      setTurn((claim.side == "me" and "YOUR " or "YOUR OPPONENT'S ") .. val .. "?", STYLE.goldText)
      UI.setStatus("More than one " .. claim.line.who .. " here. Count that " .. val .. ", or skip it?")
    end
    setStatusGlow("ready")
  elseif g.stalled then
    setTurn((mine and "YOUR ROLL" or string.upper(opp)) .. " STALLED (1-" .. capStr .. ")", STYLE.mutedText)
    UI.setStatus(mine and ("Roll 1-" .. capStr .. " to go on, or Reset.") or ("Quiet for 3 minutes. Reset, or wait: a late roll still counts."))
    setStatusGlow("waiting")
  elseif g.state == "opening" and g.offerOnly and not g.opponentAccepted then
    setTurn(g.opponent and ("OFFERED TO " .. string.upper(g.opponent)) or "OFFER SENT - WAITING", STYLE.ivoryText)
    UI.setStatus(g.opponent and ("Offered to " .. g.opponent .. " - waiting to accept & set wager.") or "Offer sent - waiting to accept & set wager.")
    setStatusGlow("waiting")
  elseif g.state == "opening" and g.opponentAccepted and g.openWager and not g.wager and (g.rolls or 0) == 0 then
    setTurn("SET WAGER - 1-" .. capStr, STYLE.goldText)
    UI.setStatus("Accepted! Set the wager, then Roll")
    setStatusGlow("ready")
  elseif mine then
    if cap == 2 then
      setTurn("1-2 COINFLIP! YOUR ROLL", STYLE.coinText)
      UI.setStatus("1-2 coinflip! Roll 1 to bust, 2 to survive.")
      setStatusGlow("coinflip")
    else
      setTurn("YOUR ROLL - 1-" .. capStr, (cap <= 20) and STYLE.amberText or STYLE.goldText)
      setStatusGlow((cap <= 20) and "tense" or "ready")
      if g.rolls and g.rolls > 0 then
        UI.setStatus("Your turn! Cast 1-" .. capStr .. ".")
      elseif g.opponentAccepted then
        UI.setStatus("Accepted! Ready to roll 1-" .. capStr .. ".")
      end
    end
    range = g.lastRoll and g.lastRoll.val
  else
    setTurn("WAITING ON " .. string.upper(opp) .. " (1-" .. capStr .. ")...", STYLE.ivoryText)
    UI.setStatus("Waiting on " .. opp .. " to roll 1-" .. capStr .. ".")
    setStatusGlow(cap == 2 and "coinflip" or ((cap <= 20) and "tense" or "waiting"))
  end
  if not keepTiles then
    local disp = g.lastRoll and g.lastRoll.val or cap
    local cText, cEdge = diceColorFor(mine and range or disp, cap, false, false)
    setTilesDisplay(disp, cap, cText, cEdge, UI.tileCountForCap(cap), animateSlide)
  end
end

-- Somebody else's table: an offer you can take, one you play in by typing /roll, or a duel you watch.
local function drawTable(rt, offer, named, myRoll, keepTiles, animateSlide)
  local last = rt.lastRoll
  local spectator = not (offer and named)
  if last then
    local rolled = tostring(last.who) .. " rolled " .. ("%.0f"):format(last.val) .. " (1-" .. ("%.0f"):format(last.cap) .. ")"
    if rt.state == "ended" then
      setTurn("Watching: " .. rolled .. " (OUT!)", STYLE.goldText)
    elseif offer then
      setTurn(rolled .. (myRoll and "" or (" - " .. tostring(rt.starter) .. "'s turn")), STYLE.goldText)
    else
      setTurn("Watching: " .. rolled, STYLE.goldText)
    end
    if not keepTiles then
      local dc, de = diceColorFor(last.val, last.cap, false, false, spectator)
      setTilesDisplay(last.val, last.cap, dc, de, UI.tileCountForCap(last.val), animateSlide)
    end
  else
    local words = stakeWords(rt)
    if #words > 13 then words = "a match" end -- the plaque and the status line carry a long one
    if not offer and rt.accepted and rt.opponent then
      setTurn("Watching: " .. tostring(rt.starter) .. " vs " .. tostring(rt.opponent)
        .. " (1-" .. ("%.0f"):format(rt.startMax) .. ")", STYLE.goldText)
    else
      setTurn((offer and "" or "Watching: ") .. tostring(rt.starter) .. (named and " offers you " or " offered ") .. words
        .. " (1-" .. ("%.0f"):format(rt.startMax) .. ")", STYLE.goldText)
    end
    if not keepTiles then
      setTilesDisplay(rt.startMax, rt.startMax, STYLE.goldText, STYLE.dieEdge, UI.tileCountForCap(rt.startMax), animateSlide)
    end
  end
  setStatusGlow("ready")
  if offer and myRoll then
    if offer.openWager and not offer.wager and not offer.stagedSet then
      UI.setStatus("Open wager from " .. tostring(rt.starter) .. "! Set Stakes or click Accept.")
    else
      local view = offer.stagedSet and { wager = offer.stagedWager, friendly = offer.stagedFriendly } or rt
      UI.setStatus("Accept " .. tostring(rt.starter) .. "'s offer (" .. stakeWords(view) .. "). Reset declines.")
    end
  elseif not offer then
    local duel = tostring(rt.starter) .. (rt.opponent and (" vs " .. tostring(rt.opponent)) or "")
    UI.setStatus("Watching " .. duel .. " (" .. stakeWords(rt) .. "). Esc to hide.")
  end
  UI.chainText:SetText(formatChain(rt.history, rt.startMax) or (offer and "Their offer, your move" or "Watching live guild/party table"))
end

function UI.refresh(animateSlide, keepTiles)
  if not UI.frame then return end
  local _, _, _, DR = deps()
  if not DR then return end
  local g = DR.current()
  local rt = DR.remoteTable
  local claim = DR.claim()
  local offer, named, myRoll = DR.invite()

  syncWagerHint()
  highlightPresets()
  syncMuteButton()
  syncMusicButton()
  syncSocialButton()
  syncTabButton()
  syncGuideButton()
  syncStakesButton()

  -- Preserve suspense while obsidian spinners are mid-tumble (never spoil outcome or chain!)
  if UI.animating then
    if g then
      UI.targetText:SetText(g.opponent and ("vs " .. g.opponent) or "Open Table")
      updatePotVisual(g.wager or "", false, g.friendly)
    elseif type(rt) == "table" then
      updatePotVisual((rt.stagedSet and rt.stagedWager or rt.wager) or "", false, rt.stagedSet and rt.stagedFriendly or rt.friendly)
    end
    setHero("ROLLING...", false, STYLE.btnHero)
    ensureUpdate()
    return
  end

  local act = heroAction(DR)
  local over = isOver(g)
  if g then
    UI.targetText:SetText(g.opponent and ("vs " .. g.opponent) or "Open Table")
    updatePotVisual(g.wager or "", false, g.friendly)
    UI.chainText:SetText(formatChain(g.history, g.startMax) or ("1-" .. ("%.0f"):format(g.startMax) .. " ready"))
    if over then
      drawResult(g, keepTiles, animateSlide)
      if named then
        UI.setStatus(tostring(offer.starter) .. " offers you " .. stakeWords(offer) .. " (1-" .. ("%.0f"):format(offer.cap) .. ").")
      end
    else
      drawMatch(g, claim, keepTiles, animateSlide)
    end
  else
    local targetShort = friendlyTargetShort()
    if not UI._anim.outcomePop then hideOutcomeStamp() end
    if type(rt) == "table" then
      updatePotVisual((rt.stagedSet and rt.stagedWager or rt.wager) or "", false, rt.stagedSet and rt.stagedFriendly or rt.friendly)
      drawTable(rt, offer, named, myRoll, keepTiles, animateSlide)
      local watchLabel = (rt.starter and rt.opponent) and (tostring(rt.starter) .. " vs " .. tostring(rt.opponent)) or nil
      UI.targetText:SetText(offer and ("vs " .. tostring(rt.starter)) or watchLabel or targetShort and ("vs " .. targetShort) or ("Live (" .. tostring(rt.dist or "SYNC") .. ")"))
    else
      local setupWager, setupOpen, setupCap = readSetup()
      setTurn("Ready for a Deathroll", STYLE.goldText)
      setStatusGlow("ready")
      updatePotVisual(setupWager or "", false)
      if not keepTiles then
        setTilesDisplay(setupCap, setupCap, STYLE.goldText, STYLE.dieEdge, UI.tileCountForCap(setupCap), animateSlide)
      end
      UI.targetText:SetText(targetShort and ("vs " .. targetShort) or "Open Table")
      UI.chainText:SetText(setupOpen and "Open stakes | Tap Offer to start" or (tostring(setupWager) .. " pot | Tap Offer to start"))
    end
  end

  -- Context-smart Hero RP Roll button: NEVER reads "Roll 1-1"!
  if act == "claim" then
    setHero(claim.kind == "seat" and ("SEAT " .. string.upper(claim.line.who)) or ("COUNT THE " .. ("%.0f"):format(claim.line.val)), true)
  elseif act == "accept" then
    local handed = offer.lastRoll and #offer.history > 1
    setHero(handed and ("ROLL 1-" .. ("%.0f"):format(offer.cap)) or "ACCEPT", true)
  elseif act == "rematch" then
    setHero("REMATCH", true)
  elseif act == "roll" then
    setHero("ROLL 1-" .. ("%.0f"):format(g.cap), true)
  elseif act == "offer" then
    setHero("OFFER", true)
  elseif DR.rollPending() then
    setHero("ROLLING...", false, STYLE.btnHero)
  else
    setHero((g and g.stalled) and "STALLED" or "WAITING...", false, STYLE.btnBronze)
  end

  local open = not g or (over and g.settled) -- nothing on the table a new match would throw away
  local waitingAccept = g ~= nil and g.state == "opening" and g.offerOnly and not g.opponentAccepted and not claim
  UI.offerBtn.labelText:SetText(claim and "Skip" or (waitingAccept and "Roll" or "Offer"))
  setBtnEnabled(UI.offerBtn, claim ~= nil or waitingAccept or (open and not named), waitingAccept and STYLE.btnHero or STYLE.btnGold)
  local tipMode = claim and "claim" or (waitingAccept and "escape" or "offer")
  if UI._offerBtnTipMode ~= tipMode then
    UI._offerBtnTipMode = tipMode
    local ui = deps()
    if ui and ui.tip then
      if tipMode == "escape" then
        ui.tip(UI.offerBtn, "Start Roll", "Opponent doesn't have the addon? Click to roll once they agree in chat.")
      else
        ui.tip(UI.offerBtn, "Offer / Skip", "Send your 13-voice Deathroll challenge and rules without rolling yet. While a roll waits for your word: skip it.")
      end
    end
  end
  setBtnEnabled(UI.nudgeBtn, g ~= nil and g.state == "active" and g.turn == "them" and not claim, STYLE.btnBronze)
  local lost = g and g.state == "lost"
  UI.reactBtn.labelText:SetText(lost and "Concede" or "Celebrate")
  local canReact = over and not g.settled
  setBtnEnabled(UI.reactBtn, canReact, canReact and (lost and STYLE.btnCrimson or STYLE.btnEmerald) or STYLE.btnBronze)
  local asking = canReact and nowSec() <= (UI._resetAskUntil or 0)
  UI.resetBtn.labelText:SetText(asking and "Sure?" or "Reset")
  setBtnEnabled(UI.resetBtn, true, (asking or (g and g.stalled)) and STYLE.btnGold or STYLE.btnBronze)
  ensureUpdate()
end

-- ---------------------------------------------- illustrated tavern rules folio --
-- Shared by Tavern Deathroll and Tavern Liar's Dice (via UI.kit) so both games
-- present crisp, illustrated How-to-Play cards with real dice/tile examples.

local GUIDE_SHEET = { [0] = { 3, 1 }, { 0, 0 }, { 1, 0 }, { 2, 0 }, { 3, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } }

local function setGuideDieFace(tex, face)
  local c = GUIDE_SHEET[face] or GUIDE_SHEET[1]
  tex:SetTexCoord(c[1] * 0.25, (c[1] + 1) * 0.25, c[2] * 0.5, (c[2] + 1) * 0.5)
end

local function guideText(parent, xPos, yPos, w, h, text, size, color, justify, wrap)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  setTileFont(fs, size or 11)
  fs:SetPoint("TOPLEFT", parent, "TOPLEFT", xPos, yPos)
  fs:SetSize(w, h)
  fs:SetJustifyH(justify or "LEFT")
  safeCall(fs.SetJustifyV, fs, wrap and "TOP" or "MIDDLE")
  safeCall(fs.SetWordWrap, fs, wrap and true or false)
  safeCall(fs.SetShadowOffset, fs, 1, -1)
  safeCall(fs.SetShadowColor, fs, 0, 0, 0, 0.96)
  local c = color or STYLE.ivoryText
  fs:SetTextColor(c[1], c[2], c[3])
  fs:SetText(text or "")
  return fs
end

local function makeGuideOverlay(parent, lvl, xPos, yPos, w, h, title, onClose, playFn)
  local _, x = deps()
  local f = x and x.newFrame("Frame", nil, parent) or CreateFrame("Frame", nil, parent)
  f:SetSize(w, h)
  f:SetPoint("TOPLEFT", parent, "TOPLEFT", xPos, yPos)
  if f.SetFrameLevel then safeCall(f.SetFrameLevel, f, lvl) end
  if f.EnableMouse then f:EnableMouse(true) end
  local drop = f:CreateTexture(nil, "BACKGROUND", nil, -8)
  drop:SetPoint("TOPLEFT", f, "TOPLEFT", -2, 2)
  drop:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 2, -3)
  paintTex(drop, { 0.02, 0.01, 0.005, 0.88 })
  paintPlate(f, { 0.085, 0.052, 0.032, 0.985 }, { 0.68, 0.50, 0.22, 0.98 }, -6)
  local headBand = f:CreateTexture(nil, "BACKGROUND", nil, -5)
  headBand:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -2)
  headBand:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
  headBand:SetHeight(26)
  paintTex(headBand, { 0.20, 0.115, 0.058, 0.86 })
  local inlay = x and x.newFrame("Frame", nil, f) or CreateFrame("Frame", nil, f)
  inlay:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -3)
  inlay:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 3)
  if inlay.EnableMouse then inlay:EnableMouse(false) end
  paintPlate(inlay, { 0, 0, 0, 0 }, { 0.82, 0.64, 0.30, 0.56 }, -4)
  addCornerPips(f, { 0.90, 0.72, 0.34, 0.98 }, 4)
  local rule = f:CreateTexture(nil, "ARTWORK")
  rule:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -28)
  rule:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, -28)
  rule:SetHeight(1)
  paintTex(rule, { 0.74, 0.56, 0.24, 0.82 })
  f.titleText = guideText(f, 12, -7, w - 78, 16, title, 13, STYLE.goldText, "LEFT", false)
  local back = makeBtn(f, w - 58, -5, 48, 20, "Back", STYLE.btnGold, onClose,
    "Back to Table", "Close the rules page and return to the table.", "pill", false)
  if back and playFn then back._play = playFn end
  f.backBtn = back
  f.cards = {}
  f:Hide()
  return f
end

local function addGuideCard(overlay, cx, cy, cw, ch, heading, imgPath, imgSize, feltAccent)
  local _, x = deps()
  local card = x and x.newFrame("Frame", nil, overlay) or CreateFrame("Frame", nil, overlay)
  card:SetSize(cw, ch)
  card:SetPoint("TOPLEFT", overlay, "TOPLEFT", cx, cy)
  if card.EnableMouse then card:EnableMouse(false) end
  local fill = feltAccent and { 0.032, 0.072, 0.048, 0.94 } or { 0.055, 0.034, 0.021, 0.94 }
  local edge = feltAccent and { 0.58, 0.45, 0.20, 0.86 } or { 0.54, 0.39, 0.18, 0.84 }
  paintPlate(card, fill, edge, -5)
  local tx, tw = 10, cw - 20
  if imgPath then
    local sz = imgSize or 84
    local py = -floor((ch - sz) * 0.5)
    local pic = x and x.newFrame("Frame", nil, card) or CreateFrame("Frame", nil, card)
    pic:SetSize(sz, sz)
    pic:SetPoint("TOPLEFT", card, "TOPLEFT", 8, py)
    if pic.EnableMouse then pic:EnableMouse(false) end
    paintPlate(pic, { 0.02, 0.014, 0.010, 1 }, { 0.86, 0.68, 0.30, 0.96 }, -3)
    local tex = pic:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", pic, "TOPLEFT", 1, -1)
    tex:SetPoint("BOTTOMRIGHT", pic, "BOTTOMRIGHT", -1, 1)
    tex:SetTexture(imgPath)
    card.picFrame, card.picTex = pic, tex
    tx = 8 + sz + 9
    tw = cw - tx - 8
  end
  if heading and heading ~= "" then
    card.headingText = guideText(card, tx, -6, tw, 15, heading, 12, STYLE.goldText, "LEFT", false)
  end
  overlay.cards[#overlay.cards + 1] = card
  return card, tx, tw
end

local function addGuideStrip(parent, xPos, yPos, w, h, feltAccent)
  local _, x = deps()
  local s = x and x.newFrame("Frame", nil, parent) or CreateFrame("Frame", nil, parent)
  s:SetSize(w, h)
  s:SetPoint("TOPLEFT", parent, "TOPLEFT", xPos, yPos)
  if s.EnableMouse then s:EnableMouse(false) end
  local fill = feltAccent and { 0.022, 0.095, 0.058, 0.96 } or { 0.036, 0.022, 0.014, 0.95 }
  local edge = { 0.64, 0.48, 0.22, 0.84 }
  paintPlate(s, fill, edge, -3)
  return s
end

local function addGuideDie(parent, xPos, yPos, size, face, glowColor, alpha)
  local _, x = deps()
  local d = x and x.newFrame("Frame", nil, parent) or CreateFrame("Frame", nil, parent)
  d:SetSize(size, size)
  d:SetPoint("TOPLEFT", parent, "TOPLEFT", xPos, yPos)
  if d.EnableMouse then d:EnableMouse(false) end
  if glowColor then
    local g = d:CreateTexture(nil, "BACKGROUND", nil, -1)
    g:SetSize(size * 1.75, size * 1.75)
    g:SetPoint("CENTER", d, "CENTER", 0, 0)
    setAdditiveTex(g, "FavorGlow.tga")
    safeCall(g.SetVertexColor, g, glowColor[1], glowColor[2], glowColor[3], 1)
    safeCall(g.SetAlpha, g, 0.78)
    g:Show()
    d.glow = g
  end
  local tex = d:CreateTexture(nil, "ARTWORK")
  tex:SetAllPoints(d)
  tex:SetTexture(UI.MEDIA_BASE .. "RpLdDiceSheet.tga")
  setGuideDieFace(tex, face)
  if alpha and alpha < 1 then safeCall(d.SetAlpha, d, alpha) end
  d.tex, d.face = tex, face
  return d
end

local function addGuideTile(parent, xPos, yPos, w, h, numText, textColor, glowColor)
  local _, x = deps()
  local t = x and x.newFrame("Frame", nil, parent) or CreateFrame("Frame", nil, parent)
  t:SetSize(w, h)
  t:SetPoint("TOPLEFT", parent, "TOPLEFT", xPos, yPos)
  if t.EnableMouse then t:EnableMouse(false) end
  if glowColor then
    local g = t:CreateTexture(nil, "BACKGROUND", nil, -1)
    g:SetSize(w + 26, h + 24)
    g:SetPoint("CENTER", t, "CENTER", 0, 0)
    setAdditiveTex(g, "FavorGlow.tga")
    safeCall(g.SetVertexColor, g, glowColor[1], glowColor[2], glowColor[3], 1)
    safeCall(g.SetAlpha, g, 0.80)
    g:Show()
    t.glow = g
  end
  local art = t:CreateTexture(nil, "ARTWORK")
  art:SetAllPoints(t)
  art:SetTexture(UI.TILE_TEX)
  local txt = tostring(numText or "")
  local fs = t:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  setTileFont(fs, #txt >= 3 and 14 or 16)
  fs:SetPoint("CENTER", t, "CENTER", 0, 0)
  fs:SetSize(w - 4, h - 4)
  fs:SetJustifyH("CENTER")
  safeCall(fs.SetJustifyV, fs, "MIDDLE")
  safeCall(fs.SetShadowOffset, fs, 1, -1)
  safeCall(fs.SetShadowColor, fs, 0, 0, 0, 0.98)
  local c = textColor or STYLE.goldText
  fs:SetTextColor(c[1], c[2], c[3])
  fs:SetText(txt)
  t.art, t.text = art, fs
  return t
end

local function makeDeathrollGuide(win, baseLvl)
  local ov = makeGuideOverlay(win, baseLvl + 16, 10, -48, 368, 410, "How to Play: Deathroll", UI.closeGuide)

  -- Card 1: Set Stakes & Open Roll
  local c1, tx1, tw1 = addGuideCard(ov, 8, -34, 352, 110, "1. Set Stakes & Open Roll", UI.RULE_ROLL_TEX, 86, false)
  guideText(c1, tx1, -24, tw1, 28, "Pick a wager and starting cap (e.g. 1-1000). Player 1 casts the opening roll.", 10, STYLE.ivoryText, "LEFT", true)
  local s1 = addGuideStrip(c1, tx1, -58, tw1, 44, false)
  local pot1 = s1:CreateTexture(nil, "ARTWORK")
  pot1:SetSize(34, 34)
  pot1:SetPoint("TOPLEFT", s1, "TOPLEFT", 5, -5)
  pot1:SetTexture(UI.MEDIA_BASE .. "RpDrPotGold10.tga")
  guideText(s1, 42, -7, 74, 14, "10g Pot", 11, STYLE.goldText, "LEFT", false)
  guideText(s1, 42, -23, 74, 14, "/roll 1000", 10, STYLE.mutedText, "LEFT", false)
  guideText(s1, 112, -13, 18, 18, ">", 15, STYLE.goldText, "CENTER", false)
  addGuideTile(s1, 130, -4, 46, 36, "418", STYLE.goldText)
  guideText(s1, 180, -14, 56, 16, "New cap!", 10, STYLE.emeraldText, "LEFT", false)

  -- Card 2: Match the Last Roll (4-step visual shrinking roll ladder!)
  local c2, tx2, tw2 = addGuideCard(ov, 8, -150, 352, 114, "2. Match the Last Roll", nil, nil, false)
  guideText(c2, tx2, -23, tw2, 16, "Take turns rolling 1 to the last number rolled -- the cap shrinks fast!", 10, STYLE.ivoryText, "LEFT", false)
  local s2 = addGuideStrip(c2, tx2, -44, tw2, 62, false)
  local ladder = {
    { who = "You 1-1000", val = "418", col = STYLE.goldText },
    { who = "Foe 1-418",  val = "92",  col = STYLE.goldText },
    { who = "You 1-92",   val = "17",  col = STYLE.amberText },
    { who = "Foe 1-17",   val = "2",   col = STYLE.coinText, glow = STYLE.coinText },
  }
  for i, step in ipairs(ladder) do
    local bx = 18 + (i - 1) * 82
    guideText(s2, bx - 10, -4, 70, 14, step.who, 9, STYLE.mutedText, "CENTER", false)
    addGuideTile(s2, bx, -19, 50, 38, step.val, step.col, step.glow)
    if i < #ladder then
      guideText(s2, bx + 54, -29, 24, 18, ">", 15, STYLE.goldText, "CENTER", false)
    end
  end

  -- Card 3: First to Roll 1 Busts!
  local c3, tx3, tw3 = addGuideCard(ov, 8, -270, 352, 112, "3. First to Roll 1 Busts!", UI.RULE_BUST_TEX, 86, false)
  guideText(c3, tx3, -24, tw3, 28, "Hit a 1 and you lose! Your opponent wins the pot. Hit Rematch to run it back.", 10, STYLE.ivoryText, "LEFT", true)
  local s3 = addGuideStrip(c3, tx3, -58, tw3, 44, false)
  guideText(s3, 6, -14, 50, 16, "You 1-2", 10, STYLE.mutedText, "LEFT", false)
  guideText(s3, 55, -13, 16, 18, ">", 15, STYLE.goldText, "CENTER", false)
  addGuideTile(s3, 74, -4, 36, 36, "1", STYLE.crimsonText, { 1.00, 0.22, 0.14 })
  guideText(s3, 118, -7, 72, 15, "BUST!", 12, STYLE.crimsonText, "LEFT", false)
  guideText(s3, 118, -23, 72, 14, "Foe wins!", 10, STYLE.emeraldText, "LEFT", false)
  local pot3 = s3:CreateTexture(nil, "ARTWORK")
  pot3:SetSize(34, 34)
  pot3:SetPoint("TOPRIGHT", s3, "TOPRIGHT", -6, -5)
  pot3:SetTexture(UI.MEDIA_BASE .. "RpDrPotGold10.tga")

  guideText(ov, 10, -388, 348, 16, "Honor bets: no gold moves automatically -- settle up by trade.", 9, STYLE.mutedText, "CENTER", false)
  UI.guideFrame = ov
  return ov
end

-- ------------------------------------------------------------ build window --

function UI.make()
  if UI.frame ~= nil then return UI.frame or nil end
  local ui, x, rp = deps()
  if not (ui and type(ui.makeChrome) == "function") then return nil end

  -- Note: ui.makeChrome already attaches ui.addDropShadow (no duplicate drop shadow!).
  local win = ui.makeChrome("RpDeathrollUI", "Tavern Deathroll", UI.W, UI.H)
  UI.frame = win or false
  if not win then return nil end
  UI._baseScale = (win.GetScale and safeCall(win.GetScale, win)) or 1

  -- Keep window in MEDIUM strata (below HIGH Talk Pie) with baseLvl=20 so bgWrap replaces chrome cleanly!
  if win.SetFrameStrata then safeCall(win.SetFrameStrata, win, "MEDIUM") end
  local baseLvl = max(20, (win.GetFrameLevel and safeCall(win.GetFrameLevel, win)) or 20)
  if win.SetFrameLevel then safeCall(win.SetFrameLevel, win, baseLvl) end

  -- Hand-painted Classic Warcraft Tavern Table 4-piece art skin (Bg, Crest, TopSign, Dangle)
  local bgWrap = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  bgWrap:SetPoint("TOPLEFT", win, "TOPLEFT", -14, 24)
  bgWrap:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", 14, -14)
  if bgWrap.EnableMouse then bgWrap:EnableMouse(false) end
  if bgWrap.SetFrameLevel then safeCall(bgWrap.SetFrameLevel, bgWrap, baseLvl + 1) end
  local bgTex = bgWrap:CreateTexture(nil, "BACKGROUND", nil, -7)
  bgTex:SetAllPoints(bgWrap)
  bgTex:SetTexture(UI.BG_TEX)
  UI.bgWrap, UI.bgTex = bgWrap, bgTex

  local crestWrap = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  crestWrap:SetSize(58, 58)
  crestWrap:SetPoint("TOPLEFT", win, "TOPLEFT", -26, 32)
  if crestWrap.EnableMouse then crestWrap:EnableMouse(false) end
  if crestWrap.SetFrameLevel then safeCall(crestWrap.SetFrameLevel, crestWrap, baseLvl + 8) end
  local crestTex = crestWrap:CreateTexture(nil, "OVERLAY")
  crestTex:SetAllPoints(crestWrap)
  crestTex:SetTexture(UI.CREST_TEX)
  UI.crestWrap, UI.crestTex = crestWrap, crestTex

  local topSignWrap = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  topSignWrap:SetSize(224, 112)
  topSignWrap:SetPoint("BOTTOM", win, "TOP", 0, 10)
  if topSignWrap.EnableMouse then topSignWrap:EnableMouse(false) end
  if topSignWrap.SetFrameLevel then safeCall(topSignWrap.SetFrameLevel, topSignWrap, baseLvl + 7) end
  local topSignTex = topSignWrap:CreateTexture(nil, "OVERLAY")
  topSignTex:SetAllPoints(topSignWrap)
  topSignTex:SetTexture(UI.SIGN_TEX)
  UI.topSignWrap, UI.topSignTex = topSignWrap, topSignTex

  -- Nudge dangleWrap cleanly outward so CloseButton is 100% unobstructed & clickable!
  local dangleWrap = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  dangleWrap:SetSize(72, 72)
  dangleWrap:SetPoint("TOPLEFT", win, "TOPRIGHT", -2, 14)
  if dangleWrap.EnableMouse then dangleWrap:EnableMouse(false) end
  if dangleWrap.SetFrameLevel then safeCall(dangleWrap.SetFrameLevel, dangleWrap, baseLvl + 8) end
  local dangleTex = dangleWrap:CreateTexture(nil, "OVERLAY")
  dangleTex:SetAllPoints(dangleWrap)
  dangleTex:SetTexture(UI.DANGLE_TEX)
  UI.dangleWrap, UI.dangleTex = dangleWrap, dangleTex

  -- Dedicated header layer strictly ABOVE bgWrap so Title & CloseButton are never occluded!
  local headerWrap = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  headerWrap:SetPoint("TOPLEFT", win, "TOPLEFT", 0, 0)
  headerWrap:SetPoint("TOPRIGHT", win, "TOPRIGHT", 0, 0)
  headerWrap:SetHeight(48)
  if headerWrap.EnableMouse then headerWrap:EnableMouse(false) end
  if headerWrap.SetFrameLevel then safeCall(headerWrap.SetFrameLevel, headerWrap, baseLvl + 6) end
  UI.headerWrap = headerWrap

  if win.TitleText then safeCall(win.TitleText.Hide, win.TitleText) end
  local titleText = headerWrap:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  setTileFont(titleText, 15)
  titleText:SetPoint("TOP", headerWrap, "TOP", 0, -28)
  titleText:SetSize(220, 18)
  titleText:SetJustifyH("CENTER")
  titleText:SetText("Tavern Deathroll")
  titleText:SetTextColor(1.00, 0.90, 0.50)
  safeCall(titleText.SetShadowOffset, titleText, 1, -1)
  safeCall(titleText.SetShadowColor, titleText, 0, 0, 0, 0.95)
  UI.titleText = titleText

  -- Hand-crafted crimson-and-brass Close button strictly above bgWrap (matches SFX pill & TradeLedger!)
  if win.CloseButton then safeCall(win.CloseButton.Hide, win.CloseButton) end
  local closeBtn = makeBtn(headerWrap, UI.W - 30, -6, 22, 18, "X", STYLE.btnCrimson, UI.close,
    "Close", "Close Tavern Deathroll.", "pill", false)
  if closeBtn and closeBtn.SetFrameLevel then safeCall(closeBtn.SetFrameLevel, closeBtn, baseLvl + 9) end
  UI.closeBtn = closeBtn

  ui.closeOnEscape(win, true)

  -- Dedicated content page strictly above bgWrap
  local pg = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  pg:SetAllPoints(win)
  if pg.EnableMouse then pg:EnableMouse(false) end
  if pg.SetFrameLevel then safeCall(pg.SetFrameLevel, pg, baseLvl + 3) end
  UI.page = pg

  -- Header Social Toggle Button (top-left, symmetrically clear of top-left crest & title)
  local socialBtn = makeBtn(headerWrap, 36, -6, 50, 18, "Social", STYLE.chipActive, UI.toggleSocial,
    "Social Badge: On", "Show a clickable Tavern Dice badge when a group Deathroll is nearby. Click to turn off.", "pill", false)
  if socialBtn and socialBtn.SetFrameLevel then safeCall(socialBtn.SetFrameLevel, socialBtn, baseLvl + 7) end
  UI.socialBtn = socialBtn

  -- Header Rules Button (right beside Social, cleanly clear of center brass clasp!)
  local guideBtn = makeBtn(headerWrap, 90, -6, 48, 18, "Rules", STYLE.chipIdle, UI.toggleGuide,
    "How to Play", "Open illustrated Deathroll rules with roll examples.", "pill", false)
  if guideBtn and guideBtn.SetFrameLevel then safeCall(guideBtn.SetFrameLevel, guideBtn, baseLvl + 7) end
  UI.guideBtn = guideBtn

  -- Header Tab Button (live game debt pill -> opens Trade Ledger on current opponent)
  local tabBtn = makeBtn(headerWrap, UI.W - 148, -6, 64, 18, "Tab", STYLE.chipIdle, function()
    local TL = ns.tradeLedger
    local DR = ns.RpDeathroll
    local g = DR and DR.current and DR.current() or nil
    local opp = g and (g.opponentFull or g.opponent) or nil
    if TL and type(TL.openFor) == "function" then
      TL.openFor(opp)
    elseif TL and type(TL.open) == "function" then
      TL.open()
    end
  end, "Game Tab", "Open Trade Ledger to view tavern game debts and pay in trade.", "pill", false)
  if tabBtn and tabBtn.SetFrameLevel then safeCall(tabBtn.SetFrameLevel, tabBtn, baseLvl + 7) end
  UI.tabBtn = tabBtn
  if not UI._tabHooked and ns.tradeLedger and type(ns.tradeLedger.onChange) == "function" then
    UI._tabHooked = true
    ns.tradeLedger.onChange(function()
      if UI.frame and UI.frame:IsShown() then syncTabButton() end
    end)
  end

  -- Header Mute Toggle Button (cleanly to the left of Close button, clear of clasp & title)
  local muteBtn = makeBtn(headerWrap, UI.W - 80, -6, 44, 18, "SFX", STYLE.chipActive, UI.toggleMute,
    "Deathroll Sound: On", "Click to mute Deathroll dice & coin sound effects.", "pill", false, "none")
  if muteBtn and muteBtn.SetFrameLevel then safeCall(muteBtn.SetFrameLevel, muteBtn, baseLvl + 7) end
  UI.muteBtn = muteBtn

  -- Header Tavern Music Toggle Button (stacked cleanly under SFX, clear of titleText & arena stage)
  local musicBtn = makeBtn(headerWrap, UI.W - 80, -28, 46, 18, "Music", STYLE.chipActive, UI.toggleMusic,
    "Tavern Music: On", "Click to turn off tavern hearth & lute background music.", "pill", false, "none")
  if musicBtn and musicBtn.SetFrameLevel then safeCall(musicBtn.SetFrameLevel, musicBtn, baseLvl + 7) end
  UI.musicBtn = musicBtn
  if not UI._musicHooked and ns.RpDeathrollAudio and type(ns.RpDeathrollAudio.onMusicChange) == "function" then
    UI._musicHooked = true
    ns.RpDeathrollAudio.onMusicChange(function()
      if UI.frame and UI.frame:IsShown() then syncMusicButton() end
    end)
  end

  -- 1. TAVERN TABLETOP STAGE (364 x 326 at y = -50..-376, backed by RpDrTableStage.tga!)
  local arena = x and x.newFrame("Frame", nil, pg) or CreateFrame("Frame", nil, pg)
  arena:SetSize(ARENA_W, ARENA_H)
  arena:SetPoint("TOPLEFT", pg, "TOPLEFT", ARENA_X, ARENA_Y)
  if arena.SetFrameLevel then safeCall(arena.SetFrameLevel, arena, baseLvl + 4) end
  local tableStageTex = arena:CreateTexture(nil, "BACKGROUND", nil, -6)
  tableStageTex:SetAllPoints(arena)
  tableStageTex:SetTexture(UI.TABLE_STAGE_TEX)
  UI.tableStageTex = tableStageTex
  -- Subtle outer shadow rim so tabletop nests cleanly inside RpDrBg
  local _, arenaEdges = paintPlate(arena, { 0, 0, 0, 0 }, STYLE.arenaEdge, -7)
  UI.arenaEdges = arenaEdges
  UI.arena = arena

  -- Dedicated OnUpdate host (attached ONLY while animating or active turn/tense pulse -> 0 idle CPU)
  local animHost = x and x.newFrame("Frame", nil, arena) or CreateFrame("Frame", nil, arena)
  animHost:SetSize(1, 1)
  animHost:SetPoint("TOPLEFT", arena, "TOPLEFT", 0, 0)
  UI.animHost = animHost

  -- Sculpted Hand-Painted Primary Game Status Ribbon (RpDrStatusRibbon.tga, y = -8..-40)
  local turnRibbon = x and x.newFrame("Frame", nil, arena) or CreateFrame("Frame", nil, arena)
  turnRibbon:SetSize(272, 32)
  turnRibbon:SetPoint("TOP", arena, "TOP", 0, -8)
  if turnRibbon.SetFrameLevel then safeCall(turnRibbon.SetFrameLevel, turnRibbon, baseLvl + 6) end
  local statusRibbonTex = turnRibbon:CreateTexture(nil, "ARTWORK", nil, 0)
  statusRibbonTex:SetAllPoints(turnRibbon)
  statusRibbonTex:SetTexture(UI.STATUS_RIBBON_TEX)
  UI.statusRibbonTex = statusRibbonTex
  local statusGlowTex = turnRibbon:CreateTexture(nil, "ARTWORK", nil, 1)
  statusGlowTex:SetSize(226, 28)
  statusGlowTex:SetPoint("CENTER", turnRibbon, "CENTER", 0, 0)
  setAdditiveTex(statusGlowTex, "FavorGlow.tga")
  UI.statusGlowTex = statusGlowTex
  UI.turnRibbon = turnRibbon

  local turnText = turnRibbon:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  setTileFont(turnText, 12)
  turnText:SetPoint("CENTER", turnRibbon, "CENTER", 0, 0)
  turnText:SetSize(222, 18)
  turnText:SetJustifyH("CENTER")
  turnText:SetJustifyV("MIDDLE")
  safeCall(turnText.SetWordWrap, turnText, false)
  turnText:SetText("Ready for a Deathroll")
  turnText:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
  safeCall(turnText.SetShadowOffset, turnText, 1, -1)
  safeCall(turnText.SetShadowColor, turnText, 0, 0, 0, 0.95)
  UI.turnText = turnText

  -- 1A. ORNATE MECHANICAL ROLLER HOUSING (RpDrRollerFrame.tga, 276 x 130 at y = -41..-171)
  local diceWell = x and x.newFrame("Frame", nil, arena) or CreateFrame("Frame", nil, arena)
  diceWell:SetSize(276, 130)
  diceWell:SetPoint("TOP", arena, "TOP", 0, -41)
  if diceWell.SetFrameLevel then safeCall(diceWell.SetFrameLevel, diceWell, baseLvl + 5) end
  UI.diceWell = diceWell
  UI.dieFrame = diceWell

  -- Additive ambient aura behind the roller housing (shimmer on safe land, heartbeat on tense/coinflip)
  local rollerAura = diceWell:CreateTexture(nil, "BACKGROUND", nil, -6)
  rollerAura:SetSize(304, 152)
  rollerAura:SetPoint("CENTER", diceWell, "CENTER", 0, 0)
  setAdditiveTex(rollerAura, "FavorGlow.tga")
  UI.rollerAura = rollerAura

  local rollerFrameTex = diceWell:CreateTexture(nil, "BACKGROUND", nil, -4)
  rollerFrameTex:SetAllPoints(diceWell)
  rollerFrameTex:SetTexture(UI.ROLLER_FRAME_TEX)
  UI.rollerFrameTex = rollerFrameTex

  -- Atmosphere & Payoff FX layers inside diceWell (nil-safe ADD blend)
  local raysTex = diceWell:CreateTexture(nil, "BACKGROUND", nil, -2)
  raysTex:SetSize(168, 168)
  raysTex:SetPoint("CENTER", diceWell, "CENTER", 0, TILE_Y_OFF)
  setAdditiveTex(raysTex, "FavorRays.tga")
  UI.raysTex = raysTex

  local shockRingA = diceWell:CreateTexture(nil, "ARTWORK", nil, 3)
  shockRingA:SetSize(72, 72)
  shockRingA:SetPoint("CENTER", diceWell, "CENTER", 0, TILE_Y_OFF)
  setAdditiveTex(shockRingA, "FavorRing.tga")
  UI.shockRingA = shockRingA

  local shockRingB = diceWell:CreateTexture(nil, "ARTWORK", nil, 3)
  shockRingB:SetSize(72, 72)
  shockRingB:SetPoint("CENTER", diceWell, "CENTER", 0, TILE_Y_OFF)
  setAdditiveTex(shockRingB, "FavorRing.tga")
  UI.shockRingB = shockRingB

  local emberTex = diceWell:CreateTexture(nil, "ARTWORK", nil, 4)
  emberTex:SetSize(108, 108)
  emberTex:SetPoint("CENTER", diceWell, "CENTER", 0, TILE_Y_OFF)
  setAdditiveTex(emberTex, "JuiceEmberBurst.tga")
  UI.emberTex = emberTex

  local dimOverlay = diceWell:CreateTexture(nil, "ARTWORK", nil, 5)
  dimOverlay:SetPoint("TOPLEFT", diceWell, "TOPLEFT", 18, -16)
  dimOverlay:SetPoint("BOTTOMRIGHT", diceWell, "BOTTOMRIGHT", -18, 24)
  paintTex(dimOverlay, { 0.18, 0.02, 0.02, 0.28 })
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

  -- 4 Faceted Polished Volcanic Obsidian Spinners (RpDrTile.tga + specular candlelight glint)
  UI.diceTiles = {}
  for i = 1, 4 do
    local tile = x and x.newFrame("Frame", nil, diceWell) or CreateFrame("Frame", nil, diceWell)
    tile:SetSize(50, 66)
    if tile.SetFrameLevel then safeCall(tile.SetFrameLevel, tile, baseLvl + 6) end

    local glow = tile:CreateTexture(nil, "BACKGROUND", nil, -4)
    glow:SetSize(88, 96)
    glow:SetPoint("CENTER", tile, "CENTER", 0, 0)
    setAdditiveTex(glow, "FavorGlow.tga")
    tile.glow = glow

    -- Soft radial state glow behind chamfered obsidian silhouette (replaces boxy rectangular borders!)
    local stateGlow = tile:CreateTexture(nil, "BACKGROUND", nil, -5)
    stateGlow:SetSize(82, 92)
    stateGlow:SetPoint("CENTER", tile, "CENTER", 0, 0)
    setAdditiveTex(stateGlow, "FavorGlow.tga")
    tile.stateGlow = stateGlow

    local ring = tile:CreateTexture(nil, "BACKGROUND", nil, -3)
    ring:SetSize(72, 72)
    ring:SetPoint("CENTER", tile, "CENTER", 0, 0)
    setAdditiveTex(ring, "FavorRing.tga")
    tile.ring = ring

    local artTex = tile:CreateTexture(nil, "ARTWORK", nil, 0)
    artTex:SetAllPoints(tile)
    artTex:SetTexture(UI.TILE_TEX)
    tile.artTex = artTex

    -- Subtle warm candlelight specular sheen on the upper-left obsidian facet (flashes on lock-in)
    local glint = tile:CreateTexture(nil, "ARTWORK", nil, 2)
    glint:SetSize(34, 34)
    glint:SetPoint("TOPLEFT", tile, "TOPLEFT", 2, -2)
    safeCall(glint.SetTexture, glint, UI.MEDIA_BASE .. "FavorGlow.tga")
    safeCall(glint.SetBlendMode, glint, "ADD")
    safeCall(glint.SetVertexColor, glint, 1.00, 0.92, 0.72, 1)
    safeCall(glint.SetAlpha, glint, 0.22)
    tile.glint = glint

    -- Optional state-colored rim glow (hidden at rest so hand-painted gold rim shines!)
    local _, tEdges = paintPlate(tile, { 0, 0, 0, 0 }, STYLE.dieEdge, -5)
    for _, e in ipairs(tEdges) do e:Hide() end
    tile.edges = tEdges

    local digit = tile:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    setTileFont(digit, 30)
    digit:SetPoint("CENTER", tile, "CENTER", 0, 0)
    digit:SetJustifyH("CENTER")
    digit:SetText("0")
    digit:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
    safeCall(digit.SetShadowOffset, digit, 1, -1)
    safeCall(digit.SetShadowColor, digit, 0, 0, 0, 0.98)
    tile.digit = digit

    UI.diceTiles[i] = tile
  end

  -- Subtle dark top/bottom inner-track shadow strips drawn ABOVE tiles so spinners read recessed inside drum!
  local rollerLipOverlay = x and x.newFrame("Frame", nil, diceWell) or CreateFrame("Frame", nil, diceWell)
  rollerLipOverlay:SetAllPoints(diceWell)
  if rollerLipOverlay.EnableMouse then rollerLipOverlay:EnableMouse(false) end
  if rollerLipOverlay.SetFrameLevel then safeCall(rollerLipOverlay.SetFrameLevel, rollerLipOverlay, baseLvl + 7) end
  local lipTopA = rollerLipOverlay:CreateTexture(nil, "OVERLAY", nil, 1)
  lipTopA:SetPoint("TOPLEFT", diceWell, "TOPLEFT", 32, -33)
  lipTopA:SetPoint("TOPRIGHT", diceWell, "TOPRIGHT", -32, -33)
  lipTopA:SetHeight(4)
  paintTex(lipTopA, { 0.02, 0.012, 0.008, 0.74 })
  local lipTopB = rollerLipOverlay:CreateTexture(nil, "OVERLAY", nil, 1)
  lipTopB:SetPoint("TOPLEFT", diceWell, "TOPLEFT", 32, -37)
  lipTopB:SetPoint("TOPRIGHT", diceWell, "TOPRIGHT", -32, -37)
  lipTopB:SetHeight(3)
  paintTex(lipTopB, { 0.02, 0.012, 0.008, 0.28 })
  local lipBotA = rollerLipOverlay:CreateTexture(nil, "OVERLAY", nil, 1)
  lipBotA:SetPoint("BOTTOMLEFT", diceWell, "BOTTOMLEFT", 32, 33)
  lipBotA:SetPoint("BOTTOMRIGHT", diceWell, "BOTTOMRIGHT", -32, 33)
  lipBotA:SetHeight(4)
  paintTex(lipBotA, { 0.02, 0.012, 0.008, 0.74 })
  local lipBotB = rollerLipOverlay:CreateTexture(nil, "OVERLAY", nil, 1)
  lipBotB:SetPoint("BOTTOMLEFT", diceWell, "BOTTOMLEFT", 32, 37)
  lipBotB:SetPoint("BOTTOMRIGHT", diceWell, "BOTTOMRIGHT", -32, 37)
  lipBotB:SetHeight(3)
  paintTex(lipBotB, { 0.02, 0.012, 0.008, 0.28 })
  UI.rollerLipOverlay = rollerLipOverlay

  -- Hidden numeric mirror FontString for crisp programmatic readout
  local diceNum = diceWell:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
  diceNum:SetPoint("CENTER", diceWell, "CENTER", 0, TILE_Y_OFF)
  diceNum:SetText(tostring(UI.DEFAULT_CAP))
  diceNum:Hide()
  UI.diceNum = diceNum

  -- Range label crisp & dead-center on RpDrRollerFrame.tga's sculpted bottom brass nameplate lip
  local diceRange = diceWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  setTileFont(diceRange, 11)
  diceRange:SetPoint("BOTTOM", diceWell, "BOTTOM", 0, 12)
  diceRange:SetSize(96, 12)
  diceRange:SetJustifyH("CENTER")
  diceRange:SetJustifyV("MIDDLE")
  diceRange:SetText("1-" .. tostring(UI.DEFAULT_CAP))
  diceRange:SetTextColor(1.00, 0.96, 0.80)
  safeCall(diceRange.SetShadowOffset, diceRange, 1, -1)
  safeCall(diceRange.SetShadowColor, diceRange, 0, 0, 0, 0.95)
  UI.diceRange = diceRange

  -- 1B. SEATED TABLETOP BOUNTY COIN STAGE (centered right over inlaid brass medallion, y = -173..-298!)
  local potStage = x and x.newFrame("Frame", nil, arena) or CreateFrame("Frame", nil, arena)
  potStage:SetSize(244, 125)
  potStage:SetPoint("TOP", arena, "TOP", 0, -173)
  if potStage.SetFrameLevel then safeCall(potStage.SetFrameLevel, potStage, baseLvl + 5) end
  UI.potStage = potStage

  -- Warm tabletop candlelight specular halo illuminating the inlaid brass circle beneath the coins
  local potTableGlow = potStage:CreateTexture(nil, "BACKGROUND", nil, -5)
  potTableGlow:SetSize(146, 86)
  potTableGlow:SetPoint("TOP", potStage, "TOP", 0, -24)
  safeCall(potTableGlow.SetTexture, potTableGlow, UI.MEDIA_BASE .. "FavorGlow.tga")
  safeCall(potTableGlow.SetBlendMode, potTableGlow, "ADD")
  safeCall(potTableGlow.SetVertexColor, potTableGlow, 1.00, 0.78, 0.28, 1)
  safeCall(potTableGlow.SetAlpha, potTableGlow, 0.30)
  potTableGlow:Hide()
  UI.potTableGlow = potTableGlow

  local potHolder = x and x.newFrame("Frame", nil, potStage) or CreateFrame("Frame", nil, potStage)
  potHolder:SetSize(124, 112)
  potHolder:SetPoint("TOP", potStage, "TOP", 0, POT_BASE_Y)
  UI.potHolder = potHolder

  -- Grounded soft dark contact shadow oval directly beneath the coin pile
  local potShadow = potHolder:CreateTexture(nil, "BACKGROUND", nil, -3)
  potShadow:SetSize(112, 34)
  potShadow:SetPoint("BOTTOM", potHolder, "BOTTOM", 0, 4)
  safeCall(potShadow.SetTexture, potShadow, UI.MEDIA_BASE .. "FavorGlow.tga")
  safeCall(potShadow.SetBlendMode, potShadow, "BLEND")
  safeCall(potShadow.SetVertexColor, potShadow, 0.02, 0.01, 0.005, 0.78)
  potShadow:Hide()
  UI.potShadow = potShadow

  local potGlow = potHolder:CreateTexture(nil, "BACKGROUND", nil, -2)
  potGlow:SetSize(156, 148)
  potGlow:SetPoint("CENTER", potHolder, "CENTER", 0, 0)
  setAdditiveTex(potGlow, "FavorGlow.tga")
  UI.potGlow = potGlow

  -- Refined compact brass medallion badge shown inside inlaid circle when wager is blank / Open Stakes
  local potTray = x and x.newFrame("Frame", nil, potHolder) or CreateFrame("Frame", nil, potHolder)
  potTray:SetSize(56, 20)
  potTray:SetPoint("CENTER", potHolder, "CENTER", 0, -16)
  paintPlate(potTray, { 0.08, 0.048, 0.028, 0.90 }, { 0.80, 0.62, 0.28, 0.92 }, -1)
  local trayText = potTray:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  trayText:SetPoint("CENTER", potTray, "CENTER", 0, 0)
  trayText:SetText("OPEN")
  trayText:SetTextColor(0.98, 0.86, 0.56)
  UI.potTray = potTray

  -- Large 116x116 physically seated coin pile texture
  local potTex = potHolder:CreateTexture(nil, "ARTWORK")
  potTex:SetSize(116, 116)
  potTex:SetPoint("CENTER", potHolder, "CENTER", 0, 2)
  potTex:Hide()
  UI.potTex = potTex

  UI.potSparks = {}
  for i = 1, 4 do
    local sp = potHolder:CreateTexture(nil, "OVERLAY")
    sp:SetSize(15, 15)
    sp:SetPoint("CENTER", potHolder, "CENTER", 0, 0)
    setAdditiveTex(sp, "FavorTwinkle.tga")
    safeCall(sp.SetVertexColor, sp, 1.0, 0.90, 0.42, 1)
    UI.potSparks[i] = sp
  end

  -- Sculpted Hand-Painted Bounty Nameplate Plaque (RpDrBountyPlaque.tga, 204x24 clear of corner scrollwork!)
  local potPlaque = x and x.newFrame("Frame", nil, potStage) or CreateFrame("Frame", nil, potStage)
  potPlaque:SetSize(204, 24)
  potPlaque:SetPoint("BOTTOM", potStage, "BOTTOM", 0, 0)
  if potPlaque.SetFrameLevel then safeCall(potPlaque.SetFrameLevel, potPlaque, baseLvl + 7) end
  local bountyPlaqueTex = potPlaque:CreateTexture(nil, "ARTWORK", nil, 0)
  bountyPlaqueTex:SetAllPoints(potPlaque)
  bountyPlaqueTex:SetTexture(UI.BOUNTY_PLAQUE_TEX)
  UI.bountyPlaqueTex = bountyPlaqueTex
  UI.potPlaque = potPlaque

  local potLabel = potPlaque:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  potLabel:SetPoint("LEFT", potPlaque, "LEFT", 9, 0)
  potLabel:SetSize(102, 14)
  potLabel:SetJustifyH("LEFT")
  safeCall(potLabel.SetWordWrap, potLabel, false)
  potLabel:SetText("Open Stakes")
  potLabel:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
  UI.potLabel = potLabel

  local potMatchText = potPlaque:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  potMatchText:SetPoint("RIGHT", potPlaque, "RIGHT", -9, 0)
  potMatchText:SetSize(84, 14)
  potMatchText:SetJustifyH("RIGHT")
  safeCall(potMatchText.SetWordWrap, potMatchText, false)
  potMatchText:SetText("Opponent Picks")
  potMatchText:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
  UI.potMatchText = potMatchText

  -- High-Impact Sculpted Heraldic Outcome Stamp / Ribbon (WIN / POT LOST / POT MATCHED!)
  local outcomeStamp = x and x.newFrame("Frame", nil, potStage) or CreateFrame("Frame", nil, potStage)
  outcomeStamp:SetSize(228, 54)
  outcomeStamp:SetPoint("CENTER", potStage, "CENTER", 0, -2)
  if outcomeStamp.EnableMouse then outcomeStamp:EnableMouse(false) end
  if outcomeStamp.SetFrameLevel then safeCall(outcomeStamp.SetFrameLevel, outcomeStamp, baseLvl + 9) end
  local outcomeAura = outcomeStamp:CreateTexture(nil, "BACKGROUND", nil, -4)
  outcomeAura:SetSize(268, 118)
  outcomeAura:SetPoint("CENTER", outcomeStamp, "CENTER", 0, 0)
  setAdditiveTex(outcomeAura, "FavorGlow.tga")
  UI.outcomeAura = outcomeAura
  local outcomeBg = outcomeStamp:CreateTexture(nil, "ARTWORK", nil, 0)
  outcomeBg:SetAllPoints(outcomeStamp)
  outcomeBg:SetTexture(UI.OUTCOME_STAMP_TEX)
  UI.outcomeBg = outcomeBg
  local outcomeTitle = outcomeStamp:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  setTileFont(outcomeTitle, 16)
  outcomeTitle:SetPoint("CENTER", outcomeStamp, "CENTER", 0, -2)
  outcomeTitle:SetSize(164, 24)
  outcomeTitle:SetJustifyH("CENTER")
  outcomeTitle:SetJustifyV("MIDDLE")
  safeCall(outcomeTitle.SetWordWrap, outcomeTitle, false)
  outcomeTitle:SetText("")
  safeCall(outcomeTitle.SetShadowOffset, outcomeTitle, 1, -1)
  safeCall(outcomeTitle.SetShadowColor, outcomeTitle, 0, 0, 0, 0.98)
  UI.outcomeTitle = outcomeTitle
  outcomeStamp:Hide()
  UI.outcomeStamp = outcomeStamp

  -- Tabletop Flash/Fade Wash & Pooled Falling Gold Coins / Crimson Embers Layer (0 idle CPU when hidden!)
  local flashSolid = arena:CreateTexture(nil, "ARTWORK", nil, 2)
  flashSolid:SetPoint("TOPLEFT", arena, "TOPLEFT", 12, -12)
  flashSolid:SetPoint("BOTTOMRIGHT", arena, "BOTTOMRIGHT", -12, 12)
  paintTex(flashSolid, { 1.0, 0.86, 0.32, 0 })
  flashSolid:Hide()
  UI.flashSolid = flashSolid

  local flashWash = arena:CreateTexture(nil, "ARTWORK", nil, 3)
  flashWash:SetAllPoints(arena)
  setAdditiveTex(flashWash, "FavorGlow.tga")
  UI.flashWash = flashWash

  local showerLayer = x and x.newFrame("Frame", nil, arena) or CreateFrame("Frame", nil, arena)
  showerLayer:SetAllPoints(arena)
  if showerLayer.EnableMouse then showerLayer:EnableMouse(false) end
  if showerLayer.SetFrameLevel then safeCall(showerLayer.SetFrameLevel, showerLayer, baseLvl + 11) end
  UI.showerLayer = showerLayer

  UI.winCoins = {}
  for i = 1, #WIN_COIN_PRESETS do
    local coin = showerLayer:CreateTexture(nil, "OVERLAY", nil, 3)
    coin:SetSize(24, 24)
    coin:SetTexture(UI.COIN_SPRITE_TEX)
    safeCall(coin.SetAlpha, coin, 0)
    coin:Hide()
    UI.winCoins[i] = coin
  end

  UI.loseEmbers = {}
  for i = 1, #LOSE_EMBER_PRESETS do
    local em = showerLayer:CreateTexture(nil, "OVERLAY", nil, 4)
    em:SetSize(16, 16)
    setAdditiveTex(em, "FavorTwinkle.tga")
    UI.loseEmbers[i] = em
  end

  -- 1C. Compact Opponent + Roll Chain Bar tucked neatly along bottom edge of tabletop (y = -305..-323)
  local footerBar = x and x.newFrame("Frame", nil, arena) or CreateFrame("Frame", nil, arena)
  footerBar:SetSize(330, 18)
  footerBar:SetPoint("BOTTOM", arena, "BOTTOM", 0, 6)
  paintPlate(footerBar, STYLE.footerFill, STYLE.footerEdge, -4)
  UI.footerBar = footerBar

  local targetText = footerBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  targetText:SetPoint("LEFT", footerBar, "LEFT", 8, 0)
  targetText:SetSize(116, 14)
  targetText:SetJustifyH("LEFT")
  safeCall(targetText.SetWordWrap, targetText, false)
  targetText:SetText("Open Table")
  targetText:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
  UI.targetText = targetText

  local chainText = footerBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  chainText:SetPoint("RIGHT", footerBar, "RIGHT", -8, 0)
  chainText:SetSize(194, 14)
  chainText:SetJustifyH("RIGHT")
  safeCall(chainText.SetWordWrap, chainText, false)
  chainText:SetText("Open stakes | Tap Offer to start")
  chainText:SetTextColor(STYLE.ivoryText[1], STYLE.ivoryText[2], STYLE.ivoryText[3])
  UI.chainText = chainText

  -- 2. COMPACT UTILITY BAR (single slim polished row at y = -382..-408)
  UI.stakesBtn = makeBtn(pg, 12, -382, 146, 26, "Stakes: Open | 1-500 v", STYLE.stakesPill, UI.toggleStakesDrawer,
    "Wager & Starting Cap", "Open or close the Wager & Starting Cap drawer.", "pill", false)
  UI.wagerPill = UI.stakesBtn
  UI.wagerPillText = UI.stakesBtn and UI.stakesBtn.labelText or nil

  UI.offerBtn = makeBtn(pg, 162, -382, 46, 26, "Offer", STYLE.btnGold, UI.doSecondaryAction,
    "Offer / Skip", "Send your 13-voice Deathroll challenge and rules without rolling yet. While a roll waits for your word: skip it.", "pill", false)
  UI.nudgeBtn = makeBtn(pg, 212, -382, 48, 26, "Nudge", STYLE.btnBronze, UI.doNudge,
    "Nudge Opponent", "Playfully remind your opponent to cast their roll.", "pill", false)
  UI.reactBtn = makeBtn(pg, 264, -382, 62, 26, "Celebrate", STYLE.btnEmerald, UI.doReact,
    "Celebrate / Concede", "Speak your victory celebration or concede the loss. No gold moves: trade the stake yourself.", "pill", false)
  UI.resetBtn = makeBtn(pg, 330, -382, 46, 26, "Reset", STYLE.btnBronze, UI.doReset,
    "Reset Table", "Clear the match, the last result or an offer. An unsettled result asks first.", "pill", false)

  local statusText = pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  statusText:SetPoint("TOPLEFT", pg, "TOPLEFT", 16, -412)
  statusText:SetSize(356, 12)
  statusText:SetJustifyH("CENTER")
  safeCall(statusText.SetWordWrap, statusText, false)
  statusText:SetText("Shift: Party/Raid  |  Alt: Emote  |  Esc: Close")
  statusText:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
  UI.statusText = statusText

  -- 3. BIG JUICY FULL-RP-ART HERO ROLL BUTTON (RpDrRollBtn.tga, straddling bottom center rim!)
  local rollBtn = x and x.newFrame("Button", nil, win) or CreateFrame("Button", nil, win)
  rollBtn:SetSize(208, 58)
  rollBtn:SetPoint("CENTER", win, "BOTTOM", 0, 8)
  if rollBtn.SetFrameLevel then safeCall(rollBtn.SetFrameLevel, rollBtn, baseLvl + 10) end
  rollBtn._isRpHeroBtn = true
  rollBtn._styleOn = STYLE.btnHero

  local rollBtnGlow = rollBtn:CreateTexture(nil, "BACKGROUND", nil, -4)
  rollBtnGlow:SetSize(244, 86)
  rollBtnGlow:SetPoint("CENTER", rollBtn, "CENTER", 0, 0)
  setAdditiveTex(rollBtnGlow, "FavorGlow.tga")
  UI.rollBtnGlow = rollBtnGlow

  local rollBtnArt = rollBtn:CreateTexture(nil, "ARTWORK", nil, 0)
  rollBtnArt:SetAllPoints(rollBtn)
  rollBtnArt:SetTexture(UI.ROLL_BTN_TEX)
  rollBtn.artTex = rollBtnArt
  UI.rollBtnArt = rollBtnArt

  -- Real ARTWORK additive golden sheen + rim glow (renders in BOTH real WoW & 60fps preview renderer!)
  local rollBtnSheen = rollBtn:CreateTexture(nil, "ARTWORK", nil, 2)
  rollBtnSheen:SetAllPoints(rollBtn)
  rollBtnSheen:SetTexture(UI.ROLL_BTN_TEX)
  safeCall(rollBtnSheen.SetBlendMode, rollBtnSheen, "ADD")
  safeCall(rollBtnSheen.SetVertexColor, rollBtnSheen, 1.00, 0.88, 0.38, 1)
  safeCall(rollBtnSheen.SetAlpha, rollBtnSheen, 0)
  rollBtnSheen:Hide()
  rollBtn.sheenTex = rollBtnSheen
  UI.rollBtnSheen = rollBtnSheen

  local rollBtnRimGlow = rollBtn:CreateTexture(nil, "ARTWORK", nil, 3)
  rollBtnRimGlow:SetSize(226, 72)
  rollBtnRimGlow:SetPoint("CENTER", rollBtn, "CENTER", 0, 0)
  setAdditiveTex(rollBtnRimGlow, "FavorGlow.tga")
  rollBtn.rimGlow = rollBtnRimGlow
  UI.rollBtnRimGlow = rollBtnRimGlow

  local rollFs = rollBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  setTileFont(rollFs, 17)
  rollFs:SetPoint("CENTER", rollBtn, "CENTER", 0, 1)
  rollFs:SetSize(148, 24)
  rollFs:SetJustifyH("CENTER")
  rollFs:SetJustifyV("MIDDLE")
  safeCall(rollFs.SetWordWrap, rollFs, false)
  rollFs:SetText("OFFER")
  rollFs:SetTextColor(1.00, 0.94, 0.62)
  safeCall(rollFs.SetShadowOffset, rollFs, 1, -1)
  safeCall(rollFs.SetShadowColor, rollFs, 0, 0, 0, 0.98)
  rollBtn.labelText = rollFs
  rollBtn.Text = rollFs

  rollBtn._hovered = false
  rollBtn._pressed = false
  rollBtn._curScale = 1.0
  rollBtn._hoverT = 0.0
  rollBtn._curY = 8
  rollBtn:SetScript("OnClick", function() pcall(UI.doHeroAction) end)
  if ui and ui.tip then
    ui.tip(rollBtn, "Deathroll Action", "Offer when idle, Accept an incoming offer, Roll 1-<cap> on your turn, or start a Rematch.")
  end
  hookOrSet(rollBtn, "OnEnter", function(self)
    if not isBtnEnabled(self) then return end
    self._hovered = true
    playDrSound("ui_hover", { button = "roll" })
    triggerHeroHoverTween()
  end)
  hookOrSet(rollBtn, "OnLeave", function(self)
    self._hovered = false
    self._pressed = false
    triggerHeroHoverTween()
  end)
  hookOrSet(rollBtn, "OnMouseDown", function(self)
    if not isBtnEnabled(self) then return end
    self._pressed = true
    playDrSound("roll_press", { button = "roll" })
    triggerHeroHoverTween()
  end)
  hookOrSet(rollBtn, "OnMouseUp", function(self)
    self._pressed = false
    triggerHeroHoverTween()
  end)
  hookOrSet(rollBtn, "OnHide", function(self)
    self._hovered = false
    self._pressed = false
    self._curScale = 1.0
    self._hoverT = 0.0
    self._curY = 8
    applyHeroHoverVisual(self, isBtnEnabled(self))
  end)
  UI.rollBtn = rollBtn

  -- 4. COLLAPSIBLE WAGER & STARTING CAP DRAWER (hidden by default; opens cleanly above utility bar!)
  local setupCard = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  setupCard:SetSize(356, 162)
  setupCard:SetPoint("BOTTOM", win, "TOPLEFT", UI.W * 0.5, -376)
  if setupCard.SetFrameLevel then safeCall(setupCard.SetFrameLevel, setupCard, baseLvl + 14) end
  if setupCard.EnableMouse then setupCard:EnableMouse(true) end
  -- Polished warm tavern leather & double-beveled antique-bronze drawer styling
  local drawerDrop = setupCard:CreateTexture(nil, "BACKGROUND", nil, -8)
  drawerDrop:SetPoint("TOPLEFT", setupCard, "TOPLEFT", -3, 3)
  drawerDrop:SetPoint("BOTTOMRIGHT", setupCard, "BOTTOMRIGHT", 3, -4)
  paintTex(drawerDrop, { 0.02, 0.01, 0.005, 0.86 })
  paintPlate(setupCard, STYLE.drawerFill, STYLE.drawerEdge, -6)
  local drawerHeaderBand = setupCard:CreateTexture(nil, "BACKGROUND", nil, -5)
  drawerHeaderBand:SetPoint("TOPLEFT", setupCard, "TOPLEFT", 2, -2)
  drawerHeaderBand:SetPoint("TOPRIGHT", setupCard, "TOPRIGHT", -2, -2)
  drawerHeaderBand:SetHeight(26)
  paintTex(drawerHeaderBand, { 0.22, 0.13, 0.068, 0.72 })
  local drawerInlay = x and x.newFrame("Frame", nil, setupCard) or CreateFrame("Frame", nil, setupCard)
  drawerInlay:SetPoint("TOPLEFT", setupCard, "TOPLEFT", 3, -3)
  drawerInlay:SetPoint("BOTTOMRIGHT", setupCard, "BOTTOMRIGHT", -3, 3)
  if drawerInlay.EnableMouse then drawerInlay:EnableMouse(false) end
  paintPlate(drawerInlay, { 0, 0, 0, 0 }, STYLE.drawerInlay, -4)
  addCornerPips(setupCard, { 0.82, 0.64, 0.30, 0.96 }, 4)
  setupCard:Hide()
  UI.setupCard = setupCard

  local drawerTitle = setupCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  drawerTitle:SetPoint("TOPLEFT", setupCard, "TOPLEFT", 10, -8)
  drawerTitle:SetText("Wager & Starting Cap")
  drawerTitle:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])

  local stakesDoneBtn = makeBtn(setupCard, 300, -5, 46, 20, "Done", STYLE.btnGold, UI.doneWithStakes,
    "Close Stakes Drawer", "Return to the Deathroll tabletop.", "pill", false)
  UI.stakesDoneBtn = stakesDoneBtn

  local drawerRuleTop = setupCard:CreateTexture(nil, "ARTWORK")
  drawerRuleTop:SetPoint("TOPLEFT", setupCard, "TOPLEFT", 10, -28)
  drawerRuleTop:SetPoint("TOPRIGHT", setupCard, "TOPRIGHT", -10, -28)
  drawerRuleTop:SetHeight(1)
  paintTex(drawerRuleTop, { 0.62, 0.46, 0.22, 0.72 })

  local wagerLabel = setupCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  wagerLabel:SetPoint("TOPLEFT", setupCard, "TOPLEFT", 10, -39)
  wagerLabel:SetText("Wager")
  wagerLabel:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])

  local wagerBox = ui.inputBox(setupCard, 54, -36, 290, 24,
    "Enter gold/silver/copper stakes (e.g. 50s, 1g 50s, 5g), or leave blank for Open Wager.", "Wager")
  if wagerBox then
    wagerBox:SetText("")
    local wagerHint = wagerBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    wagerHint:SetPoint("LEFT", wagerBox, "LEFT", 6, 0)
    wagerHint:SetWidth(274)
    wagerHint:SetJustifyH("LEFT")
    safeCall(wagerHint.SetWordWrap, wagerHint, false)
    wagerHint:SetText("Blank = let them name wager")
    wagerHint:SetTextColor(0.68, 0.64, 0.56)
    UI.wagerHint = wagerHint
    wagerBox:SetScript("OnTextChanged", function()
      syncWagerHint()
      highlightPresets()
      local txt = trim(safeCall(wagerBox.GetText, wagerBox))
      if not UI._syncingBoxes then stageOfferWager(txt) end
      updatePotVisual(txt, true)
      UI.refresh()
    end)
    wagerBox:SetScript("OnEditFocusGained", function() syncWagerHint() end)
    wagerBox:SetScript("OnEditFocusLost", function() syncWagerHint() end)
    wagerBox:SetScript("OnEnterPressed", function(self)
      self:ClearFocus()
      nameOpenStake(safeCall(self.GetText, self))
    end)
  end
  UI.wagerBox = wagerBox

  -- 10 Quick Wager Preset Chips in 2 tidy 5-chip rows
  UI.presetBtns = {}
  for i, spec in ipairs(UI.PRESETS) do
    local col = (i - 1) % 5
    local row = floor((i - 1) / 5)
    local px = 10 + col * 68
    local py = (row == 0) and -64 or -92
    local chip = makeBtn(setupCard, px, py, 64, 24, spec.label, STYLE.chipIdle, function()
      UI.applyPreset(spec.key)
    end, "Wager: " .. spec.label, spec.tip, "pill", false, "ui_coin")
    UI.presetBtns[i] = { key = spec.key, spec = spec, btn = chip }
  end

  local setupRule = setupCard:CreateTexture(nil, "ARTWORK")
  setupRule:SetPoint("TOPLEFT", setupCard, "TOPLEFT", 10, -122)
  setupRule:SetPoint("TOPRIGHT", setupCard, "TOPRIGHT", -10, -122)
  setupRule:SetHeight(1)
  paintTex(setupRule, { 0.58, 0.42, 0.20, 0.72 })

  -- Roll Cap Input + Quick Cap Chips (100 / 500 / 1000)
  local capLabel = setupCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  capLabel:SetPoint("TOPLEFT", setupCard, "TOPLEFT", 10, -135)
  capLabel:SetText("Cap")
  capLabel:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])

  local capBox = ui.inputBox(setupCard, 44, -132, 76, 6,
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
    local px = 136 + (i - 1) * 72
    local chip = makeBtn(setupCard, px, -130, 66, 24, spec.label, STYLE.chipIdle, function()
      UI.applyCapPreset(spec.cap)
    end, "Roll Cap: 1-" .. spec.label, spec.tip, "pill", false)
    UI.capPresetBtns[i] = { key = spec.key, spec = spec, btn = chip }
  end

  -- 5. ILLUSTRATED HOW-TO-PLAY RULES FOLIO (hidden by default; opened via header Rules button!)
  makeDeathrollGuide(win, baseLvl)

  -- Lightweight target refresh ONLY while window is shown; audio hooks & clean OnUpdate teardown
  local tgtEv = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  tgtEv:SetScript("OnEvent", function()
    if UI.frame and UI.frame:IsShown() then UI.refresh() end
  end)
  win:HookScript("OnShow", function()
    safeCall(tgtEv.RegisterEvent, tgtEv, "PLAYER_TARGET_CHANGED")
    UI._dismissedRemoteId = nil
    UI.hideWatchBadge()
    UI.closeStakesDrawer()
    UI.closeGuide()
    playDrSound("open", {})
    if ns.RpDeathrollAudio and type(ns.RpDeathrollAudio.startTavernMusic) == "function" then
      pcall(ns.RpDeathrollAudio.startTavernMusic, "deathroll")
    end
    UI._anim.open = { t = 0, dur = UI.OPEN_DUR }
    safeCall(win.SetAlpha, win, 0)
    safeCall(win.SetScale, win, (UI._baseScale or 1) * 0.88)
    local _, _, _, DR = deps()
    local inv = DR and type(DR.invite) == "function" and DR.invite() or nil
    if type(inv) == "table" and not DR.current() then setBoxes(inv) end
    UI.refresh()
    ensureUpdate()
  end)
  win:HookScript("OnHide", function()
    UI.closeStakesDrawer()
    UI.closeGuide()
    stopAllAnimations(false)
    safeCall(tgtEv.UnregisterEvent, tgtEv, "PLAYER_TARGET_CHANGED")
    local _, _, _, DR = deps()
    if DR and not DR.current() and type(DR.remoteTable) == "table" and DR.remoteTable.id then
      UI._dismissedRemoteId = DR.remoteTable.id
    end
    playDrSound("close", {})
    if ns.RpDeathrollAudio and type(ns.RpDeathrollAudio.stopTavernMusic) == "function" then
      pcall(ns.RpDeathrollAudio.stopTavernMusic, "deathroll")
    end
  end)

  local _, _, _, DR = deps()
  local inv = DR and type(DR.invite) == "function" and DR.invite() or nil
  if type(inv) == "table" and not DR.current() then
    setBoxes(inv)
  elseif DR and type(DR.lastMatch) == "table" then
    setBoxes(DR.lastMatch)
  end
  UI.refresh()
  return win
end

function UI.open()
  local win = UI.make()
  if not win then return false end
  if not win:IsShown() then
    win:Show()
  else
    UI.hideWatchBadge()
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

-- ------------------------------------------- floating nearby watch badge --

-- A tavern game's badge: its crest, a title and a line, over the game, dragged where you like (posKey in
-- FantasyForceCharDB) and clicked to open the table or dismiss it. o: name, width, y, posKey, crest, fill, glow, title,
-- open, dismiss. Liar's Dice's is made here too (RpLiarsDiceUI.lua).
local function makeBadge(o)
  local _, x = deps()
  local parent = UIParent
  local b = x and x.newFrame("Button", o.name, parent) or CreateFrame("Button", o.name, parent)
  if not b then return nil end
  b:SetSize(o.width, 44)
  if b.SetFrameStrata then safeCall(b.SetFrameStrata, b, "MEDIUM") end
  if b.SetMovable then safeCall(b.SetMovable, b, true) end
  if b.SetClampedToScreen then safeCall(b.SetClampedToScreen, b, true) end
  if b.EnableMouse then safeCall(b.EnableMouse, b, true) end
  if b.RegisterForClicks then safeCall(b.RegisterForClicks, b, "LeftButtonUp", "RightButtonUp") end
  if b.RegisterForDrag then safeCall(b.RegisterForDrag, b, "LeftButton") end

  local pos = type(FantasyForceCharDB) == "table" and FantasyForceCharDB[o.posKey] or nil
  if type(pos) == "table" and type(pos.point) == "string" and type(pos.x) == "number" and type(pos.y) == "number" then
    b:SetPoint(pos.point, parent, pos.point, pos.x, pos.y)
  else
    b:SetPoint("TOP", parent, "TOP", 0, o.y)
  end

  b.bg, b.edges = paintPlate(b, o.fill, { 0.86, 0.66, 0.28, 0.96 }, -4)
  b.pips = addCornerPips(b, { 0.96, 0.78, 0.34, 0.96 }, 3)

  local glow = b:CreateTexture(nil, "BACKGROUND", nil, -2)
  glow:SetSize(52, 52)
  glow:SetPoint("LEFT", b, "LEFT", -3, 0)
  safeCall(glow.SetTexture, glow, UI.MEDIA_BASE .. "FavorGlow.tga")
  safeCall(glow.SetBlendMode, glow, "ADD")
  safeCall(glow.SetVertexColor, glow, o.glow[1], o.glow[2], o.glow[3], 1)
  safeCall(glow.SetAlpha, glow, 0.34)
  b.glowTex = glow

  local icon = b:CreateTexture(nil, "ARTWORK", nil, 1)
  icon:SetSize(34, 34)
  icon:SetPoint("LEFT", b, "LEFT", 6, 0)
  icon:SetTexture(o.crest)
  b.iconTex = icon

  local title = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  title:SetPoint("TOPLEFT", b, "TOPLEFT", 44, -7)
  title:SetSize(o.width - 50, 14)
  title:SetJustifyH("LEFT")
  safeCall(title.SetWordWrap, title, false)
  title:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
  title:SetText(o.title)
  b.titleText = title

  local sub = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  sub:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 44, 7)
  sub:SetSize(o.width - 50, 14)
  sub:SetJustifyH("LEFT")
  safeCall(sub.SetWordWrap, sub, false)
  sub:SetTextColor(0.94, 0.88, 0.76)
  sub:SetText("Click to watch")
  b.subText = sub

  b:SetScript("OnDragStart", function(self)
    self._dragging = true
    safeCall(self.StartMoving, self)
  end)
  b:SetScript("OnDragStop", function(self)
    safeCall(self.StopMovingOrSizing, self)
    self._dragging = false
    if type(FantasyForceCharDB) == "table" and type(self.GetPoint) == "function" then
      local ok, pt, _, _, ox, oy = pcall(self.GetPoint, self, 1)
      if ok and type(pt) == "string" and type(ox) == "number" and type(oy) == "number" then
        FantasyForceCharDB[o.posKey] = { point = pt, x = ox, y = oy }
      end
    end
  end)
  b:SetScript("OnClick", function(self, button)
    if self._dragging then return end
    if button == "RightButton" then o.dismiss(self) else o.open(self) end
  end)
  hookOrSet(b, "OnEnter", function(self)
    if self.glowTex then safeCall(self.glowTex.SetAlpha, self.glowTex, 0.62) end
    if self.edges then paintEdges(self.edges, { 1.00, 0.90, 0.44, 1.00 }) end
  end)
  hookOrSet(b, "OnLeave", function(self)
    if self.glowTex then safeCall(self.glowTex.SetAlpha, self.glowTex, 0.34) end
    if self.edges then paintEdges(self.edges, { 0.86, 0.66, 0.28, 0.96 }) end
  end)
  b:Hide()
  return b
end

local function makeWatchBadge()
  if UI.watchBadge ~= nil then return UI.watchBadge or nil end
  local b = makeBadge({
    name = "FantasyForceDeathrollBadge", width = 164, y = -110, posKey = "rpDeathrollBadgePos", crest = UI.CREST_TEX,
    fill = { 0.10, 0.058, 0.034, 0.94 }, glow = { 1.00, 0.82, 0.30 }, title = "Tavern Deathroll",
    open = function()
      UI._dismissedRemoteId = nil
      UI.hideWatchBadge()
      UI.open()
    end,
    dismiss = function(self)
      local _, _, _, DR = deps()
      local id = self._remoteId or (DR and type(DR.remoteTable) == "table" and DR.remoteTable.id) or nil
      if id then UI._dismissedRemoteId = id end
      UI.hideWatchBadge()
    end,
  })
  UI.watchBadge = b or false
  if not b then return nil end
  local ui = deps()
  if ui and ui.tip then
    ui.tip(b, "Tavern Deathroll Nearby", "Left-click: Open table | Right-click: Dismiss | Drag: Move")
  end
  return b
end

-- The tavern's window parts, for the other tavern games (RpLiarsDiceUI.lua). A button's _play is its own game's sounds.
UI.kit = {
  STYLE = STYLE, deps = deps, safeCall = safeCall, inCombat = inCombat, lerp = lerp, clamp = clamp,
  easeOutCubic = easeOutCubic, easeOutBack = easeOutBack, paintTex = paintTex, paintEdges = paintEdges,
  paintPlate = paintPlate, addCornerPips = addCornerPips, setAdditiveTex = setAdditiveTex, setFont = setTileFont,
  isBtnEnabled = isBtnEnabled, setBtnEnabled = setBtnEnabled, heroVisual = applyHeroHoverVisual, hookOrSet = hookOrSet,
  makeBtn = makeBtn, makeBadge = makeBadge, setGuideDieFace = setGuideDieFace, guideText = guideText,
  makeGuideOverlay = makeGuideOverlay, addGuideCard = addGuideCard, addGuideStrip = addGuideStrip,
  addGuideDie = addGuideDie, addGuideTile = addGuideTile,
}

function UI.hideWatchBadge()
  if UI.watchBadge and UI.watchBadge.Hide then
    UI.watchBadge._remoteId = nil
    UI.watchBadge._directOffer = false
    UI.watchBadge:Hide()
  end
end

function UI.showWatchBadge(rt, isDirectOffer)
  if type(rt) ~= "table" then return false end
  if UI.frame and UI.frame:IsShown() then
    UI.hideWatchBadge()
    return false
  end
  local b = makeWatchBadge()
  if not b then return false end
  local title
  if isDirectOffer then
    title = "Offer: " .. tostring(rt.starter or "Player")
  elseif rt.opponent then
    title = tostring(rt.starter or "Player") .. " vs " .. tostring(rt.opponent)
  else
    title = "Open: " .. tostring(rt.starter or "Player")
  end
  local stakeShort = rt.wager or (rt.friendly and "Friendly" or "Open")
  local sub
  if rt.lastRoll then
    if rt.state == "ended" then
      sub = "OUT! | " .. stakeShort
    else
      sub = "1-" .. ("%.0f"):format(tonumber(rt.cap) or tonumber(rt.startMax) or UI.DEFAULT_CAP) .. " | " .. stakeShort
    end
  else
    sub = stakeShort .. " | 1-" .. ("%.0f"):format(tonumber(rt.startMax) or UI.DEFAULT_CAP)
  end
  b._remoteId = rt.id
  b._directOffer = isDirectOffer and true or false
  b.titleText:SetText(title)
  b.subText:SetText(sub)
  local ui = deps()
  if ui and ui.tip then
    ui.tip(b, title .. " (" .. sub .. ")", "Left-click: Open Tavern Deathroll | Right-click: Dismiss | Drag: Move")
  end
  b:Show()
  return true
end

local function isGroupChannel(dist)
  return dist == "PARTY" or dist == "RAID" or dist == "INSTANCE_CHAT"
end

local function shouldShowSocialBadge(DR, rt, dist)
  if type(rt) ~= "table" or DR.current() then return false end
  if not UI.isSocialEnabled() or inCombat() then return false end
  if not isGroupChannel(dist or rt.dist) then return false end
  if rt.id and UI._dismissedRemoteId == rt.id then return false end
  if type(DR.isNearbyGroup) ~= "function" then return false end
  return DR.isNearbyGroup(rt.starterFull or rt.starter, rt.opponentFull or rt.opponent)
end

-- Subscribe to RpDeathroll state & live addon sync updates!
-- IMPORTANT: Start animateRoll FIRST so inward tile slide runs & banner/outcome stay suspenseful
-- until the final obsidian spinner locks in (no premature snap or outcome spoiler!).
do
  local _, _, _, DR = deps()
  if DR and type(DR.listen) == "function" then
    DR.listen(function(event, payload)
      if event == "roll" and type(payload) == "table" and type(payload.roll) == "table" then
        if payload.isAccept then
          playDrSound("accept", { opponent = payload.roll.who, wager = payload.game and payload.game.wager or nil })
          UI.triggerPotMatched()
        end
        UI.animateRoll(payload.roll.val, payload.roll.cap, payload.roll.who, payload.isLoss, payload.isWin, true, false, payload.isMe)
        if payload.isBust then setBoxes(DR.lastMatch) end -- after the spin starts, so nothing shows its end early
        if not UI.animating then
          UI.refresh(false, true)
        end
      elseif event == "peer_roll" and type(payload) == "table" then
        if payload.isLoss or payload.isWin then
          setBoxes(DR.lastMatch)
        elseif DR.current() then
          return -- never hijack your own match or its result
        end
        if not (UI.frame and UI.frame:IsShown()) then
          if shouldShowSocialBadge(DR, payload.remote, payload.dist) then
            UI.showWatchBadge(payload.remote, false)
          end
          return -- never play spectator SFX or force-open full window while closed
        end
        UI.animateRoll(payload.val, payload.cap, payload.roller, payload.isLoss, payload.isWin, true, true, payload.isMe)
        if not UI.animating then
          UI.refresh(false, true)
        end
      else
        -- a table cleared, lapsed or started over keeps nothing of the last one: no spin, no stamp, no coins
        if event == "reset" or event == "expired" or event == "stalled" or event == "seat_taken" or event == "start" then
          stopAllAnimations(false)
        end
        if event == "reset" or event == "start" then resetPotHolderPose() end
        if event == "reset" or event == "start" or event == "peer_reset" or event == "peer_expired" then
          UI.hideWatchBadge()
        end
        if event == "peer_offer" and type(payload) == "table" and type(payload.remote) == "table" then
          local inv = DR.invite()
          if payload.toMe and inv == payload.remote then
            UI._dismissedRemoteId = nil
            if inCombat() then
              printLocal("[Deathroll] " .. tostring(payload.starter) .. " offered you " .. stakeWords(payload.remote)
                .. " (1-" .. ("%.0f"):format(payload.startMax or UI.DEFAULT_CAP) .. "). Type /rp gamble when out of combat.")
              UI.showWatchBadge(payload.remote, true)
            else
              local wasShown = UI.frame and UI.frame:IsShown()
              UI.hideWatchBadge()
              UI.open()
              if not DR.current() then setBoxes(payload.remote) end
              if wasShown then
                playDrSound("offer", { opponent = payload.starter, wager = payload.wager, cap = payload.startMax })
              end
            end
          elseif not (UI.frame and UI.frame:IsShown()) and shouldShowSocialBadge(DR, payload.remote, payload.dist) then
            UI.showWatchBadge(payload.remote, false)
          elseif not DR.current() and inv == payload.remote then
            setBoxes(payload.remote)
          end
        end
        if (event == "peer_join" or event == "peer_stake" or event == "peer_seat")
          and UI.watchBadge and UI.watchBadge:IsShown() and type(DR.remoteTable) == "table" then
          UI.showWatchBadge(DR.remoteTable, UI.watchBadge._directOffer)
        end
        if event == "start" and type(payload) == "table" and payload.accepted then setBoxes(payload.game) end
        if event == "stake" and type(payload) == "table" and payload.game == DR.current() then setBoxes(payload.game) end
        UI.refresh(true)
        if (event == "start" and type(payload) == "table" and payload.accepted) or event == "accepted" or event == "crossed" then
          local g = type(payload) == "table" and payload.game or DR.game
          playDrSound("accept", { opponent = g and g.opponent or nil, wager = g and g.wager or nil })
          UI.triggerPotMatched()
        elseif event == "peer_join" and UI.frame and UI.frame:IsShown() and not DR.current() then
          local rt = type(payload) == "table" and payload.remote or DR.remoteTable
          playDrSound("accept", { opponent = rt and rt.opponent or nil, wager = rt and rt.wager or nil })
          UI.triggerPotMatched()
        end
        if event == "seat_taken" then UI.setStatus(tostring(payload.seat) .. " got the seat first. Your roll doesn't count.") end
      end
    end)
  end
end

return UI
