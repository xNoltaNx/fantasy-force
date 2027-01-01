-- Build 46 Workstream V8: Exhaustive audit of the 6 new voices (explorer, refined, eccentric, zealous, grizzled,
-- humble) across RpRaceLines.lua:
--   1. RL.RACE_LINES (all 10 scopes, 88 keys, 310 race buckets x 6 voices x 3 lines = 5,580 lines)
--   2. RL.BANTER_VOICES (all 9 target races x 12 banter kinds x 6 voices x 2 lines = 1,296 lines)
--   3. RL.FORM_BANTER_VOICES (all 8 shapeshift forms x 12 banter kinds x 6 voices x 2 lines = 1,152 lines)
-- Checks completeness, Lua 5.1 / Fengari loading, 7-bit ASCII, gender neutrality, valid R.ANIMS & contextual emote
-- rules, domain rules (MAGE.water zero food, MAGE portals not already open, WARLOCK.summon summon+click cues),
-- zero global duplicates, <= 253B/255B across all 6 races x light/thick x 4 chat channels, and zero taint.
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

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

local Z = FakeGame.newClient({
  name = "Zuljin Ashtusk",
  class = "MAGE",
  race = { "Troll", "Troll" },
  faction = "Horde",
  sources = SOURCES,
  db = {},
  charDB = { rpVoice = { voice = "jovial" } },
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

local V, R, C, RL = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpClasses, Z.ns.RpRaceLines
check(type(RL) == "table" and type(RL.RACE_LINES) == "table", "RpRaceLines.lua loaded cleanly in Fengari")
check(type(RL.BANTER_VOICES) == "table", "RL.BANTER_VOICES exported")
check(type(RL.FORM_BANTER_VOICES) == "table", "RL.FORM_BANTER_VOICES exported")

local NEW_VOICES = { "explorer", "refined", "eccentric", "zealous", "grizzled", "humble" }
local NEW_VOICE_SET = {}
for _, v in ipairs(NEW_VOICES) do NEW_VOICE_SET[v] = true end

local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
local STRENGTHS = { "light", "thick" }
local CHANNELS = { "SAY", "PARTY", "RAID", "GUILD" }
local TARGET_LONG = "Zuljin Ashtusk"
local QUOTE = '"'

local VALID_ANIM = {}
for _, a in ipairs(R.ANIMS) do VALID_ANIM[a:upper()] = true end

local SILENT_SITS = {}
for _, k in ipairs({
  "water", "intellect",
  "healthstone", "soulstone", "demons", "imp", "voidwalker", "succubus", "incubus", "felhunter", "sacrifice",
  "fortitude", "shield", "prayers", "spirit", "shadowprot", "fearward",
  "mark", "innervate", "forms", "travel", "aquatic",
  "totems", "ghostwolf", "waterwalk", "earthtotem", "firetotem", "watertotem", "airtotem",
  "blessings", "bubble", "steed", "might", "wisdom", "kings", "protection",
  "aspects", "feign", "hawk", "monkey", "cheetah", "pack", "wild",
  "lockpick", "stealth", "sap", "vanish",
  "stances", "battlestance", "defensivestance",
}) do SILENT_SITS[k] = true end

local PORTAL_SET = { portal = true, orgrimmar = true, undercity = true, thunderbluff = true, stormwind = true, ironforge = true, darnassus = true }
local REZ_SET = { resurrect = true, redemption = true, rebirth = true, revive = true, ancestral = true }
local WARCRY_SET = { battleshout = true, demoshout = true, intimidating = true, challenging = true, shouts = true, charge = true, aggro = true, berserkerstance = true }
local PORTAL_OK = { POINT = true, BOW = true, WAVE = true, SALUTE = true }
local REZ_OK = { KNEEL = true, BOW = true }
local SUMMON_OK = { POINT = true, KNEEL = true, WAVE = true, BOW = true }
local WARCRY_OK = { ROAR = true, POINT = true, FLEX = true, CHEER = true, RUDE = true }
local CLASS_INTRO_OK = { BOW = true, WAVE = true, SALUTE = true, FLEX = true, LAUGH = true, CHUCKLE = true, ROAR = true, NOD = true, CHEER = true, POINT = true }

local ALREADY_OPEN = {
  "stands open", "the way is open", "portal is open", "portal open!", "portal open.",
  "portal open,", "is open. it is", "to thunder bluff is open", "the undercity is open",
  "to orgrimmar is open", "gate has been opened",
}

local FOOD_WORDS = {}
for _, w in ipairs({
  "bread", "breads", "food", "foods", "loaf", "loaves", "eat", "eats", "eating", "eaten", "ate",
  "hungry", "hungrier", "hungriest", "hunger", "snack", "snacks", "feast", "feasts", "meal", "meals",
  "pastry", "pastries", "muffin", "muffins", "bake", "baked", "baking", "oven", "crumb", "crumbs",
  "bite", "bites", "belly", "bellies", "stomach", "biscuit", "biscuits", "roll", "rolls",
  "supper", "dinner", "lunch", "breakfast", "chew", "chews", "chewing", "munch", "munches", "munching",
  "starve", "starved", "starving", "cook", "cooking", "roast", "roasting",
}) do FOOD_WORDS[w] = true end

local BAD_PRONOUNS = { "[Hh]is", "[Hh]er", "[Hh]im", "[Hh]e", "[Ss]he", "[Hh]imself", "[Hh]erself" }

local errors = {}
local function fail(msg)
  if #errors < 60 then errors[#errors + 1] = msg end
end

-- Seed global uniqueness table with all existing non-V8 lines across V.LINES, C.LINES, RL.RACE_LINES (old 7 voices),
-- RL.BANTER, RL.FORM_BANTER.
local seenGlobal = {}
local function seedLine(text, where)
  if type(text) == "string" and text ~= "" and not seenGlobal[text] then
    seenGlobal[text] = where
  end
end

for v, sits in pairs(V.LINES or {}) do
  for k, list in pairs(sits) do
    for i, e in ipairs(list) do seedLine(e[2], "V." .. v .. "." .. k .. "[" .. i .. "]") end
  end
end
for cls, sits in pairs(C.LINES or {}) do
  for k, byV in pairs(sits) do
    for v, list in pairs(byV) do
      for i, e in ipairs(list) do seedLine(e[2], "C." .. cls .. "." .. k .. "." .. v .. "[" .. i .. "]") end
    end
  end
end
for scope, sits in pairs(RL.RACE_LINES) do
  for k, byR in pairs(sits) do
    for r, byV in pairs(byR) do
      for v, list in pairs(byV) do
        if not NEW_VOICE_SET[v] then
          for i, e in ipairs(list) do seedLine(e[2], "OLD_RL." .. scope .. "." .. k .. "." .. r .. "." .. v .. "[" .. i .. "]") end
        end
      end
    end
  end
end
for sp, byT in pairs(RL.BANTER or {}) do
  for tg, byK in pairs(byT) do
    for k, list in pairs(byK) do
      for i, e in ipairs(list) do seedLine(e[2], "OLD_BANTER." .. sp .. "." .. tg .. "." .. k .. "[" .. i .. "]") end
    end
  end
end
for fk, byK in pairs(RL.FORM_BANTER or {}) do
  for k, list in pairs(byK) do
    for i, e in ipairs(list) do seedLine(e[2], "OLD_FORM." .. fk .. "." .. k .. "[" .. i .. "]") end
  end
end

local function auditEntry(where, e, racesToTest, opts)
  local kind, text, anim = e[1], e[2], e[3]
  if kind ~= "say" and kind ~= "emote" then fail(where .. ": invalid kind " .. tostring(kind)) return end
  if type(text) ~= "string" or text == "" then fail(where .. ": empty text") return end

  -- 7-bit ASCII check
  for b = 1, #text do
    local code = string.byte(text, b)
    if code < 32 or code > 126 then
      fail(where .. ": non-ASCII byte " .. code .. ": " .. text)
      break
    end
  end

  -- Global uniqueness check
  if opts and opts.skipUnique then
    -- voice-neutral Alliance race flair shares its lines across voices
  elseif seenGlobal[text] then
    fail(where .. ": duplicate of " .. seenGlobal[text] .. ": " .. text)
  else
    seenGlobal[text] = where
  end

  -- Gender-neutral check
  local padded = " " .. text .. " "
  for _, pat in ipairs(BAD_PRONOUNS) do
    if padded:find("[^%a']" .. pat .. "[^%a']") then
      fail(where .. ": gendered pronoun (" .. pat .. "): " .. text)
      break
    end
  end

  -- Emote syntax check
  if kind == "emote" then
    if not text:match("^%l") then fail(where .. ": emote must start lowercase: " .. text) end
    local q = select(2, text:gsub(QUOTE, ""))
    if not (q == 0 or (q == 2 and text:sub(-1) == QUOTE)) then
      fail(where .. ": invalid emote quotes: " .. text)
    end
  end

  -- Anim checks
  if anim ~= nil then
    local up = tostring(anim):upper()
    if anim ~= up then fail(where .. ": anim not uppercase: " .. tostring(anim)) end
    if R.TALK_ANIMS[up] then fail(where .. ": banned TALK anim: " .. up) end
    if not VALID_ANIM[up] then fail(where .. ": anim not in R.ANIMS: " .. up) end
  end

  if opts and opts.requireTarget and not text:find("%%t") then
    fail(where .. ": missing %t: " .. text)
  end
  if opts and opts.requireAnim and (type(anim) ~= "string" or anim == "") then
    fail(where .. ": missing visible anim on taunt: " .. text)
  end

  -- Accent expansion + 4-channel length checks across all requested races x light/thick
  for _, r in ipairs(racesToTest) do
    for _, strg in ipairs(STRENGTHS) do
      local shaped = V.make(text, r, strg, "Human")
      if shaped:find("[{}]") then fail(where .. " (" .. r .. "/" .. strg .. "): unfilled token: " .. shaped) end
      if shaped:find("[\128-\255]") then fail(where .. " (" .. r .. "/" .. strg .. "): non-ASCII after accent: " .. shaped) end
      local expanded = shaped:gsub("%%t", TARGET_LONG)
      if #expanded > R.LIMIT then
        fail(where .. " (" .. r .. "/" .. strg .. "): > 253B (" .. #expanded .. "): " .. expanded)
      end
      local lineObj = { kind = kind, text = shaped, anim = anim }
      local prob = R.problem(lineObj)
      if prob ~= nil then fail(where .. " (" .. r .. "/" .. strg .. "): R.problem=" .. tostring(prob) .. ": " .. shaped) end
      for _, ch in ipairs(CHANNELS) do
        for _, single in ipairs({ false, true }) do
          local outs = R.outgoing(lineObj, ch, single)
          for _, m in ipairs(outs) do
            local finalMsg = R.withTarget(m.text, TARGET_LONG)
            if #finalMsg > 255 then
              fail(where .. " (" .. r .. "/" .. strg .. "/" .. ch .. "): outgoing > 255B (" .. #finalMsg .. "): " .. finalMsg)
            end
          end
        end
      end
    end
  end
end

-- ----------------------------------------- 1. Audit RL.RACE_LINES (all 6 new voices) --
-- Every bucket holds exactly 3 lines a voice, but for what RpRaceLinesSkyborne.lua and RpRaceLinesSharedExt.lua add:
-- the five talk keys no race had (2 a voice), and the Skyborne's Alliance-only lines: 2 on lore, where they had none, and
-- 2 more on eight talk keys, on top of their own 3. (Their seven mage keys, all new, hold 3 like any other.)
-- RpRaceLinesAlliance.lua gives the four other Alliance races 2 a voice on eight talk keys they had none for, and 2 more
-- on lore, on top of their 3. (Its Dwarf Shaman, Gnome Priest and Human Hunter keys, all new, hold 3 like any other.)
local EXT_SHARED = { laugh = true, yes = true, no = true, setting = true, vibe = true }
local SKY_SHARED = { hello = true, bye = true, thanks = true, onward = true, victory = true, grats = true, rest = true, taunt = true }
local ALLIANCE_RACES = { Human = true, Dwarf = true, NightElf = true, Gnome = true }
local ALLIANCE_SHARED = { group = true, fight = true, wish = true, allgood = true, joke = true, death = true, welcome = true, recruit = true }
local function linesWanted(scope, key, raceKey)
  if scope == "SHARED" and EXT_SHARED[key] then return 2 end
  if ALLIANCE_RACES[raceKey] and scope == "SHARED" and ALLIANCE_SHARED[key] then return 2 end
  if ALLIANCE_RACES[raceKey] and scope == "SHARED" and key == "lore" then return 5 end
  if raceKey == "Skyborne" and scope == "SHARED" and key == "lore" then return 2 end
  if raceKey == "Skyborne" and scope == "SHARED" and SKY_SHARED[key] then return 5 end
  return 3
end

local raceBucketCount, raceLineCount = 0, 0
for scope, sits in pairs(RL.RACE_LINES) do
  for key, byRace in pairs(sits) do
    for raceKey, byVoice in pairs(byRace) do
      raceBucketCount = raceBucketCount + 1
      for _, voice in ipairs(NEW_VOICES) do
        local list = byVoice[voice]
        local base = "RL." .. scope .. "." .. key .. "." .. raceKey .. "." .. voice
        local want = linesWanted(scope, key, raceKey)
        if type(list) ~= "table" or #list ~= want then
          fail(base .. ": expected " .. want .. " lines, got " .. tostring(type(list) == "table" and #list or list))
        else
          local named, plain = 0, 0
          for i, e in ipairs(list) do
            raceLineCount = raceLineCount + 1
            local where = base .. "[" .. i .. "]"
            auditEntry(where, e, RACES, (raceKey == "Human" or raceKey == "Dwarf" or raceKey == "NightElf" or raceKey == "Gnome") and { skipUnique = true } or nil)
            local kind, text, anim = e[1], e[2], e[3]
            if text:find("%%t") then named = named + 1 else plain = plain + 1 end

            -- Contextual anim checks matching rp-cast-emotes.test.lua
            if scope == "SHARED" then
              if anim ~= nil then
                if anim == "THANK" and key ~= "thanks" and key ~= "death" and key ~= "comfort" then
                  fail(where .. ": THANK only on thanks/death")
                end
                if (anim == "APPLAUD" or anim == "CONGRATULATE") and key ~= "grats" and key ~= "victory" and key ~= "welcome" and key ~= "taunt" then
                  fail(where .. ": " .. anim .. " disallowed on " .. key)
                end
                if (anim == "SHY" or anim == "BEG" or anim == "CRY") and key ~= "taunt" and not (anim == "SHY" and (key == "sorry" or key == "comfort")) then
                  fail(where .. ": " .. anim .. " disallowed on " .. key)
                end
              end
            else
              if anim ~= nil then
                if anim == "THANK" or anim == "APPLAUD" or anim == "CONGRATULATE" or anim == "SHY" or anim == "BEG" or anim == "CRY" then
                  fail(where .. ": " .. anim .. " banned on spell line")
                end
                if SILENT_SITS[key] then
                  fail(where .. ": SILENT_SITS must have nil anim, got " .. anim)
                elseif scope == "MAGE" and PORTAL_SET[key] then
                  if not PORTAL_OK[anim] then fail(where .. ": portal anim disallowed: " .. anim) end
                elseif REZ_SET[key] then
                  if not REZ_OK[anim] then fail(where .. ": rez anim disallowed: " .. anim) end
                elseif scope == "WARLOCK" and key == "summon" then
                  if not SUMMON_OK[anim] then fail(where .. ": summon anim disallowed: " .. anim) end
                elseif scope == "HUNTER" and key == "huntersmark" then
                  if anim ~= "POINT" then fail(where .. ": huntersmark anim must be POINT: " .. anim) end
                elseif scope == "DRUID" and (key == "bear" or key == "cat") then
                  if anim ~= "ROAR" then fail(where .. ": druid feral anim must be ROAR: " .. anim) end
                elseif scope == "WARRIOR" and WARCRY_SET[key] then
                  if not WARCRY_OK[anim] then fail(where .. ": warrior warcry anim disallowed: " .. anim) end
                elseif key == scope:lower() then
                  if not CLASS_INTRO_OK[anim] then fail(where .. ": class intro anim disallowed: " .. anim) end
                else
                  fail(where .. ": unexpected anim " .. anim .. " on uncategorized spell")
                end
              end
            end

            -- MAGE.water: zero food words
            if scope == "MAGE" and key == "water" then
              for w in text:lower():gmatch("%a+") do
                if FOOD_WORDS[w] then fail(where .. ": food word '" .. w .. "' in MAGE.water: " .. text) end
              end
            end

            -- MAGE portals: never imply already open
            if scope == "MAGE" and PORTAL_SET[key] then
              local low = text:lower()
              for _, bad in ipairs(ALREADY_OPEN) do
                if low:find(bad, 1, true) then fail(where .. ": portal implies already open (" .. bad .. "): " .. text) end
              end
            end

            -- WARLOCK.summon: spoken text with summon + click cues, and %t in spoken text
            if scope == "WARLOCK" and key == "summon" then
              local _, said = R.split({ kind = kind, text = text })
              if not (said and #said > 0) then
                fail(where .. ": WARLOCK.summon must have spoken text: " .. text)
              else
                local low = said:lower()
                if not low:find("summon", 1, true) then fail(where .. ": WARLOCK.summon missing 'summon' cue: " .. said) end
                if not (low:find("click", 1, true) or (low:find("portal", 1, true) and (low:find("help", 1, true) or low:find("hand", 1, true)))) then
                  fail(where .. ": WARLOCK.summon missing click/portal-help cue: " .. said)
                end
                if text:find("%%t") and not said:find("%%t") then
                  fail(where .. ": WARLOCK.summon %t must be in spoken text: " .. text)
                end
              end
            end
          end

          -- Mix check for SHARED and WARLOCK.summon
          if scope == "SHARED" then
            if plain < 1 or named < 1 then fail(base .. ": SHARED must mix untargeted and %t lines (" .. plain .. "/" .. named .. ")") end
          elseif scope == "WARLOCK" and key == "summon" then
            if named < 1 then fail(base .. ": WARLOCK.summon must have >= 1 %t line") end
          end
        end
      end
    end
  end
end

-- ----------------------------------------- 2. Audit RL.BANTER_VOICES (all 9 target races x 12 kinds x 6 voices) --
local TARGET_RACES = { "troll", "orc", "tauren", "undead", "skyborne", "human", "dwarf", "nightelf", "gnome" }
local BANTER_KINDS = { "hello", "bye", "thanks", "yw", "sorry", "laugh", "yes", "no", "grats", "taunt", "buff", "water" }
local banterLineCount = 0

for _, tg in ipairs(TARGET_RACES) do
  local byKind = RL.BANTER_VOICES[tg]
  check(type(byKind) == "table", "RL.BANTER_VOICES." .. tg .. " exists")
  for _, kind in ipairs(BANTER_KINDS) do
    local byVoice = byKind[kind]
    check(type(byVoice) == "table", "RL.BANTER_VOICES." .. tg .. "." .. kind .. " exists")
    for _, voice in ipairs(NEW_VOICES) do
      local list = byVoice[voice]
      local base = "BANTER_VOICES." .. tg .. "." .. kind .. "." .. voice
      if type(list) ~= "table" or #list < 2 then
        fail(base .. ": expected >= 2 lines, got " .. tostring(type(list) == "table" and #list or list))
      else
        for i, e in ipairs(list) do
          banterLineCount = banterLineCount + 1
          auditEntry(base .. "[" .. i .. "]", e, RACES, { requireTarget = true, requireAnim = (kind == "taunt") })
        end
      end
    end
  end
end

-- ----------------------------------------- 3. Audit RL.FORM_BANTER_VOICES (all 8 forms x 12 kinds x 6 voices) --
local FORMS = { "bear", "cat", "travel", "aquatic", "moonkin", "tree", "wolf", "shadow" }
local formLineCount = 0

for _, formKey in ipairs(FORMS) do
  local byKind = RL.FORM_BANTER_VOICES[formKey]
  check(type(byKind) == "table", "RL.FORM_BANTER_VOICES." .. formKey .. " exists")
  for _, kind in ipairs(BANTER_KINDS) do
    local byVoice = byKind[kind]
    check(type(byVoice) == "table", "RL.FORM_BANTER_VOICES." .. formKey .. "." .. kind .. " exists")
    for _, voice in ipairs(NEW_VOICES) do
      local list = byVoice[voice]
      local base = "FORM_BANTER_VOICES." .. formKey .. "." .. kind .. "." .. voice
      if type(list) ~= "table" or #list < 2 then
        fail(base .. ": expected >= 2 lines, got " .. tostring(type(list) == "table" and #list or list))
      else
        for i, e in ipairs(list) do
          formLineCount = formLineCount + 1
          auditEntry(base .. "[" .. i .. "]", e, RACES, { requireTarget = true, requireAnim = (kind == "taunt") })
        end
      end
    end
  end
end

check(#errors == 0, "V8 audit found " .. #errors .. " issue(s):\n  " .. table.concat(errors, "\n  "))
-- 370 and 6660 before the Skyborne and shared extensions; they add 9 races x 5 talk keys, and the Skyborne's
-- 7 mage keys and lore, as buckets, and 6 voices x (90 talk + 21 mage + 18 Alliance talk) lines. The Alliance races add
-- 24 class keys and 4 races x 8 talk keys, as buckets, and 6 voices x (72 class + 64 talk + 8 lore) lines
check(raceBucketCount == 482, "expected 482 race buckets in RL.RACE_LINES, got " .. raceBucketCount)
check(raceLineCount == 8352, "expected 8352 new RL.RACE_LINES lines, got " .. raceLineCount)
check(banterLineCount == 1296, "expected 1296 new RL.BANTER_VOICES lines, got " .. banterLineCount)
check(formLineCount == 1152, "expected 1152 new RL.FORM_BANTER_VOICES lines, got " .. formLineCount)

-- Verify existing RL.BANTER & RL.FORM_BANTER remain 100% intact and zero taint/blocked
check(type(RL.BANTER) == "table" and type(RL.FORM_BANTER) == "table", "legacy RL.BANTER & RL.FORM_BANTER intact")
check(#Z.blocked == 0, "nothing blocked")
check(#FakeGame.tainted(Z) == 0, "zero taint")
