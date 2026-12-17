-- Fast tithe at the mailbox, on pretend clients (run by kos.test.ts): Tithes to send opens beside the mail window
-- whenever there's something to send, its rows reading at a glance (who, why, the items and counts) over a big Send
-- all; and Alt-click on any item in your bags opens a small picker by it (who asked for it first, marked; names
-- filling in as you type; the count to send), whose Send mails it with a short note, counted as on its way.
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
