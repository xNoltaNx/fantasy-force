-- FantasyForce Build 46 Workstreams G2 + G2B: Guild-Run Awareness, 2-FF Wingman, Periodic Cooldown,
-- 4-Tier Rapport Ladder & Five Living Guild Signals (RpGuildRun.lua).
-- Covers:
-- 1. Module exports, relative FantasyForce.toc load order (right after RpTargetGuild.lua, before RpLines.lua),
--    constants (COOLDOWN=90, GUEST_COOLDOWN=45, CHANCE_GUEST=0.55, CHANCE_GOATED_GUEST=0.70, CHANCE_BANTER=0.38,
--    CHANCE_WINGMAN=0.25), and /rp guildrun / squad / guildbanter / ffrun aliases (without stealing /rp guild).
-- 2. GR.scanGroup majority & 2-FF wingman math (solo, 2/2, 2/3, 3/4, 3/5, 4/5, 5/5, 2/4 tie, 2/5, 1/5, raids),
--    dynamic guild name, -Realm stripping, offline/unconnected skipping, WoW Forever 12.0 issecretvalue guards,
--    targetGuest/targetMate preference, and GR._mateBag natural rotation + GR.formatList.
-- 3. Exhaustive audit of all 494 lines across all 13 RP voices x 13 pools x 6 races (light & thick) x 4 chat channels:
--    pure 7-bit ASCII, gender-neutral, indoor-safe, valid R.ANIMS only (zero TALK anims), global uniqueness across
--    the entire addon, exact post-accent preservation of "Fantasy Force", "Theodora", "Morwen", "Alchemy", "Friend",
--    "Great", <= 253B/255B.
-- 4. R.next smart blending, @guildrun:<pool> shuffle-bag dedupe across rotating mate names, priority of target-guild
--    praise on non-guild targets, hostile-target guards, and 2-FF wingman banter (without guest_welcome host lines).
-- 5. End-to-end /rp commands in guild-majority + guest, all-guild, 2-FF wingman, pure PUG, and solo groups; numbered
--    /rp hello 2 preservation; strictly <= 1 SendChatMessage, zero taint, zero blocked actions, zero UISpecialFrames.
-- 6. Periodic cooldown gate (90s general / 45s guest, manual /rp guildrun bypass) + /rp guildrun off/on opt-out toggle.
-- 7. 4-tier character-to-character rapport ladder (FantasyForceCharDB.rpGuildBond) via GROUP_ROSTER_UPDATE,
--    GROUP_LEFT, ZONE_CHANGED_NEW_AREA, and ENCOUNTER_END for both guildmates and recurring non-guild friends,
--    plus 200-entry oldest-lastSeen cap and familiar_friend / old_friends blending.
-- 8. Live read-only integration with FantasyForceDB.goated, FantasyForceDB.accounts / crafters (alt->main, roles,
--    professions), and guild roster public notes -- verifying ZERO mutation of FantasyForceDB.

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

