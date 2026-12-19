-- FantasyForce: the character page's side tabs, everything else the game's own character window shows. Six tabs down
-- the page's right edge, outside it, as Forever's character window has them (its LargeSideTabButtonTemplate, on frames
-- of ours), in its order: Character (the page as it was), Reputation, Skills, PvP, Currency and Statistics, each the
-- game's own picture with a tooltip; a tab shows only when the client has that part. Each page is a list in the
-- page's look on the hero's side, the picked line's details in the right-hand column (as Forever's side pane), at the
-- page's one size. The tab picked is kept per character.
-- Only the game's own calls read and change what it keeps (reputation headers, the watched faction, currencies on the
-- backpack...); nothing of the game's is written, hooked or replaced. Loaded after CharPanel.lua and CharSheet.lua.
-- Plain Lua 5.1; API calls are guarded.

local _, ns = ...
if type(ns) ~= "table" or not ns.char or not ns.ff or not ns.ffx then return end
local C, ff, x = ns.char, ns.ff, ns.ffx
local ui = ff.ui
local try, str = ns.try, ns.str
local num = x.num
local type, pcall, ipairs, pairs, tostring = type, pcall, ipairs, pairs, tostring

-- ------------------------------------------------------------------ the tabs --
-- Each: its key, its name (the tooltip and the page's title), its picture (Forever's own side-tab icons; Character's is
-- your portrait, PvP's your faction's banner) and whether this client has it.
local function api(t, k) return type(t) == "table" and type(t[k]) == "function" end
C.PVP_FACTION = 2800 -- Forever's season rank: progress on this hidden faction (its PvP tab's own)
C.TABS = {
  { key = "character", name = "Character", portrait = true },
  { key = "reputation", name = "Reputation", icon = "Interface\\Icons\\INV_SideTab_Reputation2_c60",
    has = function() return api(C_Reputation, "GetNumFactions") end },
  { key = "skills", name = "Skills", icon = "Interface\\Icons\\Ability_Racial_JackofAllTrades",
    has = function() return api(C_SkillInfo, "GetNumSkillLines") end },
  { key = "pvp", name = "PvP", icon = "Interface\\Icons\\INV_SideTab_Honor_Horde_c60",
    alliance = "Interface\\Icons\\INV_SideTab_Honor_Alliance_c60",
    has = function()
      return api(C_MajorFactions, "GetMajorFactionProgressionInfo")
        and type(try(C_MajorFactions.GetMajorFactionProgressionInfo, C.PVP_FACTION)) == "table"
    end },
  { key = "currency", name = "Currency", icon = "Interface\\Icons\\INV_SideTab_Currency_c60",
    has = function() return api(C_CurrencyInfo, "GetCurrencyListSize") end },
  { key = "statistics", name = "Statistics", icon = "Interface\\Icons\\INV_SideTab_Stats_c60",
    has = function() return type(GetStatisticsCategoryList) == "function" end },
  -- ours, last and always there (the Director, 18 Dec: "add a tab for FF addon at the bottom of the character panel"):
  -- this character's Fantasy Force settings (C.PAGES.ff)
  { key = "ff", name = "Fantasy Force", icon = C.MEDIA .. "Icon" },
}

function C.tabOf(key)
  for _, t in ipairs(C.TABS) do if t.key == key then return t end end
  return nil
end

function C.tabShown(key)
  local t = C.tabOf(key)
  return t ~= nil and (not t.has or t.has() and true or false)
end

function C.tabButton(key)
  for _, t in ipairs(C.sideTabs or {}) do if t.key == key then return t.button end end
  return nil
end

-- The tab this character is on (kept in FantasyForceDB.charPanel.tabs; Character, the first, keeps nothing).
function C.tab()
  local s = C.settings()
  if type(s.tabs) ~= "table" then s.tabs = {} end
  local k = s.tabs[x.readName()]
  if k and C.tabShown(k) then return k end
  return "character"
end

function C.setTab(key)
  if not C.tabShown(key) then key = "character" end
  local s = C.settings()
  if type(s.tabs) ~= "table" then s.tabs = {} end
  local was = C.tab()
  s.tabs[x.readName()] = key ~= "character" and key or nil
  C.applyTab()
  if was ~= key and not C.quiet then ff.panel.sound("IG_CHARACTER_INFO_TAB", 841) end
end

-- One side tab: the game's own (LargeSideTabButtonTemplate) where the client has it, else the spellbook's side tab.
function C.sideTab(f, t)
  local ok, b = pcall(CreateFrame, "Frame", nil, f, "LargeSideTabButtonTemplate")
  if ok and b and b.Icon then
    b.fillToInterior = true -- the character window's own setting for these: the icon fills the tab
    if b.SetCustomOnMouseUpHandler then
      b:SetCustomOnMouseUpHandler(function(_, button, upInside)
        if button == "LeftButton" and upInside then C.setTab(t.key) end
      end)
    else
      b:HookScript("OnMouseUp", function(_, button) if button == "LeftButton" then C.setTab(t.key) end end)
    end
  else
    b = x.newFrame("CheckButton", nil, f)
    if not b then return nil end
    b:SetSize(32, 32)
    local bg = b:CreateTexture(nil, "BORDER")
    bg:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
    bg:SetSize(64, 64)
    bg:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 11)
    b.Icon = b:CreateTexture(nil, "ARTWORK")
    b.Icon:SetSize(30, 30)
    b.Icon:SetPoint("CENTER", b, "CENTER", 0, 0)
    try(b.SetHighlightTexture, b, "Interface\\Buttons\\ButtonHilight-Square", "ADD")
    try(b.SetCheckedTexture, b, "Interface\\Buttons\\CheckButtonHilight")
    b:SetScript("OnClick", function() C.setTab(t.key) end)
  end
  b.tooltipText = t.name
  if not b:GetScript("OnEnter") then ui.tip(b, t.name) end
  C.tabPicture(b, t)
  return b
end

-- A tab's picture: your portrait for Character (as the game's), your faction's banner for PvP.
function C.tabPicture(b, t)
  if t.portrait then
    if type(SetPortraitTexture) == "function" then pcall(SetPortraitTexture, b.Icon, "player")
    else ui.classTexture(b.Icon, C.class()) end
    try(b.Icon.SetTexCoord, b.Icon, 0.03125, 0.96875, 0.03125, 0.96875)
    return
  end
  local alliance = t.alliance and try(UnitFactionGroup, "player") == "Alliance"
  b.Icon:SetTexture(alliance and t.alliance or t.icon)
  try(b.Icon.SetTexCoord, b.Icon, 0.03125, 0.96875, 0.03125, 0.96875)
end

-- The tabs down the page's right edge, from its top, as the game's: each right under the one before, the ones this
-- client doesn't have left out.
C.TAB_TOP, C.TAB_GAP = -30, 2
function C.placeSideTabs()
  local f, prev = C.frame, nil
  for _, t in ipairs(C.sideTabs or {}) do
    local b = t.button
    b:ClearAllPoints()
    if C.tabShown(t.key) then
      if prev then b:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -C.TAB_GAP)
      else b:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, C.TAB_TOP) end
      b:Show()
      prev = b
    else
      b:Hide()
    end
  end
end

