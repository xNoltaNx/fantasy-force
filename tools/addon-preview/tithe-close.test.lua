-- Tithes to send, its tab and the picker close with the mailbox, however it closes, on pretend clients (run by
-- kos.test.ts). The mailbox closes as Forever's UI closes it (fakegame.lua's client.closeMail): walking away or a
-- loading screen end the visit with MAIL_CLOSED while the mail window is still up, then the window goes; Escape, the
-- mail window's X and another panel taking its place hide the window first, and nothing need reach the addon then.
-- Grukka is at the mailbox with Runecloth, which Azujin asked for, or with only Peacebloom, which nobody wants.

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
local ITEMS = { [14047] = { name = "Runecloth", quality = 1, sub = "Cloth" },
  [2447] = { name = "Peacebloom", quality = 1, sub = "Herb" } }
local RUNECLOTH, PEACEBLOOM = { [0] = { { id = 14047, count = 20 } } }, { [0] = { { id = 2447, count = 5 } } }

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
local G = mk("Grukka Bonesaw", "WARRIOR", { bags = RUNECLOTH })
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

-- At the mailbox, with up: "panel", Tithes to send beside the mail window and the picker by the bag (Alt-click);
-- "tab", Tithes to send closed by its X, only the tab that brings it back; "picker", nothing to send, only the picker.
local function atMailbox(how, up)
  G.opts.bags = up == "picker" and PEACEBLOOM or RUNECLOTH
  G.drawBags()
  G.openMail()
  run(0.1)
  if up == "picker" then
    check(not shown(TG.mailPanel) and not shown(TG.reopen), how .. ": nothing to send, no Tithes to send")
  else
    check(shown(TG.mailPanel), how .. ": Tithes to send opens with the mailbox")
  end
  if up == "tab" then
    FakeGame.click(G, TG.mailPanel.close)
    check(not shown(TG.mailPanel) and shown(TG.reopen), how .. ": its X leaves the tab that brings it back")
  else
    G.altClick(G.bagButtons[1])
    check(picker(), how .. ": Alt-click opens the picker")
  end
end
local function gone(how)
  check(not shown(TG.mailPanel), how .. ": Tithes to send goes with the mailbox")
  check(not shown(TG.reopen), how .. ": so does its tab")
  check(not picker(), how .. ": and the picker")
end
local UP = { "panel", "tab", "picker" }

-- ---------------------------------------------------- while it stays open --
-- A second of frames at the mailbox closes nothing.
for _, up in ipairs(UP) do
  atMailbox("open, " .. up, up)
  for _ = 1, 30 do frame() end
  check(shown(TG.mailPanel) == (up == "panel") and shown(TG.reopen) == (up == "tab") and (picker() ~= nil) == (up ~= "tab"),
    "a second of frames at the mailbox, " .. up .. ": all stays as it was")
  G.closeMail("walk")
end

-- ------------------------------------------------ walking away, a loading screen --
-- The client ends the visit: MAIL_CLOSED while the mail window is still up, then the window goes. Ours go at once.
for _, how in ipairs({ "walk", "loading" }) do
  for _, up in ipairs(UP) do
    local name = (how == "walk" and "walking away" or "a loading screen") .. ", " .. up
    atMailbox(name, up)
    G.closeMail(how)
    check(not shown(G.env.MailFrame), name .. ": the mail window closes")
    gone(name)
  end
end

-- -------------------------------------------- Escape, the X, another panel --
-- The game hides the mail window first, and nothing reaches the addon: ours go by the next frame drawn. Each next
-- visit starts fresh: Tithes to send opens again (atMailbox).
for _, how in ipairs({ "escape", "x", "panel" }) do
  for _, up in ipairs(UP) do
    local name = ({ escape = "Escape", x = "the mail window's X", panel = "another panel in its place" })[how] .. ", " .. up
    atMailbox(name, up)
    G.closeMail(how)
    check(not shown(G.env.MailFrame), name .. ": the mail window closes")
    frame()
    gone(name)
  end
end

-- ------------------------------------------------ when the game says so --
-- If the mail window's CloseMail() sends the interaction's HIDE, or MAIL_CLOSED, ours go at once, no frame needed.
-- Another interaction's HIDE (a merchant's) leaves them.
atMailbox("another interaction's HIDE", "panel")
G.fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 5)
check(shown(TG.mailPanel) and picker(), "another interaction's HIDE: Tithes to send and the picker stay")
G.closeMail("walk")
for _, e in ipairs({ "PLAYER_INTERACTION_MANAGER_FRAME_HIDE", "MAIL_CLOSED" }) do
  G.closeMailSends = { e }
  for _, up in ipairs(UP) do
    local name = "Escape, then " .. e .. ", " .. up
    atMailbox(name, up)
    G.closeMail("escape")
    gone(name)
  end
end
G.closeMailSends = {}

-- ------------------------------------------------------- nothing of the game's --
-- No hook, no write on the game's frames or tables, nothing added to its Escape list (UISpecialFrames).
local hooks = {}
for _, h in ipairs(G.gameHooks) do if h.by == "@Tithe.lua" then hooks[#hooks + 1] = h.what end end
check(#hooks == 0, "nothing of the game's hooked: " .. table.concat(hooks, ", "))
for _, n in ipairs(G.env.UISpecialFrames) do
  check(not tostring(n):find("Tithe", 1, true), "not in the game's Escape list: " .. tostring(n))
end
local t = FakeGame.tainted(G)
check(#t == 0, "nothing tainting: " .. table.concat(t, ", "))
