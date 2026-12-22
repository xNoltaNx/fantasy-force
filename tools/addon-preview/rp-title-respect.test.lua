-- FantasyForce Build 42: Target Player Title-Respect RP.
-- Covers:
-- 1. Secret-safe rp.extractTitle(name, pvpName) for prefix, comma-suffix, of/the-suffix, bare-suffix, untitled,
--    name-substring edge cases, and issecretvalue guards.
-- 2. In-game rp.targetTitleFor(sit) player/NPC/self/hostile/smart-buff/secret guards.
-- 3. Pure R.titleBucket(title) classification across warlord, soldier, craft, general, collision overrides, and secrets.
-- 4. Exhaustive 560-line audit of CL.TITLE_LINES (4 buckets x 10 situations x 7 voices x 2 lines): counts, uniqueness
--    across all of RpContextLines, pure 7-bit ASCII, gender-neutral, contextual DoEmotes only, thick accent <= 253B
--    with 30-char {titled}, R.outgoing <= 255B on SAY/PARTY/GUILD (default & single), zero unresolved tokens.
-- 5. R.named / R.withTarget token expansion & safe fallbacks, R.next priority & @title:<bucket> shuffle-bag dedupe,
--    end-to-end rp.send across prefix/suffix titles, zero taint, zero blocked actions.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1794000000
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
  local opts = { name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    level = 60, sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "honorable" }, rpRest = 0 },
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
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

local MAGE = { ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true }
local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" }, { known = MAGE })
-- whole pools are counted here: with the weapon not known, no line is left out for it (rp-context-smart.test.lua tests that)
Z.ns.rpContextSmart.equipment = function() return { kind = "unknown" } end
local V, R, CL, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpContextLines, Z.ns.rp

check(type(CL) == "table" and type(CL.TITLE_LINES) == "table", "CL.TITLE_LINES exported")
check(type(R.titleBucket) == "function", "R.titleBucket exported")
check(R.TITLE_CHANCE == 0.35, "R.TITLE_CHANCE is 0.35, got " .. tostring(R.TITLE_CHANCE))
check(type(R.TITLE_KIND) == "table", "R.TITLE_KIND exported")
check(type(V.titleLines) == "function", "V.titleLines exported")
check(type(rp.extractTitle) == "function", "rp.extractTitle exported")
check(type(rp.targetTitleFor) == "function", "rp.targetTitleFor exported")

