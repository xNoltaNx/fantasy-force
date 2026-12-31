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
  { key = "sets", name = "Equipment sets", file = SIDEBAR, coords = { 0.015625, 0.53125, 0.46875, 0.60546875 },
    has = function() return C.setsReady() end },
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
  if key ~= "sets" then C.hideSetLayers() end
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
    b:SetPoint("TOPLEFT", s, "TOPLEFT", x0, -10 + C.STATS.top)
    x0 = x0 - 2
    b:SetScript("OnClick", function() C.setStatsMode(m[1]) end)
    ui.tip(b, m[2], m[3])
    C.modeButtons[m[1]] = b
  end
end

-- ---------------------------------------------------------------- all stats --
-- The game's own sheet: its headings over the game's divider, each stat a line (name, value), your best with their
-- rank on a small enamel crest, the resistances on one line. It scrolls with the mouse wheel when it's longer than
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
  return string.format("%.1f DPS", (lo + hi) / 2 / speed)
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

-- (rows 14.1 and the item level 24: a mage's whole sheet fits with the gear score, Haste and Defense in, as Forever's
-- reads give them [ST])
C.ALL = { row = 14.1, level = 24, head = 17, pad = 14 }
function C.makeAllStats(s)
  local a = x.newFrame("Frame", nil, s.sheet)
  local top = C.STATS.top - 36
  a:SetPoint("TOPLEFT", s, "TOPLEFT", 0, top)
  a:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 0, C.INNER)
  a.view = s.h + top - C.INNER
  a.title = C.text(s.sheet, "heading", 18, C.INK.gold)
  a.title:SetPoint("TOPLEFT", s, "TOPLEFT", C.STATS.pad, -10 + C.STATS.top)
  a.content = x.newFrame("Frame", nil, a)
  a.content:SetSize(s.w, 10)
  C.scrolls(a, a.content)
  a.rows, a.heads, a.rules = {}, {}, {}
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
  r.hit = x.newFrame("Frame", nil, c)
  r.hit:EnableMouse(true)
  r.hit:SetScript("OnEnter", function(self)
    if self.statKey == "sp" then pcall(C.spTip, self)
    elseif self.statKey == "gearscore" then pcall(C.scoreTip, self, "ANCHOR_LEFT") end
  end)
  r.hit:SetScript("OnLeave", x.hideTooltip)
  r.hit:Hide()
  r.stripe = C.tex(c, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
  r.stripe:SetVertexColor(1, 1, 1, C.INK.stripe[4])
  C.rankBadge(r, c, 15)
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
    y = y - P.head - 2
  end
  local function line(name, value, rank, big, key)
    n = n + 1
    local r = allRow(a, n)
    local h = big and P.level or P.row
    r.stripe:ClearAllPoints()
    r.stripe:SetPoint("TOPLEFT", a.content, "TOPLEFT", 8, y)
    r.stripe:SetSize(w - 16, h)
    if n % 2 == 0 and not big then r.stripe:Show() else r.stripe:Hide() end
    if (key == "sp" or key == "gearscore") and not big then
      r.hit.statKey = key
      r.hit:ClearAllPoints()
      r.hit:SetPoint("TOPLEFT", a.content, "TOPLEFT", 8, y)
      r.hit:SetSize(w - 16, h)
      r.hit:Show()
    else
      r.hit.statKey = nil
      r.hit:Hide()
    end
    r.badge:ClearAllPoints()
    r.badge:SetPoint("LEFT", a.content, "TOPLEFT", P.pad - 2, y - h / 2)
    C.showRank(r, rank)
    r.name:ClearAllPoints()
    r.value:ClearAllPoints()
    if big then
      r.name:SetText("")
      r.value:SetFontObject(C.font("heading", 22))
      r.value:SetPoint("TOP", a.content, "TOPLEFT", w / 2, y)
      r.value:SetJustifyH("CENTER")
      r.value:SetTextColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3])
    else
      r.value:SetFontObject(C.font("body", 12))
      r.value:SetJustifyH("RIGHT")
      r.value:SetPoint("RIGHT", a.content, "TOPLEFT", w - P.pad, y - h / 2)
      r.value:SetText(value or "")
      local c = rank and C.INK.gold or C.INK.text
      r.value:SetTextColor(c[1], c[2], c[3])
      local vw = (value and value ~= "") and (num(try(r.value.GetStringWidth, r.value), 0) + 6) or 0
      r.name:SetJustifyH("LEFT")
      try(r.name.SetWordWrap, r.name, false)
      r.name:SetWidth(math.max(36, w - (P.pad + 18) - P.pad - vw))
      r.name:SetText(name)
      r.name:SetPoint("LEFT", a.content, "TOPLEFT", P.pad + 18, y - h / 2)
    end
    if big then r.value:SetText(value or "") end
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
  -- the gear score under it, in its own colour; the hover the hero's card has
  local gs = C.readScore()
  if gs then
    line("Gear Score", tostring(gs.total), nil, nil, "gearscore")
    local r, g, b = C.gearScoreColor(gs.total)
    a.rows[n].value:SetTextColor(ui.legible(r, g, b, C.INK.side))
  end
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
        line(name, kv[2], ranks[kv[1]], nil, kv[1])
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
    -- inside the column's margin, on two lines when one won't fit
    a.resist = C.text(a.content, "body", 11, C.INK.text)
    a.resist:SetJustifyH("CENTER")
    a.resist:SetWidth(w - 2 * P.pad)
  end
  a.resist:ClearAllPoints()
  a.resist:SetPoint("TOP", a.content, "TOPLEFT", w / 2, y - 2)
  a.resist:SetText(table.concat(parts, "  \194\183  "))
  y = y - 4 - num(try(a.resist.GetStringHeight, a.resist), 14)
  for i = n + 1, #a.rows do
    local r = a.rows[i]
    for _, t in ipairs({ r.stripe, r.name, r.value }) do t:Hide() end
    r.hit.statKey = nil
    r.hit:Hide()
    C.showRank(r, nil)
  end
  local tt = GameTooltip
  if tt then
    for i = 1, n do
      local h = a.rows[i].hit
      if h and h.statKey == "sp" and try(tt.IsOwned, tt, h) then pcall(C.spTip, h) break end
      if h and h.statKey == "gearscore" and try(tt.IsOwned, tt, h) then pcall(C.scoreTip, h, "ANCHOR_LEFT") break end
    end
  end
  for i = hn + 1, #a.heads do a.heads[i]:Hide() a.rules[i]:Hide() end
  a.content.length = -y + 4
  a.content:SetHeight(a.content.length)
  a.scrollTo(a.offset)
end

