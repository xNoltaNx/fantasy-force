-- Buff up (RpBuffs.lua's B.up, through RpPie.lua's key) on pretend characters (run by kos.test.ts): a double tap of the
-- Wheel key (the second press within a moment of the first's release) casts the next buff you need, on the second
-- tap's release, through the pie's own secure button: your own self-buff for your spec first (missing, or under 5
-- minutes), then each long group buff your class knows, on whoever needs it (RpBuffs' pick). One cast per double tap.
-- Nothing needed: one line, "All buffed.". In a fight nothing secure may change: one line, and nothing cast. A single
-- tap and a hold are as they were.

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

-- What each buff spell puts on whoever it lands on.
local LANDS = { ["Arcane Intellect"] = true, ["Power Word: Fortitude"] = true, ["Mage Armor"] = true,
  ["Ice Armor"] = true, ["Frost Armor"] = true, ["Inner Fire"] = true, ["Blessing of Might"] = true,
  ["Blessing of Wisdom"] = true, ["Blessing of Kings"] = true, ["Devotion Aura"] = 0, ["Righteous Fury"] = true,
  ["Retribution Aura"] = 0, ["Demon Armor"] = true, ["Demon Skin"] = true, ["Lightning Shield"] = true,
  ["Aspect of the Hawk"] = 0, ["Omen of Clarity"] = true, ["Mark of the Wild"] = true }

-- A character, alone or in a group (opts.group: fakegame.lua's client.group); its buffs land as cast (30 minutes;
-- an aura or aspect never ends). opts.talents: points in each tree, in the game's order.
local function mk(name, class, opts)
  opts = opts or {}
  local c
  local o = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpTalk = false, rpNested = "ring", rpRest = opts.rest or 0 },
    known = opts.known, hardware = true, bindingsXml = BINDINGS_XML, bags = opts.bags, talents = opts.talents,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
    onCast = function(spell, unit)
      local lasts = LANDS[spell]
      if not lasts or c.miss then return end
      local m = c.unit(unit or "target") or c.unit("player")
      if not m then return end
      local secs = lasts == 0 and 0 or 1800
      if m.me then c.auras = c.auras or {} c.auras[spell] = secs else m.auras = m.auras or {} m.auras[spell] = secs end
    end }
  c = FakeGame.newClient(o)
  c.group = opts.group
  c.auras = opts.auras or {}
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end
local function lastCast(c) return c.casts and c.casts[#c.casts] end
local function castOn(c)
  local l = lastCast(c)
  return l and c.env.UnitName(l.unit or "target") or nil
end
local function shown(c) return c.ns.rpWheel.shown() and true or false end

local CX, CY = 720, 430
-- Two quick taps of key (T unless said), the second pressed gap seconds after the first's release: what the second
-- tap's release did.
local function doubleTap(c, key, gap)
  key = key or "T"
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, key)
  tick(c, 0.1)
  FakeGame.keyUp(c, key)
  tick(c, gap or 0.15)
  FakeGame.keyDown(c, key)
  local open = shown(c)
  tick(c, 0.1)
  local casts, said, chat = #(c.casts or {}), #(c.said or {}), #c.chat
  FakeGame.keyUp(c, key)
  local got = { cast = #(c.casts or {}) > casts and lastCast(c) or nil, said = #(c.said or {}) > said, chat = chat,
    openAtSecond = open, open = shown(c) }
  got.spell = got.cast and got.cast.spell
  got.on = got.cast and castOn(c)
  tick(c, 0.3)
  run(2) -- the time a player takes between double taps (past the global cooldown)
  return got
end

local MAGE = { ["Arcane Intellect"] = true, ["Conjure Water"] = true }

