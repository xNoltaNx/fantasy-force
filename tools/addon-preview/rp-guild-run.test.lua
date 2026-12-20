-- FantasyForce Build 46 Workstream G2: Guild-Majority Group Awareness, Guest Welcome/Thanks & Named Guildmate Banter
-- (RpGuildRun.lua).
-- Covers:
-- 1. Module exports, relative FantasyForce.toc load order (right after RpTargetGuild.lua, before RpLines.lua),
--    constants, and /rp guildrun / squad / guildbanter / ffrun aliases (without stealing /rp guild).
-- 2. GR.scanGroup majority math (solo, 2/2, 2/3, 3/4, 3/5, 4/5, 5/5, 2/4 tie, 2/5, 1/5, raids), dynamic guild name,
--    -Realm stripping, offline/unconnected skipping, WoW Forever 12.0 issecretvalue guards, targetGuest/targetMate
--    preference, and GR._mateBag natural rotation + GR.formatList.
-- 3. Exhaustive audit of all 312 lines across all 13 RP voices x 6 pools x 6 races (light & thick) x 4 chat channels:
--    pure 7-bit ASCII, gender-neutral, indoor-safe, valid R.ANIMS only (zero TALK anims), global uniqueness across
--    the entire addon, exact post-accent preservation of "Fantasy Force", "Theodora", "Friend", "Great", <= 253B/255B.
-- 4. R.next smart blending (CHANCE_GUEST = 0.50, CHANCE_BANTER = 0.38), @guildrun:<pool> shuffle-bag dedupe across
--    rotating mate names, priority of target-guild praise on non-guild targets, and hostile-target guards.
-- 5. End-to-end /rp hello, /rp bye, /rp victory, /rp joke, /rp onward, /rp guildrun (and aliases) in guild-majority +
--    guest, all-guild, PUG-minority, and solo groups; numbered /rp hello 2 preservation; strictly <= 1 SendChatMessage,
--    zero taint, zero blocked actions, zero UISpecialFrames writes.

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

local function mk(name, class, race, extra)
  local opts = {
    name = name,
    class = class or "MAGE",
    race = race or { "Troll", "Troll" },
    faction = "Horde",
    guild = "Fantasy Force",
    level = 60,
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "honorable" }, rpRest = 0, strength = "thick" },
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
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
local V, R, GR, TG, CL, CS, ZL, SZ, EL, rp =
  Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpGuildRun, Z.ns.RpTargetGuild,
  Z.ns.RpContextLines, Z.ns.RpContextSignals, Z.ns.RpZoneLines,
  Z.ns.RpSubZoneLines, Z.ns.RpEnemyLore, Z.ns.rp

-- ================================================================ PART 1 ==
-- Module exports, relative TOC order, constants, and slash aliases
do
  local tgIdx, grIdx, rlIdx
  for i, f in ipairs(ADDON_FILES) do
    if f == "RpTargetGuild.lua" then tgIdx = i
    elseif f == "RpGuildRun.lua" then grIdx = i
    elseif f == "RpLines.lua" then rlIdx = i end
  end
  check(tgIdx ~= nil and grIdx ~= nil and rlIdx ~= nil,
    "TOC contains RpTargetGuild.lua, RpGuildRun.lua, RpLines.lua")
  check(grIdx == tgIdx + 1 and grIdx < rlIdx,
    "RpGuildRun.lua loads immediately after RpTargetGuild.lua (" .. tostring(tgIdx) .. ") and before RpLines.lua (" .. tostring(rlIdx) .. "), got " .. tostring(grIdx))

  check(type(GR) == "table", "ns.RpGuildRun exported")
  check(type(GR.LINES) == "table", "GR.LINES exported")
  check(type(GR.scanGroup) == "function", "GR.scanGroup exported")
  check(type(GR.pickNames) == "function", "GR.pickNames exported")
  check(type(GR.poolFor) == "function", "GR.poolFor exported")
  check(type(GR.applyNames) == "function", "GR.applyNames exported")
  check(type(GR.pool) == "function", "GR.pool exported")
  check(type(GR.lines) == "function", "GR.lines exported")
  check(type(GR.formatList) == "function", "GR.formatList exported")
  check(GR.CHANCE_GUEST == 0.50, "GR.CHANCE_GUEST == 0.50, got " .. tostring(GR.CHANCE_GUEST))
  check(GR.CHANCE_BANTER == 0.38, "GR.CHANCE_BANTER == 0.38, got " .. tostring(GR.CHANCE_BANTER))

  check(R.ALIASES.squad == "guildrun", "R.ALIASES.squad == 'guildrun'")
  check(R.ALIASES.guildbanter == "guildrun", "R.ALIASES.guildbanter == 'guildrun'")
  check(R.ALIASES.ffrun == "guildrun", "R.ALIASES.ffrun == 'guildrun'")
  -- Never steal /rp guild aliases belonging to RpTargetGuild
  check(R.ALIASES.praise == "guild", "R.ALIASES.praise still points to 'guild'")
  check(R.ALIASES.guildpraise == "guild", "R.ALIASES.guildpraise still points to 'guild'")
  check(R.ALIASES.banner == "guild", "R.ALIASES.banner still points to 'guild'")
  check(type(R.ICONS.guildrun) == "string" and R.ICONS.guildrun ~= "", "R.ICONS.guildrun set")
  check(type(rp.guildRunContext) == "function", "rp.guildRunContext exported")
  check(type(rp.guildRunSituation) == "function", "rp.guildRunSituation exported")
