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
    if shown(t) then out[#out + 1] = t.section.label .. " " .. t.count._text .. (t:GetChecked() and "*" or "") end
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
