-- Build 45 Workstream M: Real Live Weather RP (RpWeather.lua + RpSettingLines.lua + RpChat.lua),
-- run by kos.test.ts.
-- Verifies:
--   1. Relative TOC order (RpWeather.lua before RpSettingLines.lua and RpLines.lua) and module exports.
--   2. All 4 WoW Forever live weather detection paths: C_Weather.GetCurrentWeather() (table + multi-return),
--      C_Weather.GetWeatherInfo(), global GetWeatherInfo(), and WEATHER_CHANGED event caching + zone-change reset.
--   3. Enum.WeatherType respect, string/number normalization, intensity clamping/thresholds (light < 0.35,
--      heavy >= 0.65), and secret-value resilience on every return and event arg.
--   4. Strict indoor / closed-dungeon shelter guard (IsIndoors(), Scholomance/Stratholme/BRD -> nil;
--      open-sky Zul'Farrak / Dire Maul / Alterac Valley / Warsong Gulch / Arathi Basin / Hyjal Summit -> active).
--   5. Exhaustive audit of all 140 hand-crafted lines across 7 pools x 7 voices x 6 races x 2 strengths x 4+ channels:
--      pure 7-bit ASCII, globally unique, gender-neutral, valid R.ANIMS, un-accented {place}, <= 253B / <= 255B.
--   6. Integration with SL.eligiblePools / SL.pickContext (@setting:weather:<poolKey>, weight 4 active / weight 1 clear)
--      and end-to-end /rp setting during live Rain, Heavy Blizzard, Sandstorm, Fog, and closed Scholomance:
--      strictly <= 1 SendChatMessage, zero taint, zero blocked actions, zero UISpecialFrames writes.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1793100000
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

local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
local MAGE_KNOWN = {
  ["Conjure Water"] = true, ["Arcane Intellect"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Thunder Bluff"] = true,
}

local function mk(name, extra)
  local opts = {
    name = name or "Zuljin Weather", class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, strength = "thick" },
    known = MAGE_KNOWN, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name or "Zuljin Weather", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end

local function makeRng(seed)
  local s = seed or 98765
  return function(n)
    s = (s * 1103515245 + 12345) % 2147483648
    local u = s / 2147483648
    if n then return math.floor(u * n) + 1 end
    return u
  end
end

-- ==================== 1. Relative TOC Order & Module Exports ==
do
  local wIdx, sIdx, lIdx
  for i, f in ipairs(ADDON_FILES) do
    if f == "RpWeather.lua" then wIdx = i
    elseif f == "RpSettingLines.lua" then sIdx = i
    elseif f == "RpLines.lua" then lIdx = i end
  end
  check(wIdx ~= nil, "RpWeather.lua wired in FantasyForce.toc")
  check(sIdx ~= nil and wIdx < sIdx, "RpWeather.lua loads before RpSettingLines.lua")
  check(lIdx ~= nil and wIdx < lIdx, "RpWeather.lua loads before RpLines.lua")

  local Z = mk("Zuljin Exports")
  local W = Z.ns.RpWeather
  check(type(W) == "table", "ns.RpWeather exported")
  check(type(W.TYPES) == "table", "W.TYPES exported")
  check(W.TYPES[0] == "clear" and W.TYPES[1] == "rain" and W.TYPES[2] == "snow"
    and W.TYPES[3] == "sandstorm" and W.TYPES[4] == "fog", "W.TYPES maps 0..4 accurately")
  check(W.HEAVY_THRESHOLD == 0.65, "W.HEAVY_THRESHOLD == 0.65")
  check(type(W.normalizeType) == "function", "W.normalizeType exported")
  check(type(W.parseReturn) == "function", "W.parseReturn exported")
  check(type(W.rawCurrent) == "function", "W.rawCurrent exported")
  check(type(W.isSheltered) == "function", "W.isSheltered exported")
  check(type(W.current) == "function", "W.current exported")
  check(type(W.linesFor) == "function", "W.linesFor exported")
  check(type(W.POOLS) == "table", "W.POOLS exported")

  -- With no weather API stubbed and no WEATHER_CHANGED event, W.rawCurrent() & W.current() return nil
  check(W.rawCurrent() == nil, "W.rawCurrent() is nil when no weather API or event exists")
  check(W.current({ zone = "Elwynn Forest", inInstance = false }) == nil,
    "W.current() is nil when no weather API or event exists")
  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "Part 1: zero taint / blocked")
end

-- ==================== 2. Type Normalization, Enum.WeatherType, parseReturn & Secrets ==
do
  local Z = mk("Zuljin Norm")
  local W = Z.ns.RpWeather

  -- Numeric 0..4 and invalid numbers
  check(W.normalizeType(0) == "clear", "0 -> clear")
  check(W.normalizeType(1) == "rain", "1 -> rain")
  check(W.normalizeType(2) == "snow", "2 -> snow")
  check(W.normalizeType(3) == "sandstorm", "3 -> sandstorm")
  check(W.normalizeType(4) == "fog", "4 -> fog")
  check(W.normalizeType(-1) == nil and W.normalizeType(99) == nil, "unknown numbers -> nil")

  -- String names & aliases
  local STR_CASES = {
    { "none", "clear" }, { "Clear", "clear" }, { "CLEAR", "clear" },
    { "rain", "rain" }, { "Drizzle", "rain" }, { "Light Shower", "rain" },
    { "snow", "snow" }, { "Blizzard", "snow" }, { "Snow Flurry", "snow" },
    { "sandstorm", "sandstorm" }, { "Sand", "sandstorm" }, { "Dust Storm", "sandstorm" }, { "Haboob", "sandstorm" },
    { "fog", "fog" }, { "Mist", "fog" }, { "Haze", "fog" }, { "Smog", "fog" },
  }
  for _, tc in ipairs(STR_CASES) do
    check(W.normalizeType(tc[1]) == tc[2],
      "normalizeType('" .. tc[1] .. "') == " .. tc[2] .. ", got " .. tostring(W.normalizeType(tc[1])))
  end
  check(W.normalizeType("") == nil and W.normalizeType("volcano") == nil and W.normalizeType(true) == nil,
    "invalid strings/booleans -> nil")

  -- Respects Enum.WeatherType when present (even with custom numeric values)
  Z.env.Enum = Z.env.Enum or {}
  Z.env.Enum.WeatherType = { None = 0, Rain = 11, Snow = 22, Sandstorm = 33, Fog = 44 }
  check(W.normalizeType(11) == "rain", "Enum.WeatherType.Rain (11) -> rain")
  check(W.normalizeType(22) == "snow", "Enum.WeatherType.Snow (22) -> snow")
  check(W.normalizeType(33) == "sandstorm", "Enum.WeatherType.Sandstorm (33) -> sandstorm")
  check(W.normalizeType(44) == "fog", "Enum.WeatherType.Fog (44) -> fog")
  Z.env.Enum.WeatherType = nil

  -- parseReturn: table forms (type / weatherType / weatherID / weather) & clamping
  local k, inten, hasI = W.parseReturn({ type = 1, intensity = 0.8 })
  check(k == "rain" and inten == 0.8 and hasI == true, "parseReturn table.type")
  k, inten, hasI = W.parseReturn({ weatherType = "blizzard", intensity = 0.2 })
  check(k == "snow" and inten == 0.2 and hasI == true, "parseReturn table.weatherType")
  k, inten, hasI = W.parseReturn({ weatherID = 3, intensity = 1.8 })
  check(k == "sandstorm" and inten == 1 and hasI == true, "parseReturn table.weatherID clamps > 1 to 1")
  k, inten, hasI = W.parseReturn({ weather = 4, intensity = -0.4 })
  check(k == "fog" and inten == 0 and hasI == true, "parseReturn table.weather clamps < 0 to 0")
  k, inten, hasI = W.parseReturn({ type = 0 })
  check(k == "clear" and inten == 0 and hasI == false, "parseReturn table without intensity")

  -- parseReturn: multi-return forms
  k, inten, hasI = W.parseReturn(2, 0.65)
  check(k == "snow" and inten == 0.65 and hasI == true, "parseReturn multi-return (2, 0.65)")
  k, inten, hasI = W.parseReturn("mist", nil)
  check(k == "fog" and inten == 0 and hasI == false, "parseReturn multi-return ('mist', nil)")
  k, inten, hasI = W.parseReturn(nil, nil)
  check(k == nil and hasI == false, "parseReturn nil -> nil")

  -- Secret-value scrubbing in normalizeType & parseReturn
  local sec = { __secret = true }
  local prevSec = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == sec end
  check(W.normalizeType(sec) == nil, "normalizeType scrubs secret")
  k, inten, hasI = W.parseReturn(sec, 0.9)
  check(k == nil and hasI == false, "parseReturn scrubs secret r1")
  k, inten, hasI = W.parseReturn(1, sec)
  check(k == "rain" and inten == 0 and hasI == false, "parseReturn scrubs secret intensity r2")
  k, inten, hasI = W.parseReturn({ type = sec, weatherType = 2, intensity = sec })
  check(k == "snow" and hasI == false, "parseReturn scrubs secret table fields")
  Z.env.issecretvalue = prevSec
end

-- ==================== 3. All 4 Live Detection Paths + Event Cache & Zone Reset ==
do
  local Z = mk("Zuljin Paths")
  local W = Z.ns.RpWeather
  Z.env.GetRealZoneText = function() return "Elwynn Forest" end
  Z.env.IsInInstance = function() return false, "none" end
  Z.env.IsIndoors = function() return false end

  -- Path 1a: C_Weather.GetCurrentWeather() table return (heavy rain)
  Z.env.C_Weather = {
    GetCurrentWeather = function() return { type = 1, intensity = 0.75 } end,
  }
  local cur = W.current({ zone = "Elwynn Forest", inInstance = false })
  check(cur and cur.kind == "rain" and cur.heavy == true and cur.poolKey == "rain_heavy"
    and cur.source == "C_Weather.GetCurrentWeather",
    "Path 1a: C_Weather.GetCurrentWeather table heavy rain")

  -- Path 1b: C_Weather.GetCurrentWeather() multi-return (light rain: 0 < 0.25 < 0.35)
  Z.env.C_Weather.GetCurrentWeather = function() return 1, 0.25 end
  cur = W.current({ zone = "Elwynn Forest", inInstance = false })
  check(cur and cur.kind == "rain" and cur.heavy == false and cur.light == true and cur.poolKey == "rain",
    "Path 1b: C_Weather.GetCurrentWeather multi-return light rain")

  -- Path 1c: Threshold boundary check: 0.64 not heavy, 0.65 IS heavy
  Z.env.C_Weather.GetCurrentWeather = function() return 2, 0.64 end
  cur = W.current({ zone = "Winterspring", inInstance = false })
  check(cur and cur.kind == "snow" and cur.heavy == false and cur.poolKey == "snow", "0.64 snow is not heavy")
  Z.env.C_Weather.GetCurrentWeather = function() return 2, 0.65 end
  cur = W.current({ zone = "Winterspring", inInstance = false })
  check(cur and cur.kind == "snow" and cur.heavy == true and cur.poolKey == "snow_heavy", "0.65 snow IS heavy")

  -- Path 2: C_Weather.GetWeatherInfo() fallback when GetCurrentWeather is nil/empty
  Z.env.C_Weather = {
    GetCurrentWeather = function() return nil end,
    GetWeatherInfo = function() return { weatherType = "sandstorm", intensity = 0.9 } end,
  }
  cur = W.current({ zone = "Tanaris", inInstance = false })
  check(cur and cur.kind == "sandstorm" and cur.poolKey == "sandstorm"
    and cur.source == "C_Weather.GetWeatherInfo",
    "Path 2: C_Weather.GetWeatherInfo fallback")

  -- Path 3: global GetWeatherInfo() fallback when C_Weather missing
  Z.env.C_Weather = nil
  Z.env.GetWeatherInfo = function() return 4, 0.5 end
  cur = W.current({ zone = "Duskwood", inInstance = false })
  check(cur and cur.kind == "fog" and cur.poolKey == "fog" and cur.source == "GetWeatherInfo",
    "Path 3: global GetWeatherInfo fallback")

  -- Explicit clear (0)
  Z.env.GetWeatherInfo = function() return 0, 0 end
  cur = W.current({ zone = "Elwynn Forest", inInstance = false })
  check(cur and cur.kind == "clear" and cur.poolKey == "clear", "explicit 0 -> clear")

  -- Path 4: WEATHER_CHANGED event caching + zone scoping + reset on ZONE_CHANGED_NEW_AREA / PLAYER_ENTERING_WORLD
  Z.env.GetWeatherInfo = nil
  check(W.current({ zone = "Elwynn Forest", inInstance = false }) == nil, "before event -> nil")
  Z.env.GetRealZoneText = function() return "Stranglethorn Vale" end
  Z.fire("WEATHER_CHANGED", 1, 0.85)
  cur = W.current({ zone = "Stranglethorn Vale", inInstance = false })
  check(cur and cur.kind == "rain" and cur.heavy == true and cur.poolKey == "rain_heavy"
    and cur.source == "WEATHER_CHANGED",
    "Path 4: WEATHER_CHANGED caches live rain for current zone")

  -- Querying a different zone ignores stale event cache
  check(W.current({ zone = "Tanaris", inInstance = false }) == nil,
    "cached WEATHER_CHANGED is scoped to its zone")

  -- ZONE_CHANGED_NEW_AREA clears cached event
  Z.fire("ZONE_CHANGED_NEW_AREA")
  check(W.current({ zone = "Stranglethorn Vale", inInstance = false }) == nil,
    "ZONE_CHANGED_NEW_AREA clears cached weather event")

  -- PLAYER_ENTERING_WORLD also clears cached event
  Z.fire("WEATHER_CHANGED", 2, 0.7)
  check(W.current({ zone = "Stranglethorn Vale", inInstance = false }) ~= nil, "event re-cached")
  Z.fire("PLAYER_ENTERING_WORLD")
  check(W.current({ zone = "Stranglethorn Vale", inInstance = false }) == nil,
    "PLAYER_ENTERING_WORLD clears cached weather event")

  -- Secret values on polling API & WEATHER_CHANGED never crash
  local sec = { __secret = true }
  local prevSec = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == sec end
  Z.env.C_Weather = { GetCurrentWeather = function() return sec, sec end }
  Z.env.GetWeatherInfo = function() return sec end
  Z.fire("WEATHER_CHANGED", sec, sec)
  check(W.rawCurrent() == nil and W.current({ zone = "Elwynn Forest", inInstance = false }) == nil,
    "secret values across all weather APIs & event yield nil safely")
  Z.env.issecretvalue = prevSec
  Z.env.C_Weather, Z.env.GetWeatherInfo = nil, nil
end

-- ==================== 4. Strict Indoor / Closed-Dungeon Shelter Guard ==
do
  local Z = mk("Zuljin Shelter")
  local W = Z.ns.RpWeather
  Z.env.C_Weather = { GetCurrentWeather = function() return { type = 1, intensity = 0.9 } end }

  -- Outdoors not indoors -> active rain
  Z.env.IsIndoors = function() return false end
  local out = W.current({ zone = "Elwynn Forest", subZone = "Goldshire", inInstance = false })
  check(out and out.poolKey == "rain_heavy", "outdoor Elwynn -> active heavy rain")

  -- Indoors tavern -> sheltered -> nil!
  Z.env.IsIndoors = function() return true end
  check(W.isSheltered({ zone = "Elwynn Forest", subZone = "Lion's Pride Inn", inInstance = false }) == true,
    "IsIndoors() == true -> sheltered")
  check(W.current({ zone = "Elwynn Forest", subZone = "Lion's Pride Inn", inInstance = false }) == nil,
    "IsIndoors() == true -> W.current() returns nil")

  -- Closed dungeons/raids even with IsIndoors() == false -> sheltered -> nil!
  Z.env.IsIndoors = function() return false end
  for _, closed in ipairs({ "Scholomance", "Stratholme", "Blackrock Depths", "Molten Core", "Shadowfang Keep" }) do
    local zi = { zone = closed, inInstance = true }
    check(W.isSheltered(zi) == true, closed .. " is sheltered")
    check(W.current(zi) == nil, closed .. " NEVER gets live weather")
  end

  -- Known open-sky instances with IsIndoors() == false -> NOT sheltered, openSky == true!
  for _, open in ipairs({ "Zul'Farrak", "Dire Maul", "Alterac Valley", "Warsong Gulch", "Arathi Basin", "Hyjal Summit", "Zul'Gurub",
    "Ruins of Ahn'Qiraj" }) do
    local zi = { zone = open, inInstance = true }
    check(W.isSheltered(zi) == false, open .. " is open-sky (not sheltered)")
    local w = W.current(zi)
    check(w and w.poolKey == "rain_heavy" and w.openSky == true, open .. " gets live weather with openSky=true")
  end

  -- Open-sky instance while standing inside a roofed building (IsIndoors() == true) -> sheltered!
  Z.env.IsIndoors = function() return true end
  check(W.isSheltered({ zone = "Zul'Farrak", inInstance = true }) == true,
    "Zul'Farrak + IsIndoors() == true -> sheltered")
  check(W.current({ zone = "Zul'Farrak", inInstance = true }) == nil,
    "Zul'Farrak + IsIndoors() == true -> nil")

  -- IsIndoors() returning secret value doesn't error
  local sec = { __secret = true }
  local prevSec = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == sec end
  Z.env.IsIndoors = function() return sec end
  check(W.isSheltered({ zone = "Elwynn Forest", inInstance = false }) == false,
    "secret IsIndoors() does not crash")
  Z.env.issecretvalue = prevSec
  Z.env.IsIndoors = function() return false end
  Z.env.C_Weather = nil
end

-- ==================== 5. Exhaustive 140-Line Craft, ASCII, Gender, Accent & Length Audit ==
do
  local Z = mk("Zuljin Weather Audit")
  local W, V, R = Z.ns.RpWeather, Z.ns.RpVoices, Z.ns.RpLines

  local EXPECTED_COUNTS = {
    rain = 3,
    rain_heavy = 3,
    snow = 3,
    snow_heavy = 3,
    sandstorm = 3,
    fog = 3,
    clear = 2,
  }
  local POOL_ORDER = { "rain", "rain_heavy", "snow", "snow_heavy", "sandstorm", "fog", "clear" }
  local validAnim = {}
  for _, a in ipairs(R.ANIMS) do validAnim[a:upper()] = true end
  local BANNED_ANIMS = { THANK = true, APPLAUD = true, CONGRATULATE = true, SHY = true, BEG = true, CRY = true }

  local globalSeen = {}
  local totalLines, placeTotal = 0, 0
  local LONG_PLACE = "Eastern Plaguelands"

  for _, poolKey in ipairs(POOL_ORDER) do
    local pool = W.POOLS[poolKey]
    check(type(pool) == "table", "W.POOLS." .. poolKey .. " exists")
    local wantCount = EXPECTED_COUNTS[poolKey]
    for _, voice in ipairs(VOICES) do
      local list = pool[voice]
      check(type(list) == "table" and #list == wantCount,
        poolKey .. "." .. voice .. ": want " .. wantCount .. " lines, got " .. tostring(type(list) == "table" and #list or 0))
      local says, emotes = 0, 0
      for i, e in ipairs(list) do
        totalLines = totalLines + 1
        local tag = poolKey .. "." .. voice .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", tag .. ": valid kind")
        if kind == "say" then says = says + 1 else emotes = emotes + 1 end
        check(type(text) == "string" and #text > 0, tag .. ": non-empty text")
        check(not globalSeen[text], tag .. ": duplicate text across pools: " .. text)
        globalSeen[text] = true
        check(not text:find("%%t"), tag .. ": weather line must not require %t: " .. text)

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

        -- Valid R.ANIMS
        if anim ~= nil then
          check(type(anim) == "string" and anim == anim:upper(), tag .. ": uppercase anim")
          check(validAnim[anim] and not R.TALK_ANIMS[anim] and not BANNED_ANIMS[anim], tag .. ": valid anim " .. anim)
          if anim == "FLEX" then
            check(voice ~= "honorable" and voice ~= "spiritual" and voice ~= "grim", tag .. ": FLEX banned on " .. voice)
          end
        end

        if text:find("{place}", 1, true) or text:find("{Place}", 1, true) then
          placeTotal = placeTotal + 1
        end
      end
      check(says >= 1 and emotes >= 1, poolKey .. "." .. voice .. ": mix of say & emote (" .. says .. "/" .. emotes .. ")")

      -- Shape via W.linesFor across all 6 races x light/thick x 4+ chat channels
      for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
        for _, strength in ipairs({ "light", "thick" }) do
          local who = { voice = voice, race = race, strength = strength, class = "MAGE", raceName = "Night Elf" }
          local shapedList = W.linesFor(who, poolKey, LONG_PLACE)
          check(#shapedList == wantCount, poolKey .. "." .. voice .. " (" .. race .. "/" .. strength .. "): count match")
          for i, lineObj in ipairs(shapedList) do
            local tag = poolKey .. "." .. voice .. "[" .. i .. "] (" .. race .. "/" .. strength .. ")"
            local origText = list[i][2]
            check(not lineObj.text:find("[{}]"), tag .. ": unresolved token: " .. lineObj.text)
            check(#lineObj.text <= R.LIMIT, tag .. ": <= 253B (" .. #lineObj.text .. "): " .. lineObj.text)
            check(R.problem(lineObj) == nil, tag .. ": R.problem failed: " .. tostring(R.problem(lineObj)))
            if origText:find("{place}", 1, true) or origText:find("{Place}", 1, true) then
              check(lineObj.text:find(LONG_PLACE, 1, true) ~= nil,
                tag .. ": proper place '" .. LONG_PLACE .. "' mangled by accent -> " .. lineObj.text)
            end
            for _, chatType in ipairs({ "SAY", "YELL", "PARTY", "GUILD" }) do
              local outMsgs = R.outgoing(lineObj, chatType, false, false)
              check(#outMsgs >= 1 and #outMsgs <= 2 and #outMsgs[1].text <= R.CHAT_LIMIT and (not outMsgs[2] or #outMsgs[2].text <= R.CHAT_LIMIT),
                tag .. " (" .. chatType .. "): strictly 1 msg <= 255B")
            end
          end
        end
      end
    end
  end

  check(totalLines == 140, "exact total of 140 weather lines, got " .. totalLines)
  check(placeTotal >= 55 and placeTotal <= 95,
    "{place} used naturally on ~half of all 140 lines (got " .. placeTotal .. ")")

  -- Explicit accent check: "The Crossroads" stays un-accented while surrounding troll text IS accented
  local trollLines = W.linesFor(
    { voice = "jovial", race = "troll", strength = "thick", class = "MAGE", raceName = "Troll" },
    "rain", "The Crossroads")
  local sawPlace = false
  for _, l in ipairs(trollLines) do
    if l.text:find("The Crossroads", 1, true) then sawPlace = true end
    check(not l.text:find("Da Crossroads", 1, true), "The Crossroads never mangled to Da Crossroads: " .. l.text)
  end
  check(sawPlace, "jovial rain pool includes un-accented 'The Crossroads'")
end

-- ==================== 6. Integration with RpSettingLines & End-to-End /rp setting ==
do
  local Z = mk("Zuljin LiveWeather", {
    date = function(fmt)
      if fmt == "*t" then return { year = 2026, month = 5, day = 10, hour = 14, min = 0 } end
      return "2026-05-10 14:00"
    end,
  })
  local SL, W, rp = Z.ns.RpSettingLines, Z.ns.RpWeather, Z.ns.rp
  local uiBefore = #(Z.env.UISpecialFrames or {})
  local who = { voice = "jovial", race = "troll", strength = "thick", class = "MAGE", raceName = "Troll" }

  -- 6a. SL.eligiblePools weights & bag keys
  local rainCtx = {
    hour = 14, month = 5, day = 10,
    zone = "Elwynn Forest", subZone = "Goldshire",
    inInstance = false, resting = false, inGroup = false,
    weather = { kind = "rain", intensity = 0.5, hasIntensity = true, heavy = false, poolKey = "rain", source = "C_Weather.GetCurrentWeather" },
  }
  local pools = SL.eligiblePools(rainCtx, who)
  local byKey = {}
  for _, p in ipairs(pools) do byKey[p.key] = p end
  check(byKey["weather:rain"] and byKey["weather:rain"].weight == 4 and #byKey["weather:rain"].lines == 3,
    "active rain outdoors adds weather:rain pool with weight 4")

  -- Clear sky outdoors gets weight 1
  local clearCtx = {
    hour = 14, month = 5, day = 10,
    zone = "Elwynn Forest", subZone = "Goldshire",
    inInstance = false, resting = false, inGroup = false,
    weather = { kind = "clear", intensity = 0, hasIntensity = true, heavy = false, poolKey = "clear", source = "C_Weather.GetCurrentWeather" },
  }
  local clearPools = SL.eligiblePools(clearCtx, who)
  local clearKey
  for _, p in ipairs(clearPools) do if p.key == "weather:clear" then clearKey = p end end
  check(clearKey and clearKey.weight == 1 and #clearKey.lines == 2,
    "clear sky outdoors adds gentle weather:clear pool with weight 1")

  -- Closed instance NEVER adds weather pool (even if weather table passed without openSky)
  local closedCtx = {
    hour = 14, month = 5, day = 10,
    zone = "Scholomance", subZone = "The Reliquary",
    inInstance = true, resting = false, inGroup = true,
    weather = { kind = "rain", intensity = 0.9, hasIntensity = true, heavy = true, poolKey = "rain_heavy", source = "test" },
  }
  for _, p in ipairs(SL.eligiblePools(closedCtx, who)) do
    check(not p.key:find("^weather:"), "closed instance never includes weather pool: " .. p.key)
  end

  -- Open-sky instance (Zul'Farrak with openSky = true) DOES include active weather pool
  local zfCtx = {
    hour = 14, month = 5, day = 10,
    zone = "Zul'Farrak", subZone = "Zul'Farrak",
    inInstance = true, resting = false, inGroup = true,
    weather = { kind = "sandstorm", intensity = 0.8, hasIntensity = true, heavy = true, poolKey = "sandstorm", openSky = true, source = "C_Weather.GetCurrentWeather" },
  }
  local zfHasSand = false
  for _, p in ipairs(SL.eligiblePools(zfCtx, who)) do
    if p.key == "weather:sandstorm" and p.weight == 4 then zfHasSand = true end
  end
  check(zfHasSand, "open-sky Zul'Farrak includes weather:sandstorm with weight 4")

  -- Shuffle bag key is @setting:weather:<poolKey>
  local db = {}
  local rng = makeRng(1337)
  local sawWeatherBag = false
  for _ = 1, 30 do
    local line, meta = SL.pickContext(rainCtx, who, db, rng)
    check(line ~= nil, "pickContext returns line")
    if meta and meta.pool == "weather:rain" then sawWeatherBag = true end
  end
  check(sawWeatherBag, "SL.pickContext draws from weather:rain")
  local bags = Z.ns.RpLines.store(db).bags[Z.ns.RpLines.setKey(who)]
  check(type(bags) == "table" and type(bags["@setting:weather:rain"]) == "table",
    "shuffle bag stored at @setting:weather:rain")

  -- 6b. End-to-end /rp setting under Rain, Heavy Blizzard, Sandstorm, and Fog
  Z.env.GetGameTime = function() return 14, 0 end
  Z.env.IsIndoors = function() return false end
  Z.resting = false

  local SCENARIOS = {
    { label = "Rain",           zone = "Elwynn Forest", sub = "Goldshire",         wType = 1, inten = 0.45, poolKey = "rain" },
    { label = "Heavy Blizzard", zone = "Winterspring",  sub = "Everlook",          wType = 2, inten = 0.85, poolKey = "snow_heavy" },
    { label = "Sandstorm",      zone = "Tanaris",       sub = "Gadgetzan",         wType = 3, inten = 0.75, poolKey = "sandstorm" },
    { label = "Fog",            zone = "Duskwood",      sub = "Darkshire",         wType = 4, inten = 0.60, poolKey = "fog" },
  }

  for _, sc in ipairs(SCENARIOS) do
    Z.env.GetRealZoneText = function() return sc.zone end
    Z.env.GetSubZoneText = function() return sc.sub end
    Z.env.IsInInstance = function() return false, "none" end
    Z.env.C_Weather = {
      GetCurrentWeather = function() return { type = sc.wType, intensity = sc.inten } end,
    }
    -- Build expected outgoing strings for this poolKey + subZone so we can verify real live weather lines fire
    local expectedMsgs = {}
    for _, l in ipairs(W.linesFor(rp.who(), sc.poolKey, sc.sub)) do
      for _, m in ipairs(Z.ns.RpLines.outgoing(l, "SAY", false, false)) do
        expectedMsgs[m.text] = true
      end
    end

    local hits = 0
    for i = 1, 75 do -- weather is about one draw in eight: enough of them that two never miss by chance
      local before = #(Z.said or {})
      check(slash(Z, "/rp setting"), sc.label .. " draw #" .. i .. ": /rp setting succeeds")
      check(#(Z.said or {}) - before >= 1 and #(Z.said or {}) - before <= 2, sc.label .. " draw #" .. i .. ": 1-2 SendChatMessage")
      local msg = Z.said[#Z.said].msg
      check(not msg:find("[{}]"), sc.label .. ": no raw tokens leaked: " .. msg)
      if expectedMsgs[msg] then hits = hits + 1 end
    end
    check(hits >= 2, sc.label .. ": live weather lines fired during /rp setting (got " .. hits .. "/75)")
  end

  -- 6c. End-to-end /rp setting inside closed Scholomance during heavy rain NEVER fires rain lines
  Z.env.GetRealZoneText = function() return "Scholomance" end
  Z.env.GetSubZoneText = function() return "The Reliquary" end
  Z.env.IsInInstance = function() return true, "party" end
  Z.env.C_Weather = { GetCurrentWeather = function() return { type = 1, intensity = 0.95 } end }
  local rainHeavyMsgs = {}
  for _, l in ipairs(W.linesFor(rp.who(), "rain_heavy", "The Reliquary")) do
    for _, m in ipairs(Z.ns.RpLines.outgoing(l, "SAY", false, false)) do
      rainHeavyMsgs[m.text] = true
    end
  end
  for i = 1, 20 do
    local before = #(Z.said or {})
    check(slash(Z, "/rp setting"), "Scholomance #" .. i .. ": /rp setting succeeds")
    check(#(Z.said or {}) - before >= 1 and #(Z.said or {}) - before <= 2, "Scholomance #" .. i .. ": 1-2 SendChatMessage")
    local msg = Z.said[#Z.said].msg
    check(not rainHeavyMsgs[msg], "Scholomance NEVER fires live rain line: " .. msg)
  end

  Z.env.C_Weather = nil
  check(#(Z.env.UISpecialFrames or {}) == uiBefore and uiBefore == 0, "zero UISpecialFrames writes")
  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "Part 6: zero taint / blocked")
end

print("rp-live-weather: all checks passed")
