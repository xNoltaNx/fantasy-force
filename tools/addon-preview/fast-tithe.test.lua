-- Fast tithe at the mailbox, on pretend clients (run by kos.test.ts): Tithes to send opens beside the mail window
-- whenever there's something to send, its rows reading at a glance (who, why, the items and counts) over a big Send
-- all; and Alt-click on any item in your bags opens a small picker by it (who asked for it first, marked and picked;
-- anyone in the guild by typing a name; the count to send), whose Send mails it with a short note, counted as on its
-- way. (Who else could use it, ranked: send-anything.test.lua.)
-- Grukka is at the mailbox; Azujin asks for Runecloth, Mira for Golden Sansam; Vexa (online, never a client here)
-- makes the guild's healing potions, whose reagents Grukka carries.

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
  { name = "Mira Dawnfeather", class = "PRIEST", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Miro Stonehide", class = "DRUID", level = 52, online = false, rank = "Member", rankIndex = 3 },
  { name = "Vexa Brewmoor", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 },
}
local ITEMS = { [2447] = { name = "Peacebloom", quality = 1, sub = "Herb" },
  [13464] = { name = "Golden Sansam", quality = 1, sub = "Herb" }, [8925] = { name = "Crystal Vial", quality = 1 },
  [13463] = { name = "Dreamfoil", quality = 1, sub = "Herb" }, [13465] = { name = "Mountain Silversage", quality = 1 },
  [13446] = { name = "Major Healing Potion", quality = 1, sub = "Potion" }, [14047] = { name = "Runecloth", quality = 1, sub = "Cloth" } }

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

local function said(c, text)
  for _, m in ipairs(c.chat) do
    if tostring(m):find(text, 1, true) then return true end
  end
  return false
end
local function shown(f) return f and f:IsVisible() and true or false end
local function frames(c, sec) for _ = 1, math.floor(sec * 30 + 0.5) do FakeGame.update(c, 1 / 30) run(1 / 30) end end

local A = mk("Azujin Rimetusk", "SHAMAN", { rankIndex = 1 })
local M = mk("Mira Dawnfeather", "PRIEST")
local G = mk("Grukka Bonesaw", "WARRIOR")
for _, c in ipairs(clients) do
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(30)
for _, c in ipairs(clients) do
  c.ns.titheData.supplies = {} -- only what the checks set up
  c.db().shared.crafters["Vexa Brewmoor"] = { class = "MAGE", updated = now,
    professions = { Alchemy = { skill = 300, recipes = { { item = 13446, name = "Major Healing Potion" } } } } }
  c.ns.ff.ui.crafts = nil
  c.ns.tithe.changed()
end
local TG = G.ns.tithe

-- the asks and the goal
A.ns.tithe.ask(14047, 20, "Tailoring", "for bags")
M.ns.tithe.ask(13464, 10, "Alchemy", "")
run(10)
A.ns.tithe.goal(13446, 10, "Vexa Brewmoor")
run(10)

-- ------------------------------------------------------- Tithes to send --
-- Nothing anyone wants in the bags: the mailbox opens on its own.
G.opts.bags = { [0] = { { id = 2447, count = 20 } } }
G.openMail()
run(0.1)
check(not shown(TG.mailPanel), "nothing to send: no Tithes to send")
G.closeMail()

-- Something to send: Tithes to send opens with the mail window, beside it, as tall as it, and stays that size.
G.opts.bags = { [0] = { { id = 14047, count = 20 }, { id = 14047, count = 10 }, { id = 13464, count = 20 },
  { id = 13464, count = 10 }, { id = 8925, count = 10 }, { id = 2447, count = 20 } } }
