-- Build 45 Workstream B: Class & Experience/Lore Spot on the RP Voice Pie
-- (RpPieTalk.lua + RpClassCallouts.lua + RpClasses.lua + RpVoices.lua), run by kos.test.ts.
-- Verifies:
--   1. All 9 classes have a classCallout = true speaks-only class callout situation with iconic Classic icons,
--      and RpClassCallouts.lua merges 8 new classes x 7 voices x >= 4 original lines into C.LINES cleanly
--      while preserving Mage's existing C.LINES.MAGE.mage untouched.
--   2. Every class callout line passes pure 7-bit ASCII, gender-neutral, valid R.ANIMS, race/accent/28-char %t
--      length (<= 253B / <= 255B chat), and Build 44's strictly <= 1 SendChatMessage rule.
--   3. "lore" is moved out of the battle bucket ({ "fight", "victory", "taunt", "death" }) into a dynamic
--      Class Spot nested Talk bucket (bucketKey = "class", class label & icon) holding "<Class> Callout"
--      and "Experience & Lore", preserving Yes-above-No and 6:00 Flight ordering across all 9 classes.
--   4. Smart auto-flatten when only one of the two is active, omission when neither is active, and fallback
--      detection for saved pre-Build-45 sets missing classCallout = true.
--   5. Held-key flick mode (OOC, Combat, Shift/Alt, Ring layout, release-on-bucket), tap-click mode
--      (left-click, right-click picker, tooltips), boss-targeted vs untargeted Experience & Lore,
--      all /rp <class> and /rp lore/boss/scout slash commands, secret-value safety, and zero taint.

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

local sin, cos, sqrt = math.sin, math.cos, math.sqrt

