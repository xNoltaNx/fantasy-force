-- FantasyForce: the character page's stats column, as the game's character window has it: its four small tabs at the
-- column's top (Stats, Sets, Titles, and Pet only with a pet), each a sheet in the column, the one picked kept per
-- character.
--   Stats: your best (CharPanel.lua's) or every stat the game's own sheet shows, in its order, your best wearing their
--   rank (Best | All, kept per character); while the game hides stats in a fight, the last values read.
-- Loaded after CharPanel.lua (ns.char), before CharTabs.lua. Only the game's own calls; nothing of the game's is
-- written, hooked or replaced. Plain Lua 5.1; API calls are guarded.

local _, ns = ...
if type(ns) ~= "table" or not ns.char or not ns.ff or not ns.ffx then return end
local C, ff, x = ns.char, ns.ff, ns.ffx
local ui = ff.ui
local try, str = ns.try, ns.str
local num = x.num
local type, pcall, ipairs, pairs, tostring, tonumber = type, pcall, ipairs, pairs, tostring, tonumber
local floor = math.floor

-- An atlas of the game's (Forever's own window art) where the client has it, else a file and its corner coordinates;
-- false when neither.
function C.atlas(t, name, file, coords)
  local info = type(C_Texture) == "table" and C_Texture.GetAtlasInfo and try(C_Texture.GetAtlasInfo, name)
  if info and t.SetAtlas and pcall(t.SetAtlas, t, name) then return true end
  if not file then return false end
  t:SetTexture(file)
  if coords then try(t.SetTexCoord, t, coords[1], coords[2], coords[3], coords[4]) end
  return true
end

-- ------------------------------------------------------------ the column tabs --
-- The game's own: its picture for each (your portrait for Stats, the character window's own tab art for Sets and
-- Titles, the paw for Pet) in its small-tab frame, the picked one lit.
local SIDEBAR = "Interface\\PaperDollInfoFrame\\PaperDollSidebarTabs"
C.COLUMNS = {
  { key = "stats", name = "Stats", portrait = true },
  { key = "sets", name = "Equipment sets", file = SIDEBAR, coords = { 0.015625, 0.53125, 0.46875, 0.60546875 } },
  { key = "titles", name = "Titles", file = SIDEBAR, coords = { 0.015625, 0.53125, 0.32421875, 0.4609375 } },
  { key = "pet", name = "Pet", atlas = "paw-icon", icon = "Interface\\Icons\\Ability_Hunter_BeastCall",
    has = function() return try(HasPetUI) and true or false end },
}
C.COL = { tab = 36, gap = 6, top = -10 }

function C.columnShown(key)
  for _, c in ipairs(C.COLUMNS) do
    if c.key == key then return not c.has or c.has() end
  end
  return false
end

function C.columnButton(key)
  for _, t in ipairs(C.columnTabs or {}) do if t.key == key then return t.button end end
  return nil
end

-- The column this character is on (FantasyForceDB.charPanel.columns; Stats, the first, keeps nothing).
function C.column()
  local s = C.settings()
  if type(s.columns) ~= "table" then s.columns = {} end
  local k = s.columns[x.readName()]
  if k and C.columnShown(k) then return k end
  return "stats"
end

function C.setColumn(key)
  if not C.columnShown(key) then key = "stats" end
  local s = C.settings()
  if type(s.columns) ~= "table" then s.columns = {} end
  s.columns[x.readName()] = key ~= "stats" and key or nil
  C.applyColumn()
  if not C.quiet then ff.panel.sound("IG_CHARACTER_INFO_TAB", 841) end
end

