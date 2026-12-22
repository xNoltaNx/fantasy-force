-- FantasyForce World Hubs, Zephras Isle Skyborne Subzones & Battleground Landmarks Regression Suite:
-- Covers the 3 additive subzone data files registered right after RpSubZoneLines.lua and before RpForeverWorldLines.lua:
--   1. RpZephrasLines.lua       (6 strictly zone-scoped Zephras Isle subzones x 13 voices x 4 groups = 312 lines)
--   2. RpFrontierHubLines.lua   (38 strictly zone-scoped Classic + Forever frontier hubs x 7 voices x 4 groups = 1,064 lines)
--   3. RpBattlegroundLines.lua  (11 strictly zone-scoped WSG/AB/AV landmarks x 13 voices x 4 groups = 572 lines)
-- Total: 55 new subzones, 1,948 unique hand-crafted lines.
-- Run by kos.test.ts.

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

local function mk(name, class, race, extra)
  local opts = {
    name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    level = 60, sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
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

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function sent(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg end
  return out
end

local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" })
local V, R, RL, CL, EL, ZL, SZ, ZEP, FH, BG, rp =
  Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines, Z.ns.RpContextLines,
  Z.ns.RpEnemyLore, Z.ns.RpZoneLines, Z.ns.RpSubZoneLines,
  Z.ns.RpZephrasLines, Z.ns.RpFrontierHubLines, Z.ns.RpBattlegroundLines, Z.ns.rp

-- ================================================================ PART 1 ==
-- TOC load order, module exports, and SZ registration
do
  check(type(SZ) == "table", "ns.RpSubZoneLines loaded")
  check(type(ZEP) == "table" and type(ZEP.KEYS) == "table" and #ZEP.KEYS == 6,
    "ns.RpZephrasLines loaded with 6 keys, got " .. tostring(ZEP and ZEP.KEYS and #ZEP.KEYS))
  check(type(FH) == "table" and type(FH.KEYS) == "table" and #FH.KEYS == 38,
    "ns.RpFrontierHubLines loaded with 38 keys, got " .. tostring(FH and FH.KEYS and #FH.KEYS))
  check(type(BG) == "table" and type(BG.KEYS) == "table" and #BG.KEYS == 11,
    "ns.RpBattlegroundLines loaded with 11 keys, got " .. tostring(BG and BG.KEYS and #BG.KEYS))

  local idx = {}
  for i, name in ipairs(ADDON_FILES) do idx[name] = i end
  check(idx["RpSubZoneLines.lua"] and idx["RpZephrasLines.lua"] and idx["RpFrontierHubLines.lua"]
    and idx["RpBattlegroundLines.lua"] and idx["RpForeverWorldLines.lua"] and idx["RpLines.lua"],
    "all 3 new files registered in FantasyForce.toc")
  check(idx["RpZephrasLines.lua"] > idx["RpSubZoneLines.lua"] and idx["RpZephrasLines.lua"] < idx["RpForeverWorldLines.lua"],
    "RpZephrasLines.lua sits after RpSubZoneLines.lua and before RpForeverWorldLines.lua")
  check(idx["RpFrontierHubLines.lua"] > idx["RpSubZoneLines.lua"] and idx["RpFrontierHubLines.lua"] < idx["RpForeverWorldLines.lua"],
    "RpFrontierHubLines.lua sits after RpSubZoneLines.lua and before RpForeverWorldLines.lua")
  check(idx["RpBattlegroundLines.lua"] > idx["RpSubZoneLines.lua"] and idx["RpBattlegroundLines.lua"] < idx["RpForeverWorldLines.lua"],
    "RpBattlegroundLines.lua sits after RpSubZoneLines.lua and before RpForeverWorldLines.lua")

  local inSub = {}
  for _, k in ipairs(SZ.SUBZONES) do inSub[k] = true end
  for _, list in ipairs({ ZEP.KEYS, FH.KEYS, BG.KEYS }) do
    for _, k in ipairs(list) do
      check(inSub[k], "SZ.SUBZONES includes " .. k)
      check(type(SZ.LINES[k]) == "table", "SZ.LINES includes " .. k)
    end
  end
end

-- ================================================================ PART 2 ==
-- Zephras Isle 6 subzones classification, precedence over ow_zephras_isle, and cross-zone safety
do
  local zepCases = {
    { { zone = "Zephras Isle", subZone = "Thendal Village" }, "zephras_thendal" },
    { { zone = "Zephras Isle", subZone = "Shen'dar Village" }, "zephras_shendar" },
    { { zone = "Zephras Isle", subZone = "Al'Aketh Territory" }, "zephras_alaketh" },
    { { zone = "Zephras Isle", subZone = "Valanaar" }, "zephras_valanaar" },
    { { zone = "Zephras Isle", subZone = "Gustberry Lowlands" }, "zephras_gustberry" },
    { { zone = "Zephras Isle", subZone = "Shadowgale Forest" }, "zephras_shadowgale" },
    -- Skywall parent zone variant
    { { zone = "Skywall", subZone = "Valanaar" }, "zephras_valanaar" },
    -- Broad ow_zephras_isle fallback preserved for unlisted Zephras areas
    { { zone = "Zephras Isle", subZone = "" }, "ow_zephras_isle" },
    { { zone = "Zephras Isle", subZone = "Windshaper's Terrace" }, "ow_zephras_isle" },
    { { zone = "Zephras Isle", subZone = "High Order Spire" }, "ow_zephras_isle" },
  }
  for i, tc in ipairs(zepCases) do
    local got = SZ.classify(tc[1])
    check(got == tc[2], "Zephras #" .. i .. " (" .. tc[1].zone .. " / " .. tc[1].subZone .. "): expected " .. tc[2] .. ", got " .. tostring(got))
  end

  -- Cross-zone safety: none of the 6 Zephras subzones match outside Zephras Isle / Skywall
  for _, szName in ipairs({ "Thendal Village", "Shen'dar Village", "Al'Aketh", "Valanaar", "Gustberry Lowlands", "Shadowgale Forest" }) do
    for _, badZone in ipairs({ "Orgrimmar", "Stormwind City", "Elwynn Forest", "Feralas", "Un'Goro Crater" }) do
      local got = SZ.classify({ zone = badZone, subZone = szName })
      check(not (type(got) == "string" and got:match("^zephras_")),
        "Zephras cross-zone leak: " .. badZone .. " / " .. szName .. " -> " .. tostring(got))
    end
  end
end

-- ================================================================ PART 3 ==
-- All 38 Frontier Hubs: exact parent-zone match, precedence over ow_*, and zero cross-zone false matches
do
  local hubCases = {
    -- Horde (16)
    { "Stranglethorn Vale", "Grom'gol Base Camp", "hub_gromgol" },
    { "Badlands", "Kargath", "hub_kargath" },
    { "Arathi Highlands", "Hammerfall", "hub_hammerfall" },
    { "Ashenvale", "Splintertree Post", "hub_splintertree" },
    { "Feralas", "Camp Mojache", "hub_mojache" },
    { "Stonetalon Mountains", "Sun Rock Retreat", "hub_sunrock" },
    { "Thousand Needles", "Freewind Post", "hub_freewind" },
    { "Desolace", "Shadowprey Village", "hub_shadowprey" },
    { "The Hinterlands", "Revantusk Village", "hub_revantusk" },
    { "Felwood", "Bloodvenom Post", "hub_bloodvenom" },
    { "Swamp of Sorrows", "Stonard", "hub_stonard" },
    { "Silverpine Forest", "The Sepulcher", "hub_sepulcher" },
    { "The Barrens", "The Crossroads", "hub_crossroads" },
    { "The Barrens", "Camp Taurajo", "hub_taurajo" },
    { "Tirisfal Glades", "Bandarion Keep", "hub_bandarion" },
    { "The Riverglades", "Rog'mar", "hub_rogmar" },
    -- Alliance (15)
    { "Dustwallow Marsh", "Theramore Isle", "hub_theramore" },
    { "Wetlands", "Menethil Harbor", "hub_menethil" },
    { "Ashenvale", "Astranaar", "hub_astranaar" },
    { "Feralas", "Feathermoon Stronghold", "hub_feathermoon" },
    { "Duskwood", "Darkshire", "hub_darkshire" },
    { "Redridge Mountains", "Lakeshire", "hub_lakeshire" },
    { "Westfall", "Sentinel Hill", "hub_sentinelhill" },
    { "Loch Modan", "Thelsamar", "hub_thelsamar" },
    { "Darkshore", "Auberdine", "hub_auberdine" },
    { "Blasted Lands", "Nethergarde Keep", "hub_nethergarde" },
    { "Arathi Highlands", "Refuge Pointe", "hub_refugepointe" },
    { "The Hinterlands", "Aerie Peak", "hub_aeriepeak" },
    { "Western Plaguelands", "Chillwind Camp", "hub_chillwind" },
    { "Burning Steppes", "Morgan's Vigil", "hub_morgansvigil" },
    { "The Riverglades", "Farholde Keep", "hub_farholde" },
    -- Neutral / Goblin (7)
    { "Stranglethorn Vale", "Booty Bay", "hub_bootybay" },
    { "The Barrens", "Ratchet", "hub_ratchet" },
    { "Tanaris", "Gadgetzan", "hub_gadgetzan" },
    { "Winterspring", "Everlook", "hub_everlook" },
    { "Silithus", "Cenarion Hold", "hub_cenarionhold" },
    { "Eastern Plaguelands", "Light's Hope Chapel", "hub_lightshope" },
    { "The Riverglades", "Powderfuse Port", "hub_powderfuse" },
  }
  check(#hubCases == 38, "hubCases covers all 38 frontier hubs")

  local seenHubKeys = {}
  for i, tc in ipairs(hubCases) do
    local z, sz, want = tc[1], tc[2], tc[3]
    seenHubKeys[want] = true
    local got = SZ.classify({ zone = z, subZone = sz })
    check(got == want, "Hub #" .. i .. " (" .. z .. " / " .. sz .. "): expected " .. want .. ", got " .. tostring(got))

    -- Wrong parent zones must NEVER match this hub key
    for _, badZone in ipairs({ "Orgrimmar", "Ironforge", "Stormwind City", "Arathi Basin", "Zephras Isle" }) do
      local badGot = SZ.classify({ zone = badZone, subZone = sz })
      check(badGot ~= want, "Hub cross-zone false match: " .. badZone .. " / " .. sz .. " returned " .. tostring(badGot))
    end
  end
  for _, k in ipairs(FH.KEYS) do
    check(seenHubKeys[k], "hubCases tested FH key " .. k)
  end

  -- Verify Tirisfal Glades / Brill & Scarlet Watch Post are NOT disrupted by hub_bandarion
  check(SZ.classify({ zone = "Tirisfal Glades", subZone = "Brill" }) == "tirisfal_brill", "Brill stays tirisfal_brill")
  check(SZ.classify({ zone = "Tirisfal Glades", subZone = "Scarlet Watch Post" }) == nil, "Scarlet Watch Post stays nil")
end

-- ================================================================ PART 4 ==
-- All 11 BG Landmarks + strict zone scoping (zero AB/WSG/AV open-world bleed!)
do
  local bgCases = {
    -- Warsong Gulch (3)
    { "Warsong Gulch", "Silverwing Hold", "bg_wsg_silverwing" },
    { "Warsong Gulch", "Silverwing Flag Room", "bg_wsg_silverwing" },
    { "Warsong Gulch", "Warsong Lumber Mill", "bg_wsg_warsong" },
    { "Warsong Gulch", "Warsong Flag Room", "bg_wsg_warsong" },
    { "Warsong Gulch", "Warsong Gulch", "bg_wsg_mid" },
    { "Warsong Gulch", "Midfield", "bg_wsg_mid" },
    -- Arathi Basin (5)
    { "Arathi Basin", "Blacksmith", "bg_ab_blacksmith" },
    { "Arathi Basin", "Farm", "bg_ab_farm" },
    { "Arathi Basin", "Gold Mine", "bg_ab_mine" },
    { "Arathi Basin", "Lumber Mill", "bg_ab_lumber" },
    { "Arathi Basin", "Stables", "bg_ab_stables" },
    -- Alterac Valley (3)
    { "Alterac Valley", "Dun Baldar", "bg_av_dunbaldar" },
    { "Alterac Valley", "Stormpike Aid Station", "bg_av_dunbaldar" },
    { "Alterac Valley", "Frostwolf Keep", "bg_av_frostwolf" },
    { "Alterac Valley", "Frostwolf Relief Hut", "bg_av_frostwolf" },
    { "Alterac Valley", "Field of Strife", "bg_av_strife" },
    { "Alterac Valley", "Snowfall Graveyard", "bg_av_strife" },
    { "Alterac Valley", "Iceblood Garrison", "bg_av_strife" },
    { "Alterac Valley", "Stonehearth Bunker", "bg_av_strife" },
  }
  for i, tc in ipairs(bgCases) do
    local got = SZ.classify({ zone = tc[1], subZone = tc[2] })
    check(got == tc[3], "BG #" .. i .. " (" .. tc[1] .. " / " .. tc[2] .. "): expected " .. tc[3] .. ", got " .. tostring(got))
  end

  -- CRITICAL AB collision gate: generic AB node names must NEVER return bg_ab_* outside Arathi Basin,
  -- and must return nil in Westfall, Ironforge, Orgrimmar, Duskwood (and never bg_ab_* in Elwynn Forest!)
  local abGenericNames = { "Blacksmith", "Farm", "Gold Mine", "Lumber Mill", "Stables" }
  local nonElwynnZones = { "Westfall", "Ironforge", "Orgrimmar", "Duskwood", "Arathi Highlands", "Redridge Mountains" }
  for _, nodeName in ipairs(abGenericNames) do
    for _, zName in ipairs(nonElwynnZones) do
      local got = SZ.classify({ zone = zName, subZone = nodeName })
      check(got == nil, "AB collision gate: " .. zName .. " / " .. nodeName .. " must return nil, got " .. tostring(got))
    end
    -- Elwynn Forest has elwynn_goldshire zone-level fallback in RpHomelandLines, must NEVER return bg_ab_*
    local elwGot = SZ.classify({ zone = "Elwynn Forest", subZone = nodeName })
    check(not (type(elwGot) == "string" and elwGot:match("^bg_")),
      "AB collision gate: Elwynn Forest / " .. nodeName .. " must NEVER return bg_*, got " .. tostring(elwGot))
  end

  -- WSG / AV generic subzone terms outside their BG
  for _, badTerm in ipairs({ "Tunnel", "Ramp", "Balcony", "Field", "Aid Station", "Relief Hut", "Snowfall", "Silverwing Hold", "Frostwolf Keep" }) do
    for _, zName in ipairs({ "Orgrimmar", "Ironforge", "Westfall", "Duskwood" }) do
      local got = SZ.classify({ zone = zName, subZone = badTerm })
      check(got == nil, "BG cross-zone gate: " .. zName .. " / " .. badTerm .. " must return nil, got " .. tostring(got))
    end
  end
end

-- ================================================================ PART 5 ==
-- Exhaustive quality & canon audit of ALL 1,948 lines across all 55 new subzones
do
  local GROUPS = { "social", "cheer", "ease", "battle" }
  local CORE_VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local ALL13_VOICES = {
    "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual",
    "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
  }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }

  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }

  -- ANIM_ECHO root patterns: emote action clause (before any quote) must never echo its DoEmote token
  local ANIM_ECHO_PATS = {
    WAVE = { "%f[%a]wave[sd]?%f[%A]", "%f[%a]waving%f[%A]" },
    BOW = { "%f[%a]bow[se]?d?%f[%A]", "%f[%a]bowing%f[%A]" },
    SALUTE = { "%f[%a]salut[ei]%a*%f[%A]" },
    NOD = { "%f[%a]nod[sd]?%f[%A]", "%f[%a]nodding%f[%A]" },
    LAUGH = { "%f[%a]laugh%a*%f[%A]" },
    CHUCKLE = { "%f[%a]chuckl%a*%f[%A]" },
    CHEER = { "%f[%a]cheer%a*%f[%A]" },
    ROAR = { "%f[%a]roar%a*%f[%A]" },
    POINT = { "%f[%a]point[se]?d?%f[%A]", "%f[%a]pointing%f[%A]" },
    FLEX = { "%f[%a]flex%a*%f[%A]" },
    APPLAUD = { "%f[%a]applaud%a*%f[%A]" },
    KNEEL = { "%f[%a]kneel%a*%f[%A]" },
    THANK = { "%f[%a]thank%a*%f[%A]" },
  }

  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  VALID_TOKENS.spec = true
  VALID_TOKENS.school = true
  VALID_TOKENS.zone = true
  VALID_TOKENS.subzone = true

  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
  local AVIAN_MYTH = {
    "wingmate", "high nest", "%f[%a]wings?%f[%A]", "plumage", "pinions?", "%f[%a]beak%f[%A]", "%f[%a]talons?%f[%A]", "well flown",
  }
  local WEAPON_SPEAKER = {
    "%f[%a]my%s+sword%f[%A]", "%f[%a]my%s+blade%f[%A]", "%f[%a]my%s+axe%f[%A]", "%f[%a]my%s+staff%f[%A]",
    "%f[%a]my%s+wand%f[%A]", "%f[%a]my%s+dagger%f[%A]", "%f[%a]my%s+bow%f[%A]", "%f[%a]my%s+shield%f[%A]",
    "%f[%a]my%s+mace%f[%A]", "%f[%a]my%s+hammer%f[%A]", "%f[%a]our%s+steel%f[%A]", "%f[%a]your%s+blade%f[%A]",
  }
  local TOWN_DUNGEON_TALK = {
    "pull the boss", "raid boss", "boss kill", "loot table", "clear the dungeon", "wipe", "our tank", "tank the",
  }

  local NEW_SET = {}
  local ZEP_SET, FH_SET, BG_SET = {}, {}, {}
  for _, k in ipairs(ZEP.KEYS) do NEW_SET[k] = true; ZEP_SET[k] = true end
  for _, k in ipairs(FH.KEYS) do NEW_SET[k] = true; FH_SET[k] = true end
  for _, k in ipairs(BG.KEYS) do NEW_SET[k] = true; BG_SET[k] = true end

  -- Collect all existing lines outside our 55 new keys for global uniqueness
  local existingGlobal = {}
  local function regExisting(text, tag)
    if type(text) == "string" and text ~= "" and not existingGlobal[text] then
      existingGlobal[text] = tag
    end
  end
  for vKey, sits in pairs(V.LINES or {}) do
    for sKey, list in pairs(sits) do
      if type(list) == "table" then
        for _, e in ipairs(list) do if type(e) == "table" then regExisting(e[2], "V." .. vKey .. "." .. sKey) end end
      end
    end
  end
  for scope, sits in pairs(RL and RL.RACE_LINES or {}) do
    for sKey, races in pairs(sits) do
      if type(races) == "table" then
        for rKey, voices in pairs(races) do
          if type(voices) == "table" then
            for vKey, list in pairs(voices) do
              if type(list) == "table" then
                for _, e in ipairs(list) do if type(e) == "table" then regExisting(e[2], "RL." .. scope .. "." .. sKey) end end
              end
            end
          end
        end
      end
    end
  end
  for zKey, byGroup in pairs(ZL and ZL.LINES or {}) do
    for grp, byVoice in pairs(byGroup) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do regExisting(e[2], "ZL." .. zKey .. "." .. grp .. "." .. voice) end
      end
    end
  end
  for szKey, byGroup in pairs(SZ.LINES or {}) do
    if not NEW_SET[szKey] then
      for grp, byVoice in pairs(byGroup) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do regExisting(e[2], "SZ." .. szKey .. "." .. grp .. "." .. voice) end
        end
      end
    end
  end

  local QUOTE = '"'
  local TARGET12 = "Kargathblade"
  local seenNew = {}
  local countZep, countFH, countBG = 0, 0, 0
  local comboCount = 0

  local function auditKeys(keys, voiceList, bucketTag)
    local count = 0
    for _, key in ipairs(keys) do
      local byGroup = SZ.LINES[key]
      check(type(byGroup) == "table", "SZ.LINES." .. key .. " exists")
      for _, grp in ipairs(GROUPS) do
        local inside = 0 -- this group's lines that can be said under a roof
        local byVoice = byGroup[grp]
        check(type(byVoice) == "table", "SZ.LINES." .. key .. "." .. grp .. " exists")
        for _, vKey in ipairs(voiceList) do
          local list = byVoice[vKey]
          local where = bucketTag .. "." .. key .. "." .. grp .. "." .. vKey
          check(type(list) == "table" and #list >= 1, where .. ": need >= 1 line")
          for i, e in ipairs(list) do
            count = count + 1
            local loc = where .. "[" .. i .. "]"
            local kind, text, anim = e[1], e[2], e[3]
            check(kind == "say" or kind == "emote", loc .. ": kind must be say or emote")
            check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
            check(not seenNew[text], loc .. ": duplicate line (also in " .. tostring(seenNew[text]) .. "): " .. text)
            check(not existingGlobal[text], loc .. ": collides with existing line (" .. tostring(existingGlobal[text]) .. "): " .. text)
            seenNew[text] = loc

            -- Pure 7-bit printable ASCII
            for b = 1, #text do
              local code = string.byte(text, b)
              check(code >= 32 and code <= 126, loc .. ": non-ASCII byte " .. code .. ": " .. text)
            end
            -- Valid tokens
            for tok in text:gmatch("{(%a+)}") do
              check(VALID_TOKENS[tok:lower()], loc .. ": unknown token {" .. tok .. "}: " .. text)
            end
            -- Gender-neutral
            local padded = " " .. text .. " "
            for _, pat in ipairs(GENDERED) do
              check(not padded:find("[^%a']" .. pat .. "[^%a']"), loc .. ": gendered word (" .. pat .. "): " .. text)
            end
            -- Weapon-agnostic
            local low = text:lower()
            for _, pat in ipairs(WEAPON_SPEAKER) do
              check(not low:find(pat), loc .. ": weapon-assuming phrase (" .. pat .. "): " .. text)
            end
            -- Zephras-specific canon & indoor-safety checks
            if ZEP_SET[key] then
              for _, pat in ipairs(AVIAN_MYTH) do
                check(not low:find(pat), loc .. ": avian-myth word (" .. pat .. "): " .. text)
              end
              -- ridges, piers and the harbor are left outside by R.isIndoorSafe (R3 P1-1); no weather or camp at all
              check(not R.isOutdoorLine(text), loc .. ": Zephras line names open country: " .. text)
              if R.isIndoorSafe(text) then inside = inside + 1 end
              -- Also verify V.fill across all races has 0 avian-myth words
              for _, race in ipairs(RACES) do
                local filledLow = V.fill(text, race, "Human"):lower()
                for _, pat in ipairs(AVIAN_MYTH) do
                  check(not filledLow:find(pat), loc .. " (fill/" .. race .. "): avian-myth word (" .. pat .. "): " .. filledLow)
                end
              end
            end
            -- Frontier town check: no dungeon-pull / boss-kill talk
            if FH_SET[key] then
              for _, bad in ipairs(TOWN_DUNGEON_TALK) do
                check(not low:find(bad, 1, true), loc .. ": dungeon/boss talk in town (" .. bad .. "): " .. text)
              end
            end
            -- Emote formatting & ZERO ANIM_ECHO
            if kind == "emote" then
              check(text:match("^%l"), loc .. ": emote starts lowercase: " .. text)
              local q = select(2, text:gsub(QUOTE, ""))
              check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), loc .. ": valid emote quotes: " .. text)
              if q == 2 then comboCount = comboCount + 1 end
              if anim ~= nil and ANIM_ECHO_PATS[anim] then
                local actionPart = text:match('^([^"]+)') or text
                local actLow = actionPart:lower()
                for _, pat in ipairs(ANIM_ECHO_PATS[anim]) do
                  check(not actLow:find(pat), loc .. ": ANIM_ECHO (" .. anim .. " echoed in action): " .. actionPart)
                end
              end
            end
            -- Valid DoEmote
            if anim ~= nil then
              check(type(anim) == "string" and anim == anim:upper(), loc .. ": uppercase anim: " .. tostring(anim))
              check(not BAD_ANIM[anim], loc .. ": banned TALK_ANIMS token: " .. tostring(anim))
              check(ANIM_OK[anim], loc .. ": anim must be in R.ANIMS: " .. tostring(anim))
            end
            -- Shaping & byte-limit check across all 6 races x 2 strengths x 4 channels
            for _, race in ipairs(RACES) do
              for _, strength in ipairs({ "light", "thick" }) do
                local shaped = V.make(text, race, strength, "Human")
                local expanded = R.withTarget(shaped, TARGET12, nil, { zone = "Zephras Isle", subZone = "Valanaar", inInstance = false })
                check(not expanded:find("[{}]"), loc .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. expanded)
                for b = 1, #expanded do
                  local code = string.byte(expanded, b)
                  check(code >= 32 and code <= 126, loc .. " (" .. race .. "/" .. strength .. "): non-ASCII after shaping: " .. expanded)
                end
                check(#expanded <= R.LIMIT, loc .. " (" .. race .. "/" .. strength .. "): > 253B (" .. #expanded .. "): " .. expanded)
                local lineObj = { kind = kind, text = expanded, anim = anim }
                check(R.problem(lineObj) == nil, loc .. " (" .. race .. "/" .. strength .. "): R.problem failed: " .. tostring(R.problem(lineObj)))
                for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
                  local outMsg = R.outgoing(lineObj, chatType, false, false)
                  check(#outMsg >= 1 and #outMsg <= (chatType == "GUILD" and 1 or 2)
                    and #outMsg[1].text <= R.CHAT_LIMIT
                    and (not outMsg[2] or #outMsg[2].text <= R.CHAT_LIMIT),
                    loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): outgoing message limit violation")
                end
              end
            end
          end
        end
        check(not ZEP_SET[key] or inside >= 4, bucketTag .. "." .. key .. "." .. grp .. ": lines to say indoors: " .. inside)
        -- Verify ALL 13 voices resolve non-empty via V.subZoneLines (direct or near fallback)
        for _, vKey in ipairs(ALL13_VOICES) do
          local whoV = R.who({ voice = vKey, race = "skyborne", strength = "light", class = "MAGE", faction = "Alliance" })
          local res = V.subZoneLines(whoV, key, grp)
          check(type(res) == "table" and #res >= 1,
            bucketTag .. "." .. key .. "." .. grp .. " failed 13-voice resolution for " .. vKey)
        end
      end
    end
    return count
  end

  countZep = auditKeys(ZEP.KEYS, ALL13_VOICES, "ZEP")
  countFH = auditKeys(FH.KEYS, CORE_VOICES, "FH")
  countBG = auditKeys(BG.KEYS, ALL13_VOICES, "BG")

  check(countZep == 312, "RpZephrasLines.lua exact line count == 312, got " .. countZep)
  check(countFH == 1064, "RpFrontierHubLines.lua exact line count == 1064, got " .. countFH)
  check(countBG == 572, "RpBattlegroundLines.lua exact line count == 572, got " .. countBG)
  check(comboCount >= 20, "2-part /e + /say combo lines present (>= 20), got " .. comboCount)
end

-- ================================================================ PART 6 ==
-- End-to-end /rp integration across Zephras Isle, Frontier Hubs, and Battlegrounds
do
  local origReal = Z.env.GetRealZoneText
  local origZone = Z.env.GetZoneText
  local origSub = Z.env.GetSubZoneText
  local origMini = Z.env.GetMinimapZoneText

  local e2eSpots = {
    { "Zephras Isle", "Valanaar", "zephras_valanaar", false, "none", "/rp hello" },
    { "Zephras Isle", "Thendal Village", "zephras_thendal", false, "none", "/rp rest" },
    { "The Barrens", "The Crossroads", "hub_crossroads", false, "none", "/rp hello" },
    { "Tirisfal Glades", "Bandarion Keep", "hub_bandarion", false, "none", "/rp hello" },
    { "The Riverglades", "Powderfuse Port", "hub_powderfuse", false, "none", "/rp laugh" },
    { "Arathi Basin", "Blacksmith", "bg_ab_blacksmith", true, "pvp", "/rp onward" },
    { "Warsong Gulch", "Silverwing Hold", "bg_wsg_silverwing", true, "pvp", "/rp onward" },
    { "Alterac Valley", "Field of Strife", "bg_av_strife", true, "pvp", "/rp onward" },
  }
  for _, sp in ipairs(e2eSpots) do
    Z.env.GetRealZoneText = function() return sp[1] end
    Z.env.GetZoneText = function() return sp[1] end
    Z.env.GetSubZoneText = function() return sp[2] end
    Z.env.GetMinimapZoneText = function() return sp[2] end
    Z.inInstance, Z.instanceType, Z.resting = sp[4], sp[5], false
    local info = rp.locationInfo()
    check(info.subKey == sp[3], "E2E " .. sp[1] .. " / " .. sp[2] .. " -> " .. sp[3] .. ", got " .. tostring(info.subKey))
    local before = #(Z.said or {})
    check(slash(Z, sp[6]), "E2E " .. sp[6] .. " in " .. sp[2] .. " succeeds")
    local out = sent(Z, before)
    check(#out >= 1 and #out <= 2, "E2E " .. sp[6] .. " in " .. sp[2] .. " emits 1-2 messages, got " .. #out)
    check(not out[1]:find("[{}]"), "E2E " .. sp[6] .. " in " .. sp[2] .. " leaks zero braces: " .. out[1])
  end

  Z.env.GetRealZoneText = origReal
  Z.env.GetZoneText = origZone
  Z.env.GetSubZoneText = origSub
  Z.env.GetMinimapZoneText = origMini
  Z.inInstance, Z.instanceType, Z.resting = false, "none", false
end

check(#(Z.blocked or {}) == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(type(Z.env.UISpecialFrames) ~= "table" or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames")
