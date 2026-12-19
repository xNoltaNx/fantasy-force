-- FantasyForce BankView: the guild bank as one easy view, shared by the bank alt's Guild Bank window at the bank and
-- the guild window's Bank tab.
--   The view:  tabs down its side for the big sections of the guild bank's one order (BankSort.lua: Trade goods,
--              Consumables, Gear, Recipes, Other), each with its icon and how many items it holds; inside a tab each
--              family (Herbs, Metal and stone, Cloth ...) under a small header with its icon, its items as large
--              slots with their counts and the game's quality borders; the stacks of one item are one slot with the
--              total. A search narrows every tab. Where things physically sit changes nothing here: the order is
--              logical. ns.bankView.merge, arrange and new.
-- Nothing of the game's is written to or hooked. Plain Lua 5.1; API calls are guarded.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx or not ns.bankSort then return end
local x, BS = ns.ffx, ns.bankSort
local try, str = ns.try, ns.str
local num = x.num
local type, pairs, ipairs, tostring, tonumber = type, pairs, ipairs, tostring, tonumber

local BV = {}
ns.bankView = BV

-- ---------------------------------------------------------------- the data --
-- The big sections, as BankSort.lua's groups name them, with their tab's label and icon.
BV.SECTIONS = {
  { key = "trade", label = "Trade goods", icon = "Interface\\Icons\\INV_Ingot_07" },
  { key = "consumables", label = "Consumables", icon = "Interface\\Icons\\INV_Potion_76" },
  { key = "gear", label = "Gear", icon = "Interface\\Icons\\INV_Chest_Plate08" },
  { key = "recipes", label = "Recipes", icon = "Interface\\Icons\\INV_Scroll_03" },
  { key = "rest", label = "Other", icon = "Interface\\Icons\\INV_Misc_Bag_10" },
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

-- Stacks ({ id, count, quality?, name?, bag?, slot? }) as one entry an item: { id, key, name, quality, count (the
-- total), stacks (the biggest first) }, in the order they came.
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
      e.stacks[#e.stacks + 1] = { bag = s.bag, slot = s.slot, count = n }
    end
  end
  for _, e in ipairs(list) do
    table.sort(e.stacks, function(a, b)
      if a.count ~= b.count then return a.count > b.count end
      if num(a.bag, 0) ~= num(b.bag, 0) then return num(a.bag, 0) < num(b.bag, 0) end
      return num(a.slot, 0) < num(b.slot, 0)
    end)
  end
  return list
end

-- Whether an entry's name has the search in it (search: lower case, trimmed; "" matches all).
local function matches(e, search)
  return search == "" or str(e.name):lower():find(search, 1, true) ~= nil
end

-- Entries ({ id, name, count, quality }) by the one order, narrowed by search: { tabs = { { key, label, icon, count,
-- families = { { key, label, icon, entries } } } } }, every section a tab (count: how many items it shows).
function BV.arrange(entries, search)
  search = str(search):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local tabs, byKey = {}, {}
  for i, s in ipairs(BV.SECTIONS) do
    tabs[i] = { key = s.key, label = s.label, icon = s.icon, count = 0, families = {} }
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
  return { tabs = tabs }
end

-- ---------------------------------------------------------------- the view --
-- One view, drawn in a host frame: v = BV.new(host, opts), placed by the host (v.frame), filled with BV.show(v,
-- entries). opts: width, height (the item area's), live (at the bank: the slots are the bank's own, see below),
-- tabsRel/tabsX/tabsY (where the first tab's top left goes: by default outside the item area's right edge), search
-- (an edit box whose text narrows it), onPick(entry) (a click, where it isn't live), picked() (the picked entry's key).
-- The slots are the game's item buttons (ItemButtonTemplate), BV.SLOT square with BV.GAP between; the tabs are the
-- game's side tabs (the spellbook's and the classic guild bank's: an icon on the skill-line tab, lit when picked).
local ui = ns.ff.ui
BV.SLOT, BV.GAP, BV.HEAD_H, BV.TAB, BV.TAB_STEP, BV.SCROLL_W = 40, 5, 24, 32, 46, 16
BV.TAB_ART = "Interface\\SpellBook\\SpellBook-SkillLineTab"
BV.TAB_LIT = "Interface\\Buttons\\CheckButtonHilight"
BV.TAB_HOVER = "Interface\\Buttons\\ButtonHilight-Square"

local function inCombat() return try(InCombatLockdown) == true end
local function cursorItem()
  local kind, id = try(GetCursorInfo)
  if kind == "item" then return tonumber(id) or true end
  return nil
end

function BV.searchText(v)
  local box = v.opts.search
  return box and str(try(box.GetText, box)) or ""
end

-- A side tab: the section's icon on the game's tab, its count in the corner as a stack's.
local function makeTab(v, i)
  local host = v.opts.tabsParent or v.frame
  local t = x.newFrame("CheckButton", v.opts.name and (v.opts.name .. "Tab" .. i) or nil, host)
  if not t then return nil end
  t:SetSize(BV.TAB, BV.TAB)
  -- the tab's plate hangs off a window's edge; inside a panel (tabsInside) the icon stands alone
  if not v.opts.tabsInside then
    local bg = t:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(64, 64)
    bg:SetPoint("TOPLEFT", t, "TOPLEFT", -3, 11)
    try(bg.SetTexture, bg, BV.TAB_ART)
    t.bg = bg
  end
  t.icon = t:CreateTexture(nil, "ARTWORK")
  t.icon:SetAllPoints()
  try(t.SetCheckedTexture, t, BV.TAB_LIT)
  try(t.SetHighlightTexture, t, BV.TAB_HOVER, "ADD")
  t.count = t:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
  t.count:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -2, 2)
  t.count:SetJustifyH("RIGHT")
  t:SetScript("OnClick", function(self)
    pcall(BV.select, v, self.section.key)
  end)
  ui.tip(t, function() return t.section and t.section.label end, function()
    local n = t.n or 0
    return n == 1 and "1 item" or (n .. " items")
  end)
  v.tabs[i] = t
  return t
end

-- A line of the item area: a family's header (its icon, its name, a thin rule under it), or a row of slots.
local function makeLine(v, i)
  local l = x.newFrame("Frame", nil, v.list)
  if not l then return nil end
  l.icon = l:CreateTexture(nil, "ARTWORK")
  l.icon:SetSize(18, 18)
  l.icon:SetPoint("LEFT", l, "LEFT", 2, 0)
  l.label = l:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  l.label:SetPoint("LEFT", l.icon, "RIGHT", 6, 0)
  l.label:SetJustifyH("LEFT")
  l.rule = l:CreateTexture(nil, "BACKGROUND")
  l.rule:SetPoint("BOTTOMLEFT", l, "BOTTOMLEFT", 0, 2)
  l.rule:SetPoint("BOTTOMRIGHT", l, "BOTTOMRIGHT", 0, 2)
  l.rule:SetHeight(1)
  ui.paint(l.rule, ui.LOOK.group.rule)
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
  b:SetPoint("TOPLEFT", l, "TOPLEFT", 2 + (i - 1) * (BV.SLOT + BV.GAP), -1)
  try(b.RegisterForClicks, b, "LeftButtonUp", "RightButtonUp")
  try(b.RegisterForDrag, b, "LeftButton")
  b:SetScript("OnClick", function(self, button) if self.entry then pcall(BV.click, v, self.entry, button) end end)
  b:SetScript("OnDragStart", function(self) if self.entry then pcall(BV.dragOut, v, self.entry) end end)
  b:SetScript("OnReceiveDrag", function() pcall(BV.deposit, v) end)
  b:SetScript("OnEnter", function(self) if self.entry then pcall(BV.tooltip, v, self, self.entry) end end)
  b:SetScript("OnLeave", x.hideTooltip)
  try(b.EnableMouseWheel, b, true)
  b:SetScript("OnMouseWheel", function(_, delta) BV.scroll(v, v.offset - delta) end)
  l.slots[i] = b
  return b
end

function BV.new(host, opts)
  local v = { opts = opts or {}, live = opts and opts.live, tabs = {}, lines = {}, offset = 0, current = "trade",
    entries = {}, flat = {} }
  local f = x.newFrame("Frame", nil, host)
  if not f then return nil end
  v.frame = f
  v.width, v.height = num(v.opts.width, 400), num(v.opts.height, 360)
  f:SetSize(v.width, v.height)
  -- tabs inside the view take a column at its right
  v.tabRoom = v.opts.tabsInside and (BV.TAB + 6) or 0
  v.columns = math.max(1, math.floor((v.width - BV.SCROLL_W - 4 - v.tabRoom) / (BV.SLOT + BV.GAP)))
  local list = x.newFrame("Frame", nil, f)
  list:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  list:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -BV.SCROLL_W - v.tabRoom, 0)
  try(list.EnableMouse, list, true)
  try(list.EnableMouseWheel, list, true)
  list:SetScript("OnMouseWheel", function(_, delta) BV.scroll(v, v.offset - delta) end)
  -- something dropped or put down on the item area goes in the bank (live)
  list:SetScript("OnReceiveDrag", function() pcall(BV.deposit, v) end)
  list:SetScript("OnMouseUp", function() if cursorItem() then pcall(BV.deposit, v) end end)
  v.list = list
  v.empty = list:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  v.empty:SetPoint("CENTER", list, "CENTER", 0, 0)
  v.empty:SetWidth(v.width - 40)
  v.slider = ui.scrollBar(f, function(o)
    if o ~= v.offset then
      v.offset = o
      BV.draw(v)
    end
  end)
  if v.slider then
    v.slider:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2 - v.tabRoom, -2)
    v.slider:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2 - v.tabRoom, 2)
  end
  for i in ipairs(BV.SECTIONS) do makeTab(v, i) end
  BV.placeTabs(v)
  return v