-- ------------------------------------------------------------------- the sets --
-- The game's own Equipment Manager (C_EquipmentSet), shared with its window: each set its icon, its name and what it
-- needs (Worn, so many in your bags, so many missing); a click picks one, a double-click puts it on; Equip and Save
-- (asked first) for the picked one, as the game's pane has them, both waiting while it's worn; New set and the picked
-- set's cog open the set card (the game's: a name and an icon picker; Delete, asked first, for an old set). A set drags
-- to the action bars. In a fight the armour can't change: the weapons go on at once (EquipItemByName, as the game's
-- /equip), the rest when the fight ends.
-- listTop: where the list starts, under the title and Equip and Save (from the column's tabs, as C.STATS.top)
-- The set card's With this set: its choices withX in from its labels, a row each withRow high; withFoot: where its
-- scrolling ends, above Save.
C.SETS = { listTop = -72, row = 44, icon = 32, pad = 12, cell = 30, cellGap = 4, across = 6, icons = 24, withX = 50,
  withRow = 21, withFoot = 40 }
C.sheetDraw, C.sheetMakers = C.sheetDraw or {}, C.sheetMakers or {}
local SET_WEAPONS = { 16, 17, 18 }
-- the icon picker's own, after your gear's, where the client hasn't the game's icon lists (GetMacroIcons)
local SET_ICONS = { "INV_Chest_Cloth_17", "INV_Staff_08", "Spell_Fire_FlameBolt", "Spell_Frost_FrostBolt02",
  "Spell_Arcane_Blast", "Spell_Holy_MagicalSentry", "Spell_Nature_Polymorph", "Spell_Shadow_ShadowBolt",
  "INV_Shield_06", "INV_Sword_27", "Ability_Warrior_DefensiveStance", "Ability_Rogue_Ambush", "INV_Misc_Book_09",
  "INV_Misc_Bag_10", "INV_Misc_Gem_Pearl_04", "INV_Fishingpole_02", "Trade_Engraving", "INV_Misc_Head_Dragon_01",
  "Ability_Mount_Raptor", "INV_Misc_Rune_01", "Spell_Nature_HealingTouch", "INV_Helmet_08", "Ability_Hunter_SniperShot",
  "INV_Misc_QuestionMark" }

function C.setsReady()
  local E = C_EquipmentSet
  if type(E) ~= "table" or type(E.GetEquipmentSetIDs) ~= "function" then return false end
  if type(E.CanUseEquipmentSets) == "function" and try(E.CanUseEquipmentSets) == false then return false end
  return true
end

-- Every set as the game lists it: { id, key, name, icon, worn, items, bags, missing }.
function C.equipmentSets()
  local out = {}
  if not C.setsReady() then return out end
  for _, id in ipairs(try(C_EquipmentSet.GetEquipmentSetIDs) or {}) do
    if not C.secret(id) then
      local name, icon, setID, worn, n, on, bags, lost = try(C_EquipmentSet.GetEquipmentSetInfo, id)
      if name and not C.secret(name) then
        local sid = (not C.secret(setID) and tonumber(setID)) or id
        out[#out + 1] = { id = sid, key = sid, name = name, icon = (not C.secret(icon)) and icon or nil,
          worn = (not C.secret(worn)) and worn and true or false, items = num(n, 0), on = num(on, 0),
          bags = num(bags, 0), missing = num(lost, 0) }
      end
    end
  end
  return out
end

-- A set as the game has it now, if it's still the one by that name: { id, name, icon }; else nil.
local function sameSet(kept)
  local id = type(kept) == "table" and tonumber(kept.id)
  if not id or not C.setsReady() then return nil end
  local name, icon = try(C_EquipmentSet.GetEquipmentSetInfo, id)
  if name == nil or C.secret(name) or name ~= kept.name then return nil end
  return { id = id, name = name, icon = icon }
end

-- The set you're in, which is not the same question as "is its gear on": two sets can hold the same gear, and a wand
-- swapped by hand doesn't take you out of one. The last set chosen (put on, saved or made) is kept through a /reload:
-- FantasyForceCharDB.activeSet = { id, name }. id nil: none. The Mounted set going on or off by itself chooses nothing.
function C.chooseSet(id)
  id = tonumber(id)
  C.lastSet = id
  if id ~= nil and C.isMountSwap(id) then return end
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if id == nil then FantasyForceCharDB.activeSet = nil return end
  local name = C.setsReady() and try(C_EquipmentSet.GetEquipmentSetInfo, id) or nil
  if name == nil or C.secret(name) then return end
  FantasyForceCharDB.activeSet = { id = id, name = name }
end
function C.chosenSet() return sameSet(type(FantasyForceCharDB) == "table" and FantasyForceCharDB.activeSet or nil) end

-- The set you're in (as C.equipmentSets gives it), or nil. Never one tied to talents that aren't on (nor on their way).
-- The chosen one, while any of its pieces is on; else, of those whose gear is all on: the one tied to your talents, the
-- one whose look is on, the first. Riding, with the chosen set's gear off for it: the Mounted set.
function C.activeSet()
  local kept, group = C.chosenSet(), C.switching or C.activeTalents()
  local chosen, mounted, byTalents, byLook, first
  local ride = C.mountSwapped() and C.mountedSet() or nil
  local look = C.activeOutfit()
  for _, s in ipairs(C.equipmentSets()) do
    local mine = kept ~= nil and s.id == kept.id
    if s.worn or (mine and s.on > 0) then
      local tie = C.setTalents(s.id)
      if not tie or tie.group == group then
        if mine then chosen = s end
        if s.worn then
          if ride and s.id == ride.id then mounted = s end
          if tie then byTalents = byTalents or s end
          if look ~= nil and not byLook then
            local l = C.setLook(s.id)
            if l and l.outfit == look then byLook = s end
          end
          first = first or s
        end
      end
    end
  end
  if chosen and (chosen.worn or not mounted) then return chosen end
  return mounted or byTalents or byLook or first
end

-- How many of the active set's pieces aren't on (0: all of it is).
function C.changedPieces(set) return set.worn and 0 or math.max(1, set.items - set.on) end

-- The active set, only while all of it is on: what gear may go back to as a whole. Nil with a piece changed by hand:
-- then what was worn comes back slot by slot, so the change isn't undone.
function C.wornSet()
  local s = C.activeSet()
  return s and s.worn and s or nil
end
ff.wornSet = function() return C.wornSet() end
ff.activeSet = function() return C.activeSet() end
ff.chooseSet = function(id) return C.chooseSet(id) end

-- A yes or no of the game's: true, false, or nil when it can't be told (no such call, an error, a secret value).
local function told(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if not ok or C.secret(v) then return nil end
  return v and true or false
end

-- What a slot wears: an item id, 0 for nothing, nil when the game won't say.
local function wornItem(slot)
  if type(GetInventoryItemID) ~= "function" then return nil end
  local ok, v = pcall(GetInventoryItemID, "player", slot)
  if not ok or C.secret(v) then return nil end
  return tonumber(v) or 0
end

-- What a set puts in each slot it has a say in: { [slot] = item id, or 0 for a slot it empties }.
local function setItems(id)
  local out = {}
  local ids = try(C_EquipmentSet.GetItemIDs, id)
  if C.secret(ids) or type(ids) ~= "table" then return out end
  local skip = type(C_EquipmentSet.GetIgnoredSlots) == "function" and try(C_EquipmentSet.GetIgnoredSlots, id) or nil
  if C.secret(skip) or type(skip) ~= "table" then skip = {} end
  for slot = 1, 19 do
    local v, ignored = ids[slot], skip[slot]
    if C.secret(v) then v = nil end
    if C.secret(ignored) then ignored = nil end
    v = tonumber(v)
    if ignored ~= true then
      if v and v > 1 then out[slot] = v elseif v == 0 or ignored == false then out[slot] = 0 end
    end
  end
  return out
end

local function inFight() return (told(InCombatLockdown) or told(UnitAffectingCombat, "player")) and true or false end
local function lockedDown() return told(InCombatLockdown) and true or false end

-- In a cast or a channel (a secret one counts): the game changes no set then.
local function casting()
  local function on(fn)
    if type(fn) ~= "function" then return false end
    local ok, v = pcall(fn, "player")
    return ok and (C.secret(v) or v ~= nil)
  end
  return on(UnitCastingInfo) or on(UnitChannelInfo)
end

-- --------------------------------------------------------------- gear that waits --
-- What keeps the game from changing gear now, or nil when it can: "fight" and "dead" end with an event of the game's,
-- "busy" (a cast, or a fight whose lockdown is over a moment before the fight itself) is looked at again soon. The one
-- check for everything here that changes gear by itself: a set picked in a fight, the Mounted set, and Fishing Mode's
-- way back to the combat gear (ns.ff.swapBlock).
local SWAP = { tries = 3, again = 1, busy = 0.5 }
function C.swapBlock()
  if lockedDown() then return "fight" end
  if told(UnitIsDeadOrGhost, "player") then return "dead" end
  if inFight() or casting() then return "busy" end
  return nil
end
ff.swapBlock = function() return C.swapBlock() end

-- What waits for that: { waiting = function() -> bool, go = function() }, in turn. FishingMode.lua adds its own.
ff.swapWaits = type(ff.swapWaits) == "table" and ff.swapWaits or {}
local swapTimer = false
local function swapsAgain(sec)
  if swapTimer then return end
  swapTimer = true
  ns.after(sec, function() swapTimer = false pcall(C.syncSwaps) end)
end
local function anyWaits()
  for _, w in ipairs(ff.swapWaits) do
    local ok, on = pcall(w.waiting)
    if ok and on then return true end
  end
  return false
end
-- Puts on what waits, once it can be; ev: one of the game's events brought us here (risen, the game may say dead a
-- moment longer).
function C.syncSwaps(ev)
  if not anyWaits() then return end
  if C.swapBlock() == nil then
    for _, w in ipairs(ff.swapWaits) do
      local ok, on = pcall(w.waiting)
      if ok and on and C.swapBlock() == nil then pcall(w.go) end
    end
    if not anyWaits() then return end
  end
  local why = C.swapBlock()
  if why == "busy" then swapsAgain(SWAP.busy)
  elseif why == nil or (ev and why == "dead") then swapsAgain(SWAP.again) end
end
ff.syncSwaps = function() return C.syncSwaps() end

-- ----------------------------------------------- a set whose talents can't change --
-- The Director, 23 Dec: "let's not allow an equip set change when talents are involved and you can't change talents.
-- Like on a mount or in combat etc." A set tied to talents that aren't on goes on whole (gear, look and talents) or not
-- at all. One with none tied, or tied to the talents you're in, is never held back here. Every way in asks
-- C.talentSwitchBlock first; a secure macro armed before a fight or a mount asks the game itself (C.talentCond).

-- Whether putting a set on has talents to change: its own aren't on, nor on their way.
function C.needsTalentSwitch(id)
  local t = C.setTalents(id)
  return t ~= nil and t.group ~= C.activeTalents() and t.group ~= C.switching
end

-- What keeps talents from changing now, or nil when they can.
function C.talentBlock(ignoreSwitching)
  if inFight() then return "fight" end
  if told(UnitIsDeadOrGhost, "player") then return "dead" end
  if told(UnitIsFeignDeath, "player") then return "feign" end
  if told(UnitOnTaxi, "player") then return "taxi" end -- before mounted: the game may say both there
  if told(UnitInVehicle, "player") then return "vehicle" end
  if told(IsMounted) then return "mounted" end
  if told(IsFlying) then return "flying" end
  if told(IsFalling) then return "falling" end
  if not ignoreSwitching and C.switching ~= nil then return "switching" end
  if casting() then return "casting" end
  if type(GetUnitSpeed) == "function" then
    local spd = try(GetUnitSpeed, "player")
    if not C.secret(spd) and type(spd) == "number" and spd > 0 then return "moving" end
  end
  if (type(HasFullControl) == "function" and try(HasFullControl) == false)
    or told(UnitIsCharmed, "player") or told(UnitIsPossessed, "player") then
    return "control"
  end
  local canFn = (type(C_SpecializationInfo) == "table" and C_SpecializationInfo.CanPlayerUseTalentSpecUI)
    or CanPlayerUseTalentSpecUI
    or (type(C_SpecializationInfo) == "table" and C_SpecializationInfo.CanPlayerUseTalentUI)
  if type(canFn) == "function" then
    local ok, can, err = pcall(canFn)
    if ok and not C.secret(can) and can == false then
      local detail = (not C.secret(err) and type(err) == "string" and err ~= "") and err:gsub("%.+$", "") or nil
      return "locked", detail
    end
  end
  if type(C_ClassTalents) == "table" and type(C_ClassTalents.CanChangeTalentSpecs) == "function" then
    local ok, can, err = pcall(C_ClassTalents.CanChangeTalentSpecs)
    if ok and not C.secret(can) and can == false then
      local detail = (not C.secret(err) and type(err) == "string" and err ~= "") and err:gsub("%.+$", "") or nil
      return "locked", detail
    end
  end
  return nil
end

local TALENT_BLOCKED = {
  fight = "in combat (talents can't change during a fight).",
  dead = "while dead (talents can't change).",
  feign = "while feigning death (stand up so talents can change).",
  taxi = "on a flight path (talents can't change).",
  vehicle = "in a vehicle (exit first so talents can change).",
  mounted = "while mounted (dismount first so talents can change).",
  flying = "while flying (land first so talents can change).",
  falling = "while falling (talents can't change).",
  switching = "while switching talents (wait for your spec cast to finish).",
  casting = "while casting (wait for your cast to finish).",
  moving = "while moving (stand still so talents can change).",
  control = "while unable to act (talents can't change).",
  locked = "right now (talents can't change here).",
}
-- Why a set can't go on now, and the line that says so; nil when it can.
function C.talentSwitchBlock(id)
  if not C.needsTalentSwitch(id) then return nil end
  local why, detail = C.talentBlock()
  if not why then return nil end
  local name = try(C_EquipmentSet.GetEquipmentSetInfo, id)
  if C.secret(name) or type(name) ~= "string" or name == "" then name = "that set" end
  local tail = (why == "locked" and detail) and ("right now (" .. detail .. ").") or TALENT_BLOCKED[why]
  return why, "Can't switch to " .. name .. " " .. tail
end

-- The same as macro conditions, for a set whose talents aren't on (nil: none needed): the game reads them as the macro
-- runs, so one armed on foot still does nothing in a fight or a saddle. @player: without it, dead is your target's,
-- and a corpse targeted would keep the gear off while the talents switched.
local TALENT_COND = "@player,nocombat,nomounted,noflying,nodead,novehicleui,nochanneling"
function C.talentCond(id)
  local t = C.setTalents(id)
  return t ~= nil and t.group ~= C.activeTalents() and TALENT_COND or nil
end

-- One line to the player: by the hero's foot with the page open, else in the chat frame.
local function tellPlayer(text)
  if C.noteView and C.frame and C.frame:IsVisible() then C.say(nil, text) else ns.print(text) end
end

-- For the RP pie and Fishing Mode.
ff.needsTalentSwitch = function(id) return C.needsTalentSwitch(id) end
ff.talentBlock = function() return C.talentBlock() end
ff.talentSwitchBlock = function(id) return C.talentSwitchBlock(id) end
ff.talentCond = function(id) return C.talentCond(id) end

-- A set to go on as soon as the game lets it (the RP pie's, picked where it couldn't). Never one held back for its
-- talents: that one is picked again.
function C.wearLater(id)
  if id == nil or not C.setsReady() or C.talentSwitchBlock(id) then return end
  C.pendingSet, C.pendingTries = id, 0
  C.syncSwaps()
  C.drawSetsSoon()
end
ff.wearLater = function(id) return C.wearLater(id) end

-- A set that waited is looked at again a moment after it was put on: with items of it still in the bags and no word
-- from the game that it's on (EQUIPMENT_SWAP_FINISHED clears C.swapOn), it waits again, a few times.
function C.checkWorn(id, tries)
  C.swapOn = id
  ns.after(SWAP.again, function()
    if C.swapOn ~= id or C.pendingSet ~= nil then return end
    C.swapOn = nil
    local left = select(7, try(C_EquipmentSet.GetEquipmentSetInfo, id))
    if C.secret(left) or num(left, 0) <= 0 or tries >= SWAP.tries then return end
    C.pendingSet, C.pendingTries = id, tries
    C.syncSwaps()
  end)
end
ff.checkWorn = function(id) return C.checkWorn(id, 1) end

table.insert(ff.swapWaits, {
  waiting = function() return C.pendingSet ~= nil end,
  go = function() C.equipSet(C.pendingSet, (C.pendingTries or 0) + 1) end,
})

-- Puts a set on, its tied talents and look with it (C.applySetTalents, C.applySetLook; what they say, one line by the
-- hero's foot). In a fight: its weapons now, the rest when the fight ends; dead or in a cast: once that's over
-- (C.pendingSet). tries: which go this is, for a set that waited; nil for one picked now. A set whose talents can't
-- change now: nothing of it goes on or waits, one line says why, and it returns false.
function C.equipSet(id, tries)
  if not C.setsReady() or id == nil then return end
  local why, msg = C.talentSwitchBlock(id)
  if why then
    -- one that waited (your talents changed since) waits no more
    if tonumber(C.pendingSet) == tonumber(id) then C.pendingSet, C.pendingTries = nil, nil end
    tellPlayer(msg)
    C.drawSetsSoon()
    return false
  end
  C.mountPicked(id)
  C.swapOn = nil
  local didSwap = false
  if C.swapBlock() ~= nil then
    if inFight() then
      local items = setItems(id)
      for _, slot in ipairs(SET_WEAPONS) do
        local want = items[slot]
        local cur = wornItem(slot)
        if want and want > 1 and cur ~= want then try(EquipItemByName, want, slot) end
      end
    end
    C.pendingSet, C.pendingTries = id, tries and tries - 1 or 0
    C.syncSwaps()
  else
    C.pendingSet, C.pendingTries = nil, nil
    if tries then C.checkWorn(id, tries) end
    -- what's worn till now is kept before the new set is the one you're in
    if type(C.recordCombatState) == "function" then
      pcall(C.recordCombatState)
    end
    if ns.fishingMode and type(ns.fishingMode.recordCombatState) == "function" then
      pcall(ns.fishingMode.recordCombatState)
    end
    C.chooseSet(id)
    try(C_EquipmentSet.UseEquipmentSet, id)
    didSwap = true
    C.onSetEquipped(id)
  end
  local line = C.applySetTalents(id, didSwap and { afterSwap = true } or nil)
  local look = C.pendingSet == nil and C.lookHint(id, tries == nil) or nil
  if look then line = line and (line .. " " .. look) or look end
  if line then C.say(nil, line) end
  C.drawSetsSoon()
end

-- Only Equip's secure click can change a look. A set put on any other way (a double-click, the hero's radial, one that
-- waited for a fight) with its tied look not on: one line saying so, the set left picked so Equip is lit. pick: the
-- player chose it just now.
function C.lookHint(id, pick)
  local look = C.setLook(id)
  if not look or look.outfit == C.activeOutfit() then return nil end
  local S = C.setsSheet
  if not S then return nil end
  if pick then S.selected = tonumber(id) end
  return S:IsVisible() and "Press Equip for its look." or "Press Equip in Sets for its look."
end

-- ------------------------------------------------------------ talents with a set --
-- Forever's dual spec, as its own talent frame has it (Blizzard_PlayerSpells/Camelot): two groups of talents, one
-- active, switched by C_SpecializationInfo.SetActiveSpecGroup (a short cast, never in a fight; Forever has no loadouts
-- and no /usetalents). A set may have one tied to it (the Director, 17 Dec: "can we tie talent's to gear sets too? so
-- we swap talents and gear?"), kept for the character beside the set: FantasyForceCharDB.setTalents[set id] =
-- { name = the set's name, group }. Putting the set on, from the page, the radial or the RP pie (ns.ff.applySetTalents),
-- switches them too; where talents can't change, the set doesn't go on (C.talentSwitchBlock).

-- Whether this client has the calls (GetNumSpecGroups and C_SpecializationInfo's active group, read and set).
function C.talentsReady()
  local S = C_SpecializationInfo
  return type(GetNumSpecGroups) == "function" and type(S) == "table" and type(S.GetActiveSpecGroup) == "function"
    and type(S.SetActiveSpecGroup) == "function"
end
function C.talentGroups() return C.talentsReady() and num(try(GetNumSpecGroups), 0) or 0 end
function C.activeTalents() return C.talentsReady() and tonumber(try(C_SpecializationInfo.GetActiveSpecGroup)) or nil end

-- A group's points in each tree, as the talent frame's tree headers read them: { { name, spent } } in the trees'
-- order; nil when the client won't say.
function C.talentTrees(group)
  local S, T = C_SpecializationInfo, C_Traits
  if type(S) ~= "table" or type(T) ~= "table" or type(S.GetCombatConfigIDForSpecGroup) ~= "function" then return nil end
  local cfg = try(S.GetCombatConfigIDForSpecGroup, group)
  local info = cfg and try(T.GetConfigInfo, cfg)
  local tree = type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs[1]
  if not tree then return nil end
  local shown = try(T.GetGroupDisplayInfoByTreeID, tree)
  if type(shown) ~= "table" or #shown == 0 then return nil end
  local list, ids = {}, {}
  for i, d in ipairs(shown) do list[i] = d end
  table.sort(list, function(a, b) return num(a.orderIndex, 0) < num(b.orderIndex, 0) end)
  for i, d in ipairs(list) do ids[i] = d.groupID end
  local spent = {}
  for _, g in ipairs(try(T.GetGroupCurrencyInfo, cfg, ids) or {}) do
    local c = type(g) == "table" and type(g.currencyInfos) == "table" and g.currencyInfos[1]
    if c then spent[g.traitNodeGroupID] = num(c.spent, 0) end
  end
  local out = {}
  for i, d in ipairs(list) do out[i] = { name = str(d.displayName), spent = spent[d.groupID] or 0 } end
  return out
end

-- A group as players say it: the tree it's deepest in, and its points ("Arcane 32/16/3"); none spent (or the client
-- won't say): the game's own name for it.
function C.talentLabel(group)
  local trees = C.talentTrees(group)
  if trees then
    local top, pts, total = nil, {}, 0
    for i, t in ipairs(trees) do
      pts[i] = tostring(t.spent)
      total = total + t.spent
      if not top or t.spent > top.spent then top = t end
    end
    if total > 0 then return top.name .. " " .. table.concat(pts, "/") end
  end
  local own = group == 1 and DUAL_SPEC_PRIMARY or DUAL_SPEC_SECONDARY
  return (type(own) == "string" and own ~= "") and own or ("Talents " .. tostring(group))
end

local function ties()
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if type(FantasyForceCharDB.setTalents) ~= "table" then FantasyForceCharDB.setTalents = {} end
  return FantasyForceCharDB.setTalents
end

-- A set's tied talents: { group, label }; nil when none are, the group is gone, or another set has that id since.
function C.setTalents(id)
  id = tonumber(id)
  local kept = id and type(FantasyForceCharDB) == "table" and type(FantasyForceCharDB.setTalents) == "table"
    and FantasyForceCharDB.setTalents[id]
  local g = type(kept) == "table" and tonumber(kept.group)
  if not g or g > C.talentGroups() then return nil end
  if C.setsReady() then
    local curName = try(C_EquipmentSet.GetEquipmentSetInfo, id)
    if C.secret(curName) or curName ~= kept.name then return nil end
  end
  return { group = g, label = C.talentLabel(g) }
end

local function notifyPie()
  if ns.rpPieRing and type(ns.rpPieRing.refresh) == "function" then
    pcall(ns.rpPieRing.refresh)
  elseif ns.rp and type(ns.rp.redraw) == "function" then
    pcall(ns.rp.redraw)
  end
  if ns.rpTradeAd and type(ns.rpTradeAd.armPostBtn) == "function" then
    pcall(ns.rpTradeAd.armPostBtn)
  end
end

-- Ties a group to a set (group nil: none).
function C.tieTalents(id, name, group)
  id = tonumber(id)
  if not id then return end
  ties()[id] = group and { name = name, group = group } or nil
  notifyPie()
end

-- A set's talents on, when they aren't: a short cast (the game's own bar shows it). Where they can't change now:
-- nothing, now or later. opts.afterSwap == true defers SetActiveSpecGroup briefly so an in-flight /equipset +
-- ChangeToOutfit swap settles first. The line to show, or nil.
function C.applySetTalents(id, opts)
  if not C.needsTalentSwitch(id) then return nil end
  local why, msg = C.talentSwitchBlock(id)
  if why then return msg end
  return C.switchTalents(C.setTalents(id).group, opts)
end

-- C.switching: the group on its way, while settling after a gear/look swap or while its cast runs. The game says
-- nothing of its own when the cast is cut short, so it's let go when a cast of yours is (C.talentWatch) or when no
-- cast is running a moment after the request.
local SWITCH = { grace = 0.5, start = 1.5, settle = 0.15, fallback = 0.22, retry = 0.35, maxRetries = 2 }
local switchTurn = 0
local switchDeferred = false
local switchSettled = false
local switchCastStarted = false
local switchRetries = 0
local function switchOver()
  if C.switching == nil then return end
  C.switching = nil
  switchDeferred = false
  switchSettled = false
  switchCastStarted = false
  switchRetries = 0
  switchTurn = switchTurn + 1
  C.drawSetsSoon()
end
local function switchCheck(sec)
  local turn = switchTurn
  ns.after(sec, function()
    if turn ~= switchTurn or C.switching == nil then return end
    if casting() then switchCheck(SWITCH.start) else switchOver() end
  end)
end
local function fireSwitch(turn, group)
  if turn ~= switchTurn or C.switching ~= group then return end
  switchDeferred = false
  switchSettled = false
  if C.activeTalents() == group then
    switchOver()
    return
  end
  if C.talentBlock(true) ~= nil then
    switchOver()
    return
  end
  switchCastStarted = false
  try(C_SpecializationInfo.SetActiveSpecGroup, group)
  if turn ~= switchTurn or C.switching ~= group then return end
  if casting() then
    switchCastStarted = true
    switchCheck(SWITCH.start)
    return
  end
  ns.after(SWITCH.retry, function()
    if turn ~= switchTurn or C.switching ~= group then return end
    if C.activeTalents() == group then
      switchOver()
      return
    end
    if switchCastStarted or casting() then
      switchCastStarted = true
      switchCheck(SWITCH.start)
      return
    end
    if C.talentBlock(true) ~= nil then
      switchOver()
      return
    end
    if switchRetries > 0 then
      switchRetries = switchRetries - 1
      fireSwitch(turn, group)
    else
      switchOver()
    end
  end)
end
local function noteSwapSettled()
  if C.switching == nil or not switchDeferred or switchSettled then return end
  switchSettled = true
  local turn, group = switchTurn, C.switching
  ns.after(SWITCH.settle, function()
    if turn ~= switchTurn or not switchDeferred then return end
    fireSwitch(turn, group)
  end)
end

function C.switchTalents(group, opts)
  C.switching = group
  switchTurn = switchTurn + 1
  local turn = switchTurn
  switchSettled = false
  switchCastStarted = false
  switchRetries = SWITCH.maxRetries
  if type(opts) == "table" and opts.afterSwap == true then
    switchDeferred = true
    ns.after(SWITCH.fallback, function()
      if turn ~= switchTurn or not switchDeferred then return end
      fireSwitch(turn, group)
    end)
  else
    switchDeferred = false
    fireSwitch(turn, group)
  end
  return C.talentLabel(group) .. " talents: a short cast, stand still."
end

C.talentWatch = x.newFrame("Frame", nil, UIParent)
if C.talentWatch then
  for _, ev in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_STOP" }) do
    try(C.talentWatch.RegisterUnitEvent, C.talentWatch, ev, "player")
    if try(C.talentWatch.IsEventRegistered, C.talentWatch, ev) ~= true then
      pcall(C.talentWatch.RegisterEvent, C.talentWatch, ev)
    end
  end
  C.talentWatch:SetScript("OnEvent", function(_, ev, unit)
    if C.switching == nil or switchDeferred or C.secret(unit) or unit ~= "player" then return end
    if ev == "UNIT_SPELLCAST_START" then
      switchCastStarted = true
      switchCheck(SWITCH.start)
    elseif ev == "UNIT_SPELLCAST_INTERRUPTED" then switchOver()
    elseif ev == "UNIT_SPELLCAST_FAILED" then
      -- another spell pressed during the cast fails too, and the switch goes on
      if not casting() then switchOver() end
    else switchCheck(SWITCH.grace) end -- done, or cut short: a done one's new talents come a moment later
  end)
end

-- For the RP pie (RpPieSets.lua): a set's tied talents, and switching them with it.
ff.setTalents = function(id) return C.setTalents(id) end
ff.applySetTalents = function(id, opts) return C.applySetTalents(id, opts) end

-- ------------------------------------------------------------- a look with a set --
-- Forever's transmog outfits, as its own transmog frame has them (C_TransmogOutfitInfo, Blizzard_Transmog): saved at
-- a transmogrifier, where any cost is paid; put on anywhere by C_TransmogOutfitInfo.ChangeToOutfit, by the outfit's
-- player-facing number, as the game's own /outfit and its secure "outfit" action do (SlashCommands.lua,
-- SecureTemplates.lua), with no cost. A set may have one tied to it (the Director, 17 Dec: "let's have transmog as an
-- option for equip sets too ... so we'd have talents, gear, mogs tied to a set"), kept for the character beside its
-- talents: FantasyForceCharDB.setLooks[set id] = { name = the set's name, outfit = the outfit's id, outfitName }.
-- Putting the set on, from the page, the radial or the RP pie (ns.ff.applySetLook), puts its look on too, never
-- toggling it off (allowRemoveOutfit false); in a fight, once it's over (the game's source doesn't say a fight allows
-- it, so it's never asked there).

-- Whether this client has outfits on (C_TransmogOutfitInfo's list and ChangeToOutfit; transmog enabled).
function C.looksReady()
  local T = C_TransmogOutfitInfo
  if type(T) ~= "table" or type(T.GetOutfitsInfo) ~= "function" or type(T.ChangeToOutfit) ~= "function" then return false end
  if type(T.IsTransmogEnabled) == "function" and try(T.IsTransmogEnabled) == false then return false end
  return true
end

-- Your saved outfits, in the transmog frame's order: { id, name, icon, index }; no event outfit (the Trial of
-- Style's), none the game has disabled.
function C.outfits()
  local out = {}
  if not C.looksReady() then return out end
  for _, o in ipairs(try(C_TransmogOutfitInfo.GetOutfitsInfo) or {}) do
    local index = type(o) == "table" and tonumber(o.playerFacingOutfitIndex)
    if index and o.outfitID ~= nil and not o.isEventOutfit and not o.isDisabled then
      out[#out + 1] = { id = o.outfitID, name = str(o.name), icon = o.icon, index = index }
    end
  end
  table.sort(out, function(a, b) return a.index < b.index end)
  return out
end

-- The outfit on now (its id), or nil.
function C.activeOutfit() return C.looksReady() and tonumber(try(C_TransmogOutfitInfo.GetActiveOutfitID)) or nil end

local function lookTies()
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if type(FantasyForceCharDB.setLooks) ~= "table" then FantasyForceCharDB.setLooks = {} end
  return FantasyForceCharDB.setLooks
end

-- A set's tied look: { outfit, name, label, icon, index }, as the game has the outfit now (renamed: its new name);
-- nil when none is, the outfit isn't saved any more, or another set has that id since.
function C.setLook(id)
  id = tonumber(id)
  local kept = id and type(FantasyForceCharDB) == "table" and type(FantasyForceCharDB.setLooks) == "table"
    and FantasyForceCharDB.setLooks[id]
  if type(kept) ~= "table" or not C.looksReady() then return nil end
  if C.setsReady() then
    local curName = try(C_EquipmentSet.GetEquipmentSetInfo, id)
    if C.secret(curName) or curName ~= kept.name then return nil end
  end
  for _, o in ipairs(C.outfits()) do
    if o.id == kept.outfit then return { outfit = o.id, name = o.name, label = o.name, icon = o.icon, index = o.index } end
  end
  return nil
end

-- Ties an outfit (its id) to a set (nil: none).
function C.tieLook(id, name, outfit)
  id = tonumber(id)
  if id == nil then return end
  local found
  for _, o in ipairs(outfit ~= nil and C.outfits() or {}) do if o.id == outfit then found = o end end
  lookTies()[id] = found and { name = name, outfit = found.id, outfitName = found.name } or nil
  notifyPie()
end

-- Hidden named SecureActionButtonTemplate buttons (type="outfit", action="change", outfit-index=idx) so a set's tied
-- transmog look goes on through Blizzard's official secure path without triggering ADDON_ACTION_FORBIDDEN on WoW 12.0.
C.lookButtons = C.lookButtons or {}
function C.ensureLookButton(index)
  index = tonumber(index)
  if index == nil then return nil end
  local name = "FantasyForceLookBtn_" .. tostring(index)
  if C.lookButtons[index] then return name end
  if inFight() then return nil end
  local btn = x.newFrame("Button", name, UIParent, "SecureActionButtonTemplate")
  if not btn then return nil end
  btn:Hide()
  try(btn.RegisterForClicks, btn, "AnyDown", "AnyUp")
  btn:SetAttribute("useOnKeyDown", false)
  btn:SetAttribute("type", "outfit")
  btn:SetAttribute("action", "change")
  btn:SetAttribute("outfit-index", index)
  C.lookButtons[index] = btn
  return name
end

function C.ensureAllLookButtons()
  if inFight() or not C.looksReady() then return end
  for _, o in ipairs(C.outfits()) do
    C.ensureLookButton(o.index)
  end
end

-- Secure /click line for a saved outfit id (force: emit even if activeOutfit() currently matches).
function C.lookMacroForOutfit(outfitId, force)
  outfitId = tonumber(outfitId)
  if outfitId == nil or not C.looksReady() then return nil end
  for _, o in ipairs(C.outfits()) do
    if o.id == outfitId and o.index then
      if not force and o.id == C.activeOutfit() then return nil end
      local btnName = C.ensureLookButton(o.index)
      if not btnName then return nil end
      return "/click " .. btnName
    end
  end
  return nil
end

-- Secure /click line for a set's tied look when it isn't on yet (or force == true).
function C.lookMacro(setId, force)
  local look = C.setLook(setId)
  if not (look and look.index and (force or look.outfit ~= C.activeOutfit())) then return nil end
  local btnName = C.ensureLookButton(look.index)
  if not btnName then return nil end
  return "/click " .. btnName
end

-- --------------------------------------------------------- profession tag on a set --
-- Optional per-set profession tag persisted in FantasyForceCharDB.setProfs[setId] (any of the 10 supported professions).
local VALID_PROFS = {
  fishing = true, cooking = true, firstaid = true,
  alchemy = true, enchanting = true, engineering = true,
  blacksmithing = true, tailoring = true, leatherworking = true, smelting = true,
}
local PROF_CHOICES = {
  { key = nil,              label = "None",      full = "None",           w = 40 },
  { key = "fishing",        label = "Fishing",   full = "Fishing",        w = 52 },
  { key = "cooking",        label = "Cooking",   full = "Cooking",        w = 54 },
  { key = "firstaid",       label = "First Aid", full = "First Aid",      w = 56 },
  { key = "alchemy",        label = "Alchemy",   full = "Alchemy",        w = 52 },
  { key = "enchanting",     label = "Enchant",   full = "Enchanting",     w = 52 },
  { key = "engineering",    label = "Engineer",  full = "Engineering",    w = 56 },
  { key = "blacksmithing",  label = "Smith",     full = "Blacksmithing",  w = 46 },
  { key = "tailoring",      label = "Tailoring", full = "Tailoring",      w = 56 },
  { key = "leatherworking", label = "Leather",   full = "Leatherworking", w = 52 },
  { key = "smelting",       label = "Smelting",  full = "Smelting",       w = 54 },
}
local PROF_META = {
  fishing        = { label = "Fishing",        badge = "Fishing",   spell = nil,              w = 46, fill = { 0.08, 0.20, 0.14, 0.92 }, edge = { 0.34, 0.78, 0.56, 0.90 }, text = { 0.56, 0.95, 0.72 } },
  cooking        = { label = "Cooking",        badge = "Cooking",   spell = "Cooking",        w = 48, fill = { 0.24, 0.14, 0.05, 0.92 }, edge = { 0.88, 0.58, 0.24, 0.92 }, text = { 1.00, 0.76, 0.38 } },
  firstaid       = { label = "First Aid",      badge = "First Aid", spell = "First Aid",      w = 52, fill = { 0.22, 0.17, 0.06, 0.92 }, edge = { 0.90, 0.76, 0.36, 0.92 }, text = { 1.00, 0.88, 0.48 } },
  alchemy        = { label = "Alchemy",        badge = "Alchemy",   spell = "Alchemy",        w = 48, fill = { 0.08, 0.22, 0.14, 0.92 }, edge = { 0.46, 0.88, 0.54, 0.92 }, text = { 0.72, 1.00, 0.76 } },
  enchanting     = { label = "Enchanting",     badge = "Enchant",   spell = "Enchanting",     w = 48, fill = { 0.20, 0.10, 0.34, 0.92 }, edge = { 0.78, 0.54, 0.98, 0.92 }, text = { 0.92, 0.78, 1.00 } },
  engineering    = { label = "Engineering",    badge = "Engineer",  spell = "Engineering",    w = 52, fill = { 0.09, 0.20, 0.26, 0.92 }, edge = { 0.38, 0.84, 0.98, 0.92 }, text = { 0.74, 0.96, 1.00 } },
  blacksmithing  = { label = "Blacksmithing",  badge = "Smithing",  spell = "Blacksmithing",  w = 52, fill = { 0.28, 0.12, 0.06, 0.92 }, edge = { 0.96, 0.58, 0.22, 0.92 }, text = { 1.00, 0.82, 0.52 } },
  tailoring      = { label = "Tailoring",      badge = "Tailoring", spell = "Tailoring",      w = 50, fill = { 0.28, 0.08, 0.12, 0.92 }, edge = { 0.92, 0.48, 0.56, 0.92 }, text = { 1.00, 0.80, 0.84 } },
  leatherworking = { label = "Leatherworking", badge = "Leather",   spell = "Leatherworking", w = 48, fill = { 0.24, 0.14, 0.07, 0.92 }, edge = { 0.88, 0.64, 0.34, 0.92 }, text = { 1.00, 0.86, 0.58 } },
  smelting       = { label = "Smelting",       badge = "Smelting",  spell = "Smelting",       w = 50, fill = { 0.28, 0.15, 0.05, 0.92 }, edge = { 0.98, 0.74, 0.26, 0.92 }, text = { 1.00, 0.90, 0.54 } },
}

local function profTies()
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if type(FantasyForceCharDB.setProfs) ~= "table" then FantasyForceCharDB.setProfs = {} end
  return FantasyForceCharDB.setProfs
end

local function setIdOf(setOrId)
  if type(setOrId) == "table" then return tonumber(setOrId.id) end
  return tonumber(setOrId)
end

local function normProfKey(prof)
  if type(prof) ~= "string" then return nil end
  local k = prof:lower():gsub("[%s_%-]+", "")
  return VALID_PROFS[k] and k or nil
end

-- The name of the set each tag was put on, beside it: FantasyForceCharDB.setProfNames[setId]. The game gives a deleted
-- set's number to the next one made, which is no fishing set for that (talents and looks keep theirs the same way).
local function profNames()
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if type(FantasyForceCharDB.setProfNames) ~= "table" then FantasyForceCharDB.setProfNames = {} end
  return FantasyForceCharDB.setProfNames
end
local function setNameOf(id)
  if not C.setsReady() then return nil end
  local name = try(C_EquipmentSet.GetEquipmentSetInfo, id)
  if C.secret(name) or type(name) ~= "string" then return nil end
  return name
end

-- Login, and each change to the sets: a tag from before names takes its set's name ("", no set's, when that's gone);
-- a set renamed in the game's window (the same number in two looks running) keeps its tag.
local seenSets
function C.syncProfNames()
  if not C.setsReady() then return end
  local ids = try(C_EquipmentSet.GetEquipmentSetIDs)
  local now, any = {}, false
  for _, id in ipairs(type(ids) == "table" and ids or {}) do
    local name = setNameOf(id)
    if name then now[id], any = name, true end
  end
  if not any and not seenSets then return end -- not loaded yet, or none at all
  local tags = type(FantasyForceCharDB) == "table" and FantasyForceCharDB.setProfs
  if type(tags) == "table" and any then
    for id in pairs(tags) do
      local names = profNames()
      if names[id] == nil then names[id] = now[id] or ""
      elseif now[id] and seenSets and seenSets[id] == names[id] then names[id] = now[id] end
    end
  end
  local s = C.settings()
  local pets = type(s) == "table" and type(s.setPets) == "table" and s.setPets[x.readName()]
  if type(pets) == "table" and any then
    for id, rec in pairs(pets) do
      if type(rec) == "table" then
        if rec.setName == nil then rec.setName = now[id] or ""
        elseif now[id] and seenSets and seenSets[id] == rec.setName then rec.setName = now[id] end
      end
    end
  end
  seenSets = now
end

-- Returns "fishing" | "cooking" | "firstaid" | ... | nil for an Equipment Set (table or numeric setId); nil too when
-- another set has that number since.
function C.setProfession(setOrId)
  local id = setIdOf(setOrId)
  if id == nil or type(FantasyForceCharDB) ~= "table" or type(FantasyForceCharDB.setProfs) ~= "table" then return nil end
  local kept = FantasyForceCharDB.setProfs[id]
  if type(kept) ~= "string" or not VALID_PROFS[kept] then return nil end
  local on = type(FantasyForceCharDB.setProfNames) == "table" and FantasyForceCharDB.setProfNames[id] or nil
  local now = on and setNameOf(id) or nil
  if now ~= nil and now ~= on then return nil end
  return kept
end

-- Validates and persists a set's profession tag (nil / "" / "none" clears the tag).
function C.setProfessionTag(setId, prof)
  local id = setIdOf(setId)
  if id == nil then return nil end
  profNames()[id] = nil
  if prof == nil or prof == "" or prof == "none" then
    if type(FantasyForceCharDB) == "table" and type(FantasyForceCharDB.setProfs) == "table" then
      FantasyForceCharDB.setProfs[id] = nil
    end
    notifyPie()
    return nil
  end
  local tag = normProfKey(prof)
  if not tag then return nil end
  profTies()[id] = tag
  profNames()[id] = setNameOf(id)
  notifyPie()
  return tag
end

-- Finds the Equipment Set tagged for profKey (accepts canonical keys and friendly names like "First Aid"),
-- preferring an already-worn tagged set when multiple exist, else the first match, or nil.
function C.setForProfession(profKey)
  local key = normProfKey(profKey)
  if not key then return nil end
  local first, worn
  local active = C.wornSet()
  for _, set in ipairs(C.equipmentSets()) do
    if C.setProfession(set.id) == key then
      if set.worn then
        if active and set.id == active.id then return set end
        worn = worn or set
      end
      first = first or set
    end
  end
  return worn or first
end

-- Gear for a profession, never the combat gear to go back to: tagged for one, or an untagged set named for fishing
-- (FishingMode.lua's FM.isFishingSet: a whole word, so "FishFry Normal" is a hero's fighting set).
local function isNonCombatProfSet(setOrId)
  if setOrId == nil then return false end
  if C.setProfession(setOrId) ~= nil then return true end
  local FM = ns.fishingMode
  if FM and type(FM.isFishingSet) == "function" then
    local ok, isFish = pcall(FM.isFishingSet, setOrId)
    if ok and isFish then return true end
  end
  return false
end

local function isProfOnlyLook(outfitId, wornNonProf)
  if outfitId == nil then return false end
  if wornNonProf then
    local wl = C.setLook(wornNonProf.id)
    if wl and wl.outfit == outfitId then return false end
  end
  for _, s in ipairs(C.equipmentSets()) do
    if isNonCombatProfSet(s.id) then
      local l = C.setLook(s.id)
      if l and l.outfit == outfitId then return true end
    end
  end
  return false
end

local function wearingProfSet()
  local active = C.activeSet()
  if active then return isNonCombatProfSet(active.id) end
  if C.lastSet ~= nil and isNonCombatProfSet(C.lastSet) then return true end
  return false
end

-- Persists last non-profession Equipment Set ID and active Transmog outfit ID whenever wearing a non-profession set
-- (or when no profession set is active), never overwriting combat state with a profession set or profession-only look.
function C.recordCombatState()
  if ns.fishingMode and type(ns.fishingMode.isActive) == "function" and ns.fishingMode.isActive() then return end
  local active = C.activeSet()
  local worn = active and active.worn and active or nil -- with a piece changed by hand: no whole set to go back to
  -- riding gear is never the combat gear to go back to
  if C.mountSwapped() or (active and C.isMountedSet(active.id)) then return end
  if active and isNonCombatProfSet(active.id) then return end
  if not active and C.lastSet ~= nil and isNonCombatProfSet(C.lastSet) then return end
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if worn then
    FantasyForceCharDB.lastCombatSet = worn.id
  end
  local look = C.activeOutfit()
  if look ~= nil and not isProfOnlyLook(look, worn) then
    FantasyForceCharDB.lastCombatLook = look
  end
end

local function appendMacroLine(cur, line)
  if type(line) ~= "string" or line == "" then return cur end
  if not cur or cur == "" then return #line <= 255 and line or cur end
  local joined = cur .. "\n" .. line
  return #joined <= 255 and joined or cur
end

local function conditionalClick(rawClick, cond)
  local btnName = type(rawClick) == "string" and rawClick:match("^/click%s+(.+)$") or nil
  if not btnName then return nil end
  return "/click [" .. cond .. "] " .. btnName
end

-- Combat-safe, town-only swap lines (NO /cast) for a crafting profession's tagged Equipment Set + tied Transmog Look:
-- /equipset [nocombat,resting] <Set> plus /click [nocombat,resting] FantasyForceLookBtn_<idx> (force=true), or nil when
-- untagged or Fishing. A set tied to talents that aren't on asks C.talentCond's conditions too. Reused by
-- C.profTownMacro and Trade Ads.
function C.profTownSwapMacro(profKey)
  local key = normProfKey(profKey)
  if not key or key == "fishing" then return nil end
  local set = C.setForProfession(key)
  if not set or type(set.name) ~= "string" or set.name == "" then return nil end
  if C.talentSwitchBlock(set.id) then return nil end
  local cond = (C.talentCond(set.id) or "nocombat") .. ",resting"
  local macro = appendMacroLine(nil, "/equipset [" .. cond .. "] " .. set.name)
  local lookLine = conditionalClick(C.lookMacro(set.id, true), cond)
  if lookLine then macro = appendMacroLine(macro, lookLine) end
  local petLine = C.petMacro and C.petMacro(set.id, cond) or nil
  if petLine then macro = appendMacroLine(macro, petLine) end
  return macro
end

-- Combat-safe, town-only macro for opening a crafting profession from a secure button (e.g. T-pie):
-- /cast <spellName>, plus C.profTownSwapMacro(profKey). Fishing stays on its own Fishing Mode flow.
function C.profTownMacro(profKey, spellName)
  local macro = (type(spellName) == "string" and spellName ~= "") and ("/cast " .. spellName) or nil
  local swap = C.profTownSwapMacro(profKey)
  if not swap then return macro end
  for line in (swap .. "\n"):gmatch("([^\n]+)\n") do
    macro = appendMacroLine(macro, line)
  end
  return macro
end

-- Clean 1-click combat restore macro using saved lastCombatSet / lastCombatLook (always force=true on Look).
function C.combatRestoreMacro()
  local db = type(FantasyForceCharDB) == "table" and FantasyForceCharDB or nil
  if not db then return nil end
  local savedSetId = tonumber(db.lastCombatSet)
  local savedLookId = tonumber(db.lastCombatLook)
  local combatSet
  if savedSetId ~= nil and not isNonCombatProfSet(savedSetId) then
    for _, s in ipairs(C.equipmentSets()) do
      if s.id == savedSetId then combatSet = s break end
    end
  end
  local macro
  local restoreBlocked = combatSet and C.talentSwitchBlock(combatSet.id) ~= nil
  if combatSet and not restoreBlocked and type(combatSet.name) == "string" and combatSet.name ~= "" then
    local cond = C.talentCond(combatSet.id) or "nocombat"
    macro = appendMacroLine(macro, "/equipset [" .. cond .. "] " .. combatSet.name)
  end
  local rawLook = (combatSet and not restoreBlocked) and C.lookMacro(combatSet.id, true) or nil
  if not rawLook and not restoreBlocked and savedLookId ~= nil then
    rawLook = C.lookMacroForOutfit(savedLookId, true)
  end
  local lookCond = (combatSet and not restoreBlocked and C.talentCond(combatSet.id)) or "nocombat"
  local lookLine = conditionalClick(rawLook, lookCond)
  if lookLine then macro = appendMacroLine(macro, lookLine) end
  if combatSet and not restoreBlocked and C.petMacro then
    local petLine = C.petMacro(combatSet.id, lookCond)
    if petLine then macro = appendMacroLine(macro, petLine) end
  end
  return macro
end

local function closeOtherProfUIs(prof)
  if prof ~= "cooking" and ns.cookingUI and type(ns.cookingUI.isOpen) == "function" then
    local ok, open = pcall(ns.cookingUI.isOpen)
    if ok and open and type(ns.cookingUI.closeSession) == "function" then
      pcall(ns.cookingUI.closeSession)
    end
  end
  if prof ~= "firstaid" and ns.firstAidUI and type(ns.firstAidUI.isOpen) == "function" then
    local ok, open = pcall(ns.firstAidUI.isOpen)
    if ok and open and type(ns.firstAidUI.closeSession) == "function" then
      pcall(ns.firstAidUI.closeSession)
    end
  end
  if ns.profStudio and type(ns.profStudio.activeKey) == "function" then
    local ok, active = pcall(ns.profStudio.activeKey)
    if ok and active and active ~= prof and type(ns.profStudio.closeSession) == "function" then
      pcall(ns.profStudio.closeSession, active)
    end
  end
end

-- Notifies Fishing Mode and closes mismatched Cooking/First Aid UIs when a set is equipped out of combat.
function C.onSetEquipped(setOrId, speak, opts)
  if inFight() or setOrId == nil then return end
  local set = setOrId
  if type(set) ~= "table" then
    local sid = tonumber(set)
    if sid == nil then return end
    for _, s in ipairs(C.equipmentSets()) do
      if s.id == sid then set = s break end
    end
    if type(set) ~= "table" then set = { id = sid } end
  end
  C.chooseSet(set.id)
  local prof = C.setProfession(set)
  if ns.fishingMode and type(ns.fishingMode.onSetEquipped) == "function" then
    pcall(ns.fishingMode.onSetEquipped, set, speak)
  end
  closeOtherProfUIs(prof)
  local skipItem = type(opts) == "table" and opts.fromMacro == true
  pcall(C.applySetCompanion, set.id, skipItem and { skipItem = true } or nil)
  if ns.regionGear and type(ns.regionGear.onSetChanged) == "function" then
    pcall(ns.regionGear.onSetChanged, set.id)
  end
end

-- Secure macro body for a set: /equipset <name>, plus /click FantasyForceLookBtn_<index> when its tied look isn't on
-- (or forced when restoring a non-profession set from a profession set, falling back to lastCombatLook if untied),
-- plus /cast [nocombat] <SpellName> when tagged for any crafting profession. A set tied to talents that aren't on: every
-- line under C.talentCond's conditions, so its gear and its look never change without them; nil while they can't change.
function C.setMacro(set, force)
  if type(set) ~= "table" or C.talentSwitchBlock(set.id) then return nil end
  local cond = C.talentCond(set.id)
  local parts = {}
  if type(set.name) == "string" and set.name ~= "" then
    parts[#parts + 1] = "/equipset " .. (cond and ("[" .. cond .. "] ") or "") .. set.name
  end
  local prof = C.setProfession(set)
  -- an untagged fishing set is one too (wearingProfSet counts it): going to it, or wearing it already, restores nothing
  local restoringFromProf = not isNonCombatProfSet(set) and (wearingProfSet() or isProfOnlyLook(C.activeOutfit(), set))
  local lookLine = set.id ~= nil and C.lookMacro(set.id, force or restoringFromProf) or nil
  if not lookLine and restoringFromProf then
    local savedLook = type(FantasyForceCharDB) == "table" and FantasyForceCharDB.lastCombatLook or nil
    if savedLook ~= nil then
      lookLine = C.lookMacroForOutfit(savedLook, true)
    end
  end
  if lookLine then parts[#parts + 1] = cond and conditionalClick(lookLine, cond) or lookLine end
  local petLine = set.id ~= nil and C.petMacro and C.petMacro(set.id, cond) or nil
  if petLine then parts[#parts + 1] = petLine end
  local pm = prof and PROF_META[prof]
  if pm and pm.spell then
    parts[#parts + 1] = "/cast [" .. (cond or "nocombat") .. "] " .. pm.spell
  end
  if #parts == 0 then return nil end
  return table.concat(parts, "\n")
end

-- Never call protected C_TransmogOutfitInfo.ChangeToOutfit directly from insecure Lua; looks swap via C.lookMacro.
function C.applySetLook()
  return nil
end

-- --------------------------------------------------- companion / vanity mini-pet --
-- Optional per-set vanity mini-pet persisted per character in FantasyForceDB.charPanel.setPets[playerName][setId].
-- Cross-client safe (pcall + issecretvalue):
--   Priority 1: Modern Pet Journal (C_PetJournal)
--   Priority 2: Classic / WotLK Companion API (GetNumCompanions("CRITTER"))
--   Priority 3: Classic Bag Companion Items (classID 15, subClassID 2)
local PET_DEFAULT_ICON = "Interface\\Icons\\Ability_Hunter_BeastCall"
local PET_NONE_ICON = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
local PET_DISMISS_ICON = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"
local VALID_PET_KINDS = { journal = true, critter = true, item = true, dismiss = true }

local function safeStr(v)
  if v == nil or C.secret(v) or type(v) ~= "string" or v == "" then return nil end
  return v
end

local function safeNum(v)
  if v == nil or C.secret(v) then return nil end
  return tonumber(v)
end

local function safeBool(v)
  if v == nil or C.secret(v) then return nil end
  return v and true or false
end

local function safeGuid(v)
  if v == nil or C.secret(v) then return nil end
  if type(v) == "string" then
    if v == "" or v:match("^0x0+$") or v:match("^0+$") then return nil end
    return v
  end
  if type(v) == "number" and v ~= 0 then return v end
  return nil
end

local function safePetIcon(v)
  if v == nil or C.secret(v) or v == "" or v == 0 then return nil end
  if type(v) == "number" or type(v) == "string" then return v end
  return nil
end

local function copyPet(p)
  if type(p) ~= "table" then return nil end
  local out = { kind = p.kind, name = p.name, icon = p.icon }
  if p.guid ~= nil then out.guid = p.guid end
  if p.speciesID ~= nil then out.speciesID = p.speciesID end
  if p.spellID ~= nil then out.spellID = p.spellID end
  if p.creatureID ~= nil then out.creatureID = p.creatureID end
  if p.index ~= nil then out.index = p.index end
  if p.itemID ~= nil then out.itemID = p.itemID end
  if p.active ~= nil then out.active = p.active end
  return out
end

local function sortCompanions(list)
  table.sort(list, function(a, b)
    local la, lb = tostring(a.name or ""):lower(), tostring(b.name or ""):lower()
    if la ~= lb then return la < lb end
    return tostring(a.guid or a.spellID or a.itemID or a.index or "")
      < tostring(b.guid or b.spellID or b.itemID or b.index or "")
  end)
  return list
end

local function journalCompanions()
  local out = {}
  local J = C_PetJournal
  if type(J) ~= "table" or (type(J.GetNumPets) ~= "function" and type(J.GetOwnedPetIDs) ~= "function") then
    return out, false
  end
  local seenGuid, seenKey = {}, {}
  local function addEntry(guid, sp, nm, icon)
    if not guid or not nm or seenGuid[guid] then return end
    local key = (sp and (tostring(sp) .. ":" .. nm:lower())) or nm:lower()
    if seenKey[key] then return end
    seenGuid[guid] = true
    seenKey[key] = true
    out[#out + 1] = {
      kind = "journal",
      guid = guid,
      speciesID = sp,
      name = nm,
      icon = icon,
    }
  end
  -- Priority 1a: GetOwnedPetIDs() returns all owned pets regardless of Pet Journal search/filter or unopened UI.
  if type(J.GetOwnedPetIDs) == "function" and type(J.GetPetInfoByPetID) == "function" then
    local okIds, ownedIds = pcall(J.GetOwnedPetIDs)
    if okIds and type(ownedIds) == "table" and not C.secret(ownedIds) then
      local limit = math.min(#ownedIds, 5000)
      for i = 1, limit do
        local guid = safeGuid(ownedIds[i])
        if guid and not seenGuid[guid] then
          local revoked = false
          if type(J.PetIsRevoked) == "function" then
            local okR, rev = pcall(J.PetIsRevoked, guid)
            if okR and (C.secret(rev) or safeBool(rev) == true) then revoked = true end
          end
          if not revoked then
            local okP, speciesID, customName, _, _, _, _, _, speciesName, icon = pcall(J.GetPetInfoByPetID, guid)
            if okP then
              local sp = safeNum(speciesID)
              local nm = safeStr(customName) or safeStr(speciesName)
              addEntry(guid, sp, nm, safePetIcon(icon))
            end
          end
        end
      end
    end
  end
  -- Priority 1b: GetNumPets() / GetPetInfoByIndex() fallback and merge.
  if type(J.GetNumPets) == "function" and type(J.GetPetInfoByIndex) == "function" then
    local okN, numPets = pcall(J.GetNumPets)
    local n = okN and safeNum(numPets) or nil
    if n and n > 0 then
      if n > 5000 then n = 5000 end
      for i = 1, n do
        local ok, petID, speciesID, isOwned, customName, _, _, isRevoked, speciesName, icon = pcall(J.GetPetInfoByIndex, i)
        if ok and safeBool(isOwned) == true and safeBool(isRevoked) ~= true then
          local guid = safeGuid(petID)
          local sp = safeNum(speciesID)
          local nm = safeStr(customName) or safeStr(speciesName)
          addEntry(guid, sp, nm, safePetIcon(icon))
        end
      end
    end
  end
  return sortCompanions(out), true
end

local function critterCompanions()
  local out = {}
  if type(GetNumCompanions) ~= "function" or type(GetCompanionInfo) ~= "function" then
    return out, false
  end
  local okN, count = pcall(GetNumCompanions, "CRITTER")
  local n = okN and safeNum(count) or nil
  if not n or n <= 0 then return out, true end
  if n > 2000 then n = 2000 end
  local seen = {}
  for i = 1, n do
    local ok, creatureID, name, spellID, icon, active = pcall(GetCompanionInfo, "CRITTER", i)
    if ok then
      local nm = safeStr(name)
      if nm then
        local sp = safeNum(spellID)
        local cr = safeNum(creatureID)
        local key = (sp and ("s:" .. tostring(sp))) or (cr and ("c:" .. tostring(cr))) or ("n:" .. nm:lower())
        if not seen[key] then
          seen[key] = true
          out[#out + 1] = {
            kind = "critter",
            index = i,
            spellID = sp,
            creatureID = cr,
            name = nm,
            icon = safePetIcon(icon),
            active = safeBool(active) == true,
            activeSecret = C.secret(active) and true or false,
          }
        end
      end
    end
  end
  return sortCompanions(out), true
end

local function bagCompanions()
  local out = {}
  local numSlotsFn = (type(C_Container) == "table" and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local itemIDFn = (type(C_Container) == "table" and C_Container.GetContainerItemID) or GetContainerItemID
  local infoFn = (type(C_Item) == "table" and C_Item.GetItemInfo) or GetItemInfo
  local instantFn = (type(C_Item) == "table" and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if type(numSlotsFn) ~= "function" or type(itemIDFn) ~= "function" then return out end
  local seen = {}
  for bag = 0, 4 do
    local okS, slots = pcall(numSlotsFn, bag)
    local n = okS and safeNum(slots) or 0
    if n > 200 then n = 200 end
    for slot = 1, n do
      local okI, rawId = pcall(itemIDFn, bag, slot)
      local id = okI and safeNum(rawId) or nil
      if id and id > 0 and not seen[id] then
        local classID, subClassID, nm, ic
        if type(infoFn) == "function" then
          local okG, a, _, _, _, _, _, _, _, _, j, _, l, m = pcall(infoFn, id)
          if okG then
            nm = safeStr(a)
            ic = safePetIcon(j)
            classID = safeNum(l)
            subClassID = safeNum(m)
          end
        end
        if (classID == nil or subClassID == nil or ic == nil) and type(instantFn) == "function" then
          local okT, _, _, _, _, instIcon, cID, sID = pcall(instantFn, id)
          if okT then
            if ic == nil then ic = safePetIcon(instIcon) end
            if classID == nil then classID = safeNum(cID) end
            if subClassID == nil then subClassID = safeNum(sID) end
          end
        end
        if classID == 15 and subClassID == 2 and nm then
          seen[id] = true
          out[#out + 1] = {
            kind = "item",
            itemID = id,
            name = nm,
            icon = ic,
            bag = bag,
            slot = slot,
          }
        end
      end
    end
  end
  return sortCompanions(out)
end

-- All owned vanity mini-pets, deduplicated and sorted alphabetically.
-- Priority 1: C_PetJournal; Priority 2: GetNumCompanions("CRITTER"); Priority 3: bag items [15, 2].
function C.companions()
  local list = journalCompanions()
  if #list > 0 then return list end
  list = critterCompanions()
  if #list > 0 then return list end
  return bagCompanions()
end

-- Currently summoned companion pet, or nil.
function C.activeCompanion()
  local J = C_PetJournal
  if type(J) == "table" then
    if type(J.GetSummonedPetGUID) == "function" then
      local ok, raw = pcall(J.GetSummonedPetGUID)
      if ok and C.secret(raw) then return nil end
      local guid = ok and safeGuid(raw) or nil
      if guid then
        for _, p in ipairs(journalCompanions()) do
          if p.guid == guid then return p end
        end
        if type(J.GetPetInfoByPetID) == "function" then
          local ok2, sp, custom, _, _, _, _, _, spName, ic = pcall(J.GetPetInfoByPetID, guid)
          if ok2 then
            local nm = safeStr(custom) or safeStr(spName)
            if nm then
              return { kind = "journal", guid = guid, speciesID = safeNum(sp), name = nm, icon = safePetIcon(ic) }
            end
          end
        end
        return { kind = "journal", guid = guid, name = "Companion" }
      end
    end
    if type(J.IsCurrentlySummoned) == "function" then
      for _, p in ipairs(journalCompanions()) do
        if p.guid then
          local okS, summoned = pcall(J.IsCurrentlySummoned, p.guid)
          if okS and safeBool(summoned) == true then return p end
        end
      end
    end
  end
  if type(GetNumCompanions) == "function" and type(GetCompanionInfo) == "function" then
    local list = critterCompanions()
    for _, p in ipairs(list) do
      if p.active then return p end
    end
  end
  return nil
end

local function petTies()
  local s = C.settings()
  if type(s.setPets) ~= "table" then s.setPets = {} end
  local who = x.readName()
  if type(s.setPets[who]) ~= "table" then s.setPets[who] = {} end
  return s.setPets[who]
end

-- Returns the companion pet linked to an Equipment Set (table or numeric setId), or nil.
function C.setCompanion(setOrId)
  local id = setIdOf(setOrId)
  if id == nil then return nil end
  local s = C.settings()
  local map = type(s) == "table" and type(s.setPets) == "table" and s.setPets[x.readName()]
  local kept = type(map) == "table" and map[id] or nil
  if type(kept) ~= "table" or not VALID_PET_KINDS[kept.kind] then return nil end
  if kept.setName ~= nil and C.setsReady() then
    local now = setNameOf(id)
    if now ~= nil and now ~= kept.setName then return nil end
  end
  return copyPet(kept)
end

-- Persists or clears a set's linked companion pet in FantasyForceDB.charPanel.setPets[player][setId].
function C.setCompanionTag(setId, pet, setName)
  local id = setIdOf(setId)
  if id == nil then return nil end
  local map = petTies()
  if pet == nil or pet == false or pet == "" or pet == "none" then
    map[id] = nil
    notifyPie()
    return nil
  end
  local curName = safeStr(setName) or setNameOf(id)
  if pet == "dismiss" or (type(pet) == "table" and pet.kind == "dismiss") then
    map[id] = { setName = curName, kind = "dismiss", name = "Dismiss pet" }
    notifyPie()
    return copyPet(map[id])
  end
  if type(pet) ~= "table" or not VALID_PET_KINDS[pet.kind] then return nil end
  local nm = safeStr(pet.name)
  if not nm then return nil end
  local rec = {
    setName = curName,
    kind = pet.kind,
    name = nm,
    icon = safePetIcon(pet.icon),
  }
  if pet.kind == "journal" then
    rec.guid = safeGuid(pet.guid)
    rec.speciesID = safeNum(pet.speciesID)
  elseif pet.kind == "critter" then
    rec.spellID = safeNum(pet.spellID)
    rec.creatureID = safeNum(pet.creatureID)
    rec.index = safeNum(pet.index)
  elseif pet.kind == "item" then
    rec.itemID = safeNum(pet.itemID)
  end
  map[id] = rec
  notifyPie()
  return copyPet(rec)
end

local function isStealthed()
  if type(IsStealthed) ~= "function" then return false end
  local ok, v = pcall(IsStealthed)
  return ok and (C.secret(v) or (v and true or false))
end

-- True when safe to summon or dismiss a vanity companion pet.
function C.canSummonCompanion()
  if lockedDown() or inFight() then return false end
  if told(UnitIsDeadOrGhost, "player") then return false end
  if casting() then return false end
  if isStealthed() then return false end
  return true
end

local function resolveJournalPet(pet, list)
  if type(pet) ~= "table" then return nil end
  list = list or journalCompanions()
  if pet.guid ~= nil then
    for _, e in ipairs(list) do
      if e.guid == pet.guid then return e end
    end
  end
  if pet.speciesID ~= nil then
    for _, e in ipairs(list) do
      if e.speciesID == pet.speciesID then return e end
    end
  end
  if type(pet.name) == "string" and pet.name ~= "" then
    local low = pet.name:lower()
    for _, e in ipairs(list) do
      if e.name and e.name:lower() == low then return e end
    end
  end
  return nil
end

local function resolveCritterPet(pet, list)
  if type(pet) ~= "table" then return nil end
  list = list or critterCompanions()
  if pet.spellID ~= nil then
    for _, e in ipairs(list) do
      if e.spellID == pet.spellID then return e end
    end
  end
  if pet.creatureID ~= nil then
    for _, e in ipairs(list) do
      if e.creatureID == pet.creatureID then return e end
    end
  end
  if type(pet.name) == "string" and pet.name ~= "" then
    local low = pet.name:lower()
    for _, e in ipairs(list) do
      if e.name and e.name:lower() == low then return e end
    end
  end
  if pet.index ~= nil then
    for _, e in ipairs(list) do
      if e.index == pet.index then return e end
    end
  end
  return nil
end

-- Checks whether two companion references denote the same pet (for UI checkmarks & active checks).
function C.sameCompanion(a, b)
  if a == nil and b == nil then return true end
  if type(a) ~= "table" or type(b) ~= "table" then return false end
  if a.kind ~= b.kind then return false end
  if a.kind == "dismiss" then return true end
  if a.kind == "journal" then
    if a.guid ~= nil and b.guid ~= nil then return a.guid == b.guid end
    if a.speciesID ~= nil and b.speciesID ~= nil then return a.speciesID == b.speciesID end
  elseif a.kind == "critter" then
    if a.spellID ~= nil and b.spellID ~= nil then return a.spellID == b.spellID end
    if a.creatureID ~= nil and b.creatureID ~= nil then return a.creatureID == b.creatureID end
  elseif a.kind == "item" then
    if a.itemID ~= nil and b.itemID ~= nil then return a.itemID == b.itemID end
  end
  return type(a.name) == "string" and type(b.name) == "string" and a.name:lower() == b.name:lower()
end

-- True when the currently summoned companion already satisfies the requested set pet.
function C.companionMatches(pet, active)
  if pet == nil then return true end
  if active == nil then active = C.activeCompanion() end
  if type(pet) == "string" then
    if pet == "dismiss" then return active == nil end
    return true
  end
  if type(pet) ~= "table" then return true end
  if pet.kind == "dismiss" then return active == nil end
  if pet.kind == "item" then return true end
  if not active then return false end
  if pet.kind == "journal" and active.kind == "journal" then
    if pet.guid ~= nil and active.guid == pet.guid then return true end
    local target = resolveJournalPet(pet)
    return target ~= nil and target.guid == active.guid
  end
  if pet.kind == "critter" and active.kind == "critter" then
    local target = resolveCritterPet(pet)
    return target ~= nil and target.active == true
  end
  return false
end

-- Secure macro line for a set's linked Classic bag companion item (C_Container.UseContainerItem is protected on 12.0).
function C.petMacro(setId, cond)
  local pet = C.setCompanion(setId)
  if not pet or pet.kind ~= "item" or not pet.itemID then return nil end
  local inBag = false
  for _, e in ipairs(bagCompanions()) do
    if e.itemID == pet.itemID then inBag = true break end
  end
  if not inBag then return nil end
  local c = cond or "nocombat,nostealth"
  if not c:find("nostealth", 1, true) then c = c .. ",nostealth" end
  return "/use [" .. c .. "] item:" .. tostring(pet.itemID)
end

-- Summons (or dismisses) a vanity companion pet safely. Returns true if a summon/dismiss call was issued.
function C.summonCompanion(pet, opts)
  if pet == nil then return false end
  if not C.canSummonCompanion() then return false end
  local isDismiss = pet == "dismiss" or (type(pet) == "table" and pet.kind == "dismiss")
  if isDismiss then
    local active = C.activeCompanion()
    if not active then return false end
    if active.kind == "journal" and type(C_PetJournal) == "table" then
      if type(C_PetJournal.DismissSummonedPet) == "function" and active.guid then
        local okD = pcall(C_PetJournal.DismissSummonedPet, active.guid)
        if okD then return true end
      end
      if type(C_PetJournal.SummonPetByGUID) == "function" and active.guid then
        return pcall(C_PetJournal.SummonPetByGUID, active.guid)
      end
    elseif active.kind == "critter" then
      if type(DismissCompanion) == "function" then
        return pcall(DismissCompanion, "CRITTER")
      elseif type(CallCompanion) == "function" and active.index then
        return pcall(CallCompanion, "CRITTER", active.index)
      end
    end
    return false
  end
  if type(pet) ~= "table" then return false end
  -- Priority 1: Modern Pet Journal
  if pet.kind == "journal" or (pet.kind == nil and type(C_PetJournal) == "table") then
    local J = C_PetJournal
    if type(J) == "table" and type(J.SummonPetByGUID) == "function" then
      local activeGUID
      if type(J.GetSummonedPetGUID) == "function" then
        local okA, raw = pcall(J.GetSummonedPetGUID)
        if okA and C.secret(raw) then return false end
        if okA then activeGUID = safeGuid(raw) end
      end
      if activeGUID ~= nil and pet.guid ~= nil and activeGUID == pet.guid then
        return false -- already summoned: never call SummonPetByGUID (would dismiss it)
      end
      local target = resolveJournalPet(pet)
      local targetGuid = target and target.guid or nil
      if not targetGuid and type(J.FindPetIDByName) == "function" and type(pet.name) == "string" and pet.name ~= "" then
        local okF, _, foundGuid = pcall(J.FindPetIDByName, pet.name)
        if okF then targetGuid = safeGuid(foundGuid) end
      end
      if not targetGuid then
        targetGuid = safeGuid(pet.guid)
      end
      if not targetGuid then return false end
      if activeGUID ~= nil and activeGUID == targetGuid then
        return false -- resolved target already summoned: do nothing
      end
      if type(J.IsCurrentlySummoned) == "function" then
        local okI, cur = pcall(J.IsCurrentlySummoned, targetGuid)
        if okI and (C.secret(cur) or safeBool(cur) == true) then
          return false -- already summoned or secret: never risk toggling off
        end
      end
      return pcall(J.SummonPetByGUID, targetGuid)
    end
  end
  -- Priority 2: Classic / WotLK Companion API
  if pet.kind == "critter" or (pet.kind == nil and type(GetNumCompanions) == "function") then
    if type(CallCompanion) == "function" then
      local target = resolveCritterPet(pet)
      if not target or not target.index then return false end
      if target.active or target.activeSecret then return false end -- already active or secret: do nothing
      return pcall(CallCompanion, "CRITTER", target.index)
    end
  end
  -- Priority 3: Classic Bag Companion Item (skip when already handled by secure /use macro or non-hardware event)
  if pet.kind == "item" then
    if type(opts) == "table" and opts.skipItem == true then return false end
    local useFn = (type(C_Container) == "table" and C_Container.UseContainerItem) or UseContainerItem
    if type(useFn) ~= "function" or lockedDown() or inFight() then return false end
    local bags = bagCompanions()
    local target
    if pet.itemID ~= nil then
      for _, e in ipairs(bags) do
        if e.itemID == pet.itemID then target = e break end
      end
    end
    if not target and type(pet.name) == "string" and pet.name ~= "" then
      local low = pet.name:lower()
      for _, e in ipairs(bags) do
        if e.name and e.name:lower() == low then target = e break end
      end
    end
    if target and target.bag ~= nil and target.slot ~= nil then
      return pcall(useFn, target.bag, target.slot)
    end
  end
  return false
end

function C.applySetCompanion(setOrId, opts)
  local pet = C.setCompanion(setOrId)
  if not pet then return false end
  return C.summonCompanion(pet, opts)
end

-- Applies a crafting profession set's linked non-item companion pet when opening that profession in town (resting).
function C.applyProfSetCompanion(profKey)
  if inFight() or told(IsResting) ~= true then return false end
  local key = normProfKey(profKey)
  if not key or key == "fishing" then return false end
  local set = C.setForProfession(key)
  if not set or C.talentSwitchBlock(set.id) then return false end
  return C.applySetCompanion(set.id, { skipItem = true })
end

-- For the RP pie (RpPieSets.lua, RpPieRing.lua) and FishingMode.lua: tied look, profession tag, companion, and secure macros.
ff.setLook = function(id) return C.setLook(id) end
ff.applySetLook = function(id) return C.applySetLook(id) end
ff.activeOutfit = function() return C.activeOutfit() end
ff.lookMacroForOutfit = function(outfitId, force) return C.lookMacroForOutfit(outfitId, force) end
ff.lookMacro = function(id, force) return C.lookMacro(id, force) end
ff.setMacro = function(set, force) return C.setMacro(set, force) end
ff.setProfession = function(setOrId) return C.setProfession(setOrId) end
ff.setProfessionTag = function(setId, prof) return C.setProfessionTag(setId, prof) end
ff.setForProfession = function(profKey) return C.setForProfession(profKey) end
ff.recordCombatState = function() return C.recordCombatState() end
ff.profTownSwapMacro = function(profKey) return C.profTownSwapMacro(profKey) end
ff.profTownMacro = function(profKey, spellName) return C.profTownMacro(profKey, spellName) end
ff.combatRestoreMacro = function() return C.combatRestoreMacro() end
ff.onSetEquipped = function(setOrId, speak, opts) return C.onSetEquipped(setOrId, speak, opts) end
ff.companions = function() return C.companions() end
ff.activeCompanion = function() return C.activeCompanion() end
ff.setCompanion = function(setOrId) return C.setCompanion(setOrId) end
ff.setCompanionTag = function(setId, pet, setName) return C.setCompanionTag(setId, pet, setName) end
ff.summonCompanion = function(pet, opts) return C.summonCompanion(pet, opts) end
ff.applySetCompanion = function(setOrId, opts) return C.applySetCompanion(setOrId, opts) end
ff.applyProfSetCompanion = function(profKey) return C.applyProfSetCompanion(profKey) end
ff.petMacro = function(setId, cond) return C.petMacro(setId, cond) end

function C.drawSetsSoon()
  if C.setsSheet and C.setsSheet:IsVisible() then C.hooked(C.drawSets) end
  C.hooked(C.drawSetsButton)
end

-- ------------------------------------------------------------- the Mounted set --
-- One set a character may wear while riding: FantasyForceCharDB.mountedSet = { id, name }. Mounting up out of a fight
-- puts it on; getting off puts back what it took off. A set of only boots, gloves and a trinket changes only those,
-- and only those come back. Its gear only: a tied look needs a click, and tied talents a cast standing still.
--   FantasyForceCharDB.mountedSwap, while it's on (kept through a /reload): { id, items = { [slot] = what the set puts
--   there }, gear = { [slot] = what was worn }, prior = the whole set worn before ({ id, name, icon }) or nil, last =
--   C.lastSet before }; 0 is an empty slot. A slot comes back only while it still holds the riding item, so anything
--   put on by hand in the saddle stays. Armour can't change in a fight: thrown off in one (C.pendingDismountRestore),
--   the gear comes back as it ends. Nothing changes on a flight path, while dead, or in the middle of a cast.
local MOUNT_SETTLE = 1
local MOUNT_RESTORE_TRIES = 5
local MOUNT_RESTORE_WAIT = 0.6
local MOUNT_WEAR_WINDOW = 1.5
local mountSeen   -- mounted when last looked (nil: not looked yet)
local mountWant   -- just mounted, the set still to go on
local mountTimer, mountTimerAt, mountSettling
local mountPriorPetSet
local recentMountSwapId, recentMountSwapUntil
local mountAttemptAt, mountWearAt, mountWearSettled
local taxiSeen = false

local function nowTime()
  return type(GetTime) == "function" and tonumber(try(GetTime)) or nil
end

local function slotLocked(slot)
  if type(IsInventoryItemLocked) ~= "function" then return false end
  local ok, v = pcall(IsInventoryItemLocked, slot)
  return ok and not C.secret(v) and v and true or false
end

local function bagSlotLocked(bag, bagSlot)
  if type(C_Container) == "table" and type(C_Container.GetContainerItemInfo) == "function" then
    local ok, info = pcall(C_Container.GetContainerItemInfo, bag, bagSlot)
    if ok and type(info) == "table" and not C.secret(info) and not C.secret(info.isLocked) then
      return info.isLocked and true or false
    end
  end
  if type(GetContainerItemInfo) == "function" then
    local ok, _, _, locked = pcall(GetContainerItemInfo, bag, bagSlot)
    if ok and not C.secret(locked) then return locked and true or false end
  end
  return false
end

local function mountSwapBlock()
  local why = C.swapBlock()
  if why then return why end
  if (type(HasFullControl) == "function" and try(HasFullControl) == false)
    or told(UnitIsCharmed, "player") or told(UnitIsPossessed, "player") then
    return "control"
  end
  return nil
end

-- Extracts "itemID:enchantID" from an item link so duplicate base itemIDs with different enchants (e.g., Mithril Spurs
-- vs Minor Speed on the same boots) are distinguished cleanly.
local function linkSig(link)
  if type(link) ~= "string" or C.secret(link) then return nil end
  local id, ench = link:match("item:(%d+):(%d*)")
  if not id then return nil end
  return id .. ":" .. (ench ~= "" and ench or "0")
end

local function wornSig(slot)
  if type(GetInventoryItemLink) ~= "function" then return nil end
  local ok, link = pcall(GetInventoryItemLink, "player", slot)
  if not ok or C.secret(link) then return nil end
  return linkSig(link)
end

local function bagLink(bag, bagSlot)
  if type(C_Container) == "table" and type(C_Container.GetContainerItemLink) == "function" then
    local ok, link = pcall(C_Container.GetContainerItemLink, bag, bagSlot)
    if ok and not C.secret(link) then return link end
  end
  if type(GetContainerItemLink) == "function" then
    local ok, link = pcall(GetContainerItemLink, bag, bagSlot)
    if ok and not C.secret(link) then return link end
  end
  return nil
end

local function setItemSigs(id, expected)
  local out = {}
  if type(C_EquipmentSet) ~= "table" or type(C_EquipmentSet.GetItemLocations) ~= "function" then return out end
  local locs = try(C_EquipmentSet.GetItemLocations, id)
  if C.secret(locs) or type(locs) ~= "table" then return out end
  for slot = 1, 19 do
    local loc = locs[slot]
    if loc and not C.secret(loc) and type(loc) == "number" and loc > 0 then
      local player, bank, bags, bagSlot, bag
      if type(EquipmentManager_GetLocationData) == "function" then
        local ok, d = pcall(EquipmentManager_GetLocationData, loc)
        if ok and type(d) == "table" and not C.secret(d) then
          player, bank, bags, bagSlot, bag = d.isPlayer, d.isBank, d.isBags, d.slot, d.bag
        end
      elseif type(EquipmentManager_UnpackLocation) == "function" then
        local ok, p, bk, b, a4, a5, a6 = pcall(EquipmentManager_UnpackLocation, loc)
        if ok then
          player, bank, bags = p, bk, b
          if a6 ~= nil then bagSlot, bag = a5, a6 else bagSlot, bag = a4, a5 end
        end
      end
      local sig
      if bags and not bank and bag ~= nil and bagSlot ~= nil then
        sig = linkSig(bagLink(bag, bagSlot))
      elseif player and not bank and bagSlot ~= nil then
        sig = wornSig(bagSlot)
      end
      if sig then
        local exp = type(expected) == "table" and expected[slot] or nil
        if not exp or exp <= 1 or tonumber(sig:match("^(%d+):")) == exp then
          out[slot] = sig
        end
      end
    end
  end
  return out
end

local function equipBySig(slot, wantSig, used)
  if type(wantSig) ~= "string" or wantSig == "" or inFight() then return false end
  local numSlotsFn = (type(C_Container) == "table" and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local pickupBagFn = (type(C_Container) == "table" and C_Container.PickupContainerItem) or PickupContainerItem
  local hasEquipCursor = type(EquipCursorItem) == "function"
  local hasPickupInv = type(PickupInventoryItem) == "function"
  if type(numSlotsFn) ~= "function" or type(pickupBagFn) ~= "function" or (not hasEquipCursor and not hasPickupInv) then
    return false
  end
  local maxBag = num(NUM_BAG_SLOTS, 4)
  for bag = 0, maxBag do
    local okN, n = pcall(numSlotsFn, bag)
    n = (okN and not C.secret(n) and tonumber(n)) or 0
    for bagSlot = 1, n do
      local key = bag * 100 + bagSlot
      if not (used and used[key]) and not bagSlotLocked(bag, bagSlot) and linkSig(bagLink(bag, bagSlot)) == wantSig then
        if used then used[key] = true end
        try(ClearCursor)
        local okP = pcall(pickupBagFn, bag, bagSlot)
        if okP then
          if hasPickupInv then
            pcall(PickupInventoryItem, slot)
          else
            pcall(EquipCursorItem, slot)
          end
          try(ClearCursor)
          return true
        end
      end
    end
  end
  return false
end

-- The Mounted set, or nil: none picked, deleted, or renamed away since.
function C.mountedSet()
  return sameSet(type(FantasyForceCharDB) == "table" and FantasyForceCharDB.mountedSet or nil)
end
function C.isMountedSet(id)
  local s = C.mountedSet()
  return s ~= nil and s.id == tonumber(id)
end

-- Picks the Mounted set (another's place taken), or none (id nil). It goes on the next time you mount up.
function C.setMountedSet(id, name)
  id = tonumber(id)
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if id ~= nil and name == nil then
    name = try(C_EquipmentSet and C_EquipmentSet.GetEquipmentSetInfo, id)
    if C.secret(name) then name = nil end
  end
  FantasyForceCharDB.mountedSet = id ~= nil and name ~= nil and { id = id, name = name } or nil
  C.drawSetsSoon()
  return C.mountedSet()
end

local function inDungeonOrRaid()
  if type(IsInInstance) ~= "function" then return false end
  local inInst, instType = try(IsInInstance)
  if C.secret(inInst) or C.secret(instType) then return false end
  if not inInst then return false end
  return instType == "party" or instType == "raid"
end

-- Skip automatic mounted gear set swaps inside 5-player dungeons and raids (default ON).
function C.skipMountSetInInstances()
  return not (type(FantasyForceDB) == "table" and FantasyForceDB.skipMountSetInInstances == false)
end
function C.setSkipMountSetInInstances(on)
  if type(FantasyForceDB) ~= "table" then FantasyForceDB = {} end
  if on then FantasyForceDB.skipMountSetInInstances = nil else FantasyForceDB.skipMountSetInInstances = false end
  if ff.panel and type(ff.panel.refreshOptions) == "function" then pcall(ff.panel.refreshOptions) end
  return C.skipMountSetInInstances()
end

local function mountSwap()
  local r = type(FantasyForceCharDB) == "table" and FantasyForceCharDB.mountedSwap
  return type(r) == "table" and type(r.items) == "table" and type(r.gear) == "table" and r or nil
end
function C.mountSwapped() return mountSwap() ~= nil end

-- Whether a set going on now is this swap's own doing: the Mounted set, or the one it puts back.
function C.isMountSwap(id)
  id = tonumber(id)
  if id == nil then return false end
  local r = mountSwap()
  if r and (id == r.id or (r.restoring and r.prior and id == r.prior.id)) then return true end
  if recentMountSwapId ~= nil and id == recentMountSwapId then
    local t = type(GetTime) == "function" and tonumber(try(GetTime)) or nil
    if t and recentMountSwapUntil and t <= recentMountSwapUntil then return true end
  end
  return false
end

local function dropSwap(keepId)
  if keepId ~= nil then
    recentMountSwapId = tonumber(keepId)
    local t = nowTime()
    recentMountSwapUntil = t and (t + 1.5) or nil
  end
  FantasyForceCharDB.mountedSwap = nil
  C.pendingDismountRestore = false
  mountAttemptAt, mountWearAt, mountWearSettled = nil, nil, false
end

local function swapDone(r, restoredSid, silent)
  dropSwap(r and r.prior and r.prior.id or nil)
  if r.last ~= nil then C.lastSet = r.last end
  pcall(C.recordCombatState)
  if ns.fishingMode and type(ns.fishingMode.recordCombatState) == "function" then pcall(ns.fishingMode.recordCombatState) end
  C.drawSetsSoon()
  local rg = ns.regionGear
  if not silent and rg and type(rg.queueSetBanner) == "function" then
    local prior = r and r.prior or nil
    pcall(rg.queueSetBanner, {
      id = restoredSid or (prior and prior.id) or nil,
      name = prior and prior.name or nil,
      icon = prior and prior.icon or nil,
      reason = "dismount",
    })
  end
  if rg and type(rg.onContextChanged) == "function" then
    pcall(rg.onContextChanged, "dismount")
  end
  if not silent and rg and type(rg.flushSetBanner) == "function" then
    pcall(rg.flushSetBanner)
  end
end

-- Another set put on by hand while the Mounted one is on: its slots are the player's now, and stay on dismount.
function C.mountPicked(id)
  local r = mountSwap()
  id = tonumber(id)
  if not r or id == nil or not C.setsReady() or C.isMountSwap(id) then return end
  local FM = ns.fishingMode
  -- a fishing set: Fishing Mode takes the whole swap over as it starts (C.takeMountSwap)
  if FM and type(FM.isFishingSet) == "function" then
    local ok, isFish = pcall(FM.isFishingSet, id)
    if ok and isFish then return end
  end
  local new = setItems(id)
  if new[16] ~= nil or new[17] ~= nil then new[16], new[17] = new[16] or 0, new[17] or 0 end
  for slot in pairs(new) do r.items[slot] = nil end
  r.prior, r.last = nil, nil
  if next(r.items) == nil then swapDone(r, nil, true) end
end

-- For Fishing Mode, started from the saddle: the gear to go back to after it, { set (nil unless it gives every slot
-- back), slots = { [slot] = item id } }. The swap is Fishing Mode's from here; nil when there is none.
function C.takeMountSwap()
  local r = mountSwap()
  if not r then return nil end
  local slots = {}
  for slot = 1, 19 do
    local id = tonumber(r.gear[slot])
    if id and id > 0 then slots[slot] = id end
  end
  local set = sameSet(r.prior)
  local has = set and setItems(set.id) or {}
  for slot, put in pairs(r.items) do
    if put ~= r.gear[slot] and has[slot] ~= r.gear[slot] then set = nil break end
  end
  dropSwap()
  return { set = set, slots = slots }
end

local function mountAgain(sec)
  local t = nowTime()
  local due = t and (t + sec) or nil
  if mountTimer then
    if not (due and mountTimerAt and due < mountTimerAt - 0.05) then return end
  end
  mountTimer = true
  mountTimerAt = due
  ns.after(sec, function()
    if due and mountTimerAt and mountTimerAt ~= due then return end
    mountTimer = false
    mountTimerAt = nil
    pcall(C.syncMount, nil, true)
  end)
end

local function wearMounted()
  local set = C.mountedSet()
  if not set or (ns.fishingMode and ns.fishingMode.active) then return end
  local items = setItems(set.id)
  local itemSig, old = setItemSigs(set.id, items), mountSwap()
  local gear, gearSig, any = {}, {}, false
  for slot = 1, 19 do
    local cur, curSig = wornItem(slot), wornSig(slot)
    if cur ~= nil and items[slot] ~= nil then
      if cur ~= items[slot] then
        any = true
      elseif itemSig[slot] and curSig and curSig ~= itemSig[slot] then
        any = true
      end
    end
    -- mounted again before the last ride's gear was all back: what's to come back is still what was worn before it
    if old and cur ~= nil and old.items[slot] == cur and old.gear[slot] ~= nil then
      local oldPutSig = old.itemSig and old.itemSig[slot]
      if not oldPutSig or not curSig or curSig == oldPutSig then
        cur = old.gear[slot]
        if old.gearSig and old.gearSig[slot] then curSig = old.gearSig[slot] end
      end
    end
    gear[slot] = cur
    if curSig then gearSig[slot] = curSig end
  end
  if not any and not old then
    local cur = C.activeSet()
    mountPriorPetSet = (cur and cur.id ~= set.id) and cur.id or nil
    pcall(C.applySetCompanion, set.id, { skipItem = true })
    return
  end -- worn already: nothing to put on, nothing to put back
  -- a two-hander takes the other hand's item off with it
  if items[16] and not items[17] then items[17] = 0 elseif items[17] and not items[16] then items[16] = 0 end
  local prior, last = C.wornSet(), C.lastSet -- (prior nil with a piece changed by hand: slot by slot, then)
  if prior and prior.id == set.id then prior = nil end
  if old then prior, last = old.prior, old.last end
  FantasyForceCharDB.mountedSwap = { id = set.id, items = items, gear = gear, itemSig = itemSig, gearSig = gearSig,
    last = last, prior = prior and { id = prior.id, name = prior.name, icon = prior.icon } or nil }
  mountWearAt = nowTime()
  mountWearSettled = false
  mountAttemptAt = nil
  try(C_EquipmentSet.UseEquipmentSet, set.id)
  pcall(C.applySetCompanion, set.id, { skipItem = true })
  C.drawSetsSoon()
end

-- The slots still in riding gear that wore something else before ({ [slot] = item id or 0 }) and how many; touched:
-- something else was changed by hand since.
local function toRestore(r)
  local left, n, touched = {}, 0, false
  for slot = 1, 19 do
    local cur, put, had = wornItem(slot), r.items[slot], r.gear[slot]
    local curSig = (r.gearSig or r.itemSig) and wornSig(slot) or nil
    local hadSig = r.gearSig and r.gearSig[slot] or nil
    local putSig = r.itemSig and r.itemSig[slot] or nil
    local sameId = put ~= nil and had ~= nil and put == had
    local differs = cur ~= nil and had ~= nil and (cur ~= had or (sameId and hadSig and curSig and curSig ~= hadSig))
    if differs then
      local stillPut = (put ~= nil and cur == put) and (not sameId or not putSig or not curSig or curSig == putSig)
      if stillPut then left[slot], n = had, n + 1 else touched = true end
    end
  end
  return left, n, touched
end

-- The gear back: the whole set worn before, when nothing was changed by hand since, then slot by slot what it doesn't
-- give. Looked at again a moment later (the server's answer), and tried a few times.
local function restoreGear(r, fromTimer)
  local left, n, touched = toRestore(r)
  local t = nowTime()
  if n == 0 then
    if not mountWearSettled and mountWearAt and t and (t - mountWearAt) < MOUNT_WEAR_WINDOW then
      mountAgain(0.35)
      return
    end
    swapDone(r)
    return
  end
  mountWearSettled = true
  local cursorBusy = type(GetCursorInfo) == "function" and try(GetCursorInfo) ~= nil
  if cursorBusy then
    mountAgain(0.35)
    return
  end
  for slot in pairs(left) do
    if slotLocked(slot) then
      mountAgain(0.35)
      return
    end
  end
  if mountAttemptAt and t and (t - mountAttemptAt) < MOUNT_RESTORE_WAIT then
    mountAgain(SWAP.again)
    return
  end
  r.tries = (r.tries or 0) + 1
  if r.tries > MOUNT_RESTORE_TRIES then
    swapDone(r)
    ns.print("Some of what you wore before riding couldn't go back on: look in your bags.")
    return
  end
  r.restoring = true
  mountAttemptAt = t
  local prior = not touched and sameSet(r.prior) or nil
  if prior then
    local has = setItems(prior.id)
    local hasSig = r.gearSig and setItemSigs(prior.id, has) or nil
    local okUse = try(C_EquipmentSet.UseEquipmentSet, prior.id)
    if not r.petRestored then
      r.petRestored = true
      pcall(C.applySetCompanion, prior.id, { skipItem = true })
    end
    if okUse ~= false and r.tries <= 1 then
      for slot, had in pairs(left) do
        local hadSig = r.gearSig and r.gearSig[slot]
        if has[slot] == had and (not hadSig or not (hasSig and hasSig[slot]) or hasSig[slot] == hadSig) then
          left[slot] = nil
        end
      end
    end
  end
  local on, usedBags = {}, {}
  for slot, had in pairs(left) do
    if had > 0 then
      local wantSig = r.gearSig and r.gearSig[slot]
      if not (wantSig and equipBySig(slot, wantSig, usedBags)) then
        on[slot] = had
      end
    end
  end
  if next(on) ~= nil then
    if ns.fishingMode and type(ns.fishingMode.restoreSlots) == "function" then
      ns.fishingMode.restoreSlots(on)
    else
      for slot, had in pairs(on) do try(EquipItemByName, had, slot) end
    end
  end
  for slot, had in pairs(left) do
    if had == 0 and wornItem(slot) ~= 0 then C.takeOff({ data = { slot = slot, item = true } }) end
  end
  if select(2, toRestore(r)) == 0 then swapDone(r) else mountAgain(SWAP.again) end
end

-- Mounted or not, looked at again: the set on after mounting up, the gear back after getting off, each once it can be.
function C.syncMount(ev, fromTimer)
  if mountSettling then return end
  local on = told(IsMounted)
  if on == nil then return end
  if told(UnitOnTaxi, "player") then
    taxiSeen = true
    return
  end
  if taxiSeen then
    if on then
      if mountSwap() then mountAgain(SWAP.busy) end
      return
    end
    taxiSeen = false
    mountSeen = false
    mountWant = false
  end
  if on ~= mountSeen then
    -- the first look (a login, a /reload in the saddle) is no mounting up
    mountWant = on and mountSeen ~= nil
    mountSeen = on
  end
  local r = mountSwap()
  if on then C.pendingDismountRestore = false end
  if not (on and mountWant) and not (r and not on) and not (not on and mountPriorPetSet ~= nil) then return end
  if not on and r then C.pendingDismountRestore = true end
  local why = mountSwapBlock()
  if why then
    if not on and r then
      r.tries = 0
      mountAttemptAt = nil
    end
    if why == "busy" or why == "control" then
      mountAgain(SWAP.busy)
    elseif why == "dead" and (ev == "PLAYER_ALIVE" or ev == "PLAYER_UNGHOST") then
      mountAgain(SWAP.again)
    end
    return
  end
  if on then
    mountWant = false
    if C.skipMountSetInInstances() and inDungeonOrRaid() then return end
    if r then r.restoring, r.tries = nil, nil end
    wearMounted()
  elseif r then
    C.pendingDismountRestore = false
    mountPriorPetSet = nil
    restoreGear(r, fromTimer)
  elseif mountPriorPetSet ~= nil then
    local prevId = mountPriorPetSet
    mountPriorPetSet = nil
    pcall(C.applySetCompanion, prevId, { skipItem = true })
  end
end

-- As the world comes up the game may not say yet that you're mounted, nor what you wear: looked at a moment later.
local function mountSettle()
  mountSettling = true
  ns.after(MOUNT_SETTLE, function() mountSettling = false pcall(C.syncMount) end)
end

ff.mountedSet = function() return C.mountedSet() end
ff.setMountedSet = function(id, name) return C.setMountedSet(id, name) end
ff.skipMountSetInInstances = function() return C.skipMountSetInInstances() end
ff.setSkipMountSetInInstances = function(on) return C.setSkipMountSetInInstances(on) end
ff.mountSwapped = function() return C.mountSwapped() end
ff.isMountSwap = function(id) return C.isMountSwap(id) end
ff.takeMountSwap = function() return C.takeMountSwap() end

C.mountWatch = x.newFrame("Frame", nil, UIParent)
if C.mountWatch then
  for _, ev in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_REGEN_ENABLED",
    "PLAYER_REGEN_DISABLED", "PLAYER_CONTROL_GAINED", "PLAYER_ALIVE", "PLAYER_UNGHOST",
    "PLAYER_EQUIPMENT_CHANGED", "ITEM_UNLOCKED", "ZONE_CHANGED_NEW_AREA" }) do
    pcall(C.mountWatch.RegisterEvent, C.mountWatch, ev)
  end
  for _, uev in ipairs({ "UNIT_AURA", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_SUCCEEDED",
    "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_CHANNEL_STOP" }) do
    try(C.mountWatch.RegisterUnitEvent, C.mountWatch, uev, "player")
    if try(C.mountWatch.IsEventRegistered, C.mountWatch, uev) ~= true then
      pcall(C.mountWatch.RegisterEvent, C.mountWatch, uev)
    end
  end
  C.mountWatch:SetScript("OnEvent", function(_, ev, unit)
    if ev == "PLAYER_LOGIN" then mountSettle() return end
    if ev == "PLAYER_ENTERING_WORLD" then
      if mountSeen == nil then mountSettle() return end
      pcall(C.syncMount, ev)
      if mountSwap() then mountAgain(MOUNT_SETTLE) end
      return
    end
    if ev == "UNIT_AURA" or ev == "UNIT_SPELLCAST_STOP" or ev == "UNIT_SPELLCAST_SUCCEEDED"
      or ev == "UNIT_SPELLCAST_INTERRUPTED" or ev == "UNIT_SPELLCAST_CHANNEL_STOP" then
      if C.secret(unit) or unit ~= "player" then return end
      if ev ~= "UNIT_AURA" and not mountSwap() and not mountWant and mountPriorPetSet == nil then return end
    end
    if ev == "PLAYER_REGEN_DISABLED" then
      local r = mountSwap()
      if r and told(IsMounted) == false then
        C.pendingDismountRestore = true
        r.tries = 0
        mountAttemptAt = nil
      end
      return
    end
    if ev == "PLAYER_EQUIPMENT_CHANGED" then
      local r = mountSwap()
      if not r then return end
      if r.restoring and select(2, toRestore(r)) == 0 then
        if mountWearSettled or not mountWearAt then swapDone(r) return end
      end
      if told(IsMounted) == false and select(2, toRestore(r)) > 0 then
        mountWearSettled = true
        pcall(C.syncMount, ev)
      end
      return
    end
    if ev == "ITEM_UNLOCKED" then
      if not mountSwap() then return end
      if told(IsMounted) == false then
        mountAttemptAt = nil
        pcall(C.syncMount, ev)
      end
      return
    end
    if ev == "ZONE_CHANGED_NEW_AREA" and not mountSwap() then return end
    local hadSwap = mountSwap() ~= nil
    pcall(C.syncMount, ev)
    if ev == "PLAYER_MOUNT_DISPLAY_CHANGED" and hadSwap and mountSwap() and told(IsMounted) == true then
      mountAgain(0.25)
    end
    -- off a flight path: the game may still say you're on it
    if ev == "PLAYER_CONTROL_GAINED" then mountAgain(SWAP.again) end
  end)
end

-- /ff mountset [name | off]: the Mounted set by its name, none, or which it is. The line to print.
function C.mountCommand(rest)
  local name = (str(rest):gsub("^%s+", ""):gsub("%s+$", ""))
  local low = name:lower()
  if low == "off" or low == "none" then
    C.setMountedSet(nil)
    return "Mounted set: none."
  end
  local names = {}
  for _, s in ipairs(C.equipmentSets()) do
    names[#names + 1] = s.name
    if low ~= "" and s.name:lower() == low then
      C.setMountedSet(s.id, s.name)
      return "Mounted set: " .. s.name .. ". It goes on when you mount up, and your own gear comes back when you get off."
    end
  end
  if low == "debug" or low == "status" then
    local now, r = C.mountedSet(), mountSwap()
    local leftN = r and select(2, toRestore(r)) or 0
    return "Mounted debug: set=" .. (now and now.name or "none")
      .. " mounted=" .. tostring(told(IsMounted))
      .. " swapped=" .. tostring(r ~= nil)
      .. " pending=" .. tostring(C.pendingDismountRestore == true)
      .. " block=" .. tostring(mountSwapBlock())
      .. " tries=" .. tostring(r and r.tries or 0)
      .. " left=" .. tostring(leftN)
      .. " skipInst=" .. tostring(C.skipMountSetInInstances())
      .. " inInst=" .. tostring(inDungeonOrRaid())
  end
  local yours = #names > 0 and (" Your sets: " .. table.concat(names, ", ") .. ".") or " You have no equipment sets yet."
  if low ~= "" then return "No equipment set called " .. name .. "." .. yours end
  local now = C.mountedSet()
  return "Mounted set: " .. (now and now.name or "none") .. ". /ff mountset <set name>, or off." .. yours
end
-- our own /ff, with mountset taken first (as BtnSkin.lua's uifont)
if type(SlashCmdList) == "table" and type(SlashCmdList["FANTASYFORCE"]) == "function" then
  local slash = SlashCmdList["FANTASYFORCE"]
  SlashCmdList["FANTASYFORCE"] = function(msg)
    local typed = (str(msg):gsub("^%s+", ""):gsub("%s+$", ""))
    local low = typed:lower()
    if low == "mountset" or low:sub(1, 9) == "mountset " then
      ns.print(C.mountCommand(typed:sub(10)))
      return
    end
    return slash(msg)
  end
end

-- A small tag's box: a fill and a thin edge, coloured by paintTag.
local function tagBox(b)
  b.bg = C.tex(b, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
  b.bg:SetAllPoints(b)
  b.edges = {}
  for idx, pts in ipairs({
    { "TOPLEFT", "TOPRIGHT", nil, 1 },
    { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
    { "TOPLEFT", "BOTTOMLEFT", 1, nil },
    { "TOPRIGHT", "BOTTOMRIGHT", 1, nil },
  }) do
    local e = C.tex(b, "BORDER", 0, "Interface\\Buttons\\WHITE8X8")
    e:SetPoint(pts[1], b, pts[1], 0, 0)
    e:SetPoint(pts[2], b, pts[2], 0, 0)
    if pts[3] then e:SetWidth(pts[3]) end
    if pts[4] then e:SetHeight(pts[4]) end
    b.edges[idx] = e
  end
  b.text = C.text(b, "body", 10, C.INK.gold)
  b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
end
local function paintTag(b, look)
  b.bg:SetVertexColor(look.fill[1], look.fill[2], look.fill[3], look.fill[4])
  for _, e in ipairs(b.edges) do e:SetVertexColor(look.edge[1], look.edge[2], look.edge[3], look.edge[4]) end
  b.text:SetTextColor(look.text[1], look.text[2], look.text[3])
end
-- Mounted's look, on its row's badge and on the set card's chip: saddle leather and gold.
local MOUNT_TAG = { w = 58, fill = { 0.24, 0.15, 0.06, 0.92 }, edge = { 0.92, 0.72, 0.34, 0.92 }, text = { 1.00, 0.87, 0.52 } }
-- The set card's chips: one not picked, and None picked (a picked profession wears its own colours, PROF_META).
local CHIP_OFF = { fill = { 0.055, 0.050, 0.044, 0.92 }, edge = { 0.42, 0.35, 0.22, 0.70 }, text = C.INK.quiet }
local CHIP_NONE = { fill = { 0.20, 0.16, 0.08, 0.96 }, edge = { 0.92, 0.76, 0.38, 0.98 }, text = C.INK.gold }

-- A set's line: its icon in the item-slot frame, its name, what it needs; lit when picked; the cog when picked.
local function setRow(S, i)
  local r = S.rows[i]
  if r then return r end
  local P, w = C.SETS, S.w
  r = x.newFrame("Button", nil, S.list)
  r:SetSize(w - 2 * P.pad, P.row)
  try(r.RegisterForClicks, r, "LeftButtonUp")
  try(r.RegisterForDrag, r, "LeftButton")
  C.addRowHover(r)
  -- picked: the game's selected bar, in the page's gold
  r.lit = C.tex(r, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
  r.lit:SetAllPoints(r)
  r.lit:SetVertexColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3], 0.12)
  r.lit:Hide()
  r.icon = C.tex(r, "ARTWORK", 0)
  r.icon:SetSize(P.icon, P.icon)
  r.icon:SetPoint("LEFT", r, "LEFT", 6, 0)
  r.frame = C.tex(r, "BORDER", 0, "Interface\\Buttons\\UI-Quickslot2")
  r.frame:SetSize(P.icon * 1.62, P.icon * 1.62)
  r.frame:SetPoint("CENTER", r.icon, "CENTER", 0, -1)
  r.name = C.text(r, "body", 14, C.INK.text)
  r.name:SetPoint("TOPLEFT", r, "TOPLEFT", P.icon + 16, -6)
  r.name:SetWidth(w - 2 * P.pad - P.icon - 16 - 30)
  try(r.name.SetWordWrap, r.name, false)
  r.state = C.text(r, "body", 11, C.INK.quiet)
  r.state:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -3)
  r.state:SetWidth(w - 2 * P.pad - P.icon - 16 - 30)
  try(r.state.SetWordWrap, r.state, false)
  -- worn: the game's check
  r.check = C.tex(r, "OVERLAY", 0, "Interface\\Buttons\\UI-CheckBox-Check")
  r.check:SetSize(18, 18)
  r.check:SetPoint("RIGHT", r, "RIGHT", -6, 0)
  r.cog = x.newFrame("Button", nil, r)
  r.cog:SetSize(18, 18)
  r.cog:SetPoint("RIGHT", r, "RIGHT", -6, 0)
  r.cog.icon = C.tex(r.cog, "ARTWORK", 0, "Interface\\Buttons\\UI-OptionsButton")
  r.cog.icon:SetAllPoints(r.cog)
  r.cog:SetScript("OnClick", function() if r.data then C.openSetCard(r.data) end end)
  ui.tip(r.cog, "Name and icon", "Change this set's name, icon, talents, look, pet or profession, or delete it.")
  r.cog:Hide()
  -- its look, when one is tied: the outfit's own icon, left of the check
  r.look = C.tex(r, "ARTWORK", 0)
  r.look:SetSize(18, 18)
  r.look:SetPoint("RIGHT", r, "RIGHT", -30, 0)
  try(r.look.SetTexCoord, r.look, 0.07, 0.93, 0.07, 0.93)
  r.look:Hide()
  -- compact profession tag badge on the top line, left of the look icon / check
  local badge = x.newFrame("Frame", nil, r)
  badge:SetSize(48, 15)
  tagBox(badge)
  badge:Hide()
  r.profBadge = badge
  -- the Mounted badge under it, only on the set worn while riding; the set card picks which that is
  local m = x.newFrame("Frame", nil, r)
  m:SetSize(MOUNT_TAG.w, 15)
  tagBox(m)
  paintTag(m, MOUNT_TAG)
  m.text:SetText("Mounted")
  m:Hide()
  r.mountTag = m
  r.textW = w - 2 * P.pad - P.icon - 16 - 30
  r:SetScript("OnClick", function(self)
    if not self.data then return end
    S.selected = self.data.id
    C.hideSetLayers()
    C.drawSets()
  end)
  r:SetScript("OnDoubleClick", function(self) if self.data then C.equipSet(self.data.id) end end)
  r:SetScript("OnDragStart", function(self) if self.data then try(C_EquipmentSet.PickupEquipmentSet, self.data.id) end end)
  ui.tip(r, function() return r.data and r.data.name end, function()
    local with = {}
    local t = r.data and C.setTalents(r.data.id)
    local l = r.data and C.setLook(r.data.id)
    local pet = r.data and C.setCompanion(r.data.id)
    local p = r.data and C.setProfession(r.data.id)
    if t then with[#with + 1] = t.label .. " talents" end
    if l then with[#with + 1] = "the " .. l.name .. " look" end
    if pet then with[#with + 1] = pet.kind == "dismiss" and "Dismiss pet" or ("Pet: " .. pet.name) end
    if p and PROF_META[p] then with[#with + 1] = PROF_META[p].label .. " mode" end
    return (r.data and C.isMountedSet(r.data.id) and "Worn while mounted.\n" or "")
      .. (#with > 0 and ("With it: " .. table.concat(with, ", ") .. ".\n") or "")
      .. "Click: pick it (Equip, Save). Double-click: put it on. Drag it to your action bars."
  end)
  S.rows[i] = r
  return r
end

local function equipBtnProxy(script, lock)
  return function(_, ...)
    local S = C.setsSheet
    local vis = S and S.equipVisual
    if not vis then return end
    if lock == true then try(vis.LockHighlight, vis)
    elseif lock == false then try(vis.UnlockHighlight, vis) end
    local fn = vis.GetScript and vis:GetScript(script)
    if fn then pcall(fn, vis, ...) end
  end
end

-- Secure overlay for the Sets tab's Equip button: parented and anchored strictly to UIParent (NEVER to S or C.frame),
-- because any frame holding a SecureActionButtonTemplate child or anchor dependent cannot be hidden/closed in combat.
function C.ensureSetsEquipButton()
  local S = C.setsSheet
  if not S then return nil end
  if S.equip then return S.equip end
  if lockedDown() then return nil end
  local eq = x.newFrame("Button", "FantasyForceCharSetsEquip", UIParent, "SecureActionButtonTemplate")
  if not eq then return nil end
  eq:Hide()
  eq:SetSize(70, 22)
  local strata = (C.USE and C.USE.strata) or "MEDIUM"
  local level = (C.useOverlayLevel and C.useOverlayLevel()) or ((C.USE and C.USE.level) or 20)
  try(eq.SetFrameStrata, eq, strata)
  try(eq.SetFrameLevel, eq, level)
  try(eq.RegisterForClicks, eq, "AnyDown", "AnyUp")
  eq:SetAttribute("useOnKeyDown", false)
  eq:SetAttribute("type", "macro")
  eq:SetAttribute("macrotext", "")
  eq:SetScript("OnEnter", equipBtnProxy("OnEnter", true))
  eq:SetScript("OnLeave", equipBtnProxy("OnLeave", false))
  eq:SetScript("OnMouseDown", equipBtnProxy("OnMouseDown"))
  eq:SetScript("OnMouseUp", equipBtnProxy("OnMouseUp"))
  eq:SetScript("PreClick", function(_, _, down)
    if not S.selected or inFight() then return end
    -- its macro as things are now, not as the list was drawn: you may have mounted, landed or begun a cast since
    local sel
    for _, set in ipairs(C.equipmentSets()) do if set.id == S.selected then sel = set end end
    eq:SetAttribute("macrotext", sel and C.setMacro(sel) or "")
    if down then return end
    if C.talentSwitchBlock(S.selected) then return end
    if type(ns.ff) == "table" then ns.ff._inSecureClick = true end
    pcall(C.recordCombatState)
    if ns.fishingMode and type(ns.fishingMode.recordCombatState) == "function" then
      pcall(ns.fishingMode.recordCombatState)
    end
    if ns.fishingMode and not ns.fishingMode.isActive() and type(ns.fishingMode.isFishingSet) == "function" and ns.fishingMode.isFishingSet(S.selected) and type(ns.fishingMode.speakStart) == "function" then
      pcall(ns.fishingMode.speakStart)
    end
  end)
  eq:SetScript("PostClick", function(_, _, down)
    if type(ns.ff) == "table" then ns.ff._inSecureClick = false end
    if down or not S.selected then return end
    -- where its talents can't change, C.equipSet puts nothing on and says why
    if C.talentSwitchBlock(S.selected) or C.swapBlock() ~= nil then
      C.equipSet(S.selected)
      return
    end
    C.pendingSet, C.pendingTries, C.swapOn = nil, nil, nil
    C.chooseSet(S.selected)
    C.onSetEquipped(S.selected, nil, { fromMacro = true })
    local line = C.applySetTalents(S.selected, { afterSwap = true })
    if line then C.say(nil, line) end
    C.drawSetsSoon()
  end)
  if S.equipVisual then
    eq:SetEnabled(S.equipVisual:IsEnabled() and true or false)
  end
  S.equip = eq
  return eq
end

-- Out of combat: aligns S.equip directly over S.equipVisual in UIParent coordinates (never anchored to S.equipVisual)
-- and shows it only while the Sets sheet is visible, no set modal covers it, and a set is equipable.
function C.syncSetsEquip()
  local S = C.setsSheet
  if not S or not S.equipVisual then return end
  if lockedDown() then return end
  local eq = C.ensureSetsEquipButton()
  if not eq then return end
  local vis = S.equipVisual
  local sheetUp = C.frame and C.frame:IsVisible() and S:IsVisible()
  local modalUp = (S.card and S.card:IsShown()) or (S.confirm and S.confirm:IsShown()) or (S.petPicker and S.petPicker:IsShown()) or (S.regionDrawer and S.regionDrawer:IsShown())
  local want = sheetUp and not modalUp and not C._enteringCombat and not inFight() and vis:IsEnabled()
  if sheetUp then
    local strata = (C.USE and C.USE.strata) or "MEDIUM"
    local level = (C.useOverlayLevel and C.useOverlayLevel()) or ((C.USE and C.USE.level) or 20)
    if try(eq.GetFrameStrata, eq) ~= strata then try(eq.SetFrameStrata, eq, strata) end
    if num(try(eq.GetFrameLevel, eq), 0) ~= level then try(eq.SetFrameLevel, eq, level) end
    local cx, cy = try(vis.GetCenter, vis)
    if cx and cy then
      local k = num(try(vis.GetEffectiveScale, vis), 1) / num(try(UIParent.GetEffectiveScale, UIParent), 1)
      local px, py = cx * k, cy * k
      local w, h = num(try(vis.GetWidth, vis), 70) * k, num(try(vis.GetHeight, vis), 22) * k
      local at = floor(px + 0.5) .. ":" .. floor(py + 0.5) .. ":" .. floor(w + 0.5) .. ":" .. floor(h + 0.5)
      if eq._at ~= at then
        eq._at = at
        eq:ClearAllPoints()
        eq:SetPoint("CENTER", UIParent, "BOTTOMLEFT", px, py)
        eq:SetSize(w, h)
      end
    end
  end
  if want then
    if not eq:IsShown() then eq:Show() end
  else
    if eq:IsShown() then
      try(vis.UnlockHighlight, vis)
      eq:Hide()
    end
    if C._enteringCombat or inFight() then
      eq:SetAttribute("macrotext", "")
    end
  end
end

function C.makeSetsSheet(s)
  local S = C.sheets.sets
  local P = C.SETS
  C.setsSheet = S
  S.w, S.rows = s.w, {}
  S.title = C.text(S, "heading", 18, C.INK.gold)
  S.title:SetPoint("TOPLEFT", s, "TOPLEFT", C.STATS.pad, -10 + C.STATS.top)
  S.title:SetText("Equipment sets")
  -- Non-secure visual Equip button inside S + UIParent-parented secure click-catcher S.equip overlaid out of combat
  -- so C.frame has zero protected descendants and can always open/close freely in combat.
  local vis = ui.button(S, 0, 0, 70, "Equip", function()
    if not S.selected then return end
    if C.equipSet(S.selected) == false then return end
    if inFight() and not (C.noteView and C.noteView:IsShown()) then
      C.say(nil, "Can't swap sets in combat: weapons swapped; full set goes on when the fight ends.")
    end
  end, "Put on the picked set. In a fight, its weapons now and the rest when the fight ends. A set with other talents "
    .. "goes on only where talents can change: on foot, out of a fight.")
  S.equipVisual = vis
  S.save = ui.button(S, 0, 0, 70, "Save", function() C.askSaveSet() end,
    "Put what you wear now in the picked set.")
  for i, b in ipairs({ S.equipVisual, S.save }) do
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", s, "TOPLEFT", C.STATS.pad + (i - 1) * 74, -40 + C.STATS.top)
  end
  C.ensureSetsEquipButton()
  local clip = x.newFrame("Frame", nil, S)
  clip:SetPoint("TOPLEFT", s, "TOPLEFT", 0, C.STATS.top + P.listTop)
  clip:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 0, C.INNER)
  clip.view = s.h + C.STATS.top + P.listTop - C.INNER
  S.list = x.newFrame("Frame", nil, clip)
  S.list:SetSize(s.w, 10)
  C.scrolls(clip, S.list)
  S.clip = clip
  -- New set: the game's plus, in its green
  local n = x.newFrame("Button", nil, S.list)
  n:SetSize(s.w - 2 * P.pad, P.row)
  C.addRowHover(n)
  n.icon = C.tex(n, "ARTWORK", 0, "Interface\\PaperDollInfoFrame\\Character-Plus")
  n.icon:SetSize(P.icon - 4, P.icon - 4)
  n.icon:SetPoint("LEFT", n, "LEFT", 8, 0)
  n.name = C.text(n, "body", 14, C.INK.green)
  n.name:SetPoint("LEFT", n, "LEFT", P.icon + 16, 0)
  n.name:SetText("New set")
  n:SetScript("OnClick", function() C.openSetCard(nil) end)
  ui.tip(n, "New set", "A set of what you wear now: give it a name and an icon.")
  S.newRow = n
  S.empty = C.text(S.list, "body", 12, C.INK.quiet)
  S.empty:SetWidth(s.w - 2 * P.pad - 8)
  S.empty:SetJustifyH("CENTER")
  S.empty:SetText("No sets yet. Make one of what you wear now, and put it all on again in one click.")
  C.makeSetCard(S, s)
  C.makeSetConfirm(S, s)
  local function syncNow() pcall(C.syncSetsEquip) end
  for _, f in ipairs({ S, S.card, S.confirm }) do
    if f and f.HookScript then
      f:HookScript("OnShow", syncNow)
      f:HookScript("OnHide", syncNow)
    end
  end
  if C.frame and C.frame.HookScript then
    C.frame:HookScript("OnDragStop", syncNow)
    C.frame:HookScript("OnSizeChanged", syncNow)
  end
  C.ensureAllLookButtons()
end

-- The list drawn again: each set, the picked one lit, Equip and Save waiting where the game's do.
function C.drawSets()
  local S = C.setsSheet
  if not S then return end
  C.ensureAllLookButtons()
  local P = C.SETS
  local sets, active = C.equipmentSets(), C.activeSet()
  local y, found = -2, false
  for i, set in ipairs(sets) do
    local r = setRow(S, i)
    r.data = set
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", S.list, "TOPLEFT", P.pad, y)
    r.icon:SetTexture(set.icon or x.QUESTION_ICON)
    r.name:SetText(set.name)
    local text, c
    if C.pendingSet == set.id then
      local why = not inFight() and C.swapBlock() or nil
      text = why == "dead" and "Goes on when you're alive" or why == "busy" and "Goes on after your cast" or "Goes on when the fight ends"
      c = C.INK.amber
    elseif active and set.id == active.id then
      -- the set you're in, and no other, however alike their gear is
      if set.worn then text, c = "Worn", C.INK.green
      else text, c = "Worn, " .. C.changedPieces(set) .. " changed", C.INK.amber end
    else
      local parts = {}
      if set.bags > 0 then parts[#parts + 1] = set.bags .. " in your bags" end
      if set.missing > 0 then parts[#parts + 1] = set.missing .. " missing" end
      text, c = #parts > 0 and table.concat(parts, ", ") or "", set.missing > 0 and C.INK.amber or C.INK.quiet
    end
    local tie = C.setTalents(set.id)
    if tie then text = (text ~= "" and (text .. " \194\183 ") or "") .. tie.label end
    local pet = C.setCompanion(set.id)
    if pet then
      local pl = pet.kind == "dismiss" and "No pet" or ("Pet: " .. pet.name)
      text = (text ~= "" and (text .. " \194\183 ") or "") .. pl
    end
    local look = C.setLook(set.id)
    if look then r.look:SetTexture(look.icon or x.QUESTION_ICON) r.look:Show() else r.look:Hide() end
    local prof = C.setProfession(set.id)
    local pm = prof and PROF_META[prof] or nil
    local badgeW = 0
    if pm and r.profBadge then
      badgeW = pm.w
      r.profBadge:SetWidth(badgeW)
      r.profBadge:ClearAllPoints()
      r.profBadge:SetPoint("TOPRIGHT", r, "TOPRIGHT", look and -52 or -28, -5)
      paintTag(r.profBadge, pm)
      r.profBadge.text:SetText(pm.badge or pm.label)
      r.profBadge:Show()
    elseif r.profBadge then
      r.profBadge:Hide()
    end
    local tw = r.textW - (look and 22 or 0)
    r.name:SetWidth(math.max(40, tw - (badgeW > 0 and (badgeW + 4) or 0)))
    local picked = S.selected == set.id
    local mounted = C.isMountedSet(set.id)
    if mounted then
      r.mountTag:ClearAllPoints()
      r.mountTag:SetPoint("TOPRIGHT", r, "TOPRIGHT", look and -52 or -28, -24)
      r.mountTag:Show()
    else r.mountTag:Hide() end
    r.state:SetWidth(math.max(40, tw - (mounted and (MOUNT_TAG.w + 4) or 0)))
    r.state:SetText(text)
    r.state:SetTextColor(c[1], c[2], c[3])
    if picked then found = true r.lit:Show() r.cog:Show() else r.lit:Hide() r.cog:Hide() end
    if active and set.id == active.id and set.worn and not picked then r.check:Show() else r.check:Hide() end
    r:Show()
    y = y - P.row - 2
  end
  for i = #sets + 1, #S.rows do S.rows[i]:Hide() S.rows[i].data = nil end
  if not found then S.selected = nil end
  if #sets == 0 then
    S.empty:ClearAllPoints()
    S.empty:SetPoint("TOP", S.list, "TOPLEFT", S.w / 2, y - 8)
    S.empty:Show()
    y = y - 8 - num(try(S.empty.GetStringHeight, S.empty), 30) - 10
  else S.empty:Hide() end
  S.newRow:ClearAllPoints()
  S.newRow:SetPoint("TOPLEFT", S.list, "TOPLEFT", P.pad, y)
  y = y - P.row
  S.list.length = -y + 4
  S.clip.scrollTo(S.clip.offset)
  local sel
  for _, set in ipairs(sets) do if set.id == S.selected then sel = set end end
  -- another set than the one you're in, or that one with a piece changed by hand (Equip puts it back)
  local ready = sel ~= nil and not (active and active.id == sel.id and sel.worn)
  -- worn, but its talents or look aren't on: Equip puts them on
  local talents = sel ~= nil and C.needsTalentSwitch(sel.id)
  local look = sel and C.setLook(sel.id)
  local lookOff = look ~= nil and look.outfit ~= C.activeOutfit()
  if not lookOff and sel and not isNonCombatProfSet(sel) and (wearingProfSet() or isProfOnlyLook(C.activeOutfit(), sel)) then
    local savedLook = type(FantasyForceCharDB) == "table" and FantasyForceCharDB.lastCombatLook or nil
    if (look and look.outfit ~= nil) or (savedLook ~= nil and savedLook ~= C.activeOutfit()) then
      lookOff = true
    end
  end
  local pet = sel and C.setCompanion(sel.id)
  local petOff = pet ~= nil and not C.companionMatches(pet)
  local canEquip = (ready or talents or lookOff or petOff) and C.pendingSet ~= sel.id
  if S.equipVisual then S.equipVisual:SetEnabled(canEquip) end
  local eq = S.equip or C.ensureSetsEquipButton()
  if eq then
    -- a secure button: SetEnabled is refused in a fight too, not only SetAttribute
    if not lockedDown() and not inFight() then
      eq:SetEnabled(canEquip)
      eq:SetAttribute("macrotext", (sel and canEquip) and (C.setMacro(sel) or "") or "")
    end
  end
  S.save:SetEnabled(sel ~= nil)
  pcall(C.syncSetsEquip)
end

function C.hideSetLayers()
  local S = C.setsSheet
  if not S then return end
  if C.hidePetPicker then C.hidePetPicker() end
  if C.hideRegionLayers then C.hideRegionLayers() end
  if S.card then S.card:Hide() end
  if S.confirm then S.confirm:Hide() end
end

-- Asked first, as the game's own popups: a line and two buttons over the column's foot.
function C.makeSetConfirm(S, s)
  local f = C.framed(S, C.EDGES.tooltip, 16, C.INK.tip, { 0.9, 0.76, 0.45, 1 }, 4)
  try(f.SetFrameLevel, f, num(try(S.GetFrameLevel, S), 1) + 20)
  f:SetPoint("BOTTOMLEFT", s, "BOTTOMLEFT", 10, 14)
  f:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", -10, 14)
  f:SetHeight(84)
  try(f.EnableMouse, f, true)
  f.text = C.text(f, "body", 13, C.INK.text)
  f.text:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)
  f.text:SetWidth(s.w - 20 - 24)
  f.yes = ui.button(f, 0, 0, 80, "Save", function() local fn = f.onYes f:Hide() if fn then fn() end end)
  f.alt = ui.button(f, 0, 0, 80, "", function() local fn = f.onAlt f:Hide() if fn then fn() end end)
  f.no = ui.button(f, 0, 0, 80, "Cancel", function() f:Hide() end)
  f:Hide()
  S.confirm = f
end

-- alt, onAlt: a second answer beside the first (both wider, over Cancel); none: the first beside Cancel.
local function confirmSet(text, yes, onYes, alt, onAlt)
  local f = C.setsSheet.confirm
  f.text:SetText(text)
  f.yes:SetText(yes)
  f.onYes, f.onAlt = onYes, onAlt
  for _, b in ipairs({ f.yes, f.alt, f.no }) do b:ClearAllPoints() end
  if alt then
    f:SetHeight(110)
    f.alt:SetText(alt)
    f.yes:SetWidth(104)
    f.alt:SetWidth(104)
    f.yes:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -3, 38)
    f.alt:SetPoint("BOTTOMLEFT", f, "BOTTOM", 3, 38)
    f.no:SetPoint("BOTTOM", f, "BOTTOM", 0, 12)
    f.alt:Show()
  else
    f:SetHeight(84)
    f.yes:SetWidth(80)
    f.yes:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -3, 12)
    f.no:SetPoint("BOTTOMLEFT", f, "BOTTOM", 3, 12)
    f.alt:Hide()
  end
  f:Show()
end

-- Always clear stale Blizzard ignored-slot flags before saving so worn Shoulder (3), Shirt (4), Wrist (9), and Tabard
-- (19) are never silently skipped; ignore Shirt (4) or Tabard (19) ONLY when empty so switching never strips them.
-- leave: slots the set being saved has no say in ({ [slot] = true }), left out of it again.
local COSMETIC_SLOTS = { 4, 19 }
function C.prepareSlotsForSave(leave)
  if type(C_EquipmentSet) ~= "table" then return end
  try(C_EquipmentSet.ClearIgnoredSlotsForSave)
  for _, slot in ipairs(COSMETIC_SLOTS) do
    if try(GetInventoryItemID, "player", slot) == nil and not (leave and leave[slot]) then
      try(C_EquipmentSet.IgnoreSlotForSave, slot)
    end
  end
  for slot = 0, 19 do
    if leave and leave[slot] then try(C_EquipmentSet.IgnoreSlotForSave, slot) end
  end
end

-- The slots a set has no say in ({ [slot] = true }), and whether it's only some pieces (boots, gloves and a trinket):
-- a shirt or tabard left out is every set's own business, as C.prepareSlotsForSave leaves out an empty one.
function C.ignoredSlots(id)
  local out, partial = {}, false
  local got = type(C_EquipmentSet) == "table" and type(C_EquipmentSet.GetIgnoredSlots) == "function"
    and try(C_EquipmentSet.GetIgnoredSlots, id) or nil
  if C.secret(got) or type(got) ~= "table" then return out, false end
  for slot = 0, 19 do
    local v = got[slot]
    if not C.secret(v) and v == true then
      out[slot] = true
      if slot ~= 0 and slot ~= 4 and slot ~= 19 then partial = true end
    end
  end
  return out, partial
end

function C.askSaveSet()
  local S = C.setsSheet
  local id = S and S.selected
  if not id then return end
  local name, _, _, _, n = try(C_EquipmentSet.GetEquipmentSetInfo, id)
  if name == nil or C.secret(name) then name = "" end
  n = (not C.secret(n)) and num(n, 0) or 0
  C.hideSetLayers()
  local function save(leave)
    C.prepareSlotsForSave(leave)
    try(C_EquipmentSet.SaveEquipmentSet, id)
    C.chooseSet(id)
    C.drawSetsSoon()
  end
  local leave, partial = C.ignoredSlots(id)
  local ask = "Put what you wear now in " .. name .. "?"
  if partial and n > 0 then
    confirmSet(ask, n == 1 and "Its 1 piece" or ("Its " .. n .. " pieces"), function() save(leave) end,
      "Everything", function() save() end)
  else
    confirmSet(ask, "Save", function() save() end)
  end
end

-- The set card (the game's GearManagerPopupFrame): the set's name, an icon picker of your gear's icons and the game's
-- own, Save; Delete (asked first) for an old set. A name that another set has asks for another.
function C.makeSetCard(S, s)
  local P = C.SETS
  local f = C.framed(S, C.EDGES.tooltip, 16, C.INK.tip, { 0.9, 0.76, 0.45, 1 }, 4)
  try(f.SetFrameLevel, f, num(try(S.GetFrameLevel, S), 1) + 15)
  f:SetPoint("TOPLEFT", s, "TOPLEFT", 10, C.STATS.top - 6)
  f:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", -10, 14)
  try(f.EnableMouse, f, true)
  f.title = C.text(f, "heading", 15, C.INK.gold)
  f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)
  f.title:SetWidth(s.w - 20 - 24)
  try(f.title.SetWordWrap, f.title, false)
  f.label = C.text(f, "body", 11, C.INK.quiet)
  f.label:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -38)
  f.label:SetText("Name")
  f.name = ui.inputBox(f, 18, -54, s.w - 20 - 36, 16)
  f.name:SetScript("OnTextChanged", function() C.checkSetCard() end)
  f.name:SetScript("OnEnterPressed", function() if f.save:IsEnabled() then C.saveSetCard() end end)
  -- the question or pet picker over the card first, then the card (as C.closeLayer, which a focused box never reaches)
  f.name:SetScript("OnEscapePressed", function()
    if S.petPicker and S.petPicker:IsShown() then C.hidePetPicker()
    elseif S.confirm and S.confirm:IsShown() then S.confirm:Hide()
    else f:Hide() end
  end)
  f.note = C.text(f, "body", 11, C.INK.amber)
  f.note:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -78)
  f.note:SetWidth(s.w - 20 - 24)
  f.iconLabel = C.text(f, "body", 11, C.INK.quiet)
  f.iconLabel:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -96)
  f.iconLabel:SetText("Icon")
  f.icons = {}
  local gridW = P.across * P.cell + (P.across - 1) * P.cellGap
  local x0 = floor((s.w - 20 - gridW) / 2)
  for i = 1, P.icons do
    local b = x.newFrame("Button", nil, f)
    b:SetSize(P.cell, P.cell)
    local col, row = (i - 1) % P.across, floor((i - 1) / P.across)
    b:SetPoint("TOPLEFT", f, "TOPLEFT", x0 + col * (P.cell + P.cellGap), -114 - row * (P.cell + P.cellGap))
    b.icon = C.tex(b, "ARTWORK", 0)
    b.icon:SetAllPoints(b)
    b.lit = C.tex(b, "OVERLAY", 0, "Interface\\Buttons\\CheckButtonHilight", "ADD")
    b.lit:SetAllPoints(b)
    b.lit:Hide()
    local hl = C.tex(b, "HIGHLIGHT", 0, "Interface\\Buttons\\ButtonHilight-Square", "ADD")
    hl:SetAllPoints(b)
    b:SetScript("OnClick", function(self)
      f.icon = self.path
      C.checkSetCard()
    end)
    b:SetScript("OnEnter", function(self)
      if not self.lookName then x.hideTooltip() return end
      local tt = GameTooltip
      if not tt then return end
      try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
      try(tt.SetText, tt, "Look: " .. self.lookName)
      try(tt.Show, tt)
    end)
    b:SetScript("OnLeave", x.hideTooltip)
    f.icons[i] = b
  end
  -- With this set: its Gear, its Talents (None, or each of your groups by its points, the active one marked; one group
  -- only: a line why) and its Look (None, or each saved outfit by its icon and name, the one on now marked; none
  -- saved: a line where they're made), each a label at the left and its choices beside it (C.drawSetCardWith). The
  -- card keeps its size: more than fits scrolls.
  local ty = -114 - math.ceil(P.icons / P.across) * (P.cell + P.cellGap) - 8
  f.withLabel = C.text(f, "body", 11, C.INK.quiet)
  f.withLabel:SetPoint("TOPLEFT", f, "TOPLEFT", 12, ty)
  f.withLabel:SetText("With this set")
  local cardH = s.h + C.STATS.top - 6 - 14
  local clip = x.newFrame("Frame", nil, f)
  clip:SetPoint("TOPLEFT", f, "TOPLEFT", 8, ty - 18)
  clip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, P.withFoot)
  clip.view = cardH + ty - 18 - P.withFoot
  local list = x.newFrame("Frame", nil, clip)
  list:SetSize(s.w - 20 - 16, 10)
  C.scrolls(clip, list)
  f.withClip, f.withList, f.withW = clip, list, s.w - 20 - 16
  local function label(text)
    local t = C.text(list, "body", 11, C.INK.quiet)
    t:SetText(text)
    return t
  end
  f.gearLabel, f.talentsLabel, f.lookLabel, f.petLabel, f.profLabel = label("Gear"), label("Talents"), label("Look"), label("Pet"), label("Profession")
  f.gearText = C.text(list, "body", 12, C.INK.text)
  f.gearText:SetWidth(f.withW - P.withX - 4)
  try(f.gearText.SetWordWrap, f.gearText, false)
  f.talentsNote = C.text(list, "body", 12, C.INK.quiet)
  f.talentsNote:SetWidth(f.withW - P.withX - 4)
  f.lookNote = C.text(list, "body", 12, C.INK.quiet)
  f.lookNote:SetWidth(f.withW - P.withX - 4)
  f.talentRows, f.lookRows, f.profButtons = {}, {}, {}
  local petBtnW = math.max(80, f.withW - P.withX - 2)
  local pb = x.newFrame("Button", nil, list)
  pb:SetSize(petBtnW, 20)
  tagBox(pb)
  paintTag(pb, CHIP_OFF)
  C.addRowHover(pb)
  pb.icon = C.tex(pb, "ARTWORK", 0, PET_NONE_ICON)
  pb.icon:SetSize(16, 16)
  pb.icon:SetPoint("LEFT", pb, "LEFT", 4, 0)
  try(pb.icon.SetTexCoord, pb.icon, 0.07, 0.93, 0.07, 0.93)
  pb.arrow = C.text(pb, "body", 10, C.INK.quiet)
  pb.arrow:SetPoint("RIGHT", pb, "RIGHT", -5, 0)
  pb.arrow:SetText("v")
  pb.text:ClearAllPoints()
  pb.text:SetFontObject(C.font("body", 12))
  pb.text:SetJustifyH("LEFT")
  pb.text:SetPoint("LEFT", pb, "LEFT", 24, 0)
  pb.text:SetWidth(math.max(40, petBtnW - 38))
  try(pb.text.SetWordWrap, pb.text, false)
  pb.text:SetText("None")
  pb:SetScript("OnClick", function() C.togglePetPicker() end)
  ui.tip(pb, "Companion pet", function()
    if f.pet and f.pet.kind == "dismiss" then
      return "Dismisses any active vanity pet when this set is equipped. Click to change."
    elseif f.pet and f.pet.name then
      return "Summons " .. f.pet.name .. " when this set is equipped. Click to change."
    end
    return "None (don't change pet). Click to pick a vanity mini-pet for this set."
  end)
  f.petBtn = pb
  local function chip(text, w, onClick)
    local b = x.newFrame("Button", nil, list)
    b:SetSize(w, 19)
    tagBox(b)
    b.label = b.text
    b.label:SetText(text)
    local hl = C.tex(b, "HIGHLIGHT", 0, "Interface\\Buttons\\WHITE8X8")
    hl:SetAllPoints(b)
    hl:SetVertexColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3], 0.14)
    b:SetScript("OnClick", function(self)
      onClick(self)
      C.checkSetCard()
    end)
    return b
  end
  for i, ch in ipairs(PROF_CHOICES) do
    local b = chip(ch.label, ch.w, function(self) f.prof = self.profKey end)
    b.profKey = ch.key
    ui.tip(b, ch.full or ch.label, ch.key and ("Tag this set for " .. (ch.full or ch.label) .. ".") or "No profession tag.")
    f.profButtons[i] = b
  end
  -- on or off by itself: a set can be the Mounted one and a profession's too
  f.mountChip = chip("Mounted", MOUNT_TAG.w, function() f.mounted = not f.mounted end)
  ui.tip(f.mountChip, "Mounted", function()
    return (f.mounted and "On: it goes on when you mount up, and your own gear comes back when you get off. Click: off."
      or "Off. Click: wear this set whenever you mount up. Your own gear comes back when you get off.")
      .. " Beside a profession, or by itself."
  end)
  f.save = ui.button(f, 0, 0, 70, "Save", function() C.saveSetCard() end)
  f.cancel = ui.button(f, 0, 0, 70, "Cancel", function() f:Hide() end)
  f.delete = ui.button(f, 0, 0, 70, "Delete", function() C.askDeleteSet() end)
  f.save:ClearAllPoints()
  f.save:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, 12)
  f.cancel:ClearAllPoints()
  f.cancel:SetPoint("RIGHT", f.save, "LEFT", -4, 0)
  f.delete:ClearAllPoints()
  f.delete:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 12, 12)
  if f.HookScript then f:HookScript("OnHide", function() C.hidePetPicker() end) end
  f:Hide()
  S.card = f
  C.makePetPicker(S, f)
end

-- Scrollable, filterable vanity companion picker beside the Set editor card (combat-safe, non-secure).
function C.makePetPicker(S, card)
  local w, h = 224, 276
  local p = C.framed(S, C.EDGES.tooltip, 16, C.INK.tip, { 0.9, 0.76, 0.45, 1 }, 4)
  try(p.SetFrameLevel, p, num(try(S.GetFrameLevel, S), 1) + 25)
  p:SetSize(w, h)
  p:SetPoint("TOPRIGHT", card, "TOPLEFT", -6, -8)
  try(p.EnableMouse, p, true)
  p.title = C.text(p, "heading", 14, C.INK.gold)
  p.title:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -10)
  p.title:SetWidth(w - 44)
  try(p.title.SetWordWrap, p.title, false)
  p.title:SetText("Companion pet")
  p.close = ui.button(p, 0, 0, 22, "X", function() C.hidePetPicker() end, "Close")
  p.close:SetSize(20, 20)
  p.close:ClearAllPoints()
  p.close:SetPoint("TOPRIGHT", p, "TOPRIGHT", -10, -8)
  p.search = ui.inputBox(p, 16, -34, w - 32, 40)
  if p.search then
    try(p.search.SetAutoFocus, p.search, false)
    p.search:SetScript("OnTextChanged", function()
      if p.searchHint then
        local txt = str(p.search:GetText())
        if txt == "" then p.searchHint:Show() else p.searchHint:Hide() end
      end
      if p:IsShown() then C.drawPetPicker() end
    end)
    p.search:SetScript("OnEscapePressed", function(self)
      try(self.ClearFocus, self)
      C.hidePetPicker()
    end)
    p.searchHint = C.text(p.search, "body", 11, C.INK.quiet)
    p.searchHint:SetPoint("LEFT", p.search, "LEFT", 6, 0)
    p.searchHint:SetText("Filter pets...")
  end
  local clip = x.newFrame("Frame", nil, p)
  clip:SetPoint("TOPLEFT", p, "TOPLEFT", 8, -60)
  clip:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -8, 10)
  clip.view = h - 70
  local list = x.newFrame("Frame", nil, clip)
  list:SetSize(w - 16, 10)
  C.scrolls(clip, list)
  p.clip, p.list, p.listW, p.rows = clip, list, w - 16, {}
  p.empty = C.text(list, "body", 11, C.INK.quiet)
  p.empty:SetWidth(w - 32)
  p.empty:SetJustifyH("CENTER")
  p.empty:Hide()
  p:Hide()
  S.petPicker = p
  card.petPicker = p
  return p
end

local function petPickerRow(p, i)
  local r = p.rows[i]
  if r then return r end
  local rw = (p.listW or 208) - 4
  r = x.newFrame("Button", nil, p.list)
  r:SetSize(rw, 22)
  C.addRowHover(r)
  r.check = C.tex(r, "OVERLAY", 0, "Interface\\Buttons\\UI-CheckBox-Check")
  r.check:SetSize(14, 14)
  r.check:SetPoint("LEFT", r, "LEFT", 2, 0)
  r.icon = C.tex(r, "ARTWORK", 0, PET_DEFAULT_ICON)
  r.icon:SetSize(16, 16)
  r.icon:SetPoint("LEFT", r, "LEFT", 18, 0)
  try(r.icon.SetTexCoord, r.icon, 0.07, 0.93, 0.07, 0.93)
  r.badge = C.text(r, "body", 10, C.INK.green)
  r.badge:SetPoint("RIGHT", r, "RIGHT", -4, 0)
  r.badge:SetText("Out")
  r.badge:Hide()
  r.name = C.text(r, "body", 12, C.INK.text)
  r.name:SetJustifyH("LEFT")
  r.name:SetPoint("LEFT", r, "LEFT", 38, 0)
  r.name:SetWidth(math.max(40, rw - 68))
  try(r.name.SetWordWrap, r.name, false)
  r:SetScript("OnClick", function(self)
    local f = C.setsSheet and C.setsSheet.card
    if not f then return end
    if self.pickKind == "none" then
      f.pet = nil
    elseif self.pickKind == "dismiss" then
      f.pet = { kind = "dismiss", name = "Dismiss pet" }
    elseif self.petData then
      f.pet = copyPet(self.petData)
    end
    C.checkSetCard()
    C.hidePetPicker()
  end)
  p.rows[i] = r
  return r
end

function C.drawPetPicker()
  local S = C.setsSheet
  local p = S and S.petPicker
  local f = S and S.card
  if not p or not f then return end
  local query = p.search and str(p.search:GetText()):gsub("^%s+", ""):gsub("%s+$", ""):lower() or ""
  local function matches(text)
    if query == "" then return true end
    return tostring(text or ""):lower():find(query, 1, true) ~= nil
  end
  local owned = C.companions()
  local active = C.activeCompanion()
  local items = {}
  if query == "" or matches("None (don't change pet)") then
    items[#items + 1] = { pickKind = "none", label = "None (don't change pet)", icon = PET_NONE_ICON,
      checked = f.pet == nil, color = C.INK.quiet }
  end
  if query == "" or matches("Dismiss pet") then
    items[#items + 1] = { pickKind = "dismiss", label = "Dismiss pet", icon = PET_DISMISS_ICON,
      checked = f.pet ~= nil and f.pet.kind == "dismiss", color = C.INK.amber }
  end
  if active and active.name and (query == "" or matches("Current pet: " .. active.name)) then
    items[#items + 1] = { pickKind = "pet", pet = active, label = "Current pet: " .. active.name,
      icon = active.icon or PET_DEFAULT_ICON, checked = C.sameCompanion(f.pet, active),
      isOut = true, color = C.INK.gold }
  end
  local ownedShown = 0
  for _, pet in ipairs(owned) do
    if matches(pet.name) then
      ownedShown = ownedShown + 1
      items[#items + 1] = { pickKind = "pet", pet = pet, label = pet.name,
        icon = pet.icon or PET_DEFAULT_ICON, checked = C.sameCompanion(f.pet, pet),
        isOut = active ~= nil and C.sameCompanion(pet, active), color = C.INK.text }
    end
  end
  local y = -2
  for i, it in ipairs(items) do
    local r = petPickerRow(p, i)
    r.pickKind = it.pickKind
    r.petData = it.pet
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", p.list, "TOPLEFT", 2, y)
    r.icon:SetTexture(it.icon or PET_DEFAULT_ICON)
    r.name:SetText(it.label)
    r.name:SetTextColor(it.color[1], it.color[2], it.color[3])
    if it.checked then r.check:Show() else r.check:Hide() end
    if it.isOut then r.badge:Show() else r.badge:Hide() end
    local rw = (p.listW or 208) - 4
    r.name:SetWidth(math.max(40, rw - 38 - (it.isOut and 28 or 6)))
    r:Show()
    y = y - 22
  end
  for i = #items + 1, #p.rows do
    p.rows[i]:Hide()
    p.rows[i].petData = nil
    p.rows[i].pickKind = nil
  end
  if #owned == 0 then
    p.empty:SetText("No companion pets owned")
    p.empty:ClearAllPoints()
    p.empty:SetPoint("TOP", p.list, "TOPLEFT", (p.listW or 208) / 2, y - 6)
    p.empty:Show()
    y = y - 24
  elseif ownedShown == 0 then
    p.empty:SetText("No matching pets")
    p.empty:ClearAllPoints()
    p.empty:SetPoint("TOP", p.list, "TOPLEFT", (p.listW or 208) / 2, y - 6)
    p.empty:Show()
    y = y - 24
  else
    p.empty:Hide()
  end
  p.list.length = -y + 4
  p.list:SetHeight(math.max(10, p.list.length))
  p.clip.scrollTo(0)
end

function C.openPetPicker()
  local S = C.setsSheet
  local p = S and S.petPicker
  if not p then return end
  if S.card and S.card.name then try(S.card.name.ClearFocus, S.card.name) end
  if p.search then
    p.search:SetText("")
    try(p.search.ClearFocus, p.search)
    if p.searchHint then p.searchHint:Show() end
  end
  C.drawPetPicker()
  p:Show()
end

function C.hidePetPicker()
  local S = C.setsSheet
  local p = S and S.petPicker
  if not p then return end
  if p.search then try(p.search.ClearFocus, p.search) end
  p:Hide()
end

function C.togglePetPicker()
  local S = C.setsSheet
  local p = S and S.petPicker
  if not p then return end
  if p:IsShown() then C.hidePetPicker() else C.openPetPicker() end
end

local function validSetIcon(v)
  if v == nil then return false end
  if C.secret and C.secret(v) then return false end
  if v == "" or v == 0 then return false end
  return type(v) == "number" or type(v) == "string"
end

local function isQuestionIcon(v)
  if v == 134400 or v == x.QUESTION_ICON then return true end
  if type(v) == "string" then
    local low = v:lower()
    if low == "interface\\icons\\inv_misc_questionmark" or low == "inv_misc_questionmark" or low == "134400" then
      return true
    end
  end
  return false
end

-- The picker's icons: the edited set's own icon (if any), your saved Looks' icons, then your gear's, then the game's
-- own list (GetMacroIcons), else the card's own few. Also returns a map of Look icons to their outfit names.
function C.setIcons(currentIcon)
  local out, seen, lookNames = {}, {}, {}
  local function add(v)
    if validSetIcon(v) and not seen[v] and #out < C.SETS.icons then seen[v] = true out[#out + 1] = v end
  end
  if validSetIcon(currentIcon) then add(currentIcon) end
  if C.looksReady() then
    for _, o in ipairs(C.outfits()) do
      local ic = o.icon
      if validSetIcon(ic) and not isQuestionIcon(ic) then
        if o.name and o.name ~= "" and not lookNames[ic] then lookNames[ic] = o.name end
        add(ic)
      end
    end
  end
  for slot = 1, 19 do add(try(GetInventoryItemTexture, "player", slot)) end
  local game = type(GetMacroIcons) == "function" and try(GetMacroIcons)
  if type(game) == "table" then for _, v in ipairs(game) do add(v) end end
  for _, name in ipairs(SET_ICONS) do add("Interface\\Icons\\" .. name) end
  return out, lookNames
end

function C.openSetCard(set)
  local S = C.setsSheet
  local f = S.card
  C.hideSetLayers()
  f.set = set
  f.title:SetText(set and set.name or "New set")
  f.name:SetText(set and set.name or "")
  local cur = set and set.icon or nil
  if not validSetIcon(cur) then cur = nil end
  local icons, lookNames = C.setIcons(cur)
  f.icon = cur or icons[1]
  for i, b in ipairs(f.icons) do
    b.path = icons[i]
    b.lookName = b.path ~= nil and lookNames[b.path] or nil
    if b.path ~= nil then b.icon:SetTexture(b.path) b:Show() else b:Hide() end
  end
  if set then f.delete:Show() else f.delete:Hide() end
  local tie = set and C.setTalents(set.id)
  f.talents = tie and tie.group or 0
  local look = set and C.setLook(set.id)
  f.look = look and look.outfit or 0
  f.pet = set and C.setCompanion(set.id) or nil
  f.prof = set and C.setProfession(set.id) or nil
  f.mounted = set ~= nil and C.isMountedSet(set.id)
  C.drawSetCardWith()
  f:Show()
  try(f.name.SetFocus, f.name)
  C.checkSetCard()
end

-- One of the card's choice rows (a talent group, an outfit): the game's check when picked, its picture (outfits),
-- its name, and a green mark on the one on now ("Active", "Worn"). pick(r) when clicked.
local function choiceRow(f, rows, i, picture, now, pick)
  local r = rows[i]
  if r then return r end
  local P = C.SETS
  r = x.newFrame("Button", nil, f.withList)
  r:SetSize(f.withW - P.withX, P.withRow - 1)
  C.addRowHover(r)
  r.check = C.tex(r, "OVERLAY", 0, "Interface\\Buttons\\UI-CheckBox-Check")
  r.check:SetSize(16, 16)
  r.check:SetPoint("LEFT", r, "LEFT", 0, 0)
  local nameX = 18
  if picture then
    r.icon = C.tex(r, "ARTWORK", 0)
    r.icon:SetSize(16, 16)
    r.icon:SetPoint("LEFT", r, "LEFT", 18, 0)
    try(r.icon.SetTexCoord, r.icon, 0.07, 0.93, 0.07, 0.93)
    nameX = 38
  end
  r.now = C.text(r, "body", 11, C.INK.green)
  r.now:SetPoint("RIGHT", r, "RIGHT", -2, 0)
  r.now:SetText(now)
  r.name = C.text(r, "body", 13, C.INK.text)
  r.name:SetPoint("LEFT", r, "LEFT", nameX, 0)
  r.name:SetWidth(f.withW - P.withX - nameX - 40)
  try(r.name.SetWordWrap, r.name, false)
  r:SetScript("OnClick", function(self)
    pick(self)
    C.checkSetCard()
  end)
  rows[i] = r
  return r
end

-- The card's With this set, laid out down its list: Gear (what you wear now, or the set's pieces); Talents (none on a
-- client without the calls; one group: a line why; two: None and each group); Look (none on a client without
-- outfits, or with transmog off; none saved: a line where they're made; else None and each outfit). A label at the
-- left of each, its choices beside it; more than fits scrolls.
function C.drawSetCardWith()
  local f = C.setsSheet.card
  local P = C.SETS
  local list, y = f.withList, 0
  local function place(label, h)
    label:ClearAllPoints()
    label:SetPoint("TOPLEFT", list, "TOPLEFT", 4, y - 4)
    label:Show()
  end
  local function row(r)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", list, "TOPLEFT", P.withX, y)
    r:Show()
    y = y - P.withRow
  end
  local function note(t, text)
    t:SetText(text)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", list, "TOPLEFT", P.withX, y - 3)
    t:Show()
    y = y - math.max(P.withRow, num(try(t.GetStringHeight, t), 14) + 7)
  end
  -- Gear
  local set = f.set
  local n = set and select(5, try(C_EquipmentSet.GetEquipmentSetInfo, set.id))
  n = tonumber(n)
  place(f.gearLabel)
  f.gearText:SetText(not set and "What you wear now" or (n and (n .. (n == 1 and " piece" or " pieces"))) or "Its gear")
  f.gearText:ClearAllPoints()
  f.gearText:SetPoint("TOPLEFT", list, "TOPLEFT", P.withX, y - 3)
  y = y - P.withRow - 4
  -- Talents
  for _, r in ipairs(f.talentRows) do r:Hide() end
  f.talentsNote:Hide()
  local groups = C.talentGroups()
  if not C.talentsReady() or groups < 1 then
    f.talentsLabel:Hide()
  else
    place(f.talentsLabel)
    if groups < 2 then
      note(f.talentsNote, "One set of talents: dual spec isn't unlocked.")
    else
      local active = C.activeTalents()
      for i = 0, groups do
        local r = choiceRow(f, f.talentRows, i + 1, false, "Active", function(self) f.talents = self.group end)
        r.group = i
        r.name:SetText(i == 0 and "None" or C.talentLabel(i))
        if i > 0 and i == active then r.now:Show() else r.now:Hide() end
        row(r)
      end
    end
    y = y - 4
  end
  -- Look
  for _, r in ipairs(f.lookRows) do r:Hide() end
  f.lookNote:Hide()
  if not C.looksReady() then
    f.lookLabel:Hide()
  else
    place(f.lookLabel)
    local outfits = C.outfits()
    if #outfits == 0 then
      note(f.lookNote, "None saved yet: save one at a transmogrifier.")
    else
      local on = C.activeOutfit()
      for i = 0, #outfits do
        local o = outfits[i]
        local r = choiceRow(f, f.lookRows, i + 1, true, "Worn", function(self) f.look = self.outfit end)
        r.outfit = o and o.id or 0
        r.name:SetText(o and o.name or "None")
        r.icon:SetTexture(o and (o.icon or x.QUESTION_ICON) or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
        if o and o.id == on then r.now:Show() else r.now:Hide() end
        row(r)
      end
    end
    y = y - 4
  end
  -- Pet (Companion / vanity mini-pet)
  if f.petLabel and f.petBtn then
    place(f.petLabel)
    f.petBtn:ClearAllPoints()
    f.petBtn:SetPoint("TOPLEFT", list, "TOPLEFT", P.withX, y - 1)
    f.petBtn:Show()
    y = y - P.withRow - 4
  end
  -- Profession tag (None + all 10 professions) wrapped cleanly into compact rows below the Pet picker
  if f.profLabel and f.profButtons then
    place(f.profLabel)
    y = y - 16
    local px, maxW = 4, (f.withW or 224) - 2
    local function put(b, w)
      if px > 4 and (px + w) > maxW then
        px = 4
        y = y - 22
      end
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", list, "TOPLEFT", px, y)
      b:Show()
      px = px + w + 4
    end
    for i, b in ipairs(f.profButtons) do put(b, PROF_CHOICES[i].w) end
    put(f.mountChip, MOUNT_TAG.w)
    y = y - 24
  end
  list.length = -y + 4
  list:SetHeight(math.max(10, list.length))
  f.withClip.scrollTo(0)
end

-- Save waits for a name no other set has, saying why.
function C.checkSetCard()
  local f = C.setsSheet.card
  local name = (str(f.name:GetText()):gsub("^%s+", ""):gsub("%s+$", ""))
  local other = name ~= "" and try(C_EquipmentSet.GetEquipmentSetID, name)
  local taken = other ~= nil and other ~= false and not (f.set and other == f.set.id)
  f.note:SetText(taken and "A set by that name is saved already." or "")
  f.save:SetEnabled(name ~= "" and not taken)
  for _, b in ipairs(f.icons) do if b.path ~= nil and b.path == f.icon then b.lit:Show() else b.lit:Hide() end end
  for _, r in ipairs(f.talentRows) do if r.group == (f.talents or 0) then r.check:Show() else r.check:Hide() end end
  for _, r in ipairs(f.lookRows) do if r.outfit == (f.look or 0) then r.check:Show() else r.check:Hide() end end
  if f.petBtn then
    local pet = f.pet
    if pet and pet.kind == "dismiss" then
      f.petBtn.icon:SetTexture(PET_DISMISS_ICON)
      f.petBtn.text:SetText("Dismiss pet")
      f.petBtn.text:SetTextColor(C.INK.amber[1], C.INK.amber[2], C.INK.amber[3])
    elseif pet and pet.name then
      f.petBtn.icon:SetTexture(pet.icon or PET_DEFAULT_ICON)
      f.petBtn.text:SetText(pet.name)
      f.petBtn.text:SetTextColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3])
    else
      f.petBtn.icon:SetTexture(PET_NONE_ICON)
      f.petBtn.text:SetText("None")
      f.petBtn.text:SetTextColor(C.INK.quiet[1], C.INK.quiet[2], C.INK.quiet[3])
    end
  end
  for _, b in ipairs(f.profButtons or {}) do
    paintTag(b, b.profKey ~= f.prof and CHIP_OFF or b.profKey and PROF_META[b.profKey] or CHIP_NONE)
  end
  paintTag(f.mountChip, f.mounted and MOUNT_TAG or CHIP_OFF)
end

-- Save: the game's set (made or changed), and its talents and look kept beside it when the card offered them.
function C.saveSetCard()
  local f = C.setsSheet.card
  local name = (str(f.name:GetText()):gsub("^%s+", ""):gsub("%s+$", ""))
  if name == "" or not f.save:IsEnabled() then return end
  local id
  local wasMounted = f.set ~= nil and C.isMountedSet(f.set.id) -- asked before a new name loses it
  if f.set then
    id = f.set.id
    local chosen = C.chosenSet()
    try(C_EquipmentSet.ModifyEquipmentSet, id, name, f.icon)
    if chosen and chosen.id == id then FantasyForceCharDB.activeSet = { id = id, name = name } end
  else
    C.prepareSlotsForSave()
    try(C_EquipmentSet.CreateEquipmentSet, name, f.icon)
    id = try(C_EquipmentSet.GetEquipmentSetID, name)
  end
  local g = C.talentGroups() >= 2 and (f.talents or 0) > 0 and f.talents or nil
  local look = C.looksReady() and (f.look or 0) ~= 0 and f.look or nil
  local pet = type(f.pet) == "table" and VALID_PET_KINDS[f.pet.kind] and copyPet(f.pet) or nil
  local prof = VALID_PROFS[f.prof] and f.prof or nil
  if id ~= nil then
    if C.talentGroups() >= 2 then C.tieTalents(id, name, g) end
    if C.looksReady() then C.tieLook(id, name, look) end
    C.setCompanionTag(id, pet, name)
    C.setProfessionTag(id, prof)
    if f.mounted then C.setMountedSet(id, name) elseif wasMounted then C.setMountedSet(nil) end
    if not f.set then C.chooseSet(id) end -- made of what you wear: the set you're in
  else
    -- a set just made: tied, and the one you're in, once the game gives it its id
    C.pendingTie = { name = name, group = g, look = look, pet = pet, prof = prof, mounted = f.mounted }
  end
  f:Hide()
  C.drawSetsSoon()
end

function C.askDeleteSet()
  local S = C.setsSheet
  local set = S.card.set
  if not set then return end
  confirmSet("Delete " .. set.name .. "? Its gear stays where it is.", "Delete", function()
    if C.isMountedSet(set.id) then C.setMountedSet(nil) end
    local chosen = C.chosenSet()
    if chosen and chosen.id == set.id then C.chooseSet(nil) end
    try(C_EquipmentSet.DeleteEquipmentSet, set.id)
    C.tieTalents(set.id, nil, nil)
    C.tieLook(set.id, nil, nil)
    C.setCompanionTag(set.id, nil)
    C.setProfessionTag(set.id, nil)
    S.card:Hide()
    if S.selected == set.id then S.selected = nil end
    C.drawSetsSoon()
  end)
end

-- The sets over the hero: one small icon (the worn set's own; the game's sets picture when none is worn) by the
-- hero's top left, opening the sets as a radial round the hero (C.radial, the animation picker's part): each its icon
-- and name, the worn one marked; a click puts it on as Equip does.
function C.makeSetsButton()
  local rim = C.box and C.box.rim
  if not rim then return end
  local b = ui.iconButton(rim, SIDEBAR, 26, function()
    local w = C.activeSet()
    return "Equipment sets" .. (w and (": " .. w.name) or "")
  end, "Click: put on another set. Kept as the game's own sets.", function() C.toggleRadial(C.setsRadial) x.hideTooltip() end)
  if not b then return end
  b:SetPoint("TOPLEFT", rim, "TOPLEFT", 10, -10)
  local f = C.tex(b, "OVERLAY", 0, "Interface\\Buttons\\UI-Quickslot2")
  f:SetPoint("CENTER", b, "CENTER", 0, -1)
  f:SetSize(46, 46)
  C.setsButton = b
  C.setsRadial = C.radial(C.box, {
    from = b,
    choices = function() return C.equipmentSets() end,
    current = function() local w = C.activeSet() return w and w.id end,
    pick = function(set) C.equipSet(set.id) end })
end

function C.drawSetsButton()
  local b = C.setsButton
  if not b then return end
  if not C.setsReady() or #C.equipmentSets() == 0 then
    b:Hide()
    if C.setsRadial and C.setsRadial:IsShown() then C.setsRadial:Hide() end
    return
  end
  local w = C.activeSet()
  if w and w.icon then
    b.icon:SetTexture(w.icon)
    try(b.icon.SetTexCoord, b.icon, 0, 1, 0, 1)
    if b.hl then b.hl:SetTexture(w.icon) end
  else
    b.icon:SetTexture(SIDEBAR)
    try(b.icon.SetTexCoord, b.icon, 0.015625, 0.53125, 0.46875, 0.60546875)
  end
  b:Show()
end

C.sheetMakers[#C.sheetMakers + 1] = function(s)
  C.makeSetsSheet(s)
  C.makeSetsButton()
end
C.sheetDraw.sets = function() C.drawSets() end

-- (A bar is CharTabs.lua's C.statusBar, one part for every bar on the page: the pet's experience, a reputation's
-- standing, a skill's rank, a best stat's target.)

-- A sheet's title and what's under it, at the column's title row (as Best stats).
local function sheetTitle(S, s, text)
  local t = C.text(S, "heading", 18, C.INK.gold)
  t:SetPoint("TOPLEFT", s, "TOPLEFT", C.STATS.pad, -10 + C.STATS.top)
  t:SetWidth(s.w - 2 * C.STATS.pad)
  try(t.SetWordWrap, t, false)
  t:SetText(text or "")
  return t
end

-- ----------------------------------------------------------------- the titles --
-- The game's titles pane: the ones you've earned (No title first, the rest by name), the one worn checked; a click
-- wears it (SetCurrentTitle; -1 for none). Your name as others see it (UnitPVPName) at the top.
C.TITLES = { row = 24, listTop = -58 }
function C.makeTitlesSheet(s)
  local T = C.sheets.titles
  C.titlesSheet = T
  T.w, T.rows = s.w, {}
  T.title = sheetTitle(T, s, "Titles")
  T.now = C.text(T, "body", 13, C.INK.text)
  T.now:SetPoint("TOPLEFT", T.title, "BOTTOMLEFT", 0, -3)
  T.now:SetWidth(s.w - 2 * C.STATS.pad)
  try(T.now.SetWordWrap, T.now, false)
  local clip = x.newFrame("Frame", nil, T)
  clip:SetPoint("TOPLEFT", s, "TOPLEFT", 0, C.STATS.top + C.TITLES.listTop)
  clip:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 0, C.INNER)
  clip.view = s.h + C.STATS.top + C.TITLES.listTop - C.INNER
  T.list = x.newFrame("Frame", nil, clip)
  T.list:SetSize(s.w, 10)
  C.scrolls(clip, T.list)
  T.clip = clip
  T.empty = C.text(T.list, "body", 12, C.INK.quiet)
  T.empty:SetWidth(s.w - 2 * C.STATS.pad - 8)
  T.empty:SetJustifyH("CENTER")
  T.empty:SetText("No titles yet. The titles you earn show here, to wear the one you like.")
end

function C.knownTitles()
  local list = {}
  for i = 1, num(try(GetNumTitles), 0) do
    if try(IsTitleKnown, i) then
      local name, isTitle = try(GetTitleName, i)
      if type(name) == "string" and isTitle then
        list[#list + 1] = { id = i, name = (name:gsub("^%s+", ""):gsub("%s+$", "")) }
      end
    end
  end
  table.sort(list, function(a, b) return a.name < b.name end)
  return list
end

function C.drawTitles()
  local T = C.titlesSheet
  if not T then return end
  local P = C.TITLES
  T.now:SetText(str(try(UnitPVPName, "player")) ~= "" and try(UnitPVPName, "player") or x.readName())
  local list = C.knownTitles()
  local cur = num(try(GetCurrentTitle), -1)
  local rows = {}
  if #list > 0 then
    rows[1] = { id = -1, name = "No title" }
    for _, t in ipairs(list) do rows[#rows + 1] = t end
  end
  local worn = -1
  for _, t in ipairs(list) do if t.id == cur then worn = cur end end
  local y = -2
  for i, t in ipairs(rows) do
    local r = T.rows[i]
    if not r then
      r = x.newFrame("Button", nil, T.list)
      r:SetSize(T.w - 2 * C.SETS.pad, P.row)
      C.addRowHover(r)
      r.lit = C.tex(r, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
      r.lit:SetAllPoints(r)
      r.lit:SetVertexColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3], 0.12)
      r.check = C.tex(r, "OVERLAY", 0, "Interface\\Buttons\\UI-CheckBox-Check")
      r.check:SetSize(18, 18)
      r.check:SetPoint("LEFT", r, "LEFT", 4, 0)
      r.name = C.text(r, "body", 13, C.INK.text)
      r.name:SetPoint("LEFT", r, "LEFT", 26, 0)
      r.name:SetWidth(T.w - 2 * C.SETS.pad - 32)
      try(r.name.SetWordWrap, r.name, false)
      r:SetScript("OnClick", function(self)
        if not self.titleId then return end
        try(SetCurrentTitle, self.titleId)
        if not C.quiet then ff.panel.sound("igMainMenuOptionCheckBoxOff", 857) end
        C.hooked(C.drawTitles)
      end)
      T.rows[i] = r
    end
    r.titleId = t.id
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", T.list, "TOPLEFT", C.SETS.pad, y)
    r.name:SetText(t.name)
    local on = t.id == worn
    local c = on and C.INK.gold or (t.id == -1 and C.INK.quiet or C.INK.text)
    r.name:SetTextColor(c[1], c[2], c[3])
    if on then r.check:Show() r.lit:Show() else r.check:Hide() r.lit:Hide() end
    r:Show()
    y = y - P.row
  end
  for i = #rows + 1, #T.rows do T.rows[i]:Hide() T.rows[i].titleId = nil end
  if #rows == 0 then
    T.empty:ClearAllPoints()
    T.empty:SetPoint("TOP", T.list, "TOPLEFT", T.w / 2, y - 8)
    T.empty:Show()
    y = y - 8 - num(try(T.empty.GetStringHeight, T.empty), 30)
  else T.empty:Hide() end
  T.list.length = -y + 4
  T.clip.scrollTo(T.clip.offset)
end
C.sheetDraw.titles = function() C.drawTitles() end

-- -------------------------------------------------------------------- the pet --
-- The game's pet sheet: its name, level and family; its experience on a bar; loyalty and happiness (the game's words,
-- in its colours); its stats.
local HAPPY = { { "Unhappy", C.INK.amber }, { "Content", { 1, 0.86, 0.3 } }, { "Happy", C.INK.green } }
C.PET_STATS = { { "Strength", 1 }, { "Agility", 2 }, { "Stamina", 3 }, { "Intellect", 4 }, { "Spirit", 5 },
  { "Health" }, { "Armor" }, { "Attack Power" }, { "Damage" } }
function C.makePetSheet(s)
  local P = C.sheets.pet
  C.petSheet = P
  P.name = sheetTitle(P, s, "")
  P.sub = C.text(P, "body", 12, C.INK.quiet)
  P.sub:SetPoint("TOPLEFT", P.name, "BOTTOMLEFT", 0, -3)
  local pad = C.STATS.pad
  P.xpLabel = C.text(P, "body", 11, C.INK.quiet)
  P.xpLabel:SetPoint("TOPLEFT", s, "TOPLEFT", pad, C.STATS.top - 52)
  P.xpLabel:SetText("Experience")
  P.xp = C.statusBar(P, s.w - 2 * pad, C.LIST.barH, C.LIST.barText)
  P.xp:SetPoint("TOPLEFT", s, "TOPLEFT", pad, C.STATS.top - 68)
  P.loyalty = C.text(P, "body", 12, C.INK.text)
  P.loyalty:SetPoint("TOPLEFT", s, "TOPLEFT", pad, C.STATS.top - 94)
  P.happy = C.text(P, "body", 12, C.INK.green)
  P.happy:SetPoint("TOPRIGHT", s, "TOPRIGHT", -pad, C.STATS.top - 94)
  P.happy:SetJustifyH("RIGHT")
  P.rows = {}
  for i, st in ipairs(C.PET_STATS) do
    local y = C.STATS.top - 124 - (i - 1) * 20
    local r = {}
    r.name = C.text(P, "body", 13, C.INK.text)
    r.name:SetPoint("TOPLEFT", s, "TOPLEFT", pad + 4, y)
    r.value = C.text(P, "body", 13, C.INK.gold)
    r.value:SetPoint("TOPRIGHT", s, "TOPRIGHT", -pad - 4, y)
    r.value:SetJustifyH("RIGHT")
    r.name:SetText(st[1])
    P.rows[i] = r
  end
end

function C.drawPet()
  local P = C.petSheet
  if not P then return end
  local name = try(UnitName, "pet")
  P.name:SetText(str(name))
  local family = str(try(UnitCreatureFamily, "pet"))
  local level = try(UnitLevel, "pet")
  P.sub:SetText("Level " .. tostring(level or "?") .. (family ~= "" and (" " .. family) or ""))
  local cur, max = try(GetPetExperience)
  cur, max = num(cur, 0), num(max, 0)
  if max > 0 then
    P.xp:set(cur / max, { 0.58, 0.0, 0.55 }, cur .. " / " .. max)
    P.xp:Show() P.xpLabel:Show()
  else P.xp:Hide() P.xpLabel:Hide() end
  local loyalty = try(GetPetLoyalty) or (type(C_PetInfo) == "table" and try(C_PetInfo.GetPetLoyalty))
  P.loyalty:SetText(str(loyalty))
  local h = HAPPY[num((try(GetPetHappiness)), 0)]
  if h then
    P.happy:SetText(h[1])
    P.happy:SetTextColor(h[2][1], h[2][2], h[2][3])
    P.happy:Show()
  else P.happy:Hide() end
  -- a value the game hides in a fight is left blank, never counted with
  local function whole(v)
    if C.secret(v) then return "" end
    v = tonumber(v)
    return v and tostring(floor(v + 0.5)) or ""
  end
  for i, st in ipairs(C.PET_STATS) do
    local v
    if st[2] then local _, eff = try(UnitStat, "pet", st[2]) v = whole(eff)
    elseif st[1] == "Health" then v = whole((try(UnitHealthMax, "pet")))
    elseif st[1] == "Armor" then local _, eff = try(UnitArmor, "pet") v = whole(eff)
    elseif st[1] == "Attack Power" then
      local base, pos, neg = try(UnitAttackPower, "pet")
      v = whole(num(base, 0) + num(pos, 0) + num(neg, 0))
    elseif st[1] == "Damage" then
      local lo, hi = try(UnitDamage, "pet")
      v = (tonumber(lo) and tonumber(hi)) and (whole(lo) .. " - " .. whole(hi)) or ""
    end
    P.rows[i].value:SetText(v or "")
  end
end
C.sheetDraw.pet = function() C.drawPet() end

C.sheetMakers[#C.sheetMakers + 1] = function(s)
  C.makeTitlesSheet(s)
  C.makePetSheet(s)
end

-- ------------------------------------------------------------------ the sheets --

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
  C.drawSetsButton()
  pcall(C.syncSetsEquip)
end)

table.insert(C.hooks.hide, function()
  C.hideSetLayers() -- a question left open isn't there when the page opens again
  pcall(C.syncSetsEquip)
end)

if type(C.syncUse) == "function" then
  local origSyncUse = C.syncUse
  C.syncUse = function(...)
    local ok, err = pcall(origSyncUse, ...)
    pcall(C.syncSetsEquip)
    if not ok then error(err, 0) end
  end
end

if type(C.closeLayer) == "function" then
  local origCloseLayer = C.closeLayer
  C.closeLayer = function(...)
    if C.setsSheet and C.setsSheet.petPicker and C.setsSheet.petPicker:IsShown() then
      C.hidePetPicker()
      return true
    end
    return origCloseLayer(...)
  end
end

-- what changes the column: a pet coming or going; the sets changed (here or in the game's window), one put on; a
-- fight's end puts on the set that waited for it
C.sheetWatch = x.newFrame("Frame", nil, UIParent)
if C.sheetWatch then
  for _, ev in ipairs({ "PLAYER_LOGIN", "UNIT_PET", "PET_UI_UPDATE", "EQUIPMENT_SETS_CHANGED", "EQUIPMENT_SWAP_FINISHED",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ALIVE", "PLAYER_UNGHOST", "KNOWN_TITLES_UPDATE", "UNIT_NAME_UPDATE", "UNIT_HAPPINESS", "UNIT_PET_EXPERIENCE",
    "ACTIVE_TALENT_GROUP_CHANGED", "TRANSMOG_DISPLAYED_OUTFIT_CHANGED", "TRANSMOG_OUTFITS_CHANGED",
    "COMPANION_UPDATE", "PET_JOURNAL_LIST_UPDATE" }) do
    pcall(C.sheetWatch.RegisterEvent, C.sheetWatch, ev)
  end
  C.sheetWatch:SetScript("OnEvent", function(_, ev, a, b)
    if ev == "PLAYER_LOGIN" or ev == "EQUIPMENT_SETS_CHANGED" then C.syncProfNames() end
    if ev == "PLAYER_LOGIN" then
      C.ensureAllLookButtons()
      C.recordCombatState()
      return
    end
    if ev == "PLAYER_REGEN_DISABLED" then
      C._enteringCombat = true
      if not lockedDown() and C.setsSheet and C.setsSheet.equip then
        local eq = C.setsSheet.equip
        eq:SetAttribute("macrotext", "")
        if eq:IsShown() then
          if C.setsSheet.equipVisual then try(C.setsSheet.equipVisual.UnlockHighlight, C.setsSheet.equipVisual) end
          eq:Hide()
        end
        eq._at = nil
      end
      return
    end
    if ev == "PLAYER_REGEN_ENABLED" then
      C._enteringCombat = false
      C.ensureAllLookButtons()
      C.ensureSetsEquipButton()
      C.syncSwaps(ev)
      C.drawSetsSoon()
      pcall(C.syncSetsEquip)
      return
    end
    if ev == "PLAYER_ALIVE" or ev == "PLAYER_UNGHOST" then
      C.syncSwaps(ev)
      C.drawSetsSoon()
      return
    end
    if ev == "ACTIVE_TALENT_GROUP_CHANGED" then
      switchOver()
      -- which set you're in may turn on your talents, and with it the gear to go back to
      C.recordCombatState()
      if ns.fishingMode and type(ns.fishingMode.recordCombatState) == "function" then
        pcall(ns.fishingMode.recordCombatState)
      end
      C.drawSetsSoon()
      notifyPie()
      return
    end
    if ev == "EQUIPMENT_SETS_CHANGED" and C.pendingTie then
      -- a set just made: its talents and look beside it, once the game has given it an id
      local t = C.pendingTie
      local id = try(C_EquipmentSet.GetEquipmentSetID, t.name)
      if id ~= nil then
        C.pendingTie = nil
        if t.group then C.tieTalents(id, t.name, t.group) end
        if t.look then C.tieLook(id, t.name, t.look) end
        if t.pet then C.setCompanionTag(id, t.pet, t.name) end
        if t.prof then C.setProfessionTag(id, t.prof) end
        if t.mounted then C.setMountedSet(id, t.name) end
        C.chooseSet(id)
      end
    end
    if ev == "COMPANION_UPDATE" or ev == "PET_JOURNAL_LIST_UPDATE" then
      C.drawSetsSoon()
      if C.setsSheet and C.setsSheet.petPicker and C.setsSheet.petPicker:IsShown() then
        C.hooked(C.drawPetPicker)
      end
      return
    end
    if ev == "TRANSMOG_OUTFITS_CHANGED" then C.ensureAllLookButtons() C.drawSetsSoon() notifyPie() return end
    if ev == "TRANSMOG_DISPLAYED_OUTFIT_CHANGED" then noteSwapSettled() C.recordCombatState() C.drawSetsSoon() return end
    if ev == "EQUIPMENT_SWAP_FINISHED" and not C.secret(a) and a then
      noteSwapSettled()
      local sid = (not C.secret(b)) and tonumber(b) or nil
      C.swapOn = nil
      local r = mountSwap()
      local mountedFinished = false
      if r and sid ~= nil and sid == r.id then
        mountWearSettled = true
        mountedFinished = true
        if told(IsMounted) == false then
          pcall(C.syncMount, ev)
        end
      end
      r = mountSwap()
      if r and r.restoring and C.isMountSwap(sid) and select(2, toRestore(r)) == 0 then
        if sid then C.lastSet = sid end
        swapDone(r, sid)
      else
        local rg = ns.regionGear
        if mountedFinished and r and sid ~= nil and sid == r.id then
          if rg and type(rg.showSetBanner) == "function" then
            pcall(rg.showSetBanner, { id = sid, reason = "mount" })
          end
        end
        C.mountPicked(sid)
        if sid then C.chooseSet(sid) end
        C.recordCombatState()
        if sid and not inFight() then closeOtherProfUIs(C.setProfession(sid)) end
        if ns.regionGear and type(ns.regionGear.onSetChanged) == "function" then
          local wantBanner = sid ~= nil and not C.isMountSwap(sid)
          if wantBanner and type(rg.queueSetBanner) == "function" then
            pcall(rg.queueSetBanner, { id = sid, reason = "equip" })
          end
          pcall(rg.onSetChanged, sid)
          if wantBanner and type(rg.flushSetBanner) == "function" then
            pcall(rg.flushSetBanner)
          end
        end
      end
    end
    if ev == "EQUIPMENT_SETS_CHANGED" or ev == "EQUIPMENT_SWAP_FINISHED" then C.drawSetsSoon() notifyPie() return end
    C.refreshSoon()
  end)
end