G.openMail()
run(0.1)
local p = TG.mailPanel
check(shown(p), "Tithes to send opens with the mailbox")
do
  local ml, mb, mw, mh = FakeGame.rect(G, G.env.MailFrame)
  local l, b, w, h = FakeGame.rect(G, p)
  check(math.abs(l - (ml + mw)) <= 8 and math.abs((b + h) - (mb + mh)) <= 16, "beside the mail window, at its top: "
    .. l .. "," .. (b + h) .. " / " .. (ml + mw) .. "," .. (mb + mh))
  check(math.abs(h - mh) <= 16, "as tall as the mail window: " .. h .. " / " .. mh)
  p.hBefore = h
end
-- each guildmate's row: who, why, and the items with how many
local function rowFor(name)
  for _, r in ipairs(p.rows) do
    if r:IsShown() and r.send and r.send.row and r.send.row.name == name then return r end
  end
end
local ra, rm, rv = rowFor("Azujin Rimetusk"), rowFor("Mira Dawnfeather"), rowFor("Vexa Brewmoor")
check(ra and rm and rv, "a row for each guildmate who wants something carried")
check(tostring(ra.name:GetText()):find("Azujin Rimetusk", 1, true) and ra.why:GetText() == "asked", "Azujin: asked: "
  .. tostring(ra.why:GetText()))
check(rv.why:GetText() == "raid supplies", "Vexa: raid supplies: " .. tostring(rv.why:GetText()))
local slot = ra.slots[1]
check(slot and slot:IsShown() and slot.entry.item == 14047 and slot.Count:GetText() == "20", "Azujin's Runecloth, 20 of it: "
  .. tostring(slot and slot.Count:GetText()))
check(slot:GetWidth() >= 30, "icons big enough to read at a glance: " .. slot:GetWidth())
-- Send all: big, at its foot
local sa = p.sendAll
do
  local l, b, w, h = FakeGame.rect(G, p)
  local sl, sb, sw, sh = FakeGame.rect(G, sa)
  check(sw >= w - 40 and sh >= 28, "Send all is big: " .. sw .. "x" .. sh .. " in " .. w)
  check(sb - b <= 24, "at the foot: " .. (sb - b))
  check(tostring(sa.text:GetText()):find("Send all", 1, true) and tostring(sa.text:GetText()):find("3", 1, true),
    "saying how many mails: " .. tostring(sa.text:GetText()))
end
-- closed with its X, a tab on the mail window's side brings it back
FakeGame.click(G, p.CloseButton or p.close)
check(not shown(p), "its X closes it")
local tab = TG.reopen
check(shown(tab), "a tab beside the mail window stays, to bring it back")
FakeGame.click(G, tab)
check(shown(p) and not shown(tab), "and does")
local _, _, _, h2 = FakeGame.rect(G, p)
check(h2 == p.hBefore, "the same size: " .. h2)

-- ----------------------------------------------------- Alt-click any item --
-- At the mailbox, Alt-click an item in your bags: a small picker opens by it, in the game's dialog look.
local bagButton = function(i) return G.bagButtons[i] end
G.openBags()
local function picker() return TG.picker and TG.picker:IsShown() and TG.picker or nil end
G.mouseClick(bagButton(1), "LeftButton", false)
check(not picker(), "a plain click is the game's own")
G.altClick(G.env.MailFrame)
check(not picker(), "Alt-clicking something else opens nothing")
G.altClick(bagButton(1)) -- Runecloth, 20 of it in this slot (30 in the bags)
local pk = picker()
check(pk, "Alt-click opens the picker")
do
  local bl, bb, bw, bh = FakeGame.rect(G, bagButton(1))
  local l, b, w, h = FakeGame.rect(G, pk)
  check(l + w <= bl + 2 and l + w >= bl - 24 and b <= bb + bh and b + h >= bb, "by the item, at its left: "
    .. (l + w) .. " / " .. bl .. ", " .. b .. "-" .. (b + h) .. " / " .. bb)
end
check(pk.item == 14047 and tostring(pk.itemName:GetText()):find("Runecloth", 1, true), "about Runecloth")
-- who asked for it first, marked; picked already, and as many as they still want
local first = pk.list[1]
check(first:IsShown() and first.name == "Azujin Rimetusk" and first.why:GetText() == "asked 20", "Azujin first, marked: "
  .. tostring(first.name) .. " " .. tostring(first.why:GetText()))
