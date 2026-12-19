-- Flight (RpFlight.lua), on pretend characters (run by kos.test.ts). The Director, 18 Dec: "can we add an option to the
-- pie menu that reports your in progress flight time and time to landing in RP voice?" While you're on a flight path a
-- Flight situation is there, in Talk (it only speaks), gone on the ground; its lines say, in your voice, where you're
-- going, how long you've flown and how long till you land, as a person says a time. Every flight is timed and kept for
-- the account, node to node, so the next on that route knows; a route never flown is a guess from its length. The
-- flight under way is kept for the character, so a /reload mid-flight still knows it.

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

-- Kalimdor's flight master in Orgrimmar: Crossroads one hop away, Thunder Bluff two (through the Crossroads).
local KALIMDOR = { map = 1414, size = { 36800, 24533 },
  nodes = { { name = "Orgrimmar, Durotar", x = 0.587, y = 0.385, type = "CURRENT" },
    { name = "Crossroads, The Barrens", x = 0.522, y = 0.507, type = "REACHABLE" },
    { name = "Thunder Bluff, Mulgore", x = 0.448, y = 0.553, type = "REACHABLE" } },
  routes = { [2] = { 1, 2 }, [3] = { 1, 2, 3 } } }

local function mk(name, extra)
  local opts = { name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "grim" } }, known = { ["Conjure Water"] = true }, hardware = true,
    bindingsXml = BINDINGS_XML, taxi = KALIMDOR,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  -- after a /reload (opts.reloaded): in the world again, not logged in afresh
  c.fire("PLAYER_ENTERING_WORLD", not opts.reloaded, opts.reloaded and true or false)
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function keysOf(list)
  local out = {}
  for _, s in ipairs(list) do out[#out + 1] = s.key end
  return table.concat(out, ",")
end
local function talkOf(list)
  for _, s in ipairs(list) do if s.talk then return s end end
end
-- takes the flight to slot from the flight master's map
local function fly(c, slot, lag)
  FakeGame.openTaxi(c)
  check(FakeGame.takeTaxi(c, slot, lag) == slot, "the flight to " .. slot .. " is taken")
end

-- ------------------------------------------------------------ only on a taxi --
do
  local Z = mk("Zuljin Ashtusk")
  local W, T = Z.ns.rpWheel, Z.ns.rpPieTalk
  check(Z.ns.rpFlight, "the Flight part is there (RpFlight.lua)")
  local ground = W.items(true)
  check(not keysOf(talkOf(ground).items):find("flight", 1, true) and not keysOf(ground):find("flight", 1, true),
    "on the ground: no Flight")
  fly(Z, 2)
  local air = W.items(true)
  local talk = talkOf(air)
  check(talk and talk.items[1].key == "flight", "on a flight path: Flight first in Talk: " .. keysOf(talk.items))
  check(keysOf(air) == keysOf(ground), "the pie's own slices as on the ground: " .. keysOf(air))
  check(talk.items[1].label == "Flight", "its name: Flight")
  check(Z.ns.RpLines.iconOf(talk.items[1]):find("Ability_Mount_Wyvern", 1, true), "a Horde wind rider for its picture: "
    .. Z.ns.RpLines.iconOf(talk.items[1]))
  -- Talk off: Flight stands on the pie, first
  T.set(false)
  check(W.items(true)[1].key == "flight", "Talk off: Flight on the pie: " .. keysOf(W.items(true)))
  T.set(true)
  run(95)
  FakeGame.land(Z)
  check(not keysOf(talkOf(W.items(true)).items):find("flight", 1, true), "landed: Flight gone")
  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "nothing of the game's touched")
end

-- what went to chat since the nth message, one string
local function saidSince(c, n)
  local got = {}
  for i = n + 1, #(c.said or {}) do got[#got + 1] = c.said[i].msg end
  return table.concat(got, " | ")
end

