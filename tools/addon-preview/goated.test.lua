-- GOATED, the guild's marks for quality players outside it, on pretend clients (run by kos.test.ts). Two guildmates:
-- every addon message one sends reaches the other. And what toxic marks share with them: the badges and the nearby alert.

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
  { name = "Azujin Rimetusk", class = "SHAMAN", level = 33, online = true, rank = "Member", rankIndex = 3 },
  { name = "Kettle Black", class = "WARRIOR", level = 40, online = true, rank = "Member", rankIndex = 3 },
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
  -- the players the game shows, by unit token (target, mouseover, party1, nameplate1 ...)
  c.units = {}
  local base = { UnitName = env.UnitName, UnitClass = env.UnitClass, UnitRace = env.UnitRace,
    UnitLevel = env.UnitLevel, GetGuildInfo = env.GetGuildInfo }
  env.UnitExists = function(u) return u == "player" or c.units[u] ~= nil end
  env.UnitIsPlayer = function(u) return u == "player" or c.units[u] ~= nil end
  env.UnitIsUnit = function(a, b) return a == b end
  env.UnitCanAttack = function() return false end
  env.UnitName = function(u) if c.units[u] then return c.units[u].name end return base.UnitName(u) end
  env.UnitClass = function(u) local t = c.units[u] if t then return t.class, t.class end return base.UnitClass(u) end
  env.UnitRace = function(u) local t = c.units[u] if t then return t.race, t.race end return base.UnitRace(u) end
  env.UnitLevel = function(u) if c.units[u] then return c.units[u].level end return base.UnitLevel(u) end
  env.GetGuildInfo = function(u) if c.units[u] then return c.units[u].guild end return base.GetGuildInfo(u) end
  env.UnitGUID = function(u) if u == "player" then return guid end return c.units[u] and c.units[u].guid end
  env.TargetFrame = env.CreateFrame("Frame", "TargetFrame", env.UIParent)
  env.TargetFrame.portrait = env.TargetFrame:CreateTexture(nil, "ARTWORK")
  c.files = {}
  -- its handle is its place in the list
  env.PlaySoundFile = function(path, channel) c.files[#c.files + 1] = { path = path, channel = channel } return true, #c.files end
  c.stops = {}
  env.StopSound = function(handle, ms) c.stops[#c.stops + 1] = { handle = handle, ms = ms } end
  clients[#clients + 1] = c
  return c
end

local function setTarget(c, t)
  c.units.target = t
  c.fire("PLAYER_TARGET_CHANGED")
end

local function said(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end

local function count(c, text)
  local n = 0
  for _, m in ipairs(c.chat) do
    if tostring(m):find(text, 1, true) then n = n + 1 end
  end
  return n
end

local function shown(f) return f and f._shown and true or false end

local A = mk("Azujin Rimetusk", "SHAMAN", "Player-1-A")
local B = mk("Kettle Black", "WARRIOR", "Player-1-B")
for _, c in ipairs(clients) do
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(30)

local GOAT = "Interface\\AddOns\\FantasyForce\\Media\\Goat"
local BLEAT = "Interface\\AddOns\\FantasyForce\\Media\\Goat.ogg"
local S = A.ns.Sync
local goatA, goatB = A.ns.ff.goat, B.ns.ff.goat
local PIP = { name = "Pip Swiftwind", class = "PRIEST", race = "Gnome", level = 60, guid = "Player-1-P" }

-- ------------------------------------------------------------ the format --
do
  local k = { name = "Pip Swiftwind", state = "goated", by = "Kettle Black", added = now, class = "PRIEST",
    race = "Gnome", level = 60, guid = "Player-1-P", reason = string.rep("healed; ~|x ", 30), updated = now + 5 }
  local msgs = S.chunk("G", k.name, k.updated, S.encodeKos(k))
  check(#msgs == 1 and #msgs[1] <= 255, "a goat mark is one message")
  local d = S.decodeKos(k.name, k.updated, S.encodeKos(k))
  check(d.state == "goated" and d.by == "Kettle Black" and d.class == "PRIEST" and #d.reason > 0, "and comes back whole")
  check(S.decodeRequest("0~~~~~~").goated == nil, "an addon from before GOATED asks for none")
  check(S.decodeRequest(S.encodeRequest(0, {}, {}, {}, {}, {}, {}, { ["pip swiftwind"] = 7 })).goated["pip swiftwind"] == 7,
    "R carries goat stamps")
end

-- ------------------------------------------------------------ the command --
B.slash("goat Pip Swiftwind - healed us through BRD")
local k = B.db().goated["pip swiftwind"]
check(k and k.state == "goated" and k.by == "Kettle Black" and k.reason == "healed us through BRD",
  "/ff goat Name - reason marks, with who and why")
check(said(B, "Pip Swiftwind is now GOATED for the guild"), "the marker is told")
run(10)
local ka = A.db().goated["pip swiftwind"]
check(ka and ka.state == "goated" and ka.by == "Kettle Black" and ka.reason == "healed us through BRD", "shared with the guild")
check(said(A, "Kettle Black marked Pip Swiftwind GOATED: healed us through BRD"), "which says so")
check(A.db().kos["pip swiftwind"] == nil and A.db().toxic["pip swiftwind"] == nil, "it's a list of its own")

-- ------------------------------------------------------------- nearby: target --
setTarget(A, PIP)
check(said(A, "Pip Swiftwind is GOATED: healed us through BRD (Kettle Black)."), "targeting them says so")
check(said(A, "|T" .. GOAT .. ":14:14|t"), "with the goat")
check(#A.files == 1 and A.files[1].path == BLEAT and A.files[1].channel == "SFX", "and bleats, on the effects channel")
check(shown(goatA.frames.target) and goatA.frames.target.icon._texture == GOAT, "the goat is on the portrait")
rawset(A.tooltip, "GetUnit", function() return "Pip Swiftwind", "target" end)
A.ttPost(A.tooltip)
check(FakeGame.serialize(A.tooltip._lines or {}):find("GOATED: healed us through BRD (Kettle Black)", 1, true),
  "the tooltip says so")
check(#A.files == 1, "once")
setTarget(A, nil)
check(not shown(goatA.frames.target), "no target, no goat")

-- ------------------------------------------------------------ once an hour --
now = now + 3500
setTarget(A, PIP)
check(#A.files == 1 and count(A, "is GOATED:") == 1, "not again within the hour")
do
  -- /reload: a new client on the same saved data
  local A2 = mk("Azujin Rimetusk", "SHAMAN", "Player-1-A", { db = A.db(), sendAddon = function() return 0 end })
  clients[#clients] = nil
  A2.fire("PLAYER_LOGIN")
  setTarget(A2, PIP)
  check(#A2.files == 0, "nor after a /reload")
  now = now + 200
  setTarget(A2, PIP)
  check(#A2.files == 1, "an hour on, it bleats again")
end

-- ------------------------------------------------------------ other ways near --
local function fresh() now = now + 3601 A.files = {} setTarget(A, nil) end

fresh()
A.units.mouseover = PIP
A.fire("UPDATE_MOUSEOVER_UNIT")
check(#A.files == 1, "mouseover")
A.units.mouseover = nil

fresh()
local plate = A.env.CreateFrame("Frame", nil, A.env.UIParent)
plate.namePlateUnitToken = "nameplate1"
A.env.C_NamePlate = { GetNamePlateForUnit = function(u) if u == "nameplate1" then return plate end end,
  GetNamePlates = function() return { plate } end }
A.units.nameplate1 = PIP
A.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
check(#A.files == 1, "a nameplate")
check(shown(goatA.plates[plate]), "wearing the goat")
A.units.nameplate1 = nil
A.fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")

fresh()
A.units.party1 = PIP
A.fire("GROUP_ROSTER_UPDATE")
run(5)
check(#A.files == 1, "joining your group")
A.units.party1 = nil
A.fire("GROUP_ROSTER_UPDATE")
run(5)

-- the combat log: a spell of theirs, by GUID, then (a mark typed by name) by name
local function log(c, guid, name, flags)
  c.env.CombatLogGetCurrentEventInfo = function()
    return 0, "SPELL_HEAL", false, guid, name, flags or 0x512, 0, "Player-1-A", "Azujin Rimetusk", 0x511
  end
  c.fire("COMBAT_LOG_EVENT_UNFILTERED")
end
fresh()
check(A.db().goated["pip swiftwind"].guid == "Player-1-P", "meeting them added what the game says of them")
log(A, "Player-1-Z", "Nobody Special")
check(#A.files == 0, "a stranger's spell is nothing")
log(A, "Player-1-P", "Pip Swiftwind")
log(A, "Player-1-P", "Pip Swiftwind")
check(#A.files == 1, "their spell in the combat log, once")
A.slash("goat Nan Quill - tanked a whole Stratholme run")
fresh()
log(A, "Player-1-N", "Nan Quill-Firemaw")
check(#A.files == 1, "a mark typed by name is found by the log's name, realm or not")
fresh()
log(A, "Creature-1-N", "Nan Quill", 0xa48)
check(#A.files == 0, "a creature of that name is nobody")

-- ---------------------------------------- staying in the same group: no repeat bleats --
-- The Director, 18 Dec: "we shouldn't play goat sound if you're in the same group with someone every 30 minutes"
-- Once announced in your party or raid, staying continuously in the same group suppresses repeat Goat.ogg plays and
-- chat lines even past the hourly cooldown (including across party->raid conversion and /reload); leaving and meeting
-- them again after the cooldown resumes normal alerting.
do
  local function poke(c, u)
    setTarget(c, u)
    setTarget(c, nil)
    c.units.mouseover = u
    c.fire("UPDATE_MOUSEOVER_UNIT")
    c.units.mouseover = nil
    log(c, u.guid, u.name)
    c.fire("GROUP_ROSTER_UPDATE")
    run(5)
  end

  fresh()
  local linesBefore = count(A, "is GOATED:")
  A.units.party1 = PIP
  A.fire("GROUP_ROSTER_UPDATE")
  run(5)
  check(#A.files == 1 and count(A, "is GOATED:") == linesBefore + 1, "joining party with GOATED player alerts once")

  -- 35 minutes later, still in the same party: roster/target/mouseover/combat -> zero extra alerts
  A.files = {}
  now = now + 35 * 60
  A.units.party2 = { name = "Kettle Black", class = "WARRIOR", level = 40, guid = "Player-1-B" }
  poke(A, PIP)
  check(#A.files == 0 and count(A, "is GOATED:") == linesBefore + 1, "35 min in same party: no repeat bleat or line")

  -- 90 minutes total in the same party (past the 60-min cooldown!): still zero extra alerts
  now = now + 55 * 60
  poke(A, PIP)
  check(#A.files == 0 and count(A, "is GOATED:") == linesBefore + 1, "90 min in same party: still no repeat bleat or line")

  -- party -> raid conversion, then 70 more minutes in the same raid: still zero extra alerts
  A.units.party1, A.units.party2 = nil, nil
  A.units.raid7 = PIP
  A.env.IsInRaid = function() return true end
  A.env.GetNumGroupMembers = function() return 20 end
  A.fire("GROUP_ROSTER_UPDATE")
  run(5)
  check(#A.files == 0 and count(A, "is GOATED:") == linesBefore + 1, "converting party to raid: no repeat bleat")
  now = now + 70 * 60
  poke(A, PIP)
  check(#A.files == 0 and count(A, "is GOATED:") == linesBefore + 1, "70 min more in same raid: still no repeat bleat")

  -- /reload mid-raid (after >2.5 hours in the same raid): stays quiet on reload and 75 min later!
  A.fire("PLAYER_LOGOUT")
  do
    local R = mk("Azujin Rimetusk", "SHAMAN", "Player-1-A", { db = A.db(), sendAddon = function() return 0 end })
    clients[#clients] = nil
    R.units.raid7 = PIP
    R.env.IsInRaid = function() return true end
    R.env.GetNumGroupMembers = function() return 20 end
    R.fire("PLAYER_LOGIN")
    R.fire("GROUP_ROSTER_UPDATE")
    run(5)
    check(#R.files == 0 and count(R, "is GOATED:") == 0, "/reload mid-raid: no bleat on login")
    now = now + 75 * 60
    poke(R, PIP)
    check(#R.files == 0 and count(R, "is GOATED:") == 0, "75 min after /reload in same raid: still no bleat")
  end

  -- leave the group -> short wait (within cooldown) stays quiet; past cooldown + re-group alerts once again
  A.units.raid7 = nil
  A.env.IsInRaid = function() return false end
  A.env.GetNumGroupMembers = function() return 0 end
  A.fire("GROUP_ROSTER_UPDATE")
  run(5)
  now = now + 5 * 60
  setTarget(A, PIP)
  setTarget(A, nil)
  check(#A.files == 0, "right after leaving group: still within cooldown, no bleat")

  now = now + 3601
  A.units.party1 = PIP
  A.fire("GROUP_ROSTER_UPDATE")
  run(5)
  check(#A.files == 1 and count(A, "is GOATED:") == linesBefore + 2, "after leaving + cooldown + re-grouping: alerts once again")

  -- staying 70 min in the new party stays quiet again
  A.files = {}
  now = now + 70 * 60
  poke(A, PIP)
  check(#A.files == 0 and count(A, "is GOATED:") == linesBefore + 2, "70 min in new party: suppressed again")

  -- marking a current groupmate GOATED mid-run: no bleat at marking, and no bleat 70 min later in same group
  local SOL = { name = "Sol Vane", class = "PALADIN", race = "Human", level = 60, guid = "Player-1-S" }
  A.units.party1 = SOL
  A.fire("GROUP_ROSTER_UPDATE")
  run(5)
  setTarget(A, SOL)
  A.files = {}
  A.slash("goat clutch LoH")
  check(#A.files == 0, "no bleat at own marking of groupmate")
  now = now + 70 * 60
  poke(A, SOL)
  check(#A.files == 0, "groupmate marked mid-run stays quiet 70 min later in same group")
  A.slash("goat clear Sol Vane")

  -- clean up group state
  A.units.party1 = nil
  A.env.IsInRaid = nil
  A.env.GetNumGroupMembers = nil
  A.fire("GROUP_ROSTER_UPDATE")
  run(5)
end

-- ------------------------------------------------------------ marking your target --
local QUIN = { name = "Quin Ash", class = "MAGE", race = "Human", level = 55, guid = "Player-1-Q" }
setTarget(A, QUIN)
local lines = #A.chat
A.files = {}
A.slash("goat")
check(A.db().goated["quin ash"].class == "MAGE" and said(A, "is now GOATED", lines), "/ff goat marks your target")
check(#A.files == 0 and not said(A, "Quin Ash is GOATED", lines + 1), "no bleat at your own marking")
A.slash("goated - carried the flag")
check(A.db().goated["quin ash"].reason == "carried the flag", "/ff goated too, and adds the reason")

-- With a player targeted, what's typed is the reason, dash or not, for all three commands.
A.slash("goat healed us")
check(A.db().goated["quin ash"].reason == "healed us" and not A.db().goated["healed us"], "/ff goat <reason> is for your target")
A.slash("goat healed us through BRD, and kept smiling")
check(A.db().goated["quin ash"].reason == "healed us through BRD, and kept smiling", "however long")
A.slash("goat a great healer - very kind")
check(A.db().goated["quin ash"].reason == "a great healer - very kind", "with a dash of its own")
A.slash("toxic ninja looter")
check(A.db().toxic["quin ash"].reason == "ninja looter" and not A.db().toxic["ninja looter"], "/ff toxic <reason> too")
A.slash("toxic clear")
-- an older version took a reason for a name; that mark, cleared or not, doesn't make the words a name now
for _, state in ipairs({ "cleared", "goated" }) do
  for _, words in ipairs({ "goated tour guide", "healed us" }) do
    A.db().goated[words] = { name = "Goated Tour Guide", by = "Grukka", state = state, reason = "", added = 5, updated = 5 }
    A.slash("goat " .. words)
    check(A.db().goated["quin ash"].reason == words, "/ff goat " .. words .. " is for your target: " .. state)
    A.slash("toxic " .. words)
    check(A.db().toxic["quin ash"].reason == words, "/ff toxic " .. words .. " too: " .. state)
    A.db().goated[words] = nil
  end
end
A.slash("toxic clear")
-- marked with no reason: how to add one, with no name to type while they're your target
A.slash("goat clear")
lines = #A.chat
A.slash("goat")
check(said(A, "Add why: /ff goat <reason>", lines), "the hint needs no name for your target")
A.slash("goat a great healer - very kind")
-- a name still names someone: "Name - reason", the target's own name, or a player the addon knows
A.slash("goat Sol Reyes - patient tank")
check(A.db().goated["sol reyes"].reason == "patient tank", "Name - reason marks someone else with a target up")
A.slash("goat quin ash")
check(A.db().goated["quin ash"].reason == "a great healer - very kind" and said(A, "was already GOATED"),
  "the target's own name isn't a reason")
A.slash("goat pip swiftwind")
check(A.db().goated["quin ash"].reason == "a great healer - very kind", "nor is the name of someone marked")
lines = #A.chat
A.slash("goat Mira Dawnfeather")
check(A.db().goated["quin ash"].reason == "a great healer - very kind" and said(A, "Mira is in Fantasy Force already.", lines),
  "nor a guildmate's")
-- no player targeted: a sentence is nobody's name
setTarget(A, nil)
lines = #A.chat
A.slash("goat healed us through BRD")
A.slash("toxic stole all the loot")
A.slash("kos ganks at the crossroads")
check(not A.db().goated["healed us through brd"] and not A.db().toxic["stole all the loot"]
  and not A.db().kos["ganks at the crossroads"], "a sentence with no target marks nobody")
check(said(A, "target a player, then type /ff goat <reason>.", lines) and said(A, "then type /ff toxic <reason>.", lines)
  and said(A, "then type /ff kos <reason>.", lines), "and says how, with no name to fill in")
-- a creature, or you, targeted: says so
setTarget(A, { name = "Innkeeper Grosk", level = 30 })
local isPlayer = A.env.UnitIsPlayer
A.env.UnitIsPlayer = function(u) return u == "player" end
lines = #A.chat
A.slash("goat healed us through BRD")
A.env.UnitIsPlayer = isPlayer
check(said(A, "your target isn't a player. Target a player, then type /ff goat <reason>.", lines), "a creature can't be marked")
setTarget(A, { name = "Azujin Rimetusk", class = "SHAMAN", guid = "Player-1-A" })
lines = #A.chat
A.slash("goat healed us through BRD")
check(said(A, "Azujin is in Fantasy Force already.", lines + 1) and not A.db().goated["azujin rimetusk"], "nor can you")
setTarget(A, nil)

-- ------------------------------------------------------------ guildmates refused --
setTarget(A, { name = "Mira Dawnfeather", guild = "Fantasy Force", class = "PRIEST", level = 50, guid = "Player-1-M" })
lines = #A.chat
A.slash("goat")
check(not A.db().goated["mira dawnfeather"] and said(A, "Mira is in Fantasy Force already.", lines), "a guildmate is refused")
setTarget(A, nil)
A.slash("goat Kettle Black - nice")
check(not A.db().goated["kettle black"] and said(A, "Kettle is in Fantasy Force already."), "by name too")
A.slash("goat Azujin Rimetusk")
check(not A.db().goated["azujin rimetusk"] and said(A, "Azujin is in Fantasy Force already."), "and yourself")

-- ------------------------------------------------------------ both marks --
A.slash("toxic Pip Swiftwind - took the loot")
check(A.db().toxic["pip swiftwind"].state == "toxic" and A.db().goated["pip swiftwind"].state == "goated",
  "a player may be both")
setTarget(A, PIP)
check(shown(goatA.frames.target) and shown(A.ns.ff.toxic.frames.target), "with both badges")
A.slash("marked")
local view = A.ns.ff.views.Kos
local function names()
  local out = {}
  for _, d in ipairs(view.items) do
    out[#out + 1] = d.header and ("[" .. tostring(d.cat) .. "]") or (d.mark or d.attacker or d.toxic or d.goat).name
  end
  return table.concat(out, ",")
end
local function rowOf(name, kind)
  for _, r in ipairs(view.rows) do
    local d = r._shown and r.data
    if d and d[kind] and d[kind].name == name then return r end
  end
  error("no " .. kind .. " row for " .. name .. ": " .. names(), 2)
end
local function pane()
  local d = view.detail
  local out = {}
  if d.name._shown then out[#out + 1] = d.name._text end
  for _, l in ipairs(d.lines) do
    if l.text._shown then out[#out + 1] = l.text._text end
  end
  return table.concat(out, "\n")
end
check(names():find("[Toxic],Pip Swiftwind,[GOATED],", 1, true), "a GOATED list beside toxic: " .. names())
FakeGame.click(A, rowOf("Pip Swiftwind", "goat"))
local text = pane()
check(text:find("GOATED", 1, true) and text:find("Marked by Kettle Black", 1, true) and text:find("Toxic", 1, true)
  and text:find("Marked by Azujin Rimetusk", 1, true) and text:find("took the loot", 1, true),
  "the pane shows both marks, each with who:\n" .. text)
check(view.reasonBox:GetText() == "healed us through BRD", "the reason box holds the goat's")
view.reasonBox:SetFocus()
view.reasonBox:SetText("healed two raids")
view.reasonBox._scripts.OnEnterPressed(view.reasonBox)
check(A.db().goated["pip swiftwind"].reason == "healed two raids" and A.db().goated["pip swiftwind"].by == "Kettle Black",
  "Enter saves it, keeping who marked")
FakeGame.click(A, rowOf("Pip Swiftwind", "toxic"))
text = pane()
check(text:find("GOATED", 1, true) and text:find("healed two raids", 1, true), "from the toxic row too:\n" .. text)
FakeGame.click(A, rowOf("Pip Swiftwind", "goat"))
local clear
for _, l in ipairs(view.detail.lines) do
  if l.button and l.button._shown and l.button.spec and l.button.spec.label == "Clear" then clear = l.button end
end
check(clear, "Clear in the pane")
FakeGame.click(A, clear)
check(A.db().goated["pip swiftwind"].state == "cleared" and A.db().toxic["pip swiftwind"].state == "toxic",
  "clears the goat alone")
run(10)
check(B.db().goated["pip swiftwind"].state == "cleared", "for the guild")

-- the header's goat icon filters the list and marks nobody; the key binding marks
setTarget(A, { name = "Bo Reed", class = "ROGUE", level = 20, guid = "Player-1-O" })
check(view.goatButton, "a goat button in the header")
FakeGame.click(A, view.goatButton)
check(not A.db().goated["bo reed"], "the header icon marks nobody")
for _, d in ipairs(view.items) do check(not d.toxic and not d.mark, "only GOATED listed: " .. names()) end
FakeGame.click(A, view.goatButton)
A.env.FantasyForce_MarkGoated()
check(A.db().goated["bo reed"] and A.db().goated["bo reed"].state == "goated", "the key marks the target")

-- anyone may clear
run(10)
B.slash("goat clear Bo Reed")
check(B.db().goated["bo reed"].state == "cleared", "anyone may clear")

-- ------------------------------------------------------------ the switch --
A.slash("options")
local o = A.ns.ff.panel.options
check(o.goatAlerts and o.goatAlerts:GetChecked(), "a GOATED alerts switch, on")
FakeGame.click(A, o.goatAlerts)
check(A.db().goatAlerts == false, "off")
fresh()
lines = #A.chat
setTarget(A, QUIN)
check(#A.files == 0 and not said(A, "is GOATED", lines), "off: no bleat, no line")
check(shown(goatA.frames.target), "the badge stays")
FakeGame.click(A, o.goatAlerts)
setTarget(A, QUIN)
check(#A.files == 1, "and on again")

-- ------------------------------------------------------------ keys and lists --
check(type(A.env.FantasyForce_MarkGoated) == "function" and BINDINGS_XML:find("FANTASYFORCE_GOATED", 1, true),
  "a key binding")
check(A.env.BINDING_NAME_FANTASYFORCE_GOATED == "Mark target GOATED", "named")
lines = #A.chat
A.slash("goat list")
check(said(A, "Quin Ash", lines) and said(A, "GOATED", lines), "/ff goat list")

-- ------------------------------------------------------------ a late login --
local C = mk("Mira Dawnfeather", "PRIEST", "Player-1-C")
C.fire("PLAYER_LOGIN")
run(120)
check(C.db().goated["quin ash"] and C.db().goated["quin ash"].state == "goated", "a late login is sent the marks")
check(C.db().goated["pip swiftwind"].state == "cleared", "and the clears")

-- ------------------------------------------------ the tag menu: the game's own menu --
-- Where addons may add to it: a "Fantasy Force" submenu.
local function menuRoot()
  local root = { items = {} }
  function root:CreateDivider() end
  function root:CreateButton(label, fn)
    local e = menuRoot()
    e.label, e.run = label, fn
    self.items[#self.items + 1] = e
    return e
  end
  return root
end
local function labels(items)
  local out = {}
  for _, e in ipairs(items) do out[#out + 1] = e.label end
  return table.concat(out, ",")
end
local function choose(items, label)
  for _, e in ipairs(items) do
    if e.label == label then return e.run() end
  end
  error("no " .. label .. " in " .. labels(items), 2)
end

local M = mk("Mouse Player", "MAGE", "Player-1-X", { menus = true })
M.fire("PLAYER_LOGIN")
M.fire("GUILD_ROSTER_UPDATE")
local function openMenu(t)
  M.units.target = t
  local root = menuRoot()
  M.menus.MENU_UNIT_TARGET[1](nil, root, { unit = "target" })
  return root.items
end
local ZED = { name = "Zed Vane", class = "ROGUE", level = 44, guid = "Player-1-Z" }
local items = openMenu(ZED)
check(#items == 1 and items[1].label == "Fantasy Force", "one Fantasy Force submenu: " .. labels(items))
local sub = items[1].items
check(labels(sub) == "Mark toxic,Mark GOATED", "a friendly player isn't offered kill on sight: " .. labels(sub))
choose(sub, "Mark GOATED")
check(M.db().goated["zed vane"].state == "goated", "Mark GOATED marks")
sub = openMenu(ZED)[1].items
check(labels(sub) == "Mark toxic,Clear GOATED,Add a reason...", "a tag that's set offers Clear: " .. labels(sub))
M.slash("guild")
choose(sub, "Add a reason...")
local mview = M.ns.ff.views.Kos
check(M.ns.ff.panel.current == "Kos" and shown(M.ns.ff.panel.frame), "Add a reason opens the Marked tab")
check(mview.pick == "g:zed vane" and shown(mview.reasonBox) and mview.reasonBox:HasFocus(), "on them, typing in the reason box")
mview.reasonBox:SetText("kind to lowbies")
mview.reasonBox._scripts.OnEnterPressed(mview.reasonBox)
check(M.db().goated["zed vane"].reason == "kind to lowbies", "which saves")
choose(openMenu(ZED)[1].items, "Clear GOATED")
check(M.db().goated["zed vane"].state == "cleared", "Clear GOATED clears")
check(#openMenu({ name = "Mira Dawnfeather", guild = "Fantasy Force", guid = "Player-1-M" }) == 0, "none for a guildmate")
M.env.UnitCanAttack = function() return true end
check(labels(openMenu(ZED)[1].items):find("Mark kill on sight", 1, true), "an enemy is offered kill on sight")
check(not labels(openMenu(ZED)[1].items):find("toxic", 1, true), "and never toxic: " .. labels(openMenu(ZED)[1].items))

-- ------------------------------------------------ the tag menu: Forever's controller interface --
-- No line of ours in the game's menus there: our own menu, opened by its key. (The portrait's buttons ask why instead:
-- portrait-marks.test.lua.)
local P = mk("Pad Player", "ROGUE", "Player-1-K", { menus = true, gamepad = true })
P.fire("PLAYER_LOGIN")
P.fire("GUILD_ROSTER_UPDATE")
check(next(P.menus) == nil, "with it, no game menu gets a line")
setTarget(P, { name = "Mira Dawnfeather", guild = "Fantasy Force", guid = "Player-1-M" })
local portrait = P.ns.ff.kos.frames.target.markButton
check(not shown(portrait), "no button on a guildmate")
setTarget(P, ZED)
check(portrait._points[1].rel == P.env.TargetFrame.portrait and not P.ns.ff.kos.frames.target._mouse,
  "the skull's button over the badge's spot, and the badge leaves it the mouse")
local function key() P.env.FantasyForce_TagMenu() end
local function menu() return P.ns.ff.kos.menu end
local function rows()
  local out = {}
  for _, b in ipairs(menu().buttons) do
    if b._shown then out[#out + 1] = b.text._text end
  end
  return table.concat(out, ",")
end
local function row(label)
  for _, b in ipairs(menu().buttons) do
    if b._shown and b.text._text == label then return b end
  end
  error("no " .. label .. " in the menu: " .. rows(), 2)
end
check(P.env.BINDING_NAME_FANTASYFORCE_TAGMENU and BINDINGS_XML:find("FANTASYFORCE_TAGMENU", 1, true), "a key binding")
key()
check(shown(menu()) and rows() == "Mark toxic,Mark GOATED", "the key opens our own menu: " .. (menu() and rows() or "none"))
check(menu():GetParent() == P.env.UIParent and next(P.db().goated, nil) ~= "zed vane", "nothing marked yet")
key()
check(not shown(menu()), "pressed again, it closes")
key()
FakeGame.pressEscape(P)
check(not shown(menu()) and P.keyCommand("ESCAPE") == nil, "Escape closes it, and the key goes back to the game")
key()
FakeGame.click(P, row("Mark GOATED"))
check(P.db().goated["zed vane"].state == "goated" and not shown(menu()), "choosing marks and closes")
key()
check(rows() == "Mark toxic,Clear GOATED,Add a reason...", "now with Clear: " .. rows())
setTarget(P, nil)
check(not shown(menu()) and not shown(portrait), "a changed target closes it")

-- kill on sight in it, for an enemy marked
setTarget(P, ZED)
key()
FakeGame.click(P, row("Clear GOATED"))
P.env.UnitCanAttack = function() return true end -- now an enemy
P.slash("kos Zed Vane")
check(shown(P.ns.ff.kos.frames.target) and shown(portrait), "the skull badge, with the button over it")
check(portrait.icon._alpha == 0, "unseen, so the badge shows")
key()
check(rows() == "Clear kill on sight,Mark GOATED,Add a reason...", "and its menu, with no toxic: " .. rows())
key()

-- ------------------------------------------- the combat log keeps players only --
do
  for i = 1, 50 do log(A, "Creature-0-1-" .. i, "Some Wolf", 0xa48) end
  log(A, "Pet-0-1-7", "Fang", 0x1112)
  log(A, "Vehicle-0-1-9", "Siege Engine", 0x4248)
  local kept = {}
  for guid in pairs(goatA.log) do
    if not guid:find("^Player%-") then kept[#kept + 1] = guid end
  end
  check(#kept == 0, "nothing but players is remembered from the combat log, not " .. #kept .. " others")
end

-- ------------------------------------------- a target or nameplate is read once --
do
  local R = mk("Reed Once", "MAGE", "Player-1-R")
  R.fire("PLAYER_LOGIN")
  R.fire("GUILD_ROSTER_UPDATE")
  local reads, race = 0, R.env.UnitRace
  R.env.UnitRace = function(u)
    if u ~= "player" then reads = reads + 1 end
    return race(u)
  end
  local plate = R.env.CreateFrame("Frame", nil, R.env.UIParent)
  plate.namePlateUnitToken = "nameplate1"
  R.env.C_NamePlate = { GetNamePlateForUnit = function() return plate end, GetNamePlates = function() return { plate } end }
  R.units.nameplate1 = PIP
  R.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(reads == 0, "nobody marked: a nameplate isn't read at all, not " .. reads .. " times")
  R.slash("kos Pip Swiftwind")
  R.slash("toxic Pip Swiftwind - loot")
  R.slash("goat Pip Swiftwind - heals")
  reads = 0
  setTarget(R, PIP)
  check(reads == 1, "a new target is read once for all three lists, not " .. reads .. " times")
  local goatR, toxicR = R.ns.ff.goat, R.ns.ff.toxic
  check(shown(goatR.frames.target) and shown(toxicR.frames.target) and shown(R.ns.ff.kos.frames.target), "with all three badges")
  reads = 0
  now = now + 3601 -- allow the GOATED nearby bleat so the overhead goat flashes on this nameplate
  R.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(reads == 1, "and so is a nameplate, not " .. reads .. " times")
  check(shown(goatR.plates[plate]) and shown(toxicR.plates[plate]) and shown(R.ns.ff.kos.plates[plate]), "wearing all three")

  -- the game lifts its target frame over the rest of its layer when it's clicked, and needn't say so in its level: the
  -- badges are a layer up, over it at any level, and at that layer's very bottom, so a window still covers them
  local host = R.env.TargetFrame
  local frames = { skull = R.ns.ff.kos.frames.target, toxic = toxicR.frames.target, goat = goatR.frames.target }
  local function overHost(name, b, when)
    check(FakeGame.STRATA[b:GetFrameStrata()] == FakeGame.STRATA[host:GetFrameStrata()] + 1 and b:GetFrameLevel() == 0,
      when .. ": the " .. name .. " is in " .. b:GetFrameStrata() .. " at " .. b:GetFrameLevel() .. ", the target frame in "
        .. host:GetFrameStrata())
  end
  host:SetFrameStrata("LOW")
  setTarget(R, PIP)
  for name, b in pairs(frames) do overHost(name, b, "a new target") end
  for _, layer in ipairs({ "MEDIUM", "LOW" }) do -- another addon moves the target frame to another layer
    host:SetFrameStrata(layer)
    FakeGame.update(R, 0.2)
    for name, b in pairs(frames) do overHost(name, b, "moved to " .. layer) end
  end
  R.slash("kos clear Pip Swiftwind")
  R.env.UnitCanAttack = function() return true end
  setTarget(R, PIP)
  local mb = frames.skull.markButton
  check(shown(mb), "a mark button on an unmarked enemy")
  overHost("mark button", mb, "an unmarked enemy")
  R.env.UnitCanAttack = function() return false end

  R.slash("goat clear Pip Swiftwind")
  check(not shown(goatR.frames.target) and not shown(goatR.plates[plate]), "the last goat cleared, its badges go")

  -- mouseover: a creature, pet or NPC is never asked about
  R.slash("goat Pip Swiftwind - heals")
  local infos, unitInfo, isPlayer = 0, R.ns.ff.kos.unitInfo, R.env.UnitIsPlayer
  R.ns.ff.kos.unitInfo = function(u) infos = infos + 1 return unitInfo(u) end
  R.env.UnitIsPlayer = function(u) return u ~= "mouseover" and isPlayer(u) end
  R.units.mouseover = { name = "Some Wolf" }
  R.fire("UPDATE_MOUSEOVER_UNIT")
  check(infos == 0, "nothing is read of a mouseover that isn't a player")
  R.ns.ff.kos.unitInfo, R.env.UnitIsPlayer = unitInfo, isPlayer
end

-- ------------------------------------------- what was seen is forgotten again --
do
  local H = mk("Hazel Wren", "DRUID", "Player-1-H")
  H.fire("PLAYER_LOGIN")
  H.fire("GUILD_ROSTER_UPDATE")
  H.slash("goat Pip Swiftwind - heals")
  H.slash("goat Nan Quill - tanked")
  H.slash("goat Quin Ash - flags")
  H.slash("goat Bo Reed - flags")
  H.slash("goat clear Bo Reed")
  local seen = H.db().goatSeen
  seen["pip swiftwind"] = now - 10 -- within the hour, still marked
  seen["nan quill"] = now - 3700 -- over an hour old
  seen["quin ash"] = now + 5000 -- the clock has gone back since
  seen["bo reed"] = now - 10 -- cleared
  seen["long gone"] = now - 10 -- no mark at all
  -- /reload: old entries are pruned a few seconds after login
  local H2 = mk("Hazel Wren", "DRUID", "Player-1-H", { db = H.db(), sendAddon = function() return 0 end })
  clients[#clients] = nil
  H2.fire("PLAYER_LOGIN")
  local at = now
  run(30)
  H, now = H2, at
  seen = H.db().goatSeen
  local left = {}
  for key in pairs(seen) do left[#left + 1] = key end
  check(#left == 1 and left[1] == "pip swiftwind", "only a mark seen this hour is kept, not: " .. table.concat(left, ", "))

  -- a time in the future doesn't silence the bleat, pruned or not
  seen["quin ash"] = now + 5000
  H.files = {}
  setTarget(H, { name = "Quin Ash", class = "MAGE", level = 55, guid = "Player-1-Q" })
  check(#H.files == 1, "the clock went back: they still bleat")
end

-- ------------------------------------------- toxic players nearby: the same alert, their own sound --
do
  local SPLAT = "Interface\\AddOns\\FantasyForce\\Media\\Toxic.ogg"
  local T = mk("Tansy Bloom", "DRUID", "Player-1-T", { sendAddon = function() return 0 end })
  clients[#clients] = nil
  T.kits = {}
  T.env.SOUNDKIT.RAID_WARNING = 8959
  T.env.PlaySound =function(kit) T.kits[#T.kits + 1] = kit return true end
  T.fire("PLAYER_LOGIN")
  T.fire("GUILD_ROSTER_UPDATE")
  local toxic = T.ns.ff.toxic
  local JERK = { name = "Jerk Face", class = "ROGUE", race = "Orc", level = 60, guid = "Player-1-J" }
  -- our own half of the sound; the game's half plays with it
  local function splats()
    local n = 0
    for _, f in ipairs(T.files) do if f.path == SPLAT then n = n + 1 end end
    return n
  end
  local function clean() T.files, T.kits = {}, {} end
  local function quiet() setTarget(T, nil) T.units.mouseover = nil run(10) clean() end

  T.slash("toxic Jerk Face - ninja looter")
  check(splats() == 0, "marking someone makes no sound")
  run(3601)
  clean()
  local lines = #T.chat + 1
  setTarget(T, JERK)
  check(splats() == 1 and T.files[1].path == SPLAT and T.files[1].channel == "SFX", "targeting a toxic player plays the toxic sound")
  check(#T.files == 2 and T.files[2].path == 4650556 and T.files[2].channel == "SFX", "the game's choke of gas opens it, played by its id")
  check(#T.stops == 1 and T.stops[1].handle == 2 and T.stops[1].ms == 350, "fading as it plays, so it's softer; our own isn't faded")
  run(2)
  local ids = {}
  for i = 3, #T.files do ids[#ids + 1] = T.files[i].path .. T.files[i].channel end
  ids = table.concat(ids, " ")
  check(ids == "4650566SFX 4650564SFX" and #T.stops == 1, "then two more coughs as our last womp dies away, unfaded: " .. ids)
  check(said(T, "Jerk Face", lines) and said(T, "is near: ninja looter", lines) and said(T, "marked by Tansy Bloom", lines),
    "with a line: who, why and who marked them")
  quiet()
  setTarget(T, JERK)
  check(splats() == 0, "not again within the hour")
  run(3601)

  quiet()
  T.units.mouseover = JERK
  T.fire("UPDATE_MOUSEOVER_UNIT")
  check(splats() == 1, "mouseover")
  run(3601)

  quiet()
  local plate = T.env.CreateFrame("Frame", nil, T.env.UIParent)
  plate.namePlateUnitToken = "nameplate1"
  T.env.C_NamePlate = { GetNamePlateForUnit = function() return plate end, GetNamePlates = function() return { plate } end }
  T.units.nameplate1 = JERK
  T.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(splats() == 1 and shown(toxic.plates[plate]), "a nameplate, wearing the badge")
  T.units.nameplate1 = nil
  run(3601)

  quiet()
  log(T, "Player-1-J", "Jerk Face", 0x548)
  check(splats() == 1, "the combat log")
  run(3601)

  -- their own sound when they join your group too, and the nameplate after it says nothing more
  quiet()
  T.units.party1 = JERK
  T.fire("GROUP_ROSTER_UPDATE")
  run(5)
  check(splats() == 1 and #T.kits == 0 and said(T, "is in your group"), "joining your group")
  quiet()
  setTarget(T, JERK)
  check(splats() == 0, "told already")

  -- several at once: a line each, one sound
  T.slash("toxic Loud Mouth - spams trade")
  T.slash("toxic Rude Dude - scammer")
  run(3601)
  quiet()
  lines = #T.chat + 1
  setTarget(T, { name = "Loud Mouth", class = "MAGE", level = 60, guid = "Player-1-L" })
  setTarget(T, { name = "Rude Dude", class = "MAGE", level = 60, guid = "Player-1-D" })
  check(said(T, "Loud Mouth", lines) and said(T, "Rude Dude", lines) and splats() == 1, "two at once: both lines, one sound, not "
    .. splats())

  -- the switch
  T.slash("options")
  local o = T.ns.ff.panel.options
  check(o.toxicAlerts and o.toxicAlerts:GetChecked(), "a Toxic alerts switch, on")
  FakeGame.click(T, o.toxicAlerts)
  check(T.db().toxicAlerts == false, "off")
  run(3601)
  quiet()
  lines = #T.chat + 1
  setTarget(T, JERK)
  check(splats() == 0 and not said(T, "is near", lines), "off: no sound, no line")
  check(shown(toxic.frames.target), "the badge stays")
  T.fire("PARTY_INVITE_REQUEST", "Jerk Face")
  check(#T.kits == 1 and said(T, "invited you to a group", lines), "an invite still warns")
  FakeGame.click(T, o.toxicAlerts)
  check(T.db().toxicAlerts == nil, "and on again")

  -- a toxic player who has joined your guild since is left alone
  T.slash("toxic clear Jerk Face")
  run(3601)
  quiet()
  setTarget(T, JERK)
  check(splats() == 0, "cleared: nothing")
end

-- ------------------------------------------- the tag menu doesn't stay open --
do
  setTarget(P, ZED)
  local function open()
    if not shown(menu()) then key() end
    check(shown(menu()), "open")
  end
  local function wait(seconds)
    for _ = 1, seconds * 10 do FakeGame.update(P, 0.1) end
  end

  open()
  P.fire("PLAYER_REGEN_DISABLED")
  check(not shown(menu()), "a fight starting closes it")

  open()
  wait(9)
  check(shown(menu()), "still there after 9 s")
  wait(2)
  check(not shown(menu()), "gone after 10 s untouched")

  open()
  wait(6)
  key()
  open()
  wait(6)
  check(shown(menu()), "opening it again starts the 10 s over")

  local over, onPortrait, down = false, false, false
  rawset(menu(), "IsMouseOver", function() return over end)
  rawset(portrait, "IsMouseOver", function() return onPortrait end)
  P.env.IsMouseButtonDown = function() return down end
  over = true
  wait(30)
  check(shown(menu()), "not while the mouse is on it")
  down = true
  wait(1)
  check(shown(menu()), "nor for a click on it")
  down = false
  wait(1)
  -- the press on the button that opened it: its own click closes it, on release
  over, onPortrait, down = false, true, true
  wait(1)
  check(shown(menu()), "a press on its own button is left to that click")
  down = false
  wait(1)
  onPortrait, down = false, true
  wait(1)
  check(not shown(menu()), "a click anywhere else closes it")
  -- a button already held (turning the camera) when the key opens it
  P.env.FantasyForce_TagMenu()
  wait(1)
  check(shown(menu()), "a button held since before it opened is no click")
  down = false
  wait(1)
  down = true
  wait(1)
  check(not shown(menu()), "the next one is")
  P.env.IsMouseButtonDown = nil
end

-- ------------------------------------------- why there's no tag menu --
do
  local function answer(t)
    setTarget(P, t)
    local from = #P.chat + 1
    P.env.FantasyForce_TagMenu()
    check(not menu() or not shown(menu()), "no menu")
    return from
  end
  check(said(P, "target a player outside the guild first.", answer(nil)), "nobody targeted")
  local from = answer({ name = "Pad Player", class = "ROGUE", level = 30, guid = "Player-1-K" })
  check(said(P, "that's you.", from) and not said(P, "first", from), "yourself: that's you")
  from = answer({ name = "Mira Dawnfeather", guild = "Fantasy Force", guid = "Player-1-M" })
  check(said(P, "Mira Dawnfeather is in Fantasy Force.", from), "a guildmate: says so")
end

-- ------------------------------------------- recycled, detached and forbidden nameplates --
-- Regression: NAME_PLATE_UNIT_REMOVED can fire after GetNamePlateForUnit already returns nil (or when a
-- plate becomes forbidden inside an instance). Recycled frames must never carry stale GOATED/Toxic/KOS badges.
do
  local N = mk("Nora Flint", "MAGE", "Player-1-N2", { sendAddon = function() return 0 end })
  clients[#clients] = nil
  N.fire("PLAYER_LOGIN")
  N.fire("GUILD_ROSTER_UPDATE")
  local kosN, toxicN, goatN = N.ns.ff.kos, N.ns.ff.toxic, N.ns.ff.goat

  N.slash("kos Pip Swiftwind - camps")
  N.slash("toxic Pip Swiftwind - loot")
  N.slash("goat Pip Swiftwind - heals")
  N.slash("goat Quin Ash - crisp decurses")
  now = now + 3601 -- past own-mark cooldown so GOATED bleat fires and flashes the overhead goat during plate checks

  local BOB = { name = "Bob Stone", class = "WARRIOR", race = "Human", level = 60, guid = "Player-1-BOB" }
  local plateForUnit, activePlates = {}, {}

  local function mkPlate(name)
    local raw = N.env.CreateFrame("Frame", name, N.env.UIParent)
    local forbidden = false
    rawset(raw, "IsForbidden", function() return forbidden end)
    local proxy = setmetatable({
      _setForbidden = function(v) forbidden = v and true or false end,
      _raw = raw,
    }, {
      __index = function(_, k)
        if k == "IsForbidden" then return rawget(raw, "IsForbidden") end
        if forbidden and k:sub(1, 1) ~= "_" then
          error("attempted to read " .. tostring(k) .. " on a forbidden nameplate", 2)
        end
        return raw[k]
      end,
      __newindex = function(_, k, v)
        if k:sub(1, 1) ~= "_" then
          error("addon tainted nameplate by writing field " .. tostring(k), 2)
        end
        rawset(raw, k, v)
      end,
    })
    return proxy
  end

  local function allShown(plate)
    return shown(kosN.plates[plate]) and shown(toxicN.plates[plate]) and shown(goatN.plates[plate])
  end
  local function anyShown(plate)
    return shown(kosN.plates[plate]) or shown(toxicN.plates[plate]) or shown(goatN.plates[plate])
  end

  N.env.C_NamePlate = {
    GetNamePlateForUnit = function(u) return plateForUnit[u] end,
    GetNamePlates = function() return activePlates end,
  }

  local plate1 = mkPlate("NamePlate1")
  local plate2 = mkPlate("NamePlate2")

  -- 1. NAME_PLATE_UNIT_REMOVED fires AFTER GetNamePlateForUnit already returns nil, then plate1 is
  --    recycled onto an unmarked groupmate (including as a forbidden friendly plate inside an instance).
  rawset(plate1._raw, "namePlateUnitToken", "nameplate1")
  plateForUnit.nameplate1 = plate1
  activePlates = { plate1 }
  N.units.nameplate1 = PIP
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(allShown(plate1), "marked player shows KOS, Toxic and GOATED badges on plate1")
  check(kosN.plateByUnit.nameplate1 == plate1, "plateByUnit tracks nameplate1 -> plate1")

  -- WoW unbinds nameplate1 before firing NAME_PLATE_UNIT_REMOVED
  plateForUnit.nameplate1 = nil
  rawset(plate1._raw, "namePlateUnitToken", nil)
  activePlates = {}
  N.units.nameplate1 = nil
  N.fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
  check(not anyShown(plate1), "all three badges hide even when GetNamePlateForUnit is already nil on REMOVED")
  check(kosN.plateByUnit.nameplate1 == nil, "plateByUnit clears nameplate1 on REMOVED")

  -- Inside an instance: plate1 is recycled onto unmarked groupmate BOB as a forbidden plate,
  -- while marked player PIP gets plate2 (non-forbidden). Only PIP should wear badges.
  plate1._setForbidden(true)
  plateForUnit.nameplate2 = plate1
  N.units.nameplate2 = BOB
  rawset(plate2._raw, "namePlateUnitToken", "nameplate1")
  plateForUnit.nameplate1 = plate2
  N.units.nameplate1 = PIP
  activePlates = { plate1, plate2 }
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(not anyShown(plate1), "recycled forbidden plate on unmarked groupmate stays badge-free")
  check(allShown(plate2), "marked player on plate2 still wears all three badges")

  -- Clean up plate2
  plateForUnit.nameplate1 = nil
  activePlates = {}
  N.units.nameplate1 = nil
  N.fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
  check(not anyShown(plate2), "plate2 badges hide on REMOVED")

  -- 2. Plate becomes forbidden without NAME_PLATE_UNIT_REMOVED firing first (same unit & recycled unit)
  plate1._setForbidden(false)
  rawset(plate1._raw, "namePlateUnitToken", "nameplate1")
  plateForUnit.nameplate1 = plate1
  activePlates = { plate1 }
  N.units.nameplate1 = PIP
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(allShown(plate1), "plate1 wears badges before becoming forbidden")

  plate1._setForbidden(true)
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(not anyShown(plate1) and kosN.plateByUnit.nameplate1 == nil,
    "badges hide when same unit's plate becomes forbidden")

  -- Now plate1 is owned by nameplate1 (PIP), becomes forbidden and is recycled to nameplate2 (BOB)
  -- without NAME_PLATE_UNIT_REMOVED("nameplate1") ever firing
  plate1._setForbidden(false)
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(allShown(plate1), "plate1 wears badges again")
  plate1._setForbidden(true)
  plateForUnit.nameplate1 = nil
  plateForUnit.nameplate2 = plate1
  N.units.nameplate1 = nil
  N.units.nameplate2 = BOB
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
  check(not anyShown(plate1) and kosN.plateByUnit.nameplate1 == nil and kosN.plateByUnit.nameplate2 == nil,
    "badges hide when a plate becomes forbidden and is recycled to another unit without REMOVED")

  -- 3. Unit moves to a different plate (old plate hidden); plate reused by another unit before late REMOVED
  plate1._setForbidden(false)
  plate2._setForbidden(false)
  plateForUnit = { nameplate1 = plate1 }
  rawset(plate1._raw, "namePlateUnitToken", "nameplate1")
  activePlates = { plate1 }
  N.units.nameplate1 = PIP
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(allShown(plate1), "nameplate1 starts on plate1")

  -- nameplate1 moves directly to plate2 (no REMOVED for plate1)
  plateForUnit = { nameplate1 = plate2 }
  rawset(plate1._raw, "namePlateUnitToken", nil)
  rawset(plate2._raw, "namePlateUnitToken", "nameplate1")
  activePlates = { plate2 }
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(not anyShown(plate1) and allShown(plate2) and kosN.plateByUnit.nameplate1 == plate2,
    "switching a unit to a new plate hides the old plate's badges")

  -- plate2 is taken over by nameplate2 (PIP) before late REMOVED for nameplate1 arrives
  plateForUnit = { nameplate2 = plate2 }
  rawset(plate2._raw, "namePlateUnitToken", "nameplate2")
  N.units.nameplate2 = PIP
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
  check(kosN.plateByUnit.nameplate1 == nil and kosN.plateByUnit.nameplate2 == plate2 and allShown(plate2),
    "new unit taking over plate2 clears stale nameplate1 mapping")
  N.units.nameplate1 = nil
  N.fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
  check(allShown(plate2), "late REMOVED for old unit does not hide the new owner's badges on plate2")

  -- 4. kos.refresh(), PLAYER_ENTERING_WORLD and ZONE_CHANGED_NEW_AREA hide detached & forbidden plates
  plateForUnit = { nameplate1 = plate1, nameplate2 = plate2 }
  rawset(plate1._raw, "namePlateUnitToken", "nameplate1")
  rawset(plate2._raw, "namePlateUnitToken", "nameplate2")
  activePlates = { plate1, plate2 }
  N.units.nameplate1 = PIP
  N.units.nameplate2 = QUIN
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
  check(allShown(plate1) and shown(goatN.plates[plate2]), "both plates active and wearing badges")

  -- Detach plate1 (gone from GetNamePlates) and forbid plate2 (still in GetNamePlates!)
  plateForUnit = { nameplate2 = plate2 }
  plate2._setForbidden(true)
  activePlates = { plate2 }
  check(#kosN.plateUnits() == 0, "plateUnits skips forbidden plates without error")
  kosN.refresh()
  check(not anyShown(plate1), "kos.refresh hides badges on detached plate1")
  check(not anyShown(plate2), "kos.refresh hides badges on forbidden plate2")
  check(next(kosN.plateByUnit) == nil, "kos.refresh prunes stale plateByUnit entries")

  -- PLAYER_ENTERING_WORLD clears stale plates after zone transition
  plate2._setForbidden(false)
  plateForUnit = { nameplate1 = plate1 }
  rawset(plate1._raw, "namePlateUnitToken", "nameplate1")
  activePlates = { plate1 }
  N.units.nameplate1 = PIP
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(allShown(plate1), "plate1 wears badges before zoning")
  plateForUnit = {}
  activePlates = {}
  N.fire("PLAYER_ENTERING_WORLD")
  check(not anyShown(plate1) and next(kosN.plateByUnit) == nil,
    "PLAYER_ENTERING_WORLD hides detached plate badges and prunes plateByUnit")

  -- ZONE_CHANGED_NEW_AREA clears plates that became forbidden on entering an instance
  plateForUnit = { nameplate1 = plate1 }
  activePlates = { plate1 }
  N.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(allShown(plate1), "plate1 wears badges before zone change")
  plate1._setForbidden(true)
  N.fire("ZONE_CHANGED_NEW_AREA")
  check(not anyShown(plate1) and next(kosN.plateByUnit) == nil,
    "ZONE_CHANGED_NEW_AREA hides newly forbidden plate badges")

  -- 5. Zero Blizzard frame taint
  check(#FakeGame.tainted(N) == 0, "no Blizzard frame taint: " .. table.concat(FakeGame.tainted(N), ", "))

  -- 6. Sync.findKos never false-matches an empty-string GUID
  local emptyIdx = S.kosIndex({ ["pip swiftwind"] = { name = "Pip Swiftwind", state = "goated", guid = "" } }, "goated")
  check(S.findKos(emptyIdx, "Bob Stone", "WARRIOR", "") == nil, "empty-string GUID never matches another player")
end

-- ------------------------------------------- WoW Forever 12.0 secret values (issecretvalue) --
-- Regression: on Forever's 12.0 engine, secret strings/numbers/booleans report normal Lua types
-- ("string"/"number"/"boolean") yet throw on comparisons, indexing, arithmetic, or concatenation.
-- Guarding str/num, kos.unitName, kos.unitInfo, and kos.updateUnit ensures GOATED target icons
-- never stay stuck lit up when switching targets, and slash errors surface the real message.
do
  local rawType, rawTonumber, prevSecret = _G.type, _G.tonumber, _G.issecretvalue
  local secretMT = {
    __eq = function() error("attempt to compare secret value") end,
    __lt = function() error("attempt to compare secret value") end,
    __le = function() error("attempt to compare secret value") end,
    __concat = function() error("attempt to concatenate secret value") end,
    __tostring = function() error("attempt to tostring secret value") end,
    __index = function() error("attempt to index secret value") end,
    __len = function() error("attempt to get length of secret value") end,
    __add = function() error("attempt to perform arithmetic on secret value") end,
  }
  local function isMockSecret(v)
    return rawType(v) == "table" and getmetatable(v) == secretMT
  end
  local function mkSecret(kind)
    return setmetatable({ _secretKind = kind }, secretMT)
  end

  local SECRET_STR = mkSecret("string")
  local SECRET_STR2 = mkSecret("string")
  local SECRET_NUM = mkSecret("number")
  local SECRET_BOOL = mkSecret("boolean")

  _G.issecretvalue = isMockSecret
  _G.type = function(v)
    if isMockSecret(v) then return rawget(v, "_secretKind") end
    return rawType(v)
  end
  _G.tonumber = function(v, base)
    if isMockSecret(v) then
      if rawget(v, "_secretKind") == "number" then return v end
      error("attempt to convert secret value")
    end
    return rawTonumber(v, base)
  end

  local okRun, runErr = pcall(function()
    local F = mk("Fenris Frost", "MAGE", "Player-1-F", { sendAddon = function() return 0 end })
    clients[#clients] = nil
    F.fire("PLAYER_LOGIN")
    F.fire("GUILD_ROSTER_UPDATE")
    local kosF, goatF, toxicF = F.ns.ff.kos, F.ns.ff.goat, F.ns.ff.toxic

    -- 1. ns.secret / ns.ffx.secret / ns.str / ns.ffx.num safely handle secret values
    check(type(F.ns.secret) == "function" and type(F.ns.ffx.secret) == "function",
      "ns.secret and ns.ffx.secret are exported")
    check(F.ns.secret(SECRET_STR) == true and F.ns.ffx.secret(SECRET_NUM) == true
      and F.ns.secret(SECRET_BOOL) == true and F.ns.secret("plain") == false and F.ns.secret(nil) == false,
      "ns.secret distinguishes secret values from plain ones")
    check(F.ns.str(SECRET_STR) == "" and F.ns.str(SECRET_NUM) == "" and F.ns.str("ok") == "ok",
      "ns.str returns empty string on secret values")
    check(F.ns.ffx.num(SECRET_NUM, 77) == 77 and F.ns.ffx.num(SECRET_STR, 77) == 77 and F.ns.ffx.num("42", 77) == 42,
      "ns.ffx.num returns default on secret values")

    -- Mark PIP GOATED (with stored guid "Player-1-P")
    setTarget(F, PIP)
    F.slash("goat carried Scholomance")
    check(F.db().goated["pip swiftwind"] and F.db().goated["pip swiftwind"].guid == "Player-1-P",
      "PIP marked GOATED with guid")
    check(shown(goatF.frames.target), "GOATED target icon lights up on PIP")

    local BOB = { name = "Bob Stone", class = "WARRIOR", race = "Human", level = 60, guid = "Player-1-BOB" }

    -- 2. Switch target from GOATED PIP to unmarked groupmate BOB whose UnitGUID is secret
    local bobSecretGuid = { name = "Bob Stone", class = "WARRIOR", race = "Human", level = 60, guid = SECRET_STR }
    setTarget(F, bobSecretGuid)
    check(not shown(goatF.frames.target), "GOATED icon hides immediately when switching to unmarked groupmate with secret GUID")
    local bobInfo = kosF.unitInfo("target")
    check(bobInfo and bobInfo.name == "Bob Stone" and bobInfo.guid == nil,
      "unitInfo leaves guid nil when UnitGUID is secret instead of leaking or aborting")

    -- 3. Target GOATED PIP whose UnitGUID is secret -> STILL matches by name/class and lights up!
    local pipSecretGuid = { name = "Pip Swiftwind", class = "PRIEST", race = "Gnome", level = 60, guid = SECRET_STR }
    setTarget(F, pipSecretGuid)
    check(shown(goatF.frames.target), "GOATED player with secret UnitGUID still matches by name/class and shows icon")

    -- 4. Switch from GOATED PIP to unmarked player with secret UnitName -> hides cleanly without throwing
    setTarget(F, { name = SECRET_STR, class = "WARRIOR", level = 60, guid = "Player-1-BOB" })
    check(not shown(goatF.frames.target), "secret UnitName hides GOATED icon cleanly")

    -- 5. Switch from GOATED PIP to unmarked player with secret UnitIsPlayer / UnitExists -> hides cleanly
    setTarget(F, PIP)
    check(shown(goatF.frames.target), "back on PIP")
    local origIsPlayer, origExists = F.env.UnitIsPlayer, F.env.UnitExists
    F.env.UnitIsPlayer = function(u) if u == "target" then return SECRET_BOOL end return origIsPlayer(u) end
    setTarget(F, BOB)
    F.env.UnitIsPlayer = origIsPlayer
    check(not shown(goatF.frames.target), "secret UnitIsPlayer hides GOATED icon cleanly")

    setTarget(F, PIP)
    check(shown(goatF.frames.target), "back on PIP before secret UnitExists")
    F.env.UnitExists = function(u) if u == "target" then return SECRET_BOOL end return origExists(u) end
    setTarget(F, BOB)
    F.env.UnitExists = origExists
    check(not shown(goatF.frames.target), "secret UnitExists hides GOATED icon cleanly")

    -- 6. Switch from GOATED PIP to unmarked player with secret GetGuildInfo, UnitFactionGroup,
    --    UnitLevel, UnitClass, UnitRace, UnitIsUnit, UnitCanAttack, UnitIsEnemy, GetUnitName/UnitFullName/UnitPVPName
    setTarget(F, PIP)
    check(shown(goatF.frames.target), "back on PIP before secret guild/faction/level/combat flags")
    local origFaction = F.env.UnitFactionGroup
    local origIsUnit, origCanAttack, origIsEnemy = F.env.UnitIsUnit, F.env.UnitCanAttack, F.env.UnitIsEnemy
    local origGetUnitName, origFullName, origPvpName = F.env.GetUnitName, F.env.UnitFullName, F.env.UnitPVPName
    F.env.UnitFactionGroup = function(u) return u == "player" and SECRET_STR2 or SECRET_STR end
    F.env.UnitIsUnit = function() return SECRET_BOOL end
    F.env.UnitCanAttack = function() return SECRET_BOOL end
    F.env.UnitIsEnemy = function() return SECRET_BOOL end
    F.env.GetUnitName = function() return SECRET_STR end
    F.env.UnitFullName = function() return SECRET_STR end
    F.env.UnitPVPName = function() return SECRET_STR end
    setTarget(F, { name = "Bob", class = SECRET_STR, race = SECRET_STR, level = SECRET_NUM, guild = SECRET_STR, guid = SECRET_STR })
    local infoAllSecret = kosF.unitInfo("target")
    F.env.UnitFactionGroup = origFaction
    F.env.UnitIsUnit, F.env.UnitCanAttack, F.env.UnitIsEnemy = origIsUnit, origCanAttack, origIsEnemy
    F.env.GetUnitName, F.env.UnitFullName, F.env.UnitPVPName = origGetUnitName, origFullName, origPvpName
    check(not shown(goatF.frames.target), "secret guild/faction/level/flags hides GOATED icon cleanly")
    check(infoAllSecret and infoAllSecret.name == "Bob" and infoAllSecret.guild == nil and infoAllSecret.guid == nil
      and infoAllSecret.class == nil and infoAllSecret.race == nil and infoAllSecret.level == nil
      and infoAllSecret.otherSide == false and infoAllSecret.me == false and infoAllSecret.hostile == false,
      "secret optional unitInfo fields sanitize to nil/false without throwing")

    -- 7. kos.updateUnit catches unexpected kos.unitInfo errors and still hides previous target's badges
    setTarget(F, PIP)
    check(shown(goatF.frames.target), "PIP badge lit before forced unitInfo error")
    local origUnitInfo = kosF.unitInfo
    kosF.unitInfo = function() error("unexpected engine secret error") end
    setTarget(F, BOB)
    kosF.unitInfo = origUnitInfo
    check(not shown(goatF.frames.target) and not shown(kosF.frames.target) and not shown(toxicF.frames.target),
      "kos.updateUnit hides badges even if kos.unitInfo throws")

    -- 8. Hovering markButton then switching from GOATED player to non-GOATED player resets icon to desaturated + 0.75 alpha
    local FP = mk("Fenris Pad", "MAGE", "Player-1-FP", { gamepad = true, sendAddon = function() return 0 end })
    clients[#clients] = nil
    FP.fire("PLAYER_LOGIN")
    FP.fire("GUILD_ROSTER_UPDATE")
    setTarget(FP, PIP)
    FP.slash("goat clutch decurse")
    check(shown(FP.ns.ff.goat.frames.target), "pad client shows GOATED badge on PIP")
    local mb = FP.ns.ff.goat.frames.target.markButton
    check(mb and shown(mb), "pad client shows GOATED markButton on PIP")
    setTarget(FP, BOB)
    check(not shown(FP.ns.ff.goat.frames.target) and shown(mb), "switching from PIP to BOB hides GOATED badge, shows markButton")
    mb._scripts.OnEnter(mb)
    check(mb.icon._desaturated == false and mb.icon._alpha == 1, "hovering markButton lights up its icon")
    setTarget(FP, { name = "Rex Vale", class = "ROGUE", level = 60, guid = "Player-1-REX" })
    check(not shown(FP.ns.ff.goat.frames.target), "switching to unmarked Rex keeps GOATED badge hidden")
    check(mb.icon._desaturated == true and mb.icon._alpha == 0.75,
      "switching target while hovering markButton resets icon to desaturated + 0.75 alpha")

    -- Same on non-pad client: hovering enemy markButton then switching target resets icon
    local origCanAttackF = F.env.UnitCanAttack
    F.env.UnitCanAttack = function() return true end
    setTarget(F, BOB)
    local mbF = kosF.frames.target.markButton
    check(mbF and shown(mbF), "non-pad client shows markButton on enemy target")
    mbF._scripts.OnEnter(mbF)
    check(mbF.icon._desaturated == false and mbF.icon._alpha == 1, "hovering non-pad markButton lights up its icon")
    setTarget(F, { name = "Rex Vale", class = "ROGUE", level = 60, guid = "Player-1-REX" })
    F.env.UnitCanAttack = origCanAttackF
    check(mbF.icon._desaturated == true and mbF.icon._alpha == 0.75,
      "switching target on non-pad client resets markButton icon to desaturated + 0.75 alpha")

    -- 9. Slash command surfaces real error text instead of hiding it
    local origKosCmd = kosF.command
    kosF.command = function() error("simulated secret compare failure") end
    local chatFrom = #F.chat + 1
    F.slash("kos")
    kosF.command = origKosCmd
    check(said(F, "something went wrong", chatFrom) and said(F, "simulated secret compare failure", chatFrom),
      "slash error prints the underlying error reason")

    -- 10. Zero Blizzard frame taint
    check(#FakeGame.tainted(F) == 0, "no Blizzard frame taint on Forever client: " .. table.concat(FakeGame.tainted(F), ", "))
    check(#FakeGame.tainted(FP) == 0, "no Blizzard frame taint on Forever pad client: " .. table.concat(FakeGame.tainted(FP), ", "))
  end)

  _G.type, _G.tonumber, _G.issecretvalue = rawType, rawTonumber, prevSecret
  if not okRun then error(runErr, 0) end
end

-- ------------------------------------------- overhead goat icon after bleat, then fade --
-- The Director, 24 Dec: show the goat icon above a player's head for a few seconds after the goat sound plays
-- (like KoS in world), then fade it out so it isn't permanently distracting.
do
  local G = mk("Gale Hopper", "MAGE", "Player-1-G", { sendAddon = function() return 0 end })
  clients[#clients] = nil
  G.fire("PLAYER_LOGIN")
  G.fire("GUILD_ROSTER_UPDATE")
  local kosG, toxicG, goatG = G.ns.ff.kos, G.ns.ff.toxic, G.ns.ff.goat
  local hold, fade = goatG.PLATE_HOLD, goatG.PLATE_FADE
  check(type(hold) == "number" and hold >= 2 and hold <= 6, "goat.PLATE_HOLD is a few seconds: " .. tostring(hold))
  check(type(fade) == "number" and fade >= 0.5 and fade <= 3, "goat.PLATE_FADE is a smooth fade: " .. tostring(fade))

  local plate1 = G.env.CreateFrame("Frame", "GoatFlashPlate1", G.env.UIParent)
  local plate2 = G.env.CreateFrame("Frame", "GoatFlashPlate2", G.env.UIParent)
  local plateForUnit, activePlates = {}, {}
  G.env.C_NamePlate = {
    GetNamePlateForUnit = function(u) return plateForUnit[u] end,
    GetNamePlates = function() return activePlates end,
  }

  local function bindPlate(unit, plate, who)
    plate.namePlateUnitToken = unit
    plateForUnit[unit] = plate
    G.units[unit] = who
    activePlates = {}
    for _, p in pairs(plateForUnit) do activePlates[#activePlates + 1] = p end
  end
  local function unbindPlate(unit, plate)
    plateForUnit[unit] = nil
    if plate then plate.namePlateUnitToken = nil end
    G.units[unit] = nil
    activePlates = {}
    for _, p in pairs(plateForUnit) do activePlates[#activePlates + 1] = p end
    G.fire("NAME_PLATE_UNIT_REMOVED", unit)
  end
  local function step(sec)
    local n = math.floor(sec * 10 + 0.5)
    for _ = 1, n do
      now = now + 0.1
      FakeGame.update(G, 0.1)
    end
  end

  local SORA = { name = "Sora Reed", class = "PRIEST", race = "Troll", level = 60, guid = "Player-1-SORA" }
  local TALA = { name = "Tala Moss", class = "DRUID", race = "Tauren", level = 60, guid = "Player-1-TALA" }

  -- 1. Marking someone yourself plays no goat sound -> no overhead goat icon
  G.slash("goat Sora Reed - clutch heals")
  G.files = {}
  bindPlate("nameplate1", plate1, SORA)
  G.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(#G.files == 0 and not shown(goatG.plates[plate1]), "marking yourself: no sound, no overhead goat icon")
  unbindPlate("nameplate1", plate1)

  -- 2. After cooldown, nameplate triggers goat sound -> shows at alpha 1, holds, smoothly fades, hides
  now = now + 3601
  G.files = {}
  bindPlate("nameplate1", plate1, SORA)
  G.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  local b1 = goatG.plates[plate1]
  check(#G.files == 1 and shown(b1), "goat sound on nameplate shows overhead goat badge")
  check(b1:GetAlpha() == 1, "starts at full opacity: " .. tostring(b1:GetAlpha()))

  step(hold - 0.5)
  check(shown(b1) and b1:GetAlpha() == 1, "still at full opacity during hold: " .. tostring(b1:GetAlpha()))

  step(0.5 + fade * 0.5)
  check(shown(b1) and b1:GetAlpha() < 0.9 and b1:GetAlpha() > 0.1,
    "smoothly fading mid-fade: " .. tostring(b1:GetAlpha()))

  step(fade * 0.5 + 0.2)
  check(not shown(b1), "hides cleanly once fade completes")
  check(b1:GetAlpha() == 1 and G.updaters[b1] == nil, "resets alpha to 1 and detaches OnUpdate on hide")

  -- 3. Re-appearing nameplate within the 1-hour cooldown (no sound) stays hidden (not distracting)
  unbindPlate("nameplate1", plate1)
  bindPlate("nameplate1", plate1, SORA)
  G.files = {}
  G.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(#G.files == 0 and not shown(b1), "no sound within cooldown: overhead goat stays hidden")

  -- 4. Already-visible nameplate flashes immediately when goat sound triggers via mouseover / target / combat log
  now = now + 3601
  G.files = {}
  G.units.mouseover = SORA
  G.fire("UPDATE_MOUSEOVER_UNIT")
  G.units.mouseover = nil
  check(#G.files == 1 and shown(b1) and b1:GetAlpha() == 1,
    "mouseover bleat pops goat icon onto already-visible nameplate")
  step(hold + fade + 0.2)
  check(not shown(b1), "mouseover-triggered overhead goat fades out cleanly")

  -- 5. Sound fires BEFORE nameplate appears (e.g. behind you in combat log): turning around within window shows remaining fade
  unbindPlate("nameplate1", plate1)
  now = now + 3601
  G.files = {}
  log(G, SORA.guid, SORA.name)
  check(#G.files == 1, "combat log plays goat sound before nameplate exists")
  now = now + hold + fade * 0.5
  bindPlate("nameplate1", plate1, SORA)
  G.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(shown(b1) and b1:GetAlpha() < 0.7 and b1:GetAlpha() > 0.2,
    "turning toward them mid-fade shows remaining fade alpha: " .. tostring(b1:GetAlpha()))
  step(fade * 0.5 + 0.2)
  check(not shown(b1), "finishes fading out on schedule")

  -- And if nameplate appears AFTER the flash window already elapsed, it does not pop up
  unbindPlate("nameplate1", plate1)
  now = now + 3601
  G.files = {}
  log(G, SORA.guid, SORA.name)
  check(#G.files == 1, "combat log plays goat sound")
  now = now + hold + fade + 1
  bindPlate("nameplate1", plate1, SORA)
  G.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(not shown(b1), "past the flash window: nameplate stays goat-free")
  unbindPlate("nameplate1", plate1)

  -- 6. GOATED alerts OFF: no sound, no overhead goat on nameplate (portrait goat still shows)
  G.db().goatAlerts = false
  now = now + 3601
  G.files = {}
  bindPlate("nameplate1", plate1, SORA)
  G.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  setTarget(G, SORA)
  check(#G.files == 0 and not shown(b1), "alerts off: no sound, no overhead goat")
  check(shown(goatG.frames.target), "alerts off: target portrait goat still shows")
  setTarget(G, nil)
  unbindPlate("nameplate1", plate1)
  G.db().goatAlerts = nil

  -- 7. Two GOATED players spotted within NEAR_GAP (5s): both get overhead goat even when second sound is throttled
  G.slash("goat Tala Moss - great tank")
  now = now + 3601
  G.files = {}
  bindPlate("nameplate1", plate1, SORA)
  bindPlate("nameplate2", plate2, TALA)
  G.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  G.fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
  check(#G.files == 1, "one bleat shared within NEAR_GAP")
  check(shown(goatG.plates[plate1]) and shown(goatG.plates[plate2]),
    "both freshly alerted GOATED players get their overhead goat")
  step(hold + fade + 0.2)
  check(not shown(goatG.plates[plate1]) and not shown(goatG.plates[plate2]), "both fade out cleanly")

  -- 8. Clearing a GOATED mark mid-fade immediately hides the badge and cancels the flash
  now = now + 3601
  G.files = {}
  G.fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
  check(shown(goatG.plates[plate2]), "Tala flashing")
  step(1)
  G.slash("goat clear Tala Moss")
  check(not shown(goatG.plates[plate2]) and G.updaters[goatG.plates[plate2]] == nil,
    "clearing GOATED mid-fade immediately hides badge and detaches OnUpdate")

  -- 9. Plate removed mid-fade resets alpha cleanly so next flash starts at 1.0; Toxic & KoS stay permanent
  G.slash("toxic Sora Reed - ninja")
  now = now + 3601
  G.files = {}
  G.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  check(shown(goatG.plates[plate1]) and shown(toxicG.plates[plate1]), "both goat (flashing) and toxic (permanent) show")
  step(hold + fade * 0.5)
  check(goatG.plates[plate1]:GetAlpha() < 0.7, "goat is mid-fade")
  unbindPlate("nameplate1", plate1)
  check(not shown(goatG.plates[plate1]) and goatG.plates[plate1]:GetAlpha() == 1 and G.updaters[goatG.plates[plate1]] == nil,
    "plate removed mid-fade resets alpha to 1 and detaches OnUpdate")
  bindPlate("nameplate1", plate1, SORA)
  G.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  step(fade + 1)
  check(not shown(goatG.plates[plate1]) and shown(toxicG.plates[plate1]),
    "toxic stays permanent while goat fades away")
  check(#FakeGame.tainted(G) == 0, "zero Blizzard frame taint during goat overhead flash")
end
