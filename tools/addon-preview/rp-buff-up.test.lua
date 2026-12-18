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

-- What each buff spell puts on whoever it lands on, and for how long (seconds; 0: never ends, an aura or aspect).
local LANDS = { ["Arcane Intellect"] = 1800, ["Power Word: Fortitude"] = 1800, ["Mage Armor"] = 1800,
  ["Ice Armor"] = 1800, ["Frost Armor"] = 1800, ["Inner Fire"] = 600, ["Blessing of Might"] = 300,
  ["Blessing of Wisdom"] = 300, ["Blessing of Kings"] = 300, ["Devotion Aura"] = 0, ["Righteous Fury"] = 1800,
  ["Retribution Aura"] = 0, ["Sanctity Aura"] = 0, ["Demon Armor"] = 1800, ["Demon Skin"] = 1800,
  ["Lightning Shield"] = 600, ["Aspect of the Hawk"] = 0, ["Omen of Clarity"] = 600, ["Mark of the Wild"] = 1800 }

-- A character, alone or in a group (opts.group: fakegame.lua's client.group); its buffs land as cast (LANDS).
-- opts.talents: points in each tree, in the game's order.
local function mk(name, class, opts)
  opts = opts or {}
  local c
  local o = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpTalk = false, rpNested = "ring", rpRest = opts.rest or 0 },
    known = opts.known, hardware = true, bindingsXml = BINDINGS_XML, bags = opts.bags, talents = opts.talents,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
    onCast = function(spell, unit)
      local secs = LANDS[spell]
      if not secs or c.miss then return end
      local m = c.unit(unit or "target") or c.unit("player")
      if not m then return end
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
  -- move onto Water's own spot (with Talk off and 20 slices the flat pie splits into two rings, so 120 px overshoots)
  FakeGame.moveCursor(Z, CX + water.spot.x, CY + water.spot.y)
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
  -- with every class's spells (rp-spells), the mage's Armor fly-out casts Mage Armor, so its line goes; without, none
  local armorSlice = false
  for _, s in ipairs(Z.ns.RpClasses and Z.ns.RpClasses.CLASSES.MAGE or {}) do
    for _, f in ipairs(s.flyout or {}) do if f.spell == "Mage Armor" then armorSlice = true end end
  end
  check(got.said == armorSlice, "Mage Armor's line only when a slice casts it: said " .. tostring(got.said))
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

