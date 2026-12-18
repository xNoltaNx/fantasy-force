-- The mark buttons on the target's portrait, and the box that asks why (run by kos.test.ts). A friendly player gets
-- the toxic button at the portrait's top left and the GOATED goat at its top right, at one height; an enemy the
-- kill-on-sight skull, and never toxic; each turns into its badge in place. Clicking one opens our own small box: type why, Enter marks, Escape cancels; a badge
-- already set opens it again with its reason, to change it or clear it. Two guildmates on Forever's controller
-- interface: every addon message one sends reaches the other.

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
  -- the players the game shows, by unit token; hostile ones can be attacked
  c.units = {}
  local base = { UnitName = env.UnitName, UnitClass = env.UnitClass, UnitRace = env.UnitRace,
    UnitLevel = env.UnitLevel, GetGuildInfo = env.GetGuildInfo }
  env.UnitExists = function(u) return u == "player" or c.units[u] ~= nil end
  env.UnitIsPlayer = function(u) return u == "player" or c.units[u] ~= nil end
  env.UnitIsUnit = function(a, b) return a == b end
  env.UnitCanAttack = function(_, u) return c.units[u] ~= nil and c.units[u].hostile == true end
  env.UnitName = function(u) if c.units[u] then return c.units[u].name end return base.UnitName(u) end
  env.UnitClass = function(u) local t = c.units[u] if t then return t.class, t.class end return base.UnitClass(u) end
  env.UnitRace = function(u) local t = c.units[u] if t then return t.race, t.race end return base.UnitRace(u) end
  env.UnitLevel = function(u) if c.units[u] then return c.units[u].level end return base.UnitLevel(u) end
  env.GetGuildInfo = function(u) if c.units[u] then return c.units[u].guild end return base.GetGuildInfo(u) end
  env.UnitGUID = function(u) if u == "player" then return guid end return c.units[u] and c.units[u].guid end
  -- Forever's target frame: 232 by 100, its round portrait 58 across at the top right
  local tf = env.CreateFrame("Button", "TargetFrame", env.UIParent)
  tf:SetSize(232, 100)
  tf:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 20, -20)
  tf.TargetFrameContainer = env.CreateFrame("Frame", nil, tf)
  tf.TargetFrameContainer:SetAllPoints(tf)
  local p = tf.TargetFrameContainer:CreateTexture(nil, "BACKGROUND")
  p:SetSize(58, 58)
  p:SetPoint("TOPRIGHT", tf, "TOPRIGHT", -26, -19)
  tf.TargetFrameContainer.Portrait = p
  env.TargetFrame = tf
  clients[#clients + 1] = c
  return c
end

local function setTarget(c, t)
  c.units.target = t
  c.fire("PLAYER_TARGET_CHANGED")
end

local function shown(f) return f and f._shown and true or false end

local function said(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end

-- Where a frame of ours sits against the portrait: its centre less the portrait's, in the game's units.
local function offset(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  local pl, pb, pw, ph = FakeGame.rect(c, c.env.TargetFrame.TargetFrameContainer.Portrait)
  check(l and pl, "placed")
  return (l + w / 2) - (pl + pw / 2), (b + h / 2) - (pb + ph / 2)
end

local A = mk("Azujin Rimetusk", "SHAMAN", "Player-1-A", { gamepad = true })
local B = mk("Kettle Black", "WARRIOR", "Player-1-B", { gamepad = true })
for _, c in ipairs(clients) do
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(30)

local kos, toxic, goat = A.ns.ff.kos, A.ns.ff.toxic, A.ns.ff.goat
local RAUFFLE = { name = "Rauffle Earthmender", class = "SHAMAN", race = "Tauren", level = 60, guid = "Player-1-R" }

-- ------------------------------------------------------------ a friendly player --
setTarget(A, RAUFFLE)
local skull = kos.frames.target.markButton
local toxicButton = toxic.frames.target and toxic.frames.target.markButton
local goatButton = goat.frames.target and goat.frames.target.markButton
check(not shown(skull), "no skull on a friendly player")
check(shown(toxicButton) and shown(goatButton), "a toxic button and a GOATED button on a friendly player")
local RING_X = 2.5 -- the visible gold ring in Forever's FrameTexture sits ~2.5 units right of Portrait's centre
local tx, ty = offset(A, toxicButton)
local gx, gy = offset(A, goatButton)
check(tx < 0 and ty > 0, "the toxic button at the portrait's top left: " .. tx .. ", " .. ty)
local kx, ky = offset(A, skull)
check(math.abs(tx - kx) < 0.5 and math.abs(ty - ky) < 0.5, "where an enemy's skull goes (the Director, 18 Dec)")
check(math.abs(gy - ty) < 0.5, "the GOATED button at the toxic's height (the Director, 18 Dec): " .. gy .. ", " .. ty)
check(math.abs((gx + tx) / 2 - RING_X) < 0.5, "at the top right, mirrored about the ring's centre (+" .. RING_X .. "): "
  .. gx .. ", " .. tx)
-- clear of the game's own marks (MainlineTargetFrame.xml, as Forever lays it out): the raid-mark icon (26 across) is
-- centred on the portrait's top (right edge +13), the PvP icon's top is 17 under its centre, the level's ring lower still
check(gx - 13 >= 13, "the goat (26 across) clear of the raid-mark icon: its left at " .. (gx - 13))
check(gy - 13 > -17, "the goat (26 across) over the PvP icon: its bottom at " .. (gy - 13))
check(toxicButton.icon._texture == toxic.ICON and goatButton.icon._texture == goat.ICON, "each with its badge's picture")
check(toxicButton:GetParent() == A.env.UIParent and goatButton:GetParent() == A.env.UIParent,
  "our own frames, not the target frame's")

-- ------------------------------------------------------------ nobody to mark --
local function none(t, why)
  setTarget(A, t)
  check(not shown(skull) and not shown(toxicButton) and not shown(goatButton), "no button: " .. why)
end
none({ name = "Mira Dawnfeather", class = "PRIEST", guild = "Fantasy Force", level = 50, guid = "Player-1-M" }, "a guildmate")
none({ name = "Azujin Rimetusk", class = "SHAMAN", level = 33, guid = "Player-1-A" }, "yourself")
none(nil, "nobody targeted")

-- ------------------------------------------------------------ an enemy --
local GANKER = { name = "Itz Shifty", class = "DRUID", race = "Night Elf", level = 32, guid = "Player-1-S", hostile = true }
setTarget(A, GANKER)
check(shown(skull), "an enemy gets the skull")
local sx, sy = offset(A, skull)
check(sx < 0 and sy > 0, "at the portrait's top left, where it was: " .. sx .. ", " .. sy)
check(not shown(toxicButton) and not shown(goatButton), "and only the skull")

-- ------------------------------------------------------------ marked: the badge in the button's place --
local function same(a, b, what)
  local ax, ay = offset(A, a)
  local bx, by = offset(A, b)
  check(math.abs(ax - bx) < 0.5 and math.abs(ay - by) < 0.5, what .. ": the badge at " .. ax .. ", " .. ay
    .. ", its button at " .. bx .. ", " .. by)
end
A.slash("toxic Rauffle Earthmender - ninja looter")
setTarget(A, RAUFFLE)
check(shown(toxic.frames.target), "marked toxic: the toxic badge")
same(toxic.frames.target, toxicButton, "toxic")
check(shown(toxicButton) and toxicButton.icon._alpha == 0, "its button lies over it unseen, to change why")
check(shown(goatButton) and goatButton.icon._alpha > 0, "the goat still offered")
A.slash("goat Rauffle Earthmender - healed us")
check(shown(goat.frames.target) and shown(toxic.frames.target), "both marks: both badges")
same(goat.frames.target, goatButton, "GOATED")
local gbx, gby = offset(A, goat.frames.target)
local tbx, tby = offset(A, toxic.frames.target)
check(tbx < 0 and gbx > 0, "toxic left, GOATED right")
check(math.abs(gby - tby) < 0.5 and math.abs((gbx + tbx) / 2 - RING_X) < 0.5,
  "the two badges at one height, mirrored about the ring's centre: " .. tbx .. ", " .. tby .. " and " .. gbx .. ", " .. gby)
A.slash("toxic clear Rauffle Earthmender")
A.slash("goat clear Rauffle Earthmender")
check(not shown(toxic.frames.target) and not shown(goat.frames.target) and toxicButton.icon._alpha > 0
  and goatButton.icon._alpha > 0, "cleared: the buttons are back")
setTarget(A, GANKER)
A.slash("kos")
check(shown(kos.frames.target) and shown(skull) and skull.icon._alpha == 0, "the skull's badge too")
same(kos.frames.target, skull, "kill on sight")

-- ------------------------------------------------------------ toxic is never for an enemy --
-- The Director, 18 Dec: "we don't need to mark toxic for enemies, it's more for players who are shitty to group with".
local from = #A.chat + 1
A.slash("toxic - spams trade")
check(A.db().toxic["itz shifty"] == nil, "/ff toxic on an enemy marks nobody")
check(said(A, "can't mark Itz Shifty: toxic is for players on your side.", from), "and says why")
from = #A.chat + 1
A.env.FantasyForce_MarkToxic()
check(A.db().toxic["itz shifty"] == nil and said(A, "can't mark Itz Shifty", from), "nor does its key")
-- a toxic mark they have already (typed by name, or made before) stays on the list, and shows nowhere on them
setTarget(A, nil)
A.slash("toxic Itz Shifty - spams trade")
setTarget(A, GANKER)
check(A.db().toxic["itz shifty"].state == "toxic", "an enemy's toxic mark stays on the list")
check(not shown(toxic.frames.target) and not shown(toxicButton), "with no toxic badge or button on their portrait")
check(shown(kos.frames.target) and skull.icon._alpha == 0, "the skull alone, at the top left")
local plate = A.env.CreateFrame("Frame", nil, A.env.UIParent)
plate.namePlateUnitToken = "nameplate1"
A.env.C_NamePlate = { GetNamePlateForUnit = function(u) if u == "nameplate1" then return plate end end,
  GetNamePlates = function() return { plate } end }
A.units.nameplate1 = GANKER
A.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
check(shown(kos.plates[plate]) and not shown(toxic.plates[plate]), "their nameplate: the skull alone")
rawset(A.tooltip, "GetUnit", function() return GANKER.name, "target" end)
A.ttPost(A.tooltip)
local tip = FakeGame.serialize(A.tooltip._lines or {})
check(tip:find("Kill on sight", 1, true) and not tip:find("Toxic", 1, true), "their tooltip: kill on sight alone: " .. tip)
local menu = {}
for _, e in ipairs(kos.menuEntries(kos.unitInfo("target"))) do menu[#menu + 1] = e.label end
menu = table.concat(menu, ",")
check(menu == "Clear kill on sight,Mark GOATED,Add a reason...", "the tag menu: no toxic to mark or clear: " .. menu)
A.units.nameplate1 = nil
A.fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
A.slash("toxic clear Itz Shifty")
A.slash("kos clear")
setTarget(A, RAUFFLE)
A.slash("toxic Rauffle Earthmender - ninja looter")
same(toxic.frames.target, skull, "a friendly's toxic badge at the top left, where an enemy's skull goes")
A.slash("toxic clear Rauffle Earthmender")

-- ------------------------------------------------------------ the box that asks why --
local function box() return A.env.FantasyForceMarkBox end
local function enter() box().edit._scripts.OnEnterPressed(box().edit) end
local function escape() box().edit._scripts.OnEscapePressed(box().edit) end

setTarget(A, RAUFFLE)
FakeGame.click(A, toxicButton)
check(shown(box()) and box():GetParent() == A.env.UIParent, "clicking the toxic button opens our own box")
check(box().title._text == "Toxic: Rauffle", "titled with the mark and who: " .. tostring(box().title._text))
check(box().edit:HasFocus() and box().edit:GetText() == "", "the line to type why, empty and ready to type in")
check(box().ok:GetText() == "Mark" and shown(box().cancel) and not shown(box().clear), "Mark and Cancel")
check(not A.db().toxic["rauffle earthmender"] or A.db().toxic["rauffle earthmender"].state == "cleared", "nothing marked yet")
escape()
check(not shown(box()) and not box().edit:HasFocus(), "Escape cancels")
check(A.db().toxic["rauffle earthmender"].state == "cleared", "and marks nobody")

FakeGame.click(A, toxicButton)
box().edit:Type("ninja looted the Lionheart Helm")
local lines = #A.chat
enter()
local t = A.db().toxic["rauffle earthmender"]
check(t.state == "toxic" and t.reason == "ninja looted the Lionheart Helm" and t.by == "Azujin Rimetusk",
  "Enter marks them, with why")
check(not shown(box()) and not box().edit:HasFocus(), "and closes the box")
check(said(A, "is now marked toxic for the guild: ninja looted the Lionheart Helm", lines), "the chat line says so")
check(shown(toxic.frames.target) and toxicButton.icon._alpha == 0, "the button turned into the badge")
run(10)
local tb = B.db().toxic["rauffle earthmender"]
check(tb and tb.state == "toxic" and tb.reason == "ninja looted the Lionheart Helm" and tb.by == "Azujin Rimetusk",
  "shared with the guild, reason and all")

-- a mark already set: the badge opens the box with its reason, to change it or clear it
FakeGame.click(A, toxicButton)
check(shown(box()) and box().title._text == "Toxic: Rauffle" and box().edit:GetText() == "ninja looted the Lionheart Helm",
  "the badge opens the box with its reason")
check(box().ok:GetText() == "Save" and shown(box().clear) and shown(box().cancel), "Save, Clear and Cancel")
box().edit:SetText("")
box().edit:Type("ninja looted twice")
FakeGame.click(A, box().ok)
check(A.db().toxic["rauffle earthmender"].reason == "ninja looted twice" and A.db().toxic["rauffle earthmender"].by
  == "Azujin Rimetusk" and not shown(box()), "Save changes why, keeping who marked them")
run(10)
check(B.db().toxic["rauffle earthmender"].reason == "ninja looted twice", "for the guild")

-- the goat, with no reason
FakeGame.click(A, goatButton)
check(box().title._text == "GOATED: Rauffle" and box().edit:GetText() == "", "the goat's box, empty")
enter()
check(A.db().goated["rauffle earthmender"].state == "goated" and A.db().goated["rauffle earthmender"].reason == "",
  "a reason is optional")

-- Clear
FakeGame.click(A, goatButton)
check(shown(box().clear), "Clear on a goat that's set")
FakeGame.click(A, box().clear)
check(A.db().goated["rauffle earthmender"].state == "cleared" and not shown(box()), "Clear takes the mark off")
check(not shown(goat.frames.target) and shown(goatButton) and goatButton.icon._alpha > 0, "and the button is back")
run(10)
check(B.db().goated["rauffle earthmender"].state == "cleared", "for the guild")

-- the skull asks too
setTarget(A, GANKER)
FakeGame.click(A, skull)
check(box().title._text == "Kill on sight: Itz", "the skull's box: " .. tostring(box().title._text))
box().edit:Type("camps the flight path")
enter()
check(A.db().kos["itz shifty"].state == "kos" and A.db().kos["itz shifty"].reason == "camps the flight path",
  "marks kill on sight, with why")
run(10)
check(B.db().kos["itz shifty"].reason == "camps the flight path", "for the guild")
FakeGame.click(A, skull)
check(box().edit:GetText() == "camps the flight path" and shown(box().clear), "its badge opens it again")
FakeGame.click(A, box().cancel)
check(not shown(box()) and A.db().kos["itz shifty"].state == "kos", "Cancel changes nothing")
A.slash("kos clear Itz Shifty")

-- ------------------------------------------------------------ the box comes and goes --
setTarget(A, RAUFFLE)
FakeGame.click(A, toxicButton)
FakeGame.click(A, toxicButton)
check(not shown(box()), "a second click on its button closes it")
FakeGame.click(A, toxicButton)
FakeGame.click(A, goatButton)
check(shown(box()) and box().title._text == "GOATED: Rauffle", "the other button's click turns it to that mark")
setTarget(A, RAUFFLE)
check(shown(box()), "the same player targeted again keeps it")
setTarget(A, GANKER)
check(not shown(box()), "another target closes it")
setTarget(A, RAUFFLE)

-- Escape with the line not typed in: our binding while it's open, never the game's Escape list
FakeGame.click(A, toxicButton)
box().edit:ClearFocus()
for _, n in ipairs(A.env.UISpecialFrames) do check(n ~= box():GetName(), "it isn't in the game's Escape list") end
check(FakeGame.pressEscape(A) and not shown(box()), "Escape closes it")
check(A.keyCommand("ESCAPE") == nil, "and the key goes back to the game")

-- a fight: the keys are the game's
FakeGame.click(A, toxicButton)
A.fire("PLAYER_REGEN_DISABLED")
A.combat = true
check(shown(box()) and not box().edit:HasFocus(), "a fight starting takes the typing away; the box stays")
box():Hide()
FakeGame.click(A, goatButton)
check(shown(box()) and not box().edit:HasFocus(), "opened in a fight, it waits to be clicked in")
box().edit:Type("carried us")
FakeGame.click(A, box().ok)
check(A.db().goated["rauffle earthmender"].reason == "carried us", "and marks the same")
A.combat = false
A.fire("PLAYER_REGEN_ENABLED")
A.slash("goat clear Rauffle Earthmender")

-- ------------------------------------------------------------ a mouse player's game --
-- The same buttons and box where the game's menus take our lines; the skull no longer marks at a click.
local M = mk("Mouse Player", "MAGE", "Player-1-X", { menus = true })
M.fire("PLAYER_LOGIN")
M.fire("GUILD_ROSTER_UPDATE")
run(30)
setTarget(M, RAUFFLE)
local mt = M.ns.ff.toxic.frames.target.markButton
local mg = M.ns.ff.goat.frames.target.markButton
check(shown(mt) and shown(mg) and not shown(M.ns.ff.kos.frames.target.markButton), "toxic and GOATED on a friendly player")
setTarget(M, GANKER)
local ms = M.ns.ff.kos.frames.target.markButton
FakeGame.click(M, ms)
check(shown(M.env.FantasyForceMarkBox), "the skull asks why first")
check(not M.db().kos["itz shifty"] or M.db().kos["itz shifty"].state == "cleared", "before marking")
check(M.env.FantasyForceMarkBox.edit:HasFocus(), "typed in at once")
M.env.FantasyForceMarkBox.edit._scripts.OnEnterPressed(M.env.FantasyForceMarkBox.edit)
check(M.db().kos["itz shifty"].state == "kos", "Enter marks")
for _, n in ipairs(M.env.UISpecialFrames) do check(n ~= "FantasyForceMarkBox", "it isn't in the game's Escape list") end
check(#FakeGame.tainted(M) == 0 and #FakeGame.tainted(A) == 0, "nothing of the game's written: "
  .. table.concat(FakeGame.tainted(M), ", ") .. table.concat(FakeGame.tainted(A), ", "))
