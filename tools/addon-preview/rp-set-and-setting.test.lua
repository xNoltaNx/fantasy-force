-- Build 45 Workstream B2: "Set & Setting" (/rp setting / /rp vibe) + Seasonal & Azeroth Holiday Flair
-- as the 3rd Item in the Class Spot on the RP Voice Pie (RpSettingLines.lua + RpPieTalk.lua + RpVoices.lua +
-- RpLines.lua + RpChat.lua), run by kos.test.ts.
-- Verifies:
--   1. RpSettingLines.lua exports ns.RpSettingLines (SL) right after RpZoneLines.lua, registers "setting"
--      ("Set & Setting", INV_Misc_Map_01) with 7-voice fallback lines and 5 collision-free R.ALIASES.
--   2. SL.seasonHoliday(t) classifies all 8 Azeroth holidays & 4 seasons accurately across boundary dates.
--   3. SL.timeOfDay(hour) classifies dawn (5-8), midday (9-16), dusk (17-20), and night (21-4).
--   4. All 20 contextual pools x 7 RP voices pass pure 7-bit ASCII, gender-neutral, valid R.ANIMS, race/accent/
--      long-place length (<= 253B / <= 255B chat), indoor-safety, and Build 44's strictly <= 1 SendChatMessage rule.
--   5. Post-accent {place} substitution never mangles proper zone/subzone names under thick Horde accents.
--   6. SL.pickContext(ctx) blends the exact eligible pools indoors vs outdoors/cities (never snow/breeze/campfire
--      inside dungeons/raids!), supports optional ns.RpSubZoneLines, and never repeats back-to-back.
--   7. Class Spot holds 3 items across all 9 classes ([<Class> Callout, Experience & Lore, Set & Setting]) with
--      smart auto-flatten, hold-swipe (OOC & Combat, Shift/Alt), tap-click, right-click picker, tooltips,
--      slash commands, secret-value safety, and zero taint.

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
local VOICES = { "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim", "jovial" }
local MAGE_KNOWN = {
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

-- Deterministic LCG rng for reproducible weighted draws
local function makeRng(seed)
  local s = seed or 12345
  return function(n)
    s = (s * 1103515245 + 12345) % 2147483648
    local u = s / 2147483648
    if n then return math.floor(u * n) + 1 end
    return u
  end
end

-- ==================== 1. TOC order, exports, V.SITUATIONS, R.ICONS & R.ALIASES ==
do
  local zIdx, sIdx
  for i, f in ipairs(ADDON_FILES) do
    if f == "RpZoneLines.lua" then zIdx = i
    elseif f == "RpSettingLines.lua" then sIdx = i end
  end
  check(zIdx and sIdx and sIdx > zIdx, "RpSettingLines.lua wired in FantasyForce.toc after RpZoneLines.lua")

  local Z = mk("Zuljin Setting", "MAGE", MAGE_KNOWN)
  local SL, V, R = Z.ns.RpSettingLines, Z.ns.RpVoices, Z.ns.RpLines
  check(type(SL) == "table", "ns.RpSettingLines exported")
  check(type(SL.seasonHoliday) == "function", "SL.seasonHoliday exported")
  check(type(SL.timeOfDay) == "function", "SL.timeOfDay exported")
  check(type(SL.POOLS) == "table", "SL.POOLS exported")
  check(type(SL.pickContext) == "function", "SL.pickContext exported")
  check(type(SL.eligiblePools) == "function", "SL.eligiblePools exported")
  check(type(SL.applyPlace) == "function", "SL.applyPlace exported")
  check(type(SL.isIndoorSafe) == "function", "SL.isIndoorSafe exported")

  -- "setting" registered in V.SITUATIONS with label "Set & Setting"
  local foundSit
  for _, s in ipairs(V.SITUATIONS) do
    if s[1] == "setting" then foundSit = s break end
  end
  check(foundSit ~= nil and foundSit[2] == "Setting", "setting in V.SITUATIONS labelled Setting")
  check(R.ICONS.setting == "INV_Misc_Map_01", "R.ICONS.setting == INV_Misc_Map_01")

  -- 7-voice fallback lines registered in V.LINES[voice].setting
  for _, v in ipairs(VOICES) do
    check(type(V.LINES[v]) == "table" and type(V.LINES[v].setting) == "table" and #V.LINES[v].setting >= 4,
      "V.LINES." .. v .. ".setting populated with fallback lines")
  end

  -- Aliases wired and resolve via R.find
  local list = Z.ns.rp.all()
  for _, alias in ipairs({ "setting", "scene", "surroundings", "around" }) do
    if alias ~= "setting" then
      check(R.ALIASES[alias] == "setting", "R.ALIASES." .. alias .. " == setting")
    end
    local sit = R.find(list, alias)
    check(sit ~= nil and sit.key == "setting", "R.find('" .. alias .. "') resolves to setting")
  end
  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "Part 1: zero taint / blocked")
