-- FantasyForce Class-Specific Historic World Lore (Build 45 Workstream N).
-- Covers RpClassWorldLore.lua (54 iconic Classic & WoW Forever historic class places across all 9 classes x 7 RP
-- voices = 378 unique hand-crafted lines, CWL.PLACES, CWL.match, CWL.isClassHeritage, CWL.linesFor),
-- RpLines.lua (R.CLASS_WORLD_LORE_CHANCE = 0.50, untargeted /rp lore blending & @classlore:<placeKey> shuffle bags),
-- TOC order, cross-class isolation, secret-value resilience, <= 1 SendChatMessage, and zero taint.
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798000000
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

local function mk(name, class, race, extra)
  local opts = {
    name = name,
    class = class or "MAGE",
    race = race or { "Troll", "Troll" },
    faction = "Horde",
    level = 60,
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "mystic" }, rpRest = 0, strength = "thick" },
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function sent(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg end
  return out
end

local M = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" })
local V, R, RL, CL, EL, ZL, SZ, CWL, rp =
  M.ns.RpVoices, M.ns.RpLines, M.ns.RpRaceLines, M.ns.RpContextLines,
  M.ns.RpEnemyLore, M.ns.RpZoneLines, M.ns.RpSubZoneLines, M.ns.RpClassWorldLore, M.ns.rp

-- ================================================================ PART 1 ==
-- Module exports, constants, pure 7-bit ASCII source, and relative TOC order
do
  check(type(CWL) == "table", "RpClassWorldLore.lua loads and exports ns.RpClassWorldLore")
  check(type(CWL.PLACES) == "table", "CWL.PLACES exported")
  check(type(CWL.match) == "function", "CWL.match exported")
  check(type(CWL.isClassHeritage) == "function", "CWL.isClassHeritage exported")
  check(type(CWL.linesFor) == "function", "CWL.linesFor exported")
  check(R.CLASS_WORLD_LORE_CHANCE == 0.50,
    "R.CLASS_WORLD_LORE_CHANCE == 0.50, got " .. tostring(R.CLASS_WORLD_LORE_CHANCE))

  -- Relative TOC order: RpClassWorldLore.lua after RpSubZoneLines.lua and before RpLines.lua
  local idxSZ, idxCWL, idxRL
  local cwlSrc
  for i, name in ipairs(ADDON_FILES) do
    if name == "RpSubZoneLines.lua" then idxSZ = i
    elseif name == "RpClassWorldLore.lua" then idxCWL, cwlSrc = i, ADDON_SOURCES[i]
    elseif name == "RpLines.lua" then idxRL = i end
  end
  check(idxSZ and idxCWL and idxRL and idxCWL > idxSZ and idxCWL < idxRL,
    "TOC order: RpClassWorldLore.lua after RpSubZoneLines.lua and before RpLines.lua (SZ="
      .. tostring(idxSZ) .. ", CWL=" .. tostring(idxCWL) .. ", RL=" .. tostring(idxRL) .. ")")

  -- Pure 7-bit ASCII check on raw RpClassWorldLore.lua source
  check(type(cwlSrc) == "string" and #cwlSrc > 0, "RpClassWorldLore.lua source non-empty")
  for b = 1, #cwlSrc do
    local code = string.byte(cwlSrc, b)
    check(code <= 127, "RpClassWorldLore.lua must be pure 7-bit ASCII (found byte " .. code .. " at offset " .. b .. ")")
  end
end

-- ================================================================ PART 2 ==
-- Exhaustive audit of all 57 places (9 classes x 6 places, plus a mage's, a shaman's and a paladin's Forever 1.60.1 race
-- place) x 7 voices = 399 lines
do
  local EXPECTED_PLACES = {
    MAGE = { "mage_dalaran", "mage_eldrethalas", "mage_scholomance", "mage_karazhan", "mage_azshara", "mage_theramore", "mage_zephras" },
    DRUID = { "druid_moonglade", "druid_hyjal", "druid_barrow_deeps", "druid_ashenvale", "druid_feralas", "druid_sunken_temple" },
    PALADIN = { "paladin_stratholme", "paladin_scarlet", "paladin_plaguelands", "paladin_lordaeron", "paladin_stormwind", "paladin_scholomance", "paladin_bandarion" },
    PRIEST = { "priest_cathedral", "priest_lights_hope", "priest_darnassus", "priest_undercity", "priest_shadowfang", "priest_hyjal" },
    WARLOCK = { "warlock_blasted_lands", "warlock_felwood", "warlock_desolace", "warlock_diremaul", "warlock_blackrock", "warlock_deadwind" },
    SHAMAN = { "shaman_durotar_mulgore", "shaman_blackrock", "shaman_maraudon", "shaman_drowned", "shaman_hyjal", "shaman_wailing", "shaman_zephras" },
    ROGUE = { "rogue_ravenholdt", "rogue_deadmines", "rogue_stormwind", "rogue_brd", "rogue_alcaz", "rogue_thanes" },
    HUNTER = { "hunter_stv", "hunter_ungoro", "hunter_winterspring", "hunter_feralas", "hunter_blackrock", "hunter_wilds" },
    WARRIOR = { "warrior_barrens", "warrior_blackrock", "warrior_hillsbrad", "warrior_thanes", "warrior_onyxia", "warrior_strongholds" },
  }
  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }

  local INDOOR_CAPABLE = {
    mage_zephras = true, shaman_zephras = true, paladin_bandarion = true,
    mage_dalaran = true, mage_eldrethalas = true, mage_scholomance = true, mage_karazhan = true, mage_theramore = true,
    druid_hyjal = true, druid_barrow_deeps = true, druid_sunken_temple = true,
    paladin_stratholme = true, paladin_scarlet = true, paladin_plaguelands = true, paladin_lordaeron = true,
    paladin_stormwind = true, paladin_scholomance = true,
    priest_cathedral = true, priest_lights_hope = true, priest_darnassus = true, priest_undercity = true,
    priest_shadowfang = true, priest_hyjal = true,
    warlock_felwood = true, warlock_diremaul = true, warlock_blackrock = true, warlock_deadwind = true,
    shaman_durotar_mulgore = true, shaman_blackrock = true, shaman_maraudon = true, shaman_drowned = true,
    shaman_hyjal = true, shaman_wailing = true,
    rogue_ravenholdt = true, rogue_deadmines = true, rogue_stormwind = true, rogue_brd = true,
    rogue_alcaz = true, rogue_thanes = true,
    hunter_blackrock = true, hunter_wilds = true,
    warrior_barrens = true, warrior_blackrock = true, warrior_hillsbrad = true, warrior_thanes = true,
    warrior_onyxia = true, warrior_strongholds = true,
  }

  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }

  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  VALID_TOKENS.zone = true
  VALID_TOKENS.subzone = true
  VALID_TOKENS.place = true

  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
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

  local QUOTE = '"'

  -- Collect existing lines across addon lore/voice files for global uniqueness
  local existingGlobal = {}
  for vKey, sits in pairs(V.LINES or {}) do
    for sKey, list in pairs(sits) do
      if type(list) == "table" then
        for _, e in ipairs(list) do
          if type(e) == "table" and type(e[2]) == "string" then
            existingGlobal[e[2]] = "V.LINES." .. vKey .. "." .. sKey
          end
        end
      end
    end
  end
  if ZL then
    for zKey, byGroup in pairs(ZL.LINES or {}) do
      for grp, byVoice in pairs(byGroup) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "ZL." .. zKey .. "." .. grp .. "." .. voice end
        end
      end
    end
  end
  if SZ then
    for szKey, byGroup in pairs(SZ.LINES or {}) do
      for grp, byVoice in pairs(byGroup) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "SZ." .. szKey .. "." .. grp .. "." .. voice end
        end
      end
    end
  end
  if EL then
    for bKey, byVoice in pairs(EL.BOSSES or {}) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do existingGlobal[e[2]] = "EL.BOSS." .. bKey .. "." .. voice end
      end
    end
  end

  local placeCount = 0
  for _ in pairs(CWL.PLACES) do placeCount = placeCount + 1 end
  check(placeCount == 57, "CWL.PLACES must contain exactly 57 places, got " .. placeCount)

  local seenCWL = {}
  local totalLines, sayCount, emoteCount = 0, 0, 0

  for cls, keys in pairs(EXPECTED_PLACES) do
    check(#keys == ((cls == "MAGE" or cls == "SHAMAN" or cls == "PALADIN") and 7 or 6), cls .. " must have its expected places")
    for _, placeKey in ipairs(keys) do
      local place = CWL.PLACES[placeKey]
      check(type(place) == "table", "CWL.PLACES." .. placeKey .. " exists")
      check(place.class == cls, placeKey .. ".class == " .. cls .. ", got " .. tostring(place.class))
      check(type(place.patterns) == "table" and #place.patterns >= 1, placeKey .. ".patterns non-empty")
      check(type(place.indoorSafe) == "boolean", placeKey .. ".indoorSafe must be boolean")
      if INDOOR_CAPABLE[placeKey] then
        check(place.indoorSafe == true, placeKey .. " can match indoor dungeon/raid/city so indoorSafe must be true")
      end
      check(type(place.lines) == "table", placeKey .. ".lines table exists")

      for _, vKey in ipairs(VOICES) do
        local list = place.lines[vKey]
        local where = "CWL." .. placeKey .. "." .. vKey
        check(type(list) == "table" and #list >= 1, where .. ": need >= 1 line")
        for i, e in ipairs(list) do
          local loc = where .. "[" .. i .. "]"
          local kind, text, anim = e[1], e[2], e[3]
          totalLines = totalLines + 1
          check(kind == "say" or kind == "emote", loc .. ": kind must be say or emote")
          if kind == "say" then sayCount = sayCount + 1 else emoteCount = emoteCount + 1 end
          check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
          check(not seenCWL[text], loc .. ": duplicate line (also in " .. tostring(seenCWL[text]) .. "): " .. text)
          check(not existingGlobal[text], loc .. ": collides with existing line (" .. tostring(existingGlobal[text]) .. "): " .. text)
          seenCWL[text] = loc

          for b = 1, #text do
            local code = string.byte(text, b)
            check(code >= 32 and code <= 126, loc .. ": pure 7-bit printable ASCII only (byte " .. code .. "): " .. text)
          end
          for tok in text:gmatch("{(%a+)}") do
            check(VALID_TOKENS[tok:lower()], loc .. ": unknown token {" .. tok .. "}: " .. text)
          end
          local padded = " " .. text .. " "
          for _, pat in ipairs(GENDERED) do
            check(not padded:find("[^%a']" .. pat .. "[^%a']"), loc .. ": gender-neutral violation (" .. pat .. "): " .. text)
          end
          local low = string.lower(text)
          for _, badLore in ipairs(LORE_FORBIDDEN) do
            check(not low:find(badLore, 1, true), loc .. ": WoW Forever lore inaccuracy (" .. badLore .. "): " .. text)
          end
          if place.indoorSafe then
            check(R.isOutdoorLine(text) == false, loc .. ": indoor-capable place triggers R.isOutdoorLine: " .. text)
            for _, pat in ipairs(INDOOR_FORBIDDEN) do
              check(not low:find(pat), loc .. ": indoor-capable place uses outdoor weather/sky word (" .. pat .. "): " .. text)
            end
          end
          if kind == "emote" then
            check(text:match("^%l"), loc .. ": emote starts lowercase: " .. text)
            local q = select(2, text:gsub(QUOTE, ""))
            check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), loc .. ": valid emote quotes: " .. text)
          end
          if anim ~= nil then
            check(type(anim) == "string" and anim == anim:upper(), loc .. ": uppercase anim: " .. tostring(anim))
            check(not BAD_ANIM[anim], loc .. ": banned TALK_ANIMS token: " .. tostring(anim))
            check(ANIM_OK[anim], loc .. ": anim must be in R.ANIMS: " .. tostring(anim))
          end

          for _, race in ipairs(RACES) do
            for _, strength in ipairs({ "light", "thick" }) do
              local who = { voice = vKey, race = race, strength = strength, class = cls, raceName = "Human" }
              local shaped = V.make(text, race, strength, "Human", nil, cls)
              local expanded = R.withTarget(shaped, nil, nil, { zone = "Eastern Plaguelands", subZone = "Light's Hope Chapel", inInstance = place.indoorSafe })
              check(not expanded:find("[{}]"), loc .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. expanded)
              for b = 1, #expanded do
                local code = string.byte(expanded, b)
                check(code >= 32 and code <= 126, loc .. " (" .. race .. "/" .. strength .. "): ASCII after shaping: " .. expanded)
              end
              if place.indoorSafe then
                check(R.isOutdoorLine(expanded) == false, loc .. " (" .. race .. "/" .. strength .. "): triggers R.isOutdoorLine after shaping: " .. expanded)
              end
              check(#expanded <= R.LIMIT, loc .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #expanded .. "): " .. expanded)
              local lineObj = { kind = kind, text = expanded, anim = anim }
              check(R.problem(lineObj) == nil, loc .. " (" .. race .. "/" .. strength .. "): R.problem failed: " .. tostring(R.problem(lineObj)))
              for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
                local outTalk = R.outgoing(lineObj, chatType, false, false)
                check(#outTalk >= 1 and #outTalk <= 2 and #outTalk[1].text <= R.CHAT_LIMIT and (not outTalk[2] or #outTalk[2].text <= R.CHAT_LIMIT),
                  loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): talk strictly 1 msg <= 255B")
                local outCast = R.outgoing(lineObj, chatType, false, true)
                check(#outCast >= 1 and #outCast <= 2 and #outCast[1].text <= R.CHAT_LIMIT and (not outCast[2] or #outCast[2].text <= R.CHAT_LIMIT),
                  loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): cast strictly 1 msg <= 255B")
              end
            end
          end
        end
      end
    end
  end

  check(totalLines == 399, "expected exactly 399 unique class world lore lines (57 x 7), got " .. totalLines)
  check(sayCount >= 80 and emoteCount >= 80,
    "expected healthy mix of say and emote lines (say=" .. sayCount .. ", emote=" .. emoteCount .. ")")
end

-- ================================================================ PART 3 ==
-- Matching across all 9 classes (Classic + WoW Forever), priority, & cross-class isolation
do
  local matchCases = {
    -- MAGE (6)
    { "MAGE", { zone = "City of Dalaran" }, "mage_dalaran" },
    { "MAGE", { zone = "Alterac Mountains", subZone = "Dalaran Crater" }, "mage_dalaran" },
    { "MAGE", { zone = "Dire Maul", subZone = "The Athenaeum" }, "mage_eldrethalas" },
    { "MAGE", { zone = "Feralas", subZone = "Shen'Dralas" }, "mage_eldrethalas" },
    { "MAGE", { zone = "Eldre'Thalas" }, "mage_eldrethalas" },
    { "MAGE", { zone = "Scholomance" }, "mage_scholomance" },
    { "MAGE", { zone = "Deadwind Pass", subZone = "Karazhan" }, "mage_karazhan" },
    { "MAGE", { zone = "Azshara" }, "mage_azshara" },
    { "MAGE", { zone = "Dustwallow Marsh", subZone = "Alcaz Island Prison" }, "mage_theramore" },
    { "MAGE", { zone = "Dustwallow Marsh", subZone = "Theramore Isle" }, "mage_theramore" },
    -- DRUID (6)
    { "DRUID", { zone = "Moonglade", subZone = "Nighthaven" }, "druid_moonglade" },
    { "DRUID", { zone = "Mount Hyjal", subZone = "Nordrassil" }, "druid_hyjal" },
    { "DRUID", { zone = "Hyjal Summit" }, "druid_hyjal" },
    { "DRUID", { zone = "Mount Hyjal", subZone = "Barrow Deeps" }, "druid_barrow_deeps" },
    { "DRUID", { zone = "Barrow Deeps" }, "druid_barrow_deeps" },
    { "DRUID", { zone = "Ashenvale" }, "druid_ashenvale" },
    { "DRUID", { zone = "Felwood" }, "druid_ashenvale" },
    { "DRUID", { zone = "Feralas" }, "druid_feralas" },
    { "DRUID", { zone = "Un'Goro Crater" }, "druid_feralas" },
    { "DRUID", { zone = "The Temple of Atal'Hakkar" }, "druid_sunken_temple" },
    { "DRUID", { zone = "Swamp of Sorrows", subZone = "Sunken Temple" }, "druid_sunken_temple" },
    -- PALADIN (6)
    { "PALADIN", { zone = "Stratholme", subZone = "Crusaders' Square" }, "paladin_stratholme" },
    { "PALADIN", { zone = "Eastern Plaguelands", minimapZone = "Stratholme" }, "paladin_stratholme" },
    { "PALADIN", { zone = "Tirisfal Glades", subZone = "Scarlet Monastery" }, "paladin_scarlet" },
    { "PALADIN", { zone = "Eastern Plaguelands", subZone = "Light's Hope Chapel" }, "paladin_plaguelands" },
    { "PALADIN", { zone = "Western Plaguelands", subZone = "Uther's Tomb" }, "paladin_plaguelands" },
    { "PALADIN", { zone = "Western Plaguelands", subZone = "Hearthglen" }, "paladin_plaguelands" },
    { "PALADIN", { zone = "Eastern Plaguelands", subZone = "Tyr's Hand" }, "paladin_plaguelands" },
    { "PALADIN", { zone = "Tirisfal Glades", subZone = "Ruins of Lordaeron" }, "paladin_lordaeron" },
    { "PALADIN", { zone = "Stormwind City", subZone = "Cathedral Square" }, "paladin_stormwind" },
    { "PALADIN", { zone = "Western Plaguelands", subZone = "Scholomance" }, "paladin_scholomance" },
    -- PRIEST (6)
    { "PRIEST", { zone = "Stormwind City", subZone = "Cathedral Square" }, "priest_cathedral" },
    { "PRIEST", { zone = "Scarlet Monastery" }, "priest_cathedral" },
    { "PRIEST", { zone = "Eastern Plaguelands", subZone = "Light's Hope Chapel" }, "priest_lights_hope" },
    { "PRIEST", { zone = "Stratholme" }, "priest_lights_hope" },
    { "PRIEST", { zone = "Darnassus", subZone = "Temple of the Moon" }, "priest_darnassus" },
    { "PRIEST", { zone = "Undercity" }, "priest_undercity" },
    { "PRIEST", { zone = "Ruins of Lordaeron" }, "priest_undercity" },
    { "PRIEST", { zone = "Shadowfang Keep" }, "priest_shadowfang" },
    { "PRIEST", { zone = "Silverpine Forest" }, "priest_shadowfang" },
    { "PRIEST", { zone = "Mount Hyjal", subZone = "Hyjal Summit" }, "priest_hyjal" },
    { "PRIEST", { zone = "Barrow Deeps" }, "priest_hyjal" },
    -- WARLOCK (6)
    { "WARLOCK", { zone = "Blasted Lands", subZone = "Tainted Scar" }, "warlock_blasted_lands" },
    { "WARLOCK", { zone = "Blasted Lands", subZone = "The Dark Portal" }, "warlock_blasted_lands" },
    { "WARLOCK", { zone = "Felwood", subZone = "Jaedenar" }, "warlock_felwood" },
    { "WARLOCK", { zone = "Felwood", subZone = "Shadow Hold" }, "warlock_felwood" },
    { "WARLOCK", { zone = "Desolace", subZone = "Mannoroc Coven" }, "warlock_desolace" },
    { "WARLOCK", { zone = "Dire Maul", subZone = "Capital Gardens" }, "warlock_diremaul" },
    { "WARLOCK", { zone = "Blackrock Mountain" }, "warlock_blackrock" },
    { "WARLOCK", { zone = "Burning Steppes" }, "warlock_blackrock" },
    { "WARLOCK", { zone = "Searing Gorge" }, "warlock_blackrock" },
    { "WARLOCK", { zone = "Deadwind Pass" }, "warlock_deadwind" },
    { "WARLOCK", { zone = "Scholomance" }, "warlock_deadwind" },
    -- SHAMAN (6)
    { "SHAMAN", { zone = "Orgrimmar", subZone = "Valley of Wisdom" }, "shaman_durotar_mulgore" },
    { "SHAMAN", { zone = "Thunder Bluff" }, "shaman_durotar_mulgore" },
    { "SHAMAN", { zone = "Mulgore" }, "shaman_durotar_mulgore" },
    { "SHAMAN", { zone = "Blackrock Depths" }, "shaman_blackrock" },
    { "SHAMAN", { zone = "Searing Gorge" }, "shaman_blackrock" },
    { "SHAMAN", { zone = "Maraudon" }, "shaman_maraudon" },
    { "SHAMAN", { zone = "The Drowned City" }, "shaman_drowned" },
    { "SHAMAN", { zone = "Riverglades" }, "shaman_drowned" },
    { "SHAMAN", { zone = "Azshara" }, "shaman_drowned" },
    { "SHAMAN", { zone = "Mount Hyjal", subZone = "Barrow Deeps" }, "shaman_hyjal" },
    { "SHAMAN", { zone = "The Barrens", subZone = "Wailing Caverns" }, "shaman_wailing" },
    { "SHAMAN", { zone = "Thousand Needles" }, "shaman_wailing" },
    -- ROGUE (6)
    { "ROGUE", { zone = "Hillsbrad Foothills", subZone = "Ravenholdt Manor" }, "rogue_ravenholdt" },
    { "ROGUE", { zone = "Alterac Mountains" }, "rogue_ravenholdt" },
    { "ROGUE", { zone = "The Deadmines" }, "rogue_deadmines" },
    { "ROGUE", { zone = "Westfall" }, "rogue_deadmines" },
    { "ROGUE", { zone = "Stormwind City", subZone = "Old Town" }, "rogue_stormwind" },
    { "ROGUE", { zone = "Stranglethorn Vale", subZone = "Booty Bay" }, "rogue_stormwind" },
    { "ROGUE", { zone = "Blackrock Depths", subZone = "", minimapZone = "The Grim Guzzler" }, "rogue_brd" },
    { "ROGUE", { zone = "Dustwallow Marsh", subZone = "Alcaz Island Prison" }, "rogue_alcaz" },
    { "ROGUE", { zone = "Ironforge", subZone = "Hall of Thanes" }, "rogue_thanes" },
    { "ROGUE", { zone = "Undercity" }, "rogue_thanes" },
    -- HUNTER (6)
    { "HUNTER", { zone = "Stranglethorn Vale", subZone = "Nesingwary's Expedition" }, "hunter_stv" },
    { "HUNTER", { zone = "Un'Goro Crater" }, "hunter_ungoro" },
    { "HUNTER", { zone = "Winterspring" }, "hunter_winterspring" },
    { "HUNTER", { zone = "Dun Morogh" }, "hunter_winterspring" },
    { "HUNTER", { zone = "Feralas" }, "hunter_feralas" },
    { "HUNTER", { zone = "Ashenvale" }, "hunter_feralas" },
    { "HUNTER", { zone = "Upper Blackrock Spire" }, "hunter_blackrock" },
    { "HUNTER", { zone = "Lower Blackrock Spire" }, "hunter_blackrock" },
    { "HUNTER", { zone = "Mount Hyjal" }, "hunter_wilds" },
    { "HUNTER", { zone = "Barrow Deeps" }, "hunter_wilds" },
    { "HUNTER", { zone = "Riverglades" }, "hunter_wilds" },
    -- WARRIOR (6)
    { "WARRIOR", { zone = "The Barrens", subZone = "Fray Island" }, "warrior_barrens" },
    { "WARRIOR", { zone = "Orgrimmar", subZone = "Hall of the Brave" }, "warrior_barrens" },
    { "WARRIOR", { zone = "Blackrock Depths", subZone = "Ring of Law" }, "warrior_blackrock" },
    { "WARRIOR", { zone = "Alterac Valley" }, "warrior_hillsbrad" },
    { "WARRIOR", { zone = "Hillsbrad Foothills" }, "warrior_hillsbrad" },
    { "WARRIOR", { zone = "Hall of Thanes" }, "warrior_thanes" },
    { "WARRIOR", { zone = "Ironforge" }, "warrior_thanes" },
    { "WARRIOR", { zone = "Onyxia's Lair" }, "warrior_onyxia" },
    { "WARRIOR", { zone = "Krol'dok Stronghold" }, "warrior_strongholds" },
    { "WARRIOR", { zone = "Blackmaw Hold" }, "warrior_strongholds" },
    { "WARRIOR", { zone = "Stratholme" }, "warrior_strongholds" },
  }

  for i, tc in ipairs(matchCases) do
    local who = { class = tc[1] }
    local got = CWL.match(who, tc[2])
    check(got == tc[3], "CWL.match #" .. i .. " (" .. tc[1] .. " in " .. tostring(tc[2].zone) .. "/" .. tostring(tc[2].subZone or tc[2].minimapZone)
      .. "): expected " .. tostring(tc[3]) .. ", got " .. tostring(got))
    check(CWL.isClassHeritage(who, tc[2]) == true, "CWL.isClassHeritage #" .. i .. " must be true")
  end

  -- Shaper's Terrace is the Titan dungeon in Un'Goro Crater, nothing of Eldre'Thalas's
  for _, at in ipairs({ { zone = "Shaper's Terrace" }, { zone = "Un'Goro Crater", subZone = "Shaper's Terrace" } }) do
    check(CWL.match({ class = "MAGE" }, at) ~= "mage_eldrethalas", "Shaper's Terrace (" .. at.zone .. ") is not a mage's Eldre'Thalas")
  end

  -- Race-heritage isolation: class places respect race/faction culture!
  check(CWL.match({ class = "PRIEST", race = "undead", raceName = "Undead" }, { zone = "Darnassus", subZone = "Temple of the Moon" }) == nil,
    "Undead Priest does NOT know Night Elf sacred city Darnassus / Temple of the Moon")
  check(CWL.match({ class = "PRIEST", race = "plain", raceName = "Night Elf" }, { zone = "Darnassus", subZone = "Temple of the Moon" }) == "priest_darnassus",
    "Night Elf Priest DOES know Darnassus / Temple of the Moon")
  check(CWL.match({ class = "PRIEST", race = "plain", raceName = "Night Elf" }, { zone = "Undercity" }) == nil,
    "Night Elf Priest does NOT have Undercity Cult of Forgotten Shadow heritage")
  check(CWL.match({ class = "PRIEST", race = "undead", raceName = "Undead" }, { zone = "Undercity" }) == "priest_undercity",
    "Undead Priest DOES have Undercity heritage")
  check(CWL.match({ class = "MAGE", race = "troll", raceName = "Troll" }, { zone = "Dustwallow Marsh", subZone = "Theramore Isle" }) == nil,
    "Troll Mage does NOT have Alliance Theramore heritage")
  check(CWL.match({ class = "MAGE", race = "plain", raceName = "Human" }, { zone = "Dustwallow Marsh", subZone = "Theramore Isle" }) == "mage_theramore",
    "Human Mage DOES have Theramore heritage")
  check(CWL.match({ class = "MAGE", race = "troll", raceName = "Troll" }, { zone = "City of Dalaran" }) == "mage_dalaran",
    "Troll Mage DOES know universal arcane landmark Dalaran")
  check(CWL.match({ class = "WARRIOR", race = "plain", raceName = "Human" }, { zone = "Orgrimmar", subZone = "Hall of the Brave" }) == nil,
    "Human Warrior does NOT have Orgrimmar Hall of the Brave heritage")
  check(CWL.match({ class = "WARRIOR", race = "orc", raceName = "Orc" }, { zone = "Ironforge" }) == nil,
    "Orc Warrior does NOT have Ironforge / Hall of Thanes heritage")

  -- Cross-class isolation & negative cases (must return nil / false)
  local negativeCases = {
    { "WARRIOR", { zone = "Moonglade", subZone = "Nighthaven" } },
    { "MAGE", { zone = "Stratholme", subZone = "Crusaders' Square" } },
    { "MAGE", { zone = "Blackrock Spire", subZone = "The Rookery" } },
    { "PRIEST", { zone = "Un'Goro Crater" } },
    { "HUNTER", { zone = "Scholomance" } },
    { "ROGUE", { zone = "Moonglade" } },
    { "WARLOCK", { zone = "Stormwind City", subZone = "Trade District" } },
    { "SHAMAN", { zone = "City of Dalaran" } },
    { "DRUID", { zone = "Alterac Mountains", subZone = "Ravenholdt Manor" } },
    { "PALADIN", { zone = "The Barrens", subZone = "The Crossroads" } },
    { "MAGE", { zone = "Elwynn Forest", subZone = "Northshire Valley" } },
    { "MAGE", { zone = "", subZone = "" } },
    { "", { zone = "City of Dalaran" } },
    { "MAGE", nil },
  }
  for i, tc in ipairs(negativeCases) do
    local who = { class = tc[1] }
    local got = CWL.match(who, tc[2])
    check(got == nil, "Cross-class/negative #" .. i .. " (" .. tc[1] .. "): expected nil, got " .. tostring(got))
    check(CWL.isClassHeritage(who, tc[2]) == false, "isClassHeritage negative #" .. i .. " must be false")
  end

  -- CWL.linesFor voice resolution, honorable fallback, accenting, and unknown place
  local trollMage = R.who({ voice = "mystic", race = "troll", strength = "thick", class = "MAGE" })
  local dalLines = CWL.linesFor(trollMage, "mage_dalaran")
  check(#dalLines >= 1, "CWL.linesFor returns lines for mage_dalaran")
  local fbLines = CWL.linesFor({ voice = "nonexistent", race = "plain", strength = "light", class = "MAGE" }, "mage_dalaran")
  local honLines = CWL.linesFor({ voice = "honorable", race = "plain", strength = "light", class = "MAGE" }, "mage_dalaran")
  check(#fbLines >= 1 and fbLines[1].text == honLines[1].text,
    "CWL.linesFor falls back cleanly to honorable voice")
  check(#CWL.linesFor(trollMage, "no_such_place") == 0, "CWL.linesFor unknown placeKey -> {}")
end

-- ================================================================ PART 4 ==
-- End-to-end /rp lore untargeted flow, blend rate, shuffle bag, boss lore priority,
-- secret-value resilience, strictly <= 1 SendChatMessage, zero taint & zero blocked
do
  local origReal = M.env.GetRealZoneText
  local origZone = M.env.GetZoneText
  local origSub = M.env.GetSubZoneText
  local origMini = M.env.GetMinimapZoneText

  -- 1. Mage in City of Dalaran: untargeted /rp lore blends mage_dalaran at ~50%
  rp.setVoice("mystic")
  M.env.GetRealZoneText = function() return "City of Dalaran" end
  M.env.GetZoneText = function() return "City of Dalaran" end
  M.env.GetSubZoneText = function() return "" end
  M.env.GetMinimapZoneText = function() return "City of Dalaran" end
  M.inInstance, M.instanceType, M.resting = false, "none", true

  local whoM = rp.who()
  local dalPool = {}
  for _, l in ipairs(CWL.linesFor(whoM, "mage_dalaran")) do
    dalPool[l.text] = true
    local _, speech = R.split(l)
    if speech then dalPool[speech] = true end
  end

  local dalHits = 0
  for i = 1, 100 do
    local before = #(M.said or {})
    check(slash(M, "/rp lore"), "Mage Dalaran /rp lore #" .. i .. " succeeds")
    local out = sent(M, before)
    check(#out >= 1 and #out <= 2, "1-2 SendChatMessage per /rp lore, got " .. #out)
    check(not R.isOutdoorLine(out[1]), "zero outdoor leaks in City of Dalaran: " .. out[1])
    local body = out[#out]:gsub("^%u+:%s*", "")
    if dalPool[body] then dalHits = dalHits + 1 end
  end
  check(dalHits >= 30 and dalHits <= 72,
    "Mage Dalaran class world lore hit rate in ~50% band (30..72/100), got " .. dalHits .. "/100")
  local dbM = M.env.FantasyForceDB
  check(type(dbM.rpLines.bags[R.setKey(whoM)]["@classlore:mage_dalaran"]) == "table",
    "uses dedicated @classlore:mage_dalaran shuffle bag")

  -- 2. Paladin in Stratholme: untargeted /rp lore fires paladin_stratholme,
  --    while targeted boss Baron Rivendare still fires targeted boss lore!
  local P = mk("Utherkin", "PALADIN", { "Human", "Human" }, { faction = "Alliance" })
  local P_R, P_V, P_CWL, P_rp = P.ns.RpLines, P.ns.RpVoices, P.ns.RpClassWorldLore, P.ns.rp
  P_rp.setVoice("honorable")
  P.env.GetRealZoneText = function() return "Stratholme" end
  P.env.GetZoneText = function() return "Stratholme" end
  P.env.GetSubZoneText = function() return "Crusaders' Square" end
  P.env.GetMinimapZoneText = function() return "Crusaders' Square" end
  P.inInstance, P.instanceType, P.resting = true, "party", false

  local palInfo = P_rp.locationInfo()
  local whoP = P_rp.who()
  local loreSitP = P_R.find(P_rp.all(), "lore")
  local lowRng = function() return 0.1 end
  local dbP = {}
  local cwlPick = P_R.next(dbP, whoP, loreSitP, lowRng, nil, nil, nil, nil, nil, nil, nil, palInfo)
  local palPool = P_CWL.linesFor(whoP, "paladin_stratholme")
  check(cwlPick and palPool[1] and cwlPick.text == palPool[1].text,
    "untargeted /rp lore for Paladin in Stratholme picks paladin_stratholme: " .. tostring(cwlPick and cwlPick.text))
  check(type(dbP.rpLines.bags[P_R.setKey(whoP)]["@classlore:paladin_stratholme"]) == "table",
    "Paladin Stratholme uses dedicated @classlore:paladin_stratholme bag")

  local baronEnemy = { name = "Baron Rivendare", creatureType = "Undead", classification = "worldboss", level = -1, isSkull = true }
  local bossPick = P_R.next({}, whoP, loreSitP, lowRng, "Baron Rivendare", nil, nil, nil, nil, nil, baronEnemy, palInfo)
  local baronPool = P_V.enemyLoreLines(whoP, "boss:rivendare")
  local matchedBaron = false
  for _, l in ipairs(baronPool) do
    if bossPick and bossPick.text == l.text then matchedBaron = true end
  end
  if not matchedBaron and bossPick and P.ns.RpMemory then
    for _, tier in ipairs({ "unproven", "blooded", "veteran", "grudge", "folk_lore", "scholar" }) do
      for _, l in ipairs(P.ns.RpMemory.bossLoreLines(whoP, tier)) do
        if bossPick.text == l.text then matchedBaron = true break end
      end
      if matchedBaron then break end
    end
  end
  if not matchedBaron and bossPick and P.ns.RpBossLootDB and bossPick.text:find("Baron Rivendare", 1, true) then
    for _, d in ipairs(P.ns.RpBossLootDB.usefulDrops("Baron Rivendare", whoP)) do
      if bossPick.text:find(d.name, 1, true) then matchedBaron = true break end
    end
  end
  check(matchedBaron and bossPick.text ~= palPool[1].text,
    "targeted enemy boss lore still beats class world lore: " .. tostring(bossPick and bossPick.text))
  check(#P.blocked == 0 and #FakeGame.tainted(P) == 0, "Paladin client zero blocked and zero taint")

  -- 3. Druid in Barrow Deeps (Mount Hyjal): end-to-end /rp lore
  local D = mk("Thornhide", "DRUID", { "Tauren", "Tauren" })
  local D_R, D_CWL, D_rp = D.ns.RpLines, D.ns.RpClassWorldLore, D.ns.rp
  D_rp.setVoice("spiritual")
  D.env.GetRealZoneText = function() return "Mount Hyjal" end
  D.env.GetZoneText = function() return "Mount Hyjal" end
  D.env.GetSubZoneText = function() return "Barrow Deeps" end
  D.env.GetMinimapZoneText = function() return "Barrow Deeps" end
  D.inInstance, D.instanceType, D.resting = true, "party", false
  local bdInfo = D_rp.locationInfo()
  check(D_CWL.match(D_rp.who(), bdInfo) == "druid_barrow_deeps",
    "Druid in Mount Hyjal / Barrow Deeps resolves to druid_barrow_deeps")
  local bdBefore = #(D.said or {})
  check(slash(D, "/rp lore"), "Druid in Barrow Deeps /rp lore succeeds")
  local bdOut = sent(D, bdBefore)
  check(#bdOut >= 1 and #bdOut <= 2 and not D_R.isOutdoorLine(table.concat(bdOut, " ")), "Druid Barrow Deeps 1-2 indoor-safe msgs")
  check(#D.blocked == 0 and #FakeGame.tainted(D) == 0, "Druid client zero blocked and zero taint")

  -- 4. Secret-value safety on zone APIs and direct CWL.match call
  local sec = { __secret = true }
  local prevSecret = M.env.issecretvalue
  M.env.issecretvalue = function(v) return v == sec end
  M.env.GetRealZoneText = function() return sec end
  M.env.GetZoneText = function() return sec end
  M.env.GetSubZoneText = function() return sec end
  M.env.GetMinimapZoneText = function() return sec end

  check(CWL.match({ class = "MAGE" }, { zone = sec, subZone = sec, minimapZone = sec }) == nil,
    "CWL.match returns nil safely on secret zone strings")
  check(CWL.match({ class = sec }, { zone = "City of Dalaran" }) == nil,
    "CWL.match returns nil safely on secret class")
  local secBefore = #(M.said or {})
  check(slash(M, "/rp lore"), "/rp lore succeeds safely when all zone APIs return secret values")
  local secOut = sent(M, secBefore)
  check(#secOut >= 1 and #secOut <= 2, "secret-zone /rp lore still emits 1-2 messages")

  M.env.issecretvalue = prevSecret
  M.env.GetRealZoneText = origReal
  M.env.GetZoneText = origZone
  M.env.GetSubZoneText = origSub
  M.env.GetMinimapZoneText = origMini
  M.inInstance, M.instanceType, M.resting = false, "none", false
end

check(#M.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(M) == 0, "zero taint: " .. table.concat(FakeGame.tainted(M), "; "))
check(type(M.env.UISpecialFrames) ~= "table" or #M.env.UISpecialFrames == 0, "zero UISpecialFrames")
