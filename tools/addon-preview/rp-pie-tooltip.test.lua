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

-- ================================================================ 4. Sub-ring & 2nd-level sub-bubble clearance ==
do
  local C = mk("Tip SubRing")
  local W = C.ns.rpWheel
  local G = C.ns.rpPieRing
  local tt = C.env.GameTooltip

  -- Open pie high on screen so a downward-extending sub-ring still fits below with tooltip underneath
  openTapAt(C, 720, 680)
  local baseMinY = W.tipBounds()
  -- Open Portal sub-bubble via tap click
  local portal = sliceFor(C, "portal")
  FakeGame.click(C, portal, "LeftButton")
  tick(C, 0.4)
  check(G.isOpen() and G.cur ~= nil, "Portal sub-bubble opens on tap click")

  -- Force a sub-bubble centered well below the pie (simulating a bottom slice opening downward)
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
  local tp, _, ay = anchorPoint(C, tt)
  check(tp.point == "TOP" and tp.y <= subMinY - 14 + 0.01,
    "sub-ring tooltip clears expanded minY: point=" .. tostring(tp.point) .. " y=" .. tostring(tp.y) .. " subMinY=" .. tostring(subMinY))
  check(tt:GetFrameStrata() == "TOOLTIP", "sub-ring tooltip at TOOLTIP strata")
  -- Every open sub-ring button clears the tooltip (zero overlap!)
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.spot then
      local btnBottom = 680 + rb.spot.y - (W.BTN / 2 + 26)
      check(ay <= btnBottom - 13.9, "sub-ring button clears tooltip: ay=" .. tostring(ay) .. " btnBottom=" .. tostring(btnBottom))
    end
  end
  rb1._scripts.OnLeave(rb1)

  -- When the downward sub-ring pushes close to bottom of screen (cy = 440), tooltip flips ABOVE the entire pie!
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
  local fMinY, fMaxY = W.tipBounds(rb1)
  local ftp = tt._points[1]
  check(440 + fMinY - 14 - W.TIP_H_ROOM < 12, "sub-ring below at mid-screen leaves no room below")
  check(ftp and ftp.point == "BOTTOM" and ftp.y >= fMaxY + 14 - 0.01,
    "flips cleanly ABOVE pie when sub-ring fills bottom: point=" .. tostring(ftp and ftp.point))
  rb1._scripts.OnLeave(rb1)

  -- 2nd-level sub-bubble (Professions -> Cooking -> Campfire Kits): hovering sub-button clears 2nd-level bubble too!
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
  local cl, cb, cw, ch = FakeGame.rect(C, cookBtn)
  cursor.x, cursor.y = cl + cw / 2, cb + ch / 2
  cookBtn._scripts.OnEnter(cookBtn)
  tick(C, 0.35)
  check(G.sub ~= nil, "Cooking 2nd-level campfire sub-bubble opens")
  local sb1 = G.subButtons[1]
  check(sb1 ~= nil and sb1.item ~= nil, "2nd-level campfire sub-button exists")
  sb1._scripts.OnEnter(sb1)
  check(tt:IsShown() and tt:GetOwner() == sb1, "2nd-level sub-button hover shows GameTooltip")
  local stp = tt._points[1]
  local sMinY, sMaxY = W.tipBounds(sb1)
  check(stp and ((stp.point == "TOP" and stp.y <= sMinY - 14 + 0.01) or (stp.point == "BOTTOM" and stp.y >= sMaxY + 14 - 0.01)),
    "2nd-level sub-button tooltip clears both pie and 2nd-level sub-bubble")
  sb1._scripts.OnLeave(sb1)

  -- Ring layout mode (rpNested = "ring") also clears sub-ring buttons cleanly
  G.setLayout("ring")
  openTapAt(C, 720, 620)
  portal = sliceFor(C, "portal")
  FakeGame.click(C, portal, "LeftButton")
  tick(C, 0.4)
  check(G.isOpen() and G.cur.layout == "ring", "ring layout opens")
  rb1 = G.buttons[1]
  rb1._scripts.OnEnter(rb1)
  local rMinY, rMaxY = W.tipBounds(rb1)
  local rtp = tt._points[1]
  check(tt:IsShown() and rtp and ((rtp.point == "TOP" and rtp.y <= rMinY - 14 + 0.01) or (rtp.point == "BOTTOM" and rtp.y >= rMaxY + 14 - 0.01)),
    "ring-layout sub-button tooltip clears ring bounds cleanly")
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