check(pk.chosen == "Azujin Rimetusk" and first.lit:IsShown(), "him picked: " .. tostring(pk.chosen))
check(pk.countBox:GetText() == "20", "20, as he asked: " .. tostring(pk.countBox:GetText()))
-- names fill in as you type
pk.nameBox:Type("mi")
check(pk.list[1].name == "Mira Dawnfeather" and pk.list[2].name == "Miro Stonehide", "typing narrows the names: "
  .. tostring(pk.list[1].name) .. ", " .. tostring(pk.list[2].name))
pk.nameBox._scripts.OnEnterPressed(pk.nameBox)
check(pk.nameBox:GetText() == "Mira Dawnfeather" and pk.chosen == "Mira Dawnfeather", "Enter takes the first: "
  .. tostring(pk.nameBox:GetText()))
-- the count: the arrows, or typed
FakeGame.click(G, pk.minus)
check(pk.countBox:GetText() == "19", "the left arrow takes one off: " .. tostring(pk.countBox:GetText()))
pk.countBox:Type("50")
FakeGame.update(G, 0.1)
check(pk.countBox:GetText() == "30", "never more than the bags hold: " .. tostring(pk.countBox:GetText()))
pk.countBox:Type("5")
-- Send: mailed with a short note, counted as on its way, the picker gone
local sent0 = #G.mail.sent
FakeGame.click(G, pk.send)
run(2)
local m = G.mail.sent[#G.mail.sent]
check(#G.mail.sent == sent0 + 1 and m.to == "Mira Dawnfeather", "mailed to Mira: " .. FakeGame.serialize(m))
check(#m.items == 1 and m.items[1].id == 14047 and m.items[1].count == 5, "5 Runecloth in it: " .. FakeGame.serialize(m.items))
check(m.body:find("5 Runecloth: a gift", 1, true) and m.body:find("\n\nGrukka Bonesaw$"), "with a short note, signed: " .. m.body)
check(TG.onWay("Mira Dawnfeather", 14047) == 5, "counted as on its way")
check(not picker(), "and the picker closes")
check(said(G, "sent Mira Dawnfeather 5"), "the chat says it went")
-- again, to the one who asked, as it opens: Send at once
G.altClick(bagButton(1))
pk = picker()
check(pk and pk.chosen == "Azujin Rimetusk" and pk.countBox:GetText() == "20", "Azujin and 20 again")
FakeGame.click(G, pk.send)
run(2)
m = G.mail.sent[#G.mail.sent]
local total = 0
for _, it in ipairs(m.items) do if it.id == 14047 then total = total + it.count end end
check(m.to == "Azujin Rimetusk" and total == 20 and m.body:find("20 Runecloth: your Tailoring ask", 1, true),
  "mailed to Azujin (20 in all, from two stacks), for his ask: " .. FakeGame.serialize(m))
check(TG.onWay("Azujin Rimetusk", 14047) == 20, "on its way to him")
check(not rowFor("Azujin Rimetusk"), "so Tithes to send has nothing left for him")
-- a reagent two want: the one who asked first, then raid supplies, both marked
G.altClick(bagButton(3)) -- Golden Sansam, in the bag's third column
pk = picker()
do -- beside the bag, covering none of it, level with the item
  local _, bb, _, bh = FakeGame.rect(G, bagButton(3))
  local fl = FakeGame.rect(G, G.env.ContainerFrame1)
  local l, b, w, h = FakeGame.rect(G, pk)
  check(l + w <= fl + 2 and l + w >= fl - 24 and b <= bb and b + h >= bb + bh, "beside the bag, level with the item: "
    .. (l + w) .. " / " .. fl)
end
check(pk.list[1].name == "Mira Dawnfeather" and pk.list[1].why:GetText() == "asked 10", "Mira asked: "
  .. tostring(pk.list[1].name) .. " " .. tostring(pk.list[1].why:GetText()))
check(pk.list[2].name == "Vexa Brewmoor" and tostring(pk.list[2].why:GetText()):find("raid supplies", 1, true),
  "Vexa for raid supplies: " .. tostring(pk.list[2].name) .. " " .. tostring(pk.list[2].why:GetText()))
-- someone not in the guild: said, nothing sent
pk.nameBox:Type("Nobody Atall")
sent0 = #G.mail.sent
FakeGame.click(G, pk.send)
run(2)
check(#G.mail.sent == sent0 and tostring(pk.status:GetText()):find("guild", 1, true), "not in the guild: "
  .. tostring(pk.status:GetText()))
-- its X, and the mailbox closing, put it away
FakeGame.click(G, pk.close)
check(not picker(), "its X closes it")
-- asked for more than you carry: marked with what they still want, the count all you have
M.ns.tithe.ask(8925, 40, "Alchemy", "vials")
run(10)
G.altClick(bagButton(5)) -- Crystal Vial, 10 of them
pk = picker()
check(pk and pk.list[1].name == "Mira Dawnfeather" and pk.list[1].why:GetText() == "asked 40", "Mira, asked 40: "
  .. tostring(pk and pk.list[1].name) .. " " .. tostring(pk and pk.list[1].why:GetText()))
check(pk.countBox:GetText() == "10", "all you carry: " .. tostring(pk.countBox:GetText()))
G.altClick(bagButton(5))
check(picker(), "open again")
G.closeMail()
check(not picker(), "the mailbox closing closes it")
G.altClick(bagButton(5))
check(not picker(), "and away from the mailbox, Alt-click is the game's own")

-- ------------------------------------------------------------ reagent bag --
-- Carried-bag scanning includes the Reagent Bag (Enum.BagIndex.ReagentBag / NUM_TOTAL_EQUIPPED_BAG_SLOTS /
-- NUM_REAGENTBAG_SLOTS), while staying strictly 0..NUM_BAG_SLOTS on Classic clients without those globals so
-- Classic bank bag 5 is never misread as a carried bag.
do
  local function sameList(a, b)
    if type(a) ~= "table" or #a ~= #b then return false end
    for i = 1, #b do if a[i] ~= b[i] then return false end end
    return true
  end
  local origBagIndex = G.env.Enum and G.env.Enum.BagIndex
  local origTotal = G.env.NUM_TOTAL_EQUIPPED_BAG_SLOTS
  local origReagentSlots = G.env.NUM_REAGENTBAG_SLOTS
  local function setReagentGlobals(reagentBag, total, reagentSlots)
    G.env.Enum = G.env.Enum or {}
    G.env.Enum.BagIndex = reagentBag ~= nil and { ReagentBag = reagentBag } or nil
    G.env.NUM_TOTAL_EQUIPPED_BAG_SLOTS = total
    G.env.NUM_REAGENTBAG_SLOTS = reagentSlots
  end

  A.ns.tithe.ask(13463, 8, "Alchemy", "for flasks")
  run(10)
  G.opts.bags = { [0] = {}, [5] = { { id = 13463, count = 12 } } }

  -- Classic client without reagent bag globals: bag 5 is NOT scanned.
  setReagentGlobals(nil, nil, nil)
  check(sameList(TG.bagIds(), { 0, 1, 2, 3, 4 }),
    "Classic without reagent bag globals scans strictly 0..4: " .. FakeGame.serialize(TG.bagIds()))
  check(TG.liveBags()[13463] == nil,
    "Classic without reagent bag globals ignores bag 5 in liveBags: " .. FakeGame.serialize(TG.liveBags()))
  check(#TG.outbox() == 0, "Classic without reagent bag globals ignores bag 5 in outbox")

  -- Enum.BagIndex.ReagentBag alone includes bag 5.
  setReagentGlobals(5, nil, nil)
  check(sameList(TG.bagIds(), { 0, 1, 2, 3, 4, 5 }),
    "Enum.BagIndex.ReagentBag = 5 includes bag 5: " .. FakeGame.serialize(TG.bagIds()))
  local lb = TG.liveBags()
  check(lb[13463] and lb[13463].count == 12 and lb[13463].slots[1].bag == 5 and lb[13463].slots[1].slot == 1,
    "Reagent Bag item appears in liveBags via Enum.BagIndex.ReagentBag: " .. FakeGame.serialize(lb))

  -- NUM_TOTAL_EQUIPPED_BAG_SLOTS alone includes bag 5.
  setReagentGlobals(nil, 5, nil)
  check(sameList(TG.bagIds(), { 0, 1, 2, 3, 4, 5 }),
    "NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5 includes bag 5: " .. FakeGame.serialize(TG.bagIds()))
  check(TG.liveBags()[13463] and TG.liveBags()[13463].count == 12,
    "Reagent Bag item appears in liveBags via NUM_TOTAL_EQUIPPED_BAG_SLOTS")

  -- NUM_REAGENTBAG_SLOTS alone includes bag 5.
  setReagentGlobals(nil, nil, 1)
  check(sameList(TG.bagIds(), { 0, 1, 2, 3, 4, 5 }),
    "NUM_REAGENTBAG_SLOTS = 1 includes bag 5: " .. FakeGame.serialize(TG.bagIds()))
  check(TG.liveBags()[13463] and TG.liveBags()[13463].count == 12,
    "Reagent Bag item appears in liveBags via NUM_REAGENTBAG_SLOTS")

  -- All three globals together: deduplicated, in order, shows in outbox and mails cleanly via T.send().
  setReagentGlobals(5, 5, 1)
  check(sameList(TG.bagIds(), { 0, 1, 2, 3, 4, 5 }),
    "All reagent bag globals together deduplicate bag 5: " .. FakeGame.serialize(TG.bagIds()))
  local box = TG.outbox()
  check(#box == 1 and box[1].name == "Azujin Rimetusk" and #box[1].items == 1
    and box[1].items[1].item == 13463 and box[1].items[1].n == 8,
    "Reagent Bag item shows up in outbox: " .. FakeGame.serialize(box))
  G.openMail()
  run(0.1)
  check(shown(TG.mailPanel), "Tithes to send opens for Reagent Bag items")
  local sent0 = #G.mail.sent
  local sendOk, sendWhy
  TG.send("Azujin Rimetusk", TG.sendable(box[1]), function(ok, why) sendOk, sendWhy = ok, why end)
  run(2)
  check(sendOk == true, "T.send mails item from Reagent Bag: " .. tostring(sendWhy))
  local m = G.mail.sent[#G.mail.sent]
  check(#G.mail.sent == sent0 + 1 and m.to == "Azujin Rimetusk"
    and #m.items == 1 and m.items[1].id == 13463 and m.items[1].count == 8,
    "mailed 8 Dreamfoil from Reagent Bag: " .. FakeGame.serialize(m))
  check(TG.liveBags()[13463] and TG.liveBags()[13463].count == 4 and G.opts.bags[5][1].count == 4,
    "4 Dreamfoil remain in Reagent Bag after split send: " .. FakeGame.serialize(TG.liveBags()))
  G.closeMail()

  -- Restore globals
  G.env.Enum.BagIndex = origBagIndex
  G.env.NUM_TOTAL_EQUIPPED_BAG_SLOTS = origTotal
  G.env.NUM_REAGENTBAG_SLOTS = origReagentSlots
end

-- ------------------------------------------------------------ no taint --
local t = FakeGame.tainted(G)
check(#t == 0, "nothing tainting: " .. table.concat(t, ", "))
check(#(G.blocked or {}) == 0, "nothing blocked: " .. table.concat(G.blocked or {}, ", "))