-- ================================================================ PART 1 ==
-- Pure rp.extractTitle(name, pvpName) tests
do
  -- Prefix titles
  local t1 = rp.extractTitle("Thrall", "High Warlord Thrall")
  check(t1 and t1.title == "High Warlord" and t1.pos == "prefix" and t1.titled == "High Warlord Thrall" and t1.bucket == "warlord",
    "prefix High Warlord Thrall")

  local t2 = rp.extractTitle("Thrall", "Salty Thrall")
  check(t2 and t2.title == "Salty" and t2.pos == "prefix" and t2.titled == "Salty Thrall" and t2.bucket == "craft",
    "prefix Salty Thrall")

  local t3 = rp.extractTitle("Thrall", "Scout Thrall")
  check(t3 and t3.title == "Scout" and t3.pos == "prefix" and t3.titled == "Scout Thrall" and t3.bucket == "soldier",
    "prefix Scout Thrall")

  -- Suffix comma titles
  local t4 = rp.extractTitle("Thrall", "Thrall, Hand of A'dal")
  check(t4 and t4.title == "Hand of A'dal" and t4.pos == "suffix" and t4.titled == "Thrall, Hand of A'dal" and t4.bucket == "warlord",
    "comma suffix Hand of A'dal")

  local t5 = rp.extractTitle("Thrall", "Thrall, Guardian of Cenarius")
  check(t5 and t5.title == "Guardian of Cenarius" and t5.pos == "suffix" and t5.titled == "Thrall, Guardian of Cenarius" and t5.bucket == "soldier",
    "comma suffix Guardian of Cenarius")

  -- Suffix of / the titles (normalized clean bare {title} + full respectful {titled})
  local t6 = rp.extractTitle("Thrall", "Thrall of the Horde")
  check(t6 and t6.title == "Horde" and t6.raw == "of the Horde" and t6.pos == "suffix" and t6.titled == "Thrall of the Horde" and t6.bucket == "general",
    "suffix of the Horde")

  local t7 = rp.extractTitle("Thrall", "Thrall the Explorer")
  check(t7 and t7.title == "Explorer" and t7.raw == "the Explorer" and t7.pos == "suffix" and t7.titled == "Thrall the Explorer" and t7.bucket == "craft",
    "suffix the Explorer")

  local t8 = rp.extractTitle("Thrall", "Thrall of Orgrimmar")
  check(t8 and t8.title == "Orgrimmar" and t8.raw == "of Orgrimmar" and t8.pos == "suffix" and t8.titled == "Thrall of Orgrimmar" and t8.bucket == "general",
    "suffix of Orgrimmar")

  local t9 = rp.extractTitle("Thrall", "Thrall the Kingslayer")
  check(t9 and t9.title == "Kingslayer" and t9.raw == "the Kingslayer" and t9.pos == "suffix" and t9.titled == "Thrall the Kingslayer" and t9.bucket == "warlord",
    "suffix the Kingslayer")

  local t10 = rp.extractTitle("Thrall", "Thrall Jenkins")
  check(t10 and t10.title == "Jenkins" and t10.pos == "suffix" and t10.titled == "Thrall Jenkins" and t10.bucket == "craft",
    "bare suffix Jenkins")

  -- Name-inside-title boundary safety
  local t11 = rp.extractTitle("War", "High Warlord War")
  check(t11 and t11.title == "High Warlord" and t11.pos == "prefix" and t11.titled == "High Warlord War",
    "name substring inside prefix title handled cleanly")

  check(rp.extractTitle("Thrall", "Thrallson") == nil, "partial prefix name match returns nil")
  check(rp.extractTitle("Thrall", "SuperThrall") == nil, "partial suffix name match returns nil")

  -- Untitled / empty / invalid
  check(rp.extractTitle("Thrall", "Thrall") == nil, "untitled player returns nil")
  check(rp.extractTitle("Thrall", "  Thrall  ") == nil, "whitespace-padded untitled player returns nil")
  check(rp.extractTitle("Thrall", "Thrall, ") == nil, "empty comma suffix returns nil")
  check(rp.extractTitle("", "High Warlord Thrall") == nil, "empty name returns nil")
  check(rp.extractTitle("Thrall", "") == nil, "empty pvpName returns nil")
  check(rp.extractTitle(nil, "High Warlord Thrall") == nil, "nil name returns nil")
  check(rp.extractTitle("Thrall", nil) == nil, "nil pvpName returns nil")
  check(rp.extractTitle(123, "High Warlord Thrall") == nil, "non-string name returns nil")
  check(rp.extractTitle("Thrall", 123) == nil, "non-string pvpName returns nil")

  -- Secret value guards
  local sec = {}
  local prevSecret = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == sec end
  check(rp.extractTitle(sec, "High Warlord Thrall") == nil, "secret name returns nil")
  check(rp.extractTitle("Thrall", sec) == nil, "secret pvpName returns nil")
  Z.env.issecretvalue = prevSecret
end

