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
