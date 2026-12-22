-- Build 46 Workstream V6 audit test: 6 New Voices (explorer, refined, eccentric, zealous, grizzled, humble)
-- across RpClasses.lua, RpSpecSpellLines.lua, and RpSpecTalkLines.lua (run by kos.test.ts).
-- Audits completeness across all 9 classes + ALL (164 keys) and 27 specs, matching existing line counts
-- and plain vs %t mix, pure 7-bit ASCII, strict gender neutrality, valid R.ANIMS & contextual DoEmotes,
-- <= 253B across all 6 races x light/thick x 4 chat channels (SAY/PARTY/RAID/GUILD) with 12-char %t,
-- zero global duplicates across all 3 modules + RpVoiceLines.lua, and zero Blizzard frame/global taint.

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

-- Snapshot globals before client creation to confirm zero stray Blizzard/global writes
local C = FakeGame.newClient({
  name = "Zuljin V6Audit",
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
    return { { name = "Zuljin V6Audit", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
  end,
})
C.fire("PLAYER_LOGIN")
C.fire("GUILD_ROSTER_UPDATE")
run(30)

local V, A, R, RC, SL = C.ns.RpVoices, C.ns.Accent, C.ns.RpLines, C.ns.RpClasses, C.ns.RpSpecLines
check(V and A and R and RC and SL and SL.SPEC_LINES, "Core RP modules loaded cleanly")

local NEW_VOICES = { "explorer", "refined", "eccentric", "zealous", "grizzled", "humble" }
local NEW_VOICE_SET = {}
for _, v in ipairs(NEW_VOICES) do NEW_VOICE_SET[v] = true end
local OLD_VOICES = { "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim", "jovial" }

local RACES = {
  { key = "troll",    name = "Troll" },
  { key = "orc",      name = "Orc" },
  { key = "tauren",   name = "Tauren" },
  { key = "undead",   name = "Undead" },
  { key = "skyborne", name = "Skyborne" },
  { key = "plain",    name = "Human" },
}
local STRENGTHS = { "light", "thick" }
local CHANNELS = { "SAY", "PARTY", "RAID", "GUILD" }
local TARGET_SAMPLE = "Thrallgarion" -- 12-char Classic name cap

local VALID_TOKENS = {}
for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end

local VALID_ANIMS = {}
for _, a in ipairs(R.ANIMS) do VALID_ANIMS[a:upper()] = true end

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

local ALREADY_OPEN = {
  "stands open", "the way is open", "portal is open",
  "portal open!", "portal open.", "portal open,",
  "is open. it is", "to thunder bluff is open",
  "the undercity is open", "to orgrimmar is open", "gate has been opened",
}

local SILENT_SITS = {}
for _, k in ipairs({
  "disenchant", "comprehendscroll", "cooking", "professions", "alchemy", "blacksmithing",
  "enchanting", "engineering", "leatherworking", "tailoring", "smelting", "firstaid",
  "fishing", "fishingcatch", "fishingdone", "fishingstart",
  "conjure", "water", "food", "managem", "armor", "icearmor", "magearmor", "intellect", "amplify", "dampen", "slowfall",
  "feign", "stealth", "pickpocket", "lockpick", "distract", "sap", "sprint", "vanish",
  "hearthstone",
  "tracking", "trackbeasts", "trackdemons", "trackdragonkin", "trackelementals", "trackgiants",
  "trackhidden", "trackhumanoids", "trackundead", "sight", "eagleeye", "eyesbeast",
  "aspects", "hawk", "monkey", "cheetah", "pack", "beast", "wild", "feedpet", "mendpet", "pets", "tame", "callpet", "dismisspet",
  "aquatic", "travel", "forms", "moonkin", "omen", "thorns", "mark", "innervate",
  "auras", "concentration", "devotion", "fireres", "frostres", "shadowres", "resistance", "retribution", "sanctity",
  "blessings", "kings", "might", "protection", "wisdom", "senseundead", "bubble", "steed",
  "fortitude", "innerfire", "levitate", "mindvision", "prayers", "shadowprot", "shield", "spirit", "fearward",
  "airtotem", "earthtotem", "firetotem", "watertotem", "totems", "farsight", "lightningshield", "waterbreathing", "waters", "waterwalk", "ghostwolf",
  "breath", "demonarmor", "detectinvis", "eyeofkilrogg", "firestone", "healthstone", "sensedemons", "soulstone", "spellstone", "stones", "sacrifice",
  "demons", "imp", "voidwalker", "succubus", "felhunter", "incubus", "summoncall",
  "battlestance", "defensivestance", "stances",
}) do SILENT_SITS[k] = true end

local PORTAL_SET = { portal = true, orgrimmar = true, undercity = true, thunderbluff = true, stormwind = true, ironforge = true, darnassus = true }
local TELEPORT_SET = { teleport = true, tporgrimmar = true, tpundercity = true, tpthunderbluff = true, tpstormwind = true, tpironforge = true, tpdarnassus = true, moonglade = true, astral = true }
local REZ_SET = { resurrect = true, redemption = true, rebirth = true, revive = true, ancestral = true }
local WARCRY_SET = { battleshout = true, demoshout = true, intimidating = true, challenging = true, shouts = true, charge = true, aggro = true, berserkerstance = true }

local PORTAL_OK = { POINT = true, BOW = true, WAVE = true, SALUTE = true }
local TELEPORT_OK = { WAVE = true, BOW = true, SALUTE = true }
local REZ_OK = { KNEEL = true, BOW = true }
local SUMMON_OK = { POINT = true, KNEEL = true, WAVE = true, BOW = true }
local WARCRY_OK = { ROAR = true, POINT = true, FLEX = true, CHEER = true, RUDE = true }
local CLASS_INTRO_OK = { BOW = true, WAVE = true, SALUTE = true, FLEX = true, LAUGH = true, CHUCKLE = true, ROAR = true, NOD = true, CHEER = true, POINT = true }

local TALK_ALLOWED_ANIMS = {
  thanks  = { BOW = true, SALUTE = true },
  yw      = {},
  sorry   = {},
  laugh   = { LAUGH = true, CHUCKLE = true },
  wish    = { CHEER = true },
  welcome = { BOW = true, SALUTE = true, CHEER = true },
  recruit = {},
}

local QUOTE = '"'
local errors = {}
local function fail(msg)
  if #errors < 50 then errors[#errors + 1] = msg end
end

-- Seed global duplicate tracker with RpVoiceLines + all existing 7-voice lines in our 3 target modules
local globalSeen = {}
for voice, sits in pairs(V.LINES) do
  if type(sits) == "table" then
    for sitKey, list in pairs(sits) do
      if type(list) == "table" then
        for i, e in ipairs(list) do
          if type(e) == "table" and type(e[2]) == "string" then
            globalSeen[e[2]] = "V." .. voice .. "." .. sitKey .. "[" .. i .. "]"
          end
        end
      end
    end
  end
end

local function seedOldVoicesInClasses()
  for cls, sits in pairs(RC.LINES) do
    for key, byVoice in pairs(sits) do
      for _, v in ipairs(OLD_VOICES) do
        local list = byVoice[v]
        if type(list) == "table" then
          for i, e in ipairs(list) do
            if type(e) == "table" and type(e[2]) == "string" and not globalSeen[e[2]] then
              globalSeen[e[2]] = "C." .. cls .. "." .. key .. "." .. v .. "[" .. i .. "]"
            end
          end
        end
      end
    end
  end
end
seedOldVoicesInClasses()

local maxExpandedLen = 0
local maxOutgoingLen = 0

local function auditEntry(ctx, kind, text, anim, hasTarget)
  if kind ~= "say" and kind ~= "emote" then
    fail(ctx .. ": invalid kind '" .. tostring(kind) .. "'")
    return
  end
  if type(text) ~= "string" or #text == 0 then
    fail(ctx .. ": empty text")
    return
  end
  if text:find("^%s") or text:find("%s$") then
    fail(ctx .. ": leading/trailing whitespace: " .. text)
  end
  if #text > R.LIMIT then
    fail(ctx .. ": raw text > 253B (" .. #text .. "): " .. text)
  end

  -- Global uniqueness
  if globalSeen[text] then
    fail(ctx .. ": duplicate line (also at " .. globalSeen[text] .. "): " .. text)
  else
    globalSeen[text] = ctx
  end

  -- Pure 7-bit printable ASCII
  for i = 1, #text do
    local b = string.byte(text, i)
    if b < 0x20 or b > 0x7E then
      fail(ctx .. ": non-ASCII/control byte " .. b .. " in: " .. text)
      break
    end
  end

  -- Strictly gender-neutral
  for w in text:lower():gmatch("%a+") do
    if GENDERED_WORDS[w] then
      fail(ctx .. ": gendered word '" .. w .. "' in: " .. text)
    end
  end

  -- Emote formatting
  if kind == "emote" then
    if not text:find("^[a-z]") then
      fail(ctx .. ": emote must start lowercase: " .. text)
    end
    local qCount = select(2, text:gsub(QUOTE, ""))
    if not (qCount == 0 or (qCount == 2 and text:sub(-1) == QUOTE)) then
      fail(ctx .. ": emote must have 0 quotes or 1 trailing quoted speech: " .. text)
    end
  end

  -- Valid tokens
  for tok in text:gmatch("{([^}]+)}") do
    if not VALID_TOKENS[tok:lower()] then
      fail(ctx .. ": invalid token '{" .. tok .. "}' in: " .. text)
    end
  end

  -- Valid anim baseline
  if anim ~= nil then
    if type(anim) ~= "string" or anim ~= anim:upper() then
      fail(ctx .. ": anim must be uppercase string: " .. tostring(anim))
    elseif R.TALK_ANIMS[anim] then
      fail(ctx .. ": banned TALK_ANIMS '" .. anim .. "'")
    elseif not VALID_ANIMS[anim] then
      fail(ctx .. ": unknown DoEmote '" .. anim .. "'")
    end
  end

  -- All 6 races x light/thick x 4 chat channels (SAY, PARTY, RAID, GUILD)
  for _, rInfo in ipairs(RACES) do
    local filled = V.fill(text, rInfo.key, rInfo.name)
    if filled:find("[{}]") then
      fail(ctx .. " [" .. rInfo.key .. "]: unresolved token: " .. filled)
    end
    for _, str in ipairs(STRENGTHS) do
      local madeText = V.make(text, rInfo.key, str, rInfo.name)
      if type(madeText) ~= "string" or #madeText == 0 then
        fail(ctx .. " [" .. rInfo.key .. ":" .. str .. "]: empty V.make")
      else
        if madeText:find("[{}]") then
          fail(ctx .. " [" .. rInfo.key .. ":" .. str .. "]: unresolved token after V.make: " .. madeText)
        end
        if #madeText > 253 then
          fail(ctx .. " [" .. rInfo.key .. ":" .. str .. "]: V.make > 253B (" .. #madeText .. "): " .. madeText)
        end
        if #madeText > maxExpandedLen then maxExpandedLen = #madeText end

        local withName = hasTarget and R.withTarget(madeText, TARGET_SAMPLE) or madeText
        if #withName > 253 then
          fail(ctx .. " [" .. rInfo.key .. ":" .. str .. "]: with 12-char %t > 253B (" .. #withName .. "): " .. withName)
        end

        local normLine = R.norm({ kind, withName, anim })
        if not normLine then
          fail(ctx .. " [" .. rInfo.key .. ":" .. str .. "]: R.norm failed")
        else
          local prob = R.problem(normLine)
          if prob ~= nil then
            fail(ctx .. " [" .. rInfo.key .. ":" .. str .. "]: R.problem=" .. tostring(prob))
          end
          for _, ch in ipairs(CHANNELS) do
            local out = R.outgoing(normLine, ch)
            if #out < 1 or #out > 2 then
              fail(ctx .. " [" .. rInfo.key .. ":" .. str .. "/" .. ch .. "]: expected 1..2 msgs, got " .. #out)
            end
            for _, m in ipairs(out) do
              if #m.text > R.CHAT_LIMIT then
                fail(ctx .. " [" .. rInfo.key .. ":" .. str .. "/" .. ch .. "]: outgoing > 255B (" .. #m.text .. "): " .. m.text)
              end
              if #m.text > maxOutgoingLen then maxOutgoingLen = #m.text end
            end
            local outOne = R.outgoing(normLine, ch, false, true)
            if #outOne < 1 or #outOne > 2 or #outOne[1].text > R.CHAT_LIMIT or (outOne[2] and #outOne[2].text > R.CHAT_LIMIT) then
              fail(ctx .. " [" .. rInfo.key .. ":" .. str .. "/" .. ch .. "]: single-send > 255B")
            end
          end
        end
      end
    end
  end
end

-- ================================================================= 1. RpClasses.lua ==
-- Load RpClasses.lua standalone into a fresh namespace so we audit the exact 164 keys
-- defined in RpClasses.lua (excluding the 8 sibling callout keys merged by RpClassCallouts.lua).
local freshClassesNs = {}
assert(loadfile("addon/FantasyForce/RpClasses.lua", "t", C.env))("FantasyForce", freshClassesNs)
local RC_OWN = freshClassesNs.RpClasses
check(type(RC_OWN) == "table" and type(RC_OWN.LINES) == "table", "Standalone RpClasses.lua loaded cleanly")

local CLASS_SCOPES = { "MAGE", "WARLOCK", "PRIEST", "DRUID", "SHAMAN", "PALADIN", "HUNTER", "ROGUE", "WARRIOR", "ALL" }
local classesNewTotal = 0
local classesKeyTotal = 0

for _, cls in ipairs(CLASS_SCOPES) do
  local sits = RC_OWN.LINES[cls]
  check(type(sits) == "table", "RpClasses missing scope " .. cls)
  for key, byVoice in pairs(sits) do
    check(type(RC.LINES[cls]) == "table" and type(RC.LINES[cls][key]) == "table",
      "Runtime C.LINES missing " .. cls .. "." .. key)
    classesKeyTotal = classesKeyTotal + 1
    local hon = byVoice.honorable
    check(type(hon) == "table" and #hon > 0, "RpClasses honorable baseline missing for " .. cls .. "." .. key)
    local honN, honT = #hon, 0
    for _, e in ipairs(hon) do
      if e[2]:find("%%t") then honT = honT + 1 end
    end

    for _, voice in ipairs(NEW_VOICES) do
      local list = byVoice[voice]
      local scopeCtx = "C." .. cls .. "." .. key .. "." .. voice
      if type(list) ~= "table" or #list < honN then
        fail(scopeCtx .. ": expected >= " .. honN .. " lines, got " .. tostring(type(list) == "table" and #list or 0))
      else
        local tCount = 0
        for i, e in ipairs(list) do
          local ctx = scopeCtx .. "[" .. i .. "]"
          local kind, text, anim = e[1], e[2], e[3]
          local hasT = type(text) == "string" and text:find("%%t") ~= nil
          if hasT then tCount = tCount + 1 end
          auditEntry(ctx, kind, text, anim, hasT)

          -- Contextual DoEmote audit matching rp-cast-emotes.test.lua
          if anim ~= nil then
            if SILENT_SITS[key] then
              fail(ctx .. ": silent sit must have nil anim, got " .. tostring(anim))
            elseif anim == "THANK" or anim == "APPLAUD" or anim == "CONGRATULATE" or anim == "SHY" or anim == "BEG" or anim == "CRY" then
              fail(ctx .. ": banned spell anim " .. tostring(anim))
            elseif cls == "MAGE" and PORTAL_SET[key] then
              if not PORTAL_OK[anim] then fail(ctx .. ": invalid portal anim " .. anim) end
            elseif TELEPORT_SET[key] then
              if not TELEPORT_OK[anim] then fail(ctx .. ": invalid teleport anim " .. anim) end
            elseif REZ_SET[key] then
              if not REZ_OK[anim] then fail(ctx .. ": invalid rez anim " .. anim) end
            elseif cls == "WARLOCK" and key == "summon" then
              if not SUMMON_OK[anim] then fail(ctx .. ": invalid summon anim " .. anim) end
            elseif cls == "HUNTER" and key == "huntersmark" then
              if anim ~= "POINT" then fail(ctx .. ": invalid huntersmark anim " .. anim) end
            elseif cls == "DRUID" and (key == "bear" or key == "cat") then
              if anim ~= "ROAR" then fail(ctx .. ": invalid feral form anim " .. anim) end
            elseif cls == "WARRIOR" and WARCRY_SET[key] then
              if not WARCRY_OK[anim] then fail(ctx .. ": invalid warrior warcry anim " .. anim) end
            elseif key == cls:lower() then
              if not CLASS_INTRO_OK[anim] then fail(ctx .. ": invalid class intro anim " .. anim) end
            else
              fail(ctx .. ": unexpected anim " .. anim .. " on uncategorized key " .. key)
            end
          end

          -- Mage portal coming/opening check
          if cls == "MAGE" and PORTAL_SET[key] and type(text) == "string" then
            local low = text:lower()
            for _, bad in ipairs(ALREADY_OPEN) do
              if low:find(bad, 1, true) then
                fail(ctx .. ": portal implies already open ('" .. bad .. "'): " .. text)
              end
            end
          end

          -- Warlock summon & summoncall clarity checks
          if cls == "WARLOCK" and key == "summon" and type(text) == "string" then
            local _, said = R.split({ kind = kind, text = text })
            if not (said and #said > 0) then
              fail(ctx .. ": summon must have spoken text")
            else
              local low = said:lower()
              if not low:find("summon", 1, true) then fail(ctx .. ": summon missing 'summon': " .. said) end
              if not low:find("click", 1, true) then fail(ctx .. ": summon missing 'click': " .. said) end
              if hasT and not said:find("%%t") then fail(ctx .. ": targeted summon must name %t in spoken text: " .. text) end
            end
          end
          if cls == "WARLOCK" and key == "summoncall" and type(text) == "string" then
            local _, said = R.split({ kind = kind, text = text })
            if not (said and #said > 0) then
              fail(ctx .. ": summoncall must have spoken text")
            else
              local low = said:lower()
              if not low:find("summon", 1, true) then fail(ctx .. ": summoncall missing 'summon': " .. said) end
              if not (" " .. low .. " "):find("[^%d]1[^%d]") then fail(ctx .. ": summoncall missing standalone '1': " .. said) end
            end
          end

          classesNewTotal = classesNewTotal + 1
        end

        if honT > 0 then
          if tCount < honT then
            fail(scopeCtx .. ": expected >= " .. honT .. " targeted (%t) lines, got " .. tCount)
          end
        else
          if tCount ~= 0 then
            fail(scopeCtx .. ": expected 0 targeted (%t) lines, got " .. tCount)
          end
        end
      end
    end
  end
end
check(classesKeyTotal == 164, "Expected 164 keys in RpClasses.lua, got " .. classesKeyTotal)

-- ========================================================== 2. RpSpecSpellLines.lua ==
local EXPECTED_SPEC_SPELLS = {
  MAGE    = { specs = { "arcane", "fire", "frost" }, spells = { { "water", false }, { "food", false }, { "managem", false }, { "mage", false }, { "slowfall", false }, { "intellect", true } } },
  WARLOCK = { specs = { "affliction", "demonology", "destruction" }, spells = { { "summon", true }, { "healthstone", false }, { "soulstone", true }, { "demonarmor", false }, { "steed", false }, { "imp", false } } },
  PRIEST  = { specs = { "discipline", "holy", "shadow" }, spells = { { "fortitude", true }, { "shield", true }, { "resurrect", true }, { "spirit", true }, { "innerfire", false }, { "levitate", false } } },
  DRUID   = { specs = { "balance", "feral", "restoration" }, spells = { { "mark", true }, { "innervate", true }, { "rebirth", true }, { "revive", true }, { "thorns", true }, { "moonglade", false } } },
  SHAMAN  = { specs = { "elemental", "enhancement", "restoration" }, spells = { { "ancestral", true }, { "ghostwolf", false }, { "waterwalk", false }, { "lightningshield", false }, { "astral", false }, { "firetotem", false } } },
  PALADIN = { specs = { "holy", "protection", "retribution" }, spells = { { "redemption", true }, { "kings", true }, { "might", true }, { "wisdom", true }, { "bubble", false }, { "steed", false } } },
  HUNTER  = { specs = { "beastmastery", "marksmanship", "survival" }, spells = { { "huntersmark", false }, { "feign", false }, { "callpet", false }, { "hawk", false }, { "cheetah", false }, { "revive", false } } },
  ROGUE   = { specs = { "assassination", "combat", "subtlety" }, spells = { { "stealth", false }, { "sap", false }, { "vanish", false }, { "sprint", false }, { "lockpick", false }, { "pickpocket", false } } },
  WARRIOR = { specs = { "arms", "fury", "protection" }, spells = { { "charge", false }, { "battleshout", false }, { "demoshout", false }, { "aggro", false }, { "challenging", false }, { "intimidating", false } } },
}

-- Seed old voices from RpSpecSpellLines and RpSpecTalkLines
for cls, info in pairs(EXPECTED_SPEC_SPELLS) do
  for _, spec in ipairs(info.specs) do
    local st = SL.SPEC_LINES[cls] and SL.SPEC_LINES[cls][spec]
    if type(st) == "table" then
      for _, sp in ipairs(info.spells) do
        local byV = st[sp[1]]
        if type(byV) == "table" then
          for _, v in ipairs(OLD_VOICES) do
            if type(byV[v]) == "table" and byV[v][1] and type(byV[v][1][2]) == "string" and not globalSeen[byV[v][1][2]] then
              globalSeen[byV[v][1][2]] = "SS." .. cls .. "." .. spec .. "." .. sp[1] .. "." .. v
            end
          end
        end
      end
      for _, sit in ipairs({ "thanks", "yw", "sorry", "laugh", "wish", "welcome", "recruit" }) do
        local byV = st[sit]
        if type(byV) == "table" then
          for _, v in ipairs(OLD_VOICES) do
            if type(byV[v]) == "table" and byV[v][1] and type(byV[v][1][2]) == "string" and not globalSeen[byV[v][1][2]] then
              globalSeen[byV[v][1][2]] = "ST." .. cls .. "." .. spec .. "." .. sit .. "." .. v
            end
          end
        end
      end
    end
  end
end

local specSpellNewTotal = 0
for cls, info in pairs(EXPECTED_SPEC_SPELLS) do
  for _, spec in ipairs(info.specs) do
    local specTbl = SL.SPEC_LINES[cls] and SL.SPEC_LINES[cls][spec]
    check(type(specTbl) == "table", "Missing SL.SPEC_LINES." .. cls .. "." .. spec)
    for _, sp in ipairs(info.spells) do
      local spellKey, targeted = sp[1], sp[2]
      local byV = specTbl[spellKey]
      check(type(byV) == "table", "Missing spec spell " .. cls .. "." .. spec .. "." .. spellKey)
      for _, voice in ipairs(NEW_VOICES) do
        local ctx = "SS." .. cls .. "." .. spec .. "." .. spellKey .. "." .. voice
        local list = byV[voice]
        if type(list) ~= "table" or #list ~= 1 then
          fail(ctx .. ": expected 1 line, got " .. tostring(type(list) == "table" and #list or 0))
        else
          local e = list[1]
          local kind, text, anim = e[1], e[2], e[3]
          local tCount = type(text) == "string" and select(2, text:gsub("%%t", "")) or 0
          if targeted and tCount < 1 then fail(ctx .. ": targeted spec spell missing %t: " .. tostring(text)) end
          if not targeted and tCount > 0 then fail(ctx .. ": untargeted spec spell has %t: " .. tostring(text)) end
          auditEntry(ctx, kind, text, anim, targeted)
          if cls == "WARLOCK" and spellKey == "summon" and type(text) == "string" then
            local _, said = R.split({ kind = kind, text = text })
            if not (said and #said > 0) then fail(ctx .. ": summon missing spoken text")
            else
              local low = said:lower()
              if not said:find("%%t") then fail(ctx .. ": summon spoken text missing %t: " .. said) end
              if not low:find("summon", 1, true) then fail(ctx .. ": summon spoken text missing 'summon': " .. said) end
              if not low:find("click", 1, true) then fail(ctx .. ": summon spoken text missing 'click': " .. said) end
            end
            if anim ~= nil and not SUMMON_OK[anim] then fail(ctx .. ": invalid summon anim " .. anim) end
          end
          specSpellNewTotal = specSpellNewTotal + 1
        end
      end
    end
  end
end
check(specSpellNewTotal == 972, "Expected 972 new spec spell lines, got " .. specSpellNewTotal)

-- =========================================================== 3. RpSpecTalkLines.lua ==
local TALK_SITS = {
  { "thanks", true }, { "yw", true }, { "sorry", false },
  { "laugh", false }, { "wish", false }, { "welcome", true }, { "recruit", false },
}
local specTalkNewTotal = 0
for cls, info in pairs(EXPECTED_SPEC_SPELLS) do
  for _, spec in ipairs(info.specs) do
    local specTbl = SL.SPEC_LINES[cls][spec]
    for _, sitInfo in ipairs(TALK_SITS) do
      local sitKey, targeted = sitInfo[1], sitInfo[2]
      local byV = specTbl[sitKey]
      check(type(byV) == "table", "Missing spec talk " .. cls .. "." .. spec .. "." .. sitKey)
      for _, voice in ipairs(NEW_VOICES) do
        local ctx = "ST." .. cls .. "." .. spec .. "." .. sitKey .. "." .. voice
        local list = byV[voice]
        if type(list) ~= "table" or #list ~= 1 then
          fail(ctx .. ": expected 1 line, got " .. tostring(type(list) == "table" and #list or 0))
        else
          local e = list[1]
          local kind, text, anim = e[1], e[2], e[3]
          local tCount = type(text) == "string" and select(2, text:gsub("%%t", "")) or 0
          if targeted and tCount < 1 then fail(ctx .. ": targeted spec talk missing %t: " .. tostring(text)) end
          if not targeted and tCount > 0 then fail(ctx .. ": untargeted spec talk has %t: " .. tostring(text)) end
          if anim ~= nil and not TALK_ALLOWED_ANIMS[sitKey][anim] then
            fail(ctx .. ": anim '" .. tostring(anim) .. "' not allowed on talk sit '" .. sitKey .. "'")
          end
          auditEntry(ctx, kind, text, anim, targeted)
          specTalkNewTotal = specTalkNewTotal + 1
        end
      end
    end
  end
end
check(specTalkNewTotal == 1134, "Expected 1,134 new spec talk lines, got " .. specTalkNewTotal)

-- Standalone load & idempotence for RpSpecSpellLines & RpSpecTalkLines
do
  local freshNs = {}
  assert(loadfile("addon/FantasyForce/RpSpecSpellLines.lua", "t", C.env))("FantasyForce", freshNs)
  assert(loadfile("addon/FantasyForce/RpSpecTalkLines.lua", "t", C.env))("FantasyForce", freshNs)
  check(freshNs.RpSpecLines.SPEC_LINES.MAGE.arcane.water.explorer ~= nil, "Standalone load populates new voices in RpSpecSpellLines")
  check(freshNs.RpSpecLines.SPEC_LINES.MAGE.arcane.thanks.humble ~= nil, "Standalone load populates new voices in RpSpecTalkLines")
  -- Reload idempotence
  assert(loadfile("addon/FantasyForce/RpSpecSpellLines.lua", "t", C.env))("FantasyForce", freshNs)
  assert(loadfile("addon/FantasyForce/RpSpecTalkLines.lua", "t", C.env))("FantasyForce", freshNs)
  check(#freshNs.RpSpecLines.SPEC_LINES.MAGE.arcane.water.explorer == 1, "RpSpecSpellLines reload is idempotent")
  check(#freshNs.RpSpecLines.SPEC_LINES.MAGE.arcane.thanks.humble == 1, "RpSpecTalkLines reload is idempotent")
end

-- Zero taint / blocked actions
check(#C.blocked == 0, "Zero ADDON_ACTION_BLOCKED: " .. table.concat(C.blocked, "; "))
check(#FakeGame.tainted(C) == 0, "Zero Blizzard frame/global taint: " .. table.concat(FakeGame.tainted(C), "; "))

if #errors > 0 then
  error("v46-voices-classes audit found " .. #errors .. "+ issue(s):\n  " .. table.concat(errors, "\n  "))
end

print(string.format(
  "v46-voices-classes: PASS (RpClasses=+%d across %d keys, RpSpecSpellLines=+%d, RpSpecTalkLines=+%d, total=+%d, maxExpanded=%dB, maxOutgoing=%dB)",
  classesNewTotal, classesKeyTotal, specSpellNewTotal, specTalkNewTotal,
  classesNewTotal + specSpellNewTotal + specTalkNewTotal, maxExpandedLen, maxOutgoingLen
))
