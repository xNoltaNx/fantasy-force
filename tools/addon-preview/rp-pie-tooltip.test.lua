-- RP Pie tooltip placement & mouseover HUD/world tooltip suppression (RpWheel.lua + RpPieRing.lua, run by kos.test.ts):
--   1. Selected-button tooltip sits cleanly below the entire pie (TOP anchored below minY - 14) at TOOLTIP strata,
--      never in the center where HUD frames/sub-rings cover it.
--   2. Flips cleanly above the pie (BOTTOM anchored above maxY + 14) near the bottom edge (with TIP_H_ROOM fallback).
--   3. Clamps horizontally inside [12, sw - 12] near left/right screen edges.
--   4. Expands vertical bounds to clear open sub-rings / bubbles & 2nd-level sub-bubbles (both bubble & ring layouts).
--   5. Suppresses non-pie world/HUD mouseover tooltips (UIParent / unitframe / cursor / UPDATE_MOUSEOVER_UNIT) while
--      the RP pie is open (tap, wheel, and hold-swipe), preserves pie-owned tooltips, and resumes immediately on close.
--   6. Secret-value safe (issecretvalue), zero taint, zero blocked actions, zero UISpecialFrames.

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

local SW, SH = 1440, 870
local cursor = { x = 720, y = 460 }

local SPELLS = {
  ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
  ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true, ["Teleport: Thunder Bluff"] = true,
  ["Cooking"] = true, ["Tailoring"] = true, ["First Aid"] = true,
}

