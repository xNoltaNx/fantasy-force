-- Build 46 Workstream V7 audit: 6 new RP voices (explorer, refined, eccentric, zealous, grizzled, humble)
-- across all 27 specs (9 classes x 3 specs) in RpSpecLines.lua, RpSpecLinesMelee.lua, and RpSpecLinesWild.lua.
-- Audits completeness (27 specs x 9 situations x 6 new voices = 2,106 new lines; 4,563 total across 13 voices),
-- pure 7-bit ASCII, gender-neutrality, emote grammar, valid R.ANIMS + contextual DoEmote allowlist,
-- wrong-spec imagery leak bans, <= 253B across 6 races x light/thick x 4 chat channels, global uniqueness,
-- and zero Blizzard frame/global taint. Run by kos.test.ts.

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

local C = FakeGame.newClient({
  name = "Zuljin Audit",
  class = "MAGE",
  race = { "Troll", "Troll" },
  faction = "Horde",
  sources = SOURCES,
  db = {},
  charDB = { rpVoice = { voice = "honorable" } },
  hardware = true,
  bindingsXml = BINDINGS_XML,
  time = function() return now end,
  now = function() return now end,
  after = after,
  roster = function()
    return { { name = "Zuljin Audit", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
  end,
})
C.fire("PLAYER_LOGIN")
C.fire("GUILD_ROSTER_UPDATE")
run(30)

local V, A, R, SL = C.ns.RpVoices, C.ns.Accent, C.ns.RpLines, C.ns.RpSpecLines
check(V and A and R and SL and type(SL.SPEC_LINES) == "table", "RpVoices, Accent, RpLines, and RpSpecLines loaded")

local VALID_ANIMS = {}
for _, animName in ipairs(R.ANIMS) do
  VALID_ANIMS[animName:upper()] = true
end

local ALL_SPECS = {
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

local SITUATIONS = {
  { key = "hello",   count = 2, allowedAnim = "WAVE" },
  { key = "bye",     count = 1, allowedAnim = "WAVE" },
  { key = "fight",   count = 2, allowedAnim = "ROAR" },
  { key = "victory", count = 2, allowedAnim = "CHEER" },
  { key = "taunt",   count = 1, allowedAnim = "ROAR" },
  { key = "group",   count = 1, allowedAnim = nil },
  { key = "rest",    count = 2, allowedAnim = nil },
  { key = "grats",   count = 1, allowedAnim = "CHEER" },
  { key = "death",   count = 1, allowedAnim = nil },
}

local OLD_VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
local NEW_VOICES = { "explorer", "refined", "eccentric", "zealous", "grizzled", "humble" }
local ALL_VOICES = {}
local NEW_VOICE_SET = {}
for _, v in ipairs(OLD_VOICES) do ALL_VOICES[#ALL_VOICES + 1] = v end
for _, v in ipairs(NEW_VOICES) do
  ALL_VOICES[#ALL_VOICES + 1] = v
  NEW_VOICE_SET[v] = true
end

local RACES = {
  { key = "troll",    name = "Troll" },
  { key = "orc",      name = "Orc" },
  { key = "tauren",   name = "Tauren" },
  { key = "undead",   name = "Undead" },
  { key = "skyborne", name = "Skyborne" },
  { key = "plain",    name = "Human" },
}

local STRENGTHS = { "light", "thick" }
local CHANNELS = { "SAY", "YELL", "PARTY", "GUILD" }

local GENDERED_WORDS = {
  he = true, she = true, his = true, her = true,
  him = true, hers = true, himself = true, herself = true,
}

local LEAK_BANS = {
  MAGE = {
    arcane = { "fireball", "pyroblast", "flame", "flames", "ember", "embers", "cinder", "cinders", "scorch", "inferno", "blaze", "frostbolt", "blizzard", "icicle", "icicles", "hoarfrost", "glacier", "rime", "frostbite", "snowdrift" },
    fire = { "frostbolt", "blizzard", "icicle", "icicles", "hoarfrost", "glacier", "rime", "frostbite", "permafrost", "snowdrift", "ley line", "ley lines", "leyline", "leylines", "arcane" },
    frost = { "fireball", "pyroblast", "flame", "flames", "ember", "embers", "cinder", "cinders", "scorch", "inferno", "blaze", "bonfire", "pyre", "ley line", "ley lines", "arcane" },
  },
  PRIEST = {
    discipline = { "shadowform", "mind flay", "mind blast", "void", "tentacle", "vampiric", "insanity", "madness" },
    holy = { "shadowform", "mind flay", "mind blast", "void", "abyss", "tentacle", "vampiric", "insanity", "madness", "whispering dark", "darkness" },
    shadow = { "holy light", "holy nova", "holy fire", "radiant grace", "mending light", "golden light", "seraph", "halo" },
  },
  WARLOCK = {
    affliction = { "hellfire", "conflagrate", "incinerate", "brimstone", "chaos bolt", "immolate", "felguard", "succubus", "voidwalker", "imp" },
    demonology = { "hellfire", "conflagrate", "incinerate", "brimstone", "chaos bolt", "immolate", "corruption", "blight", "plague" },
    destruction = { "felguard", "succubus", "voidwalker", "imp", "blight", "plague", "rot", "wither", "malady", "siphon" },
  },
}

local QUOTE = '"'
local globalSeen = {}
local newLinesTotal = 0
local allLinesTotal = 0
local maxExpandedLen = 0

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

for _, clsInfo in ipairs(ALL_SPECS) do
  local clsName = clsInfo.class
  local clsTbl = SL.SPEC_LINES[clsName]
  check(type(clsTbl) == "table", "Missing SL.SPEC_LINES." .. clsName)

  for _, specKey in ipairs(clsInfo.specs) do
    local specTbl = clsTbl[specKey]
    check(type(specTbl) == "table", "Missing " .. clsName .. "." .. specKey)

    local bans = (LEAK_BANS[clsName] and LEAK_BANS[clsName][specKey]) or {}
    local newSpecLines, newSpecSays, newSpecEmotes = 0, 0, 0

    for _, sitInfo in ipairs(SITUATIONS) do
      local sitKey = sitInfo.key
      local sitTbl = specTbl[sitKey]
      check(type(sitTbl) == "table", "Missing " .. clsName .. "." .. specKey .. "." .. sitKey)

      for _, voiceKey in ipairs(ALL_VOICES) do
        local list = sitTbl[voiceKey]
        local ctxBase = clsName .. "." .. specKey .. "." .. sitKey .. "." .. voiceKey
        check(type(list) == "table", ctxBase .. ": missing voice table")
        check(#list == sitInfo.count, ctxBase .. ": expected " .. sitInfo.count .. " lines, got " .. tostring(#list))

        local isNew = NEW_VOICE_SET[voiceKey] == true
        for idx, entry in ipairs(list) do
          local ctx = ctxBase .. "[" .. idx .. "]"
          check(type(entry) == "table", ctx .. ": entry must be a table")
          local kind, text, anim = entry[1], entry[2], entry[3]
          check(entry[4] == nil, ctx .. ": unexpected 4th field")
          check(kind == "say" or kind == "emote", ctx .. ": invalid kind " .. tostring(kind))
          check(type(text) == "string" and #text > 0, ctx .. ": empty text")
          check(not text:find("^%s") and not text:find("%s$"), ctx .. ": leading or trailing whitespace")

          check(not globalSeen[text], ctx .. ": duplicate line (also at " .. tostring(globalSeen[text]) .. "): " .. text)
          globalSeen[text] = ctx

          allLinesTotal = allLinesTotal + 1

          if isNew then
            newLinesTotal = newLinesTotal + 1
            newSpecLines = newSpecLines + 1
            if kind == "say" then newSpecSays = newSpecSays + 1 else newSpecEmotes = newSpecEmotes + 1 end

            -- 1. Pure 7-bit ASCII
            checkAscii(text, ctx)

            -- 2. Strictly gender-neutral
            checkGenderNeutral(text, ctx)

            -- 3. Emote grammar & quote hygiene
            if kind == "emote" then
              check(text:match("^%l"), ctx .. ": emote must start lowercase: " .. text)
              local qCount = select(2, text:gsub(QUOTE, ""))
              check(qCount == 0 or (qCount == 2 and text:sub(-1) == QUOTE),
                ctx .. ": emote must have 0 quotes or 1 trailing quoted speech: " .. text)
            end

            -- 4. Valid R.ANIMS + strictly contextual DoEmote allowlist
            if anim ~= nil then
              check(type(anim) == "string" and anim == anim:upper(), ctx .. ": anim must be uppercase: " .. tostring(anim))
              check(VALID_ANIMS[anim] == true, ctx .. ": anim '" .. anim .. "' not in R.ANIMS")
              check(sitInfo.allowedAnim ~= nil and anim == sitInfo.allowedAnim,
                ctx .. ": anim '" .. anim .. "' not allowed on '" .. sitKey .. "' (expected " .. tostring(sitInfo.allowedAnim) .. " or nil)")
            end

            -- 5. Wrong-spec imagery leak guard
            if #bans > 0 then
              local lowPadded = " " .. text:lower():gsub("[^%a%s]", " ") .. " "
              for _, bad in ipairs(bans) do
                check(not lowPadded:find(" " .. bad .. " ", 1, true), ctx .. ": wrong-spec leak (" .. bad .. "): " .. text)
              end
            end

            -- 6. 6 races x light/thick x 4 chat channels <= 253B (and single-send <= 255B)
            for _, rInfo in ipairs(RACES) do
              for _, strength in ipairs(STRENGTHS) do
                local where = ctx .. " [" .. rInfo.key .. ":" .. strength .. "]"
                local made = V.make(text, rInfo.key, strength, rInfo.name)
                check(type(made) == "string" and #made > 0, where .. ": empty V.make output")
                check(not made:find("[{}]"), where .. ": unresolved token in: " .. made)
                checkAscii(made, where)
                check(#made <= R.LIMIT, where .. ": " .. #made .. "B > " .. R.LIMIT .. "B: " .. made)
                if #made > maxExpandedLen then maxExpandedLen = #made end

                local norm = R.norm({ kind, made, anim })
                check(norm ~= nil, where .. ": R.norm failed")
                check(R.problem(norm) == nil, where .. ": R.problem failed: " .. tostring(R.problem(norm)))

                for _, ch in ipairs(CHANNELS) do
                  local out = R.outgoing(norm, ch)
                  check(#out >= 1 and #out <= 2, where .. " (" .. ch .. "): expected 1..2 sends, got " .. #out)
                  for _, m in ipairs(out) do
                    check(#m.text <= R.CHAT_LIMIT, where .. " (" .. ch .. "): " .. #m.text .. "B > 255B: " .. m.text)
                  end
                  local outOne = R.outgoing(norm, ch, false, true)
                  check(#outOne >= 1 and #outOne <= 2 and #outOne[1].text <= R.CHAT_LIMIT and (not outOne[2] or #outOne[2].text <= R.CHAT_LIMIT),
                    where .. " (" .. ch .. "): single-send > 255B")
                end
              end
            end
          end
        end
      end
    end

    check(newSpecLines == 78, clsName .. "." .. specKey .. ": expected 78 new lines (13 x 6), got " .. newSpecLines)
    check(newSpecSays >= 24 and newSpecEmotes >= 24,
      clsName .. "." .. specKey .. ": balanced say/emote mix across new voices (" .. newSpecSays .. " say, " .. newSpecEmotes .. " emote)")
  end
end

check(newLinesTotal == 2106, "Expected exactly 2106 new spec lines (27 x 78), got " .. newLinesTotal)
check(allLinesTotal == 4563, "Expected exactly 4563 total spec lines (27 x 13 x 13), got " .. allLinesTotal)
check(maxExpandedLen <= R.LIMIT, "Max expanded length must be <= 253B, got " .. maxExpandedLen)
check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, "Zero Blizzard frame/global taint or blocked calls")
