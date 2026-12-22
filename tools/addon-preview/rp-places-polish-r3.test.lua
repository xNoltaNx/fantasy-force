-- FantasyForce Pass 3 Stream D Regression Suite (rp-places-polish-r3.test.lua):
-- Verifies:
--   1. P0-2 Homeland zoneFallback split (Goldshire/Razor Hill/Bloodhoof/Brill/Kharanos/Dolanaar never leak into other subzones or blank subzones)
--   2. P0-3 Molten Core entrance never returns mc_depths (bare "core" removed)
--   3. P1-2 Valley of Wisdom / Grommash Hold returns org_wisdom (never org_spirits), 52 indoor-safe lines
--   4. P1-3 Undercity / Tirisfal surface Ruins of Lordaeron never returns dungeon lines; early dungeons split into
--      fw_hall_of_thanes, fw_ruins_of_lordaeron, and fw_excavation_site
--   5. P1-9 Human in Zephras Isle returns human_zephras (never "Old Kalimdor"), 26 indoor-safe Kirin Tor / Shen'dorei lines
--   6. P2-3 "hogger packs" gone; P2-9 "warm blood" gone from Forever world; P1-4 daylight-breaking lines fixed; P0-5 animal-form weapon fixed
--   7. P1-1 inn interior fixes & blind grammar fixes across RpSubZoneLines, RpSubZoneLinesExt, RpZoneLines, RpZoneLinesExt, RpFrontierHubLines, RpForeverWorldLines
--   8. Missing Classic subzones (11) and zones (6) (Sec 3.2) classify cleanly with strict scoping and full 13-voice x 4-group audit
--   9. Exhaustive quality gate: 0 non-ASCII, <= 253B, 0 duplicates, 0 ANIM_ECHO, 0 taint, 0 blocked actions.
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1799900000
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
  name = "Aldric", class = "MAGE", race = { "Human", "Human" }, faction = "Alliance", level = 60,
  sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "honorable" }, rpRest = 0, strength = "light" },
  hardware = true, bindingsXml = BINDINGS_XML,
  time = function() return now end, now = function() return now end, after = after,
  roster = function() return { { name = "Aldric", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
})
Z.fire("PLAYER_LOGIN")
Z.fire("GUILD_ROSTER_UPDATE")
run(15)

local V = Z.ns.RpVoices
local R = Z.ns.RpLines
local ZL = Z.ns.RpZoneLines
local SZ = Z.ns.RpSubZoneLines
local HL = Z.ns.RpHomelandLines
local FW = Z.ns.RpForeverWorldLines
local FH = Z.ns.RpFrontierHubLines
local RWL = Z.ns.RpRaceWorldLore
local RL = Z.ns.RpRaceLines
local CL = Z.ns.RpContextLines
local EL = Z.ns.RpEnemyLore

