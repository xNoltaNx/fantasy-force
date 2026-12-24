-- The RP pie's nested choices in a bubble (RpPieRing.lua, the second of its two layouts), on pretend characters (run
-- by kos.test.ts). The Director, 17 Dec, on the warlock's Demons ring: "looks good can we try a version that keeps
-- [the] responses to a nested bubble?" A: the ring round its slice (as before); B: a round bubble out along the slice's
-- line, clear of the pie, its choices round its own middle (its own dead zone), a tail of beads back to the slice. The
-- editor's "Nested choices: Ring / Bubble" switches it in place, kept per character; the bubble unless a character
-- picks Ring (the Director picked Bubble, 17 Dec). Flick and click work the same in both, in a fight too (the game's
-- own snippets know the bubble's place).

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

local function mk(name, class, known, extra)
  local opts = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" } }, known = known, hardware = true, bindingsXml = BINDINGS_XML,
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

local sin, cos, sqrt, abs, pi = math.sin, math.cos, math.sqrt, math.abs, math.pi
local atan2 = math.atan2 or math.atan
local function dist(ax, ay, bx, by) return sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
local function angleOff(a, b) return abs((a - b + pi) % (2 * pi) - pi) end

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
local function slices(c)
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit then out[#out + 1] = b end end
  return out
end
local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
-- the nested level's button for a spell (by its key) or a set (by its name)
local function ringFor(c, key)
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do
    if rb.item and rb.p and rb.p > 0 and ((rb.item.opt and rb.item.opt.key == key) or (rb.item.set and rb.item.set.name == key)) then
      return rb
    end
  end
  error("no " .. key .. " in the nested level", 2)
end
local function out(c)
  local fs = {}
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do if rb.item and rb.p > 0 then fs[#fs + 1] = rb end end
  return fs
end
local function lastCast(c) return c.casts and c.casts[#c.casts] end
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
-- held at (x, y), flicked out past a slice: its nested level opens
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
-- from the nested level's middle toward one of its buttons, d out
local function toward(c, rb, d)
  local rx, ry = c.ns.rpPieRing.ringCentre()
  mouse(c, rx + math.sin(rb.angle) * d, ry + math.cos(rb.angle) * d)
  tick(c, 0.1)
end
-- the nested level's buttons, each whole on the screen and clear of every slice of the pie behind
local function clearOfPie(c, what)
  local sw, sh = c.env.UIParent:GetWidth(), c.env.UIParent:GetHeight()
  for _, rb in ipairs(out(c)) do
    local l, b, w, h = FakeGame.rect(c, rb)
    check(l >= 0 and l + w <= sw and b >= 0 and b + h <= sh, what .. ": " .. rb.item.label .. " whole on the screen")
    local x, y = l + w / 2, b + h / 2
    for _, o in ipairs(slices(c)) do
      local ox, oy = centre(c, o)
      local ol, ob, ow = FakeGame.rect(c, o)
      check(dist(x, y, ox, oy) >= (w + ow) / 2, what .. ": " .. rb.item.label .. " lies over " .. o.sit.label .. " ("
        .. dist(x, y, ox, oy) .. ")")
    end
  end
end

local MAGE = { ["Conjure Water"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true,
  ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true }

local Z = mk("Zuljin Ashtusk", "MAGE", MAGE)
local W, G, rp = Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rp
check(G and G.bubble and G.layout and G.setLayout, "the bubble layout is in the ring part (RpPieRing.lua)")
-- a fresh character (nothing kept for nested choices): the bubble, the Director's pick
check(rp.charDB().rpNested == nil, "a fresh character has no pick of its own kept")
check(G.layout() == "bubble", "a fresh character's nested choices open in a bubble: " .. tostring(G.layout()))

-- ------------------------------------------------------------------ the geometry --
-- The bubble out along its slice's line: clear of every slice of the pie, each choice inside it round its own middle,
-- clear of its middle (the dead zone) and of each other, none where its tail meets it (toward the slice). 3, 5 and 8
-- choices (2 and 10 too: Sets), from every slice of pies of 8 and 13 (every direction), and in each corner of the
-- screen kept whole on it.
local HR = W.BTN * W.HOVER / 2 -- a button at its largest (under the mouse), half across
local SW, SH = Z.env.UIParent:GetWidth(), Z.env.UIParent:GetHeight()
local function geoCheck(what, k, spots, i, screen)
  local s = spots[i]
  local geo = G.bubble(k, s, spots, screen)
  check(geo and #geo.angles == k, what .. ": " .. k .. " choices round the bubble")
  check(geo.gap == nil, what .. ": full-circle North-fixed bubble has no gap (got " .. tostring(geo.gap) .. ")")
  check(geo.tail ~= nil and angleOff(atan2(-geo.x, -geo.y), geo.tail) < 1e-6, what .. ": geo.tail faces the parent slice")
  if k > 0 then
    check(geo.angles[1] == 0, what .. ": item #1 is exact 12:00 North (got " .. tostring(geo.angles[1]) .. ")")
  end
  local bx, by = s.x + geo.x, s.y + geo.y
  for j, o in ipairs(spots) do
    check(dist(bx, by, o.x, o.y) >= geo.R + HR, what .. ": the bubble lies over slice " .. j .. " (" .. dist(bx, by, o.x, o.y)
      .. " < " .. (geo.R + HR) .. ")")
  end
  check(dist(bx, by, 0, 0) >= geo.R + HR, what .. ": the bubble lies over the pie's middle")
  check(geo.r + HR <= geo.R, what .. ": its choices inside it")
  check(geo.r - HR >= geo.dead, what .. ": its middle (dead zone) clear")
  for j, a in ipairs(geo.angles) do
    local wantA = ((j - 1) * 2 * pi / k) % (2 * pi)
    check(angleOff(a, wantA) < 1e-9, what .. ": choice " .. j .. " North-fixed at " .. wantA .. " (got " .. a .. ")")
    local px, py = bx + sin(a) * geo.r, by + cos(a) * geo.r
    for n, o in ipairs(spots) do
      check(dist(px, py, o.x, o.y) >= 2 * HR, what .. ": choice " .. j .. " lies over slice " .. n)
    end
    for j2 = j + 1, k do
      local a2 = geo.angles[j2]
      check(dist(px, py, bx + sin(a2) * geo.r, by + cos(a2) * geo.r) >= W.BTN + W.GAP - 0.01, what .. ": choices "
        .. j .. " and " .. j2 .. " touch")
    end
  end
  check(dist(0, 0, geo.x, geo.y) >= W.BTN / 2 + geo.R, what .. ": the bubble clear of its own slice")
  if screen then
    local x, y = screen.x + bx, screen.y + by
    check(x - geo.R >= 0 and x + geo.R <= screen.w and y - geo.R >= 0 and y + geo.R <= screen.h,
      what .. ": whole on the screen (" .. x .. ", " .. y .. ", R " .. geo.R .. ")")
  end
  return geo
end
do
  local ways = {}
  local spots8 = W.layout(8, SW / 2, SH / 2, SW, SH)
  for i = 1, 8 do
    ways[#ways + 1] = math.floor(math.deg(atan2(spots8[i].x, spots8[i].y)) % 360 + 0.5)
    for _, k in ipairs({ 2, 3, 5, 8, 10 }) do
      geoCheck("8 slices, slice " .. i .. ", " .. k .. " choices", k, spots8, i, nil)
      geoCheck("8 slices, slice " .. i .. ", " .. k .. " choices, on the screen", k, spots8, i,
        { x = SW / 2, y = SH / 2, w = SW, h = SH })
    end
  end
  check(table.concat(ways, ",") == "0,45,90,135,180,225,270,315", "the 8 slices point every way: " .. table.concat(ways, ","))
  -- unturned in the open: straight out along the slice's line
  local geo = G.bubble(5, spots8[3], spots8, { x = SW / 2, y = SH / 2, w = SW, h = SH })
  check(angleOff(atan2(geo.x, geo.y), atan2(spots8[3].x, spots8[3].y)) < 1e-6, "in the open: out along the slice's line")
  -- swinging at every screen edge/corner rotates placement (dir/tail) but NEVER rotates icon angles!
  local base12 = G.bubble(12, spots8[1], spots8, { x = SW / 2, y = SH / 2, w = SW, h = SH })
  local swung = false
  for _, at in ipairs({
    { SW / 2, SH - 40 }, { SW / 2, 40 }, { 60, SH / 2 }, { SW - 60, SH / 2 },
    { 60, SH - 40 }, { SW - 60, SH - 40 }, { 60, 40 }, { SW - 60, 40 },
  }) do
    local spots = W.layout(8, at[1], at[2], SW, SH)
    local edgeGeo = geoCheck("edge " .. at[1] .. "," .. at[2] .. ", slice 1, 12 choices", 12, spots, 1,
      { x = at[1], y = at[2], w = SW, h = SH })
    if angleOff(edgeGeo.dir, base12.dir) > 0.1 then swung = true end
    for j = 1, 12 do
      check(edgeGeo.angles[j] == base12.angles[j],
        "edge " .. at[1] .. "," .. at[2] .. " angle " .. j .. " matches center identically")
    end
  end
  check(swung, "edge placement actually swung the bubble while keeping North-fixed angles identical")
  -- G.pick: center dead zone (G.B_DEAD) cancels cleanly, all 360 degrees outside pick the exact North-fixed icon
  check(G.pick(base12.angles, 0, 0, base12.gap, base12.dead) == nil, "dead zone center returns nil")
  check(G.pick(base12.angles, 10, -10, base12.gap, base12.dead) == nil, "inside G.B_DEAD returns nil")
  for j = 1, 12 do
    local a = base12.angles[j]
    check(G.pick(base12.angles, sin(a) * 40, cos(a) * 40, base12.gap, base12.dead) == j,
      "G.pick selects North-fixed icon #" .. j)
  end
  local spots13 = W.layout(13, SW / 2, SH / 2, SW, SH)
  for i = 1, 13 do
    for _, k in ipairs({ 3, 5, 8 }) do geoCheck("13 slices, slice " .. i .. ", " .. k .. " choices", k, spots13, i, nil) end
  end
  for _, at in ipairs({ { 60, SH - 40 }, { SW - 60, SH - 40 }, { 60, 40 }, { SW - 60, 40 } }) do
    local spots = W.layout(13, at[1], at[2], SW, SH)
    for i = 1, 13 do
      for _, k in ipairs({ 3, 5, 8 }) do
        geoCheck("the corner at " .. at[1] .. ", " .. at[2] .. ", slice " .. i .. ", " .. k .. " choices", k, spots, i,
          { x = at[1], y = at[2], w = SW, h = SH })
      end
    end
  end
  -- 8 choices fit, 10 (Sets) too: bigger, never past the screen's height
  check(G.bubble(10, spots8[1], spots8, nil).R * 2 < SH / 2, "ten choices: a bubble under half the screen high")
end

-- ------------------------------------------------- hold, flick to Portal, to Orgrimmar --
-- In both layouts: the flick opens the nested level, on toward Orgrimmar and let go: its portal and its line.
for _, layout in ipairs({ "ring", "bubble" }) do
  G.setLayout(layout)
  check(G.layout() == layout, layout .. ": switched")
  local portal = flickTo(Z, "portal")
  check(G.isOpen() and G.cur.layout == layout, layout .. ": past Portal, its cities open as a " .. layout)
  tick(Z, 0.3)
  local keys = {}
  for _, rb in ipairs(out(Z)) do keys[#keys + 1] = rb.item.opt.key end
  check(table.concat(keys, ",") == "orgrimmar,undercity,thunderbluff", layout .. ": the three cities: " .. table.concat(keys, ","))
  for _, o in ipairs(slices(Z)) do
    if o ~= portal then check(math.abs(o:GetAlpha() - W.BACK_ALPHA) < 0.005, layout .. ": " .. o.sit.label .. " well back") end
  end
  local px, py = centre(Z, portal)
  local rx, ry = G.ringCentre()
  if layout == "bubble" then
    check(G.bub and G.bub:IsShown(), "bubble: its disc shows")
    -- out along Portal's line from the pie's middle
    check(angleOff(atan2(rx - px, ry - py), atan2(portal.spot.x, portal.spot.y)) < 0.02, "bubble: out along Portal's line")
    clearOfPie(Z, "bubble")
    -- the bubble's tail: its beads between Portal and the bubble
    for _, bead in ipairs(G.bub.beads) do
      check(bead:IsShown(), "bubble: its tail shows")
      local x, y = centre(Z, bead)
      check(dist(x, y, px, py) < dist(rx, ry, px, py), "bubble: a bead between Portal and the bubble")
    end
    -- item #1 is always North-fixed at 12:00 (0 rad)
    check(out(Z)[1].angle == 0, "bubble: item #1 is North-fixed at 12:00")
    -- in its middle (dead zone): nothing picked
    mouse(Z, rx + 4, ry - 3)
    tick(Z, 0.1)
    for _, rb in ipairs(out(Z)) do check(not rb.hover, "bubble: in its middle nothing is picked (" .. rb.item.label .. ")") end
  else
    check(math.abs(rx - px) < 0.5 and math.abs(ry - py) < 0.5, "ring: round Portal")
    check(not (G.bub and G.bub:IsShown()), "ring: no bubble")
  end
  local org = ringFor(Z, "orgrimmar")
  toward(Z, org, 70)
  check(org.hover and org.label:GetAlpha() > 0.9, layout .. ": toward Orgrimmar: picked, its name showing")
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(#(Z.casts or {}) == casts + 1 and lastCast(Z).spell == "Portal: Orgrimmar", layout .. ": let go: Portal: Orgrimmar")
  check(sentLine(Z, "orgrimmar", n), layout .. ": and an Orgrimmar line")
  check(not W.shown() and not G.isOpen(), layout .. ": the pie closes")
  tick(Z, 0.4)
  check(not (G.bub and G.bub:IsShown()), layout .. ": no bubble left behind")
end

-- bubble: let go in its middle (dead zone): nothing
do
  for _, off in ipairs({ { 0, 0 }, { 4, -3 }, { -8, 6 } }) do
    flickTo(Z, "portal")
    local rx, ry = G.ringCentre()
    mouse(Z, rx + off[1], ry + off[2])
    tick(Z, 0.1)
    for _, rb in ipairs(out(Z)) do check(not rb.hover, "bubble, middle dead zone: nothing picked") end
    local n, casts = #(Z.said or {}), #Z.casts
    FakeGame.keyUp(Z, "T")
    check(#Z.casts == casts and #(Z.said or {}) == n and not W.shown(), "bubble: let go in its middle dead zone: nothing")
    tick(Z, 0.4)
  end
  -- back to the pie's middle: the bubble shuts, the pie forward
  flickTo(Z, "portal")
  mouse(Z, CX + 2, CY + 1)
  tick(Z, 0.3)
  check(not G.isOpen() and not G.bub:IsShown(), "bubble: back in the pie's middle, it shuts")
  for _, o in ipairs(slices(Z)) do check(o:GetAlpha() > 0.99, o.sit.label .. " back in full") end
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
end

-- ------------------------------------------- tap: click Portal, then click a city --
for _, layout in ipairs({ "ring", "bubble" }) do
  G.setLayout(layout)
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  check(W.shown(), layout .. ": a tap leaves the pie open to click")
  tick(Z, 0.4)
  local portal = sliceFor(Z, "portal")
  mouse(Z, centre(Z, portal))
  check(FakeGame.mouseClick(Z) == portal, layout .. ": the click lands on Portal")
  tick(Z, 0.4)
  check(G.isOpen() and G.cur.layout == layout, layout .. ": a click on Portal opens its cities, to click")
  if layout == "bubble" then
    clearOfPie(Z, "bubble, to click")
    -- a click in the bubble between its cities keeps the pie open
    local rx, ry = G.ringCentre()
    mouse(Z, rx, ry)
    check(W.mouseOver(), "bubble: the mouse in it is on the pie's own")
  end
  local tb = ringFor(Z, "thunderbluff")
  mouse(Z, centre(Z, tb))
  check(FakeGame.clickTarget(Z) == Z.env.FantasyForceRpCast_thunderbluff, layout .. ": the click lands on Thunder Bluff's secure button")
  local n, casts = #(Z.said or {}), #Z.casts
  FakeGame.mouseClick(Z)
  check(#Z.casts == casts + 1 and lastCast(Z).spell == "Portal: Thunder Bluff", layout .. ": a click on Thunder Bluff: its portal")
  check(sentLine(Z, "thunderbluff", n), layout .. ": and a Thunder Bluff line")
  check(not W.shown(), layout .. ": the pie closes")
  tick(Z, 0.4)
end

-- ------------------------------------------------------------- in a fight, the corner --
do
  G.setLayout("bubble")
  FakeGame.enterCombat(Z)
  flickTo(Z, "portal")
  check(G.isOpen() and G.cur.layout == "bubble", "in a fight: the bubble opens the same")
  local frx, fry = G.ringCentre()
  mouse(Z, frx + 3, fry - 2)
  tick(Z, 0.1)
  for _, rb in ipairs(out(Z)) do check(not rb.hover, "in a fight: in its middle dead zone nothing is picked") end
  toward(Z, ringFor(Z, "orgrimmar"), 70)
  local n, casts = #(Z.said or {}), #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts + 1 and lastCast(Z).spell == "Portal: Orgrimmar", "in a fight: the game's own /cast, from the key")
  check(#(Z.said or {}) == n, "in a fight: and quietly")
  tick(Z, 0.4)
  -- let go in the middle dead zone in a fight: the game's snippet picks nothing there either
  flickTo(Z, "portal")
  frx, fry = G.ringCentre()
  mouse(Z, frx + 2, fry + 2)
  tick(Z, 0.1)
  casts = #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts, "in a fight, let go in its middle dead zone: nothing cast")
  tick(Z, 0.4)
  -- the switch in a fight: kept, and the game's snippets take it once the fight's over
  G.setLayout("ring")
  check(rp.charDB().rpNested == "ring", "a pick in a fight is kept")
  flickTo(Z, "portal")
  check(G.cur.layout == "bubble", "in a fight the pie stays as the fight began")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
  FakeGame.leaveCombat(Z)
  run(1)
  flickTo(Z, "portal")
  check(G.cur.layout == "ring", "the fight over: the ring")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  -- near the corner, the bubble turns to stay whole on the screen; the direction still picks
  G.setLayout("bubble")
  flickTo(Z, "portal", 60, 830)
  check(G.isOpen(), "near the corner: the bubble opens at Portal")
  tick(Z, 0.3)
  clearOfPie(Z, "the corner")
  check(G.cur.geo and G.cur.geo.gap == nil and G.cur.geo.angles[1] == 0, "near the corner: icons stay North-fixed at 12:00")
  toward(Z, ringFor(Z, "thunderbluff"), 60)
  casts = #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts + 1 and lastCast(Z).spell == "Portal: Thunder Bluff", "Thunder Bluff, from the corner")
  tick(Z, 0.4)
end

-- ------------------------------------------- the switch: the editor, in place, per character --
-- From the default: a fresh character's editor has Bubble picked and its cities open in a bubble; Ring picked, they
-- move round Portal where they are, the pie still open.
do
  local E = mk("Ezra Fresh", "MAGE", MAGE)
  local W, G, rp = E.ns.rpWheel, E.ns.rpPieRing, E.ns.rp
  check(rp.charDB().rpNested == nil and G.layout() == "bubble", "a fresh character: the bubble, nothing kept")
  rp.openEditor()
  local row = rp.edit and rp.edit.nested
  check(row and row.buttons and #row.buttons == 2, "the editor has Nested choices: Ring / Bubble")
  local ring, bubble = row.buttons[1], row.buttons[2]
  check(ring.value == "ring" and bubble.value == "bubble" and ring.text:GetText() == "Ring" and bubble.text:GetText() == "Bubble",
    "its two: Ring, Bubble")
  check(rp.edit.nestedLabel and rp.edit.nestedLabel:GetText() == "Nested choices", "its name: Nested choices")
  check(bubble:GetChecked() and not ring:GetChecked(), "a fresh character: Bubble picked")
  -- Portal's cities open to click in a bubble; Ring picked: they move round Portal where they are, the pie still open
  mouse(E, CX, CY)
  FakeGame.keyDown(E, "T")
  FakeGame.keyUp(E, "T")
  tick(E, 0.4)
  local portal = sliceFor(E, "portal")
  mouse(E, centre(E, portal))
  FakeGame.mouseClick(E)
  tick(E, 0.4)
  check(G.cur and G.cur.layout == "bubble" and G.bub:IsShown(), "open in a bubble")
  clearOfPie(E, "a fresh character's bubble")
  local framesBefore = #E.frames
  FakeGame.click(E, ring)
  check(rp.charDB().rpNested == "ring" and G.layout() == "ring", "Ring: kept for this character")
  check(ring:GetChecked() and not bubble:GetChecked(), "Ring picked")
  tick(E, 0.4)
  check(W.shown() and G.cur and G.cur.layout == "ring" and not G.bub:IsShown(), "in place: the open cities move round Portal")
  local rx, ry = G.ringCentre()
  local px, py = centre(E, portal)
  check(math.abs(rx - px) < 0.5 and math.abs(ry - py) < 0.5, "switched in place: round Portal")
  local tb = ringFor(E, "thunderbluff")
  mouse(E, centre(E, tb))
  local casts = #(E.casts or {})
  FakeGame.mouseClick(E)
  check(#E.casts == casts + 1 and lastCast(E).spell == "Portal: Thunder Bluff", "and a click there casts")
  tick(E, 0.4)
  -- the held key takes it at once too
  flickTo(E, "portal")
  check(G.cur.layout == "ring", "the next flick: the ring")
  toward(E, ringFor(E, "orgrimmar"), 70)
  casts = #E.casts
  FakeGame.keyUp(E, "T")
  check(#E.casts == casts + 1 and lastCast(E).spell == "Portal: Orgrimmar", "and its flick casts")
  tick(E, 0.4)
  check(#E.frames - framesBefore < 40, "no second copy of the pie made: " .. (#E.frames - framesBefore) .. " frames")
  -- back to Bubble
  FakeGame.click(E, bubble)
  check(rp.charDB().rpNested == "bubble" and G.layout() == "bubble", "Bubble again")
  rp.edit.frame:Hide()
  check(#E.blocked == 0 and #FakeGame.tainted(E) == 0, "nothing blocked, nothing of the game's touched")
  -- kept per character: another character's own pick, and a character with Ring kept logs in with it
  local Y = mk("Yazz Rings", "MAGE", MAGE, { charDB = { rpVoice = { voice = "jovial" }, rpNested = "ring" } })
  check(Y.ns.rpPieRing.layout() == "ring", "a character with Ring kept: the ring at login")
  flickTo(Y, "portal")
  check(Y.ns.rpPieRing.cur.layout == "ring", "and its flick opens one")
  FakeGame.keyUp(Y, "T")
  check(#Y.blocked == 0 and #FakeGame.tainted(Y) == 0, "nothing blocked, nothing of the game's touched")
end

check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
check(#FakeGame.tainted(Z) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(Z), "; "))

-- ------------------------------------------------------------ a warlock's demons --
-- The still the Note was on: five demons, now in a bubble clear of the pie; each flick summons its own.
do
  local K = mk("Kal Lock", "WARLOCK", { ["Summon Imp"] = true, ["Summon Voidwalker"] = true, ["Summon Succubus"] = true,
    ["Summon Incubus"] = true, ["Summon Felhunter"] = true }, { charDB = { rpVoice = { voice = "jovial" }, rpNested = "bubble" } })
  local KG = K.ns.rpPieRing
  flickTo(K, "demons")
  check(KG.isOpen() and KG.cur.layout == "bubble", "past Demons: its bubble opens")
  tick(K, 0.3)
  clearOfPie(K, "demons")
  local keys = {}
  for _, rb in ipairs(out(K)) do keys[#keys + 1] = rb.item.opt.key end
  check(table.concat(keys, ",") == "imp,voidwalker,succubus,incubus,felhunter", "five demons: " .. table.concat(keys, ","))
  FakeGame.keyUp(K, "T")
  tick(K, 0.4)
  for _, pick in ipairs({ "imp", "voidwalker", "succubus", "felhunter" }) do
    flickTo(K, "demons")
    toward(K, ringFor(K, pick), 80)
    FakeGame.keyUp(K, "T")
    check(lastCast(K) and lastCast(K).spell:lower():find(pick, 1, true), pick .. ": " .. tostring(lastCast(K) and lastCast(K).spell))
    tick(K, 0.4)
  end
  check(#K.blocked == 0 and #FakeGame.tainted(K) == 0, "nothing blocked, nothing of the game's touched")
end

-- ------------------------------------------------------------------ ten sets --
-- Sets takes the same switch: ten sets in a bubble, whole on the screen and clear of the pie; a flick puts one on.
do
  local sets, items, bag = {}, {}, {}
  for i = 1, 10 do
    sets[i] = { id = i, name = "Set " .. i, icon = 134952, items = { [16] = 7000 + i } }
    items[7000 + i] = "Blade " .. i
    bag[i] = { id = 7000 + i, count = 1 }
  end
  local M = mk("Mo Sets", "MAGE", MAGE, { sets = sets, items = items, bags = { [0] = bag },
    charDB = { rpVoice = { voice = "jovial" }, rpNested = "bubble" } })
  flickTo(M, "sets")
  check(M.ns.rpPieRing.isOpen() and M.ns.rpPieRing.cur.layout == "bubble", "past Sets: its bubble opens")
  tick(M, 0.3)
  check(#out(M) == 10, "ten sets in it: " .. #out(M))
  clearOfPie(M, "ten sets")
  toward(M, ringFor(M, "Set 7"), 100)
  FakeGame.keyUp(M, "T")
  check(M.equipsets and M.equipsets[#M.equipsets] == "Set 7", "toward Set 7 and let go: it goes on")
  check(#M.blocked == 0 and #FakeGame.tainted(M) == 0, "nothing blocked, nothing of the game's touched")
end
