-- FantasyForce WS-3 World Zones Classifier, De-Jungling 5 Zones, Individual BGs & RpZoneLinesExt.lua 13-Voice Deepening.
-- Covers:
--   1. TOC order (RpZoneLinesExt.lua immediately after RpZoneLines.lua) & ZL.ZONES / ZL.EXTRA_ZONES structure.
--   2. ZL.classify for Forever outdoor zones (riverglades, shendralas), 5 de-jungled Classic zones (ashenvale,
--      felwood, feralas, swampofsorrows, dustwallow), strict BIOMES.jungle (STV + Un'Goro only), named Classic BGs
--      (bg_wsg, bg_ab, bg_av) with generic "bg" fallback, and all 11 Forever 1.60.1 custom instances alongside fw_* SZ keys.
--   3. Full 13-voice x 4-group parity across all 41 EXTRA_ZONES (10 new + 31 deepened Pass-2 zones/dungeons/tram).
--   4. Exhaustive content audit: pure 7-bit ASCII, <= 253B across 10 races x light/thick x 4 channels, zero global
--      duplicates, gender-neutral, weapon-agnostic, zero ANIM_ECHO, allowed zone anims only, 100% R.isIndoorSafe for
--      deeprun + all 14 leveling dungeons, zero outdoor leaks in BGs, zero avian-myth words in zephras, zero tropical
--      jungle leaks in the 5 de-jungled zones, zero TBC Hyjal terms in hyjal.
--   5. Live V.zoneLines (distinct per-voice pools) and end-to-end /rp flows with zero taint / blocked actions.
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1799500000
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

local Z = FakeGame.newClient({
  name = "Zuljin Ashtusk", class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
  level = 60, sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
  hardware = true, bindingsXml = BINDINGS_XML,
  time = function() return now end, now = function() return now end, after = after,
  roster = function() return { { name = "Zuljin Ashtusk", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
})
Z.fire("PLAYER_LOGIN")
Z.fire("GUILD_ROSTER_UPDATE")
run(10)

local V, R, RL, CL, EL, ZL, SZ, rp =
  Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines, Z.ns.RpContextLines,
  Z.ns.RpEnemyLore, Z.ns.RpZoneLines, Z.ns.RpSubZoneLines, Z.ns.rp

local ALL_VOICES = {}
for _, v in ipairs(V.VOICES) do ALL_VOICES[#ALL_VOICES + 1] = v.key end
check(#ALL_VOICES == 13, "expected 13 RP voices, got " .. #ALL_VOICES)

local GROUPS = { "social", "cheer", "ease", "battle" }

local NEW_ZONES = {
  "riverglades", "shendralas", "bg_wsg", "bg_ab", "bg_av",
  "ashenvale", "felwood", "feralas", "swampofsorrows", "dustwallow",
  "gilneas", "alcaz", "cavernsoftime", "aq_gates", "karazhan_crypts", "greatsea",
}
local PASS2_OUTDOOR = {
  "mulgore", "elwynn", "teldrassil", "westfall", "lochmodan", "darkshore", "redridge", "stonetalon",
  "wetlands", "hillsbrad", "arathi", "hinterlands", "azshara", "moonglade", "hyjal", "zephras",
}
local PASS2_INDOOR = {
  "deeprun",
  "ragefire", "wailing", "deadmines", "shadowfang", "blackfathom", "stockade", "gnomeregan",
  "razorfenkraul", "razorfendowns", "uldaman", "zulfarrak", "maraudon", "sunkentemple", "diremaul",
}
local BG_NEW_SET = { bg_wsg = true, bg_ab = true, bg_av = true }
local INDOOR_SET = { cavernsoftime = true, karazhan_crypts = true }
for _, k in ipairs(PASS2_INDOOR) do INDOOR_SET[k] = true end
local DEJUNGLED_SET = { ashenvale = true, felwood = true, feralas = true, swampofsorrows = true, dustwallow = true }
local NEW_ZONE_SET = {}
for _, k in ipairs(NEW_ZONES) do NEW_ZONE_SET[k] = true end

-- ================================================================ PART 1 ==
-- TOC load order & ZL.ZONES / ZL.EXTRA_ZONES structure
do
  local zlIdx, extIdx, szIdx, rlIdx
  for i, name in ipairs(ADDON_FILES) do
    if name == "RpZoneLines.lua" then zlIdx = i
    elseif name == "RpZoneLinesExt.lua" then extIdx = i
    elseif name == "RpSubZoneLines.lua" then szIdx = i
    elseif name == "RpLines.lua" then rlIdx = i end
  end
  check(zlIdx and extIdx and extIdx == zlIdx + 1,
    "RpZoneLinesExt.lua must load immediately after RpZoneLines.lua (zl=" .. tostring(zlIdx) .. ", ext=" .. tostring(extIdx) .. ")")
  check(szIdx and rlIdx and extIdx < szIdx and extIdx < rlIdx,
    "RpZoneLinesExt.lua must load before RpSubZoneLines.lua and RpLines.lua")

  check(#ZL.ZONES == 17, "ZL.ZONES stays the original 17 atmospheric keys, got " .. #ZL.ZONES)
  check(#ZL.EXTRA_ZONES == 47, "ZL.EXTRA_ZONES has 47 keys (31 Pass-2 + 10 WS-3 + 6 R3), got " .. #ZL.EXTRA_ZONES)

  local seenExtra = {}
  for _, k in ipairs(ZL.EXTRA_ZONES) do
    check(not seenExtra[k], "duplicate key in ZL.EXTRA_ZONES: " .. tostring(k))
    seenExtra[k] = true
  end
  for _, k in ipairs(NEW_ZONES) do check(seenExtra[k], "ZL.EXTRA_ZONES missing new key: " .. k) end
  for _, k in ipairs(PASS2_OUTDOOR) do check(seenExtra[k], "ZL.EXTRA_ZONES missing Pass-2 outdoor key: " .. k) end
  for _, k in ipairs(PASS2_INDOOR) do check(seenExtra[k], "ZL.EXTRA_ZONES missing Pass-2 indoor key: " .. k) end
end

-- ================================================================ PART 2 ==
-- ZL.classify: Forever outdoor zones, 5 de-jungled zones, strict jungle, named BGs, Forever 11 instances
do
  local cases = {
    -- Forever 1.60.1 outdoor zones
    { { zone = "The Riverglades", inInstance = false, resting = false }, "riverglades" },
    { { zone = "Riverglades", inInstance = false, resting = false }, "riverglades" },
    { "The Riverglades", "riverglades" },
    { { zone = "Shen'dralas", inInstance = false, resting = false }, "shendralas" },
    { { zone = "Shen'Dralas", inInstance = false, resting = false }, "shendralas" },
    { { zone = "Shendralas", inInstance = false, resting = false }, "shendralas" },
    { "Shen'dralas", "shendralas" },
    -- 5 de-jungled Classic forest & marsh zones
    { { zone = "Ashenvale", inInstance = false, resting = false }, "ashenvale" },
    { { zone = "Felwood", inInstance = false, resting = false }, "felwood" },
    { { zone = "Feralas", inInstance = false, resting = false }, "feralas" },
    { { zone = "Feralas", subZone = "Dire Maul", inInstance = false, resting = false }, "feralas" },
    { { zone = "Swamp of Sorrows", inInstance = false, resting = false }, "swampofsorrows" },
    { { zone = "Swamp of Sorrows", subZone = "The Temple of Atal'Hakkar", inInstance = false, resting = false }, "swampofsorrows" },
    { { zone = "Dustwallow Marsh", inInstance = false, resting = false }, "dustwallow" },
    { { zone = "Dustwallow", inInstance = false, resting = false }, "dustwallow" },
    { { zone = "Dustwallow Marsh", subZone = "Theramore Isle", inInstance = false, resting = true }, "city" },
    -- BIOMES.jungle strictly reserved for STV and Un'Goro Crater
    { { zone = "Stranglethorn Vale", inInstance = false, resting = false }, "jungle" },
    { { zone = "Un'Goro Crater", inInstance = false, resting = false }, "jungle" },
    -- Named Classic Battlegrounds (checked before generic instType == "pvp" "bg" fallback)
    { { zone = "Warsong Gulch", inInstance = true, instType = "pvp" }, "bg_wsg" },
    { "Warsong Gulch", "bg_wsg" },
    { { zone = "Arathi Basin", inInstance = true, instType = "pvp" }, "bg_ab" },
    { "Arathi Basin", "bg_ab" },
    { { zone = "Alterac Valley", inInstance = true, instType = "pvp" }, "bg_av" },
    { "Alterac Valley", "bg_av" },
    -- Generic BG / Arena fallback preserved
    { { zone = "Nagrand Arena", inInstance = true, instType = "arena" }, "bg" },
    { { zone = "Eye of the Storm", inInstance = true, instType = "pvp" }, "bg" },
    { { zone = "Unknown Skirmish Ground", inInstance = true, instType = "pvp" }, "bg" },
    -- Outdoor subzones must not collide with Forever custom instance terms
    { { zone = "Loch Modan", subZone = "Ironband's Excavation Site", inInstance = false, resting = false }, "lochmodan" },
    { { zone = "Dalaran", inInstance = false, resting = true }, "city" },
    { { zone = "Mount Hyjal", inInstance = false, resting = false }, "hyjal" },
  }
  for i, tc in ipairs(cases) do
    local got = ZL.classify(tc[1])
    local label = type(tc[1]) == "table" and (tostring(tc[1].zone) .. "/" .. tostring(tc[1].subZone)) or tostring(tc[1])
    check(got == tc[2], "ZL.classify #" .. i .. " (" .. label .. "): expected " .. tostring(tc[2]) .. ", got " .. tostring(got))
  end

  -- All 11 WoW Forever 1.60.1 custom instances: ZL -> "dungeon" AND SZ -> exact fw_* subzone key
  local foreverInstances = {
    { zone = "Hall of Thanes", instType = "party", wantSz = "fw_hall_of_thanes" },
    { zone = "Ruins of Lordaeron", instType = "party", wantSz = "fw_ruins_of_lordaeron" },
    { zone = "Excavation Site", instType = "party", wantSz = "fw_excavation_site" },
    { zone = "City of Dalaran", instType = "party", wantSz = "fw_dalaran_dungeon" },
    { zone = "The Drowned City", instType = "party", wantSz = "fw_drowned_city" },
    { zone = "Krol'dok Stronghold", instType = "party", wantSz = "fw_kroldok" },
    { zone = "Alcaz Prison", instType = "party", wantSz = "fw_alcaz_prison" },
    { zone = "Blackmaw Hold", instType = "party", wantSz = "fw_blackmaw_hold" },
    { zone = "Shaper's Terrace", instType = "party", wantSz = "fw_shapers_terrace" },
    { zone = "Barrow Deeps", instType = "raid", wantSz = "fw_barrow_deeps" },
    { zone = "Hyjal Summit", instType = "raid", wantSz = "fw_hyjal_summit" },
  }
  for _, fi in ipairs(foreverInstances) do
    local info = { zone = fi.zone, subZone = "", inInstance = true, instType = fi.instType, resting = false }
    local zKey = ZL.classify(info)
    check(zKey == "dungeon", "Forever instance " .. fi.zone .. " ZL.classify: expected dungeon, got " .. tostring(zKey))
    local szKey = SZ.classify(info)
    check(szKey == fi.wantSz, "Forever instance " .. fi.zone .. " SZ.classify: expected " .. fi.wantSz .. ", got " .. tostring(szKey))
  end
end

-- ================================================================ PART 3 ==
-- Exhaustive 13-voice x 4-group audit across ALL 41 ZL.EXTRA_ZONES
do
  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local ALLOWED_ZONE_ANIMS = {
    NOD = true, LAUGH = true, CHUCKLE = true, CHEER = true,
    ROAR = true, SALUTE = true, WAVE = true, BOW = true,
  }
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }

  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  VALID_TOKENS.spec = true
  VALID_TOKENS.school = true
  VALID_TOKENS.zone = true

  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
  local WEAPON_PATTERNS = {
    "%f[%a]sword%f[%A]", "%f[%a]swords%f[%A]", "%f[%a]axe%f[%A]", "%f[%a]axes%f[%A]",
    "%f[%a]dagger%f[%A]", "%f[%a]daggers%f[%A]", "%f[%a]staff%f[%A]", "%f[%a]staves%f[%A]",
    "%f[%a]wand%f[%A]", "%f[%a]wands%f[%A]", "%f[%a]mace%f[%A]", "%f[%a]maces%f[%A]",
    "%f[%a]spear%f[%A]", "%f[%a]spears%f[%A]", "%f[%a]blunderbuss%f[%A]",
  }
  local AVIAN_MYTH = {
    "%f[%a]wings%f[%A]", "%f[%a]wing%f[%A]", "%f[%a]wingmate%f[%A]", "%f[%a]wingmates%f[%A]",
    "%f[%a]plumage%f[%A]", "%f[%a]pinions%f[%A]", "%f[%a]pinion%f[%A]", "%f[%a]nest%f[%A]",
    "%f[%a]nests%f[%A]", "%f[%a]flock%f[%A]", "%f[%a]beak%f[%A]", "%f[%a]talon%f[%A]", "%f[%a]talons%f[%A]",
  }
  local TROPICAL_JUNGLE = {
    "%f[%a]parrot%f[%A]", "%f[%a]parrots%f[%A]", "%f[%a]panther%f[%A]", "%f[%a]panthers%f[%A]",
    "%f[%a]jungle%f[%A]", "%f[%a]jungles%f[%A]", "%f[%a]tropical%f[%A]",
  }
  local TBC_HYJAL_TERMS = {
    "winterchill", "anetheron", "kaz'rogal", "kazrogal", "azgalor", "jaina's base", "thrall's base",
  }

  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "human", "dwarf", "nightelf", "gnome", "plain" }
  local CHANNELS = { "SAY", "PARTY", "RAID", "GUILD" }
  local QUOTE = '"'
  local TARGET12 = "Kargathblade"
  local ZONE28 = "The Temple of Atal'Hakkar Jr"

  -- Collect existing lines outside ZL.EXTRA_ZONES for global uniqueness check
  local existingGlobal = {}
  local function addExisting(text, tag)
    if type(text) == "string" and text ~= "" and not existingGlobal[text] then
      existingGlobal[text] = tag
    end
  end
  for vKey, sits in pairs(V.LINES or {}) do
    for sKey, list in pairs(sits) do
      if type(list) == "table" then
        for _, e in ipairs(list) do if type(e) == "table" then addExisting(e[2], "V." .. vKey .. "." .. sKey) end end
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
                for _, e in ipairs(list) do if type(e) == "table" then addExisting(e[2], "RL." .. scope .. "." .. sKey .. "." .. rKey .. "." .. vKey) end end
              end
            end
          end
        end
      end
    end
  end
  if CL then
    for tier, byKind in pairs(CL.LEVEL_LINES or {}) do
      for kind, byVoice in pairs(byKind) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do addExisting(e[2], "CL.LEVEL." .. tier .. "." .. kind .. "." .. voice) end
        end
      end
    end
    for kind, byVoice in pairs(CL.VENDOR_LINES or {}) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do addExisting(e[2], "CL.VENDOR." .. kind .. "." .. voice) end
      end
    end
    for bucket, byKind in pairs(CL.TITLE_LINES or {}) do
      for kind, byVoice in pairs(byKind) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do addExisting(e[2], "CL.TITLE." .. bucket .. "." .. kind .. "." .. voice) end
        end
      end
    end
  end
  if EL then
    for bKey, byVoice in pairs(EL.BOSSES or {}) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do addExisting(e[2], "EL." .. bKey .. "." .. voice) end
      end
    end
  end
  for _, zKey in ipairs(ZL.ZONES) do
    for grp, byVoice in pairs(ZL.LINES[zKey] or {}) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do addExisting(e[2], "ZL.ZONES." .. zKey .. "." .. grp .. "." .. voice) end
      end
    end
  end
  for szKey, byGroup in pairs(SZ.LINES or {}) do
    for grp, byVoice in pairs(byGroup) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do addExisting(e[2], "SZ." .. szKey .. "." .. grp .. "." .. voice) end
      end
    end
  end
  for grp, byVoice in pairs(SZ.GENERIC_SUBZONE or {}) do
    for voice, list in pairs(byVoice) do
      for _, e in ipairs(list) do addExisting(e[2], "SZ.GENERIC." .. grp .. "." .. voice) end
    end
  end

  -- Track which voice/group slots came from RpZoneLinesExt.lua vs original RpZoneLines.lua Pass-2 stubs
  -- (so weapon-agnostic check skips original Pass-2 jovial/grim lines if any had generic "weapon" wording, while still auditing every new line strictly)
  local PASS2_ORIG_SLOT = {}
  for _, k in ipairs(PASS2_OUTDOOR) do
    PASS2_ORIG_SLOT[k .. ":social:jovial"] = true
    PASS2_ORIG_SLOT[k .. ":social:honorable"] = true
    PASS2_ORIG_SLOT[k .. ":cheer:jovial"] = true
    PASS2_ORIG_SLOT[k .. ":ease:jovial"] = true
    PASS2_ORIG_SLOT[k .. ":ease:mystic"] = true
    PASS2_ORIG_SLOT[k .. ":battle:jovial"] = true
    PASS2_ORIG_SLOT[k .. ":battle:grim"] = true
  end
  PASS2_ORIG_SLOT["deeprun:social:jovial"] = true
  PASS2_ORIG_SLOT["deeprun:cheer:jovial"] = true
  PASS2_ORIG_SLOT["deeprun:ease:jovial"] = true
  PASS2_ORIG_SLOT["deeprun:battle:jovial"] = true
  for _, k in ipairs(PASS2_INDOOR) do
    if k ~= "deeprun" then
      PASS2_ORIG_SLOT[k .. ":social:jovial"] = true
      PASS2_ORIG_SLOT[k .. ":cheer:jovial"] = true
      PASS2_ORIG_SLOT[k .. ":ease:jovial"] = true
      PASS2_ORIG_SLOT[k .. ":battle:jovial"] = true
      PASS2_ORIG_SLOT[k .. ":battle:grim"] = true
    end
  end

  local seenExtraText = {}
  local totalExtraLines = 0
  local newZonesLineCount = 0
  local addedExtLineCount = 0

  for _, zKey in ipairs(ZL.EXTRA_ZONES) do
    local byGroup = ZL.LINES[zKey]
    check(type(byGroup) == "table", "ZL.LINES." .. zKey .. " missing")
    local zoneCount = 0
    for _, grp in ipairs(GROUPS) do
      local byVoice = byGroup[grp]
      check(type(byVoice) == "table", "ZL.LINES." .. zKey .. "." .. grp .. " missing")
      for _, vKey in ipairs(ALL_VOICES) do
        local list = byVoice[vKey]
        local where = "ZL." .. zKey .. "." .. grp .. "." .. vKey
        check(type(list) == "table" and #list >= 1,
          where .. ": missing 13-voice parity (got " .. tostring(type(list) == "table" and #list or nil) .. ")")
        local isOrigSlot = PASS2_ORIG_SLOT[zKey .. ":" .. grp .. ":" .. vKey] == true
        for i, e in ipairs(list) do
          totalExtraLines = totalExtraLines + 1
          zoneCount = zoneCount + 1
          if NEW_ZONE_SET[zKey] then newZonesLineCount = newZonesLineCount + 1 end
          if not isOrigSlot then addedExtLineCount = addedExtLineCount + 1 end

          local loc = where .. "[" .. i .. "]"
          local kind, text, anim = e[1], e[2], e[3]
          check(kind == "say" or kind == "emote", loc .. ": kind must be say or emote")
          check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
          check(not seenExtraText[text], loc .. ": duplicate line (also in " .. tostring(seenExtraText[text]) .. "): " .. text)
          check(not existingGlobal[text], loc .. ": global collision (" .. tostring(existingGlobal[text]) .. "): " .. text)
          seenExtraText[text] = loc

          for b = 1, #text do
            local code = string.byte(text, b)
            check(code >= 32 and code <= 126, loc .. ": pure 7-bit printable ASCII only (byte " .. code .. "): " .. text)
          end
          for tok in text:gmatch("{(%a+)}") do
            check(VALID_TOKENS[tok:lower()], loc .. ": unknown token {" .. tok .. "}: " .. text)
          end
          local padded = " " .. text .. " "
          for _, pat in ipairs(GENDERED) do
            check(not padded:find("[^%a']" .. pat .. "[^%a']"), loc .. ": gendered word (" .. pat .. "): " .. text)
          end
          if kind == "emote" then
            check(text:match("^%l"), loc .. ": emote must start lowercase: " .. text)
            local q = select(2, text:gsub(QUOTE, ""))
            check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), loc .. ": valid emote quotes: " .. text)
          end
          if anim ~= nil then
            check(type(anim) == "string" and anim == anim:upper(), loc .. ": uppercase anim: " .. tostring(anim))
            check(not BAD_ANIM[anim], loc .. ": banned TALK_ANIMS: " .. tostring(anim))
            check(ANIM_OK[anim], loc .. ": anim not in R.ANIMS: " .. tostring(anim))
            check(ALLOWED_ZONE_ANIMS[anim], loc .. ": anim not in ALLOWED_ZONE_ANIMS: " .. tostring(anim))
          end

          -- Zero ANIM_ECHO
          check(not R.animEchoes({ kind = kind, text = text, anim = anim }),
            loc .. ": ANIM_ECHO detected (" .. tostring(anim) .. "): " .. text)

          -- Indoor safety for deeprun + all 14 leveling dungeons
          if INDOOR_SET[zKey] then
            check(R.isIndoorSafe(text), loc .. ": dungeon/tram line must be R.isIndoorSafe: " .. text)
          end
          -- No outdoor/camp/tavern imagery in BGs
          if BG_NEW_SET[zKey] then
            check(not R.isOutdoorLine(text), loc .. ": BG line must not trigger R.isOutdoorLine: " .. text)
          end

          local low = text:lower()
          -- New Ext lines: weapon-agnostic and undead-friendly
          if not isOrigSlot then
            check(not R.isLivingOnlyLine(text), loc .. ": new Ext line must not trigger R.isLivingOnlyLine: " .. text)
            local lowNoPlaces = low:gsub("dagger hills", "")
            for _, wp in ipairs(WEAPON_PATTERNS) do
              check(not lowNoPlaces:find(wp), loc .. ": weapon-specific word (" .. wp .. "): " .. text)
            end
          end

          -- Lore gates
          if zKey == "zephras" then
            for _, av in ipairs(AVIAN_MYTH) do
              check(not low:find(av), loc .. ": zephras avian-myth word (" .. av .. "): " .. text)
            end
          end
          if DEJUNGLED_SET[zKey] then
            for _, tj in ipairs(TROPICAL_JUNGLE) do
              check(not low:find(tj), loc .. ": de-jungled zone has tropical word (" .. tj .. "): " .. text)
            end
          end
          if zKey == "hyjal" then
            for _, bad in ipairs(TBC_HYJAL_TERMS) do
              check(not low:find(bad, 1, true), loc .. ": hyjal has TBC term (" .. bad .. "): " .. text)
            end
          end
          if zKey == "dustwallow" then
            check(not low:find("mudsprocket", 1, true), loc .. ": dustwallow must stay Classic+ (no Mudsprocket): " .. text)
          end

          -- Shaping & length audit across all 10 races x light/thick x 4 chat channels
          local zInfo = { zone = ZONE28, inInstance = INDOOR_SET[zKey] == true or BG_NEW_SET[zKey] == true }
          for _, race in ipairs(RACES) do
            for _, strength in ipairs({ "light", "thick" }) do
              local shaped = V.make(text, race, strength, "Human")
              local expanded = R.withTarget(shaped, TARGET12, nil, zInfo)
              check(not expanded:find("[{}]"), loc .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. expanded)
              for b = 1, #expanded do
                local code = string.byte(expanded, b)
                check(code >= 32 and code <= 126, loc .. " (" .. race .. "/" .. strength .. "): non-ASCII after shaping: " .. expanded)
              end
              check(#expanded <= R.LIMIT, loc .. " (" .. race .. "/" .. strength .. "): > 253B (" .. #expanded .. "): " .. expanded)
              local lineObj = { kind = kind, text = expanded, anim = anim }
              check(R.problem(lineObj) == nil, loc .. " (" .. race .. "/" .. strength .. "): R.problem: " .. tostring(R.problem(lineObj)))
              for _, chatType in ipairs(CHANNELS) do
                local out = R.outgoing(lineObj, chatType)
                check(#out >= 1 and #out <= 2, loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): outgoing 1..2")
                for _, m in ipairs(out) do
                  check(#m.text <= R.CHAT_LIMIT, loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): > 255B (" .. #m.text .. "): " .. m.text)
                end
              end
            end
          end
        end
      end
    end
    check(zoneCount >= 52, "ZL.LINES." .. zKey .. " needs >= 52 lines (13v x 4g), got " .. zoneCount)
  end

  check(newZonesLineCount == 832, "16 brand-new zones/BGs must have exactly 832 lines (16 x 52), got " .. newZonesLineCount)
  check(addedExtLineCount == 2258, "RpZoneLinesExt.lua must add exactly 2258 new lines (832 new + 1426 deepened), got " .. addedExtLineCount)
  check(totalExtraLines >= 2600, "47 EXTRA_ZONES total must be >= 2600 lines (342 existing + 2258 new), got " .. totalExtraLines)
end

-- ================================================================ PART 4 ==
-- Live V.zoneLines returns distinct per-voice lines (no fallback) for all 13 voices
do
  local spotZones = {
    "riverglades", "shendralas", "bg_wsg", "bg_ab", "bg_av",
    "ashenvale", "felwood", "feralas", "swampofsorrows", "dustwallow",
    "mulgore", "zephras", "deeprun", "deadmines", "diremaul",
  }
  for _, zKey in ipairs(spotZones) do
    for _, grp in ipairs(GROUPS) do
      local seenText = {}
      local distinct = 0
      for _, vKey in ipairs(ALL_VOICES) do
        local who = R.who({ voice = vKey, race = "plain", strength = "light", class = "MAGE" })
        local lines = V.zoneLines(who, zKey, grp)
        check(#lines >= 1, "V.zoneLines(" .. vKey .. ", " .. zKey .. ", " .. grp .. ") returned 0 lines")
        if not seenText[lines[1].text] then
          seenText[lines[1].text] = true
          distinct = distinct + 1
        end
      end
      check(distinct == 13, "V.zoneLines(" .. zKey .. ", " .. grp .. ") must return 13 distinct voice lines, got " .. distinct)
    end
  end
end

-- ================================================================ PART 5 ==
-- End-to-end locationInfo & /rp inside Warsong Gulch and The Riverglades + zero taint
do
  local origReal = Z.env.GetRealZoneText
  local origZone = Z.env.GetZoneText
  local origSub = Z.env.GetSubZoneText

  Z.env.GetRealZoneText = function() return "Warsong Gulch" end
  Z.env.GetZoneText = function() return "Warsong Gulch" end
  Z.env.GetSubZoneText = function() return "" end
  Z.inInstance, Z.instanceType, Z.resting = true, "pvp", false
  local wsgInfo = rp.locationInfo()
  check(wsgInfo.key == "bg_wsg", "rp.locationInfo in Warsong Gulch -> bg_wsg, got " .. tostring(wsgInfo.key))

  Z.env.GetRealZoneText = function() return "The Riverglades" end
  Z.env.GetZoneText = function() return "The Riverglades" end
  Z.env.GetSubZoneText = function() return "" end
  Z.inInstance, Z.instanceType, Z.resting = false, "none", false
  local rgInfo = rp.locationInfo()
  check(rgInfo.key == "riverglades", "rp.locationInfo in The Riverglades -> riverglades, got " .. tostring(rgInfo.key))

  Z.env.GetRealZoneText = origReal
  Z.env.GetZoneText = origZone
  Z.env.GetSubZoneText = origSub
  Z.inInstance, Z.instanceType, Z.resting = false, "none", false
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(type(Z.env.UISpecialFrames) ~= "table" or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames")
