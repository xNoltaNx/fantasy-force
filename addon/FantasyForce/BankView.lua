-- FantasyForce BankView: the guild bank as one full-scroll categorized view with multi-select category filters,
-- shared by the live Guild Bank / Bank Alt window (which overrides Blizzard's GuildBankFrame and BankFrame out of
-- combat with a 1-click Blizzard UI fallback and live Options toggle) and the guild window's Bank tab.
--   The view:  a horizontal filter bar (All + Trade goods, Consumables, Gear, Recipes, Other, each with live item
--              count; multi-select to shrink the list, All to show everything); below it, one continuous scrollable
--              list of every active section and its families (Herbs, Metal and stone, Cloth ...), its items as large
--              slots with totals and the game's quality borders. A search narrows every section.
-- Nothing of the game's is written to (original Blizzard frame parents and hooked frames live in local Lua tables here).
-- Plain Lua 5.1; API calls are guarded.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx or not ns.bankSort then return end
local x, BS = ns.ffx, ns.bankSort
local try, str = ns.try, ns.str
local num = x.num
local type, pairs, ipairs, tostring, tonumber = type, pairs, ipairs, tostring, tonumber

local BV = {}
ns.bankView = BV

-- ---------------------------------------------------------------- the data --
-- The big sections, as BankSort.lua's groups name them, with their filter label, short label and icon.
BV.SECTIONS = {
  { key = "trade", label = "Trade goods", short = "Trade", icon = "Interface\\Icons\\INV_Ingot_07" },
  { key = "consumables", label = "Consumables", short = "Consum.", icon = "Interface\\Icons\\INV_Potion_76" },
  { key = "gear", label = "Gear", short = "Gear", icon = "Interface\\Icons\\INV_Chest_Plate08" },
  { key = "recipes", label = "Recipes", short = "Recipes", icon = "Interface\\Icons\\INV_Scroll_03" },
  { key = "rest", label = "Other", short = "Other", icon = "Interface\\Icons\\INV_Misc_Bag_10" },
}

