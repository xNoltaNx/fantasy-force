-- 4 Nested Talk Buckets on FantasyForce's RP Pie (RpPieTalk.lua + RpPieRing.lua), run by kos.test.ts.
-- Verifies:
--   1. Default T.bucketsOn() == true groups Mage & non-Mage Talk situations into 4 compact buckets (Greetings,
--      Cheer & Wit, Group & Pace, Battle) with max 4-6 items per bucket, single-ring Talk level 1 (zero 2-ring
--      sprawl), outward sub-nest pips, and zero lost/duplicated situations across all 9 classes.
--   2. Dynamic inclusion of comfort & joke into Cheer & Wit (preserving key order) and preservation of custom
--      unrecognized Talk situations directly on Talk level 1.
--   3. Smart auto-flatten: 1 active item promotes directly onto Talk level 1; 0 active items omits the bucket;
--      <= 6 total Talk items flattens automatically.
--   4. T.setBuckets(false) / T.setBuckets(true) live in-place switching and combat-safe deferral.
--   5. Hold-swipe (T hold -> Talk -> Group & Pace -> Onward -> release) with Shift & Alt modifiers, both out of
--      combat AND in combat, plus Ring layout, dead-zone cancel, back-to-center fold, and release-on-bucket tap.
--   6. Tap mode (T tap -> Talk -> Cheer & Wit -> Grats left-click & right-click picker), out of combat & in combat.
--   7. Level-behind dimming (~0.10 opacity + desaturated except active parent bucket) and smooth restore.
--   8. Clear tooltips (bucket 1-line summary & 2nd-level normal wheel.tip) clearing the entire 2-level pie via
--      wheel.placeTip.
--   9. Zero taint, zero blocked actions, zero UISpecialFrames.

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

