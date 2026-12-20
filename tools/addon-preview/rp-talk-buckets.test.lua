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
  check(type(T.BUCKETS) == "table" and #T.BUCKETS == 4, "T.BUCKETS defines 4 buckets")
  check(T.BUCKETS[1].key == "greet" and T.BUCKETS[1].label == "Greetings"
    and T.BUCKETS[1].icon == "Interface\\AddOns\\FantasyForce\\Media\\RpHello.tga", "bucket 1 is Greetings")
  check(T.BUCKETS[2].key == "cheer" and T.BUCKETS[2].label == "Cheer & Wit"
    and T.BUCKETS[2].icon == "Interface\\AddOns\\FantasyForce\\Media\\RpLaugh.tga", "bucket 2 is Cheer & Wit")
  check(T.BUCKETS[3].key == "pace" and T.BUCKETS[3].label == "Group & Pace"
    and T.BUCKETS[3].icon == "Interface\\AddOns\\FantasyForce\\Media\\RpOnward.tga", "bucket 3 is Group & Pace")
  check(T.BUCKETS[4].key == "battle" and T.BUCKETS[4].label == "Battle"
    and T.BUCKETS[4].icon == "Interface\\AddOns\\FantasyForce\\Media\\RpVictory.tga", "bucket 4 is Battle")

  local main = W.items(true)
  check(main[1].talk, "Talk slice is first")
  local grouped = T.bucketItems(main[1].items)
  local buckets, directs = {}, {}
  for _, it in ipairs(grouped) do
    if it.isTalkBucket then buckets[it.bucketKey] = it else directs[#directs + 1] = it.sit.key end
  end
  check(buckets.greet and keysOfSub(buckets.greet.talkItems) == "hello,bye,welcome,thanks,yw,sorry",
    "Greetings holds 6 in exact order: " .. keysOfSub(buckets.greet and buckets.greet.talkItems))
  check(buckets.cheer and keysOfSub(buckets.cheer.talkItems) == "grats,wish,laugh",
    "Cheer & Wit holds active items in exact order: " .. keysOfSub(buckets.cheer and buckets.cheer.talkItems))
  check(buckets.pace and keysOfSub(buckets.pace.talkItems) == "onward,rest,group,recruit",
    "Group & Pace holds 4 in exact order: " .. keysOfSub(buckets.pace and buckets.pace.talkItems))
  check(buckets.battle and keysOfSub(buckets.battle.talkItems) == "fight,victory,taunt,death",
    "Battle holds 4 in exact order: " .. keysOfSub(buckets.battle and buckets.battle.talkItems))
  for _, k in ipairs({ "greet", "cheer", "pace", "battle" }) do
    check(#buckets[k].talkItems >= 2 and #buckets[k].talkItems <= 6, k .. " bucket size <= 6")
  end
  check(table.concat(directs, ",") == "mage,yes,no", "Mage direct level-1 items preserved: " .. table.concat(directs, ","))

  -- Pure 4-bucket Talk set (when only bucketed situations exist): Talk level 1 has exactly 4 items!
  local pureOnly = {}
  for _, s in ipairs(main[1].items) do
    if s.key ~= "mage" and s.key ~= "yes" and s.key ~= "no" then pureOnly[#pureOnly + 1] = s end
  end
  local pureGrouped = T.bucketItems(pureOnly)
  check(#pureGrouped == 4, "pure bucketed Talk set yields exact 4 level-1 buckets, got " .. #pureGrouped)
  check(pureGrouped[1].bucketKey == "greet" and pureGrouped[2].bucketKey == "cheer"
    and pureGrouped[3].bucketKey == "pace" and pureGrouped[4].bucketKey == "battle", "4 buckets in exact order")

  -- Opening Talk on a Mage uses compact single-ring bubble (zero 2-ring sprawl!) and shows pips ONLY on buckets
  flickTalk(Z)
  check(G.isOpen() and G.cur.layout == "bubble" and G.cur.geo and not G.cur.geo.twoRing,
    "bucketed Talk uses compact single-ring bubble, never 2-ring")
  check(G.cur.geo.R * 2 < 200, "compact single-ring Talk bubble < 200px tall, got " .. tostring(G.cur.geo.R * 2))
  for _, rb in ipairs(level1(Z)) do
    if rb.item.isTalkBucket then
      check(rb.subPip and rb.subPip:IsShown(), rb.item.label .. " bucket shows outward sub-nest pip")
    else
      check(not (rb.subPip and rb.subPip:IsShown()), rb.item.label .. " direct item hides sub-nest pip")
    end
  end
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)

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
        check(#it.talkItems >= 2 and #it.talkItems <= 6, cls .. " " .. it.bucketKey .. ": 2..6 items")
        for _, sub in ipairs(it.talkItems) do
          check(not seen[sub.sit.key], cls .. ": duplicate " .. sub.sit.key)
          seen[sub.sit.key] = true
          total = total + 1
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
  own[#own + 1] = { key = "comfort", label = "Comfort", icon = "Spell_Holy_FlashHeal",
    lines = { { kind = "say", text = "Take heart, mon." } } }
  own[#own + 1] = { key = "joke", label = "Joke", icon = "INV_Drink_04",
    lines = { { kind = "say", text = "A troll walks into a tavern..." } } }
  own[#own + 1] = { key = "toast", label = "Toast", icon = "INV_Drink_05",
    lines = { { kind = "say", text = "To the Horde!" } } }

  local main = W.items(true)
  local grouped = T.bucketItems(main[1].items)
  local cheer, foundToast
  for _, it in ipairs(grouped) do
    if it.isTalkBucket and it.bucketKey == "cheer" then cheer = it end
    if not it.isTalkBucket and it.sit and it.sit.key == "toast" then foundToast = it end
  end
  check(cheer and keysOfSub(cheer.talkItems) == "grats,wish,comfort,laugh,joke",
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
  off.rest, off.recruit = true, true
  local g2 = T.bucketItems(W.items(true)[1].items)
  local pace2
  for _, it in ipairs(g2) do if it.isTalkBucket and it.bucketKey == "pace" then pace2 = it end end
  check(pace2 and keysOfSub(pace2.talkItems) == "onward,group", "2 items left in Group & Pace stays a bucket")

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
  FakeGame.mouseClick(Z)
  tick(Z, 0.35)
  check(G.isOpen() and G.cur.geo and G.cur.geo.twoRing and #level1(Z) == 20, "flat mode restores 20-item 2-ring Talk")

  -- Flip buckets ON in place while pie is open -> back to bucketed single-ring Talk
  check(T.setBuckets(true) == nil, "T.setBuckets(true) succeeds out of combat")
  check(rp.charDB().rpTalkBuckets == nil and T.bucketsOn(), "bucketsOn restored to true")
  talk = sliceFor(Z, "talk")
  mouse(Z, centre(Z, talk))
  FakeGame.mouseClick(Z)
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
  check(G.isOpen() and G.cur.geo and G.cur.geo.twoRing and #level1(Z) == 20, "after fight Talk opens flat")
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
  check(#level2(Z) == 4, "Group & Pace 2nd-level bubble has 4 items (Onward, Break, Group, Recruit)")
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
  local greetB = bucketBtn(Z, "greet")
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
  check(G.sub ~= nil and G.sub.isTalk == true and #level2(Z) == 4, "in combat: Group & Pace 2nd-level bubble opens")
  towardSub(Z, subBtnFor(Z, "onward"), G.sub.geo.r)
  n, casts = #(Z.said or {}), #(Z.casts or {})
  Z.shift = true
  FakeGame.keyUp(Z, "T")
  Z.shift = false
  check(sentLine(Z, "onward", n, "PARTY") ~= nil and #(Z.casts or {}) == casts,
    "in combat: hold-swipe Talk bucket speaks Onward with Shift honored and zero casts")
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
  check(#Z.said > n and Z.said[#Z.said].chatType == "EMOTE", "in combat: Alt on Talk bucket sends emote only")
  tick(Z, 0.35)
  FakeGame.leaveCombat(Z)
  run(1)

  -- Ring layout mode (rpNested = "ring") also supports 2nd-level Talk bucket hold-swipe!
  G.setLayout("ring")
  flickTalk(Z)
  check(G.isOpen() and G.cur.layout == "ring", "Ring layout opens bucketed Talk")
  flickBucket(Z, "pace")
  check(G.sub ~= nil and G.sub.layout == "ring" and #level2(Z) == 4, "Ring layout opens 2nd-level Talk sub-ring")
  towardSub(Z, subBtnFor(Z, "rest"), G.radius(4))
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
  FakeGame.mouseClick(Z)
  tick(Z, 0.35)
  check(G.isOpen() and G.cur.mode == "tap", "tap Talk opens level-1 buckets")

  -- Hover Group & Pace bucket -> tooltip shows name + 1-line summary, anchored via wheel.placeTip!
  local paceB = bucketBtn(Z, "pace")
  mouse(Z, centre(Z, paceB))
  paceB._scripts.OnEnter(paceB)
  tick(Z, 0.35)
  check(G.sub ~= nil and G.sub.isTalk == true and #level2(Z) == 4, "hovering Group & Pace opens its 2nd-level bubble")
  check(tt:IsShown() and tt:GetOwner() == paceB, "Talk bucket tooltip shown")
  check(tt._text == "Group & Pace", "bucket tooltip title: " .. tostring(tt._text))
  local bucketTipText = table.concat(tt._lines or {}, "\n")
  check(bucketTipText:find("Onward, Break, Group, Recruit \226\128\148 Slide out or click to pick.", 1, true) ~= nil,
    "bucket tooltip shows crisp 1-line summary: " .. bucketTipText)
  local tp1 = tt._points[1]
  local minY1, maxY1 = W.tipBounds(paceB)
  check(tt:GetFrameStrata() == "TOOLTIP" and tp1
    and ((tp1.point == "TOP" and tp1.y <= minY1 - 14 + 0.01) or (tp1.point == "BOTTOM" and tp1.y >= maxY1 + 14 - 0.01)),
    "bucket tooltip anchored via wheel.placeTip clearing both level-1 and level-2 bubbles")

  -- Hover Onward inside the 2nd-level bubble -> full normal wheel.tip(sb) clearing the entire nested pie!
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
  local tp2 = tt._points[1]
  local minY2, maxY2 = W.tipBounds(onward)
  check(tt:GetFrameStrata() == "TOOLTIP" and tp2
    and ((tp2.point == "TOP" and tp2.y <= minY2 - 14 + 0.01) or (tp2.point == "BOTTOM" and tp2.y >= maxY2 + 14 - 0.01)),
    "2nd-level Talk item tooltip clears entire nested pie bounds")
  onward._scripts.OnLeave(onward)

  -- Click Cheer & Wit -> left-click Grats speaks & closes!
  local cheerB = bucketBtn(Z, "cheer")
  mouse(Z, centre(Z, cheerB))
  FakeGame.mouseClick(Z)
  tick(Z, 0.35)
  check(G.sub ~= nil and G.sub.parentBtn == cheerB and #level2(Z) == 3, "clicking Cheer & Wit opens 3-item bubble")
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
  FakeGame.mouseClick(Z)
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
  FakeGame.mouseClick(Z)
  tick(Z, 0.35)
  local greetB = bucketBtn(Z, "greet")
  mouse(Z, centre(Z, greetB))
  FakeGame.mouseClick(Z)
  tick(Z, 0.35)
  check(G.sub ~= nil and G.sub.isTalk == true and #level2(Z) == 6, "in combat: tap Greetings opens 6-item bubble")
  local hello = subBtnFor(Z, "hello")
  mouse(Z, centre(Z, hello))
  n = #(Z.said or {})
  FakeGame.mouseClick(Z)
  check(sentLine(Z, "hello", n) ~= nil and not W.shown(), "in combat: tap Hello speaks & closes cleanly")
  tick(Z, 0.35)
  FakeGame.leaveCombat(Z)
  run(1)

  -- Zero taint, zero blocked, zero UISpecialFrames
  check(#(Z.env.UISpecialFrames or {}) == uiBefore and uiBefore == 0, "zero UISpecialFrames writes")
  check(#Z.blocked == 0, "zero blocked actions: " .. table.concat(Z.blocked, "; "))
  check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
end

print("rp-talk-buckets: all checks passed")
