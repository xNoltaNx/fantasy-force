-- The Tithe and the bank alt, on pretend clients (run by kos.test.ts): raid supply reagents go to the bank alt, asks
-- of the guild bank by mail, Set bank alt for officers with a confirm, and /ff reset asking first.
-- Azujin is an officer, Grukka a member, Mira the bank alt; Vexa (online, never a client here) knows the potion.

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
  { name = "Mira Dawnfeather", class = "PRIEST", level = 20, online = true, rank = "Bank", rankIndex = 4 },
  { name = "Vexa Brewmoor", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 },
}

local ITEMS = { [2447] = { name = "Peacebloom", quality = 1, sub = "Herb" },
  [13464] = { name = "Golden Sansam", quality = 1, sub = "Herb" }, [3713] = { name = "Soothing Spices", quality = 1 },
  [8925] = { name = "Crystal Vial", quality = 1 }, [13446] = { name = "Major Healing Potion", quality = 1, sub = "Potion" },
  [14047] = { name = "Runecloth", quality = 1, sub = "Cloth" } }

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

local function shown(f) return f and f._shown and true or false end

local A = mk("Azujin Rimetusk", "SHAMAN", { rankIndex = 1 })
local B = mk("Grukka Bonesaw", "WARRIOR")
local M = mk("Mira Dawnfeather", "PRIEST", { rankIndex = 4 })
for _, c in ipairs(clients) do
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(30)
local S = A.ns.Sync
local TA, TB, TM = A.ns.tithe, B.ns.tithe, M.ns.tithe
-- only what each check sets up: no built-in raid supplies
for _, c in ipairs(clients) do c.ns.titheData.supplies = {} end

-- Mira's bags and bank as the guild bank, as every client has it once it's shared (her own client records it itself)
local function bankHolds(items)
  for _, c in ipairs({ A, B }) do
    c.db().bank = { source = "alt", by = "Mira Dawnfeather", updated = now, tabs = { { name = "Bags", items = items } } }
    c.ns.tithe.changed()
  end
end

-- Vexa, online, knows Major Healing Potion (shared with everyone)
for _, c in ipairs(clients) do
  c.db().shared.crafters["Vexa Brewmoor"] = { class = "MAGE", updated = now,
    professions = { Alchemy = { skill = 300, recipes = { { item = 13446, name = "Major Healing Potion" } } } } }
  c.ns.ff.ui.crafts = nil
  c.ns.tithe.changed()
end

-- ------------------------------------------------- raid supply reagents --
-- A goal with no maker named sends its reagents to the bank alt, whoever is online; the best crafter is only a
-- suggestion in its detail.
bankHolds({ { id = 13464, count = 4 } })
A.slash("tithe goal 13446 10")
local goalId = S.titheId("goal", nil, 13446)
run(10)
check(TB.get(goalId) and TB.get(goalId).state == "open", "the goal reaches Grukka")
local farm = TB.plan().farm[13464]
check(farm and farm.to[1].name == "Mira Dawnfeather", "the Farm list sends Golden Sansam to the bank alt: "
  .. tostring(farm and farm.to[1].name))
B.opts.bags = { [0] = { { id = 13464, count = 15 } } }
local box = TB.outbox()
check(#box == 1 and box[1].name == "Mira Dawnfeather" and box[1].items[1].item == 13464 and box[1].items[1].n == 6,
  "Tithes to send mails the bank alt the Golden Sansam the bank still lacks: " .. FakeGame.serialize(box))