-- ================================================================ PART 2 ==
-- Pure R.titleBucket(title) classification across all 4 buckets + secrets
do
  local warlordSamples = {
    "High Warlord", "Warlord", "General", "Lieutenant General", "Champion", "Centurion", "Legionnaire",
    "Blood Guard", "Stone Guard", "Grand Marshal", "Field Marshal", "Marshal", "Commander", "Lieutenant Commander",
    "Knight-Champion", "Knight-Captain", "Scarab Lord", "Gladiator", "Conqueror", "Justicar", "Vanquisher",
    "Hand of A'dal", "Champion of the Naaru", "Immortal", "Undying", "Kingslayer", "Bane of the Fallen King",
    "Herald of the Titans", "Celestial Defender", "Death's Demise", "Obsidian Slayer", "Grand Crusader",
  }
  for _, s in ipairs(warlordSamples) do
    check(R.titleBucket(s) == "warlord", "warlord bucket for '" .. s .. "', got " .. tostring(R.titleBucket(s)))
  end

  local soldierSamples = {
    "Scout", "Grunt", "Sergeant", "Senior Sergeant", "First Sergeant", "Master Sergeant", "Private", "Corporal",
    "Knight", "Knight-Lieutenant", "Crusader", "Argent Defender", "Guardian of Cenarius", "Warden", "Sentinel",
    "Defender", "Challenger", "Rival", "Duelist",
  }
  for _, s in ipairs(soldierSamples) do
    check(R.titleBucket(s) == "soldier", "soldier bucket for '" .. s .. "', got " .. tostring(R.titleBucket(s)))
  end

  local craftSamples = {
    "Chef", "Salty", "Jenkins", "Explorer", "Loremaster", "Ambassador", "Diplomat", "Patron", "Matron", "Noble",
    "Merrymaker", "Brewmaster", "Flame Warden", "Flame Keeper", "Elder", "Love Fool", "Hallowed", "Pilgrim",
    "Professor", "Artisan", "Master", "Assistant Professor",
  }
  for _, s in ipairs(craftSamples) do
    check(R.titleBucket(s) == "craft", "craft bucket for '" .. s .. "', got " .. tostring(R.titleBucket(s)))
  end

  local generalSamples = {
    "Horde", "of the Horde", "Orgrimmar", "Starcaller", "Astral Walker", "Forever Pioneer", "Dragonborn", "Insane",
  }
  for _, s in ipairs(generalSamples) do
    check(R.titleBucket(s) == "general", "general bucket for '" .. s .. "', got " .. tostring(R.titleBucket(s)))
  end

  -- Case insensitivity & empty/nil/secret guards
  check(R.titleBucket("high warlord") == "warlord", "lowercase warlord match")
  check(R.titleBucket("CHEF") == "craft", "uppercase craft match")
  check(R.titleBucket("fLaMe WaRdEn") == "craft", "mixed-case Flame Warden -> craft (not soldier)")
  check(R.titleBucket("") == nil, "empty string -> nil")
  check(R.titleBucket("   ") == nil, "whitespace string -> nil")
  check(R.titleBucket(nil) == nil, "nil -> nil")
  check(R.titleBucket(42) == nil, "number -> nil")

  local sec = {}
  local prevSecret = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == sec end
  check(R.titleBucket(sec) == nil, "secret title -> nil")
  Z.env.issecretvalue = prevSecret

  -- Required R.TITLE_KIND mappings
  local expectedKinds = {
    hello = "hello", bye = "bye", thanks = "thanks", yw = "yw",
    grats = "grats", wish = "wish", rest = "rest", onward = "onward", welcome = "welcome",
    buff = "buff", water = "buff", intellect = "buff", fortitude = "buff", mark = "buff",
  }
  for k, want in pairs(expectedKinds) do
    check(R.TITLE_KIND[k] == want, "R.TITLE_KIND." .. k .. " == " .. want .. ", got " .. tostring(R.TITLE_KIND[k]))
  end
end

