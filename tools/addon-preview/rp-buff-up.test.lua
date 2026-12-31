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
local LANDS = { ["Arcane Intellect"] = 1800, ["Power Word: Fortitude"] = 1800, ["Prayer of Fortitude"] = 3600,
  ["Divine Spirit"] = 1800, ["Prayer of Spirit"] = 3600, ["Shadow Protection"] = 600, ["Prayer of Shadow Protection"] = 1200,
  ["Mage Armor"] = 1800,
  ["Ice Armor"] = 1800, ["Frost Armor"] = 1800, ["Inner Fire"] = 600, ["Blessing of Might"] = 300,
  ["Blessing of Wisdom"] = 300, ["Blessing of Kings"] = 300, ["Devotion Aura"] = 0, ["Righteous Fury"] = 1800,
  ["Retribution Aura"] = 0, ["Sanctity Aura"] = 0, ["Demon Armor"] = 1800, ["Demon Skin"] = 1800,
  ["Lightning Shield"] = 600, ["Aspect of the Hawk"] = 0, ["Trueshot Aura"] = 0, ["Battle Shout"] = 120,
  ["Omen of Clarity"] = 600, ["Mark of the Wild"] = 1800, ["Gift of the Wild"] = 3600 }

-- A character, alone or in a group (opts.group: fakegame.lua's client.group); its buffs land as cast (LANDS).
-- opts.talents: points in each tree, in the game's order.
local function mk(name, class, opts)
  opts = opts or {}
  timers = {}
  local c
  local o = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpTalk = false, rpNested = "ring", rpRest = opts.rest or 0 },
    known = opts.known, noMana = opts.noMana, hardware = true, bindingsXml = BINDINGS_XML, bags = opts.bags, bank = opts.bank, talents = opts.talents,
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
  -- under 3 minutes left (default): again; over: not
  Z.auras["Mage Armor"] = 120
  got = doubleTap(Z)
  check(got.spell == "Mage Armor", "Mage Armor under 3 minutes: again: " .. tostring(got.spell))
  Z.auras["Mage Armor"] = 240
  got = doubleTap(Z)
  check(not got.cast, "over 3 minutes left: all buffed: " .. tostring(got.spell))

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
  seq("ShadowAna", "PRIEST", { known = { ["Inner Fire"] = true, ["Power Word: Fortitude"] = true,
    ["Divine Spirit"] = true, ["Shadow Protection"] = true }, talents = { 21, 30, 0 } }, 5,
    "Inner Fire on ShadowAna, Power Word: Fortitude on ShadowAna, Divine Spirit on ShadowAna, Shadow Protection on ShadowAna, all")
  seq("Vol", "WARLOCK", { known = { ["Demon Armor"] = true, ["Demon Skin"] = true }, talents = { 30, 21, 0 } }, 2,
    "Demon Armor on Vol, all")
  seq("Vel", "WARLOCK", { known = { ["Demon Skin"] = true } }, 2, "Demon Skin on Vel, all")
  seq("Rok", "SHAMAN", { known = { ["Lightning Shield"] = true }, talents = { 0, 0, 31 } }, 2, "Lightning Shield on Rok, all")
  seq("Cy", "DRUID", { known = { ["Mark of the Wild"] = true }, talents = { 0, 31, 0 } }, 2, "Mark of the Wild on Cy, all")
  -- Omen of Clarity is passive on WoW Forever: Druid skips straight to Mark of the Wild
  seq("Bal", "DRUID", { known = { ["Mark of the Wild"] = true, ["Omen of Clarity"] = true }, talents = { 31, 0, 0 } }, 2,
    "Mark of the Wild on Bal, all")
  seq("Hawk", "HUNTER", { known = { ["Aspect of the Hawk"] = true }, talents = { 0, 31, 0 } }, 2,
    "Aspect of the Hawk on Hawk, all")
  -- Marksmanship Hunter with Trueshot Aura: keeps BOTH Aspect of the Hawk and Trueshot Aura up
  seq("Marks", "HUNTER", { known = { ["Aspect of the Hawk"] = true, ["Trueshot Aura"] = true }, talents = { 0, 31, 0 } }, 3,
    "Aspect of the Hawk on Marks, Trueshot Aura on Marks, all")
  -- Warrior Battle Shout: silent at 0 rage (noMana), casts when rage is available
  seq("Grom", "WARRIOR", { known = { ["Battle Shout"] = true }, noMana = { ["Battle Shout"] = true }, talents = { 31, 0, 0 } }, 1, "all")
  seq("GromRage", "WARRIOR", { known = { ["Battle Shout"] = true }, talents = { 31, 0, 0 } }, 2, "Battle Shout on GromRage, all")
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

