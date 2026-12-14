-- GOATED, the guild's marks for quality players outside it, on pretend clients (run by kos.test.ts). Two guildmates:
-- every addon message one sends reaches the other.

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
  env.PlaySoundFile = function(path, channel) c.files[#c.files + 1] = { path = path, channel = channel } return true end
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

-- the header's goat button marks the target
setTarget(A, { name = "Bo Reed", class = "ROGUE", level = 20, guid = "Player-1-O" })
check(view.goatButton, "a goat button in the header")
FakeGame.click(A, view.goatButton)
check(A.db().goated["bo reed"] and A.db().goated["bo reed"].state == "goated", "marks the target")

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
