-- The RP pie's rings (RpPieRing.lua) on pretend characters (run by kos.test.ts): every fly-out situation (the mage's
-- Portal, a warlock's Demons, a warrior's Shouts and Stances ...) works as the pie's Sets do, through the one ring part.
-- Hold the key, flick out past the slice: its ring opens round it, the pie set back behind it; flick on toward one and
-- let go: it casts, through the game's own secure macro from the key's button, and says its line. A tap, then a click
-- on the slice: its ring, to click, and a click on a spell casts it.
-- The Director, 17 Dec, build 12: "portal casts don't work and i don't see the faded main wheel when in the portal
-- wheel".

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

-- Each character has Ring kept for nested choices (the bubble is the default: rp-pie-bubble.test.lua), so this tests
-- the ring.
local function mk(name, class, known, extra)
  local opts = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpNested = "ring" }, known = known, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  -- a line with every cast: these test the casts (the rest on spell lines is rp-rest.test.lua's)
  if opts.charDB.rpRest == nil then opts.charDB.rpRest = 0 end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function shown(f) return f and f:IsVisible() and true or false end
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
local function near(a, b, tol) return math.abs(a - b) < (tol or 0.5) end
local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end
local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
local function slices(c)
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit then out[#out + 1] = b end end
  return out
end
local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
-- the ring's button for a spell, by its key
local function ringFor(c, key)
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do
    if rb.item and rb.item.opt and rb.item.opt.key == key and rb.p and rb.p > 0 then return rb end
  end
  error("no " .. key .. " in the ring", 2)
end
local function lastCast(c) return c.casts and c.casts[#c.casts] end
-- the line of a fly-out spell that went out as messages n+1 on, to /say
local function sentLine(c, key, n)
  local R = c.ns.RpLines
  local sit = R.find(c.ns.rp.list(), key)
  local got = {}
  for i = n + 1, #(c.said or {}) do got[#got + 1] = c.said[i].chatType .. ":" .. c.said[i].msg end
  local target = c.ns.rp.target()
  for _, l in ipairs(sit and sit.lines or {}) do
    for _, single in ipairs({ false, true }) do
      local want = {}
      for _, m in ipairs(R.outgoing(l, "SAY", false, single)) do want[#want + 1] = m.chatType .. ":" .. R.withTarget(m.text, target) end
      if #want > 0 and table.concat(want, "|") == table.concat(got, "|") then return l end
    end
  end
  return nil
end
local CX, CY = 720, 430
-- held at (x, y), flicked out past a slice: its ring opens round it
local function flickTo(c, key, x, y)
  x, y = x or CX, y or CY
  mouse(c, x, y)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, key)
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  mouse(c, x + b.spot.x * 0.5, y + b.spot.y * 0.5)
  tick(c, 1 / 60)
  mouse(c, x + b.spot.x * (r + 12) / r, y + b.spot.y * (r + 12) / r)
  tick(c, 0.25)
  return b
end
-- from the ring's middle toward one of its buttons, d out
local function toward(c, rb, d)
  local rx, ry = c.ns.rpPieRing.ringCentre()
  mouse(c, rx + math.sin(rb.angle) * d, ry + math.cos(rb.angle) * d)
  tick(c, 0.1)
end

local MAGE = { ["Conjure Water"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true,
  ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true }

-- ------------------------------------------------- hold, flick to Portal, to Orgrimmar --
local Z = mk("Zuljin Ashtusk", "MAGE", MAGE)
local W, G = Z.ns.rpWheel, Z.ns.rpPieRing
check(G, "the pie's rings are loaded (RpPieRing.lua)")
do
  local portal = flickTo(Z, "portal")
  check(G.isOpen(), "past Portal: its ring opens")
  local rx, ry = G.ringCentre()
  check(near(rx, CX + portal.spot.x) and near(ry, CY + portal.spot.y), "round the Portal slice: " .. rx .. ", " .. ry)
  tick(Z, 0.3)
  local keys = {}
  for _, rb in ipairs(G.buttons) do if rb.item and rb.p > 0 then keys[#keys + 1] = rb.item.opt.key end end
  check(table.concat(keys, ",") == "orgrimmar,undercity,thunderbluff", "the three cities, in order: " .. table.concat(keys, ","))
  -- the pie behind sits well back, as behind Sets: its slices but Portal faded and grey
  for _, o in ipairs(slices(Z)) do
    if o ~= portal then check(near(o:GetAlpha(), W.BACK_ALPHA, 0.005), o.sit.label .. " well back behind the ring: " .. o:GetAlpha()) end
  end
  check(near(portal:GetAlpha(), 1, 0.005), "Portal, the ring's middle, in front")
  -- its name gives way to the ring's (five round a slice would sit on it)
  check(portal.label:GetAlpha() < 0.01 and portal.plate:GetAlpha() < 0.01, "Portal's own name gone while its ring is out: "
    .. portal.label:GetAlpha())
  local org = ringFor(Z, "orgrimmar")
  toward(Z, org, 70)
  check(org.hover and org.label:GetAlpha() > 0.9, "toward Orgrimmar: picked, its name showing")
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(#(Z.casts or {}) == casts + 1 and lastCast(Z).spell == "Portal: Orgrimmar", "let go: Portal: Orgrimmar, cast from the key")
  check(sentLine(Z, "orgrimmar", n), "and an Orgrimmar line")
  check(not W.shown() and not G.isOpen(), "the pie and the ring close")
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
  tick(Z, 0.4)
end

-- ------------------------------------------- tap: click Portal, then click a city --
-- A quick press leaves the pie open to click: a click on Portal opens its ring (the pie set back as when held), and a
-- click where a city is lands on its secure button over it, which casts, then says its line.
do
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  check(W.shown(), "a tap leaves the pie open to click")
  tick(Z, 0.4)
  local portal = sliceFor(Z, "portal")
  mouse(Z, centre(Z, portal))
  check(FakeGame.mouseClick(Z) == portal, "the click lands on Portal")
  tick(Z, 0.4)
  check(G.isOpen(), "a click on Portal opens its ring, to click")
  for _, o in ipairs(slices(Z)) do
    if o ~= portal then check(near(o:GetAlpha(), W.BACK_ALPHA, 0.005), o.sit.label .. " set back behind the ring") end
  end
  local tb = ringFor(Z, "thunderbluff")
  check(tb:IsMouseEnabled(), "its cities take the mouse")
  mouse(Z, centre(Z, tb))
  check(FakeGame.clickTarget(Z) == Z.env.FantasyForceRpCast_thunderbluff, "the click lands on Thunder Bluff's secure button")
  local n, casts = #(Z.said or {}), #Z.casts
  FakeGame.mouseClick(Z)
  check(#Z.casts == casts + 1 and lastCast(Z).spell == "Portal: Thunder Bluff", "a click on Thunder Bluff: its portal")
  check(sentLine(Z, "thunderbluff", n), "and a Thunder Bluff line")
  check(not W.shown(), "the pie closes")
  tick(Z, 0.4)
  -- Portal clicked again folds its ring back, the pie forward again
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  mouse(Z, centre(Z, sliceFor(Z, "portal")))
  FakeGame.mouseClick(Z)
  tick(Z, 0.4)
  check(G.isOpen(), "open")
  FakeGame.mouseClick(Z)
  tick(Z, 0.4)
  check(not G.isOpen() and W.shown(), "Portal again: its ring folds back, the pie stays")
  for _, o in ipairs(slices(Z)) do check(o:GetAlpha() > 0.99, o.sit.label .. " forward again") end
  W.close(true)
  tick(Z, 0.3)
end

-- ---------------------------------------------------------------- not learned --
-- A city not learned isn't in the ring (the Director, 23 Dec), and its neighbours' flicks still find them; learned, it's
-- back in its place.
do
  MAGE["Portal: Undercity"] = nil
  Z.fire("SPELLS_CHANGED")
  flickTo(Z, "portal")
  local keys = {}
  for _, rb in ipairs(G.buttons) do if rb.item and rb.p > 0 then keys[#keys + 1] = rb.item.opt.key end end
  check(table.concat(keys, ",") == "orgrimmar,thunderbluff", "Undercity not learned: two cities: " .. table.concat(keys, ","))
  toward(Z, ringFor(Z, "thunderbluff"), 70)
  local n = #(Z.said or {})
  FakeGame.keyUp(Z, "T")
  check(lastCast(Z).spell == "Portal: Thunder Bluff" and sentLine(Z, "thunderbluff", n), "let go on Thunder Bluff: its own portal")
  check(not W.shown(), "the pie closes")
  tick(Z, 0.4)
  MAGE["Portal: Undercity"] = true
  Z.fire("SPELLS_CHANGED")
end

-- ------------------------------------------- the ring's middle, the pie's middle --
do
  flickTo(Z, "portal")
  local rx, ry = G.ringCentre()
  mouse(Z, rx + 3, ry - 4)
  tick(Z, 0.1)
  for _, rb in ipairs(G.buttons) do check(not rb.hover, "in the ring's middle nothing is picked") end
  local n, casts = #(Z.said or {}), #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts and #(Z.said or {}) == n and not W.shown(), "let go there: nothing, and it closes")
  tick(Z, 0.4)
  -- back to the pie's middle: the ring shuts and the pie comes forward, to flick as ever
  flickTo(Z, "portal")
  check(G.isOpen(), "the ring is out")
  mouse(Z, CX + 2, CY + 1)
  tick(Z, 0.3)
  check(not G.isOpen(), "back in the pie's middle: the ring shuts")
  for _, o in ipairs(slices(Z)) do check(o:GetAlpha() > 0.99, o.sit.label .. " back in full") end
  local portal = sliceFor(Z, "portal")
  mouse(Z, CX + portal.spot.x * 0.4, CY + portal.spot.y * 0.4)
  tick(Z, 0.2)
  check(portal.hover and portal.label:GetAlpha() > 0.99, "toward Portal again, short of it: its name back")
  local water = sliceFor(Z, "water")
  local r = math.sqrt(water.spot.x ^ 2 + water.spot.y ^ 2)
  mouse(Z, CX + water.spot.x / r * 60, CY + water.spot.y / r * 60)
  tick(Z, 0.1)
  local casts2 = #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts2 + 1 and lastCast(Z).spell == "Conjure Water", "toward Water and let go: Water, as before")
  tick(Z, 0.4)
end

-- ---------------------------------------------------------------- in a fight --
-- Nothing of ours may change in a fight, but the game's own snippets may: the same flick casts the same portal (as far
-- as the game allows there), quietly: the game takes no chat from addons there. Only the key's button casts, not a click.
do
  FakeGame.enterCombat(Z)
  flickTo(Z, "portal")
  check(G.isOpen(), "in a fight: the ring opens the same")
  toward(Z, ringFor(Z, "orgrimmar"), 70)
  local n, casts = #(Z.said or {}), #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts + 1 and lastCast(Z).spell == "Portal: Orgrimmar", "in a fight: the game's own /cast, from the key")
  check(#(Z.said or {}) == n, "and quietly: no line in a fight")
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
  tick(Z, 0.4)
  -- tapped open: a click on a city speaks
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  mouse(Z, centre(Z, sliceFor(Z, "portal")))
  FakeGame.mouseClick(Z)
  tick(Z, 0.4)
  local org = ringFor(Z, "orgrimmar")
  mouse(Z, centre(Z, org))
  check(FakeGame.clickTarget(Z) == org, "in a fight no secure button lies over it")
  n, casts = #(Z.said or {}), #Z.casts
  FakeGame.mouseClick(Z)
  check(#Z.casts == casts and #(Z.said or {}) == n, "a click there: no cast, and no line in a fight")
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
  tick(Z, 0.4)
  FakeGame.leaveCombat(Z)
  run(1)
end

-- --------------------------------------------------------- near the screen's edge --
-- Near the corner the slices move round, and the ring turns to stay whole on the screen; the direction still picks.
do
  local x, y = 60, 830
  flickTo(Z, "portal", x, y)
  check(G.isOpen(), "near the corner: the ring opens at Portal")
  tick(Z, 0.3)
  local sw, sh = Z.env.UIParent:GetWidth(), Z.env.UIParent:GetHeight()
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.p > 0 then
      local l, b, w, h = FakeGame.rect(Z, rb)
      check(l >= 0 and l + w <= sw and b >= 0 and b + h <= sh, rb.item.opt.label .. " whole on the screen")
    end
  end
  toward(Z, ringFor(Z, "thunderbluff"), 60)
  local casts = #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts + 1 and lastCast(Z).spell == "Portal: Thunder Bluff", "Thunder Bluff, from the corner")
  tick(Z, 0.4)
end

check(#FakeGame.tainted(Z) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(Z), "; "))

-- ------------------------------------------------------------ a warlock's demons --
-- Five demons: the ring fans round Demons without wrapping back over the
-- pie's middle, and each flick summons its own. (Demonic Sacrifice has its own slice: every class's spells, 18 Dec.)
do
  local K = mk("Kal Lock", "WARLOCK", { ["Summon Imp"] = true, ["Summon Voidwalker"] = true, ["Summon Succubus"] = true,
    ["Summon Incubus"] = true, ["Summon Felhunter"] = true })
  local KG = K.ns.rpPieRing
  local demons = flickTo(K, "demons")
  check(KG.isOpen(), "past Demons: its ring opens")
  tick(K, 0.3)
  local keys = {}
  local far = math.sqrt(demons.spot.x ^ 2 + demons.spot.y ^ 2)
  for _, rb in ipairs(KG.buttons) do
    if rb.item and rb.p > 0 then
      keys[#keys + 1] = rb.item.opt.key
      local x, y = centre(K, rb)
      local d = math.sqrt((x - CX) ^ 2 + (y - CY) ^ 2)
      check(d >= far * 0.9, rb.item.opt.label .. " never back inside the pie's own ring: " .. d .. " of " .. far)
    end
  end
  check(table.concat(keys, ",") == "imp,voidwalker,succubus,incubus,felhunter", "five demons: " .. table.concat(keys, ","))
  toward(K, ringFor(K, "voidwalker"), 80)
  local n = #(K.said or {})
  FakeGame.keyUp(K, "T")
  check(lastCast(K) and lastCast(K).spell == "Summon Voidwalker", "toward Voidwalker and let go: Summon Voidwalker")
  check(sentLine(K, "voidwalker", n), "and a Voidwalker line")
  tick(K, 0.4)
  for _, pick in ipairs({ "imp", "succubus", "felhunter" }) do
    flickTo(K, "demons")
    toward(K, ringFor(K, pick), 80)
    FakeGame.keyUp(K, "T")
    check(lastCast(K).spell:lower():find(pick, 1, true), pick .. ": " .. lastCast(K).spell)
    tick(K, 0.4)
  end
  check(#K.blocked == 0 and #FakeGame.tainted(K) == 0, "nothing blocked, nothing of the game's touched")
end

-- ------------------------------------------- a warrior's shouts, stances and sets --
-- Three rings in one pie: the warrior's Shouts and Stances, and their Sets. Each slice's gate opens its own ring.
do
  local War = mk("Gor Warrior", "WARRIOR", nil, { sets = {
    { id = 1, name = "Tank", icon = 134952, items = { [16] = 7001 } }, { id = 2, name = "Fury", icon = 132347, items = { [16] = 7002 } } },
    items = { [7001] = "Shield", [7002] = "Axe" }, bags = { [0] = { { id = 7001, count = 1 }, { id = 7002, count = 1 } } } })
  local WG = War.ns.rpPieRing
  -- extras: off the pie till ticked
  War.ns.rpSpells.set("shouts", true)
  War.ns.rpSpells.set("stances", true)
  local function into(key, spell, pick)
    flickTo(War, key)
    check(WG.isOpen(), key .. ": its ring opens")
    local want
    for _, rb in ipairs(WG.buttons) do
      if rb.item and rb.p > 0 and ((rb.item.opt and rb.item.opt.key == pick) or (rb.item.set and rb.item.set.name == pick)) then want = rb end
    end
    check(want, pick .. " in " .. key .. "'s ring")
    toward(War, want, 80)
    local casts = #(War.casts or {})
    FakeGame.keyUp(War, "T")
    if spell then
      check(#War.casts == casts + 1 and lastCast(War).spell == spell, key .. ", " .. pick .. ": " .. spell)
    end
    tick(War, 0.4)
  end
  into("stances", "Defensive Stance", "defensivestance")
  into("stances", "Berserker Stance", "berserkerstance")
  into("shouts", "Battle Shout", "battleshout")
  into("sets", nil, "Fury")
  check(War.equipsets and War.equipsets[#War.equipsets] == "Fury", "Sets beside them: Fury goes on")
  -- in a fight, all three as well
  FakeGame.enterCombat(War)
  into("stances", "Battle Stance", "battlestance")
  into("shouts", "Intimidating Shout", "intimidating")
  check(#War.blocked == 0, "nothing blocked: " .. table.concat(War.blocked, "; "))
  FakeGame.leaveCombat(War)
  check(#FakeGame.tainted(War) == 0, "nothing of the game's touched")
end