local function mk(name, extra)
  local opts = {
    name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, bindingsXml = BINDINGS_XML, screen = { w = SW, h = SH },
    db = {}, charDB = { rpVoice = { voice = "jovial" } },
    known = SPELLS,
    profs = { { name = "Cooking", skill = 300, max = 300 }, { name = "Tailoring", skill = 300, max = 300 } },
    items = { [279960] = { name = "Basic Campfire Kit", icon = "Spell_Fire_Fire" },
      [279961] = { name = "Journeyman Campfire Kit", icon = "Spell_Fire_Fire" } },
    bags = { [0] = { { id = 279960, count = 3 }, { id = 279961, count = 1 } } },
    time = function() return now end, now = function() return now end, after = after,
    cursor = function() return cursor.x, cursor.y end,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do FakeGame.update(c, 1 / 60) end
end

local function slices(c)
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit then out[#out + 1] = b end end
  return out
end

local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no slice " .. tostring(key), 2)
end

local function openTapAt(c, x, y)
  cursor.x, cursor.y = x, y
  local W = c.ns.rpWheel
  W.close(true)
  W.open({ x = x, y = y }, false)
  tick(c, 0.35)
end

local function anchorPoint(c, tt)
  local tp = tt._points[1]
  check(tp ~= nil, "GameTooltip has an anchor point")
  local l, b, w, h = FakeGame.rect(c, tp.rel)
  local ax = l + FakeGame.POINTS[tp.relPoint][1] * w + tp.x
  local ay = b + FakeGame.POINTS[tp.relPoint][2] * h + tp.y
  return tp, ax, ay
end

local function tipRect(c, tt)
  local W = c.ns.rpWheel
  local tp, ax, ay = anchorPoint(c, tt)
  local w = tt:GetWidth()
  local h = tt:GetHeight()
  if not w or w <= 0 then w = W.TIP_W_ROOM end
  if not h or h <= 0 then h = W.TIP_H_ROOM end
  local pt = FakeGame.POINTS[tp.point] or { 0.5, 0.5 }
  local l = ax - pt[1] * w
  local b = ay - pt[2] * h
  return { l = l, b = b, r = l + w, t = b + h, w = w, h = h, cx = l + w / 2, cy = b + h / 2 }, tp, ax, ay
end

local function rectsOverlap(a, b)
  return a.l < b.r - 0.01 and b.l < a.r - 0.01 and a.b < b.t - 0.01 and b.b < a.t - 0.01
end

local function rectHitsCircle(r, cx, cy, rad)
  local nx = math.max(r.l, math.min(cx, r.r))
  local ny = math.max(r.b, math.min(cy, r.t))
  local dx, dy = cx - nx, cy - ny
  return (dx * dx + dy * dy) < (rad - 0.01) * (rad - 0.01)
end

local function assertTipClear(c, tt, discs, what)
  local W = c.ns.rpWheel
  check(tt:GetFrameStrata() == "TOOLTIP", what .. ": TOOLTIP strata")
  local tr = tipRect(c, tt)
  check(tr.l >= 11.9 and tr.r <= SW - 11.9 and tr.b >= 11.9 and tr.t <= SH - 11.9,
    what .. string.format(": inside viewport [12,%d]x[12,%d], got [%.1f,%.1f..%.1f,%.1f]", SW - 12, SH - 12, tr.l, tr.b, tr.r, tr.t))
  for _, d in ipairs(discs or {}) do
    check(not rectHitsCircle(tr, d.x, d.y, d.r),
      what .. string.format(": tooltip [%.1f,%.1f..%.1f,%.1f] overlaps disc %s (%.1f,%.1f, R=%.1f)",
        tr.l, tr.b, tr.r, tr.t, tostring(d.name), d.x, d.y, d.r))
  end
  local pill = W.hoverPill
  if pill and pill:IsShown() then
    local pl, pb, pw, ph = FakeGame.rect(c, pill)
    local pr = { l = pl, b = pb, r = pl + pw, t = pb + ph }
    check(not rectsOverlap(tr, pr),
      what .. string.format(": tooltip [%.1f,%.1f..%.1f,%.1f] overlaps hoverPill [%.1f,%.1f..%.1f,%.1f]",
        tr.l, tr.b, tr.r, tr.t, pr.l, pr.b, pr.r, pr.t))
  end
  return tr
end

-- ================================================================ 1. Default below-pie placement ==
do
  local C = mk("Tip Center")
  local W = C.ns.rpWheel
  local tt = C.env.GameTooltip

  openTapAt(C, 720, 480)
  local water = sliceFor(C, "water")
  water._scripts.OnEnter(water)
  tick(C, 0.05)

  check(tt:IsShown() and tt:GetOwner() == water, "slice hover shows GameTooltip owned by the slice")
  check(tt:GetFrameStrata() == "TOOLTIP", "pie tooltip renders at TOOLTIP strata: " .. tostring(tt:GetFrameStrata()))

  local minY, maxY = W.tipBounds(water)
  local tp, ax, ay = anchorPoint(C, tt)
  check(tp.point == "TOP" and tp.rel == W.frame and tp.relPoint == "CENTER",
    "default placement anchors TOP below wheel.frame CENTER, got " .. tostring(tp.point))
  check(tp.y <= minY - 14 + 0.01, "tooltip sits below minY - 14: y=" .. tostring(tp.y) .. " minY=" .. tostring(minY))
  check(math.abs(tp.x) < 0.01, "centered pie has dx == 0: got " .. tostring(tp.x))
  -- Must clear every slice button AND its outward label (~BTN/2 + 26)
  for _, b in ipairs(slices(C)) do
    local sliceBottom = 480 + b.spot.y - (W.BTN / 2 + 26)
    check(ay <= sliceBottom - 13.9,
      b.sit.label .. " clears tooltip: ay=" .. tostring(ay) .. " sliceBottom=" .. tostring(sliceBottom))
  end
  check(ay < 480 - W.frame.radius, "tooltip sits well clear of center and pie outer radius")
  water._scripts.OnLeave(water)

  -- Center Say/Group chip uses wheel.placeTip too (below the pie, TOOLTIP strata, never side-centered at y=0)
  local chip = W.chip
  check(chip ~= nil and chip:IsShown(), "tapped pie shows center Say/Group chip")
  chip._scripts.OnEnter(chip)
  check(tt:IsShown() and tt:GetOwner() == chip, "chip hover shows GameTooltip owned by chip")
  local ctp = tt._points[1]
  check(ctp and ctp.point == "TOP" and ctp.rel == W.frame and ctp.y <= minY - 14 + 0.01,
    "chip tooltip anchors TOP below the pie: point=" .. tostring(ctp and ctp.point) .. " y=" .. tostring(ctp and ctp.y))
  check(tt:GetFrameStrata() == "TOOLTIP", "chip tooltip sits at TOOLTIP strata")
  chip._scripts.OnLeave(chip)
  W.close(true)
  check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, "Part 1: zero taint / blocked")
end

-- ================================================================ 2. Bottom-edge flip above pie ==
do
  local C = mk("Tip Bottom")
  local W = C.ns.rpWheel
  local tt = C.env.GameTooltip

  -- Near bottom of screen: cy + minY - 14 - TIP_H_ROOM < 12 -> flips cleanly ABOVE the pie
  openTapAt(C, 720, 120)
  local water = sliceFor(C, "water")
  water._scripts.OnEnter(water)
  local minY, maxY = W.tipBounds(water)
  local tp, _, ay = anchorPoint(C, tt)
  check(tp.point == "BOTTOM" and tp.rel == W.frame and tp.relPoint == "CENTER",
    "near bottom edge flips to BOTTOM above wheel.frame CENTER, got " .. tostring(tp.point))
  check(tp.y >= maxY + 14 - 0.01, "flipped tooltip sits above maxY + 14: y=" .. tostring(tp.y) .. " maxY=" .. tostring(maxY))
  for _, b in ipairs(slices(C)) do
    local sliceTop = 120 + b.spot.y + (W.BTN / 2 + 26)
    check(ay >= sliceTop + 13.9,
      b.sit.label .. " clears flipped tooltip: ay=" .. tostring(ay) .. " sliceTop=" .. tostring(sliceTop))
  end
  water._scripts.OnLeave(water)

  -- Explicit laid-out tooltip height overrides fallback: tight spot flips for tall tooltip, stays below for short
  openTapAt(C, 720, 310)
  water = sliceFor(C, "water")
  local bMinY = W.tipBounds(water)
  -- At cy = 310, room below = 310 + bMinY - 14 (~140). Tall (180) flips above; short (60) stays below!
  tt:SetSize(240, 180)
  W.tip(water)
  check(tt._points[1].point == "BOTTOM", "tall tooltip (" .. tostring(310 + bMinY - 14 - 180) .. " < 12) flips above")
  tt:SetSize(240, 60)
  W.tip(water)
  check(tt._points[1].point == "TOP", "short tooltip (" .. tostring(310 + bMinY - 14 - 60) .. " >= 12) stays below")
  tt:SetSize(0, 0)
  W.close(true)
  check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, "Part 2: zero taint / blocked")
