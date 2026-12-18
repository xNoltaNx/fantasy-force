-- FantasyForce RP pie, sets: the character's equipment sets by flick, from the pie's own held key (RpPie.lua), as
-- Maya's marking menus nest. The pie gains one slice, Sets, after every situation (the game's own sets, C_EquipmentSet;
-- none: no slice; one: the slice is that set). Flick out past Sets and its ring opens round it: the sets, each its own
-- picture; flick on toward one and let go: that set goes on. Let go in the ring's middle: nothing. Back to the pie's
-- middle: the ring shuts and the situations come back. A tap, then a click on Sets: the ring, to click.
--
-- The set goes on through the game's own secure command, /equipset, run by the key's own button, so it works in a
-- fight too (the game swaps only weapons there; the rest goes on, whole, once the fight ends). Nothing of ours may
-- change in a fight, so the picking is the game's: restricted snippets (SecureHandlerWrapScript) on our own protected
-- frames, which may show, move and set attributes in combat. On the key's press a snippet reads the mouse over the
-- key's button (it covers the screen and takes no mouse), and lays a strip of protected frames (the gate, mouse motion
-- only) out from the Sets slice; the mouse passing into the gate opens the ring (a snippet on its OnEnter), and a frame
-- in the pie's middle shuts it. On the release a snippet reads the direction from the ring's middle, picks the set by
-- its angle, sets the button's "/equipset <name>" and has the click act as our own button name (ffset), so the key's
-- other casts stay as they were. What the snippets need (the sets' names and angles, where Sets sits) is set out of
-- combat, last at a fight's start; the pie's own drawing only reads the button's attributes. Near the screen's edge
-- the pie's slices move round: out of combat our code lays the gate where Sets really is; in a fight the snippet
-- knows only the pie's usual shape, so there the ring opens only away from the edge.
--
-- Talents tied to a set (the character page's, ns.ff.setTalents) switch with it through ns.ff.applySetTalents, when
-- the page is there; its line says what the game makes of it (a short cast, or once the fight's over).
-- Nothing of the game's is written to: our own frames, our own attributes, the game's own calls.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWheel or not ns.rpPie or not ns.ff or not ns.ffx then return end
local rp, wheel, P, ff, x = ns.rp, ns.rpWheel, ns.rpPie, ns.ff, ns.ffx
local try, print_ = ns.try, ns.print
local num, newFrame, hideTooltip = x.num, x.newFrame, x.hideTooltip
local type, ipairs, pcall, tostring, tonumber = type, ipairs, pcall, tostring, tonumber
local sin, cos, sqrt, abs, min, max, pi, floor = math.sin, math.cos, math.sqrt, math.abs, math.min, math.max, math.pi, math.floor
local atan2 = math.atan2 or math.atan
local TAU = 2 * pi

-- DEAD: the ring's middle, where nothing is picked. RING: the ring's radius (more room for many sets). STEP: the most
-- angle between two sets, so a few sit outward from the pie, not back across it. GATE: the strip's frames, how many
-- and how far apart, out from Sets. FADE: how far the pie behind the ring fades, over FADE_T seconds.
local S = { DEAD = 16, RING = 64, STEP = 72 * pi / 180, GATES = 7, GATE_STEP = 22, FADE = 0.25, FADE_T = 0.12,
  BUTTON = "ffset", ICON = "Interface\\Icons\\INV_Chest_Cloth_17" }
ns.rpPieSets = S
S.buttons = {} -- the ring's round buttons, made once
S.armed = {} -- the sets as the snippets know them, in order
S.FIGHT_CLICK = "In a fight, hold the pie key and flick to a set: a click can't put one on there."

local function inCombat() return try(InCombatLockdown) and true or false end

-- ------------------------------------------------------------------ the sets --

-- The character's sets as the game lists them: { id, name, icon, worn }; none when the client has none.
function S.list()
  local E = C_EquipmentSet
  if type(E) ~= "table" or type(E.GetEquipmentSetIDs) ~= "function" then return {} end
  if type(E.CanUseEquipmentSets) == "function" and try(E.CanUseEquipmentSets) == false then return {} end
  local out = {}
  local ids = try(E.GetEquipmentSetIDs)
  for _, id in ipairs(type(ids) == "table" and ids or {}) do
    local name, icon, setID, worn = try(E.GetEquipmentSetInfo, id)
    if type(name) == "string" and name ~= "" then
      out[#out + 1] = { id = tonumber(setID) or id, name = name, icon = icon, worn = worn and true or false }
    end
  end
  return out
end

-- A set's talents, as the character page ties them: its short name ("Fire 0/51/0"), or nil.
function S.talentsOf(id)
  local get = ff.setTalents
  if type(get) ~= "function" then return nil end
  local ok, t = pcall(get, id)
  if not ok or not t then return nil end
  return type(t) == "table" and (t.label or "talents") or tostring(t)
end

-- The pie's Sets slice: none without sets; one set: that set, by its name and picture.
function S.slices()
  local sets = S.list()
  S.sets = sets
  if #sets == 0 then return {} end
  local sit = { key = "sets", sets = true, lines = {}, click = S.sliceClick, tip = S.tip }
  if #sets == 1 then
    sit.label, sit.texture, sit.only = sets[1].name, sets[1].icon or S.ICON, sets[1]
  else
    local worn
    for _, s in ipairs(sets) do if s.worn then worn = worn or s end end
    sit.label, sit.texture = "Sets", (worn and worn.icon) or sets[1].icon or S.ICON
  end
  return { sit }
end

-- -------------------------------------------------------------- the geometry --

-- The ring's radius for k sets: RING, more when they'd touch.
function S.radius(k)
  local step = S.stepFor(k)
  local need = (wheel.BTN + wheel.GAP) / (2 * sin(step / 2))
  return max(S.RING, k > 1 and need or 0)
end
function S.stepFor(k) return k > 0 and min(TAU / k, S.STEP) or S.STEP end

-- Each set's angle round the ring (clockwise from straight up, as the wheel's), the ring centred on the outward line
-- from the pie's middle through Sets (out: that line's angle).
function S.angles(k, out)
  local step, a = S.stepFor(k), {}
  for j = 1, k do a[j] = (out + (j - (k + 1) / 2) * step) % TAU end
  return a
end

-- The set a direction (dx, dy) from the ring's middle picks: by its angle alone; one set: it; nil in the middle.
-- Mirrors the release snippet's own pick (S.CLICK), which is what puts a set on.
function S.pick(angles, dx, dy)
  local k = #angles
  if k == 1 then return 1 end
  if dx * dx + dy * dy < S.DEAD * S.DEAD then return nil end
  local a, best, pick = atan2(dx, dy), nil, nil
  for j = 1, k do
    local off = abs((angles[j] - a + pi) % TAU - pi)
    if not best or off < best then best, pick = off, j end
  end
  return pick
end

-- Where the pie's slices sit away from any edge (the shape the snippet knows in a fight), for n slices.
function S.usualSpots(n) return wheel.layout(n, 1e4, 1e4, 2e4, 2e4) end

-- How far out from the pie's middle, past which its usual shape no longer fits on the screen (the reach).
function S.reach(spots)
  local far = 0
  for _, s in ipairs(spots) do far = max(far, sqrt(s.x * s.x + s.y * s.y)) end
  return far + wheel.BTN / 2 + wheel.MARGIN
end

-- Half the angle from Sets (the last spot) to its nearest neighbour: how wide the gate may be.
local function halfGap(spots)
  local k = #spots
  local s = spots[k]
  local a, least = atan2(s.x, s.y), pi
  for i = 1, k - 1 do
    local off = abs((atan2(spots[i].x, spots[i].y) - a + pi) % TAU - pi)
    least = min(least, off)
  end
  return max(least / 2, 0.05)
end

-- ------------------------------------------------------- the game's own snippets --
-- Restricted Lua (no function keyword, no braces): self, the key's button; owner, the header.

-- The key's click. Its press: the pie's middle (the mouse), and the gate out from Sets when the pie's usual shape fits.
-- Its release: the set picked from the ring's middle, by angle, as our own button (ffset) acting /equipset <name>.
S.CLICK = [[
local gate, back = owner:GetFrameRef("gate"), owner:GetFrameRef("back")
local k = self:GetAttribute("ff-sets") or 0
if down then
  self:SetAttribute("ff-ring", nil)
  self:SetAttribute("ff-picked", nil)
  gate:Hide()
  back:Hide()
  local x, y = self:GetMousePosition()
  if k < 1 or not x then return end
  local w, h = self:GetWidth(), self:GetHeight()
  x, y = x * w, y * h
  self:SetAttribute("ff-cx", x)
  self:SetAttribute("ff-cy", y)
  local reach = self:GetAttribute("ff-reach") or 0
  if x < reach or x > w - reach or y < reach or y > h - reach then return end
  gate:ClearAllPoints()
  gate:SetPoint("CENTER", self, "BOTTOMLEFT", x + self:GetAttribute("ff-sx"), y + self:GetAttribute("ff-sy"))
  gate:Show()
  return
end
gate:Hide()
back:Hide()
if k < 1 or not self:GetAttribute("ff-ring") then return end
local x, y = self:GetMousePosition()
if not x then return end
local dx = x * self:GetWidth() - self:GetAttribute("ff-rx")
local dy = y * self:GetHeight() - self:GetAttribute("ff-ry")
local pick
if k == 1 then
  pick = 1
elseif dx * dx + dy * dy >= self:GetAttribute("ff-dead") ^ 2 then
  local a = math.atan2(dx, dy)
  local best
  for j = 1, k do
    local off = math.abs((self:GetAttribute("ff-sa" .. j) - a + math.pi) % (2 * math.pi) - math.pi)
    if not best or off < best then
      best, pick = off, j
    end
  end
end
if not pick then
  self:SetAttribute("ff-picked", 0)
  return
end
self:SetAttribute("ff-picked", pick)
self:SetAttribute("*macrotext-ffset", "/equipset " .. self:GetAttribute("ff-set" .. pick))
return "ffset"
]]

-- The mouse passing into the gate: the ring opens, round the gate's middle (where Sets is), and the pie's middle
-- waits to shut it.
S.ENTER = [[
local pie = owner:GetFrameRef("pie")
if pie:GetAttribute("ff-ring") then return end
local gate, back = owner:GetFrameRef("gate"), owner:GetFrameRef("back")
local l, b, w, h = gate:GetRect()
if not l then return end
pie:SetAttribute("ff-rx", l + w / 2)
pie:SetAttribute("ff-ry", b + h / 2)
pie:SetAttribute("ff-ring", 1)
back:ClearAllPoints()
back:SetPoint("CENTER", pie, "BOTTOMLEFT", pie:GetAttribute("ff-cx"), pie:GetAttribute("ff-cy"))
back:Show()
]]

-- Back in the pie's middle: the ring shuts.
S.BACK = [[
owner:GetFrameRef("pie"):SetAttribute("ff-ring", nil)
self:Hide()
]]

-- ------------------------------------------------------------ the secure frames --

-- Made once, out of combat (a fight at load: once it's over): the header, the gate's strip, the pie's middle; the key's
-- button stretched over the screen (it still takes no mouse) so a snippet can read the mouse over it.
function S.make()
  if S.header then return S.header end
  local b = P.button or P.make()
  if not b or inCombat() then return nil end
  if type(SecureHandlerWrapScript) ~= "function" or type(SecureHandlerSetFrameRef) ~= "function" then return nil end
  local h = newFrame("Frame", "FantasyForceRpPieSecure", UIParent, "SecureHandlerBaseTemplate")
  local gate = newFrame("Frame", "FantasyForceRpPieGate", UIParent, "SecureFrameTemplate")
  local back = newFrame("Frame", "FantasyForceRpPieBack", UIParent, "SecureFrameTemplate")
  if not (h and gate and back) then return nil end
  b:ClearAllPoints()
  b:SetAllPoints(UIParent)
  for _, f in ipairs({ gate, back }) do
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:Hide()
  end
  gate:SetSize(2, 2)
  back:SetSize(wheel.DEAD * 2, wheel.DEAD * 2)
  S.motion(back)
  S.tiles = {}
  for i = 1, S.GATES do
    local t = newFrame("Frame", "FantasyForceRpPieGate" .. i, gate, "SecureFrameTemplate")
    if not t then return nil end
    S.motion(t)
    S.tiles[i] = t
    SecureHandlerWrapScript(t, "OnEnter", h, S.ENTER)
  end
  SecureHandlerSetFrameRef(h, "pie", b)
  SecureHandlerSetFrameRef(h, "gate", gate)
  SecureHandlerSetFrameRef(h, "back", back)
  SecureHandlerWrapScript(back, "OnEnter", h, S.BACK)
  SecureHandlerWrapScript(b, "OnClick", h, S.CLICK)
  b:SetAttribute("*type-" .. S.BUTTON, "macro")
  b:SetAttribute("ff-dead", S.DEAD)
  S.header, S.gate, S.back = h, gate, back
  S.arm()
  return h
end

-- A frame the mouse passes into (OnEnter) whose clicks fall through to what's under it.
function S.motion(f)
  if f.SetMouseMotionEnabled then
    try(f.SetMouseMotionEnabled, f, true)
    try(f.SetMouseClickEnabled, f, false)
  else
    f:EnableMouse(true)
  end
end

-- The gate's strip out along (ux, uy) from Sets, each frame as wide as the gap to Sets' neighbours allows there, and
-- never narrower than the step between them, so the strip has no holes.
function S.layGate(ux, uy, dist, half)
  for i, t in ipairs(S.tiles or {}) do
    local along = (i - 1) * S.GATE_STEP
    local d = dist + along
    local side = max(S.GATE_STEP / 2 + 1, min(40, d * math.tan(half) * 0.8 / max(abs(ux) + abs(uy), 1)))
    t:ClearAllPoints()
    t:SetPoint("CENTER", S.gate, "CENTER", ux * along, uy * along)
    t:SetSize(side * 2, side * 2)
  end
end

-- What the snippets need, for the pie's usual shape: the sets' names and angles, where Sets sits, how far the shape
-- reaches. Out of combat only (else once the fight's over); last at a fight's start.
function S.arm()
  local b = P.button
  if not b or not S.header then return end
  if inCombat() then S.dirty = true return end
  S.dirty = false
  local sets = S.list()
  S.sets = sets
  local k = #sets
  for j = 1, max(k, #S.armed) do
    b:SetAttribute("ff-set" .. j, sets[j] and sets[j].name or nil)
    b:SetAttribute("ff-sa" .. j, nil)
  end
  S.armed = sets
  b:SetAttribute("ff-sets", k)
  if k == 0 then return end
  local spots = S.usualSpots(#rp.list() + 1)
  local s = spots[#spots]
  S.aim(s, spots, 0, 0)
  b:SetAttribute("ff-reach", S.reach(spots))
end

-- Sets at spot s among spots (offsets from the pie's middle at cx, cy): its ring's angles, and the gate laid out from
-- it (for the snippets; and our own gate, placed there, out of combat).
function S.aim(s, spots, cx, cy, place)
  local b = P.button
  local d = sqrt(s.x * s.x + s.y * s.y)
  local ux, uy = d > 0 and s.x / d or 0, d > 0 and s.y / d or 1
  S.ringAngles = S.angles(#S.armed, atan2(s.x, s.y))
  for j, a in ipairs(S.ringAngles) do b:SetAttribute("ff-sa" .. j, a) end
  b:SetAttribute("ff-sx", s.x)
  b:SetAttribute("ff-sy", s.y)
  S.layGate(ux, uy, d, halfGap(spots))
  if place then
    S.gate:ClearAllPoints()
    S.gate:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx + s.x, cy + s.y)
    S.gate:Show()
  end
end

-- ------------------------------------------------------------- with the pie --

-- The key going down opened the pie: out of combat, the gate goes where Sets really is (near an edge the slices move
-- round), the angles with it; in a fight the snippet has placed it already, for the usual shape.
function S.pressed()
  S.tapOpen, S.fight = false, inCombat()
  if not S.header or inCombat() or #S.armed == 0 then return end
  local b = S.sliceButton()
  if not (b and wheel.isOpen and wheel.held and wheel.at) then
    S.gate:Hide()
    return
  end
  local spots = {}
  for i = 1, #wheel.list do spots[i] = wheel.slices[i].spot end
  S.aim(b.spot, spots, wheel.at.x, wheel.at.y, true)
end

-- The key's press closed the pie (it was open): no ring this time.
function S.cancelled()
  if S.gate and not inCombat() then S.gate:Hide() end
end

-- The Sets slice's button in the pie now, or nil.
function S.sliceButton()
  for i = 1, #(wheel.list or {}) do
    local b = wheel.slices[i]
    if b and b.sit and b.sit.sets then return b end
  end
  return nil
end

-- While the key is held: whether the ring is out (the game's snippets say, on the key's button).
function S.held()
  local b = P.button
  return (wheel.isOpen and wheel.held and b and b:GetAttribute("ff-ring")) and true or false
end

-- The release with the ring out: what the snippet picked has gone on (its /equipset ran in this same click); the rest
-- after a fight, and its talents.
function S.released()
  local b = P.button
  local j = b and tonumber(b:GetAttribute("ff-picked"))
  local set = j and j > 0 and S.armed[j] or nil
  wheel.close()
  if set then S.wentOn(set, true) end
end

-- After a set was put on: in a fight, the armour the game kept off goes on once it's over; its tied talents switch.
-- Says only what needs saying, in one line.
function S.wentOn(set, byKey)
  local said = {}
  if inCombat() and byKey then
    S.pendingSet = set
    if S.armourLeft(set.id) then said[#said + 1] = set.name .. ": the rest once the fight's over." end
  end
  local apply = ff.applySetTalents
  if type(apply) == "function" then
    local ok, line = pcall(apply, set.id)
    if ok and type(line) == "string" and line ~= "" then said[#said + 1] = line end
  end
  if #said > 0 then print_(table.concat(said, " ")) end
end

-- Whether a set has armour still to go on (anything but the weapons differs from what's worn).
local WEAPONS = { [16] = true, [17] = true, [18] = true }
function S.armourLeft(id)
  local items = try(C_EquipmentSet.GetItemIDs, id)
  if type(items) ~= "table" then return false end
  for slot = 1, 19 do
    local want = tonumber(items[slot])
    if not WEAPONS[slot] and want and want > 1 and try(GetInventoryItemID, "player", slot) ~= want then return true end
  end
  return false
end

-- The fight over: a set picked in it goes on whole, if it isn't yet.
function S.finish()
  local set = S.pendingSet
  S.pendingSet = nil
  if not set then return end
  local _, _, _, worn = try(C_EquipmentSet.GetEquipmentSetInfo, set.id)
  if not worn then try(C_EquipmentSet.UseEquipmentSet, set.id) end
end

-- Sets clicked (the pie open to click): its ring, to click; one set: it goes on.
function S.sliceClick(b, mouse)
  local sit = b.sit
  if sit.only then return S.clickSet(sit.only) end
  if S.tapOpen then
    S.tapOpen = false
    return
  end
  S.tapOpen = true
end

-- A set clicked in the ring: out of combat it goes on, its talents with it, and the pie closes; in a fight only the
-- key's own button may put one on, so it says how.
function S.clickSet(set)
  if inCombat() then return print_(S.FIGHT_CLICK) end
  try(C_EquipmentSet.UseEquipmentSet, set.id)
  wheel.close()
  S.wentOn(set, false)
end

-- The Sets slice's tooltip (the pie open to click).
function S.tip(tt, s)
  try(tt.SetText, tt, s.label)
  if s.only then
    try(tt.AddLine, tt, "Click: put it on.", 1, 0.82, 0, true)
  else
    local names = {}
    for _, set in ipairs(S.sets or {}) do names[#names + 1] = set.name end
    try(tt.AddLine, tt, table.concat(names, ", "), 1, 1, 1, true)
    try(tt.AddLine, tt, "Click: your sets, to click. Held key: flick to Sets, then to a set.", 1, 0.82, 0, true)
  end
  try(tt.Show, tt)
end

-- ------------------------------------------------------------------ the ring --

-- The ring's middle on the screen: while held, where the snippet opened it; else round the Sets slice.
function S.ringCentre()
  local b = P.button
  if S.mode == "held" and b then return num(b:GetAttribute("ff-rx"), 0), num(b:GetAttribute("ff-ry"), 0) end
  local sb, at = S.sliceButton(), wheel.at
  local cx, cy = wheel.centre()
  if sb and cx then return cx + sb.spot.x, cy + sb.spot.y end
  return 0, 0
end

function S.isOpen() return S.mode ~= nil end

-- A ring button: the wheel's round look, the set's name beside it when picked.
function S.button(j)
  local rb = S.buttons[j]
  if rb then return rb end
  rb = newFrame("Button", nil, wheel.frame)
  if not rb then return nil end
  wheel.roundButton(rb, S.ICON, wheel.ICON_FRAC, wheel.CROP)
  try(rb.RegisterForClicks, rb, "LeftButtonUp")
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
  rb:SetScript("OnClick", function(self) if self.set and S.mode == "tap" then pcall(S.clickSet, self.set) end end)
  rb:SetScript("OnEnter", function(self) self.hover = true end)
  rb:SetScript("OnLeave", function(self) self.hover = false hideTooltip() end)
  rb:EnableMouse(false)
  rb:Hide()
  S.buttons[j] = rb
  return rb
end

-- The ring opens: the sets fly out from the ring's middle (held: where the snippet opened it; tap: round Sets).
function S.open(mode)
  local sets = S.armed
  if #sets < 2 or not wheel.frame then return end
  S.mode = mode
  local rx, ry = S.ringCentre()
  local cx, cy = wheel.centre()
  local ox, oy = rx - num(cx, 0), ry - num(cy, 0)
  local sb = S.sliceButton()
  local out = sb and atan2(sb.spot.x, sb.spot.y) or 0
  local angles = (mode == "held" and S.ringAngles and #S.ringAngles == #sets) and S.ringAngles or S.angles(#sets, out)
  S.openAngles = angles
  local r = S.radius(#sets)
  for j, set in ipairs(sets) do
    local rb = S.button(j)
    if not rb then break end
    rb.set, rb.angle = set, angles[j]
    rb.from = { x = ox, y = oy }
    rb.spot = { x = ox + sin(angles[j]) * r, y = oy + cos(angles[j]) * r }
    rb.icon:SetTexture(set.icon or S.ICON)
    local t = S.talentsOf(set.id)
    rb.label:SetText(set.name .. (t and " + talents" or ""))
    rb.label:ClearAllPoints()
    if sin(angles[j]) >= 0 then rb.label:SetPoint("LEFT", rb, "RIGHT", 8, 0) else rb.label:SetPoint("RIGHT", rb, "LEFT", -8, 0) end
    rb.p, rb.h, rb.hover = 0, 0, false
    rb.delay = (j - 1) * 0.03
  end
  for j = #sets + 1, #S.buttons do
    S.buttons[j].set, S.buttons[j].p = nil, 0
    S.buttons[j]:Hide()
  end
  hideTooltip()
end

-- The ring folds back (now: at once).
function S.close(now)
  S.mode, S.tapOpen = nil, false
  for _, rb in ipairs(S.buttons) do
    rb.hover = false
    if rb.mouse then rb:EnableMouse(false) rb.mouse = false end
    if now then rb.p = 0 rb:Hide() end
  end
end

-- One frame: the ring follows the game's say-so (held) or the click (tap), each set a step nearer out or in, the one
-- the mouse is toward picked; the pie behind fades while it's out.
function S.step(dt)
  local want = nil
  if wheel.isOpen then
    if wheel.held then
      if S.held() then want = "held" end
    elseif S.tapOpen then
      want = "tap"
    end
  end
  if want ~= S.mode then
    if want then S.open(want) else S.close() end
  end
  local open = S.mode ~= nil
  -- the set the mouse is toward, while held
  local aimed
  if S.mode == "held" and S.openAngles then
    local mx, my = wheel.cursor()
    local rx, ry = S.ringCentre()
    aimed = S.pick(S.openAngles, mx - rx, my - ry)
  end
  for j, rb in ipairs(S.buttons) do
    if rb.set then
      local t = dt
      if open and rb.delay > 0 then
        rb.delay = rb.delay - dt
        if rb.delay > 0 then t = 0 else t, rb.delay = -rb.delay, 0 end
      end
      if open then rb.p = min(1, rb.p + t / wheel.OPEN_T) else rb.p = max(0, rb.p - dt / wheel.CLOSE_T) end
      if S.mode == "held" then rb.hover = (j == aimed) end
      local g = (open and rb.hover) and 1 or 0
      if rb.h < g then rb.h = min(g, rb.h + dt / wheel.HOVER_T) elseif rb.h > g then rb.h = max(g, rb.h - dt / wheel.HOVER_T) end
      S.draw(rb)
    end
  end
  -- the pie behind the ring fades (Sets itself stays: the ring's middle)
  local sb = S.sliceButton()
  local goal = open and S.FADE or 1
  for i = 1, #(wheel.list or {}) do
    local b = wheel.slices[i]
    local target = (b == sb) and 1 or goal
    local f = b.fade or 1
    if f ~= target then
      local stepF = dt / S.FADE_T * (1 - S.FADE)
      if f < target then f = min(target, f + stepF) else f = max(target, f - stepF) end
      if dt <= 0 then f = target end
      b.fade = f
      b.drawnP = nil -- drawn again at its new fade
    end
  end
end

function S.draw(rb)
  if rb.p <= 0 then
    if rb:IsShown() then rb:Hide() end
    return
  end
  if not rb:IsShown() then rb:Show() end
  local e = wheel.outBack(rb.p)
  rb:ClearAllPoints()
  rb:SetPoint("CENTER", wheel.frame, "CENTER", rb.from.x + (rb.spot.x - rb.from.x) * e, rb.from.y + (rb.spot.y - rb.from.y) * e)
  wheel.sizeRound(rb, wheel.BTN * (0.4 + 0.6 * wheel.outCubic(rb.p)) * (1 + (wheel.HOVER - 1) * rb.h), rb.h)
  rb:SetAlpha(wheel.outCubic(min(1, rb.p * 1.6)))
  rb.label:SetAlpha(rb.h)
  rb.plate:SetAlpha(rb.h * 0.65)
  local mouse = S.mode == "tap" and rb.p >= wheel.MOUSE_AT
  if rb.mouse ~= mouse then
    rb.mouse = mouse
    rb:EnableMouse(mouse)
  end
end

function S.mouseOver()
  for _, rb in ipairs(S.buttons) do
    if rb.set and rb:IsShown() and try(rb.IsMouseOver, rb, 4, -4, -4, 4) then return true end
  end
  return false
end

-- --------------------------------------------------------------------- events --

function S.event(event)
  if event == "PLAYER_REGEN_DISABLED" then
    -- the last moment our frames may change: the snippets' picture of the sets, and no ring of ours left placed
    if S.dirty or S.header then S.arm() end
    if S.gate and not wheel.isOpen and not inCombat() then S.gate:Hide() end
  elseif event == "PLAYER_REGEN_ENABLED" then
    S.make()
    if S.dirty then S.arm() end
    S.finish()
  elseif event == "PLAYER_LOGIN" then
    S.make()
  else
    -- the sets changed, or the gear: the snippets' picture of them
    if S.header then S.arm() end
  end
end

S.make()
local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "EQUIPMENT_SETS_CHANGED" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event) pcall(S.event, event) end)
end
