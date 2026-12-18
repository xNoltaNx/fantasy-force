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
-- text as the player reads it: no colours, inline icons or link codes
local function plain(s)
  return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h", ""):gsub("|h", ""))
end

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

-- Grukka (Alchemy) carries 12 Peacebloom and asks for 40; Azujin (an officer) wants 10 Major Healing Potions for
-- the raid
B.db().characters["Grukka Bonesaw"].professions = { { name = "Alchemy", skill = 100, max = 300 } }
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
-- A frame's tooltip: its title, and the lines under it.
local function tipOf(f)
  local tt = A.env.GameTooltip
  tt._text = nil
  f._scripts.OnEnter(f)
  return tt._text, table.concat(tt._lines or {}, " ")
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
      check(r.cells[key]._w and r.cells[key]._wrap == false, "a cell too long is cut (the game ends it in ...)")
    end
    local ok, why = inColumn(tv, "count", r.cells["count"])
    check(ok, "a number stays in its column: " .. why)
    -- who it's for starts in its column and may run into the empty left of the numbers', never into a number
    local number = r.cells["count"]
    check(r.cells["for"]:GetLeft() >= tv.sortHeaders["for"]:GetLeft()
      and r.cells["for"]:GetRight() <= number:GetRight() - number:GetStringWidth(), "a name never runs into its number")
    ok, why = inColumn(tv, "name", r.label)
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
-- a sort remembered from before, by a column the Tithe no longer has: back to its own, most needed first
ui.state().TitheSort = { key = "rarity", desc = true }
ui.render(tv)
check(ui.sortState(tv).key == "count" and not ui.sortState(tv).desc, "a sort by a column that's gone falls back: "
  .. tostring(ui.sortState(tv).key))