-- A family's own icon, by its group's key (BankSort.lua's GROUPS); the rest show their first item's.
BV.FAMILY_ICONS = {
  herbs = "INV_Misc_Herb_07", metal = "INV_Ore_Thorium_02", cloth = "INV_Fabric_Linen_01",
  leather = "INV_Misc_Pelt_Wolf_01", enchanting = "Trade_Engraving", cooking = "INV_Misc_Food_15",
  elemental = "Spell_Fire_Fire", flasks = "INV_Potion_62", elixirs = "INV_Potion_32", potions = "INV_Potion_54",
  food = "INV_Misc_Food_64", bandages = "INV_Misc_Bandage_15", stones = "INV_Stone_SharpeningStone_05",
  weapons = "INV_Sword_04", ["r:Alchemy"] = "Trade_Alchemy", ["r:Blacksmithing"] = "Trade_BlackSmithing",
  ["r:Cooking"] = "INV_Misc_Food_15", ["r:Enchanting"] = "Trade_Engraving", ["r:Engineering"] = "Trade_Engineering",
  ["r:First Aid"] = "Spell_Holy_SealOfSacrifice", ["r:Fishing"] = "Trade_Fishing", ["r:Tailoring"] = "Trade_Tailoring",
  ["r:Leatherworking"] = "INV_Misc_ArmorKit_17", bags = "INV_Misc_Bag_08",
}

-- Stacks ({ id, count, quality?, name?, bag?, tab?, tabName?, slot?, locked?, canWithdraw? }) as one entry per item:
-- { id, key, name, quality, count (total), stacks (biggest first) }, in the order they came.
function BV.merge(stacks)
  local byId, list = {}, {}
  for _, s in ipairs(stacks or {}) do
    local id = type(s) == "table" and tonumber(s.id)
    if id then
      local e = byId[id]
      if not e then
        local name = str(s.name)
        if name == "" then name = str(x.itemName(id)) end
        e = { id = id, key = id, name = name ~= "" and name or ("Item " .. id), quality = tonumber(s.quality), count = 0,
          stacks = {} }
        byId[id] = e
        list[#list + 1] = e
      end
      local n = math.floor(num(s.count, 1))
      e.count = e.count + n
      e.stacks[#e.stacks + 1] = {
        bag = s.bag, tab = s.tab, tabName = s.tabName, slot = s.slot,
        locked = s.locked and true or false, canWithdraw = s.canWithdraw, count = n,
      }
    end
  end
  for _, e in ipairs(list) do
    table.sort(e.stacks, function(a, b)
      if a.count ~= b.count then return a.count > b.count end
      local ca, cb = num(a.bag or a.tab, 0), num(b.bag or b.tab, 0)
      if ca ~= cb then return ca < cb end
      return num(a.slot, 0) < num(b.slot, 0)
    end)
  end
  return list
end

-- Whether an entry's name has the search in it (search: lower case, trimmed; "" matches all).
local function matches(e, search)
  return search == "" or str(e.name):lower():find(search, 1, true) ~= nil
end

-- Entries ({ id, name, count, quality }) by the one order, narrowed by search:
-- { tabs = { { key, label, short, icon, count, families = { { key, label, icon, entries } } } }, total = N }.
function BV.arrange(entries, search)
  search = str(search):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local tabs, byKey = {}, {}
  for i, s in ipairs(BV.SECTIONS) do
    tabs[i] = { key = s.key, label = s.label, short = s.short, icon = s.icon, count = 0, families = {} }
    byKey[s.key] = tabs[i]
  end
  local shown = {}
  for _, e in ipairs(entries or {}) do
    if matches(e, search) then shown[#shown + 1] = e end
  end
  table.sort(shown, BS.less)
  local fams = {}
  for _, e in ipairs(shown) do
    local g = BS.groupOf(e.id, e.quality, e.name)
    local tab = byKey[g.section] or byKey.rest
    local f = fams[g]
    if not f then
      local icon = BV.FAMILY_ICONS[g.key]
      f = { key = g.key, label = g.label, icon = icon and ("Interface\\Icons\\" .. icon) or x.itemIcon(e.id)
        or x.QUESTION_ICON, entries = {} }
      fams[g] = f
      tab.families[#tab.families + 1] = f
    end
    f.entries[#f.entries + 1] = e
    tab.count = tab.count + 1
  end
  return { tabs = tabs, total = #shown }
end

-- ---------------------------------------------------------------- the view --
-- One shared view, drawn in a host frame: v = BV.new(host, opts), placed by the host (v.frame), filled with
-- BV.show(v, entries), resized cleanly with BV.resize(v, width, height).
-- Top: horizontal multi-select filter strip (All + 5 category chips with live counts) + Fold/Unfold toggle.
-- Body: continuous scrollable list of collapsible sections -> collapsible families -> 40x40 item slots under one scrollbar.
local ui = ns.ff.ui
BV.SLOT, BV.GAP, BV.SEC_H, BV.HEAD_H, BV.FILTER_H, BV.CHIP_H, BV.SCROLL_W = 40, 5, 28, 24, 30, 22, 20
BV.SEC_GAP, BV.FAM_GAP, BV.HEAD_INDENT, BV.SLOT_INDENT = 8, 6, 12, 18
BV.ALL_ICON = "Interface\\Icons\\INV_Misc_Bag_10"

local PAL = {
  chipActive = { fill = { 0.24, 0.18, 0.05, 1 }, edge = { 0.88, 0.70, 0.22, 1 }, text = { 1, 1, 1 } },
  chipIdle = { fill = { 0.11, 0.12, 0.15, 1 }, edge = { 0.38, 0.31, 0.19, 1 }, text = { 0.86, 0.83, 0.77 } },
  chipEmpty = { fill = { 0.08, 0.08, 0.10, 1 }, edge = { 0.24, 0.21, 0.16, 1 }, text = { 0.58, 0.56, 0.52 } },
  foldIdle = { fill = { 0.13, 0.12, 0.10, 1 }, edge = { 0.56, 0.45, 0.22, 1 }, text = { 0.95, 0.87, 0.64 } },
  foldHover = { fill = { 0.25, 0.185, 0.065, 1 }, edge = { 0.96, 0.78, 0.28, 1 }, text = { 1, 0.96, 0.80 } },
  foldAll = { fill = { 0.22, 0.165, 0.055, 1 }, edge = { 0.88, 0.70, 0.22, 1 }, text = { 1, 0.90, 0.48 } },
  -- Level 1: Major Category Band (rich dark-bronze/obsidian + bright gold accent & antique-gold hover)
  secBand = { 0.16, 0.115, 0.055, 1 },
  secHover = { 0.28, 0.20, 0.075, 1 },
  secBar = { 0.92, 0.72, 0.22, 1 },
  secBarHover = { 1.0, 0.88, 0.40, 1 },
  secEdgeTop = { 0.56, 0.43, 0.18, 0.85 },
  secEdgeBot = { 0.42, 0.31, 0.13, 0.90 },
  secEdgeHover = { 0.90, 0.72, 0.28, 1 },
  secToggleBg = { 0.08, 0.06, 0.03, 1 },
  secToggleEdge = { 0.66, 0.51, 0.20, 1 },
  secToggleEdgeHover = { 0.98, 0.82, 0.34, 1 },
  secToggleText = { 1.0, 0.85, 0.30 },
  secToggleTextHover = { 1.0, 0.96, 0.75 },
  secTitle = { 1.0, 0.84, 0.18 },
  secTitleHover = { 1.0, 0.92, 0.48 },
  secSub = { 0.88, 0.82, 0.68 },
  secSubFold = { 0.96, 0.78, 0.36 },
  -- Level 2: Sub-category Header (indented cool-slate/charcoal tint + muted slate/bronze accent + antique-gold hover)
  famBand = { 0.11, 0.13, 0.165, 1 },
  famHover = { 0.24, 0.185, 0.08, 1 },
  famBar = { 0.50, 0.56, 0.68, 1 },
  famBarHover = { 0.95, 0.78, 0.30, 1 },
  famEdgeBot = { 0.25, 0.29, 0.36, 0.90 },
  famEdgeHover = { 0.82, 0.65, 0.24, 0.95 },
  famToggleBg = { 0.07, 0.08, 0.10, 1 },
  famToggleEdge = { 0.42, 0.47, 0.58, 0.95 },
  famToggleEdgeHover = { 0.94, 0.76, 0.28, 1 },
  famToggleText = { 0.90, 0.88, 0.82 },
  famToggleTextHover = { 1.0, 0.90, 0.44 },
  famTitle = { 0.95, 0.92, 0.85 },
  famTitleHover = { 1.0, 0.96, 0.80 },
  famSub = { 0.78, 0.81, 0.86 },
  famSubFold = { 0.95, 0.80, 0.44 },
  -- Level 3: Tree-guide rails & alternating recessed row wells
  catRail = { 0.56, 0.43, 0.18, 0.80 },
  catRailHover = { 0.96, 0.78, 0.28, 1 },
  famRail = { 0.38, 0.43, 0.54, 0.75 },
  rowOdd = { 0.068, 0.072, 0.088, 0.95 },
  rowEven = { 0.122, 0.130, 0.160, 0.95 },
}

local function inCombat() return try(InCombatLockdown) == true end
local function cursorItem()
  local kind, id = try(GetCursorInfo)
  if kind == "item" then return tonumber(id) or true end
  return nil
end

local function clickSound()
  local kit = type(SOUNDKIT) == "table" and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856
  try(PlaySound, kit, "SFX")
end

local function plural(n, one, many)
  return n == 1 and ("1 " .. one) or (n .. " " .. many)
end

local function trimmedSearch(v)
  return BV.searchText(v):gsub("^%s+", ""):gsub("%s+$", "")
end

function BV.searchText(v)
  local box = v.opts.search
  return box and str(try(box.GetText, box)) or ""
end

local function paintColor(tex, c)
  if tex and c then ui.paint(tex, c) end
end

local function copyFlags(src)
  local out = {}
  if type(src) == "table" then
    for k, val in pairs(src) do
      if val then out[k] = true end
    end
  end
  return out
end

local function loadCollapsed(v)
  if v.opts.persistCollapse == false then
    v.collapsedSections, v.collapsedFamilies = {}, {}
    return
  end
  local saved = type(FantasyForceCharDB) == "table" and FantasyForceCharDB.bankCollapsed
  if type(saved) == "table" then
    v.collapsedSections = copyFlags(saved.sections)
    v.collapsedFamilies = copyFlags(saved.families)
  else
    v.collapsedSections, v.collapsedFamilies = {}, {}
  end
end

local function saveCollapsed(v)
  if v.opts.persistCollapse == false then return end
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  local secs, fams = copyFlags(v.collapsedSections), copyFlags(v.collapsedFamilies)
  if next(secs) == nil and next(fams) == nil then
    FantasyForceCharDB.bankCollapsed = nil
  else
    FantasyForceCharDB.bankCollapsed = { sections = secs, families = fams }
  end
end

local function activeSections(v)
  local data = v.data or BV.arrange(v.entries, BV.searchText(v))
  local filtered = BV.isFiltered(v)
  local out = {}
  for _, sec in ipairs(data.tabs) do
    if sec.count > 0 and (not filtered or v.filters[sec.key]) then
      out[#out + 1] = sec
    end
  end
  return out
end

function BV.allCollapsed(v)
  if not v then return false end
  if trimmedSearch(v) ~= "" then return false end
  local secs = activeSections(v)
  if #secs == 0 then return false end
  for _, sec in ipairs(secs) do
    if not (v.collapsedSections and v.collapsedSections[sec.key]) then return false end
  end
  return true
end

function BV.toggleSection(v, secKey)
  if not (v and secKey) then return false end
  v.collapsedSections = v.collapsedSections or {}
  local collapsed = not v.collapsedSections[secKey]
  v.collapsedSections[secKey] = collapsed or nil
  saveCollapsed(v)
  BV.draw(v)
  return collapsed
end

function BV.toggleFamily(v, secKey, famKey)
  if not (v and secKey and famKey) then return false end
  v.collapsedFamilies = v.collapsedFamilies or {}
  local id = secKey .. ":" .. famKey
  local collapsed = not v.collapsedFamilies[id]
  v.collapsedFamilies[id] = collapsed or nil
  saveCollapsed(v)
  BV.draw(v)
  return collapsed
end

function BV.collapseAll(v)
  if not v then return end
  v.collapsedSections = v.collapsedSections or {}
  local secs = activeSections(v)
  if #secs > 0 then
    for _, sec in ipairs(secs) do v.collapsedSections[sec.key] = true end
  else
    for _, sec in ipairs(BV.SECTIONS) do v.collapsedSections[sec.key] = true end
  end
  saveCollapsed(v)
  BV.draw(v)
end

function BV.expandAll(v)
  if not v then return end
  v.collapsedSections = {}
  v.collapsedFamilies = {}
  saveCollapsed(v)
  BV.draw(v)
end

local function styleChip(b, active, empty)
  local st = active and PAL.chipActive or (empty and PAL.chipEmpty or PAL.chipIdle)
  paintColor(b.bg, st.fill)
  for _, e in ipairs(b.edges) do paintColor(e, st.edge) end
  if b.label then b.label:SetTextColor(st.text[1], st.text[2], st.text[3]) end
  if b.icon then try(b.icon.SetDesaturated, b.icon, (not active) and empty and true or false) end
end

local function styleFoldButton(b, v)
  if not b then return end
  local folded = BV.allCollapsed(v)
  local st = b.hovered and PAL.foldHover or (folded and PAL.foldAll or PAL.foldIdle)
  paintColor(b.bg, st.fill)
  for _, e in ipairs(b.edges) do paintColor(e, st.edge) end
  if b.label then b.label:SetTextColor(st.text[1], st.text[2], st.text[3]) end
end

local function makeBorderEdges(host, layer, sublevel)
  local top = host:CreateTexture(nil, layer or "BORDER", nil, sublevel)
  top:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", host, "TOPRIGHT", 0, 0)
  top:SetHeight(1)
  local bot = host:CreateTexture(nil, layer or "BORDER", nil, sublevel)
  bot:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
  bot:SetHeight(1)
  local left = host:CreateTexture(nil, layer or "BORDER", nil, sublevel)
  left:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 0, 0)
  left:SetWidth(1)
  local right = host:CreateTexture(nil, layer or "BORDER", nil, sublevel)
  right:SetPoint("TOPRIGHT", host, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
  right:SetWidth(1)
  return { top, bot, left, right }
end

-- A single filter chip (CheckButton): solid dark pill with 1px border, optional icon, label+count, and tooltip.
local function makeChip(v, name, key, isAll)
  local b = x.newFrame("CheckButton", name, v.filterBar)
  if not b then return nil end
  b:SetHeight(BV.CHIP_H)
  b.key, b.isAll = key, isAll and true or false
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  b.bg:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  b.edges = makeBorderEdges(b, "BORDER")
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  ui.paint(hl, { 1, 1, 1, 0.12 })
  b.hl = hl
  if not isAll then
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(15, 15)
    b.icon:SetPoint("LEFT", b, "LEFT", 5, 0)
  end
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.label:SetJustifyH("CENTER")
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(b.label, "chip") end
  b.count = b.label
  b:SetScript("OnClick", function(self)
    if self.isAll then
      pcall(BV.clearFilters, v)
    else
      pcall(BV.toggleFilter, v, self.key)
    end
  end)
  ui.tip(b, function()
    if b.isAll then return "All categories" end
    return b.section and b.section.label
  end, function()
    local n = b.n or 0
    local cnt = plural(n, "item", "items")
    return cnt .. "\n" .. (b.isAll and "Click: show all categories" or "Click: filter (multi-select)")
  end)
  styleChip(b, isAll, false)
  return b
end

-- Compact Fold / Unfold toggle at the right end of the filter bar.
local function makeFoldButton(v, name)
  local b = x.newFrame("Button", name, v.filterBar)
  if not b then return nil end
  b:SetHeight(BV.CHIP_H)
  try(b.RegisterForClicks, b, "LeftButtonUp", "RightButtonUp")
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  b.bg:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  b.edges = makeBorderEdges(b, "BORDER")
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.label:SetJustifyH("CENTER")
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(b.label, "chip") end
  b:SetScript("OnClick", function(_, button)
    if button == "RightButton" then return end
    clickSound()
    if BV.allCollapsed(v) then
      pcall(BV.expandAll, v)
    else
      pcall(BV.collapseAll, v)
    end
  end)
  b:SetScript("OnEnter", function(self)
    self.hovered = true
    styleFoldButton(self, v)
    local tt = GameTooltip
    if tt then
      try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
      local folded = BV.allCollapsed(v)
      try(tt.SetText, tt, folded and "Expand all categories" or "Collapse all categories")
      try(tt.AddLine, tt, folded and "Opens every category and sub-category." or "Folds all visible categories for a quick overview.", 1, 1, 1, true)
      try(tt.Show, tt)
    end
  end)
  b:SetScript("OnLeave", function(self)
    self.hovered = false
    styleFoldButton(self, v)
    x.hideTooltip()
  end)
  styleFoldButton(b, v)
  return b
end

-- Lays out the 6 filter chips + Fold/Unfold toggle across v.width with zero overlap across full/short/compact widths.
function BV.layoutFilters(v)
  if not (v.filterBar and v.allButton) then return end
  local w = math.max(180, v.width)
  local gap = 4
  local buttons = v.filterButtons
  local fb = v.foldButton
  local folded = BV.allCollapsed(v)

  -- Steady width for fold button per mode so toggling Fold <-> Unfold never shifts the bar's geometry.
  local function foldWidthFor(mode)
    if not fb then return 0 end
    if mode == "compact" then return 26 end
    fb.label:SetText("+ Unfold")
    local w1 = num(try(fb.label.GetStringWidth, fb.label), 42)
    fb.label:SetText("- Fold")
    local w2 = num(try(fb.label.GetStringWidth, fb.label), 32)
    return math.max(54, math.ceil(math.max(w1, w2)) + 12)
  end

  local function measureMode(mode)
    local widths, total = {}, 0
    for i, b in ipairs(buttons) do
      local n = b.n or 0
      local text
      if b.isAll then
        text = "All " .. n
      elseif mode == "full" then
        text = (b.section and b.section.label or "") .. " " .. n
      elseif mode == "short" then
        text = (b.section and b.section.short or "") .. " " .. n
      else
        text = tostring(n)
      end
      b.label:SetText(text)
      local tw = num(try(b.label.GetStringWidth, b.label), #text * 5)
      local bw
      if b.isAll then
        bw = math.max(mode == "compact" and 40 or 44, math.ceil(tw) + (mode == "compact" and 10 or 12))
      else
        bw = math.max(mode == "compact" and 40 or 54, 5 + 15 + 4 + math.ceil(tw) + 6)
      end
      widths[i] = bw
      total = total + bw + (i > 1 and gap or 0)
    end
    local fw = foldWidthFor(mode)
    local grand = total + (fw > 0 and (gap + fw) or 0)
    return widths, total, fw, grand
  end

  local chosenMode, widths, chipsTotal, foldW, grand = "compact", nil, 0, 0, 0
  for _, candidate in ipairs({ "full", "short", "compact" }) do
    local cw, ct, fw, gt = measureMode(candidate)
    chosenMode, widths, chipsTotal, foldW, grand = candidate, cw, ct, fw, gt
    if gt <= w then break end
  end
  v.filterMode = chosenMode

  if grand > w then
    local chipCount = #buttons
    local avail = math.max(120, w - (foldW > 0 and (foldW + gap) or 0) - gap * (chipCount - 1))
    local raw = math.max(1, chipsTotal - gap * (chipCount - 1))
    local scale = avail / raw
    for i = 1, #widths do widths[i] = math.max(24, math.floor(widths[i] * scale)) end
  end

  local cx = 0
  for i, b in ipairs(buttons) do
    b.label:ClearAllPoints()
    if b.isAll then
      b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
      b.label:SetJustifyH("CENTER")
    else
      b.label:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
      b.label:SetJustifyH("LEFT")
    end
    b:ClearAllPoints()
    b:SetSize(widths[i], BV.CHIP_H)
    b:SetPoint("TOPLEFT", v.filterBar, "TOPLEFT", cx, -3)
    cx = cx + widths[i] + gap
  end

  if fb then
    if chosenMode == "compact" then
      fb.label:SetText(folded and "+" or "-")
    else
      fb.label:SetText(folded and "+ Unfold" or "- Fold")
    end
    fb:ClearAllPoints()
    fb:SetSize(foldW, BV.CHIP_H)
    fb:SetPoint("TOPLEFT", v.filterBar, "TOPLEFT", math.max(cx, w - foldW), -3)
    styleFoldButton(fb, v)
    fb:Show()
  end
end

-- Applies normal or antique-gold hover visuals to a section or sub-category header line.
local function applyHeaderStyle(l)
  if not (l and l.hit) then return end
  local hov = l.hovered and true or false
  if l.sectionHeader then
    if hov then l.hoverBg:Show() else l.hoverBg:Hide() end
    paintColor(l.hoverBg, PAL.secHover)
    paintColor(l.band, PAL.secBand)
    paintColor(l.bar, hov and PAL.secBarHover or PAL.secBar)
    paintColor(l.edgeTop, hov and PAL.secEdgeHover or PAL.secEdgeTop)
    paintColor(l.edgeBot, hov and PAL.secEdgeHover or PAL.secEdgeBot)
    paintColor(l.toggleBg, PAL.secToggleBg)
    for _, e in ipairs(l.toggleEdges) do paintColor(e, hov and PAL.secToggleEdgeHover or PAL.secToggleEdge) end
    local tc = hov and PAL.secToggleTextHover or PAL.secToggleText
    l.toggle:SetTextColor(tc[1], tc[2], tc[3])
    local lc = hov and PAL.secTitleHover or PAL.secTitle
    l.label:SetTextColor(lc[1], lc[2], lc[3])
    local sc = l.collapsed and PAL.secSubFold or PAL.secSub
    l.sub:SetTextColor(sc[1], sc[2], sc[3])
  elseif l.header then
    if hov then l.hoverBg:Show() else l.hoverBg:Hide() end
    paintColor(l.hoverBg, PAL.famHover)
    paintColor(l.band, PAL.famBand)
    paintColor(l.bar, hov and PAL.famBarHover or PAL.famBar)
    paintColor(l.edgeBot, hov and PAL.famEdgeHover or PAL.famEdgeBot)
    paintColor(l.catRail, hov and PAL.catRailHover or PAL.catRail)
    paintColor(l.toggleBg, PAL.famToggleBg)
    for _, e in ipairs(l.toggleEdges) do paintColor(e, hov and PAL.famToggleEdgeHover or PAL.famToggleEdge) end
    local tc = hov and PAL.famToggleTextHover or PAL.famToggleText
    l.toggle:SetTextColor(tc[1], tc[2], tc[3])
    local lc = hov and PAL.famTitleHover or PAL.famTitle
    l.label:SetTextColor(lc[1], lc[2], lc[3])
    local sc = l.collapsed and PAL.famSubFold or PAL.famSub
    l.sub:SetTextColor(sc[1], sc[2], sc[3])
  end
end

-- A line of the item area: a collapsible section band, a collapsible family sub-header, or an indented row of item slots.
local function makeLine(v, i)
  local l = x.newFrame("Frame", nil, v.list)
  if not l then return nil end

  -- Tree-guide rails and dark recessed well for item rows (live on l so they sit outside indented headers/slots)
  l.rowWell = l:CreateTexture(nil, "BACKGROUND", nil, 0)
  l.rowWell:Hide()
  l.catRail = l:CreateTexture(nil, "BACKGROUND", nil, 1)
  l.catRail:SetWidth(1)
  paintColor(l.catRail, PAL.catRail)
  l.catRail:Hide()
  l.famRail = l:CreateTexture(nil, "BACKGROUND", nil, 1)
  l.famRail:SetWidth(1)
  paintColor(l.famRail, PAL.famRail)
  l.famRail:Hide()

  -- Clickable header button (shown for section headers & family sub-headers; hidden for item rows so deposits pass through)
  local hit = x.newFrame("Button", nil, l)
  try(hit.RegisterForClicks, hit, "LeftButtonUp", "RightButtonUp")
  try(hit.EnableMouseWheel, hit, true)
  hit:SetScript("OnMouseWheel", function(_, delta) BV.scroll(v, v.offset - delta) end)
  hit:SetScript("OnClick", function(_, button)
    if button == "RightButton" then return end
    if l.sectionHeader and l.sectionKey then
      clickSound()
      pcall(BV.toggleSection, v, l.sectionKey)
    elseif l.header and l.familySecKey and l.familyKey then
      clickSound()
      pcall(BV.toggleFamily, v, l.familySecKey, l.familyKey)
    end
  end)
  hit:SetScript("OnEnter", function(self)
    l.hovered = true
    applyHeaderStyle(l)
    local tt = GameTooltip
    if tt and l.tipTitle then
      try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
      try(tt.SetText, tt, l.tipTitle)
      if l.tipBody then
        try(tt.AddLine, tt, l.tipBody, 1, 1, 1, true)
      end
      try(tt.Show, tt)
    end
  end)
  hit:SetScript("OnLeave", function()
    l.hovered = false
    applyHeaderStyle(l)
    x.hideTooltip()
  end)
  hit:Hide()
  l.hit = hit

  l.band = hit:CreateTexture(nil, "BACKGROUND", nil, 0)
  l.band:SetAllPoints(hit)
  l.hoverBg = hit:CreateTexture(nil, "BACKGROUND", nil, 2)
  l.hoverBg:SetAllPoints(hit)
  l.hoverBg:Hide()

  l.bar = hit:CreateTexture(nil, "BORDER", nil, 1)
  l.bar:SetPoint("TOPLEFT", hit, "TOPLEFT", 0, 0)
  l.bar:SetPoint("BOTTOMLEFT", hit, "BOTTOMLEFT", 0, 0)
  l.bar:SetWidth(3)

  l.edgeTop = hit:CreateTexture(nil, "BORDER", nil, 2)
  l.edgeTop:SetPoint("TOPLEFT", hit, "TOPLEFT", 3, 0)
  l.edgeTop:SetPoint("TOPRIGHT", hit, "TOPRIGHT", 0, 0)
  l.edgeTop:SetHeight(1)

  l.edgeBot = hit:CreateTexture(nil, "BORDER", nil, 2)
  l.edgeBot:SetPoint("BOTTOMLEFT", hit, "BOTTOMLEFT", 3, 0)
  l.edgeBot:SetPoint("BOTTOMRIGHT", hit, "BOTTOMRIGHT", 0, 0)
  l.edgeBot:SetHeight(1)

  -- Recessed toggle box (`[-]` / `[+]`) inside the header
  local tbox = x.newFrame("Frame", nil, hit)
  tbox:SetSize(14, 14)
  tbox:SetPoint("LEFT", hit, "LEFT", 9, 0)
  l.toggleBox = tbox
  l.toggleBg = tbox:CreateTexture(nil, "BACKGROUND", nil, 0)
  l.toggleBg:SetPoint("TOPLEFT", tbox, "TOPLEFT", 1, -1)
  l.toggleBg:SetPoint("BOTTOMRIGHT", tbox, "BOTTOMRIGHT", -1, 1)
  l.toggleEdges = makeBorderEdges(tbox, "BORDER", 1)
  l.toggle = tbox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  l.toggle:SetPoint("CENTER", tbox, "CENTER", 0, 0)
  l.toggle:SetJustifyH("CENTER")

  l.icon = hit:CreateTexture(nil, "ARTWORK", nil, 1)
  l.icon:SetSize(16, 16)
  l.icon:SetPoint("LEFT", tbox, "RIGHT", 6, 0)

  l.label = hit:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  l.label:SetPoint("LEFT", l.icon, "RIGHT", 6, 0)
  l.label:SetJustifyH("LEFT")
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(l.label, "rowName") end

  l.sub = hit:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  l.sub:SetPoint("RIGHT", hit, "RIGHT", -8, 0)
  l.sub:SetJustifyH("RIGHT")
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(l.sub, "rowSub") end

  l.slots = {}
  try(l.EnableMouseWheel, l, true)
  l:SetScript("OnMouseWheel", function(_, delta) BV.scroll(v, v.offset - delta) end)
  v.lines[i] = l
  return l
end

local function slotButton(v, l, i)
  local b = l.slots[i]
  if b then return b end
  b = ui.itemButton(l, BV.SLOT)
  if not b then return nil end
  b:SetPoint("TOPLEFT", l, "TOPLEFT", BV.SLOT_INDENT + (i - 1) * (BV.SLOT + BV.GAP), -2)
  try(b.RegisterForClicks, b, "LeftButtonUp", "RightButtonUp")
  try(b.RegisterForDrag, b, "LeftButton")
  b:SetScript("OnClick", function(self, button) if self.entry then pcall(BV.click, v, self.entry, button, self) end end)
  b:SetScript("OnDragStart", function(self) if self.entry then pcall(BV.dragOut, v, self.entry) end end)
  b:SetScript("OnReceiveDrag", function() pcall(BV.deposit, v) end)
  b:SetScript("OnEnter", function(self) if self.entry then pcall(BV.tooltip, v, self, self.entry) end end)
  b:SetScript("OnLeave", x.hideTooltip)
  try(b.EnableMouseWheel, b, true)
  b:SetScript("OnMouseWheel", function(_, delta) BV.scroll(v, v.offset - delta) end)
  l.slots[i] = b
  return b
end

local function computeColumns(width)
  local avail = math.max(BV.SLOT, width - BV.SCROLL_W - BV.SLOT_INDENT - 2)
  return math.max(1, math.floor((avail + BV.GAP) / (BV.SLOT + BV.GAP)))
end

function BV.new(host, opts)
  local v = { opts = opts or {}, live = opts and opts.live, mode = opts and opts.mode or "bank",
    tabs = {}, filterButtons = {}, filters = {}, lines = {}, offset = 0, entries = {}, flat = {},
    collapsedSections = {}, collapsedFamilies = {} }
  loadCollapsed(v)
  local f = x.newFrame("Frame", nil, host)
  if not f then return nil end
  v.frame = f
  v.width, v.height = num(v.opts.width, 400), num(v.opts.height, 360)
  v.listHeight = math.max(BV.SLOT + BV.GAP, v.height - BV.FILTER_H)
  f:SetSize(v.width, v.height)
  v.columns = computeColumns(v.width)

  -- Horizontal filter strip across the top (All + 5 category filter chips + Fold/Unfold toggle)
  local bar = x.newFrame("Frame", nil, f)
  bar:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  bar:SetHeight(BV.FILTER_H)
  local barRule = bar:CreateTexture(nil, "BACKGROUND")
  barRule:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 1)
  barRule:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 1)
  barRule:SetHeight(1)
  ui.paint(barRule, ui.LOOK.divider)
  v.filterBar = bar

  local prefix = v.opts.name
  v.allButton = makeChip(v, prefix and (prefix .. "FilterAll") or nil, "all", true)
  v.filterButtons[1] = v.allButton
  for i, sec in ipairs(BV.SECTIONS) do
    local t = makeChip(v, prefix and (prefix .. "Tab" .. i) or nil, sec.key, false)
    if t then
      t.section = sec
      t.icon:SetTexture(sec.icon)
      v.tabs[i] = t
      v.filterButtons[#v.filterButtons + 1] = t
    end
  end
  v.foldButton = makeFoldButton(v, prefix and (prefix .. "FoldAll") or nil)
  BV.layoutFilters(v)

  -- Continuous scrollable item area below the filter strip
  local list = x.newFrame("Frame", nil, f)
  list:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -BV.FILTER_H)
  list:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -BV.SCROLL_W, 0)
  try(list.EnableMouse, list, true)
  try(list.EnableMouseWheel, list, true)
  list:SetScript("OnMouseWheel", function(_, delta) BV.scroll(v, v.offset - delta) end)
  list:SetScript("OnReceiveDrag", function() pcall(BV.deposit, v) end)
  list:SetScript("OnMouseUp", function() if cursorItem() then pcall(BV.deposit, v) end end)
  v.list = list

  v.empty = list:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  v.empty:SetPoint("CENTER", list, "CENTER", 0, 0)
  v.empty:SetWidth(math.max(120, v.width - BV.SCROLL_W - 24))
  v.empty:SetJustifyH("CENTER")
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(v.empty, "body") end

  v.slider = ui.scrollBar(f, function(o)
    if o ~= v.offset then
      v.offset = o
      BV.draw(v)
    end
  end)
  if v.slider then
    v.slider:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -BV.FILTER_H - 2)
    v.slider:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, 2)
  end
  return v
end

-- Cleanly resizes the view (for resizable/docked hosts like the FF Bank tab): recalculates columns, filter bar and scroll.
function BV.resize(v, width, height)
  if not v then return end
  v.width = math.max(180, num(width, v.width))
  v.height = math.max(BV.FILTER_H + BV.SLOT + BV.GAP, num(height, v.height))
  v.listHeight = math.max(BV.SLOT + BV.GAP, v.height - BV.FILTER_H)
  v.columns = computeColumns(v.width)
  v.frame:SetSize(v.width, v.height)
  if v.empty then v.empty:SetWidth(math.max(120, v.width - BV.SCROLL_W - 24)) end
  BV.layoutFilters(v)
  BV.draw(v)
end

-- Filter helpers: multi-select category filters; empty filters table means All categories shown.
function BV.isFiltered(v)
  return v and type(v.filters) == "table" and next(v.filters) ~= nil
end

function BV.clearFilters(v)
  if not v then return end
  v.filters = {}
  v.offset = 0
  BV.draw(v)
  if v.opts.onSelect then pcall(v.opts.onSelect, nil) end
end

function BV.toggleFilter(v, key)
  if not v then return end
  if key == nil or key == "all" then return BV.clearFilters(v) end
  v.filters = v.filters or {}
  if v.filters[key] then v.filters[key] = nil else v.filters[key] = true end
  v.offset = 0
  BV.draw(v)
  if v.opts.onSelect then pcall(v.opts.onSelect, key) end
end

-- Backwards-compatible alias: toggles a category filter (or clears on nil / "all").
function BV.select(v, key)
  return BV.toggleFilter(v, key)
end

-- What the view shows: entries ({ id, key, name, count, quality, stacks? }).
function BV.show(v, entries)
  v.entries = entries or {}
  BV.draw(v)
end

function BV.scroll(v, offset)
  offset = math.max(0, math.min(v.maxOffset or 0, math.floor(offset)))
  if offset == v.offset then return end
  v.offset = offset
  BV.draw(v)
end

local function lineHeight(d)
  if d.sectionHeader then return BV.SEC_H + (d.topGap or 0) end
  if d.header then return BV.HEAD_H end
  return BV.SLOT + BV.GAP + (d.bottomGap or 0)
end

function BV.draw(v)
  local search = trimmedSearch(v)
  local searching = search ~= ""
  local data = BV.arrange(v.entries, search)
  v.data = data
  local filtered = BV.isFiltered(v)

  -- Update All button + 5 category filter chips + Fold/Unfold toggle
  if v.allButton then
    v.allButton.n = data.total
    v.allButton:SetChecked(not filtered)
    styleChip(v.allButton, not filtered, data.total == 0)
    v.allButton:Show()
  end
  for i, t in ipairs(v.tabs) do
    local d = data.tabs[i]
    t.section, t.n = d, d.count
    t.icon:SetTexture(d.icon)
    local on = filtered and v.filters[d.key] and true or false
    t:SetChecked(on)
    styleChip(t, on, d.count == 0)
    t:Show()
  end
  BV.layoutFilters(v)

  -- Flatten all active non-empty sections into one continuous scroll list, respecting collapse state (auto-expanded while searching)
  local flat, firstSection = {}, nil
  for _, sec in ipairs(data.tabs) do
    if sec.count > 0 and (not filtered or v.filters[sec.key]) then
      local topGap = firstSection and BV.SEC_GAP or 0
      if not firstSection then firstSection = sec end
      local secCollapsed = (not searching) and (v.collapsedSections and v.collapsedSections[sec.key] and true or false)
      flat[#flat + 1] = { sectionHeader = sec, topGap = topGap, collapsed = secCollapsed,
        groupCount = #sec.families, searching = searching }
      if not secCollapsed then
        for fi, fam in ipairs(sec.families) do
          local famId = sec.key .. ":" .. fam.key
          local famCollapsed = (not searching) and (v.collapsedFamilies and v.collapsedFamilies[famId] and true or false)
          local isLastFam = fi == #sec.families
          flat[#flat + 1] = { header = fam, secKey = sec.key, collapsed = famCollapsed,
            sectionLast = isLastFam and famCollapsed, searching = searching }
          if not famCollapsed then
            local totalRows = math.max(1, math.ceil(#fam.entries / v.columns))
            local rowIdx = 0
            for idx = 1, #fam.entries, v.columns do
              rowIdx = rowIdx + 1
              local row = {}
              for j = idx, math.min(#fam.entries, idx + v.columns - 1) do row[#row + 1] = fam.entries[j] end
              local isLastRow = rowIdx == totalRows
              flat[#flat + 1] = { slots = row, rowIdx = rowIdx,
                bottomGap = isLastRow and BV.FAM_GAP or 0,
                sectionLast = isLastFam and isLastRow }
            end
          end
        end
      end
    end
  end
  v.tab = firstSection or data.tabs[1]
  v.flat = flat

  -- Furthest scroll offset so the final lines fill the list height cleanly
  local listH = v.listHeight or math.max(BV.SLOT + BV.GAP, v.height - BV.FILTER_H)
  local room, k = listH, #flat
  while k >= 1 and room - lineHeight(flat[k]) >= 0 do
    room = room - lineHeight(flat[k])
    k = k - 1
  end
  v.maxOffset = k
  if v.offset > v.maxOffset then v.offset = v.maxOffset end

  local y, n, i = 0, 0, v.offset + 1
  local picked = v.opts.picked and v.opts.picked()
  while flat[i] and y + lineHeight(flat[i]) <= listH do
    local d = flat[i]
    local lh = lineHeight(d)
    n = n + 1
    local l = v.lines[n] or makeLine(v, n)
    if not l then break end
    l:ClearAllPoints()
    l:SetPoint("TOPLEFT", v.list, "TOPLEFT", 0, -y)
    l:SetPoint("TOPRIGHT", v.list, "TOPRIGHT", 0, -y)
    l:SetHeight(lh)
    l.sectionHeader = d.sectionHeader and true or false
    l.header = d.header and true or false
    l.collapsed = d.collapsed and true or false
    l.hovered = false
    if d.sectionHeader then
      local sec = d.sectionHeader
      l.sectionKey, l.familySecKey, l.familyKey = sec.key, nil, nil
      l.rowWell:Hide()
      l.catRail:Hide()
      l.famRail:Hide()
      l.hit:ClearAllPoints()
      l.hit:SetPoint("TOPLEFT", l, "TOPLEFT", 0, -(d.topGap or 0))
      l.hit:SetPoint("BOTTOMRIGHT", l, "BOTTOMRIGHT", 0, 0)
      l.bar:SetWidth(3)
      l.edgeTop:ClearAllPoints()
      l.edgeTop:SetPoint("TOPLEFT", l.hit, "TOPLEFT", 3, 0)
      l.edgeTop:SetPoint("TOPRIGHT", l.hit, "TOPRIGHT", 0, 0)
      l.edgeTop:Show()
      l.edgeBot:ClearAllPoints()
      l.edgeBot:SetPoint("BOTTOMLEFT", l.hit, "BOTTOMLEFT", 3, 0)
      l.edgeBot:SetPoint("BOTTOMRIGHT", l.hit, "BOTTOMRIGHT", 0, 0)
      l.edgeBot:Show()
      l.toggleBox:ClearAllPoints()
      l.toggleBox:SetSize(14, 14)
      l.toggleBox:SetPoint("LEFT", l.hit, "LEFT", 9, 0)
      l.toggle:SetFontObject(GameFontNormalSmall)
      l.toggle:SetText(d.collapsed and "+" or "-")
      l.icon:ClearAllPoints()
      l.icon:SetSize(16, 16)
      l.icon:SetPoint("LEFT", l.toggleBox, "RIGHT", 6, 0)
      l.icon:SetTexture(sec.icon)
      l.icon:Show()
      l.label:ClearAllPoints()
      l.label:SetPoint("LEFT", l.icon, "RIGHT", 6, 0)
      l.label:SetFontObject(GameFontNormal)
      l.label:SetText(sec.label)
      l.label:Show()
      local itemStr = plural(sec.count, "item", "items")
      local grpStr = plural(d.groupCount or #sec.families, "group", "groups")
      l.sub:SetText(d.collapsed and (itemStr .. " \194\183 collapsed") or (itemStr .. " \194\183 " .. grpStr))
      l.sub:Show()
      l.tipTitle = sec.label
      local action = d.searching and "Showing search matches" or (d.collapsed and "Click to expand" or "Click to collapse")
      l.tipBody = itemStr .. ", " .. grpStr .. "\n" .. action
      l.hit:Show()
      l.hovered = try(l.hit.IsMouseOver, l.hit) == true
      applyHeaderStyle(l)
      for _, b in ipairs(l.slots) do b:Hide() end
    elseif d.header then
      local fam = d.header
      l.sectionKey, l.familySecKey, l.familyKey = nil, d.secKey, fam.key
      l.rowWell:Hide()
      l.famRail:Hide()
      l.catRail:ClearAllPoints()
      l.catRail:SetPoint("TOPLEFT", l, "TOPLEFT", 3, 0)
      l.catRail:SetPoint("BOTTOMLEFT", l, "BOTTOMLEFT", 3, d.sectionLast and 2 or 0)
      l.catRail:Show()
      l.hit:ClearAllPoints()
      l.hit:SetPoint("TOPLEFT", l, "TOPLEFT", BV.HEAD_INDENT, -1)
      l.hit:SetPoint("BOTTOMRIGHT", l, "BOTTOMRIGHT", 0, 1)
      l.bar:SetWidth(2)
      l.edgeTop:Hide()
      l.edgeBot:ClearAllPoints()
      l.edgeBot:SetPoint("BOTTOMLEFT", l.hit, "BOTTOMLEFT", 2, 0)
      l.edgeBot:SetPoint("BOTTOMRIGHT", l.hit, "BOTTOMRIGHT", 0, 0)
      l.edgeBot:Show()
      l.toggleBox:ClearAllPoints()
      l.toggleBox:SetSize(12, 12)
      l.toggleBox:SetPoint("LEFT", l.hit, "LEFT", 7, 0)
      l.toggle:SetFontObject(GameFontHighlightSmall)
      l.toggle:SetText(d.collapsed and "+" or "-")
      l.icon:ClearAllPoints()
      l.icon:SetSize(14, 14)
      l.icon:SetPoint("LEFT", l.toggleBox, "RIGHT", 5, 0)
      l.icon:SetTexture(fam.icon)
      l.icon:Show()
      l.label:ClearAllPoints()
      l.label:SetPoint("LEFT", l.icon, "RIGHT", 5, 0)
      l.label:SetFontObject(GameFontHighlightSmall)
      l.label:SetText(fam.label)
      l.label:Show()
      local itemStr = plural(#fam.entries, "item", "items")
      l.sub:SetText(d.collapsed and (itemStr .. " \194\183 collapsed") or itemStr)
      l.sub:Show()
      l.tipTitle = fam.label
      local action = d.searching and "Showing search matches" or (d.collapsed and "Click to expand" or "Click to collapse")
      l.tipBody = itemStr .. "\n" .. action
      l.hit:Show()
      l.hovered = try(l.hit.IsMouseOver, l.hit) == true
      applyHeaderStyle(l)
      for _, b in ipairs(l.slots) do b:Hide() end
    else
      l.sectionKey, l.familySecKey, l.familyKey, l.tipTitle, l.tipBody = nil, nil, nil, nil, nil
      l.hit:Hide()
      local bgap = d.bottomGap or 0
      l.catRail:ClearAllPoints()
      l.catRail:SetPoint("TOPLEFT", l, "TOPLEFT", 3, 0)
      l.catRail:SetPoint("BOTTOMLEFT", l, "BOTTOMLEFT", 3, d.sectionLast and bgap or 0)
      paintColor(l.catRail, PAL.catRail)
      l.catRail:Show()
      l.famRail:ClearAllPoints()
      l.famRail:SetPoint("TOPLEFT", l, "TOPLEFT", BV.HEAD_INDENT, 0)
      l.famRail:SetPoint("BOTTOMLEFT", l, "BOTTOMLEFT", BV.HEAD_INDENT, bgap)
      paintColor(l.famRail, PAL.famRail)
      l.famRail:Show()
      l.rowWell:ClearAllPoints()
      l.rowWell:SetPoint("TOPLEFT", l, "TOPLEFT", BV.HEAD_INDENT + 3, 0)
      l.rowWell:SetPoint("BOTTOMRIGHT", l, "BOTTOMRIGHT", 0, bgap)
      paintColor(l.rowWell, ((d.rowIdx or 1) % 2 == 0) and PAL.rowEven or PAL.rowOdd)
      l.rowWell:Show()
      for j, e in ipairs(d.slots) do
        local b = slotButton(v, l, j)
        if b then BV.fillSlot(v, b, e, picked) end
      end
      for j = #d.slots + 1, #l.slots do l.slots[j]:Hide() end
    end
    l:Show()
    y = y + lh
    i = i + 1
  end
  for j = n + 1, #v.lines do v.lines[j]:Hide() end

  if v.slider then
    v.slider:SetMinMaxValues(0, v.maxOffset)
    v.slider:SetValue(v.offset)
    if v.maxOffset > 0 then v.slider:Show() else v.slider:Hide() end
  end

  if #flat == 0 then
    local msg
    if filtered and search ~= "" and data.total > 0 then
      msg = "No matches in selected filters — click All to see " .. data.total
        .. (data.total == 1 and " match." or " matches.")
    elseif search ~= "" then
      msg = "Nothing matches."
    elseif filtered and #v.entries > 0 then
      msg = "Nothing in selected filters."
    else
      msg = v.opts.emptyText or "Nothing here."
    end
    v.empty:SetText(msg)
    v.empty:Show()
  else
    v.empty:Hide()
  end
end

function BV.fillSlot(v, b, e, picked)
  b.entry = e
  ui.fillItemButton(b, e.id, e.count)
  local locked = false
  for _, s in ipairs(e.stacks or {}) do if s.locked then locked = true end end
  if b.stock and type(SetItemButtonDesaturated) == "function" then
    try(SetItemButtonDesaturated, b, locked)
  else
    try((b.icon or b.Icon).SetDesaturated, b.icon or b.Icon, locked)
  end
  if picked ~= nil and picked == e.key then try(b.LockHighlight, b) else try(b.UnlockHighlight, b) end
  b:Show()
end

-- Subtle Vault tab breakdown for Guild Bank tooltips: "Vault: Mats (x20), Raid (x13)"
local function vaultLine(e)
  local order, counts = {}, {}
  for _, s in ipairs(e.stacks or {}) do
    local name = str(s.tabName)
    if name ~= "" then
      if not counts[name] then
        counts[name] = 0
        order[#order + 1] = name
      end
      counts[name] = counts[name] + num(s.count, 1)
    end
  end
  if #order == 0 then return nil end
  local parts = {}
  for _, name in ipairs(order) do parts[#parts + 1] = name .. " (x" .. counts[name] .. ")" end
  return "Vault: " .. table.concat(parts, ", ")
end

-- The tooltip over a slot: at the Guild Bank or personal Bank, the game's own tooltip for that slot, else item tooltip.
function BV.tooltip(v, b, e)
  local tt = GameTooltip
  if not tt then return end
  local s = e.stacks and e.stacks[1]
  if v.live and s then
    if v.mode == "guild" and s.tab then
      try(tt.SetOwner, tt, b, "ANCHOR_RIGHT")
      if pcall(tt.SetGuildBankItem, tt, s.tab, s.slot) then
        local vl = vaultLine(e)
        if vl then try(tt.AddLine, tt, vl, 0.72, 0.70, 0.64) end
        if num(e.count, 1) > 1 then
          try(tt.AddLine, tt, "Click: take stack  |  Shift-click: split & take", 0.62, 0.60, 0.54)
        end
        try(tt.Show, tt)
        return
      end
    elseif s.bag then
      try(tt.SetOwner, tt, b, "ANCHOR_RIGHT")
      if pcall(tt.SetBagItem, tt, s.bag, s.slot) then
        if num(e.count, 1) > 1 then
          try(tt.AddLine, tt, "Click: take stack  |  Shift-click: split & take", 0.62, 0.60, 0.54)
        end
        try(tt.Show, tt)
        return
      end
    end
  end
  local t = x.recipeTooltip(b, e.id, nil, e.name)
  if t then try(t.Show, t) end
end

-- -------------------------------------------------- safe Blizzard UI hiding --
-- Zero-mutation hide via BtnSkin.lua (SetAlpha(0) + mouse-off, never SetParent / strata / scale / points)
-- so Blizzard's GuildBankFrame and BankFrame stay untainted while IsShown() remains true for the server session.
local fallbackHidden = {}

function BV.hideBlizzard(frame)
  if type(frame) ~= "table" or inCombat() then return false end
  if ns.btnSkin and type(ns.btnSkin.hideBlizzard) == "function" then
    return ns.btnSkin.hideBlizzard(frame, "bankView")
  end
  if not fallbackHidden[frame] then
    local a = num(try(frame.GetAlpha, frame), 1)
    fallbackHidden[frame] = { alpha = a > 0 and a or 1, mouse = try(frame.IsMouseEnabled, frame) ~= false }
  end
  try(frame.SetAlpha, frame, 0)
  try(frame.EnableMouse, frame, false)
  return true
end

function BV.restoreBlizzard(frame)
  if type(frame) ~= "table" or inCombat() then return false end
  if ns.btnSkin and type(ns.btnSkin.restoreBlizzard) == "function" then
    return ns.btnSkin.restoreBlizzard(frame, "bankView")
  end
  local st = fallbackHidden[frame]
  if not st then return false end
  fallbackHidden[frame] = nil
  try(frame.SetAlpha, frame, st.alpha)
  try(frame.EnableMouse, frame, st.mouse)
  return true
end

function BV.isHidden(frame)
  if type(frame) ~= "table" then return false end
  if ns.btnSkin and type(ns.btnSkin.isBlizzardHidden) == "function" then
    return ns.btnSkin.isBlizzardHidden(frame, "bankView")
  end
  return fallbackHidden[frame] ~= nil and num(try(frame.GetAlpha, frame), 1) == 0
end

-- ------------------------------------------------ bank & guild bank actions --
BV.atBank = false
BV.atGuildBank = false
BV.mode = nil -- "guild" or "bank"
BV.blizzardFallback = nil -- "guild" or "bank" when the user clicked Blizzard UI for this visit

local function container() return type(C_Container) == "table" and C_Container or {} end
local function interactionType(name, fallback)
  return (type(Enum) == "table" and type(Enum.PlayerInteractionType) == "table" and Enum.PlayerInteractionType[name]) or fallback
end

-- The bank's containers: its tabs, and the reagent bank where there is one.
function BV.bankIds()
  local ids = {}
  for _, b in ipairs(x.bankTabIds()) do ids[#ids + 1] = b end
  for _, b in ipairs(x.reagentIds()) do ids[#ids + 1] = b end
  return ids
end

-- Personal bank contents: stacks ({ id, count, quality, name, bag, slot, locked }), used slots, total slots.
function BV.readBank()
  local C, stacks, used, all = container(), {}, 0, 0
  for _, bag in ipairs(BV.bankIds()) do
    for slot = 1, num(try(C.GetContainerNumSlots or GetContainerNumSlots, bag), 0) do
      all = all + 1
      local a, b, l, q, _, _, link = try(C.GetContainerItemInfo or GetContainerItemInfo, bag, slot)
      local id, count, name
      if type(a) == "table" then
        id, count, l, q, name, link = tonumber(a.itemID), a.stackCount, a.isLocked, a.quality, a.itemName, a.hyperlink
      elseif a ~= nil then
        count = b
      end
      if a ~= nil and not id then id = tonumber(str(link):match("item:(%d+)")) end
      if id then
        used = used + 1
        stacks[#stacks + 1] = { id = id, count = num(count, 1), quality = tonumber(q), name = name, bag = bag, slot = slot,
          locked = l and true or false }
      end
    end
  end
  return stacks, used, all
end

-- Guild Bank Vault contents across all viewable tabs: stacks, used slots, total slots, and tabs metadata.
function BV.readGuildBank()
  local stacks, used, all, tabsMeta = {}, 0, 0, {}
  local numTabs = num(try(GetNumGuildBankTabs), 0)
  local maxSlots = num(MAX_GUILDBANK_SLOTS_PER_TAB, 98)
  for tab = 1, numTabs do
    local name, icon, viewable, canDeposit, numWithdrawals, remainingWithdrawals = try(GetGuildBankTabInfo, tab)
    if viewable == nil or viewable then
      local numW = tonumber(numWithdrawals)
      local rem = tonumber(remainingWithdrawals)
      if rem == nil then rem = numW end
      local canW = (numW ~= nil and numW < 0) or (rem == nil or rem ~= 0)
      local meta = { tab = tab, name = str(name) ~= "" and str(name) or ("Tab " .. tab), icon = icon,
        viewable = true, canDeposit = canDeposit and true or false,
        numWithdrawals = numW, remainingWithdrawals = rem }
      tabsMeta[#tabsMeta + 1] = meta
      for slot = 1, maxSlots do
        all = all + 1
        local link = try(GetGuildBankItemLink, tab, slot)
        local _, count, locked = try(GetGuildBankItemInfo, tab, slot)
        local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
        if id then
          used = used + 1
          local itemName = link:match("%[(.-)%]") or x.itemName(id)
          local quality = tonumber(try(C_Item and C_Item.GetItemQualityByID, id))
          stacks[#stacks + 1] = { id = id, count = num(count, 1), quality = quality, name = itemName,
            tab = tab, slot = slot, locked = locked and true or false, tabName = meta.name,
            canWithdraw = canW }
        end
      end
    end
  end
  return stacks, used, all, tabsMeta
end

function BV.queryGuildBankTabs()
  local numTabs = num(try(GetNumGuildBankTabs), 0)
  local cur = num(try(GetCurrentGuildBankTab), 0)
  local curViewable = false
  for tab = 1, numTabs do
    local _, _, viewable = try(GetGuildBankTabInfo, tab)
    if viewable == nil or viewable then
      if tab == cur then
        curViewable = true
      else
        try(QueryGuildBankTab, tab)
      end
    end
  end
  if curViewable then try(QueryGuildBankTab, cur) end
end

-- Why a move must wait now, or nil.
function BV.blocked(mode)
  mode = mode or BV.mode or "bank"
  if mode == "guild" then
    if not BV.atGuildBank then return "The guild bank is closed." end
    if inCombat() then return "Wait till the fight's over." end
    return nil
  end
  if not BV.atBank then return "The bank is closed." end
  if inCombat() then return "Wait till the fight's over." end
  if BS.run then return "Wait till the Sort's done." end
  return nil
end

local stackOf

function BV.click(v, e, button, anchor)
  if v.live then
    if cursorItem() then return BV.deposit(v) end
    if x.shiftDown() then
      local chatOpen = type(ChatEdit_GetActiveWindow) == "function" and try(ChatEdit_GetActiveWindow) ~= nil
      local CL = ns.RpChaseLoot -- typing in Chase Loot's Add box: the item goes there, a stack isn't split
      if not chatOpen and not (CL and CL.wantsLink and CL.wantsLink()) then
        local mode = v.mode or BV.mode or "bank"
        local s = stackOf(e, mode)
        if s and num(s.count, 1) > 1 then
          return BV.openSplit(v, e, anchor)
        end
      end
      return BV.link(v, e)
    end
    return BV.take(v, e)
  end
  if x.shiftDown() then return BV.link(v, e) end
  if v.opts.onPick then v.opts.onPick(e) end
end

stackOf = function(e, mode)
  if mode == "guild" then
    local lockedAny, noWithdraw = false, false
    for _, s in ipairs(e.stacks or {}) do
      if s.tab then
        if s.locked then
          lockedAny = true
        elseif s.canWithdraw == false then
          noWithdraw = true
        else
          return s, nil
        end
      end
    end
    if noWithdraw then return nil, "No withdrawals remaining." end
    if lockedAny then return nil, "Already on its way." end
    return nil, "Nothing to withdraw."
  end
  for _, s in ipairs(e.stacks or {}) do
    if s.bag and not s.locked then return s, nil end
  end
  return nil, "Already on its way."
end

local recentDst = {}
local function clearRecentDst()
  for k in pairs(recentDst) do recentDst[k] = nil end
end
local function isRecentDst(bag, slot, now)
  local key = bag .. ":" .. slot
  local at = recentDst[key]
  if not at then return false end
  if now - at > 1.0 then
    recentDst[key] = nil
    return false
  end
  return true
end
local function markRecentDst(bag, slot)
  local now = num(try(GetTime), 0)
  if now <= 0 then now = num(try(time), 0) end
  recentDst[bag .. ":" .. slot] = now
end

-- Withdraws one full stack from Guild Bank into player bags: prefers PickupGuildBankItem + PickupContainerItem
-- (works reliably even when AutoStoreGuildBankItem is broken/blocked on WoW Forever 1.60.1), falling back to
-- AutoStoreGuildBankItem when bags are full or pickup did not populate the cursor.
local function withdrawGuildStack(v, e, s)
  local C = container()
  local pickupBag = C.PickupContainerItem or PickupContainerItem
  if type(SetCurrentGuildBankTab) == "function" and try(GetCurrentGuildBankTab) ~= s.tab then
    try(SetCurrentGuildBankTab, s.tab)
  end
  local qty = math.max(1, math.floor(num(s.count, 1)))
  local dst = BV.bagSlotFor(e.id, qty)
  local method, cursorAfter = "none", false
  if dst and type(PickupGuildBankItem) == "function" and type(pickupBag) == "function" then
    try(PickupGuildBankItem, s.tab, s.slot)
    if cursorItem() then
      try(pickupBag, dst.bag, dst.slot)
      markRecentDst(dst.bag, dst.slot)
      method = "pickup+drop"
      cursorAfter = cursorItem() ~= nil
    end
  end
  if method == "none" then
    try(AutoStoreGuildBankItem, s.tab, s.slot)
    method = "autoStore"
    cursorAfter = cursorItem() ~= nil
  end
  BV.lastTake = {
    mode = "guild", tab = s.tab, slot = s.slot, id = e.id, count = qty,
    dst = dst and (dst.bag .. ":" .. dst.slot) or "none",
    method = method, cursorAfter = cursorAfter, at = num(try(time), 0),
  }
  if BV.refreshSoon then BV.refreshSoon() end
  return true
end

-- Diagnostic readout (/ff bankdiag) for live Guild Bank troubleshooting.
function BV.diag()
  local cur = num(try(GetCurrentGuildBankTab), 0)
  local nTabs = num(try(GetNumGuildBankTabs), 0)
  local hidden = BV.isHidden(GuildBankFrame)
  local hasAuto = type(AutoStoreGuildBankItem) == "function" and "yes" or "no"
  local hasPick = type(PickupGuildBankItem) == "function" and "yes" or "no"
  local lt = BV.lastTake
  local last = lt and (lt.method .. " tab=" .. tostring(lt.tab) .. ":" .. tostring(lt.slot)
    .. " dst=" .. tostring(lt.dst) .. " cur=" .. tostring(lt.cursorAfter)) or "none"
  return string.format("BankDiag mode=%s atGB=%s hidden=%s tab=%d/%d auto=%s pick=%s last=[%s]",
    tostring(BV.mode), tostring(BV.atGuildBank), tostring(hidden), cur, nTabs, hasAuto, hasPick, last)
end

-- Withdraws one stack of e into the player's bags.
function BV.take(v, e)
  local mode = v.mode or BV.mode or "bank"
  local why = BV.blocked(mode)
  if why then return BV.say(v, why) end
  local s, err = stackOf(e, mode)
  if not s then return BV.say(v, err or "Already on its way.") end
  if mode == "guild" then
    return withdrawGuildStack(v, e, s)
  end
  local C = container()
  try(C.UseContainerItem or UseContainerItem, s.bag, s.slot)
  return true
end

-- Dragging a slot picks up one stack onto the cursor.
function BV.dragOut(v, e)
  if not v.live then return end
  local mode = v.mode or BV.mode or "bank"
  local why = BV.blocked(mode)
  if why then return BV.say(v, why) end
  local s, err = stackOf(e, mode)
  if not s then return BV.say(v, err or "Already on its way.") end
  if mode == "guild" then
    try(PickupGuildBankItem, s.tab, s.slot)
    return
  end
  try(container().PickupContainerItem or PickupContainerItem, s.bag, s.slot)
end

-- Where an item put in personal bank goes: onto a partial stack of it, else first empty slot it fits.
function BV.depositSlot(id)
  local C, max = container(), BS.maxStack(id)
  local empty
  for _, bag in ipairs(BV.bankIds()) do
    local _, family = try(C.GetContainerNumFreeSlots or GetContainerNumFreeSlots, bag)
    for slot = 1, num(try(C.GetContainerNumSlots or GetContainerNumSlots, bag), 0) do
      local info = try(C.GetContainerItemInfo or GetContainerItemInfo, bag, slot)
      if type(info) == "table" then
        if tonumber(info.itemID) == id and num(info.stackCount, 1) < max and not info.isLocked then
          return { bag = bag, slot = slot }
        end
      elseif info == nil and not empty and BS.fits(id, family) then
        empty = { bag = bag, slot = slot }
      end
    end
  end
  return empty
end

-- Where an item deposited into Guild Bank Vault goes: partial stack in a canDeposit tab, else first empty slot.
function BV.guildDepositSlot(id)
  local max = BS.maxStack(id)
  local numTabs = num(try(GetNumGuildBankTabs), 0)
  local maxSlots = num(MAX_GUILDBANK_SLOTS_PER_TAB, 98)
  local empty, anyCanDeposit = nil, false
  for tab = 1, numTabs do
    local _, _, viewable, canDeposit = try(GetGuildBankTabInfo, tab)
    if (viewable == nil or viewable) and canDeposit then
      anyCanDeposit = true
      for slot = 1, maxSlots do
        local link = try(GetGuildBankItemLink, tab, slot)
        if type(link) == "string" then
          local sid = tonumber(link:match("item:(%d+)"))
          local _, count, locked = try(GetGuildBankItemInfo, tab, slot)
          if sid == id and num(count, 1) < max and not locked then
            return { tab = tab, slot = slot }, true
          end
        elseif not empty then
          empty = { tab = tab, slot = slot }
        end
      end
    end
  end
  return empty, anyCanDeposit
end

-- Drops what's on the cursor into the active bank (guild vault or personal bank).
function BV.deposit(v)
  if not v.live then return false end
  local id = cursorItem()
  if not id then return false end
  local mode = v.mode or BV.mode or "bank"
  local why = BV.blocked(mode)
  if why then return BV.say(v, why) end
  if mode == "guild" then
    local to, canDep = BV.guildDepositSlot(tonumber(id) or 0)
    if not canDep then return BV.say(v, "No deposit permission.") end
    if not to then return BV.say(v, "The guild bank is full.") end
    try(PickupGuildBankItem, to.tab, to.slot)
    return true
  end
  local to = BV.depositSlot(tonumber(id) or 0)
  if not to then return BV.say(v, "The bank is full.") end
  try(container().PickupContainerItem or PickupContainerItem, to.bag, to.slot)
  return true
end

-- Shift-click: links the item in chat.
function BV.link(v, e)
  local s = e.stacks and e.stacks[1]
  local link
  if v.live and s then
    if v.mode == "guild" and s.tab then
      link = try(GetGuildBankItemLink, s.tab, s.slot)
    elseif s.bag then
      link = try(container().GetContainerItemLink or GetContainerItemLink, s.bag, s.slot)
    end
  end
  x.linkInChat(type(link) == "string" and link or x.itemLink(e.id))
end

BV.SAY_FOR = 4
function BV.say(v, text)
  if v.opts.say then pcall(v.opts.say, text) end
  return false
end

-- --------------------------------------------------- Shift-click Split & Take --
-- Where a split stack taken from Guild Bank or personal Bank goes in the player's bags:
-- prefers an unlocked partial stack with room for qty (merging cleanly), else first empty slot in a compatible bag.
function BV.bagSlotFor(id, qty)
  local C, max = container(), BS.maxStack(id)
  qty = math.max(1, math.floor(num(qty, 1)))
  local numBags = num(NUM_BAG_SLOTS, 4)
  local bags = {}
  for bag = 0, numBags do bags[#bags + 1] = bag end
  local reagentBag = type(Enum) == "table" and type(Enum.BagIndex) == "table" and Enum.BagIndex.ReagentBag
  if type(reagentBag) == "number" and reagentBag > numBags then bags[#bags + 1] = reagentBag end
  local now = num(try(GetTime), 0)
  if now <= 0 then now = num(try(time), 0) end
  local empty, specEmpty, fallbackEmpty
  for _, bag in ipairs(bags) do
    local _, family = try(C.GetContainerNumFreeSlots or GetContainerNumFreeSlots, bag)
    family = num(family, 0)
    for slot = 1, num(try(C.GetContainerNumSlots or GetContainerNumSlots, bag), 0) do
      local a, b, l, _, _, _, link = try(C.GetContainerItemInfo or GetContainerItemInfo, bag, slot)
      local sid, count, locked
      if type(a) == "table" then
        sid, count, locked = tonumber(a.itemID), num(a.stackCount, 1), a.isLocked and true or false
      elseif a ~= nil then
        sid = tonumber(str(link):match("item:(%d+)"))
        count = num(b, 1)
        locked = l and true or false
      end
      local busy = isRecentDst(bag, slot, now)
      if sid then
        if sid == id and not locked and not busy and count + qty <= max then
          return { bag = bag, slot = slot }
        end
      elseif BS.fits(id, family) then
        if not busy then
          if family ~= 0 and not specEmpty then specEmpty = { bag = bag, slot = slot }
          elseif family == 0 and not empty then empty = { bag = bag, slot = slot } end
        elseif not fallbackEmpty then
          fallbackEmpty = { bag = bag, slot = slot }
        end
      end
    end
  end
  return specEmpty or empty or fallbackEmpty
end

-- Executes a stack split (or full-stack shortcut) from Guild Bank or personal Bank into player bags or onto cursor.
function BV.splitTake(v, e, qty, toCursor)
  if not (v and e) then return false end
  local mode = v.mode or BV.mode or "bank"
  local why = BV.blocked(mode)
  if why then
    BV.closeSplit()
    return BV.say(v, why)
  end
  local s, err = stackOf(e, mode)
  if not s then
    BV.closeSplit()
    return BV.say(v, err or "Already on its way.")
  end
  local maxQty = math.max(1, math.floor(num(s.count, 1)))
  qty = math.max(1, math.min(maxQty, math.floor(num(qty, 1))))
  local C = container()
  if qty >= maxQty then
    if toCursor then
      if mode == "guild" then
        try(PickupGuildBankItem, s.tab, s.slot)
      else
        try(C.PickupContainerItem or PickupContainerItem, s.bag, s.slot)
      end
    else
      if mode == "guild" then
        withdrawGuildStack(v, e, s)
      else
        try(C.UseContainerItem or UseContainerItem, s.bag, s.slot)
      end
    end
  else
    if toCursor then
      if mode == "guild" then
        try(SplitGuildBankItem, s.tab, s.slot, qty)
      else
        try(C.SplitContainerItem or SplitContainerItem, s.bag, s.slot, qty)
      end
    else
      local dst = BV.bagSlotFor(e.id, qty)
      if mode == "guild" then
        try(SplitGuildBankItem, s.tab, s.slot, qty)
      else
        try(C.SplitContainerItem or SplitContainerItem, s.bag, s.slot, qty)
      end
      if dst then
        try(C.PickupContainerItem or PickupContainerItem, dst.bag, dst.slot)
      else
        BV.say(v, "Bags are full — stack is on your cursor.")
      end
    end
  end
  BV.closeSplit()
  BV.refreshSoon()
  return true
end

local splitPopover = nil

local function styleSplitChip(b, enabled, active)
  local st = (not enabled) and PAL.chipEmpty or (active and PAL.chipActive or PAL.chipIdle)
  paintColor(b.bg, st.fill)
  for _, ed in ipairs(b.edges) do paintColor(ed, st.edge) end
  if b.label then b.label:SetTextColor(st.text[1], st.text[2], st.text[3]) end
end

local function updateSplitChips(sp)
  if not sp or not sp.chips then return end
  local maxQty = sp.maxQty or 1
  local half = math.max(1, math.floor(maxQty / 2))
  for _, c in ipairs(sp.chips) do
    local val = c.key == "half" and half or c.fixedVal
    c.value = val
    local ok = val <= maxQty
    if c.SetEnabled then
      c:SetEnabled(ok)
    elseif ok then
      try(c.Enable, c)
    else
      try(c.Disable, c)
    end
    styleSplitChip(c, ok, ok and sp.qty == val)
  end
end

local function setSplitQty(sp, n, fromInput)
  if not sp then return end
  local maxQty = sp.maxQty or 1
  local q = math.max(1, math.min(maxQty, math.floor(num(n, 1))))
  sp.qty = q
  if not fromInput and sp.input then
    sp.syncing = true
    sp.input:SetText(tostring(q))
    sp.syncing = false
  end
  updateSplitChips(sp)
end

local function makeSplitPopover()
  if splitPopover then return splitPopover end
  local f = x.newFrame("Frame", "FantasyForceBankSplit", UIParent)
  if not f then return nil end
  f:SetSize(224, 138)
  try(f.SetFrameStrata, f, "DIALOG")
  try(f.SetClampedToScreen, f, true)
  try(f.EnableMouse, f, true)
  try(f.EnableMouseWheel, f, true)
  f:Hide()
  if ui and ui.addDropShadow then ui.addDropShadow(f, { pad = 18, oy = -4, alpha = 0.60 }) end

  -- Obsidian background + antique-bronze frame border + header band
  f.bg = f:CreateTexture(nil, "BACKGROUND", nil, 0)
  f.bg:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  f.bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  ui.paint(f.bg, { 0.06, 0.065, 0.08, 0.97 })
  f.edges = makeBorderEdges(f, "BORDER", 2)
  for _, ed in ipairs(f.edges) do paintColor(ed, { 0.72, 0.56, 0.22, 1 }) end

  local headBand = f:CreateTexture(nil, "BACKGROUND", nil, 1)
  headBand:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  headBand:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
  headBand:SetHeight(38)
  paintColor(headBand, PAL.secBand)
  local headRule = f:CreateTexture(nil, "BORDER", nil, 1)
  headRule:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -39)
  headRule:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -39)
  headRule:SetHeight(1)
  paintColor(headRule, PAL.secEdgeBot)

  -- Header: 20x20 icon, item name, stack subtitle, close X
  f.icon = f:CreateTexture(nil, "ARTWORK", nil, 1)
  f.icon:SetSize(20, 20)
  f.icon:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -10)

  f.closeBtn = x.newFrame("Button", nil, f)
  f.closeBtn:SetSize(18, 18)
  f.closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -6)
  local xTxt = f.closeBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  xTxt:SetPoint("CENTER", f.closeBtn, "CENTER", 0, 0)
  xTxt:SetText("X")
  xTxt:SetTextColor(0.86, 0.80, 0.66)
  f.closeBtn:SetScript("OnClick", function() BV.closeSplit() end)

  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  f.title:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 7, 2)
  f.title:SetPoint("RIGHT", f.closeBtn, "LEFT", -4, 0)
  f.title:SetJustifyH("LEFT")
  try(f.title.SetWordWrap, f.title, false)

  f.sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.sub:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -2)
  f.sub:SetPoint("RIGHT", f.closeBtn, "LEFT", -4, 0)
  f.sub:SetJustifyH("LEFT")
  f.sub:SetTextColor(0.78, 0.76, 0.70)

  -- Stepper row: [-] [EditBox] [+]
  local function makeStepBtn(label, delta)
    local b = x.newFrame("Button", nil, f)
    b:SetSize(26, 22)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    b.bg:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    paintColor(b.bg, PAL.foldIdle.fill)
    b.edges = makeBorderEdges(b, "BORDER")
    for _, ed in ipairs(b.edges) do paintColor(ed, PAL.foldIdle.edge) end
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(b.bg)
    ui.paint(hl, { 1, 1, 1, 0.14 })
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.label:SetText(label)
    b.label:SetTextColor(PAL.foldIdle.text[1], PAL.foldIdle.text[2], PAL.foldIdle.text[3])
    b:SetScript("OnClick", function()
      clickSound()
      setSplitQty(f, (f.qty or 1) + delta)
    end)
    return b
  end

  f.minusBtn = makeStepBtn("-", -1)
  f.minusBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 44, -48)

  local box = x.newFrame("EditBox", nil, f)
  box:SetSize(74, 22)
  box:SetPoint("LEFT", f.minusBtn, "RIGHT", 5, 0)
  box:SetAutoFocus(false)
  try(box.SetNumeric, box, true)
  try(box.SetMaxLetters, box, 4)
  box:SetFontObject(GameFontHighlight)
  box:SetJustifyH("CENTER")
  try(box.EnableMouseWheel, box, true)
  box.bg = box:CreateTexture(nil, "BACKGROUND")
  box.bg:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
  box.bg:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -1, 1)
  ui.paint(box.bg, { 0.03, 0.035, 0.045, 1 })
  box.edges = makeBorderEdges(box, "BORDER")
  for _, ed in ipairs(box.edges) do paintColor(ed, PAL.secToggleEdge) end
  box:SetScript("OnTextChanged", function(self)
    if f.syncing then return end
    local raw = str(try(self.GetText, self)):gsub("[^%d]", "")
    local n = tonumber(raw)
    if not n then return end
    local maxQty = f.maxQty or 1
    local clamped = math.max(1, math.min(maxQty, math.floor(n)))
    setSplitQty(f, clamped, true)
    if clamped ~= n then
      f.syncing = true
      self:SetText(tostring(clamped))
      f.syncing = false
    end
  end)
  box:SetScript("OnMouseWheel", function(_, delta)
    setSplitQty(f, (f.qty or 1) + (delta > 0 and 1 or -1))
  end)
  box:SetScript("OnEnterPressed", function()
    pcall(BV.splitTake, f.view, f.entry, f.qty, false)
  end)
  box:SetScript("OnEscapePressed", function()
    BV.closeSplit()
  end)
  f.input = box

  f.plusBtn = makeStepBtn("+", 1)
  f.plusBtn:SetPoint("LEFT", box, "RIGHT", 5, 0)

  f:SetScript("OnMouseWheel", function(_, delta)
    setSplitQty(f, (f.qty or 1) + (delta > 0 and 1 or -1))
  end)

  -- Quick-pick chips row: 1, 5, 10, Half
  f.chips = {}
  local chipDefs = {
    { key = "1", text = "1", fixedVal = 1 },
    { key = "5", text = "5", fixedVal = 5 },
    { key = "10", text = "10", fixedVal = 10 },
    { key = "half", text = "Half" },
  }
  for i, def in ipairs(chipDefs) do
    local c = x.newFrame("Button", nil, f)
    c:SetSize(46, 20)
    c:SetPoint("TOPLEFT", f, "TOPLEFT", 14 + (i - 1) * 50, -78)
    c.key, c.fixedVal = def.key, def.fixedVal
    c.bg = c:CreateTexture(nil, "BACKGROUND")
    c.bg:SetPoint("TOPLEFT", c, "TOPLEFT", 1, -1)
    c.bg:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -1, 1)
    c.edges = makeBorderEdges(c, "BORDER")
    local hl = c:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(c.bg)
    ui.paint(hl, { 1, 1, 1, 0.12 })
    c.label = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    c.label:SetPoint("CENTER", c, "CENTER", 0, 0)
    c.label:SetText(def.text)
    c:SetScript("OnClick", function(self)
      if not self:IsEnabled() then return end
      clickSound()
      setSplitQty(f, self.value)
    end)
    f.chips[i] = c
  end

  -- Action row: Take (primary) + Cursor (secondary)
  f.takeBtn = ui.button(f, 0, 0, 94, "Take", function()
    pcall(BV.splitTake, f.view, f.entry, f.qty, false)
  end, "Split and place directly into your bags.")
  if f.takeBtn then
    f.takeBtn:SetHeight(22)
    f.takeBtn:ClearAllPoints()
    f.takeBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 10)
  end

  f.cursorBtn = ui.button(f, 0, 0, 94, "Cursor", function()
    pcall(BV.splitTake, f.view, f.entry, f.qty, true)
  end, "Split onto your cursor for manual placement.")
  if f.cursorBtn then
    f.cursorBtn:SetHeight(22)
    f.cursorBtn:ClearAllPoints()
    f.cursorBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 10)
  end

  -- ESC via override binding only (never UISpecialFrames!)
  if ui.closeOnEscape then
    ui.closeOnEscape(f, true, function() BV.closeSplit() end)
  end

  splitPopover = f
  BV.splitFrame = f
  return f
end

function BV.closeSplit()
  if not splitPopover then return end
  if splitPopover.input then try(splitPopover.input.ClearFocus, splitPopover.input) end
  splitPopover.view, splitPopover.entry = nil, nil
  splitPopover:Hide()
end

function BV.openSplit(v, e, anchor)
  if not (v and v.live and e) then return false end
  local mode = v.mode or BV.mode or "bank"
  local why = BV.blocked(mode)
  if why then return BV.say(v, why) end
  local s, err = stackOf(e, mode)
  if not s then return BV.say(v, err or "Already on its way.") end
  local maxQty = math.floor(num(s.count, 1))
  if maxQty <= 1 then return BV.link(v, e) end
  local sp = makeSplitPopover()
  if not sp then return false end
  sp.view, sp.entry, sp.maxQty = v, e, maxQty
  sp.icon:SetTexture(x.itemIcon(e.id) or x.QUESTION_ICON)
  sp.title:SetText(str(e.name))
  local qc = type(ITEM_QUALITY_COLORS) == "table" and e.quality and ITEM_QUALITY_COLORS[e.quality]
  if qc then
    sp.title:SetTextColor(qc.r, qc.g, qc.b)
  else
    sp.title:SetTextColor(PAL.secTitle[1], PAL.secTitle[2], PAL.secTitle[3])
  end
  local total = math.floor(num(e.count, maxQty))
  sp.sub:SetText(total > maxQty and ("Stack of " .. maxQty .. " (" .. total .. " total)") or ("Stack of " .. maxQty))
  local startQty = math.max(1, math.floor(maxQty / 2))
  setSplitQty(sp, startQty)
  sp:ClearAllPoints()
  if type(anchor) == "table" then
    sp:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 6, 0)
  elseif BV.window and BV.window.frame then
    sp:SetPoint("CENTER", BV.window.frame, "CENTER", 0, 0)
  else
    sp:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end
  sp:Show()
  try(sp.Raise, sp)
  if sp.input then
    try(sp.input.SetFocus, sp.input)
    try(sp.input.HighlightText, sp.input)
  end
  return true
end

-- --------------------------------------------------------------- the window --
BV.W, BV.H = 540, 524
BV.TOP = 62 -- where the item area starts, under the portrait window's header
local W = nil -- the window, once made

function BV.window_() return W end

local function activeBlizzardFrame(mode)
  mode = mode or BV.mode
  if mode == "guild" then return GuildBankFrame end
  return BankFrame
end

local function isOverriding()
  return BV.isHidden(activeBlizzardFrame())
end

local function placeWindow()
  local f = W and W.frame
  if not f then return end
  if isOverriding() or BV.mode == "guild" then
    local db = type(FantasyForceDB) == "table" and FantasyForceDB
    local pos = db and type(db.windows) == "table" and db.windows.GuildBank
    f:ClearAllPoints()
    if type(pos) == "table" and type(pos.point) == "string" then
      f:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, num(pos.x, 0), num(pos.y, 0))
    else
      f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 24, -104)
    end
    return
  end
  -- Side-by-side beside Blizzard's BankFrame when override is off
  local bank = BankFrame
  if type(bank) ~= "table" then return end
  local r, t = try(bank.GetRight, bank), try(bank.GetTop, bank)
  if not (r and t) then return end
  local s = num(try(bank.GetEffectiveScale, bank), 1) / num(try(f.GetEffectiveScale, f), 1)
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", r * s + BV.gap(), t * s)
end

-- Room between the bank's window and ours when side-by-side: its page tabs stand on its right past 88 slots.
BV.PAGE = 88
function BV.gap()
  local _, _, all = BV.readBank()
  return all > BV.PAGE and 40 or 6
end

local function footerText()
  local now = num(try(time), 0)
  if W.said and now - W.saidAt < BV.SAY_FOR then return W.said end
  if BV.mode ~= "guild" then
    local note = BS.note and BS.note()
    if note then return note end
  end
  local free = math.max(0, (W.all or 0) - (W.used or 0))
  return free == 1 and "1 free slot" or (free .. " free slots")
end

-- Updates mode-dependent chrome: Sort button, Blizzard UI fallback button, Guild Bank Gold bar + Deposit/Withdraw.
local function updateChrome()
  if not W then return end
  local guildMode = BV.mode == "guild"
  local overriding = isOverriding()
  if W.sortButton then
    if not guildMode and x.isBankAlt() then W.sortButton:Show() else W.sortButton:Hide() end
  end
  if W.blizzardButton then
    W.blizzardButton:ClearAllPoints()
    if W.sortButton and W.sortButton:IsShown() then
      W.blizzardButton:SetPoint("TOPRIGHT", W.frame, "TOPRIGHT", -46, -31)
    else
      W.blizzardButton:SetPoint("TOPRIGHT", W.frame, "TOPRIGHT", -12, -31)
    end
    if overriding then W.blizzardButton:Show() else W.blizzardButton:Hide() end
  end
  if W.goldText and W.depositGold and W.withdrawGold then
    if guildMode then
      local money = num(try(GetGuildBankMoney), 0)
      local coin = type(GetCoinTextureString) == "function" and try(GetCoinTextureString, money)
        or (math.floor(money / 10000) .. "g")
      W.goldText:SetText(coin)
      W.goldText:Show()
      W.depositGold:Show()
      W.withdrawGold:Show()
      local canW = try(CanWithdrawGuildBankMoney) == true
      if W.withdrawGold.SetEnabled then
        W.withdrawGold:SetEnabled(canW)
      elseif canW then
        try(W.withdrawGold.Enable, W.withdrawGold)
      else
        try(W.withdrawGold.Disable, W.withdrawGold)
      end
      W.footer:ClearAllPoints()
      W.footer:SetPoint("BOTTOMLEFT", W.page, "BOTTOMLEFT", 6, 6)
      W.footer:SetPoint("RIGHT", W.goldText, "LEFT", -8, 0)
    else
      W.goldText:Hide()
      W.depositGold:Hide()
      W.withdrawGold:Hide()
      W.footer:ClearAllPoints()
      W.footer:SetPoint("BOTTOMLEFT", W.page, "BOTTOMLEFT", 6, 6)
      W.footer:SetPoint("BOTTOMRIGHT", W.page, "BOTTOMRIGHT", -6, 6)
    end
  end
end

function BV.refresh()
  if not (W and W.frame:IsShown()) then return end
  W.view.mode = BV.mode or "bank"
  local stacks, used, all
  if BV.mode == "guild" then
    stacks, used, all = BV.readGuildBank()
  else
    stacks, used, all = BV.readBank()
  end
  W.used, W.all = used, all
  BV.show(W.view, BV.merge(stacks))
  updateChrome()
  W.footer:SetText(footerText())
end

local soon = false
function BV.refreshSoon()
  if soon then return end
  soon = true
  ns.after(0, function()
    soon = false
    pcall(BV.refresh)
  end)
end

-- Switches back to Blizzard's bank frame for this visit without closing the server session.
function BV.showBlizzardUI()
  BV.closeSplit()
  local mode = BV.mode
  local blizz = activeBlizzardFrame(mode)
  BV.blizzardFallback = mode
  if blizz then BV.restoreBlizzard(blizz) end
  if W then
    W.closing = true
    W.frame:Hide()
    W.closing = false
    W.folded = true
  end
  pcall(BV.placeIcon)
  pcall(BS.placeButtons)
end

-- Closes our window, restores any hidden Blizzard frame parent, and closes the server bank session.
function BV.closeSession()
  BV.closeSplit()
  local mode = BV.mode
  local overriding = isOverriding()
  BV.blizzardFallback = nil
  BV.close()
  if mode == "guild" then
    BV.restoreBlizzard(GuildBankFrame)
    if type(CloseGuildBankFrame) == "function" then try(CloseGuildBankFrame) end
    if BV.atGuildBank and type(C_PlayerInteractionManager) == "table" and C_PlayerInteractionManager.CloseInteraction then
      try(C_PlayerInteractionManager.CloseInteraction, interactionType("GuildBanker", 10))
    end
  elseif mode == "bank" then
    BV.restoreBlizzard(BankFrame)
    if overriding or BV.atBank then
      if type(CloseBankFrame) == "function" then try(CloseBankFrame) end
      if BV.atBank and type(C_PlayerInteractionManager) == "table" and C_PlayerInteractionManager.CloseInteraction then
        try(C_PlayerInteractionManager.CloseInteraction, interactionType("Banker", 8))
      end
    end
  end
  pcall(BV.placeIcon)
  pcall(BS.placeButtons)
end

function BV.makeWindow()
  if W then return W end
  local f = ui.makeChrome("GuildBank", "Guild Bank", BV.W, BV.H, true)
  if not f then return nil end
  try(f.SetFrameStrata, f, "HIGH")
  W = { frame = f }
  BV.window = W
  if f.ffPortrait then ui.setPortrait(f, ns.ff.panel.ICON) end
  local L = ui.LOOK

  local page = x.newFrame("Frame", nil, f)
  page:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -BV.TOP + 2)
  page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 6)
  try(page.SetFrameLevel, page, num(try(f.GetFrameLevel, f), 1) + 4)
  W.page = page
  local pageW, pageH = BV.W - 12, BV.H - BV.TOP + 2 - 6
  local footH = 26
  ui.area(page, L.list, 0, 0, pageW, -(pageH - footH))

  -- Search box on header row
  local sb = x.newFrame("EditBox", "FantasyForceGuildBankSearch", f, "SearchBoxTemplate")
    or x.newFrame("EditBox", "FantasyForceGuildBankSearchInput", f, "InputBoxTemplate")
  if sb then
    sb:SetSize(220, 20)
    sb:SetPoint("TOPLEFT", f, "TOPLEFT", 70, -33)
    sb:SetAutoFocus(false)
    local function changed() W.view.offset = 0 pcall(BV.refresh) end
    if sb.HookScript then sb:HookScript("OnTextChanged", changed) else sb:SetScript("OnTextChanged", changed) end
    if sb.HookScript then
      sb:HookScript("OnEscapePressed", function(self) self:ClearFocus() end)
      sb:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)
    end
    W.search = sb
  end

  -- Sort button (personal bank alt mode) + 1-click "Blizzard UI" fallback button (override mode)
  W.sortButton = BS.makeButton(f, 28, 26, "FantasyForceSortGuildBank")
  if W.sortButton then W.sortButton:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -29) end

  W.blizzardButton = ui.button(f, 0, 0, 88, "Blizzard UI", function() BV.showBlizzardUI() end,
    "Switch back to Blizzard's bank window for this visit.")
  if W.blizzardButton then
    W.blizzardButton:SetHeight(22)
    W.blizzardButton:ClearAllPoints()
    W.blizzardButton:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -31)
  end

  -- Shared full-scroll categorized BankView with multi-select filters
  W.view = BV.new(page, { live = true, name = "FantasyForceGuildBank", width = pageW - 12, height = pageH - footH - 8,
    search = sb,
    say = function(text)
      W.said, W.saidAt = text, num(try(time), 0)
      W.footer:SetText(text)
      ns.after(BV.SAY_FOR + 0.1, function() if W.frame:IsShown() then W.footer:SetText(footerText()) end end)
    end })
  W.view.frame:SetPoint("TOPLEFT", page, "TOPLEFT", 6, -4)

  -- Footer bar: free slots / status on left; Guild Bank gold + Deposit / Withdraw on right (guild mode)
  W.footer = page:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  W.footer:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 6, 6)
  W.footer:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -6, 6)
  W.footer:SetJustifyH("LEFT")
  ui.textIn(W.footer, L.footer)

  W.withdrawGold = ui.button(page, 0, 0, 68, "Withdraw", function() try(StaticPopup_Show, "GUILDBANK_WITHDRAW") end,
    "Withdraw gold from the guild bank.")
  if W.withdrawGold then
    W.withdrawGold:SetHeight(20)
    W.withdrawGold:ClearAllPoints()
    W.withdrawGold:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -2, 3)
    W.withdrawGold:Hide()
  end
  W.depositGold = ui.button(page, 0, 0, 62, "Deposit", function() try(StaticPopup_Show, "GUILDBANK_DEPOSIT") end,
    "Deposit gold into the guild bank.")
  if W.depositGold then
    W.depositGold:SetHeight(20)
    W.depositGold:ClearAllPoints()
    W.depositGold:SetPoint("RIGHT", W.withdrawGold, "LEFT", -4, 0)
    W.depositGold:Hide()
  end
  W.goldText = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  W.goldText:SetPoint("RIGHT", W.depositGold, "LEFT", -8, 0)
  W.goldText:SetJustifyH("RIGHT")
  W.goldText:Hide()

  W.used, W.all = 0, 0

  -- Close button: in override mode closes the server session & restores Blizzard parent; side-by-side folds to icon
  if f.CloseButton then
    f.CloseButton:SetScript("OnClick", function()
      if isOverriding() then
        pcall(BV.closeSession)
      else
        f:Hide()
      end
    end)
  end

  f:HookScript("OnHide", function()
    if (BV.atBank or BV.atGuildBank) and not W.closing then
      W.folded = true
      pcall(BV.placeIcon)
    end
    pcall(BS.placeButtons)
  end)
  f:HookScript("OnShow", function() pcall(BS.placeButtons) end)

  -- ESC closes our window and server bank session via override binding (never UISpecialFrames!)
  if ui.closeOnEscape then
    ui.closeOnEscape(f, false, function() BV.closeSession() end)
  end
  return W
