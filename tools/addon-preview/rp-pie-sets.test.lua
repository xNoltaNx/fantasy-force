-- The RP pie's sets (RpPieSets.lua) on pretend characters (run by kos.test.ts): the character's equipment sets, by
-- flick, from the same held key. The pie gains one slice, Sets (last, after every situation); flick into it and the
-- sets open as a ring round it, marking-menu style; flick again toward one and let go: that set goes on, through the
-- game's own secure /equipset, so it works in a fight too (where the game swaps only what it allows, and the rest goes
-- on once the fight ends). One set: the slice is that set. No sets: no slice. Set talents (the character page's tie,
-- ns.ff.setTalents) switch with it when the page is there to switch them.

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

-- three sets of the Director's mage: Raid (a robe and a staff), Fire and Frost (a staff each)
local SETS = {
  { id = 4, name = "Raid", icon = 132644, items = { [5] = 2001, [16] = 2002 } },
  { id = 7, name = "Fire", icon = 135810, items = { [16] = 3001 } },
  { id = 9, name = "Frost", icon = 135846, items = { [16] = 4001 } },
}
local ITEMS = { [1001] = "Magister's Robes", [1002] = "Old Staff", [2001] = "Robe of the Archmage",
  [2002] = "Staff of Dominance", [3001] = "Fire Staff", [4001] = "Frost Staff", [5001] = "Fishing Pole" }
local function wearing() return { [5] = { 1001 }, [16] = { 1002 } } end
-- the sets' gear in the bags, where the game takes it from
local function pack()
  return { [0] = { { id = 2001, count = 1 }, { id = 2002, count = 1 }, { id = 3001, count = 1 }, { id = 4001, count = 1 },
    false, false, false, false } }
end
local function dress(c) c.opts.equipped, c.opts.bags = wearing(), pack() end
local function copySets(list)
  local out = {}
  for i, s in ipairs(list) do
    out[i] = {}
    for k, v in pairs(s) do out[i][k] = v end
  end
  return out
end

-- Each character has Ring kept for nested choices (the bubble is the default: rp-pie-bubble.test.lua has ten sets in
-- one), so the sets' ring is tested here, and Talk in one bubble off, so every situation is a slice of its own (Talk,
-- the default, is rp-pie-talk.test.lua's, with Sets beside it).
local function mk(name, extra)
  local opts = { name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpNested = "ring", rpTalk = false }, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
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
local function setsSlice(c)
  for _, b in ipairs(slices(c)) do if b.sit.sets then return b end end
  return nil
