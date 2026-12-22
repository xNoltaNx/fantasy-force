-- Build 46 Workstream V3: Setting, Weather, Vistas & Heritage Lore for 6 New Voices
-- (explorer, refined, eccentric, zealous, grizzled, humble) across:
--   1. RpSettingLines.lua   (21 pools + TARGETED_FALLBACK = 396 new lines)
--   2. RpWeather.lua        (7 weather pools = 120 new lines)
--   3. RpVistaLines.lua     (20 named vistas + vista_any = 132 new lines)
--   4. RpRaceWorldLore.lua  (12 race-x-place pairings x 2 = 144 new lines)
--   5. RpClassWorldLore.lua (54 historic class landmarks = 324 new lines)
-- Total: 1,116 unique hand-crafted lines. Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798500000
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

local OLD_VOICES = { "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim", "jovial" }
local NEW_VOICES = { "explorer", "refined", "eccentric", "zealous", "grizzled", "humble" }
local ALL_VOICES = {}
local NEW_VOICE_SET = {}
for _, v in ipairs(OLD_VOICES) do ALL_VOICES[#ALL_VOICES + 1] = v end
for _, v in ipairs(NEW_VOICES) do
  ALL_VOICES[#ALL_VOICES + 1] = v
  NEW_VOICE_SET[v] = true
end

local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
local CHANNELS = { "SAY", "PARTY", "RAID", "GUILD" }

local function mk(name, class, race)
  local c = FakeGame.newClient({
    name = name or "Zuljin Voices",
    class = class or "MAGE",
    race = race or { "Troll", "Troll" },
    faction = "Horde",
    guild = "Fantasy Force",
    level = 60,
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "jovial" }, strength = "thick" },
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = name or "Zuljin Voices", class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  })
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(10)
  return c
end

local function makeRng(seed)
  local s = seed or 4646
  return function(n)
    s = (s * 1103515245 + 12345) % 2147483648
    local u = s / 2147483648
    if n then return math.floor(u * n) + 1 end
    return u
  end
end

local Z = mk("Zuljin V46Audit", "MAGE", { "Troll", "Troll" })
local V = Z.ns.RpVoices
local R = Z.ns.RpLines
local SL = Z.ns.RpSettingLines
local W = Z.ns.RpWeather
local VL = Z.ns.RpVistaLines
local RWL = Z.ns.RpRaceWorldLore
local CWL = Z.ns.RpClassWorldLore
local RL = Z.ns.RpRaceLines
local CL = Z.ns.RpContextLines
local EL = Z.ns.RpEnemyLore
local ZL = Z.ns.RpZoneLines
local SZ = Z.ns.RpSubZoneLines
local M = Z.ns.RpMemory
local CS = Z.ns.RpContextSignals

local uiBefore = #(Z.env.UISpecialFrames or {})

-- Allow R.who / resolveVoiceList to exercise the 6 new voices cleanly even before V1 wires V.VOICES.
local origVoiceFn = V.voice
V.voice = function(k)
  local hit = origVoiceFn(k)
  if hit then return hit end
  if NEW_VOICE_SET[k] then return { key = k, name = k } end
  return nil
end

local ANIM_OK = {}
for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
local BANNED_ANIMS = { THANK = true, APPLAUD = true, CONGRATULATE = true, SHY = true, BEG = true, CRY = true }

local GENDERED_WORDS = {
  " he ", " she ", " his ", " her ", " him ", " hers ", " himself ", " herself ",
  " sir ", " ma'am ", " madam ", " lad ", " lass ", " lads ", " lasses ",
  " brother ", " sister ", " brothers ", " sisters ",
  " man ", " woman ", " men ", " women ", " boy ", " girl ", " boys ", " girls ",
  " son ", " daughter ", " sons ", " daughters ",
}

local function checkPureAscii(tag, text)
  for b = 1, #text do
    local code = string.byte(text, b)
    check(code >= 32 and code <= 126, tag .. ": non-ASCII byte " .. code .. " in " .. text)
  end
end

local function checkGenderNeutral(tag, text)
  local lowPad = " " .. text:lower():gsub("[^%a']", " ") .. " "
  for _, g in ipairs(GENDERED_WORDS) do
    check(not lowPad:find(g, 1, true), tag .. ": gendered word (" .. g .. ") in " .. text)
  end
end

