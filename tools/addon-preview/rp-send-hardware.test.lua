-- Every way an RP line goes out sends it inside the click or key that asked for it, before anything closes (run by
-- kos.test.ts). Outside instances the game lets an addon /say and /yell only from a click, key or typed command
-- running right then, and on the controller interface (always in Forever) closing the pie or the picker changes our
-- Escape binding, which spends that click or key: a line sent after it is blocked. The Director, build 14, 17 Dec: "i
-- got this error on a portal cast. Most work": "Interface action failed because of an AddOn" and "the game blocked
-- that line (UNKNOWN())". The fake game blocks /say and /yell the same way (opts.hardware, fakegame.lua).
-- Each path, on a fresh mage as the Director plays (the controller interface, Talk in one bubble, nested choices in a
-- bubble): the pie's flick, a nested flick (a portal's city, Talk's Hello), a click in each, the wheel's click, Sets,
-- and a macro on an action bar.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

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

local sin, cos, sqrt = math.sin, math.cos, math.sqrt

local MAGE = { ["Conjure Water"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true,
  ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true }
local SETS = {
  { id = 4, name = "Raid", icon = 132644, items = { [16] = 2002 } },
  { id = 7, name = "Fire", icon = 135810, items = { [16] = 3001 } },
}
local ITEMS = { [1002] = "Old Staff", [2002] = "Staff of Dominance", [3001] = "Fire Staff" }

-- The line each situation says here: one, an action and its speech (spell casts send one EMOTE both outdoors and
-- inside instances; Talk clicks send one real /say speech bubble), inside the click or key.
local function line(key) return { kind = "emote", text = "nods. \"" .. key .. ", at once.\"" } end

-- A mage as the Director plays: Forever's controller interface, the defaults for Talk and nested choices; each send
-- noted with whether a click or key was running and unspent then.
local function mk(name, extra)
  local opts = { name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" } }, known = MAGE, hardware = true, gamepad = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  -- a line with every cast: these test where each line is sent (the rest on spell lines is rp-rest.test.lua's)
  if opts.charDB.rpRest == nil then opts.charDB.rpRest = 0 end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  c.sends = {}
  c.opts.onSend = function(msg, chatType)
    c.sends[#c.sends + 1] = { msg = msg, chatType = chatType, live = (c.hardware or 0) > 0 and not c.hardwareSpent }
  end
  -- one known line for each situation and spell sent here
  local R, rp = c.ns.RpLines, c.ns.rp
  local own = R.own(c.db(), rp.who())
  for _, key in ipairs({ "water", "intellect", "hello", "orgrimmar", "thunderbluff" }) do
    local s = R.find(own, key)
    check(s, "the mage has " .. key)
    s.lines = { line(key) }
  end
  rp.changed()
  return c
end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function centre(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return l + w / 2, b + h / 2
end
local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do
    if b.sit and b.p > 0 and (b.sit.key == key or (key == "sets" and b.sit.sets)) then return b end
  end
  error("no " .. key .. " slice", 2)
end
local function ringFor(c, key)
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do
    local it = rb.item
    if it and rb.p > 0 and ((it.sit and it.sit.key == key) or (it.opt and it.opt.key == key)
      or (it.set and it.set.name == key) or it.bucketKey == key) then return rb end
  end
  error("no " .. key .. " in the nested level", 2)
end
local function subRingFor(c, key)
  for _, rb in ipairs(c.ns.rpPieRing.subButtons or {}) do
    local it = rb.item
    if it and rb.p > 0 and ((it.sit and it.sit.key == key) or (it.opt and it.opt.key == key)) then return rb end
  end
  error("no " .. key .. " in the 2nd-level sub-bubble", 2)
end
local function lastCast(c) return c.casts and c.casts[#c.casts] end

local CX, CY = 720, 430
-- the key held at the pie's middle, the mouse out toward a slice (past it, for a nested level to open)
local function hold(c, key, past)
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, key)
  local r = sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  mouse(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(c, 1 / 60)
  local k = past and (r + 12) / r or 0.8
  mouse(c, CX + b.spot.x * k, CY + b.spot.y * k)
  tick(c, 0.25)
  return b
end
-- from the nested level's middle toward one of its buttons (uses its actual screen center so 2-ring inner/outer both hit)
local function toward(c, rb)
  mouse(c, centre(c, rb))
  tick(c, 0.1)
end
-- a tap of the key: the pie stays open to click
local function tap(c)
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
end
local function clickOn(c, f)
  mouse(c, centre(c, f))
  tick(c, 1 / 60)
  return FakeGame.mouseClick(c)
end

-- key's line went in full, sends n+1 on: ALWAYS strictly 1 message inside the click or key:
-- cast == true (spell casts, outdoors & instances): 1 EMOTE ('nods. "key, at once."');
-- cast ~= true (Talk / social RP clicks): 1 real /say speech bubble ('key, at once.').
local function went(c, key, n, what, cast)
  local got = {}
  for i = n + 1, #c.sends do got[#got + 1] = c.sends[i].chatType .. ":" .. c.sends[i].msg end
  if cast then
    check(#got == 1 and got[1] == 'EMOTE:nods. "' .. key .. ', at once."',
      what .. ": one single EMOTE: " .. table.concat(got, " | "))
  else
    check(#got == 1 and got[1] == "SAY:" .. key .. ", at once.",
      what .. ": one single /say speech bubble: " .. table.concat(got, " | "))
  end
  for i = n + 1, #c.sends do check(c.sends[i].live, what .. ": " .. c.sends[i].chatType .. " sent inside the click or key") end
  check(#c.blocked == 0, what .. ": nothing blocked: " .. table.concat(c.blocked, "; "))
end

-- ------------------------------------------------------------------ the pie's flick --
do
  local c = mk("Flick Water")
  hold(c, "water")
  local n, casts = #c.sends, #(c.casts or {})
  FakeGame.keyUp(c, "T")
  check(#c.casts == casts + 1 and lastCast(c).spell == "Conjure Water", "the pie's flick: Conjure Water cast")
  went(c, "water", n, "the pie's flick to Water", true)
  check(not c.ns.rpWheel.shown(), "the pie closes after")
end

-- -------------------------------------------- a nested flick: Portal, on to Orgrimmar --
do
  local c = mk("Flick Portal")
  hold(c, "portal", true)
  check(c.ns.rpPieRing.isOpen(), "past Portal: its cities open")
  tick(c, 0.3)
  toward(c, ringFor(c, "orgrimmar"))
  local n, casts = #c.sends, #(c.casts or {})
  FakeGame.keyUp(c, "T")
  check(#c.casts == casts + 1 and lastCast(c).spell == "Portal: Orgrimmar", "the nested flick: Portal: Orgrimmar cast")
  went(c, "orgrimmar", n, "the nested flick to Orgrimmar", true)
  check(not c.ns.rpWheel.shown() and not c.ns.rpPieRing.isOpen(), "the pie and its cities close after")
  -- in a fight too: the game's own snippets pick the city
  tick(c, 0.4)
  FakeGame.enterCombat(c)
  hold(c, "portal", true)
  tick(c, 0.3)
  toward(c, ringFor(c, "thunderbluff"))
  n = #c.sends
  FakeGame.keyUp(c, "T")
  check(lastCast(c).spell == "Portal: Thunder Bluff", "in a fight: Portal: Thunder Bluff cast")
  went(c, "thunderbluff", n, "the nested flick in a fight", true)
  FakeGame.leaveCombat(c)
end

-- ----------------------------------------- a tap, a click on Portal, a click on a city --
do
  local c = mk("Click Portal")
  tap(c)
  clickOn(c, sliceFor(c, "portal"))
  tick(c, 0.4)
  check(c.ns.rpPieRing.isOpen(), "a click on Portal: its cities, to click")
  local tb = ringFor(c, "thunderbluff")
  mouse(c, centre(c, tb))
  check(FakeGame.clickTarget(c) == c.env.FantasyForceRpCast_thunderbluff, "the click lands on Thunder Bluff's secure button")
  local n = #c.sends
  FakeGame.mouseClick(c)
  check(lastCast(c).spell == "Portal: Thunder Bluff", "the nested click: Portal: Thunder Bluff cast")
  went(c, "thunderbluff", n, "the nested click on Thunder Bluff", true)
end

-- ------------------------------------------------- Talk: a flick, then a tap and a click --
do
  local c = mk("Talk Hello")
  hold(c, "talk", true)
  check(c.ns.rpPieRing.isOpen(), "past Talk: its bubble opens")
  tick(c, 0.3)
  do
    local G, W = c.ns.rpPieRing, c.ns.rpWheel
    local rx, ry = G.ringCentre()
    mouse(c, rx, ry)
    tick(c, 0.05)
    local bb = ringFor(c, "greet")
    local r = (G.cur.geo and G.cur.geo.r) or G.radius(#G.cur.angles)
    local far = r + W.BTN / 2 + 18
    mouse(c, rx + math.sin(bb.angle) * far, ry + math.cos(bb.angle) * far)
  end
  tick(c, 0.3)
  toward(c, subRingFor(c, "hello"))
  local n = #c.sends
  FakeGame.keyUp(c, "T")
  went(c, "hello", n, "Talk's nested flick to Greetings -> Hello")
  check(not c.ns.rpWheel.shown(), "the pie closes after")
  tick(c, 0.4)
  tap(c)
  clickOn(c, sliceFor(c, "talk"))
  tick(c, 0.4)
  clickOn(c, ringFor(c, "greet"))
  tick(c, 0.4)
  n = #c.sends
  clickOn(c, subRingFor(c, "hello"))
  went(c, "hello", n, "Talk's nested click on Greetings -> Hello")
  check(not c.ns.rpWheel.shown(), "the pie closes after")
end

-- ---------------------------------------------------- the wheel's click (the RP icon) --
do
  local c = mk("Wheel Water")
  FakeGame.runSlash(c, "/rp")
  clickOn(c, c.env.FantasyForceRpIcon)
  tick(c, 0.4)
  local water = sliceFor(c, "water")
  mouse(c, centre(c, water))
  check(FakeGame.clickTarget(c) == c.env.FantasyForceRpCast_water, "the click lands on Water's secure button")
  local n = #c.sends
  FakeGame.mouseClick(c)
  check(lastCast(c).spell == "Conjure Water", "the wheel's click: Conjure Water cast")
  went(c, "water", n, "the wheel's click on Water", true)
end

-- ------------------------------------------- Sets: a flick and a click put a set on --
-- A set only goes on (its line in the chat frame, never sent): nothing to block, flick or click.
do
  local c = mk("Sets Mage", { sets = SETS, items = ITEMS, equipped = { [16] = { 1002 } },
    bags = { [0] = { { id = 2002, count = 1 }, { id = 3001, count = 1 }, false, false } } })
  hold(c, "sets", true)
  check(c.ns.rpPieRing.isOpen(), "past Sets: its sets open")
  tick(c, 0.3)
  toward(c, ringFor(c, "Fire"))
  FakeGame.keyUp(c, "T")
  check(c.equipsets and c.equipsets[#c.equipsets] == "Fire", "the flick puts Fire on")
  tick(c, 0.4)
  tap(c)
  clickOn(c, sliceFor(c, "sets"))
  tick(c, 0.4)
  clickOn(c, ringFor(c, "Raid"))
  check(#c.sends == 0 and #c.blocked == 0, "Sets send nothing to chat, and nothing is blocked: " .. table.concat(c.blocked, "; "))
end

-- --------------------------------------------------------- a macro on an action bar --
do
  local c = mk("Macro Intellect")
  check(c.ns.rp.toBar("intellect") == nil, "RP intellect made")
  local idx = c.env.GetMacroIndexByName("RP intellect")
  local n = #c.sends
  FakeGame.runMacro(c, idx)
  check(lastCast(c).spell == "Arcane Intellect", "the macro: Arcane Intellect cast")
  went(c, "intellect", n, "the macro's /rp intellect", true)
end

-- ----------------------- spell cast & Talk inside an instance (Stratholme): strictly <= 1 send --
do
  local c = mk("Instance Water", { inInstance = true, instanceType = "party" })
  hold(c, "water")
  local n, casts = #c.sends, #(c.casts or {})
  FakeGame.keyUp(c, "T")
  check(#c.casts == casts + 1 and lastCast(c).spell == "Conjure Water", "instance flick: Conjure Water cast")
  went(c, "water", n, "the pie's flick to Water inside an instance", true)
  check(not c.ns.rpWheel.shown(), "the pie closes after")
  -- Portal: Undercity inside an instance in SAY (1 EMOTE) and PARTY (1 PARTY *act* said)
  local R, rp = c.ns.RpLines, c.ns.rp
  local own = R.own(c.db(), rp.who())
  local uc = R.find(own, "undercity")
  check(uc, "instance mage has undercity")
  uc.lines = { line("undercity") }
  rp.changed()
  tick(c, 0.4)
  hold(c, "portal", true)
  tick(c, 0.3)
  toward(c, ringFor(c, "undercity"))
  n, casts = #c.sends, #(c.casts or {})
  FakeGame.keyUp(c, "T")
  check(#c.casts == casts + 1 and lastCast(c).spell == "Portal: Undercity", "instance flick: Portal: Undercity cast")
  went(c, "undercity", n, "instance Portal: Undercity in SAY", true)
  -- Same Portal: Undercity in PARTY -> 1 PARTY *act* said, zero blocked
  c.env.IsInGroup = function() return true end
  rp.setChatWay("group")
  tick(c, 0.4)
  hold(c, "portal", true)
  tick(c, 0.3)
  toward(c, ringFor(c, "undercity"))
  n = #c.sends
  FakeGame.keyUp(c, "T")
  check(#c.sends == n + 1 and c.sends[n + 1].chatType == "PARTY" and c.sends[n + 1].msg == "*nods.* undercity, at once.",
    "instance Portal: Undercity in PARTY emits 1 PARTY *act* said: " .. tostring(c.sends[n + 1] and (c.sends[n + 1].chatType .. ":" .. c.sends[n + 1].msg)))
  check(c.sends[n + 1].live and #c.blocked == 0, "instance Portal: Undercity in PARTY sent live with zero blocked")
end
