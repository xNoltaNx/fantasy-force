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

-- (rows 14.7: a mage's whole sheet fits with Haste and Defense in, as Forever's reads give them [ST])
C.ALL = { row = 14.7, head = 17, pad = 14 }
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
    if self.statKey == "sp" then pcall(C.spTip, self) end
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
    local h = big and 26 or P.row
    r.stripe:ClearAllPoints()
    r.stripe:SetPoint("TOPLEFT", a.content, "TOPLEFT", 8, y)
    r.stripe:SetSize(w - 16, h)
    if n % 2 == 0 and not big then r.stripe:Show() else r.stripe:Hide() end
    if key == "sp" and not big then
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
C.SETS = { listTop = -72, row = 44, icon = 32, pad = 12, cell = 32, cellGap = 4, across = 8, icons = 64,
  shortCell = 24, shortGap = 5, shortMax = 4, withX = 50, withRow = 21, withFoot = 42 }
C.sheetDraw, C.sheetMakers = C.sheetDraw or {}, C.sheetMakers or {}
local SET_WEAPONS = { 16, 17, 18 }
-- the icon picker's own, after your gear's, where the client hasn't the game's icon lists (GetMacroIcons)
local SET_ICONS = {
  "INV_Chest_Cloth_17", "INV_Staff_13", "Spell_Fire_FlameBolt", "Spell_Frost_FrostBolt02",
  "Spell_Arcane_PortalOrgrimmar", "Spell_Holy_MagicalSentry", "Spell_Nature_Polymorph", "Spell_Shadow_Twilight",
  "INV_Chest_Cloth_38", "INV_Sword_04", "Ability_Warrior_DefensiveStance", "Ability_Stealth",
  "INV_Misc_Book_09", "INV_Misc_Bag_10", "INV_Misc_Gem_Ruby_01", "Trade_Fishing",
  "Trade_Engraving", "INV_Misc_Head_Dragon_01", "Ability_Mount_Raptor", "INV_Misc_Rune_01",
  "Spell_Nature_Regeneration", "INV_Helmet_36", "Ability_Hunter_SniperShot", "INV_Crown_02",
  "Spell_Fire_Volcano", "Spell_Frost_FrostArmor02", "Spell_Arcane_TeleportStormwind", "Spell_Nature_Lightning",
  "Spell_Holy_FlashHeal", "Spell_Shadow_Metamorphosis", "Spell_Magic_MageArmor", "INV_Axe_09",
  "Spell_Frost_SummonWaterElemental", "Spell_Holy_PowerWordShield", "Spell_Nature_Thorns", "INV_Misc_Gem_Sapphire_01",
  "INV_Misc_Fish_13", "INV_Potion_54", "INV_Drink_18", "INV_Misc_Food_15",
  "Trade_Alchemy", "Trade_BlackSmithing", "Trade_Engineering", "Trade_Tailoring",
  "INV_Misc_ArmorKit_09", "INV_Misc_Herb_BlackLotus", "Trade_Mining", "INV_Misc_Map_01",
  "INV_Misc_Bandage_12", "INV_Misc_Coin_02", "INV_Box_01", "INV_Scroll_03",
  "INV_Chest_Plate08", "INV_Gauntlets_26", "INV_Misc_PocketWatch_01", "INV_Misc_Trophy_Argent",
}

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
    local name, icon, setID, worn, n, _, bags, lost = try(C_EquipmentSet.GetEquipmentSetInfo, id)
    if name then
      local sid = tonumber(setID) or id
      out[#out + 1] = { id = sid, key = sid, name = name, icon = icon, worn = worn and true or false, items = num(n, 0),
        bags = num(bags, 0), missing = num(lost, 0) }
    end
  end
  return out
end

-- The set on you: the last one put on while it's all still worn, else the first worn; nil when none is.
function C.wornSet()
  local first
  for _, s in ipairs(C.equipmentSets()) do
    if s.worn then
      if s.id == C.lastSet then return s end
      first = first or s
    end
  end
  return first
end

local function inFight() return try(InCombatLockdown) or try(UnitAffectingCombat, "player") end