end

function BV.isOpen() return W and W.frame:IsShown() and true or false end

function BV.open(mode)
  local w = BV.makeWindow()
  if not w then return false end
  BV.mode = mode or (BV.atGuildBank and "guild" or "bank")
  w.view.mode = BV.mode
  w.folded = false
  placeWindow()
  w.frame:Show()
  BV.refresh()
  pcall(BV.placeIcon)
  pcall(BS.placeButtons)
  return true
end

function BV.close()
  BV.closeSplit()
  if W then
    W.closing = true
    W.frame:Hide()
    W.closing = false
    W.folded = false
  end
  pcall(BV.placeIcon)
end

-- The folded window: "FF UI" over the open Blizzard bank/guild-bank window, back to FantasyForce's view (BtnSkin.lua's).
local icon
function BV.placeIcon()
  local anchor, mode
  if W and W.folded and BV.atGuildBank and type(GuildBankFrame) == "table"
    and try(GuildBankFrame.IsVisible, GuildBankFrame) == true and not BV.isHidden(GuildBankFrame) then
    anchor, mode = GuildBankFrame, "guild"
  elseif W and W.folded and BV.atBank and type(BankFrame) == "table"
    and try(BankFrame.IsVisible, BankFrame) == true and not BV.isHidden(BankFrame) then
    anchor, mode = BankFrame, "bank"
  end
  if anchor and not icon then
    icon = ns.btnSkin.makeBackButton("FantasyForceGuildBankIcon", "Guild Bank", function()
      BV.blizzardFallback = nil
      local m = BV.atGuildBank and "guild" or "bank"
      if BV.replacesBank() then BV.hideBlizzard(activeBlizzardFrame(m)) end
      BV.open(m)
    end)
  end
  if icon and mode then icon.title = mode == "guild" and "Guild Bank" or "Your bank" end
  ns.btnSkin.placeBackButton(icon, anchor)
