-- The Marked tab, who can be marked, the movable notices, the key bindings and the Options switches, on pretend
-- clients (run by kos.test.ts). Two guildmates: every addon message one sends reaches the other.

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
  { name = "Grukka Bonesaw", class = "WARRIOR", level = 40, online = true, rank = "Member", rankIndex = 3 },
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
  env.TargetFrame = env.CreateFrame("Frame", "TargetFrame", env.UIParent)
  env.TargetFrame.portrait = env.TargetFrame:CreateTexture(nil, "ARTWORK")
  clients[#clients + 1] = c
  return c
end

-- Puts a player in a client's "target" unit (nil: no target). t.friendly: can't be attacked; t.faction: theirs.
local function setTarget(c, t)
  local env = c.env
  c.base = c.base or { UnitName = env.UnitName, UnitClass = env.UnitClass, UnitRace = env.UnitRace,
    UnitLevel = env.UnitLevel, GetGuildInfo = env.GetGuildInfo, UnitGUID = env.UnitGUID,
    UnitFactionGroup = env.UnitFactionGroup }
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
  env.UnitFactionGroup = function(u) if is(u) and t.faction then return t.faction end return base.UnitFactionGroup(u) end
  c.fire("PLAYER_TARGET_CHANGED")
end

local function said(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end

local function shown(f) return f and f._shown and true or false end

-- An enemy player's hit on the client's player, as the combat log tells it.
local function hit(c, guid, name, class, race)
  c.env.CombatLogGetCurrentEventInfo = function()
    return 0, "SWING_DAMAGE", false, guid, name, 0x548, 0, c.env.UnitGUID("player"), c.name, 0x511
  end
  c.env.GetPlayerInfoByGUID = function(g)
    if g == guid then return class, class:upper(), race, race, 2, name, "" end
  end
  c.fire("COMBAT_LOG_EVENT_UNFILTERED")
end

local A = mk("Azujin Rimetusk", "SHAMAN", "Player-1-A")
local B = mk("Grukka Bonesaw", "WARRIOR", "Player-1-B")
for _, c in ipairs(clients) do
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(30)

-- ------------------------------------------------------------ the Marked tab --
local view = A.ns.ff.views.Kos
local function names()
  local out = {}
  for _, d in ipairs(view.items) do
    out[#out + 1] = d.header and ("[" .. tostring(d.cat) .. "]") or (d.mark or d.attacker or d.toxic).name
  end
  return table.concat(out, ",")
end
local function rowOf(name, kind)
  for _, r in ipairs(view.rows) do
    local d = r._shown and r.data
    local p = d and d[kind]
    if p and p.name == name then return r end
  end
  error("no " .. kind .. " row for " .. name .. ": " .. names(), 2)
end
local function headerRow(cat)
  for _, r in ipairs(view.rows) do
    if r._shown and r.data and r.data.header and r.data.cat == cat then return r end
  end
  error("no heading " .. cat .. ": " .. names(), 2)
end
-- the detail pane, as text; and its button by label
local function pane()
  local d = view.detail
  local out = {}
  if d.name._shown then out[#out + 1] = d.name._text end
  if d.sub._shown then out[#out + 1] = d.sub._text end
  for _, l in ipairs(d.lines) do
    if l.text._shown then out[#out + 1] = l.text._text .. (l.a._shown and (" " .. l.a._text) or "") end
  end
  if d.none._shown then out[#out + 1] = d.none._text end
  return table.concat(out, "\n")
end
local function paneHas(text) return pane():find(text, 1, true) and true or false end
local function button(label)
  for _, l in ipairs(view.detail.lines) do
    local b = l.button
    if b and b._shown and b.spec and b.spec.label == label then return b end
  end
  return nil
end
local function press(label)
  local b = button(label)
  check(b, "no " .. label .. " button in the pane:\n" .. pane())
  FakeGame.click(A, b)
end
local function reasonBox() return view.reasonBox end

A.slash("marked")
check(view.detail, "the Marked tab has a detail pane")
check(paneHas("") and not button("Clear"), "nothing to pick yet")

hit(A, "Player-1-R", "Sneaky Stabsworth", "Rogue", "Human")
run(2)
A.slash("kos Bob Loblaw - camps the flight master")
run(2)
check(names() == "[Attacked you],Sneaky Stabsworth,[Kill on sight],Bob Loblaw", "the lists: " .. names())
local head = headerRow("Kill on sight")
check(head.icon._texture == "Interface\\Buttons\\UI-MinusButton-Up" and head.right._text:find("1", 1, true),
  "headings look like the other tabs': a fold button and a count")
FakeGame.click(A, head)
check(names() == "[Attacked you],Sneaky Stabsworth,[Kill on sight]", "and fold: " .. names())
FakeGame.click(A, headerRow("Kill on sight"))

-- a click picks, it marks nobody
FakeGame.click(A, rowOf("Sneaky Stabsworth", "attacker"))
check(A.db().kos["sneaky stabsworth"] == nil, "clicking an attacker only picks them")
check(paneHas("Sneaky Stabsworth") and paneHas("Human Rogue") and paneHas("Attacked you just now"),
  "the pane says who they are:\n" .. pane())
check(button("Mark kill on sight") and button("Mark toxic") and not button("Clear"), "with the two ways to mark")
check(not shown(reasonBox()), "no reason box before they're marked")
check(rowOf("Sneaky Stabsworth", "attacker").sel:IsShown(), "the picked row is lit")

press("Mark kill on sight")
check(A.db().kos["sneaky stabsworth"] and A.db().kos["sneaky stabsworth"].state == "kos", "the button marks them")
check(paneHas("Sneaky Stabsworth") and paneHas("Kill on sight") and paneHas("Marked by Azujin Rimetusk")
  and paneHas("just now"), "and the pane stays on them, saying who marked them and when:\n" .. pane())
check(button("Clear") and not button("Mark kill on sight"), "with Clear")

-- the reason, typed in the pane
local box = reasonBox()
check(shown(box) and box:GetText() == "", "an empty reason box")
box:SetFocus()
box:SetText("ganks at the crossroads")
view.detail.offset = 0
A.ns.ff.ui.render(view) -- a redraw (a guildmate's message) keeps what's being typed
check(box:GetText() == "ganks at the crossroads", "a redraw leaves typing alone")
box._scripts.OnEnterPressed(box)
check(A.db().kos["sneaky stabsworth"].reason == "ganks at the crossroads" and not box:HasFocus(), "Enter saves it")
run(10)
check(B.db().kos["sneaky stabsworth"].reason == "ganks at the crossroads", "for the guild")
FakeGame.click(A, rowOf("Bob Loblaw", "mark"))
check(box:GetText() == "camps the flight master", "another pick shows its own reason")

-- kills by guildmates, and how long ago in whole words
local k = A.db().kos["bob loblaw"]
k.kills = { ["Azujin Rimetusk"] = 2, ["Grukka Bonesaw"] = 3 }
now = now + 5 * 3600
A.ns.ff.ui.render(view)
check(paneHas("Kills by guildmates 5") and paneHas("Grukka Bonesaw 3") and paneHas("Azujin Rimetusk 2"),
  "the pane lists the kills:\n" .. pane())
check(paneHas("5 hours ago"), "times in full words:\n" .. pane())

press("Clear")
check(A.db().kos["bob loblaw"].state == "cleared", "Clear clears")
run(10)
check(B.db().kos["bob loblaw"].state == "cleared", "for the guild")

-- toxic: marked from the pane, its reason edited the same way, cleared
hit(A, "Player-1-J", "Jerk Face", "Mage", "Orc")
run(2)
FakeGame.click(A, rowOf("Jerk Face", "attacker"))
press("Mark toxic")
check(A.db().toxic["jerk face"].state == "toxic" and A.db().kos["jerk face"] == nil, "Mark toxic marks them toxic")
check(paneHas("Toxic") and paneHas("Marked by Azujin Rimetusk"), "and shows the mark:\n" .. pane())
box:SetFocus()
box:SetText("ninja looter")
box._scripts.OnEnterPressed(box)
check(A.db().toxic["jerk face"].reason == "ninja looter", "a toxic reason is saved the same way")
press("Clear")
check(A.db().toxic["jerk face"].state == "cleared", "and cleared")

-- no hidden clicks
local r = rowOf("Sneaky Stabsworth", "mark")
A.shift = true
r._scripts.OnClick(r, "RightButton")
A.shift = nil
check(A.db().kos["sneaky stabsworth"].state == "kos", "a shift-right-click clears nothing")
check(not view.footer._text:find("Shift", 1, true), "and the footer doesn't speak of one: " .. view.footer._text)

-- the header's icon buttons
local skull, tox = view.markButton, view.toxicButton
check(skull.icon._texture == "Interface\\AddOns\\FantasyForce\\Media\\Kos"
  and tox.icon._texture == "Interface\\AddOns\\FantasyForce\\Media\\Toxic", "Mark target and Mark toxic are icons")
check(not skull:IsEnabled() and not tox:IsEnabled() and skull.icon._desaturated, "greyed with no target")
setTarget(A, { name = "Itz Shifty", class = "DRUID", race = "Night Elf", level = 32, guid = "Player-1-S" })
check(skull:IsEnabled() and tox:IsEnabled() and not skull.icon._desaturated, "lit with a player targeted")
skull._scripts.OnEnter(skull)
check(A.tooltip._text == "Mark target kill on sight", "with a tooltip: " .. tostring(A.tooltip._text))
FakeGame.click(A, skull)
check(A.db().kos["itz shifty"].state == "kos", "and they mark")
setTarget(A, nil)
check(not skull:IsEnabled(), "grey again when the target's gone")

-- ------------------------------------------------ kill on sight is for enemies --
local FRIEND = { name = "Kind Soul", class = "PRIEST", race = "Human", level = 20, guid = "Player-1-K", friendly = true }
setTarget(A, FRIEND)
A.slash("guild")
local from = #A.chat + 1
A.slash("kos")
check(A.db().kos["kind soul"] == nil and A.ns.ff.panel.current == "Kos",
  "/ff kos with a friendly target opens the Marked tab")
A.slash("kos - ran off")
check(A.db().kos["kind soul"] == nil and said(A, "Kind Soul isn't an enemy.", from), "a reason doesn't force it")
from = #A.chat + 1
FakeGame.click(A, skull)
check(A.db().kos["kind soul"] == nil and said(A, "Kind Soul isn't an enemy.", from), "nor the button")
from = #A.chat + 1
A.env.FantasyForce_MarkTarget()
check(A.db().kos["kind soul"] == nil and said(A, "Kind Soul isn't an enemy.", from), "nor the key")
from = #A.chat + 1
A.slash("kos kind soul")
check(A.db().kos["kind soul"] == nil and said(A, "Kind Soul isn't an enemy.", from), "nor their name while targeted")
A.slash("toxic - spams trade")
check(A.db().toxic["kind soul"] and A.db().toxic["kind soul"].state == "toxic", "toxic still takes a friend")
-- the other faction is the enemy even when they can't be attacked just now
setTarget(A, { name = "Calm Orc", class = "WARRIOR", guid = "Player-1-O", friendly = true, faction = "Horde" })
A.slash("kos")
check(A.db().kos["calm orc"] and A.db().kos["calm orc"].state == "kos", "an unflagged enemy player can be marked")
-- a mark already made can still have its reason changed, however they stand now
setTarget(A, { name = "Calm Orc", class = "WARRIOR", guid = "Player-1-O", friendly = true })
A.slash("kos - camps")
check(A.db().kos["calm orc"].reason == "camps", "an existing mark's reason changes")
setTarget(A, nil)

-- ---------------------------------------------------------- movable notices --
local function drag(c, handle, frame, x, y)
  check(handle and handle:IsMouseEnabled() and handle._drag, "a handle to drag by")
  handle._scripts.OnDragStart(handle)
  frame:ClearAllPoints()
  frame:SetPoint("TOPLEFT", c.env.UIParent, "BOTTOMLEFT", x, y)
  handle._scripts.OnDragStop(handle)
end
hit(A, "Player-1-D", "Dire Stranger", "Rogue", "Undead")
local toast = A.env.FantasyForceKosToast
check(shown(toast) and not toast:IsMouseEnabled(), "clicks go through the attacked-by notice")
check(toast.mark and shown(toast.mark), "its button still there")
drag(A, toast.handle, toast, 100, 500)
local pos = A.db().windows.KosNotice
check(pos and pos.x == 100 and pos.y == 500, "where it was dragged is kept")
-- and it's there after a reload
local A2 = mk("Azujin Rimetusk", "SHAMAN", "Player-1-A", { db = A.db() })
clients[#clients] = nil
A2.fire("PLAYER_LOGIN")
hit(A2, "Player-1-E", "Other Stranger", "Rogue", "Undead")
local t2 = A2.env.FantasyForceKosToast
check(t2:GetLeft() == 100 and t2:GetTop() == 500, "it comes back there: " .. tostring(t2:GetLeft()) .. " " .. tostring(t2:GetTop()))

-- craft request notices, the stack of them
local asks = A.ns.ff.asks
local function queue(n)
  for i = 1, n do
    asks.toastQueue[#asks.toastQueue + 1] = { kind = "new", id = "x" .. i,
      r = { asker = "Grukka Bonesaw", key = "Alchemy:1", prof = "Alchemy", qty = i, state = "open", created = now } }
  end
  asks.showToasts()
end
queue(2)
local one, two = asks.toastsShown[1], asks.toastsShown[2]
check(shown(one) and shown(two), "two notices")
check(not one:IsMouseEnabled() and one.open and one.open:IsShown() and one.close, "clicks go through but for its buttons")
drag(A, one.handle, one, 200, 600)
local at = A.db().windows.CraftNotice
check(at, "where they were dragged is kept")
check(one:GetLeft() == 200 and one:GetTop() == 600, "the first stays where dropped: " .. one:GetLeft() .. " " .. one:GetTop())
check(two:GetLeft() == 200 and two:GetTop() == 600 - asks.TOAST_GAP, "the rest follow it")
drag(A, two.handle, two, 300, 400)
check(two:GetLeft() == 300 and two:GetTop() == 400 and one:GetTop() == 400 + asks.TOAST_GAP,
  "dragging the second moves the stack by it")
FakeGame.click(A, one.open)
check(not one.alert and A.ns.ff.panel.current == "Crafts", "Open opens the request")

-- ------------------------------------------------------------- key bindings --
local xml = BINDINGS_XML
check(xml:find('name="FANTASYFORCE_OPEN"', 1, true) and xml:find("FantasyForce_ToggleWindow()", 1, true), "a key to open")
check(xml:find('name="FANTASYFORCE_KOSLAST"', 1, true) and xml:find("FantasyForce_MarkLast()", 1, true), "a key for last")
check(A.env.BINDING_NAME_FANTASYFORCE_OPEN == "Open Fantasy Force", "named")
check(A.env.BINDING_NAME_FANTASYFORCE_KOSLAST == "Mark last attacker kill on sight", "named")
local win = A.ns.ff.panel.frame
win:Hide()
A.env.FantasyForce_ToggleWindow()
check(win:IsShown(), "the key opens the window")
A.env.FantasyForce_ToggleWindow()
check(not win:IsShown(), "and closes it")
A.env.FantasyForce_MarkLast()
check(A.db().kos["dire stranger"] and A.db().kos["dire stranger"].state == "kos", "the key marks the last attacker")

-- ----------------------------------------------------------- Options switches --
A.slash("options")
local o = A.ns.ff.panel.options
check(o.kosAlerts and o.kosAlerts:GetChecked() and o.titheTips and o.titheTips:GetChecked(), "both switches, on")
FakeGame.click(A, o.kosAlerts)
check(A.db().kosAlerts == false, "off")
from = #A.chat + 1
toast:Hide()
hit(A, "Player-1-F", "Quiet Foe", "Rogue", "Undead")
check(not said(A, "Attacked by", from) and not shown(toast), "off: an attack says nothing")
check(A.ns.ff.kos.last.name == "Quiet Foe", "but /ff kos last still knows them")
A.slash("kos alerts on")
check(o.kosAlerts:GetChecked(), "the command moves the switch")
hit(A, "Player-1-G", "Loud Foe", "Rogue", "Undead")
check(said(A, "Attacked by", from) and shown(toast), "on again")
FakeGame.click(A, o.titheTips)
check(A.db().titheTips == false and not A.ns.tithe.tipsOn(), "Tithe tooltip lines off")
A.slash("tithe tips on")
check(o.titheTips:GetChecked(), "the command moves the switch")