end

-- The tabs down the side: the first at (tabsX, tabsY) from tabsRel's top right (the item area's, by default; inside
-- it, its right column).
function BV.placeTabs(v)
  local rel = v.opts.tabsRel or v.frame
  local x0 = v.opts.tabsInside and -(BV.TAB + 2) or num(v.opts.tabsX, 2)
  for i, t in ipairs(v.tabs) do
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", rel, "TOPRIGHT", x0, num(v.opts.tabsY, 0) - (i - 1) * BV.TAB_STEP)
  end
end

function BV.resize(v, width, height)
  if not v or not v.frame then return end
  v.width = math.max(120, math.floor(num(width, v.width)))
  v.height = math.max(120, math.floor(num(height, v.height)))
  v.frame:SetSize(v.width, v.height)
  v.columns = math.max(1, math.floor((v.width - BV.SCROLL_W - 4 - v.tabRoom) / (BV.SLOT + BV.GAP)))
  if v.empty then v.empty:SetWidth(math.max(80, v.width - 40)) end
  BV.placeTabs(v)
  if v.frame:IsShown() then BV.draw(v) end
end

-- What the view shows: entries ({ id, key, name, count, quality, stacks? }).
function BV.show(v, entries)
  v.entries = entries or {}
  BV.draw(v)
