-- FantasyForce Spec-Flavored Class Spell RP Lines (RpSpecSpellLines.lua) audit test (run by kos.test.ts).
-- Verifies additive merge on ns.RpSpecLines.SPEC_LINES (preserving existing world situations),
-- exact 9 classes x 3 specs x 6 spells x 7 voices = 1,134 globally unique lines matching real
-- C.LINES[cls][spellKey] entries in RpClasses.lua, targeting (%t) & Warlock summon clarity,
-- pure ASCII, gender neutrality, valid {tokens}, zero banned DoEmotes, <= 253B thick accent expansion
-- across all 5 Horde races + plain, and single-send <= 255B R.outgoing on SAY / PARTY / GUILD.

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

local function mkClient()
  local c = FakeGame.newClient({
    name = "Zuljin Spells",
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "honorable" } },
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = "Zuljin Spells", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  })
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function loadChunk(path, env)
  local fn, err = loadfile(path, "t", env)
  assert(fn, "Failed to load " .. path .. ": " .. tostring(err))
  return fn
end

-- ------------------------------------------- 1. Additive merge & nil ns guard --
local C = mkClient()
local V, A, R, RC = C.ns.RpVoices, C.ns.Accent, C.ns.RpLines, C.ns.RpClasses
check(V and A and R and RC, "RpVoices, Accent, RpLines, and RpClasses loaded")

-- Ensure sibling spec modules (Melee + Wild) are loaded too when testing preservation
if not (C.ns.RpSpecLines and C.ns.RpSpecLines.SPEC_LINES and C.ns.RpSpecLines.SPEC_LINES.WARRIOR) then
  loadChunk("addon/FantasyForce/RpSpecLinesMelee.lua", C.env)("FantasyForce", C.ns)
end
if not (C.ns.RpSpecLines and C.ns.RpSpecLines.SPEC_LINES and C.ns.RpSpecLines.SPEC_LINES.DRUID) then
  loadChunk("addon/FantasyForce/RpSpecLinesWild.lua", C.env)("FantasyForce", C.ns)
end

local SL = C.ns.RpSpecLines
check(type(SL) == "table" and type(SL.SPEC_LINES) == "table", "Pre-existing ns.RpSpecLines.SPEC_LINES present")

-- Capture pre-existing world situation table references so we prove zero overwrites
local WORLD_SITS = { "hello", "bye", "fight", "victory", "taunt", "group", "rest", "grats", "death" }
local savedWorld = {}
local ALL_CLASS_SPECS = {
  MAGE    = { "arcane", "fire", "frost" },
  WARLOCK = { "affliction", "demonology", "destruction" },
  PRIEST  = { "discipline", "holy", "shadow" },
  DRUID   = { "balance", "feral", "restoration" },
  SHAMAN  = { "elemental", "enhancement", "restoration" },
  PALADIN = { "holy", "protection", "retribution" },
  HUNTER  = { "beastmastery", "marksmanship", "survival" },
  ROGUE   = { "assassination", "combat", "subtlety" },
  WARRIOR = { "arms", "fury", "protection" },
}

for cls, specs in pairs(ALL_CLASS_SPECS) do
  savedWorld[cls] = {}
  for _, spec in ipairs(specs) do
    savedWorld[cls][spec] = {}
    local st = SL.SPEC_LINES[cls] and SL.SPEC_LINES[cls][spec]
    if type(st) == "table" then
      for _, sit in ipairs(WORLD_SITS) do
        if st[sit] ~= nil then savedWorld[cls][spec][sit] = st[sit] end
      end
    end
  end
end

-- Synthetic sentinel alongside a real class/spec
local sentinelSit = { honorable = { { "say", "Sentinel world line." } } }
SL.SPEC_LINES.MAGE.fire._SENTINEL_WORLD = sentinelSit

local spellChunk = loadChunk("addon/FantasyForce/RpSpecSpellLines.lua", C.env)