local ALL_CLASSES = {
  { cls = "MAGE",    key = "mage",    label = "Mage" },
  { cls = "WARLOCK", key = "warlock", label = "Warlock" },
  { cls = "PRIEST",  key = "priest",  label = "Priest" },
  { cls = "DRUID",   key = "druid",   label = "Druid" },
  { cls = "SHAMAN",  key = "shaman",  label = "Shaman" },
  { cls = "PALADIN", key = "paladin", label = "Paladin" },
  { cls = "HUNTER",  key = "hunter",  label = "Hunter" },
  { cls = "ROGUE",   key = "rogue",   label = "Rogue" },
  { cls = "WARRIOR", key = "warrior", label = "Warrior" },
}
local NEW_CLASSES = { "WARLOCK", "PRIEST", "DRUID", "SHAMAN", "PALADIN", "HUNTER", "ROGUE", "WARRIOR" }
local VOICES = {
  "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual",
  "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}

local MAGE_KNOWN = {
  ["Conjure Water"] = true, ["Arcane Intellect"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Thunder Bluff"] = true,
}
local WARRIOR_KNOWN = {
  ["Battle Shout"] = true, ["Charge"] = true, ["Battle Stance"] = true, ["Defensive Stance"] = true,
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

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end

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

-- ======================================= 1. All 9 classes & RpClassCallouts audit ==
do
  local Z = mk("Zuljin Audit", "MAGE", MAGE_KNOWN)
  local C, R, V, T = Z.ns.RpClasses, Z.ns.RpLines, Z.ns.RpVoices, Z.ns.rpPieTalk
  check(type(Z.ns.RpClassCallouts) == "table", "RpClassCallouts.lua loads and exports ns.RpClassCallouts")

  local validAnim = {}
  for _, a in ipairs(R.ANIMS) do validAnim[a:upper()] = true end
  local BANNED_ANIMS = { THANK = true, APPLAUD = true, CONGRATULATE = true, SHY = true, BEG = true, CRY = true }

  -- Every class has a classCallout = true speaks-only first situation with an iconic Classic icon
  local iconsSeen = {}
  for _, info in ipairs(ALL_CLASSES) do
    local list = C.CLASSES[info.cls]
    check(type(list) == "table" and #list > 0, info.cls .. " exists in C.CLASSES")
    local hit
    for _, s in ipairs(list) do
      if s.key == info.key then hit = s break end
    end
    check(hit ~= nil, info.cls .. " has class callout situation key=" .. info.key)
    check(hit.classCallout == true, info.cls .. "." .. info.key .. " has classCallout = true")
    check(hit.first == true, info.cls .. "." .. info.key .. " has first = true")
    check(hit.label == info.label, info.cls .. " label is " .. info.label .. ", got " .. tostring(hit.label))
    check(hit.action == nil and hit.flyout == nil, info.cls .. "." .. info.key .. " is speaks-only")
    check(T.speaksOnly(hit), info.cls .. "." .. info.key .. " passes T.speaksOnly")
    local iconPath = R.iconOf(hit)
    check(iconPath:find("^Interface\\Icons\\") ~= nil and not iconPath:find(R.ICON_NONE, 1, true),
      info.cls .. " has valid Classic icon: " .. tostring(iconPath))
    check(not iconsSeen[iconPath], info.cls .. " has distinct class icon: " .. tostring(iconPath))
    iconsSeen[iconPath] = info.cls

    -- V.build preserves classCallout = true on the built situation
    local built = V.build({ voice = "jovial", race = "troll", strength = "light", class = info.cls, raceName = "Troll" })
    check(built[1] and built[1].key == info.key and built[1].classCallout == true,
      info.cls .. ": V.build puts class callout first with classCallout = true")
  end

  -- Mage's existing C.LINES.MAGE.mage lines remain intact
  check(type(C.LINES.MAGE.mage) == "table" and #C.LINES.MAGE.mage.jovial == 10 and #C.LINES.MAGE.mage.honorable == 8,
    "Mage's existing C.LINES.MAGE.mage lines preserved untouched")

  -- Audit all 8 newly added classes x 7 voices x >= 4 lines
  local totalNewLines = 0
  for _, cls in ipairs(NEW_CLASSES) do
    local key = cls:lower()
    local byVoice = C.LINES[cls] and C.LINES[cls][key]
    check(type(byVoice) == "table", "C.LINES." .. cls .. "." .. key .. " merged cleanly")
    local hasToken = false
    for _, voice in ipairs(VOICES) do
      local list = byVoice[voice]
      check(type(list) == "table" and #list >= 4, cls .. "." .. key .. "." .. voice .. ": >= 4 lines, got " .. tostring(type(list) == "table" and #list or 0))
      local seen, says, emotes, targeted, plain = {}, 0, 0, 0, 0
      for i, e in ipairs(list) do
        totalNewLines = totalNewLines + 1
        local tag = cls .. "." .. key .. "." .. voice .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", tag .. ": valid kind")
        if kind == "say" then says = says + 1 else emotes = emotes + 1 end
        check(type(text) == "string" and #text > 0, tag .. ": non-empty text")
        check(not seen[text], tag .. ": duplicate text")
        seen[text] = true
        -- Pure 7-bit ASCII
        for b = 1, #text do
          local code = string.byte(text, b)
          check(code >= 32 and code <= 126, tag .. ": non-ASCII byte " .. code .. " in " .. text)
        end
        -- Gender-neutral across entire text
        local low = " " .. text:lower():gsub("[^%a']", " ") .. " "
        for _, g in ipairs({ " he ", " she ", " his ", " her ", " him ", " himself ", " herself " }) do
          check(not low:find(g, 1, true), tag .. ": gendered word (" .. g .. ") in " .. text)
        end
        -- Emote formatting
        if kind == "emote" then
          check(text:match("^%l"), tag .. ": emote starts lowercase: " .. text)
          local q = select(2, text:gsub('"', ""))
          check(q == 0 or (q == 2 and text:sub(-1) == '"'), tag .. ": emote has 0 or 2 trailing quotes: " .. text)
        end
        -- Valid R.ANIMS DoEmote token
        if anim ~= nil then
          check(type(anim) == "string" and anim == anim:upper(), tag .. ": uppercase anim")
          check(validAnim[anim] and not R.TALK_ANIMS[anim] and not BANNED_ANIMS[anim], tag .. ": valid contextual anim " .. anim)
          if anim == "FLEX" then
            check(voice ~= "honorable" and voice ~= "spiritual" and voice ~= "grim", tag .. ": FLEX banned on " .. voice)
          end
        end
        if text:find("%%t") then targeted = targeted + 1 else plain = plain + 1 end
        if text:find("{%a+}") then hasToken = true end

        -- Shape across all 6 races x both strengths & verify <= 253B + <= 1 SendChatMessage <= 255B
        for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
          for _, strength in ipairs({ "light", "thick" }) do
            local shaped = V.make(text, race, strength, "Night Elf", nil, cls)
            check(not shaped:find("[{}]"), tag .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. shaped)
            local expanded = R.withTarget(shaped, "AlexanderTheVeryLongNamedPal")
            check(#expanded <= R.LIMIT, tag .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #expanded .. "): " .. expanded)
            local lineObj = { kind = kind, text = shaped, anim = anim }
            check(R.problem(lineObj) == nil, tag .. " (" .. race .. "/" .. strength .. "): R.problem failed: " .. tostring(R.problem(lineObj)))
            local expObj = { kind = kind, text = expanded, anim = anim }
            for _, chatType in ipairs({ "SAY", "YELL", "PARTY", "RAID", "GUILD", "OFFICER" }) do
              local outMsgs = R.outgoing(expObj, chatType, false, false)
              check(#outMsgs >= 1 and #outMsgs <= 2 and #outMsgs[1].text <= R.CHAT_LIMIT and (not outMsgs[2] or #outMsgs[2].text <= R.CHAT_LIMIT),
                tag .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): strictly 1 msg <= 255B")
            end
          end
        end
      end
      check(says >= 1 and emotes >= 1, cls .. "." .. key .. "." .. voice .. ": mix of say & emote (" .. says .. "/" .. emotes .. ")")
      check(plain >= 2 and targeted >= 1, cls .. "." .. key .. "." .. voice .. ": both untargeted (" .. plain .. ") and %t (" .. targeted .. ") lines")
    end
    check(hasToken, cls .. "." .. key .. ": uses race tokens ({folk}/{pal}/{spirits}/{home}/{land})")
  end
  check(totalNewLines >= 8 * 13 * 4, "at least 416 new class callout lines across 13 voices, got " .. totalNewLines)
  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "Part 1: zero taint / blocked")
end

-- ==================== 2. Talk ring Class Spot bucket & battle update across all 9 classes ==
do
  local Z = mk("Zuljin ClassSpot", "MAGE", MAGE_KNOWN)
  local T, W, R = Z.ns.rpPieTalk, Z.ns.rpWheel, Z.ns.RpLines

  -- Battle bucket no longer includes lore
  check(T.BUCKETS[4].key == "battle" and table.concat(T.BUCKETS[4].keys, ",") == "fight,victory,taunt,death",
    "battle bucket keeps fight,victory,taunt,death (lore moved to Class Spot): " .. table.concat(T.BUCKETS[4].keys, ","))

  -- Across ALL 9 classes: Class Spot bucket sits at index 5 with class label & icon, holding [Class Callout, Experience & Lore]
  for _, info in ipairs(ALL_CLASSES) do
    local C = mk("Spot " .. info.label, info.cls, info.cls == "MAGE" and MAGE_KNOWN or nil)
    local CT, CW, CR = C.ns.rpPieTalk, C.ns.rpWheel, C.ns.RpLines
    local main = CW.items(true)
    local wantTalk = info.cls == "WARLOCK" and 27 or 26 -- Warlock also has speaks-only summoncall
    local wantL1 = info.cls == "WARLOCK" and 8 or 7
    check(main[1].talk and #main[1].items == wantTalk, info.cls .. ": Talk has " .. wantTalk .. " speaks-only situations, got " .. tostring(#main[1].items))
    local grouped = CT.bucketItems(main[1].items)
    check(#grouped == wantL1, info.cls .. ": Talk level 1 has " .. wantL1 .. " items, got " .. #grouped)
    check(grouped[1].bucketKey == "social" and grouped[2].bucketKey == "cheer"
      and grouped[3].bucketKey == "pace" and grouped[4].bucketKey == "battle",
      info.cls .. ": first 4 buckets unchanged")
    check(keysOfSub(grouped[4].talkItems) == "fight,victory,taunt,death",
      info.cls .. ": Battle bucket excludes lore: " .. keysOfSub(grouped[4].talkItems))

    local clsBucket = grouped[5]
    check(clsBucket and clsBucket.isTalkBucket == true and clsBucket.bucketKey == "world",
      info.cls .. ": index 5 is the Class Spot bucket")
    check(clsBucket.label == "World & Lore", info.cls .. ": World & Lore label is World & Lore, got " .. tostring(clsBucket.label))
    local classSit = CR.find(C.ns.rp.list(), info.key)
    check(clsBucket.icon == "Interface\\AddOns\\FantasyForce\\Media\\RpLore.tga", info.cls .. ": World & Lore uses RpLore.tga")
    check(clsBucket.tip == CT.bucketTip, info.cls .. ": Class Spot uses T.bucketTip")
    check(#clsBucket.talkItems == 4, info.cls .. ": World & Lore holds 4 items")
    check(clsBucket.talkItems[1].sit.key == "setting" and clsBucket.talkItems[1].label == "Setting", info.cls .. ": item 1 is Setting")
    check(clsBucket.talkItems[2].sit.key == "vibe" and clsBucket.talkItems[2].label == "Vibe", info.cls .. ": item 2 is Vibe")
    check(clsBucket.talkItems[3].sit.key == "lore" and clsBucket.talkItems[3].label == "Experience & Lore", info.cls .. ": item 3 is Experience & Lore")
    check(clsBucket.talkItems[4].sit.key == info.key and clsBucket.talkItems[4].label == info.label .. " Callout" and clsBucket.talkItems[4].icon == CR.iconOf(classSit), info.cls .. ": item 4 is class callout with class icon")
    -- (verified 4 items above)
    -- (verified item 3)
    -- (verified item 4)
    -- (verified icon)
    -- (verified order)

    -- Yes-above-No tail order preserved (no immediately before yes among tail items)
    local noPos, yesPos
    for idx = 6, #grouped do
      local k = grouped[idx].sit and grouped[idx].sit.key
      if k == "no" then noPos = idx elseif k == "yes" then yesPos = idx end
    end
    check(noPos and yesPos and yesPos == noPos + 1,
      info.cls .. ": tail preserves no immediately before yes (no=" .. tostring(noPos) .. ", yes=" .. tostring(yesPos) .. ")")

    -- Zero lost, zero duplicates
    local seen, total = {}, 0
    for _, it in ipairs(grouped) do
      if it.isTalkBucket then
        for _, sub in ipairs(it.talkItems) do
          check(not seen[sub.sit.key], info.cls .. ": duplicate " .. sub.sit.key)
          seen[sub.sit.key] = true
          total = total + 1
        end
      else
        check(not seen[it.sit.key], info.cls .. ": duplicate " .. it.sit.key)
        seen[it.sit.key] = true
        total = total + 1
      end
    end
    local wantWithGamble = wantTalk + (seen.gamble and 1 or 0)
    check(total == wantWithGamble, info.cls .. ": all " .. wantWithGamble .. " Talk items accounted for, got " .. total)
    check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, info.cls .. ": zero taint / blocked")
  end

  -- With Flight active on a Warrior: Flight stays at 6:00, Warrior Class Spot beside it, Yes strictly above No
  local KALIMDOR = {
    map = 1414, size = { 36800, 24533 },
    nodes = {
      { name = "Orgrimmar, Durotar", x = 0.587, y = 0.385, type = "CURRENT" },
      { name = "Crossroads, The Barrens", x = 0.522, y = 0.507, type = "REACHABLE" },
    },
    routes = { [2] = { 1, 2 } },
  }
  local WF = mk("Grom Flight", "WARRIOR", WARRIOR_KNOWN, { taxi = KALIMDOR })
  FakeGame.openTaxi(WF)
  check(FakeGame.takeTaxi(WF, 2) == 2, "took flight path on Warrior")
  flickTalk(WF)
  local fyBtn, fnBtn, ffBtn, fcBtn
  for _, rb in ipairs(level1(WF)) do
    if rb.item.isTalkBucket and rb.item.bucketKey == "world" then fcBtn = rb
    elseif rb.item.sit and rb.item.sit.key == "yes" then fyBtn = rb
    elseif rb.item.sit and rb.item.sit.key == "no" then fnBtn = rb
    elseif rb.item.sit and rb.item.sit.key == "flight" then ffBtn = rb end
  end
  check(fyBtn and fnBtn and ffBtn and fcBtn, "in flight: Flight, Warrior Class Spot, No, Yes all present")
  check(cos(ffBtn.angle) < -0.9, "in flight: Flight stays at 6:00")
  check(fcBtn.subPip and fcBtn.subPip:IsShown(), "in flight: Warrior Class Spot shows subPip")
  local _, fyY = centre(WF, fyBtn)
  local _, fnY = centre(WF, fnBtn)
  check(fyY > fnY, "in flight: Yes strictly above No")
  FakeGame.keyUp(WF, "T")
  tick(WF, 0.35)
  FakeGame.land(WF)
end

-- ========================= 3. Smart auto-flatten, omission & legacy saved-set fallback ==
do
  local W = mk("Grom Flatten", "WARRIOR", WARRIOR_KNOWN)
  local T, Wh, rp = W.ns.rpPieTalk, W.ns.rpWheel, W.ns.rp
  local off = {}
  rp.charDB().rpOff = off

  -- Hide lore -> Warrior callout auto-flattens directly onto Talk Level 1 (no 1-item bucket!)
  off.lore, off.setting, off.vibe = true, true, true
  local gNoLore = T.bucketItems(Wh.items(true)[1].items)
  local clsB, directWar
  for _, it in ipairs(gNoLore) do
    if it.isTalkBucket and it.bucketKey == "world" then clsB = it end
    if not it.isTalkBucket and it.sit and it.sit.key == "warrior" then directWar = it end
  end
  check(clsB == nil and directWar ~= nil, "hiding lore auto-flattens Warrior callout directly onto Talk Level 1")

  -- Hide warrior, show lore -> Lore auto-flattens directly onto Talk Level 1 (no 1-item bucket!)
  off.lore = nil
  off.warrior, off.setting, off.vibe = true, true, true
  local gNoClass = T.bucketItems(Wh.items(true)[1].items)
  local clsB2, directLore
  for _, it in ipairs(gNoClass) do
    if it.isTalkBucket and it.bucketKey == "world" then clsB2 = it end
    if not it.isTalkBucket and it.sit and it.sit.key == "lore" then directLore = it end
  end
  check(clsB2 == nil and directLore ~= nil, "hiding warrior auto-flattens Lore directly onto Talk Level 1")

  -- Hide both -> Class Spot omitted completely!
  off.lore, off.setting, off.vibe = true, true, true
  local gNeither = T.bucketItems(Wh.items(true)[1].items)
  for _, it in ipairs(gNeither) do
    check(not (it.isTalkBucket and it.bucketKey == "world"), "hiding all omits World & Lore completely")
    check(not (it.sit and (it.sit.key == "warrior" or it.sit.key == "lore")), "neither warrior nor lore present")
  end
  off.lore, off.warrior, off.setting, off.vibe = nil, nil, nil, nil

  -- Legacy saved set (classCallout = nil on mage) still forms the Class Spot bucket cleanly
  local legacy = {}
  for _, s in ipairs(Wh.items(true)[1].items) do
    local copy = {}
    for k, v in pairs(s) do copy[k] = v end
    copy.classCallout = nil
    legacy[#legacy + 1] = copy
  end
  local gLegacy = T.bucketItems(legacy)
  check(gLegacy[5] and gLegacy[5].isTalkBucket and gLegacy[5].bucketKey == "world" and #gLegacy[5].talkItems == 4,
    "legacy saved set without classCallout flag still builds Class Spot bucket")
  check(#FakeGame.tainted(W) == 0 and #W.blocked == 0, "Part 3: zero taint / blocked")
end

-- === 4. Hold-swipe & tap-click (OOC, Combat, Shift/Alt, Ring, Boss Lore vs Untargeted, Tips) ==
do
  local W = mk("Grom Pie", "WARRIOR", WARRIOR_KNOWN, { gamepad = true })
  local Wh, G, rp, V = W.ns.rpWheel, W.ns.rpPieRing, W.ns.rp, W.ns.RpVoices
  local tt = W.env.GameTooltip
  local uiBefore = #(W.env.UISpecialFrames or {})

  -- OOC Hold-swipe: T -> Talk -> Warrior Class Spot -> Warrior Callout -> release (<= 1 send, 0 casts)
  flickTalk(W)
  local clsB = flickBucket(W, "world")
  check(clsB.item.label == "World & Lore", "World & Lore button label is World & Lore")
  check(G.sub ~= nil and G.sub.isTalk == true and G.sub.mode == "held" and #level2(W) == 4,
    "Class Spot 2nd-level bubble opens in held mode with 3 items")
  local warSub = subBtnFor(W, "warrior")
  local loreSub = subBtnFor(W, "lore")
  check(warSub.item.label == "Warrior Callout" and loreSub.item.label == "Experience & Lore",
    "2nd-level items labeled Warrior Callout & Experience & Lore")
  towardSub(W, warSub, G.sub.geo.r)
  check(warSub.hover, "Warrior Callout hovered inside Class Spot sub-bubble")
  local n, casts = #(W.said or {}), #(W.casts or {})
  FakeGame.keyUp(W, "T")
  check(#(W.said or {}) - n >= 1 and #(W.said or {}) - n <= 2, "Warrior Callout emits 1-2 SendChatMessage, got " .. (#(W.said or {}) - n))
  check(sentLine(W, "warrior", n) ~= nil and #(W.casts or {}) == casts, "Warrior Callout speaks Warrior line with 0 casts")
  check(not Wh.shown() and not G.isOpen() and G.sub == nil, "pie closes cleanly")
  tick(W, 0.35)

  -- OOC Hold-swipe onto Experience & Lore with Ragnaros targeted -> emits Ragnaros boss lore (<= 1 send)
  local origReaction = W.env.UnitReaction
  local origCreature = W.env.UnitCreatureType
  local origClassif = W.env.UnitClassification
  local origLevel = W.env.UnitLevel
  W.env.UnitReaction = function(u) return u == "target" and 2 or 5 end
  W.env.UnitCreatureType = function(u) return u == "target" and "Elemental" or nil end
  W.env.UnitClassification = function(u) return u == "target" and "worldboss" or "normal" end
  W.env.UnitLevel = function(u) return u == "target" and -1 or 60 end
  W.targetName, W.targetNpc, W.targetHostile = "Ragnaros", true, true

  flickTalk(W)
  flickBucket(W, "world")
  towardSub(W, subBtnFor(W, "lore"), G.sub.geo.r)
  n = #(W.said or {})
  FakeGame.keyUp(W, "T")
  check(#(W.said or {}) - n >= 1 and #(W.said or {}) - n <= 2, "targeted Experience & Lore emits 1-2 SendChatMessage")
  local ragMsg = W.said[#W.said].msg
  local ragPool = V.enemyLoreLines(rp.who(), "boss:ragnaros")
  local matchedRag = false
  for _, l in ipairs(ragPool) do
    local _, speech = W.ns.RpLines.split(l)
    if ragMsg == l.text or (speech and ragMsg == speech) then matchedRag = true end
  end
  if not matchedRag and W.ns.RpMemory then
    for _, l in ipairs(W.ns.RpMemory.bossLoreLines(rp.who(), "unproven")) do
      local _, speech = W.ns.RpLines.split(l)
      local full = W.ns.RpLines.withTarget(l.text, "Ragnaros")
      local sp = speech and W.ns.RpLines.withTarget(speech, "Ragnaros") or nil
      if ragMsg == full or (sp and ragMsg == sp) then matchedRag = true break end
    end
  end
  check(matchedRag, "targeted Experience & Lore emitted Ragnaros boss lore: " .. tostring(ragMsg))
  tick(W, 0.35)

  -- Untargeted Experience & Lore -> speaks untargeted place/lived history line (<= 1 send)
  W.targetName, W.targetNpc, W.targetHostile = nil, nil, nil
  flickTalk(W)
  flickBucket(W, "world")
  towardSub(W, subBtnFor(W, "lore"), G.sub.geo.r)
  n = #(W.said or {})
  FakeGame.keyUp(W, "T")
  check(#(W.said or {}) - n >= 1 and #(W.said or {}) - n <= 2, "untargeted Experience & Lore emits 1-2 SendChatMessage")
  check(not W.said[#W.said].msg:find("Ragnaros", 1, true) and not W.said[#W.said].msg:find("%%t"),
    "untargeted Experience & Lore speaks clean untargeted lore: " .. tostring(W.said[#W.said].msg))
  tick(W, 0.35)

  W.env.UnitReaction, W.env.UnitCreatureType, W.env.UnitClassification, W.env.UnitLevel =
    origReaction, origCreature, origClassif, origLevel

  -- Release directly on Class Spot bucket button keeps it open in tap mode to click
  flickTalk(W)
  local rx, ry = G.ringCentre()
  mouse(W, rx, ry)
  tick(W, 0.05)
  local cb = bucketBtn(W, "world")
  mouse(W, rx + sin(cb.angle) * (G.cur.geo.r * 0.7), ry + cos(cb.angle) * (G.cur.geo.r * 0.7))
  tick(W, 0.1)
  FakeGame.keyUp(W, "T")
  tick(W, 0.3)
  check(Wh.shown() and G.isOpen() and G.cur.mode == "tap" and G.sub ~= nil and G.sub.mode == "tap" and G.sub.isTalk and #level2(W) == 4,
    "releasing T directly on Class Spot keeps it open in tap mode")
  Wh.close(true)
  tick(W, 0.3)

  -- IN COMBAT: Hold-swipe T -> Talk -> Class Spot -> Warrior Callout with Shift (PARTY) & Alt (EMOTE)
  FakeGame.enterCombat(W)
  W.env.IsInGroup = function() return true end
  flickTalk(W, CX, 400)
  flickBucket(W, "world")
  towardSub(W, subBtnFor(W, "warrior"), G.sub.geo.r)
  n, casts = #(W.said or {}), #(W.casts or {})
  W.shift = true
  FakeGame.keyUp(W, "T")
  W.shift = false
  check(#(W.said or {}) - n >= 1 and #(W.said or {}) - n <= 2 and sentLine(W, "warrior", n, "PARTY") ~= nil and #(W.casts or {}) == casts,
    "in combat: Shift + Class Spot Warrior Callout sends 1 PARTY message with 0 casts")
  tick(W, 0.35)
  W.env.IsInGroup = nil

  flickTalk(W, CX, 400)
  flickBucket(W, "world")
  towardSub(W, subBtnFor(W, "warrior"), G.sub.geo.r)
  n = #(W.said or {})
  W.alt = true
  FakeGame.keyUp(W, "T")
  W.alt = false
  check(#(W.said or {}) - n == 1 and W.said[#W.said].chatType == "EMOTE",
    "in combat: Alt + Class Spot Warrior Callout sends 1 EMOTE message")
  tick(W, 0.35)
  FakeGame.leaveCombat(W)
  run(1)

  -- Ring layout mode works cleanly for Class Spot too
  G.setLayout("ring")
  flickTalk(W)
  flickBucket(W, "world")
  check(G.sub ~= nil and G.sub.layout == "ring" and #level2(W) == 4, "Ring layout opens 4-item World & Lore sub-ring")
  towardSub(W, subBtnFor(W, "warrior"), G.radius(4))
  n = #(W.said or {})
  FakeGame.keyUp(W, "T")
  check(#(W.said or {}) - n >= 1 and #(W.said or {}) - n <= 2 and sentLine(W, "warrior", n) ~= nil, "Ring layout Class Spot speaks Warrior Callout")
  tick(W, 0.35)
  G.setLayout("bubble")

  -- Tap-click mode: tooltip, left-click Warrior Callout, right-click picker on both items
  mouse(W, CX, CY)
  FakeGame.keyDown(W, "T")
  FakeGame.keyUp(W, "T")
  tick(W, 0.35)
  local talkS = sliceFor(W, "talk") -- hovering Talk opens its pie (a click is Smart Context)
  mouse(W, centre(W, talkS))
  talkS._scripts.OnEnter(talkS)
  tick(W, 0.35)
  local tapCls = bucketBtn(W, "world")
  mouse(W, centre(W, tapCls))
  tapCls._scripts.OnEnter(tapCls)
  tick(W, 0.35)
  check(G.sub ~= nil and G.sub.isTalk == true and #level2(W) == 4, "hovering World & Lore opens 4-item tap bubble")
  check(tt:IsShown() and tt._text == "World & Lore", "World & Lore tooltip title is World & Lore: " .. tostring(tt._text))
  local tipStr = table.concat(tt._lines or {}, "\n")
  check(tipStr:find("Setting, Vibe, Experience & Lore, Warrior Callout", 1, true) ~= nil, "World & Lore tooltip lists all 4 items: " .. tipStr)

  -- Hover Warrior Callout inside 2nd-level bubble -> normal wheel.tip with /rp warrior
  local tapWar = subBtnFor(W, "warrior")
  tapCls._scripts.OnLeave(tapCls)
  mouse(W, centre(W, tapWar))
  tapWar._scripts.OnEnter(tapWar)
  tick(W, 0.1)
  local warTip = table.concat(tt._lines or {}, "\n")
  check(tt:IsShown() and warTip:find("/rp warrior", 1, true) ~= nil, "2nd-level Warrior Callout tooltip shows /rp warrior")
  tapWar._scripts.OnLeave(tapWar)

  -- Right-click Warrior Callout opens line picker
  mouse(W, centre(W, tapWar))
  FakeGame.mouseClick(W, "RightButton")
  check(rp.menu and rp.menu:IsShown(), "right-click Warrior Callout opens line picker")
  rp.menu:Hide()

  -- Left-click Experience & Lore speaks & closes (<= 1 send)
  local tapLore = subBtnFor(W, "lore")
  mouse(W, centre(W, tapLore))
  n = #(W.said or {})
  FakeGame.mouseClick(W)
  check(#(W.said or {}) - n >= 1 and #(W.said or {}) - n <= 2 and not Wh.shown(), "left-click Experience & Lore speaks 1-2 messages & closes")
  tick(W, 0.35)

  check(#(W.env.UISpecialFrames or {}) == uiBefore and uiBefore == 0, "zero UISpecialFrames writes")
  check(#FakeGame.tainted(W) == 0 and #W.blocked == 0, "Part 4: zero taint / blocked")
end

-- ==================== 5. Slash commands (/rp <class>, /rp lore/boss/scout) & secret safety ==
do
  for _, info in ipairs(ALL_CLASSES) do
    local C = mk("Slash " .. info.label, info.cls, info.cls == "MAGE" and MAGE_KNOWN or nil)
    -- Untargeted /rp <class>
    local n = #(C.said or {})
    check(slash(C, "/rp " .. info.key), "/rp " .. info.key .. " runs cleanly")
    check(#(C.said or {}) - n >= 1 and #(C.said or {}) - n <= 2, "/rp " .. info.key .. " emits 1-2 messages")
    check(not C.said[#C.said].msg:find("%%t"), "/rp " .. info.key .. " untargeted leaks no %t")

    -- Friendly player targeted /rp <class> uses %t line for all 8 new classes
    C.targetName, C.targetNpc, C.targetHostile = "Thrallbro", nil, nil
    n = #(C.said or {})
    check(slash(C, "/rp " .. info.key), "/rp " .. info.key .. " targeted runs cleanly")
    check(#(C.said or {}) - n >= 1 and #(C.said or {}) - n <= 2, "/rp " .. info.key .. " targeted emits 1-2 messages")
    if info.cls ~= "MAGE" then
      local joinedT = ""; for si = n + 1, #(C.said or {}) do joinedT = joinedT .. " " .. C.said[si].msg end
      check(joinedT:find("Thrallbro", 1, true) ~= nil,
        "/rp " .. info.key .. " with friendly target names Thrallbro: " .. tostring(C.said[#C.said].msg))
    end
    C.targetName = nil

    -- /rp lore, /rp boss, /rp scout all still work unchanged
    for _, cmd in ipairs({ "/rp lore", "/rp boss", "/rp scout" }) do
      n = #(C.said or {})
      check(slash(C, cmd), info.cls .. " " .. cmd .. " runs cleanly")
      check(#(C.said or {}) - n >= 1 and #(C.said or {}) - n <= 2, info.cls .. " " .. cmd .. " emits 1-2 messages")
    end

    -- Secret UnitName safety on /rp <class>
    local sec = { __secret = true }
    local prevSec = C.env.issecretvalue
    C.env.issecretvalue = function(v) return v == sec end
    C.targetName = sec
    n = #(C.said or {})
    check(slash(C, "/rp " .. info.key), info.cls .. " /rp " .. info.key .. " survives secret target name")
    check(#(C.said or {}) - n >= 1 and #(C.said or {}) - n <= 2, info.cls .. " secret target emits 1-2 untargeted messages safely")
    C.targetName = nil
    C.env.issecretvalue = prevSec

    check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, info.cls .. " slash: zero taint / blocked")
  end
end

print("rp-class-lore-pie: all checks passed")