end

-- Options > Character (all characters): "Replace in-game bank UI", on by default, kept per character
-- (FantasyForceCharDB.bankReplace = false when off). Applies live while a bank is open.
function BV.replacesBank() return not (type(FantasyForceCharDB) == "table" and FantasyForceCharDB.bankReplace == false) end
function BV.setReplacesBank(on)
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if on then FantasyForceCharDB.bankReplace = nil else FantasyForceCharDB.bankReplace = false end
  if BV.atGuildBank then
    if on and not inCombat() then
      BV.blizzardFallback = nil
      BV.hideBlizzard(GuildBankFrame)
      BV.open("guild")
    else
      BV.restoreBlizzard(GuildBankFrame)
      if BV.mode == "guild" then BV.close() end
    end
  elseif BV.atBank and x.isBankAlt() and BV.opensAtBank() then
    if on and not inCombat() then
      BV.blizzardFallback = nil
      BV.hideBlizzard(BankFrame)
      BV.open("bank")
    else
      BV.restoreBlizzard(BankFrame)
      if BV.isOpen() then
        placeWindow()
        updateChrome()
      end
    end
  end
  pcall(BV.placeIcon)
  pcall(BS.placeButtons)
end

-- Options > Bank alt: "Open the Guild Bank view at the bank", on by default, kept per character.
function BV.opensAtBank() return not (type(FantasyForceCharDB) == "table" and FantasyForceCharDB.bankView == false) end
function BV.setOpensAtBank(on)
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if on then FantasyForceCharDB.bankView = nil else FantasyForceCharDB.bankView = false end
  if not on then
    BV.restoreBlizzard(BankFrame)
    if BV.mode == "bank" then BV.close() end
  elseif BV.atBank and x.isBankAlt() then
    if BV.replacesBank() and not inCombat() then BV.hideBlizzard(BankFrame) end
    BV.open("bank")
  end
  pcall(BV.placeIcon)
  pcall(BS.placeButtons)
