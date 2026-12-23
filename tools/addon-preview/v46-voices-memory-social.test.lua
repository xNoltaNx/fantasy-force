-- FantasyForce Build 46 Workstream V4: 6 New Voices across Memory, Context Signals & Social Modules.
-- Exhaustively audits explorer, refined, eccentric, zealous, grizzled, and humble across:
--   1. RpMemory.lua         (6 boss tiers + 3 place tiers)
--   2. RpContextSignals.lua (all 17 signal pools across 6 context signals)
--   3. RpTargetGuild.lua    (ally_guild / same_guild praise, cheer, farewell + rival_guild taunt)
--   4. RpRollReact.lua      (all 7 roll outcomes + SELF_TRAGIC)
--   5. RpChaseLoot.lua      (CL.LINES.boss & CL.LINES.wish)
--   6. RpGroupListen.lua    (teammate_wish, boss_for_ally, first_timer, quest_helper)
-- Checks completeness, global uniqueness, pure 7-bit ASCII (lines + full sources), gender-neutrality,
-- valid R.ANIMS, indoor-safety, zero fake weather, post-accent hyperlink/name/guild preservation,
-- <= 253B / <= 255B across 6 races x light/thick x 4 chat channels, runtime voice pickup, and zero taint.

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

local ITEMS = {
  [13937] = { name = "Headmaster's Charge", quality = 4, icon = 135156 },
  [11923] = { name = "The Hammer of Grace", quality = 3, icon = 133041 },
  [19019] = { name = "Thunderfury, Blessed Blade of the Windseeker", quality = 5, icon = 135358 },
  [99999] = { name = "The Good Little Boss Killing Thing of Your Friend", quality = 4, icon = 135349 },
}

local Z = FakeGame.newClient({
  name = "Zuljin Ashtusk",
  class = "MAGE",
  race = { "Troll", "Troll" },
  faction = "Horde",
  guild = "Fantasy Force",
  level = 60,
  sources = SOURCES,
  db = {},
  charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
  items = ITEMS,
  hardware = true,
  bindingsXml = BINDINGS_XML,
  time = function() return now end,
  now = function() return now end,
  after = after,
  roster = function()
    return { { name = "Zuljin Ashtusk", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
  end,
})
Z.fire("PLAYER_LOGIN")
Z.fire("GUILD_ROSTER_UPDATE")
run(30)

local V  = Z.ns.RpVoices
local R  = Z.ns.RpLines
local RL = Z.ns.RpRaceLines
local CL_CTX = Z.ns.RpContextLines
local EL = Z.ns.RpEnemyLore
local ZL = Z.ns.RpZoneLines
local M  = Z.ns.RpMemory
local CS = Z.ns.RpContextSignals
local TG = Z.ns.RpTargetGuild
local RR = Z.ns.RpRollReact
local CL = Z.ns.RpChaseLoot
local GL = Z.ns.RpGroupListen

local NEW_VOICES = { "explorer", "refined", "eccentric", "zealous", "grizzled", "humble" }
local OLD_VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
local STRENGTHS = { "light", "thick" }
local CHANNELS = { "SAY", "PARTY", "RAID", "GUILD" }

local ANIM_OK = {}
for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
local BAD_TALK_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
local BAD_CHASE_ANIM = { TALK = true, TALKEX = true, TALKQ = true, THANK = true, APPLAUD = true, CONGRATULATE = true, SHY = true, BEG = true, CRY = true }

local GENDERED = {
  "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
  "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
  "[Mm]an", "[Ww]oman", "[Mm]en", "[Ww]omen",
  "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
  "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
  "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
  "[Gg]uy", "[Gg]uys", "[Gg]al", "[Gg]als",
  "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
}
local FAKE_WEATHER = {
  "%f[%a]rain%f[%A]", "%f[%a]raining%f[%A]", "%f[%a]rainy%f[%A]",
  "%f[%a]downpour%f[%A]", "%f[%a]drizzle%f[%A]", "%f[%a]snowing%f[%A]",
  "%f[%a]snowfall%f[%A]", "%f[%a]thunderstorm%f[%A]", "%f[%a]hail%f[%A]",
}
local QUOTE = '"'

local function hasBrokenEscape(s)
  if type(s) ~= "string" then return true end
  local hOpens = select(2, s:gsub("|H", ""))
  local hPipes = select(2, s:gsub("|h", ""))
  if hOpens * 2 ~= hPipes then return true end
  local cOpens = select(2, s:gsub("|c%x%x%x%x%x%x%x%x", ""))
  local rCloses = select(2, s:gsub("|r", ""))
  if cOpens ~= rCloses then return true end
  if s:sub(-1) == "|" then return true end
  local stripped = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", "")
  if stripped:find("|", 1, true) then return true end
  return false
end

local function checkAscii(loc, s)
  for b = 1, #s do
    local code = string.byte(s, b)
    check(code >= 32 and code <= 126, loc .. ": pure 7-bit printable ASCII only (byte " .. code .. "): " .. s)
  end
end

local function checkGenderNeutral(loc, s)
  local padded = " " .. s .. " "
  for _, pat in ipairs(GENDERED) do
    check(not padded:find("[^%a']" .. pat .. "[^%a']"), loc .. ": gender-neutral violation (" .. pat .. "): " .. s)
  end
end

local function checkNoFakeWeather(loc, s)
  local low = string.lower(s)
  for _, pat in ipairs(FAKE_WEATHER) do
    check(not low:find(pat), loc .. ": fake weather word (" .. pat .. "): " .. s)
  end
end

local function checkEmoteAndAnim(loc, kind, text, anim, badAnims)
  check(kind == "say" or kind == "emote", loc .. ": kind must be say or emote")
  check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
  if kind == "emote" then
    check(text:match("^%l"), loc .. ": emote starts lowercase: " .. text)
    local q = select(2, text:gsub(QUOTE, ""))
    check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), loc .. ": valid emote quotes: " .. text)
  end
  if anim ~= nil then
    check(type(anim) == "string" and anim ~= "" and anim == anim:upper(), loc .. ": uppercase anim: " .. tostring(anim))
    check(ANIM_OK[anim], loc .. ": valid R.ANIMS token: " .. tostring(anim))
    check(not (badAnims or BAD_TALK_ANIM)[anim], loc .. ": disallowed anim: " .. tostring(anim))
  end
