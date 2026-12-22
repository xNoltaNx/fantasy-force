-- FantasyForce Spec-Flavored RP Voice Lines audit for all 9 Wild & Hybrid Specs
-- (DRUID: balance/feral/restoration, SHAMAN: elemental/enhancement/restoration,
--  HUNTER: beastmastery/marksmanship/survival).
-- Loads addon/FantasyForce/RpSpecLinesWild.lua cleanly on top of FakeGame and audits
-- all 9 specs x 9 situations x 7 voices (819 lines). Run by kos.test.ts.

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
  local opts = {
    name = name,
    class = class or "DRUID",
    race = race or { "Tauren", "Tauren" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "jovial" } },
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = name, class = class or "DRUID", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function loadWildModule(c)
  local fn, err = loadfile("addon/FantasyForce/RpSpecLinesWild.lua", "t", c.env)
  assert(fn, "Failed to load RpSpecLinesWild.lua: " .. tostring(err))
  fn("FantasyForce", c.ns)
  return fn
end

-- ------------------------------------------ contract & additive loading --
local C = mk("Baine Windhoof", "DRUID", { "Tauren", "Tauren" })
local V, R = C.ns.RpVoices, C.ns.RpLines
check(V and R, "RpVoices and RpLines loaded in FakeGame client")

-- Preserve any pre-existing sibling classes in ns.RpSpecLines.SPEC_LINES
C.ns.RpSpecLines = C.ns.RpSpecLines or {}
C.ns.RpSpecLines.SPEC_LINES = C.ns.RpSpecLines.SPEC_LINES or {}
local sentinel = { arms = { hello = { honorable = { { "say", "Sentinel line." } } } } }
C.ns.RpSpecLines.SPEC_LINES.WARRIOR_SENTINEL = sentinel

local wildChunk = loadWildModule(C)

-- Nil / non-table ns guard
local okNil, errNil = pcall(wildChunk, "FantasyForce", nil)
check(okNil, "RpSpecLinesWild.lua guards against nil ns: " .. tostring(errNil))

local SL = C.ns.RpSpecLines
check(type(SL) == "table" and type(SL.SPEC_LINES) == "table", "ns.RpSpecLines.SPEC_LINES exists")
check(SL.SPEC_LINES.WARRIOR_SENTINEL == sentinel, "RpSpecLinesWild.lua preserves existing sibling classes")
SL.SPEC_LINES.WARRIOR_SENTINEL = nil