-- ------------------------------------------------- timed, kept and read back --
-- A whole flight from Orgrimmar to the Crossroads takes three minutes: kept for the account by its route. The next one
-- on it knows: a minute in (flown 70 s), about two minutes left (110 s).
do
  local K = mk("Kettle Brewgut")
  fly(K, 2)
  run(180)
  FakeGame.land(K)
  local r = (K.db().rpFlights or {})["Orgrimmar, Durotar > Crossroads, The Barrens"]
  check(r and r.t == 180 and r.n == 1, "the flight's time kept for the account: " .. tostring(r and r.t))
  check(K.ns.rp.charDB().rpFlight == nil, "landed: nothing under way")
  fly(K, 2)
  run(70)
  local n = #(K.said or {})
  FakeGame.runSlash(K, "/rp flight", K.chatBox)
  local said = saidSince(K, n)
  check(said:find("Crossroads", 1, true) and not said:find("The Barrens", 1, true), "where to, the place alone: " .. said)
  check(said:lower():find("a minute", 1, true) and said:lower():find("about two minutes", 1, true),
    "flown a minute, about two left: " .. said)
  check(not said:find("[{}]"), "every token filled: " .. said)
end

-- ---------------------------------------------------------- a /reload mid-flight --
-- Orgrimmar to Thunder Bluff, kept at 400 s. 100 s in, a /reload: the addon loads again on the same saved tables, still
-- on the taxi (30 s pass as it does). It knows the flight: flown two minutes (130 s), about four and a half left
-- (270 s). Landing, the whole flight's time is kept again.
do
  local db, charDB = {}, { rpVoice = { voice = "grim" } }
  local A = mk("Ashka Windborn", { db = db, charDB = charDB })
  db.rpFlights = { ["Orgrimmar, Durotar > Thunder Bluff, Mulgore"] = { t = 400, n = 2 } }
  fly(A, 3)
  run(100)
  check(charDB.rpFlight and charDB.rpFlight.to == "Thunder Bluff, Mulgore", "the flight under way, kept for the character")
  local B = mk("Ashka Windborn", { db = db, charDB = charDB, onTaxi = true, reloaded = true })
  local n = #(B.said or {})
  FakeGame.runSlash(B, "/rp flight", B.chatBox)
  local said = saidSince(B, n):lower()
  check(said:find("thunder bluff", 1, true) and said:find("two minutes", 1, true)
    and said:find("about four and a half minutes", 1, true), "after the /reload it still knows: " .. said)
  run(270)
  FakeGame.land(B)
  local r = db.rpFlights["Orgrimmar, Durotar > Thunder Bluff, Mulgore"]
  check(r.t == 400 and r.n == 3, "landed: the whole flight kept, across the /reload: " .. r.t .. ", " .. r.n)
  check(charDB.rpFlight == nil, "and nothing under way")
end

-- the pie, tapped open at the middle of the screen, and Talk clicked: its bubble open to click
local CX, CY = 720, 430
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
local function openTalk(c)
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
  local talk
  for _, b in ipairs(c.ns.rpWheel.slices) do if b.sit and b.sit.talk then talk = b end end
  check(talk, "Talk on the pie")
  FakeGame.moveCursor(c, centre(c, talk))
  FakeGame.mouseClick(c)
  tick(c, 0.4)
  check(c.ns.rpPieRing.isOpen(), "Talk's bubble open")
end
-- the bubble's button for a situation
local function inBubble(c, key)
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do
    if rb.item and rb.p > 0 and rb.item.sit and rb.item.sit.key == key then return rb end
  end
  error("no " .. key .. " in the bubble", 2)