-- The page for the tab picked: Character's own parts (the hero, the gear, the stats column), or another tab's page; the
-- window's title says which; its tab lit.
function C.applyTab()
  if not C.frame then return end
  local key = C.tab()
  local here = key == "character"
  if C.shownTab == key then -- the same tab drawn again (the page's refresh): only its page
    if not here and C.tabPages[key] and C.tabPages[key].draw then C.hooked(C.tabPages[key].draw) end
    return
  end
  C.shownTab = key
  for _, part in ipairs({ C.hero, C.statsView }) do
    if part then if here then part:Show() else part:Hide() end end
  end
  C.applyView()
  for k, page in pairs(C.tabPages or {}) do
    if k == key then page:Show() else page:Hide() end
  end
  for _, t in ipairs(C.sideTabs or {}) do
    local on = t.key == key
    if t.button.SetChecked then pcall(t.button.SetChecked, t.button, on) end
  end
  if not here then
    C.hideTip(true)
    if C.closeLayer then pcall(C.closeLayer) end
  end
  C.setTitle(C.tabOf(key).name)
  if not here and C.tabPages[key] and C.tabPages[key].draw then C.hooked(C.tabPages[key].draw) end
end

function C.setTitle(text)
  local f = C.frame
  if type(f.SetTitle) == "function" and pcall(f.SetTitle, f, text) then return end
  local t = (f.TitleContainer and f.TitleContainer.TitleText) or f.TitleText
  if t and t.SetText then t:SetText(text) end
end

-- ------------------------------------------------------------------ the pages --
-- Each tab's page over the page's whole face, hidden until its tab is picked.
function C.makeTabPage(key, page)
  local p = x.newFrame("Frame", nil, page)
  p:SetAllPoints(page)
  p.key = key
  p:Hide()
  C.tabPages[key] = p
  return p
end

-- ------------------------------------------------------------------- the bar --
-- One bar for every page (a reputation's standing, a skill's rank, the season's rank): the game's own skill-bar art, as
-- its Skills and Reputation frames drew it, which Forever ships (its rounded frame, UI-Character-Skills-BarBorder, in
-- three pieces so the ends stay round at any length, over its glossy fill, UI-Character-Skills-Bar, in the colour
-- given), the track it hasn't reached dimly in that colour, and its words on it in the item font on a full shadow: a
-- label at its left and a value at its right; a value alone sits in its middle, as the game's. Under the mouse or
-- picked, the frame in the game's gold (its BarBorderHighlight). The bar's box is the frame's inside; the frame's art
-- reaches C.BAR.over units past it.
--   b:set(frac, colour, value, label), b:light(on); b.frac, b.label, b.value, b.fill, b.track, b.frame (its pieces)
C.BAR = {
  frame = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-BarBorder",
  lit = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-BarBorderHighlight",
  fill = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar",
  -- measured on Forever's 256 x 32 file: the frame's inside x 7 to 250 and y 9 to 22, each end 16 wide, the art seen
  -- from y 6 to 25
  art = { w = 256, h = 32, l = 7, r = 250, t = 9, b = 22, cap = 16, top = 6, foot = 25 },
  pad = 6, -- the words' room from the frame's ends
  -- the fill art's brightest behind the words (the lightest tenth, measured on the drawn bar): a colour shows this
  -- bright there, and the words must read on it
  peak = 0.64,
}
local WHITE = "Interface\\Buttons\\WHITE8X8"

-- A bar's colour, deepened only as far as its words need to read at 4.5 to 1 on the fill's brightest (Neutral's
-- bright yellow a little deeper; the greens and reds as the game has them).
local function luminance(c)
  local function lin(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
  return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3])
end
function C.barColour(c)
  local text = luminance(C.INK.text)
  for k = 1, 0.5, -0.01 do
    local p = C.BAR.peak * k
    if (text + 0.05) / (luminance({ c[1] * p, c[2] * p, c[3] * p }) + 0.05) >= 4.5 then
      return { c[1] * k, c[2] * k, c[3] * k }
    end
  end
  return { c[1] * 0.5, c[2] * 0.5, c[3] * 0.5 }
end

-- A number in the game's grouping: 12000 -> "12,000".
function C.grouped(n)
  local s = tostring(math.floor((tonumber(n) or 0) + 0.5))
  local sign, digits = s:match("^(%-?)(%d+)$")
  if not digits then return s end
  return sign .. digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end

-- How far the frame's art reaches past a bar h units tall: left, right, top and bottom.
function C.barOver(h)
  local A = C.BAR.art
  local s = h / (A.b - A.t)
  return A.l * s, (A.w - A.r) * s, (A.t - A.top) * s, (A.foot - A.b) * s
end

function C.statusBar(parent, w, h, size)
  local A = C.BAR.art
  local s = h / (A.b - A.t)
  local b = x.newFrame("Frame", nil, parent)
  b:SetSize(w, h)
  b.well = C.tex(b, "BACKGROUND", 0, WHITE)
  b.well:SetAllPoints(b)
  b.well:SetVertexColor(0, 0, 0, 0.6)
  b.track = C.tex(b, "BACKGROUND", 1, WHITE)
  b.track:SetAllPoints(b)
  b.fill = C.tex(b, "ARTWORK", 0, C.BAR.fill)
  b.fill:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  b.fill:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
  local capW, artH = A.cap * s, A.h * s
  local left = C.tex(b, "ARTWORK", 1, C.BAR.frame)
  left:SetSize(capW, artH)
  left:SetPoint("TOPLEFT", b, "TOPLEFT", -A.l * s, A.t * s)
  try(left.SetTexCoord, left, 0, A.cap / A.w, 0, 1)
  local right = C.tex(b, "ARTWORK", 1, C.BAR.frame)
  right:SetSize(capW, artH)
  right:SetPoint("TOPRIGHT", b, "TOPRIGHT", (A.w - A.r) * s, A.t * s)
  try(right.SetTexCoord, right, 1 - A.cap / A.w, 1, 0, 1)
  local mid = C.tex(b, "ARTWORK", 1, C.BAR.frame)
  mid:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
  mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)
  try(mid.SetTexCoord, mid, A.cap / A.w, 1 - A.cap / A.w, 0, 1)
  b.frame = { left, mid, right }
  size = size or 12
  b.label = C.text(b, "item", size, C.INK.text)
  b.label:SetPoint("LEFT", b, "LEFT", C.BAR.pad, 0)
  try(b.label.SetWordWrap, b.label, false)
  b.value = C.text(b, "item", size, C.INK.text)
  try(b.value.SetWordWrap, b.value, false)
  C.itemTexts[#C.itemTexts + 1] = { b.label, size }
  C.itemTexts[#C.itemTexts + 1] = { b.value, size }
  b.frac = 0
  function b.set(self, frac, c, value, label)
    frac = math.max(0, math.min(1, tonumber(frac) or 0))
    self.frac = frac
    local fw = num(try(self.GetWidth, self), w) * frac
    self.fill:SetWidth(math.max(0.01, fw))
    try(self.fill.SetTexCoord, self.fill, 0, math.max(0.01, frac), 0, 1)
    if fw < 0.5 then self.fill:Hide() else self.fill:Show() end
    c = c or C.INK.gold
    local f = C.barColour(c)
    self.fill:SetVertexColor(f[1], f[2], f[3], 1)
    self.track:SetVertexColor(c[1], c[2], c[3], 0.16)
    self.label:SetText(label or "")
    self.value:SetText(value or "")
    self.value:ClearAllPoints()
    if label and label ~= "" then
      self.value:SetPoint("RIGHT", self, "RIGHT", -C.BAR.pad, 0)
      self.value:SetJustifyH("RIGHT")
    else
      self.value:SetPoint("CENTER", self, "CENTER", 0, 0)
      self.value:SetJustifyH("CENTER")
    end
  end
  function b.light(self, on)
    for _, t in ipairs(self.frame) do t:SetTexture(on and C.BAR.lit or C.BAR.frame) end
  end
  return b
end

-- ------------------------------------------------------------- a list page --
-- One part for the list pages: on the hero's side a list in the page's framed look (its title and what it holds at the
-- top; headers that fold, each a band with the game's own +/-, each line its name and on its right its bar (C.statusBar)
-- or its amount and icon, in one column down the page; the picked line lit; the wheel scrolls it), the picked line's
-- details in the right-hand column where the stats are on Character (its title, a line under it, the words, the
-- game's own switches). An empty list says so. Every row C.LIST.row tall, headers too.
--   spec = { title, empty (what an empty list says), hint (the details before a pick), lines = function() -> { { key,
--   name, header, collapsed, fold = function(), bar = { frac, colour, value, label }, amount, icon, quiet, red } },
--   sub = function(lines) -> the line under the title, detail = function(d, line) (fills d; d.say(title, sub, body),
--   d.check(i, label, on, enabled, onClick, tip), d.extra(key, make, down): a control of the page's own under the
--   words), button = { label, width, tip, onClick } (a button at the title's right) }
-- A row 22 units, so the Director's 22 reputation lines show whole at the page's one size; a bar 12 inside its frame
-- (its art 17.5 tall, clear of the row's edges); names and amounts in the item font at 13, a bar's words at 12.
C.LIST = { row = 22, pad = 16, top = -58, barW = 240, barH = 12, indent = 22, depth = 12, text = 13, barText = 12,
  icon = 16, gap = 10, edge = 4 }
-- The game's own reputation star sheet (Forever's ReputationFrame uses it, 32x32 in 4 quadrants):
-- top-left (0, 0.5, 0, 0.5) is the filled gold star; bottom-left (0, 0.5, 0.5, 1) is the bright hollow outline
-- star (desaturated and tinted to read cleanly on our dark panel; top-right is dark charcoal and nearly invisible).
C.FAV_STAR = "Interface\\Common\\ReputationStar"
C.FAV_STAR_FILLED = { 0, 0.5, 0, 0.5 }
C.FAV_STAR_EMPTY = { 0, 0.5, 0.5, 1 }
local floor = math.floor

local function showRowTip(p, r)
  local tt, line = GameTooltip, r.data
  if not tt or not line or line.header or not p.spec.tip then return end
  try(tt.SetOwner, tt, r, "ANCHOR_RIGHT")
  p.spec.tip(tt, line)
  try(tt.Show, tt)
end
local function hideRowTip(r)
  local tt = GameTooltip
  if tt and r and (not tt.IsOwned or try(tt.IsOwned, tt, r)) then try(tt.Hide, tt) end
end

local function pinAnchor(p, r)
  local line = r and r.data
  if not line or line.header or line.favRow or line.key == nil then return nil end
  for i, row in ipairs(p.rows or {}) do
    if row == r then
      return { key = line.key, visualOffset = (i - 1) * p.L.row - (p.clip.offset or 0) }
    end
  end
  return nil
end

local function anchoredScrollOffset(p, lines, anchor)
  local offset = p.clip.offset or 0
  if not anchor then return offset end
  for i, line in ipairs(lines) do
    if not line.header and not line.favRow and line.key == anchor.key then
      return (i - 1) * p.L.row - anchor.visualOffset
    end
  end
  return offset
end

local function shiftHover(p, lines, deltaRows)
  if deltaRows == 0 then return nil end
  local found
  for i, r in ipairs(p.rows or {}) do
    if r.hovered or r.starHovered then
      local tip = GameTooltip and try(GameTooltip.IsOwned, GameTooltip, r) and true or false
      if not found then
        found = { idx = i + deltaRows, hovered = r.hovered, starHovered = r.starHovered, tip = tip, oldRow = r }
      elseif tip then
        hideRowTip(r)
      end
      r.hovered = false
      r.starHovered = false
    end
  end
  if not found then return nil end
  if found.idx < 1 or found.idx > #lines then
    if found.tip then hideRowTip(found.oldRow) end
    return nil
  end
  return found
end

local function pinRow(p, r)
  local line = r.data
  if not line or line.header or not line.onRightClick then return end
  p.pinAnchor = pinAnchor(p, r)
  line.onRightClick()
  if not C.quiet then ff.panel.sound("igMainMenuOptionCheckBoxOn", 856) end
  C.hooked(p.draw)
  p.pinAnchor = nil
end

local function styleStar(r)
  local btn, tex, line = r.starButton, r.star, r.data
  if not btn or not tex then return end
  if not line or line.header or not line.onRightClick then
    btn:Hide()
    return
  end
  local tc = line.starred and C.FAV_STAR_FILLED or C.FAV_STAR_EMPTY
  try(tex.SetTexCoord, tex, tc[1], tc[2], tc[3], tc[4])
  if line.starred then
    try(tex.SetDesaturated, tex, false)
    try(tex.SetVertexColor, tex, 1, 1, 1, 1)
    tex:SetAlpha(1)
  else
    try(tex.SetDesaturated, tex, true)
    if r.hovered or r.starHovered then
      try(tex.SetVertexColor, tex, 1, 0.86, 0.45, 1)
      tex:SetAlpha(0.95)
    else
      try(tex.SetVertexColor, tex, 0.93, 0.90, 0.85, 1)
      tex:SetAlpha(0.45)
    end
  end
  tex:Show()
  btn:Show()
end

local function makeStarButton(p, r, updateHover)
  local L = p.L
  local btn = x.newFrame("Button", nil, r)
  btn:SetSize(18, L.row)
  btn:SetPoint("LEFT", r, "LEFT", L.edge - 2, 0)
  try(btn.RegisterForClicks, btn, "LeftButtonUp", "RightButtonUp")
  local tex = C.tex(btn, "ARTWORK", 0, C.FAV_STAR)
  tex:SetSize(14, 14)
  tex:SetPoint("CENTER", btn, "CENTER", 0, 0)
  try(tex.SetTexCoord, tex, C.FAV_STAR_EMPTY[1], C.FAV_STAR_EMPTY[2], C.FAV_STAR_EMPTY[3], C.FAV_STAR_EMPTY[4])
  btn.icon = tex
  btn:SetScript("OnEnter", function()
    r.starHovered = true
    updateHover()
    showRowTip(p, r)
  end)
  btn:SetScript("OnLeave", function()
    r.starHovered = false
    updateHover()
    if not r.hovered then hideRowTip(r) end
  end)
  btn:SetScript("OnClick", function(_, button)
    if button == "LeftButton" or button == "RightButton" then pinRow(p, r) end
  end)
  btn:Hide()
  r.starButton = btn
  r.star = tex
  return btn
end

local function listRow(p, i)
  local r = p.rows[i]
  if r then return r end
  local L = p.L
  r = x.newFrame("Button", nil, p.content)
  r:SetSize(p.rowW, L.row)
  try(r.RegisterForClicks, r, "LeftButtonUp", "RightButtonUp")
  r.stripe = C.tex(r, "BACKGROUND", 0, WHITE)
  r.stripe:SetAllPoints(r)
  r.stripe:SetVertexColor(1, 1, 1, C.INK.stripe[4])
  -- a header's band: the page's gold, faint, fading to the right, over a fine gold line at its foot
  r.band = C.fadeTex(r, "BACKGROUND", 1, C.INK.gold, 0.1, "right")
  r.band:SetAllPoints(r)
  r.rule = C.fadeTex(r, "BORDER", 0, C.INK.gold, C.HOVER.headRule, "right")
  r.rule:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
  r.rule:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 0)
  r.rule:SetHeight(1)
  -- selected row wash; under the mouse: warm gold wash + 2 px left accent bar layered cleanly above selected
  r.lit = C.tex(r, "BACKGROUND", 2, WHITE)
  r.lit:SetAllPoints(r)
  r.lit:SetVertexColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3], 0.12)
  r.lit:Hide()
  C.addRowHover(r, "BACKGROUND", 3)
  r.toggle = C.tex(r, "ARTWORK", 0, "Interface\\Buttons\\UI-MinusButton-Up")
  r.toggle:SetSize(14, 14)
  r.toggle:SetPoint("LEFT", r, "LEFT", L.edge, 0)
  r.toggleGlow = C.tex(r, "ARTWORK", 1, C.HOVER.toggleGlow, "ADD")
  r.toggleGlow:SetSize(16, 16)
  r.toggleGlow:SetPoint("CENTER", r.toggle, "CENTER", 0, 0)
  r.toggleGlow:Hide()
  r.head = C.text(r, "heading", L.text, C.INK.gold)
  r.head:SetPoint("LEFT", r, "LEFT", L.indent, 0)
  r.head:SetWidth(p.rowW - L.indent - L.gap)
  try(r.head.SetWordWrap, r.head, false)
  r.name = C.text(r, "item", L.text, C.INK.text)
  r.note = C.text(r, "body", 11, C.INK.quiet)
  try(r.note.SetWordWrap, r.note, false)
  r.note:Hide()
  try(r.name.SetWordWrap, r.name, false)
  r.icon = C.tex(r, "ARTWORK", 0)
  r.icon:SetSize(L.icon, L.icon)
  r.icon:SetPoint("RIGHT", r, "RIGHT", -L.edge, 0)
  r.amount = C.text(r, "item", L.text, C.INK.text)
  r.amount:SetJustifyH("RIGHT")
  try(r.amount.SetWordWrap, r.amount, false)
  C.itemTexts[#C.itemTexts + 1] = { r.name, L.text }
  C.itemTexts[#C.itemTexts + 1] = { r.amount, L.text }
  r.bar = C.statusBar(r, L.barW, L.barH, L.barText)
  local _, over = C.barOver(L.barH)
  r.bar:SetPoint("RIGHT", r, "RIGHT", -L.edge - over, 0)
  local function updateHover()
    local H = C.HOVER
    local line = r.data
    local on = (r.hovered or r.starHovered) and line ~= nil
    if on and line.header then
      r.hover:SetVertexColor(H.headWash[1], H.headWash[2], H.headWash[3], H.headWash[4])
      r.hover:Show()
      r.hoverEdge:Show()
      r.head:SetTextColor(H.headText[1], H.headText[2], H.headText[3])
      C.setFade(r.rule, C.INK.gold, H.headRuleHover, "right")
      r.toggleGlow:Show()
    elseif on then
      r.hover:SetVertexColor(H.wash[1], H.wash[2], H.wash[3], H.wash[4])
      r.hover:Show()
      r.hoverEdge:Show()
      r.toggleGlow:Hide()
    else
      r.hover:Hide()
      r.hoverEdge:Hide()
      r.toggleGlow:Hide()
      if line and line.header then
        r.head:SetTextColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3])
        C.setFade(r.rule, C.INK.gold, H.headRule, "right")
      end
    end
    r.bar:light((on and not (line and line.header)) or r.picked)
    styleStar(r)
  end
  r.updateHover = updateHover
  makeStarButton(p, r, updateHover)
  r:SetScript("OnEnter", function() r.hovered = true updateHover() showRowTip(p, r) end)
  r:SetScript("OnLeave", function() r.hovered = false updateHover() if not r.starHovered then hideRowTip(r) end end)
  r:SetScript("OnClick", function(self, button)
    local line = self.data
    if not line then return end
    if button == "RightButton" then
      pinRow(p, self)
      return
    end
    if line.header then
      if line.fold then line.fold() end
      if not C.quiet then ff.panel.sound("igMainMenuOptionCheckBoxOn", 856) end
      C.hooked(p.draw)
      return
    end
    p.picked = line.key
    C.hooked(p.draw)
  end)
  p.rows[i] = r
  return r
end

-- The details column's parts, made once: d.say(title, sub, body, icon) and d.check(i, label, on, enabled, onClick).
local function makeDetail(p)
  local s = C.statsView
  local d = C.framed(p, C.EDGES.gold, 16, C.INK.side, { 1, 0.86, 0.5, 1 }, 4)
  d:SetPoint("TOPLEFT", s, "TOPLEFT", 0, 0)
  d:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 0, 0)
  local pad, w = C.STATS.pad, s.w
  d.page, d.w = p, w
  d.icon = C.tex(d, "ARTWORK", 0)
  d.icon:SetSize(40, 40)
  d.icon:SetPoint("TOPLEFT", d, "TOPLEFT", pad, -16)
  d.iconFrame = C.tex(d, "BORDER", 0, "Interface\\Buttons\\UI-Quickslot2")
  d.iconFrame:SetSize(40 * 1.62, 40 * 1.62)
  d.iconFrame:SetPoint("CENTER", d.icon, "CENTER", 0, -1)
  d.title = C.text(d, "heading", 18, C.INK.gold)
  d.title:SetWidth(w - 2 * pad)
  d.sub = C.text(d, "body", 12, C.INK.quiet)
  d.sub:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -3)
  d.sub:SetWidth(w - 2 * pad)
  d.body = C.text(d, "body", 13, C.INK.text)
  d.body:SetPoint("TOPLEFT", d.sub, "BOTTOMLEFT", 0, -10)
  d.body:SetWidth(w - 2 * pad)
  try(d.body.SetSpacing, d.body, 2)
  d.empty = C.text(d, "body", 12, C.INK.quiet)
  d.empty:SetPoint("TOP", d, "TOP", 0, -40)
  d.empty:SetWidth(w - 2 * pad - 10)
  d.empty:SetJustifyH("CENTER")
  d.checks = {}
  -- a page's own controls under the words (d.extra), hidden whenever the details are drawn again
  d.extras = {}
  -- how far down from the column's top the words end: where switches and buttons go
  function d.below()
    local bh = num(try(d.body.GetStringHeight, d.body), 0)
    return (d.icon:IsShown() and 66 or 16) + num(try(d.title.GetStringHeight, d.title), 21) + 3
      + num(try(d.sub.GetStringHeight, d.sub), 14) + 10 + bh + 14
  end
  -- a control of the page's own, made once (make(d) -> frame), shown at the given distance under the words
  function d.extra(key, make, down)
    local w = d.extras[key]
    if not w then
      w = make(d)
      d.extras[key] = w
    end
    if w then
      w:ClearAllPoints()
      w:SetPoint("TOPLEFT", d, "TOPLEFT", pad, -(d.below() + (down or 0)))
      w:Show()
    end
    return w
  end
  function d.say(title, sub, body, icon)
    d.title:ClearAllPoints()
    if icon then
      d.icon:SetTexture(icon)
      d.icon:Show() d.iconFrame:Show()
      d.title:SetPoint("TOPLEFT", d, "TOPLEFT", pad, -66)
    else
      d.icon:Hide() d.iconFrame:Hide()
      d.title:SetPoint("TOPLEFT", d, "TOPLEFT", pad, -16)
    end
    d.title:SetText(title or "")
    d.sub:SetText(sub or "")
    d.body:SetText(body or "")
    for _, fs in ipairs({ d.title, d.sub, d.body }) do fs:Show() end
    d.empty:Hide()
  end
  function d.check(i, label, on, enabled, onClick, tip)
    local cb = d.checks[i]
    if not cb then
      cb = ui.check(d, 0, 0, label, function(v) if cb.onClick then cb.onClick(v) end end, tip)
      cb.label:SetFontObject(C.font("body", 12))
      d.checks[i] = cb
    end
    cb.onClick = onClick
    cb.label:SetText(label)
    cb:SetChecked(on and true or false)
    cb:SetEnabled(enabled ~= false)
    cb.label:SetAlpha(enabled == false and 0.5 or 1)
    cb:ClearAllPoints()
    cb:SetPoint("TOPLEFT", d, "TOPLEFT", pad - 4, -d.below() - (i - 1) * 28)
    cb:Show()
  end
  function d.clear(hint)
    for _, fs in ipairs({ d.title, d.sub, d.body }) do fs:Hide() end
    d.icon:Hide() d.iconFrame:Hide()
    for _, cb in ipairs(d.checks) do cb:Hide() end
    for _, w in pairs(d.extras) do w:Hide() end
    d.empty:SetText(hint or "")
    d.empty:Show()
  end
  p.detail = d
  return d