end

-- The Sort's line shows at the foot while it works (bank alt mode).
BS.onStatus(function() if W and W.frame:IsShown() then W.footer:SetText(footerText()) end end)

-- ------------------------------------------------------------------ events --
local hookedFrames = {}
local queriedGuildTabs = 0

local function shouldOverride(mode)
  if not BV.replacesBank() or inCombat() then return false end
  if mode == "guild" then
    return BV.atGuildBank and BV.blizzardFallback ~= "guild"
  elseif mode == "bank" then
    return BV.atBank and x.isBankAlt() and BV.opensAtBank() and BV.blizzardFallback ~= "bank"
  end
  return false
end

local function watchBlizzardFrame(frame, mode)
  if type(frame) ~= "table" or hookedFrames[frame] or type(frame.HookScript) ~= "function" then return end
  hookedFrames[frame] = true
  pcall(frame.HookScript, frame, "OnShow", function(self)
    if shouldOverride(mode) then
      BV.hideBlizzard(self)
      updateChrome()
      if not BV.isOpen() then BV.open(mode) end
    end
  end)
end

local function enforceOverride(mode)
  if not shouldOverride(mode) then return false end
  local blizz = activeBlizzardFrame(mode)
  if type(blizz) ~= "table" then return false end
  watchBlizzardFrame(blizz, mode)
  local ok = BV.hideBlizzard(blizz)
  updateChrome()
  return ok
