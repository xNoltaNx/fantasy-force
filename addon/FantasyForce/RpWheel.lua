-- FantasyForce RP lines, the wheel: one round Fantasy Force icon that floats on the screen (drag it anywhere), and the
-- situations fanning out round it when it's clicked, each a round button with the game's picture for it. Until a
-- character keeps a voice, clicking the icon opens the voice wizard's welcome instead (and the wheel after Keep). Click
-- a situation: a random line, to /say or your group (Lines to in /ff options or the editor, or the small chip under
-- the middle when tapped open with the Wheel key).
-- Shift: the other way. Alt: emote only. Right-click: pick one. Escape, the icon again or a click anywhere else
-- closes it. Sending, the picker, the editor and /rp are RpChat.lua's; the lines are RpLines.lua's.
--
-- Hidden until /rp (the whole guild runs this addon); shown or not is kept per character (FantasyForceCharDB.rpIcon),
-- where it sits for the account (FantasyForceDB.windows.RpIcon).
-- The wheel moves by one OnUpdate on its own frame, as FavorsFx does: each button placed, sized and faded every frame
-- while it opens, closes or eases under the mouse. Nothing takes the mouse but our own buttons, nothing is hooked, and
-- no game frame is written to.
-- The same wheel opens at the mouse as the RP pie (RpPie.lua's key): while the key is held the slices take no mouse
-- and the direction from the middle picks one (wheel.aim), as Maya's marking menus; a small mark in the middle shows
-- the dead zone, where nothing is picked.

local addonName, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.RpLines or not ns.ff or not ns.ffx then return end
local rp, R, ff, x = ns.rp, ns.RpLines, ns.ff, ns.ffx
local ui, panel = ff.ui, ff.panel
local try, print_ = ns.try, ns.print
local num, initDB, newFrame, hideTooltip = x.num, x.initDB, x.newFrame, x.hideTooltip
local wheel = {}
ns.rpWheel = wheel

local type, ipairs, pairs, pcall, tostring, rawget = type, ipairs, pairs, pcall, tostring, rawget
local sin, cos, sqrt, floor, min, max, pi, abs = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.pi, math.abs
local atan2 = math.atan2 or math.atan -- the game's Lua 5.1 has atan2; 5.3 (the tests') takes two to atan

local function isSecret(v)
  if type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

local function safeNum(v, fallback)
  if isSecret(v) then return fallback end
  return num(v, fallback)
end

-- ------------------------------------------------------------------ the layout --
-- Sizes in the game's UI units. BTN: a situation's button; ICON: the Fantasy Force icon; GAP: the least room between two
-- buttons; R_MIN, R1_MAX: the inner ring's radius, smallest and largest; MARGIN: kept clear at the screen's edge.
wheel.BTN, wheel.ICON, wheel.GAP, wheel.R_MIN, wheel.R1_MAX, wheel.MARGIN, wheel.RINGS = 40, 48, 8, 74, 200, 6, 6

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

-- ------------------------------------------------------------- the pick --
-- DEAD: the dead zone's radius round the pie's middle, where nothing is picked; TIE: two slices this near one angle
-- (rings near an edge) go by which ring the mouse is nearer; DOT: the glint pointing the way, across.
wheel.DEAD, wheel.TIE, wheel.DOT = 20, 0.15, 12
-- How dark the disc under the pie's middle ring is, open.
wheel.HUB_DARK = 0.6
-- The pie set back behind a ring opened from one of its slices (a fly-out's spells or the pie's Sets: RpPieRing.lua),
-- as a marking menu's depths (the Director, 17 Dec: "more transparent on the depth you're not at"): its slices but that
-- one, and its own middle, fade to BACK_ALPHA and go grey, over BACK_T; the slice the ring opened from stays in front,
-- where you came from. BACK_ALPHA measured on the screen (the Sets Live's frame 668, gold rims as CIE L* off the pie's
-- dark backing): the ring's stand 69 off it; at 0.25 the pie behind stood 28 (0.38 of the ring's, the frame the
-- Director marked); at 0.1 it stands 14 (0.21), its faintest rim 8, clearly behind yet still there; at 0.07 the
-- faintest drops to 5.
wheel.BACK_ALPHA, wheel.BACK_T = 0.1, 0.12
wheel.back, wheel.backTo, wheel.front, wheel.frontDim = 0, 0, nil, false

-- Sends the pie back behind a ring round slice b; nil brings it forward again. dimFront: a 2nd-level sub-nest is open,
-- so b dims back with the rest of the main pie too. Eased each frame (wheel.step).
function wheel.sendBack(b, dimFront)
  if b then wheel.backTo, wheel.front, wheel.frontDim = 1, b, dimFront and true or false
  else wheel.backTo, wheel.frontDim = 0, false end
end

-- Which slice the direction (dx, dy) from the middle picks, as Maya's marking menus: by its angle alone, however far
-- out the mouse goes; nil inside the dead zone. spots: the slices' offsets, in order. Its index, or nil.
function wheel.pick(spots, dx, dy)
  local d = sqrt(dx * dx + dy * dy)
  if d < wheel.DEAD then return nil end
  local a = atan2(dx, dy)
  local diffs, least = {}, nil
  for i, s in ipairs(spots) do
    local off = (atan2(s.x, s.y) - a + pi) % TAU - pi
    diffs[i] = abs(off)
    if not least or diffs[i] < diffs[least] then least = i end
  end
  if not least then return nil end
  -- a slice on another ring at nearly the same angle: the ring nearer the mouse
  local best, r0 = least, sqrt(spots[least].x ^ 2 + spots[least].y ^ 2)
  local bestGap = abs(r0 - d)
  for i, s in ipairs(spots) do
    local r = sqrt(s.x * s.x + s.y * s.y)
    if i ~= least and diffs[i] <= diffs[least] + wheel.TIE and abs(r - r0) > wheel.BTN / 2 and abs(r - d) < bestGap then
      best, bestGap = i, abs(r - d)
    end
  end
  return best
end

-- -------------------------------------------------------------------- the look --
local MEDIA = "Interface\\AddOns\\" .. (type(addonName) == "string" and addonName or "FantasyForce") .. "\\Media\\"
wheel.ICON_TEX, wheel.RING_TEX, wheel.DISC_TEX = MEDIA .. "Icon", MEDIA .. "RpRing", MEDIA .. "RpDisc"
wheel.CHIP_TEX, wheel.CHIP_ICONS_TEX = MEDIA .. "RpChip", MEDIA .. "RpChipIcons"

-- The RP button's own sound (the Director's pick, 17 Dec: parchment and gold; tools/make-rp-sound.mjs): an open as the
-- situations fan out, a close as they fold back, each from a bag of takes so a button pressed often doesn't tire. Never
-- the same take twice running; the fifth open is the rare one, about one press in four. The bags are RpSound.lua's,
-- shared with the voice wizard (which opens and closes with them too).
function wheel.openSound() if ns.rpSound then ns.rpSound.play("open") end end
function wheel.closeSound() if ns.rpSound then ns.rpSound.play("close") end end
-- The picture under the ring, as a fraction of the button: a game icon's square corners stay under the ring's opaque
-- band (tools/make-rp-wheel-art.mjs); the Fantasy Force icon is round already. CROP trims a game icon's own border.
wheel.ICON_FRAC, wheel.LOGO_FRAC, wheel.CROP = 0.65, 0.7, 0.07
-- Under the mouse a button grows to HOVER; pressed, its ring and picture shrink to PRESS. BACKING: the dark disc behind
-- the open wheel, how dark.
wheel.HOVER, wheel.PRESS, wheel.BACKING = 1.15, 0.9, 0.45
-- How far open (0..1) a button is before it takes the mouse.
wheel.MOUSE_AT = 0.7
-- Seconds: one button's grow, and the stagger from the first button to the last; closing is the same played back,
-- faster; a button easing larger under the mouse. The whole opening: OPEN_T + OPEN_SPREAD.
wheel.OPEN_T, wheel.OPEN_SPREAD, wheel.CLOSE_T, wheel.CLOSE_SPREAD, wheel.HOVER_T = 0.18, 0.1, 0.1, 0.05, 0.08

local function clamp01(u) return u < 0 and 0 or (u > 1 and 1 or u) end
local function outCubic(u) return 1 - (1 - u) ^ 3 end
local function outBack(u) local k = 1.4 u = u - 1 return 1 + (k + 1) * u * u * u + k * u * u end
local function smooth(u) return u * u * (3 - 2 * u) end

local function paintColor(tex, r, g, b, a)
  if tex.SetColorTexture then
    tex:SetColorTexture(r, g, b, a)
  else
    tex:SetTexture("Interface\\Buttons\\WHITE8X8")
    try(tex.SetVertexColor, tex, r, g, b, a)
  end
end

-- tex's picture, drawn smooth at any size (the Director, 23 Dec: jagged circles): trilinear, so a big picture drawn small
-- goes through its smaller copies, and never snapped to whole pixels, which steps a circle's edge. An older client's
-- SetTexture takes only the path. Returns what SetTexture did (false: a picture this client lacks).
function wheel.smoothTex(tex, path)
  -- Never pass "TRILINEAR" to SetTexture: Forever 1.60.1 (build 71619) crashes Disk Queue 0 on BLP icons (FileData 132320).
  local found = tex:SetTexture(path)

  try(tex.SetSnapToPixelGrid, tex, false)
  try(tex.SetTexelSnappingBias, tex, 0)
  return found
end
local smoothTex = wheel.smoothTex

-- A round button's look: a warm glow behind it (under the mouse), its picture, and the gold ring over the picture.
local function roundButton(b, picture, frac, crop)
  b.glow = b:CreateTexture(nil, "BACKGROUND")
  b.glow:SetPoint("CENTER", b, "CENTER", 0, 0)
  smoothTex(b.glow, wheel.DISC_TEX)
  try(b.glow.SetVertexColor, b.glow, 1, 0.8, 0.35, 1)
  try(b.glow.SetBlendMode, b.glow, "ADD")
  b.glow:SetAlpha(0)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
  smoothTex(b.icon, picture)
  if crop then b.icon:SetTexCoord(crop, 1 - crop, crop, 1 - crop) end
  b.ring = b:CreateTexture(nil, "OVERLAY")
  b.ring:SetPoint("CENTER", b, "CENTER", 0, 0)
  smoothTex(b.ring, wheel.RING_TEX)
  local cd = newFrame("Cooldown", nil, b, "CooldownFrameTemplate")
  if cd then
    cd:SetPoint("CENTER", b.icon, "CENTER", 0, 0)
    try(cd.SetDrawSwipe, cd, true)
    try(cd.SetDrawEdge, cd, false)
    try(cd.SetDrawBling, cd, false)
    try(cd.SetSwipeTexture, cd, wheel.DISC_TEX)
    try(cd.SetSwipeColor, cd, 0, 0, 0, 0.72)
    try(cd.SetFrameLevel, cd, num(try(b.GetFrameLevel, b), 1) + 1)
    cd:Hide()
    b.cooldown = cd
  end
  b.frac = frac
end

-- A round button s across: its ring and picture (smaller while pressed), and its glow at g (0..1).
local function sizeRound(b, s, g)
  b:SetSize(s, s)
  local inner = s * (b.pressed and wheel.PRESS or 1)
  b.ring:SetSize(inner, inner)
  b.icon:SetSize(inner * b.frac, inner * b.frac)
  if b.cooldown then b.cooldown:SetSize(inner * b.frac, inner * b.frac) end
  b.glow:SetSize(s * 1.7, s * 1.7)
  b.glow:SetAlpha((g or 0) * 0.6)
end

-- A picture greyed by g (0: its colour, 1: grey), eased where the client can (SetDesaturation, as Forever's own
-- transmog frame uses), else at half way.
local function greyed(tex, g)
  if tex.SetDesaturation then try(tex.SetDesaturation, tex, g) else try(tex.SetDesaturated, tex, g >= 0.5) end
end

-- Shared with the fly-out (RpActions.lua): one look for every round button.
wheel.roundButton, wheel.sizeRound, wheel.outCubic, wheel.outBack = roundButton, sizeRound, outCubic, outBack
wheel.greyed, wheel.smooth = greyed, smooth

-- ---------------------------------------------------------- the hover pill --
-- One shared floating Warcraft gold-trimmed obsidian pill on UIParent at TOOLTIP strata (above every pie slice,
-- ring button, bubble rim, count badge, and sub-pip). Shared across Level 0, Level 1, and Level 2 with smart
-- outward non-overlapping placement against sibling buttons, sub-pips, connecting beads, and open parent/child
-- bubble discs. Zero mouse capture, zero idle OnUpdate, zero taint.
wheel.PILL_FONT = "Fonts\\FRIZQT__.TTF"
wheel.PILL_FONT_SIZE = 13
wheel.PILL_PAD_X, wheel.PILL_PAD_Y = 12, 6
wheel.PILL_MIN_W, wheel.PILL_MIN_H = 38, 26
wheel.PILL_GAP, wheel.PILL_GAP_V, wheel.PILL_MARGIN, wheel.PILL_LEVEL = 12, 10, 12, 200
wheel.PILL_FRAME_TEX = MEDIA .. "BtnPillFrame"
wheel.PILL_FILL_TEX = MEDIA .. "BtnFill"

local function makePillNineSlice(parent, texPath)
  local u1, u2, v1, v2 = 14 / 128, 114 / 128, 14 / 48, 34 / 48
  local function mk(ul, ur, vt, vb)
    local t = parent:CreateTexture(nil, "BORDER", nil, 2)
    t:SetTexture(texPath)
    t:SetTexCoord(ul, ur, vt, vb)
    return t
  end
  local tl, t, tr = mk(0, u1, 0, v1), mk(u1, u2, 0, v1), mk(u2, 1, 0, v1)
  local l, r = mk(0, u1, v1, v2), mk(u2, 1, v1, v2)
  local bl, b, br = mk(0, u1, v2, 1), mk(u1, u2, v2, 1), mk(u2, 1, v2, 1)
  tl:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
  tr:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
  bl:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
  br:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
  t:SetPoint("TOPLEFT", tl, "TOPRIGHT", 0, 0)
  t:SetPoint("TOPRIGHT", tr, "TOPLEFT", 0, 0)
  b:SetPoint("BOTTOMLEFT", bl, "BOTTOMRIGHT", 0, 0)
  b:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT", 0, 0)
  l:SetPoint("TOPLEFT", tl, "BOTTOMLEFT", 0, 0)
  l:SetPoint("BOTTOMLEFT", bl, "TOPLEFT", 0, 0)
  r:SetPoint("TOPRIGHT", tr, "BOTTOMRIGHT", 0, 0)
  r:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT", 0, 0)
  local pieces = { tl, t, tr, l, r, bl, b, br }
  local slice = { tl = tl, t = t, tr = tr, l = l, r = r, bl = bl, b = b, br = br, pieces = pieces }
  function slice:layout(w, h)
    local c = max(2, min(7, floor(h * 0.36), floor(w * 0.34)))
    tl:SetSize(c, c)
    tr:SetSize(c, c)
    bl:SetSize(c, c)
    br:SetSize(c, c)
    t:SetHeight(c)
    b:SetHeight(c)
    l:SetWidth(c)
    r:SetWidth(c)
  end
  function slice:tint(red, green, blue, alpha)
    for _, tex in ipairs(pieces) do try(tex.SetVertexColor, tex, red, green, blue, alpha) end
  end
  return slice
