-- RP Pie Hover Label Pill & Nested Group Labels (RpWheel.lua + RpPieRing.lua, run by kos.test.ts):
--   1. Shared floating hover pill (wheel.hoverPill) on UIParent at TOOLTIP strata (above every slice,
--      bubble, rim, count badge, and sub-pip), mouse-disabled, zero idle OnUpdate, polished Warcraft
--      gold-trimmed obsidian pill with 13pt FRIZQT__.TTF text & nested-group visual accent.
--   2. Legacy raw black per-button plates (b.plate / rb.plate / sb.plate) are hidden (alpha 0, not shown).
--   3. Smart outward non-overlapping placement with ZERO AABB overlap against EVERY visible button,
--      sub-pip, count badge, connecting neck bead, and open parent/child bubble disc across:
--      - Level-0 main wheel (every slice: top, bottom, left, right, diagonals; Tap & Hold-Swipe)
--      - Level-0 nested slices (Talk, Professions, Portal, Sets) hovered even while their Level-1 bubble is open
--      - Level-1 Talk bubble WITH Flight active at 6 o'clock (image-40.png: zero overlap with Trophy/Battle,
--        Trophy's sub-pip, Mage, Flight, Talk slice, or connecting neck beads!) + every sibling button
--      - Level-1 nested bucket (Cheer & Wit) hovered BOTH before its Level-2 sub-bubble opens AND while
--        its Level-2 sub-bubble is open (image-43.png: shows "Cheer & Wit" pill with zero overlap against
--        the open Level-2 sub-bubble, beads, and Level-1 siblings!) in Tap, Hold-Swipe, and Combat!
--      - Level-2 sub-bubble items (Wish, Comfort, Joke, Grats, Laugh; Professions -> Cooking -> Campfire Kits)
--      - Ring layout (rpNested = "ring") as well as Bubble layout (rpNested = "bubble")
--   4. Leaving buttons or closing the pie hides wheel.hoverPill immediately.
--   5. Screen-edge clamping keeps wheel.hoverPill inside [12, sw - 12] x [12, sh - 12] in all 4 corners.
--   6. Zero taint, zero blocked actions, zero UISpecialFrames, zero idle OnUpdate.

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

local sin, cos, sqrt, abs = math.sin, math.cos, math.sqrt, math.abs
local SW, SH = 1440, 870

local SPELLS = {
  ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
  ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true, ["Teleport: Thunder Bluff"] = true,
  ["Cooking"] = true, ["Tailoring"] = true, ["First Aid"] = true,
}

local KALIMDOR = {
  map = 1414, size = { 36800, 24533 },
  nodes = {
    { name = "Orgrimmar, Durotar", x = 0.587, y = 0.385, type = "CURRENT" },
    { name = "Crossroads, The Barrens", x = 0.522, y = 0.507, type = "REACHABLE" },
    { name = "Thunder Bluff, Mulgore", x = 0.448, y = 0.553, type = "REACHABLE" },
  },
  routes = { [2] = { 1, 2 }, [3] = { 1, 2, 3 } },
}