-- Nil / non-table ns safety
local okNil, errNil = pcall(spellChunk, "FantasyForce", nil)
check(okNil, "RpSpecSpellLines.lua handles nil ns safely: " .. tostring(errNil))
local okStr, errStr = pcall(spellChunk, "FantasyForce", "not-a-table")
check(okStr, "RpSpecSpellLines.lua handles non-table ns safely: " .. tostring(errStr))

-- Load onto C.ns (additive merge)
spellChunk("FantasyForce", C.ns)

check(SL.SPEC_LINES.MAGE.fire._SENTINEL_WORLD == sentinelSit,
  "RpSpecSpellLines preserves synthetic sentinel on MAGE.fire")
SL.SPEC_LINES.MAGE.fire._SENTINEL_WORLD = nil

local preservedWorldCount = 0
for cls, specs in pairs(savedWorld) do
  for spec, sits in pairs(specs) do
    for sit, ref in pairs(sits) do
      check(SL.SPEC_LINES[cls] and SL.SPEC_LINES[cls][spec] and SL.SPEC_LINES[cls][spec][sit] == ref,
        "Pre-existing world situation overwritten: " .. cls .. "." .. spec .. "." .. sit)
      preservedWorldCount = preservedWorldCount + 1
    end
  end
end
check(preservedWorldCount == 27 * 9,
  "Expected all 243 pre-existing world-situation tables preserved, got " .. tostring(preservedWorldCount))

-- Also verify standalone load into a fresh empty ns works cleanly
local freshNs = {}
spellChunk("FantasyForce", freshNs)
check(type(freshNs.RpSpecLines) == "table" and type(freshNs.RpSpecLines.SPEC_LINES) == "table",
  "Standalone load into empty ns exports ns.RpSpecLines.SPEC_LINES")

-- ------------------------------------------- 2. Exact schema & craft audit --
local EXPECTED_SPELLS = {
  MAGE = {
    specs = { "arcane", "fire", "frost" },
    spells = {
      { key = "water", targeted = false },
      { key = "food", targeted = false },
      { key = "managem", targeted = false },
      { key = "mage", targeted = false },
      { key = "slowfall", targeted = false },
      { key = "intellect", targeted = true },
    },
  },
  WARLOCK = {
    specs = { "affliction", "demonology", "destruction" },
    spells = {
      { key = "summon", targeted = true },
      { key = "healthstone", targeted = false },
      { key = "soulstone", targeted = true },
      { key = "demonarmor", targeted = false },
      { key = "steed", targeted = false },
      { key = "imp", targeted = false },
    },
  },
  PRIEST = {
    specs = { "discipline", "holy", "shadow" },
    spells = {
      { key = "fortitude", targeted = true },
      { key = "shield", targeted = true },
      { key = "resurrect", targeted = true },
      { key = "spirit", targeted = true },
      { key = "innerfire", targeted = false },
      { key = "levitate", targeted = false },
    },
  },
  DRUID = {
    specs = { "balance", "feral", "restoration" },
    spells = {
      { key = "mark", targeted = true },
      { key = "innervate", targeted = true },
      { key = "rebirth", targeted = true },
      { key = "revive", targeted = true },
      { key = "thorns", targeted = true },
      { key = "moonglade", targeted = false },
    },
  },
  SHAMAN = {
    specs = { "elemental", "enhancement", "restoration" },
    spells = {
      { key = "ancestral", targeted = true },
      { key = "ghostwolf", targeted = false },
      { key = "waterwalk", targeted = false },
      { key = "lightningshield", targeted = false },
      { key = "astral", targeted = false },
      { key = "firetotem", targeted = false },
    },
  },
  PALADIN = {
    specs = { "holy", "protection", "retribution" },
    spells = {
      { key = "redemption", targeted = true },
      { key = "kings", targeted = true },
      { key = "might", targeted = true },
      { key = "wisdom", targeted = true },
      { key = "bubble", targeted = false },
      { key = "steed", targeted = false },
    },
  },
  HUNTER = {
    specs = { "beastmastery", "marksmanship", "survival" },
    spells = {
      { key = "huntersmark", targeted = false },
      { key = "feign", targeted = false },
      { key = "callpet", targeted = false },
      { key = "hawk", targeted = false },
      { key = "cheetah", targeted = false },
      { key = "revive", targeted = false },
    },
  },
  ROGUE = {
    specs = { "assassination", "combat", "subtlety" },
    spells = {
      { key = "stealth", targeted = false },
      { key = "sap", targeted = false },
      { key = "vanish", targeted = false },
      { key = "sprint", targeted = false },
      { key = "lockpick", targeted = false },
      { key = "pickpocket", targeted = false },
    },
  },
  WARRIOR = {
    specs = { "arms", "fury", "protection" },
    spells = {
      { key = "charge", targeted = false },
      { key = "battleshout", targeted = false },
      { key = "demoshout", targeted = false },
      { key = "aggro", targeted = false },
      { key = "challenging", targeted = false },
      { key = "intimidating", targeted = false },
    },
  },
}