end

function BV.select(v, key)
  if v.current ~= key then v.offset = 0 end
  v.current = key
  v.chosen = true
  BV.draw(v)
  if v.opts.onSelect then pcall(v.opts.onSelect, key) end
end

function BV.scroll(v, offset)
  offset = math.max(0, math.min(v.maxOffset or 0, math.floor(offset)))
  if offset == v.offset then return end
  v.offset = offset
  BV.draw(v)
end

local function lineHeight(d) return d.header and BV.HEAD_H or (BV.SLOT + BV.GAP) end

function BV.draw(v)
  local search = BV.searchText(v)
  local data = BV.arrange(v.entries, search)
  v.data = data
  local tab
  for _, t in ipairs(data.tabs) do if t.key == v.current then tab = t end end
  -- searching, a tab with nothing found gives way to the first that has some
  if tab and tab.count == 0 and search ~= "" then
    for _, t in ipairs(data.tabs) do
      if t.count > 0 then
        tab, v.current, v.offset = t, t.key, 0
        break
      end
    end
  end
  tab = tab or data.tabs[1]
  v.tab = tab
  -- the tabs
  for i, t in ipairs(v.tabs) do
    local d = data.tabs[i]
    t.section, t.n = d, d.count
    t.icon:SetTexture(d.icon)
    t.count:SetText(d.count > 0 and tostring(d.count) or "")
    t:SetChecked(d.key == tab.key)
    try(t.icon.SetDesaturated, t.icon, d.count == 0)
    t:Show()
  end
  -- the lines: each family's header, then its slots, so many a row
  local flat = {}
  for _, fam in ipairs(tab.families) do
    flat[#flat + 1] = { header = fam }
    for i = 1, #fam.entries, v.columns do
      local row = {}
      for j = i, math.min(#fam.entries, i + v.columns - 1) do row[#row + 1] = fam.entries[j] end
      flat[#flat + 1] = { slots = row }
    end
  end
  v.flat = flat
  -- the furthest it scrolls: the last lines just fill the area
  local room, k = v.height, #flat
  while k >= 1 and room - lineHeight(flat[k]) >= 0 do
    room = room - lineHeight(flat[k])
    k = k - 1
  end
  v.maxOffset = k
  if v.offset > v.maxOffset then v.offset = v.maxOffset end
  local y, n, i = 0, 0, v.offset + 1
  local picked = v.opts.picked and v.opts.picked()
  while flat[i] and y + lineHeight(flat[i]) <= v.height do
    local d = flat[i]
    n = n + 1
    local l = v.lines[n] or makeLine(v, n)
    if not l then break end
    l:ClearAllPoints()
    l:SetPoint("TOPLEFT", v.list, "TOPLEFT", 0, -y)
    l:SetPoint("TOPRIGHT", v.list, "TOPRIGHT", 0, -y)
    l:SetHeight(lineHeight(d))
    l.header = d.header and true or false
    if d.header then
      l.icon:SetTexture(d.header.icon)
      l.label:SetText(d.header.label)
      l.icon:Show()
      l.label:Show()
      l.rule:Show()
      for _, b in ipairs(l.slots) do b:Hide() end
    else
      l.icon:Hide()
      l.label:Hide()
      l.rule:Hide()
      for j, e in ipairs(d.slots) do
        local b = slotButton(v, l, j)
        if b then BV.fillSlot(v, b, e, picked) end
      end
      for j = #d.slots + 1, #l.slots do l.slots[j]:Hide() end
    end
    l:Show()
    y = y + lineHeight(d)
    i = i + 1
  end
  for j = n + 1, #v.lines do v.lines[j]:Hide() end
  if v.slider then
    v.slider:SetMinMaxValues(0, v.maxOffset)
    v.slider:SetValue(v.offset)
    if v.maxOffset > 0 then v.slider:Show() else v.slider:Hide() end
  end
  if #flat == 0 then
    v.empty:SetText(search ~= "" and "Nothing matches." or (#v.entries == 0 and (v.opts.emptyText or "Nothing here.") or "Nothing here."))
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
  -- a stack on its way (a move waiting on the server) greys, as the game's slots do
  if b.stock and type(SetItemButtonDesaturated) == "function" then
    try(SetItemButtonDesaturated, b, locked)
  else
    try((b.icon or b.Icon).SetDesaturated, b.icon or b.Icon, locked)
  end
  if picked ~= nil and picked == e.key then try(b.LockHighlight, b) else try(b.UnlockHighlight, b) end
  b:Show()
end

-- The tooltip over a slot: at the bank the game's own for that slot, else the item's.
function BV.tooltip(v, b, e)
  local tt = GameTooltip
  if not tt then return end
  local s = e.stacks and e.stacks[1]
  if v.live and s and s.bag then
    try(tt.SetOwner, tt, b, "ANCHOR_RIGHT")
    if pcall(tt.SetBagItem, tt, s.bag, s.slot) then
      try(tt.Show, tt)
      return
    end
  end
  local t = x.recipeTooltip(b, e.id, nil, e.name)
  if t then try(t.Show, t) end
end

-- ------------------------------------------------------------ at the bank --
-- The slots work as the game's bank slots do, with the same calls its own bank buttons make (Forever's UI,
-- Interface/AddOns/Blizzard_UIPanels_Game/Mainline/BankFrameTemplates.lua, BankPanelItemButtonMixin, which Forever's
-- bank buttons, CamelotBankItemButtonTemplate, inherit): a click takes a stack to the bags (its right-click:
-- C_Container.UseContainerItem(tab, slot)); dragging picks one up and dropping one in puts it down
-- (C_Container.PickupContainerItem, its OnDragStart and OnReceiveDrag); shift-click links it. Neither call is
-- restricted in Forever's API documentation (ContainerDocumentation.lua: no HasRestrictions), and both are made only
-- from the player's own click, out of combat, while the bank is open: in a fight the window still shows, but taking
-- and putting in wait (it says so), and never while the bank alt's Sort is moving things.
BV.atBank = false
local function container() return type(C_Container) == "table" and C_Container or {} end

-- The bank's containers: its tabs, and the reagent bank where there is one.
function BV.bankIds()
  local ids = {}
  for _, b in ipairs(x.bankTabIds()) do ids[#ids + 1] = b end
  for _, b in ipairs(x.reagentIds()) do ids[#ids + 1] = b end
  return ids
end

-- What the bank holds now: its stacks ({ id, count, quality, name, bag, slot, locked }), and its slots used and all.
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

-- Why a move must wait now, or nil.
function BV.blocked()
  if not BV.atBank then return "The bank is closed." end
  if inCombat() then return "Wait till the fight's over." end
  if BS.run then return "Wait till the Sort's done." end
  return nil
end

function BV.click(v, e, button)
  if v.live then
    if cursorItem() then return BV.deposit(v) end
    if x.shiftDown() then return BV.link(v, e) end
    return BV.take(v, e)
  end
  if x.shiftDown() then return BV.link(v, e) end
  if v.opts.onPick then v.opts.onPick(e) end
end

-- The stack a click takes: the biggest one not already on its way.
local function stackOf(e)
  for _, s in ipairs(e.stacks or {}) do
    if s.bag and not s.locked then return s end
  end
  return nil
end

-- One stack of e to the bags, as the game's right-click on a bank slot.
function BV.take(v, e)
  local why = BV.blocked()
  if why then return BV.say(v, why) end
  local s = stackOf(e)
  if not s then return BV.say(v, "Already on its way.") end
  local C = container()
  try(C.UseContainerItem or UseContainerItem, s.bag, s.slot)
  return true
end

-- Dragging a slot picks up one stack, as the game's.
function BV.dragOut(v, e)
  if not v.live then return end
  local why = BV.blocked()
  if why then return BV.say(v, why) end
  local s = stackOf(e)
  if s then try(container().PickupContainerItem or PickupContainerItem, s.bag, s.slot) end
end

-- Where an item put in goes: onto a stack of it with room, else the first empty slot it fits.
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

-- What's on the cursor goes in the bank, as the game's bank slot takes a drop.
function BV.deposit(v)
  if not v.live then return false end
  local id = cursorItem()
  if not id then return false end
  local why = BV.blocked()
  if why then return BV.say(v, why) end
  local to = BV.depositSlot(tonumber(id) or 0)
  if not to then return BV.say(v, "The bank is full.") end
  try(container().PickupContainerItem or PickupContainerItem, to.bag, to.slot)
  return true
end

-- Shift-click: the item's link in the chat line (at the bank, that very stack's).
function BV.link(v, e)
  local s = e.stacks and e.stacks[1]
  local link = v.live and s and s.bag and try(container().GetContainerItemLink or GetContainerItemLink, s.bag, s.slot)
  x.linkInChat(type(link) == "string" and link or x.itemLink(e.id))
end

-- A few words under the view (a move that must wait), for a few seconds: through the host's say.
BV.SAY_FOR = 4
function BV.say(v, text)
  if v.opts.say then pcall(v.opts.say, text) end
  return false
end

-- --------------------------------------------------------------- the window --
-- The Guild Bank window: when the bank alt opens the bank, beside the game's bank window, the game's portrait window
-- with the guild's icon; its search and the Sort along the top, the view under them with its tabs down the window's
-- right side, and a line at the foot (the bank's free slots, the Sort's progress, why a move waits). Our own frame:
-- the game's BankFrame is only read (where it is), never written to. It goes the moment the bank closes
-- (BANKFRAME_CLOSED: Escape, walking away, the game's X), whatever the game's window does. Closed with its own X at
-- the bank, it folds to one icon beside the bank's window that opens it again.
BV.W, BV.H = 424, 486
BV.TOP = 62 -- where the item area starts, under the portrait window's header
local W = nil -- the window, once made

function BV.window_() return W end

local function placeWindow()
  local f, bank = W and W.frame, BankFrame
  if not (f and type(bank) == "table") then return end
  local r, t = try(bank.GetRight, bank), try(bank.GetTop, bank)
  if not (r and t) then return end
  local s = num(try(bank.GetEffectiveScale, bank), 1) / num(try(f.GetEffectiveScale, f), 1)
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", r * s + BV.gap(), t * s)
end

-- Room between the bank's window and ours: its page tabs stand on its right when it has more than one page (88 slots
-- a page, Camelot/BankFrame.xml).
BV.PAGE = 88
function BV.gap()
  local _, _, all = BV.readBank()
  return all > BV.PAGE and 40 or 6
end

local function footerText()
  local now = num(try(time), 0)
  if W.said and now - W.saidAt < BV.SAY_FOR then return W.said end
  local note = BS.note and BS.note()
  if note then return note end
  local free = W.all - W.used
  return free == 1 and "1 free slot" or (free .. " free slots")
end

function BV.refresh()
  if not (W and W.frame:IsShown()) then return end
  local stacks, used, all = BV.readBank()
  W.used, W.all = used, all
  BV.show(W.view, BV.merge(stacks))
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

function BV.makeWindow()
  if W then return W end
  local f = ui.makeChrome("GuildBank", "Guild Bank", BV.W, BV.H, true)
  if not f then return nil end
  W = { frame = f }
  BV.window = W
  if f.ffPortrait then ui.setPortrait(f, ns.ff.panel.ICON) end
  local L = ui.LOOK
  -- the page over the template's inset (as the guild window's pages are): the item area, a list to read, solid over
  -- the game's marble, and the strip under it for the line at the foot
  local page = x.newFrame("Frame", nil, f)
  page:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -BV.TOP + 2)
  page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 6)
  try(page.SetFrameLevel, page, num(try(f.GetFrameLevel, f), 1) + 4)
  W.page = page
  local pageW, pageH = BV.W - 12, BV.H - BV.TOP + 2 - 6
  ui.area(page, L.list, 0, 0, pageW, -(pageH - 22))
  -- the search, then the Sort at the top right (BankSort.lua's broom)
  local sb = x.newFrame("EditBox", "FantasyForceGuildBankSearch", f, "SearchBoxTemplate")
    or x.newFrame("EditBox", "FantasyForceGuildBankSearchInput", f, "InputBoxTemplate")
  if sb then
    sb:SetSize(190, 20)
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
  W.sortButton = BS.makeButton(f, 28, 26, "FantasyForceSortGuildBank")
  if W.sortButton then W.sortButton:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -30) end
  W.view = BV.new(page, { live = true, name = "FantasyForceGuildBank", width = pageW - 12, height = pageH - 22 - 8, search = sb,
    tabsParent = f, tabsRel = f, tabsX = -2, tabsY = -BV.TOP - 2,
    say = function(text)
      W.said, W.saidAt = text, num(try(time), 0)
      W.footer:SetText(text)
      ns.after(BV.SAY_FOR + 0.1, function() if W.frame:IsShown() then W.footer:SetText(footerText()) end end)
    end })
  W.view.frame:SetPoint("TOPLEFT", page, "TOPLEFT", 6, -4)
  W.footer = page:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  W.footer:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 6, 5)
  W.footer:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -6, 5)
  W.footer:SetJustifyH("LEFT")
  ui.textIn(W.footer, L.footer)
  W.used, W.all = 0, 0
  -- closed with its own X at the bank: the icon beside the bank's window brings it back
  f:HookScript("OnHide", function()
    if BV.atBank and not W.closing then
      W.folded = true
      pcall(BV.placeIcon)
    end
    pcall(BS.placeButtons)
  end)
  f:HookScript("OnShow", function() pcall(BS.placeButtons) end)
  return W