end

-- ================================================================ 3. Horizontal screen-edge clamping ==
do
  local C = mk("Tip Clamp")
  local W = C.ns.rpWheel
  local tt = C.env.GameTooltip
  tt:SetSize(260, 120)

  -- Left edge (cx = 40): tooltip left edge must stay >= 12
  openTapAt(C, 40, 500)
  local water = sliceFor(C, "water")
  W.tip(water)
  local tpL, axL = anchorPoint(C, tt)
  check(tpL.x > 0, "near left edge shifts tooltip right (dx=" .. tostring(tpL.x) .. ")")
  check(axL - 130 >= 11.99, "left edge clamped >= 12: left=" .. tostring(axL - 130))

  -- Right edge (cx = 1400): tooltip right edge must stay <= SW - 12
  openTapAt(C, 1400, 500)
  water = sliceFor(C, "water")
  W.tip(water)
  local tpR, axR = anchorPoint(C, tt)
  check(tpR.x < 0, "near right edge shifts tooltip left (dx=" .. tostring(tpR.x) .. ")")
  check(axR + 130 <= SW - 11.99, "right edge clamped <= sw - 12: right=" .. tostring(axR + 130))

  tt:SetSize(0, 0)
  W.close(true)
  check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, "Part 3: zero taint / blocked")
end