local CLASS_ORDER = { "MAGE", "WARLOCK", "PRIEST", "DRUID", "SHAMAN", "PALADIN", "HUNTER", "ROGUE", "WARRIOR" }
local VOICES = {
  "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual",
  "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}
local VOICE_SET = {}
for _, v in ipairs(VOICES) do VOICE_SET[v] = true end

local RACES = {
  { key = "troll",    name = "Troll" },
  { key = "orc",      name = "Orc" },
  { key = "tauren",   name = "Tauren" },
  { key = "undead",   name = "Undead" },
  { key = "skyborne", name = "Skyborne" },
  { key = "plain",    name = "Human" },
}

local VALID_TOKENS = {}
for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end

local VALID_ANIMS = {}
for _, an in ipairs(R.ANIMS) do VALID_ANIMS[an:upper()] = true end

local SUMMON_OK_ANIMS = { POINT = true, KNEEL = true, WAVE = true, BOW = true }

local GENDERED_WORDS = {
  he = true, him = true, his = true, himself = true,
  she = true, her = true, hers = true, herself = true,
  lad = true, lads = true, lass = true, lasses = true,
  brother = true, brothers = true, sister = true, sisters = true,
  boy = true, boys = true, girl = true, girls = true,
}

local QUOTE = '"'
local TARGET_SAMPLE = "Thrallgarion" -- 12-char classic player name cap

local freshSL = freshNs.RpSpecLines.SPEC_LINES
local classCount = 0
for cls in pairs(freshSL) do
  check(EXPECTED_SPELLS[cls] ~= nil, "Unexpected class in RpSpecSpellLines: " .. tostring(cls))
  classCount = classCount + 1
end
check(classCount == 9, "Expected exactly 9 classes in RpSpecSpellLines, got " .. tostring(classCount))

local totalLines = 0
local sayCount, emoteCount = 0, 0
local maxExpandedLen = 0
local globalSeen = {}

for _, cls in ipairs(CLASS_ORDER) do
  local specInfo = EXPECTED_SPELLS[cls]
  local freshCls = freshSL[cls]
  local mergedCls = SL.SPEC_LINES[cls]
  check(type(freshCls) == "table" and type(mergedCls) == "table", "Missing class table for " .. cls)

  local specCount = 0
  for _ in pairs(freshCls) do specCount = specCount + 1 end
  check(specCount == 3, cls .. ": expected 3 specs, got " .. tostring(specCount))

  for _, spec in ipairs(specInfo.specs) do
    local freshSpec = freshCls[spec]
    local mergedSpec = mergedCls[spec]
    check(type(freshSpec) == "table" and type(mergedSpec) == "table", "Missing spec " .. cls .. "." .. spec)

    local spellCount = 0
    for _ in pairs(freshSpec) do spellCount = spellCount + 1 end
    check(spellCount == 6, cls .. "." .. spec .. ": expected 6 spells, got " .. tostring(spellCount))

    for _, sp in ipairs(specInfo.spells) do
      local spellKey = sp.key
      -- Verify spellKey exists as a real class spell in RpClasses.lua
      check(type(RC.LINES[cls]) == "table" and type(RC.LINES[cls][spellKey]) == "table",
        "Spell key " .. cls .. "." .. spellKey .. " missing from RpClasses C.LINES")

      local byVoice = freshSpec[spellKey]
      check(type(byVoice) == "table", "Missing " .. cls .. "." .. spec .. "." .. spellKey)
      check(type(mergedSpec[spellKey]) == "table", "Merged table missing " .. cls .. "." .. spec .. "." .. spellKey)

      local voiceCount = 0
      for vk in pairs(byVoice) do
        check(VOICE_SET[vk], "Unexpected voice '" .. tostring(vk) .. "' in " .. cls .. "." .. spec .. "." .. spellKey)
        voiceCount = voiceCount + 1
      end
      check(voiceCount == 13, cls .. "." .. spec .. "." .. spellKey .. ": expected 13 voices, got " .. tostring(voiceCount))

      for _, voice in ipairs(VOICES) do
        local list = byVoice[voice]
        local ctx = cls .. "." .. spec .. "." .. spellKey .. "." .. voice
        check(type(list) == "table" and #list == 1, ctx .. ": expected list of exactly 1 line")

        local entry = list[1]
        check(type(entry) == "table", ctx .. ": entry must be table")
        local kind, text, anim = entry[1], entry[2], entry[3]
        check(entry[4] == nil, ctx .. ": unexpected 4th field")
        check(kind == "say" or kind == "emote", ctx .. ": kind must be 'say' or 'emote', got " .. tostring(kind))
        if kind == "say" then sayCount = sayCount + 1 else emoteCount = emoteCount + 1 end
        check(type(text) == "string" and #text > 0, ctx .. ": non-empty string text required")
        check(not text:find("^%s") and not text:find("%s$"), ctx .. ": leading or trailing whitespace: " .. text)

        -- 1. Global uniqueness across all 1,134 lines
        check(not globalSeen[text], ctx .. ": duplicate line (also at " .. tostring(globalSeen[text]) .. "): " .. text)
        globalSeen[text] = ctx

        -- 2. Pure 7-bit printable ASCII (0x20..0x7E)
        for i = 1, #text do
          local b = string.byte(text, i)
          check(b >= 0x20 and b <= 0x7E, ctx .. ": non-ASCII/control byte " .. tostring(b) .. " in: " .. text)
        end

        -- 3. Strict gender neutrality
        for w in text:lower():gmatch("%a+") do
          check(not GENDERED_WORDS[w], ctx .. ": gendered word '" .. w .. "' in: " .. text)
        end

        -- 4. Emote formatting sanity
        if kind == "emote" then
          check(text:find("^[a-z]") ~= nil, ctx .. ": emote must start lowercase: " .. text)
          local qCount = select(2, text:gsub(QUOTE, ""))
          check(qCount == 0 or (qCount == 2 and text:sub(-1) == QUOTE),
            ctx .. ": emote must have 0 quotes or 1 trailing quoted speech: " .. text)
        end

        -- 5. Valid {tokens}
        for tok in text:gmatch("{([^}]+)}") do
          check(VALID_TOKENS[tok:lower()], ctx .. ": invalid token '{" .. tok .. "}' in: " .. text)
        end

        -- 6. Exact targeting convention (%t) + Warlock summon clarity
        local tCount = select(2, text:gsub("%%t", ""))
        if sp.targeted then
          check(tCount >= 1, ctx .. ": targeted spell line must include %t: " .. text)
        else
          check(tCount == 0, ctx .. ": untargeted spell line must not include %t: " .. text)
        end
        if cls == "WARLOCK" and spellKey == "summon" then
          local _, said = R.split({ kind = kind, text = text })
          check(said and #said > 0, ctx .. ": summon line must have spoken text: " .. text)
          local lowSaid = said:lower()
          check(said:find("%%t") ~= nil, ctx .. ": summon spoken text must name %t: " .. said)
          check(lowSaid:find("summon", 1, true) ~= nil, ctx .. ": summon spoken text must mention summoning: " .. said)
          check(lowSaid:find("click", 1, true) ~= nil, ctx .. ": summon spoken text must ask group to click portal: " .. said)
          if anim ~= nil then
            check(SUMMON_OK_ANIMS[anim], ctx .. ": summon anim must be POINT/KNEEL/WAVE/BOW or nil, got " .. tostring(anim))
          end
        end

        -- 7. Contextual DoEmote audit (zero banned TALK_ANIMS, valid R.ANIMS)
        if anim ~= nil then
          check(type(anim) == "string" and anim == anim:upper(), ctx .. ": anim must be uppercase string: " .. tostring(anim))
          check(not R.TALK_ANIMS[anim], ctx .. ": banned TALK_ANIMS token '" .. anim .. "'")
          check(VALID_ANIMS[anim], ctx .. ": unknown DoEmote token '" .. anim .. "'")
        end

        -- 8. Thick accent expansion across all 5 Horde races + plain (<= 253B) & single-send R.outgoing (<= 255B)
        for _, rInfo in ipairs(RACES) do
          local where = ctx .. " [" .. rInfo.key .. ":thick]"
          local filled = V.fill(text, rInfo.key, rInfo.name)
          check(not filled:find("[{}]"), where .. ": unresolved token after V.fill: " .. filled)

          if rInfo.key ~= "plain" then
            local rawThick = A.convert(filled, rInfo.key, "thick", { noTags = true })
            check(#rawThick <= 253, where .. ": raw thick accent > 253B (" .. #rawThick .. "B): " .. rawThick)
          end

          local madeText = V.make(text, rInfo.key, "thick", rInfo.name)
          check(type(madeText) == "string" and #madeText > 0, where .. ": empty V.make output")
          check(not madeText:find("[{}]"), where .. ": unresolved token after V.make: " .. madeText)
          check(#madeText <= 253, where .. ": V.make thick > 253B (" .. #madeText .. "B): " .. madeText)
          if #madeText > maxExpandedLen then maxExpandedLen = #madeText end

          local withName = sp.targeted and R.withTarget(madeText, TARGET_SAMPLE) or madeText
          check(#withName <= 253, where .. ": expanded with 12-char %t > 253B (" .. #withName .. "B): " .. withName)

          local normLine = R.norm({ kind, withName, anim })
          check(normLine ~= nil, where .. ": R.norm failed")
          check(R.problem(normLine) == nil, where .. ": R.problem failed: " .. tostring(R.problem(normLine)))

          for _, ch in ipairs({ "SAY", "PARTY", "GUILD" }) do
            local out = R.outgoing(normLine, ch)
            check(#out >= 1 and #out <= 2, where .. " (" .. ch .. "): expected 1..2 messages, got " .. tostring(#out))
            for _, m in ipairs(out) do
              check(#m.text <= R.CHAT_LIMIT,
                where .. " (" .. ch .. "): outgoing > 255B (" .. #m.text .. "B): " .. m.text)
            end
            local outOne = R.outgoing(normLine, ch, false, true)
            check(#outOne >= 1 and #outOne <= 2 and #outOne[1].text <= R.CHAT_LIMIT and (not outOne[2] or #outOne[2].text <= R.CHAT_LIMIT),
              where .. " (" .. ch .. "): single-send <= 255B (got " .. tostring(#outOne) .. ", len " .. tostring(outOne[1] and #outOne[1].text) .. ")")
          end
        end

        totalLines = totalLines + 1
      end
    end
  end
end

check(totalLines == 2106, "Expected exactly 2,106 spec spell lines (27 specs x 6 spells x 13 voices), got " .. tostring(totalLines))
check(sayCount >= 300 and emoteCount >= 300,
  "Expected balanced mix of say/emote lines, got " .. tostring(sayCount) .. " say, " .. tostring(emoteCount) .. " emote")
check(maxExpandedLen <= 253, "Max thick-accent expanded length must be <= 253B, got " .. tostring(maxExpandedLen))
