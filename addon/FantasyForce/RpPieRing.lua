-- FantasyForce RP pie, rings: a slice that holds more than one thing opens them as a ring round itself, as Maya's
-- marking menus nest. Every fly-out situation is one (RpClasses.lua: the mage's Portal and its cities, a warlock's
-- Demons, a warrior's Shouts and Stances ...), and so is the pie's Sets (RpPieSets.lua: the character's equipment
-- sets). Held key (RpPie.lua): flick out past the slice and its ring opens round it, the pie set back behind it
-- (wheel.sendBack: its other slices and its middle faded well back and grey, the slice you came from in front); flick
-- on toward one and let go: it goes (a spell casts and says its line, a set goes on). Let go in the ring's middle:
-- nothing. Back to the pie's middle: the ring shuts and the pie comes forward. Let go on the slice itself, or tap the
-- key and click the slice: its ring stays open to click (out of combat a spell's click casts through RpActions' secure
-- button over it; a spell not learned yet is greyed and says so).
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
-- a fight the snippet knows only the pie's usual shape, so there a ring opens only away from the edge.
-- Nothing of the game's is written to: our own frames, our own attributes, the game's own calls.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWheel or not ns.rpPie or not ns.rpActions or not ns.RpLines or not ns.ff
  or not ns.ffx then return end
local rp, wheel, P, A, R, x = ns.rp, ns.rpWheel, ns.rpPie, ns.rpActions, ns.RpLines, ns.ffx
local try, print_ = ns.try, ns.print
local num, newFrame, hideTooltip = x.num, x.newFrame, x.hideTooltip
local type, ipairs, pcall, tostring, tonumber = type, ipairs, pcall, tostring, tonumber
local sin, cos, sqrt, abs, min, max, pi = math.sin, math.cos, math.sqrt, math.abs, math.min, math.max, math.pi
local atan2 = math.atan2 or math.atan
local TAU = 2 * pi

-- DEAD: the ring's middle, where nothing is picked. RING: the ring's radius (more when its buttons would touch). STEP:
-- the most angle between two, so a few sit outward from the pie; SPREAD: the most a ring fans round its slice, so five
-- or more never wrap back over the pie's middle. GATES, GATE_STEP: each gate's strip, how many frames and how far
-- apart, out from its slice. MAX: the most rings one pie holds. GREY: how faint a spell not learned yet stands.
local G = { DEAD = 16, RING = 64, STEP = 72 * pi / 180, SPREAD = 220 * pi / 180, GATES = 7, GATE_STEP = 22, MAX = 6,
  GREY = 0.55, BUTTON = "ffring" }
ns.rpPieRing = G
G.kinds = {} -- what a ring can be: a fly-out's spells, the character's sets
G.buttons = {} -- the ring's round buttons, made once
G.gates = {} -- each ring's gate, made once
G.armed = {} -- the rings as the snippets know them, in order
G.cur = nil -- the ring out now: { mode = "held" or "tap", ring, slice, rx, ry, angles }

local function inCombat() return try(InCombatLockdown) and true or false end

-- ------------------------------------------------------------------- kinds --

-- A kind of ring: { match(sit), items(sit) -> { item ... }, released(item) once the key let go on it (the pie closed,
-- its macro run in that same click), clicked(rb, mouse) on its button (the pie open to click), tip(rb) or none }. An
-- item: { label (its name on the ring), icon, macro (what the key's release runs; nil: nothing), grey (not learned
-- yet) } and the kind's own.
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

-- Each one's angle round the ring (clockwise from straight up, as the wheel's), the ring centred on out.
function G.angles(k, out)
  local step, a = G.stepFor(k), {}
  for j = 1, k do a[j] = (out + (j - (k + 1) / 2) * step) % TAU end
  return a
end

-- The way out for k round (rx, ry) on the screen: out, turned the least that keeps every button whole on the screen
-- (10 degrees at a time); out itself when no turn does.
function G.fit(k, out, rx, ry)
  local sw, sh = num(try(UIParent.GetWidth, UIParent), 1024), num(try(UIParent.GetHeight, UIParent), 768)
  local r, m = G.radius(k), wheel.BTN / 2 + wheel.MARGIN
  local function fits(o)
    for _, a in ipairs(G.angles(k, o)) do
      local px, py = rx + sin(a) * r, ry + cos(a) * r
      if px < m or px > sw - m or py < m or py > sh - m then return false end
    end
    return true
  end
  for t = 0, 18 do
    for _, s in ipairs(t == 0 and { 0 } or { t, -t }) do
      if fits(out + s * pi / 18) then return out + s * pi / 18 end
    end
  end
  return out
end