-- ==================================== 4. Active-bubble proximity & multi-level clearance (image-42.png) ==
do
  local C = mk("Tip SubRing")
  local W = C.ns.rpWheel
  local G = C.ns.rpPieRing
  local tt = C.env.GameTooltip

  -- 4a. image-42.png scenario: Talk -> Cheer & Wit -> Wish (Level-2 sub-bubble)!
  -- GameTooltip MUST sit right beside/near the Level-2 sub-bubble (< 260px from Level-2 center, NOT 450px below L0)
  -- with ZERO overlap against Level 0, Level 1, Level 2, or wheel.hoverPill!
  openTapAt(C, 720, 420)
  local talk = sliceFor(C, "talk")
  talk._scripts.OnEnter(talk)
  tick(C, 0.4)
  talk._scripts.OnLeave(talk)
  check(G.isOpen() and G.cur and G.cur.geo, "Talk Level-1 bubble opens on hover")

  local cheerBtn
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.isTalkBucket and rb.item.bucketKey == "cheer" then cheerBtn = rb break end
  end
  check(cheerBtn ~= nil, "Cheer & Wit bucket present in Talk bubble")
  local cl, cb, cw, ch = FakeGame.rect(C, cheerBtn)
  cursor.x, cursor.y = cl + cw / 2, cb + ch / 2
  cheerBtn._scripts.OnEnter(cheerBtn)
  tick(C, 0.4)
  check(G.sub ~= nil and G.sub.geo ~= nil, "Cheer & Wit Level-2 sub-bubble opens")
  cheerBtn._scripts.OnLeave(cheerBtn)

  local discs3 = {
    { name = "L0", x = 720, y = 420, r = W.frame.radius },
    { name = "L1", x = G.cur.rx, y = G.cur.ry, r = G.cur.geo.R },
    { name = "L2", x = G.sub.rx, y = G.sub.ry, r = G.sub.geo.R },
  }

  local wishBtn
  for _, sb in ipairs(G.subButtons) do
    if sb.item and sb.item.sit and sb.item.sit.key == "wish" then wishBtn = sb break end
  end
  check(wishBtn ~= nil, "Wish button present in Cheer & Wit Level-2 sub-bubble")

  for _, sz in ipairs({ { 0, 0, "fallback-size" }, { 240, 120, "laid-out-size" } }) do
    tt:SetSize(sz[1], sz[2])
    local wl, wb, ww, wh = FakeGame.rect(C, wishBtn)
    cursor.x, cursor.y = wl + ww / 2, wb + wh / 2
    wishBtn._scripts.OnEnter(wishBtn)
    tick(C, 0.1)
    check(tt:IsShown() and tt:GetOwner() == wishBtn, "Wish hover shows GameTooltip (" .. sz[3] .. ")")
    check(W.hoverPill and W.hoverPill:IsShown() and W.hoverPill.text:GetText() == "Wish",
      "Wish hoverPill visible alongside tooltip (" .. sz[3] .. ")")
    local tr = assertTipClear(C, tt, discs3, "L2 Wish " .. sz[3])
    local distL2 = math.sqrt((tr.cx - G.sub.rx) ^ 2 + (tr.cy - G.sub.ry) ^ 2)
    check(distL2 < 260,
      "Wish tooltip must sit near Level-2 center (< 260px, not 450px below L0): dist=" .. string.format("%.1f", distL2))
    wishBtn._scripts.OnLeave(wishBtn)
  end

  -- Every item in Cheer & Wit Level-2 sub-bubble clears all 3 bubbles + hoverPill and stays < 260px from L2 center
  tt:SetSize(240, 120)
  for _, sb in ipairs(G.subButtons) do
    if sb.item and sb.item.sit then
      local sl, sbY, sw2, sh2 = FakeGame.rect(C, sb)
      cursor.x, cursor.y = sl + sw2 / 2, sbY + sh2 / 2
      sb._scripts.OnEnter(sb)
      tick(C, 0.05)
      local tr = assertTipClear(C, tt, discs3, "L2 " .. sb.item.label)
      local distL2 = math.sqrt((tr.cx - G.sub.rx) ^ 2 + (tr.cy - G.sub.ry) ^ 2)
      check(distL2 < 260, sb.item.label .. " tooltip sits near L2 center (< 260px): dist=" .. string.format("%.1f", distL2))
      sb._scripts.OnLeave(sb)
    end
  end
  tt:SetSize(0, 0)

  -- 4b. Level-1 Portal bubble (below pie, both high and near bottom edge): near Level-1 bubble, zero overlap
  openTapAt(C, 720, 680)
  local baseMinY = W.tipBounds()
  local portal = sliceFor(C, "portal")
  FakeGame.click(C, portal, "LeftButton")
  tick(C, 0.4)
  check(G.isOpen() and G.cur ~= nil, "Portal sub-bubble opens on tap click")

  local oldRy = G.cur.ry
  G.cur.ry = 680 - 260
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.spot then
      rb.spot.y = rb.spot.y - (oldRy - G.cur.ry)
    end
  end
  local subMinY = W.tipBounds()
  check(subMinY < baseMinY - 100,
    "open sub-ring below pie expands minY: base=" .. tostring(baseMinY) .. " sub=" .. tostring(subMinY))

  local rb1 = G.buttons[1]
  rb1._scripts.OnEnter(rb1)
  check(tt:IsShown() and tt:GetOwner() == rb1, "sub-ring button hover shows GameTooltip")
  local discsL1High = {
    { name = "L0", x = 720, y = 680, r = W.frame.radius },
    { name = "L1", x = G.cur.rx, y = G.cur.ry, r = G.cur.geo.R },
  }
  local tr1 = assertTipClear(C, tt, discsL1High, "L1 Portal high")
  local distL1 = math.sqrt((tr1.cx - G.cur.rx) ^ 2 + (tr1.cy - G.cur.ry) ^ 2)
  check(distL1 < 280, "L1 Portal tooltip sits right beside L1 bubble: dist=" .. string.format("%.1f", distL1))
  rb1._scripts.OnLeave(rb1)

  -- Downward sub-ring near bottom of screen (cy = 440): tooltip stays near L1 on clear side (never clips bottom or L0!)
  openTapAt(C, 720, 440)
  portal = sliceFor(C, "portal")
  FakeGame.click(C, portal, "LeftButton")
  tick(C, 0.4)
  local dyShift = G.cur.ry - (440 - 260)
  G.cur.ry = 440 - 260
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.spot then rb.spot.y = rb.spot.y - dyShift end
  end
  rb1 = G.buttons[1]
  rb1._scripts.OnEnter(rb1)
  local discsL1Low = {
    { name = "L0", x = 720, y = 440, r = W.frame.radius },
    { name = "L1", x = G.cur.rx, y = G.cur.ry, r = G.cur.geo.R },
  }
  local trLow = assertTipClear(C, tt, discsL1Low, "L1 Portal near bottom")
  local distL1Low = math.sqrt((trLow.cx - G.cur.rx) ^ 2 + (trLow.cy - G.cur.ry) ^ 2)
  check(distL1Low < 280, "near-bottom L1 tooltip stays right beside L1 (left/right): dist=" .. string.format("%.1f", distL1Low))
  rb1._scripts.OnLeave(rb1)

  -- 4c. 2nd-level sub-bubble (Professions -> Cooking -> Campfire Kits): right beside Level-2 bubble, zero overlap!
  openTapAt(C, 720, 500)
  local prof = sliceFor(C, "professions")
  prof._scripts.OnEnter(prof)
  tick(C, 0.45)
  check(G.isOpen(), "Professions bubble opens on hover")
  local cookBtn
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.opt and rb.opt.key == "cooking" then cookBtn = rb break end
  end
  check(cookBtn ~= nil, "Cooking button present in Professions bubble")
  prof._scripts.OnLeave(prof)
  local kl, kb, kw, kh = FakeGame.rect(C, cookBtn)
  cursor.x, cursor.y = kl + kw / 2, kb + kh / 2
  cookBtn._scripts.OnEnter(cookBtn)
  tick(C, 0.35)
  check(G.sub ~= nil, "Cooking 2nd-level campfire sub-bubble opens")
  local sb1 = G.subButtons[1]
  check(sb1 ~= nil and sb1.item ~= nil, "2nd-level campfire sub-button exists")
  sb1._scripts.OnEnter(sb1)
  check(tt:IsShown() and tt:GetOwner() == sb1, "2nd-level sub-button hover shows GameTooltip")
  local discsCook = {
    { name = "L0", x = 720, y = 500, r = W.frame.radius },
    { name = "L1", x = G.cur.rx, y = G.cur.ry, r = G.cur.geo.R },
    { name = "L2", x = G.sub.rx, y = G.sub.ry, r = G.sub.geo.R },
  }
  local trCook = assertTipClear(C, tt, discsCook, "L2 Cooking Campfire")
  local distCook = math.sqrt((trCook.cx - G.sub.rx) ^ 2 + (trCook.cy - G.sub.ry) ^ 2)
  check(distCook < 260, "L2 Campfire tooltip sits right beside L2 bubble: dist=" .. string.format("%.1f", distCook))
  sb1._scripts.OnLeave(sb1)

  -- 4d. Ring layout mode (rpNested = "ring") also clears active ring and Level-0 cleanly
  G.setLayout("ring")
  openTapAt(C, 720, 620)
  portal = sliceFor(C, "portal")
  FakeGame.click(C, portal, "LeftButton")
  tick(C, 0.4)
  check(G.isOpen() and G.cur.layout == "ring", "ring layout opens")
  rb1 = G.buttons[1]
  rb1._scripts.OnEnter(rb1)
  local ringR = G.radius(#G.cur.angles) + W.BTN * W.HOVER / 2 + 6
  assertTipClear(C, tt, {
    { name = "L0", x = 720, y = 620, r = W.frame.radius },
    { name = "L1-ring", x = G.cur.rx, y = G.cur.ry, r = ringR },
  }, "Ring-layout Portal")
  rb1._scripts.OnLeave(rb1)

  W.close(true)
  check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, "Part 4: zero taint / blocked")
