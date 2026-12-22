-- FantasyForce Spec-Flavored Remaining Talk RP Lines (RpSpecTalkLines.lua) audit test (run by kos.test.ts).
-- Covers all 9 classes x 3 specs (27 specs) x 7 expressive Talk situations
-- (thanks, yw, sorry, laugh, wish, welcome, recruit) x 7 RP voices = 1,323 unique hand-crafted lines.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do
  SOURCES[i] = { name = name, src = ADDON_SOURCES[i] }
end

local now = 1793000000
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

local function mk(name, class, race)
  local c = FakeGame.newClient({
    name = name or "Zuljin Talk",
    class = class or "MAGE",
    race = race or { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "honorable" } },
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = name or "Zuljin Talk", class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  })
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function loadTalkModule(c, targetNs)
  local fn, err = loadfile("addon/FantasyForce/RpSpecTalkLines.lua", "t", c.env)
  assert(fn, "Failed to load RpSpecTalkLines.lua: " .. tostring(err))
  fn("FantasyForce", targetNs == nil and c.ns or targetNs)
  return fn
end

-- ------------------------------------------- 1. Additive merge & safety --
local C = mk("Zuljin Talk", "MAGE", { "Troll", "Troll" })
local V, A, R = C.ns.RpVoices, C.ns.Accent, C.ns.RpLines
check(V and A and R, "RpVoices, Accent, and RpLines loaded")

local SL = C.ns.RpSpecLines
check(type(SL) == "table" and type(SL.SPEC_LINES) == "table", "Pre-existing ns.RpSpecLines.SPEC_LINES loaded")

-- Snapshot pre-existing world situations before loading RpSpecTalkLines.lua
local WORLD_SITS = { "hello", "bye", "fight", "victory", "taunt", "group", "rest", "grats", "death" }
local snapWorld = {
  mageFrost = {},
  warriorArms = {},
  druidResto = {},
}
for _, s in ipairs(WORLD_SITS) do
  snapWorld.mageFrost[s] = SL.SPEC_LINES.MAGE.frost[s]
  snapWorld.warriorArms[s] = SL.SPEC_LINES.WARRIOR.arms[s]
  snapWorld.druidResto[s] = SL.SPEC_LINES.DRUID.restoration[s]
  check(type(snapWorld.mageFrost[s]) == "table", "Pre-existing MAGE.frost." .. s)
  check(type(snapWorld.warriorArms[s]) == "table", "Pre-existing WARRIOR.arms." .. s)
  check(type(snapWorld.druidResto[s]) == "table", "Pre-existing DRUID.restoration." .. s)
end

local sentinel = { custom = { hello = { jovial = { { "say", "Sentinel." } } } } }
SL.SPEC_LINES._SENTINEL = sentinel

local talkChunk = loadTalkModule(C)

-- Nil & non-table ns safety
local okNil, errNil = pcall(talkChunk, "FantasyForce", nil)
check(okNil, "RpSpecTalkLines.lua guards against nil ns: " .. tostring(errNil))
local okStr, errStr = pcall(talkChunk, "FantasyForce", "not-a-table")
check(okStr, "RpSpecTalkLines.lua guards against non-table ns: " .. tostring(errStr))

-- Pre-existing world situations & sentinel preserved untouched
check(SL.SPEC_LINES._SENTINEL == sentinel, "RpSpecTalkLines preserves sibling sentinel class")
SL.SPEC_LINES._SENTINEL = nil
for _, s in ipairs(WORLD_SITS) do
  check(SL.SPEC_LINES.MAGE.frost[s] == snapWorld.mageFrost[s], "Preserved MAGE.frost." .. s)
  check(SL.SPEC_LINES.WARRIOR.arms[s] == snapWorld.warriorArms[s], "Preserved WARRIOR.arms." .. s)
  check(SL.SPEC_LINES.DRUID.restoration[s] == snapWorld.druidResto[s], "Preserved DRUID.restoration." .. s)
end

-- Standalone load on empty ns (load-order independence) & idempotence on reload
do
  local freshNs = {}
  talkChunk("FantasyForce", freshNs)
  check(type(freshNs.RpSpecLines) == "table" and type(freshNs.RpSpecLines.SPEC_LINES) == "table",
    "Standalone load initializes ns.RpSpecLines.SPEC_LINES")
  check(type(freshNs.RpSpecLines.SPEC_LINES.MAGE.fire.sorry.jovial) == "table",
    "Standalone load populates MAGE.fire.sorry.jovial")
  check(#freshNs.RpSpecLines.SPEC_LINES.MAGE.fire.sorry.jovial == 1,
    "Standalone load has 1 line per slot")
  talkChunk("FantasyForce", freshNs)
  check(#freshNs.RpSpecLines.SPEC_LINES.MAGE.fire.sorry.jovial == 1,
    "Reloading RpSpecTalkLines.lua is idempotent")