-- ================================================================ PART 3 ==
-- Game-side rp.targetTitleFor(sit) guards & smart-buff support
do
  local pvpMap = {}
  local origPvp = Z.env.UnitPVPName
  Z.env.UnitPVPName = function(unit)
    local name = Z.env.UnitName(unit)
    if name and pvpMap[name] ~= nil then return pvpMap[name] end
    return name
  end

  local hello = R.find(rp.list(), "hello")
  local intellect = R.find(rp.list(), "intellect")

  -- Friendly titled player target
  Z.targetName, Z.targetNpc, Z.targetHostile = "Thrall", nil, nil
  pvpMap["Thrall"] = "High Warlord Thrall"
  local info = rp.targetTitleFor(hello)
  check(info and info.title == "High Warlord" and info.bucket == "warlord" and info.titled == "High Warlord Thrall",
    "rp.targetTitleFor returns prefix warlord info")

  -- Suffix title
  pvpMap["Thrall"] = "Thrall, Hand of A'dal"
  info = rp.targetTitleFor(hello)
  check(info and info.title == "Hand of A'dal" and info.bucket == "warlord" and info.pos == "suffix",
    "rp.targetTitleFor returns comma suffix info")

  -- Untitled player target -> nil
  pvpMap["Thrall"] = "Thrall"
  check(rp.targetTitleFor(hello) == nil, "untitled player -> nil")

  -- NPC target -> nil even if UnitPVPName returns something prefixed
  pvpMap["Thrall"] = "High Warlord Thrall"
  Z.targetNpc = true
  check(rp.targetTitleFor(hello) == nil, "NPC target -> nil")
  Z.targetNpc = nil

  -- Self target -> nil
  Z.targetName = Z.name
  pvpMap[Z.name] = "High Warlord " .. Z.name
  check(rp.targetTitleFor(hello) == nil, "self target -> nil")

  -- Hostile player target -> nil
  Z.targetName, Z.targetHostile = "Thrall", true
  pvpMap["Thrall"] = "High Warlord Thrall"
  check(rp.targetTitleFor(hello) == nil, "hostile target -> nil")
  Z.targetHostile = nil

  -- No target -> nil
  Z.targetName = nil
  check(rp.targetTitleFor(hello) == nil, "nil target -> nil")

  -- Smart-buff rp.castOn party1 vs self
  Z.party = { { name = "Grom", race = { "Orc", "Orc" } } }
  pvpMap["Grom"] = "Chef Grom"
  rp.castOn = { unit = "party1", name = "Grom" }
  local pInfo = rp.targetTitleFor(intellect)
  check(pInfo and pInfo.title == "Chef" and pInfo.bucket == "craft" and pInfo.titled == "Chef Grom",
    "smart-buff party1 extracts title")
  rp.castOn = { unit = "player" }
  check(rp.targetTitleFor(intellect) == nil, "smart-buff self -> nil")
  rp.castOn = nil

  -- Secret UnitPVPName / UnitName / UnitIsPlayer never crashes
  local secVal = { __secret = true }
  Z.env.issecretvalue = function(v) return v == secVal end
  Z.targetName = "Thrall"
  pvpMap["Thrall"] = secVal
  check(rp.targetTitleFor(hello) == nil, "secret UnitPVPName -> nil")
  local origUnitName = Z.env.UnitName
  Z.env.UnitName = function(u) if u == "target" then return secVal end return origUnitName(u) end
  check(rp.targetTitleFor(hello) == nil, "secret UnitName -> nil")
  Z.env.UnitName = origUnitName
  Z.env.issecretvalue = nil

  Z.env.UnitPVPName = origPvp
  Z.targetName = nil
end