function C.columnTab(parent, c)
  local b = x.newFrame("CheckButton", nil, parent)
  if not b then return nil end
  local T = C.COL
  b:SetSize(T.tab, T.tab)
  b.icon = C.tex(b, "BACKGROUND", 0)
  b.icon:SetSize(T.tab - 4, T.tab - 4)
  b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
  if c.portrait then
    if type(SetPortraitTexture) == "function" then pcall(SetPortraitTexture, b.icon, "player") else ui.classTexture(b.icon, C.class()) end
    try(b.icon.SetTexCoord, b.icon, 0.109375, 0.890625, 0.09375, 0.90625)
  elseif c.atlas then
    C.atlas(b.icon, c.atlas, c.icon)
  else
    b.icon:SetTexture(c.file)
    try(b.icon.SetTexCoord, b.icon, c.coords[1], c.coords[2], c.coords[3], c.coords[4])
  end
  -- the game's small-tab frame (its atlas), or the item-slot frame the page's other pictures wear
  b.frame = C.tex(b, "BORDER", 0)
  if C.atlas(b.frame, "UI-Character-Info-StatTab") then
    b.frame:SetSize(T.tab + 8, T.tab + 8)
  else
    b.frame:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    b.frame:SetSize(T.tab * 1.62, T.tab * 1.62)
  end
  b.frame:SetPoint("CENTER", b, "CENTER", 0, -1)
  b.lit = C.tex(b, "OVERLAY", 0)
  if C.atlas(b.lit, "UI-Character-Info-StatTab-Selected") then
    b.lit:SetSize(T.tab + 8, T.tab + 8)
  else
    b.lit:SetTexture("Interface\\Buttons\\CheckButtonHilight")
    try(b.lit.SetBlendMode, b.lit, "ADD")
    b.lit:SetSize(T.tab, T.tab)
  end
  b.lit:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.lit:Hide()
  local hl = C.tex(b, "HIGHLIGHT", 0, "Interface\\Buttons\\ButtonHilight-Square", "ADD")
  hl:SetAllPoints(b.icon)
  b:SetScript("OnClick", function() C.setColumn(c.key) end)
  ui.tip(b, c.name)
  return b
end