end
local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
-- the set a ring button stands for (the pie's ring part, RpPieRing.lua, shared with every fly-out), or nil
local function setOf(rb) return rb.item and rb.item.set end
-- the ring's button for a set, by its name
local function ringFor(c, name)
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do
    if setOf(rb) and setOf(rb).name == name and rb.p and rb.p > 0 then return rb end
  end
  error("no " .. name .. " in the ring", 2)
end
local function uses(c)
  local out = {}
  for _, call in ipairs(c.setCalls or {}) do if call[1] == "use" then out[#out + 1] = call[2] end end
  return out
end
local CX, CY = 720, 430
-- held at (CX, CY), flicked out past the Sets slice: the ring opens round it
local function flickToSets(c, x, y)
  x, y = x or CX, y or CY
  mouse(c, x, y)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = setsSlice(c)
  check(b, "a Sets slice in the pie")
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  -- on its way out, then past the slice: as a flick goes
  mouse(c, x + b.spot.x * 0.5, y + b.spot.y * 0.5)
  tick(c, 1 / 60)
  mouse(c, x + b.spot.x * (r + 12) / r, y + b.spot.y * (r + 12) / r)
  tick(c, 0.25)
  return b
end
-- from the ring's middle toward a set, d out
local function towardSet(c, rb, d)
  local rx, ry = c.ns.rpPieRing.ringCentre()
  mouse(c, rx + math.sin(rb.angle) * d, ry + math.cos(rb.angle) * d)
  tick(c, 0.1)
end

-- ---------------------------------------------------------------- no sets --
-- A character with no sets (or a client without them) keeps the pie exactly as it was: no Sets slice.
do
  local Z = mk("Zuljin Ashtusk")
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  check(#slices(Z) == #Z.ns.rp.list(), "no sets: a slice per situation and nothing else")
  check(not setsSlice(Z), "no Sets slice")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.3)
  check(#FakeGame.tainted(Z) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(Z), "; "))
end

-- --------------------------------------------------------- the Sets slice --
local Z = mk("Kettle Brewgut", { sets = copySets(SETS), items = ITEMS, equipped = wearing(), bags = pack() })
local W, S = Z.ns.rpWheel, Z.ns.rpPieRing
check(Z.ns.rpPieSets, "the pie's sets are loaded (RpPieSets.lua)")
check(S, "through the pie's one ring part (RpPieRing.lua)")

do
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  local list = Z.ns.rp.list()
  local all = slices(Z)
  check(#all == #list + 1, "sets: one slice more than the situations: " .. #all)
  for i, s in ipairs(list) do
    check(all[i].sit.key == s.key, "every situation keeps its place in the order: " .. s.key)
  end
  local b = all[#all]
  check(b.sit.sets and b.sit.label == "Sets", "the last slice is Sets: " .. tostring(b.sit.label))
  local x, y = centre(Z, b)
  check(near(x, CX + b.spot.x) and near(y, CY + b.spot.y), "Sets round the mouse with the rest")
  check(not S.isOpen(), "the ring stays shut until the flick reaches Sets")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.3)
end

-- ------------------------------------------- flick into Sets, flick to one --
do
  local before = #Z.chat
  local said = #(Z.said or {})
  local b = flickToSets(Z)
  check(S.isOpen(), "past the Sets slice: its ring opens")
  local rx, ry = S.ringCentre()
  check(near(rx, CX + b.spot.x) and near(ry, CY + b.spot.y), "round the Sets slice, where the flick went: "
    .. rx .. ", " .. ry)
  tick(Z, 0.3)
  local names = {}
  for _, rb in ipairs(S.buttons) do
    if rb.p > 0 then
      local set = setOf(rb)
      names[#names + 1] = set.name
      local x, y = centre(Z, rb)
      local d = math.sqrt((x - rx) ^ 2 + (y - ry) ^ 2)
      check(near(d, S.RING, 1), set.name .. " on the ring, " .. S.RING .. " out: " .. d)
      check(rb.icon:GetTexture() == set.icon, set.name .. " shows its own picture")
    end
  end
  check(table.concat(names, ",") == "Raid,Fire,Frost", "the sets, in the game's order: " .. table.concat(names, ","))
  -- marking menu: the pie behind fades while the ring is out
  for _, o in ipairs(slices(Z)) do
    if o ~= b then check(o:GetAlpha() < 0.5, o.sit.label .. " fades behind the ring: " .. o:GetAlpha()) end
  end
  -- toward Fire: it's picked, its name showing
  local fire = ringFor(Z, "Fire")
  towardSet(Z, fire, 70)
  check(fire.hover and fire.label:GetAlpha() > 0.9 and fire.label:GetText():find("Fire", 1, true),
    "toward Fire: picked, its name showing")
  for _, rb in ipairs(S.buttons) do
    if rb ~= fire and rb.p > 0 then check(not rb.hover, "only Fire picked, not " .. setOf(rb).name) end
  end
  FakeGame.keyUp(Z, "T")
  check(Z.equipsets and Z.equipsets[#Z.equipsets] == "Fire", "let go: the game's own /equipset Fire")
  local u = uses(Z)
  check(#u == 1 and u[1] == 7, "Fire goes on: " .. table.concat(u, ","))
  check(#(Z.said or {}) == said, "no RP line goes with it")
  check(not W.shown() and not S.isOpen(), "the pie and the ring close")
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
  tick(Z, 0.4)
  for _, rb in ipairs(S.buttons) do check(not shown(rb), "the ring folds away: " .. tostring(setOf(rb) and setOf(rb).name)) end
  check(Z.env.FantasyForceRpPie:GetAttribute("*type1") == nil, "the key's button casts nothing between presses")
  check(#Z.chat == before, "no chat line: the gear going on is the answer")
end

-- far past a set, or at any distance: the direction from the ring's middle picks it
do
  for _, pick in ipairs({ { "Frost", 40 }, { "Raid", 260 } }) do
    flickToSets(Z)
    local rb = ringFor(Z, pick[1])
    towardSet(Z, rb, pick[2])
    FakeGame.keyUp(Z, "T")
    local u = uses(Z)
    local want = pick[1] == "Frost" and 9 or 4
    check(u[#u] == want, "toward " .. pick[1] .. ", " .. pick[2] .. " out: " .. pick[1] .. " goes on")
    tick(Z, 0.4)
  end
end

-- let go in the ring's middle: nothing, and it closes
do
  local n = #uses(Z)
  flickToSets(Z)
  local rx, ry = S.ringCentre()
  mouse(Z, rx + 3, ry - 4)
  tick(Z, 0.1)
  for _, rb in ipairs(S.buttons) do check(not rb.hover, "in the ring's middle nothing is picked") end
  FakeGame.keyUp(Z, "T")
  check(#uses(Z) == n, "let go there: no set")
  check(not W.shown(), "and the pie closes")
  tick(Z, 0.4)
end

-- back to the pie's middle: the ring shuts and the situations come back, to flick as ever
do
  flickToSets(Z)
  check(S.isOpen(), "the ring is out")
  mouse(Z, CX + 2, CY + 1)
  tick(Z, 0.3)
  check(not S.isOpen(), "back in the pie's middle: the ring shuts")
  for _, o in ipairs(slices(Z)) do check(o:GetAlpha() > 0.9, o.sit.label .. " back in full") end
  -- out to Hello's own ring: the mage's pie with Talk off is two rings since every class's spells (18 Dec)
  local hello = sliceFor(Z, "hello")
  mouse(Z, CX + hello.spot.x, CY + hello.spot.y)
  tick(Z, 0.1)
  local n, u = #(Z.said or {}), #uses(Z)
  FakeGame.keyUp(Z, "T")
  check(#(Z.said or {}) > n, "toward Hello and let go: its line, as before")
  check(#uses(Z) == u, "and no set")
  tick(Z, 0.4)
end

-- ---------------------------------------------------- the depth you're not at --
-- The Director, 17 Dec (the sets Live, its frame 668): "more transparent on the depth you're not at". With the ring
-- out, the pie behind it sits well back: its slices (all but Sets, the ring's middle) and its own middle fade to
-- W.BACK_ALPHA and go grey, the ring in full; the pie's pick holds on Sets while the mouse is in the ring, so nothing
-- behind grows or names itself. Back to the pie's middle: they come forward again, eased over W.BACK_T (as before).
local function grey(t) return t._desaturation or (t._desaturated and 1 or 0) end
do
  check(W.BACK_ALPHA and W.BACK_ALPHA <= 0.15 and W.BACK_ALPHA >= 0.06,
    "the pie behind sits well back, yet still there: " .. tostring(W.BACK_ALPHA))
  check(W.BACK_T == 0.12, "the fade's timing as it was")
  local b = flickToSets(Z)
  tick(Z, 0.3)
  local f = W.frame
  local behind = {}
  for _, o in ipairs(slices(Z)) do
    if o ~= b then
      behind[#behind + 1] = o
      check(near(o:GetAlpha(), W.BACK_ALPHA, 0.005), o.sit.label .. " well back: " .. o:GetAlpha())
      check(grey(o.icon) > 0.99, o.sit.label .. "'s picture greyed")
      check(o.h == 0, o.sit.label .. " neither grows nor names itself")
    end
  end
  check(near(b:GetAlpha(), 1, 0.005) and grey(b.icon) == 0, "Sets, the ring's middle, in full colour: where you came from")
  for _, rb in ipairs(S.buttons) do
    if setOf(rb) then check(near(rb:GetAlpha(), 1, 0.005) and grey(rb.icon) == 0, setOf(rb).name .. ": the ring in full") end
  end
  check(f.hub:GetAlpha() <= W.BACK_ALPHA + 0.005, "the pie's middle goes back too: " .. f.hub:GetAlpha())
  check(f.hubDisc:GetAlpha() <= W.BACK_ALPHA + 0.005, "and its dark disc")
  -- round the ring, toward each set: the pie behind holds still, Sets still its pick
  for _, name in ipairs({ "Raid", "Fire", "Frost" }) do
    towardSet(Z, ringFor(Z, name), 90)
    for _, o in ipairs(behind) do
      check(not o.hover and o.h == 0, "toward " .. name .. ": " .. o.sit.label .. " behind stays quiet")
      check(near(o:GetAlpha(), W.BACK_ALPHA, 0.005), "and well back")
    end
    check(b.hover, "Sets stays the pie's pick")
  end
  -- back to the pie's middle: forward again, eased, never in one frame
  mouse(Z, CX + 2, CY + 1)
  local o = behind[1]
  local seen, last = {}, o:GetAlpha()
  for _ = 1, 12 do
    tick(Z, 1 / 60)
    local a = o:GetAlpha()
    check(a >= last - 1e-6, "coming forward, never back: " .. last .. " then " .. a)
    check(a - last < 0.5, "eased, never a jump: " .. last .. " to " .. a)
    seen[#seen + 1] = a
    last = a
  end
  local between = false
  for _, a in ipairs(seen) do if a > W.BACK_ALPHA + 0.05 and a < 0.95 then between = true end end
  check(between, "on its way between: " .. table.concat(seen, ", "))
  for _, s in ipairs(slices(Z)) do
    check(near(s:GetAlpha(), 1, 0.005) and grey(s.icon) == 0, s.sit.label .. " in full again, its colour back")
  end
  check(f.hub:GetAlpha() > 0.99, "the pie's middle back")
  -- the pie's pick follows the mouse again (out to Hello's own ring, as above)
  local hello = sliceFor(Z, "hello")
  mouse(Z, CX + hello.spot.x, CY + hello.spot.y)
  tick(Z, 0.1)
  check(hello.hover and not b.hover, "toward Hello: it's the pick again")
  mouse(Z, CX, CY)
  tick(Z, 0.1)
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  -- out again and let go over the ring's middle: the pie folds away from where it sat, nothing pops forward first
  flickToSets(Z)
  tick(Z, 0.3)
  local rx, ry = S.ringCentre()
  mouse(Z, rx, ry)
  tick(Z, 1 / 60)
  FakeGame.keyUp(Z, "T")
  tick(Z, 1 / 60)
  for _, s in ipairs(behind) do
    check(s:GetAlpha() <= W.BACK_ALPHA + 0.05, s.sit.label .. " folds away from behind, no flash forward: " .. s:GetAlpha())
  end
  tick(Z, 0.4)
  check(not W.shown(), "closed")
  -- opened again: in full from the start
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  for _, s in ipairs(slices(Z)) do check(near(s:GetAlpha(), 1, 0.005) and grey(s.icon) == 0, s.sit.label .. " in full, opened again") end
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
end

-- ---------------------------------------------------------------- in a fight --
-- Nothing of ours may change in a fight, but the game's own restricted snippets may: the same flick, the same set.
do
  -- a fight's start reaching us with the lockdown already on: our frames are left as they are
  Z.combat = true
  Z.fire("PLAYER_REGEN_DISABLED")
  check(#Z.blocked == 0, "a fight's start under lockdown: nothing blocked: " .. table.concat(Z.blocked, "; "))
  Z.combat = false
  Z.fire("PLAYER_REGEN_ENABLED")
  run(1)
  Z.setCalls = {}
  Z.equipsets = {}
  dress(Z) -- the old robe and staff on, the sets' gear in the bags
  FakeGame.enterCombat(Z)
  flickToSets(Z)
  check(S.isOpen(), "in a fight: the ring opens the same")
  towardSet(Z, ringFor(Z, "Fire"), 80)
  FakeGame.keyUp(Z, "T")
  check(Z.equipsets[1] == "Fire" and uses(Z)[1] == 7, "in a fight, toward Fire and let go: /equipset Fire, from the key")
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
  tick(Z, 0.4)
  -- Raid changes armour: the game swaps only weapons in a fight, so the rest goes on when it ends
  local chat = #Z.chat
  flickToSets(Z)
  towardSet(Z, ringFor(Z, "Raid"), 80)
  FakeGame.keyUp(Z, "T")
  check(Z.equipsets[2] == "Raid", "Raid, from the key")
  check(printed(Z, "Raid", chat) and printed(Z, "fight", chat), "one line: the rest of Raid once the fight is over")
  tick(Z, 0.4)
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
  local n = #uses(Z)
  FakeGame.leaveCombat(Z)
  run(1)
  local u = uses(Z)
  check(#u == n + 1 and u[#u] == 4, "the fight over: Raid goes on, whole: " .. table.concat(u, ","))
  check(Z.env.GetInventoryItemID("player", 5) == 2001, "its robe on now")
end

-- ------------------------------------------------------- tap: click a set --
do
  Z.setCalls = {}
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  check(W.shown(), "a tap leaves the pie open to click")
  tick(Z, 0.4)
  local b = setsSlice(Z)
  FakeGame.click(Z, b, "LeftButton")
  tick(Z, 0.4)
  check(S.isOpen(), "a click on Sets opens its ring, to click")
  local frost = ringFor(Z, "Frost")
  check(frost:IsMouseEnabled(), "its sets take the mouse")
  FakeGame.click(Z, frost, "LeftButton")
  check(uses(Z)[1] == 9, "a click on Frost: Frost goes on")
  check(not W.shown(), "and the pie closes")
  tick(Z, 0.4)
  -- in a fight a click can't equip (only the key's own button may): it says how
  FakeGame.enterCombat(Z)
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  FakeGame.click(Z, setsSlice(Z), "LeftButton")
  tick(Z, 0.4)
  local chat = #Z.chat
  FakeGame.click(Z, ringFor(Z, "Fire"), "LeftButton")
  check(#uses(Z) == 1, "in a fight a click equips nothing")
  check(printed(Z, "flick", chat), "it says how: hold the key and flick")
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
  W.close(true)
  tick(Z, 0.4)
  FakeGame.leaveCombat(Z)
  run(1)
end

-- ------------------------------------------------------ near the screen's edge --
do
  Z.setCalls = {}
  local x, y = 70, 820
  flickToSets(Z, x, y)
  check(S.isOpen(), "near the corner the slices move round; the ring still opens at Sets")
  local b = setsSlice(Z)
  local rx, ry = S.ringCentre()
  check(near(rx, x + b.spot.x) and near(ry, y + b.spot.y), "round the Sets slice where it is")
  towardSet(Z, ringFor(Z, "Frost"), 60)
  FakeGame.keyUp(Z, "T")
  check(uses(Z)[1] == 9, "Frost, from the corner")
  tick(Z, 0.4)
end

-- ------------------------------------------------------------- one set --
do
  local K = mk("Kettle Onesie", { sets = { { id = 2, name = "Raid", icon = 132644, items = { [16] = 2002 } } },
    items = ITEMS, equipped = wearing() })
  mouse(K, CX, CY)
  FakeGame.keyDown(K, "T")
  tick(K, 0.3)
  local b = setsSlice(K)
  check(b and b.sit.label == "Raid" and b.icon:GetTexture() == 132644, "one set: the slice is that set, its name and picture")
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  mouse(K, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(K, 1 / 60)
  mouse(K, CX + b.spot.x * (r + 10) / r, CY + b.spot.y * (r + 10) / r)
  tick(K, 0.1)
  FakeGame.keyUp(K, "T")
  check(K.equipsets and K.equipsets[1] == "Raid" and uses(K)[1] == 2, "flick to it and let go: Raid goes on, no ring")
  tick(K, 0.4)
end

-- ------------------------------------------------- talents tied to a set --
-- The character page ties talents to a set (ns.ff.setTalents) and switches them (ns.ff.applySetTalents): a set from
-- the pie switches them too, and its line says what the game makes of it.
do
  local ff = Z.ns.ff
  local asked = {}
  ff.setTalents = function(id) return id == 7 and { group = 2, label = "Fire 0/51/0" } or nil end
  ff.applySetTalents = function(id)
    asked[#asked + 1] = id
    if id == 7 then return "Fire 0/51/0 talents: a short cast." end
  end
  local chat = #Z.chat
  flickToSets(Z)
  local fire = ringFor(Z, "Fire")
  towardSet(Z, fire, 70)
  check(fire.label:GetText():find("talents", 1, true), "a set with talents says so under its name: "
    .. tostring(fire.label:GetText()))
  FakeGame.keyUp(Z, "T")
  check(asked[#asked] == 7, "Fire's talents switch with it")
  check(printed(Z, "Fire 0/51/0 talents", chat), "in a few words")
  tick(Z, 0.4)
  -- a set with none: nothing said
  chat = #Z.chat
  flickToSets(Z)
  towardSet(Z, ringFor(Z, "Frost"), 70)
  FakeGame.keyUp(Z, "T")
  check(asked[#asked] == 9 and #Z.chat == chat, "Frost has no talents tied: nothing to say")
  ff.setTalents, ff.applySetTalents = nil, nil
  tick(Z, 0.4)
end

-- ---------------------------------------------------- a look tied to a set --
-- The Director, 17 Dec: "let's have transmog as an option for equip sets too ... so we'd have talents, gear, mogs tied
-- to a set." The character page ties a saved outfit to a set (ns.ff.setLook) and puts it on (ns.ff.applySetLook, the
-- game's own C_TransmogOutfitInfo.ChangeToOutfit): a set from the pie puts its look on too, after its talents, and the
-- page's line says what the game makes of it (in a fight: once it's over).
do
  local ff = Z.ns.ff
  local origSetTalents, origApplySetTalents, origSetLook, origSetMacro = ff.setTalents, ff.applySetTalents, ff.setLook, ff.setMacro
  local talents = {}
  ff.setTalents = function(id) return id == 7 and { group = 2, label = "Fire 0/51/0" } or nil end
  ff.applySetTalents = function(id) talents[#talents + 1] = id end
  ff.setLook = function(id)
    if id == 7 or id == 9 then return { outfit = id * 10, name = id == 7 and "Sunfire" or "Rime", label = "look" } end
  end
  ff.setMacro = function(set)
    if set.id == 7 then return "/equipset Fire\n/click FantasyForceLookBtn_1" end
    if set.id == 9 then return "/equipset Frost\n/click FantasyForceLookBtn_2" end
    return "/equipset " .. set.name
  end
  flickToSets(Z)
  local fire, frost, raid = ringFor(Z, "Fire"), ringFor(Z, "Frost"), ringFor(Z, "Raid")
  check(fire.label:GetText() == "Fire + talents, look", "with this set, under its name: " .. tostring(fire.label:GetText()))
  check(frost.label:GetText() == "Frost + look", "a look alone: " .. tostring(frost.label:GetText()))
  check(raid.label:GetText() == "Raid", "neither: its name alone: " .. tostring(raid.label:GetText()))
  check(fire.item.macro == "/equipset Fire\n/click FantasyForceLookBtn_1", "Fire macro uses ff.setMacro with look click")
  check(frost.item.macro == "/equipset Frost\n/click FantasyForceLookBtn_2", "Frost macro uses ff.setMacro with look click")
  check(raid.item.macro == "/equipset Raid", "Raid macro has no look click")
  towardSet(Z, fire, 70)
  FakeGame.keyUp(Z, "T")
  check(talents[#talents] == 7, "Fire's talents switch with it")
  tick(Z, 0.4)
  -- Raid: nothing tied, nothing asked of it but the gear
  flickToSets(Z)
  towardSet(Z, ringFor(Z, "Raid"), 70)
  FakeGame.keyUp(Z, "T")
  -- Raid: no look tied
  tick(Z, 0.4)
  -- in a fight: the look waits, and says so in the same line as the rest
  dress(Z)
  FakeGame.enterCombat(Z)
  local chat = #Z.chat
  flickToSets(Z)
  towardSet(Z, ringFor(Z, "Frost"), 70)
  FakeGame.keyUp(Z, "T")
  check(#Z.blocked == 0, "in a fight: nothing blocked")
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
  tick(Z, 0.4)
  FakeGame.leaveCombat(Z)
  run(1)
  -- a click in the ring (the pie open to click): the look with it
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  FakeGame.click(Z, setsSlice(Z), "LeftButton")
  tick(Z, 0.4)
  local fireOverlay = Z.env.FantasyForceRpSetBtn_2
  check(fireOverlay and fireOverlay._secure == true and fireOverlay:IsShown(), "tap click lays secure overlay over Fire")
  check(fireOverlay:GetAttribute("macrotext") == "/equipset Fire\n/click FantasyForceLookBtn_1",
    "tap overlay armed with Fire + look click: " .. tostring(fireOverlay:GetAttribute("macrotext")))
  FakeGame.click(Z, fireOverlay, "LeftButton")
  check(talents[#talents] == 7, "tap overlay PostClick applies Fire's talents")
  tick(Z, 0.4)
  ff.setTalents, ff.applySetTalents, ff.setLook, ff.setMacro = origSetTalents, origApplySetTalents, origSetLook, origSetMacro
end

-- ------------------------------------------------ the game's set id 0, a spaced name --
-- The Director's own client (17 Dec): their first set has id 0 ("FishFry Normal", 134400, 0, false, 15, 12, 2, 1, 4,
-- C_EquipmentSet.GetEquipmentSetInfo's own order). An id of 0 is a set like any other, and a name with a space goes
-- whole to /equipset.
do
  local K = mk("Kettle Fishfry", { items = ITEMS, equipped = wearing(), bags = pack(),
    sets = { { id = 0, name = "FishFry Normal", icon = 134400, items = { [16] = 5001 } },
      { id = 1, name = "Raid", icon = 132644, items = { [5] = 2001, [16] = 2002 } } } })
  K.opts.bags[0][5] = { id = 5001, count = 1 }
  local KS = K.ns.rpPieRing
  local asked = {}
  K.ns.ff.applySetTalents = function(id) asked[#asked + 1] = "talents " .. tostring(id) end
  K.ns.ff.applySetLook = function(id) asked[#asked + 1] = "look " .. tostring(id) end
  flickToSets(K)
  check(KS.isOpen(), "two sets: the ring")
  local fish = ringFor(K, "FishFry Normal")
  check(setOf(fish).id == 0, "set 0 in the ring")
  towardSet(K, fish, 70)
  FakeGame.keyUp(K, "T")
  check(K.equipsets and K.equipsets[1] == "FishFry Normal", "the whole name to /equipset: " .. tostring(K.equipsets and K.equipsets[1]))
  check(uses(K)[1] == 0, "set 0 goes on: " .. table.concat(uses(K), ","))
  check(K.env.GetInventoryItemID("player", 16) == 5001, "its pole in hand")
  check(table.concat(asked, ",") == "talents 0", "its talents asked for by id 0 (look via secure macro): " .. table.concat(asked, ","))
  tick(K, 0.4)
  -- in a fight, by the game's own snippets: the same
  FakeGame.enterCombat(K)
  flickToSets(K)
  towardSet(K, ringFor(K, "FishFry Normal"), 70)
  FakeGame.keyUp(K, "T")
  check(K.equipsets[2] == "FishFry Normal", "in a fight too")
  check(#K.blocked == 0, "nothing blocked: " .. table.concat(K.blocked, "; "))
  tick(K, 0.4)
  FakeGame.leaveCombat(K)
  run(1)
  -- one set, id 0: the slice is that set
  local O = mk("Kettle Onefry", { items = ITEMS, equipped = wearing(),
    sets = { { id = 0, name = "FishFry Normal", icon = 134400, items = { [16] = 5001 } } } })
  mouse(O, CX, CY)
  FakeGame.keyDown(O, "T")
  tick(O, 0.3)
  local b = setsSlice(O)
  check(b and b.sit.label == "FishFry Normal", "one set, id 0: the slice is that set")
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  mouse(O, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(O, 1 / 60)
  mouse(O, CX + b.spot.x * (r + 10) / r, CY + b.spot.y * (r + 10) / r)
  tick(O, 0.1)
  FakeGame.keyUp(O, "T")
  check(O.equipsets and O.equipsets[1] == "FishFry Normal" and uses(O)[1] == 0, "flick to it: set 0 goes on")
  tick(O, 0.4)
end

-- ---------------------------------------------------- the sets change --
do
  local sets = Z.opts.sets
  sets[#sets + 1] = { id = 12, name = "Fishing", icon = 136245, items = { [16] = 5001 } }
  Z.fire("EQUIPMENT_SETS_CHANGED")
  flickToSets(Z)
  local fish = ringFor(Z, "Fishing")
  towardSet(Z, fish, 70)
  FakeGame.keyUp(Z, "T")
  local u = uses(Z)
  check(u[#u] == 12, "a set saved since: in the ring, and it goes on by flick")
  tick(Z, 0.4)
  -- all gone: the slice goes too
  for i = #sets, 1, -1 do sets[i] = nil end
  Z.fire("EQUIPMENT_SETS_CHANGED")
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  check(not setsSlice(Z), "no sets left: no Sets slice")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
end

check(Z.snippets > 0, "the game's restricted snippets did the picking")
check(#FakeGame.tainted(Z) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(Z), "; "))