end

function C.listPage(p, spec)
  local L = C.LIST
  p.L, p.spec, p.rows = L, spec, {}
  local w, h = C.statsX - 8, C.pageH - 4
  local list = C.framed(p, C.EDGES.gold, 16, C.INK.side, { 1, 0.86, 0.5, 1 }, 4)
  list:SetPoint("TOPLEFT", p, "TOPLEFT", 2, -2)
  list:SetSize(w, h)
  p.list = list
  p.rowW = w - 2 * L.pad
  p.title = C.text(list, "heading", 20, C.INK.gold)
  p.title:SetPoint("TOPLEFT", list, "TOPLEFT", L.pad, -16)
  p.title:SetText(spec.title)
  p.sub = C.text(list, "body", 12, C.INK.quiet)
  p.sub:SetPoint("TOPLEFT", p.title, "BOTTOMLEFT", 0, -3)
  p.sub:SetWidth(w - 2 * L.pad)
  -- a page's own button at the title's right (spec.button = { label, width, tip, onClick })
  if spec.button then
    local sb = spec.button
    p.button = ui.button(list, 0, 0, sb.width or 140, sb.label, sb.onClick, sb.tip)
    if p.button then
      p.button:ClearAllPoints()
      p.button:SetPoint("TOPRIGHT", list, "TOPRIGHT", -L.pad, -18)
    end
  end
  local clip = x.newFrame("Frame", nil, list)
  clip:SetPoint("TOPLEFT", list, "TOPLEFT", 0, L.top)
  clip:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", 0, C.INNER)
  clip.view = h + L.top - C.INNER
  p.content = x.newFrame("Frame", nil, clip)
  p.content:SetSize(w, 10)
  C.scrolls(clip, p.content)
  p.clip = clip
  p.empty = C.text(list, "body", 13, C.INK.quiet)
  p.empty:SetPoint("TOP", list, "TOP", 0, -110)
  p.empty:SetWidth(w - 120)
  p.empty:SetJustifyH("CENTER")
  p.empty:SetText(spec.empty or "")
  makeDetail(p)
  p.draw = function() C.drawList(p) end
  return p