-- The tabs centred along the column's top, the ones this client or character doesn't have left out.
function C.placeColumnTabs()
  local s, T = C.statsView, C.COL
  local shown = {}
  for _, t in ipairs(C.columnTabs) do
    if C.columnShown(t.key) then shown[#shown + 1] = t.button t.button:Show() else t.button:Hide() end
  end
  local w = #shown * T.tab + (#shown - 1) * T.gap
  local l = floor((s.w - w) / 2)
  for i, b in ipairs(shown) do
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", s, "TOPLEFT", l + (i - 1) * (T.tab + T.gap), T.top)
  end
end

function C.applyColumn()
  if not C.columnTabs then return end
  C.placeColumnTabs()
  local key = C.column()
  for _, t in ipairs(C.columnTabs) do
    local on = t.key == key
    t.button:SetChecked(on)
    if on then t.button.lit:Show() else t.button.lit:Hide() end
  end
  for k, sheet in pairs(C.sheets) do
    if k == key then sheet:Show() else sheet:Hide() end
  end
  C.applyStatsMode()
  local draw = C.sheetDraw[key]
  if draw then C.hooked(draw) end
end

-- --------------------------------------------------------------- Best | All --
-- Your best (as before), or all of them: two small choices on the title's line, kept per character.
function C.statsMode()
  local s = C.settings()
  if type(s.statsAll) ~= "table" then s.statsAll = {} end
  return s.statsAll[x.readName()] and "all" or "best"
end

function C.setStatsMode(mode)
  local s = C.settings()
  if type(s.statsAll) ~= "table" then s.statsAll = {} end
  s.statsAll[x.readName()] = mode == "all" or nil
  C.applyStatsMode()
end

function C.applyStatsMode()
  local all = C.statsMode() == "all"
  local s = C.statsView
  if all then s.body:Hide() C.allStats:Show() C.hooked(C.drawAllStats) else s.body:Show() C.allStats:Hide() end
  for mode, b in pairs(C.modeButtons) do ui.styleChoice(b, (mode == "all") == all) end
end

function C.makeModeButtons(s)
  C.modeButtons = {}
  local x0 = s.w - C.STATS.pad
  for _, m in ipairs({ { "all", "All", "Every stat the game's own character sheet shows, in its order, your best marked." },
    { "best", "Best", "Your best stats for your class and role, in order." } }) do
    local b = ui.choiceButton(s.sheet, 18)
    b.text:SetFontObject(C.font("body", 11))
    b.text:SetText(m[2])
    local w = num(try(b.text.GetStringWidth, b.text), 24) + 16
    b:SetWidth(w)
    x0 = x0 - w
    b:SetPoint("TOPLEFT", s, "TOPLEFT", x0, -14 + C.STATS.top)
    x0 = x0 - 2
    b:SetScript("OnClick", function() C.setStatsMode(m[1]) end)
    ui.tip(b, m[2], m[3])
    C.modeButtons[m[1]] = b
  end
end

-- ---------------------------------------------------------------- all stats --
-- The game's own sheet: its headings over the game's divider, each stat a line (name, value), your best with their
-- rank on a small gold medallion, the resistances on one line. It scrolls with the mouse wheel when it's longer than
-- the column.
local function pct(v) if v then return (string.format("%.2f", v):gsub("%.?0+$", "")) .. "%" end end
local function whole(v) if v then return tostring(math.floor(v + 0.5)) end end
local POWER = { MANA = "Mana", RAGE = "Rage", ENERGY = "Energy", FOCUS = "Focus" }
C.READ.health = function() return whole(tonumber((try(UnitHealthMax, "player")))) end
C.READ.power = function()
  local kind = select(2, try(UnitPowerType, "player"))
  return whole(tonumber((try(UnitPowerMax, "player", (try(UnitPowerType, "player")))))), POWER[kind]
end
C.READ.speed = function()
  local cur, run = try(GetUnitSpeed, "player")
  local v = tonumber(run) or tonumber(cur)
  if not v or v <= 0 then v = 7 end
  return string.format("%d%%", floor(v / 7 * 100 + 0.5))
end
local function dps(lo, hi, speed)
  lo, hi, speed = tonumber(lo), tonumber(hi), tonumber(speed)
  if not lo or not hi or not speed or speed <= 0 or hi <= 0 then return nil end
  return string.format("%.1f a sec", (lo + hi) / 2 / speed)
end
C.READ.mainhand = function()
  local lo, hi = try(UnitDamage, "player")
  return dps(lo, hi, (try(UnitAttackSpeed, "player")))
end
C.READ.offhand = function()
  local _, _, lo, hi = try(UnitDamage, "player")
  local _, speed = try(UnitAttackSpeed, "player")
  return dps(lo, hi, speed)
end
C.READ.ranged = function()
  local speed, lo, hi = try(UnitRangedDamage, "player")
  return dps(lo, hi, speed)
end
C.READ.armorpen = function() return pct(tonumber((try(GetArmorPenetration)))) end

C.ALL = { row = 15, head = 17, pad = 14 }
function C.makeAllStats(s)
  local a = x.newFrame("Frame", nil, s.sheet)
  a:SetPoint("TOPLEFT", s, "TOPLEFT", 0, C.STATS.top - 34)
  a:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 0, 8)
  try(a.SetClipsChildren, a, true)
  a.title = C.text(s.sheet, "heading", 18, C.INK.gold)
  a.title:SetPoint("TOPLEFT", s, "TOPLEFT", C.STATS.pad, -14 + C.STATS.top)
  a.content = x.newFrame("Frame", nil, a)
  a.content:SetPoint("TOPLEFT", a, "TOPLEFT", 0, 0)
  a.content:SetSize(s.w, 10)
  a.rows, a.heads, a.rules = {}, {}, {}
  a.offset = 0
  try(a.EnableMouseWheel, a, true)
  a:SetScript("OnMouseWheel", function(self, delta)
    local most = math.max(0, (self.length or 0) - num(try(self.GetHeight, self), 400))
    self.offset = math.max(0, math.min(most, self.offset - num(delta, 0) * 30))
    self.content:ClearAllPoints()
    self.content:SetPoint("TOPLEFT", self, "TOPLEFT", 0, self.offset)
  end)
  a:Hide()
  C.allStats = a
  -- the title shows only with All; it hides with the sheet
  a:SetScript("OnShow", function() a.title:Show() end)
  a:SetScript("OnHide", function() a.title:Hide() end)
  a.title:Hide()
