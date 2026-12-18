-- The Guild Bank view, on pretend clients (run by kos.test.ts): one shared part (ns.bankView) that shows the guild
-- bank by the one order (BankSort.lua): tabs down its side for the big sections, each family under a small header,
-- and the stacks of one item as one slot with the total. At the bank the bank alt's own window opens beside the
-- game's bank window and its slots work as the game's do (click to take, drag in to deposit, shift-click to link);
-- the guild window's Bank tab shows the same view, read-only (a click picks the item, and its card offers Ask).
-- Orla is the bank alt; Grukka a guildmate.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end } -- the game's bit library
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1793000000
local timers = {}
local function after(sec, fn) timers[#timers + 1] = { at = now + sec, fn = fn } end
local function run(sec)
  local stop = now + sec
  while true do
    local pick
    for i, t in ipairs(timers) do
      if t.at <= stop and (not pick or t.at < timers[pick].at) then pick = i end
    end
    if not pick then break end
    local t = table.remove(timers, pick)
    if t.at > now then now = t.at end
    t.fn()
  end
  now = stop
end

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

local ROSTER = {
  { name = "Orla Tidesong", class = "SHAMAN", level = 20, online = true, rank = "Bank", rankIndex = 4 },
  { name = "Grukka Bonesaw", class = "WARRIOR", level = 60, online = true, rank = "Member", rankIndex = 3 },
}

-- Items as the game gives them (GetItemInfoInstant's class, subclass and slot; quality; stack size; bag family).
local function I(name, quality, classID, subclassID, more)
  local it = { name = name, quality = quality, classID = classID, subclassID = subclassID }
  for k, v in pairs(more or {}) do it[k] = v end
  return it
end
local ITEMS = {
  [13463] = I("Dreamfoil", 1, 7, 9, { family = 32 }), [2447] = I("Peacebloom", 1, 7, 9, { family = 32 }),
  [12359] = I("Thorium Bar", 1, 7, 7), [14047] = I("Runecloth", 1, 7, 5), [14048] = I("Bolt of Runecloth", 1, 7, 5),
  [14344] = I("Large Brilliant Shard", 3, 7, 12, { family = 64 }),
  [13446] = I("Major Healing Potion", 1, 0, 1), [13452] = I("Elixir of the Mongoose", 1, 0, 2),
  [12784] = I("Arcanite Reaper", 3, 2, 1, { equip = "INVTYPE_2HWEAPON", stack = 1 }),
  [12640] = I("Lionheart Helm", 4, 4, 4, { equip = "INVTYPE_HEAD", stack = 1 }),
  [13490] = I("Recipe: Greater Stoneshield Potion", 2, 9, 6, { stack = 1 }),
  [3300] = I("Rabbit's Foot", 0, 15, 0),
}

local clients = {}
local function mk(name, class, extra)
  local c
  local opts = { name = name, class = class, sources = SOURCES, db = {}, charDB = {}, items = ITEMS,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return ROSTER end,
    sendAddon = function(prefix, msg, chan)
      for _, o in ipairs(clients) do
        if o ~= c then o.fire("CHAT_MSG_ADDON", prefix, msg, chan, name) end
      end
      return 0
    end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  c = FakeGame.newClient(opts)
  clients[#clients + 1] = c
  return c
end

local O = mk("Orla Tidesong", "SHAMAN", { rankIndex = 4, db = { bankAlts = { ["Orla Tidesong"] = true } } })
local G = mk("Grukka Bonesaw", "WARRIOR")
for _, c in ipairs(clients) do
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(30)

local BV = O.ns.bankView
check(type(BV) == "table" and type(BV.merge) == "function" and type(BV.arrange) == "function",
  "ns.bankView is there: merge and arrange")

-- ------------------------------------------------------- tabs and families --
-- The bank's stacks, each where it sits (bag, slot): the stacks of one item become one entry with the total, and the
-- entries fall into the five big sections of the one order (Trade goods, Consumables, Gear, Recipes, Other), each
-- section's families (Herbs, Cloth ...) in the order, each family's items in the order.
local function st(id, count, bag, slot)
  return { id = id, count = count, bag = bag, slot = slot, quality = ITEMS[id].quality, name = ITEMS[id].name }
end
local STACKS = { st(14047, 20, 6, 2), st(13463, 20, 6, 1), st(3300, 1, 6, 3), st(14047, 7, 6, 5), st(13446, 20, 6, 4),
  st(12640, 1, 6, 6), st(13490, 1, 6, 7), st(12784, 1, 6, 8), st(2447, 14, 7, 1), st(14048, 4, 7, 2), st(14047, 13, 7, 3) }
local entries = BV.merge(STACKS)
local rune
for _, e in ipairs(entries) do if e.id == 14047 then rune = e end end
check(#entries == 9, "nine items in eleven stacks: " .. #entries)
check(rune and rune.count == 40 and #rune.stacks == 3, "Runecloth's three stacks are one entry of 40: "
  .. tostring(rune and rune.count))
check(rune.stacks[1].count == 20 and rune.stacks[2].count == 13 and rune.stacks[3].count == 7,
  "its stacks, the biggest first")

local function tabsText(view)
  local out = {}
  for _, t in ipairs(view.tabs) do out[#out + 1] = t.label .. " " .. t.count end
  return table.concat(out, ", ")
end
local function familiesText(tab)
  local out = {}
  for _, f in ipairs(tab.families) do
    local names = {}
    for _, e in ipairs(f.entries) do names[#names + 1] = e.name end
    out[#out + 1] = f.label .. ": " .. table.concat(names, ", ")
  end
  return table.concat(out, " | ")
end
local view = BV.arrange(entries, "")
check(tabsText(view) == "Trade goods 4, Consumables 1, Gear 2, Recipes 1, Other 1",
  "the five tabs, in the order, each with its count of items: " .. tabsText(view))
check(familiesText(view.tabs[1]) == "Herbs: Dreamfoil, Peacebloom | Cloth: Bolt of Runecloth, Runecloth",
  "Trade goods' families: " .. familiesText(view.tabs[1]))
check(familiesText(view.tabs[3]) == "Weapons: Arcanite Reaper | Head: Lionheart Helm", "Gear's: " .. familiesText(view.tabs[3]))
check(familiesText(view.tabs[5]) == "Junk: Rabbit's Foot", "Other's: " .. familiesText(view.tabs[5]))
for _, t in ipairs(view.tabs) do
  check(type(t.icon) == "string" and t.icon ~= "", "each tab has its icon: " .. t.label)
  for _, f in ipairs(t.families) do
    check(f.icon ~= nil, "each family has its icon: " .. f.label)
  end
end

print("bank-view: tabs and families ok")

-- ------------------------------------------------------------------ search --
-- A search narrows every tab: each tab's count is what matches in it, and only the families with a match show.
local found = BV.arrange(entries, " RUNE ")
check(tabsText(found) == "Trade goods 2, Consumables 0, Gear 0, Recipes 0, Other 0", "searching rune: " .. tabsText(found))
check(familiesText(found.tabs[1]) == "Cloth: Bolt of Runecloth, Runecloth", "only Cloth shows: " .. familiesText(found.tabs[1]))
check(#BV.arrange(entries, "zzz").tabs == 5, "nothing matching still shows the five tabs")

print("bank-view: search ok")

-- ---------------------------------------------------------- at the bank --
-- Orla's bags (a backpack of 8) and her bank's two tabs (bags 6 and 7, as C_Bank gives them).
local function s(id, count) return { id = id, count = count } end
local function bagOf(size, list)
  local out = {}
  for i = 1, size do out[i] = list[i] or false end
  return out
end
local function fill()
  O.opts.bags = {
    [0] = bagOf(8, { s(12359, 20), s(14047, 5) }),
    [6] = bagOf(12, { s(13463, 20), s(14047, 20), s(3300, 1), s(13446, 20), s(14047, 7), s(12640, 1), s(13490, 1),
      s(12784, 1) }),
    [7] = bagOf(6, { s(2447, 14), s(14048, 4), s(14047, 13) }),
  }
end
fill()
O.opts.bankBags = { 6, 7 }
local function shown(f) return f and f._shown and true or false end
local function visible(f) return f and f:IsVisible() and true or false end
-- what a view shows: its tabs (label count, the picked one starred), each shown family header, each shown slot
local function tabsOf(v)
  local out = {}
  for _, t in ipairs(v.tabs) do
    if shown(t) then
      check(t.count._text == (t.n > 0 and tostring(t.n) or ""), "a tab's count in its corner (none when empty): "
        .. tostring(t.count._text))
      out[#out + 1] = t.section.label .. " " .. t.n .. (t:GetChecked() and "*" or "")
    end
  end
  return table.concat(out, ", ")
end
local function slotsOf(v)
  local out = {}
  for _, line in ipairs(v.lines) do
    if shown(line) then
      if line.header then
        out[#out + 1] = "[" .. line.label._text .. "]"
      else
        for _, b in ipairs(line.slots) do
          if shown(b) then out[#out + 1] = b.entry.name .. " " .. b.entry.count end
        end
      end
    end
  end
  return table.concat(out, ", ")
end

-- Opening the bank opens the Guild Bank window beside the game's bank window: our own frame, the game's window style
-- (its portrait window), its top level with the bank's, just right of it. On the first tab, Trade goods.
O.openBags()
O.openBank()
run(0.2)
local W = BV.window
local win, bankWin = W and W.frame, O.env.BankFrame
check(win and shown(win), "the Guild Bank window opens with the bank")
check(win:GetParent() ~= bankWin and win ~= bankWin, "it's our own frame")
check(tostring(win._template):find("ButtonFrameTemplate", 1, true) or tostring(win._template):find("PortraitFrameTemplate", 1, true),
  "in the game's own window style: " .. tostring(win._template))
check(win:GetLeft() >= bankWin:GetRight() and win:GetLeft() <= bankWin:GetRight() + 12
  and math.abs(win:GetTop() - bankWin:GetTop()) <= 2, "just right of the bank window, level with its top: "
  .. tostring(win:GetLeft()) .. " vs " .. tostring(bankWin:GetRight()))
local v = W.view
check(tabsOf(v) == "Trade goods 4*, Consumables 1, Gear 2, Recipes 1, Other 1", "its tabs: " .. tabsOf(v))
check(slotsOf(v) == "[Herbs], Dreamfoil 20, Peacebloom 14, [Cloth], Bolt of Runecloth 4, Runecloth 40",
  "the first tab's families and slots, Runecloth's three stacks as one: " .. slotsOf(v))
-- the tabs down its right side, outside it, as the game's bank's own; each its icon
local t1, t2 = v.tabs[1], v.tabs[2]
check(t1:GetLeft() >= win:GetRight() - 4 and t2:GetTop() < t1:GetBottom(), "the tabs down its right side")
check(t1.icon._texture == "Interface\\Icons\\INV_Ingot_07", "each with its icon")
-- a slot is large and readable: the game's item button, its count and quality border
local slot
for _, line in ipairs(v.lines) do
  for _, b in ipairs(line.slots or {}) do if shown(b) and b.entry.name == "Runecloth" then slot = b end end
end
check(slot and slot:GetWidth() >= 40 and slot.Count._text == "40", "a large slot with the total: "
  .. tostring(slot and slot:GetWidth()) .. " / " .. tostring(slot and slot.Count._text))
-- another tab
FakeGame.click(O, v.tabs[3])
check(tabsOf(v) == "Trade goods 4, Consumables 1, Gear 2*, Recipes 1, Other 1", "Gear picked: " .. tabsOf(v))
check(slotsOf(v) == "[Weapons], Arcanite Reaper 1, [Head], Lionheart Helm 1", "Gear's families: " .. slotsOf(v))
FakeGame.click(O, v.tabs[1])

print("bank-view: the window at the bank ok")

-- ------------------------------------------------------ take, put in, link --
-- The slots work as the game's bank slots: a click takes a stack to the bags (the game's right-click on a bank slot,
-- C_Container.UseContainerItem), dragging one in puts it in the bank (C_Container.PickupContainerItem on a bank slot,
-- as the game's slot takes a drop), shift-click links it. The view follows as the server answers.
local function slotNamed(name)
  for _, line in ipairs(v.lines) do
    for _, b in ipairs(line.slots or {}) do if shown(b) and b.entry.name == name then return b end end
  end
  return nil
end
local function at(bag, slot)
  local x = O.opts.bags[bag][slot]
  return x and (ITEMS[x.id].name .. " " .. x.count) or "-"
end
O.used = {}
FakeGame.click(O, slotNamed("Runecloth"), "LeftButton")
check(O.used[1] == "6:2", "a click takes Runecloth's biggest stack (bank tab 6, slot 2), as the game's right-click: "
  .. tostring(O.used[1]))
run(1)
check(at(6, 2) == "-" and at(0, 2) == "Runecloth 20" and at(0, 3) == "Runecloth 5",
  "into the bags, onto the Runecloth there first: " .. at(0, 2) .. ", " .. at(0, 3))
check(slotsOf(v):find("Runecloth 20", 1, true), "the view follows: Runecloth 20 left in the bank: " .. slotsOf(v))
FakeGame.click(O, slotNamed("Bolt of Runecloth"), "RightButton")
check(O.used[2] == "7:2", "a right-click too: " .. tostring(O.used[2]))
run(1)
check(at(0, 4) == "Bolt of Runecloth 4", "to the bags' first free slot: " .. at(0, 4))
-- the tooltip is the game's own for that slot
slotNamed("Dreamfoil")._scripts.OnEnter(slotNamed("Dreamfoil"))
check(O.env.GameTooltip._text == "Dreamfoil" and O.env.GameTooltip._bagSlot == "6:1", "the game's tooltip for its slot: "
  .. tostring(O.env.GameTooltip._bagSlot))
slotNamed("Dreamfoil")._scripts.OnLeave(slotNamed("Dreamfoil"))
-- putting in: Thorium Bar picked up from the bags, put down on the view, goes in the first free bank slot
O.env.C_Container.PickupContainerItem(0, 1)
v.list._scripts.OnReceiveDrag(v.list)
check(O.cursor == nil and O.used[3] == nil, "dropped in: off the cursor, no use call")
run(1)
check(at(0, 1) == "-" and at(6, 2) == "Thorium Bar 20", "in the bank's first free slot: " .. at(6, 2))
check(slotsOf(v):find("[Metal and stone], Thorium Bar 20", 1, true), "and in the view: " .. slotsOf(v))
-- an item of which the bank has a stack with room goes onto it; a click with it held puts it in too
O.env.C_Container.PickupContainerItem(0, 3) -- the 5 Runecloth
FakeGame.click(O, slotNamed("Dreamfoil"), "LeftButton")
run(1)
check(at(6, 5) == "Runecloth 12" and at(0, 3) == "-", "onto the bank's Runecloth with room: " .. at(6, 5))
-- dragging a slot picks one stack up, as the game's
slotNamed("Peacebloom")._scripts.OnDragStart(slotNamed("Peacebloom"))
check(O.cursor and O.cursor.id == 2447 and O.cursor.bag == 7, "dragging picks its stack up")
O.env.ClearCursor()
-- shift-click links it
O.shift = true
FakeGame.click(O, slotNamed("Dreamfoil"), "LeftButton")
O.shift = false
check(tostring(O.ns.AccentChat.describeLine()):find("Dreamfoil", 1, true), "shift-click links it: "
  .. tostring(O.ns.AccentChat.describeLine()))
check(#O.used == 2, "and takes nothing")
O.ns.AccentChat.line.close()

-- In a fight it still shows, but taking and putting in wait, and it says so.
O.combat = true
FakeGame.click(O, slotNamed("Peacebloom"), "LeftButton")
O.env.C_Container.PickupContainerItem(0, 2)
v.list._scripts.OnReceiveDrag(v.list)
check(#O.used == 2 and at(7, 1) == "Peacebloom 14", "in a fight nothing moves")
check(shown(W.frame) and W.footer._text == "Wait till the fight's over.", "it says why: " .. tostring(W.footer._text))
O.env.ClearCursor()
O.combat = false
run(5)
check(not W.footer._text:find("fight", 1, true), "which goes after a few seconds: " .. tostring(W.footer._text))
-- the foot says the bank's free slots
check(W.footer._text == "8 free slots", "the bank's free slots: " .. tostring(W.footer._text))

print("bank-view: take, put in, link ok")

-- ---------------------------------------------------- opening and closing --
-- It goes the moment the bank closes (BANKFRAME_CLOSED), whatever the game's window does: Escape (the game closes its
-- bank window), walking away (the server ends it), the game's X.
fill()
O.pressEscape = function() return FakeGame.pressEscape(O) end
check(O.pressEscape() and not O.bankOpen and not shown(W.frame), "Escape closes the bank, and the window with it")
O.openBank()
run(0.2)
check(shown(W.frame), "open again with the bank")
-- walking away: the server ends the bank before the game's window has gone; the window doesn't wait for it
O.bankOpen = false
O.fire("BANKFRAME_CLOSED")
check(shown(bankWin) and not shown(W.frame), "walking away: gone at once, the game's window still up")
O.closeBank()
-- its own X at the bank folds it to one icon beside the bank's window, which opens it again
O.openBank()
run(0.2)
local folded = O.env.FantasyForceGuildBankIcon
check(not shown(folded), "no icon while it's open")
check(not shown(O.env.FantasyForceSortBank), "and the Sort beside the bank steps aside for the window's own")
FakeGame.click(O, W.frame.CloseButton)
folded = O.env.FantasyForceGuildBankIcon
check(not shown(W.frame) and shown(folded), "its X folds it to an icon")
check(folded:GetLeft() >= bankWin:GetRight() and folded:GetLeft() <= bankWin:GetRight() + 8, "beside the bank's window")
check(shown(O.env.FantasyForceSortBank) and folded:GetTop() < O.env.FantasyForceSortBank:GetBottom(), "under its Sort")
FakeGame.click(O, folded)
check(shown(W.frame) and not shown(folded), "the icon opens it again")
O.closeBank()
check(not shown(folded) and not shown(W.frame), "the bank closed: neither")
-- only on the bank alt
G.opts.bags, G.opts.bankBags = { [0] = bagOf(4, {}), [6] = bagOf(4, { s(14047, 20) }) }, { 6 }
G.openBank()
run(0.2)
check(not (G.ns.bankView.window and shown(G.ns.bankView.window.frame)), "Grukka's bank opens no Guild Bank window")
G.closeBank()
check(#O.taint == 0 and #G.taint == 0, "nothing of the game's tainted: " .. table.concat(O.taint, "; "))

print("bank-view: opening and closing ok")

-- ------------------------------------------------------------------ Options --
-- Options > Character, under Bank alt: "Open the Guild Bank view at the bank", on the bank alt only, on to start, kept
-- per character. Off, the bank opens alone.
G.slash("options")
check(not shown(G.ns.ff.panel.options.bankView), "Grukka's Options have no such tick")
G.slash("options")
O.slash("options")
local o = O.ns.ff.panel.options
local tick = o.bankView
check(shown(tick) and tick.label._text == "Open the Guild Bank view at the bank", "the bank alt's Options have it: "
  .. tostring(tick and tick.label._text))
check(tick:GetChecked(), "on to start")
check(tick:GetLeft() > o.bankAlt:GetLeft() and tick:GetTop() < o.bankAlt:GetTop(), "under Bank alt, a little in")
check(tick:GetBottom() >= o.characterSection:GetBottom() and o.sortOnOpen:GetBottom() >= o.characterSection:GetBottom(),
  "both bank alt ticks inside the section")
check(math.abs(o.sortOnOpen:GetLeft() - tick:GetLeft()) < 1 and o.sortOnOpen:GetTop() <= tick:GetTop() - 20,
  "the Sort's tick under it")
FakeGame.click(O, tick)
check(not tick:GetChecked() and O.env.FantasyForceCharDB.bankView == false, "off, kept for this character")
O.slash("options")
O.openBank()
run(0.2)
check(shown(bankWin) and not shown(W.frame), "off: the bank opens alone")
check(shown(O.env.FantasyForceSortBank), "with the Sort beside it as before")
O.closeBank()
O.slash("options")
FakeGame.click(O, tick)
check(tick:GetChecked() and O.env.FantasyForceCharDB.bankView == nil, "on again")
O.slash("options")
O.openBank()
run(0.2)
check(shown(W.frame), "on: it opens with the bank")
O.closeBank()

print("bank-view: the option ok")

-- ---------------------------------------------- the guild window's Bank tab --
-- Every guildmate's Bank tab shows the bank alt's record (their Bags and Bank) in the same view: the same part, its
-- tabs down its side, the families, each item once with its total (All adds the record's tabs up). Read-only: a click
-- picks the item and its card on the right offers Ask; nothing moves. The List is one click away.
local function rec(id, count) return { id = id, count = count, name = ITEMS[id].name, quality = ITEMS[id].quality } end
G.db().bank = { source = "alt", by = "Orla Tidesong", updated = now, tabs = {
  { name = "Bags", items = { rec(14047, 25), rec(12359, 20) } },
  { name = "Bank", items = { rec(13463, 20), rec(14047, 40), rec(2447, 14), rec(14048, 4), rec(13446, 20), rec(12640, 1),
    rec(3300, 1) } } } }
local gui = G.ns.ff.ui
G.slash("bank")
local gw = G.ns.ff.panel.views.Bank
gw.master = nil
gui.render(gw)
local gv = gw.bankView
check(gv and visible(gv.frame), "the Bank tab shows the bank view")
check(gv ~= W.view and getmetatable(gv) == getmetatable(W.view) and gv.tabs and gv.lines, "the same part as at the bank")
check(tabsOf(gv) == "Trade goods 5*, Consumables 1, Gear 1, Recipes 0, Other 1", "its tabs: " .. tabsOf(gv))
check(slotsOf(gv) == "[Herbs], Dreamfoil 20, Peacebloom 14, [Metal and stone], Thorium Bar 20, [Cloth], "
  .. "Bolt of Runecloth 4, Runecloth 65", "its families, Runecloth's Bags and Bank as one: " .. slotsOf(gv))
local rows = 0
for _, r in ipairs(gw.rows) do if shown(r) then rows = rows + 1 end end
check(rows == 0 and not shown(gw.sortHeaders.name) and not shown(gw.groupsBox), "no list rows, column headers or Groups")
-- between the left list and the card, its tabs inside it down its right side
local card = gw.detail.x - 8 + gw.frame:GetLeft()
check(gv.frame:GetLeft() >= gw.list:GetLeft() - 1 and gv.tabs[1]:GetRight() <= card and gv.tabs[1]:GetLeft() > gv.list:GetRight(),
  "between the left list and the card, the tabs down its right side: " .. tostring(gv.tabs[1]:GetRight()) .. " of " .. card)
-- the slots as large as at the bank
local function gslot(name)
  for _, line in ipairs(gv.lines) do
    for _, b in ipairs(line.slots or {}) do if shown(b) and b.entry.name == name then return b end end
  end
  return nil
end
check(gslot("Runecloth"):GetWidth() == slot:GetWidth(), "slots the size of the Guild Bank window's")
-- a click picks it: its card says how many and where, and offers Ask; nothing moves
G.used = {}
FakeGame.click(G, gslot("Runecloth"), "LeftButton")
check(gw.pick == 14047 and gw.detail.top and gw.detail.top.name == "Runecloth", "a click picks Runecloth: "
  .. tostring(gw.detail.top and gw.detail.top.name))
local ask
for _, l in ipairs(gw.detail.lines) do
  if l.button and l.button._shown and l.button.spec and l.button.spec.label == "Ask" then ask = l.button end
end
check(ask, "its card offers Ask")
check(#G.used == 0 and G.cursor == nil, "and nothing moves")
gslot("Runecloth")._scripts.OnDragStart(gslot("Runecloth"))
check(G.cursor == nil, "dragging takes nothing either")
check(gslot("Runecloth")._lockHighlight, "the picked slot stays lit")
-- shift-click links it
G.shift = true
FakeGame.click(G, gslot("Dreamfoil"), "LeftButton")
G.shift = false
check(tostring(G.ns.AccentChat.describeLine()):find("Dreamfoil", 1, true) and gw.pick == 14047, "shift-click links, picks nothing")
G.ns.AccentChat.line.close()
-- the tab's own search narrows it
gw.search:Type("pot")
check(tabsOf(gv) == "Trade goods 0, Consumables 1*, Gear 0, Recipes 0, Other 0", "searching pot: Consumables: " .. tabsOf(gv))
check(slotsOf(gv) == "[Potions], Major Healing Potion 20", "only the potion: " .. slotsOf(gv))
gw.search:Type("")
-- another tab
FakeGame.click(G, gv.tabs[3])
check(slotsOf(gv) == "[Head], Lionheart Helm 1", "Gear: " .. slotsOf(gv))
-- the List, one click away, and back
check(gw.view and gw.view.icon._texture == "Interface\\Icons\\INV_Misc_Note_01", "the switch offers the List")
FakeGame.click(G, gw.view)
check(not visible(gv.frame), "the List: the view goes")
local heads = {}
for _, d in ipairs(gw.items) do if d.header then heads[#heads + 1] = d.cat end end
check(table.concat(heads, ", ") == "Herbs, Metal and stone, Cloth, Potions, Head, Junk" and shown(gw.sortHeaders.name),
  "the list, by the same order, with its columns: " .. table.concat(heads, ", "))
check(gw.view.icon._texture == "Interface\\Buttons\\Button-Backpack-Up", "the switch offers the view back")
FakeGame.click(G, gw.view)
check(visible(gv.frame), "and back")
G.slash("bank")
check(#G.taint == 0, "nothing of the game's tainted: " .. table.concat(G.taint, "; "))

print("bank-view: the Bank tab ok")