end

function wheel.makeHoverPill()
  if wheel.hoverPill ~= nil then return wheel.hoverPill or nil end
  local p = newFrame("Frame", "FantasyForceRpHoverPill", UIParent)
  wheel.hoverPill = p or false
  if not p then return nil end
  p:EnableMouse(false)
  if p.SetMouseMotionEnabled then try(p.SetMouseMotionEnabled, p, false) end
  if p.SetMouseClickEnabled then try(p.SetMouseClickEnabled, p, false) end
  try(p.SetFrameStrata, p, "TOOLTIP")
  try(p.SetFrameLevel, p, wheel.PILL_LEVEL)
  p:SetSize(80, wheel.PILL_MIN_H)
  p.shadow = p:CreateTexture(nil, "BACKGROUND", nil, -2)
  paintColor(p.shadow, 0.01, 0.008, 0.005, 0.78)
  p.shadow:SetPoint("TOPLEFT", p, "TOPLEFT", -2, 1)
  p.shadow:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 2, -3)
  p.outerRim = p:CreateTexture(nil, "BACKGROUND", nil, -1)
  paintColor(p.outerRim, 0.05, 0.035, 0.02, 0.94)
  p.outerRim:SetPoint("TOPLEFT", p, "TOPLEFT", -1, 1)
  p.outerRim:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 1, -1)
  p.fill = p:CreateTexture(nil, "BACKGROUND", nil, 0)
  p.fill:SetTexture(wheel.PILL_FILL_TEX)
  p.fill:SetPoint("TOPLEFT", p, "TOPLEFT", 1.5, -1.5)
  p.fill:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -1.5, 1.5)
  try(p.fill.SetVertexColor, p.fill, 0.075, 0.058, 0.042, 0.96)
  p.sheen = p:CreateTexture(nil, "BORDER", nil, 0)
  paintColor(p.sheen, 1, 0.88, 0.56, 0.16)
  p.sheen:SetPoint("TOPLEFT", p, "TOPLEFT", 4, -2)
  p.sheen:SetPoint("TOPRIGHT", p, "TOPRIGHT", -4, -2)
  p.sheen:SetHeight(2)
  p.frameSlice = makePillNineSlice(p, wheel.PILL_FRAME_TEX)
  p.frameSlice:layout(80, wheel.PILL_MIN_H)
  p.frameSlice:tint(0.92, 0.74, 0.36, 0.98)
  local pip = newFrame("Frame", nil, p)
  if pip then
    pip:EnableMouse(false)
    pip:SetSize(8, 8)
    pip.disc = pip:CreateTexture(nil, "ARTWORK")
    pip.disc:SetAllPoints(pip)
    smoothTex(pip.disc, wheel.DISC_TEX)
    try(pip.disc.SetVertexColor, pip.disc, 0.10, 0.07, 0.04, 0.95)
    pip.ring = pip:CreateTexture(nil, "OVERLAY")
    pip.ring:SetAllPoints(pip)
    smoothTex(pip.ring, wheel.RING_TEX)
    try(pip.ring.SetVertexColor, pip.ring, 1, 0.88, 0.48, 1)
    pip:Hide()
    p.groupPip = pip
  end
  local txt = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  try(txt.SetDrawLayer, txt, "OVERLAY", 2)
  local ok, set = pcall(txt.SetFont, txt, wheel.PILL_FONT, wheel.PILL_FONT_SIZE, "SLUG")
  if not ok or set == false then pcall(txt.SetFont, txt, wheel.PILL_FONT, wheel.PILL_FONT_SIZE, "") end
  try(txt.SetJustifyH, txt, "CENTER")
  try(txt.SetJustifyV, txt, "MIDDLE")
  try(txt.SetWordWrap, txt, false)
  try(txt.SetShadowOffset, txt, 1, -1)
  try(txt.SetShadowColor, txt, 0, 0, 0, 0.96)
  txt:SetTextColor(1, 0.902, 0.60, 1)
  txt:SetPoint("CENTER", p, "CENTER", 0, 0)
  p.text = txt
  p.isGroup = false
  p:Hide()
  return p
end

local function pillFrameCenter(f, fallbackX, fallbackY)
  if f and type(f.GetCenter) == "function" then
    local ok, fx, fy = pcall(f.GetCenter, f)
    if ok and type(fx) == "number" and type(fy) == "number" and not isSecret(fx) and not isSecret(fy) then
      return fx, fy
    end
  end
  return fallbackX, fallbackY
end

local function pillRectsOverlap(al, ab, ar, at, bl, bb, br, bt)
  return al < br and bl < ar and ab < bt and bb < at
end

local function pillRectHitsCircle(l, b, r, t, cx, cy, rad)
  local nx = max(l, min(cx, r))
  local ny = max(b, min(cy, t))
  local dx, dy = cx - nx, cy - ny
  return dx * dx + dy * dy < rad * rad
end