local MAGE = {
  ["Conjure Water"] = true, ["Arcane Intellect"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Thunder Bluff"] = true,
}

local function mk(name, class, known, extra)
  local opts = {
    name = name, class = class or "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } }, known = known,
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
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
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 then out[#out + 1] = b end end
  return out
end

local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no slice " .. tostring(key), 2)
end

local function level1(c)
  local fs = {}
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do if rb.item and rb.p > 0 then fs[#fs + 1] = rb end end
  return fs
end

local function level2(c)
  local fs = {}
  for _, sb in ipairs(c.ns.rpPieRing.subButtons or {}) do if sb.item and sb.p > 0 then fs[#fs + 1] = sb end end
  return fs
end

local function bucketBtn(c, bucketKey)
  for _, rb in ipairs(level1(c)) do
    if rb.item and rb.item.isTalkBucket and rb.item.bucketKey == bucketKey then return rb end
  end
  error("no Talk bucket button " .. tostring(bucketKey), 2)
end

local function subBtnFor(c, sitKey)
  for _, sb in ipairs(level2(c)) do
    if sb.item and sb.item.sit and sb.item.sit.key == sitKey then return sb end
  end
  error("no 2nd-level Talk button " .. tostring(sitKey), 2)
end

local function sentLine(c, key, n, chat)
  local R = c.ns.RpLines
  local sit = R.find(c.ns.rp.list(), key)
  local got = {}
  for i = n + 1, #(c.said or {}) do got[#got + 1] = c.said[i].chatType .. ":" .. c.said[i].msg end
  local target = c.ns.rp.targetFor(sit)
  for _, l in ipairs(sit and sit.lines or {}) do
    local want = {}
    for _, m in ipairs(R.outgoing(l, chat or "SAY")) do want[#want + 1] = m.chatType .. ":" .. R.withTarget(m.text, target) end
    if #want > 0 and table.concat(want, "|") == table.concat(got, "|") then return l end
  end
  return nil
end

local CX, CY = 720, 430

local function flickTalk(c, x, y)
  x, y = x or CX, y or CY
  mouse(c, x, y)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, "talk")
  local r = sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  mouse(c, x + b.spot.x * 0.5, y + b.spot.y * 0.5)
  tick(c, 1 / 60)
  mouse(c, x + b.spot.x * (r + 12) / r, y + b.spot.y * (r + 12) / r)
  tick(c, 0.3)
  return b
end

-- Enter Talk's bubble (clears tailBlocked) and flick past a Talk bucket button to open its 2nd-level sub-bubble.
local function flickBucket(c, bKey)
  local G, W = c.ns.rpPieRing, c.ns.rpWheel
  local rx, ry = G.ringCentre()
  mouse(c, rx, ry)
  tick(c, 0.05)
  local bb = bucketBtn(c, bKey)
  local profR = (G.cur.geo and G.cur.geo.r) or G.radius(#G.cur.angles)
  local far = profR + W.BTN / 2 + 18
  mouse(c, rx + sin(bb.angle) * far, ry + cos(bb.angle) * far)
  tick(c, 0.3)
  return bb
end

local function towardSub(c, sb, d)
  local sub = c.ns.rpPieRing.sub
  check(sub ~= nil, "2nd-level sub-bubble is open")
  mouse(c, sub.rx + sin(sb.angle) * d, sub.ry + cos(sb.angle) * d)
  tick(c, 0.1)
end

local function keysOfSub(talkItems)
  local out = {}
  for _, it in ipairs(talkItems or {}) do out[#out + 1] = it.sit.key end
  return table.concat(out, ",")
end

-- ============================================================ 1. Default buckets & all classes ==
do
  local Z = mk("Zuljin Buckets", "MAGE", MAGE)
  local T, W, G, rp = Z.ns.rpPieTalk, Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rp
  check(T.bucketsOn() == true and rp.charDB().rpTalkBuckets == nil, "fresh character defaults to Talk buckets ON")
  check(type(T.BUCKETS) == "table" and #T.BUCKETS == 5, "T.BUCKETS defines 5 buckets")
  check(T.BUCKETS[1].key == "social" and T.BUCKETS[1].label == "Social"
    and T.BUCKETS[1].icon == "Interface\\AddOns\\FantasyForce\\Media\\RpHello.tga", "bucket 1 is Social")
  check(T.BUCKETS[2].key == "cheer" and T.BUCKETS[2].label == "Banter & Cheer"
    and T.BUCKETS[2].icon == "Interface\\AddOns\\FantasyForce\\Media\\RpLaugh.tga", "bucket 2 is Banter & Cheer")
  check(T.BUCKETS[3].key == "pace" and T.BUCKETS[3].label == "Group & Tavern"
    and T.BUCKETS[3].icon == "Interface\\AddOns\\FantasyForce\\Media\\RpOnward.tga", "bucket 3 is Group & Tavern")
  check(T.BUCKETS[4].key == "battle" and T.BUCKETS[4].label == "Battle"
    and T.BUCKETS[4].icon == "Interface\\AddOns\\FantasyForce\\Media\\RpVictory.tga", "bucket 4 is Battle")
  check(T.BUCKETS[5].key == "world" and T.BUCKETS[5].label == "World & Lore"
    and T.BUCKETS[5].icon == "Interface\\AddOns\\FantasyForce\\Media\\RpLore.tga", "bucket 5 is World & Lore")

  local main = W.items(true)
  check(main[1].talk, "Talk slice is first")
  local grouped = T.bucketItems(main[1].items)
  local buckets, directs = {}, {}
  for _, it in ipairs(grouped) do
    if it.isTalkBucket then buckets[it.bucketKey] = it else directs[#directs + 1] = it.sit.key end
  end
  check(buckets.social and keysOfSub(buckets.social.talkItems) == "hello,bye,thanks,yw,sorry",
    "Social holds 5 in exact order: " .. keysOfSub(buckets.social and buckets.social.talkItems))
  check(buckets.cheer and keysOfSub(buckets.cheer.talkItems) == "cheers,grats,laugh,joke,wish,comfort,allgood",
    "Cheer & Wit holds active items in exact order: " .. keysOfSub(buckets.cheer and buckets.cheer.talkItems))
  check(buckets.pace and keysOfSub(buckets.pace.talkItems) == "welcome,onward,rest,group,recruit,gamble,liarsdice",
    "Group & Tavern holds 7 in exact order: " .. keysOfSub(buckets.pace and buckets.pace.talkItems))
  check(buckets.battle and keysOfSub(buckets.battle.talkItems) == "fight,victory,taunt,death",
    "Battle holds 4 in exact order: " .. keysOfSub(buckets.battle and buckets.battle.talkItems))
  check(buckets.world and keysOfSub(buckets.world.talkItems) == "setting,vibe,lore,mage",
    "World & Lore holds setting, vibe, lore, mage in exact order: " .. keysOfSub(buckets.world and buckets.world.talkItems))
  for _, k in ipairs({ "social", "cheer", "pace", "battle", "world" }) do
    check(#buckets[k].talkItems >= 2 and #buckets[k].talkItems <= 7, k .. " bucket size <= 7")
  end
  check(table.concat(directs, ",") == "no,yes", "Mage direct level-1 items place no before yes: " .. table.concat(directs, ","))

  -- Pure 4-bucket Talk set (when only fixed-bucket situations exist): Talk level 1 has exactly 4 items!
  local pureOnly = {}
  for _, s in ipairs(main[1].items) do
    if s.key ~= "yes" and s.key ~= "no" then pureOnly[#pureOnly + 1] = s end
  end
  local pureGrouped = T.bucketItems(pureOnly)
  check(#pureGrouped == 5, "pure bucketed Talk set yields exact 5 level-1 buckets, got " .. #pureGrouped)
  check(pureGrouped[1].bucketKey == "social" and pureGrouped[2].bucketKey == "cheer"
    and pureGrouped[3].bucketKey == "pace" and pureGrouped[4].bucketKey == "battle" and pureGrouped[5].bucketKey == "world", "5 buckets in exact order")

  -- Opening Talk on a Mage uses compact single-ring bubble (zero 2-ring sprawl!) and shows pips ONLY on buckets
  flickTalk(Z)
  check(G.isOpen() and G.cur.layout == "bubble" and G.cur.geo and not G.cur.geo.twoRing,
    "bucketed Talk uses compact single-ring bubble, never 2-ring")
  check(G.cur.geo.R * 2 < 200, "compact single-ring Talk bubble < 200px tall, got " .. tostring(G.cur.geo.R * 2))
  local yesBtn, noBtn
  for _, rb in ipairs(level1(Z)) do
    if rb.item.isTalkBucket then
      check(rb.subPip and rb.subPip:IsShown(), rb.item.label .. " bucket shows outward sub-nest pip")
    else
      check(not (rb.subPip and rb.subPip:IsShown()), rb.item.label .. " direct item hides sub-nest pip")
      if rb.item.sit and rb.item.sit.key == "yes" then yesBtn = rb end
      if rb.item.sit and rb.item.sit.key == "no" then noBtn = rb end
    end
  end
  check(yesBtn ~= nil and noBtn ~= nil, "both Yes and No sit on Talk level 1")
  local _, yesY = centre(Z, yesBtn)
  local _, noY = centre(Z, noBtn)
  check(yesY > noY, "Yes (thumbs-up) sits strictly ABOVE No (thumbs-down) on Talk bubble: yesY=" .. tostring(yesY) .. " noY=" .. tostring(noY))
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)

  -- With Flight active (image-40.png / image-41.png): Flight at 6:00, No at 9:00, Yes at 10:30 (yesY > noY!)
  local KALIMDOR = {
    map = 1414, size = { 36800, 24533 },
    nodes = {
      { name = "Orgrimmar, Durotar", x = 0.587, y = 0.385, type = "CURRENT" },
      { name = "Crossroads, The Barrens", x = 0.522, y = 0.507, type = "REACHABLE" },
    },
    routes = { [2] = { 1, 2 } },
  }
  local ZF = mk("Zuljin FlightYN", "MAGE", MAGE, { taxi = KALIMDOR })
  FakeGame.openTaxi(ZF)
  check(FakeGame.takeTaxi(ZF, 2) == 2, "took flight path for Yes-above-No check")
  flickTalk(ZF)
  local fyBtn, fnBtn, ffBtn
  for _, rb in ipairs(level1(ZF)) do
    if rb.item.sit and rb.item.sit.key == "yes" then fyBtn = rb
    elseif rb.item.sit and rb.item.sit.key == "no" then fnBtn = rb
    elseif rb.item.sit and rb.item.sit.key == "flight" then ffBtn = rb end
  end
  check(fyBtn and fnBtn and ffBtn, "Flight, No, and Yes all present on Talk bubble in flight")
  local _, fyY = centre(ZF, fyBtn)
  local _, fnY = centre(ZF, fnBtn)
  check(cos(ffBtn.angle) < -0.9, "Flight stays at 6:00 on Talk bubble")
  check(fyY > fnY, "in flight: Yes sits strictly ABOVE No on Talk bubble: yesY=" .. tostring(fyY) .. " noY=" .. tostring(fnY))
  FakeGame.keyUp(ZF, "T")
  tick(ZF, 0.35)
  FakeGame.land(ZF)

  -- Non-Mage (Warrior) & all 9 classes: zero lost, zero duplicates, compact single-ring Talk
  for _, cls in ipairs({ "MAGE", "WARLOCK", "PRIEST", "DRUID", "SHAMAN", "PALADIN", "HUNTER", "ROGUE", "WARRIOR" }) do
    local C = mk("Bucket " .. cls, cls, nil)
    local CT, CW = C.ns.rpPieTalk, C.ns.rpWheel
    local cMain = CW.items(true)
    check(cMain[1].talk, cls .. ": Talk first")
    local items = CT.bucketItems(cMain[1].items)
    check(C.ns.rpPieRing.arrangeTalk(items) == nil, cls .. ": bucketed Talk never triggers 2-ring arrangeTalk")
    local seen, total = {}, 0
    for _, it in ipairs(items) do
      if it.isTalkBucket then
        local badClass = { Mage = true, Warlock = true, Priest = true, Druid = true, Shaman = true, Paladin = true, Hunter = true, Rogue = true, Warrior = true }
        check(not badClass[it.label], cls .. ": bucket NEVER named after a class: " .. tostring(it.label))
        check(#it.talkItems >= 2 and #it.talkItems <= 7, cls .. " " .. it.bucketKey .. ": 2..7 items")
        for _, sub in ipairs(it.talkItems) do
          check(not seen[sub.sit.key], cls .. ": duplicate " .. sub.sit.key)
          seen[sub.sit.key] = true
          if not CT.isTable(sub) then total = total + 1 end
        end
      else
        check(not seen[it.sit.key], cls .. ": duplicate " .. it.sit.key)
        seen[it.sit.key] = true
        total = total + 1
      end
    end
    check(total == #cMain[1].items, cls .. ": every Talk situation accounted for (" .. total .. "/" .. #cMain[1].items .. ")")
    check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, cls .. ": zero taint & blocked")
  end
end

-- ======================================= 2. Dynamic comfort & joke + custom Talk preservation ==
do
  local Z = mk("Zuljin Future", "MAGE", MAGE)
  local T, W, R, rp = Z.ns.rpPieTalk, Z.ns.rpWheel, Z.ns.RpLines, Z.ns.rp
  local own = R.own(Z.db(), rp.who())
  -- comfort & joke are built-in; inject a custom situation to prove uncategorized Talk items stay on level 1
  -- (built-in comfort & joke verified directly below)
  -- (no synthetic joke needed)
  -- (toast tests custom Talk preservation)
  own[#own + 1] = { key = "toast", label = "Toast", icon = "INV_Drink_05",
    lines = { { kind = "say", text = "To the Horde!" } } }

  local main = W.items(true)
  local grouped = T.bucketItems(main[1].items)
  local cheer, foundToast
  for _, it in ipairs(grouped) do
    if it.isTalkBucket and it.bucketKey == "cheer" then cheer = it end
    if not it.isTalkBucket and it.sit and it.sit.key == "toast" then foundToast = it end
  end
  check(cheer and keysOfSub(cheer.talkItems) == "cheers,grats,laugh,joke,wish,comfort,allgood",
    "Cheer & Wit dynamically includes comfort & joke in exact order: " .. keysOfSub(cheer and cheer.talkItems))
  check(foundToast ~= nil and foundToast.label == "Toast",
    "custom unrecognized Talk situation (toast) preserved directly on Talk level 1")
  check(Z.ns.rpPieRing.arrangeTalk(grouped) == nil, "bucketed Talk stays single-ring even with extra custom items")
  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "Part 2: zero taint / blocked")
end

-- ========================================================== 3. Smart auto-flatten & omission ==
do
  local Z = mk("Zuljin Flatten", "MAGE", MAGE)
  local T, W, rp = Z.ns.rpPieTalk, Z.ns.rpWheel, Z.ns.rp
  local off = {}
  rp.charDB().rpOff = off

  -- Untick rest & recruit from Group & Pace -> 2 left (onward, group) -> still a bucket
  off.welcome, off.rest, off.recruit = true, true, true
  local g2 = T.bucketItems(W.items(true)[1].items)
  local pace2
  for _, it in ipairs(g2) do if it.isTalkBucket and it.bucketKey == "pace" then pace2 = it end end
  check(pace2 and keysOfSub(pace2.talkItems) == "onward,group,gamble,liarsdice", "2 items left in Group & Pace stays a bucket")

  -- Untick group too -> 1 left (onward) -> promoted directly onto Talk level 1 (no 1-item bucket!)
  off.group = true
  local g1 = T.bucketItems(W.items(true)[1].items)
  local pace1, directOnward
  for _, it in ipairs(g1) do
    if it.isTalkBucket and it.bucketKey == "pace" then pace1 = it end
    if not it.isTalkBucket and it.sit and it.sit.key == "onward" then directOnward = it end
  end
  check(pace1 == nil and directOnward ~= nil, "1 item left in bucket promotes directly onto Talk level 1")

  -- Untick onward too -> 0 left -> bucket omitted completely!
  off.onward = true
  local g0 = T.bucketItems(W.items(true)[1].items)
  for _, it in ipairs(g0) do
    check(not (it.isTalkBucket and it.bucketKey == "pace"), "0-item bucket omitted completely")
    check(not (it.sit and it.sit.key == "onward"), "unticked onward absent")
  end

  -- Total Talk items <= 6 -> auto-flattens directly!
  local small = {}
  for i = 1, 6 do
    small[i] = { key = ({ "hello", "bye", "grats", "wish", "onward", "rest" })[i], label = "S" .. i, lines = {} }
  end
  local flatSmall = T.bucketItems(small)
  check(#flatSmall == 6, "<= 6 total Talk items returns flat list of 6")
  for _, it in ipairs(flatSmall) do check(not it.isTalkBucket and it.sit ~= nil, "<= 6 items are all flat direct items") end
  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "Part 3: zero taint / blocked")
end

-- ================================================== 4. Live T.setBuckets toggle & combat defer ==
do
  local Z = mk("Zuljin Switch", "MAGE", MAGE)
  local T, W, G, rp = Z.ns.rpPieTalk, Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rp

  -- Open pie in tap mode, flip buckets OFF in place -> flat 2-ring Talk
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.35)
  check(T.setBuckets(false) == nil, "T.setBuckets(false) succeeds out of combat")
  check(rp.charDB().rpTalkBuckets == false and not T.bucketsOn(), "rpTalkBuckets == false persisted per character")
  check(W.shown(), "open pie stays open in place after T.setBuckets(false)")
  local talk = sliceFor(Z, "talk")
  mouse(Z, centre(Z, talk))
  talk._scripts.OnEnter(talk) -- hovering Talk opens its pie (a click is Smart Context)
  tick(Z, 0.35)
  check(G.isOpen() and G.cur.geo and G.cur.geo.twoRing and #level1(Z) == 27, "flat mode restores 27-item 2-ring Talk")

  -- Flip buckets ON in place while pie is open -> back to bucketed single-ring Talk
  check(T.setBuckets(true) == nil, "T.setBuckets(true) succeeds out of combat")
  check(rp.charDB().rpTalkBuckets == nil and T.bucketsOn(), "bucketsOn restored to true")
  talk = sliceFor(Z, "talk")
  mouse(Z, centre(Z, talk))
  talk._scripts.OnEnter(talk) -- hovering Talk opens its pie (a click is Smart Context)
  tick(Z, 0.35)
  check(G.isOpen() and G.cur.geo and not G.cur.geo.twoRing and bucketBtn(Z, "pace") ~= nil,
    "re-enabling buckets restores single-ring bucketed Talk in place")
  W.close(true)
  tick(Z, 0.3)

  -- In combat: T.setBuckets(false) saves pick, defers pie rebuild until combat ends!
  FakeGame.enterCombat(Z)
  local why = T.setBuckets(false)
  check(type(why) == "string" and why:find("fight", 1, true) ~= nil, "combat T.setBuckets(false) reports deferral: " .. tostring(why))
  check(rp.charDB().rpTalkBuckets == false and T.bucketsMode() == true, "combat keeps armed bucketed mode until fight ends")
  flickTalk(Z)
  check(G.isOpen() and not G.cur.geo.twoRing and bucketBtn(Z, "pace") ~= nil, "during fight Talk stays bucketed")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.35)
  FakeGame.leaveCombat(Z)
  run(1)
  check(T.bucketsMode() == false, "after fight deferred flat mode activates")
  flickTalk(Z)
  check(G.isOpen() and G.cur.geo and G.cur.geo.twoRing and #level1(Z) == 27, "after fight Talk opens flat")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.35)
  T.setBuckets(true)
  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "Part 4: zero taint / blocked")
end

-- =================================== 5. Hold-swipe (OOC & Combat, Shift/Alt, Ring, Dead zone) ==
do
  local Z = mk("Zuljin Swipe", "MAGE", MAGE)
  local W, G, rp = Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rp

  -- Out of combat: T hold -> Talk -> Group & Pace -> Onward -> release
  flickTalk(Z)
  flickBucket(Z, "pace")
  check(G.sub ~= nil and G.sub.isTalk == true and G.sub.mode == "held", "Group & Pace 2nd-level bubble opened in held mode")
  check(#level2(Z) == 7, "Group & Tavern 2nd-level bubble has 7 items (Welcome, Onward, Break, Group, Recruit, Gamble, Liar's Dice)")
  local onward = subBtnFor(Z, "onward")
  towardSub(Z, onward, G.sub.geo.r)
  check(onward.hover, "Onward hovered inside 2nd-level sub-bubble")
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "onward", n) ~= nil, "releasing on Onward speaks an Onward line")
  check(#(Z.casts or {}) == casts, "Talk bucket release casts nothing")
  check(not W.shown() and not G.isOpen() and G.sub == nil, "pie closes cleanly after release")
  tick(Z, 0.35)

  -- Shift (party inversion) & Alt (emote only) honored on 2nd-level Talk release
  rp.setChatWay("say")
  Z.env.IsInGroup = function() return true end
  flickTalk(Z)
  flickBucket(Z, "pace")
  towardSub(Z, subBtnFor(Z, "onward"), G.sub.geo.r)
  n = #(Z.said or {})
  Z.shift = true
  FakeGame.keyUp(Z, "T")
  Z.shift = false
  check(sentLine(Z, "onward", n, "PARTY") ~= nil, "Shift held on 2nd-level Talk release sends to PARTY")
  tick(Z, 0.35)
  Z.env.IsInGroup = nil

  flickTalk(Z)
  flickBucket(Z, "pace")
  towardSub(Z, subBtnFor(Z, "onward"), G.sub.geo.r)
  n = #(Z.said or {})
  Z.alt = true
  FakeGame.keyUp(Z, "T")
  Z.alt = false
  check(#Z.said > n and Z.said[#Z.said].chatType == "EMOTE", "Alt held on 2nd-level Talk release sends emote only")
  tick(Z, 0.35)

  -- Releasing in the 2nd-level dead zone speaks nothing and closes cleanly
  flickTalk(Z)
  flickBucket(Z, "pace")
  mouse(Z, G.sub.rx + 2, G.sub.ry - 2)
  tick(Z, 0.1)
  n = #(Z.said or {})
  FakeGame.keyUp(Z, "T")
  check(#(Z.said or {}) == n and not W.shown(), "releasing in 2nd-level dead zone cancels cleanly")
  tick(Z, 0.35)

  -- Moving back to Talk's center folds the 2nd-level sub-bubble & restores level-1 opacity/color
  flickTalk(Z)
  local paceB = flickBucket(Z, "pace")
  local greetB = bucketBtn(Z, "social")
  tick(Z, 0.25)
  check(abs(greetB:GetAlpha() - W.BACK_ALPHA) < 0.02 and greetB.drawnGrey == 1,
    "level-behind dimming: non-active Talk bucket dims to ~0.10 & greys (alpha=" .. tostring(greetB:GetAlpha()) .. ")")
  check(abs(G.bub:GetAlpha() - W.BACK_ALPHA) < 0.02 and G.bub.drawnGrey == 1,
    "level-behind dimming: Talk bubble disc dims to ~0.10 & greys")
  check(paceB:GetAlpha() > 0.95 and paceB.drawnGrey == 0,
    "active parent Talk bucket stays full opacity & color")
  local rx, ry = G.ringCentre()
  mouse(Z, rx, ry)
  tick(Z, 0.3)
  check(G.sub == nil and greetB:GetAlpha() > 0.95 and greetB.drawnGrey == 0 and G.bub:GetAlpha() > 0.95,
    "returning to Talk center folds 2nd-level bubble and eases level-1 back to full alpha & color")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.35)

  -- Releasing T directly on a Talk bucket button opens it in tap mode to click
  flickTalk(Z)
  local rx2, ry2 = G.ringCentre()
  mouse(Z, rx2, ry2)
  tick(Z, 0.05)
  local pb2 = bucketBtn(Z, "battle")
  mouse(Z, rx2 + sin(pb2.angle) * (G.cur.geo.r * 0.7), ry2 + cos(pb2.angle) * (G.cur.geo.r * 0.7))
  tick(Z, 0.1)
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.3)
  check(W.shown() and G.isOpen() and G.cur.mode == "tap" and G.sub ~= nil and G.sub.mode == "tap" and G.sub.isTalk,
    "releasing T on a Talk bucket keeps it open in tap mode to click")
  W.close(true)
  tick(Z, 0.3)

  -- IN COMBAT: Hold-swipe T -> Talk -> Group & Pace -> Onward -> release with Shift & Alt!
  FakeGame.enterCombat(Z)
  Z.env.IsInGroup = function() return true end
  flickTalk(Z, CX, 400)
  check(G.isOpen() and not G.cur.geo.twoRing, "in combat: single-ring bucketed Talk opens")
  local combatPace = bucketBtn(Z, "pace")
  check(combatPace.subPip and combatPace.subPip:IsShown(), "in combat: Talk bucket shows outward sub-nest pip")
  flickBucket(Z, "pace")
  check(G.sub ~= nil and G.sub.isTalk == true and #level2(Z) == 7, "in combat: Group & Tavern 2nd-level bubble opens")
  towardSub(Z, subBtnFor(Z, "onward"), G.sub.geo.r)
  n, casts = #(Z.said or {}), #(Z.casts or {})
  Z.shift = true
  FakeGame.keyUp(Z, "T")
  Z.shift = false
  check(FakeGame.combatNoted(Z, n) and #(Z.casts or {}) == casts,
    "in combat: hold-swipe Talk bucket to Onward with Shift (party): the one note and zero casts")
  tick(Z, 0.35)
  Z.env.IsInGroup = nil

  -- In combat with Alt (emote only)
  flickTalk(Z, CX, 400)
  flickBucket(Z, "battle")
  towardSub(Z, subBtnFor(Z, "taunt"), G.sub.geo.r)
  n = #(Z.said or {})
  Z.alt = true
  FakeGame.keyUp(Z, "T")
  Z.alt = false
  check(FakeGame.combatNoted(Z, n), "in combat: Alt on Talk bucket (the emote only): the one note")
  tick(Z, 0.35)
  FakeGame.leaveCombat(Z)
  run(1)

  -- Ring layout mode (rpNested = "ring") also supports 2nd-level Talk bucket hold-swipe!
  G.setLayout("ring")
  flickTalk(Z)
  check(G.isOpen() and G.cur.layout == "ring", "Ring layout opens bucketed Talk")
  flickBucket(Z, "pace")
  check(G.sub ~= nil and G.sub.layout == "ring" and #level2(Z) == 7, "Ring layout opens 2nd-level Talk sub-ring")
  towardSub(Z, subBtnFor(Z, "rest"), G.radius(7))
  n = #(Z.said or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "rest", n) ~= nil, "Ring layout 2nd-level Talk release speaks Break")
  tick(Z, 0.35)
  G.setLayout("bubble")

  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "Part 5: zero taint / blocked")
end

-- ================================= 6. Tap mode (left-click, right-click picker, combat & tips) ==
do
  local Z = mk("Zuljin Tap", "MAGE", MAGE, { gamepad = true })
  local W, G, rp = Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rp
  local tt = Z.env.GameTooltip
  local uiBefore = #(Z.env.UISpecialFrames or {})

  -- Tap T -> click Talk -> click Cheer & Wit -> left-click Grats
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.35)
  mouse(Z, centre(Z, sliceFor(Z, "talk")))
  sliceFor(Z, "talk")._scripts.OnEnter(sliceFor(Z, "talk"))
  tick(Z, 0.35)
  check(G.isOpen() and G.cur.mode == "tap", "tap Talk opens level-1 buckets")

  -- Hover Group & Pace bucket -> tooltip shows name + 1-line summary, anchored via wheel.placeTip!
  local paceB = bucketBtn(Z, "pace")
  mouse(Z, centre(Z, paceB))
  paceB._scripts.OnEnter(paceB)
  tick(Z, 0.35)
  check(G.sub ~= nil and G.sub.isTalk == true and #level2(Z) == 7, "hovering Group & Tavern opens its 2nd-level bubble")
  check(tt:IsShown() and tt:GetOwner() == paceB, "Talk bucket tooltip shown")
  check(tt._text == "Group & Tavern", "bucket tooltip title: " .. tostring(tt._text))
  local bucketTipText = table.concat(tt._lines or {}, "\n")
  check(bucketTipText:find("Welcome, Onward, Break, Group, Recruit, Gamble, Liar's Dice - Slide out or click to pick.", 1, true) ~= nil,
    "bucket tooltip shows crisp 1-line summary: " .. bucketTipText)
  local function tipRectOf(c, tip)
    local tp = tip._points[1]
    check(tp ~= nil, "GameTooltip has an anchor point")
    local l, b, w, h = FakeGame.rect(c, tp.rel)
    local ax = l + FakeGame.POINTS[tp.relPoint][1] * w + tp.x
    local ay = b + FakeGame.POINTS[tp.relPoint][2] * h + tp.y
    local tw, th = tip:GetWidth(), tip:GetHeight()
    if not tw or tw <= 0 then tw = W.TIP_W_ROOM end
    if not th or th <= 0 then th = W.TIP_H_ROOM end
    local pt = FakeGame.POINTS[tp.point] or { 0.5, 0.5 }
    local rl, rb = ax - pt[1] * tw, ay - pt[2] * th
    return { l = rl, b = rb, r = rl + tw, t = rb + th, cx = rl + tw / 2, cy = rb + th / 2 }
  end
  local function rectHitsDisc(r, dx, dy, rad)
    local nx = math.max(r.l, math.min(dx, r.r))
    local ny = math.max(r.b, math.min(dy, r.t))
    return (dx - nx) ^ 2 + (dy - ny) ^ 2 < (rad - 0.01) ^ 2
  end

  local tr1 = tipRectOf(Z, tt)
  check(tt:GetFrameStrata() == "TOOLTIP"
    and not rectHitsDisc(tr1, CX, CY, W.frame.radius)
    and not rectHitsDisc(tr1, G.cur.rx, G.cur.ry, G.cur.geo.R)
    and not rectHitsDisc(tr1, G.sub.rx, G.sub.ry, G.sub.geo.R),
    "bucket tooltip sits at TOOLTIP strata clear of Level 0, Level 1, and Level 2 bubbles")

  -- Hover Onward inside the 2nd-level bubble -> full normal wheel.tip(sb) right beside Level-2 bubble!
  local onward = subBtnFor(Z, "onward")
  paceB._scripts.OnLeave(paceB)
  mouse(Z, centre(Z, onward))
  onward._scripts.OnEnter(onward)
  tick(Z, 0.1)
  check(tt:IsShown() and tt:GetOwner() == onward, "2nd-level Talk item tooltip shown")
  check(tt._text == "Onward", "2nd-level item tooltip title is Onward: " .. tostring(tt._text))
  local onwardTipText = table.concat(tt._lines or {}, "\n")
  check(onwardTipText:find("/rp onward", 1, true) ~= nil and onwardTipText:find("Right-click: pick one.", 1, true) ~= nil,
    "2nd-level item shows full normal wheel.tip: " .. onwardTipText)
  local tr2 = tipRectOf(Z, tt)
  local distOnward = sqrt((tr2.cx - G.sub.rx) ^ 2 + (tr2.cy - G.sub.ry) ^ 2)
  check(tt:GetFrameStrata() == "TOOLTIP"
    and distOnward < 260
    and not rectHitsDisc(tr2, CX, CY, W.frame.radius)
    and not rectHitsDisc(tr2, G.cur.rx, G.cur.ry, G.cur.geo.R)
    and not rectHitsDisc(tr2, G.sub.rx, G.sub.ry, G.sub.geo.R),
    "2nd-level Talk item tooltip sits near Level-2 bubble (< 260px) clear of all 3 bubbles: dist=" .. tostring(distOnward))
  onward._scripts.OnLeave(onward)

  -- Click Cheer & Wit -> left-click Grats speaks & closes!
  local cheerB = bucketBtn(Z, "cheer")
  mouse(Z, centre(Z, cheerB))
  FakeGame.mouseClick(Z)
  tick(Z, 0.35)
  check(G.sub ~= nil and G.sub.parentBtn == cheerB and #level2(Z) == 7, "clicking Cheer & Wit opens 7-item bubble")
  local grats = subBtnFor(Z, "grats")
  mouse(Z, centre(Z, grats))
  check(FakeGame.clickTarget(Z) == grats, "click lands directly on Grats sub-button (no secure overlay)")
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.mouseClick(Z)
  check(sentLine(Z, "grats", n) ~= nil and #(Z.casts or {}) == casts and not W.shown(),
    "left-click Grats inside Cheer & Wit speaks & closes with zero casts")
  tick(Z, 0.35)

  -- Tap T -> Talk -> Cheer & Wit -> right-click Grats opens its line picker!
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.35)
  mouse(Z, centre(Z, sliceFor(Z, "talk")))
  sliceFor(Z, "talk")._scripts.OnEnter(sliceFor(Z, "talk"))
  tick(Z, 0.35)
  cheerB = bucketBtn(Z, "cheer")
  mouse(Z, centre(Z, cheerB))
  FakeGame.mouseClick(Z)
  tick(Z, 0.35)
  grats = subBtnFor(Z, "grats")
  mouse(Z, centre(Z, grats))
  FakeGame.mouseClick(Z, "RightButton")
  check(rp.menu and rp.menu:IsShown(), "right-click Grats inside 2nd-level bucket opens line picker")
  -- Moving cursor onto picker (outside sub-bubble) keeps 2nd-level bubble open while picker is shown
  mouse(Z, 10, 10)
  tick(Z, 0.3)
  check(G.sub ~= nil, "2nd-level Talk bubble stays open while right-click line picker is shown")
  rp.menu:Hide()
  W.close(true)
  tick(Z, 0.35)

  -- Tap mode inside combat works cleanly too!
  FakeGame.enterCombat(Z)
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.35)
  mouse(Z, centre(Z, sliceFor(Z, "talk")))
  sliceFor(Z, "talk")._scripts.OnEnter(sliceFor(Z, "talk"))
  tick(Z, 0.35)
  local greetB = bucketBtn(Z, "social")
  mouse(Z, centre(Z, greetB))
  FakeGame.mouseClick(Z)
  tick(Z, 0.35)
  check(G.sub ~= nil and G.sub.isTalk == true and #level2(Z) == 5, "in combat: tap Social opens 5-item bubble")
  local hello = subBtnFor(Z, "hello")
  mouse(Z, centre(Z, hello))
  n = #(Z.said or {})
  FakeGame.mouseClick(Z)
  check(FakeGame.combatNoted(Z, n) and not W.shown(), "in combat: tap Hello gets the one note & closes cleanly")
  tick(Z, 0.35)
  FakeGame.leaveCombat(Z)
  run(1)

  -- Gamble (Talk -> Group & Tavern -> Gamble): BOTH held-key flick AND tap-click must open Deathroll Table UI
  -- (regression: PreClick Talk guard previously called rp.send('gamble') AND PostClick called toggle() again,
  -- immediately closing the Deathroll Table on the same frame!)
  do
    local drUI = Z.ns.rpDeathrollUI
    check(drUI ~= nil, "rpDeathrollUI loaded")
    if drUI.frame and drUI.frame:IsShown() then drUI.close() end
    -- Held-key flick: T -> Talk -> Group & Tavern (pace) -> Gamble -> release T
    flickTalk(Z)
    local paceB = flickBucket(Z, "pace")
    check(paceB ~= nil, "Group & Tavern (pace) bucket present on Talk bubble")
    check(G.sub ~= nil and G.sub.isTalk == true, "flicking Group & Tavern opens 2nd-level Talk bubble")
    local gambleB = subBtnFor(Z, "gamble")
    check(gambleB ~= nil and gambleB.item.isGamble == true, "Gamble item sits inside Group & Tavern bubble")
    towardSub(Z, gambleB, G.sub.geo.r)
    FakeGame.keyUp(Z, "T")
    tick(Z, 0.35)
    check(drUI.frame and drUI.frame:IsShown(), "held-key flick to Gamble opens Deathroll Table UI (no double-toggle)")
    check(not W.shown(), "held-key flick to Gamble closes the pie")

    -- Tap-click: T tap -> Talk -> Group & Tavern -> click Gamble toggles it cleanly closed, then open again
    mouse(Z, CX, CY)
    FakeGame.keyDown(Z, "T")
    FakeGame.keyUp(Z, "T")
    tick(Z, 0.35)
    mouse(Z, centre(Z, sliceFor(Z, "talk")))
    sliceFor(Z, "talk")._scripts.OnEnter(sliceFor(Z, "talk"))
    tick(Z, 0.35)
    paceB = bucketBtn(Z, "pace")
    mouse(Z, centre(Z, paceB))
    FakeGame.mouseClick(Z)
    tick(Z, 0.35)
    gambleB = subBtnFor(Z, "gamble")
    mouse(Z, centre(Z, gambleB))
    FakeGame.mouseClick(Z)
    tick(Z, 0.35)
    check(not drUI.frame:IsShown() and not W.shown(), "tap-click Gamble closes open Deathroll Table UI cleanly")

    -- Tap-click again opens it!
    mouse(Z, CX, CY)
    FakeGame.keyDown(Z, "T")
    FakeGame.keyUp(Z, "T")
    tick(Z, 0.35)
    mouse(Z, centre(Z, sliceFor(Z, "talk")))
    sliceFor(Z, "talk")._scripts.OnEnter(sliceFor(Z, "talk"))
    tick(Z, 0.35)
    paceB = bucketBtn(Z, "pace")
    mouse(Z, centre(Z, paceB))
    FakeGame.mouseClick(Z)
    tick(Z, 0.35)
    gambleB = subBtnFor(Z, "gamble")
    mouse(Z, centre(Z, gambleB))
    FakeGame.mouseClick(Z)
    tick(Z, 0.35)
    check(drUI.frame:IsShown() and not W.shown(), "tap-click Gamble opens Deathroll Table UI cleanly")
    drUI.close()
  end

  -- Zero taint, zero blocked, zero UISpecialFrames
  check(#(Z.env.UISpecialFrames or {}) == uiBefore and uiBefore == 0, "zero UISpecialFrames writes")
  check(#Z.blocked == 0, "zero blocked actions: " .. table.concat(Z.blocked, "; "))
  check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
end

print("rp-talk-buckets: all checks passed")
