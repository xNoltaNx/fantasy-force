-- Pass 3 Stream C regression test: Climate Gate for Seasons/Holidays, Vibe/Setting/Weather Weapon Filter,
-- Wild Road Grammar, Blind-Sample Friction Fixes, Classic+ Holiday Lore Hygiene, and Undercity/Ironforge Vistas.
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1793200000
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

local ALL13 = {
  "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim", "jovial",
  "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}
local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }

local function mk(name, class, extra)
  local opts = {
    name = name or "Zuljin StreamC", class = class or "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } },
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name or "Zuljin StreamC", class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function makeRng(seed)
  local s = seed or 424242
  return function(n)
    s = (s * 1103515245 + 12345) % 2147483648
    local u = s / 2147483648
    if n then return math.floor(u * n) + 1 end
    return u
  end
end

local function checkAscii(tag, s)
  for b = 1, #s do
    local code = string.byte(s, b)
    check(code == 9 or code == 10 or code == 13 or (code >= 32 and code <= 126),
      tag .. ": non-ASCII byte " .. code)
  end
end

-- ==================== 1. Source ASCII & Lore Hygiene Across All 3 Owned Files ==
do
  local owned = {
    ["RpSettingLines.lua"] = true,
    ["RpVistaLines.lua"] = true,
    ["RpWeather.lua"] = true,
  }
  local seen = 0
  for i, f in ipairs(ADDON_FILES) do
    if owned[f] then
      seen = seen + 1
      local src = ADDON_SOURCES[i]
      checkAscii(f, src)
      if f == "RpSettingLines.lua" then
        check(not src:lower():find("headless horseman", 1, true), "0 Headless Horseman mentions in RpSettingLines.lua")
        check(not src:lower():find("horseman", 1, true), "0 Horseman mentions in RpSettingLines.lua")
      end
    end
  end
  check(seen == 3, "verified all 3 owned files in TOC")
end

local Z = mk("Zuljin R3", "MAGE")
local SL = Z.ns.RpSettingLines
local VL = Z.ns.RpVistaLines
local W = Z.ns.RpWeather
local R = Z.ns.RpLines
local V = Z.ns.RpVoices
local S = Z.ns.rpContextSmart

-- ==================== 2. P0-1 Climate Table & Gate (Hot, Temperate, Snow) + 26 Neutral Winter Lines ==
do
  -- Zone classification
  for _, z in ipairs({ "Dun Morogh", "Winterspring", "Alterac Mountains", "Alterac Valley", "Ironforge" }) do
    check(SL.zoneClimate({ zone = z }) == "snow", z .. " classified as snow")
  end
  for _, z in ipairs({
    "Durotar", "The Barrens", "Tanaris", "Silithus", "Badlands", "Desolace", "Thousand Needles",
    "Searing Gorge", "Burning Steppes", "Blasted Lands", "Stranglethorn Vale", "Un'Goro Crater",
    "Feralas", "Orgrimmar", "Molten Core", "Blackwing Lair", "Zul'Gurub", "Ruins of Ahn'Qiraj",
    "Temple of Ahn'Qiraj", "AQ20", "AQ40",
  }) do
    check(SL.zoneClimate({ zone = z }) == "hot", z .. " classified as hot")
  end
  for _, z in ipairs({ "Elwynn Forest", "Westfall", "Felwood", "Tirisfal Glades", "Duskwood", "Ashenvale" }) do
    check(SL.zoneClimate({ zone = z }) == "temperate", z .. " classified as temperate")
  end

  local HOT_BAD = {
    "%f[%a]snow%f[%A]", "%f[%a]snowy%f[%A]", "%f[%a]snowfall%f[%A]", "%f[%a]snowflake%f[%A]", "%f[%a]snowflakes%f[%A]",
    "%f[%a]frost%f[%A]", "%f[%a]frosted%f[%A]", "%f[%a]frosty%f[%A]",
    "%f[%a]ice%f[%A]", "%f[%a]icy%f[%A]", "%f[%a]icicle%f[%A]", "%f[%a]icicles%f[%A]", "%f[%a]frozen%f[%A]", "%f[%a]freezing%f[%A]",
    "%f[%a]cold%f[%A]", "%f[%a]colder%f[%A]", "%f[%a]coldest%f[%A]",
    "%f[%a]chill%f[%A]", "%f[%a]chills%f[%A]", "%f[%a]chilly%f[%A]",
    "%f[%a]leaves%f[%A]", "%f[%a]leaf%f[%A]", "%f[%a]foliage%f[%A]",
  }
  local SNOW_GROUND_BAD = {
    "%f[%a]snow%f[%A]", "%f[%a]snowy%f[%A]", "%f[%a]snowfall%f[%A]", "%f[%a]snowflake%f[%A]", "%f[%a]snowflakes%f[%A]",
    "%f[%a]frost%f[%A]", "%f[%a]frosted%f[%A]", "%f[%a]frosty%f[%A]",
    "%f[%a]ice%f[%A]", "%f[%a]icy%f[%A]", "%f[%a]icicle%f[%A]", "%f[%a]icicles%f[%A]", "%f[%a]frozen%f[%A]", "%f[%a]freezing%f[%A]",
  }

  local function assertNoneMatch(tag, lines, pats)
    for _, l in ipairs(lines) do
      local low = l.text:lower()
      for _, pat in ipairs(pats) do
        check(not low:find(pat), tag .. " matched forbidden pattern (" .. pat .. "): " .. l.text)
      end
    end
  end

  -- Hot zones: 0 snow/frost/ice/cold/chill/autumn-leaves in winter, Winter Veil, and autumn across all 13 voices
  for _, z in ipairs({ "Stranglethorn Vale", "Tanaris", "Silithus", "Searing Gorge", "Thousand Needles" }) do
    for _, voice in ipairs(ALL13) do
      local who = { voice = voice, race = "plain", strength = "light", class = "MAGE", raceName = "Human" }
      -- Winter + Winter Veil (Dec 20)
      local poolsW = SL.eligiblePools({ hour = 14, month = 12, day = 20, zone = z, subZone = "", inInstance = false }, who)
      local mapW = {}
      for _, p in ipairs(poolsW) do mapW[p.key] = p.lines end
      check(mapW.winter and #mapW.winter >= 2, z .. "/" .. voice .. ": winter pool stays deep (>= 2 neutral lines)")
      check(mapW.winter_veil and #mapW.winter_veil >= 2, z .. "/" .. voice .. ": winter_veil pool stays deep (>= 2 lines)")
      assertNoneMatch(z .. "/" .. voice .. "/winter", mapW.winter, HOT_BAD)
      assertNoneMatch(z .. "/" .. voice .. "/winter_veil", mapW.winter_veil, HOT_BAD)

      -- Autumn (Oct 10)
      local poolsA = SL.eligiblePools({ hour = 14, month = 10, day = 10, zone = z, subZone = "", inInstance = false }, who)
      local mapA = {}
      for _, p in ipairs(poolsA) do mapA[p.key] = p.lines end
      if mapA.autumn then
        assertNoneMatch(z .. "/" .. voice .. "/autumn", mapA.autumn, HOT_BAD)
      end
    end
  end

  -- Temperate clear weather: 0 snow/frost/ice on the ground in Elwynn, Westfall, Felwood
  for _, z in ipairs({ "Elwynn Forest", "Westfall", "Felwood" }) do
    for _, voice in ipairs(ALL13) do
      local who = { voice = voice, race = "plain", strength = "light", class = "MAGE", raceName = "Human" }
      local pools = SL.eligiblePools({
        hour = 14, month = 12, day = 20, zone = z, subZone = "", inInstance = false,
        weather = { kind = "clear", intensity = 0, poolKey = "clear" },
      }, who)
      local map = {}
      for _, p in ipairs(pools) do map[p.key] = p.lines end
      check(map.winter and #map.winter >= 2, z .. "/" .. voice .. ": temperate winter pool has >= 2 lines")
      assertNoneMatch(z .. "/" .. voice .. "/winter-clear", map.winter, SNOW_GROUND_BAD)
      assertNoneMatch(z .. "/" .. voice .. "/wv-clear", map.winter_veil, SNOW_GROUND_BAD)
    end
  end

  -- Temperate WITH active snow weather DOES allow snow/frost winter lines again
  local elwynnSnow = SL.eligiblePools({
    hour = 14, month = 12, day = 20, zone = "Elwynn Forest", subZone = "", inInstance = false,
    weather = { kind = "snow", intensity = 0.5, poolKey = "snow" },
  }, { voice = "honorable", race = "plain", strength = "light", class = "MAGE" })
  local esWin
  for _, p in ipairs(elwynnSnow) do if p.key == "winter" then esWin = p.lines end end
  check(esWin and #esWin == 5, "temperate with active snow weather includes all 5 winter lines, got " .. tostring(esWin and #esWin))

  -- Snow zone (Winterspring) includes all 5 winter lines (3 winter + 2 neutral)
  local wsPools = SL.eligiblePools({
    hour = 14, month = 12, day = 20, zone = "Winterspring", subZone = "Everlook", inInstance = false,
  }, { voice = "honorable", race = "plain", strength = "light", class = "MAGE" })
  local wsWin
  for _, p in ipairs(wsPools) do if p.key == "winter" then wsWin = p.lines end end
  check(wsWin and #wsWin == 5, "Winterspring includes all 5 winter lines, got " .. tostring(wsWin and #wsWin))

  -- Audit all 26 SL.WINTER_NEUTRAL lines exhaustively
  check(type(SL.WINTER_NEUTRAL) == "table", "SL.WINTER_NEUTRAL table exported")
  local neutralCount, neutralSeen = 0, {}
  local eqStaff = { kind = "staff", held = { staff = true }, noWeapon = false }
  local eqCat = { kind = "unarmed", held = {}, noWeapon = true, shifted = true, form = "cat" }
  for _, voice in ipairs(ALL13) do
    local list = SL.WINTER_NEUTRAL[voice]
    check(type(list) == "table" and #list == 2, "SL.WINTER_NEUTRAL." .. voice .. " has 2 lines")
    for idx, e in ipairs(list) do
      neutralCount = neutralCount + 1
      local tag = "WINTER_NEUTRAL." .. voice .. "[" .. idx .. "]"
      local kind, text, anim = e[1], e[2], e[3]
      check(kind == "say" or kind == "emote", tag .. ": valid kind")
      check(not neutralSeen[text], tag .. ": unique text")
      neutralSeen[text] = true
      checkAscii(tag, text)
      check(R.isIndoorSafe(e) and SL.isIndoorSafe(e), tag .. ": 100% indoor-safe: " .. text)
      check(not R.isLivingOnlyLine(e), tag .. ": safe for Forsaken: " .. text)
      check(S.fitsWeaponAndForm(text, eqStaff) and S.fitsWeaponAndForm(text, eqCat), tag .. ": weapon- & form-agnostic: " .. text)
      assertNoneMatch(tag, { { text = text } }, HOT_BAD)
      for _, race in ipairs(RACES) do
        for _, strength in ipairs({ "light", "thick" }) do
          local shaped = SL.formatLine(e, { voice = voice, race = race, strength = strength, raceName = "Night Elf", class = "MAGE" }, { zone = "Tanaris" })
          check(shaped and #shaped.text <= R.LIMIT, tag .. " (" .. race .. "/" .. strength .. "): <= 253B")
          check(not shaped.text:find("[{}]"), tag .. ": no raw tokens")
          check(R.problem(shaped) == nil, tag .. ": R.problem nil: " .. tostring(R.problem(shaped)))
        end
      end
    end
  end
  check(neutralCount == 26, "exactly 26 climate-neutral winter lines, got " .. neutralCount)
end

-- ==================== 3. P0-5 Weapon & Form Filter on SL.pickContext, VL.pickVibe & W.linesFor ==
do
  local rng = makeRng(9001)
  local eqStaff = { kind = "staff", held = { staff = true }, noWeapon = false }
  local eqUnarmed = { kind = "unarmed", held = {}, noWeapon = false }
  local eqCat = { kind = "unarmed", held = {}, noWeapon = true, shifted = true, form = "cat" }

  -- Verify 0 weapon leaks across all 13 voices in SL.pickContext, VL.pickVibe, and W.linesFor
  for _, eq in ipairs({ eqStaff, eqUnarmed, eqCat }) do
    for _, voice in ipairs(ALL13) do
      local who = { voice = voice, race = "plain", strength = "light", class = "PRIEST", raceName = "Human" }
      local setCtx = {
        hour = 14, month = 12, day = 20, zone = "Elwynn Forest", subZone = "Goldshire",
        inInstance = false, resting = false, inGroup = true, eq = eq,
      }
      local db = {}
      for _ = 1, 20 do
        local line = SL.pickContext(setCtx, who, db, rng)
        check(line ~= nil, "SL.pickContext returns line for " .. voice)
        check(S.fitsWeaponAndForm(line, eq), "SL.pickContext weapon leak (" .. voice .. "): " .. line.text)
      end

      local vibeCtx = {
        zone = "Duskwood", subZone = "Darkshire", inInstance = false, indoors = false,
        weather = { kind = "fog", intensity = 0.5, poolKey = "fog" }, eq = eq,
      }
      local vDb = {}
      for _ = 1, 15 do
        local vLine = VL.pickVibe(vibeCtx, who, vDb, rng)
        check(vLine ~= nil, "VL.pickVibe returns line for " .. voice)
        check(S.fitsWeaponAndForm(vLine, eq), "VL.pickVibe weapon leak (" .. voice .. "): " .. vLine.text)
      end

      for _, wk in ipairs({ "rain", "rain_heavy", "snow", "snow_heavy", "sandstorm", "fog", "clear" }) do
        local wLines = W.linesFor(who, wk, { zone = "Elwynn Forest", eq = eq })
        check(#wLines >= 2, "W.linesFor(" .. voice .. ", " .. wk .. ") stays deep under " .. eq.kind)
        for _, wl in ipairs(wLines) do
          check(S.fitsWeaponAndForm(wl, eq), "W.linesFor weapon leak (" .. wk .. "/" .. voice .. "): " .. wl.text)
        end
      end
    end
  end

  -- Prove SL.pickContext & VL.pickVibe actively filter injected weapon lines via S.filterCandidates
  local origWild = SL.POOLS.wild_road.grim[1]
  SL.POOLS.wild_road.grim[1] = { "say", "Keep your broadsword polished across {place}, {pal}.", "NOD" }
  local whoGrim = { voice = "grim", race = "plain", strength = "light", class = "MAGE" }
  local testDb = {}
  for _ = 1, 30 do
    local l = SL.pickContext({ hour = 14, month = 5, day = 10, zone = "Elwynn Forest", subZone = "", inInstance = false, eq = eqStaff }, whoGrim, testDb, rng)
    check(l and not l.text:find("broadsword", 1, true), "SL.pickContext actively filters out mismatched broadsword for staff")
  end
  SL.POOLS.wild_road.grim[1] = origWild

  local origVista = VL.LINES.vista_any.honorable[1]
  VL.LINES.vista_any.honorable[1] = { "say", "Look past your greataxe toward {place}, {pal}.", "NOD" }
  local whoHon = { voice = "honorable", race = "plain", strength = "light", class = "MAGE" }
  local vTestDb = {}
  for _ = 1, 20 do
    local l = VL.pickVibe({ zone = "Swamp of Sorrows", subZone = "Stonard", inInstance = false, eq = eqStaff }, whoHon, vTestDb, rng)
    check(l and not l.text:find("greataxe", 1, true), "VL.pickVibe actively filters out mismatched greataxe for staff")
  end
  VL.LINES.vista_any.honorable[1] = origVista

  -- Blind #174 & vista_any.honorable wording checks
  check(SL.POOLS.wild_road.grim[1][2]:find("keep your wits about you", 1, true) ~= nil, "blind #174 fixed: keep your wits about you")
  check(not SL.POOLS.wild_road.grim[1][2]:find("steel", 1, true), "blind #174: no steel")
  check(not VL.LINES.vista_any.honorable[1][2]:find("blade", 1, true), "vista_any.honorable: no blade")
end

-- ==================== 4. P1-7 wild_road Place Grammar & Blind Friction Fixes ==
do
  local whoPlain = { voice = "honorable", race = "plain", strength = "light", class = "MAGE" }
  local r1 = SL.formatLine(SL.POOLS.wild_road.honorable[1], whoPlain, { zone = "Alterac Mountains", subZone = "Ruins of Alterac" })
  check(r1.text:find("around the Ruins of Alterac", 1, true) ~= nil, "P1-7 Ruins of Alterac grammar: " .. r1.text)
  check(not r1.text:find("through Ruins of Alterac", 1, true), "P1-7 never 'through Ruins of Alterac'")

  local r2 = SL.formatLine(SL.POOLS.wild_road.cunning[3], whoPlain, { zone = "Durotar", subZone = "Razor Hill" })
  check(r2.text:find("around Razor Hill", 1, true) ~= nil, "P1-7 Razor Hill grammar: " .. r2.text)

  local r3 = SL.formatLine(SL.POOLS.wild_road.jovial[1], whoPlain, { zone = "Elwynn Forest", subZone = "Gold Mine" })
  check(r3.text:find("around the Gold Mine", 1, true) ~= nil, "P1-7 Gold Mine grammar: " .. r3.text)

  local r4 = SL.formatLine(SL.POOLS.wild_road.jovial[2], whoPlain, { zone = "Swamp of Sorrows", subZone = "Pool of Tears" })
  check(r4.text:find("around the Pool of Tears", 1, true) ~= nil, "P1-7 Pool of Tears grammar: " .. r4.text)

  local r5 = SL.formatLine(SL.POOLS.wild_road.honorable[1], whoPlain, { zone = "Elwynn Forest", subZone = "Tower of Azora" })
  check(r5.text:find("around the Tower of Azora", 1, true) ~= nil, "P1-7 Tower of Azora grammar: " .. r5.text)

  local r6 = SL.applyPlace("Around the {place}.", { zone = "Alterac Mountains", subZone = "Ruins of Alterac" })
  check(not r6:lower():find("the the", 1, true), "never double 'the the': " .. r6)

  -- Blind #34: midday.humble[1] no double {pal}/sky-kin and no afternoon/midday clash
  local mSky = SL.formatLine(SL.POOLS.midday.humble[1], { voice = "humble", race = "skyborne", strength = "thick", class = "MAGE", raceName = "Skyborne" }, { zone = "Elwynn Forest" })
  local _, skCount = mSky.text:lower():gsub("sky%-kin", "")
  check(skCount <= 1, "blind #34: no duplicate sky-kin: " .. mSky.text)
  check(not mSky.text:lower():find("afternoon", 1, true) and mSky.text:find("the walk", 1, true) ~= nil,
    "blind #34: uses 'the walk', no afternoon clash: " .. mSky.text)

  -- Blind #146: hallows_end.jovial[2] no shadows on the wall, indoor-safe
  local h2 = SL.POOLS.hallows_end.jovial[2][2]
  check(not h2:lower():find("on the wall", 1, true) and R.isIndoorSafe(h2), "blind #146 fixed: " .. h2)

  -- Blind #194: group_camaraderie.cunning[1] skipped after recent wipe
  local whoCun = { voice = "cunning", race = "plain", strength = "light", class = "ROGUE" }
  local wipePools = SL.eligiblePools({ hour = 14, month = 5, day = 10, zone = "Scholomance", inInstance = true, inGroup = true, recentWipe = true }, whoCun)
  for _, p in ipairs(wipePools) do
    if p.key == "group_camaraderie" then
      for _, l in ipairs(p.lines) do
        check(not l.text:lower():find("tough work look smooth", 1, true), "blind #194: skips 'tough work look smooth' on recentWipe")
      end
    end
  end
  -- Also via S.log.lost timestamp
  S.log.lost = now - 8
  local wipePools2 = SL.eligiblePools({ hour = 14, month = 5, day = 10, zone = "Scholomance", inInstance = true, inGroup = true }, whoCun)
  for _, p in ipairs(wipePools2) do
    if p.key == "group_camaraderie" then
      for _, l in ipairs(p.lines) do
        check(not l.text:lower():find("tough work look smooth", 1, true), "blind #194: skips 'tough work look smooth' when S.log.lost is 8s ago")
      end
    end
  end
  S.log.lost = nil

  -- Harvest Feast (pilgrims_bounty pool key alive, zero Wrath Pilgrim's Bounty text)
  local pbCount = 0
  for _, voice in ipairs(ALL13) do
    local list = SL.POOLS.pilgrims_bounty[voice]
    check(type(list) == "table" and #list == 3, "pilgrims_bounty." .. voice .. " stays alive (3 lines)")
    for _, e in ipairs(list) do
      pbCount = pbCount + 1
      local low = e[2]:lower()
      check(not low:find("pilgrim", 1, true), "no Pilgrim's Bounty Wrath text: " .. e[2])
      check(not low:find("feast buff", 1, true), "no Wrath feast buff jargon: " .. e[2])
    end
  end
  check(pbCount == 39, "39 Harvest Feast lines active")
end

-- ==================== 5. Underground Capital Vistas (Undercity & Ironforge) ==
do
  local rng = makeRng(777)
  local eqCat = { kind = "unarmed", held = {}, noWeapon = true, shifted = true, form = "cat" }
  local seen = {}

  for _, vKey in ipairs({ "vista_undercity", "vista_ironforge" }) do
    local byVoice = VL.LINES[vKey]
    check(type(byVoice) == "table", "VL.LINES." .. vKey .. " exists")
    for _, voice in ipairs(ALL13) do
      local list = byVoice[voice]
      check(type(list) == "table" and #list == 1, vKey .. "." .. voice .. " has 1 line")
      local e = list[1]
      local tag = vKey .. "." .. voice
      check(e[1] == "say" or e[1] == "emote", tag .. ": valid kind")
      check(not seen[e[2]], tag .. ": unique text")
      seen[e[2]] = true
      checkAscii(tag, e[2])
      check(R.isIndoorSafe(e) and not R.isOutdoorLine(e) and SL.isIndoorSafe(e),
        tag .. ": 100% indoor-safe: " .. e[2])
      check(not R.isLivingOnlyLine(e), tag .. ": safe for Forsaken: " .. e[2])
      check(S.fitsWeaponAndForm(e[2], eqCat), tag .. ": weapon- & form-agnostic: " .. e[2])
      check(not R.animEchoes({ kind = e[1], text = e[2], anim = e[3] }), tag .. ": no anim echo: " .. e[2])
      for _, race in ipairs(RACES) do
        for _, strength in ipairs({ "light", "thick" }) do
          local shaped = VL.linesFor({ voice = voice, race = race, strength = strength, raceName = "Undead", class = "MAGE" }, vKey, { zone = vKey == "vista_undercity" and "Undercity" or "Ironforge" })
          check(#shaped == 1, tag .. " (" .. race .. "/" .. strength .. "): linesFor returns 1 line")
          check(#shaped[1].text <= R.LIMIT, tag .. ": <= 253B (" .. #shaped[1].text .. ")")
          check(R.problem(shaped[1]) == nil, tag .. ": R.problem nil: " .. tostring(R.problem(shaped[1])))
        end
      end
    end
  end

  -- Matching & VL.pickVibe behavior
  check(VL.matchIndoor({ zone = "Undercity", subZone = "The Apothecarium", inInstance = false }) == "vista_undercity", "matchIndoor Undercity")
  check(VL.matchIndoor({ zone = "Ironforge", subZone = "The Great Forge", inInstance = false }) == "vista_ironforge", "matchIndoor Ironforge")
  check(VL.matchIndoor({ zone = "Dun Morogh", subZone = "Gates of Ironforge", inInstance = false }) == nil, "Gates of Ironforge stays outdoor alpine")
  check(VL.matchIndoor({ zone = "Undercity", subZone = "The Apothecarium", inInstance = true }) == nil, "instances never match capital vistas")

  for _, tc in ipairs({
    { zone = "Undercity", subZone = "The Apothecarium", indoors = true, want = "vista_undercity" },
    { zone = "Undercity", subZone = "Trade Quarter", indoors = false, want = "vista_undercity" },
    { zone = "Ironforge", subZone = "The Great Forge", indoors = false, want = "vista_ironforge" },
    { zone = "Ironforge", subZone = "The Commons", indoors = true, want = "vista_ironforge" },
  }) do
    local db = {}
    local line, meta = VL.pickVibe({ zone = tc.zone, subZone = tc.subZone, indoors = tc.indoors, inInstance = false },
      { voice = "honorable", race = "undead", strength = "light", class = "PRIEST" }, db, rng)
    check(line and meta and meta.pool == "vista:" .. tc.want and meta.sheltered == true,
      tc.zone .. "/" .. tc.subZone .. " picks vista:" .. tc.want .. ", got " .. tostring(meta and meta.pool))
    check(R.isIndoorSafe(line), tc.zone .. " pick is 100% indoor-safe: " .. line.text)
    -- Subsequent draws rotate only with vibe_indoor, NEVER vista_any!
    for _ = 1, 15 do
      local l2, m2 = VL.pickVibe({ zone = tc.zone, subZone = tc.subZone, indoors = tc.indoors, inInstance = false },
        { voice = "honorable", race = "undead", strength = "light", class = "PRIEST" }, db, rng)
      check(l2 and m2 and m2.pool ~= "vista:vista_any", tc.zone .. " never leaks vista_any")
      check(R.isIndoorSafe(l2), tc.zone .. " rotation stays 100% indoor-safe: " .. l2.text)
    end
  end
end

-- ==================== 6. P1-4 RpWeather Night-at-Noon Hygiene ==
do
  for poolKey, byVoice in pairs(W.POOLS) do
    for voice, list in pairs(byVoice) do
      for idx, e in ipairs(list) do
        local low = e[2]:lower()
        check(not low:find("tonight", 1, true), "RpWeather " .. poolKey .. "." .. voice .. "[" .. idx .. "] has no 'tonight': " .. e[2])
        check(not low:find("lively night", 1, true), "RpWeather " .. poolKey .. "." .. voice .. "[" .. idx .. "] has no 'lively night': " .. e[2])
      end
    end
  end
end

check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "zero taint / blocked actions")
print("rp-seasons-vistas-r3: all checks passed")