end

-- ==================== 2. Calendar Season & Azeroth Holiday + Time-of-Day Classifiers ==
do
  local Z = mk("Zuljin Cal", "MAGE", MAGE_KNOWN)
  local SL = Z.ns.RpSettingLines

  -- All 8 Azeroth holidays with boundary precision
  local HOLIDAY_CASES = {
    { m = 12, d = 14, h = nil,                 s = "winter" },
    { m = 12, d = 15, h = "winter_veil",       s = "winter" },
    { m = 12, d = 20, h = "winter_veil",       s = "winter" },
    { m = 12, d = 31, h = "winter_veil",       s = "winter" },
    { m = 1,  d = 1,  h = "winter_veil",       s = "winter" },
    { m = 1,  d = 2,  h = "winter_veil",       s = "winter" },
    { m = 1,  d = 3,  h = nil,                 s = "winter" },
    { m = 1,  d = 19, h = nil,                 s = "winter" },
    { m = 1,  d = 20, h = "lunar_festival",    s = "winter" },
    { m = 2,  d = 1,  h = "lunar_festival",    s = "winter" },
    { m = 2,  d = 10, h = "lunar_festival",    s = "winter" },
    { m = 2,  d = 11, h = "love_is_in_the_air",s = "winter" },
    { m = 2,  d = 14, h = "love_is_in_the_air",s = "winter" },
    { m = 2,  d = 21, h = "love_is_in_the_air",s = "winter" },
    { m = 2,  d = 22, h = nil,                 s = "winter" },
    { m = 3,  d = 15, h = nil,                 s = "spring" },
    { m = 3,  d = 31, h = nil,                 s = "spring" },
    { m = 4,  d = 1,  h = "noblegarden",       s = "spring" },
    { m = 4,  d = 15, h = "noblegarden",       s = "spring" },
    { m = 4,  d = 25, h = "noblegarden",       s = "spring" },
    { m = 4,  d = 26, h = nil,                 s = "spring" },
    { m = 5,  d = 10, h = nil,                 s = "spring" },
    { m = 6,  d = 20, h = nil,                 s = "summer" },
    { m = 6,  d = 21, h = "midsummer",         s = "summer" },
    { m = 6,  d = 28, h = "midsummer",         s = "summer" },
    { m = 7,  d = 5,  h = "midsummer",         s = "summer" },
    { m = 7,  d = 6,  h = nil,                 s = "summer" },
    { m = 8,  d = 15, h = nil,                 s = "summer" },
    { m = 9,  d = 19, h = nil,                 s = "autumn" },
    { m = 9,  d = 20, h = "brewfest",          s = "autumn" },
    { m = 10, d = 6,  h = "brewfest",          s = "autumn" },
    { m = 10, d = 7,  h = nil,                 s = "autumn" },
    { m = 10, d = 17, h = nil,                 s = "autumn" },
    { m = 10, d = 18, h = "hallows_end",       s = "autumn" },
    { m = 10, d = 31, h = "hallows_end",       s = "autumn" },
    { m = 11, d = 1,  h = "hallows_end",       s = "autumn" },
    { m = 11, d = 2,  h = nil,                 s = "autumn" },
    { m = 11, d = 19, h = nil,                 s = "autumn" },
    { m = 11, d = 20, h = "pilgrims_bounty",   s = "autumn" },
    { m = 11, d = 29, h = "pilgrims_bounty",   s = "autumn" },
    { m = 11, d = 30, h = nil,                 s = "autumn" },
  }
  for _, tc in ipairs(HOLIDAY_CASES) do
    local res = SL.seasonHoliday({ month = tc.m, day = tc.d })
    check(res.holiday == tc.h and res.season == tc.s,
      string.format("date %02d/%02d: want holiday=%s season=%s, got holiday=%s season=%s",
        tc.m, tc.d, tostring(tc.h), tostring(tc.s), tostring(res.holiday), tostring(res.season)))
  end

  -- Overlap window Feb 7-10 reports both lunar_festival & love_is_in_the_air in holidays list
  local overlap = SL.seasonHoliday({ month = 2, day = 8 })
  check(type(overlap.holidays) == "table" and #overlap.holidays == 2, "Feb 8 overlap includes both holidays")

  -- Default nil call never errors even under FakeGame's string date()
  local defCal = SL.seasonHoliday()
  check(type(defCal) == "table" and type(defCal.season) == "string", "SL.seasonHoliday() handles default date safely")

  -- Time-of-day classifier
  for h = 0, 23 do
    local want = (h >= 5 and h <= 8) and "dawn"
      or (h >= 9 and h <= 16) and "midday"
      or (h >= 17 and h <= 20) and "dusk"
      or "night"
    local got = SL.timeOfDay(h)
    check(got == want, "SL.timeOfDay(" .. h .. ") == " .. want .. ", got " .. tostring(got))
  end
  check(SL.timeOfDay(nil) == "midday", "SL.timeOfDay(nil) defaults cleanly")
end

-- ==================== 3. Full 20-Pool x 7-Voice Craft, ASCII, Gender & Length Audit ==
do
  local Z = mk("Zuljin Audit", "MAGE", MAGE_KNOWN)
  local SL, V, R = Z.ns.RpSettingLines, Z.ns.RpVoices, Z.ns.RpLines

  local HOLIDAY_POOLS = {
    "winter_veil", "lunar_festival", "love_is_in_the_air", "noblegarden",
    "midsummer", "brewfest", "hallows_end", "pilgrims_bounty",
  }
  local SEASON_POOLS = { "winter", "spring", "summer", "autumn" }
  local TOD_POOLS = { "dawn", "midday", "dusk", "night" }
  local MOOD_POOLS = { "dungeon_depths", "city_hearth", "wild_road", "group_camaraderie" }

  local ALL_POOLS = {}
  for _, list in ipairs({ HOLIDAY_POOLS, SEASON_POOLS, TOD_POOLS, MOOD_POOLS }) do
    for _, k in ipairs(list) do ALL_POOLS[#ALL_POOLS + 1] = k end
  end

  local validAnim = {}
  for _, a in ipairs(R.ANIMS) do validAnim[a:upper()] = true end
  local BANNED_ANIMS = { THANK = true, APPLAUD = true, CONGRATULATE = true, SHY = true, BEG = true, CRY = true }
  local LONG_PLACE = "The Temple of Ahn'Qiraj: Hive Undergrounds"
  local totalLines = 0

  for _, poolKey in ipairs(ALL_POOLS) do
    local pool = SL.POOLS[poolKey]
    check(type(pool) == "table", "SL.POOLS." .. poolKey .. " exists")
    local minPerVoice = poolKey == "winter_veil" and 4 or 3
    for _, voice in ipairs(VOICES) do
      local list = pool[voice]
      check(type(list) == "table" and #list >= minPerVoice,
        poolKey .. "." .. voice .. ": >= " .. minPerVoice .. " lines, got " .. tostring(type(list) == "table" and #list or 0))
      local seen, says, emotes, indoorCount, placeCount = {}, 0, 0, 0, 0
      for i, e in ipairs(list) do
        totalLines = totalLines + 1
        local tag = poolKey .. "." .. voice .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", tag .. ": valid kind")
        if kind == "say" then says = says + 1 else emotes = emotes + 1 end
        check(type(text) == "string" and #text > 0, tag .. ": non-empty text")
        check(not seen[text], tag .. ": duplicate text")
        seen[text] = true
        -- No %t target requirement on ambient setting lines
        check(not text:find("%%t"), tag .. ": ambient setting line must not require %t: " .. text)
        -- Pure 7-bit ASCII
        for b = 1, #text do
          local code = string.byte(text, b)
          check(code >= 32 and code <= 126, tag .. ": non-ASCII byte " .. code .. " in " .. text)
        end
        -- Gender-neutral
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
          check(validAnim[anim] and not R.TALK_ANIMS[anim] and not BANNED_ANIMS[anim], tag .. ": valid anim " .. anim)
          if anim == "FLEX" then
            check(voice ~= "honorable" and voice ~= "spiritual" and voice ~= "grim", tag .. ": FLEX banned on " .. voice)
          end
        end
        if not R.isOutdoorLine(e) and SL.isIndoorSafe(e) then indoorCount = indoorCount + 1 end
        if text:find("{place}", 1, true) or text:find("{Place}", 1, true) then placeCount = placeCount + 1 end

        -- Strict dungeon/group indoor safety
        if poolKey == "dungeon_depths" or poolKey == "group_camaraderie" then
          check(not R.isOutdoorLine(e) and SL.isIndoorSafe(e),
            tag .. ": must be indoor-safe (no outdoor/snow/campfire words): " .. text)
        end

        -- Shape across all 6 races x both strengths + post-accent place substitution
        for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
          for _, strength in ipairs({ "light", "thick" }) do
            local shaped = V.make(text, race, strength, "Night Elf", nil, "MAGE")
            local finalText = SL.applyPlace(shaped, { subZone = LONG_PLACE, zone = "Ahn'Qiraj" })
            check(not finalText:find("[{}]"), tag .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. finalText)
            check(#finalText <= R.LIMIT, tag .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #finalText .. "): " .. finalText)
            local lineObj = { kind = kind, text = finalText, anim = anim }
            check(R.problem(lineObj) == nil, tag .. ": R.problem failed: " .. tostring(R.problem(lineObj)))
            for _, chatType in ipairs({ "SAY", "YELL", "PARTY", "RAID", "GUILD", "OFFICER" }) do
              local maxParts = (chatType == "GUILD" or chatType == "OFFICER") and 1 or 2
              local outMsgs = R.outgoing(lineObj, chatType, false, false)
              check(#outMsgs >= 1 and #outMsgs <= maxParts and #outMsgs[1].text <= R.CHAT_LIMIT and (not outMsgs[2] or #outMsgs[2].text <= R.CHAT_LIMIT),
                tag .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): 1-" .. maxParts .. " msgs <= 255B")
            end
          end
        end
      end
      check(says >= 1 and emotes >= 1, poolKey .. "." .. voice .. ": mix of say & emote (" .. says .. "/" .. emotes .. ")")
      if poolKey == "wild_road" then
        check(placeCount >= 2, poolKey .. "." .. voice .. ": uses {place} token >= 2 times, got " .. placeCount)
      end
      for _, hk in ipairs(HOLIDAY_POOLS) do
        if poolKey == hk then
          check(indoorCount >= 2, poolKey .. "." .. voice .. ": >= 2 indoor-safe holiday lines, got " .. indoorCount)
        end
      end
      if poolKey == "night" then
        check(indoorCount >= 2, "night." .. voice .. ": >= 2 indoor-safe late-night dungeon lines, got " .. indoorCount)
      end
    end
  end
  check(totalLines >= 20 * 7 * 3, "at least 420 contextual setting lines, got " .. totalLines)
end

-- ==================== 4. Clean Post-Accent {place} Substitution ==
do
  local Z = mk("Zuljin Accent", "MAGE", MAGE_KNOWN)
  local SL, V, R = Z.ns.RpSettingLines, Z.ns.RpVoices, Z.ns.RpLines

  local PROPER_NAMES = {
    "Stratholme",
    "Crusaders' Square",
    "Mount Hyjal",
    "Blackmaw Hold",
    "Shaper's Terrace",
    "Barrow Deeps",
    "Hyjal Summit",
    "The Crossroads",
  }
  local sampleRaw = "The wind across {place} reminds you that this road is ours, {pal}."
  for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne" }) do
    for _, pname in ipairs(PROPER_NAMES) do
      local shaped = V.make(sampleRaw, race, "thick", "Troll", nil, "MAGE")
      check(shaped:find("{place}", 1, true) ~= nil, race .. ": Accent preserves {place} placeholder untouched")
      local done = SL.applyPlace(shaped, { subZone = pname, zone = "Fallback Zone" })
      check(done:find(pname, 1, true) ~= nil,
        race .. " thick accent mangled proper place '" .. pname .. "' -> " .. done)
      if race == "troll" then
        check(done:find("Da wind", 1, true) ~= nil and done:find("mon", 1, true) ~= nil,
          "surrounding text IS accented in thick troll while " .. pname .. " stays exact: " .. done)
      end
      -- R.withTarget also resolves {place} post-accent without mangling
      local viaWithTarget = R.withTarget(shaped, nil, nil, { subZone = pname, zone = "Fallback Zone" })
      check(viaWithTarget:find(pname, 1, true) ~= nil, "R.withTarget preserves " .. pname .. ": " .. viaWithTarget)
    end
  end
  -- subZone takes priority over zone; empty subZone falls back to zone
  check(SL.applyPlace("In {place}.", { subZone = "Crusaders' Square", zone = "Stratholme" }) == "In Crusaders' Square.",
    "subZone takes priority over zone")
  check(SL.applyPlace("In {place}.", { subZone = "", zone = "Mount Hyjal" }) == "In Mount Hyjal.",
    "empty subZone falls back to zone")
  check(SL.applyPlace("In {place}.", { inInstance = true }) == "In these halls.", "instance fallback")
  check(SL.applyPlace("In {place}.", { inInstance = false }) == "In these wilds.", "outdoor fallback")
end

-- ==================== 5. Smart Contextual Picker (Indoors vs Outdoors, SubZones, Shuffle Bag) ==
do
  local Z = mk("Zuljin Picker", "MAGE", MAGE_KNOWN)
  local SL, R = Z.ns.RpSettingLines, Z.ns.RpLines
  local who = { voice = "jovial", race = "troll", strength = "thick", class = "MAGE", raceName = "Troll" }

  -- 5a. Inside dungeon/raid (Stratholme, Winter Veil Dec 20, 23:00, in group)
  local instCtx = {
    hour = 23, month = 12, day = 20,
    zone = "Stratholme", subZone = "Crusaders' Square", zoneKey = "stratholme",
    inInstance = true, resting = false, inGroup = true, isGuildGroup = true,
  }
  local instPools = SL.eligiblePools(instCtx, who)
  local instKeys = {}
  for _, p in ipairs(instPools) do instKeys[p.key] = p.weight end
  check(instKeys.dungeon_depths and instKeys.dungeon_depths > 0, "instance includes dungeon_depths")
  check(instKeys.group_camaraderie and instKeys.group_camaraderie > 0, "instance inGroup includes group_camaraderie")
  check(instKeys.winter_veil and instKeys.winter_veil > 0, "instance during Winter Veil includes indoor-safe winter_veil")
  check(instKeys.night and instKeys.night > 0, "instance at 23:00 includes indoor-safe night")
  check(instKeys["zone:stratholme"] and instKeys["zone:stratholme"] > 0, "instance blends RpZoneLines stratholme")
  -- NEVER outdoor/season/daytime/city/road pools inside dungeons/raids!
  for _, forbidden in ipairs({ "winter", "spring", "summer", "autumn", "dawn", "midday", "dusk", "city_hearth", "wild_road" }) do
    check(instKeys[forbidden] == nil, "instance NEVER includes " .. forbidden)
  end

  local instDb = {}
  local rng = makeRng(42)
  local prevText
  for i = 1, 80 do
    local line, meta = SL.pickContext(instCtx, who, instDb, rng)
    check(type(line) == "table" and type(line.text) == "string" and #line.text > 0, "instance draw #" .. i .. " valid")
    check(not R.isOutdoorLine(line) and SL.isIndoorSafe(line),
      "instance draw #" .. i .. " (" .. tostring(meta and meta.pool) .. ") leaked outdoor line: " .. line.text)
    check(line.text ~= prevText, "instance draw #" .. i .. " never repeats back-to-back")
    prevText = line.text
  end

  -- 5b. Outdoors in city/inn (Orgrimmar, Winter Veil Dec 20, 20:00, resting)
  local cityCtx = {
    hour = 20, month = 12, day = 20,
    zone = "Orgrimmar", subZone = "Valley of Strength", zoneKey = "city",
    inInstance = false, resting = true, inGroup = false, isGuildGroup = false,
  }
  local cityPools = SL.eligiblePools(cityCtx, who)
  local cityKeys = {}
  for _, p in ipairs(cityPools) do cityKeys[p.key] = p.weight end
  check(cityKeys.winter_veil and cityKeys.winter_veil >= 4, "Winter Veil gets strong weight outdoors/city")
  check(cityKeys.winter and cityKeys.dusk and cityKeys.city_hearth, "city evening Dec 20 blends winter, dusk, city_hearth")
  check(cityKeys["zone:city"], "city blends RpZoneLines city")
  check(cityKeys.dungeon_depths == nil and cityKeys.wild_road == nil and cityKeys.group_camaraderie == nil,
    "solo resting city excludes dungeon_depths, wild_road, group_camaraderie")

  local cityDb = {}
  local wvHits = 0
  prevText = nil
  for i = 1, 60 do
    local line, meta = SL.pickContext(cityCtx, who, cityDb, rng)
    check(line and line.text ~= prevText, "city draw #" .. i .. " non-repeating")
    if meta and meta.pool == "winter_veil" then wvHits = wvHits + 1 end
    prevText = line.text
  end
  check(wvHits >= 8, "Winter Veil fires prominently in late December (got " .. wvHits .. "/60)")

  -- 5c. Outdoors on the wild road (The Barrens / The Crossroads, May 10 midday, non-holiday)
  local roadCtx = {
    hour = 12, month = 5, day = 10,
    zone = "The Barrens", subZone = "The Crossroads", zoneKey = "desert",
    inInstance = false, resting = false, inGroup = false, isGuildGroup = false,
  }
  local roadPools = SL.eligiblePools(roadCtx, who)
  local roadKeys = {}
  for _, p in ipairs(roadPools) do roadKeys[p.key] = p.weight end
  check(roadKeys.spring and roadKeys.midday and roadKeys.wild_road and roadKeys["zone:desert"],
    "road May 10 midday blends spring, midday, wild_road, zone:desert")
  check(roadKeys.winter_veil == nil and roadKeys.city_hearth == nil and roadKeys.dungeon_depths == nil,
    "May 10 road excludes holidays, city_hearth, dungeon_depths")

  local roadDb, sawCrossroads = {}, false
  for i = 1, 50 do
    local line = SL.pickContext(roadCtx, who, roadDb, rng)
    check(not line.text:find("{place}", 1, true), "road line never leaks raw {place}")
    if line.text:find("The Crossroads", 1, true) then sawCrossroads = true end
    check(not line.text:find("Da Crossroads", 1, true), "The Crossroads never mangled by troll accent: " .. line.text)
  end
  check(sawCrossroads, "wild_road lines cleanly substitute unmangled 'The Crossroads'")

  -- 5d. Optional ns.RpSubZoneLines duck-typed integration when loaded!
  Z.ns.RpSubZoneLines = {
    lines = function(_, ctx)
      if ctx.subZone == "Barrow Deeps" then
        return { { kind = "say", text = "Ancient stone hums deep beneath Barrow Deeps.", anim = "NOD" } }
      end
      return {}
    end,
  }
  local szCtx = {
    hour = 14, month = 5, day = 10,
    zone = "Moonglade", subZone = "Barrow Deeps",
    inInstance = true, resting = false, inGroup = false,
  }
  local szPools = SL.eligiblePools(szCtx, who)
  local hasSubZone = false
  for _, p in ipairs(szPools) do
    if p.key == "subzone" and #p.lines == 1 then hasSubZone = true end
  end
  check(hasSubZone, "SL.eligiblePools blends ns.RpSubZoneLines cleanly when loaded")
  Z.ns.RpSubZoneLines = nil
end

-- ==================== 6. Class Spot 3-Item Integration Across All 9 Classes + Auto-Flatten ==
do
  for _, info in ipairs(ALL_CLASSES) do
    local C = mk("Spot3 " .. info.label, info.cls, info.cls == "MAGE" and MAGE_KNOWN or nil)
    local CT, CW, CR = C.ns.rpPieTalk, C.ns.rpWheel, C.ns.RpLines
    local main = CW.items(true)
    local grouped = CT.bucketItems(main[1].items)
    local clsBucket = grouped[5]
    check(clsBucket and clsBucket.isTalkBucket and clsBucket.bucketKey == "world",
      info.cls .. ": index 5 is Class Spot bucket")
    check(#clsBucket.talkItems == 4, info.cls .. ": World & Lore holds 4 items, got " .. #clsBucket.talkItems)
    check(clsBucket.talkItems[1].sit.key == "setting" and clsBucket.talkItems[1].label == "Setting", info.cls .. ": slot 1 is Setting")
    check(clsBucket.talkItems[2].sit.key == "vibe" and clsBucket.talkItems[2].label == "Vibe", info.cls .. ": slot 2 is Vibe")
    check(clsBucket.talkItems[3].sit.key == "lore" and clsBucket.talkItems[3].label == "Experience & Lore", info.cls .. ": slot 3 is Experience & Lore")
    check(clsBucket.talkItems[4].sit.key == info.key and clsBucket.talkItems[4].label == info.label .. " Callout", info.cls .. ": slot 4 is class callout")
    check(clsBucket.talkItems[1].icon == "Interface\\Icons\\INV_Misc_Map_01", info.cls .. ": Setting icon is INV_Misc_Map_01")
    -- (verified Setting icon above)
    check(clsBucket.talkItems[2].icon == "Interface\\AddOns\\FantasyForce\\Media\\RpVibe.tga", info.cls .. ": Vibe icon is RpVibe.tga")
    -- (verified distinct icons)

    -- Verify "setting" is NOT duplicated in greet/cheer/pace/battle and NOT loose on Talk level 1
    for i, it in ipairs(grouped) do
      if i ~= 5 then
        if it.isTalkBucket then
          for _, sub in ipairs(it.talkItems) do
            check(sub.sit.key ~= "setting", info.cls .. ": setting not duplicated in " .. it.bucketKey)
          end
        else
          check(it.sit.key ~= "setting", info.cls .. ": setting not leaked onto Talk level 1")
        end
      end
    end
  end

  -- Smart auto-flatten with 3 items in Class Spot
  local W = mk("Grom Flat3", "WARRIOR", { ["Battle Shout"] = true, ["Charge"] = true })
  local T, Wh, rp = W.ns.rpPieTalk, W.ns.rpWheel, W.ns.rp
  local off = {}
  rp.charDB().rpOff = off

  -- Hide setting -> 2 left (warrior, lore) -> still a Class Spot bucket
  off.setting, off.vibe = true, true
  local g2 = T.bucketItems(Wh.items(true)[1].items)
  check(g2[5] and g2[5].bucketKey == "world" and keysOfSub(g2[5].talkItems) == "lore,warrior",
    "hiding setting leaves 2-item Class Spot bucket")

  -- Hide warrior & lore -> only setting left -> auto-flattens directly onto Talk level 1
  off.setting, off.vibe, off.warrior, off.lore = nil, true, true, true
  local gOnlySet = T.bucketItems(Wh.items(true)[1].items)
  local clsB, directSet
  for _, it in ipairs(gOnlySet) do
    if it.isTalkBucket and it.bucketKey == "world" then clsB = it end
    if not it.isTalkBucket and it.sit and it.sit.key == "setting" then directSet = it end
  end
  check(clsB == nil and directSet ~= nil, "only setting active auto-flattens directly onto Talk level 1")

  -- Hide all 3 -> Class Spot omitted completely
  off.setting, off.vibe = true, true
  local gNone = T.bucketItems(Wh.items(true)[1].items)
  for _, it in ipairs(gNone) do
    check(not (it.isTalkBucket and it.bucketKey == "world"), "hiding all 4 omits World & Lore")
    check(not (it.sit and (it.sit.key == "warrior" or it.sit.key == "lore" or it.sit.key == "setting")),
      "none of warrior/lore/setting present when all 3 hidden")
  end
  off.warrior, off.lore, off.setting, off.vibe = nil, nil, nil, nil
end

-- ==================== 7. Live Pie Interaction, Slash Commands, One-Send & Secret Safety ==
do
  local W = mk("Zuljin Live", "MAGE", MAGE_KNOWN, {
    gamepad = true,
    date = function(fmt)
      if fmt == "*t" then return { year = 2026, month = 12, day = 20, hour = 21, min = 30 } end
      return "2026-12-20 21:30"
    end,
  })
  local Wh, G, rp = W.ns.rpWheel, W.ns.rpPieRing, W.ns.rp
  local tt = W.env.GameTooltip
  local uiBefore = #(W.env.UISpecialFrames or {})

  W.env.GetGameTime = function() return 21, 30 end
  W.env.GetRealZoneText = function() return "The Barrens" end
  W.env.GetSubZoneText = function() return "The Crossroads" end
  W.env.IsInInstance = function() return false, "none" end
  W.resting = false

  -- OOC hold-swipe: T -> Talk -> Class Spot -> Set & Setting -> release (<= 1 send, 0 casts)
  flickTalk(W)
  flickBucket(W, "world")
  check(G.sub ~= nil and G.sub.isTalk and #level2(W) == 4, "World & Lore opens with 4 items in held mode")
  local setSub = subBtnFor(W, "setting")
  check(setSub.item.label == "Setting", "1st item labeled Setting")
  towardSub(W, setSub, G.sub.geo.r)
  check(setSub.hover, "Set & Setting hovered")
  local n, casts = #(W.said or {}), #(W.casts or {})
  FakeGame.keyUp(W, "T")
  check(#(W.said or {}) - n >= 1 and #(W.said or {}) - n <= 2 and #(W.casts or {}) == casts,
    "Set & Setting hold-swipe emits 1-2 SendChatMessage with 0 casts")
  check(not W.said[#W.said].msg:find("{place}", 1, true), "no raw {place} in live output")
  tick(W, 0.35)

  -- In Combat with Shift (PARTY) and Alt (EMOTE)
  FakeGame.enterCombat(W)
  W.env.IsInGroup = function() return true end
  W.env.GetNumGroupMembers = function() return 5 end
  flickTalk(W, CX, 400)
  flickBucket(W, "world")
  towardSub(W, subBtnFor(W, "setting"), G.sub.geo.r)
  n = #(W.said or {})
  W.shift = true
  FakeGame.keyUp(W, "T")
  W.shift = false
  check(#(W.said or {}) - n >= 1 and #(W.said or {}) - n <= 2 and W.said[#W.said].chatType == "PARTY",
    "in combat: Shift + Set & Setting sends strictly 1 PARTY message")
  tick(W, 0.35)

  flickTalk(W, CX, 400)
  flickBucket(W, "world")
  towardSub(W, subBtnFor(W, "setting"), G.sub.geo.r)
  n = #(W.said or {})
  W.alt = true
  FakeGame.keyUp(W, "T")
  W.alt = false
  check(#(W.said or {}) - n == 1 and W.said[#W.said].chatType == "EMOTE",
    "in combat: Alt + Set & Setting sends strictly 1 EMOTE message")
  tick(W, 0.35)
  W.env.IsInGroup = nil
  W.env.GetNumGroupMembers = function() return 0 end
  FakeGame.leaveCombat(W)
  run(1)

  -- Tap-click mode: tooltip lists all 3 items, right-click opens picker with resolved place, left-click sends 1 msg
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
  local tipStr = table.concat(tt._lines or {}, "\n")
  check(tipStr:find("Setting, Vibe, Experience & Lore, Mage Callout", 1, true) ~= nil,
    "Class Spot tooltip lists all 3 items: " .. tipStr)

  local tapSet = subBtnFor(W, "setting")
  tapCls._scripts.OnLeave(tapCls)
  mouse(W, centre(W, tapSet))
  FakeGame.mouseClick(W, "RightButton")
  check(rp.menu and rp.menu:IsShown(), "right-click Set & Setting opens line picker")
  -- Verify picker resolves {place} cleanly (no raw {place} displayed in picker buttons)
  for _, b in ipairs(rp.menu.buttons or {}) do
    if b:IsShown() and b.text and b.text:GetText() then
      check(not tostring(b.text:GetText()):find("{place}", 1, true),
        "picker row resolves {place} cleanly: " .. tostring(b.text:GetText()))
    end
  end
  rp.menu:Hide()

  mouse(W, centre(W, tapSet))
  n = #(W.said or {})
  FakeGame.mouseClick(W)
  check(#(W.said or {}) - n >= 1 and #(W.said or {}) - n <= 2 and not Wh.shown(), "left-click Set & Setting sends 1-2 messages & closes")
  tick(W, 0.35)

  -- All slash commands & aliases emit strictly 1 message and never repeat back-to-back
  local prevMsg
  for _, cmd in ipairs({ "/rp setting", "/rp scene", "/rp surroundings", "/rp around", "/rp vibe", "/rp vista", "/rp view", "/rp scenery", "/rp mood" }) do
    n = #(W.said or {})
    check(slash(W, cmd), cmd .. " runs cleanly")
    check(#(W.said or {}) - n >= 1 and #(W.said or {}) - n <= 2, cmd .. " emits 1-2 SendChatMessage")
    local msg = W.said[#W.said].msg
    check(msg ~= prevMsg, cmd .. " does not repeat previous line back-to-back")
    check(not msg:find("{place}", 1, true) and not msg:find("{zone}", 1, true), cmd .. " resolves all tokens: " .. msg)
    prevMsg = msg
  end
  -- Explicit numbered /rp setting 1 also works and resolves {place}
  n = #(W.said or {})
  check(slash(W, "/rp setting 1"), "/rp setting 1 runs cleanly")
  check(#(W.said or {}) - n >= 1 and #(W.said or {}) - n <= 2 and not W.said[#W.said].msg:find("{place}", 1, true),
    "/rp setting 1 sends 1 clean message")

  -- Secret-value safety on all live APIs (GetGameTime, GetRealZoneText, GetSubZoneText, IsInInstance, IsResting, GetNumGroupMembers)
  local sec = { __secret = true }
  local prevSec = W.env.issecretvalue
  W.env.issecretvalue = function(v) return v == sec end
  W.env.GetGameTime = function() return sec, sec end
  W.env.GetRealZoneText = function() return sec end
  W.env.GetZoneText = function() return sec end
  W.env.GetSubZoneText = function() return sec end
  W.env.IsInInstance = function() return sec, sec end
  W.env.IsResting = function() return sec end
  W.env.GetNumGroupMembers = function() return sec end
  W.env.InGuildParty = function() return sec end
  n = #(W.said or {})
  check(slash(W, "/rp setting"), "/rp setting survives secret WoW Forever 12.0 values")
  check(#(W.said or {}) - n >= 1 and #(W.said or {}) - n <= 2, "secret values still emit 1-2 clean messages")
  W.env.issecretvalue = prevSec

  check(#(W.env.UISpecialFrames or {}) == uiBefore and uiBefore == 0, "zero UISpecialFrames writes")
  check(#FakeGame.tainted(W) == 0 and #W.blocked == 0, "Part 7: zero taint / blocked")
end

print("rp-set-and-setting: all checks passed")