-- ------------------------------------------- schema, counts & RP craft --
local CLASSES = {
  { class = "DRUID",  specs = { "balance", "feral", "restoration" } },
  { class = "SHAMAN", specs = { "elemental", "enhancement", "restoration" } },
  { class = "HUNTER", specs = { "beastmastery", "marksmanship", "survival" } },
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

local VOICES = {
  "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual",
  "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}

local RACES = {
  { key = "troll",    name = "Troll" },
  { key = "orc",      name = "Orc" },
  { key = "tauren",   name = "Tauren" },
  { key = "undead",   name = "Undead" },
  { key = "skyborne", name = "Skyborne" },
  { key = "plain",    name = "Human" },
}

local BANNED_ANIMS = {
  THANK = true, APPLAUD = true, FLEX = true, SHY = true,
  TALK = true, TALKEX = true, TALKQ = true,
  CONGRATULATE = true, BEG = true, CRY = true,
}

local GENDERED = {
  "[Hh]is", "[Hh]er", "[Hh]im", "[Hh]e", "[Ss]he", "[Hh]imself", "[Hh]erself",
}

local QUOTE = '"'
local globalSeen = {}
local totalLines = 0
local maxExpandedLen = 0

for _, clsInfo in ipairs(CLASSES) do
  local clsName = clsInfo.class
  local clsTable = SL.SPEC_LINES[clsName]
  check(type(clsTable) == "table", "SL.SPEC_LINES." .. clsName .. " exists")

  local specCount = 0
  for _ in pairs(clsTable) do specCount = specCount + 1 end
  check(specCount == 3, clsName .. " has exactly 3 specs, got " .. specCount)

  for _, specKey in ipairs(clsInfo.specs) do
    local specTable = clsTable[specKey]
    check(type(specTable) == "table", clsName .. "." .. specKey .. " exists")

    local sitCount = 0
    for _ in pairs(specTable) do sitCount = sitCount + 1 end
    check(sitCount == 9, clsName .. "." .. specKey .. " has exactly 9 situations, got " .. sitCount)

    local specLines, specSays, specEmotes = 0, 0, 0

    for _, sitInfo in ipairs(SITUATIONS) do
      local sitKey = sitInfo.key
      local sitTable = specTable[sitKey]
      check(type(sitTable) == "table", clsName .. "." .. specKey .. "." .. sitKey .. " exists")

      local voiceCount = 0
      for _ in pairs(sitTable) do voiceCount = voiceCount + 1 end
      check(voiceCount == 13, clsName .. "." .. specKey .. "." .. sitKey .. " has exactly 13 voices, got " .. voiceCount)

      for _, voiceKey in ipairs(VOICES) do
        local list = sitTable[voiceKey]
        local ctx = clsName .. "." .. specKey .. "." .. sitKey .. "." .. voiceKey
        check(type(list) == "table", ctx .. " is a table")
        check(#list == sitInfo.count, ctx .. ": expected " .. sitInfo.count .. " line(s), got " .. #list)

        for i, entry in ipairs(list) do
          local label = ctx .. "[" .. i .. "]"
          check(type(entry) == "table", label .. ": entry is a table")
          local kind, text, anim = entry[1], entry[2], entry[3]
          check(entry[4] == nil, label .. ": unexpected 4th field")
          check(kind == "say" or kind == "emote", label .. ": kind must be 'say' or 'emote', got " .. tostring(kind))
          check(type(text) == "string" and text ~= "", label .. ": non-empty string text")
          check(not globalSeen[text], label .. ": duplicate line across module: " .. text)
          globalSeen[text] = label

          if kind == "say" then specSays = specSays + 1 else specEmotes = specEmotes + 1 end
          specLines = specLines + 1
          totalLines = totalLines + 1

          -- 1. Plain ASCII only (0x20..0x7E)
          for b = 1, #text do
            local code = string.byte(text, b)
            check(code >= 32 and code <= 126, label .. ": non-ASCII byte " .. code .. " in: " .. text)
          end

          -- 2. Gender-neutral (no he/she/his/her/him/himself/herself)
          local padded = " " .. text .. " "
          for _, pat in ipairs(GENDERED) do
            check(not padded:find("[^%a']" .. pat .. "[^%a']"), label .. ": gendered word matched " .. pat .. " in: " .. text)
          end

          -- 3. Emote grammar & quote hygiene
          if kind == "emote" then
            check(text:match("^%l"), label .. ": emote must start lowercase: " .. text)
            local qCount = select(2, text:gsub(QUOTE, ""))
            check(qCount == 0 or (qCount == 2 and text:sub(-1) == QUOTE),
              label .. ": emote must have 0 quotes or 1 trailing quoted speech: " .. text)
          end

          -- 4. Strictly contextual DoEmote 3rd field (zero banned DoEmotes)
          if anim ~= nil then
            check(type(anim) == "string" and anim == anim:upper(), label .. ": anim must be uppercase string: " .. tostring(anim))
            check(not BANNED_ANIMS[anim], label .. ": banned DoEmote " .. anim)
            check(sitInfo.allowedAnim ~= nil and anim == sitInfo.allowedAnim,
              label .. ": anim " .. anim .. " not allowed on " .. sitKey .. " (expected " .. tostring(sitInfo.allowedAnim) .. " or nil)")
          end

          -- 5. Thick racial accent expansion across all 5 Horde races + plain
          for _, rInfo in ipairs(RACES) do
            local madeText = V.make(text, rInfo.key, "thick", rInfo.name)
            local where = label .. " [" .. rInfo.key .. ":thick]"
            check(type(madeText) == "string" and madeText ~= "", where .. ": expanded non-empty")
            check(not madeText:find("[{}]"), where .. ": unfilled token in: " .. madeText)
            for b = 1, #madeText do
              local code = string.byte(madeText, b)
              check(code >= 32 and code <= 126, where .. ": non-ASCII after expansion (" .. code .. "): " .. madeText)
            end
            check(#madeText <= 253, where .. ": exceeds 253B (" .. #madeText .. "B): " .. madeText)
            if #madeText > maxExpandedLen then maxExpandedLen = #madeText end

            local normLine = { kind = kind, text = madeText, anim = anim }
            check(R.problem(normLine) == nil, where .. ": R.problem failed: " .. tostring(R.problem(normLine)))
            for _, chat in ipairs({ "SAY", "PARTY", "GUILD" }) do
              local out = R.outgoing(normLine, chat)
              check(#out >= 1 and #out <= 2, where .. " (" .. chat .. "): must emit 1..2 sends, got " .. #out)
              for _, m in ipairs(out) do
                check(#m.text <= R.CHAT_LIMIT, where .. " (" .. chat .. "): outgoing exceeds 255B (" .. #m.text .. "B)")
              end
              local outOne = R.outgoing(normLine, chat, false, true)
              check(#outOne >= 1 and #outOne <= 2 and #outOne[1].text <= R.CHAT_LIMIT and (not outOne[2] or #outOne[2].text <= R.CHAT_LIMIT),
                where .. " (" .. chat .. "): single-send <= 255B")
            end
          end
        end
      end
    end

    check(specLines == 169, clsName .. "." .. specKey .. ": expected 169 lines (13 x 13 voices), got " .. specLines)
    check(specSays >= 25 and specEmotes >= 25,
      clsName .. "." .. specKey .. ": balanced mix of say/emote (" .. specSays .. " say, " .. specEmotes .. " emote)")
  end
end

check(totalLines == 1521, "Expected exactly 1521 total wild/hybrid spec lines (169 x 9 across 13 voices), got " .. totalLines)
check(maxExpandedLen <= 253, "Max thick-accent expanded length <= 253B, got " .. maxExpandedLen)
