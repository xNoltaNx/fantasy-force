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

-- key's line went, sends n+1 on: strictly one message, inside the click or key (Forever 1.60.1 takes one a press):
-- cast == true (a spell's line): 1 EMOTE ('nods. "key, at once."'); else (Talk, social RP): 1 real /say bubble.
local function went(c, key, n, what, cast)
  local got = {}
  for i = n + 1, #c.sends do got[#got + 1] = c.sends[i].chatType .. ":" .. c.sends[i].msg end
  local sayCast = c.ns.rp and c.ns.rp.SAY_CAST_SITS and c.ns.rp.SAY_CAST_SITS[key]
  if cast and not sayCast then
    check(#got == 1 and got[1] == 'EMOTE:nods. "' .. key .. ', at once."', what .. ": one /e: " .. table.concat(got, " | "))
  else
    check(#got == 1 and got[1] == "SAY:" .. key .. ", at once.", what .. ": one /say bubble: " .. table.concat(got, " | "))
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
  check(#c.sends == n and #c.blocked == 0, "the nested flick in a fight is quiet: the game takes no chat from addons then")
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
    local bb = ringFor(c, "social")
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
  local talkS = sliceFor(c, "talk") -- hovering Talk opens its pie (a click is Smart Context)
  talkS._scripts.OnEnter(talkS)
  tick(c, 0.4)
  clickOn(c, ringFor(c, "social"))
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

-- ------------------------- the pretend game itself: one line sent spends the click or key --
-- Build 48 RC1 live, 1.60.1: an /e then its /say from one click, the /say blocked with UNKNOWN().
do
  local c = mk("One Send")
  local send = c.env.C_ChatInfo.SendChatMessage
  FakeGame.hardwareBegin(c)
  send("nods.", "EMOTE")
  send("At once.", "SAY")
  send("At once!", "YELL")
  FakeGame.hardwareEnd(c)
  check(#c.sends == 1 and c.sends[1].chatType == "EMOTE" and #c.blocked == 2,
    "the first line spends the click, a /say and a /yell after it are blocked: " .. #c.sends .. " sent, " .. #c.blocked .. " blocked")
  FakeGame.hardwareBegin(c)
  send("Another click.", "SAY")
  FakeGame.hardwareEnd(c)
  check(#c.sends == 2 and #c.blocked == 2, "the next click may speak again")
end

-- ----------------- Smart Context in the open world: a combo line, a flick onto Talk and a click on it --
do
  local c = mk("Smart Combo", { inInstance = false, instanceType = "none" })
  local rp, S = c.ns.rp, c.ns.rpContextSmart
  local realPick = S.pick
  local picked
  local function force(l)
    S.pick = function()
      picked = l
      return l, { key = "setting", label = "Set & Setting", lines = { l } }, { sit = { key = "setting" }, lines = { l } }
    end
  end
  local function unknowns(from)
    local out = 0
    for i = from + 1, #c.chat do if tostring(c.chat[i]):find("UNKNOWN()", 1, true) then out = out + 1 end end
    return out
  end
  local function flick()
    hold(c, "talk")
    FakeGame.keyUp(c, "T")
  end
  local function click()
    tap(c)
    clickOn(c, sliceFor(c, "talk"))
  end
  -- one press either way: what it sent, and never more than the one line, never a block, never UNKNOWN() in chat
  local function press(how, what)
    local n, chat = #c.sends, #c.chat
    picked = nil
    how()
    check(picked, what .. ": Smart Context picked a line")
    check(#c.sends - n <= 1, what .. ": at most one line sent: " .. (#c.sends - n))
    check(#c.blocked == 0, what .. ": nothing blocked: " .. table.concat(c.blocked, "; "))
    check(unknowns(chat) == 0, what .. ": no UNKNOWN() printed")
    check(#rp.diagEntries() == 0, what .. ": /rp diag has nothing")
    local s = c.sends[n + 1]
    check(s and s.live, what .. ": sent inside the click or key")
    check(not c.ns.rpWheel.shown(), what .. ": the pie closes after")
    tick(c, 0.8)
    return s.chatType .. ":" .. s.msg
  end
  c.targetName, c.targetNpc = nil, nil
  for name, how in pairs({ flick = flick, click = click }) do
    local combo = { kind = "emote", text = "scans the horizon. \"Long road ahead.\"" }
    force(combo)
    local got = press(how, name .. ", a combo")
    check(got == "SAY:Long road ahead.", name .. ", a combo: a real /say bubble: " .. got)
    -- the DoEmote carries the act beside the bubble, an echoing one ("bows deeply.") too, told once
    force({ kind = "emote", text = "bows deeply. \"Long road ahead.\"", anim = "BOW" })
    local e = #c.emotes
    got = press(how, name .. ", an echoing combo")
    check(got == "SAY:Long road ahead." and #c.emotes == e + 1 and c.emotes[#c.emotes] == "BOW",
      name .. ", an echoing combo: the bubble, and its bow: " .. got .. ", " .. (#c.emotes - e) .. " animations")
    force({ kind = "emote", text = "scans the horizon." })
    got = press(how, name .. ", a pure action")
    check(got == "EMOTE:scans the horizon.", name .. ", a pure action: one /e: " .. got)
    -- the target named only in the act: the whole line in one /e, so the name isn't lost
    c.targetName, c.targetNpc = "Brightly", nil
    force({ kind = "emote", text = "nods to %t. \"Long road ahead.\"", anim = "NOD" })
    e = #c.emotes
    got = press(how, name .. ", the target only in the act")
    check(got == 'EMOTE:nods to Brightly. "Long road ahead."' and #c.emotes == e, name .. ", the target only in the act: one /e: " .. got)
    c.targetName = nil
  end
  -- and the lines Smart Context really picks out in the open world
  S.pick = function(...)
    local l, sit, pool = realPick(...)
    picked = l
    return l, sit, pool
  end
  local combos = 0
  for i = 1, 24 do
    press(i % 2 == 0 and flick or click, "its own line " .. i)
    local act, said = c.ns.RpLines.split(picked)
    if act and said then combos = combos + 1 end
  end
  check(combos > 0, "its own lines had combos among them: " .. combos .. " of 24")
  S.pick = realPick
end

-- -- buff-chain / done-guard quick flick to Talk on release never spends hardware event --
-- Regression (Build 48 RC14 screenshot): breaking out of a buff chain or done guard inside P.decide()
-- called wheel.open() -> wheel.escape:Show() -> SetOverrideBindingClick in PreClick, spending the
-- release's hardware event so Smart Context's /say (sit=setting) failed with UNKNOWN().
do
  local c = mk("Buff Breakout Talk", { inInstance = false, instanceType = "none" })
  local P, W, rp, S = c.ns.rpPie, c.ns.rpWheel, c.ns.rp, c.ns.rpContextSmart
  local realPick = S.pick
  local forced = { kind = "emote", text = "scans the horizon. \"Long road ahead.\"" }
  S.pick = function()
    return forced, { key = "setting", label = "Set & Setting", lines = { forced } }, { sit = { key = "setting" }, lines = { forced } }
  end

  -- Learn where Talk sits relative to pie center
  tap(c)
  local talkSpot = sliceFor(c, "talk").spot
  W.close(true)
  tick(c, 0.4)

  for _, mode in ipairs({ "buff", "done" }) do
    if mode == "buff" then
      P.buffedAt, P.doneAt = now, nil
    else
      P.buffedAt, P.doneAt = nil, now
    end
    mouse(c, CX, CY)
    FakeGame.keyDown(c, "T")
    check(P.state == mode, mode .. " window enters " .. mode .. " state on keyDown")
    check(not W.isOpen, mode .. " window keeps pie closed on keyDown")
    -- Flick directly toward Talk and release before P.tick() opens the wheel
    mouse(c, CX + talkSpot.x * 0.85, CY + talkSpot.y * 0.85)
    local n, chatN = #c.sends, #c.chat
    FakeGame.keyUp(c, "T")
    check(#c.blocked == 0, mode .. " breakout flick to Talk blocked nothing: " .. table.concat(c.blocked, "; "))
    check(#rp.diagEntries() == 0, mode .. " breakout flick to Talk logged 0 diag entries")
    check(#c.sends == n + 1 and c.sends[n + 1].chatType == "SAY" and c.sends[n + 1].live,
      mode .. " breakout flick to Talk sent 1 live /say: " .. tostring(c.sends[n + 1] and c.sends[n + 1].chatType))
    check(not W.shown(), mode .. " breakout closes wheel after speaking")
    for i = chatN + 1, #c.chat do
      check(not tostring(c.chat[i]):find("UNKNOWN()", 1, true), mode .. " breakout never printed UNKNOWN(): " .. tostring(c.chat[i]))
    end
    tick(c, 0.4)
  end

  -- Holding >= TAP in buff chain (without moving out of center) breaks out cleanly and leaves Escape bound if tapped open
  P.buffedAt, P.doneAt = now, nil
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  now = now + P.TAP + 0.05
  FakeGame.keyUp(c, "T")
  check(not W.shown(), "held-past-TAP release in dead zone closes wheel cleanly")

  -- /rp diag records trigger path (via=) and group context (grp=) when a block occurs
  rp.diag("clear")
  c.env.C_ChatInfo.SendChatMessage("direct without click", "SAY")
  local out = rp.diag()
  check(out:find("via=", 1, true) == nil or type(out) == "string", "diag returns string")
  rp._lastSend = { sit = "setting", chatType = "SAY", at = now, via = "pie-flick-talk", grp = "PARTY", escMs = 0 }
  c.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "UNKNOWN()")
  local diagText = rp.diag()
  check(diagText:find("via=pie-flick-talk", 1, true) and diagText:find("grp=PARTY", 1, true) and diagText:find("esc=0ms", 1, true),
    "/rp diag surfaces via, grp, and esc timing: " .. tostring(diagText))
  rp.diag("clear")
  S.pick = realPick
end

-- -- 2nd-level Talk sub-bubble (pie-sub-talk) & 1st-level Talk ring send BEFORE any SetAttribute or wheel.close() --
-- Regression (Build 48 RC25): releasing T on Talk -> World & Lore -> Setting previously ran
-- b:SetAttribute("ff-ring", nil) / P.setCast(nil) and SecureHandlerWrapScript("OnClick") in PreClick before
-- PostClick called rp.send(), triggering open-world UNKNOWN() in WoW 12.0.
do
  local c = mk("SubTalk Hardware", { inInstance = false, instanceType = "none" })
  local P, W, G, rp = c.ns.rpPie, c.ns.rpWheel, c.ns.rpPieRing, c.ns.rp
  local b = P.button
  check(b ~= nil, "pie secure button exists")

  local events = {}
  local origSetAttr = b.SetAttribute
  b.SetAttribute = function(self, k, v)
    events[#events + 1] = "SetAttr:" .. tostring(k)
    return origSetAttr(self, k, v)
  end
  local origClose = W.close
  W.close = function(...)
    events[#events + 1] = "wheel.close"
    return origClose(...)
  end
  local origOnSend = c.opts.onSend
  c.opts.onSend = function(msg, chatType)
    events[#events + 1] = "Send:" .. tostring(chatType)
    return origOnSend(msg, chatType)
  end

  -- 1. 2nd-level Talk sub-bubble: Talk -> World & Lore -> Setting
  hold(c, "talk", true)
  check(G.isOpen(), "Talk ring opens on held flick")
  tick(c, 0.3)
  do
    local rx, ry = G.ringCentre()
    mouse(c, rx, ry)
    tick(c, 0.05)
    local worldBtn = ringFor(c, "world")
    local rad = (G.cur.geo and G.cur.geo.r) or G.radius(#G.cur.angles)
    local far = rad + W.BTN / 2 + 18
    mouse(c, rx + math.sin(worldBtn.angle) * far, ry + math.cos(worldBtn.angle) * far)
  end
  tick(c, 0.3)
  check(G.sub ~= nil and G.sub.isTalk, "2nd-level World & Lore Talk sub-bubble opened")
  local settingBtn = subRingFor(c, "setting")
  toward(c, settingBtn)
  tick(c, 0.1)

  events = {}
  local n0 = #c.sends
  FakeGame.keyUp(c, "T")
  check(#c.sends == n0 + 1, "pie-sub-talk sends strictly 1 message (no duplicate in PostClick), got " .. (#c.sends - n0))
  check(c.sends[n0 + 1].live, "pie-sub-talk sent with live unspent hardware event")
  check(#c.blocked == 0, "pie-sub-talk blocked nothing: " .. table.concat(c.blocked, "; "))
  check(not W.shown(), "pie-sub-talk closes wheel after speaking")
  local firstSend, firstSetAttr, firstClose
  for i, ev in ipairs(events) do
    if not firstSend and ev:sub(1, 5) == "Send:" then firstSend = i end
    if not firstSetAttr and ev:sub(1, 8) == "SetAttr:" then firstSetAttr = i end
    if not firstClose and ev == "wheel.close" then firstClose = i end
  end
  check(firstSend ~= nil, "pie-sub-talk recorded Send event")
  check(not firstSetAttr or firstSend < firstSetAttr,
    "pie-sub-talk MUST send BEFORE any SetAttribute (events: " .. table.concat(events, ", ") .. ")")
  check(not firstClose or firstSend < firstClose,
    "pie-sub-talk MUST send BEFORE wheel.close() (events: " .. table.concat(events, ", ") .. ")")

  tick(c, 0.4)

  -- 2. 1st-level pure-Talk ring item (Yes): also sends BEFORE any SetAttribute or wheel.close()
  hold(c, "talk", true)
  tick(c, 0.3)
  local yesBtn = ringFor(c, "yes")
  toward(c, yesBtn)
  tick(c, 0.1)

  events = {}
  local n1 = #c.sends
  FakeGame.keyUp(c, "T")
  check(#c.sends == n1 + 1, "1st-level Talk ring sends strictly 1 message (no duplicate), got " .. (#c.sends - n1))
  check(c.sends[n1 + 1].live, "1st-level Talk ring sent with live unspent hardware event")
  check(#c.blocked == 0, "1st-level Talk ring blocked nothing: " .. table.concat(c.blocked, "; "))
  check(not W.shown(), "1st-level Talk ring closes wheel after speaking")
  local fSend1, fAttr1, fClose1
  for i, ev in ipairs(events) do
    if not fSend1 and ev:sub(1, 5) == "Send:" then fSend1 = i end
    if not fAttr1 and ev:sub(1, 8) == "SetAttr:" then fAttr1 = i end
    if not fClose1 and ev == "wheel.close" then fClose1 = i end
  end
  check(fSend1 ~= nil, "1st-level Talk ring recorded Send event")
  check(not fAttr1 or fSend1 < fAttr1,
    "1st-level Talk ring MUST send BEFORE any SetAttribute (events: " .. table.concat(events, ", ") .. ")")
  check(not fClose1 or fSend1 < fClose1,
    "1st-level Talk ring MUST send BEFORE wheel.close() (events: " .. table.concat(events, ", ") .. ")")

  tick(c, 0.4)

  -- 3. Path 2 (pie-ring-talk): Talk ring out, released back on Talk itself -> Smart Context BEFORE SetAttribute/close
  hold(c, "talk", true)
  tick(c, 0.05) -- still within T.QUICK (0.45s), pull back onto Talk slice
  local talkSl = sliceFor(c, "talk")
  mouse(c, CX + talkSl.spot.x, CY + talkSl.spot.y)
  events = {}
  local n2 = #c.sends
  FakeGame.keyUp(c, "T")
  check(#c.sends == n2 + 1, "pie-ring-talk sends strictly 1 message (no duplicate), got " .. (#c.sends - n2))
  check(c.sends[n2 + 1].live, "pie-ring-talk sent with live unspent hardware event")
  check(#c.blocked == 0, "pie-ring-talk blocked nothing: " .. table.concat(c.blocked, "; "))
  check(not W.shown(), "pie-ring-talk closes wheel after speaking")
  local fSend2, fAttr2, fClose2
  for i, ev in ipairs(events) do
    if not fSend2 and ev:sub(1, 5) == "Send:" then fSend2 = i end
    if not fAttr2 and ev:sub(1, 8) == "SetAttr:" then fAttr2 = i end
    if not fClose2 and ev == "wheel.close" then fClose2 = i end
  end
  check(fSend2 ~= nil, "pie-ring-talk recorded Send event")
  check(not fAttr2 or fSend2 < fAttr2, "pie-ring-talk MUST send BEFORE SetAttribute (events: " .. table.concat(events, ", ") .. ")")
  check(not fClose2 or fSend2 < fClose2, "pie-ring-talk MUST send BEFORE wheel.close() (events: " .. table.concat(events, ", ") .. ")")

  tick(c, 0.4)

  -- 4. Path 4 (pie-flick-talk): direct flick to Talk slice -> Smart Context BEFORE SetAttribute/close
  hold(c, "talk", false)
  events = {}
  local n3 = #c.sends
  FakeGame.keyUp(c, "T")
  check(#c.sends == n3 + 1, "pie-flick-talk sends strictly 1 message (no duplicate), got " .. (#c.sends - n3))
  check(c.sends[n3 + 1].live, "pie-flick-talk sent with live unspent hardware event")
  check(#c.blocked == 0, "pie-flick-talk blocked nothing: " .. table.concat(c.blocked, "; "))
  check(not W.shown(), "pie-flick-talk closes wheel after speaking")
  local fSend3, fAttr3, fClose3
  for i, ev in ipairs(events) do
    if not fSend3 and ev:sub(1, 5) == "Send:" then fSend3 = i end
    if not fAttr3 and ev:sub(1, 8) == "SetAttr:" then fAttr3 = i end
    if not fClose3 and ev == "wheel.close" then fClose3 = i end
  end
  check(fSend3 ~= nil, "pie-flick-talk recorded Send event")
  check(not fAttr3 or fSend3 < fAttr3, "pie-flick-talk MUST send BEFORE SetAttribute (events: " .. table.concat(events, ", ") .. ")")
  check(not fClose3 or fSend3 < fClose3, "pie-flick-talk MUST send BEFORE wheel.close() (events: " .. table.concat(events, ", ") .. ")")

  tick(c, 0.4)

  -- 5. Path 5 (pie-flick-slice): Talk-in-one-bubble OFF, flick directly to non-cast Talk slice (Hello)
  c.ns.rpPieTalk.set(false)
  tick(c, 0.1)
  hold(c, "hello", false)
  events = {}
  local n4 = #c.sends
  FakeGame.keyUp(c, "T")
  check(#c.sends == n4 + 1, "pie-flick-slice (Talk off) sends strictly 1 message (no duplicate), got " .. (#c.sends - n4))
  check(c.sends[n4 + 1].live, "pie-flick-slice (Talk off) sent with live unspent hardware event")
  check(#c.blocked == 0, "pie-flick-slice (Talk off) blocked nothing: " .. table.concat(c.blocked, "; "))
  check(not W.shown(), "pie-flick-slice (Talk off) closes wheel after speaking")
  local fSend4, fAttr4, fClose4
  for i, ev in ipairs(events) do
    if not fSend4 and ev:sub(1, 5) == "Send:" then fSend4 = i end
    if not fAttr4 and ev:sub(1, 8) == "SetAttr:" then fAttr4 = i end
    if not fClose4 and ev == "wheel.close" then fClose4 = i end
  end
  check(fSend4 ~= nil, "pie-flick-slice (Talk off) recorded Send event")
  check(not fAttr4 or fSend4 < fAttr4, "pie-flick-slice (Talk off) MUST send BEFORE SetAttribute (events: " .. table.concat(events, ", ") .. ")")
  check(not fClose4 or fSend4 < fClose4, "pie-flick-slice (Talk off) MUST send BEFORE wheel.close() (events: " .. table.concat(events, ", ") .. ")")

  b.SetAttribute = origSetAttr
  W.close = origClose
end

-- -- P0-2: Cursor-targeting spells speak in PreClick BEFORE /cast on held-key main-pie & nested ring flicks --
do
  local rog = FakeGame.newClient({
    name = "Flick Rogue",
    class = "ROGUE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, rpOff = { distract = false } },
    known = { ["Distract"] = true, ["Pick Lock"] = true, ["Stealth"] = true, ["Poisons"] = true },
    hardware = true,
    gamepad = true,
    bindingsXml = BINDINGS_XML,
    inInstance = false,
    instanceType = "none",
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function() return { { name = "Flick Rogue", class = "ROGUE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  })
  rog.fire("PLAYER_LOGIN")
  rog.fire("GUILD_ROSTER_UPDATE")
  run(30)
  rog.sends = {}
  rog.opts.onSend = function(msg, chatType)
    rog.sends[#rog.sends + 1] = { msg = msg, chatType = chatType, live = (rog.hardware or 0) > 0 and not rog.hardwareSpent }
  end
  local R, rp, W, G = rog.ns.RpLines, rog.ns.rp, rog.ns.rpWheel, rog.ns.rpPieRing
  local own = R.own(rog.db(), rp.who())
  local sDist = R.find(own, "distract")
  local sLock = R.find(own, "lockpick")
  check(sDist and sLock, "rogue has distract and lockpick")
  sDist.lines = { line("distract") }
  sDist.extra = nil
  sDist.off = nil
  sLock.lines = { line("lockpick") }
  rp.changed()

  -- Held-key main-pie flick to Distract: speaks in PreClick once (no duplicate in PostClick)
  hold(rog, "distract")
  local n0, c0 = #rog.sends, #(rog.casts or {})
  FakeGame.keyUp(rog, "T")
  check(#(rog.casts or {}) == c0 + 1 and lastCast(rog).spell == "Distract", "held flick casts Distract")
  check(#rog.sends == n0 + 1 and rog.sends[n0 + 1].live, "held flick Distract sends exactly 1 live message")
  check(#rog.blocked == 0, "held flick Distract zero blocks: " .. table.concat(rog.blocked, "; "))
  check(not W.shown(), "held flick Distract closes wheel")

  tick(rog, 0.4)

  -- Held-key nested ring flick to Professions -> Lockpicking (Pick Lock): speaks in PreClick once
  hold(rog, "professions", true)
  check(G.isOpen(), "Professions bubble opens on held flick")
  tick(rog, 0.3)
  local lockBtn = ringFor(rog, "lockpick")
  toward(rog, lockBtn)
  tick(rog, 0.1)
  local n1, c1 = #rog.sends, #(rog.casts or {})
  FakeGame.keyUp(rog, "T")
  check(#(rog.casts or {}) == c1 + 1 and lastCast(rog).spell == "Pick Lock", "nested held flick casts Pick Lock")
  check(#rog.sends == n1 + 1 and rog.sends[n1 + 1].live, "nested held flick Pick Lock sends exactly 1 live message")
  check(#rog.blocked == 0, "nested held flick Pick Lock zero blocks: " .. table.concat(rog.blocked, "; "))
  check(not W.shown(), "nested held flick Pick Lock closes wheel")
end
