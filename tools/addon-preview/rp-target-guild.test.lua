-- FantasyForce Build 45 Workstream H: Target Guild Praise & Callout (RpTargetGuild.lua).
-- Covers:
-- 1. Module exports, relative FantasyForce.toc load order (after RpEnemyLore.lua, before RpLines.lua),
--    constants, and /rp guild / praise / guildpraise / banner aliases.
-- 2. Pure TG.classify, TG.subKindFor, and live secret-value-safe TG.targetGuildInfo across ally_guild,
--    same_guild, rival_guild, unguilded, NPC, self, nil target, and WoW Forever 12.0 issecretvalue guards.
-- 3. Exhaustive audit of all 168 hand-crafted lines across 3 relations x 7 RP voices: >= 3 lines/voice/category,
--    uniqueness across the addon, pure 7-bit ASCII, gender-neutral, valid R.ANIMS DoEmotes only, zero outdoor
--    campfire words, %t + {tguild} presence, thick-accent name safety across all 6 races, <= 253B & <= 1 send.
-- 4. Critical guild-name accent isolation (Troll/Orc/Tauren/Undead/Skyborne thick accents never mutate guild names)
--    and extreme-length clamping safety.
-- 5. Dedicated @tguild:<relation>:<subKind> shuffle-bag dedupe, 35% auto-blending across hello/thanks/grats/wish/
--    victory/onward/bye (friendly) and taunt/fight (rival_guild), and cross-relation isolation.
-- 6. End-to-end /rp guild, /rp praise, /rp guildpraise, /rp banner, friendly 1-line hint on invalid/unguilded
--    targets, auto-blending via rp.send, strictly <= 1 SendChatMessage per click, zero taint, zero blocked actions.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1797000000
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
    guild = "Fantasy Force", level = 60, sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "honorable" }, rpRest = 0, strength = "thick" },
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
local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):lower():find(text:lower(), 1, true) then return true end
  end
  return false
end

local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" })
-- whole pools are counted here: with the weapon not known, no line is left out for it (rp-context-smart.test.lua tests that)
Z.ns.rpContextSmart.equipment = function() return { kind = "unknown" } end
local V, R, CL, EL, ZL, TG, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpContextLines, Z.ns.RpEnemyLore, Z.ns.RpZoneLines, Z.ns.RpTargetGuild, Z.ns.rp

-- ================================================================ PART 1 ==
-- Module exports, relative TOC load order, constants, and slash aliases
do
  local elIdx, tgIdx, rlIdx
  for i, f in ipairs(ADDON_FILES) do
    if f == "RpEnemyLore.lua" then elIdx = i
    elseif f == "RpTargetGuild.lua" then tgIdx = i
    elseif f == "RpLines.lua" then rlIdx = i end
  end
  check(elIdx ~= nil and tgIdx ~= nil and rlIdx ~= nil,
    "TOC contains RpEnemyLore.lua, RpTargetGuild.lua, RpLines.lua")
  check(tgIdx > elIdx and tgIdx < rlIdx,
    "RpTargetGuild.lua loads after RpEnemyLore.lua (" .. tostring(elIdx) .. ") and before RpLines.lua (" .. tostring(rlIdx) .. "), got " .. tostring(tgIdx))

  check(type(TG) == "table", "ns.RpTargetGuild exported")
  check(type(TG.LINES) == "table", "TG.LINES exported")
  check(type(TG.targetGuildInfo) == "function", "TG.targetGuildInfo exported")
  check(type(TG.classify) == "function", "TG.classify exported")
  check(type(TG.subKindFor) == "function", "TG.subKindFor exported")
  check(type(TG.lines) == "function", "TG.lines exported")
  check(type(TG.applyGuild) == "function", "TG.applyGuild exported")

  check(R.TARGET_GUILD_CHANCE == 0.35, "R.TARGET_GUILD_CHANCE == 0.35, got " .. tostring(R.TARGET_GUILD_CHANCE))
  check(R.ALIASES.praise == "guild", "R.ALIASES.praise == 'guild'")
  check(R.ALIASES.guildpraise == "guild", "R.ALIASES.guildpraise == 'guild'")
  check(R.ALIASES.banner == "guild", "R.ALIASES.banner == 'guild'")
  check(type(R.ICONS.guild) == "string" and R.ICONS.guild ~= "", "R.ICONS.guild set")
  check(type(rp.guildSituation) == "function", "rp.guildSituation exported")
  check(type(rp.targetGuildFor) == "function", "rp.targetGuildFor exported")
