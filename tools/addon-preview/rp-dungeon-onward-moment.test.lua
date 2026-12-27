-- TDD regression test for FantasyForce v1.2.2: Mid-Dungeon Onward Present-Moment Callouts.
-- Ensures whole-dungeon/raid battle pools in RpZoneLines.lua + RpZoneLinesExt.lua, mid-dungeon
-- subzone battle pools in RpSubZoneLines.lua, and Onward selection in RpLines.lua + RpContextSmart.lua
-- talk about the current room/hallway/pull rather than spoiling end-of-dungeon boss fight mechanics.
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
    name = name, class = class or "ROGUE", race = race or { "Undead", "Scourge" }, faction = "Horde",
    level = 24, sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "cunning" }, rpRest = 0, strength = "light" },
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "ROGUE", level = 24, online = true, rank = "Member", rankIndex = 3 } } end,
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

local S_CLIENT = mk("Seraphine Mortaine", "ROGUE", { "Undead", "Scourge" })
local V, R, ZL, SZ, Smart, rp = S_CLIENT.ns.RpVoices, S_CLIENT.ns.RpLines, S_CLIENT.ns.RpZoneLines, S_CLIENT.ns.RpSubZoneLines, S_CLIENT.ns.rpContextSmart, S_CLIENT.ns.rp

