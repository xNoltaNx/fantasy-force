-- Professions on the pie (RpClasses' C.ALL: every class's), on pretend characters (run by kos.test.ts). The Director,
-- 18 Dec: "let's add a professions bubble to the pie (able to be disabled too)". One Professions slice whose nested
-- choices are the character's own professions that do something when cast: the ones that open their window, Smelting
-- for a miner, Disenchant for an enchanter, and Fishing; only those known (cast by name: the best rank); none known,
-- no slice. Each casts through the rings' secure buttons as a portal does and says one of its own lines, resting as
-- every spell's line does. Wheel spells has its tick (on to start) and each profession's under it.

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

local function mk(name, class, known)
  local c = FakeGame.newClient({ name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } }, known = known, hardware = true,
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
local function keysOf(list)
  local out = {}
  for _, s in ipairs(list) do out[#out + 1] = s.key end
  return table.concat(out, ",")
end
local function flyKeys(sit)
  local out = {}
  for _, f in ipairs(sit and sit.flyout or {}) do out[#out + 1] = f.key end
  return table.concat(out, ",")
end
local function find(list, key)
  for _, s in ipairs(list) do if s.key == key then return s end end
  return nil
end
local function with(a, b)
  local out = {}
  for k, v in pairs(a) do out[k] = v end
  for k, v in pairs(b) do out[k] = v end
  return out
end

local sqrt = math.sqrt
local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 and b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
-- the nested level's buttons out now
local function out(c)
  local fs = {}
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do if rb.item and rb.p > 0 then fs[#fs + 1] = rb end end
  return fs
end
local CX, CY = 720, 430
-- held at the middle, flicked out past a slice: its nested level opens
local function flickTo(c, key)
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, key)
  local r = sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  mouse(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(c, 1 / 60)
  mouse(c, CX + b.spot.x * (r + 12) / r, CY + b.spot.y * (r + 12) / r)
  tick(c, 0.25)
  return b
end
-- flicked out to Professions, on to one of them and let go: what it cast (or nil) and the lines said
local function castFrom(c, key)
  flickTo(c, "professions")
  local rb
  for _, x in ipairs(out(c)) do if x.item.opt and x.item.opt.key == key then rb = x end end
  check(rb, key .. " on the Professions ring")
  local rx, ry = c.ns.rpPieRing.ringCentre()
  mouse(c, rx + math.sin(rb.angle) * 70, ry + math.cos(rb.angle) * 70)
  tick(c, 0.1)
  local n, casts = #(c.said or {}), #(c.casts or {})
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
  local said = {}
  for i = n + 1, #(c.said or {}) do said[#said + 1] = c.said[i].msg end
  return #c.casts > casts and c.casts[#c.casts].spell or nil, said
end

local MAGE = { ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true, ["Slow Fall"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
  ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true, ["Teleport: Thunder Bluff"] = true,
  ["Ice Armor"] = true, ["Mage Armor"] = true }
local PIE = "talk,water,conjure,portal,teleport,intellect,slowfall,armor"
-- an alchemist and herbalist who cooks, bandages and fishes (Herbalism casts nothing: no choice for it)
local CRAFTS = { Alchemy = true, Herbalism = true, Cooking = true, ["First Aid"] = true, Fishing = true }
-- every profession's choice, in the ring's order
local ALL = { "alchemy", "blacksmithing", "enchanting", "disenchant", "engineering", "leatherworking", "tailoring",
  "smelting", "cooking", "firstaid", "fishing" }

-- ------------------------------------------------------------ the slice --
-- Professions last on the pie: the character's own, in order, each a real spell with its lines; the wheel too.
do
  local Z = mk("Zuljin Ashtusk", "MAGE", with(MAGE, CRAFTS))
  local rp, W = Z.ns.rp, Z.ns.rpWheel
  check(keysOf(W.items(true)) == PIE .. ",professions", "Professions last on the pie: " .. keysOf(W.items(true)))
  check(find(W.items(false), "professions"), "and on the wheel")
  local p = find(rp.list(), "professions")
  check(p.label == "Professions" and p.icon == "INV_Misc_Book_09", "its name and picture: " .. tostring(p.icon))
  check(flyKeys(p) == "alchemy,cooking,firstaid,fishing", "only what's known: " .. flyKeys(p))
  for _, f in ipairs(p.flyout) do
    check(type(f.spell) == "string" and f.icon and #f.lines >= 4, f.key .. ": a spell, a picture and its lines")
  end
  check(#p.lines >= 4, "the slice's own lines (its right-click list)")
  -- /rp alchemy speaks, as /rp orgrimmar does
  local n = #(Z.said or {})
  FakeGame.runSlash(Z, "/rp alchemy")
  check(#Z.said > n, "/rp alchemy says a line")
end

-- None known: no slice. An enchanter's Disenchant and a miner's Smelting; a warrior has it as a mage does.
do
  local Z = mk("Zuljin Ashtusk", "MAGE", MAGE)
  check(keysOf(Z.ns.rpWheel.items(true)) == PIE, "no profession: no slice: " .. keysOf(Z.ns.rpWheel.items(true)))
  local E = mk("Grukka Stonefist", "WARRIOR", { Enchanting = true, Disenchant = true, Mining = true, Smelting = true,
    Cooking = true })
  check(flyKeys(find(E.ns.rp.list(), "professions")) == "enchanting,disenchant,smelting,cooking",
    "an enchanter and miner: " .. flyKeys(find(E.ns.rp.list(), "professions")))
  -- every profession known (a character can't, but the ring holds them in order)
  local every = {}
  for _, n in ipairs({ "Alchemy", "Blacksmithing", "Enchanting", "Disenchant", "Engineering", "Leatherworking",
    "Tailoring", "Smelting", "Cooking", "First Aid", "Fishing" }) do every[n] = true end
  local X = mk("Pip Ashwhistle", "PRIEST", every)
  check(flyKeys(find(X.ns.rp.list(), "professions")) == table.concat(ALL, ","), "all of them, in order")
end

-- -------------------------------------------------------------- casting --
-- Flicked to and let go on: it casts and says one of its own lines; again within the rest: it casts, quietly.
do
  local Z = mk("Zuljin Ashtusk", "MAGE", with(MAGE, CRAFTS))
  local R = Z.ns.RpLines
  local alchemy = R.find(Z.ns.rp.list(), "alchemy")
  check(#flickTo(Z, "professions").sit.flyout == 4 and #out(Z) == 4, "Professions opens its four: " .. #out(Z))
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  local cast, said = castFrom(Z, "alchemy")
  check(cast == "Alchemy", "it casts Alchemy: " .. tostring(cast))
  local mine = false
  for _, l in ipairs(alchemy.lines) do
    local act, sp = R.split(l)
    for _, m in ipairs(said) do if m == act or m == sp then mine = true end end
  end
  check(mine, "and says one of its own lines: " .. tostring(said[1]))
  tick(Z, 2)
  cast, said = castFrom(Z, "alchemy")
  check(cast == "Alchemy" and #said == 0, "again: it casts, its line resting: " .. tostring(said[1]))
  -- Cooking's line doesn't rest with Alchemy's
  cast, said = castFrom(Z, "cooking")
  check(cast == "Cooking" and #said > 0, "Cooking casts and speaks")
end

-- -------------------------------------------------- Wheel spells: its tick --
-- One tick for the whole of it (on to start), each profession's under it: only the ones known.
do
  local Z = mk("Zuljin Ashtusk", "MAGE", with(MAGE, CRAFTS))
  local rp, W, S = Z.ns.rp, Z.ns.rpWheel, Z.ns.rpSpells
  S.open()
  local ring = S.rowFor("professions")
  check(ring and ring.check:GetChecked(), "Professions ticked to start")
  local under = {}
  for _, r in ipairs(S.drawn) do if r.ring and r.ring.key == "professions" then under[#under + 1] = r.key end end
  check(table.concat(under, ",") == "professions/alchemy,professions/cooking,professions/firstaid,professions/fishing",
    "under it, only the ones known: " .. table.concat(under, ","))
  FakeGame.click(Z, ring.check)
  check(rp.charDB().rpOff.professions == true, "unticked: kept")
  check(keysOf(W.items(true)) == PIE, "off the pie: " .. keysOf(W.items(true)))
  FakeGame.click(Z, ring.check)
  check(keysOf(W.items(true)) == PIE .. ",professions", "ticked again: back")
  FakeGame.click(Z, S.rowFor("professions/fishing").check)
  check(flyKeys(find(rp.list(), "professions")) == "alchemy,cooking,firstaid", "Fishing off: "
    .. flyKeys(find(rp.list(), "professions")))
end

-- ------------------------------------------------- learned while playing --
-- A profession learned: on the pie at once (the snippets set again, out of combat).
do
  local Z = mk("Zuljin Ashtusk", "MAGE", with(MAGE, { Cooking = true }))
  local G = Z.ns.rpPieRing
  local function armed()
    for _, r in ipairs(G.armed) do if r.sit.key == "professions" then return #r.items end end
    return 0
  end
  check(armed() == 1, "one profession: a ring of one, armed: " .. armed())
  Z.spells.Tailoring = true
  Z.fire("SPELLS_CHANGED")
  tick(Z, 0.1)
  check(flyKeys(find(Z.ns.rp.list(), "professions")) == "tailoring,cooking", "Tailoring learned: in the ring")
  check(armed() == 2, "and the snippets know it: " .. armed())
end

-- ---------------------------------------------------------------- lines --
-- Every profession's lines, and the slice's, in every voice: at least four, never another voice's.
do
  local Z = mk("Zuljin Ashtusk", "MAGE", MAGE)
  local C, V = Z.ns.RpClasses, Z.ns.RpVoices
  check(type(C.ALL) == "table" and type(C.LINES.ALL) == "table", "the situations every class has (C.ALL)")
  for _, key in ipairs({ "professions", (table.unpack or unpack)(ALL) }) do
    for _, v in ipairs(V.VOICES) do
      local l = C.LINES.ALL[key] and C.LINES.ALL[key][v.key]
      check(type(l) == "table" and #l >= 4, key .. ": its own lines in " .. v.key)
    end
  end
end