end

-- ================================================================ 5. Suppress world/HUD tooltips while pie open ==
do
  local C = mk("Tip Suppress", { gamepad = true })
  local W = C.ns.rpWheel
  local G = C.ns.rpPieRing
  local tt = C.env.GameTooltip
  local UIParent = C.env.UIParent
  local uiBefore = #(C.env.UISpecialFrames or {})

  -- Before opening pie: world/mouseover HUD tooltip shows normally
  tt:SetOwner(UIParent, "ANCHOR_CURSOR")
  tt:SetUnit("mouseover")
  tt:SetText("Orgrimmar Grunt")
  tt:Show()
  check(tt:IsShown(), "before pie opens, mouseover HUD tooltip shows normally")

  -- Opening the pie immediately hides any existing world/HUD tooltip
  openTapAt(C, 720, 460)
  check(W.isOpen == true, "pie is open")
  check(not tt:IsShown(), "opening pie immediately hides lingering world tooltip")

  -- Blizzard / TipTac / TinyTooltip / ElvUI mouseover HUD tooltip while pie is open -> suppressed immediately via OnShow hook!
  tt:SetOwner(UIParent, "ANCHOR_CURSOR")
  tt:SetUnit("mouseover")
  tt:SetText("Crossroads Guard")
  tt:Show()
  check(not tt:IsShown(), "UIParent ANCHOR_CURSOR mouseover tooltip is immediately hidden while pie is open")

  -- Non-pie unit frame / world widget tooltip -> also suppressed!
  local unitFrame = C.env.CreateFrame("Frame", "FakeMouseoverUnitFrame", UIParent)
  tt:SetOwner(unitFrame, "ANCHOR_NONE")
  tt:SetUnit("mouseover")
  tt:SetText("Searing Totem")
  tt:Show()
  check(not tt:IsShown(), "non-pie unitframe/totem tooltip is immediately hidden while pie is open")

  -- Silent update bypassing OnShow (e.g., UPDATE_MOUSEOVER_UNIT refreshing an already-shown tooltip) -> suppressed on wheel.step!
  tt._owner = UIParent
  tt._shown = true
  tick(C, 1 / 60)
  check(not tt:IsShown(), "wheel.step() catches and hides non-pie tooltip even without OnShow")

  -- Pie-owned tooltips STAY SHOWN while pie is open!
  local water = sliceFor(C, "water")
  water._scripts.OnEnter(water)
  tick(C, 0.05)
  check(tt:IsShown() and tt:GetOwner() == water, "pie slice tooltip stays shown while pie is open")
  water._scripts.OnLeave(water)

  -- Center chip tooltip stays shown
  local chip = W.chip
  chip._scripts.OnEnter(chip)
  tick(C, 0.05)
  check(tt:IsShown() and tt:GetOwner() == chip, "center chip tooltip stays shown while pie is open")
  chip._scripts.OnLeave(chip)

  -- Sub-ring button tooltip stays shown
  local portal = sliceFor(C, "portal")
  FakeGame.click(C, portal, "LeftButton")
  tick(C, 0.4)
  local rb1 = G.buttons[1]
  rb1._scripts.OnEnter(rb1)
  tick(C, 0.05)
  check(tt:IsShown() and tt:GetOwner() == rb1, "sub-ring button tooltip stays shown while pie is open")
  rb1._scripts.OnLeave(rb1)

  -- Explicit ffPieTip marker flag is recognized by isPieTooltipOwner
  local customPieBtn = C.env.CreateFrame("Button", nil, W.frame)
  customPieBtn.ffPieTip = true
  check(W.isPieTooltipOwner(customPieBtn) == true, "frame with ffPieTip == true is recognized as pie tooltip owner")
  check(W.isPieTooltipOwner(UIParent) == false, "UIParent is NOT a pie tooltip owner")
  check(W.isPieTooltipOwner(nil) == false, "nil is NOT a pie tooltip owner")
  check(W.isPieTooltipOwner(unitFrame) == false, "foreign frame is NOT a pie tooltip owner")
  tt:SetOwner(customPieBtn, "ANCHOR_NONE")
  tt:SetText("Custom Pie Widget")
  tt:Show()
  check(tt:IsShown(), "ffPieTip-marked widget tooltip stays shown while pie is open")
  tt:Hide()

  -- Hold-swipe mode (T held): mouseover HUD tooltip is also suppressed cleanly
  W.close(true)
  cursor.x, cursor.y = 720, 460
  W.open({ x = 720, y = 460 }, true)
  tick(C, 0.1)
  check(W.isOpen and W.held, "pie open in hold-swipe mode")
  tt:SetOwner(UIParent, "ANCHOR_CURSOR")
  tt:SetUnit("mouseover")
  tt:SetText("Held-Mode Mouseover NPC")
  tt:Show()
  check(not tt:IsShown(), "hold-swipe mode also suppresses world/HUD mouseover tooltip")

  -- Closing the pie immediately restores normal world/HUD mouseover tooltips (even before close animation finishes!)
  W.close(false)
  check(W.isOpen == false, "wheel.close() immediately sets isOpen = false")
  tt:SetOwner(UIParent, "ANCHOR_CURSOR")
  tt:SetUnit("mouseover")
  tt:SetText("Thrall")
  tt:Show()
  check(tt:IsShown() and tt:GetOwner() == UIParent, "after wheel.close(), mouseover HUD tooltips show normally again")
  tick(C, 0.3)
  check(tt:IsShown(), "mouseover HUD tooltip remains shown after close animation completes")

  -- Secret-value guard (WoW 12.0 issecretvalue): zero errors when GameTooltip returns secret values
  openTapAt(C, 720, 460)
  local secretOwner = {}
  local origIsSecret = C.env.issecretvalue
  C.env.issecretvalue = function(v) return v == secretOwner end
  tt._owner = secretOwner
  tt._shown = true
  local okSup, errSup = pcall(W.suppressWorldTooltip)
  check(okSup, "suppressWorldTooltip handles secret owner without error: " .. tostring(errSup))
  check(not tt:IsShown(), "secret owner is treated as non-pie and hidden safely")
  C.env.issecretvalue = origIsSecret
  W.close(true)

  -- Zero taint, zero blocked actions, zero UISpecialFrames, zero custom fields written onto GameTooltip
  local tainted = FakeGame.tainted(C)
  check(#tainted == 0, "ZERO Blizzard taint: " .. table.concat(tainted, "; "))
  check(#C.blocked == 0, "ZERO blocked actions: " .. table.concat(C.blocked, "; "))
  check(#(C.env.UISpecialFrames or {}) == uiBefore, "ZERO UISpecialFrames additions")
  for _, name in ipairs(C.env.UISpecialFrames or {}) do
    check(not tostring(name):find("FantasyForce", 1, true), "never adds FantasyForce frame to UISpecialFrames: " .. tostring(name))
  end
  for k in pairs(tt) do
    if type(k) == "string" and k:sub(1, 1) ~= "_" and k ~= "shoppingTooltips"
      and k ~= "SetTradeSkillItem" and k ~= "SetTradeSkillReagentItem" then
      error("unexpected custom field written onto GameTooltip: " .. k)
    end
  end
end

print("rp-pie-tooltip: placement, edge flip, clamping, sub-ring clearance, world-tooltip suppression, and zero taint ok")
