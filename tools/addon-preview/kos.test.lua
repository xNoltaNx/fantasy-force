-- Kill on sight on pretend clients (run by kos.test.ts). Two guildmates, Azujin and Grukka, then a third who logs
-- in late. Every addon message one client sends reaches the others, as the guild channel does.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end } -- the game's bit library
CombatLogGetCurrentEventInfo = function() return nil end -- an older engine's combat log (each test sets what it says)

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
  { name = "Azujin Rimetusk", class = "SHAMAN", level = 33, online = true, rank = "Member", rankIndex = 3 },
  { name = "Grukka Bonesaw", class = "WARRIOR", level = 40, online = true, rank = "Member", rankIndex = 3 },
  { name = "Mira Dawnfeather", class = "PRIEST", level = 50, online = true, rank = "Member", rankIndex = 3 },
}

local clients = {}
local function mk(name, class, guid, extra)
  local c
  local opts = { name = name, class = class, sources = SOURCES, db = {}, charDB = {},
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
  local env = c.env
  env.UnitGUID = function(u) if u == "player" then return guid end return nil end
  -- the game's target frame, its portrait where the classic frame keeps it
  env.TargetFrame = env.CreateFrame("Frame", "TargetFrame", env.UIParent)
  env.TargetFrame.portrait = env.TargetFrame:CreateTexture(nil, "ARTWORK")
  clients[#clients + 1] = c
  return c
end

-- Puts a player in a client's "target" unit (nil: no target), an enemy unless t.friendly.
local function setTarget(c, t)
  local env = c.env
  c.base = c.base or { UnitName = env.UnitName, UnitClass = env.UnitClass, UnitRace = env.UnitRace,
    UnitLevel = env.UnitLevel, GetGuildInfo = env.GetGuildInfo, UnitGUID = env.UnitGUID }
  local base = c.base
  local function is(u) return t ~= nil and u == "target" end
  env.UnitExists = function(u) return u == "player" or is(u) end
  env.UnitIsPlayer = function(u) return u == "player" or is(u) end
  env.UnitIsUnit = function(a, b) return a == b end
  env.UnitCanAttack = function(_, u) return is(u) and not t.friendly end
  env.UnitName = function(u) if is(u) then return t.name end return base.UnitName(u) end
  env.UnitClass = function(u) if is(u) then return t.class, t.class end return base.UnitClass(u) end
  env.UnitRace = function(u) if is(u) then return t.race, t.race end return base.UnitRace(u) end
  env.UnitLevel = function(u) if is(u) then return t.level end return base.UnitLevel(u) end
  env.GetGuildInfo = function(u) if is(u) then return t.guild end return base.GetGuildInfo(u) end
  env.UnitGUID = function(u) if is(u) then return t.guid end return base.UnitGUID(u) end
end

local function said(c, text)
  for _, m in ipairs(c.chat) do
    if tostring(m):find(text, 1, true) then return true end
  end
  return false
end

local function shown(f) return f and f._shown and true or false end

local A = mk("Azujin Rimetusk", "SHAMAN", "Player-1-A")
local B = mk("Grukka Bonesaw", "WARRIOR", "Player-1-B")
for _, c in ipairs(clients) do
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(30)
local S = A.ns.Sync

-- the newer engine (secret values) forbids addons the combat log: there it's never asked for
check(A.ns.ff.kos.events._events.COMBAT_LOG_EVENT_UNFILTERED, "an older engine's combat log is read")
issecretvalue = function() return false end
local N = FakeGame.newClient({ name = "Newer Engine", class = "MAGE", sources = SOURCES, db = {}, charDB = {},
  time = function() return now end, now = function() return now end, after = after, roster = function() return ROSTER end })
issecretvalue = nil
check(not N.ns.ff.kos.events._events.COMBAT_LOG_EVENT_UNFILTERED, "the newer engine's combat log is left alone")
local kosA, kosB = A.ns.ff.kos, B.ns.ff.kos

-- ------------------------------------------------------------ the format --
do
  local k = { name = "Itz Shifty", state = "kos", by = "Azujin Rimetusk", added = now, class = "DRUID", race = "Night Elf",
    level = 32, guild = "DYNASTY", guid = "Player-1-S", reason = string.rep("ganker; ~|x ", 30), updated = now + 5 }
  local body = S.encodeKos(k)
  local msgs = S.chunk("K", k.name, k.updated, body)
  check(#msgs == 1 and #msgs[1] <= 255, "a mark is one message")
  local d = S.decodeKos(k.name, k.updated, body)
  check(d.state == "kos" and d.class == "DRUID" and d.race == "Night Elf" and d.level == 32 and d.guild == "DYNASTY"
    and d.guid == "Player-1-S" and d.by == "Azujin Rimetusk" and d.added == now, "a mark comes back whole")
  check(#d.reason > 0 and #d.reason <= S.NOTE_MAX and not d.reason:find("|", 1, true), "the reason is cut and cleaned")
  local marks = {}
  check(S.storeKos(marks, d, now, "x"), "a new mark is kept")
  local older = S.decodeKos(k.name, k.updated - 1, S.encodeKos({ name = k.name, state = "cleared", added = now }))
  check(not S.storeKos(marks, older, now, "x"), "an older copy loses")
  local typed = S.decodeKos("itz shifty", k.updated + 1, S.encodeKos({ name = "itz shifty", state = "kos", added = now }))
  check(S.storeKos(marks, typed, now, "x") and marks["itz shifty"].class == "DRUID", "a newer copy keeps the details it lacks")
  local idx = S.kosIndex({ ["bob a"] = { name = "Bob A", state = "kos" }, ["bob b"] = { name = "Bob B", state = "kos" },
    ["zed q"] = { name = "Zed Q", state = "kos", class = "MAGE" } })
  check(S.findKos(idx, "Bob") == nil, "a first name two marks share matches neither")
  check(S.findKos(idx, "Zed", "MAGE").name == "Zed Q", "a first name alone matches its one mark")
  check(S.findKos(idx, "Zed", "ROGUE") == nil, "but not one of another class")
  check(S.decodeRequest("0~~~").kos == nil, "an addon from before KOS asks for no marks")
  check(S.decodeRequest(S.encodeRequest(0, {}, {}, {}, { ["itz shifty"] = 7 })).kos["itz shifty"] == 7, "R carries mark stamps")

  -- kills: who was killed, how often; joined by the higher count per guildmate, whichever copy is newer
  local plain = { name = "Gank Lord", state = "kos", by = "Azujin Rimetusk", added = now, reason = "camps", updated = now }
  check(#S.split(S.encodeKos(plain), "~") == 9, "a mark without kills is sent as before")
  local killer = { name = "Gank Lord", state = "kos", by = "Azujin Rimetusk", added = now, reason = string.rep("x", 80),
    updated = now, kills = { ["Azujin Rimetusk"] = 3, ["Grukka Bonesaw"] = 40, ["Nobody"] = 0 } }
  local kd = S.decodeKos("Gank Lord", now, S.encodeKos(killer))
  check(kd.kills["Azujin Rimetusk"] == 3 and kd.kills["Grukka Bonesaw"] == 40 and kd.kills.Nobody == nil
    and S.killCount(kd) == 43, "kills come back whole")
  check(#S.chunk("K", "Gank Lord", now, S.encodeKos(killer))[1] <= 255 and #kd.reason > 0, "the reason makes room for them")
  local old9 = S.decodeKos("Gank Lord", now + 1, S.encodeKos(plain)) -- as an addon from before kills sends it
  check(old9.kills == nil, "a mark from an addon before kills has none")
  local ms = {}
  S.storeKos(ms, kd, now, "x")
  check(S.storeKos(ms, old9, now, "x") and S.killCount(ms["gank lord"]) == 43, "and a newer copy without them loses none")
  local behind = S.decodeKos("Gank Lord", now, S.encodeKos({ name = "Gank Lord", state = "kos", added = now,
    kills = { ["Mira Dawnfeather"] = 2, ["Grukka Bonesaw"] = 1 } }))
  local stored, how = S.storeKos(ms, behind, now, "x")
  check(stored and how == "kills" and S.killCount(ms["gank lord"]) == 45 and ms["gank lord"].reason == "camps",
    "an older copy only adds the kills it has")
  check(not S.storeKos(ms, behind, now, "x"), "and nothing the second time")
end

-- ------------------------------------------------ marking the target --
local SHIFTY = { name = "Itz Shifty", class = "DRUID", race = "Night Elf", level = 32, guild = "DYNASTY", guid = "Player-1-S" }
setTarget(A, SHIFTY)
A.fire("PLAYER_TARGET_CHANGED")
check(not shown(kosA.frames.target), "no badge before he's marked")
local markButton = kosA.frames.target.markButton
check(shown(markButton), "an unmarked enemy gets the mark button on the portrait")
FakeGame.click(A, markButton)
local markBox = A.env.FantasyForceMarkBox
check(shown(markBox) and markBox.title._text == "Kill on sight: Itz" and not A.db().kos["itz shifty"],
  "clicking it asks why (portrait-marks.test.lua has the box)")
markBox.edit._scripts.OnEnterPressed(markBox.edit)
check(A.db().kos["itz shifty"].state == "kos" and markButton.icon._alpha == 0 and shown(kosA.frames.target),
  "Enter marks them: the button turns into the badge")
A.slash("kos clear")
check(A.db().kos["itz shifty"].state == "cleared" and shown(markButton) and markButton.icon._alpha > 0
  and not shown(kosA.frames.target), "cleared: the button is back")
A.slash("kos - ganks lowbies at the crossroads")
local k = A.db().kos["itz shifty"]
check(k and k.state == "kos" and k.reason == "ganks lowbies at the crossroads" and k.class == "DRUID" and k.level == 32
  and k.guild == "DYNASTY" and k.by == "Azujin Rimetusk" and k.guid == "Player-1-S", "/ff kos marks the target with a reason")
check(shown(kosA.frames.target), "the badge is on the target frame")
check(kosA.frames.target.icon._texture == "Interface\\AddOns\\FantasyForce\\Media\\Kos", "with the KOS icon")
check(said(A, "is now kill on sight"), "the marker is told")

run(10)
local kb = B.db().kos["itz shifty"]
check(kb and kb.state == "kos" and kb.reason == "ganks lowbies at the crossroads" and kb.guild == "DYNASTY" and kb.level == 32
  and kb.from == "Azujin Rimetusk", "the mark reaches the guildmate")
check(said(B, "Azujin Rimetusk marked"), "who gets a line about it")

-- -------------------------------------------- the guildmate meets him --
setTarget(B, SHIFTY)
B.fire("PLAYER_TARGET_CHANGED")
check(shown(kosB.frames.target), "the guildmate's target frame wears the badge")
check(said(B, "Kill on sight:"), "and chat says he's here")
local sounds = #B.sounds
B.fire("PLAYER_TARGET_CHANGED")
check(#B.sounds == sounds, "once per player every 5 minutes")
rawset(B.tooltip, "GetUnit", function() return "Itz Shifty", "target" end)
B.ttPost(B.tooltip)
check(FakeGame.serialize(B.tooltip._lines or {}):find("Kill on sight", 1, true), "the tooltip says so")

-- ------------------------------------------------ killed again and again --
-- Shifty (both targets) hits a guildmate, who dies: one more on his mark, the guild's counts joined.
local function killedByShifty(c, victim, guid)
  c.env.CombatLogGetCurrentEventInfo = function()
    return 0, "SWING_DAMAGE", false, "Player-1-S", "Itz Shifty", 0x548, 0, guid, victim, 0x511
  end
  c.fire("COMBAT_LOG_EVENT_UNFILTERED")
  c.fire("PLAYER_DEAD")
end
local KOS_ICON, DREAD_ICON = "Interface\\AddOns\\FantasyForce\\Media\\Kos", "Interface\\AddOns\\FantasyForce\\Media\\KosDread"
killedByShifty(A, "Azujin Rimetusk", "Player-1-A")
killedByShifty(A, "Azujin Rimetusk", "Player-1-A")
killedByShifty(B, "Grukka Bonesaw", "Player-1-B")
killedByShifty(B, "Grukka Bonesaw", "Player-1-B")
check(A.db().kos["itz shifty"].kills["Azujin Rimetusk"] == 2, "each death counts on the mark")
run(10)
for _, c in ipairs({ A, B }) do
  local m = c.db().kos["itz shifty"]
  check(m.kills["Azujin Rimetusk"] == 2 and m.kills["Grukka Bonesaw"] == 2 and m.reason == "ganks lowbies at the crossroads",
    "deaths told at the same moment both count, for everyone: " .. c.name)
end
check(kosA.frames.target.icon._texture == KOS_ICON and not said(A, "dread skull"), "four kills: still the plain skull")
killedByShifty(A, "Azujin Rimetusk", "Player-1-A")
local badge5 = kosA.frames.target
check(badge5.icon._texture == DREAD_ICON and math.abs(badge5._w - 28 * 1.15) < 0.01, "the fifth: the dread skull, bigger")
check(said(A, "has now killed guildmates 5 times"), "and chat says so")
run(10)
check(kosB.frames.target.icon._texture == DREAD_ICON and said(B, "has now killed guildmates 5 times"),
  "the guildmate's badge turns too")
B.tooltip._lines = {}
B.ttPost(B.tooltip)
check(FakeGame.serialize(B.tooltip._lines):find("Killed guildmates 5 times: Azujin Rimetusk 3, Grukka Bonesaw 2", 1, true),
  "the tooltip says who he killed")

-- ------------------------------------------------ attacked by someone --
A.env.CombatLogGetCurrentEventInfo = function()
  return 0, "SWING_DAMAGE", false, "Player-1-R", "Sneaky", 0x548, 0, "Player-1-A", "Azujin Rimetusk", 0x511
end
A.env.GetPlayerInfoByGUID = function(g)
  if g == "Player-1-R" then return "Rogue", "ROGUE", "Human", "Human", 2, "Sneaky Stabsworth", "" end
end
A.fire("COMBAT_LOG_EVENT_UNFILTERED")
local toast = A.env.FantasyForceKosToast
check(shown(toast), "being attacked shows the notice")
check(toast.title._text:find("Attacked by", 1, true) and toast.title._text:find("Sneaky Stabsworth", 1, true),
  "naming the attacker by the fuller name")
check(said(A, "/ff kos last"), "and chat says how to mark them")
A.fire("PLAYER_DEAD")
check(toast.title._text:find("Killed by", 1, true) and toast.title._text:find("Sneaky Stabsworth", 1, true),
  "dying to them says Killed by")
FakeGame.click(A, toast.mark)
local ks = A.db().kos["sneaky stabsworth"]
check(ks and ks.state == "kos" and ks.class == "ROGUE" and ks.race == "Human" and ks.guid == "Player-1-R", "Mark KOS marks them")
check(ks.kills and ks.kills["Azujin Rimetusk"] == 1, "with the kill from before they were marked")
local lines = #A.chat
A.fire("COMBAT_LOG_EVENT_UNFILTERED")
check(not said(A, "Attacked by Sneaky") or #A.chat == lines + 1, "a marked attacker is no new offer")

-- a friendly hit, or one from an NPC, is no attack
A.env.CombatLogGetCurrentEventInfo = function()
  return 0, "SPELL_DAMAGE", false, "Creature-1-W", "Wolf", 0xa48, 0, "Player-1-A", "Azujin Rimetusk", 0x511
end
local before = #kosA.attackers
A.fire("COMBAT_LOG_EVENT_UNFILTERED")
check(#kosA.attackers == before, "an NPC is no attacker")

-- a duel challenge: hits don't count while it may be on, and it's forgotten even if the game never says it ended
A.env.CombatLogGetCurrentEventInfo = function()
  return 0, "SPELL_DAMAGE", false, "Player-1-D", "Duelo", 0x548, 0, "Player-1-A", "Azujin Rimetusk", 0x511
end
A.env.GetPlayerInfoByGUID = function(g)
  if g == "Player-1-D" then return "Mage", "MAGE", "Orc", "Orc", 2, "Duelo Fireborn", "" end
end
A.fire("DUEL_REQUESTED", "Duelo Fireborn")
A.fire("COMBAT_LOG_EVENT_UNFILTERED")
check(kosA.last.name ~= "Duelo Fireborn", "a duel's hits aren't attacks")
run(200) -- declined: no DUEL_FINISHED
A.fire("COMBAT_LOG_EVENT_UNFILTERED")
check(kosA.last.name == "Duelo Fireborn" and toast.title._text:find("Duelo Fireborn", 1, true),
  "a duel challenge the game never closed is forgotten")
A.fire("DUEL_REQUESTED", "Duelo Fireborn")
A.fire("DUEL_FINISHED")
kosA.offered = {}
A.fire("COMBAT_LOG_EVENT_UNFILTERED")
check(toast.title._text:find("Duelo Fireborn", 1, true) and shown(toast), "a finished duel is forgotten at once")

-- ---------------------------------------- a guildmate can't be marked --
A.slash("kos grukka bonesaw")
check(A.db().kos["grukka bonesaw"] == nil and said(A, "is in Fantasy Force"), "guildmates can't be marked")

-- ------------------------------------- a name typed, met by first name --
A.slash("kos bob loblaw - camps the flight master")
check(A.db().kos["bob loblaw"].name == "Bob Loblaw" and A.db().kos["bob loblaw"].class == nil, "a typed name is capitalised")
setTarget(A, { name = "Bob", class = "MAGE", race = "Gnome", level = 28, guid = "Player-1-L" })
A.fire("PLAYER_TARGET_CHANGED")
check(shown(kosA.frames.target), "the game's first name alone finds the typed mark")
run(2)
check(A.db().kos["bob loblaw"].class == "MAGE" and A.db().kos["bob loblaw"].guid == "Player-1-L", "and learns his class")

-- ------------------------------------------------------------ the tab --
setTarget(A, nil)
A.fire("PLAYER_TARGET_CHANGED")
A.slash("kos")
local view = A.ns.ff.views.Kos
check(A.ns.ff.panel.current == "Kos", "/ff kos without a target opens the Marked tab")
local pvpTab
for i, t in ipairs(A.ns.ff.panel.TABS) do if t.key == "Kos" then pvpTab = A.ns.ff.panel.tabs[i] end end
check(pvpTab and (pvpTab.Text and pvpTab.Text._text == "Marked" or pvpTab._text == "Marked"), "labelled Marked")
-- the grip in the window's corner scales it from its top left corner; /ff scale puts it back
do
  local panel = A.ns.ff.panel
  local grip, win = panel.grip, panel.frame
  check(grip and shown(grip), "the window has a size grip in its corner")
  local gl, gt = win:GetLeft(), win:GetTop()
  local cx, cy = gl + panel.W, gt - panel.H
  A.opts.cursor = function() return cx, cy end
  grip._scripts.OnMouseDown(grip)
  cx, cy = gl + panel.W * 1.2, gt - panel.H * 1.2
  grip._scripts.OnUpdate(grip)
  grip._scripts.OnMouseUp(grip)
  check(math.abs(win:GetScale() - 1.2) < 0.01 and math.abs(A.db().windows.Window.scale - 1.2) < 0.01,
    "dragging it scales the window, kept: " .. win:GetScale())
  grip._scripts.OnMouseDown(grip)
  cx, cy = gl + 5, gt - 5
  grip._scripts.OnUpdate(grip)
  grip._scripts.OnMouseUp(grip)
  check(win:GetScale() == 0.6, "never below 60%: " .. win:GetScale())
  -- a double right-click puts it back; one, or two a second apart, don't
  grip._scripts.OnMouseUp(grip, "RightButton")
  check(win:GetScale() == 0.6, "one right-click leaves it")
  run(1)
  grip._scripts.OnMouseUp(grip, "RightButton")
  check(win:GetScale() == 0.6 and not grip.drag, "nor two slow ones")
  grip._scripts.OnMouseUp(grip, "RightButton")
  check(win:GetScale() == 1 and A.db().windows.Window.scale == nil, "a double right-click puts it back to 100%")
  grip._scripts.OnMouseDown(grip, "RightButton")
  check(not grip.drag, "and the right button never drags")
  win:SetScale(0.8)
  A.slash("scale")
  check(win:GetScale() == 1 and A.db().windows.Window.scale == nil, "/ff scale puts it back")
  A.opts.cursor = nil
end
A.slash("guild") A.slash("pvp")
check(A.ns.ff.panel.current == "Kos", "/ff pvp opens it too")
local names = {}
for _, d in ipairs(view.items) do names[#names + 1] = (d.header and d.cat) or(d.mark and d.mark.name) or (d.attacker and d.attacker.name) end
check(table.concat(names, ",") == "Attacked you,Duelo Fireborn,Kill on sight,Bob Loblaw,Sneaky Stabsworth,Itz Shifty"
  or table.concat(names, ",") == "Attacked you,Duelo Fireborn,Kill on sight,Sneaky Stabsworth,Bob Loblaw,Itz Shifty", "it lists the marks: " .. table.concat(names, ","))

-- ------------------------------------------- the window's open and close sounds --
local heard = #A.sounds
A.slash("")
check(not A.ns.ff.panel.frame:IsShown() and A.sounds[heard + 1] == 840, "closing the window plays the close sound")
A.slash("kos")
check(A.ns.ff.panel.frame:IsShown() and A.sounds[heard + 2] == 839, "opening it plays the open sound")
FakeGame.pressEscape(A)
check(A.sounds[heard + 3] == 840 and #A.sounds == heard + 3, "Escape too, once")
A.slash("kos")
local tabs = A.ns.ff.panel.tabs
heard = #A.sounds
FakeGame.click(A, tabs[1])
check(A.ns.ff.panel.current == "Bank" and A.sounds[heard + 1] == 841, "switching tabs clicks")
FakeGame.click(A, tabs[1])
check(#A.sounds == heard + 1, "but not a click on the tab already showing")
FakeGame.click(A, pvpTab)
check(A.ns.ff.panel.current == "Kos", "back on the KOS tab")

-- ---------------------------------------------------------- clearing --
B.slash("kos clear itz shifty")
check(B.db().kos["itz shifty"].state == "cleared" and not shown(kosB.frames.target), "clearing takes the badge off")
run(10)
check(A.db().kos["itz shifty"].state == "cleared", "the clear reaches the marker")
check(S.killCount(A.db().kos["itz shifty"]) == 5, "a clear keeps the kills")

-- ------------------------------------------------- someone logs in late --
local C = mk("Mira Dawnfeather", "PRIEST", "Player-1-C")
C.fire("PLAYER_LOGIN")
run(120)
local kc = C.db().kos
check(kc["sneaky stabsworth"] and kc["sneaky stabsworth"].state == "kos", "a late login is sent the marks")
check(kc["itz shifty"] and kc["itz shifty"].state == "cleared", "and the clears")
check(not said(C, "marked Sneaky"), "old marks passed on at login don't announce themselves")

-- ------------------------------------------------ Forever's controller interface --
-- The game's controller code (GamepadMode) must never run from inside the addon's: in the game's menus, in a frame
-- made inside one of its windows, or by the game's Escape list. With it, the addon adds no menu lines, keeps its
-- skull and mark button out of the game's unit frames, and closes its window on Escape by a binding of its own.
local M = mk("Mouse Player", "MAGE", "Player-1-M", { menus = true })
M.fire("PLAYER_LOGIN")
check(M.menus.MENU_UNIT_TARGET and #M.menus.MENU_UNIT_TARGET == 1, "without it, the target's menu gets the mark line")

local P = mk("Pad Player", "ROGUE", "Player-1-P", { menus = true, gamepad = true })
local blocked = {}
local watch = P.env.CreateFrame("Frame")
watch:RegisterEvent("ADDON_ACTION_BLOCKED")
watch:SetScript("OnEvent", function(_, _, _, what) blocked[#blocked + 1] = what end)
P.fire("PLAYER_LOGIN")
check(next(P.menus) == nil, "with it, no game menu gets a line")

setTarget(P, SHIFTY)
P.fire("PLAYER_TARGET_CHANGED")
local badge = P.ns.ff.kos.frames.target
check(badge:GetParent() == P.env.UIParent and badge.markButton:GetParent() == P.env.UIParent,
  "the skull and the mark button are the addon's own frames, not the target frame's")
check(badge._points[1].rel == P.env.TargetFrame.portrait and badge.markButton._points[1].rel == P.env.TargetFrame.portrait,
  "laid over its portrait")
check(shown(badge.markButton), "the mark button still shows on an unmarked enemy")

P.slash("pvp")
local win = P.ns.ff.panel.frame
check(win:IsShown(), "the window opens")
for _, n in ipairs(P.env.UISpecialFrames) do check(n ~= win:GetName(), "it isn't in the game's Escape list") end
check(P.keyCommand("ESCAPE") == "CLICK " .. win:GetName() .. "Escape:LeftButton", "Escape is bound to close it while it's open")
FakeGame.pressEscape(P)
check(not win:IsShown() and P.keyCommand("ESCAPE") == nil, "Escape closes it, and the key goes back to the game")
P.slash("pvp")
P.fire("PLAYER_REGEN_DISABLED") -- just before the lockdown
P.combat = true
check(win:IsShown() and P.keyCommand("ESCAPE") == nil, "a fight gives Escape back to the game at its start")
win:Hide() -- its X
P.combat = false
P.fire("PLAYER_REGEN_ENABLED")
check(P.keyCommand("ESCAPE") == nil, "closed in the fight, the key stays the game's after it")
P.slash("pvp")
check(P.keyCommand("ESCAPE") ~= nil, "and opened again, Escape closes it again")
check(#blocked == 0, "nothing the addon did was blocked: " .. table.concat(blocked, ", "))
P.slash("pvp") -- closed again, so it doesn't redraw through what follows

-- ------------------------------------------------------------------ toxic --
-- A list of its own beside kill on sight, for players on your side: marked the same ways, shared the same way, the
-- green badge, and warnings only on contact (a whisper, an invite, joining your group).
do
  local t = { name = "Jerk Face", state = "toxic", by = "Azujin Rimetusk", added = now, class = "ROGUE", updated = now + 1,
    reason = "ninja looter" }
  local d = S.decodeKos(t.name, t.updated, S.encodeKos(t))
  check(d.state == "toxic" and d.reason == "ninja looter" and d.class == "ROGUE", "a toxic mark comes back whole")
  check(S.kosIndex({ ["jerk face"] = d }).count == 0 and S.kosIndex({ ["jerk face"] = d }, "toxic").count == 1,
    "a toxic mark is no kill-on-sight mark")
  local req = S.decodeRequest(S.encodeRequest(0, {}, {}, {}, {}, { ["jerk face"] = 3 }, { ["a:X@1"] = 4 }))
  check(req.toxic["jerk face"] == 3 and req.tithes["a:X@1"] == 4, "R carries toxic and tithe stamps")
  check(S.decodeRequest(S.encodeRequest(0, {}, {}, {}, {})).toxic ~= nil
    and S.decodeRequest("0~~~~").toxic == nil, "an addon from before toxic marks asks for none")
end
local toxA, toxB = A.ns.ff.toxic, B.ns.ff.toxic
local JERK = { name = "Jerk Face", class = "ROGUE", race = "Orc", level = 60, guid = "Player-1-J", friendly = true }
setTarget(A, JERK)
A.fire("PLAYER_TARGET_CHANGED")
A.slash("toxic - ninja looter")
check(A.db().toxic["jerk face"] and A.db().toxic["jerk face"].state == "toxic" and A.db().toxic["jerk face"].reason == "ninja looter",
  "/ff toxic marks the target")
check(A.db().kos["jerk face"] == nil, "and not kill on sight")
check(said(A, "is now marked toxic"), "and says so")
check(shown(toxA.frames.target), "the green badge shows on the target's portrait")
run(10)
check(B.db().toxic["jerk face"] and B.db().toxic["jerk face"].state == "toxic", "the mark reaches the guild")
check(said(B, "marked") and said(B, "toxic"), "which is told")
setTarget(B, JERK)
B.fire("PLAYER_TARGET_CHANGED")
check(shown(toxB.frames.target), "and shows it on the target")
local before = #B.chat
B.fire("CHAT_MSG_WHISPER", "wanna buy gold?", "Jerk Face")
check(said(B, "is whispering you"), "a whisper from them warns")
B.fire("CHAT_MSG_WHISPER", "hello??", "Jerk Face")
check(#B.chat == before + 1, "once every few minutes")
local _, msg = B.filters.CHAT_MSG_WHISPER(nil, "CHAT_MSG_WHISPER", "wanna buy gold?", "Jerk Face")
check(type(msg) == "string" and msg:find("Toxic", 1, true) and msg:find("wanna buy gold?", 1, true),
  "and the whisper wears the badge")
B.fire("PARTY_INVITE_REQUEST", "Jerk Face")
check(said(B, "invited you to a group"), "an invite from them warns")
A.slash("toxic Grukka Bonesaw - test")
check(said(A, "is in Fantasy Force") and A.db().toxic["grukka bonesaw"] == nil, "a guildmate can't be marked")
A.slash("toxic Rude Dude - spams trade")
run(10)
check(B.db().toxic["rude dude"] and B.db().toxic["rude dude"].reason == "spams trade", "a mark by name reaches the guild")
B.slash("toxic clear jerk face")
check(B.db().toxic["jerk face"].state == "cleared" and not shown(toxB.frames.target), "clearing takes the badge off")
run(10)
check(A.db().toxic["jerk face"].state == "cleared", "the clear reaches the marker")
setTarget(A, nil)
setTarget(B, nil)

-- ------------------------------------------------------------------ tithe --
-- Asks and raid supplies, shared; the farm list worked out from the recipe catalogue and the guild bank; and every
-- item's tooltip saying who it's for.
local TITHE_ITEMS = { [2447] = { name = "Peacebloom", quality = 1, sub = "Herb" },
  [13464] = { name = "Golden Sansam", quality = 1, sub = "Herb" }, [3713] = { name = "Soothing Spices", quality = 1 },
  [8925] = { name = "Crystal Vial", quality = 1 }, [13446] = { name = "Major Healing Potion", quality = 1, sub = "Potion" } }
for _, c in ipairs({ A, B }) do c.opts.items = TITHE_ITEMS end
check(type(A.ns.titheData) == "table" and #A.ns.titheData.recipes > 1000, "the recipe catalogue is loaded")
local TA, TB = A.ns.tithe, B.ns.tithe
check(TA.catalogue().byItem[13446] and TA.catalogue().profsOf[2447].Alchemy, "it knows what potions take, and who uses herbs")
-- the built-in raid supplies are off until their own checks below, so these counts are only what's set here
for _, c in ipairs({ A, B }) do c.ns.titheData.supplies = {} end
do
  local t = { kind = "ask", by = "Grukka Bonesaw", prof = "Alchemy", item = 2447, qty = 40, have = 12, state = "open",
    created = now, note = string.rep("for leveling; ", 20), updated = now + 1 }
  local id = S.titheId("ask", t.by, t.item)
  local body = S.encodeTithe(id, t)
  check(#S.chunk("T", id, t.updated, body) == 1, "a tithe is one message")
  local d = S.decodeTithe(id, t.updated, body)
  check(d.kind == "ask" and d.by == "Grukka Bonesaw" and d.qty == 40 and d.have == 12 and d.prof == "Alchemy"
    and #d.note > 0 and #d.note <= S.NOTE_MAX, "a tithe comes back whole")
  check(S.decodeTithe("a:Someone Else@2447", t.updated, body) == nil, "an ask can't be passed off as someone else's")
end
-- Grukka carries 12 Peacebloom and asks for 40
B.opts.bags = { [0] = { { id = 2447, count = 12 } } }
B.fire("BAG_UPDATE_DELAYED")
run(15)
B.slash("tithe ask 2447 40 - leveling Alchemy")
local askId = S.titheId("ask", "Grukka Bonesaw", 2447)
check(B.db().tithes[askId] and B.db().tithes[askId].have == 12 and B.db().tithes[askId].qty == 40, "/ff tithe ask asks, counting what you hold")
run(10)
check(A.db().tithes[askId] and A.db().tithes[askId].state == "open", "the ask reaches the guild")
-- only officers set raid supplies
B.slash("tithe goal 13446 10")
check(said(B, "only officers"), "a member can't set a raid supply")
A.opts.rankIndex = 1
A.slash("tithe goal 13446 10 - Thursday raid")
local goalId = S.titheId("goal", nil, 13446)
check(A.db().tithes[goalId] and A.db().tithes[goalId].qty == 10, "an officer can")
run(10)
check(B.db().tithes[goalId] and B.db().tithes[goalId].note == "Thursday raid", "the goal reaches the guild")
local plan = TB.plan()
check(plan.farm[13464] and plan.farm[13464].need == 10 and plan.farm[3713].need == 30 and plan.farm[8925].need == 10,
  "the farm list breaks the potions into their reagents")
check(plan.farm[2447] and plan.farm[2447].need == 28 and plan.farm[2447].to[1].name == "Grukka Bonesaw",
  "and adds what asks still need, with who it's for")
-- the tooltip on Peacebloom, anywhere
local tt = A.env.GameTooltip
tt:SetOwner(A.env.UIParent, "ANCHOR_RIGHT")
tt:SetItemByID(2447)
local text = table.concat(tt._lines, "\n")
check(text:find("Tithe", 1, true) and text:find("Saving for", 1, true) and text:find("Grukka Bonesaw", 1, true)
  and text:find("28 more", 1, true), "an item's tooltip says who it's for: " .. text)
tt:SetItemByID(13464)
check(table.concat(tt._lines, "\n"):find("Raid supplies", 1, true), "and which raid supply wants it")
A.slash("tithe tips off")
tt:SetItemByID(2447)
check(not table.concat(tt._lines, "\n"):find("Tithe", 1, true), "/ff tithe tips off hides it")
A.slash("tithe tips on")
-- the tab
A.slash("tithe")
local tv = A.ns.ff.panel.views.Tithe
check(A.ns.ff.panel.current == "Tithe", "/ff tithe opens the Tithe tab")
local rendered, renderErr = pcall(A.ns.ff.ui.render, tv)
check(rendered, "it draws: " .. tostring(renderErr))
local rows = {}
for _, d in ipairs(tv.items) do rows[#rows + 1] = d.header and ("[" .. d.cat .. "]") or d.name end
-- (Grukka has no professions here, so the ask names none)
check(table.concat(rows, ",") == "[Grukka Bonesaw],Peacebloom", "Saving for lists the asks: " .. table.concat(rows, ","))
check(tv.detail.top and tv.detail.top.name == "Peacebloom", "and the first is picked")
tv.master = tv.FARM
A.ns.ff.ui.render(tv)
local farm = {}
for _, d in ipairs(tv.items) do if not d.header then farm[#farm + 1] = d.name end end
table.sort(farm)
check(table.concat(farm, ",") == "Crystal Vial,Golden Sansam,Peacebloom,Soothing Spices", "the Farm list: " .. table.concat(farm, ","))
-- For you: with Herbalism 265, the herbs the guild needs that Azujin can pick (Golden Sansam takes 260), most first
A.db().characters["Azujin Rimetusk"].professions = { { name = "Herbalism", skill = 265, max = 300 } }
TA.changed()
local fy = TA.forYou()
check(#fy == 2 and fy[1].item == 2447 and fy[1].need == 28 and fy[1].to == "Grukka Bonesaw" and fy[2].item == 13464
  and fy[2].need == 10 and fy[2].group == "Herbalism", "For you offers what Azujin can pick: " .. FakeGame.serialize(fy))
check(fy[2].why:find("Herbalism 265, it takes 260", 1, true), "saying why: " .. fy[2].why)
tv.master = tv.FOR
A.ns.ff.ui.render(tv)
local fyRows = {}
for _, d in ipairs(tv.items) do fyRows[#fyRows + 1] = d.header and ("[" .. d.cat .. "]") or d.name end
check(table.concat(fyRows, ",") == "[Herbalism],Peacebloom,Golden Sansam" and tv.detail.top
  and tv.detail.top.name == "Peacebloom", "the For you list draws, under Herbalism, most needed first: "
  .. table.concat(fyRows, ",") .. " / " .. tostring(tv.detail.top and tv.detail.top.name))
-- a name never runs under the text on its right: it's given the room left of it (the game ends it in "...")
do
  local function fits(r)
    local _, _, _, ix = r.icon:GetPoint(1)
    local rightW = math.min(r.right:GetStringWidth(), r.right._w or math.huge)
    return ix + 22 + r.label._w + (rightW > 0 and rightW + 10 or 0) <= r:GetWidth() - 4 + 0.5, ix, r.label._w, rightW, r:GetWidth()
  end
  local row = tv.rows[2]
  row.right:SetText(string.rep("needed by everyone ", 6))
  A.ns.ff.ui.fitRow(tv, row)
  local ok, ix, lw, rw, w = fits(row)
  check(ok and lw >= 110 and row.right._w and row.label._wrap == false and row.right._wrap == false,
    "a long right side is cut, leaving the name its least: " .. table.concat({ ix, lw, rw, w }, " "))
  A.ns.ff.ui.render(tv)
  for _, r in ipairs(tv.rows) do
    if r._shown and r.data then
      local ok2, a, b, c, d = fits(r)
      check(ok2, "every row fits: " .. table.concat({ a, b, c, d }, " ") .. " " .. tostring(r.label._text))
    end
  end
end
A.db().characters["Azujin Rimetusk"].professions = { { name = "Herbalism", skill = 255, max = 300 } }
TA.changed()
check(#TA.forYou() == 1, "Golden Sansam drops out below its skill")
A.db().characters["Azujin Rimetusk"].professions = nil
TA.changed()
check(#TA.forYou() == 0, "and nothing without professions")
-- Bags and bank: what you carry and what your bank holds (as of your last visit), side by side
A.db().personal["Azujin Rimetusk"].bank = { { id = 2447, count = 40 } }
tv.master = tv.BAGS
A.ns.ff.ui.render(tv)
local bagRow
for _, d in ipairs(tv.items) do if d.item == 2447 then bagRow = d end end
check(bagRow and bagRow.need == 40 and tostring(bagRow.where):find("bank 40", 1, true),
  "Bags and bank counts your bank: " .. tostring(bagRow and bagRow.where))
check(tv.detail.top and tostring(tv.detail.top.sub):find("your bank 40", 1, true), "and the item's detail says so")
A.db().personal["Azujin Rimetusk"].bank = nil
A.slash("tithe")

-- ---------------------------------------------------------- tithes by mail --
-- At a mailbox, Tithes to send lists what Azujin carries for each guildmate and mails it, exact counts. Mira is
-- the bank alt (her bags hold 4 Golden Sansam); nobody knows the potion, so its reagents go to her too.
A.db().bank = { source = "alt", by = "Mira Dawnfeather", updated = now,
  tabs = { { name = "Bags", items = { { id = 13464, count = 4 } } } } }
TA.changed()
A.opts.bags = { [0] = { { id = 2447, count = 20 }, { id = 2447, count = 20 }, { id = 13464, count = 15 },
  { id = 13446, count = 3 } } }
A.fire("BAG_UPDATE_DELAYED")
run(15)
check(not shown(TA.mailPanel), "Tithes to send waits for a mailbox")
A.openMail()
run(1)
local mp = TA.mailPanel
check(shown(mp), "Tithes to send opens beside the mailbox")
local box = TA.outbox()
check(#box == 2 and box[1].name == "Grukka Bonesaw" and #box[1].items == 1 and box[1].items[1].item == 2447
  and box[1].items[1].n == 28, "Grukka gets the 28 Peacebloom he still wants")
check(box[2].name == "Mira Dawnfeather" and box[2].items[1].item == 13464 and box[2].items[1].n == 6
  and box[2].items[2].item == 13446 and box[2].items[2].n == 3,
  "the bank alt gets the potions' Golden Sansam less the bank's own, and the potions")
check(mp.rows[1].name._text:find("Grukka Bonesaw", 1, true) and shown(mp.rows[1].slots[1]), "a row per guildmate, with the items")
-- Send: one stack whole and 8 split off the other
FakeGame.click(A, mp.rows[1].send)
run(2)
local m = A.mail.sent[1]
check(m and m.to == "Grukka Bonesaw" and #m.items == 2 and m.items[1].count + m.items[2].count == 28,
  "Send mails exactly what's wanted: " .. FakeGame.serialize(m and m.items))
check(m.subject == "Tithe: Peacebloom" and m.body:find("28 Peacebloom: your ask", 1, true), "saying what for: " .. tostring(m.body))
check(said(A, "sent Grukka Bonesaw 28"), "chat says it went")
check(TA.liveBags()[2447].count == 12, "it leaves the bags")
check(TA.onWay("Grukka Bonesaw", 2447, A.db().tithes[askId]) == 28, "and counts as on its way")
box = TA.outbox()
check(#box == 1 and box[1].name == "Mira Dawnfeather", "so Grukka isn't offered more")
-- click the potions off, then Send all
local potion
for _, b in ipairs(mp.rows[1].slots) do if b.entry and b.entry.item == 13446 then potion = b end end
FakeGame.click(A, potion)
check(TA.outbox()[1].items[2].skip and potion._alpha < 1, "an item clicked off is greyed")
FakeGame.click(A, mp.sendAll)
run(5)
m = A.mail.sent[2]
check(m and m.to == "Mira Dawnfeather" and #m.items == 1 and m.items[1].id == 13464 and m.items[1].count == 6,
  "Send all sends the rest, leaving out what was clicked off: " .. FakeGame.serialize(m and m.items))
check(#A.mail.sent == 2 and mp.status._text == "Sent 1 mail.", "once each: " .. tostring(mp.status._text))
check(TA.liveBags()[13446].count == 3, "the potions stayed")
-- a mail the game refuses: said, and nothing counted
FakeGame.click(A, potion)
A.mailFails = true
FakeGame.click(A, mp.rows[1].send)
run(2)
check(mp.status._text:find("Not sent", 1, true) and TA.onWay("Mira Dawnfeather", 13446) == 0, "a failed mail says so")
A.mailFails = nil
A.mail.attach = {}
-- no answer from the game at all: counted as on its way while it decides; the form still holding the items after
-- the wait means it didn't go, so it says so, takes the count back, and Send works again
local realSend, realClick = A.env.SendMail, A.env.ClickSendMailItemButton
A.env.SendMail = function() end
FakeGame.click(A, mp.rows[1].send)
run(2)
check(TA.sending and TA.onWay("Mira Dawnfeather", 13446) == 3, "counted as on its way while the game decides")
run(TA.ANSWER_WAIT + 1)
check(not TA.sending and mp.status._text:find("didn't send", 1, true) and TA.onWay("Mira Dawnfeather", 13446) == 0,
  "no answer: it says so and takes the count back: " .. tostring(mp.status._text))
A.env.SendMail = realSend
A.mail.attach = {}
-- nothing went into the form: nothing sent, nothing counted
A.env.ClickSendMailItemButton = function(i, clear)
  if not clear then A.cursor = nil return end
  return realClick(i, clear)
end
FakeGame.click(A, mp.rows[1].send)
run(2)
check(#A.mail.sent == 2 and mp.status._text:find("nothing went into the mail", 1, true)
  and TA.onWay("Mira Dawnfeather", 13446) == 0, "an attachment that didn't land isn't sent or counted: " .. tostring(mp.status._text))
A.env.ClickSendMailItemButton = realClick
-- the mailbox closed before the game's answer: the mail still counts, so it isn't offered again
FakeGame.click(A, mp.rows[1].send)
run(0.35)
A.closeMail()
run(1)
check(#A.mail.sent == 3 and TA.onWay("Mira Dawnfeather", 13446) == 3, "closing before the answer still counts it")
A.openMail()
run(1)
A.closeMail()
check(not shown(mp), "it closes with the mailbox")
A.opts.bags = nil
A.db().bank = nil
TA.changed()

A.slash("tithe")
-- done
B.slash("tithe done 2447")
check(B.db().tithes[askId].state == "done", "/ff tithe done closes your ask")
run(10)
check(A.db().tithes[askId].state == "done" and TA.plan().asks[2447] == nil, "and it's off everyone's list")
-- built-in raid supplies: there from the start, until an officer changes or closes one, and a close stays
for _, c in ipairs({ A, B }) do c.ns.titheData.supplies = { { 13457, 40, "Molten Core" } } end
local fireId = S.titheId("goal", nil, 13457)
local builtIn
for _, g in ipairs(TB.open("goal")) do if g.id == fireId then builtIn = g.t end end
check(builtIn and builtIn.qty == 40 and builtIn.builtin and builtIn.note == "Molten Core" and B.db().tithes[fireId] == nil,
  "a built-in raid supply is open from the start, with no record")
check(TB.plan().goals[fireId] and TB.plan().goals[fireId].left == 40, "and counts like any goal")
check(not TB.close(fireId, "done"), "a member can't close it")
check(TA.close(fireId, "done") and A.db().tithes[fireId].state == "done" and A.db().tithes[fireId].by == "Azujin Rimetusk",
  "an officer can, as the guild's own record")
run(10)
local stillOpen = false
for _, g in ipairs(TB.open("goal")) do if g.id == fireId then stillOpen = true end end
check(B.db().tithes[fireId] and B.db().tithes[fireId].state == "done" and not stillOpen, "the close reaches the guild")
S.pruneTithes(B.db().tithes, now + 30 * 86400)
check(B.db().tithes[fireId] and B.db().tithes[fireId].state == "done", "and stays closed past the usual week")
local oldClose = { kind = "goal", by = "Grukka Bonesaw", item = 13457, qty = 40, have = 0, state = "done", created = now - 40 * 86400,
  updated = now - 40 * 86400 }
check(S.storeTithe({}, fireId, oldClose, now), "an old close of one still reaches a guildmate who never had it")
TA.goal(13457, 60)
run(10)
check(TB.get(fireId).state == "open" and TB.get(fireId).qty == 60, "an officer's own count opens it again, shared")
-- a guildmate logging in late gets them all
local L = mk("Late Lurker", "PRIEST", "Player-1-L2")
L.fire("PLAYER_LOGIN")
L.fire("GUILD_ROSTER_UPDATE")
run(120)
check(L.db().tithes[goalId] and L.db().tithes[goalId].state == "open", "a late login gets the raid supplies")
check(L.db().toxic["rude dude"] and L.db().toxic["rude dude"].state == "toxic", "and the toxic marks")
-- with the real built-in list (TitheData.lua's, from Forever's raids): every supply is a goal the plan works out
local TL = L.ns.tithe
local nSupplies, nGoals, nFarm = #L.ns.titheData.supplies, 0, 0
for _ in pairs(TL.plan().goals) do nGoals = nGoals + 1 end
for _, f in pairs(TL.plan().farm) do if f.left > 0 then nFarm = nFarm + 1 end end
check(nSupplies >= 20 and nGoals >= nSupplies and nFarm >= 20, "the built-in raid supplies fill the plan: " .. nSupplies
  .. " supplies, " .. nGoals .. " goals, " .. nFarm .. " to farm")
L.slash("tithe")
local lv = L.ns.ff.panel.views.Tithe
lv.master = lv.GOALS
local drew, drawErr = pcall(L.ns.ff.ui.render, lv)
check(drew and #lv.items > nSupplies, "and the Raid supplies list draws them: " .. tostring(drawErr))