end
local function tipText(c)
  local out = {}
  for _, l in ipairs(c.env.GameTooltip._lines or {}) do out[#out + 1] = tostring(l) end
  return table.concat(out, " / ")
end
local function clockSec(s)
  local m, sec = s:match("^(%d+):(%d%d)$")
  return tonumber(m) * 60 + tonumber(sec)
end

-- ------------------------------------------------------------------ a guess --
-- Orgrimmar to Thunder Bluff, never flown: its length on the map (two hops, through the Crossroads: 3831 and 2948
-- yards) at a taxi's speed, this account's own (Orgrimmar to the Crossroads, 4000 yards in 200 s: 20 a second), so
-- 339 s. 39 s in: about five minutes left (300 s). The line just says "about"; the tooltip says it's a guess, and gives
-- the plain facts: "Thunder Bluff: 5:00 left (flown 0:39)", counting down while it's up.
do
  local G = mk("Gorza Farstride")
  G.db().rpFlights = { ["Orgrimmar, Durotar > Crossroads, The Barrens"] = { t = 200, n = 1, yards = 4000 } }
  fly(G, 3)
  local yards = G.ns.rp.charDB().rpFlight.yards
  check(yards and math.abs(yards - 6779) <= 2, "the route's length on the map, hop by hop: " .. tostring(yards))
  run(39)
  local n = #(G.said or {})
  FakeGame.runSlash(G, "/rp flight", G.chatBox)
  local said = saidSince(G, n):lower()
  check(said:find("thunder bluff", 1, true) and said:find("about five minutes", 1, true), "a guess, said as about: " .. said)
  check(not said:find("guess", 1, true), "the line never says it's a guess: " .. said)
  openTalk(G)
  local rb = inBubble(G, "flight")
  rb._scripts.OnEnter(rb)
  tick(G, 0.1)
  local text = tipText(G)
  check(G.env.GameTooltip._text == "Flight", "the tooltip names it: " .. tostring(G.env.GameTooltip._text))
  local left, flown = text:match("Thunder Bluff: (%d+:%d%d) left %(flown (%d+:%d%d)%)")
  check(left and math.abs(clockSec(left) - 300) <= 1 and math.abs(clockSec(flown) - 39) <= 1,
    "the plain facts: " .. text)
  check(text:find("guess", 1, true), "the tooltip says it's a guess: " .. text)
  tick(G, 2)
  local left2 = tipText(G):match("Thunder Bluff: (%d+:%d%d) left")
  check(left2 and clockSec(left2) <= clockSec(left) - 1, "it counts down while it's up: " .. tipText(G))
  -- flown once, the route is known: no guess
  G.ns.rpWheel.close(true)
  run(300)
  FakeGame.land(G)
  fly(G, 3)
  run(60)
  openTalk(G)
  rb = inBubble(G, "flight")
  rb._scripts.OnEnter(rb)
  tick(G, 0.1)
  local kept = G.db().rpFlights["Orgrimmar, Durotar > Thunder Bluff, Mulgore"]
  check(kept and math.abs(kept.t - 342) <= 1, "the first flight's time kept: " .. tostring(kept and kept.t))
  left = tipText(G):match("Thunder Bluff: (%d+:%d%d) left")
  check(left and math.abs(clockSec(left) - (kept.t - 61)) <= 1 and not tipText(G):find("guess", 1, true),
    "flown once: its own time, no guess: " .. tipText(G))
  G.ns.rpWheel.close(true)
end

-- -------------------------------------------------------- as every other line --
-- Hold the key, flick out past Talk, on to Flight and let go: its line, Shift (/say) and Alt (the emote alone) as held.
-- Tap and click: right-click Flight for its lines, filled in, to pick one; Put on action bar makes /rp flight. On the
-- ground /rp flight says why not, in one line.
local sin, cos, sqrt = math.sin, math.cos, math.sqrt
local function flickTalkTo(c, key, mods)
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b
  for _, s in ipairs(c.ns.rpWheel.slices) do if s.sit and s.sit.talk then b = s end end
  local r = sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  FakeGame.moveCursor(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(c, 1 / 60)
  FakeGame.moveCursor(c, CX + b.spot.x * (r + 12) / r, CY + b.spot.y * (r + 12) / r)
  tick(c, 0.5)
  local rb = inBubble(c, key)
  local rx, ry = c.ns.rpPieRing.ringCentre()
  FakeGame.moveCursor(c, rx + sin(rb.angle) * 90, ry + cos(rb.angle) * 90)
  tick(c, 0.1)
  for k, v in pairs(mods or {}) do c[k] = v end
  FakeGame.keyUp(c, "T")
  for k in pairs(mods or {}) do c[k] = false end
  tick(c, 0.4)
end
local function chatTypes(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].chatType end
  return table.concat(out, ",")
end
do
  local P = mk("Pell Skyhook")
  local n = #(P.said or {})
  FakeGame.runSlash(P, "/rp flight", P.chatBox)
  check(#(P.said or {}) == n and tostring(P.chat[#P.chat]):find("only while you're on a flight path", 1, true),
    "on the ground: no line, one why not: " .. tostring(P.chat[#P.chat]))
  P.chatBox._attrs = { chatType = "GUILD" }
  P.env.IsInGuild = function() return true end
  fly(P, 2)
  run(70)
  -- Flight goes to your group whatever Say or Group is set to (the Director, 18 Dec: "flight messages should default
  -- to raid/party"): party in a party, raid in a raid, /say with no group; Shift sends that one press to /say.
  -- A Flight line goes out as a single message: WAY (PARTY/RAID, or SAY for speech-only) or EMOTE (action/combo in SAY).
  local function only(types, way) return types == way or (way == "SAY" and types == "EMOTE") end
  check(P.ns.rp.chatWay() == "say", "toggle starts on Say")
  local live0 = P.ns.rpFlight.situation()
  local emoteIdx
  for i, l in ipairs(live0.lines) do if l.kind == "emote" then emoteIdx = i break end end
  check(emoteIdx ~= nil, "Flight has an emote+speech line to check")
  -- no group: /say (never the guild the chat box is on)
  n = #(P.said or {})
  flickTalkTo(P, "flight")
  check(saidSince(P, n):find("Crossroads", 1, true) and only(chatTypes(P, n), "SAY"),
    "no group: /say, not the guild the chat box is on: " .. chatTypes(P, n) .. ": " .. saidSince(P, n))
  -- in a party, toggle still on Say: single PARTY message (and flicked: PARTY)
  local inGroup, inRaid = P.env.IsInGroup, P.env.IsInRaid
  P.env.IsInGroup = function() return true end
  n = #(P.said or {})
  FakeGame.runSlash(P, "/rp flight " .. emoteIdx, P.chatBox)
  check(saidSince(P, n):find("Crossroads", 1, true) and chatTypes(P, n) == "PARTY",
    "in a party with toggle on Say: single PARTY message: " .. chatTypes(P, n) .. ": " .. saidSince(P, n))
  n = #(P.said or {})
  flickTalkTo(P, "flight")
  check(saidSince(P, n):find("Crossroads", 1, true) and only(chatTypes(P, n), "PARTY"),
    "flicked to Flight in a party (toggle on Say): PARTY: " .. chatTypes(P, n) .. ": " .. saidSince(P, n))
  -- in a raid, toggle still on Say: RAID
  P.env.IsInRaid = function() return true end
  n = #(P.said or {})
  flickTalkTo(P, "flight")
  check(saidSince(P, n):find("Crossroads", 1, true) and only(chatTypes(P, n), "RAID"),
    "flicked to Flight in a raid (toggle on Say): RAID: " .. chatTypes(P, n) .. ": " .. saidSince(P, n))
  P.env.IsInRaid = inRaid
  -- Shift in a party: the other way, /say
  n = #(P.said or {})
  flickTalkTo(P, "flight", { shift = true })
  check(saidSince(P, n):find("Crossroads", 1, true) and only(chatTypes(P, n), "SAY"),
    "Shift in a party: /say: " .. chatTypes(P, n) .. ": " .. saidSince(P, n))
  -- toggle on Group too: still PARTY, Shift still /say
  P.ns.rp.setChatWay("group")
  n = #(P.said or {})
  flickTalkTo(P, "flight")
  check(saidSince(P, n):find("Crossroads", 1, true) and only(chatTypes(P, n), "PARTY"),
    "in a party with toggle on Group: still PARTY: " .. chatTypes(P, n))
  n = #(P.said or {})
  flickTalkTo(P, "flight", { shift = true })
  check(saidSince(P, n):find("Crossroads", 1, true) and only(chatTypes(P, n), "SAY"),
    "Shift in a party with toggle on Group: /say: " .. chatTypes(P, n))
  P.ns.rp.setChatWay("say")
  -- Alt: the emote alone, as ever
  n = #(P.said or {})
  flickTalkTo(P, "flight", { alt = true })
  check(chatTypes(P, n) == "EMOTE", "Alt: the emote alone: " .. chatTypes(P, n) .. ": " .. saidSince(P, n))
  -- tap, Talk, hover & right-click Flight in a party (toggle on Say): tooltip says your party, picked line goes to PARTY
  openTalk(P)
  local rb = inBubble(P, "flight")
  rb._scripts.OnEnter(rb)
  tick(P, 0.1)
  check(tipText(P):find("to your party. Shift: /say.", 1, true), "Flight tooltip in a party: " .. tipText(P))
  FakeGame.moveCursor(P, centre(P, rb))
  FakeGame.mouseClick(P, "RightButton")
  local m = P.ns.rp.menu
  check(m and m:IsShown(), "right-click Flight: its lines to pick from")
  local rows = {}
  for _, r in ipairs(m.buttons) do if r._shown then rows[#rows + 1] = r end end
  local live = P.ns.rpFlight.situation()
  check(#rows == #live.lines + 2 and rows[#rows - 1].text._text == "Put on action bar" and rows[#rows].text._text == "Wheel spells...",
    "its lines, then Put on action bar and Wheel spells...: " .. #rows)
  for i = 1, #rows - 2 do
    local t = rows[i].text._text
    check(t:find("Crossroads", 1, true) and not t:find("[{}]"), "each line filled in as it would go: " .. t)
  end
  n = #(P.said or {})
  FakeGame.click(P, rows[1])
  check(saidSince(P, n):find("Crossroads", 1, true) and only(chatTypes(P, n), "PARTY"),
    "a line picked in a party: PARTY: " .. chatTypes(P, n) .. ": " .. saidSince(P, n))
  P.env.IsInGroup = inGroup
  P.ns.rpWheel.close(true)
  tick(P, 0.4)
  check(P.ns.rp.toBar("flight") == nil, "Put on action bar: made")
  local made
  for _, mac in pairs(P.macros) do if mac.body == "/rp flight" then made = mac end end
  check(made and made.icon == "Ability_Mount_Wyvern_01", "a macro saying /rp flight, with Flight's picture")
end

-- ------------------------------------------------------------ the game's timing --
-- UnitOnTaxi may say so a moment after control goes, and still say so a moment after it comes back: the flight is
-- timed from take-off to landing all the same.
do
  local L = mk("Lagga Slowwing")
  fly(L, 2, 0.5)
  check(L.ns.rp.charDB().rpFlight == nil, "control gone, not on the taxi yet: nothing")
  run(1)
  local cur = L.ns.rp.charDB().rpFlight
  check(cur and cur.to == "Crossroads, The Barrens" and cur.timed, "a moment later: under way, where to known, timed")
  run(150)
  L.fire("PLAYER_CONTROL_GAINED")
  run(0.5)
  L.onTaxi = false
  run(3)
  local r = (L.db().rpFlights or {})["Orgrimmar, Durotar > Crossroads, The Barrens"]
  check(r and r.t == 151, "timed from take-off to landing: " .. tostring(r and r.t))
end

-- A login (not a /reload) with a flight kept from before it: still under way and where to known, but how far along
-- isn't: its line says where to and how long since the login, no time left; and it's never timed.
do
  local db, charDB = {}, { rpVoice = { voice = "grim" } }
  local A = mk("Rhea Relog", { db = db, charDB = charDB })
  db.rpFlights = { ["Orgrimmar, Durotar > Thunder Bluff, Mulgore"] = { t = 400, n = 1 } }
  fly(A, 3)
  run(100)
  local B = mk("Rhea Relog", { db = db, charDB = charDB, onTaxi = true })
  local n = #(B.said or {})
  FakeGame.runSlash(B, "/rp flight", B.chatBox)
  local said = saidSince(B, n):lower()
  check(said:find("thunder bluff", 1, true) and said:find("under a minute", 1, true) and not said:find("about", 1, true),
    "logged in mid-flight: where to, flown since the login, no time left: " .. said)
  run(200)
  FakeGame.land(B)
  check(db.rpFlights["Orgrimmar, Durotar > Thunder Bluff, Mulgore"].n == 1, "and never timed")
end

-- Its lines come from its shuffle bag as every situation's do: each once before any comes again, though the words
-- change as the minutes pass (a line is held by its words as written). Nothing of Flight's runs every frame, and its
-- one hook is the read-only one on TakeTaxiNode.
do
  local S = mk("Sef Shuffle")
  local F = S.ns.rpFlight
  fly(S, 2)
  run(70)
  local seen, k = {}, #F.situation().lines
  for i = 1, k do
    if i == 3 then run(40) end
    local live = F.situation()
    local n = #(S.said or {})
    FakeGame.runSlash(S, "/rp flight", S.chatBox)
    local got, id = saidSince(S, n), nil
    for _, l in ipairs(live.lines) do
      local want = {}
      for _, m in ipairs(S.ns.RpLines.outgoing(l, "SAY")) do want[#want + 1] = m.text end
      if table.concat(want, " | ") == got then id = l.id end
    end
    check(id and not seen[id], "line " .. i .. " of " .. k .. ": one not said yet this round: " .. got)
    seen[id] = true
  end
  for f, fn in pairs(S.updaters) do
    local src = debug.getinfo(fn, "S").source
    check(src ~= "@RpFlight.lua", "nothing of Flight's runs every frame")
  end
  local hooked = {}
  for _, h in ipairs(S.hooks) do hooked[#hooked + 1] = tostring(h) end
  check(table.concat(hooked, ","):find("TakeTaxiNode", 1, true) and #FakeGame.tainted(S) == 0,
    "the one hook, on TakeTaxiNode, and nothing of the game's written to: " .. table.concat(hooked, ","))
end

-- ---------------------------------------------------------- every voice's lines --
-- Each of the seven voices has its own Flight lines, four or more where to and how long are known, and some for each of
-- the rarer cases (no time known for the route; where to not known). Made for every race at both accent strengths and
-- filled for each case: every token put in, what's known said and nothing else, lines chat takes, emotes that read
-- after the name with their speech one quote at the end, lines the editor would keep.
do
  local Z = mk("Zuljin Voices")
  local V, R, F = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.rpFlight
  local QUOTE = '"'
  local CASES = {
    { name = "known", f = { dest = "Thunder Bluff", flown = 130, left = 270 }, want = { "Thunder Bluff", "two minutes", "about four and a half minutes" } },
    { name = "no time", f = { dest = "Thunder Bluff", flown = 130 }, want = { "Thunder Bluff", "two minutes" } },
    { name = "where to unknown", f = { flown = 130 }, want = { "two minutes" } },
  }
  for _, voice in ipairs(V.VOICES) do
    local own = V.LINES[voice.key] and V.LINES[voice.key].flight
    check(type(own) == "table", voice.name .. " has Flight lines of its own")
    local tiers = { 0, 0, 0 }
    for _, e in ipairs(own) do
      for i, case in ipairs(CASES) do if F.fits(e[2], case.f) then tiers[i] = tiers[i] + 1 end end
    end
    check(tiers[1] >= 4 and tiers[2] >= 1 and tiers[3] >= 1, voice.name .. ": lines for each case (known, no time, where to "
      .. "unknown): " .. table.concat(tiers, ", "))
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local who = { voice = voice.key, race = race, strength = strength, class = "WARRIOR", raceName = "Human" }
        for _, l in ipairs(V.lines("flight", who)) do
          local fits = 0
          for _, case in ipairs(CASES) do
            if F.fits(l.text, case.f) then
              fits = fits + 1
              local text = F.fill(l.text, case.f)
              local where = voice.name .. " " .. race .. " " .. strength .. " (" .. case.name .. "): " .. text
              check(not text:find("[{}]"), "every token put in: " .. where)
              for _, w in ipairs(case.want) do check(text:lower():find(w:lower(), 1, true), "says " .. w .. ": " .. where) end
              if not case.f.left then check(not text:find("about", 1, true), "no time it doesn't know: " .. where) end
              local line = { kind = l.kind, text = text }
              check(#text <= R.LIMIT and R.problem(line) == nil, "a line chat takes and the editor keeps: " .. where)
              if l.kind == "emote" then
                check(text:match("^%l"), "an emote reads after the name: " .. where)
                local q = select(2, text:gsub(QUOTE, ""))
                check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), "an emote's speech is one quote at its end: " .. where)
              end
            end
          end
          check(fits == 1, voice.name .. ": each line fits one case: " .. l.text)
        end
      end
    end
  end
end

-- --------------------------------------------------------- where to isn't known --
-- A quest's ride: on a taxi with no click on a flight master's map. A minute and a half in, its line says only how
-- long you've flown; its tooltip says where to isn't known. Landing keeps nothing (no route to keep it by).
do
  local Q = mk("Quilla Ridesky")
  Q.onTaxi = true
  Q.fire("PLAYER_CONTROL_LOST")
  run(90)
  local n = #(Q.said or {})
  FakeGame.runSlash(Q, "/rp flight", Q.chatBox)
  local said = saidSince(Q, n):lower()
  check(said:find("a minute and a half", 1, true), "how long flown: " .. said)
  check(not said:find("about", 1, true) and not said:find("crossroads", 1, true) and not said:find("orgrimmar", 1, true)
    and not said:find("[{}]"), "and nothing it doesn't know: " .. said)
  openTalk(Q)
  local rb = inBubble(Q, "flight")
  rb._scripts.OnEnter(rb)
  tick(Q, 0.1)
  check(tipText(Q):find("Flown 1:3%d %(where to isn't known%)"), "its tooltip: " .. tipText(Q))
  Q.ns.rpWheel.close(true)
  run(60)
  FakeGame.land(Q)
  check(next(Q.db().rpFlights or {}) == nil, "landing keeps no time: no route")
end