end

-- ================================================================ PART 2 ==
-- GR.scanGroup majority math, realm stripping, offline/secret guards, target preference & mate rotation
do
  -- Solo -> false
  Z.group = nil
  Z.targetName = nil
  local soloCtx = GR.scanGroup()
  check(soloCtx.guild == "Fantasy Force", "solo detects live guild")
  check(soloCtx.isGuildMajority == false, "solo is NOT guild majority")
  check(soloCtx.totalMembers == 1 and soloCtx.guildCount == 1, "solo counts 1/1")
  check(soloCtx.hasGuests == false and soloCtx.allGuild == false, "solo flags false")

  -- Majority math matrix
  local cases = {
    { label = "2/2 all-guild", raid = false, mates = 1, guests = 0, maj = true,  hasG = false, allG = true },
    { label = "2/3 majority+guest", raid = false, mates = 1, guests = 1, maj = true, hasG = true, allG = false },
    { label = "3/4 majority+guest", raid = false, mates = 2, guests = 1, maj = true, hasG = true, allG = false },
    { label = "3/5 majority+guests", raid = false, mates = 2, guests = 2, maj = true, hasG = true, allG = false },
    { label = "4/5 majority+guest", raid = false, mates = 3, guests = 1, maj = true, hasG = true, allG = false },
    { label = "5/5 all-guild", raid = false, mates = 4, guests = 0, maj = true, hasG = false, allG = true },
    { label = "2/4 exact tie -> false", raid = false, mates = 1, guests = 2, maj = false, hasG = true, allG = false },
    { label = "2/5 non-majority", raid = false, mates = 1, guests = 3, maj = false, hasG = true, allG = false },
    { label = "1/5 pure PUG", raid = false, mates = 0, guests = 4, maj = false, hasG = true, allG = false },
    { label = "7/10 raid majority", raid = true, mates = 6, guests = 3, maj = true, hasG = true, allG = false },
    { label = "5/10 raid tie -> false", raid = true, mates = 4, guests = 5, maj = false, hasG = true, allG = false },
  }
  for _, tc in ipairs(cases) do
    local members = {}
    for i = 1, tc.mates do
      members[#members + 1] = { name = "Mate" .. i, class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force" }
    end
    for i = 1, tc.guests do
      members[#members + 1] = { name = "Guest" .. i, class = "ROGUE", inMyGuild = false, guild = "Other Guild" }
    end
    Z.group = { raid = tc.raid, members = members }
    local ctx = GR.scanGroup()
    check(ctx.totalMembers == 1 + tc.mates + tc.guests, tc.label .. ": totalMembers")
    check(ctx.guildCount == 1 + tc.mates, tc.label .. ": guildCount")
    check(ctx.isGuildMajority == tc.maj, tc.label .. ": isGuildMajority expected " .. tostring(tc.maj))
    check(ctx.hasGuests == tc.hasG, tc.label .. ": hasGuests expected " .. tostring(tc.hasG))
    check(ctx.allGuild == tc.allG, tc.label .. ": allGuild expected " .. tostring(tc.allG))
  end

  -- Dynamic guild name (any guild, never hardcoded) + GetGuildInfo matching even when UnitIsInMyGuild == false
  local alt = mk("Vaelin", "PRIEST", { "Orc", "Orc" }, { guild = "Moonlight Vanguard" })
  alt.group = {
    raid = false,
    members = {
      { name = "Throk-Stormrage", class = "WARRIOR", inMyGuild = false, guild = "Moonlight Vanguard" },
      { name = "Zulja-Stormrage", class = "SHAMAN", inMyGuild = true, guild = "Moonlight Vanguard" },
      { name = "Brightblade-Area52", class = "PALADIN", inMyGuild = false, guild = "Silver Hand" },
    },
  }
  local altCtx = alt.ns.RpGuildRun.scanGroup()
  check(altCtx.guild == "Moonlight Vanguard", "dynamic guild name read from GetGuildInfo('player')")
  check(altCtx.isGuildMajority == true and altCtx.hasGuests == true, "dynamic guild majority detected")
  check(#altCtx.guildMates == 2 and altCtx.guildMates[1] == "Throk" and altCtx.guildMates[2] == "Zulja",
    "stripped -Realm from guildmates and matched via GetGuildInfo")
  check(#altCtx.guests == 1 and altCtx.guests[1] == "Brightblade", "stripped -Realm from guest")

  -- Unguilded player -> never guild majority
  local unguilded = mk("Drifter", "HUNTER", { "Tauren", "Tauren" }, { guild = "" })
  unguilded.group = {
    raid = false,
    members = { { name = "FriendOne", class = "MAGE", inMyGuild = true } },
  }
  local ugCtx = unguilded.ns.RpGuildRun.scanGroup()
  check(ugCtx.guild == nil and ugCtx.isGuildMajority == false, "unguilded player never triggers guild majority")

  -- Offline / unconnected skipping
  Z.group = {
    raid = false,
    members = {
      { name = "Throk", class = "WARRIOR", inMyGuild = true, offline = false },
      { name = "SleepyMate", class = "PRIEST", inMyGuild = true, offline = true },
      { name = "Brightblade", class = "ROGUE", inMyGuild = false, offline = false },
      { name = "OfflineGuest", class = "HUNTER", inMyGuild = false, offline = true },
    },
  }
  local offCtx = GR.scanGroup()
  check(#offCtx.guildMates == 1 and offCtx.guildMates[1] == "Throk", "skips offline guildmate")
  check(#offCtx.guests == 1 and offCtx.guests[1] == "Brightblade", "skips offline guest")
  check(offCtx.totalMembers == 3 and offCtx.guildCount == 2 and offCtx.isGuildMajority == true, "offline excluded from majority math")

  -- Target preference: targetGuest & targetMate (friendly living only) + hostile detection
  Z.group = {
    raid = false,
    members = {
      { name = "Throk", class = "WARRIOR", inMyGuild = true },
      { name = "Vaelin", class = "PRIEST", inMyGuild = true },
      { name = "Zulja", class = "SHAMAN", inMyGuild = true },
      { name = "Brightblade", class = "ROGUE", inMyGuild = false },
    },
  }
  Z.targetName, Z.targetHostile, Z.targetDead, Z.targetNpc = "Brightblade", nil, nil, nil
  local tgCtx = GR.scanGroup()
  check(tgCtx.targetGuest == "Brightblade" and tgCtx.targetMate == nil and tgCtx.targetIsHostile == false,
    "friendly living guest targeted -> targetGuest preferred")

  Z.targetName = "Vaelin"
  local tmCtx = GR.scanGroup()
  check(tmCtx.targetMate == "Vaelin" and tmCtx.targetGuest == nil, "friendly living guildmate targeted -> targetMate preferred")

  -- Dead target ignored
  Z.group.members[4].dead = true
  Z.targetName = "Brightblade"
  local deadCtx = GR.scanGroup()
  check(deadCtx.targetGuest == nil, "dead guest target not set as targetGuest")
  Z.group.members[4].dead = nil

  -- Hostile target sets targetIsHostile
  Z.targetName, Z.targetHostile, Z.targetNpc = "Ragnaros", true, true
  local foeCtx = GR.scanGroup()
  check(foeCtx.targetIsHostile == true and foeCtx.targetGuest == nil and foeCtx.targetMate == nil,
    "hostile enemy sets targetIsHostile = true")
  Z.targetName, Z.targetHostile, Z.targetNpc = nil, nil, nil

  -- Format list: 1, 2, 3, and 4+ names
  check(GR.formatList({ "Throk" }) == "Throk", "formatList 1 name")
  check(GR.formatList({ "Throk", "Vaelin" }) == "Throk and Vaelin", "formatList 2 names")
  check(GR.formatList({ "Throk", "Vaelin", "Zulja" }) == "Throk, Vaelin, and Zulja", "formatList 3 names")
  check(GR.formatList({ "Throk", "Vaelin", "Zulja", "Bram" }) == "Throk, Vaelin, and Zulja", "formatList caps at 3 names")

  -- Mate rotation via GR._mateBag (visits all 3 guildmates, never repeats back-to-back)
  GR.resetBags()
  local rotCtx = GR.scanGroup()
  local seenMates, lastMate = {}, nil
  for i = 1, 9 do
    local p = GR.pickNames(rotCtx)
    check(p.guild == "Fantasy Force", "pickNames guild")
    check(p.mate ~= nil and p.mate ~= lastMate, "pickNames draw " .. i .. " never repeats mate back-to-back")
    check(p.mate2 ~= nil and p.mate2 ~= p.mate, "pickNames provides distinct mate2")
    check(type(p.mates) == "string" and p.mates:find(p.mate, 1, true) ~= nil and p.mates:find(", and ", 1, true) ~= nil,
      "pickNames builds 3-mate Oxford list: " .. tostring(p.mates))
    check(p.guest == "Brightblade", "pickNames guest")
    seenMates[p.mate] = true
    lastMate = p.mate
  end
  check(seenMates.Throk and seenMates.Vaelin and seenMates.Zulja, "mate rotation visits all 3 guildmates")

  -- Target preference overrides rotation cleanly
  Z.targetName = "Zulja"
  local pref = GR.pickNames(GR.scanGroup())
  check(pref.mate == "Zulja", "targetMate preferred in pickNames")
  Z.targetName = nil

  -- Secret-value guards on every WoW API used by GR.scanGroup
  local sec = { __secret = true }
  local prevSecret = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == sec end

  local origGuildInfo = Z.env.GetGuildInfo
  Z.env.GetGuildInfo = function(u) if u == "player" then return sec end return origGuildInfo(u) end
  local s1 = GR.scanGroup()
  check(s1.guild == nil and s1.isGuildMajority == false, "secret GetGuildInfo('player') -> safe non-majority")
  Z.env.GetGuildInfo = origGuildInfo

  local origExists = Z.env.UnitExists
  Z.env.UnitExists = function() return sec end
  local s2 = GR.scanGroup()
  check(#s2.guildMates == 0 and #s2.guests == 0 and s2.isGuildMajority == false, "secret UnitExists -> safe empty scan")
  Z.env.UnitExists = origExists

  local origIsUnit = Z.env.UnitIsUnit
  Z.env.UnitIsUnit = function() return sec end
  local s3 = GR.scanGroup()
  check(#s3.guildMates == 0 and #s3.guests == 0, "secret UnitIsUnit -> safely skips ambiguous units")
  Z.env.UnitIsUnit = origIsUnit

  local origConn = Z.env.UnitIsConnected
  Z.env.UnitIsConnected = function() return sec end
  local s4 = GR.scanGroup()
  check(#s4.guildMates == 0 and #s4.guests == 0, "secret UnitIsConnected -> safely skips")
  Z.env.UnitIsConnected = origConn

  local origName = Z.env.UnitName
  Z.env.UnitName = function(u) if u == "party1" then return sec end return origName(u) end
  local s5 = GR.scanGroup()
  check(#s5.guildMates == 2, "secret UnitName on party1 skips only party1 without crashing")
  Z.env.UnitName = origName

  local origInMy = Z.env.UnitIsInMyGuild
  Z.env.UnitIsInMyGuild = function(u) if u == "party1" then return sec end return origInMy(u) end
  local s6 = GR.scanGroup()
  check(#s6.guildMates == 2, "secret UnitIsInMyGuild on party1 skips only party1")
  Z.env.UnitIsInMyGuild = origInMy

  Z.env.issecretvalue = prevSecret
  Z.group = nil
end

-- ================================================================ PART 3 ==
-- Exhaustive audit of all 312+ lines across all 13 voices x 6 pools x 6 races x light/thick x 4 channels
do
  local VOICES = {
    "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim",
    "jovial", "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
  }
  local POOLS = {
    "guest_welcome", "guest_farewell", "guild_social", "guild_battle", "guild_victory", "guild_farewell",
  }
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

  -- Collect every existing addon line so we guarantee global uniqueness
  local globalSeen = {}
  local function registerNested(tbl, prefix)
    if type(tbl) ~= "table" then return end
    for k, v in pairs(tbl) do
      if type(v) == "table" then
        if (v[1] == "say" or v[1] == "emote") and type(v[2]) == "string" then
          globalSeen[v[2]] = prefix .. "." .. tostring(k)
        else
          registerNested(v, prefix .. "." .. tostring(k))
        end
      end
    end
  end
  registerNested(V.LINES, "V.LINES")
  registerNested(TG and TG.LINES, "TG.LINES")
  registerNested(CL and CL.LEVEL_LINES, "CL.LEVEL")
  registerNested(CL and CL.VENDOR_LINES, "CL.VENDOR")
  registerNested(CL and CL.TITLE_LINES, "CL.TITLE")
  registerNested(CS and CS.LINES, "CS.LINES")
  registerNested(ZL and ZL.LINES, "ZL.LINES")
  registerNested(SZ and SZ.LINES, "SZ.LINES")
  registerNested(EL and EL.BOSSES, "EL.BOSSES")

  -- Stress-test names: packed with accent triggers AND long!
  local TRAP_NAMES = {
    guild = "Fantasy Force",
    mate = "TheodoraMoonstar",
    mate2 = "Friend",
    mates = "Theodora, Silverfang, and Zuljin",
    guest = "Brightblade",
  }
  local ACCENT_TRAP = {
    guild = "Fantasy Force",
    mate = "Theodora",
    mate2 = "Great",
    mates = "Theodora, Friend, and Great",
    guest = "Friend",
  }

  local totalLines = 0
  for _, poolKey in ipairs(POOLS) do
    local byVoice = GR.LINES[poolKey]
    check(type(byVoice) == "table", "GR.LINES." .. poolKey .. " exists")
    for _, voice in ipairs(VOICES) do
      local list = byVoice[voice]
      local where = "GR." .. poolKey .. "." .. voice
      check(type(list) == "table" and #list >= 4,
        where .. ": expected >= 4 lines, got " .. tostring(list and #list))
      local emoteCount, mateCount, matesCount = 0, 0, 0
      for i, e in ipairs(list) do
        totalLines = totalLines + 1
        local loc = where .. "[" .. i .. "]"
        local lkind, text, anim = e[1], e[2], e[3]
        check(lkind == "say" or lkind == "emote", loc .. ": kind must be say or emote")
        if lkind == "emote" then emoteCount = emoteCount + 1 end
        check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
        check(not globalSeen[text], loc .. ": duplicate line (" .. tostring(globalSeen[text]) .. "): " .. text)
        globalSeen[text] = loc

        -- Never hardcode "Fantasy Force"
        check(not text:lower():find("fantasy force", 1, true), loc .. ": must use {guild}, never hardcode Fantasy Force")
        check(text:find("{guild}", 1, true) ~= nil, loc .. ": must include {guild}: " .. text)

        local hasMate = text:find("{mate}", 1, true) ~= nil
        local hasMates = text:find("{mates}", 1, true) ~= nil
        local hasGuest = text:find("{guest}", 1, true) ~= nil
        if hasMate then mateCount = mateCount + 1 end
        if hasMates then matesCount = matesCount + 1 end

        if poolKey == "guest_welcome" or poolKey == "guest_farewell" then
          check(hasGuest, loc .. ": guest pool must include {guest}: " .. text)
        else
          check(hasMate or hasMates, loc .. ": guild pool must include {mate} or {mates}: " .. text)
        end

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

        -- Valid R.ANIMS uppercase token only, zero R.TALK_ANIMS
        if anim ~= nil then
          check(type(anim) == "string" and anim ~= "", loc .. ": non-empty anim")
          check(anim == anim:upper(), loc .. ": anim must be uppercase: " .. anim)
          check(not BAD_ANIM[anim], loc .. ": banned talk anim: " .. anim)
          check(ANIM_OK[anim], loc .. ": anim must be in R.ANIMS: " .. anim)
        end

        -- Emote formatting
        if lkind == "emote" then
          check(text:match("^%l"), loc .. ": emote must start lowercase: " .. text)
          local q = select(2, text:gsub(QUOTE, ""))
          check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), loc .. ": valid emote quote pairing: " .. text)
        end

        -- Indoor safety on raw text
        check(not R.isOutdoorLine(text), loc .. ": must be indoor-safe: " .. text)

        -- Accent shaping across all 6 races x light/thick + post-accent exact name safety + byte caps
        for _, r in ipairs(RACES) do
          for _, strg in ipairs({ "light", "thick" }) do
            local shaped = V.make(text, r, strg, "Human")
            check(shaped:find("{guild}", 1, true) ~= nil,
              loc .. " (" .. r .. "/" .. strg .. "): {guild} survives V.make: " .. shaped)
            if hasMate then
              check(shaped:find("{mate}", 1, true) ~= nil, loc .. " (" .. r .. "/" .. strg .. "): {mate} survives V.make")
            end
            if hasMates then
              check(shaped:find("{mates}", 1, true) ~= nil, loc .. " (" .. r .. "/" .. strg .. "): {mates} survives V.make")
            end
            if hasGuest then
              check(shaped:find("{guest}", 1, true) ~= nil, loc .. " (" .. r .. "/" .. strg .. "): {guest} survives V.make")
            end

            local expandedLong = GR.applyNames(shaped, TRAP_NAMES, R.LIMIT)
            local expandedTrap = GR.applyNames(shaped, ACCENT_TRAP, R.LIMIT)

            check(not expandedLong:find("[{}]"), loc .. " (" .. r .. "/" .. strg .. "): unresolved token: " .. expandedLong)
            check(not expandedLong:find("%%t"), loc .. " (" .. r .. "/" .. strg .. "): unexpected %t: " .. expandedLong)
            check(not R.isOutdoorLine(expandedLong), loc .. " (" .. r .. "/" .. strg .. "): indoor-safe after shaping: " .. expandedLong)
            check(#expandedLong <= R.LIMIT, loc .. " (" .. r .. "/" .. strg .. "): <= 253B (got " .. #expandedLong .. "): " .. expandedLong)

            -- Verify exact preservation of accent-trigger names
            check(expandedTrap:find("Fantasy Force", 1, true) ~= nil,
              loc .. " (" .. r .. "/" .. strg .. "): exact 'Fantasy Force' preserved: " .. expandedTrap)
            if hasMate then
              check(expandedTrap:find("Theodora", 1, true) ~= nil,
                loc .. " (" .. r .. "/" .. strg .. "): exact 'Theodora' preserved: " .. expandedTrap)
            end
            if hasMates then
              check(expandedTrap:find("Theodora, Friend, and Great", 1, true) ~= nil,
                loc .. " (" .. r .. "/" .. strg .. "): exact 'Theodora, Friend, and Great' preserved: " .. expandedTrap)
            end
            if hasGuest then
              check(expandedTrap:find("Friend", 1, true) ~= nil,
                loc .. " (" .. r .. "/" .. strg .. "): exact 'Friend' preserved: " .. expandedTrap)
            end

            for b = 1, #expandedLong do
              local code = string.byte(expandedLong, b)
              check(code >= 32 and code <= 126, loc .. " (" .. r .. "/" .. strg .. "): ASCII after shaping: " .. expandedLong)
            end

            local lineObj = { kind = lkind, text = expandedLong, anim = anim }
            check(R.problem(lineObj) == nil, loc .. " (" .. r .. "/" .. strg .. "): R.problem failed: " .. tostring(R.problem(lineObj)))

            -- R.outgoing across all 4 channels x castMode: strictly 1 msg, <= 255B, preserves names!
            for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
              for _, castMode in ipairs({ false, true }) do
                local out = R.outgoing(lineObj, chatType, false, castMode)
                check(#out == 1, loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): strictly 1 outgoing msg")
                local msg = out[1].text
                check(#msg <= 255, loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): <= 255B (got " .. #msg .. ")")
                check(msg:find("Fantasy Force", 1, true) ~= nil,
                  loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing preserves guild name: " .. msg)
                if hasGuest then
                  check(msg:find("Brightblade", 1, true) ~= nil,
                    loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing preserves guest name: " .. msg)
                end
                if hasMate then
                  check(msg:find("TheodoraMoonstar", 1, true) ~= nil,
                    loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing preserves mate name: " .. msg)
                end
                if hasMates then
                  check(msg:find("Theodora, Silverfang, and Zuljin", 1, true) ~= nil,
                    loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing preserves mates list: " .. msg)
                end
              end
            end
          end
        end
      end

      check(emoteCount >= 1, where .. ": must have >= 1 emote, got " .. emoteCount)
      if poolKey == "guest_welcome" then
        check(mateCount >= 2, where .. ": guest_welcome must use {mate} on >= 2 lines, got " .. mateCount)
      elseif poolKey == "guild_social" then
        check(matesCount >= 1, where .. ": guild_social must use {mates} on >= 1 line, got " .. matesCount)
        check(mateCount >= 2, where .. ": guild_social must use {mate} on >= 2 lines, got " .. mateCount)
      end
    end
  end
  check(totalLines >= 312, "expected >= 312 total guild-run lines, got " .. totalLines)

  -- Prose receives Troll thick accent while raw names stay untouched
  local trollWho = R.who({ voice = "jovial", race = "troll", strength = "thick", class = "MAGE" })
  local rawSent = "Good to have {guest} with {guild} and {mate} on the line!"
  local shaped = V.make(rawSent, trollWho.race, trollWho.strength)
  local final = GR.applyNames(shaped, { guild = "Fantasy Force", guest = "Friend", mate = "Theodora" })
  check(final:find("wit ", 1, true) ~= nil or final:find("da ", 1, true) ~= nil,
    "prose receives Troll thick accent: " .. final)
  check(final:find("Fantasy Force", 1, true) ~= nil and final:find("Friend", 1, true) ~= nil and final:find("Theodora", 1, true) ~= nil,
    "raw guild/guest/mate names untouched by Troll thick accent: " .. final)

  -- Extreme-length clamping preserves <= 253B and closing quote
  local huge = string.rep("VeryLongGuildName", 20)
  local clamped = GR.applyNames('salutes proudly. "Welcome to {guild}, {guest}!"', { guild = huge, guest = "Brightblade" }, R.LIMIT)
  check(#clamped <= R.LIMIT, "extreme name clamped <= 253B, got " .. #clamped)
  check(clamped:sub(-1) == '"', "clamped quote-ending emote keeps closing quote")
end

-- ================================================================ PART 4 ==
-- R.next smart blending, @guildrun:<pool> shuffle-bag dedupe, priority & isolation
do
  local rngLow = function(n) if n then return 1 end return 0.1 end
  local rngMid = function(n) if n then return 1 end return 0.44 end
  local rngHigh = function(n) if n then return 1 end return 0.9 end
  local who = R.who({ voice = "jovial", race = "troll", strength = "thick", class = "MAGE" })
  local built = R.builtin(who)

  local guestCtx = {
    guild = "Fantasy Force",
    guildMates = { "Throk", "Vaelin", "Zulja" },
    guests = { "Brightblade" },
    totalMembers = 5,
    guildCount = 4,
    isGuildMajority = true,
    hasGuests = true,
    allGuild = false,
    targetIsHostile = false,
  }
  local allGuildCtx = {
    guild = "Fantasy Force",
    guildMates = { "Throk", "Vaelin", "Zulja" },
    guests = {},
    totalMembers = 4,
    guildCount = 4,
    isGuildMajority = true,
    hasGuests = false,
    allGuild = true,
    targetIsHostile = false,
  }
  local pugCtx = {
    guild = "Fantasy Force",
    guildMates = { "Throk" },
    guests = { "Guest1", "Guest2", "Guest3" },
    totalMembers = 5,
    guildCount = 2,
    isGuildMajority = false,
    hasGuests = true,
    allGuild = false,
    targetIsHostile = false,
  }

  -- Verify guest_welcome (0.50) fires at rng = 0.44, falls back at rng = 0.90, deduplicates templates even as mate rotates!
  local sitHello = R.find(built, "hello")
  local gwPool = {}
  for _, l in ipairs(GR.lines(who, "guest_welcome")) do gwPool[l.id] = true end
  local db, seenIds, lastId = {}, {}, nil
  for i = 1, 8 do
    local l = R.next(db, who, sitHello, rngMid, nil, nil, nil, nil, nil, nil, nil, nil, guestCtx)
    check(l and gwPool[l.id], "guest_welcome draw " .. i .. " fires at rng=0.44 (< 0.50)")
    check(l.id ~= lastId, "guest_welcome never repeats template back-to-back even as mate rotates")
    check(l.text:find("Fantasy Force", 1, true) ~= nil and l.text:find("Brightblade", 1, true) ~= nil,
      "guest_welcome substitutes exact guild and guest: " .. l.text)
    lastId = l.id
    seenIds[l.id] = true
  end
  local idCount = 0
  for _ in pairs(seenIds) do idCount = idCount + 1 end
  check(idCount == 4, "guest_welcome visits all 4 templates in @guildrun:guest_welcome bag, got " .. idCount)
  check(type(db.rpLines.bags[R.setKey(who)]["@guildrun:guest_welcome"]) == "table",
    "uses dedicated @guildrun:guest_welcome bag")

  -- rng >= 0.50 falls back to standard pool
  local stdHello = R.next(db, who, sitHello, rngHigh, nil, nil, nil, nil, nil, nil, nil, nil, guestCtx)
  check(stdHello and not gwPool[stdHello.id or stdHello.text], "rng >= 0.50 falls back to standard hello")

  -- Banter (0.38) fires at rng = 0.10, does NOT fire at rng = 0.44
  local sitJoke = R.find(built, "joke")
  local gsPool = {}
  for _, l in ipairs(GR.lines(who, "guild_social")) do gsPool[l.id] = true end
  local lJokeHit = R.next({}, who, sitJoke, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, guestCtx)
  check(lJokeHit and gsPool[lJokeHit.id], "guild_social fires on joke at rng=0.10 (< 0.38)")
  local lJokeMiss = R.next({}, who, sitJoke, rngMid, nil, nil, nil, nil, nil, nil, nil, nil, guestCtx)
  check(lJokeMiss and not gsPool[lJokeMiss.id or lJokeMiss.text], "guild_social yields at rng=0.44 (>= 0.38)")

  -- All-guild farewell fires on bye/thanks; guest_farewell fires when hasGuests
  local sitBye = R.find(built, "bye")
  local gfPool, gsfPool = {}, {}
  for _, l in ipairs(GR.lines(who, "guild_farewell")) do gfPool[l.id] = true end
  for _, l in ipairs(GR.lines(who, "guest_farewell")) do gsfPool[l.id] = true end
  local lAllBye = R.next({}, who, sitBye, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, allGuildCtx)
  check(lAllBye and gfPool[lAllBye.id], "allGuild bye draws from guild_farewell")
  local lGuestBye = R.next({}, who, sitBye, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, guestCtx)
  check(lGuestBye and gsfPool[lGuestBye.id], "hasGuests bye draws from guest_farewell")

  -- Never fires in PUG non-majority group
  local lPug = R.next({}, who, sitHello, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, pugCtx)
  check(lPug and not gwPool[lPug.id or lPug.text] and not gsPool[lPug.id or lPug.text],
    "non-majority PUG never triggers guild-run banter")

  -- Priority: target-guild praise on a non-guild target (ally_guild) wins before RpGuildRun!
  local tgAlly = { guild = "Dawnbreakers", kind = "ally_guild", name = "Brightblade" }
  local lPriority = R.next({}, who, sitHello, rngLow, "Brightblade", nil, nil, nil, nil, nil, nil, nil, tgAlly, guestCtx)
  check(lPriority and lPriority.text:find("{tguild}", 1, true) ~= nil,
    "target-guild praise on non-guild target keeps priority over RpGuildRun: " .. tostring(lPriority and lPriority.text))

  -- Hostile target suppresses guest_welcome on hello, while allowing guild_battle on onward/fight/taunt
  local hostileCtx = {}
  for k, v in pairs(guestCtx) do hostileCtx[k] = v end
  hostileCtx.targetIsHostile = true
  local lHostileHello = R.next({}, who, sitHello, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, hostileCtx)
  check(lHostileHello and not gwPool[lHostileHello.id or lHostileHello.text] and not gsPool[lHostileHello.id or lHostileHello.text],
    "hostile target suppresses guest_welcome & guild_social on hello")
  local sitOnward = R.find(built, "onward")
  local gbPool = {}
  for _, l in ipairs(GR.lines(who, "guild_battle")) do gbPool[l.id] = true end
  local lHostileOnward = R.next({}, who, sitOnward, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, hostileCtx)
  check(lHostileOnward and gbPool[lHostileOnward.id], "guild_battle still fires on onward with hostile target")
end

-- ================================================================ PART 5 ==
-- End-to-end /rp commands in guild-majority+guest, all-guild, PUG-minority, and solo groups
do
  local origRandom = math.random
  math.random = function(n) if n then return 1 end return 0.05 end
  local ok, err = pcall(function()
    -- 1. Guild-majority + guest group (4/5)
    Z.group = {
      raid = false,
      members = {
        { name = "Throk", class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force" },
        { name = "Vaelin", class = "PRIEST", inMyGuild = true, guild = "Fantasy Force" },
        { name = "Zulja", class = "SHAMAN", inMyGuild = true, guild = "Fantasy Force" },
        { name = "Brightblade", class = "ROGUE", inMyGuild = false },
      },
    }
    Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = nil, nil, nil, nil
    GR.resetBags()

    for _, cmd in ipairs({ "/rp hello", "/rp bye", "/rp victory", "/rp joke", "/rp onward" }) do
      local n = #(Z.said or {})
      check(slash(Z, cmd), cmd .. " (guest group) succeeds")
      local msgs = sent(Z, n)
      check(#msgs == 1, cmd .. " emits strictly 1 SendChatMessage, got " .. #msgs)
      local msg = msgs[1]
      check(msg:find("Fantasy Force", 1, true) ~= nil, cmd .. " includes live guild name: " .. msg)
      check(not msg:find("[{}]"), cmd .. " leaves zero unresolved tokens: " .. msg)
      if cmd == "/rp hello" or cmd == "/rp bye" then
        check(msg:find("Brightblade", 1, true) ~= nil, cmd .. " welcomes/thanks guest Brightblade: " .. msg)
      else
        check(msg:find("Throk", 1, true) or msg:find("Vaelin", 1, true) or msg:find("Zulja", 1, true),
          cmd .. " injects guildmate name: " .. msg)
      end
    end

    -- Dedicated /rp guildrun and all 3 aliases
    for _, cmd in ipairs({ "/rp guildrun", "/rp squad", "/rp guildbanter", "/rp ffrun" }) do
      local n = #(Z.said or {})
      check(slash(Z, cmd), cmd .. " succeeds")
      local msgs = sent(Z, n)
      check(#msgs == 1, cmd .. " emits strictly 1 SendChatMessage")
      check(msgs[1]:find("Fantasy Force", 1, true) ~= nil and msgs[1]:find("Brightblade", 1, true) ~= nil,
        cmd .. " welcomes guest into Fantasy Force: " .. msgs[1])
    end

    -- Numbered /rp hello 2 is NEVER overridden by guild-run blending
    local nNum = #(Z.said or {})
    check(slash(Z, "/rp hello 2"), "/rp hello 2 succeeds")
    local numMsgs = sent(Z, nNum)
    check(#numMsgs == 1, "/rp hello 2 emits 1 message")
    check(not numMsgs[1]:find("Brightblade", 1, true) and not numMsgs[1]:find("Fantasy Force", 1, true),
      "/rp hello 2 sends explicit line 2, not guild-run blend: " .. numMsgs[1])

    -- 2. All-guild group (5/5)
    Z.group = {
      raid = false,
      members = {
        { name = "Throk", class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force" },
        { name = "Vaelin", class = "PRIEST", inMyGuild = true, guild = "Fantasy Force" },
        { name = "Zulja", class = "SHAMAN", inMyGuild = true, guild = "Fantasy Force" },
        { name = "Krag", class = "DRUID", inMyGuild = true, guild = "Fantasy Force" },
      },
    }
    for _, cmd in ipairs({ "/rp hello", "/rp bye", "/rp victory", "/rp joke", "/rp onward", "/rp guildrun" }) do
      local n = #(Z.said or {})
      check(slash(Z, cmd), cmd .. " (all-guild) succeeds")
      local msgs = sent(Z, n)
      check(#msgs == 1, cmd .. " (all-guild) emits strictly 1 SendChatMessage")
      local msg = msgs[1]
      check(msg:find("Fantasy Force", 1, true) ~= nil, cmd .. " (all-guild) includes guild name: " .. msg)
      check(msg:find("Throk", 1, true) or msg:find("Vaelin", 1, true) or msg:find("Zulja", 1, true) or msg:find("Krag", 1, true),
        cmd .. " (all-guild) names guildmates: " .. msg)
      check(not msg:find("[{}]"), cmd .. " (all-guild) leaves zero unresolved tokens: " .. msg)
    end

    -- 3. PUG-minority group (2/5): no guild-run banter; /rp guildrun prints 1-line hint & sends 0 chat
    Z.group = {
      raid = false,
      members = {
        { name = "Throk", class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force" },
        { name = "Stranger1", class = "MAGE", inMyGuild = false },
        { name = "Stranger2", class = "PRIEST", inMyGuild = false },
        { name = "Stranger3", class = "ROGUE", inMyGuild = false },
      },
    }
    local nPug = #(Z.said or {})
    check(slash(Z, "/rp hello"), "/rp hello (PUG-minority) succeeds")
    local pugMsgs = sent(Z, nPug)
    check(#pugMsgs == 1, "/rp hello (PUG-minority) emits 1 standard message")
    check(not pugMsgs[1]:find("Stranger1", 1, true) and not pugMsgs[1]:find("Throk", 1, true),
      "PUG-minority does not emit guild-run banter: " .. pugMsgs[1])

    local nSaidPug, nChatPug = #(Z.said or {}), #Z.chat
    check(slash(Z, "/rp guildrun"), "/rp guildrun runs safely in PUG-minority")
    check(#(Z.said or {}) == nSaidPug, "/rp guildrun sends 0 chat messages in PUG-minority")
    check(printed(Z, "guild-majority", nChatPug + 1), "/rp guildrun prints friendly 1-line hint in PUG-minority")

    -- 4. Solo: /rp guildrun prints hint & sends 0 chat; /rp guild still works for RpTargetGuild!
    Z.group = nil
    local nSaidSolo, nChatSolo = #(Z.said or {}), #Z.chat
    check(slash(Z, "/rp guildrun"), "/rp guildrun runs safely when solo")
    check(#(Z.said or {}) == nSaidSolo, "/rp guildrun sends 0 chat messages when solo")
    check(printed(Z, "guild-majority", nChatSolo + 1), "/rp guildrun prints friendly hint when solo")

    Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = "Thrall", "Dawnbreakers", nil, false
    local nTg = #(Z.said or {})
    check(slash(Z, "/rp guild"), "/rp guild still executes RpTargetGuild")
    local tgMsgs = sent(Z, nTg)
    check(#tgMsgs == 1 and tgMsgs[1]:find("Dawnbreakers", 1, true) ~= nil,
      "/rp guild still praises targeted guild: " .. tostring(tgMsgs[1]))
  end)
  math.random = origRandom
  Z.group = nil
  Z.targetName, Z.targetGuild, Z.targetHostile = nil, nil, nil
  check(ok, tostring(err))
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(Z.env.UISpecialFrames == nil or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames writes")
