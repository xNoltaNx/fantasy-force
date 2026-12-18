-- The note a Tithe mail carries, on pretend clients (run by kos.test.ts): in your RP voice when the RP lines can write
-- one (RpLines.mailNote gives a subject and a letter), else the plain note: the plainest letter ("Mira," a blank line,
-- a line per item saying what it's for, a blank line, your character's name), inside the mail's 500 letters. Whatever
-- goes, Send Mail's own Subject and Body boxes show it (their own SetText); the picker shows the whole letter under the
-- name before it goes, line for line, with a reroll for another in your voice; Send all writes each mail its own. Here
-- mailNote is a stand-in that says which line it gave and what it was asked for.
-- Grukka is at the mailbox with Peacebloom and Silverleaf; Mira asks for 10 Peacebloom, Azujin for 5 Silverleaf; Vexa
-- is an alchemist.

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
  { name = "Vexa Brewmoor", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 },
}
local ITEMS = {
  [2447] = { name = "Peacebloom", quality = 1, sub = "Herb", classID = 7 },
  [765] = { name = "Silverleaf", quality = 1, sub = "Herb", classID = 7 },
  [3371] = { name = "Empty Vial", quality = 1, classID = 7 },
  [5997] = { name = "Elixir of Minor Defense", quality = 1, sub = "Potion", classID = 0 },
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
  c.ns.ff.ui.crafts = nil
  c.ns.tithe.changed()
end
local TG = G.ns.tithe
M.ns.tithe.ask(2447, 10, "Alchemy", "")
A.ns.tithe.ask(765, 5, "Alchemy", "")
run(10)

-- The RP lines (none on a branch without them), and a stand-in for their mailNote: each call a new line, numbered,
-- unless pick names the one before; the stand-in says who it's for, how many and what.
G.ns.RpLines = G.ns.RpLines or {}
local RL = G.ns.RpLines
local realNote = RL.mailNote
local calls = {}
local function standIn(ctx)
  calls[#calls + 1] = ctx
  local id = ctx.pick and ctx.pick.line or ("line " .. #calls)
  return "Subject, " .. id, "Body, " .. id .. ", to " .. tostring(ctx.to) .. ":\n" .. tostring(ctx.count) .. " "
    .. tostring(ctx.item), { line = id }
end

-- Fresh bags and nothing sent yet, the mailbox open on Tithes to send.
local function restock()
  G.closeMail()
  G.db().titheSent = {}
  G.opts.bags = { [0] = { { id = 2447, count = 40 }, { id = 765, count = 20 } } }
  G.fire("BAG_UPDATE_DELAYED")
  run(15)
  TG.changed()
  G.openMail()
  run(0.1)
  return TG.mailPanel
end
local function rowOf(p, name)
  for _, r in ipairs(p.rows) do
    if r:IsShown() and r.send and r.send.row and r.send.row.name == name then return r end
  end
end
local function sendRow(name)
  local p = restock()
  local r = rowOf(p, name)
  check(r, name .. " has a row")
  local n = #G.mail.sent
  FakeGame.click(G, r.send)
  run(2)
  check(#G.mail.sent == n + 1, "a mail went to " .. name)
  return G.mail.sent[#G.mail.sent]
end
local boxes = function() return G.env.SendMailSubjectEditBox:GetText(), G.env.SendMailBodyEditBox:GetText() end

-- ------------------------------------------------------- the plain letter --
-- No RP note (no mailNote; one that gives nothing; one that fails): the plain note, as the plainest letter: her first
-- name, a blank line, what each item is for, a blank line, your character's name.
local PLAIN_SUBJECT = "Tithe: Peacebloom"
local PLAIN_BODY = "Mira,\n\n10 Peacebloom: your Alchemy ask\n\nGrukka Bonesaw"
for _, case in ipairs({ { "no mailNote", nil }, { "mailNote gives nothing", function() return nil end },
  { "mailNote fails", function() error("broken") end } }) do
  RL.mailNote = case[2]
  local m = sendRow("Mira Dawnfeather")
  check(m.subject == PLAIN_SUBJECT and m.body == PLAIN_BODY, case[1] .. ": the plain letter: " .. m.subject .. " / " .. m.body)
  local s, b = boxes()
  check(s == PLAIN_SUBJECT and b == PLAIN_BODY, case[1] .. ": Send Mail's boxes show it: " .. s .. " / " .. b)
end
-- however many items go in one mail, inside Send Mail's 500 letters: as many lines as fit, then how many more
do
  RL.mailNote = nil
  local put = {}
  for i = 1, 12 do put[i] = { item = 5997, n = 20 + i, kind = "reagent", goal = 5997 } end
  local note = TG.note("Mira Dawnfeather", put)
  check(#note.body <= 500, "12 items: inside 500: " .. #note.body)
  check(note.body:find("^Mira,\n\n21 Elixir of Minor Defense: ") and note.body:find("\nand %d+ more\n\nGrukka Bonesaw$"),
    "the first ones, how many more, and your name: " .. note.body)
end

-- ---------------------------------------------------------- in your RP voice --
-- A row's Send: the RP note's subject and body go, Send Mail's own boxes showing them; mailNote is told what the mail
-- is: an ask answered, the first item and how many, who for, their craft and class.
RL.mailNote = standIn
do
  -- the boxes show it as soon as the items go in, before the game is asked to send it
  local p = restock()
  local before = #G.mail.sent
  FakeGame.click(G, rowOf(p, "Mira Dawnfeather").send)
  local s0, b0 = boxes()
  check(#G.mail.sent == before, "not sent yet")
  check(s0:find("^Subject, line %d+$") and b0:find("to Mira Dawnfeather:\n10 Peacebloom$"), "shown before it goes: "
    .. s0 .. " / " .. b0)
  run(2)
  check(G.mail.sent[#G.mail.sent].subject == s0 and G.mail.sent[#G.mail.sent].body == b0, "and that's what went")
  local m = sendRow("Mira Dawnfeather")
  local ctx = calls[#calls]
  check(m.subject:find("^Subject, line %d+$") and m.body:find("^Body, line %d+, to Mira Dawnfeather:\n10 Peacebloom$"),
    "the RP note went: " .. m.subject .. " / " .. m.body)
  local s, b = boxes()
  check(s == m.subject and b == m.body, "Send Mail's Subject and Body show it: " .. s .. " / " .. b)
  check(ctx.kind == "ask" and ctx.item == "Peacebloom" and ctx.count == 10 and ctx.more == 0 and ctx.to == "Mira Dawnfeather"
    and ctx.prof == "Alchemy" and ctx.toClass == "PRIEST", "what the mail is: " .. FakeGame.serialize(ctx))
end

-- -------------------------------------------------------------- the picker --
-- Alt-click the Peacebloom: Mira asked, so she's picked, and the letter that would go shows under the names (its
-- subject over the whole letter, line for line, small); the reroll gives another; how many changes the count in the
-- same letter; another name gets one of their own, saying why they could use it; Send sends the letter shown.
local function rows(pk)
  local out = {}
  for _, r in ipairs(pk.list) do if r:IsShown() then out[#out + 1] = r end end
  return out
end
local function rowNamed(pk, name)
  for _, r in ipairs(rows(pk)) do if r.name == name then return r end end
end
local function shownNote(pk) return pk.noteSubject:GetText(), pk.noteBody:GetText() end
local pk, heightRP
do
  restock()
  G.openBags()
  G.altClick(G.bagButtons[1]) -- Peacebloom
  pk = TG.picker
  check(pk and pk:IsShown() and pk.item == 2447 and pk.chosen == "Mira Dawnfeather", "the picker, Mira picked")
  heightRP = pk:GetHeight()
  local s1, b1 = shownNote(pk)
  check(s1:find("^Subject, line %d+$") and b1:find("^Body, line %d+, to Mira Dawnfeather:\n10 Peacebloom$"),
    "her letter shows, line for line, before it goes: " .. tostring(s1) .. " / " .. tostring(b1))
  check(pk.reroll:IsShown(), "with a reroll beside it")
  FakeGame.click(G, pk.reroll)
  local s2, b2 = shownNote(pk)
  check(b2 ~= b1 and s2 ~= s1 and b2:find("to Mira Dawnfeather:\n10 Peacebloom$"), "the reroll: another line: " .. b2)
  FakeGame.click(G, pk.minus)
  local s3, b3 = shownNote(pk)
  check(s3 == s2 and b3 == (b2:gsub("10 Peacebloom", "9 Peacebloom")), "one fewer: the same line, 9 in it: " .. b3)
  -- Vexa, an alchemist who'd use it: a gift, her own line, saying why
  FakeGame.click(G, rowNamed(pk, "Vexa Brewmoor"))
  local _, bv = shownNote(pk)
  local ctx = calls[#calls]
  check(bv:find("to Vexa Brewmoor:", 1, true) and ctx.kind == "gift" and ctx.why == "Alchemist, uses it"
    and ctx.prof == "Alchemy" and ctx.toClass == "MAGE", "Vexa's own: " .. bv .. " / " .. FakeGame.serialize(ctx))
  -- back to Mira and Send: the line shown is the line that goes
  FakeGame.click(G, rowNamed(pk, "Mira Dawnfeather"))
  local sm, bm = shownNote(pk)
  local n = #G.mail.sent
  FakeGame.click(G, pk.send)
  run(2)
  local m = G.mail.sent[#G.mail.sent]
  check(#G.mail.sent == n + 1 and m.to == "Mira Dawnfeather", "sent to Mira")
  check(m.subject == sm and m.body == bm, "the letter shown went: " .. m.subject .. " / " .. m.body
    .. " (shown: " .. sm .. " / " .. bm .. ")")
  -- room for a whole letter: eleven lines of the small font (a greeting, a blank, five of body, a blank, a farewell,
  -- your name, and one to spare) between the subject and Send
  local _, nb, _, nh = FakeGame.rect(G, pk.noteBody)
  local _, sb, _, sh = FakeGame.rect(G, pk.send)
  check(nh >= 11 * 12 and nb >= sb + sh, "the letter's room: " .. nh .. " tall, its foot at " .. nb .. ", Send's top at "
    .. (sb + sh))
end

-- With no RP note, the picker shows the plain note that would go, and no reroll; one size either way.
do
  RL.mailNote = nil
  restock()
  G.openBags()
  G.altClick(G.bagButtons[1])
  pk = TG.picker
  local s, b = shownNote(pk)
  check(s == "Tithe: Peacebloom" and b == "Mira,\n\n10 Peacebloom: your Alchemy ask\n\nGrukka Bonesaw",
    "the plain letter shows: " .. tostring(s) .. " / " .. tostring(b))
  check(not pk.reroll:IsShown(), "no reroll for it")
  check(pk:GetHeight() == heightRP, "the picker keeps one size: " .. pk:GetHeight() .. " / " .. heightRP)
  FakeGame.click(G, pk.close)
end

-- ---------------------------------------------------------------- Send all --
-- Every row's mail, one after another: each writes its own line (its own mailNote, for who it's to and what).
do
  RL.mailNote = standIn
  local p = restock()
  check(rowOf(p, "Mira Dawnfeather") and rowOf(p, "Azujin Rimetusk"), "two rows: Mira and Azujin")
  local n, c0 = #G.mail.sent, #calls
  FakeGame.click(G, p.sendAll)
  run(10)
  check(#G.mail.sent == n + 2, "two mails went: " .. (#G.mail.sent - n))
  local drawn = 0
  for i = c0 + 1, #calls do if not calls[i].pick then drawn = drawn + 1 end end
  check(drawn == 2, "one line written for each: " .. drawn)
  local seen = {}
  for i = n + 1, n + 2 do
    local m = G.mail.sent[i]
    local item = m.to == "Mira Dawnfeather" and "10 Peacebloom" or "5 Silverleaf"
    check(m.body:find("to " .. m.to .. ":\n" .. item, 1, true), "each its own line, for who it's to: " .. m.body)
    check(not seen[m.body], "never the same line twice: " .. m.body)
    seen[m.body] = true
  end
  local s, b = boxes()
  check(b == G.mail.sent[n + 2].body and s == G.mail.sent[n + 2].subject, "Send Mail's boxes show each as it goes")
  G.closeMail()
end

RL.mailNote = realNote

-- ------------------------------------------------------------ no taint --
local t = FakeGame.tainted(G)
check(#t == 0, "nothing tainting: " .. table.concat(t, ", "))