local function collectPillObstacles(btn, cx, cy, ringR, opts)
  local hardRects, hardCircles, softRects = {}, {}, {}
  local wcx, wcy = wheel.centre()
  wcx, wcy = safeNum(wcx, cx), safeNum(wcy, cy)
  local level = opts.level
  local G = ns.rpPieRing

  local function addBtn(o, isHard, isSelf)
    if not o then return end
    local fx, fy
    if o.spot then fx, fy = wcx + o.spot.x, wcy + o.spot.y end
    local ox, oy = pillFrameCenter(o, fx, fy)
    if not (ox and oy) then return end
    local bw = safeNum(try(o.GetWidth, o), wheel.BTN)
    if bw < wheel.BTN then bw = wheel.BTN end
    local half = (isSelf and max(wheel.BTN * wheel.HOVER / 2, bw / 2) or (bw / 2)) + 3
    local dst = isHard and hardRects or softRects
    dst[#dst + 1] = { ox - half, oy - half, ox + half, oy + half }
    if o.subPip and o.subPip:IsShown() then
      local spx, spy = pillFrameCenter(o.subPip)
      if not spx and o.angle then
        local pr = wheel.BTN / 2 + 2
        spx, spy = ox + sin(o.angle) * pr, oy + cos(o.angle) * pr
      end
      if spx and spy then dst[#dst + 1] = { spx - 7.5, spy - 7.5, spx + 7.5, spy + 7.5 } end
    end
    if o.countBadge and o.countBadge:IsShown() then
      local cbx, cby = pillFrameCenter(o.countBadge)
      if cbx and cby then
        local cw = safeNum(try(o.countBadge.GetWidth, o.countBadge), 18) / 2 + 2
        local ch = safeNum(try(o.countBadge.GetHeight, o.countBadge), 18) / 2 + 2
        dst[#dst + 1] = { cbx - cw, cby - ch, cbx + cw, cby + ch }
      end
    end
  end

  local function addBeads(bubFrame, sx, sy, bx, by, rad)
    if bubFrame and bubFrame:IsShown() and type(bubFrame.beads) == "table" then
      for _, bead in ipairs(bubFrame.beads) do
        if bead and bead:IsShown() then
          local ex, ey = pillFrameCenter(bead)
          if ex and ey then
            local br = safeNum(try(bead.GetWidth, bead), 16) / 2 + 3
            hardCircles[#hardCircles + 1] = { ex, ey, br }
          end
        end
      end
    end
    if sx and sy and bx and by and rad and G and type(G.BEADS) == "table" then
      local tx, ty = sx - bx, sy - by
      local d = sqrt(tx * tx + ty * ty)
      local ux, uy = d > 0 and tx / d or 0, d > 0 and ty / d or -1
      local from, to = rad, max(rad, d - wheel.BTN * wheel.HOVER / 2)
      for _, spec in ipairs(G.BEADS) do
        local at = from + (to - from) * spec[2]
        hardCircles[#hardCircles + 1] = { bx + ux * at, by + uy * at, spec[1] / 2 + 3 }
      end
    end
  end

  addBtn(btn, true, true)
  if ringR and ringR > 0 then
    hardCircles[#hardCircles + 1] = { cx, cy, ringR + 2 }
  end

  local curSlice = G and G.cur and G.cur.slice or nil
  for i = 1, #(wheel.list or {}) do
    local s = wheel.slices[i]
    if s and s ~= btn and s:IsShown() then
      local isHard = (level == 0) or (s == curSlice)
      addBtn(s, isHard, false)
    end
  end
  if level == 0 then
    hardCircles[#hardCircles + 1] = { wcx, wcy, max(wheel.DEAD, wheel.ICON / 2) + 4 }
    if wheel.chip and wheel.chip:IsShown() and safeNum(try(wheel.chip.GetAlpha, wheel.chip), 0) > 0.05 then
      local chx, chy = pillFrameCenter(wheel.chip)
      if chx and chy then
        local chw = safeNum(try(wheel.chip.GetWidth, wheel.chip), wheel.CHIP_W) / 2 + 3
        local chh = safeNum(try(wheel.chip.GetHeight, wheel.chip), wheel.CHIP_H) / 2 + 3
        hardRects[#hardRects + 1] = { chx - chw, chy - chh, chx + chw, chy + chh }
      end
    end
  end

  if G and G.cur then
    local cur = G.cur
    for _, rb in ipairs(G.buttons or {}) do
      if rb and rb ~= btn and rb.item and rb:IsShown() then addBtn(rb, true, false) end
    end
    if cur.geo then
      if level ~= 1 then hardCircles[#hardCircles + 1] = { cur.rx, cur.ry, cur.geo.R + 3 } end
      local sx, sy
      if cur.slice then
        local fsx, fsy = cur.slice.spot and (wcx + cur.slice.spot.x) or nil, cur.slice.spot and (wcy + cur.slice.spot.y) or nil
        sx, sy = pillFrameCenter(cur.slice, fsx, fsy)
      end
      addBeads(G.bub, sx, sy, cur.rx, cur.ry, cur.geo.R)
    end
  end

  if G and G.sub then
    local sub = G.sub
    for _, sb in ipairs(G.subButtons or {}) do
      if sb and sb ~= btn and sb.item then
        if sb:IsShown() then
          addBtn(sb, true, false)
        elseif sb.spot then
          local ox, oy = wcx + sb.spot.x, wcy + sb.spot.y
          local half = wheel.BTN / 2 + 3
          hardRects[#hardRects + 1] = { ox - half, oy - half, ox + half, oy + half }
        end
      end
    end
    if sub.geo then
      if level ~= 2 then hardCircles[#hardCircles + 1] = { sub.rx, sub.ry, sub.geo.R + 3 } end
      local px, py
      if sub.parentBtn then
        local fpx, fpy = sub.parentBtn.spot and (wcx + sub.parentBtn.spot.x) or nil,
          sub.parentBtn.spot and (wcy + sub.parentBtn.spot.y) or nil
        px, py = pillFrameCenter(sub.parentBtn, fpx, fpy)
      end
      addBeads(G.subBub, px, py, sub.rx, sub.ry, sub.geo.R)
    end
  end

  for _, r in ipairs(opts.avoidRects or {}) do
    hardRects[#hardRects + 1] = { r.l or r[1], r.b or r[2], r.r or r[3], r.t or r[4] }
  end
  for _, c in ipairs(opts.avoidCircles or {}) do
    hardCircles[#hardCircles + 1] = { c.x or c[1], c.y or c[2], c.r or c[3] }
  end
  return hardRects, hardCircles, softRects
end

function wheel.hideHoverPill()
  local p = wheel.hoverPill
  if not p then return end
  p._cacheKey = nil
  p._rect = nil
  p.owner = nil
  if p:IsShown() then p:Hide() end
end

function wheel.showHoverPill(btn, text, opts)
  if not btn or type(text) ~= "string" or text == "" then
    wheel.hideHoverPill()
    return
  end
  local p = wheel.makeHoverPill()
  if not p then return end
  opts = type(opts) == "table" and opts or {}
  local isGroup = opts.isGroup and true or false
  local wcx, wcy = wheel.centre()
  local cx = safeNum(opts.cx, safeNum(wcx, 0))
  local cy = safeNum(opts.cy, safeNum(wcy, 0))
  local ringR = safeNum(opts.ringR, 0)
  local fbX = btn.spot and (safeNum(wcx, cx) + btn.spot.x) or cx
  local fbY = btn.spot and (safeNum(wcy, cy) + btn.spot.y) or cy
  local bx, by = pillFrameCenter(btn, fbX, fbY)
  if not (bx and by) then
    wheel.hideHoverPill()
    return
  end

  local G = ns.rpPieRing
  local cacheKey = tostring(btn) .. "|" .. text .. "|" .. (isGroup and "1" or "0")
    .. "|" .. floor(bx + 0.5) .. "," .. floor(by + 0.5)
    .. "|" .. floor(cx + 0.5) .. "," .. floor(cy + 0.5) .. "," .. floor(ringR + 0.5)
    .. "|" .. (G and G.cur and "C" or "") .. (G and G.sub and "S" or "")
  if p._cacheKey == cacheKey and p:IsShown() then return end

  p.isGroup = isGroup
  p.owner = btn
  p.text:SetWidth(0)
  p.text:SetText(text)
  local tw = safeNum(try(p.text.GetStringWidth, p.text), 0)
  if tw <= 0 then tw = #text * 7 end
  local th = safeNum(try(p.text.GetStringHeight, p.text), 13)
  if th < 12 then th = 12 end
  local pipW, pipGap = 8, 5
  local cw = isGroup and (tw + pipGap + pipW) or tw
  local pw = max(wheel.PILL_MIN_W, floor(cw + 2 * wheel.PILL_PAD_X + 0.5))
  local ph = max(wheel.PILL_MIN_H, floor(th + 2 * wheel.PILL_PAD_Y + 0.5))
  if pw % 2 == 1 then pw = pw + 1 end
  if ph % 2 == 1 then ph = ph + 1 end
  p:SetSize(pw, ph)
  p.frameSlice:layout(pw, ph)

  if isGroup then
    try(p.fill.SetVertexColor, p.fill, 0.145, 0.098, 0.048, 0.96)
    paintColor(p.sheen, 1, 0.90, 0.56, 0.24)
    p.frameSlice:tint(1, 0.86, 0.44, 1)
    p.text:SetTextColor(1, 0.94, 0.72, 1)
    if p.groupPip then
      local ox = floor((pw - cw) / 2 + 0.5)
      p.text:ClearAllPoints()
      p.text:SetPoint("LEFT", p, "LEFT", ox, 0)
      p.groupPip:ClearAllPoints()
      p.groupPip:SetPoint("LEFT", p, "LEFT", ox + floor(tw + 0.5) + pipGap, 0)
      p.groupPip:Show()
    end
  else
    try(p.fill.SetVertexColor, p.fill, 0.075, 0.058, 0.042, 0.96)
    paintColor(p.sheen, 1, 0.88, 0.56, 0.16)
    p.frameSlice:tint(0.92, 0.74, 0.36, 0.98)
    p.text:SetTextColor(1, 0.902, 0.60, 1)
    p.text:ClearAllPoints()
    p.text:SetPoint("CENTER", p, "CENTER", 0, 0)
    if p.groupPip then p.groupPip:Hide() end
  end

  local sw = safeNum(try(UIParent.GetWidth, UIParent), 1024)
  local sh = safeNum(try(UIParent.GetHeight, UIParent), 768)
  local margin = wheel.PILL_MARGIN
  local halfW, halfH = pw / 2, ph / 2
  local minX, maxX = margin + halfW, max(margin + halfW, sw - margin - halfW)
  local minY, maxY = margin + halfH, max(margin + halfH, sh - margin - halfH)
  local function clampPos(x, y)
    return max(minX, min(maxX, x)), max(minY, min(maxY, y))
  end

  local hardRects, hardCircles, softRects = collectPillObstacles(btn, cx, cy, ringR, opts)
  local function evalPos(px, py)
    local l, b, r, t = px - halfW, py - halfH, px + halfW, py + halfH
    local hHits, sHits = 0, 0
    for i = 1, #hardRects do
      local o = hardRects[i]
      if pillRectsOverlap(l, b, r, t, o[1], o[2], o[3], o[4]) then hHits = hHits + 1 end
    end
    for i = 1, #hardCircles do
      local c = hardCircles[i]
      if pillRectHitsCircle(l, b, r, t, c[1], c[2], c[3]) then hHits = hHits + 1 end
    end
    for i = 1, #softRects do
      local o = softRects[i]
      if pillRectsOverlap(l, b, r, t, o[1], o[2], o[3], o[4]) then sHits = sHits + 1 end
    end
    return hHits, sHits
  end

  local dx, dy = bx - cx, by - cy
  local d = sqrt(dx * dx + dy * dy)
  local ux, uy = d > 0.01 and dx / d or 0, d > 0.01 and dy / d or 1
  local gap = wheel.PILL_GAP
  local gapV = wheel.PILL_GAP_V or 10
  local btnReach = wheel.BTN * wheel.HOVER / 2
  local reachR, reachL, reachT, reachB = btnReach, btnReach, btnReach, btnReach
  if btn.subPip and btn.subPip:IsShown() and btn.angle then
    local spx, spy = sin(btn.angle) * (wheel.BTN / 2 + 2), cos(btn.angle) * (wheel.BTN / 2 + 2)
    reachR = max(reachR, spx + 6)
    reachL = max(reachL, -spx + 6)
    reachT = max(reachT, spy + 6)
    reachB = max(reachB, -spy + 6)
  end

  local yBelow = min(by - reachB, ringR > 0 and (cy - ringR) or (by - reachB)) - gapV
  local yAbove = max(by + reachT, ringR > 0 and (cy + ringR) or (by + reachT)) + gapV
  local yNear = max(by - halfH, min(cy, by + halfH))
  local rimX = ringR > 0 and sqrt(max(0, ringR * ringR - (yNear - cy) * (yNear - cy))) or 0
  local xRight = max(bx + reachR, ringR > 0 and (cx + rimX) or (bx + reachR)) + gap
  local xLeft = min(bx - reachL, ringR > 0 and (cx - rimX) or (bx - reachL)) - gap

  local primary
  if uy < -0.65 then primary = "BOTTOM"
  elseif uy > 0.65 then primary = "TOP"
  elseif ux >= 0 then primary = "RIGHT"
  else primary = "LEFT" end

  local bestX, bestY, bestHard, bestSoft, bestCost
  local function consider(rawX, rawY, tier)
    local px, py = clampPos(rawX, rawY)
    local hHits, sHits = evalPos(px, py)
    local dist = sqrt((px - bx) * (px - bx) + (py - by) * (py - by))
    local cost = tier * 40 + dist
    if not bestHard or hHits < bestHard
      or (hHits == bestHard and (sHits < bestSoft or (sHits == bestSoft and cost < bestCost))) then
      bestX, bestY, bestHard, bestSoft, bestCost = px, py, hHits, sHits, cost
    end
    return hHits == 0 and sHits == 0
  end

  local function sideBase(side)
    if side == "BOTTOM" then return bx, yBelow - halfH
    elseif side == "TOP" then return bx, yAbove + halfH
    elseif side == "RIGHT" then return xRight + halfW, by
    else return xLeft - halfW, by end
  end

  local px0, py0 = sideBase(primary)
  local done = consider(px0, py0, 0)

  if not done then
    if primary == "BOTTOM" or primary == "TOP" then
      local sy = primary == "BOTTOM" and (yBelow - halfH) or (yAbove + halfH)
      local stepY = primary == "BOTTOM" and -10 or 10
      for _, shift in ipairs({ 18, 28, 42, 58 }) do
        if consider(bx + shift + halfW, sy, 1) then done = true break end
        if consider(bx - shift - halfW, sy, 1) then done = true break end
      end
      if not done then
        for _, shift in ipairs({ 0, 28, 48 }) do
          if consider(bx + shift + (shift > 0 and halfW or 0), sy + stepY, 1.5) then done = true break end
          if shift > 0 and consider(bx - shift - halfW, sy + stepY, 1.5) then done = true break end
        end
      end
    else
      local sx = primary == "RIGHT" and (xRight + halfW) or (xLeft - halfW)
      for _, shift in ipairs({ 20, 36, 52 }) do
        if consider(sx, by + shift, 1) then done = true break end
        if consider(sx, by - shift, 1) then done = true break end
      end
    end
  end

  if not done then
    local sides = {
      { name = "TOP",    dot = uy },
      { name = "BOTTOM", dot = -uy },
      { name = "RIGHT",  dot = ux },
      { name = "LEFT",   dot = -ux },
    }
    table.sort(sides, function(a, b) return a.dot > b.dot end)
    for _, s in ipairs(sides) do
      if s.name ~= primary then
        local sx, sy = sideBase(s.name)
        if consider(sx, sy, 2) then done = true break end
        if s.name == "TOP" or s.name == "BOTTOM" then
          for _, shf in ipairs({ 24, 44 }) do
            if consider(sx + shf, sy, 2.2) then done = true break end
            if consider(sx - shf, sy, 2.2) then done = true break end
          end
        else
          for _, shf in ipairs({ 24, 44 }) do
            if consider(sx, sy + shf, 2.2) then done = true break end
            if consider(sx, sy - shf, 2.2) then done = true break end
          end
        end
        if done then break end
      end
    end
  end

  if bestHard > 0 then
    local baseA = atan2(ux, uy)
    local extras = ringR > 0 and { 4, 18, 36, 58 } or { 2, 18, 36, 58 }
    for _, extra in ipairs(extras) do
      for k = 0, 12 do
        local signs = k == 0 and { 0 } or { k, -k }
        for _, sg in ipairs(signs) do
          local a = baseA + sg * (pi / 12)
          local rdx, rdy = sin(a), cos(a)
          local bext = abs(rdx) * halfW + abs(rdy) * halfH
          local tx, ty
          if ringR > 0 then
            local dist = ringR + gap + bext + extra
            tx, ty = cx + rdx * dist, cy + rdy * dist
          else
            local dist = btnReach + gap + bext + extra
            tx, ty = bx + rdx * dist, by + rdy * dist
          end
          consider(tx, ty, 3)
        end
      end
      if bestHard == 0 then break end
    end
  end

  local finalX, finalY = clampPos(floor(bestX + 0.5), floor(bestY + 0.5))
  p:ClearAllPoints()
  p:SetPoint("CENTER", UIParent, "BOTTOMLEFT", finalX, finalY)
  try(p.SetFrameStrata, p, "TOOLTIP")
  try(p.SetFrameLevel, p, wheel.PILL_LEVEL)
  p._cacheKey = cacheKey
  p._rect = { finalX - halfW, finalY - halfH, finalX + halfW, finalY + halfH }
  if not p:IsShown() then p:Show() end
  local tipped, tt = wheel.tipped, GameTooltip
  if tipped and tt and try(tt.IsShown, tt) and try(tt.IsOwned, tt, tipped) then
    pcall(wheel.placeTip, tt, tipped)
  end
end

local function isSliceGroup(s)
  if type(s) ~= "table" then return false end
  if s.talk or s.sets then return true end
  if type(s.flyout) == "table" and #s.flyout > 0 then return true end
  local G = ns.rpPieRing
  if G and type(G.kindOf) == "function" and G.kindOf(s) ~= nil then return true end
  return false
end

local function isRingBtnGroup(rb)
  if type(rb) ~= "table" then return false end
  if type(rb.subItems) == "table" and #rb.subItems > 0 then return true end
  if type(rb.item) == "table" and rb.item.isTalkBucket then return true end
  return false
end

local function cursorNearBtn(btn, mx, my, hitR)
  if not (btn and btn:IsShown() and mx and my) then return false end
  local sx, sy = pillFrameCenter(btn)
  if not (sx and sy) then return false end
  return (mx - sx) * (mx - sx) + (my - sy) * (my - sy) <= hitR * hitR
end

-- Synchronizes wheel.hoverPill with whichever Level-2, Level-1, or Level-0 button is currently hovered/aimed
-- in both Tap and Hold-Swipe modes (including nested category buttons whose sub-bubble is open!).
function wheel.syncHoverPill()
  if not wheel.isOpen then
    wheel.hideHoverPill()
    return
  end
  local G = ns.rpPieRing
  local cur = G and G.cur or nil
  local sub = G and G.sub or nil
  local mx, my
  if wheel.held then mx, my = wheel.cursor() end

  if sub then
    for _, sb in ipairs(G.subButtons or {}) do
      if sb and sb.item and sb.hover and sb:IsShown() then
        wheel.showHoverPill(sb, sb.item.label or (sb.label and sb.label:GetText()) or "", {
          cx = sub.rx, cy = sub.ry, ringR = (sub.geo and sub.geo.R) or 0, isGroup = false, level = 2,
        })
        return
      end
    end
    if sub.mode == "held" and sub.parentBtn and sub.parentBtn.item and cur then
      local dead = (sub.geo and sub.geo.dead) or G.DEAD or 16
      local inSubDead = mx and my and ((mx - sub.rx) ^ 2 + (my - sub.ry) ^ 2 < dead * dead)
      if not inSubDead and cursorNearBtn(sub.parentBtn, mx, my, G.SLICE_HIT or 29) then
        wheel.showHoverPill(sub.parentBtn, sub.parentBtn.item.label or "", {
          cx = cur.rx, cy = cur.ry, ringR = (cur.geo and cur.geo.R) or 0,
          isGroup = isRingBtnGroup(sub.parentBtn), level = 1,
        })
        return
      end
    end
  end

  if cur then
    local twoRing = cur.geo and cur.geo.twoRing and not sub
    for _, rb in ipairs(G.buttons or {}) do
      if rb and rb.item and rb.hover and rb:IsShown() then
        if twoRing then
          wheel.hideHoverPill()
          return
        end
        wheel.showHoverPill(rb, rb.item.label or (rb.label and rb.label:GetText()) or "", {
          cx = cur.rx, cy = cur.ry, ringR = (cur.geo and cur.geo.R) or 0,
          isGroup = isRingBtnGroup(rb), level = 1,
        })
        return
      end
    end
    if cur.mode == "held" and not sub and cur.slice and cur.slice.sit then
      local dead = (cur.geo and cur.geo.dead) or G.DEAD or 16
      local inCurDead = mx and my and ((mx - cur.rx) ^ 2 + (my - cur.ry) ^ 2 < dead * dead)
      if not inCurDead and cursorNearBtn(cur.slice, mx, my, G.SLICE_HIT or 29) then
        local wcx, wcy = wheel.centre()
        wheel.showHoverPill(cur.slice, cur.slice.sit.label or "", {
          cx = wcx, cy = wcy, ringR = 0, isGroup = isSliceGroup(cur.slice.sit), level = 0,
        })
        return
      end
    end
  end

  if not (wheel.held and cur) then
    local wcx, wcy = wheel.centre()
    for i = 1, #(wheel.list or {}) do
      local b = wheel.slices[i]
      if b and b.sit and b.hover and b:IsShown() then
        wheel.showHoverPill(b, b.sit.label or (b.label and b.label:GetText()) or "", {
          cx = wcx, cy = wcy, ringR = 0, isGroup = isSliceGroup(b.sit), level = 0,
        })
        return
      end
    end
  end

  wheel.hideHoverPill()
end

-- 3-slice dark obsidian + gold-rimmed capsule from RpChip.tga (shared by the centre Say/Group chip and reagent count
-- badges so both speak the exact same visual language with zero new .tga files).
local function pillCapsule(b, h, s)
  local th = h + 2 * s
  local cap = th / 2
  b.capL = b:CreateTexture(nil, "BORDER")
  b.capL:SetTexture(wheel.CHIP_TEX)
  b.capL:SetTexCoord(0, 0.25, 0, 1)
  b.capL:SetSize(cap, th)
  b.capL:SetPoint("LEFT", b, "LEFT", -s, 0)
  b.mid = b:CreateTexture(nil, "BORDER")
  b.mid:SetTexture(wheel.CHIP_TEX)
  b.mid:SetTexCoord(0.25, 0.75, 0, 1)
  b.mid:SetPoint("TOPLEFT", b, "TOPLEFT", cap - s, s)
  b.mid:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -(cap - s), -s)
  b.capR = b:CreateTexture(nil, "BORDER")
  b.capR:SetTexture(wheel.CHIP_TEX)
  b.capR:SetTexCoord(0.75, 1, 0, 1)
  b.capR:SetSize(cap, th)
  b.capR:SetPoint("RIGHT", b, "RIGHT", s, 0)
  b.rim = { b.capL, b.mid, b.capR }
end

-- Reagent count badge perched at the bottom-right rim of a slice or nested bubble button: a dark obsidian pill with a
-- crisp gold rim (reusing RpChip.tga + RpDisc.tga, matching the centre Say pill - no new .tga files) so counts read at
-- a glance over busy spell icons. Auto-widens from a round pip (1 digit) to a compact pill (2 digits / 99+); flips to
-- coral-red on dark crimson-tinted obsidian with a red-gold rim at 0.
wheel.COUNT_H, wheel.COUNT_SHADOW, wheel.COUNT_PAD = 18, 2, 5.5
wheel.COUNT_OFF_X, wheel.COUNT_OFF_Y = 3, -3

function wheel.addCount(b)
  local badge = newFrame("Frame", nil, b)
  if not badge then return nil end
  badge:EnableMouse(false)
  try(badge.SetFrameLevel, badge, num(try(b.GetFrameLevel, b), 1) + 4)
  badge:SetSize(wheel.COUNT_H, wheel.COUNT_H)
  badge:SetPoint("BOTTOMRIGHT", b.ring, "BOTTOMRIGHT", wheel.COUNT_OFF_X, wheel.COUNT_OFF_Y)
  pillCapsule(badge, wheel.COUNT_H, wheel.COUNT_SHADOW)
  badge.bg = badge:CreateTexture(nil, "ARTWORK")
  smoothTex(badge.bg, wheel.DISC_TEX)
  badge.bg:SetPoint("TOPLEFT", badge, "TOPLEFT", 2, -2)
  badge.bg:SetPoint("BOTTOMRIGHT", badge, "BOTTOMRIGHT", -2, 2)
  local c = badge:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
  try(c.SetDrawLayer, c, "OVERLAY", 2)
  local path, size = try(c.GetFont, c)
  if type(path) == "string" and num(size, 0) > 0 then
    try(c.SetFont, c, path, 12, "OUTLINE")
  end
  try(c.SetShadowOffset, c, 1, -1)
  try(c.SetShadowColor, c, 0, 0, 0, 0.95)
  try(c.SetJustifyH, c, "CENTER")
  try(c.SetJustifyV, c, "MIDDLE")
  c:SetPoint("CENTER", badge, "CENTER", 0, 0)
  c:Hide()
  badge:Hide()
  badge.text = c
  b.countBadge = badge
  b.count = c
  return c
end

-- Talk's Smart Context mark (RpContextSmart.lua): a small Compass & Quill at its top right, on the slice a flick north
-- and a release (or a click) fires it from. Made when first needed, part of the slice's own picture: no mouse of its own.
wheel.PIP, wheel.PIP_TEX = 14, MEDIA .. "RpContextPip"
function wheel.setContextPip(b, s)
  local on = type(s) == "table" and s.talk and ns.rpContextSmart ~= nil and ns.rpPieTalk ~= nil
  local pip = b.contextPip
  if on and not pip then
    pip = b:CreateTexture(nil, "OVERLAY")
    try(pip.SetDrawLayer, pip, "OVERLAY", 3)
    smoothTex(pip, wheel.PIP_TEX)
    pip:SetSize(wheel.PIP, wheel.PIP)
    pip:SetPoint("TOPRIGHT", b.ring, "TOPRIGHT", 1, 1)
    b.contextPip = pip
  end
  if not pip then return end
  if on then pip:Show() else pip:Hide() end
end

function wheel.formatCount(n)
  n = floor(num(n, 0))
  if n > 99 then return "99+" end
  if n < 0 then n = 0 end
  return tostring(n)
end

function wheel.setCount(b, s)
  local badge = b and b.countBadge
  local c = b and b.count
  if not (badge and c) then return end
  local info
  if type(s) == "table" and s.campfire and type(s.count) == "number" then
    info = { count = s.count, name = s.name }
  else
    local A = ns.rpActions
    info = A and A.reagentInfo and A.reagentInfo(s) or nil
  end
  if not info or info.waived then
    c:SetText("")
    c:Hide()
    badge:Hide()
    return
  end
  local text = wheel.formatCount(info.count)
  c:SetText(text)
  local tw = num(try(c.GetStringWidth, c), #text * 6)
  local w = max(wheel.COUNT_H, floor(tw + 2 * wheel.COUNT_PAD + 0.5))
  badge:SetSize(w, wheel.COUNT_H)
  if w > wheel.COUNT_H then badge.mid:Show() else badge.mid:Hide() end
  if info.count > 0 then
    c:SetTextColor(1, 0.97, 0.88)
    for _, t in ipairs(badge.rim) do try(t.SetVertexColor, t, 0.96, 0.94, 0.90, 1) end
    try(badge.bg.SetVertexColor, badge.bg, 0.04, 0.03, 0.02, 0.55)
  else
    c:SetTextColor(1, 0.42, 0.42)
    for _, t in ipairs(badge.rim) do try(t.SetVertexColor, t, 1, 0.56, 0.46, 1) end
    try(badge.bg.SetVertexColor, badge.bg, 0.42, 0.05, 0.05, 0.52)
  end
  c:Show()
  badge:Show()
end

local CRAFTING_PROFS = {
  alchemy = true, blacksmithing = true, enchanting = true, engineering = true,
  leatherworking = true, tailoring = true, smelting = true, cooking = true, firstaid = true,
}

function wheel.profSwapLine(s)
  if type(s) ~= "table" or s.flyout or not CRAFTING_PROFS[s.key] then return nil end
  if type(ff.setForProfession) ~= "function" then return nil end
  local ok, set = pcall(ff.setForProfession, s.key)
  if not ok or type(set) ~= "table" or type(set.name) ~= "string" or set.name == "" then return nil end
  local look
  if type(ff.setLook) == "function" and set.id ~= nil then
    local lok, got = pcall(ff.setLook, set.id)
    if lok and type(got) == "table" and type(got.name) == "string" and got.name ~= "" then look = got end
  end
  if look then return "In town: equips " .. set.name .. " + " .. look.name end
  return "In town: equips " .. set.name
end

function wheel.reagentLine(s)
  local A = ns.rpActions
  local info = A and A.reagentInfo and A.reagentInfo(s) or nil
  if not info or info.waived then return nil end
  local head = info.group and "Group reagent: " or "Reagent: "
  local text = head .. info.name .. " (" .. tostring(info.count) .. ")"
  if info.count > 0 then return text, 0.85, 0.85, 0.85 end
  return text, 1, 0.35, 0.35
end

-- Secret-safe spell/item cooldown lookup for any pie slice, ring option, or camping/placeable kit.
function wheel.cooldownOf(target)
  if type(target) ~= "table" then return nil, nil, nil end
  if target.flyout or target.talk or target.sets then return nil, nil, nil end
  local A = ns.rpActions
  local e = A and type(A.entry) == "function" and A.entry(target) or nil
  local itemID = target.itemID or (e and e.item) or target.item
  if type(itemID) == "number" then
    local fn = (type(C_Container) == "table" and C_Container.GetItemCooldown)
      or (type(C_Item) == "table" and C_Item.GetItemCooldown) or GetItemCooldown
    if type(fn) == "function" then
      local s, d, en = try(fn, itemID)
      return s, d, en
    end
  end
  local spell = (e and A and type(A.known) == "function" and A.known(e.spell))
    or (type(target.spell) == "string" and target.spell ~= "" and target.spell)
    or (e and type(e.spell) == "string" and e.spell ~= "" and e.spell) or nil
  if spell then
    if type(C_Spell) == "table" and type(C_Spell.GetSpellCooldown) == "function" then
      local info = try(C_Spell.GetSpellCooldown, spell)
      if type(info) == "table" and not isSecret(info) then
        return info.startTime, info.duration, info.isEnabled
      end
    end
    if type(GetSpellCooldown) == "function" then
      local s, d, en = try(GetSpellCooldown, spell)
      return s, d, en
    end
  end
  return nil, nil, nil
end

function wheel.setCooldown(b, target)
  local cd = b and b.cooldown
  if not cd then return end
  if not target then
    if cd.Clear then try(cd.Clear, cd) else try(cd.SetCooldown, cd, 0, 0) end
    cd:Hide()
    return
  end
  local start, duration, enable = wheel.cooldownOf(target)
  if isSecret(start) or isSecret(duration) then
    cd:Show()
    try(cd.SetCooldown, cd, start, duration)
    return
  end
  local on = enable == nil or enable == true or isSecret(enable) or safeNum(enable, 0) ~= 0
  if on and safeNum(start, 0) > 0 and safeNum(duration, 0) > 0 then
    cd:Show()
    try(cd.SetCooldown, cd, start, duration)
  else
    if cd.Clear then try(cd.Clear, cd) else try(cd.SetCooldown, cd, 0, 0) end
    cd:Hide()
  end
end

function wheel.refreshCooldowns()
  if not wheel.isOpen then return end
  for i = 1, #(wheel.list or {}) do
    local b = wheel.slices[i]
    if b and b.sit then wheel.setCooldown(b, b.sit) end
  end
  local ring = ns.rpPieRing
  if ring and ring.refreshCooldowns then pcall(ring.refreshCooldowns) end
end

function wheel.refreshCounts()
  if not wheel.isOpen then return end
  for i = 1, #(wheel.list or {}) do
    local b = wheel.slices[i]
    if b and b.sit then wheel.setCount(b, b.sit) end
  end
  local ring = ns.rpPieRing
  if ring and ring.refreshCounts then pcall(ring.refreshCounts) end
  local b, tt = wheel.tipped, GameTooltip
  if b and tt and b.sit and try(tt.IsOwned, tt, b) then
    if wheel.reagentLine(b.sit) ~= wheel.tipReagent then pcall(wheel.tip, b) end
  end
end

-- -------------------------------------------------------------------- the icon --

-- Where the icon sits: where it was dropped (for the account), else left of the middle, where the whole wheel fits.
function wheel.place()
  local b = wheel.icon
  if not b then return end
  local pos = type(initDB().windows) == "table" and initDB().windows.RpIcon
  b:ClearAllPoints()
  if type(pos) == "table" and type(pos.point) == "string" then
    b:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, num(pos.x, 0), num(pos.y, 0))
  else
    b:SetPoint("CENTER", UIParent, "LEFT", 220, 80)
  end
end

local function restyleIcon(b) sizeRound(b, wheel.ICON, b.lit) end

function wheel.makeIcon()
  if wheel.icon ~= nil then return wheel.icon or nil end
  local b = newFrame("Button", "FantasyForceRpIcon", UIParent)
  wheel.icon = b or false
  if not b then return nil end
  b:SetSize(wheel.ICON, wheel.ICON)
  try(b.SetFrameStrata, b, "MEDIUM") -- an icon you keep up: under windows you open
  try(b.SetFrameLevel, b, 20)
  try(b.SetClampedToScreen, b, true)
  try(b.SetDontSavePosition, b, true) -- its place is ours (FantasyForceDB), not the game's layout file
  b:SetMovable(true)
  b:EnableMouse(true)
  b:RegisterForDrag("LeftButton")
  try(b.RegisterForClicks, b, "LeftButtonUp", "RightButtonUp")
  roundButton(b, wheel.ICON_TEX, wheel.LOGO_FRAC)
  b.lit = 0
  restyleIcon(b)
  b:SetScript("OnMouseDown", function(self)
    self.pressed, self.dragged = true, false
    restyleIcon(self)
  end)
  b:SetScript("OnMouseUp", function(self)
    self.pressed = false
    restyleIcon(self)
  end)
  b:SetScript("OnDragStart", function(self)
    self.dragged = true -- the press that ends this drag is no click
    pcall(wheel.close, true)
    self:StartMoving()
  end)
  b:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    self.pressed = false
    restyleIcon(self)
    ui.saveWindow(self, "RpIcon")
  end)
  b:SetScript("OnClick", function(self, mouse) pcall(wheel.iconClick, self, mouse) end)
  b:SetScript("OnEnter", function(self) self.lit = 1 restyleIcon(self) end)
  b:SetScript("OnLeave", function(self) self.lit = 0 restyleIcon(self) end)
  -- no tooltip while the wheel is open: it would lie over the situations. The pie's key, when there is one.
  ui.tip(b, function() if not wheel.isOpen then return "Fantasy Force" end end, function()
    local key = rp.pieKeyText()
    return "Click: your situations, to say a line. Right-click: Fantasy Force Hub. Drag: move.\n"
      .. (key and ("Wheel key: " .. key .. ". Hold it, move toward a situation, let go.\nDouble-tap: your next buff.\n")
        or "") .. "/rp hides it."
  end)
  wheel.place()
  b:Hide()
  return b
end

function wheel.iconClick(b, mouse)
  if b.dragged then
    b.dragged = false
    return
  end
  if mouse == "RightButton" then
    wheel.close()
    local why = rp.openHub and rp.openHub() or rp.openEditor("hub")
    if why then print_(why) end
    return
  end
  wheel.toggle()
end

-- Shows or hides the icon (and keeps the choice for this character). Nil, or the line to print when it can't show.
function rp.showIcon(on)
  rp.charDB().rpIcon = on and true or false
  local b = on and wheel.makeIcon() or wheel.icon
  if not b then return on and "the RP lines icon can't be made here." or nil end
  if on then
    b:Show()
  else
    wheel.close(true)
    b:Hide()
  end
  return nil
end

function rp.iconShown() return wheel.icon and wheel.icon:IsShown() and true or false end

-- ------------------------------------------------------------------- the wheel --

function wheel.makeWheel()
  if wheel.frame ~= nil then return wheel.frame or nil end
  local f = newFrame("Frame", "FantasyForceRpWheel", UIParent)
  wheel.frame = f or false
  if not f then return nil end
  try(f.SetFrameStrata, f, "HIGH") -- over the windows you have open
  try(f.SetFrameLevel, f, 10)
  f:SetSize(1, 1)
  f.radius = 0
  f.backing = f:CreateTexture(nil, "BACKGROUND")
  f.backing:SetPoint("CENTER", f, "CENTER", 0, 0)
  smoothTex(f.backing, wheel.DISC_TEX)
  try(f.backing.SetVertexColor, f.backing, 0, 0, 0, 1)
  f.backing:SetAlpha(0)
  -- the pie's middle: a small gold ring the size of the dead zone on a dark disc, and a glint on its rim pointing
  -- toward the mouse while the key is held
  f.hubDisc = f:CreateTexture(nil, "BORDER")
  f.hubDisc:SetPoint("CENTER", f, "CENTER", 0, 0)
  smoothTex(f.hubDisc, wheel.DISC_TEX)
  try(f.hubDisc.SetVertexColor, f.hubDisc, 0, 0, 0, 1)
  f.hubDisc:SetSize(wheel.DEAD * 2, wheel.DEAD * 2)
  f.hub = f:CreateTexture(nil, "ARTWORK")
  f.hub:SetPoint("CENTER", f, "CENTER", 0, 0)
  smoothTex(f.hub, wheel.RING_TEX)
  f.hub:SetSize(wheel.DEAD * 2, wheel.DEAD * 2)
  f.aimDot = f:CreateTexture(nil, "OVERLAY")
  smoothTex(f.aimDot, wheel.DISC_TEX)
  try(f.aimDot.SetVertexColor, f.aimDot, 1, 0.82, 0.4, 1)
  try(f.aimDot.SetBlendMode, f.aimDot, "ADD")
  f.aimDot:SetSize(wheel.DOT, wheel.DOT)
  f.hub:Hide()
  f.hubDisc:Hide()
  f.aimDot:Hide()
  f:SetScript("OnUpdate", function(_, elapsed) pcall(wheel.step, elapsed) end) -- runs only while it's shown
  f:Hide()
  wheel.slices, wheel.list = {}, {}
  -- Escape: a stand-in frame the game's close (or our Escape binding on the controller interface) hides, so the
  -- wheel closes with its animation rather than at once
  local esc = newFrame("Frame", "FantasyForceRpWheelClose", UIParent)
  if esc then
    esc:SetSize(1, 1)
    esc:Hide()
    esc:SetScript("OnShow", function() end)
    esc:SetScript("OnHide", function() if wheel.isOpen then pcall(wheel.close) end end)
    ui.closeOnEscape(esc, true)
    wheel.escape = esc
  end
  wheel.makeHoverPill()
  return f
end

-- ------------------------------------------------------------------- the chip --
-- Say or Group (RpChat's toggle, rp.chatOn), one click away on the tapped-open pie (Wheel key press) only; the icon's
-- wheel stays without it, and while the Wheel key is held (a flick) it never shows. Styled in the pie's own bevelled
-- gold-rimmed dark pill language (RpChip.tga, RpChipIcons.tga, RpDisc.tga glow): quieter and smaller than a slice,
-- reading where your lines go ("Say", "Party", "Raid", "Group") beside a small speech-bubble or group glyph in that
-- chat's colour. A plain click flips it in place (fine in a fight) and the pie stays open.
-- Sits centred between the middle ring (DEAD = 20) and the nearest slice at R_MIN (74 - 20 = 54): 8 px clear of each,
-- its rounded pill fitting inside R_MIN - BTN * HOVER / 2 (51) at its widest so it never touches a hovered slice;
-- over RpActions' secure buttons (HIGH, level 40), and flipping above the middle ring when under it would leave the
-- screen.
wheel.CHIP_Y, wheel.CHIP_H, wheel.CHIP_SHADOW = -37, 18, 2
wheel.CHIP_ICON, wheel.CHIP_GAP, wheel.CHIP_PAD = 10, 3, 7
wheel.CHIP_W, wheel.CHIP_MAX, wheel.CHIP_LEVEL = 46, 56, 46

function wheel.makeChip(f)
  local b = newFrame("Button", nil, f)
  if not b then return nil end
  b:SetSize(wheel.CHIP_W, wheel.CHIP_H)
  try(b.SetFrameLevel, b, wheel.CHIP_LEVEL)
  try(b.RegisterForClicks, b, "LeftButtonUp")
  b.glow = b:CreateTexture(nil, "BACKGROUND")
  b.glow:SetPoint("CENTER", b, "CENTER", 0, 0)
  smoothTex(b.glow, wheel.DISC_TEX)
  try(b.glow.SetVertexColor, b.glow, 1, 0.8, 0.35, 1)
  try(b.glow.SetBlendMode, b.glow, "ADD")
  b.glow:SetAlpha(0)
  pillCapsule(b, wheel.CHIP_H, wheel.CHIP_SHADOW)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetTexture(wheel.CHIP_ICONS_TEX)
  b.icon:SetSize(wheel.CHIP_ICON, wheel.CHIP_ICON)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.a, b.h, b.lit, b.mouse = 0, 0, false, false
  b.ffPieTip = true
  b:SetAlpha(0)
  b:Hide()
  rp.chatOn(b, wheel.drawChip, wheel.chipTip)
  b:HookScript("OnEnter", function(self) self.lit = true pcall(wheel.litChip, self) end)
  b:HookScript("OnLeave", function(self) self.lit = false pcall(wheel.litChip, self) end)
  b:EnableMouse(false) -- scripts turned it on: only once it's in (wheel.stepChip)
  wheel.litChip(b)
  return b
end

-- Its glyph and word, in that chat's colour, centred in the pill as wide as they want.
function wheel.drawChip(b, word)
  b.text:SetText(word)
  local r, g, bl = rp.chatColor()
  b.text:SetTextColor(r, g, bl)
  try(b.icon.SetVertexColor, b.icon, r, g, bl, 1)
  if rp.chatWay() == "group" then
    b.icon:SetTexCoord(0.5, 1, 0, 1)
  else
    b.icon:SetTexCoord(0, 0.5, 0, 1)
  end
  local tw = num(try(b.text.GetStringWidth, b.text), 24)
  local cw = wheel.CHIP_ICON + wheel.CHIP_GAP + tw
  local w = min(wheel.CHIP_MAX, max(wheel.CHIP_W, floor(cw + 2 * wheel.CHIP_PAD + 0.5)))
  b:SetWidth(w)
  b.glow:SetSize(w + 22, wheel.CHIP_H + 20)
  local ox = floor((w - cw) / 2 + 0.5)
  b.icon:ClearAllPoints()
  b.icon:SetPoint("LEFT", b, "LEFT", ox, 0)
  b.text:ClearAllPoints()
  b.text:SetPoint("LEFT", b, "LEFT", ox + wheel.CHIP_ICON + wheel.CHIP_GAP, 0)
end

-- Calmer antique gold at rest so it never competes with the slices; full gold and a soft warm halo under the mouse.
function wheel.litChip(b)
  local u = smooth(b.h or 0)
  local rv, gv, bv = 0.84 + 0.16 * u, 0.82 + 0.18 * u, 0.78 + 0.22 * u
  for _, t in ipairs(b.rim) do try(t.SetVertexColor, t, rv, gv, bv, 1) end
  b.glow:SetAlpha(0.42 * u)
end

-- Its tooltip clear of the pie (below by default, flipping above near the bottom edge), never over the slices.
function wheel.chipTip(tt)
  wheel.placeTip(tt, wheel.chip)
end

-- Where it sits as the pie opens: under the middle ring, or above it when under would leave the screen.
function wheel.placeChip()
  local b, f = wheel.chip, wheel.frame
  if not (b and f) then return end
  local _, cy = wheel.centre()
  local y = wheel.CHIP_Y
  if num(cy, 1e4) + y - wheel.CHIP_H / 2 < wheel.MARGIN then y = -y end
  b:ClearAllPoints()
  b:SetPoint("CENTER", f, "CENTER", 0, y)
end

-- Each frame: in once a pie is tapped open (hidden while held or on the icon's wheel), out as it closes or a nested
-- ring/bubble opens behind it; eases its hover glow and takes the mouse only once it's in, as the slices do.
function wheel.stepChip(dt, back)
  local b = wheel.chip
  if not b then return end
  local pieTap = wheel.isOpen and wheel.at ~= nil and not wheel.held
  local want = pieTap and 1 or 0
  if wheel.held or not wheel.at then b.a = 0
  elseif b.a < want then b.a = min(want, b.a + dt / wheel.OPEN_T)
  elseif b.a > want then b.a = max(want, b.a - dt / wheel.CLOSE_T) end
  local a = b.a * (1 - back)
  if a ~= b.drawnA then
    b.drawnA = a
    b:SetAlpha(a)
    if a > 0 and not b:IsShown() then b:Show() elseif a <= 0 and b:IsShown() then b:Hide() end
  end
  local mouse = pieTap and a >= wheel.MOUSE_AT
  if b.mouse ~= mouse then
    b.mouse = mouse
    b:EnableMouse(mouse)
    if not mouse and b.lit then b.lit = false end
  end
  local hWant = (mouse and b.lit) and 1 or 0
  if b.h < hWant then b.h = min(hWant, b.h + dt / wheel.HOVER_T)
  elseif b.h > hWant then b.h = max(hWant, b.h - dt / wheel.HOVER_T) end
  if b.h ~= b.drawnH then
    b.drawnH = b.h
    wheel.litChip(b)
  end
end

-- One situation's button: its picture in the gold ring, its name beside it under the mouse.
function wheel.slice(i)
  local b = wheel.slices[i]
  if b then return b end
  b = newFrame("Button", nil, wheel.frame)
  if not b then return nil end
  roundButton(b, R.ICON_DIR .. R.ICON_NONE, wheel.ICON_FRAC, wheel.CROP)
  wheel.addCount(b)
  try(b.RegisterForClicks, b, "LeftButtonUp", "RightButtonUp")
  try(b.SetHitRectInsets, b, -4, -4, -4, -4) -- no dead gap between two buttons
  b.p, b.h, b.delay = 0, 0, 0
  b.ffPieTip = true
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  b.plate = b:CreateTexture(nil, "BORDER")
  paintColor(b.plate, 0, 0, 0, 1)
  b.plate:SetPoint("TOPLEFT", b.label, "TOPLEFT", -5, 3)
  b.plate:SetPoint("BOTTOMRIGHT", b.label, "BOTTOMRIGHT", 5, -3)
  b.label:SetAlpha(0)
  b.plate:SetAlpha(0)
  b.label:Hide()
  b.plate:Hide()
  b:SetScript("OnClick", function(self, mouse) pcall(wheel.click, self, mouse) end)
  -- under the mouse a button (and its name) lies over its neighbours
  b:SetScript("OnEnter", function(self)
    self.hover = true
    try(self.SetFrameLevel, self, num(try(wheel.frame.GetFrameLevel, wheel.frame), 10) + 8)
    if wheel.isOpen and not wheel.held and ns.rpPieRing and ns.rpPieRing.onSliceEnter then
      pcall(ns.rpPieRing.onSliceEnter, self)
    end
    pcall(wheel.syncHoverPill)
    pcall(wheel.tip, self)
  end)
  b:SetScript("OnLeave", function(self)
    self.hover = false
    try(self.SetFrameLevel, self, num(try(wheel.frame.GetFrameLevel, wheel.frame), 10) + 1)
    if wheel.tipped == self then wheel.tipped = nil end
    hideTooltip()
    pcall(wheel.syncHoverPill)
  end)
  b:SetScript("OnMouseDown", function(self) self.pressed = true end)
  b:SetScript("OnMouseUp", function(self) self.pressed = false end)
  b:Hide()
  wheel.slices[i] = b
  return b
end

-- A name goes outward from the wheel: beside a button on the left or right, above or below one at the top or bottom.
local function placeLabel(b)
  local sx, sy = b.spot.x, b.spot.y
  local d = sqrt(sx * sx + sy * sy)
  local dx, dy = d > 0 and sx / d or 0, d > 0 and sy / d or 1
  b.label:ClearAllPoints()
  if dx > 0.6 then b.label:SetPoint("LEFT", b, "RIGHT", 8, 0)
  elseif dx < -0.6 then b.label:SetPoint("RIGHT", b, "LEFT", -8, 0)
  elseif dy >= 0 then b.label:SetPoint("BOTTOM", b, "TOP", 0, 7)
  else b.label:SetPoint("TOP", b, "BOTTOM", 0, -7) end
end

-- The wheel's middle on the screen: the pie's point (opened at the mouse), else the icon's centre.
function wheel.centre()
  local at = wheel.at
  if at then return at.x, at.y end
  local icon = wheel.icon
  if icon then return icon:GetCenter() end
  return nil
end

-- The mouse, in the screen's UI units from the bottom left (as the wheel's points).
function wheel.cursor()
  local x, y = try(GetCursorPosition)
  local s = num(try(UIParent.GetEffectiveScale, UIParent), 1)
  if s <= 0 then s = 1 end
  return num(x, 0) / s, num(y, 0) / s
end

-- What the wheel holds: the character's situations, Flight first while on a flight path (RpFlight.lua), those that
-- only speak in one Talk slice first (unless the character turned that off: RpPieTalk.lua) and, on the pie (opened at
-- the mouse), their equipment sets after every one (RpPieSets.lua). The pie's rings (RpPieRing.lua) read the same list.
function wheel.items(pie)
  local list = {}
  for i, s in ipairs(rp.list()) do list[i] = s end
  -- on a flight path, Flight first (RpFlight.lua): it only speaks, so it goes in Talk
  local flight = ns.rpFlight
  if flight then
    local ok, sit = pcall(flight.situation)
    if ok and type(sit) == "table" then table.insert(list, 1, sit) end
  end
  local talk = ns.rpPieTalk
  if talk then
    local ok, folded = pcall(talk.fold, list)
    if ok and type(folded) == "table" then list = folded end
  end
  local sets = ns.rpPieSets
  if pie and sets then
    local ok, more = pcall(sets.slices)
    for _, s in ipairs(ok and more or {}) do list[#list + 1] = s end
  end
  local fm = ns.fishingMode
  if pie and fm and fm.combatSlice then
    local ok, cs = pcall(fm.combatSlice)
    if ok and cs then list[#list + 1] = cs end
  end
  return list
end

-- The buttons for the situations now, laid out round the wheel's middle (the icon, or the pie's point).
function wheel.refresh()
  local f = wheel.frame
  if not f then return end
  local list = wheel.items(wheel.at ~= nil)
  wheel.list = list
  local cx, cy = wheel.centre()
  local sw, sh = num(try(UIParent.GetWidth, UIParent), 1024), num(try(UIParent.GetHeight, UIParent), 768)
  local spots = wheel.layout(#list, num(cx, sw / 2), num(cy, sh / 2), sw, sh)
  local far = 0
  for i, s in ipairs(list) do
    local b = wheel.slice(i)
    if not b then break end
    b.sit, b.spot, b.drawnP, b.fade, b.grey = s, spots[i], nil, 1, 0 -- a new place: drawn again
    -- a picture this client lacks: the question mark, never an empty ring
    if smoothTex(b.icon, s.texture or R.iconOf(s)) == false then smoothTex(b.icon, R.ICON_DIR .. R.ICON_NONE) end
    -- trimmed of a game icon's border, or as the slice says (Talk's speech bubble sits in a square frame of its own)
    local crop = s.crop or wheel.CROP
    if b.crop ~= crop then
      b.crop = crop
      try(b.icon.SetTexCoord, b.icon, crop, 1 - crop, crop, 1 - crop)
    end
    b.label:SetText(s.label)
    wheel.setCount(b, s)
    wheel.setCooldown(b, s)
    wheel.setContextPip(b, s)
    placeLabel(b)
    far = max(far, sqrt(b.spot.x ^ 2 + b.spot.y ^ 2))
  end
  for i = #list + 1, #wheel.slices do
    local b = wheel.slices[i]
    b.sit, b.p, b.delay = nil, 0, 0
    wheel.setCount(b, nil)
    wheel.setCooldown(b, nil)
    b:Hide()
  end
  f.radius = far + wheel.BTN / 2 + 18
  f.backing:SetSize(f.radius * 2, f.radius * 2)
end

-- Whether the wheel is open (or opening).
function wheel.shown() return wheel.isOpen and true or false end

function wheel.toggle()
  if wheel.isOpen then wheel.close() else wheel.open() end
end

-- The situations fan out from the icon, each a moment after the one before. at: { x, y } on the screen (UI units from
-- the bottom left) to open there instead, as the RP pie; held: while its key is held (the direction picks); noEscape:
-- skip binding Escape now (used when opening inside a key release so SetOverrideBindingClick never spends the hardware
-- event before SendChatMessage).
function wheel.open(at, held, noEscape)
  local f, icon = wheel.makeWheel(), wheel.icon
  if not (f and (at or icon)) then return end
  -- until a voice is kept: the voice wizard's welcome, and the wheel (or the pie, to click) after Keep
  if rp.firstWizard(function() wheel.open(at) end) then return end
  if #rp.list() == 0 then
    print_("no RP lines for your race yet: " .. (at and "/rp edit" or "right-click the icon") .. " to write your own.")
    return
  end
  wheel.at, wheel.held, wheel.aimed, wheel.strayed = at, (at and held) and true or false, nil, false
  wheel.back, wheel.backTo, wheel.front, wheel.frontDim = 0, 0, nil, false
  wheel.refresh()
  local n = #wheel.list
  for i = 1, n do
    local b = wheel.slices[i]
    -- one still on its way in from a close carries on from where it is
    b.delay = b.p > 0 and 0 or (n > 1 and (i - 1) * wheel.OPEN_SPREAD / (n - 1) or 0)
    b.hover, b.pressed = false, false
  end
  wheel.isOpen = true
  f.down = try(IsMouseButtonDown) and true or false -- a button already held is no click outside
  f:ClearAllPoints()
  if at then
    f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", at.x, at.y)
  else
    f:SetPoint("CENTER", icon, "CENTER", 0, 0)
    -- the icon over the wheel's dark backing while it's open
    try(icon.SetFrameStrata, icon, "HIGH")
    try(icon.SetFrameLevel, icon, 40)
  end
  -- the pie's middle mark (the icon is the wheel's)
  for _, t in ipairs({ f.hub, f.hubDisc }) do
    if at then t:Show() else t:Hide() end
  end
  f.aimDot:Hide()
  f.shade, f.dotAt, f.hubFade = nil, nil, nil
  if at then
    if not wheel.chip then wheel.chip = wheel.makeChip(f) end
    if wheel.chip and not f:IsShown() then wheel.chip.a, wheel.chip.h, wheel.chip.lit = 0, 0, false end
    wheel.placeChip()
  elseif wheel.chip then
    local c = wheel.chip
    c.a, c.h, c.lit, c.drawnA, c.drawnH, c.mouse = 0, 0, false, 0, 0, false
    c:SetAlpha(0)
    c:Hide()
    c:EnableMouse(false)
    wheel.litChip(c)
  end
  wheel.hookTooltip()
  hideTooltip()
  wheel.suppressWorldTooltip()
  f:Show()
  if wheel.escape and not noEscape then wheel.escape:Show() end
  wheel.step(0)
  wheel.openSound()
end

-- The situations fold back into the icon, the last first, faster than they came; now: at once (no animation).
function wheel.close(now)
  local f = wheel.frame
  local was = wheel.isOpen
  wheel.isOpen, wheel.held, wheel.aimed, wheel.tipped = false, false, nil, nil
  wheel.hideHoverPill()
  if not f or not f:IsShown() then return end
  f.aimDot:Hide()
  if rp.menu and rp.menu:IsShown() then rp.menu:Hide() end
  if ns.rpPieRing then pcall(ns.rpPieRing.close, now) end
  if was then hideTooltip() end
  if wheel.escape and wheel.escape:IsShown() then wheel.escape:Hide() end
  local n = #wheel.list
  for i = 1, n do
    local b = wheel.slices[i]
    b.delay = (now or n < 2) and 0 or (n - i) * wheel.CLOSE_SPREAD / (n - 1)
    b.hover = false
    b:EnableMouse(false)
    b.mouse = false
    if now then b.p = 0 end
  end
  wheel.step(0)
  if was and not now then wheel.closeSound() end
end

-- One button as it is now: out from the icon as far as it has come (a little past, then back), growing and fading in,
-- larger under the mouse, its name showing.
function wheel.draw(b)
  local p = b.p
  if p <= 0 then
    if b:IsShown() then b:Hide() end
    return
  end
  if not b:IsShown() then b:Show() end
  local d = outBack(p)
  local s = wheel.BTN * (0.35 + 0.65 * outCubic(p)) * (1 + (wheel.HOVER - 1) * smooth(b.h))
  b:ClearAllPoints()
  b:SetPoint("CENTER", wheel.frame, "CENTER", b.spot.x * d, b.spot.y * d)
  sizeRound(b, s, b.h)
  b:SetAlpha(outCubic(clamp01(p * 1.6)) * (b.fade or 1)) -- fade, grey: set back behind a ring (wheel.sendBack)
  local g = b.grey or 0
  if b.drawnGrey ~= g then
    b.drawnGrey = g
    greyed(b.icon, g)
  end
  b.label:SetAlpha(b.h * (b.named or 1))
  b.plate:SetAlpha(0)
  -- it takes the mouse once nearly in place, so one sweeping out under a resting mouse doesn't flash its tooltip; none
  -- while the pie's key is held (the direction picks)
  local mouse = wheel.isOpen and not wheel.held and p >= wheel.MOUSE_AT
  if b.mouse ~= mouse then
    b.mouse = mouse
    b:EnableMouse(mouse)
  end
end

-- One frame: every button a step nearer open or closed (after its stagger), and nearer its size under the mouse.
function wheel.step(elapsed)
  local f = wheel.frame
  if not f then return end
  local dt = min(num(elapsed, 0), 0.05) -- a long frame (a loading screen) doesn't jump the animation
  local open = wheel.isOpen
  -- the pie's key held: the slice the mouse is toward; none changes while a ring is out in front (its pick is the ring's)
  if open and wheel.held and wheel.backTo == 0 then wheel.aim() end
  -- how far back the pie sits behind a ring (wheel.sendBack), eased; the slice it opened from stays in front
  if wheel.back ~= wheel.backTo then
    local s = dt / wheel.BACK_T
    wheel.back = wheel.back < wheel.backTo and min(wheel.backTo, wheel.back + s) or max(wheel.backTo, wheel.back - s)
    if wheel.back == 0 then wheel.front = nil end
  end
  local back = smooth(wheel.back)
  local fadeBack = 1 - (1 - wheel.BACK_ALPHA) * back
  local moving, sum, n = false, 0, 0
  for i = 1, #wheel.list do
    local b = wheel.slices[i]
    -- the slice in front keeps its picture, its name giving way to the ring's (dims too behind a 2nd-level sub-nest)
    local fade, grey, named = 1, 0, 1 - back
    if b ~= wheel.front or wheel.frontDim then fade, grey, named = fadeBack, back, 1 end
    if fade ~= b.fade or grey ~= b.grey or named ~= b.named then b.fade, b.grey, b.named, b.drawnP = fade, grey, named, nil end
    local t = dt
    if b.delay > 0 then -- still waiting its turn; what's left of the frame after it moves it
      b.delay = b.delay - dt
      if b.delay > 0 then t = 0 else t, b.delay = -b.delay, 0 end
    end
    if open then b.p = min(1, b.p + t / wheel.OPEN_T) else b.p = max(0, b.p - t / wheel.CLOSE_T) end
    if b.delay > 0 or (open and b.p < 1) or (not open and b.p > 0) then moving = true end
    local want = (open and b.hover) and 1 or 0
    if b.h < want then b.h = min(want, b.h + dt / wheel.HOVER_T)
    elseif b.h > want then b.h = max(want, b.h - dt / wheel.HOVER_T) end
    -- drawn again only when something about it changed (an open wheel at rest costs next to nothing)
    if b.p ~= b.drawnP or b.h ~= b.drawnH or b.pressed ~= b.drawnPressed then
      b.drawnP, b.drawnH, b.drawnPressed = b.p, b.h, b.pressed
      wheel.draw(b)
    end
    sum, n = sum + b.p, n + 1
  end
  -- the dark backing (and the pie's middle mark) as far in as the buttons are out; the middle and its glint go back
  -- with the pie behind a ring, the backing stays (the ring stands on it)
  local shade = n > 0 and sum / n or 0
  if shade ~= f.shade or fadeBack ~= f.hubFade then
    f.shade, f.hubFade = shade, fadeBack
    f.backing:SetAlpha(shade * wheel.BACKING)
    f.hub:SetAlpha(shade * fadeBack)
    f.hubDisc:SetAlpha(shade * fadeBack * wheel.HUB_DARK)
    f.aimDot:SetAlpha(fadeBack)
  end
  -- the secure buttons over the slices and a ring's spells (RpActions.lua) follow, and a slice's ring (RpPieRing.lua)
  pcall(rp.wheelStep, dt)
  if ns.rpPieRing then pcall(ns.rpPieRing.step, dt) end
  pcall(wheel.stepChip, dt, back)
  if not open then
    wheel.hideHoverPill()
    if not moving then
      f:Hide()
      local icon = wheel.icon
      if icon then
        try(icon.SetFrameStrata, icon, "MEDIUM")
        try(icon.SetFrameLevel, icon, 20)
      end
    end
    return
  end
  pcall(wheel.syncHoverPill)
  pcall(wheel.suppressWorldTooltip)
  pcall(wheel.tickTip, dt)
  wheel.watch()
end

-- While the pie's key is held: the slice the mouse is toward from the middle is picked (it grows and shows its name,
-- as under the mouse, over its neighbours), none in the dead zone; the glint on the middle's rim points the way.
-- Changes only what moved. The picked slice's index, or nil.
function wheel.aim()
  local f, at = wheel.frame, wheel.at
  if not (f and at) then return nil end
  local x, y = wheel.cursor()
  local dx, dy = x - at.x, y - at.y
  local spots = {}
  for i = 1, #wheel.list do spots[i] = wheel.slices[i].spot end
  local pick = wheel.pick(spots, dx, dy)
  if pick then wheel.strayed = true end
  if pick ~= wheel.aimed then
    wheel.aimed = pick
    local base = num(try(f.GetFrameLevel, f), 10)
    for i = 1, #wheel.list do
      local b = wheel.slices[i]
      local on = i == pick
      if b.hover ~= on then
        b.hover = on
        try(b.SetFrameLevel, b, base + (on and 8 or 1))
      end
    end
  end
  local d = sqrt(dx * dx + dy * dy)
  local dot = f.aimDot
  if d < wheel.DEAD then
    if dot:IsShown() then dot:Hide() end
    return pick
  end
  local r = wheel.DEAD - 1
  local px, py = floor(dx / d * r + 0.5), floor(dy / d * r + 0.5)
  local key = px .. ":" .. py
  if f.dotAt ~= key then
    f.dotAt = key
    dot:ClearAllPoints()
    dot:SetPoint("CENTER", f, "CENTER", px, py)
  end
  if not dot:IsShown() then dot:Show() end
  return pick
end

-- The pie's key let go, with a pick or as a tap: the pie stays open to click as the icon's wheel does (its slices take
-- the mouse, the pick lets go).
function wheel.letGo()
  if not wheel.held then return end
  wheel.held, wheel.aimed = false, nil
  local f = wheel.frame
  if not f then return end
  f.aimDot:Hide()
  local base = num(try(f.GetFrameLevel, f), 10)
  for i = 1, #wheel.list do
    local b = wheel.slices[i]
    b.drawnP = nil -- drawn again: it takes the mouse now
    if b.hover then
      b.hover = false
      try(b.SetFrameLevel, b, base + 1)
    end
  end
  pcall(wheel.syncHoverPill)
end

-- A press anywhere but the icon, a situation or its picker closes the wheel. The mouse is only read (no hook on any
-- frame of the game's, no frame of ours over the world taking its clicks).
function wheel.watch()
  local f = wheel.frame
  local down = try(IsMouseButtonDown) and true or false
  local pressed = down and not f.down
  f.down = down
  if pressed and not wheel.mouseOver() then wheel.close() end
end

function wheel.mouseOver()
  local icon = wheel.icon
  if icon and try(icon.IsMouseOver, icon) then return true end
  for i = 1, #wheel.list do
    local b = wheel.slices[i]
    if b:IsShown() and try(b.IsMouseOver, b, 4, -4, -4, 4) then return true end
  end
  if ns.rpPieRing and ns.rpPieRing.mouseOver() then return true end
  if ns.rpActions and type(ns.rpActions.overlays) == "table" then
    for _, o in pairs(ns.rpActions.overlays) do
      if o:IsShown() and try(o.IsMouseOver, o) then return true end
    end
  end
  local chip = wheel.chip
  if chip and chip:IsShown() and try(chip.IsMouseOver, chip) then return true end
  local m = rp.menu
  return (m and m:IsShown() and try(m.IsMouseOver, m)) and true or false
end

-- A situation's tooltip, clear of the pie's center, slices, labels, and any open nested ring/bubble: anchored below
-- the entire pie by default (flips cleanly above near the bottom edge, clamps horizontally inside the screen, and sits
-- at TOOLTIP strata so HUD frames/sub-rings never cover it).
wheel.TIP_ROOM, wheel.NAME_ROOM = 320, 80
wheel.TIP_H_ROOM, wheel.TIP_W_ROOM = 160, 280
wheel.TIP_GAP, wheel.TIP_MARGIN, wheel.TIP_LABEL_PAD = 14, 12, 26

-- Vertical span (minY, maxY relative to wheel.frame center) covering the main pie, outward labels, and open sub-rings.
function wheel.tipBounds(owner)
  local f = wheel.frame
  local _, cy = wheel.centre()
  local r = safeNum(f and f.radius, 0)
  local pad = wheel.BTN / 2 + wheel.TIP_LABEL_PAD
  local minY, maxY = -r, r
  for i = 1, #(wheel.list or {}) do
    local b = wheel.slices[i]
    if b and b.spot then
      minY = min(minY, b.spot.y - pad)
      maxY = max(maxY, b.spot.y + pad)
    end
  end
  if type(owner) == "table" and type(owner.spot) == "table" then
    minY = min(minY, safeNum(owner.spot.y, 0) - pad)
    maxY = max(maxY, safeNum(owner.spot.y, 0) + pad)
  end
  local ring = ns.rpPieRing
  if type(ring) == "table" then
    local cyNum = safeNum(cy, 0)
    local rLo, rHi
    if type(ring.tipBounds) == "function" then
      local ok, lo, hi = pcall(ring.tipBounds, cyNum)
      if ok and type(lo) == "number" and type(hi) == "number" then rLo, rHi = lo, hi end
    end
    if not rLo then
      for _, sub in ipairs({ ring.cur, ring.ring, ring.sub }) do
        if type(sub) == "table" then
          local oy = safeNum(sub.ry, cyNum) - cyNum
          if sub.geo and safeNum(sub.geo.R, 0) > 0 then
            local rad = safeNum(sub.geo.R, 0)
            rLo = rLo and min(rLo, oy - rad) or (oy - rad)
            rHi = rHi and max(rHi, oy + rad) or (oy + rad)
          elseif type(sub.angles) == "table" and #sub.angles > 0 then
            local rad = type(ring.radius) == "function" and ring.radius(#sub.angles) or (ring.RING or 64)
            for _, a in ipairs(sub.angles) do
              local py = oy + cos(a) * rad
              rLo = rLo and min(rLo, py - pad) or (py - pad)
              rHi = rHi and max(rHi, py + pad) or (py + pad)
            end
          end
        end
      end
    end
    if rLo then minY = min(minY, rLo) end
    if rHi then maxY = max(maxY, rHi) end
  end
  return minY, maxY
end

-- Active-bubble proximity helper: returns level (0/1/2), active bubble center/radius (acx, acy, aR), hovered button
-- center (bx, by), all open pie/bubble discs, and visible hoverPill rect (if any).
local function tipScene(owner, cx, cy)
  local f = wheel.frame
  local G = ns.rpPieRing
  local btn = (type(owner) == "table" and rawget(owner, "visual")) or owner
  local l0R = max(safeNum(f and f.radius, 0), wheel.BTN / 2 + 18)
  local discs = { { cx, cy, l0R } }

  local l1R, l2R
  if type(G) == "table" and G.cur then
    local cur = G.cur
    if cur.geo and safeNum(cur.geo.R, 0) > 0 then
      l1R = safeNum(cur.geo.R, 0)
    else
      local k = type(cur.angles) == "table" and #cur.angles or 0
      local rad = (type(G.radius) == "function" and k > 0) and G.radius(k) or (G.RING or 64)
      l1R = rad + wheel.BTN * wheel.HOVER / 2 + 6
    end
    discs[#discs + 1] = { safeNum(cur.rx, cx), safeNum(cur.ry, cy), l1R }
  end
  if type(G) == "table" and G.sub then
    local sub = G.sub
    if sub.geo and safeNum(sub.geo.R, 0) > 0 then
      l2R = safeNum(sub.geo.R, 0)
    else
      local k = type(sub.angles) == "table" and #sub.angles or 0
      local rad = (type(G.radius) == "function" and k > 0) and G.radius(k) or (G.RING or 64)
      l2R = rad + wheel.BTN * wheel.HOVER / 2 + 6
    end
    discs[#discs + 1] = { safeNum(sub.rx, cx), safeNum(sub.ry, cy), l2R }
  end

  local level, acx, acy, aR = 0, cx, cy, l0R
  if type(G) == "table" and btn then
    local matched = false
    if G.sub then
      if type(btn) == "table" and rawget(btn, "isSub") then
        matched = true
      elseif type(G.subButtons) == "table" then
        for _, sb in ipairs(G.subButtons) do
          if sb == btn then matched = true break end
        end
      end
      if matched then
        level, acx, acy, aR = 2, safeNum(G.sub.rx, cx), safeNum(G.sub.ry, cy), l2R
      end
    end
    if not matched and G.cur and type(G.buttons) == "table" then
      for _, rb in ipairs(G.buttons) do
        if rb == btn then
          level, acx, acy, aR = 1, safeNum(G.cur.rx, cx), safeNum(G.cur.ry, cy), l1R
          break
        end
      end
    end
  end

  local fbX, fbY = acx, acy
  if type(btn) == "table" and type(btn.spot) == "table" then
    fbX, fbY = cx + safeNum(btn.spot.x, 0), cy + safeNum(btn.spot.y, 0)
  end
  local bx, by = pillFrameCenter(btn, fbX, fbY)
  bx, by = safeNum(bx, acx), safeNum(by, acy)

  local pillRect
  local p = wheel.hoverPill
  if p and p:IsShown() then
    local px, py = pillFrameCenter(p)
    local pw = safeNum(try(p.GetWidth, p), 0)
    local ph = safeNum(try(p.GetHeight, p), 0)
    if px and py and pw > 0 and ph > 0 then
      pillRect = { px - pw / 2, py - ph / 2, px + pw / 2, py + ph / 2 }
    elseif type(p._rect) == "table" then
      pillRect = p._rect
    end
  end

  return level, acx, acy, aR, bx, by, discs, pillRect
end

-- Shared placement helper for main pie wedges, center chip, and nested ring/sub-bubble tooltips:
-- keeps GameTooltip right beside the active bubble/ring owning owner (RIGHT, LEFT, BELOW, ABOVE with 14px margin),
-- choosing the closest zero-overlap position to the hovered button clear of all open pie levels, hoverPill, and
-- viewport edges, with graceful fallback around the pie stack.
function wheel.placeTip(tt, owner)
  local f = wheel.frame
  if not (tt and f) then return end
  local cxRaw, cyRaw = wheel.centre()
  local sw = safeNum(try(UIParent.GetWidth, UIParent), 1024)
  local sh = safeNum(try(UIParent.GetHeight, UIParent), 768)
  local cx = safeNum(cxRaw, sw / 2)
  local cy = safeNum(cyRaw, sh / 2)
  local gap = wheel.TIP_GAP
  local margin = wheel.TIP_MARGIN
  local tipH = safeNum(try(tt.GetHeight, tt), 0)
  if tipH <= 0 then tipH = wheel.TIP_H_ROOM end
  local tipW = safeNum(try(tt.GetWidth, tt), 0)
  if tipW <= 0 then tipW = wheel.TIP_W_ROOM end
  local halfW, halfH = tipW / 2, tipH / 2

  local level, acx, acy, aR, bx, by, discs, pillRect = tipScene(owner, cx, cy)

  local function clampX(x)
    if margin + halfW <= sw - margin - halfW then
      return max(margin + halfW, min(sw - margin - halfW, x))
    end
    return sw / 2
  end
  local function clampY(y)
    if margin + halfH <= sh - margin - halfH then
      return max(margin + halfH, min(sh - margin - halfH, y))
    end
    return sh / 2
  end

  local function evalRect(l, b, r, t)
    local clipped = l < margin - 0.01 or r > sw - margin + 0.01 or b < margin - 0.01 or t > sh - margin + 0.01
    local hits = 0
    for i = 1, #discs do
      local d = discs[i]
      if pillRectHitsCircle(l, b, r, t, d[1], d[2], d[3] + 1) then hits = hits + 1 end
    end
    if pillRect and pillRectsOverlap(l, b, r, t, pillRect[1] - 2, pillRect[2] - 2, pillRect[3] + 2, pillRect[4] + 2) then
      hits = hits + 1
    end
    return hits, clipped
  end

  local best
  local function consider(point, ax, ay, l, b, r, t, tier)
    local hits, clipped = evalRect(l, b, r, t)
    local tcx, tcy = (l + r) / 2, (b + t) / 2
    local dist = sqrt((tcx - bx) ^ 2 + (tcy - by) ^ 2)
    local clipN = clipped and 1 or 0
    if not best
      or hits < best.hits
      or (hits == best.hits and (clipN < best.clipN
        or (clipN == best.clipN and (tier < best.tier
          or (tier == best.tier and dist < best.dist))))) then
      best = { point = point, ax = ax, ay = ay, hits = hits, clipN = clipN, tier = tier, dist = dist }
    end
    return hits == 0 and not clipped
  end

  local function tryRight(edgeX, tier)
    local ys = { by, acy }
    if pillRect then
      ys[#ys + 1] = pillRect[2] - 8 - halfH
      ys[#ys + 1] = pillRect[4] + 8 + halfH
    end
    for _, rawY in ipairs(ys) do
      local ry = clampY(rawY)
      consider("LEFT", edgeX, ry, edgeX, ry - halfH, edgeX + tipW, ry + halfH, tier)
    end
  end

  local function tryLeft(edgeX, tier)
    local ys = { by, acy }
    if pillRect then
      ys[#ys + 1] = pillRect[2] - 8 - halfH
      ys[#ys + 1] = pillRect[4] + 8 + halfH
    end
    for _, rawY in ipairs(ys) do
      local ry = clampY(rawY)
      consider("RIGHT", edgeX, ry, edgeX - tipW, ry - halfH, edgeX, ry + halfH, tier)
    end
  end

  local function tryBelow(edgeY, tier)
    local xs = { bx, acx }
    if pillRect then
      xs[#xs + 1] = pillRect[3] + 8 + halfW
      xs[#xs + 1] = pillRect[1] - 8 - halfW
    end
    for _, rawX in ipairs(xs) do
      local rx = clampX(rawX)
      consider("TOP", rx, edgeY, rx - halfW, edgeY - tipH, rx + halfW, edgeY, tier)
    end
  end

  local function tryAbove(edgeY, tier)
    local xs = { bx, acx }
    if pillRect then
      xs[#xs + 1] = pillRect[3] + 8 + halfW
      xs[#xs + 1] = pillRect[1] - 8 - halfW
    end
    for _, rawX in ipairs(xs) do
      local rx = clampX(rawX)
      consider("BOTTOM", rx, edgeY, rx - halfW, edgeY, rx + halfW, edgeY + tipH, tier)
    end
  end

  if level == 0 then
    -- Level-0 wheel / center chip: anchor cleanly below Level-0 by default (flipping above near bottom edge),
    -- falling back to sides / stack only if an open nested bubble or hoverPill blocks both.
    local pad = wheel.BTN / 2 + wheel.TIP_LABEL_PAD
    local l0MinY, l0MaxY = -safeNum(f.radius, 0), safeNum(f.radius, 0)
    for i = 1, #(wheel.list or {}) do
      local s = wheel.slices[i]
      if s and s.spot then
        l0MinY = min(l0MinY, s.spot.y - pad)
        l0MaxY = max(l0MaxY, s.spot.y + pad)
      end
    end
    local rx = clampX(cx)
    local belowY = cy + l0MinY - gap
    local aboveY = cy + l0MaxY + gap
    local okBelow = consider("TOP", rx, belowY, rx - halfW, belowY - tipH, rx + halfW, belowY, 0)
    if not okBelow then
      local okAbove = consider("BOTTOM", rx, aboveY, rx - halfW, aboveY, rx + halfW, aboveY + tipH, 1)
      if not okAbove then
        tryRight(cx + aR + gap, 2)
        tryLeft(cx - aR - gap, 2)
        tryBelow(belowY, 2)
        tryAbove(aboveY, 2)
      end
    end
  else
    -- Level-1 / Level-2 active bubble or ring: test RIGHT, LEFT, BELOW, ABOVE right outside active bubble (14px margin)
    -- and choose the closest zero-overlap position to the hovered button (bx, by).
    tryRight(acx + aR + gap, 0)
    tryLeft(acx - aR - gap, 0)
    tryBelow(acy - aR - gap, 0)
    tryAbove(acy + aR + gap, 0)
  end

  -- Graceful fallback around the full pie stack if every near-bubble side clipped or overlapped another bubble
  if not best or best.hits > 0 or best.clipN > 0 then
    local sMinX, sMaxX, sMinY, sMaxY
    for i = 1, #discs do
      local d = discs[i]
      local x0, x1, y0, y1 = d[1] - d[3], d[1] + d[3], d[2] - d[3], d[2] + d[3]
      sMinX = sMinX and min(sMinX, x0) or x0
      sMaxX = sMaxX and max(sMaxX, x1) or x1
      sMinY = sMinY and min(sMinY, y0) or y0
      sMaxY = sMaxY and max(sMaxY, y1) or y1
    end
    local tMinY, tMaxY = wheel.tipBounds(owner)
    sMinY = min(sMinY or (cy + tMinY), cy + tMinY)
    sMaxY = max(sMaxY or (cy + tMaxY), cy + tMaxY)
    tryRight(sMaxX + gap, 3)
    tryLeft(sMinX - gap, 3)
    tryBelow(sMinY - gap, 3)
    tryAbove(sMaxY + gap, 3)
  end

  try(tt.SetFrameStrata, tt, "TOOLTIP")
  try(tt.ClearAllPoints, tt)
  if best then
    try(tt.SetPoint, tt, best.point, f, "CENTER", best.ax - cx, best.ay - cy)
  else
    local minY, maxY = wheel.tipBounds(owner)
    local dx = clampX(cx) - cx
    if cy + minY - gap - tipH < margin then
      try(tt.SetPoint, tt, "BOTTOM", f, "CENTER", dx, maxY + gap)
    else
      try(tt.SetPoint, tt, "TOP", f, "CENTER", dx, minY - gap)
    end
  end
end

-- True ONLY when owner is one of the RP pie's own widgets (never UIParent, unit frames, or world mouseover tooltips).
function wheel.isPieTooltipOwner(owner)
  if owner == nil or isSecret(owner) then return false end
  if owner == wheel.tipped or owner == wheel.icon or owner == wheel.chip then return true end
  if type(wheel.slices) == "table" then
    for _, b in ipairs(wheel.slices) do
      if b == owner then return true end
    end
  end
  local A = ns.rpActions
  if type(A) == "table" and type(A.overlays) == "table" then
    for _, o in pairs(A.overlays) do
      if o == owner then return true end
    end
  end
  local S = ns.rpPieSets
  if type(S) == "table" and type(S.overlays) == "table" then
    for _, o in pairs(S.overlays) do
      if o == owner then return true end
    end
  end
  local G = ns.rpPieRing
  if type(G) == "table" then
    if type(G.buttons) == "table" then
      for _, rb in ipairs(G.buttons) do
        if rb == owner then return true end
      end
    end
    if type(G.subButtons) == "table" then
      for _, sb in ipairs(G.subButtons) do
        if sb == owner then return true end
      end
    end
  end
  if type(owner) == "table" then
    local ok, flag = pcall(rawget, owner, "ffPieTip")
    if ok and not isSecret(flag) and flag == true then return true end
  end
  return false
end

local hookedTooltips = {}
local suppressingTooltip = false

-- Suppresses non-pie world/HUD mouseover tooltips (Blizzard cursor/HUD tooltip, TipTac, TinyTooltip, ElvUI, etc.)
-- while the RP pie is open. Zero taint: reads only, never writes custom fields onto GameTooltip.
function wheel.suppressWorldTooltip()
  if not wheel.isOpen or suppressingTooltip then return false end
  local tt = GameTooltip
  if not tt then return false end
  local shown = try(tt.IsShown, tt)
  if isSecret(shown) or shown ~= true then return false end
  local owner = try(tt.GetOwner, tt)
  if isSecret(owner) or not wheel.isPieTooltipOwner(owner) then
    suppressingTooltip = true
    try(tt.Hide, tt)
    suppressingTooltip = false
    return true
  end
  return false
end

function wheel.hookTooltip()
  local tt = GameTooltip
  if not tt or hookedTooltips[tt] then return end
  if type(tt.HookScript) == "function" then
    local ok = pcall(tt.HookScript, tt, "OnShow", function()
      if wheel.isOpen then pcall(wheel.suppressWorldTooltip) end
    end)
    if ok then hookedTooltips[tt] = true end
  end
end

function wheel.tip(b)
  local tt, s, f = GameTooltip, b and b.sit, wheel.frame
  if not (tt and s and f) then return end
  try(tt.SetOwner, tt, b, "ANCHOR_NONE")
  wheel.tipped = b
  wheel.placeTip(tt, b)
  wheel.tipLines(tt, s)
  wheel.placeTip(tt, b)
end

-- While a button's tooltip is up with a rest in it: drawn again as its clock changes, once a second (and its rest
-- line gone once it's over); and as what it casts changes (a long buff's: who needs it now, RpBuffs.lua). Looked at
-- TIP_TICK apart, not every frame.
wheel.TIP_TICK = 0.25
function wheel.tickTip(dt)
  local b, tt = wheel.tipped, GameTooltip
  if not b then return end
  wheel.tipWait = (wheel.tipWait or 0) - num(dt, 0)
  if wheel.tipWait > 0 then return end
  wheel.tipWait = wheel.TIP_TICK
  if not (tt and b.sit and try(tt.IsOwned, tt, b)) then
    wheel.tipped = nil
    return
  end
  if wheel.restClock(b.sit) ~= wheel.tipClock or rp.castNote(b.sit) ~= wheel.tipNote
    or wheel.reagentLine(b.sit) ~= wheel.tipReagent
    or wheel.profSwapLine(b.sit) ~= wheel.tipProfSwap then wheel.tip(b) end
end

-- The clock in s's tooltip, drawn again as it changes (wheel.tickTip): its own when it has one (Flight's, how long till
-- you land: RpFlight.lua), else a rest's ("3:12") while its line rests (rp.restLeft); nil when it has none.
function wheel.restClock(s)
  if type(s) == "table" and type(s.clock) == "function" then return s.clock(s) end
  local left = type(s) == "table" and rp.restLeft(s) or 0
  return left > 0 and R.restClock(left) or nil
end

-- A situation's (or a fly-out spell's) tooltip text: its name, its first line, what it casts, how long its line rests
-- (counting down while it's up: wheel.step), what each click does.
wheel.SMART_HINTS = {
  lore    = "Target an enemy for boss/foe lore, or untargeted for earned place, race & class history.",
  setting = "Remarks on your current place, time of day, holiday, season, live weather, and nearby friends.",
  vibe    = "Takes in iconic Azeroth & Forever scenic vistas outdoors, live weather wonder, or indoor atmosphere.",
  cheers  = "Raises a glass to your target or group - friendly 'I see you / we did it / great job' celebration.",
  grats   = "Congratulates a target, or comments on recent /roll & Need/Greed rolls when untargeted.",
  wish    = "Wishes luck and weaves your Chase Loot (/rp chase) or targeted boss drops.",
  laugh   = "Laughs with a target, or reacts to tragic/close rolls when untargeted.",
  comfort = "Comforts a target, or consoles a tragic roll when untargeted.",
  onward  = "Rallies the group, pauses if a healer is low on mana, and notes worn gear.",
  victory = "Celebrates the win (remembers hard/close fights for 2 min even after healing up).",
  thanks  = "Thanks your target, with special lines right after a resurrection.",
  hello   = "Greets your target (blends race, title, guild-run camaraderie, and local flair).",
  bye     = "Bids farewell (thanks guests for joining your guild's run and notes local flair).",
  welcome = "Welcomes players to your group or run (scaling guild camaraderie by guildmates & GOATED guests).",
  joke    = "Tells a joke, or one at your target's expense.",
}

function wheel.tipLines(tt, s)
  wheel.tipClock, wheel.tipNote, wheel.tipReagent, wheel.tipProfSwap = nil, nil, nil, nil
  if s.tip then return s.tip(tt, s) end -- a slice of its own (the pie's Sets)
  try(tt.SetText, tt, s.label)
  -- what it's about now in plain words, in place of its first line (Flight's: where to and how long, RpFlight.lua)
  local about = type(s.about) == "function" and s.about(s) or nil
  if type(about) == "table" then
    for _, l in ipairs(about) do try(tt.AddLine, tt, l[1], l[2] or 1, l[3] or 1, l[4] or 1, true) end
  elseif not s.silent and s.lines and s.lines[1] then try(tt.AddLine, tt, rp.lineLabel(s.lines[1]), 1, 1, 1, true) end
  local cast = rp.castNote(s)
  wheel.tipNote = cast
  if cast then try(tt.AddLine, tt, cast, 0.5, 0.85, 1, true) end
  local profSwap = wheel.profSwapLine(s)
  wheel.tipProfSwap = profSwap
  if profSwap then try(tt.AddLine, tt, profSwap, 0.48, 0.92, 0.62, true) end
  local rLine, rr, rg, rb = wheel.reagentLine(s)
  wheel.tipReagent = rLine
  if rLine then try(tt.AddLine, tt, rLine, rr, rg, rb, true) end
  local hint = (not cast and not s.flyout and not s.silent and type(s.key) == "string") and wheel.SMART_HINTS[s.key] or nil
  if hint then try(tt.AddLine, tt, hint, 0.68, 0.88, 1.0, true) end
  if not s.silent then
    local clock = wheel.restClock(s)
    wheel.tipClock = clock
    if clock and not s.clock then try(tt.AddLine, tt, "Line rests " .. clock .. ". Ctrl: say it now.", 0.7, 0.7, 0.7, true) end
  end
  if s.flyout then
    if s.key == "professions" then
      local useBlizz = type(ns.ff) == "table" and type(ns.ff.useBlizzardProfFrames) == "function"
        and ns.ff.useBlizzardProfFrames() == true
      try(tt.AddLine, tt, useBlizz and "Click or release here: open Professions Book."
        or "Click or release here: open All Professions.", 1, 0.82, 0, true)
      try(tt.AddLine, tt, "Hover or flick out: your professions. Right-click: pick a line.", 0.85, 0.85, 0.85, true)
    else
      try(tt.AddLine, tt, "Click: its spells, in a ring round it. Held wheel key: flick to it, then on to a spell. "
        .. "Right-click: pick a line.", 1, 0.82, 0, true)
    end
  elseif s.silent then
    local A = ns.rpActions
    local hasFire = s.key == "cooking" and not try(InCombatLockdown) and A and A.campfireKits and #A.campfireKits() > 0
    if hasFire then
      try(tt.AddLine, tt, "Click: open Cooking. Slide out: build a campfire.", 1, 0.82, 0, true)
    else
      local act = s.casts and "cast it silently." or "open it silently."
      local right = (s.lines and #s.lines > 0) and " Right-click: pick a line." or ""
      try(tt.AddLine, tt, "Click: " .. act .. right, 1, 0.82, 0, true)
    end
  elseif s.townOnly then
    local A = ns.rpActions
    local inTown = A and A.inTown and A.inTown()
    local hasFire = s.key == "cooking" and not try(InCombatLockdown) and A and A.campfireKits and #A.campfireKits() > 0
    local fire = hasFire and " Slide out: build a campfire." or ""
    if inTown then
      local other = rp.wayFor(s) == "group" and "/say" or "your group"
      try(tt.AddLine, tt, "Click: a random line (" .. #s.lines .. "), to " .. rp.chatTo(false, s) .. ". Shift: " .. other
        .. ". Alt: emote only. Right-click: pick one." .. fire, 1, 0.82, 0, true)
    else
      local act = s.casts and "cast silently here" or "open silently here"
      try(tt.AddLine, tt, "Click: " .. act .. " (RP lines play in inns & towns; Ctrl: say now). Right-click: pick a line."
        .. fire, 1, 0.82, 0, true)
    end
  else
    local other = rp.wayFor(s) == "group" and "/say" or "your group"
    try(tt.AddLine, tt, "Click: a random line (" .. #s.lines .. "), to " .. rp.chatTo(false, s) .. ". Shift: " .. other
      .. ". Alt: emote only. Right-click: pick one.", 1, 0.82, 0, true)
  end
  if not s.silent then try(tt.AddLine, tt, "In a macro: /rp " .. s.key, 0.6, 0.6, 0.6, true) end
  try(tt.Show, tt)
end

-- Picker anchored with its TOPLEFT corner bottom-right of the mouse cursor (mouse sits at top-left of the UI),
-- clamped cleanly to screen bounds only when the right or bottom edge would clip off-screen.
function wheel.placePicker(menu)
  local mx, my = wheel.cursor()
  local sw = num(try(UIParent.GetWidth, UIParent), 1024)
  local sh = num(try(UIParent.GetHeight, UIParent), 768)
  local mw = num(try(menu.GetWidth, menu), 200)
  local mh = num(try(menu.GetHeight, menu), 100)
  local pad = wheel.MARGIN or 6
  local x = mx + 4
  local y = my - 4
  if x + mw > sw - pad then x = max(pad, sw - pad - mw) end
  if x < pad then x = pad end
  if y - mh < pad then y = min(sh - pad, pad + mh) end
  if y > sh - pad then y = sh - pad end
  menu:ClearAllPoints()
  menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
end

-- Click: a random line, to /say or your group (Say or Group: rp.channel; the tapped pie's chip, or Lines to in Options
-- or the editor), and the wheel closes. Shift: the
-- other way. Alt: the action alone, as /e. Right-click: that situation's picker. cast: the click cast its spell
-- (RpActions' secure button over it, or the pie key's release): its line rests a while after it went (rp.send), the
-- cast answering the press; Ctrl: it goes.
-- Every press says something: the line, or one short line on why not (and the wheel stays open to try another).
function wheel.click(b, mouse, cast)
  local s = b.sit
  if not s or not wheel.isOpen then return end
  if s.click then return s.click(b, mouse, cast) end -- a slice of its own (the pie's Sets, Combat Gear)
  if mouse == "RightButton" then
    rp.togglePicker(s, b, wheel.placePicker, function() wheel.close() end)
    return
  end
  -- a fly-out's spells: its ring, to click (RpPieRing.lua); the wheel stays open
  local ring = ns.rpPieRing
  if ring and ring.kindOf(s) then return ring.sliceClick(b) end
  if s.silent then
    wheel.close()
    return
  end
  local A = ns.rpActions
  if s.townOnly and A and not A.inTown() and not rp.force() then
    wheel.close()
    return
  end
  local prevVia = rp._sendVia
  if not prevVia then rp._sendVia = "tap-slice-click" end
  local okSend, said = pcall(rp.send, s.key, nil, rp.shift(), rp.alt(), cast)
  rp._sendVia = prevVia
  if okSend and rp.answer(said) then wheel.close() end
end

-- The editor or restore changed the situations: an open wheel shows them (a new one fans out), and the pie's rings
-- know them (Talk's lines, a situation given a spell: RpPieRing.lua's snippets; in a fight, once it's over).
function rp.redraw()
  if wheel.isOpen then wheel.refresh() end
  local ring = ns.rpPieRing
  if ring and ring.header and not (wheel.isOpen and wheel.held) then pcall(ring.arm) end
end

-- --------------------------------------------------------------------- events --

wheel.hookTooltip()

local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "BAG_UPDATE", "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN", "ACTIONBAR_UPDATE_COOLDOWN" }) do pcall(ev.RegisterEvent, ev, e) end
  ev:SetScript("OnEvent", function(_, event)
    if event == "BAG_UPDATE_DELAYED" or event == "BAG_UPDATE" then
      pcall(wheel.refreshCounts)
      return
    elseif event == "SPELL_UPDATE_COOLDOWN" or event == "BAG_UPDATE_COOLDOWN" or event == "ACTIONBAR_UPDATE_COOLDOWN" then
      pcall(wheel.refreshCooldowns)
      return
    end

    pcall(function()
      local c = rp.charDB()
      -- the test build's bar kept its shown-or-not as rpBar
      if c.rpIcon == nil and c.rpBar ~= nil then c.rpIcon = c.rpBar end
      c.rpBar = nil
      if c.rpIcon then rp.showIcon(true) end
    end)
  end)
end