-- The detail's lines, as text, and the line whose text has `find` (nil: none).
local function detail(T, item)
  local top = T.describe(T.view, { item = item })
  local out = {}
  for _, l in ipairs(top and top.lines or {}) do out[#out + 1] = tostring(l.text) end
  return table.concat(out, "\n"), top
end
local function lineWith(top, find)
  for _, l in ipairs(top and top.lines or {}) do
    if tostring(l.text):find(find, 1, true) then return l end
  end
  return nil
end
local text = detail(TB, 13446)
check(text:find("Vexa Brewmoor", 1, true) and text:lower():find("suggest", 1, true), "the goal's detail suggests Vexa: " .. text)
check(text:find("Mira Dawnfeather", 1, true), "and says the reagents go to the bank alt: " .. text)
local _, top = detail(TB, 13464)
local reagent = lineWith(top, "Mira Dawnfeather")
check(reagent and reagent.button, "the reagent's detail sends it to the bank alt: " .. (detail(TB, 13464)))
-- an officer's named maker still gets them
A.ns.tithe.goal(13446, 10, "Vexa Brewmoor")
run(10)
box = TB.outbox()
check(#box == 1 and box[1].name == "Vexa Brewmoor", "a goal with a maker named mails them its reagents: " .. FakeGame.serialize(box))
A.ns.tithe.goal(13446, 10)
run(10)
-- no bank alt: an unnamed goal's reagents go nowhere, and its detail says why
for _, c in ipairs({ A, B }) do
  c.db().bank = nil
  c.ns.tithe.changed()
end
box = TB.outbox()
check(#box == 0, "with no bank alt, nothing is offered for it: " .. FakeGame.serialize(box))
text = detail(TB, 13446)
check(text:find("No bank alt is set", 1, true), "and the goal's detail says why: " .. text)
check(TB.plan().farm[13464].to[1].name == "the guild bank", "the Farm list still lists it, for the guild bank")
-- a supply nothing makes (it's farmed itself, for the bank) says so too
A.ns.tithe.goal(14047, 20)
run(10)
text = detail(TB, 14047)
check(text:find("No bank alt is set to mail it to.", 1, true), "a farmed supply's detail says why too: " .. text)
A.ns.tithe.close(S.titheId("goal", nil, 14047), "done")
run(10)
bankHolds({ { id = 13464, count = 4 } })

-- On its way to the bank alt: counted once across the goals that share a reagent (both potions take a Crystal Vial
-- each, 20 for the two), and no longer once the bank shows it arrived.
A.ns.tithe.goal(13444, 10)
run(10)
local function vials(rows)
  local n, entries = 0, 0
  for _, r in ipairs(rows) do
    for _, e in ipairs(r.name == "Mira Dawnfeather" and r.items or {}) do
      if e.item == 8925 then n, entries = n + e.n, entries + 1 end
    end
  end
  return n, entries
end
B.opts.bags = { [0] = { { id = 8925, count = 30 } } }
local n, entries = vials(TB.outbox())
check(n == 20 and entries == 1, "both potions' vials go to the bank alt, in one entry: " .. n .. " in " .. entries)
B.opts.bags = { [0] = { { id = 8925, count = 10 } } }
B.openMail()
run(1)
FakeGame.click(B, TB.mailPanel.rows[1].send)
run(2)
check(B.mail.sent[1] and B.mail.sent[1].to == "Mira Dawnfeather", "Grukka mails the bank alt 10 vials")
check(TB.onWay("Mira Dawnfeather", 8925) == 10, "they count as on their way")
B.opts.bags = { [0] = { { id = 8925, count = 10 } } }
check(vials(TB.outbox()) == 10, "10 more are offered for the other potion: " .. vials(TB.outbox()))
bankHolds({ { id = 13464, count = 4 }, { id = 8925, count = 10 } })
check(TB.onWay("Mira Dawnfeather", 8925) == 0, "once the bank shows them, they're no longer on their way")
check(vials(TB.outbox()) == 10, "and still 10 more are offered, not counted twice: " .. vials(TB.outbox()))
B.closeMail()
B.opts.bags = nil

-- ----------------------------------------------------- asks of the bank --
-- An ask of the guild bank travels in a plain ask's fields ("@bank" where a goal names its maker), so an addon from
-- before bank asks sees a normal ask and passes it on as it is.
do
  local t = { kind = "ask", by = "Grukka Bonesaw", item = 14047, qty = 5, have = 2, state = "open", created = now,
    bank = true, updated = now }
  local id = S.titheId("ask", t.by, t.item)
  local body = S.encodeTithe(id, t)
  local f = {}
  for part in (body .. "~"):gmatch("([^~]*)~") do f[#f + 1] = part end
  check(#f == 10 and f[1] == "a", "an ask of the bank is still ten fields: " .. body)
  local d = S.decodeTithe(id, t.updated, body)
  check(d and d.bank == true and d.to == nil and d.qty == 5 and d.have == 2, "it comes back an ask of the bank: "
    .. FakeGame.serialize(d))
  local older = { kind = "ask", by = t.by, to = S.unesc(f[3]), item = 14047, qty = 5, have = 2, state = "open",
    created = now, updated = now }
  check(S.decodeTithe(id, now, S.encodeTithe(id, older)).bank == true, "passed on by an older addon, it still is one")
  older.to = nil
  check(S.decodeTithe(id, now, S.encodeTithe(id, older)).bank == nil, "a plain ask isn't")
end

-- Mira is the bank alt on her own client: her bags are the guild bank (Runecloth and Peacebloom among them)
M.db().bankAlts = { ["Mira Dawnfeather"] = true }
M.opts.bags = { [0] = { { id = 14047, count = 20 }, { id = 2447, count = 40 } } }
M.fire("BAG_UPDATE_DELAYED")
run(15)
check(TM.bankAlt() == "Mira Dawnfeather", "Mira's client knows she's the bank alt")
bankHolds({ { id = 14047, count = 20 }, { id = 2447, count = 40 } })
-- Grukka keeps a personal ask for Peacebloom, as before
B.slash("tithe ask 2447 40")
run(10)

-- Grukka, on the Bank tab, asks for 3 Runecloth: a form for how many (1 to start), then Ask
B.slash("bank")
local bv = B.ns.ff.panel.views.Bank
bv.pick = 14047
B.ns.ff.ui.render(bv)
local function detailButton(w, label)
  for _, l in ipairs(w.detail.lines) do
    if l.button and l.button._shown and l.button.spec and l.button.spec.label == label then return l.button end
  end
  return nil
end
local ask = detailButton(bv, "Ask")
check(ask and ask.spec.enabled ~= false, "the Bank tab's Runecloth has Ask")
B.said = nil
FakeGame.click(B, ask)
local form = bv.askForm
check(shown(form) and form.count:GetText() == "1", "Ask opens a form for how many, 1 to start")
check(not B.said, "and whispers nobody")
check(form.note._text == "", "with no ask of his on it, no note")
form.count:SetText("3")
FakeGame.click(B, form.ok)
local runeId = S.titheId("ask", "Grukka Bonesaw", 14047)
local rec = B.db().tithes[runeId]
check(not shown(form) and rec and rec.bank == true and rec.state == "open" and rec.qty - rec.have == 3,
  "Ask asks the guild bank for 3: " .. FakeGame.serialize(rec))
run(10)
check(M.db().tithes[runeId] and M.db().tithes[runeId].bank == true, "the ask reaches the bank alt")
-- on Peacebloom, which he asks the guild to save, the form says asking the bank replaces that
B.ns.tithe.openBankAsk(bv, 2447)
check(shown(form) and form.note._text:find("replaces", 1, true), "asking the bank for an item you ask the guild to save says it replaces that")
FakeGame.click(B, form.cancel)
check(not B.db().tithes[S.titheId("ask", "Grukka Bonesaw", 2447)].bank, "Cancel leaves the ask as it was")
-- at the bank alt's mailbox: Grukka's 3 Runecloth, ready to send; his own ask for Peacebloom isn't the guild's to fill
local mbox = TM.outbox()
check(#mbox == 1 and mbox[1].name == "Grukka Bonesaw" and #mbox[1].items == 1 and mbox[1].items[1].item == 14047
  and mbox[1].items[1].n == 3, "the bank alt's Tithes to send has a row for Grukka, 3 Runecloth: " .. FakeGame.serialize(mbox))
M.openMail()
run(1)
FakeGame.click(M, TM.mailPanel.rows[1].send)
run(2)
check(M.mail.sent[1] and M.mail.sent[1].to == "Grukka Bonesaw" and M.mail.sent[1].items[1].count == 3
  and M.mail.sent[1].body:find("guild bank", 1, true), "one click mails it, saying why: " .. FakeGame.serialize(M.mail.sent[1]))
check(#TM.outbox() == 0, "and it isn't offered again")
M.closeMail()
-- everyone else: not theirs to fill, not on their lists
A.opts.bags = { [0] = { { id = 14047, count = 10 } } }
local abox = TA.outbox()
check(#abox == 0, "Azujin's Tithes to send doesn't offer it: " .. FakeGame.serialize(abox))
check(TA.plan().asks[14047] == nil and TA.plan().farm[14047] == nil, "nor his Saving for or Farm list")
A.opts.bags = nil
local function newChat(c, from)
  local out = {}
  for i = from + 1, #c.chat do out[#out + 1] = tostring(c.chat[i]) end
  return table.concat(out, "\n")
end
local seen = #A.chat
A.slash("tithe list")
check(not newChat(A, seen):find("Runecloth", 1, true), "nor /ff tithe list: " .. newChat(A, seen))
seen = #B.chat
B.slash("tithe list")
check(newChat(B, seen):find("Runecloth", 1, true) and newChat(B, seen):find("guild bank", 1, true),
  "Grukka's /ff tithe list has it, from the guild bank: " .. newChat(B, seen))
-- Grukka's Tithe tab: his ask, of the guild bank
local _, mine = detail(TB, 14047)
check(lineWith(mine, "guild bank") and TB.plan().asks[14047], "Grukka's Tithe tab shows his ask of the guild bank: "
  .. (detail(TB, 14047)))
-- it closes when the Runecloth reaches him
B.opts.bags = { [0] = { { id = 14047, count = 3 } } }
B.fire("BAG_UPDATE_DELAYED")
run(75)
check(B.db().tithes[runeId].state == "done", "the ask closes when he has them: " .. FakeGame.serialize(B.db().tithes[runeId]))
run(10)
check(not M.ns.Sync.titheOpen(M.db().tithes[runeId], now), "for the bank alt too")
B.opts.bags = nil

-- ---------------------------------------------------------- set bank alt --
-- Only officers see Set bank alt, and it asks first; the bank alt sees it too, to stop sharing.
local function bankTab(c)
  c.slash("bank")
  local w = c.ns.ff.panel.views.Bank
  c.ns.ff.ui.render(w)
  return w
end
local function confirmShown(c) return shown(c.ns.ff.ui.confirmPopup) end
bv = bankTab(B)
check(bv.altButton and not shown(bv.altButton), "a member's Bank tab has no Set bank alt")
local savedBank, savedShared = B.db().bank, B.db().shared.bank
B.db().bank, B.db().shared.bank = nil, nil
check(bv.build(bv).empty:find("Ask an officer to set the bank alt.", 1, true), "an empty Bank tab tells a member to ask an officer")
B.db().bank, B.db().shared.bank = savedBank, savedShared
B.slash("bankalt")
check(not (B.db().bankAlts and B.db().bankAlts["Grukka Bonesaw"]) and said(B, "officer"),
  "/ff bankalt won't make a member the bank alt")
B.slash("bank")

-- the bank alt (no officer) still has it, and stops sharing at once
local mv = bankTab(M)
check(shown(mv.altButton), "the bank alt sees it")
FakeGame.click(M, mv.altButton)
check(not M.db().bankAlts["Mira Dawnfeather"] and not confirmShown(M), "and stops sharing at once")
M.ns.ff.ui.render(mv)
check(not shown(mv.altButton), "then, no officer, it's gone")
-- an officer's account: a low-rank alt of an officer's can be set (the officer is another character on it)
M.db().characters["Mira Mainchar"] = { name = "Mira Mainchar", class = "PRIEST", level = 60, guild = "Fantasy Force" }
table.insert(M.db().guild.members, { name = "Mira Mainchar", rank = "Officer", rankIndex = 1, class = "PRIEST", level = 60 })
M.ns.ff.ui.render(mv)
check(shown(mv.altButton), "on an officer's account, the alt sees Set bank alt")
FakeGame.click(M, mv.altButton)
local cp = M.ns.ff.ui.confirmPopup
check(confirmShown(M) and cp.text._text:find("Mira Dawnfeather", 1, true) and not M.db().bankAlts["Mira Dawnfeather"],
  "pressing it asks first, naming who: " .. tostring(cp and cp.text._text))
FakeGame.click(M, cp.cancel)
check(not confirmShown(M) and not M.db().bankAlts["Mira Dawnfeather"], "Cancel leaves it")
FakeGame.click(M, mv.altButton)
FakeGame.click(M, cp.ok)
check(not confirmShown(M) and M.db().bankAlts["Mira Dawnfeather"] and mv.altButton.text._text:find("Bank alt", 1, true)
  and not mv.altButton.text._text:find("Set", 1, true), "Confirm makes her the bank alt: " .. tostring(mv.altButton.text._text))
M.slash("bank")
-- /ff bankalt: an officer gets the same ask; typed again within a minute is the confirm
A.slash("bankalt")
check(confirmShown(A) and not (A.db().bankAlts and A.db().bankAlts["Azujin Rimetusk"]) and said(A, "again within a minute"),
  "/ff bankalt asks an officer first")
run(5)
A.slash("bankalt")
check(A.db().bankAlts["Azujin Rimetusk"] and not confirmShown(A), "typed again, it's done")
A.slash("bankalt")
check(not A.db().bankAlts["Azujin Rimetusk"], "and once more stops it, at once")
-- Options: a member has no Bank alt box; an officer's asks first
B.slash("options")
check(B.ns.ff.panel.options and not shown(B.ns.ff.panel.options.bankAlt), "a member's Options has no Bank alt box")
B.slash("options")
A.slash("options")
local box = A.ns.ff.panel.options.bankAlt
check(shown(box), "an officer's has")
FakeGame.click(A, box)
check(confirmShown(A) and not A.db().bankAlts["Azujin Rimetusk"], "ticking it asks first")
FakeGame.click(A, A.ns.ff.ui.confirmPopup.cancel)
check(not box._checked, "and Cancel unticks it")
A.slash("options")

-- --------------------------------------------------------------- /ff reset --
-- It asks first: a Confirm, or /ff reset typed again within a minute.
local helpLine
for _, c in ipairs(B.ns.ff.ui.COMMANDS) do if c[1] == "/ff reset" then helpLine = c[2] end end
check(helpLine and helpLine:find("asks first", 1, true), "its help line says it asks first: " .. tostring(helpLine))
B.slash("reset")
check(next(B.db().tithes) ~= nil and confirmShown(B) and said(B, "/ff reset again within a minute"),
  "/ff reset clears nothing yet, and asks")
run(30)
B.slash("reset")
check(next(B.db().tithes) == nil and not confirmShown(B) and said(B, "data cleared"), "typed again within a minute, it clears")
A.slash("reset")
run(61)
A.slash("reset")
check(next(A.db().tithes) ~= nil and confirmShown(A), "typed again a minute later, it only asks again")
FakeGame.click(A, A.ns.ff.ui.confirmPopup.ok)
check(next(A.db().tithes) == nil and said(A, "data cleared"), "Confirm clears it")

-- on Forever's controller interface the ask is the addon's own frame: nothing of the game's is touched
local P = mk("Pad Player", "ROGUE", { gamepad = true, rankIndex = 1 })
local blocked = {}
local watch = P.env.CreateFrame("Frame")
watch:RegisterEvent("ADDON_ACTION_BLOCKED")
watch:SetScript("OnEvent", function(_, _, _, what) blocked[#blocked + 1] = what end)
P.fire("PLAYER_LOGIN")
P.slash("reset")
FakeGame.click(P, P.ns.ff.ui.confirmPopup.cancel)
P.slash("bankalt")
FakeGame.click(P, P.ns.ff.ui.confirmPopup.ok)
check(P.db().bankAlts["Pad Player"], "the controller client confirms too")
check(#FakeGame.tainted(P) == 0 and #blocked == 0, "and taints nothing: "
  .. table.concat(FakeGame.tainted(P), ", ") .. table.concat(blocked, ", "))
