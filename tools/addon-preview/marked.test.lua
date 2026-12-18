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
    if l.text._shown then
      out[#out + 1] = l.text._text .. (l.a._shown and (" " .. l.a._text) or "") .. (l.b._shown and (" " .. l.b._text) or "")
    end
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
check(rowOf("Sneaky Stabsworth", "attacker").pickFill:IsShown(), "the picked row is lit")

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

-- ------------------------------------------- the header's icons filter the list --
hit(A, "Player-1-V", "Vex Vandal", "Rogue", "Human")
run(2)
A.slash("toxic Loud Mouth - spams trade")
A.slash("goat Good Egg - healed us")
A.slash("kos Bad Apple - ganker")
run(2)
A.ns.ff.panel.open("Kos")

local skull, tox, gold = view.markButton, view.toxicButton, view.goatButton
check(skull.icon._texture == "Interface\\AddOns\\FantasyForce\\Media\\Kos"
  and tox.icon._texture == "Interface\\AddOns\\FantasyForce\\Media\\Toxic"
  and gold.icon._texture == "Interface\\AddOns\\FantasyForce\\Media\\Goat", "three icons")

local function headings()
  local out = {}
  for _, d in ipairs(view.items) do
    if d.header then out[#out + 1] = d.cat end
  end
  return table.concat(out, ",")
end
local ALL = "Attacked you,Kill on sight,Toxic,GOATED"
local function lit(b) return b.on and b.glow:IsShown() and b.icon._alpha == 1 end
local function dim(b) return not b.on and not b.glow:IsShown() and b.icon._alpha < 1 and not b.icon._desaturated end
local function tip(b)
  b._scripts.OnEnter(b)
  return tostring(A.tooltip._text) .. "|" .. FakeGame.serialize(A.tooltip._lines or {})
end

check(headings() == ALL, "none picked shows all: " .. headings())
check(skull:IsEnabled() and tox:IsEnabled() and gold:IsEnabled(), "clickable with no target")
check(dim(skull) and dim(tox) and dim(gold), "none picked: all dim, none greyed")
check(tip(gold):find("^GOATED|") and tip(gold):find("Show only GOATED players. Click again to show all.", 1, true),
  "the tooltip names the filter and the click: " .. tip(gold))
check(tip(skull):find("^Kill on sight|") and tip(skull):find("who attacked you", 1, true), "the skull's: " .. tip(skull))
check(tip(tox):find("^Toxic|") and tip(tox):find("Show only toxic players.", 1, true), "toxic's: " .. tip(tox))

-- marking is the other controls' job now: a click marks nobody
setTarget(A, { name = "Itz Shifty", class = "DRUID", race = "Night Elf", level = 32, guid = "Player-1-S" })
FakeGame.click(A, gold)
check(not A.db().goated["itz shifty"] and not A.db().kos["itz shifty"], "a header icon marks nobody")
check(headings() == "GOATED", "one picked: " .. headings())
check(lit(gold) and dim(skull) and dim(tox), "the picked one is lit and ringed")
check(view.footer._text:find("Showing GOATED only", 1, true), "the footer says so: " .. view.footer._text)
check(paneHas("Good Egg"), "the pane follows the list:\n" .. pane())

FakeGame.click(A, tox)
check(headings() == "Toxic,GOATED", "two picked: " .. headings())
check(view.footer._text:find("Showing toxic and GOATED only", 1, true), "both in the footer: " .. view.footer._text)

FakeGame.click(A, gold)
FakeGame.click(A, tox)
check(headings() == ALL, "none picked again: " .. headings())
check(not view.footer._text:find("Showing", 1, true), "no filter in the footer: " .. view.footer._text)

FakeGame.click(A, skull)
check(headings() == "Attacked you,Kill on sight", "attackers go with the skull: " .. headings())
check(view.footer._text:find("Showing attackers and kill on sight only", 1, true), "said: " .. view.footer._text)
FakeGame.click(A, gold)
check(headings() == "Attacked you,Kill on sight,GOATED", "skull and goat: " .. headings())
setTarget(A, nil)

-- kept across a reload
local R = mk("Azujin Rimetusk", "SHAMAN", "Player-1-A", { db = A.db(), sendAddon = function() return 0 end })
clients[#clients] = nil
R.fire("PLAYER_LOGIN")
R.slash("marked")
local rview = R.ns.ff.views.Kos
check(lit(rview.markButton) and lit(rview.goatButton) and dim(rview.toxicButton), "the filters are kept over a reload")
for _, d in ipairs(rview.items) do check(not d.toxic, "still filtered") end
FakeGame.click(A, skull)
FakeGame.click(A, gold)
check(not next(A.db().windows.kosFilters or {}), "and none is kept as none")

-- what a filtered list says when it's empty
local E = mk("Azujin Rimetusk", "SHAMAN", "Player-1-A", { db = {}, sendAddon = function() return 0 end })
clients[#clients] = nil
E.fire("PLAYER_LOGIN")
E.slash("marked")
local eview = E.ns.ff.views.Kos
FakeGame.click(E, eview.goatButton)
check(eview.empty._text:find("Showing GOATED only", 1, true) and eview.empty._text:find("/ff goat", 1, true),
  "an empty filter says what it shows: " .. eview.empty._text)
check(eview.footer._text:find("Showing GOATED only", 1, true), "footer too")

-- the controller: our own buttons, nothing of the game's touched
local P = mk("Azujin Rimetusk", "SHAMAN", "Player-1-A", { db = {}, sendAddon = function() return 0 end, gamepad = true })
clients[#clients] = nil
P.fire("PLAYER_LOGIN")
P.slash("goat Good Egg")
P.slash("toxic Loud Mouth")
P.slash("marked")
local pview = P.ns.ff.views.Kos
local hooks, taints, specials = #P.hooks, #P.taint, #P.env.UISpecialFrames
FakeGame.click(P, pview.goatButton)
FakeGame.click(P, pview.toxicButton)
FakeGame.click(P, pview.goatButton)
check(lit(pview.toxicButton) and dim(pview.goatButton), "the controller cursor's click filters")
check(#P.hooks == hooks and #P.taint == taints and #P.env.UISpecialFrames == specials
  and #FakeGame.tainted(P) == 0, "nothing tainting: " .. table.concat(FakeGame.tainted(P), ", "))

-- a player marked from the pane, or opened for a reason, is listed even when the filter left their list out
hit(P, "Player-1-W", "Wild Jab", "Rogue", "Human")
run(2)
FakeGame.click(P, pview.toxicButton)
FakeGame.click(P, pview.markButton)
for _, r in ipairs(pview.rows) do
  if r._shown and r.data and r.data.attacker then FakeGame.click(P, r) break end
end
for _, l in ipairs(pview.detail.lines) do
  local b = l.button
  if b and b._shown and b.spec and b.spec.label == "Mark toxic" then FakeGame.click(P, b) break end
end
check(pview.pick == "t:wild jab" and lit(pview.toxicButton) and lit(pview.markButton),
  "marking from the pane adds that list to the filter: " .. tostring(pview.pick))
FakeGame.click(P, pview.toxicButton)
P.ns.ff.kos.editReason(P.ns.ff.goat, P.ns.ff.goat.find("Good Egg"))
check(pview.pick == "g:good egg" and lit(pview.goatButton), "so does Add a reason: " .. tostring(pview.pick))

-- the other ways to mark still do
setTarget(A, { name = "Itz Shifty", class = "DRUID", race = "Night Elf", level = 32, guid = "Player-1-S" })
A.env.FantasyForce_MarkTarget()
check(A.db().kos["itz shifty"].state == "kos", "the key binding marks")
setTarget(A, nil)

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
A.slash("kos camps the flight master")
check(A.db().kos["calm orc"].reason == "camps the flight master" and not A.db().kos["camps the flight master"],
  "/ff kos <reason> is for the target, no dash needed")
A.db().kos["goated tour guide"] = { name = "Goated Tour Guide", by = "Grukka", state = "cleared", reason = "", added = 5, updated = 5 }
A.slash("kos goated tour guide")
check(A.db().kos["calm orc"].reason == "goated tour guide", "even words an older version took for a name")
A.db().kos["goated tour guide"] = nil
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

-- craft request pop-ups, the stack of them: the game's alerts take the click (it opens the request), and dragged by
-- any part, the column moves with it (craft-alerts.test.lua has the rest)
local asks = A.ns.ff.asks
local function queue(n)
  for i = 1, n do
    asks.toastQueue[#asks.toastQueue + 1] = { kind = "new", id = "x" .. i,
      r = { asker = "Grukka Bonesaw", key = "Alchemy:1", prof = "Alchemy", qty = i, state = "open", created = now } }
  end
  asks.showToasts()
end
local function settle(c) for _ = 1, 20 do FakeGame.update(c, 0.1) end end -- their places ease in over a moment
queue(2)
local one, two = asks.toastsShown[1], asks.toastsShown[2]
check(shown(one) and shown(two), "two pop-ups")
check(one._drag and one.close and one._scripts.OnClick, "dragged by any part, clicked to open, an X to close")
drag(A, one, one, 200, 600)
settle(A)
local at = A.db().windows.CraftNotice
check(at, "where they were dragged is kept")
check(one:GetLeft() == 200 and one:GetTop() == 600, "the first stays where dropped: " .. one:GetLeft() .. " " .. one:GetTop())
check(two:GetLeft() == 200 and two:GetTop() == 600 - asks.TOAST_GAP, "the rest follow it")
drag(A, two, two, 300, 400)
settle(A)
check(two:GetLeft() == 300 and two:GetTop() == 400 and one:GetTop() == 400 + asks.TOAST_GAP,
  "dragging the second moves the stack by it")
FakeGame.click(A, one)
settle(A)
check(not one.alert and not shown(one) and A.ns.ff.panel.current == "Crafts", "a click opens the request")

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
