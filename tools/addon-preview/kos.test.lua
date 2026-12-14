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

-- Puts a player in a client's "target" unit (nil: no target).
local function setTarget(c, t)
  local env = c.env
  c.base = c.base or { UnitName = env.UnitName, UnitClass = env.UnitClass, UnitRace = env.UnitRace,
    UnitLevel = env.UnitLevel, GetGuildInfo = env.GetGuildInfo, UnitGUID = env.UnitGUID }
  local base = c.base
  local function is(u) return t ~= nil and u == "target" end
  env.UnitExists = function(u) return u == "player" or is(u) end
  env.UnitIsPlayer = function(u) return u == "player" or is(u) end
  env.UnitIsUnit = function(a, b) return a == b end
  env.UnitCanAttack = function(_, u) return is(u) end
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
check(A.db().kos["itz shifty"].state == "kos" and not shown(markButton) and shown(kosA.frames.target),
  "clicking it marks them: the button goes, the badge shows")
A.slash("kos clear")
check(A.db().kos["itz shifty"].state == "cleared" and shown(markButton) and not shown(kosA.frames.target),
  "cleared: the button is back")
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
check(A.ns.ff.panel.current == "Kos", "/ff kos without a target opens the PvP tab")
check(A.ns.ff.panel.tabs[4].Text and A.ns.ff.panel.tabs[4].Text._text == "PvP" or A.ns.ff.panel.tabs[4]._text == "PvP", "labelled PvP")
A.slash("guild") A.slash("pvp")
check(A.ns.ff.panel.current == "Kos", "/ff pvp opens it too")
local names = {}
for _, d in ipairs(view.items) do names[#names + 1] = d.header or (d.mark and d.mark.name) or (d.attacker and d.attacker.name) end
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
FakeGame.click(A, tabs[4])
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