-- The one a direction (dx, dy) from the ring's middle picks: by its angle alone; one only: it; nil in the middle.
-- Mirrors the release snippet's own pick (G.CLICK), which is what casts.
function G.pick(angles, dx, dy)
  local k = #angles
  if k == 1 then return 1 end
  if dx * dx + dy * dy < G.DEAD * G.DEAD then return nil end
  local a, best, pick = atan2(dx, dy), nil, nil
  for j = 1, k do
    local off = abs((angles[j] - a + pi) % TAU - pi)
    if not best or off < best then best, pick = off, j end
  end
  return pick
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
-- usual shape fits. Its release: the one picked from the open ring's middle, by angle, as our own button (ffring)
-- running its macro.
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
    local gate = owner:GetFrameRef("gate" .. r)
    gate:ClearAllPoints()
    gate:SetPoint("CENTER", self, "BOTTOMLEFT", x + self:GetAttribute("ff-r" .. r .. "x"), y + self:GetAttribute("ff-r" .. r .. "y"))
    gate:Show()
  end
  return
end
local r = self:GetAttribute("ff-ring")
if not r then return end
local k = self:GetAttribute("ff-r" .. r .. "n") or 0
local x, y = self:GetMousePosition()
if k < 1 or not x then return end
local dx = x * self:GetWidth() - self:GetAttribute("ff-rx")
local dy = y * self:GetHeight() - self:GetAttribute("ff-ry")
local pick
if k == 1 then
  pick = 1
