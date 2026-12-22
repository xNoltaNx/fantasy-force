-- FantasyForce Build 46 Workstream V2: 6 New Voices (explorer, refined, eccentric, zealous, grizzled, humble)
-- across RpZoneLines.lua (17 zones), RpSubZoneLines.lua (35 Classic sub-zones + GENERIC_SUBZONE),
-- RpForeverWorldLines.lua (26 live WoW Forever & Classic open-world regions), and RpHomelandLines.lua (7 homelands).
-- Audits completeness, pure 7-bit ASCII, gender-neutrality, valid R.ANIMS, indoor safety, WoW Forever Hyjal accuracy,
-- global uniqueness across all RP line tables, <= 253B across 6 races x light/thick x 4 chat channels, V.* shaping,
-- and zero taint / blocked actions / UISpecialFrames.
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1799000000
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
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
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

local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" })
local V, R, RL, CL, EL, ZL, SZ, FW, HL =
  Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines, Z.ns.RpContextLines,
  Z.ns.RpEnemyLore, Z.ns.RpZoneLines, Z.ns.RpSubZoneLines, Z.ns.RpForeverWorldLines,
  Z.ns.RpHomelandLines

local NEW_VOICES = { "explorer", "refined", "eccentric", "zealous", "grizzled", "humble" }
local NEW_VOICE_SET = {}
for _, v in ipairs(NEW_VOICES) do NEW_VOICE_SET[v] = true end

local GROUPS = { "social", "cheer", "ease", "battle" }
local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
local CHANNELS = { "SAY", "PARTY", "RAID", "GUILD" }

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
VALID_TOKENS.subzone = true

local GENDERED = {
  "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
  "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
  "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
  "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
  "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
  "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
}

local TBC_HYJAL_TERMS = {
  "winterchill", "anetheron", "kaz'rogal", "kazrogal", "azgalor", "jaina's base", "thrall's base",
}

