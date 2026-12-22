-- FantasyForce v46 — 6 New RP Voices (explorer, refined, eccentric, zealous, grizzled, humble)
-- Comprehensive content, formatting, accent-shaping, and byte-budget audit across:
--   1. RpTradeAd.lua (TA.VOICE_LINES & TA.MAGE_VOICE_LINES)
--   2. RpEnemyLore.lua (49 EL.BOSSES, EL.RANKS, 12 EL.TYPES, EL.UNTARGETED)
--   3. RpBossLootDB.lua (BL.DROP_LINES wish/lore/battle + 78 BL.EXTRA_LORE bosses)
--   4. RpForeverBossDB.lua (84 FB.LORE bosses)
--   5. RpContextLines.lua (CL.LEVEL_LINES 3x10, CL.VENDOR_LINES 5x4, CL.TITLE_LINES 4x10)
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

local c = FakeGame.newClient({
  name = "Zuljin Ashtusk",
  class = "MAGE",
  race = { "Troll", "Troll" },
  faction = "Horde",
  level = 60,
  sources = SOURCES,
  db = {},
  charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
  hardware = true,
  bindingsXml = BINDINGS_XML,
  time = function() return now end,
  now = function() return now end,
  after = after,
  roster = function() return { { name = "Zuljin Ashtusk", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
})
c.fire("PLAYER_LOGIN")
c.fire("GUILD_ROSTER_UPDATE")
run(30)

local V = c.ns.RpVoices
local R = c.ns.RpLines
local CL = c.ns.RpContextLines
local EL = c.ns.RpEnemyLore
local BL = c.ns.RpBossLootDB
local FB = c.ns.RpForeverBossDB
local TA = c.ns.rpTradeAd

local NEW_VOICES = { "explorer", "refined", "eccentric", "zealous", "grizzled", "humble" }
local ALL_VOICES = {
  "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual",
  "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}
local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
local ANIM_OK = {}
for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
local ALLOWED_LORE_ANIMS = { POINT = true, ROAR = true, SALUTE = true, NOD = true, CHEER = true }
local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
local VALID_TOKENS = {}
for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
VALID_TOKENS.spec = true
VALID_TOKENS.school = true

local GENDERED = {
  "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
  "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
  "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
  "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
  "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
  "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  "[Gg]entleman", "[Gg]entlemanly", "[Mm]an", "[Ww]oman",
}
local QUOTE = '"'
local TARGET28 = "High Inquisitor Whitemane Sr"
local LONG_LINK = "|cffa335ee|Hitem:19364::::::::60:::::|h[Ashkandi, Greatsword of the Brotherhood]|h|r"
local LONG_NAME = "Alexstrasza"
local LONG_TITLE = {
  title = "Guardian of Cenarius",
  titled = "Alexstrasza, Guardian of Cenarius",
  bucket = "soldier",
}

local function checkAscii(where, text)
  for b = 1, #text do
    local code = string.byte(text, b)
    check(code >= 32 and code <= 126, where .. ": pure 7-bit printable ASCII only (byte " .. code .. "): " .. text)
  end
end

local function checkGenderNeutral(where, text)
  local padded = " " .. text .. " "
  for _, pat in ipairs(GENDERED) do
    check(not padded:find("[^%a']" .. pat .. "[^%a']"), where .. ": gender-neutral violation (" .. pat .. "): " .. text)
  end
end

local function checkEmoteFormat(where, kind, text)
  if kind == "emote" then
    check(text:match("^%l"), where .. ": emote must start lowercase: " .. text)
    local q = select(2, text:gsub(QUOTE, ""))
    check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), where .. ": balanced emote quotes ending with quote: " .. text)
  end
end

local function checkAnim(where, anim, loreOnly)
  if anim ~= nil then
    check(type(anim) == "string" and anim == anim:upper(), where .. ": uppercase anim: " .. tostring(anim))
    check(not BAD_ANIM[anim], where .. ": banned TALK anim: " .. tostring(anim))
    check(ANIM_OK[anim], where .. ": anim must be in R.ANIMS: " .. tostring(anim))
    if loreOnly then
      check(ALLOWED_LORE_ANIMS[anim], where .. ": lore pool requires ALLOWED_LORE_ANIMS: " .. tostring(anim))
    end
  end
end

-- ================================================================ PART 0 ==
-- Raw file 7-bit ASCII verification on the 4 pure-ASCII data modules
-- (RpTradeAd.lua VOICE_LINES & MAGE_VOICE_LINES are byte-audited in Part 1)
do
  local TARGET_FILES = {
    ["RpEnemyLore.lua"] = true,
    ["RpBossLootDB.lua"] = true,
    ["RpForeverBossDB.lua"] = true,
    ["RpContextLines.lua"] = true,
  }
  local checkedFiles = 0
  for i, name in ipairs(ADDON_FILES) do
    if TARGET_FILES[name] then
      checkedFiles = checkedFiles + 1
      local raw = ADDON_SOURCES[i]
      check(type(raw) == "string" and #raw > 1000, name .. " source present")
      for b = 1, #raw do
        local code = string.byte(raw, b)
        check(code == 9 or code == 10 or code == 13 or (code >= 32 and code <= 126),
          name .. " must be pure 7-bit ASCII (found byte " .. code .. " at offset " .. b .. ")")
      end
    end
  end
  check(checkedFiles == 4, "verified raw 7-bit ASCII on all 4 pure-ASCII data files, got " .. checkedFiles)
end

-- ================================================================ PART 1 ==
-- RpTradeAd.lua: TA.VOICE_LINES & TA.MAGE_VOICE_LINES across all 6 new voices
do
  check(type(TA) == "table", "ns.rpTradeAd exported")
  local seenTrade = {}
  local tradeCount, mageCount = 0, 0

  for _, v in ipairs(ALL_VOICES) do
    local lines = TA.VOICE_LINES[v]
    check(type(lines) == "table" and #lines >= 4, "TA.VOICE_LINES." .. v .. " has >= 4 lines, got " .. tostring(lines and #lines))
    for i, tpl in ipairs(lines) do
      local where = "TA.VOICE_LINES." .. v .. "[" .. i .. "]"
      check(type(tpl.lead) == "string" and tpl.lead ~= "", where .. ": non-empty lead")
      check(type(tpl.tail) == "string" and tpl.tail ~= "", where .. ": non-empty tail")
      local both = tpl.lead .. " " .. tpl.tail
      check(not seenTrade[both], where .. ": duplicate trade ad (" .. tostring(seenTrade[both]) .. "): " .. both)
      seenTrade[both] = where
      checkAscii(where, both)
      checkGenderNeutral(where, both)
      check(not both:upper():find("TALK", 1, true), where .. ": zero TALK anim tokens")
      for tok in both:gmatch("{(%a+)}") do
        check(VALID_TOKENS[tok:lower()], where .. ": unknown token {" .. tok .. "}: " .. both)
      end
      for _, race in ipairs(RACES) do
        for _, strg in ipairs({ "light", "thick" }) do
          local sLead = V.make(tpl.lead, race, strg, "Human")
          local sTail = V.make(tpl.tail, race, strg, "Human")
          check(not sLead:find("[{}]") and not sTail:find("[{}]"), where .. " (" .. race .. "/" .. strg .. "): unresolved braces")
          checkAscii(where .. " shaped", sLead .. " " .. sTail)
        end
      end
    end
  end
  for _, v in ipairs(NEW_VOICES) do tradeCount = tradeCount + #TA.VOICE_LINES[v] end
  check(tradeCount == 24, "6 new voices x 4 TA.VOICE_LINES = 24, got " .. tradeCount)

  local seenMage = {}
  for _, v in ipairs(ALL_VOICES) do
    local lines = TA.MAGE_VOICE_LINES[v]
    check(type(lines) == "table" and #lines >= 4, "TA.MAGE_VOICE_LINES." .. v .. " has >= 4 lines, got " .. tostring(lines and #lines))
    for i, tpl in ipairs(lines) do
      local where = "TA.MAGE_VOICE_LINES." .. v .. "[" .. i .. "]"
      check(type(tpl.lead) == "string" and tpl.lead ~= "", where .. ": non-empty lead")
      check(type(tpl.tail) == "string" and tpl.tail ~= "", where .. ": non-empty tail")
      local both = tpl.lead .. " " .. tpl.tail
      check(not seenMage[both], where .. ": duplicate mage ad (" .. tostring(seenMage[both]) .. "): " .. both)
      seenMage[both] = where
      checkAscii(where, both)
      checkGenderNeutral(where, both)
      check(not both:upper():find("TALK", 1, true), where .. ": zero TALK anim tokens")
      for tok in both:gmatch("{(%a+)}") do
        check(VALID_TOKENS[tok:lower()], where .. ": unknown token {" .. tok .. "}: " .. both)
      end
      for _, race in ipairs(RACES) do
        for _, strg in ipairs({ "light", "thick" }) do
          local sLead = V.make(tpl.lead, race, strg, "Human")
          local sTail = V.make(tpl.tail, race, strg, "Human")
          check(not sLead:find("[{}]") and not sTail:find("[{}]"), where .. " (" .. race .. "/" .. strg .. "): unresolved braces")
          checkAscii(where .. " shaped", sLead .. " " .. sTail)
        end
      end
    end
  end
  for _, v in ipairs(NEW_VOICES) do mageCount = mageCount + #TA.MAGE_VOICE_LINES[v] end
  check(mageCount == 24, "6 new voices x 4 TA.MAGE_VOICE_LINES = 24, got " .. mageCount)
end

-- ================================================================ PART 2 ==
-- RpEnemyLore.lua + RpBossLootDB.lua EXTRA_LORE + RpForeverBossDB.lua FB.LORE
-- Exhaustive audit across ALL 211 bosses (49 core + 78 Classic extra + 84 Forever),
-- EL.RANKS (worldboss, rare), EL.TYPES (12), and EL.UNTARGETED for all 6 new voices.
do
  local seenLore = {}
  -- Seed with existing 7 voices so no new line duplicates any existing line either
  for bossKey, byVoice in pairs(EL.BOSSES) do
    for _, v in ipairs({ "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }) do
      for i, e in ipairs(byVoice[v] or {}) do
        seenLore[e[2]] = "EL.BOSSES." .. bossKey .. "." .. v .. "[" .. i .. "]"
      end
    end
  end

  local function auditLoreEntry(where, e, requireTarget)
    local kind, text, anim = e[1], e[2], e[3]
    check(kind == "say" or kind == "emote", where .. ": kind must be say or emote")
    check(type(text) == "string" and text ~= "", where .. ": non-empty text")
    check(not seenLore[text], where .. ": duplicate line (also in " .. tostring(seenLore[text]) .. "): " .. text)
    seenLore[text] = where
    if requireTarget == true then
      check(text:find("%%t") ~= nil, where .. ": must contain %t: " .. text)
    elseif requireTarget == false then
      check(text:find("%%t") == nil, where .. ": untargeted line must not contain %t: " .. text)
    end
    checkAscii(where, text)
    for tok in text:gmatch("{(%a+)}") do
      check(VALID_TOKENS[tok:lower()], where .. ": unknown token {" .. tok .. "}: " .. text)
    end
    checkGenderNeutral(where, text)
    checkEmoteFormat(where, kind, text)
    checkAnim(where, anim, true)

    for _, race in ipairs(RACES) do
      for _, strg in ipairs({ "light", "thick" }) do
        local shaped = V.make(text, race, strg, "Human")
        check(not shaped:find("[{}]"), where .. " (" .. race .. "/" .. strg .. "): unresolved token: " .. shaped)
        checkAscii(where .. " (" .. race .. "/" .. strg .. ")", shaped)
        local expanded = R.withTarget(shaped, TARGET28)
        check(#expanded <= R.LIMIT, where .. " (" .. race .. "/" .. strg .. "): <= 253B (got " .. #expanded .. "): " .. expanded)
        local lineObj = { kind = kind, text = expanded, anim = anim }
        for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
          local out = R.outgoing(lineObj, chatType, false, false)
          check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT),
            where .. " (" .. race .. "/" .. strg .. "/" .. chatType .. "): single <= 255B (got " .. tostring(out[1] and #out[1].text) .. ")")
        end
      end
    end
  end

  -- All EL.BOSSES (49 core + 78 BL.EXTRA_LORE + 84 FB.LORE = 211 bosses!)
  local bossCount, newBossLines = 0, 0
  for bossKey, byVoice in pairs(EL.BOSSES) do
    bossCount = bossCount + 1
    for _, v in ipairs(NEW_VOICES) do
      local list = byVoice[v]
      check(type(list) == "table" and #list >= 1, "EL.BOSSES." .. bossKey .. "." .. v .. " has >= 1 line")
      for i, e in ipairs(list) do
        newBossLines = newBossLines + 1
        auditLoreEntry("EL.BOSSES." .. bossKey .. "." .. v .. "[" .. i .. "]", e, nil)
      end
    end
  end
  -- R2 E-4 added the 33 bosses that had no lore (each with the 6 newer voices too).
  check(bossCount == 244, "EL.BOSSES total = 244 (49 core + 78 extra + 84 forever + 33 R2), got " .. bossCount)
  check(newBossLines == 244 * 6, "244 bosses x 6 new voices = 1464 lines, got " .. newBossLines)

  -- Confirm BL.EXTRA_LORE (78) and FB.LORE (84) counts explicitly
  local blExtraCount = 0
  for key, byVoice in pairs(BL.EXTRA_LORE) do
    blExtraCount = blExtraCount + 1
    for _, v in ipairs(NEW_VOICES) do
      check(type(byVoice[v]) == "table" and #byVoice[v] >= 1, "BL.EXTRA_LORE." .. key .. "." .. v .. " present")
    end
  end
  check(blExtraCount == 78, "BL.EXTRA_LORE has 78 bosses, got " .. blExtraCount)

  local fbLoreCount = 0
  for key, byVoice in pairs(FB.LORE) do
    fbLoreCount = fbLoreCount + 1
    for _, v in ipairs(NEW_VOICES) do
      check(type(byVoice[v]) == "table" and #byVoice[v] >= 1, "FB.LORE." .. key .. "." .. v .. " present")
    end
  end
  check(fbLoreCount == 84, "FB.LORE has 84 bosses, got " .. fbLoreCount)

  -- EL.RANKS (worldboss, rare)
  local rankLines = 0
  for _, rank in ipairs({ "worldboss", "rare" }) do
    local byVoice = EL.RANKS[rank]
    check(type(byVoice) == "table", "EL.RANKS." .. rank .. " exists")
    for _, v in ipairs(NEW_VOICES) do
      local list = byVoice[v]
      check(type(list) == "table" and #list >= 2, "EL.RANKS." .. rank .. "." .. v .. " has >= 2 lines")
      for i, e in ipairs(list) do
        rankLines = rankLines + 1
        auditLoreEntry("EL.RANKS." .. rank .. "." .. v .. "[" .. i .. "]", e, true)
      end
    end
  end
  check(rankLines == 24, "EL.RANKS 2 x 6 x 2 = 24 new lines, got " .. rankLines)

  -- EL.TYPES (all 12 enemy types)
  local typeCount, typeLines = 0, 0
  for tKey, byVoice in pairs(EL.TYPES) do
    typeCount = typeCount + 1
    for _, v in ipairs(NEW_VOICES) do
      local list = byVoice[v]
      check(type(list) == "table" and #list >= 2, "EL.TYPES." .. tKey .. "." .. v .. " has >= 2 lines")
      for i, e in ipairs(list) do
        typeLines = typeLines + 1
        auditLoreEntry("EL.TYPES." .. tKey .. "." .. v .. "[" .. i .. "]", e, true)
      end
    end
  end
  check(typeCount == 12, "EL.TYPES has 12 types, got " .. typeCount)
  check(typeLines == 144, "EL.TYPES 12 x 6 x 2 = 144 new lines, got " .. typeLines)

  -- EL.UNTARGETED
  local untLines = 0
  for _, v in ipairs(NEW_VOICES) do
    local list = EL.UNTARGETED[v]
    check(type(list) == "table" and #list >= 6, "EL.UNTARGETED." .. v .. " has >= 6 lines, got " .. tostring(list and #list))
    for i, e in ipairs(list) do
      untLines = untLines + 1
      auditLoreEntry("EL.UNTARGETED." .. v .. "[" .. i .. "]", e, false)
    end
  end
  check(untLines == 36, "EL.UNTARGETED 6 x 6 = 36 new lines, got " .. untLines)
end

-- ================================================================ PART 3 ==
-- RpBossLootDB.lua: BL.DROP_LINES (6 new voices x 3 kinds x 4 lines = 72)
do
  local seenDrop = {}
  local dropCount = 0
  for _, v in ipairs(ALL_VOICES) do
    local byKind = BL.DROP_LINES[v]
    check(type(byKind) == "table", "BL.DROP_LINES." .. v .. " exists")
    for _, k in ipairs({ "wish", "lore", "battle" }) do
      local list = byKind[k]
      check(type(list) == "table" and #list >= 3, "BL.DROP_LINES." .. v .. "." .. k .. " has >= 3 lines")
      for i, e in ipairs(list) do
        local where = "BL.DROP_LINES." .. v .. "." .. k .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", where .. ": say or emote")
        check(type(text) == "string" and text ~= "", where .. ": non-empty text")
        check(not seenDrop[text], where .. ": duplicate drop line (" .. tostring(seenDrop[text]) .. "): " .. text)
        seenDrop[text] = where
        check(text:find("{item}", 1, true) ~= nil, where .. ": must contain {item}: " .. text)
        check(text:find("%%t") ~= nil, where .. ": must contain %t: " .. text)
        checkAscii(where, text)
        checkGenderNeutral(where, text)
        checkEmoteFormat(where, kind, text)
        if kind == "emote" and select(2, text:gsub(QUOTE, "")) == 2 then
          local _, said = R.split({ kind = kind, text = text })
          check(said and said:find("{item}", 1, true) ~= nil,
            where .. ": combo emote must keep {item} inside quoted speech: " .. text)
        end
        checkAnim(where, anim, false)
        for tok in text:gmatch("{(%a+)}") do
          local low = tok:lower()
          check(VALID_TOKENS[low] or low == "item", where .. ": unknown token {" .. tok .. "}: " .. text)
        end
        for _, race in ipairs(RACES) do
          for _, strg in ipairs({ "light", "thick" }) do
            local shaped = V.make(text, race, strg, "Human")
            check(shaped:find("{item}", 1, true) ~= nil, where .. " (" .. race .. "/" .. strg .. "): {item} preserved")
            local withBoss = R.withTarget(shaped, TARGET28)
            local withLink = BL.applyItem(withBoss, { id = 19364, name = "Ashkandi, Greatsword of the Brotherhood" }, LONG_LINK)
            check(not withLink:find("[{}]"), where .. " (" .. race .. "/" .. strg .. "): no unresolved braces: " .. withLink)
            check(#withLink <= R.LIMIT, where .. " (" .. race .. "/" .. strg .. "): <= 253B with link (got " .. #withLink .. "): " .. withLink)
            local lineObj = { kind = kind, text = withLink, anim = anim }
            for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
              local out = R.outgoing(lineObj, chatType, false, false)
              check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT),
                where .. " (" .. race .. "/" .. strg .. "/" .. chatType .. "): single <= 255B (got " .. tostring(out[1] and #out[1].text) .. ")")
            end
          end
        end
      end
    end
  end
  for _, v in ipairs(NEW_VOICES) do
    for _, k in ipairs({ "wish", "lore", "battle" }) do
      check(#BL.DROP_LINES[v][k] == 4, "BL.DROP_LINES." .. v .. "." .. k .. " has 4 lines")
      dropCount = dropCount + #BL.DROP_LINES[v][k]
    end
  end
  check(dropCount == 72, "BL.DROP_LINES 6 x 3 x 4 = 72 new lines, got " .. dropCount)
end

-- ================================================================ PART 4 ==
-- RpContextLines.lua: LEVEL_LINES (3x10), VENDOR_LINES (5x4), TITLE_LINES (4x10)
do
  local seenCtx = {}
  -- Seed existing 7 voices for global uniqueness
  local OLD_VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  for tier, byKind in pairs(CL.LEVEL_LINES) do
    for kind, byVoice in pairs(byKind) do
      for _, v in ipairs(OLD_VOICES) do
        for i, e in ipairs(byVoice[v] or {}) do seenCtx[e[2]] = "LEVEL." .. tier .. "." .. kind .. "." .. v .. "[" .. i .. "]" end
      end
    end
  end
  for kind, byVoice in pairs(CL.VENDOR_LINES) do
    for _, v in ipairs(OLD_VOICES) do
      for i, e in ipairs(byVoice[v] or {}) do seenCtx[e[2]] = "VENDOR." .. kind .. "." .. v .. "[" .. i .. "]" end
    end
  end
  for bucket, byKind in pairs(CL.TITLE_LINES) do
    for kind, byVoice in pairs(byKind) do
      for _, v in ipairs(OLD_VOICES) do
        for i, e in ipairs(byVoice[v] or {}) do seenCtx[e[2]] = "TITLE." .. bucket .. "." .. kind .. "." .. v .. "[" .. i .. "]" end
      end
    end
  end

  local function auditContextEntry(where, e, mode)
    local kind, text, anim = e[1], e[2], e[3]
    check(kind == "say" or kind == "emote", where .. ": say or emote")
    check(type(text) == "string" and text ~= "", where .. ": non-empty text")
    check(not seenCtx[text], where .. ": duplicate context line (" .. tostring(seenCtx[text]) .. "): " .. text)
    seenCtx[text] = where
    checkAscii(where, text)
    checkGenderNeutral(where, text)
    checkEmoteFormat(where, kind, text)
    checkAnim(where, anim, false)

    if mode == "level" then
      check(text:find("%%t") ~= nil, where .. ": level line must contain %t: " .. text)
    elseif mode == "title" then
      local hasTitled = text:find("{titled}", 1, true) ~= nil
      local hasTitle = text:find("{title}", 1, true) ~= nil
      local hasT = text:find("%%t") ~= nil
      check(hasTitled or (hasTitle and hasT), where .. ": title line must use {titled} or ({title}+%t): " .. text)
      check(not (" " .. text):lower():find("[^%a]a {title}", 1, false), where .. ": avoid 'a {title}' vowel mismatch: " .. text)
      check(not text:find("{titled}'s", 1, true), where .. ": avoid '{titled}'s': " .. text)
    end

    for _, race in ipairs(RACES) do
      for _, strg in ipairs({ "light", "thick" }) do
        local shaped = V.make(text, race, strg, "Human")
        local expanded = (mode == "title") and R.withTarget(shaped, LONG_NAME, LONG_TITLE) or R.withTarget(shaped, TARGET28)
        check(not expanded:find("[{}]"), where .. " (" .. race .. "/" .. strg .. "): unresolved token: " .. expanded)
        check(not expanded:find("%%t"), where .. " (" .. race .. "/" .. strg .. "): unresolved %t: " .. expanded)
        checkAscii(where .. " (" .. race .. "/" .. strg .. ")", expanded)
        check(#expanded <= R.LIMIT, where .. " (" .. race .. "/" .. strg .. "): <= 253B (got " .. #expanded .. "): " .. expanded)
        local lineObj = { kind = kind, text = shaped, anim = anim }
        check(R.problem(lineObj) == nil, where .. " (" .. race .. "/" .. strg .. "): R.problem failed: " .. tostring(R.problem(lineObj)))
        local expandedObj = { kind = kind, text = expanded, anim = anim }
        for _, chatType in ipairs({ "SAY", "PARTY", "GUILD" }) do
          local outOne = R.outgoing(expandedObj, chatType, false, true)
          check(#outOne >= 1 and #outOne <= 2 and #outOne[1].text <= 255 and (not outOne[2] or #outOne[2].text <= 255),
            where .. " (" .. race .. "/" .. strg .. "/" .. chatType .. "): single-send <= 255B (got " .. tostring(outOne[1] and #outOne[1].text) .. ")")
        end
      end
    end
  end

  -- LEVEL_LINES: 3 tiers x 10 kinds x 6 new voices x 2 lines = 360
  local levelCount = 0
  local LEVEL_KINDS = { "hello", "bye", "thanks", "yw", "grats", "wish", "rest", "welcome", "buff", "water" }
  for _, tier in ipairs({ "rookie", "veteran", "hero" }) do
    for _, k in ipairs(LEVEL_KINDS) do
      for _, v in ipairs(NEW_VOICES) do
        local list = CL.LEVEL_LINES[tier][k][v]
        check(type(list) == "table" and #list == 2, "CL.LEVEL_LINES." .. tier .. "." .. k .. "." .. v .. " must have 2 lines")
        for i, e in ipairs(list) do
          levelCount = levelCount + 1
          auditContextEntry("LEVEL." .. tier .. "." .. k .. "." .. v .. "[" .. i .. "]", e, "level")
        end
      end
    end
  end
  check(levelCount == 360, "CL.LEVEL_LINES new lines = 360, got " .. levelCount)

  -- VENDOR_LINES: 6 new voices x (4 buttons x 4 lines + Vendor's 6) = 132
  local vendorCount = 0
  for _, k in ipairs({ "hello", "thanks", "bye", "sorry", "vendor" }) do
    for _, v in ipairs(NEW_VOICES) do
      local list = CL.VENDOR_LINES[k][v]
      local want = k == "vendor" and 6 or 4 -- Vendor: 2 for any shop, then food, repair, reagent and gear
      check(type(list) == "table" and #list == want, "CL.VENDOR_LINES." .. k .. "." .. v .. " must have " .. want .. " lines")
      local named, plain = 0, 0
      for i, e in ipairs(list) do
        vendorCount = vendorCount + 1
        if e[2]:find("%%t") then named = named + 1 else plain = plain + 1 end
        auditContextEntry("VENDOR." .. k .. "." .. v .. "[" .. i .. "]", e, "vendor")
      end
      check(named >= 2 and plain >= 2 and (k == "vendor" or named == 2), "CL.VENDOR_LINES." .. k .. "." .. v .. " must have 2 %t + 2 plain, got " .. named .. "/" .. plain)
    end
  end
  check(vendorCount == 132, "CL.VENDOR_LINES new lines = 132, got " .. vendorCount)

  -- TITLE_LINES: 4 buckets x 10 kinds x 6 new voices x 2 lines = 480
  local titleCount = 0
  local TITLE_KINDS = { "hello", "bye", "thanks", "yw", "grats", "wish", "rest", "onward", "welcome", "buff" }
  for _, bucket in ipairs({ "warlord", "soldier", "craft", "general" }) do
    for _, k in ipairs(TITLE_KINDS) do
      for _, v in ipairs(NEW_VOICES) do
        local list = CL.TITLE_LINES[bucket][k][v]
        check(type(list) == "table" and #list == 2, "CL.TITLE_LINES." .. bucket .. "." .. k .. "." .. v .. " must have 2 lines")
        for i, e in ipairs(list) do
          titleCount = titleCount + 1
          auditContextEntry("TITLE." .. bucket .. "." .. k .. "." .. v .. "[" .. i .. "]", e, "title")
        end
      end
    end
  end
  check(titleCount == 480, "CL.TITLE_LINES new lines = 480, got " .. titleCount)
end
