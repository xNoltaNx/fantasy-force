-- The RP pie's Talk bubble (RpPieTalk.lua), on pretend characters (run by kos.test.ts). The Director, 17 Dec, on the
-- Grats Live: "I want to see all of the rp / text say messages under one nested bubble and keep spells mostly on the
-- main". One rule, worked out live: a situation with no spell (no cast, no fly-out) goes in Talk, one slice on the pie
-- and the wheel, first; a situation that casts stays on the pie, with the fly-outs and Sets. It holds for every class
-- and for an edited set. The editor's "Talk in one bubble" (on unless the character turns it off, kept per character)
-- switches it in place; off, the pie is flat as before. Talk opens as every nested level does (RpPieRing.lua): flick
-- on to a line and let go, or tap and click, in a fight too (the game's own snippets know where its bubble is). The
-- lines only speak: no secure cast.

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

local function mk(name, class, known, extra)
  local opts = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" } }, known = known, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local sin, cos, sqrt, abs, pi = math.sin, math.cos, math.sqrt, math.abs, math.pi
local atan2 = math.atan2 or math.atan
local function dist(ax, ay, bx, by) return sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
local function angleOff(a, b) return abs((a - b + pi) % (2 * pi) - pi) end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function centre(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return l + w / 2, b + h / 2
end
local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
-- the mouse onto a slice, as the game tells it (its OnEnter): Talk's bubble fans out
local function hover(c, b)
  mouse(c, centre(c, b))
  b._scripts.OnEnter(b)
end
-- whether one Smart Context line went since `before` (RpContextSmart.lua's count) and nothing opened
local function smartWent(c, before)
  local rp = c.ns.rp
  return c.ns.rpContextSmart.saidN == before + 1 and not c.ns.rpWheel.shown()
    and not (rp.edit and rp.edit.frame and rp.edit.frame:IsShown())
end
local function slices(c)
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 then out[#out + 1] = b end end
  return out
end
local function keysOf(list)
  local out = {}
  for _, s in ipairs(list) do out[#out + 1] = s.key end
  return table.concat(out, ",")
end
local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
local function out(c)
  local fs = {}
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do if rb.item and rb.p > 0 then fs[#fs + 1] = rb end end
  return fs
end
-- the nested level's button for a situation (Talk's), a spell (by its key) or a set (by its name)
local function ringFor(c, key)
  for _, rb in ipairs(out(c)) do
    local it = rb.item
    if (it.sit and it.sit.key == key) or (it.opt and it.opt.key == key) or (it.set and it.set.name == key) then return rb end
  end
  error("no " .. key .. " in the nested level", 2)
end
local function lastCast(c) return c.casts and c.casts[#c.casts] end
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
-- held at (x, y), flicked out past a slice: its nested level opens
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
  tick(c, 0.25)
  return b
end
-- from the nested level's middle toward one of its buttons, d out
local function toward(c, rb, d)
  local rx, ry = c.ns.rpPieRing.ringCentre()
  mouse(c, rx + sin(rb.angle) * d, ry + cos(rb.angle) * d)
  tick(c, 0.1)
end
-- the nested level's buttons, each whole on the screen and clear of every slice of the pie behind
local function clearOfPie(c, what)
  local sw, sh = c.env.UIParent:GetWidth(), c.env.UIParent:GetHeight()
  for _, rb in ipairs(out(c)) do
    local l, b, w, h = FakeGame.rect(c, rb)
    check(l >= 0 and l + w <= sw and b >= 0 and b + h <= sh, what .. ": " .. rb.item.label .. " whole on the screen")
    local x, y = l + w / 2, b + h / 2
    for _, o in ipairs(slices(c)) do
      local ox, oy = centre(c, o)
      local _, _, ow = FakeGame.rect(c, o)
      check(dist(x, y, ox, oy) >= (w + ow) / 2, what .. ": " .. rb.item.label .. " lies over " .. o.sit.label)
    end
  end
end

local MAGE = { ["Conjure Water"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true,
  ["Portal: Thunder Bluff"] = true, ["Conjure Food"] = true, ["Teleport: Orgrimmar"] = true, ["Slow Fall"] = true,
  ["Mage Armor"] = true }
local TALK_MAGE = "mage,hello,bye,thanks,yw,sorry,allgood,laugh,yes,no,group,fight,victory,cheers,grats,wish,rest,onward,lore,comfort,joke,death,welcome,recruit,taunt,setting,vibe"

local Z = mk("Zuljin Ashtusk", "MAGE", MAGE)
local W, G, rp, R = Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rp, Z.ns.RpLines
local T = Z.ns.rpPieTalk
check(T and T.on and T.fold and T.set and T.KIND, "the Talk part is there (RpPieTalk.lua)")

-- ----------------------------------------------------------------- the rule --
-- A fresh mage: Talk first, then the spells; Talk holds every situation that only speaks, in the set's order.
do
  check(rp.charDB().rpTalk == nil and T.on(), "a fresh character: talk in one bubble, nothing kept")
  local main = W.items(true)
  check(keysOf(main) == "talk,water,conjure,portal,teleport,intellect,slowfall,armor,hearthstone", "a mage's pie: Talk, then the spells: " .. keysOf(main))
  local talk = main[1]
  check(talk.label == "Talk" and talk.talk, "the first slice is Talk")
  check(talk.texture == T.ICON and T.ICON:find("RpTalk%.tga$") ~= nil,
    "Talk's picture is the game's speech bubble: " .. tostring(T.ICON))
  check(keysOf(talk.items) == TALK_MAGE, "Talk holds every line that only speaks, in order: " .. keysOf(talk.items))
  check(#talk.items == 27, "a mage has 27 to say: " .. #talk.items)
  -- the wheel (the icon's) the same
  check(keysOf(W.items(false)) == "talk,water,conjure,portal,teleport,intellect,slowfall,armor,hearthstone", "the wheel too: " .. keysOf(W.items(false)))
end

-- Every class: nothing lost, nothing twice; a situation with a spell or a fly-out on the pie, the rest in Talk. The
-- most any class has to say fits the bubble: counted.
do
  local most, counts = 0, {}
  for _, class in ipairs({ "MAGE", "WARLOCK", "PRIEST", "DRUID", "SHAMAN", "PALADIN", "HUNTER", "ROGUE", "WARRIOR" }) do
    local C = mk("Test " .. class, class, nil)
    local CT, CW, crp = C.ns.rpPieTalk, C.ns.rpWheel, C.ns.rp
    local main = CW.items(true)
    check(main[1].key == "talk", class .. ": Talk first")
    local seen = {}
    for _, s in ipairs(main) do
      if s.talk then
        for _, t in ipairs(s.items) do
          check(CT.speaksOnly(t), class .. ": " .. t.key .. " in Talk speaks only")
          check(not seen[t.key], class .. ": " .. t.key .. " twice")
          seen[t.key] = true
        end
        most = math.max(most, #s.items)
        counts[#counts + 1] = class:sub(1, 1) .. class:sub(2):lower() .. " " .. #s.items
      elseif not s.sets then
        check(not CT.speaksOnly(s), class .. ": " .. s.key .. " on the pie casts")
        check(not seen[s.key], class .. ": " .. s.key .. " twice")
        seen[s.key] = true
      end
    end
    for _, s in ipairs(crp.list()) do check(seen[s.key], class .. ": " .. s.key .. " lost") end
    -- every class's spells (18 Dec): Talk and the spells 9 at most, Professions (every class's, this character's own)
    -- the 10th, Sets the 11th (rp-voice.test.lua counts them)
    check(#main <= 11, class .. ": a short pie: " .. keysOf(main))
    check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, class .. ": nothing of the game's touched")
  end
  check(most == 28, "the most a class has to say: 28 (" .. table.concat(counts, ", ") .. ")")
end

-- Worked out live: an edited set's own situation with no spell goes in Talk; given a spell, it moves to the pie.
do
  local E = mk("Eddie Edits", "MAGE", MAGE)
  local ER, Erp, EW = E.ns.RpLines, E.ns.rp, E.ns.rpWheel
  local db, who = E.db(), Erp.who()
  local own = ER.addSituation(db, who, "Juggle")
  ER.addLine(db, who, own.key, { kind = "emote", text = "juggles three conjured muffins." })
  local main = EW.items(true)
  check(keysOf(main[1].items):find("juggle", 1, true) and not keysOf(main):find("juggle", 1, true), "an own situation, no spell: in Talk")
  check(ER.setAction(db, who, own.key, "Conjure Water"), "it casts now")
  main = EW.items(true)
  check(keysOf(main):find("juggle", 1, true) and not keysOf(main[1].items):find("juggle", 1, true), "given a spell: on the pie")
  -- every talk situation but one deleted: no Talk, it stands on the pie itself
  for _, s in ipairs(main[1].items) do if s.key ~= "hello" then ER.removeSituation(db, who, s.key) end end
  main = EW.items(true)
  check(not main[1].talk and keysOf(main):find("hello", 1, true), "one left to say: no bubble for it, it's on the pie: " .. keysOf(main))
end

-- -------------------------------------------------------- the bubble's size --
-- 12 to say (a mage), 16 (an edited set), round one bubble: clear of every slice of the pie, each choice clear of
-- its middle and of each other, whole on the screen from the middle and every corner, on the pretend game's screen
-- and the game's smallest (1024 x 768).
local HR = W.BTN * W.HOVER / 2
local function geoCheck(what, k, spots, i, screen)
  local s = spots[i]
  local geo = G.bubble(k, s, spots, screen)
  check(geo and #geo.angles == k, what .. ": " .. k .. " choices round the bubble")
  check(geo.gap == nil, what .. ": full-circle North-fixed bubble has no gap")
  check(geo.tail ~= nil and angleOff(atan2(-geo.x, -geo.y), geo.tail) < 1e-6, what .. ": geo.tail faces parent slice")
  if k > 0 then check(geo.angles[1] == 0, what .. ": item #1 is North-fixed at 12:00") end
  local bx, by = s.x + geo.x, s.y + geo.y
  for j, o in ipairs(spots) do
    check(dist(bx, by, o.x, o.y) >= geo.R + HR, what .. ": the bubble lies over slice " .. j)
  end
  check(dist(bx, by, 0, 0) >= geo.R + HR, what .. ": the bubble lies over the pie's middle")
  check(geo.r + HR <= geo.R and geo.r - HR >= geo.dead, what .. ": its choices inside it, clear of its middle")
  for j, a in ipairs(geo.angles) do
    local wantA = ((j - 1) * 2 * pi / k) % (2 * pi)
    check(angleOff(a, wantA) < 1e-9, what .. ": choice " .. j .. " North-fixed")
    local a2 = geo.angles[j % k + 1]
    if k > 1 then
      check(dist(sin(a) * geo.r, cos(a) * geo.r, sin(a2) * geo.r, cos(a2) * geo.r) >= W.BTN + W.GAP - 0.01, what .. ": choices touch")
    end
  end
  if screen then
    local x, y = screen.x + bx, screen.y + by
    check(x - geo.R >= 0 and x + geo.R <= screen.w and y - geo.R >= 0 and y + geo.R <= screen.h,
      what .. ": whole on the screen (" .. math.floor(x) .. ", " .. math.floor(y) .. ", R " .. math.floor(geo.R) .. ")")
  end
  return geo
end
do
  for _, scr in ipairs({ { 1440, 870 }, { 1024, 768 } }) do
    local sw, sh = scr[1], scr[2]
    for _, n in ipairs({ 4, 5, 6, 7 }) do
      for _, k in ipairs({ 17, 18 }) do
        for _, at in ipairs({ { sw / 2, sh / 2 }, { 60, sh - 40 }, { sw - 60, sh - 40 }, { 60, 40 }, { sw - 60, 40 },
          { sw / 2, sh - 60 }, { sw / 2, 60 }, { 60, sh / 2 }, { sw - 60, sh / 2 } }) do
          local spots = W.layout(n, at[1], at[2], sw, sh)
          geoCheck(sw .. "x" .. sh .. ", " .. n .. " slices at " .. at[1] .. ", " .. at[2] .. ", " .. k .. " to say", k, spots, 1,
            { x = at[1], y = at[2], w = sw, h = sh })
        end
      end
    end
  end
  -- a mage's 14: under half the smallest screen high
  local spots = W.layout(5, 512, 384, 1024, 768)
  check(G.bubble(17, spots[1], spots, nil).R * 2 < 768 / 2 + 1, "seventeen to say: a bubble about half the screen high at most")
end

-- ---------------------------------- default bucketed Talk: 4 compact buckets --
do
  check(T.bucketsOn() == true, "fresh character defaults to 4 nested Talk buckets")
  flickTo(Z, "talk")
  check(G.isOpen() and G.cur.layout == "bubble" and G.cur.geo and not G.cur.geo.twoRing,
    "default Talk opens a compact single-ring bucketed bubble")
  tick(Z, 0.3)
  clearOfPie(Z, "Bucketed Talk bubble")
  local rx, ry = G.ringCentre()
  mouse(Z, rx, ry)
  tick(Z, 0.05)
  local cheerBtn
  for _, rb in ipairs(out(Z)) do
    if rb.item and rb.item.isTalkBucket and rb.item.bucketKey == "cheer" then cheerBtn = rb end
  end
  check(cheerBtn ~= nil and cheerBtn.subPip and cheerBtn.subPip:IsShown(), "Cheer & Wit bucket has sub-nest pip")
  local far = G.cur.geo.r + W.BTN / 2 + 18
  mouse(Z, rx + sin(cheerBtn.angle) * far, ry + cos(cheerBtn.angle) * far)
  tick(Z, 0.3)
  check(G.sub ~= nil and G.sub.isTalk == true, "flicking past Cheer & Wit opens its 2nd-level bubble")
  local subGrats
  for _, sb in ipairs(G.subButtons) do
    if sb.item and sb.item.sit and sb.item.sit.key == "grats" and sb.p > 0 then subGrats = sb end
  end
  check(subGrats ~= nil, "Grats sits inside Cheer & Wit")
  mouse(Z, G.sub.rx + sin(subGrats.angle) * G.sub.geo.r, G.sub.ry + cos(subGrats.angle) * G.sub.geo.r)
  tick(Z, 0.1)
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "grats", n) ~= nil and #(Z.casts or {}) == casts, "bucketed Talk flick -> Grats speaks, casts nothing")
  tick(Z, 0.4)
  -- Switch to flat Talk mode for full flat/2-ring Talk coverage below
  T.setBuckets(false)
end

-- -------------------------------------- hold T, flick Talk, then Grats --
do
  local talk = flickTo(Z, "talk")
  check(G.isOpen() and G.cur.layout == "bubble", "past Talk: its bubble opens")
  tick(Z, 0.3)
  local keys = {}
  for _, rb in ipairs(out(Z)) do keys[#keys + 1] = rb.item.sit.key end
  local TALK_MAGE_2RING = "yes,laugh,no,hello,thanks,yw,sorry,grats,wish,victory,group,taunt,fight,death,bye,welcome,recruit,mage,allgood,cheers,rest,onward,lore,comfort,joke,setting,vibe"
  check(table.concat(keys, ",") == TALK_MAGE_2RING, "the twelve in 2-ring compass order: " .. table.concat(keys, ","))
  for _, o in ipairs(slices(Z)) do
    if o ~= talk then check(abs(o:GetAlpha() - W.BACK_ALPHA) < 0.005, o.sit.label .. " well back") end
  end
  clearOfPie(Z, "Talk's bubble")
  check(G.cur.geo and G.cur.geo.twoRing and out(Z)[1].item.sit.key == "yes" and angleOff(out(Z)[1].angle, 0) < 1e-6 and out(Z)[4].item.sit.key == "hello" and angleOff(out(Z)[4].angle, 3 * pi / 2) < 1e-6,
    "2-ring Talk places Hello at West (270 deg) on inner ring")
  check(out(Z)[5].item.sit.key == "thanks" and out(Z)[5].angle == 0,
    "2-ring Talk outer ring starts North-fixed at 12:00 (Thanks)")
  local trx, try_ = G.ringCentre()
  mouse(Z, trx + 3, try_ - 2)
  tick(Z, 0.1)
  for _, rb in ipairs(out(Z)) do check(not rb.hover, "in its middle dead zone nothing is picked (" .. rb.item.label .. ")") end
  local grats = ringFor(Z, "grats")
  check(grats.item.icon == R.ICON_DIR .. R.ICONS.grats, "Grats wears its own picture in the bubble")
  toward(Z, grats, G.cur.geo.outerR)
  check(grats.hover and G.bub.centerLabel and G.bub.centerLabel:GetText() == "Grats" and G.bub.centerHud:GetAlpha() > 0.9,
    "toward Grats: picked, live center label showing Grats")
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(#(Z.casts or {}) == casts, "a line only: nothing cast")
  check(sentLine(Z, "grats", n), "let go: a Grats line goes")
  check(not W.shown() and not G.isOpen(), "and the pie closes")
  tick(Z, 0.4)
  -- every one of them by flick
  for _, key in ipairs({ "hello", "taunt", "mage", "victory" }) do
    flickTo(Z, "talk")
    tick(Z, 0.2)
    local rb = ringFor(Z, key)
    toward(Z, rb, rb.ringIdx == 1 and G.cur.geo.innerR or G.cur.geo.outerR)
    n = #(Z.said or {})
    FakeGame.keyUp(Z, "T")
    check(sentLine(Z, key, n), key .. ": its line")
    tick(Z, 0.4)
  end
  -- Shift as held at the release: the other way (Group in a party: /say); Alt: the action alone
  Z.ns.rp.setChatWay("group")
  Z.env.IsInGroup = function() return true end
  flickTo(Z, "talk")
  tick(Z, 0.2)
  toward(Z, ringFor(Z, "hello"), G.cur.geo.innerR)
  n = #(Z.said or {})
  Z.shift = true
  FakeGame.keyUp(Z, "T")
  Z.shift = false
  check(sentLine(Z, "hello", n, "SAY") and Z.said[#Z.said].chatType ~= "PARTY", "Shift: where you stand")
  tick(Z, 0.4)
  -- Say in a party: Shift held at the release inverts to PARTY
  Z.ns.rp.setChatWay("say")
  flickTo(Z, "talk")
  tick(Z, 0.2)
  toward(Z, ringFor(Z, "hello"), G.cur.geo.innerR)
  n = #(Z.said or {})
  Z.shift = true
  FakeGame.keyUp(Z, "T")
  Z.shift = false
  check(sentLine(Z, "hello", n, "PARTY"), "Say in a party, Talk flick + Shift: PARTY")
  tick(Z, 0.4)
  Z.ns.rp.setChatWay("say")
  Z.env.IsInGroup = nil
  -- let go on Talk (short of its gate): Smart Context speaks (RpContextSmart.lua) and the pie closes; right-click opens
  -- RP Voice Settings + Talk Pie Toggles (filter="talk")
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  local tb = sliceFor(Z, "talk")
  mouse(Z, CX + tb.spot.x * 0.4, CY + tb.spot.y * 0.4)
  tick(Z, 0.1)
  mouse(Z, CX + tb.spot.x * 0.65, CY + tb.spot.y * 0.65)
  tick(Z, 0.2)
  check(tb.hover and tb.label:GetAlpha() > 0.9 and not G.isOpen(), "toward Talk, short of it: picked, no bubble yet")
  local smart = Z.ns.rpContextSmart.saidN
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  check(not W.shown() and not G.isOpen(), "let go on Talk: pie closes cleanly")
  check(smartWent(Z, smart), "let go on Talk: one Smart Context line, no settings")
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  mouse(Z, centre(Z, sliceFor(Z, "talk")))
  local nBefore = #(Z.said or {})
  FakeGame.mouseClick(Z, "RightButton")
  tick(Z, 0.4)
  check(not W.shown() and #(Z.said or {}) == nBefore, "right-click Talk: pie closes, nothing said")
  check(rp.edit and rp.edit.frame and rp.edit.frame:IsShown(), "right-click Talk: opens RP Voice Settings editor")
  check(Z.ns.rpSpells and Z.ns.rpSpells.frame and Z.ns.rpSpells.frame:IsShown()
    and Z.ns.rpSpells.filter == "talk" and Z.ns.rpSpells.beside == rp.edit.frame,
    "right-click Talk: docks RP Spells beside Editor pre-filtered to Talk")
  rp.edit.frame:Hide()
  check(not Z.ns.rpSpells.frame:IsShown(), "hiding Editor closes docked Talk pie toggles panel")

  -- image-44.png fix: hold T -> Talk bubble opens (even with Flight at 6 o'clock!) -> cursor back on Talk slice ->
  -- let go of T: NEVER fires 6-o'clock Flight / UNKNOWN(); Smart Context speaks and the pie closes!
  do
    local KALIMDOR = {
      map = 1414, size = { 36800, 24533 },
      nodes = {
        { name = "Orgrimmar, Durotar", x = 0.587, y = 0.385, type = "CURRENT" },
        { name = "Crossroads, The Barrens", x = 0.522, y = 0.507, type = "REACHABLE" },
      },
      routes = { [2] = { 1, 2 } },
    }
    local F = mk("Flight VoiceMenu", "MAGE", MAGE, { taxi = KALIMDOR })
    FakeGame.openTaxi(F)
    check(FakeGame.takeTaxi(F, 2) == 2, "took flight path so Flight sits at 6 o'clock in Talk")
    local FW, FG = F.ns.rpWheel, F.ns.rpPieRing
    local talkSlice = flickTo(F, "talk")
    check(FG.isOpen(), "Talk bubble opened via gate")
    -- Move cursor right onto the Level-0 Talk speech-bubble slice
    local sx, sy = centre(F, talkSlice)
    mouse(F, sx, sy)
    tick(F, 0.15)
    for _, rb in ipairs(out(F)) do
      check(not rb.hover, "hovering Talk slice with Talk bubble open does NOT highlight " .. tostring(rb.item and rb.item.label))
    end
    check(FW.hoverPill and FW.hoverPill:IsShown() and FW.hoverPill.text:GetText() == "Talk",
      "hovering Talk slice with Talk bubble open shows 'Talk' hover pill")
    local chatBefore, smartBefore = #(F.chat or {}), F.ns.rpContextSmart.saidN
    local saidBefore
    FakeGame.keyUp(F, "T")
    tick(F, 0.35)
    check(smartWent(F, smartBefore), "releasing T on Talk slice with bubble open: one Smart Context line, no settings, and not the 6-o'clock item")
    for i = chatBefore + 1, #(F.chat or {}) do
      check(not tostring(F.chat[i]):find("UNKNOWN", 1, true), "zero UNKNOWN() error printed: " .. tostring(F.chat[i]))
    end
    check(not FW.shown() and not FG.isOpen(), "pie closes after releasing T on Talk slice")

    -- Tooltip on Talk slice: what a click speaks to now, and how to get at the rest
    mouse(F, CX, CY)
    FakeGame.keyDown(F, "T")
    FakeGame.keyUp(F, "T")
    tick(F, 0.35)
    local ts = sliceFor(F, "talk")
    ts._scripts.OnEnter(ts)
    local tipText = table.concat(F.env.GameTooltip._lines or {}, "\n")
    check(tostring(F.env.GameTooltip._text):find("Smart Context: ", 1, true) == 1
      and tipText:find("Click or quick flick North: fire Smart Context", 1, true) ~= nil
      and tipText:find("Right-click: Voice Settings", 1, true) ~= nil,
      "Talk slice tooltip describes Smart Context, Talk lines + Voice settings: " .. tipText)
    ts._scripts.OnLeave(ts)
    FW.close(true)
    tick(F, 0.3)

    -- Flicking cleanly INTO Talk bubble onto 6-o'clock Flight STILL speaks a Flight line!
    flickTo(F, "talk")
    tick(F, 0.2)
    local flightRb = ringFor(F, "flight")
    mouse(F, centre(F, flightRb))
    tick(F, 0.1)
    saidBefore = #(F.said or {})
    FakeGame.keyUp(F, "T")
    check(#(F.said or {}) > saidBefore, "releasing on 6-o'clock Flight button inside Talk bubble STILL speaks Flight line")
    tick(F, 0.35)
    FakeGame.land(F)
    check(#F.blocked == 0 and #FakeGame.tainted(F) == 0, "Flight VoiceMenu: zero taint / blocked")
  end
end

-- --------------------------------------------- tap: hover Talk, click Grats --
do
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  local talk = sliceFor(Z, "talk")
  hover(Z, talk)
  tick(Z, 0.4)
  check(G.isOpen() and G.cur.mode == "tap" and #out(Z) == 27, "the mouse on Talk: its twenty-seven, to click")
  clearOfPie(Z, "Talk to click")
  -- a click in the bubble between them keeps the pie
  local rx, ry = G.ringCentre()
  mouse(Z, rx, ry)
  check(W.mouseOver(), "the mouse in the bubble is on the pie's own")
  local grats = ringFor(Z, "grats")
  mouse(Z, centre(Z, grats))
  check(FakeGame.clickTarget(Z) == grats, "the click lands on Grats itself (no secure button: it only speaks)")
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.mouseClick(Z)
  check(sentLine(Z, "grats", n) and #(Z.casts or {}) == casts, "a click on Grats: its line, nothing cast")
  check(not W.shown(), "the pie closes")
  tick(Z, 0.4)
  -- right-click: its lines to pick from
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  hover(Z, sliceFor(Z, "talk"))
  tick(Z, 0.4)
  local thanks = ringFor(Z, "thanks")
  mouse(Z, centre(Z, thanks))
  FakeGame.mouseClick(Z, "RightButton")
  check(rp.menu and rp.menu:IsShown(), "right-click Thanks: its lines to pick from")
  rp.menu:Hide()
  W.close(true)
  tick(Z, 0.4)
end

-- ------------------------------------------------- the icon's wheel: Talk too --
do
  rp.showIcon(true)
  W.place()
  local icon = W.icon
  FakeGame.click(Z, icon)
  tick(Z, 0.4)
  check(W.shown() and keysOf(W.list) == "talk,water,conjure,portal,teleport,intellect,slowfall,armor,hearthstone", "the icon's wheel: Talk and the spells: " .. keysOf(W.list))
  local talk = sliceFor(Z, "talk")
  hover(Z, talk)
  tick(Z, 0.4)
  check(G.isOpen() and #out(Z) == 27, "the mouse on Talk: its bubble")
  local bye = ringFor(Z, "bye")
  mouse(Z, centre(Z, bye))
  local n = #(Z.said or {})
  FakeGame.mouseClick(Z)
  check(sentLine(Z, "bye", n), "click Bye: its line")
  tick(Z, 0.4)
  rp.showIcon(false)
end

-- --------------------------------------- Portal stays on the pie and casts --
do
  flickTo(Z, "portal")
  tick(Z, 0.2)
  toward(Z, ringFor(Z, "orgrimmar"), 70)
  local casts = #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts + 1 and lastCast(Z).spell == "Portal: Orgrimmar", "Portal, then Orgrimmar: it casts")
  tick(Z, 0.4)
  -- Water: a slice of its own, cast by the key's release
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  local water = sliceFor(Z, "water")
  mouse(Z, CX + water.spot.x, CY + water.spot.y)
  tick(Z, 0.1)
  casts = #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts + 1 and lastCast(Z).spell == "Conjure Water", "Water: Conjure Water")
  tick(Z, 0.4)
end

-- ------------------------------------------------------------- in a fight --
do
  FakeGame.enterCombat(Z)
  flickTo(Z, "talk", CX, 300)
  check(G.isOpen() and G.cur.layout == "bubble", "in a fight: past Talk, its bubble opens")
  tick(Z, 0.2)
  toward(Z, ringFor(Z, "grats"), G.cur.geo.outerR)
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(FakeGame.combatNoted(Z, n) and #Z.casts == casts, "in a fight: Grats gets the one note, nothing cast")
  tick(Z, 0.4)
  -- Portal in the same fight: the game's own /cast from the key
  flickTo(Z, "portal")
  toward(Z, ringFor(Z, "thunderbluff"), 70)
  FakeGame.keyUp(Z, "T")
  check(lastCast(Z).spell == "Portal: Thunder Bluff", "in a fight: Portal, Thunder Bluff casts")
  tick(Z, 0.4)
  -- near the top in combat: held release on Talk speaks Smart Context cleanly;
  -- tap T -> hover Talk opens Talk's bubble whole on the screen to click Hello!
  mouse(Z, CX, 720)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  local talk = sliceFor(Z, "talk")
  mouse(Z, CX + talk.spot.x * 0.6, 720 + talk.spot.y * 0.6)
  tick(Z, 1 / 60)
  mouse(Z, CX + talk.spot.x * 1.3, 720 + talk.spot.y * 1.3)
  tick(Z, 0.25)
  check(not G.isOpen(), "in a fight near the top: no bubble off the screen")
  local smart = Z.ns.rpContextSmart.saidN
  n = #(Z.said or {})
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  check(FakeGame.combatNoted(Z, n) and smartWent(Z, smart - 1), "in a fight, held release on Talk: Smart Context's note, no settings")
  mouse(Z, CX, 720)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  hover(Z, sliceFor(Z, "talk"))
  tick(Z, 0.4)
  check(W.shown() and G.isOpen() and G.cur.mode == "tap", "in a fight near top, tap then hover Talk opens its bubble to click")
  clearOfPie(Z, "in a fight, near the top")
  local hello = ringFor(Z, "hello")
  mouse(Z, centre(Z, hello))
  n = #(Z.said or {})
  FakeGame.mouseClick(Z)
  check(FakeGame.combatNoted(Z, n) and not W.shown(), "in a fight, a click on Hello: the one note, and the pie closes")
  tick(Z, 0.4)
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
  FakeGame.leaveCombat(Z)
  run(1)
end

-- ------------------------------------- a ring for nested choices: Talk too --
do
  G.setLayout("ring")
  flickTo(Z, "talk")
  check(G.isOpen() and G.cur.layout == "ring", "Ring: Talk's twelve round it")
  tick(Z, 0.3)
  toward(Z, ringFor(Z, "victory"), 140)
  local n = #(Z.said or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "victory", n), "Ring: toward Victory, its line")
  tick(Z, 0.4)
  G.setLayout("bubble")
  T.setBuckets(true)
end

-- ---------------------------------- the switch: the editor, in place, per character --
do
  local E = mk("Ezra Fresh", "MAGE", MAGE, { sets = { { id = 1, name = "Raid", icon = 134952, items = {} },
    { id = 2, name = "Fire", icon = 135812, items = {} } } })
  local EW, EG, Erp, ET = E.ns.rpWheel, E.ns.rpPieRing, E.ns.rp, E.ns.rpPieTalk
  Erp.openEditor()
  local box = Erp.edit and Erp.edit.talk
  check(box and box.label and box.label:GetText() == "Talk in one bubble", "the editor has Talk in one bubble")
  check(box:GetChecked(), "on for a fresh character")
  -- with the pie open: off, and the pie is flat at once (the lines back on it); on, and Talk again
  mouse(E, CX, CY)
  FakeGame.keyDown(E, "T")
  FakeGame.keyUp(E, "T")
  tick(E, 0.4)
  check(keysOf(EW.list) == "talk,water,conjure,portal,teleport,intellect,slowfall,armor,hearthstone,sets", "open: Talk, the spells, Sets: " .. keysOf(EW.list))
  FakeGame.click(E, box)
  check(Erp.charDB().rpTalk == false and not ET.on(), "off: kept for this character")
  tick(E, 0.4)
  check(EW.shown() and keysOf(EW.list) == "mage,hello,bye,thanks,yw,sorry,allgood,laugh,yes,no,water,conjure,portal,teleport,intellect,slowfall,armor,"
    .. "group,fight,victory,cheers,grats,wish,rest,onward,lore,comfort,joke,death,welcome,recruit,taunt,setting,vibe,hearthstone,sets", "in place: the flat pie, as before: " .. keysOf(EW.list))
  check(#slices(E) == 36, "every slice out: " .. #slices(E))
  local frames = #E.frames -- the flat pie's slices made once: switching back and forth makes no more
  -- flat: a flick toward Grats says it, as before
  EW.close(true)
  tick(E, 0.3)
  mouse(E, CX, CY)
  FakeGame.keyDown(E, "T")
  tick(E, 0.3)
  local g = sliceFor(E, "grats")
  mouse(E, CX + g.spot.x, CY + g.spot.y)
  tick(E, 0.1)
  local n = #(E.said or {})
  FakeGame.keyUp(E, "T")
  check(sentLine(E, "grats", n), "off: Grats straight from the pie")
  tick(E, 0.4)
  -- on again with the pie open: it goes back to Talk in place
  mouse(E, CX, CY)
  FakeGame.keyDown(E, "T")
  FakeGame.keyUp(E, "T")
  tick(E, 0.4)
  FakeGame.click(E, box)
  check(Erp.charDB().rpTalk == nil and ET.on(), "on again")
  tick(E, 0.4)
  check(EW.shown() and keysOf(EW.list) == "talk,water,conjure,portal,teleport,intellect,slowfall,armor,hearthstone,sets", "in place: Talk again: " .. keysOf(EW.list))
  FakeGame.click(E, box)
  tick(E, 0.4)
  FakeGame.click(E, box)
  tick(E, 0.4)
  check(ET.on() and keysOf(EW.list) == "talk,water,conjure,portal,teleport,intellect,slowfall,armor,hearthstone,sets", "off and on again in place")
  check(#E.frames == frames, "no second pie made: " .. (#E.frames - frames) .. " frames")
  EW.close(true)
  tick(E, 0.3)
  -- the held key takes it at once: flick Talk -> Cheer & Wit -> Grats (bucketed), and flat mode too
  flickTo(E, "talk")
  tick(E, 0.3)
  check(EG.isOpen() and EG.cur.geo and not EG.cur.geo.twoRing, "the next flick: bucketed Talk bubble")
  local erx, ery = EG.ringCentre()
  mouse(E, erx, ery)
  tick(E, 0.05)
  local eCheer
  for _, rb in ipairs(out(E)) do
    if rb.item and rb.item.isTalkBucket and rb.item.bucketKey == "cheer" then eCheer = rb end
  end
  check(eCheer ~= nil, "Cheer & Wit bucket present after toggling Talk back on")
  local eFar = EG.cur.geo.r + EW.BTN / 2 + 18
  mouse(E, erx + sin(eCheer.angle) * eFar, ery + cos(eCheer.angle) * eFar)
  tick(E, 0.3)
  local eGrats
  for _, sb in ipairs(EG.subButtons) do
    if sb.item and sb.item.sit and sb.item.sit.key == "grats" and sb.p > 0 then eGrats = sb end
  end
  check(EG.sub ~= nil and eGrats ~= nil, "Cheer & Wit opens Grats")
  mouse(E, EG.sub.rx + sin(eGrats.angle) * EG.sub.geo.r, EG.sub.ry + cos(eGrats.angle) * EG.sub.geo.r)
  tick(E, 0.1)
  n = #(E.said or {})
  FakeGame.keyUp(E, "T")
  check(sentLine(E, "grats", n), "and Grats goes (bucketed)")
  tick(E, 0.4)
  -- flat Talk mode works identically
  ET.setBuckets(false)
  flickTo(E, "talk")
  tick(E, 0.3)
  check(EG.isOpen() and #out(E) == 27, "flat Talk mode: 27-item Talk bubble")
  toward(E, ringFor(E, "grats"), EG.cur.geo.outerR)
  n = #(E.said or {})
  FakeGame.keyUp(E, "T")
  check(sentLine(E, "grats", n), "and Grats goes (flat)")
  tick(E, 0.4)
  ET.setBuckets(true)
  -- in a fight the switch waits for its end, the pie as the fight began
  FakeGame.enterCombat(E)
  FakeGame.click(E, box)
  check(Erp.charDB().rpTalk == false, "a pick in a fight is kept")
  flickTo(E, "talk", CX, 400)
  check(EG.isOpen(), "in a fight the pie stays as it began: Talk")
  FakeGame.keyUp(E, "T")
  tick(E, 0.4)
  FakeGame.leaveCombat(E)
  run(1)
  mouse(E, CX, CY)
  FakeGame.keyDown(E, "T")
  tick(E, 0.3)
  check(keysOf(EW.list):find("^mage,hello"), "the fight over: flat")
  FakeGame.keyUp(E, "T")
  tick(E, 0.4)
  Erp.edit.frame:Hide()
  check(#E.blocked == 0 and #FakeGame.tainted(E) == 0, "nothing blocked, nothing of the game's touched")
  -- kept per character: one with it off logs in flat
  local Y = mk("Yazz Flat", "MAGE", MAGE, { charDB = { rpVoice = { voice = "jovial" }, rpTalk = false } })
  check(not Y.ns.rpPieTalk.on() and Y.ns.rpWheel.items(true)[1].key == "mage", "a character with it off: flat at login")
end

check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
check(#FakeGame.tainted(Z) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(Z), "; "))