local ALL_13_VOICES = {
  "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual",
  "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}

local DUNGEON_RAID_ZONES = {
  "ragefire", "wailing", "deadmines", "shadowfang", "blackfathom", "stockade", "gnomeregan",
  "razorfenkraul", "razorfendowns", "uldaman", "zulfarrak", "maraudon", "sunkentemple", "diremaul",
  "scarlet", "stratholme", "scholomance", "blackrock", "moltencore", "dragonlair", "trolltemple",
  "ahnqiraj", "naxxramas", "karazhan_crypts", "cavernsoftime", "dungeon",
}

-- Comprehensive Classic dungeon/raid end-boss names & specific boss-fight mechanic spoilers.
-- None of these belong in whole-dungeon "battle" (Onward) pools!
local BOSS_SPOILER_PATTERNS = {
  -- Shadowfang Keep
  { "arugal", "arugal" }, { "silverlaine", "silverlaine" }, { "fenrus", "fenrus" }, { "godfrey", "godfrey" },
  -- Ragefire Chasm
  { "taragaman", "taragaman" }, { "jergosh", "jergosh" }, { "bazzalan", "bazzalan" }, { "oggleflint", "oggleflint" },
  -- Wailing Caverns
  { "mutanus", "mutanus" }, { "naralex", "naralex" }, { "anacondra", "anacondra" }, { "cobrahn", "cobrahn" },
  { "pythas", "pythas" }, { "serpentis", "serpentis" },
  -- Deadmines
  { "vancleef", "vancleef" }, { "mr%.%s*smite", "mr. smite" }, { "greenskin", "greenskin" },
  { "juggernaut", "juggernaut" }, { "gangplank", "gangplank" }, { "sneed", "sneed" }, { "gilnid", "gilnid" },
  -- Blackfathom Deeps
  { "aku'mai", "aku'mai" }, { "akumai", "akumai" }, { "kelris", "kelris" }, { "gelihast", "gelihast" },
  -- Stockade
  { "bazil", "bazil thredd" }, { "thredd", "bazil thredd" }, { "targorr", "targorr" }, { "deepfury", "kam deepfury" },
  -- Gnomeregan
  { "thermaplugg", "thermaplugg" }, { "crowd pummeler", "crowd pummeler" }, { "mekgineer", "mekgineer" },
  -- Razorfen Kraul / Downs
  { "charlga", "charlga" }, { "razorflank", "razorflank" }, { "amnennar", "amnennar" }, { "coldbringer", "coldbringer" },
  { "mordresh", "mordresh" }, { "tuten'kash", "tuten'kash" }, { "bone mound", "bone mound" },
  -- Uldaman
  { "archaedas", "archaedas" }, { "ironaya", "ironaya" }, { "grimlok", "grimlok" },
  -- Zul'Farrak
  { "gahz'rilla", "gahz'rilla" }, { "gahzrilla", "gahzrilla" }, { "ukorz", "ukorz" }, { "sandscalp", "sandscalp" },
  { "zum'rah", "zum'rah" }, { "knock%-up", "knock-up" }, { "knockup", "knockup" },
  -- Maraudon
  { "theradras", "theradras" }, { "celebras", "celebras" }, { "rotgrip", "rotgrip" }, { "landslide", "landslide" },
  { "dust field", "dust field" }, { "boulders", "boulders" },
  -- Sunken Temple
  { "eranikus", "eranikus" }, { "jammal'an", "jammal'an" }, { "jammalan", "jammalan" },
  { "avatar of hakkar", "avatar of hakkar" }, { "hakkar", "hakkar" }, { "sleep cast", "sleep cast" },
  { "light the.*statues", "statue puzzle" },
  -- Dire Maul
  { "immol'thar", "immol'thar" }, { "immolthar", "immolthar" }, { "cho'rush", "cho'rush" }, { "chorush", "cho'rush" },
  { "king gordok", "king gordok" }, { "alzzin", "alzzin" }, { "tendris", "tendris" }, { "tortheldrin", "tortheldrin" },
  { "eyes of immol", "eyes of immol'thar" }, { "eye spawn", "eye spawn" }, { "tribute run", "tribute run" },
  -- Scarlet Monastery
  { "whitemane", "whitemane" }, { "mograine", "mograine" }, { "herod", "herod" }, { "doan", "doan" }, { "vishas", "vishas" },
  -- Stratholme
  { "rivendare", "rivendare" }, { "balnazzar", "balnazzar" }, { "timmy", "timmy" }, { "ramstein", "ramstein" },
  -- Scholomance
  { "gandling", "gandling" }, { "frostwhisper", "ras frostwhisper" }, { "rattlegore", "rattlegore" },
  -- Blackrock
  { "thaurissan", "thaurissan" }, { "drakkisath", "drakkisath" }, { "rend blackhand", "rend blackhand" },
  -- Molten Core
  { "ragnaros", "ragnaros" }, { "majordomo", "majordomo" }, { "executus", "executus" }, { "firelord", "firelord" },
  { "geddon", "baron geddon" }, { "garr", "garr" }, { "shazzrah", "shazzrah" }, { "lucifron", "lucifron" },
  { "magmadar", "magmadar" }, { "sulfuron", "sulfuron" }, { "golemagg", "golemagg" },
  { "sons of flame", "sons of flame" }, { "submerge", "submerge" }, { "living bomb", "living bomb" },
  -- Onyxia / BWL
  { "onyxia", "onyxia" }, { "nefarian", "nefarian" }, { "vaelastrasz", "vaelastrasz" }, { "chromaggus", "chromaggus" },
  { "razorgore", "razorgore" }, { "broodlord", "broodlord" }, { "deep breath", "deep breath" },
  { "shadow flame", "shadow flame" }, { "class call", "class call" },
  -- Zul'Gurub
  { "jindo", "jin'do" }, { "jin'do", "jin'do" }, { "mandokir", "mandokir" }, { "thekal", "thekal" },
  { "arlokk", "arlokk" }, { "venoxis", "venoxis" }, { "jeklik", "jeklik" }, { "mar'li", "mar'li" },
  -- Ahn'Qiraj
  { "c'thun", "c'thun" }, { "cthun", "cthun" }, { "ossirian", "ossirian" }, { "huhuran", "huhuran" },
  { "twin emperors", "twin emperors" }, { "ouro", "ouro" }, { "eye beam", "eye beam" }, { "dark glare", "dark glare" },
  -- Naxxramas
  { "kel'thuzad", "kel'thuzad" }, { "kelthuzad", "kelthuzad" }, { "sapphiron", "sapphiron" },
  { "patchwerk", "patchwerk" }, { "loatheb", "loatheb" }, { "heigan", "heigan" },
  { "four horsemen", "four horsemen" }, { "thaddius", "thaddius" }, { "maexxna", "maexxna" },
  { "frost blast", "frost blast" }, { "safety dance", "safety dance" },
  -- General boss-fight tactical spoilers
  { "teleport", "teleport mechanic" }, { "use the pillars", "pillar mechanic" },
  { "pillars when", "pillar mechanic" }, { "line of sight on .*teleport", "teleport los mechanic" },
  { "final boss", "final boss" }, { "end boss", "end boss" },
}

-- Boss-pull tactical orders that shouldn't appear even in dungeon social/ease/cheer lines
local TACTIC_ORDER_PATTERNS = {
  { "line of sight on .*teleport", "teleport los tactic" },
  { "use the pillars when", "pillar tactic" },
  { "interrupt.*arugal", "arugal interrupt tactic" },
  { "spread out for theradras", "theradras spread tactic" },
  { "watch gahz'rilla", "gahz'rilla tactic" },
  { "drop the eyes of immol", "immol'thar eye tactic" },
  { "watch the sleep cast", "eranikus sleep tactic" },
}

local function findMatch(text, patterns)
  local low = text:lower()
  for _, p in ipairs(patterns) do
    if low:find(p[1]) then return p[2] end
  end
  return nil
end

-- ================================================================ PART 1 ==
-- Every dungeon & raid whole-zone battle pool across all 13 voices has ZERO boss spoilers,
-- and passes indoor-safety, weapon-agnosticism, and Undead pulse checks.
do
  local violations = {}
  local eqTests = {
    { label = "daggers", eq = { kind = "dagger", held = { dagger = true }, dual = true, bothHands = false, noWeapon = false } },
    { label = "staff", eq = { kind = "staff", held = { staff = true }, dual = false, bothHands = true, noWeapon = false } },
    { label = "unarmed", eq = { kind = "unarmed", held = {}, dual = false, bothHands = false, noWeapon = false } },
    { label = "cat", eq = { kind = "unarmed", held = {}, dual = false, bothHands = false, shifted = true, form = "cat", noWeapon = true } },
  }

  for _, zKey in ipairs(DUNGEON_RAID_ZONES) do
    local byGroup = ZL.LINES[zKey]
    check(type(byGroup) == "table", "ZL.LINES." .. zKey .. " exists")
    local battle = byGroup.battle
    check(type(battle) == "table", "ZL.LINES." .. zKey .. ".battle exists")

    for _, vKey in ipairs(ALL_13_VOICES) do
      local list = battle[vKey]
      check(type(list) == "table" and #list >= 1, "ZL." .. zKey .. ".battle." .. vKey .. " must exist with >= 1 line")
      for i, e in ipairs(list) do
        local loc = "ZL." .. zKey .. ".battle." .. vKey .. "[" .. i .. "]"
        local text = e[2]
        local hit = findMatch(text, BOSS_SPOILER_PATTERNS)
        if hit then
          violations[#violations + 1] = loc .. " BOSS_SPOILER(" .. hit .. "): " .. text
        end
        if not R.isIndoorSafe(text) then
          violations[#violations + 1] = loc .. " NOT_INDOOR_SAFE: " .. text
        end
        if R.isLivingOnlyLine(text) then
          violations[#violations + 1] = loc .. " LIVING_ONLY(undead clash): " .. text
        end
        for _, eqCase in ipairs(eqTests) do
          if not Smart.fitsWeaponAndForm({ kind = e[1], text = text, anim = e[3] }, eqCase.eq) then
            violations[#violations + 1] = loc .. " WEAPON_CLASH(" .. eqCase.label .. "): " .. text
          end
        end
      end
    end

    -- Also check social/ease/cheer for boss-pull tactical instructions
    for _, grp in ipairs({ "social", "ease", "cheer" }) do
      local byVoice = byGroup[grp]
      if type(byVoice) == "table" then
        for vKey, list in pairs(byVoice) do
          for i, e in ipairs(list) do
            local hit = findMatch(e[2], TACTIC_ORDER_PATTERNS)
            if hit then
              violations[#violations + 1] = "ZL." .. zKey .. "." .. grp .. "." .. vKey .. "[" .. i .. "] TACTIC_ORDER(" .. hit .. "): " .. e[2]
            end
          end
        end
      end
    end
  end

  check(#violations == 0, "Found " .. #violations .. " dungeon/raid zone line violation(s):\n" .. table.concat(violations, "\n"))
end

-- ================================================================ PART 2 ==
-- Mid-dungeon subzone battle pools (e.g. sm_cathedral courtyard) stay grounded in the current room/wing
-- and do not jump ahead to end-boss mechanics.
do
  local MID_DUNGEON_SUBZONES = {
    "sm_cathedral", "sm_armory", "sm_library", "sm_graveyard",
    "strat_live", "strat_ud", "scholo_reliquary",
    "brd_guzzler", "brd_arena", "brd_lyceum", "ubrs_rookery",
    "dm_east", "dm_west", "dm_north", "dm_cove", "mara_falls",
  }
  local subViolations = {}
  for _, szKey in ipairs(MID_DUNGEON_SUBZONES) do
    local battle = SZ.LINES[szKey] and SZ.LINES[szKey].battle
    check(type(battle) == "table", "SZ.LINES." .. szKey .. ".battle exists")
    for vKey, list in pairs(battle) do
      for i, e in ipairs(list) do
        local loc = "SZ." .. szKey .. ".battle." .. vKey .. "[" .. i .. "]"
        local text = e[2]
        local hit = findMatch(text, BOSS_SPOILER_PATTERNS)
        if hit then
          subViolations[#subViolations + 1] = loc .. " BOSS_SPOILER(" .. hit .. "): " .. text
        end
        if not R.isIndoorSafe(text) then
          subViolations[#subViolations + 1] = loc .. " NOT_INDOOR_SAFE: " .. text
        end
      end
    end
  end
  check(#subViolations == 0, "Found " .. #subViolations .. " mid-dungeon subzone battle violation(s):\n" .. table.concat(subViolations, "\n"))
end

-- ================================================================ PART 3 ==
-- SZ.GENERIC_SUBZONE.battle across all 13 voices is indoor-safe, weapon-agnostic, and Undead-safe.
do
  local genViolations = {}
  local catEq = { kind = "unarmed", held = {}, dual = false, bothHands = false, shifted = true, form = "cat", noWeapon = true }
  for _, vKey in ipairs(ALL_13_VOICES) do
    local list = SZ.GENERIC_SUBZONE.battle and SZ.GENERIC_SUBZONE.battle[vKey]
    check(type(list) == "table" and #list >= 2, "SZ.GENERIC_SUBZONE.battle." .. vKey .. " has >= 2 lines")
    for i, e in ipairs(list) do
      local loc = "SZ.GENERIC_SUBZONE.battle." .. vKey .. "[" .. i .. "]"
      local expanded = R.withTarget(e[2], nil, nil, { zone = "Shadowfang Keep", subZone = "Dining Hall", inInstance = true })
      if not R.isIndoorSafe(expanded) then
        genViolations[#genViolations + 1] = loc .. " NOT_INDOOR_SAFE: " .. expanded
      end
      if R.isLivingOnlyLine(expanded) then
        genViolations[#genViolations + 1] = loc .. " LIVING_ONLY: " .. expanded
      end
      if not Smart.fitsWeaponAndForm({ kind = e[1], text = expanded, anim = e[3] }, catEq) then
        genViolations[#genViolations + 1] = loc .. " WEAPON_CLASH(cat): " .. expanded
      end
    end
  end
  check(#genViolations == 0, "Found " .. #genViolations .. " SZ.GENERIC_SUBZONE.battle violation(s):\n" .. table.concat(genViolations, "\n"))
end

-- ================================================================ PART 4 ==
-- End-to-end Director scenario: Seraphine Mortaine (Undead Cunning Rogue with daggers)
-- pressing Onward midway through Shadowfang Keep (with and without an unlisted room subZone).
do
  local origReal = S_CLIENT.env.GetRealZoneText
  local origZone = S_CLIENT.env.GetZoneText
  local origSub = S_CLIENT.env.GetSubZoneText
  local origMini = S_CLIENT.env.GetMinimapZoneText
  local origEq = Smart.equipment

  Smart.equipment = function()
    return { kind = "dagger", held = { dagger = true }, dual = true, hasShield = false, hasOffhand = false,
      isTwoHand = false, bothHands = false, shifted = false, noWeapon = false, label = "Dagger + Dagger" }
  end

  S_CLIENT.env.GetRealZoneText = function() return "Shadowfang Keep" end
  S_CLIENT.env.GetZoneText = function() return "Shadowfang Keep" end
  S_CLIENT.env.GetSubZoneText = function() return "Dining Hall" end
  S_CLIENT.env.GetMinimapZoneText = function() return "Dining Hall" end
  S_CLIENT.inInstance, S_CLIENT.instanceType, S_CLIENT.resting = true, "party", false
  rp.setVoice("cunning")

  -- 4A: With a real unlisted room name ("Dining Hall"), Onward should fire Dining Hall lines fairly alongside SFK lines!
  local diningHits = 0
  local sfkHits = 0
  for i = 1, 120 do
    local before = #(S_CLIENT.said or {})
    check(slash(S_CLIENT, "/rp onward"), "SFK Dining Hall /rp onward #" .. i .. " succeeds")
    local out = sent(S_CLIENT, before)
    check(#out == 1, "1 message per Onward press, got " .. #out)
    local line = out[1]
    local hit = findMatch(line, BOSS_SPOILER_PATTERNS)
    check(not hit, "SFK Dining Hall Onward #" .. i .. " leaked boss spoiler (" .. tostring(hit) .. "): " .. line)
    check(R.isIndoorSafe(line), "SFK Dining Hall Onward #" .. i .. " not indoor safe: " .. line)
    check(not R.isLivingOnlyLine(line), "SFK Dining Hall Onward #" .. i .. " undead clash: " .. line)
    check(not line:find("[{}]"), "SFK Dining Hall Onward #" .. i .. " raw brace leak: " .. line)
    if line:find("Dining Hall", 1, true) then diningHits = diningHits + 1 end
    if line:find("Shadowfang", 1, true) then sfkHits = sfkHits + 1 end
  end
  check(diningHits >= 18 and diningHits <= 70,
    "SFK Dining Hall Onward should give generic {subzone} a clean, fair share (18..70/120), got " .. diningHits .. "/120")
  check(sfkHits >= 12,
    "SFK Dining Hall Onward should still include Shadowfang Keep zone lines (>=12/120), got " .. sfkHits .. "/120")

  -- 4B: Deterministic check: in an instance on onward with an unlisted subZone, low roll can pick generic subzone
  -- and mid roll can pick zone (not starved behind ZONE_CHANCE!).
  local sfkDiningInfo = rp.locationInfo()
  check(sfkDiningInfo.key == "shadowfang" and sfkDiningInfo.subKey == nil and SZ.subZoneName(sfkDiningInfo) == "Dining Hall",
    "SFK Dining Hall classifies as key=shadowfang, subKey=nil, subZoneName='Dining Hall'")
  local onwardSit = R.find(rp.all(), "onward")
  local whoC = rp.who()
  local sawGenericDet, sawZoneDet = false, false
  for step = 0, 9 do
    local rVal = step * 0.1 + 0.05
    local pick = R.next({}, whoC, onwardSit, function() return rVal end, nil, nil, nil, nil, nil, nil, nil, sfkDiningInfo)
    if pick and (pick.text:find("{subzone}", 1, true) or pick.text:find("{Subzone}", 1, true)) then sawGenericDet = true end
    if pick and pick.text:find("Shadowfang", 1, true) then sawZoneDet = true end
  end
  check(sawGenericDet and sawZoneDet, "SFK Dining Hall Onward covers both generic {subzone} and Shadowfang zone cleanly")

  -- 4C: When subZone == zone ("Shadowfang Keep"), genericSubName is nil, zero boss spoilers!
  S_CLIENT.env.GetSubZoneText = function() return "Shadowfang Keep" end
  S_CLIENT.env.GetMinimapZoneText = function() return "Shadowfang Keep" end
  for i = 1, 60 do
    local before = #(S_CLIENT.said or {})
    check(slash(S_CLIENT, "/rp onward"), "SFK main /rp onward #" .. i .. " succeeds")
    local out = sent(S_CLIENT, before)
    check(#out == 1, "1 message per Onward press")
    local line = out[1]
    local hit = findMatch(line, BOSS_SPOILER_PATTERNS)
    check(not hit, "SFK main Onward #" .. i .. " leaked boss spoiler (" .. tostring(hit) .. "): " .. line)
    check(R.isIndoorSafe(line), "SFK main Onward #" .. i .. " not indoor safe: " .. line)
    check(not R.isLivingOnlyLine(line), "SFK main Onward #" .. i .. " undead clash: " .. line)
  end

  -- 4D: Smart Context S.gate blocks boss-fight tactical spoilers when sit == "onward" or kind == "delve" (not targeting a boss!)
  local sfkCtxOnward = {
    kind = "instance", sit = "onward", sheltered = true, roofless = false, town = false, battleground = false,
    grouped = true, hour = 14, eq = Smart.equipment(),
    loc = { zone = "Shadowfang Keep", subZone = "Dining Hall", key = "shadowfang", inInstance = true },
  }
  local sfkCtxDelve = {
    kind = "friend", sit = "onward", sheltered = true, roofless = false, town = false, battleground = false,
    grouped = true, hour = 14, eq = Smart.equipment(),
    target = { name = "Vexa", player = true, hostile = false, grouped = true },
    loc = { zone = "Shadowfang Keep", subZone = "Dining Hall", key = "shadowfang", inInstance = true },
  }
  local badBossLine = { kind = "say", text = "Use the pillars when Arugal teleports in Shadowfang Keep, friend! Focus adds fast and cut off every bolt!" }
  local goodMomentLine = { kind = "say", text = "Keep eyes on the next archway in Shadowfang Keep, friend - watch the corners and cut off any stray casters before they pull another room!" }
  check(Smart.gate(badBossLine, sfkCtxOnward, whoC) ~= nil, "Smart.gate must reject end-boss mechanic line during onward in dungeon")
  check(Smart.gate(badBossLine, sfkCtxDelve, whoC) ~= nil, "Smart.gate must reject end-boss mechanic line during dungeon delve when not targeting a boss")
  check(Smart.gate(goodMomentLine, sfkCtxOnward, whoC) == nil, "Smart.gate allows present-moment onward line in dungeon: " .. tostring(Smart.gate(goodMomentLine, sfkCtxOnward, whoC)))

  S_CLIENT.env.GetRealZoneText = origReal
  S_CLIENT.env.GetZoneText = origZone
  S_CLIENT.env.GetSubZoneText = origSub
  S_CLIENT.env.GetMinimapZoneText = origMini
  Smart.equipment = origEq
  S_CLIENT.inInstance, S_CLIENT.instanceType, S_CLIENT.resting = false, "none", false
end

-- ================================================================ PART 5 ==
-- Fix A: Laugh must NEVER pull dungeon-clear / zone cheer lines!
do
  check(R.ZONE_KIND.laugh == nil, "R.ZONE_KIND.laugh must be nil (Laugh reacts to something funny, never zone-clear cheers)")
  check(R.SUBZONE_KIND.laugh == nil, "R.SUBZONE_KIND.laugh must be nil (Laugh never pulls subzone cheer lines)")

  local origReal = S_CLIENT.env.GetRealZoneText
  local origZone = S_CLIENT.env.GetZoneText
  local origSub = S_CLIENT.env.GetSubZoneText
  local origMini = S_CLIENT.env.GetMinimapZoneText

  S_CLIENT.env.GetRealZoneText = function() return "Shadowfang Keep" end
  S_CLIENT.env.GetZoneText = function() return "Shadowfang Keep" end
  S_CLIENT.env.GetSubZoneText = function() return "Dining Hall" end
  S_CLIENT.env.GetMinimapZoneText = function() return "Dining Hall" end
  S_CLIENT.inInstance, S_CLIENT.instanceType, S_CLIENT.resting = true, "party", false
  rp.setVoice("cunning")

  local whoC = rp.who()
  local sfkCheerPool = {}
  for _, l in ipairs(V.zoneLines(whoC, "shadowfang", "cheer")) do
    sfkCheerPool[l.text] = true
    local _, speech = R.split(l)
    if speech then sfkCheerPool[speech] = true end
  end

  -- Test both untargeted and targeting a friendly party member
  for i = 1, 60 do
    if i % 2 == 0 then
      S_CLIENT.targetName, S_CLIENT.targetHostile, S_CLIENT.targetIsPlayer = "Vexa", false, true
    else
      S_CLIENT.targetName, S_CLIENT.targetHostile, S_CLIENT.targetIsPlayer = nil, nil, nil
    end
    local before = #(S_CLIENT.said or {})
    check(slash(S_CLIENT, "/rp laugh"), "SFK /rp laugh #" .. i .. " succeeds")
    local out = sent(S_CLIENT, before)
    check(#out == 1, "SFK /rp laugh sends 1 message")
    local body = out[1]:gsub("^%u+:%s*", "")
    check(not sfkCheerPool[body], "SFK /rp laugh #" .. i .. " must NEVER fire a Shadowfang zone cheer line: " .. body)
    check(not body:find("Shadowfang", 1, true), "SFK /rp laugh #" .. i .. " must NOT mention Shadowfang dungeon clear: " .. body)
    check(not body:find("Dining Hall", 1, true), "SFK /rp laugh #" .. i .. " must NOT pull generic subzone cheer: " .. body)
  end

  S_CLIENT.targetName, S_CLIENT.targetHostile, S_CLIENT.targetIsPlayer = nil, nil, nil
  S_CLIENT.env.GetRealZoneText = origReal
  S_CLIENT.env.GetZoneText = origZone
  S_CLIENT.env.GetSubZoneText = origSub
  S_CLIENT.env.GetMinimapZoneText = origMini
  S_CLIENT.inInstance, S_CLIENT.instanceType, S_CLIENT.resting = false, "none", false
end

-- ================================================================ PART 6 ==
-- Fix B: Cheers across all 13 voices is celebratory & versatile (Hurray/Hurrah/Huzzah,
-- "Cheers, we did it!", "Cheers, good luck!") rather than mostly tavern mug/glass toasts,
-- and stays 100% indoor-safe, weapon-safe, and Undead-safe.
do
  local catEq = { kind = "unarmed", held = {}, dual = false, bothHands = false, shifted = true, form = "cat", noWeapon = true }
  local DRINK_PATTERNS = { "%f[%a]mug%f[%A]", "%f[%a]mugs%f[%A]", "%f[%a]tankard%f[%A]", "%f[%a]goblet%f[%A]",
    "%f[%a]chalice%f[%A]", "%f[%a]glass%f[%A]", "%f[%a]cup%f[%A]", "%f[%a]cups%f[%A]", "%f[%a]flask%f[%A]",
    "%f[%a]canteen%f[%A]", "%f[%a]barrel%f[%A]", "%f[%a]drinks?%f[%A]", "%f[%a]vintage%f[%A]", "%f[%a]pour%f[%A]",
    "%f[%a]bottoms up%f[%A]", "%f[%a]tavern%f[%A]", "%f[%a]innkeeper%f[%A]" }

  local function hasDrinkProp(text)
    local low = text:lower()
    for _, pat in ipairs(DRINK_PATTERNS) do
      if low:find(pat) then return true end
    end
    return false
  end

  local violations = {}
  for _, vKey in ipairs(ALL_13_VOICES) do
    local pool = V.LINES[vKey] and V.LINES[vKey].cheers
    check(type(pool) == "table" and #pool >= 12 and #pool <= 16, vKey .. ".cheers must have 12-16 lines")
    local hurrayCount, weDidItCount, goodLuckCount, drinkCount = 0, 0, 0, 0
    for i, e in ipairs(pool) do
      local loc = "V.LINES." .. vKey .. ".cheers[" .. i .. "]"
      local text = e[2]
      local low = text:lower()
      if low:find("hurray", 1, true) or low:find("hurrah", 1, true) or low:find("huzzah", 1, true) then
        hurrayCount = hurrayCount + 1
      end
      if low:find("we did it", 1, true) or low:find("pulled it off", 1, true) or low:find("cheers to us", 1, true) then
        weDidItCount = weDidItCount + 1
      end
      if low:find("good luck", 1, true) or low:find("best of luck", 1, true) or low:find("luck out there", 1, true) or low:find("fair fortune", 1, true) or low:find("luck on", 1, true) or low:find("luck to", 1, true) then
        goodLuckCount = goodLuckCount + 1
      end
      if hasDrinkProp(text) then
        drinkCount = drinkCount + 1
      end
      if not R.isIndoorSafe(text) then
        violations[#violations + 1] = loc .. " NOT_INDOOR_SAFE: " .. text
      end
      if R.isLivingOnlyLine(text) then
        violations[#violations + 1] = loc .. " LIVING_ONLY: " .. text
      end
      if not Smart.fitsWeaponAndForm({ kind = e[1], text = text, anim = e[3] }, catEq) then
        violations[#violations + 1] = loc .. " WEAPON_CLASH: " .. text
      end
    end
    if hurrayCount < 2 then
      violations[#violations + 1] = vKey .. ".cheers needs >= 2 Hurray/Hurrah/Huzzah lines, got " .. hurrayCount
    end
    if weDidItCount < 2 then
      violations[#violations + 1] = vKey .. ".cheers needs >= 2 'we did it' / 'pulled it off' / 'cheers to us' lines, got " .. weDidItCount
    end
    if goodLuckCount < 2 then
      violations[#violations + 1] = vKey .. ".cheers needs >= 2 'good luck' / well-wishing lines, got " .. goodLuckCount
    end
    if drinkCount > 3 then
      violations[#violations + 1] = vKey .. ".cheers has too many mug/glass/drink lines (" .. drinkCount .. " > 3)"
    end
  end
  check(#violations == 0, "Found " .. #violations .. " Cheers violation(s):\n" .. table.concat(violations, "\n"))
end

check(#S_CLIENT.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(S_CLIENT) == 0, "zero taint: " .. table.concat(FakeGame.tainted(S_CLIENT), "; "))