-- The Bank: Name, Rarity (the quality's word in its colour), Level and Count, each under its header.
A.db().bank = { source = "alt", by = "Grukka Bonesaw", updated = now,
  tabs = { { name = "Bags", items = { { id = 14047, count = 40 }, { id = 12360, count = 3 }, { id = 13446, count = 5 } } } } }
A.slash("bank")
local bv = A.ns.ff.panel.views.Bank
ui.state().bankList = true -- the List (its Guild Bank view: bank-view.test.lua)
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
    for _, key in ipairs({ "level", "count" }) do
      local ok, why = inColumn(bv, key, r.cells[key])
      check(ok, "every Bank number stays in its column: " .. why)
    end
    -- "Uncommon" may run into the empty left of Level's column, never into a level
    local number = r.cells["level"]
    check(r.cells["rarity"]:GetRight() <= number:GetRight() - (shown(number) and number:GetStringWidth() or 0),
      "a rarity never runs into its level")
  end
end
ui.sortBy(bv, "name")

-- The Bank's view switch is an icon, no word: its tooltip names the view it switches to.
local switch = bv.view
check(switch and shown(switch) and switch.icon and not (switch.text and plain(switch.text._text) ~= ""),
  "the view switch is an icon alone")
check(tipOf(switch) == "Guild Bank view" and switch.icon._texture == "Interface\\Buttons\\Button-Backpack-Up",
  "on the list it offers the Guild Bank view: " .. tostring(tipOf(switch)))
FakeGame.click(A, switch)
check(not bv.listShown and tipOf(switch) == "List" and switch.icon._texture == "Interface\\Icons\\INV_Misc_Note_01",
  "on the view it offers the list")
FakeGame.click(A, switch)
check(bv.listShown, "and back")
ui.state().bankList = nil

-- ---------------------------------------- the detail pane: icons, and whispers that start written --
-- Whisper is a speech bubble and Mail an envelope (their tooltips say which), so a full name fits beside them;
-- a whisper opens the chat line with a message and the item's link already in it, to edit before Enter.
local BUBBLE, ENVELOPE = "Interface\\GossipFrame\\GossipGossipIcon", "Interface\\Icons\\INV_Letter_15"
local function detailLine(w, text)
  for _, l in ipairs(w.detail.lines) do
    if shown(l.text) and plain(l.text._text):find(text, 1, true) then return l end
  end
end
local function written() return plain(A.ns.AccentChat.describeLine()) end

-- Tithe: Grukka (Alchemy) is saving Peacebloom
A.slash("tithe")
tv.master = tv.ASKS
tv.pick = nil
ui.render(tv)
check(tv.detail.top and tv.detail.top.name == "Peacebloom", "Saving for shows Peacebloom")
local saver = detailLine(tv, "Grukka Bonesaw")
check(saver and not shown(saver.button) and shown(saver.iconButton) and saver.iconButton.icon._texture == BUBBLE,
  "Whisper is a speech bubble: " .. tostring(saver and saver.iconButton and saver.iconButton.icon._texture))
check(tipOf(saver.iconButton) == "Whisper", "its tooltip says Whisper")
check(saver.text._w >= 130, "the name gets the room: " .. tostring(saver.text._w))
FakeGame.click(A, saver.iconButton)
check(written() == "/w Grukka Bonesaw I have [Peacebloom] for your Alchemy ask",
  "the whisper starts written, the item linked: " .. tostring(written()))
A.ns.AccentChat.line.close()
A.openMail()
run(1)
ui.render(tv)
saver = detailLine(tv, "Grukka Bonesaw")
check(saver and shown(saver.iconButton) and saver.iconButton.icon._texture == ENVELOPE and tipOf(saver.iconButton) == "Mail",
  "at a mailbox, Mail is an envelope")
A.closeMail()
ui.render(tv)

-- Crafting: Grukka (online) and 24 others can make Major Healing Potions
local POTION_KEY = A.ns.ff.asks.keyOf("Alchemy", { item = 13446 })
local crafters = A.db().shared.crafters
crafters["Grukka Bonesaw"] = { class = "WARRIOR", professions = { Alchemy = { skill = 300, recipes = { { item = 13446 } } } } }
for i = 1, 24 do
  crafters["Crafter " .. string.char(64 + i) .. "ardwell"] = { class = "MAGE",
    professions = { Alchemy = { skill = 250 + i, recipes = { { item = 13446 } } } } }
end
ui.crafts = nil
A.slash("crafts")
local cv = A.ns.ff.panel.views.Crafts
cv.master = "Alchemy"
cv.pick = POTION_KEY
ui.render(cv)
check(cv.detail.top and cv.detail.top.name == "Major Healing Potion", "the potion is picked")
local heading = detailLine(cv, "Crafters")
check(heading and plain(heading.a._text) == "Level" and plain(heading.b._text) == "Skill" and not shown(heading.button),
  "the crafters' heading: Level and Skill, nothing beside them")
check(detailLine(cv, "Want it made?") and shown(detailLine(cv, "Want it made?").button)
  and detailLine(cv, "Want it made?").button.spec.label == "Request", "Request has a line of its own, above the crafters")
local grukka = detailLine(cv, "Grukka Bonesaw")
check(grukka and shown(grukka.iconButton) and grukka.iconButton.icon._texture == BUBBLE and tipOf(grukka.iconButton) == "Whisper",
  "a crafter's Whisper is the speech bubble")
check(grukka.text._w >= 120, "and a full name fits, even beside the scroll bar: " .. tostring(grukka.text._w))
FakeGame.click(A, grukka.iconButton)
check(written() == "/w Grukka Bonesaw Could you make [Major Healing Potion]?", "asking them, written: " .. tostring(written()))
A.ns.AccentChat.line.close()
-- Grukka asks for 10; Azujin (who knows it too) sees the request and whispers him
local ok =B.ns.ff.asks.create({ key = POTION_KEY, prof = "Alchemy", item = 13446 }, 10, true)
check(ok, "Grukka asks for 10 Major Healing Potions")
run(10)
cv.master = A.ns.ff.asks.REQ
ui.render(cv)
local asker = detailLine(cv, "Grukka Bonesaw")
check(asker and shown(asker.iconButton) and asker.iconButton.icon._texture == BUBBLE, "the asker's Whisper is the speech bubble")
FakeGame.click(A, asker.iconButton)
check(written() == "/w Grukka Bonesaw I can make [Major Healing Potion] x10 for you.", "offering to make it, written: "
  .. tostring(written()))
A.ns.AccentChat.line.close()
cv.master = "Alchemy"
ui.render(cv)

-- -------------------------------------------------------------- nothing cut off --
-- The detail pane: 25 crafters are more lines than it has room for. A scroll bar beside them (no wheel needed)
-- reaches every line; the lines make room for it.
local d = cv.detail
local all = d.top.lines
check(#all > 20 and d.scroll and shown(d.scroll), "more lines than room: a scroll bar shows (" .. #all .. " lines)")
local _, maxV = d.scroll:GetMinMaxValues()
local seen = {}
for v = 0, maxV do
  d.scroll:SetValue(v)
  for _, l in ipairs(d.lines) do if shown(l.text) then seen[plain(l.text._text)] = true end end
end
for _, spec in ipairs(all) do
  check(seen[plain(spec.text)], "every line can be scrolled to: " .. plain(spec.text))
end
local last = detailLine(cv, plain(all[#all].text))
check(last and shown(last.iconButton) and last.iconButton:GetRight() <= d.scroll:GetLeft(),
  "at the bottom, the last crafter, its Whisper clear of the scroll bar: " .. plain(all[#all].text))
check(d.scroll:GetRight() <= cv.frame:GetRight(), "the scroll bar inside the window")
d.scroll:SetValue(0)
cv.master = A.ns.ff.asks.REQ
ui.render(cv)
check(not shown(d.scroll), "a short detail has no scroll bar")
cv.master = "Alchemy"
ui.render(cv)

-- Tithes to send: 15 guildmates want Peacebloom Azujin carries. The panel is never taller than the mail window;
-- the rows scroll, and Send all stays on it.
for i = 1, 14 do
  local name = "Saver " .. string.char(64 + i) .. "olstead"
  A.db().tithes[A.ns.Sync.titheId("ask", name, 2447)] = { kind = "ask", by = name, item = 2447, qty = 1, have = 0,
    state = "open", created = now, updated = now }
end
A.opts.bags = { [0] = { { id = 2447, count = 60 } } }
A.fire("BAG_UPDATE_DELAYED")
run(15)
A.ns.tithe.changed()
A.openMail()
run(1)
local mp, mf = A.ns.tithe.mailPanel, A.env.MailFrame
check(#A.ns.tithe.outbox() == 15 and shown(mp), "15 rows to send: " .. #A.ns.tithe.outbox())
check(mp:GetHeight() <= mf:GetHeight() and mp:GetBottom() >= mf:GetBottom(),
  "no taller than the mail window: " .. mp:GetHeight() .. " beside " .. mf:GetHeight())
check(shown(mp.sendAll) and mp.sendAll:GetBottom() >= mp:GetBottom() and mp.sendAll:GetTop() <= mp:GetTop(), "Send all is on it")
check(mp.scroll and shown(mp.scroll) and mp.scroll:GetRight() <= mp:GetRight(), "a scroll bar for the rows")
local _, maxRow = mp.scroll:GetMinMaxValues()
local names = {}
for v = 0, maxRow do
  mp.scroll:SetValue(v)
  local first = true
  for _, r in ipairs(mp.rows) do
    if shown(r) then
      names[plain(r.name._text)] = true
      check(shown(r.divider) == not first, "a line above every row shown but the first")
      first = false
      check(r:GetBottom() >= mp.sendAll:GetTop() and r:GetTop() <= mp:GetTop() and r:GetRight() <= mp.scroll:GetLeft(),
        "each row shown sits on the panel, clear of Send all and the scroll bar: " .. plain(r.name._text))
    end
  end
end
for _, row in ipairs(A.ns.tithe.outbox()) do check(names[row.name], "every row can be scrolled to: " .. row.name) end
A.closeMail()
for i = 1, 14 do A.db().tithes[A.ns.Sync.titheId("ask", "Saver " .. string.char(64 + i) .. "olstead", 2447)] = nil end
A.ns.tithe.changed()

-- The commands list behind the "i": every command, the Tithe's and /ff kos list too, in two columns that fit the
-- window (at about 5.5 pixels a letter in the game's small font, a line 15 high).
local panel = A.ns.ff.panel
FakeGame.click(A, panel.helpButton)
local cmds = panel.commands
check(shown(cmds) and cmds.columns and #cmds.columns == 2, "the commands list shows, in two columns")
local listed = plain(cmds.columns[1]._text) .. "\n" .. plain(cmds.columns[2]._text)
for _, c in ipairs(ui.COMMANDS) do check(listed:find(c[1], 1, true), "it lists " .. c[1]) end
for _, c in ipairs({ "/ff tithe done", "/ff tithe cancel", "/ff tithe goal", "/ff tithe list", "/ff tithe tips", "/ff kos list" }) do
  check(listed:find(c, 1, true), "including " .. c)
end
local left, right = cmds.columns[1], cmds.columns[2]
check(left:GetRight() <= right:GetLeft() and right:GetRight() <= cmds:GetRight(), "side by side, inside the window")
for _, col in ipairs(cmds.columns) do
  local lines = 0
  for line in (plain(col._text) .. "\n"):gmatch("(.-)\n") do lines = lines + math.max(1, math.ceil(#line * 5.5 / col._w)) end
  check(30 + lines * 15 <= cmds:GetHeight(), "each column fits the window's height: " .. lines .. " lines in " .. cmds:GetHeight())
end
FakeGame.click(A, panel.helpButton)
check(not shown(cmds), "and the i closes it")