end

function BV.isOpen() return W and W.frame:IsShown() and true or false end

function BV.open()
  local w = BV.makeWindow()
  if not w then return false end
  w.folded = false
  placeWindow()
  w.frame:Show()
  BV.refresh()
  pcall(BV.placeIcon)
  pcall(BS.placeButtons)
  return true
end

function BV.close()
  if W then
    W.closing = true
    W.frame:Hide()
    W.closing = false
    W.folded = false
  end
  pcall(BV.placeIcon)
end

-- The folded window: one icon, under the Sort beside the bank's window, while the bank is open and the window shut.
BV.ICON = "Interface\\Icons\\INV_Misc_Bag_10"
local icon
function BV.placeIcon()
  local bank = BankFrame
  local want = W and W.folded and BV.atBank and type(bank) == "table" and try(bank.IsShown, bank) == true
  if not want then
    if icon then icon:Hide() end
    return
  end
  if not icon then
    icon = ui.iconButton(UIParent, BV.ICON, 28, "Guild Bank", "Opens the Guild Bank view again.", function() BV.open() end,
      "FantasyForceGuildBankIcon")
    if not icon then return end
    try(icon.SetFrameStrata, icon, "HIGH")
  end
  local r, t = try(bank.GetRight, bank), try(bank.GetTop, bank)
  if not (r and t) then return end
  local s = num(try(bank.GetEffectiveScale, bank), 1) / num(try(UIParent.GetEffectiveScale, UIParent), 1)
  icon:ClearAllPoints()
  icon:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", r * s + 2, t * s - 38)
  icon:Show()
