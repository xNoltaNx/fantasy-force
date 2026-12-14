-- How the window looks (run by kos.test.ts): the sorted lists' real columns, the detail pane's icon buttons and
-- whispers that start written, and nothing cut off (the detail pane, Tithes to send, the commands list).
-- Two guildmates, Azujin (an officer) and Grukka, on pretend clients joined by the guild addon channel.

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
  { name = "Azujin Rimetusk", class = "SHAMAN", level = 33, online = true, rank = "Officer", rankIndex = 1 },
  { name = "Grukka Bonesaw", class = "WARRIOR", level = 40, online = true, rank = "Member", rankIndex = 3 },
}

local ITEMS = { [2447] = { name = "Peacebloom", quality = 1, sub = "Herb", level = 0, ilvl = 5 },
  [13464] = { name = "Golden Sansam", quality = 1, sub = "Herb", ilvl = 52 },
  [3713] = { name = "Soothing Spices", quality = 1, ilvl = 25 },
  [8925] = { name = "Crystal Vial", quality = 1, ilvl = 50 },
  [13446] = { name = "Major Healing Potion", quality = 1, sub = "Potion", level = 45, ilvl = 55 },
  [2589] = { name = "Linen Cloth", quality = 1, ilvl = 5, classID = 7 },
  [14047] = { name = "Runecloth", quality = 1, ilvl = 50, classID = 7 },
  [12360] = { name = "Arcanite Bar", quality = 2, ilvl = 55, classID = 7 } }