end

-- ================================================================ PART 0 ==
-- Pre-seed global line set with all existing 7-voice & core pools so zero duplicates exist anywhere.
local globalSeen = {}
local function recordExistingList(prefix, list)
  if type(list) ~= "table" then return end
  for i, e in ipairs(list) do
    if type(e) == "table" and type(e[2]) == "string" then
      globalSeen[e[2]] = prefix .. "[" .. i .. "]"
    end
  end
end

for vKey, sits in pairs(V.LINES or {}) do
  for sKey, list in pairs(sits) do recordExistingList("V." .. vKey .. "." .. sKey, list) end
end
for scope, sits in pairs(RL and RL.RACE_LINES or {}) do
  for sKey, races in pairs(sits) do
    if type(races) == "table" then
      for rKey, voices in pairs(races) do
        if type(voices) == "table" then
          for vKey, list in pairs(voices) do recordExistingList("RL." .. scope .. "." .. sKey .. "." .. rKey .. "." .. vKey, list) end
        end
      end
    end
  end
end
if CL_CTX then
  for tier, byKind in pairs(CL_CTX.LEVEL_LINES or {}) do
    for kind, byVoice in pairs(byKind) do
      for voice, list in pairs(byVoice) do recordExistingList("CL.LEVEL." .. tier .. "." .. kind .. "." .. voice, list) end
    end
  end
  for kind, byVoice in pairs(CL_CTX.VENDOR_LINES or {}) do
    for voice, list in pairs(byVoice) do recordExistingList("CL.VENDOR." .. kind .. "." .. voice, list) end
  end
  for bucket, byKind in pairs(CL_CTX.TITLE_LINES or {}) do
    for kind, byVoice in pairs(byKind) do
      for voice, list in pairs(byVoice) do recordExistingList("CL.TITLE." .. bucket .. "." .. kind .. "." .. voice, list) end
    end
  end
end
if EL then
  for bKey, byVoice in pairs(EL.BOSSES or {}) do
    for voice, list in pairs(byVoice) do recordExistingList("EL." .. bKey .. "." .. voice, list) end
  end
end
if ZL then
  for zKey, byGrp in pairs(ZL.LINES or {}) do
    for grp, byVoice in pairs(byGrp) do
      for voice, list in pairs(byVoice) do recordExistingList("ZL." .. zKey .. "." .. grp .. "." .. voice, list) end
    end
  end
end
for tier, byVoice in pairs(M.BOSS_LORE or {}) do
  for _, v in ipairs(OLD_VOICES) do recordExistingList("M.BOSS." .. tier .. "." .. v, byVoice[v]) end
end
for tier, byVoice in pairs(M.PLACE_LORE or {}) do
  for _, v in ipairs(OLD_VOICES) do recordExistingList("M.PLACE." .. tier .. "." .. v, byVoice[v]) end
end
for sig, byVoice in pairs(CS.LINES or {}) do
  for _, v in ipairs(OLD_VOICES) do recordExistingList("CS." .. sig .. "." .. v, byVoice[v]) end
end
for rel, bySub in pairs(TG.LINES or {}) do
  for sub, byVoice in pairs(bySub) do
    for _, v in ipairs(OLD_VOICES) do recordExistingList("TG." .. rel .. "." .. sub .. "." .. v, byVoice[v]) end
  end
end
for _, v in ipairs(OLD_VOICES) do
  for outcome, list in pairs(RR.LINES[v] or {}) do recordExistingList("RR." .. v .. "." .. outcome, list) end
  recordExistingList("RR.SELF_TRAGIC." .. v, RR.SELF_TRAGIC[v])
end
for _, poolName in ipairs({ "boss", "wish" }) do
  for _, v in ipairs(OLD_VOICES) do recordExistingList("CL." .. poolName .. "." .. v, CL.LINES[poolName][v]) end
end
for cat, byVoice in pairs(GL.LINES or {}) do
  for _, v in ipairs(OLD_VOICES) do recordExistingList("GL." .. cat .. "." .. v, byVoice[v]) end
end

local newSeen = {}
local function recordNew(loc, text)
  check(not newSeen[text], loc .. ": duplicate new line (also in " .. tostring(newSeen[text]) .. "): " .. text)
  check(not globalSeen[text], loc .. ": collides with existing line (" .. tostring(globalSeen[text]) .. "): " .. text)
  newSeen[text] = loc
end

local counts = { memory = 0, signals = 0, targetGuild = 0, rollReact = 0, chaseLoot = 0, groupListen = 0 }