-- ------------------------------------------------------- double tap, tap, hold --
-- A double tap casts your next buff and closes the tap's pie; a single tap leaves the pie open, as before; the key
-- again after a while closes it and casts nothing; a hold and a flick is the slice's, as before.
do
  local Z = mk("Zuljin", "MAGE", { known = MAGE })
  local got = doubleTap(Z)
  check(got.spell == "Arcane Intellect" and got.on == "Zuljin",
    "a double tap: Arcane Intellect on you: " .. tostring(got.spell) .. " on " .. tostring(got.on))
  check(not got.openAtSecond and not got.open, "the tap's pie closes at the second press")
  check(got.said, "and the Intellect slice's line")
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))

  -- a single tap: the pie open to click, nothing cast
  Z.auras = {}
  local casts = #Z.casts
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.1)
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.6)
  check(shown(Z) and #Z.casts == casts, "a single tap: the pie stays open, nothing cast")
  -- the key again, well after: it closes, and its release casts nothing
  FakeGame.keyDown(Z, "T")
  check(not shown(Z), "the key again closes it")
  tick(Z, 0.1)
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.3)
  check(not shown(Z) and #Z.casts == casts, "and casts nothing")
  -- the second press a moment too late: as the key again
  got = doubleTap(Z, "T", 0.5)
  check(not got.cast and not got.open, "the second press 0.5 s after: it only closes the pie")

  -- a hold, a flick toward Water and let go: Water, as before
  local W = Z.ns.rpWheel
  FakeGame.moveCursor(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 2 / 60)
  local water
  for _, b in ipairs(W.slices or {}) do if b.sit and b.sit.key == "water" then water = b end end
  local r = math.sqrt(water.spot.x ^ 2 + water.spot.y ^ 2)
  FakeGame.moveCursor(Z, CX + water.spot.x / r * 120, CY + water.spot.y / r * 120)
  tick(Z, 1 / 60)
  FakeGame.keyUp(Z, "T")
  check(lastCast(Z).spell == "Conjure Water", "a hold and flick: the slice's spell: " .. tostring(lastCast(Z).spell))
  W.close(true)
  tick(Z, 0.3)
  run(2)
  -- a hold, then a quick press: no double tap (only a tap's release starts one)
  FakeGame.moveCursor(Z, CX, CY)
  casts = #Z.casts
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.5)
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.1)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.1)
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts, "held in the middle and let go, then a quick press: nothing cast")
  W.close(true)
  tick(Z, 0.3)
  run(2)
end

-- ------------------------------------------------------------ self-buff first --
-- Your own self-buff for your spec (the tree with most points) first, best rank known; then the group's. The Director's
-- mage, Arcane 32/16/3: Mage Armor, then Arcane Intellect, then all buffed: nothing cast, no line.
local ARMORS = { ["Mage Armor"] = true, ["Ice Armor"] = true, ["Frost Armor"] = true, ["Arcane Intellect"] = true,
  ["Conjure Water"] = true }
do
  local Z = mk("Zuljin", "MAGE", { known = ARMORS, talents = { 32, 16, 3 } })
  local got = doubleTap(Z)
  check(got.spell == "Mage Armor" and got.on == "Zuljin", "Arcane: Mage Armor first: " .. tostring(got.spell))
  check(not got.said, "no slice casts Mage Armor: no line")
  got = doubleTap(Z)
  check(got.spell == "Arcane Intellect" and got.on == "Zuljin", "then Arcane Intellect: " .. tostring(got.spell))
  got = doubleTap(Z)
  check(not got.cast and not got.said, "then nothing cast, no line: " .. tostring(got.spell))
  check(printed(Z, "All buffed.", got.chat + 1), "one line: All buffed.")
  -- under 5 minutes left: again; over: not
  Z.auras["Mage Armor"] = 200
  got = doubleTap(Z)
  check(got.spell == "Mage Armor", "Mage Armor under 5 minutes: again: " .. tostring(got.spell))
  Z.auras["Mage Armor"] = 400
  got = doubleTap(Z)
  check(not got.cast, "over 5 minutes left: all buffed: " .. tostring(got.spell))

  -- Fire: Mage Armor too; Frost: Ice Armor
  local F = mk("Fen", "MAGE", { known = ARMORS, talents = { 10, 31, 0 } })
  got = doubleTap(F)
  check(got.spell == "Mage Armor", "Fire: Mage Armor: " .. tostring(got.spell))
  local I = mk("Iso", "MAGE", { known = ARMORS, talents = { 0, 10, 41 } })
  got = doubleTap(I)
  check(got.spell == "Ice Armor", "Frost: Ice Armor: " .. tostring(got.spell))
  -- before Mage Armor (34): the best armor known; before Ice Armor (30), Frost Armor; no talents yet: the first tree's
  local Y = mk("Yen", "MAGE", { known = { ["Ice Armor"] = true, ["Frost Armor"] = true }, talents = { 15, 0, 0 } })
  got = doubleTap(Y)
  check(got.spell == "Ice Armor", "Arcane, no Mage Armor yet: Ice Armor: " .. tostring(got.spell))
  local N = mk("Nub", "MAGE", { known = { ["Frost Armor"] = true } })
  got = doubleTap(N)
  check(got.spell == "Frost Armor", "no talents, Frost Armor only: Frost Armor: " .. tostring(got.spell))
end