end

-- ================================================================ PART 2 ==
-- Pure TG.classify, TG.subKindFor, and live secret-safe TG.targetGuildInfo
do
  -- Pure classification
  check(TG.classify("Dawnbreakers", "Fantasy Force", false) == "ally_guild", "friendly different guild -> ally_guild")
  check(TG.classify("Dawnbreakers", nil, false) == "ally_guild", "friendly guilded target when player unguilded -> ally_guild")
  check(TG.classify("Dawnbreakers", "", false) == "ally_guild", "friendly guilded target when player guild empty -> ally_guild")
  check(TG.classify("Fantasy Force", "Fantasy Force", false) == "same_guild", "friendly same guild -> same_guild")
  check(TG.classify("Stormwind Guard", "Fantasy Force", true) == "rival_guild", "hostile guilded target -> rival_guild")
  check(TG.classify("Stormwind Guard", nil, true) == "rival_guild", "hostile guilded target when player unguilded -> rival_guild")
  check(TG.classify(nil, "Fantasy Force", false) == nil, "nil target guild -> nil")
  check(TG.classify("", "Fantasy Force", false) == nil, "empty target guild -> nil")
  check(TG.classify("   ", "Fantasy Force", false) == nil, "whitespace target guild -> nil")
  check(TG.classify(123, "Fantasy Force", false) == nil, "non-string target guild -> nil")

  -- Sub-kind mapping
  local friendlySits = { "hello", "grats", "wish", "victory", "bye", "guild" }
  for _, s in ipairs(friendlySits) do
    check(TG.subKindFor(s, "ally_guild") ~= nil, "ally_guild supports " .. s)
    check(TG.subKindFor(s, "same_guild") ~= nil, "same_guild supports " .. s)
    if s ~= "guild" then
      check(TG.subKindFor(s, "rival_guild") == nil, "rival_guild does NOT fire on friendly sit " .. s)
    end
  end
  for _, s in ipairs({ "taunt", "fight", "guild" }) do
    check(TG.subKindFor(s, "rival_guild") == "taunt", "rival_guild supports " .. s)
    if s ~= "guild" then
      check(TG.subKindFor(s, "ally_guild") == nil, "ally_guild does NOT fire on hostile sit " .. s)
      check(TG.subKindFor(s, "same_guild") == nil, "same_guild does NOT fire on hostile sit " .. s)
    end
  end
  check(TG.subKindFor("death", "ally_guild") == nil, "unsupported sit death -> nil")
  check(TG.subKindFor("sorry", "same_guild") == nil, "unsupported sit sorry -> nil")

  -- Live TG.targetGuildInfo via FakeGame
  Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = "Thrall", "Dawnbreakers", nil, nil
  local info = TG.targetGuildInfo()
  check(info and info.kind == "ally_guild" and info.guild == "Dawnbreakers" and info.name == "Thrall" and info.myGuild == "Fantasy Force",
    "live ally_guild info")

  Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = "Voljin", "Fantasy Force", nil, nil
  info = TG.targetGuildInfo()
  check(info and info.kind == "same_guild" and info.guild == "Fantasy Force" and info.name == "Voljin",
    "live same_guild info")

  Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = "Varian", "Stormwind Guard", nil, true
  info = TG.targetGuildInfo()
  check(info and info.kind == "rival_guild" and info.guild == "Stormwind Guard" and info.name == "Varian",
    "live rival_guild info")

  -- Unguilded player -> nil
  Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = "Thrall", nil, nil, nil
  check(TG.targetGuildInfo() == nil, "unguilded player -> nil")
  Z.targetGuild = ""
  check(TG.targetGuildInfo() == nil, "empty-string target guild -> nil")

  -- NPC target -> nil even if targetGuild set
  Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = "Guard", "Orgrimmar Watch", true, nil
  check(TG.targetGuildInfo() == nil, "NPC target -> nil")
  Z.targetNpc = nil

  -- Self target -> nil
  Z.targetName, Z.targetGuild = Z.name, "Fantasy Force"
  check(TG.targetGuildInfo() == nil, "self target -> nil")

  -- No target -> nil
  Z.targetName, Z.targetGuild = nil, nil
  check(TG.targetGuildInfo() == nil, "no target -> nil")

  -- Unguilded speaker targeting a friendly guilded player -> ally_guild
  local solo = mk("Solo Wanderer", "MAGE", { "Orc", "Orc" }, { guild = "" })
  solo.targetName, solo.targetGuild, solo.targetNpc, solo.targetHostile = "Thrall", "Dawnbreakers", nil, nil
  local soloInfo = solo.ns.RpTargetGuild.targetGuildInfo()
  check(soloInfo and soloInfo.kind == "ally_guild" and soloInfo.guild == "Dawnbreakers",
    "unguilded player targeting guilded friend -> ally_guild")

  -- Secret-value guards on every WoW API call
  local sec = { __secret = true }
  local prevSecret = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == sec end
  Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = "Thrall", "Dawnbreakers", nil, nil

  check(TG.classify(sec, "Fantasy Force", false) == nil, "secret guildName -> nil")
  check(TG.classify("Dawnbreakers", sec, false) == nil, "secret myGuildName -> nil")
  check(TG.classify("Dawnbreakers", "Fantasy Force", sec) == nil, "secret isHostile -> nil")

  local origExists = Z.env.UnitExists
  Z.env.UnitExists = function() return sec end
  check(TG.targetGuildInfo() == nil, "secret UnitExists -> nil")
  Z.env.UnitExists = origExists

  local origIsPlayer = Z.env.UnitIsPlayer
  Z.env.UnitIsPlayer = function() return sec end
  check(TG.targetGuildInfo() == nil, "secret UnitIsPlayer -> nil")
  Z.env.UnitIsPlayer = origIsPlayer

  local origIsUnit = Z.env.UnitIsUnit
  Z.env.UnitIsUnit = function() return sec end
  check(TG.targetGuildInfo() == nil, "secret UnitIsUnit -> nil")
  Z.env.UnitIsUnit = origIsUnit

  local origName = Z.env.UnitName
  Z.env.UnitName = function(u) if u == "target" then return sec end return origName(u) end
  check(TG.targetGuildInfo() == nil, "secret UnitName -> nil")
  Z.env.UnitName = origName

  local origCanAtk = Z.env.UnitCanAttack
  Z.env.UnitCanAttack = function() return sec end
  check(TG.targetGuildInfo() == nil, "secret UnitCanAttack -> nil")
  Z.env.UnitCanAttack = origCanAtk

  local origGuildInfo = Z.env.GetGuildInfo
  Z.env.GetGuildInfo = function(u) if u == "target" then return sec end return origGuildInfo(u) end
  check(TG.targetGuildInfo() == nil, "secret GetGuildInfo('target') -> nil")
  Z.env.GetGuildInfo = function(u) if u == "player" then return sec end return origGuildInfo(u) end
  check(TG.targetGuildInfo() == nil, "secret GetGuildInfo('player') on friendly -> nil")
  Z.env.GetGuildInfo = origGuildInfo

  Z.env.issecretvalue = prevSecret
  Z.targetName, Z.targetGuild = nil, nil