end

-- ------------------------------------------- 2. V.lines & hybrid specs --
local TALK_SITS = { "thanks", "yw", "sorry", "laugh", "wish", "welcome", "recruit" }
local TARGETED_SITS = { thanks = true, yw = true, welcome = true }

local function specTalkTexts(cls, spec, sitKey, who)
  local out = {}
  local list = SL.SPEC_LINES[cls] and SL.SPEC_LINES[cls][spec] and SL.SPEC_LINES[cls][spec][sitKey]
    and SL.SPEC_LINES[cls][spec][sitKey][who.voice]
  for _, e in ipairs(list or {}) do
    out[V.make(e[2], who.race, who.strength, who.raceName)] = true
  end
  return out
end

local function countHits(lines, set)
  local n = 0
  for _, l in ipairs(lines) do if set[l.text] then n = n + 1 end end
  return n
end

-- Test primary, hybrid (spec + spec2), unspec'd, zero sibling leak, and flair tagging across all 7 Talk situations
local HYBRID_TESTS = {
  { cls = "MAGE",    s1 = "arcane",  s2 = "fire",        s3 = "frost",       race = "troll",  voice = "honorable" },
  { cls = "WARRIOR", s1 = "arms",    s2 = "protection",  s3 = "fury",        race = "orc",    voice = "boisterous" },
  { cls = "DRUID",   s1 = "balance", s2 = "restoration", s3 = "feral",       race = "tauren", voice = "spiritual" },
  { cls = "ROGUE",   s1 = "subtlety", s2 = "assassination", s3 = "combat",   race = "undead", voice = "cunning" },
}