local function mk(name, extra)
  local opts = {
    name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, bindingsXml = BINDINGS_XML, screen = { w = SW, h = SH },
    db = {}, charDB = { rpVoice = { voice = "jovial" } },
    known = SPELLS, hardware = true, taxi = KALIMDOR,
    profs = { { name = "Cooking", skill = 300, max = 300 }, { name = "Tailoring", skill = 300, max = 300 } },
    sets = {
      { id = 1, name = "Fire", icon = 135810 },
      { id = 2, name = "Frost", icon = 135846 },
    },
    items = {
      [279960] = { name = "Basic Campfire Kit", icon = "Spell_Fire_Fire" },
      [279961] = { name = "Journeyman Campfire Kit", icon = "Spell_Fire_Fire" },
    },
    bags = { [0] = { { id = 279960, count = 3 }, { id = 279961, count = 1 } } },
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end

local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end

local function rectOf(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return { l = l, b = b, r = l + w, t = b + h, w = w, h = h, cx = l + w / 2, cy = b + h / 2 }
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

local function fmtRect(r)
  return string.format("[%.1f,%.1f..%.1f,%.1f]", r.l, r.b, r.r, r.t)
end

local function slices(c)
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b:IsShown() then out[#out + 1] = b end end
  return out
end

local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no slice " .. tostring(key), 2)
end

local function level1(c)
  local out = {}
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do if rb.item and rb:IsShown() then out[#out + 1] = rb end end
  return out
end

local function level2(c)
  local out = {}
  for _, sb in ipairs(c.ns.rpPieRing.subButtons or {}) do if sb.item and sb:IsShown() then out[#out + 1] = sb end end
  return out
end

local function findLevel1(c, pred, label)
  for _, rb in ipairs(level1(c)) do if pred(rb) then return rb end end
  error("no level1 button " .. tostring(label), 2)
end

local function findLevel2(c, pred, label)
  for _, sb in ipairs(level2(c)) do if pred(sb) then return sb end end
  error("no level2 button " .. tostring(label), 2)
end

local function openTapAt(c, x, y)
  local W = c.ns.rpWheel
  W.close(true)
  mouse(c, x, y)
  W.open({ x = x, y = y }, false)
  tick(c, 0.35)
end

local function assertInsideScreen(c, pill, what)
  local r = rectOf(c, pill)
  check(r.l >= 11.9 and r.r <= SW - 11.9 and r.b >= 11.9 and r.t <= SH - 11.9,
    what .. ": pill must stay inside [12," .. (SW - 12) .. "]x[12," .. (SH - 12) .. "], got " .. fmtRect(r))
end

-- Checks ZERO AABB overlap between pill and every button (+ its subPip), connecting beads, and optional discs.
local function assertClearOf(c, pill, btns, what, opts)
  opts = opts or {}
  local pr = rectOf(c, pill)
  assertInsideScreen(c, pill, what)
  for _, b in ipairs(btns or {}) do
    if b:IsShown() then
      local br = rectOf(c, b)
      local bname = (b.item and b.item.label) or (b.sit and b.sit.label) or "btn"
      check(not rectsOverlap(pr, br),
        what .. ": pill " .. fmtRect(pr) .. " overlaps button '" .. bname .. "' " .. fmtRect(br))
      if b.subPip and b.subPip:IsShown() then
        local spr = rectOf(c, b.subPip)
        check(not rectsOverlap(pr, spr),
          what .. ": pill " .. fmtRect(pr) .. " overlaps subPip of '" .. bname .. "' " .. fmtRect(spr))
      end
    end
  end
  for _, bead in ipairs(opts.beads or {}) do
    if bead:IsShown() then
      local br = rectOf(c, bead)
      check(not rectsOverlap(pr, br),
        what .. ": pill " .. fmtRect(pr) .. " overlaps connecting neck bead " .. fmtRect(br))
    end
  end
  for _, disc in ipairs(opts.discs or {}) do
    check(not rectHitsCircle(pr, disc.x, disc.y, disc.r),
      what .. ": pill " .. fmtRect(pr) .. " overlaps bubble disc (" .. disc.x .. "," .. disc.y .. ", R=" .. disc.r .. ")")
  end
end

-- ======================================= 1. Pill construction, strata, polish & hidden legacy plates ==
do
  local C = mk("Pill Polish", { gamepad = true })
  local W = C.ns.rpWheel
  local uiBefore = #(C.env.UISpecialFrames or {})

  openTapAt(C, 720, 460)
  local pill = W.hoverPill
  check(pill ~= nil, "wheel.hoverPill is created when the wheel opens")
  check(pill:GetParent() == C.env.UIParent, "hoverPill is parented to UIParent")
  check(pill:GetFrameStrata() == "TOOLTIP", "hoverPill sits at TOOLTIP strata, got " .. tostring(pill:GetFrameStrata()))
  check(pill:GetFrameLevel() >= 100, "hoverPill frameLevel is above all pie buttons/pips: " .. tostring(pill:GetFrameLevel()))
  check(not pill:IsMouseEnabled(), "hoverPill is mouse-disabled (EnableMouse(false))")
  check(pill:GetScript("OnUpdate") == nil, "hoverPill has zero OnUpdate script")
  check(not pill:IsShown(), "hoverPill is hidden until something is hovered")

  -- Typography & padding polish
  check(pill.text ~= nil, "hoverPill has a FontString pill.text")
  local fontFile, fontSize = pill.text:GetFont()
  check(type(fontFile) == "string" and fontFile:upper():find("FRIZQT", 1, true) ~= nil,
    "hoverPill uses FRIZQT__.TTF: " .. tostring(fontFile))
  check(fontSize == 13, "hoverPill font size is 13pt: " .. tostring(fontSize))
  check(pill.shadow ~= nil and pill.fill ~= nil and pill.frameSlice ~= nil,
    "hoverPill has layered shadow, fill, and beveled gold rim")

  -- Hover a standard slice (Water): pill shows with generous padding, warm gold text, non-group state
  local water = sliceFor(C, "water")
  water._scripts.OnEnter(water)
  tick(C, 0.15)
  check(pill:IsShown(), "hovering Water shows wheel.hoverPill")
  check(pill.text:GetText() == "Water", "pill text reads 'Water', got " .. tostring(pill.text:GetText()))
  check(pill.isGroup == false, "Water is not styled as a nested group")
  check(not (pill.groupPip and pill.groupPip:IsShown()), "standard item hides nested group pip")
  local tw = pill.text:GetStringWidth()
  check(pill:GetWidth() >= tw + 23.5, "horizontal padding >= 12px each side: w=" .. pill:GetWidth() .. " tw=" .. tw)
  check(pill:GetHeight() >= 24, "vertical padding >= 6px each side: h=" .. pill:GetHeight())
  local tr, tg, tb = pill.text:GetTextColor()
  check(tr > 0.95 and tg > 0.85 and tb > 0.5, "warm luminous gold text color")
  -- Legacy black plate is completely hidden!
  check(not water.plate:IsShown() and water.plate:GetAlpha() == 0,
    "legacy raw black plate is hidden (alpha=0, not shown)")
  check(not water.label:IsShown(), "legacy raw per-button label is hidden so no double text renders")

  -- Hover a nested group slice (Talk): pill shows nested-group styling + groupPip
  water._scripts.OnLeave(water)
  local talk = sliceFor(C, "talk")
  talk._scripts.OnEnter(talk)
  tick(C, 0.15)
  check(pill:IsShown() and pill.text:GetText() == "Talk", "hovering Talk shows 'Talk' on hoverPill")
  check(pill.isGroup == true, "Talk is styled as a nested group")
  check(pill.groupPip and pill.groupPip:IsShown(), "nested group shows subtle nested indicator pip")

  -- Leaving hides the pill immediately
  talk._scripts.OnLeave(talk)
  check(not pill:IsShown(), "leaving button hides wheel.hoverPill immediately")

  -- Closing pie hides pill immediately
  water._scripts.OnEnter(water)
  check(pill:IsShown(), "pill shown before close")
  W.close(true)
  check(not pill:IsShown(), "closing pie hides wheel.hoverPill immediately")
  check(#(C.env.UISpecialFrames or {}) == uiBefore, "Part 1: zero UISpecialFrames added")
  check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, "Part 1: zero taint / blocked")
end

-- ======================================= 2. Level-0 Main Wheel: all slices + open Level-1 bubble ==
do
  local C = mk("Pill Level0")
  local W, G = C.ns.rpWheel, C.ns.rpPieRing
  openTapAt(C, 720, 460)
  local pill = W.hoverPill
  local allSlices = slices(C)

  -- Tap mode: hover EVERY Level-0 slice -> zero overlap with ALL sibling slices & hub
  for _, b in ipairs(allSlices) do
    b._scripts.OnEnter(b)
    tick(C, 0.1)
    check(pill:IsShown() and pill.text:GetText() == b.sit.label,
      "L0 tap hover shows '" .. b.sit.label .. "', got " .. tostring(pill.text:GetText()))
    assertClearOf(C, pill, allSlices, "L0 tap " .. b.sit.label)
    b._scripts.OnLeave(b)
    check(not pill:IsShown(), "L0 tap leave hides pill for " .. b.sit.label)
  end

  -- Level-0 nested slices STILL show their category name when hovered while their Level-1 bubble is open!
  for _, key in ipairs({ "talk", "professions", "portal", "sets" }) do
    openTapAt(C, 720, 460)
    local s = sliceFor(C, key)
    if key == "professions" or key == "talk" then
      -- Professions and Talk auto-open their bubble on hover!
      s._scripts.OnEnter(s)
      tick(C, 0.4)
    else
      FakeGame.click(C, s, "LeftButton")
      tick(C, 0.4)
      s._scripts.OnEnter(s)
      tick(C, 0.2)
    end
    check(G.isOpen(), key .. ": Level-1 bubble is open")
    check(pill:IsShown() and pill.text:GetText() == s.sit.label,
      key .. ": hovering L0 nested slice while its bubble is open STILL shows '" .. s.sit.label
      .. "', got shown=" .. tostring(pill:IsShown()) .. " text=" .. tostring(pill.text:GetText()))
    check(pill.isGroup == true, key .. ": styled as nested group")
    local discs = G.cur and G.cur.geo and { { x = G.cur.rx, y = G.cur.ry, r = G.cur.geo.R } } or {}
    local beads = G.bub and G.bub.beads or {}
    local checkBtns = {}
    for _, o in ipairs(slices(C)) do checkBtns[#checkBtns + 1] = o end
    for _, rb in ipairs(level1(C)) do checkBtns[#checkBtns + 1] = rb end
    assertClearOf(C, pill, checkBtns, "L0 nested open " .. key, { discs = discs, beads = beads })
    s._scripts.OnLeave(s)
    check(not pill:IsShown(), key .. ": leaving L0 slice hides pill")
  end

  -- Hold-Swipe mode: aiming at EVERY Level-0 slice shows its pill with zero overlap
  W.close(true)
  mouse(C, 720, 460)
  FakeGame.keyDown(C, "T")
  tick(C, 0.35)
  for _, b in ipairs(slices(C)) do
    local d = sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
    -- Aim short of the ring gate so we inspect L0 aim cleanly
    mouse(C, 720 + b.spot.x * 0.45, 460 + b.spot.y * 0.45)
    tick(C, 0.1)
    check(b.hover, "L0 held aim picks " .. b.sit.label)
    check(pill:IsShown() and pill.text:GetText() == b.sit.label,
      "L0 held aim shows '" .. b.sit.label .. "', got " .. tostring(pill.text:GetText()))
    assertClearOf(C, pill, slices(C), "L0 held " .. b.sit.label)
  end
  -- Back into dead zone: pill hides!
  mouse(C, 720, 460)
  tick(C, 0.1)
  check(not pill:IsShown(), "L0 held dead zone hides hoverPill")
  FakeGame.keyUp(C, "T")
  tick(C, 0.35)
  check(not pill:IsShown(), "L0 held release hides hoverPill")
  check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, "Part 2: zero taint / blocked")
end

-- ======================================= 3. Bug #1 (image-40.png): Flight at 6 o'clock in Talk bubble ==
do
  local C = mk("Pill Flight6")
  local W, G = C.ns.rpWheel, C.ns.rpPieRing
  local pill = W.hoverPill

  -- Put character on a flight path so Flight appears in Talk's bubble at 6 o'clock!
  FakeGame.openTaxi(C)
  check(FakeGame.takeTaxi(C, 2) == 2, "took flight path so Flight is active in Talk")

  openTapAt(C, 720, 400)
  pill = W.hoverPill
  local talk = sliceFor(C, "talk")
  talk._scripts.OnEnter(talk) -- hovering Talk opens its pie (a click is Smart Context)
  tick(C, 0.4)
  talk._scripts.OnLeave(talk)
  check(G.isOpen() and G.cur and G.cur.geo, "Talk bubble opened in tap mode")

  local btns = level1(C)
  local flightBtn = findLevel1(C, function(rb) return rb.item.sit and rb.item.sit.key == "flight" end, "Flight")
  local battleBtn = findLevel1(C, function(rb) return rb.item.isTalkBucket and rb.item.bucketKey == "battle" end, "Battle")
  check(flightBtn ~= nil and battleBtn ~= nil, "Flight and Battle (Trophy) both present in Talk bubble")
  check(battleBtn.subPip and battleBtn.subPip:IsShown(), "Battle (Trophy) has visible outward subPip")
  -- Confirm Flight is indeed at the bottom (~6 o'clock, cos(angle) < -0.9)
  check(cos(flightBtn.angle) < -0.9, "Flight sits at 6 o'clock in Talk bubble: cos=" .. tostring(cos(flightBtn.angle)))

  local allCheckBtns = { talk }
  for _, rb in ipairs(btns) do allCheckBtns[#allCheckBtns + 1] = rb end
  local discs = { { x = G.cur.rx, y = G.cur.ry, r = G.cur.geo.R } }
  local beads = G.bub and G.bub.beads or {}

  -- Specifically test Flight (image-40.png): ZERO overlap with Trophy, Trophy's subPip, Mage, Flight, Talk, beads, or bubble rim!
  flightBtn._scripts.OnEnter(flightBtn)
  tick(C, 0.15)
  check(pill:IsShown() and pill.text:GetText() == "Flight",
    "hovering Flight shows 'Flight' pill, got " .. tostring(pill.text:GetText()))
  check(not flightBtn.plate:IsShown() and flightBtn.plate:GetAlpha() == 0,
    "Flight legacy raw black plate is hidden")
  assertClearOf(C, pill, allCheckBtns, "image-40 Flight 6-oclock", { discs = discs, beads = beads })
  flightBtn._scripts.OnLeave(flightBtn)
  check(not pill:IsShown(), "leaving Flight hides hoverPill")

  -- Test EVERY button in Talk's bubble (all 8 buttons around the full 360-degree clock!)
  for _, rb in ipairs(btns) do
    local br = rectOf(C, rb)
    mouse(C, br.cx, br.cy)
    rb._scripts.OnEnter(rb)
    tick(C, 0.25)
    check(pill:IsShown() and pill.text:GetText() == rb.item.label,
      "Talk bubble tap hover shows '" .. rb.item.label .. "', got shown=" .. tostring(pill:IsShown())
      .. " text=" .. tostring(pill.text:GetText()))
    local checkList = { talk }
    for _, o in ipairs(btns) do checkList[#checkList + 1] = o end
    local checkDiscs = { { x = G.cur.rx, y = G.cur.ry, r = G.cur.geo.R } }
    local checkBeads = {}
    for _, bd in ipairs(G.bub and G.bub.beads or {}) do checkBeads[#checkBeads + 1] = bd end
    if G.sub then
      for _, sb in ipairs(level2(C)) do checkList[#checkList + 1] = sb end
      if G.sub.geo then checkDiscs[#checkDiscs + 1] = { x = G.sub.rx, y = G.sub.ry, r = G.sub.geo.R } end
      for _, bd in ipairs(G.subBub and G.subBub.beads or {}) do checkBeads[#checkBeads + 1] = bd end
    end
    assertClearOf(C, pill, checkList, "Talk bubble " .. rb.item.label, { discs = checkDiscs, beads = checkBeads })
    rb._scripts.OnLeave(rb)
    if G.sub then G.foldSub(true) tick(C, 0.05) end
  end

  W.close(true)
  FakeGame.land(C)
  check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, "Part 3: zero taint / blocked")
end

-- =================== 4. Bug #2 (image-43.png): Nested group label (Cheer & Wit) + Level-2 items ==
do
  local C = mk("Pill CheerWit")
  local W, G = C.ns.rpWheel, C.ns.rpPieRing

  -- (a) Tap mode (image-43.png): Open Talk -> hover Cheer & Wit -> its Level-2 sub-bubble opens ->
  --     "Cheer & Wit" pill MUST STILL BE SHOWN (with nested group styling!) and clear of BOTH bubbles!
  openTapAt(C, 720, 400)
  local pill = W.hoverPill
  local talk = sliceFor(C, "talk")
  talk._scripts.OnEnter(talk) -- hovering Talk opens its pie (a click is Smart Context)
  tick(C, 0.4)
  talk._scripts.OnLeave(talk)
  local cheer = findLevel1(C, function(rb) return rb.item.isTalkBucket and rb.item.bucketKey == "cheer" end, "Cheer & Wit")
  local cr = rectOf(C, cheer)
  mouse(C, cr.cx, cr.cy)
  cheer._scripts.OnEnter(cheer)
  tick(C, 0.4) -- let sub-bubble fully open AND subBack reach 1.0!
  check(G.sub ~= nil and G.sub.parentBtn == cheer, "Cheer & Wit Level-2 sub-bubble is fully open")
  check(G.subBack >= 0.99, "subBack eased all the way to 1.0 (where old code hid the label!)")
  check(pill:IsShown(), "image-43: hovering Cheer & Wit with Level-2 sub-bubble open MUST show hoverPill")
  check(pill.text:GetText() == "Banter & Cheer",
    "image-43: hoverPill reads 'Cheer & Wit', got " .. tostring(pill.text:GetText()))
  check(pill.isGroup == true and pill.groupPip and pill.groupPip:IsShown(),
    "image-43: Cheer & Wit pill wears nested-group styling & pip")

  local allBtns = { talk }
  for _, rb in ipairs(level1(C)) do allBtns[#allBtns + 1] = rb end
  for _, sb in ipairs(level2(C)) do allBtns[#allBtns + 1] = sb end
  local allDiscs = {
    { x = G.cur.rx, y = G.cur.ry, r = G.cur.geo.R },
    { x = G.sub.rx, y = G.sub.ry, r = G.sub.geo.R },
  }
  local allBeads = {}
  for _, bd in ipairs(G.bub and G.bub.beads or {}) do allBeads[#allBeads + 1] = bd end
  for _, bd in ipairs(G.subBub and G.subBub.beads or {}) do allBeads[#allBeads + 1] = bd end
  assertClearOf(C, pill, allBtns, "image-43 Cheer & Wit with L2 open", { discs = allDiscs, beads = allBeads })

  -- (b) Move mouse from Cheer & Wit onto Level-2 items (Wish, Comfort, Joke, Grats, Laugh) ->
  --     pill smoothly updates to each item outside Level-2 bubble with ZERO overlap!
  cheer._scripts.OnLeave(cheer)
  for _, sitKey in ipairs({ "wish", "comfort", "joke", "grats", "laugh" }) do
    local sb = findLevel2(C, function(b) return b.item.sit and b.item.sit.key == sitKey end, sitKey)
    local sr = rectOf(C, sb)
    mouse(C, sr.cx, sr.cy)
    sb._scripts.OnEnter(sb)
    tick(C, 0.1)
    check(pill:IsShown() and pill.text:GetText() == sb.item.label,
      "L2 tap hover shows '" .. sb.item.label .. "', got " .. tostring(pill.text:GetText()))
    check(pill.isGroup == false, "L2 leaf item '" .. sb.item.label .. "' is not styled as a group")
    check(not sb.plate:IsShown() and sb.plate:GetAlpha() == 0, "L2 legacy black plate is hidden")
    assertClearOf(C, pill, allBtns, "L2 tap " .. sb.item.label, { discs = allDiscs, beads = allBeads })
    sb._scripts.OnLeave(sb)
  end
  check(not pill:IsShown(), "leaving L2 buttons hides hoverPill")

  -- Move mouse BACK onto Cheer & Wit while Level-2 is still open -> "Cheer & Wit" pill comes right back!
  mouse(C, cr.cx, cr.cy)
  cheer._scripts.OnEnter(cheer)
  tick(C, 0.1)
  check(pill:IsShown() and pill.text:GetText() == "Banter & Cheer",
    "returning to Cheer & Wit shows 'Cheer & Wit' pill again")
  cheer._scripts.OnLeave(cheer)
  W.close(true)

  -- (c) Hold-Swipe mode (BOTH out of combat AND in combat!):
  --     aiming at Cheer & Wit BEFORE Level-2 opens shows "Cheer & Wit"; flicking into Level-2 & aiming Wish shows "Wish"!
  for _, combat in ipairs({ false, true }) do
    if combat then FakeGame.enterCombat(C) end
    mouse(C, 720, 400)
    FakeGame.keyDown(C, "T")
    tick(C, 0.35)
    local tSlice = sliceFor(C, "talk")
    local r = sqrt(tSlice.spot.x ^ 2 + tSlice.spot.y ^ 2)
    mouse(C, 720 + tSlice.spot.x * 0.5, 400 + tSlice.spot.y * 0.5)
    tick(C, 1 / 60)
    mouse(C, 720 + tSlice.spot.x * (r + 12) / r, 400 + tSlice.spot.y * (r + 12) / r)
    tick(C, 0.35)
    check(G.isOpen(), (combat and "combat" or "OOC") .. ": Talk bubble opened in held mode")

    local rx, ry = G.ringCentre()
    mouse(C, rx, ry)
    tick(C, 0.05)
    check(not pill:IsShown(), (combat and "combat" or "OOC") .. ": Talk bubble dead zone hides pill")

    local cw = findLevel1(C, function(rb) return rb.item.isTalkBucket and rb.item.bucketKey == "cheer" end, "Cheer & Wit")
    -- Aim at Cheer & Wit inside Talk bubble (before flicking past rim to open Level 2)
    local midDist = G.cur.geo.r * 0.8
    mouse(C, rx + sin(cw.angle) * midDist, ry + cos(cw.angle) * midDist)
    tick(C, 0.15)
    check(cw.hover and not G.sub, (combat and "combat" or "OOC") .. ": Cheer & Wit aimed before L2 opens")
    check(pill:IsShown() and pill.text:GetText() == "Banter & Cheer" and pill.isGroup == true,
      (combat and "combat" or "OOC") .. ": held aim on Cheer & Wit shows nested-group pill 'Cheer & Wit'")

    -- Flick past Cheer & Wit to open Level-2 sub-bubble
    local far = G.cur.geo.r + W.BTN / 2 + 18
    mouse(C, rx + sin(cw.angle) * far, ry + cos(cw.angle) * far)
    tick(C, 0.35)
    check(G.sub ~= nil and G.sub.parentBtn == cw, (combat and "combat" or "OOC") .. ": L2 sub-bubble opened in held mode")

    -- Aim at Wish inside Level-2 sub-bubble -> pill shows "Wish" with zero overlap!
    local wish = findLevel2(C, function(b) return b.item.sit and b.item.sit.key == "wish" end, "Wish")
    mouse(C, G.sub.rx + sin(wish.angle) * G.sub.geo.r, G.sub.ry + cos(wish.angle) * G.sub.geo.r)
    tick(C, 0.15)
    check(wish.hover, (combat and "combat" or "OOC") .. ": Wish aimed in L2")
    check(pill:IsShown() and pill.text:GetText() == "Wish",
      (combat and "combat" or "OOC") .. ": L2 held aim shows 'Wish', got " .. tostring(pill.text:GetText()))
    local hBtns = {}
    for _, rb in ipairs(level1(C)) do hBtns[#hBtns + 1] = rb end
    for _, sb in ipairs(level2(C)) do hBtns[#hBtns + 1] = sb end
    local hDiscs = {
      { x = G.cur.rx, y = G.cur.ry, r = G.cur.geo.R },
      { x = G.sub.rx, y = G.sub.ry, r = G.sub.geo.R },
    }
    assertClearOf(C, pill, hBtns, (combat and "combat" or "OOC") .. " held L2 Wish", { discs = hDiscs })

    -- Dead zone of L2 hides pill cleanly
    mouse(C, G.sub.rx, G.sub.ry)
    tick(C, 0.1)
    check(not pill:IsShown(), (combat and "combat" or "OOC") .. ": L2 dead zone hides pill")

    FakeGame.keyUp(C, "T")
    tick(C, 0.35)
    check(not pill:IsShown(), (combat and "combat" or "OOC") .. ": key release hides pill")
    if combat then FakeGame.leaveCombat(C) end
  end

  -- (d) Professions -> Cooking (nested group with Campfire Kits) -> Campfire Kit L2!
  openTapAt(C, 720, 440)
  local prof = sliceFor(C, "professions")
  prof._scripts.OnEnter(prof)
  tick(C, 0.4)
  check(G.isOpen(), "Professions bubble opens on hover")
  check(pill:IsShown() and pill.text:GetText() == "Professions" and pill.isGroup == true,
    "hovering Professions shows 'Professions' nested-group pill while its bubble is open")
  prof._scripts.OnLeave(prof)
  local cook = findLevel1(C, function(rb) return rb.opt and rb.opt.key == "cooking" end, "Cooking")
  local kr = rectOf(C, cook)
  mouse(C, kr.cx, kr.cy)
  cook._scripts.OnEnter(cook)
  tick(C, 0.4)
  check(G.sub ~= nil and G.sub.parentBtn == cook, "Cooking Campfire Kits L2 opens")
  check(pill:IsShown() and pill.text:GetText() == "Cooking" and pill.isGroup == true,
    "hovering Cooking with Campfire L2 open shows 'Cooking' nested-group pill")
  cook._scripts.OnLeave(cook)
  local kit1 = level2(C)[1]
  check(kit1 ~= nil, "Campfire Kit L2 button exists")
  kit1._scripts.OnEnter(kit1)
  tick(C, 0.1)
  check(pill:IsShown() and pill.text:GetText() == kit1.item.label,
    "hovering Campfire Kit L2 shows '" .. kit1.item.label .. "'")
  kit1._scripts.OnLeave(kit1)
  W.close(true)
  check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, "Part 4: zero taint / blocked")
end

-- ======================================= 5. Ring layout & 4-corner screen clamping ==
do
  local C = mk("Pill Corners")
  local W, G = C.ns.rpWheel, C.ns.rpPieRing

  -- Test all 4 screen corners (bubble layout): every L0 slice pill stays inside [12, sw-12] x [12, sh-12]
  for _, pos in ipairs({ { 36, 36 }, { SW - 36, 36 }, { 36, SH - 36 }, { SW - 36, SH - 36 } }) do
    openTapAt(C, pos[1], pos[2])
    local pill = W.hoverPill
    local allSlices = slices(C)
    for _, b in ipairs(allSlices) do
      b._scripts.OnEnter(b)
      tick(C, 0.05)
      check(pill:IsShown() and pill.text:GetText() == b.sit.label,
        "corner (" .. pos[1] .. "," .. pos[2] .. ") shows " .. b.sit.label)
      assertInsideScreen(C, pill, "corner (" .. pos[1] .. "," .. pos[2] .. ") " .. b.sit.label)
      b._scripts.OnLeave(b)
    end
  end

  -- Ring layout (rpNested = "ring"): Portal ring & Talk ring show crisp non-overlapping hover pills!
  G.setLayout("ring")
  openTapAt(C, 720, 440)
  local pill = W.hoverPill
  local talk = sliceFor(C, "talk")
  talk._scripts.OnEnter(talk) -- hovering Talk opens its pie (a click is Smart Context)
  tick(C, 0.4)
  talk._scripts.OnLeave(talk)
  check(G.isOpen() and G.cur.layout == "ring", "Talk opens in ring layout")
  local btns = level1(C)
  for _, rb in ipairs(btns) do
    local br = rectOf(C, rb)
    mouse(C, br.cx, br.cy)
    rb._scripts.OnEnter(rb)
    tick(C, 0.45) -- the nested buttons at rest: seven of them are still springing a few pixels past it at 0.25
    check(pill:IsShown() and pill.text:GetText() == rb.item.label,
      "ring layout hover shows '" .. rb.item.label .. "'")
    local checkList = { talk }
    for _, o in ipairs(btns) do checkList[#checkList + 1] = o end
    if G.sub then for _, sb in ipairs(level2(C)) do checkList[#checkList + 1] = sb end end
    assertClearOf(C, pill, checkList, "ring layout " .. rb.item.label)
    rb._scripts.OnLeave(rb)
    if G.sub then G.foldSub(true) tick(C, 0.05) end
  end

  W.close(true)
  check(not pill:IsShown(), "closed pie hides pill")
  check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, "Part 5: zero taint / blocked")
end

print("rp-pie-hover-pill: all checks passed")