end

-- Options > Bank alt: "Open the Guild Bank view at the bank", on to start, kept per character
-- (FantasyForceCharDB.bankView = false when off).
function BV.opensAtBank() return not (type(FantasyForceCharDB) == "table" and FantasyForceCharDB.bankView == false) end
function BV.setOpensAtBank(on)
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if on then FantasyForceCharDB.bankView = nil else FantasyForceCharDB.bankView = false end
  if not on then BV.close() elseif BV.atBank and x.isBankAlt() then BV.open() end
end

-- The Sort's line shows at the foot while it works.
BS.onStatus(function() if W and W.frame:IsShown() then W.footer:SetText(footerText()) end end)

-- ------------------------------------------------------------------ events --
local frame = CreateFrame and CreateFrame("Frame") or nil
if frame then
  for _, ev in ipairs({ "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "BAG_UPDATE_DELAYED", "PLAYERBANKSLOTS_CHANGED",
    "PLAYERREAGENTBANKSLOTS_CHANGED", "ITEM_LOCK_CHANGED", "GET_ITEM_INFO_RECEIVED" }) do
    pcall(frame.RegisterEvent, frame, ev)
  end
  frame:SetScript("OnEvent", function(_, event)
    pcall(function()
      if event == "BANKFRAME_OPENED" then
        BV.atBank = true
        if x.isBankAlt() and BV.opensAtBank() then
          BV.open()
          ns.after(0.05, function() if BV.isOpen() then placeWindow() end end) -- once the game's window is in place
        end
      elseif event == "BANKFRAME_CLOSED" then
        BV.atBank = false
        BV.close()
      elseif W and W.frame:IsShown() then
        BV.refreshSoon()
      end
    end)
  end)
end