end

local function onGuildBankOpened()
  BV.atGuildBank = true
  local nTabs = num(try(GetNumGuildBankTabs), 0)
  if nTabs > queriedGuildTabs then
    BV.queryGuildBankTabs()
    queriedGuildTabs = nTabs
  end
  if BV.blizzardFallback == "guild" then return end
  if inCombat() then BV.openWaits = "guild" return end
  if BV.replacesBank() then
    enforceOverride("guild")
    BV.open("guild")
    ns.after(0, function() enforceOverride("guild") end)
    ns.after(0.05, function() enforceOverride("guild") end)
  end
end

local function onGuildBankClosed()
  BV.closeSplit()
  BV.atGuildBank, BV.openWaits = false, nil
  queriedGuildTabs = 0
  if BV.blizzardFallback == "guild" then BV.blizzardFallback = nil end
  BV.restoreBlizzard(GuildBankFrame)
  if BV.mode == "guild" then BV.close() end
  pcall(BV.placeIcon)
end

local function onBankOpened()
  BV.atBank = true
  if BV.blizzardFallback == "bank" then return end
  if inCombat() then BV.openWaits = "bank" return end
  if x.isBankAlt() and BV.opensAtBank() then
    if BV.replacesBank() then
      enforceOverride("bank")
      BV.open("bank")
      ns.after(0, function() enforceOverride("bank") end)
      ns.after(0.05, function() enforceOverride("bank") end)
    else
      BV.open("bank")
      ns.after(0.05, function() if BV.isOpen() and BV.mode == "bank" then placeWindow() end end)
    end
  end
