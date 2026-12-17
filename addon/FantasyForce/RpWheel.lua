-- FantasyForce RP lines, the wheel: one round Fantasy Force icon that floats on the screen (drag it anywhere), and the
-- situations fanning out round it when it's clicked, each a round button with the game's picture for it. Click a
-- situation: a random line. Right-click: pick one. Shift-click: to your group. Escape, the icon again or a click
-- anywhere else closes it. Sending, the picker, the editor and /rp are RpChat.lua's; the lines are RpLines.lua's.
--
-- Hidden until /rp (the whole guild runs this addon); shown or not is kept per character (FantasyForceCharDB.rpIcon),
-- where it sits for the account (FantasyForceDB.windows.RpIcon).
-- The wheel moves by one OnUpdate on its own frame, as FavorsFx does: each button placed, sized and faded every frame
-- while it opens, closes or eases under the mouse. Nothing takes the mouse but our own buttons, nothing is hooked, and
-- no game frame is written to.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.RpLines then return end
local rp, R = ns.rp, ns.RpLines
local wheel = {}
ns.rpWheel = wheel

local type, ipairs, pairs, pcall = type, ipairs, pairs, pcall
local sin, cos, sqrt, floor, min, max, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.pi

-- ------------------------------------------------------------------ the layout --
-- Sizes in the game's UI units. BTN: a situation's button; ICON: the Fantasy Force icon; GAP: the least room between two
-- buttons; R_MIN, R1_MAX: the inner ring's radius, smallest and largest; MARGIN: kept clear at the screen's edge.
wheel.BTN, wheel.ICON, wheel.GAP, wheel.R_MIN, wheel.R1_MAX, wheel.MARGIN, wheel.RINGS = 40, 48, 8, 74, 130, 6, 6

local TAU = 2 * pi
local SAMPLES = 180 -- directions tried round a ring, 2 degrees apart

-- Angles run clockwise from straight up (0), as a clock's hand: x = r sin a, y = r cos a (y up, as the game's).
local function spot(r, a) return { x = r * sin(a), y = r * cos(a) } end

-- The longest run of directions at radius r where a whole button fits on the screen: nil (none), "all", or its first
-- angle and its span.
local function openArc(r, cx, cy, sw, sh)
  local m = wheel.BTN / 2 + wheel.MARGIN
  local fits = {}
  local all, any = true, false
  for i = 0, SAMPLES - 1 do
    local a = i * TAU / SAMPLES
    local x, y = cx + r * sin(a), cy + r * cos(a)
    fits[i] = x >= m and x <= sw - m and y >= m and y <= sh - m
    all, any = all and fits[i], any or fits[i]
  end
  if all then return "all" end
  if not any then return nil end
  -- start just after a direction that doesn't fit, so a run is never cut at angle 0
  local start = 0
  while fits[start] do start = start + 1 end
  local best, bestLen, runAt, runLen = nil, 0, nil, 0
  for k = 1, SAMPLES do
    local i = (start + k) % SAMPLES
    if fits[i] then
      if runLen == 0 then runAt = i end
      runLen = runLen + 1
      if runLen > bestLen then best, bestLen = runAt, runLen end
    else
      runLen = 0
    end
  end
  return best * TAU / SAMPLES, (bestLen - 1) * TAU / SAMPLES
end

-- How many buttons a ring at radius r holds, and its arc.
local function capacity(r, cx, cy, sw, sh)
  local step = wheel.BTN + wheel.GAP
  local a, span = openArc(r, cx, cy, sw, sh)
  if not a then return 0 end
  if a == "all" then return floor(TAU * r / step), "all" end
  return floor(r * span / step) + 1, a, span
end

-- How far angle a is from straight up.
local function fromTop(a)
  a = a % TAU
  return min(a, TAU - a)
end

-- k buttons on a ring at radius r over its arc (a, span; "all": the full circle), into out.
local function place(out, k, r, a, span)
  if k <= 0 then return end
  if a == "all" then
    for i = 0, k - 1 do out[#out + 1] = spot(r, i * TAU / k) end
    return
  end
  local least = (wheel.BTN + wheel.GAP) / r
  local each = k > 1 and span / (k - 1) or 0
  local easy = least * 1.1 -- a few buttons sit a comfortable step apart, centred in the arc
  local first = a
  if k > 1 and (k - 1) * easy <= span then
    each = easy
    first = a + (span - (k - 1) * easy) / 2
  elseif k == 1 then
    first = a + span / 2
  end
  local last = first + (k - 1) * each
  -- the end nearer the top goes first, so the first situation sits as high as it can
  if fromTop(last) < fromTop(first) then first, each = last, -each end
  for i = 0, k - 1 do out[#out + 1] = spot(r, first + i * each) end
end

-- Where n buttons go round an icon at (cx, cy) on a screen sw x sh: { { x, y } } offsets from the icon, in order. The
-- fewest rings, the smallest that hold them: one even ring round the icon, starting straight up and going clockwise;
-- near an edge, arcs on the open side, rings further out when one isn't enough.
function wheel.layout(n, cx, cy, sw, sh)
  local out = {}
  if n <= 0 then return out end
  local ringStep = wheel.BTN + wheel.GAP
  for rings = 1, wheel.RINGS do
    for r1 = wheel.R_MIN, wheel.R1_MAX, 2 do
      local caps, total = {}, 0
      for j = 1, rings do
        local cap, a, span = capacity(r1 + (j - 1) * ringStep, cx, cy, sw, sh)
        caps[j] = { cap = cap, a = a, span = span }
        total = total + cap
      end
      if total >= n then
        local left = n
        for j = 1, rings do
          local k = min(left, caps[j].cap)
          place(out, k, r1 + (j - 1) * ringStep, caps[j].a, caps[j].span)
          left = left - k
        end
        return out
      end
    end
  end
  -- a screen too small for them all: one ring round the icon
  place(out, n, max(wheel.R_MIN, n * ringStep / TAU), "all")
  return out
end
