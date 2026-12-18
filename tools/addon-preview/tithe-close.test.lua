-- Tithes to send, its tab and the picker close with the mailbox, however it closes, on pretend clients (run by
-- kos.test.ts). The mailbox closes as Forever's UI closes it (fakegame.lua's client.closeMail): walking away or a
-- loading screen end the visit with MAIL_CLOSED while the mail window is still up, then the window goes; Escape, the
-- mail window's X and another panel taking its place hide the window first, and nothing need reach the addon then.
-- Grukka is at the mailbox with Runecloth; Azujin asked for it.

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
}
local ITEMS = { [14047] = { name = "Runecloth", quality = 1, sub = "Cloth" } }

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
local G = mk("Grukka Bonesaw", "WARRIOR", { bags = { [0] = { { id = 14047, count = 20 } } } })
for _, c in ipairs(clients) do
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(30)
for _, c in ipairs(clients) do
  c.ns.titheData.supplies = {} -- only what the checks set up
  c.ns.tithe.changed()
end
local TG = G.ns.tithe
A.ns.tithe.ask(14047, 20, "Tailoring", "for bags")
run(10)
G.openBags()

local function shown(f) return f and f:IsVisible() and true or false end
local function picker() return TG.picker and TG.picker:IsShown() and TG.picker or nil end
local function frame() FakeGame.update(G, 1 / 30) end

-- At the mailbox: Tithes to send beside the mail window, the picker by the bag (Alt-click).
local function atMailbox(how)
  G.openMail()
  run(0.1)
  check(shown(TG.mailPanel), how .. ": Tithes to send opens with the mailbox")
  G.altClick(G.bagButtons[1])
  check(picker(), how .. ": Alt-click opens the picker")
end
local function gone(how)
  check(not shown(TG.mailPanel), how .. ": Tithes to send goes with the mailbox")
  check(not shown(TG.reopen), how .. ": so does its tab")
  check(not picker(), how .. ": and the picker")
end

-- ------------------------------------------------------------ walking away --
-- The client ends the visit: MAIL_CLOSED while the mail window is still up, then the window goes. Ours go at once.
atMailbox("walking away")
G.closeMail("walk")
gone("walking away")