-- ================================================================ PART 1 ==
-- RpMemory.lua (6 boss tiers + 3 place tiers x 6 new voices)
do
  local VALID_TOKENS = { spec = true, school = true, zone = true, faction = true, guild = true }
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  local TARGET18 = "High Inquisitor Sr"
  local ZONE28 = "The Temple of Atal'Hakkar Jr"
  local CTX = { faction = "Hydraxian Waterlords", guild = "Fantasy Force" }

  local function auditMem(loc, e, isBoss)
    counts.memory = counts.memory + 1
    local kind, text, anim = e[1], e[2], e[3]
    checkEmoteAndAnim(loc, kind, text, anim)
    recordNew(loc, text)
    checkAscii(loc, text)
    checkGenderNeutral(loc, text)
    check(not R.isOutdoorLine(text), loc .. ": must be indoor-safe: " .. text)
    for tok in text:gmatch("{(%a+)}") do
      check(VALID_TOKENS[tok:lower()], loc .. ": unknown token {" .. tok .. "}: " .. text)
    end
    if isBoss then
      check(text:find("%%t") ~= nil, loc .. ": BOSS_LORE must contain %t: " .. text)
    else
      check(text:find("%%t") == nil, loc .. ": PLACE_LORE must not contain %t: " .. text)
      check(text:lower():find("{zone}", 1, true) ~= nil, loc .. ": PLACE_LORE must contain {zone}: " .. text)
    end
    for _, race in ipairs(RACES) do
      for _, strg in ipairs(STRENGTHS) do
        local shaped = V.make(text, race, strg, "Human")
        local expanded = R.withTarget(shaped, TARGET18, nil, ZONE28, CTX)
        check(not expanded:find("[{}]"), loc .. " (" .. race .. "/" .. strg .. "): unresolved token: " .. expanded)
        checkAscii(loc .. " (" .. race .. "/" .. strg .. ")", expanded)
        check(#expanded <= R.LIMIT, loc .. " (" .. race .. "/" .. strg .. "): <= 253B (" .. #expanded .. "): " .. expanded)
        local lineObj = { kind = kind, text = expanded, anim = anim }
        check(R.problem(lineObj) == nil, loc .. ": R.problem failed: " .. tostring(R.problem(lineObj)))
        for _, ch in ipairs(CHANNELS) do
          local out = R.outgoing(lineObj, ch, false, false)
          check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT), loc .. " (" .. ch .. "): 1-2 msgs & <= 255B")
        end
      end
    end
  end

  for _, tier in ipairs({ "veteran", "grudge", "blooded", "folk_lore", "scholar", "unproven" }) do
    for _, v in ipairs(NEW_VOICES) do
      local list = M.BOSS_LORE[tier][v]
      check(type(list) == "table" and #list >= 2, "M.BOSS_LORE." .. tier .. "." .. v .. " needs >= 2 lines")
      for i, e in ipairs(list) do auditMem("M.BOSS_LORE." .. tier .. "." .. v .. "[" .. i .. "]", e, true) end
      local built = M.bossLoreLines({ voice = v, race = "plain", strength = "light" }, tier)
      check(#built == #list and built[1].text == V.make(list[1][2], "plain", "light"),
        "M.bossLoreLines resolves " .. v .. " directly (no jovial fallback)")
    end
  end
  for _, tier in ipairs({ "veteran", "blooded", "unproven" }) do
    for _, v in ipairs(NEW_VOICES) do
      local list = M.PLACE_LORE[tier][v]
      check(type(list) == "table" and #list >= 2, "M.PLACE_LORE." .. tier .. "." .. v .. " needs >= 2 lines")
      for i, e in ipairs(list) do auditMem("M.PLACE_LORE." .. tier .. "." .. v .. "[" .. i .. "]", e, false) end
      local built = M.placeLoreLines({ voice = v, race = "plain", strength = "light" }, tier)
      check(#built == #list and built[1].text == V.make(list[1][2], "plain", "light"),
        "M.placeLoreLines resolves " .. v .. " directly (no jovial fallback)")
    end
  end
  check(counts.memory == 108, "RpMemory added exactly 108 new lines, got " .. counts.memory)
end

-- ================================================================ PART 2 ==
-- RpContextSignals.lua (all 17 signal pools x 6 new voices)
do
  local VALID_TOKENS = { spec = true, school = true, zone = true, faction = true, guild = true }
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  local INDOOR_SIGNALS = {
    just_resurrected = true, clutch_victory = true, clutch_allgood = true, clutch_rest = true,
    healer_mana = true, durability = true, rep_pride = true, climate_late_dungeon = true,
    group_guild = true, group_pug = true,
  }
  local ALL_SIGNALS = {
    "just_resurrected", "clutch_victory", "clutch_allgood", "clutch_rest",
    "healer_mana", "durability", "rep_pride",
    "time_dawn", "time_midday", "time_dusk", "time_night",
    "climate_late_dungeon", "climate_snow_night", "climate_desert_midday", "climate_eerie_night",
    "group_guild", "group_pug",
  }
  local TARGET18 = "High Inquisitor Sr"
  local ZONE28 = "The Temple of Atal'Hakkar Jr"
  local CTX = { faction = "Hydraxian Waterlords", guild = "Fantasy Force" }

  for _, sig in ipairs(ALL_SIGNALS) do
    for _, v in ipairs(NEW_VOICES) do
      local list = CS.LINES[sig][v]
      local minN = (sig == "just_resurrected") and 4 or 2
      check(type(list) == "table" and #list >= minN, "CS.LINES." .. sig .. "." .. v .. " needs >= " .. minN .. " lines")
      local targetedCount, untargetedCount = 0, 0
      for i, e in ipairs(list) do
        counts.signals = counts.signals + 1
        local loc = "CS.LINES." .. sig .. "." .. v .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        checkEmoteAndAnim(loc, kind, text, anim)
        recordNew(loc, text)
        checkAscii(loc, text)
        checkGenderNeutral(loc, text)
        checkNoFakeWeather(loc, text)
        if INDOOR_SIGNALS[sig] then
          check(not R.isOutdoorLine(text), loc .. ": indoor signal must not use outdoor words: " .. text)
        end
        for tok in text:gmatch("{(%a+)}") do
          check(VALID_TOKENS[tok:lower()], loc .. ": unknown token {" .. tok .. "}: " .. text)
        end
        if sig == "just_resurrected" then
          if text:find("%%t") then targetedCount = targetedCount + 1 else untargetedCount = untargetedCount + 1 end
        else
          check(text:find("%%t") == nil, loc .. ": signal must not contain %t: " .. text)
        end
        if sig == "rep_pride" then
          check(text:lower():find("{faction}", 1, true) ~= nil, loc .. ": rep_pride must contain {faction}: " .. text)
        elseif sig == "group_guild" then
          check(text:lower():find("{guild}", 1, true) ~= nil, loc .. ": group_guild must contain {guild}: " .. text)
        elseif sig:sub(1, 8) == "climate_" then
          check(text:lower():find("{zone}", 1, true) ~= nil, loc .. ": climate signal must contain {zone}: " .. text)
        end
        for _, race in ipairs(RACES) do
          for _, strg in ipairs(STRENGTHS) do
            local shaped = V.make(text, race, strg, "Human")
            local expanded = R.withTarget(shaped, TARGET18, nil, ZONE28, CTX)
            check(not expanded:find("[{}]"), loc .. " (" .. race .. "/" .. strg .. "): unresolved token: " .. expanded)
            checkAscii(loc .. " (" .. race .. "/" .. strg .. ")", expanded)
            check(#expanded <= R.LIMIT, loc .. " (" .. race .. "/" .. strg .. "): <= 253B (" .. #expanded .. "): " .. expanded)
            local lineObj = { kind = kind, text = expanded, anim = anim }
            check(R.problem(lineObj) == nil, loc .. ": R.problem failed: " .. tostring(R.problem(lineObj)))
            for _, ch in ipairs(CHANNELS) do
              local out = R.outgoing(lineObj, ch, false, false)
              check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT), loc .. " (" .. ch .. "): 1-2 msgs & <= 255B")
            end
          end
        end
      end
      if sig == "just_resurrected" then
        check(untargetedCount >= 2 and targetedCount >= 2,
          "CS.LINES.just_resurrected." .. v .. " needs >= 2 untargeted and >= 2 targeted lines")
      end
      local built = CS.linesFor({ voice = v, race = "plain", strength = "light" }, sig)
      check(#built == #list and built[1].text == V.make(list[1][2], "plain", "light"),
        "CS.linesFor resolves " .. v .. " directly on " .. sig)
    end
  end
  check(counts.signals == 216, "RpContextSignals added exactly 216 new lines, got " .. counts.signals)
end

-- ================================================================ PART 3 ==
-- RpTargetGuild.lua (ally_guild / same_guild praise, cheer, farewell + rival_guild taunt x 6 new voices)
do
  local inTgVoices = {}
  for _, v in ipairs(TG.VOICES or {}) do inTgVoices[v] = true end
  for _, v in ipairs(NEW_VOICES) do
    check(inTgVoices[v], "TG.VOICES includes " .. v)
  end

  local SHAPE = {
    { rel = "ally_guild",  sub = "praise",   minN = 4 },
    { rel = "ally_guild",  sub = "cheer",    minN = 3 },
    { rel = "ally_guild",  sub = "farewell", minN = 3 },
    { rel = "same_guild",  sub = "praise",   minN = 4 },
    { rel = "same_guild",  sub = "cheer",    minN = 3 },
    { rel = "same_guild",  sub = "farewell", minN = 3 },
    { rel = "rival_guild", sub = "taunt",    minN = 4 },
  }
  local TRAP_GUILD = "The Great Good Friends Guild"
  local LONG_NAME = "Thunderhorn"

  for _, sp in ipairs(SHAPE) do
    for _, v in ipairs(NEW_VOICES) do
      local list = TG.LINES[sp.rel][sp.sub][v]
      local where = "TG." .. sp.rel .. "." .. sp.sub .. "." .. v
      check(type(list) == "table" and #list >= sp.minN, where .. ": needs >= " .. sp.minN .. " lines")
      for i, e in ipairs(list) do
        counts.targetGuild = counts.targetGuild + 1
        local loc = where .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        checkEmoteAndAnim(loc, kind, text, anim)
        recordNew(loc, text)
        checkAscii(loc, text)
        checkGenderNeutral(loc, text)
        check(not R.isOutdoorLine(text), loc .. ": indoor-safe required: " .. text)
        check(text:find("%%t") ~= nil, loc .. ": must include %t: " .. text)
        check(text:find("{tguild}", 1, true) ~= nil, loc .. ": must include {tguild}: " .. text)
        check(text:find("<{tguild}>", 1, true) == nil, loc .. ": must not include <{tguild}>: " .. text)
        for _, race in ipairs(RACES) do
          for _, strg in ipairs(STRENGTHS) do
            local shaped = V.make(text, race, strg, "Human")
            check(shaped:find("{tguild}", 1, true) ~= nil, loc .. " (" .. race .. "/" .. strg .. "): {tguild} survives V.make")
            local expanded = R.withTarget(shaped, LONG_NAME, nil, nil, { guild = TRAP_GUILD })
            check(not expanded:find("[{}]"), loc .. ": unresolved token: " .. expanded)
            check(not expanded:find("%%t"), loc .. ": unresolved %t: " .. expanded)
            check(expanded:find(TRAP_GUILD, 1, true) ~= nil and expanded:find("<" .. TRAP_GUILD .. ">", 1, true) == nil,
              loc .. " (" .. race .. "/" .. strg .. "): exact guild name preserved post-accent without angle brackets: " .. expanded)
            check(expanded:find(LONG_NAME, 1, true) ~= nil, loc .. ": target name present: " .. expanded)
            checkAscii(loc .. " (" .. race .. "/" .. strg .. ")", expanded)
            check(#expanded <= R.LIMIT, loc .. " (" .. race .. "/" .. strg .. "): <= 253B (" .. #expanded .. "): " .. expanded)
            local lineObj = { kind = kind, text = shaped, anim = anim }
            check(R.problem(lineObj) == nil, loc .. ": R.problem failed: " .. tostring(R.problem(lineObj)))
            for _, ch in ipairs(CHANNELS) do
              local out = R.outgoing(lineObj, ch, false, false)
              check(#out >= 1 and #out <= 2, loc .. " (" .. ch .. "): 1-2 outgoing msgs")
              local finalMsg = R.withTarget(out[#out].text, LONG_NAME, nil, nil, { guild = TRAP_GUILD }); if out[2] then finalMsg = R.withTarget(out[1].text, LONG_NAME, nil, nil, { guild = TRAP_GUILD }) .. " " .. finalMsg end
              check(#R.withTarget(out[1].text, LONG_NAME, nil, nil, { guild = TRAP_GUILD }) <= R.CHAT_LIMIT and (not out[2] or #R.withTarget(out[2].text, LONG_NAME, nil, nil, { guild = TRAP_GUILD }) <= R.CHAT_LIMIT), loc .. " (" .. ch .. "): <= 255B (" .. #finalMsg .. ")")
              check(finalMsg:find(TRAP_GUILD, 1, true) ~= nil and finalMsg:find("<" .. TRAP_GUILD .. ">", 1, true) == nil, loc .. " (" .. ch .. "): preserves guild without angle brackets")
              check(finalMsg:find(LONG_NAME, 1, true) ~= nil, loc .. " (" .. ch .. "): preserves target")
            end
          end
        end
      end
      local built = TG.lines({ voice = v, race = "troll", strength = "thick" }, sp.rel, sp.sub, TRAP_GUILD)
      check(#built == #list and built[1].text:find(TRAP_GUILD, 1, true) ~= nil and built[1].text:find("<" .. TRAP_GUILD .. ">", 1, true) == nil,
        "TG.lines resolves " .. v .. " directly and preserves guild post-accent without angle brackets")
    end
  end
  check(counts.targetGuild == 144, "RpTargetGuild added exactly 144 new lines, got " .. counts.targetGuild)
end

-- ================================================================ PART 4 ==
-- RpRollReact.lua (all 7 outcomes + SELF_TRAGIC x 6 new voices)
do
  local VALID_TOKENS = { winner = true, runner = true, loser = true, high = true, second = true, low = true, item = true }
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  local ITEM_OUTCOMES = { close = true, clutch = true, win = true, self_win = true }
  local EPIC_LINK = Z.itemLink(19019) -- Thunderfury, Blessed Blade of the Windseeker
  local SAMPLE_INFO = {
    outcome = "close", count = 3,
    top1 = { name = "Shadowweaver", value = 99, min = 1, max = 100 },
    top2 = { name = "Thunderblade", value = 97, min = 1, max = 100 },
    lowest = { name = "Frosthammer", value = 2, min = 1, max = 100 },
    itemLink = EPIC_LINK,
  }
  local TRAP_INFO = {
    outcome = "contrast", count = 3,
    top1 = { name = "Friend", value = 99, min = 1, max = 100 },
    top2 = { name = "Great", value = 97, min = 1, max = 100 },
    lowest = { name = "Good", value = 2, min = 1, max = 100 },
    itemLink = Z.itemLink(99999),
  }

  local function auditRollLine(loc, e, outcome, isSelfTragic)
    counts.rollReact = counts.rollReact + 1
    local kind, text, anim = e[1], e[2], e[3]
    checkEmoteAndAnim(loc, kind, text, anim)
    recordNew(loc, text)
    checkAscii(loc, text)
    checkGenderNeutral(loc, text)
    check(not R.isOutdoorLine(text), loc .. ": indoor-safe required: " .. text)
    for tok in text:gmatch("{(%a+)}") do
      check(VALID_TOKENS[tok:lower()], loc .. ": unknown token {" .. tok .. "}: " .. text)
    end
    local _, speech = R.split({ kind = kind, text = text })
    local body = speech or text
    if isSelfTragic then
      check(not text:find("{loser}", 1, true), loc .. ": SELF_TRAGIC must not use {loser}")
      check(body:find("{low}", 1, true), loc .. ": SELF_TRAGIC speech must include {low}")
    elseif outcome == "tie" then
      check(body:find("{winner}", 1, true) and body:find("{runner}", 1, true) and body:find("{high}", 1, true),
        loc .. ": tie speech must include {winner}, {runner}, {high}")
    elseif outcome == "close" then
      check(body:find("{winner}", 1, true) and body:find("{runner}", 1, true) and body:find("{high}", 1, true) and body:find("{second}", 1, true),
        loc .. ": close speech must include {winner}, {runner}, {high}, {second}")
    elseif outcome == "clutch" or outcome == "win" then
      check(body:find("{winner}", 1, true) and body:find("{high}", 1, true),
        loc .. ": " .. outcome .. " speech must include {winner}, {high}")
    elseif outcome == "contrast" then
      check(body:find("{winner}", 1, true) and body:find("{high}", 1, true) and body:find("{loser}", 1, true) and body:find("{low}", 1, true),
        loc .. ": contrast speech must include {winner}, {high}, {loser}, {low}")
    elseif outcome == "self_win" then
      check(not text:find("{winner}", 1, true), loc .. ": self_win must never use {winner}")
      check(body:find("{high}", 1, true), loc .. ": self_win speech must include {high}")
    elseif outcome == "tragic" then
      check(body:find("{loser}", 1, true) and body:find("{low}", 1, true),
        loc .. ": tragic speech must include {loser}, {low}")
    end
    if text:find("{item}", 1, true) then
      check(body:find("{item}", 1, true), loc .. ": {item} must sit inside emote speech")
    end

    for _, race in ipairs(RACES) do
      for _, strg in ipairs(STRENGTHS) do
        local who = { voice = "explorer", race = race, strength = strg, class = "MAGE", raceName = "Human" }
        for _, info in ipairs({ SAMPLE_INFO, TRAP_INFO }) do
          local rendered = RR.render(e, info, who)
          check(rendered and type(rendered.text) == "string" and rendered.text ~= "", loc .. ": render failed")
          check(not rendered.text:find("[{}]"), loc .. " (" .. race .. "/" .. strg .. "): unresolved token: " .. rendered.text)
          check(#rendered.text <= R.LIMIT, loc .. " (" .. race .. "/" .. strg .. "): <= 253B (" .. #rendered.text .. "): " .. rendered.text)
          check(not hasBrokenEscape(rendered.text), loc .. ": no broken escapes: " .. rendered.text)
          if text:find("{winner}", 1, true) then
            check(rendered.text:find(info.top1.name, 1, true), loc .. ": winner name preserved post-accent")
          end
          if text:find("{runner}", 1, true) then
            check(rendered.text:find(info.top2.name, 1, true), loc .. ": runner name preserved post-accent")
          end
          if text:find("{loser}", 1, true) then
            check(rendered.text:find(info.lowest.name, 1, true), loc .. ": loser name preserved post-accent")
          end
          if text:find("{item}", 1, true) then
            check(rendered.text:find(info.itemLink, 1, true),
              loc .. " (" .. race .. "/" .. strg .. "): full clickable item link preserved: " .. rendered.text)
          end
          for _, ch in ipairs(CHANNELS) do
            local out = R.outgoing(rendered, ch, false, false)
            check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT), loc .. " (" .. ch .. "): 1-2 msgs & <= 255B")
            check(not hasBrokenEscape(out[1].text), loc .. " (" .. ch .. "): intact escapes")
          end
        end
      end
    end
  end

  for _, v in ipairs(NEW_VOICES) do
    local vPool = RR.LINES[v]
    check(type(vPool) == "table", "RR.LINES has " .. v)
    for _, outcome in ipairs(RR.OUTCOMES) do
      local list = vPool[outcome]
      check(type(list) == "table" and #list >= 3, "RR.LINES." .. v .. "." .. outcome .. " needs >= 3 lines")
      local plainN, itemN, emoteN = 0, 0, 0
      for i, e in ipairs(list) do
        auditRollLine("RR.LINES." .. v .. "." .. outcome .. "[" .. i .. "]", e, outcome, false)
        if e[2]:find("{item}", 1, true) then itemN = itemN + 1 else plainN = plainN + 1 end
        if e[1] == "emote" then emoteN = emoteN + 1 end
      end
      check(plainN >= 2 and emoteN >= 1, "RR.LINES." .. v .. "." .. outcome .. " needs >= 2 plain and >= 1 emote")
      if ITEM_OUTCOMES[outcome] then
        check(itemN >= 2, "RR.LINES." .. v .. "." .. outcome .. " needs >= 2 {item} lines")
      end
    end
    local st = RR.SELF_TRAGIC[v]
    check(type(st) == "table" and #st >= 2, "RR.SELF_TRAGIC." .. v .. " needs >= 2 lines")
    for i, e in ipairs(st) do auditRollLine("RR.SELF_TRAGIC." .. v .. "[" .. i .. "]", e, "tragic", true) end
  end
  check(counts.rollReact == 186, "RpRollReact added exactly 186 new lines, got " .. counts.rollReact)
end

-- ================================================================ PART 5 ==
-- RpChaseLoot.lua (CL.LINES.boss & CL.LINES.wish x 6 new voices)
do
  local VALID_TOKENS = { item = true, boss = true, spec = true, school = true }
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  local testItems = {
    { itemID = 13937, name = "Headmaster's Charge", link = Z.itemLink(13937), bossLabel = "Darkmaster Gandling" },
    { itemID = 19019, name = "Thunderfury, Blessed Blade of the Windseeker", link = Z.itemLink(19019), bossLabel = "Garr" },
    { itemID = 99999, name = "The Good Little Boss Killing Thing of Your Friend", link = Z.itemLink(99999), bossLabel = "High Inquisitor Whitemane Sr" },
  }

  for _, poolName in ipairs({ "boss", "wish" }) do
    for _, v in ipairs(NEW_VOICES) do
      local list = CL.LINES[poolName][v]
      local where = "CL.LINES." .. poolName .. "." .. v
      check(type(list) == "table" and #list >= 4, where .. ": needs >= 4 lines")
      local says, emotes = 0, 0
      for i, e in ipairs(list) do
        counts.chaseLoot = counts.chaseLoot + 1
        local loc = where .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        checkEmoteAndAnim(loc, kind, text, anim, BAD_CHASE_ANIM)
        recordNew(loc, text)
        checkAscii(loc, text)
        checkGenderNeutral(loc, text)
        check(not R.isOutdoorLine(text), loc .. ": indoor-safe required: " .. text)
        check(text:find("{item}", 1, true) ~= nil, loc .. ": must contain {item}: " .. text)
        check(text:find("%%t") == nil, loc .. ": must not use %t: " .. text)
        if poolName == "boss" then
          check(text:find("{boss}", 1, true) ~= nil, loc .. ": boss pool must contain {boss}: " .. text)
        end
        for tok in text:gmatch("{(%a+)}") do
          check(VALID_TOKENS[tok:lower()], loc .. ": unknown token {" .. tok .. "}: " .. text)
        end
        if kind == "say" then says = says + 1 else emotes = emotes + 1 end
        if kind == "emote" then
          local saidPart = text:match('"([^"]*)"$')
          check(saidPart and saidPart:find("{item}", 1, true), loc .. ": emote speech must contain {item}: " .. text)
        end
        for _, race in ipairs(RACES) do
          for _, strg in ipairs(STRENGTHS) do
            local who = { voice = v, race = race, strength = strg, class = "MAGE", raceName = "Human" }
            for _, itemEntry in ipairs(testItems) do
              local formatted = CL.formatLine(e, who, itemEntry, itemEntry.bossLabel)
              check(formatted and type(formatted.text) == "string", loc .. ": formatLine failed")
              check(not formatted.text:find("[{}]"), loc .. ": unfilled brace token: " .. formatted.text)
              check(#formatted.text <= R.LIMIT, loc .. " (" .. race .. "/" .. strg .. "): <= 253B (" .. #formatted.text .. "): " .. formatted.text)
              check(not hasBrokenEscape(formatted.text), loc .. ": intact escapes")
              check(formatted.text:find(itemEntry.link, 1, true) ~= nil,
                loc .. " (" .. race .. "/" .. strg .. "): raw hyperlink preserved post-accent: " .. formatted.text)
              if poolName == "boss" then
                check(formatted.text:find(itemEntry.bossLabel, 1, true) ~= nil,
                  loc .. " (" .. race .. "/" .. strg .. "): boss name preserved post-accent: " .. formatted.text)
              end
              for _, ch in ipairs(CHANNELS) do
                local out = R.outgoing(formatted, ch)
                check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT), loc .. " (" .. ch .. "): 1-2 msgs & <= 255B")
                check(not hasBrokenEscape(out[1].text), loc .. " (" .. ch .. "): intact escapes")
                check((out[1].text .. (out[2] and (" " .. out[2].text) or "")):find(itemEntry.link, 1, true) ~= nil, loc .. " (" .. ch .. "): hyperlink preserved")
              end
            end
          end
        end
      end
      check(says >= 2 and emotes >= 1, where .. ": mixes say and emote")
    end
  end
  check(counts.chaseLoot == 48, "RpChaseLoot added exactly 48 new lines, got " .. counts.chaseLoot)
end

-- ================================================================ PART 6 ==
-- RpGroupListen.lua (teammate_wish, boss_for_ally, first_timer, quest_helper x 6 new voices)
do
  local CATS = { "teammate_wish", "boss_for_ally", "first_timer", "quest_helper" }
  local hammerLink = Z.itemLink(11923)
  local trapLink = Z.itemLink(99999)

  for _, cat in ipairs(CATS) do
    for _, v in ipairs(NEW_VOICES) do
      local list = GL.LINES[cat][v]
      local where = "GL.LINES." .. cat .. "." .. v
      check(type(list) == "table" and #list >= 3, where .. ": needs >= 3 lines")
      for i, e in ipairs(list) do
        counts.groupListen = counts.groupListen + 1
        local loc = where .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        checkEmoteAndAnim(loc, kind, text, anim)
        recordNew(loc, text)
        checkAscii(loc, text)
        checkGenderNeutral(loc, text)
        check(not R.isOutdoorLine(text), loc .. ": indoor-safe required: " .. text)
        local _, said = R.split({ kind = kind, text = text })
        local body = said or text
        check(body:find("{ally}", 1, true), loc .. ": speech must contain {ally}: " .. text)
        if cat == "teammate_wish" then
          check(body:find("{item}", 1, true), loc .. ": speech must contain {item}: " .. text)
        elseif cat == "boss_for_ally" then
          check(body:find("{item}", 1, true) and body:find("%%t"), loc .. ": speech must contain {item} and %t: " .. text)
        end
        for _, race in ipairs(RACES) do
          for _, strg in ipairs(STRENGTHS) do
            local who = { voice = v, race = race, strength = strg, class = "MAGE", raceName = "Human" }
            for _, lk in ipairs({ { link = hammerLink, plain = "[The Hammer of Grace]" }, { link = trapLink, plain = "[The Good Little Boss Killing Thing of Your Friend]" } }) do
              local rendered = GL.renderLine(e, who, {
                ally = "Theodora",
                itemLink = lk.link,
                itemPlain = lk.plain,
                bossName = "Darkmaster Gandling",
                id = loc,
              })
              check(rendered and type(rendered.text) == "string", loc .. ": renderLine failed")
              check(not rendered.text:find("[{}]"), loc .. ": unfilled brace token: " .. rendered.text)
              check(not rendered.text:find("%%t"), loc .. ": unfilled %t: " .. rendered.text)
              check(rendered.text:find("Theodora", 1, true), loc .. " (" .. race .. "/" .. strg .. "): ally name preserved")
              check(#rendered.text <= R.LIMIT, loc .. " (" .. race .. "/" .. strg .. "): <= 253B (" .. #rendered.text .. "): " .. rendered.text)
              check(not hasBrokenEscape(rendered.text), loc .. ": intact escapes")
              if cat == "teammate_wish" or cat == "boss_for_ally" then
                check(rendered.text:find(lk.link, 1, true),
                  loc .. " (" .. race .. "/" .. strg .. "): hyperlink preserved post-accent: " .. rendered.text)
              end
              if cat == "boss_for_ally" then
                check(rendered.text:find("Darkmaster Gandling", 1, true), loc .. ": boss name preserved")
              end
              for _, ch in ipairs(CHANNELS) do
                local out = R.outgoing(rendered, ch, false, false)
                check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT), loc .. " (" .. ch .. "): 1-2 msgs & <= 255B")
                check(not hasBrokenEscape(out[1].text), loc .. " (" .. ch .. "): intact escapes")
              end
            end
          end
        end
      end
    end
  end
  check(counts.groupListen == 72, "RpGroupListen added exactly 72 new lines, got " .. counts.groupListen)
end

-- ================================================================ PART 7 ==
-- Runtime voice pickup simulation (simulating V1 registering the 6 new voices in RpVoices)
do
  local origVoice = V.voice
  local fakeVoices = {}
  for _, v in ipairs(NEW_VOICES) do fakeVoices[v] = { key = v, name = v } end
  V.voice = function(k) return origVoice(k) or fakeVoices[k] end

  local ok, err = pcall(function()
    local hcLink = Z.itemLink(13937)
    local hcItem = { itemID = 13937, name = "Headmaster's Charge", link = hcLink, bossKey = "gandling", zoneKey = "scholomance", bossLabel = "Darkmaster Gandling" }
    local rollInfo = {
      outcome = "close", count = 2,
      top1 = { name = "Mira", value = 94, min = 1, max = 100 },
      top2 = { name = "Kettle", value = 91, min = 1, max = 100 },
      lowest = { name = "Kettle", value = 91, min = 1, max = 100 },
      itemLink = hcLink,
    }
    GL.clear()
    GL.recordMessage("in scholo for helm!", "Elara", "PRIEST", "Scholomance", now)

    for _, v in ipairs(NEW_VOICES) do
      local who = R.who({ voice = v, race = "plain", strength = "light", class = "MAGE" })
      check(who.voice == v, "R.who accepts registered voice " .. v)

      -- RR.pick selects from v's own pool (not jovial fallback)
      local rPicked = RR.pick(rollInfo, who, {}, function() return 1 end)
      local inRR = false
      for _, e in ipairs(RR.LINES[v].close) do
        local exp = RR.render(e, rollInfo, who)
        if exp and rPicked and exp.text == rPicked.text then inRR = true break end
      end
      check(inRR, "RR.pick uses " .. v .. "'s own pool")

      -- CL.linesFor selects from v's own pool
      local clBoss = CL.linesFor(who, "boss", hcItem, "Darkmaster Gandling")
      check(#clBoss == #CL.LINES.boss[v] and clBoss[1].id:find(":" .. v .. ":", 1, true),
        "CL.linesFor(boss) uses " .. v .. "'s own pool")
      local clWish = CL.linesFor(who, "wish", hcItem)
      check(#clWish == #CL.LINES.wish[v] and clWish[1].id:find(":" .. v .. ":", 1, true),
        "CL.linesFor(wish) uses " .. v .. "'s own pool")

      -- GL.pickLine selects from v's own pool
      local glPicked = GL.pickLine("wish", "Elara", false, false, who, { now = now, force = true, zone = "Scholomance", db = {} })
      check(glPicked and glPicked.id and glPicked.id:find(":" .. v .. ":", 1, true),
        "GL.pickLine uses " .. v .. "'s own pool")
    end
    GL.clear()
  end)

  V.voice = origVoice
  check(ok, tostring(err))
end

-- ================================================================ PART 8 ==
-- Full source-level 7-bit ASCII check on all 6 modified files + zero taint / zero blocked
do
  local TARGET_FILES = {
    ["RpMemory.lua"] = true,
    ["RpContextSignals.lua"] = true,
    ["RpTargetGuild.lua"] = true,
    ["RpRollReact.lua"] = true,
    ["RpChaseLoot.lua"] = true,
    ["RpGroupListen.lua"] = true,
  }
  local checkedFiles = 0
  for i, name in ipairs(ADDON_FILES) do
    if TARGET_FILES[name] then
      checkedFiles = checkedFiles + 1
      local src = ADDON_SOURCES[i]
      for b = 1, #src do
        local c = string.byte(src, b)
        check(c == 9 or c == 10 or c == 13 or (c >= 32 and c <= 126),
          name .. " pure 7-bit ASCII only (found byte " .. c .. " at offset " .. b .. ")")
      end
    end
  end
  check(checkedFiles == 6, "checked all 6 modified Lua files for 7-bit ASCII, got " .. checkedFiles)
end

local totalNew = counts.memory + counts.signals + counts.targetGuild + counts.rollReact + counts.chaseLoot + counts.groupListen
check(totalNew == 774, "expected 774 total new hand-crafted lines across 6 modules, got " .. totalNew)
check(#(Z.blocked or {}) == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero Blizzard taint: " .. table.concat(FakeGame.tainted(Z), ", "))

print(string.format(
  "v46-voices-memory-social: all checks passed (%d new lines: memory=%d signals=%d targetGuild=%d rollReact=%d chaseLoot=%d groupListen=%d)",
  totalNew, counts.memory, counts.signals, counts.targetGuild, counts.rollReact, counts.chaseLoot, counts.groupListen
))