-- Puts a set on, its tied talents and look with it (C.applySetTalents, C.applySetLook; what they say, one line by the
-- hero's foot). In a fight: its weapons now, the rest when the fight ends (C.pendingSet).
function C.equipSet(id)
  if not C.setsReady() or id == nil then return end
  if inFight() then
    local items = try(C_EquipmentSet.GetItemIDs, id) or {}
    for _, slot in ipairs(SET_WEAPONS) do
      local want = tonumber(items[slot])
      if want and want > 1 and try(GetInventoryItemID, "player", slot) ~= want then try(EquipItemByName, want, slot) end
    end
    C.pendingSet = id
  else
    C.pendingSet = nil
    C.lastSet = id
    if type(C.recordCombatState) == "function" then
      pcall(C.recordCombatState)
    end
    if ns.fishingMode and type(ns.fishingMode.recordCombatState) == "function" then
      pcall(ns.fishingMode.recordCombatState)
    end
    try(C_EquipmentSet.UseEquipmentSet, id)
    C.onSetEquipped(id)
  end
  local line = C.applySetTalents(id)
  if line then C.say(nil, line) end
  C.drawSetsSoon()
end

-- ------------------------------------------------------------ talents with a set --
-- Forever's dual spec, as its own talent frame has it (Blizzard_PlayerSpells/Camelot): two groups of talents, one
-- active, switched by C_SpecializationInfo.SetActiveSpecGroup (a short cast, never in a fight; Forever has no loadouts
-- and no /usetalents). A set may have one tied to it (the Director, 17 Dec: "can we tie talent's to gear sets too? so
-- we swap talents and gear?"), kept for the character beside the set: FantasyForceCharDB.setTalents[set id] =
-- { name = the set's name, group }. Putting the set on, from the page, the radial or the RP pie (ns.ff.applySetTalents),
-- switches them too; in a fight, once it's over.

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
  if C.setsReady() and try(C_EquipmentSet.GetEquipmentSetInfo, id) ~= kept.name then return nil end
  return { group = g, label = C.talentLabel(g) }
end

-- Ties a group to a set (group nil: none).
function C.tieTalents(id, name, group)
  id = tonumber(id)
  if not id then return end
  ties()[id] = group and { name = name, group = group } or nil
end

-- A set's talents on, when they aren't: a short cast (the game's own bar shows it); in a fight, once it's over. The
-- line to show, or nil.
function C.applySetTalents(id)
  local t = C.setTalents(id)
  if not t or t.group == C.activeTalents() or t.group == C.switching then return nil end
  if inFight() then
    C.pendingTalents = t.group
    return t.label .. " talents once the fight's over."
  end
  return C.switchTalents(t.group)
end

function C.switchTalents(group)
  C.switching = group
  try(C_SpecializationInfo.SetActiveSpecGroup, group)
  return C.talentLabel(group) .. " talents: a short cast, stand still."
end

-- For the RP pie (RpPieSets.lua): a set's tied talents, and switching them with it.
ff.setTalents = function(id) return C.setTalents(id) end
ff.applySetTalents = function(id) return C.applySetTalents(id) end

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
  if C.setsReady() and try(C_EquipmentSet.GetEquipmentSetInfo, id) ~= kept.name then return nil end
  for _, o in ipairs(C.outfits()) do
    if o.id == kept.outfit then return { outfit = o.id, name = o.name, label = o.name, icon = o.icon, index = o.index } end
  end
  return nil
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
  { key = nil,              label = "None",      full = "None",           w = 38 },
  { key = "fishing",        label = "Fishing",   full = "Fishing",        w = 48 },
  { key = "cooking",        label = "Cooking",   full = "Cooking",        w = 50 },
  { key = "firstaid",       label = "First Aid", full = "First Aid",      w = 54 },
  { key = "alchemy",        label = "Alchemy",   full = "Alchemy",        w = 51 },
  { key = "enchanting",     label = "Enchant",   full = "Enchanting",     w = 49 },
  { key = "engineering",    label = "Engineer",  full = "Engineering",    w = 53 },
  { key = "blacksmithing",  label = "Smith",     full = "Blacksmithing",  w = 44 },
  { key = "tailoring",      label = "Tailoring", full = "Tailoring",      w = 52 },
  { key = "leatherworking", label = "Leather",   full = "Leatherworking", w = 50 },
  { key = "smelting",       label = "Smelting",  full = "Smelting",       w = 52 },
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

-- Returns "fishing" | "cooking" | "firstaid" | ... | nil for an Equipment Set (table or numeric setId).
function C.setProfession(setOrId)
  local id = setIdOf(setOrId)
  if id == nil then return nil end
  local kept = type(FantasyForceCharDB) == "table" and type(FantasyForceCharDB.setProfs) == "table"
    and FantasyForceCharDB.setProfs[id]
  return VALID_PROFS[kept] and kept or nil
end

-- Validates and persists a set's profession tag (nil / "" / "none" clears the tag).
function C.setProfessionTag(setId, prof)
  local id = setIdOf(setId)
  if id == nil then return nil end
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
  notifyPie()
  return tag
end

-- Finds the Equipment Set tagged for profKey (accepts canonical keys and friendly names like "First Aid"),
-- preferring an already-worn tagged set when multiple exist, else the first match, or nil.
function C.setForProfession(profKey)
  local key = normProfKey(profKey)
  if not key then return nil end
  local first, worn
  for _, set in ipairs(C.equipmentSets()) do
    if C.setProfession(set.id) == key then
      if set.worn then
        if set.id == C.lastSet then return set end
        worn = worn or set
      end
      first = first or set
    end
  end
  return worn or first
end

local function isProfOnlyLook(outfitId, wornNonProf)
  if outfitId == nil then return false end
  if wornNonProf then
    local wl = C.setLook(wornNonProf.id)
    if wl and wl.outfit == outfitId then return false end
  end
  for _, s in ipairs(C.equipmentSets()) do
    if C.setProfession(s.id) ~= nil then
      local l = C.setLook(s.id)
      if l and l.outfit == outfitId then return true end
    end
  end
  return false
end

local function wearingProfSet()
  local worn = C.wornSet()
  if worn then return C.setProfession(worn.id) ~= nil end
  if C.lastSet ~= nil and C.setProfession(C.lastSet) ~= nil then return true end
  return false
end

-- Persists last non-profession Equipment Set ID and active Transmog outfit ID whenever wearing a non-profession set
-- (or when no profession set is active), never overwriting combat state with a profession set or profession-only look.
function C.recordCombatState()
  if ns.fishingMode and type(ns.fishingMode.isActive) == "function" and ns.fishingMode.isActive() then return end
  local worn = C.wornSet()
  if worn and C.setProfession(worn.id) ~= nil then return end
  if not worn and C.lastSet ~= nil and C.setProfession(C.lastSet) ~= nil then return end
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
-- untagged or Fishing. Reused by C.profTownMacro and Trade Ads.
function C.profTownSwapMacro(profKey)
  local key = normProfKey(profKey)
  if not key or key == "fishing" then return nil end
  local set = C.setForProfession(key)
  if not set or type(set.name) ~= "string" or set.name == "" then return nil end
  local macro = appendMacroLine(nil, "/equipset [nocombat,resting] " .. set.name)
  local lookLine = conditionalClick(C.lookMacro(set.id, true), "nocombat,resting")
  if lookLine then macro = appendMacroLine(macro, lookLine) end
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
  if savedSetId ~= nil and C.setProfession(savedSetId) == nil then
    for _, s in ipairs(C.equipmentSets()) do
      if s.id == savedSetId then combatSet = s break end
    end
  end
  local macro
  if combatSet and type(combatSet.name) == "string" and combatSet.name ~= "" then
    macro = appendMacroLine(macro, "/equipset [nocombat] " .. combatSet.name)
  end
  local rawLook = combatSet and C.lookMacro(combatSet.id, true) or nil
  if not rawLook and savedLookId ~= nil then
    rawLook = C.lookMacroForOutfit(savedLookId, true)
  end
  local lookLine = conditionalClick(rawLook, "nocombat")
  if lookLine then macro = appendMacroLine(macro, lookLine) end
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
function C.onSetEquipped(setOrId, speak)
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
  local prof = C.setProfession(set)
  if ns.fishingMode and type(ns.fishingMode.onSetEquipped) == "function" then
    pcall(ns.fishingMode.onSetEquipped, set, speak)
  end
  closeOtherProfUIs(prof)
end

-- Secure macro body for a set: /equipset <name>, plus /click FantasyForceLookBtn_<index> when its tied look isn't on
-- (or forced when restoring a non-profession set from a profession set, falling back to lastCombatLook if untied),
-- plus /cast [nocombat] <SpellName> when tagged for any crafting profession.
function C.setMacro(set, force)
  if type(set) ~= "table" then return nil end
  local parts = {}
  if type(set.name) == "string" and set.name ~= "" then
    parts[#parts + 1] = "/equipset " .. set.name
  end
  local prof = C.setProfession(set)
  local restoringFromProf = (prof == nil) and (wearingProfSet() or isProfOnlyLook(C.activeOutfit()))
  local lookLine = set.id ~= nil and C.lookMacro(set.id, force or restoringFromProf) or nil
  if not lookLine and restoringFromProf then
    local savedLook = type(FantasyForceCharDB) == "table" and FantasyForceCharDB.lastCombatLook or nil
    if savedLook ~= nil then
      lookLine = C.lookMacroForOutfit(savedLook, true)
    end
  end
  if lookLine then parts[#parts + 1] = lookLine end
  local pm = prof and PROF_META[prof]
  if pm and pm.spell then
    parts[#parts + 1] = "/cast [nocombat] " .. pm.spell
  end
  if #parts == 0 then return nil end
  return table.concat(parts, "\n")
end

-- Never call protected C_TransmogOutfitInfo.ChangeToOutfit directly from insecure Lua; looks swap via C.lookMacro.
function C.applySetLook()
  return nil
end

-- For the RP pie (RpPieSets.lua, RpPieRing.lua) and FishingMode.lua: tied look, profession tag, and secure macros.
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
ff.onSetEquipped = function(setOrId, speak) return C.onSetEquipped(setOrId, speak) end

function C.drawSetsSoon()
  if C.setsSheet and C.setsSheet:IsVisible() then C.hooked(C.drawSets) end
  C.hooked(C.drawSetsButton)
end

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
  ui.tip(r.cog, "Name and icon", "Change this set's name, icon, talents or look, or delete it.")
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
  badge.bg = C.tex(badge, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
  badge.bg:SetAllPoints(badge)
  badge.edges = {}
  for idx, pts in ipairs({
    { "TOPLEFT", "TOPRIGHT", nil, 1 },
    { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
    { "TOPLEFT", "BOTTOMLEFT", 1, nil },
    { "TOPRIGHT", "BOTTOMRIGHT", 1, nil },
  }) do
    local e = C.tex(badge, "BORDER", 0, "Interface\\Buttons\\WHITE8X8")
    e:SetPoint(pts[1], badge, pts[1], 0, 0)
    e:SetPoint(pts[2], badge, pts[2], 0, 0)
    if pts[3] then e:SetWidth(pts[3]) end
    if pts[4] then e:SetHeight(pts[4]) end
    badge.edges[idx] = e
  end
  badge.text = C.text(badge, "body", 10, C.INK.gold)
  badge.text:SetPoint("CENTER", badge, "CENTER", 0, 0)
  badge:Hide()
  r.profBadge = badge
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
    local p = r.data and C.setProfession(r.data.id)
    if t then with[#with + 1] = t.label .. " talents" end
    if l then with[#with + 1] = "the " .. l.name .. " look" end
    if p and PROF_META[p] then with[#with + 1] = PROF_META[p].label .. " mode" end
    return (#with > 0 and ("With it: " .. table.concat(with, ", ") .. ".\n") or "")
      .. "Click: pick it (Equip, Save). Double-click: put it on. Drag it to your action bars."
  end)
  S.rows[i] = r
  return r
end

local function lockedDown() return try(InCombatLockdown) and true or false end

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
  local strata = (C.USE and C.USE.strata) or "DIALOG"
  local level = (C.USE and C.USE.level) or 1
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
    if down or not S.selected or inFight() then return end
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
    if inFight() then
      C.equipSet(S.selected)
      return
    end
    C.pendingSet = nil
    C.lastSet = S.selected
    local line = C.applySetTalents(S.selected)
    if line then C.say(nil, line) end
    C.onSetEquipped(S.selected)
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
  local modalUp = (S.card and S.card:IsShown()) or (S.confirm and S.confirm:IsShown())
  local want = sheetUp and not modalUp and not C._enteringCombat and not inFight() and vis:IsEnabled()
  if sheetUp then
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
    C.equipSet(S.selected)
    if inFight() and not (C.noteView and C.noteView:IsShown()) then
      C.say(nil, "Can't swap sets in combat: weapons swapped; full set goes on when the fight ends.")
    end
  end, "Put on the picked set. In a fight, its weapons now and the rest when the fight ends.")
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
  local sets = C.equipmentSets()
  local y, found = -2, false
  for i, set in ipairs(sets) do
    local r = setRow(S, i)
    r.data = set
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", S.list, "TOPLEFT", P.pad, y)
    r.icon:SetTexture(set.icon or x.QUESTION_ICON)
    r.name:SetText(set.name)
    local text, c
    if C.pendingSet == set.id then text, c = "Goes on when the fight ends", C.INK.amber
    elseif set.worn then text, c = "Worn", C.INK.green
    else
      local parts = {}
      if set.bags > 0 then parts[#parts + 1] = set.bags .. " in your bags" end
      if set.missing > 0 then parts[#parts + 1] = set.missing .. " missing" end
      text, c = #parts > 0 and table.concat(parts, ", ") or "", set.missing > 0 and C.INK.amber or C.INK.quiet
    end
    local tie = C.setTalents(set.id)
    if tie then text = (text ~= "" and (text .. " · ") or "") .. tie.label end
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
      r.profBadge.bg:SetVertexColor(pm.fill[1], pm.fill[2], pm.fill[3], pm.fill[4])
      for _, e in ipairs(r.profBadge.edges) do e:SetVertexColor(pm.edge[1], pm.edge[2], pm.edge[3], pm.edge[4]) end
      r.profBadge.text:SetText(pm.badge or pm.label)
      r.profBadge.text:SetTextColor(pm.text[1], pm.text[2], pm.text[3])
      r.profBadge:Show()
    elseif r.profBadge then
      r.profBadge:Hide()
    end
    local tw = r.textW - (look and 22 or 0)
    r.name:SetWidth(math.max(40, tw - (badgeW > 0 and (badgeW + 4) or 0)))
    r.state:SetWidth(tw)
    r.state:SetText(text)
    r.state:SetTextColor(c[1], c[2], c[3])
    local picked = S.selected == set.id
    if picked then found = true r.lit:Show() r.cog:Show() else r.lit:Hide() r.cog:Hide() end
    if set.worn and not picked then r.check:Show() else r.check:Hide() end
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
  local ready = sel ~= nil and not sel.worn
  -- worn, but its talents or look aren't on: Equip puts them on
  local tie = sel and C.setTalents(sel.id)
  local talents = tie ~= nil and tie.group ~= C.activeTalents() and tie.group ~= C.switching
  local look = sel and C.setLook(sel.id)
  local lookOff = look ~= nil and look.outfit ~= C.activeOutfit()
  if not lookOff and sel and C.setProfession(sel.id) == nil and (wearingProfSet() or isProfOnlyLook(C.activeOutfit())) then
    local savedLook = type(FantasyForceCharDB) == "table" and FantasyForceCharDB.lastCombatLook or nil
    if (look and look.outfit ~= nil) or (savedLook ~= nil and savedLook ~= C.activeOutfit()) then
      lookOff = true
    end
  end
  local canEquip = (ready or talents or lookOff) and C.pendingSet ~= sel.id
  if S.equipVisual then S.equipVisual:SetEnabled(canEquip) end
  local eq = S.equip or C.ensureSetsEquipButton()
  if eq then
    eq:SetEnabled(canEquip)
    if not lockedDown() and not inFight() then
      eq:SetAttribute("macrotext", (sel and canEquip) and (C.setMacro(sel) or "") or "")
    end
  end
  S.save:SetEnabled(sel ~= nil)
  pcall(C.syncSetsEquip)
end

function C.hideSetLayers()
  local S = C.setsSheet
  if not S then return end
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
  f.no = ui.button(f, 0, 0, 80, "Cancel", function() f:Hide() end)
  f.yes:ClearAllPoints()
  f.yes:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -3, 12)
  f.no:ClearAllPoints()
  f.no:SetPoint("BOTTOMLEFT", f, "BOTTOM", 3, 12)
  f:Hide()
  S.confirm = f
end

local function confirmSet(text, yes, onYes)
  local f = C.setsSheet.confirm
  f.text:SetText(text)
  f.yes:SetText(yes)
  f.onYes = onYes
  f:Show()
end

-- Always clear stale Blizzard ignored-slot flags before saving so worn Shoulder (3), Shirt (4), Wrist (9), and Tabard
-- (19) are never silently skipped; ignore Shirt (4) or Tabard (19) ONLY when empty so switching never strips them.
local COSMETIC_SLOTS = { 4, 19 }
function C.prepareSlotsForSave()
  if type(C_EquipmentSet) ~= "table" then return end
  try(C_EquipmentSet.ClearIgnoredSlotsForSave)
  for _, slot in ipairs(COSMETIC_SLOTS) do
    if try(GetInventoryItemID, "player", slot) == nil then
      try(C_EquipmentSet.IgnoreSlotForSave, slot)
    end
  end
end

function C.askSaveSet()
  local S = C.setsSheet
  local id = S and S.selected
  if not id then return end
  local name = try(C_EquipmentSet.GetEquipmentSetInfo, id) or ""
  C.hideSetLayers()
  confirmSet("Put what you wear now in " .. name .. "?", "Save", function()
    C.prepareSlotsForSave()
    try(C_EquipmentSet.SaveEquipmentSet, id)
    C.drawSetsSoon()
  end)
end

local function addBorderEdges(frame, color, layer, sub)
  local edges = {}
  local r, g, b, a = color[1], color[2], color[3], color[4] or 1
  for idx, pts in ipairs({
    { "TOPLEFT", "TOPRIGHT", nil, 1 },
    { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
    { "TOPLEFT", "BOTTOMLEFT", 1, nil },
    { "TOPRIGHT", "BOTTOMRIGHT", 1, nil },
  }) do
    local e = C.tex(frame, layer or "BORDER", sub or 0, "Interface\\Buttons\\WHITE8X8")
    e:SetPoint(pts[1], frame, pts[1], 0, 0)
    e:SetPoint(pts[2], frame, pts[2], 0, 0)
    if pts[3] then e:SetWidth(pts[3]) end
    if pts[4] then e:SetHeight(pts[4]) end
    e:SetVertexColor(r, g, b, a)
    edges[idx] = e
  end
  return edges
end

local function setBorderColor(edges, color)
  if not edges then return end
  local r, g, b, a = color[1], color[2], color[3], color[4] or 1
  for _, e in ipairs(edges) do e:SetVertexColor(r, g, b, a) end
end

local function cursorY()
  local _, cy = try(GetCursorPosition)
  return num(cy, 0) / num(try(UIParent.GetEffectiveScale, UIParent), 1)
end

-- Slim antique-gold scrollbar (recessed track + draggable/clickable thumb) plus optional bottom scroll-more cue
-- (dark-gradient fade strip + warm-gold chevron pill) wired into clip.scrollTo so every scroll updates live.
local function attachScrollChrome(parent, clip, list, opts)
  opts = opts or {}
  local step = opts.step or 30
  local trackOffsetX = opts.trackOffsetX or 8
  local track = x.newFrame("Button", nil, parent)
  track:SetPoint("TOPRIGHT", clip, "TOPRIGHT", trackOffsetX, 0)
  track:SetPoint("BOTTOMRIGHT", clip, "BOTTOMRIGHT", trackOffsetX, 0)
  track:SetWidth(6)
  try(track.EnableMouse, track, true)
  try(track.EnableMouseWheel, track, true)
  track.bg = C.tex(track, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
  track.bg:SetAllPoints(track)
  track.bg:SetVertexColor(0.03, 0.025, 0.02, 0.90)
  track.edges = addBorderEdges(track, { 0.56, 0.45, 0.25, 0.52 })

  local thumb = x.newFrame("Button", nil, track)
  thumb:SetSize(4, 24)
  thumb:SetPoint("TOP", track, "TOP", 0, -1)
  try(thumb.EnableMouse, thumb, true)
  try(thumb.EnableMouseWheel, thumb, true)
  thumb.bg = C.tex(thumb, "ARTWORK", 0, "Interface\\Buttons\\WHITE8X8")
  thumb.bg:SetAllPoints(thumb)
  thumb.shine = C.tex(thumb, "ARTWORK", 1, "Interface\\Buttons\\WHITE8X8")
  thumb.shine:SetPoint("TOPLEFT", thumb, "TOPLEFT", 0, 0)
  thumb.shine:SetPoint("TOPRIGHT", thumb, "TOPRIGHT", 0, 0)
  thumb.shine:SetHeight(1)
  thumb.shine:SetVertexColor(1, 0.94, 0.72, 0.55)

  local function paintThumb(lit)
    if lit then
      thumb.bg:SetVertexColor(1, 0.86, 0.48, 1)
    else
      thumb.bg:SetVertexColor(0.86, 0.68, 0.32, 0.92)
    end
  end
  paintThumb(false)

  local function scrollWheel(_, delta)
    clip.scrollTo((clip.offset or 0) - num(delta, 0) * step)
  end
  track:SetScript("OnMouseWheel", scrollWheel)
  thumb:SetScript("OnMouseWheel", scrollWheel)

  thumb:SetScript("OnEnter", function() thumb.hovered = true paintThumb(true) end)
  thumb:SetScript("OnLeave", function() thumb.hovered = false if not thumb.dragging then paintThumb(false) end end)
  thumb:SetScript("OnMouseDown", function(self)
    self.dragging = true
    self.dragY = cursorY()
    self.dragOffset = clip.offset or 0
    paintThumb(true)
    self:SetScript("OnUpdate", function(s)
      local maxS = clip.maxScroll or 0
      local travel = s.travel or 0
      if maxS <= 0 or travel <= 0 then return end
      local dy = s.dragY - cursorY()
      clip.scrollTo(s.dragOffset + (dy / travel) * maxS)
    end)
  end)
  local function stopDrag(self)
    self.dragging = false
    self:SetScript("OnUpdate", nil)
    paintThumb(self.hovered)
  end
  thumb:SetScript("OnMouseUp", stopDrag)
  thumb:SetScript("OnHide", stopDrag)

  track:SetScript("OnMouseDown", function(self)
    local maxS = clip.maxScroll or 0
    if maxS <= 0 then return end
    local top = num(try(self.GetTop, self), 0)
    local h = num(try(self.GetHeight, self), clip.view or 100)
    if h <= 0 then return end
    local frac = math.max(0, math.min(1, (top - cursorY()) / h))
    clip.scrollTo(frac * maxS)
  end)

  local more
  if opts.moreCue then
    more = x.newFrame("Button", nil, parent)
    try(more.SetFrameLevel, more, num(try(clip.GetFrameLevel, clip), 1) + 6)
    more:SetPoint("BOTTOMLEFT", clip, "BOTTOMLEFT", 0, 0)
    more:SetPoint("BOTTOMRIGHT", clip, "BOTTOMRIGHT", 0, 0)
    more:SetHeight(32)
    try(more.EnableMouse, more, true)
    try(more.EnableMouseWheel, more, true)
    more.fade = C.fadeTex(more, "ARTWORK", 0, C.INK.tip, 0.96, "up")
    more.fade:SetAllPoints(more)
    local pill = x.newFrame("Frame", nil, more)
    pill:SetSize(96, 16)
    pill:SetPoint("BOTTOM", more, "BOTTOM", 0, 2)
    pill.bg = C.tex(pill, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
    pill.bg:SetAllPoints(pill)
    pill.bg:SetVertexColor(0.10, 0.08, 0.045, 0.96)
    pill.edges = addBorderEdges(pill, { 0.88, 0.70, 0.34, 0.94 })
    pill.glow = C.tex(pill, "OVERLAY", 0, "Interface\\Buttons\\WHITE8X8")
    pill.glow:SetAllPoints(pill)
    pill.glow:SetVertexColor(1, 0.88, 0.52, 0.18)
    pill.glow:Hide()
    local chev = C.tex(pill, "ARTWORK", 1, C.MEDIA .. "CharChevron")
    chev:SetSize(9, 9)
    chev:SetPoint("LEFT", pill, "LEFT", 8, 0)
    chev:SetVertexColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3], 1)
    local down = C.WAY_COORDS and C.WAY_COORDS.down
    if down then try(chev.SetTexCoord, chev, down[1], down[2], down[3], down[4], down[5], down[6], down[7], down[8]) end
    local lbl = C.text(pill, "body", 10, C.INK.gold)
    lbl:SetPoint("LEFT", chev, "RIGHT", 4, 0)
    lbl:SetText("More below")
    more.pill, more.chev, more.label = pill, chev, lbl
    more:SetScript("OnEnter", function() pill.glow:Show() end)
    more:SetScript("OnLeave", function() pill.glow:Hide() end)
    more:SetScript("OnClick", function() clip.scrollTo((clip.offset or 0) + 64) end)
    more:SetScript("OnMouseWheel", scrollWheel)
    more:Hide()
  end

  local baseScrollTo = clip.scrollTo
  function clip.scrollTo(v)
    baseScrollTo(v)
    local view = clip.view or num(try(clip.GetHeight, clip), 100)
    local len = list.length or 0
    local maxScroll = math.max(0, len - view)
    clip.maxScroll = maxScroll
    if maxScroll > 1 then
      local trackH = math.max(24, view)
      local innerH = math.max(18, trackH - 2)
      local thumbH = math.max(20, math.min(innerH, floor(innerH * (view / math.max(1, len)) + 0.5)))
      local travel = math.max(0, innerH - thumbH)
      local ty = maxScroll > 0 and floor(travel * ((clip.offset or 0) / maxScroll) + 0.5) or 0
      thumb.travel = travel
      thumb:SetSize(4, thumbH)
      thumb:ClearAllPoints()
      thumb:SetPoint("TOP", track, "TOP", 0, -1 - ty)
      thumb:Show()
      track:Show()
    else
      thumb.travel = 0
      track:Hide()
    end
    if more then
      if maxScroll > 2 and (clip.offset or 0) < maxScroll - 2 then
        more:Show()
      else
        more:Hide()
      end
    end
  end
  clip.scrollTo(clip.offset or 0)
  return track, thumb, more
end

local function paintIconToggle(f)
  local btn = f and f.iconBtn
  if not btn then return end
  local open = f.iconPop and f.iconPop:IsShown() and true or false
  local coords = C.WAY_COORDS and (open and C.WAY_COORDS.up or C.WAY_COORDS.down)
  if coords and btn.arrow then
    try(btn.arrow.SetTexCoord, btn.arrow, coords[1], coords[2], coords[3], coords[4], coords[5], coords[6], coords[7], coords[8])
  end
  local edge = (open or btn.hovered) and { 1, 0.84, 0.42, 1 } or { 0.78, 0.62, 0.30, 0.95 }
  setBorderColor(btn.edges, edge)
  if not btn.pressed then
    local bg = open and { 0.20, 0.15, 0.08, 0.98 } or { 0.14, 0.11, 0.065, 0.96 }
    btn.bg:SetVertexColor(bg[1], bg[2], bg[3], bg[4])
  end
end

function C.closeSetIconPicker()
  local S = C.setsSheet
  local f = S and S.card
  if not f then return end
  if f.iconPop then f.iconPop:Hide() end
  if f.iconCatch then f.iconCatch:Hide() end
  paintIconToggle(f)
end

function C.openSetIconPicker()
  local S = C.setsSheet
  local f = S and S.card
  if not f or not f.iconPop then return end
  if f.iconCatch then f.iconCatch:Show() end
  f.iconPop:Show()
  if f.iconClip and f.iconClip.scrollTo then f.iconClip.scrollTo(0) end
  paintIconToggle(f)
end

function C.toggleSetIconPicker()
  local S = C.setsSheet
  local f = S and S.card
  if not f or not f.iconPop then return end
  if f.iconPop:IsShown() then C.closeSetIconPicker() else C.openSetIconPicker() end
end

-- The set card (the game's GearManagerPopupFrame): the set's name, a compact 1-row icon bar (current preview, Icon
-- button opening the large scrollable grid popover, and a Transmog/Look shortlist), Save; Delete (asked first) for an
-- old set. A name that another set has asks for another.
function C.makeSetCard(S, s)
  local P = C.SETS
  local f = C.framed(S, C.EDGES.tooltip, 16, C.INK.tip, { 0.9, 0.76, 0.45, 1 }, 4)
  local cardLevel = num(try(S.GetFrameLevel, S), 1) + 15
  try(f.SetFrameLevel, f, cardLevel)
  f:SetPoint("TOPLEFT", s, "TOPLEFT", 10, C.STATS.top - 6)
  f:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", -10, 14)
  try(f.EnableMouse, f, true)
  f.title = C.text(f, "heading", 15, C.INK.gold)
  f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)
  f.title:SetWidth(s.w - 20 - 24)
  try(f.title.SetWordWrap, f.title, false)
  f.label = C.text(f, "body", 11, C.INK.quiet)
  f.label:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -36)
  f.label:SetText("Name")
  f.name = ui.inputBox(f, 18, -52, s.w - 20 - 36, 16)
  f.name:SetScript("OnTextChanged", function() C.checkSetCard() end)
  f.name:SetScript("OnEnterPressed", function() if f.save:IsEnabled() then C.saveSetCard() end end)
  f.name:SetScript("OnEscapePressed", function()
    if f.iconPop and f.iconPop:IsShown() then C.closeSetIconPicker() else f:Hide() end
  end)
  f.note = C.text(f, "body", 11, C.INK.amber)
  f.note:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -74)
  f.note:SetWidth(s.w - 20 - 24)
  -- Compact 1-row Icon bar: selected icon preview + brass Icon toggle button + Transmog/Look quick-pick shortlist
  f.iconLabel = C.text(f, "body", 11, C.INK.quiet)
  f.iconLabel:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -90)
  f.iconLabel:SetText("Icon")
  f.shortLabel = C.text(f, "body", 11, C.INK.quiet)
  f.shortLabel:SetPoint("TOPLEFT", f, "TOPLEFT", 113, -90)
  f.shortLabel:SetText("Looks")

  local prev = x.newFrame("Button", nil, f)
  prev:SetSize(26, 26)
  prev:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -107)
  prev.bg = C.tex(prev, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
  prev.bg:SetAllPoints(prev)
  prev.bg:SetVertexColor(0.03, 0.025, 0.02, 0.96)
  prev.edges = addBorderEdges(prev, { 0.88, 0.72, 0.36, 0.98 })
  prev.icon = C.tex(prev, "ARTWORK", 0)
  prev.icon:SetPoint("TOPLEFT", prev, "TOPLEFT", 2, -2)
  prev.icon:SetPoint("BOTTOMRIGHT", prev, "BOTTOMRIGHT", -2, 2)
  try(prev.icon.SetTexCoord, prev.icon, 0.07, 0.93, 0.07, 0.93)
  prev.glow = C.tex(prev, "OVERLAY", 0, "Interface\\Buttons\\WHITE8X8")
  prev.glow:SetAllPoints(prev)
  prev.glow:SetVertexColor(1, 0.88, 0.52, 0.20)
  prev.glow:Hide()
  prev:SetScript("OnClick", function() C.toggleSetIconPicker() end)
  prev:SetScript("OnEnter", function(self)
    self.glow:Show()
    local tt = GameTooltip
    if not tt then return end
    try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
    try(tt.SetText, tt, self.lookName and ("Look: " .. self.lookName) or "Current set icon")
    local r, g, b = ui.quiet()
    try(tt.AddLine, tt, "Click to browse all icons.", r, g, b)
    try(tt.Show, tt)
  end)
  prev:SetScript("OnLeave", function(self) self.glow:Hide() x.hideTooltip() end)
  f.iconPreview = prev

  local ib = x.newFrame("Button", nil, f)
  ib:SetSize(56, 24)
  ib:SetPoint("TOPLEFT", f, "TOPLEFT", 44, -108)
  ib.bg = C.tex(ib, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
  ib.bg:SetAllPoints(ib)
  ib.bg:SetVertexColor(0.14, 0.11, 0.065, 0.96)
  ib.edges = addBorderEdges(ib, { 0.78, 0.62, 0.30, 0.95 })
  ib.glow = C.tex(ib, "OVERLAY", 0, "Interface\\Buttons\\WHITE8X8")
  ib.glow:SetAllPoints(ib)
  ib.glow:SetVertexColor(1, 0.86, 0.48, 0.18)
  ib.glow:Hide()
  ib.label = C.text(ib, "body", 11, C.INK.gold)
  ib.label:SetPoint("LEFT", ib, "LEFT", 9, 0)
  ib.label:SetText("Icon")
  ib.arrow = C.tex(ib, "ARTWORK", 1, C.MEDIA .. "CharChevron")
  ib.arrow:SetSize(9, 9)
  ib.arrow:SetPoint("RIGHT", ib, "RIGHT", -7, 0)
  ib.arrow:SetVertexColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3], 1)
  local down = C.WAY_COORDS and C.WAY_COORDS.down
  if down then try(ib.arrow.SetTexCoord, ib.arrow, down[1], down[2], down[3], down[4], down[5], down[6], down[7], down[8]) end
  ib:SetScript("OnEnter", function(self)
    self.hovered = true
    self.glow:Show()
    paintIconToggle(f)
    local tt = GameTooltip
    if not tt then return end
    try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
    try(tt.SetText, tt, "Choose icon")
    local r, g, b = ui.quiet()
    try(tt.AddLine, tt, "Open the full icon grid for this set.", r, g, b)
    try(tt.Show, tt)
  end)
  ib:SetScript("OnLeave", function(self)
    self.hovered = false
    self.pressed = false
    self.glow:Hide()
    self.label:SetPoint("LEFT", self, "LEFT", 9, 0)
    self.arrow:SetPoint("RIGHT", self, "RIGHT", -7, 0)
    paintIconToggle(f)
    x.hideTooltip()
  end)
  ib:SetScript("OnMouseDown", function(self)
    self.pressed = true
    self.bg:SetVertexColor(0.08, 0.06, 0.035, 0.98)
    self.label:SetPoint("LEFT", self, "LEFT", 9, -1)
    self.arrow:SetPoint("RIGHT", self, "RIGHT", -7, -1)
  end)
  ib:SetScript("OnMouseUp", function(self)
    self.pressed = false
    self.label:SetPoint("LEFT", self, "LEFT", 9, 0)
    self.arrow:SetPoint("RIGHT", self, "RIGHT", -7, 0)
    paintIconToggle(f)
  end)
  ib:SetScript("OnClick", function() C.toggleSetIconPicker() end)
  f.iconBtn = ib

  local vSep = C.tex(f, "ARTWORK", 0, "Interface\\Buttons\\WHITE8X8")
  vSep:SetPoint("TOPLEFT", f, "TOPLEFT", 106, -110)
  vSep:SetSize(1, 20)
  vSep:SetVertexColor(0.62, 0.50, 0.26, 0.45)

  f.shortIcons = {}
  for i = 1, P.shortMax do
    local b = x.newFrame("Button", nil, f)
    b:SetSize(P.shortCell, P.shortCell)
    b:SetPoint("TOPLEFT", f, "TOPLEFT", 113 + (i - 1) * (P.shortCell + P.shortGap), -108)
    b.bg = C.tex(b, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
    b.bg:SetAllPoints(b)
    b.bg:SetVertexColor(0.03, 0.025, 0.02, 0.94)
    b.edges = addBorderEdges(b, { 0.48, 0.39, 0.22, 0.80 })
    b.icon = C.tex(b, "ARTWORK", 0)
    b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
    b.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
    try(b.icon.SetTexCoord, b.icon, 0.07, 0.93, 0.07, 0.93)
    b.lit = C.tex(b, "OVERLAY", 1, "Interface\\Buttons\\CheckButtonHilight", "ADD")
    b.lit:SetAllPoints(b)
    b.lit:Hide()
    b.glow = C.tex(b, "OVERLAY", 0, "Interface\\Buttons\\WHITE8X8")
    b.glow:SetAllPoints(b)
    b.glow:SetVertexColor(1, 0.88, 0.52, 0.20)
    b.glow:Hide()
    b:SetScript("OnClick", function(self)
      if self.path == nil then return end
      f.icon = self.path
      C.checkSetCard()
      C.closeSetIconPicker()
    end)
    b:SetScript("OnEnter", function(self)
      self.glow:Show()
      local tt = GameTooltip
      if not tt then return end
      try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
      if self.lookName then
        try(tt.SetText, tt, "Look: " .. self.lookName)
      else
        try(tt.SetText, tt, "Quick-pick icon")
      end
      local r, g, b2 = ui.quiet()
      try(tt.AddLine, tt, "Click to use this icon.", r, g, b2)
      try(tt.Show, tt)
    end)
    b:SetScript("OnLeave", function(self) self.glow:Hide() x.hideTooltip() end)
    f.shortIcons[i] = b
  end

  local hSep = C.tex(f, "ARTWORK", 0, "Interface\\Buttons\\WHITE8X8")
  hSep:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -139)
  hSep:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -139)
  hSep:SetHeight(1)
  hSep:SetVertexColor(0.62, 0.50, 0.26, 0.35)


  -- With this set: its Gear, its Talents (None, or each of your groups by its points, the active one marked; one group
  -- only: a line why) and its Look (None, or each saved outfit by its icon and name, the one on now marked; none
  -- saved: a line where they're made), each a label at the left and its choices beside it (C.drawSetCardWith). The
  -- card keeps its size: more than fits scrolls.
  local ty = -146
  f.withLabel = C.text(f, "body", 11, C.INK.quiet)
  f.withLabel:SetPoint("TOPLEFT", f, "TOPLEFT", 12, ty)
  f.withLabel:SetText("With this set")
  local cardH = s.h + C.STATS.top - 6 - 14
  local clipTop = ty - 16
  local clip = x.newFrame("Frame", nil, f)
  clip:SetPoint("TOPLEFT", f, "TOPLEFT", 8, clipTop)
  clip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, P.withFoot)
  clip.view = cardH + clipTop - P.withFoot
  local withW = s.w - 20 - 24
  local list = x.newFrame("Frame", nil, clip)
  list:SetSize(withW, 10)
  C.scrolls(clip, list)
  f.withClip, f.withList, f.withW = clip, list, withW
  f.withScrollTrack, f.withScrollThumb, f.withMore = attachScrollChrome(f, clip, list, { moreCue = true, step = 30, trackOffsetX = 8 })
  f.withMoreFade = f.withMore and f.withMore.fade or nil
  f.withMorePill = f.withMore and f.withMore.pill or nil
  f.withMoreLabel = f.withMore and f.withMore.label or nil
  local function label(text)
    local t = C.text(list, "body", 11, C.INK.quiet)
    t:SetText(text)
    return t
  end
  f.gearLabel, f.talentsLabel, f.lookLabel, f.profLabel = label("Gear"), label("Talents"), label("Look"), label("Profession")
  f.gearText = C.text(list, "body", 12, C.INK.text)
  f.gearText:SetWidth(f.withW - P.withX - 4)
  try(f.gearText.SetWordWrap, f.gearText, false)
  f.talentsNote = C.text(list, "body", 12, C.INK.quiet)
  f.talentsNote:SetWidth(f.withW - P.withX - 4)
  f.lookNote = C.text(list, "body", 12, C.INK.quiet)
  f.lookNote:SetWidth(f.withW - P.withX - 4)
  f.talentRows, f.lookRows, f.profButtons = {}, {}, {}
  for i, ch in ipairs(PROF_CHOICES) do
    local b = x.newFrame("Button", nil, list)
    b:SetSize(ch.w, 19)
    b.profKey = ch.key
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
    local hl = C.tex(b, "HIGHLIGHT", 0, "Interface\\Buttons\\WHITE8X8")
    hl:SetAllPoints(b)
    hl:SetVertexColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3], 0.14)
    b.label = C.text(b, "body", 10, C.INK.text)
    b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.label:SetText(ch.label)
    b:SetScript("OnClick", function(self)
      f.prof = self.profKey
      C.checkSetCard()
    end)
    ui.tip(b, ch.full or ch.label, ch.key and ("Tag this set for " .. (ch.full or ch.label) .. ".") or "No profession tag.")
    f.profButtons[i] = b
  end
  f.save = ui.button(f, 0, 0, 70, "Save", function() C.saveSetCard() end)
  f.cancel = ui.button(f, 0, 0, 70, "Cancel", function() f:Hide() end)
  f.delete = ui.button(f, 0, 0, 70, "Delete", function() C.askDeleteSet() end)
  f.save:ClearAllPoints()
  f.save:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, 12)
  f.cancel:ClearAllPoints()
  f.cancel:SetPoint("RIGHT", f.save, "LEFT", -4, 0)
  f.delete:ClearAllPoints()
  f.delete:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 12, 12)

  -- Large Icon Grid Popover (anchored beside the card; click-outside catcher + Done + Esc close, zero UISpecialFrames)
  local catch = x.newFrame("Button", nil, f)
  try(catch.SetFrameLevel, catch, cardLevel + 18)
  catch:SetAllPoints(C.frame or S)
  try(catch.RegisterForClicks, catch, "AnyUp")
  catch:SetScript("OnClick", function() C.closeSetIconPicker() end)
  catch:Hide()
  f.iconCatch = catch

  local gridW = P.across * P.cell + (P.across - 1) * P.cellGap
  local popW = gridW + 36
  local popViewH = 6 * (P.cell + P.cellGap) - P.cellGap + 4
  local popH = 40 + popViewH + 42
  local pop = C.framed(f, C.EDGES.tooltip, 16, C.INK.tip, { 0.92, 0.78, 0.46, 1 }, 4)
  try(pop.SetFrameLevel, pop, cardLevel + 20)
  pop:SetSize(popW, popH)
  pop:SetPoint("TOPRIGHT", f, "TOPLEFT", -8, -42)
  try(pop.EnableMouse, pop, true)
  pop.title = C.text(pop, "heading", 14, C.INK.gold)
  pop.title:SetPoint("TOPLEFT", pop, "TOPLEFT", 12, -11)
  pop.title:SetText("Choose icon")
  pop.count = C.text(pop, "body", 10, C.INK.quiet)
  pop.count:SetPoint("TOPRIGHT", pop, "TOPRIGHT", -12, -14)
  local popRule = C.tex(pop, "ARTWORK", 0, "Interface\\Buttons\\WHITE8X8")
  popRule:SetPoint("TOPLEFT", pop, "TOPLEFT", 12, -33)
  popRule:SetPoint("TOPRIGHT", pop, "TOPRIGHT", -12, -33)
  popRule:SetHeight(1)
  popRule:SetVertexColor(0.62, 0.50, 0.26, 0.42)

  local iconClip = x.newFrame("Frame", nil, pop)
  iconClip:SetPoint("TOPLEFT", pop, "TOPLEFT", 12, -40)
  iconClip:SetPoint("BOTTOMRIGHT", pop, "BOTTOMRIGHT", -22, 42)
  iconClip.view = popViewH
  local iconList = x.newFrame("Frame", nil, iconClip)
  iconList:SetSize(gridW, 10)
  C.scrolls(iconClip, iconList)
  f.iconPop, f.iconClip, f.iconList = pop, iconClip, iconList
  f.iconScrollTrack, f.iconScrollThumb = attachScrollChrome(pop, iconClip, iconList, { moreCue = false, step = P.cell + P.cellGap, trackOffsetX = 10 })

  f.icons = {}
  for i = 1, P.icons do
    local b = x.newFrame("Button", nil, iconList)
    b:SetSize(P.cell, P.cell)
    local col, row = (i - 1) % P.across, floor((i - 1) / P.across)
    b:SetPoint("TOPLEFT", iconList, "TOPLEFT", col * (P.cell + P.cellGap), -2 - row * (P.cell + P.cellGap))
    b.bg = C.tex(b, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
    b.bg:SetAllPoints(b)
    b.bg:SetVertexColor(0.03, 0.025, 0.02, 0.94)
    b.edges = addBorderEdges(b, { 0.42, 0.34, 0.20, 0.72 })
    b.icon = C.tex(b, "ARTWORK", 0)
    b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
    b.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
    try(b.icon.SetTexCoord, b.icon, 0.07, 0.93, 0.07, 0.93)
    b.lit = C.tex(b, "OVERLAY", 1, "Interface\\Buttons\\CheckButtonHilight", "ADD")
    b.lit:SetAllPoints(b)
    b.lit:Hide()
    local hl = C.tex(b, "HIGHLIGHT", 0, "Interface\\Buttons\\ButtonHilight-Square", "ADD")
    hl:SetAllPoints(b)
    b:SetScript("OnClick", function(self)
      if self.path == nil then return end
      f.icon = self.path
      C.checkSetCard()
      C.closeSetIconPicker()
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

  pop.hint = C.text(pop, "body", 10, C.INK.quiet)
  pop.hint:SetPoint("BOTTOMLEFT", pop, "BOTTOMLEFT", 12, 16)
  pop.hint:SetText("Esc or click outside")
  f.iconPopDone = ui.button(pop, 0, 0, 64, "Done", function() C.closeSetIconPicker() end)
  f.iconPopDone:ClearAllPoints()
  f.iconPopDone:SetPoint("BOTTOMRIGHT", pop, "BOTTOMRIGHT", -12, 12)
  pop:Hide()

  if f.HookScript then
    f:HookScript("OnHide", function() C.closeSetIconPicker() end)
  end
  f:Hide()
  S.card = f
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

-- Compact 1-row quick-pick shortlist: up to C.SETS.shortMax deduplicated saved Look icons (skipping nil/question-mark),
-- or 4 curated quick-pick icons (worn gear then SET_ICONS) when the character has no saved Looks.
function C.setShortIcons()
  local P = C.SETS
  local out, seen, lookNames = {}, {}, {}
  local limit = P.shortMax or 4
  local function add(v)
    if validSetIcon(v) and not isQuestionIcon(v) and not seen[v] and #out < limit then
      seen[v] = true
      out[#out + 1] = v
    end
  end
  if C.looksReady() then
    for _, o in ipairs(C.outfits()) do
      local ic = o.icon
      if validSetIcon(ic) and not isQuestionIcon(ic) then
        if o.name and o.name ~= "" and not lookNames[ic] then lookNames[ic] = o.name end
        add(ic)
      end
    end
  end
  if #out > 0 then return out, lookNames, true end
  for slot = 1, 19 do add(try(GetInventoryItemTexture, "player", slot)) end
  for _, name in ipairs(SET_ICONS) do add("Interface\\Icons\\" .. name) end
  return out, lookNames, false
end

function C.openSetCard(set)
  local S = C.setsSheet
  local f = S.card
  local P = C.SETS
  C.hideSetLayers()
  C.closeSetIconPicker()
  f.set = set
  f.title:SetText(set and set.name or "New set")
  f.name:SetText(set and set.name or "")
  local cur = set and set.icon or nil
  if not validSetIcon(cur) then cur = nil end
  local icons, lookNames = C.setIcons(cur)
  f.icon = cur or icons[1]
  f.iconLookNames = lookNames
  local count = 0
  for i, b in ipairs(f.icons) do
    b.path = icons[i]
    b.lookName = b.path ~= nil and lookNames[b.path] or nil
    if b.path ~= nil then
      count = count + 1
      b.icon:SetTexture(b.path)
      b:Show()
    else
      b:Hide()
    end
  end
  if f.iconPop and f.iconPop.count then
    f.iconPop.count:SetText(count .. (count == 1 and " icon" or " icons"))
  end
  if f.iconList and f.iconClip then
    local rows = math.max(1, math.ceil(count / P.across))
    f.iconList.length = rows * (P.cell + P.cellGap) + 2
    f.iconList:SetHeight(math.max(10, f.iconList.length))
    f.iconClip.scrollTo(0)
  end
  local shortList, shortNames, isLooks = C.setShortIcons()
  if f.shortLabel then f.shortLabel:SetText(isLooks and "Looks" or "Quick") end
  for i, b in ipairs(f.shortIcons or {}) do
    b.path = shortList[i]
    b.lookName = b.path ~= nil and shortNames[b.path] or nil
    b.isLook = isLooks and b.path ~= nil or false
    if b.path ~= nil then
      b.icon:SetTexture(b.path)
      b:Show()
    else
      b:Hide()
    end
  end
  if set then f.delete:Show() else f.delete:Hide() end
  local tie = set and C.setTalents(set.id)
  f.talents = tie and tie.group or 0
  local look = set and C.setLook(set.id)
  f.look = look and look.outfit or 0
  f.prof = set and C.setProfession(set.id) or nil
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
  -- Profession tag (None + all 10 professions) wrapped cleanly into compact rows below the Look picker
  if f.profLabel and f.profButtons then
    place(f.profLabel)
    y = y - 18
    local px, maxW = 4, (f.withW or 214) - 2
    for i, b in ipairs(f.profButtons) do
      local ch = PROF_CHOICES[i]
      if px > 4 and (px + ch.w) > maxW then
        px = 4
        y = y - 22
      end
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", list, "TOPLEFT", px, y)
      b:Show()
      px = px + ch.w + 3
    end
    y = y - 24
  end
  list.length = -y + 6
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
  if f.iconPreview then
    f.iconPreview.path = f.icon
    f.iconPreview.lookName = f.iconLookNames and f.icon ~= nil and f.iconLookNames[f.icon] or nil
    f.iconPreview.icon:SetTexture(f.icon or x.QUESTION_ICON)
  end
  for _, b in ipairs(f.shortIcons or {}) do
    local active = b.path ~= nil and b.path == f.icon
    if active then b.lit:Show() else b.lit:Hide() end
    setBorderColor(b.edges, active and { 1, 0.84, 0.42, 1 } or { 0.48, 0.39, 0.22, 0.80 })
  end
  for _, b in ipairs(f.icons) do
    local active = b.path ~= nil and b.path == f.icon
    if active then b.lit:Show() else b.lit:Hide() end
    setBorderColor(b.edges, active and { 1, 0.84, 0.42, 1 } or { 0.42, 0.34, 0.20, 0.72 })
  end
  paintIconToggle(f)
  for _, r in ipairs(f.talentRows) do if r.group == (f.talents or 0) then r.check:Show() else r.check:Hide() end end
  for _, r in ipairs(f.lookRows) do if r.outfit == (f.look or 0) then r.check:Show() else r.check:Hide() end end
  for _, b in ipairs(f.profButtons or {}) do
    local picked = b.profKey == f.prof
    local pm = b.profKey and PROF_META[b.profKey] or nil
    local fill = picked and (pm and pm.fill or { 0.20, 0.16, 0.08, 0.96 }) or { 0.055, 0.050, 0.044, 0.92 }
    local edge = picked and (pm and pm.edge or { 0.92, 0.76, 0.38, 0.98 }) or { 0.42, 0.35, 0.22, 0.70 }
    local ink = picked and (pm and pm.text or C.INK.gold) or C.INK.quiet
    b.bg:SetVertexColor(fill[1], fill[2], fill[3], fill[4])
    for _, e in ipairs(b.edges) do e:SetVertexColor(edge[1], edge[2], edge[3], edge[4]) end
    b.label:SetTextColor(ink[1], ink[2], ink[3])
  end
end

-- Save: the game's set (made or changed), and its talents and look kept beside it when the card offered them.
function C.saveSetCard()
  local f = C.setsSheet.card
  local name = (str(f.name:GetText()):gsub("^%s+", ""):gsub("%s+$", ""))
  if name == "" or not f.save:IsEnabled() then return end
  local id
  if f.set then
    id = f.set.id
    try(C_EquipmentSet.ModifyEquipmentSet, id, name, f.icon)
  else
    C.prepareSlotsForSave()
    try(C_EquipmentSet.CreateEquipmentSet, name, f.icon)
    id = try(C_EquipmentSet.GetEquipmentSetID, name)
  end
  local g = C.talentGroups() >= 2 and (f.talents or 0) > 0 and f.talents or nil
  local look = C.looksReady() and (f.look or 0) ~= 0 and f.look or nil
  local prof = VALID_PROFS[f.prof] and f.prof or nil
  if id ~= nil then
    if C.talentGroups() >= 2 then C.tieTalents(id, name, g) end
    if C.looksReady() then C.tieLook(id, name, look) end
    C.setProfessionTag(id, prof)
  elseif g or look or prof then
    -- a set just made: tied once the game gives it its id
    C.pendingTie = { name = name, group = g, look = look, prof = prof }
  end
  f:Hide()
  C.drawSetsSoon()
end

function C.askDeleteSet()
  local S = C.setsSheet
  local set = S.card.set
  if not set then return end
  confirmSet("Delete " .. set.name .. "? Its gear stays where it is.", "Delete", function()
    try(C_EquipmentSet.DeleteEquipmentSet, set.id)
    C.tieTalents(set.id, nil, nil)
    C.tieLook(set.id, nil, nil)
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
    local w = C.wornSet()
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
    current = function() local w = C.wornSet() return w and w.id end,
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
  local w = C.wornSet()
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

-- what changes the column: a pet coming or going; the sets changed (here or in the game's window), one put on; a
-- fight's end puts on the set that waited for it
C.sheetWatch = x.newFrame("Frame", nil, UIParent)
if C.sheetWatch then
  for _, ev in ipairs({ "PLAYER_LOGIN", "UNIT_PET", "PET_UI_UPDATE", "EQUIPMENT_SETS_CHANGED", "EQUIPMENT_SWAP_FINISHED",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "KNOWN_TITLES_UPDATE", "UNIT_NAME_UPDATE", "UNIT_HAPPINESS", "UNIT_PET_EXPERIENCE",
    "ACTIVE_TALENT_GROUP_CHANGED", "TRANSMOG_DISPLAYED_OUTFIT_CHANGED", "TRANSMOG_OUTFITS_CHANGED" }) do
    pcall(C.sheetWatch.RegisterEvent, C.sheetWatch, ev)
  end
  C.sheetWatch:SetScript("OnEvent", function(_, ev, a, b)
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
      -- the talents a set asked for in the fight, then the set that waited (its talents on their way already)
      local g = C.pendingTalents
      C.pendingTalents = nil
      if g and g ~= C.activeTalents() then C.switchTalents(g) end
      local id = C.pendingSet
      if id then C.equipSet(id) else C.drawSetsSoon() end
      pcall(C.syncSetsEquip)
      return
    end
    if ev == "ACTIVE_TALENT_GROUP_CHANGED" then
      C.switching = nil
      C.drawSetsSoon()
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
        if t.prof then C.setProfessionTag(id, t.prof) end
      end
    end
    if ev == "TRANSMOG_OUTFITS_CHANGED" then C.ensureAllLookButtons() C.drawSetsSoon() notifyPie() return end
    if ev == "TRANSMOG_DISPLAYED_OUTFIT_CHANGED" then C.recordCombatState() C.drawSetsSoon() return end
    if ev == "EQUIPMENT_SWAP_FINISHED" and a then
      local sid = tonumber(b)
      if sid then C.lastSet = sid end
      C.recordCombatState()
      if sid and not inFight() then closeOtherProfUIs(C.setProfession(sid)) end
    end
    if ev == "EQUIPMENT_SETS_CHANGED" or ev == "EQUIPMENT_SWAP_FINISHED" then C.drawSetsSoon() notifyPie() return end
    C.refreshSoon()
  end)
end