for _, ht in ipairs(HYBRID_TESTS) do
  local baseWho = { voice = ht.voice, race = ht.race, strength = "light", class = ht.cls }
  local pureWho = { voice = ht.voice, race = ht.race, strength = "light", class = ht.cls, spec = ht.s1 }
  local hybWho  = { voice = ht.voice, race = ht.race, strength = "light", class = ht.cls, spec = ht.s1, spec2 = ht.s2 }
  local flrWho  = { voice = ht.voice, race = ht.race, strength = "light", class = ht.cls, spec = ht.s1, flair = true }

  for _, sitKey in ipairs(TALK_SITS) do
    local set1 = specTalkTexts(ht.cls, ht.s1, sitKey, baseWho)
    local set2 = specTalkTexts(ht.cls, ht.s2, sitKey, baseWho)
    local set3 = specTalkTexts(ht.cls, ht.s3, sitKey, baseWho)

    local unspec = V.lines(sitKey, baseWho)
    check(countHits(unspec, set1) == 0 and countHits(unspec, set2) == 0 and countHits(unspec, set3) == 0,
      ht.cls .. " unspec'd has zero spec talk lines on " .. sitKey)

    local pure = V.lines(sitKey, pureWho)
    check(countHits(pure, set1) == 1, ht.cls .. "." .. ht.s1 .. " picks up 1 spec line on " .. sitKey)
    check(countHits(pure, set2) == 0 and countHits(pure, set3) == 0,
      ht.cls .. "." .. ht.s1 .. " leaks zero sibling spec lines on " .. sitKey)
    check(#pure == #unspec + 1, ht.cls .. "." .. ht.s1 .. " adds exactly +1 line on " .. sitKey)

    local hybrid = V.lines(sitKey, hybWho)
    check(countHits(hybrid, set1) == 1 and countHits(hybrid, set2) == 1,
      ht.cls .. " hybrid " .. ht.s1 .. "+" .. ht.s2 .. " picks up both spec lines on " .. sitKey)
    check(countHits(hybrid, set3) == 0,
      ht.cls .. " hybrid leaks zero 3rd spec lines on " .. sitKey)
    check(#hybrid == #unspec + 2,
      ht.cls .. " hybrid adds exactly +2 lines on " .. sitKey)

    local tagged = 0
    for _, l in ipairs(V.lines(sitKey, flrWho)) do
      if set1[l.text] and l.flair == true then tagged = tagged + 1 end
    end
    check(tagged == 1, ht.cls .. "." .. ht.s1 .. " tags flair=true when who.flair is set on " .. sitKey)
  end
end

-- Verify targeted vs untargeted shuffle bag routing via R.next
do
  local db = {}
  local who = { voice = "cunning", race = "undead", strength = "light", class = "ROGUE", spec = "subtlety" }
  local function drawnIncludesSpec(sitKey, targetName)
    local lines = V.lines(sitKey, who)
    local specSet = specTalkTexts("ROGUE", "subtlety", sitKey, who)
    local sit = { key = sitKey, lines = lines }
    local seen = false
    for i = 1, #lines * 2 do
      local picked = R.next(db, who, sit, function(n) return ((i - 1) % n) + 1 end, targetName)
      if picked and specSet[picked.text] then seen = true break end
    end
    return seen
  end

  check(drawnIncludesSpec("thanks", "Thrall"), "thanks spec line fires in targeted bag")
  check(drawnIncludesSpec("yw", "Thrall"), "yw spec line fires in targeted bag")
  check(drawnIncludesSpec("welcome", "Thrall"), "welcome spec line fires in targeted bag")
  check(drawnIncludesSpec("sorry", nil), "sorry spec line fires in untargeted bag")
  check(drawnIncludesSpec("laugh", nil), "laugh spec line fires in untargeted bag")
  check(drawnIncludesSpec("wish", nil), "wish spec line fires in untargeted bag")
  check(drawnIncludesSpec("recruit", nil), "recruit spec line fires in untargeted bag")
end

-- ------------------------------------------- 3. Full 1,323-line audit --
local ALL_CLASSES = {
  { class = "MAGE",    specs = { "arcane", "fire", "frost" } },
  { class = "PRIEST",  specs = { "discipline", "holy", "shadow" } },
  { class = "WARLOCK", specs = { "affliction", "demonology", "destruction" } },
  { class = "WARRIOR", specs = { "arms", "fury", "protection" } },
  { class = "PALADIN", specs = { "holy", "protection", "retribution" } },
  { class = "ROGUE",   specs = { "assassination", "combat", "subtlety" } },
  { class = "DRUID",   specs = { "balance", "feral", "restoration" } },
  { class = "SHAMAN",  specs = { "elemental", "enhancement", "restoration" } },
  { class = "HUNTER",  specs = { "beastmastery", "marksmanship", "survival" } },
}

local VOICES = {
  "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual",
  "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}
local VOICE_SET = {}
for _, v in ipairs(VOICES) do VOICE_SET[v] = true end

local ALLOWED_ANIMS = {
  thanks  = { BOW = true, SALUTE = true },
  yw      = {},
  sorry   = {},
  laugh   = { LAUGH = true, CHUCKLE = true },
  wish    = { CHEER = true },
  welcome = { BOW = true, SALUTE = true, CHEER = true },
  recruit = {},
}

local VALID_GAME_ANIM = {}
for _, a in ipairs(R.ANIMS) do VALID_GAME_ANIM[a:upper()] = true end

local RACES = {
  { key = "troll",    name = "Troll" },
  { key = "orc",      name = "Orc" },
  { key = "tauren",   name = "Tauren" },
  { key = "undead",   name = "Undead" },
  { key = "skyborne", name = "Skyborne" },
  { key = "plain",    name = "Human" },
}

local GENDERED_WORDS = {
  he = true, she = true, him = true, her = true, his = true, hers = true,
  himself = true, herself = true,
  lad = true, lass = true, lads = true, lasses = true,
  brother = true, sister = true, brothers = true, sisters = true,
  brotherhood = true, sisterhood = true,
  boy = true, girl = true, boys = true, girls = true,
  man = true, woman = true, men = true, women = true,
  guy = true, gal = true, sir = true, madam = true,
}

-- Collect existing RpVoiceLines texts to make sure none of our 1,323 spec talk lines duplicate base voice lines
local existingVoiceLines = {}
for _, sits in pairs(V.LINES) do
  if type(sits) == "table" then
    for _, list in pairs(sits) do
      if type(list) == "table" then
        for _, entry in ipairs(list) do
          if type(entry) == "table" and type(entry[2]) == "string" then
            existingVoiceLines[entry[2]] = true
          end
        end
      end
    end
  end
end

local QUOTE = '"'
local globalSeen = {}
local totalLines = 0
local totalSay, totalEmote = 0, 0
local maxExpandedLen = 0
local maxOutgoingLen = 0

for _, clsInfo in ipairs(ALL_CLASSES) do
  local clsName = clsInfo.class
  local clsTbl = SL.SPEC_LINES[clsName]
  check(type(clsTbl) == "table", "Missing SL.SPEC_LINES." .. clsName)

  for _, specKey in ipairs(clsInfo.specs) do
    local specTbl = clsTbl[specKey]
    check(type(specTbl) == "table", "Missing " .. clsName .. "." .. specKey)

    local specCount, specSay, specEmote = 0, 0, 0

    for _, sitKey in ipairs(TALK_SITS) do
      local sitTbl = specTbl[sitKey]
      check(type(sitTbl) == "table", "Missing " .. clsName .. "." .. specKey .. "." .. sitKey)

      local vCount = 0
      for k in pairs(sitTbl) do
        check(VOICE_SET[k], "Unexpected voice '" .. tostring(k) .. "' in " .. clsName .. "." .. specKey .. "." .. sitKey)
        vCount = vCount + 1
      end
      check(vCount == 13, clsName .. "." .. specKey .. "." .. sitKey .. ": expected 13 voices, got " .. vCount)

      for _, voiceKey in ipairs(VOICES) do
        local list = sitTbl[voiceKey]
        local ctx = clsName .. "." .. specKey .. "." .. sitKey .. "." .. voiceKey
        check(type(list) == "table", ctx .. ": missing voice list")
        check(#list == 1, ctx .. ": expected exactly 1 line, got " .. tostring(#list))

        local entry = list[1]
        check(type(entry) == "table", ctx .. ": entry must be a table")
        local kind, text, anim = entry[1], entry[2], entry[3]
        check(entry[4] == nil, ctx .. ": unexpected 4th field")
        check(kind == "say" or kind == "emote", ctx .. ": kind must be 'say' or 'emote', got " .. tostring(kind))
        check(type(text) == "string" and #text > 0, ctx .. ": text must be non-empty string")
        check(not text:find("^%s") and not text:find("%s$"), ctx .. ": leading or trailing whitespace")

        if kind == "say" then
          specSay = specSay + 1
          totalSay = totalSay + 1
        else
          specEmote = specEmote + 1
          totalEmote = totalEmote + 1
        end

        -- 1. Pure 7-bit printable ASCII (0x20..0x7E)
        for i = 1, #text do
          local b = string.byte(text, i)
          check(b >= 0x20 and b <= 0x7E, ctx .. ": non-ASCII byte " .. tostring(b) .. " in: " .. text)
        end

        -- 2. Strictly gender-neutral
        for word in text:lower():gmatch("%a+") do
          check(not GENDERED_WORDS[word], ctx .. ": gendered word '" .. word .. "' in: " .. text)
        end

        -- 3. Emote formatting sanity
        if kind == "emote" then
          check(text:find("^[a-z]") ~= nil, ctx .. ": emote must start lowercase: " .. text)
          local qCount = select(2, text:gsub(QUOTE, ""))
          check(qCount == 0 or (qCount == 2 and text:sub(-1) == QUOTE),
            ctx .. ": emote must have 0 quotes or 1 trailing quoted speech: " .. text)
        end

        -- 4. Targeted (%t) vs untargeted convention
        local hasTarget = text:find("%%t") ~= nil
        if TARGETED_SITS[sitKey] then
          check(hasTarget, ctx .. ": targeted situation '" .. sitKey .. "' must contain %t: " .. text)
        else
          check(not hasTarget, ctx .. ": untargeted situation '" .. sitKey .. "' must not contain %t: " .. text)
        end

        -- 5. Contextual DoEmote only (zero banned talk emotes from R.TALK_ANIMS)
        if anim ~= nil then
          check(type(anim) == "string" and anim == anim:upper(), ctx .. ": anim must be uppercase string")
          check(not R.TALK_ANIMS[anim], ctx .. ": banned talk anim '" .. anim .. "'")
          check(VALID_GAME_ANIM[anim], ctx .. ": unknown game anim '" .. anim .. "'")
          check(ALLOWED_ANIMS[sitKey][anim] == true, ctx .. ": anim '" .. anim .. "' not allowed on '" .. sitKey .. "'")
        end

        -- 6. Zero duplicate lines across all 1,323 entries and base RpVoiceLines
        check(not globalSeen[text], ctx .. ": duplicate line (" .. tostring(globalSeen[text]) .. "): " .. text)
        check(not existingVoiceLines[text], ctx .. ": duplicates base RpVoiceLines entry: " .. text)
        globalSeen[text] = ctx

        -- 7. Token resolution, thick racial accent expansion <= 253B, and single-send <= 255B R.outgoing
        for _, rInfo in ipairs(RACES) do
          local where = ctx .. " [" .. rInfo.key .. ":thick]"
          local filled = V.fill(text, rInfo.key, rInfo.name)
          check(not filled:find("[{}]"), where .. ": unresolved token in: " .. filled)

          if rInfo.key ~= "plain" then
            local rawThick = A.convert(filled, rInfo.key, "thick", { noTags = true })
            check(#rawThick <= 253, where .. ": raw thick " .. #rawThick .. "B > 253B: " .. rawThick)
          end

          local madeText = V.make(text, rInfo.key, "thick", rInfo.name)
          check(type(madeText) == "string" and #madeText > 0, where .. ": empty V.make output")
          check(not madeText:find("[{}]"), where .. ": unresolved token after V.make: " .. madeText)
          for i = 1, #madeText do
            local b = string.byte(madeText, i)
            check(b >= 0x20 and b <= 0x7E, where .. ": non-ASCII after V.make (" .. b .. "): " .. madeText)
          end
          check(#madeText <= 253, where .. ": V.make thick " .. #madeText .. "B > 253B: " .. madeText)
          if #madeText > maxExpandedLen then maxExpandedLen = #madeText end

          local normLine = R.norm({ kind, madeText, anim })
          check(normLine ~= nil, where .. ": R.norm failed")
          check(R.problem(normLine) == nil, where .. ": R.problem failed: " .. tostring(R.problem(normLine)))

          for _, chat in ipairs({ "SAY", "PARTY", "GUILD" }) do
            local out = R.outgoing(normLine, chat)
            check(#out >= 1 and #out <= 2, where .. " (" .. chat .. "): expected 1..2 sends, got " .. tostring(#out))
            for _, m in ipairs(out) do
              check(#m.text <= R.CHAT_LIMIT, where .. " (" .. chat .. "): outgoing > 255B (" .. #m.text .. "B)")
              if #m.text > maxOutgoingLen then maxOutgoingLen = #m.text end
            end
            local outOne = R.outgoing(normLine, chat, false, true)
            check(#outOne >= 1 and #outOne <= 2 and #outOne[1].text <= R.CHAT_LIMIT and (not outOne[2] or #outOne[2].text <= R.CHAT_LIMIT),
              where .. " (" .. chat .. "): single-send <= 255B")

            if hasTarget then
              local withName = R.norm({ kind, R.withTarget(madeText, "Bloodscream"), anim })
              local outNamed = R.outgoing(withName, chat)
              check(#outNamed >= 1 and #outNamed <= 2, where .. " (" .. chat .. " named): expected 1..2 sends, got " .. tostring(#outNamed))
              for _, m in ipairs(outNamed) do
                check(#m.text <= R.CHAT_LIMIT,
                  where .. " (" .. chat .. " named): outgoing > 255B (" .. #m.text .. "B): " .. m.text)
              end
              local outNamedOne = R.outgoing(withName, chat, false, true)
              check(#outNamedOne >= 1 and #outNamedOne <= 2 and #outNamedOne[1].text <= R.CHAT_LIMIT and (not outNamedOne[2] or #outNamedOne[2].text <= R.CHAT_LIMIT),
                where .. " (" .. chat .. " named): single-send <= 255B")
            end
          end
        end

        specCount = specCount + 1
        totalLines = totalLines + 1
      end
    end

    check(specCount == 91, clsName .. "." .. specKey .. ": expected 91 Talk lines (7 sits x 13 voices), got " .. specCount)
    check(specSay >= 20 and specEmote >= 8,
      clsName .. "." .. specKey .. ": expected healthy mix of say & emote (" .. specSay .. " say, " .. specEmote .. " emote)")
  end
end

check(totalLines == 2457, "Expected exactly 2,457 unique Talk lines (27 specs x 7 sits x 13 voices), got " .. totalLines)
check(totalSay > 0 and totalEmote > 0, "Expected both say and emote lines globally")
check(maxExpandedLen <= 253, "Max thick-accent expanded length must be <= 253B, got " .. maxExpandedLen)
check(maxOutgoingLen <= 255, "Max outgoing length must be <= 255B, got " .. maxOutgoingLen)
