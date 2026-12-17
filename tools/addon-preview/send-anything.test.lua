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
G.closeMail()
-- with nothing asked for, it still opens for what someone could use
G.opts.bags = { [0] = { { id = 7110, count = 1 }, { id = 6948, count = 1 } } }
G.fire("BAG_UPDATE_DELAYED")
run(15)
G.openMail()
run(0.1)
check(shown(TG.mailPanel) and shown(TG.mailPanel.more), "Tithes to send opens for the robe alone")
G.closeMail()
