-- The note a Tithe mail carries, on pretend clients (run by kos.test.ts): in your RP voice when the RP lines can write
-- one (RpLines.mailNote gives a subject and a body), else today's plain note exactly (a line per item saying what it's
-- for, and who sent it). Whatever goes, Send Mail's own Subject and Body boxes show it (their own SetText); the picker
-- shows it under the name before it goes, with a reroll for another line in your voice; Send all writes each mail its
-- own. Here mailNote is a stand-in that says which line it gave and what it was asked for.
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

-- ------------------------------------------------------ today's note, unchanged --
-- No RP note (no mailNote; one that gives nothing; one that fails): the plain note, exactly as before.
local PLAIN_SUBJECT = "Tithe: Peacebloom"
local PLAIN_BODY = "10 Peacebloom: your Alchemy ask\nFrom Grukka Bonesaw, by Fantasy Force's Tithe."
for _, case in ipairs({ { "no mailNote", nil }, { "mailNote gives nothing", function() return nil end },
  { "mailNote fails", function() error("broken") end } }) do
  RL.mailNote = case[2]
  local m = sendRow("Mira Dawnfeather")
  check(m.subject == PLAIN_SUBJECT and m.body == PLAIN_BODY, case[1] .. ": today's note: " .. m.subject .. " / " .. m.body)
  local s, b = boxes()
  check(s == PLAIN_SUBJECT and b == PLAIN_BODY, case[1] .. ": Send Mail's boxes show it: " .. s .. " / " .. b)
end

-- ---------------------------------------------------------- in your RP voice --
-- A row's Send: the RP note's subject and body go, Send Mail's own boxes showing them; mailNote is told what the mail
-- is: an ask answered, the first item and how many, who for, their craft and class.
RL.mailNote = standIn
do
  local m = sendRow("Mira Dawnfeather")
  local ctx = calls[#calls]
  check(m.subject:find("^Subject, line %d+$") and m.body:find("^Body, line %d+, to Mira Dawnfeather:\n10 Peacebloom$"),
    "the RP note went: " .. m.subject .. " / " .. m.body)
  local s, b = boxes()
  check(s == m.subject and b == m.body, "Send Mail's Subject and Body show it: " .. s .. " / " .. b)
  check(ctx.kind == "ask" and ctx.item == "Peacebloom" and ctx.count == 10 and ctx.more == 0 and ctx.to == "Mira Dawnfeather"
    and ctx.prof == "Alchemy" and ctx.toClass == "PRIEST", "what the mail is: " .. FakeGame.serialize(ctx))
end

RL.mailNote = realNote

-- ------------------------------------------------------------ no taint --
local t = FakeGame.tainted(G)
check(#t == 0, "nothing tainting: " .. table.concat(t, ", "))