-- ------------------------------------------------------------------- the party --
-- Then Intellect on whoever lacks it (your target first, if a mana user; never the warrior), one per double tap; then
-- all buffed. Some out of reach: the line says so. Three or more needing it, with Arcane Powder: Arcane Brilliance.
do
  local group = { members = { { name = "Garrosh", class = "WARRIOR" }, { name = "Sylvi", class = "PRIEST" },
    { name = "Thrall", class = "SHAMAN" } } }
  local Z = mk("Zuljin", "MAGE", { known = ARMORS, talents = { 32, 16, 3 }, group = group,
    auras = { ["Mage Armor"] = 1500, ["Arcane Intellect"] = 1500 } })
  Z.targetName = "Thrall"
  local casts = #(Z.casts or {})
  local got = doubleTap(Z)
  check(got.spell == "Arcane Intellect" and got.on == "Thrall", "your target first: " .. tostring(got.on))
  check(#Z.casts == casts + 1, "one cast per double tap")
  got = doubleTap(Z)
  check(got.spell == "Arcane Intellect" and got.on == "Sylvi", "then Sylvi, never the warrior: " .. tostring(got.on))
  got = doubleTap(Z)
  check(not got.cast and printed(Z, "All buffed.", got.chat + 1), "then all buffed: " .. tostring(got.on))
  check(#Z.casts == casts + 2, "two casts in all")
  Z.targetName = nil

  run(10)
  group.members[2].auras, group.members[3].auras = {}, {}
  group.members[3].far = true
  got = doubleTap(Z)
  check(got.on == "Sylvi", "Thrall too far: Sylvi: " .. tostring(got.on))
  got = doubleTap(Z)
  check(not got.cast and printed(Z, "All in reach buffed.", got.chat + 1), "Thrall still too far: the line says so")
  group.members[3].far = nil

  run(10)
  Z.auras["Arcane Intellect"] = nil
  group.members[2].auras = {}
  local B = mk("Bril", "MAGE", { known = { ["Arcane Intellect"] = true, ["Arcane Brilliance"] = true }, group = group,
    bags = { [0] = { { id = 17020, count = 5 } } } })
  got = doubleTap(B)
  check(got.spell == "Arcane Brilliance", "three need it, powder carried: Arcane Brilliance: " .. tostring(got.spell))
  check(#B.blocked == 0, "nothing blocked: " .. table.concat(B.blocked, "; "))
end

-- ------------------------------------------------------------------ in a fight --
-- Nothing secure may change in a fight: a double tap casts nothing and says why in one line; nothing of ours or the
-- game's is touched. Once it's over, it buffs.
do
  local Z = mk("Zuljin", "MAGE", { known = ARMORS, talents = { 32, 16, 3 } })
  FakeGame.enterCombat(Z)
  local got = doubleTap(Z)
  check(not got.cast and not got.said, "in a fight: nothing cast, no line: " .. tostring(got.spell))
  check(printed(Z, "Buffs wait till the fight's over.", got.chat + 1), "one line on why")
  check(not got.open, "the tap's pie closed")
  check(#Z.blocked == 0, "nothing secure touched: " .. table.concat(Z.blocked, "; "))
  check(#FakeGame.tainted(Z) == 0, "nothing of the game's touched")
  -- the first tap before the fight, the second in it: the same
  FakeGame.leaveCombat(Z)
  FakeGame.moveCursor(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.1)
  FakeGame.keyUp(Z, "T")
  FakeGame.enterCombat(Z)
  tick(Z, 0.1)
  local casts, chat = #(Z.casts or {}), #Z.chat
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.1)
  FakeGame.keyUp(Z, "T")
  check(#(Z.casts or {}) == casts and printed(Z, "Buffs wait till the fight's over.", chat + 1),
    "the fight starting between the taps: nothing cast, and why")
  check(#Z.blocked == 0, "nothing secure touched: " .. table.concat(Z.blocked, "; "))
  tick(Z, 0.3)
  run(2)
  FakeGame.leaveCombat(Z)
  got = doubleTap(Z)
  check(got.spell == "Mage Armor", "the fight over: Mage Armor: " .. tostring(got.spell))
end

-- ------------------------------------------------------------------ a custom key --
-- Whatever key the player set holds the wheel, and its double tap buffs; T no longer does.
do
  local Z = mk("Zuljin", "MAGE", { known = ARMORS, talents = { 32, 16, 3 } })
  Z.ns.rpPie.setKey("Q")
  local got = doubleTap(Z, "T")
  check(not got.cast, "T isn't the wheel's now: nothing cast")
  got = doubleTap(Z, "Q")
  check(got.spell == "Mage Armor", "Q's double tap: Mage Armor: " .. tostring(got.spell))
  Z.ns.rpPie.setKey("CTRL-E")
  Z.ctrl = true
  got = doubleTap(Z, "E")
  Z.ctrl = false
  check(got.spell == "Arcane Intellect", "Ctrl-E's double tap: Arcane Intellect: " .. tostring(got.spell))
end

-- ------------------------------------------------------------- every class --
-- Each class's self-buff for its spec first, then its group buffs; a class with none goes straight to the group's.
-- Each double tap: { spell, or nil for all buffed }.
local function taps(c, n)
  local out = {}
  for i = 1, n do
    local got = doubleTap(c)
    out[i] = got.spell and (got.spell .. " on " .. tostring(got.on)) or (printed(c, "All buffed.", got.chat + 1) and "all")
      or "?"
  end
  return table.concat(out, ", ")
end
do
  local function seq(name, class, opts, n, want)
    local c = mk(name, class, opts)
    local got = taps(c, n)
    check(got == want, name .. " (" .. class .. "): " .. want .. " -- got " .. got)
    check(#c.blocked == 0, name .. ": nothing blocked: " .. table.concat(c.blocked, "; "))
  end
  seq("Ana", "PRIEST", { known = { ["Inner Fire"] = true, ["Power Word: Fortitude"] = true }, talents = { 0, 31, 20 } }, 3,
    "Inner Fire on Ana, Power Word: Fortitude on Ana, all")
  seq("Vol", "WARLOCK", { known = { ["Demon Armor"] = true, ["Demon Skin"] = true }, talents = { 30, 21, 0 } }, 2,
    "Demon Armor on Vol, all")
  seq("Vel", "WARLOCK", { known = { ["Demon Skin"] = true } }, 2, "Demon Skin on Vel, all")
  seq("Rok", "SHAMAN", { known = { ["Lightning Shield"] = true }, talents = { 0, 0, 31 } }, 2, "Lightning Shield on Rok, all")
  seq("Cy", "DRUID", { known = { ["Mark of the Wild"] = true }, talents = { 0, 31, 0 } }, 2, "Mark of the Wild on Cy, all")
  seq("Bal", "DRUID", { known = { ["Mark of the Wild"] = true, ["Omen of Clarity"] = true }, talents = { 31, 0, 0 } }, 3,
    "Omen of Clarity on Bal, Mark of the Wild on Bal, all")
  seq("Hawk", "HUNTER", { known = { ["Aspect of the Hawk"] = true }, talents = { 0, 31, 0 } }, 2,
    "Aspect of the Hawk on Hawk, all")
  seq("Grom", "WARRIOR", { known = { ["Battle Shout"] = true }, talents = { 31, 0, 0 } }, 1, "all")
  -- paladins: Holy, Devotion Aura; Protection, Righteous Fury; Retribution, Sanctity Aura once talented, else
  -- Retribution Aura; another aura of theirs up already counts
  local PALADIN = { ["Devotion Aura"] = true, ["Retribution Aura"] = true, ["Righteous Fury"] = true }
  seq("Lia", "PALADIN", { known = PALADIN, talents = { 31, 0, 0 } }, 2, "Devotion Aura on Lia, all")
  seq("Tank", "PALADIN", { known = PALADIN, talents = { 0, 31, 0 } }, 2, "Righteous Fury on Tank, all")
  seq("Ret", "PALADIN", { known = PALADIN, talents = { 0, 0, 31 } }, 2, "Retribution Aura on Ret, all")
  seq("San", "PALADIN", { known = { ["Sanctity Aura"] = true, ["Retribution Aura"] = true }, talents = { 0, 0, 31 } }, 2,
    "Sanctity Aura on San, all")
  seq("Dev", "PALADIN", { known = PALADIN, talents = { 0, 0, 31 }, auras = { ["Devotion Aura"] = 0 } }, 1, "all")
end

-- --------------------------------------------------------------- the Blessings --
-- One paladin's blessings replace each other on a person, so a double tap gives each one blessing: Kings when known,
-- else Wisdom to mana users and Might to the rest; any blessing on them counts. A blessing lasts 5 minutes: it goes
-- again only near its end, so the double taps end at all buffed.
do
  local group = { members = { { name = "Garrosh", class = "WARRIOR" }, { name = "Sylvi", class = "PRIEST" } } }
  local MW = { ["Blessing of Might"] = true, ["Blessing of Wisdom"] = true, ["Retribution Aura"] = true }
  local Sun = mk("Sun", "PALADIN", { known = MW, talents = { 0, 0, 31 }, group = group,
    auras = { ["Retribution Aura"] = 0 } })
  local got = taps(Sun, 4)
  check(got == "Blessing of Wisdom on Sun, Blessing of Wisdom on Sylvi, Blessing of Might on Garrosh, all",
    "Wisdom to mana users, Might to the rest, then all buffed: " .. got)
  -- (the pretend game's auras keep the seconds left they were given)
  Sun.auras["Blessing of Wisdom"], group.members[2].auras["Blessing of Wisdom"] = 120, 45
  got = taps(Sun, 1)
  check(got == "Blessing of Wisdom on Sylvi", "under a minute left: again: " .. got)

  for _, m in ipairs(group.members) do m.auras = {} end
  local MWK = { ["Blessing of Might"] = true, ["Blessing of Wisdom"] = true, ["Blessing of Kings"] = true }
  local King = mk("King", "PALADIN", { known = MWK, talents = { 0, 31, 0 }, group = group })
  got = taps(King, 4)
  check(got == "Blessing of Kings on King, Blessing of Kings on Garrosh, Blessing of Kings on Sylvi, all",
    "Kings known: Kings for everyone, then all buffed: " .. got)
end

-- ------------------------------------------------------------------- the line --
-- The buff's own line, as its slice or fly-out spell would say it: resting a while after it went (each spell its own;
-- Ctrl held says it anyway), and a line naming its target names the one buffed.
do
  local group = { members = { { name = "Garrosh", class = "WARRIOR" }, { name = "Sylvi", class = "PRIEST" },
    { name = "Thrall", class = "SHAMAN" }, { name = "Vol", class = "WARLOCK" } } }
  local Z = mk("Zuljin", "MAGE", { known = ARMORS, talents = { 32, 16, 3 }, group = group, rest = 300,
    auras = { ["Mage Armor"] = 1500, ["Arcane Intellect"] = 1500 } })
  local sit = Z.ns.RpLines.find(Z.ns.rp.list(), "intellect")
  sit.lines = { { kind = "say", text = "A sharp mind for you, %t." } }
  Z.targetName = "Garrosh"
  local got = doubleTap(Z)
  local said = got.said and Z.said[#Z.said].msg or ""
  check(got.on == "Sylvi" and said:find("Sylvi", 1, true) and not said:find("Garrosh", 1, true),
    "Intellect on Sylvi, your target a warrior: its line names Sylvi: " .. said)
  got = doubleTap(Z)
  check(got.on == "Thrall" and not got.said, "on Thrall a moment later: the line rests, the cast answering")
  Z.ctrl = true
  got = doubleTap(Z)
  Z.ctrl = false
  said = got.said and Z.said[#Z.said].msg or ""
  check(got.on == "Vol" and said:find("Vol", 1, true), "Ctrl held: it goes anyway, naming Vol: " .. said)
  Z.targetName = nil

  -- a fly-out spell's line: the paladin's Might, from Blessings
  for _, m in ipairs(group.members) do m.auras = {} end
  local Sun = mk("Sun", "PALADIN", { known = { ["Blessing of Might"] = true }, group = group })
  Sun.ns.RpLines.find(Sun.ns.rp.list(), "might").lines = { { kind = "say", text = "Strength to your arm, %t." } }
  got = doubleTap(Sun)
  said = got.said and Sun.said[#Sun.said].msg or ""
  check(got.spell == "Blessing of Might" and got.on == "Garrosh" and said:find("Garrosh", 1, true),
    "Might from the Blessings fly-out: its line names Garrosh: " .. said)
  check(#Sun.blocked == 0 and #Z.blocked == 0, "nothing blocked: " .. table.concat(Sun.blocked, "; ")
    .. table.concat(Z.blocked, "; "))
end

-- ------------------------------------------------------------------ the tooltips --
-- The Wheel key's tooltips (the RP icon's, a Wheel key spot's) say it in one short line.
do
  local Z = mk("Zuljin", "MAGE", { known = MAGE })
  local LINE = "Double-tap: your next buff."
  check(Z.ns.rpPie.TIP:find(LINE, 1, true), "a Wheel key spot's tip: " .. Z.ns.rpPie.TIP)
  FakeGame.runSlash(Z, "/rp", Z.chatBox)
  local icon = Z.env.FantasyForceRpIcon
  icon._scripts.OnEnter(icon)
  local tip = table.concat(Z.tooltip._lines or {}, " ")
  check(tip:find(LINE, 1, true), "the RP icon's: " .. tip)
  icon._scripts.OnLeave(icon)
end

-- ------------------------------------------- silent when OOR, buffed, or blocked --
-- Double-tap Buff up must never speak an RP line (SendChatMessage) when targets are out of range (including
-- IsSpellInRange returning 0 or nil + UnitInRange false, false), when everyone is already buffed (solo or party,
-- including Arcane Brilliance), when on GCD / casting, or when the game blocks the cast (UNIT_SPELLCAST_SENT never
-- fires).
do
  local group = { members = { { name = "Sylvi", class = "PRIEST", far = true } } }
  local Z = mk("Zuljin", "MAGE", { known = ARMORS, talents = { 32, 16, 3 }, group = group,
    auras = { ["Mage Armor"] = 1500, ["Arcane Intellect"] = 1500 } })

  Z.env.C_Spell.IsSpellInRange = function() return 0 end
  local got = doubleTap(Z)
  check(not got.cast and not got.said, "double tap, IsSpellInRange 0 (OOR): no cast, no RP line")
  check(printed(Z, "All in reach buffed.", got.chat + 1), "local All in reach buffed.")

  Z.env.C_Spell.IsSpellInRange = function() return nil end
  Z.env.UnitInRange = function() return false, false end
  got = doubleTap(Z)
  check(not got.cast and not got.said, "double tap, IsSpellInRange nil + UnitInRange (false, false): no cast, no RP line")

  -- solo and party with Arcane Brilliance: silent
  group.members[1].far = nil
  group.members[1].auras = { ["Arcane Brilliance"] = 3000 }
  Z.auras = { ["Mage Armor"] = 1500, ["Arcane Brilliance"] = 3000 }
  Z.env.C_Spell.IsSpellInRange = function(_, unit) local m = Z.unit(unit) return m and not m.far end
  got = doubleTap(Z)
  check(not got.cast and not got.said, "double tap, party has Arcane Brilliance: no cast, no RP line")
  check(printed(Z, "All buffed.", got.chat + 1), "local All buffed.")

  -- on GCD: silent
  group.members[1].auras = {}
  local busy = true
  Z.env.C_Spell.GetSpellCooldown = function()
    return { startTime = busy and now or 0, duration = busy and 1.5 or 0, isEnabled = true }
  end
  got = doubleTap(Z)
  check(not got.said, "double tap on GCD: no RP line spoken")
  busy = false

  -- cast blocked by game (UNIT_SPELLCAST_SENT never fires): silent
  Z.castBlocked = true
  got = doubleTap(Z)
  check(not got.said, "double tap with cast blocked: no RP line spoken")
  Z.castBlocked = false
  run(6)

  -- once clear, casts and speaks
  got = doubleTap(Z)
  check(got.spell == "Arcane Intellect" and got.on == "Sylvi" and got.said,
    "double tap once clear: casts on Sylvi and speaks")
end