end

local function onBankClosed()
  BV.closeSplit()
  BV.atBank, BV.openWaits = false, nil
  if BV.blizzardFallback == "bank" then BV.blizzardFallback = nil end
  BV.restoreBlizzard(BankFrame)
  if BV.mode == "bank" then BV.close() end
  pcall(BV.placeIcon)
  pcall(BS.placeButtons)
end

local frame = CreateFrame and CreateFrame("Frame") or nil
if frame then
  for _, ev in ipairs({
    "PLAYER_LOGIN", "ADDON_LOADED",
    "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
    "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED",
    "GUILDBANKBAGSLOTS_CHANGED", "GUILDBANK_UPDATE_TABS", "GUILDBANK_UPDATE_MONEY",
    "GUILDBANK_UPDATE_WITHDRAWMONEY", "GUILDBANK_ITEM_LOCK_CHANGED",
    "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
    "BAG_UPDATE_DELAYED", "PLAYERBANKSLOTS_CHANGED", "PLAYERREAGENTBANKSLOTS_CHANGED",
    "ITEM_LOCK_CHANGED", "GET_ITEM_INFO_RECEIVED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
  }) do
    pcall(frame.RegisterEvent, frame, ev)
  end
  frame:SetScript("OnEvent", function(_, event, arg1)
    pcall(function()
      if event == "PLAYER_LOGIN" then
        watchBlizzardFrame(BankFrame, "bank")
        watchBlizzardFrame(GuildBankFrame, "guild")
      elseif event == "ADDON_LOADED" then
        if arg1 == "Blizzard_GuildBankUI" then
          watchBlizzardFrame(GuildBankFrame, "guild")
          enforceOverride("guild")
        end
      elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        if arg1 == interactionType("GuildBanker", 10) then
          onGuildBankOpened()
        elseif arg1 == interactionType("Banker", 8) then
          onBankOpened()
        end
      elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        if arg1 == interactionType("GuildBanker", 10) then
          onGuildBankClosed()
        elseif arg1 == interactionType("Banker", 8) then
          onBankClosed()
        end
      elseif event == "GUILDBANKFRAME_OPENED" then
        onGuildBankOpened()
      elseif event == "GUILDBANKFRAME_CLOSED" then
        onGuildBankClosed()
      elseif event == "BANKFRAME_OPENED" then
        onBankOpened()
      elseif event == "BANKFRAME_CLOSED" then
        onBankClosed()
      elseif event == "GUILDBANK_UPDATE_TABS" then
        if BV.atGuildBank then
          enforceOverride("guild")
          local nTabs = num(try(GetNumGuildBankTabs), 0)
          if nTabs > queriedGuildTabs then
            BV.queryGuildBankTabs()
            queriedGuildTabs = nTabs
          end
        end
        if W and W.frame:IsShown() then BV.refreshSoon() end
      elseif event == "GUILDBANKBAGSLOTS_CHANGED" then
        if BV.atGuildBank then enforceOverride("guild") end
        if W and W.frame:IsShown() then BV.refreshSoon() end
      elseif event == "PLAYER_REGEN_DISABLED" then
        BV.closeSplit()
      elseif event == "PLAYER_REGEN_ENABLED" then
        if not BV.atGuildBank and BV.isHidden(GuildBankFrame) then BV.restoreBlizzard(GuildBankFrame) end
        if not BV.atBank and BV.isHidden(BankFrame) then BV.restoreBlizzard(BankFrame) end
        -- a bank opened in the fight (the game's window still on our hidden parent, if it was open before): now
        local mode = BV.openWaits
        BV.openWaits = nil
        if mode and not BV.isOpen() then (mode == "guild" and onGuildBankOpened or onBankOpened)() end
      elseif event == "BAG_UPDATE_DELAYED" then
        clearRecentDst()
        if W and W.frame:IsShown() then BV.refreshSoon() end
      elseif W and W.frame:IsShown() then
        BV.refreshSoon()
      end
    end)
  end)
end