-- ================================================================ PART 4 ==
-- R.named & R.withTarget token expansion and safe fallbacks
do
  check(R.named({ kind = "say", text = "Hail, {titled}!" }) == true, "R.named detects {titled}")
  check(R.named({ kind = "say", text = "Respect to %t and the {title} crest." }) == true, "R.named detects {title}")
  check(R.named({ kind = "say", text = "Hello, %t!" }) == true, "R.named detects %t")
  check(R.named({ kind = "say", text = "Hello world!" }) == false, "R.named false for untargeted line")

  local pref = rp.extractTitle("Thrall", "High Warlord Thrall")
  local suff = rp.extractTitle("Thrall", "Thrall, Hand of A'dal")
  local exp = rp.extractTitle("Thrall", "Thrall the Explorer")

  check(R.withTarget("Honor to {titled} ({title} / %t).", "Thrall", pref) == "Honor to High Warlord Thrall (High Warlord / Thrall).",
    "R.withTarget expands prefix tokens")
  check(R.withTarget("Honor to {titled} ({title} / %t).", "Thrall", suff) == "Honor to Thrall, Hand of A'dal (Hand of A'dal / Thrall).",
    "R.withTarget expands suffix tokens")
  check(R.withTarget("Honor to {titled} ({title} / %t).", "Thrall", exp) == "Honor to Thrall the Explorer (Explorer / Thrall).",
    "R.withTarget expands 'the Explorer' cleanly")
  check(R.withTarget("Honor to {titled}!", "Thrall") == "Honor to Thrall!",
    "R.withTarget without titleInfo falls back {titled} -> name")
  check(R.withTarget("Badge:{title} for %t", "Thrall") == "Badge: for Thrall",
    "R.withTarget without titleInfo falls back {title} -> empty string")
end