local function checkEmoteAndAnim(tag, voice, kind, text, anim)
  check(kind == "say" or kind == "emote", tag .. ": valid kind")
  check(type(text) == "string" and #text > 0, tag .. ": non-empty text")
  if kind == "emote" then
    check(text:match("^%l"), tag .. ": emote starts lowercase: " .. text)
    local q = select(2, text:gsub('"', ""))
    check(q == 0 or (q == 2 and text:sub(-1) == '"'), tag .. ": emote has 0 or 2 trailing quotes: " .. text)
  end
  if anim ~= nil then
    check(type(anim) == "string" and anim == anim:upper(), tag .. ": uppercase anim: " .. tostring(anim))
    check(ANIM_OK[anim] and not R.TALK_ANIMS[anim] and not BANNED_ANIMS[anim], tag .. ": valid anim: " .. tostring(anim))
    if anim == "FLEX" then
      check(voice ~= "refined" and voice ~= "humble" and voice ~= "grizzled", tag .. ": FLEX avoided on " .. voice)
    end
  end
end

-- ==================== 1. Source ASCII & Module VOICES Lists ==
do
  local TOUCHED = {
    ["RpSettingLines.lua"] = true,
    ["RpWeather.lua"] = true,
    ["RpVistaLines.lua"] = true,
    ["RpRaceWorldLore.lua"] = true,
    ["RpClassWorldLore.lua"] = true,
  }
  local checkedFiles = 0
  for i, fname in ipairs(ADDON_FILES) do
    if TOUCHED[fname] then
      checkedFiles = checkedFiles + 1
      local src = ADDON_SOURCES[i]
      check(type(src) == "string" and #src > 0, fname .. " source present")
      for b = 1, #src do
        local code = string.byte(src, b)
        check(code == 9 or code == 10 or code == 13 or (code >= 32 and code <= 126),
          fname .. " contains non-ASCII byte " .. code .. " at offset " .. b)
      end
    end
  end
  check(checkedFiles == 5, "audited all 5 touched addon files for pure 7-bit ASCII, got " .. checkedFiles)

  for _, mod in ipairs({
    { name = "SL.VOICES", list = SL.VOICES },
    { name = "W.VOICES", list = W.VOICES },
    { name = "VL.VOICES", list = VL.VOICES },
    { name = "CWL.VOICES", list = CWL.VOICES },
  }) do
    check(type(mod.list) == "table" and #mod.list == 13, mod.name .. " lists all 13 voices, got " .. tostring(mod.list and #mod.list))
    local has = {}
    for _, v in ipairs(mod.list) do has[v] = true end
    for _, v in ipairs(ALL_VOICES) do
      check(has[v], mod.name .. " includes " .. v)
    end
  end

  -- V.LINES[voice].setting populated for all 6 new voices with 11 static lines (incl. 2 %t targeted lines)
  for _, voice in ipairs(NEW_VOICES) do
    local list = V.LINES[voice] and V.LINES[voice].setting
    check(type(list) == "table" and #list == 11, "V.LINES." .. voice .. ".setting has 11 fallback lines, got " .. tostring(list and #list))
    local targeted = 0
    for i, e in ipairs(list) do
      check(not tostring(e[2]):find("{place}", 1, true) and not tostring(e[2]):find("{Place}", 1, true),
        "V.LINES." .. voice .. ".setting[" .. i .. "] resolves static {place}")
      if tostring(e[2]):find("%%t") then targeted = targeted + 1 end
    end
    check(targeted == 2, "V.LINES." .. voice .. ".setting has 2 targeted %t fallback lines, got " .. targeted)
  end
end

-- Collect global existing lines outside the 5 V3 modules + original 7-voice lines inside V3 modules
-- so every single one of our 1,116 new lines is strictly globally unique.
local globalSeen = {}
local function collectTree(tbl, tag, skipKey)
  if type(tbl) ~= "table" then return end
  for k, v in pairs(tbl) do
    if k ~= skipKey and type(v) == "table" then
      if type(v[1]) == "string" and type(v[2]) == "string" then
        globalSeen[v[2]] = tag .. "." .. tostring(k)
      else
        collectTree(v, tag .. "." .. tostring(k))
      end
    end
  end
end
for vKey, sits in pairs(V.LINES or {}) do
  if not NEW_VOICE_SET[vKey] then
    for sKey, list in pairs(sits) do
      if sKey ~= "setting" then collectTree(list, "V.LINES." .. vKey .. "." .. sKey) end
    end
  end
end
collectTree(RL and RL.RACE_LINES, "RL")
collectTree(CL and CL.LEVEL_LINES, "CL.LEVEL")
collectTree(CL and CL.VENDOR_LINES, "CL.VENDOR")
collectTree(CL and CL.TITLE_LINES, "CL.TITLE")
collectTree(EL and EL.BOSSES, "EL.BOSS")
collectTree(ZL and ZL.LINES, "ZL")
collectTree(SZ and SZ.LINES, "SZ")
collectTree(M and M.BOSS_LORE, "M.BOSS")
collectTree(M and M.PLACE_LORE, "M.PLACE")
collectTree(CS and CS.LINES, "CS")

-- Also index original 7-voice lines in our 5 modules so new voices never collide with them
for pKey, byVoice in pairs(SL.POOLS) do
  for _, v in ipairs(OLD_VOICES) do collectTree(byVoice[v], "SL." .. pKey .. "." .. v) end
end
for _, v in ipairs(OLD_VOICES) do collectTree(SL.TARGETED_FALLBACK[v], "SL.FALLBACK." .. v) end
for pKey, byVoice in pairs(W.POOLS) do
  for _, v in ipairs(OLD_VOICES) do collectTree(byVoice[v], "W." .. pKey .. "." .. v) end
end
for vKey, byVoice in pairs(VL.LINES) do
  for _, v in ipairs(OLD_VOICES) do collectTree(byVoice[v], "VL." .. vKey .. "." .. v) end
end
for pKey, byVoice in pairs(RWL.LINES) do
  for _, v in ipairs(OLD_VOICES) do collectTree(byVoice[v], "RWL." .. pKey .. "." .. v) end
end
for pKey, place in pairs(CWL.PLACES) do
  for _, v in ipairs(OLD_VOICES) do collectTree(place.lines[v], "CWL." .. pKey .. "." .. v) end
end

local function registerUnique(tag, text)
  check(not globalSeen[text], tag .. ": duplicate text (also in " .. tostring(globalSeen[text]) .. "): " .. text)
  globalSeen[text] = tag
end

-- ==================== 2. RpSettingLines.lua (21 Pools + TARGETED_FALLBACK x 6 Voices = 396 Lines) ==
local slCount = 0
do
  local HOLIDAY_POOLS = {
    "winter_veil", "lunar_festival", "love_is_in_the_air", "noblegarden",
    "midsummer", "brewfest", "hallows_end", "pilgrims_bounty",
  }
  local HOLIDAY_SET = {}
  for _, h in ipairs(HOLIDAY_POOLS) do HOLIDAY_SET[h] = true end
  local ALL_SL_POOLS = {
    "winter_veil", "lunar_festival", "love_is_in_the_air", "noblegarden",
    "midsummer", "brewfest", "hallows_end", "pilgrims_bounty",
    "winter", "spring", "summer", "autumn",
    "dawn", "midday", "dusk", "night",
    "dungeon_depths", "city_hearth", "wild_road", "group_camaraderie", "nearby_friends",
  }
  local LONG_PLACE = "The Temple of Ahn'Qiraj: Hive Undergrounds"
  local ALLIES4 = { "Zuljin", "Kaelen", "Baine", "Sylva" }

  for _, poolKey in ipairs(ALL_SL_POOLS) do
    local pool = SL.POOLS[poolKey]
    check(type(pool) == "table", "SL.POOLS." .. poolKey .. " exists")
    local wantCount = poolKey == "winter_veil" and 4 or 3
    for _, voice in ipairs(NEW_VOICES) do
      local list = pool[voice]
      check(type(list) == "table" and #list == wantCount,
        "SL." .. poolKey .. "." .. voice .. ": want " .. wantCount .. " lines, got " .. tostring(list and #list))
      local says, emotes, indoorCount, placeCount = 0, 0, 0, 0
      for i, e in ipairs(list) do
        slCount = slCount + 1
        local tag = "SL." .. poolKey .. "." .. voice .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        if kind == "say" then says = says + 1 else emotes = emotes + 1 end
        checkEmoteAndAnim(tag, voice, kind, text, anim)
        checkPureAscii(tag, text)
        checkGenderNeutral(tag, text)
        registerUnique(tag, text)
        check(not text:find("%%t"), tag .. ": ambient setting line must not require %t: " .. text)
        if not R.isOutdoorLine(e) and SL.isIndoorSafe(e) then indoorCount = indoorCount + 1 end
        if text:find("{place}", 1, true) or text:find("{Place}", 1, true) then placeCount = placeCount + 1 end

        if poolKey == "dungeon_depths" or poolKey == "group_camaraderie" or poolKey == "nearby_friends" then
          check(not R.isOutdoorLine(e) and SL.isIndoorSafe(e), tag .. ": must be indoor-safe: " .. text)
        end
        if poolKey == "nearby_friends" then
          check(text:find("{allies}", 1, true) ~= nil, tag .. ": nearby_friends must use {allies}: " .. text)
        end

        for _, race in ipairs(RACES) do
          for _, strength in ipairs({ "light", "thick" }) do
            local who = { voice = voice, race = race, strength = strength, raceName = "Night Elf", class = "MAGE" }
            local shaped = SL.formatLine(e, who, { subZone = LONG_PLACE, zone = "Ahn'Qiraj", nearbyAllies = ALLIES4 })
            check(shaped ~= nil, tag .. " (" .. race .. "/" .. strength .. "): formatLine returned nil")
            check(not shaped.text:find("[{}]"), tag .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. shaped.text)
            checkPureAscii(tag .. " shaped", shaped.text)
            if text:find("{place}", 1, true) then
              check(shaped.text:find(LONG_PLACE, 1, true) ~= nil, tag .. ": {place} mangled by " .. race .. "/" .. strength .. ": " .. shaped.text)
            end
            if text:find("{allies}", 1, true) then
              check(shaped.text:find("Zuljin, Kaelen, Baine, and the rest of the crew", 1, true) ~= nil,
                tag .. ": {allies} mangled by " .. race .. "/" .. strength .. ": " .. shaped.text)
            end
            check(#shaped.text <= R.LIMIT, tag .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #shaped.text .. "): " .. shaped.text)
            check(R.problem(shaped) == nil, tag .. ": R.problem: " .. tostring(R.problem(shaped)))
            for _, ch in ipairs(CHANNELS) do
              local out = R.outgoing(shaped, ch, false, false)
              check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT),
                tag .. " (" .. race .. "/" .. strength .. "/" .. ch .. "): 1 msg <= 255B")
            end
          end
        end
      end
      check(says >= 1 and emotes >= 1, "SL." .. poolKey .. "." .. voice .. ": mix of say & emote")
      if poolKey == "wild_road" then
        check(placeCount >= 2, "SL.wild_road." .. voice .. ": >= 2 {place} lines, got " .. placeCount)
      end
      if HOLIDAY_SET[poolKey] or poolKey == "night" then
        check(indoorCount >= 2, "SL." .. poolKey .. "." .. voice .. ": >= 2 indoor-safe lines, got " .. indoorCount)
      end
    end
  end

  -- TARGETED_FALLBACK x 6 new voices
  for _, voice in ipairs(NEW_VOICES) do
    local list = SL.TARGETED_FALLBACK[voice]
    check(type(list) == "table" and #list == 2, "SL.TARGETED_FALLBACK." .. voice .. ": want 2 lines")
    local says, emotes = 0, 0
    for i, e in ipairs(list) do
      slCount = slCount + 1
      local tag = "SL.TARGETED_FALLBACK." .. voice .. "[" .. i .. "]"
      local kind, text, anim = e[1], e[2], e[3]
      if kind == "say" then says = says + 1 else emotes = emotes + 1 end
      checkEmoteAndAnim(tag, voice, kind, text, anim)
      checkPureAscii(tag, text)
      checkGenderNeutral(tag, text)
      registerUnique(tag, text)
      check(text:find("%%t") ~= nil, tag .. ": targeted fallback must contain %t")
      for _, race in ipairs(RACES) do
        for _, strength in ipairs({ "light", "thick" }) do
          local shaped = V.make(text, race, strength, "Night Elf", nil, "MAGE")
          local expanded = R.withTarget(shaped, "Alexstrasza")
          check(not expanded:find("[{}]"), tag .. ": unresolved token: " .. expanded)
          check(#expanded <= R.LIMIT, tag .. ": <= 253B (" .. #expanded .. "): " .. expanded)
          local obj = { kind = kind, text = expanded, anim = anim }
          check(R.problem(obj) == nil, tag .. ": R.problem: " .. tostring(R.problem(obj)))
          for _, ch in ipairs(CHANNELS) do
            local out = R.outgoing(obj, ch, false, false)
            check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT), tag .. "/" .. ch .. ": 1-2 msgs <= 255B")
          end
        end
      end
    end
    check(says == 1 and emotes == 1, "SL.TARGETED_FALLBACK." .. voice .. ": 1 say + 1 emote")
  end

  -- End-to-end SL.eligiblePools & SL.pickContext for all 6 new voices (indoors + outdoors)
  local rng = makeRng(2026)
  for _, voice in ipairs(NEW_VOICES) do
    local who = { voice = voice, race = "troll", strength = "thick", class = "MAGE", raceName = "Troll" }
    local instCtx = {
      hour = 23, month = 12, day = 20,
      zone = "Stratholme", subZone = "Crusaders' Square", zoneKey = "stratholme",
      inInstance = true, resting = false, inGroup = true, isGuildGroup = true,
      nearbyAllies = { "Baine", "Thrall" },
    }
    local pools = SL.eligiblePools(instCtx, who)
    local byKey = {}
    for _, p in ipairs(pools) do byKey[p.key] = p end
    check(byKey.dungeon_depths and byKey.group_camaraderie and byKey.nearby_friends and byKey.winter_veil and byKey.night,
      "SL.eligiblePools indoors active for " .. voice)
    -- Verify dungeon_depths uses THIS voice's lines (not jovial fallback)
    local ownDungeon = SL.formatLine(SL.POOLS.dungeon_depths[voice][1], who, instCtx)
    check(byKey.dungeon_depths.lines[1].text == ownDungeon.text,
      "SL.eligiblePools uses distinct " .. voice .. " lines, not fallback")
    local db = {}
    for d = 1, 20 do
      local line = SL.pickContext(instCtx, who, db, rng)
      check(line and not R.isOutdoorLine(line) and SL.isIndoorSafe(line),
        voice .. " indoor pick #" .. d .. " stayed indoor-safe: " .. tostring(line and line.text))
    end
  end

  check(slCount == 396, "expected 396 new RpSettingLines lines, got " .. slCount)
end

-- ==================== 3. RpWeather.lua (7 Weather Pools x 6 Voices = 120 Lines) ==
local wCount = 0
do
  local W_POOLS = {
    { key = "rain", n = 3 },
    { key = "rain_heavy", n = 3 },
    { key = "snow", n = 3 },
    { key = "snow_heavy", n = 3 },
    { key = "sandstorm", n = 3 },
    { key = "fog", n = 3 },
    { key = "clear", n = 2 },
  }
  local LONG_PLACE = "The Crossroads"

  for _, spec in ipairs(W_POOLS) do
    local pool = W.POOLS[spec.key]
    check(type(pool) == "table", "W.POOLS." .. spec.key .. " exists")
    for _, voice in ipairs(NEW_VOICES) do
      local list = pool[voice]
      check(type(list) == "table" and #list == spec.n,
        "W." .. spec.key .. "." .. voice .. ": want " .. spec.n .. ", got " .. tostring(list and #list))
      local says, emotes = 0, 0
      for i, e in ipairs(list) do
        wCount = wCount + 1
        local tag = "W." .. spec.key .. "." .. voice .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        if kind == "say" then says = says + 1 else emotes = emotes + 1 end
        checkEmoteAndAnim(tag, voice, kind, text, anim)
        checkPureAscii(tag, text)
        checkGenderNeutral(tag, text)
        registerUnique(tag, text)
        check(not text:find("%%t"), tag .. ": weather line must not require %t")
      end
      check(says >= 1 and emotes >= 1, "W." .. spec.key .. "." .. voice .. ": mix of say & emote")

      local jovSample = W.linesFor({ voice = "jovial", race = "plain", strength = "light", class = "MAGE" }, spec.key, LONG_PLACE)[1].text
      local ownSample = W.linesFor({ voice = voice, race = "plain", strength = "light", class = "MAGE" }, spec.key, LONG_PLACE)[1].text
      check(ownSample ~= jovSample, "W.linesFor(" .. voice .. ", " .. spec.key .. ") returns distinct voice, not jovial fallback")

      for _, race in ipairs(RACES) do
        for _, strength in ipairs({ "light", "thick" }) do
          local who = { voice = voice, race = race, strength = strength, class = "MAGE", raceName = "Night Elf" }
          local shaped = W.linesFor(who, spec.key, LONG_PLACE)
          check(#shaped == spec.n, "W.linesFor count mismatch for " .. spec.key .. "." .. voice)
          for i, obj in ipairs(shaped) do
            local tag = "W." .. spec.key .. "." .. voice .. "[" .. i .. "] (" .. race .. "/" .. strength .. ")"
            check(not obj.text:find("[{}]"), tag .. ": unresolved token: " .. obj.text)
            checkPureAscii(tag, obj.text)
            if list[i][2]:find("{place}", 1, true) then
              check(obj.text:find(LONG_PLACE, 1, true) ~= nil, tag .. ": {place} mangled: " .. obj.text)
              check(not obj.text:find("Da Crossroads", 1, true), tag .. ": troll accent leaked into {place}: " .. obj.text)
            end
            check(#obj.text <= R.LIMIT, tag .. ": <= 253B (" .. #obj.text .. "): " .. obj.text)
            check(R.problem(obj) == nil, tag .. ": R.problem: " .. tostring(R.problem(obj)))
            for _, ch in ipairs(CHANNELS) do
              local out = R.outgoing(obj, ch, false, false)
              check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT), tag .. "/" .. ch .. ": 1 msg <= 255B")
            end
          end
        end
      end
    end
  end

  check(wCount == 120, "expected 120 new RpWeather lines, got " .. wCount)
end

-- ==================== 4. RpVistaLines.lua (20 Named Vistas + vista_any x 6 Voices = 132 Lines) ==
local vlCount = 0
do
  local WEATHER_PATTERNS = {
    "%f[%a]rain%f[%A]", "%f[%a]raining%f[%A]", "%f[%a]rainy%f[%A]", "%f[%a]rainfall%f[%A]",
    "%f[%a]rainstorm%f[%A]", "%f[%a]downpour%f[%A]", "%f[%a]drizzle%f[%A]",
    "%f[%a]snowstorm%f[%A]", "%f[%a]snowstorms%f[%A]", "%f[%a]snowing%f[%A]",
    "%f[%a]snowfall%f[%A]", "%f[%a]snowflakes%f[%A]", "%f[%a]blizzard%f[%A]", "%f[%a]blizzards%f[%A]",
    "%f[%a]sandstorm%f[%A]", "%f[%a]sandstorms%f[%A]", "%f[%a]thunderstorm%f[%A]", "%f[%a]thunderstorms%f[%A]",
    "%f[%a]hailstorm%f[%A]", "%f[%a]sleet%f[%A]", "%f[%a]monsoon%f[%A]", "%f[%a]lightning%f[%A]",
  }
  local ALL_VISTAS = {}
  for _, v in ipairs(VL.VISTAS) do ALL_VISTAS[#ALL_VISTAS + 1] = v.key end
  ALL_VISTAS[#ALL_VISTAS + 1] = "vista_any"
  local LONG_PLACE = "The Temple of Ahn'Qiraj: Hive Undergrounds"

  for _, vKey in ipairs(ALL_VISTAS) do
    local byVoice = VL.LINES[vKey]
    check(type(byVoice) == "table", "VL.LINES." .. vKey .. " exists")
    local wantCount = vKey == "vista_any" and 2 or 1
    for _, voice in ipairs(NEW_VOICES) do
      local list = byVoice[voice]
      check(type(list) == "table" and #list == wantCount,
        "VL." .. vKey .. "." .. voice .. ": want " .. wantCount .. ", got " .. tostring(list and #list))
      local says, emotes = 0, 0
      for i, e in ipairs(list) do
        vlCount = vlCount + 1
        local tag = "VL." .. vKey .. "." .. voice .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        if kind == "say" then says = says + 1 else emotes = emotes + 1 end
        checkEmoteAndAnim(tag, voice, kind, text, anim)
        checkPureAscii(tag, text)
        checkGenderNeutral(tag, text)
        registerUnique(tag, text)
        check(not text:find("%%t"), tag .. ": vista line must not require %t")
        local lowText = text:lower()
        for _, wp in ipairs(WEATHER_PATTERNS) do
          check(not lowText:find(wp), tag .. ": weather word (" .. wp .. ") forbidden in vista: " .. text)
        end
        if vKey == "vista_any" then
          check(text:find("{place}", 1, true) ~= nil or text:find("{Place}", 1, true) ~= nil,
            tag .. ": vista_any must use {place}/{Place}: " .. text)
        end
      end
      if vKey == "vista_any" then
        check(says == 1 and emotes == 1, "VL.vista_any." .. voice .. ": 1 say + 1 emote")
      end

      local jovText = VL.linesFor({ voice = "jovial", race = "plain", strength = "light" }, vKey, { subZone = "The Crossroads" })[1].text
      local ownText = VL.linesFor({ voice = voice, race = "plain", strength = "light" }, vKey, { subZone = "The Crossroads" })[1].text
      check(ownText ~= jovText, "VL.linesFor(" .. voice .. ", " .. vKey .. ") returns distinct voice")

      for _, race in ipairs(RACES) do
        for _, strength in ipairs({ "light", "thick" }) do
          local who = { voice = voice, race = race, strength = strength, raceName = "Night Elf", class = "MAGE" }
          local shaped = VL.linesFor(who, vKey, { subZone = LONG_PLACE, zone = "Ahn'Qiraj", inInstance = false })
          -- a Forsaken never says a line of breath or heartbeat (R.isLivingOnlyLine), so theirs may be fewer
          local want = wantCount
          if race == "undead" then
            for _, e in ipairs(VL.LINES[vKey][voice]) do if R.isLivingOnlyLine(e) then want = want - 1 end end
          end
          check(#shaped == want, "VL.linesFor(" .. race .. ", " .. voice .. ", " .. vKey .. "): " .. #shaped .. " lines, want " .. want)
          for i, obj in ipairs(shaped) do
            local tag = "VL." .. vKey .. "." .. voice .. "[" .. i .. "] (" .. race .. "/" .. strength .. ")"
            check(not obj.text:find("[{}]"), tag .. ": unresolved token: " .. obj.text)
            checkPureAscii(tag, obj.text)
            if vKey == "vista_any" then
              check(obj.text:find(LONG_PLACE, 1, true) ~= nil, tag .. ": {place} mangled: " .. obj.text)
            end
            check(#obj.text <= R.LIMIT, tag .. ": <= 253B (" .. #obj.text .. "): " .. obj.text)
            check(R.problem(obj) == nil, tag .. ": R.problem: " .. tostring(R.problem(obj)))
            for _, ch in ipairs(CHANNELS) do
              local out = R.outgoing(obj, ch, false, false)
              check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT), tag .. "/" .. ch .. ": 1 msg <= 255B")
            end
          end
        end
      end
    end
  end

  check(vlCount == 132, "expected 132 new RpVistaLines lines, got " .. vlCount)
end

-- ==================== 5. RpRaceWorldLore.lua (12 Pairs x 6 Voices x 2 = 144 Lines) ==
local rwlCount = 0
do
  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  VALID_TOKENS.spec = true
  VALID_TOKENS.school = true
  VALID_TOKENS.zone = true

  local FAKE_DIALECT = {
    "%f[%a]mon%f[%A]", "%f[%a]da%f[%A]", "%f[%a]dis%f[%A]", "%f[%a]dat%f[%A]",
    "%f[%a]dey%f[%A]", "%f[%a]ya%f[%A]", "%f[%a]t'ing%f[%A]", "%f[%a]ting%f[%A]",
    "%f[%a]brudda%f[%A]", "%f[%a]sista%f[%A]",
  }
  local ZONE28 = "The Temple of Atal'Hakkar Jr"

  for _, pairKey in ipairs(RWL.PAIRS) do
    local byVoice = RWL.LINES[pairKey]
    check(type(byVoice) == "table", "RWL.LINES." .. pairKey .. " exists")
    for _, voice in ipairs(NEW_VOICES) do
      local list = byVoice[voice]
      check(type(list) == "table" and #list == 2,
        "RWL." .. pairKey .. "." .. voice .. ": want 2 lines, got " .. tostring(list and #list))
      local says, emotes = 0, 0
      for i, e in ipairs(list) do
        rwlCount = rwlCount + 1
        local tag = "RWL." .. pairKey .. "." .. voice .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        if kind == "say" then says = says + 1 else emotes = emotes + 1 end
        checkEmoteAndAnim(tag, voice, kind, text, anim)
        checkPureAscii(tag, text)
        checkGenderNeutral(tag, text)
        registerUnique(tag, text)
        check(not text:find("%%t"), tag .. ": RWL line must not contain %t")
        for tok in text:gmatch("{(%a+)}") do
          check(VALID_TOKENS[tok:lower()], tag .. ": unknown token {" .. tok .. "}")
        end
        if pairKey:sub(1, 6) == "troll_" then
          local low = text:lower()
          for _, pat in ipairs(FAKE_DIALECT) do
            check(not low:find(pat), tag .. ": troll_* must be plain English, found " .. pat .. ": " .. text)
          end
        end
        check(R.isOutdoorLine(text) == false, tag .. ": must be indoor-safe: " .. text)

        for _, race in ipairs(RACES) do
          for _, strength in ipairs({ "light", "thick" }) do
            local shaped = V.make(text, race, strength, "Night Elf")
            local expanded = R.withTarget(shaped, nil, nil, ZONE28)
            check(not expanded:find("[{}]"), tag .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. expanded)
            checkPureAscii(tag .. " shaped", expanded)
            check(#expanded <= R.LIMIT, tag .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #expanded .. "): " .. expanded)
            local obj = { kind = kind, text = expanded, anim = anim }
            check(R.problem(obj) == nil, tag .. ": R.problem: " .. tostring(R.problem(obj)))
            for _, ch in ipairs(CHANNELS) do
              local out = R.outgoing(obj, ch, false, false)
              check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT), tag .. "/" .. ch .. ": 1 msg <= 255B")
            end
          end
        end
      end
      check(says == 1 and emotes == 1, "RWL." .. pairKey .. "." .. voice .. ": 1 say + 1 emote")

      local jovLine = RWL.linesFor({ voice = "jovial", race = "troll", strength = "light" }, pairKey)[1].text
      local ownLine = RWL.linesFor({ voice = voice, race = "troll", strength = "light" }, pairKey)[1].text
      check(ownLine ~= jovLine, "RWL.linesFor(" .. voice .. ", " .. pairKey .. ") returns distinct voice")
    end
  end

  check(rwlCount == 168, "expected 168 new RpRaceWorldLore lines (14 pairs x 6 voices x 2), got " .. rwlCount)
end

-- ==================== 6. RpClassWorldLore.lua (54 Landmarks x 6 Voices = 324 Lines) ==
local cwlCount = 0
do
  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  VALID_TOKENS.zone = true
  VALID_TOKENS.subzone = true
  VALID_TOKENS.place = true

  local INDOOR_FORBIDDEN = {
    "%f[%a]sky%f[%A]", "%f[%a]skies%f[%A]",
    "%f[%a]sunshine%f[%A]", "%f[%a]sunlit%f[%A]", "%f[%a]sunlight%f[%A]",
    "%f[%a]breeze%f[%A]", "%f[%a]breezes%f[%A]",
    "%f[%a]rainfall%f[%A]", "%f[%a]rainstorm%f[%A]",
    "%f[%a]snowfall%f[%A]", "%f[%a]clouds%f[%A]",
    "%f[%a]moonlight%f[%A]", "%f[%a]starlight%f[%A]",
    "%f[%a]campfire%f[%A]", "%f[%a]tavern%f[%A]", "%f[%a]inn%f[%A]", "%f[%a]alehouse%f[%A]",
  }
  local LORE_FORBIDDEN = {
    "rage winterchill", "anetheron", "kaz'rogal", "azgalor",
    "molten core", "naxxramas", "archimonde's wave", "caverns of time",
  }

  local sayTotal, emoteTotal = 0, 0
  for _, cls in ipairs(CWL.CLASSES) do
    local order = CWL.CLASS_ORDER[cls]
    -- six each, and the Forever 1.60.1 race place a mage, a shaman and a paladin have on top
    local want = (cls == "MAGE" or cls == "SHAMAN" or cls == "PALADIN") and 7 or 6
    check(type(order) == "table" and #order == want, "CWL.CLASS_ORDER." .. cls .. " has " .. want .. " places")
    for _, placeKey in ipairs(order) do
      local place = CWL.PLACES[placeKey]
      check(type(place) == "table", "CWL.PLACES." .. placeKey .. " exists")
      for _, voice in ipairs(NEW_VOICES) do
        local list = place.lines[voice]
        check(type(list) == "table" and #list == 1,
          "CWL." .. placeKey .. "." .. voice .. ": want 1 line, got " .. tostring(list and #list))
        local e = list[1]
        cwlCount = cwlCount + 1
        local tag = "CWL." .. placeKey .. "." .. voice
        local kind, text, anim = e[1], e[2], e[3]
        if kind == "say" then sayTotal = sayTotal + 1 else emoteTotal = emoteTotal + 1 end
        checkEmoteAndAnim(tag, voice, kind, text, anim)
        checkPureAscii(tag, text)
        checkGenderNeutral(tag, text)
        registerUnique(tag, text)
        check(not text:find("%%t"), tag .. ": CWL line must not contain %t")
        for tok in text:gmatch("{(%a+)}") do
          check(VALID_TOKENS[tok:lower()], tag .. ": unknown token {" .. tok .. "}")
        end
        local low = text:lower()
        for _, badLore in ipairs(LORE_FORBIDDEN) do
          check(not low:find(badLore, 1, true), tag .. ": forbidden WoW Forever lore (" .. badLore .. "): " .. text)
        end
        if place.indoorSafe then
          check(R.isOutdoorLine(text) == false, tag .. ": indoor-capable place triggers R.isOutdoorLine: " .. text)
          for _, pat in ipairs(INDOOR_FORBIDDEN) do
            check(not low:find(pat), tag .. ": indoor-capable place uses forbidden outdoor word (" .. pat .. "): " .. text)
          end
        end

        local honLine = CWL.linesFor({ voice = "honorable", race = "plain", strength = "light", class = cls }, placeKey)[1].text
        local ownLine = CWL.linesFor({ voice = voice, race = "plain", strength = "light", class = cls }, placeKey)[1].text
        check(ownLine ~= honLine, "CWL.linesFor(" .. voice .. ", " .. placeKey .. ") returns distinct voice")

        for _, race in ipairs(RACES) do
          for _, strength in ipairs({ "light", "thick" }) do
            local shaped = V.make(text, race, strength, "Human", nil, cls)
            local expanded = R.withTarget(shaped, nil, nil, { zone = "Eastern Plaguelands", subZone = "Light's Hope Chapel", inInstance = place.indoorSafe })
            check(not expanded:find("[{}]"), tag .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. expanded)
            checkPureAscii(tag .. " shaped", expanded)
            if place.indoorSafe then
              check(R.isOutdoorLine(expanded) == false, tag .. " (" .. race .. "/" .. strength .. "): triggers R.isOutdoorLine after shaping: " .. expanded)
            end
            check(#expanded <= R.LIMIT, tag .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #expanded .. "): " .. expanded)
            local obj = { kind = kind, text = expanded, anim = anim }
            check(R.problem(obj) == nil, tag .. ": R.problem: " .. tostring(R.problem(obj)))
            for _, ch in ipairs(CHANNELS) do
              local outTalk = R.outgoing(obj, ch, false, false)
              check(#outTalk >= 1 and #outTalk <= 2 and #outTalk[1].text <= R.CHAT_LIMIT and (not outTalk[2] or #outTalk[2].text <= R.CHAT_LIMIT), tag .. "/" .. ch .. " talk: 1-2 msgs <= 255B")
              local outCast = R.outgoing(obj, ch, false, true)
              check(#outCast >= 1 and #outCast <= 2 and #outCast[1].text <= R.CHAT_LIMIT and (not outCast[2] or #outCast[2].text <= R.CHAT_LIMIT), tag .. "/" .. ch .. " cast: 1-2 msgs <= 255B")
            end
          end
        end
      end
    end
  end

  check(cwlCount == 342, "expected 342 new RpClassWorldLore lines (57 places x 6 voices), got " .. cwlCount)
  check(sayTotal >= 100 and emoteTotal >= 100,
    "CWL new lines healthy mix of say & emote (say=" .. sayTotal .. ", emote=" .. emoteTotal .. ")")
end

V.voice = origVoiceFn

local grandTotal = slCount + wCount + vlCount + rwlCount + cwlCount
check(grandTotal == 1158, "expected 1158 total new Build 46 V3 lines, got " .. grandTotal)
check(#(Z.env.UISpecialFrames or {}) == uiBefore and uiBefore == 0, "zero UISpecialFrames writes")
check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))

print("v46-voices-setting-lore: all checks passed (" .. grandTotal .. " new lines audited)")