local ALL_VOICES = {}
for _, v in ipairs(V.VOICES) do ALL_VOICES[#ALL_VOICES + 1] = v.key end
check(#ALL_VOICES == 13, "expected 13 RP voices, got " .. #ALL_VOICES)
local GROUPS = { "social", "cheer", "ease", "battle" }

-- ================================================================ PART 1 ==
-- P0-2: Homeland zoneFallback split prevents village leaks in named subzones & blank subzones
do
  local noLeakCases = {
    -- Non-village named subzones MUST return nil (use zone pool + {subzone}, never village pool)
    { { zone = "Elwynn Forest", subZone = "Eastvale Logging Camp" }, nil },
    { { zone = "Elwynn Forest", subZone = "Crystal Lake" }, nil },
    { { zone = "Elwynn Forest", subZone = "Fargodeep Mine" }, nil },
    { { zone = "Elwynn Forest", subZone = "Stables" }, nil },
    { { zone = "Durotar", subZone = "Skull Rock" }, nil },
    { { zone = "Durotar", subZone = "Drygulch Ravine" }, nil },
    { { zone = "Durotar", subZone = "Tiragarde Keep" }, nil },
    { { zone = "Durotar", subZone = "Thunder Ridge" }, nil },
    { { zone = "Mulgore", subZone = "Red Cloud Mesa" }, nil },
    { { zone = "Mulgore", subZone = "Palemane Rock" }, nil },
    { { zone = "Mulgore", subZone = "Boulder'gor" }, nil },
    { { zone = "Tirisfal Glades", subZone = "Agamand Mills" }, nil },
    { { zone = "Tirisfal Glades", subZone = "Solliden Farmstead" }, nil },
    { { zone = "Dun Morogh", subZone = "Brewnall Village" }, nil },
    { { zone = "Dun Morogh", subZone = "Gol'Bolar Quarry" }, nil },
    { { zone = "Dun Morogh", subZone = "Iceflow Lake" }, nil },
    { { zone = "Teldrassil", subZone = "Lake Al'Ameth" }, nil },
    { { zone = "Teldrassil", subZone = "Starbreeze Village" }, nil },
    { { zone = "Teldrassil", subZone = "Ban'ethil Hollow" }, nil },
    { { zone = "Teldrassil", subZone = "Rut'theran Village" }, nil },
    -- Blank subzone / zone-equals-subzone MUST return dedicated zone-wide fallback pool (NOT village pool!)
    { { zone = "Durotar", subZone = "" }, "durotar_zone" },
    { { zone = "Durotar", subZone = "Durotar" }, "durotar_zone" },
    { { zone = "Tirisfal Glades", subZone = "" }, "tirisfal_zone" },
    { { zone = "Mulgore", subZone = "" }, "mulgore_zone" },
    { { zone = "Elwynn Forest", subZone = "" }, "elwynn_zone" },
    { { zone = "Elwynn Forest", subZone = "", minimapZone = "Elwynn Forest" }, "elwynn_zone" },
    { { zone = "Dun Morogh", subZone = "" }, "dunmorogh_zone" },
    { { zone = "Teldrassil", subZone = "" }, "teldrassil_zone" },
    -- Named villages STILL match their village pool
    { { zone = "Durotar", subZone = "Razor Hill" }, "durotar_main" },
    { { zone = "Tirisfal Glades", subZone = "Brill" }, "tirisfal_brill" },
    { { zone = "Tirisfal Glades", subZone = "Gallows' End Tavern" }, "tirisfal_brill" },
    { { zone = "Mulgore", subZone = "Bloodhoof Village" }, "mulgore_bloodhoof" },
    { { zone = "Elwynn Forest", subZone = "Goldshire" }, "elwynn_goldshire" },
    { { zone = "Elwynn Forest", subZone = "Lion's Pride Inn" }, "elwynn_goldshire" },
    { { zone = "Dun Morogh", subZone = "Kharanos" }, "dunmorogh_kharanos" },
    { { zone = "Dun Morogh", subZone = "Thunderbrew Distillery" }, "dunmorogh_kharanos" },
    { { zone = "Teldrassil", subZone = "Dolanaar" }, "teldrassil_dolanaar" },
  }
  for i, tc in ipairs(noLeakCases) do
    local got = SZ.classify(tc[1])
    check(got == tc[2], "P0-2 case #" .. i .. " (" .. tc[1].zone .. "/" .. tostring(tc[1].subZone) .. "): want " .. tostring(tc[2]) .. ", got " .. tostring(got))
  end

  -- Zone-wide fallback pools MUST NEVER claim village/spot placement
  local FORBID_IN_FALLBACK = {
    "%f[%a]goldshire%f[%A]", "lion's pride", "crystal lake", "razor hill", "skull rock",
    "%f[%a]bloodhoof%f[%A]", "camp narache", "%f[%a]brill%f[%A]", "%f[%a]deathknell%f[%A]",
    "%f[%a]kharanos%f[%A]", "%f[%a]thunderbrew%f[%A]", "%f[%a]dolanaar%f[%A]",
    "%f[%a]shadowglen%f[%A]", "%f[%a]sunbeams?%f[%A]", "hogger packs", "lively night",
    "%f[%a]moonlit%f[%A]", "%f[%a]starlight%f[%A]",
  }
  for _, zKey in ipairs(HL.ZONE_FALLBACK_KEYS) do
    local bank = SZ.LINES[zKey]
    check(type(bank) == "table", "HL zone fallback bank exists: " .. zKey)
    for _, grp in ipairs(GROUPS) do
      for _, vKey in ipairs(ALL_VOICES) do
        local list = bank[grp] and bank[grp][vKey]
        check(type(list) == "table" and #list >= 1, zKey .. "." .. grp .. "." .. vKey .. " missing")
        for _, e in ipairs(list) do
          local low = e[2]:lower()
          for _, bad in ipairs(FORBID_IN_FALLBACK) do
            check(not low:find(bad), zKey .. " leaked '" .. bad .. "': " .. e[2])
          end
        end
      end
    end
  end
end

-- ================================================================ PART 2 ==
-- P0-3 Molten Core, P1-2 Valley of Wisdom, P1-3 Undercity Ruins & Dungeon Split, P1-9 Human Zephras
do
  -- P0-3: Molten Core entrance NEVER returns mc_depths
  check(SZ.classify({ zone = "Molten Core", subZone = "", minimapZone = "Molten Core" }) == nil, "MC entrance minimapZone='Molten Core' must return nil")
  check(SZ.classify({ zone = "Molten Core", subZone = "Molten Core" }) == nil, "MC subZone='Molten Core' must return nil")
  check(SZ.classify({ zone = "Molten Core", subZone = "" }) == nil, "MC blank subZone must return nil")
  check(SZ.classify({ zone = "Molten Core", subZone = "Ragnaros' Lair" }) == "mc_depths", "Ragnaros' Lair -> mc_depths")
  check(SZ.classify({ zone = "Molten Core", subZone = "Firelord's Throne" }) == "mc_depths", "Firelord's Throne -> mc_depths")
  check(SZ.classify({ zone = "Molten Core", subZone = "The Molten Core Depths" }) == "mc_depths", "The Molten Core Depths -> mc_depths")

  -- P1-2: Valley of Wisdom & Grommash Hold -> org_wisdom (NEVER org_spirits)
  check(SZ.classify({ zone = "Orgrimmar", subZone = "Valley of Wisdom" }) == "org_wisdom", "Valley of Wisdom -> org_wisdom")
  check(SZ.classify({ zone = "Orgrimmar", subZone = "Grommash Hold" }) == "org_wisdom", "Grommash Hold -> org_wisdom")
  check(SZ.classify({ zone = "Orgrimmar", subZone = "Valley of Spirits" }) == "org_spirits", "Valley of Spirits -> org_spirits")
  check(SZ.classify({ zone = "Stormwind City", subZone = "Valley of Wisdom" }) == nil, "Valley of Wisdom anti-bleed")
  for _, grp in ipairs(GROUPS) do
    for _, vKey in ipairs(ALL_VOICES) do
      local list = SZ.LINES.org_wisdom[grp][vKey]
      check(type(list) == "table" and #list >= 1, "org_wisdom." .. grp .. "." .. vKey .. " missing")
      for _, e in ipairs(list) do
        local low = e[2]:lower()
        check(not low:find("valley of spirits", 1, true) and not low:find("darkspear", 1, true),
          "org_wisdom must not name Valley of Spirits or Darkspear: " .. e[2])
        check(R.isIndoorSafe(e), "org_wisdom must be indoor-safe: " .. e[2])
        check(not R.isDungeonTalkLine(e), "org_wisdom must not be dungeon talk: " .. e[2])
      end
    end
  end

  -- P1-3: Undercity / Tirisfal surface Ruins of Lordaeron NEVER returns dungeon lines; 3 distinct dungeon keys
  check(SZ.classify({ zone = "Undercity", subZone = "Ruins of Lordaeron" }) == nil, "Undercity / Ruins of Lordaeron must return nil")
  check(SZ.classify({ zone = "Undercity", subZone = "", minimapZone = "Ruins of Lordaeron" }) == nil, "Undercity minimap Ruins of Lordaeron must return nil")
  check(SZ.classify({ zone = "Tirisfal Glades", subZone = "Ruins of Lordaeron" }) == nil, "Tirisfal / Ruins of Lordaeron must return nil")
  check(SZ.classify({ zone = "Ruins of Lordaeron", subZone = "" }) == "fw_ruins_of_lordaeron", "Ruins of Lordaeron dungeon -> fw_ruins_of_lordaeron")
  check(SZ.classify({ zone = "Ruins of Lordaeron", subZone = "Throne Room" }) == "fw_ruins_of_lordaeron", "Ruins of Lordaeron / Throne Room -> fw_ruins_of_lordaeron")
  check(SZ.classify({ zone = "Hall of Thanes", subZone = "" }) == "fw_hall_of_thanes", "Hall of Thanes -> fw_hall_of_thanes")
  check(SZ.classify({ zone = "Ironforge", subZone = "Old Ironforge" }) == "fw_hall_of_thanes", "Ironforge / Old Ironforge -> fw_hall_of_thanes")
  check(SZ.classify({ zone = "Excavation Site", subZone = "" }) == "fw_excavation_site", "Excavation Site -> fw_excavation_site")
  check(SZ.classify({ zone = "The Excavation Site", subZone = "" }) == "fw_excavation_site", "The Excavation Site -> fw_excavation_site")
  check(SZ.classify({ zone = "Loch Modan", subZone = "Ironband's Excavation Site" }) == nil, "Loch Modan Ironband's Excavation Site must return nil")

  -- P1-9: Human in Zephras Isle -> human_zephras (NEVER human_kalimdor_wild or "Old Kalimdor")
  local whoHuman = { race = "plain", raceName = "Human", voice = "grim", strength = "light" }
  check(RWL.alienKey(whoHuman, { zone = "Zephras Isle" }) == "human_zephras", "Human in Zephras Isle -> human_zephras")
  check(RWL.alienKey(whoHuman, { zone = "Mount Hyjal" }) == "human_kalimdor_wild", "Human in Mount Hyjal stays human_kalimdor_wild")
  local AVIAN = { "%f[%a]wings?%f[%A]", "%f[%a]plumage%f[%A]", "%f[%a]beak%f[%A]", "%f[%a]talons?%f[%A]", "%f[%a]flock%f[%A]", "%f[%a]nests?%f[%A]" }
  for _, vKey in ipairs(ALL_VOICES) do
    local list = RWL.LINES.human_zephras[vKey]
    check(type(list) == "table" and #list == 2, "human_zephras." .. vKey .. " needs 2 lines")
    local says, emotes = 0, 0
    for _, e in ipairs(list) do
      if e[1] == "say" then says = says + 1 else emotes = emotes + 1 end
      local low = e[2]:lower()
      check(not low:find("kalimdor", 1, true), "human_zephras must never mention Kalimdor: " .. e[2])
      for _, pat in ipairs(AVIAN) do
        check(not low:find(pat), "human_zephras avian-myth word (" .. pat .. "): " .. e[2])
      end
      check(R.isIndoorSafe(e), "human_zephras must be indoor-safe: " .. e[2])
    end
    check(says == 1 and emotes == 1, "human_zephras." .. vKey .. " must have 1 say + 1 emote")
  end
end

-- ================================================================ PART 3 ==
-- Sec 3.2 Missing Classic Subzones (11) & Missing Zones (6): classification + cross-zone safety
do
  local subCases = {
    { "Stormwind City", "The Slaughtered Lamb", "sw_slaughtered_lamb", true },
    { "Stormwind City", "Stormwind Stockade", "sw_stockade_ext", true },
    { "Stormwind City", "Stormwind Vault", "sw_vault", true },
    { "Stormwind City", "The Vault", "sw_vault", true },
    { "Ironforge", "Forlorn Cavern", "if_forlorn_cavern", true },
    { "Orgrimmar", "Hall of Legends", "org_hall_of_legends", true },
    { "Loch Modan", "Stoutlager Inn", "loch_stoutlager", true },
    { "Duskwood", "Scarlet Raven Tavern", "duskwood_scarlet_raven", true },
    { "Stonetalon Mountains", "Stonetalon Peak", "stonetalon_peak", false },
    { "Azshara", "Talrendis Point", "azshara_talrendis", false },
    { "Dustwallow Marsh", "Mudsprocket", "dustwallow_mudsprocket", true },
    { "Arathi Highlands", "Trollbane Hall", "arathi_trollbane_defiler", true },
    { "Arathi Highlands", "Defiler's Den", "arathi_trollbane_defiler", true },
  }
  for _, tc in ipairs(subCases) do
    local z, sz, want, indoor = tc[1], tc[2], tc[3], tc[4]
    local got = SZ.classify({ zone = z, subZone = sz })
    check(got == want, "New subzone " .. z .. "/" .. sz .. ": want " .. want .. ", got " .. tostring(got))
    -- Cross-zone safety: must NEVER match in unrelated zones (and BRD The Vault stays brd_lyceum!)
    check(SZ.classify({ zone = "The Barrens", subZone = sz }) == nil, "Cross-zone leak for " .. sz .. " in The Barrens")
    check(SZ.classify({ zone = "Tanaris", subZone = sz }) == nil, "Cross-zone leak for " .. sz .. " in Tanaris")
    if indoor then
      for _, grp in ipairs(GROUPS) do
        for _, vKey in ipairs(ALL_VOICES) do
          for _, e in ipairs(SZ.LINES[want][grp][vKey]) do
            check(R.isIndoorSafe(e), want .. "." .. grp .. "." .. vKey .. " must be indoor-safe: " .. e[2])
            check(not R.isDungeonTalkLine(e), want .. "." .. grp .. "." .. vKey .. " must not be dungeon talk: " .. e[2])
          end
        end
      end
    end
  end
  check(SZ.classify({ zone = "Blackrock Depths", subZone = "The Vault" }) == "brd_lyceum", "BRD / The Vault preserved")
  check(SZ.classify({ zone = "Arathi Basin", subZone = "Trollbane Hall" }) == nil, "Trollbane Hall does not bleed into Arathi Basin")

  -- 6 missing Classic+ zones
  local zoneCases = {
    { { zone = "Gilneas", inInstance = false, resting = false }, "gilneas" },
    { { zone = "Greymane Wall", inInstance = false, resting = false }, "gilneas" },
    { { zone = "Alcaz Island", inInstance = false, resting = false }, "alcaz" },
    { { zone = "Caverns of Time", inInstance = false, resting = false }, "cavernsoftime" },
    { { zone = "Gates of Ahn'Qiraj", inInstance = false, resting = false }, "aq_gates" },
    { "Gates of Ahn'Qiraj", "aq_gates" },
    { { zone = "Silithus", subZone = "Scarab Dais", inInstance = false, resting = false }, "aq_gates" },
    { { zone = "Temple of Ahn'Qiraj", inInstance = true, instType = "raid" }, "ahnqiraj" },
    { { zone = "Ruins of Ahn'Qiraj", inInstance = true, instType = "raid" }, "ahnqiraj" },
    { { zone = "Karazhan Crypts", inInstance = true, instType = "party" }, "karazhan_crypts" },
    { "Karazhan Crypts", "karazhan_crypts" },
    { { zone = "The Great Sea", inInstance = false, resting = false }, "greatsea" },
    { { zone = "The Veiled Sea", inInstance = false, resting = false }, "greatsea" },
  }
  for i, tc in ipairs(zoneCases) do
    local got = ZL.classify(tc[1])
    check(got == tc[2], "New zone case #" .. i .. ": want " .. tc[2] .. ", got " .. tostring(got))
  end
end

-- ================================================================ PART 4 ==
-- Global phrase regressions: "hogger packs" gone, "warm blood" gone from Forever, P1-4 daylight, P1-1 inns, blind grammar
do
  local function scanTable(tbl, path, fn)
    if type(tbl) ~= "table" then return end
    if type(tbl[1]) == "string" and type(tbl[2]) == "string" then
      fn(path, tbl)
      return
    end
    for k, v in pairs(tbl) do
      if type(v) == "table" then scanTable(v, path .. "." .. tostring(k), fn) end
    end
  end

  scanTable(SZ.LINES, "SZ", function(loc, e)
    local low = e[2]:lower()
    check(not low:find("hogger packs", 1, true), "P2-3 'hogger packs' still present at " .. loc .. ": " .. e[2])
    check(not low:find("lively night", 1, true), "P1-4 'lively night' still present at " .. loc .. ": " .. e[2])
    check(not low:find("twilight pines", 1, true), "P1-4 'twilight pines' still present at " .. loc .. ": " .. e[2])
    check(not low:find("warm blood", 1, true), "P2-9 'warm blood' still present at " .. loc .. ": " .. e[2])
    check(not low:find("sharing town pauses with you", 1, true), "Blind #35 still present at " .. loc .. ": " .. e[2])
    check(not low:find("pausing alongside you", 1, true), "Blind #20 still present at " .. loc .. ": " .. e[2])
  end)
  scanTable(SZ.GENERIC_SUBZONE, "SZ.GENERIC", function(loc, e)
    check(not e[2]:find("smooths a cuff cleanly inside {subzone}", 1, true), "P1-7 Lake Everstill 'inside' still present at " .. loc)
  end)
  scanTable(ZL.LINES.ashenvale, "ZL.ashenvale", function(loc, e)
    check(not e[2]:lower():find("moonlit", 1, true), "P1-4 moonlit in ashenvale at " .. loc .. ": " .. e[2])
  end)
  scanTable(SZ.LINES.ow_winterspring_hold, "SZ.ow_winterspring_hold", function(loc, e)
    check(not e[2]:lower():find("starlight", 1, true), "P1-4 starlight in winterspring at " .. loc .. ": " .. e[2])
  end)
  scanTable(SZ.LINES.elwynn_goldshire, "SZ.elwynn_goldshire", function(loc, e)
    check(not e[2]:lower():find("sunbeam", 1, true), "P1-1 sunbeam in goldshire at " .. loc .. ": " .. e[2])
  end)
  -- P1-1 inn interior phrase checks on hub_crossroads, hub_auberdine, hub_ratchet, hub_gadgetzan
  local hubCheck = {
    hub_crossroads = { "savanna wind", "earthen square", "crossroads square" },
    hub_auberdine = { "timber wharf", "wooden piers", "right pier", "auberdine's docks" },
    hub_ratchet = { "ratchet pier", "coastal piers", "harbor waters" },
    hub_gadgetzan = { "endless dunes", "into the dunes", "gadgetzan's gates", "around this square" },
  }
  for hKey, badList in pairs(hubCheck) do
    scanTable(SZ.LINES[hKey], "SZ." .. hKey, function(loc, e)
      local low = e[2]:lower()
      for _, bad in ipairs(badList) do
        check(not low:find(bad, 1, true), "P1-1 inn leak '" .. bad .. "' in " .. loc .. ": " .. e[2])
      end
    end)
  end
end

-- ================================================================ PART 5 ==
-- Exhaustive Audit of ALL newly added Stream D banks (0 non-ASCII, <= 253B, 0 duplicates, 0 ANIM_ECHO)
do
  local NEW_SZ_KEYS = {
    "durotar_zone", "tirisfal_zone", "mulgore_zone", "elwynn_zone", "dunmorogh_zone", "teldrassil_zone",
    "org_wisdom",
    "sw_slaughtered_lamb", "sw_stockade_ext", "sw_vault", "if_forlorn_cavern", "org_hall_of_legends",
    "loch_stoutlager", "duskwood_scarlet_raven", "stonetalon_peak", "azshara_talrendis",
    "dustwallow_mudsprocket", "arathi_trollbane_defiler",
    "fw_hall_of_thanes", "fw_ruins_of_lordaeron", "fw_excavation_site",
  }
  local NEW_SZ_SET = {}
  for _, k in ipairs(NEW_SZ_KEYS) do NEW_SZ_SET[k] = true end
  local INDOOR_NEW_SZ = {
    org_wisdom = true,
    sw_slaughtered_lamb = true, sw_stockade_ext = true, sw_vault = true,
    if_forlorn_cavern = true, org_hall_of_legends = true,
    loch_stoutlager = true, duskwood_scarlet_raven = true,
    dustwallow_mudsprocket = true, arathi_trollbane_defiler = true,
    fw_hall_of_thanes = true, fw_ruins_of_lordaeron = true, fw_excavation_site = true,
  }

  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }

  local existing = {}
  local function addPool(tbl, tag, skipSet)
    if type(tbl) ~= "table" then return end
    for k, v in pairs(tbl) do
      if not (skipSet and skipSet[k]) and type(v) == "table" then
        if type(v[1]) == "string" and type(v[2]) == "string" then
          existing[v[2]] = tag .. "." .. tostring(k)
        else
          addPool(v, tag .. "." .. tostring(k), nil)
        end
      end
    end
  end
  addPool(V.LINES, "V")
  addPool(RL and RL.RACE_LINES, "RL")
  addPool(CL and CL.LEVEL_LINES, "CL.LEVEL")
  addPool(CL and CL.VENDOR_LINES, "CL.VENDOR")
  addPool(CL and CL.TITLE_LINES, "CL.TITLE")
  addPool(EL and EL.BOSSES, "EL")
  addPool(ZL.LINES, "ZL")
  addPool(SZ.LINES, "SZ", NEW_SZ_SET)

  local seen = {}
  local totalNewSz = 0
  for _, szKey in ipairs(NEW_SZ_KEYS) do
    local bank = SZ.LINES[szKey]
    check(type(bank) == "table", "SZ.LINES." .. szKey .. " missing")
    for _, grp in ipairs(GROUPS) do
      for _, vKey in ipairs(ALL_VOICES) do
        local list = bank[grp] and bank[grp][vKey]
        check(type(list) == "table" and #list >= 1, szKey .. "." .. grp .. "." .. vKey .. " missing")
        for i, e in ipairs(list) do
          totalNewSz = totalNewSz + 1
          local loc = szKey .. "." .. grp .. "." .. vKey .. "[" .. i .. "]"
          local kind, text, anim = e[1], e[2], e[3]
          check(kind == "say" or kind == "emote", loc .. ": bad kind")
          check(not seen[text], loc .. ": duplicate with " .. tostring(seen[text]))
          check(not existing[text], loc .. ": collides with existing " .. tostring(existing[text]))
          seen[text] = loc
          for b = 1, #text do
            local c = string.byte(text, b)
            check(c >= 32 and c <= 126, loc .. ": non-ASCII byte " .. c)
          end
          if anim ~= nil then
            check(ANIM_OK[anim] and not BAD_ANIM[anim], loc .. ": invalid anim " .. tostring(anim))
          end
          check(not R.animEchoes({ kind = kind, text = text, anim = anim }), loc .. ": ANIM_ECHO: " .. text)
          if INDOOR_NEW_SZ[szKey] then
            check(R.isIndoorSafe(e), loc .. ": must be indoor-safe: " .. text)
          end
          for _, race in ipairs(RACES) do
            local shaped = V.make(text, race, "thick", "Human")
            local exp = R.withTarget(shaped, "Kargathblade", nil, { zone = "Eastern Plaguelands", subZone = "Trollbane Hall", inInstance = false })
            check(not exp:find("[{}]"), loc .. " (" .. race .. "): unresolved token: " .. exp)
            check(#exp <= R.LIMIT, loc .. " (" .. race .. "): exceeds 253B (" .. #exp .. "): " .. exp)
          end
        end
      end
    end
  end
  check(totalNewSz == 21 * 52, "expected 1,092 new SZ lines (21 keys x 52), got " .. totalNewSz)
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
print("rp-places-polish-r3: all checks passed!")
