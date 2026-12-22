-- FantasyForce WoW Forever (Patch 1.60.1, Dec 2026) Live Content & Deep Open-World Sub-Regions (Build 45 Workstream E2).
-- Covers RpForeverWorldLines.lua registering directly into ns.RpSubZoneLines (SZ.registerSubZone):
--   Part A: 13 live WoW Forever raids, dungeons, and open-world zones (Barrow Deeps 10m, Hyjal Summit 20m,
--           Blackmaw Hold, Shaper's Terrace, City of Dalaran, The Drowned City, Krol'dok Stronghold,
--           Alcaz Prison, Early Forever Dungeons, Mount Hyjal, The Riverglades, Shen'Dralas, Zephras Isle).
--   Part B: 13 deep Classic open-world sub-regions, contested PvP hubs, and frontier towns
--           (Blackrock Mountain, Tarren Mill / Southshore, STV wilds & hubs, Plaguelands hubs, Barrens hubs,
--           Goblin hubs, Duskwood & Deadwind Pass, Un'Goro wilds, Winterspring hold, Silithus hold,
--           Blasted Lands & Dark Portal, Horde frontier towns, Alliance frontier towns).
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
  local opts = { name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    level = 60, sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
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
-- whole pools are counted here: with the weapon not known, no line is left out for it (rp-context-smart.test.lua tests that)
Z.ns.rpContextSmart.equipment = function() return { kind = "unknown" } end
local V, R, RL, CL, EL, ZL, SZ, FW, rp =
  Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines, Z.ns.RpContextLines,
  Z.ns.RpEnemyLore, Z.ns.RpZoneLines, Z.ns.RpSubZoneLines, Z.ns.RpForeverWorldLines, Z.ns.rp

local NEW_KEYS = {
  -- Part A: Live WoW Forever (Patch 1.60.1) Raids, Dungeons & Open-World Zones
  "fw_barrow_deeps", "fw_hyjal_summit",
  "fw_blackmaw_hold", "fw_shapers_terrace",
  "fw_dalaran_dungeon", "fw_drowned_city", "fw_kroldok", "fw_alcaz_prison", "fw_early_dungeons",
  "ow_mount_hyjal", "ow_riverglades", "ow_shendralas", "ow_zephras_isle",
  -- Part B: Deep Classic Open-World Sub-Regions, PvP Hubs & Frontier Towns
  "ow_blackrock_mtn", "ow_tarren_southshore", "ow_stv_wilds", "ow_plaguelands_hubs",
  "ow_barrens_hubs", "ow_goblin_hubs", "ow_duskwood_dark", "ow_ungoro_wilds",
  "ow_winterspring_hold", "ow_silithus_hold", "ow_blasted_portal",
  "ow_horde_frontier", "ow_alliance_frontier",
}

local INSTANCE_KEYS = {
  fw_barrow_deeps = true,
  fw_hyjal_summit = true,
  fw_blackmaw_hold = true,
  fw_shapers_terrace = true,
  fw_dalaran_dungeon = true,
  fw_drowned_city = true,
  fw_kroldok = true,
  fw_alcaz_prison = true,
  fw_early_dungeons = true,
}

local TWO_PER_VOICE = {
  fw_barrow_deeps = true,
  fw_hyjal_summit = true,
  ow_blackrock_mtn = true,
  ow_tarren_southshore = true,
}

-- ================================================================ PART 1 ==
-- TOC relative load order, exports, and SZ registration
do
  check(type(SZ) == "table", "ns.RpSubZoneLines loaded")
  check(type(SZ.registerSubZone) == "function", "SZ.registerSubZone helper exported")
  check(type(FW) == "table", "ns.RpForeverWorldLines loaded")
  check(type(FW.KEYS) == "table" and #FW.KEYS == 26, "FW.KEYS lists all 26 new keys, got " .. tostring(type(FW.KEYS) == "table" and #FW.KEYS or nil))

  -- Relative TOC order: RpForeverWorldLines.lua after RpSubZoneLines.lua and before RpLines.lua
  local szIdx, fwIdx, rlIdx
  for i, name in ipairs(ADDON_FILES) do
    if name == "RpSubZoneLines.lua" then szIdx = i
    elseif name == "RpForeverWorldLines.lua" then fwIdx = i
    elseif name == "RpLines.lua" then rlIdx = i end
  end
  check(szIdx and fwIdx and rlIdx and fwIdx > szIdx and fwIdx < rlIdx,
    "TOC relative order: fwIdx > szIdx and fwIdx < rlIdx (SZ=" .. tostring(szIdx) .. ", FW=" .. tostring(fwIdx) .. ", RL=" .. tostring(rlIdx) .. ")")

  -- All 26 new keys are registered in SZ.SUBZONES alongside the 35 Classic sub-zones
  local inSub = {}
  for _, k in ipairs(SZ.SUBZONES) do inSub[k] = true end
  check(#SZ.SUBZONES >= 61, "SZ.SUBZONES has >= 61 total sub-zones (35 Classic + 26 Forever/OpenWorld), got " .. #SZ.SUBZONES)
  for _, k in ipairs(NEW_KEYS) do
    check(inSub[k], "SZ.SUBZONES includes " .. k)
  end
end

-- ================================================================ PART 2 ==
-- SZ.classify across all 26 WoW Forever & Open-World keys + disambiguation
do
  local cases = {
    -- Part A: Live WoW Forever Raids
    { { zone = "Barrow Deeps", subZone = "" }, "fw_barrow_deeps" },
    { { zone = "Barrow Deeps", subZone = "Vord'anaar Prison" }, "fw_barrow_deeps" },
    { { zone = "Barrow Deeps", subZone = "", minimapZone = "Hall of the Watchers" }, "fw_barrow_deeps" },
    { { zone = "Mount Hyjal", subZone = "Barrow Deeps" }, "fw_barrow_deeps" },
    { "Vord'anaar Prison", "fw_barrow_deeps" },
    { { zone = "Hyjal Summit", subZone = "" }, "fw_hyjal_summit" },
    { { zone = "Hyjal Summit", subZone = "Nordrassil" }, "fw_hyjal_summit" },
    { { zone = "Hyjal Summit", subZone = "Council of Thorns" }, "fw_hyjal_summit" },
    { { zone = "Hyjal Summit", subZone = "Grove of the Wild King" }, "fw_hyjal_summit" },
    { { zone = "Hyjal Summit", subZone = "Bandalar's Overlook" }, "fw_hyjal_summit" },
    -- Part A: Live WoW Forever Endgame Dungeons
    { { zone = "Blackmaw Hold", subZone = "" }, "fw_blackmaw_hold" },
    { { zone = "Blackmaw Hold", subZone = "Blackmaw Sanctum" }, "fw_blackmaw_hold" },
    { { zone = "Azshara", subZone = "Blackmaw Hold" }, "fw_blackmaw_hold" },
    { { zone = "Shaper's Terrace", subZone = "" }, "fw_shapers_terrace" },
    { { zone = "Shaper's Terrace", subZone = "Regrowth Vestibule" }, "fw_shapers_terrace" },
    { { zone = "Shaper's Terrace", subZone = "Pillar of Assimilation" }, "fw_shapers_terrace" },
    { { zone = "Un'Goro Crater", subZone = "Shaper's Terrace" }, "fw_shapers_terrace" },
    -- Part A: Live WoW Forever Leveling Dungeons
    { { zone = "City of Dalaran", subZone = "" }, "fw_dalaran_dungeon" },
    { { zone = "City of Dalaran", subZone = "Violet Citadel" }, "fw_dalaran_dungeon" },
    { { zone = "The Drowned City", subZone = "" }, "fw_drowned_city" },
    { { zone = "The Drowned City", subZone = "Sunken Vaults" }, "fw_drowned_city" },
    { { zone = "Krol'dok", subZone = "" }, "fw_kroldok" },
    { { zone = "Krol'dok Stronghold", subZone = "" }, "fw_kroldok" },
    { { zone = "The Riverglades", subZone = "Krol'dok Stronghold" }, "fw_kroldok" },
    { { zone = "Alcaz Prison", subZone = "" }, "fw_alcaz_prison" },
    { { zone = "Alcaz Island Prison", subZone = "" }, "fw_alcaz_prison" },
    { { zone = "Dustwallow Marsh", subZone = "Alcaz Island" }, nil }, -- the open island isn't the prison (audit R4, P0-2)
    { { zone = "Hall of Thanes", subZone = "" }, "fw_hall_of_thanes" },
    { { zone = "Ironforge", subZone = "Old Ironforge" }, "fw_hall_of_thanes" },
    { { zone = "Ruins of Lordaeron", subZone = "" }, "fw_ruins_of_lordaeron" },
    { { zone = "Excavation Site", subZone = "" }, "fw_excavation_site" },
    { { zone = "The Excavation Site", subZone = "" }, "fw_excavation_site" },
    -- Part A: Live WoW Forever Open-World Zones & Sub-Regions
    { { zone = "Mount Hyjal", subZone = "" }, "ow_mount_hyjal" },
    { { zone = "Mount Hyjal", subZone = "Summit of Eternity" }, "ow_mount_hyjal" },
    { { zone = "Mount Hyjal", subZone = "Tainted Foothills" }, "ow_mount_hyjal" },
    { { zone = "Mount Hyjal", subZone = "Darkwhisper Gorge" }, "ow_mount_hyjal" },
    { { zone = "Mount Hyjal", subZone = "Nordrassil" }, "ow_mount_hyjal" },
    { { zone = "Winterspring", subZone = "Darkwhisper Gorge" }, "ow_mount_hyjal" },
    { { zone = "The Riverglades", subZone = "" }, "ow_riverglades" },
    { { zone = "Riverglades", subZone = "" }, "ow_riverglades" },
    { { zone = "The Riverglades", subZone = "Farholde Keep" }, "hub_farholde" },
    { { zone = "The Riverglades", subZone = "Rog'mar" }, "hub_rogmar" },
    { { zone = "The Riverglades", subZone = "Powderfuse Port" }, "hub_powderfuse" },
    { { zone = "Shen'Dralas", subZone = "" }, "ow_shendralas" },
    { { zone = "Shen'Dralas", subZone = "Evenshade's Overlook" }, "ow_shendralas" },
    { { zone = "Desolace", subZone = "Valley of Bones" }, "ow_shendralas" },
    { { zone = "Zephras Isle", subZone = "" }, "ow_zephras_isle" },
    { { zone = "Skywall", subZone = "Zephras Isle" }, "ow_zephras_isle" },
    { { zone = "Zephras Isle", subZone = "Windshaper's Terrace" }, "ow_zephras_isle" },
    { { zone = "Zephras Isle", subZone = "High Order Spire" }, "ow_zephras_isle" },
    -- Part B: Deep Classic Open-World Sub-Regions, PvP Hubs & Frontier Towns
    { { zone = "Blackrock Mountain", subZone = "" }, "ow_blackrock_mtn" },
    { { zone = "Blackrock Mountain", subZone = "The Chain" }, "ow_blackrock_mtn" },
    { { zone = "Burning Steppes", subZone = "Blackrock Pass" }, nil }, -- outdoors, on the steppes
    { { zone = "Blackrock Mountain", subZone = "Molten Span" }, "ow_blackrock_mtn" },
    { { zone = "Hillsbrad Foothills", subZone = "Tarren Mill" }, "ow_tarren_southshore" },
    { { zone = "Hillsbrad Foothills", subZone = "Southshore" }, "ow_tarren_southshore" },
    { { zone = "Hillsbrad Foothills", subZone = "Hillsbrad Fields" }, "ow_tarren_southshore" },
    { { zone = "Stranglethorn Vale", subZone = "Gurubashi Arena" }, "ow_stv_wilds" },
    { { zone = "Stranglethorn Vale", subZone = "Booty Bay" }, "hub_bootybay" },
    { { zone = "Stranglethorn Vale", subZone = "Grom'gol Base Camp" }, "hub_gromgol" },
    { { zone = "Stranglethorn Vale", subZone = "Nesingwary's Expedition" }, "ow_stv_wilds" },
    { { zone = "Eastern Plaguelands", subZone = "Light's Hope Chapel" }, "hub_lightshope" },
    { { zone = "Eastern Plaguelands", subZone = "Tyr's Hand" }, "ow_plaguelands_hubs" },
    { { zone = "Western Plaguelands", subZone = "Hearthglen" }, "ow_plaguelands_hubs" },
    { { zone = "Eastern Plaguelands", subZone = "Darrowshire" }, "ow_plaguelands_hubs" },
    { { zone = "Western Plaguelands", subZone = "Andorhal" }, "ow_plaguelands_hubs" },
    { { zone = "Western Plaguelands", subZone = "Caer Darrow" }, "ow_plaguelands_hubs" },
    { { zone = "Eastern Plaguelands", subZone = "Corin's Crossing" }, "ow_plaguelands_hubs" },
    { { zone = "The Barrens", subZone = "The Crossroads" }, "hub_crossroads" },
    { { zone = "The Barrens", subZone = "Camp Taurajo" }, "hub_taurajo" },
    { { zone = "The Barrens", subZone = "Ratchet" }, "hub_ratchet" },
    { { zone = "The Barrens", subZone = "The Merchant Coast" }, "ow_barrens_hubs" },
    { { zone = "Tanaris", subZone = "Gadgetzan" }, "hub_gadgetzan" },
    { { zone = "Winterspring", subZone = "Everlook" }, "hub_everlook" },
    { { zone = "Tanaris", subZone = "Steamwheedle Port" }, "ow_goblin_hubs" },
    { { zone = "Thousand Needles", subZone = "Mirage Raceway" }, "ow_goblin_hubs" },
    { { zone = "Thousand Needles", subZone = "The Shimmering Flats" }, "ow_goblin_hubs" },
    { { zone = "Duskwood", subZone = "Darkshire" }, "hub_darkshire" },
    { { zone = "Duskwood", subZone = "Raven Hill" }, "ow_duskwood_dark" },
    { { zone = "Duskwood", subZone = "Twilight Grove" }, "ow_duskwood_dark" },
    { { zone = "Deadwind Pass", subZone = "Karazhan" }, nil }, -- Stitches and the worgen are Duskwood's
    { { zone = "Deadwind Pass", subZone = "" }, nil },
    { { zone = "Un'Goro Crater", subZone = "Marshal's Refuge" }, "ow_ungoro_wilds" },
    { { zone = "Un'Goro Crater", subZone = "Fire Plume Ridge" }, "ow_ungoro_wilds" },
    { { zone = "Un'Goro Crater", subZone = "Lakkari Tar Pits" }, "ow_ungoro_wilds" },
    { { zone = "Winterspring", subZone = "Timbermaw Hold" }, nil },
    { { zone = "Felwood", subZone = "Timbermaw Hold" }, nil },
    { { zone = "Winterspring", subZone = "Frostwhisper Gorge" }, "ow_winterspring_hold" },
    { { zone = "Winterspring", subZone = "Mazthoril" }, "ow_winterspring_hold" },
    { { zone = "Silithus", subZone = "Cenarion Hold" }, "hub_cenarionhold" },
    { { zone = "Silithus", subZone = "Hive'Ashi" }, "ow_silithus_hold" },
    { { zone = "Silithus", subZone = "Hive'Regal" }, "ow_silithus_hold" },
    { { zone = "Silithus", subZone = "Hive'Zora" }, "ow_silithus_hold" },
    { { zone = "Blasted Lands", subZone = "The Dark Portal" }, "ow_blasted_portal" },
    { { zone = "Blasted Lands", subZone = "Nethergarde Keep" }, "hub_nethergarde" },
    { { zone = "Blasted Lands", subZone = "Tainted Scar" }, "ow_blasted_portal" },
    -- Horde Frontier Towns
    { { zone = "Swamp of Sorrows", subZone = "Stonard" }, "hub_stonard" },
    { { zone = "Silverpine Forest", subZone = "The Sepulcher" }, "hub_sepulcher" },
    { { zone = "Arathi Highlands", subZone = "Hammerfall" }, "hub_hammerfall" },
    { { zone = "Badlands", subZone = "Kargath" }, "hub_kargath" },
    { { zone = "Ashenvale", subZone = "Splintertree Post" }, "hub_splintertree" },
    { { zone = "Stonetalon Mountains", subZone = "Sun Rock Retreat" }, "hub_sunrock" },
    { { zone = "Thousand Needles", subZone = "Freewind Post" }, "hub_freewind" },
    { { zone = "Feralas", subZone = "Camp Mojache" }, "hub_mojache" },
    { { zone = "Felwood", subZone = "Bloodvenom Post" }, "hub_bloodvenom" },
    { { zone = "The Hinterlands", subZone = "Revantusk Village" }, "hub_revantusk" },
    { { zone = "Ashenvale", subZone = "Zoram'gar Outpost" }, "ow_horde_frontier" },
    -- Alliance Frontier Towns
    { { zone = "Loch Modan", subZone = "Thelsamar" }, "hub_thelsamar" },
    { { zone = "Westfall", subZone = "Sentinel Hill" }, "hub_sentinelhill" },
    { { zone = "Redridge Mountains", subZone = "Lakeshire" }, "hub_lakeshire" },
    { { zone = "Wetlands", subZone = "Menethil Harbor" }, "hub_menethil" },
    { { zone = "Arathi Highlands", subZone = "Refuge Pointe" }, "hub_refugepointe" },
    { { zone = "The Hinterlands", subZone = "Aerie Peak" }, "hub_aeriepeak" },
    { { zone = "Darkshore", subZone = "Auberdine" }, "hub_auberdine" },
    { { zone = "Ashenvale", subZone = "Astranaar" }, "hub_astranaar" },
    { { zone = "Dustwallow Marsh", subZone = "Theramore Isle" }, "hub_theramore" },
    { { zone = "Feralas", subZone = "Feathermoon Stronghold" }, "hub_feathermoon" },
    { { zone = "Burning Steppes", subZone = "Morgan's Vigil" }, "hub_morgansvigil" },
    { { zone = "Searing Gorge", subZone = "Thorium Point" }, "ow_alliance_frontier" },
    -- Disambiguation & preservation of existing Classic rules
    { { zone = "Blackrock Depths", subZone = "The Grim Guzzler" }, "brd_guzzler" },
    { { zone = "Blackrock Spire", subZone = "The Rookery" }, "ubrs_rookery" },
    { { zone = "Stratholme", subZone = "Plaguewood" }, "strat_ud" },
    { { zone = "Eastern Plaguelands", subZone = "Plaguewood" }, nil },
    { { zone = "Eastern Plaguelands", subZone = "Crown Guard Tower" }, nil },
    { { zone = "The Barrens", subZone = "Bael Modan" }, nil },
    { { zone = "Stratholme", subZone = "" }, nil },
    { { zone = "Molten Core", subZone = "" }, nil },
  }
  for i, tc in ipairs(cases) do
    local got = SZ.classify(tc[1])
    local desc = type(tc[1]) == "table" and (tostring(tc[1].zone) .. " / " .. tostring(tc[1].subZone or tc[1].minimapZone)) or tostring(tc[1])
    check(got == tc[2], "SZ.classify #" .. i .. " (" .. desc .. "): expected " .. tostring(tc[2]) .. ", got " .. tostring(got))
  end
end

-- ================================================================ PART 3 ==
-- Exhaustive audit of EVERY line in all 26 new keys (7 voices x 4 groups)
do
  local GROUPS = { "social", "cheer", "ease", "battle" }
  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }

  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }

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
  -- TBC Hyjal raid boss/wave terms that MUST NOT appear in Forever's Nordrassil/Wild King Hyjal Summit raid
  local TBC_HYJAL_TERMS = {
    "winterchill", "anetheron", "kaz'rogal", "kazrogal", "azgalor", "jaina's base", "thrall's base",
  }
  local QUOTE = '"'
  local TARGET12 = "Kargathblade"
  local SUBZONE28 = "Pillar of Assimilation Vault"

  local NEW_SET = {}
  for _, k in ipairs(NEW_KEYS) do NEW_SET[k] = true end

  -- Collect ALL existing lines across V.LINES, RL, CL, EL, ZL, and Classic SZ.LINES + SZ.GENERIC_SUBZONE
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
  for scope, sits in pairs(RL and RL.RACE_LINES or {}) do
    for sKey, races in pairs(sits) do
      if type(races) == "table" then
        for rKey, voices in pairs(races) do
          if type(voices) == "table" then
            for vKey, list in pairs(voices) do
              if type(list) == "table" then
                for _, e in ipairs(list) do
                  if type(e) == "table" and type(e[2]) == "string" then
                    existingGlobal[e[2]] = "RL." .. scope .. "." .. sKey .. "." .. rKey .. "." .. vKey
                  end
                end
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
          for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.LEVEL." .. tier .. "." .. kind .. "." .. voice end
        end
      end
    end
    for kind, byVoice in pairs(CL.VENDOR_LINES or {}) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.VENDOR." .. kind .. "." .. voice end
      end
    end
    for bucket, byKind in pairs(CL.TITLE_LINES or {}) do
      for kind, byVoice in pairs(byKind) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.TITLE." .. bucket .. "." .. kind .. "." .. voice end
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
  if ZL then
    for zKey, byGroup in pairs(ZL.LINES or {}) do
      for grp, byVoice in pairs(byGroup) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "ZL." .. zKey .. "." .. grp .. "." .. voice end
        end
      end
    end
  end
  for szKey, byGroup in pairs(SZ.LINES or {}) do
    if not NEW_SET[szKey] then
      for grp, byVoice in pairs(byGroup) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "SZ." .. szKey .. "." .. grp .. "." .. voice end
        end
      end
    end
  end
  for grp, byVoice in pairs(SZ.GENERIC_SUBZONE or {}) do
    for voice, list in pairs(byVoice) do
      for _, e in ipairs(list) do existingGlobal[e[2]] = "SZ.GENERIC." .. grp .. "." .. voice end
    end
  end

  local seenFW = {}
  local totalLines = 0

  for _, key in ipairs(NEW_KEYS) do
    local byGroup = SZ.LINES[key]
    check(type(byGroup) == "table", "SZ.LINES." .. key .. " exists")
    local minN = TWO_PER_VOICE[key] and 2 or 1
    local isInst = INSTANCE_KEYS[key] == true
    for _, grp in ipairs(GROUPS) do
      local byVoice = byGroup[grp]
      check(type(byVoice) == "table", "SZ.LINES." .. key .. "." .. grp .. " exists")
      for _, vKey in ipairs(VOICES) do
        local list = byVoice[vKey]
        local where = "FW." .. key .. "." .. grp .. "." .. vKey
        check(type(list) == "table" and #list >= minN,
          where .. ": need >= " .. minN .. " lines, got " .. tostring(type(list) == "table" and #list or nil))
        for i, e in ipairs(list) do
          totalLines = totalLines + 1
          local loc = where .. "[" .. i .. "]"
          local kind, text, anim = e[1], e[2], e[3]
          check(kind == "say" or kind == "emote", loc .. ": kind must be say or emote")
          check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
          check(not seenFW[text], loc .. ": duplicate line (also in " .. tostring(seenFW[text]) .. "): " .. text)
          check(not existingGlobal[text], loc .. ": collides with existing line (" .. tostring(existingGlobal[text]) .. "): " .. text)
          seenFW[text] = loc

          if isInst then
            check(R.isOutdoorLine(text) == false, loc .. ": dungeon/raid line must not trigger R.isOutdoorLine: " .. text)
          end
          if key == "fw_hyjal_summit" then
            local low = text:lower()
            for _, bad in ipairs(TBC_HYJAL_TERMS) do
              check(not low:find(bad, 1, true), loc .. ": Hyjal Summit must be Forever's raid, not TBC waves (" .. bad .. "): " .. text)
            end
          end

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
              local shaped = V.make(text, race, strength, "Human")
              local expanded = R.withTarget(shaped, TARGET12, nil, { zone = "Mount Hyjal", subZone = SUBZONE28, inInstance = isInst })
              check(not expanded:find("[{}]"), loc .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. expanded)
              for b = 1, #expanded do
                local code = string.byte(expanded, b)
                check(code >= 32 and code <= 126, loc .. " (" .. race .. "/" .. strength .. "): ASCII after shaping: " .. expanded)
              end
              check(#expanded <= R.LIMIT, loc .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #expanded .. "): " .. expanded)
              local lineObj = { kind = kind, text = expanded, anim = anim }
              check(R.problem(lineObj) == nil, loc .. " (" .. race .. "/" .. strength .. "): R.problem failed: " .. tostring(R.problem(lineObj)))
              for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
                local outTalk = R.outgoing(lineObj, chatType, false, false)
                check(#outTalk >= 1 and #outTalk <= (chatType == "GUILD" and 1 or 2) and #outTalk[1].text <= R.CHAT_LIMIT and (not outTalk[2] or #outTalk[2].text <= R.CHAT_LIMIT),
                  loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): talk strictly 1 msg <= 255B")
                local outCast = R.outgoing(lineObj, chatType, false, true)
                check(#outCast >= 1 and #outCast <= (chatType == "GUILD" and 1 or 2) and #outCast[1].text <= R.CHAT_LIMIT and (not outCast[2] or #outCast[2].text <= R.CHAT_LIMIT),
                  loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): cast strictly 1 msg <= 255B")
              end
            end
          end
        end
      end
    end
  end

  check(totalLines >= 840, "at least 840 unique WoW Forever & open-world sub-region lines, got " .. totalLines)
end

-- ================================================================ PART 4 ==
-- End-to-end integration: Barrow Deeps 10m, Hyjal Summit 20m, Shaper's Terrace,
-- Riverglades, Zephras Isle (Skyborne), Blackrock Mountain PvP, Tarren Mill, Light's Hope
do
  local origReal = Z.env.GetRealZoneText
  local origZone = Z.env.GetZoneText
  local origSub = Z.env.GetSubZoneText
  local origMini = Z.env.GetMinimapZoneText

  local lowRng = function() return 0.1 end

  -- 1. Barrow Deeps 10m raid: /rp onward blend rate, zero outdoor leaks, <= 1 send, shuffle-bag visits both
  rp.setVoice("grim")
  Z.env.GetRealZoneText = function() return "Barrow Deeps" end
  Z.env.GetZoneText = function() return "Barrow Deeps" end
  Z.env.GetSubZoneText = function() return "Vord'anaar Prison" end
  Z.env.GetMinimapZoneText = function() return "Vord'anaar Prison" end
  Z.inInstance, Z.instanceType, Z.resting = true, "raid", false

  local bdInfo = rp.locationInfo()
  check(bdInfo.subKey == "fw_barrow_deeps", "Barrow Deeps / Vord'anaar Prison -> fw_barrow_deeps")

  local whoG = rp.who()
  local bdPool = {}
  for _, l in ipairs(V.subZoneLines(whoG, "fw_barrow_deeps", "battle")) do
    bdPool[l.text] = true
    local _, speech = R.split(l)
    if speech then bdPool[speech] = true end
  end
  local bdHits = 0
  for i = 1, 100 do
    local before = #(Z.said or {})
    check(slash(Z, "/rp onward"), "Barrow Deeps /rp onward #" .. i .. " succeeds")
    local out = sent(Z, before)
    check(#out >= 1 and #out <= 2, "Barrow Deeps 1-2 SendChatMessage, got " .. #out)
    check(not R.isOutdoorLine(out[1]), "zero outdoor leaks in Barrow Deeps: " .. out[1])
    local body = out[#out]:gsub("^%u+:%s*", "")
    if bdPool[body] then bdHits = bdHits + 1 end
  end
  check(bdHits >= 35 and bdHits <= 75, "Barrow Deeps blend rate in ~55% band (35..75/100), got " .. bdHits)

  -- Shuffle-bag cycling on fw_barrow_deeps battle visits both lines, zero back-to-back repeats
  local dbBD, onwardSit = {}, R.find(rp.all(), "onward")
  local seenBD, lastBD = {}, nil
  for i = 1, 4 do
    local l = R.next(dbBD, whoG, onwardSit, lowRng, nil, nil, nil, nil, nil, nil, nil, bdInfo)
    check(l ~= nil and l.text ~= lastBD, "fw_barrow_deeps draw " .. i .. " non-nil and no back-to-back repeat")
    lastBD = l.text
    seenBD[l.text] = true
  end
  local uniqBD = 0
  for _ in pairs(seenBD) do uniqBD = uniqBD + 1 end
  check(uniqBD == 2, "fw_barrow_deeps battle bag visits both lines, got " .. uniqBD)

  -- 2. Hyjal Summit 20m raid vs Mount Hyjal open-world disambiguation + untargeted /rp lore
  rp.setVoice("spiritual")
  Z.env.GetRealZoneText = function() return "Hyjal Summit" end
  Z.env.GetZoneText = function() return "Hyjal Summit" end
  Z.env.GetSubZoneText = function() return "Nordrassil" end
  Z.env.GetMinimapZoneText = function() return "Nordrassil" end
  Z.inInstance, Z.instanceType, Z.resting = true, "raid", false
  local hsInfo = rp.locationInfo()
  check(hsInfo.subKey == "fw_hyjal_summit", "Hyjal Summit / Nordrassil -> fw_hyjal_summit")
  local loreSit = R.find(rp.all(), "lore")
  local whoS = rp.who()
  if Z.ns.RpMemory and Z.ns.RpMemory.db then
    local hzKey = Z.ns.RpMemory.zoneKeyOf and Z.ns.RpMemory.zoneKeyOf(hsInfo) or "hyjal summit"
    Z.ns.RpMemory.db().zones[hzKey] = { visits = 2, deaths = 0 }
  end
  local hsPick = R.next({}, whoS, loreSit, function() return 0.35 end, nil, nil, nil, nil, nil, nil, nil, hsInfo)
  check(hsPick ~= nil and not R.isOutdoorLine(hsPick), "Hyjal Summit untargeted /rp lore is indoor-safe")
  local hsMatched = false
  for _, l in ipairs(V.subZoneLines(whoS, "fw_hyjal_summit", "battle")) do
    if l.text == hsPick.text then hsMatched = true end
  end
  check(hsMatched, "Hyjal Summit untargeted /rp lore draws from fw_hyjal_summit: " .. tostring(hsPick.text))

  Z.env.GetRealZoneText = function() return "Mount Hyjal" end
  Z.env.GetZoneText = function() return "Mount Hyjal" end
  Z.env.GetSubZoneText = function() return "Nordrassil" end
  Z.env.GetMinimapZoneText = function() return "Nordrassil" end
  Z.inInstance, Z.instanceType, Z.resting = false, "none", false
  local mhInfo = rp.locationInfo()
  check(mhInfo.subKey == "ow_mount_hyjal", "Mount Hyjal / Nordrassil -> ow_mount_hyjal")

  -- 3. Shaper's Terrace untargeted /rp lore
  Z.env.GetRealZoneText = function() return "Shaper's Terrace" end
  Z.env.GetZoneText = function() return "Shaper's Terrace" end
  Z.env.GetSubZoneText = function() return "Pillar of Assimilation" end
  Z.env.GetMinimapZoneText = function() return "Pillar of Assimilation" end
  Z.inInstance, Z.instanceType, Z.resting = true, "party", false
  local stInfo = rp.locationInfo()
  check(stInfo.subKey == "fw_shapers_terrace", "Shaper's Terrace / Pillar of Assimilation -> fw_shapers_terrace")
  local stPick = R.next({}, whoS, loreSit, lowRng, nil, nil, nil, nil, nil, nil, nil, stInfo)
  check(stPick ~= nil and not R.isOutdoorLine(stPick), "Shaper's Terrace lore is indoor-safe")

  -- 4. Open-world Forever & Classic hubs via rp.locationInfo + /rp hello
  local openChecks = {
    { "The Riverglades", "Powderfuse Port", "hub_powderfuse" },
    { "Shen'Dralas", "Evenshade's Overlook", "ow_shendralas" },
    { "Zephras Isle", "Windshaper's Terrace", "ow_zephras_isle" },
    { "Blackrock Mountain", "The Chain", "ow_blackrock_mtn" },
    { "Hillsbrad Foothills", "Tarren Mill", "ow_tarren_southshore" },
    { "Eastern Plaguelands", "Light's Hope Chapel", "hub_lightshope" },
    { "The Barrens", "The Crossroads", "hub_crossroads" },
    { "Stranglethorn Vale", "Booty Bay", "hub_bootybay" },
  }
  Z.inInstance, Z.instanceType, Z.resting = false, "none", false
  for _, oc in ipairs(openChecks) do
    Z.env.GetRealZoneText = function() return oc[1] end
    Z.env.GetZoneText = function() return oc[1] end
    Z.env.GetSubZoneText = function() return oc[2] end
    Z.env.GetMinimapZoneText = function() return oc[2] end
    local info = rp.locationInfo()
    check(info.subKey == oc[3], oc[1] .. " / " .. oc[2] .. " -> " .. oc[3] .. ", got " .. tostring(info.subKey))
    local before = #(Z.said or {})
    check(slash(Z, "/rp hello"), "/rp hello in " .. oc[2] .. " succeeds")
    local out = sent(Z, before)
    check(#out >= 1 and #out <= 2, "/rp hello in " .. oc[2] .. " emits 1-2 messages")
    check(not out[1]:find("[{}]"), "/rp hello in " .. oc[2] .. " leaks zero braces: " .. out[1])
  end

  Z.env.GetRealZoneText = origReal
  Z.env.GetZoneText = origZone
  Z.env.GetSubZoneText = origSub
  Z.env.GetMinimapZoneText = origMini
  Z.inInstance, Z.instanceType, Z.resting = false, "none", false
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(type(Z.env.UISpecialFrames) ~= "table" or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames")
