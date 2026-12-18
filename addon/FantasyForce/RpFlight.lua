-- FantasyForce RP lines, Flight (the Director, 18 Dec: "can we add an option to the pie menu that reports your in
-- progress flight time and time to landing in RP voice?"). While you're on a flight path a Flight situation is there,
-- first among what only speaks (so in Talk, RpPieTalk.lua; with Talk off, on the pie); on the ground it's gone. Its
-- lines say, in your voice, where you're going, how long you've flown and how long till you land, as a person says a
-- time ("a minute and a half", "about two minutes"). /rp flight says one too.
--
--   Where to: the game says when you take off and land (PLAYER_CONTROL_LOST and _GAINED, with UnitOnTaxi), and the
--   flight master's open map says where from and the route's hops, but nothing the game sends says which node was
--   taken: only the click does. So the click is read by a post-hook on the game's TakeTaxiNode (hooksecurefunc: the
--   game's call runs untouched, then ours reads the map), as flight timer addons do. A flight it never saw clicked (a
--   quest's ride, one under way when the addon loaded) is "where to isn't known": its lines say how long you've flown.
--   How long: every flight seen from take-off to landing is timed and kept for the account by its route
--   (FantasyForceDB.rpFlights), so the next on that route knows. A route never flown is a guess from its length on the
--   map at a taxi's speed (the account's own flights', else SPEED): its line just says "about", the tooltip says it's
--   a guess. The flight under way is kept for the character (FantasyForceCharDB.rpFlight), so a /reload knows it.
--   Nothing runs on the ground but those few events, and nothing every frame: the wheel's own tooltip clock (while it's
--   open) counts down. Nothing of the game's is written to.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.RpLines or not ns.RpVoices or not ns.ffx then return end
local rp, R, V, x = ns.rp, ns.RpLines, ns.RpVoices, ns.ffx
local try, str, after = ns.try, ns.str, ns.after
local num, initDB, newFrame = x.num, x.initDB, x.newFrame
local type, ipairs, pairs, pcall = type, ipairs, pairs, pcall
local floor, max, sqrt = math.floor, math.max, math.sqrt
local strlower = string.lower

-- ICONS: a flight master's mount, by faction (the game's own pictures): a wind rider, a gryphon for the Alliance.
-- TAKE_WAIT: seconds a click on the map, or control going, still counts as this take-off (the taxi lifts off a moment
-- after the click); CHECKS: seconds after control goes or comes back to look again (UnitOnTaxi may lag the event).
-- SPEED: a taxi's yards a second along its route's hops as the map draws them (straight; the real path bends), till
-- this account's flights say better. MAX: a time past this (seconds) is no flight's.
local F = { KEY = "flight", LABEL = "Flight", ICONS = { Horde = "Ability_Mount_Wyvern_01", Alliance = "Ability_Mount_Gryphon_01" },
  TAKE_WAIT = 10, CHECKS = { 1, 3 }, SPEED = 25, MAX = 3600 }
ns.rpFlight = F

local function now() return num(try(time), 0) end

function F.icon()
  return try(UnitFactionGroup, "player") == "Alliance" and F.ICONS.Alliance or F.ICONS.Horde
end

-- -------------------------------------------------------------- the flight --

