-- FantasyForce RP pie, rings: a slice that holds more than one thing opens them as a ring round itself, as Maya's
-- marking menus nest. Every fly-out situation is one (RpClasses.lua: the mage's Portal and its cities, a warlock's
-- Demons, a warrior's Shouts and Stances ...), and so are the pie's Sets (RpPieSets.lua: the character's equipment
-- sets) and Talk (RpPieTalk.lua: every situation that only speaks). Held key (RpPie.lua): flick out past the slice and
-- its ring opens round it, the pie set back behind it
-- (wheel.sendBack: its other slices and its middle faded well back and grey, the slice you came from in front); flick
-- on toward one and let go: it goes (a spell casts and says its line, a set goes on). Let go in the ring's middle:
-- nothing. Back to the pie's middle: the ring shuts and the pie comes forward. Let go on the slice itself, or tap the
-- key and click the slice: its ring stays open to click (out of combat a spell's click casts through RpActions' secure
-- button over it; a spell not learned yet isn't there: R.onWheel).
--
-- What the key's release runs is the game's own secure macro (/cast, /equipset) from the key's own button, so a ring
-- works in a fight too, as far as the game allows there (a spell's line goes whatever the game makes of its cast).
-- Nothing of ours may change in a fight, so the picking is the game's: restricted snippets (SecureHandlerWrapScript) on
-- our own protected frames, which may show, move and set attributes in combat. On the key's press a snippet reads the
-- mouse over the key's button (it covers the screen and takes no mouse) and lays, out from each ring's slice, a strip
-- of protected frames (its gate, mouse motion only); the mouse passing into a gate opens that ring (a snippet on its
-- OnEnter), and a frame in the pie's middle shuts it. On the release a snippet reads the direction from the ring's
-- middle, picks by angle, sets the button's macro and has the click act as our own button name (ffring), so the key's
-- other casts stay as they were. What the snippets need (each ring's macros and angles, where its slice sits) is set
-- out of combat, last at a fight's start; the drawing only reads it. Near the screen's edge the pie's slices move
-- round: out of combat our code lays the gates where the slices really are and turns a ring to stay on the screen; in
-- a fight the snippet knows only the pie's usual shape, so there a ring opens only where it falls whole on the screen
-- (each ring's reach past the pie's middle, ff-r<r>l/r/b/t): nearer the edge, let go on its slice and it opens to click.
-- Nothing of the game's is written to: our own frames, our own attributes, the game's own calls.
--
-- Two layouts of the nested level, one part (the editor's "Nested choices: Ring / Bubble", kept per character,
-- FantasyForceCharDB.rpNested; the bubble unless the character picked Ring: the Director picked Bubble, 17 Dec). Ring: the choices fan round the slice itself, as
-- above. Bubble (the Director, 17 Dec, on the warlock's Demons ring: "can we try a version that keeps [the] responses
-- to a nested bubble?"): a round bubble pops out along the slice's line from the pie's middle, clear of the whole pie,
-- a tail of beads back to its slice; its choices sit round its own middle (its own dead zone, with a glint pointing
-- the way as the pie's middle has), and none where its tail meets it, so the flick comes in picking nothing. The
-- snippets know where it is (each ring's bubble, as an offset from its slice, and the angle of its tail) and pick
-- from its middle, so flick and click are as the ring's, in a fight too. The switch is live: the snippets' picture is
-- set again at once (out of combat; else once the fight's over) and a nested level open now moves into the new one.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWheel or not ns.rpPie or not ns.rpActions or not ns.RpLines or not ns.ff
  or not ns.ffx then return end
local rp, wheel, P, A, R, x = ns.rp, ns.rpWheel, ns.rpPie, ns.rpActions, ns.RpLines, ns.ffx
local ui = ns.ff.ui
local try, print_ = ns.try, ns.print
local num, newFrame, hideTooltip = x.num, x.newFrame, x.hideTooltip
local type, ipairs, pcall, tostring, tonumber = type, ipairs, pcall, tostring, tonumber
local sin, cos, sqrt, abs, min, max, pi = math.sin, math.cos, math.sqrt, math.abs, math.min, math.max, math.pi
local atan2 = math.atan2 or math.atan
local TAU = 2 * pi

-- DEAD: the ring's middle, where nothing is picked. RING: the ring's radius (more when its buttons would touch). STEP:
-- the most angle between two, so a few sit outward from the pie; SPREAD: the most a ring fans round its slice, so five
-- or more never wrap back over the pie's middle. GATES, GATE_STEP: each gate's strip, how many frames and how far
-- apart, out from its slice. MAX: the most rings one pie holds (the class audit's 6, and Professions for every class).
-- GREY: how faint a spell not learned yet stands.
local G = { DEAD = 16, RING = 64, STEP = 72 * pi / 180, SPREAD = 220 * pi / 180, GATES = 7, GATE_STEP = 22, MAX = 8,
  GREY = 0.55, BUTTON = "ffring" }
ns.rpPieRing = G
G.kinds = {} -- what a ring can be: a fly-out's spells, the character's sets, what only speaks (Talk)
G.buttons = {} -- the ring's round buttons, made once
G.subButtons = {} -- 2nd-level sub-nest buttons (a profession's camping placeables ...), made once
G.gates = {} -- each ring's gate, made once
G.armed = {} -- the rings as the snippets know them, in order
G.cur = nil -- the ring out now: { mode = "held" or "tap", ring, slice, rx, ry, angles, layout, geo (a bubble's) }
G.sub = nil -- 2nd-level sub-nest out now: { mode, parentBtn, items, rx, ry, angles, geo, layout, leaveT }
G.subBack, G.subBackTo, G.subFront, G.SUB_GRACE = 0, 0, nil, 0.15

-- The bubble. B_DEAD: its middle, where nothing is picked; B_RING: its choices' least radius round its middle (more
-- when they'd touch); B_PAD: from a choice at its largest to the rim; B_NECK: the least room from its slice to it, for
-- its tail; B_CLEAR: kept clear round the whole pie; B_REACH: the most its tail stretches past B_NECK when it turns to
-- stay on the screen; B_LAG: its choices come out of its middle this long after it starts out of the slice. B_TEX: its
-- dark disc and thin gold rim (tools/make-rp-wheel-art.mjs), the rim's outer edge B_RIM of the way out, a soft shadow
-- past it.
G.B_DEAD, G.B_RING, G.B_PAD, G.B_NECK, G.B_CLEAR, G.B_REACH, G.B_LAG, G.B_RIM = 18, 56, 9, 36, 6, 120, 0.06, 0.97
G.B_TEX = (wheel.DISC_TEX or ""):gsub("RpDisc$", "RpBubble")
G.LAYOUTS = { "ring", "bubble" }
G.SLICE_HIT = wheel.BTN * wheel.HOVER / 2 + 6
G.TALK_INNER = {
  { key = "yes",   angle = 0 },
  { key = "laugh", angle = pi / 2 },
  { key = "no",    angle = pi },
  { key = "hello", angle = 3 * pi / 2 },
}
G.TALK_OUTER = {
  "thanks", "yw", "sorry",
  "grats", "wish", "victory", "group",
  "taunt", "fight", "death",
  "bye", "welcome", "recruit",
}

local function inCombat() return try(InCombatLockdown) and true or false end

-- The 9 crafting professions eligible for in-town set + look auto-swap (Fishing & Disenchant stay untouched).
local CRAFTING_PROFS = {
  alchemy = true, blacksmithing = true, enchanting = true, engineering = true,
  leatherworking = true, tailoring = true, smelting = true, cooking = true, firstaid = true,
}

local function isDeadBrowseProf(opt)
  if type(A.isDeadBrowseProf) == "function" then return A.isDeadBrowseProf(opt) end
  local BS = ns.btnSkin
  return type(opt) == "table" and opt.key ~= nil
    and type(BS) == "table" and type(BS.isPlayerDead) == "function" and BS.isPlayerDead() == true
    and type(BS.hasProfWindow) == "function" and BS.hasProfWindow(opt.key) == true
end

local function profItemMacro(opt)
  local ff = ns.ff
  local isCraftProf = opt and CRAFTING_PROFS[opt.key] and true or false
  local macro = A.castLine(opt)
  if isCraftProf and type(ff) == "table" and type(ff.profTownMacro) == "function" then
    local spell = A.known(opt.spell)
    local ok, pm = pcall(ff.profTownMacro, opt.key, spell)
    if ok and type(pm) == "string" and pm ~= "" then macro = pm end
  end
  return macro
end

-- The character's pick for nested choices: "bubble" (the default) or "ring".
function G.layout()
  local ok, c = pcall(rp.charDB)
  return (ok and type(c) == "table" and c.rpNested == "ring") and "ring" or "bubble"
end

-- What's drawn now: the layout the snippets were last set for (in a fight the pick waits for its end).
function G.mode() return G.armedLayout or G.layout() end

-- ------------------------------------------------------------------- kinds --

-- A kind of ring: { match(sit), items(sit) -> { item ... }, released(item) once the key let go on it (the pie closed,
-- its macro run in that same click), clicked(rb, mouse) on its button (the pie open to click), tip(rb) or none,
-- macro(item) or none: its macro read again just before the key's release (out of combat) }. An item: { label (its name
-- on the ring), icon, macro (what the key's release runs; nil: nothing), grey (not learned yet) } and the kind's own (a
-- fly-out's opt, a set, Talk's sit: RpPieTalk.lua).
function G.kind(k)
  G.kinds[#G.kinds + 1] = k
  return k
end

function G.kindOf(sit)
  if type(sit) ~= "table" then return nil end
  for _, k in ipairs(G.kinds) do
    if k.match(sit) then return k end
  end
  return nil
end

-- Whether items are enough to open a ring: a fly-out's one learned spell is (kind.lone); a single set isn't (its slice is
-- the set).
local function enough(kind, items) return #items >= ((kind and kind.lone) and 1 or 2) end

-- The rings among the pie's slices (list, in order): { at (the slice's place), sit, kind, items }, MAX at most.
function G.ringsOf(list)
  local out = {}
  for i, sit in ipairs(list or {}) do
    local k = #out < G.MAX and G.kindOf(sit)
    if k then
      local ok, items = pcall(k.items, sit)
      if ok and type(items) == "table" and #items > 0 then out[#out + 1] = { at = i, sit = sit, kind = k, items = items } end
    end
  end
  return out
end

-- -------------------------------------------------------------- the geometry --

-- The angle between two of k round a ring: STEP, less when they'd fan past SPREAD or go all the way round.
function G.stepFor(k)
  if k < 2 then return G.STEP end
  return min(TAU / k, G.STEP, G.SPREAD / (k - 1))
end

-- The ring's radius for k: RING, more when they'd touch.
function G.radius(k)
  return max(G.RING, k > 1 and (wheel.BTN + wheel.GAP) / (2 * sin(G.stepFor(k) / 2)) or 0)
end

-- Each one's angle round the ring (clockwise from straight up, as the wheel's), the ring centred on out, step apart
-- (G.stepFor's unless said).
function G.angles(k, out, step)
  step = step or G.stepFor(k)
  local a = {}
  for j = 1, k do a[j] = (out + (j - (k + 1) / 2) * step) % TAU end
  return a
end

-- The way out for k round (rx, ry) on the screen, and the step between them: out, turned the least that keeps every
-- button whole on the screen (10 degrees at a time), and off the pie's middle (cx, cy: the icon or the dead zone, when
-- given; a small pie, Talk's spells, fans near it). A slice in a screen's corner, where no turn does (five spells fan
-- 220 degrees: a slice 47 from the top of an 870 screen leaves 218), draws the fan in tighter, 5 degrees at a time,
-- never so tight its buttons touch; out itself, at its usual step, when nothing does.
function G.fit(k, out, rx, ry, cx, cy)
  local sw, sh = num(try(UIParent.GetWidth, UIParent), 1024), num(try(UIParent.GetHeight, UIParent), 768)
  local r, m = G.radius(k), wheel.BTN / 2 + wheel.MARGIN
  local off = (wheel.BTN + wheel.ICON) / 2
  local function fits(o, step)
    for _, a in ipairs(G.angles(k, o, step)) do
      local px, py = rx + sin(a) * r, ry + cos(a) * r
      if px < m or px > sw - m or py < m or py > sh - m then return false end
      if cx and (px - cx) ^ 2 + (py - cy) ^ 2 < off * off then return false end
    end
    return true
  end
  local usual = G.stepFor(k)
  local least = k > 1 and 2 * math.asin(min(1, (wheel.BTN + wheel.GAP) / (2 * r))) or usual
  local step = usual
  while true do
    for t = 0, 18 do
      for _, s in ipairs(t == 0 and { 0 } or { t, -t }) do
        if fits(out + s * pi / 18, step) then return out + s * pi / 18, step end
      end
    end
    if step <= least then break end
    step = max(least, step - pi / 36)
  end
  return out, usual
end

-- The one a direction (dx, dy) from the ring's middle picks: by its angle alone; one only: it; nil in the middle
-- (dead across, G.DEAD unless said), or toward gap (a bubble's tail, where none sits). Mirrors the release snippet's
-- own pick (G.CLICK), which is what casts.
function G.pick(angles, dx, dy, gap, dead, strictDead, innerN, midR)
  local k = #angles
  if k < 1 then return nil end
  if k == 1 and not strictDead then return 1 end
  dead = dead or G.DEAD
  local d2 = dx * dx + dy * dy
  if d2 < dead * dead then return nil end
  local a, best, pick = atan2(dx, dy), nil, nil
  local jFrom, jTo = 1, k
  if innerN and midR and innerN > 0 and innerN < k then
    if d2 <= midR * midR then jFrom, jTo = 1, innerN else jFrom, jTo = innerN + 1, k end
  end
  for j = jFrom, jTo do
    local off = abs((angles[j] - a + pi) % TAU - pi)
    if not best or off < best then best, pick = off, j end
  end
  if gap and abs((gap - a + pi) % TAU - pi) < best then return nil end
  return pick
end

-- A bubble's size for k choices: their radius round its middle (r: k evenly-spaced places round the full circle, the
-- choices never touching nor over its middle) and its own (R).
function G.bubbleSize(k)
  local big = wheel.BTN * wheel.HOVER / 2 -- a choice at its largest, half across
  local r = max(G.B_RING, G.B_DEAD + big + 4, k > 1 and (wheel.BTN + wheel.GAP) / (2 * sin(TAU / k / 2)) or 0)
  return r, r + big + G.B_PAD
end

-- Where the bubble goes, for k choices from the slice at s (its offset from the pie's middle), the pie's slices at
-- spots: out along the slice's line from the pie's middle, its tail at least B_NECK long, clear of the whole pie (every
-- slice at its largest, and B_CLEAR more). screen ({ x, y, w, h }: the pie's middle on the screen and the screen's
-- size): turned round the slice the least that keeps it whole on the screen (10 degrees at a time, its tail stretching
-- at most B_REACH to stay clear of the pie); as it falls when no turn does. Returns { x, y (its middle, from the
-- slice), R, r, dead, angles (each choice's round its middle, North-fixed clockwise from 12:00 regardless of dir),
-- tail (the angle back toward the slice/beads), gap (nil: full 360-degree circle), dir (the way out from the slice) }.
function G.bubble(k, s, spots, screen, minClear)
  local r, R = G.bubbleSize(k)
  local big = wheel.BTN * wheel.HOVER / 2
  local far = sqrt(s.x * s.x + s.y * s.y)
  for _, o in ipairs(spots or {}) do far = max(far, sqrt(o.x * o.x + o.y * o.y)) end
  local clear = max(far + big, minClear or 0) + G.B_CLEAR + R -- its middle at least this far from the pie's
  local least = big + G.B_NECK + R -- and this far from its slice's
  local d2 = s.x * s.x + s.y * s.y
  local function place(dir, noClear)
    local ux, uy = sin(dir), cos(dir)
    local along = s.x * ux + s.y * uy
    local len = noClear and least or max(least, -along + sqrt(max(0, along * along - d2 + clear * clear)))
    return ux * len, uy * len, len
  end
  local function whole(bx, by)
    if not screen then return true end
    local px, py, m = screen.x + s.x + bx, screen.y + s.y + by, wheel.MARGIN
    return px - R >= m and px + R <= screen.w - m and py - R >= m and py + R <= screen.h - m
  end
  local out = d2 > 0 and atan2(s.x, s.y) or 0
  local dir = out
  local bx, by = place(out)
  if not whole(bx, by) then
    local found = false
    for t = 1, 18 do
      for _, sg in ipairs({ t, -t }) do
        local d = out + sg * pi / 18
        local tx, ty, len = place(d)
        if len <= least + G.B_REACH and whole(tx, ty) then dir, bx, by, found = d, tx, ty, true break end
      end
      if found then break end
    end
    if not found then
      for t = 0, 18 do
        for _, sg in ipairs(t == 0 and { 0 } or { t, -t }) do
          local d = out + sg * pi / 18
          local tx, ty = place(d, true)
          if whole(tx, ty) then dir, bx, by, found = d, tx, ty, true break end
        end
        if found then break end
      end
    end
  end
  local tail = (dir + pi) % TAU
  local step, angles = k > 0 and (TAU / k) or 0, {}
  for j = 1, k do angles[j] = ((j - 1) * step) % TAU end
  return { x = bx, y = by, R = R, r = r, dead = G.B_DEAD, angles = angles, tail = tail, gap = nil, dir = dir % TAU }
end

-- Splits Talk's situations (>= 8 items) into a 2-ring concentric compass plan: inner 4 cardinal fast-flick directions
-- (North: yes, East: laugh, South: no, West: hello - keeping only those present), and outer 12-clock quadrant order
-- (thanks..recruit clockwise from 12:00 North, with any extra/custom Talk situations appended after recruit).
function G.arrangeTalk(items)
  if type(items) ~= "table" or #items < 8 then return nil end
  for _, it in ipairs(items) do
    if it and it.isTalkBucket then return nil end
  end
  local byKey = {}
  for _, it in ipairs(items) do
    local key = it and it.sit and it.sit.key
    if key and not byKey[key] then byKey[key] = it end
  end
  local used, inner, innerAngles = {}, {}, {}
  for _, slot in ipairs(G.TALK_INNER) do
    local it = byKey[slot.key]
    if it then
      inner[#inner + 1] = it
      innerAngles[#innerAngles + 1] = slot.angle
      used[it] = true
    end
  end
  if #inner == 0 then return nil end
  local outer = {}
  for _, key in ipairs(G.TALK_OUTER) do
    local it = byKey[key]
    if it and not used[it] then
      outer[#outer + 1] = it
      used[it] = true
    end
  end
  for _, it in ipairs(items) do
    if not used[it] then
      outer[#outer + 1] = it
      used[it] = true
    end
  end
  if #outer == 0 then return nil end
  local ordered = {}
  for _, it in ipairs(inner) do ordered[#ordered + 1] = it end
  for _, it in ipairs(outer) do ordered[#ordered + 1] = it end
  return { items = ordered, innerN = #inner, outerN = #outer, innerAngles = innerAngles }
end

-- 2-ring concentric bubble geometry for Talk (plan from G.arrangeTalk): inner 4 at exact cardinals, outer ring evenly
-- clockwise from 12:00 North, radial split midR = (innerR + outerR) / 2, and generous pull-off placement matching G.bubble.
function G.talkBubble(plan, s, spots, screen, minClear)
  local big = wheel.BTN * wheel.HOVER / 2
  local innerR = max(56, G.B_DEAD + big + 15)
  local outerN = plan.outerN
  local outerMin = outerN > 1 and (wheel.BTN + wheel.GAP) / (2 * sin(TAU / outerN / 2)) or 0
  local outerR = max(110, innerR + wheel.BTN + wheel.GAP + 6, outerMin)
  local midR = (innerR + outerR) * 0.5
  local R = outerR + big + G.B_PAD
  local far = sqrt(s.x * s.x + s.y * s.y)
  for _, o in ipairs(spots or {}) do far = max(far, sqrt(o.x * o.x + o.y * o.y)) end
  local clear = max(far + big, minClear or 0) + G.B_CLEAR + R
  local least = big + G.B_NECK + R
  local d2 = s.x * s.x + s.y * s.y
  local function place(dir, noClear)
    local ux, uy = sin(dir), cos(dir)
    local along = s.x * ux + s.y * uy
    local len = noClear and least or max(least, -along + sqrt(max(0, along * along - d2 + clear * clear)))
    return ux * len, uy * len, len
  end
  local function whole(bx, by)
    if not screen then return true end
    local px, py, m = screen.x + s.x + bx, screen.y + s.y + by, wheel.MARGIN
    return px - R >= m and px + R <= screen.w - m and py - R >= m and py + R <= screen.h - m
  end
  local out = d2 > 0 and atan2(s.x, s.y) or 0
  local dir = out
  local bx, by = place(out)
  if not whole(bx, by) then
    local found = false
    for t = 1, 18 do
      for _, sg in ipairs({ t, -t }) do
        local d = out + sg * pi / 18
        local tx, ty, len = place(d)
        if len <= least + G.B_REACH and whole(tx, ty) then dir, bx, by, found = d, tx, ty, true break end
      end
      if found then break end
    end
    if not found then
      for t = 0, 18 do
        for _, sg in ipairs(t == 0 and { 0 } or { t, -t }) do
          local d = out + sg * pi / 18
          local tx, ty = place(d, true)
          if whole(tx, ty) then dir, bx, by, found = d, tx, ty, true break end
        end
        if found then break end
      end
    end
  end
  local tail = (dir + pi) % TAU
  local angles, radii, rings = {}, {}, {}
  for j = 1, plan.innerN do
    angles[j] = plan.innerAngles[j]
    radii[j] = innerR
    rings[j] = 1
  end
  local step = outerN > 0 and (TAU / outerN) or 0
  for j = 1, outerN do
    local idx = plan.innerN + j
    angles[idx] = ((j - 1) * step) % TAU
    radii[idx] = outerR
    rings[idx] = 2
  end
  return { x = bx, y = by, R = R, r = outerR, innerR = innerR, outerR = outerR, midR = midR, twoRing = true,
    innerN = plan.innerN, dead = G.B_DEAD, angles = angles, radii = radii, rings = rings, tail = tail, gap = nil,
    dir = dir % TAU }
end

-- Where the pie's slices sit away from any edge (the shape the snippets know in a fight), for n slices.
function G.usualSpots(n) return wheel.layout(n, 1e4, 1e4, 2e4, 2e4) end

-- How far out from the pie's middle, past which its usual shape no longer fits on the screen (the reach).
function G.reach(spots)
  local far = 0
  for _, s in ipairs(spots) do far = max(far, sqrt(s.x * s.x + s.y * s.y)) end
  return far + wheel.BTN / 2 + wheel.MARGIN
end

-- Half the angle from slice i to its nearest neighbour: how wide its gate may be.
local function halfGap(spots, i)
  local s = spots[i]
  local a, least = atan2(s.x, s.y), pi
  for j, o in ipairs(spots) do
    if j ~= i then least = min(least, abs((atan2(o.x, o.y) - a + pi) % TAU - pi)) end
  end
  return max(least / 2, 0.05)
end

-- ------------------------------------------------------- the game's own snippets --
-- Restricted Lua (no function keyword, no braces): self, the key's button; owner, the header.

-- The key's click. Its press: the pie's middle (the mouse), and each ring's gate out from its slice when the pie's
-- usual shape fits, and that ring's own nested level with it (its reach past the pie's middle: ff-r<r>l, r, b, t).
-- Its release: the one picked from the open ring's middle (a bubble's), by angle, none in its middle (ff-dead) nor
-- toward a bubble's tail (ff-r<r>g), as our own button (ffring) running its macro (none: nothing secure, the pick only).
G.CLICK = [[
local n = self:GetAttribute("ff-rings") or 0
owner:GetFrameRef("back"):Hide()
for r = 1, n do
  owner:GetFrameRef("gate" .. r):Hide()
end
if down then
  self:SetAttribute("ff-ring", nil)
  self:SetAttribute("ff-picked", nil)
  local x, y = self:GetMousePosition()
  if n < 1 or not x then return end
  local w, h = self:GetWidth(), self:GetHeight()
  x, y = x * w, y * h
  self:SetAttribute("ff-cx", x)
  self:SetAttribute("ff-cy", y)
  local reach = self:GetAttribute("ff-reach") or 0
  if x < reach or x > w - reach or y < reach or y > h - reach then return end
  for r = 1, n do
    local p = "ff-r" .. r
    if x >= (self:GetAttribute(p .. "l") or 0) and x <= w - (self:GetAttribute(p .. "r") or 0)
      and y >= (self:GetAttribute(p .. "b") or 0) and y <= h - (self:GetAttribute(p .. "t") or 0) then
      local gate = owner:GetFrameRef("gate" .. r)
      gate:ClearAllPoints()
      gate:SetPoint("CENTER", self, "BOTTOMLEFT", x + self:GetAttribute(p .. "x"), y + self:GetAttribute(p .. "y"))
      gate:Show()
    end
  end
  return
end
local r = self:GetAttribute("ff-ring")
if not r then return end
local k = self:GetAttribute("ff-r" .. r .. "n") or 0
local x, y = self:GetMousePosition()
if k < 1 or not x then return end
local w, h = self:GetWidth(), self:GetHeight()
local mx, my = x * w, y * h
local dx = mx - self:GetAttribute("ff-rx")
local dy = my - self:GetAttribute("ff-ry")
local pick
local onProf = false
if self:GetAttribute("ff-r" .. r .. "prof") then
  local sx = (self:GetAttribute("ff-cx") or 0) + (self:GetAttribute("ff-r" .. r .. "x") or 0)
  local sy = (self:GetAttribute("ff-cy") or 0) + (self:GetAttribute("ff-r" .. r .. "y") or 0)
  local sr = self:GetAttribute("ff-slice-r") or 29
  if (mx - sx) * (mx - sx) + (my - sy) * (my - sy) <= sr * sr then
    onProf = true
  end
end
local d2 = dx * dx + dy * dy
local dead = self:GetAttribute("ff-dead") or 16
if onProf then
  pick = nil
elseif k == 1 then
  pick = 1
elseif d2 >= dead * dead then
  local a = math.atan2(dx, dy)
  local best
  local innerN = self:GetAttribute("ff-r" .. r .. "in")
  local midR = self:GetAttribute("ff-r" .. r .. "mr")
  local jFrom, jTo = 1, k
  if innerN and midR and innerN > 0 and innerN < k then
    if d2 <= midR * midR then
      jFrom, jTo = 1, innerN
    else
      jFrom, jTo = innerN + 1, k
    end
  end
  for j = jFrom, jTo do
    local off = math.abs((self:GetAttribute("ff-r" .. r .. "a" .. j) - a + math.pi) % (2 * math.pi) - math.pi)
    if not best or off < best then
      best, pick = off, j
    end
  end
  local gap = self:GetAttribute("ff-r" .. r .. "g")
  if gap and math.abs((gap - a + math.pi) % (2 * math.pi) - math.pi) < best then
    pick = nil
  end
end
self:SetAttribute("ff-picked", pick or 0)
if not pick then return end
local m = self:GetAttribute("ff-r" .. r .. "m" .. pick)
if not m then return end
self:SetAttribute("*macrotext-ffring", m)
return "ffring"
]]

-- The mouse passing into ring r's gate (r: set before it, per gate): the ring opens round the gate's middle (where its
-- slice is; a bubble's middle out from it), and the pie's middle waits to shut it.
G.ENTER = [[
local pie = owner:GetFrameRef("pie")
if pie:GetAttribute("ff-ring") then return end
local gate, back = owner:GetFrameRef("gate" .. r), owner:GetFrameRef("back")
local l, b, w, h = gate:GetRect()
if not l then return end
pie:SetAttribute("ff-rx", l + w / 2 + (pie:GetAttribute("ff-r" .. r .. "bx") or 0))
pie:SetAttribute("ff-ry", b + h / 2 + (pie:GetAttribute("ff-r" .. r .. "by") or 0))
pie:SetAttribute("ff-ring", r)
back:ClearAllPoints()
back:SetPoint("CENTER", pie, "BOTTOMLEFT", pie:GetAttribute("ff-cx"), pie:GetAttribute("ff-cy"))
back:Show()
]]

-- Back in the pie's middle: the ring shuts.
G.BACK = [[
owner:GetFrameRef("pie"):SetAttribute("ff-ring", nil)
self:Hide()
]]

-- ------------------------------------------------------------ the secure frames --

-- A frame the mouse passes into (OnEnter) whose clicks fall through to what's under it.
function G.motion(f)
  if f.SetMouseMotionEnabled then
    try(f.SetMouseMotionEnabled, f, true)
    try(f.SetMouseClickEnabled, f, false)
  else
    f:EnableMouse(true)
  end
end

-- Made once, out of combat (a fight at load: once it's over): the header and the pie's middle; the key's button
-- stretched over the screen (it still takes no mouse) so a snippet can read the mouse over it.
function G.make()
  if G.header then return G.header end
  local b = P.button or P.make()
  if not b or inCombat() then return nil end
  if type(SecureHandlerWrapScript) ~= "function" or type(SecureHandlerSetFrameRef) ~= "function" then return nil end
  local h = newFrame("Frame", "FantasyForceRpPieSecure", UIParent, "SecureHandlerBaseTemplate")
  local back = newFrame("Frame", "FantasyForceRpPieBack", UIParent, "SecureFrameTemplate")
  if not (h and back) then return nil end
  b:ClearAllPoints()
  b:SetAllPoints(UIParent)
  back:SetFrameStrata("FULLSCREEN_DIALOG")
  back:SetSize(wheel.DEAD * 2, wheel.DEAD * 2)
  back:Hide()
  G.motion(back)
  SecureHandlerSetFrameRef(h, "pie", b)
  SecureHandlerSetFrameRef(h, "back", back)
  SecureHandlerWrapScript(back, "OnEnter", h, G.BACK)
  SecureHandlerWrapScript(b, "OnClick", h, G.CLICK)
  b:SetAttribute("*type-" .. G.BUTTON, "macro")
  b:SetAttribute("ff-dead", G.DEAD)
  G.header, G.back = h, back
  G.arm()
  return h
end

-- Ring r's gate: a frame at its slice and its strip of frames out from it, each opening ring r as the mouse passes
-- in. Made once each, out of combat.
function G.gate(r)
  local g = G.gates[r]
  if g then return g end
  if inCombat() or not G.header then return nil end
  g = newFrame("Frame", "FantasyForceRpPieGate" .. r, UIParent, "SecureFrameTemplate")
  if not g then return nil end
  g:SetFrameStrata("FULLSCREEN_DIALOG")
  g:SetSize(2, 2)
  g:Hide()
  g.tiles = {}
  local enter = "local r = " .. r .. "\n" .. G.ENTER
  for i = 1, G.GATES do
    local t = newFrame("Frame", "FantasyForceRpPieGate" .. r .. "_" .. i, g, "SecureFrameTemplate")
    if not t then return nil end
    G.motion(t)
    g.tiles[i] = t
    SecureHandlerWrapScript(t, "OnEnter", G.header, enter)
  end
  SecureHandlerSetFrameRef(G.header, "gate" .. r, g)
  G.gates[r] = g
  return g
end

-- A gate's strip out along (ux, uy) from its slice (dist out), each frame as wide as the gap to the slice's neighbours
-- allows there, and never narrower than the step between them, so the strip has no holes; none reaching in past the
-- slice's own inner edge, so the flick reaches the slice before its nested level opens (a small pie's wide gaps, Talk's
-- and the spells', would open it just past the dead zone).
function G.layGate(g, ux, uy, dist, half)
  for i, t in ipairs(g.tiles) do
    local along = (i - 1) * G.GATE_STEP
    local d = dist + along
    local side = max(G.GATE_STEP / 2 + 1, min(40, along + wheel.BTN / 2,
      d * math.tan(half) * 0.8 / max(abs(ux) + abs(uy), 1)))
    t:ClearAllPoints()
    t:SetPoint("CENTER", g, "CENTER", ux * along, uy * along)
    t:SetSize(side * 2, side * 2)
  end
end

local function hideGates()
  for _, g in ipairs(G.gates) do if g:IsShown() then g:Hide() end end
end

-- How far past the pie's middle a ring reaches, each way (left, right, down, up), as it falls round its slice at s: its
-- bubble whole, or its buttons at their largest; never less than the pie's own reach. What the press's snippet checks
-- before it lays the ring's gate (G.CLICK), so in a fight no nested level opens off the screen.
function G.extent(ring, s, reach)
  local m, big = wheel.MARGIN, wheel.BTN * wheel.HOVER / 2
  local l, r, b, t = reach, reach, reach, reach
  local function take(x, y, half)
    l, r = max(l, half - x + m), max(r, x + half + m)
    b, t = max(b, half - y + m), max(t, y + half + m)
  end
  if ring.geo then
    take(s.x + ring.geo.x, s.y + ring.geo.y, ring.geo.R)
  else
    local rad = G.radius(#ring.items)
    for _, a in ipairs(ring.angles) do take(s.x + sin(a) * rad, s.y + cos(a) * rad, big) end
  end
  return l, r, b, t
end

-- What the snippets need, out of combat (else once the fight's over; last at a fight's start): each ring's macros and
-- angles and where its slice sits (and its bubble, in that layout), for the pie's usual shape. live (the pie open at
-- the mouse, its key held): for where its slices really are, each ring (bubble) turned to stay on the screen, and the
-- gates placed there.
function G.arm(live)
  local b = P.button
  if not b or not G.header then return end
  if inCombat() then G.dirty = true return end
  G.dirty = false
  live = live or (wheel.isOpen and wheel.held and wheel.at) and true or false
  local layout = G.layout()
  G.armedLayout = layout
  -- Talk in one bubble or not (RpPieTalk.lua): the pie's slices as the snippets know them, kept through a fight
  local talk = ns.rpPieTalk
  if talk then
    G.armedTalk = talk.on()
    if talk.bucketsOn then G.armedTalkBuckets = talk.bucketsOn() end
  end
  local list, spots, usual, cx, cy
  if live then
    list, spots = {}, {}
    for i = 1, #(wheel.list or {}) do list[i], spots[i] = wheel.list[i], wheel.slices[i].spot end
    usual, cx, cy = G.usualSpots(#list), wheel.at.x, wheel.at.y
  else
    list = wheel.items(true)
    spots = G.usualSpots(#list)
    usual = spots
  end
  local screen = live and { x = cx, y = cy, w = num(try(UIParent.GetWidth, UIParent), 1024),
    h = num(try(UIParent.GetHeight, UIParent), 768) } or nil
  -- what the last arming set
  for r, old in ipairs(G.armed) do
    for j = 1, #old.items do
      b:SetAttribute("ff-r" .. r .. "a" .. j, nil)
      b:SetAttribute("ff-r" .. r .. "m" .. j, nil)
    end
    for _, k in ipairs({ "n", "bx", "by", "g", "l", "r", "b", "t", "in", "mr", "prof" }) do b:SetAttribute("ff-r" .. r .. k, nil) end
  end
  b:SetAttribute("ff-dead", layout == "bubble" and G.B_DEAD or G.DEAD)
  b:SetAttribute("ff-slice-r", G.SLICE_HIT)
  local reach = G.reach(usual)
  local armed = {}
  for r, ring in ipairs(G.ringsOf(list)) do
    local g = G.gate(r)
    if not g then break end
    local s = spots[ring.at]
    local d = sqrt(s.x * s.x + s.y * s.y)
    if layout == "bubble" then
      local plan = ring.sit and ring.sit.talk and G.arrangeTalk(ring.items) or nil
      if plan then
        ring.items = plan.items
        ring.geo = G.talkBubble(plan, s, spots, screen)
      else
        ring.geo = G.bubble(#ring.items, s, spots, screen)
      end
      ring.spot, ring.angles = s, ring.geo.angles
      b:SetAttribute("ff-r" .. r .. "bx", ring.geo.x)
      b:SetAttribute("ff-r" .. r .. "by", ring.geo.y)
      b:SetAttribute("ff-r" .. r .. "g", ring.geo.gap)
      b:SetAttribute("ff-r" .. r .. "in", ring.geo.twoRing and ring.geo.innerN or nil)
      b:SetAttribute("ff-r" .. r .. "mr", ring.geo.twoRing and ring.geo.midR or nil)
    else
      local out, step = atan2(s.x, s.y), nil
      if live then out, step = G.fit(#ring.items, out, cx + s.x, cy + s.y, cx, cy) end
      ring.spot, ring.angles = s, G.angles(#ring.items, out, step)
    end
    b:SetAttribute("ff-r" .. r .. "n", #ring.items)
    b:SetAttribute("ff-r" .. r .. "prof", (ring.sit and ring.sit.key == "professions") and 1 or nil)
    b:SetAttribute("ff-r" .. r .. "x", s.x)
    b:SetAttribute("ff-r" .. r .. "y", s.y)
    local el, er, eb, et = G.extent(ring, s, reach)
    b:SetAttribute("ff-r" .. r .. "l", el)
    b:SetAttribute("ff-r" .. r .. "r", er)
    b:SetAttribute("ff-r" .. r .. "b", eb)
    b:SetAttribute("ff-r" .. r .. "t", et)
    for j, item in ipairs(ring.items) do
      b:SetAttribute("ff-r" .. r .. "a" .. j, ring.angles[j])
      b:SetAttribute("ff-r" .. r .. "m" .. j, item.macro)
    end
    G.layGate(g, d > 0 and s.x / d or 0, d > 0 and s.y / d or 1, d, halfGap(spots, ring.at))
    if live then
      g:ClearAllPoints()
      g:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx + s.x, cy + s.y)
      g:Show()
    end
    armed[r] = ring
  end
  for r = #armed + 1, #G.gates do
    if G.gates[r]:IsShown() then G.gates[r]:Hide() end
  end
  G.armed = armed
  b:SetAttribute("ff-rings", #armed)
  b:SetAttribute("ff-reach", reach)
end

-- Live rebuild hook when equipment sets, profession tags, or tied transmog looks change out of combat (no /reload).
function G.refresh()
  if inCombat() then
    G.dirty = true
    return
  end
  if G.header and not (wheel.isOpen and wheel.held) then G.arm() end
  local c = G.cur
  local kind = c and c.mode == "tap" and c.slice and G.kindOf(c.slice.sit) or nil
  if kind then
    local ok, items = pcall(kind.items, c.slice.sit)
    if ok and type(items) == "table" then
      if not enough(kind, items) then
        G.fold(true)
      elseif #items == #c.angles then
        for j, item in ipairs(items) do
          local rb = G.buttons[j]
          if rb then
            rb.item = item
            rb.opt, rb.sit, rb.known = item.opt, item.opt or item.sit or (item.isTalkBucket and item or nil), not item.grey
            rb.label:SetText(item.label)
            rb.subItems = G.subItemsOf(item)
            G.placeSubPip(rb)
          end
        end
        local sub = G.sub
        if sub and sub.mode == "tap" and sub.parentBtn then
          if sub.isTalk then
            local subItems = sub.parentBtn.subItems
            if type(subItems) == "table" and #subItems > 0 then
              G.openSub("tap", sub.parentBtn, subItems, true)
            else
              G.foldSub(true)
            end
          elseif sub.parentBtn.opt and sub.parentBtn.opt.isTrade then
            local subItems = sub.parentBtn.subItems
            if type(subItems) == "table" and #subItems == #sub.items then
              sub.items = subItems
              for j, kit in ipairs(subItems) do
                local sb = G.subButtons[j]
                if sb then
                  sb.item, sb.opt = kit, kit
                  sb.sit = { label = kit.label, tip = kit.tip or G.campingTipLines, kit = kit,
                    tradeProf = kit.tradeProf, isLedger = kit.isLedger, isMageServices = kit.isMageServices }
                end
              end
            end
          end
        end
        pcall(rp.wheelStep, 0)
        local b, tt = wheel.tipped, GameTooltip
        if b and tt and b.sit and try(tt.IsOwned, tt, b) then pcall(wheel.tip, b) end
      else
        G.open("tap")
      end
    end
  end
end

-- ------------------------------------------------------------- with the pie --

-- The key going down opened the pie: out of combat the gates go where the slices really are (near an edge they move
-- round); in a fight the snippet has placed them already, for the usual shape.
function G.pressed()
  G.tapSlice = nil
  if not G.header or inCombat() then return end
  if not (wheel.isOpen and wheel.held and wheel.at) then return hideGates() end
  G.arm(true)
end

-- The key's press closed the pie (it was open): no ring this time.
function G.cancelled()
  if not inCombat() then hideGates() end
end

-- While the key is held: the ring that's out (the game's snippets say, on the key's button), its place, or nil.
function G.heldRing()
  local b = P.button
  if not (wheel.isOpen and wheel.held and b) then return nil end
  local r = tonumber(b:GetAttribute("ff-ring"))
  return (r and G.armed[r]) and r or nil
end
function G.held() return G.heldRing() ~= nil end

-- Just before the key's release with a ring out (RpPie.lua's PreClick), out of combat: each long buff or resurrection
-- in it set on whoever needs it now (RpActions' pickFor, RpBuffs.lua), for the release's snippet to run if it picks
-- it (nothing when nobody needs it); the pick kept on its item for its line. In a fight the armed macros stay.
-- Sends a Trade Ad from the pie, ensuring wheel.close() runs AFTER any direct SendChatMessage attempt and BEFORE
-- ChatFrame_OpenChat (so Escape override bindings never spend the hardware event nor stay active while chat opens).
-- Shift toggles Trade <-> Yell; Alt previews in chat.
local function sendTradeAd(prof)
  local closed = false
  local function closeOnce()
    if not closed then
      closed = true
      wheel.close()
    end
  end
  local TA = ns.rpTradeAd
  if TA then
    local defaultYell = type(TA.isYell) == "function" and TA.isYell(prof) or false
    local wantYell = (defaultYell ~= (rp.shift() and true or false))
    pcall(TA.send, prof, rp.alt(), { beforeChat = closeOnce, yell = wantYell })
  end
  closeOnce()
end

-- Whether an item of Talk's opens a tavern table (Gamble, Liar's Dice) instead of speaking (RpPieTalk.lua).
function G.opensTable(item)
  local T = ns.rpPieTalk
  return T ~= nil and T.isTable(item)
end

function G.preRelease()
  G.subRelease = nil
  if G.sub then
    local isTalk = G.sub.isTalk and true or false
    if not isTalk and inCombat() then return end
    local idx = G.subPicked()
    local item = idx and G.sub.items[idx] or nil
    -- 2nd-level Talk sub-bubble: speak FIRST inside PreClick BEFORE any SetAttribute("ff-ring", nil) / P.setCast(nil)
    -- or SecureHandlerWrapScript("OnClick"), so WoW 12.0 open-world EMOTE/SAY never hits UNKNOWN().
    local preSpoke = false
    if isTalk and item and item.sit and not G.opensTable(item) then
      preSpoke = true
      P.ownMods(P.key())
      rp._sendVia = "pie-sub-talk"
      local okSend, said = pcall(rp.send, item.sit.key, nil, rp.shift(), rp.alt())
      rp._sendVia = nil
      P.ownMods(nil)
      if okSend and said then print_(said) end
    end
    G.subRelease = { item = item, isTalk = isTalk, preSpoke = preSpoke }
    if not inCombat() then
      local b = P.button
      if b and b:GetAttribute("ff-ring") ~= nil then b:SetAttribute("ff-ring", nil) end
      if item and (item.isLedger or isTalk) then
        if b and b.castText ~= nil then P.setCast(nil) end
      else
        if item and (item.profSwap or item.tradeProf)
          and type(ns.ff) == "table" and type(ns.ff.recordCombatState) == "function" then
          pcall(ns.ff.recordCombatState)
        end
        P.setCast(item and item.macro or nil)
      end
    end
    return
  end
  local r = G.heldRing()
  local ring = r and G.armed[r]
  if not ring then return end
  local b, fight = P.button, inCombat()
  local isProfRing = ring.sit and ring.sit.key == "professions" and true or false
  if isProfRing and not fight
    and type(ns.ff) == "table" and type(ns.ff.recordCombatState) == "function" then
    pcall(ns.ff.recordCombatState)
  end
  local again = not fight and ring.kind and ring.kind.macro or nil
  local pendingAttrs = {}
  for j, item in ipairs(ring.items) do
    item.randomOpt = nil
    if again then
      local prevM = item.macro
      local ok, m = pcall(again, item)
      item.macro = ok and m or nil
      if item.macro ~= prevM then pendingAttrs[#pendingAttrs + 1] = { j, item.macro } end
    end
    if isProfRing and not fight and item.opt and not item.grey
      and ns.btnSkin and ns.btnSkin.hasProfWindow and ns.btnSkin.hasProfWindow(item.opt.key) then
      if isDeadBrowseProf(item.opt) then
        item.macro = nil
        item.profSwap = nil
        pendingAttrs[#pendingAttrs + 1] = { j, nil }
      elseif item.macro == nil then
        local m = profItemMacro(item.opt)
        item.macro = m
        item.profSwap = (CRAFTING_PROFS[item.opt.key] and m ~= nil) or nil
        pendingAttrs[#pendingAttrs + 1] = { j, m }
      end
    end
    item.pick = nil
    item._preSpoke = nil
    local pick = not fight and item.opt and not item.grey and A.pickFor(item.opt) or nil
    if pick then
      item.pick = pick
      pendingAttrs[#pendingAttrs + 1] = { j, pick.line }
    end
    -- before its cast runs: out of mana, or anything else that stops it (B.castConfirmed)
    local checkOpt = item.randomOpt or item.opt
    local B = checkOpt and not item.grey and ns.rpBuffs or nil
    item.oom = B and B.lacksMana(checkOpt, pick) or false
    item.blocked = B and B.cannotCast(checkOpt) or false
  end
  -- 1st-level pure-Talk ring (Yes/No/Flight or flat Talk items): speak FIRST inside PreClick BEFORE
  -- SecureHandlerWrapScript("OnClick") runs SetAttribute("ff-picked", ...), keeping open-world SAY/EMOTE taint-free.
  if ring.sit and ring.sit.talk then
    local talk = ns.rpPieTalk
    local nowT = type(ns.now) == "function" and ns.now() or num(try(GetTime), 0)
    local held = nowT - num(P.t0, 0)
    if not (talk and talk.onTalk and talk.onTalk(held)) then
      local mx, my = wheel.cursor()
      local c = G.cur
      local sx, sy
      if c and c.slice then
        sx, sy = c.slice:GetCenter()
      elseif wheel.at and ring.spot then
        sx, sy = wheel.at.x + ring.spot.x, wheel.at.y + ring.spot.y
      end
      local rx = (c and c.rx) or num(b and b:GetAttribute("ff-rx"), 0)
      local ry = (c and c.ry) or num(b and b:GetAttribute("ff-ry"), 0)
      local dead = (c and c.geo and c.geo.dead) or num(b and b:GetAttribute("ff-dead"), G.B_DEAD)
      local inDead = (mx - rx) ^ 2 + (my - ry) ^ 2 <= dead * dead
      local onTalkSlice = sx and sy and not inDead and (mx - sx) ^ 2 + (my - sy) ^ 2 <= G.SLICE_HIT * G.SLICE_HIT
      if not onTalkSlice then
        local k = #ring.items
        local gap = ring.geo and ring.geo.gap or nil
        local innerN = ring.geo and ring.geo.twoRing and ring.geo.innerN or nil
        local midR = ring.geo and ring.geo.twoRing and ring.geo.midR or nil
        local pickIdx = (k == 1) and 1 or G.pick(ring.angles, mx - rx, my - ry, gap, dead, false, innerN, midR)
        local picked = pickIdx and ring.items[pickIdx] or nil
        if picked and picked.sit and not picked.isTalkBucket and not G.opensTable(picked) then
          picked._preSpoke = true
          P.ownMods(P.key())
          rp._sendVia = "pie-ring-talkitem"
          local okSend, said = pcall(rp.send, picked.sit.key, nil, rp.shift(), rp.alt())
          rp._sendVia = nil
          P.ownMods(nil)
          if okSend and said then print_(said) end
        end
      end
    end
  end
  -- Nested flyout spells (Teleports, Portals, Conjure, Armor, Demons, Stones, Cursor-targets, etc.):
  -- speak FIRST inside PreClick BEFORE any SetAttribute or SecureHandlerWrapScript("OnClick") / /cast,
  -- preventing WoW 12.0 open-world UNKNOWN() chat blocks in PostClick.
  if not fight and ring.kind == G.FLYOUT then
    local mx, my = wheel.cursor()
    local rx = num(b:GetAttribute("ff-rx"), 0)
    local ry = num(b:GetAttribute("ff-ry"), 0)
    local onProf = false
    if b:GetAttribute("ff-r" .. r .. "prof") then
      local sx = num(b:GetAttribute("ff-cx"), 0) + num(b:GetAttribute("ff-r" .. r .. "x"), 0)
      local sy = num(b:GetAttribute("ff-cy"), 0) + num(b:GetAttribute("ff-r" .. r .. "y"), 0)
      local sr = num(b:GetAttribute("ff-slice-r"), G.SLICE_HIT)
      if (mx - sx) * (mx - sx) + (my - sy) * (my - sy) <= sr * sr then onProf = true end
    end
    if not onProf then
      local k = #ring.items
      local dead = num(b:GetAttribute("ff-dead"), G.DEAD)
      local gap = ring.geo and ring.geo.gap or nil
      local innerN = ring.geo and ring.geo.twoRing and ring.geo.innerN or nil
      local midR = ring.geo and ring.geo.twoRing and ring.geo.midR or nil
      local pickIdx = (k == 1) and 1 or G.pick(ring.angles, mx - rx, my - ry, gap, dead, false, innerN, midR)
      local picked = pickIdx and ring.items[pickIdx] or nil
      local B = ns.rpBuffs
      local busy = B and B.isBusyNow and B.isBusyNow() or false
      local speakOpt = picked and (picked.randomOpt or picked.opt) or nil
      local canPre = speakOpt
        and ((B and B.canPreSpeak and B.canPreSpeak(speakOpt, picked.pick))
          or (A.isCursorTarget and A.isCursorTarget(speakOpt)))
      if picked and speakOpt and not picked.grey and not speakOpt.silent
        and not picked.oom and not picked.blocked and not busy
        and not (picked.pick and picked.pick.why)
        and (picked.pick and picked.pick.line or picked.macro) ~= nil
        and not (speakOpt.townOnly and not A.inTown() and not rp.force())
        and canPre then
        picked._preSpoke = true
        P.ownMods(P.key())
        local was = rp.castOn
        rp.castOn = picked.pick
        rp._sendVia = "pie-ring-flyout-pre"
        local okSend, said = pcall(rp.send, speakOpt.key, nil, rp.shift(), rp.alt(), true)
        rp._sendVia = nil
        rp.castOn = was
        P.ownMods(nil)
        if okSend and said then print_(said) end
      end
    end
  end
  for _, pa in ipairs(pendingAttrs) do
    b:SetAttribute("ff-r" .. r .. "m" .. pa[1], pa[2])
  end
end

-- The release with a ring out: the snippet's pick ran its macro in this same click; the kind says the rest (a spell's
-- line, a set's talents and look), then the pie closes. The line goes first: on the controller interface (always in
-- Forever) closing the pie changes our Escape binding, and the game then blocks a /say sent after it in the same key
-- (the Director, build 14: a portal's line, "the game blocked that line (UNKNOWN())"; the picker had the same, 17 Dec).
function G.released(sent)
  if G.subRelease then
    local item = G.subRelease.item
    local isTalk = G.subRelease.isTalk
    local preSpoke = G.subRelease.preSpoke
    G.subRelease = nil
    if isTalk then
      if G.opensTable(item) then
        ns.rpPieTalk.openTable(item)
      elseif not preSpoke and item and item.sit then
        rp._sendVia = "pie-sub-talk"
        local okSend, said = pcall(rp.send, item.sit.key, nil, rp.shift(), rp.alt())
        rp._sendVia = nil
        if okSend and said then print_(said) end
      end
      wheel.close()
      return
    end
    if item and item.isLedger and ns.rpTradeAd then
      wheel.close()
      pcall(ns.rpTradeAd.openLedger)
      return
    end
    if item and item.tradeProf and ns.rpTradeAd then
      sendTradeAd(item.tradeProf)
      return
    end
    wheel.close()
    return
  end
  local b = P.button
  local r = b and tonumber(b:GetAttribute("ff-ring"))
  local j = b and tonumber(b:GetAttribute("ff-picked"))
  local ring = r and G.armed[r]
  local item = ring and j and j > 0 and ring.items[j] or nil
  -- Releasing T while cursor is back on the Level-0 Talk speech-bubble slice (and outside Talk bubble's deadzone):
  -- NEVER fire the 6-o'clock Talk item (prevents accidental Flight / UNKNOWN()); open RP Voice Settings + Talk toggles!
  if ring and ring.sit and ring.sit.talk then
    local mx, my = wheel.cursor()
    local c = G.cur
    local sx, sy
    if c and c.slice then
      sx, sy = c.slice:GetCenter()
    elseif wheel.at and ring.spot then
      sx, sy = wheel.at.x + ring.spot.x, wheel.at.y + ring.spot.y
    end
    local rx = (c and c.rx) or num(b and b:GetAttribute("ff-rx"), 0)
    local ry = (c and c.ry) or num(b and b:GetAttribute("ff-ry"), 0)
    local dead = (c and c.geo and c.geo.dead) or G.B_DEAD
    local inDead = (mx - rx) ^ 2 + (my - ry) ^ 2 <= dead * dead
    if sx and sy and not inDead and (mx - sx) ^ 2 + (my - sy) ^ 2 <= G.SLICE_HIT * G.SLICE_HIT then
      wheel.close()
      if ns.rpPieTalk and ns.rpPieTalk.openVoiceMenu then pcall(ns.rpPieTalk.openVoiceMenu) end
      return
    end
  end
  if item then
    local ok, closed = pcall(ring.kind.released, item, sent)
    if ok and closed == true then return end
  elseif ring and ring.sit and ring.sit.key == "professions" then
    local mx, my = wheel.cursor()
    local c = G.cur
    local sx, sy
    if c and c.slice then
      sx, sy = c.slice:GetCenter()
    elseif wheel.at and ring.spot then
      sx, sy = wheel.at.x + ring.spot.x, wheel.at.y + ring.spot.y
    end
    local rx = (c and c.rx) or num(b and b:GetAttribute("ff-rx"), 0)
    local ry = (c and c.ry) or num(b and b:GetAttribute("ff-ry"), 0)
    local inDead = (mx - rx) ^ 2 + (my - ry) ^ 2 <= G.B_DEAD * G.B_DEAD
    if sx and sy and not inDead and (mx - sx) ^ 2 + (my - sy) ^ 2 <= G.SLICE_HIT * G.SLICE_HIT then
      wheel.close()
      A.openProfessions()
      return
    end
  end
  wheel.close()
end

-- Hovering a slice in tap-T / icon wheel mode: Professions auto-opens its bubble on hover (staying open while moving
-- into the bubble or its Cooking/Trade sub-bubble); hovering another main-pie slice folds a hover-opened bubble.
function G.onSliceEnter(b)
  if not (wheel.isOpen and not wheel.held and b and b.sit) then return end
  if b.sit.key == "professions" then
    G.tapSlice = b
    G.hoverOpened = true
  elseif G.hoverOpened and G.tapSlice ~= b then
    G.tapSlice = nil
    G.hoverOpened = false
  end
end

-- A ring's slice clicked (the pie open to click): Professions closes the wheel and opens WoW's Professions Book (K);
-- any other ring opens its choices to click, or folds back on a second click.
function G.sliceClick(b)
  if b and b.sit and b.sit.key == "professions" then
    wheel.close()
    A.openProfessions()
    return
  end
  G.hoverOpened = false
  if G.tapSlice == b then
    G.tapSlice = nil
  else
    G.tapSlice = b
  end
end

-- ------------------------------------------------------------------ the ring --

function G.isOpen() return G.cur ~= nil end

-- The ring's middle on the screen.
function G.ringCentre()
  local c = G.cur
  if c then return c.rx, c.ry end
  return 0, 0
end

-- Vertical span (minY, maxY relative to wheel.frame center at screen cy) covering any open nested ring/bubble and
-- 2nd-level sub-nest, including button radii and outward label overhang. Returns nil when none is open.
function G.tipBounds(cy)
  local pad = wheel.BTN / 2 + (wheel.TIP_LABEL_PAD or 26)
  local lo, hi
  local function expand(y0, y1)
    if not lo or y0 < lo then lo = y0 end
    if not hi or y1 > hi then hi = y1 end
  end
  local c = G.cur or G.ring
  if c then
    local oy = num(c.ry, cy) - cy
    if c.geo and num(c.geo.R, 0) > 0 then
      expand(oy - c.geo.R, oy + c.geo.R)
    end
    local sawBtn = false
    for _, rb in ipairs(G.buttons) do
      if rb.item and rb.spot then
        sawBtn = true
        expand(rb.spot.y - pad, rb.spot.y + pad)
      end
    end
    if not sawBtn and type(c.angles) == "table" and #c.angles > 0 then
      local r = (c.geo and c.geo.r) or G.radius(#c.angles)
      for _, a in ipairs(c.angles) do
        local py = oy + cos(a) * r
        expand(py - pad, py + pad)
      end
    end
  end
  local sub = G.sub
  if sub then
    local soy = num(sub.ry, cy) - cy
    if sub.geo and num(sub.geo.R, 0) > 0 then
      expand(soy - sub.geo.R, soy + sub.geo.R)
    end
    local sawSub = false
    for _, sb in ipairs(G.subButtons) do
      if sb.item and sb.spot then
        sawSub = true
        expand(sb.spot.y - pad, sb.spot.y + pad)
      end
    end
    if not sawSub and type(sub.angles) == "table" and #sub.angles > 0 then
      local r = (sub.geo and sub.geo.r) or G.radius(#sub.angles)
      for _, a in ipairs(sub.angles) do
        local py = soy + cos(a) * r
        expand(py - pad, py + pad)
      end
    end
  end
  return lo, hi
end

-- The pie's button for a ring's situation, or nil.
local function sliceOf(sit)
  for i = 1, #(wheel.list or {}) do
    local b = wheel.slices[i]
    if b and b.sit and (b.sit == sit or b.sit.key == sit.key) then return b end
  end
  return nil
end

-- A ring button: the wheel's round look, its name beside it when picked.
function G.button(j)
  local rb = G.buttons[j]
  if rb then return rb end
  rb = newFrame("Button", nil, wheel.frame)
  if not rb then return nil end
  wheel.roundButton(rb, R.ICON_DIR .. R.ICON_NONE, wheel.ICON_FRAC, wheel.CROP)
  wheel.addCount(rb)
  try(rb.RegisterForClicks, rb, "LeftButtonUp", "RightButtonUp")
  try(rb.SetHitRectInsets, rb, -4, -4, -4, -4)
  try(rb.SetFrameLevel, rb, num(try(wheel.frame.GetFrameLevel, wheel.frame), 10) + 12)
  rb.p, rb.h, rb.delay = 0, 0, 0
  rb.ffPieTip = true
  rb.label = rb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  rb.plate = rb:CreateTexture(nil, "BORDER")
  rb.plate:SetColorTexture(0, 0, 0, 1)
  rb.plate:SetPoint("TOPLEFT", rb.label, "TOPLEFT", -5, 3)
  rb.plate:SetPoint("BOTTOMRIGHT", rb.label, "BOTTOMRIGHT", 5, -3)
  rb.label:SetAlpha(0)
  rb.plate:SetAlpha(0)
  rb.label:Hide()
  rb.plate:Hide()
  local pip = newFrame("Frame", nil, rb)
  if pip then
    pip:EnableMouse(false)
    pip:SetSize(9, 9)
    pip.disc = pip:CreateTexture(nil, "BACKGROUND")
    pip.disc:SetAllPoints(pip)
    wheel.smoothTex(pip.disc, wheel.DISC_TEX)
    try(pip.disc.SetVertexColor, pip.disc, 0.08, 0.06, 0.04, 1)
    pip.ring = pip:CreateTexture(nil, "OVERLAY")
    pip.ring:SetAllPoints(pip)
    wheel.smoothTex(pip.ring, wheel.RING_TEX)
    pip:Hide()
    rb.subPip = pip
  end
  rb:SetScript("OnClick", function(self, mouse) pcall(G.click, self, mouse) end)
  rb:SetScript("OnEnter", function(self)
    self.hover = true
    if G.cur and G.cur.mode == "tap" then
      local canSub = self.subItems and #self.subItems > 0
        and ((self.item and self.item.isTalkBucket) or not inCombat())
      if canSub then
        pcall(G.openSub, "tap", self, self.subItems)
      elseif G.sub and G.sub.parentBtn ~= self then
        pcall(G.foldSub)
      end
      pcall(wheel.syncHoverPill)
      if self.kind and self.kind.tip then pcall(self.kind.tip, self) end
    else
      pcall(wheel.syncHoverPill)
    end
  end)
  rb:SetScript("OnLeave", function(self) self.hover = false if wheel.tipped == self then wheel.tipped = nil end hideTooltip() pcall(wheel.syncHoverPill) end)
  rb:SetScript("OnMouseDown", function(self)
    self.pressed = true
    if self.item and self.item.profSwap and not inCombat()
      and type(ns.ff) == "table" and type(ns.ff.recordCombatState) == "function" then
      pcall(ns.ff.recordCombatState)
    end
  end)
  rb:SetScript("OnMouseUp", function(self) self.pressed = false end)
  rb:EnableMouse(false)
  rb:Hide()
  G.buttons[j] = rb
  return rb
end

-- A ring button clicked (the pie open to click): its kind's click.
function G.click(rb, mouse)
  if rb.item and rb.kind and G.cur and G.cur.mode == "tap" then return rb.kind.clicked(rb, mouse) end
end

-- A bubble's choice's name: on the side its place round the bubble's middle faces, never back toward its tail (the
-- pie): above or below it then.
local SIDES = { { "LEFT", "RIGHT", 8, 0, 1, 0 }, { "RIGHT", "LEFT", -8, 0, -1, 0 }, { "BOTTOM", "TOP", 0, 7, 0, 1 },
  { "TOP", "BOTTOM", 0, -7, 0, -1 } }
local function bubbleLabel(rb, a, tail)
  local ax, ay, gx, gy = sin(a), cos(a), sin(tail), cos(tail)
  local best, score
  for _, s in ipairs(SIDES) do
    local v = s[5] * ax + s[6] * ay - 2 * max(0, s[5] * gx + s[6] * gy - 0.2)
    if not score or v > score then best, score = s, v end
  end
  rb.label:SetPoint(best[1], rb, best[2], best[3], best[4])
end

-- The ring opens. held: the armed ring the snippet opened, round where it opened it (a bubble's middle); tap: the
-- clicked slice's, round it or in its bubble. Too few (enough): nothing to open.
function G.open(mode, ring)
  local cx, cy = wheel.centre()
  if not (wheel.frame and cx) then return end
  local slice, items, kind, rx, ry, angles, geo
  if mode == "held" then
    slice, items, kind, geo = sliceOf(ring.sit), ring.items, ring.kind, ring.geo
    local b = P.button
    rx, ry, angles = num(b:GetAttribute("ff-rx"), 0), num(b:GetAttribute("ff-ry"), 0), ring.angles
  else
    slice = G.tapSlice
    kind = slice and G.kindOf(slice.sit)
    if not kind then return end
    local ok, got = pcall(kind.items, slice.sit)
    items = ok and got or {}
    rx, ry = cx + slice.spot.x, cy + slice.spot.y
    if G.mode() == "bubble" then
      local spots = {}
      for i = 1, #(wheel.list or {}) do spots[i] = wheel.slices[i].spot end
      local scr = { x = cx, y = cy, w = num(try(UIParent.GetWidth, UIParent), 1024),
        h = num(try(UIParent.GetHeight, UIParent), 768) }
      local plan = slice.sit and slice.sit.talk and G.arrangeTalk(items) or nil
      if plan then
        items = plan.items
        geo = G.talkBubble(plan, slice.spot, spots, scr)
      else
        geo = G.bubble(#items, slice.spot, spots, scr)
      end
      rx, ry, angles = rx + geo.x, ry + geo.y, geo.angles
    else
      angles = G.angles(#items, G.fit(#items, atan2(slice.spot.x, slice.spot.y), rx, ry, cx, cy))
    end
  end
  if not enough(kind, items) then return end
  if slice and slice.sit and slice.sit.key == "professions" and not inCombat()
    and type(ns.ff) == "table" and type(ns.ff.recordCombatState) == "function" then
    pcall(ns.ff.recordCombatState)
  end
  G.foldSub(true)
  G.subBack, G.subBackTo, G.subFront = 0, 0, nil
  G.cur = { mode = mode, ring = ring, slice = slice, rx = rx, ry = ry, angles = angles, geo = geo,
    layout = geo and "bubble" or "ring" }
  local ox, oy = rx - cx, ry - cy
  local r = geo and geo.r or G.radius(#items)
  local stagger = #items > 1 and min(0.03, wheel.OPEN_SPREAD / (#items - 1)) or 0
  for j, item in ipairs(items) do
    local rb = G.button(j)
    if not rb then break end
    rb.item, rb.kind, rb.angle = item, kind, angles[j]
    -- a spell's: what RpActions' click and tooltip read; a situation's (Talk's): what the wheel's tooltip reads
    rb.opt, rb.sit, rb.known = item.opt, item.opt or item.sit or (item.isTalkBucket and item or nil), not item.grey
    local rad = (geo and geo.radii and geo.radii[j]) or r
    rb.ringIdx = geo and geo.rings and geo.rings[j] or nil
    rb.ringFade = 1
    rb.from = { x = ox, y = oy }
    rb.spot = { x = ox + sin(angles[j]) * rad, y = oy + cos(angles[j]) * rad }
    if wheel.smoothTex(rb.icon, item.icon) == false then wheel.smoothTex(rb.icon, R.ICON_DIR .. R.ICON_NONE) end
    rb.drawnGrey = nil
    wheel.greyed(rb.icon, item.grey and 1 or 0)
    wheel.greyed(rb.ring, 0)
    rb.label:SetText(item.label)
    wheel.setCount(rb, item.opt)
    if wheel.setCooldown then wheel.setCooldown(rb, item.opt or item.sit or item) end
    rb.subItems = G.subItemsOf(item)
    G.placeSubPip(rb)
    rb.label:ClearAllPoints()
    if geo then
      bubbleLabel(rb, angles[j], geo.tail)
    elseif sin(angles[j]) >= 0 then
      rb.label:SetPoint("LEFT", rb, "RIGHT", 8, 0)
    else
      rb.label:SetPoint("RIGHT", rb, "LEFT", -8, 0)
    end
    rb.p, rb.h, rb.hover, rb.pressed = 0, 0, false, false
    -- out of the bubble's middle once it's on its way; round a ring, out of its slice (capped so big rings open fast)
    rb.delay = (geo and G.B_LAG or 0) + (j - 1) * stagger
  end
  if geo then G.bubbleOut(ox - geo.x, oy - geo.y, ox, oy, geo) end
  for j = #items + 1, #G.buttons do
    local rb = G.buttons[j]
    rb.item, rb.kind, rb.opt, rb.sit, rb.subItems, rb.p = nil, nil, nil, nil, nil, 0
    if rb.subPip then rb.subPip:Hide() end
    wheel.setCount(rb, nil)
    if wheel.setCooldown then wheel.setCooldown(rb, nil) end
    rb:Hide()
  end
  hideTooltip()
end

-- Refreshes reagent counts and 2nd-level camping placeables on an open ring/bubble (called on bag updates).
function G.refreshCooldowns()
  if not wheel.setCooldown then return end
  if G.cur then
    for _, rb in ipairs(G.buttons) do
      if rb.item then wheel.setCooldown(rb, rb.item.opt or rb.item.sit or rb.item) end
    end
  end
  if G.sub then
    for _, sb in ipairs(G.subButtons or {}) do
      if sb.item then wheel.setCooldown(sb, sb.item) end
    end
  end
end

function G.refreshCounts()
  if not G.cur then return end
  for _, rb in ipairs(G.buttons) do
    if rb.item then
      wheel.setCount(rb, rb.opt)
      rb.subItems = G.subItemsOf(rb.item)
      G.placeSubPip(rb)
    end
  end
  G.refreshSub()
end

-- The ring folds back (now: at once).
function G.fold(now)
  G.foldSub(now)
  G.cur = nil
  for _, rb in ipairs(G.buttons) do
    rb.hover = false
    if rb.mouse then rb:EnableMouse(false) rb.mouse = false end
    if now then rb.p = 0 rb:Hide() end
  end
  local f = G.bub
  if now and f then
    f.p = 0
    f:Hide()
  end
  pcall(wheel.syncHoverPill)
end

-- The wheel closing: the ring with it, and a clicked slice's ring forgotten.
function G.close(now)
  G.tapSlice = nil
  G.hoverOpened = false
  G.fold(now)
end

-- One frame: the ring follows the game's say-so (held) or the click (tap), each button a step nearer out or in, the one
-- the mouse is toward picked; the pie behind sits back while it's out.
function G.step(dt)
  local want, ring
  if wheel.isOpen then
    if wheel.held then
      local r = G.heldRing()
      if r then want, ring = "held", G.armed[r] end
    elseif G.tapSlice then
      want = "tap"
    end
  end
  local c = G.cur
  if not (c and c.mode == want and (want ~= "held" or c.ring == ring) and (want ~= "tap" or c.slice == G.tapSlice)) then
    if c then G.fold() end
    if want then G.open(want, ring) end
  end
  c = G.cur
  local aimed, mx, my
  if c then
    mx, my = wheel.cursor()
    if c.mode == "held" then
      local geo = c.geo
      local onParentSlice = false
      if c.ring and c.ring.sit and (c.ring.sit.key == "professions" or c.ring.sit.talk) and c.slice then
        local sx, sy = c.slice:GetCenter()
        local dead = (geo and geo.dead) or G.DEAD
        local inDead = (mx - c.rx) ^ 2 + (my - c.ry) ^ 2 <= dead * dead
        if sx and sy and not inDead and (mx - sx) ^ 2 + (my - sy) ^ 2 <= G.SLICE_HIT * G.SLICE_HIT then
          onParentSlice = true
        end
      end
      if not onParentSlice then
        aimed = G.pick(c.angles, mx - c.rx, my - c.ry, geo and geo.gap, geo and geo.dead, nil,
          geo and geo.innerN, geo and geo.midR)
      end
    end
  end
  G.updateSubState(dt, c, aimed, mx, my)
  G.subBackTo = (G.sub ~= nil) and 1 or 0
  if G.sub then G.subFront = G.sub.parentBtn end
  if G.subBack ~= G.subBackTo then
    local s = dt / wheel.BACK_T
    G.subBack = G.subBack < G.subBackTo and min(G.subBackTo, G.subBack + s) or max(G.subBackTo, G.subBack - s)
    if G.subBack == 0 then G.subFront = nil end
  end
  local subBack = wheel.smooth(G.subBack)
  local fadeSubBack = 1 - (1 - wheel.BACK_ALPHA) * subBack
  local twoRing = c and c.geo and c.geo.twoRing and true or false
  local activeRing, centerText
  if twoRing and not G.sub then
    if c.mode == "held" then
      if aimed and G.buttons[aimed] and G.buttons[aimed].item then
        activeRing = c.geo.rings[aimed]
        centerText = G.buttons[aimed].item.label
      end
    else
      for j, rb in ipairs(G.buttons) do
        if rb.item and rb.hover then
          activeRing = c.geo.rings[j]
          centerText = rb.item.label
          break
        end
      end
    end
  end
  G.stepBubble(dt, c, mx, my, fadeSubBack, subBack, centerText)
  for j, rb in ipairs(G.buttons) do
    if rb.item then
      local t = dt
      if c and rb.delay > 0 then
        rb.delay = rb.delay - dt
        if rb.delay > 0 then t = 0 else t, rb.delay = -rb.delay, 0 end
      end
      if c then rb.p = min(1, rb.p + t / wheel.OPEN_T) else rb.p = max(0, rb.p - dt / wheel.CLOSE_T) end
      if c and c.mode == "held" then rb.hover = (not G.sub) and (j == aimed) or false end
      local g = (c and rb.hover and (not G.sub or rb == G.subFront)) and 1 or 0
      if rb.h < g then rb.h = min(g, rb.h + dt / wheel.HOVER_T) elseif rb.h > g then rb.h = max(g, rb.h - dt / wheel.HOVER_T) end
      local ringWant = 1
      if twoRing and activeRing and rb.ringIdx and rb.ringIdx ~= activeRing then
        ringWant = activeRing == 2 and 0.48 or 0.55
      end
      rb.ringFade = rb.ringFade or 1
      if rb.ringFade < ringWant then rb.ringFade = min(ringWant, rb.ringFade + dt / wheel.HOVER_T)
      elseif rb.ringFade > ringWant then rb.ringFade = max(ringWant, rb.ringFade - dt / wheel.HOVER_T) end
      local isFront = rb == G.subFront
      local fade = (isFront and 1 or fadeSubBack) * rb.ringFade
      local grey = isFront and 0 or subBack
      local named = twoRing and 0 or (isFront and (1 - subBack) or 1)
      G.draw(rb, fade, grey, named)
    end
  end
  G.stepSub(dt, mx, my)
  -- the pie behind the ring sits back (its slice in front: the ring's middle, where you came from; dimmed too when a
  -- 2nd-level sub-nest is open); closing, it folds away from where it sat
  if wheel.isOpen then wheel.sendBack(c and c.slice or nil, G.sub ~= nil) end
end

function G.draw(rb, fade, grey, named)
  if rb.p <= 0 then
    if rb:IsShown() then rb:Hide() end
    return
  end
  if not rb:IsShown() then rb:Show() end
  local e = wheel.outBack(rb.p)
  rb:ClearAllPoints()
  rb:SetPoint("CENTER", wheel.frame, "CENTER", rb.from.x + (rb.spot.x - rb.from.x) * e, rb.from.y + (rb.spot.y - rb.from.y) * e)
  wheel.sizeRound(rb, wheel.BTN * (0.4 + 0.6 * wheel.outCubic(rb.p)) * (1 + (wheel.HOVER - 1) * rb.h), rb.h)
  rb:SetAlpha((rb.item.grey and G.GREY or 1) * wheel.outCubic(min(1, rb.p * 1.6)) * (fade or 1))
  local g = rb.item.grey and 1 or (grey or 0)
  if rb.drawnGrey ~= g then
    rb.drawnGrey = g
    wheel.greyed(rb.icon, g)
    wheel.greyed(rb.ring, grey or 0)
  end
  rb.label:SetAlpha(rb.h * (named or 1))
  rb.plate:SetAlpha(0)
  if rb.subPip and rb.subPip:IsShown() then
    rb.subPip:SetAlpha(named or 1)
  end
  local mouse = G.cur ~= nil and G.cur.mode == "tap" and rb.p >= wheel.MOUSE_AT
  if rb.mouse ~= mouse then
    rb.mouse = mouse
    rb:EnableMouse(mouse)
  end
end

-- ---------------------------------------------------------------- the bubble --
-- One frame on the wheel, made once: the dark disc with its thin gold rim, its middle as the pie's (a small gold ring
-- the size of its dead zone on a dark disc, a glint on its rim pointing the way while the key is held), and its tail,
-- two beads back to its slice, small by the slice and larger by the bubble, as a thought's. Under the choices, over
-- the pie. It takes no mouse.

-- BEADS: each bead's size across and where it sits, from the bubble's rim (0) to its slice's (1).
G.BEADS = { { 16, 0.28 }, { 11, 0.72 } }

local function tint(tex, r, g, b) try(tex.SetVertexColor, tex, r, g, b, 1) end

function G.createBubbleFrame(levelOffset)
  local f = wheel.frame and newFrame("Frame", nil, wheel.frame)
  if not f then return nil end
  f:SetSize(1, 1)
  try(f.SetFrameLevel, f, num(try(wheel.frame.GetFrameLevel, wheel.frame), 10) + (levelOffset or 10))
  f.disc = f:CreateTexture(nil, "BACKGROUND")
  f.disc:SetPoint("CENTER", f, "CENTER", 0, 0)
  f.disc:SetTexture(G.B_TEX)
  f.midRing = f:CreateTexture(nil, "BORDER")
  f.midRing:SetPoint("CENTER", f, "CENTER", 0, 0)
  f.midRing:SetTexture(G.B_TEX)
  try(f.midRing.SetVertexColor, f.midRing, 1, 0.90, 0.62, 1)
  f.midRing:SetAlpha(0.34)
  f.midRing:Hide()
  f.hubDisc = f:CreateTexture(nil, "BORDER")
  f.hubDisc:SetPoint("CENTER", f, "CENTER", 0, 0)
  wheel.smoothTex(f.hubDisc, wheel.DISC_TEX)
  tint(f.hubDisc, 0, 0, 0)
  f.hub = f:CreateTexture(nil, "ARTWORK")
  f.hub:SetPoint("CENTER", f, "CENTER", 0, 0)
  wheel.smoothTex(f.hub, wheel.RING_TEX)
  f.aimDot = f:CreateTexture(nil, "OVERLAY")
  wheel.smoothTex(f.aimDot, wheel.DISC_TEX)
  tint(f.aimDot, 1, 0.82, 0.4)
  try(f.aimDot.SetBlendMode, f.aimDot, "ADD")
  f.aimDot:SetSize(wheel.DOT, wheel.DOT)
  f.aimDot:Hide()
  f.beads = {}
  for i, spec in ipairs(G.BEADS) do
    local bead = newFrame("Frame", nil, f)
    if bead then
      bead:SetSize(spec[1], spec[1])
      bead.disc = bead:CreateTexture(nil, "BACKGROUND")
      bead.disc:SetAllPoints(bead)
      wheel.smoothTex(bead.disc, wheel.DISC_TEX)
      tint(bead.disc, 0, 0, 0)
      bead.ring = bead:CreateTexture(nil, "ARTWORK")
      bead.ring:SetAllPoints(bead)
      wheel.smoothTex(bead.ring, wheel.RING_TEX)
      f.beads[i] = bead
    end
  end
  local hud = newFrame("Frame", nil, f)
  if hud then
    hud:EnableMouse(false)
    hud:SetPoint("CENTER", f, "CENTER", 0, 0)
    hud:SetSize(70, 30)
    try(hud.SetFrameLevel, hud, num(try(wheel.frame.GetFrameLevel, wheel.frame), 10) + (levelOffset or 10) + 6)
    local lbl = hud:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    lbl:SetPoint("CENTER", hud, "CENTER", 0, 0)
    lbl:SetJustifyH("CENTER")
    try(lbl.SetWordWrap, lbl, true)
    lbl:SetTextColor(1, 0.92, 0.62)
    try(lbl.SetShadowOffset, lbl, 1, -1)
    try(lbl.SetShadowColor, lbl, 0, 0, 0, 1)
    local border = hud:CreateTexture(nil, "BACKGROUND", nil, -1)
    if border.SetColorTexture then
      border:SetColorTexture(0.76, 0.59, 0.28, 0.68)
    else
      border:SetTexture("Interface\\Buttons\\WHITE8X8")
      try(border.SetVertexColor, border, 0.76, 0.59, 0.28, 0.68)
    end
    border:SetPoint("TOPLEFT", lbl, "TOPLEFT", -6, 4)
    border:SetPoint("BOTTOMRIGHT", lbl, "BOTTOMRIGHT", 6, -4)
    local plate = hud:CreateTexture(nil, "BACKGROUND", nil, 0)
    if plate.SetColorTexture then
      plate:SetColorTexture(0.06, 0.045, 0.03, 0.94)
    else
      plate:SetTexture("Interface\\Buttons\\WHITE8X8")
      try(plate.SetVertexColor, plate, 0.06, 0.045, 0.03, 0.94)
    end
    plate:SetPoint("TOPLEFT", lbl, "TOPLEFT", -5, 3)
    plate:SetPoint("BOTTOMRIGHT", lbl, "BOTTOMRIGHT", 5, -3)
    hud:SetAlpha(0)
    hud:Hide()
    f.centerHud, f.centerLabel, f.centerPlate, f.centerBorder = hud, lbl, plate, border
  end
  f.p = 0
  f:EnableMouse(false)
  f:Hide()
  return f
end

function G.makeBubble()
  if not G.bub then G.bub = G.createBubbleFrame(10) end
  return G.bub
end

function G.makeSubBubble()
  if not G.subBub then G.subBub = G.createBubbleFrame(20) end
  return G.subBub
end

-- A bubble on its way out: from the slice at (sx, sy) to its middle at (bx, by), offsets from the wheel's middle.
function G.bubbleOut(sx, sy, bx, by, geo, target)
  local f = target or G.makeBubble()
  if not f then return end
  if f.geo ~= geo then f.p = 0 end
  f.geo, f.sx, f.sy, f.bx, f.by = geo, sx, sy, bx, by
end

-- One frame of the bubble: nearer out while a bubble's open (c), else back into its slice; its glint toward the mouse
-- (mx, my) while the key is held.
function G.stepBubble(dt, c, mx, my, fade, grey, centerText)
  local f = G.bub
  if not f then return end
  local out = c and c.geo ~= nil and f.geo == c.geo
  if out then f.p = min(1, f.p + dt / wheel.OPEN_T) else f.p = max(0, f.p - dt / wheel.CLOSE_T) end
  f.closing = not out
  local aim = out and c.mode == "held" and not G.sub and mx
  G.drawBubble(f, aim and (mx - c.rx), aim and (my - c.ry), fade, grey, out and centerText or nil)
end

-- Opening, it travels out of its slice and grows; closing, it shrinks where it is, its choices folding into its middle.
function G.drawBubble(f, dx, dy, fade, grey, centerText)
  if f.p <= 0 or not f.geo then
    if f:IsShown() then f:Hide() end
    return
  end
  if not f:IsShown() then f:Show() end
  local geo, e = f.geo, f.closing and 1 or wheel.outBack(f.p)
  local x, y = f.sx + (f.bx - f.sx) * e, f.sy + (f.by - f.sy) * e
  local grow = 0.3 + 0.7 * wheel.outCubic(f.p)
  local size = geo.R * 2 * grow
  f:ClearAllPoints()
  f:SetPoint("CENTER", wheel.frame, "CENTER", x, y)
  f:SetSize(size, size)
  f.disc:SetSize(size / G.B_RIM, size / G.B_RIM)
  if f.midRing then
    if geo.twoRing and geo.midR then
      local ms = geo.midR * 2 * grow / G.B_RIM
      f.midRing:SetSize(ms, ms)
      if not f.midRing:IsShown() then f.midRing:Show() end
    elseif f.midRing:IsShown() then
      f.midRing:Hide()
    end
  end
  if f.centerHud and f.centerLabel then
    if geo.twoRing and centerText and centerText ~= "" then
      f.centerLabel:SetWidth(0)
      f.centerLabel:SetText(centerText)
      local tw = num(try(f.centerLabel.GetStringWidth, f.centerLabel), 0)
      if tw <= 0 then tw = num(try(f.centerLabel.GetWidth, f.centerLabel), 0) end
      if tw > 54 then f.centerLabel:SetWidth(54) end
      f.centerHud:SetAlpha(wheel.outCubic(min(1, f.p * 1.6)) * (fade or 1))
      if not f.centerHud:IsShown() then f.centerHud:Show() end
    else
      f.centerHud:SetAlpha(0)
      if f.centerHud:IsShown() then f.centerHud:Hide() end
    end
  end
  local hub = geo.dead * 2 * grow
  f.hub:SetSize(hub, hub)
  f.hubDisc:SetSize(hub, hub)
  f.hubDisc:SetAlpha(wheel.HUB_DARK)
  f:SetAlpha(wheel.outCubic(min(1, f.p * 1.6)) * (fade or 1))
  grey = grey or 0
  if f.drawnGrey ~= grey then
    f.drawnGrey = grey
    wheel.greyed(f.disc, grey)
    wheel.greyed(f.hub, grey)
    for _, bead in ipairs(f.beads) do wheel.greyed(bead.ring, grey) end
  end
  -- the tail: along the line back to the slice, between the bubble's rim and the slice's
  local tx, ty = f.sx - x, f.sy - y
  local d = sqrt(tx * tx + ty * ty)
  local ux, uy = d > 0 and tx / d or 0, d > 0 and ty / d or -1
  local from, to = size / 2, max(size / 2, d - wheel.BTN * wheel.HOVER / 2)
  for i, bead in ipairs(f.beads) do
    local at = from + (to - from) * G.BEADS[i][2]
    bead:ClearAllPoints()
    bead:SetPoint("CENTER", f, "CENTER", ux * at, uy * at)
    if not bead:IsShown() then bead:Show() end
  end
  -- the glint on the middle's rim, toward the mouse, outside the dead zone
  local dot = f.aimDot
  local m = (dx and grey < 0.5) and sqrt(dx * dx + dy * dy) or 0
  if m < geo.dead then
    if dot:IsShown() then dot:Hide() end
  else
    local r = hub / 2 - 1
    dot:ClearAllPoints()
    dot:SetPoint("CENTER", f, "CENTER", dx / m * r, dy / m * r)
    if not dot:IsShown() then dot:Show() end
  end
end

-- ---------------------------------------------------- 2nd-level sub-nest --
-- A profession's camping placeables in the bags (Cooking's campfires, Leatherworking's Camp Tent ...) pop out in a
-- 2nd-level sub-bubble (or sub-ring) off its button, out of combat only. Reuses the exact same bubble disc, beads, round
-- buttons, and count badges; dims & greys the Professions bubble behind to ~0.10 opacity (House trial lesson "Nested
-- radials: the level behind").

function G.subItemsFor(opt)
  if type(opt) ~= "table" or inCombat() then return nil end
  local camp = A.campingItems(opt.key)
  if #camp > 0 then return camp end
  if opt.isTrade and ns.rpTradeAd then
    local items = ns.rpTradeAd.tradeItems()
    if #items >= 2 then return items end
  end
  return nil
end

function G.subItemsOf(item)
  if type(item) ~= "table" then return nil end
  if item.isTalkBucket and type(item.talkItems) == "table" and #item.talkItems > 0 then
    return item.talkItems
  end
  return G.subItemsFor(item.opt)
end

function G.placeSubPip(rb)
  local pip = rb and rb.subPip
  if not pip then return end
  if rb.subItems and #rb.subItems > 0 and ((rb.item and rb.item.isTalkBucket) or not inCombat()) then
    local a = rb.angle or 0
    local r = wheel.BTN / 2 + 2
    pip:ClearAllPoints()
    pip:SetPoint("CENTER", rb, "CENTER", sin(a) * r, cos(a) * r)
    pip:SetAlpha(1)
    pip:Show()
  else
    pip:Hide()
  end
end

-- A carried placeable's tooltip: its name, what it gives and how many are left, its cooldown, and the click.
function G.campingTipLines(tt, s)
  local kit = s and s.kit
  if not kit then return end
  try(tt.SetText, tt, kit.label)
  if inCombat() then
    try(tt.AddLine, tt, "Uses out of combat.", 0.5, 0.85, 1, true)
  else
    local does = kit.campfire and "Builds a campfire." or kit.desc
    try(tt.AddLine, tt, (does and does .. " " or "") .. "(" .. tostring(kit.count or 0) .. " in bags)", 0.5, 0.85, 1, true)
    local cd = A.itemCooldownSeconds and A.itemCooldownSeconds(kit.itemID) or 0
    if cd > 0 then
      try(tt.AddLine, tt, "Cooldown: " .. R.restClock(cd), 1, 0.5, 0.3, true)
    end
  end
  try(tt.AddLine, tt, kit.campfire and "Click: build a campfire silently." or "Click: place silently.", 1, 0.82, 0, true)
  try(tt.Show, tt)
end

-- What wheel.setCount shows for a carried placeable: it reads an item's own count only off a record marked campfire.
local function campCount(kit)
  return (kit.campfire or kit.camping) and { campfire = true, name = kit.name, count = kit.count } or nil
end

function G.subButton(j)
  local sb = G.subButtons[j]
  if sb then return sb end
  sb = newFrame("Button", nil, wheel.frame)
  if not sb then return nil end
  wheel.roundButton(sb, R.ICON_DIR .. "Spell_Fire_Fire", wheel.ICON_FRAC, wheel.CROP)
  wheel.addCount(sb)
  try(sb.RegisterForClicks, sb, "LeftButtonUp", "RightButtonUp")
  try(sb.SetHitRectInsets, sb, -4, -4, -4, -4)
  try(sb.SetFrameLevel, sb, num(try(wheel.frame.GetFrameLevel, wheel.frame), 10) + 22)
  sb.isSub = true
  sb.ffPieTip = true
  sb.p, sb.h, sb.delay = 0, 0, 0
  sb.label = sb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  sb.plate = sb:CreateTexture(nil, "BORDER")
  sb.plate:SetColorTexture(0, 0, 0, 1)
  sb.plate:SetPoint("TOPLEFT", sb.label, "TOPLEFT", -5, 3)
  sb.plate:SetPoint("BOTTOMRIGHT", sb.label, "BOTTOMRIGHT", 5, -3)
  sb.label:SetAlpha(0)
  sb.plate:SetAlpha(0)
  sb.label:Hide()
  sb.plate:Hide()
  sb:SetScript("OnClick", function(self, mouse) pcall(G.clickSub, self, mouse) end)
  sb:SetScript("OnEnter", function(self)
    self.hover = true
    pcall(wheel.syncHoverPill)
    if G.sub and G.sub.mode == "tap" then pcall(wheel.tip, self) end
  end)
  sb:SetScript("OnLeave", function(self) self.hover = false if wheel.tipped == self then wheel.tipped = nil end hideTooltip() pcall(wheel.syncHoverPill) end)
  sb:SetScript("OnMouseDown", function(self)
    self.pressed = true
    if self.item and self.item.profSwap and not inCombat()
      and type(ns.ff) == "table" and type(ns.ff.recordCombatState) == "function" then
      pcall(ns.ff.recordCombatState)
    end
  end)
  sb:SetScript("OnMouseUp", function(self) self.pressed = false end)
  sb:EnableMouse(false)
  sb:Hide()
  G.subButtons[j] = sb
  return sb
end

function G.clickSub(sb, mouse)
  if not (sb and sb.item and G.sub and G.sub.mode == "tap") then return end
  if G.opensTable(sb.item) then
    if not wheel.isOpen then return end
    wheel.close()
    ns.rpPieTalk.openTable(sb.item)
    return
  end
  if G.sub.isTalk and sb.item.sit then
    local s = sb.item.sit
    if not wheel.isOpen then return end
    if mouse == "RightButton" then
      rp.togglePicker(s, sb, wheel.placePicker, function() wheel.close() end)
      return
    end
    rp._sendVia = "tap-sub-talk"
    local okSend, said = pcall(rp.send, s.key, nil, rp.shift(), rp.alt())
    rp._sendVia = nil
    if okSend and rp.answer(said) then wheel.close() end
    return
  end
  if sb.item.isLedger and ns.rpTradeAd then
    wheel.close()
    pcall(ns.rpTradeAd.openLedger)
    return
  end
  if sb.item.tradeProf and ns.rpTradeAd then
    if mouse == "RightButton" then
      wheel.close()
      ns.rpTradeAd.openPicker(sb.item.tradeProf)
    else
      sendTradeAd(sb.item.tradeProf)
    end
    return
  end
  if mouse == "RightButton" then return end
  if inCombat() then
    print_((sb.item.campfire and "Campfire kits" or "Camping items") .. " can only be used out of combat.")
    return
  end
  wheel.close()
end

local function subSig(items)
  local parts = {}
  for i, it in ipairs(items or {}) do
    parts[i] = tostring(it.key or (it.sit and it.sit.key)) .. ":" .. tostring(it.item or it.label)
  end
  return table.concat(parts, ",")
end

function G.openSub(mode, parentBtn, items, force)
  local isTalk = parentBtn and parentBtn.item and parentBtn.item.isTalkBucket and true or false
  if (not isTalk and inCombat()) or not G.cur or not parentBtn or type(items) ~= "table" or #items == 0 then return end
  local sig = subSig(items)
  if not force and G.sub and G.sub.mode == mode and G.sub.parentBtn == parentBtn and G.sub.sig == sig then return end
  local cx, cy = wheel.centre()
  if not (wheel.frame and cx) then return end
  local c = G.cur
  local ox, oy = c.rx - cx, c.ry - cy
  local cookX, cookY = cx + parentBtn.spot.x, cy + parentBtn.spot.y
  local cs = { x = parentBtn.spot.x - ox, y = parentBtn.spot.y - oy }
  local sw, sh = num(try(UIParent.GetWidth, UIParent), 1024), num(try(UIParent.GetHeight, UIParent), 768)
  local rx, ry, angles, geo
  if G.mode() == "bubble" then
    local profSpots = {}
    for _, rb in ipairs(G.buttons) do
      if rb.item and rb.spot then profSpots[#profSpots + 1] = { x = rb.spot.x - ox, y = rb.spot.y - oy } end
    end
    geo = G.bubble(#items, cs, profSpots, { x = c.rx, y = c.ry, w = sw, h = sh }, c.geo and c.geo.R or nil)
    rx, ry, angles = cookX + geo.x, cookY + geo.y, geo.angles
  else
    local out = atan2(cookX - c.rx, cookY - c.ry)
    local fitted, step = G.fit(#items, out, cookX, cookY, c.rx, c.ry)
    rx, ry, angles = cookX, cookY, G.angles(#items, fitted, step)
  end
  G.sub = { mode = mode, parentBtn = parentBtn, items = items, rx = rx, ry = ry, angles = angles, geo = geo,
    layout = geo and "bubble" or "ring", leaveT = 0, sig = sig, isTalk = isTalk }
  local sox, soy = rx - cx, ry - cy
  local r = geo and geo.r or G.radius(#items)
  for j, kit in ipairs(items) do
    local sb = G.subButton(j)
    if not sb then break end
    sb.item, sb.known, sb.angle = kit, true, angles[j]
    if isTalk and kit.sit then
      sb.opt = nil
      sb.sit = kit.sit
    else
      sb.opt = kit
      sb.sit = { label = kit.label, tip = kit.tip or G.campingTipLines, kit = kit,
        tradeProf = kit.tradeProf, isLedger = kit.isLedger, isMageServices = kit.isMageServices }
    end
    sb.from = { x = sox, y = soy }
    sb.spot = { x = sox + sin(angles[j]) * r, y = soy + cos(angles[j]) * r }
    if wheel.smoothTex(sb.icon, kit.icon) == false then
      wheel.smoothTex(sb.icon, R.ICON_DIR .. (kit.fallbackIcon or (isTalk and R.ICON_NONE or "Spell_Fire_Fire")))
    end
    sb.label:SetText(kit.label)
    wheel.setCount(sb, campCount(kit))
    if wheel.setCooldown then wheel.setCooldown(sb, kit) end
    sb.label:ClearAllPoints()
    if geo then
      bubbleLabel(sb, angles[j], geo.tail)
    elseif sin(angles[j]) >= 0 then
      sb.label:SetPoint("LEFT", sb, "RIGHT", 8, 0)
    else
      sb.label:SetPoint("RIGHT", sb, "LEFT", -8, 0)
    end
    sb.p, sb.h, sb.hover, sb.pressed = 0, 0, false, false
    sb.delay = (geo and G.B_LAG or 0) + (j - 1) * 0.03
  end
  if geo then G.bubbleOut(parentBtn.spot.x, parentBtn.spot.y, sox, soy, geo, G.makeSubBubble()) end
  for j = #items + 1, #G.subButtons do
    local sb = G.subButtons[j]
    sb.item, sb.opt, sb.sit, sb.p = nil, nil, nil, 0
    wheel.setCount(sb, nil)
    if wheel.setCooldown then wheel.setCooldown(sb, nil) end
    sb:Hide()
  end
  pcall(wheel.syncHoverPill)
  local b, tt = wheel.tipped, GameTooltip
  if b and tt and try(tt.IsOwned, tt, b) then pcall(wheel.placeTip, tt, b) end
end

function G.foldSub(now)
  G.sub = nil
  for _, sb in ipairs(G.subButtons) do
    sb.hover = false
    if sb.mouse then sb:EnableMouse(false) sb.mouse = false end
    if now then sb.p = 0 sb:Hide() end
  end
  local f = G.subBub
  if now and f then
    f.p = 0
    f:Hide()
  end
  pcall(wheel.syncHoverPill)
  local b, tt = wheel.tipped, GameTooltip
  if b and tt and try(tt.IsOwned, tt, b) then pcall(wheel.placeTip, tt, b) end
end

function G.refreshSub()
  local sub = G.sub
  if not sub then return end
  if sub.isTalk or (sub.parentBtn and sub.parentBtn.opt and sub.parentBtn.opt.isTrade) then return end
  if inCombat() then return G.foldSub(true) end
  local kits = G.subItemsFor(sub.parentBtn and sub.parentBtn.opt)
  if not kits then return G.foldSub(true) end
  if subSig(kits) ~= sub.sig then
    G.openSub(sub.mode, sub.parentBtn, kits, true)
    return
  end
  sub.items = kits
  for j, kit in ipairs(kits) do
    local sb = G.subButtons[j]
    if sb and sb.item then
      sb.item, sb.opt = kit, kit
      sb.sit.kit = kit
      wheel.setCount(sb, campCount(kit))
    if wheel.setCooldown then wheel.setCooldown(sb, kit) end
    end
  end
end

function G.subPicked()
  local sub = G.sub
  if not sub then return nil end
  local mx, my = wheel.cursor()
  local geo = sub.geo
  return G.pick(sub.angles, mx - sub.rx, my - sub.ry, geo and geo.gap, geo and geo.dead, true)
end

local function cursorInSubZone(sub, mx, my)
  local pb = sub.parentBtn
  if pb and pb:IsShown() and try(pb.IsMouseOver, pb, 6, -6, -6, 6) then return true end
  for _, sb in ipairs(G.subButtons) do
    if sb.item and sb:IsShown() and try(sb.IsMouseOver, sb, 6, -6, -6, 6) then return true end
  end
  local rad = sub.geo and (sub.geo.R + 6) or (G.radius(#sub.items) + wheel.BTN * 0.75)
  if (mx - sub.rx) ^ 2 + (my - sub.ry) ^ 2 <= rad * rad then return true end
  local ax, ay
  if pb then ax, ay = pb:GetCenter() end
  if ax and ay then
    local bx, by = sub.rx, sub.ry
    local vx, vy = bx - ax, by - ay
    local l2 = vx * vx + vy * vy
    if l2 > 0 then
      local t = ((mx - ax) * vx + (my - ay) * vy) / l2
      if t >= 0 and t <= 1 then
        local px, py = ax + vx * t, ay + vy * t
        local half = wheel.BTN * 0.75
        if (mx - px) ^ 2 + (my - py) ^ 2 <= half * half then return true end
      end
    end
  end
  return false
end

function G.updateSubState(dt, c, aimed, mx, my)
  if not c then
    if G.sub then G.foldSub() end
    return
  end
  local fight = inCombat()
  if fight and G.sub and not G.sub.isTalk then
    G.foldSub(true)
  end
  if c.mode == "held" then
    if c.geo and not c.entered and mx then
      local dx, dy = mx - c.rx, my - c.ry
      if dx * dx + dy * dy <= c.geo.R * c.geo.R then c.entered = true end
    end
    if G.sub then
      local backR = max(G.B_DEAD + 10, (c.geo and c.geo.r or G.RING) * 0.5)
      if (mx - c.rx) ^ 2 + (my - c.ry) ^ 2 < backR * backR then G.foldSub() end
    elseif aimed then
      local cb = G.buttons[aimed]
      if cb and cb.item and cb.subItems and #cb.subItems > 0 and (cb.item.isTalkBucket or not fight) then
        local tailBlocked = c.geo and not c.entered and c.geo.tail
          and abs((cb.angle - c.geo.tail + pi) % TAU - pi) < pi / 3
        local ux, uy = sin(cb.angle), cos(cb.angle)
        local proj = (mx - c.rx) * ux + (my - c.ry) * uy
        local profR = c.geo and c.geo.r or G.radius(#c.angles)
        if not tailBlocked and proj > profR + wheel.BTN / 2 + 4 then
          G.openSub("held", cb, cb.subItems)
        end
      end
    end
  elseif G.sub and G.sub.mode == "tap" then
    if rp.menu and rp.menu:IsShown() then
      G.sub.leaveT = 0
      return
    end
    local hovered = G.sub.parentBtn and G.sub.parentBtn.hover
    if not hovered then
      for _, sb in ipairs(G.subButtons) do if sb.item and sb.hover then hovered = true break end end
    end
    if hovered or cursorInSubZone(G.sub, mx, my) then
      G.sub.leaveT = 0
    else
      G.sub.leaveT = (G.sub.leaveT or 0) + dt
      if G.sub.leaveT >= G.SUB_GRACE then G.foldSub() end
    end
  end
end

function G.stepSub(dt, mx, my)
  local sub = G.sub
  local f = G.subBub
  if f then
    local out = sub and sub.geo ~= nil and f.geo == sub.geo
    if out then f.p = min(1, f.p + dt / wheel.OPEN_T) else f.p = max(0, f.p - dt / wheel.CLOSE_T) end
    f.closing = not out
    G.drawBubble(f, out and sub.mode == "held" and mx and (mx - sub.rx), out and sub.mode == "held" and my and (my - sub.ry), 1, 0)
  end
  local subAimed
  if sub and sub.mode == "held" and mx then
    local geo = sub.geo
    subAimed = G.pick(sub.angles, mx - sub.rx, my - sub.ry, geo and geo.gap, geo and geo.dead, true)
  end
  for j, sb in ipairs(G.subButtons) do
    if sb.item then
      local t = dt
      if sub and sb.delay > 0 then
        sb.delay = sb.delay - dt
        if sb.delay > 0 then t = 0 else t, sb.delay = -sb.delay, 0 end
      end
      if sub then sb.p = min(1, sb.p + t / wheel.OPEN_T) else sb.p = max(0, sb.p - dt / wheel.CLOSE_T) end
      if sub and sub.mode == "held" then sb.hover = (j == subAimed) end
      local g = (sub and sb.hover) and 1 or 0
      if sb.h < g then sb.h = min(g, sb.h + dt / wheel.HOVER_T) elseif sb.h > g then sb.h = max(g, sb.h - dt / wheel.HOVER_T) end
      G.drawSub(sb)
    end
  end
end

function G.drawSub(sb)
  if sb.p <= 0 then
    if sb:IsShown() then sb:Hide() end
    return
  end
  if not sb:IsShown() then sb:Show() end
  local e = wheel.outBack(sb.p)
  sb:ClearAllPoints()
  sb:SetPoint("CENTER", wheel.frame, "CENTER", sb.from.x + (sb.spot.x - sb.from.x) * e, sb.from.y + (sb.spot.y - sb.from.y) * e)
  wheel.sizeRound(sb, wheel.BTN * (0.4 + 0.6 * wheel.outCubic(sb.p)) * (1 + (wheel.HOVER - 1) * sb.h), sb.h)
  sb:SetAlpha(wheel.outCubic(min(1, sb.p * 1.6)))
  sb.label:SetAlpha(sb.h)
  sb.plate:SetAlpha(0)
  local mouse = G.sub ~= nil and G.sub.mode == "tap" and sb.p >= wheel.MOUSE_AT
  if sb.mouse ~= mouse then
    sb.mouse = mouse
    sb:EnableMouse(mouse)
  end
end

-- The mouse on the nested level: on one of its buttons, or anywhere in an open bubble (a click there keeps the pie).
function G.mouseOver()
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb:IsShown() and try(rb.IsMouseOver, rb, 4, -4, -4, 4) then return true end
  end
  for _, sb in ipairs(G.subButtons) do
    if sb.item and sb:IsShown() and try(sb.IsMouseOver, sb, 4, -4, -4, 4) then return true end
  end
  local c = G.cur
  if c and c.geo then
    local mx, my = wheel.cursor()
    if (mx - c.rx) ^ 2 + (my - c.ry) ^ 2 <= c.geo.R ^ 2 then return true end
  end
  local sub = G.sub
  if sub and sub.geo then
    local mx, my = wheel.cursor()
    if (mx - sub.rx) ^ 2 + (my - sub.ry) ^ 2 <= sub.geo.R ^ 2 then return true end
  end
  return false
end

-- ------------------------------------------------------------- the switch --

-- Nested choices: "ring" or "bubble", kept for this character, in place: the snippets' picture of the rings set again
-- (out of combat; in a fight, once it's over, and the pie stays as the fight began), and a nested level open now moves
-- into the new layout without the pie closing. Nil, or a line to show on why it waits.
function G.setLayout(v)
  v = v == "bubble" and "bubble" or "ring"
  rp.charDB().rpNested = v
  if G.spot then G.spot.set(v) end
  if inCombat() then
    G.dirty = true
    if G.mode() ~= v then return "Nested choices: the " .. v .. " once the fight's over." end
    return nil
  end
  local c = G.cur
  local held = c and c.mode == "held" and G.heldRing()
  if G.header then G.arm() end
  if held and G.armed[held] then
    -- the snippet opened it where the old layout had it: its middle moves with the new one
    local b, ring = P.button, G.armed[held]
    local sx, sy = c.rx - (c.geo and c.geo.x or 0), c.ry - (c.geo and c.geo.y or 0)
    b:SetAttribute("ff-rx", sx + (ring.geo and ring.geo.x or 0))
    b:SetAttribute("ff-ry", sy + (ring.geo and ring.geo.y or 0))
  end
  if c then G.fold() end
  return nil
end

-- The editor's spot for it (RpChat.lua): "Nested choices" over Ring and Bubble, at x, y in parent.
G.SPOT_TIP = "How a slice's own choices open (a mage's Portal, a warlock's Demons, your Sets): %s"
function rp.nestedSpot(parent, px, py)
  if G.spot then return G.spot end
  local label = ui.quietText(parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  label:SetPoint("TOPLEFT", parent, "TOPLEFT", px + 2, py)
  label:SetText("Nested choices")
  local row = ui.choiceRow(parent, px, py - 14, {
    { "ring", "Ring", G.SPOT_TIP:format("in a ring round it.") },
    { "bubble", "Bubble", G.SPOT_TIP:format("in a bubble of their own, out past it.") } },
    function(v)
      local why = G.setLayout(v)
      if why then rp.status(why) end
    end)
  if not row then return nil end
  row.label = label
  row.set(G.layout())
  G.spot = row
  return row
end

-- --------------------------------------------------------------- the fly-outs --

-- A fly-out situation's ring: its spells, each casting and saying its own line. Only learned ones are in it (R.onWheel);
-- one that isn't by the time it's picked is greyed, saying so under its name and in a line. lone: one spell is a ring too.
G.FLYOUT = G.kind({
  lone = true,
  match = function(sit) return type(sit.flyout) == "table" and #sit.flyout > 0 end,
  items = function(sit)
    local out = {}
    local ff = ns.ff
    for _, opt in ipairs(sit.flyout) do
      local known = opt.requireAll and R.hasSpell(sit, opt, A.known) or (A.known(opt.spell) ~= nil)
      if sit.key == "professions" and opt.key == "fishing" and ns.fishingMode and ns.fishingMode.profFishingItem then
        out[#out + 1] = ns.fishingMode.profFishingItem(opt, known)
      else
        local deadBrowse = sit.key == "professions" and known and isDeadBrowseProf(opt)
        local isCraftProf = sit.key == "professions" and CRAFTING_PROFS[opt.key] and not deadBrowse and true or false
        local macro = nil
        if known and not deadBrowse then
          if A.isRandomEntry and A.isRandomEntry(opt) then
            local first = A.currentRoll(opt)
            macro = first and A.castLine(first) or A.castLine(opt)
          else
            macro = sit.key == "professions" and profItemMacro(opt) or A.castLine(opt)
          end
        end
        out[#out + 1] = { label = known and opt.label or (opt.label .. ": not learned yet"), opt = opt, grey = not known,
          icon = A.spellIcon(opt), macro = macro, profSwap = isCraftProf or nil }
      end

    end
    if sit.key == "professions" and ns.rpTradeAd then
      local items = ns.rpTradeAd.tradeItems()
      if #items >= 1 then
        local only = (#items == 1) and items[1] or nil
        local swapMacro
        if only and only.tradeProf and not ns.rpTradeAd.isMageServices(only.tradeProf)
          and type(ff) == "table" and type(ff.profTownSwapMacro) == "function" then
          local ok, sm = pcall(ff.profTownSwapMacro, only.tradeProf)
          if ok and type(sm) == "string" and sm ~= "" then swapMacro = sm end
        end
        local opt = { key = "trade", label = "Trade", icon = "INV_Misc_Coin_02", silent = true,
          isTrade = true, tradeItems = items, tradeProf = only and only.tradeProf or nil, tip = ns.rpTradeAd.tradeTip }
        out[#out + 1] = { label = opt.label, opt = opt, grey = false, icon = ns.rpTradeAd.ICON,
          macro = swapMacro, isTrade = true, tradeProf = only and only.tradeProf or nil,
          profSwap = swapMacro and true or nil }
      end
    end
    return out
  end,
  macro = function(item)
    if item and item.opt and not item.grey and A.isRandomEntry and A.isRandomEntry(item.opt) then
      local picked = A.rollRandomEntry(item.opt)
      item.randomOpt = picked
      return picked and A.castLine(picked) or nil
    end
    return item and item.macro or nil
  end,
  -- the key let go on it: its cast ran in that same click; its line now (resting a while after it went, each spell
  -- keeping its own rest: rp.send), or why not. A long buff nobody needed (G.preRelease): nothing went, one line on
  -- why; else the one it went on counts as tried (RpBuffs.lua).
  released = function(item, sent)
    if item.fishingMode and ns.fishingMode then
      if item.grey then return print_("you haven't learned " .. A.spellName(item.opt) .. " yet.") end
      ns.fishingMode.onProfFishing()
      wheel.close()
      return true
    end
    if item.isTrade and ns.rpTradeAd then
      local items = (item.opt and item.opt.tradeItems) or ns.rpTradeAd.tradeItems()
      local first = items[1]
      if first and first.isLedger then
        wheel.close()
        pcall(ns.rpTradeAd.openLedger)
        return true
      elseif first and first.tradeProf then
        sendTradeAd(first.tradeProf)
        return true
      end
      return
    end
    if item.grey then return print_("you haven't learned " .. A.spellName(item.opt) .. " yet.") end
    if item.opt and isDeadBrowseProf(item.opt) and ns.btnSkin and ns.btnSkin.openProfBrowse then
      wheel.close()
      ns.btnSkin.openProfBrowse(item.opt.key)
      return true
    end
    local pick, preOom, blocked, preSpoke, rOpt = item.pick, item.oom, item.blocked or false, item._preSpoke, item.randomOpt
    item.pick, item.oom, item.blocked, item._preSpoke, item.randomOpt = nil, nil, nil, nil, nil
    if preSpoke then return end
    if pick and pick.why then return print_(pick.why) end
    local speakOpt = rOpt or item.opt
    if speakOpt and speakOpt.silent then return end
    if speakOpt and speakOpt.townOnly and not A.inTown() and not rp.force() then return end
    local cast = (pick and pick.line or item.macro) ~= nil
    if cast and ns.rpBuffs then
      if pick then ns.rpBuffs.recordOutcome(pick, sent, preOom) end
      if ns.rpBuffs.isBuff(speakOpt, pick) and not ns.rpBuffs.castConfirmed(pick, sent, speakOpt, blocked) then return end
      if ns.rpBuffs.oomCast(speakOpt, pick, sent, preOom) then return end
    end
    if item.opt and CRAFTING_PROFS[item.opt.key] and not inCombat()
      and type(ns.ff) == "table" and type(ns.ff.applyProfSetCompanion) == "function" then
      pcall(ns.ff.applyProfSetCompanion, item.opt.key)
    end
    -- a line naming its target names the one it went on (rp.targetFor)
    local was = rp.castOn
    rp.castOn = pick
    rp._sendVia = "pie-ring-flyout-post"
    local said = rp.send(speakOpt.key, nil, rp.shift(), rp.alt(), cast)
    rp._sendVia = nil
    rp.castOn = was
    if said then print_(said) end
  end,
  -- clicked: out of combat its secure button over it cast it first (RpActions.lua); its line, or why not
  clicked = function(rb, mouse)
    if rb.item and rb.item.fishingMode and ns.fishingMode and mouse ~= "RightButton" then
      if not rb.known then
        print_("you haven't learned " .. A.spellName(rb.opt) .. " yet.")
        return
      end
      ns.fishingMode.onProfFishing()
      wheel.close()
      return
    end
    if rb.item and rb.item.isTrade and ns.rpTradeAd then
      local items = (rb.opt and rb.opt.tradeItems) or ns.rpTradeAd.tradeItems()
      if mouse == "RightButton" then
        local firstAd
        for _, it in ipairs(items) do
          if it.tradeProf then firstAd = it.tradeProf break end
        end
        wheel.close()
        if firstAd then
          ns.rpTradeAd.openPicker(firstAd)
        elseif items[1] and items[1].isLedger then
          pcall(ns.rpTradeAd.openLedger)
        end
        return
      end
      if #items >= 2 then
        if not G.sub and rb.subItems and not inCombat() then G.openSub("tap", rb, rb.subItems) end
        return
      end
      local only = items[1]
      if only and only.isLedger then
        wheel.close()
        pcall(ns.rpTradeAd.openLedger)
      elseif only and only.tradeProf then
        sendTradeAd(only.tradeProf)
      end
      return
    end
    if mouse ~= "RightButton" and rb.known and rb.opt and isDeadBrowseProf(rb.opt)
      and ns.btnSkin and ns.btnSkin.openProfBrowse then
      wheel.close()
      ns.btnSkin.openProfBrowse(rb.opt.key)
      return
    end
    if mouse ~= "RightButton" and rb.known and rb.opt and CRAFTING_PROFS[rb.opt.key] and not inCombat()
      and type(ns.ff) == "table" and type(ns.ff.applyProfSetCompanion) == "function" then
      pcall(ns.ff.applyProfSetCompanion, rb.opt.key)
    end
    A.optionClick(rb, mouse)
  end,
  tip = function(rb) wheel.tip(rb) end,
})

-- Route tap-mode secure overlays for Trade Ad wedges (both 1-item Trade and 2nd-level Trade Ad sub-buttons):
-- record combat state before the town-swap macro runs, then fire G.click / G.clickSub (sendTradeAd or openPicker).
local origPreClick = A.preClick
function A.preClick(o, mouse)
  local b = o and o.visual
  if mouse ~= "RightButton" and b and b.item and b.item.profSwap and not inCombat()
    and type(ns.ff) == "table" and type(ns.ff.recordCombatState) == "function" then
    pcall(ns.ff.recordCombatState)
  end
  return origPreClick(o, mouse)
end

local origOptionClick = A.optionClick
function A.optionClick(fb, mouse, cast)
  if fb and fb.item and (fb.item.isTrade or fb.item.tradeProf) then
    if fb.isSub then return G.clickSub(fb, mouse) end
    return G.click(fb, mouse)
  end
  return origOptionClick(fb, mouse, cast)
end

-- --------------------------------------------------------------------- events --

function G.event(event)
  if event == "PLAYER_REGEN_DISABLED" then
    -- the last moment our frames may change: the snippets' picture of the rings, and no gate of ours left placed
    if G.sub and not G.sub.isTalk then G.foldSub(true) end
    if G.dirty or G.header then G.arm() end
    if not wheel.isOpen and not inCombat() then hideGates() end
  elseif event == "PLAYER_REGEN_ENABLED" then
    G.make()
    if G.dirty then G.arm() end
  elseif event == "PLAYER_LOGIN" then
    -- the character's saved settings are in now: their pick for nested choices
    if G.make() then G.arm() end
    if G.spot then G.spot.set(G.layout()) end
  elseif event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
    G.refresh()
  elseif G.header and not (wheel.isOpen and wheel.held) then
    -- spells learned, the sets or the voice changed: the snippets' picture of them
    G.arm()
  end
end

G.make()
local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED",
    "EQUIPMENT_SETS_CHANGED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event) pcall(G.event, event) end)
end