end

local function allRow(a, i)
  local r = a.rows[i]
  if r then return r end
  local c = a.content
  r = {}
  r.stripe = C.tex(c, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
  r.stripe:SetVertexColor(1, 1, 1, C.INK.stripe[4])
  r.badge = C.tex(c, "ARTWORK", 0, "Interface\\Buttons\\GoldRing64")
  r.badge:SetSize(15, 15)
  r.num = C.text(c, "heading", 9, { 0.16, 0.09, 0.02 })
  r.num:SetPoint("CENTER", r.badge, "CENTER", 0, 0)
  r.num:SetJustifyH("CENTER")
  r.name = C.text(c, "body", 12, C.INK.text)
  r.value = C.text(c, "body", 12, C.INK.text)
  r.value:SetJustifyH("RIGHT")
  a.rows[i] = r
  return r
end

local function allHead(a, i)
  local h = a.heads[i]
  if h then return h end
  h = C.text(a.content, "heading", 12, C.INK.gold)
  h:SetJustifyH("CENTER")
  a.heads[i] = h
  local rule = C.tex(a.content, "ARTWORK", 0, "Interface\\DialogFrame\\UI-DialogBox-Divider")
  rule:SetTexCoord(0, 0.75, 0, 0.5)
  rule:SetHeight(10)
  rule:SetAlpha(0.6)
  a.rules[i] = rule
  return h
end

function C.drawAllStats()
  local a, s = C.allStats, C.statsView
  if not a then return end
  local D, P = ns.charData, C.ALL
  local class, role = C.class(), C.role()
  local hidden = C.statsHidden()
  a.title:SetText("All stats")
  local ranks = {}
  for i, key in ipairs((D.BEST_STATS[class] or {})[role] or {}) do ranks[key] = i end
  local y, n, hn = -2, 0, 0
  local w = s.w
  local function head(text)
    hn = hn + 1
    local h = allHead(a, hn)
    h:ClearAllPoints()
    h:SetPoint("TOP", a.content, "TOPLEFT", w / 2, y - 3)
    h:SetText(text)
    h:Show()
    local rule = a.rules[hn]
    rule:ClearAllPoints()
    rule:SetPoint("TOPLEFT", a.content, "TOPLEFT", 8, y - P.head + 2)
    rule:SetPoint("TOPRIGHT", a.content, "TOPLEFT", w - 8, y - P.head + 2)
    rule:Show()
    y = y - P.head - 4
  end
  local function line(name, value, rank, big)
    n = n + 1
    local r = allRow(a, n)
    local h = big and 26 or P.row
    r.stripe:ClearAllPoints()
    r.stripe:SetPoint("TOPLEFT", a.content, "TOPLEFT", 8, y)
    r.stripe:SetSize(w - 16, h)
    if n % 2 == 0 and not big then r.stripe:Show() else r.stripe:Hide() end
    r.badge:ClearAllPoints()
    r.badge:SetPoint("LEFT", a.content, "TOPLEFT", P.pad - 2, y - h / 2)
    if rank then r.num:SetText(tostring(rank)) r.badge:Show() r.num:Show() else r.badge:Hide() r.num:Hide() end
    r.name:ClearAllPoints()
    r.value:ClearAllPoints()
    if big then
      r.name:SetText("")
      r.value:SetFontObject(C.font("heading", 22))
      r.value:SetPoint("TOP", a.content, "TOPLEFT", w / 2, y)
      r.value:SetJustifyH("CENTER")
      r.value:SetTextColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3])
    else
      r.name:SetText(name)
      r.name:SetPoint("LEFT", a.content, "TOPLEFT", P.pad + 18, y - h / 2)
      r.value:SetFontObject(C.font("body", 12))
      r.value:SetJustifyH("RIGHT")
      r.value:SetPoint("RIGHT", a.content, "TOPLEFT", w - P.pad, y - h / 2)
      local c = rank and C.INK.gold or C.INK.text
      r.value:SetTextColor(c[1], c[2], c[3])
    end
    r.value:SetText(value or "")
    r.name:Show()
    r.value:Show()
    y = y - h
  end
  -- the item level, large, as the game's sheet opens
  head("Item Level")
  local avg, equipped = try(GetAverageItemLevel)
  local il = tonumber(equipped) or tonumber(avg)
  if not il then
    local sum, cnt = 0, 0
    for _, r in ipairs(C.gear()) do
      if r.item and r.item.level and r.key ~= "ranged" and not r.def.look then sum, cnt = sum + r.item.level, cnt + 1 end
    end
    il = cnt > 0 and sum / cnt or nil
  end
  line(nil, il and tostring(floor(il + 0.5)) or "", nil, true)
  for _, group in ipairs(D.ALL_STATS) do
    local shown = {}
    for _, key in ipairs(group.rows) do
      local v = C.readStat(key, role, hidden)
      local zero = v == nil or v == "0" or v == "0%"
      if v ~= nil and not (zero and D.ALL_HIDE_ZERO[key]) then shown[#shown + 1] = { key, v } end
    end
    if #shown > 0 then
      head(group.head)
      for _, kv in ipairs(shown) do
        local name = D.STAT_NAMES[kv[1]] or kv[1]
        if kv[1] == "power" then
          local ok, _, kind = pcall(C.READ.power)
          if ok and kind then name = kind end
        end
        line(name, kv[2], ranks[kv[1]])
      end
    end
  end
  -- the resistances, one line
  head("Resistances")
  local parts = {}
  for _, r in ipairs(D.RESISTANCES) do
    local _, total = try(UnitResistance, "player", r[1])
    if C.secret(total) then total = nil end
    local kept = "resist" .. r[1]
    if tonumber(total) then C.lastStat[kept] = floor(total + 0.5) end
    parts[#parts + 1] = r[2] .. " " .. tostring(C.lastStat[kept] or 0)
  end
  if not a.resist then
    a.resist = C.text(a.content, "body", 11, C.INK.text)
    a.resist:SetJustifyH("CENTER")
  end
  a.resist:ClearAllPoints()
  a.resist:SetPoint("TOP", a.content, "TOPLEFT", w / 2, y - 2)
  a.resist:SetText(table.concat(parts, "  \194\183  "))
  y = y - 18
  for i = n + 1, #a.rows do
    local r = a.rows[i]
    for _, t in ipairs({ r.stripe, r.badge, r.num, r.name, r.value }) do t:Hide() end
  end
  for i = hn + 1, #a.heads do a.heads[i]:Hide() a.rules[i]:Hide() end
  a.length = -y + 4
  a.content:SetHeight(a.length)
end

-- ------------------------------------------------------------------ the sheets --
C.sheetDraw = {}

table.insert(C.hooks.make, function(f, page)
  local s = C.statsView
  C.sheets = { stats = s.sheet }
  for _, key in ipairs({ "sets", "titles", "pet" }) do
    local sh = x.newFrame("Frame", nil, s)
    sh:SetAllPoints(s)
    sh:Hide()
    C.sheets[key] = sh
  end
  C.columnTabs = {}
  for _, c in ipairs(C.COLUMNS) do
    local b = C.columnTab(s, c)
    if b then C.columnTabs[#C.columnTabs + 1] = { key = c.key, button = b } end
  end
  C.makeModeButtons(s)
  C.makeAllStats(s)
  for _, fn in ipairs(C.sheetMakers or {}) do C.hooked(fn, s) end
end)

table.insert(C.hooks.refresh, function()
  C.applyColumn()
end)

-- what changes the column: a pet coming or going
C.sheetWatch = x.newFrame("Frame", nil, UIParent)
if C.sheetWatch then
  for _, ev in ipairs({ "UNIT_PET", "PET_UI_UPDATE" }) do pcall(C.sheetWatch.RegisterEvent, C.sheetWatch, ev) end
  C.sheetWatch:SetScript("OnEvent", function() C.refreshSoon() end)
end