end

function C.drawList(p)
  local spec, L = p.spec, p.L
  local lines = spec.lines() or {}
  local anchor = p.pinAnchor
  p.pinAnchor = nil
  local offsetBefore = p.clip.offset or 0
  p.content.length = 2 + #lines * L.row + 4
  p.clip.scrollTo(anchoredScrollOffset(p, lines, anchor))
  local deltaRows = floor(((p.clip.offset or 0) - offsetBefore) / L.row + 0.5)
  local rehover = shiftHover(p, lines, deltaRows)
  p.sub:SetText(spec.sub and spec.sub(lines) or "")
  local y, picked, n = -2, nil, 0
  local barL, barR = C.barOver(L.barH)
  local barSpan = L.edge + barR + L.barW + barL -- from the row's right to the bar frame's left end
  for i, line in ipairs(lines) do
    local r = listRow(p, i)
    r.data = line
    if rehover and i == rehover.idx then
      r.hovered = rehover.hovered
      r.starHovered = rehover.starHovered
    end
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", p.content, "TOPLEFT", L.pad, y)
    r.picked = false
    if line.header then
      r.toggle:SetTexture(line.collapsed and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
      r.head:SetText(line.name or "")
      for _, t in ipairs({ r.toggle, r.head, r.band, r.rule }) do t:Show() end
      for _, t in ipairs({ r.name, r.note, r.starButton, r.bar, r.icon, r.amount, r.lit, r.stripe }) do t:Hide() end
      n = 0
    else
      n = n + 1
      for _, t in ipairs({ r.toggle, r.toggleGlow, r.head, r.band, r.rule }) do t:Hide() end
      r.name:SetText(line.name or "")
      local c = line.red and { 1, 0.42, 0.36 } or (line.quiet and C.INK.quiet or C.INK.text)
      r.name:SetTextColor(c[1], c[2], c[3])
      local nameX = L.indent + (line.depth or 0) * L.depth
      r.name:ClearAllPoints()
      r.name:SetPoint("LEFT", r, "LEFT", nameX, 0)
      r.name:Show()
      -- on the right, in one column down the page: the line's bar, or its amount and icon
      local taken = L.edge
      if line.bar then
        local b = line.bar
        r.bar:set(b.frac, b.colour, b.value, b.label)
        r.bar:Show()
        taken = barSpan
      else r.bar:Hide() end
      if line.icon then
        r.icon:SetTexture(line.icon)
        r.icon:Show()
        taken = L.edge + L.icon + 5
      else r.icon:Hide() end
      r.amount:ClearAllPoints()
      if line.amount and not line.bar then
        r.amount:SetText(tostring(line.amount))
        r.amount:SetPoint("RIGHT", r, "RIGHT", -taken, 0)
        r.amount:Show()
        taken = taken + num(try(r.amount.GetStringWidth, r.amount), 40)
      else
        r.amount:SetText("")
        r.amount:Hide()
      end
      local avail = math.max(40, p.rowW - nameX - taken - L.gap)
      if str(line.note) ~= "" then
        r.note:SetText(line.note)
        try(r.name.SetWidth, r.name, 0)
        try(r.note.SetWidth, r.note, 0)
        local nw = num(try(r.name.GetUnboundedStringWidth, r.name), num(try(r.name.GetStringWidth, r.name), 0))
        local cw = num(try(r.note.GetUnboundedStringWidth, r.note), num(try(r.note.GetStringWidth, r.note), 0))
        local gap = 8
        local nameW = math.ceil(nw) + 2
        local noteW = avail - nameW - gap
        if noteW < 36 and avail > 120 then
          local wantNote = math.min(math.ceil(cw) + 2, math.floor(avail * 0.35))
          nameW = math.max(40, avail - wantNote - gap)
          noteW = avail - nameW - gap
        end
        if noteW >= 24 then
          r.name:SetWidth(nameW)
          r.note:ClearAllPoints()
          r.note:SetPoint("LEFT", r, "LEFT", nameX + nameW + gap, 0)
          r.note:SetWidth(noteW)
          r.note:Show()
        else
          r.name:SetWidth(avail)
          r.note:SetText("")
          r.note:Hide()
        end
      else
        r.name:SetWidth(avail)
        r.note:SetText("")
        r.note:Hide()
      end
      if n % 2 == 0 then r.stripe:Show() else r.stripe:Hide() end
      r.picked = p.picked ~= nil and line.key == p.picked
      if r.picked then picked = line r.lit:Show() else r.lit:Hide() end
    end
    r.updateHover()
    local rehoverTip = rehover and i == rehover.idx and rehover.tip
    if (r.hovered or r.starHovered) and GameTooltip and (rehoverTip or try(GameTooltip.IsOwned, GameTooltip, r)) then
      if line.header or not spec.tip then hideRowTip(rehoverTip and rehover.oldRow or r) else showRowTip(p, r) end
    end
    r:Show()
    y = y - L.row
  end
  for i = #lines + 1, #p.rows do
    local r = p.rows[i]
    r.hovered = false
    r.starHovered = false
    r.picked = false
    r.data = nil
    r.updateHover()
    hideRowTip(r)
    r:Hide()
  end
  if #lines == 0 then p.empty:Show() else p.empty:Hide() end
  for _, cb in ipairs(p.detail.checks) do cb:Hide() end
  for _, w in pairs(p.detail.extras) do w:Hide() end
  if picked and spec.detail then
    spec.detail(p.detail, picked)
  else
    p.picked = nil
    p.detail.clear(#lines > 0 and spec.hint or "")
  end
end

-- ----------------------------------------------------------- pinned favorites --
-- Shared per-character pin lists (Reputation and Statistics), kept in FantasyForceDB.charPanel[field][character] in
-- order pinned, plus the foldable "Favorites" section prepended above a page's normal rows and the shared tooltip
-- helper that refreshes in place on right-click.
local function getPins(field)
  local s = C.settings()
  if type(s[field]) ~= "table" then return {} end
  local list = s[field][x.readName()]
  if type(list) ~= "table" then return {} end
  local out = {}
  for _, id in ipairs(list) do out[#out + 1] = id end
  return out
end

local function hasPin(field, id)
  if id == nil then return false end
  for _, kept in ipairs(getPins(field)) do if kept == id then return true end end
  return false
end

local function togglePin(field, id)
  if id == nil then return false end
  local s = C.settings()
  if type(s[field]) ~= "table" then s[field] = {} end
  local who = x.readName()
  local list = type(s[field][who]) == "table" and s[field][who] or {}
  for i, kept in ipairs(list) do
    if kept == id then
      table.remove(list, i)
      s[field][who] = #list > 0 and list or nil
      return false
    end
  end
  list[#list + 1] = id
  s[field][who] = list
  return true
end

local function pinLookup(pins)
  local set = {}
  for _, pid in ipairs(pins) do set[pid] = true end
  return set
end

local function prependFavorites(out, favs, foldedTable, rest)
  if #favs > 0 then
    local favFolded = foldedTable.favorites and true or false
    out[#out + 1] = { key = "cfav", name = "Favorites", header = true, collapsed = favFolded,
      fold = function() foldedTable.favorites = not foldedTable.favorites or nil end }
    if not favFolded then
      for _, row in ipairs(favs) do out[#out + 1] = row end
    end
  end
  for _, row in ipairs(rest) do out[#out + 1] = row end
  return out
end

local function favTip(tt, line, sub)
  try(tt.SetText, tt, line.name)
  if sub and sub ~= "" then try(tt.AddLine, tt, sub, 1, 1, 1) end
  local r, g, b = ui.quiet()
  try(tt.AddLine, tt, line.starred and "Click star or right-click: unpin" or "Click star or right-click: pin to Favorites", r, g, b)
end

-- --------------------------------------------------------------- reputation --
-- a standing in the game's own words (Hated ... Exalted)
local function standing(reaction)
  local words = { FACTION_STANDING_LABEL1, FACTION_STANDING_LABEL2, FACTION_STANDING_LABEL3, FACTION_STANDING_LABEL4,
    FACTION_STANDING_LABEL5, FACTION_STANDING_LABEL6, FACTION_STANDING_LABEL7, FACTION_STANDING_LABEL8 }
  return str(words[tonumber(reaction) or 0])
end
local function barColour(reaction)
  local c = type(FACTION_BAR_COLORS) == "table" and FACTION_BAR_COLORS[reaction]
  if type(c) == "table" and c.r then return { c.r, c.g, c.b } end
  return C.INK.gold
end
-- How far into its standing a faction is ({ frac, text = "4,200 / 12,000" }); nil at the top (Exalted), as the game's.
local TOP_STANDING = tonumber(MAX_REPUTATION_REACTION) or 8
local function into(f)
  local lo, hi, v = num(f.currentReactionThreshold, 0), num(f.nextReactionThreshold, 0), num(f.currentStanding, 0)
  if num(f.reaction, 0) >= TOP_STANDING or hi <= lo then return nil end
  return { frac = (v - lo) / (hi - lo), text = C.grouped(v - lo) .. " / " .. C.grouped(hi - lo) }
end

-- Pinned reputations for this character (kept in FantasyForceDB.charPanel.repPins, by factionID or name, in order
-- pinned); repFolded tracks the Favorites header, repCache keeps last-seen info for collapsed categories.
C.repFolded = {}
C.repCache = {}
function C.repPins() return getPins("repPins") end
function C.repPinned(key) return hasPin("repPins", key) end
function C.toggleRepPin(key) return togglePin("repPins", key) end

local function repKeyOf(f)
  return (f.factionID and f.factionID > 0) and f.factionID or f.name
end

local function repRow(R, f, i, category, rk, isPin, isFav, cachedQuiet)
  local line = { key = isFav and ("fav:" .. tostring(rk)) or rk, repKey = rk, name = f.name, index = i, data = f,
    category = category, note = isFav and category or nil, starred = isPin, favRow = isFav or nil,
    onRightClick = function() C.toggleRepPin(rk) end }
  -- the standing and how far into it, both on its bar in the standing's colour; at the top (Exalted, as the
  -- game's) a full bar and the word alone
  line.bar = { frac = 1, colour = barColour(f.reaction), label = standing(f.reaction) }
  line.into = into(f)
  if line.into then line.bar.frac, line.bar.value = line.into.frac, line.into.text end
  line.red = f.atWarWith and true or false
  if i then line.quiet = api(R, "IsFactionActive") and try(R.IsFactionActive, i) == false or false
  else line.quiet = cachedQuiet and true or false end
  line.depth = (not isFav and f.isChild) and 1 or 0
  return line
end

function C.reputationLines()
  local R, out = C_Reputation, {}
  if not api(R, "GetNumFactions") then return out end
  local pins = C.repPins()
  local pinSet = pinLookup(pins)
  local cats, byKey, currentCat = {}, {}, nil
  for i = 1, num(try(R.GetNumFactions), 0) do
    local f = try(R.GetFactionDataByIndex, i)
    if type(f) == "table" and str(f.name) ~= "" then
      if f.isHeader and not f.isHeaderWithRep then
        currentCat = f.name
        cats[#cats + 1] = { key = repKeyOf(f), name = f.name, index = i, data = f, header = true,
          collapsed = f.isCollapsed and true or false,
          fold = function()
            if f.isCollapsed then try(R.ExpandFactionHeader, i) else try(R.CollapseFactionHeader, i) end
          end }
      else
        local rk = repKeyOf(f)
        local isPin = pinSet[rk] and true or false
        local quiet = api(R, "IsFactionActive") and try(R.IsFactionActive, i) == false or false
        if not byKey[rk] then byKey[rk] = { data = f, index = i, category = currentCat, quiet = quiet } end
        if isPin then C.repCache[rk] = { data = f, category = currentCat, quiet = quiet } end
        cats[#cats + 1] = repRow(R, f, i, currentCat, rk, isPin, false, quiet)
      end
    end
  end
  local favs = {}
  for _, pid in ipairs(pins) do
    local info = byKey[pid]
    if not info then
      local cached = C.repCache[pid]
      local f = api(R, "GetFactionDataByID") and type(pid) == "number" and try(R.GetFactionDataByID, pid) or nil
      if type(f) == "table" and str(f.name) ~= "" then
        local cat = cached and cached.category or nil
        local quiet = cached and cached.quiet or false
        C.repCache[pid] = { data = f, category = cat, quiet = quiet }
        info = { data = f, index = nil, category = cat, quiet = quiet }
      elseif cached and type(cached.data) == "table" then
        info = { data = cached.data, index = nil, category = cached.category, quiet = cached.quiet }
      end
    end
    if info then
      favs[#favs + 1] = repRow(R, info.data, info.index, info.category, pid, true, true, info.quiet)
    end
  end
  return prependFavorites(out, favs, C.repFolded, cats)
end

-- ------------------------------------------------------------------- skills --
C.SKILL_BAR = { 0.25, 0.25, 0.75 } -- the game's own skill-bar colour (its ReputationBarTemplate's BarColor)
-- The lines Forever's own Skills window lists (its SkillsFrame): only top lines (the game gives a profession twice,
-- itself and its child line, parentSkillLineID its own), and never a hidden category's (its
-- HIDDEN_SKILL_LINE_CATEGORIES: 7, the class skills, each 1 / 1; a header's id is its category's).
C.HIDDEN_SKILL_CATEGORIES = { [7] = true }
function C.skillShown(s)
  if num(s.parentSkillLineID, 0) ~= 0 then return false end
  if s.isHeader then return not C.HIDDEN_SKILL_CATEGORIES[s.skillID] end
  return not C.HIDDEN_SKILL_CATEGORIES[s.skillLineCategoryID]
end
function C.skillLines()
  local S, out = C_SkillInfo, {}
  if not api(S, "GetNumSkillLines") then return out end
  for i = 1, num(try(S.GetNumSkillLines), 0) do
    local s = try(S.GetSkillLineInfo, i)
    if type(s) == "table" and str(s.name) ~= "" and C.skillShown(s) then
      local line = { key = s.skillID or s.name, name = s.name, index = i, data = s }
      if s.isHeader then
        line.header, line.collapsed = true, s.isCollapsed and true or false
        line.fold = function()
          if s.isCollapsed then try(S.ExpandSkillHeader, i) else try(S.CollapseSkillHeader, i) end
        end
      else
        -- the rank on its bar, as the game's: "285 / 300", a bonus in green beside the rank ("285 (+10) / 300")
        local rank, max, mod = num(s.rank, 0), num(s.maxRank, 0), num(s.modifier, 0)
        local shown = tostring(rank)
        if mod ~= 0 then shown = shown .. " |cff40ff40(" .. (mod > 0 and "+" or "") .. mod .. ")|r" end
        local text = max > 0 and (shown .. " / " .. max) or shown
        line.bar = { frac = max > 0 and rank / max or 1, colour = C.SKILL_BAR, value = text }
        line.rankText = text
      end
      out[#out + 1] = line
    end
  end
  return out
end

-- ----------------------------------------------------------------- currency --
function C.currencyLines()
  local K, out = C_CurrencyInfo, {}
  if not api(K, "GetCurrencyListSize") then return out end
  for i = 1, num(try(K.GetCurrencyListSize), 0) do
    local c = try(K.GetCurrencyListInfo, i)
    if type(c) == "table" and str(c.name) ~= "" then
      local line = { key = (c.currencyID and c.currencyID > 0) and c.currencyID or c.name, name = c.name, index = i, data = c }
      if c.isHeader then
        line.header, line.collapsed = true, not c.isHeaderExpanded
        line.fold = function() try(K.ExpandCurrencyList, i, not c.isHeaderExpanded) end
      else
        local q, max = num(c.quantity, 0), num(c.maxQuantity, 0)
        line.amount = max > 0 and (C.grouped(q) .. " / " .. C.grouped(max)) or C.grouped(q)
        line.icon = c.iconFileID
      end
      out[#out + 1] = line
    end
  end
  return out
end

-- --------------------------------------------------------------- statistics --
-- Folded categories are the page's own (the game keeps none for these), kept while the game runs.
C.statsFolded = {}
-- Pinned statistics for this character (kept in FantasyForceDB.charPanel.statPins, by statistic id, in order pinned).
function C.statPins() return getPins("statPins") end
function C.statPinned(id) return hasPin("statPins", id) end
function C.toggleStatPin(id) return togglePin("statPins", id) end

function C.statisticLines()
  local out = {}
  if type(GetStatisticsCategoryList) ~= "function" then return out end
  local pins = C.statPins()
  local pinSet = pinLookup(pins)
  local hasPins = #pins > 0
  local cats, byId = {}, {}
  for _, id in ipairs(try(GetStatisticsCategoryList) or {}) do
    local name = try(GetCategoryInfo, id)
    if str(name) ~= "" then
      local folded = C.statsFolded[id] and true or false
      cats[#cats + 1] = { key = "c" .. id, name = name, header = true, collapsed = folded,
        fold = function() C.statsFolded[id] = not C.statsFolded[id] or nil end }
      if not folded or hasPins then
        for i = 1, num((try(GetCategoryNumAchievements, id)), 0) do
          local value, skip, statID = try(GetStatistic, id, i)
          if not skip and statID then
            local isPin = pinSet[statID] and true or false
            if not folded or isPin then
              local _, sname = try(GetAchievementInfo, statID)
              if str(sname) ~= "" then
                local v = value
                if v == nil or v == "" or v == "--" then v = "0" end
                local amount = tostring(v)
                if isPin and not byId[statID] then
                  byId[statID] = { id = statID, name = sname, amount = amount, category = name }
                end
                if not folded then
                  cats[#cats + 1] = { key = statID, statID = statID, name = sname, amount = amount, category = name,
                    starred = isPin, onRightClick = function() C.toggleStatPin(statID) end }
                end
              end
            end
          end
        end
      end
    end
  end
  local favs = {}
  for _, pid in ipairs(pins) do
    local info = byId[pid]
    if info then
      local sid = info.id
      favs[#favs + 1] = { key = "fav:" .. sid, statID = sid, name = info.name, amount = info.amount,
        category = info.category, note = info.category, starred = true, favRow = true,
        onRightClick = function() C.toggleStatPin(sid) end }
    end
  end
  return prependFavorites(out, favs, C.statsFolded, cats)
end


-- ------------------------------------------------------------ Fantasy Force --
-- This character's Fantasy Force things, each read and changed through what the FF window's Options uses (so a change
-- in either shows in both): its RP voice and the RP wheel's key (the RP files, when loaded: ns.rp), its accent
-- (AccentChat), its Force Favors (Favors.lua) and its main.
local function rp() return type(ns.rp) == "table" and ns.rp or nil end

-- The RP voice's name ("Mystic"), or nil: as the RP files keep it, else as this character's saved voice says.
function C.voiceName()
  local r, V = rp(), ns.RpVoices
  if r and api(r, "kept") and api(V, "voice") then
    local kept = try(r.kept)
    local v = type(kept) == "table" and try(V.voice, kept.voice)
    if type(v) == "table" and str(v.name) ~= "" then return v.name end
  end
  local key = C.voice and C.voice()
  return key and (key:sub(1, 1):upper() .. key:sub(2)) or nil
end

-- Your main in this guild (FF's main index, as Options shows it), or nil outside a guild.
function C.mainName()
  if str(x.myGuild()) == "" then return nil end
  local me = x.readName()
  local e = x.mainIndex()[me]
  return e and str(e.main) ~= "" and e.main or me
end

function C.ffLines()
  local out = {}
  out[#out + 1] = { key = "voice", name = "Voice", amount = C.voiceName() or "None yet" }
  local r = rp()
  if r and api(r, "pieKeySpot") then out[#out + 1] = { key = "wheel", name = "Wheel key" } end
  local A = ns.AccentChat
  if type(A) == "table" and api(A, "shortStatus") then
    out[#out + 1] = { key = "accent", name = "Accent", amount = str(try(A.shortStatus)) }
  end
  if type(ns.favors) == "table" and api(ns.favors, "tipLine") then
    out[#out + 1] = { key = "favors", name = "Force Favors",
      amount = (str(try(ns.favors.tipLine)):gsub("^Force Favors: ", "")) }
  end
  out[#out + 1] = { key = "main", name = "Main", amount = C.mainName() or "No guild" }
  return out
end

-- Each line's details and switches (d: the page's details column; d.page its page, drawn again after a pick).
local function redrawAfter(d, fn)
  return function(...)
    pcall(fn, ...)
    C.hooked(d.page.draw)
  end
end
C.FF_DETAILS = {
  -- Options' own choices (ff.panel.ACCENT_CHOICES, STRENGTH_CHOICES) and picks, wrapped to the column
  accent = function(d)
    local A = ns.AccentChat
    d.say("Accent", str(try(A.shortStatus)), "\"" .. str(try(A.preview)) .. "\"")
    local box = d.extra("accent", function(host)
      local f = x.newFrame("Frame", nil, host)
      local w = host.w - 2 * C.STATS.pad
      f:SetSize(w, 10)
      f.accent = ui.choiceRow(f, 0, 0, ff.panel.ACCENT_CHOICES, redrawAfter(host, ff.panel.pickAccent), w)
      f.strength = ui.choiceRow(f, 0, -(f.accent.height + 8), ff.panel.STRENGTH_CHOICES,
        redrawAfter(host, ff.panel.pickStrength), w)
      f:SetHeight(f.accent.height + 8 + f.strength.height)
      return f
    end, -2)
    local c = A.charDB()
    box.accent.set(c.accent)
    box.strength.set(c.strength)
  end,
  -- the voice as the wizard keeps it; Change voice (Find my voice before there's one) opens the wizard, as Options'
  voice = function(d)
    local name, r = C.voiceName(), rp()
    d.say("Voice", name or "None yet", "How your character speaks in its roleplay lines: the RP wheel's, and in chat.")
    if r and api(r, "openWizard") then
      local b = d.extra("changeVoice", function(host)
        return ui.button(host, 0, 0, 120, "Change voice", function() pcall(r.openWizard) end,
          "The voice wizard: four questions, and your character's voice.")
      end)
      if b then b:SetText(name and "Change voice" or "Find my voice") end
    end
  end,
  -- the RP wheel's own key spot (RpPie.lua; it carries its own "Wheel key" label), its lines under it
  wheel = function(d)
    local r = rp()
    d.say("Roleplay wheel", "The key that holds it open", nil)
    if not (r and api(r, "pieKeySpot")) then return end
    d.extra("keyLine", function(host)
      local fs = C.text(host, "body", 12, C.INK.quiet)
      fs:SetWidth(host.w - 2 * C.STATS.pad)
      return fs
    end, 34)
    if not d.spot then
      d.spot = try(r.pieKeySpot, d, C.STATS.pad, -d.below(), d.w - 2 * C.STATS.pad, function(l)
        if d.extras.keyLine then d.extras.keyLine:SetText(str(l)) end
      end)
      d.extras.spot = d.spot
    end
    if d.spot then d.spot:Show() end
  end,
  favors = function(d)
    local F = ns.favors
    d.say("Force Favors", (str(try(F.tipLine)):gsub("^Force Favors: ", "")),
      "What the guild gives you for your deeds, and the title your total earns. Your Chronicle lists the deeds.")
    d.extra("chronicle", function(host)
      return ui.button(host, 0, 0, 100, "Chronicle", function() pcall(F.toggleChronicle) end, "Your deed lines, newest first.")
    end)
  end,
  -- your main in this guild; Set main, Options' own (cmd.main)
  main = function(d)
    local main = C.mainName()
    d.say("Main", main and ("Main: " .. main) or "No guild", main and "Your other characters are its alts."
      or "Mains are kept per guild: join one first.")
    if main then
      d.extra("setMain", function(host)
        return ui.button(host, 0, 0, 100, "Set main", redrawAfter(host, function() ff.cmd.main() end),
          "Make this character your main in this guild.")
      end)
    end
  end,
}

local function countOf(lines, what)
  local n = 0
  for _, l in ipairs(lines) do if not l.header and not l.favRow then n = n + 1 end end
  return n .. " " .. what .. (n == 1 and "" or "s")
end

-- the pages' specs
C.PAGES = {
  reputation = { title = "Reputation", empty = "No reputations yet. The factions you meet show here, and how they see you.",
    hint = "Pick a faction to see where you stand with it.",
    lines = function() return C.reputationLines() end,
    sub = function(lines) return countOf(lines, "faction") end,
    detail = function(d, line)
      local f, R, i = line.data, C_Reputation, line.index
      d.say(f.name, standing(f.reaction) .. (line.into and ("  \194\183  " .. line.into.text) or ""), str(f.description))
      d.check(1, "At war", f.atWarWith, i ~= nil and f.canToggleAtWar and true or false,
        function() if i then try(R.ToggleFactionAtWar, i) end end, "At war with them: their guards attack you, and you them.")
      local active = i and (not api(R, "IsFactionActive") or try(R.IsFactionActive, i) ~= false) or not line.quiet
      d.check(2, "Inactive", not active, i ~= nil and f.canSetInactive ~= false,
        function(on) if i then try(R.SetFactionActive, i, not on) end end, "Move it to the Inactive list, out of the way.")
      local canWatch = i ~= nil or (api(R, "SetWatchedFactionByID") and f.factionID and f.factionID > 0)
      d.check(3, "Show as experience bar", f.isWatched, canWatch and true or false,
        function(on)
          if i then try(R.SetWatchedFactionByIndex, on and i or 0)
          elseif api(R, "SetWatchedFactionByID") and f.factionID then try(R.SetWatchedFactionByID, on and f.factionID or 0) end
        end, "Its standing on the bar under your action bars.")
    end,
    tip = function(tt, line)
      local s = standing(line.data.reaction) .. (line.into and ("  \194\183  " .. line.into.text) or "")
      favTip(tt, line, line.category and (line.category .. "  \194\183  " .. s) or s)
    end },
  skills = { title = "Skills", empty = "No skills yet.", hint = "Pick a skill to see more of it.",
    lines = function() return C.skillLines() end,
    sub = function(lines) return countOf(lines, "skill") end,
    detail = function(d, line) d.say(line.name, line.rankText, str(line.data.description)) end },
  currency = { title = "Currency", empty = "No currencies yet. Tokens, marks and honor you earn show here.",
    hint = "Pick a currency to see what it's for.",
    lines = function() return C.currencyLines() end,
    sub = function(lines) return (countOf(lines, "currency"):gsub("currencys", "currencies")) end,
    detail = function(d, line)
      local c, K = line.data, C_CurrencyInfo
      d.say(line.name, "You have " .. line.amount, str(c.description), c.iconFileID)
      if api(K, "SetCurrencyBackpack") then
        d.check(1, "Show on backpack", c.isShowInBackpack, true,
          function(on) try(K.SetCurrencyBackpack, line.index, on) end, "Its count at the foot of your backpack.")
      end
    end },
  statistics = { title = "Statistics", empty = "No statistics yet.", hint = "Your character's statistics, as the game keeps them.",
    lines = function() return C.statisticLines() end,
    sub = function(lines) return countOf(lines, "statistic") end,
    tip = function(tt, line)
      favTip(tt, line, line.category and (line.category .. "  \194\183  " .. line.amount) or line.amount)
    end },
  ff = { title = "Fantasy Force", empty = "",
    hint = "Pick one to change it here. They're the same as in Fantasy Force's Options.",
    lines = function() return C.ffLines() end,
    sub = function() return "Your character's Fantasy Force" end,
    button = { label = "Open Fantasy Force", width = 150, tip = "The whole Fantasy Force window.",
      onClick = function() ff.panel.open() end },
    detail = function(d, line) if C.FF_DETAILS[line.key] then C.FF_DETAILS[line.key](d, line) end end },
}

-- ---------------------------------------------------------------------- PvP --
-- Forever's season rank (its hidden faction 2800, the game's own PvP tab's): the rank's name and badge as the game's
-- honor ranks, how far to the next on a bar, the most this week lets you reach, the next rank's reward, when the
-- season ends. At rank 0 it says so. The details column: the ranks, yours lit.
C.PVP_BAR = { 0.78, 0.18, 0.12 }
function C.pvpInfo()
  local M = C_MajorFactions
  if not api(M, "GetMajorFactionProgressionInfo") then return nil end
  local info = try(M.GetMajorFactionProgressionInfo, C.PVP_FACTION)
  return type(info) == "table" and info or nil
end

function C.makePvpPage(p)
  local L = C.LIST
  local w, h = C.statsX - 8, C.pageH - 4
  local list = C.framed(p, C.EDGES.gold, 16, C.INK.side, { 1, 0.86, 0.5, 1 }, 4)
  list:SetPoint("TOPLEFT", p, "TOPLEFT", 2, -2)
  list:SetSize(w, h)
  p.list = list
  p.title = C.text(list, "heading", 20, C.INK.gold)
  p.title:SetPoint("TOPLEFT", list, "TOPLEFT", L.pad, -16)
  p.title:SetText("PvP")
  p.sub = C.text(list, "body", 12, C.INK.quiet)
  p.sub:SetPoint("TOPLEFT", p.title, "BOTTOMLEFT", 0, -3)
  p.sub:SetText("This season's rank")
  p.badge = C.tex(list, "ARTWORK", 0)
  p.badge:SetSize(64, 64)
  p.badge:SetPoint("TOP", list, "TOP", 0, -96)
  p.rank = C.text(list, "heading", 24, C.INK.gold)
  p.rank:SetPoint("TOP", list, "TOP", 0, -172)
  p.rank:SetJustifyH("CENTER")
  p.rank:SetWidth(w - 2 * L.pad)
  p.how = C.text(list, "body", 13, C.INK.quiet)
  p.how:SetPoint("TOP", p.rank, "BOTTOM", 0, -6)
  p.how:SetJustifyH("CENTER")
  p.how:SetWidth(w - 2 * L.pad - 40)
  p.bar = C.statusBar(list, 320, 18, 13)
  p.bar:SetPoint("TOP", list, "TOP", 0, -240)
  p.week = C.text(list, "body", 13, C.INK.text)
  p.week:SetPoint("TOP", p.bar, "BOTTOM", 0, -14)
  p.week:SetJustifyH("CENTER")
  p.reward = C.text(list, "body", 13, C.INK.green)
  p.reward:SetPoint("TOP", p.week, "BOTTOM", 0, -8)
  p.reward:SetJustifyH("CENTER")
  p.reward:SetWidth(w - 2 * L.pad - 40)
  p.season = C.text(list, "body", 13, C.INK.quiet)
  p.season:SetPoint("BOTTOM", list, "BOTTOM", 0, 22)
  p.season:SetJustifyH("CENTER")
  makeDetail(p)
  p.ladder = {}
  for i = 1, 14 do
    local fs = C.text(p.detail, "body", 12, C.INK.quiet)
    fs:SetPoint("TOPLEFT", p.detail, "TOPLEFT", C.STATS.pad + 4, -72 - (i - 1) * 19)
    p.ladder[i] = fs
  end
  p.draw = function() C.drawPvp(p) end
end

function C.drawPvp(p)
  local info = C.pvpInfo() or {}
  local D = ns.charData
  local alliance = try(UnitFactionGroup, "player") == "Alliance"
  local names = D.PVP_RANKS[alliance and "Alliance" or "Horde"]
  local level, max = num(info.renownLevel, 0), num(info.maxLevel, 14)
  local earned, need = num(info.renownReputationEarned, 0), num(info.renownLevelThreshold, 0)
  -- the rank's badge; with none yet, the first rank's, greyed and faint: the one the bar leads to
  p.badge:SetTexture(string.format("Interface\\PvPRankBadges\\PvPRank%02d", math.max(1, math.min(14, level))))
  try(p.badge.SetDesaturated, p.badge, level < 1)
  p.badge:SetAlpha(level < 1 and 0.45 or 1)
  p.badge:Show()
  if level > 0 then
    p.rank:SetText("Rank " .. level .. (names[level] and (": " .. names[level]) or ""))
    p.how:SetText("")
  else
    p.rank:SetText("No rank yet")
    p.how:SetText("Fight in PvP this season to earn your first rank.")
  end
  if level < max and need > 0 then
    p.bar:set(earned / need, C.PVP_BAR, C.grouped(earned) .. " / " .. C.grouped(need), "To rank " .. (level + 1))
    p.bar:Show()
  else p.bar:Hide() end
  local week = num(info.currentWeekProgressiveMaxLevel, 0)
  p.week:SetText(week > 0 and ("This week you can reach rank " .. week) or "")
  local rewards = level < max and api(C_MajorFactions, "GetRenownRewardsForLevel")
    and try(C_MajorFactions.GetRenownRewardsForLevel, C.PVP_FACTION, level + 1)
  local first = type(rewards) == "table" and rewards[1]
  local what = type(first) == "table" and (str(first.name) ~= "" and first.name or str(first.description)) or ""
  p.reward:SetText(what ~= "" and ("At rank " .. (level + 1) .. ": " .. what) or "")
  local left = type(C_SeasonInfo) == "table" and num(try(C_SeasonInfo.GetTimeUntilCurrentPVPSeasonEnd), 0) or 0
  if left > 0 then
    local days = floor(left / 86400)
    p.season:SetText(days >= 1 and ("The season ends in " .. days .. (days == 1 and " day" or " days"))
      or ("The season ends in " .. math.max(1, floor(left / 3600)) .. " hours"))
  else p.season:SetText("") end
  local d = p.detail
  d.say("Ranks", alliance and "The Alliance's" or "The Horde's", "")
  for i, fs in ipairs(p.ladder) do
    fs:SetText(i .. "  " .. (names[i] or ""))
    local c = i == level and C.INK.gold or (i < level and C.INK.text or C.INK.quiet)
    fs:SetTextColor(c[1], c[2], c[3])
  end
end

-- ------------------------------------------------------------------- the keys --
-- In the page's header: the page's own key, a key spot as the RP pie's (click it, press a key, with Shift, Ctrl or Alt
-- if you like, or a mouse's middle or side button; Escape clears it; a click again stops waiting), and "Open this
-- page with my character key" (off to start): on, the keys of the game's character window (TOGGLECHARACTER0; the
-- Director's F1) open this page, and the game's window moves to Shift and that key if that's free; off, both go back
-- exactly. Kept with the key set in use (this character's, or the account's). Keys change out of combat only, as the
-- game's own Key Bindings; a key the player has since put on something else is left alone, and a Shift key that's in
-- use is never taken (the game's window then has no key while the option's on, and the page says so).
C.PAGE_COMMAND, C.GAME_COMMAND = "FANTASYFORCE_CHARPANEL", "TOGGLECHARACTER0"
local FIGHT = "Not in a fight: keys change out of combat."
local LONE = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true,
  RMETA = true, UNKNOWN = true }
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local function fight() return try(InCombatLockdown) and true or false end
local function keysOf(command)
  local out = {}
  for _, k in ipairs({ try(GetBindingKey, command) }) do if type(k) == "string" and k ~= "" then out[#out + 1] = k end end
  return out
end
local function saveKeys() try(SaveBindings, num(try(GetCurrentBindingSet), 1)) end
local function withMods(key)
  return (try(IsAltKeyDown) and "ALT-" or "") .. (try(IsControlKeyDown) and "CTRL-" or "")
    .. (try(IsShiftKeyDown) and "SHIFT-" or "") .. key
end
function C.keyText(key)
  local t = try(GetBindingText, key)
  return (type(t) == "string" and t ~= "") and t or key
end
local function actionName(action)
  local name = type(_G) == "table" and _G["BINDING_NAME_" .. action]
  return type(name) == "string" and name ~= "" and name or action
end
-- a key with Shift added, its modifiers in the game's order (ALT-CTRL-SHIFT-key); nil when it has Shift already
local function shifted(key)
  local mods, base = key:match("^(.-)([^%-]+%-?)$")
  if not base or mods:find("SHIFT%-") then return nil end
  return (mods:find("ALT%-") and "ALT-" or "") .. (mods:find("CTRL%-") and "CTRL-" or "") .. "SHIFT-" .. base
end

-- What the option moved, kept with the key set in use: this character's (FantasyForceCharDB) or the account's.
function C.keyRecord()
  if num(try(GetCurrentBindingSet), 2) == 1 then
    local s = C.settings()
    if type(s.charKey) ~= "table" then s.charKey = {} end
    return s.charKey
  end
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if type(FantasyForceCharDB.charKey) ~= "table" then FantasyForceCharDB.charKey = {} end
  return FantasyForceCharDB.charKey
end
function C.charKeyOn() return C.keyRecord().on and true or false end

-- The option on or off. Returns the line to show.
function C.setCharKey(on)
  if fight() then return FIGHT end
  if type(SetBinding) ~= "function" then return "This game won't let addons set keys: set Character panel in Key Bindings." end
  local rec = C.keyRecord()
  if on then
    if rec.on then return nil end
    local keys = keysOf(C.GAME_COMMAND)
    if #keys == 0 then return "Your character window has no key: give it one in Key Bindings first." end
    rec.moved, rec.shift = {}, nil
    for _, k in ipairs(keys) do
      try(SetBinding, k, C.PAGE_COMMAND)
      rec.moved[#rec.moved + 1] = k
    end
    local sk = shifted(keys[1])
    local was = sk and str(try(GetBindingAction, sk)) or ""
    local line
    if sk and (was == "" or was == C.PAGE_COMMAND) then
      try(SetBinding, sk, C.GAME_COMMAND)
      rec.shift = { key = sk, was = was }
      line = C.keyText(keys[1]) .. " opens this page, " .. C.keyText(sk) .. " the game's character window."
    else
      line = C.keyText(keys[1]) .. " opens this page. " .. (sk and (C.keyText(sk) .. " is " .. actionName(was) .. ", so ") or "")
        .. "the game's character window has no key while this is on: give it one in Key Bindings."
    end
    rec.on = true
    saveKeys()
    return line
  end
  if not rec.on then return nil end
  for _, k in ipairs(rec.moved or {}) do
    if str(try(GetBindingAction, k)) == C.PAGE_COMMAND then try(SetBinding, k, C.GAME_COMMAND) end
  end
  local s = rec.shift
  if type(s) == "table" and s.key and str(try(GetBindingAction, s.key)) == C.GAME_COMMAND then
    if str(s.was) ~= "" then try(SetBinding, s.key, s.was) else try(SetBinding, s.key) end
  end
  rec.on, rec.moved, rec.shift = nil, nil, nil
  saveKeys()
  return "Your character key opens the game's window again."
end

-- The page's own key (nil: none), as the game's Key Bindings sets one: the keys the option moved stay the page's.
function C.setPageKey(key)
  if fight() then return FIGHT end
  if type(SetBinding) ~= "function" then return "This game won't let addons set keys: set Character panel in Key Bindings." end
  local rec, keep = C.keyRecord(), {}
  for _, k in ipairs(rec.on and rec.moved or {}) do keep[k] = true end
  local was = key and str(try(GetBindingAction, key)) or ""
  for _, k in ipairs(keysOf(C.PAGE_COMMAND)) do if not keep[k] then try(SetBinding, k) end end
  if key then try(SetBinding, key, C.PAGE_COMMAND) end
  saveKeys()
  if not key then return "No key of its own for this page now." end
  if was ~= "" and was ~= C.PAGE_COMMAND then return C.keyText(key) .. " was " .. actionName(was) .. ": it opens this page now." end
  return C.keyText(key) .. " opens this page."
end

local function say(line) if line and line ~= "" then ns.print(line) end end

function C.drawKeys()
  local b, o = C.keySpot, C.charKeyButton
  if b and not C.keyListening then
    local names = {}
    for _, k in ipairs(keysOf(C.PAGE_COMMAND)) do names[#names + 1] = C.keyText(k) end
    b:SetText(#names > 0 and table.concat(names, ", ") or "None")
  end
  if o then ui.setToggle(o, C.charKeyOn(), true) end
end

-- The spot has a key script only while it waits for a key: in the game an OnKeyDown script turns a frame's keyboard on
-- (EnableKeyboard), and a shown frame with it on takes every key, so with one always set the player's key bindings, and
-- Enter to chat, did nothing while the page was up.
function C.listenKey(on)
  local b = C.keySpot
  if not b then return end
  C.keyListening = on and true or false
  b:SetScript("OnKeyDown", C.keyListening and C.spotKeyDown or nil)
  try(b.EnableKeyboard, b, C.keyListening)
  if C.keyListening then
    if not fight() then try(b.SetPropagateKeyboardInput, b, false) end
    b:SetText("Press a key")
  else C.drawKeys() end
end

local function takeKey(key)
  C.listenKey(false)
  say(C.setPageKey(key))
  C.drawKeys()
end

-- a key while the spot waits for one (C.listenKey sets it then, and takes it away after)
function C.spotKeyDown(_, key)
  if not C.keyListening or LONE[key] then return end
  pcall(takeKey, key ~= "ESCAPE" and withMods(key) or nil)
end

function C.makeKeys(f)
  local o = ui.toggleIcon(f, 20, function(t) t:SetTexture("Interface\\Icons\\INV_Misc_Key_03") end,
    "Open this page with my character key",
    function()
      local rec = C.keyRecord()
      if rec.on then
        local s = type(rec.shift) == "table" and rec.shift.key
        return "On: " .. C.keyText(str((rec.moved or {})[1])) .. " opens this page"
          .. (s and (", " .. C.keyText(s) .. " the game's window") or "") .. ". Click: put them back."
      end
      local k = keysOf(C.GAME_COMMAND)[1]
      local s = k and shifted(k)
      return "Off. Click: your character key" .. (k and (" (" .. C.keyText(k) .. ")") or "") .. " opens this page, and the game's "
        .. "window moves to " .. (s and C.keyText(s) or "Shift and that key") .. " if that's free."
    end,
    function() say(C.setCharKey(not C.charKeyOn())) C.drawKeys() end)
  if o then o:SetPoint("TOPRIGHT", f, "TOPRIGHT", -100, -30) end
  C.charKeyButton = o
  local b = ui.button(f, 0, 0, 76, "None", function()
    if C.keyListening then return C.listenKey(false) end
    if fight() then return say(FIGHT) end
    C.listenKey(true)
  end)
  if not b then return end
  b:SetHeight(20)
  b:ClearAllPoints()
  b:SetPoint("TOPRIGHT", f, "TOPRIGHT", -128, -30)
  ui.tip(b, "This page's key", "Click, then press the key to open this page (with Shift, Ctrl or Alt if you like). "
    .. "Escape clears it. The game's Key Bindings has it too, under Fantasy Force.")
  -- no key script yet, and the keyboard off: C.listenKey sets both only while the spot waits for a key
  try(b.EnableKeyboard, b, false)
  b:HookScript("OnMouseDown", function(_, button)
    if C.keyListening and MOUSE[button] then pcall(takeKey, withMods(MOUSE[button])) end
  end)
  b.label = C.text(f, "body", 11, C.INK.quiet)
  b.label:SetPoint("RIGHT", b, "LEFT", -6, 0)
  b.label:SetText("Key")
  C.keySpot = b
  C.drawKeys()
end

C.keyWatch = x.newFrame("Frame", nil, UIParent)
if C.keyWatch then
  for _, ev in ipairs({ "UPDATE_BINDINGS", "PLAYER_REGEN_DISABLED" }) do pcall(C.keyWatch.RegisterEvent, C.keyWatch, ev) end
  C.keyWatch:SetScript("OnEvent", function(_, ev)
    if ev == "PLAYER_REGEN_DISABLED" and C.keyListening then C.listenKey(false) end
    C.drawKeys()
  end)
end

table.insert(C.hooks.make, function(f, page)
  C.makeKeys(f)
  C.sideTabs, C.tabPages = {}, {}
  for _, t in ipairs(C.TABS) do
    local b = C.sideTab(f, t)
    if b then
      C.sideTabs[#C.sideTabs + 1] = { key = t.key, button = b }
      if t.key ~= "character" then
        local p = C.makeTabPage(t.key, page)
        if C.PAGES[t.key] then C.hooked(C.listPage, p, C.PAGES[t.key])
        elseif t.key == "pvp" then C.hooked(C.makePvpPage, p) end
      end
    end
  end
  C.placeSideTabs()
end)

-- what changes a page: the game's own events for each; the shown page drawn again (the page's refresh)
C.tabWatch = x.newFrame("Frame", nil, UIParent)
if C.tabWatch then
  for _, ev in ipairs({ "UPDATE_FACTION", "SKILL_LINES_CHANGED", "CURRENCY_DISPLAY_UPDATE",
    "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "CHAT_MSG_SKILL", "CRITERIA_UPDATE" }) do
    pcall(C.tabWatch.RegisterEvent, C.tabWatch, ev)
  end
  C.tabWatch:SetScript("OnEvent", function(_, ev)
    if ev == "CRITERIA_UPDATE" and (not C.tab or C.tab() ~= "statistics") then return end
    if C.tab and C.tab() ~= "character" then C.refreshSoon() end
  end)
end

table.insert(C.hooks.refresh, function()
  C.placeSideTabs()
  local t = C.tabOf("character")
  local b = C.tabButton("character")
  if b then C.tabPicture(b, t) end
  C.applyTab()
end)