elseif dx * dx + dy * dy >= self:GetAttribute("ff-dead") ^ 2 then
  local a = math.atan2(dx, dy)
  local best
  for j = 1, k do
    local off = math.abs((self:GetAttribute("ff-r" .. r .. "a" .. j) - a + math.pi) % (2 * math.pi) - math.pi)
    if not best or off < best then
      best, pick = off, j
    end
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
-- slice is), and the pie's middle waits to shut it.
G.ENTER = [[
local pie = owner:GetFrameRef("pie")
if pie:GetAttribute("ff-ring") then return end
local gate, back = owner:GetFrameRef("gate" .. r), owner:GetFrameRef("back")
local l, b, w, h = gate:GetRect()
if not l then return end
pie:SetAttribute("ff-rx", l + w / 2)
pie:SetAttribute("ff-ry", b + h / 2)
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
-- allows there, and never narrower than the step between them, so the strip has no holes.
function G.layGate(g, ux, uy, dist, half)
  for i, t in ipairs(g.tiles) do
    local along = (i - 1) * G.GATE_STEP
    local d = dist + along
    local side = max(G.GATE_STEP / 2 + 1, min(40, d * math.tan(half) * 0.8 / max(abs(ux) + abs(uy), 1)))
    t:ClearAllPoints()
    t:SetPoint("CENTER", g, "CENTER", ux * along, uy * along)
    t:SetSize(side * 2, side * 2)
  end
end

local function hideGates()
  for _, g in ipairs(G.gates) do if g:IsShown() then g:Hide() end end
end

-- What the snippets need, out of combat (else once the fight's over; last at a fight's start): each ring's macros and
-- angles and where its slice sits, for the pie's usual shape. live (the pie open at the mouse, its key held): for where
-- its slices really are, each ring turned to stay on the screen, and the gates placed there.
function G.arm(live)
  local b = P.button
  if not b or not G.header then return end
  if inCombat() then G.dirty = true return end
  G.dirty = false
  live = live or (wheel.isOpen and wheel.held and wheel.at) and true or false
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
  -- what the last arming set
  for r, old in ipairs(G.armed) do
    for j = 1, #old.items do
      b:SetAttribute("ff-r" .. r .. "a" .. j, nil)
      b:SetAttribute("ff-r" .. r .. "m" .. j, nil)
    end
    b:SetAttribute("ff-r" .. r .. "n", nil)
  end
  local armed = {}
  for r, ring in ipairs(G.ringsOf(list)) do
    local g = G.gate(r)
    if not g then break end
    local s = spots[ring.at]
    local d = sqrt(s.x * s.x + s.y * s.y)
    local out = atan2(s.x, s.y)
    if live then out = G.fit(#ring.items, out, cx + s.x, cy + s.y) end
    ring.spot, ring.angles = s, G.angles(#ring.items, out)
    b:SetAttribute("ff-r" .. r .. "n", #ring.items)
    b:SetAttribute("ff-r" .. r .. "x", s.x)
    b:SetAttribute("ff-r" .. r .. "y", s.y)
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
  b:SetAttribute("ff-reach", G.reach(usual))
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

-- The release with a ring out: the snippet's pick ran its macro in this same click; the pie closes, and the kind says
-- the rest (a spell's line, a set's talents and look).
function G.released()
  local b = P.button
  local r = b and tonumber(b:GetAttribute("ff-ring"))
  local j = b and tonumber(b:GetAttribute("ff-picked"))
  local ring = r and G.armed[r]
  local item = ring and j and j > 0 and ring.items[j] or nil
  wheel.close()
  if item then pcall(ring.kind.released, item) end
end

-- A ring's slice clicked (the pie open to click): its ring, to click; again: it folds back.
function G.sliceClick(b)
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
  try(rb.RegisterForClicks, rb, "LeftButtonUp", "RightButtonUp")
  try(rb.SetHitRectInsets, rb, -4, -4, -4, -4)
  try(rb.SetFrameLevel, rb, num(try(wheel.frame.GetFrameLevel, wheel.frame), 10) + 12)
  rb.p, rb.h, rb.delay = 0, 0, 0
  rb.label = rb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  rb.plate = rb:CreateTexture(nil, "BORDER")
  rb.plate:SetColorTexture(0, 0, 0, 1)
  rb.plate:SetPoint("TOPLEFT", rb.label, "TOPLEFT", -5, 3)
  rb.plate:SetPoint("BOTTOMRIGHT", rb.label, "BOTTOMRIGHT", 5, -3)
  rb.label:SetAlpha(0)
  rb.plate:SetAlpha(0)
  rb:SetScript("OnClick", function(self, mouse) pcall(G.click, self, mouse) end)
  rb:SetScript("OnEnter", function(self)
    self.hover = true
    if self.kind and self.kind.tip and G.cur and G.cur.mode == "tap" then pcall(self.kind.tip, self) end
  end)
  rb:SetScript("OnLeave", function(self) self.hover = false hideTooltip() end)
  rb:SetScript("OnMouseDown", function(self) self.pressed = true end)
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

-- The ring opens. held: the armed ring the snippet opened, round where it opened it; tap: the clicked slice's, round it.
-- One only (a single set): nothing to open.
function G.open(mode, ring)
  local cx, cy = wheel.centre()
  if not (wheel.frame and cx) then return end
  local slice, items, kind, rx, ry, angles
  if mode == "held" then
    slice, items, kind = sliceOf(ring.sit), ring.items, ring.kind
    local b = P.button
    rx, ry, angles = num(b:GetAttribute("ff-rx"), 0), num(b:GetAttribute("ff-ry"), 0), ring.angles
  else
    slice = G.tapSlice
    kind = slice and G.kindOf(slice.sit)
    if not kind then return end
    local ok, got = pcall(kind.items, slice.sit)
    items = ok and got or {}
    rx, ry = cx + slice.spot.x, cy + slice.spot.y
    angles = G.angles(#items, G.fit(#items, atan2(slice.spot.x, slice.spot.y), rx, ry))
  end
  if #items < 2 then return end
  G.cur = { mode = mode, ring = ring, slice = slice, rx = rx, ry = ry, angles = angles }
  local ox, oy = rx - cx, ry - cy
  local r = G.radius(#items)
  for j, item in ipairs(items) do
    local rb = G.button(j)
    if not rb then break end
    rb.item, rb.kind, rb.angle = item, kind, angles[j]
    rb.opt, rb.sit, rb.known = item.opt, item.opt, not item.grey -- a spell's: what RpActions' click and tooltip read
    rb.from = { x = ox, y = oy }
    rb.spot = { x = ox + sin(angles[j]) * r, y = oy + cos(angles[j]) * r }
    if rb.icon:SetTexture(item.icon) == false then rb.icon:SetTexture(R.ICON_DIR .. R.ICON_NONE) end
    try(rb.icon.SetDesaturated, rb.icon, item.grey and true or false)
    rb.label:SetText(item.label)
    rb.label:ClearAllPoints()
    if sin(angles[j]) >= 0 then rb.label:SetPoint("LEFT", rb, "RIGHT", 8, 0) else rb.label:SetPoint("RIGHT", rb, "LEFT", -8, 0) end
    rb.p, rb.h, rb.hover, rb.pressed = 0, 0, false, false
    rb.delay = (j - 1) * 0.03
  end
  for j = #items + 1, #G.buttons do
    local rb = G.buttons[j]
    rb.item, rb.kind, rb.opt, rb.sit, rb.p = nil, nil, nil, nil, 0
    rb:Hide()
  end
  hideTooltip()
end

-- The ring folds back (now: at once).
function G.fold(now)
  G.cur = nil
  for _, rb in ipairs(G.buttons) do
    rb.hover = false
    if rb.mouse then rb:EnableMouse(false) rb.mouse = false end
    if now then rb.p = 0 rb:Hide() end
  end
end

-- The wheel closing: the ring with it, and a clicked slice's ring forgotten.
function G.close(now)
  G.tapSlice = nil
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
  local aimed
  if c and c.mode == "held" then
    local mx, my = wheel.cursor()
    aimed = G.pick(c.angles, mx - c.rx, my - c.ry)
  end
  for j, rb in ipairs(G.buttons) do
    if rb.item then
      local t = dt
      if c and rb.delay > 0 then
        rb.delay = rb.delay - dt
        if rb.delay > 0 then t = 0 else t, rb.delay = -rb.delay, 0 end
      end
      if c then rb.p = min(1, rb.p + t / wheel.OPEN_T) else rb.p = max(0, rb.p - dt / wheel.CLOSE_T) end
      if c and c.mode == "held" then rb.hover = (j == aimed) end
      local g = (c and rb.hover) and 1 or 0
      if rb.h < g then rb.h = min(g, rb.h + dt / wheel.HOVER_T) elseif rb.h > g then rb.h = max(g, rb.h - dt / wheel.HOVER_T) end
      G.draw(rb)
    end
  end
  -- the pie behind the ring sits back (its slice in front: the ring's middle, where you came from); closing, it folds
  -- away from where it sat
  if wheel.isOpen then wheel.sendBack(c and c.slice or nil) end
end

function G.draw(rb)
  if rb.p <= 0 then
    if rb:IsShown() then rb:Hide() end
    return
  end
  if not rb:IsShown() then rb:Show() end
  local e = wheel.outBack(rb.p)
  rb:ClearAllPoints()
  rb:SetPoint("CENTER", wheel.frame, "CENTER", rb.from.x + (rb.spot.x - rb.from.x) * e, rb.from.y + (rb.spot.y - rb.from.y) * e)
  wheel.sizeRound(rb, wheel.BTN * (0.4 + 0.6 * wheel.outCubic(rb.p)) * (1 + (wheel.HOVER - 1) * rb.h), rb.h)
  rb:SetAlpha((rb.item.grey and G.GREY or 1) * wheel.outCubic(min(1, rb.p * 1.6)))
  rb.label:SetAlpha(rb.h)
  rb.plate:SetAlpha(rb.h * 0.65)
  local mouse = G.cur ~= nil and G.cur.mode == "tap" and rb.p >= wheel.MOUSE_AT
  if rb.mouse ~= mouse then
    rb.mouse = mouse
    rb:EnableMouse(mouse)
  end
end

function G.mouseOver()
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb:IsShown() and try(rb.IsMouseOver, rb, 4, -4, -4, 4) then return true end
  end
  return false
end

-- --------------------------------------------------------------- the fly-outs --

-- A fly-out situation's ring: its spells, each casting and saying its own line; one not learned yet greyed, saying so
-- under its name and in a line when picked.
G.FLYOUT = G.kind({
  match = function(sit) return type(sit.flyout) == "table" and #sit.flyout > 0 end,
  items = function(sit)
    local out = {}
    for _, opt in ipairs(sit.flyout) do
      local known = A.known(opt.spell) ~= nil
      out[#out + 1] = { label = known and opt.label or (opt.label .. ": not learned yet"), opt = opt, grey = not known,
        icon = R.ICON_DIR .. tostring(opt.icon or R.ICON_NONE), macro = known and A.castLine(opt) or nil }
    end
    return out
  end,
  -- the key let go on it: its cast ran in that same click; its line now, or why not
  released = function(item)
    if item.grey then return print_("you haven't learned " .. A.spellName(item.opt) .. " yet.") end
    local said = rp.send(item.opt.key, nil, rp.shift(), rp.alt())
    if said then print_(said) end
  end,
  -- clicked: out of combat its secure button over it cast it first (RpActions.lua); its line, or why not
  clicked = function(rb, mouse) A.optionClick(rb, mouse) end,
  tip = function(rb) wheel.tip(rb) end,
})

-- --------------------------------------------------------------------- events --

function G.event(event)
  if event == "PLAYER_REGEN_DISABLED" then
    -- the last moment our frames may change: the snippets' picture of the rings, and no gate of ours left placed
    if G.dirty or G.header then G.arm() end
    if not wheel.isOpen and not inCombat() then hideGates() end
  elseif event == "PLAYER_REGEN_ENABLED" then
    G.make()
    if G.dirty then G.arm() end
  elseif event == "PLAYER_LOGIN" then
    G.make()
  elseif G.header and not (wheel.isOpen and wheel.held) then
    -- spells learned, the sets or the voice changed: the snippets' picture of them
    G.arm()
  end
end

G.make()
local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED",
    "EQUIPMENT_SETS_CHANGED" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event) pcall(G.event, event) end)
end