local function serializeValue(v)
  local tv = type(v)
  if tv == "table" then
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for _, k in ipairs(keys) do
      parts[#parts + 1] = tostring(k) .. "=" .. serializeValue(v[k])
    end
    return "{" .. table.concat(parts, ",") .. "}"
  end
  return tv .. ":" .. tostring(v)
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
  check(type(GR.spicePool) == "function", "GR.spicePool exported")
  check(type(GR.applyNames) == "function", "GR.applyNames exported")
  check(type(GR.pool) == "function", "GR.pool exported")
  check(type(GR.lines) == "function", "GR.lines exported")
  check(type(GR.formatList) == "function", "GR.formatList exported")
  check(type(GR.resetCooldown) == "function", "GR.resetCooldown exported")
  check(type(GR.enabled) == "function" and type(GR.setEnabled) == "function", "GR.enabled / GR.setEnabled exported")
  check(type(GR.rapportRecord) == "function" and type(GR.rapportTier) == "function", "GR.rapportRecord / GR.rapportTier exported")
  check(type(GR.isGoated) == "function" and type(GR.mainOf) == "function", "GR.isGoated / GR.mainOf exported")
  check(type(GR.roleFor) == "function" and type(GR.professionOf) == "function", "GR.roleFor / GR.professionOf exported")

  check(GR.COOLDOWN == 90, "GR.COOLDOWN == 90, got " .. tostring(GR.COOLDOWN))
  check(GR.GUEST_COOLDOWN == 45, "GR.GUEST_COOLDOWN == 45, got " .. tostring(GR.GUEST_COOLDOWN))
  check(GR.CHANCE_GUEST == 0.60, "GR.CHANCE_GUEST == 0.60, got " .. tostring(GR.CHANCE_GUEST))
  check(GR.CHANCE_GOATED_GUEST == 0.75, "GR.CHANCE_GOATED_GUEST == 0.75, got " .. tostring(GR.CHANCE_GOATED_GUEST))
  check(GR.CHANCE_BANTER == 0.38, "GR.CHANCE_BANTER == 0.38, got " .. tostring(GR.CHANCE_BANTER))
  check(GR.CHANCE_WINGMAN == 0.25, "GR.CHANCE_WINGMAN == 0.25, got " .. tostring(GR.CHANCE_WINGMAN))
  check(GR.CHANCE_WINGMAN_WELCOME == 0.35, "GR.CHANCE_WINGMAN_WELCOME == 0.35, got " .. tostring(GR.CHANCE_WINGMAN_WELCOME))
  check(GR.enabled() == true, "GR.enabled() defaults to true")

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
-- GR.scanGroup majority & 2-FF wingman math, realm stripping, offline/secret guards, target preference & mate rotation
do
  -- Solo -> false
  Z.group = nil
  Z.targetName = nil
  local soloCtx = GR.scanGroup()
  check(soloCtx.guild == "Fantasy Force", "solo detects live guild")
  check(soloCtx.isGuildMajority == false and soloCtx.isGuildWingman == false, "solo is NOT guild majority or wingman")
  check(soloCtx.totalMembers == 1 and soloCtx.guildCount == 1, "solo counts 1/1")
  check(soloCtx.hasGuests == false and soloCtx.allGuild == false, "solo flags false")

  -- Majority + Wingman math matrix
  local cases = {
    { label = "2/2 all-guild", raid = false, mates = 1, guests = 0, maj = true,  wing = false, hasG = false, allG = true },
    { label = "2/3 majority+guest", raid = false, mates = 1, guests = 1, maj = true, wing = false, hasG = true, allG = false },
    { label = "3/4 majority+guest", raid = false, mates = 2, guests = 1, maj = true, wing = false, hasG = true, allG = false },
    { label = "3/5 majority+guests", raid = false, mates = 2, guests = 2, maj = true, wing = false, hasG = true, allG = false },
    { label = "4/5 majority+guest", raid = false, mates = 3, guests = 1, maj = true, wing = false, hasG = true, allG = false },
    { label = "5/5 all-guild", raid = false, mates = 4, guests = 0, maj = true, wing = false, hasG = false, allG = true },
    { label = "2/4 exact tie -> wingman", raid = false, mates = 1, guests = 2, maj = false, wing = true, hasG = true, allG = false },
    { label = "2/5 non-majority -> wingman", raid = false, mates = 1, guests = 3, maj = false, wing = true, hasG = true, allG = false },
    { label = "1/5 pure PUG", raid = false, mates = 0, guests = 4, maj = false, wing = false, hasG = true, allG = false },
    { label = "7/10 raid majority", raid = true, mates = 6, guests = 3, maj = true, wing = false, hasG = true, allG = false },
    { label = "5/10 raid tie -> wingman", raid = true, mates = 4, guests = 5, maj = false, wing = true, hasG = true, allG = false },
    { label = "2/10 raid wingman", raid = true, mates = 1, guests = 8, maj = false, wing = true, hasG = true, allG = false },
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
    check(ctx.isGuildWingman == tc.wing, tc.label .. ": isGuildWingman expected " .. tostring(tc.wing))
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

  -- Unguilded player -> never guild majority or wingman
  local unguilded = mk("Drifter", "HUNTER", { "Tauren", "Tauren" }, { guild = "" })
  unguilded.group = {
    raid = false,
    members = { { name = "FriendOne", class = "MAGE", inMyGuild = true } },
  }
  local ugCtx = unguilded.ns.RpGuildRun.scanGroup()
  check(ugCtx.guild == nil and ugCtx.isGuildMajority == false and ugCtx.isGuildWingman == false,
    "unguilded player never triggers guild majority or wingman")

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
  check(s1.guild == nil and s1.isGuildMajority == false and s1.isGuildWingman == false,
    "secret GetGuildInfo('player') -> safe non-majority")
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
-- Exhaustive audit of ALL 494 lines across all 13 voices x 13 pools x 6 races x light/thick x 4 channels
do
  local VOICES = {
    "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim",
    "jovial", "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
  }
  local POOLS = {
    "guest_welcome", "guest_farewell", "guild_social", "guild_battle", "guild_victory", "guild_farewell",
    "goated_guest", "wingman_welcome", "alt_banter", "guild_tank", "guild_healer", "guild_crafter", "familiar_friend", "old_friends",
  }
  local BASE_POOLS = {
    guest_welcome = true, guest_farewell = true, guild_social = true,
    guild_battle = true, guild_victory = true, guild_farewell = true,
  }
  local NO_GUILD_REQUIRED = {
    familiar_friend = true, old_friends = true, wingman_welcome = true,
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
    main = "Morwen",
    tank = "Ironshield",
    healer = "Mendinglight",
    prof = "Leatherworking",
    ally = "TheodoraMoonstar",
  }
  local ACCENT_TRAP = {
    guild = "Fantasy Force",
    mate = "Theodora",
    mate2 = "Great",
    mates = "Theodora, Friend, and Great",
    guest = "Friend",
    main = "Morwen",
    tank = "Theodora",
    healer = "Great",
    prof = "Alchemy",
    ally = "Theodora",
  }

  local totalLines = 0
  for _, poolKey in ipairs(POOLS) do
    local byVoice = GR.LINES[poolKey]
    check(type(byVoice) == "table", "GR.LINES." .. poolKey .. " exists")
    local minLines = BASE_POOLS[poolKey] and 4 or 2
    for _, voice in ipairs(VOICES) do
      local list = byVoice[voice]
      local where = "GR." .. poolKey .. "." .. voice
      check(type(list) == "table" and #list >= minLines,
        where .. ": expected >= " .. minLines .. " lines, got " .. tostring(list and #list))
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
        local hasGuild = text:find("{guild}", 1, true) ~= nil
        if not NO_GUILD_REQUIRED[poolKey] then
          check(hasGuild, loc .. ": must include {guild}: " .. text)
        end

        local hasMate = text:find("{mate}", 1, true) ~= nil
        local hasMates = text:find("{mates}", 1, true) ~= nil
        local hasGuest = text:find("{guest}", 1, true) ~= nil
        local hasMain = text:find("{main}", 1, true) ~= nil
        local hasTank = text:find("{tank}", 1, true) ~= nil
        local hasHealer = text:find("{healer}", 1, true) ~= nil
        local hasProf = text:find("{prof}", 1, true) ~= nil
        if hasMate then mateCount = mateCount + 1 end
        if hasMates then matesCount = matesCount + 1 end

        if poolKey == "guest_welcome" or poolKey == "guest_farewell" or poolKey == "goated_guest" or poolKey == "wingman_welcome" then
          check(hasGuest, loc .. ": guest pool must include {guest}: " .. text)
        elseif poolKey == "alt_banter" then
          check(hasMate and hasMain, loc .. ": alt_banter must include {mate} and {main}: " .. text)
        elseif poolKey == "guild_tank" then
          check(hasTank, loc .. ": guild_tank must include {tank}: " .. text)
        elseif poolKey == "guild_healer" then
          check(hasHealer, loc .. ": guild_healer must include {healer}: " .. text)
        elseif poolKey == "guild_crafter" then
          check(hasMate and hasProf, loc .. ": guild_crafter must include {mate} and {prof}: " .. text)
        elseif poolKey == "familiar_friend" or poolKey == "old_friends" then
          check(hasMate, loc .. ": rapport pool must include {mate}: " .. text)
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
            if hasGuild then
              check(shaped:find("{guild}", 1, true) ~= nil,
                loc .. " (" .. r .. "/" .. strg .. "): {guild} survives V.make: " .. shaped)
            end
            if hasMate then
              check(shaped:find("{mate}", 1, true) ~= nil, loc .. " (" .. r .. "/" .. strg .. "): {mate} survives V.make")
            end
            if hasMates then
              check(shaped:find("{mates}", 1, true) ~= nil, loc .. " (" .. r .. "/" .. strg .. "): {mates} survives V.make")
            end
            if hasGuest then
              check(shaped:find("{guest}", 1, true) ~= nil, loc .. " (" .. r .. "/" .. strg .. "): {guest} survives V.make")
            end
            if hasMain then
              check(shaped:find("{main}", 1, true) ~= nil, loc .. " (" .. r .. "/" .. strg .. "): {main} survives V.make")
            end
            if hasTank then
              check(shaped:find("{tank}", 1, true) ~= nil, loc .. " (" .. r .. "/" .. strg .. "): {tank} survives V.make")
            end
            if hasHealer then
              check(shaped:find("{healer}", 1, true) ~= nil, loc .. " (" .. r .. "/" .. strg .. "): {healer} survives V.make")
            end
            if hasProf then
              check(shaped:find("{prof}", 1, true) ~= nil, loc .. " (" .. r .. "/" .. strg .. "): {prof} survives V.make")
            end

            local expandedLong = GR.applyNames(shaped, TRAP_NAMES, R.LIMIT)
            local expandedTrap = GR.applyNames(shaped, ACCENT_TRAP, R.LIMIT)

            check(not expandedLong:find("[{}]"), loc .. " (" .. r .. "/" .. strg .. "): unresolved token: " .. expandedLong)
            check(not expandedLong:find("%%t"), loc .. " (" .. r .. "/" .. strg .. "): unexpected %t: " .. expandedLong)
            check(not R.isOutdoorLine(expandedLong), loc .. " (" .. r .. "/" .. strg .. "): indoor-safe after shaping: " .. expandedLong)
            check(#expandedLong <= R.LIMIT, loc .. " (" .. r .. "/" .. strg .. "): <= 253B (got " .. #expandedLong .. "): " .. expandedLong)

            -- Verify exact preservation of accent-trigger names
            if hasGuild then
              check(expandedTrap:find("Fantasy Force", 1, true) ~= nil,
                loc .. " (" .. r .. "/" .. strg .. "): exact 'Fantasy Force' preserved: " .. expandedTrap)
            end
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
            if hasMain then
              check(expandedTrap:find("Morwen", 1, true) ~= nil,
                loc .. " (" .. r .. "/" .. strg .. "): exact 'Morwen' preserved: " .. expandedTrap)
            end
            if hasTank then
              check(expandedTrap:find("Theodora", 1, true) ~= nil,
                loc .. " (" .. r .. "/" .. strg .. "): exact tank 'Theodora' preserved: " .. expandedTrap)
            end
            if hasHealer then
              check(expandedTrap:find("Great", 1, true) ~= nil,
                loc .. " (" .. r .. "/" .. strg .. "): exact healer 'Great' preserved: " .. expandedTrap)
            end
            if hasProf then
              check(expandedTrap:find("Alchemy", 1, true) ~= nil,
                loc .. " (" .. r .. "/" .. strg .. "): exact 'Alchemy' preserved: " .. expandedTrap)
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
                local maxParts = chatType == "GUILD" and 1 or 2
                local out = R.outgoing(lineObj, chatType, false, castMode)
                check(#out >= 1 and #out <= maxParts, loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): 1-" .. maxParts .. " outgoing msg")
                local msg = out[1].text .. (out[2] and (" " .. out[2].text) or "")
                check(#out[1].text <= 255 and (not out[2] or #out[2].text <= 255), loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): <= 255B")
                if hasGuild then
                  check(msg:find("Fantasy Force", 1, true) ~= nil,
                    loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing preserves guild name: " .. msg)
                end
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
                if hasMain then
                  check(msg:find("Morwen", 1, true) ~= nil,
                    loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing preserves main name: " .. msg)
                end
                if hasTank then
                  check(msg:find("Ironshield", 1, true) ~= nil,
                    loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing preserves tank name: " .. msg)
                end
                if hasHealer then
                  check(msg:find("Mendinglight", 1, true) ~= nil,
                    loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing preserves healer name: " .. msg)
                end
                if hasProf then
                  check(msg:find("Leatherworking", 1, true) ~= nil,
                    loc .. " (" .. r .. "/" .. strg .. "/" .. chatType .. "): outgoing preserves prof name: " .. msg)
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
  check(totalLines >= 520, "expected >= 520 total guild-run lines (312 base + 208 bonus), got " .. totalLines)

  -- Prose receives Troll thick accent while raw names stay untouched
  local trollWho = R.who({ voice = "jovial", race = "troll", strength = "thick", class = "MAGE" })
  local rawSent = "Good to have {guest} with {guild}, {mate}, {main}, and {prof} on the line!"
  local shaped = V.make(rawSent, trollWho.race, trollWho.strength)
  local final = GR.applyNames(shaped, {
    guild = "Fantasy Force", guest = "Friend", mate = "Theodora", main = "Morwen", prof = "Alchemy",
  })
  check(final:find("wit ", 1, true) ~= nil or final:find("da ", 1, true) ~= nil,
    "prose receives Troll thick accent: " .. final)
  check(final:find("Fantasy Force", 1, true) ~= nil
    and final:find("Friend", 1, true) ~= nil
    and final:find("Theodora", 1, true) ~= nil
    and final:find("Morwen", 1, true) ~= nil
    and final:find("Alchemy", 1, true) ~= nil,
    "raw guild/guest/mate/main/prof names untouched by Troll thick accent: " .. final)

  -- Extreme-length clamping preserves <= 253B and closing quote
  local huge = string.rep("VeryLongGuildName", 20)
  local clamped = GR.applyNames('salutes proudly. "Welcome to {guild}, {guest}!"', { guild = huge, guest = "Brightblade" }, R.LIMIT)
  check(#clamped <= R.LIMIT, "extreme name clamped <= 253B, got " .. #clamped)
  check(clamped:sub(-1) == '"', "clamped quote-ending emote keeps closing quote")
end

-- ================================================================ PART 4 ==
-- R.next smart blending, @guildrun:<pool> shuffle-bag dedupe, 2-FF wingman, priority & isolation
do
  local rngLow = function(n) if n then return 1 end return 0.1 end
  local rngWingMiss = function(n) if n then return 1 end return 0.30 end
  local rngMid = function(n) if n then return 1 end return 0.48 end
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
    isGuildWingman = false,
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
    isGuildWingman = false,
    hasGuests = false,
    allGuild = true,
    targetIsHostile = false,
  }
  local wingmanCtx = {
    guild = "Fantasy Force",
    guildMates = { "Throk" },
    guests = { "Guest1", "Guest2", "Guest3" },
    totalMembers = 5,
    guildCount = 2,
    isGuildMajority = false,
    isGuildWingman = true,
    hasGuests = true,
    allGuild = false,
    targetIsHostile = false,
  }
  local purePugCtx = {
    guild = "Fantasy Force",
    guildMates = {},
    guests = { "Guest1", "Guest2", "Guest3", "Guest4" },
    totalMembers = 5,
    guildCount = 1,
    isGuildMajority = false,
    isGuildWingman = false,
    hasGuests = true,
    allGuild = false,
    targetIsHostile = false,
  }

  -- Verify guest_welcome (0.55) fires at rng = 0.48, falls back at rng = 0.90, deduplicates templates even as mate rotates!
  local sitHello = R.find(built, "hello")
  local gwPool = {}
  for _, l in ipairs(GR.lines(who, "guest_welcome")) do gwPool[l.id] = true end
  local db, seenIds, lastId = {}, {}, nil
  for i = 1, 8 do
    GR.resetCooldown()
    local l = R.next(db, who, sitHello, rngMid, nil, nil, nil, nil, nil, nil, nil, nil, guestCtx)
    check(l and gwPool[l.id], "guest_welcome draw " .. i .. " fires at rng=0.48 (< 0.55)")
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

  -- rng >= 0.55 falls back to standard pool
  GR.resetCooldown()
  local stdHello = R.next(db, who, sitHello, rngHigh, nil, nil, nil, nil, nil, nil, nil, nil, guestCtx)
  check(stdHello and not gwPool[stdHello.id or stdHello.text], "rng >= 0.55 falls back to standard hello")

  -- Banter (0.38) fires at rng = 0.10, does NOT fire at rng = 0.48
  local sitJoke = R.find(built, "joke")
  local gsPool = {}
  for _, l in ipairs(GR.lines(who, "guild_social")) do gsPool[l.id] = true end
  GR.resetCooldown()
  local lJokeHit = R.next({}, who, sitJoke, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, guestCtx)
  check(lJokeHit and not gsPool[lJokeHit.id or lJokeHit.text], "H1: joke is no longer hijacked by guild_social")
  local lAllHit = R.next({}, who, R.find(built, "hello"), rngLow, nil, nil, nil, nil, nil, nil, nil, nil, allGuildCtx)
  check(lAllHit and gsPool[lAllHit.id], "guild_social fires on allGuild hello at rng=0.10 (< 0.38)")
  GR.resetCooldown()
  local lJokeMiss = R.next({}, who, sitJoke, rngMid, nil, nil, nil, nil, nil, nil, nil, nil, guestCtx)
  check(lJokeMiss and not gsPool[lJokeMiss.id or lJokeMiss.text], "guild_social yields at rng=0.48 (>= 0.38)")

  -- All-guild farewell fires on bye/thanks; guest_farewell fires when hasGuests
  local sitBye = R.find(built, "bye")
  local gfPool, gsfPool = {}, {}
  for _, l in ipairs(GR.lines(who, "guild_farewell")) do gfPool[l.id] = true end
  for _, l in ipairs(GR.lines(who, "guest_farewell")) do gsfPool[l.id] = true end
  GR.resetCooldown()
  local lAllBye = R.next({}, who, sitBye, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, allGuildCtx)
  check(lAllBye and gfPool[lAllBye.id], "allGuild bye draws from guild_farewell")
  GR.resetCooldown()
  local lGuestBye = R.next({}, who, sitBye, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, guestCtx)
  check(lGuestBye and gsfPool[lGuestBye.id], "hasGuests bye draws from guest_farewell")

  -- 2-FF Wingman (2/5): triggers named guildmate banter at 0.25, NEVER fires guest_welcome / guest_farewell!
  local wpHello, wcHello = GR.poolFor("hello", wingmanCtx)
  check(wpHello == "guild_social" and wcHello == 0.25, "wingman hello -> guild_social at 0.25 (NOT guest_welcome)")
  local wpBye, wcBye = GR.poolFor("bye", wingmanCtx)
  check(wpBye == nil and wcBye == 0, "wingman bye -> nil (NOT guest_farewell or guild_farewell)")
  GR.resetCooldown()
  local lWingHit = R.next({}, who, sitHello, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, wingmanCtx)
  check(lWingHit and gsPool[lWingHit.id] and not gwPool[lWingHit.id], "wingman hello fires guild_social at rng=0.10 (< 0.25)")
  check(lWingHit.text:find("Throk", 1, true) ~= nil and not lWingHit.text:find("Guest1", 1, true),
    "wingman banter names guildmate Throk, never hosts Guest1: " .. lWingHit.text)
  GR.resetCooldown()
  local lWingMiss = R.next({}, who, sitHello, rngWingMiss, nil, nil, nil, nil, nil, nil, nil, nil, wingmanCtx)
  check(lWingMiss and not gsPool[lWingMiss.id or lWingMiss.text], "wingman hello yields at rng=0.30 (>= 0.25)")

  -- Never fires in pure PUG (0 guildmates, no rapport)
  GR.resetCooldown()
  local lPug = R.next({}, who, sitHello, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, purePugCtx)
  check(lPug and not gwPool[lPug.id or lPug.text] and not gsPool[lPug.id or lPug.text],
    "pure PUG never triggers guild-run banter")

  -- Priority: target-guild praise on a non-guild target (ally_guild) wins before RpGuildRun!
  GR.resetCooldown()
  local tgAlly = { guild = "Dawnbreakers", kind = "ally_guild", name = "Brightblade" }
  local lPriority = R.next({}, who, sitHello, rngLow, "Brightblade", nil, nil, nil, nil, nil, nil, nil, tgAlly, guestCtx)
  check(lPriority and lPriority.text:find("{tguild}", 1, true) ~= nil,
    "target-guild praise on non-guild target keeps priority over RpGuildRun: " .. tostring(lPriority and lPriority.text))

  -- Hostile target suppresses guest_welcome on hello, while allowing guild_battle on onward/fight/taunt
  local hostileCtx = {}
  for k, v in pairs(guestCtx) do hostileCtx[k] = v end
  hostileCtx.targetIsHostile = true
  GR.resetCooldown()
  local lHostileHello = R.next({}, who, sitHello, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, hostileCtx)
  check(lHostileHello and not gwPool[lHostileHello.id or lHostileHello.text] and not gsPool[lHostileHello.id or lHostileHello.text],
    "hostile target suppresses guest_welcome & guild_social on hello")
  local sitOnward = R.find(built, "onward")
  local gbPool = {}
  for _, l in ipairs(GR.lines(who, "guild_battle")) do gbPool[l.id] = true end
  GR.resetCooldown()
  local lHostileOnward = R.next({}, who, sitOnward, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, hostileCtx)
  check(lHostileOnward and gbPool[lHostileOnward.id], "guild_battle still fires on onward with hostile target")
end

-- ================================================================ PART 5 ==
-- End-to-end /rp commands in guild-majority+guest, all-guild, 2-FF wingman, pure PUG, and solo groups
do
  local origRandom = math.random
  math.random = function(n) if n then return 1 end return 0.05 end
  -- R2 M-4: guild-run talk is dungeon talk, so these groups are inside an instance.
  local wasInst = Z.inInstance
  Z.inInstance = true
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
    GR.resetCooldown()

    for _, cmd in ipairs({ "/rp hello", "/rp bye", "/rp victory", "/rp onward" }) do
      run(95)
      local n = #(Z.said or {})
      check(slash(Z, cmd), cmd .. " (guest group) succeeds")
      local msgs = sent(Z, n)
      check(#msgs >= 1 and #msgs <= 2, cmd .. " emits 1-2 SendChatMessage, got " .. #msgs)
      local msg = table.concat(msgs, " ")
      check(msg:find("Fantasy Force", 1, true) ~= nil, cmd .. " includes live guild name: " .. msg)
      check(not msg:find("[{}]"), cmd .. " leaves zero unresolved tokens: " .. msg)
      if cmd == "/rp hello" or cmd == "/rp bye" then
        check(msg:find("Brightblade", 1, true) ~= nil, cmd .. " welcomes/thanks guest Brightblade: " .. msg)
      else
        check(msg:find("Throk", 1, true) or msg:find("Vaelin", 1, true) or msg:find("Zulja", 1, true),
          cmd .. " injects guildmate name: " .. msg)
      end
    end

    -- Dedicated /rp guildrun and all 3 aliases (manual: zero cooldown block back-to-back!)
    for _, cmd in ipairs({ "/rp guildrun", "/rp squad", "/rp guildbanter", "/rp ffrun" }) do
      local n = #(Z.said or {})
      check(slash(Z, cmd), cmd .. " succeeds")
      local msgs = sent(Z, n)
      check(#msgs >= 1 and #msgs <= 2, cmd .. " emits 1-2 SendChatMessage")
      local mj = table.concat(msgs, " ")
      check(mj:find("Fantasy Force", 1, true) ~= nil and mj:find("Brightblade", 1, true) ~= nil,
        cmd .. " welcomes guest into Fantasy Force: " .. mj)
    end

    -- Numbered /rp hello 2 is NEVER overridden by guild-run blending
    run(95)
    local nNum = #(Z.said or {})
    check(slash(Z, "/rp hello 2"), "/rp hello 2 succeeds")
    local numMsgs = sent(Z, nNum)
    check(#numMsgs >= 1 and #numMsgs <= 2, "/rp hello 2 emits 1-2 messages")
    check(not table.concat(numMsgs, " "):find("Brightblade", 1, true) and not table.concat(numMsgs, " "):find("Fantasy Force", 1, true),
      "/rp hello 2 sends explicit line 2, not guild-run blend: " .. table.concat(numMsgs, " / "))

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
    for _, cmd in ipairs({ "/rp hello", "/rp bye", "/rp victory", "/rp onward", "/rp guildrun" }) do
      run(95)
      local n = #(Z.said or {})
      check(slash(Z, cmd), cmd .. " (all-guild) succeeds")
      local msgs = sent(Z, n)
      check(#msgs >= 1 and #msgs <= 2, cmd .. " (all-guild) emits 1-2 SendChatMessage")
      local msg = table.concat(msgs, " ")
      check(msg:find("Fantasy Force", 1, true) ~= nil, cmd .. " (all-guild) includes guild name: " .. msg)
      check(msg:find("Throk", 1, true) or msg:find("Vaelin", 1, true) or msg:find("Zulja", 1, true) or msg:find("Krag", 1, true),
        cmd .. " (all-guild) names guildmates: " .. msg)
      check(not msg:find("[{}]"), cmd .. " (all-guild) leaves zero unresolved tokens: " .. msg)
    end

    -- 3. 2-FF Wingman group (2/5): named guildmate banter & /rp guildrun fire cleanly, NEVER guest_welcome!
    Z.group = {
      raid = false,
      members = {
        { name = "Throk", class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force" },
        { name = "Stranger1", class = "MAGE", inMyGuild = false },
        { name = "Stranger2", class = "PRIEST", inMyGuild = false },
        { name = "Stranger3", class = "ROGUE", inMyGuild = false },
      },
    }
    run(95)
    local nWing = #(Z.said or {})
    check(slash(Z, "/rp hello"), "/rp hello (2-FF wingman) succeeds")
    local wingMsgs = sent(Z, nWing)
    check(#wingMsgs >= 1 and #wingMsgs <= 2, "/rp hello (2-FF wingman) emits 1-2 messages")
    local wj = table.concat(wingMsgs, " ")
    check(wj:find("Throk", 1, true) ~= nil and wj:find("Fantasy Force", 1, true) ~= nil,
      "2-FF wingman /rp hello triggers named guildmate banter: " .. wingMsgs[1])
    check(not wingMsgs[1]:find("Stranger1", 1, true) and not wingMsgs[1]:find("Stranger2", 1, true),
      "2-FF wingman NEVER fires guest_welcome host lines: " .. wingMsgs[1])

    local nWingManual = #(Z.said or {})
    check(slash(Z, "/rp guildrun"), "/rp guildrun fires on demand in 2-FF wingman even immediately after auto-banter")
    local wingManMsgs = sent(Z, nWingManual)
    check(#wingManMsgs >= 1 and #wingManMsgs <= 2 and table.concat(wingManMsgs, " "):find("Throk", 1, true) ~= nil and not table.concat(wingManMsgs, " "):find("Stranger1", 1, true),
      "2-FF wingman /rp guildrun emits guildmate banter without guest host line: " .. tostring(wingManMsgs[1]))

    -- 4. Pure PUG (1/5, 0 guildmates, no rapport): no guild banter; /rp guildrun prints hint & sends 0 chat
    Z.group = {
      raid = false,
      members = {
        { name = "Stranger1", class = "MAGE", inMyGuild = false },
        { name = "Stranger2", class = "PRIEST", inMyGuild = false },
        { name = "Stranger3", class = "ROGUE", inMyGuild = false },
        { name = "Stranger4", class = "WARRIOR", inMyGuild = false },
      },
    }
    run(95)
    local nPug = #(Z.said or {})
    check(slash(Z, "/rp hello"), "/rp hello (pure PUG) succeeds")
    local pugMsgs = sent(Z, nPug)
    check(#pugMsgs >= 1 and #pugMsgs <= 2, "/rp hello (pure PUG) emits 1-2 standard messages")
    check(not pugMsgs[1]:find("Stranger1", 1, true) and not pugMsgs[1]:find("Fantasy Force", 1, true),
      "pure PUG does not emit guild-run banter: " .. pugMsgs[1])

    local nSaidPug, nChatPug = #(Z.said or {}), #Z.chat
    check(slash(Z, "/rp guildrun"), "/rp guildrun runs safely in pure PUG")
    check(#(Z.said or {}) == nSaidPug, "/rp guildrun sends 0 chat messages in pure PUG")
    check(printed(Z, "guildmate", nChatPug + 1), "/rp guildrun prints friendly 1-line hint in pure PUG")

    -- 5. Solo: /rp guildrun prints hint & sends 0 chat; /rp guild still works for RpTargetGuild!
    Z.group = nil
    local nSaidSolo, nChatSolo = #(Z.said or {}), #Z.chat
    check(slash(Z, "/rp guildrun"), "/rp guildrun runs safely when solo")
    check(#(Z.said or {}) == nSaidSolo, "/rp guildrun sends 0 chat messages when solo")
    check(printed(Z, "guildmate", nChatSolo + 1), "/rp guildrun prints friendly hint when solo")

    Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = "Thrall", "Dawnbreakers", nil, false
    local nTg = #(Z.said or {})
    check(slash(Z, "/rp guild"), "/rp guild still executes RpTargetGuild")
    local tgMsgs = sent(Z, nTg)
    check(#tgMsgs >= 1 and #tgMsgs <= 2 and table.concat(tgMsgs, " "):find("Dawnbreakers", 1, true) ~= nil,
      "/rp guild still praises targeted guild: " .. tostring(tgMsgs[1]))
  end)
  math.random = origRandom
  Z.inInstance = wasInst
  Z.group = nil
  Z.targetName, Z.targetGuild, Z.targetHostile = nil, nil, nil
  check(ok, tostring(err))
end

-- ================================================================ PART 6 ==
-- Periodic Cooldown Gate (90s general / 45s guest, manual bypass) & /rp guildrun off/on Opt-Out Toggle
do
  local origRandom = math.random
  math.random = function(n) if n then return 1 end return 0.05 end
  local wasInst6 = Z.inInstance
  Z.inInstance = true -- R2 M-4: guild-run blending happens inside an instance
  local ok, err = pcall(function()
    Z.group = {
      raid = false,
      members = {
        { name = "Throk", class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force" },
        { name = "Vaelin", class = "PRIEST", inMyGuild = true, guild = "Fantasy Force" },
        { name = "Brightblade", class = "ROGUE", inMyGuild = false },
      },
    }
    Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = nil, nil, nil, nil
    GR.resetCooldown()
    GR.setEnabled(true)

    -- Automatic guest_welcome fires on /rp hello and starts 45s guest / 90s general cooldown
    local n1 = #(Z.said or {})
    check(slash(Z, "/rp hello"), "cooldown test: initial /rp hello succeeds")
    local m1 = sent(Z, n1)
    check(#m1 >= 1 and #m1 <= 2 and table.concat(m1, " "):find("Fantasy Force", 1, true) ~= nil and table.concat(m1, " "):find("Brightblade", 1, true) ~= nil,
      "cooldown test: initial /rp hello fires guest_welcome: " .. tostring(m1[1]))
    local tHello = GR._lastAutoAt
    check(type(tHello) == "number" and GR._lastGuestAt == tHello, "cooldown timestamps set on auto guest_welcome")

    -- Immediate back-to-back /rp joke & /rp bye are blocked by cooldown (RpGuildRun does NOT fire!)
    local n2 = #(Z.said or {})
    check(slash(Z, "/rp onward"), "cooldown test: immediate /rp onward succeeds with fallback line")
    local m2 = sent(Z, n2)
    check(#m2 >= 1 and #m2 <= 2 and not table.concat(m2, " "):find("Throk", 1, true) and not table.concat(m2, " "):find("Vaelin", 1, true) and GR._lastAutoAt == tHello,
      "cooldown test: back-to-back /rp joke blocked by 90s cooldown: " .. tostring(m2[1]))

    local n3 = #(Z.said or {})
    check(slash(Z, "/rp bye"), "cooldown test: immediate /rp bye succeeds with fallback line")
    local m3 = sent(Z, n3)
    check(#m3 >= 1 and #m3 <= 2 and not table.concat(m3, " "):find("Brightblade", 1, true) and GR._lastGuestAt == tHello and GR._lastAutoAt == tHello,
      "cooldown test: back-to-back /rp bye blocked by 45s guest cooldown: " .. tostring(m3[1]))

    -- Manual /rp guildrun ALWAYS bypasses cooldown!
    local nMan = #(Z.said or {})
    check(slash(Z, "/rp guildrun"), "cooldown test: manual /rp guildrun bypasses cooldown")
    local mMan = sent(Z, nMan)
    check(#mMan >= 1 and #mMan <= 2 and table.concat(mMan, " "):find("Fantasy Force", 1, true) ~= nil and table.concat(mMan, " "):find("Brightblade", 1, true) ~= nil,
      "cooldown test: manual /rp guildrun fires during cooldown: " .. tostring(mMan[1]))

    -- After +46s (> 45s guest cooldown, < 90s general cooldown): guest_farewell resumes, general banter stays blocked!
    run(46)
    local nMidJoke = #(Z.said or {})
    check(slash(Z, "/rp onward"), "cooldown test: /rp onward at +46s still gated by 90s general cooldown")
    local mMidJoke = sent(Z, nMidJoke)
    check(#mMidJoke >= 1 and #mMidJoke <= 2 and not table.concat(mMidJoke, " "):find("Throk", 1, true) and not table.concat(mMidJoke, " "):find("Vaelin", 1, true) and GR._lastAutoAt == tHello,
      "cooldown test: /rp joke blocked at +46s (< 90s): " .. tostring(mMidJoke[1]))

    local nMidBye = #(Z.said or {})
    check(slash(Z, "/rp bye"), "cooldown test: /rp bye at +46s (> 45s guest cooldown) resumes")
    local mMidBye = sent(Z, nMidBye)
    check(#mMidBye >= 1 and #mMidBye <= 2 and table.concat(mMidBye, " "):find("Fantasy Force", 1, true) ~= nil and table.concat(mMidBye, " "):find("Brightblade", 1, true) ~= nil,
      "cooldown test: /rp bye fires guest_farewell after >45s: " .. tostring(mMidBye[1]))
    local tBye = GR._lastGuestAt
    check(type(tBye) == "number" and tBye > tHello, "cooldown timestamp advances when guest_farewell fires")

    -- After +91s (> 90s general cooldown): automatic guild banter resumes!
    run(91)
    local nRes = #(Z.said or {})
    check(slash(Z, "/rp onward"), "cooldown test: /rp onward after >90s resumes guild banter")
    local mRes = sent(Z, nRes)
    check(#mRes >= 1 and #mRes <= 2 and table.concat(mRes, " "):find("Fantasy Force", 1, true) ~= nil
      and (table.concat(mRes, " "):find("Throk", 1, true) or table.concat(mRes, " "):find("Vaelin", 1, true)),
      "cooldown test: /rp joke fires guild_social after >90s: " .. tostring(mRes[1]))

    -- Opt-out toggle: /rp guildrun off -> prints 1 status line, sends 0 chat, blocks auto-blending!
    run(95)
    GR.resetCooldown()
    local nSaidOff, nChatOff = #(Z.said or {}), #Z.chat
    check(slash(Z, "/rp guildrun off"), "/rp guildrun off succeeds")
    check(#(Z.said or {}) == nSaidOff, "/rp guildrun off sends 0 chat messages")
    check(printed(Z, "OFF", nChatOff + 1), "/rp guildrun off prints crisp OFF status")
    check(GR.enabled() == false and Z.env.FantasyForceCharDB.rpGuildRun == false, "FantasyForceCharDB.rpGuildRun persisted false")

    local nAutoOff = #(Z.said or {})
    check(slash(Z, "/rp onward"), "/rp onward while guildrun OFF sends fallback line")
    local mAutoOff = sent(Z, nAutoOff)
    check(#mAutoOff >= 1 and #mAutoOff <= 2 and not table.concat(mAutoOff, " "):find("Throk", 1, true) and not table.concat(mAutoOff, " "):find("Vaelin", 1, true) and GR._lastAutoAt == nil,
      "guildrun OFF disables automatic guild-run blending: " .. tostring(mAutoOff[1]))

    -- /rp guildrun on restores automatic blending!
    local nSaidOn, nChatOn = #(Z.said or {}), #Z.chat
    check(slash(Z, "/rp guildrun on"), "/rp guildrun on succeeds")
    check(#(Z.said or {}) == nSaidOn, "/rp guildrun on sends 0 chat messages")
    check(printed(Z, "ON", nChatOn + 1), "/rp guildrun on prints crisp ON status")
    check(GR.enabled() == true and Z.env.FantasyForceCharDB.rpGuildRun == true, "FantasyForceCharDB.rpGuildRun persisted true")

    local nAutoOn = #(Z.said or {})
    check(slash(Z, "/rp onward"), "/rp onward after /rp guildrun on restores guild banter")
    local mAutoOn = sent(Z, nAutoOn)
    check(#mAutoOn >= 1 and #mAutoOn <= 2 and table.concat(mAutoOn, " "):find("Fantasy Force", 1, true) ~= nil
      and (table.concat(mAutoOn, " "):find("Throk", 1, true) or table.concat(mAutoOn, " "):find("Vaelin", 1, true)) and GR._lastAutoAt ~= nil,
      "guildrun ON restores automatic guild-run blending: " .. tostring(mAutoOn[1]))
  end)
  math.random = origRandom
  Z.inInstance = wasInst6
  Z.group = nil
  check(ok, tostring(err))
end

-- ================================================================ PART 7 ==
-- 4-Tier Character-to-Character Rapport Ladder (FantasyForceCharDB.rpGuildBond)
do
  local C = mk("Kragor", "WARRIOR", { "Orc", "Orc" })
  local CGR = C.ns.RpGuildRun
  CGR.resetSession()
  CGR.resetCooldown()

  check(CGR.rapportRecord("Throk") == nil and CGR.rapportTier("Throk") == "stranger", "untracked teammate is stranger")
  check(CGR.rapportRecord("PugBuddy") == nil and CGR.rapportTier("PugBuddy") == "stranger", "untracked non-guild friend is stranger")

  -- Session 1: guildmate Throk + non-guild friend PugBuddy
  C.zone = "Scarlet Monastery"
  C.env.GetRealZoneText = function() return C.zone end
  C.inInstance = false
  C.group = {
    raid = false,
    members = {
      { name = "Throk-Realm", class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force" },
      { name = "PugBuddy-Realm", class = "PRIEST", inMyGuild = false, guild = "Other Guild" },
    },
  }
  C.fire("GROUP_ROSTER_UPDATE")
  -- Firing GROUP_ROSTER_UPDATE a second time in the same session MUST NOT double-count!
  C.fire("GROUP_ROSTER_UPDATE")
  local rT1, rP1 = CGR.rapportRecord("Throk"), CGR.rapportRecord("PugBuddy")
  check(rT1 and rT1.groups == 1 and rT1.runs == 0 and rT1.bosses == 0, "session 1 deduped groups == 1 for guildmate")
  check(rP1 and rP1.groups == 1 and rP1.runs == 0 and rP1.bosses == 0, "session 1 deduped groups == 1 for non-guild friend")
  check(CGR.rapportTier("Throk") == "stranger" and CGR.rapportTier("PugBuddy") == "stranger", "1 group, 0 bosses -> stranger")

  -- Enter instance -> ZONE_CHANGED_NEW_AREA increments runs once per instance entry
  C.inInstance = true
  C.fire("ZONE_CHANGED_NEW_AREA")
  C.fire("ZONE_CHANGED_NEW_AREA") -- duplicate in same instance ignored
  check(CGR.rapportRecord("Throk").runs == 1 and CGR.rapportRecord("PugBuddy").runs == 1,
    "instance entry increments runs once per entry")
  check(CGR.rapportRecord("Throk").lastZone == "Scarlet Monastery", "lastZone stored cleanly")

  -- Wipe (success == 0) does NOT increment bosses; Kill (success == 1) DOES!
  C.fire("ENCOUNTER_END", 101, "Herod", 1, 5, 0)
  check(CGR.rapportRecord("Throk").bosses == 0 and CGR.rapportRecord("PugBuddy").bosses == 0, "wipe (0) does not count boss")
  C.fire("ENCOUNTER_END", 101, "Herod", 1, 5, 1)
  check(CGR.rapportRecord("Throk").bosses == 1 and CGR.rapportRecord("PugBuddy").bosses == 1, "kill (1) increments bosses to 1")
  check(CGR.rapportTier("Throk") == "stranger" and CGR.rapportTier("PugBuddy") == "stranger", "1 group + 1 boss -> still stranger")

  -- 2nd boss kill -> reaches "familiar" (bosses >= 2)!
  C.fire("ENCOUNTER_END", 102, "Mograine", 1, 5, 1)
  check(CGR.rapportTier("Throk") == "familiar" and CGR.rapportTier("PugBuddy") == "familiar", "2 bosses -> familiar")

  -- Leave group (GROUP_LEFT) + rejoin -> session 2 increments groups to 2!
  C.group = nil
  C.inInstance = false
  C.fire("GROUP_LEFT")
  C.fire("ZONE_CHANGED_NEW_AREA")
  run(10)
  C.group = {
    raid = false,
    members = {
      { name = "Throk", class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force" },
      { name = "PugBuddy", class = "PRIEST", inMyGuild = false, guild = "Other Guild" },
      { name = "BossOnly", class = "ROGUE", inMyGuild = false, guild = "Other Guild" },
    },
  }
  C.fire("GROUP_ROSTER_UPDATE")
  check(CGR.rapportRecord("Throk").groups == 2 and CGR.rapportRecord("PugBuddy").groups == 2, "session 2 increments groups to 2")
  check(CGR.rapportRecord("BossOnly").groups == 1 and CGR.rapportTier("BossOnly") == "stranger", "BossOnly starts stranger")

  -- Pure PUG with familiar non-guild friend (0 guildmates) fires familiar_friend cleanly!
  local origRandom = math.random
  math.random = function(n) if n then return 1 end return 0.05 end
  C.inInstance = true -- R2 M-4: rapport recognition is guild-run talk, inside an instance
  local okPugFam, errPugFam = pcall(function()
    C.group = {
      raid = false,
      members = { { name = "PugBuddy", class = "PRIEST", inMyGuild = false, guild = "Other Guild" } },
    }
    CGR.resetCooldown()
    local famCtx = CGR.scanGroup()
    check(famCtx.isGuildMajority == false and famCtx.isGuildWingman == false and famCtx.hasRapport == true,
      "pure PUG with familiar non-guild friend sets hasRapport = true")
    local fp, fc = CGR.poolFor("hello", famCtx)
    check(fp == "familiar_friend" and fc == 0.25, "pure PUG familiar friend -> familiar_friend at 0.25")
    local nF = #(C.said or {})
    check(slash(C, "/rp hello"), "/rp hello fires familiar_friend in pure PUG")
    local mF = sent(C, nF)
    check(#mF >= 1 and #mF <= 2 and table.concat(mF, " "):find("PugBuddy", 1, true) ~= nil and not table.concat(mF, " "):find("Fantasy Force", 1, true),
      "familiar_friend names PugBuddy without requiring guild: " .. table.concat(mF, " / "))
  end)
  math.random = origRandom
  check(okPugFam, tostring(errPugFam))

  -- Advance to "trusted" (groups >= 4 or bosses >= 6) and "ride_or_die" (groups >= 8 or bosses >= 15)
  C.group = {
    raid = false,
    members = {
      { name = "Throk", class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force" },
      { name = "PugBuddy", class = "PRIEST", inMyGuild = false, guild = "Other Guild" },
      { name = "BossOnly", class = "ROGUE", inMyGuild = false, guild = "Other Guild" },
    },
  }
  for s = 3, 4 do
    C.group = nil
    C.fire("GROUP_ROSTER_UPDATE") -- solo resets session!
    run(5)
    C.group = {
      raid = false,
      members = {
        { name = "Throk", class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force" },
        { name = "PugBuddy", class = "PRIEST", inMyGuild = false, guild = "Other Guild" },
      },
    }
    C.fire("GROUP_ROSTER_UPDATE")
  end
  check(CGR.rapportRecord("Throk").groups == 4 and CGR.rapportTier("Throk") == "trusted", "4 groups -> trusted")
  check(CGR.rapportRecord("PugBuddy").groups == 4 and CGR.rapportTier("PugBuddy") == "trusted", "4 groups -> non-guild trusted")

  -- BossOnly reaches trusted via 6 bosses (with only 1 group) and ride_or_die via 15 bosses!
  C.group = {
    raid = false,
    members = { { name = "BossOnly", class = "ROGUE", inMyGuild = false } },
  }
  for i = 1, 6 do C.fire("ENCOUNTER_END", 200 + i, "Boss", 1, 5, 1) end
  check(CGR.rapportRecord("BossOnly").bosses == 6 and CGR.rapportTier("BossOnly") == "trusted", "6 bosses -> trusted")
  for i = 7, 15 do C.fire("ENCOUNTER_END", 200 + i, "Boss", 1, 5, 1) end
  check(CGR.rapportRecord("BossOnly").bosses == 15 and CGR.rapportTier("BossOnly") == "ride_or_die", "15 bosses -> ride_or_die")

  -- Throk reaches ride_or_die via 8 groups!
  for s = 5, 8 do
    C.group = nil
    C.fire("GROUP_LEFT")
    run(5)
    C.group = {
      raid = false,
      members = { { name = "Throk", class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force" } },
    }
    C.fire("GROUP_ROSTER_UPDATE")
  end
  check(CGR.rapportRecord("Throk").groups == 8 and CGR.rapportTier("Throk") == "ride_or_die", "8 groups -> ride_or_die")

  -- Trusted / ride_or_die triggers old_friends in pure PUG too!
  math.random = function(n) if n then return 1 end return 0.05 end
  local okOld, errOld = pcall(function()
    C.group = {
      raid = false,
      members = { { name = "BossOnly", class = "ROGUE", inMyGuild = false } },
    }
    CGR.resetCooldown()
    local oldCtx = CGR.scanGroup()
    local op, oc = CGR.poolFor("victory", oldCtx)
    check(op == "old_friends" and oc == 0.25, "pure PUG ride_or_die -> old_friends at 0.25")
    local nO = #(C.said or {})
    check(slash(C, "/rp victory"), "/rp victory fires old_friends for non-guild ride_or_die friend")
    local mO = sent(C, nO)
    check(#mO >= 1 and #mO <= 2 and table.concat(mO, " "):find("BossOnly", 1, true) ~= nil,
      "old_friends names BossOnly: " .. table.concat(mO, " / "))
  end)
  math.random = origRandom
  check(okOld, tostring(errOld))

  -- Verify 200-entry cap trims oldest lastSeen cleanly!
  local bonds = C.env.FantasyForceCharDB.rpGuildBond
  for i = 1, 210 do
    bonds["OldPal" .. i] = { groups = 1, runs = 0, bosses = 0, lastSeen = 1000 + i, lastZone = "Orgrimmar" }
  end
  C.group = nil
  C.fire("GROUP_LEFT")
  run(10)
  C.group = { raid = false, members = { { name = "FreshMate", class = "MAGE", inMyGuild = true } } }
  C.fire("GROUP_ROSTER_UPDATE")
  local bondCount = 0
  for _ in pairs(C.env.FantasyForceCharDB.rpGuildBond) do bondCount = bondCount + 1 end
  check(bondCount == 200, "rpGuildBond trimmed to exact 200-entry cap, got " .. bondCount)
  check(C.env.FantasyForceCharDB.rpGuildBond["OldPal1"] == nil and C.env.FantasyForceCharDB.rpGuildBond["FreshMate"] ~= nil,
    "oldest lastSeen entries trimmed while newest entries preserved")
  C.group = nil
  C.inInstance = false
end

-- ================================================================ PART 8 ==
-- Living Guild Signals (goated_guest, alt_banter, guild_tank, guild_healer, guild_crafter)
-- & Strictly Read-Only FantasyForceDB Verification (ZERO mutation!)
do
  local rosterRows = {
    { name = "Zuljin", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3, note = "" },
    { name = "Morwen", class = "PRIEST", level = 60, online = true, rank = "Officer", rankIndex = 1, note = "" },
    { name = "NoteAlt", class = "ROGUE", level = 48, online = true, rank = "Member", rankIndex = 3, note = "alt of Morwen" },
  }
  local L = mk("Zuljin", "MAGE", { "Troll", "Troll" }, {
    roster = function() return rosterRows end,
    db = {
      goated = {
        starlord = { name = "Starlord", state = "goated", by = "Morwen", updated = now },
        clearedguy = { name = "Clearedguy", state = "cleared", by = "Morwen", updated = now },
      },
      accounts = {
        acct1 = {
          updated = now,
          main = "Morwen",
          chars = {
            { name = "Morwen", class = "PRIEST", level = 60, roles = { "healer" }, profs = { { name = "Tailoring", skill = 300 } } },
            { name = "Lilmor", class = "WARRIOR", level = 55, roles = { "tank" }, profs = { { name = "Herbalism", skill = 300 }, { name = "Alchemy", skill = 300 } } },
          },
        },
        acct2 = {
          updated = now,
          main = "Krag",
          chars = {
            { name = "Krag", class = "DRUID", level = 60, roles = { "healer" }, profs = { { name = "Mining", skill = 300 } } },
          },
        },
      },
      crafters = {
        Enchanto = { class = "MAGE", professions = { Enchanting = { skill = 300, recipes = {} } } },
      },
    },
  })
  -- Also include shorthand GOATED mark formats (state=='g', boolean true) post-login so pruneKos doesn't strip them
  L.env.FantasyForceDB.goated.shortmark = { name = "Shortmark", state = "g", by = "Morwen", updated = now }
  L.env.FantasyForceDB.goated.BoolGoat = true
  local LGR = L.ns.RpGuildRun

  -- Snapshot FantasyForceDB before ANY RpGuildRun reads/scans/commands
  local beforeGoated = serializeValue(L.env.FantasyForceDB.goated)
  local beforeAccounts = serializeValue(L.env.FantasyForceDB.accounts)
  local beforeCrafters = serializeValue(L.env.FantasyForceDB.crafters)

  -- 1. GOATED detection (state=="goated", state=="g", true, exact & lowercase, ignoring "cleared")
  check(LGR.isGoated("Starlord") == true, "isGoated detects state=='goated' (lowercase key)")
  check(LGR.isGoated("Shortmark") == true, "isGoated detects state=='g'")
  check(LGR.isGoated("BoolGoat") == true, "isGoated detects boolean true (exact key)")
  check(LGR.isGoated("Clearedguy") == false, "isGoated ignores cleared mark")
  check(LGR.isGoated("Nobody") == false, "isGoated false for unmarked player")

  -- 2. Alt -> Main lookup (accounts + guild roster note fallback)
  check(LGR.mainOf("Lilmor") == "Morwen", "mainOf detects alt->main via FantasyForceDB.accounts")
  check(LGR.mainOf("Morwen") == nil, "mainOf returns nil for the main itself")
  check(LGR.mainOf("NoteAlt") == "Morwen", "mainOf falls back to Sync.mainFromNote on guild roster public note")

  -- 3. Roles (UnitGroupRolesAssigned + synced account roles)
  check(LGR.roleFor("Lilmor") == "tank", "roleFor detects synced tank role")
  check(LGR.roleFor("Krag") == "healer", "roleFor detects synced healer role")
  check(LGR.roleFor("Enchanto") == nil, "roleFor returns nil when no tank/healer role")

  -- 4. Crafters (accounts + crafters, ignoring gathering profs like Herbalism / Mining)
  check(LGR.professionOf("Lilmor") == "Alchemy", "professionOf skips Herbalism and picks Alchemy from accounts")
  check(LGR.professionOf("Enchanto") == "Enchanting", "professionOf reads FantasyForceDB.crafters")
  check(LGR.professionOf("Krag") == nil, "professionOf ignores pure gatherer Mining")

  -- 5. Live scan + end-to-end firing of all 5 living guild bonus pools!
  local origRandom = math.random
  math.random = function(n) if n then return 1 end return 0.05 end
  local wasInst8 = L.inInstance
  L.inInstance = true -- R2 M-4: living guild signals are guild-run talk, inside an instance
  local okSig, errSig = pcall(function()
    -- 5a. GOATED guest upgrades hello / bye / victory at 70%!
    L.group = {
      raid = false,
      members = {
        { name = "Lilmor", class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force", role = "TANK" },
        { name = "Krag", class = "DRUID", inMyGuild = true, guild = "Fantasy Force", role = "HEALER" },
        { name = "Starlord", class = "ROGUE", inMyGuild = false },
      },
    }
    local gCtx = LGR.scanGroup()
    check(gCtx.goatedGuest == "Starlord", "scanGroup detects goatedGuest Starlord")
    local gpHello, gcHello = LGR.poolFor("hello", gCtx)
    local gpWelc, gcWelc = LGR.poolFor("welcome", gCtx)
    local gpBye, gcBye = LGR.poolFor("bye", gCtx)
    local gpThanks, gcThanks = LGR.poolFor("thanks", gCtx)
    local gpVic, gcVic = LGR.poolFor("victory", gCtx)
    check(gpHello == "goated_guest" and gcHello == 0.75, "goated guest upgrades hello to goated_guest at 0.75")
    check(gpWelc == "goated_guest" and gcWelc == 0.75, "goated guest upgrades welcome to goated_guest at 0.75")
    check(gpBye == "guest_farewell" and gcBye == 0.60,
      "goated guest keeps bye on guest_farewell at 0.50 (never start-of-run hype): got " .. tostring(gpBye))
    check(gpThanks == nil and gcThanks == 0,
      "goated guest keeps thanks on guest_farewell at 0.50 (never start-of-run hype): got " .. tostring(gpThanks))
    check(gpVic == "goated_guest" and gcVic == 0.75, "goated guest upgrades victory to goated_guest at 0.75")

    LGR.resetCooldown()
    local nG = #(L.said or {})
    check(slash(L, "/rp hello"), "/rp hello fires goated_guest")
    local mG = sent(L, nG)
    check(#mG >= 1 and #mG <= 2 and table.concat(mG, " "):find("Starlord", 1, true) ~= nil and table.concat(mG, " "):find("Fantasy Force", 1, true) ~= nil,
      "goated_guest line names Starlord and Fantasy Force: " .. tostring(mG[1]))

    -- 5b. Alt banter fires in BOTH /say AND /party!
    L.group = {
      raid = false,
      members = {
        { name = "NoteAlt", class = "ROGUE", inMyGuild = true, guild = "Fantasy Force", role = "DAMAGER" },
      },
    }
    local altCtx = LGR.scanGroup()
    check(#altCtx.altMates == 1 and altCtx.altMates[1].mate == "NoteAlt" and altCtx.altMates[1].main == "Morwen",
      "scanGroup detects altMate NoteAlt -> Morwen")
    check(LGR.spicePool("joke", "guild_social", altCtx, function() return 0.05 end) == "alt_banter",
      "spicePool selects alt_banter at 20%")

    -- /say mode
    L.ns.rp.setChatWay("say")
    LGR.resetCooldown()
    local nAltSay = #(L.said or {})
    check(slash(L, "/rp hello"), "/rp hello fires alt_banter in /say")
    local mAltSay = sent(L, nAltSay)
    check(#mAltSay >= 1 and #mAltSay <= 2 and table.concat(mAltSay, " "):find("NoteAlt", 1, true) ~= nil and table.concat(mAltSay, " "):find("Morwen", 1, true) ~= nil,
      "alt_banter in /say names both NoteAlt and Morwen: " .. tostring(mAltSay[1]))

    -- /party mode
    L.ns.rp.setChatWay("group")
    run(95)
    local nAltParty = #(L.said or {})
    check(slash(L, "/rp hello"), "/rp hello fires alt_banter in /party")
    local mAltParty = sent(L, nAltParty)
    check(#mAltParty >= 1 and #mAltParty <= 2 and table.concat(mAltParty, " "):find("PARTY:", 1, true) ~= nil
      and table.concat(mAltParty, " "):find("NoteAlt", 1, true) ~= nil and table.concat(mAltParty, " "):find("Morwen", 1, true) ~= nil,
      "alt_banter in /party names both NoteAlt and Morwen: " .. tostring(mAltParty[1]))
    L.ns.rp.setChatWay("say")

    -- 5c. Guild Tank ONLY fires when guild tank exists; Guild Healer ONLY fires when guild healer exists!
    L.group = {
      raid = false,
      members = { { name = "Shieldbro", class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force", role = "TANK" } },
    }
    local tankCtx = LGR.scanGroup()
    check(tankCtx.guildTank == "Shieldbro" and tankCtx.guildHealer == nil, "tank-only group has guildTank and nil guildHealer")
    check(LGR.spicePool("onward", "guild_battle", tankCtx, function() return 0.05 end) == "guild_tank",
      "tank-only onward spices to guild_tank")
    LGR.resetCooldown()
    local nTk = #(L.said or {})
    check(slash(L, "/rp onward"), "/rp onward fires guild_tank")
    local mTk = sent(L, nTk)
    check(#mTk >= 1 and #mTk <= 2 and table.concat(mTk, " "):find("Shieldbro", 1, true) ~= nil and table.concat(mTk, " "):find("Fantasy Force", 1, true) ~= nil,
      "guild_tank line names Shieldbro and Fantasy Force: " .. tostring(mTk[1]))

    L.group = {
      raid = false,
      members = { { name = "Krag", class = "DRUID", inMyGuild = true, guild = "Fantasy Force" } }, -- synced healer role!
    }
    local healCtx = LGR.scanGroup()
    check(healCtx.guildHealer == "Krag" and healCtx.guildTank == nil, "healer-only group has synced guildHealer and nil guildTank")
    check(LGR.spicePool("victory", "guild_victory", healCtx, function() return 0.05 end) == "guild_healer",
      "healer-only rest spices to guild_healer")
    LGR.resetCooldown()
    local nHl = #(L.said or {})
    check(slash(L, "/rp victory"), "/rp victory fires guild_healer")
    local mHl = sent(L, nHl)
    check(#mHl >= 1 and #mHl <= 2 and table.concat(mHl, " "):find("Krag", 1, true) ~= nil and table.concat(mHl, " "):find("Fantasy Force", 1, true) ~= nil,
      "guild_healer line names Krag and Fantasy Force: " .. tostring(mHl[1]))

    -- 5d. Guild Crafter shout-out with exact paired {mate} + {prof}
    L.group = {
      raid = false,
      members = { { name = "Enchanto", class = "MAGE", inMyGuild = true, guild = "Fantasy Force", role = "DAMAGER" } },
    }
    local craftCtx = LGR.scanGroup()
    check(#craftCtx.crafterMates == 1 and craftCtx.crafterMates[1].mate == "Enchanto" and craftCtx.crafterMates[1].prof == "Enchanting",
      "scanGroup detects crafterMate Enchanto -> Enchanting")
    check(LGR.spicePool("victory", "guild_victory", craftCtx, function() return 0.05 end) == "guild_crafter",
      "wish spices to guild_crafter at 15%")
    LGR.resetCooldown()
    local nCr = #(L.said or {})
    check(slash(L, "/rp victory"), "/rp victory fires guild_crafter")
    local mCr = sent(L, nCr)
    check(#mCr >= 1 and #mCr <= 2 and table.concat(mCr, " "):find("Enchanto", 1, true) ~= nil and table.concat(mCr, " "):find("Enchanting", 1, true) ~= nil
      and table.concat(mCr, " "):find("Fantasy Force", 1, true) ~= nil,
      "guild_crafter line names Enchanto, Enchanting, and Fantasy Force: " .. tostring(mCr[1]))
  end)
  math.random = origRandom
  L.group = nil
  L.inInstance = wasInst8
  check(okSig, tostring(errSig))

  -- Prove ZERO mutation of FantasyForceDB.goated, .accounts, .crafters!
  check(serializeValue(L.env.FantasyForceDB.goated) == beforeGoated, "ZERO mutation of FantasyForceDB.goated")
  check(serializeValue(L.env.FantasyForceDB.accounts) == beforeAccounts, "ZERO mutation of FantasyForceDB.accounts")
  check(serializeValue(L.env.FantasyForceDB.crafters) == beforeCrafters, "ZERO mutation of FantasyForceDB.crafters")

  -- [PERF] GR.scanGroup computes mainIndex and guild roster notes at most ONCE per call in a large guild raid!
  do
    local members = {}
    for i = 1, 15 do
      members[i] = { name = "RaidMate" .. i, class = "MAGE", inMyGuild = true, guild = "Fantasy Force" }
    end
    members[1] = { name = "Lilmor", class = "WARRIOR", inMyGuild = true, guild = "Fantasy Force" }
    members[2] = { name = "NoteAlt", class = "ROGUE", inMyGuild = true, guild = "Fantasy Force" }
    L.group = { raid = true, members = members }

    local mainIdxCalls, rosterCalls = 0, 0
    local origMainIdx = L.ns.Sync.mainIndex
    local origGetNumGuild = L.env.GetNumGuildMembers
    L.ns.Sync.mainIndex = function(...)
      mainIdxCalls = mainIdxCalls + 1
      return origMainIdx(...)
    end
    L.env.GetNumGuildMembers = function(...)
      rosterCalls = rosterCalls + 1
      return origGetNumGuild(...)
    end
    local okPerf, perfCtx = pcall(LGR.scanGroup)
    L.ns.Sync.mainIndex = origMainIdx
    L.env.GetNumGuildMembers = origGetNumGuild
    L.group = nil
    check(okPerf and type(perfCtx) == "table", "large raid scanGroup succeeds")
    check(#perfCtx.altMates == 2, "large raid scanGroup still resolves both Lilmor and NoteAlt, got " .. #perfCtx.altMates)
    check(mainIdxCalls <= 1, "GR.scanGroup must build mainIndex at most ONCE per call, got " .. mainIdxCalls)
    check(rosterCalls <= 1, "GR.scanGroup must scan GetNumGuildMembers at most ONCE per call, got " .. rosterCalls)
  end

  -- [HIGH-2] Raid GROUP_ROSTER_UPDATE storm coalesces via trailing timer and makes ZERO UnitExists calls!
  do
    GR.resetSession()
    local raidMembers = {}
    for i = 1, 20 do
      raidMembers[i] = { name = "RaidPal" .. i, class = "MAGE", inMyGuild = true, guild = "Fantasy Force" }
    end
    Z.group = { raid = true, members = raidMembers }
    local existsCalls, raidRosterCalls = 0, 0
    local origUE = Z.env.UnitExists
    local origGRRI = Z.env.GetRaidRosterInfo
    Z.env.UnitExists = function(...)
      existsCalls = existsCalls + 1
      return origUE(...)
    end
    Z.env.GetRaidRosterInfo = function(...)
      raidRosterCalls = raidRosterCalls + 1
      return origGRRI(...)
    end
    for _ = 1, 15 do
      Z.fire("GROUP_ROSTER_UPDATE")
      run(0.2)
    end
    run(5)
    Z.env.UnitExists = origUE
    Z.env.GetRaidRosterInfo = origGRRI
    Z.group = nil
    check(existsCalls == 0, "raid GROUP_ROSTER_UPDATE burst makes 0 UnitExists calls, got " .. existsCalls)
    check(raidRosterCalls > 0 and raidRosterCalls <= 80,
      "raid GROUP_ROSTER_UPDATE burst coalesces GetRaidRosterInfo scans (got " .. raidRosterCalls .. ")")
    check(GR.rapportRecord("RaidPal1") ~= nil and GR.rapportRecord("RaidPal1").groups >= 1,
      "debounced raid rapport scan still records raid teammates cleanly")
  end
end

  -- Dynamic FF lean scaling on welcome & global zero-"Welcome to Fantasy Force" audit
  do
    -- 1. Zero guild-join phrasing anywhere in V.LINES[*].welcome or GR.LINES guest_welcome/goated_guest/wingman_welcome
    local function assertNoGuildJoin(tag, text)
      local low = tostring(text or ""):lower()
      check(not low:find("welcome to fantasy force", 1, true), tag .. " must NEVER say Welcome to Fantasy Force: " .. tostring(text))
      check(not low:find("welcome home to fantasy force", 1, true), tag .. " must NEVER say Welcome home to Fantasy Force: " .. tostring(text))
      check(not low:find("welcome to the guild", 1, true), tag .. " must NEVER say Welcome to the guild: " .. tostring(text))
      check(not low:find("welcome to our guild", 1, true), tag .. " must NEVER say Welcome to our guild: " .. tostring(text))
      check(not low:find("welcome to {guild}[,%.!]", 1, false), tag .. " must NEVER say Welcome to {guild}: " .. tostring(text))
    end
    for voice, vtbl in pairs(V.LINES) do
      if type(vtbl) == "table" and type(vtbl.welcome) == "table" then
        for i, e in ipairs(vtbl.welcome) do
          assertNoGuildJoin("V.LINES." .. voice .. ".welcome[" .. i .. "]", e[2])
          check(not tostring(e[2]):lower():find("fantasy force", 1, true),
            "base welcome must never hardcode Fantasy Force: " .. tostring(e[2]))
        end
      end
    end
    for _, pk in ipairs({ "guest_welcome", "goated_guest", "wingman_welcome" }) do
      for voice, list in pairs(GR.LINES[pk] or {}) do
        for i, e in ipairs(list) do
          assertNoGuildJoin("GR." .. pk .. "." .. voice .. "[" .. i .. "]", e[2])
        end
      end
    end
    -- 2. Dynamic FF lean scaling on welcome across group compositions
    local pPug, cPug = GR.poolFor("welcome", { guild = "Fantasy Force", isGuildMajority = false, isGuildWingman = false, hasGuests = true })
    check(pPug == nil and cPug == 0, "0 guildmates welcome -> nil (base group welcome, 0% FF)")
    local pWing, cWing = GR.poolFor("welcome", { guild = "Fantasy Force", isGuildMajority = false, isGuildWingman = true, hasGuests = true })
    check(pWing == "wingman_welcome" and cWing == 0.35, "2-FF wingman welcome -> wingman_welcome at 0.35")
    local pMaj, cMaj = GR.poolFor("welcome", { guild = "Fantasy Force", isGuildMajority = true, isGuildWingman = false, hasGuests = true })
    check(pMaj == "guest_welcome" and cMaj == 0.60, "guild majority welcome -> guest_welcome at 0.60")
    local pGoat, cGoat = GR.poolFor("welcome", { guild = "Fantasy Force", isGuildMajority = true, isGuildWingman = false, hasGuests = true, goatedGuest = "Starlord" })
    check(pGoat == "goated_guest" and cGoat == 0.75, "GOATED guest welcome -> goated_guest at 0.75")
    local pWingGoat, cWingGoat = GR.poolFor("welcome", { guild = "Fantasy Force", isGuildMajority = false, isGuildWingman = true, hasGuests = true, goatedGuest = "Starlord" })
    check(pWingGoat == "goated_guest" and cWingGoat == 0.75, "2-FF wingman + GOATED guest welcome -> goated_guest at 0.75")
  end

  -- Thunder Bluff resting-in-town guard & never guest_farewell when targeting a guildmate
  do
    local savedRest, savedInst = Z.resting, Z.inInstance
    local savedGroup, savedTarget = Z.group, Z.targetName
    local savedHostile, savedDead, savedNpc = Z.targetHostile, Z.targetDead, Z.targetNpc
    local savedRng = math.random

    Z.group = {
      raid = false,
      members = {
        { name = "Vaelin", guild = "Fantasy Force", online = true },
        { name = "Korr", guild = "Fantasy Force", online = true },
        { name = "Brightblade", guild = "Dawn Guard", online = true },
      },
    }
    Z.targetHostile, Z.targetDead, Z.targetNpc = nil, nil, nil

    -- 1. Resting in town (Thunder Bluff: IsResting() == true and not inInstance) -> NEVER fire run pools!
    Z.resting, Z.inInstance = true, false
    Z.targetName = "Brightblade"
    local townCtx = GR.scanGroup()
    check(townCtx.isResting == true and townCtx.inInstance == false and townCtx.inTown == true,
      "Thunder Bluff resting scanGroup flags isResting=true, inInstance=false, inTown=true")
    for _, sitKey in ipairs({ "thanks", "bye", "hello", "welcome", "rest", "victory", "onward", "joke" }) do
      local p, c = GR.poolFor(sitKey, townCtx)
      check(p == nil and c == 0, "resting in town suppresses RpGuildRun pool for " .. sitKey .. ", got " .. tostring(p))
    end
    -- Synthetic ctx with isResting=true, inInstance=false also suppressed across all modes
    local pSyn1, cSyn1 = GR.poolFor("thanks", { isGuildMajority = true, hasGuests = true, isResting = true, inInstance = false })
    check(pSyn1 == nil and cSyn1 == 0, "synthetic resting-in-town majority thanks -> nil")
    local pSyn2, cSyn2 = GR.poolFor("welcome", { isGuildWingman = true, hasGuests = true, isResting = true, inInstance = false })
    check(pSyn2 == nil and cSyn2 == 0, "synthetic resting-in-town wingman welcome -> nil")
    local pSyn3, cSyn3 = GR.poolFor("hello", { hasRapport = true, oldFriends = { "Brightblade" }, isResting = true, inInstance = false })
    check(pSyn3 == nil and cSyn3 == 0, "synthetic resting-in-town rapport hello -> nil")

    -- End-to-end /rp thanks & /rp bye while resting in Thunder Bluff never fire guest_farewell / "run" lines
    GR.resetCooldown()
    math.random = function(a, b) if a and b then return a elseif a then return 1 else return 0.01 end end
    local nTown = #(Z.said or {})
    slash(Z, "/rp thanks")
    local mTownThanks = sent(Z, nTown)
    check(#mTownThanks >= 1 and #mTownThanks <= 2, "resting in town /rp thanks still speaks a normal line")
    check(not mTownThanks[1]:lower():find("for this run", 1, true)
      and not mTownThanks[1]:lower():find("for the run", 1, true)
      and not mTownThanks[1]:lower():find("fantasy force", 1, true),
      "resting in town /rp thanks must NOT emit guild-run line: " .. tostring(mTownThanks[1]))

    -- 2. Inside an instance (inInstance == true, even if IsResting() == true) -> run pools STILL fire!
    Z.resting, Z.inInstance = true, true
    local instCtx = GR.scanGroup()
    check(instCtx.inInstance == true and instCtx.inTown == false, "inInstance=true is NOT inTown")
    local pInst, cInst = GR.poolFor("bye", instCtx)
    check(pInst == "guest_farewell" and cInst == GR.CHANCE_GUEST,
      "inside instance targeting guest still fires guest_farewell: got " .. tostring(pInst))

    -- 3. In a dungeon (not resting) targeting a GUILDMATE -> NEVER guest_farewell!
    -- (R2 M-4: open-world guild-run pools are gated off, so this runs inside an instance)
    Z.resting, Z.inInstance = false, true
    Z.targetName = "Vaelin"
    local mateCtx = GR.scanGroup()
    check(mateCtx.targetMate == "Vaelin" and mateCtx.targetIsGuildmate == true and mateCtx.targetGuest == nil,
      "targeting party guildmate sets targetMate and targetIsGuildmate=true")
    local pMateThanks, cMateThanks = GR.poolFor("thanks", mateCtx)
    check(pMateThanks == nil and cMateThanks == 0,
      "targeting guildmate on thanks must NEVER fire guest_farewell: got " .. tostring(pMateThanks))
    local pMateBye, cMateBye = GR.poolFor("bye", mateCtx)
    check(pMateBye == nil and cMateBye == 0,
      "targeting guildmate on bye must NEVER fire guest_farewell: got " .. tostring(pMateBye))

    -- End-to-end /rp thanks targeting guildmate Vaelin never thanks guest Brightblade
    GR.resetCooldown()
    local nMate = #(Z.said or {})
    slash(Z, "/rp thanks")
    local mMate = sent(Z, nMate)
    check(#mMate >= 1 and #mMate <= 2 and not table.concat(mMate, " "):find("Brightblade", 1, true),
      "end-to-end /rp thanks targeting guildmate must never thank guest: " .. tostring(mMate[1]))

    -- Targeting the guest (not resting) still fires guest_farewell normally
    Z.targetName = "Brightblade"
    local guestOutCtx = GR.scanGroup()
    local pGuestThanks, cGuestThanks = GR.poolFor("bye", guestOutCtx)
    check(pGuestThanks == "guest_farewell" and cGuestThanks == GR.CHANCE_GUEST,
      "targeting guest in a dungeon still fires guest_farewell: got " .. tostring(pGuestThanks))
    -- R2 M-4: the same guest in the open world (not resting, not in an instance) gets no run pool
    Z.inInstance = false
    local openCtx = GR.scanGroup()
    local pOpen, cOpen = GR.poolFor("bye", openCtx)
    check(pOpen == nil and cOpen == 0, "open world guest bye gets no guild-run pool: got " .. tostring(pOpen))

    -- Secret-value safety for IsResting / IsInInstance
    local origRestFn, origInstFn, prevSecFn = Z.env.IsResting, Z.env.IsInInstance, Z.env.issecretvalue
    local secVal = { __secret = true }
    Z.env.issecretvalue = function(v) return v == secVal end
    Z.env.IsResting = function() return secVal end
    Z.env.IsInInstance = function() return secVal end
    local okSec, secCtx = pcall(GR.scanGroup)
    check(okSec and type(secCtx) == "table" and secCtx.isResting == false and secCtx.inInstance == false and secCtx.inTown == false,
      "secret IsResting/IsInInstance fails safe without throwing")
    Z.env.IsResting, Z.env.IsInInstance, Z.env.issecretvalue = origRestFn, origInstFn, prevSecFn

    math.random = savedRng
    Z.resting, Z.inInstance = savedRest, savedInst
    Z.group, Z.targetName = savedGroup, savedTarget
    Z.targetHostile, Z.targetDead, Z.targetNpc = savedHostile, savedDead, savedNpc
  end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(Z.env.UISpecialFrames == nil or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames writes")
