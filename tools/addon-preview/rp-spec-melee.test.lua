-- FantasyForce Spec-Flavored RP Voice Lines: Melee & Tank Specs (RpSpecLinesMelee.lua) audit test (run by kos.test.ts).
-- Covers all 9 specs (WARRIOR: arms/fury/protection, PALADIN: holy/protection/retribution,
-- ROGUE: assassination/combat/subtlety) x 9 situations x 7 RP voices = 819 bespoke lines.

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

local function loadSpecMelee(c)
  if not (c.ns.RpSpecLines and c.ns.RpSpecLines.SPEC_LINES and c.ns.RpSpecLines.SPEC_LINES.WARRIOR) then
    local fn, err = loadfile("addon/FantasyForce/RpSpecLinesMelee.lua", "t", c.env)
    assert(fn, "Failed to load RpSpecLinesMelee.lua: " .. tostring(err))
    fn("FantasyForce", c.ns)
  end
end

local function mkClient()
  local c = FakeGame.newClient({
    name = "Krag Ironhide",
    class = "WARRIOR",
    race = { "Orc", "Orc" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "honorable" } },
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = "Krag Ironhide", class = "WARRIOR", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  })
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local c = mkClient()
local V, A, R = c.ns.RpVoices, c.ns.Accent, c.ns.RpLines
check(V and A and R, "RpVoices, Accent, and RpLines loaded")

-- Module contract: preserves any existing ns.RpSpecLines.SPEC_LINES entries (e.g., parallel spec modules).
do
  local sentinel = { fire = { hello = { jovial = { { "say", "Spark." } } } } }
  c.ns.RpSpecLines = c.ns.RpSpecLines or {}
  c.ns.RpSpecLines.SPEC_LINES = c.ns.RpSpecLines.SPEC_LINES or {}
  c.ns.RpSpecLines.SPEC_LINES._SENTINEL = sentinel

  loadSpecMelee(c)

  check(type(c.ns.RpSpecLines) == "table", "ns.RpSpecLines table exported")
  check(type(c.ns.RpSpecLines.SPEC_LINES) == "table", "ns.RpSpecLines.SPEC_LINES table exported")
  check(c.ns.RpSpecLines.SPEC_LINES._SENTINEL == sentinel, "RpSpecLinesMelee preserves pre-existing SPEC_LINES entries")
  c.ns.RpSpecLines.SPEC_LINES._SENTINEL = nil
end

local SL = c.ns.RpSpecLines

-- Exact schema expectations
local EXPECTED_CLASSES = {
  WARRIOR = { "arms", "fury", "protection" },
  PALADIN = { "holy", "protection", "retribution" },
  ROGUE = { "assassination", "combat", "subtlety" },
}

local SITUATION_COUNTS = {
  hello = 2,
  bye = 1,
  fight = 2,
  victory = 2,
  taunt = 1,
  group = 1,
  rest = 2,
  grats = 1,
  death = 1,
}

local SITUATION_ORDER = { "hello", "bye", "fight", "victory", "taunt", "group", "rest", "grats", "death" }

local ALLOWED_ANIM = {
  hello = "WAVE",
  bye = "WAVE",
  victory = "CHEER",
  grats = "CHEER",
  fight = "ROAR",
  taunt = "ROAR",
}

local BANNED_ANIMS = {
  THANK = true,
  APPLAUD = true,
  FLEX = true,
  SHY = true,
  TALK = true,
  TALKEX = true,
  TALKQ = true,
}

