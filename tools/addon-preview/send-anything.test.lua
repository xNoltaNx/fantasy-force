-- Send anything at the mailbox, on pretend clients (run by kos.test.ts): what you carry that nobody asked for, offered
-- to who likely needs it. Who comes first, each with a few words of why: who asked, then the guild's crafters whose
-- profession uses it, then for gear whoever's class wears it at their level, online before offline; never you or your
-- own characters. What can't go in the mail (soulbound, quest items) is never offered. One picker, from Tithes to send
-- and from Alt-click.
-- Grukka is at the mailbox (his alt, Grukka Brewhand, is an alchemist). Vexa (online) and Tamsin (offline) are
-- alchemists; Mira asks for Peacebloom; Pip (Mage 28, online) and Orla (Priest 28, offline) could wear a cloth robe
-- for level 28, Wren (Warlock 26) soon; Sela (Priest 29) hasn't been seen for three months.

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
  { name = "Azujin Rimetusk", class = "SHAMAN", level = 60, online = true, rank = "Officer", rankIndex = 1 },
  { name = "Grukka Bonesaw", class = "WARRIOR", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Grukka Brewhand", class = "PRIEST", level = 30, online = false, lastOnline = 1, rank = "Member", rankIndex = 3 },
  { name = "Mira Dawnfeather", class = "PRIEST", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Vexa Brewmoor", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Tamsin Duskhorn", class = "DRUID", level = 44, online = false, lastOnline = 2, rank = "Member", rankIndex = 3 },
  { name = "Pip Frostcoil", class = "MAGE", level = 28, online = true, rank = "Member", rankIndex = 3 },
  { name = "Orla Brightvale", class = "PRIEST", level = 28, online = false, lastOnline = 3, rank = "Member", rankIndex = 3 },
  { name = "Wren Ashveil", class = "WARLOCK", level = 26, online = true, rank = "Member", rankIndex = 3 },
  { name = "Sela Oldmoon", class = "PRIEST", level = 29, online = false, lastOnline = 90, rank = "Member", rankIndex = 3 },
  { name = "Brakka Longsight", class = "WARRIOR", level = 28, online = true, rank = "Member", rankIndex = 3 },
  { name = "Old Morrow", class = "MAGE", level = 60, online = false, lastOnline = 5, rank = "Member", rankIndex = 3 },
}
local ITEMS = {
  [2447] = { name = "Peacebloom", quality = 1, sub = "Herb", classID = 7 },
  [765] = { name = "Silverleaf", quality = 1, sub = "Herb", classID = 7 },
  [3371] = { name = "Empty Vial", quality = 1, classID = 7 },
  [5997] = { name = "Elixir of Minor Defense", quality = 1, sub = "Potion", classID = 0 },
  -- a cloth robe for level 28: mages, priests and warlocks wear cloth
  [7110] = { name = "Silver-thread Robe", quality = 2, type = "Armor", sub = "Cloth", classID = 4, subclassID = 1,
    equip = "INVTYPE_ROBE", level = 28, ilvl = 33 },
  [6948] = { name = "Hearthstone", quality = 1, bound = true, classID = 15 },
  [5880] = { name = "Torn Note", quality = 1, quest = true, classID = 12 },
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

local A = mk("Azujin Rimetusk", "SHAMAN", { rankIndex = 1 })
local M = mk("Mira Dawnfeather", "PRIEST")
local G = mk("Grukka Bonesaw", "WARRIOR")
for _, c in ipairs(clients) do
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(30)
local ALCHEMY = { Alchemy = { skill = 150, recipes = { { item = 5997, name = "Elixir of Minor Defense" } } } }
for _, c in ipairs(clients) do
  c.ns.titheData.supplies = {} -- only what the checks set up
  c.db().shared.crafters["Vexa Brewmoor"] = { class = "MAGE", updated = now, professions = ALCHEMY }
  c.db().shared.crafters["Tamsin Duskhorn"] = { class = "DRUID", updated = now, professions = ALCHEMY }
  c.ns.ff.ui.crafts = nil
  c.ns.tithe.changed()
end
-- Grukka's own alt, an alchemist too: never offered
G.db().characters["Grukka Brewhand"] = { class = "PRIEST", level = 30, professions = { { name = "Alchemy", skill = 120 } },
  recipes = { Alchemy = { { item = 5997, name = "Elixir of Minor Defense" } } } }
G.ns.ff.ui.crafts = nil
G.ns.tithe.changed()
local TG = G.ns.tithe

M.ns.tithe.ask(2447, 10, "Alchemy", "")
run(10)

local function names(list)
  local out = {}
  for i, w in ipairs(list) do out[i] = w.name .. " (" .. tostring(w.why) .. ")" end
  return table.concat(out, ", ")
end
local function find(list, name)
  for i, w in ipairs(list) do if w.name == name then return w, i end end
end

-- ------------------------------------------------------------- the ranking --
-- Peacebloom, a trade good: Mira asked, so she's first; then the guild's alchemists, online first; never Grukka or
-- his alt.
G.opts.bags = { [0] = { { id = 2447, count = 40 } } }
G.fire("BAG_UPDATE_DELAYED")
run(15)
local ranked = TG.rankFor(2447)
check(ranked[1] and ranked[1].name == "Mira Dawnfeather" and ranked[1].why == "asked 10", "who asked comes first: " .. names(ranked))
local vexa, vi = find(ranked, "Vexa Brewmoor")
local tamsin, ti = find(ranked, "Tamsin Duskhorn")
check(vexa and vexa.why == "Alchemist, uses it", "an alchemist, saying why: " .. names(ranked))
check(tamsin and vi < ti, "the alchemist online before the one offline: " .. names(ranked))
check(not find(ranked, "Grukka Bonesaw") and not find(ranked, "Grukka Brewhand"), "never you or your own alts: " .. names(ranked))

-- A cloth robe for level 28: whoever wears cloth at about that level, who can wear it now before who soon can, online
-- first; not a warrior, nobody who's outgrown it, nobody gone for months.
ranked = TG.rankFor(7110)
check(#ranked == 3, "three could wear it: " .. names(ranked))
check(ranked[1].name == "Pip Frostcoil" and ranked[1].why == "Mage 28, can wear it", "Pip first, online: " .. names(ranked))
check(ranked[2].name == "Orla Brightvale" and ranked[2].why == "Priest 28, can wear it", "Orla, offline: " .. names(ranked))
check(ranked[3].name == "Wren Ashveil" and ranked[3].why == "Warlock 26, wears it at 28", "Wren, soon: " .. names(ranked))

-- ------------------------------------------- Tithes to send: what else --
-- Beside the rows of who asked, what else you carry that someone could use, each item once. Never what can't go in
-- the mail: the Hearthstone (soulbound), a quest item, a robe that's bound.
local function shown(f) return f and f:IsVisible() and true or false end
G.opts.bags = { [0] = { { id = 2447, count = 40 }, { id = 7110, count = 1 }, { id = 765, count = 20 }, { id = 3371, count = 10 },
  { id = 6948, count = 1 }, { id = 5880, count = 1 }, { id = 7110, count = 1, bound = true } } }
G.fire("BAG_UPDATE_DELAYED")
run(15)
G.openMail()
run(0.1)
local p = TG.mailPanel
check(shown(p), "Tithes to send opens")
local more = p.more
check(shown(more) and more.head:GetText() == "Guildmates could use", "a part for what else you carry: "
  .. tostring(more and more.head:GetText()))
local offered = {}
for _, b in ipairs(more.slots) do if b:IsShown() then offered[b.entry.item] = b.entry.n end end
check(offered[7110] == 1 and offered[765] == 20 and offered[3371] == 10, "the robe, the Silverleaf and the vials: "
  .. FakeGame.serialize(offered))
check(not offered[6948] and not offered[5880], "never the soulbound Hearthstone or a quest item: " .. FakeGame.serialize(offered))
check(not offered[2447], "Peacebloom is in Mira's row, not here: " .. FakeGame.serialize(offered))
do -- always in view, no scrolling: a strip of its own above Send all, under the rows
  local _, mb, _, mh = FakeGame.rect(G, more)
  local _, sb, _, sh = FakeGame.rect(G, p.sendAll)
  check(mb >= sb + sh, "above Send all: " .. mb .. " / " .. (sb + sh))
  for _, r in ipairs(p.rows) do
    if shown(r) then check(r:GetBottom() >= mb + mh, "the rows end above it: " .. r:GetBottom() .. " / " .. (mb + mh)) end
  end
end
G.closeMail()
-- with nothing asked for, it still opens for what someone could use
G.opts.bags = { [0] = { { id = 7110, count = 1 }, { id = 6948, count = 1 } } }
G.fire("BAG_UPDATE_DELAYED")
run(15)
G.openMail()
run(0.1)
check(shown(TG.mailPanel) and shown(TG.mailPanel.more), "Tithes to send opens for the robe alone")
G.closeMail()

-- ------------------------------------------------ the picker, from Tithes to send --
-- Click the robe (under Guildmates could use, low in the panel): the picker opens beside Tithes to send with its top
-- level with the panel's top, the names ranked with why; nobody picked yet. Pick Pip, Send: the robe goes to him with
-- a note saying what for.
G.opts.bags = { [0] = { { id = 7110, count = 1 }, { id = 765, count = 20 }, { id = 2447, count = 40 }, { id = 5997, count = 5 },
  { id = 6948, count = 1 } } }
G.fire("BAG_UPDATE_DELAYED")
run(15)
G.openMail()
run(0.1)
p = TG.mailPanel
local function slotFor(item)
  for _, b in ipairs(p.more.slots) do if b:IsShown() and b.entry.item == item then return b end end
end
local function picker() return TG.picker and TG.picker:IsShown() and TG.picker or nil end
local function rows(pk)
  local out = {}
  for _, r in ipairs(pk.list) do if r:IsShown() then out[#out + 1] = r end end
  return out
end
local function listed(pk)
  local out = {}
  for i, r in ipairs(rows(pk)) do out[i] = tostring(r.name) .. " (" .. tostring(r.why:GetText()) .. ")" end
  return table.concat(out, ", ")
end
local robeSlot = slotFor(7110)
FakeGame.click(G, robeSlot)
local pk = picker()
check(pk and pk.item == 7110, "clicking the robe opens the picker for it")
do
  local pl, pb, pw, ph = FakeGame.rect(G, p)
  local l, b, _, h = FakeGame.rect(G, pk)
  local _, sb, _, sh = FakeGame.rect(G, robeSlot)
  local _, _, _, screenH = FakeGame.rect(G, G.env.UIParent)
  check(sb + sh < pb + ph - 200, "Guildmates could use sits low in Tithes to send: " .. (sb + sh) .. " / " .. (pb + ph))
  check(math.abs(l - (pl + pw + 6)) <= 1, "6 px past Tithes to send's right: " .. l .. " / " .. (pl + pw + 6))
  check(math.abs((b + h) - (pb + ph)) <= 1, "top level with Tithes to send: " .. (b + h) .. " / " .. (pb + ph))
  check(b >= 0 and b + h <= screenH, "all on the screen: " .. b .. "-" .. (b + h) .. " of " .. screenH)
end
local r1 = rows(pk)[1]
check(r1 and r1.name == "Pip Frostcoil" and r1.why:GetText() == "Mage 28, can wear it", "Pip first, saying why: " .. listed(pk))
check(#rows(pk) == 3 and rows(pk)[3].why:GetText() == "Warlock 26, wears it at 28", "then Orla and Wren: " .. listed(pk))
check(not pk.chosen and not pk.send:IsEnabled(), "nobody picked yet, so Send waits")
FakeGame.click(G, r1)
check(pk.chosen == "Pip Frostcoil" and r1.lit:IsShown() and pk.send:IsEnabled(), "Pip picked, his row lit")
local sent0 = #G.mail.sent
FakeGame.click(G, pk.send)
run(2)
local m = G.mail.sent[#G.mail.sent]
check(#G.mail.sent == sent0 + 1 and m.to == "Pip Frostcoil" and m.items[1].id == 7110, "the robe went to Pip: "
  .. FakeGame.serialize(m))
check(m.body:find("1 Silver-thread Robe: for you to wear", 1, true), "saying what for: " .. m.body)
check(not picker(), "and the picker closes")

-- -------------------------------------------------------- the picker, from Alt-click --
-- The same picker: Silverleaf, by the bag: the alchemists, Vexa (online) first. (The robe's slot, the bag's first,
-- is empty now; the rest stay where they were.)
G.openBags()
G.altClick(G.bagButtons[2]) -- Silverleaf
local pk2 = picker()
check(pk2 == pk and pk2.item == 765, "Alt-click opens the same picker, for Silverleaf")
check(rows(pk2)[1].name == "Vexa Brewmoor" and rows(pk2)[1].why:GetText() == "Alchemist, uses it"
  and rows(pk2)[2].name == "Tamsin Duskhorn", "the alchemists, online first: " .. listed(pk2))
-- Peacebloom: Mira asked, so she's first and picked, with as many as she asked for
G.altClick(G.bagButtons[3])
check(pk.item == 2447 and rows(pk)[1].name == "Mira Dawnfeather" and rows(pk)[1].why:GetText() == "asked 10", "Mira asked: "
  .. listed(pk))
check(pk.chosen == "Mira Dawnfeather" and rows(pk)[1].lit:IsShown() and pk.countBox:GetText() == "10", "her, 10, ready to send")
-- typing a name is still there: someone nobody ranked
pk.nameBox:Type("bra")
check(rows(pk)[1].name == "Brakka Longsight", "typing finds anyone in the guild: " .. listed(pk))
pk.nameBox._scripts.OnEnterPressed(pk.nameBox)
check(pk.chosen == "Brakka Longsight", "Enter takes him: " .. tostring(pk.chosen))
-- nobody plausible: said plainly, and the name box ready to type in
G.altClick(G.bagButtons[4]) -- Elixir of Minor Defense: no ask, nobody's recipes use it, not gear
check(pk.item == 5997 and #rows(pk) == 0 and shown(pk.none) and tostring(pk.none:GetText()):find("Nobody", 1, true),
  "nobody plausible, said so: " .. tostring(pk.none:GetText()))
check(pk.nameBox:HasFocus(), "and the name box has the keyboard")
-- the soulbound Hearthstone: no picker, the chat says why
FakeGame.click(G, pk.close)
G.altClick(G.bagButtons[5])
check(not picker(), "nothing opens for the Hearthstone")
local said = false
for _, line in ipairs(G.chat) do if tostring(line):find("Hearthstone can't go in the mail", 1, true) then said = true end end
check(said, "the chat says it can't go in the mail")

-- ------------------------------------------------------------- more, a tap away --
-- Eight alchemists use Silverleaf: five show, and More shows the rest.
for i = 1, 6 do
  local name = "Brewer " .. string.char(64 + i) .. "ndrel"
  ROSTER[#ROSTER + 1] = { name = name, class = "PRIEST", level = 50, online = false, lastOnline = 1, rank = "Member", rankIndex = 3 }
  G.db().shared.crafters[name] = { class = "PRIEST", updated = now, professions = ALCHEMY }
end
G.fire("GUILD_ROSTER_UPDATE")
run(30)
G.ns.ff.ui.crafts = nil
G.ns.ff.ui.online = nil
TG.changed()
G.altClick(G.bagButtons[2])
pk = picker()
check(#rows(pk) == 5 and shown(pk.moreButton) and tostring(pk.moreButton.text:GetText()):find("3 more", 1, true),
  "five names, and 3 more a tap away: " .. listed(pk) .. " / " .. tostring(pk.moreButton.text:GetText()))
local firstFive = listed(pk)
FakeGame.click(G, pk.moreButton)
check(#rows(pk) == 3 and listed(pk) ~= firstFive, "More shows the other three: " .. listed(pk))
G.closeMail()
check(not picker(), "the mailbox closing closes it")

-- -------------------------------------------- many to offer, and many asks --
-- With five guildmates asking, Guildmates could use is still there at once; nine robes in one line of seven: the
-- arrows page to the rest.
local ROBES = {}
for i = 1, 9 do
  local id = 90000 + i
  ITEMS[id] = { name = "Robe " .. i, quality = 2, type = "Armor", sub = "Cloth", classID = 4, subclassID = 1,
    equip = "INVTYPE_ROBE", level = 28, ilvl = 33 }
  ROBES[#ROBES + 1] = { id = id, count = 1 }
end
for i = 1, 5 do
  local name = "Saver " .. string.char(64 + i) .. "olstead"
  G.db().tithes[G.ns.Sync.titheId("ask", name, 3371)] = { kind = "ask", by = name, item = 3371, qty = 1, have = 0,
    state = "open", created = now, updated = now }
end
ROBES[#ROBES + 1] = { id = 3371, count = 10 }
G.opts.bags = { [0] = ROBES }
G.fire("BAG_UPDATE_DELAYED")
run(15)
TG.changed()
G.openMail()
run(0.1)
p = TG.mailPanel
local function onShow()
  local out = {}
  for _, b in ipairs(p.more.slots) do if b:IsShown() then out[#out + 1] = b.entry.item end end
  return out
end
check(#TG.outbox() == 5 and shown(p.more) and #onShow() == 7, "five rows, and seven of the nine robes in view: "
  .. #TG.outbox() .. " rows, " .. #onShow() .. " robes")
check(shown(p.more.next) and not p.more.prev:IsEnabled(), "an arrow to the rest")
local firstPage = table.concat(onShow(), ",")
FakeGame.click(G, p.more.next)
check(#onShow() == 2 and table.concat(onShow(), ",") ~= firstPage and p.more.prev:IsEnabled(), "the other two: "
  .. table.concat(onShow(), ","))
-- a robe low in the bag: the picker still all on the screen
G.openBags()
G.altClick(G.bagButtons[9])
pk = picker()
do
  local l, b, w, h = FakeGame.rect(G, pk)
  local _, _, sw, sh = FakeGame.rect(G, G.env.UIParent)
  check(pk.item == 90009 and b >= 0 and b + h <= sh, "on the screen: " .. b .. "-" .. (b + h) .. " of " .. sh)
end
FakeGame.click(G, pk.close)
G.closeMail()
for i = 1, 5 do G.db().tithes[G.ns.Sync.titheId("ask", "Saver " .. string.char(64 + i) .. "olstead", 3371)] = nil end
TG.changed()

-- ------------------------------------------------------------------ the look --
-- No marble behind either: Tithes to send and the picker wear one look, the window's card (Ink's warm brown with its
-- bronze edge), solid so it replaces what's under it, from one shared part.
G.openMail()
run(0.1)
p = TG.mailPanel
G.altClick(G.bagButtons[2])
pk = picker()
check(shown(p) and pk, "both open")
check(not shown(p.Inset), "Tithes to send: the game's marble inset is gone")
check(type(pk._backdrop) == "table" and pk._backdrop.bgFile == nil and pk._backdrop.edgeFile, "the picker: the dialog's edge, "
  .. "not its marble: " .. FakeGame.serialize(pk._backdrop))
local card = G.ns.ff.ui.LOOK.detail
local function wears(f, what)
  check(f.card and shown(f.card.fill), what .. " wears the card")
  local g = f.card.fill._gradient
  check(g and math.abs(g[6] - card.fill[1]) < 0.01 and math.abs(g[7] - card.fill[2]) < 0.01 and g[5] == 1 and g[9] == 1,
    what .. ": the card's warm brown, solid: " .. FakeGame.serialize(g))
  check(f.card.edges and #f.card.edges == 4 and shown(f.card.edges[1]), what .. ": with its edge")
  return g
end
local g1, g2 = wears(p, "Tithes to send"), wears(pk, "the picker")
check(FakeGame.serialize(g1) == FakeGame.serialize(g2), "the same look on both")
do -- the card fills Tithes to send under its header, to its sides
  local pl, pb, pw, ph = FakeGame.rect(G, p)
  local l, b, w, h = FakeGame.rect(G, p.card.fill)
  check(l <= pl + 8 and l + w >= pl + pw - 10 and b <= pb + 8 and b + h >= pb + ph - 66, "under the header, side to side: "
    .. table.concat({ l, b, w, h }, ",") .. " in " .. table.concat({ pl, pb, pw, ph }, ","))
end
FakeGame.click(G, pk.close)
G.closeMail()

-- ------------------------------------------------------------ no taint --
local t = FakeGame.tainted(G)
check(#t == 0, "nothing tainting: " .. table.concat(t, ", "))