end

-- ================================================================ PART 3 ==
-- Exhaustive audit of TG.LINES across all relations, sub-kinds, 7 voices, 6 races (light & thick)
do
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
  local TRAP_GUILD = "The Great Good Friends Guild" -- 28 chars packed with Troll/Orc/Tauren/Undead/Skyborne accent triggers!
  local LONG_NAME = "Thunderhorn"

  -- Pre-populate globalSeen with existing pools so zero cross-module duplicate texts exist
  local globalSeen = {}
  for tier, byKind in pairs(CL and CL.LEVEL_LINES or {}) do
    for kind, byVoice in pairs(byKind) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do globalSeen[e[2]] = "CL.LEVEL." .. tier .. "." .. kind .. "." .. voice end
      end
    end
  end
  for kind, byVoice in pairs(CL and CL.VENDOR_LINES or {}) do
    for voice, list in pairs(byVoice) do
      for _, e in ipairs(list) do globalSeen[e[2]] = "CL.VENDOR." .. kind .. "." .. voice end
    end
  end
  for bucket, byKind in pairs(CL and CL.TITLE_LINES or {}) do
    for kind, byVoice in pairs(byKind) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do globalSeen[e[2]] = "CL.TITLE." .. bucket .. "." .. kind .. "." .. voice end
      end
    end
  end
  for zKey, byKind in pairs(ZL and ZL.LINES or {}) do
    for kind, byVoice in pairs(byKind) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do globalSeen[e[2]] = "ZL." .. zKey .. "." .. kind .. "." .. voice end
      end
    end
  end

  local SHAPE = {
    { rel = "ally_guild", sub = "praise", minPerVoice = 4 },
    { rel = "ally_guild", sub = "cheer", minPerVoice = 3 },
    { rel = "ally_guild", sub = "farewell", minPerVoice = 3 },
    { rel = "same_guild", sub = "praise", minPerVoice = 4 },
    { rel = "same_guild", sub = "cheer", minPerVoice = 3 },
    { rel = "same_guild", sub = "farewell", minPerVoice = 3 },
    { rel = "rival_guild", sub = "taunt", minPerVoice = 4 },
  }

  local totalLines = 0
  for _, spec in ipairs(SHAPE) do
    local bySub = TG.LINES[spec.rel]
    check(type(bySub) == "table", "TG.LINES." .. spec.rel .. " exists")
    local byVoice = bySub[spec.sub]
    check(type(byVoice) == "table", "TG.LINES." .. spec.rel .. "." .. spec.sub .. " exists")
    for _, voice in ipairs(VOICES) do
      local list = byVoice[voice]
      local where = "TG." .. spec.rel .. "." .. spec.sub .. "." .. voice
      check(type(list) == "table" and #list >= spec.minPerVoice,
        where .. ": expected >= " .. spec.minPerVoice .. " lines, got " .. tostring(list and #list))
      for i, e in ipairs(list) do
        totalLines = totalLines + 1
        local loc = where .. "[" .. i .. "]"
        local lkind, text, anim = e[1], e[2], e[3]
        check(lkind == "say" or lkind == "emote", loc .. ": kind must be say or emote")
        check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
        check(not globalSeen[text], loc .. ": duplicate line (" .. tostring(globalSeen[text]) .. "): " .. text)
        globalSeen[text] = loc

        -- Must use BOTH %t and {tguild} (without angle brackets)
        check(text:find("%%t") ~= nil, loc .. ": must include %t: " .. text)
        check(text:find("{tguild}", 1, true) ~= nil, loc .. ": must include {tguild}: " .. text)
        check(text:find("<{tguild}>", 1, true) == nil, loc .. ": must not include <{tguild}>: " .. text)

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

        -- Valid R.ANIMS DoEmote token only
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

        -- Indoor-friendly (zero outdoor campfire/tavern words)
        check(not R.isOutdoorLine(text), loc .. ": avoid outdoor-only word: " .. text)

        -- Accent shaping across all 6 races x light/thick + raw guild name safety + byte caps
        for _, r in ipairs(RACES) do
          for _, strg in ipairs({ "light", "thick" }) do
            local shaped = V.make(text, r, strg, "Human")
            check(shaped:find("{tguild}", 1, true) ~= nil,
              loc .. " (" .. r .. "/" .. strg .. "): {tguild} placeholder survives V.make: " .. shaped)
            local expanded = R.withTarget(shaped, LONG_NAME, nil, nil, { guild = TRAP_GUILD })
            check(not expanded:find("[{}]"), loc .. " (" .. r .. "/" .. strg .. "): unresolved token: " .. expanded)
            check(not expanded:find("%%t"), loc .. " (" .. r .. "/" .. strg .. "): unresolved %t: " .. expanded)
            check(expanded:find(TRAP_GUILD, 1, true) ~= nil,
              loc .. " (" .. r .. "/" .. strg .. "): CRITICAL guild name unaltered: " .. expanded)
            check(expanded:find("<" .. TRAP_GUILD .. ">", 1, true) == nil,
              loc .. " (" .. r .. "/" .. strg .. "): guild name not wrapped in angle brackets: " .. expanded)
            check(expanded:find(LONG_NAME, 1, true) ~= nil,
              loc .. " (" .. r .. "/" .. strg .. "): target name present: " .. expanded)
            for b = 1, #expanded do
              local code = string.byte(expanded, b)
              check(code >= 32 and code <= 126, loc .. " (" .. r .. "/" .. strg .. "): ASCII after shaping: " .. expanded)
            end
            check(#expanded <= R.LIMIT, loc .. " (" .. r .. "/" .. strg .. "): <= 253B (got " .. #expanded .. "): " .. expanded)
            local lineObj = { kind = lkind, text = shaped, anim = anim }
            check(R.problem(lineObj) == nil, loc .. " (" .. r .. "/" .. strg .. "): R.problem failed: " .. tostring(R.problem(lineObj)))

            -- R.outgoing strictly <= 1 send, <= 255B, keeps BOTH target name & exact guild name
            for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
              for _, castMode in ipairs({ false, true }) do
                local maxParts = chatType == "GUILD" and 1 or 2
                local out = R.outgoing(lineObj, chatType, false, castMode)
                check(#out >= 1 and #out <= maxParts, loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): 1-" .. maxParts .. " outgoing msg")
                local joined = ""
                for _, part in ipairs(out) do
                  local fp = R.withTarget(part.text, LONG_NAME, nil, nil, { guild = TRAP_GUILD })
                  check(#fp <= 255, loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): <= 255B (got " .. #fp .. ")")
                  joined = joined .. " " .. fp
                end
                local finalMsg = joined
                check(finalMsg:find(TRAP_GUILD, 1, true) ~= nil,
                  loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing preserves guild name: " .. finalMsg)
                check(finalMsg:find(LONG_NAME, 1, true) ~= nil,
                  loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing preserves target name: " .. finalMsg)
              end
            end
          end
        end
      end
    end
  end
  check(totalLines >= 168, "expected >= 168 total target-guild lines, got " .. totalLines)

  -- Exhaustive check across ALL voices/relations/sub-kinds in TG.LINES: {tguild} present, <{tguild}> absent
  local allTgLines = 0
  for rel, bySub in pairs(TG.LINES) do
    for sub, byVoice in pairs(bySub) do
      for voice, list in pairs(byVoice) do
        for i, e in ipairs(list) do
          allTgLines = allTgLines + 1
          local loc = "TG." .. tostring(rel) .. "." .. tostring(sub) .. "." .. tostring(voice) .. "[" .. i .. "]"
          check(e[2]:find("{tguild}", 1, true) ~= nil, loc .. ": must include {tguild}: " .. tostring(e[2]))
          check(e[2]:find("<{tguild}>", 1, true) == nil, loc .. ": must not include <{tguild}>: " .. tostring(e[2]))
        end
      end
    end
  end
  check(allTgLines >= 312, "expected >= 312 total TG.LINES across all voices, got " .. allTgLines)
end

-- ================================================================ PART 4 ==
-- Critical guild-name accent isolation spot-checks & extreme length clamping
do
  local testGuilds = { "Dawnbreakers", "Fantasy Force", "The Good Friends", "Great Going With The Horde" }
  local races = { "troll", "orc", "tauren", "undead", "skyborne" }
  for _, race in ipairs(races) do
    local who = R.who({ voice = "jovial", race = race, strength = "thick", class = "MAGE" })
    for _, gName in ipairs(testGuilds) do
      local lines = TG.lines(who, "ally_guild", "praise", gName)
      check(#lines >= 4, race .. " ally_guild.praise has >= 4 lines")
      for _, l in ipairs(lines) do
        check(l.text:find(gName, 1, true) ~= nil,
          race .. " thick accent preserved exact guild '" .. gName .. "': " .. l.text)
        check(l.text:find("<" .. gName .. ">", 1, true) == nil,
          race .. " guild name rendered without angle brackets: " .. l.text)
        check(#l.text <= R.LIMIT, race .. " thick accent line <= 253B: " .. #l.text)
      end
    end
  end

  -- Prose IS accented (e.g., Troll thick transforms "with" / "the" in prose) while guild name is untouched and bracket-free
  local trollWho = R.who({ voice = "honorable", race = "troll", strength = "thick", class = "MAGE" })
  local shaped = V.make("Well met, %t! Good name follows {tguild} across the land with friends.", trollWho.race, trollWho.strength)
  local final = TG.applyGuild(shaped, "The Good Friends")
  check(final:find("da ", 1, true) ~= nil or final:find("wit ", 1, true) ~= nil,
    "prose receives Troll thick accent: " .. final)
  check(final:find("The Good Friends", 1, true) ~= nil,
    "guild name completely untouched by Troll thick accent: " .. final)
  check(final:find("<", 1, true) == nil and final:find(">", 1, true) == nil,
    "guild name rendered cleanly without angle brackets: " .. final)

  -- Legacy <{tguild}> passed to TG.applyGuild also strips angle brackets (and falls back cleanly when nil)
  local legacy = TG.applyGuild("Respect to <{tguild}>, %t!", "The Good Friends")
  check(legacy == "Respect to The Good Friends, %t!",
    "legacy <{tguild}> renders without angle brackets: " .. legacy)
  local legacyFb = TG.applyGuild("Respect to <{tguild}>, %t!", nil)
  check(legacyFb == "Respect to your guild, %t!",
    "legacy <{tguild}> without guildName falls back cleanly: " .. legacyFb)

  -- Extreme-length guild name safely clamped <= R.LIMIT (253B)
  local hugeGuild = string.rep("GuildName", 30) -- 270 bytes
  local clamped = TG.applyGuild('salutes %t. "Respect to {tguild}!"', hugeGuild, R.LIMIT)
  check(#clamped <= R.LIMIT, "extreme guild name clamped <= 253B, got " .. #clamped)
  check(clamped:sub(-1) == '"', "clamped quote-ending emote keeps closing quote: " .. clamped:sub(-10))

  -- R.named detects {tguild}; R.withTarget handles missing guildInfo gracefully
  check(R.named({ kind = "say", text = "Respect to {tguild}!" }) == true, "R.named detects {tguild}")
  local fb = R.withTarget("Respect to {tguild}, %t!", "Thrall")
  check(not fb:find("{tguild}", 1, true) and not fb:find("<", 1, true) and not fb:find(">", 1, true),
    "R.withTarget without guildInfo falls back cleanly without dangling tokens: " .. fb)
  local fbLegacy = R.withTarget("Respect to <{tguild}>, %t!", "Thrall")
  check(not fbLegacy:find("{tguild}", 1, true) and not fbLegacy:find("<>", 1, true),
    "R.withTarget legacy <{tguild}> without guildInfo falls back cleanly: " .. fbLegacy)
end

-- ================================================================ PART 5 ==
-- Shuffle-bag dedupe (@tguild:...), 35% auto-blending, and cross-relation isolation
do
  local rngLow = function(n) if n then return 1 end return 0.1 end
  local rngHigh = function(n) if n then return 1 end return 0.9 end
  local who = R.who({ voice = "honorable", race = "orc", strength = "thick", class = "MAGE" })
  local built = R.builtin(who)
  local sitHello = R.find(built, "hello")
  local sitBye = R.find(built, "bye")
  local sitGrats = R.find(built, "grats")
  local sitTaunt = R.find(built, "taunt")
  local sitFight = R.find(built, "fight")

  local cases = {
    { sit = sitHello, g = { guild = "Dawnbreakers", kind = "ally_guild", name = "Thrall" }, rel = "ally_guild", sub = "praise" },
    { sit = sitBye,   g = { guild = "Dawnbreakers", kind = "ally_guild", name = "Thrall" }, rel = "ally_guild", sub = "farewell" },
    { sit = sitGrats, g = { guild = "Fantasy Force", kind = "same_guild", name = "Voljin" }, rel = "same_guild", sub = "cheer" },
    { sit = sitTaunt, g = { guild = "Stormwind Guard", kind = "rival_guild", name = "Varian" }, rel = "rival_guild", sub = "taunt" },
    { sit = sitFight, g = { guild = "Stormwind Guard", kind = "rival_guild", name = "Varian" }, rel = "rival_guild", sub = "taunt" },
  }
  for _, tc in ipairs(cases) do
    local pool = TG.lines(who, tc.rel, tc.sub)
    local inPool = {}
    for _, l in ipairs(pool) do inPool[l.text] = true end
    local db, seen, last = {}, {}, nil
    for i = 1, #pool * 2 do
      local l = R.next(db, who, tc.sit, rngLow, tc.g.name, nil, nil, nil, nil, nil, nil, nil, tc.g)
      check(l and inPool[l.text], tc.rel .. "/" .. tc.sub .. " draw " .. i .. " comes from TG pool")
      check(l.text ~= last, tc.rel .. "/" .. tc.sub .. " no back-to-back repeat")
      last = l.text
      seen[l.text] = true
    end
    local count = 0
    for _ in pairs(seen) do count = count + 1 end
    check(count == #pool, tc.rel .. "/" .. tc.sub .. " visits all " .. #pool .. " lines, got " .. count)
    local bagKey = "@tguild:" .. tc.rel .. ":" .. tc.sub
    check(type(db.rpLines.bags[R.setKey(who)][bagKey]) == "table", "uses dedicated bag " .. bagKey)
    check(db.rpLines.bags[R.setKey(who)][bagKey .. "@target"] == nil, "no double @target suffix")

    -- rng >= 0.35 falls back to standard pool
    local std = R.next(db, who, tc.sit, rngHigh, tc.g.name, nil, nil, nil, nil, nil, nil, nil, tc.g)
    check(std and not inPool[std.text], tc.rel .. "/" .. tc.sub .. " rng >= 0.35 falls back to standard pool")
  end

  -- Cross-relation isolation: rival_guild never fires on hello; ally_guild never fires on taunt
  local rivalPool = {}
  for _, l in ipairs(TG.lines(who, "rival_guild", "taunt")) do rivalPool[l.text] = true end
  local lRivalHello = R.next({}, who, sitHello, rngLow, "Varian", nil, nil, nil, nil, nil, nil, nil,
    { guild = "Stormwind Guard", kind = "rival_guild", name = "Varian" })
  check(lRivalHello and not rivalPool[lRivalHello.text], "rival_guild never fires on hello")

  local allyPool = {}
  for _, l in ipairs(TG.lines(who, "ally_guild", "praise")) do allyPool[l.text] = true end
  local lAllyTaunt = R.next({}, who, sitTaunt, rngLow, "Thrall", nil, nil, nil, nil, nil, nil, nil,
    { guild = "Dawnbreakers", kind = "ally_guild", name = "Thrall" })
  check(lAllyTaunt and not allyPool[lAllyTaunt.text], "ally_guild never fires on taunt")
end

-- ================================================================ PART 6 ==
-- End-to-end slash commands (/rp guild, /rp praise, /rp guildpraise, /rp banner) + auto-blending via rp.send
do
  -- 1. Dedicated slash commands with friendly ally_guild, same_guild, rival_guild
  local cmdCases = {
    { cmd = "/rp guild",       name = "Thrall", guild = "The Good Friends", hostile = false, rel = "ally_guild",  sub = "praise" },
    { cmd = "/rp praise",      name = "Baine",  guild = "Dawnbreakers",     hostile = false, rel = "ally_guild",  sub = "praise" },
    { cmd = "/rp guildpraise", name = "Voljin", guild = "Fantasy Force",    hostile = false, rel = "same_guild",  sub = "praise" },
    { cmd = "/rp banner",      name = "Varian", guild = "The Great Guard",  hostile = true,  rel = "rival_guild", sub = "taunt" },
  }
  for _, tc in ipairs(cmdCases) do
    Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = tc.name, tc.guild, nil, tc.hostile
    Z.targetRace, Z.targetAuras = nil, nil
    local n = #(Z.said or {})
    check(slash(Z, tc.cmd), tc.cmd .. " executes")
    local msgs = sent(Z, n)
    check(#msgs >= 1 and #msgs <= 2, tc.cmd .. " emits 1-2 SendChatMessage, got " .. #msgs)
    local msg = table.concat(msgs, " ")
    check(msg:find(tc.name, 1, true) ~= nil, tc.cmd .. " names target " .. tc.name .. ": " .. msg)
    check(msg:find(tc.guild, 1, true) ~= nil, tc.cmd .. " preserves exact raw guild '" .. tc.guild .. "': " .. msg)
    check(msg:find("<" .. tc.guild .. ">", 1, true) == nil, tc.cmd .. " renders guild without angle brackets: " .. msg)
    check(not msg:find("{tguild}", 1, true) and not msg:find("%%t"), tc.cmd .. " leaves zero unresolved tokens: " .. msg)
  end

  -- 2. Friendly 1-line hint & zero chat sends when targeting nobody, unguilded player, NPC, or self
  local hintCases = {
    { label = "no target",        name = nil,      guild = nil,             npc = nil,  hostile = nil },
    { label = "unguilded player", name = "Thrall", guild = nil,             npc = nil,  hostile = nil },
    { label = "NPC target",       name = "Guard",  guild = "Orgrimmar",     npc = true, hostile = nil },
    { label = "self target",      name = Z.name,   guild = "Fantasy Force", npc = nil,  hostile = nil },
  }
  for _, hc in ipairs(hintCases) do
    Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = hc.name, hc.guild, hc.npc, hc.hostile
    local nSaid, nChat = #(Z.said or {}), #Z.chat
    check(slash(Z, "/rp guild"), "/rp guild runs safely on " .. hc.label)
    check(#(Z.said or {}) == nSaid, "/rp guild sends 0 chat messages on " .. hc.label)
    check(printed(Z, "guild", nChat + 1), "/rp guild prints friendly hint on " .. hc.label)
  end

  -- 3. End-to-end auto-blending on friendly situations & hostile taunt/fight
  local origRandom = math.random
  math.random = function(n) if n then return 1 end return 0.05 end
  local ok, err = pcall(function()
    local blendCases = {
      { cmd = "hello",   name = "Thrall", guild = "Dawnbreakers",     hostile = false, rel = "ally_guild",  sub = "praise" },
      -- thanks excluded from target-guild praise (H3)
      { cmd = "grats",   name = "Thrall", guild = "Dawnbreakers",     hostile = false, rel = "ally_guild",  sub = "cheer" },
      { cmd = "wish",    name = "Thrall", guild = "Dawnbreakers",     hostile = false, rel = "ally_guild",  sub = "cheer" },
      { cmd = "victory", name = "Thrall", guild = "Dawnbreakers",     hostile = false, rel = "ally_guild",  sub = "cheer" },
      -- onward excluded from target-guild praise (H3)
      { cmd = "bye",     name = "Thrall", guild = "Dawnbreakers",     hostile = false, rel = "ally_guild",  sub = "farewell" },
      { cmd = "hello",   name = "Voljin", guild = "Fantasy Force",    hostile = false, rel = "same_guild",  sub = "praise" },
      { cmd = "grats",   name = "Voljin", guild = "Fantasy Force",    hostile = false, rel = "same_guild",  sub = "cheer" },
      { cmd = "bye",     name = "Voljin", guild = "Fantasy Force",    hostile = false, rel = "same_guild",  sub = "farewell" },
      { cmd = "taunt",   name = "Varian", guild = "The Good Friends", hostile = true,  rel = "rival_guild", sub = "taunt" },
      { cmd = "fight",   name = "Varian", guild = "The Good Friends", hostile = true,  rel = "rival_guild", sub = "taunt" },
    }
    for _, bc in ipairs(blendCases) do
      Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = bc.name, bc.guild, nil, bc.hostile
      Z.targetRace, Z.targetAuras = nil, nil
      local n = #(Z.said or {})
      check(slash(Z, "/rp " .. bc.cmd), "/rp " .. bc.cmd .. " succeeds")
      local msgs = sent(Z, n)
      check(#msgs >= 1 and #msgs <= 2, "/rp " .. bc.cmd .. " emits 1-2 SendChatMessage, got " .. #msgs)
      local msg = table.concat(msgs, " ")
      check(msg:find(bc.guild, 1, true) ~= nil,
        "/rp " .. bc.cmd .. " (" .. bc.rel .. ") blended guild callout '" .. bc.guild .. "': " .. msg)
      check(msg:find("<" .. bc.guild .. ">", 1, true) == nil,
        "/rp " .. bc.cmd .. " (" .. bc.rel .. ") blended guild without angle brackets: " .. msg)
      check(msg:find(bc.name, 1, true) ~= nil,
        "/rp " .. bc.cmd .. " (" .. bc.rel .. ") includes target " .. bc.name .. ": " .. msg)
      check(not msg:find("{tguild}", 1, true) and not msg:find("%%t"),
        "/rp " .. bc.cmd .. " leaves zero unresolved tokens: " .. msg)
    end

    -- Explicit /rp hello 1 is NEVER overridden by target-guild blending
    Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = "Thrall", "Dawnbreakers", nil, false
    local n = #(Z.said or {})
    check(slash(Z, "/rp hello 1"), "/rp hello 1 succeeds")
    local msgs = sent(Z, n)
    check(#msgs == 1, "/rp hello 1 emits 1 message")
    check(not msgs[1]:find("Dawnbreakers", 1, true),
      "/rp hello 1 sends explicit line 1, not target-guild blend: " .. msgs[1])
  end)
  math.random = origRandom
  Z.targetName, Z.targetGuild, Z.targetHostile = nil, nil, nil
  check(ok, tostring(err))
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