local VOICES = {
  "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual",
  "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}
local VOICE_SET = {}
for _, v in ipairs(VOICES) do VOICE_SET[v] = true end

local RACES = { "troll", "orc", "tauren", "undead", "skyborne" }

local GENDERED_WORDS = {
  he = true,
  she = true,
  his = true,
  her = true,
  him = true,
  hers = true,
  himself = true,
  herself = true,
}

local function checkAscii(text, ctx)
  for i = 1, #text do
    local b = string.byte(text, i)
    check(b >= 0x20 and b <= 0x7E, ctx .. ": non-ASCII or control byte " .. tostring(b) .. " in: " .. text)
  end
end

local function checkGenderNeutral(text, ctx)
  for word in text:lower():gmatch("%a+") do
    check(not GENDERED_WORDS[word], ctx .. ": gendered word '" .. word .. "' in: " .. text)
  end
end

-- Verify no unexpected top-level classes in this module
for cls in pairs(SL.SPEC_LINES) do
  check(EXPECTED_CLASSES[cls] ~= nil or cls == "MAGE" or cls == "PRIEST" or cls == "WARLOCK" or cls == "DRUID" or cls == "SHAMAN" or cls == "HUNTER", "Unexpected class in RpSpecLines: " .. tostring(cls))
end

local totalLines = 0
local globalSeen = {}
local maxExpandedLen = 0
local sayCount, emoteCount = 0, 0

for _, cls in ipairs({ "WARRIOR", "PALADIN", "ROGUE" }) do
  local classTbl = SL.SPEC_LINES[cls]
  check(type(classTbl) == "table", "Missing SL.SPEC_LINES." .. cls)

  local specSet = {}
  for _, spec in ipairs(EXPECTED_CLASSES[cls]) do specSet[spec] = true end
  for k in pairs(classTbl) do
    check(specSet[k], "Unexpected spec '" .. tostring(k) .. "' under " .. cls)
  end

  for _, spec in ipairs(EXPECTED_CLASSES[cls]) do
    local specTbl = classTbl[spec]
    check(type(specTbl) == "table", "Missing " .. cls .. "." .. spec)
    local specTotal = 0

    for k in pairs(specTbl) do
      -- Additive spell/talk situations from RpSpecSpellLines.lua & RpSpecTalkLines.lua are allowed.
    end

    for _, sit in ipairs(SITUATION_ORDER) do
      local sitTbl = specTbl[sit]
      check(type(sitTbl) == "table", "Missing " .. cls .. "." .. spec .. "." .. sit)

      for k in pairs(sitTbl) do
        check(VOICE_SET[k], "Unexpected voice '" .. tostring(k) .. "' under " .. cls .. "." .. spec .. "." .. sit)
      end

      local wantCount = SITUATION_COUNTS[sit]
      for _, voice in ipairs(VOICES) do
        local list = sitTbl[voice]
        local ctxBase = cls .. "." .. spec .. "." .. sit .. "." .. voice
        check(type(list) == "table", ctxBase .. ": missing list")
        check(#list == wantCount, ctxBase .. ": expected " .. wantCount .. " lines, got " .. tostring(#list))

        local localSeen = {}
        for idx, entry in ipairs(list) do
          local ctx = ctxBase .. "[" .. idx .. "]"
          check(type(entry) == "table", ctx .. ": entry must be a table")
          local kind, text, anim = entry[1], entry[2], entry[3]
          check(entry[4] == nil, ctx .. ": unexpected 4th field")
          check(kind == "say" or kind == "emote", ctx .. ": kind must be 'say' or 'emote', got " .. tostring(kind))
          if kind == "say" then sayCount = sayCount + 1 else emoteCount = emoteCount + 1 end
          check(type(text) == "string" and #text > 0, ctx .. ": text must be a non-empty string")
          check(not text:find("^%s") and not text:find("%s$"), ctx .. ": leading or trailing whitespace")

          -- Plain ASCII 0x20..0x7E
          checkAscii(text, ctx)

          -- Gender neutrality
          checkGenderNeutral(text, ctx)

          -- Emote formatting sanity
          if kind == "emote" then
            check(text:find("^[a-z]") ~= nil, ctx .. ": emote must start lowercase: " .. text)
            local qCount = 0
            for _ in text:gmatch('"') do qCount = qCount + 1 end
            check(qCount == 0 or qCount == 2, ctx .. ": emote quotes must be balanced (0 or 2): " .. text)
          end

          -- Contextual DoEmote audit
          if anim ~= nil then
            check(type(anim) == "string", ctx .. ": anim must be a string")
            local up = anim:upper()
            check(anim == up, ctx .. ": anim must be uppercase: " .. anim)
            check(not BANNED_ANIMS[up], ctx .. ": banned DoEmote '" .. up .. "'")
            local allowed = ALLOWED_ANIM[sit]
            check(allowed ~= nil and up == allowed, ctx .. ": anim '" .. up .. "' not allowed on '" .. sit .. "' (allowed: " .. tostring(allowed) .. ")")
          end

          -- Distinctness within voice/situation AND globally across the module
          check(not localSeen[text], ctx .. ": duplicate line in same voice/situation: " .. text)
          localSeen[text] = true
          check(not globalSeen[text], ctx .. ": duplicate line across module (" .. tostring(globalSeen[text]) .. "): " .. text)
          globalSeen[text] = ctx

          -- Token fill and thick racial accent expansion across all 5 Horde races (+ plain)
          for _, race in ipairs(RACES) do
            local filled = V.fill(text, race)
            check(not filled:find("[{}]"), ctx .. " (" .. race .. "): unresolved token in: " .. filled)

            local rawThick = A.convert(filled, race, "thick", { noTags = true })
            check(#rawThick <= 253, ctx .. " (" .. race .. " raw thick): " .. #rawThick .. "B > 253B: " .. rawThick)

            local made = V.make(text, race, "thick")
            check(type(made) == "string" and #made > 0, ctx .. " (" .. race .. "): empty V.make output")
            check(not made:find("[{}]"), ctx .. " (" .. race .. "): unresolved token after V.make: " .. made)
            check(#made <= 253, ctx .. " (" .. race .. " V.make thick): " .. #made .. "B > 253B: " .. made)
            if #made > maxExpandedLen then maxExpandedLen = #made end

            local norm = R.norm({ kind, made, anim })
            check(norm ~= nil, ctx .. " (" .. race .. "): R.norm failed")
            for _, ch in ipairs({ "SAY", "GUILD" }) do
              local out = R.outgoing(norm, ch)
              check(#out >= 1, ctx .. " (" .. race .. " " .. ch .. "): R.outgoing empty")
              for _, msg in ipairs(out) do
                check(#msg.text <= 255, ctx .. " (" .. race .. " " .. ch .. "): outgoing > 255B: " .. msg.text)
              end
            end
          end

          local plainMade = V.make(text, "plain", "thick", "Human")
          check(not plainMade:find("[{}]"), ctx .. " (plain): unresolved token: " .. plainMade)
          check(#plainMade <= 253, ctx .. " (plain): > 253B: " .. plainMade)

          specTotal = specTotal + 1
          totalLines = totalLines + 1
        end
      end
    end

    check(specTotal == 169, cls .. "." .. spec .. ": expected 169 lines (13 x 13 voices), got " .. tostring(specTotal))
  end
end

check(totalLines == 1521, "Expected 1521 total lines across 9 specs x 13 voices, got " .. tostring(totalLines))
check(sayCount > 0 and emoteCount > 0, "Expected both say and emote lines")
check(maxExpandedLen <= 253, "Max thick-accent expanded length must be <= 253B, got " .. tostring(maxExpandedLen))
