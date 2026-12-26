-- A rogue's Lockpicking in Professions (the Director, 23 Dec: off the rogue's own pie, into Professions), on pretend
-- characters (run by kos.test.ts): no slice of its own, in the Professions ring only for a rogue who knows Pick Lock,
-- casting and speaking the rogue's own lines (voice, race and spec) from the ring and /rp lockpick; an edited set from
-- before the move, and a pick that had it off the wheel, come along.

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

local function mk(name, class, known, db, charDB)
  charDB = charDB or {}
  charDB.rpVoice = { voice = "jovial" }
  local c = FakeGame.newClient({ name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = db or {}, charDB = charDB, known = known, hardware = true,
    bindingsXml = BINDINGS_XML, time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end })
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
local function find(list, key)
  for _, s in ipairs(list or {}) do if s.key == key then return s end end
  return nil
end
local function flyKeys(sit)
  local out = {}
  for _, f in ipairs(sit and sit.flyout or {}) do out[#out + 1] = f.key end
  return table.concat(out, ",")
end
local function count(list, key)
  local n = 0
  for _, s in ipairs(list or {}) do if s.key == key then n = n + 1 end end
  return n
end

local CX, CY = 720, 430
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 and b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
-- Held at the middle, flicked past Professions, on to one of its choices and let go: what it cast, and the lines said.
local function castFrom(c, key)
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, "professions")
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  FakeGame.moveCursor(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(c, 1 / 60)
  FakeGame.moveCursor(c, CX + b.spot.x * (r + 12) / r, CY + b.spot.y * (r + 12) / r)
  tick(c, 0.5)
  local rb
  for _, x in ipairs(c.ns.rpPieRing.buttons or {}) do
    if x.item and x.p > 0 and x.item.opt and x.item.opt.key == key then rb = x end
  end
  check(rb, key .. " on the Professions ring")
  local rx, ry = c.ns.rpPieRing.ringCentre()
  FakeGame.moveCursor(c, rx + math.sin(rb.angle) * 70, ry + math.cos(rb.angle) * 70)
  tick(c, 0.1)
  local n, casts = #(c.said or {}), #(c.casts or {})
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
  local said = {}
  for i = n + 1, #(c.said or {}) do said[#said + 1] = c.said[i].msg end
  return #c.casts > casts and c.casts[#c.casts].spell or nil, said
end

-- Whether said (messages) holds one of sit's lines, as it goes out.
local function saysOne(c, sit, said)
  local R = c.ns.RpLines
  for _, l in ipairs(sit.lines or {}) do
    for _, cast in ipairs({ false, true }) do
      for _, o in ipairs(R.outgoing(l, "SAY", false, cast)) do
        for _, m in ipairs(said) do if m == o.text then return true end end
      end
    end
  end
  return false
end

local ROGUE = { Stealth = true, Sap = true, Vanish = true, Sprint = true, ["Pick Pocket"] = true }
local function with(a, b)
  local out = {}
  for k, v in pairs(a) do out[k] = v end
  for k, v in pairs(b) do out[k] = v end
  return out
end
local PICKER = with(ROGUE, { ["Pick Lock"] = true, Cooking = true, Fishing = true })

-- one who knows it, and one who hasn't learned it yet
local Z = mk("Zuljin Picks", "ROGUE", PICKER)
local Y = mk("Young Blade", "ROGUE", with(ROGUE, { Cooking = true }))

-- ------------------------------------------------------- where it is --
do
  local rp = Z.ns.rp
  check(find(rp.all(), "lockpick") == nil and find(rp.list(), "lockpick") == nil, "no slice of its own")
  check(find(Z.ns.RpClasses.CLASSES.ROGUE, "lockpick") == nil, "nor in the class's data")
  check(flyKeys(find(rp.list(), "professions")) == "cooking,fishing,lockpick",
    "in Professions: " .. flyKeys(find(rp.list(), "professions")))
  Z.ns.rpSpells.open()
  local row = Z.ns.rpSpells.rowFor("professions/lockpick")
  check(row and not row.grey and row.label == "Lockpicking", "Wheel spells has it under Professions")
  check(Z.ns.rpSpells.rowFor("lockpick") == nil, "and nowhere else")
  Z.ns.rpSpells.frame:Hide()

  -- one who hasn't learned it, and other classes
  check(flyKeys(find(Y.ns.rp.list(), "professions")) == "cooking", "not learned: not there")
  local n = #(Y.said or {})
  FakeGame.runSlash(Y, "/rp lockpick")
  check(#(Y.said or {}) == n, "/rp lockpick stays silent before Pick Lock's learned (untrained silence)")
  Y.ns.rpSpells.open()
  check(Y.ns.rpSpells.rowFor("professions/lockpick") == nil, "nor in Wheel spells")
  Y.ns.rpSpells.frame:Hide()
  Y.spells["Pick Lock"] = true
  Y.fire("SPELLS_CHANGED")
  check(flyKeys(find(Y.ns.rp.list(), "professions")) == "cooking,lockpick", "learned: there at once")
  -- Pick Lock and nothing else: Professions holds just it
  Y.spells.Cooking = nil
  Y.fire("SPELLS_CHANGED")
  check(flyKeys(find(Y.ns.rp.list(), "professions")) == "lockpick", "a ring of one")
  for _, class in ipairs({ "MAGE", "WARRIOR", "PRIEST", "DRUID", "SHAMAN", "PALADIN", "HUNTER", "WARLOCK" }) do
    local set = Z.ns.RpVoices.build({ voice = "jovial", race = "troll", strength = "light", class = class, raceName = "Troll" })
    check(find(set, "professions") and Z.ns.RpLines.find(set, "lockpick") == nil, class .. ": never")
  end
end

-- --------------------------------------------------- casting and lines --
do
  local rp, A = Z.ns.rp, Z.ns.rpActions
  local sit = rp.find("lockpick")
  check(sit and sit.spell == "Pick Lock" and #sit.lines >= 8, "/rp lockpick finds it, with its lines")
  local cast, said = castFrom(Z, "lockpick")
  check(cast == "Pick Lock", "the ring casts Pick Lock: " .. tostring(cast))
  check(#said == 1 and saysOne(Z, sit, said), "and says a lockpick line: " .. tostring(said[1]))
  -- its line rests, its cast doesn't
  tick(Z, 2)
  cast, said = castFrom(Z, "lockpick")
  check(cast == "Pick Lock" and #said == 0, "resting: it casts quietly")
  run(310)
  local n = #(Z.said or {})
  FakeGame.runSlash(Z, "/rp lockpick")
  said = {}
  for i = n + 1, #Z.said do said[#said + 1] = Z.said[i].msg end
  check(#said == 1 and saysOne(Z, sit, said), "/rp lockpick says one too")
  -- the action bar macro puts /rp lockpick BEFORE /cast Pick Lock (cursor-targeting SpellIsTargeting guard)
  check(A.macroBody(sit) == "#showtooltip Pick Lock\n/rp lockpick\n/cast Pick Lock", "its macro: " .. tostring(A.macroBody(sit)))
  for _, c in ipairs({ Z, Y }) do
    check(#c.blocked == 0 and #FakeGame.tainted(c) == 0, "nothing blocked or tainted: " .. table.concat(FakeGame.tainted(c), ", "))
  end
end

-- Every voice: the rogue's own lines, with each race's and spec's.
do
  local V, C = Z.ns.RpVoices, Z.ns.RpClasses
  local races = Z.ns.RpRaceLines.RACE_LINES.ROGUE.lockpick
  local specs = Z.ns.RpSpecLines.SPEC_LINES.ROGUE
  local function texts(who)
    local set, n = {}, 0
    for _, l in ipairs(find(find(V.build(who), "professions").flyout, "lockpick").lines) do set[l.text] = true n = n + 1 end
    return set, n
  end
  local function holds(set, list, who, what)
    check(type(list) == "table" and #list > 0, what .. ": has lines")
    for _, e in ipairs(list) do
      local text = V.make(e[2], who.race, who.strength, who.raceName, who.spec, who.class)
      check(set[text], what .. ": " .. text)
    end
  end
  for _, v in ipairs(V.VOICES) do
    local who = { voice = v.key, race = "troll", strength = "light", class = "ROGUE", raceName = "Troll" }
    local set, plain = texts(who)
    holds(set, C.LINES.ROGUE.lockpick[v.key], who, v.key)
    holds(set, races.Troll[v.key], who, v.key .. ", a troll's")
    for _, spec in ipairs({ "assassination", "combat", "subtlety" }) do
      who.spec = spec
      local with_, n = texts(who)
      local own = (specs[spec] and specs[spec].lockpick) or specs.lockpick[spec]
      holds(with_, own[v.key], who, v.key .. ", " .. spec)
      check(n > plain, v.key .. ", " .. spec .. ": more lines than without a spec")
    end
  end
  -- a mage's Comprehend Scroll keeps its lines from C.LINES.ALL
  local cs = find(find(V.build({ voice = "jovial", race = "plain", strength = "light", class = "MAGE", raceName = "Human" }),
    "professions").flyout, "comprehendscroll")
  check(#cs.lines == #C.LINES.ALL.comprehendscroll.jovial, "Comprehend Scroll as it was")
end

-- ------------------------------------------------- a set from before --
-- An edited set's slice moves into its Professions with its edits; one kept off the wheel stays off.
local function oldSlice(spell)
  return { key = "lockpick", label = "Locks", icon = "INV_Misc_Key_03", action = spell and { spell = spell } or nil,
    lines = { { kind = "say", text = "My own lock line." } } }
end
local function edited(slice, dropRing, charDB)
  local db = {}
  local own = Z.ns.RpLines.own(db, Z.ns.rp.who())
  for i = #own, 1, -1 do
    local s = own[i]
    if s.key == "professions" then
      if dropRing then table.remove(own, i)
      else
        for j = #s.flyout, 1, -1 do if s.flyout[j].key == "lockpick" then table.remove(s.flyout, j) end end
      end
    end
  end
  table.insert(own, 2, slice)
  return mk("Zuljin Picks", "ROGUE", PICKER, db, charDB)
end
for _, dropRing in ipairs({ false, true }) do
  local Z = edited(oldSlice("Pick Lock"), dropRing, { rpOff = { lockpick = true, sap = true } })
  local rp, R = Z.ns.rp, Z.ns.RpLines
  local all = rp.all()
  check(R.edited(Z.db(), rp.who()), "still the edited set")
  check(count(all, "lockpick") == 0 and count(all, "professions") == 1, "its slice is gone, one Professions")
  local ring = find(all, "professions")
  check(count(ring.flyout, "lockpick") == 1, "once in Professions: " .. flyKeys(ring))
  local f = find(ring.flyout, "lockpick")
  check(f.spell == "Pick Lock" and f.label == "Locks" and f.icon == "INV_Misc_Key_03" and #f.lines == 1
    and f.lines[1].text == "My own lock line.", "with its name, picture and lines")
  local off = rp.offKept()
  check(off.lockpick == nil and off["professions/lockpick"] == true and off.sap == true, "off the wheel stays off")
  check(not flyKeys(find(rp.list(), "professions")):find("lockpick", 1, true), "so the ring doesn't show it")
  Z.ns.rpSpells.open()
  Z.ns.rpSpells.set("professions/lockpick", true)
  check(count(find(rp.all(), "professions").flyout, "lockpick") == 1, "opening Wheel spells adds no second one")
  check(flyKeys(find(rp.list(), "professions")):find("lockpick", 1, true), "ticked: back on")
  check(#FakeGame.tainted(Z) == 0, "nothing tainted")
end
-- one given another spell is the player's own: it stays, and so does its tick
do
  local Z = edited(oldSlice("Blind"), false, { rpOff = { lockpick = true } })
  local s = find(Z.ns.rp.all(), "lockpick")
  check(s and s.action.spell == "Blind" and Z.ns.rp.offKept().lockpick == true, "a slice made something else stays")
end

print("rp-rogue-lockpick: all checks passed")