local QUOTE = '"'
local TARGET12 = "Kargathblade"
local ZONE28 = "The Temple of Atal'Hakkar Jr"
local SUBZONE28 = "Altar of the Blood God Grand"
check(#TARGET12 == 12, "12-char %t test string")
check(#ZONE28 == 28, "28-char {zone} test string")
check(#SUBZONE28 == 28, "28-char {subzone} test string")

-- ================================================================ PART 1 ==
-- Collect all existing lines (all non-new-voice lines across all RP modules) for global uniqueness
local existingGlobal = {}
local function addExisting(text, tag)
  if type(text) == "string" and text ~= "" and not existingGlobal[text] then
    existingGlobal[text] = tag
  end
end

for vKey, sits in pairs(V.LINES or {}) do
  for sKey, list in pairs(sits) do
    if type(list) == "table" then
      for _, e in ipairs(list) do
        if type(e) == "table" then addExisting(e[2], "V.LINES." .. vKey .. "." .. sKey) end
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
                if type(e) == "table" then addExisting(e[2], "RL." .. scope .. "." .. sKey .. "." .. rKey .. "." .. vKey) end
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
      for _, e in ipairs(list) do addExisting(e[2], "EL.BOSS." .. bKey .. "." .. voice) end
    end
  end
end
for zKey, byGroup in pairs(ZL.LINES or {}) do
  for grp, byVoice in pairs(byGroup) do
    for voice, list in pairs(byVoice) do
      if not NEW_VOICE_SET[voice] then
        for _, e in ipairs(list) do addExisting(e[2], "ZL." .. zKey .. "." .. grp .. "." .. voice) end
      end
    end
  end
end
for szKey, byGroup in pairs(SZ.LINES or {}) do
  for grp, byVoice in pairs(byGroup) do
    for voice, list in pairs(byVoice) do
      if not NEW_VOICE_SET[voice] then
        for _, e in ipairs(list) do addExisting(e[2], "SZ." .. szKey .. "." .. grp .. "." .. voice) end
      end
    end
  end
end
for grp, byVoice in pairs(SZ.GENERIC_SUBZONE or {}) do
  for voice, list in pairs(byVoice) do
    if not NEW_VOICE_SET[voice] then
      for _, e in ipairs(list) do addExisting(e[2], "SZ.GENERIC." .. grp .. "." .. voice) end
    end
  end
end

local seenNew = {}

local function auditEntry(loc, e, opts)
  local kind, text, anim = e[1], e[2], e[3]
  check(kind == "say" or kind == "emote", loc .. ": kind must be say or emote")
  check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
  check(not seenNew[text], loc .. ": duplicate new line (also in " .. tostring(seenNew[text]) .. "): " .. text)
  check(not existingGlobal[text], loc .. ": collides with existing line (" .. tostring(existingGlobal[text]) .. "): " .. text)
  seenNew[text] = loc

  if opts.requireZoneToken then
    check(text:find("{zone}", 1, true) ~= nil or text:find("{Zone}", 1, true) ~= nil,
      loc .. ": generic dungeon line must include {zone}: " .. text)
  end
  if opts.requireSubzoneToken then
    check(text:find("{subzone}", 1, true) ~= nil or text:find("{Subzone}", 1, true) ~= nil,
      loc .. ": generic subzone line must include {subzone}: " .. text)
  end
  if opts.forbidOutdoor then
    check(R.isOutdoorLine(text) == false, loc .. ": indoor/instance line must not trigger R.isOutdoorLine: " .. text)
  end
  if opts.forbidTbcHyjal then
    local low = text:lower()
    for _, bad in ipairs(TBC_HYJAL_TERMS) do
      check(not low:find(bad, 1, true), loc .. ": Hyjal Summit must be Forever's raid, not TBC (" .. bad .. "): " .. text)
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
    if opts.zoneAnimsOnly then
      check(ALLOWED_ZONE_ANIMS[anim], loc .. ": contextual zone anim only: " .. tostring(anim))
    end
  end

  local zoneInfo = { zone = ZONE28, subZone = SUBZONE28, inInstance = opts.forbidOutdoor == true }
  for _, race in ipairs(RACES) do
    for _, strength in ipairs({ "light", "thick" }) do
      local shaped = V.make(text, race, strength, "Human")
      local expanded = R.withTarget(shaped, TARGET12, nil, zoneInfo)
      check(not expanded:find("[{}]"), loc .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. expanded)
      for b = 1, #expanded do
        local code = string.byte(expanded, b)
        check(code >= 32 and code <= 126, loc .. " (" .. race .. "/" .. strength .. "): ASCII after shaping: " .. expanded)
      end
      check(#expanded <= R.LIMIT, loc .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #expanded .. "): " .. expanded)
      local lineObj = { kind = kind, text = expanded, anim = anim }
      check(R.problem(lineObj) == nil, loc .. " (" .. race .. "/" .. strength .. "): R.problem failed: " .. tostring(R.problem(lineObj)))
      for _, chatType in ipairs(CHANNELS) do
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

-- ================================================================ PART 2 ==
-- RpZoneLines.lua: 17 zones x 4 groups x 6 new voices = 552 lines
local zlCount = 0
do
  local TOP6 = {
    stratholme = true, dungeon = true, moltencore = true,
    naxxramas = true, city = true, bg = true,
  }
  local INSTANCE_KEYS = {
    stratholme = true, scholomance = true, blackrock = true, moltencore = true,
    dragonlair = true, trolltemple = true, scarlet = true, ahnqiraj = true,
    naxxramas = true, dungeon = true, bg = true,
  }

  for _, zKey in ipairs(ZL.ZONES) do
    local byGroup = ZL.LINES[zKey]
    check(type(byGroup) == "table", "ZL.LINES." .. zKey .. " exists")
    local wantN = TOP6[zKey] and 2 or 1
    for _, grp in ipairs(GROUPS) do
      local byVoice = byGroup[grp]
      check(type(byVoice) == "table", "ZL.LINES." .. zKey .. "." .. grp .. " exists")
      for _, vKey in ipairs(NEW_VOICES) do
        local list = byVoice[vKey]
        local where = "ZL." .. zKey .. "." .. grp .. "." .. vKey
        check(type(list) == "table" and #list == wantN,
          where .. ": need " .. wantN .. " line(s), got " .. tostring(type(list) == "table" and #list or nil))
        for i, e in ipairs(list) do
          zlCount = zlCount + 1
          auditEntry(where .. "[" .. i .. "]", e, {
            requireZoneToken = zKey == "dungeon",
            forbidOutdoor = INSTANCE_KEYS[zKey] == true,
            zoneAnimsOnly = true,
          })
        end
      end
    end
  end
  check(zlCount == 552, "expected 552 new lines in RpZoneLines.lua, got " .. zlCount)
end

-- ================================================================ PART 3 ==
-- RpSubZoneLines.lua: 35 Classic sub-zones + GENERIC_SUBZONE x 4 groups x 6 new voices = 960 lines
local szClassicCount = 0
local szGenericCount = 0
do
  local CLASSIC_SUBZONES = {
    "strat_live", "strat_ud", "strat_slaughter",
    "scholo_reliquary", "scholo_study",
    "sm_graveyard", "sm_library", "sm_armory", "sm_cathedral",
    "brd_guzzler", "brd_arena", "brd_lyceum",
    "ubrs_rookery", "ubrs_stadium",
    "dm_east", "dm_west", "dm_north",
    "naxx_arachnid", "naxx_plague", "naxx_military", "naxx_construct", "naxx_frostwyrm",
    "mc_depths", "bwl_labs", "zg_altar", "dm_cove", "mara_falls",
    "org_strength", "org_cleft", "org_spirits", "uc_apothecarium", "tb_rises",
    "sw_districts", "if_forge", "darn_temple",
  }
  local TWO_PER_VOICE = {
    strat_live = true, strat_ud = true, strat_slaughter = true,
  }
  local INSTANCE_SUBZONES = {
    strat_live = true, strat_ud = true, strat_slaughter = true,
    scholo_reliquary = true, scholo_study = true,
    sm_graveyard = true, sm_library = true, sm_armory = true, sm_cathedral = true,
    brd_guzzler = true, brd_arena = true, brd_lyceum = true,
    ubrs_rookery = true, ubrs_stadium = true,
    dm_east = true, dm_west = true, dm_north = true,
    naxx_arachnid = true, naxx_plague = true, naxx_military = true, naxx_construct = true, naxx_frostwyrm = true,
    mc_depths = true, bwl_labs = true, zg_altar = true, dm_cove = true, mara_falls = true,
  }

  for _, szKey in ipairs(CLASSIC_SUBZONES) do
    local byGroup = SZ.LINES[szKey]
    check(type(byGroup) == "table", "SZ.LINES." .. szKey .. " exists")
    local wantN = TWO_PER_VOICE[szKey] and 2 or 1
    for _, grp in ipairs(GROUPS) do
      local byVoice = byGroup[grp]
      check(type(byVoice) == "table", "SZ.LINES." .. szKey .. "." .. grp .. " exists")
      for _, vKey in ipairs(NEW_VOICES) do
        local list = byVoice[vKey]
        local where = "SZ." .. szKey .. "." .. grp .. "." .. vKey
        check(type(list) == "table" and #list == wantN,
          where .. ": need " .. wantN .. " line(s), got " .. tostring(type(list) == "table" and #list or nil))
        for i, e in ipairs(list) do
          szClassicCount = szClassicCount + 1
          auditEntry(where .. "[" .. i .. "]", e, {
            forbidOutdoor = INSTANCE_SUBZONES[szKey] == true,
          })
        end
      end
    end
  end

  for _, grp in ipairs(GROUPS) do
    local byVoice = SZ.GENERIC_SUBZONE[grp]
    check(type(byVoice) == "table", "SZ.GENERIC_SUBZONE." .. grp .. " exists")
    for _, vKey in ipairs(NEW_VOICES) do
      local list = byVoice[vKey]
      local where = "SZ.GENERIC." .. grp .. "." .. vKey
      check(type(list) == "table" and #list == 2,
        where .. ": need 2 lines, got " .. tostring(type(list) == "table" and #list or nil))
      for i, e in ipairs(list) do
        szGenericCount = szGenericCount + 1
        auditEntry(where .. "[" .. i .. "]", e, {
          forbidOutdoor = true,
          requireSubzoneToken = true,
        })
      end
    end
  end

  check(szClassicCount == 912, "expected 912 new Classic sub-zone lines, got " .. szClassicCount)
  check(szGenericCount == 48, "expected 48 new GENERIC_SUBZONE lines, got " .. szGenericCount)
end

-- ================================================================ PART 4 ==
-- RpForeverWorldLines.lua: 26 Forever & Classic open-world keys x 4 groups x 6 new voices = 720 lines
local fwCount = 0
do
  local TWO_PER_VOICE = {
    fw_barrow_deeps = true,
    fw_hyjal_summit = true,
    ow_blackrock_mtn = true,
    ow_tarren_southshore = true,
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

  for _, key in ipairs(FW.KEYS) do
    local byGroup = SZ.LINES[key]
    check(type(byGroup) == "table", "SZ.LINES." .. key .. " exists")
    local wantN = TWO_PER_VOICE[key] and 2 or 1
    for _, grp in ipairs(GROUPS) do
      local byVoice = byGroup[grp]
      check(type(byVoice) == "table", "SZ.LINES." .. key .. "." .. grp .. " exists")
      for _, vKey in ipairs(NEW_VOICES) do
        local list = byVoice[vKey]
        local where = "FW." .. key .. "." .. grp .. "." .. vKey
        check(type(list) == "table" and #list == wantN,
          where .. ": need " .. wantN .. " line(s), got " .. tostring(type(list) == "table" and #list or nil))
        for i, e in ipairs(list) do
          fwCount = fwCount + 1
          auditEntry(where .. "[" .. i .. "]", e, {
            forbidOutdoor = INSTANCE_KEYS[key] == true,
            forbidTbcHyjal = key == "fw_hyjal_summit",
          })
        end
      end
    end
  end
  check(fwCount == 720, "expected 720 new lines in RpForeverWorldLines.lua, got " .. fwCount)
end

-- ================================================================ PART 5 ==
-- RpHomelandLines.lua: 7 homelands x 4 groups x 6 new voices = 216 lines
local hlCount = 0
do
  local TWO_PER_VOICE = {
    durotar_senjin = true,
    durotar_main = true,
  }

  for _, key in ipairs(HL.KEYS) do
    local byGroup = SZ.LINES[key]
    check(type(byGroup) == "table", "SZ.LINES." .. key .. " exists")
    local wantN = TWO_PER_VOICE[key] and 2 or 1
    for _, grp in ipairs(GROUPS) do
      local byVoice = byGroup[grp]
      check(type(byVoice) == "table", "SZ.LINES." .. key .. "." .. grp .. " exists")
      for _, vKey in ipairs(NEW_VOICES) do
        local list = byVoice[vKey]
        local where = "HL." .. key .. "." .. grp .. "." .. vKey
        check(type(list) == "table" and #list == wantN,
          where .. ": need " .. wantN .. " line(s), got " .. tostring(type(list) == "table" and #list or nil))
        for i, e in ipairs(list) do
          hlCount = hlCount + 1
          auditEntry(where .. "[" .. i .. "]", e, {})
        end
      end
    end
  end
  check(hlCount == 216, "expected 216 new lines in RpHomelandLines.lua, got " .. hlCount)
end

local grandTotal = zlCount + szClassicCount + szGenericCount + fwCount + hlCount
check(grandTotal == 2448, "expected 2,448 total new lines across all 4 files, got " .. grandTotal)

-- ================================================================ PART 6 ==
-- Direct V.zoneLines / V.subZoneLines / V.genericSubZoneLines retrieval for all 6 new voices
do
  for _, vKey in ipairs(NEW_VOICES) do
    local who = { voice = vKey, race = "plain", strength = "light", class = "MAGE", raceName = "Human" }
    local zLines = V.zoneLines(who, "stratholme", "social")
    check(#zLines == 2, "V.zoneLines(" .. vKey .. ", stratholme, social) returns 2 lines")
    check(zLines[1].text == ZL.LINES.stratholme.social[vKey][1][2]:gsub("{pal}", "friend"),
      "V.zoneLines returns " .. vKey .. "'s own line, not default fallback")

    local sLines = V.subZoneLines(who, "strat_live", "battle")
    check(#sLines == 2, "V.subZoneLines(" .. vKey .. ", strat_live, battle) returns 2 lines")
    check(sLines[1].text == SZ.LINES.strat_live.battle[vKey][1][2]:gsub("{pal}", "friend"):gsub("{folk}", "my people"):gsub("{spirits}", "the spirits"):gsub("{Spirits}", "The spirits"),
      "V.subZoneLines returns " .. vKey .. "'s own strat_live line")

    local fLines = V.subZoneLines(who, "fw_hyjal_summit", "social")
    check(#fLines == 2, "V.subZoneLines(" .. vKey .. ", fw_hyjal_summit, social) returns 2 lines")

    local hLines = V.subZoneLines(who, "durotar_senjin", "cheer")
    check(#hLines == 2, "V.subZoneLines(" .. vKey .. ", durotar_senjin, cheer) returns 2 lines")

    local gLines = V.genericSubZoneLines(who, "ease")
    check(#gLines == 2, "V.genericSubZoneLines(" .. vKey .. ", ease) returns 2 lines")
    check(gLines[1].text:find("{subzone}", 1, true) ~= nil or gLines[1].text:find("{Subzone}", 1, true) ~= nil,
      "V.genericSubZoneLines(" .. vKey .. ") preserves {subzone}")
  end
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(type(Z.env.UISpecialFrames) ~= "table" or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames")
