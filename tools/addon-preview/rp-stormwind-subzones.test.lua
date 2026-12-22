-- FantasyForce WS-4a Regression Suite:
-- 1. Stormwind City 7+1 district split (sw_trade, sw_cathedral, sw_mage, sw_oldtown, sw_dwarven, sw_park, sw_keep,
--    sw_harbor) + city-wide fallback (sw_districts), scoping rules, anti-bleed, and 13-voice x 4-group parity.
-- 2. Full 13-voice x 4-group deepening of all 26 Pass-2 1-voice subzones via RpSubZoneLinesExt.lua.
-- 3. Kharanos (Thunderbrew Distillery) & Goldshire (Lion's Pride Inn) 100% indoor-safety polish.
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

local V, R, SZ, ZL, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpSubZoneLines, Z.ns.RpZoneLines, Z.ns.rp

-- ================================================================ PART 1 ==
-- TOC order: RpSubZoneLinesExt.lua immediately follows RpSubZoneLines.lua
do
  local idxSZ, idxExt, idxRL
  for i, name in ipairs(ADDON_FILES) do
    if name == "RpSubZoneLines.lua" then idxSZ = i
    elseif name == "RpSubZoneLinesExt.lua" then idxExt = i
    elseif name == "RpLines.lua" then idxRL = i end
  end
  check(idxSZ and idxExt and idxRL and idxExt == idxSZ + 1 and idxExt < idxRL,
    "TOC order: RpSubZoneLinesExt.lua right after RpSubZoneLines.lua (SZ=" .. tostring(idxSZ) .. ", Ext=" .. tostring(idxExt) .. ", RL=" .. tostring(idxRL) .. ")")
end

-- ================================================================ PART 2 ==
-- Stormwind 7+1 classifier, strict scoping, PARENT_ZONES, and L-9 anti-bleed
do
  local cases = {
    -- sw_trade
    { { zone = "Stormwind City", subZone = "Trade District" }, "sw_trade" },
    { { zone = "Stormwind City", subZone = "The Canals" }, nil }, -- not the Trade District (audit R4, P0-2)
    { { zone = "Stormwind City", subZone = "Canals" }, nil },
    { { zone = "Stormwind City", subZone = "Valley of Heroes" }, nil },
    { "Trade District", "sw_trade" },
    -- sw_cathedral
    { { zone = "Stormwind City", subZone = "Cathedral Square" }, "sw_cathedral" },
    { { zone = "Stormwind City", subZone = "Cathedral of Light" }, "sw_cathedral" },
    { "Cathedral Square", "sw_cathedral" },
    -- sw_mage
    { { zone = "Stormwind City", subZone = "Mage Quarter" }, "sw_mage" },
    { { zone = "Stormwind City", subZone = "Wizard's Sanctum" }, "sw_mage" },
    { { zone = "Stormwind City", subZone = "Wizards Sanctum" }, "sw_mage" },
    { "Mage Quarter", "sw_mage" },
    -- sw_oldtown
    { { zone = "Stormwind City", subZone = "Old Town" }, "sw_oldtown" },
    { { zone = "Stormwind City", subZone = "SI:7" }, "sw_oldtown" },
    { { zone = "Stormwind City", subZone = "Command Center" }, "sw_oldtown" },
    { "Old Town", "sw_oldtown" },
    -- sw_dwarven
    { { zone = "Stormwind City", subZone = "Dwarven District" }, "sw_dwarven" },
    { "Dwarven District", "sw_dwarven" },
    -- sw_park (STRICTLY SCOPED ONLY!)
    { { zone = "Stormwind City", subZone = "The Park" }, "sw_park" },
    { { zone = "Stormwind City", subZone = "", minimapZone = "The Park" }, "sw_park" },
    { { zone = "Duskwood", subZone = "The Park" }, nil },
    { { zone = "", subZone = "The Park" }, nil },
    { "The Park", nil },
    -- sw_keep
    { { zone = "Stormwind City", subZone = "Stormwind Keep" }, "sw_keep" },
    { { zone = "Stormwind City", subZone = "Royal Gallery" }, "sw_keep" },
    { { zone = "Stormwind City", subZone = "Throne Room" }, "sw_keep" },
    { { zone = "Stormwind City", subZone = "Petitioners' Chamber" }, "sw_keep" },
    { "Stormwind Keep", "sw_keep" },
    -- sw_harbor (harbor strictly scoped to Stormwind; Menethil Harbor unaffected!)
    { { zone = "Stormwind City", subZone = "Stormwind Harbor" }, "sw_harbor" },
    { { zone = "Stormwind City", subZone = "Harbor" }, "sw_harbor" },
    { "Stormwind Harbor", "sw_harbor" },
    { { zone = "Wetlands", subZone = "Harbor" }, nil },
    -- sw_districts city-wide fallback when subZone is empty or equal to zone
    { { zone = "Stormwind City", subZone = "" }, "sw_districts" },
    { { zone = "Stormwind City", subZone = "Stormwind City" }, "sw_districts" },
    -- L-9 stale minimap anti-bleed: Stormwind district names NEVER leak into other zones
    { { zone = "Ironforge", subZone = "Trade District" }, nil },
    { { zone = "Ironforge", subZone = "Cathedral Square" }, nil },
    { { zone = "Orgrimmar", subZone = "Mage Quarter" }, nil },
    { { zone = "Orgrimmar", subZone = "Old Town" }, nil },
    { { zone = "Ironforge", subZone = "Dwarven District" }, nil },
    { { zone = "Duskwood", subZone = "Stormwind Keep" }, nil },
    { { zone = "Darkshore", subZone = "Stormwind Harbor" }, nil },
  }
  for i, tc in ipairs(cases) do
    local got = SZ.classify(tc[1])
    local desc = type(tc[1]) == "table" and (tostring(tc[1].zone) .. " / " .. tostring(tc[1].subZone or tc[1].minimapZone)) or tostring(tc[1])
    check(got == tc[2], "SW classify #" .. i .. " (" .. desc .. "): want " .. tostring(tc[2]) .. ", got " .. tostring(got))
  end

  local swKeys = { "sw_trade", "sw_cathedral", "sw_mage", "sw_oldtown", "sw_dwarven", "sw_park", "sw_keep", "sw_harbor", "sw_districts" }
  for _, k in ipairs(swKeys) do
    local p = SZ.PARENT_ZONES[k]
    check(type(p) == "table" and p[1] == "stormwind", "SZ.PARENT_ZONES." .. k .. " must be { 'stormwind' }")
  end
end

-- ================================================================ PART 3 ==
-- Exhaustive audit: 8 Stormwind districts + sw_districts + all 26 Pass-2 subzones + Goldshire/Kharanos
do
  local VOICES = {}
  for _, v in ipairs(V.VOICES) do VOICES[#VOICES + 1] = v.key end
  check(#VOICES == 13, "expected 13 RP voices, got " .. #VOICES)
  local GROUPS = { "social", "cheer", "ease", "battle" }

  local SW_KEYS = { "sw_trade", "sw_cathedral", "sw_mage", "sw_oldtown", "sw_dwarven", "sw_park", "sw_keep", "sw_harbor" }
  local KEYS26 = {
    "tb_hunter", "tb_spirit", "tb_elder",
    "uc_trade", "uc_royal", "uc_war", "uc_magic", "uc_rogues",
    "if_commons", "if_tinker", "if_mystic", "if_explorers", "if_arms",
    "darn_warrior", "darn_craft", "darn_enclave",
    "org_honor",
    "dunmorogh_coldridge", "elwynn_northshire", "teldrassil_shadowglen",
    "tirisfal_deathknell", "mulgore_narache", "durotar_trials",
    "dustwallow_brackenwall", "azshara_valormok", "moonglade_nighthaven",
  }

  local SW_FORBID = {
    sw_trade = { "cathedral", "mage quarter", "wizard's sanctum", "slaughtered lamb", "old town", "si:7", "command center", "dwarven district", "deeprun", "the park", "moonwell", "stormwind keep", "royal gallery", "throne room", "harbor", "auberdine" },
    sw_cathedral = { "trade district", "valley of heroes", "mage quarter", "wizard's sanctum", "old town", "si:7", "command center", "dwarven district", "deeprun", "the park", "moonwell", "stormwind keep", "royal gallery", "harbor", "auberdine" },
    sw_mage = { "trade district", "valley of heroes", "cathedral", "old town", "si:7", "command center", "dwarven district", "deeprun", "the park", "moonwell", "stormwind keep", "royal gallery", "harbor", "auberdine" },
    sw_oldtown = { "trade district", "valley of heroes", "cathedral", "mage quarter", "wizard's sanctum", "dwarven district", "deeprun", "the park", "moonwell", "stormwind keep", "royal gallery", "harbor", "auberdine" },
    sw_dwarven = { "trade district", "valley of heroes", "cathedral", "mage quarter", "wizard's sanctum", "old town", "si:7", "command center", "the park", "moonwell", "stormwind keep", "royal gallery", "harbor", "auberdine" },
    sw_park = { "trade district", "valley of heroes", "cathedral", "mage quarter", "wizard's sanctum", "old town", "si:7", "command center", "dwarven district", "deeprun", "stormwind keep", "royal gallery", "harbor", "auberdine" },
    sw_keep = { "trade district", "valley of heroes", "cathedral", "mage quarter", "wizard's sanctum", "old town", "si:7", "command center", "dwarven district", "deeprun", "the park", "moonwell", "harbor", "auberdine" },
    sw_harbor = { "trade district", "valley of heroes", "cathedral", "mage quarter", "wizard's sanctum", "old town", "si:7", "command center", "dwarven district", "deeprun", "the park", "moonwell", "stormwind keep", "royal gallery" },
    sw_districts = { "trade district", "valley of heroes", "cathedral", "mage quarter", "wizard's sanctum", "old town", "si:7", "command center", "dwarven district", "deeprun", "the park", "moonwell", "stormwind keep", "royal gallery", "harbor", "auberdine" },
  }

  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }

  local seen = {}
  local function auditBank(szKey, strictIndoor, minTotal)
    local tbl = SZ.LINES[szKey]
    check(type(tbl) == "table", "SZ.LINES." .. szKey .. " exists")
    local count = 0
    for _, grp in ipairs(GROUPS) do
      for _, vKey in ipairs(VOICES) do
        local list = tbl[grp] and tbl[grp][vKey]
        check(type(list) == "table" and #list >= 1, szKey .. "." .. grp .. "." .. vKey .. " missing lines")
        for idx, e in ipairs(list) do
          count = count + 1
          local loc = szKey .. "." .. grp .. "." .. vKey .. "[" .. idx .. "]"
          local kind, text, anim = e[1], e[2], e[3]
          check(kind == "say" or kind == "emote", loc .. ": bad kind")
          check(type(text) == "string" and #text > 0, loc .. ": empty text")
          check(not seen[text], loc .. ": duplicate line with " .. tostring(seen[text]))
          seen[text] = loc
          for b = 1, #text do
            local c = string.byte(text, b)
            check(c >= 32 and c <= 126, loc .. ": non-ASCII byte " .. c)
          end
          if anim ~= nil then
            check(ANIM_OK[anim] and not BAD_ANIM[anim], loc .. ": invalid anim " .. tostring(anim))
          end
          check(not R.animEchoes({ kind = kind, text = text, anim = anim }), loc .. ": ANIM_ECHO: " .. text)
          check(not R.isDungeonTalkLine(e), loc .. ": dungeon talk in city/town: " .. text)
          if strictIndoor then
            check(R.isIndoorSafe(e), loc .. ": must be indoor-safe: " .. text)
          end
          if SW_FORBID[szKey] then
            local low = text:lower()
            for _, bad in ipairs(SW_FORBID[szKey]) do
              check(not low:find(bad, 1, true), loc .. ": cross-district bleed '" .. bad .. "': " .. text)
            end
          end
          local shaped = V.make(text, "troll", "thick", "Human")
          local exp = R.withTarget(shaped, "Kargathblade", nil, { zone = "Stormwind City", subZone = "Cathedral Square", inInstance = false })
          check(not exp:find("[{}]"), loc .. ": unresolved token: " .. exp)
          check(#exp <= R.LIMIT, loc .. ": exceeds 253B (" .. #exp .. "): " .. exp)
        end
      end
    end
    check(count >= minTotal, szKey .. ": expected >= " .. minTotal .. " lines, got " .. count)
  end

  -- (the Park and the Harbor are open to the sky: their oaks and piers are said outdoors only, by R.isIndoorSafe)
  local OPEN = { sw_park = true, sw_harbor = true }
  for _, k in ipairs(SW_KEYS) do auditBank(k, not OPEN[k], 52) end
  auditBank("sw_districts", true, 52)

  local INDOOR_26 = {
    uc_trade = true, uc_royal = true, uc_war = true, uc_magic = true, uc_rogues = true,
    if_commons = true, if_tinker = true, if_mystic = true, if_explorers = true, if_arms = true,
  }
  for _, k in ipairs(KEYS26) do auditBank(k, INDOOR_26[k] == true, 52) end

  -- Kharanos & Goldshire: the sheltered check (R.isIndoorSafe) keeps Elwynn's oaks and the mountain air out of Lion's
  -- Pride Inn & Thunderbrew Distillery (R3 P1-1), and every button still has plenty to say in there
  for _, k in ipairs({ "elwynn_goldshire", "dunmorogh_kharanos" }) do
    auditBank(k, false, 52)
    for _, grp in ipairs(GROUPS) do
      local inside = 0
      for _, vKey in ipairs(VOICES) do
        for _, e in ipairs(SZ.LINES[k][grp][vKey]) do
          check(not R.isOutdoorLine(e), k .. "." .. grp .. "." .. vKey .. ": open country: " .. e[2])
          if R.isIndoorSafe(e) then inside = inside + 1 end
        end
      end
      check(inside >= 6, k .. "." .. grp .. ": lines to say in the inn: " .. inside)
    end
  end
end

-- ================================================================ PART 4 ==
-- End-to-end in-game checks: The Park (zero bleed), Stormwind Keep (indoors), Goldshire Inn & Kharanos Distillery
do
  local origReal, origZone, origSub, origMini = Z.env.GetRealZoneText, Z.env.GetZoneText, Z.env.GetSubZoneText, Z.env.GetMinimapZoneText
  local origIndoors, origRest = Z.env.IsIndoors, Z.env.IsResting

  local function testLoc(zone, sub, indoors, wantKey, forbidTerms)
    Z.env.GetRealZoneText = function() return zone end
    Z.env.GetZoneText = function() return zone end
    Z.env.GetSubZoneText = function() return sub end
    Z.env.GetMinimapZoneText = function() return sub end
    Z.env.IsIndoors = function() return indoors end
    Z.env.IsResting = function() return true end
    local info = rp.locationInfo()
    check(info.subKey == wantKey, zone .. "/" .. sub .. ": expected subKey " .. wantKey .. ", got " .. tostring(info.subKey))
    local who = rp.who()
    local sit = R.find(rp.all(), "hello")
    local lowRng = function() return 0.1 end
    local pick = R.next({}, who, sit, lowRng, nil, nil, nil, nil, nil, nil, nil, info)
    check(pick ~= nil and type(pick.text) == "string", zone .. "/" .. sub .. ": got valid line")
    if indoors then
      check(R.isIndoorSafe(pick), zone .. "/" .. sub .. " indoors leaked outdoor line: " .. pick.text)
    end
    local low = pick.text:lower()
    for _, bad in ipairs(forbidTerms or {}) do
      check(not low:find(bad, 1, true), zone .. "/" .. sub .. " leaked '" .. bad .. "': " .. pick.text)
    end
  end

  testLoc("Stormwind City", "The Park", false, "sw_park", { "cathedral", "old town", "dwarven", "mage quarter" })
  testLoc("Stormwind City", "Stormwind Keep", true, "sw_keep", { "cathedral", "old town", "the park", "trade district" })
  testLoc("Stormwind City", "Stormwind Harbor", false, "sw_harbor", { "cathedral", "old town", "dwarven", "the park" })
  testLoc("Elwynn Forest", "Goldshire", true, "elwynn_goldshire", {})
  testLoc("Dun Morogh", "Kharanos", true, "dunmorogh_kharanos", {})

  Z.env.GetRealZoneText, Z.env.GetZoneText, Z.env.GetSubZoneText, Z.env.GetMinimapZoneText = origReal, origZone, origSub, origMini
  Z.env.IsIndoors, Z.env.IsResting = origIndoors, origRest
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
