-- RP Pie v2 (run by kos.test.ts): TDD tests for all 5 Director-approved RP pie & professions upgrades:
-- 1. Press/release or click on Professions opens WoW's Professions Book (K) out of combat; hover opens Professions bubble.
-- 2. Restored generous sub-pie pull-off distance (B_NECK >= 32, B_PAD >= 8) with crisp neck beads.
-- 3. 2-ring concentric Talk (4+12 compass layout), RpThumbUp/RpThumbDown icons, divider ring, ring dimming, center label.
-- 4. Comprehend Scroll / liveIcon action-bar macros use #showtooltip + INV_Misc_QuestionMark and EditMacro updates.
-- 5. Right-click RP Line Picker pie-menu Warcraft theme + bottom-right cursor offset with clean screen-edge clamping.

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

local sin, cos, sqrt, abs, pi = math.sin, math.cos, math.sqrt, math.abs, math.pi
local atan2 = math.atan2 or math.atan
local function dist(ax, ay, bx, by) return sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
local function angleOff(a, b) return abs((a - b + pi) % (2 * pi) - pi) end

local function mk(name, class, known, extra)
  local opts = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }, known = known, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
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
local function centre(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return l + w / 2, b + h / 2
end
local function slices(c)
  local res = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 then res[#res + 1] = b end end
  return res
end
local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no " .. key .. " slice", 2)
end
local function outButtons(c)
  local res = {}
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do if rb.item and rb.p > 0 then res[#res + 1] = rb end end
  return res
end
local function ringFor(c, key)
  for _, rb in ipairs(outButtons(c)) do
    local it = rb.item
    if (it.sit and it.sit.key == key) or (it.opt and it.opt.key == key) then return rb end
  end
  error("no " .. key .. " ring button", 2)
end
local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end

local CX, CY = 720, 430
local MAGE = {
  ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true, ["Slow Fall"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
  ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true, ["Teleport: Thunder Bluff"] = true,
  ["Ice Armor"] = true, ["Mage Armor"] = true,
  Enchanting = true, Disenchant = true, Tailoring = true, Cooking = true, ["First Aid"] = true, Fishing = true,
  ["Bait and Tackle"] = true, ["Comprehend Scroll"] = true, Study = true,
}

local function flickTo(c, key, x, y)
  x, y = x or CX, y or CY
  mouse(c, x, y)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, key)
  local r = sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  mouse(c, x + b.spot.x * 0.5, y + b.spot.y * 0.5)
  tick(c, 1 / 60)
  mouse(c, x + b.spot.x * (r + 12) / r, y + b.spot.y * (r + 12) / r)
  tick(c, 0.35)
  return b
end

-- ================================================================ PART 1 ==
-- Professions Book (K): openProfessionsBook(), held-T release on Professions, dead-zone cancel, tap-T hover & click, combat guard.
do
  local Z = mk("Zuljin Prof", "MAGE", MAGE, {
    items = { [279960] = { name = "Basic Campfire Kit", icon = "Interface\\Icons\\Spell_Fire_Fire" } },
    bags = { [0] = { { id = 279960, count = 2 } } },
  })
  local A, W, G = Z.ns.rpActions, Z.ns.rpWheel, Z.ns.rpPieRing
  check(type(A.openProfessionsBook) == "function", "A.openProfessionsBook exists")

  -- Direct call out of combat uses ToggleProfessionsBook
  check(A.openProfessionsBook() == true and Z.professionsBookToggles == 1, "openProfessionsBook calls ToggleProfessionsBook")

  -- Fallback chain: ToggleSpellBook -> ToggleCharacter -> false
  local savedProf, savedSpell, savedChar = Z.env.ToggleProfessionsBook, Z.env.ToggleSpellBook, Z.env.ToggleCharacter
  Z.env.ToggleProfessionsBook = nil
  check(A.openProfessionsBook() == true and Z.spellBookToggles[#Z.spellBookToggles] == "professions",
    "fallback to ToggleSpellBook(BOOKTYPE_PROFESSION)")
  Z.env.ToggleSpellBook = nil
  check(A.openProfessionsBook() == true and Z.characterToggles[#Z.characterToggles] == "SkillFrame",
    "fallback to ToggleCharacter('SkillFrame')")
  Z.env.ToggleCharacter = nil
  check(A.openProfessionsBook() == false, "returns false when no professions book global exists")
  Z.env.ToggleProfessionsBook, Z.env.ToggleSpellBook, Z.env.ToggleCharacter = savedProf, savedSpell, savedChar

  -- Combat guard: prints message, returns false, zero blocked actions
  FakeGame.enterCombat(Z)
  local c0 = #Z.chat
  local t0 = Z.professionsBookToggles
  check(A.openProfessionsBook() == false, "in combat openProfessionsBook returns false")
  check(Z.professionsBookToggles == t0, "in combat ToggleProfessionsBook is never called")
  check(printed(Z, "Professions Book opens out of combat.", c0 + 1), "in combat prints helpful message")
  check(#Z.blocked == 0, "zero blocked actions in combat")
  FakeGame.leaveCombat(Z)

  -- Held-T: releasing directly on/near Professions slice opens Professions Book & casts NO profession spell
  t0 = Z.professionsBookToggles
  local casts0 = #(Z.casts or {})
  local prof = flickTo(Z, "professions")
  check(G.isOpen() and G.cur.ring.sit.key == "professions", "held-T flick opens Professions bubble")
  local px, py = centre(Z, prof)
  mouse(Z, px, py)
  tick(Z, 0.08)
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.3)
  local O = Z.ns.profOverview
  check(O.isOpen() and Z.professionsBookToggles == t0, "held-T release on Professions slice opens custom All Professions")
  O.close()
  check(#(Z.casts or {}) == casts0, "held-T release on Professions slice does not accidentally cast a profession")
  check(not W.shown(), "held-T release on Professions closes wheel")

  -- Held-T: releasing inside Professions bubble dead-zone cancels cleanly WITHOUT opening Professions Book
  t0 = Z.professionsBookToggles
  flickTo(Z, "professions")
  local rx, ry = G.ringCentre()
  mouse(Z, rx + 2, ry - 2)
  tick(Z, 0.08)
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.3)
  check(not O.isOpen() and Z.professionsBookToggles == t0, "bubble dead-zone cancel does NOT open Professions")
  check(not W.shown(), "dead-zone cancel closes wheel")

  -- Held-T in combat: releasing on Professions slice prints combat guard and triggers zero blocked actions
  FakeGame.enterCombat(Z)
  t0, c0 = Z.professionsBookToggles, #Z.chat
  prof = flickTo(Z, "professions")
  px, py = centre(Z, prof)
  mouse(Z, px, py)
  tick(Z, 0.08)
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.3)
  check(not O.isOpen() and Z.professionsBookToggles == t0 and printed(Z, "All Professions opens out of combat.", c0 + 1),
    "in-combat held-T release on Professions prints guard message and skips toggle")
  check(#Z.blocked == 0, "zero blocked actions on combat release")
  FakeGame.leaveCombat(Z)

  -- Tap-T: hovering Professions opens bubble automatically and shows tooltip hint;
  -- moving cursor into Professions bubble & Cooking sub-bubble keeps it open;
  -- left-clicking Professions slice itself closes wheel and opens Professions Book.
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  prof = sliceFor(Z, "professions")
  prof._scripts.OnEnter(prof)
  tick(Z, 0.45)
  check(G.isOpen() and G.cur.mode == "tap" and G.cur.slice == prof, "tap-T hovering Professions opens its bubble automatically")
  local tip = table.concat(Z.tooltip._lines, " ")
  check(tip:find("Click or release here: open All Professions.", 1, true),
    "Professions slice tooltip hints opening Professions Book: " .. tip)
  -- Move into Professions bubble & hover Cooking -> stays open with Cooking sub-bubble
  local cook = ringFor(Z, "cooking")
  local cxC, cyC = centre(Z, cook)
  prof._scripts.OnLeave(prof)
  mouse(Z, cxC, cyC)
  cook._scripts.OnEnter(cook)
  tick(Z, 0.4)
  check(G.isOpen() and G.sub ~= nil, "Professions bubble stays open when moving into bubble and Cooking sub-bubble")
  -- Left-clicking Professions slice itself closes wheel and opens Professions Book
  t0 = Z.professionsBookToggles
  FakeGame.click(Z, prof, "LeftButton")
  tick(Z, 0.3)
  check(O.isOpen() and Z.professionsBookToggles == t0 and not W.shown(),
    "tap-T left-click on Professions closes wheel and opens custom All Professions")
  O.close()

  -- Switch to Blizzard Professions UI: pie Professions button now opens Blizzard's Professions Book
  Z.ns.ff.setUseBlizzardProfFrames(true)
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  prof = sliceFor(Z, "professions")
  prof._scripts.OnEnter(prof)
  tick(Z, 0.45)
  tip = table.concat(Z.tooltip._lines, " ")
  check(tip:find("Click or release here: open Professions Book.", 1, true),
    "Professions tooltip switches to Professions Book when Blizzard UI is selected: " .. tip)
  t0 = Z.professionsBookToggles
  FakeGame.click(Z, prof, "LeftButton")
  tick(Z, 0.3)
  check(Z.professionsBookToggles == t0 + 1 and not O.isOpen() and not W.shown(),
    "with Blizzard UI selected, tap-T left-click opens Blizzard's Professions Book")
  t0 = Z.professionsBookToggles
  prof = flickTo(Z, "professions")
  px, py = centre(Z, prof)
  mouse(Z, px, py)
  tick(Z, 0.08)
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.3)
  check(Z.professionsBookToggles == t0 + 1 and not O.isOpen(),
    "with Blizzard UI selected, held-T release opens Blizzard's Professions Book")
  Z.ns.ff.setUseBlizzardProfFrames(false)

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Part 1: zero blocked/taint")
end

-- ================================================================ PART 2 ==
-- Generous sub-pie pull-off distance (B_NECK >= 32, B_PAD >= 8) with 2+ crisp beads along neck.
do
  local Z = mk("Zuljin Pull", "MAGE", MAGE)
  local G = Z.ns.rpPieRing
  check(G.B_NECK >= 32 and G.B_NECK <= 36, "B_NECK restored to 32..36: got " .. tostring(G.B_NECK))
  check(G.B_PAD >= 8 and G.B_PAD <= 10, "B_PAD restored to 8..10: got " .. tostring(G.B_PAD))
  check(#G.BEADS >= 2, "at least 2 beads along the pull-off neck")
  local portal = flickTo(Z, "portal")
  tick(Z, 0.3)
  local px, py = centre(Z, portal)
  local rx, ry = G.ringCentre()
  local d = dist(px, py, rx, ry)
  local gap = d - G.cur.geo.R - Z.ns.rpWheel.BTN * Z.ns.rpWheel.HOVER / 2
  check(gap >= 32 - 0.5, "Portals bubble pulled off generously (>= 32px neck): got " .. tostring(gap))
  local b1x, b1y = centre(Z, G.bub.beads[1])
  local b2x, b2y = centre(Z, G.bub.beads[2])
  check(dist(b1x, b1y, b2x, b2y) >= (G.BEADS[1][1] + G.BEADS[2][1]) / 2,
    "neck beads have crisp non-overlapping separation")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.3)
end

-- ================================================================ PART 3 ==
-- 2-Ring Concentric Talk (4+12 compass) + RpThumbUp/RpThumbDown icons + divider ring + ring dimming + center label.
do
  local Z = mk("Zuljin Talk2", "MAGE", MAGE)
  local R, W, G, rp = Z.ns.RpLines, Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rp

  -- Icons: R.iconOf supports full Interface\AddOns\...\Media\Rp* medallions without prepending Interface\Icons\
  local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
  check(R.iconOf({ key = "yes" }) == MEDIA .. "RpThumbUp",
    "yes iconOf resolves RpThumbUp: " .. tostring(R.iconOf({ key = "yes" })))
  check(R.iconOf({ key = "no" }) == MEDIA .. "RpThumbDown",
    "no iconOf resolves RpThumbDown: " .. tostring(R.iconOf({ key = "no" })))
  check(R.iconOf({ key = "yes", icon = "Spell_ChargePositive" }) == MEDIA .. "RpThumbUp",
    "ICONS_WAS upgrades old Spell_ChargePositive to RpThumbUp")
  check(R.iconOf({ key = "no", icon = "Spell_ChargeNegative" }) == MEDIA .. "RpThumbDown",
    "ICONS_WAS upgrades old Spell_ChargeNegative to RpThumbDown")
  check(R.iconOf({ key = "custom", icon = MEDIA .. "RpThumbUp" }) == MEDIA .. "RpThumbUp",
    "custom full path icon is preserved verbatim")

  -- Notes 1-5 bespoke Talk medallions: exist on disk as valid 128x128 32-bit uncompressed RGBA TGAs, bind via R.iconOf,
  -- and migrate cleanly from old stock icons via R.ICONS_WAS while preserving player-picked custom icons.
  local CUSTOM_TALK = {
    { key = "laugh",   name = "RpLaugh",   was = { "INV_Drink_04" } },
    { key = "hello",   name = "RpHello",   was = { "Spell_Holy_LayOnHands" } },
    { key = "sorry",   name = "RpSorry",   was = { "INV_Misc_Flower_02" } },
    { key = "bye",     name = "RpBye",     was = { "INV_Misc_Rune_01", "INV_Misc_Map_01" } },
    { key = "victory", name = "RpVictory", was = { "INV_Crown_02" } },
  }
  for _, spec in ipairs(CUSTOM_TALK) do
    local bytes = HOST_readMedia(spec.name .. ".tga")
    check(type(bytes) == "string", spec.name .. ".tga exists in addon/FantasyForce/Media/")
    local wantSize = 18 + 128 * 128 * 4
    check(#bytes == wantSize, spec.name .. ".tga exact 128x128 32-bit RGBA size: got " .. tostring(#bytes))
    local idLen, cmapType, imgType = bytes:byte(1, 3)
    local wLo, wHi, hLo, hHi, bpp, desc = bytes:byte(13, 18)
    local w, h = wLo + wHi * 256, hLo + hHi * 256
    check(idLen == 0 and cmapType == 0 and imgType == 2,
      spec.name .. ".tga uncompressed true-color header (type 2): got " .. tostring(imgType))
    check(w == 128 and h == 128 and bpp == 32 and desc == 8,
      spec.name .. ".tga 128x128 32-bit bottom-left RGBA header: got " .. w .. "x" .. h .. " bpp=" .. bpp .. " desc=" .. desc)

    local wantTex = MEDIA .. spec.name
    check(R.iconOf({ key = spec.key }) == wantTex,
      spec.key .. " iconOf resolves " .. spec.name .. ": " .. tostring(R.iconOf({ key = spec.key })))
    for _, oldIcon in ipairs(spec.was) do
      check(R.iconOf({ key = spec.key, icon = oldIcon }) == wantTex,
        "ICONS_WAS upgrades " .. spec.key .. " from " .. oldIcon .. " to " .. spec.name)
      check(R.iconOf({ key = spec.key, icon = R.ICON_DIR .. oldIcon }) == wantTex,
        "ICONS_WAS upgrades " .. spec.key .. " from full path " .. oldIcon .. " to " .. spec.name)
    end
    check(R.iconOf({ key = spec.key, icon = "INV_Misc_Drum_01" }) == R.ICON_DIR .. "INV_Misc_Drum_01",
      "player-picked custom icon on " .. spec.key .. " is preserved")
  end

  -- Inject the 5 extra Talk situations (yes, no, laugh, yw, sorry) + a custom Talk situation to test the full 4+12+custom layout!
  local db, who = Z.db(), rp.who()
  local own = R.own(db, who)
  local function addTalk(key, label, icon, text)
    local sit = { key = key, label = label, icon = icon, lines = { { kind = "say", text = text } } }
    for i, existing in ipairs(own) do if existing.key == key then own[i] = sit return end end
    own[#own + 1] = sit
  end
  addTalk("yes", "Yes", nil, "Aye, count me in!")
  addTalk("no", "No", nil, "Not a chance, mon.")
  addTalk("laugh", "Laugh", "INV_Drink_04", "Ha ha! Good one!")
  addTalk("yw", "You're welcome", "INV_Misc_Gift_01", "Anytime, mon.")
  addTalk("sorry", "Sorry", "INV_Misc_Flower_02", "My bad, mon.")
  addTalk("toast", "Toast", "INV_Drink_04", "Raise your mugs!")
  rp.changed()
  tick(Z, 0.1)

  Z.ns.rpPieTalk.setBuckets(false) -- 2-ring flat Talk test
  flickTo(Z, "talk", CX, 340)
  tick(Z, 0.35)
  check(G.isOpen() and G.cur.geo and G.cur.geo.twoRing == true, "Talk uses 2-ring concentric bubble layout")
  local geo = G.cur.geo
  check(geo.innerN == 4, "inner ring has 4 cardinal items: got " .. tostring(geo.innerN))
  check(geo.innerR >= 52 and geo.outerR >= 104 and geo.midR == (geo.innerR + geo.outerR) * 0.5,
    "innerR/outerR/midR geometry sane: " .. tostring(geo.innerR) .. "/" .. tostring(geo.outerR) .. "/" .. tostring(geo.midR))

  -- Verify exact inner 4 compass angles: North (yes), East (laugh), South (no), West (hello)
  local innerWant = {
    { key = "yes",   angle = 0,          icon = MEDIA .. "RpThumbUp" },
    { key = "laugh", angle = pi / 2,     icon = MEDIA .. "RpLaugh" },
    { key = "no",    angle = pi,         icon = MEDIA .. "RpThumbDown" },
    { key = "hello", angle = 3 * pi / 2, icon = MEDIA .. "RpHello" },
  }
  local btns = outButtons(Z)
  for idx, w in ipairs(innerWant) do
    local rb = btns[idx]
    check(rb.item.sit.key == w.key, "inner #" .. idx .. " is " .. w.key .. ", got " .. tostring(rb.item.sit.key))
    check(angleOff(rb.angle, w.angle) < 1e-6, w.key .. " at exact compass angle " .. w.angle .. ", got " .. tostring(rb.angle))
    if w.icon then check(rb.item.icon == w.icon, w.key .. " wears custom TGA icon: " .. tostring(rb.item.icon)) end
  end

  -- Verify outer custom TGAs (sorry, victory, bye) bind cleanly inside the 2-ring Talk pie
  check(ringFor(Z, "sorry").item.icon == MEDIA .. "RpSorry", "sorry wears RpSorry inside Talk bubble")
  check(ringFor(Z, "victory").item.icon == MEDIA .. "RpVictory", "victory wears RpVictory inside Talk bubble")
  check(ringFor(Z, "bye").item.icon == MEDIA .. "RpBye", "bye wears RpBye inside Talk bubble")

  -- Verify outer ring exact quadrant order (12 standard + mage + custom toast appended after recruit)
  local outerKeys = {}
  for idx = 5, #btns do outerKeys[#outerKeys + 1] = btns[idx].item.sit.key end
  local wantPrefix = "thanks,yw,sorry,grats,wish,victory,group,taunt,fight,death,bye,welcome,recruit"
  check(table.concat(outerKeys, ","):sub(1, #wantPrefix) == wantPrefix,
    "outer ring follows exact 12-clock quadrant order: " .. table.concat(outerKeys, ","))
  check(table.concat(outerKeys, ","):find("toast", 1, true), "custom Talk situation preserved after recruit")

  -- Verify ZERO overlap between all inner & outer buttons, and divider ring shown at midR * 2
  check(G.bub.midRing and G.bub.midRing:IsShown(), "burnished-gold divider ring is shown on 2-ring Talk")
  local rx, ry = G.ringCentre()
  for i = 1, #btns do
    local xi, yi = centre(Z, btns[i])
    check(dist(xi, yi, rx, ry) >= geo.dead + W.BTN / 2, btns[i].item.label .. " clears dead-zone hub")
    for j = i + 1, #btns do
      local xj, yj = centre(Z, btns[j])
      check(dist(xi, yi, xj, yj) >= W.BTN + 2,
        "zero overlap between " .. btns[i].item.label .. " and " .. btns[j].item.label .. " (" .. dist(xi, yi, xj, yj) .. ")")
    end
  end

  -- Neutral center: dead zone picks nothing, all icons full brightness, center label hidden
  mouse(Z, rx + 2, ry - 2)
  tick(Z, 0.2)
  check(not (G.bub.centerHud and G.bub.centerHud:IsShown() and G.bub.centerHud:GetAlpha() > 0.05),
    "center label hidden when neutral")
  check(ringFor(Z, "yes"):GetAlpha() > 0.95 and ringFor(Z, "thanks"):GetAlpha() > 0.95,
    "both rings full brightness when neutral")

  -- Aim inner ring (North, dist = innerR < midR): picks Yes, dims outer ring (~0.55), shows center label "Yes", suppresses side label
  mouse(Z, rx, ry + geo.innerR)
  tick(Z, 0.2)
  local yesBtn, thanksBtn = ringFor(Z, "yes"), ringFor(Z, "thanks")
  check(yesBtn.hover and not thanksBtn.hover, "radial dist <= midR picks inner North (Yes), not outer North (Thanks)")
  check(yesBtn.label:GetAlpha() == 0, "side-by-side label suppressed on dense 2-ring Talk")
  check(G.bub.centerLabel and G.bub.centerLabel:GetText() == "Yes" and G.bub.centerHud:GetAlpha() > 0.9,
    "live center label reads 'Yes': " .. tostring(G.bub.centerLabel and G.bub.centerLabel:GetText()))
  check(yesBtn:GetAlpha() > 0.95 and thanksBtn:GetAlpha() >= 0.48 and thanksBtn:GetAlpha() <= 0.62,
    "outer ring softly dimmed (~0.55) when aiming inner: " .. tostring(thanksBtn:GetAlpha()))

  -- Aim outer ring (North, dist = outerR > midR): picks Thanks, dims inner ring (~0.48), shows center label "Thanks"
  mouse(Z, rx, ry + geo.outerR)
  tick(Z, 0.2)
  check(thanksBtn.hover and not yesBtn.hover, "radial dist > midR picks outer North (Thanks), not inner North (Yes)")
  check(G.bub.centerLabel:GetText() == "Thanks", "live center label updates to 'Thanks'")
  check(thanksBtn:GetAlpha() > 0.95 and yesBtn:GetAlpha() >= 0.42 and yesBtn:GetAlpha() <= 0.55,
    "inner ring softly dimmed (~0.48) when aiming outer: " .. tostring(yesBtn:GetAlpha()))

  -- Release on outer North (Thanks) -> sends Thanks line!
  local s0 = #(Z.said or {})
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.3)
  check(#(Z.said or {}) > s0, "releasing on outer North sends Thanks line")

  -- Combat radial pick test: inner North (Yes) vs outer North (Thanks) via restricted snippet G.CLICK!
  FakeGame.enterCombat(Z)
  flickTo(Z, "talk", CX, 250)
  tick(Z, 0.25)
  check(G.isOpen() and G.cur.geo.twoRing, "2-ring Talk opens mid-screen in combat on 1440x870")
  rx, ry = G.ringCentre()
  mouse(Z, rx, ry + geo.innerR)
  tick(Z, 0.08)
  -- (the game takes no chat from addons in combat: which line was asked for, and the one note)
  local asked, send = {}, Z.ns.rp.send
  Z.ns.rp.send = function(key, ...) asked[#asked + 1] = key return send(key, ...) end
  s0 = #(Z.said or {})
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.3)
  check(asked[1] == "yes" and #asked == 1 and FakeGame.combatNoted(Z, s0),
    "in combat: inner radial pick asks for Yes, and gets the note: " .. table.concat(asked, ","))

  flickTo(Z, "talk", CX, 250)
  tick(Z, 0.25)
  rx, ry = G.ringCentre()
  mouse(Z, rx, ry + geo.outerR)
  tick(Z, 0.08)
  s0 = #(Z.said or {})
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.3)
  Z.ns.rp.send = send
  check(asked[2] == "thanks" and #asked == 2 and FakeGame.combatNoted(Z, s0),
    "in combat: outer radial pick asks for Thanks, not Yes: " .. table.concat(asked, ","))
  FakeGame.leaveCombat(Z)
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Part 3: zero blocked/taint")
end

-- ================================================================ PART 4 ==
-- Comprehend Scroll & liveIcon action-bar macro icon fix (#showtooltip + INV_Misc_QuestionMark + EditMacro update).
do
  local Z = mk("Zuljin Scroll", "MAGE", MAGE)
  local R, A, rp = Z.ns.RpLines, Z.ns.rpActions, Z.ns.rp
  local cs = R.find(rp.list(), "comprehendscroll")
  local st = R.find(rp.list(), "study")
  local bt = R.find(rp.list(), "baitandtackle")

  check(A.macroBody(cs) == "#showtooltip Comprehend Scroll\n/cast Comprehend Scroll\n/rp comprehendscroll",
    "comprehendscroll macroBody prepends #showtooltip: " .. tostring(A.macroBody(cs)))
  check(A.macroIcon(cs) == "INV_Misc_QuestionMark",
    "comprehendscroll macroIcon returns INV_Misc_QuestionMark: " .. tostring(A.macroIcon(cs)))
  check(A.macroBody(st) == "#showtooltip Study\n/cast Study",
    "study macroBody prepends #showtooltip: " .. tostring(A.macroBody(st)))
  check(A.macroIcon(st) == "INV_Misc_QuestionMark", "study macroIcon returns INV_Misc_QuestionMark")
  check(A.macroBody(bt) == "#showtooltip Bait and Tackle\n/cast Bait and Tackle",
    "baitandtackle macroBody prepends #showtooltip: " .. tostring(A.macroBody(bt)))
  check(A.macroIcon(bt) == "INV_Misc_QuestionMark", "baitandtackle macroIcon returns INV_Misc_QuestionMark")

  -- Pre-existing stale macro with old INV_Scroll_03 icon gets updated via EditMacro when re-grabbed with rp.toBar
  local oldName = ("RP comprehendscroll"):sub(1, 16)
  local staleIdx = Z.env.CreateMacro(oldName, "INV_Scroll_03", "/cast Comprehend Scroll\n/rp comprehendscroll", true)
  rp.charDB().rpMacros = { comprehendscroll = oldName }
  check(rp.toBar("comprehendscroll") == nil, "rp.toBar succeeds on existing macro")
  local updated = Z.macros[staleIdx]
  check(updated.icon == "INV_Misc_QuestionMark", "EditMacro updates stale icon to INV_Misc_QuestionMark: " .. tostring(updated.icon))
  check(updated.body == "#showtooltip Comprehend Scroll\n/cast Comprehend Scroll\n/rp comprehendscroll",
    "EditMacro updates stale body with #showtooltip: " .. tostring(updated.body))
  check(Z.cursorMacro == staleIdx, "updated macro picked up on cursor")

  -- Running the updated macro still casts Comprehend Scroll and speaks an RP line
  local c0, s0 = #(Z.casts or {}), #(Z.said or {})
  FakeGame.runMacro(Z, staleIdx)
  check(#(Z.casts or {}) == c0 + 1 and Z.casts[#Z.casts].spell == "Comprehend Scroll" and #(Z.said or {}) > s0,
    "running #showtooltip Comprehend Scroll macro casts and speaks")
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Part 4: zero blocked/taint")
end

-- ================================================================ PART 5 ==
-- Right-Click RP Line Picker visuals & bottom-right cursor offset + screen-edge clamping.
do
  local Z = mk("Zuljin Picker", "MAGE", MAGE)
  local W, rp = Z.ns.rpWheel, Z.ns.rp
  mouse(Z, 600, 520)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)

  -- Right-click Water at cursor (650, 540): picker TOPLEFT anchored at (654, 536) (bottom-right of cursor)
  local water = sliceFor(Z, "water")
  mouse(Z, 650, 540)
  FakeGame.click(Z, water, "RightButton")
  local m = Z.env.FantasyForceRpMenu
  check(m and m:IsShown(), "right-click opens RP Line Picker")
  local l, b, w, h = FakeGame.rect(Z, m)
  local top = b + h
  check(abs(l - 654) <= 1 and abs(top - 536) <= 1,
    "picker TOPLEFT anchored bottom-right of cursor (654, 536), got (" .. tostring(l) .. ", " .. tostring(top) .. ")")

  -- Thematic header medallion + title + gold divider + footer actions preserved
  check(m.medallion and m.medallion:IsShown() and m.medallionRing and m.medallionRing._texture == W.RING_TEX,
    "picker header displays circular pie medallion inside RpRing collar")
  check(m.title and m.title:GetText() == "Water: pick a line",
    "picker header title matches '<Label>: pick a line': " .. tostring(m.title and m.title:GetText()))
  check(m.headerRule and m.headerRule:IsShown(), "picker has ornamental gold header divider")
  check(m.footerRule and m.footerRule:IsShown(), "picker has gold footer separator above action rows")

  local rows = {}
  for _, r in ipairs(m.buttons) do if r._shown then rows[#rows + 1] = r end end
  check(rows[#rows - 1].text._text == "Put on action bar", "second-to-last row stays 'Put on action bar'")
  check(rows[#rows].text._text == "Wheel spells...", "last row stays 'Wheel spells...'")
  check(rows[1].accentBar ~= nil, "picker rows have gold left hover accent bar")

  -- Sleek [anim] tag format in rp.lineLabel
  local animLabel = rp.lineLabel({ kind = "say", text = "Cheers!", anim = "BOW" })
  check(animLabel:find("[bow]", 1, true) and not animLabel:find("(bow)", 1, true),
    "lineLabel formats emote tag as sleek [bow]: " .. animLabel)

  -- Bottom-right screen edge clamping: never clips off right or bottom edge
  m:Hide()
  local sw, sh = Z.env.UIParent:GetWidth(), Z.env.UIParent:GetHeight()
  mouse(Z, sw - 20, 40)
  FakeGame.click(Z, water, "RightButton")
  l, b, w, h = FakeGame.rect(Z, m)
  check(l >= 0 and l + w <= sw and b >= 0 and b + h <= sh,
    "picker clamps cleanly inside screen near bottom-right corner: " .. l .. "," .. b .. "," .. w .. "," .. h)

  m:Hide()
  W.close(true)
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Part 5: zero blocked/taint")
end