local clients = {}
local function mk(name, class, guid, extra)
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
  c.env.UnitGUID = function(u) if u == "player" then return guid end return nil end
  clients[#clients + 1] = c
  return c
end

local function shown(f) return f and f._shown and true or false end
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end

local A = mk("Azujin Rimetusk", "SHAMAN", "Player-1-A", { rankIndex = 1 })
local B = mk("Grukka Bonesaw", "WARRIOR", "Player-1-B")
for _, c in ipairs(clients) do
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(30)
-- only what's set here: no built-in raid supplies
for _, c in ipairs(clients) do c.ns.titheData.supplies = {} end
local ui = A.ns.ff.ui

-- Grukka carries 12 Peacebloom and asks for 40; Azujin (an officer) wants 10 Major Healing Potions for the raid
B.opts.bags = { [0] = { { id = 2447, count = 12 } } }
B.fire("BAG_UPDATE_DELAYED")
run(15)
B.slash("tithe ask 2447 40 - leveling Alchemy")
A.slash("tithe goal 13446 10 - Thursday raid")
run(10)

-- The headers over a list, by column key; the text a row shows in each column.
local function headerText(w, key)
  local b = w.sortHeaders[key]
  return b and shown(b) and plain(b.text and b.text._text or b._text) or nil
end
local function rowOf(w, name)
  for _, r in ipairs(w.rows) do
    if r._shown and r.data and not r.data.header and r.data.name == name then return r end
  end
end
local function cell(r, key)
  local c = r.cells and r.cells[key]
  return c and shown(c) and plain(c._text) or nil
end
-- A region sits inside its column: between the header's left and right edges.
local function inColumn(w, key, region)
  local h = w.sortHeaders[key]
  local hl, hr = h:GetLeft(), h:GetRight()
  local l, r = region:GetLeft(), region:GetRight()
  return l and hl and l >= hl - 0.5 and r <= hr + 0.5, string.format("%s: %s..%s in %s..%s", key, tostring(l), tostring(r),
    tostring(hl), tostring(hr))
end

-- ------------------------------------------------------------ real columns --
-- Each value in its own cell under its header: on the Tithe tab, who it's for under For, how many under Need.
A.slash("tithe")
local tv = A.ns.ff.panel.views.Tithe
tv.master = tv.FARM
ui.render(tv)
check(headerText(tv, "name") == "Name" and headerText(tv, "for") == "For" and headerText(tv, "count") == "Need",
  "the Tithe list's headers: Name, For, Need: " .. tostring(headerText(tv, "name")) .. ", " .. tostring(headerText(tv, "for"))
  .. ", " .. tostring(headerText(tv, "count")))
check(not headerText(tv, "rarity") and not headerText(tv, "level"), "For takes Rarity's and Level's place")
local pb = rowOf(tv, "Peacebloom")
check(pb and cell(pb, "count") == "28" and cell(pb, "for") == "Grukka Bonesaw" and plain(pb.right._text) == "",
  "Need shows only the number, who it's for under For: " .. tostring(pb and cell(pb, "count")) .. " / "
  .. tostring(pb and cell(pb, "for")))
for _, r in ipairs(tv.rows) do
  if r._shown and r.data and not r.data.header then
    for _, key in ipairs({ "for", "count" }) do
      local ok, why = inColumn(tv, key, r.cells[key])
      check(ok, "every cell stays in its column: " .. why)
    end
    local ok, why = inColumn(tv, "name", r.label)
    check(ok, "and every name in the Name column: " .. why)
  end
end

-- The count column's header follows the list: Have on Bags and bank, Crafters on a profession, else Need.
A.opts.bags = { [0] = { { id = 2447, count = 20 } } }
A.fire("BAG_UPDATE_DELAYED")
run(15)
tv.master = tv.BAGS
ui.render(tv)
pb = rowOf(tv, "Peacebloom")
check(headerText(tv, "count") == "Have" and pb and cell(pb, "count") == "20" and cell(pb, "for") == "Grukka Bonesaw",
  "Bags and bank: how many you have, and who wants it: " .. tostring(headerText(tv, "count")) .. " / "
  .. tostring(pb and cell(pb, "count")))
A.db().characters["Azujin Rimetusk"].professions = { { name = "Alchemy", skill = 300, max = 300 } }
A.db().characters["Azujin Rimetusk"].recipes = { Alchemy = { { item = 13446, name = "Major Healing Potion" } } }
ui.crafts = nil
A.ns.tithe.changed()
tv.master = "Alchemy"
ui.render(tv)
local gs = rowOf(tv, "Golden Sansam")
check(tv.master == "Alchemy" and headerText(tv, "count") == "Crafters" and gs and cell(gs, "count") == "1",
  "a profession: how many of its crafters use it: " .. tostring(headerText(tv, "count")) .. " / " .. tostring(gs and cell(gs, "count")))
tv.master = tv.FARM
ui.render(tv)
check(headerText(tv, "count") == "Need", "and back on the Farm list, Need")

-- Sorting by For: A to Z, again Z to A (one list, Groups off).
ui.state().TitheFlat = true
local function forOrder()
  local out = {}
  for _, d in ipairs(tv.items) do if not d.header then out[#out + 1] = tostring(d.to or ""):lower() end end
  return out
end
ui.sortBy(tv, "for")
local up = forOrder()
check(#up >= 2 and up[1] ~= up[#up], "the Farm list has more than one recipient: " .. table.concat(up, ","))
for i = 2, #up do check(up[i - 1] <= up[i], "For sorts A to Z: " .. table.concat(up, ",")) end
ui.sortBy(tv, "for")
local down = forOrder()
for i = 2, #down do check(down[i - 1] >= down[i], "again, Z to A: " .. table.concat(down, ",")) end
ui.state().TitheFlat = nil
ui.state().TitheSort = nil

-- The Bank: Name, Rarity (the quality's word in its colour), Level and Count, each under its header.
A.db().bank = { source = "alt", by = "Grukka Bonesaw", updated = now,
  tabs = { { name = "Bags", items = { { id = 14047, count = 40 }, { id = 12360, count = 3 }, { id = 13446, count = 5 } } } } }
A.slash("bank")
local bv = A.ns.ff.panel.views.Bank
ui.render(bv)
check(headerText(bv, "name") == "Name" and headerText(bv, "rarity") == "Rarity" and headerText(bv, "level") == "Level"
  and headerText(bv, "count") == "Count", "the Bank's headers: Name, Rarity, Level, Count")
local bar = rowOf(bv, "Arcanite Bar")
check(bar and cell(bar, "rarity") == "Uncommon" and cell(bar, "level") == "55" and cell(bar, "count") == "3"
  and plain(bar.right._text) == "", "a row's rarity, level and count, each in its cell: " .. tostring(bar and cell(bar, "rarity"))
  .. " / " .. tostring(bar and cell(bar, "level")) .. " / " .. tostring(bar and cell(bar, "count")))
local potion = rowOf(bv, "Major Healing Potion")
check(potion and cell(potion, "level") == "45", "the required level, else the item level")
ui.sortBy(bv, "level")
bar = rowOf(bv, "Arcanite Bar")
check(cell(bar, "level") == "55" and plain(bar.right._text) == "" and cell(bar, "count") == "3",
  "sorted by level: the level stays in the Level column, the count in Count: " .. tostring(bar.right._text))
for _, r in ipairs(bv.rows) do
  if r._shown and r.data and not r.data.header and not r.data.slots then
    for _, key in ipairs({ "rarity", "level", "count" }) do
      local ok, why = inColumn(bv, key, r.cells[key])
      check(ok, "every Bank cell stays in its column: " .. why)
    end
  end
end
ui.sortBy(bv, "name")