-- ------------------------------------------- buff-chain UX & 0ms instant open --
-- Director's Option 1 (18 Dec): 0ms instant pie open on normal first T press, 2.2s buff chain, 0.7s trailing guard:
-- 1. Normal first T press / single-tap opens immediately at 0ms on keyDown and stays open to click; pressing T again
--    within DOUBLE (0.35s) closes the pie and casts Buff #1, entering the 2.2s buff chain.
-- 2. Multi-spamming T in the 2.2s chain (both fast and 1-per-1.5s-GCD, including GCD spam) casts with 1 tap per buff
--    and ZERO pie opens.
-- 3. After "All buffed." / "All in reach buffed.", trailing quick T taps within DONE_GUARD (0.7s) are quietly absorbed
--    with ZERO pie opens and ZERO chat re-spam; after 0.7s, T returns to 0ms instant normal pie open.
-- 4. Mid-chain and mid-guard instant escape: holding T >= TAP (0.22s) or flicking > FLICK_PX (14px) cancels the
--    buff/guard state and opens the pie immediately for a normal flick.
do
  local function watchOpens(c)
    local W = c.ns.rpWheel
    local opens = 0
    local orig = W.open
    W.open = function(...)
      opens = opens + 1
      return orig(...)
    end
    local function count() return opens end
    local function reset() opens = 0 end
    local function restore() W.open = orig end
    return count, reset, restore
  end

  local function fastTap(c, key, hold)
    key = key or "T"
    local casts, said, chat = #(c.casts or {}), #(c.said or {}), #c.chat
    FakeGame.keyDown(c, key)
    local openDown = shown(c)
    tick(c, hold or 0.08)
    local openHold = shown(c)
    FakeGame.keyUp(c, key)
    local openUp = shown(c)
    local got = {
      cast = #(c.casts or {}) > casts and lastCast(c) or nil,
      said = #(c.said or {}) > said,
      chat = chat,
      openDown = openDown,
      openUp = openUp,
      everOpen = openDown or openHold or openUp,
    }
    got.spell = got.cast and got.cast.spell
    got.on = got.cast and castOn(c)
    return got
  end

  local function countChat(c, text, from)
    local n = 0
    for i = from or 1, #c.chat do
      if tostring(c.chat[i]):find(text, 1, true) then n = n + 1 end
    end
    return n
  end

  -- 1. Normal single-tap T opens immediately at 0ms and stays open to click; 2nd press <= 0.35s closes and buffs
  local group = { members = { { name = "Garrosh", class = "WARRIOR" }, { name = "Sylvi", class = "PRIEST" },
    { name = "Thrall", class = "SHAMAN" } } }
  local Z = mk("Zuljin", "MAGE", { known = ARMORS, talents = { 32, 16, 3 }, group = group,
    auras = { ["Arcane Intellect"] = 1500 } })
  local W, P = Z.ns.rpWheel, Z.ns.rpPie
  local opens, resetOpens, restoreOpens = watchOpens(Z)
  FakeGame.moveCursor(Z, CX, CY)

  check(P.OPEN_DELAY == nil and P.TAP_DELAY == nil and P.cancelTap == nil,
    "no OPEN_DELAY/TAP_DELAY/cancelTap deferral on normal first press")

  -- 0ms normal single tap
  FakeGame.keyDown(Z, "T")
  check(shown(Z) and W.held and opens() == 1, "normal first T keyDown opens pie immediately at 0ms")
  tick(Z, 0.08)
  FakeGame.keyUp(Z, "T")
  check(shown(Z) and not W.held and opens() == 1, "normal single-tap T stays open to click immediately at 0ms")

  -- 2nd press within DOUBLE (0.35s) closes pie and casts Buff #1, entering the 2.2s buff chain
  tick(Z, 0.14)
  resetOpens()
  local t2 = fastTap(Z, "T", 0.08)
  check(t2.spell == "Mage Armor" and t2.on == "Zuljin", "2nd press <= 0.35s casts Buff #1 (Mage Armor): " .. tostring(t2.spell))
  check(not t2.everOpen and opens() == 0, "2nd press closes pie immediately and opens nothing (opens=" .. opens() .. ")")

  -- 2. Multi-spam 2.2s buff chain: 0.4s -> T -> GCD tap -> 1.6s -> T -> 0.3s -> T (1 tap per buff, ZERO pie opens)
  tick(Z, 0.4)
  check(not shown(Z) and opens() == 0, "0.4s after Buff #1: pie stays closed")
  local t3 = fastTap(Z, "T", 0.08)
  check(t3.spell == "Arcane Intellect" and t3.on == "Sylvi",
    "0.4s chain tap casts Arcane Intellect on Sylvi with 1 tap: " .. tostring(t3.spell) .. " on " .. tostring(t3.on))
  check(not t3.everOpen and opens() == 0, "chain tap #1 had ZERO pie opens")

  -- mid-chain GCD spam tap: silent, zero pie opens, keeps chain alive
  local onGcd = true
  Z.env.C_Spell.GetSpellCooldown = function()
    return { startTime = onGcd and now or 0, duration = onGcd and 1.5 or 0, isEnabled = true }
  end
  tick(Z, 0.3)
  local tgcd = fastTap(Z, "T", 0.07)
  check(not tgcd.said and not tgcd.everOpen and opens() == 0, "GCD spam tap mid-chain: silent and zero pie opens")
  onGcd = false

  tick(Z, 1.6) -- spans WoW's 1.5s GCD inside P.CHAIN (2.2s)
  check(not shown(Z) and opens() == 0, "1.6s after GCD tap: pie stays closed")
  local t4 = fastTap(Z, "T", 0.08)
  check(t4.spell == "Arcane Intellect" and t4.on == "Thrall",
    "1.6s chain tap casts Arcane Intellect on Thrall with 1 tap: " .. tostring(t4.spell) .. " on " .. tostring(t4.on))
  check(not t4.everOpen and opens() == 0, "chain tap #2 had ZERO pie opens")

  tick(Z, 0.3)
  local chatBeforeAll = #Z.chat
  local t5 = fastTap(Z, "T", 0.08)
  check(not t5.cast and not t5.said and printed(Z, "All buffed.", chatBeforeAll + 1),
    "0.3s chain tap finishes with All buffed.")
  check(not t5.everOpen and opens() == 0, "entire multi-spam buff chain had ZERO pie opens (opens=" .. opens() .. ")")

  -- 3a. Trailing 0.7s guard after "All buffed.": 0.25s later quietly absorbed; 0.8s later restores 0ms instant pie
  tick(Z, 0.25)
  local chatAfterAll = #Z.chat
  local tTrail = fastTap(Z, "T", 0.08)
  tick(Z, 0.2)
  check(not tTrail.cast and not tTrail.everOpen and not shown(Z) and opens() == 0,
    "trailing tap 0.25s after All buffed.: absorbed with ZERO pie opens (opens=" .. opens() .. ")")
  check(countChat(Z, "All buffed.", chatAfterAll + 1) == 0,
    "trailing tap does NOT re-spam All buffed. in chat")

  -- wait 0.8s (> DONE_GUARD = 0.7s) and tap T: 0ms instant normal pie open again!
  tick(Z, 0.8)
  resetOpens()
  FakeGame.keyDown(Z, "T")
  check(shown(Z) and W.held and opens() == 1, "after 0.7s guard expires: T opens pie immediately at 0ms again")
  tick(Z, 0.08)
  FakeGame.keyUp(Z, "T")
  check(shown(Z) and not W.held and opens() == 1, "and single-tap leaves it open to click immediately")
  W.close(true)
  tick(Z, 0.3)

  -- 3b. Trailing 0.7s guard also applies after "All in reach buffed."
  run(6)
  group.members[3].auras = {}
  group.members[3].far = true
  FakeGame.moveCursor(Z, CX, CY)
  fastTap(Z, "T", 0.08)
  tick(Z, 0.12)
  resetOpens()
  local chatBeforeReach = #Z.chat
  local tReach = fastTap(Z, "T", 0.08)
  check(not tReach.cast and printed(Z, "All in reach buffed.", chatBeforeReach + 1), "triggers All in reach buffed.")
  tick(Z, 0.25)
  local chatAfterReach = #Z.chat
  local tReachTrail = fastTap(Z, "T", 0.08)
  check(not tReachTrail.cast and not tReachTrail.everOpen and opens() == 0,
    "trailing tap 0.25s after All in reach buffed.: absorbed with ZERO pie opens")
  check(countChat(Z, "All in reach buffed.", chatAfterReach + 1) == 0,
    "trailing tap does NOT re-spam All in reach buffed. in chat")
  group.members[3].far = nil
  group.members[3].auras = { ["Arcane Intellect"] = 1500 }
  tick(Z, 0.8)

  -- 4a. Mid-chain escape via flick (> 14px): immediately opens pie and casts Water
  run(6)
  Z.auras["Mage Armor"] = nil
  FakeGame.moveCursor(Z, CX, CY)
  fastTap(Z, "T", 0.08)
  tick(Z, 0.12)
  local tEnter = fastTap(Z, "T", 0.08)
  check(tEnter.spell == "Mage Armor", "entered 2.2s buff chain")
  tick(Z, 0.5) -- well inside P.CHAIN (2.2s)
  resetOpens()
  FakeGame.moveCursor(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  check(not shown(Z) and opens() == 0, "mid-chain keyDown: pie stays closed initially")
  local water
  for _, b in ipairs(W.slices or {}) do if b.sit and b.sit.key == "water" then water = b end end
  check(water, "Water slice known")
  FakeGame.moveCursor(Z, CX + water.spot.x, CY + water.spot.y)
  tick(Z, 1 / 60)
  check(shown(Z) and W.held and opens() == 1, "mid-chain flick > 14px: immediately opens pie on movement frame")
  local casts = #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts + 1 and lastCast(Z).spell == "Conjure Water",
    "mid-chain flick escape casts Conjure Water: " .. tostring(lastCast(Z) and lastCast(Z).spell))
  tick(Z, 0.3)

  -- 4a-sub. Sub-frame mid-chain flick escape (keyDown -> move > 14px -> keyUp with ZERO ticks)
  run(6)
  Z.auras["Mage Armor"] = nil
  FakeGame.moveCursor(Z, CX, CY)
  fastTap(Z, "T", 0.08)
  tick(Z, 0.12)
  check(fastTap(Z, "T", 0.08).spell == "Mage Armor", "re-entered chain for sub-frame escape")
  tick(Z, 0.5)
  FakeGame.moveCursor(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.moveCursor(Z, CX + water.spot.x, CY + water.spot.y)
  casts = #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts + 1 and lastCast(Z).spell == "Conjure Water",
    "sub-frame mid-chain flick escape casts Conjure Water")
  tick(Z, 0.3)

  -- 4b. Mid-chain escape via hold (>= TAP 0.22s): opens pie and casts Water
  run(6)
  Z.auras["Mage Armor"] = nil
  FakeGame.moveCursor(Z, CX, CY)
  fastTap(Z, "T", 0.08)
  tick(Z, 0.12)
  check(fastTap(Z, "T", 0.08).spell == "Mage Armor", "re-entered buff chain for hold escape")
  tick(Z, 0.5) -- inside P.CHAIN
  resetOpens()
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.16)
  check(not shown(Z) and opens() == 0, "mid-chain hold at 0.16s (< 0.22s): still in buff state")
  tick(Z, 0.08) -- 0.24s >= P.TAP (0.22s)
  check(shown(Z) and W.held and opens() == 1, "mid-chain hold >= 0.22s: escapes to pie")
  FakeGame.moveCursor(Z, CX + water.spot.x, CY + water.spot.y)
  tick(Z, 1 / 60)
  casts = #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts + 1 and lastCast(Z).spell == "Conjure Water",
    "mid-chain hold escape casts Conjure Water: " .. tostring(lastCast(Z) and lastCast(Z).spell))
  tick(Z, 0.3)

  -- 4c. Escape during DONE_GUARD via flick > 14px
  run(3)
  FakeGame.moveCursor(Z, CX, CY)
  fastTap(Z, "T", 0.08)
  tick(Z, 0.12)
  local tAll = fastTap(Z, "T", 0.08) -- triggers "All buffed." and DONE_GUARD
  check(not tAll.cast and printed(Z, "All buffed.", tAll.chat + 1), "triggered All buffed. for done-guard flick test")
  tick(Z, 0.25) -- inside DONE_GUARD (0.7s)
  resetOpens()
  FakeGame.keyDown(Z, "T")
  check(not shown(Z), "during DONE_GUARD: keyDown stays closed")
  FakeGame.moveCursor(Z, CX + water.spot.x, CY + water.spot.y)
  tick(Z, 1 / 60)
  check(shown(Z) and W.held and opens() == 1, "during DONE_GUARD: flick > 14px immediately breaks out to pie")
  casts = #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts + 1 and lastCast(Z).spell == "Conjure Water",
    "DONE_GUARD flick escape casts Conjure Water")
  tick(Z, 0.3)

  -- 4d. Escape during DONE_GUARD via hold >= 0.22s
  run(3)
  FakeGame.moveCursor(Z, CX, CY)
  fastTap(Z, "T", 0.08)
  tick(Z, 0.12)
  local tAll2 = fastTap(Z, "T", 0.08)
  check(not tAll2.cast and printed(Z, "All buffed.", tAll2.chat + 1), "triggered All buffed. for done-guard hold test")
  tick(Z, 0.25) -- inside DONE_GUARD (0.7s)
  resetOpens()
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.16)
  check(not shown(Z) and opens() == 0, "during DONE_GUARD hold at 0.16s (< 0.22s): still guarded")
  tick(Z, 0.08) -- 0.24s >= P.TAP (0.22s)
  check(shown(Z) and W.held and opens() == 1, "during DONE_GUARD hold >= 0.22s: escapes to pie")
  FakeGame.moveCursor(Z, CX + water.spot.x, CY + water.spot.y)
  tick(Z, 1 / 60)
  casts = #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts + 1 and lastCast(Z).spell == "Conjure Water",
    "DONE_GUARD hold escape casts Conjure Water")
  tick(Z, 0.3)

  -- 5. Combat start clears active buff-chain / done-guard so combat opens at 0ms with zero blocked/taint
  run(6)
  Z.auras["Mage Armor"] = nil
  FakeGame.moveCursor(Z, CX, CY)
  fastTap(Z, "T", 0.08)
  tick(Z, 0.12)
  check(fastTap(Z, "T", 0.08).spell == "Mage Armor", "entered chain before combat")
  FakeGame.enterCombat(Z)
  resetOpens()
  FakeGame.keyDown(Z, "T")
  check(shown(Z) and W.held and opens() == 1, "in combat: keyDown opens pie immediately on frame 0 even after chain")
  FakeGame.moveCursor(Z, CX + water.spot.x, CY + water.spot.y)
  tick(Z, 1 / 60)
  local saidBefore = #(Z.said or {})
  FakeGame.keyUp(Z, "T")
  check(#(Z.said or {}) == saidBefore and not shown(Z), "in combat hold-and-flick to Water is quiet, and the pie closes")
  FakeGame.leaveCombat(Z)
  tick(Z, 0.3)

  restoreOpens()
  check(#Z.blocked == 0, "buff-chain UX: nothing blocked: " .. table.concat(Z.blocked, "; "))
  check(#FakeGame.tainted(Z) == 0, "buff-chain UX: nothing tainted: " .. table.concat(FakeGame.tainted(Z), "; "))
end

-- --------------- Forever 12.0 behind-player group buffs, secret GCD & LoS skip --
do
  local secretSet = {}
  local function makeSecret(label)
    local boom = function() error("secret value touched: " .. tostring(label), 2) end
    local s = setmetatable({}, {
      __eq = boom, __lt = boom, __le = boom,
      __add = boom, __sub = boom, __mul = boom, __div = boom,
      __concat = boom, __tostring = boom, __len = boom,
      __index = boom, __newindex = boom,
    })
    secretSet[s] = true
    return s
  end

  local function quickDoubleTap(c)
    FakeGame.moveCursor(c, CX, CY)
    FakeGame.keyDown(c, "T")
    tick(c, 0.08)
    FakeGame.keyUp(c, "T")
    tick(c, 0.12)
    FakeGame.keyDown(c, "T")
    tick(c, 0.08)
    local casts, said, chat = #(c.casts or {}), #(c.said or {}), #c.chat
    FakeGame.keyUp(c, "T")
    local got = {
      cast = #(c.casts or {}) > casts and lastCast(c) or nil,
      said = #(c.said or {}) > said,
      chat = chat,
    }
    got.spell = got.cast and got.cast.spell
    got.on = got.cast and castOn(c)
    return got
  end

  local function chainTap(c)
    FakeGame.moveCursor(c, CX, CY)
    FakeGame.keyDown(c, "T")
    tick(c, 0.08)
    local casts, said, chat = #(c.casts or {}), #(c.said or {}), #c.chat
    FakeGame.keyUp(c, "T")
    local got = {
      cast = #(c.casts or {}) > casts and lastCast(c) or nil,
      said = #(c.said or {}) > said,
      chat = chat,
    }
    got.spell = got.cast and got.cast.spell
    got.on = got.cast and castOn(c)
    return got
  end

  -- 1. WoW Forever 12.0: untargeted party1 behind player in range (IsSpellInRange nil/secret,
  --    UnitInRange (secret, true), CheckInteractDistance false) -> double-tap buffs @party1!
  local secBool = makeSecret("inRange")
  local secSpell = makeSecret("spellRange")
  local group = { members = {
    { name = "Sylvi", class = "PRIEST" },
    { name = "Thrall", class = "SHAMAN" },
    { name = "Vol", class = "WARLOCK" },
  } }
  local Z = mk("Zuljin", "MAGE", { known = ARMORS, talents = { 32, 16, 3 }, group = group,
    auras = { ["Mage Armor"] = 1500, ["Arcane Intellect"] = 1500 } })
  Z.env.issecretvalue = function(v) return v ~= nil and secretSet[v] == true end
  Z.env.C_Spell.IsSpellInRange = function() return nil end
  Z.env.UnitInRange = function() return secBool, true end
  Z.env.CheckInteractDistance = function() return false end

  local got = doubleTap(Z)
  check(got.spell == "Arcane Intellect" and got.cast and got.cast.unit == "party1" and got.on == "Sylvi",
    "Forever 12.0 double-tap buffs untargeted party1 behind player: " .. tostring(got.on))

  -- Raid member (raid2) behind player with secret IsSpellInRange + (secret, true) UnitInRange + false CID(4)
  local raid = { raid = true, members = {
    { name = "Garrosh", class = "WARRIOR", sub = 1 },
    { name = "Uther", class = "PALADIN", sub = 1 },
  } }
  local ZR = mk("Zuljin", "MAGE", { known = ARMORS, talents = { 32, 16, 3 }, group = raid,
    auras = { ["Mage Armor"] = 1500, ["Arcane Intellect"] = 1500 } })
  ZR.env.issecretvalue = function(v) return v ~= nil and secretSet[v] == true end
  ZR.env.C_Spell.IsSpellInRange = function() return secSpell end
  ZR.env.UnitInRange = function() return secBool, true end
  ZR.env.CheckInteractDistance = function() return false end
  got = doubleTap(ZR)
  check(got.spell == "Arcane Intellect" and got.cast and got.cast.unit == "raid2" and got.on == "Uther",
    "Forever 12.0 raid double-tap buffs untargeted raid2 behind player: " .. tostring(got.on))

  -- Explicit non-secret false still returns "All in reach buffed."
  raid.members[2].auras = {}
  ZR.env.C_Spell.IsSpellInRange = function() return false end
  got = doubleTap(ZR)
  check(not got.cast and printed(ZR, "All in reach buffed.", got.chat + 1),
    "explicit non-secret IsSpellInRange false still prints All in reach buffed.")
  ZR.env.C_Spell.IsSpellInRange = function() return nil end
  ZR.env.UnitInRange = function() return false, true end
  got = doubleTap(ZR)
  check(not got.cast and printed(ZR, "All in reach buffed.", got.chat + 1),
    "explicit non-secret UnitInRange (false,true) still prints All in reach buffed.")

  -- 2. Rapid double-tap / chain during 1.5s GCD when GetSpellCooldown returns secret values:
  --    failed tap during GCD must NOT stamp triedAt, so next tap after GCD immediately buffs Party2 (never "All in reach buffed.")
  local secStart, secDur = makeSecret("cdStart"), makeSecret("cdDur")
  group.members[1].auras, group.members[2].auras, group.members[3].auras = {}, {}, {}
  Z.env.C_Spell.GetSpellCooldown = function() return { startTime = secStart, duration = secDur, isEnabled = true } end
  run(6)
  local t1 = quickDoubleTap(Z)
  check(t1.spell == "Arcane Intellect" and t1.on == "Sylvi", "tap 1 buffs Party1 (Sylvi): " .. tostring(t1.on))
  -- 0.4s later (during 1.5s GCD): server rejects cast (castBlocked=true), GetSpellCooldown is secret
  tick(Z, 0.4)
  Z.castBlocked = true
  local tGcd = chainTap(Z)
  Z.castBlocked = false
  check(not tGcd.cast and not tGcd.said, "tap during secret-GCD fails silently")
  check(Z.ns.rpBuffs.triedAt["Arcane Intellect|Thrall"] == nil,
    "failed tap during secret-GCD must NOT lock out Party2 (Thrall)")
  -- 1.3s later (total ~1.7s > 1.55s GCD): immediately buffs Party2 (Thrall), NOT "All in reach buffed."!
  tick(Z, 1.3)
  local t2 = chainTap(Z)
  check(t2.spell == "Arcane Intellect" and t2.on == "Thrall" and not printed(Z, "All in reach buffed.", t2.chat + 1),
    "tap after GCD immediately buffs Party2 (Thrall): " .. tostring(t2.on))

  -- 3. Genuine OOR/LoS rejection (sent==false, off GCD, has mana): stamps SKIP=5s so very next tap buffs Party3 (Vol)!
  run(6)
  group.members[2].auras, group.members[3].auras = {}, {}
  Z.castBlocked = true
  local tLos = quickDoubleTap(Z)
  Z.castBlocked = false
  check(not tLos.cast and not tLos.said, "genuine LoS/OOR rejection stays silent")
  check(Z.ns.rpBuffs.triedAt["Arcane Intellect|Thrall"] ~= nil, "genuine LoS/OOR rejection stamps SKIP for Party2 (Thrall)")
  tick(Z, 0.3)
  local t3 = chainTap(Z)
  check(t3.spell == "Arcane Intellect" and t3.on == "Vol",
    "very next tap skips LoS-blocked Party2 and buffs Party3 (Vol): " .. tostring(t3.on))

  -- 4. Confirmed cast (sent==true) advances straight to Party2 (2s in-flight debounce) and expires after 2s!
  run(6)
  group.members[1].auras, group.members[2].auras, group.members[3].auras = {}, {}, {}
  Z.miss = true -- simulate aura packet not arrived yet
  local tf1 = quickDoubleTap(Z)
  check(tf1.on == "Sylvi", "confirmed cast goes on Sylvi")
  tick(Z, 0.3)
  local tf2 = chainTap(Z)
  check(tf2.on == "Thrall", "immediate next tap advances straight to Party2 (Thrall) within 2s IN_FLIGHT: " .. tostring(tf2.on))
  run(2.1) -- > 2s IN_FLIGHT, < 5s SKIP
  local pAgain = Z.ns.rpBuffs.up()
  check(pAgain and pAgain.who == "Sylvi", "after 2s IN_FLIGHT expires, Party1 (Sylvi) is eligible again: " .. tostring(pAgain and pAgain.who))
  Z.miss = false

  -- 5. Secret UnitName on party2 still picked and casts @party2 via double-tap B.up
  run(6)
  group.members[1].auras = { ["Arcane Intellect"] = 1500 }
  group.members[2].auras = {}
  group.members[3].auras = { ["Arcane Intellect"] = 1500 }
  local secName = makeSecret("party2Name")
  local origName = Z.env.UnitName
  Z.env.UnitName = function(unit)
    if unit == "party2" then return secName end
    return origName(unit)
  end
  got = doubleTap(Z)
  Z.env.UnitName = origName
  check(got.cast and got.cast.unit == "party2" and got.cast.spell == "Arcane Intellect",
    "secret UnitName on party2 still casts @party2 on double-tap")

  check(#Z.blocked == 0 and #ZR.blocked == 0, "Forever 12.0 buff-up: zero blocked actions")
  check(#FakeGame.tainted(Z) == 0 and #FakeGame.tainted(ZR) == 0, "Forever 12.0 buff-up: zero Blizzard frame taint")
end

-- ------------------------------------------- conjured stones/gems second step --
-- After the self-buff and before group buffs, double-tap Smart Buff Up conjures missing highest-known Mana Gem (Mage)
-- or Healthstone then Soulstone (Warlock, when carrying a Soul Shard), checking bags+bank for Unique items.
do
  -- 1. Mage: Mage Armor -> Conjure Mana Ruby -> Arcane Intellect -> with 8008 in bags, "All buffed." (no Citrine/Agate)
  local MAGE_GEMS = {
    ["Mage Armor"] = true, ["Ice Armor"] = true, ["Arcane Intellect"] = true,
    ["Conjure Mana Ruby"] = true, ["Conjure Mana Citrine"] = true, ["Conjure Mana Agate"] = true,
  }
  local bags = { [0] = {} }
  local Z = mk("Zuljin", "MAGE", { known = MAGE_GEMS, talents = { 32, 16, 3 }, bags = bags })
  local gemSit = Z.ns.RpLines.find(Z.ns.rp.list(), "managem")
  check(gemSit ~= nil, "Mage has managem situation")
  gemSit.lines = { { kind = "say", text = "Fresh Mana Gem ready." } }

  local got = doubleTap(Z)
  check(got.spell == "Mage Armor", "Mage conjure seq 1: Mage Armor: " .. tostring(got.spell))

  -- Verify pick shape directly before casting
  local pick = Z.ns.rpBuffs.up()
  check(pick and pick.conjure == true and pick.spell == "Conjure Mana Ruby"
    and pick.line == "/cast Conjure Mana Ruby" and pick.unit == "player",
    "Mage conjure pick shape: " .. tostring(pick and pick.line))

  -- Confirmed cast conjures Mana Ruby and fires managem RP line
  got = doubleTap(Z)
  check(got.spell == "Conjure Mana Ruby" and got.cast and got.cast.unit == nil,
    "Mage conjure seq 2: Conjure Mana Ruby, before Intellect (self-cast no target): " .. tostring(got.spell))
  check(got.said and Z.said[#Z.said].msg:find("Fresh Mana Gem ready.", 1, true),
    "Mage conjure fires managem RP line: " .. tostring(Z.said[#Z.said] and Z.said[#Z.said].msg))

  -- Mid-cast IN_FLIGHT debounce: rapid tap right after confirmed cast does not re-trigger before gem lands
  Z.ns.rpBuffs.recordOutcome(pick, true, false)
  local midCast = Z.ns.rpBuffs.up()
  check(midCast and midCast.spell == "Arcane Intellect",
    "mid-cast IN_FLIGHT prevents re-spam before gem lands: on to Intellect: " .. tostring(midCast and midCast.spell))
  run(2.1) -- IN_FLIGHT expires

  -- Failing cast (OOM) stays silent
  Z.noMana = { ["Conjure Mana Ruby"] = true }
  got = doubleTap(Z)
  check(not got.cast and not got.said, "Mage conjure OOM: no cast, no RP line")
  Z.noMana = nil

  -- Failing cast (on GCD) stays silent
  local busy = true
  Z.env.C_Spell.GetSpellCooldown = function()
    return { startTime = busy and now or 0, duration = busy and 1.5 or 0, isEnabled = true }
  end
  got = doubleTap(Z)
  check(not got.said, "Mage conjure on GCD: no RP line")
  busy = false

  -- Once Mana Ruby (8008) is in bags, Intellect goes; then "All buffed.", and does NOT conjure Citrine/Agate
  bags[0][1] = { id = 8008, count = 1 }
  got = doubleTap(Z)
  check(got.spell == "Arcane Intellect", "Mage conjure seq 3: Arcane Intellect: " .. tostring(got.spell))
  got = doubleTap(Z)
  check(not got.cast and not got.said and printed(Z, "All buffed.", got.chat + 1),
    "Mage carrying Mana Ruby (8008): All buffed., does not conjure lower ranks: " .. tostring(got.spell))
  check(#Z.blocked == 0, "Mage conjure: zero blocked")
  check(#FakeGame.tainted(Z) == 0, "Mage conjure: zero taint")

  -- 2. Mage lower level: knows only Jade + Agate -> conjures Jade (5513), stops once carrying 5513
  local lowBags = { [0] = {} }
  local Low = mk("Jaina", "MAGE", {
    known = { ["Conjure Mana Jade"] = true, ["Conjure Mana Agate"] = true },
    bags = lowBags,
  })
  got = doubleTap(Low)
  check(got.spell == "Conjure Mana Jade", "lower-level Mage conjures Jade: " .. tostring(got.spell))
  lowBags[0][1] = { id = 5513, count = 1 }
  got = doubleTap(Low)
  check(not got.cast and printed(Low, "All buffed.", got.chat + 1),
    "lower-level Mage carrying Jade (5513): All buffed.: " .. tostring(got.spell))

  -- 3. Mage banked Unique gem: carrying 8008 in bank -> goes straight to "All buffed."
  local Banked = mk("Bankmage", "MAGE", {
    known = { ["Conjure Mana Ruby"] = true, ["Conjure Mana Citrine"] = true },
    bags = { [0] = {} },
    bank = { { id = 8008, count = 1 } },
  })
  got = doubleTap(Banked)
  check(not got.cast and not got.said and printed(Banked, "All buffed.", got.chat + 1),
    "Mage with Mana Ruby in bank: skips conjure, prints All buffed.: " .. tostring(got.spell))

  -- 4. Warlock: Demon Armor -> Healthstone (Major) -> with Improved Healthstone (19013) -> Soulstone (Major) -> All buffed.
  local LOCK_SPELLS = {
    ["Demon Armor"] = true,
    ["Create Healthstone (Major)"] = true, ["Create Healthstone (Greater)"] = true,
    ["Create Soulstone (Major)"] = true, ["Create Soulstone (Greater)"] = true,
  }
  local wBags = { [0] = { { id = 6265, count = 3 } } }
  local W = mk("Guldan", "WARLOCK", { known = LOCK_SPELLS, talents = { 30, 21, 0 }, bags = wBags })
  local hsSit = W.ns.RpLines.find(W.ns.rp.list(), "healthstone")
  local ssSit = W.ns.RpLines.find(W.ns.rp.list(), "soulstone")
  check(hsSit ~= nil and ssSit ~= nil, "Warlock has healthstone and soulstone situations")
  hsSit.lines = { { kind = "say", text = "Fresh Healthstone." } }
  ssSit.lines = { { kind = "say", text = "Fresh Soulstone." } }

  got = doubleTap(W)
  check(got.spell == "Demon Armor", "Warlock seq 1: Demon Armor: " .. tostring(got.spell))
  got = doubleTap(W)
  check(got.spell == "Create Healthstone (Major)", "Warlock seq 2: Create Healthstone (Major): " .. tostring(got.spell))
  check(got.said and W.said[#W.said].msg:find("Fresh Healthstone.", 1, true), "Warlock Healthstone fires RP line")

  -- Carrying 2/2 Improved Major Healthstone (19013) counts as having Major Healthstone -> moves to Soulstone
  wBags[0][2] = { id = 19013, count = 1 }
  got = doubleTap(W)
  check(got.spell == "Create Soulstone (Major)", "Warlock seq 3: Create Soulstone (Major): " .. tostring(got.spell))
  check(got.said and W.said[#W.said].msg:find("Fresh Soulstone.", 1, true), "Warlock Soulstone fires RP line")

  -- Carrying Major Soulstone (16896) -> All buffed.
  -- Carrying Major Soulstone (16896) without Soulstone Resurrection -> applies Soulstone on self, then All buffed.
  wBags[0][3] = { id = 16896, count = 1 }
  got = doubleTap(W)
  check(got.spell == "item:16896" and got.on == "Guldan",
    "Warlock seq 4: applies Major Soulstone on self: " .. tostring(got.spell) .. " on " .. tostring(got.on))
  W.auras["Soulstone Resurrection"] = 1800
  got = doubleTap(W)
  check(not got.cast and not got.said and printed(W, "All buffed.", got.chat + 1),
    "Warlock carrying both stones: All buffed.: " .. tostring(got.spell))
  check(#W.blocked == 0, "Warlock conjure: zero blocked")
  check(#FakeGame.tainted(W) == 0, "Warlock conjure: zero taint")

  -- 5. Warlock without Soul Shard: skips Healthstone & Soulstone cleanly -> All buffed.
  local NoShard = mk("Drylock", "WARLOCK", {
    known = LOCK_SPELLS,
    talents = { 30, 21, 0 },
    auras = { ["Demon Armor"] = 1500 },
    bags = { [0] = {} },
    bank = { { id = 6265, count = 5 } }, -- Soul Shards in bank do NOT count as carried reagents!
  })
  got = doubleTap(NoShard)
  check(not got.cast and not got.said and printed(NoShard, "All buffed.", got.chat + 1),
    "Warlock without Soul Shard in bags: skips stones, prints All buffed.: " .. tostring(got.spell))

  -- 6. Out-of-reach party member: Mage still conjures missing Mana Gem first, then reports "All in reach buffed."
  local oorGroup = { members = { { name = "Sylvi", class = "PRIEST", far = true } } }
  local oorBags = { [0] = {} }
  local Oor = mk("Kael", "MAGE", {
    known = MAGE_GEMS,
    talents = { 32, 16, 3 },
    group = oorGroup,
    auras = { ["Mage Armor"] = 1500, ["Arcane Intellect"] = 1500 },
    bags = oorBags,
  })
  got = doubleTap(Oor)
  check(got.spell == "Conjure Mana Ruby", "OOR party member: Mage still conjures missing Mana Gem first: " .. tostring(got.spell))
  oorBags[0][1] = { id = 8008, count = 1 }
  got = doubleTap(Oor)
  check(not got.cast and printed(Oor, "All in reach buffed.", got.chat + 1),
    "after conjuring Mana Gem with OOR party member: All in reach buffed.")
  check(#Oor.blocked == 0 and #FakeGame.tainted(Oor) == 0, "OOR conjure: zero blocked, zero taint")
end

-- ----------------------------- passive spells, Trueshot Aura, Battle Shout, Druid Gift --
do
  -- 1. Druid with Omen of Clarity talented in a party with Wild Thornroot skips straight to Gift of the Wild
  local party = { members = { { name = "Ana", class = "PRIEST" }, { name = "Gar", class = "WARRIOR" } } }
  local Dru = mk("Malfurion", "DRUID", {
    known = { ["Omen of Clarity"] = true, ["Mark of the Wild"] = true, ["Gift of the Wild"] = true },
    talents = { 31, 0, 0 },
    group = party,
    bags = { [0] = { { id = 17026, count = 5 } } },
  })
  local got = doubleTap(Dru)
  check(got.spell == "Gift of the Wild", "Druid with Omen of Clarity casts Gift of the Wild: " .. tostring(got.spell))

  -- 2. General passive guard: any spell where C_Spell.IsSpellPassive or IsPassiveSpell returns true is skipped
  local Mag = mk("PassMage", "MAGE", { known = ARMORS, talents = { 32, 16, 3 } })
  local B = Mag.ns.rpBuffs
  Mag.env.C_Spell.IsSpellPassive = function(sp) return sp == "Mage Armor" end
  check(B.isPassive("Mage Armor") == true and B.isPassive("Ice Armor") == false, "C_Spell.IsSpellPassive detects passive by name")
  local sp1 = B.selfPick()
  check(sp1 and sp1.spell == "Ice Armor", "B.selfPick skips passive Mage Armor -> Ice Armor: " .. tostring(sp1 and sp1.spell))
  Mag.env.C_Spell.IsSpellPassive = nil
  Mag.env.IsPassiveSpell = function(sp) return sp == "Arcane Intellect" end
  check(B.isPassive("Arcane Intellect") == true, "IsPassiveSpell detects passive")
  check(B.spec({ spell = "Arcane Intellect" }) == nil, "B.spec skips passive Arcane Intellect")
  -- Secret value returned by IsSpellPassive must not error or falsely mark passive
  local SEC = {}
  Mag.env.issecretvalue = function(v) return v == SEC end
  Mag.env.IsPassiveSpell = function() return SEC end
  check(B.isPassive("Arcane Intellect") == false, "secret IsPassiveSpell return is safe and not passive")

  -- 3. Warrior Battle Shout: respects 30s refresh cap and never nags at 0 rage
  local War = mk("Brox", "WARRIOR", { known = { ["Battle Shout"] = true }, talents = { 31, 0, 0 }, auras = { ["Battle Shout"] = 110 } })
  local wPick = War.ns.rpBuffs.up()
  check(not wPick.line, "Battle Shout with 110s left (> 30s cap) does not nag")
  War.auras["Battle Shout"] = 20
  wPick = War.ns.rpBuffs.up()
  check(wPick and wPick.spell == "Battle Shout" and wPick.line == "/cast [@player] Battle Shout",
    "Battle Shout with 20s left and rage refreshes: " .. tostring(wPick and wPick.spell))
  War.noMana["Battle Shout"] = true
  wPick = War.ns.rpBuffs.up()
  check(not wPick.line, "Battle Shout with 20s left and 0 rage stays quiet")
  check(#Dru.blocked == 0 and #Mag.blocked == 0 and #War.blocked == 0, "zero blocked")
  check(#FakeGame.tainted(Dru) == 0 and #FakeGame.tainted(Mag) == 0 and #FakeGame.tainted(War) == 0, "zero taint")
end