-- The flight under way, kept for the character: { from, to (its nodes' names, "Orgrimmar, Durotar"; nil when not known),
-- yards (its route's length), start (time()), timed (seen from take-off: its time is kept when it lands), lost (relogged
-- mid-flight: how far along isn't known) }; nil.
function F.current()
  local c = rp.charDB()
  return type(c.rpFlight) == "table" and c.rpFlight or nil
end

-- A route's name in the account's times: "Orgrimmar, Durotar > Crossroads, The Barrens".
function F.route(from, to) return from .. " > " .. to end

-- The account's flight times, by route: { t = seconds, n = times flown, yards }.
function F.routes()
  local db = initDB()
  return type(db.rpFlights) == "table" and db.rpFlights or {}
end

-- A route's length in yards: each hop's on the open map (0..1 across) at the map's size; nil when the map can't say.
function F.length(slot)
  local w, h = try(C_Map and C_Map.GetMapWorldSize, try(GetTaxiMapID))
  w, h = num(w, 0), num(h, 0)
  local hops = num(try(GetNumRoutes, slot), 0)
  if w <= 0 or h <= 0 or hops < 1 then return nil end
  local yards = 0
  for hop = 1, hops do
    local ax, ay = try(TaxiNodePosition, try(TaxiGetNodeSlot, slot, hop, true))
    local bx, by = try(TaxiNodePosition, try(TaxiGetNodeSlot, slot, hop, false))
    if not (num(ax) and num(ay) and num(bx) and num(by)) then return nil end
    yards = yards + sqrt(((bx - ax) * w) ^ 2 + ((by - ay) * h) ^ 2)
  end
  return yards > 0 and floor(yards + 0.5) or nil
end

-- The click on the flight master's map (the game's TakeTaxiNode, which its buttons call): where from, where to and the
-- route's length, read off the map while it's still open.
function F.taken(slot)
  local to = str(try(TaxiNodeName, slot))
  if to == "" then return end
  local from
  for i = 1, num(try(NumTaxiNodes), 0) do
    if try(TaxiNodeGetType, i) == "CURRENT" then from = str(try(TaxiNodeName, i)) break end
  end
  F.pending = { from = from ~= "" and from or nil, to = to, yards = F.length(slot), at = now() }
end

-- A flight's time, kept for the account by its route: only a whole flight seen from take-off, node to known node.
function F.keep(cur, sec)
  if not (cur.from and cur.to) or sec < 1 or sec > F.MAX then return end
  local db = initDB()
  if type(db.rpFlights) ~= "table" then db.rpFlights = {} end
  local key = F.route(cur.from, cur.to)
  local r = type(db.rpFlights[key]) == "table" and db.rpFlights[key] or {}
  r.t, r.n, r.yards = floor(sec + 0.5), num(r.n, 0) + 1, cur.yards or r.yards
  db.rpFlights[key] = r
end

local function fresh(at, t) return at and t - at <= F.TAKE_WAIT and at or nil end

-- What the game says now. On a taxi with no flight kept: one starts, at take-off (control going, else the click), the
-- click a moment ago its route; else where to isn't known. Off it with one kept: it's over, its time kept when it
-- landed a moment ago (control back). The flight under way, or nil.
function F.check()
  local cur, t = F.current(), now()
  local on = try(UnitOnTaxi, "player") and true or false
  if on and not cur then
    local p = F.pending
    F.pending = nil
    local clicked = p and fresh(p.at, t)
    local lost = fresh(F.lostAt, t)
    if lost and clicked and lost < clicked then lost = nil end -- control went before the click: something else
    cur = { start = lost or clicked or t, timed = (lost or clicked) and true or false }
    if clicked then cur.from, cur.to, cur.yards = p.from, p.to, p.yards end
    rp.charDB().rpFlight = cur
  elseif cur and not on then
    rp.charDB().rpFlight = nil
    local landed = fresh(F.gainedAt, t)
    if landed and cur.timed and not cur.lost then F.keep(cur, landed - num(cur.start, landed)) end
    cur = nil
  end
  return on and cur or nil
end

-- Control going (a taxi lifting off, or a stun, a fear ...) or coming back: looked at now and again a moment later.
local function soon()
  F.check()
  for _, sec in ipairs(F.CHECKS) do after(sec, F.check) end
end
function F.lost() F.lostAt = now() soon() end
function F.gained() F.gainedAt = now() soon() end

-- In the world (a login, a /reload): a flight kept from before a login is under way still, but how far along isn't
-- known (and it's never timed); after a /reload it's as it was.
function F.entered(initial)
  local cur = F.current()
  if cur and initial then cur.lost, cur.timed, cur.start = true, false, now() end
  F.check()
end

-- ---------------------------------------------------------------- the line --

-- A node's place: its name before the zone ("Crossroads, The Barrens": Crossroads); nil for none.
function F.place(name)
  local s = str(name):match("^%s*(.-)%s*$")
  s = s:match("^(.-)%s*,") or s
  return s ~= "" and s or nil
end

-- A taxi's speed, yards a second along a route's hops: this account's flights', else SPEED.
function F.speed()
  local yards, sec = 0, 0
  for _, r in pairs(F.routes()) do
    if type(r) == "table" and num(r.yards, 0) > 0 and num(r.t, 0) > 0 then yards, sec = yards + r.yards, sec + r.t end
  end
  return (yards > 0 and sec > 0) and yards / sec or F.SPEED
end

-- How long a flight takes, and whether it's a guess: its route's kept time, else its length at a taxi's speed; nil.
function F.total(cur)
  local r = cur.from and cur.to and F.routes()[F.route(cur.from, cur.to)]
  if type(r) == "table" and num(r.t, 0) > 0 then return r.t, false end
  if num(cur.yards, 0) > 0 then return cur.yards / F.speed(), true end
  return nil
end

-- What's known of a flight at t: { dest (where to: its place), flown (seconds), left (seconds, when known or guessed),
-- guess (left is a guess) }.
function F.facts(cur, t)
  local f = { flown = max(0, t - num(cur.start, t)), dest = F.place(cur.to) }
  if f.dest and not cur.lost then
    local total, guess = F.total(cur)
    if total then f.left, f.guess = total - f.flown, guess end
  end
  return f
end

-- A time as a person says it: "under a minute", "a minute and a half", "two minutes"; about: "about two minutes".
-- Half minutes to five, whole ones to twelve, then fives.
local NUMBERS = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
  [15] = "fifteen", [20] = "twenty", [25] = "twenty-five", [30] = "thirty" }
function F.spoken(sec, about)
  sec = num(sec, 0)
  if sec < 50 then return "under a minute" end
  local a = about and "about " or ""
  if sec < 80 then return a .. "a minute" end
  if sec < 105 then return a .. "a minute and a half" end
  if sec < 315 then
    local halves = floor(sec / 30 + 0.5)
    return a .. NUMBERS[floor(halves / 2)] .. (halves % 2 == 1 and " and a half" or "") .. " minutes"
  end
  local m = floor(sec / 60 + 0.5)
  if m > 12 then m = floor(m / 5 + 0.5) * 5 end
  if m > 30 then return "over half an hour" end
  return a .. NUMBERS[m] .. " minutes"
end

-- Whether a line says all that's known and nothing that isn't: how long you've flown always; where to and how long
-- left exactly when they're known.
local function has(text, token) return strlower(text):find("{" .. token .. "}", 1, true) ~= nil end
function F.fits(text, f)
  return has(text, "flown") and has(text, "dest") == (f.dest ~= nil) and has(text, "left") == (f.left ~= nil)
end

-- A line's flight words put in: {dest} where to, {flown} how long flown, {left} how long till you land (about).
function F.fill(text, f)
  return V.put(text, { dest = f.dest, flown = F.spoken(f.flown), left = f.left and F.spoken(f.left, true) })
end

-- Flight as it is now, while you're on a flight path: its lines made for you (your voice's, V.LINES[voice].flight, in
-- your race's words and accent), those that say what's known, filled in (each held by its words as written, so the
-- shuffle bag knows it whatever the time). Goes to your party or raid by default whatever Say or Group is set to
-- (chatWay = "group", RpChat.lua: /say with no group, Shift sends to /say). Nil and why not on the ground.
function F.situation()
  local cur = F.check()
  if not cur then return nil, "Flight: only while you're on a flight path." end
  local f = F.facts(cur, now())
  local lines = {}
  for _, l in ipairs(V.lines(F.KEY, rp.who())) do
    if F.fits(l.text, f) then lines[#lines + 1] = { kind = l.kind, text = F.fill(l.text, f), anim = l.anim, id = l.text } end
  end
  return { key = F.KEY, label = F.LABEL, icon = F.icon(), lines = lines, about = F.about, clock = F.clock, chatWay = "group" }
end

-- Its tooltip's plain facts, in place of a first line (RpWheel's tipLines): "Orgrimmar: 2:47 left (flown 1:10)", and
-- when the time left is a guess, a line saying so. { { text, r, g, b } }.
function F.about()
  local cur = F.current()
  if not cur then return { { "Landed.", 1, 1, 1 } } end
  local f = F.facts(cur, now())
  local flown = "flown " .. R.restClock(f.flown)
  local text
  if not f.dest then text = "Flown " .. R.restClock(f.flown) .. " (where to isn't known)"
  elseif not f.left then text = f.dest .. " (" .. flown .. ")"
  else text = f.dest .. ": " .. R.restClock(max(0, f.left)) .. " left (" .. flown .. ")" end
  local out = { { text, 1, 1, 1 } }
  if f.guess then out[2] = { "A guess: you haven't flown this route yet.", 0.7, 0.7, 0.7 } end
  return out
end

-- Its tooltip's clock (drawn again as it changes, while the wheel is open): how long till you land, else how long
-- you've flown.
function F.clock()
  local cur = F.current()
  if not cur then return nil end
  local f = F.facts(cur, now())
  return R.restClock(f.left and max(0, f.left) or f.flown)
end

-- /rp flight (its word or name, any case): Flight as it is now, or nil and why not; nil for any other word.
function F.find(word)
  word = strlower(str(word)):match("^%s*(.-)%s*$")
  if word ~= F.KEY and word ~= strlower(F.LABEL) then return nil end
  return F.situation()
end

-- ------------------------------------------------------------------ events --

function F.event(event, initial)
  if event == "PLAYER_CONTROL_LOST" then F.lost()
  elseif event == "PLAYER_CONTROL_GAINED" then F.gained()
  elseif event == "PLAYER_ENTERING_WORLD" then F.entered(initial) end
end

local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event, ...) pcall(F.event, event, ...) end)
end
-- the click on a flight master's map: a read-only post-hook (the one hook here; the game's call runs as it is)
if type(hooksecurefunc) == "function" and type(TakeTaxiNode) == "function" then
  pcall(hooksecurefunc, "TakeTaxiNode", function(slot) pcall(F.taken, slot) end)
end
