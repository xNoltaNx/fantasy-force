-- FantasyForce Trade Ledger: tracks items, gold, and slot-7 enchants across completed trades per customer,
-- combines back-to-back trades into a live running net balance (Received vs Returned), pops a compact
-- Live Trade Drawer beside Blizzard's TradeFrame, and places exact remaining counts (splitting bag stacks
-- cleanly via SplitContainerItem + ClickTradeButton) into the active Trade window with 1 click.
-- Also provides /ff ledger and a button on the Crafting tab to browse, search, settle, or reopen records.
-- Nothing of the game's is written to or hooked (never touches TradeFrame fields or UISpecialFrames).
-- Plain Lua 5.1; all unit/trade API returns are guarded against WoW Forever secret values and combat lockdown.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx then return end
local x, ui = ns.ffx, ns.ff.ui
local try, str = ns.try, ns.str
local num = x.num
local floor = math.floor
local type, pairs, ipairs, tostring, tonumber = type, pairs, ipairs, tostring, tonumber

local L = {}
ns.tradeLedger = L

L.ICON = "Interface\\Icons\\Trade_Engraving"
L.COIN_ICON = "Interface\\Icons\\INV_Misc_Coin_01"
L.BG_TEX = "Interface\\AddOns\\FantasyForce\\Media\\LedgerBg"
L.CREST_TEX = "Interface\\AddOns\\FantasyForce\\Media\\LedgerCrest"
L.SIGN_TEX = "Interface\\AddOns\\FantasyForce\\Media\\LedgerTopSign"
L.DANGLE_TEX = "Interface\\AddOns\\FantasyForce\\Media\\LedgerDangle"
L.DRAWER_BG_TEX = "Interface\\AddOns\\FantasyForce\\Media\\LedgerDrawerBg"
L.ENCHANT_SLOT = 7
L.MAX_HISTORY = 50
L.MAX_TRADES_PER_RECORD = 20
L.MAX_GAMES_PER_RECORD = 30
L.SAY_FOR = 4
L._listeners = {}