-- ================================================================ PART 5 ==
-- Exhaustive 560-line content audit of CL.TITLE_LINES
do
  local BUCKETS = { "warlord", "soldier", "craft", "general" }
  local KINDS = { "hello", "bye", "thanks", "yw", "grats", "wish", "rest", "onward", "welcome", "buff" }
  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
  local QUOTE = '"'
  local LONG_TITLE = {
    title = "Lieutenant General",
    titled = "Lieutenant General Thunderhorn",
    pos = "prefix",
    bucket = "warlord",
  }
  local LONG_NAME = "Thunderhorn"

  -- Pre-populate globalSeen with existing LEVEL_LINES and VENDOR_LINES so zero cross-pool duplicates exist
  local globalSeen = {}
  for tier, byKind in pairs(CL.LEVEL_LINES or {}) do
    for kind, byVoice in pairs(byKind) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do globalSeen[e[2]] = "LEVEL." .. tier .. "." .. kind .. "." .. voice end
      end
    end
  end
  for kind, byVoice in pairs(CL.VENDOR_LINES or {}) do
    for voice, list in pairs(byVoice) do
      for _, e in ipairs(list) do globalSeen[e[2]] = "VENDOR." .. kind .. "." .. voice end
    end
  end

  local titleCount = 0
  for _, bucket in ipairs(BUCKETS) do
    local byKind = CL.TITLE_LINES[bucket]
    check(type(byKind) == "table", "CL.TITLE_LINES." .. bucket .. " exists")
    for _, kind in ipairs(KINDS) do
      local byVoice = byKind[kind]
      check(type(byVoice) == "table", "CL.TITLE_LINES." .. bucket .. "." .. kind .. " exists")
      for _, voice in ipairs(VOICES) do
        local list = byVoice[voice]
        local where = "TITLE." .. bucket .. "." .. kind .. "." .. voice
        check(type(list) == "table" and #list == 2, where .. ": exact 2 lines, got " .. tostring(list and #list))
        for i, e in ipairs(list) do
          titleCount = titleCount + 1
          local loc = where .. "[" .. i .. "]"
          local lkind, text, anim = e[1], e[2], e[3]
          check(lkind == "say" or lkind == "emote", loc .. ": kind must be say or emote")
          check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
          check(not globalSeen[text], loc .. ": duplicate line text (" .. tostring(globalSeen[text]) .. "): " .. text)
          globalSeen[text] = loc

          -- Must use {titled} OR ({title} + %t)
          local hasTitled = text:find("{titled}", 1, true) ~= nil
          local hasTitle = text:find("{title}", 1, true) ~= nil
          local hasT = text:find("%%t") ~= nil
          check(hasTitled or (hasTitle and hasT), loc .. ": must reference {titled} or ({title} + %t): " .. text)
          -- Grammar hygiene: never "a {title}" (vowel mismatch) or "{titled}'s" (awkward on suffix titles)
          check(not (" " .. text):lower():find("[^%a]a {title}", 1, false), loc .. ": avoid 'a {title}' vowel mismatch: " .. text)
          check(not text:find("{titled}'s", 1, true), loc .. ": avoid '{titled}'s': " .. text)

          -- Pure 7-bit printable ASCII
          for b = 1, #text do
            local code = string.byte(text, b)
            check(code >= 32 and code <= 126, loc .. ": pure 7-bit ASCII only (byte " .. code .. "): " .. text)
          end

          -- Strictly gender-neutral
          local padded = " " .. text .. " "
          for _, pat in ipairs(GENDERED) do
            check(not padded:find("[^%a']" .. pat .. "[^%a']"), loc .. ": must be gender-neutral (" .. pat .. "): " .. text)
          end

          -- Valid contextual DoEmote (zero banned R.TALK_ANIMS)
          if anim ~= nil then
            check(type(anim) == "string" and anim ~= "", loc .. ": non-empty anim")
            check(not BAD_ANIM[anim:upper()], loc .. ": banned talk anim: " .. tostring(anim))
            check(ANIM_OK[anim:upper()], loc .. ": anim must be in R.ANIMS: " .. tostring(anim))
          end

          -- Emote formatting
          if lkind == "emote" then
            check(text:match("^%l"), loc .. ": emote must start lowercase: " .. text)
            local q = select(2, text:gsub(QUOTE, ""))
            check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), loc .. ": valid emote quote pairing: " .. text)
          end

          -- Accent shaping across all 5 Horde races + plain (light & thick) with 30-char {titled}
          for _, r in ipairs(RACES) do
            for _, strg in ipairs({ "light", "thick" }) do
              local shaped = V.make(text, r, strg, "Human")
              local expanded = R.withTarget(shaped, LONG_NAME, LONG_TITLE)
              check(not expanded:find("[{}]"), loc .. " (" .. r .. "/" .. strg .. "): unresolved token: " .. expanded)
              check(not expanded:find("%%t"), loc .. " (" .. r .. "/" .. strg .. "): unresolved %t: " .. expanded)
              for b = 1, #expanded do
                local code = string.byte(expanded, b)
                check(code >= 32 and code <= 126, loc .. " (" .. r .. "/" .. strg .. "): ASCII after shaping: " .. expanded)
              end
              check(#expanded <= R.LIMIT, loc .. " (" .. r .. "/" .. strg .. "): <= 253B (got " .. #expanded .. "): " .. expanded)
              local lineObj = { kind = lkind, text = shaped, anim = anim }
              check(R.problem(lineObj) == nil, loc .. " (" .. r .. "/" .. strg .. "): R.problem failed: " .. tostring(R.problem(lineObj)))
              local expandedObj = { kind = lkind, text = expanded, anim = anim }
              for _, chatType in ipairs({ "SAY", "PARTY", "GUILD" }) do
                local out = R.outgoing(expandedObj, chatType)
                check(#out >= 1 and #out <= 2, loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing 1..2")
                for _, m in ipairs(out) do
                  check(#m.text <= 255, loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): <= 255B (len " .. #m.text .. ")")
                end
                local outOne = R.outgoing(expandedObj, chatType, false, true)
                check(#outOne >= 1 and #outOne <= 2 and #outOne[1].text <= 255 and (not outOne[2] or #outOne[2].text <= 255),
                  loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): single-send <= 255B (len " .. tostring(outOne[1] and #outOne[1].text) .. ")")
              end
            end
          end
        end
      end
    end
  end
  check(titleCount == 560, "exact 560 title-respect lines, got " .. titleCount)
end

-- ================================================================ PART 6 ==
-- Routing priority, @title:<bucket> shuffle bag dedupe, and end-to-end rp.send
do
  local rngLow = function(n) if n then return 1 end return 0.1 end
  local rngHigh = function(n) if n then return 1 end return 0.9 end
  local who = R.who({ voice = "honorable", race = "orc", strength = "thick", class = "MAGE" })
  local sitHello = R.find(R.builtin(who), "hello")

  -- Direct R.next shuffle bag across all 4 buckets
  local bucketInfos = {
    { bucket = "warlord", info = rp.extractTitle("Thrall", "High Warlord Thrall") },
    { bucket = "soldier", info = rp.extractTitle("Thrall", "Scout Thrall") },
    { bucket = "craft", info = rp.extractTitle("Thrall", "Thrall the Explorer") },
    { bucket = "general", info = rp.extractTitle("Thrall", "Thrall of the Horde") },
  }
  for _, bc in ipairs(bucketInfos) do
    local pool = V.titleLines(who, bc.bucket, "hello")
    check(#pool == 2, bc.bucket .. " hello pool has 2 lines")
    local inPool = {}
    for _, l in ipairs(pool) do inPool[l.text] = true end
    local db, seen, last = {}, {}, nil
    for i = 1, 4 do
      local l = R.next(db, who, sitHello, rngLow, "Thrall", nil, nil, nil, nil, bc.info)
      check(l and inPool[l.text], bc.bucket .. " draw " .. i .. " comes from titleLines pool: " .. tostring(l and l.text))
      check(l.text ~= last, bc.bucket .. " no back-to-back repeat")
      last = l.text
      seen[l.text] = true
    end
    local count = 0
    for _ in pairs(seen) do count = count + 1 end
    check(count == 2, bc.bucket .. " visits both lines")
    local bagKey = "hello@title:" .. bc.bucket
    check(type(db.rpLines.bags[R.setKey(who)][bagKey]) == "table", "uses bag key " .. bagKey)
    check(db.rpLines.bags[R.setKey(who)][bagKey .. "@target"] == nil, "no double @target suffix")

    -- rng >= 0.35 falls back cleanly to standard pool
    local std = R.next(db, who, sitHello, rngHigh, "Thrall", nil, nil, nil, nil, bc.info)
    check(std and not inPool[std.text], bc.bucket .. " rng >= 0.35 falls back to standard pool")
  end

  -- Priority verification: title-respect wins over level-tier when both eligible & roll < 0.35,
  -- and cross-race banter wins over title-respect when roll < 0.35!
  local warlordInfo = rp.extractTitle("Thrall", "High Warlord Thrall")
  local titlePool = {}
  for _, l in ipairs(V.titleLines(who, "warlord", "hello")) do titlePool[l.text] = true end
  local lTitleVsLevel = R.next({}, who, sitHello, rngLow, "Thrall", nil, nil, "rookie", nil, warlordInfo)
  check(lTitleVsLevel and titlePool[lTitleVsLevel.text], "title-respect has priority over level-tier")

  local banterPool = {}
  for _, l in ipairs(V.banter(who, "tauren", "hello")) do banterPool[l.text] = true end
  local lBanterVsTitle = R.next({}, who, sitHello, rngLow, "Thrall", "tauren", nil, "rookie", nil, warlordInfo)
  check(lBanterVsTitle and banterPool[lBanterVsTitle.text], "cross-race banter has priority over title-respect")

  -- End-to-end rp.send across prefix, comma-suffix, of/the-suffix titles & all 10 situation kinds
  local origRandom = math.random
  local origPvp = Z.env.UnitPVPName
  local origPowerType = Z.env.UnitPowerType
  local targetPvp = nil
  Z.env.UnitPVPName = function(unit)
    if unit == "target" and targetPvp then return targetPvp end
    return Z.env.UnitName(unit)
  end
  Z.env.UnitPowerType = function() return 1 end -- non-mana so /rp rest can route to title-respect!
  math.random = function(n) if n then return 1 end return 0.05 end

  local ok, err = pcall(function()
    local cases = {
      { cmd = "hello", kind = "hello", name = "Thrall", pvp = "High Warlord Thrall", bucket = "warlord" },
      { cmd = "bye", kind = "bye", name = "Thrall", pvp = "Thrall, Hand of A'dal", bucket = "warlord" },
      { cmd = "thanks", kind = "thanks", name = "Saurfang", pvp = "Scout Saurfang", bucket = "soldier" },
      { cmd = "yw", kind = "yw", name = "Saurfang", pvp = "Saurfang, Guardian of Cenarius", bucket = "soldier" },
      { cmd = "grats", kind = "grats", name = "Grom", pvp = "Chef Grom", bucket = "craft" },
      { cmd = "wish", kind = "wish", name = "Grom", pvp = "Grom the Explorer", bucket = "craft" },
      { cmd = "rest", kind = "rest", name = "Voljin", pvp = "Voljin of the Horde", bucket = "general" },
      { cmd = "onward", kind = "onward", name = "Voljin", pvp = "Starcaller Voljin", bucket = "general" },
      { cmd = "welcome", kind = "welcome", name = "Baine", pvp = "Salty Baine", bucket = "craft" },
      { cmd = "intellect", kind = "buff", name = "Baine", pvp = "Baine Jenkins", bucket = "craft" },
      { cmd = "water", kind = "buff", name = "Baine", pvp = "Field Marshal Baine", bucket = "warlord" },
    }
    for _, tc in ipairs(cases) do
      Z.targetName, Z.targetRace, Z.targetAuras, Z.targetNpc, Z.targetHostile, Z.targetClass = tc.name, nil, nil, nil, nil, "WARRIOR"
      targetPvp = tc.pvp
      local info = rp.extractTitle(tc.name, tc.pvp)
      local n = #(Z.said or {})
      check(slash(Z, "/rp " .. tc.cmd), "/rp " .. tc.cmd .. " succeeds for " .. tc.pvp)
      local out = table.concat(sent(Z, n), " / ")
      check(not out:find("{title", 1, true), tc.cmd .. " leaves zero unresolved {title}/{titled}: " .. out)
      check(not out:find("%%t"), tc.cmd .. " leaves zero unresolved %t: " .. out)
      check(out:find(tc.name, 1, true), tc.cmd .. " names target " .. tc.name .. ": " .. out)
      local pool = V.titleLines(rp.who(), tc.bucket, tc.kind)
      local matched = false
      for _, l in ipairs(pool) do
        local expFull = R.withTarget(l.text, tc.name, info)
        if out:find(expFull, 1, true) then matched = true break end
        local _, speech = R.split(l)
        if speech and out:find(R.withTarget(speech, tc.name, info), 1, true) then matched = true break end
      end
      check(matched, tc.cmd .. " (" .. tc.pvp .. ") emitted expected title-respect line: " .. out)
    end

    -- Explicit /rp hello 1 is NEVER overridden by title-respect
    Z.targetName, targetPvp = "Thrall", "High Warlord Thrall"
    local info = rp.extractTitle("Thrall", "High Warlord Thrall")
    local n = #(Z.said or {})
    check(slash(Z, "/rp hello 1"), "/rp hello 1 succeeds")
    local out = table.concat(sent(Z, n), " / ")
    local inTitlePool = false
    for _, l in ipairs(V.titleLines(rp.who(), "warlord", "hello")) do
      local _, speech = R.split(l)
      if out:find(R.withTarget(l.text, "Thrall", info), 1, true)
        or (speech and out:find(R.withTarget(speech, "Thrall", info), 1, true)) then
        inTitlePool = true
      end
    end
    check(not inTitlePool, "/rp hello 1 sends explicit line 1, not title-respect")
  end)

  math.random = origRandom
  Z.env.UnitPVPName = origPvp
  Z.env.UnitPowerType = origPowerType
  Z.targetName, Z.targetClass = nil, nil
  check(ok, tostring(err))
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