function L.onChange(fn)
  if type(fn) == "function" then
    L._listeners[#L._listeners + 1] = fn
  end
end

local CHIP_ACTIVE = { fill = { 0.36, 0.11, 0.07, 0.98 }, edge = { 0.92, 0.74, 0.32, 1 }, text = { 1.00, 0.92, 0.52 } }
local CHIP_IDLE = { fill = { 0.10, 0.07, 0.045, 0.96 }, edge = { 0.54, 0.40, 0.21, 0.95 }, text = { 0.90, 0.84, 0.72 } }
local GREEN_HEX = "|cff6ee787"
local CORAL_HEX = "|cffffa866"
local SHORT_HEX = "|cffff8578"
local ENCH_HEX = "|cffd8b8ff"

local STYLE = {
  bannerBg = { 0.22, 0.13, 0.065, 0.96, to = { 0.12, 0.075, 0.038, 0.96 }, across = true },
  bannerGround = { 0.30, 0.19, 0.09 },
  bannerRule = { 0.74, 0.56, 0.26, 0.95 },
  goldBar = { 0.94, 0.75, 0.30, 1 },
  crimsonBar = { 0.86, 0.22, 0.16, 1 },
  railMat = { 0.88, 0.68, 0.26, 0.78 },
  railGame = { 0.96, 0.76, 0.26, 0.84 },
  railEnch = { 0.70, 0.52, 0.92, 0.75 },
  railDone = { 0.38, 0.72, 0.48, 0.70 },
  railLog = { 0.66, 0.52, 0.30, 0.62 },
  hoverFill = { 0.90, 0.70, 0.28, 0.18 },
  pickFill = { 0.28, 0.17, 0.06, 0.98, to = { 0.15, 0.095, 0.038, 0.96 }, across = true },
  pickGround = { 0.34, 0.22, 0.09 },
  pickLine = { 0.92, 0.74, 0.32, 0.80, to = { 0.92, 0.74, 0.32, 0.18 }, across = true },
  rowOdd = { 0.095, 0.068, 0.046, 0.92 },
  rowEven = { 0.068, 0.048, 0.033, 0.92 },
  rowLine = { 0.56, 0.42, 0.22, 0.38 },
  detOdd = { 0.090, 0.065, 0.044, 0.92 },
  detEven = { 0.062, 0.044, 0.030, 0.92 },
  detGround = { 0.20, 0.15, 0.10 },
  drawerGround = { 0.20, 0.15, 0.10 },
  trayFill = { 0.048, 0.035, 0.024, 0.90 },
  trayEdge = { 0.58, 0.44, 0.22, 0.90 },
  secHead = { 0.21, 0.13, 0.06, 0.96, to = { 0.11, 0.072, 0.035, 0.96 }, across = true },
  secRule = { 0.68, 0.52, 0.24, 0.90 },
  secTitle = { 1.00, 0.88, 0.44 },
  secCount = { 0.88, 0.82, 0.70 },
  ivory = { 0.90, 0.85, 0.75 },
  brightIvory = { 0.98, 0.94, 0.85 },
  softSilver = { 0.82, 0.77, 0.67 },
  footerText = { 0.90, 0.84, 0.72 },
  btnPrimary = { fill = { 0.36, 0.10, 0.07, 0.98 }, edge = { 0.88, 0.70, 0.34, 0.98 }, text = { 1.00, 0.90, 0.44 } },
  btnBronze = { fill = { 0.22, 0.14, 0.075, 0.98 }, edge = { 0.78, 0.60, 0.30, 0.96 }, text = { 1.00, 0.89, 0.46 } },
  btnDisabled = { fill = { 0.09, 0.068, 0.050, 0.94 }, edge = { 0.38, 0.30, 0.20, 0.88 }, text = { 0.70, 0.65, 0.56 } },
  pillOwe = { fill = { 0.21, 0.11, 0.03, 0.98 }, edge = { 0.88, 0.66, 0.24, 1 }, text = { 1.00, 0.88, 0.44 } },
  pillDone = { fill = { 0.06, 0.16, 0.09, 0.98 }, edge = { 0.36, 0.72, 0.46, 1 }, text = { 0.60, 0.96, 0.68 } },
  pillEnch = { fill = { 0.15, 0.09, 0.22, 0.98 }, edge = { 0.66, 0.48, 0.88, 1 }, text = { 0.90, 0.82, 1.00 } },
  pillMuted = { fill = { 0.11, 0.085, 0.060, 0.98 }, edge = { 0.54, 0.42, 0.26, 1 }, text = { 0.90, 0.85, 0.76 } },
}

-- ---------------------------------------------------------------- safety --
local function isSecret(v)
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

local function safeStr(v)
  if isSecret(v) or type(v) ~= "string" then return "" end
  return v
end

local function safeNum(v, default)
  if isSecret(v) then return default end
  return num(v, default)
end

local function inCombat()
  return try(InCombatLockdown) == true
end

local function nowTime()
  return safeNum(try(time), 0)
end

local function cleanPartner(name)
  local s = safeStr(name)
  if s == "" then return "" end
  s = x.stripRealm(s)
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  return s
end

local function parseItemId(link)
  local s = safeStr(link)
  if s == "" then return nil end
  local id = tonumber(s:match("Hitem:(%d+)"))
  if id then return id end
  if x.parseLink then
    local parsed = try(x.parseLink, s)
    if type(parsed) == "number" then return parsed end
  end
  return nil
end

local function itemKey(id, name)
  id = tonumber(id)
  if id and id > 0 then return id end
  local s = safeStr(name)
  if s ~= "" then return "n:" .. s:lower() end
  return nil
end

local function shortAgo(t)
  t = safeNum(t, 0)
  if t <= 0 then return "now" end
  local s = math.max(0, nowTime() - t)
  if s < 60 then return "just now" end
  if s < 3600 then return floor(s / 60) .. "m ago" end
  if s < 86400 then return floor(s / 3600) .. "h ago" end
  return floor(s / 86400) .. "d ago"
end

local function coinPlain(copper)
  copper = floor(math.abs(safeNum(copper, 0)))
  local g = floor(copper / 10000)
  local s = floor(copper / 100) % 100
  local c = copper % 100
  local parts = {}
  if g > 0 then parts[#parts + 1] = g .. "g" end
  if s > 0 then parts[#parts + 1] = s .. "s" end
  if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
  return table.concat(parts, " ")
end

local function formatMoney(copper, signed)
  copper = floor(safeNum(copper, 0))
  if copper == 0 then return "0c" end
  local prefix = signed and (copper > 0 and "+" or "-") or (copper < 0 and "-" or "")
  return prefix .. coinPlain(copper)
end

-- Gold/silver/copper colored money string (all hues >= 5.5:1 on dark bronze/charcoal grounds).
local function formatMoneyColored(copper, signed)
  copper = floor(safeNum(copper, 0))
  if copper == 0 then return "|cffd6cebe0c|r" end
  local sign = ""
  if signed then
    sign = copper > 0 and (GREEN_HEX .. "+|r") or (CORAL_HEX .. "-|r")
  elseif copper < 0 then
    sign = CORAL_HEX .. "-|r"
  end
  local absVal = math.abs(copper)
  local g = floor(absVal / 10000)
  local s = floor(absVal / 100) % 100
  local c = absVal % 100
  local parts = {}
  if g > 0 then parts[#parts + 1] = "|cffffe066" .. g .. "g|r" end
  if s > 0 then parts[#parts + 1] = "|cffdde2eb" .. s .. "s|r" end
  if c > 0 or #parts == 0 then parts[#parts + 1] = "|cfff0a870" .. c .. "c|r" end
  return sign .. table.concat(parts, " ")
end

local function qualityRGB(quality, id, ground)
  local r, g, b = 1, 1, 1
  local q = tonumber(quality)
  if q and type(ITEM_QUALITY_COLORS) == "table" and type(ITEM_QUALITY_COLORS[q]) == "table" then
    local c = ITEM_QUALITY_COLORS[q]
    r, g, b = safeNum(c.r, 1), safeNum(c.g, 1), safeNum(c.b, 1)
  elseif id and x.itemQualityColor then
    local rr, gg, bb = try(x.itemQualityColor, id)
    if rr then r, g, b = rr, gg, bb end
  end
  if ground and ui.legible then
    return ui.legible(r, g, b, ground)
  end
  return r, g, b
end

local function qualityBorderRGB(quality)
  local q = tonumber(quality)
  if q and q >= 2 and type(ITEM_QUALITY_COLORS) == "table" and type(ITEM_QUALITY_COLORS[q]) == "table" then
    local c = ITEM_QUALITY_COLORS[q]
    return safeNum(c.r, 0.62), safeNum(c.g, 0.50), safeNum(c.b, 0.26)
  end
  return 0.50, 0.42, 0.28
end

local function containerApi()
  return type(C_Container) == "table" and C_Container or {}
end

local function paintColor(tex, c)
  if tex and c then ui.paint(tex, c) end
end

local function paintBox(f, fillC, edgeC)
  local bg = f:CreateTexture(nil, "BACKGROUND", nil, -6)
  bg:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  paintColor(bg, fillC)
  local top = f:CreateTexture(nil, "BORDER")
  top:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  top:SetHeight(1)
  local bot = f:CreateTexture(nil, "BORDER")
  bot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  bot:SetHeight(1)
  local left = f:CreateTexture(nil, "BORDER")
  left:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
  left:SetWidth(1)
  local right = f:CreateTexture(nil, "BORDER")
  right:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  right:SetWidth(1)
  local edges = { top, bot, left, right }
  for _, e in ipairs(edges) do paintColor(e, edgeC) end
  return bg, edges
end

-- Recessed leather/vellum ledger compartment tray with inner shadow bevel and antique-brass rim
local function paintTray(f, fillC, edgeC)
  local bg, edges = paintBox(f, fillC or STYLE.trayFill, edgeC or STYLE.trayEdge)
  local inTop = f:CreateTexture(nil, "BACKGROUND", nil, -4)
  ui.paint(inTop, { 0.01, 0.008, 0.005, 0.85 })
  inTop:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  inTop:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
  inTop:SetHeight(1)
  local inLeft = f:CreateTexture(nil, "BACKGROUND", nil, -4)
  ui.paint(inLeft, { 0.01, 0.008, 0.005, 0.72 })
  inLeft:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  inLeft:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
  inLeft:SetWidth(1)
  local inBot = f:CreateTexture(nil, "BACKGROUND", nil, -4)
  ui.paint(inBot, { 0.42, 0.30, 0.16, 0.44 })
  inBot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
  inBot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  inBot:SetHeight(1)
  return bg, edges
end

local function applyCraftStyle(b, on)
  if not (b and b._styleOn) then return end
  local st = on and b._styleOn or STYLE.btnDisabled
  paintColor(b.bg, st.fill)
  for _, e in ipairs(b.edges or {}) do paintColor(e, st.edge) end
  if b.labelText and st.text then
    b.labelText:SetTextColor(st.text[1], st.text[2], st.text[3])
  end
  if b.topHi then b.topHi:SetAlpha(on and 1 or 0.25) end
end

local function setButtonEnabled(b, on)
  if not b then return end
  local en = on and true or false
  if b.SetEnabled then
    try(b.SetEnabled, b, en)
  elseif en then
    try(b.Enable, b)
  else
    try(b.Disable, b)
  end
  applyCraftStyle(b, en)
end

-- Warm Warcraft crimson-gold / burnished-bronze craft button (matches Tacklebox tactile finish)
local function makeCraftBtn(parent, w, h, label, styleOn, onClick, tipTitle, tipText)
  local b = x.newFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(w, h)
  b._styleOn = styleOn or STYLE.btnPrimary
  b.bg, b.edges = paintBox(b, b._styleOn.fill, b._styleOn.edge)
  local topHi = b:CreateTexture(nil, "BACKGROUND", nil, -3)
  ui.paint(topHi, { 1, 0.88, 0.55, 0.18 })
  topHi:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  topHi:SetPoint("TOPRIGHT", b, "TOPRIGHT", -1, -1)
  topHi:SetHeight(1)
  b.topHi = topHi
  local botSh = b:CreateTexture(nil, "BACKGROUND", nil, -3)
  ui.paint(botSh, { 0, 0, 0, 0.45 })
  botSh:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 1, 1)
  botSh:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  botSh:SetHeight(1)
  local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetTextColor(b._styleOn.text[1], b._styleOn.text[2], b._styleOn.text[3])
  try(fs.SetWordWrap, fs, false)
  b.labelText = fs
  fs:SetText(label)
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  ui.paint(hl, { 1, 0.86, 0.42, 0.20 })
  b:SetScript("OnClick", function() pcall(onClick) end)
  if tipTitle then
    if type(tipTitle) == "function" then
      ui.tip(b, label, tipTitle)
    elseif tipText then
      ui.tip(b, tipTitle, tipText)
    else
      ui.tip(b, label, tipTitle)
    end
  end
  return b
end

local function makeCloseBtn(parent, size, onClick, tipText)
  local b = x.newFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(size, size)
  paintBox(b, { 0.38, 0.09, 0.08, 0.97 }, { 0.88, 0.70, 0.34, 0.98 })
  local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetText("X")
  fs:SetTextColor(1.00, 0.90, 0.42)
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  ui.paint(hl, { 1, 0.86, 0.42, 0.24 })
  b:SetScript("OnClick", function() pcall(onClick) end)
  if tipText then ui.tip(b, "Close", tipText) end
  return b
end

local function stylePill(b, active)
  local st = active and CHIP_ACTIVE or CHIP_IDLE
  paintColor(b.bg, st.fill)
  for _, e in ipairs(b.edges) do paintColor(e, st.edge) end
  if b.topHi then b.topHi:SetAlpha(active and 0.95 or 0.35) end
  if b.label then b.label:SetTextColor(st.text[1], st.text[2], st.text[3]) end
end

local function makePill(parent, width, height, text, onClick, tipTitle, tipText)
  local b = x.newFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(width, height)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  b.bg:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  local top = b:CreateTexture(nil, "BORDER")
  top:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
  top:SetHeight(1)
  local bot = b:CreateTexture(nil, "BORDER")
  bot:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
  bot:SetHeight(1)
  local left = b:CreateTexture(nil, "BORDER")
  left:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
  left:SetWidth(1)
  local right = b:CreateTexture(nil, "BORDER")
  right:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
  right:SetWidth(1)
  b.edges = { top, bot, left, right }
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  ui.paint(hl, { 1, 1, 1, 0.12 })
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.label:SetText(text)
  b:SetScript("OnClick", function() pcall(onClick) end)
  if tipTitle then ui.tip(b, tipTitle, tipText) end
  stylePill(b, false)
  return b
end

local function makeBorderedIcon(parent, size)
  local f = x.newFrame("Frame", nil, parent)
  if not f then return nil end
  f:SetSize(size, size)
  f.border = f:CreateTexture(nil, "BACKGROUND")
  f.border:SetAllPoints()
  ui.paint(f.border, { 0.64, 0.48, 0.24, 1 })
  f.tex = f:CreateTexture(nil, "ARTWORK")
  f.tex:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  f.tex:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  f.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  f.tex:SetTexture(x.QUESTION_ICON)
  return f
end

local function setIconInfo(iconFrame, texture, quality)
  if not iconFrame then return end
  iconFrame.tex:SetTexture(texture or x.QUESTION_ICON)
  local r, g, b = qualityBorderRGB(quality)
  ui.paint(iconFrame.border, { r, g, b, 1 })
end

-- Compact framed status/count badge (auto-sized to text so labels never clip).
local function makeBadge(parent, width, height)
  local f = x.newFrame("Frame", nil, parent)
  if not f then return nil end
  f:SetSize(width or 56, height or 17)
  f.bg = f:CreateTexture(nil, "BACKGROUND")
  f.bg:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  f.bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  local top = f:CreateTexture(nil, "BORDER")
  top:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  top:SetHeight(1)
  local bot = f:CreateTexture(nil, "BORDER")
  bot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  bot:SetHeight(1)
  local left = f:CreateTexture(nil, "BORDER")
  left:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
  left:SetWidth(1)
  local right = f:CreateTexture(nil, "BORDER")
  right:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  right:SetWidth(1)
  f.edges = { top, bot, left, right }
  f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.label:SetPoint("CENTER", f, "CENTER", 0, 0)
  try(f.label.SetWordWrap, f.label, false)
  return f
end

local function setBadge(badge, text, style, minW, maxW)
  if not badge then return 0 end
  style = style or STYLE.pillOwe
  paintColor(badge.bg, style.fill)
  for _, e in ipairs(badge.edges) do paintColor(e, style.edge) end
  badge.label:SetTextColor(style.text[1], style.text[2], style.text[3])
  badge.label:SetWidth(0)
  badge.label:SetText(text or "")
  local tw = safeNum(try(badge.label.GetStringWidth, badge.label), 32)
  local w = math.floor(tw + 12.5)
  if minW and w < minW then w = minW end
  if maxW and w > maxW then w = maxW end
  badge:SetWidth(w)
  badge.label:SetWidth(math.max(10, w - 6))
  return w
end

-- Warm antique-gold row hover highlight + 2px left gold accent bar (matching Character Panel's hover style).
local function attachHover(r)
  r.hoverBg = r:CreateTexture(nil, "BACKGROUND", nil, -1)
  r.hoverBg:SetAllPoints()
  ui.paint(r.hoverBg, STYLE.hoverFill)
  r.hoverBg:Hide()
  r.hoverBar = r:CreateTexture(nil, "OVERLAY")
  r.hoverBar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
  r.hoverBar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
  r.hoverBar:SetWidth(2)
  ui.paint(r.hoverBar, STYLE.goldBar)
  r.hoverBar:Hide()
  r.setHovered = function(on)
    if on then
      r.hoverBg:Show()
      r.hoverBar:Show()
    else
      r.hoverBg:Hide()
      r.hoverBar:Hide()
    end
  end
end

-- -------------------------------------------------------------- persistence --
function L.db()
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  local d = FantasyForceCharDB.tradeLedger
  if type(d) ~= "table" then
    d = { open = {}, history = {}, nextId = 1 }
    FantasyForceCharDB.tradeLedger = d
  end
  if type(d.open) ~= "table" then d.open = {} end
  if type(d.history) ~= "table" then d.history = {} end
  if type(d.nextId) ~= "number" or d.nextId < 1 then d.nextId = 1 end
  return d
end

function L.autoOpenOnTrade()
  return not (type(FantasyForceCharDB) == "table" and FantasyForceCharDB.tradeLedgerAuto == false)
end

function L.setAutoOpenOnTrade(on)
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if on then FantasyForceCharDB.tradeLedgerAuto = nil else FantasyForceCharDB.tradeLedgerAuto = false end
  if L.isTradeOpen() then
    local partner = L.currentTradePartner()
    if on or (partner ~= "" and L.findOpen(partner)) then
      L.showDrawer()
    else
      L.hideDrawer()
    end
  end
end

-- ------------------------------------------------------------------ queries --
function L.remaining(it)
  if type(it) ~= "table" then return 0 end
  return math.max(0, floor(safeNum(it.received, 0)) - floor(safeNum(it.returned, 0)))
end

function L.heldStats(rec)
  if type(rec) ~= "table" or type(rec.items) ~= "table" then return 0, 0 end
  local total, kinds = 0, 0
  for _, it in pairs(rec.items) do
    local rem = L.remaining(it)
    if rem > 0 then
      total = total + rem
      kinds = kinds + 1
    end
  end
  return total, kinds
end

function L.sortedItems(rec)
  local held, done = {}, {}
  if type(rec) ~= "table" or type(rec.items) ~= "table" then return held, done end
  for _, it in pairs(rec.items) do
    if L.remaining(it) > 0 then
      held[#held + 1] = it
    elseif safeNum(it.returned, 0) > 0 or safeNum(it.received, 0) > 0 then
      done[#done + 1] = it
    end
  end
  local function cmp(a, b)
    local qa, qb = safeNum(a.quality, 1), safeNum(b.quality, 1)
    if qa ~= qb then return qa > qb end
    return safeStr(a.name) < safeStr(b.name)
  end
  table.sort(held, cmp)
  table.sort(done, cmp)
  return held, done
end

function L.gameBalance(rec)
  if type(rec) ~= "table" then return 0 end
  return floor(safeNum(rec.gameBalance, 0))
end

local function gameCountSummary(rec)
  local games = type(rec) == "table" and type(rec.games) == "table" and rec.games or {}
  local dr, ld = 0, 0
  for _, g in ipairs(games) do
    if type(g) == "table" then
      if g.game == "liarsdice" then ld = ld + 1 else dr = dr + 1 end
    end
  end
  local parts = {}
  if dr > 0 then parts[#parts + 1] = dr .. " Deathroll" end
  if ld > 0 then parts[#parts + 1] = ld .. " Liar's Dice" end
  return table.concat(parts, ", ")
end

local function resolvePartnerClass(partner)
  local want = cleanPartner(partner):lower()
  if want == "" then return nil end
  local units = { "target", "mouseover", "party1", "party2", "party3", "party4" }
  for i = 1, 40 do units[#units + 1] = "raid" .. i end
  for _, u in ipairs(units) do
    if try(UnitExists, u) == true then
      local nm = cleanPartner(try(UnitName, u)):lower()
      if nm == want then
        local _, cls = try(UnitClass, u)
        local sc = safeStr(cls)
        if sc ~= "" then return sc end
      end
    end
  end
  if x.roster then
    local list = try(x.roster)
    if type(list) == "table" then
      for _, m in ipairs(list) do
        if type(m) == "table" and cleanPartner(m.name):lower() == want then
          local sc = safeStr(m.class)
          if sc ~= "" then return sc end
        end
      end
    end
  end
  return nil
end

function L.gameSummary(focusPartner)
  local owedByMe, owedToMe, debtors = 0, 0, 0
  local focus = cleanPartner(focusPartner)
  local focusLow = focus:lower()
  local focusBal = 0
  local topPartner = nil
  local open = L.db().open
  for _, rec in ipairs(open) do
    if type(rec) == "table" then
      local bal = L.gameBalance(rec)
      local p = cleanPartner(rec.partner)
      if p ~= "" then
        if bal < 0 then
          owedByMe = owedByMe + (-bal)
          debtors = debtors + 1
          if not topPartner then topPartner = p end
        elseif bal > 0 then
          owedToMe = owedToMe + bal
          debtors = debtors + 1
          if not topPartner then topPartner = p end
        end
        if focusLow ~= "" and p:lower() == focusLow then
          focusBal = bal
        end
      end
    end
  end
  return {
    owedByMe = owedByMe,
    owedToMe = owedToMe,
    net = owedToMe - owedByMe,
    debtors = debtors,
    focusPartner = focus,
    focusBalance = focusBal,
    topPartner = topPartner,
  }
end

-- Concise single-line net-item preview for a record (shared by customer list rows and L.summaryLines).
local function partnerItemPreview(rec, maxItems)
  if type(rec) ~= "table" then return "" end
  local held = L.sortedItems(rec)
  local gameBal = L.gameBalance(rec)
  local games = type(rec.games) == "table" and rec.games or {}
  local limit = maxItems or 3
  local parts = {}
  if #held > 0 then
    local shown = math.min(#held, limit)
    for i = 1, shown do
      local it = held[i]
      local rem = L.remaining(it)
      local nm = safeStr(it.name)
      if rem > 0 and nm ~= "" then
        parts[#parts + 1] = rem .. "x " .. nm
      end
    end
    local text = table.concat(parts, ", ")
    if #held > shown then
      text = text .. " +" .. (#held - shown)
    end
    if gameBal ~= 0 then
      text = text .. " | Tab " .. formatMoney(gameBal, true)
    end
    return text
  end
  if gameBal ~= 0 or #games > 0 then
    local gs = gameCountSummary(rec)
    if gameBal < 0 then
      parts[#parts + 1] = "You owe " .. coinPlain(-gameBal) .. (gs ~= "" and (" (" .. gs .. ")") or "")
    elseif gameBal > 0 then
      parts[#parts + 1] = "Owes you " .. coinPlain(gameBal) .. (gs ~= "" and (" (" .. gs .. ")") or "")
    else
      parts[#parts + 1] = "Tab even" .. (gs ~= "" and (" (" .. gs .. ")") or "")
    end
  end
  local ench = type(rec.enchants) == "table" and rec.enchants or {}
  if #ench > 0 then
    local last = ench[#ench]
    local enName = type(last) == "table" and safeStr(last.enchant) or ""
    local itName = type(last) == "table" and safeStr(last.item) or ""
    if enName ~= "" and itName ~= "" then
      parts[#parts + 1] = enName .. " (" .. itName .. ")"
    else
      parts[#parts + 1] = #ench .. (#ench == 1 and " enchant" or " enchants")
    end
  end
  local netGold = safeNum(rec.moneyIn, 0) - safeNum(rec.moneyOut, 0)
  if netGold ~= 0 and gameBal == 0 and #games == 0 then
    parts[#parts + 1] = "Net " .. formatMoney(netGold, true)
  end
  if #parts > 0 then return table.concat(parts, " · ") end
  local note = safeStr(rec.statusNote)
  return note ~= "" and note or "All mats returned"
end

-- Shared open-balance summary for tooltips and the RP pie's Trade sub-menu.
-- Returns { openCount, totalItems, overflow, lines = { { partner, class, owedCount, owedKinds, summary, money, enchants, updatedAt } ... } }.
function L.summaryLines(maxPartners)
  local limit = maxPartners == nil and 4 or math.max(0, floor(safeNum(maxPartners, 4)))
  local open = L.db().open
  local valid = {}
  for _, rec in ipairs(open) do
    if type(rec) == "table" then
      local partner = cleanPartner(rec.partner)
      if partner ~= "" then
        valid[#valid + 1] = rec
      end
    end
  end
  table.sort(valid, function(a, b)
    return safeNum(a.updatedAt, 0) > safeNum(b.updatedAt, 0)
  end)

  local openCount = #valid
  local totalItems = 0
  local totalGameOwedByMe, totalGameOwedToMe = 0, 0
  local lines = {}
  for i, rec in ipairs(valid) do
    local owedCount, owedKinds = L.heldStats(rec)
    local gameBal = L.gameBalance(rec)
    totalItems = totalItems + owedCount
    if gameBal < 0 then totalGameOwedByMe = totalGameOwedByMe + (-gameBal)
    elseif gameBal > 0 then totalGameOwedToMe = totalGameOwedToMe + gameBal end
    if i <= limit then
      local cls = safeStr(rec.class)
      local netMoney = floor(safeNum(rec.moneyIn, 0)) - floor(safeNum(rec.moneyOut, 0))
      local enchCount = type(rec.enchants) == "table" and #rec.enchants or 0
      lines[#lines + 1] = {
        partner = cleanPartner(rec.partner),
        class = cls ~= "" and cls or nil,
        owedCount = owedCount,
        owedKinds = owedKinds,
        gameBalance = gameBal,
        summary = partnerItemPreview(rec, 4),
        money = netMoney,
        enchants = enchCount,
        updatedAt = safeNum(rec.updatedAt, 0),
      }
    end
  end
  local overflow = math.max(0, openCount - limit)
  if overflow > 0 then
    lines[#lines + 1] = {
      overflow = overflow,
      summary = "+" .. overflow .. " more open " .. (overflow == 1 and "balance" or "balances"),
    }
  end
  return {
    openCount = openCount,
    totalItems = totalItems,
    totalGameOwedByMe = totalGameOwedByMe,
    totalGameOwedToMe = totalGameOwedToMe,
    overflow = overflow,
    lines = lines,
  }
end

function L.findOpen(partner)
  local target = cleanPartner(partner):lower()
  if target == "" then return nil, nil end
  local open = L.db().open
  for i, rec in ipairs(open) do
    if type(rec) == "table" and cleanPartner(rec.partner):lower() == target then
      return rec, i
    end
  end
  return nil, nil
end

function L.isTradeOpen()
  if L.active ~= nil then return true end
  if type(TradeFrame) == "table" and try(TradeFrame.IsShown, TradeFrame) == true then return true end
  return false
end

function L.currentTradePartner()
  local npc = cleanPartner(try(UnitName, "npc"))
  if npc ~= "" then return npc end
  if L.active and L.active.partner and L.active.partner ~= "" then return L.active.partner end
  return ""
end

function L.inPlayerTradeCount(it)
  if not L.isTradeOpen() or type(it) ~= "table" then return 0 end
  local wantId = tonumber(it.id)
  local wantName = safeStr(it.name):lower()
  local total = 0
  for slot = 1, 6 do
    local name, _, qty = try(GetTradePlayerItemInfo, slot)
    local sname = safeStr(name)
    if sname ~= "" then
      local link = try(GetTradePlayerItemLink, slot)
      local id = parseItemId(link)
      local match = false
      if wantId and id then
        match = (wantId == id)
      elseif wantName ~= "" then
        match = (sname:lower() == wantName)
      end
      if match then
        total = total + math.max(1, floor(safeNum(qty, 1)))
      end
    end
  end
  return total
end

-- ------------------------------------------------------------ trade capture --
local function readTradeSide(infoFn, linkFn)
  local items = {}
  for slot = 1, 6 do
    local name, tex, qty, quality = try(infoFn, slot)
    local sname = safeStr(name)
    if sname ~= "" then
      local link = safeStr(try(linkFn, slot))
      local id = parseItemId(link)
      local key = itemKey(id, sname)
      if key then
        items[#items + 1] = {
          slot = slot,
          key = key,
          id = id,
          name = sname,
          icon = (not isSecret(tex) and tex) or (id and x.itemIcon(id)) or x.QUESTION_ICON,
          count = math.max(1, floor(safeNum(qty, 1))),
          quality = safeNum(quality, 1),
          link = link ~= "" and link or nil,
        }
      end
    end
  end
  return items
end

local function readEnchantSlot()
  local tName, _, _, _, _, tEnch = try(GetTradeTargetItemInfo, L.ENCHANT_SLOT)
  local tn, te = safeStr(tName), safeStr(tEnch)
  if tn ~= "" and te ~= "" then
    return { name = tn, enchant = te, side = "target" }
  end
  local pName, _, _, _, pEnch = try(GetTradePlayerItemInfo, L.ENCHANT_SLOT)
  local pn, pe = safeStr(pName), safeStr(pEnch)
  if pn ~= "" and pe ~= "" then
    return { name = pn, enchant = pe, side = "player" }
  end
  return nil
end

function L.snapshot()
  local snap = L.active
  if not snap then
    snap = {
      partner = "",
      class = "",
      received = {},
      given = {},
      enchantTarget = nil,
      moneyIn = 0,
      moneyOut = 0,
      playerAccepted = 0,
      targetAccepted = 0,
      committed = false,
    }
    L.active = snap
  end
  local npc = cleanPartner(try(UnitName, "npc"))
  if npc ~= "" then snap.partner = npc end
  local _, cls = try(UnitClass, "npc")
  local scls = safeStr(cls)
  if scls ~= "" then snap.class = scls end
  snap.received = readTradeSide(GetTradeTargetItemInfo, GetTradeTargetItemLink)
  snap.given = readTradeSide(GetTradePlayerItemInfo, GetTradePlayerItemLink)
  snap.enchantTarget = readEnchantSlot()
  snap.moneyIn = math.max(0, floor(safeNum(try(GetTargetTradeMoney), 0)))
  snap.moneyOut = math.max(0, floor(safeNum(try(GetPlayerTradeMoney), 0)))
  return snap
end

local function mergeItem(rec, entry, field)
  local key = entry.key or itemKey(entry.id, entry.name)
  if not key then return end
  local cur = rec.items[key]
  if not cur then
    cur = {
      key = key,
      id = entry.id,
      name = entry.name,
      icon = entry.icon or (entry.id and x.itemIcon(entry.id)) or x.QUESTION_ICON,
      quality = safeNum(entry.quality, 1),
      link = entry.link,
      received = 0,
      returned = 0,
    }
    rec.items[key] = cur
  else
    if entry.id and not cur.id then cur.id = entry.id end
    if entry.link and not cur.link then cur.link = entry.link end
    if entry.icon and cur.icon == x.QUESTION_ICON then cur.icon = entry.icon end
    if entry.quality and entry.quality > safeNum(cur.quality, 0) then cur.quality = entry.quality end
  end
  cur[field] = floor(safeNum(cur[field], 0)) + math.max(1, floor(safeNum(entry.count, 1)))
end

local sayStatus

function L.commitTrade(snap)
  if type(snap) ~= "table" then return false end
  local partner = cleanPartner(snap.partner)
  if partner == "" then return false end
  local hasRecv = type(snap.received) == "table" and #snap.received > 0
  local hasGiven = type(snap.given) == "table" and #snap.given > 0
  local hasMoney = safeNum(snap.moneyIn, 0) > 0 or safeNum(snap.moneyOut, 0) > 0
  local hasEnch = type(snap.enchantTarget) == "table" and safeStr(snap.enchantTarget.name) ~= ""
    and safeStr(snap.enchantTarget.enchant) ~= ""
  if not (hasRecv or hasGiven or hasMoney or hasEnch) then return false end

  local db = L.db()
  local now = nowTime()
  local rec = L.findOpen(partner)
  if not rec then
    rec = {
      id = db.nextId,
      partner = partner,
      class = safeStr(snap.class) ~= "" and safeStr(snap.class) or nil,
      openedAt = now,
      updatedAt = now,
      items = {},
      moneyIn = 0,
      moneyOut = 0,
      gameBalance = 0,
      games = {},
      enchants = {},
      trades = {},
    }
    db.nextId = db.nextId + 1
    table.insert(db.open, 1, rec)
  else
    rec.updatedAt = now
    if safeStr(snap.class) ~= "" then rec.class = safeStr(snap.class) end
  end

  for _, e in ipairs(snap.received or {}) do mergeItem(rec, e, "received") end
  for _, e in ipairs(snap.given or {}) do mergeItem(rec, e, "returned") end
  local prevGameBal = L.gameBalance(rec)
  local gamePaid, gameCollected = 0, 0
  local mIn = safeNum(snap.moneyIn, 0)
  local mOut = safeNum(snap.moneyOut, 0)
  if prevGameBal < 0 and mOut > 0 then
    gamePaid = math.min(mOut, -prevGameBal)
    rec.gameBalance = prevGameBal + gamePaid
  elseif prevGameBal > 0 and mIn > 0 then
    gameCollected = math.min(mIn, prevGameBal)
    rec.gameBalance = prevGameBal - gameCollected
  end
  rec.moneyIn = safeNum(rec.moneyIn, 0) + mIn
  rec.moneyOut = safeNum(rec.moneyOut, 0) + mOut
  if hasEnch then
    rec.enchants = rec.enchants or {}
    rec.enchants[#rec.enchants + 1] = {
      item = snap.enchantTarget.name,
      enchant = snap.enchantTarget.enchant,
      side = snap.enchantTarget.side,
      at = now,
    }
  end

  rec.trades = rec.trades or {}
  rec.trades[#rec.trades + 1] = {
    at = now,
    received = snap.received or {},
    given = snap.given or {},
    moneyIn = safeNum(snap.moneyIn, 0),
    moneyOut = safeNum(snap.moneyOut, 0),
    gamePaid = gamePaid > 0 and gamePaid or nil,
    gameCollected = gameCollected > 0 and gameCollected or nil,
    enchantTarget = hasEnch and snap.enchantTarget or nil,
  }
  while #rec.trades > L.MAX_TRADES_PER_RECORD do
    table.remove(rec.trades, 1)
  end

  -- Sort open list by most recently updated first
  table.sort(db.open, function(a, b) return safeNum(a.updatedAt, 0) > safeNum(b.updatedAt, 0) end)

  -- Auto-settle when every received item has been returned and no new items were received in this trade
  local hadReceived, anyRemaining = false, false
  for _, it in pairs(rec.items) do
    if safeNum(it.received, 0) > 0 then hadReceived = true end
    if L.remaining(it) > 0 then anyRemaining = true end
  end
  local curGameBal = L.gameBalance(rec)
  if prevGameBal ~= 0 and curGameBal == 0 and not anyRemaining and not hasRecv then
    L.markDone(rec.partner, "Debt paid")
    return true
  end
  if hadReceived and not anyRemaining and not hasRecv and curGameBal == 0 then
    L.markDone(rec.partner, "All items returned")
    return true
  end

  L.refreshAll()
  return true
end

function L.recordGame(partner, deltaCopper, meta)
  partner = cleanPartner(partner)
  local delta = floor(safeNum(deltaCopper, 0))
  if partner == "" or delta == 0 then return nil end
  meta = type(meta) == "table" and meta or {}

  local db = L.db()
  local now = nowTime()
  local cls = safeStr(meta.class)
  if cls == "" then cls = resolvePartnerClass(partner) or "" end
  local rec = L.findOpen(partner)
  if not rec then
    rec = {
      id = db.nextId,
      partner = partner,
      class = cls ~= "" and cls or nil,
      openedAt = now,
      updatedAt = now,
      items = {},
      moneyIn = 0,
      moneyOut = 0,
      gameBalance = 0,
      games = {},
      enchants = {},
      trades = {},
    }
    db.nextId = db.nextId + 1
    table.insert(db.open, 1, rec)
  else
    rec.updatedAt = now
    if cls ~= "" and not rec.class then rec.class = cls end
  end

  rec.gameBalance = L.gameBalance(rec) + delta
  rec.games = type(rec.games) == "table" and rec.games or {}
  local kind = safeStr(meta.game)
  if kind == "" then kind = "deathroll" end
  local stake = floor(math.abs(safeNum(meta.stake, delta)))
  local note = safeStr(meta.note)
  if note == "" then
    note = (kind == "liarsdice" and "Liar's Dice" or "Deathroll") .. " (" .. coinPlain(stake) .. ")"
  end
  rec.games[#rec.games + 1] = {
    game = kind,
    delta = delta,
    stake = stake,
    won = delta > 0,
    note = note,
    at = now,
  }
  while #rec.games > L.MAX_GAMES_PER_RECORD do
    table.remove(rec.games, 1)
  end

  table.sort(db.open, function(a, b) return safeNum(a.updatedAt, 0) > safeNum(b.updatedAt, 0) end)
  L.refreshAll()
  return rec
end

function L.undoLastGame(partnerOrId)
  local db = L.db()
  local idx, rec
  if type(partnerOrId) == "number" then
    for i, r in ipairs(db.open) do
      if r.id == partnerOrId then idx, rec = i, r break end
    end
  else
    rec, idx = L.findOpen(partnerOrId)
  end
  if not (rec and idx) then return false, "No open balance found." end
  local games = type(rec.games) == "table" and rec.games or {}
  if #games == 0 then return false, "No games to undo." end

  local last = table.remove(games)
  local delta = floor(safeNum(last and last.delta, 0))
  rec.gameBalance = L.gameBalance(rec) - delta
  rec.updatedAt = nowTime()

  local hasItems = type(rec.items) == "table" and next(rec.items) ~= nil
  local hasEnch = type(rec.enchants) == "table" and #rec.enchants > 0
  local hasTrades = type(rec.trades) == "table" and #rec.trades > 0
  if #games == 0 and L.gameBalance(rec) == 0 and not hasItems and not hasEnch and not hasTrades then
    table.remove(db.open, idx)
  end

  L.refreshAll()
  local msg = "Undid " .. safeStr(last and last.note ~= "" and last.note or "last game") .. "."
  sayStatus(msg)
  return true, msg
end

function L.markDone(partnerOrId, note)
  local db = L.db()
  local idx, rec
  if type(partnerOrId) == "number" then
    for i, r in ipairs(db.open) do
      if r.id == partnerOrId then idx, rec = i, r break end
    end
  else
    rec, idx = L.findOpen(partnerOrId)
  end
  if not (rec and idx) then return false end
  table.remove(db.open, idx)
  rec.settledAt = nowTime()
  rec.statusNote = safeStr(note) ~= "" and safeStr(note) or "Done"
  table.insert(db.history, 1, rec)
  while #db.history > L.MAX_HISTORY do
    table.remove(db.history)
  end
  L.refreshAll()
  return true
end

function L.reopen(id)
  local db = L.db()
  local idx, rec
  for i, r in ipairs(db.history) do
    if r.id == id then idx, rec = i, r break end
  end
  if not (rec and idx) then return false end
  table.remove(db.history, idx)
  rec.settledAt = nil
  rec.statusNote = nil
  rec.updatedAt = nowTime()
  local existing = L.findOpen(rec.partner)
  if existing then
    for k, it in pairs(rec.items or {}) do
      local cur = existing.items[k]
      if cur then
        cur.received = safeNum(cur.received, 0) + safeNum(it.received, 0)
        cur.returned = safeNum(cur.returned, 0) + safeNum(it.returned, 0)
      else
        existing.items[k] = it
      end
    end
    existing.moneyIn = safeNum(existing.moneyIn, 0) + safeNum(rec.moneyIn, 0)
    existing.moneyOut = safeNum(existing.moneyOut, 0) + safeNum(rec.moneyOut, 0)
    existing.gameBalance = L.gameBalance(existing) + L.gameBalance(rec)
    existing.games = type(existing.games) == "table" and existing.games or {}
    for _, g in ipairs(rec.games or {}) do
      existing.games[#existing.games + 1] = g
    end
    while #existing.games > L.MAX_GAMES_PER_RECORD do
      table.remove(existing.games, 1)
    end
    for _, en in ipairs(rec.enchants or {}) do
      existing.enchants[#existing.enchants + 1] = en
    end
    existing.updatedAt = rec.updatedAt
  else
    table.insert(db.open, 1, rec)
  end
  L.refreshAll()
  return true
end

function L.clearHistory()
  local db = L.db()
  db.history = {}
  L.refreshAll()
  return true
end

-- ---------------------------------------------------------- 1-click return --
sayStatus = function(msg)
  if not msg or msg == "" then return end
  L.lastStatus = msg
  L.lastStatusAt = nowTime()
  if L.drawer and L.drawer.status then
    L.drawer.status:SetText(msg)
  end
  if L.window and L.window.detailStatus then
    L.window.detailStatus:SetText(msg)
  end
  ns.after(L.SAY_FOR + 0.1, function()
    if nowTime() - safeNum(L.lastStatusAt, 0) >= L.SAY_FOR then
      L.lastStatus = nil
      L.refreshAll()
    end
  end)
end

local function freeTradeSlots()
  local out = {}
  for s = 1, 6 do
    local name = try(GetTradePlayerItemInfo, s)
    if safeStr(name) == "" then out[#out + 1] = s end
  end
  return out
end

local function readBagSlot(bag, slot)
  local C = containerApi()
  if type(C.GetContainerItemInfo) == "function" then
    local info = try(C.GetContainerItemInfo, bag, slot)
    if type(info) == "table" and not isSecret(info) then
      local id = safeNum(info.itemID, nil) or parseItemId(info.hyperlink)
      local count = floor(safeNum(info.stackCount, 1))
      local name = safeStr(info.itemName)
      if name == "" and id then name = safeStr(x.itemName(id)) end
      return { bag = bag, slot = slot, id = id, name = name, count = count, locked = info.isLocked and true or false }
    end
    return nil
  end
  if type(GetContainerItemInfo) == "function" then
    local _, count, locked, _, _, _, link, _, _, itemID = try(GetContainerItemInfo, bag, slot)
    if count then
      local id = safeNum(itemID, nil) or parseItemId(link)
      local name = id and safeStr(x.itemName(id)) or ""
      return { bag = bag, slot = slot, id = id, name = name, count = floor(safeNum(count, 1)), locked = locked and true or false }
    end
  end
  return nil
end

-- Total count of `it` currently carried in the player's bags (matches findBagStacks matching rules).
local function countInBags(it)
  if type(it) ~= "table" then return 0 end
  local C = containerApi()
  local getNum = C.GetContainerNumSlots or GetContainerNumSlots
  local maxBag = safeNum(NUM_BAG_SLOTS, 4)
  local wantId = tonumber(it.id)
  local wantName = safeStr(it.name):lower()
  local total = 0
  for bag = 0, maxBag do
    local n = floor(safeNum(try(getNum, bag), 0))
    for slot = 1, n do
      local s = readBagSlot(bag, slot)
      if s and s.count > 0 then
        local match = false
        if wantId and s.id then
          match = (wantId == s.id)
        elseif wantName ~= "" and s.name ~= "" then
          match = (s.name:lower() == wantName)
        end
        if match then total = total + s.count end
      end
    end
  end
  return total
end

local function findBagStacks(it, usedBagSlots, need)
  local C = containerApi()
  local getNum = C.GetContainerNumSlots or GetContainerNumSlots
  local maxBag = safeNum(NUM_BAG_SLOTS, 4)
  local wantId = tonumber(it.id)
  local wantName = safeStr(it.name):lower()
  local stacks = {}
  for bag = 0, maxBag do
    local n = floor(safeNum(try(getNum, bag), 0))
    for slot = 1, n do
      local key = bag .. ":" .. slot
      if not usedBagSlots[key] then
        local s = readBagSlot(bag, slot)
        if s and not s.locked and s.count > 0 then
          local match = false
          if wantId and s.id then
            match = (wantId == s.id)
          elseif wantName ~= "" and s.name ~= "" then
            match = (s.name:lower() == wantName)
          end
          if match then stacks[#stacks + 1] = s end
        end
      end
    end
  end
  -- Prefer exact stack == need first (no split), then stacks < need (largest first), then stacks > need (smallest first)
  table.sort(stacks, function(a, b)
    local ae, be = a.count == need, b.count == need
    if ae ~= be then return ae end
    local al, bl = a.count < need, b.count < need
    if al ~= bl then return al end
    if al then return a.count > b.count end
    return a.count < b.count
  end)
  return stacks
end

local function checkReturnGuards(partner)
  if inCombat() then return false, "Wait till the fight's over." end
  if try(GetCursorInfo) ~= nil then return false, "Clear your cursor first." end
  local tradeOpen = L.isTradeOpen()
  local npc = L.currentTradePartner()
  if not tradeOpen then
    return false, "Open trade with " .. (partner ~= "" and partner or "them") .. " to return items."
  end
  if partner ~= "" and npc:lower() ~= partner:lower() then
    return false, "Open trade with " .. partner .. " to return items."
  end
  return true, nil
end

-- Internal placement worker shared by putInTrade and returnAll.
-- Returns placed, short, slotsFull.
local function placeItemIntoTrade(it, wantQty, freeSlots, usedBagSlots)
  local owed = wantQty ~= nil and math.max(0, floor(wantQty)) or L.remaining(it)
  local already = L.inPlayerTradeCount(it)
  local need = math.max(0, owed - already)
  if need <= 0 then return 0, 0, false end

  local C = containerApi()
  local pickup = C.PickupContainerItem or PickupContainerItem
  local split = C.SplitContainerItem or SplitContainerItem
  local placed = 0
  local stacks = findBagStacks(it, usedBagSlots, need)
  for _, cand in ipairs(stacks) do
    if need <= 0 then break end
    if #freeSlots == 0 then
      return placed, need, true
    end
    local tradeSlot = table.remove(freeSlots, 1)
    if cand.count <= need then
      try(pickup, cand.bag, cand.slot)
      try(ClickTradeButton, tradeSlot)
      if try(GetCursorInfo) ~= nil then
        -- Placement didn't consume cursor; put slot back and stop safely
        table.insert(freeSlots, 1, tradeSlot)
        break
      end
      usedBagSlots[cand.bag .. ":" .. cand.slot] = true
      placed = placed + cand.count
      need = need - cand.count
    else
      try(split, cand.bag, cand.slot, need)
      try(ClickTradeButton, tradeSlot)
      if try(GetCursorInfo) ~= nil then
        table.insert(freeSlots, 1, tradeSlot)
        break
      end
      usedBagSlots[cand.bag .. ":" .. cand.slot] = true
      placed = placed + need
      need = 0
    end
  end
  return placed, need, (need > 0 and #freeSlots == 0)
end

function L.putInTrade(it, qty, partner)
  if type(it) ~= "table" then return false, "Nothing to return." end
  partner = cleanPartner(partner or L.currentTradePartner())
  local ok, why = checkReturnGuards(partner)
  if not ok then
    sayStatus(why)
    return false, why
  end
  local owed = qty ~= nil and math.max(0, floor(qty)) or L.remaining(it)
  local already = L.inPlayerTradeCount(it)
  local need = math.max(0, owed - already)
  if need <= 0 then
    local msg = "Already in trade."
    sayStatus(msg)
    return true, msg
  end
  local freeSlots = freeTradeSlots()
  if #freeSlots == 0 then
    local msg = "Trade window is full (6/6 slots)."
    sayStatus(msg)
    return false, msg
  end
  local usedBagSlots = {}
  local placed, short, slotsFull = placeItemIntoTrade(it, owed, freeSlots, usedBagSlots)
  L.refreshAll()
  if placed == 0 and short > 0 then
    local msg = slotsFull and "Trade window is full (6/6 slots)."
      or ("Returned what's in bags (short " .. short .. ").")
    sayStatus(msg)
    return false, msg
  end
  if short > 0 then
    local msg = slotsFull
      and "Filled 6 trade slots - accept and click Return all again for the rest."
      or ("Returned what's in bags (short " .. short .. ").")
    sayStatus(msg)
    return placed > 0, msg
  end
  local msg = "Placed " .. placed .. "x " .. safeStr(it.name) .. " in trade."
  sayStatus(msg)
  return true, msg
end

function L.returnAll(partner)
  partner = cleanPartner(partner or L.currentTradePartner())
  local ok, why = checkReturnGuards(partner)
  if not ok then
    sayStatus(why)
    return false, why
  end
  local rec = L.findOpen(partner)
  if not rec then
    local msg = "No open balance for " .. (partner ~= "" and partner or "this player") .. "."
    sayStatus(msg)
    return false, msg
  end
  local held = L.sortedItems(rec)
  if #held == 0 then
    local msg = "Nothing left to return."
    sayStatus(msg)
    return true, msg
  end
  local freeSlots = freeTradeSlots()
  local usedBagSlots = {}
  local totalPlaced, totalShort, hitSlotCap = 0, 0, false
  for _, it in ipairs(held) do
    local owed = L.remaining(it)
    local already = L.inPlayerTradeCount(it)
    if owed > already then
      if #freeSlots == 0 then
        hitSlotCap = true
        totalShort = totalShort + (owed - already)
      else
        local placed, short, full = placeItemIntoTrade(it, owed, freeSlots, usedBagSlots)
        totalPlaced = totalPlaced + placed
        totalShort = totalShort + short
        if full then hitSlotCap = true end
      end
    end
  end
  L.refreshAll()
  if totalPlaced == 0 and totalShort == 0 then
    local msg = "Everything owed is already in trade."
    sayStatus(msg)
    return true, msg
  end
  if hitSlotCap then
    local msg = "Filled 6 trade slots - accept and click Return all again for the rest."
    sayStatus(msg)
    return totalPlaced > 0, msg
  end
  if totalShort > 0 then
    local msg = "Returned what's in bags (short " .. totalShort .. ")."
    sayStatus(msg)
    return totalPlaced > 0, msg
  end
  local msg = "Placed all remaining items in trade (" .. totalPlaced .. ")."
  sayStatus(msg)
  return true, msg
end

function L.putGoldInTrade(copper, partner)
  partner = cleanPartner(partner or L.currentTradePartner())
  if inCombat() then
    local msg = "Wait till the fight's over."
    sayStatus(msg)
    return false, msg
  end
  local tradeOpen = L.isTradeOpen()
  local npc = L.currentTradePartner()
  if not tradeOpen or (partner ~= "" and npc:lower() ~= partner:lower()) then
    local msg = "Open trade with " .. (partner ~= "" and partner or "them") .. " to pay gold."
    sayStatus(msg)
    return false, msg
  end
  local targetCopper = copper ~= nil and floor(safeNum(copper, 0)) or nil
  if targetCopper == nil then
    local rec = L.findOpen(partner)
    local bal = L.gameBalance(rec)
    targetCopper = bal < 0 and (-bal) or 0
  end
  if targetCopper <= 0 then
    local msg = "Nothing owed to " .. (partner ~= "" and partner or "them") .. "."
    sayStatus(msg)
    return false, msg
  end
  local already = floor(safeNum(try(GetPlayerTradeMoney), 0))
  if already == targetCopper then
    local msg = "Already in trade."
    sayStatus(msg)
    return true, msg
  end
  local have = floor(safeNum(try(GetMoney), 0))
  if have <= 0 then
    local msg = "Not enough gold on you."
    sayStatus(msg)
    return false, msg
  end
  local place = math.min(targetCopper, have)
  try(SetTradeMoney, place)
  L.snapshot()
  L.refreshAll()
  if place < targetCopper then
    local msg = "Placed " .. coinPlain(place) .. " in trade (short " .. coinPlain(targetCopper - place) .. ")."
    sayStatus(msg)
    return true, msg
  end
  local msg = "Placed " .. coinPlain(place) .. " in trade."
  sayStatus(msg)
  return true, msg
end

local function findTradeUnit(partner)
  local want = cleanPartner(partner):lower()
  if want == "" then return nil end
  local units = { "target", "mouseover", "party1", "party2", "party3", "party4" }
  for i = 1, 40 do units[#units + 1] = "raid" .. i end
  for _, u in ipairs(units) do
    if try(UnitExists, u) == true then
      local nm = cleanPartner(try(UnitName, u)):lower()
      if nm == want then return u end
    end
  end
  return nil
end

function L.openTradeWith(partner)
  partner = cleanPartner(partner)
  if partner == "" then
    local msg = "No player selected."
    sayStatus(msg)
    return false, msg
  end
  if inCombat() then
    local msg = "Wait till the fight's over."
    sayStatus(msg)
    return false, msg
  end
  if L.isTradeOpen() and L.currentTradePartner():lower() == partner:lower() then
    local msg = "Already trading " .. partner .. "."
    sayStatus(msg)
    return true, msg
  end
  local unit = findTradeUnit(partner)
  if not unit then
    local msg = "Target " .. partner .. " first to open trade."
    sayStatus(msg)
    return false, msg
  end
  if type(CheckInteractDistance) == "function" then
    local inRange = try(CheckInteractDistance, unit, 2)
    if inRange == false then
      local msg = "Move closer to " .. partner .. " to trade."
      sayStatus(msg)
      return false, msg
    end
  end
  try(InitiateTrade, unit)
  local msg = "Opening trade with " .. partner .. "."
  sayStatus(msg)
  return true, msg
end

-- ---------------------------------------------------- Live Trade Drawer UI --
L.DRAWER_W, L.DRAWER_H = 344, 392
L.DRAWER_ROWS, L.DRAWER_ROW_H = 5, 40

local function placeDrawer(f)
  if not f then return end
  f:ClearAllPoints()
  if type(TradeFrame) == "table" and try(TradeFrame.IsShown, TradeFrame) == true then
    f:SetPoint("TOPLEFT", TradeFrame, "TOPRIGHT", 6, 0)
    return
  end
  f:SetPoint("CENTER", UIParent, "CENTER", 180, 40)
end

local function makeDrawerRow(d, i)
  local rowW = d.listW - 4
  local r = x.newFrame("Button", nil, d.list)
  if not r then return nil end
  r:SetSize(rowW, L.DRAWER_ROW_H)
  r:SetPoint("TOPLEFT", d.list, "TOPLEFT", 2, -4 - (i - 1) * L.DRAWER_ROW_H)
  r.bg = r:CreateTexture(nil, "BACKGROUND", nil, -6)
  r.bg:SetAllPoints()
  ui.paint(r.bg, i % 2 == 1 and STYLE.rowOdd or STYLE.rowEven)
  r.rule = r:CreateTexture(nil, "BACKGROUND", nil, -4)
  r.rule:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 4, 0)
  r.rule:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -4, 0)
  r.rule:SetHeight(1)
  ui.paint(r.rule, STYLE.rowLine)
  r.rail = r:CreateTexture(nil, "BORDER")
  r.rail:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -2)
  r.rail:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 2)
  r.rail:SetWidth(2)
  ui.paint(r.rail, STYLE.railMat)
  attachHover(r)
  r.icon = makeBorderedIcon(r, 26)
  r.icon:SetPoint("LEFT", r, "LEFT", 8, 0)
  r.retBtn = makeCraftBtn(r, 52, 22, "Return", STYLE.btnPrimary, function()
    if r.spec and r.spec.kind == "game" and r.partner then
      L.putGoldInTrade(nil, r.partner)
    elseif r.item and r.partner then
      L.putInTrade(r.item, nil, r.partner)
    end
  end, "Return", "Place remaining items or gold into the active Trade window.")
  if r.retBtn then
    r.retBtn:SetPoint("RIGHT", r, "RIGHT", -6, 0)
  end
  r.oweBadge = makeBadge(r, 48, 18)
  if r.oweBadge and r.retBtn then
    r.oweBadge:SetPoint("RIGHT", r.retBtn, "LEFT", -6, 0)
  end
  local textW = rowW - 166
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.name:SetPoint("TOPLEFT", r, "TOPLEFT", 42, -6)
  r.name:SetWidth(textW)
  r.name:SetJustifyH("LEFT")
  try(r.name.SetWordWrap, r.name, false)
  r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.sub:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 42, 6)
  r.sub:SetWidth(textW)
  r.sub:SetJustifyH("LEFT")
  r.sub:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  try(r.sub.SetWordWrap, r.sub, false)
  r:SetScript("OnClick", function()
    if r.spec and r.spec.kind == "game" and r.spec.canPay and r.partner then
      L.putGoldInTrade(nil, r.partner)
    elseif r.item and r.partner and L.remaining(r.item) > 0 then
      L.putInTrade(r.item, nil, r.partner)
    end
  end)
  r:SetScript("OnEnter", function(self)
    if self.setHovered then self.setHovered(true) end
    local tt = GameTooltip
    if not (tt and self.spec) then return end
    try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
    if self.item and self.item.id and tt.SetItemByID then
      try(tt.SetItemByID, tt, self.item.id)
    else
      try(tt.SetText, tt, self.spec.title or "")
    end
    if self.spec.tip then
      local cr, cg, cb = x.gameColor("HIGHLIGHT")
      try(tt.AddLine, tt, self.spec.tip, cr, cg, cb, true)
    end
    try(tt.Show, tt)
  end)
  r:SetScript("OnLeave", function(self)
    if self.setHovered then self.setHovered(false) end
    x.hideTooltip()
  end)
  r:Hide()
  return r
end

function L.makeDrawer()
  if L.drawer then return L.drawer end
  local f = x.newFrame("Frame", "FantasyForceTradeDrawer", UIParent)
  if not f then return nil end
  f:SetSize(L.DRAWER_W, L.DRAWER_H)
  f:Hide()
  f:SetFrameStrata("HIGH")
  try(f.SetFrameLevel, f, 28)
  try(f.SetClampedToScreen, f, true)
  try(f.EnableMouse, f, true)
  if ui and ui.addDropShadow then ui.addDropShadow(f, { pad = 22, oy = -4, alpha = 0.60 }) end

  local d = { frame = f, offset = 0, rows = {}, items = {} }
  L.drawer = d

  local bgTex = f:CreateTexture(nil, "BACKGROUND", nil, -7)
  bgTex:SetAllPoints(f)
  bgTex:SetTexture(L.DRAWER_BG_TEX)
  d.bgTex = bgTex

  local crestWrap = x.newFrame("Frame", nil, f)
  crestWrap:SetSize(44, 44)
  crestWrap:SetPoint("TOPLEFT", f, "TOPLEFT", -6, 6)
  try(crestWrap.SetFrameLevel, crestWrap, safeNum(try(f.GetFrameLevel, f), 28) + 8)
  crestWrap:EnableMouse(false)
  local crestTex = crestWrap:CreateTexture(nil, "OVERLAY")
  crestTex:SetAllPoints(crestWrap)
  crestTex:SetTexture(L.CREST_TEX)
  d.crestWrap, d.crestTex = crestWrap, crestTex

  local titleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  titleText:SetPoint("TOPLEFT", f, "TOPLEFT", 44, -29)
  titleText:SetText("Trade Ledger")
  titleText:SetTextColor(1.00, 0.89, 0.42)
  d.titleText = titleText

  d.closeBtn = makeCloseBtn(f, 18, function() L.hideDrawer() end, "Hide the Live Trade Drawer for this trade.")
  if d.closeBtn then d.closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -26, -27) end




  d.headerPill = makeBadge(f, 76, 18)
  if d.headerPill then
    d.headerPill:SetPoint("TOPRIGHT", f, "TOPRIGHT", -26, -50)
  end





  d.partner = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  d.partner:SetPoint("TOPLEFT", f, "TOPLEFT", 30, -52)
  d.partner:SetWidth(L.DRAWER_W - 144)
  d.partner:SetJustifyH("LEFT")
  try(d.partner.SetWordWrap, d.partner, false)

  d.summary = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  d.summary:SetPoint("TOPLEFT", f, "TOPLEFT", 30, -72)
  d.summary:SetWidth(L.DRAWER_W - 60)
  d.summary:SetJustifyH("LEFT")
  d.summary:SetTextColor(STYLE.ivory[1], STYLE.ivory[2], STYLE.ivory[3])
  try(d.summary.SetWordWrap, d.summary, false)

  local page = x.newFrame("Frame", nil, f)
  page:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -110)
  page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -22, 22)
  try(page.SetFrameLevel, page, safeNum(try(f.GetFrameLevel, f), 28) + 4)
  d.page = page

  local pageW, pageH = L.DRAWER_W - 44, L.DRAWER_H - 132
  local listH = pageH - 54
  d.listW, d.listH = pageW, listH

  local list = x.newFrame("Frame", nil, page)
  list:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
  list:SetSize(pageW, listH)
  paintTray(list, STYLE.trayFill, STYLE.trayEdge)
  try(list.EnableMouseWheel, list, true)
  list:SetScript("OnMouseWheel", function(_, delta)
    local maxOff = math.max(0, #d.items - L.DRAWER_ROWS)
    d.offset = math.max(0, math.min(maxOff, d.offset - delta))
    L.drawDrawer()
  end)
  d.list = list

  d.scroll = ui.scrollBar(page, function(o)
    if o ~= d.offset then
      d.offset = o
      L.drawDrawer()
    end
  end)
  if d.scroll then
    d.scroll:SetPoint("TOPRIGHT", list, "TOPRIGHT", -3, -4)
    d.scroll:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -3, 4)
    d.scroll:Hide()
  end

  d.empty = list:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  d.empty:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  d.empty:SetPoint("TOPLEFT", list, "TOPLEFT", 12, -16)
  d.empty:SetWidth(pageW - 24)
  d.empty:SetJustifyH("LEFT")
  d.empty:Hide()

  for i = 1, L.DRAWER_ROWS do
    d.rows[i] = makeDrawerRow(d, i)
  end

  local footRule = page:CreateTexture(nil, "BORDER")
  footRule:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 1, 50)
  footRule:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -1, 50)
  footRule:SetHeight(1)
  ui.paint(footRule, STYLE.bannerRule)

  d.status = page:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  d.status:SetTextColor(STYLE.footerText[1], STYLE.footerText[2], STYLE.footerText[3])
  d.status:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 4, 31)
  d.status:SetWidth(pageW - 8)
  d.status:SetJustifyH("LEFT")
  try(d.status.SetWordWrap, d.status, false)

  d.returnAllBtn = makeCraftBtn(page, 92, 22, "Return all", STYLE.btnPrimary, function()
    L.returnAll(d.partnerName or L.currentTradePartner())
  end, "Return all", "Place all remaining held items into open trade slots.")
  if d.returnAllBtn then
    d.returnAllBtn:ClearAllPoints()
    d.returnAllBtn:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 2, 4)
  end

  d.payBtn = makeCraftBtn(page, 96, 22, "Pay", STYLE.btnPrimary, function()
    L.putGoldInTrade(nil, d.partnerName or L.currentTradePartner())
  end, "Pay game tab", "Place the gold you owe into the active Trade window.")
  if d.payBtn then
    d.payBtn:ClearAllPoints()
    d.payBtn:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 2, 4)
    d.payBtn:Hide()
  end

  d.doneBtn = makeCraftBtn(page, 60, 22, "Done", STYLE.btnPrimary, function()
    local p = d.partnerName or L.currentTradePartner()
    if p ~= "" and L.markDone(p, "Done") then
      sayStatus("Marked " .. p .. " as settled.")
    end
  end, "Mark this customer's craft/enchant as done and move to History.")
  if d.doneBtn then
    d.doneBtn:ClearAllPoints()
    d.doneBtn:SetPoint("LEFT", d.returnAllBtn, "RIGHT", 6, 0)
  end

  d.allBtn = makeCraftBtn(page, 70, 22, "Ledger", STYLE.btnBronze, function()
    L.open()
  end, "Ledger", "Open the full Trade Ledger window (/ff ledger).")
  d.ledgerBtn = d.allBtn
  if d.allBtn then
    d.allBtn:ClearAllPoints()
    d.allBtn:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -2, 4)
  end

  return d
end

function L.drawDrawer()
  local d = L.drawer
  if not (d and d.frame:IsShown()) then return end
  local partner = L.currentTradePartner()
  if partner == "" then partner = d.partnerName or "" end
  d.partnerName = partner
  local rec = partner ~= "" and L.findOpen(partner) or nil
  local cls = (rec and rec.class) or (L.active and L.active.class) or nil
  local nameColor = cls and ui.legibleCode(x.classHex(cls), STYLE.bannerGround) or "|cffffffff"
  d.partner:SetText(partner ~= "" and (nameColor .. partner .. "|r") or "Active Trade")

  local specs = {}
  local heldCount, heldKinds = 0, 0
  local gameBal = 0
  if rec then
    local held, done = L.sortedItems(rec)
    heldCount, heldKinds = L.heldStats(rec)
    gameBal = L.gameBalance(rec)
    local games = type(rec.games) == "table" and rec.games or {}
    local netGold = safeNum(rec.moneyIn, 0) - safeNum(rec.moneyOut, 0)
    local pillW = 0
    if heldCount > 0 and gameBal < 0 then
      pillW = setBadge(d.headerPill, heldCount .. "m + " .. coinPlain(-gameBal), STYLE.pillOwe, 72, 124)
    elseif heldCount > 0 then
      pillW = setBadge(d.headerPill, "Owe " .. heldCount .. (heldCount == 1 and " mat" or " mats"), STYLE.pillOwe, 66, 114)
    elseif gameBal < 0 then
      pillW = setBadge(d.headerPill, "Owe " .. coinPlain(-gameBal), STYLE.pillOwe, 66, 114)
    elseif gameBal > 0 then
      pillW = setBadge(d.headerPill, "Owed " .. coinPlain(gameBal), STYLE.pillDone, 66, 114)
    else
      pillW = setBadge(d.headerPill, "0 owed", STYLE.pillDone, 56, 90)
    end
    d.headerPill:Show()
    d.partner:SetWidth(math.max(80, L.DRAWER_W - 64 - pillW))

    local parts = {}
    if gameBal < 0 then
      parts[#parts + 1] = "Game tab " .. formatMoneyColored(gameBal, true)
    elseif gameBal > 0 then
      parts[#parts + 1] = "Game tab " .. formatMoneyColored(gameBal, true)
    elseif netGold ~= 0 then
      parts[#parts + 1] = "Net " .. formatMoneyColored(netGold, true)
    end
    if heldKinds > 0 then
      parts[#parts + 1] = heldKinds .. (heldKinds == 1 and " item type" or " item types")
    elseif #games > 0 then
      local gs = gameCountSummary(rec)
      if gs ~= "" then parts[#parts + 1] = gs end
    elseif #(rec.enchants or {}) > 0 then
      parts[#parts + 1] = #rec.enchants .. (#rec.enchants == 1 and " enchant" or " enchants")
    else
      parts[#parts + 1] = "All mats returned"
    end
    d.summary:SetText(table.concat(parts, " - "))

    if gameBal ~= 0 or #games > 0 then
      local gs = gameCountSummary(rec)
      local inTradeGold = floor(safeNum(try(GetPlayerTradeMoney), 0))
      local subBits = {}
      if gameBal < 0 and inTradeGold > 0 then
        subBits[#subBits + 1] = GREEN_HEX .. coinPlain(inTradeGold) .. " in trade|r"
      elseif gameBal < 0 then
        local have = floor(safeNum(try(GetMoney), 0))
        if have < (-gameBal) then
          subBits[#subBits + 1] = SHORT_HEX .. "short " .. coinPlain((-gameBal) - have) .. "|r"
        end
      end
      if gs ~= "" then subBits[#subBits + 1] = gs end
      local gTitle = gameBal < 0 and ("Game Tab: You owe " .. formatMoneyColored(-gameBal))
        or (gameBal > 0 and ("Game Tab: Owes you " .. formatMoneyColored(gameBal)) or "Game Tab: Even")
      local gBadge = gameBal < 0 and ("-" .. coinPlain(-gameBal))
        or (gameBal > 0 and ("+" .. coinPlain(gameBal)) or "Even")
      specs[#specs + 1] = {
        kind = "game",
        gameBal = gameBal,
        canPay = gameBal < 0,
        title = gTitle,
        sub = #subBits > 0 and table.concat(subBits, " - ") or "Tavern game tally",
        badge = gBadge,
        badgeStyle = gameBal < 0 and STYLE.pillOwe or STYLE.pillDone,
        icon = L.COIN_ICON,
        quality = 2,
        tip = gameBal < 0 and ("Click: place " .. coinPlain(-gameBal) .. " in trade.") or "Running Deathroll and Liar's Dice tally.",
      }
    end

    for _, it in ipairs(held) do
      local rem = L.remaining(it)
      local inTrade = L.inPlayerTradeCount(it)
      local inBags = countInBags(it)
      local subBits = {}
      if safeNum(it.returned, 0) > 0 then
        subBits[#subBits + 1] = safeNum(it.returned, 0) .. "/" .. safeNum(it.received, 0) .. " back"
      end
      if inTrade > 0 then
        subBits[#subBits + 1] = GREEN_HEX .. inTrade .. " in trade|r"
      elseif inBags < rem then
        subBits[#subBits + 1] = SHORT_HEX .. "short " .. (rem - inBags) .. "|r"
      else
        subBits[#subBits + 1] = "in bags: " .. inBags
      end
      specs[#specs + 1] = {
        kind = "held",
        item = it,
        rem = rem,
        title = safeStr(it.name),
        sub = table.concat(subBits, " · "),
        badge = "Owe " .. rem,
        badgeStyle = STYLE.pillOwe,
        icon = it.icon or (it.id and x.itemIcon(it.id)) or x.QUESTION_ICON,
        quality = it.quality,
        tip = "Click: place " .. rem .. " in trade (in bags: " .. inBags .. ")",
      }
    end
    for _, en in ipairs(rec.enchants or {}) do
      local dir = en.side == "player" and "Received" or "Enchanted"
      specs[#specs + 1] = {
        kind = "enchant",
        title = safeStr(en.item) .. " -> " .. ENCH_HEX .. safeStr(en.enchant) .. "|r",
        sub = dir .. "  ·  " .. shortAgo(en.at),
        badge = "Enchant",
        badgeStyle = STYLE.pillEnch,
        icon = L.ICON,
        quality = 2,
        tip = "Recorded from the Will not be traded slot.",
      }
    end
    for _, it in ipairs(done) do
      specs[#specs + 1] = {
        kind = "done",
        item = it,
        title = safeStr(it.name),
        sub = "Returned  ·  " .. safeNum(it.returned, 0) .. " back",
        badge = "Done",
        badgeStyle = STYLE.pillDone,
        icon = it.icon or (it.id and x.itemIcon(it.id)) or x.QUESTION_ICON,
        quality = it.quality,
        tip = "Already returned.",
      }
    end
  else
    local pillW = setBadge(d.headerPill, "Fresh", STYLE.pillMuted, 48, 80)
    d.headerPill:Show()
    d.partner:SetWidth(math.max(80, L.DRAWER_W - 64 - pillW))
    d.summary:SetText("No open balance yet")
  end

  d.items = specs
  local maxOff = math.max(0, #specs - L.DRAWER_ROWS)
  d.offset = math.max(0, math.min(d.offset, maxOff))

  if #specs == 0 then
    d.empty:SetText(partner ~= ""
      and ("Items & gold traded with " .. partner .. " will be tracked here.")
      or "Items & gold from completed trades will be tracked here.")
    d.empty:Show()
  else
    d.empty:Hide()
  end

  if d.scroll then
    if maxOff > 0 then
      d.scroll:SetMinMaxValues(0, maxOff)
      d.scroll:SetValue(d.offset)
      d.scroll:Show()
    else
      d.scroll:Hide()
    end
  end

  local rowW = maxOff > 0 and (d.listW - 18) or (d.listW - 4)
  for i = 1, L.DRAWER_ROWS do
    local r = d.rows[i]
    local sp = specs[d.offset + i]
    if sp then
      r:SetWidth(rowW)
      r.spec, r.item, r.partner = sp, sp.item, partner
      ui.paint(r.bg, ((d.offset + i) % 2 == 1) and STYLE.rowOdd or STYLE.rowEven)
      setIconInfo(r.icon, sp.icon, (sp.kind == "held" or sp.kind == "gameSummary") and sp.quality or 1)
      local badgeW = setBadge(r.oweBadge, sp.badge, sp.badgeStyle, 50, 66)
      r.oweBadge:ClearAllPoints()
      if sp.kind == "held" or (sp.kind == "game" and sp.canPay) then
        ui.paint(r.rail, sp.kind == "game" and STYLE.railGame or STYLE.railMat)
        if sp.kind == "held" then
          local cr, cg, cb = qualityRGB(sp.quality, sp.item and sp.item.id, STYLE.drawerGround)
          r.name:SetTextColor(cr, cg, cb)
        else
          r.name:SetTextColor(STYLE.brightIvory[1], STYLE.brightIvory[2], STYLE.brightIvory[3])
        end
        try(r.icon.tex.SetDesaturated, r.icon.tex, false)
        if r.retBtn then
          r.retBtn.labelText:SetText(sp.kind == "game" and "Pay" or "Return")
          r.retBtn:Show()
          r.oweBadge:SetPoint("RIGHT", r.retBtn, "LEFT", -6, 0)
        else
          r.oweBadge:SetPoint("RIGHT", r, "RIGHT", -6, 0)
        end
        r.oweBadge:Show()
        local tw = math.max(60, rowW - 42 - 66 - badgeW - 12)
        r.name:SetWidth(tw)
        r.sub:SetWidth(tw)
      else
        ui.paint(r.rail, sp.kind == "game" and STYLE.railGame or (sp.kind == "enchant" and STYLE.railEnch or STYLE.railDone))
        r.name:SetTextColor(STYLE.ivory[1], STYLE.ivory[2], STYLE.ivory[3])
        try(r.icon.tex.SetDesaturated, r.icon.tex, sp.kind == "done")
        if r.retBtn then r.retBtn:Hide() end
        r.oweBadge:SetPoint("RIGHT", r, "RIGHT", -6, 0)
        r.oweBadge:Show()
        local tw = math.max(60, rowW - 42 - badgeW - 16)
        r.name:SetWidth(tw)
        r.sub:SetWidth(tw)
      end
      r.name:SetText(sp.title)
      r.sub:SetText(sp.sub)
      r:Show()
    else
      r.spec, r.item, r.partner = nil, nil, nil
      if r.setHovered then r.setHovered(false) end
      r:Hide()
    end
  end

  if d.payBtn then
    if gameBal < 0 and heldCount > 0 then
      d.returnAllBtn:SetWidth(78)
      d.returnAllBtn:ClearAllPoints()
      d.returnAllBtn:SetPoint("BOTTOMLEFT", d.page, "BOTTOMLEFT", 2, 4)
      d.returnAllBtn:Show()
      d.payBtn.labelText:SetText("Pay " .. coinPlain(-gameBal))
      d.payBtn:SetWidth(80)
      d.payBtn:ClearAllPoints()
      d.payBtn:SetPoint("LEFT", d.returnAllBtn, "RIGHT", 4, 0)
      d.payBtn:Show()
      d.doneBtn:SetWidth(54)
      d.doneBtn:ClearAllPoints()
      d.doneBtn:SetPoint("LEFT", d.payBtn, "RIGHT", 4, 0)
      setButtonEnabled(d.payBtn, true)
    elseif gameBal < 0 then
      d.returnAllBtn:Hide()
      d.payBtn.labelText:SetText("Pay " .. coinPlain(-gameBal))
      d.payBtn:SetWidth(104)
      d.payBtn:ClearAllPoints()
      d.payBtn:SetPoint("BOTTOMLEFT", d.page, "BOTTOMLEFT", 2, 4)
      d.payBtn:Show()
      d.doneBtn:SetWidth(60)
      d.doneBtn:ClearAllPoints()
      d.doneBtn:SetPoint("LEFT", d.payBtn, "RIGHT", 6, 0)
      setButtonEnabled(d.payBtn, true)
    else
      d.payBtn:Hide()
      d.returnAllBtn:SetWidth(92)
      d.returnAllBtn:ClearAllPoints()
      d.returnAllBtn:SetPoint("BOTTOMLEFT", d.page, "BOTTOMLEFT", 2, 4)
      d.returnAllBtn:Show()
      d.doneBtn:SetWidth(60)
      d.doneBtn:ClearAllPoints()
      d.doneBtn:SetPoint("LEFT", d.returnAllBtn, "RIGHT", 6, 0)
    end
  end
  setButtonEnabled(d.returnAllBtn, heldCount > 0)
  setButtonEnabled(d.doneBtn, rec ~= nil)

  if L.lastStatus and nowTime() - safeNum(L.lastStatusAt, 0) < L.SAY_FOR then
    d.status:SetText(L.lastStatus)
  elseif gameBal < 0 and heldCount == 0 then
    local inTradeGold = floor(safeNum(try(GetPlayerTradeMoney), 0))
    if inTradeGold >= (-gameBal) then
      d.status:SetText(coinPlain(-gameBal) .. " in trade - click Trade to settle.")
    else
      d.status:SetText("Click Pay to place " .. coinPlain(-gameBal) .. " in trade.")
    end
  elseif heldCount > 0 then
    d.status:SetText("Click a row or Return all to place.")
  elseif rec then
    d.status:SetText("Click Done when settled.")
  else
    d.status:SetText("Only completed trades are saved.")
  end
end

function L.showDrawer()
  local d = L.makeDrawer()
  if not d then return false end
  d.offset = 0
  placeDrawer(d.frame)
  d.frame:Show()
  L.drawDrawer()
  return true
end

function L.hideDrawer()
  if L.drawer and L.drawer.frame then
    L.drawer.frame:Hide()
  end
end

-- ---------------------------------------------------- Full /ff ledger Window --
L.WIN_W, L.WIN_H = 606, 490
L.LIST_ROWS, L.LIST_ROW_H, L.LIST_ROW_GAP = 7, 46, 3
L.DETAIL_POOL = 14
local DETAIL_GAP = 5

local function recordMatchesSearch(rec, q)
  if q == "" then return true end
  if safeStr(rec.partner):lower():find(q, 1, true) then return true end
  for _, it in pairs(rec.items or {}) do
    if safeStr(it.name):lower():find(q, 1, true) then return true end
  end
  for _, en in ipairs(rec.enchants or {}) do
    if safeStr(en.item):lower():find(q, 1, true) or safeStr(en.enchant):lower():find(q, 1, true) then
      return true
    end
  end
  for _, g in ipairs(rec.games or {}) do
    if type(g) == "table" and (safeStr(g.note):lower():find(q, 1, true) or safeStr(g.game):lower():find(q, 1, true)) then
      return true
    end
  end
  return false
end

local function makeCustomerRow(w, i)
  local rowW = w.leftW - 8
  local r = x.newFrame("Button", nil, w.leftList)
  if not r then return nil end
  r:SetSize(rowW, L.LIST_ROW_H)
  r:SetPoint("TOPLEFT", w.leftList, "TOPLEFT", 4, -4 - (i - 1) * (L.LIST_ROW_H + L.LIST_ROW_GAP))
  r.bg = r:CreateTexture(nil, "BACKGROUND", nil, -7)
  r.bg:SetAllPoints()
  ui.paint(r.bg, i % 2 == 1 and STYLE.rowOdd or STYLE.rowEven)
  r.rule = r:CreateTexture(nil, "BACKGROUND", nil, -5)
  r.rule:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
  r.rule:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 0)
  r.rule:SetHeight(1)
  ui.paint(r.rule, STYLE.rowLine)
  r.pickFill = r:CreateTexture(nil, "BACKGROUND", nil, -6)
  r.pickFill:SetAllPoints()
  ui.paint(r.pickFill, STYLE.pickFill)
  r.pickFill:Hide()
  r.pickBar = r:CreateTexture(nil, "BORDER")
  r.pickBar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
  r.pickBar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
  r.pickBar:SetWidth(3)
  ui.paint(r.pickBar, STYLE.crimsonBar)
  r.pickBar:Hide()
  r.pickTop = r:CreateTexture(nil, "BORDER")
  r.pickTop:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
  r.pickTop:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, 0)
  r.pickTop:SetHeight(1)
  ui.paint(r.pickTop, STYLE.pickLine)
  r.pickTop:Hide()
  r.pickBot = r:CreateTexture(nil, "BORDER")
  r.pickBot:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
  r.pickBot:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 0)
  r.pickBot:SetHeight(1)
  ui.paint(r.pickBot, STYLE.pickLine)
  r.pickBot:Hide()
  attachHover(r)

  r.pill = makeBadge(r, 64, 17)
  if r.pill then
    r.pill:SetPoint("TOPRIGHT", r, "TOPRIGHT", -6, -6)
  end

  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.name:SetPoint("TOPLEFT", r, "TOPLEFT", 10, -8)
  r.name:SetWidth(rowW - 84)
  r.name:SetJustifyH("LEFT")
  try(r.name.SetWordWrap, r.name, false)

  r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.sub:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 10, 7)
  r.sub:SetWidth(rowW - 18)
  r.sub:SetJustifyH("LEFT")
  r.sub:SetTextColor(STYLE.ivory[1], STYLE.ivory[2], STYLE.ivory[3])
  try(r.sub.SetWordWrap, r.sub, false)

  r:SetScript("OnClick", function()
    if r.rec then
      w.pickId = r.rec.id
      w.detailOffset = 0
      L.drawWindow()
    end
  end)
  r:SetScript("OnEnter", function(self)
    if self.setHovered then self.setHovered(true) end
  end)
  r:SetScript("OnLeave", function(self)
    if self.setHovered then self.setHovered(false) end
  end)
  r:Hide()
  return r
end

local function makeDetailRow(w, i)
  local rowW = w.rightW - 12
  local r = x.newFrame("Button", nil, w.detailList)
  if not r then return nil end
  r:SetSize(rowW, 34)
  r:SetPoint("TOPLEFT", w.detailList, "TOPLEFT", 6, -2 - (i - 1) * 34)

  -- Section header visuals
  r.band = r:CreateTexture(nil, "BACKGROUND", nil, -5)
  r.band:SetAllPoints()
  ui.paint(r.band, STYLE.secHead)
  r.band:Hide()
  r.headBar = r:CreateTexture(nil, "BORDER")
  r.headBar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
  r.headBar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
  r.headBar:SetWidth(2)
  ui.paint(r.headBar, STYLE.goldBar)
  r.headBar:Hide()
  r.headRule = r:CreateTexture(nil, "BORDER")
  r.headRule:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
  r.headRule:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 0)
  r.headRule:SetHeight(1)
  ui.paint(r.headRule, STYLE.secRule)
  r.headRule:Hide()

  -- Content row visuals (alternating tint + hairline + left section guide rail + hover accent)
  r.rowBg = r:CreateTexture(nil, "BACKGROUND", nil, -6)
  r.rowBg:SetAllPoints()
  ui.paint(r.rowBg, STYLE.detOdd)
  r.rowBg:Hide()
  r.rowRule = r:CreateTexture(nil, "BACKGROUND", nil, -4)
  r.rowRule:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 4, 0)
  r.rowRule:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -4, 0)
  r.rowRule:SetHeight(1)
  ui.paint(r.rowRule, STYLE.rowLine)
  r.rowRule:Hide()
  r.rail = r:CreateTexture(nil, "BORDER")
  r.rail:SetPoint("TOPLEFT", r, "TOPLEFT", 2, 0)
  r.rail:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 2, 0)
  r.rail:SetWidth(2)
  ui.paint(r.rail, STYLE.railMat)
  r.rail:Hide()
  attachHover(r)

  r.icon = makeBorderedIcon(r, 24)
  r.icon:SetPoint("LEFT", r, "LEFT", 10, 0)

  r.retBtn = makeCraftBtn(r, 52, 22, "Return", STYLE.btnPrimary, function()
    if r.spec and r.spec.kind == "gameSummary" and r.partner then
      L.putGoldInTrade(nil, r.partner)
    elseif r.item and r.partner then
      L.putInTrade(r.item, nil, r.partner)
    end
  end, function()
    if r.partner then
      if L.isTradeOpen() and L.currentTradePartner():lower() == r.partner:lower() then
        return "Place remaining count into your active trade with " .. r.partner .. "."
      end
      return "Open trade with " .. r.partner .. " to return items."
    end
  end)
  if r.retBtn then
    r.retBtn:SetHeight(22)
    r.retBtn:ClearAllPoints()
    r.retBtn:SetPoint("RIGHT", r, "RIGHT", -6, 0)
  end

  r.oweBadge = makeBadge(r, 48, 18)
  if r.oweBadge and r.retBtn then
    r.oweBadge:SetPoint("RIGHT", r.retBtn, "LEFT", -6, 0)
  end

  r.head = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  r.head:SetPoint("LEFT", r, "LEFT", 10, 0)
  r.head:SetWidth(rowW - 88)
  r.head:SetJustifyH("LEFT")
  r.head:SetTextColor(STYLE.secTitle[1], STYLE.secTitle[2], STYLE.secTitle[3])
  try(r.head.SetWordWrap, r.head, false)

  r.headRight = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.headRight:SetPoint("RIGHT", r, "RIGHT", -8, 0)
  r.headRight:SetJustifyH("RIGHT")
  r.headRight:SetTextColor(STYLE.secCount[1], STYLE.secCount[2], STYLE.secCount[3])
  try(r.headRight.SetWordWrap, r.headRight, false)

  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.name:SetPoint("TOPLEFT", r, "TOPLEFT", 42, -5)
  r.name:SetWidth(rowW - 170)
  r.name:SetJustifyH("LEFT")
  try(r.name.SetWordWrap, r.name, false)

  r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.sub:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 42, 5)
  r.sub:SetWidth(rowW - 170)
  r.sub:SetJustifyH("LEFT")
  r.sub:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  try(r.sub.SetWordWrap, r.sub, false)

  r.logTime = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.logTime:SetPoint("LEFT", r, "LEFT", 10, 0)
  r.logTime:SetWidth(58)
  r.logTime:SetJustifyH("LEFT")
  r.logTime:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  try(r.logTime.SetWordWrap, r.logTime, false)

  r.plain = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.plain:SetPoint("LEFT", r, "LEFT", 72, 0)
  r.plain:SetWidth(rowW - 78)
  r.plain:SetJustifyH("LEFT")
  r.plain:SetTextColor(STYLE.ivory[1], STYLE.ivory[2], STYLE.ivory[3])
  try(r.plain.SetWordWrap, r.plain, false)

  r:SetScript("OnClick", function(self)
    local sp = self.spec
    if not sp then return end
    if sp.kind == "head" and sp.collapsible and w.selectedRec then
      local key = w.selectedRec.id
      local cur = w.logFold[key]
      if cur == nil then cur = (#(w.selectedRec.trades or {}) > 3) end
      w.logFold[key] = not cur
      L.drawWindow()
      return
    end
    if sp.kind == "gameSummary" and sp.canPay and self.partner then
      L.putGoldInTrade(nil, self.partner)
      return
    end
    if self.item and self.partner and L.remaining(self.item) > 0 then
      L.putInTrade(self.item, nil, self.partner)
    end
  end)
  r:SetScript("OnEnter", function(self)
    local sp = self.spec
    if not sp then return end
    if sp.kind ~= "head" or sp.collapsible then
      if self.setHovered then self.setHovered(true) end
    end
    local tt = GameTooltip
    if not tt then return end
    if sp.kind == "held" and self.item and self.item.id and tt.SetItemByID then
      try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
      try(tt.SetItemByID, tt, self.item.id)
      if sp.tip then
        local cr, cg, cb = x.gameColor("HIGHLIGHT")
        try(tt.AddLine, tt, sp.tip, cr, cg, cb, true)
      end
      try(tt.Show, tt)
    elseif sp.tipLines and #sp.tipLines > 0 then
      try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
      try(tt.SetText, tt, sp.tipTitle or "Trade", 1, 0.85, 0.42)
      for _, ln in ipairs(sp.tipLines) do
        try(tt.AddLine, tt, ln, 0.92, 0.90, 0.85, true)
      end
      try(tt.Show, tt)
    end
  end)
  r:SetScript("OnLeave", function(self)
    if self.setHovered then self.setHovered(false) end
    x.hideTooltip()
  end)
  r:Hide()
  return r
end

function L.makeWindow()
  if L.window then return L.window end
  local f = x.newFrame("Frame", "FantasyForceTradeLedger", UIParent)
  if not f then return nil end
  f:SetSize(L.WIN_W, L.WIN_H)
  f:Hide()
  try(f.SetFrameStrata, f, "MEDIUM")
  try(f.SetFrameLevel, f, 26)
  try(f.SetClampedToScreen, f, true)
  try(f.SetDontSavePosition, f, true)
  f:SetMovable(true)
  f:EnableMouse(true)
  if ui and ui.addDropShadow then ui.addDropShadow(f, { pad = 26, oy = -5, alpha = 0.66 }) end
  local savedPos = type(FantasyForceDB) == "table" and type(FantasyForceDB.windows) == "table" and FantasyForceDB.windows.TradeLedger or nil
  f:ClearAllPoints()
  if type(savedPos) == "table" and type(savedPos.point) == "string" then
    f:SetPoint(savedPos.point, UIParent, savedPos.relPoint or savedPos.point, safeNum(savedPos.x, 0), safeNum(savedPos.y, 0))
  else
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end

  local bgTex = f:CreateTexture(nil, "BACKGROUND", nil, -7)
  bgTex:SetAllPoints(f)
  bgTex:SetTexture(L.BG_TEX)

  -- Top leather rail & header drag handle (excludes close button and lower controls)
  local drag = x.newFrame("Frame", nil, f)
  drag:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  drag:SetPoint("TOPRIGHT", f, "TOPRIGHT", -56, 0)
  drag:SetHeight(54)
  drag:EnableMouse(true)
  drag:RegisterForDrag("LeftButton")
  drag:SetScript("OnDragStart", function() f:StartMoving() end)
  drag:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    if ui.saveWindow then pcall(ui.saveWindow, f, "TradeLedger") end
  end)

  -- Proud top-left circular Merchant's Guild Medallion
  local crestWrap = x.newFrame("Frame", nil, f)
  crestWrap:SetSize(56, 56)
  crestWrap:SetPoint("TOPLEFT", f, "TOPLEFT", -8, 8)
  try(crestWrap.SetFrameLevel, crestWrap, safeNum(try(f.GetFrameLevel, f), 26) + 8)
  crestWrap:EnableMouse(false)
  local crestTex = crestWrap:CreateTexture(nil, "OVERLAY")
  crestTex:SetAllPoints(crestWrap)
  crestTex:SetTexture(L.CREST_TEX)

  -- Playful hand-painted Warcraft merchant props (scroll, quill, inkpot, coins & scales) perched askew on top
  local signWrap = x.newFrame("Frame", nil, f)
  signWrap:SetSize(216, 108)
  signWrap:SetPoint("BOTTOM", f, "TOP", 0, -20)
  try(signWrap.SetFrameLevel, signWrap, safeNum(try(f.GetFrameLevel, f), 26) + 7)
  signWrap:EnableMouse(false)
  local signTex = signWrap:CreateTexture(nil, "OVERLAY")
  signTex:SetAllPoints(signWrap)
  signTex:SetTexture(L.SIGN_TEX)

  -- Hanging crimson wax seal, stitched leather coin pouch & brass padlock off the top-right clasp
  local dangleWrap = x.newFrame("Frame", nil, f)
  dangleWrap:SetSize(108, 108)
  dangleWrap:SetPoint("TOP", f, "TOPRIGHT", 6, -20)
  try(dangleWrap.SetFrameLevel, dangleWrap, safeNum(try(f.GetFrameLevel, f), 26) + 7)
  dangleWrap:EnableMouse(false)
  local dangleTex = dangleWrap:CreateTexture(nil, "OVERLAY")
  dangleTex:SetAllPoints(dangleWrap)
  dangleTex:SetTexture(L.DANGLE_TEX)

  local titleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  titleText:SetPoint("LEFT", f, "TOPLEFT", 54, -35)
  titleText:SetText("Trade Ledger")
  titleText:SetTextColor(1.00, 0.89, 0.42)

  local closeBtn = makeCloseBtn(f, 20, function() f:Hide() end, "Close the Trade Ledger.")
  if closeBtn then closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -26, -26) end

  local w = {
    frame = f,
    bgTex = bgTex,
    crestWrap = crestWrap,
    crestTex = crestTex,
    signWrap = signWrap,
    signTex = signTex,
    dangleWrap = dangleWrap,
    dangleTex = dangleTex,
    titleText = titleText,
    closeBtn = closeBtn,
    tab = "active",
    pickId = nil,
    listOffset = 0,
    detailOffset = 0,
    maxDetailOff = 0,
    logFold = {},
    listItems = {},
    detailItems = {},
    customerRows = {},
    detailRows = {},
  }
  L.window = w

  -- Header controls (search + Active/History pills + Clear settled)
  local sb = x.newFrame("EditBox", "FantasyForceTradeLedgerSearch", f, "SearchBoxTemplate")
    or x.newFrame("EditBox", "FantasyForceTradeLedgerSearchInput", f, "InputBoxTemplate")
  if sb then
    sb:SetSize(174, 20)
    sb:SetPoint("TOPLEFT", f, "TOPLEFT", 32, -52)
    sb:SetAutoFocus(false)
    local function changed()
      w.listOffset = 0
      pcall(L.drawWindow)
    end
    if sb.HookScript then sb:HookScript("OnTextChanged", changed) else sb:SetScript("OnTextChanged", changed) end
    if sb.HookScript then
      sb:HookScript("OnEscapePressed", function(self) self:ClearFocus() end)
      sb:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)
    end
    w.search = sb
  end

  w.activeTab = makePill(f, 86, 22, "Active (0)", function()
    w.tab, w.listOffset, w.detailOffset = "active", 0, 0
    L.drawWindow()
  end, "Active balances", "Players whose mats or gold you are currently holding.")
  if w.activeTab then w.activeTab:SetPoint("TOPLEFT", f, "TOPLEFT", 216, -51) end

  w.historyTab = makePill(f, 92, 22, "History (0)", function()
    w.tab, w.listOffset, w.detailOffset = "history", 0, 0
    L.drawWindow()
  end, "Settled history", "Completed or returned trade records (last 50 kept).")
  if w.historyTab then w.historyTab:SetPoint("LEFT", w.activeTab, "RIGHT", 6, 0) end

  w.clearBtn = makeCraftBtn(f, 96, 22, "Clear settled", STYLE.btnBronze, function()
    L.clearHistory()
    sayStatus("Cleared settled history.")
  end, "Remove all settled entries from History.")
  if w.clearBtn then
    w.clearBtn:SetHeight(22)
    w.clearBtn:ClearAllPoints()
    w.clearBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -26, -51)
  end

  -- Content page inside inset
  local page = x.newFrame("Frame", nil, f)
  page:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -90)
  page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -22, 20)
  try(page.SetFrameLevel, page, safeNum(try(f.GetFrameLevel, f), 26) + 4)
  w.page = page

  local pageW, pageH = L.WIN_W - 44, L.WIN_H - 110
  w.leftW = 212
  w.rightX = 232
  w.rightW = pageW - w.rightX

  -- Recessed dark-leather folio wells sit directly inside LedgerBg's painted borders & vertical spine

  -- Left customer list
  local leftList = x.newFrame("Frame", nil, page)
  leftList:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
  leftList:SetSize(w.leftW, pageH)
  paintTray(leftList, STYLE.trayFill, STYLE.trayEdge)
  try(leftList.EnableMouseWheel, leftList, true)
  leftList:SetScript("OnMouseWheel", function(_, delta)
    local maxOff = math.max(0, #w.listItems - L.LIST_ROWS)
    w.listOffset = math.max(0, math.min(maxOff, w.listOffset - delta))
    L.drawWindow()
  end)
  w.leftList = leftList

  w.leftScroll = ui.scrollBar(page, function(o)
    if o ~= w.listOffset then
      w.listOffset = o
      L.drawWindow()
    end
  end)
  if w.leftScroll then
    w.leftScroll:SetPoint("TOPRIGHT", leftList, "TOPRIGHT", -3, -4)
    w.leftScroll:SetPoint("BOTTOMRIGHT", leftList, "BOTTOMRIGHT", -3, 4)
    w.leftScroll:Hide()
  end

  w.leftEmpty = leftList:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.leftEmpty:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  w.leftEmpty:SetPoint("TOPLEFT", leftList, "TOPLEFT", 12, -16)
  w.leftEmpty:SetWidth(w.leftW - 24)
  w.leftEmpty:SetJustifyH("LEFT")
  w.leftEmpty:Hide()

  for i = 1, L.LIST_ROWS do
    w.customerRows[i] = makeCustomerRow(w, i)
  end

  -- Right detail pane
  local detail = x.newFrame("Frame", nil, page)
  detail:SetPoint("TOPLEFT", page, "TOPLEFT", w.rightX, 0)
  detail:SetSize(w.rightW, pageH)
  paintTray(detail, STYLE.trayFill, STYLE.trayEdge)
  w.detail = detail

  -- Crisp Partner Header Banner
  local band = detail:CreateTexture(nil, "BACKGROUND")
  band:SetPoint("TOPLEFT", detail, "TOPLEFT", 1, -1)
  band:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -1, -1)
  band:SetHeight(50)
  ui.paint(band, STYLE.bannerBg)
  local bandBar = detail:CreateTexture(nil, "BORDER")
  bandBar:SetPoint("TOPLEFT", band, "TOPLEFT", 0, 0)
  bandBar:SetPoint("BOTTOMLEFT", band, "BOTTOMLEFT", 0, 0)
  bandBar:SetWidth(2)
  ui.paint(bandBar, STYLE.goldBar)
  local rule = detail:CreateTexture(nil, "BORDER")
  rule:SetPoint("TOPLEFT", band, "BOTTOMLEFT", 0, 0)
  rule:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT", 0, 0)
  rule:SetHeight(1)
  ui.paint(rule, STYLE.bannerRule)

  w.doneBtn = makeCraftBtn(detail, 60, 22, "Done", STYLE.btnPrimary, function()
    if w.selectedRec and L.markDone(w.selectedRec.id, "Done") then
      sayStatus("Marked " .. w.selectedRec.partner .. " as settled.")
    end
  end, "Mark this balance as settled and move it to History.")
  if w.doneBtn then
    w.doneBtn:SetHeight(22)
    w.doneBtn:ClearAllPoints()
    w.doneBtn:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -8, -8)
  end

  w.reopenBtn = makeCraftBtn(detail, 66, 22, "Reopen", STYLE.btnBronze, function()
    if w.selectedRec and L.reopen(w.selectedRec.id) then
      w.tab = "active"
      w.pickId = w.selectedRec.id
      sayStatus("Reopened " .. w.selectedRec.partner .. ".")
    end
  end, "Move this settled record back into Active balances.")
  if w.reopenBtn then
    w.reopenBtn:SetHeight(22)
    w.reopenBtn:ClearAllPoints()
    w.reopenBtn:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -8, -8)
    w.reopenBtn:Hide()
  end

  w.detailTitle = detail:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  w.detailTitle:SetPoint("TOPLEFT", detail, "TOPLEFT", 10, -6)
  w.detailTitle:SetWidth(w.rightW - 92)
  w.detailTitle:SetJustifyH("LEFT")
  try(w.detailTitle.SetWordWrap, w.detailTitle, false)

  w.detailPillBadge = makeBadge(detail, 108, 17)
  if w.detailPillBadge then
    w.detailPillBadge:SetPoint("TOPLEFT", detail, "TOPLEFT", 10, -28)
  end
  w.detailPill = w.detailPillBadge and w.detailPillBadge.label or nil

  w.detailSub = detail:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.detailSub:SetPoint("LEFT", w.detailPillBadge, "RIGHT", 8, 0)
  w.detailSub:SetWidth(w.rightW - 140)
  w.detailSub:SetJustifyH("LEFT")
  w.detailSub:SetTextColor(STYLE.ivory[1], STYLE.ivory[2], STYLE.ivory[3])
  try(w.detailSub.SetWordWrap, w.detailSub, false)

  -- Detail scroll body
  w.detailListH = pageH - 98
  local detailList = x.newFrame("Frame", nil, detail)
  detailList:SetPoint("TOPLEFT", detail, "TOPLEFT", 0, -53)
  detailList:SetSize(w.rightW, w.detailListH)
  try(detailList.EnableMouseWheel, detailList, true)
  detailList:SetScript("OnMouseWheel", function(_, delta)
    local maxOff = w.maxDetailOff or 0
    w.detailOffset = math.max(0, math.min(maxOff, w.detailOffset - delta))
    L.drawWindow()
  end)
  w.detailList = detailList

  w.detailScroll = ui.scrollBar(detail, function(o)
    if o ~= w.detailOffset then
      w.detailOffset = o
      L.drawWindow()
    end
  end)
  if w.detailScroll then
    w.detailScroll:SetPoint("TOPRIGHT", detailList, "TOPRIGHT", -3, -2)
    w.detailScroll:SetPoint("BOTTOMRIGHT", detailList, "BOTTOMRIGHT", -3, 2)
    w.detailScroll:Hide()
  end

  w.detailEmpty = detailList:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.detailEmpty:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  w.detailEmpty:SetPoint("TOPLEFT", detailList, "TOPLEFT", 12, -16)
  w.detailEmpty:SetWidth(w.rightW - 24)
  w.detailEmpty:SetJustifyH("LEFT")
  w.detailEmpty:Hide()

  for i = 1, L.DETAIL_POOL do
    w.detailRows[i] = makeDetailRow(w, i)
  end

  -- Detail footer (fixed place)
  local footRule = detail:CreateTexture(nil, "BORDER")
  footRule:SetPoint("BOTTOMLEFT", detail, "BOTTOMLEFT", 1, 44)
  footRule:SetPoint("BOTTOMRIGHT", detail, "BOTTOMRIGHT", -1, 44)
  footRule:SetHeight(1)
  ui.paint(footRule, STYLE.bannerRule)

  w.detailStatus = detail:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  w.detailStatus:SetTextColor(STYLE.footerText[1], STYLE.footerText[2], STYLE.footerText[3])
  w.detailStatus:SetPoint("BOTTOMLEFT", detail, "BOTTOMLEFT", 10, 29)
  w.detailStatus:SetWidth(w.rightW - 20)
  w.detailStatus:SetJustifyH("LEFT")
  try(w.detailStatus.SetWordWrap, w.detailStatus, false)

  w.returnAllBtn = makeCraftBtn(detail, 94, 22, "Return all", STYLE.btnPrimary, function()
    if w.selectedRec then L.returnAll(w.selectedRec.partner) end
  end, "Place all remaining held items into your active trade with this player.")
  if w.returnAllBtn then
    w.returnAllBtn:ClearAllPoints()
    w.returnAllBtn:SetPoint("BOTTOMLEFT", detail, "BOTTOMLEFT", 10, 4)
  end

  w.payBtn = makeCraftBtn(detail, 100, 22, "Pay", STYLE.btnPrimary, function()
    if w.selectedRec then L.putGoldInTrade(nil, w.selectedRec.partner) end
  end, "Pay game tab", "Place the gold you owe into your active trade with this player.")
  if w.payBtn then
    w.payBtn:ClearAllPoints()
    w.payBtn:SetPoint("BOTTOMLEFT", detail, "BOTTOMLEFT", 10, 4)
    w.payBtn:Hide()
  end

  w.undoGameBtn = makeCraftBtn(detail, 64, 22, "Undo", STYLE.btnBronze, function()
    if w.selectedRec then L.undoLastGame(w.selectedRec.id) end
  end, "Undo last game", "Remove the most recent recorded game from this player's tally.")
  if w.undoGameBtn then
    w.undoGameBtn:ClearAllPoints()
    w.undoGameBtn:SetPoint("LEFT", w.payBtn, "RIGHT", 6, 0)
    w.undoGameBtn:Hide()
  end

  w.tradeBtn = makeCraftBtn(detail, 82, 22, "Open Trade", STYLE.btnBronze, function()
    if w.selectedRec then L.openTradeWith(w.selectedRec.partner) end
  end, "Open Trade", "Open trade with this player (must be targeted or in your group).")
  if w.tradeBtn then
    w.tradeBtn:ClearAllPoints()
    w.tradeBtn:SetPoint("BOTTOMRIGHT", detail, "BOTTOMRIGHT", -10, 4)
    w.tradeBtn:Hide()
  end

  -- ESC closes cleanly via override binding on EVERY client (bindOnly = true + callback; NEVER UISpecialFrames!)
  if ui.closeOnEscape then
    ui.closeOnEscape(f, true, function() f:Hide() end)
  end

  return w
end

-- Formats one trade into a color-tagged scannable summary (+In green / -Out coral-amber / Enchant violet-gold).
local function tradeLogEntry(tr)
  local segs, tipLines = {}, {}
  local inParts, outParts = {}, {}
  for _, e in ipairs(tr.received or {}) do
    inParts[#inParts + 1] = safeNum(e.count, 1) .. "x " .. safeStr(e.name)
  end
  if safeNum(tr.moneyIn, 0) > 0 then
    local suffix = safeNum(tr.gameCollected, 0) > 0 and " (Game tab)" or ""
    inParts[#inParts + 1] = formatMoneyColored(tr.moneyIn, true) .. suffix
  end
  if #inParts > 0 then
    local joined = table.concat(inParts, ", ")
    segs[#segs + 1] = GREEN_HEX .. "+In|r " .. joined
    tipLines[#tipLines + 1] = GREEN_HEX .. "+In:|r " .. joined
  end

  for _, e in ipairs(tr.given or {}) do
    outParts[#outParts + 1] = safeNum(e.count, 1) .. "x " .. safeStr(e.name)
  end
  if safeNum(tr.moneyOut, 0) > 0 then
    local suffix = safeNum(tr.gamePaid, 0) > 0 and " (Game tab)" or ""
    outParts[#outParts + 1] = formatMoneyColored(-safeNum(tr.moneyOut, 0), true) .. suffix
  end
  if #outParts > 0 then
    local joined = table.concat(outParts, ", ")
    segs[#segs + 1] = CORAL_HEX .. "-Out|r " .. joined
    tipLines[#tipLines + 1] = CORAL_HEX .. "-Out:|r " .. joined
  end

  if type(tr.enchantTarget) == "table" and safeStr(tr.enchantTarget.enchant) ~= "" then
    local et = safeStr(tr.enchantTarget.enchant) .. " (" .. safeStr(tr.enchantTarget.name) .. ")"
    segs[#segs + 1] = ENCH_HEX .. "Enchant|r " .. et
    tipLines[#tipLines + 1] = ENCH_HEX .. "Enchant:|r " .. et
  end
  return shortAgo(tr.at), table.concat(segs, "  ·  "), tipLines
end

local function buildDetailSpecs(rec, isHistory, logCollapsed)
  local out = {}
  local held, done = L.sortedItems(rec)
  local heldTotal = L.heldStats(rec)
  local gameBal = L.gameBalance(rec)
  local games = type(rec.games) == "table" and rec.games or {}
  local tradingThis = (not isHistory) and L.isTradeOpen()
    and L.currentTradePartner():lower() == cleanPartner(rec.partner):lower()

  if gameBal ~= 0 or #games > 0 then
    local headRight = gameBal < 0 and ("Owe " .. coinPlain(-gameBal))
      or (gameBal > 0 and ("Owed " .. coinPlain(gameBal)) or "Even")
    out[#out + 1] = {
      kind = "head",
      section = "games",
      h = 22,
      text = "Game Tab",
      countText = headRight,
    }
    local gs = gameCountSummary(rec)
    local inTradeGold = tradingThis and floor(safeNum(try(GetPlayerTradeMoney), 0)) or 0
    local subBits = {}
    if gs ~= "" then subBits[#subBits + 1] = gs end
    if gameBal < 0 and inTradeGold > 0 then
      subBits[#subBits + 1] = GREEN_HEX .. coinPlain(inTradeGold) .. " in trade|r"
    elseif gameBal < 0 and not isHistory then
      local have = floor(safeNum(try(GetMoney), 0))
      if have < (-gameBal) then
        subBits[#subBits + 1] = SHORT_HEX .. "short " .. coinPlain((-gameBal) - have) .. "|r"
      end
    end
    local gTitle = gameBal < 0 and ("You owe " .. formatMoneyColored(-gameBal))
      or (gameBal > 0 and ("Owes you " .. formatMoneyColored(gameBal)) or "Tab even")
    local gBadge = gameBal < 0 and ("-" .. coinPlain(-gameBal))
      or (gameBal > 0 and ("+" .. coinPlain(gameBal)) or "Even")
    out[#out + 1] = {
      kind = "gameSummary",
      h = 34,
      idx = 1,
      gameBal = gameBal,
      canPay = (not isHistory) and gameBal < 0,
      title = gTitle,
      sub = #subBits > 0 and table.concat(subBits, " - ") or "Tavern games",
      badge = gBadge,
      badgeStyle = gameBal < 0 and STYLE.pillOwe or STYLE.pillDone,
      icon = L.COIN_ICON,
      quality = 2,
      tip = gameBal < 0 and ("Click Pay while trading to place " .. coinPlain(-gameBal) .. ".") or "Net balance across Deathroll and Liar's Dice.",
    }
    local gIdx = 0
    for i = #games, 1, -1 do
      local g = games[i]
      if type(g) == "table" then
        gIdx = gIdx + 1
        if gIdx > 6 then break end
        local d = floor(safeNum(g.delta, 0))
        local label = safeStr(g.note)
        if label == "" then label = g.game == "liarsdice" and "Liar's Dice" or "Deathroll" end
        local tag = d > 0 and (GREEN_HEX .. "Won|r ") or (CORAL_HEX .. "Lost|r ")
        out[#out + 1] = {
          kind = "game",
          h = 24,
          idx = gIdx,
          ago = shortAgo(g.at),
          text = tag .. label .. "  " .. formatMoneyColored(d, true),
          tipTitle = label,
          tipLines = { (d > 0 and "Won " or "Lost ") .. coinPlain(d) .. " (" .. shortAgo(g.at) .. ")" },
        }
      end
    end
  end

  if #held > 0 then
    out[#out + 1] = {
      kind = "head",
      section = "mats",
      h = 22,
      text = "Mats to Return",
      countText = heldTotal .. (heldTotal == 1 and " item" or " items"),
    }
    for idx, it in ipairs(held) do
      local rem = L.remaining(it)
      local inBags = countInBags(it)
      local inTrade = tradingThis and L.inPlayerTradeCount(it) or 0
      local subBits = {}
      if safeNum(it.returned, 0) > 0 then
        subBits[#subBits + 1] = safeNum(it.returned, 0) .. "/" .. safeNum(it.received, 0) .. " back"
      end
      if inTrade > 0 then
        subBits[#subBits + 1] = GREEN_HEX .. inTrade .. " in trade|r"
      elseif not isHistory then
        if inBags < rem then
          subBits[#subBits + 1] = SHORT_HEX .. "short " .. (rem - inBags) .. "|r"
        else
          subBits[#subBits + 1] = "in bags: " .. inBags
        end
      end
      if #subBits == 0 then subBits[#subBits + 1] = rem .. " owed" end
      out[#out + 1] = {
        kind = "held",
        h = 34,
        idx = idx,
        item = it,
        title = safeStr(it.name),
        sub = table.concat(subBits, " · "),
        badge = "Owe " .. rem,
        badgeStyle = STYLE.pillOwe,
        icon = it.icon or (it.id and x.itemIcon(it.id)) or x.QUESTION_ICON,
        quality = it.quality,
        canReturn = not isHistory,
        tip = "In bags: " .. inBags .. " (owed: " .. rem .. ")",
      }
    end
  end

  local enchants = rec.enchants or {}
  if #enchants > 0 then
    out[#out + 1] = {
      kind = "head",
      section = "enchants",
      h = 22,
      text = "Enchants",
      countText = #enchants .. (#enchants == 1 and " enchant" or " enchants"),
    }
    for idx, en in ipairs(enchants) do
      local dir = en.side == "player" and "Received" or "Enchanted"
      out[#out + 1] = {
        kind = "enchant",
        h = 34,
        idx = idx,
        title = safeStr(en.item) .. " -> " .. ENCH_HEX .. safeStr(en.enchant) .. "|r",
        sub = shortAgo(en.at),
        badge = dir,
        badgeStyle = STYLE.pillEnch,
        icon = L.ICON,
        quality = 2,
      }
    end
  end

  if #done > 0 then
    out[#out + 1] = {
      kind = "head",
      section = "done",
      h = 22,
      text = "Returned",
      countText = #done .. (#done == 1 and " item" or " items"),
    }
    for idx, it in ipairs(done) do
      out[#out + 1] = {
        kind = "done",
        h = 32,
        idx = idx,
        item = it,
        title = safeStr(it.name),
        sub = safeNum(it.returned, 0) .. " returned" .. (safeNum(it.received, 0) > 0 and (" of " .. safeNum(it.received, 0)) or ""),
        badge = "Done",
        badgeStyle = STYLE.pillDone,
        icon = it.icon or (it.id and x.itemIcon(it.id)) or x.QUESTION_ICON,
        quality = it.quality,
      }
    end
  end

  local trades = rec.trades or {}
  if #trades > 0 then
    local chevron = logCollapsed and "[+]" or "[-]"
    out[#out + 1] = {
      kind = "head",
      section = "log",
      collapsible = true,
      collapsed = logCollapsed,
      h = 22,
      text = chevron .. "  Trade Log",
      countText = #trades .. (#trades == 1 and " trade" or " trades"),
    }
    if not logCollapsed then
      local idx = 0
      for i = #trades, 1, -1 do
        idx = idx + 1
        local ago, line, tipLines = tradeLogEntry(trades[i])
        out[#out + 1] = {
          kind = "log",
          h = 24,
          idx = idx,
          ago = ago,
          text = line,
          tipTitle = "Trade · " .. ago,
          tipLines = tipLines,
        }
      end
    end
  end
  return out
end

local function computeMaxDetailOffset(specs, listH)
  local n = #specs
  if n == 0 then return 0 end
  local total = 0
  for i = 1, n do
    if i > 1 and specs[i].kind == "head" then total = total + DETAIL_GAP end
    total = total + (specs[i].h or 32)
  end
  if total <= listH - 4 then return 0 end
  local acc, firstFit = 0, n
  for i = n, 1, -1 do
    local add = (specs[i].h or 32) + (i < n and specs[i + 1].kind == "head" and DETAIL_GAP or 0)
    if acc + add > listH - 4 then break end
    acc = acc + add
    firstFit = i
  end
  return math.max(0, firstFit - 1)
end

function L.drawWindow()
  local w = L.window
  if not (w and w.frame:IsShown()) then return end
  local db = L.db()
  local isHistory = w.tab == "history"

  if w.activeTab then
    w.activeTab.label:SetText("Active (" .. #db.open .. ")")
    stylePill(w.activeTab, not isHistory)
  end
  if w.historyTab then
    w.historyTab.label:SetText("History (" .. #db.history .. ")")
    stylePill(w.historyTab, isHistory)
  end
  setButtonEnabled(w.clearBtn, #db.history > 0)

  local q = w.search and safeStr(try(w.search.GetText, w.search)):lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
  local source = isHistory and db.history or db.open
  local list = {}
  for _, rec in ipairs(source) do
    if recordMatchesSearch(rec, q) then list[#list + 1] = rec end
  end
  w.listItems = list

  local picked
  for _, rec in ipairs(list) do
    if rec.id == w.pickId then picked = rec break end
  end
  if not picked then picked = list[1] end
  w.pickId = picked and picked.id or nil
  w.selectedRec = picked

  local maxListOff = math.max(0, #list - L.LIST_ROWS)
  w.listOffset = math.max(0, math.min(w.listOffset, maxListOff))

  if w.leftScroll then
    if maxListOff > 0 then
      w.leftScroll:SetMinMaxValues(0, maxListOff)
      w.leftScroll:SetValue(w.listOffset)
      w.leftScroll:Show()
    else
      w.leftScroll:Hide()
    end
  end

  if #list == 0 then
    w.leftEmpty:SetText(q ~= "" and "No matching trades."
      or (isHistory and "No settled trades yet." or "No active balances.\nCompleted trades appear here."))
    w.leftEmpty:Show()
  else
    w.leftEmpty:Hide()
  end

  local custW = maxListOff > 0 and (w.leftW - 20) or (w.leftW - 8)
  for i = 1, L.LIST_ROWS do
    local r = w.customerRows[i]
    local rec = list[w.listOffset + i]
    if rec then
      r:SetWidth(custW)
      r.rec = rec
      r.picked = (picked and rec.id == picked.id) and true or false
      ui.paint(r.bg, ((w.listOffset + i) % 2 == 1) and STYLE.rowOdd or STYLE.rowEven)
      if r.picked then
        r.pickFill:Show()
        r.pickBar:Show()
        r.pickTop:Show()
        r.pickBot:Show()
      else
        r.pickFill:Hide()
        r.pickBar:Hide()
        r.pickTop:Hide()
        r.pickBot:Hide()
      end

      local heldCount = L.heldStats(rec)
      local gameBal = L.gameBalance(rec)
      local netGold = safeNum(rec.moneyIn, 0) - safeNum(rec.moneyOut, 0)
      local pillText, pillStyle
      if isHistory then
        pillText, pillStyle = "Settled", STYLE.pillDone
      elseif heldCount > 0 then
        pillText = "Owe " .. heldCount .. (heldCount == 1 and " mat" or " mats")
        pillStyle = STYLE.pillOwe
      elseif gameBal < 0 then
        pillText, pillStyle = "Owe " .. coinPlain(-gameBal), STYLE.pillOwe
      elseif gameBal > 0 then
        pillText, pillStyle = "Owed " .. coinPlain(gameBal), STYLE.pillDone
      elseif #(rec.games or {}) > 0 then
        pillText, pillStyle = "Even", STYLE.pillDone
      elseif netGold ~= 0 then
        pillText, pillStyle = formatMoney(netGold, true), STYLE.pillOwe
      else
        pillText, pillStyle = "0 owed", STYLE.pillDone
      end
      local pillW = setBadge(r.pill, pillText, pillStyle, 48, 86)
      r.pill:Show()

      local ground = r.picked and STYLE.pickGround or STYLE.rowOdd
      local nameHex = rec.class and ui.legibleCode(x.classHex(rec.class), ground) or "|cffffffff"
      r.name:SetWidth(math.max(48, custW - pillW - 22))
      r.name:SetText(nameHex .. safeStr(rec.partner) .. "|r")

      local subCol = r.picked and STYLE.brightIvory or STYLE.ivory
      r.sub:SetTextColor(subCol[1], subCol[2], subCol[3])
      r.sub:SetWidth(math.max(60, custW - 18))
      r.sub:SetText(partnerItemPreview(rec, 3))
      r:Show()
    else
      r.rec = nil
      if r.setHovered then r.setHovered(false) end
      r:Hide()
    end
  end

  -- Right detail pane
  if not picked then
    w.detailTitle:SetText(isHistory and "Trade History" or "Trade Ledger")
    if w.detailPillBadge then w.detailPillBadge:Hide() end
    w.detailSub:ClearAllPoints()
    w.detailSub:SetPoint("TOPLEFT", w.detail, "TOPLEFT", 12, -35)
    w.detailSub:SetWidth(w.rightW - 24)
    w.detailSub:SetText("Select a player on the left to inspect items and gold.")
    w.detailItems = {}
    w.maxDetailOff = 0
    w.detailEmpty:SetText(isHistory and "Settled trades appear here after clicking Done or returning all mats."
      or "Trade with a player to start tracking their mats and gold.")
    w.detailEmpty:Show()
    if w.detailScroll then w.detailScroll:Hide() end
    for i = 1, L.DETAIL_POOL do w.detailRows[i]:Hide() end
    w.returnAllBtn:Hide()
    if w.payBtn then w.payBtn:Hide() end
    if w.undoGameBtn then w.undoGameBtn:Hide() end
    if w.tradeBtn then w.tradeBtn:Hide() end
    w.doneBtn:Hide()
    w.reopenBtn:Hide()
    w.detailStatus:SetText("")
    return
  end

  w.detailEmpty:Hide()
  local bandNameHex = picked.class and ui.legibleCode(x.classHex(picked.class), STYLE.bannerGround) or "|cffffffff"
  w.detailTitle:SetText(bandNameHex .. safeStr(picked.partner) .. "|r")

  local heldCount = L.heldStats(picked)
  local gameBal = L.gameBalance(picked)
  local gameCount = type(picked.games) == "table" and #picked.games or 0
  local bannerPillText, bannerPillStyle
  if isHistory then
    bannerPillText = safeStr(picked.statusNote) ~= "" and safeStr(picked.statusNote) or "Settled"
    bannerPillStyle = STYLE.pillDone
  elseif heldCount > 0 and gameBal < 0 then
    bannerPillText = heldCount .. "m + owe " .. coinPlain(-gameBal)
    bannerPillStyle = STYLE.pillOwe
  elseif heldCount > 0 then
    bannerPillText = heldCount .. (heldCount == 1 and " mat to return" or " mats to return")
    bannerPillStyle = STYLE.pillOwe
  elseif gameBal < 0 then
    bannerPillText = "You owe " .. coinPlain(-gameBal)
    bannerPillStyle = STYLE.pillOwe
  elseif gameBal > 0 then
    bannerPillText = "Owes you " .. coinPlain(gameBal)
    bannerPillStyle = STYLE.pillDone
  elseif gameCount > 0 then
    bannerPillText = "Tab even"
    bannerPillStyle = STYLE.pillDone
  else
    bannerPillText = "All mats returned"
    bannerPillStyle = STYLE.pillDone
  end
  local bPillW = setBadge(w.detailPillBadge, bannerPillText, bannerPillStyle, 66, 148)
  w.detailPillBadge:Show()

  local netGold = safeNum(picked.moneyIn, 0) - safeNum(picked.moneyOut, 0)
  local subBits = {}
  if netGold ~= 0 then subBits[#subBits + 1] = "Net " .. formatMoneyColored(netGold, true) end
  subBits[#subBits + 1] = isHistory and ("Settled " .. shortAgo(picked.settledAt)) or ("Updated " .. shortAgo(picked.updatedAt))
  w.detailSub:ClearAllPoints()
  w.detailSub:SetPoint("LEFT", w.detailPillBadge, "RIGHT", 8, 0)
  w.detailSub:SetWidth(math.max(60, w.rightW - bPillW - 28))
  w.detailSub:SetText(table.concat(subBits, "  ·  "))

  local logCollapsed = w.logFold[picked.id]
  if logCollapsed == nil then logCollapsed = (#(picked.trades or {}) > 3) end

  local specs = buildDetailSpecs(picked, isHistory, logCollapsed)
  w.detailItems = specs
  local maxDetailOff = computeMaxDetailOffset(specs, w.detailListH)
  w.maxDetailOff = maxDetailOff
  w.detailOffset = math.max(0, math.min(w.detailOffset, maxDetailOff))

  if w.detailScroll then
    if maxDetailOff > 0 then
      w.detailScroll:SetMinMaxValues(0, maxDetailOff)
      w.detailScroll:SetValue(w.detailOffset)
      w.detailScroll:Show()
    else
      w.detailScroll:Hide()
    end
  end

  local tradingThis = (not isHistory) and L.isTradeOpen()
    and L.currentTradePartner():lower() == cleanPartner(picked.partner):lower()

  local detRowW = maxDetailOff > 0 and (w.rightW - 24) or (w.rightW - 12)
  local y = -2
  local poolIdx = 0
  for sIdx = w.detailOffset + 1, #specs do
    if poolIdx >= L.DETAIL_POOL then break end
    local sp = specs[sIdx]
    local gap = (poolIdx > 0 and sp.kind == "head") and DETAIL_GAP or 0
    local rh = sp.h or 32
    if (-y + gap + rh) > w.detailListH then break end
    y = y - gap
    poolIdx = poolIdx + 1
    local r = w.detailRows[poolIdx]
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", w.detailList, "TOPLEFT", 6, y)
    r:SetSize(detRowW, rh)
    r.spec, r.item, r.partner = sp, sp.item, picked.partner
    if r.setHovered then r.setHovered(false) end

    if sp.kind == "head" then
      r.band:Show()
      r.headBar:Show()
      r.headRule:Show()
      r.rowBg:Hide()
      r.rowRule:Hide()
      r.rail:Hide()
      r.icon:Hide()
      r.name:Hide()
      r.sub:Hide()
      r.logTime:Hide()
      r.plain:Hide()
      r.oweBadge:Hide()
      if r.retBtn then r.retBtn:Hide() end
      r.head:SetWidth(detRowW - 92)
      r.head:SetText(sp.text)
      r.head:Show()
      r.headRight:SetText(sp.countText or "")
      r.headRight:Show()
    elseif sp.kind == "log" or sp.kind == "game" then
      r.band:Hide()
      r.headBar:Hide()
      r.headRule:Hide()
      r.head:Hide()
      r.headRight:Hide()
      r.icon:Hide()
      r.name:Hide()
      r.sub:Hide()
      r.oweBadge:Hide()
      if r.retBtn then r.retBtn:Hide() end
      ui.paint(r.rowBg, (sp.idx % 2 == 1) and STYLE.detOdd or STYLE.detEven)
      r.rowBg:Show()
      r.rowRule:Show()
      ui.paint(r.rail, sp.kind == "game" and STYLE.railGame or STYLE.railLog)
      r.rail:Show()
      r.logTime:SetText(sp.ago or "")
      r.logTime:Show()
      r.plain:SetWidth(math.max(60, detRowW - 78))
      r.plain:SetText(sp.text or "")
      r.plain:Show()
    else
      r.band:Hide()
      r.headBar:Hide()
      r.headRule:Hide()
      r.head:Hide()
      r.headRight:Hide()
      r.logTime:Hide()
      r.plain:Hide()
      ui.paint(r.rowBg, (sp.idx % 2 == 1) and STYLE.detOdd or STYLE.detEven)
      r.rowBg:Show()
      r.rowRule:Show()
      local railCol = sp.kind == "held" and STYLE.railMat
        or (sp.kind == "gameSummary" and STYLE.railGame or (sp.kind == "enchant" and STYLE.railEnch or STYLE.railDone))
      ui.paint(r.rail, railCol)
      r.rail:Show()

      setIconInfo(r.icon, sp.icon, (sp.kind == "held" or sp.kind == "gameSummary") and sp.quality or 1)
      try(r.icon.tex.SetDesaturated, r.icon.tex, sp.kind == "done")
      r.icon:Show()

      local badgeW = setBadge(r.oweBadge, sp.badge, sp.badgeStyle, 50, 74)
      r.oweBadge:ClearAllPoints()
      if sp.kind == "held" or (sp.kind == "gameSummary" and sp.canPay) then
        if sp.kind == "held" then
          local cr, cg, cb = qualityRGB(sp.quality, sp.item and sp.item.id, STYLE.detGround)
          r.name:SetTextColor(cr, cg, cb)
        else
          r.name:SetTextColor(STYLE.brightIvory[1], STYLE.brightIvory[2], STYLE.brightIvory[3])
        end
        local showBtn = (sp.canReturn or sp.canPay) and r.retBtn ~= nil
        local rightUsed = badgeW + 12
        if showBtn then
          r.retBtn.labelText:SetText(sp.kind == "gameSummary" and "Pay" or "Return")
          r.retBtn:Show()
          setButtonEnabled(r.retBtn, tradingThis)
          r.oweBadge:SetPoint("RIGHT", r.retBtn, "LEFT", -6, 0)
          rightUsed = rightUsed + 60
        else
          if r.retBtn then r.retBtn:Hide() end
          r.oweBadge:SetPoint("RIGHT", r, "RIGHT", -6, 0)
        end
        r.oweBadge:Show()
        local tw = math.max(60, detRowW - 42 - rightUsed - 8)
        r.name:SetWidth(tw)
        r.sub:SetWidth(tw)
      else
        r.name:SetTextColor(STYLE.ivory[1], STYLE.ivory[2], STYLE.ivory[3])
        if r.retBtn then r.retBtn:Hide() end
        r.oweBadge:SetPoint("RIGHT", r, "RIGHT", -6, 0)
        r.oweBadge:Show()
        local tw = math.max(60, detRowW - 42 - badgeW - 18)
        r.name:SetWidth(tw)
        r.sub:SetWidth(tw)
      end
      r.name:SetText(sp.title)
      r.sub:SetText(sp.sub)
      r.name:Show()
      r.sub:Show()
    end
    r:Show()
    y = y - rh
  end
  for i = poolIdx + 1, L.DETAIL_POOL do
    local r = w.detailRows[i]
    r.spec, r.item, r.partner = nil, nil, nil
    if r.setHovered then r.setHovered(false) end
    r:Hide()
  end

  if isHistory then
    w.returnAllBtn:Hide()
    if w.payBtn then w.payBtn:Hide() end
    if w.undoGameBtn then w.undoGameBtn:Hide() end
    if w.tradeBtn then w.tradeBtn:Hide() end
    w.doneBtn:Hide()
    w.reopenBtn:Show()
  else
    w.reopenBtn:Hide()
    w.doneBtn:Show()
    setButtonEnabled(w.doneBtn, true)
    local showPay = gameBal < 0 and w.payBtn ~= nil
    local showUndo = gameCount > 0 and w.undoGameBtn ~= nil
    local showMats = heldCount > 0
    if showMats and showPay then
      w.returnAllBtn:SetWidth(84)
      w.returnAllBtn:ClearAllPoints()
      w.returnAllBtn:SetPoint("BOTTOMLEFT", w.detail, "BOTTOMLEFT", 10, 4)
      w.returnAllBtn:Show()
      setButtonEnabled(w.returnAllBtn, tradingThis)
      w.payBtn.labelText:SetText("Pay " .. coinPlain(-gameBal))
      w.payBtn:SetWidth(94)
      w.payBtn:ClearAllPoints()
      w.payBtn:SetPoint("LEFT", w.returnAllBtn, "RIGHT", 6, 0)
      w.payBtn:Show()
      setButtonEnabled(w.payBtn, tradingThis)
      if w.undoGameBtn then w.undoGameBtn:Hide() end
    elseif showPay then
      w.returnAllBtn:Hide()
      w.payBtn.labelText:SetText("Pay " .. coinPlain(-gameBal))
      w.payBtn:SetWidth(104)
      w.payBtn:ClearAllPoints()
      w.payBtn:SetPoint("BOTTOMLEFT", w.detail, "BOTTOMLEFT", 10, 4)
      w.payBtn:Show()
      setButtonEnabled(w.payBtn, tradingThis)
      if showUndo then
        w.undoGameBtn:ClearAllPoints()
        w.undoGameBtn:SetPoint("LEFT", w.payBtn, "RIGHT", 6, 0)
        w.undoGameBtn:Show()
        setButtonEnabled(w.undoGameBtn, true)
      elseif w.undoGameBtn then
        w.undoGameBtn:Hide()
      end
    else
      if w.payBtn then w.payBtn:Hide() end
      if showMats then
        w.returnAllBtn:SetWidth(94)
        w.returnAllBtn:ClearAllPoints()
        w.returnAllBtn:SetPoint("BOTTOMLEFT", w.detail, "BOTTOMLEFT", 10, 4)
        w.returnAllBtn:Show()
        setButtonEnabled(w.returnAllBtn, tradingThis)
        if showUndo then
          w.undoGameBtn:ClearAllPoints()
          w.undoGameBtn:SetPoint("LEFT", w.returnAllBtn, "RIGHT", 6, 0)
          w.undoGameBtn:Show()
          setButtonEnabled(w.undoGameBtn, true)
        elseif w.undoGameBtn then
          w.undoGameBtn:Hide()
        end
      elseif showUndo then
        w.returnAllBtn:Hide()
        w.undoGameBtn:ClearAllPoints()
        w.undoGameBtn:SetPoint("BOTTOMLEFT", w.detail, "BOTTOMLEFT", 10, 4)
        w.undoGameBtn:Show()
        setButtonEnabled(w.undoGameBtn, true)
      else
        w.returnAllBtn:SetWidth(94)
        w.returnAllBtn:ClearAllPoints()
        w.returnAllBtn:SetPoint("BOTTOMLEFT", w.detail, "BOTTOMLEFT", 10, 4)
        w.returnAllBtn:Show()
        setButtonEnabled(w.returnAllBtn, false)
        if w.undoGameBtn then w.undoGameBtn:Hide() end
      end
    end
    if w.tradeBtn then
      w.tradeBtn.labelText:SetText(tradingThis and "Trading" or "Open Trade")
      w.tradeBtn:Show()
      setButtonEnabled(w.tradeBtn, not tradingThis)
    end
  end



  if L.lastStatus and nowTime() - safeNum(L.lastStatusAt, 0) < L.SAY_FOR then
    w.detailStatus:SetText(L.lastStatus)
  elseif isHistory then
    w.detailStatus:SetText("Click Reopen above to move this record back into Active.")
  elseif tradingThis and gameBal < 0 then
    w.detailStatus:SetText("Trading " .. safeStr(picked.partner) .. " now - click Pay to place gold.")
  elseif gameBal < 0 then
    w.detailStatus:SetText("Click Open Trade to pay " .. coinPlain(-gameBal) .. " to " .. safeStr(picked.partner) .. ".")
  elseif tradingThis and heldCount > 0 then
    w.detailStatus:SetText("Trading " .. safeStr(picked.partner) .. " now — click Return or Return all.")
  elseif heldCount > 0 then
    w.detailStatus:SetText("Open trade with " .. safeStr(picked.partner) .. " to 1-click return items.")
  else
    w.detailStatus:SetText("Click Done above when their craft or enchant is finished.")
  end
end

function L.open()
  local w = L.makeWindow()
  if not w then return false end
  w.frame:Show()
  L.drawWindow()
  return true
end

function L.openFor(partner)
  local w = L.makeWindow()
  if not w then return false end
  w.tab = "active"
  w.listOffset = 0
  w.detailOffset = 0
  if w.search and w.search.SetText then try(w.search.SetText, w.search, "") end
  local target = cleanPartner(partner)
  local rec = target ~= "" and L.findOpen(target) or nil
  if not rec then
    local sum = L.gameSummary(target)
    if sum.topPartner then rec = L.findOpen(sum.topPartner) end
  end
  if rec then w.pickId = rec.id end
  w.frame:Show()
  L.drawWindow()
  return true
end

function L.close()
  if L.window and L.window.frame then L.window.frame:Hide() end
end

function L.toggle()
  if L.window and L.window.frame and L.window.frame:IsShown() then
    L.close()
  else
    L.open()
  end
end

function L.refreshAll()
  if L.drawer and L.drawer.frame and L.drawer.frame:IsShown() then pcall(L.drawDrawer) end
  if L.window and L.window.frame and L.window.frame:IsShown() then pcall(L.drawWindow) end
  for _, fn in ipairs(L._listeners or {}) do
    pcall(fn)
  end
end

function L.command(arg)
  local a = safeStr(arg):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if a == "" then
    L.toggle()
    return nil
  elseif a == "show" or a == "open" then
    L.open()
    return nil
  elseif a == "hide" or a == "close" then
    L.close()
    return nil
  elseif a == "clear" then
    L.clearHistory()
    return "Trade Ledger history cleared."
  end
  L.open()
  return nil
end

-- ------------------------------------------------------------------ events --
local evFrame = CreateFrame and CreateFrame("Frame") or nil
if evFrame then
  for _, ev in ipairs({
    "TRADE_SHOW", "TRADE_PLAYER_ITEM_CHANGED", "TRADE_TARGET_ITEM_CHANGED",
    "TRADE_MONEY_CHANGED", "TRADE_ACCEPT_UPDATE", "TRADE_CLOSED",
    "UI_INFO_MESSAGE", "BAG_UPDATE_DELAYED",
  }) do
    pcall(evFrame.RegisterEvent, evFrame, ev)
  end
  evFrame:SetScript("OnEvent", function(_, event, arg1, arg2)
    pcall(function()
      if event == "TRADE_SHOW" then
        L.pending = nil
        L.active = nil
        local snap = L.snapshot()
        if snap.partner ~= "" and (L.findOpen(snap.partner) or L.autoOpenOnTrade()) then
          L.showDrawer()
        else
          L.hideDrawer()
        end
        L.refreshAll()
      elseif event == "TRADE_PLAYER_ITEM_CHANGED" or event == "TRADE_TARGET_ITEM_CHANGED"
        or event == "TRADE_MONEY_CHANGED" then
        if L.active then
          L.snapshot()
          L.refreshAll()
        end
      elseif event == "TRADE_ACCEPT_UPDATE" then
        if L.active then
          L.active.playerAccepted = safeNum(arg1, 0)
          L.active.targetAccepted = safeNum(arg2, 0)
          L.snapshot()
        end
      elseif event == "TRADE_CLOSED" then
        if L.active then
          local snap = L.active
          L.pending = snap
          L.active = nil
          ns.after(2, function()
            if L.pending == snap then L.pending = nil end
          end)
        end
        L.hideDrawer()
        L.refreshAll()
      elseif event == "UI_INFO_MESSAGE" then
        local m1, m2 = safeStr(arg1), safeStr(arg2)
        local msg = m2 ~= "" and m2 or m1
        local doneText = safeStr(ERR_TRADE_COMPLETE)
        if doneText == "" then doneText = "Trade complete." end
        local cancelText = safeStr(ERR_TRADE_CANCELLED)
        if cancelText == "" then cancelText = "Trade cancelled." end
        if msg == doneText or msg == "Trade complete." then
          local snap = L.active or L.pending
          L.pending = nil
          if snap and not snap.committed then
            snap.committed = true
            L.commitTrade(snap)
          end
        elseif msg == cancelText or msg == "Trade cancelled." or msg == "Trade canceled." then
          L.pending = nil
        end
      elseif event == "BAG_UPDATE_DELAYED" then
        if (L.drawer and L.drawer.frame:IsShown()) or (L.window and L.window.frame:IsShown()) then
          L.refreshAll()
        end
      end
    end)
  end)
end
