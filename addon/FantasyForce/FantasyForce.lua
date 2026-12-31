-- FantasyForce: records this account's characters and the guild roster into
-- FantasyForceDB (SavedVariables) for the Fantasy Force guild website.
-- Also records the guild bank (or a bank alt's bags and bank), raid attendance and raid loot.
-- Shares the bank and every member's crafting with guildmates who run the addon (guild addon
-- messages, format in Sync.lua). Shares each account's mains and alts too, shown in front of guild
-- chat lines and on unit tooltips. /ff opens one window (and the minimap button toggles it) with
-- tabs Bank, Crafting, Guild, Tithe (Tithe.lua), Marked, Website and Options; kill-on-sight and toxic marks are shared like
-- the rest; Force Favors (Favors.lua) count on the header and the Guild tab; every command is in COMMANDS (/ff help).
-- RP voice accents live in Accent.lua; the plain-text whisper/link helper and send wrapper live in AccentChat.lua.
-- Plain Lua 5.1; every API call is guarded so a missing function never errors.

local ADDON = "FantasyForce"
-- The guild website's My characters page, where the file is uploaded: shown on the Website tab.
local SITE_URL = "https://xnoltanx.github.io/fantasy-force/#/me"
local _, ns = ...
local Sync = type(ns) == "table" and ns.Sync or nil
local DB_VERSION = 1
local ROSTER_THROTTLE = 60

local time, type, pcall, pairs, ipairs, tostring, tonumber = time, type, pcall, pairs, ipairs, tostring, tonumber
local floor = math.floor

local lastRosterRequest = 0
local lastGuildRecord = 0
local loggedIn = false
local loggingOut = false -- PLAYER_LOGOUT: the game may no longer say the guild
local onDataChanged -- set in the sharing section: what's recorded changed, share it (debounced)

-- Call a function by (possibly nil) reference without ever throwing.
local function try(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d, e, f, g, h, i, j, k = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c, d, e, f, g, h, i, j, k
end

local function str(v)
  if type(issecretvalue) == "function" and issecretvalue(v) then return "" end
  if type(v) == "string" then return v end
  return ""
end

local function num(v, default)
  if type(issecretvalue) == "function" and issecretvalue(v) then return default end
  v = tonumber(v)
  if v == nil or (type(issecretvalue) == "function" and issecretvalue(v)) then return default end
  return v
end

-- "Name-Realm" -> "Name"
local function stripRealm(name)
  name = str(name)
  local base = name:match("^([^%-]+)%-")
  return base or name
end

-- The game's own text colours (NORMAL_FONT_COLOR gold, HIGHLIGHT white, GRAY, GREEN), with their usual
-- values when a client lacks the global. gameColor gives r, g, b; with asCode, a |cff colour code.
local GAME_COLORS = { NORMAL = { 1, 0.82, 0 }, HIGHLIGHT = { 1, 1, 1 }, GRAY = { 0.5, 0.5, 0.5 }, GREEN = { 0.1, 1, 0.1 } }
local function gameColor(name, asCode)
  local c
  if name == "NORMAL" then c = NORMAL_FONT_COLOR
  elseif name == "GRAY" then c = GRAY_FONT_COLOR
  elseif name == "GREEN" then c = GREEN_FONT_COLOR
  else name, c = "HIGHLIGHT", HIGHLIGHT_FONT_COLOR end
  local d = GAME_COLORS[name]
  local r, g, b = d[1], d[2], d[3]
  if type(c) == "table" and type(c.r) == "number" then r, g, b = c.r, c.g, c.b end
  if asCode then return string.format("|cff%02x%02x%02x", floor(r * 255), floor(g * 255), floor(b * 255)) end
  return r, g, b
end

local function initDB()
  if type(FantasyForceDB) ~= "table" then FantasyForceDB = {} end
  local db = FantasyForceDB
  db.version = DB_VERSION
  if type(db.characters) ~= "table" then db.characters = {} end
  -- what guildmates' addons shared (see the sharing section)
  if type(db.shared) ~= "table" then db.shared = {} end
  if type(db.shared.crafters) ~= "table" then db.shared.crafters = {} end
  if type(db.shared.accounts) ~= "table" then db.shared.accounts = {} end
  -- craft requests, everyone's (asked over the guild channel; see the sharing section)
  if type(db.requests) ~= "table" then db.requests = {} end
  -- kill-on-sight marks, everyone's, by lower-case name (see the sharing section)
  if type(db.kos) ~= "table" then db.kos = {} end
  -- toxic marks (the same, a list of their own) and tithes (Tithe.lua), everyone's
  if type(db.toxic) ~= "table" then db.toxic = {} end
  -- GOATED marks (the same again), and when each toxic or GOATED player was last announced here
  if type(db.goated) ~= "table" then db.goated = {} end
  if type(db.goatSeen) ~= "table" then db.goatSeen = {} end
  if type(db.toxicSeen) ~= "table" then db.toxicSeen = {} end
  if type(db.tithes) ~= "table" then db.tithes = {} end
  return db
end

local function print_(msg)
  if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
    DEFAULT_CHAT_FRAME:AddMessage(gameColor("NORMAL", true) .. "FantasyForce:|r " .. msg)
  end
end

-- ---------------------------------------------------------------- talents --

-- Returns tree list { {name=, points=}, ... } in tree order, or nil.
local function readTrees()
  local trees = {}

  -- Modern style: C_SpecializationInfo / global specialization functions.
  local C = C_SpecializationInfo
  local getNum = (C and C.GetNumSpecializations) or GetNumSpecializations
  local getInfo = (C and C.GetSpecializationInfo) or GetSpecializationInfo
  local n = num(try(getNum), 0)
  if n and n > 0 and type(getInfo) == "function" then
    for i = 1, n do
      local _, name, _, _, _, _, points = try(getInfo, i)
      if type(name) == "string" then
        trees[#trees + 1] = { name = name, points = num(points, 0) }
      end
    end
    if #trees > 0 then return trees end
  end

  -- Classic style: talent tabs.
  local nt = num(try(GetNumTalentTabs), 0)
  if nt and nt > 0 and type(GetTalentTabInfo) == "function" then
    for i = 1, nt do
      local a, b, c, d, e = try(GetTalentTabInfo, i)
      -- Classic: name, icon, pointsSpent, background. Newer: id, name, desc, icon, pointsSpent.
      local name, points
      if type(a) == "string" then
        name, points = a, num(c, 0)
      else
        name, points = b, num(e, 0)
      end
      if type(name) == "string" then
        trees[#trees + 1] = { name = name, points = points }
      end
    end
    if #trees > 0 then return trees end
  end
  return nil
end

local function readSpec(rec)
  local trees = readTrees()
  local spec = ""
  if trees then
    local pts = {}
    local best, bestPoints = nil, 0
    for i, t in ipairs(trees) do
      pts[i] = t.points
      if t.points > bestPoints then best, bestPoints = t.name, t.points end
    end
    rec.talents = pts
    spec = best or ""
  end
  -- Prefer the active spec's own name if the API offers it and points gave nothing.
  if spec == "" then
    local C = C_SpecializationInfo
    local idx = try((C and C.GetSpecialization) or GetSpecialization)
    local getInfo = (C and C.GetSpecializationInfo) or GetSpecializationInfo
    if type(idx) == "number" and idx > 0 then
      local _, name = try(getInfo, idx)
      if type(name) == "string" then spec = name end
    end
  end
  rec.spec = spec
end

-- ------------------------------------------------------------ professions --

-- Every profession and its spell (the spell's name is the profession's name in the client's language).
local PROFESSION_SPELLS = {
  Alchemy = 2259, Blacksmithing = 2018, Enchanting = 7411, Engineering = 4036, Leatherworking = 2108,
  Tailoring = 3908, Mining = 2575, Herbalism = 2366, Skinning = 8613,
  Cooking = 2550, ["First Aid"] = 3273, Fishing = 7620,
}

local function readProfessions()
  local list, seen = {}, {}

  local function add(name, skill, max)
    if type(name) == "string" and name ~= "" and not seen[name] then
      seen[name] = true
      list[#list + 1] = { name = name, skill = num(skill, 0), max = num(max, 0) }
    end
  end

  -- Modern style.
  if type(GetProfessions) == "function" then
    local p = { try(GetProfessions) }
    for slot = 1, 5 do
      local idx = p[slot]
      if type(idx) == "number" then
        local name, _, skill, max = try(GetProfessionInfo, idx)
        add(name, skill, max)
      end
    end
  end

  -- Classic style: walk the skill list and keep the professions. Weapon skills, Defense and languages also reach
  -- multiples of 75 (level x 5, or 300), so the cap says nothing: a row counts when the game lets it be unlearned
  -- (the main professions) or when it's a known profession, by its English name or its spell's name in this
  -- client's language (Cooking, First Aid and Fishing can't be unlearned in some builds).
  if #list == 0 and type(GetNumSkillLines) == "function" and type(GetSkillLineInfo) == "function" then
    local known = {}
    for prof, spell in pairs(PROFESSION_SPELLS) do
      known[prof] = true
      local localName = try(GetSpellInfo, spell)
      if type(localName) == "string" and localName ~= "" then known[localName] = true end
    end
    local n = num(try(GetNumSkillLines), 0)
    for i = 1, n do
      local name, header, _, rank, _, _, maxRank, isAbandonable = try(GetSkillLineInfo, i)
      if not header and type(name) == "string" and (isAbandonable or known[name]) then
        add(name, rank, maxRank)
      end
    end
  end

  -- Newer professions API variant (secondary skills may be missing above).
  if C_TradeSkillUI and type(C_TradeSkillUI.GetAllProfessionTradeSkillLines) == "function" and #list == 0 then
    local ids = try(C_TradeSkillUI.GetAllProfessionTradeSkillLines)
    if type(ids) == "table" then
      for _, id in ipairs(ids) do
        local info = try(C_TradeSkillUI.GetProfessionInfoBySkillLineID, id)
        if type(info) == "table" then
          add(info.professionName, info.skillLevel, info.maxSkillLevel)
        end
      end
    end
  end

  return list
end

-- ------------------------------------------------------------- characters --

-- This character's name as the guild knows it. WoW Forever's characters have a first and a last name: the guild
-- roster, chat and whispers use both ("Azujin Rimetusk"), while UnitName("player") may give the first alone.
-- Everything the addon records or sends about this character uses the full name: from the first of the game's
-- name functions that gives one, else from the guild roster (the online member whose first word is ours, of our
-- class and level, if exactly one). Kept per character once known; until then sharing waits (pump below).
-- Names are compared with the realm stripped, never the last name.
local names = { full = nil, triedAt = -1e9 }

local function shortName()
  return stripRealm(try(UnitName, "player"))
end

-- "First Last" from a name function's answer, when it is our full name (its first word ours).
function names.take(v, short)
  if type(issecretvalue) == "function" and issecretvalue(v) then return nil end
  if type(v) ~= "string" then return nil end
  v = stripRealm(v):match("^%s*(.-)%s*$")
  if v == "" or not v:find(" ", 1, true) then return nil end
  if short ~= "" and v:sub(1, #short + 1) ~= short .. " " then
    -- a title around it (UnitPVPName): the name within
    local i = v:find(short .. " ", 1, true)
    if not i then return nil end
    v = v:sub(i)
  end
  return v:match("^(%S+ [^%s,]+)")
end

-- From the guild roster: the member who is us. Our exact name (a game without last names) decides alone; a
-- first-word match must be online, of our class and level, and the only one.
function names.fromRoster(short)
  local n = num(try(GetNumGuildMembers), 0)
  if n == 0 then return nil end
  local _, myClass = try(UnitClass, "player")
  local myLevel = num(try(UnitLevel, "player"), 0)
  local exact, found, count = false, nil, 0
  for i = 1, n do
    local name, _, _, level, _, _, _, _, online, _, class = try(GetGuildRosterInfo, i)
    name = stripRealm(name)
    if name == short then
      exact = true
    elseif name:sub(1, #short + 1) == short .. " " and online and class == myClass and num(level, 0) == myLevel and name ~= found then
      found, count = name, count + 1
    end
  end
  if exact then return short end
  if count == 1 then return found end
  return nil
end

-- Tries the game's name functions, then the roster (at most every 5 seconds unless forced). Nil until known.
function names.resolve(force)
  if names.full then return names.full end
  local short = shortName()
  if short == "" or short == "Unknown" then return nil end
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end -- per character (the accent's settings too)
  local cdb = FantasyForceCharDB
  local cached = type(cdb.fullName) == "string" and cdb.fullName or nil
  local full
  if cached and (cached == short or cached:sub(1, #short + 1) == short .. " ") then
    full = cached
  elseif short:find(" ", 1, true) then
    full = short
  else
    local now = time()
    if not force and now - names.triedAt < 5 then return nil end
    names.triedAt = now
    full = names.take((try(UnitFullName, "player")), short) or names.take(try(GetUnitName, "player", true), short)
      or names.take(try(UnitNameUnmodified, "player"), short)
    if not full and type(C_PlayerInfo) == "table" then
      local loc = type(PlayerLocation) == "table" and try(PlayerLocation.CreateFromUnit, PlayerLocation, "player") or nil
      for k, fn in pairs(C_PlayerInfo) do
        if not full and type(k) == "string" and k:find("Name", 1, true) and k:sub(1, 3) ~= "Set" and type(fn) == "function" then
          full = names.take(try(fn), short) or names.take(try(fn, "player"), short) or (loc and names.take(try(fn, loc), short))
        end
      end
    end
    full = full or names.take(try(UnitPVPName, "player"), short) or names.fromRoster(short)
  end
  if not full then return nil end
  names.full = full
  cdb.fullName = full
  if full ~= short then
    pcall(names.migrate, { [short] = full })
    if names.onKnown then pcall(names.onKnown) end
  end
  return full
end

function names.known(force) return names.resolve(force) ~= nil end

local function readName()
  return names.resolve() or shortName()
end

-- Records kept under a first name alone moved to the full name (map = { [first] = full }): this account's
-- characters and their mains, bank alts, banks and sync records, guildmates' shared crafting and accounts,
-- craft requests (their ids carry the asker), raids. Two records for one character are merged (the newer wins,
-- the older fills what it lacks): nothing is lost.
function names.migrate(map)
  if type(map) ~= "table" or not next(map) then return end
  local db = initDB()
  local function to(n) return type(n) == "string" and map[n] or n end
  local function merge(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == nil and b or a end
    local base, other = a, b
    if num(b.updated, 0) > num(a.updated, 0) then base, other = b, a end
    for k, v in pairs(other) do if base[k] == nil then base[k] = v end end
    return base
  end
  local function rekey(t)
    if type(t) ~= "table" then return end
    for old, new in pairs(map) do
      if t[old] ~= nil and old ~= new then
        t[new] = merge(t[new], t[old])
        t[old] = nil
      end
    end
  end
  local function list(t)
    if type(t) ~= "table" then return end
    for i, v in ipairs(t) do t[i] = to(v) end
  end
  rekey(db.characters)
  for name, rec in pairs(db.characters) do
    if type(rec) == "table" and rec.name ~= nil then rec.name = name end
  end
  rekey(db.bankAlts)
  rekey(db.personal)
  rekey(db.mainOf)
  for k, v in pairs(type(db.mainOf) == "table" and db.mainOf or {}) do db.mainOf[k] = to(v) end
  for g, v in pairs(type(db.mains) == "table" and db.mains or {}) do db.mains[g] = to(v) end
  rekey(db.shared.crafters)
  for _, c in pairs(db.shared.crafters) do
    if type(c) == "table" then c.by, c.from = to(c.by), to(c.from) end
  end
  for _, a in pairs(db.shared.accounts) do
    if type(a) == "table" then
      a.main, a.from = to(a.main), to(a.from)
      for _, c in ipairs(type(a.chars) == "table" and a.chars or {}) do
        if type(c) == "table" then c.name = to(c.name) end
      end
    end
  end
  for _, b in ipairs({ db.bank, db.bankBefore }) do
    if type(b) == "table" then b.by, b.sender = to(b.by), to(b.sender) end
  end
  if type(db.guild) == "table" then db.guild.by = to(db.guild.by) end
  for _, r in ipairs(type(db.raids) == "table" and db.raids or {}) do
    if type(r) == "table" then
      r.by = to(r.by)
      list(r.attendees)
      for _, b in ipairs(type(r.bosses) == "table" and r.bosses or {}) do if type(b) == "table" then list(b.attendees) end end
      for _, l in ipairs(type(r.loot) == "table" and r.loot or {}) do if type(l) == "table" then l.to = to(l.to) end end
    end
  end
  -- requests: the id carries the asker
  local st = type(db.sync) == "table" and db.sync or {}
  rekey(st.own)
  local moved = {}
  for id, r in pairs(db.requests) do
    if type(r) == "table" then
      r.claimer, r.from = to(r.claimer), to(r.from)
      local asker = to(r.asker)
      if asker ~= r.asker and Sync and r.key then
        r.asker = asker
        moved[id] = Sync.craftRequestId(asker, r.key)
      end
    end
  end
  for old, new in pairs(moved) do
    db.requests[new] = merge(db.requests[new], db.requests[old])
    db.requests[old] = nil
    for _, k in ipairs({ "requestsTold", "claimsTold" }) do
      if type(st[k]) == "table" and st[k][old] ~= nil then st[k][new], st[k][old] = st[k][new] or st[k][old], nil end
    end
  end
  if type(st.claimsTold) == "table" then
    for id, tag in pairs(st.claimsTold) do
      tag = str(tag)
      local done = tag:sub(1, 5) == "done:" and "done:" or ""
      local who, at = tag:sub(#done + 1):match("^(.-)@(%d+)$")
      if who and map[who] then st.claimsTold[id] = done .. map[who] .. "@" .. at end
    end
  end
  if type(db.windows) == "table" and type(db.windows.bankSource) == "string" then
    local who = db.windows.bankSource:match("^@char:(.+)$")
    if who and map[who] then db.windows.bankSource = "@char:" .. map[who] end
  end
  if names.afterMigrate then pcall(names.afterMigrate) end
end

-- Guildmates' records kept under a first name alone (shared by an addon from before full names, or recorded
-- before ours was known) move to the roster's full name, when exactly one member has that first name.
function names.firstMap(members)
  local firsts, map = {}, {}
  for _, m in ipairs(type(members) == "table" and members or {}) do
    local full = type(m) == "table" and str(m.name) or ""
    local first = full:match("^(%S+) ")
    if first then
      if firsts[first] == nil then firsts[first] = full elseif firsts[first] ~= full then firsts[first] = false end
    end
  end
  for first, full in pairs(firsts) do if full then map[first] = full end end
  return map
end

function names.migrateGuild(members)
  local map = names.firstMap(members)
  if next(map) then pcall(names.migrate, map) end
  names.byFirst = map
end

-- A guild member's full name from what was typed ("Azujin" for "Azujin Rimetusk", when only one member is
-- called that), else the name as typed.
function names.fullOf(name)
  name = stripRealm(name)
  if names.byFirst == nil then
    local g = initDB().guild
    names.byFirst = names.firstMap(type(g) == "table" and g.members or nil)
  end
  return names.byFirst[name] or name
end

local function recordCharacter()
  local ok = pcall(function()
    local db = initDB()
    local name = readName()
    if name == "" or name == "Unknown" then return end

    local rec = db.characters[name]
    if type(rec) ~= "table" then rec = {} end
    db.characters[name] = rec

    rec.name = name
    rec.level = num(try(UnitLevel, "player"), rec.level or 0)

    local className, classFile = try(UnitClass, "player")
    if type(classFile) == "string" then rec.class = classFile:upper() end

    local raceName, raceFile = try(UnitRace, "player")
    rec.race = str(raceFile) ~= "" and raceFile or str(raceName)
    rec.raceName = str(raceName)

    local faction = try(UnitFactionGroup, "player")
    rec.faction = str(faction)

    local spec = rec.spec
    readSpec(rec)
    if rec.spec == "" and type(spec) == "string" then rec.spec = spec end

    rec.professions = readProfessions()

    -- The game can answer no guild while it's still loading, and at logout (when this runs last). A
    -- blank answer only clears the guild when the game says, outside logout, that there is none.
    local gname, grank = try(GetGuildInfo, "player")
    if str(gname) ~= "" then
      rec.guild = str(gname)
      rec.rank = str(grank)
    elseif not loggingOut and try(IsInGuild) == false then
      rec.guild = ""
      rec.rank = ""
    else
      rec.guild = rec.guild or ""
      rec.rank = rec.rank or ""
    end

    rec.updated = time()
    -- every character's roles, for the site: its own pick, else its spec's usual job (Sync.rolesFor)
    if Sync then
      for _, r in pairs(db.characters) do
        if type(r) == "table" then r.roles = Sync.rolesFor(r) end
      end
    end
  end)
  return ok
end

-- ------------------------------------------------------------------ guild --

local function requestRoster()
  local now = time()
  if now - lastRosterRequest < ROSTER_THROTTLE then return end
  if not try(IsInGuild) then return end
  lastRosterRequest = now
  if C_GuildInfo and type(C_GuildInfo.GuildRoster) == "function" then
    try(C_GuildInfo.GuildRoster)
  elseif type(GuildRoster) == "function" then
    try(GuildRoster)
  end
end

-- What the roster says now that isn't saved: { [name] = { zone, officerNote } } (an officer note only when this
-- character may see them). Shown in the Guild tab's tooltips; never in the saved file the site reads.
local rosterLive = {}

local function recordGuild()
  pcall(function()
    if not try(IsInGuild) then return end
    local now = time()
    if now - lastGuildRecord < ROSTER_THROTTLE then return end

    local total = num(try(GetNumGuildMembers), 0)
    if not total or total <= 0 then return end

    local db = initDB()
    local members = {}
    local canOfficer = try(C_GuildInfo and C_GuildInfo.CanViewOfficerNote) or try(CanViewOfficerNote)
    rosterLive = {}
    for i = 1, total do
      -- name, rankName, rankIndex, level, classDisplayName, zone, publicNote,
      -- officerNote (never read into the record), isOnline, status, classFileName
      local name, rank, rankIndex, level, _, zone, note, officerNote, online, _, classFile = try(GetGuildRosterInfo, i)
      if type(name) == "string" and name ~= "" then
        rosterLive[stripRealm(name)] = { zone = str(zone), officerNote = canOfficer and str(officerNote) or nil }
        local m = {
          name = stripRealm(name),
          rank = str(rank),
          rankIndex = num(rankIndex, 0),
          level = num(level, 0),
          class = str(classFile):upper(),
          note = str(note),
          online = online and true or false,
        }
        if m.online then
          m.lastOnline = 0
        elseif type(GetGuildRosterLastOnline) == "function" then
          local years, months, days = try(GetGuildRosterLastOnline, i)
          if years or months or days then
            m.lastOnline = floor(num(years, 0) * 365 + num(months, 0) * 30 + num(days, 0))
          end
        end
        members[#members + 1] = m
      end
    end
    if #members == 0 then return end

    lastGuildRecord = now
    names.resolve(true)
    pcall(names.migrateGuild, members)
    db.guild = {
      name = str((try(GetGuildInfo, "player"))),
      updated = now,
      by = readName(),
      members = members,
    }
  end)
end

-- ---------------------------------------------------------------- recipes --
-- The game only lists recipes while a profession window is open, so they're recorded then
-- (per character, per profession) and kept until that window is opened again.

local function viewingSomeoneElse()
  if C_TradeSkillUI then
    if try(C_TradeSkillUI.IsTradeSkillLinked) or try(C_TradeSkillUI.IsTradeSkillGuild) or try(C_TradeSkillUI.IsNPCCrafting) then return true end
  end
  if try(IsTradeSkillLinked) then return true end
  return false
end

local function tradeSkillName()
  if C_TradeSkillUI then
    local info = try(C_TradeSkillUI.GetBaseProfessionInfo)
    if type(info) == "table" and str(info.professionName) ~= "" then return info.professionName end
  end
  local name = try(GetTradeSkillLine)
  if str(name) ~= "" and name ~= "UNKNOWN" then return name end
  return ""
end

-- An id out of a game link: "item:12784:..." or "enchant:20034" / "spell:20034".
local function linkId(link, kind)
  if type(link) ~= "string" then return nil end
  return tonumber(link:match(kind .. ":(%d+)"))
end

-- What a recipe takes, { { item, count, name } }, or nil: from a recipe schematic, or from the classic
-- window's numbered reagents (numFn, infoFn, linkFn, i: GetTradeSkillNumReagents and the rest).
local function schematicReagents(schematic, numFn, infoFn, linkFn, i)
  local out = {}
  if type(schematic) == "table" then
    for _, slot in ipairs(type(schematic.reagentSlotSchematics) == "table" and schematic.reagentSlotSchematics or {}) do
      local first = type(slot) == "table" and type(slot.reagents) == "table" and slot.reagents[1]
      local id = type(first) == "table" and num(first.itemID, nil)
      if id and (slot.reagentType == nil or slot.reagentType == 1) then
        out[#out + 1] = { item = id, count = num(slot.quantityRequired, 1) }
      end
    end
  elseif type(numFn) == "function" then
    for j = 1, num(try(numFn, i), 0) do
      local name, _, count = try(infoFn, i, j)
      local id = linkId(try(linkFn, i, j), "item")
      if id or str(name) ~= "" then out[#out + 1] = { item = id, count = num(count, 1), name = str(name) ~= "" and name or nil } end
    end
  end
  if #out == 0 then return nil end
  return out
end

local function readRecipesModern()
  if not (C_TradeSkillUI and type(C_TradeSkillUI.GetAllRecipeIDs) == "function") then return nil end
  local ids = try(C_TradeSkillUI.GetAllRecipeIDs)
  if type(ids) ~= "table" then return nil end
  local out = {}
  for _, id in ipairs(ids) do
    local info = try(C_TradeSkillUI.GetRecipeInfo, id)
    if type(info) == "table" and info.learned and str(info.name) ~= "" then
      -- the item it makes, for its icon and tooltip on the site
      local schematic = try(C_TradeSkillUI.GetRecipeSchematic, id, false)
      local item = type(schematic) == "table" and num(schematic.outputItemID, nil) or nil
      out[#out + 1] = { id = id, item = item, name = info.name, reagents = schematicReagents(schematic) }
    end
  end
  return out
end

local function readRecipesClassic()
  if type(GetNumTradeSkills) ~= "function" then return nil end
  local out = {}
  for i = 1, num(try(GetNumTradeSkills), 0) do
    local name, kind = try(GetTradeSkillInfo, i)
    if str(name) ~= "" and kind ~= "header" and kind ~= "subheader" then
      local recipeLink = try(GetTradeSkillRecipeLink, i)
      out[#out + 1] = {
        name = name,
        id = linkId(recipeLink, "enchant") or linkId(recipeLink, "spell"),
        item = linkId(try(GetTradeSkillItemLink, i), "item"),
        reagents = schematicReagents(nil, GetTradeSkillNumReagents, GetTradeSkillReagentInfo, GetTradeSkillReagentItemLink, i),
      }
    end
  end
  return out
end

-- Enchanting used its own "craft" window in 2004-style clients.
local function readCraftsClassic()
  if type(GetNumCrafts) ~= "function" then return nil end
  local out = {}
  for i = 1, num(try(GetNumCrafts), 0) do
    local name, _, kind = try(GetCraftInfo, i)
    if str(name) ~= "" and kind ~= "header" then
      local link = try(GetCraftRecipeLink, i) or try(GetCraftItemLink, i)
      out[#out + 1] = { name = name, id = linkId(link, "enchant") or linkId(link, "spell"),
        reagents = schematicReagents(nil, GetCraftNumReagents, GetCraftReagentInfo, GetCraftReagentItemLink, i) }
    end
  end
  return out
end

local function recipesFromSnapshot(snap)
  if type(snap) ~= "table" or type(snap.entries) ~= "table" or #snap.entries == 0 then return nil end
  local out = {}
  local isMod = (snap.api == "modern")
  for _, e in ipairs(snap.entries) do
    if str(e.name) ~= "" and (not isMod or e.learned) then
      local regs
      if type(e.reagents) == "table" and #e.reagents > 0 then
        local ro = {}
        for _, rg in ipairs(e.reagents) do
          if isMod then
            if rg.id and (rg.reagentType == nil or rg.reagentType == 1) then
              ro[#ro + 1] = { item = rg.id, count = num(rg.count, 1) }
            end
          elseif rg.id or str(rg.name) ~= "" then
            ro[#ro + 1] = { item = rg.id, count = num(rg.count, 1), name = str(rg.name) ~= "" and rg.name or nil }
          end
        end
        if #ro > 0 then regs = ro end
      end
      out[#out + 1] = {
        name = e.name,
        id = e.recipeID,
        item = e.itemID,
        reagents = regs,
      }
    end
  end
  return out
end

local function recordRecipes(event)
  pcall(function()
    if viewingSomeoneElse() then return end -- a linked or guild recipe list isn't this character's
    local db = initDB()
    local charName = readName()
    local rec = db.characters[charName]
    if type(rec) ~= "table" then return end
    if event == "NEW_RECIPE_LEARNED" then
      ns._lastRecByProf = {}
      if ns.btnSkin and ns.btnSkin.invalidateOpenProfSnapshot then ns.btnSkin.invalidateOpenProfSnapshot() end
    end
    local isCraft = (event == "CRAFT_SHOW" or event == "CRAFT_UPDATE")
    local prof = isCraft and str((try(GetCraftDisplaySkillLine))) or tradeSkillName()
    if prof == "" then return end
    local BS = ns.btnSkin
    local isMod = (not isCraft) and (type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function")
    local api = isCraft and "craft" or (isMod and "modern" or "classic")
    local rawCount, ids = 0, nil
    if BS and type(BS.rawProfCount) == "function" then
      rawCount, ids = BS.rawProfCount(api)
    elseif isCraft and type(GetNumCrafts) == "function" then
      rawCount = num(try(GetNumCrafts), 0)
    elseif not isCraft and type(GetNumTradeSkills) == "function" then
      rawCount = num(try(GetNumTradeSkills), 0)
    end
    local nowT = (type(GetTime) == "function" and tonumber(try(GetTime))) or 0
    ns._lastRecByProf = ns._lastRecByProf or {}
    local prev = ns._lastRecByProf[prof]
    local hasExisting = type(rec.recipes) == "table" and type(rec.recipes[prof]) == "table" and #rec.recipes[prof] > 0
    if (event == "TRADE_SKILL_UPDATE" or event == "CRAFT_UPDATE") and rawCount > 0 and hasExisting and prev
      and prev.char == charName and prev.api == api and prev.count == rawCount then
      return
    end
    local fp = (BS and type(BS.profFingerprint) == "function") and BS.profFingerprint(api, prof, rawCount, ids) or ""
    if event ~= "NEW_RECIPE_LEARNED" and rawCount > 0 and hasExisting and prev
      and prev.char == charName and prev.api == api and prev.count == rawCount and prev.fp == fp then
      return
    end
    local list
    if BS and type(BS.readOpenProfSnapshot) == "function" then
      local snap = BS.readOpenProfSnapshot({ isCraft = isCraft, api = api, prof = prof, force = (event == "NEW_RECIPE_LEARNED") })
      list = recipesFromSnapshot(snap)
      if (type(list) ~= "table" or #list == 0) and isMod and type(GetNumTradeSkills) == "function" then
        local cSnap = BS.readOpenProfSnapshot({ isCraft = false, api = "classic", prof = prof, force = (event == "NEW_RECIPE_LEARNED") })
        list = recipesFromSnapshot(cSnap)
      end
    end
    if type(list) ~= "table" or #list == 0 then
      if isCraft then
        list = readCraftsClassic()
      else
        list = readRecipesModern()
        if type(list) ~= "table" or #list == 0 then list = readRecipesClassic() end
      end
    end
    if type(list) ~= "table" or #list == 0 then return end
    ns._lastRecByProf[prof] = { char = charName, api = api, count = (rawCount > 0 and rawCount or #list), fp = fp, at = nowT }
    ns._lastRecScan = { prof = prof, count = (rawCount > 0 and rawCount or #list), at = nowT }
    if type(rec.recipes) ~= "table" then rec.recipes = {} end
    rec.recipes[prof] = list
    if onDataChanged then onDataChanged() end
  end)
end

local RECIPE_EVENTS = {
  TRADE_SKILL_SHOW = true, TRADE_SKILL_LIST_UPDATE = true, TRADE_SKILL_DATA_SOURCE_CHANGED = true,
  CRAFT_SHOW = true, CRAFT_UPDATE = true, NEW_RECIPE_LEARNED = true,
}

-- ------------------------------------------------------------------- items --

local QUALITY_BY_COLOR = {
  ["9d9d9d"] = 0, ["ffffff"] = 1, ["1eff00"] = 2, ["0070dd"] = 3, ["a335ee"] = 4, ["ff8000"] = 5, ["e6cc80"] = 6,
}

-- Item id, name and quality from a hyperlink; name/quality come from the link text and colour
-- when GetItemInfo hasn't cached the item yet.
local function parseLink(link)
  link = str(link)
  local id = tonumber(link:match("item:(%d+)"))
  if not id then return nil end
  local name = link:match("|h%[(.-)%]|h") or ""
  local quality
  local gi = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  local iname, _, iq = try(gi, link)
  if type(iname) == "string" and iname ~= "" then name = iname end
  if type(iq) == "number" then quality = iq end
  if quality == nil then
    local color = link:match("|cff(%x%x%x%x%x%x)")
    quality = color and QUALITY_BY_COLOR[color:lower()] or 1
  end
  return id, name, quality
end

-- Adds an item to a tab's list, combining stacks of one item.
local function addItem(items, index, link, count)
  local id, name, quality = parseLink(link)
  if not id then return end
  count = num(count, 1)
  if count < 1 then count = 1 end
  local row = index[id]
  if row then
    row.count = row.count + count
  else
    row = { id = id, name = name, count = count, quality = quality }
    index[id] = row
    items[#items + 1] = row
  end
end

-- ------------------------------------------------------------------- bank --
-- A guild bank (if this client has one) is read tab by tab when opened. A "bank alt" (toggled with
-- /ff bankalt) records its bags and its bank instead.

local guildTabCache = {}
local lastBagRecord = 0

local function isBankAlt()
  local db = initDB()
  return type(db.bankAlts) == "table" and db.bankAlts[readName()] == true
end

-- A new bank record keeps the scan before it (when, and each item's total) when its items changed, so the
-- window can say what changed since.
local function keepPrevious(new, old)
  local function totals(b)
    local t = {}
    for _, tab in ipairs(type(b) == "table" and type(b.tabs) == "table" and b.tabs or {}) do
      for _, it in ipairs(type(tab) == "table" and type(tab.items) == "table" and tab.items or {}) do
        local id = type(it) == "table" and tonumber(it.id)
        if id then t[id] = (t[id] or 0) + num(it.count, 1) end
      end
    end
    return t
  end
  if type(new) ~= "table" or type(old) ~= "table" or type(old.tabs) ~= "table" then return new end
  local a, b, same = totals(old), totals(new), true
  for id, n in pairs(a) do if b[id] ~= n then same = false end end
  for id, n in pairs(b) do if a[id] ~= n then same = false end end
  if same then new.prev = old.prev else new.prev = { updated = old.updated, counts = a } end
  return new
end

-- A guild bank tab's log, newest last: { [itemId] = { { who, kind, count } } }, three per item at most.
local function readGuildLog(tab, log)
  if type(GetNumGuildBankTransactions) ~= "function" then return end
  for i = 1, num(try(GetNumGuildBankTransactions, tab), 0) do
    local kind, who, link, count = try(GetGuildBankTransaction, tab, i)
    local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    if id and (kind == "deposit" or kind == "withdraw") then
      local list = log[id] or {}
      list[#list + 1] = { who = str(who), kind = kind, count = num(count, 1) }
      if #list > 3 then table.remove(list, 1) end
      log[id] = list
    end
  end
end

local function readGuildTab(tab)
  local items, index = {}, {}
  local slots = num(MAX_GUILDBANK_SLOTS_PER_TAB, 98)
  for slot = 1, slots do
    local link = try(GetGuildBankItemLink, tab, slot)
    if type(link) == "string" then
      local _, count = try(GetGuildBankItemInfo, tab, slot)
      addItem(items, index, link, count)
    end
  end
  return items
end

local function recordGuildBank()
  pcall(function()
    local n = num(try(GetNumGuildBankTabs), 0)
    if not n or n <= 0 then return end
    local current = num(try(GetCurrentGuildBankTab), 0)
    local tabs, log = {}, {}
    for tab = 1, n do
      local name, icon, viewable = try(GetGuildBankTabInfo, tab)
      if type(name) == "string" and (viewable == nil or viewable) then
        local items = readGuildTab(tab)
        if #items > 0 or tab == current then guildTabCache[tab] = items end
        if guildTabCache[tab] then
          tabs[#tabs + 1] = { name = name, icon = icon, items = guildTabCache[tab] }
        end
        readGuildLog(tab, log)
      end
    end
    if #tabs == 0 then return end
    local bank = { source = "guild", updated = time(), by = readName(), tabs = tabs, log = next(log) and log or nil }
    local money = try(GetGuildBankMoney)
    if type(money) == "number" then bank.money = money end
    initDB().bank = keepPrevious(bank, initDB().bank)
    if onDataChanged then onDataChanged("bank") end
  end)
end

local function queryGuildBankTabs()
  pcall(function()
    local n = num(try(GetNumGuildBankTabs), 0)
    local cur = num(try(GetCurrentGuildBankTab), 0)
    local curViewable = false
    for tab = 1, n do
      local _, _, viewable = try(GetGuildBankTabInfo, tab)
      if viewable == nil or viewable then
        if tab == cur then curViewable = true else try(QueryGuildBankTab, tab) try(QueryGuildBankLog, tab) end
      end
    end
    if curViewable then try(QueryGuildBankTab, cur) try(QueryGuildBankLog, cur) end
  end)
end

local function readBagContainer(bag, items, index)
  local getSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local getInfo = (C_Container and C_Container.GetContainerItemInfo) or GetContainerItemInfo
  local getLink = (C_Container and C_Container.GetContainerItemLink) or GetContainerItemLink
  local slots = num(try(getSlots, bag), 0)
  for slot = 1, slots do
    local a, b = try(getInfo, bag, slot)
    local link, count
    if type(a) == "table" then
      link, count = a.hyperlink, a.stackCount
    else
      count = b -- legacy: icon, count, ...
    end
    if type(link) ~= "string" then link = try(getLink, bag, slot) end
    if type(link) == "string" then addItem(items, index, link, count) end
  end
end

local function bagTab(name, containers)
  local items, index = {}, {}
  for _, bag in ipairs(containers) do readBagContainer(bag, items, index) end
  return { name = name, items = items }
end

local function bagIds()
  local n = num(NUM_BAG_SLOTS, 4)
  local ids = {}
  for b = 0, n do ids[#ids + 1] = b end
  return ids
end

-- The bank's own containers: its tabs where the bank has them (C_Bank, as Forever's does: there -1 is the keyring),
-- else the classic bank and its bags.
local function bankTabIds()
  if type(C_Bank) == "table" and C_Bank.FetchPurchasedBankTabIDs and type(Enum) == "table" and type(Enum.BankType) == "table" then
    local ids = {}
    for _, b in ipairs(try(C_Bank.FetchPurchasedBankTabIDs, Enum.BankType.Character) or {}) do
      if tonumber(b) then ids[#ids + 1] = tonumber(b) end
    end
    return ids
  end
  local first = num(NUM_BAG_SLOTS, 4) + 1
  local last = first + num(NUM_BANKBAGSLOTS, 7) - 1
  local ids = { -1 }
  for b = first, last do ids[#ids + 1] = b end
  return ids
end

-- the reagent bank, on clients that have one
local function reagentIds()
  if type(REAGENTBANK_CONTAINER) == "number" then return { REAGENTBANK_CONTAINER } end
  return {}
end

local function bankIds()
  local ids = bankTabIds()
  for _, b in ipairs(reagentIds()) do ids[#ids + 1] = b end
  return ids
end

-- This account's own characters' bags and banks, for the Bank tab's Mine: FantasyForceDB.personal[name] =
-- { class, bags = items, bagsAt, bank = items, bankAt }. Private: never sent to the guild (only a bank alt's
-- go out, as the guild bank), and kept apart from what the site reads.
local function recordMine(withBank)
  local db = initDB()
  if type(db.personal) ~= "table" then db.personal = {} end
  local me = readName()
  if me == "" then return nil end
  local p = type(db.personal[me]) == "table" and db.personal[me] or {}
  db.personal[me] = p
  local _, class = try(UnitClass, "player")
  p.class = str(class) ~= "" and class or p.class
  local bags = bagTab("Bags", bagIds())
  p.bags, p.bagsAt = bags.items, time()
  if withBank then
    p.bank, p.bankAt = bagTab("Bank", bankIds()).items, time()
  end
  return p
end

local function recordAltBank(withBank)
  pcall(function()
    recordMine(withBank)
    if not isBankAlt() then
      if onDataChanged then onDataChanged("bags") end -- the tabs that count yours redraw; nothing is shared
      return
    end
    local db = initDB()
    local me = readName()
    local tabs = { bagTab("Bags", bagIds()) }
    if withBank then
      tabs[2] = bagTab("Bank", bankIds())
    elseif type(db.bank) == "table" and db.bank.source == "alt" and db.bank.by == me and type(db.bank.tabs) == "table" then
      for _, t in ipairs(db.bank.tabs) do
        if t.name == "Bank" then tabs[2] = t end
      end
    end
    local bank = { source = "alt", updated = time(), by = me, tabs = tabs }
    local money = try(GetMoney)
    if type(money) == "number" then bank.money = money end
    db.bank = keepPrevious(bank, db.bank)
    if onDataChanged then onDataChanged("bank") end
  end)
end

-- ------------------------------------------------------------------ raids --

local MAX_RAIDS = 60
local SNAPSHOT_SECONDS = 600
local curRaid = nil
local lastBoss = ""
local lastBossAt = 0
local tickerStarted = false

local function raidInstanceName()
  local name, instanceType = try(GetInstanceInfo)
  if instanceType == "raid" and type(name) == "string" and name ~= "" then
    if try(IsInRaid) then return name end
  end
  return nil
end

local function readRoster()
  local names, seen = {}, {}
  local n = num(try(GetNumGroupMembers), 0)
  if not n or n <= 0 then n = num(try(GetNumRaidMembers), 0) end
  for i = 1, n do
    local name = stripRealm(str((try(GetRaidRosterInfo, i))))
    if name ~= "" and not seen[name] then
      seen[name] = true
      names[#names + 1] = name
    end
  end
  return names
end

local function mergeNames(into, names)
  local seen = {}
  for _, n in ipairs(into) do seen[n] = true end
  for _, n in ipairs(names) do
    if not seen[n] then
      seen[n] = true
      into[#into + 1] = n
    end
  end
end

-- Finds or starts the record for this raid today. Returns it, or nil when not in a raid instance.
local function ensureRaid()
  local zone = raidInstanceName()
  if not zone then
    curRaid = nil
    return nil
  end
  local now = time()
  local key = zone .. " " .. date("%Y-%m-%d", now)
  if curRaid and curRaid.key == key then return curRaid end
  local db = initDB()
  if type(db.raids) ~= "table" then db.raids = {} end
  curRaid = nil
  for i = #db.raids, math.max(1, #db.raids - 5), -1 do
    if db.raids[i].key == key then curRaid = db.raids[i] break end
  end
  if not curRaid then
    curRaid = { key = key, zone = zone, started = now, ended = now, by = readName(),
      attendees = {}, bosses = {}, loot = {} }
    db.raids[#db.raids + 1] = curRaid
    while #db.raids > MAX_RAIDS do table.remove(db.raids, 1) end
    lastBoss = ""
  end
  return curRaid
end

-- Snapshots the roster into the raid; returns the roster (or nil).
local function snapshotRaid()
  local raid = ensureRaid()
  if not raid then return nil end
  local names = readRoster()
  if #names == 0 then return nil end
  mergeNames(raid.attendees, names)
  raid.ended = time()
  return names
end

local function recordBossKill(bossName)
  pcall(function()
    local raid = ensureRaid()
    if not raid then return end
    bossName = str(bossName)
    local now = time()
    if bossName == lastBoss and now - lastBossAt < 60 then return end -- ENCOUNTER_END and BOSS_KILL both fired
    local names = snapshotRaid() or {}
    raid.bosses[#raid.bosses + 1] = { name = bossName, killed = now, attendees = names }
    lastBoss, lastBossAt = bossName, now
  end)
end

local function startTicker()
  if tickerStarted then return end
  if not (C_Timer and type(C_Timer.NewTicker) == "function") then return end
  tickerStarted = true
  try(C_Timer.NewTicker, SNAPSHOT_SECONDS, function() pcall(snapshotRaid) end)
end

-- ------------------------------------------------------------------- loot --

-- A client format string ("%s receives loot: %s.") as an anchored Lua pattern, so it works in any language.
local function formatToPattern(fmt)
  if type(fmt) ~= "string" or fmt == "" then return nil end
  local p = fmt:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
  p = p:gsub("%%%%%d%%%$s", "(.+)"):gsub("%%%%s", "(.+)")
  p = p:gsub("%%%%%d%%%$d", "(%%d+)"):gsub("%%%%d", "(%%d+)")
  return "^" .. p .. "$"
end

-- Order matters: the "multiple" forms must be tried before the single ones.
local LOOT_FORMS = {
  { global = "LOOT_ITEM_SELF_MULTIPLE", self = true, multi = true },
  { global = "LOOT_ITEM_SELF", self = true },
  { global = "LOOT_ITEM_MULTIPLE", multi = true },
  { global = "LOOT_ITEM" },
}
local lootPatterns = nil

local function getLootPatterns()
  if lootPatterns then return lootPatterns end
  lootPatterns = {}
  for _, f in ipairs(LOOT_FORMS) do
    local p = formatToPattern(_G and _G[f.global])
    if p then lootPatterns[#lootPatterns + 1] = { pattern = p, self = f.self, multi = f.multi } end
  end
  return lootPatterns
end

local function recordLoot(msg)
  pcall(function()
    msg = str(msg)
    if msg == "" then return end
    local raid = ensureRaid()
    if not raid then return end
    for _, f in ipairs(getLootPatterns()) do
      local a, b, c = msg:match(f.pattern)
      if a then
        local who, link
        if f.self then
          who, link = readName(), a
        else
          who, link = stripRealm(a), b
        end
        local id, name, quality = parseLink(link)
        if id and quality >= num(initDB().lootQuality, 4) then
          raid.loot[#raid.loot + 1] = { id = id, name = name, quality = quality, to = who,
            at = time(), boss = lastBoss }
        end
        return
      end
    end
  end)
end

-- ---------------------------------------------------------------- sharing --
-- Guildmates' addons share crafting (each account its own characters in this guild) and the bank
-- over guild addon messages, in the format in Sync.lua. Every payload carries an `updated` stamp and
-- receivers keep only the newest, in FantasyForceDB.shared. Sent on login (after a random 5-20 s, only
-- what changed since it was last sent), 10 s after a change, and in answer to a request, which goes
-- out when a window opens and none went out in the last hour. Anyone may answer for a character or
-- bank alt that's offline (a relay): relays wait longer, and an answer is dropped when someone else
-- starts sending the same or newer data first, so a request gets each thing about once.

local share = {
  PREFIX = "FantasyForce",
  SEND_TICK = 0.25,   -- at most one message every 0.25 s ...
  SEND_BURST = 8,     -- ... while the server's allowance lasts (10 per prefix at once,
  SEND_REFILL = 1.05, -- and one more each second), so a long queue drains at about 1 a second
  CHANGE_DELAY = 10,
  REQUEST_EVERY = 3600,
  CRAFTER_MAX_AGE = 60 * 86400,

  -- sync queue, rate limiter, and shared lists:
  queue = {},        -- jobs: { kind, subject, updated, body, notBefore, answer, done, msgs, i }
  tokens = 8, tokensAt = 0, holdUntil = 0, pumping = false,
  assembler = Sync and Sync.newAssembler() or nil,
  changeGen = 0, registered = false, loginDone = false, timers = {},
  -- Lists shared like the kill-on-sight marks (toxic marks, below; tithes, in Tithe.lua), by payload kind:
  -- { field (their stamps' name in a request), stamps () -> { [id] = updated }, answer (stamps the asker holds),
  --   arrived (payload, sender), prune () }. A request carries each one's stamps; the answer sends what's newer.
  lists = {},
}
local refreshWindows -- set in the windows section
local alts = { index = nil } -- mains and alts: the index is rebuilt when what it's made of changes
-- craft requests (Q payloads; the Crafting tab's Requests list and the badges are in the windows section)
local asks = { REQ = "@requests", LINE_WINDOW = 180 }

local function clock()
  local t = try(GetTime)
  if type(t) == "number" then return t end
  return time()
end

-- Runs fn after sec seconds (C_Timer, or an OnUpdate fallback). fn never throws out.
local function after(sec, fn)
  local function run() pcall(fn) end
  if C_Timer and type(C_Timer.After) == "function" and pcall(C_Timer.After, sec, run) then return end
  if not share.timerFrame then
    share.timerFrame = try(CreateFrame, "Frame")
    if not share.timerFrame then return end
    share.timerFrame:SetScript("OnUpdate", function()
      local now, list = clock(), share.timers
      for i = #list, 1, -1 do
        if list[i].at <= now then
          local t = table.remove(list, i)
          pcall(t.fn)
        end
      end
    end)
  end
  share.timers[#share.timers + 1] = { at = clock() + sec, fn = run }
end

-- A function that runs fn now, or once gap seconds have passed since it last ran: the calls in between fold into
-- that one run. For what the game can say many times a second in a raid.
function share.throttled(gap, fn)
  local last, queued = -1e9, false
  local function run()
    last, queued = clock(), false
    pcall(fn)
  end
  return function()
    if queued then return end
    local wait = last + gap - clock()
    if wait <= 0 then return run() end
    queued = true
    after(wait, run)
  end
end

local function rand(lo, hi)
  local r = try(math.random)
  if type(r) ~= "number" then r = 0.5 end
  return lo + (hi - lo) * r
end

local function myGuild()
  if not try(IsInGuild) then return "" end
  return str((try(GetGuildInfo, "player")))
end

function share.sendFn()
  return (C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage
end

function share.registerPrefix()
  if share.registered then return end
  local reg = (C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix) or RegisterAddonMessagePrefix
  if type(reg) == "function" and pcall(reg, share.PREFIX) then share.registered = true end
end

function share.canShare()
  return Sync ~= nil and type(share.sendFn()) == "function" and try(IsInGuild) and true or false
end

function share.sendResult(name, default)
  local E = Enum and Enum.SendAddonMessageResult
  local v = type(E) == "table" and E[name]
  if type(v) == "number" then return v end
  return default
end

-- "sent", "wait" (throttled or locked down: try again soon) or "drop".
function share.sendOne(msg)
  local send = share.sendFn()
  if type(send) ~= "function" then return "drop" end
  local ok, a, b = pcall(send, share.PREFIX, msg, "GUILD")
  if not ok then return "drop" end
  local res = b -- before 11.0 the result came second
  if res == nil then res = a end
  if res == nil or res == true or res == 0 then return "sent" end
  if res == false or res == share.sendResult("AddonMessageThrottle", 3) or res == share.sendResult("ChannelThrottle", 8)
    or res == share.sendResult("AddOnMessageLockdown", 11) then
    return "wait"
  end
  return "drop"
end

-- share.pump defined below

function share.schedulePump()
  if share.pumping then return end
  share.pumping = true
  after(share.SEND_TICK, share.pump)
end

-- Queues a payload. answer: sent in answer to a request, so dropped if someone else sends it first.
-- done runs once its last message is sent.
local function enqueue(kind, subject, updated, body, delay, answer, done)
  local q = share.queue
  for i = #q, 1, -1 do
    local j = q[i]
    if j.kind == kind and j.subject == subject then
      if j.updated >= updated then
        if j.updated == updated and not answer then
          -- a push for what's already queued as an answer: it's a push now (never dropped) and
          -- still records that it went out
          j.answer = false
          j.done = j.done or done
        end
        return
      end
      if not j.msgs then table.remove(q, i) end -- an older version not started yet
    end
  end
  q[#q + 1] = { kind = kind, subject = subject, updated = updated, body = body,
    notBefore = clock() + (delay or 0), answer = answer, done = done }
  share.schedulePump()
end

-- Takes a queued payload back while none of it has gone out. True when it did.
local function unqueue(kind, subject, updated)
  local q = share.queue
  for i = #q, 1, -1 do
    local j = q[i]
    if j.kind == kind and j.subject == subject and j.updated == updated and (j.i or 1) == 1 then
      table.remove(q, i)
      return true
    end
  end
  return false
end

function share.pump()
  share.pumping = false
  local q = share.queue
  if #q == 0 then return end
  if not share.canShare() then
    share.queue = {}
    return
  end
  if not names.known() then -- our full name isn't known yet: hold everything (names.onKnown starts again)
    share.pumping = true
    after(5, share.pump)
    return
  end
  local now = clock()
  share.tokens = math.min(share.SEND_BURST, share.tokens + (now - share.tokensAt) / share.SEND_REFILL)
  share.tokensAt = now
  local i = 1
  while now >= share.holdUntil and share.tokens >= 1 and i <= #q do
    local job = q[i]
    if job.notBefore > now then
      i = i + 1
    else
      job.msgs = job.msgs or Sync.chunk(job.kind, job.subject, job.updated, job.body) or {}
      job.i = job.i or 1
      local msg = job.msgs[job.i]
      local result = msg and share.sendOne(msg) or "drop"
      if result == "sent" then
        share.tokens = share.tokens - 1
        job.i = job.i + 1
        if job.i > #job.msgs then
          table.remove(q, i)
          if job.done then pcall(job.done) end
        end
        break -- one message a tick
      elseif result == "wait" then
        job.waits = (job.waits or 0) + 1
        if job.waits > 20 then table.remove(q, i) end
        share.holdUntil = now + 3
      else
        table.remove(q, i)
      end
    end
  end
  if #q > 0 then share.schedulePump() end
end

local function syncState()
  local db = initDB()
  if type(db.sync) ~= "table" then db.sync = {} end
  if type(db.sync.own) ~= "table" then db.sync.own = {} end
  return db.sync
end

-- This account's characters in this guild that have crafting, with the version last shared:
-- { [name] = { crafter = ..., version = { updated, sig, by, sent } } }. A new version is stamped
-- when a character's crafting differs from what was last shared.
local function ownCrafters()
  local out = {}
  local guild = myGuild()
  if guild == "" or not Sync then return out end
  local db, st = initDB(), syncState()
  for name, rec in pairs(db.characters) do
    if type(rec) == "table" and rec.guild == guild then
      local c = Sync.crafterFromCharacter(rec)
      if c then
        local sig = Sync.encodeCrafter(c)
        local v = st.own[name]
        if type(v) ~= "table" or v.sig ~= sig then
          local stamp = time()
          if type(v) == "table" and num(v.updated, 0) >= stamp then stamp = v.updated + 1 end
          v = { updated = stamp, sig = sig, by = readName() }
          st.own[name] = v
        end
        c.by = v.by
        out[name] = { crafter = c, version = v }
      end
    end
  end
  return out
end

-- This account's bank record (a bank alt's, or a guild bank it opened) when it's this guild's.
local function ownBank()
  local db = initDB()
  local b = db.bank
  if not Sync or type(b) ~= "table" or type(b.tabs) ~= "table" then return nil end
  local guild = myGuild()
  local rec = db.characters[str(b.by)]
  if guild == "" or type(rec) ~= "table" or rec.guild ~= guild then return nil end
  return b, Sync.encodeBank(b)
end

-- This account's random id, made once: the subject of its A payloads, so a new main replaces the old.
local function accountId()
  local st = syncState()
  if type(st.accountId) ~= "string" or st.accountId == "" then
    st.accountId = Sync.b36(time()) .. Sync.b36(floor(rand(0, 1) * 2000000000))
  end
  return st.accountId
end

-- This account's characters in this guild and its main, with the version last shared (stamped anew
-- when they change: a level, a profession, a new main).
local function ownAccount()
  local guild = myGuild()
  if guild == "" or not Sync then return nil end
  local db, st = initDB(), syncState()
  local a = Sync.accountFromCharacters(db.characters, guild, type(db.mains) == "table" and db.mains[guild] or nil)
  if not a then return nil end
  local sig = Sync.encodeAccount(a)
  local v = st.ownAccount
  if type(v) ~= "table" or v.sig ~= sig then
    local stamp = time()
    if type(v) == "table" and num(v.updated, 0) >= stamp then stamp = v.updated + 1 end
    v = { updated = stamp, sig = sig }
    st.ownAccount = v
  end
  return a, v, sig
end

-- Craft requests: a guildmate asks for a recipe; the crafters who can make it see it, one takes it ("I'll
-- make it"), the asker marks it done or cancels it. Kept in FantasyForceDB.requests (everyone's, so anyone
-- online can pass them on to a crafter who was offline), rules in Sync.lua.

-- A recipe's key, the same in the Crafting tab, the requests and the saved file.
function asks.keyOf(prof, r)
  return prof .. "#" .. (r.id and ("s" .. r.id) or r.item and ("i" .. r.item) or ("n" .. str(r.name):lower()))
end

function asks.mine(r)
  return type(r) == "table" and initDB().characters[r.asker] ~= nil
end

-- The recipe keys this account's characters in this guild can make.
function asks.keys()
  local keys, guild = {}, myGuild()
  if not Sync or guild == "" then return keys end
  for _, rec in pairs(initDB().characters) do
    local c = type(rec) == "table" and rec.guild == guild and Sync.crafterFromCharacter(rec)
    for prof, p in pairs(c and c.professions or {}) do
      for _, r in ipairs(p.recipes or {}) do keys[asks.keyOf(prof, r)] = true end
    end
  end
  return keys
end

-- True when this account hid request id (stamped with its created time so a newer request resurfaces).
function asks.isHidden(id, r)
  if not id then return false end
  local db = initDB()
  local h = type(db.hiddenRequests) == "table" and db.hiddenRequests or nil
  if not h or h[id] == nil then return false end
  if r == nil then r = type(db.requests) == "table" and db.requests[id] or nil end
  if type(r) ~= "table" or r.created == nil then return false end
  return h[id] == r.created
end

-- forYou, others, taken, mine and hidden (Sync.craftRequestView) for this account.
-- Hidden requests are omitted from forYou/others/taken/mine unless includeHidden is true;
-- v.hidden always holds the hidden requests that would otherwise appear.
function asks.view(includeHidden)
  local db = initDB()
  if not Sync then return { forYou = {}, others = {}, taken = {}, mine = {}, hidden = {} } end
  local names = {}
  for name in pairs(db.characters) do names[name] = true end
  local v = Sync.craftRequestView(db.requests, time(), names, asks.keys())
  local hidden = {}
  for _, g in ipairs({ "forYou", "others", "taken", "mine" }) do
    local src = v[g] or {}
    local kept = includeHidden and src or {}
    for _, x in ipairs(src) do
      if asks.isHidden(x.id, x.r) then
        hidden[#hidden + 1] = { id = x.id, r = x.r, group = g }
      elseif not includeHidden then
        kept[#kept + 1] = x
      end
    end
    if not includeHidden then v[g] = kept end
  end
  table.sort(hidden, function(a, b)
    if a.r.created ~= b.r.created then return a.r.created > b.r.created end
    return a.id < b.id
  end)
  v.hidden = hidden
  return v
end

-- How many active/visible requests are currently hidden on this account.
function asks.hiddenCount()
  return #(asks.view().hidden or {})
end

function asks.changed()
  if refreshWindows then refreshWindows("requests") end
  if asks.badges then pcall(asks.badges) end
  if asks.redrawCrafts then pcall(asks.redrawCrafts) end
  for _, f in ipairs(asks.toastsShown or {}) do pcall(asks.toastThank, f) end
end

-- Hides a request locally on this account (stamped with r.created so a newer request resurfaces).
-- Works on any non-mine active request and on completed/thanked own requests.
function asks.hide(id)
  local db = initDB()
  local r = id and type(db.requests) == "table" and db.requests[id] or nil
  if not Sync or type(r) ~= "table" or r.created == nil then return false end
  local now = time()
  local active = Sync.requestActive(r, now)
  local made = r.state == "done" and asks.mine(r) and (num(r.created, 0) + Sync.REQUEST_MAX_AGE > now)
  if not active and not made then return false end
  if asks.mine(r) and r.state ~= "done" then return false end
  if type(db.hiddenRequests) ~= "table" then db.hiddenRequests = {} end
  db.hiddenRequests[id] = r.created
  if asks.unseen then asks.unseen[id] = nil end
  if asks.alerts then
    for i = #asks.alerts, 1, -1 do
      if asks.alerts[i] and asks.alerts[i].id == id then table.remove(asks.alerts, i) end
    end
  end
  if asks.toastQueue then
    for i = #asks.toastQueue, 1, -1 do
      if asks.toastQueue[i] and asks.toastQueue[i].id == id then table.remove(asks.toastQueue, i) end
    end
  end
  if asks.toastFrames and asks.dropToast then
    for i = 1, num(asks.TOAST_MAX, 3) do
      local f = asks.toastFrames[i]
      if f and f.alert and f.alert.id == id then pcall(asks.dropToast, f, false) end
    end
  end
  asks.changed()
  return true
end

-- Restores a locally hidden request to this account's Requests view.
function asks.unhide(id)
  if not id then return false end
  local db = initDB()
  if type(db.hiddenRequests) ~= "table" or db.hiddenRequests[id] == nil then return false end
  db.hiddenRequests[id] = nil
  asks.changed()
  return true
end

-- Declines an open direct request addressed to one of this account's characters:
-- clears r.to so other guild crafters can take it, pushes the update, and hides it locally.
function asks.decline(id)
  local db = initDB()
  local r = id and type(db.requests) == "table" and db.requests[id] or nil
  if not Sync or not Sync.requestActive(r, time()) then return false end
  if asks.mine(r) or r.state ~= "open" or not r.to or not db.characters[r.to] then return false end
  r.to = nil
  asks.push(id, r)
  asks.hide(id)
  local what = (asks.nameOf and asks.nameOf(r)) or str(r.name)
  if what == "" then what = str(r.key) end
  print_("Declined " .. str(r.asker) .. "'s request for " .. what .. " - opened it to the rest of the guild.")
  return true
end

-- Releases a request claimed by one of this account's characters back to open for the guild.
function asks.unclaim(id)
  local db = initDB()
  local r = id and type(db.requests) == "table" and db.requests[id] or nil
  if not Sync or not Sync.requestActive(r, time()) then return false end
  if asks.mine(r) or r.state ~= "claimed" or not r.claimer or not db.characters[r.claimer] then return false end
  r.state = "open"
  r.claimer = nil
  asks.push(id, r)
  asks.changed()
  return true
end

-- Keeps a request as it is now (new, or in a new state) and sends it to the guild.
function asks.push(id, r)
  local db = initDB()
  local old, stamp = db.requests[id], time()
  if type(old) == "table" and num(old.created, 0) == num(r.created, 0) and num(old.updated, 0) >= stamp then stamp = old.updated + 1 end
  r.updated = stamp
  db.requests[id] = r
  enqueue("Q", id, stamp, Sync.encodeCraftRequest(id, r), 0, false)
  asks.changed()
end

-- This character asks for a recipe entry (the Crafting tab's: key, prof, id, item, name). False when it
-- already has an open request for it.
function asks.create(e, qty, mats, note, to)
  if not Sync or type(e) ~= "table" or not e.key then return false end
  local me, now = readName(), time()
  local id = Sync.craftRequestId(me, e.key)
  if Sync.requestActive(initDB().requests[id], now) then return false end
  local rec = initDB().characters[me]
  asks.push(id, { asker = me, class = type(rec) == "table" and str(rec.class) or "", prof = e.prof, key = e.key,
    spell = e.id, item = e.item, name = not (e.id or e.item) and e.name or nil,
    qty = math.max(1, math.min(Sync.QTY_MAX, floor(num(qty, 1)))), mats = mats and true or false,
    note = Sync.cleanNote(note), state = "open", created = now, to = (type(to) == "string" and to ~= "") and to or nil })
  return true, id
end

-- The wizard's Send: asks for it, or changes this character's open request for it (how many, mats, note, who).
function asks.request(e, qty, mats, note, to)
  if not Sync or type(e) ~= "table" or not e.key then return false end
  local id = Sync.craftRequestId(readName(), e.key)
  local r = initDB().requests[id]
  if Sync.requestActive(r, time()) and asks.mine(r) then
    r.qty = math.max(1, math.min(Sync.QTY_MAX, floor(num(qty, 1))))
    r.mats, r.note = mats and true or false, Sync.cleanNote(note)
    r.to = (type(to) == "string" and to ~= "") and to or nil
    asks.push(id, r)
    return true, id, true
  end
  return asks.create(e, qty, mats, note, to)
end

-- The asker's "Ask anyone": a request made to one crafter goes to everyone who can make it.
function asks.askAnyone(id)
  local r = initDB().requests[id]
  if not Sync or not Sync.requestActive(r, time()) or not asks.mine(r) or not r.to then return false end
  r.to = nil
  asks.push(id, r)
  return true
end

-- "claimed" (by this character, someone else's open request), "done" or "cancelled" (this account's own), or
-- "done" by the crafter who took it (made it).
function asks.set(id, state)
  local r = initDB().requests[id]
  if not Sync or not Sync.requestActive(r, time()) then return false end
  local maker = state == "done" and r.state == "claimed" and r.claimer and initDB().characters[r.claimer] ~= nil
  if state == "claimed" then
    if r.state ~= "open" or asks.mine(r) then return false end
    r.claimer = readName()
  elseif not maker and (state ~= "done" and state ~= "cancelled" or not asks.mine(r)) then
    return false
  end
  r.state = state
  asks.push(id, r)
  -- the asker got what someone made: Force Favors for the crafter (Favors.lua)
  if state == "done" and not maker and asks.onDone then pcall(asks.onDone, id, r) end
  return true
end

-- A request arrived (or changed): the alerts (request alerts, below) say what's new for this account.
function asks.arrived(id, r)
  -- someone else's "done" on a request this account asked for is its crafter's Made it: Thank is offered
  if r.state == "done" and r.claimer and asks.mine(r) then r.made = true end
  if asks.alert then pcall(asks.alert, id, r) end
  asks.changed()
end

-- One line in the first minutes after login when there's something new for this account to make:
-- "2 craft requests: /ff crafts" (which then opens on them). Each request is told about once.
function asks.tellNew()
  if share.askLineSaid or not share.loginAt or time() - share.loginAt > asks.LINE_WINDOW then return end
  local st = syncState()
  if type(st.requestsTold) ~= "table" then st.requestsTold = {} end
  local n = 0
  for _, x in ipairs(asks.view().forYou) do
    if st.requestsTold[x.id] ~= x.r.created then
      st.requestsTold[x.id] = x.r.created
      n = n + 1
    end
  end
  if n == 0 then return end
  share.askLineSaid = true
  local db = initDB()
  if type(db.windows) ~= "table" then db.windows = {} end
  db.windows.craftProf = asks.REQ
  asks.pointed = true
  print_(n .. (n == 1 and " craft request" or " craft requests") .. ": /ff crafts")
end

-- Requests 7 days old go, and what was told or hidden about them.
function asks.prune()
  if not Sync then return end
  local db, st = initDB(), syncState()
  Sync.pruneCraftRequests(db.requests, time())
  for _, k in ipairs({ "requestsTold", "claimsTold" }) do
    for id in pairs(type(st[k]) == "table" and st[k] or {}) do
      if not db.requests[id] then st[k][id] = nil end
    end
  end
  if type(db.hiddenRequests) == "table" then
    for id, created in pairs(db.hiddenRequests) do
      local r = db.requests[id]
      if type(r) ~= "table" or r.created ~= created then db.hiddenRequests[id] = nil end
    end
  end
end

-- Kill on sight: guildmates mark enemy players (K payloads, rules in Sync.lua), kept in FantasyForceDB.kos by
-- lower-case name, everyone's, so anyone online passes them on to whoever logs in later. Anyone in the guild
-- may mark or clear. What shows them (the target frame's badge, nameplates, tooltips, the Marked tab, the
-- attacked-by notice) is in the kill-on-sight section further down.
local kos = { attackers = {}, seen = {}, told = {}, offered = {} }

function kos.marks() return initDB().kos end

function kos.index()
  if not kos.idx then
    kos.idx = Sync and Sync.kosIndex(kos.marks()) or { byKey = {}, byGuid = {}, byFirst = {}, count = 0 }
  end
  return kos.idx
end

function kos.find(name, class, guid)
  if not Sync then return nil end
  return Sync.findKos(kos.index(), name, class, guid)
end

-- later: the badges wait for the gathered redraw (marks arriving from the guild, many at once).
function kos.changed(later)
  kos.idx = nil
  if later then kos.stale = true elseif kos.refresh then pcall(kos.refresh) end
  if refreshWindows then refreshWindows("marks") end
end

-- Keeps a mark as it is now (new, changed or cleared) and sends it to the guild.
function kos.push(k)
  local marks, key = kos.marks(), Sync.kosKey(k.name)
  local old, stamp = marks[key], time()
  if type(old) == "table" and num(old.updated, 0) >= stamp then stamp = old.updated + 1 end
  k.updated, k.from, k.heard = stamp, nil, nil
  marks[key] = k
  enqueue("K", k.name, stamp, Sync.encodeKos(k), 0, false)
  kos.changed()
end

kos.DETAILS = { "class", "race", "level", "guild", "guid" }

-- Marks a player. info = { name, class, race, level, guild, guid }: what the game says of them (a name alone when
-- typed); an attacker's info also carries kills, the times they killed you before they were marked, which go on
-- the mark (once). reason nil keeps the one it had. Returns the mark and true when it's new (false: it was marked
-- already, and only the reason or details changed); nil when there's no name.
function kos.mark(info, reason)
  if not Sync or type(info) ~= "table" then return nil end
  local name = Sync.cleanKosName(info.name)
  if name == "" then return nil end
  local old = kos.marks()[Sync.kosKey(name)]
  local active = type(old) == "table" and old.state == "kos"
  local k = { name = active and old.name or name, state = "kos", by = active and old.by or readName(),
    added = active and old.added or time(),
    reason = reason ~= nil and Sync.cleanNote(reason) or (active and str(old.reason)) or "" }
  -- what the game says now, else what was known (a typed name keeps the details of the player seen before)
  for _, f in ipairs(kos.DETAILS) do
    if info[f] ~= nil then k[f] = info[f] elseif type(old) == "table" then k[f] = old[f] end
  end
  -- the kills it had (a clear keeps them), and yours from before it was marked
  local kills = Sync.cleanKills(type(old) == "table" and old.kills)
  local mine = num(info.kills, 0)
  if mine > 0 then
    local me = Sync.cleanKosName(readName())
    kills[me] = (kills[me] or 0) + mine
    info.kills = nil
  end
  k.kills = next(kills) and kills or nil
  kos.push(k)
  return k, not active
end

-- A marked player killed you: one more on the mark's count, sent to the guild.
function kos.tally(k)
  local me = Sync.cleanKosName(readName())
  if me == "" then return end
  local copy = {}
  for f, v in pairs(k) do copy[f] = v end
  copy.kills = Sync.cleanKills(k.kills)
  copy.kills[me] = (copy.kills[me] or 0) + 1
  local was = Sync.killCount(k)
  kos.push(copy)
  kos.dreadNotice(copy, was)
end

-- Clears a mark (by name, any case). Returns the cleared mark, or nil when that player isn't marked.
function kos.clear(name)
  if not Sync then return nil end
  local old = kos.marks()[Sync.kosKey(name)]
  if type(old) ~= "table" or old.state ~= "kos" then return nil end
  local k = {}
  for f, v in pairs(old) do k[f] = v end
  k.state, k.by = "cleared", readName() -- a clear says who cleared it
  kos.push(k)
  return k
end

-- A mark (or clear) arrived from the guild.
function kos.arrived(p, who)
  local k = Sync.decodeKos(p.subject, p.updated, p.body)
  if not k or (k.state ~= "kos" and k.state ~= "cleared") then return end
  local key = Sync.kosKey(k.name)
  local old = kos.marks()[key]
  local was = type(old) == "table" and Sync.killCount(old) or nil
  local stored, how = Sync.storeKos(kos.marks(), k, time(), who)
  if not stored then return end
  kos.changed(true)
  if how ~= "kills" and kos.announce then pcall(kos.announce, k) end
  if was and kos.dreadNotice then pcall(kos.dreadNotice, kos.marks()[key], was) end
end

function kos.prune()
  if Sync then Sync.pruneKos(kos.marks(), time()) end
  kos.idx = nil
end

-- Toxic and GOATED: two more lists beside kill on sight, each its own (FantasyForceDB.toxic and .goated) and shared
-- like the kill-on-sight marks (X and G payloads: the same body with state t or g; rules in Sync.lua), so a player
-- can be on several. Toxic: players who are rude, ninja looters, scammers. GOATED: quality players the guild has met.
-- Both of either faction, anyone outside the guild. What shows them is in their sections after kill on sight's.
-- A list's name is its marks' state, their FantasyForceDB field and their stamps' name in a request.
function kos.sideList(name, kind)
  local list = { told = {} }

  function list.marks() return initDB()[name] end

  function list.index()
    if not list.idx then
      list.idx = Sync and Sync.kosIndex(list.marks(), name) or { byKey = {}, byGuid = {}, byFirst = {}, count = 0 }
    end
    return list.idx
  end

  function list.find(who, class, guid)
    if not Sync then return nil end
    return Sync.findKos(list.index(), who, class, guid)
  end

  function list.changed(later)
    list.idx = nil
    if list.forget then list.forget() end
    if later then kos.stale = true elseif kos.refresh then pcall(kos.refresh) end
    if refreshWindows then refreshWindows("marks") end
  end

  -- Keeps a mark as it is now (new, changed or cleared) and sends it to the guild.
  function list.push(k)
    local marks, key = list.marks(), Sync.kosKey(k.name)
    local old, stamp = marks[key], time()
    if type(old) == "table" and num(old.updated, 0) >= stamp then stamp = old.updated + 1 end
    k.updated, k.from, k.heard, k.kills = stamp, nil, nil, nil
    marks[key] = k
    enqueue(kind, k.name, stamp, Sync.encodeKos(k), 0, false)
    list.changed()
  end

  -- Marks a player, as kos.mark does: info = { name, class, race, level, guild, guid }, reason nil keeps the one it
  -- had. Returns the mark and true when it's new; nil when there's no name.
  function list.mark(info, reason)
    if not Sync or type(info) ~= "table" then return nil end
    local clean = Sync.cleanKosName(info.name)
    if clean == "" then return nil end
    local old = list.marks()[Sync.kosKey(clean)]
    local active = type(old) == "table" and old.state == name
    local k = { name = active and old.name or clean, state = name, by = active and old.by or readName(),
      added = active and old.added or time(),
      reason = reason ~= nil and Sync.cleanNote(reason) or (active and str(old.reason)) or "" }
    for _, f in ipairs(kos.DETAILS) do
      if info[f] ~= nil then k[f] = info[f] elseif type(old) == "table" then k[f] = old[f] end
    end
    list.push(k)
    return k, not active
  end

  -- Clears a mark (by name, any case). Returns the cleared mark, or nil when that player isn't marked.
  function list.clear(who)
    if not Sync then return nil end
    local old = list.marks()[Sync.kosKey(who)]
    if type(old) ~= "table" or old.state ~= name then return nil end
    local k = {}
    for f, v in pairs(old) do k[f] = v end
    k.state, k.by = "cleared", readName()
    if list.plateFlash then list.plateFlash[Sync.kosKey(k.name)] = nil end
    list.push(k)
    return k
  end

  -- A mark (or clear) arrived from the guild.
  function list.arrived(p, from)
    local k = Sync.decodeKos(p.subject, p.updated, p.body)
    if not k or (k.state ~= name and k.state ~= "cleared") then return end
    k.kills = nil
    if Sync.storeKos(list.marks(), k, time(), from) then
      list.changed(true)
      if list.announce then pcall(list.announce, k) end
    end
  end

  share.lists[kind] = {
    field = name,
    stamps = function()
      local out = {}
      for key, k in pairs(list.marks()) do
        if type(k) == "table" then out[key] = num(k.updated, 0) end
      end
      return out
    end,
    -- whoever marked it answers first
    answer = function(have)
      local own = initDB().characters
      for key, k in pairs(list.marks()) do
        if type(k) == "table" and num(k.updated, 0) > num(have[key], 0) then
          enqueue(kind, k.name, k.updated, Sync.encodeKos(k), own[str(k.by)] and rand(1, 3) or rand(4, 12), true)
        end
      end
    end,
    arrived = function(p, from) list.arrived(p, from) end,
    prune = function()
      if Sync then Sync.pruneKos(list.marks(), time(), name) end
      list.idx = nil
      if list.forget then list.forget() end
      if list.pruned then list.pruned() end
    end,
  }
  return list
end

local toxic = kos.sideList("toxic", "X")
toxic.seen, toxic.inGroup = {}, {}
local goat = kos.sideList("goated", "G")

-- Sends what changed since it was last sent.
local function shareOwn()
  if not share.canShare() then return end
  local st = syncState()
  for name, mine in pairs(ownCrafters()) do
    local v = mine.version
    if v.sent ~= v.updated then
      enqueue("C", name, v.updated, Sync.encodeCrafter(mine.crafter), 0, false, function() v.sent = v.updated end)
    end
  end
  local b, body = ownBank()
  if b and st.bankSent ~= body then
    enqueue("B", str(b.by), num(b.updated, time()), body, 0, false, function() st.bankSent = body end)
  end
  local a, v, abody = ownAccount()
  if a and v.sent ~= v.updated then
    enqueue("A", accountId(), v.updated, abody, 0, false, function() v.sent = v.updated end)
  end
end

-- Our full name became known after something was recorded or queued under the first name alone: the records
-- have moved (names.migrate); what was queued carrying the old name goes, and ours is shared again.
names.onKnown = function()
  local keep = {}
  for _, j in ipairs(share.queue) do
    if j.kind == "R" and not j.msgs then keep[#keep + 1] = j end
  end
  share.queue = keep
  alts.index = nil
  after(1, function() pcall(shareOwn) end)
end
names.afterMigrate = function()
  alts.index = nil
  if refreshWindows then pcall(refreshWindows) end
end

local function answerRequest(req, asker)
  if not share.canShare() then return end
  local db = initDB()
  local mine = ownCrafters()
  for name, m in pairs(mine) do
    if m.version.updated > num(req.crafters[name], 0) then
      enqueue("C", name, m.version.updated, Sync.encodeCrafter(m.crafter), rand(1, 3), true)
    end
  end
  for name, c in pairs(db.shared.crafters) do
    if not mine[name] and name ~= asker and type(c) == "table" and num(c.updated, 0) > num(req.crafters[name], 0) then
      enqueue("C", name, c.updated, Sync.encodeCrafter(c), rand(4, 12), true)
    end
  end
  local b, body = ownBank()
  local sb = db.shared.bank
  if type(sb) ~= "table" or type(sb.tabs) ~= "table" then sb = nil end
  if b and num(b.updated, 0) > num(req.bank, 0) and (not sb or num(b.updated, 0) >= num(sb.updated, 0)) then
    enqueue("B", str(b.by), b.updated, body, rand(1, 3), true)
  elseif sb and num(sb.updated, 0) > num(req.bank, 0) then
    enqueue("B", str(sb.by), sb.updated, Sync.encodeBank(sb), rand(4, 12), true)
  end
  local stamps = req.accounts or {}
  local a, v, abody = ownAccount()
  local me = accountId()
  if a and v.updated > num(stamps[me], 0) then enqueue("A", me, v.updated, abody, rand(1, 3), true) end
  for id, acct in pairs(db.shared.accounts) do
    if id ~= me and type(acct) == "table" and num(acct.updated, 0) > num(stamps[id], 0) then
      enqueue("A", id, acct.updated, Sync.encodeAccount(acct), rand(4, 12), true)
    end
  end
  -- craft requests (only to an addon that knows them): the asker's own account answers first
  if req.requests then
    local now = time()
    for id, r in pairs(db.requests) do
      if type(r) == "table" and num(r.created, 0) + Sync.REQUEST_MAX_AGE > now and num(r.updated, 0) > num(req.requests[id], 0) then
        enqueue("Q", id, r.updated, Sync.encodeCraftRequest(id, r), asks.mine(r) and rand(1, 3) or rand(4, 12), true)
      end
    end
  end
  -- kill-on-sight marks (only to an addon that knows them): whoever marked it answers first
  if req.kos then
    local own = initDB().characters
    for key, k in pairs(kos.marks()) do
      if type(k) == "table" and num(k.updated, 0) > num(req.kos[key], 0) then
        enqueue("K", k.name, k.updated, Sync.encodeKos(k), own[str(k.by)] and rand(1, 3) or rand(4, 12), true)
      end
    end
  end
  -- the other shared lists, each only to an addon that knows it
  for _, l in pairs(share.lists) do
    if req[l.field] then pcall(l.answer, req[l.field]) end
  end
end

-- The stamps of a shared list (share.lists) by kind, for a request; nil when it isn't loaded.
local function listStamps(kind)
  local l = share.lists[kind]
  if not l then return nil end
  local ok, stamps = pcall(l.stamps)
  return ok and stamps or {}
end

-- Asks the guild for anything newer than what this client holds.
local function sendRequest()
  if not share.canShare() then return end
  local db, st = initDB(), syncState()
  local stamps = {}
  for name, c in pairs(db.shared.crafters) do
    if type(c) == "table" then stamps[name] = num(c.updated, 0) end
  end
  for name, m in pairs(ownCrafters()) do stamps[name] = m.version.updated end
  local bankStamp = type(db.shared.bank) == "table" and num(db.shared.bank.updated, 0) or 0
  local b = ownBank()
  if b and num(b.updated, 0) > bankStamp then bankStamp = num(b.updated, 0) end
  local accounts = {}
  for id, acct in pairs(db.shared.accounts) do
    if type(acct) == "table" then accounts[id] = num(acct.updated, 0) end
  end
  local _, v = ownAccount()
  if v then accounts[accountId()] = v.updated end
  local requests = {}
  for id, r in pairs(db.requests) do
    if type(r) == "table" then requests[id] = num(r.updated, 0) end
  end
  local marks = {}
  for key, k in pairs(kos.marks()) do
    if type(k) == "table" then marks[key] = num(k.updated, 0) end
  end
  st.lastRequest = time()
  enqueue("R", readName(), time(), Sync.encodeRequest(bankStamp, stamps, accounts, requests, marks, listStamps("X"),
    listStamps("T"), listStamps("G"), listStamps("F")), 0, false)
end

-- A window opened: ask at most once an hour (every 5 minutes while there's nothing to show).
local function maybeRequest(haveNothing)
  local since = time() - num(syncState().lastRequest, 0)
  if since > share.REQUEST_EVERY or (haveNothing and since > 300) then sendRequest() end
end

-- Now by the game's server, where the client tells it (a player's own clock can be weeks out), else by this PC.
function share.now()
  local t = num(try(GetServerTime), 0)
  return t > 0 and t or time()
end
-- Whether a payload is dated further ahead than a clock may be out: kept, it would beat every real change till then.
function share.fromFuture(updated) return num(updated, 0) > share.now() + Sync.MAX_AHEAD end

local function onPayload(p, who)
  local db = initDB()
  if p.kind ~= "R" then
    if share.fromFuture(p.updated) then return end
    syncState().lastHeard = time()
  end
  if p.kind == "C" then
    if db.characters[p.subject] then return end -- this account's own: ours is the source
    local c = Sync.decodeCrafter(p.body)
    if c and Sync.storeCrafter(db.shared.crafters, p.subject, p.updated, c, who, time()) and refreshWindows then
      refreshWindows("recipes")
    end
  elseif p.kind == "B" then
    if db.characters[p.subject] then return end
    local b = Sync.decodeBank(p.body)
    local stored = b and Sync.storeBank(db.shared.bank, p.subject, p.updated, b, who)
    if stored then
      db.shared.bank = keepPrevious(stored, db.shared.bank)
      if refreshWindows then refreshWindows("bank") end
    end
  elseif p.kind == "A" then
    if p.subject == accountId() then return end
    local a = Sync.decodeAccount(p.body)
    if a and Sync.storeAccount(db.shared.accounts, p.subject, p.updated, a, who, time()) then
      alts.index = nil
      if refreshWindows then refreshWindows("accounts") end
    end
  elseif p.kind == "Q" then
    local r = Sync.decodeCraftRequest(p.subject, p.updated, p.body)
    if r and Sync.storeCraftRequest(db.requests, p.subject, r, time(), who) then asks.arrived(p.subject, r) end
  elseif p.kind == "K" then
    kos.arrived(p, who)
  elseif p.kind == "R" then
    local req = Sync.decodeRequest(p.body)
    if req then answerRequest(req, p.subject) end
  elseif share.lists[p.kind] then
    pcall(share.lists[p.kind].arrived, p, who)
  end
end

-- Someone else is sending a payload: an answer of ours for the same (or older) data is dropped if
-- it hasn't started. If both started, the sender whose name sorts first carries on and the other
-- stops, so receivers get one whole copy.
function share.dropAnswers(h, who)
  local q, me = share.queue, readName()
  for i = #q, 1, -1 do
    local job = q[i]
    if job.answer and job.kind == h.kind and job.subject == h.subject and job.updated <= h.updated
      and (not job.msgs or job.updated < h.updated or who < me) then
      table.remove(q, i)
    end
  end
end

function share.onAddonMessage(prefix, text, channel, sender)
  if prefix ~= share.PREFIX or channel ~= "GUILD" or not Sync then return end
  local who = stripRealm(sender)
  if who == "" or who == readName() then return end
  local p, h = Sync.assemble(share.assembler, sender, text, clock())
  if h then share.dropAnswers(h, who) end
  if p then onPayload(p, who) end
end

-- kind: nil (anything), "bank" (the guild bank or bank alt), or "bags" (your own bags: nothing of the guild's).
onDataChanged = function(kind)
  if kind == "bags" then
    if refreshWindows then refreshWindows(kind) end
    return
  end
  if kind ~= "bank" then alts.index = nil end
  share.changeGen = share.changeGen + 1
  local gen = share.changeGen
  after(share.CHANGE_DELAY, function()
    if gen == share.changeGen and loggedIn then shareOwn() end
  end)
  if refreshWindows then refreshWindows(kind) end
end

function share.onLogin()
  share.registerPrefix()
  if share.loginDone then return end
  share.loginDone = true
  share.loginAt = time()
  initDB().look = nil -- the looks that could be switched while the window's was being picked
  after(rand(5, 20), function()
    if Sync then
      Sync.prune(initDB().shared.crafters, time(), share.CRAFTER_MAX_AGE)
      Sync.prune(initDB().shared.accounts, time(), share.CRAFTER_MAX_AGE)
    end
    asks.prune()
    kos.prune()
    for _, l in pairs(share.lists) do if l.prune then pcall(l.prune) end end
    alts.index = nil
    shareOwn()
    asks.changed()
    asks.tellNew()
  end)
  -- mains and alts are wanted without opening a window; asked once a guild logging in together has
  -- pushed what it has, so answers only fill real gaps
  after(rand(40, 70), function() maybeRequest(false) end)
end

share.registerPrefix()

-- ---------------------------------------------------------- mains and alts --
-- Each account shares its characters in the guild and which is its main (A payloads above). Guild
-- chat shows a speaker's main in front of what they say on an alt: "(Morwen) hi". Only what this
-- client shows changes; the message itself is never touched. Unit tooltips say "Alt of Morwen" or
-- "Alts: ...", and the professions. FantasyForceDB.mainOf (every known character to its main) is
-- kept for the website.

-- { [characterName] = { main, account, alts, char } }: guildmates' accounts plus this one.
local function mainIndex()
  if alts.index then return alts.index end
  local db = initDB()
  local accounts = {}
  for id, a in pairs(db.shared.accounts) do accounts[id] = a end
  local own = ownAccount()
  if own then accounts[accountId()] = { updated = math.huge, main = own.main, chars = own.chars } end
  local index = Sync and Sync.mainIndex(accounts) or {}
  local mainOf = {}
  for name, e in pairs(index) do mainOf[name] = e.main end
  db.mainOf = mainOf
  alts.index = index
  return index
end

-- A chat message filter: (Main) in front of a line said on an alt.
local function guildChatFilter(_, _, msg, author, ...)
  if initDB().tags == false then return false end
  local ok, tagged = pcall(function()
    local name = stripRealm(author)
    local e = mainIndex()[name]
    if e and e.main ~= name and e.main ~= "" then return "(" .. e.main .. ") " .. msg end
  end)
  if ok and tagged then return false, tagged, author, ... end
  return false
end

local function registerChatFilters()
  local add = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
  if type(add) ~= "function" then return end
  pcall(add, "CHAT_MSG_GUILD", guildChatFilter)
  pcall(add, "CHAT_MSG_OFFICER", guildChatFilter)
  -- a whisper from a toxic player wears the toxic badge in front (toxic.whispered warns too)
  pcall(add, "CHAT_MSG_WHISPER", function(_, _, msg, author, ...)
    local ok, k = pcall(toxic.find, stripRealm(str(author)))
    if ok and k and toxic.ICON_TEXT then return false, toxic.ICON_TEXT .. " " .. msg, author, ... end
    return false
  end)
end

local function profText(c)
  local parts = {}
  for _, p in ipairs(type(c) == "table" and c.profs or {}) do parts[#parts + 1] = p.name .. " " .. num(p.skill, 0) end
  return table.concat(parts, ", ")
end

-- Adds the main or alts and the professions to a guild member's unit tooltip.
local function unitTooltip(tt)
  pcall(function()
    local _, unit = tt:GetUnit()
    if not unit or not try(UnitIsPlayer, unit) then return end
    local name = stripRealm(str((try(UnitName, unit))))
    if try(UnitIsUnit, unit, "player") then name = readName() end
    if name ~= "" and not mainIndex()[name] then name = names.fullOf(name) end -- Forever: maybe the first name alone
    local e = name ~= "" and mainIndex()[name]
    if not e then return end
    if e.main ~= name then
      local r, g, b = gameColor("NORMAL")
      tt:AddLine("Alt of " .. e.main, r, g, b)
    elseif #e.alts > 0 then
      local list = {}
      for _, c in ipairs(e.alts) do list[#list + 1] = c.name .. " (" .. num(c.level, 0) .. ")" end
      local r, g, b = gameColor("NORMAL")
      tt:AddLine("Alts: " .. table.concat(list, ", "), r, g, b, true)
    end
    local profs = profText(e.char)
    if profs ~= "" then
      local r, g, b = gameColor("HIGHLIGHT")
      tt:AddLine(profs, r, g, b, true)
    end
    -- their Force Favors title (Favors.lua)
    local title = ns.favors and ns.favors.titleOf and try(ns.favors.titleOf, name)
    if title then
      local r, g, b = gameColor("NORMAL")
      tt:AddLine(title, r, g, b)
    end
    tt:Show()
  end)
end

local function hookTooltips()
  local T = TooltipDataProcessor
  local unitType = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit
  -- the kill-on-sight line (kos.tooltip, in the kill-on-sight section) goes first, then mains and alts
  local function both(tt)
    if kos.tooltip then pcall(kos.tooltip, tt) end
    if toxic.tooltip then pcall(toxic.tooltip, tt) end
    if goat.tooltip then pcall(goat.tooltip, tt) end
    unitTooltip(tt)
  end
  if T and type(T.AddTooltipPostCall) == "function" and unitType ~= nil then
    local function post(tt) if tt == GameTooltip then both(tt) end end
    if pcall(T.AddTooltipPostCall, unitType, post) then return end
  end
  if GameTooltip and GameTooltip.HookScript then pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetUnit", both) end
end

registerChatFilters()
hookTooltips()

-- ----------------------------------------------------------------- windows --
-- Two movable windows, openable anywhere: /ff bank (the guild bank) and /ff crafts (who can make
-- what). Both are built by ui.make: a title, a search box, a row of filter buttons, a scrolling list
-- and a footer line. Item and spell names the game hasn't loaded yet fill in when they arrive.

local ROW_H = 20
local QUESTION_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local ONLINE_ICON = "|TInterface\\FriendsFrame\\StatusIcon-Online:12:12|t"
local ui = { windows = {}, onlineAt = 0, redrawQueued = false }

-- The easing curves every animation here shares (the craft pop-ups; FavorsFx.lua's receive moment, whose mock named
-- them): t's progress through [a, b], and eases of u in 0..1.
ui.curves = {}
do
  local C = ui.curves
  local cos, pi = math.cos, math.pi
  function C.clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end
  function C.seg(t, a, b) return C.clamp01((t - a) / (b - a)) end
  function C.lerp(a, b, t) return a + (b - a) * t end
  function C.smooth(a, b, x) local u = C.clamp01((x - a) / (b - a)) return u * u * (3 - 2 * u) end
  function C.outBack(u, k) k = k or 1.70158; u = u - 1; return 1 + (k + 1) * u * u * u + k * u * u end
  function C.outCubic(u) return 1 - (1 - u) ^ 3 end
  function C.inCubic(u) return u * u * u end
  function C.inOutSine(u) return 0.5 - 0.5 * cos(pi * u) end
end

-- A game sound by its SOUNDKIT name (the next name, then an id, when this client's SOUNDKIT lacks it), on the
-- effects channel. Only the game's own sounds: nothing to license. Shared with FavorsFx.lua.
function ui.gameSound(name, orName, id)
  local kits = type(SOUNDKIT) == "table" and SOUNDKIT or {}
  local kit = kits[name] or (orName and kits[orName]) or id
  if kit then try(PlaySound, kit, "SFX") end
  return kit
end

-- The game's alert glow (UI-Achievement-Alert-Glow, the piece of it its toasts use), additive, round host: the craft
-- pop-ups' and Tithes to send's. Starts dark; ui.glowAt says how bright.
ui.ALERT_GLOW = "Interface\\AchievementFrame\\UI-Achievement-Alert-Glow"
function ui.alertGlow(host, w, h)
  local g = host:CreateTexture(nil, "OVERLAY")
  g:SetTexture(ui.ALERT_GLOW)
  try(g.SetBlendMode, g, "ADD")
  g:SetTexCoord(0, 0.78125, 0, 0.66796875)
  g:SetSize(w, h)
  g:SetPoint("CENTER", host, "CENTER", 0, 0)
  try(g.SetAlpha, g, 0)
  return g
end

-- How bright that glow is t seconds after it came: in over 0.2 s (as the game's alerts), settling over half a
-- second to soft (0: gone), then breathing by breathe once every period seconds.
function ui.glowAt(t, soft, breathe, period)
  local C = ui.curves
  if t < 0.2 then return C.seg(t, 0, 0.2) end
  if t < 0.7 then return C.lerp(1, soft, C.smooth(0.2, 0.7, t)) end
  return soft + (breathe or 0) * math.sin((t - 0.7) * 2 * math.pi / (period or 2.4))
end

local H = {}

function H.itemInfo(id)
  return try((C_Item and C_Item.GetItemInfo) or GetItemInfo, id)
end

function H.itemName(id)
  local n = try(C_Item and C_Item.GetItemNameByID, id)
  if type(n) ~= "string" or n == "" then n = H.itemInfo(id) end
  if type(n) == "string" and n ~= "" then return n end
  try(C_Item and C_Item.RequestLoadItemDataByID, id)
  return nil
end

function H.itemIcon(id)
  local icon = try(C_Item and C_Item.GetItemIconByID, id) or try(GetItemIcon, id)
  if not icon then
    local _, _, _, _, i = try((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, id)
    icon = i
  end
  return icon
end

function H.itemQualityColor(id)
  local q = try(C_Item and C_Item.GetItemQualityByID, id)
  if type(q) ~= "number" then
    local _, _, iq = H.itemInfo(id)
    q = iq
  end
  local c = type(q) == "number" and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
  if type(c) == "table" and c.r then return ui.legible(c.r, c.g, c.b) end
  return 1, 1, 1
end

function H.itemLink(id)
  local _, link = H.itemInfo(id)
  if type(link) == "string" then return link end
end

function H.spellName(id)
  local n = try(C_Spell and C_Spell.GetSpellName, id)
  if type(n) ~= "string" then
    local info = try(C_Spell and C_Spell.GetSpellInfo, id)
    if type(info) == "table" then n = info.name end
  end
  if type(n) ~= "string" then n = try(GetSpellInfo, id) end
  if type(n) == "string" and n ~= "" then return n end
  try(C_Spell and C_Spell.RequestLoadSpellData, id)
  return nil
end

function H.spellIcon(id)
  local icon = try(C_Spell and C_Spell.GetSpellTexture, id)
  if not icon then
    local info = try(C_Spell and C_Spell.GetSpellInfo, id)
    if type(info) == "table" then icon = info.iconID end
  end
  if not icon then icon = try(GetSpellTexture, id) end
  if not icon then
    local _, _, i = try(GetSpellInfo, id)
    icon = i
  end
  return icon
end

function H.spellLink(id)
  local link = try(C_Spell and C_Spell.GetSpellLink, id) or try(GetSpellLink, id)
  if type(link) == "string" then return link end
end

-- Whispers and links go to the addon's own chat line (AccentChat.lua), never into the game's chat box:
-- an addon writing to the game's chat box can get the game's own chat blocked and blamed on it.
function H.chatLine(chatType, target, text)
  local A = type(ns) == "table" and ns.AccentChat
  if A and A.openLine then pcall(A.openLine, chatType, target, text) end
end

-- A shift-clicked item's link: into Chase Loot's Add box while the player is typing there, else on our chat line.
function H.linkInChat(link)
  local CL = type(ns) == "table" and ns.RpChaseLoot
  if CL and CL.takeLink and CL.takeLink(link) then return end
  local A = type(ns) == "table" and ns.AccentChat
  if type(link) == "string" and A and A.insertLink then pcall(A.insertLink, link) end
end

-- A whisper to name on the addon's chat line, text (a message, links in it) already written for the player to
-- edit before Enter.
function H.whisper(name, text)
  if type(name) == "string" and name ~= "" then H.chatLine("WHISPER", name, text or "") end
end

-- An item as it goes in a written message: its link, else its name in brackets.
function ui.itemText(id, name)
  return (id and H.itemLink(id)) or ("[" .. str(name or (id and H.itemName(id)) or "?") .. "]")
end

function H.shiftDown()
  return try(IsShiftKeyDown) and true or false
end

function H.hideTooltip()
  if GameTooltip then try(GameTooltip.Hide, GameTooltip) end
end

-- Who in the guild is online now, read from the guild roster (looked at most every 15 s).
function H.onlineNames()
  local now = time()
  if ui.online and now - ui.onlineAt < 15 then return ui.online end
  local set = {}
  for i = 1, num(try(GetNumGuildMembers), 0) do
    local name, _, _, _, _, _, _, _, online = try(GetGuildRosterInfo, i)
    if online and type(name) == "string" then set[stripRealm(name)] = true end
  end
  set[readName()] = true
  ui.online, ui.onlineAt = set, now
  return set
end

function H.classHex(class)
  local c = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class]) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
  if type(c) ~= "table" or not c.r then return gameColor("HIGHLIGHT", true) end
  return string.format("|cff%02x%02x%02x", floor(c.r * 255), floor(c.g * 255), floor(c.b * 255))
end

function H.ago(t)
  t = num(t, 0)
  if t <= 0 then return "never" end
  local s = time() - t
  if s < 120 then return "just now" end
  if s < 7200 then return floor(s / 60) .. " min ago" end
  if s < 172800 then return floor(s / 3600) .. " h ago" end
  return floor(s / 86400) .. " days ago"
end

function H.moneyText(m)
  m = floor(num(m, 0))
  local s = try(GetCoinTextureString, m)
  if type(s) == "string" and s ~= "" then return s end
  return floor(m / 10000) .. "g " .. (floor(m / 100) % 100) .. "s " .. (m % 100) .. "c"
end

function H.setColor(tex, r, g, b, a)
  if not tex then return end
  local aa = a == nil and 1 or a
  if tex._ffColR == r and tex._ffColG == g and tex._ffColB == b and tex._ffColA == aa and not tex._ffColGrad then
    return
  end
  tex._ffColR, tex._ffColG, tex._ffColB, tex._ffColA, tex._ffColGrad = r, g, b, aa, false
  if tex.SetColorTexture then tex:SetColorTexture(r, g, b, a) else tex:SetTexture(r, g, b, a) end
end

local function newFrame(kind, name, parent, template)
  local ok, f = pcall(CreateFrame, kind, name, parent, template)
  if ok and f then return f end
  return nil
end

-- ------------------------------------------------------------ the look: Ink --
-- Every part of the window is a framed panel, and its colour says what it's for: charcoal is where you choose (the
-- left lists, the Guild's and Marked's toolbars, Options), nearly black is a list to read (striped, the picked row
-- lit), and warm brown is the answer (the detail card, the Website's steps, the forms and the confirm box).
-- The panels are solid: the game's marble is nearly black (about 13 of 255), and anything see-through over it sinks
-- back into one dark surface. Only our own frames, flat and faded colour and one stock texture (the sort arrow):
-- nothing of the game's is touched, so the controller client stays clean.
do
local GOLD, BRONZE = { 1, 0.82, 0 }, { 0.62, 0.5, 0.26 }
local function rgba(c, a) return { c[1], c[2], c[3], a } end
-- A colour from its hex ("1a2029"), solid or at alpha a.
local function shade(h, a)
  return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, a or 1 }
end
-- c fading into `to`: down, or across (left to right).
local function fade(c, to, across)
  c.to, c.across = to, across
  return c
end
local card = shade("2c2116")
ui.LOOK = {
  side = { fill = shade("1e2126"), edge = rgba(BRONZE, 0.6) },
  list = { fill = shade("060608"), edge = rgba(BRONZE, 0.6) },
  -- the card, and the band behind its title
  detail = { fill = fade(card, shade("1e160e")), edge = rgba(BRONZE, 0.95),
    band = fade(shade("543d1b"), shade("382914")), bandRule = rgba(BRONZE, 0.95) },
  headerBand = shade("060608"), headerRule = rgba(BRONZE, 0.6),
  stripe = shade("17181c"),
  pick = fade(shade("6c4f15"), shade("2e2209"), true), pickBar = rgba(GOLD, 1),
  pickLine = fade(rgba(GOLD, 0.6), rgba(GOLD, 0.12), true),
  hover = { 1, 1, 1, 0.1 }, -- under the mouse: a plain lighter fill, stronger than the stripe
  -- a heading's band is an amber glow that fades out to the right, so five of them don't weigh the card down
  heading = { band = fade({ 1, 0.66, 0.2, 0.2 }, { 1, 0.66, 0.2, 0 }, true) },
  sideHeading = { rule = rgba(BRONZE, 0.45) }, -- a left list's group names
  group = { rule = rgba(BRONZE, 0.5) }, -- a list's categories
  divider = rgba(BRONZE, 0.45), -- between a toolbar's groups, and a panel's rows
  popupEdge = shade("c8a866"), -- tints a popup's rounded edge, which the game draws light grey
  quiet = shade("a39d92"), -- labels, counts and notes: a warm grey that reads on every panel
  subtitle = shade("c9bda4"), -- the line under a card's title, on its lighter band
  footer = shade("d4ccbd"), -- the strip under the panels: facts, not headings
  icon = shade("d9c49a"), -- the Whisper bubbles, which the game draws pure white
  ground = card, -- the lightest panel: a colour that reads on it (ui.legible) reads on all of them
}
end

-- Paints a texture in one of the look's colours: flat, or fading into another (where this client can; else flat).
function ui.paint(tex, c)
  if not tex or not c then return end
  if c.to and type(CreateColor) == "function" and tex.SetGradient then
    local r1, g1, b1, a1 = c[1], c[2], c[3], c[4]
    local r2, g2, b2, a2 = c.to[1], c.to[2], c.to[3], c.to[4]
    local acr = c.across and true or false
    if tex._ffColGrad and tex._ffColR == r1 and tex._ffColG == g1 and tex._ffColB == b1 and tex._ffColA == a1
        and tex._ffG2R == r2 and tex._ffG2G == g2 and tex._ffG2B == b2 and tex._ffG2A == a2 and tex._ffGAcr == acr then
      return
    end
    local from, to = CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2)
    tex:SetTexture("Interface\\Buttons\\WHITE8X8")
    -- the game's run left to right, and bottom to top
    if acr and pcall(tex.SetGradient, tex, "HORIZONTAL", from, to) then
      tex._ffColGrad, tex._ffColR, tex._ffColG, tex._ffColB, tex._ffColA = true, r1, g1, b1, a1
      tex._ffG2R, tex._ffG2G, tex._ffG2B, tex._ffG2A, tex._ffGAcr = r2, g2, b2, a2, acr
      return
    end
    if not acr and pcall(tex.SetGradient, tex, "VERTICAL", to, from) then
      tex._ffColGrad, tex._ffColR, tex._ffColG, tex._ffColB, tex._ffColA = true, r1, g1, b1, a1
      tex._ffG2R, tex._ffG2G, tex._ffG2B, tex._ffG2A, tex._ffGAcr = r2, g2, b2, a2, acr
      return
    end
  end
  H.setColor(tex, c[1], c[2], c[3], c[4])
end

-- How light a colour is, 0 to 1, as contrast is measured.
function ui.light(r, g, b)
  local function part(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
  return 0.2126 * part(r) + 0.7152 * part(g) + 0.0722 * part(b)
end

-- A text colour lifted towards white until it reads on ground (a colour; nil: the lightest panel): 4.5 to 1, the usual
-- floor for small text. The game's rare blue and epic purple are too dark for a dark list.
function ui.legible(r, g, b, ground)
  ground = ground or ui.LOOK.ground
  local floorLight = (ui.light(ground[1], ground[2], ground[3]) + 0.05) * 4.5 - 0.05
  for _ = 1, 40 do
    if ui.light(r, g, b) >= floorLight then break end
    r, g, b = r + (1 - r) * 0.06, g + (1 - g) * 0.06, b + (1 - b) * 0.06
  end
  return r, g, b
end

-- A colour as the code that starts a run of text in it.
function ui.colorCode(r, g, b)
  return string.format("|cff%02x%02x%02x", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
end

-- A colour code lifted the same way, each worked out once a ground.
function ui.legibleCode(code, ground)
  ground = ground or ui.LOOK.ground
  ground.codes = ground.codes or {}
  local out = ground.codes[code]
  if not out then
    local function part(i) return (tonumber(code:sub(i, i + 1), 16) or 255) / 255 end
    out = ui.colorCode(ui.legible(part(5), part(7), part(9), ground))
    ground.codes[code] = out
  end
  return out
end

-- Text with colour codes in it, each lifted to read on ground.
function ui.legibleText(text, ground)
  return (str(text):gsub("|c%x%x%x%x%x%x%x%x", function(code) return ui.legibleCode(code, ground) end))
end

-- A class's colour code for a name in the window (the shaman's blue is as dark as rare items').
function ui.nameHex(class)
  return ui.legibleCode(H.classHex(class))
end

-- The colour of labels, counts and notes; as the code that starts a run of it, for text with more colours in it.
function ui.quiet(asCode)
  local q = ui.LOOK.quiet
  if asCode then return ui.colorCode(q[1], q[2], q[3]) end
  return q[1], q[2], q[3]
end

-- How wide a font string's text is on one line (measured unbounded), leaving it `width` wide.
function ui.fullWidth(fs, width)
  fs:SetWidth(0)
  local w = num(try(fs.GetStringWidth, fs), 0)
  fs:SetWidth(width)
  return w
end

-- A font string in one of the look's colours.
function ui.textIn(fs, c)
  fs:SetTextColor(c[1], c[2], c[3])
  return fs
end

-- A label, count or note: in the quiet colour, not the game's grey (too faint on the panels).
function ui.quietText(fs)
  return ui.textIn(fs, ui.LOOK.quiet)
end

-- A texture's corners at (l, t) and (r, b) from host's top left (b and t negative).
function ui.place(tex, host, l, t, r, b)
  tex:ClearAllPoints()
  tex:SetPoint("TOPLEFT", host, "TOPLEFT", l, t)
  tex:SetPoint("BOTTOMRIGHT", host, "TOPLEFT", r, b)
end

-- A colour fill there, on host's background layer.
function ui.fill(host, sub, c, l, t, r, b)
  local tex = host:CreateTexture(nil, "BACKGROUND", nil, sub)
  ui.paint(tex, c)
  ui.place(tex, host, l, t, r, b)
  return tex
end

-- An area of a page: its fill, then a 1 px edge round it. Returns its pieces for ui.placeArea.
function ui.area(host, spec, l, t, r, b)
  local e = spec.edge
  return {
    fill = ui.fill(host, -6, spec.fill, l, t, r, b),
    top = ui.fill(host, -4, e, l, t, r, t - 1),
    bottom = ui.fill(host, -4, e, l, b + 1, r, b),
    left = ui.fill(host, -4, e, l, t, l + 1, b),
    right = ui.fill(host, -4, e, r - 1, t, r, b),
  }
end

function ui.placeArea(a, host, l, t, r, b)
  if not a then return end
  ui.place(a.fill, host, l, t, r, b)
  ui.place(a.top, host, l, t, r, t - 1)
  ui.place(a.bottom, host, l, b + 1, r, b)
  ui.place(a.left, host, l, t, l + 1, b)
  ui.place(a.right, host, r - 1, t, r, b)
end

-- A frame of its own as a panel, whatever size it's given later: the fill and edge `inset` in from its sides (a
-- number, or { left, top, right, bottom }), and over them a title band `head` tall with its rule (nil: none). The band
-- is the card's. lift raises it all that many sublevels, over what the frame itself draws at the back (a portrait
-- window's stone). Returns { fill, edges = { top, bottom, left, right } }.
function ui.panel(f, spec, inset, head, lift)
  lift = lift or 0
  local function tex(sub, c, points)
    local t = f:CreateTexture(nil, "BACKGROUND", nil, sub + lift)
    ui.paint(t, c)
    for _, p in ipairs(points) do t:SetPoint(p[1], f, p[1], p[2], p[3]) end
    return t
  end
  local l, t, r, b = inset, inset, inset, inset
  if type(inset) == "table" then l, t, r, b = inset[1], inset[2], inset[3], inset[4] end
  local e = spec.edge
  local out = { fill = tex(-6, spec.fill, { { "TOPLEFT", l, -t }, { "BOTTOMRIGHT", -r, b } }), edges = {} }
  if e then
    out.edges[1] = tex(-4, e, { { "TOPLEFT", l, -t }, { "TOPRIGHT", -r, -t } })
    out.edges[2] = tex(-4, e, { { "BOTTOMLEFT", l, b }, { "BOTTOMRIGHT", -r, b } })
    out.edges[3] = tex(-4, e, { { "TOPLEFT", l, -t }, { "BOTTOMLEFT", l, b } })
    out.edges[4] = tex(-4, e, { { "TOPRIGHT", -r, -t }, { "BOTTOMRIGHT", -r, b } })
    out.edges[1]:SetHeight(1)
    out.edges[2]:SetHeight(1)
    out.edges[3]:SetWidth(1)
    out.edges[4]:SetWidth(1)
  end
  if head then
    local d, edge = ui.LOOK.detail, e and 1 or 0
    tex(-5, d.band, { { "TOPLEFT", l + edge, -t - edge }, { "TOPRIGHT", -r - edge, -t - edge } }):SetHeight(head)
    tex(-3, d.bandRule, { { "TOPLEFT", l + edge, -t - edge - head }, { "TOPRIGHT", -r - edge, -t - edge - head } }):SetHeight(1)
  end
  return out
end

-- The card, as a surface of its own inside a frame: Ink's warm brown with its bronze edge, solid, so it replaces
-- whatever is under it (a portrait window's marble inset, a dialog's marble). inset as ui.panel's. Tithes to send and
-- its picker both wear it, beside the game's Send Mail.
function ui.card(f, inset)
  return ui.panel(f, ui.LOOK.detail, inset, nil, 1)
end

-- A list tab's areas, drawn behind it: the left list (where it has one), the list under its search and column labels,
-- and the card (where it has one). The search and labels share one header band, as tall as the card's, so one line
-- runs across both. With no left list, the search and filters sit on a charcoal toolbar along the top of it.
function ui.makeAreas(w, host)
  local L = ui.LOOK
  local a = {}
  if w.masterKey then a.side = ui.area(host, L.side, 0, 0, 0, 0) end
  a.list = ui.area(host, L.list, 0, 0, 0, 0)
  if w.detail then
    a.detail = ui.area(host, L.detail, 0, 0, 0, 0)
    a.detailBand = ui.fill(host, -5, L.detail.band, 0, 0, 0, 0)
    a.detailRule = ui.fill(host, -4, L.detail.bandRule, 0, 0, 0, 0)
  end
  w.areas = a
  local h = { left = 0, right = 0, band = ui.fill(host, -5, L.headerBand, 0, 0, 0, 0),
    rule = ui.fill(host, -4, L.headerRule, 0, 0, 0, 0) }
  if not w.masterKey then
    h.toolbar = ui.fill(host, -5, L.side.fill, 0, 0, 0, 0)
    h.toolbarRule = ui.fill(host, -4, L.headerRule, 0, 0, 0, 0)
  end
  w.headerArea = h
  ui.layoutAreas(w)
end

-- Places a list tab's background areas for its current width and height (standalone or docked in the character panel).
function ui.layoutAreas(w)
  local a, host = w.areas, w.frame
  if not (a and host) then return end
  local bottom = -(w.height - 20) -- above the footer line
  local left = w.masterKey and w.left - 2 or 2
  local right = w.detail and w.width - w.rightInset + 20 or w.width - 2 -- the list, its scroll bar, a little room
  if a.side then ui.placeArea(a.side, host, 2, -2, w.left - 6, bottom) end
  ui.placeArea(a.list, host, left, -2, right, bottom)
  if a.detail and w.detail then
    local x = w.detail.x - 8
    ui.placeArea(a.detail, host, x, -2, w.width - 2, bottom)
    ui.place(a.detailBand, host, x + 1, -3, w.width - 3, -48)
    ui.place(a.detailRule, host, x + 1, -48, w.width - 3, -49)
  end
  if w.headerArea then
    w.headerArea.left, w.headerArea.right = left + 1, right - 1
    ui.placeHeader(w, w.headerShift or 0)
  end
end

-- The list's header band and toolbar where they belong, the toolbar `more` taller (the Guild's row of ranks).
function ui.placeHeader(w, more)
  w.headerShift = more
  local h = w.headerArea
  if not h then return end
  ui.place(h.band, w.frame, h.left, -3 - more, h.right, -48 - more)
  ui.place(h.rule, w.frame, h.left, -48 - more, h.right, -49 - more)
  if h.toolbar then
    ui.place(h.toolbar, w.frame, h.left, -3, h.right, -27 - more)
    ui.place(h.toolbarRule, w.frame, h.left, -27 - more, h.right, -28 - more)
  end
end

-- A thin upright line between a toolbar's groups of filters, at x.
function ui.toolbarDivider(host, x)
  return ui.fill(host, -3, ui.LOOK.divider, x, -7, x + 1, -23)
end

-- A heading's band or underline (a texture pair kept on its row, shown with it): the detail's headings, the left
-- list's group names and the middle list's category rows.
function ui.headingMarks(owner, spec)
  local m = {}
  if spec.band then
    m.band = owner:CreateTexture(nil, "BACKGROUND", nil, -3)
    ui.paint(m.band, spec.band)
  end
  if spec.rule then
    m.rule = owner:CreateTexture(nil, "BACKGROUND", nil, -3)
    ui.paint(m.rule, spec.rule)
  end
  return m
end

-- Puts a heading's marks under (l, t)-(r, t - h) of rel (r nil: to rel's right edge), or hides them.
function ui.placeHeadingMarks(m, rel, on, l, t, r, h)
  for _, tex in pairs(m) do
    if on then tex:Show() else tex:Hide() end
    tex:ClearAllPoints()
  end
  if not on then return end
  local function corner(tex, y)
    if r then tex:SetPoint("BOTTOMRIGHT", rel, "TOPLEFT", r, y) else tex:SetPoint("BOTTOMRIGHT", rel, "TOPRIGHT", 0, y) end
  end
  if m.band then
    m.band:SetPoint("TOPLEFT", rel, "TOPLEFT", l, t)
    corner(m.band, t - h)
  end
  if m.rule then
    m.rule:SetPoint("TOPLEFT", rel, "TOPLEFT", l, t - h + 1)
    corner(m.rule, t - h)
  end
end

-- A row's look: a stripe, the picked fill and its gold bar at the left edge (shown by ui.markRow).
function ui.lookRow(row)
  local L = ui.LOOK
  row.stripe = row:CreateTexture(nil, "BACKGROUND", nil, -7)
  row.stripe:SetAllPoints()
  ui.paint(row.stripe, L.stripe)
  row.stripe:Hide()
  row.pickFill = row:CreateTexture(nil, "BACKGROUND", nil, -6)
  row.pickFill:SetAllPoints()
  ui.paint(row.pickFill, L.pick)
  row.pickFill:Hide()
  row.pickBar = row:CreateTexture(nil, "BORDER")
  row.pickBar:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
  row.pickBar:SetPoint("BOTTOMRIGHT", row, "BOTTOMLEFT", 2, 0)
  ui.paint(row.pickBar, L.pickBar)
  row.pickBar:Hide()
  -- a thin gold line above and below it, fading out to the right: the picked row stands out on any fill
  row.pickLines = {}
  for i, edge in ipairs({ "TOP", "BOTTOM" }) do
    local line = row:CreateTexture(nil, "BORDER")
    line:SetPoint(edge .. "LEFT", row, edge .. "LEFT", 0, 0)
    line:SetPoint(edge .. "RIGHT", row, edge .. "RIGHT", 0, 0)
    line:SetHeight(1)
    ui.paint(line, L.pickLine)
    line:Hide()
    row.pickLines[i] = line
  end
  local hover = row:CreateTexture(nil, "HIGHLIGHT")
  hover:SetAllPoints()
  ui.paint(hover, L.hover)
  row.groupMarks = ui.headingMarks(row, L.group)
end

-- After a row is filled: its stripe, the picked fill (row.picked, set by its fill) and a category row's underline.
function ui.markRow(row, striped, heading)
  local picked = row.picked and not heading
  if striped and not picked and not heading then row.stripe:Show() else row.stripe:Hide() end
  for _, tex in ipairs({ row.pickFill, row.pickBar, row.pickLines[1], row.pickLines[2] }) do
    if picked then tex:Show() else tex:Hide() end
  end
  -- the picked fill is lighter than any panel: its text's colours lifted to read on it
  if picked then
    local ground = ui.LOOK.pick
    for _, fs in ipairs({ row.label, row.right }) do
      local r, g, b = fs:GetTextColor()
      fs:SetTextColor(ui.legible(r, g, b, ground))
      fs:SetText(ui.legibleText(fs:GetText(), ground))
    end
    -- and its cells in plain white, their own colour codes off (the detail beside it has the colours)
    for _, fs in pairs(row.cells or {}) do
      fs:SetText((str(fs:GetText()):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    end
  end
  ui.placeHeadingMarks(row.groupMarks, row, heading and true or false, 0, -1, nil, ROW_H - 2)
end

-- The game has Forever's controller interface (GamepadMode: its window focus, binding sets and navigation). That's
-- the game's own trusted code, and it must never run from inside ours: when it did (the game's menus with our lines
-- in them, the Escape list), it was left tainted and the game blocked the controller's actions until /reload
-- (the Director, 8 Dec: triangle on a selected player did nothing, and Invite in their menu said an addon stopped it).
function ui.padClient()
  return type(GamepadMode) == "table"
end

-- Shown, and its parents too.
function ui.visible(f)
  if type(f) ~= "table" then return false end
  if type(f.IsVisible) == "function" then return f:IsVisible() and true or false end
  return f:IsShown() and true or false
end

local function searchText(w)
  local t = w.search and try(w.search.GetText, w.search)
  return str(t):lower():gsub("^%s+", ""):gsub("%s+$", "")
end

-- Rows only (scrolling): what's in w.items from w.offset.
function ui.draw(w)
  for i = 1, w.visible do
    local row = w.rows[i] or ui.newRow(w, i)
    if row then
      local item = w.items[w.offset + i]
      -- a filler row is room for the line above it (bag slots are two rows tall), shown only under it
      if item and (item.filler or (item.slots and i == w.visible)) then item = nil end
      row.data = item
      if item then
        w.fill(w, row, item)
        ui.fitRow(w, row)
        ui.markRow(row, w.stripes[w.offset + i], item.header)
        row:Show()
      else
        row:Hide()
      end
    end
  end
  for i = w.visible + 1, #w.rows do w.rows[i]:Hide() end
end

function ui.scroll(w, offset)
  local maxOffset = math.max(0, #w.items - w.visible)
  offset = math.max(0, math.min(maxOffset, floor(offset)))
  if offset == w.offset then return end
  w.offset = offset
  if w.slider then w.slider:SetValue(offset) end
  ui.draw(w)
end

local function filterButton(w, i)
  local b = w.filterButtons[i]
  if b then return b end
  b = ui.stockButton(w.frame, 20)
  if not b then return nil end
  b:SetScript("OnClick", function(self)
    w.filter = self.value
    w.offset = 0
    pcall(ui.render, w)
  end)
  w.filterButtons[i] = b
  return b
end

-- Rebuilds what the window shows: filters, rows, footer.
function ui.render(w)
  if not (w.frame and ui.visible(w.frame)) then return end
  local data = w.build(w)
  local names, known = w.noFilters and {} or { "All" }, {}
  for _, n in ipairs(data.filters) do
    names[#names + 1] = n
    known[n] = true
  end
  if w.filter and not known[w.filter] then
    w.filter = nil
    data = w.build(w)
  end
  local x, y, maxX = 0, 0, w.width - 24
  for i, n in ipairs(names) do
    local b = filterButton(w, i)
    if b then
      b.value = i > 1 and n or nil
      b.text:SetText(n)
      local bw = num(try(b.text.GetStringWidth, b.text), 40) + 20
      if x > 0 and x + bw > maxX then x, y = 0, y + 22 end
      b:SetWidth(bw)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", w.frame, "TOPLEFT", 6 + x, w.filterTop - y)
      ui.styleChoice(b, b.value == w.filter)
      b:Show()
      x = x + bw + 4
    end
  end
  for i = #names + 1, #w.filterButtons do w.filterButtons[i]:Hide() end

  local listTop = w.noFilters and (w.filterTop + 2) or (w.filterTop - y - 26)
  w.list:ClearAllPoints()
  w.list:SetPoint("TOPLEFT", w.frame, "TOPLEFT", w.left or 6, listTop)
  w.list:SetPoint("BOTTOMRIGHT", w.frame, "BOTTOMRIGHT", -(w.rightInset or 24), 24)
  w.visible = math.max(1, floor((w.height + listTop - 24) / ROW_H))
  w.items = data.rows
  -- every other row striped, starting again under each category (bag slots need none)
  w.stripes = {}
  local n = 0
  for i, d in ipairs(w.items) do
    if d.header then n = 0 elseif not (d.slots or d.filler) then n = n + 1 w.stripes[i] = n % 2 == 0 end
  end
  local maxOffset = math.max(0, #w.items - w.visible)
  if w.offset > maxOffset then w.offset = maxOffset end
  -- after a re-sort (a new order, or item data arriving), the picked row stays in view
  if w.keepPick then
    w.keepPick = nil
    local want = w.master == asks.REQ and w.reqPick or w.pick
    for i, d in ipairs(w.items) do
      local here = d.key == want
      for _, s in ipairs(d.slots or {}) do if s.key == want then here = true end end
      if want ~= nil and here then
        if i <= w.offset then w.offset = i - 1 elseif i > w.offset + w.visible then w.offset = math.min(maxOffset, i - w.visible) end
        break
      end
    end
  end
  if w.slider then
    w.slider:SetMinMaxValues(0, maxOffset)
    w.slider:SetValue(w.offset)
    if maxOffset > 0 then w.slider:Show() else w.slider:Hide() end
  end
  ui.draw(w)
  w.footer:SetText(data.footer or "")
  if #w.items == 0 then
    w.empty:SetText(data.empty or "")
    w.empty:Show()
    if w.art then w.art:Show() end
  else
    w.empty:Hide()
    if w.art then w.art:Hide() end
  end
  if w.after then pcall(w.after, w, data) end
end

-- A row's name never runs under the text on its right: it gets the room left of that text (at most its column's
-- width), and the game ends it in "..." when it's longer. Text on the right too long to leave the name ROW_NAME_MIN
-- is cut the same way instead. A row with cells (ui.fillCells) keeps its name in the Name column.
local ROW_NAME_MIN = 110
function ui.fitRow(w, row)
  local label, right = row.label, row.right
  if not label or not right then return end
  local rowW = num(try(row.GetWidth, row), 0)
  if rowW <= 0 then return end
  try(right.SetWidth, right, 0) -- unbounded, to measure it whole
  local text = try(right.GetText, right)
  local rightW = (text and text ~= "") and num(try(right.GetStringWidth, right), 0) or 0
  local _, _, _, iconX = try(row.icon.GetPoint, row.icon, 1)
  local nameX = num(iconX, 2) + 16 + 6 -- the icon, then the gap before the name
  local room = rowW - 4 - nameX - (rightW > 0 and rightW + 10 or 0)
  if row.celled then room = math.min(room, ui.columns(w)[1][3] - 4 - nameX) end
  local least = math.min(w.nameWidth, ROW_NAME_MIN)
  if room < least then
    try(right.SetWidth, right, math.max(40, rowW - 4 - nameX - least - 10))
    try(right.SetWordWrap, right, false)
    room = least
  end
  label:SetWidth(math.max(20, math.min(w.nameWidth, floor(room))))
  try(label.SetWordWrap, label, false)
end

function ui.newRow(w, i)
  local row = newFrame("Button", nil, w.list)
  if not row then return nil end
  row:SetHeight(ROW_H)
  -- top corners only, so the height stays ROW_H whatever the game makes of an edge plus a centre anchor
  row:SetPoint("TOPLEFT", w.list, "TOPLEFT", 0, -(i - 1) * ROW_H)
  row:SetPoint("TOPRIGHT", w.list, "TOPRIGHT", 0, -(i - 1) * ROW_H)
  ui.lookRow(row)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(16, 16)
  row.icon:SetPoint("LEFT", row, "LEFT", 2, 0)
  row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.label:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
  row.label:SetWidth(w.nameWidth)
  row.label:SetJustifyH("LEFT")
  try(row.label.SetWordWrap, row.label, false)
  row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.right:SetPoint("RIGHT", row, "RIGHT", -4, 0)
  row.right:SetJustifyH("RIGHT")
  try(row.RegisterForClicks, row, "LeftButtonUp", w.rightClick and "RightButtonUp" or nil)
  row:SetScript("OnEnter", function(self) if self.data then pcall(w.enter, w, self, self.data) end end)
  row:SetScript("OnLeave", H.hideTooltip)
  row:SetScript("OnClick", function(self, button)
    if button == "RightButton" and not w.rightClick then return end
    if self.data then pcall(w.click, w, self.data, nil, button) end
  end)
  try(row.EnableMouseWheel, row, true)
  row:SetScript("OnMouseWheel", function(_, delta) ui.scroll(w, w.offset - delta * 3) end)
  if w.decorate then w.decorate(w, row) end
  w.rows[i] = row
  return row
end

-- A movable window with a title and a close button, its place remembered under key. Errors (a missing
-- template or method) are caught by the caller.
-- The portrait texture of a window made from the game's portrait templates, if it has one.
function ui.portraitOf(f)
  return (f.PortraitContainer and f.PortraitContainer.portrait) or f.portrait or try(f.GetPortrait, f)
end

-- Puts a picture in the template's portrait slot, through the template's own method when it has one, so the game
-- draws its gold ring around it. True when it's in.
function ui.setPortrait(f, path)
  if type(f.SetPortraitToAsset) == "function" and pcall(f.SetPortraitToAsset, f, path) then return true end
  if type(f.SetPortraitTextureRaw) == "function" and pcall(f.SetPortraitTextureRaw, f, path) then return true end
  local tex = ui.portraitOf(f)
  if not tex then return false end
  if type(SetPortraitToTexture) == "function" and pcall(SetPortraitToTexture, tex, path) then return true end
  return pcall(tex.SetTexture, tex, path) and true or false
end

-- The game's portrait window (ButtonFrameTemplate, else PortraitFrameTemplate): the gold-trimmed border and the
-- ringed portrait at its top-left, like the game's own windows. Nil when this client has neither.
function ui.portraitWindow(name)
  for i, tpl in ipairs({ "ButtonFrameTemplate", "PortraitFrameTemplate" }) do
    local f = newFrame("Frame", name .. (i == 1 and "" or "P"), UIParent, tpl)
    if f and ui.portraitOf(f) then
      try(ButtonFrameTemplate_HideButtonBar, f) -- no button bar along the bottom (ButtonFrameTemplate only)
      f.ffPortrait = true
      return f
    end
    if f then f:Hide() end
  end
  return nil
end

-- A window's place and size, kept under key (FantasyForceDB.windows[key]: point, relPoint, x, y, scale).
function ui.saveWindow(f, key)
  if f and f.ffDocked then return end
  local point, _, relPoint, x, y = f:GetPoint(1)
  local db = initDB()
  if type(db.windows) ~= "table" then db.windows = {} end
  local s = num(try(f.GetScale, f), 1)
  db.windows[key] = { point = point, relPoint = relPoint, x = x, y = y, scale = s ~= 1 and s or nil }
end

-- A notice moved by its title line: a handle over it, the only part of the notice besides its buttons that takes
-- the mouse (clicks elsewhere go through to the world). onStop keeps where it was dropped.
function ui.dragHandle(f, title, width, onStop)
  local h = newFrame("Frame", nil, f)
  if not h then return nil end
  f:SetMovable(true)
  try(f.SetDontSavePosition, f, true)
  h:SetSize(width, 18)
  h:SetPoint("TOPLEFT", title, "TOPLEFT", 0, 3)
  h:EnableMouse(true)
  h:RegisterForDrag("LeftButton")
  h:SetScript("OnDragStart", function() f:StartMoving() end)
  h:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    pcall(onStop)
  end)
  ui.tip(h, "Drag to move")
  return h
end

ui.SCALE_MIN, ui.SCALE_MAX = 0.6, 1.5
function ui.clampScale(s) return math.max(ui.SCALE_MIN, math.min(ui.SCALE_MAX, num(s, 1))) end

-- Scales f to s with its top left corner where it was, and keeps it under key.
function ui.setWindowScale(f, key, s)
  s = ui.clampScale(s)
  local old = num(try(f.GetScale, f), 1)
  local left, top = try(f.GetLeft, f), try(f.GetTop, f)
  try(f.SetScale, f, s)
  if left and top then
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * old / s, top * old / s)
  end
  ui.saveWindow(f, key)
end

-- The grip in a window's bottom right corner: drag it (left button) to scale the whole window (its top left stays
-- put); the cursor's distance from that corner, against where the drag began, sets the size. A double right-click
-- puts it back to 100%.
ui.DOUBLE_CLICK = 0.4 -- seconds between the two clicks of a double click
function ui.sizeGrip(f, key)
  local g = newFrame("Button", nil, f)
  if not g then return nil end
  g:SetSize(16, 16)
  g:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 4)
  try(g.SetFrameLevel, g, num(try(f.GetFrameLevel, f), 1) + 20)
  try(g.SetNormalTexture, g, "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  try(g.SetPushedTexture, g, "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  try(g.SetHighlightTexture, g, "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  local function cursor()
    local x, y = try(GetCursorPosition)
    local s = num(try(UIParent.GetEffectiveScale, UIParent), 1)
    return num(x, 0) / s, num(y, 0) / s
  end
  g:SetScript("OnMouseDown", function(_, button)
    if button == "RightButton" then return end
    local s = num(try(f.GetScale, f), 1)
    local left, top = try(f.GetLeft, f), try(f.GetTop, f)
    if not left or not top then return end
    local cx, cy = cursor()
    local reach = (cx - left * s) + (top * s - cy)
    if reach <= 0 then return end
    g.drag = { scale = s, left = left * s, top = top * s, reach = reach }
    H.hideTooltip()
  end)
  g:SetScript("OnUpdate", function()
    local d = g.drag
    if not d then return end
    local cx, cy = cursor()
    local s = ui.clampScale(d.scale * ((cx - d.left) + (d.top - cy)) / d.reach)
    if math.abs(s - num(try(f.GetScale, f), 1)) < 0.005 then return end
    try(f.SetScale, f, s)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", d.left / s, d.top / s)
  end)
  g:SetScript("OnMouseUp", function(_, button)
    if button == "RightButton" then
      local now = num(try(GetTime), 0)
      if g.rightAt and now - g.rightAt <= ui.DOUBLE_CLICK then
        g.rightAt = nil
        ui.setWindowScale(f, key, 1)
        H.hideTooltip()
      else
        g.rightAt = now
      end
      return
    end
    if not g.drag then return end
    g.drag = nil
    ui.saveWindow(f, key)
  end)
  ui.tip(g, "Resize window", function()
    return "Drag to scale the whole window. Double right-click, or /ff scale, resets it.\nCurrent size: "
      .. floor(num(try(f.GetScale, f), 1) * 100 + 0.5) .. "%"
  end)
  return g
end

ui.SHADOW_TEX = "Interface\\AddOns\\FantasyForce\\Media\\PanelShadow"

-- Silky 9-slice Gaussian drop-shadow backdrop behind any custom FantasyForce menu or popover.
-- Renders on a lightweight non-mouse child frame at frameLevel - 1 (BACKGROUND sublevel -8) so it
-- sits strictly behind frame art & backdrops at every aspect ratio, with zero taint. Idempotent.
function ui.addDropShadow(frame, opts)
  if not frame then return nil end
  if frame._ffShadow then
    if type(opts) == "table" and frame._ffShadow._apply then
      frame._ffShadow._apply(opts)
    end
    return frame._ffShadow
  end
  local sh = newFrame("Frame", nil, frame)
  if not sh then return nil end
  try(sh.EnableMouse, sh, false)
  local o = type(opts) == "table" and opts or {}
  local lvl = num(try(frame.GetFrameLevel, frame), 1)
  if o.level ~= nil then
    try(sh.SetFrameLevel, sh, math.max(0, num(o.level, 0)))
  else
    if lvl < 1 then
      try(frame.SetFrameLevel, frame, 1)
      lvl = 1
    end
    try(sh.SetFrameLevel, sh, math.max(0, lvl - 1))
  end

  local S, E = 36 / 128, 92 / 128
  local function slice(u0, u1, v0, v1)
    local t = sh:CreateTexture(nil, "BACKGROUND", nil, -8)
    t:SetTexture(ui.SHADOW_TEX)
    t:SetTexCoord(u0, u1, v0, v1)
    return t
  end

  local tl = slice(0, S, 0, S)
  local tr = slice(E, 1, 0, S)
  local bl = slice(0, S, E, 1)
  local br = slice(E, 1, E, 1)
  local t  = slice(S, E, 0, S)
  local b  = slice(S, E, E, 1)
  local l  = slice(0, S, S, E)
  local r  = slice(E, 1, S, E)
  local c  = slice(S, E, S, E)

  tl:SetPoint("TOPLEFT", sh, "TOPLEFT")
  tr:SetPoint("TOPRIGHT", sh, "TOPRIGHT")
  bl:SetPoint("BOTTOMLEFT", sh, "BOTTOMLEFT")
  br:SetPoint("BOTTOMRIGHT", sh, "BOTTOMRIGHT")
  t:SetPoint("TOPLEFT", tl, "TOPRIGHT")
  t:SetPoint("BOTTOMRIGHT", tr, "BOTTOMLEFT")
  b:SetPoint("TOPLEFT", bl, "TOPRIGHT")
  b:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
  l:SetPoint("TOPLEFT", tl, "BOTTOMLEFT")
  l:SetPoint("BOTTOMRIGHT", bl, "TOPRIGHT")
  r:SetPoint("TOPLEFT", tr, "BOTTOMLEFT")
  r:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
  c:SetPoint("TOPLEFT", tl, "BOTTOMRIGHT")
  c:SetPoint("BOTTOMRIGHT", br, "TOPLEFT")

  sh.slices = { tl, tr, bl, br, t, b, l, r, c }
  sh.tl, sh.tr, sh.bl, sh.br, sh.t, sh.b, sh.l, sh.r, sh.c = tl, tr, bl, br, t, b, l, r, c

  sh._apply = function(cfg)
    local p = type(cfg) == "table" and cfg or {}
    local pad = num(p.pad, 24)
    local ox = num(p.ox, 2)
    local oy = num(p.oy, -5)
    local alpha = num(p.alpha, 0.62)
    local inset = num(p.inset, 4)
    local corner = math.max(8, pad + inset)
    sh:ClearAllPoints()
    sh:SetPoint("TOPLEFT", frame, "TOPLEFT", -pad + ox, pad + oy)
    sh:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", pad + ox, -pad + oy)
    tl:SetSize(corner, corner)
    tr:SetSize(corner, corner)
    bl:SetSize(corner, corner)
    br:SetSize(corner, corner)
    try(sh.SetAlpha, sh, alpha)
    if p.level ~= nil then
      try(sh.SetFrameLevel, sh, math.max(0, num(p.level, 0)))
    end
  end
  sh._apply(o)
  frame._ffShadow = sh
  return sh
end

function ui.makeChrome(key, title, width, height, portrait)
  local name = "FantasyForce" .. key
  local f = portrait and ui.portraitWindow(name) or newFrame("Frame", name .. (portrait and "B" or ""), UIParent, "BasicFrameTemplateWithInset")
  local framed = f and (f.CloseButton or f.TitleBg or f.Inset or f.InsetBg) and true or false
  if not framed then
    if not f then f = newFrame("Frame", name .. "B", UIParent, "BackdropTemplate") or newFrame("Frame", name .. "P", UIParent) end
    if not f then return nil end
    if f.SetBackdrop then
      f.ffBackdrop = {
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
      }
      pcall(f.SetBackdrop, f, f.ffBackdrop)
    else
      local bg = f:CreateTexture(nil, "BACKGROUND")
      bg:SetAllPoints()
      H.setColor(bg, 0.05, 0.05, 0.05, 0.92)
    end
  end
  if not f.CloseButton then
    local close = newFrame("Button", nil, f, "UIPanelCloseButton")
    if close then
      close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
      f.CloseButton = close
    end
  end
  if f.CloseButton then
    f.CloseButton:SetScript("OnClick", function() f:Hide() end)
    local closeLevel = math.max(
      num(try(f.GetFrameLevel, f), 1) + 5,
      num(try(f.CloseButton.GetFrameLevel, f.CloseButton), 0),
      f.NineSlice and (num(try(f.NineSlice.GetFrameLevel, f.NineSlice), 0) + 10) or 0
    )
    try(f.CloseButton.SetFrameLevel, f.CloseButton, closeLevel)
  end
  f:Hide()
  f:SetSize(width, height)
  f:SetFrameStrata("HIGH")
  try(f.SetToplevel, f, true)
  try(f.SetClampedToScreen, f, true)
  try(f.SetDontSavePosition, f, true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  -- (not while it's in another window: panel.dock)
  f:SetScript("OnDragStart", function(self) if not self.ffDocked then self:StartMoving() end end)
  f:SetScript("OnDragStop", function(self)
    if self.ffDocked then return end
    self:StopMovingOrSizing()
    ui.saveWindow(self, key)
  end)
  ui.placeWindow(f, key)
  -- the template's own title when it has one, else the game's large gold font in the title bar
  if not (type(f.SetTitle) == "function" and pcall(f.SetTitle, f, title)) then
    local t = (f.TitleContainer and f.TitleContainer.TitleText) or f.TitleText
    if not (t and t.SetText) then
      t = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
      t:SetPoint("TOP", f, "TOP", 0, framed and -4 or -12)
    end
    t:SetText(title)
  end
  -- a portrait window: the inset (the game's darker content well) where the pages go, framed by the gold trim
  if f.ffPortrait and f.Inset then
    f.Inset:ClearAllPoints()
    f.Inset:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -60)
    f.Inset:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 4)
  end
  f:SetScript("OnHide", H.hideTooltip)
  ui.addDropShadow(f, { pad = 24, oy = -5, alpha = 0.60 })
  -- its chrome: every part made so far (the template's frame, well, title bar, close and portrait, or our plain
  -- frame's), which the window hides where it shows without its own (panel.dock)
  f.ffChrome = {}
  for _, get in ipairs({ "GetRegions", "GetChildren" }) do
    local ok, parts = pcall(function() return { f[get](f) } end)
    for _, part in ipairs(ok and parts or {}) do f.ffChrome[#f.ffChrome + 1] = part end
  end
  return f, framed
end

-- A window at its saved place and size (FantasyForceDB.windows[key]), else in the middle at 100%.
function ui.placeWindow(f, key)
  local pos = type(initDB().windows) == "table" and initDB().windows[key]
  try(f.SetScale, f, (type(pos) == "table" and tonumber(pos.scale)) and ui.clampScale(pos.scale) or 1)
  f:ClearAllPoints()
  if type(pos) == "table" and type(pos.point) == "string" then
    f:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, num(pos.x, 0), num(pos.y, 0))
  else
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  end
end

-- Escape closes the window f. Call it once f's own OnShow and OnHide are set: it hooks them.
-- The window never takes the keyboard: taking it to catch Escape (EnableKeyboard + SetPropagateKeyboardInput, which
-- this client won't let addons set) swallowed every key while the window was open (the Director, 8 Nov: "why does the
-- addon eat my input?").
-- Most clients: its name in the game's UISpecialFrames list, the way every addon window does it. Not with Forever's
-- controller interface (ui.padClient): the game's close (CloseSpecialWindows, run by Escape and the controller's back
-- button) reads that list, and an addon's name in it runs the rest of that press tainted. The target clearing and
-- spell cancelling after it are forbidden, and a game window closed in the same press leaves the controller tainted.
-- There Escape is bound to a button of ours while the window is open, out of combat only (bindings can't change in a
-- fight: at its start Escape goes back to the game, and the window's X still closes it). Registered for both AnyDown
-- and AnyUp (Forever's ActionButtonUseKeyDown sends key-down; an up-only button missed it), firing once per press.
-- bindOnly: always the binding, on every client (the character panel: never a name in the game's list).
-- onEscape: optional function(f) run instead of f:Hide() (to close transient popups or bank sessions; always uses the
-- binding so the callback runs on every client).
ui.escapeFrames = {}
ui.escapeAll = {}
local function removeEscapeFrame(f)
  for i = #ui.escapeFrames, 1, -1 do
    if ui.escapeFrames[i].frame == f then table.remove(ui.escapeFrames, i) end
  end
end
local function applyEscapeEntry(entry)
  entry.ateDown = ui.escSwitching and true or false
  if try(InCombatLockdown) then return end
  ui._lastEscBindAt = clock()
  try(ClearOverrideBindings, entry.frame)
  if entry.frame:IsShown() and not entry.frame.ffDocked then
    try(SetOverrideBindingClick, entry.frame, true, "ESCAPE", entry.button:GetName(), "LeftButton")
  end
end
local function ensureEscapeEvents()
  if ui.escapeEvents then return end
  local ev = newFrame("Frame")
  if not ev then return end
  ui.escapeEvents = ev
  pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_DISABLED") -- fires just before the lockdown, while bindings still change
  pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
  ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
      for _, entry in ipairs(ui.escapeAll) do
        entry.ateDown = false
        try(ClearOverrideBindings, entry.frame)
      end
    else
      local active = {}
      for _, entry in ipairs(ui.escapeFrames) do active[entry.frame] = true end
      for _, entry in ipairs(ui.escapeAll) do
        entry.ateDown = false
        if not active[entry.frame] then try(ClearOverrideBindings, entry.frame) end
      end
      -- re-bind in stack order (bottom to top) so the topmost window owns Escape
      for _, entry in ipairs(ui.escapeFrames) do applyEscapeEntry(entry) end
    end
  end)
end

function ui.closeOnEscape(f, bindOnly, onEscape)
  local name = f:GetName()
  if not name then return end
  if not ui.padClient() and not bindOnly and type(onEscape) ~= "function" then
    if type(UISpecialFrames) ~= "table" then return end
    for _, n in ipairs(UISpecialFrames) do if n == name then return end end
    pcall(table.insert, UISpecialFrames, name)
    return
  end
  if type(SetOverrideBindingClick) ~= "function" or type(ClearOverrideBindings) ~= "function" then return end
  local b = newFrame("Button", name .. "Escape", UIParent)
  if not b then return end
  try(b.RegisterForClicks, b, "AnyDown", "AnyUp")
  local entry = { frame = f, button = b, ateDown = false }
  local function close()
    if type(onEscape) == "function" then onEscape(f) else f:Hide() end
  end
  b:SetScript("OnClick", function(_, _, down)
    if down then
      entry.ateDown = true
      ui.escSwitching = true
      pcall(close)
      ui.escSwitching = false
    elseif entry.ateDown then
      entry.ateDown = false
    else
      close()
    end
  end)
  local function bind()
    entry.ateDown = ui.escSwitching and true or false
    removeEscapeFrame(f)
    if f:IsShown() and not f.ffDocked then
      ui.escapeFrames[#ui.escapeFrames + 1] = entry
      applyEscapeEntry(entry)
    else
      if not try(InCombatLockdown) then
        ui._lastEscBindAt = clock()
        try(ClearOverrideBindings, f)
        local top = ui.escapeFrames[#ui.escapeFrames]
        if top then applyEscapeEntry(top) end
      end
    end
  end
  f.ffBindEscape = bind
  ui.escapeAll[#ui.escapeAll + 1] = entry
  ensureEscapeEvents()
  f:HookScript("OnShow", bind)
  f:HookScript("OnHide", bind)
  f:HookScript("OnMouseDown", function()
    local top = ui.escapeFrames[#ui.escapeFrames]
    if f:IsShown() and not f.ffDocked and (not top or top.frame ~= f) then bind() end
  end)
  bind()
end

-- A scroll bar in the game's slider art (the options sliders' track and the scroll bar knob), 12 wide, one step a
-- line; onScroll(line) as it moves. Its place, and its range (SetMinMaxValues), are the caller's.
function ui.scrollBar(host, onScroll)
  local sl = newFrame("Slider", nil, host, "BackdropTemplate") or newFrame("Slider", nil, host)
  if not sl then return nil end
  sl:SetOrientation("VERTICAL")
  sl:SetWidth(12)
  if sl.SetBackdrop then
    pcall(sl.SetBackdrop, sl, {
      bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
      edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
      tile = true, tileSize = 8, edgeSize = 8,
      insets = { left = 3, right = 3, top = 6, bottom = 6 },
    })
  end
  sl:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
  local thumb = try(sl.GetThumbTexture, sl)
  if thumb then thumb:SetSize(18, 24) end
  sl:SetMinMaxValues(0, 0)
  sl:SetValueStep(1)
  try(sl.SetObeyStepOnDrag, sl, true)
  sl:SetScript("OnValueChanged", function(_, v) onScroll(floor(num(v, 0) + 0.5)) end)
  return sl
end

-- A searchable, filterable, scrolling list inside host (a tab page): the bank, crafting and guild
-- views are each one of these, filled by their own build, fill, enter and click.
function ui.makeView(w, host, width, height)
  w.frame, w.width, w.height, w.filterTop = host, width, height, w.filterTop or -30
  local name = "FantasyForce" .. w.key
  local sb = not w.noSearch and (newFrame("EditBox", name .. "Search", host, "SearchBoxTemplate")
    or newFrame("EditBox", name .. "SearchInput", host, "InputBoxTemplate")) or nil
  if not sb and not w.noSearch then
    sb = newFrame("EditBox", nil, host)
    if sb then
      sb:SetFontObject(ChatFontNormal or GameFontHighlightSmall)
      local bg = sb:CreateTexture(nil, "BACKGROUND")
      bg:SetAllPoints()
      H.setColor(bg, 0, 0, 0, 0.5)
    end
  end
  if sb then
    sb:SetSize(w.searchWidth or 200, 20)
    sb:SetPoint("TOPLEFT", host, "TOPLEFT", w.searchX or 12, -4)
    sb:SetAutoFocus(false)
    local function changed()
      w.offset = 0
      pcall(ui.render, w)
    end
    if sb.HookScript then sb:HookScript("OnTextChanged", changed) else sb:SetScript("OnTextChanged", changed) end
    local function unfocus(self) self:ClearFocus() end
    if sb.HookScript then
      sb:HookScript("OnEscapePressed", unfocus)
      sb:HookScript("OnEnterPressed", unfocus)
    end
    w.search = sb
  end

  local list = newFrame("Frame", nil, host)
  w.list = list
  try(list.EnableMouseWheel, list, true)
  list:SetScript("OnMouseWheel", function(_, delta) ui.scroll(w, w.offset - delta * 3) end)
  local sl = ui.scrollBar(host, function(o)
    if o ~= w.offset then
      w.offset = o
      ui.draw(w)
    end
  end)
  if sl then
    sl:SetPoint("TOPLEFT", list, "TOPRIGHT", 6, 0)
    sl:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", 6, 0)
    w.slider = sl
  end

  w.footer = host:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  -- level with the middle of the strip under the panels
  w.footer:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 8, 4)
  w.footer:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -8, 4)
  w.footer:SetJustifyH("LEFT")
  ui.textIn(w.footer, ui.LOOK.footer)
  w.empty = list:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  w.empty:SetPoint("CENTER", list, "CENTER", 0, 0)
  w.empty:SetWidth(w.emptyWidth or (width - 80))
  if w.emptyArt then
    -- small and soft, above the empty-state words, never behind them
    w.art = list:CreateTexture(nil, "ARTWORK")
    w.art:SetSize(96, 96)
    w.art:SetPoint("BOTTOM", w.empty, "TOP", 0, 12)
    w.art:SetTexture(w.emptyArt)
    try(w.art.SetAlpha, w.art, 0.75)
    w.art:Hide()
  end

  w.rows, w.filterButtons, w.items, w.offset, w.visible = {}, {}, {}, 0, 0
  host:SetScript("OnShow", function() pcall(ui.render, w) end)
  host:SetScript("OnHide", H.hideTooltip)
  if w.make then w.make(w, host) end
  ui.windows[w.key] = w
  return true
end

-- Fills the tooltip over owner with an item, else a spell, else just a name.
local function recipeTooltip(owner, item, spell, name)
  local tt = GameTooltip
  if not tt then return nil end
  try(tt.SetOwner, tt, owner, "ANCHOR_RIGHT")
  local shown = false
  if item then shown = pcall(tt.SetItemByID, tt, item) or pcall(tt.SetHyperlink, tt, "item:" .. item) end
  if not shown and spell then shown = pcall(tt.SetSpellByID, tt, spell) or pcall(tt.SetHyperlink, tt, "spell:" .. spell) end
  if not shown then try(tt.SetText, tt, str(name)) end
  return tt
end

-- ---------------------------------------------------------- master/detail --
-- Bank and Crafting share one shape, like the game's profession window: a list on the left (bank tabs,
-- professions) with icons and counts, the items in the middle under foldable category headers, and the
-- picked one on the right. These are its shared pieces: the left list, the grouping, the detail pane.

-- Both tabs' list sits between the left list and the detail pane, under a row of sort headers.
ui.TICK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12|t" -- the ready check's green tick, in text
ui.MD = { noFilters = true, filterTop = -52, left = 164, rightInset = 268, searchX = 170, searchWidth = 170, emptyWidth = 300 }
function ui.md(w)
  for k, v in pairs(ui.MD) do if w[k] == nil then w[k] = v end end
  return w
end

-- The window's remembered settings (FantasyForceDB.windows).
function ui.state()
  local db = initDB()
  if type(db.windows) ~= "table" then db.windows = {} end
  return db.windows
end

-- An item's category from its class (GetItemInfoInstant), else from words in its name; "Other" when neither.
ui.CLASSES = { [0] = "Consumables", [1] = "Bags", [2] = "Weapons", [3] = "Gems", [5] = "Reagents", [6] = "Ammo",
  [7] = "Trade goods", [8] = "Enhancements", [9] = "Recipes", [12] = "Quest", [16] = "Glyphs" }
ui.WORDS = { { "Bag$", "Bags" }, { "Potion", "Consumables" }, { "Elixir", "Consumables" }, { "Flask", "Consumables" },
  { "Bandage", "Consumables" }, { "^Enchant ", "Enchants" }, { "^Smelt ", "Trade goods" }, { "^Bolt of", "Trade goods" },
  { "^Transmute", "Trade goods" }, { "Armor Kit", "Enhancements" }, { "Sharpening Stone", "Enhancements" },
  { "Weightstone", "Enhancements" } }
function ui.category(item, name)
  if item then
    local _, _, sub, _, _, classID = try((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, item)
    classID = tonumber(classID)
    if classID == 4 then return (str(sub) ~= "" and sub ~= "Miscellaneous") and (sub .. " armor") or "Armor" end
    if classID and ui.CLASSES[classID] then return ui.CLASSES[classID] end
  end
  name = str(name)
  for _, wd in ipairs(ui.WORDS) do
    if name:find(wd[1]) then return wd[2] end
  end
  return "Other"
end

-- By name, then tie, then key: a strict order whatever the names.
function ui.byName(a, b)
  if a.name ~= b.name then return a.name < b.name end
  if tostring(a.tie or "") ~= tostring(b.tie or "") then return tostring(a.tie or "") < tostring(b.tie or "") end
  return tostring(a.key or "") < tostring(b.key or "")
end

-- Items under their categories, alphabetical with "Other" last (or in catRank's order: a category's place, low
-- first): { cats = { name }, items = { [cat] = list } }, each category's items in less's order (by name when nil).
function ui.group(items, catOf, less, catRank)
  local g = { cats = {}, items = {} }
  for _, it in ipairs(items) do
    local c = catOf(it)
    if not g.items[c] then
      g.items[c] = {}
      g.cats[#g.cats + 1] = c
    end
    table.insert(g.items[c], it)
  end
  table.sort(g.cats, function(a, b)
    if catRank then
      local ra, rb = catRank(a), catRank(b)
      if ra ~= rb then return ra < rb end
    end
    if (a == "Other") ~= (b == "Other") then return b == "Other" end
    return a < b
  end)
  for _, c in ipairs(g.cats) do table.sort(g.items[c], less or ui.byName) end
  return g
end

-- ------------------------------------------------------------------ sorting --
-- One sort for the lists: column headers over the list (Name, Rarity, Level, and Crafters or Count; a tab may
-- name its own, as the Tithe's Name, For, Need), click to sort, again to reverse, remembered per tab; and Groups
-- (on: within each category; off: one list). Each row shows its values in cells under the headers.
-- Level is the item's required level, else its item level; what has no item (or isn't known yet) goes last.

-- { key, label (nil: the tab's count label), width, tip, low = true when it sorts low first }
ui.SORT_COLUMNS = { { "name", "Name", 164 }, { "rarity", "Rarity", 66, "Best first; again for worst first." },
  { "level", "Level", 40, "Required level (else item level), low first; again for high first.", low = true },
  { "count", nil, 46 } }

function ui.columns(w)
  return w.columns or ui.SORT_COLUMNS
end

-- The tab's sort { key, desc }, remembered; one by a column the tab no longer has goes back to its default.
function ui.sortState(w)
  local st = ui.state()
  local s = st[w.key .. "Sort"]
  local known = false
  for _, c in ipairs(ui.columns(w)) do
    if type(s) == "table" and c[1] == s.key then known = true end
  end
  if not known then
    s = { key = w.defaultSort or "name" }
    st[w.key .. "Sort"] = s
  end
  return s
end

function ui.sortBy(w, key)
  local s = ui.sortState(w)
  if s.key == key then s.desc = not s.desc or nil else s.key, s.desc = key, nil end
  w.keepPick = true
  pcall(ui.render, w)
end

function ui.grouped(w)
  return not ui.state()[w.key .. "Flat"]
end

-- An item's quality, required level and item level, from the game when it has them (kept in
-- FantasyForceDB.itemFacts so the next login sorts at once), else as last known (the game is asked to load it).
function ui.itemFacts(id)
  id = tonumber(id)
  if not id then return nil end
  local db = initDB()
  if type(db.itemFacts) ~= "table" then db.itemFacts = {} end
  local _, _, q, ilvl, minLvl = H.itemInfo(id)
  if type(q) == "number" then
    local f = db.itemFacts[id]
    if type(f) ~= "table" or f.q ~= q or f.r ~= tonumber(minLvl) or f.i ~= tonumber(ilvl) then
      f = { q = q, r = tonumber(minLvl), i = tonumber(ilvl) }
      db.itemFacts[id] = f
    end
    return f
  end
  try(C_Item and C_Item.RequestLoadItemDataByID, id)
  local f = db.itemFacts[id]
  return type(f) == "table" and f or nil
end

-- What an item sorts by: "rarity" (quality) or "level" (required, else item level), nil when unknown.
function ui.itemSortValue(id, key)
  local f = id and ui.itemFacts(id)
  if not f then return nil end
  if key == "rarity" then return tonumber(f.q) end
  if num(f.r, 0) > 0 then return f.r end
  if num(f.i, 0) > 0 then return f.i end
  return nil
end

-- The order for the picked sort; each item's value is worked out once (d.sv, by w.sortValue(d, key)).
-- Rarity and count put the most first, level the lowest; again reverses; unknown values go last either way.
function ui.sorter(w, items)
  local s = ui.sortState(w)
  if s.key == "name" then
    return s.desc and function(a, b) return ui.byName(b, a) end or ui.byName
  end
  for _, d in ipairs(items) do d.sv = w.sortValue(d, s.key) end
  local bigFirst = true
  for _, c in ipairs(ui.columns(w)) do
    if c[1] == s.key and c.low then bigFirst = false end
  end
  return function(a, b)
    local va, vb = a.sv, b.sv
    if (va == nil) ~= (vb == nil) then return va ~= nil end
    if va ~= nil and va ~= vb then
      local first = (bigFirst and va > vb) or (not bigFirst and va < vb)
      if s.desc then first = not first end
      return first
    end
    return ui.byName(a, b)
  end
end

-- The list's rows: under category headers (Groups on, in catRank's order when given) or one list, in the picked
-- order. emit(list) adds a group's rows.
function ui.arrange(w, items, catOf, out, emit, catRank)
  local less = ui.sorter(w, items)
  if not ui.grouped(w) then
    table.sort(items, less)
    emit(items)
    return
  end
  local g = ui.group(items, catOf, less, catRank)
  for _, cat in ipairs(g.cats) do
    local list = g.items[cat]
    out.rows[#out.rows + 1] = { header = true, cat = cat, count = #list, collapsed = w.collapsed[cat] and true or false }
    if not w.collapsed[cat] then emit(list) end
  end
end

-- An item's quality as a word in its colour ("Rare" in blue), "" before the game knows it.
ui.QUALITY_WORDS = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Artifact" }
function ui.rarityText(id)
  local f = id and ui.itemFacts(id)
  local q = f and tonumber(f.q)
  if not q then return "" end
  local word = _G and _G["ITEM_QUALITY" .. q .. "_DESC"] or nil
  word = type(word) == "string" and word ~= "" and word or ui.QUALITY_WORDS[q]
  if not word then return "" end
  local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
  if type(c) ~= "table" or not c.r then return word end
  return ui.colorCode(ui.legible(c.r, c.g, c.b)) .. word .. "|r"
end

-- An item's cells under Rarity and Level, with count under the last column.
function ui.itemCells(id, count)
  local lvl = id and ui.itemSortValue(id, "level")
  return { rarity = ui.rarityText(id), level = lvl and tostring(lvl) or "", count = count }
end

-- Columns of numbers are lined up on the right, under their header's label.
ui.NUMBER_COLUMNS = { count = true, level = true, favors = true, week = true }

-- A row's cells, one under each header after Name ({ [key] = text }): each in its column, cut with "..." when it's
-- too long. cells nil (a category header, or a list showing no headers): none.
function ui.fillCells(w, row, cells)
  row.cells = row.cells or {}
  local columns = ui.columns(w)
  for i, c in ipairs(columns) do
    local key = c[1]
    -- text before a column of numbers may run 12 into the empty left of it: the numbers are at the far side
    local after = not ui.NUMBER_COLUMNS[key] and columns[i + 1]
    local room = after and ui.NUMBER_COLUMNS[after[1]] and -4 or 12
    local fs = row.cells[key]
    if key ~= "name" and not fs and cells and w.colX then
      fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      fs:SetPoint("LEFT", row, "LEFT", w.colX[key] + 8, 0) -- under the header's label, 8 in
      fs:SetWidth(c[3] - room)
      fs:SetJustifyH(ui.NUMBER_COLUMNS[key] and "RIGHT" or "LEFT")
      try(fs.SetWordWrap, fs, false)
      row.cells[key] = fs
    end
    if fs then
      local text = cells and cells[key]
      fs:SetText(text or "")
      if text and text ~= "" then fs:Show() else fs:Hide() end
    end
  end
  row.celled = cells and true or false
end

-- The header row and the Groups tick (x: where the tick goes on the search row). A header's label is its column's,
-- else w.columnLabel(w, key) (read at each redraw: a tab's count column may change name with the list), else
-- countLabel.
function ui.makeSortHeaders(w, host, countLabel, countTip, groupsX)
  w.sortHeaders, w.colX = {}, {}
  w.baseColumns = {}
  for i, c in ipairs(ui.columns(w)) do
    w.baseColumns[i] = { c[1], c[2], c[3], c[4], low = c.low }
  end
  w.baseGroupsX = groupsX
  w.baseSearchW = w.searchWidth or 200
  w.baseNameWidth = w.nameWidth
  local x = w.left
  for _, c in ipairs(ui.columns(w)) do
    local key = c[1]
    local b = ui.columnHeader(host, "FantasyForce" .. w.key .. "Sort" .. key, key, x, c[3], c[2] or countLabel,
      function() ui.sortBy(w, key) end)
    if b then
      b.label = c[2] or countLabel
      ui.tip(b, function() return b.label end,
        function() return c[4] or (key == "name" and "A to Z; again for Z to A." or (w.countTip and w.countTip(w)) or countTip) end)
      w.sortHeaders[key] = b
    end
    w.colX[key] = x - w.left
    x = x + c[3]
  end
  w.groupsBox = ui.check(host, groupsX, -2, "Groups", function(on)
    ui.state()[w.key .. "Flat"] = not on or nil
    w.offset, w.keepPick = 0, true
    pcall(ui.render, w)
  end, "On: sorted within each category. Off: one list, sorted across them all.")
end

-- Reflows a master/detail tab's sort columns, existing row cells, and search toolbar for its current width.
function ui.layoutSortHeaders(w)
  if not (w.sortHeaders and w.baseColumns and w.frame) then return end
  local host = w.frame
  local listW = w.width - w.left - w.rightInset
  local baseSum, hasFor = 0, false
  for _, c in ipairs(w.baseColumns) do
    baseSum = baseSum + c[3]
    if c[1] == "for" then hasFor = true end
  end
  local extra = math.max(0, listW - baseSum)
  local forExtra = hasFor and floor(extra * 0.3) or 0
  local nameExtra = extra - forExtra
  local cols = {}
  local x = w.left
  for i, c in ipairs(w.baseColumns) do
    local key = c[1]
    local cw = c[3] + (key == "name" and nameExtra or key == "for" and forExtra or 0)
    cols[i] = { key, c[2], cw, c[4], low = c.low }
    local b = w.sortHeaders[key]
    if b then
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", host, "TOPLEFT", x, ui.HEADER_Y)
      b:SetWidth(cw)
    end
    w.colX[key] = x - w.left
    x = x + cw
  end
  w.columns = cols
  w.nameWidth = math.max(w.baseNameWidth or 236, cols[1][3])
  for _, row in ipairs(w.rows or {}) do
    if row.cells then
      for i, c in ipairs(cols) do
        local key = c[1]
        local fs = row.cells[key]
        if fs then
          local after = not ui.NUMBER_COLUMNS[key] and cols[i + 1]
          local room = after and ui.NUMBER_COLUMNS[after[1]] and -4 or 12
          fs:ClearAllPoints()
          fs:SetPoint("LEFT", row, "LEFT", w.colX[key] + 8, 0)
          fs:SetWidth(c[3] - room)
        end
      end
    end
  end
  local searchX = w.searchX or 12
  if w.ledgerButton then
    local listRight = w.detail and (w.width - w.rightInset + 20) or (w.width - 2)
    local lbW = num(try(w.ledgerButton.GetWidth, w.ledgerButton), 92)
    local lbX = listRight - lbW - 2
    local onlineW = w.onlineBox and (24 + 2 + math.max(36, floor(num(try(w.onlineBox.label.GetStringWidth, w.onlineBox.label), 36) + 0.5))) or 0
    local groupsW = w.groupsBox and (24 + 2 + math.max(42, floor(num(try(w.groupsBox.label.GetStringWidth, w.groupsBox.label), 42) + 0.5))) or 0
    local desiredSearchW = (w.baseSearchW or 170) + math.min(90, floor(extra * 0.45))
    local maxSearchW = lbX - searchX - 6 - (onlineW > 0 and (onlineW + 6) or 0) - (groupsW > 0 and (groupsW + 6) or 0)
    local searchW = math.max(72, math.min(desiredSearchW, maxSearchW))
    if w.search then w.search:SetWidth(searchW) end
    local cx = searchX + searchW + 6
    if w.onlineBox then
      w.onlineBox:ClearAllPoints()
      w.onlineBox:SetPoint("TOPLEFT", host, "TOPLEFT", cx, -2)
      cx = cx + onlineW + 6
    end
    if w.groupsBox then
      w.groupsBox:ClearAllPoints()
      w.groupsBox:SetPoint("TOPLEFT", host, "TOPLEFT", cx, -2)
    end
    w.ledgerButton:ClearAllPoints()
    w.ledgerButton:SetPoint("TOPLEFT", host, "TOPLEFT", lbX, -3)
  else
    local searchW = (w.baseSearchW or 170) + math.min(90, floor(extra * 0.45))
    local dx = searchW - (w.baseSearchW or 170)
    if w.search then w.search:SetWidth(searchW) end
    if w.groupsBox and w.baseGroupsX then
      w.groupsBox:ClearAllPoints()
      w.groupsBox:SetPoint("TOPLEFT", host, "TOPLEFT", w.baseGroupsX + dx, -2)
    end
    if w.view then
      w.view:ClearAllPoints()
      w.view:SetPoint("TOPLEFT", host, "TOPLEFT", 350 + dx, -4)
    end
    if w.onlineBox then
      w.onlineBox:ClearAllPoints()
      w.onlineBox:SetPoint("TOPLEFT", host, "TOPLEFT", searchX + searchW + 6, -2)
    end
  end
end

-- Reflows a list view (areas, detail pane, sort headers, empty text, and any tab-specific controls) to width x height.
function ui.layoutView(w, width, height)
  if not (w and w.frame) then return end
  w.width, w.height = width, height
  if w.detail then
    local detailExtra = math.min(68, floor(math.max(0, width - 748) * 0.25))
    w.rightInset = ui.MD.rightInset + detailExtra
    ui.layoutDetail(w, detailExtra)
  end
  if w.areas then ui.layoutAreas(w) end
  if w.sortHeaders then ui.layoutSortHeaders(w) end
  if w.empty then
    local areaW = w.detail and (width - w.rightInset - (w.left or 6)) or width
    w.empty:SetWidth(math.max(200, areaW - 80))
  end
  if w.onLayout then w.onLayout(w) end
end

-- After a redraw: the sorted column in gold, the Groups tick, both hidden when shown is false.
function ui.drawSortHeaders(w, shown)
  local s = ui.sortState(w)
  for key, b in pairs(w.sortHeaders or {}) do
    local label = w.columnLabel and w.columnLabel(w, key)
    if label and label ~= b.label then
      b.label = label
      b.text:SetText(label)
    end
    ui.markSort(b, key == s.key, s.desc)
    if shown then b:Show() else b:Hide() end
  end
  if w.groupsBox then
    w.groupsBox:SetChecked(ui.grouped(w))
    if shown then w.groupsBox:Show() else w.groupsBox:Hide() end
  end
end

-- A category's header row: + or -, its name in gold, how many in it.
function ui.fillHeader(row, d)
  row.icon:ClearAllPoints()
  row.icon:SetPoint("LEFT", row, "LEFT", 2, 0)
  row.icon:SetTexture(d.collapsed and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
  row.label:SetText(d.cat)
  row.label:SetTextColor(gameColor("NORMAL"))
  row.right:SetText(ui.quiet(true) .. d.count .. "|r")
  row.picked = false
end

function ui.toggleHeader(w, d)
  w.collapsed[d.cat] = not w.collapsed[d.cat] or nil
  pcall(ui.render, w)
end

-- The remembered pick and left-list choice, loaded once; w.masterKey and w.pickKey name them.
function ui.loadState(w)
  if w.loaded then return end
  local st = ui.state()
  w.loaded, w.collapsed = true, {}
  local m = st[w.masterKey]
  w.master = m ~= "All" and m or nil
  w.pick = st[w.pickKey]
end

function ui.setPick(w, key)
  w.pick = key
  if w.detail then w.detail.offset = 0 end
  ui.state()[w.pickKey] = key
  pcall(ui.render, w)
end

-- the left list: { { value (nil for All), label, icon, count } }
function ui.masterButton(w, i)
  local b = w.masterButtons[i]
  if b then return b end
  b = newFrame("Button", nil, w.frame)
  if not b then return nil end
  -- as wide as its panel, inside the edges, so the picked fill runs edge to edge
  b:SetSize(154, 20)
  ui.lookRow(b)
  b.headMarks = ui.headingMarks(b, ui.LOOK.sideHeading)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetSize(18, 18)
  b.icon:SetPoint("LEFT", b, "LEFT", 6, 0)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.text:SetWidth(96)
  b.text:SetJustifyH("LEFT")
  try(b.text.SetWordWrap, b.text, false)
  b.count = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  b.count:SetPoint("RIGHT", b, "RIGHT", -7, 0)
  b:SetScript("OnClick", function(self)
    if self.head then return end
    w.master, w.offset = self.value, 0
    ui.state()[w.masterKey] = self.value or "All"
    pcall(ui.render, w)
  end)
  ui.tip(b, function() return b.tip end, function() return b.tipText end)
  w.masterButtons[i] = b
  return b
end

-- the left list: { { value (nil for All), label, icon, count, tip, tipText } }, and group headings { head = true,
-- label, count (any text) }, not clickable, with a little room above them
ui.MASTER_GAP = 8
function ui.drawMaster(w, entries)
  local y = -4
  for i, m in ipairs(entries) do
    local b = ui.masterButton(w, i)
    if b then
      b.value, b.head, b.tip, b.tipText = m.value, m.head, m.tip, m.tipText
      if m.head and i > 1 then y = y - ui.MASTER_GAP end
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", w.frame, "TOPLEFT", 3, y)
      y = y - 21
      b.picked = not m.head and m.value == w.master
      b.text:ClearAllPoints()
      b.text:SetText(m.label)
      if m.head then
        -- a group's name is a label for the rows under it, not one of them: quiet, at the icons' edge, underlined
        b.icon:SetTexture(nil)
        b.text:SetPoint("LEFT", b, "LEFT", 6, 0)
        b.text:SetTextColor(ui.quiet())
        b.count:SetText(tostring(m.count or ""))
        try(b.Disable, b)
      else
        try(b.Enable, b)
        b.icon:SetTexture(m.icon or QUESTION_ICON)
        b.text:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
        b.text:SetTextColor(gameColor(b.picked and "NORMAL" or "HIGHLIGHT"))
        b.count:SetText(tostring(m.count or 0))
      end
      -- the picked row's count as bright as its name's neighbours, to read on the picked fill
      if b.picked then
        b.count:SetTextColor(gameColor("HIGHLIGHT"))
        b.text:SetText(ui.legibleText(m.label, ui.LOOK.pick))
      else
        b.count:SetTextColor(ui.quiet())
      end
      ui.markRow(b, false, false)
      ui.placeHeadingMarks(b.headMarks, b, m.head and true or false, 6, 0, 147, 19)
      b:Show()
    end
  end
  for i = #entries + 1, #w.masterButtons do w.masterButtons[i]:Hide() end
  return #entries
end

-- the detail pane: a big icon (the item's tooltip on hover, shift-click links it), the name in its quality
-- colour, a softer line under it, then lines: headings, and lines with an icon, a name, two small right-hand
-- columns and a button (an icon alone for Whisper and Mail, the actions repeated on every row). The wheel
-- scrolls lines that don't fit.
ui.DETAIL_LINES = 16
ui.DETAIL_ICON = 18 -- an icon button's size
-- the gossip window's speech bubble (the header's accent switch has the chat menu's)
ui.WHISPER_ICON = "Interface\\GossipFrame\\GossipGossipIcon"
ui.MAIL_ICON = "Interface\\Icons\\INV_Letter_15" -- the letter on the minimap's mail notice
function ui.newDetailLine(host)
  local l = { icon = host:CreateTexture(nil, "ARTWORK"), text = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"),
    a = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), b = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"),
    button = ui.stockButton(host, 18) }
  l.icon:SetSize(16, 16)
  l.text:SetJustifyH("LEFT")
  l.marks = ui.headingMarks(host, ui.LOOK.heading)
  l.a:SetWidth(30)
  l.a:SetJustifyH("RIGHT")
  l.b:SetWidth(30)
  l.b:SetJustifyH("RIGHT")
  if l.button then
    l.button:SetWidth(58)
    l.button:SetScript("OnClick", function(self) if self.spec and self.spec.onClick then pcall(self.spec.onClick) end end)
    ui.tip(l.button, function() return l.button.spec and l.button.spec.label end,
      function() return l.button.spec and l.button.spec.tip end)
  end
  -- a button with an icon (Whisper, Mail) is the icon alone, its label the tooltip's title
  l.iconButton = ui.iconButton(host, QUESTION_ICON, ui.DETAIL_ICON, function() return l.iconButton.spec and l.iconButton.spec.label end,
    function() return l.iconButton.spec and l.iconButton.spec.tip end,
    function(self) if self.spec and self.spec.onClick and self:IsEnabled() then pcall(self.spec.onClick) end end)
  return l
end

function ui.layoutDetail(w, extra)
  local d, host = w.detail, w.frame
  if not (d and host) then return end
  extra = extra or 0
  d.x = w.width - (236 + extra)
  d.innerW = 228 + extra
  d.titleW = d.innerW - 46
  if d.icon then
    d.icon:ClearAllPoints()
    d.icon:SetPoint("TOPLEFT", host, "TOPLEFT", d.x, -7)
  end
  if d.none then
    d.none:ClearAllPoints()
    d.none:SetPoint("TOPLEFT", host, "TOPLEFT", d.x, -20)
  end
  if d.measure then
    d.measure:ClearAllPoints()
    d.measure:SetPoint("TOPLEFT", host, "TOPLEFT", d.x, 400)
  end
  local need = math.max(ui.DETAIL_LINES, floor((w.height - 80) / 20))
  for i = #d.lines + 1, need do d.lines[i] = ui.newDetailLine(host) end
end

function ui.makeDetail(w, host)
  local d = { x = w.width - 236, innerW = 228, titleW = 182, offset = 0, lines = {} }
  w.detail = d
  -- the icon and title centred in the card's header band, the icon in a thin bronze frame
  d.icon = newFrame("Button", nil, host)
  if d.icon then
    d.icon:SetSize(37, 37)
    d.icon:SetPoint("TOPLEFT", host, "TOPLEFT", d.x, -7)
    local edge = d.icon:CreateTexture(nil, "BACKGROUND")
    edge:SetPoint("TOPLEFT", d.icon, "TOPLEFT", -1, 1)
    edge:SetPoint("BOTTOMRIGHT", d.icon, "BOTTOMRIGHT", 1, -1)
    ui.paint(edge, ui.LOOK.detail.bandRule)
    d.icon.tex = d.icon:CreateTexture(nil, "ARTWORK")
    d.icon.tex:SetAllPoints()
    local hl = d.icon:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    try(hl.SetBlendMode, hl, "ADD")
    d.icon:SetScript("OnEnter", function(self)
      local t = d.top
      local tt = t and recipeTooltip(self, t.item, t.spell, t.name)
      if tt then try(tt.Show, tt) end
    end)
    d.icon:SetScript("OnLeave", H.hideTooltip)
    d.icon:SetScript("OnClick", function() if d.top and d.top.link and H.shiftDown() then H.linkInChat(d.top.link) end end)
  end
  d.name = host:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  d.name:SetJustifyH("LEFT")
  d.sub = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  d.sub:SetPoint("TOPLEFT", d.name, "BOTTOMLEFT", 0, -3)
  d.sub:SetJustifyH("LEFT")
  ui.textIn(d.sub, ui.LOOK.subtitle)
  try(d.sub.SetMaxLines, d.sub, 2)
  d.wheel = newFrame("Frame", nil, host)
  if d.wheel then
    try(d.wheel.EnableMouseWheel, d.wheel, true)
    d.wheel:SetScript("OnMouseWheel", function(_, delta)
      d.offset = math.max(0, d.offset - delta * 3)
      ui.drawDetail(w, d.top)
    end)
  end
  -- the list's scroll bar, beside lines that don't fit: no wheel needed (a controller's cursor clicks its track)
  d.scroll = ui.scrollBar(host, function(o)
    if o ~= d.offset and not d.drawing then
      d.offset = o
      ui.drawDetail(w, d.top)
    end
  end)
  if d.scroll then d.scroll:Hide() end
  -- as many lines as the pane has room for
  for i = 1, math.max(ui.DETAIL_LINES, floor((w.height - 80) / 20)) do
    d.lines[i] = ui.newDetailLine(host)
  end
  -- with nothing picked: why, in the title band like the line under a title
  d.none = ui.textIn(host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.subtitle)
  d.none:SetPoint("TOPLEFT", host, "TOPLEFT", d.x, -20)
  -- the lines wrap: one unseen line of the body's font measures how tall a line's text is at its width
  d.measure = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  d.measure:SetPoint("TOPLEFT", host, "TOPLEFT", d.x, 400)
  d.measure:SetJustifyH("LEFT")
  try(d.measure.SetWordWrap, d.measure, true)
  d.measure:SetAlpha(0)
end

-- The detail's lines: a heading is taller, with room above it unless it's first; a line whose text runs past its
-- width wraps (up to three lines) and is as tall as that. Its height, and how much of that is the room above.
ui.DETAIL_HEAD_H, ui.DETAIL_HEAD_GAP, ui.DETAIL_WRAP_LINES = 20, 8, 3
function ui.detailLineHeight(d, spec, first, width)
  if spec.head then
    local gap = first and 0 or ui.DETAIL_HEAD_GAP
    return gap + ui.DETAIL_HEAD_H + 3, gap -- and a little room under its band
  end
  if not d.oneLine then
    d.measure:SetWidth(400)
    d.measure:SetText("Ag")
    d.oneLine = math.max(8, num(try(d.measure.GetStringHeight, d.measure), 12))
  end
  d.measure:SetWidth(math.max(20, width))
  d.measure:SetText(spec.text or "")
  local h = num(try(d.measure.GetStringHeight, d.measure), d.oneLine)
  local n = math.max(1, math.min(ui.DETAIL_WRAP_LINES, floor(h / d.oneLine + 0.5)))
  return n == 1 and 20 or (n * d.oneLine + 8), 0
end

-- The name and the line under it, centred in the card's title band: the name in the large font when both fit on one
-- line, else in the normal one with whichever is too long on two lines; both too long: the name in the small font, so
-- the line under it (what you carry, what the bank has) still shows whole.
function ui.drawTitle(w, top)
  local d, c, band, width = w.detail, top.color, ui.LOOK.detail.band, w.detail.titleW or 182
  d.name:SetText(ui.legibleText(top.name, band))
  d.sub:SetText(top.sub or "")
  local function tooLong(font)
    try(d.name.SetFontObject, d.name, font)
    return ui.fullWidth(d.name, width) > width
  end
  local subLong = ui.fullWidth(d.sub, width) > width
  local nameH, nameLong = 18, tooLong(GameFontNormalLarge)
  if subLong or nameLong then
    nameLong = tooLong(GameFontNormal)
    nameH = nameLong and 30 or 15
    if nameLong and subLong then
      tooLong(GameFontNormalSmall)
      nameH, nameLong = 12, false
    end
  end
  -- (a new font brings its own colour)
  if c then d.name:SetTextColor(ui.legible(c[1], c[2], c[3], band)) else d.name:SetTextColor(gameColor("HIGHLIGHT")) end
  try(d.name.SetWordWrap, d.name, nameLong)
  try(d.sub.SetWordWrap, d.sub, subLong)
  local h = nameH + 3 + (subLong and 24 or 12)
  d.name:SetPoint("TOPLEFT", w.frame, "TOPLEFT", d.x + 46, -3 - floor((45 - h) / 2))
end

-- top = { item, spell, icon, name, color = { r, g, b }, sub, link, lines = { { head, icon, text, a, b,
-- color = "GRAY", button = { label, onClick, tip, enabled, width, icon (drawn as the icon alone) } } } }, or nil
-- (then none, e.g. "Pick a recipe."). Each time, scrolling too, w.drewDetail(w, top) is told (where the tab has one).
function ui.drawDetail(w, top, none)
  local d = w.detail
  if not d then return end
  d.top = top
  local function show(f, on) if f then if on then f:Show() else f:Hide() end end end
  d.none:SetText(none or "")
  show(d.none, not top)
  show(d.icon, top)
  show(d.name, top)
  show(d.sub, top)
  local lines = top and top.lines or {}
  if top then
    if d.icon then d.icon.tex:SetTexture(top.icon or QUESTION_ICON) end
    ui.drawTitle(w, top)
  end
  local x, y = d.x, -54
  local avail = w.height - 30 + y -- the lines' room, in pixels
  local aX = 60 -- column a's right edge, left of R, with room for "Has" beside "Wants"
  -- on a line whose buttons end at R: the text's width (it runs up to the first thing on its right: column a, else b,
  -- else the button), its left edge, and the button's width
  local function textBox(spec, R)
    local btn = spec.button
    local bw = btn and (btn.icon and ui.DETAIL_ICON or btn.width or 58) or 0
    local tx = x + (spec.icon and 22 or 0)
    local textRight = spec.a and (R - aX - 32) or spec.b and (R - 22 - 34) or btn and (R - bw - 4) or (R + 2)
    return textRight - tx, tx, bw
  end
  -- each line's height and the room above it
  local function heights(R)
    local hs, gaps = {}, {}
    for i, spec in ipairs(lines) do
      hs[i], gaps[i] = ui.detailLineHeight(d, spec, i == 1, (textBox(spec, R)))
    end
    return hs, gaps
  end
  -- how many lines from the from-th fit
  local function fits(hs, from)
    local used, n = 0, 0
    for i = from, #hs do
      if used + hs[i] > avail then break end
      used, n = used + hs[i], n + 1
    end
    return n
  end
  local innerW = d.innerW or 228
  local R = x + innerW -- the right edge of the lines' buttons
  local hs, gaps = heights(R)
  local total = 0
  for _, h in ipairs(hs) do total = total + h end
  -- lines that don't fit: the scroll bar at the right, the lines narrower beside it
  local over = total > avail and d.scroll
  if over then
    R = x + innerW - 16
    hs, gaps = heights(R)
  end
  local maxOffset = 0
  while maxOffset < #hs and fits(hs, maxOffset + 1) < #hs - maxOffset do maxOffset = maxOffset + 1 end
  d.offset = math.max(0, math.min(d.offset, maxOffset))
  local room = math.max(1, math.min(#d.lines, fits(hs, d.offset + 1)))
  if d.wheel then
    d.wheel:ClearAllPoints()
    d.wheel:SetPoint("TOPLEFT", w.frame, "TOPLEFT", x, y)
    d.wheel:SetSize(innerW + 4, avail)
  end
  if d.scroll then
    d.drawing = true
    d.scroll:SetMinMaxValues(0, maxOffset)
    d.scroll:SetValue(d.offset)
    d.drawing = false
    if over then
      d.scroll:ClearAllPoints()
      d.scroll:SetPoint("TOPLEFT", w.frame, "TOPLEFT", x + innerW - 10, y)
      d.scroll:SetHeight(avail)
      d.scroll:Show()
    else
      d.scroll:Hide()
    end
  end
  local cursor = y
  for i, l in ipairs(d.lines) do
    local spec = i <= room and lines[d.offset + i]
    local ly = cursor - (spec and gaps[d.offset + i] or 0) -- the line's top, under any room above a heading
    cursor = cursor - (spec and hs[d.offset + i] or 20)
    ui.placeHeadingMarks(l.marks, w.frame, spec and spec.head, x - 7, ly, R + 5, ui.DETAIL_HEAD_H) -- edge to edge
    if spec then
      -- headings in the normal (larger) font; the rest wraps
      try(l.text.SetFontObject, l.text, spec.head and GameFontNormal or GameFontHighlightSmall)
      try(l.text.SetWordWrap, l.text, not spec.head)
    end
    local btn = spec and spec.button
    local iconBtn = btn and btn.icon and l.iconButton
    show(l.icon, spec and spec.icon)
    show(l.text, spec)
    show(l.a, spec and spec.a)
    show(l.b, spec and spec.b)
    show(l.button, btn and not iconBtn)
    show(l.iconButton, iconBtn)
    if spec then
      local tw, tx, bw = textBox(spec, R)
      if spec.icon then
        l.icon:ClearAllPoints()
        l.icon:SetPoint("TOPLEFT", w.frame, "TOPLEFT", x + 2, ly - 1)
        l.icon:SetTexture(spec.icon)
      end
      l.text:ClearAllPoints()
      l.text:SetPoint("TOPLEFT", w.frame, "TOPLEFT", tx, ly - (spec.head and 3 or 4))
      l.text:SetWidth(tw)
      l.text:SetText(spec.text or "")
      if spec.color == "GRAY" then l.text:SetTextColor(ui.quiet())
      else l.text:SetTextColor(gameColor(spec.head and "NORMAL" or spec.color or "HIGHLIGHT")) end
      -- a and b right-aligned, leaving room on their right for an icon button
      for _, col in ipairs({ { l.a, spec.a, R - aX }, { l.b, spec.b, R - 22 } }) do
        if col[2] then
          col[1]:ClearAllPoints()
          col[1]:SetPoint("TOPRIGHT", w.frame, "TOPLEFT", col[3], ly - 4)
          col[1]:SetText(col[2])
          if spec.head then col[1]:SetTextColor(ui.quiet()) else col[1]:SetTextColor(gameColor("HIGHLIGHT")) end
        end
      end
      if iconBtn then
        iconBtn.spec = btn
        iconBtn.icon:SetTexture(btn.icon)
        iconBtn.hl:SetTexture(btn.icon)
        iconBtn:ClearAllPoints()
        iconBtn:SetPoint("TOPLEFT", w.frame, "TOPLEFT", R - bw, ly - 1)
        local off = btn.enabled == false
        if off then iconBtn:Disable() else iconBtn:Enable() end
        try(iconBtn.icon.SetDesaturated, iconBtn.icon, off)
        iconBtn.icon:SetAlpha(off and 0.4 or 1)
        -- the Whisper bubble is pure white in the game's art, louder than the names beside it: tinted to the card
        if btn.icon == ui.WHISPER_ICON then
          iconBtn.icon:SetVertexColor(ui.LOOK.icon[1], ui.LOOK.icon[2], ui.LOOK.icon[3])
        else
          iconBtn.icon:SetVertexColor(1, 1, 1)
        end
      elseif l.button and btn then
        l.button.spec = btn
        l.button.text:SetText(btn.label)
        l.button:SetWidth(bw)
        l.button:ClearAllPoints()
        l.button:SetPoint("TOPLEFT", w.frame, "TOPLEFT", R - bw, ly)
        if btn.enabled == false then l.button:Disable() else l.button:Enable() end
      end
    end
  end
  if w.drewDetail then pcall(w.drewDetail, w, top) end
end

-- What a master/detail tab makes besides the list: the left list and the detail pane.
function ui.makeMasterDetail(w, host)
  w.masterButtons = {}
  ui.makeDetail(w, host)
  ui.makeAreas(w, host)
end

-- ------------------------------------------------------------ bank window --

local function bankData()
  local db = initDB()
  local own = type(db.bank) == "table" and type(db.bank.tabs) == "table" and db.bank or nil
  local sh = db.shared.bank
  if type(sh) ~= "table" or type(sh.tabs) ~= "table" then sh = nil end
  if own and sh then
    if num(sh.updated, 0) > num(own.updated, 0) then return sh end
    return own
  end
  return own or sh
end

-- The Bank: on the left two groups, Guild (the guild bank: All, then its tabs, or a bank alt's Bags and Bank) and
-- Mine (All mine, then each of this account's characters); its items in the middle, in the Guild Bank view (the one
-- the bank alt sees at the bank: BankView.lua's tabs, families and slots, read-only here) or as a list under their
-- categories, and the picked item on the right: how many and where, when it was recorded, what changed since the scan
-- before, and Ask (by mail from a bank alt: a Tithe ask of the guild bank; a whisper to a guild bank's keeper). At the
-- bottom of the left list, for officers, Set bank alt (or Bank alt, ticked, on the one that is).
local bankWindow = ui.md({ key = "Bank", nameWidth = 236, masterKey = "bankSource", pickKey = "bankPick" })
bankWindow.ICONS = { All = "Interface\\Icons\\INV_Box_01", Bags = "Interface\\Icons\\INV_Misc_Bag_08",
  Bank = "Interface\\Icons\\INV_Box_02", Tab = "Interface\\Icons\\INV_Misc_Bag_10", Mine = "Interface\\Icons\\INV_Misc_Bag_07" }
bankWindow.MINE, bankWindow.CHAR = "@mine", "@char:"

-- This account's characters with recorded bags, by name: { name, class, tabs = { Bags, Bank }, bagsAt, bankAt }.
function bankWindow.mine()
  local out = {}
  local db = initDB()
  for name, p in pairs(type(db.personal) == "table" and db.personal or {}) do
    if type(p) == "table" and db.characters[name] then
      local tabs = { { name = "Bags", items = type(p.bags) == "table" and p.bags or {} } }
      if type(p.bank) == "table" then tabs[2] = { name = "Bank", items = p.bank } end
      out[#out + 1] = { name = name, class = str(p.class), tabs = tabs, bagsAt = p.bagsAt, bankAt = p.bankAt }
    end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

-- Items once each, from pieces { owner, tab, items }: count and where ({ owner, tab, count }).
function bankWindow.collect(pieces)
  local byId, list = {}, {}
  for _, pc in ipairs(pieces) do
    for _, it in ipairs(pc.items) do
      local id = type(it) == "table" and tonumber(it.id)
      if id then
        local e = byId[id]
        if not e then
          local name = H.itemName(id) or str(it.name)
          e = { id = id, key = id, name = name ~= "" and name or ("Item " .. id), count = 0, where = {}, tie = id,
            quality = tonumber(it.quality) }
          byId[id] = e
          list[#list + 1] = e
        end
        local n = floor(num(it.count, 1))
        e.count = e.count + n
        e.where[#e.where + 1] = { owner = pc.owner, tab = pc.tab, count = n }
      end
    end
  end
  return list
end

-- An item's group: the guild bank's one order (BankSort.lua: herbs, metal and stone ... junk), the same one the bank
-- alt's Sort puts their bags in; its item category without it. bankWindow.groupRank: a group's place.
function bankWindow.groupOf(e)
  local bs = ns.bankSort
  if bs then return bs.groupOf(e.id, e.quality, e.name).label end
  return ui.category(e.id, e.name)
end
function bankWindow.groupRank(label)
  local bs = ns.bankSort
  return bs and bs.rankOf(label) or 0
end

local function distinct(tabs)
  local seen, n = {}, 0
  for _, t in ipairs(tabs) do
    for _, it in ipairs(t.items) do
      local id = type(it) == "table" and tonumber(it.id)
      if id and not seen[id] then seen[id], n = true, n + 1 end
    end
  end
  return n
end

-- The Guild Bank view (BankView.lua) unless the List is picked (ui.state().bankList).
function bankWindow.viewShown(w)
  return w.bankView ~= nil and not ui.state().bankList
end

function bankWindow.build(w)
  ui.loadState(w)
  w.listShown = not bankWindow.viewShown(w)
  w.viewEntries = nil
  local out = { rows = {}, filters = {}, footer = "", masters = {},
    empty = ui.canSetBankAlt() and "No bank alt yet: on the character that keeps the guild's things, press Set bank alt (bottom left)."
      or "No bank alt yet. Ask an officer to set the bank alt." }
  local bank, mine = bankData(), bankWindow.mine()
  w.bank, w.items_ = bank, {}
  local known = { [bankWindow.MINE] = true }
  local guildTabs = {}
  out.masters[1] = { head = true, label = "Guild", count = bank and H.moneyText(bank.money) or "" }
  if bank then
    for _, t in ipairs(bank.tabs) do
      if type(t) == "table" and type(t.items) == "table" then guildTabs[#guildTabs + 1] = { name = str(t.name), items = t.items, icon = t.icon } end
    end
    out.masters[#out.masters + 1] = { value = nil, label = "All", count = distinct(guildTabs), icon = bankWindow.ICONS.All }
    for _, t in ipairs(guildTabs) do
      known[t.name] = true
      out.masters[#out.masters + 1] = { value = t.name, label = t.name, count = #t.items,
        icon = t.icon or bankWindow.ICONS[t.name] or bankWindow.ICONS.Tab }
    end
  end
  out.masters[#out.masters + 1] = { head = true, label = "Mine" }
  local allMine = {}
  for _, c in ipairs(mine) do for _, t in ipairs(c.tabs) do allMine[#allMine + 1] = t end end
  out.masters[#out.masters + 1] = { value = bankWindow.MINE, label = "All mine", count = distinct(allMine), icon = bankWindow.ICONS.Mine }
  for _, c in ipairs(mine) do
    local value = bankWindow.CHAR .. c.name
    known[value] = true
    out.masters[#out.masters + 1] = { value = value, label = ui.nameHex(c.class) .. c.name .. "|r", count = distinct(c.tabs),
      icon = bankWindow.ICONS.Bags, tip = c.name,
      tipText = c.bankAt and ("Bank seen " .. H.ago(c.bankAt) .. ", bags " .. H.ago(c.bagsAt) .. ".") or "Open your bank once (on " .. c.name .. ")." }
  end
  if w.master and not known[w.master] then w.master = nil end
  -- what's picked: the guild's (All or a tab) or mine (all, or one character)
  local pieces = {}
  w.mineShown = w.master == bankWindow.MINE or (type(w.master) == "string" and w.master:sub(1, #bankWindow.CHAR) == bankWindow.CHAR)
  if w.mineShown then
    for _, c in ipairs(mine) do
      if w.master == bankWindow.MINE or w.master == bankWindow.CHAR .. c.name then
        for _, t in ipairs(c.tabs) do pieces[#pieces + 1] = { owner = c.name, tab = t.name, items = t.items } end
      end
    end
    out.empty = #mine == 0 and "Nothing of yours yet: log in on each character (and open its bank once)." or "Nothing here."
  elseif bank then
    for _, t in ipairs(guildTabs) do
      if w.master == nil or w.master == t.name then pieces[#pieces + 1] = { tab = t.name, items = t.items } end
    end
  else
    return out
  end
  local list, search = bankWindow.collect(pieces), searchText(w)
  local shown = {}
  for _, e in ipairs(list) do
    if search == "" or e.name:lower():find(search, 1, true) then shown[#shown + 1] = e end
  end
  if not w.listShown and #list > 0 then
    -- the Guild Bank view draws them (it narrows them by the search itself): no rows here
    w.viewEntries = list
    out.empty = ""
  else
    ui.arrange(w, shown, bankWindow.groupOf, out, function(items)
      for _, e in ipairs(items) do out.rows[#out.rows + 1] = e end
    end, bankWindow.groupRank)
  end
  w.items_ = shown
  if w.viewEntries then
    out.empty = ""
  elseif #shown == 0 and #list > 0 then
    out.empty = "Nothing matches."
  elseif #list == 0 and not w.mineShown then
    out.empty = "Nothing here."
  end
  out.footer = #shown .. (#shown == 1 and " item" or " items")
  -- the bank alt's Sort, while it works and a moment after: "Sorting: 12 of 46", "Sorted: 46 moves" (BankSort.lua)
  local note = ns.bankSort and ns.bankSort.note()
  if note then out.footer = out.footer .. "    " .. note end
  return out
end

-- An item slot button: the game's ItemButtonTemplate, else an icon with a count and a quality border built the
-- same (b.icon, b.Count, b.IconBorder; b.stock when it's the game's). The Guild Bank view (BankView.lua) and the
-- mailbox's Tithes to send use it.
function ui.itemButton(parent, size)
  local b = newFrame("Button", nil, parent, "ItemButtonTemplate")
  local stock = b and (b.icon or b.Icon) and true or false
  if not stock then
    if b then b:Hide() end
    b = newFrame("Button", nil, parent)
    if not b then return nil end
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.IconBorder = b:CreateTexture(nil, "OVERLAY")
    b.IconBorder:SetAllPoints()
    b.IconBorder:SetTexture("Interface\\Common\\WhiteIconFrame")
    b.Count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.Count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    try(hl.SetBlendMode, hl, "ADD")
  end
  b.stock = stock
  b:SetSize(size, size)
  return b
end

-- An item slot's icon, count and quality border.
function ui.fillItemButton(b, id, count)
  local icon = H.itemIcon(id) or QUESTION_ICON
  if not (b.stock and try(SetItemButtonTexture, b, icon)) then (b.icon or b.Icon):SetTexture(icon) end
  if b.stock and type(SetItemButtonCount) == "function" then
    try(SetItemButtonCount, b, count)
  elseif b.Count then
    b.Count:SetText(count > 1 and tostring(count) or "")
  end
  local q = try(C_Item and C_Item.GetItemQualityByID, id)
  if b.stock and type(SetItemButtonQuality) == "function" then
    try(SetItemButtonQuality, b, q, id)
  elseif b.IconBorder then
    local c = type(q) == "number" and q >= 2 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if type(c) == "table" then
      b.IconBorder:SetVertexColor(c.r, c.g, c.b)
      b.IconBorder:Show()
    else
      b.IconBorder:Hide()
    end
  end
end

function bankWindow.fill(w, row, d)
  if d.header then
    row.label:Show()
    row.icon:Show()
    ui.fillCells(w, row, nil)
    ui.fillHeader(row, d)
    return
  end
  row.icon:Show()
  row.label:Show()
  row.icon:ClearAllPoints()
  row.icon:SetPoint("LEFT", row, "LEFT", 14, 0)
  row.icon:SetTexture(H.itemIcon(d.id) or QUESTION_ICON)
  row.label:SetText(d.name)
  row.label:SetTextColor(H.itemQualityColor(d.id))
  row.right:SetText("")
  ui.fillCells(w, row, ui.itemCells(d.id, tostring(d.count)))
  row.picked = w.pick == d.key
end

-- What a bank item sorts by (Count: how many).
function bankWindow.sortValue(e, key)
  if key == "count" then return e.count end
  return ui.itemSortValue(e.id, key)
end

function bankWindow.enter(w, row, d)
  if d.header then return end
  local tt = recipeTooltip(row, d.id, nil, d.name)
  if tt then try(tt.Show, tt) end
end

function bankWindow.click(w, d)
  if d.header then return ui.toggleHeader(w, d) end
  if H.shiftDown() then
    H.linkInChat(H.itemLink(d.id))
    return
  end
  ui.setPick(w, d.key)
end

function bankWindow.isEmpty()
  return bankData() == nil
end

-- Whom to ask for an item: the bank alt, or for a guild bank the guild master (else who recorded it).
function bankWindow.keeper(bank)
  if bank.source == "guild" then
    for i = 1, num(try(GetNumGuildMembers), 0) do
      local name, _, rankIndex = try(GetGuildRosterInfo, i)
      if rankIndex == 0 and type(name) == "string" then return stripRealm(name) end
    end
  end
  return str(bank.by)
end

-- The prefilled whisper to the keeper: "Hi! Could I have [Runecloth] x1?"
function bankWindow.askText(id, name)
  return "Hi! Could I have " .. ui.itemText(id, name) .. " x1?"
end

-- The picked item on the right.
-- One of your own items: each character's count and where it is ("Bags 4, Bank 10"), and the total.
function bankWindow.describeMine(w, e)
  if not e then return nil end
  local lines, order, by = { { head = true, text = "Yours", b = "Count" } }, {}, {}
  for _, p in ipairs(e.where) do
    local o = by[p.owner]
    if not o then
      o = { name = p.owner, n = 0, where = {} }
      by[p.owner] = o
      order[#order + 1] = o
    end
    o.n = o.n + p.count
    o.where[#o.where + 1] = p.tab .. " " .. p.count
  end
  local personal = initDB().personal
  for _, o in ipairs(order) do
    local rec = type(personal) == "table" and personal[o.name]
    lines[#lines + 1] = { text = ui.nameHex(type(rec) == "table" and rec.class) .. o.name .. "|r", b = tostring(o.n) }
    lines[#lines + 1] = { text = "  " .. table.concat(o.where, ", "), color = "GRAY" }
  end
  if #order > 1 then lines[#lines + 1] = { text = "Total", b = tostring(e.count), color = "NORMAL" } end
  return { item = e.id, icon = H.itemIcon(e.id), name = e.name, color = { H.itemQualityColor(e.id) }, link = H.itemLink(e.id),
    sub = bankWindow.groupOf(e), lines = lines }
end

function bankWindow.describe(w, e)
  local bank = w.bank
  if not (e and bank) then return nil end
  local lines = { { head = true, text = "In the guild bank", b = "Count" } }
  local all = {}
  for _, t in ipairs(bank.tabs) do
    for _, it in ipairs(type(t) == "table" and type(t.items) == "table" and t.items or {}) do
      if type(it) == "table" and tonumber(it.id) == e.id then all[#all + 1] = { tab = str(t.name), count = floor(num(it.count, 1)) } end
    end
  end
  local total = 0
  for _, p in ipairs(all) do
    total = total + p.count
    lines[#lines + 1] = { text = p.tab, b = tostring(p.count) }
  end
  if #all > 1 then lines[#lines + 1] = { text = "Total", b = tostring(total), color = "NORMAL" } end
  lines[#lines + 1] = { text = "Updated " .. H.ago(bank.updated) .. " by " .. str(bank.by), color = "GRAY" }
  local changes = {}
  local prev = type(bank.prev) == "table" and type(bank.prev.counts) == "table" and bank.prev or nil
  if prev then
    local diff = total - num(prev.counts[e.id], 0)
    if diff ~= 0 then
      changes[1] = { text = (diff > 0 and "+" or "") .. diff .. " since " .. H.ago(prev.updated), color = diff > 0 and "GREEN" or "GRAY" }
    end
  end
  local log = type(bank.log) == "table" and bank.log[e.id]
  for _, l in ipairs(type(log) == "table" and log or {}) do
    changes[#changes + 1] = { text = str(l.who), b = (l.kind == "withdraw" and "-" or "+") .. num(l.count, 1) }
  end
  if #changes > 0 then lines[#lines + 1] = { head = true, text = "Changes" } end
  for _, l in ipairs(changes) do lines[#lines + 1] = l end
  local keeper = bankWindow.keeper(bank)
  -- a bank alt is asked by mail (a Tithe ask of the guild bank, in their Tithes to send); a guild bank's keeper by whisper
  local byMail = bank.source == "alt" and ns.tithe and ns.tithe.bankAskButton
  lines[#lines + 1] = { head = true, text = "Want some?" }
  lines[#lines + 1] = { text = keeper, button = byMail and ns.tithe.bankAskButton(w, e.id)
    or { label = "Ask", enabled = keeper ~= "" and keeper ~= readName(), tip = "Whispers " .. keeper .. " for one.",
      onClick = function() H.chatLine("WHISPER", keeper, bankWindow.askText(e.id, e.name)) end } }
  return { item = e.id, icon = H.itemIcon(e.id), name = e.name, color = { H.itemQualityColor(e.id) }, link = H.itemLink(e.id),
    sub = bankWindow.groupOf(e), lines = lines }
end

function bankWindow.make(w, host)
  ui.makeMasterDetail(w, host)
  -- Set bank alt, at the bottom of the left list: the same setting as Options > Bank alt and /ff bankalt (officers,
  -- and the bank alt itself; ui.askBankAlt asks first)
  w.altButton = ui.stockButton(host, 20)
  if w.altButton then
    w.altButton:SetWidth(150)
    w.altButton:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 6, 24)
    w.altButton:SetScript("OnClick", function() pcall(ui.askBankAlt, not isBankAlt()) end)
    ui.tip(w.altButton, function() return isBankAlt() and "Bank alt" or "Set bank alt" end, function()
      if isBankAlt() then return readName() .. "'s bags and bank are shared as the guild bank. Click to stop sharing them." end
      return "Share this character's bags, bank and gold as the guild bank (it asks first)."
    end)
  end
  -- the Guild Bank view (BankView.lua), read-only, where the list goes: between the left list and the card, under
  -- the search; its tabs inside it down its right side. A click picks the item (its card offers Ask).
  if ns.bankView then
    local top = w.filterTop + 2
    local right = w.width - w.rightInset + 20 -- the list's area, with its scroll bar
    w.bankView = ns.bankView.new(host, { name = "FantasyForceBankView", width = right - w.left - 2, height = w.height + top - 24, tabsInside = true,
      search = w.search, onPick = function(e) ui.setPick(w, e.key) end, picked = function() return w.pick end,
      emptyText = "Nothing here." })
    if w.bankView then
      w.bankView.frame:SetPoint("TOPLEFT", host, "TOPLEFT", w.left, top)
      try(w.bankView.frame.SetFrameLevel, w.bankView.frame, num(try(w.list.GetFrameLevel, w.list), 1) + 5)
      w.bankView.frame:Hide()
    end
  end
  -- the view switch: an icon showing the view it switches to (a note: the list; the backpack: the Guild Bank view)
  w.view = ui.iconButton(host, bankWindow.VIEW_ICONS.list, 20, function() return w.listShown and "Guild Bank view" or "List" end,
    function()
      return w.listShown and "Show the items by kind, as slots: as the bank alt sees them at the bank."
        or "Show the items as a list, with their rarity, level and count."
    end, function()
      local st = ui.state()
      st.bankList = not st.bankList or nil
      w.offset = 0
      pcall(ui.render, w)
    end)
  if w.view then w.view:SetPoint("TOPLEFT", host, "TOPLEFT", 350, -4) end
  if not w.bankView and w.view then w.view:Hide() end
  ui.makeSortHeaders(w, host, "Count", "Most first; again for fewest first.", 378)
  -- the bank alt's Sort, at the right of the search row (BankSort.lua)
  if ns.bankSort then
    w.sortButton = ns.bankSort.makeButton(host, 24, 22, "FantasyForceSortTab")
    if w.sortButton then w.sortButton:SetPoint("TOPLEFT", host, "TOPLEFT", 482, -3) end
  end
end

function bankWindow.onLayout(w)
  if w.bankView and ns.bankView and ns.bankView.resize then
    local top = w.filterTop + 2
    local right = w.width - w.rightInset + 20
    ns.bankView.resize(w.bankView, right - w.left - 2, w.height + top - 24)
  end
end

bankWindow.VIEW_ICONS = { view = "Interface\\Buttons\\Button-Backpack-Up", list = "Interface\\Icons\\INV_Misc_Note_01" }

function bankWindow.after(w, data)
  -- the list's column headers and Groups belong to it; the view has its tabs
  ui.drawSortHeaders(w, w.listShown)
  local v = w.bankView
  if v then
    if w.viewEntries then
      v.frame:Show()
      ns.bankView.show(v, w.viewEntries)
    else
      v.frame:Hide()
    end
  end
  ui.drawMaster(w, data.masters or {})
  if w.altButton then
    w.altButton.text:SetText(isBankAlt() and ("Bank alt " .. ui.TICK) or "Set bank alt")
    if ui.canSetBankAlt() then w.altButton:Show() else w.altButton:Hide() end
  end
  if w.sortButton then
    if isBankAlt() then w.sortButton:Show() else w.sortButton:Hide() end
  end
  if w.view then
    local icon = bankWindow.VIEW_ICONS[w.listShown and "view" or "list"]
    w.view.icon:SetTexture(icon)
    w.view.hl:SetTexture(icon)
  end
  local entry
  for _, e in ipairs(w.items_ or {}) do
    if e.key == w.pick then entry = e break end
  end
  -- nothing picked yet: the first item shown (in the view, its tab's first)
  if not entry and w.viewEntries and v and v.tab then
    local fam = v.tab.families[1]
    entry = fam and fam.entries[1]
  end
  for _, d in ipairs(entry and {} or data.rows) do
    entry = (not d.header and not d.filler) and d or nil
    if entry then break end
  end
  local changed = (entry and entry.key) ~= w.pick
  w.pick = entry and entry.key or nil
  if changed then
    ui.draw(w)
    if w.viewEntries and v then ns.bankView.draw(v) end -- the picked slot lit
  end
  ui.drawDetail(w, (w.mineShown and bankWindow.describeMine or bankWindow.describe)(w, entry), (w.bank or w.mineShown) and "Pick an item." or "")
end

-- ---------------------------------------------------------- crafts window --

-- Every known recipe with who can make it: this account's characters and what guildmates shared.
-- Returns the recipe list, the professions with recipes, and the account groups (characters a
-- guildmate's addon shared together, so an online alt can be whispered for an offline crafter).
local function craftsIndex()
  local db = initDB()
  local list, byKey, profs, groups = {}, {}, {}, {}
  local function add(char, c, prof, skill, r, group, own)
    local key = asks.keyOf(prof, r)
    local e = byKey[key]
    if not e then
      e = { key = key, prof = prof, id = r.id, item = r.item, name = r.name, crafters = {}, seen = {} }
      byKey[key] = e
      list[#list + 1] = e
      profs[prof] = true
    end
    if not e.item and r.item then e.item = r.item end
    if not e.name and r.name then e.name = r.name end
    if not e.seen[char] then
      e.seen[char] = true
      e.crafters[#e.crafters + 1] = { name = char, class = str(c.class), skill = skill, group = group, own = own }
    end
  end
  local function addCrafter(char, c, group, own)
    if type(c) ~= "table" or type(c.professions) ~= "table" then return end
    for prof, p in pairs(c.professions) do
      if type(p) == "table" and type(p.recipes) == "table" then
        for _, r in ipairs(p.recipes) do
          if type(r) == "table" then add(char, c, prof, num(p.skill, 0), r, group, own) end
        end
      end
    end
  end
  if Sync then
    for name, rec in pairs(db.characters) do addCrafter(name, Sync.crafterFromCharacter(rec), nil, true) end
  end
  for name, c in pairs(db.shared.crafters) do
    if type(c) == "table" and not db.characters[name] then
      local group = str(c.by) ~= "" and c.by or name
      groups[group] = groups[group] or { group }
      if name ~= group then table.insert(groups[group], name) end
      addCrafter(name, c, group, false)
    end
  end
  local profList = {}
  for p in pairs(profs) do profList[#profList + 1] = p end
  table.sort(profList)
  return list, profList, groups, byKey
end

local function recipeName(e)
  if e.resolved then return e.resolved end
  local n = e.name or (e.id and H.spellName(e.id)) or (e.item and H.itemName(e.item))
  if n then
    e.resolved = n
    return n
  end
  return e.id and ("Recipe " .. e.id) or ("Item " .. str(e.item))
end

-- Crafting, in the same shape as the Bank: the professions on the left with their icons and recipe counts,
-- the recipes in the middle under their categories, each with its icon and how many can make it, and the
-- picked recipe on the right: what it takes, and everyone who can make it, online first, each with Whisper.
-- Search (recipes and crafters) and Online above the list.
local craftsWindow = ui.md({ key = "Crafts", nameWidth = 236, searchWidth = 132, masterKey = "craftProf", pickKey = "craftPick" })

-- The professions' spells (their icons in the game) and icon paths to fall back on.
craftsWindow.PROFS = {
  Alchemy = { 2259, "Trade_Alchemy" }, Blacksmithing = { 2018, "Trade_BlackSmithing" },
  Enchanting = { 7411, "Trade_Engraving" }, Engineering = { 4036, "Trade_Engineering" },
  Leatherworking = { 2108, "INV_Misc_ArmorKit_17" }, Tailoring = { 3908, "Trade_Tailoring" },
  Cooking = { 2550, "INV_Misc_Food_15" }, ["First Aid"] = { 3273, "Spell_Holy_SealOfSacrifice" },
  Mining = { 2575, "Trade_Mining" }, Herbalism = { 2366, "Spell_Nature_NatureTouchGrow" },
  Skinning = { 8613, "INV_Misc_Pelt_Wolf_01" }, Fishing = { 7620, "Trade_Fishing" },
}
craftsWindow.ALL_ICON = "Interface\\Icons\\INV_Misc_Book_09"
craftsWindow.REQUEST_ICON = "Interface\\Icons\\INV_Misc_Note_01"
craftsWindow.MATS_ICON = ui.TICK

function craftsWindow.profIcon(prof)
  local p = craftsWindow.PROFS[prof]
  if not p then return QUESTION_ICON end
  return try(C_Spell and C_Spell.GetSpellTexture, p[1]) or try(GetSpellTexture, p[1]) or ("Interface\\Icons\\" .. p[2])
end

function craftsWindow.category(e)
  if not e.cat then e.cat = ui.category(e.item, recipeName(e)) end
  return e.cat
end

-- Who can make a recipe, online first (then those with an alt online to whisper), then by skill.
function craftsWindow.who(e, online, groups)
  local who = {}
  for _, c in ipairs(e.crafters) do
    local via
    if not online[c.name] and not c.own and c.group then
      for _, other in ipairs(groups[c.group] or {}) do
        if other ~= c.name and online[other] then via = other break end
      end
    end
    who[#who + 1] = { name = c.name, class = c.class, skill = c.skill, online = online[c.name] and true or false, via = via }
  end
  table.sort(who, function(a, b)
    local ra = a.online and 2 or a.via and 1 or 0
    local rb = b.online and 2 or b.via and 1 or 0
    if ra ~= rb then return ra > rb end
    if a.skill ~= b.skill then return a.skill > b.skill end
    return a.name < b.name
  end)
  return who
end

-- What a recipe takes: as recorded with this account's recipes, else as the game describes it.
function craftsWindow.reagents(e)
  if e.reagents ~= nil then return e.reagents or nil end
  local found
  for _, rec in pairs(initDB().characters) do
    local list = type(rec) == "table" and type(rec.recipes) == "table" and rec.recipes[e.prof]
    for _, r in ipairs(type(list) == "table" and list or {}) do
      if type(r) == "table" and type(r.reagents) == "table" and ((e.id and r.id == e.id) or (e.item and r.item == e.item)) then
        found = r.reagents
        break
      end
    end
    if found then break end
  end
  if not found and e.id and C_TradeSkillUI then found = schematicReagents(try(C_TradeSkillUI.GetRecipeSchematic, e.id, false)) end
  e.reagents = found or false
  return found
end

function craftsWindow.build(w)
  if not ui.crafts then
    local list, profs, groups, byKey = craftsIndex()
    ui.crafts = { list = list, profs = profs, groups = groups, byKey = byKey }
  end
  ui.loadState(w)
  if asks.pointed then w.master, w.offset, asks.pointed = asks.REQ, 0, nil end
  if w.master == asks.REQ then asks.seeAll() end -- the requests are in front of you: nothing's missed now
  local idx = ui.crafts
  local known, counts = { [asks.REQ] = true }, { All = 0 }
  for _, p in ipairs(idx.profs) do known[p] = true end
  if w.master and not known[w.master] then w.master = nil end
  local out = { rows = {}, filters = {}, footer = "", empty = "No recipes yet. Open your professions once.", masters = {} }
  local online, search = H.onlineNames(), searchText(w)
  local shown, crafterNames = {}, {}
  for _, e in ipairs(idx.list) do
    counts[e.prof] = (counts[e.prof] or 0) + 1
    counts.All = counts.All + 1
    if w.master == nil or w.master == e.prof then
      local name = recipeName(e)
      local who = craftsWindow.who(e, online, idx.groups)
      local match = search == "" or name:lower():find(search, 1, true)
      if not match then
        for _, c in ipairs(who) do
          if c.name:lower():find(search, 1, true) then match = true break end
        end
      end
      local anyOn = who[1] and (who[1].online or who[1].via) and true or false
      if match and (not w.onlineOnly or anyOn) then
        shown[#shown + 1] = { e = e, key = e.key, name = name, who = who, on = anyOn, tie = e.prof }
        for _, c in ipairs(who) do crafterNames[c.name] = true end
      end
    end
  end
  local view = asks.view()
  out.masters[1] = { value = asks.REQ, label = "Requests", count = #view.forYou, icon = craftsWindow.REQUEST_ICON }
  -- asking and looking up are two jobs: the recipes under a heading of their own
  out.masters[2] = { head = true, label = "Recipes" }
  out.masters[3] = { value = nil, label = "All", count = counts.All, icon = craftsWindow.ALL_ICON }
  for _, p in ipairs(idx.profs) do
    out.masters[#out.masters + 1] = { value = p, label = p, count = counts[p], icon = craftsWindow.profIcon(p) }
  end
  if w.master == asks.REQ then return craftsWindow.requestRows(w, view, out) end
  ui.arrange(w, shown, function(d) return craftsWindow.category(d.e) end, out, function(list)
    for _, d in ipairs(list) do out.rows[#out.rows + 1] = d end
  end)
  w.items_ = shown
  if #idx.list > 0 and #shown == 0 then out.empty = "Nothing matches." end
  local n = 0
  for _ in pairs(crafterNames) do n = n + 1 end
  out.footer = #shown .. (#shown == 1 and " recipe, " or " recipes, ") .. n .. (n == 1 and " crafter" or " crafters")
  return out
end

local function recipeLink(e)
  return (e.item and H.itemLink(e.item)) or (e.id and H.spellLink(e.id)) or nil
end

local function recipeIcon(e)
  return (e.item and H.itemIcon(e.item)) or (e.id and H.spellIcon(e.id)) or QUESTION_ICON
end

function craftsWindow.fill(w, row, d)
  if d.header then
    row.label:SetWidth(w.nameWidth)
    ui.fillCells(w, row, nil)
    return ui.fillHeader(row, d)
  end
  local e = d.e
  row.icon:ClearAllPoints()
  row.icon:SetPoint("LEFT", row, "LEFT", 14, 0)
  row.icon:SetTexture(recipeIcon(e))
  if d.req then
    ui.fillCells(w, row, nil)
    return craftsWindow.fillRequest(w, row, d)
  end
  row.label:SetWidth(w.nameWidth)
  row.label:SetText(d.name)
  if e.item then row.label:SetTextColor(H.itemQualityColor(e.item)) else row.label:SetTextColor(gameColor("HIGHLIGHT")) end
  row.right:SetText("")
  ui.fillCells(w, row, ui.itemCells(e.item,
    (d.on and ONLINE_ICON or "") .. (d.on and gameColor("HIGHLIGHT", true) or ui.quiet(true)) .. #d.who .. "|r"))
  row.picked = w.pick == e.key
end

-- What a recipe sorts by: its made item's rarity or level, or how many can make it.
function craftsWindow.sortValue(d, key)
  if key == "count" then return #d.who end
  return ui.itemSortValue(d.e.item, key)
end

function craftsWindow.enter(w, row, d)
  if d.header then return end
  if d.req then return craftsWindow.enterRequest(row, d) end
  local tt = recipeTooltip(row, d.e.item, d.e.id, d.name)
  if tt then try(tt.Show, tt) end
end

-- A category opens or closes; a recipe (or a request) shows on the right (shift-click links it).
function craftsWindow.click(w, d)
  if d.header then return ui.toggleHeader(w, d) end
  if H.shiftDown() then
    H.linkInChat(recipeLink(d.e))
    return
  end
  if d.req then
    w.reqPick = d.key
    if w.detail then w.detail.offset = 0 end
    pcall(ui.render, w)
    return
  end
  ui.setPick(w, d.e.key)
end

function craftsWindow.isEmpty()
  return next(initDB().shared.crafters) == nil
end

-- A crafter's level, from what guildmates shared or this account's own record.
function craftsWindow.level(name)
  local e = mainIndex()[name]
  if e and type(e.char) == "table" and num(e.char.level, 0) > 0 then return e.char.level end
  local rec = initDB().characters[name]
  return type(rec) == "table" and rec.level or nil
end

-- The picked recipe on the right: what it takes, then who can make it.
function craftsWindow.describe(w, e)
  if not e then return nil end
  local lines = {}
  local reagents = craftsWindow.reagents(e)
  if reagents then
    lines[#lines + 1] = { head = true, text = "Reagents" }
    for _, g in ipairs(reagents) do
      local n = (g.item and H.itemName(g.item)) or str(g.name)
      lines[#lines + 1] = { icon = (g.item and H.itemIcon(g.item)) or QUESTION_ICON,
        text = n .. ui.quiet(true) .. " x" .. num(g.count, 1) .. "|r" }
    end
  end
  -- this character's request for it, if any: its state and Cancel; else Request by the crafters (when someone
  -- off this account can make it)
  local id = Sync and Sync.craftRequestId(readName(), e.key)
  local mine = id and initDB().requests[id]
  local asked = Sync and Sync.requestActive(mine, time())
  local others = false
  for _, c in ipairs(e.crafters) do if not c.own then others = true end end
  if asked then
    lines[#lines + 1] = { text = gameColor("GREEN", true) .. "Requested|r" .. (num(mine.qty, 1) > 1 and (" x" .. mine.qty) or ""),
      button = { label = "Cancel", tip = "Take your request off everyone's list.", onClick = function() asks.set(id, "cancelled") end } }
    lines[#lines + 1] = { text = mine.claimer and (mine.claimer .. " will make it") or "Waiting for a crafter", color = "GRAY" }
  elseif others then
    -- Request where Cancel shows once asked, so the crafters' heading keeps its columns' place
    lines[#lines + 1] = { text = "Want it made?", color = "GRAY", button = { label = "Request",
      tip = "Ask the guild's crafters to make it for you.", onClick = function() craftsWindow.openForm(w, e) end } }
  end
  -- Track mats, beside Request: its reagents on the tracker by the quest tracker (MatTrack.lua)
  local track = craftsWindow.trackLine and craftsWindow.trackLine(w, e)
  if track then lines[#lines + 1] = track end
  lines[#lines + 1] = { head = true, text = "Crafters", a = "Level", b = "Skill" }
  -- the whisper Whisper writes: "Could you make [Thorium Grenade] x10?" (the count when you've asked for some)
  local ask = "Could you make " .. (recipeLink(e) or ui.itemText(nil, recipeName(e)))
    .. ((asked and num(mine.qty, 1) > 1) and (" x" .. mine.qty) or "")
  for _, c in ipairs(craftsWindow.who(e, H.onlineNames(), ui.crafts and ui.crafts.groups or {})) do
    local color = c.online and ui.nameHex(c.class) or c.via and gameColor("HIGHLIGHT", true) or ui.quiet(true)
    local lvl = craftsWindow.level(c.name)
    lines[#lines + 1] = { text = ((c.online or c.via) and ONLINE_ICON or "") .. color .. c.name .. "|r",
      a = lvl and tostring(lvl) or "", b = tostring(c.skill), crafter = c,
      button = { label = "Whisper", icon = ui.WHISPER_ICON, enabled = (c.online or c.via) and c.name ~= readName() and true or false,
        tip = c.via and ("On " .. c.via .. ", online") or (not c.online and "Offline" or ("To " .. c.name .. ", already written: edit it, then press Enter.")),
        onClick = function() H.whisper(c.via or c.name, ask .. (c.via and (" on " .. c.name) or "") .. "?") end } }
  end
  return { item = e.item, spell = e.id, icon = recipeIcon(e), name = recipeName(e), link = recipeLink(e),
    color = e.item and { H.itemQualityColor(e.item) } or nil, sub = e.prof .. ", " .. craftsWindow.category(e), lines = lines }
end

function craftsWindow.make(w, host)
  ui.makeMasterDetail(w, host)
  w.onlineOnly = ui.state().craftOnline and true or false
  w.onlineBox = ui.check(host, 264, -2, "Online", function(on)
    w.onlineOnly, w.offset = on, 0
    ui.state().craftOnline = on or nil
    pcall(ui.render, w)
  end, "Only recipes someone online can make (on Requests: whoever asked is online).")
  ui.makeSortHeaders(w, host, "Crafters", "Most crafters first; again for fewest first.", 332)
  if ns.tradeLedger then
    w.ledgerButton = ui.button(host, 406, -3, 92, "Trade Ledger", function() ns.tradeLedger.toggle() end,
      "Open the Trade Ledger to review player mats and return leftovers.")
    if w.ledgerButton then w.ledgerButton:SetHeight(20) end
  end
  ui.layoutSortHeaders(w)
  w.newRequest = ui.button(host, w.left + 2, -27, 110, "New request", function() craftsWindow.openWizard(w, nil) end,
    "Ask the guild's crafters for something: pick a recipe, who makes it, and how many.")
  if w.newRequest then
    w.newRequest:SetHeight(20) -- where the column labels are on the other lists, clear of the line under them
    w.newRequest:Hide()
  end
  w.showHidden = false
  w.hiddenBox = ui.check(host, w.left + 120, -27, "Show hidden (0)", function(on)
    w.showHidden = on
    w.offset = 0
    pcall(ui.render, w)
  end, "Show requests hidden on this account so you can review or unhide them.")
  if w.hiddenBox then
    w.hiddenBox:SetSize(20, 20)
    w.hiddenBox:Hide()
  end
  host:HookScript("OnShow", function() if w.wizard then w.wizard:Hide() end end)
end

-- After each redraw: the professions, and the picked recipe (remembered; else the first one shown), or on
-- Requests the picked request.
function craftsWindow.after(w, data)
  ui.drawMaster(w, data.masters or {})
  ui.drawSortHeaders(w, w.master ~= asks.REQ)
  if w.newRequest then if w.master == asks.REQ then w.newRequest:Show() else w.newRequest:Hide() end end
  if w.hiddenBox then
    local hc = num(data.hiddenCount, 0)
    if w.master == asks.REQ and (hc > 0 or w.showHidden) then
      w.hiddenBox.label:SetText("Show hidden (" .. hc .. ")")
      try(w.hiddenBox.SetHitRectInsets, w.hiddenBox, 0, -(num(try(w.hiddenBox.label.GetStringWidth, w.hiddenBox.label), 80) + 2), 0, 0)
      w.hiddenBox:SetChecked(w.showHidden and true or false)
      w.hiddenBox:Show()
    else
      w.hiddenBox:Hide()
    end
  end
  if w.onlineBox then w.onlineBox:SetChecked(w.onlineOnly and true or false) end
  local field = w.master == asks.REQ and "reqPick" or "pick"
  local picked
  for _, d in ipairs(w.items_ or {}) do
    if d.key == w[field] then picked = d break end
  end
  if not picked then
    for _, d in ipairs(data.rows) do
      if not d.header then picked = d break end
    end
  end
  local key = picked and picked.key or nil
  local changed = key ~= w[field]
  w[field] = key
  if changed then ui.draw(w) end
  if field == "reqPick" then
    ui.drawDetail(w, picked and craftsWindow.describeRequest(w, picked), "No requests now.")
  else
    ui.drawDetail(w, craftsWindow.describe(w, picked and picked.e), "Pick a recipe.")
  end
end

-- ---------------------------------------------------------- craft requests --
-- The Requests source at the top of the Crafting tab's left list: what this account's characters can make
-- (open ones under For you, taken ones under Being made) and its own requests (Yours). Picking one shows it on
-- the right with what can be done: I'll make it, Whisper, and for the asker Cancel and Done.

-- A request's recipe as a Crafting entry (the index's, else made from the request).
function craftsWindow.entryFor(r)
  local byKey = ui.crafts and ui.crafts.byKey or {}
  return byKey[r.key] or { key = r.key, prof = r.prof, id = r.spell, item = r.item, name = r.name, crafters = {} }
end

asks.nameOf = function(r) return recipeName(craftsWindow.entryFor(r)) end
asks.redrawCrafts = function()
  if craftsWindow.frame and ui.visible(craftsWindow.frame) then pcall(ui.render, craftsWindow) end
end

function craftsWindow.shortAgo(t)
  local s = math.max(0, time() - num(t, 0))
  if s < 3600 then return math.max(1, floor(s / 60)) .. "m" end
  if s < 86400 then return floor(s / 3600) .. "h" end
  return floor(s / 86400) .. "d"
end

craftsWindow.REQUEST_GROUPS = { { "forYou", "For you" }, { "others", "For others" }, { "taken", "Being made" }, { "mine", "Yours" } }

function craftsWindow.requestRows(w, view, out)
  local online, search = H.onlineNames(), searchText(w)
  local shown = {}
  local groups = {}
  for i, g in ipairs(craftsWindow.REQUEST_GROUPS) do groups[i] = g end
  if w.showHidden and #(view.hidden or {}) > 0 then
    groups[#groups + 1] = { "hidden", "Hidden" }
  end
  for _, g in ipairs(groups) do
    local list = {}
    for _, x in ipairs(view[g[1]] or {}) do
      local r, e = x.r, craftsWindow.entryFor(x.r)
      local name = recipeName(e)
      local hay = (name .. " " .. r.asker .. " " .. str(r.claimer)):lower()
      local isHidden = g[1] == "hidden"
      local mine = g[1] == "mine" or (isHidden and asks.mine(r))
      if (search == "" or hay:find(search, 1, true)) and (isHidden or not w.onlineOnly or mine or online[r.asker]) then
        list[#list + 1] = { e = e, req = r, id = x.id, key = "req:" .. x.id, name = name, mine = mine, on = online[r.asker] and true or false,
          others = (g[1] == "others" or (isHidden and x.group == "others")) or nil, hidden = isHidden or nil }
      end
    end
    if #list > 0 then
      out.rows[#out.rows + 1] = { header = true, cat = g[2], count = #list, collapsed = w.collapsed[g[2]] and true or false }
      for _, d in ipairs(list) do
        if not w.collapsed[g[2]] then out.rows[#out.rows + 1] = d end
        shown[#shown + 1] = d
      end
    end
  end
  w.items_ = shown
  local hiddenCount = #(view.hidden or {})
  out.hiddenCount = hiddenCount
  local any = #view.forYou + #(view.others or {}) + #view.taken + #view.mine > 0
  if any or (w.showHidden and hiddenCount > 0) then
    out.empty = "Nothing matches."
  elseif hiddenCount > 0 then
    out.empty = "No visible craft requests (" .. hiddenCount .. " hidden)."
  else
    out.empty = "No craft requests. Press New request to ask for one."
  end
  out.footer = #shown .. (#shown == 1 and " request" or " requests")
  return out
end

-- A row: the recipe (x how many, a tick when they have the mats); on the right who asked (online dot, class
-- colour, how long ago), or who's making it, or for your own, waiting.
function craftsWindow.fillRequest(w, row, d)
  local r = d.req
  row.label:SetWidth(w.nameWidth - 70)
  row.label:SetText(d.name .. (num(r.qty, 1) > 1 and (ui.quiet(true) .. " x" .. r.qty .. "|r") or "")
    .. (r.mats and (" " .. craftsWindow.MATS_ICON) or ""))
  if d.hidden or d.others then row.label:SetTextColor(ui.quiet())
  elseif d.e.item then row.label:SetTextColor(H.itemQualityColor(d.e.item)) else row.label:SetTextColor(gameColor("HIGHLIGHT")) end
  local gray = ui.quiet(true)
  local right
  if d.hidden then
    right = gray .. "hidden|r"
  elseif r.state == "done" then
    right = gray .. ((asks.thanked and asks.thanked(d.id, r)) and "thanked|r" or ("made by|r " .. str(r.claimer)))
  elseif r.state == "claimed" then
    right = gray .. "by|r " .. (r.claimer == readName() and "you" or str(r.claimer))
  elseif d.mine then
    right = gray .. (r.to and ("to " .. r.to) or "waiting") .. "|r"
  elseif d.others then
    right = gray .. "to " .. str(r.to) .. "|r"
  else
    right = (d.on and ONLINE_ICON or "") .. ui.nameHex(r.class) .. r.asker .. "|r " .. gray .. craftsWindow.shortAgo(r.created) .. "|r"
  end
  row.right:SetText(right)
  row.picked = w.reqPick == d.key
end

-- What a request says, for its row's tooltip and the detail: who asked when, how many, mats, who's on it.
function craftsWindow.requestFacts(r)
  return {
    "Asked by " .. ui.nameHex(r.class) .. r.asker .. "|r, " .. H.ago(r.created),
    num(r.qty, 1) .. (r.mats and ", has the mats" or ", needs the mats"),
    r.claimer and (r.claimer .. (r.state == "done" and " made it" or " will make it")) or "Nobody on it yet",
  }
end

function craftsWindow.enterRequest(row, d)
  local tt = GameTooltip
  if not tt then return end
  try(tt.SetOwner, tt, row, "ANCHOR_RIGHT")
  try(tt.SetText, tt, d.name)
  local r, g, b = gameColor("HIGHLIGHT")
  for _, line in ipairs(craftsWindow.requestFacts(d.req)) do try(tt.AddLine, tt, line, r, g, b, true) end
  if str(d.req.note) ~= "" then try(tt.AddLine, tt, "\"" .. d.req.note .. "\"", 1, 0.82, 0, true) end
  try(tt.Show, tt)
end

-- The picked request on the right.
function craftsWindow.describeRequest(w, d)
  local r, e, id = d.req, d.e, d.id
  local online = H.onlineNames()
  local facts = craftsWindow.requestFacts(r)
  local lines = {}
  local asker = (online[r.asker] and ONLINE_ICON or "") .. ui.nameHex(r.class) .. r.asker .. "|r"
  -- the whisper Whisper writes: an offer when you can make it, else a start on a question
  local it = (recipeLink(e) or ui.itemText(nil, d.name)) .. (num(r.qty, 1) > 1 and (" x" .. r.qty) or "")
  local canMake = false
  for _, c in ipairs(e.crafters or {}) do if c.own then canMake = true end end
  local text = canMake and ("I can make " .. it .. " for you.") or ("About your request for " .. it .. ": ")
  lines[#lines + 1] = { text = d.mine and ("Asked by " .. asker) or asker,
    button = not d.mine and { label = "Whisper", icon = ui.WHISPER_ICON,
      enabled = (online[r.asker] and r.asker ~= readName()) and true or false,
      tip = not online[r.asker] and "Offline" or ("To " .. r.asker .. ", already written: edit it, then press Enter."),
      onClick = function() H.whisper(r.asker, text) end } or nil }
  lines[#lines + 1] = { text = facts[2] }
  if str(r.note) ~= "" then lines[#lines + 1] = { text = "\"" .. r.note .. "\"", color = "GRAY" } end
  if r.to and r.state == "open" then
    lines[#lines + 1] = { text = "Asked of " .. r.to, color = "GRAY",
      button = d.mine and { label = "Ask anyone", width = 80, tip = "Let everyone who can make it see it, not only " .. r.to .. ".",
        onClick = function() asks.askAnyone(id) end } or nil }
  end
  local hidden = d.hidden or asks.isHidden(id, r)
  if hidden then
    lines[#lines + 1] = { text = facts[3], color = (r.state == "claimed" or r.state == "done") and "GREEN" or "GRAY" }
    lines[#lines + 1] = { text = "Hidden on this account", color = "GRAY",
      button = { label = "Unhide", width = 80, tip = "Restore this request to your Requests list.",
        onClick = function() asks.unhide(id) end } }
  elseif r.state == "done" then -- its crafter marked it made: Thank them (Favors.lua), once
    if asks.thanked and asks.thanked(id, r) then
      lines[#lines + 1] = { text = "Thanked", color = "GRAY",
        button = { label = "Hide", width = 80, tip = "Hide this completed request from your list.",
          onClick = function() asks.hide(id) end } }
    else
      lines[#lines + 1] = { text = facts[3] .. ".", color = "GREEN",
        button = asks.canThank and asks.canThank(id) and { label = "Thank",
          tip = "Give " .. str(r.claimer) .. " 2 Force Favors for it.", onClick = function() asks.thank(id) end } or nil }
      lines[#lines + 1] = { text = "", button = { label = "Hide", width = 80,
        tip = "Hide this completed request from your list.", onClick = function() asks.hide(id) end } }
    end
  elseif d.mine then
    lines[#lines + 1] = { text = facts[3], color = r.claimer and "GREEN" or "GRAY",
      button = { label = "Cancel", tip = "Take it off everyone's list.", onClick = function() asks.set(id, "cancelled") end } }
    lines[#lines + 1] = { text = "", button = { label = "Done", tip = "You got it: take it off everyone's list.",
      onClick = function() asks.set(id, "done") end } }
  elseif r.state == "open" then
    local directToMe = r.to ~= nil and initDB().characters[r.to] ~= nil
    lines[#lines + 1] = { text = facts[3], color = "GRAY", button = { label = "I'll make it", width = 80,
      tip = "Tell the guild you'll make it; " .. r.asker .. " gets a line.", onClick = function() asks.set(id, "claimed") end } }
    if directToMe then
      lines[#lines + 1] = { text = "", button = { label = "Decline", width = 80,
        tip = "Pass on this request - opens it to other guild crafters and hides it from your list.",
        onClick = function() asks.decline(id) end } }
      lines[#lines + 1] = { text = "", button = { label = "Hide", width = 80,
        tip = "Hide this request on your account only without opening it to other crafters.",
        onClick = function() asks.hide(id) end } }
    else
      lines[#lines + 1] = { text = "", button = { label = "Hide", width = 80,
        tip = "Hide this request from your list and alerts.",
        onClick = function() asks.hide(id) end } }
    end
  elseif r.claimer and initDB().characters[r.claimer] then
    lines[#lines + 1] = { text = r.claimer == readName() and "You'll make it" or (r.claimer .. " will make it"), color = "GREEN",
      button = { label = "Made it", width = 80, tip = "You made it: takes it off everyone's list; " .. r.asker .. " gets a line.",
        onClick = function() asks.set(id, "done") end } }
    lines[#lines + 1] = { text = "", button = { label = "Unclaim", width = 80,
      tip = "Release this request back to the guild so another crafter can make it.",
      onClick = function() asks.unclaim(id) end } }
  else
    lines[#lines + 1] = { text = facts[3], color = "GREEN",
      button = { label = "Hide", width = 80, tip = "Hide this request from your list.",
        onClick = function() asks.hide(id) end } }
  end
  return { item = e.item, spell = e.id, icon = recipeIcon(e), name = d.name, link = recipeLink(e),
    color = e.item and { H.itemQualityColor(e.item) } or nil, sub = e.prof .. ", " .. craftsWindow.shortAgo(r.created) .. " ago",
    lines = lines }
end

-- ------------------------------------------------------------- the request wizard --
-- New request, in three steps on a small dialog of ours over the detail pane (the lists beside it stay usable):
-- 1 Recipe (what someone else in the guild can make: search and a row of professions; online crafters first),
-- 2 Crafter (anyone who can make it, or one of them), 3 Details (how many, I have mats, a note), then Send.
-- When you've already asked for that recipe, Send says Update request and changes it. A recipe's Request
-- button opens it on step 2 with that recipe picked. Back keeps every choice.
craftsWindow.STEPS = { "Recipe", "Crafter", "Details" }
craftsWindow.WIZ_W, craftsWindow.WIZ_ROW, craftsWindow.WIZ_QTY = 242, 18, 200

function craftsWindow.index()
  if not ui.crafts then
    local list, profs, groups, byKey = craftsIndex()
    ui.crafts = { list = list, profs = profs, groups = groups, byKey = byKey }
  end
  return ui.crafts
end

-- Every recipe someone off this account can make (search, profession), online crafters first, then by name.
function craftsWindow.wizRecipes(s)
  local online, out = H.onlineNames(), {}
  local search = str(s.search):lower()
  for _, e in ipairs(craftsWindow.index().list) do
    local n, on = 0, false
    for _, c in ipairs(e.crafters) do
      if not c.own then
        n = n + 1
        if online[c.name] then on = true end
      end
    end
    local name = recipeName(e)
    if n > 0 and (not s.prof or e.prof == s.prof) and (search == "" or name:lower():find(search, 1, true)) then
      out[#out + 1] = { e = e, name = name, count = n, on = on }
    end
  end
  table.sort(out, function(a, b)
    if a.on ~= b.on then return a.on end
    if a.name ~= b.name then return a.name < b.name end
    return a.e.key < b.e.key
  end)
  return out
end

-- Who else can make it (not this account's characters), online first.
function craftsWindow.wizCrafters(e)
  local out, own = {}, initDB().characters
  for _, c in ipairs(craftsWindow.who(e, H.onlineNames(), craftsWindow.index().groups or {})) do
    if not own[c.name] then out[#out + 1] = c end
  end
  return out
end

-- "Thorium Grenade x10, mats ready, to Pip Ashwhistle" / "... to anyone who can make it".
function craftsWindow.wizSummary(s, e)
  if not e then return "" end
  return recipeName(e) .. " x" .. s.qty .. (s.mats and ", mats ready" or ", needs mats")
    .. ", to " .. (s.to or "anyone who can make it")
end

-- This character's open request for a recipe, if any.
function craftsWindow.myRequest(key)
  if not Sync or not key then return nil end
  local id = Sync.craftRequestId(readName(), key)
  local r = initDB().requests[id]
  if Sync.requestActive(r, time()) and asks.mine(r) then return id, r end
  return nil
end

local function wizRow(p, i)
  local row = p.rows[i]
  if row then return row end
  row = newFrame("Button", nil, p)
  if not row then return nil end
  row:SetSize(craftsWindow.WIZ_W - 16, craftsWindow.WIZ_ROW)
  ui.lookRow(row)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(16, 16)
  row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
  row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.text:SetJustifyH("LEFT")
  try(row.text.SetWordWrap, row.text, false)
  row.label = row.text -- (ui.markRow's name for it)
  row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.right:SetPoint("RIGHT", row, "RIGHT", -6, 0)
  row.right:SetJustifyH("RIGHT")
  row:SetScript("OnClick", function(self) if self.pick then pcall(self.pick) end end)
  row:SetScript("OnEnter", function(self)
    local tt = GameTooltip
    if not tt or not self.tipTitle then return end
    try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
    try(tt.SetText, tt, self.tipTitle)
    if self.tipText then
      local r, g, b = gameColor("HIGHLIGHT")
      try(tt.AddLine, tt, self.tipText, r, g, b, true)
    end
    try(tt.Show, tt)
  end)
  row:SetScript("OnLeave", H.hideTooltip)
  try(row.EnableMouseWheel, row, true)
  row:SetScript("OnMouseWheel", function(_, delta) craftsWindow.wizScroll(p.w, -delta * 3) end)
  p.rows[i] = row
  return row
end

function craftsWindow.wizScroll(w, by)
  local s = w.wiz
  if not s then return end
  s.offset = math.max(0, num(s.offset, 0) + by)
  pcall(craftsWindow.wizDraw, w)
end

-- Builds the dialog once.
function craftsWindow.wizMake(w)
  if w.wizard then return w.wizard end
  local W = craftsWindow.WIZ_W
  -- the card's own size and place: it's shown over it (never a local H here: that hides the helpers, H.hideTooltip)
  local tall = math.max(300, num(w.height, 460) - 22)
  local p = ui.popup(w.frame, W, tall)
  if not p then return nil end
  p.w, p.rows, p.H = w, {}, tall
  p.title:SetText("New request")
  p:HookScript("OnHide", H.hideTooltip) -- a tooltip of one of its buttons goes with it
  -- the recipes and crafters are a list to read: dark under them, as the window's lists are (shown on those steps)
  p.listBack = p:CreateTexture(nil, "BACKGROUND", nil, -5)
  ui.paint(p.listBack, ui.LOOK.list.fill)
  try(p.EnableMouseWheel, p, true)
  p:SetScript("OnMouseWheel", function(_, delta) craftsWindow.wizScroll(w, -delta * 3) end)
  -- the step strip: 1 Recipe, 2 Crafter, 3 Details (a step already reached can be clicked)
  p.steps = {}
  for i, label in ipairs(craftsWindow.STEPS) do
    local b = newFrame("Button", nil, p)
    b:SetSize(72, 16)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", 12 + (i - 1) * 76, -30)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.text:SetPoint("LEFT", b, "LEFT", 0, 0)
    b.text:SetText(i .. " " .. label)
    b:SetScript("OnClick", function()
      local s = w.wiz
      if s and i <= num(s.reached, 1) and (i == 1 or s.key) then s.step, s.offset = i, 0 pcall(craftsWindow.wizDraw, w) end
    end)
    p.steps[i] = b
  end
  p.line = p:CreateTexture(nil, "ARTWORK")
  p.line:SetSize(W - 20, 1)
  p.line:SetPoint("TOPLEFT", p, "TOPLEFT", 10, -48)
  ui.paint(p.line, ui.LOOK.divider)
  -- step 1: search and the professions
  p.search = newFrame("EditBox", nil, p, "SearchBoxTemplate") or ui.inputBox(p, 14, -54, W - 30, 40, "Recipe names.", "Search")
  if p.search then
    p.search:ClearAllPoints()
    p.search:SetSize(W - 30, 20)
    p.search:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -54)
    try(p.search.SetAutoFocus, p.search, false)
    local function changed()
      local s = w.wiz
      if not s then return end
      s.search, s.offset = str(try(p.search.GetText, p.search)), 0
      pcall(craftsWindow.wizDraw, w)
    end
    if p.search.HookScript then p.search:HookScript("OnTextChanged", changed) else p.search:SetScript("OnTextChanged", changed) end
  end
  p.profs = {}
  -- step 2: the note when nobody's online
  p.nobody = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"))
  p.nobody:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -54)
  p.nobody:SetWidth(W - 24)
  p.nobody:SetJustifyH("LEFT")
  p.nobody:SetText("Nobody online now: they'll see it when they log in.")
  -- step 3: how many (- and +), I have mats, a note, the summary
  p.qtyLabel = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  p.qtyLabel:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -61)
  p.qtyLabel:SetText("How many")
  local function setQty(v)
    local s = w.wiz
    if not s then return end
    s.qty = math.max(1, math.min(craftsWindow.WIZ_QTY, floor(num(v, 1))))
    pcall(craftsWindow.wizDraw, w)
  end
  p.minus = ui.button(p, 76, -56, 22, "-", function() setQty((w.wiz and w.wiz.qty or 1) - 1) end, "One fewer.")
  p.qty = ui.inputBox(p, 104, -56, 34, 3, "How many you'd like, 1 to " .. craftsWindow.WIZ_QTY .. ".", "How many")
  if p.qty then
    try(p.qty.SetNumeric, p.qty, true)
    try(p.qty.SetJustifyH, p.qty, "CENTER")
    p.qty:SetScript("OnTextChanged", function(self, user)
      if user and w.wiz then
        local v = tonumber(str(try(self.GetText, self)))
        if v then w.wiz.qty = math.max(1, math.min(craftsWindow.WIZ_QTY, floor(v))) pcall(craftsWindow.wizSummaryDraw, w) end
      end
    end)
    p.qty:SetScript("OnEditFocusLost", function() setQty(w.wiz and w.wiz.qty or 1) end)
  end
  p.plus = ui.button(p, 144, -56, 22, "+", function() setQty((w.wiz and w.wiz.qty or 1) + 1) end, "One more.")
  p.mats = ui.check(p, 10, -84, "I have mats", function(on)
    if w.wiz then w.wiz.mats = on pcall(craftsWindow.wizSummaryDraw, w) end
  end, "You'll send or bring the materials.")
  p.noteLabel = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  p.noteLabel:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -116)
  p.noteLabel:SetText("Note")
  p.note = ui.inputBox(p, 16, -132, W - 32, Sync and Sync.NOTE_MAX or 60, "Optional, a few words: crafters see it on the request.", "Note")
  if p.note then
    p.note:SetScript("OnTextChanged", function(self, user)
      if user and w.wiz then w.wiz.note = str(try(self.GetText, self)) end
    end)
  end
  p.summary = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.summary:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 12, 40)
  p.summary:SetWidth(W - 24)
  p.summary:SetJustifyH("LEFT")
  -- Back, Next (Send on the last step)
  p.back = ui.button(p, 10, -(tall - 34), 70, "Back", function()
    local s = w.wiz
    if s and s.step > 1 then s.step, s.offset = s.step - 1, 0 pcall(craftsWindow.wizDraw, w) end
  end, "The step before (your choices are kept).")
  p.next = ui.button(p, W - 112, -(tall - 34), 102, "Next", function() pcall(craftsWindow.wizNext, w) end, nil)
  if p.next then ui.tip(p.next, function() return p.next.label end, function() return p.next.tipText end) end
  w.wizard = p
  return p
end

-- One profession toggle in step 1's row (made as the professions are known).
function craftsWindow.wizProf(p, i, prof)
  local b = p.profs[i]
  if not b then
    b = ui.toggleIcon(p, 18, function() end, function() return b and b.prof end,
      function() return b and ("Only " .. str(b.prof) .. " recipes; again for all.") end, function(self)
      local s = p.w.wiz
      if not s then return end
      s.prof = (s.prof ~= self.prof) and self.prof or nil
      s.offset = 0
      pcall(craftsWindow.wizDraw, p.w)
    end)
    if not b then return nil end
    b:SetPoint("TOPLEFT", p, "TOPLEFT", 12 + (i - 1) * 19, -78)
    p.profs[i] = b
  end
  b.prof = prof
  b.icon:SetTexture(craftsWindow.profIcon(prof))
  return b
end

function craftsWindow.wizSummaryDraw(w)
  local p, s = w.wizard, w.wiz
  if not p or not s then return end
  local e = s.key and craftsWindow.index().byKey[s.key]
  p.summary:SetText(s.step == 3 and craftsWindow.wizSummary(s, e) or "")
end

-- Draws the step the wizard is on.
function craftsWindow.wizDraw(w)
  local p, s = w.wizard, w.wiz
  if not p or not s then return end
  local idx = craftsWindow.index()
  local e = s.key and idx.byKey[s.key]
  if s.key and not e then s.key, s.step = nil, 1 end
  s.reached = math.max(num(s.reached, 1), s.step)
  for i, b in ipairs(p.steps) do
    if i == s.step then b.text:SetTextColor(gameColor("NORMAL"))
    elseif i <= s.reached and (i == 1 or s.key) then b.text:SetTextColor(gameColor("HIGHLIGHT"))
    else b.text:SetTextColor(ui.quiet()) end
  end
  local function show(f, on) if f then if on then f:Show() else f:Hide() end end end
  show(p.search, s.step == 1)
  for _, b in ipairs(p.profs) do b:Hide() end
  for _, f in ipairs({ p.qtyLabel, p.minus, p.qty, p.plus, p.mats, p.noteLabel, p.note }) do show(f, s.step == 3) end
  show(p.nobody, false)
  local items, top = {}, -102
  if s.step == 1 then
    for i, prof in ipairs(idx.profs) do
      local b = craftsWindow.wizProf(p, i, prof)
      if b then ui.setToggle(b, s.prof == prof, s.prof ~= nil) b:Show() end
    end
    for _, x in ipairs(craftsWindow.wizRecipes(s)) do
      local x_ = x
      items[#items + 1] = { icon = recipeIcon(x.e), text = x.name, color = x.e.item and { H.itemQualityColor(x.e.item) } or nil,
        right = (x.on and ONLINE_ICON or "") .. x.count, sel = s.key == x.e.key,
        tipTitle = x.name, tipText = x.count .. (x.count == 1 and " crafter" or " crafters") .. (x.on and ", one online" or ", none online now"),
        pick = function() s.key = x_.e.key s.to = nil pcall(craftsWindow.wizDraw, w) end }
    end
  elseif s.step == 2 then
    local list = craftsWindow.wizCrafters(e)
    local anyOn = false
    for _, c in ipairs(list) do if c.online then anyOn = true end end
    if s.to then
      local found = false
      for _, c in ipairs(list) do if c.name == s.to then found = true end end
      if not found then s.to = nil end
    end
    top = anyOn and -54 or -84 -- (under the note, on its two lines)
    show(p.nobody, not anyOn)
    items[1] = { icon = "Interface\\Icons\\INV_Misc_GroupNeedMore", text = "Anyone who can make it", right = #list .. "",
      sel = s.to == nil, tipTitle = "Anyone who can make it", tipText = "Every crafter who can make it sees it, and gets a notice.",
      pick = function() s.to = nil pcall(craftsWindow.wizDraw, w) end }
    local members = {}
    local g = initDB().guild
    for _, m in ipairs(type(g) == "table" and type(g.members) == "table" and g.members or {}) do
      if type(m) == "table" and m.name then members[m.name] = m end
    end
    for _, c in ipairs(list) do
      local c_ = c
      local lvl = craftsWindow.level(c.name)
      local seen = not c.online and members[c.name] and ui.lastSeen and ui.lastSeen(members[c.name].lastOnline) or nil
      items[#items + 1] = { class = c.class,
        text = (c.online and ONLINE_ICON or "") .. ui.nameHex(c.class) .. c.name .. "|r",
        right = ui.quiet(true) .. (lvl and (lvl .. " ") or "") .. "|r" .. (num(c.skill, 0) > 0 and c.skill or ""),
        sel = s.to == c.name, tipTitle = c.name,
        tipText = (lvl and ("Level " .. lvl) or "") .. (num(c.skill, 0) > 0 and (", skill " .. c.skill) or "")
          .. (c.online and "\nOnline" or c.via and ("\nOn " .. c.via .. ", online") or seen and ("\n" .. seen) or "\nOffline"),
        pick = function() s.to = c_.name pcall(craftsWindow.wizDraw, w) end }
    end
  end
  -- the rows
  local room = math.max(1, floor((p.H + top - 72) / craftsWindow.WIZ_ROW))
  s.offset = math.max(0, math.min(num(s.offset, 0), #items - room))
  show(p.listBack, s.step < 3)
  ui.place(p.listBack, p, 8, top + 1, craftsWindow.WIZ_W - 8, top - room * craftsWindow.WIZ_ROW - 1)
  for i = 1, math.max(room, #p.rows) do
    local spec = i <= room and items[s.offset + i]
    local row = (spec or p.rows[i]) and wizRow(p, i)
    if row then
      if spec then
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", p, "TOPLEFT", 8, top - (i - 1) * craftsWindow.WIZ_ROW)
        if spec.class then
          ui.classTexture(row.icon, spec.class)
        else
          row.icon:SetTexture(spec.icon or QUESTION_ICON)
          try(row.icon.SetTexCoord, row.icon, 0, 1, 0, 1)
        end
        row.text:ClearAllPoints()
        row.text:SetPoint("LEFT", row, "LEFT", 24, 0)
        row.text:SetWidth(craftsWindow.WIZ_W - 88)
        row.text:SetText(spec.text)
        if spec.color then row.text:SetTextColor(spec.color[1], spec.color[2], spec.color[3]) else row.text:SetTextColor(gameColor("HIGHLIGHT")) end
        row.right:SetText(spec.right or "")
        row.picked = spec.sel
        ui.markRow(row, (s.offset + i) % 2 == 0, false)
        row.pick, row.tipTitle, row.tipText = spec.pick, spec.tipTitle, spec.tipText
        row:Show()
      else
        row:Hide()
      end
    end
  end
  p.rowsShown = math.min(room, #items - s.offset)
  p.items = items
  -- step 3's boxes; the summary; Back and Next / Send / Update request
  if s.step == 3 then
    if p.qty and not try(p.qty.HasFocus, p.qty) then p.qty:SetText(tostring(s.qty)) end
    if p.mats then p.mats:SetChecked(s.mats and true or false) end
    if p.note and not try(p.note.HasFocus, p.note) and str(try(p.note.GetText, p.note)) ~= str(s.note) then p.note:SetText(str(s.note)) end
  end
  craftsWindow.wizSummaryDraw(w)
  if p.back then try(s.step > 1 and p.back.Enable or p.back.Disable, p.back) end
  if p.next then
    local updating = s.step == 3 and craftsWindow.myRequest(s.key) ~= nil
    local label = s.step < 3 and "Next" or updating and "Update request" or "Send"
    if p.next.text and not p.next.GetFontString then p.next.text:SetText(label) else try(p.next.SetText, p.next, label) end
    p.next.label = label
    p.next.tipText = s.step == 1 and "Pick a recipe, then on to who makes it." or s.step == 2 and "On to how many and a note."
      or updating and "Change your request for it: how many, mats, note, and who." or "Ask for it."
    try((s.step == 1 and not s.key) and p.next.Disable or p.next.Enable, p.next)
  end
end

function craftsWindow.wizNext(w)
  local s = w.wiz
  if not s then return end
  if s.step < 3 then
    if s.step == 1 and not s.key then return end
    s.step, s.offset = s.step + 1, 0
    return craftsWindow.wizDraw(w)
  end
  local e = s.key and craftsWindow.index().byKey[s.key]
  if not e then return end
  local ok, id = asks.request(e, s.qty, s.mats, s.note, s.to)
  if not ok then return end
  w.wizard:Hide()
  w.wiz = nil
  w.master = asks.REQ
  ui.state()[w.masterKey] = asks.REQ
  w.reqPick, w.keepPick = "req:" .. id, true
  pcall(ui.render, w)
end

-- Opens the wizard: on step 1, or with a recipe picked on step 2 (from a recipe's Request button). Your request
-- for that recipe, if any, fills in its details.
function craftsWindow.openWizard(w, e)
  local p = craftsWindow.wizMake(w)
  if not p then return end
  local s = { step = 1, reached = 1, qty = 1, mats = false, note = "", offset = 0, search = "" }
  if e then
    s.key, s.step, s.reached = e.key, 2, 2
    local _, r = craftsWindow.myRequest(e.key)
    if r then s.qty, s.mats, s.note, s.to = num(r.qty, 1), r.mats and true or false, str(r.note), r.to end
  end
  w.wiz = s
  if p.search then p.search:SetText("") end
  p:ClearAllPoints()
  p:SetPoint("TOPLEFT", w.frame, "TOPLEFT", w.detail and w.detail.x - 8 or 0, -2)
  p:Show()
  craftsWindow.wizDraw(w)
end

-- The old name, for the recipe's Request button.
craftsWindow.openForm = function(w, e) return craftsWindow.openWizard(w, e) end

-- what says what changed, so only that is worked out again: "recipes" (or nothing said) the recipe index, "bank"
-- the Tithe's plan, "bags" only the tabs that count your own bags; "marks", "requests", "tithes", "accounts" neither.
-- The badges and the redraws are gathered, at most about once a second however many changes (and guild messages)
-- come, and a shut window is left until it opens.
ui.BAG_TABS = { Bank = true, Tithe = true }
refreshWindows = function(what)
  if what == nil or what == "recipes" then ui.crafts = nil
  elseif what == "bank" and ui.planStale then ui.planStale() end
  if what ~= "bags" then ui.dirtyAll = true end
  if ui.flushQueued then return end
  ui.flushQueued = true
  after(math.max(0.5, (ui.flushedAt or -1e9) + 1 - clock()), function()
    ui.flushQueued, ui.flushedAt = false, clock()
    local all = ui.dirtyAll
    ui.dirtyAll = false
    if kos.stale then
      kos.stale = false
      pcall(kos.refresh)
    end
    if all and asks.badges then pcall(asks.badges) end
    for key, w in pairs(ui.windows) do
      if all or ui.BAG_TABS[key] then pcall(ui.render, w) end
    end
  end)
end

-- Names and icons the game loaded since the rows were drawn.
local function redrawSoon()
  if ui.redrawQueued then return end
  local any = false
  for _, w in pairs(ui.windows) do
    if ui.visible(w.frame) then any = true end
  end
  if not any then return end
  ui.redrawQueued = true
  after(0.3, function()
    ui.redrawQueued = false
    for _, w in pairs(ui.windows) do
      w.keepPick = true -- a newly loaded item may move in the order: keep the picked one in view
      pcall(ui.render, w)
    end
  end)
end

-- ---------------------------------------------------------- website tab --
-- Getting characters onto the website, three steps of one line each: Save (reloads, so the game writes
-- the file), the file's path to copy, and the site's address to copy. Under them a checklist of this
-- account's characters: a star on the main, a warning when a profession's recipes aren't recorded.

-- Gathering skills have no recipes to record; Mining's window is called Smelting.
local NO_RECIPES = { Herbalism = true, Skinning = true, Fishing = true }
local RECIPE_WINDOW = { Mining = "Smelting" }
ui.STAR = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:14:14|t" -- the main
ui.WARN = "|TInterface\\DialogFrame\\UI-Dialog-Icon-AlertNew:14:14|t" -- something to do
local FILE_PATH = "World of Warcraft\\_forever_\\WTF\\Account\\<your account>\\SavedVariables\\FantasyForce.lua"

local siteView = { key = "Site", nameWidth = 300, noFilters = true, noSearch = true, left = 4 }

-- "Open Tailoring once" when a profession's recipes aren't recorded yet, else nil.
function siteView.hint(p)
  if p.gather or (p.recipes and p.recipes > 0) then return nil end
  return "Open " .. (RECIPE_WINDOW[p.name] or p.name) .. " once"
end

function siteView.build(w)
  local db, guild = initDB(), myGuild()
  local out = { rows = {}, filters = {}, footer = "Log in once to add a character.", empty = "No characters yet." }
  local own = ownAccount()
  for name, rec in pairs(db.characters) do
    if type(rec) == "table" then
      local other = guild == "" or rec.guild ~= guild
      local r = { name = name, class = str(rec.class), level = num(rec.level, 0), updated = num(rec.updated, 0),
        other = other, main = not other and own ~= nil and own.main == name, profs = {}, missing = {} }
      for _, p in ipairs(type(rec.professions) == "table" and rec.professions or {}) do
        if type(p) == "table" and str(p.name) ~= "" then
          local list = type(rec.recipes) == "table" and rec.recipes[p.name]
          local prof = { name = p.name, skill = num(p.skill, 0), gather = NO_RECIPES[p.name] or false,
            recipes = type(list) == "table" and #list or nil }
          r.profs[#r.profs + 1] = prof
          local hint = siteView.hint(prof)
          if hint then r.missing[#r.missing + 1] = hint end
        end
      end
      out.rows[#out.rows + 1] = r
    end
  end
  table.sort(out.rows, function(a, b)
    if a.other ~= b.other then return not a.other end
    if a.level ~= b.level then return a.level > b.level end
    return a.name < b.name
  end)
  return out
end

function siteView.fill(w, row, r)
  local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[r.class]
  if type(coords) == "table" then
    row.icon:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
    try(row.icon.SetTexCoord, row.icon, coords[1], coords[2], coords[3], coords[4])
  else
    row.icon:SetTexture(nil)
  end
  row.label:SetText((r.other and ui.quiet(true) or ui.nameHex(r.class)) .. r.name .. "|r")
  row.right:SetText((#r.missing > 0 and (ui.WARN .. " ") or "") .. (r.main and (ui.STAR .. " ") or "")
    .. (r.other and ui.quiet(true) or "") .. r.level .. (r.other and "|r" or ""))
end

function siteView.enter(w, row, r)
  local tt = GameTooltip
  if not tt then return end
  try(tt.SetOwner, tt, row, "ANCHOR_RIGHT")
  try(tt.SetText, tt, r.name)
  if r.main then try(tt.AddLine, tt, "Main", gameColor("NORMAL")) end
  if r.other then try(tt.AddLine, tt, "Another guild", gameColor("GRAY")) end
  try(tt.AddLine, tt, "Level " .. r.level .. ", last recorded " .. H.ago(r.updated), gameColor("HIGHLIGHT"))
  for _, p in ipairs(r.profs) do
    local hint = siteView.hint(p)
    if hint then
      try(tt.AddLine, tt, p.name .. " " .. p.skill .. ": " .. hint, gameColor("NORMAL"))
    elseif p.gather then
      try(tt.AddLine, tt, p.name .. " " .. p.skill, gameColor("GRAY"))
    else
      try(tt.AddLine, tt, p.name .. " " .. p.skill .. ": " .. p.recipes .. " recipes", gameColor("GREEN"))
    end
  end
  try(tt.Show, tt)
end

function siteView.click() end
function siteView.isEmpty() return false end

-- The game's one-line input box (InputBoxTemplate), small text; maxLetters and a tooltip (title, text) optional.
function ui.inputBox(parent, x, y, width, maxLetters, tip, title)
  local e = newFrame("EditBox", nil, parent, "InputBoxTemplate") or newFrame("EditBox", nil, parent)
  if not e then return nil end
  e:SetSize(width, 20)
  e:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  e:SetAutoFocus(false)
  try(e.SetFontObject, e, GameFontHighlightSmall)
  if maxLetters then try(e.SetMaxLetters, e, maxLetters) end
  e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  if tip or title then ui.tip(e, title or tip, title and tip or nil) end
  return e
end

-- A one-line box holding text to copy: it selects itself and puts the text back if typed over.
function ui.copyBox(parent, x, y, width, tip)
  local e = ui.inputBox(parent, x, y, width, nil, tip, "Copy")
  if not e then return nil end
  e:SetScript("OnTextChanged", function(self, userInput)
    if userInput and self.value and self:GetText() ~= self.value then
      self:SetText(self.value)
      try(self.HighlightText, self)
    end
  end)
  e:SetScript("OnEditFocusGained", function(self) try(self.HighlightText, self) end)
  e:SetScript("OnMouseUp", function(self) try(self.HighlightText, self) end)
  function e.setValue(v)
    e.value = v
    e:SetText(v)
    try(e.SetCursorPosition, e, 0)
  end
  return e
end

local function isOfficer()
  if try((C_GuildInfo and C_GuildInfo.CanEditOfficerNote) or CanEditOfficerNote) then return true end
  local _, _, rankIndex = try(GetGuildInfo, "player")
  return num(rankIndex, 99) <= 1 -- num: a secret rank (12.0) reads as no rank, never compared
end

function ui.makeSite(page, width, height)
  local s, L, right = { page = page, steps = {} }, ui.LOOK, width - 2
  ui.site = s
  local function line(x, y, w, font)
    local fs = page:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
    if w then fs:SetWidth(w) end
    fs:SetJustifyH("LEFT")
    return fs
  end
  -- a step's card: its number in a cell of the cards' title band, what to do, and how; what to use is put in from x 252
  local function step(n, title, how)
    local y = -2 - (n - 1) * (ui.SITE_STEP_H + 4)
    local c = { y = y, number = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge") }
    c.area = ui.area(page, L.detail, 2, y, right, y - ui.SITE_STEP_H)
    ui.fill(page, -5, L.detail.band, 3, y - 1, 37, y - ui.SITE_STEP_H + 1)
    ui.fill(page, -4, L.detail.bandRule, 37, y - 1, 38, y - ui.SITE_STEP_H + 1)
    c.number:SetPoint("CENTER", page, "TOPLEFT", 20, y - ui.SITE_STEP_H / 2)
    c.number:SetText(tostring(n))
    c.title = line(48, y - 8, 196, "GameFontNormal")
    c.title:SetText(title)
    c.how = ui.quietText(line(48, y - 25, 196))
    c.how:SetText(how)
    s.steps[n] = c
    return y
  end
  local y = step(1, "Save your characters", "Reloads, so the game writes the file.")
  s.save = ui.button(page, 252, y - 11, 90, "Save", function()
    if not try(ReloadUI) then try(C_UI and C_UI.Reload) end
  end, "Reloads your interface so the game writes the file. It only writes it on reload or logout.")
  y = step(2, "Find the file", "Ctrl+C copies its path.")
  s.path = ui.copyBox(page, 256, y - 12, right - 10 - 256,
    "The file to upload. Ctrl+C copies. Your account folder is the only one in WTF\\Account, or the one named after your account.")
  if s.path then s.path.setValue(FILE_PATH) end
  step(3, "Upload it", "Drag it onto My characters.")
  s.address = ui.copyBox(page, 256, 0, right - 10 - 256,
    "Ctrl+C copies. Open it in your browser and drag the file onto the box on My characters.")
  if s.address then s.address.setValue(SITE_URL) end
  s.officer = ui.quietText(line(252, s.steps[3].y - 28, right - 10 - 252))
  -- the account's characters under them, a list like any other tab's
  local top = -2 - 3 * (ui.SITE_STEP_H + 4)
  s.listTop = top
  s.listArea = ui.area(page, L.list, 2, top, right, -(height - 20))
  s.listRule = ui.fill(page, -4, L.headerRule, 3, top - 26, right - 1, top - 27)
  line(10, top - 7, nil, "GameFontNormal"):SetText("Characters")
  local level = ui.quietText(page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  level:SetPoint("TOPRIGHT", page, "TOPLEFT", width - 28, top - 9)
  level:SetText("Level")
  s.levelHead = level
  siteView.filterTop = top - 30 -- the list starts under its header
  ui.makeView(siteView, page, width, height)
end
ui.SITE_STEP_H = 44

function ui.layoutSite(width, height)
  local s = ui.site
  if not (s and s.page) then return end
  local page, right, top = s.page, width - 2, s.listTop
  for _, c in ipairs(s.steps) do
    ui.placeArea(c.area, page, 2, c.y, right, c.y - ui.SITE_STEP_H)
  end
  if s.path then s.path:SetWidth(right - 10 - 256) end
  if s.address then s.address:SetWidth(right - 10 - 256) end
  if s.officer then s.officer:SetWidth(right - 10 - 252) end
  ui.placeArea(s.listArea, page, 2, top, right, -(height - 20))
  ui.place(s.listRule, page, 3, top - 26, right - 1, top - 27)
  if s.levelHead then
    s.levelHead:ClearAllPoints()
    s.levelHead:SetPoint("TOPRIGHT", page, "TOPLEFT", width - 28, top - 9)
  end
  siteView.nameWidth = math.max(300, width - 160)
  ui.layoutView(siteView, width, height)
end

function ui.refreshSite()
  local s = ui.site
  if not s then return end
  local db = initDB()
  local officer = isOfficer()
  -- the address box in the middle of its card, or above an officer's line
  if s.address then s.address:SetPoint("TOPLEFT", s.page, "TOPLEFT", 256, s.steps[3].y - (officer and 5 or 12)) end
  if officer then
    local parts = { "guild list" }
    if isBankAlt() then parts[#parts + 1] = "bank" end
    parts[#parts + 1] = (type(db.raids) == "table" and #db.raids or 0) .. " raids"
    s.officer:SetText("Also uploads: " .. table.concat(parts, ", "))
  else
    s.officer:SetText("")
  end
end

-- ------------------------------------------------------------ guild view --
-- The whole guild, like the game's guild roster: everyone on the game's roster, with what guildmates' addons
-- share (mains and alts, roles, professions) for those who run it. Columns to sort by (Name, Role, Class, Level,
-- Rank; again reverses, and the pick is remembered), each main with its alts under it. One row of filters:
-- Online, the classes, the roles, Alts (off lists mains only), and More (the ranks). Right-click one of your own
-- characters to set its roles.

-- Tank, healer, damage: the group finder's role icons, else a spell icon each.
ui.ROLES = {
  tank = { name = "Tank", coords = { 0, 67 / 256, 67 / 256, 134 / 256 }, icon = "Interface\\Icons\\Ability_Defend" },
  healer = { name = "Healer", coords = { 67 / 256, 134 / 256, 0, 67 / 256 }, icon = "Interface\\Icons\\Spell_Holy_HolyBolt" },
  dps = { name = "Damage", coords = { 67 / 256, 134 / 256, 67 / 256, 134 / 256 }, icon = "Interface\\Icons\\INV_Sword_04" },
}
ui.ROLE_ORDER = { "tank", "healer", "dps" }
ui.ROLE_FILE = "Interface\\LFGFrame\\UI-LFG-ICON-ROLES"
ui.CLASS_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

function ui.roleTexture(tex, role)
  local r = ui.ROLES[role]
  if not r then return end
  if try(tex.SetTexture, tex, ui.ROLE_FILE) == false then -- not on this client
    tex:SetTexture(r.icon)
    try(tex.SetTexCoord, tex, 0.08, 0.92, 0.08, 0.92)
  else
    try(tex.SetTexCoord, tex, r.coords[1], r.coords[2], r.coords[3], r.coords[4])
  end
end

function ui.roleNames(roles)
  local names = {}
  for _, r in ipairs(roles or {}) do names[#names + 1] = ui.ROLES[r] and ui.ROLES[r].name or r end
  return table.concat(names, ", ")
end

function ui.className(class)
  local n = type(LOCALIZED_CLASS_NAMES_MALE) == "table" and LOCALIZED_CLASS_NAMES_MALE[class]
  if type(n) == "string" and n ~= "" then return n end
  class = str(class)
  return class:sub(1, 1) .. class:sub(2):lower()
end

function ui.classTexture(tex, class)
  local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
  if type(coords) ~= "table" then
    tex:SetTexture(nil)
    return
  end
  tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
  try(tex.SetTexCoord, tex, coords[1], coords[2], coords[3], coords[4])
end

-- A small icon that turns on and off (filters, roles): on wears the game's checked-button glow; while
-- others in its row are on, one that's off is greyed.
function ui.toggleIcon(parent, size, setIcon, title, text, onClick)
  local b = newFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(size, size)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  setIcon(b.icon)
  b.glow = b:CreateTexture(nil, "OVERLAY")
  b.glow:SetAllPoints()
  b.glow:SetTexture("Interface\\Buttons\\CheckButtonHilight")
  try(b.glow.SetBlendMode, b.glow, "ADD")
  b.glow:Hide()
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
  try(hl.SetBlendMode, hl, "ADD")
  b:SetScript("OnClick", function(self) pcall(onClick, self) end)
  ui.tip(b, title, text)
  return b
end

function ui.setToggle(b, on, dim)
  if not b then return end
  b.on = on and true or false
  if b.on then b.glow:Show() else b.glow:Hide() end
  local grey = dim and not b.on
  try(b.icon.SetDesaturated, b.icon, grey)
  try(b.icon.SetAlpha, b.icon, grey and 0.45 or 1)
end

-- A column's header at x on the list's header band: its label in small grey text (gold when it's the sort, ui.markSort)
-- with the sort arrow beside it. A column of numbers (by key) is labelled on the right, over its numbers.
ui.SORT_ARROW, ui.HEADER_Y = "Interface\\Buttons\\UI-SortArrow", -27
function ui.columnHeader(parent, name, key, x, width, label, onClick)
  local b = newFrame("Button", name, parent)
  if not b then return nil end
  b:SetSize(width, 22)
  b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, ui.HEADER_Y)
  b:SetScript("OnClick", function() pcall(onClick) end)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.text:SetText(label)
  b.arrow = b:CreateTexture(nil, "OVERLAY")
  b.arrow:SetSize(9, 8)
  b.arrow:SetTexture(ui.SORT_ARROW)
  b.arrow:Hide()
  local hover = b:CreateTexture(nil, "HIGHLIGHT")
  hover:SetAllPoints()
  ui.paint(hover, ui.LOOK.hover)
  b.numbers = ui.NUMBER_COLUMNS[key]
  if b.numbers then
    b.text:SetPoint("RIGHT", b, "RIGHT", -4, 0) -- its arrow: ui.markSort
  else
    b.text:SetPoint("LEFT", b, "LEFT", 8, 0)
    b.arrow:SetPoint("LEFT", b.text, "RIGHT", 3, 0)
  end
  return b
end

-- A header as the sort (gold, with its arrow: down in its first order, up reversed), or not (a quiet grey).
function ui.markSort(b, on, desc)
  if on then b.text:SetTextColor(gameColor("NORMAL")) else b.text:SetTextColor(ui.quiet()) end
  if b.numbers then
    -- before the label, or after it when the label fills its column ("Crafters") and the arrow would lie on the one before
    local full = num(try(b.text.GetStringWidth, b.text), 0) > b:GetWidth() - 10
    b.arrow:ClearAllPoints()
    if full then b.arrow:SetPoint("LEFT", b.text, "RIGHT", 3, 0) else b.arrow:SetPoint("RIGHT", b.text, "LEFT", -3, 0) end
  end
  if on then b.arrow:Show() else b.arrow:Hide() end
  if desc then b.arrow:SetTexCoord(0, 0.5625, 1, 0) else b.arrow:SetTexCoord(0, 0.5625, 0, 1) end
end

local guildView = { key = "Guild", nameWidth = 300, noFilters = true, left = 4, filterTop = -52, searchWidth = 150, rightClick = true,
  emptyArt = "Interface\\AddOns\\FantasyForce\\Media\\Logo" }
guildView.COLUMNS = { { "name", "Name" }, { "role", "Role" }, { "class", "Class" }, { "level", "Level" }, { "rank", "Rank" },
  { "favors", "Favors" }, { "week", "This week" } }
guildView.ROLE_RANK = { tank = "1", healer = "2", dps = "3" }
guildView.STALE = 300 -- the footer says how old the roster is when it's older than this (seconds)

function guildView.sort()
  local st = ui.state()
  if type(st.guildSort) ~= "table" then st.guildSort = { key = "name" } end
  return st.guildSort
end

function guildView.sortBy(key)
  local s = guildView.sort()
  if s.key == key then
    s.desc = not s.desc or nil
  else
    s.key, s.desc = key, nil
  end
end

-- A player's Force Favors (Favors.lua): { all, week } for the row's whole player, their characters together.
function guildView.favors(c)
  local f = ns.favors
  return f and f.groupTotals and f.groupTotals(c.group and c.group.chars or { c }) or { all = 0, week = 0 }
end

function guildView.value(c, key)
  if key == "level" then return c.level end
  -- most first, the first time they're picked
  if key == "favors" then return -guildView.favors(c).all end
  if key == "week" then return -guildView.favors(c).week end
  if key == "class" then return ui.className(c.class) end
  if key == "rank" then return c.rankIndex end -- the guild's own order: Guild Master first
  if key == "role" then
    local v = ""
    for _, r in ipairs(c.roles) do v = v .. (guildView.ROLE_RANK[r] or "4") end
    return v == "" and "9" or v
  end
  return c.name
end

function guildView.less(s)
  return function(a, b)
    local va, vb = guildView.value(a, s.key), guildView.value(b, s.key)
    if va ~= vb then
      if s.desc then return va > vb end
      return va < vb
    end
    return a.name < b.name
  end
end

-- Whether a character is found by the search: its name, its main's name (so a main's name shows the whole player),
-- and what its tooltip says: professions, public note, and the zone while online.
function guildView.matches(c, search)
  local function has(text) return str(text):lower():find(search, 1, true) ~= nil end
  if has(c.name) or has(c.main) or has(c.note) then return true end
  if c.online and has(c.extra and c.extra.zone) then return true end
  for _, p in ipairs(type(c.profs) == "table" and c.profs or {}) do
    if has(p.name) then return true end
  end
  return false
end

-- Whether a row shows. With Alts off a row stands for the whole player: online when any of their characters is,
-- and found by any of them; class, role and rank are the main's, the character shown.
function guildView.passes(w, c, search)
  local whole = not w.showAlts and c.group.chars or { c }
  local found, online = search == "", false
  for _, o in ipairs(whole) do
    if not found and guildView.matches(o, search) then found = true end
    if o.online then online = true end
  end
  if not found then return false end
  if w.onlineOnly and not online then return false end
  if not w.showAlts and c ~= c.group.mainChar then return false end
  if next(w.classes) and not w.classes[c.class] then return false end
  if next(w.ranks) and not w.ranks[c.rankIndex] then return false end
  if next(w.roles) then
    for _, r in ipairs(c.roles) do
      if w.roles[r] then return true end
    end
    return false
  end
  return true
end

-- The last roster recorded for this guild (saved, so the tab is full at login before the game sends it anew).
function guildView.roster()
  local g = initDB().guild
  local guild = myGuild()
  if type(g) ~= "table" or type(g.members) ~= "table" or (guild ~= "" and str(g.name) ~= "" and g.name ~= guild) then return {}, nil end
  return g.members, num(g.updated, 0)
end

-- Everyone: the game's roster (rank, level, class, note, last seen) merged by name with what guildmates' addons
-- share (mains and alts, roles, professions). Someone without the addon is their own main unless their public
-- note plainly names another member as their main (a guess, marked so).
function guildView.people()
  local index, own = mainIndex(), initDB().characters
  local roster, updated = guildView.roster()
  local live = num(try(GetNumGuildMembers), 0) > 0
  local onlineSet = H.onlineNames()
  local chars, names = {}, {}
  local function char(name)
    local c = chars[name]
    if not c then
      c = { name = name, class = "", level = 0, roles = {}, rank = "", rankIndex = 99, note = "" }
      chars[name] = c
      names[#names + 1] = name
    end
    return c
  end
  for _, m in ipairs(roster) do
    if type(m) == "table" and str(m.name) ~= "" then
      local c = char(m.name)
      c.class, c.level, c.rank, c.rankIndex = str(m.class), num(m.level, 0), str(m.rank), num(m.rankIndex, 98)
      c.note, c.lastOnline, c.inRoster = str(m.note), m.lastOnline, true
      if live then c.online = onlineSet[m.name] and true or false else c.online = m.online and true or false end
    end
  end
  for name, e in pairs(index) do
    local c = char(name)
    local a = type(e.char) == "table" and e.char or {}
    if c.class == "" then c.class = str(a.class) end
    if num(a.level, 0) > c.level then c.level = num(a.level, 0) end
    c.profs, c.roles, c.main, c.addon = a.profs, Sync and Sync.orderRoles(a.roles) or {}, e.main, true
    if not c.inRoster then c.online = onlineSet[name] and true or false end
  end
  local guess = {}
  for name, c in pairs(chars) do
    if not c.addon then guess[name] = Sync and Sync.mainFromNote(c.note, names, name) or nil end
  end
  for name, c in pairs(chars) do
    if not c.addon then
      local m = guess[name]
      local t = m and chars[m]
      -- one step on: a note naming someone's alt means that alt's main
      if t and t.addon then m = t.main elseif t and guess[m] and guess[m] ~= name then m = guess[m] end
      c.main, c.guess = m or name, m ~= nil and m ~= name or nil
    end
    c.isMain, c.own = c.main == name, type(own[name]) == "table"
    c.extra = rosterLive[name]
  end
  return chars, live, updated
end

function guildView.build(w)
  local out = { rows = {}, filters = {}, footer = "", empty = "No guild roster yet: it fills in a moment after you log in." }
  local search = searchText(w)
  local chars, live, updated = guildView.people()
  local groups, list = {}, {}
  w.rankList = {}
  local seenRank = {}
  for name, c in pairs(chars) do
    local g = groups[c.main]
    if not g then
      g = { main = c.main, chars = {}, online = false }
      groups[c.main] = g
      list[#list + 1] = g
    end
    c.group = g
    g.chars[#g.chars + 1] = c
    if name == c.main then g.mainChar = c end
    if c.online then g.online = true end
    if c.inRoster and not seenRank[c.rankIndex] then
      seenRank[c.rankIndex] = true
      w.rankList[#w.rankList + 1] = { index = c.rankIndex, name = c.rank }
    end
  end
  table.sort(w.rankList, function(a, b) return a.index < b.index end)
  -- a remembered rank nobody holds now has no button to turn it off: forget it
  if #w.rankList > 0 then
    for index in pairs(w.ranks) do
      if not seenRank[index] then w.ranks[index] = nil end
    end
  end
  -- the rank buttons first: how many rows they take says where the list starts
  guildView.drawRanks(w)
  guildView.layout(w)
  local s = guildView.sort()
  local less = guildView.less(s)
  for _, g in ipairs(list) do
    table.sort(g.chars, less)
    g.mainChar = g.mainChar or g.chars[1]
  end
  table.sort(list, function(a, b) return less(a.mainChar, b.mainChar) end)
  local playing, shown = 0, 0
  local filtered = search ~= "" or w.onlineOnly or not w.showAlts or next(w.classes) or next(w.roles) or next(w.ranks)
  for _, g in ipairs(list) do
    if g.online then playing = playing + 1 end
    -- with Alts off, the main's row says which alt the player is on
    if not w.showAlts and not g.mainChar.online then
      for _, c in ipairs(g.chars) do
        if c.online then g.mainChar.playing = c.name break end
      end
    end
    local mainShown = guildView.passes(w, g.mainChar, search)
    local any = false
    if mainShown then
      out.rows[#out.rows + 1] = g.mainChar
      any = true
    end
    for _, c in ipairs(g.chars) do
      if c ~= g.mainChar and guildView.passes(w, c, search) then
        c.under = mainShown -- indented under its main, else on its own with "alt of"
        out.rows[#out.rows + 1] = c
        any = true
      end
    end
    if any then shown = shown + 1 end
  end
  if #list > 0 and #out.rows == 0 then out.empty = "Nothing matches." end
  if filtered then
    out.footer = shown .. " of " .. #list
  else
    out.footer = #list .. (#list == 1 and " player, " or " players, ") .. playing .. " online"
  end
  -- the saved roster, until the game sends a new one: say how old it is
  if updated and updated > 0 and time() - updated > guildView.STALE then
    out.footer = out.footer .. ui.quiet(true) .. "   Updated " .. H.ago(updated) .. "|r"
  end
  return out
end

function guildView.layoutRow(w, row)
  local c = w.cols
  if not c then return end
  for i = 1, 3 do
    row.roleIcons[i]:ClearAllPoints()
    row.roleIcons[i]:SetPoint("LEFT", row, "LEFT", c.name + 8 + (i - 1) * 16, 0)
  end
  row.noAddon:ClearAllPoints()
  row.noAddon:SetPoint("LEFT", row, "LEFT", c.name + 8, 0)
  row.class:ClearAllPoints()
  row.class:SetPoint("LEFT", row, "LEFT", c.name + c.role + 8, 0)
  row.class:SetWidth(c.class - 12)
  row.right:ClearAllPoints()
  row.right:SetPoint("RIGHT", row, "LEFT", c.name + c.role + c.class + c.level - 4, 0)
  row.rank:ClearAllPoints()
  row.rank:SetPoint("LEFT", row, "LEFT", c.name + c.role + c.class + c.level + 8, 0)
  row.rank:SetWidth(c.rank - 12)
  local left = c.name + c.role + c.class + c.level + c.rank
  for _, k in ipairs({ "favors", "week" }) do
    row[k]:ClearAllPoints()
    row[k]:SetPoint("LEFT", row, "LEFT", left + 8, 0)
    row[k]:SetWidth(c[k] - 12)
    left = left + c[k]
  end
end

function guildView.decorate(w, row)
  row.roleIcons = {}
  for i = 1, 3 do
    local t = row:CreateTexture(nil, "ARTWORK")
    t:SetSize(14, 14)
    row.roleIcons[i] = t
  end
  -- in the Role column for someone without the addon: why there are no roles
  row.noAddon = ui.quietText(row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  row.noAddon:SetText("no addon")
  row.class = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.class:SetJustifyH("LEFT")
  row.rank = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.rank:SetJustifyH("LEFT")
  try(row.rank.SetWordWrap, row.rank, false)
  -- Force Favors: all time, and this week
  for _, k in ipairs({ "favors", "week" }) do
    local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetJustifyH("RIGHT")
    row[k] = fs
  end
  guildView.layoutRow(w, row)
end

function guildView.fill(w, row, c)
  local indent = (not c.isMain and c.under) and 16 or 0
  row.icon:ClearAllPoints()
  row.icon:SetPoint("LEFT", row, "LEFT", 2 + indent, 0)
  ui.classTexture(row.icon, c.class)
  local here = c.online or c.playing
  local name = (here and ui.nameHex(c.class) or ui.quiet(true)) .. c.name .. "|r"
  local note = (not c.isMain and not c.under) and (ui.quiet(true) .. "  alt of " .. c.main .. "|r") or ""
  if c.playing then note = ui.quiet(true) .. "  on " .. c.playing:match("^%S+") .. "|r" end
  row.label:SetText((here and ONLINE_ICON or "") .. name .. note)
  for i, t in ipairs(row.roleIcons) do
    local r = c.roles[i]
    if r then
      ui.roleTexture(t, r)
      t:Show()
    else
      t:Hide()
    end
  end
  if c.addon then row.noAddon:Hide() else row.noAddon:Show() end
  local r, g, b = ui.quiet()
  if c.online then r, g, b = gameColor("HIGHLIGHT") end
  row.class:SetText(c.class ~= "" and ui.className(c.class) or "")
  row.class:SetTextColor(r, g, b)
  row.right:SetText(c.level > 0 and tostring(c.level) or "")
  row.right:SetTextColor(r, g, b)
  row.rank:SetText(c.rank)
  row.rank:SetTextColor(r, g, b)
  -- the player's Favors on the main's row (and on an alt's shown on its own)
  local fav = (c.isMain or not c.under) and guildView.favors(c) or nil
  if row.favors then
    row.favors:SetText(fav and tostring(fav.all) or "")
    row.favors:SetTextColor(r, g, b)
    row.week:SetText(fav and fav.week > 0 and tostring(fav.week) or "")
    row.week:SetTextColor(r, g, b)
  end
end

-- "today", "3 days ago": the roster counts whole days.
function ui.lastSeen(days) return guildView.lastSeen(days) end

function guildView.lastSeen(days)
  days = num(days, -1)
  if days < 0 then return nil end
  if days == 0 then return "Last seen today" end
  if days == 1 then return "Last seen yesterday" end
  if days >= 60 then return "Last seen " .. floor(days / 30) .. " months ago" end
  return "Last seen " .. days .. " days ago"
end

function guildView.enter(w, row, c)
  local tt = GameTooltip
  if not tt then return end
  local hi, gray = { gameColor("HIGHLIGHT") }, { gameColor("GRAY") }
  local function line(text, col, wrap) try(tt.AddLine, tt, text, col[1], col[2], col[3], wrap) end
  try(tt.SetOwner, tt, row, "ANCHOR_RIGHT")
  try(tt.SetText, tt, c.name)
  if c.guess then
    line("Alt of " .. c.main .. " (from their note)", { gameColor("NORMAL") })
  else
    line(c.isMain and "Main" or ("Alt of " .. c.main), { gameColor("NORMAL") })
  end
  if c.level > 0 then line("Level " .. c.level .. " " .. ui.className(c.class), hi) end
  if c.rank ~= "" then line(c.rank, hi) end
  local extra = c.extra or {}
  if c.online and str(extra.zone) ~= "" then line(extra.zone, hi)
  elseif c.playing then
    local zone = str(rosterLive[c.playing] and rosterLive[c.playing].zone)
    line("Online on " .. c.playing .. (zone ~= "" and (", " .. zone) or ""), hi)
  elseif not c.online and guildView.lastSeen(c.lastOnline) then line(guildView.lastSeen(c.lastOnline), hi) end
  if c.note ~= "" then line("Note: " .. c.note, hi, true) end
  if str(extra.officerNote) ~= "" then line("Officer note: " .. extra.officerNote, hi, true) end
  if #c.roles > 0 then line(ui.roleNames(c.roles), hi) end
  local profs = c.profs and profText(c) or ""
  if profs ~= "" then line(profs, hi, true) end
  if not c.addon then line("No addon: game info only", gray) end
  local fav = ns.favors and guildView.favors(c)
  if fav and fav.all > 0 then
    line("Force Favors: " .. fav.all .. ", " .. Sync.favorRank(fav.all).title
      .. (fav.week > 0 and (". This week: " .. fav.week) or ""), { gameColor("NORMAL") })
  end
  if (c.online and c.name ~= readName()) or (c.playing and c.playing ~= readName()) then line("Click to whisper", gray) end
  if c.own then line("Right-click for roles", gray)
  elseif ns.favors and ns.favors.canAward and ns.favors.canAward(c.name) then line("Right-click to award Force Favors", gray) end
  try(tt.Show, tt)
end

-- Click whispers the character (or whichever of the player's characters is online); right-click on one
-- of your own sets its roles.
function guildView.click(w, c, _, button)
  if button == "RightButton" then
    if c.own then
      guildView.openPopup(w, c)
    elseif ns.favors and ns.favors.canAward and ns.favors.canAward(c.name) then
      if w.popup then w.popup:Hide() end
      pcall(ns.favors.openAward, w, c)
    end
    return
  end
  if w.popup then w.popup:Hide() end
  local to = c.online and c.name or nil
  if not to then
    for _, o in ipairs(c.group.chars) do
      if o.online then to = o.name break end
    end
  end
  if to and to ~= readName() then H.whisper(to) end
end

function guildView.isEmpty()
  return next(initDB().shared.accounts) == nil
end

-- A small popup, a card of its own: a title (p.title) on the cards' band, the close X and a tooltip's rounded edge.
-- The forms, the confirm box and Tithes to send are these; what's in one starts 27 down, under the band.
function ui.popup(parent, width, height)
  local p = newFrame("Frame", nil, parent, "BackdropTemplate") or newFrame("Frame", nil, parent)
  if not p then return nil end
  p:SetSize(width, height)
  try(p.SetFrameStrata, p, "DIALOG")
  try(p.EnableMouse, p, true)
  if p.SetBackdrop then
    -- the edge alone: a backdrop's own fill would lie over ours
    pcall(p.SetBackdrop, p, { edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16 })
    local e = ui.LOOK.popupEdge
    try(p.SetBackdropBorderColor, p, e[1], e[2], e[3], 1)
  end
  ui.panel(p, { fill = ui.LOOK.detail.fill }, 4, 20)
  p.title = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.title:SetPoint("LEFT", p, "TOPLEFT", 10, -14)
  p.title:SetWidth(width - 34)
  p.title:SetJustifyH("LEFT")
  try(p.title.SetWordWrap, p.title, false)
  local close = newFrame("Button", nil, p, "UIPanelCloseButton")
  if close then
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)
    close:SetScript("OnClick", function() p:Hide() end)
    try(close.SetFrameLevel, close, num(try(p.GetFrameLevel, p), 1) + 5)
    p.close = close
  end
  p:Hide()
  return p
end

-- The roles popup: the character's name and its three role toggles.
function guildView.openPopup(w, c)
  local p = w.popup
  if not p then
    p = ui.popup(w.frame, 150, 60)
    if not p then return end
    p.buttons = {}
    for i, role in ipairs(ui.ROLE_ORDER) do
      local b = ui.toggleIcon(p, 22, function(t) ui.roleTexture(t, role) end, ui.ROLES[role].name, nil,
        function(self) ui.setRole(p.name, role, not self.on) end)
      if b then
        b:SetPoint("TOPLEFT", p, "TOPLEFT", 10 + (i - 1) * 28, -30)
        p.buttons[role] = b
      end
    end
    w.popup = p
  end
  p.name = c.name
  p:ClearAllPoints()
  p:SetPoint("TOPLEFT", w.frame, "TOPLEFT", w.left + w.cols.name - 4, w.filterTop - 10)
  for i, row in ipairs(w.rows) do
    if row.data == c then p:SetPoint("TOPLEFT", w.frame, "TOPLEFT", w.left + w.cols.name - 4, w.filterTop + 2 - i * ROW_H) end
  end
  guildView.drawPopup(w)
  p:Show()
end

function guildView.drawPopup(w)
  local p = w.popup
  local rec = initDB().characters[p.name]
  local set = {}
  for _, r in ipairs(Sync and Sync.rolesFor(rec) or {}) do set[r] = true end
  p.title:SetText(p.name)
  for role, b in pairs(p.buttons) do ui.setToggle(b, set[role], false) end
end

-- Sets or clears one of this account's characters' roles, then shares it.
function ui.setRole(name, role, on)
  local rec = initDB().characters[name]
  if type(rec) ~= "table" or not Sync or not ui.ROLES[role] then return end
  local set = {}
  for _, r in ipairs(Sync.rolesFor(rec)) do set[r] = true end
  set[role] = on and true or nil
  local list = {}
  for _, r in ipairs(Sync.ROLES) do
    if set[r] then list[#list + 1] = r end
  end
  rec.roles, rec.rolesSet = list, true
  alts.index = nil
  if onDataChanged then onDataChanged() end
  ui.changed()
  local w = ui.windows.Guild
  if w then
    pcall(ui.render, w)
    if w.popup and ui.visible(w.popup) then guildView.drawPopup(w) end
  end
end

-- The filters are kept in FantasyForceDB.windows, as the sort is.
function guildView.remember(w)
  local st = ui.state()
  local function set(t) return next(t) ~= nil and t or nil end
  st.guildOnline = w.onlineOnly or nil
  if w.showAlts then st.guildAlts = nil else st.guildAlts = false end
  st.guildClasses, st.guildRoles, st.guildRanks = set(w.classes), set(w.roles), set(w.ranks)
end

function guildView.restore(w)
  local st = ui.state()
  local function copy(t)
    local out = {}
    for k, v in pairs(type(t) == "table" and t or {}) do out[k] = v end
    return out
  end
  w.onlineOnly, w.showAlts = st.guildOnline and true or false, st.guildAlts ~= false
  w.classes, w.roles, w.ranks = copy(st.guildClasses), copy(st.guildRoles), copy(st.guildRanks)
end

function guildView.make(w, host)
  guildView.restore(w)
  local function changed()
    guildView.remember(w)
    w.offset = 0
    pcall(ui.render, w)
  end
  w.onlineBox = ui.check(host, 170, -2, "Online", function(on)
    w.onlineOnly = on
    changed()
  end, "Only who's online now.")
  w.classButtons, w.roleButtons, w.rankButtons = {}, {}, {}
  for i, class in ipairs(ui.CLASS_ORDER) do
    local b = ui.toggleIcon(host, 20, function(t) ui.classTexture(t, class) end, ui.className(class), nil, function()
      w.classes[class] = not w.classes[class] or nil
      changed()
    end)
    if b then
      b:SetPoint("TOPLEFT", host, "TOPLEFT", 246 + (i - 1) * 22, -4)
      w.classButtons[class] = b
    end
  end
  for i, role in ipairs(ui.ROLE_ORDER) do
    local b = ui.toggleIcon(host, 20, function(t) ui.roleTexture(t, role) end, ui.ROLES[role].name, nil, function()
      w.roles[role] = not w.roles[role] or nil
      changed()
    end)
    if b then
      b:SetPoint("TOPLEFT", host, "TOPLEFT", 458 + (i - 1) * 22, -4)
      w.roleButtons[role] = b
    end
  end
  w.altsBox = ui.check(host, 536, -2, "Alts", function(on)
    w.showAlts = on
    changed()
  end, "Off lists mains only.")
  -- More: a second row with the guild's ranks to filter by (none picked means all)
  w.moreButton = ui.more(host, 600, -4, function(open)
    w.moreOpen = open
    if not open then w.ranks = {} end
    guildView.layout(w)
    changed()
  end)
  if w.moreButton then ui.tip(w.moreButton, "More", "Filter by rank.") end
  -- the filters in groups: who's online, class, role, alts, more
  ui.makeAreas(w, host)
  for _, x in ipairs({ 239, 450, 530, 592 }) do ui.toolbarDivider(host, x) end
  -- the columns: Name takes what the others leave
  local listW = w.width - 28
  w.cols = { role = 72, class = 96, level = 50, rank = 110, favors = 62, week = 76 }
  w.cols.name = listW - w.cols.role - w.cols.class - w.cols.level - w.cols.rank - w.cols.favors - w.cols.week
  w.nameWidth = w.cols.name - 30
  w.headers = {}
  local x = w.left
  for _, col in ipairs(guildView.COLUMNS) do
    local key = col[1]
    w.headers[key] = ui.columnHeader(host, "FantasyForceGuildCol" .. col[2], key, x, w.cols[key], col[2], function()
      guildView.sortBy(key)
      changed()
    end)
    if w.headers[key] then w.headers[key].x = x end
    x = x + w.cols[key]
  end
  if w.headers.rank then ui.tip(w.headers.rank, "Rank", "In the guild's rank order; again reverses.") end
  if w.headers.favors then
    ui.tip(w.headers.favors, "Force Favors", "Earned for deeds, all time, the player's characters together. Most first; "
      .. "again reverses.")
  end
  if w.headers.week then ui.tip(w.headers.week, "This week", "Force Favors earned since Tuesday's reset.") end
  -- remembered ranks: More open, so what's filtering is in sight
  if next(w.ranks) and w.moreButton then
    w.moreButton.open, w.moreOpen = true, true
    ui.styleChoice(w.moreButton, true)
    guildView.layout(w)
  end
  host:HookScript("OnShow", function() if w.popup then w.popup:Hide() end end)
end

-- With More open the toolbar grows by the ranks' rows, and the column headers and the list start lower.
function guildView.layout(w)
  local shift = w.moreOpen and 26 + ((w.rankRows or 1) - 1) * 22 or 0
  w.filterTop = -52 - shift
  ui.placeHeader(w, shift)
  for _, b in pairs(w.headers) do
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", w.frame, "TOPLEFT", b.x or w.left, ui.HEADER_Y - shift)
  end
end

function guildView.onLayout(w)
  local listW = w.width - 28
  local wide = math.max(0, w.width - 748)
  local rankW = 110 + math.min(50, floor(wide * 0.2))
  w.cols = { role = 72, class = 96, level = 50, rank = rankW, favors = 62, week = 76 }
  w.cols.name = listW - w.cols.role - w.cols.class - w.cols.level - w.cols.rank - w.cols.favors - w.cols.week
  w.nameWidth = w.cols.name - 30
  local x = w.left
  for _, col in ipairs(guildView.COLUMNS) do
    local key = col[1]
    local b = w.headers and w.headers[key]
    if b then
      b.x = x
      b:SetWidth(w.cols[key])
    end
    x = x + w.cols[key]
  end
  guildView.layout(w)
  for _, row in ipairs(w.rows or {}) do guildView.layoutRow(w, row) end
end

-- The rank buttons (made as the roster's ranks are known), shown while More is open.
function guildView.drawRanks(w)
  local x, rows = 6, 1
  for i, r in ipairs(w.rankList or {}) do
    local b = w.rankButtons[i]
    if not b then
      b = ui.stockButton(w.frame, 20)
      if b then
        b:SetScript("OnClick", function(self)
          w.ranks[self.rankIndex] = not w.ranks[self.rankIndex] or nil
          guildView.remember(w)
          w.offset = 0
          pcall(ui.render, w)
        end)
        w.rankButtons[i] = b
      end
    end
    if b then
      b.rankIndex = r.index
      b.text:SetText(r.name ~= "" and r.name or ("Rank " .. r.index))
      local bw = num(try(b.text.GetStringWidth, b.text), 40) + 20
      b:SetWidth(bw)
      if x > 6 and x + bw > w.width - 6 then x, rows = 6, rows + 1 end
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", w.frame, "TOPLEFT", x, -30 - (rows - 1) * 22)
      ui.styleChoice(b, w.ranks[r.index])
      if w.moreOpen then b:Show() else b:Hide() end
      x = x + bw + 4
    end
  end
  for i = #(w.rankList or {}) + 1, #w.rankButtons do w.rankButtons[i]:Hide() end
  w.rankRows = rows
end

function guildView.after(w)
  local s = guildView.sort()
  for key, b in pairs(w.headers) do ui.markSort(b, key == s.key, s.desc) end
  for class, b in pairs(w.classButtons) do ui.setToggle(b, w.classes[class], next(w.classes) ~= nil) end
  for role, b in pairs(w.roleButtons) do ui.setToggle(b, w.roles[role], next(w.roles) ~= nil) end
  if w.onlineBox then w.onlineBox:SetChecked(w.onlineOnly and true or false) end
  if w.altsBox then w.altsBox:SetChecked(w.showAlts and true or false) end
end

-- --------------------------------------------------------------- commands --

-- Every slash command, one plain line each. The window's commands list and /ff help
-- both read this list, so they never drift apart.
local COMMANDS = {
  { "/ff", "Open or close this window" },
  { "/ff bank", "Guild bank" },
  { "/ff crafts", "Who can make what" },
  { "/ff guild", "Guildmates and their alts" },
  { "/ff marked", "Who attacked you; the kill-on-sight and toxic lists" },
  { "/ff kos [why]", "Mark your target kill on sight, or open the Marked tab" },
  { "/ff kos last", "Mark the last enemy player who attacked you" },
  { "/ff kos <name>", "Mark a player by name; add \" - why\" for a reason" },
  { "/ff kos clear <name>", "Clear a mark (no name: your target's)" },
  { "/ff kos list", "Everyone marked kill on sight, in chat" },
  { "/ff kos alerts off | on", "Warnings when a marked player is near" },
  { "/ff toxic [why]", "Mark your target toxic, or open the Marked tab" },
  { "/ff toxic <name>", "Mark a player toxic by name; add \" - why\" for a reason" },
  { "/ff toxic clear <name>", "Clear a toxic mark (no name: target's)" },
  { "/ff toxic list", "Everyone marked toxic, in chat" },
  { "/ff goat [why]", "Mark GOATED (also clear, list)" },
  { "/ff tithe", "Who the guild is saving what for, and raid supplies" },
  { "/ff tithe ask <item> [count]", "Ask the guild to save an item for you (shift-click it in)" },
  { "/ff tithe done <item>", "Got enough: your ask comes off the list" },
  { "/ff tithe cancel <item>", "Take your ask off the list" },
  { "/ff tithe goal <item> <count>", "Officers: a raid supply to stock" },
  { "/ff tithe list", "Everyone's asks, in chat" },
  { "/ff tithe tips off | on", "Who an item is for, on its tooltip" },
  { "/ff favors", "Your Force Favors: the Chronicle (also top, test)" },
  { "/ff favors give <name> <n> - <why>", "Officers: award Force Favors" },
  { "/ff char", "Your character: gear, enchants and best stats" },
  { "/ff char auto on | off", "Open it with the game's character window" },
  { "/ff site", "Put your characters on the website" },
  { "/ff pots", "Auto-Potions: smart consumable macros" },
  { "/ff options", "Options" },
  { "/ff main", "Make this character your main" },
  { "/ff tags off | on", "Mains in guild chat" },
  { "/ff bankalt", "Toggle bank alt (officers; asks first)" },
  { "/ff sort", "Bank alt: sort bags, and bank while it's open" },
  { "/ff ledger", "Trade Ledger (player mats and returns)" },
  { "/ff loot rare | epic", "Raid loot to record" },
  { "/ff minimap off | on", "Minimap button" },
  { "/ff profui [blizzard|custom]", "Use Blizzard's or custom profession frames" },
  { "/ff scale", "Reset window size (corner grip scales it)" },
  { "/ff status", "Summary in chat" },
  { "/ff help", "This list in chat" },
  { "/ff reset", "Clear everything recorded (it asks first)" },
  { "/rp", "RP lines: the icon (/rp help: the rest)" },
}
ui.COMMANDS = COMMANDS

-- A command as a line: the command in gold, then what it does.
function ui.commandLine(c)
  return gameColor("NORMAL", true) .. c[1] .. "|r  " .. c[2]
end

-- The commands starting with any of the prefixes, as lines.
function ui.commandLines(...)
  local prefixes, out = { ... }, {}
  for _, c in ipairs(COMMANDS) do
    for _, p in ipairs(prefixes) do
      if c[1] == p or c[1]:sub(1, #p + 1) == p .. " " then
        out[#out + 1] = ui.commandLine(c)
        break
      end
    end
  end
  return out
end

-- Every command as two columns of lines, split where a group ends ("/ff kos ...", "/accent ...") nearest the middle.
function ui.commandColumns()
  local function group(c) return c[1]:match("^/ff %S+") or c[1]:match("^%S+") end
  local split, best = #COMMANDS, math.huge
  for i = 2, #COMMANDS do
    local off = math.abs((i - 1) - #COMMANDS / 2)
    if group(COMMANDS[i]) ~= group(COMMANDS[i - 1]) and off < best then split, best = i - 1, off end
  end
  local left, right = {}, {}
  for i, c in ipairs(COMMANDS) do table.insert(i <= split and left or right, ui.commandLine(c)) end
  return left, right
end

function ui.printHelp(...)
  for _, line in ipairs(ui.commandLines(...)) do print_(line) end
end

-- ---------------------------------------------------------------- setters --
-- A command and its control call the same function, and both leave the window showing the new
-- state. Each returns the line the command prints; controls print nothing.

local cmd = {}
-- the Marked tab: kill-on-sight and toxic marks, and who attacked you (filled in the kill-on-sight section)
local kosView = { key = "Kos", nameWidth = 260, noFilters = true, searchWidth = 200, emptyWidth = 400,
  left = 4, rightInset = ui.MD.rightInset, filterTop = ui.MD.filterTop, pickKey = "kosPick", collapsed = {} }
-- TOP: where the pages start, below the title bar and the portrait (nothing sits under the portrait), as in
-- the game's own portrait windows (their inset starts 60 down)
local panel = { pages = {}, tabs = {}, W = 760, H = 528, TOP = -62,
  views = { Bank = bankWindow, Crafts = craftsWindow, Guild = guildView, Kos = kosView },
  ICON = "Interface\\AddOns\\FantasyForce\\Media\\Icon",
  TABS = { { key = "Bank", label = "Bank" }, { key = "Crafts", label = "Crafting" }, { key = "Guild", label = "Guild" },
    { key = "Kos", label = "Marked" }, { key = "Site", label = "Website" }, { key = "Options", label = "Options" } } }

-- Something a control shows changed (by a command, a control or the game): show it.
function ui.changed()
  if panel.frame and ui.visible(panel.frame) then pcall(panel.refresh) end
end

-- An officer: this character, or (by the guild roster) another of this account's, since a bank alt is seldom an
-- officer itself.
function ui.officerAccount()
  if isOfficer() then return true end
  local db = initDB()
  local g = type(db.guild) == "table" and db.guild or nil
  if not g or type(g.members) ~= "table" or str(g.name) ~= myGuild() then return false end
  for _, m in ipairs(g.members) do
    if type(m) == "table" and db.characters[str(m.name)] and num(m.rankIndex, 99) <= 1 then return true end
  end
  return false
end

-- Who has Set bank alt: officers, and the bank alt (to stop sharing).
function ui.canSetBankAlt()
  return isBankAlt() or ui.officerAccount()
end

function cmd.bankAlt(on)
  local db = initDB()
  if type(db.bankAlts) ~= "table" then db.bankAlts = {} end
  local me = readName()
  if on == nil then on = not db.bankAlts[me] end
  if on and not db.bankAlts[me] and not ui.officerAccount() then
    ui.changed()
    return "only officers set the bank alt: ask an officer to set it."
  end
  if on then
    db.bankAlts[me] = true
    recordAltBank(false)
  else
    db.bankAlts[me] = nil
  end
  ui.changed()
  if on then return me .. " is now the guild's bank alt: its bags and bank are recorded." end
  return me .. " is no longer the guild's bank alt."
end

-- the Bank tab's Set bank alt button (made before cmd)
function ui.setBankAlt(on)
  local said = cmd.bankAlt(on)
  if ui.windows.Bank then pcall(ui.render, ui.windows.Bank) end
  return said
end

-- Asks before something hard to take back: one sentence, Confirm and Cancel (its X cancels too). One at a time: a
-- new ask takes the place of the one showing, which counts as cancelled.
function ui.confirm(text, onConfirm, onCancel)
  local p = ui.confirmPopup
  if not p then
    p = ui.popup(UIParent, 300, 100)
    if not p then return false end
    p:SetPoint("CENTER", UIParent, "CENTER", 0, 140)
    p.title:SetText("Fantasy Force")
    p.text = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    p.text:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -34)
    p.text:SetWidth(276)
    p.text:SetJustifyH("LEFT")
    p.ok = ui.button(p, 40, -64, 104, "Confirm", function()
      local fn = p.onConfirm
      p.onConfirm, p.onCancel = nil, nil
      p:Hide()
      if fn then pcall(fn) end
    end)
    p.cancel = ui.button(p, 156, -64, 104, "Cancel", function() p:Hide() end)
    p:SetScript("OnHide", function()
      local fn = p.onCancel
      p.onConfirm, p.onCancel = nil, nil
      if fn then pcall(fn) end
    end)
    ui.confirmPopup = p
  end
  if p:IsShown() then p:Hide() end
  p.text:SetText(text)
  local y = -44 - num(try(p.text.GetStringHeight, p.text), 24)
  for _, b in ipairs({ { p.ok, 40 }, { p.cancel, 156 } }) do
    if b[1] then
      b[1]:ClearAllPoints()
      b[1]:SetPoint("TOPLEFT", p, "TOPLEFT", b[2], y)
    end
  end
  p:SetHeight(-y + 32)
  p.onConfirm, p.onCancel = onConfirm, onCancel
  p:Show()
  return true
end

-- A command that asks first (/ff reset, /ff bankalt) is confirmed by Confirm, or by typing it again within a minute.
-- True when this was the confirm (onConfirm has run); else it asked.
ui.typedAt, ui.TYPE_AGAIN = {}, 60
function ui.confirmTyped(key, text, onConfirm, onCancel)
  local at = ui.typedAt[key]
  if at and time() - at <= ui.TYPE_AGAIN then
    ui.typedAt[key] = nil
    local p = ui.confirmPopup
    if p and p:IsShown() then
      p.onConfirm, p.onCancel = nil, nil
      p:Hide()
    end
    onConfirm()
    return true
  end
  ui.confirm(text, function()
    ui.typedAt[key] = nil
    onConfirm()
  end, function()
    ui.typedAt[key] = nil
    if onCancel then onCancel() end
  end)
  ui.typedAt[key] = time()
  return false
end

-- Set bank alt (the Bank tab's button, Options, /ff bankalt): stopping is at once; starting is for officers and asks
-- first, since the newest bank alt's bags, bank and gold become the guild bank everyone sees. typed: from
-- /ff bankalt. Returns the line to print, or nil.
function ui.askBankAlt(on, typed)
  if on == nil then on = not isBankAlt() end
  if not on or isBankAlt() then return ui.setBankAlt(on) end
  if not ui.officerAccount() then return cmd.bankAlt(true) end
  local me, b = readName(), bankData()
  local other = type(b) == "table" and b.source == "alt" and str(b.by) ~= "" and b.by ~= me and b.by or nil
  local text = "Share " .. me .. "'s bags, bank and gold as the guild bank"
    .. (other and (", in place of " .. other .. "'s") or "") .. "?"
  local function yes()
    local line = ui.setBankAlt(true)
    if typed then print_(line) end
  end
  if not typed then
    ui.confirm(text, yes, ui.changed)
    return nil
  end
  if ui.confirmTyped("bankalt", text, yes, ui.changed) then return nil end
  return "it asks first: press Confirm, or type /ff bankalt again within a minute."
end

function cmd.loot(rare)
  local db = initDB()
  db.lootQuality = rare and 3 or 4
  ui.changed()
  return "raid loot recorded from " .. (rare and "rare (blue)" or "epic (purple)") .. " up."
end

function cmd.main()
  local db, guild = initDB(), myGuild()
  if guild == "" then return "mains are kept per guild: join one first." end
  if type(db.mains) ~= "table" then db.mains = {} end
  db.mains[guild] = readName()
  recordCharacter()
  onDataChanged()
  ui.changed()
  return readName() .. " is now your main in " .. guild .. "."
end

function cmd.tags(on)
  local db = initDB()
  if on then db.tags = nil else db.tags = false end
  ui.changed()
  if on then return "guild chat shows a speaker's main in front of their alts." end
  return "guild chat no longer shows mains in front of alts."
end

function cmd.minimap(show)
  local db = initDB()
  if type(db.minimap) ~= "table" then db.minimap = {} end
  db.minimap.hide = not show or nil
  ui.placeMinimap()
  ui.changed()
  return show and "the minimap button is back." or "the minimap button is hidden: /ff minimap on brings it back."
end

-- Global account-wide switch: disable all custom Fantasy Force profession windows
-- (Cooking, First Aid, and all 7 primary professions) and use Blizzard's default frames instead.
local function useBlizzardProfFrames()
  return initDB().useBlizzardProfFrames == true
end

local function setUseBlizzardProfFrames(on)
  local flag = on and true or false
  initDB().useBlizzardProfFrames = flag and true or nil
  if flag then
    if ns.profOverview and ns.profOverview.isOpen and ns.profOverview.isOpen() then
      pcall(ns.profOverview.close, true)
    end
    if ns.cookingUI and ((ns.cookingUI.isOpen and ns.cookingUI.isOpen()) or ns.cookingUI.atCooking) then
      if ns.cookingUI.showBlizzardUI then pcall(ns.cookingUI.showBlizzardUI) end
    end
    if ns.firstAidUI and ((ns.firstAidUI.isOpen and ns.firstAidUI.isOpen()) or ns.firstAidUI.atFirstAid) then
      if ns.firstAidUI.showBlizzardUI then pcall(ns.firstAidUI.showBlizzardUI) end
    end
    if ns.profStudio and ((ns.profStudio.isOpen and ns.profStudio.isOpen())
        or (type(ns.profStudio.session) == "table" and ns.profStudio.session.open)) then
      if ns.profStudio.showBlizzardUI then pcall(ns.profStudio.showBlizzardUI) end
    end
  else
    if ns.cookingUI and ns.cookingUI.syncGlobalProfPref then pcall(ns.cookingUI.syncGlobalProfPref) end
    if ns.firstAidUI and ns.firstAidUI.syncGlobalProfPref then pcall(ns.firstAidUI.syncGlobalProfPref) end
    if ns.profStudio and ns.profStudio.syncGlobalProfPref then pcall(ns.profStudio.syncGlobalProfPref) end
  end
  if panel.refreshOptions then pcall(panel.refreshOptions) end
  ui.changed()
  return flag
end

function cmd.profui(arg)
  local a = str(arg):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if a == "" or a == "status" then
    if useBlizzardProfFrames() then
      return "Profession frames: using Blizzard's default frames (/ff profui custom to re-enable custom UIs)."
    end
    return "Profession frames: using custom Fantasy Force frames (/ff profui blizzard to use Blizzard's)."
  elseif a == "blizzard" or a == "blizz" or a == "on" or a == "default" then
    setUseBlizzardProfFrames(true)
    return "Profession frames: using Blizzard's default frames (custom profession UIs disabled)."
  elseif a == "custom" or a == "ff" or a == "off" then
    setUseBlizzardProfFrames(false)
    return "Profession frames: using custom Fantasy Force frames (per-profession settings active)."
  elseif a == "toggle" then
    local nowBlizz = setUseBlizzardProfFrames(not useBlizzardProfFrames())
    if nowBlizz then
      return "Profession frames: using Blizzard's default frames (custom profession UIs disabled)."
    end
    return "Profession frames: using custom Fantasy Force frames (per-profession settings active)."
  end
  return "Usage: /ff profui [blizzard|custom] (currently: " .. (useBlizzardProfFrames() and "Blizzard" or "custom") .. ")."
end

-- ----------------------------------------------------------------- window --
-- /ff: one window, tabs along the bottom (Bank, Crafting, Guild, Website, Options). The guild's round
-- icon sits on its top-left corner like a portrait. The header has the character's name and the commands
-- list icon. Short words on every face; the why is in tooltips.

-- A tooltip on any frame: a title and a line (either may be a function, read when shown). place, if given, puts it
-- somewhere else than the frame's top right: place(tt, f), after it's owned with ANCHOR_NONE (as the wheel's own).
function ui.tip(f, title, text, place)
  if not f or not title then return end
  local function enter(self)
    local tt = GameTooltip
    local head = title
    if type(title) == "function" then head = title() end
    if not tt or not head then return end -- a title function with nothing to say: no tooltip
    if type(place) == "function" then
      try(tt.SetOwner, tt, self, "ANCHOR_NONE")
      try(tt.ClearAllPoints, tt)
      pcall(place, tt, self)
    else
      try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
    end
    try(tt.SetText, tt, head)
    local t = type(text) == "function" and text() or text
    if t then
      local r, g, b = gameColor("HIGHLIGHT")
      try(tt.AddLine, tt, t, r, g, b, true)
    end
    try(tt.Show, tt)
  end
  if f.HookScript then
    f:HookScript("OnEnter", enter)
    f:HookScript("OnLeave", H.hideTooltip)
  else
    f:SetScript("OnEnter", enter)
    f:SetScript("OnLeave", H.hideTooltip)
  end
end

-- A small plain button styled by colour: only where the game's button templates are missing.
function ui.choiceButton(parent, height)
  local b = newFrame("Button", nil, parent)
  if not b then return nil end
  b:SetHeight(height or 18)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints()
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.text:SetPoint("CENTER")
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  H.setColor(hl, 1, 1, 1, 0.12)
  return b
end

-- The game's red button (UIPanelButtonTemplate) with its label in b.text; the plain one without it.
function ui.stockButton(parent, height)
  local b = newFrame("Button", nil, parent, "UIPanelButtonTemplate")
  if b then
    b:SetHeight(height or 22)
    b:SetText(" ")
    b.text = b.Text or try(b.GetFontString, b)
    if b.text and b.text.SetText then
      b.stock = true
      return b
    end
    b:Hide()
  end
  b = ui.choiceButton(parent, height)
  if b then ui.styleChoice(b, false) end
  return b
end

-- Picked or not: a stock button keeps its highlight lit; the plain one changes colour. Never a size change.
function ui.styleChoice(b, picked)
  b.picked = picked and true or false
  if b.stock then
    if picked then try(b.LockHighlight, b) else try(b.UnlockHighlight, b) end
  elseif picked then
    b.text:SetTextColor(gameColor("NORMAL"))
    H.setColor(b.bg, 0.35, 0.27, 0.05, 0.9)
  else
    b.text:SetTextColor(gameColor("HIGHLIGHT"))
    H.setColor(b.bg, 0.12, 0.12, 0.12, 0.8)
  end
end

-- A row of choices { value, label, tooltip? } as the game's radio buttons (plain buttons without the
-- template); row.set(value) shows which is picked.
-- width (optional): the choices wrap onto a next line (22 below) rather than run past x + width; still one choice.
function ui.choiceRow(parent, x, y, options, onPick, width)
  local row, cx, y0 = { buttons = {} }, x, y
  local function wrap(b, bw, dy)
    if width and cx > x and cx + bw - 10 > x + width then
      cx, y = x, y - 22
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", parent, "TOPLEFT", cx, y - dy)
    end
  end
  for i, o in ipairs(options) do
    local b, bw = newFrame("CheckButton", nil, parent, "UIRadioButtonTemplate"), nil
    if b then
      b.radio = true
      b:SetSize(16, 16)
      b:SetPoint("TOPLEFT", parent, "TOPLEFT", cx, y - 2)
      b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      b.text:SetPoint("LEFT", b, "RIGHT", 2, 0)
      b.text:SetText(o[2])
      local lw = num(try(b.text.GetStringWidth, b.text), 40)
      try(b.SetHitRectInsets, b, 0, -(lw + 2), 0, 0)
      bw = 18 + lw + 10
      wrap(b, bw, 2)
    else
      b = ui.choiceButton(parent, 20)
      if b then
        b.text:SetText(o[2])
        bw = num(try(b.text.GetStringWidth, b.text), 40) + 18
        b:SetWidth(bw)
        b:SetPoint("TOPLEFT", parent, "TOPLEFT", cx, y)
        bw = bw + 4
        wrap(b, bw, 0)
      end
    end
    if b then
      b.value = o[1]
      b:SetScript("OnClick", function(self)
        row.set(self.value)
        pcall(onPick, self.value)
      end)
      ui.tip(b, o[3] and o[2], o[3])
      cx = cx + bw
      row.buttons[i] = b
    end
  end
  row.height = (y0 - y) + 22 -- how tall its lines run, from y
  function row.set(value)
    for _, b in ipairs(row.buttons) do
      if b.radio then
        b.picked = b.value == value
        b:SetChecked(b.picked)
      else
        ui.styleChoice(b, b.value == value)
      end
    end
  end
  function row.show(on)
    for _, b in ipairs(row.buttons) do
      if on then b:Show() else b:Hide() end
    end
  end
  return row
end

function ui.check(parent, x, y, label, onClick, tip)
  local cb = newFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  if not cb then
    cb = newFrame("CheckButton", nil, parent)
    if not cb then return nil end
    try(cb.SetNormalTexture, cb, "Interface\\Buttons\\UI-CheckBox-Up")
    try(cb.SetPushedTexture, cb, "Interface\\Buttons\\UI-CheckBox-Down")
    try(cb.SetHighlightTexture, cb, "Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
    try(cb.SetCheckedTexture, cb, "Interface\\Buttons\\UI-CheckBox-Check")
  end
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  cb.label = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  cb.label:SetPoint("LEFT", cb, "RIGHT", 2, 1)
  cb.label:SetText(label)
  try(cb.SetHitRectInsets, cb, 0, -(num(try(cb.label.GetStringWidth, cb.label), 40) + 2), 0, 0)
  cb:SetScript("OnClick", function(self) pcall(onClick, self:GetChecked() and true or false) end)
  ui.tip(cb, tip and label, tip)
  return cb
end

function ui.button(parent, x, y, width, label, onClick, tip)
  local b = newFrame("Button", nil, parent, "UIPanelButtonTemplate")
  if b then
    b:SetText(label)
  else
    b = ui.choiceButton(parent, 22)
    if not b then return nil end
    b.text:SetText(label)
    ui.styleChoice(b, false)
  end
  b:SetSize(width, 22)
  b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  b:SetScript("OnClick", function() pcall(onClick) end)
  ui.tip(b, tip and label, tip)
  return b
end

-- A small icon button with a tooltip (name: a global name, for a frame of our own others may look for).
function ui.iconButton(parent, texture, size, title, text, onClick, name)
  local b = newFrame("Button", name, parent)
  if not b then return nil end
  b:SetSize(size, size)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  b.icon:SetTexture(texture)
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetTexture(texture)
  try(hl.SetBlendMode, hl, "ADD")
  b.hl = hl
  b:SetScript("OnClick", function(self) pcall(onClick, self) end)
  ui.tip(b, title, text)
  return b
end

-- A small "More" button folding rarely used controls; its highlight stays lit while it's open.
function ui.more(parent, x, y, onToggle)
  local b = ui.stockButton(parent, 20)
  if not b then return nil end
  b.text:SetText("More")
  b:SetWidth(num(try(b.text.GetStringWidth, b.text), 30) + 24)
  b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  b.open = false
  ui.styleChoice(b, false)
  b:SetScript("OnClick", function(self)
    self.open = not self.open
    ui.styleChoice(self, self.open)
    pcall(onToggle, self.open)
  end)
  return b
end

function panel.headerText()
  local me = readName()
  if myGuild() == "" then return me end
  local e = mainIndex()[me]
  if e and e.main ~= me then return me .. "  " .. ui.quiet(true) .. "(alt of " .. e.main .. ")|r" end
  return me .. " " .. ui.STAR
end

-- The page's sections, each a charcoal panel of its own under the one before (so one that opens its More moves the
-- rest down), with two columns of controls. Roleplay and Force Favors share the last row, each half across.
panel.SECTION_H = { character = 154, chat = 102, roleplay = 108, favors = 108, more = 24 }
function panel.makeOptions(page)
  local o, LEFT, RIGHT = {}, 12, 376
  panel.options = o
  local above
  -- beside: the section this one sits to the right of, in its row (both half across); else it's under the one before
  local function section(key, text, beside)
    local s = newFrame("Frame", nil, page)
    local full, half = panel.W - 16, floor((panel.W - 16 - 6) / 2)
    s:SetSize((beside or key == "roleplay" and ns.favors) and half or full, panel.SECTION_H[key])
    if beside then s:SetPoint("TOPLEFT", beside, "TOPRIGHT", 6, 0)
    elseif above then s:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -5)
    else s:SetPoint("TOPLEFT", page, "TOPLEFT", 2, -2) end
    ui.panel(s, ui.LOOK.side, 0, 22)
    local h = s:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    h:SetPoint("LEFT", s, "TOPLEFT", LEFT - 2, -12)
    h:SetText(text)
    s.title = h
    if not beside then above = s end
    o[key .. "Section"] = s
    return s
  end
  local function line(s, x, y, width)
    local fs = s:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", s, "TOPLEFT", x, y)
    fs:SetWidth(width)
    fs:SetJustifyH("LEFT")
    return fs
  end
  -- a section's More, at the right end of its title band
  local function more(s)
    local b = ui.more(s, 0, 0, function() panel.refreshOptions() end)
    if b then
      b:ClearAllPoints()
      b:SetPoint("TOPRIGHT", s, "TOPRIGHT", -3, -2)
    end
    return b
  end
  -- a tick's box has room round it: 4 further left, its edge is level with the text above
  local function check(s, x, y, ...) return ui.check(s, x - 4, y, ...) end
  local function keyLine(l)
    o.keyStatus = l
    panel.optionsStatus()
  end

  local s = section("character", "Character")
  o.main = line(s, LEFT, -34, 200)
  -- there's no "set alt": every other character on the account is the main's alt
  o.altsHint = ui.quietText(line(s, LEFT, -47, 200))
  o.altsHint:SetText("Your other characters are its alts.")
  o.setMain = ui.button(s, 226, -33, 90, "Set main", function() cmd.main() end,
    "Make this character your main in this guild.")
  o.rolesLabel = line(s, RIGHT, -39, 40)
  o.rolesLabel:SetText("Roles")
  o.roles = {}
  for i, role in ipairs(ui.ROLE_ORDER) do
    o.roles[role] = ui.toggleIcon(s, 22, function(t) ui.roleTexture(t, role) end, ui.ROLES[role].name,
      "Guildmates see your roles.", function(self) ui.setRole(readName(), role, not self.on) end)
    if o.roles[role] then o.roles[role]:SetPoint("TOPLEFT", s, "TOPLEFT", RIGHT + 44 + (i - 1) * 28, -33) end
  end
  o.minimap = check(s, LEFT, -58, "Minimap button", function(on) cmd.minimap(on) end,
    "A round button on the minimap that opens this window.")
  o.bankAlt = check(s, RIGHT, -58, "Bank alt", function(on) ui.askBankAlt(on) end,
    "Share this character's bags, bank and gold as the guild bank (officers; it asks first).")
  -- under it, on the bank alt only: the Guild Bank window at the bank (BankView.lua), and the Sort on opening the bank
  -- (BankSort.lua)
  if ns.bankView then
    o.bankReplace = check(s, LEFT + 148, -58, "Replace in-game bank UI", function(on) ns.bankView.setReplacesBank(on) end,
      "Replaces Blizzard's Guild Bank and (for the bank alt) Bank windows with FantasyForce's sorted view out of combat. Off: shows Blizzard's window.")
    o.bankView = check(s, RIGHT + 22, -154, "Open the Guild Bank view at the bank", function(on) ns.bankView.setOpensAtBank(on) end,
      "At the bank, FantasyForce's sorted Guild Bank view opens automatically. Off: only Blizzard's bank window.")
  end
  if ns.bankSort then
    o.sortOnOpen = check(s, RIGHT + 22, ns.bankView and -178 or -154, "Sort the bank when I open it",
      function(on) ns.bankSort.setSortsOnOpen(on) end,
      "Each time you open the bank, its things and your bags go into the guild bank's order.")
  end
  if ns.tradeLedger then
    o.tradeLedger = check(s, RIGHT + 110, -58, "Show Trade Ledger beside Trade",
      function(on) ns.tradeLedger.setAutoOpenOnTrade(on) end,
      "Automatically open the compact Trade Ledger drawer beside the Trade window when trading.")
  end
  o.useBlizzProf = check(s, LEFT, -82, "Use Blizzard profession frames", function(on)
    setUseBlizzardProfFrames(on)
  end, "Global setting: disable all custom Fantasy Force profession windows (Cooking, First Aid, Alchemy, Enchanting, Engineering, Blacksmithing, Tailoring, Leatherworking, Smelting) and use Blizzard's default frames instead.")
  if ns.char and type(ns.char.charKeySpot) == "function" then
    o.charKey = ns.char.charKeySpot(s, RIGHT, -82, 216, keyLine)
  end
  o.cookingReplace = check(s, LEFT, -106, "Replace Cooking UI", function(on)
    if ns.cookingUI and ns.cookingUI.setReplacesCooking then ns.cookingUI.setReplacesCooking(on) end
  end, "Replaces Blizzard's Cooking window with Hearth & Kettle out of combat. Off: shows Blizzard's window.")
  o.firstAidReplace = check(s, LEFT + 174, -106, "Replace First Aid UI", function(on)
    if ns.firstAidUI and ns.firstAidUI.setReplacesFirstAid then ns.firstAidUI.setReplacesFirstAid(on) end
  end, "Replaces Blizzard's First Aid window with Field Medic's Satchel out of combat. Off: shows Blizzard's window.")
  o.profReplace = check(s, RIGHT, -106, "Replace Primary Profession UIs", function(on)
    if ns.profStudio and type(ns.profStudio.keys) == "function" and type(ns.profStudio.setReplaces) == "function" then
      for _, k in ipairs(ns.profStudio.keys()) do ns.profStudio.setReplaces(k, on) end
    end
  end, "Replaces Blizzard's Alchemy, Enchanting, Engineering, Blacksmithing, Tailoring, Leatherworking, Smelting, and Poisons windows out of combat. Individual toggles: /ff <prof> on|off or Blizzard UI button.")
  o.noMountInInstance = check(s, LEFT, -130, "Skip mounted set in dungeons / raids", function(on)
    if ns.char and type(ns.char.setSkipMountSetInInstances) == "function" then
      ns.char.setSkipMountSetInInstances(on)
    else
      if on then initDB().skipMountSetInInstances = nil else initDB().skipMountSetInInstances = false end
    end
  end, "Keep your combat gear on when mounting inside 5-player dungeons and raids (still swaps in the open world and battlegrounds).")
  o.moreCharacter = more(s)
  if ns.combatJuice then
    o.combatJuice = ui.stockButton(s, 20)
    if o.combatJuice then
      o.combatJuice:SetText("Combat Juice")
      o.combatJuice:SetWidth(num(try(o.combatJuice.text.GetStringWidth, o.combatJuice.text), 70) + 24)
      o.combatJuice:SetPoint("TOPRIGHT", s, "TOPRIGHT", -62, -2)
      o.combatJuice:SetScript("OnClick", function() ns.combatJuice.togglePanel() end)
      ui.tip(o.combatJuice, "Combat Juice (/ff juice)", "Arcane/Fire Mage visual & audio feedback controls and live audition panel.")
    end
  end
  if ns.autoPots then
    o.autoPots = ui.stockButton(s, 20)
    if o.autoPots then
      o.autoPots:SetText("Auto-Potions")
      o.autoPots:SetWidth(num(try(o.autoPots.text.GetStringWidth, o.autoPots.text), 70) + 24)
      if o.combatJuice then o.autoPots:SetPoint("TOPRIGHT", o.combatJuice, "TOPLEFT", -6, 0)
      else o.autoPots:SetPoint("TOPRIGHT", s, "TOPRIGHT", -62, -2) end
      o.autoPots:SetScript("OnClick", function() ns.autoPots.togglePanel() end)
      ui.tip(o.autoPots, "Auto-Potions (/ff pots)", "Macros that use the best healing, mana, bandage, food and utility items you carry.")
    end
  end
  o.lootLabel = line(s, LEFT, -158, 70)
  o.lootLabel:SetText("Raid loot")
  o.loot = ui.choiceRow(s, 86, -154, { { "rare", "Rare+", "Record rare (blue) raid loot and better." },
    { "epic", "Epic", "Record epic (purple) raid loot and better." } }, function(v) cmd.loot(v == "rare") end)

  s = section("chat", "Chat")
  o.tags = check(s, LEFT, -28, "Mains in chat", function(on) cmd.tags(on) end,
    "Show a guildmate's main in front of what they say on an alt.")
  o.alerts = check(s, LEFT, -52, "Craft pop-ups", function(on)
    if on then initDB().requestAlerts = nil else initDB().requestAlerts = false end
    panel.refreshOptions()
  end, "The game's crafting toast at the top of the screen when someone asks for something you can make, and when "
    .. "yours is claimed or made. The chat line shows either way.")
  -- under the tick it belongs to
  o.alertSound = check(s, LEFT + 22, -76, "Pop-up sound", function(on)
    if on then initDB().alertSound = nil else initDB().alertSound = false end
  end, "The game's recipe toast sound with the pop-up.")
  o.kosAlerts = check(s, RIGHT, -28, "Kill-on-sight alerts", function(on)
    if on then initDB().kosAlerts = nil else initDB().kosAlerts = false end
  end, "A chat line and a warning sound when a marked player is near, and the chat line and notice when an enemy "
    .. "player attacks you. The skulls still show without them.")
  o.toxicAlerts = check(s, RIGHT, -52, "Toxic alerts", function(on)
    if on then initDB().toxicAlerts = nil else initDB().toxicAlerts = false end
  end, "A foul womp womp and a chat line when a toxic player is near, once an hour each. The badge still shows without them, "
    .. "and whispers, invites and joining your group still warn.")
  o.goatAlerts = check(s, RIGHT, -76, "GOATED alerts", function(on)
    if on then initDB().goatAlerts = nil else initDB().goatAlerts = false end
  end, "A goat bleat, a brief fading goat over their head, and a chat line when a GOATED player is near, once an hour each (quiet while you stay in the same group). Their portrait goat still shows without them.")
  o.titheTips = check(s, LEFT + 182, -28, "Tithe tooltips", function(on)
    if on then initDB().titheTips = nil else initDB().titheTips = false end
  end, "Item tooltips say who the guild is saving an item for.")

  -- Roleplay (RpChat.lua and on): your voice with Change voice (the voice wizard), and the RP wheel's key (RpPie.lua's
  -- Wheel key spot; its lines on the footer). The Director, 18 Dec: "make it easy from the ff addon".
  local rp = ns.rp
  if rp then
    s = section("roleplay", "Roleplay")
    o.voice = line(s, LEFT, -37, 90)
    o.changeVoice = ui.button(s, LEFT + 94, -32, 90, "Change voice", function() rp.openWizard() end,
      "The voice wizard: four questions, and your character's voice.")
    o.wheelKey = rp.pieKeySpot(s, LEFT + 194, -32, 155, keyLine)
    -- the Smart buff key (RpBuffKey.lua) under it, their buttons lined up at the right
    if rp.buffKeySpot then o.buffKey = rp.buffKeySpot(s, LEFT + 174, -56, 175, keyLine) end
    -- where lines go, Say or Group (RpChat's toggle, as the editor's and the tapped pie's chip), at the title's right end
    if rp.chatSpot then o.chatWay = rp.chatSpot(s, floor(s:GetWidth()) - 124, -1, 120) end
    -- which of your class's spells the pie and the wheel hold (RpWheelSpells.lua): its panel beside this window. In
    -- the title band, where the other sections have More (the row under it is full), just left of Lines to.
    o.wheelSpells = ui.stockButton(s, 20)
    if o.wheelSpells then
      local b = o.wheelSpells
      b:SetText("Wheel spells")
      b:SetWidth(num(try(b.text.GetStringWidth, b.text), 60) + 24)
      b:SetPoint("TOPRIGHT", s, "TOPRIGHT", o.chatWay and -130 or -3, -2)
      b:SetScript("OnClick", function()
        local why = rp.openWheelSpells and rp.openWheelSpells(panel.frame)
        if why then print_(why) end
      end)
      ui.tip(b, "Wheel spells", "Your class's spells on the RP wheel: tick to put one on, untick to take it off "
        .. "(its lines kept).")
    end
    if ns.RpAutoYell then
      o.autoYell = check(s, LEFT, -56, "Auto-yell if far", function(on)
        ns.RpAutoYell.setEnabled(on)
      end, "Automatically yell call-out RP lines (/say) when your target or visible teammates are out of /say range (~28 yd). Quiet or personal lines stay in /say.")
    end
    if ns.RpDrunk then
      o.drunkRp = check(s, LEFT, -80, "Drunk RP", function(on)
        ns.RpDrunk.setEnabled(on)
      end, "Act drunk across RP lines and comment on drunk players via Smart Context and Talk (/rp drunk). Zero auto-chat.")
    end
    if ns.rpBuffs and type(ns.rpBuffs.refreshLabel) == "function" then
      o.smartBuffs = ui.button(s, LEFT + 94, -80, 106, "Smart Buffs...", function()
        if ns.rpBuffMenu and type(ns.rpBuffMenu.toggle) == "function" then
          local why = ns.rpBuffMenu.toggle(panel.frame)
          if why then print_(why) end
        end
      end, "Choose which buffs Smart Buff keeps up and reorder their cast priority (/rp buffs).")
      o.buffRefresh = ui.button(s, LEFT + 207, -80, 140, "Smart buff: " .. ns.rpBuffs.refreshLabel(), function() end)
      if o.buffRefresh then
        try(o.buffRefresh.RegisterForClicks, o.buffRefresh, "LeftButtonUp", "RightButtonUp")
        o.buffRefresh:SetScript("OnClick", function(self, btn)
          if btn == "RightButton" then
            ns.rpBuffs.setRefreshSeconds(ns.rpBuffs.REFRESH)
          else
            ns.rpBuffs.cycleRefresh()
          end
          local lbl = "Smart buff: " .. ns.rpBuffs.refreshLabel()
          if self.text then self.text:SetText(lbl) else self:SetText(lbl) end
        end)
        ui.tip(o.buffRefresh, "Smart buff refresh",
          "Show a buff as needed when under this much time left (default 3m). Click to cycle (1m, 2m, 3m, 5m, 10m); right-click to reset to 3m.")
      end
    end
  end

  -- Force Favors (Favors.lua): your total and title, the Chronicle, and for officers the weekly herald's switch;
  -- beside Roleplay, its three nearer together
  if ns.favors then
    local beside = o.roleplaySection
    s = section("favors", "Force Favors", beside)
    o.favors = line(s, LEFT, -37, beside and 140 or 206)
    o.chronicle = ui.button(s, beside and LEFT + 148 or 226, -32, 90, "Chronicle", function() ns.favors.toggleChronicle() end,
      "Your deed lines, newest first.")
    o.herald = check(s, beside and LEFT + 250 or RIGHT, -31, "Weekly herald", function(on)
      ns.favors.setHerald(on)
      panel.refreshOptions()
    end, "Once a week, after Tuesday's reset, one officer's addon names the week's top three in guild chat. Officers "
      .. "switch it for the whole guild.")
  end

  -- what to press, where the other tabs have their footer (a Wheel key's line over it while it's new)
  o.status = page:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  o.status:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 8, 4)
  o.status:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -8, 4)
  o.status:SetJustifyH("LEFT")
  ui.textIn(o.status, ui.LOOK.footer)
  page:HookScript("OnHide", function()
    o.keyStatus = nil
    panel.optionsStatus()
  end)
end

-- The Options footer: the Wheel key's last line.
function panel.optionsStatus()
  local o = panel.options
  if o and o.status then o.status:SetText(o.keyStatus or "") end
end

-- Reflows Options sections and two-column controls for the page's current width.
function panel.layoutOptions(width)
  local o = panel.options
  if not o then return end
  local sW, LEFT = width - 4, 12
  local RIGHT = floor(sW / 2) + 4
  local function place(f, s, x, y)
    if not (f and s) then return end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", s, "TOPLEFT", x, y)
  end
  for _, k in ipairs({ "characterSection", "chatSection" }) do
    if o[k] then o[k]:SetWidth(sW) end
  end
  local half = floor((sW - 6) / 2)
  local sideBySide = o.roleplaySection and o.favorsSection
  if o.roleplaySection then
    local rpW = sideBySide and half or sW
    o.roleplaySection:SetWidth(rpW)
    place(o.chatWay, o.roleplaySection, rpW - 124, -1)
  end
  if o.favorsSection then
    o.favorsSection:SetWidth(sideBySide and (sW - 6 - half) or sW)
  end
  local cs = o.characterSection
  if cs then
    place(o.rolesLabel, cs, RIGHT, -39)
    for i, role in ipairs(ui.ROLE_ORDER) do
      place(o.roles[role], cs, RIGHT + 44 + (i - 1) * 28, -33)
    end
    place(o.bankAlt, cs, RIGHT - 4, -58)
    place(o.tradeLedger, cs, RIGHT + 106, -58)
    place(o.useBlizzProf, cs, LEFT - 4, -82)
    if o.charKey and o.charKey.place then o.charKey.place(RIGHT, -82) end
    place(o.cookingReplace, cs, LEFT - 4, -106)
    place(o.firstAidReplace, cs, LEFT + floor((RIGHT - LEFT) * 0.48) - 4, -106)
    place(o.profReplace, cs, RIGHT - 4, -106)
    place(o.noMountInInstance, cs, LEFT - 4, -130)
    place(o.bankView, cs, RIGHT + 18, -154)
    place(o.sortOnOpen, cs, RIGHT + 18, o.bankView and -178 or -154)
  end
  local chs = o.chatSection
  if chs then
    local mid = LEFT + floor((RIGHT - LEFT) * 0.5)
    place(o.titheTips, chs, mid - 4, -28)
    place(o.kosAlerts, chs, RIGHT - 4, -28)
    place(o.toxicAlerts, chs, RIGHT - 4, -52)
    place(o.goatAlerts, chs, RIGHT - 4, -76)
  end
  if o.favorsSection then
    place(o.herald, o.favorsSection, sideBySide and (LEFT + 250 - 4) or (RIGHT - 4), -29)
  end
end

local function setChecked(cb, on)
  if cb then try(cb.SetChecked, cb, on and true or false) end
end

local function showIf(f, on)
  if not f then return end
  if on then f:Show() else f:Hide() end
end

function panel.refreshOptions()
  local o = panel.options
  if not o then return end
  local db, me, guild = initDB(), readName(), myGuild()
  local e = mainIndex()[me]
  if guild == "" then
    o.main:SetText("Main: no guild")
  elseif e and e.main ~= me then
    o.main:SetText("Main: " .. e.main)
  else
    o.main:SetText("Main: " .. me .. " " .. ui.STAR)
  end
  setChecked(o.bankAlt, isBankAlt())
  showIf(o.bankAlt, ui.canSetBankAlt())
  local sortShown = o.sortOnOpen and ns.bankSort and isBankAlt()
  setChecked(o.sortOnOpen, sortShown and ns.bankSort.sortsOnOpen())
  showIf(o.sortOnOpen, sortShown)
  local viewShown = o.bankView and ns.bankView and isBankAlt()
  setChecked(o.bankView, viewShown and ns.bankView.opensAtBank())
  showIf(o.bankView, viewShown)
  if o.bankReplace and ns.bankView then setChecked(o.bankReplace, ns.bankView.replacesBank()) end
  if o.tradeLedger and ns.tradeLedger then setChecked(o.tradeLedger, ns.tradeLedger.autoOpenOnTrade()) end
  local blizzProf = useBlizzardProfFrames()
  setChecked(o.useBlizzProf, blizzProf)
  local function setProfSubEnabled(cb, on)
    if not cb then return end
    try(on and cb.Enable or cb.Disable, cb)
    if cb.label then try(cb.label.SetAlpha, cb.label, on and 1 or 0.5) end
  end
  local cookShown = o.cookingReplace and ns.cookingUI and type(ns.cookingUI.replacesCooking) == "function"
  if cookShown then
    setChecked(o.cookingReplace, ns.cookingUI.replacesCooking())
    setProfSubEnabled(o.cookingReplace, not blizzProf)
  end
  showIf(o.cookingReplace, cookShown)
  local aidShown = o.firstAidReplace and ns.firstAidUI and type(ns.firstAidUI.replacesFirstAid) == "function"
  if aidShown then
    setChecked(o.firstAidReplace, ns.firstAidUI.replacesFirstAid())
    setProfSubEnabled(o.firstAidReplace, not blizzProf)
  end
  showIf(o.firstAidReplace, aidShown)
  local profShown = o.profReplace and ns.profStudio and type(ns.profStudio.keys) == "function" and type(ns.profStudio.replaces) == "function"
  if profShown then
    local keys = ns.profStudio.keys()
    local allOn = #keys > 0
    for _, k in ipairs(keys) do
      if not ns.profStudio.replaces(k) then allOn = false break end
    end
    setChecked(o.profReplace, allOn)
    setProfSubEnabled(o.profReplace, not blizzProf)
  end
  showIf(o.profReplace, profShown)
  local roles = {}
  for _, r in ipairs(Sync and Sync.rolesFor(db.characters[me]) or {}) do roles[r] = true end
  for role, b in pairs(o.roles) do ui.setToggle(b, roles[role], false) end
  setChecked(o.minimap, not (type(db.minimap) == "table" and db.minimap.hide))
  setChecked(o.noMountInInstance, db.skipMountSetInInstances ~= false)
  if o.charKey and ns.char and type(ns.char.drawKeys) == "function" then pcall(ns.char.drawKeys) end
  local moreChar = o.moreCharacter and o.moreCharacter.open
  local H = panel.SECTION_H
  -- room under Bank alt for its ticks (one a row), or for More's loot row
  local ticks = (sortShown and 1 or 0) + (viewShown and 1 or 0)
  o.characterSection:SetHeight(H.character + math.max(moreChar and 1 or 0, ticks) * H.more)
  showIf(o.lootLabel, moreChar)
  o.loot.show(moreChar)
  o.loot.set(num(db.lootQuality, 4) == 3 and "rare" or "epic")
  setChecked(o.tags, db.tags ~= false)
  setChecked(o.alerts, db.requestAlerts ~= false)
  setChecked(o.alertSound, db.alertSound ~= false)
  setChecked(o.kosAlerts, db.kosAlerts ~= false)
  setChecked(o.titheTips, db.titheTips ~= false)
  setChecked(o.toxicAlerts, db.toxicAlerts ~= false)
  setChecked(o.goatAlerts, db.goatAlerts ~= false)
  -- your voice as kept in the wizard (none yet: Find my voice, the welcome's own words)
  local rp, V = ns.rp, ns.RpVoices
  if o.voice and rp and V then
    local kept = rp.kept()
    local v = kept and V.voice(kept.voice)
    o.voice:SetText(v and ("Voice: " .. v.name) or "No voice yet")
    if o.changeVoice then o.changeVoice:SetText(v and "Change voice" or "Find my voice") end
  end
  if o.autoYell and ns.RpAutoYell then
    setChecked(o.autoYell, ns.RpAutoYell.enabled())
  end
  if o.drunkRp and ns.RpDrunk then
    setChecked(o.drunkRp, ns.RpDrunk.enabled())
  end
  if o.buffRefresh and ns.rpBuffs and type(ns.rpBuffs.refreshLabel) == "function" then
    local lbl = "Smart buff: " .. ns.rpBuffs.refreshLabel()
    if o.buffRefresh.text then o.buffRefresh.text:SetText(lbl) else o.buffRefresh:SetText(lbl) end
  end
  if o.favors and ns.favors then
    o.favors:SetText((ns.favors.tipLine():gsub("^Force Favors: ", ""))) -- the section's heading says it
    setChecked(o.herald, ns.favors.heraldOn())
    showIf(o.herald, isOfficer())
  end
  if o.alertSound then try(db.requestAlerts ~= false and o.alertSound.Enable or o.alertSound.Disable, o.alertSound) end
  panel.optionsStatus()
end

function panel.refresh()
  if panel.header then panel.header:SetText(panel.headerText()) end
  if ns.favors and ns.favors.refreshCounter then pcall(ns.favors.refreshCounter) end
  if panel.current == "Options" then panel.refreshOptions() end
  if panel.current == "Site" then ui.refreshSite() end
end

function panel.makeTabs(f)
  local prev
  for i, t in ipairs(panel.TABS) do
    local name = "FantasyForceWindowTab" .. i
    local tab, style = newFrame("Button", name, f, "PanelTabButtonTemplate"), "panel"
    if not tab then tab, style = newFrame("Button", name, f, "CharacterFrameTabButtonTemplate"), "character" end
    if not tab then tab, style = ui.choiceButton(f, 22), "plain" end
    if tab then
      tab.ffStyle = style
      try(tab.SetID, tab, i)
      if style == "plain" then
        tab.text:SetText(t.label)
        tab:SetWidth(num(try(tab.text.GetStringWidth, tab.text), 60) + 24)
      else
        tab:SetText(t.label)
        try(PanelTemplates_TabResize, tab, 0)
      end
      tab:ClearAllPoints()
      if prev then
        tab:SetPoint("LEFT", prev, "RIGHT", style == "character" and -15 or 4, 0)
      else
        tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 12, style == "plain" and -2 or 2)
      end
      tab:SetScript("OnClick", function()
        -- the game's tab click, as its own windows' tabs make (only when it changes the page)
        if t.key ~= panel.current then panel.sound("IG_CHARACTER_INFO_TAB", 841) end
        pcall(panel.select, t.key)
      end)
      panel.tabs[i] = tab
      prev = tab
    end
  end
  f.Tabs, f.numTabs = panel.tabs, #panel.tabs
  try(PanelTemplates_SetNumTabs, f, #panel.tabs)
end

function panel.styleTabs()
  local idx = 1
  for i, t in ipairs(panel.TABS) do
    if t.key == panel.current then idx = i end
  end
  local first = panel.tabs[1]
  if first and first.ffStyle ~= "plain" and type(PanelTemplates_SetTab) == "function"
    and pcall(PanelTemplates_SetTab, panel.frame, idx) then
    return
  end
  for i, tab in ipairs(panel.tabs) do
    if tab.bg then ui.styleChoice(tab, i == idx) end
  end
end

function panel.make()
  local f = ui.makeChrome("Window", "Fantasy Force", panel.W, panel.H, true)
  if not f then return false end
  panel.frame = f
  panel.grip = ui.sizeGrip(f, "Window")
  -- the guild's round icon in the window's portrait, inside the game's gold ring; on a client without the
  -- portrait window, a badge of our own over the top-left corner instead
  panel.portrait = f.ffPortrait and ui.setPortrait(f, panel.ICON) or false
  local badge = not panel.portrait and newFrame("Frame", nil, f) or nil
  if badge then
    -- where the game's portrait sits, with a thin gold ring and a soft shadow down-right onto the window, made
    -- from the game's round portrait mask tinted (dark rim, gold, shadow)
    badge:SetSize(56, 56)
    badge:SetPoint("TOPLEFT", f, "TOPLEFT", -2, 4)
    try(badge.SetFrameLevel, badge, num(try(f.GetFrameLevel, f), 1) + 10)
    local function disc(layer, size, dx, dy, r, g, b, a)
      local t = badge:CreateTexture(nil, layer)
      local ok, has = pcall(t.SetTexture, t, "Interface\\CharacterFrame\\TempPortraitAlphaMask")
      if not ok or has == false then t:Hide() return nil end -- false: this client hasn't the file
      t:SetSize(size, size)
      t:SetPoint("CENTER", badge, "CENTER", dx, dy)
      try(t.SetVertexColor, t, r, g, b, a)
      return t
    end
    disc("BACKGROUND", 70, 2, -2, 0, 0, 0, 0.45)       -- the shadow
    disc("BORDER", 66, 0, 0, 0.12, 0.08, 0.02, 1)      -- the ring's dark outer edge
    disc("BORDER", 64, 0, 0, 0.82, 0.64, 0.28, 1)      -- the gold ring (4 px around the picture)
    local icon = badge:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexture(panel.ICON)
    panel.badge = icon
  end
  -- the grip and the badge are chrome too: hidden with the rest where the window shows without its own (panel.dock)
  if panel.grip then f.ffChrome[#f.ffChrome + 1] = panel.grip end
  if badge then f.ffChrome[#f.ffChrome + 1] = badge end
  panel.header = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  panel.header:SetPoint("TOPLEFT", f, "TOPLEFT", panel.HEADER_X, -32)
  panel.helpButton = ui.iconButton(f, "Interface\\FriendsFrame\\InformationIcon", 18, "Commands", nil, function()
    if panel.commands then
      if panel.commands:IsShown() then panel.commands:Hide() else panel.commands:Show() end
    end
  end)
  if panel.helpButton then panel.helpButton:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -30) end
  -- the Force Favors counter, left of the help icon (Favors.lua)
  if ns.favors and ns.favors.makeCounter then
    pcall(ns.favors.makeCounter, f)
    if ns.favors.counter then
      ns.favors.counter:ClearAllPoints()
      ns.favors.counter:SetPoint("TOPRIGHT", f, "TOPRIGHT", -40, -29)
    end
  end

  for _, t in ipairs(panel.TABS) do
    local page = newFrame("Frame", nil, f)
    page:SetPoint("TOPLEFT", f, "TOPLEFT", 6, panel.TOP)
    page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 6)
    page:Hide()
    panel.pages[t.key] = page
    local view = panel.views[t.key]
    if view then
      ui.makeView(view, page, panel.W - 12, panel.H + panel.TOP - 6)
    elseif t.key == "Site" then
      ui.makeSite(page, panel.W - 12, panel.H + panel.TOP - 6)
    else
      panel.makeOptions(page)
    end
  end

  -- the commands list behind the help icon, from the same list as /ff help; it takes the page's place
  -- (the page hides while it shows), and it's a list to read: one dark area under a title band
  local c = newFrame("Frame", nil, f)
  if c then
    c:SetPoint("TOPLEFT", f, "TOPLEFT", 6, panel.TOP)
    c:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 6)
    try(c.SetFrameLevel, c, num(try(f.GetFrameLevel, f), 1) + 20)
    try(c.EnableMouse, c, true)
    c:SetScript("OnShow", function()
      local page = panel.pages[panel.current]
      if page then page:Hide() end
    end)
    c:SetScript("OnHide", function()
      local page = panel.pages[panel.current]
      if page and ui.visible(f) then page:Show() end
    end)
    local right = panel.W - 14
    c.area = ui.area(c, ui.LOOK.list, 2, -2, right, -(panel.H + panel.TOP - 8))
    c.band = ui.fill(c, -5, ui.LOOK.detail.band, 3, -3, right - 1, -25)
    c.rule = ui.fill(c, -4, ui.LOOK.detail.bandRule, 3, -25, right - 1, -26)
    local h = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    h:SetPoint("LEFT", c, "TOPLEFT", 10, -14)
    h:SetText("Commands")
    -- two columns side by side, so the whole list fits the window
    local colW = floor((panel.W - 12 - 24 - 16) / 2)
    c.columns = {}
    for i, lines in ipairs({ ui.commandColumns() }) do
      local col = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      col:SetPoint("TOPLEFT", c, "TOPLEFT", 12 + (i - 1) * (colW + 16), -34)
      col:SetWidth(colW)
      col:SetJustifyH("LEFT")
      try(col.SetSpacing, col, 3)
      col:SetText(table.concat(lines, "\n"))
      c.columns[i] = col
    end
    c:Hide()
    panel.commands = c
  end

  panel.makeTabs(f)
  pcall(asks.badges)
  -- the game's own window sounds (the character window's), however it opens or closes: /ff, the minimap button,
  -- Escape, the X; none in the character page (its tab has its own)
  f:SetScript("OnShow", function()
    if not panel.docked and not panel.hush then panel.sound("IG_CHARACTER_INFO_OPEN", 839) end
    pcall(panel.refresh)
  end)
  f:SetScript("OnHide", function()
    if not panel.docked and not panel.hush then panel.sound("IG_CHARACTER_INFO_CLOSE", 840) end
    H.hideTooltip()
    -- hidden itself while in the character page (the game's Escape list in a fight, say), not with the page: what
    -- it's in closes too, never left empty
    if panel.docked and not panel.hush and not f:IsShown() then pcall(panel.closeDock) end
  end)
  ui.closeOnEscape(f)
  return true
end

-- A game sound by its SOUNDKIT name (its usual id when this client's SOUNDKIT lacks it).
function panel.sound(name, id)
  local kit = type(SOUNDKIT) == "table" and SOUNDKIT[name] or id
  try(PlaySound, kit, "SFX")
end

function panel.select(key)
  if not panel.pages[key] then key = "Options" end
  panel.current = key
  local db = initDB()
  if type(db.windows) ~= "table" then db.windows = {} end
  db.windows.tab = key
  for k, page in pairs(panel.pages) do
    if k == key then page:Show() else page:Hide() end
  end
  if panel.commands then panel.commands:Hide() end
  panel.styleTabs()
  local view = panel.views[key]
  if view then
    pcall(ui.render, view)
    requestRoster()
    maybeRequest(view.isEmpty())
  elseif key == "Site" then
    pcall(ui.render, siteView)
  end
  pcall(panel.refresh)
end

-- The window, made the first time it's wanted; false when this client can't make it.
function panel.made()
  if panel.frame then return true end
  local ok, made = pcall(panel.make)
  if not ok or not made then
    panel.frame = nil
    print_("couldn't open the window in this game version.")
    return false
  end
  return true
end

-- The tab to show: the one asked for, else the one last used (Options the first time).
function panel.tabFor(key)
  local db = initDB()
  return key or (type(db.windows) == "table" and db.windows.tab) or "Options"
end

-- Opens the window on a tab (nil: the one last used, Options the first time). In the character page (panel.dock),
-- that tab there.
function panel.open(key)
  if not panel.made() then return false end
  if panel.docked and not ui.visible(panel.docked) then panel.undock(false) end
  panel.frame:Show()
  panel.select(panel.tabFor(key))
  return true
end

-- Closes the window when it's showing that tab (or any tab, for nil), else opens it there. In the character page,
-- closing it closes the page (its key, /ff and the minimap button close it wherever it shows).
function panel.toggle(key)
  if panel.frame and ui.visible(panel.frame) and (key == nil or key == panel.current) then
    if panel.docked then panel.closeDock() else panel.frame:Hide() end
    return true
  end
  return panel.open(key)
end

-- ------------------------------------------------------------- in the character page --
-- The character page's Fantasy Force side tab (CharTabs.lua) shows this window itself, in its page (the Director, 18
-- Dec: "can this ff tab just open the ff app rather than having another button?" and "open it inline?"). One window,
-- never two: docked, it's a child of the tab's page, at the page's scale, in its middle, without its chrome (its
-- frame, well, title bar, close, portrait and size grip; it doesn't drag), its tabs, header line and icons as ever.
-- Put back, it's the standalone window again, at its saved place and size, open only if it was open when the tab
-- took it in. Out of a fight, or with nothing secure in it (there's none): moving a secure frame waits for the fight.
panel.HEADER_X, panel.DOCKED_HEADER_X = 70, 10
panel.DOCKED_TOP, panel.DOCKED_BOTTOM = -28, 36

function panel.layoutCommands(width, height)
  local c = panel.commands
  if not c then return end
  local right = width - 2
  ui.placeArea(c.area, c, 2, -2, right, -(height - 2))
  ui.place(c.band, c, 3, -3, right - 1, -25)
  ui.place(c.rule, c, 3, -25, right - 1, -26)
  local colW = floor((width - 24 - 16) / 2)
  for i, col in ipairs(c.columns or {}) do
    col:ClearAllPoints()
    col:SetPoint("TOPLEFT", c, "TOPLEFT", 12 + (i - 1) * (colW + 16), -34)
    col:SetWidth(colW)
  end
end

-- Reflows the window, its header, bottom tabs, every tab page, and Commands for fw x fh (docked or standalone).
function panel.layout(fw, fh, docked)
  local f = panel.frame
  if not f then return end
  local function place(el, p1, p2, x, y)
    if not el then return end
    el:ClearAllPoints()
    el:SetPoint(p1, f, p2, x, y)
  end
  if docked then
    place(panel.header, "TOPLEFT", "TOPLEFT", panel.DOCKED_HEADER_X, -7)
    place(panel.helpButton, "TOPRIGHT", "TOPRIGHT", -8, -5)
    local counter = ns.favors and ns.favors.counter
    if counter then place(counter, "TOPRIGHT", "TOPRIGHT", -34, -4)
    elseif panel.charButton then place(panel.charButton, "TOPRIGHT", "TOPRIGHT", -34, -4) end
  else
    place(panel.header, "TOPLEFT", "TOPLEFT", panel.HEADER_X, -32)
    place(panel.helpButton, "TOPRIGHT", "TOPRIGHT", -14, -30)
    local counter = ns.favors and ns.favors.counter
    if counter then place(counter, "TOPRIGHT", "TOPRIGHT", -40, -29)
    elseif panel.charButton then place(panel.charButton, "TOPRIGHT", "TOPRIGHT", -40, -30) end
  end
  local px = docked and 0 or 6
  local top = docked and panel.DOCKED_TOP or panel.TOP
  local bot = docked and panel.DOCKED_BOTTOM or 6
  local pageW = math.max(400, fw - 2 * px)
  local pageH = math.max(260, fh + top - bot)
  panel.pageW, panel.pageH = pageW, pageH
  for _, page in pairs(panel.pages) do
    page:ClearAllPoints()
    page:SetPoint("TOPLEFT", f, "TOPLEFT", px, top)
    page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -px, bot)
  end
  if panel.commands then
    panel.commands:ClearAllPoints()
    panel.commands:SetPoint("TOPLEFT", f, "TOPLEFT", px, top)
    panel.commands:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -px, bot)
  end
  local tab1 = panel.tabs[1]
  if tab1 then
    tab1:ClearAllPoints()
    if docked then
      tab1:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 6, tab1.ffStyle == "plain" and 6 or 2)
    else
      tab1:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 12, tab1.ffStyle == "plain" and -2 or 2)
    end
  end
  for _, view in pairs(panel.views) do ui.layoutView(view, pageW, pageH) end
  ui.layoutSite(pageW, pageH)
  panel.layoutOptions(pageW)
  panel.layoutCommands(pageW, pageH)
end

-- Can the window move now: not in a fight with anything secure in it (the game would block it).
function panel.canMove()
  return not (try(InCombatLockdown) and try(panel.frame.IsProtected, panel.frame))
end

-- Its chrome hidden (on: false) or shown again as it was.
local function showChrome(f, on)
  for _, part in ipairs(f.ffChrome or {}) do
    if on then
      if part.ffWasShown then part:Show() end
      part.ffWasShown = nil
    elseif part.ffWasShown == nil then
      part.ffWasShown = part:IsShown() and true or false
      part:Hide()
    end
  end
  if f.ffBackdrop then pcall(f.SetBackdrop, f, on and f.ffBackdrop or nil) end
end

local function hostSize(host)
  local w = num(try(host.GetWidth, host), 0)
  local h = num(try(host.GetHeight, host), 0)
  return w > 0 and w or panel.W, h > 0 and h or panel.H
end

-- The window into host (a frame of ours), filling host edge to edge with bottom tabs along its foot; close: what
-- closes what host is in. True when it's there (false: this client can't make it, or a fight holds it till it ends).
function panel.dock(host, close)
  if not panel.made() then return false end
  local f = panel.frame
  if panel.docked == host then
    panel.dockClose = close
    local hw, hh = hostSize(host)
    if hw ~= panel.dockW or hh ~= panel.dockH then
      panel.dockW, panel.dockH = hw, hh
      f:SetSize(hw, hh)
      panel.layout(hw, hh, true)
    end
    if not f:IsShown() then f:Show() end
    return true
  end
  if panel.docked then panel.undock(false) end
  panel.dockClose = close
  if not panel.canMove() then
    panel.pending = host
    return false
  end
  panel.pending = nil
  panel.wasOpen = f:IsShown() and true or false
  panel.levelBefore = num(try(f.GetFrameLevel, f), 1) -- its level among the windows, for when it's put back
  panel.docked, panel.hush, f.ffDocked = host, true, true
  if f.ffBindEscape then f.ffBindEscape() end
  local hw, hh = hostSize(host)
  panel.dockW, panel.dockH = hw, hh
  f:SetParent(host)
  local hs = try(host.GetFrameStrata, host)
  if hs then try(f.SetFrameStrata, f, hs) end
  try(f.SetFrameLevel, f, num(try(host.GetFrameLevel, host), 1) + 1)
  try(f.SetToplevel, f, false)
  try(f.SetScale, f, 1)
  f:ClearAllPoints()
  f:SetAllPoints(host)
  f:SetSize(hw, hh)
  f:RegisterForDrag()
  showChrome(f, false)
  panel.layout(hw, hh, true)
  if panel.commands then try(panel.commands.SetFrameLevel, panel.commands, num(try(f.GetFrameLevel, f), 1) + 20) end
  f:Show()
  panel.hush = false
  panel.select(panel.current or panel.tabFor(nil))
  return true
end

-- The window back on its own, at its saved place and size: open when show, closed when false, as it was before the
-- tab took it in when nil.
function panel.undock(show)
  local f = panel.frame
  panel.pending = nil
  if not (f and panel.docked) then return end
  if not panel.canMove() then
    panel.pending = "undock"
    return
  end
  if show == nil then show = panel.wasOpen end
  panel.docked, panel.dockClose, panel.wasOpen, panel.dockW, panel.dockH, panel.hush, f.ffDocked = nil, nil, nil, nil, nil, true, nil
  if not show then f:Hide() end
  f:SetParent(UIParent)
  f:SetFrameStrata("HIGH")
  -- its level as before (its portrait and grip over its pages again), then on top if it shows
  try(f.SetFrameLevel, f, panel.levelBefore or 1)
  try(f.SetToplevel, f, true)
  f:RegisterForDrag("LeftButton")
  showChrome(f, true)
  f:SetSize(panel.W, panel.H)
  panel.layout(panel.W, panel.H, false)
  ui.placeWindow(f, "Window")
  if panel.commands then try(panel.commands.SetFrameLevel, panel.commands, num(try(f.GetFrameLevel, f), 1) + 20) end
  if show then
    f:Show()
    try(f.Raise, f)
    local cur = panel.current
    if cur then
      local v = panel.views[cur]
      if v then pcall(ui.render, v) elseif cur == "Site" then pcall(ui.render, siteView) end
    end
    pcall(panel.refresh)
  end
  if f.ffBindEscape then f.ffBindEscape() end
  panel.hush = false
end

-- Its key (or /ff, the minimap button, its being hidden) while it's in the character page: the page closes, and the
-- window with it (not opened again on its own after).
function panel.closeDock()
  local close = panel.dockClose
  panel.wasOpen = false
  if close then pcall(close) end
  if panel.docked then panel.undock(false) end
end

-- what a fight held back, once it's over
do
  local ev = newFrame("Frame")
  if ev then
    pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function()
      local host = panel.pending
      if host == "undock" then pcall(panel.undock, nil)
      elseif host and ui.visible(host) then pcall(panel.dock, host, panel.dockClose) end
    end)
  end
end

-- -------------------------------------------------------------- minimap --
-- A plain round button on the minimap's edge: click toggles the window, drag moves it around.

function ui.placeMinimap()
  local b = ui.minimapButton
  if not b then return end
  local db = initDB()
  if type(db.minimap) ~= "table" then db.minimap = {} end
  if db.minimap.hide then
    b:Hide()
    return
  end
  local a = math.rad(num(db.minimap.angle, 200))
  local r = num(try(Minimap.GetWidth, Minimap), 140) / 2 + 10
  b:ClearAllPoints()
  b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
  b:Show()
end

local function dragMinimap()
  local mx, my = try(Minimap.GetCenter, Minimap)
  local cx, cy = try(GetCursorPosition)
  if not (mx and my and cx and cy) then return end
  local s = num(try(Minimap.GetEffectiveScale, Minimap), 1)
  local atan2 = math.atan2 or math.atan
  local db = initDB()
  if type(db.minimap) ~= "table" then db.minimap = {} end
  db.minimap.angle = math.deg(atan2(cy / s - my, cx / s - mx))
  ui.placeMinimap()
end

function ui.makeMinimap()
  if ui.minimapButton or not Minimap then
    ui.placeMinimap()
    return
  end
  local b = newFrame("Button", "FantasyForceMinimapButton", Minimap)
  if not b then return end
  b:SetSize(31, 31)
  b:SetFrameStrata("MEDIUM")
  try(b.SetFrameLevel, b, 8)
  local bg = b:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  bg:SetSize(20, 20)
  bg:SetPoint("TOPLEFT", b, "TOPLEFT", 7, -5)
  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetTexture(panel.ICON)
  icon:SetSize(20, 20)
  icon:SetPoint("TOPLEFT", b, "TOPLEFT", 6, -5)
  b.icon = icon
  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  try(b.SetHighlightTexture, b, "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  try(b.RegisterForClicks, b, "LeftButtonUp")
  b:RegisterForDrag("LeftButton")
  -- a pop-up faded before you looked: the click opens it
  b:SetScript("OnClick", function()
    local id = asks.newestUnseen()
    if id then pcall(asks.openRequest, id) else pcall(panel.toggle, nil) end
  end)
  b:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", function() pcall(dragMinimap) end) end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  ui.tip(b, "Fantasy Force", function()
    local n = asks.count or 0
    local favors = ns.favors and ns.favors.tipLine and try(ns.favors.tipLine)
    local missed = 0
    for _ in pairs(asks.unseen) do missed = missed + 1 end
    return (favors and (favors .. "\n") or "") .. (missed > 0 and "Click: see what you missed. " or "Click: open. ") .. "Drag: move."
      .. (n > 0 and ("\n" .. n .. (n == 1 and " craft request" or " craft requests") .. " you can make: Crafting, Requests.") or "")
      .. (missed > 0 and ("\n" .. missed .. (missed == 1 and " craft notice" or " craft notices") .. " faded before you looked.") or "")
  end)
  ui.minimapButton = b
  ui.placeMinimap()
  pcall(asks.badges)
end

-- A small count in a button's corner (the game's number font), hidden at 0.
function ui.badge(f, n, x, y)
  if not f then return end
  if not f.ffBadge then
    f.ffBadge = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    f.ffBadge:SetPoint("TOPRIGHT", f, "TOPRIGHT", x or 0, y or 0)
    try(f.ffBadge.SetTextColor, f.ffBadge, gameColor("NORMAL"))
  end
  f.ffBadge:SetText(n > 0 and tostring(n) or "")
  if n > 0 then f.ffBadge:Show() else f.ffBadge:Hide() end
end

-- How many open craft requests this account can make: on the minimap button and the Crafting tab. The minimap
-- button also counts the claim and made notices that faded before you looked, and glows while any pop-up did.
function asks.badges()
  asks.count = #asks.view().forYou
  ui.badge(ui.minimapButton, asks.count + asks.unseenCount(), -2, -2)
  for i, t in ipairs(panel.TABS) do
    if t.key == "Crafts" then ui.badge(panel.tabs[i], asks.count, -8, -2) end
  end
  local hasUnseen = false
  for id, a in pairs(asks.unseen) do
    if not asks.isHidden(id, a.r) then hasUnseen = true break end
  end
  pcall(asks.pendingGlow, hasUnseen)
end

-- The minimap button's glow while something faded unseen: the alert glow, gold and breathing slowly (its own small
-- frame's OnUpdate, so the button's drag keeps its own).
function asks.pendingGlow(on)
  local b = ui.minimapButton
  if not b then return end
  local g = b.ffPending
  if not g and on then
    g = newFrame("Frame", nil, b)
    if not g then return end
    g:SetAllPoints(b)
    g.tex = ui.alertGlow(g, 54, 40)
    g.tex:ClearAllPoints()
    g.tex:SetPoint("CENTER", b, "TOPLEFT", 16, -15)
    g.t = 0
    g:SetScript("OnUpdate", function(self, elapsed)
      self.t = self.t + math.min(num(elapsed, 0), 0.1)
      try(self.tex.SetAlpha, self.tex, 0.55 + 0.3 * math.sin(self.t * 2 * math.pi / asks.GLOW_PERIOD))
    end)
    b.ffPending = g
  end
  if g then if on then g:Show() else g:Hide() end end
end

-- ---------------------------------------------------------- request alerts --
-- When a request comes in that one of this account's characters can make: one chat line with the recipe's link,
-- and a pop-up near the top of the screen in the game's own crafting toast (its "New recipe learned" alert, by the
-- same parts and timings: the recipetoast-bg plate, the recipe's icon big and round in its socket, the alert glow
-- flashing in and its shine sweeping across once, the recipe toast's sound). A few words: "Craft request" ("Request
-- for you" when it names one of your characters), the recipe, who asks, and how many as a number on the icon. The
-- asker gets the same when someone takes theirs ("Claimed") and when it's made ("Made", with Thank). After the flash a
-- soft glow stays on it. Clicking it opens that request on the Crafting tab; its X or a right-click puts it away; left
-- alone it stays TOAST_SECONDS (more while the mouse is on it), then fades into a badge on the minimap button, which
-- glows until you look. Up to three stack under each other (the ones below move up as one goes), the rest one
-- "+N more". A burst (the requests that arrive at login) is gathered for a second: three chat lines at most; in the
-- first minutes after login, new requests make the one login line instead of a line each. Never in combat: pop-ups
-- and their sound wait for it to end. Options' Craft pop-ups turns them off (the chat line stays). Our own frames
-- wearing the game's parts: its AlertFrame would take an addon's alerts only by adding to its own lists. Each
-- request is alerted about once (what was told is kept in the saved file).
asks.TOAST_SECONDS, asks.TOAST_MAX, asks.TOAST_TOP, asks.TOAST_GAP = 25, 3, -200, 94
asks.TOAST_W, asks.TOAST_H, asks.TOAST_DROP, asks.FADE_SECONDS, asks.AWAY_SECONDS = 312, 89, 14, 1.5, 0.25
asks.TOAST_ATLAS = "recipetoast-bg"
asks.GLOW_SOFT, asks.GLOW_BREATHE, asks.GLOW_PERIOD = 0.32, 0.08, 2.4
asks.ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
asks.alerts, asks.toastQueue, asks.toastsShown, asks.toastFrames, asks.toastMore = {}, {}, {}, {}, 0
asks.unseen = {} -- [request id] = the alert: faded (or never shown, past the three) before you looked

function asks.alertsOn() return initDB().requestAlerts ~= false end
function asks.soundOn() return initDB().alertSound ~= false end
function asks.fighting()
  return (try(InCombatLockdown) or try(UnitAffectingCombat, "player")) and true or false
end

-- A request arrived from the guild (new, or in a new state): queued for the alert it earns, if any.
function asks.alert(id, r)
  if not Sync or type(r) ~= "table" then return end
  if r.state ~= "done" and not Sync.requestActive(r, time()) then return end
  if asks.isHidden(id, r) then return end
  local st = syncState()
  for _, k in ipairs({ "requestsTold", "claimsTold" }) do
    if type(st[k]) ~= "table" then st[k] = {} end
  end
  local kind
  if r.state == "open" and not asks.mine(r) and asks.keys()[r.key] and (not r.to or initDB().characters[r.to]) then
    if st.requestsTold[id] == r.created then return end
    kind = "new"
  elseif asks.mine(r) and r.claimer and (r.state == "claimed" or r.state == "done") then
    local tag = (r.state == "done" and "done:" or "") .. r.claimer .. "@" .. num(r.created, 0)
    if st.claimsTold[id] == tag then return end
    st.claimsTold[id] = tag
    kind = r.state == "done" and "made" or "claimed"
  else
    return
  end
  asks.alerts[#asks.alerts + 1] = { kind = kind, id = id, r = r }
  if not asks.alertTimer then
    asks.alertTimer = true
    after(1, function() asks.alertTimer = nil pcall(asks.flushAlerts) end)
  end
end

-- A guildmate's name in their class colour (the request's, else the roster's).
function asks.nameText(name, class)
  name = str(name)
  if str(class) == "" then
    local g = initDB().guild
    for _, m in ipairs(type(g) == "table" and type(g.members) == "table" and g.members or {}) do
      if type(m) == "table" and m.name == name then class = m.class break end
    end
  end
  return ui.nameHex(class) .. name .. "|r"
end

-- What a pop-up and the chat line say about a request: { headline, what, who, line, e }.
function asks.words(a)
  local r, e = a.r, craftsWindow.entryFor(a.r)
  local name = recipeName(e)
  local qty = num(r.qty, 1) > 1 and (" x" .. num(r.qty, 1)) or ""
  local claimer = str(r.claimer)
  local w = { e = e, what = name }
  if a.kind == "new" then
    local forYou = r.to ~= nil and initDB().characters[r.to] ~= nil
    w.headline = forYou and "Request for you" or "Craft request"
    w.who = "from " .. asks.nameText(r.asker, r.class) .. (r.mats and ("  " .. ui.TICK) or "")
    w.line = (forYou and "Craft request for you: " or "Craft request: ") .. (recipeLink(e) or name) .. qty .. " from "
      .. r.asker .. ", /ff crafts"
  elseif a.kind == "todo" then
    w.headline = "Claimed by you"
    w.who = "for " .. asks.nameText(r.asker, r.class) .. (r.mats and ("  " .. ui.TICK) or "")
    w.line = "Claimed craft request: " .. (recipeLink(e) or name) .. qty .. " for " .. r.asker .. ", /ff crafts"
  elseif a.kind == "claimed" then
    w.headline, w.who = "Claimed", "by " .. asks.nameText(claimer)
    w.line = claimer .. " will make your " .. name .. "."
  else
    w.headline, w.who = "Made", "by " .. asks.nameText(claimer)
    w.line = claimer .. " made your " .. name .. "."
    if asks.canThank and asks.canThank(a.id) then w.line = w.line .. " Thank them: /ff crafts" end
  end
  return w
end

-- A toast's corner action button: Thank (made), Decline (direct-to-you open), or Hide (open guild request).
function asks.toastThank(f)
  local thankOn = f.thank and f.alert and f.alert.kind == "made" and asks.canThank and asks.canThank(f.alert.id) and true or false
  if f.thank then if thankOn then f.thank:Show() else f.thank:Hide() end end
  local actOn = false
  if f.action and not thankOn and f.alert and f.alert.kind == "new" and type(f.alert.r) == "table"
    and f.alert.r.state == "open" and not asks.mine(f.alert.r) then
    local isDirect = f.alert.r.to ~= nil and initDB().characters[f.alert.r.to] ~= nil
    actOn = true
    f.action.isDirect = isDirect
    f.action.text:SetText(isDirect and "Decline" or "Hide")
    f.action:SetWidth(isDirect and 56 or 46)
    f.action:Show()
  elseif f.action then
    f.action.isDirect = nil
    f.action:Hide()
  end
  -- the who line keeps clear of Thank / Decline / Hide
  if f.who and f.textW then f.who:SetWidth((thankOn or actOn) and (f.textW - 64) or f.textW) end
end

-- /ff crafts after "Thank them": opens on that request. False when there's nothing to thank for, or Crafting is
-- already up (the command then closes it, as ever).
function asks.openThank()
  local id = asks.toThank
  if not id or not asks.canThank or not asks.canThank(id) then return false end
  if panel.frame and ui.visible(panel.frame) and panel.current == "Crafts" then return false end
  asks.toThank = nil
  asks.openRequest(id)
  return true
end

function asks.flushAlerts()
  local raw = asks.alerts
  asks.alerts = {}
  local list = {}
  for _, a in ipairs(raw) do
    if not asks.isHidden(a.id, a.r) then list[#list + 1] = a end
  end
  if #list == 0 then return end
  local st = syncState()
  -- just logged in: the new ones go into the one login line
  local folded = share.loginAt and not share.askLineSaid and time() - share.loginAt <= asks.LINE_WINDOW
  if folded then asks.tellNew() end
  local said, more = 0, 0
  for _, a in ipairs(list) do
    if a.kind == "new" then st.requestsTold[a.id] = a.r.created end
    if not (folded and a.kind == "new") then
      if said < asks.TOAST_MAX then
        print_(asks.words(a).line)
        if a.kind == "made" then asks.toThank = a.id end
        said = said + 1
      else
        more = more + 1
      end
    end
  end
  if more > 0 then print_("+" .. more .. (more == 1 and " more craft request" or " more craft requests") .. ": /ff crafts") end
  if asks.alertsOn() then
    for _, a in ipairs(list) do asks.toastQueue[#asks.toastQueue + 1] = a end
    asks.showToasts()
  end
end

-- One pop-up, built once and reused: the game's crafting toast (NewRecipeLearnedAlertFrameTemplate's pieces, at its
-- size and places), or on a client without that plate its dialog's dark gold-bordered one with a square icon.
function asks.toastFrame(i)
  local f = asks.toastFrames[i]
  if f then return f end
  f = newFrame("Button", "FantasyForceToast" .. i, UIParent, "BackdropTemplate") or newFrame("Button", "FantasyForceToastB" .. i, UIParent)
  if not f then return nil end
  local W = asks.TOAST_W
  f:SetSize(W, asks.TOAST_H)
  try(f.SetFrameStrata, f, "DIALOG")
  try(f.SetClampedToScreen, f, true)
  try(f.RegisterForClicks, f, "LeftButtonUp", "RightButtonUp")
  f:EnableMouse(true)
  f:SetMovable(true)
  try(f.SetDontSavePosition, f, true)
  f:RegisterForDrag("LeftButton")
  local plate = type(C_Texture) == "table" and try(C_Texture.GetAtlasInfo, asks.TOAST_ATLAS) and true or false
  f.plate = plate
  f.bg = f:CreateTexture(nil, "BACKGROUND")
  f.icon = f:CreateTexture(nil, "BACKGROUND", nil, -1) -- under the plate, in its round socket
  if plate then
    try(f.bg.SetAtlas, f.bg, asks.TOAST_ATLAS, true)
    f.bg:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.icon:SetSize(64, 64)
    f.icon:SetPoint("LEFT", f, "LEFT", 18, 0)
    try(f.icon.SetMask, f.icon, asks.ROUND_MASK)
  else
    f.bg:Hide()
    if f.SetBackdrop then
      pcall(f.SetBackdrop, f, { bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border", tile = true, tileSize = 32, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    end
    try(f.icon.SetDrawLayer, f.icon, "ARTWORK", 0)
    f.icon:SetSize(60, 60)
    f.icon:SetPoint("LEFT", f, "LEFT", 18, 0)
  end
  -- how many, as the game shows a stack: a number on the icon's corner
  f.count = f:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
  f.count:SetPoint("BOTTOMRIGHT", f.icon, "BOTTOMRIGHT", -3, 5)
  -- the words where the game's toast has its title and name: the headline, then what and who
  local TEXT_L, TEXT_W = 98, W - 98 - 32
  f.headline = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  f.headline:SetPoint("TOP", f, "TOP", 31, -15)
  f.what = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  f.what:SetPoint("TOPLEFT", f, "TOPLEFT", TEXT_L, -35)
  f.who = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  f.who:SetPoint("TOPLEFT", f, "TOPLEFT", TEXT_L, -55)
  for _, fs in ipairs({ f.what, f.who }) do
    fs:SetWidth(TEXT_W)
    fs:SetJustifyH("CENTER")
    try(fs.SetWordWrap, fs, false)
  end
  f.textW = TEXT_W
  -- the glow and the shine: the game's alert glow file, by the toast's own pieces of it
  f.glow = ui.alertGlow(f, 400, 171)
  f.shine = f:CreateTexture(nil, "OVERLAY")
  f.shine:SetTexture(ui.ALERT_GLOW)
  f.shine:SetBlendMode("ADD")
  f.shine:SetSize(67, 82)
  f.shine:SetTexCoord(0.78125, 0.912109375, 0, 0.28125)
  f.shine:Hide()
  -- Thank (a made notice, while there's a crafter still to thank), under the X where the plate's text ends
  f.thank = ui.stockButton(f, 18)
  if f.thank then
    f.thank.text:SetText("Thank")
    f.thank:SetWidth(52)
    f.thank:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -30, 14)
    try(f.thank.SetFrameLevel, f.thank, num(try(f.GetFrameLevel, f), 1) + 5)
    f.thank:SetScript("OnClick", function()
      if f.alert and asks.thank and asks.thank(f.alert.id) then asks.putAway(f) end
    end)
    ui.tip(f.thank, "Give them 2 Force Favors")
    if f.thank.HookScript then
      f.thank:HookScript("OnEnter", function()
        f.hover = true
        if f.leaving and f.leaving.pending then
          f.leaving = nil
          f.left = math.max(num(f.left, 0), 2)
          local listed = false
          for _, s in ipairs(asks.toastsShown) do if s == f then listed = true break end end
          if not listed then
            asks.toastsShown[#asks.toastsShown + 1] = f
            pcall(asks.layoutToasts)
          end
        end
      end)
      f.thank:HookScript("OnLeave", function()
        f.hover = false
        f.left = math.max(num(f.left, 0), 2)
      end)
    end
    f.thank:Hide()
  end
  -- Decline (direct-to-you open) or Hide (general open), in the same corner slot as Thank
  f.action = ui.stockButton(f, 18)
  if f.action then
    f.action.text:SetText("Hide")
    f.action:SetWidth(46)
    f.action:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -30, 14)
    try(f.action.SetFrameLevel, f.action, num(try(f.GetFrameLevel, f), 1) + 5)
    f.action:SetScript("OnClick", function()
      if not f.alert then return end
      if f.action.isDirect then asks.decline(f.alert.id) else asks.hide(f.alert.id) end
    end)
    ui.tip(f.action,
      function() return f.action.isDirect and "Decline" or "Hide" end,
      function()
        return f.action.isDirect
          and "Pass on this request - opens it to other guild crafters and hides it from your list."
          or "Hide this request from your list and alerts."
      end)
    if f.action.HookScript then
      f.action:HookScript("OnEnter", function()
        f.hover = true
        if f.leaving and f.leaving.pending then
          f.leaving = nil
          f.left = math.max(num(f.left, 0), 2)
          local listed = false
          for _, s in ipairs(asks.toastsShown) do if s == f then listed = true break end end
          if not listed then
            asks.toastsShown[#asks.toastsShown + 1] = f
            pcall(asks.layoutToasts)
          end
        end
      end)
      f.action:HookScript("OnLeave", function()
        f.hover = false
        f.left = math.max(num(f.left, 0), 2)
      end)
    end
    f.action:Hide()
  end
  -- The game's small close X in the top-right corner (the Director, 8 Nov: "show an x ... so you can close them").
  local close = newFrame("Button", nil, f, "UIPanelCloseButton")
  if close then
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -6)
    try(close.SetFrameLevel, close, num(try(f.GetFrameLevel, f), 1) + 5)
    close:SetScript("OnClick", function() asks.putAway(f) end)
    f.close = close
  end
  f:SetScript("OnClick", function(_, button)
    if not f.alert or f.leaving then return end
    if button ~= "RightButton" then asks.openRequest(f.alert.id) end
    asks.putAway(f)
  end)
  -- dragged anywhere, the column moves with it (and starts there from now on)
  f:SetScript("OnDragStart", function()
    f.dragging = true
    H.hideTooltip()
    f:StartMoving()
  end)
  f:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    f.dragging = false
    pcall(asks.toastsMoved, f)
  end)
  f:SetScript("OnEnter", function()
    f.hover = true
    local tt = GameTooltip
    if not tt or not f.alert then return end
    try(tt.SetOwner, tt, f, "ANCHOR_BOTTOM")
    try(tt.SetText, tt, recipeName(craftsWindow.entryFor(f.alert.r)), gameColor("NORMAL"))
    local r, g, b = gameColor("HIGHLIGHT")
    for _, line in ipairs(craftsWindow.requestFacts(f.alert.r)) do try(tt.AddLine, tt, line, r, g, b, true) end
    try(tt.AddLine, tt, "Click: open it. Right-click: put it away. Drag: move them.", 0.6, 1, 0.6, true)
    try(tt.Show, tt)
  end)
  f:SetScript("OnLeave", function()
    f.hover = false
    f.left = math.max(num(f.left, 0), 2) -- as the game's alerts: a moment more once the mouse leaves
    if GameTooltip and try(GameTooltip.IsOwned, GameTooltip, f) then H.hideTooltip() end
  end)
  f:SetScript("OnUpdate", function(_, elapsed) pcall(asks.toastUpdate, f, elapsed) end)
  f:Hide()
  asks.toastFrames[i] = f
  return f
end

-- One frame of a pop-up: in (the game's 0.2 s fade, dropping the last few pixels into place), the glow (flashing in
-- with it, settling over half a second to a soft glow that breathes slowly), the shine once across, its place in the
-- stack eased to (one above it went), and out (left alone: the game's 1.5 s fade, then the badge; put away: a quick
-- one).
function asks.toastUpdate(f, elapsed)
  if not f.alert then return end
  local C = ui.curves
  local dt = math.max(0, math.min(num(elapsed, 0), 0.1))
  f.t = num(f.t, 0) + dt
  local t = f.t
  if not f.leaving then
    if not f.hover then f.left = num(f.left, asks.TOAST_SECONDS) - dt end
    if f.left <= 0 then
      f.leaving = { at = t, dur = asks.FADE_SECONDS, pending = true }
      asks.unstack(f)
    end
  end
  local a = C.seg(t, 0, 0.2)
  if f.leaving then
    local u = C.seg(t, f.leaving.at, f.leaving.at + f.leaving.dur)
    if u >= 1 then
      asks.dropToast(f, f.leaving.pending)
      return
    end
    a = a * (1 - C.inOutSine(u))
  end
  try(f.SetAlpha, f, a)
  try(f.glow.SetAlpha, f.glow, ui.glowAt(t, asks.GLOW_SOFT, asks.GLOW_BREATHE, asks.GLOW_PERIOD))
  if t < 0.85 then
    f.shine:ClearAllPoints()
    f.shine:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 240 * C.seg(t, 0.2, 0.85), 3)
    try(f.shine.SetAlpha, f.shine, t < 0.2 and C.seg(t, 0, 0.2) or (1 - C.seg(t, 0.45, 0.9)))
    f.shine:Show()
  else
    f.shine:Hide()
  end
  f.y = num(f.y, 0) + (num(f.targetY, 0) - num(f.y, 0)) * (1 - math.exp(-dt * 12))
  asks.placeToast(f, asks.TOAST_DROP * (1 - C.outCubic(C.seg(t, 0, 0.3))))
end

-- Puts a pop-up where it is in the column (drop: pixels above it, coming in).
function asks.placeToast(f, drop)
  if f.dragging then return end
  local point, relPoint, x, y = asks.toastHome()
  f:ClearAllPoints()
  f:SetPoint(point, UIParent, relPoint, x, y + num(f.y, 0) + num(drop, 0))
end

-- Opened, thanked or closed: it fades quickly, and the ones under it move up.
function asks.putAway(f)
  if not f.alert or f.leaving then return end
  f.leaving = { at = num(f.t, 0), dur = asks.AWAY_SECONDS }
  if GameTooltip and try(GameTooltip.IsOwned, GameTooltip, f) then H.hideTooltip() end
  asks.unstack(f)
end

-- Takes a pop-up out of the column (it may still be fading where it was).
function asks.unstack(f)
  for i, s in ipairs(asks.toastsShown) do
    if s == f then table.remove(asks.toastsShown, i) break end
  end
  pcall(asks.layoutToasts)
end

-- "+N more requests" under the toasts, clicked to open the list.
function asks.moreFrame()
  local f = asks.toastFrames.more
  if f then return f end
  f = newFrame("Button", "FantasyForceToastMore", UIParent, "BackdropTemplate") or newFrame("Button", "FantasyForceToastMoreB", UIParent)
  if not f then return nil end
  f:SetSize(asks.TOAST_W - 24, 26)
  try(f.SetFrameStrata, f, "DIALOG")
  if f.SetBackdrop then
    pcall(f.SetBackdrop, f, { bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border", tile = true, tileSize = 32, edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 } })
  end
  f.text = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  f.text:SetPoint("CENTER", f, "CENTER", 0, 0)
  try(f.RegisterForClicks, f, "LeftButtonUp", "RightButtonUp")
  f:SetScript("OnClick", function(_, button)
    if button ~= "RightButton" then asks.openRequest(nil) end
    asks.toastMore = 0
    asks.layoutToasts()
  end)
  ui.tip(f, "Craft requests", "Click: open the list. Right-click: dismiss.")
  local close = newFrame("Button", nil, f, "UIPanelCloseButton")
  if close then
    close:SetSize(18, 18)
    close:SetPoint("RIGHT", f, "RIGHT", -3, 0)
    close:SetScript("OnClick", function() asks.toastMore = 0 asks.layoutToasts() end)
    f.close = close
  end
  f:Hide()
  asks.toastFrames.more = f
  return f
end

-- Where the column starts: where it was last dragged to (FantasyForceDB.windows.CraftNotice), else the screen's top.
function asks.toastHome()
  local w = initDB().windows
  local p = type(w) == "table" and w.CraftNotice
  if type(p) == "table" and type(p.point) == "string" then
    return p.point, p.relPoint or p.point, num(p.x, 0), num(p.y, 0)
  end
  return "TOP", "TOP", 0, asks.TOAST_TOP
end

-- One pop-up was dragged: the column moves with it, and starts there from now on.
function asks.toastsMoved(f)
  local left, top = try(f.GetLeft, f), try(f.GetTop, f)
  if left and top then
    ui.state().CraftNotice = { point = "TOPLEFT", relPoint = "BOTTOMLEFT", x = left, y = top - num(f.targetY, 0) }
    f.y = num(f.targetY, 0)
  end
  asks.layoutToasts()
end

-- Gives each pop-up in the column its place (they ease there), the "+N more" under them.
function asks.layoutToasts()
  local point, relPoint, x, y = asks.toastHome()
  for i, f in ipairs(asks.toastsShown) do f.targetY = -(i - 1) * asks.TOAST_GAP end
  local m = asks.toastMore > 0 and asks.moreFrame() or asks.toastFrames.more
  if m then
    if asks.toastMore > 0 then
      m.text:SetText("+" .. asks.toastMore .. (asks.toastMore == 1 and " more request" or " more requests"))
      m:ClearAllPoints()
      m:SetPoint(point, UIParent, relPoint, x + (point:find("LEFT") and 12 or 0), y - #asks.toastsShown * asks.TOAST_GAP)
      m:Show()
    else
      m:Hide()
    end
  end
end

-- What a pop-up says and shows for an alert.
function asks.fillToast(f, a)
  local w = asks.words(a)
  f.alert, f.gen = a, num(f.gen, 0) + 1
  f.headline:SetText(w.headline)
  f.what:SetText(w.what)
  f.who:SetText(w.who)
  f.icon:SetTexture(recipeIcon(w.e))
  local q = num(a.r.qty, 1)
  f.count:SetText(q > 1 and tostring(q) or "")
  if q > 1 then f.count:Show() else f.count:Hide() end
  pcall(asks.toastThank, f)
end

-- The sound a burst gets, once: the game's recipe toast for a request and for something made, its softer quest-log
-- page for a claim.
asks.SOUND_RANK = { new = 3, todo = 3, made = 2, claimed = 1 }
function asks.alertSound(kind)
  if kind == "claimed" then return ui.gameSound("IG_QUEST_LIST_OPEN", nil, 875) end
  return ui.gameSound("UI_PROFESSIONS_NEW_RECIPE_LEARNED_TOAST", "UI_PROFESSIONS_WINDOW_OPEN", 875)
end

-- The recipe keys THIS character knows (not other alts on the account).
function asks.myKeys(charName)
  local keys, db = {}, initDB()
  if not Sync then return keys end
  local me = charName or readName()
  local rec = db.characters[me]
  local guild = myGuild()
  if type(rec) ~= "table" or (guild ~= "" and rec.guild and rec.guild ~= guild) then return keys end
  local c = Sync.crafterFromCharacter(rec)
  for prof, p in pairs(c and c.professions or {}) do
    for _, r in ipairs(p.recipes or {}) do keys[asks.keyOf(prof, r)] = true end
  end
  return keys
end

-- Obvious once-per-login notice for active open/claimed requests relevant to THIS character
-- (direct-to-me, claimed-by-me still open, or open guild requests this character can craft),
-- even if another character on the account already saw requestsTold.
function asks.loginNotify()
  if asks.loginNotified then return 0 end
  if asks.fighting() then
    asks.loginNotifyPending = true
    return 0
  end
  local me = readName()
  if not Sync or me == "" or me == "Unknown" then return 0 end
  local db, now = initDB(), time()
  local myKeys = asks.myKeys(me)
  local list = {}
  for id, r in pairs(db.requests or {}) do
    if type(r) == "table" and Sync.requestActive(r, now) and not asks.mine(r) and not asks.isHidden(id, r) then
      local prio
      if r.state == "open" and r.to == me then
        prio = 1
      elseif r.state == "claimed" and r.claimer == me then
        prio = 2
      elseif r.state == "open" and (r.to == nil or r.to == "") and myKeys[r.key] then
        prio = 3
      end
      if prio then list[#list + 1] = { id = id, r = r, prio = prio } end
    end
  end
  asks.loginNotified = true
  asks.loginNotifyPending = nil
  if #list == 0 then return 0 end
  table.sort(list, function(a, b)
    if a.prio ~= b.prio then return a.prio < b.prio end
    local ca, cb = num(a.r.created, 0), num(b.r.created, 0)
    if ca ~= cb then return ca < cb end
    return tostring(a.id) < tostring(b.id)
  end)
  if type(db.windows) ~= "table" then db.windows = {} end
  db.windows.craftProf = asks.REQ
  asks.pointed = true
  local st = syncState()
  if type(st.requestsTold) ~= "table" then st.requestsTold = {} end
  local parts = {}
  for i, item in ipairs(list) do
    local r = item.r
    if r.state == "open" then st.requestsTold[item.id] = r.created end
    if i <= asks.TOAST_MAX then
      local e = craftsWindow.entryFor(r)
      local q = num(r.qty, 1)
      local what = (recipeLink(e) or recipeName(e)) .. (q > 1 and (" x" .. q) or "")
      local tag = item.prio == 2 and " (claimed)" or ""
      parts[#parts + 1] = what .. " for " .. str(r.asker) .. tag
    end
  end
  local extra = #list > asks.TOAST_MAX and (", +" .. (#list - asks.TOAST_MAX) .. " more") or ""
  local head = "|cffffd100" .. #list .. (#list == 1 and " craft request waiting for you:|r " or " craft requests waiting for you:|r ")
  print_(head .. table.concat(parts, ", ") .. extra .. " - /ff crafts")
  if asks.alertsOn() then
    local queued = {}
    for _, a in ipairs(asks.toastQueue) do queued[a.id] = true end
    for _, s in ipairs(asks.toastsShown) do if s.alert then queued[s.alert.id] = true end end
    for _, item in ipairs(list) do
      if not queued[item.id] then
        asks.toastQueue[#asks.toastQueue + 1] = { kind = item.prio == 2 and "todo" or "new", id = item.id, r = item.r }
        queued[item.id] = true
      end
    end
    asks.showToasts()
  end
  return #list
end

-- Shows what's queued (after combat, if in it): up to three pop-ups, the rest counted in "+N more" (and on the
-- badge); one sound.
function asks.showToasts()
  if #asks.toastQueue == 0 then return end
  if asks.fighting() then return end -- PLAYER_REGEN_ENABLED calls again
  local queue = asks.toastQueue
  asks.toastQueue = {}
  local loudest
  for _, a in ipairs(queue) do
    if not asks.isHidden(a.id, a.r) then
    local f, same
    -- one pop-up a request: news of one already up (Claimed, then Made) changes it where it is, flashing again
    for _, s in ipairs(asks.toastsShown) do
      if s.alert and s.alert.id == a.id then same = s break end
    end
    if not same and #asks.toastsShown < asks.TOAST_MAX then
      for i = 1, asks.TOAST_MAX do
        local c = asks.toastFrame(i)
        if c and not c.alert then f = c break end
      end
    end
    if same then
      asks.fillToast(same, a)
      same.t, same.left = 0.2, asks.TOAST_SECONDS
    elseif f then
      asks.fillToast(f, a)
      asks.toastsShown[#asks.toastsShown + 1] = f
      f.targetY = -(#asks.toastsShown - 1) * asks.TOAST_GAP
      f.y, f.t, f.left, f.leaving, f.hover, f.dragging = f.targetY, 0, asks.TOAST_SECONDS, nil, false, false
      try(f.SetAlpha, f, 0)
      try(f.glow.SetAlpha, f.glow, 0)
      asks.placeToast(f, asks.TOAST_DROP)
      f:Show()
    else
      asks.toastMore = asks.toastMore + 1
      asks.unseen[a.id] = a
    end
    if not loudest or asks.SOUND_RANK[a.kind] > asks.SOUND_RANK[loudest] then loudest = a.kind end
    end
  end
  asks.layoutToasts()
  asks.badges()
  if asks.toastMore > 0 then
    asks.moreGen = num(asks.moreGen, 0) + 1
    local gen = asks.moreGen
    after(asks.TOAST_SECONDS, function()
      if gen == asks.moreGen then asks.toastMore = 0 pcall(asks.layoutToasts) end
    end)
  end
  if loudest and asks.soundOn() then asks.alertSound(loudest) end
end

-- Gone: hidden, out of the column, and (faded unseen) onto the minimap button's badge.
function asks.dropToast(f, pending)
  if pending and f.alert then asks.unseen[f.alert.id] = f.alert end
  f.alert, f.gen, f.leaving, f.hover = nil, num(f.gen, 0) + 1, nil, false
  if GameTooltip and (try(GameTooltip.IsOwned, GameTooltip, f) or (f.thank and try(GameTooltip.IsOwned, GameTooltip, f.thank))
    or (f.action and try(GameTooltip.IsOwned, GameTooltip, f.action))
    or (f.close and try(GameTooltip.IsOwned, GameTooltip, f.close))) then H.hideTooltip() end -- its tooltip goes with it
  if f.dragging then try(f.StopMovingOrSizing, f) end -- gone mid-drag, it lets go of the mouse
  f.dragging = false
  f:Hide()
  asks.unstack(f)
  if pending then pcall(asks.badges) end
end

-- What faded before you looked: how many of them aren't already counted as requests you can make.
function asks.unseenCount()
  local n = 0
  for id, a in pairs(asks.unseen) do
    if a.kind ~= "new" and not asks.isHidden(id, a.r) then n = n + 1 end
  end
  return n
end

-- You've looked: the badge's glow goes.
function asks.seeAll()
  if next(asks.unseen) == nil then return end
  asks.unseen = {}
  pcall(asks.badges)
end

-- The newest request among what faded unseen, or nil.
function asks.newestUnseen()
  local best
  for id, a in pairs(asks.unseen) do
    if not best or num(a.r.updated, 0) > num(best.r.updated, 0) then best = a end
  end
  return best and best.id or nil
end

-- Opens the window on Crafting > Requests, with that request picked (nil: the list as it is).
function asks.openRequest(id)
  local w = craftsWindow
  ui.loadState(w)
  w.master = asks.REQ
  ui.state()[w.masterKey] = asks.REQ
  if id then w.reqPick = "req:" .. id end
  w.keepPick = true
  asks.seeAll()
  panel.open("Crafts")
end

-- ---------------------------------------------------------- one crafter --
-- ns.ff.requestFrom(name, what, opts): asks one guildmate to make something. It's the addon's own craft request, as
-- the request wizard sends it with a crafter picked: addressed to them alone, they get the pop-up ("Request for
-- you"), and the guild's other crafters who could make it see it as someone else's. Made for the character page's
-- enchant chevrons; its name, arguments and answers stay as they are.
--   name  the crafter's character name: "Mira Dawnfeather", a first name alone ("Mira") or with a realm.
--   what  what to make: a recipe's spell id (an enchant's), an item id, a link (item, spell or enchant) or a
--         recipe's name (any case).
--   opts  optional: { qty = 1 (up to 999), mats = false (you bring the mats), note = "" (a few words), on = what it
--         goes on (an item link, an item id or a few words: "On <it>: " leads the note), prof = "Enchanting" (only that
--         profession's recipes), spell = true or item = true (a number is only that kind), quiet = true (no chat line) }.
-- Returns true, requestId, info: info = { crafter (their full name), online, seen ("Last seen 3 days ago", offline
-- only, when the roster says), updated (your open request for it was changed, not a new one made) }. Asking again for
-- the same recipe changes your open request for it (who, how many, mats, note). An offline crafter is asked all the
-- same: it reaches them when they log in. Returns false, why when it can't, why one sentence for chat ("Vexa Brewmoor
-- can't make that, as far as the guild knows.").
function asks.requestFrom(name, what, opts)
  if type(opts) ~= "table" then opts = {} end
  if not Sync then return false, "Craft requests aren't loaded." end
  local typed = stripRealm((str(name):gsub("^%s+", ""):gsub("%s+$", "")))
  if typed == "" then return false, "Name a crafter." end
  local full = names.fullOf(typed)
  if initDB().characters[full] then return false, "That's you." end
  -- what's asked for: a spell (a recipe's, an enchant's), an item, or a recipe's name
  local spell, item, wanted
  local n = tonumber(what)
  if n then
    if not opts.item then spell = n end
    if not opts.spell then item = n end
  elseif type(what) == "string" then
    spell = tonumber(what:match("|Henchant:(%d+)") or what:match("|Hspell:(%d+)"))
    item = not spell and tonumber(what:match("|Hitem:(%d+)")) or nil
    if not spell and not item then wanted = (what:gsub("^%s+", ""):gsub("%s+$", "")):lower() end
  end
  if not spell and not item and str(wanted) == "" then return false, "Say what to make." end
  if not ui.crafts then
    local list, profs, groups, byKey = craftsIndex()
    ui.crafts = { list = list, profs = profs, groups = groups, byKey = byKey }
  end
  -- their recipes; a spell's match first, then an item's, then a name's
  local lower, crafter, bySpell, byItem, byName = full:lower(), nil, nil, nil, nil
  for _, e in ipairs(ui.crafts.list) do
    for _, c in ipairs(e.crafters) do
      if c.name:lower() == lower then
        crafter = c.name
        if not opts.prof or e.prof == opts.prof then
          if spell and e.id == spell then bySpell = bySpell or e end
          if item and e.item == item then byItem = byItem or e end
          if wanted and recipeName(e):lower() == wanted then byName = byName or e end
        end
      end
    end
  end
  if not crafter then return false, full .. " isn't a crafter the guild knows." end
  local e = bySpell or byItem or byName
  if not e then
    local thing = (spell and H.spellName(spell)) or (item and H.itemName(item)) or (wanted and str(what)) or nil
    return false, crafter .. " can't make " .. (thing or "that") .. ", as far as the guild knows."
  end
  -- what it goes on leads the note
  local note = str(opts.note)
  if opts.on ~= nil then
    local on = tonumber(opts.on) and H.itemName(tonumber(opts.on)) or str(opts.on):match("|h%[(.-)%]|h") or str(opts.on)
    if str(on) ~= "" then note = "On " .. on .. (note ~= "" and (": " .. note) or "") end
  end
  local qty = math.max(1, math.min(Sync.QTY_MAX, floor(num(opts.qty, 1))))
  local ok, id, updated = asks.request(e, qty, opts.mats, note, crafter)
  if not ok then return false, "That request couldn't be made." end
  local online = H.onlineNames()[crafter] and true or false
  local seen
  if not online then
    for _, m in ipairs((guildView.roster())) do
      if type(m) == "table" and m.name == crafter then seen = guildView.lastSeen(m.lastOnline) end
    end
  end
  if not opts.quiet then
    print_("Asked " .. crafter .. " to make " .. (qty > 1 and (qty .. " ") or "") .. recipeName(e)
      .. (online and "" or (" (offline" .. (seen and (", " .. seen:gsub("^Last", "last")) or "") .. ")")) .. ".")
  end
  return true, id, { crafter = crafter, online = online, seen = seen, updated = updated and true or false }
end

-- ----------------------------------------------------------- kill on sight --
-- A mark shows wherever you meet the player: our badge (Media\Kos, a skull on a red crosshair) on the target and
-- focus frames' portraits and over their nameplate, and a red "Kill on sight" line on their tooltip with who
-- marked them and why. Seeing a marked player (target, focus, mouseover or nameplate) says so in chat with the
-- raid warning sound, once per player every 5 minutes (/ff kos alerts off stops it). An enemy player who attacks
-- you is remembered (the last 10, this session) and a notice offers Mark KOS at once, in combat too (it's our own
-- plain button, nothing protected); being killed by one says "Killed by". Not in battlegrounds or arenas, where
-- everyone attacks you. The target's right-click menu has Mark kill on sight where the game lets addons add to it.
-- Being killed by a marked player counts on the mark, for the whole guild (Sync.lua joins the counts); at
-- DREAD_KILLS the badge turns to the dread skull (Media\KosDread).
kos.ICON = "Interface\\AddOns\\FantasyForce\\Media\\Kos"
kos.ICON_TEXT = "|T" .. kos.ICON .. ":14:14|t"
-- The dread skull (burnt black, eyes alight, crossbones behind): a marked player who has killed guildmates this
-- many times, all told. It's a little bigger and pulses faster.
kos.DREAD_KILLS = 5
kos.ICON_DREAD = "Interface\\AddOns\\FantasyForce\\Media\\KosDread"
kos.ICON_DREAD_TEXT = "|T" .. kos.ICON_DREAD .. ":14:14|t"
kos.DREAD_SCALE = 1.15
kos.SEEN_EVERY = 300
kos.ATTACKERS_MAX = 10
kos.KILL_WINDOW = 15 -- seconds: an attacker this recent when you die is who killed you
kos.TOAST_SECONDS = 20
-- seconds a duel challenge keeps attacks from counting: the game says when a duel ends, but not always when a
-- challenge is declined or runs out, so the duel is forgotten after this whatever happens
kos.DUEL_SECONDS = 180
kos.RED = "|cffff3030"
kos.frames = {}
-- our badge per nameplate, kept here: a field written onto one of the game's nameplate frames taints it
kos.plates = setmetatable({}, { __mode = "k" })
-- unit token -> nameplate frame, so NAME_PLATE_UNIT_REMOVED (after GetNamePlateForUnit is already nil)
-- or a plate that becomes forbidden or recycled still knows which plate's badges to hide
kos.plateByUnit = {}

function kos.alertsOn() return initDB().kosAlerts ~= false end

-- A mark's kills, all told; whether it has earned the dread skull; its skull, as a texture and in a line of text.
-- "5 hours ago", in whole words.
function kos.when(t)
  t = num(t, 0)
  if t <= 0 then return "never" end
  local s = time() - t
  if s < 60 then return "just now" end
  local n, unit
  if s < 3600 then n, unit = floor(s / 60), "minute"
  elseif s < 86400 then n, unit = floor(s / 3600), "hour"
  else n, unit = floor(s / 86400), "day" end
  return n .. " " .. unit .. (n == 1 and "" or "s") .. " ago"
end

function kos.kills(k) return Sync and Sync.killCount(k) or 0 end
function kos.dread(k) return kos.kills(k) >= kos.DREAD_KILLS end
function kos.iconOf(k) return kos.dread(k) and kos.ICON_DREAD or kos.ICON end
function kos.iconText(k) return kos.dread(k) and kos.ICON_DREAD_TEXT or kos.ICON_TEXT end

-- "Killed guildmates 6 times", or nil when they haven't. detail: who, most first ("Azujin 3, Grukka 2").
function kos.killsLine(k, detail)
  local n = kos.kills(k)
  if n == 0 then return nil end
  local line = "Killed guildmates " .. (n == 1 and "once" or (n .. " times"))
  if not detail then return line end
  local list = {}
  for who, c in pairs(Sync.cleanKills(k.kills)) do list[#list + 1] = { who = who, n = c } end
  table.sort(list, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.who < b.who end)
  local bits = {}
  for i, e in ipairs(list) do
    if i > 4 then bits[#bits + 1] = "and " .. (#list - 4) .. " more" break end
    bits[#bits + 1] = e.who .. " " .. e.n
  end
  return line .. ": " .. table.concat(bits, ", ")
end

-- A mark's count went from `was` to past the dread skull's: one chat line, once a mark.
kos.dreadTold = {}
function kos.dreadNotice(k, was)
  if type(k) ~= "table" or k.state ~= "kos" or num(was, 0) >= kos.DREAD_KILLS or not kos.dread(k) then return end
  local key = Sync.kosKey(k.name)
  if kos.dreadTold[key] then return end
  kos.dreadTold[key] = true
  print_(kos.ICON_DREAD_TEXT .. " " .. kos.describe(k) .. " has now killed guildmates " .. kos.kills(k)
    .. " times: the dread skull")
end

function kos.inBattle()
  local _, kind = try(IsInInstance)
  return kind == "pvp" or kind == "arena"
end

-- A player's name as the game shows it: "First Last" when one of its name functions gives both.
function kos.unitName(unit)
  local short = stripRealm(str((try(UnitName, unit))))
  if short == "" or short == "Unknown" or short:find(" ", 1, true) then return short end
  return names.take(str((try(GetUnitName, unit, true))), short)
    or names.take(str((try(UnitFullName, unit))), short)
    or names.take(str((try(UnitPVPName, unit))), short) or short
end

-- What the game says of a player unit: { name, class, race, level, guild, guid, me, hostile }, or nil.
function kos.unitInfo(unit)
  local function isSecret(v) return type(issecretvalue) == "function" and issecretvalue(v) and true or false end
  local function safeStr(v)
    if isSecret(v) or type(v) ~= "string" then return nil end
    return v ~= "" and v or nil
  end
  local function safeBool(v)
    if isSecret(v) then return false end
    return v and true or false
  end
  if not unit or isSecret(unit) or not safeBool(try(UnitExists, unit)) or not safeBool(try(UnitIsPlayer, unit)) then return nil end
  local name = kos.unitName(unit)
  if name == "" or name == "Unknown" then return nil end
  local _, class = try(UnitClass, unit)
  local race = safeStr((try(UnitRace, unit)))
  local level = num((try(UnitLevel, unit)), 0)
  local guild = safeStr((try(GetGuildInfo, unit)))
  local guid = safeStr((try(UnitGUID, unit)))
  local side, mine = safeStr((try(UnitFactionGroup, unit))), safeStr((try(UnitFactionGroup, "player")))
  return { otherSide = side and mine and side ~= mine or false, name = name, class = safeStr(class),
    race = race, level = level > 0 and level or nil,
    guild = guild,
    guid = guid,
    me = safeBool(try(UnitIsUnit, unit, "player")),
    hostile = safeBool(try(UnitCanAttack, "player", unit)) or safeBool(try(UnitIsEnemy, "player", unit)) }
end

-- The mark for a unit (nil when it has none, or it's you) and what the game says of it.
-- info: the caller's kos.unitInfo(unit) when it has it (false for no player there), so one event reads a unit once
-- for all three lists. With nothing marked the unit isn't read at all.
function kos.forUnit(unit, info)
  if kos.index().count == 0 then return nil, info or nil end
  if info == nil then
    local ok, u = pcall(kos.unitInfo, unit)
    info = ok and u or nil
  end
  if not info or info.me then return nil, info or nil end
  return kos.find(info.name, info.class, info.guid), info
end

-- Why a player can't be marked, or nil: it's you or one of your characters, or someone in your guild.
function kos.refuse(info)
  local name = str(info.name)
  if info.me or name == readName() or initDB().characters[name] then return "that's you." end
  local guild = myGuild()
  if guild == "" then return nil end
  if info.guild == guild then return name .. " is in " .. guild .. "." end
  local g = initDB().guild
  for _, m in ipairs(type(g) == "table" and type(g.members) == "table" and g.members or {}) do
    if type(m) == "table" and m.name == name then return name .. " is in " .. guild .. "." end
  end
  return nil
end

-- Whether a player may be marked kill on sight: one you can attack, or of the other faction (who can't be just now
-- when they aren't flagged for PvP). A name alone (typed, or from the pane) says nothing either way: allowed.
function kos.enemy(info)
  return info.hostile ~= false or info.otherSide == true
end

-- Whether the game says a player is an enemy: as kos.enemy, but a name alone says nothing, so it's no enemy here.
function kos.enemyKnown(info)
  return info.hostile == true or info.otherSide == true
end

-- "Itz Shifty (32 Night Elf Druid, <Dynasty>)", whatever of that is known.
function kos.describe(k, plain)
  local bits = {}
  if k.level then bits[#bits + 1] = tostring(k.level) end
  if k.race then bits[#bits + 1] = k.race end
  if k.class then bits[#bits + 1] = ui.className(k.class) end
  local what = table.concat(bits, " ")
  if k.guild then what = what .. (what ~= "" and ", " or "") .. "<" .. k.guild .. ">" end
  local name = plain and k.name or ((k.class and H.classHex(k.class) or "") .. k.name .. (k.class and "|r" or ""))
  return name .. (what ~= "" and (" (" .. what .. ")") or "")
end

-- A typed mark gains the details the game shows once someone meets the player (once: then it has them). list: the
-- mark's list, kill on sight's when not said.
function kos.learn(k, info, list)
  list = list or kos
  if not info or (k.class or not info.class) and (k.guid or not info.guid) then return end
  if list.learning then return end
  list.learning = true
  after(1, function()
    list.learning = nil
    local now = list.marks()[Sync.kosKey(k.name)]
    if type(now) ~= "table" or now.state ~= k.state then return end
    list.mark({ name = now.name, class = info.class, race = info.race, level = info.level, guild = info.guild,
      guid = info.guid }, nil)
  end)
end

function kos.raidWarning()
  local kit = type(SOUNDKIT) == "table" and (SOUNDKIT.RAID_WARNING or SOUNDKIT.READY_CHECK) or nil
  if kit then try(PlaySound, kit, "SFX") end
end

-- A marked player is here: one chat line and the raid warning sound, once per player every 5 minutes.
function kos.spotted(k, info)
  kos.learn(k, info)
  local key, now = Sync.kosKey(k.name), time()
  if kos.seen[key] and now - kos.seen[key] < kos.SEEN_EVERY then return end
  kos.seen[key] = now
  if not kos.alertsOn() then return end
  local why = str(k.reason) ~= "" and (": " .. k.reason) or ""
  local kills = kos.killsLine(k)
  print_(kos.iconText(k) .. " " .. kos.RED .. "Kill on sight:|r " .. kos.describe(info and {
    name = k.name, class = info.class or k.class, race = info.race or k.race, level = info.level or k.level,
    guild = info.guild or k.guild } or k) .. " is here" .. why .. (kills and (". " .. kills) or ""))
  kos.raidWarning()
end

-- A guildmate marked someone just now: one chat line (marks passed on at login, older ones, stay quiet).
function kos.announce(k)
  if k.state ~= "kos" or time() - num(k.added, 0) > 600 then return end
  local key = Sync.kosKey(k.name)
  if kos.told[key] == k.added then return end
  kos.told[key] = k.added
  print_(kos.ICON_TEXT .. " " .. str(k.by) .. " marked " .. kos.describe(k) .. " kill on sight"
    .. (str(k.reason) ~= "" and (": " .. k.reason) or "."))
end

-- --------------------------------------------------- the badge on unit frames --

-- The portrait of the game's target or focus frame (each game version keeps it somewhere else), else the frame.
function kos.portraitOf(f)
  local function frameish(v) return type(v) == "table" and v or nil end
  local c = frameish(f.TargetFrameContainer) or frameish(f.FocusFrameContainer)
  local name = try(f.GetName, f)
  return (c and frameish(c.Portrait)) or frameish(f.portrait) or frameish(f.Portrait)
    or (type(name) == "string" and frameish(_G[name .. "Portrait"])) or f
end

-- The skull on a frame, with a soft pulse; our own frame on top of the game's, never taking the mouse. icon and tint
-- (the glow's { r, g, b }) for another badge: the toxic one's.
function kos.makeBadge(host, size, icon, tint)
  local b = newFrame("Frame", nil, host)
  if not b then return nil end
  b.size = size
  b:SetSize(size, size)
  try(b.SetFrameLevel, b, num(try(host.GetFrameLevel, host), 1) + 10)
  try(b.EnableMouse, b, false)
  local glow = b:CreateTexture(nil, "BACKGROUND")
  glow:SetPoint("CENTER", b, "CENTER", 0, 0)
  glow:SetSize(size * 1.6, size * 1.6)
  glow:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
  local c = tint or { 1, 0.1, 0.05 }
  try(glow.SetVertexColor, glow, c[1], c[2], c[3], 0.55)
  b.glow = glow
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  b.icon:SetTexture(icon or kos.ICON)
  local ag = try(glow.CreateAnimationGroup, glow)
  if ag then
    local a = try(ag.CreateAnimation, ag, "Alpha")
    if a then
      try(a.SetFromAlpha, a, 1)
      try(a.SetToAlpha, a, 0.15)
      try(a.SetDuration, a, 0.8)
      try(ag.SetLooping, ag, "BOUNCE")
      b.pulse = a
      b:SetScript("OnShow", function() try(ag.Play, ag) end)
      b:SetScript("OnHide", function() try(ag.Stop, ag) end)
    end
  end
  b:Hide()
  return b
end

-- A badge as its mark has earned it: the skull, or the dread skull a little bigger with a faster pulse.
function kos.dress(b, k)
  local dread = kos.dread(k)
  if b.dread == dread then return end
  b.dread = dread
  local size = b.size * (dread and kos.DREAD_SCALE or 1)
  b:SetSize(size, size)
  b.icon:SetTexture(dread and kos.ICON_DREAD or kos.ICON)
  if b.glow then b.glow:SetSize(size * 1.6, size * 1.6) end
  if b.pulse then try(b.pulse.SetDuration, b.pulse, dread and 0.45 or 0.8) end
end

kos.UNIT_FRAMES = { target = "TargetFrame", focus = "FocusFrame" }
-- what the box and the buttons call a mark, and its badge
kos.label, kos.rgb, kos.badgeWord = "Kill on sight", { 1, 0.19, 0.19 }, "the skull"

-- Whether a list's mark button shows for a player (kos.unitInfo's) and their mark on it (nil for none). A mark that's
-- set has it, over its badge, to change why or clear it. Else an enemy gets the skull, and anyone else the toxic
-- button and the goat, where each may be set: never you or your guild (kos.refuse, goat.refused).
function kos.buttonShows(list, info, mark)
  if not info or info.me then return false end
  if mark then return true end
  if list == kos then return kos.enemy(info) and not kos.refuse(info) end
  if kos.enemy(info) then return false end
  if list == goat then return not goat.refused(info) end
  return not kos.refuse(info)
end

-- A mark button as its player stands: faded on the portrait's ring, or over the badge unseen (covered) once marked.
function kos.showButton(mb, list, info, mark)
  if not mb then return end
  mb.covered = mark and true or false
  try(mb.icon.SetDesaturated, mb.icon, true)
  try(mb.icon.SetAlpha, mb.icon, mb.covered and 0 or 0.75)
  if mb.ring then if mb.covered then mb.ring:Hide() else mb.ring:Show() end end
  if kos.buttonShows(list, info, mark) then mb:Show() else mb:Hide() end
end

-- A mark button: a small faded picture of its list's badge (list: kos, toxic or goat) on the portrait's ring, where
-- the badge goes; click it to say why and mark them (kos.openBox), and it turns into the badge. Our own plain button,
-- so it works in combat and with a controller.
function kos.makeMarkButton(host, unit, size, list)
  list = list or kos
  local b = newFrame("Button", nil, host)
  if not b then return nil end
  b:SetSize(size, size)
  try(b.SetFrameLevel, b, num(try(host.GetFrameLevel, host), 1) + 10)
  local ring = b:CreateTexture(nil, "BACKGROUND")
  ring:SetPoint("CENTER", b, "CENTER", 0, 0)
  ring:SetSize(size + 4, size + 4)
  ring:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
  try(ring.SetVertexColor, ring, 0, 0, 0, 0.8)
  b.ring = ring
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  b.icon:SetTexture(list.ICON)
  try(b.icon.SetDesaturated, b.icon, true)
  try(b.icon.SetAlpha, b.icon, 0.75)
  -- covered: the badge is in this spot, and the button lies over it unseen
  b:SetScript("OnEnter", function(self)
    if not self.covered then
      try(self.icon.SetDesaturated, self.icon, false)
      try(self.icon.SetAlpha, self.icon, 1)
    end
    local tt = GameTooltip
    if not tt then return end
    local info = kos.unitInfo(unit)
    local m = info and list.find(info.name, info.class, info.guid)
    local c = list.rgb
    try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
    if m then
      try(tt.SetText, tt, list.label, c[1], c[2], c[3])
      try(tt.AddLine, tt, "Marked by " .. str(m.by) .. (str(m.reason) ~= "" and (": " .. m.reason) or ""),
        gameColor("HIGHLIGHT"))
      try(tt.AddLine, tt, "Click to change why, or clear it.", gameColor("GRAY"))
    else
      try(tt.SetText, tt, "Mark " .. (list == kos and "kill on sight" or list.label), c[1], c[2], c[3])
      try(tt.AddLine, tt, (info and info.name or "Them") .. " gets " .. list.badgeWord
        .. " for everyone in the guild with the addon.", gameColor("HIGHLIGHT"))
    end
    try(tt.Show, tt)
  end)
  b:SetScript("OnLeave", function(self)
    if not self.covered then
      try(self.icon.SetDesaturated, self.icon, true)
      try(self.icon.SetAlpha, self.icon, 0.75)
    end
    H.hideTooltip()
  end)
  b:SetScript("OnClick", function(self)
    pcall(function()
      H.hideTooltip()
      kos.toggleBox(list, unit, self)
    end)
  end)
  b:Hide()
  return b
end

-- The layer over each one the game's unit frames could be in (theirs is LOW).
kos.OVER = { BACKGROUND = "LOW", LOW = "MEDIUM", MEDIUM = "HIGH", HIGH = "DIALOG", DIALOG = "FULLSCREEN" }

-- f (ours, on UIParent) in the layer over the game's frame host, at its very bottom: over host at any level, and still
-- under the windows. Never by level: the game lifts its unit frames (they're "toplevel") over everything in their own
-- layer when they're clicked, and setting f above host's level every frame still left it behind the portrait (15 Dec).
function kos.lift(f, host)
  local strata = kos.OVER[try(host.GetFrameStrata, host) or ""] or "MEDIUM"
  if f.layer == strata then return end
  f.layer = strata
  try(f.SetFrameStrata, f, strata)
  try(f.SetFrameLevel, f, 0)
end

-- f drawn over the game's frame host, at its scale.
function kos.over(f, host)
  kos.lift(f, host)
  local s, p = num(try(host.GetEffectiveScale, host), 0), num(try(UIParent.GetEffectiveScale, UIParent), 0)
  if s > 0 and p > 0 then try(f.SetScale, f, s / p) end
end

-- While f is shown, it's drawn (and a button takes the mouse) only while host is on screen, and stays over it.
-- Watched, not told: the game shows its unit frames from its own driver, a moment after the target changes.
function kos.follow(f, host, mouse)
  local drawn, wait = nil, 0
  f:SetScript("OnUpdate", function(self, elapsed)
    wait = wait - (elapsed or 1)
    if wait > 0 then return end
    wait = 0.1 -- ten looks a second, not one a frame
    kos.lift(self, host)
    local on = ui.visible(host)
    if on == drawn then return end
    drawn = on
    try(self.SetAlpha, self, on and 1 or 0)
    if mouse then try(self.EnableMouse, self, on) end
  end)
end

-- A list's mark button for a unit frame's badge b, in the badge's spot (b.spot: point, x, y on the portrait).
function kos.addMarkButton(b, unit, list)
  b.markButton = kos.makeMarkButton(UIParent, unit, 20, list)
  if b.markButton then
    b.markButton:SetPoint("CENTER", kos.portraitOf(b.host), b.spot[1], b.spot[2], b.spot[3])
    kos.follow(b.markButton, b.host, true)
  end
end

-- A mark's spot on the portrait's ring (point, x, y), for its button and then its badge. The top left is the skull's on
-- an enemy and the toxic badge's on anyone else, as the two never show on one player; the goat's is mirrored about the
-- visible gold ring's centre (~2.5 units right of Portrait's), at the same height (the Director, 18 Dec). The game's raid mark sits clear between them, and its PvP
-- icon and level below the goat.
kos.SPOT_LEFT, kos.SPOT_RIGHT = { "TOPLEFT", 6, -6 }, { "TOPRIGHT", -1, -6 }

-- The target's or focus's skull and mark button: our own frames on UIParent laid over the portrait, never children of
-- the game's unit frame. On Forever the controller's navigation rescans a game window from inside the call that
-- makes a frame in it, and a button inside one is a stop on its path: either runs the game's controller code from ours.
function kos.makeUnitBadge(unit)
  local host = _G[kos.UNIT_FRAMES[unit] or ""]
  if type(host) ~= "table" then return false end
  local b = kos.makeBadge(UIParent, 28)
  if not b then return false end
  b.host, b.spot = host, kos.SPOT_LEFT
  b:SetPoint("CENTER", kos.portraitOf(host), b.spot[1], b.spot[2], b.spot[3])
  kos.follow(b, host)
  kos.addMarkButton(b, unit, kos)
  return b
end

function kos.updateUnit(unit)
  local b = kos.frames[unit]
  if b == nil then
    b = kos.makeUnitBadge(unit)
    kos.frames[unit] = b
  end
  local okInfo, info = pcall(kos.unitInfo, unit)
  if not okInfo then info = nil end -- read even with nobody marked: the mark buttons need it
  local k = kos.forUnit(unit, info or false)
  if kos.box and kos.box:IsShown() then pcall(kos.boxMoved, unit, info or false) end
  if b then
    kos.over(b, b.host)
    if k then
      kos.dress(b, k)
      b:Show()
    else
      b:Hide()
    end
    if b.markButton then
      kos.over(b.markButton, b.host)
      kos.showButton(b.markButton, kos, info, k)
    end
  end
  if k then kos.spotted(k, info) end
  if toxic.updateUnit then pcall(toxic.updateUnit, unit, info or false) end
  if goat.updateUnit then pcall(goat.updateUnit, unit, info or false) end
end

-- ---------------------------------------------------------------- nameplates --

do
local function rawPlateFor(unit)
  return unit and C_NamePlate and try(C_NamePlate.GetNamePlateForUnit, unit) or nil
end

function kos.plateFor(unit)
  local plate = rawPlateFor(unit)
  if not plate or try(plate.IsForbidden, plate) then return nil end
  return plate
end

-- Safely hides our badges on a nameplate frame (even if the plate was detached or became forbidden).
function kos.hidePlate(plate)
  if not plate then return end
  local b = kos.plates[plate]
  if b then pcall(b.Hide, b) end
  b = toxic.plates and toxic.plates[plate]
  if b then pcall(toxic.hidePlateBadge or b.Hide, b) end
  b = goat.plates and goat.plates[plate]
  if b then pcall(goat.hidePlateBadge or b.Hide, b) end
end

local function plateOwnedByOther(plate, exceptUnit)
  for u, p in pairs(kos.plateByUnit) do
    if p == plate and u ~= exceptUnit then return true end
  end
  return false
end

local function clearPlateOwners(plate, exceptUnit)
  for u, p in pairs(kos.plateByUnit) do
    if p == plate and u ~= exceptUnit then kos.plateByUnit[u] = nil end
  end
end

function kos.plateAdded(unit)
  local plate = kos.plateFor(unit)
  local prev = unit and kos.plateByUnit[unit] or nil
  if prev and prev ~= plate then
    kos.plateByUnit[unit] = nil
    if not plateOwnedByOther(prev, unit) then kos.hidePlate(prev) end
  end
  if not plate then
    -- If the unit's plate became forbidden, hide any badge attached earlier (table key lookup only)
    local raw = rawPlateFor(unit)
    if raw then
      kos.hidePlate(raw)
      clearPlateOwners(raw)
    end
    if unit then kos.plateByUnit[unit] = nil end
    return
  end
  clearPlateOwners(plate, unit)
  if unit then kos.plateByUnit[unit] = plate end
  local marked = kos.index().count + toxic.index().count + goat.index().count > 0
  local okInfo, info = false, false
  if marked then
    okInfo, info = pcall(kos.unitInfo, unit)
    if not okInfo then info = false end
  end
  local k = kos.forUnit(unit, info)
  info = info or nil
  local ok, green = false, false
  if toxic.plateAdded then ok, green = pcall(toxic.plateAdded, unit, plate, k ~= nil, info or false) end
  if goat.plateAdded then pcall(goat.plateAdded, unit, plate, k ~= nil or (ok and green), info or false) end
  local b = kos.plates[plate]
  if not k then
    if b then pcall(b.Hide, b) end
    return
  end
  if not b then
    b = kos.makeBadge(plate, 26)
    if not b then return end
    b:SetPoint("BOTTOM", plate, "TOP", 0, 0)
    kos.plates[plate] = b
  end
  kos.dress(b, k)
  b:Show()
  kos.spotted(k, info)
end

function kos.plateRemoved(unit)
  local plate = kos.plateFor(unit)
  local raw = not plate and rawPlateFor(unit) or nil
  local prev = unit and kos.plateByUnit[unit] or nil
  if unit then kos.plateByUnit[unit] = nil end
  if plate then kos.hidePlate(plate) end
  if raw and raw ~= plate then
    kos.hidePlate(raw)
    clearPlateOwners(raw)
  end
  if prev and prev ~= plate and prev ~= raw and not plateOwnedByOther(prev, unit) then
    kos.hidePlate(prev)
  end
end
end

-- Every active, non-forbidden nameplate's unit token now shown.
function kos.plateUnits()
  local out = {}
  for _, plate in ipairs(C_NamePlate and try(C_NamePlate.GetNamePlates) or {}) do
    if plate and not try(plate.IsForbidden, plate) then
      local u = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
      if type(u) == "string" then out[#out + 1] = u end
    end
  end
  return out
end

-- The marks changed, or the zone did: every badge says so again, and detached or forbidden plates are cleared.
function kos.refresh()
  for unit in pairs(kos.UNIT_FRAMES) do pcall(kos.updateUnit, unit) end
  local live, units = {}, {}
  for _, plate in ipairs(C_NamePlate and try(C_NamePlate.GetNamePlates) or {}) do
    if plate and not try(plate.IsForbidden, plate) then
      local u = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
      if type(u) == "string" and kos.plateFor(u) == plate then
        live[plate] = true
        units[#units + 1] = u
      end
    end
  end
  for _, plates in ipairs({ kos.plates, toxic.plates, goat.plates }) do
    if type(plates) == "table" then
      for plate in pairs(plates) do
        if not live[plate] then kos.hidePlate(plate) end
      end
    end
  end
  for unit, plate in pairs(kos.plateByUnit) do
    if not live[plate] or kos.plateFor(unit) ~= plate then
      kos.plateByUnit[unit] = nil
      if not live[plate] then kos.hidePlate(plate) end
    end
  end
  for _, u in ipairs(units) do pcall(kos.plateAdded, u) end
end

-- ------------------------------------------------------------------ tooltip --

function kos.tooltip(tt)
  local _, unit = tt:GetUnit()
  if not unit then return end
  local k, info = kos.forUnit(unit)
  if not k then return end
  tt:AddLine(kos.iconText(k) .. " Kill on sight", 1, 0.19, 0.19)
  tt:AddLine("Marked by " .. str(k.by) .. ", " .. H.ago(k.added) .. (str(k.reason) ~= "" and (": " .. k.reason) or ""),
    1, 0.6, 0.6, true)
  local kills = kos.killsLine(k, true)
  if kills then tt:AddLine(kills, 1, 0.6, 0.6, true) end
  tt:Show()
  kos.spotted(k, info)
end

-- ---------------------------------------------------------- who attacked you --

kos.band = type(bit) == "table" and bit.band or nil
kos.PLAYER_FLAG = type(COMBATLOG_OBJECT_TYPE_PLAYER) == "number" and COMBATLOG_OBJECT_TYPE_PLAYER or 0x400
kos.HOSTILE_FLAG = type(COMBATLOG_OBJECT_REACTION_HOSTILE) == "number" and COMBATLOG_OBJECT_REACTION_HOSTILE or 0x40
kos.HARM = { SWING_DAMAGE = true, RANGE_DAMAGE = true, SPELL_DAMAGE = true, SPELL_PERIODIC_DAMAGE = true,
  SWING_MISSED = true, RANGE_MISSED = true, SPELL_MISSED = true, SPELL_AURA_APPLIED = true }

function kos.myGuid()
  if not kos.guid then
    local g = str((try(UnitGUID, "player")))
    kos.guid = g ~= "" and g or nil
  end
  return kos.guid
end

-- A unit now showing the player with that GUID (target, focus, mouseover, a nameplate), for their level and guild.
function kos.unitByGuid(guid)
  guid = str(guid)
  if guid == "" then return nil end
  local list = { "target", "focus", "mouseover" }
  for _, u in ipairs(kos.plateUnits()) do list[#list + 1] = u end
  for _, u in ipairs(list) do
    if str((try(UnitGUID, u))) == guid then return u end
  end
  return nil
end

-- The combat log: an enemy player hurt you (or tried to, or put something on you).
function kos.combatLog()
  local band = kos.band
  if not band or type(CombatLogGetCurrentEventInfo) ~= "function" then return end
  local _, sub, _, srcGUID, srcName, srcFlags, _, dstGUID, dstName = CombatLogGetCurrentEventInfo()
  kos.logWorks = true
  if toxic.heard then toxic.heard(srcGUID, srcName) end
  if goat.heard then goat.heard(srcGUID, srcName) end
  -- you killed someone: a kill-on-sight mark's player pays Force Favors (Favors.lua)
  if sub == "PARTY_KILL" then
    if srcGUID ~= nil and srcGUID == kos.myGuid() and kos.onKill then kos.onKill(dstGUID, dstName) end
    return
  end
  if dstGUID == nil or dstGUID ~= kos.myGuid() or not kos.HARM[sub] then return end
  local flags = num(srcFlags, 0)
  if band(flags, kos.PLAYER_FLAG) == 0 or band(flags, kos.HOSTILE_FLAG) == 0 then return end
  kos.attacked(srcGUID, srcName)
end

-- PARTY_KILL, the game's own event (Forever gives no combat log): who killed, who died, by GUID. Yours of a player
-- goes the same way as the log's; a secret GUID says nothing.
function kos.partyKill(killer, victim)
  local isSec = type(issecretvalue) == "function" and issecretvalue
  if isSec and (isSec(killer) or isSec(victim)) then return end
  if type(killer) ~= "string" or killer ~= kos.myGuid() or not kos.onKill then return end
  if type(victim) ~= "string" or not victim:find("^Player%-") then return end
  local unit = kos.unitByGuid(victim)
  local name = unit and kos.unitName(unit) or ""
  if str(name) == "" then name = select(6, try(GetPlayerInfoByGUID, victim)) end
  kos.onKill(victim, stripRealm(name))
end

-- Without the combat log: you were hurt, and an enemy player in view has you targeted and is in combat.
-- The game doesn't say who hurt you, so this is a guess, and it stays quiet when it can't tell: while a
-- hostile creature in view has you targeted (a mob fighting you), the hit may well be the mob's, so nobody
-- is offered. An enemy player's pet counts as that player's, never as a mob. Hits that come with no one
-- in view (falling, a mob without a nameplate) offer no one either.
function kos.hurt()
  if kos.logWorks then return end
  -- every hit on you asks: looking at every nameplate once a second is enough, and there's no enemy player to
  -- find inside a dungeon or raid
  local now = clock()
  if now - (kos.hurtAt or -1e9) < 1 then return end
  kos.hurtAt = now
  local _, kind = try(IsInInstance)
  if kind == "raid" or kind == "party" then return end
  local list = { "target", "focus", "mouseover" }
  for _, u in ipairs(kos.plateUnits()) do list[#list + 1] = u end
  local function safeBool(v)
    if type(issecretvalue) == "function" and issecretvalue(v) then return false end
    return v and true or false
  end
  local suspects, seen = {}, {}
  for _, u in ipairs(list) do
    local g = str((try(UnitGUID, u)))
    if g ~= "" and not seen[g] and safeBool(try(UnitCanAttack, u, "player")) and safeBool(try(UnitIsUnit, u .. "target", "player")) then
      seen[g] = true
      if safeBool(try(UnitIsPlayer, u)) then
        if safeBool(try(UnitAffectingCombat, u)) then suspects[#suspects + 1] = { guid = g, unit = u } end
      elseif not safeBool(try(UnitPlayerControlled, u)) then
        return -- a mob is on you: the hit could be its
      end
    end
  end
  for _, s in ipairs(suspects) do
    kos.attacked(s.guid, kos.unitName(s.unit), s.unit)
  end
end

-- An enemy player attacked you: remembered, and offered for marking (marked already: the kill-on-sight line).
function kos.attacked(guid, name, unit)
  if kos.dueling and time() - kos.dueling < kos.DUEL_SECONDS then return end
  kos.dueling = nil
  unit = unit or kos.unitByGuid(guid)
  local info = unit and kos.unitInfo(unit) or nil
  if not info then
    local _, class, _, race, _, gname = try(GetPlayerInfoByGUID, guid)
    name = stripRealm(str(name))
    gname = stripRealm(str(gname))
    if #gname > #name then name = gname end -- the fuller of the two
    if name == "" or name == "Unknown" then return end
    info = { name = name, guid = guid, class = type(class) == "string" and class ~= "" and class or nil,
      race = type(race) == "string" and race ~= "" and race or nil }
  end
  if kos.refuse(info) then return end
  info.hostile = true -- they attacked you, whatever the game says of them this moment
  local now = time()
  info.at = now
  for i, a in ipairs(kos.attackers) do
    if (guid and a.guid == guid) or a.name == info.name then
      table.remove(kos.attackers, i)
      for _, f in ipairs(kos.DETAILS) do if info[f] == nil then info[f] = a[f] end end
      info.kills = a.kills -- the times they killed you, not yet on a mark
      break
    end
  end
  table.insert(kos.attackers, 1, info)
  while #kos.attackers > kos.ATTACKERS_MAX do table.remove(kos.attackers) end
  kos.last = info
  local k = kos.find(info.name, info.class, info.guid)
  if k then
    kos.spotted(k, info)
  elseif not kos.inBattle() then
    kos.offer(info, "attacked")
  end
  if ui.windows.Kos then redrawSoon() end
end

-- You died: an enemy player who attacked you in the last seconds killed you. Marked, it's one more on the mark's
-- count; not, it's kept with the attacker (this session) and goes on the mark if they're marked.
function kos.died()
  local a = kos.last
  if not a or time() - num(a.at, 0) > kos.KILL_WINDOW or kos.inBattle() then return end
  a.killed = true
  local k = kos.find(a.name, a.class, a.guid)
  if k then
    kos.tally(k)
  else
    a.kills = num(a.kills, 0) + 1
    kos.offer(a, "killed")
  end
end

-- ------------------------------------------------------------ the notice --

-- The attacked-by notice: our skull, "Attacked by Itz Shifty", what's known of them, and Mark KOS.
function kos.toastFrame()
  if kos.toast ~= nil then return kos.toast or nil end
  local f = newFrame("Frame", "FantasyForceKosToast", UIParent, "BackdropTemplate") or newFrame("Frame", "FantasyForceKosToastB", UIParent)
  kos.toast = f or false
  if not f then return nil end
  f:SetSize(320, 64)
  try(f.SetFrameStrata, f, "DIALOG")
  try(f.SetClampedToScreen, f, true)
  local pos = type(initDB().windows) == "table" and initDB().windows.KosNotice
  if type(pos) == "table" and type(pos.point) == "string" then
    f:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, num(pos.x, 0), num(pos.y, 0))
  else
    f:SetPoint("TOP", UIParent, "TOP", 0, -130)
  end
  try(f.EnableMouse, f, false) -- only the title line and the buttons: the world behind stays clickable
  if f.SetBackdrop then
    pcall(f.SetBackdrop, f, { bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border", tile = true, tileSize = 32, edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 } })
  else
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    H.setColor(bg, 0.05, 0.02, 0.02, 0.92)
  end
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetSize(40, 40)
  f.icon:SetPoint("LEFT", f, "LEFT", 10, 0)
  f.icon:SetTexture(kos.ICON)
  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 58, -12)
  f.title:SetWidth(232)
  f.title:SetJustifyH("LEFT")
  try(f.title.SetWordWrap, f.title, false)
  f.handle = ui.dragHandle(f, f.title, 210,function() ui.saveWindow(f, "KosNotice") end)
  f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.text:SetPoint("TOPLEFT", f, "TOPLEFT", 58, -31)
  f.text:SetWidth(150)
  f.text:SetJustifyH("LEFT")
  try(f.text.SetWordWrap, f.text, false)
  f.mark = ui.button(f, 216, -32, 92, "Mark KOS", function()
    local a = f.attacker
    if not a then return end
    print_(kos.markInfo(a))
    f.title:SetText(kos.RED .. a.name .. "|r is kill on sight")
    try(f.mark.Disable, f.mark)
    kos.expireToast(f.gen, 3)
  end, "Mark them kill on sight for the whole guild. To add a reason, target them and type /ff kos <reason>.")
  local close = newFrame("Button", nil, f, "UIPanelCloseButton")
  if close then
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function() f.attacker = nil f:Hide() end)
  end
  f:Hide()
  return f
end

function kos.expireToast(gen, sec)
  after(sec, function()
    local f = kos.toast
    if not f or f.gen ~= gen or not f:IsShown() then return end
    if try(f.IsMouseOver, f) or try(MouseIsOver, f) then kos.expireToast(gen, 2) return end
    f.attacker = nil
    f:Hide()
  end)
end

-- Offers to mark an attacker: the notice (once per attacker a minute, a kill always) and one chat line.
function kos.offer(a, how)
  if not kos.alertsOn() then return end -- /ff kos last and its key still know who it was
  local id, now = a.guid or a.name, time()
  if how ~= "killed" and kos.offered[id] and now - kos.offered[id] < 60 then return end
  kos.offered[id] = now
  print_((how == "killed" and "Killed by " or "Attacked by ") .. kos.describe(a)
    .. ". /ff kos last marks them kill on sight.")
  local f = kos.toastFrame()
  if not f then return end
  f.attacker, f.gen = a, num(f.gen, 0) + 1
  f.title:SetText((how == "killed" and "Killed by " or "Attacked by ") .. ((a.class and H.classHex(a.class)) or "")
    .. a.name .. (a.class and "|r" or ""))
  local rest = kos.describe(a, true):sub(#a.name + 1):gsub("^ %(", ""):gsub("%)$", "")
  f.text:SetText(rest ~= "" and rest or "Enemy player")
  if f.mark then try(f.mark.Enable, f.mark) end
  f:Show()
  kos.expireToast(f.gen, kos.TOAST_SECONDS)
end

-- ------------------------------------------------------------ marking --

-- How to add a reason to a mark just made: no name needed while they're your target.
function kos.whyHint(k, cmd)
  local target = kos.unitInfo("target")
  local theirs = target and Sync.kosKey(target.name) == Sync.kosKey(k.name)
  return "Add why: /ff " .. cmd .. (theirs and " <reason>" or (" " .. k.name .. " - <reason>"))
end

-- Why there's nobody to mark: no target, a creature, or a player the game won't name just now.
function kos.noTarget(cmd)
  if try(UnitIsPlayer, "target") then return "the game isn't saying who your target is just now. Try again in a moment." end
  local how = "arget a player, then type /ff " .. cmd .. " <reason>."
  return try(UnitExists, "target") and ("your target isn't a player. T" .. how) or ("t" .. how)
end

-- Marks a player from what's known of them; the line to print.
function kos.markInfo(info, reason)
  local why = kos.refuse(info)
  if why then return "can't mark " .. str(info.name) .. ": " .. why end
  -- a mark already made takes a new reason however they stand now
  local old = Sync and kos.marks()[Sync.kosKey(str(info.name))]
  if not (type(old) == "table" and old.state == "kos") and not kos.enemy(info) then
    return str(info.name) .. " isn't an enemy."
  end
  local k, new = kos.mark(info, reason)
  if not k then return "who? /ff kos <name> marks a player by name." end
  if not new then
    return k.name .. " was already kill on sight" .. (reason and "; the reason is now: " .. (k.reason ~= "" and k.reason or "none") or ".")
  end
  return kos.ICON_TEXT .. " " .. kos.describe(k) .. " is now kill on sight for the guild"
    .. (k.reason ~= "" and (": " .. k.reason) or (". " .. kos.whyHint(k, "kos")))
end

-- Marks your target; the line to print.
function kos.markTarget(reason)
  local info = kos.unitInfo("target")
  if not info then return kos.noTarget("kos") end
  return kos.markInfo(info, reason)
end

-- "itz shifty" typed: "Itz Shifty", as the game writes names.
function kos.capitalize(s)
  return (s:gsub("(%S)(%S*)", function(a, b) return a:upper() .. b:lower() end))
end

-- A name the addon knows: the target's (full or first), yours, a guildmate's, or one marked on any of the three lists
-- or that attacked you. Typed with someone else targeted, it's still a name and not a reason. A mark counts only while
-- it stands and once its player was seen (a class or an id): one made from a name alone may be a reason an older
-- version took for a name ("Healed Us").
function kos.knows(name, target)
  local key = Sync.kosKey(name)
  if key == "" then return false end
  local theirs = Sync.kosKey(target.name)
  if theirs == key or theirs:match("^(%S+)") == key then return true end
  for _, list in ipairs({ kos, toxic, goat }) do
    local k = list.marks()[key]
    if type(k) == "table" and k.state ~= "cleared" and (k.guid or k.class) then return true end
  end
  if kos.last and Sync.kosKey(kos.last.name) == key then return true end
  for _, a in ipairs(kos.attackers) do
    if Sync.kosKey(a.name) == key then return true end
  end
  for mine in pairs(initDB().characters) do
    if Sync.kosKey(mine) == key then return true end
  end
  local g = initDB().guild
  for _, m in ipairs(type(g) == "table" and type(g.members) == "table" and g.members or {}) do
    if type(m) == "table" and Sync.kosKey(m.name) == key then return true end
  end
  return false
end

-- What was typed after /ff kos, toxic or goat (cmd), as a name and a reason; "" for the name is your target. "Name -
-- reason" names someone. With a player targeted, anything else that isn't a name the addon knows is the reason, so
-- "/ff goat healed us" needs no dash. The game's names are two words at most, so a longer run is never one: with
-- nobody targeted that's a third value, the line to print.
kos.WORDS = { last = true, list = true, help = true, clear = true, remove = true, ["alerts on"] = true, ["alerts off"] = true }
function kos.typed(rest, cmd)
  rest = str(rest):gsub("^%s+", ""):gsub("%s+$", "")
  if rest == "-" then return "", nil end
  local text, reason = rest:match("^(.-)%s*%-%s+(.*)$")
  text = text or rest
  local lower = text:lower()
  if text == "" or kos.WORDS[lower] or lower:match("^clear%s") or lower:match("^remove%s") then return text, reason end
  local _, words = text:gsub("%S+", "")
  if reason and words <= 2 then return text, reason end
  local target = kos.unitInfo("target")
  if target and (words > 2 or (not target.me and not kos.knows(text, target))) then return "", rest end
  if words > 2 then return text, nil, kos.noTarget(cmd) end
  return text, reason
end

-- /ff kos ... (the text after "kos", as typed). Returns the line to print, or nil.
function kos.command(rest)
  local text, reason, wrong = kos.typed(rest, "kos")
  if wrong then return wrong end
  local lower = text:lower()
  if text == "" then
    local target = kos.unitInfo("target")
    if (target and not target.me and kos.enemy(target)) or reason then return kos.markTarget(reason) end
    panel.toggle("Kos")
    return nil
  elseif lower == "last" then
    if not kos.last then return "no enemy player has attacked you since you logged in." end
    return kos.markInfo(kos.last, reason)
  elseif lower == "list" then
    local list = kosView.marks("")
    if #list == 0 then return "nobody is kill on sight." end
    print_(#list .. " kill on sight:")
    for i = 1, math.min(#list, 15) do
      local k = list[i]
      local n = kos.kills(k)
      print_("  " .. (kos.dread(k) and (kos.ICON_DREAD_TEXT .. " ") or "") .. kos.describe(k) .. ", by " .. str(k.by)
        .. (str(k.reason) ~= "" and (": " .. k.reason) or "") .. (n > 0 and (" (" .. n .. (n == 1 and " kill)" or " kills)")) or ""))
    end
    return #list > 15 and ("  +" .. (#list - 15) .. " more: /ff kos") or nil
  elseif lower == "alerts on" or lower == "alerts off" then
    if lower == "alerts off" then initDB().kosAlerts = false else initDB().kosAlerts = nil end
    ui.changed()
    return lower == "alerts on" and "a marked player in sight says so in chat, with a warning sound, and an attack offers to mark them."
      or "no more kill-on-sight alerts: not for marked players in sight, not when you're attacked (the skulls still show)."
  elseif lower == "help" then
    ui.printHelp("/ff kos")
    return nil
  end
  local cleared = (lower == "clear" or lower == "remove") and "" or lower:match("^clear%s+(.*)$") or lower:match("^remove%s+(.*)$")
  if cleared then
    local name = text:sub(#text - #cleared + 1)
    if name == "" then
      local k = kos.forUnit("target")
      if not k then return "your target isn't marked. /ff kos clear <name> clears one by name." end
      name = k.name
    end
    local k = kos.clear(name)
    if not k then return kos.capitalize(name) .. " isn't kill on sight." end
    return k.name .. " is no longer kill on sight."
  end
  -- a name: your target's details when it's them
  local info = kos.unitInfo("target")
  if info and (Sync.kosKey(info.name) == lower or Sync.kosKey(info.name):match("^(%S+)") == lower) then
    return kos.markInfo(info, reason)
  end
  return kos.markInfo({ name = kos.capitalize(text) }, reason)
end

-- The key binding: marks the target (cleared with the command or the Marked tab).
function FantasyForce_MarkTarget()
  pcall(function()
    print_(kos.markTarget())
  end)
end
BINDING_NAME_FANTASYFORCE_KOS = "Mark target kill on sight"

-- The key binding: /ff kos last.
function FantasyForce_MarkLast()
  pcall(function()
    print_(kos.command("last"))
  end)
end
BINDING_NAME_FANTASYFORCE_KOSLAST = "Mark last attacker kill on sight"

-- The key binding: the window, open or closed.
function FantasyForce_ToggleWindow()
  pcall(panel.toggle)
end
BINDING_NAME_FANTASYFORCE_OPEN = "Open Fantasy Force"

-- The game's own right-click menus (target, focus, enemy players), on clients with the menu API that lets addons
-- add to them; older clients' menus can't be touched without breaking the game's own, so they don't get it.
-- Nor does Forever (ui.padClient): our lines are built inside the game's opening of the menu, which there also hands
-- the controller to it (its binding sets), so that ran tainted. The controller's action on a selected player and the
-- menu's own Invite were then blocked until /reload. There the skull on the target's portrait marks them instead.
function kos.hookMenus()
  if kos.menusHooked or type(Menu) ~= "table" or type(Menu.ModifyMenu) ~= "function" then return end
  if ui.padClient() then return end
  kos.menusHooked = true
  for _, tag in ipairs({ "MENU_UNIT_TARGET", "MENU_UNIT_FOCUS", "MENU_UNIT_ENEMY_PLAYER", "MENU_UNIT_PLAYER" }) do
    pcall(Menu.ModifyMenu, tag, function(_, root, ctx)
      pcall(function()
        local info = type(ctx) == "table" and ctx.unit and kos.unitInfo(ctx.unit)
        if not info or info.me then return end
        local entries = kos.menuEntries(info)
        if #entries == 0 then return end
        root:CreateDivider()
        local sub = root:CreateButton("Fantasy Force")
        for _, e in ipairs(entries) do sub:CreateButton(e.label, e.run) end
      end)
    end)
  end
end

-- ------------------------------------------------------------------- toxic --
-- A toxic mark (the list and its sharing are in the sharing section) shows as our green badge (Media\Toxic: a
-- biohazard on acid green, stink rising off it, slime dripping) at the top left of the target and focus portraits'
-- ring and over the nameplate, and as a green "Toxic" line on the tooltip, on players on your side only. Chat warns
-- when a toxic player whispers you (once every 5 minutes each; the whisper itself wears the badge, see
-- registerChatFilters), invites you to a group, or is in yours, and, with a sound of its own (Media\Toxic.ogg), when
-- one is nearby.
kos.NEAR_GAP = 5 -- seconds between one nearby sound and the next, toxic or GOATED

-- What toxic and GOATED do alike, for a list made by kos.sideList. style: { icon, word ("toxic"), now ("is now
-- marked toxic"), cmd ("toxic", as in /ff toxic), label, color, rgb, tint, badge ("the toxic badge"), size, spot (the
-- badge's and its mark button's place on the portrait: kos.SPOT_LEFT or kos.SPOT_RIGHT), plateX (its place beside
-- other badges on a nameplate), tooltip (tt, k), refused (info) -> the line that says why not, friendsOnly (shown on
-- no enemy, marked or not), and for the nearby alert: sound (its parts, played together: { our file or one of the
-- game's by its id, seconds it starts late }), switch (its tick's field in FantasyForceDB), seen (the field of when each
-- player was last announced), near (k) prints the line }.
function kos.sideUI(list, style)
  list.ICON = style.icon
  list.ICON_TEXT = "|T" .. style.icon .. ":14:14|t"
  list.color, list.label, list.rgb, list.badgeWord = style.color, style.label, style.rgb, style.badge
  list.frames = {}
  list.plates = setmetatable({}, { __mode = "k" })
  list.PLATE_HOLD = style.plateHold
  list.PLATE_FADE = style.plateFade
  list.plateFlash = style.plateHold and {} or nil
  list.SOUND = style.sound
  list.EVERY = 3600
  list.log = {} -- what the combat log's GUIDs turned out to be: false, or { k, after }
  list.inGroup = list.inGroup or {}

  local function groupUnits()
    local units = {}
    if try(IsInRaid) then
      for i = 1, num(try(GetNumGroupMembers), 0) do units[#units + 1] = "raid" .. i end
    else
      for i = 1, 4 do units[#units + 1] = "party" .. i end
    end
    return units
  end

  local function unitInGroup(key)
    for _, unit in ipairs(groupUnits()) do
      local k = list.forUnit(unit)
      if k and Sync.kosKey(k.name) == key then return true end
    end
    return false
  end

  -- The list's mark for a unit (nil when it has none, or it's you) and what the game says of it.
  -- info as in kos.forUnit; a list with nothing marked doesn't read the unit
  function list.forUnit(unit, info)
    if list.index().count == 0 then return nil, info or nil end
    if info == nil then
      local ok, u = pcall(kos.unitInfo, unit)
      info = ok and u or nil
    end
    if not info or info.me or (style.friendsOnly and kos.enemyKnown(info)) then return nil, info or nil end
    return list.find(info.name, info.class, info.guid), info
  end

  -- The target's or focus's badge and its mark button, made the first time (false where the game has no such frame).
  function list.updateUnit(unit, info)
    local b = list.frames[unit]
    if b == nil then
      b = false
      local host = _G[kos.UNIT_FRAMES[unit] or ""]
      if type(host) == "table" then
        b = kos.makeBadge(UIParent, style.size, style.icon, style.tint) or false
        if b then
          b.host, b.spot = host, style.spot
          b:SetPoint("CENTER", kos.portraitOf(host), b.spot[1], b.spot[2], b.spot[3])
          kos.follow(b, host)
          kos.addMarkButton(b, unit, list)
        end
      end
      list.frames[unit] = b
    end
    -- a list with nothing marked doesn't read the unit, but its button needs what the game says of them
    if info == nil then info = kos.unitInfo(unit) or false end
    local k = list.forUnit(unit, info)
    if b then
      kos.over(b, b.host)
      if k then b:Show() else b:Hide() end
      if b.markButton then
        kos.over(b.markButton, b.host)
        kos.showButton(b.markButton, list, info or nil, k)
      end
    end
    if k then list.spotted(k, info or nil) end
  end

  function list.hidePlateBadge(b)
    if not b then return end
    b._flashKey = nil
    b._flashRem = nil
    b._flashLastClock = nil
    pcall(b.SetScript, b, "OnUpdate", nil)
    pcall(b.SetAlpha, b, 1)
    pcall(b.Hide, b)
  end

  local function flashRemaining(key)
    if not list.plateFlash then return nil end
    local fl = list.plateFlash[key]
    if not fl then return 0 end
    local total = style.plateHold + (style.plateFade or 1.5)
    local elapsed = clock() - (fl.at or clock())
    if elapsed < 0 then elapsed = 0 end
    local rem = math.min(fl.left or total, total - elapsed)
    if rem <= 0 then
      list.plateFlash[key] = nil
      return 0
    end
    return rem
  end

  local function showPlateBadge(plate, shared, key, rem)
    local b = list.plates[plate]
    if not b then
      b = kos.makeBadge(plate, style.size, style.icon, style.tint)
      if not b then return false end
      list.plates[plate] = b
    end
    b:ClearAllPoints()
    b:SetPoint("BOTTOM", plate, "TOP", shared and style.plateX or 0, 0)
    if style.plateHold then
      local fade = style.plateFade or 1.5
      local alpha = rem > fade and 1 or math.max(0, rem / fade)
      b._flashKey = key
      b._flashRem = rem
      b._flashLastClock = clock()
      try(b.SetAlpha, b, alpha)
      b:SetScript("OnUpdate", function(self, elapsed)
        local dt = num(elapsed, 0)
        local cur = clock()
        local clockDt = cur - (self._flashLastClock or cur)
        if clockDt < 0 then clockDt = 0 end
        self._flashLastClock = cur
        if clockDt > dt then dt = clockDt end
        self._flashRem = (self._flashRem or 0) - dt
        local fl = self._flashKey and list.plateFlash[self._flashKey]
        if fl and self._flashRem < fl.left then fl.left = self._flashRem end
        if self._flashRem <= 0 then
          if fl then list.plateFlash[self._flashKey] = nil end
          list.hidePlateBadge(self)
          return
        end
        local a = self._flashRem > fade and 1 or math.max(0, self._flashRem / fade)
        try(self.SetAlpha, self, a)
      end)
    else
      try(b.SetAlpha, b, 1)
    end
    b:Show()
    return true
  end

  local function flashPlates(key, skipPlate)
    if not list.plateFlash or not C_NamePlate then return end
    local rem = flashRemaining(key)
    if not rem or rem <= 0 then return end
    for _, plate in ipairs(try(C_NamePlate.GetNamePlates) or {}) do
      if plate and plate ~= skipPlate and not try(plate.IsForbidden, plate) then
        local u = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
        if type(u) == "string" and kos.plateFor(u) == plate then
          local mk = list.forUnit(u)
          if mk and Sync.kosKey(mk.name) == key then
            local kShown = kos.plates[plate] and try(kos.plates[plate].IsShown, kos.plates[plate])
            local tShown = toxic.plates and toxic.plates[plate] and try(toxic.plates[plate].IsShown, toxic.plates[plate])
            showPlateBadge(plate, (kShown or tShown) and true or false, key, rem)
          end
        end
      end
    end
  end

  -- A nameplate's badge: over the plate, moved aside (style.plateX) when another badge is there (shared). When
  -- style.plateHold is set (GOATED), shows only briefly after the nearby alert fires and then smoothly fades out.
  -- Returns true when it shows.
  function list.plateAdded(unit, plate, shared, info)
    local k
    k, info = list.forUnit(unit, info)
    local b = list.plates[plate]
    if not k then
      if b then list.hidePlateBadge(b) end
      return false
    end
    list.spotted(k, info, plate)
    if style.plateHold then
      local key = Sync.kosKey(k.name)
      local rem = flashRemaining(key)
      if not rem or rem <= 0 then
        if b then list.hidePlateBadge(b) end
        return false
      end
      return showPlateBadge(plate, shared, key, rem)
    end
    return showPlateBadge(plate, shared)
  end

  function list.tooltip(tt)
    local _, unit = tt:GetUnit()
    if not unit then return end
    local k, info = list.forUnit(unit)
    if not k then return end
    style.tooltip(tt, k)
    tt:Show()
    list.spotted(k, info)
  end

  -- Nearby: a listed player is targeted, focused or moused over, their nameplate shows, they join your group, or the
  -- combat log names them. One chat line and the list's own sound, once an hour for each player, remembered across
  -- /reload.
  function list.alertsOn() return initDB()[style.switch] ~= false end

  -- A time they were announced that still holds back the next: within the hour, and not ahead of a clock since set back.
  function list.lately(at, now)
    return type(at) == "number" and at <= now and now - at < list.EVERY
  end

  -- They've just been told of (or marked, by you): quiet for the hour.
  function list.met(name) initDB()[style.seen][Sync.kosKey(name)] = time() end

  -- The list was pruned (at login): only the times that still hold an alert back are kept.
  function list.pruned()
    if not Sync then return end
    local seen, now, marked = initDB()[style.seen], time(), list.index().byKey
    for key, at in pairs(seen) do
      if not marked[key] or not list.lately(at, now) then seen[key] = nil end
    end
  end

  -- The list's sound. Several met at once (a city's nameplates) get a line each and one sound between them.
  function list.play()
    local now = time()
    if kos.nearPlayed and now >= kos.nearPlayed and now - kos.nearPlayed < kos.NEAR_GAP then return end
    kos.nearPlayed = now
    for _, part in ipairs(list.SOUND) do
      -- { file, seconds late, ms to fade away in }: the game's own files can't be turned down, only faded as they play
      local function play()
        local _, handle = try(PlaySoundFile, part[1], "SFX")
        if part[3] and handle then try(StopSound, handle, part[3]) end
      end
      if part[2] and part[2] > 0 then after(part[2], play) else play() end
    end
  end

  function list.spotted(k, info, skipPlate)
    kos.learn(k, info, list)
    if not list.alertsOn() then return end
    local key = Sync.kosKey(k.name)
    -- staying in the same party or raid: once announced here, stay quiet until they leave the group
    if style.quietInGroup and list.inGroup and list.inGroup[key] then
      list.met(k.name)
      return
    end
    if list.lately(initDB()[style.seen][key], time()) then
      if style.quietInGroup and unitInGroup(key) then
        list.inGroup[key] = true
        list.met(k.name)
      end
      return
    end
    if style.refused(info or { name = k.name }) then return end -- joined the guild since
    list.met(k.name)
    if style.quietInGroup and unitInGroup(key) then list.inGroup[key] = true end
    style.near(k)
    list.play()
    if list.plateFlash then
      local nowClk, total = clock(), style.plateHold + (style.plateFade or 1.5)
      for fkey, fl in pairs(list.plateFlash) do
        if (fl.left or 0) <= 0 or (nowClk - (fl.at or nowClk)) >= total then list.plateFlash[fkey] = nil end
      end
      list.plateFlash[key] = { at = nowClk, left = total }
      pcall(flashPlates, key, skipPlate)
    end
  end

  function list.forget() list.log = {} end

  -- Mouseover: nothing but a count while nobody is listed.
  function list.seeUnit(unit)
    if list.index().count == 0 then return end
    local isP = try(UnitIsPlayer, unit)
    if (type(issecretvalue) == "function" and issecretvalue(isP)) or not isP then return end
    local k, info = list.forUnit(unit)
    if k then list.spotted(k, info) end
  end

  -- The combat log names a source. It's asked many times a second in a raid: a table lookup by GUID, and only a
  -- player's GUID seen for the first time is looked up in the list.
  function list.heard(guid, name)
    -- players only: creatures and pets would grow the table into the thousands in a raid (find allocates nothing)
    if guid == nil or list.index().count == 0 or not guid:find("^Player%-") then return end
    local hit = list.log[guid]
    if hit == nil then
      hit = false
      if guid ~= kos.myGuid() then
        local k = list.find(stripRealm(str(name)), nil, guid)
        if k then hit = { k = k, after = 0 } end
      end
      list.log[guid] = hit
    end
    if hit and time() >= hit.after then
      hit.after = time() + 60 -- spotted keeps the hour; this keeps it off the next few hundred events
      list.spotted(hit.k)
    end
  end

  -- The group changed: a listed player who wasn't in it before (or when you joined) is told of once, to joined(k, info).
  function list.groupScan(joined)
    -- nobody marked: nothing to look for among 40 raiders
    if list.index().count == 0 then
      list.inGroup = {}
      return
    end
    local now = {}
    for _, unit in ipairs(groupUnits()) do
      local k, info = list.forUnit(unit)
      if k then
        local key = Sync.kosKey(k.name)
        now[key] = true
        if not (list.inGroup and list.inGroup[key]) then
          joined(k, info)
        elseif style.quietInGroup then
          list.met(k.name)
        end
      end
    end
    if style.quietInGroup and list.inGroup then
      for key in pairs(list.inGroup) do
        if not now[key] then list.met(key) end
      end
    end
    list.inGroup = now
  end

  -- Login / /reload while already in a group: silently remember recently announced groupmates so they stay quiet.
  function list.initGroup()
    if not style.quietInGroup then return end
    if list.index().count == 0 then list.inGroup = {} return end
    local now, seen, t = {}, initDB()[style.seen], time()
    for _, unit in ipairs(groupUnits()) do
      local k = list.forUnit(unit)
      if k then
        local key = Sync.kosKey(k.name)
        if list.lately(seen[key], t) then
          now[key] = true
          list.met(k.name)
        end
      end
    end
    list.inGroup = now
  end

  -- Refresh timestamps for current groupmates on logout/reload so a long dungeon/raid stays quiet across /reload.
  function list.touchGroup()
    if not (style.quietInGroup and list.inGroup) then return end
    for key in pairs(list.inGroup) do list.met(key) end
  end

  -- A guildmate marked someone just now: one chat line (marks passed on at login, older ones, stay quiet).
  function list.announce(k)
    if k.state == "cleared" or time() - num(k.added, 0) > 600 then return end
    local key = Sync.kosKey(k.name)
    if list.told[key] == k.added then return end
    list.told[key] = k.added
    print_(list.ICON_TEXT .. " " .. str(k.by) .. " marked " .. kos.describe(k) .. " " .. style.word
      .. (str(k.reason) ~= "" and (": " .. k.reason) or "."))
  end

  -- Marks a player from what's known of them; the line to print.
  function list.markInfo(info, reason)
    local why = style.refused(info)
    if why then return why end
    -- marking someone says so already: no alert at your own mark
    if not list.find(info.name, info.class, info.guid) then list.met(info.name) end
    local k, new = list.mark(info, reason)
    if not k then return "who? /ff " .. style.cmd .. " <name> marks a player by name." end
    if style.quietInGroup then
      local key = Sync.kosKey(k.name)
      if unitInGroup(key) then list.inGroup[key] = true end
    end
    if not new then
      return k.name .. " was already " .. style.word
        .. (reason and "; the reason is now: " .. (k.reason ~= "" and k.reason or "none") or ".")
    end
    return list.ICON_TEXT .. " " .. kos.describe(k) .. " " .. style.now .. " for the guild"
      .. (k.reason ~= "" and (": " .. k.reason) or (". " .. kos.whyHint(k, style.cmd)))
  end

  function list.markTarget(reason)
    local info = kos.unitInfo("target")
    if not info then return kos.noTarget(style.cmd) end
    return list.markInfo(info, reason)
  end

  -- The marks matching a search, newest first.
  function list.list(search)
    local out = {}
    for _, k in pairs(list.marks()) do
      if type(k) == "table" and k.state ~= "cleared" then
        local hay = (str(k.name) .. " " .. str(k.guild) .. " " .. str(k.reason) .. " " .. str(k.by) .. " "
          .. ui.className(k.class or "")):lower()
        if search == "" or hay:find(search, 1, true) then out[#out + 1] = k end
      end
    end
    table.sort(out, function(a, b)
      if num(a.added, 0) ~= num(b.added, 0) then return num(a.added, 0) > num(b.added, 0) end
      return a.name < b.name
    end)
    return out
  end

  -- /ff toxic ... or /ff goat ... (the text after the word, as typed). Returns the line to print, or nil.
  function list.command(rest)
    local text, reason, wrong = kos.typed(rest, style.cmd)
    if wrong then return wrong end
    local lower = text:lower()
    if text == "" then
      if try(UnitIsPlayer, "target") or reason then return list.markTarget(reason) end
      panel.toggle("Kos")
      return nil
    elseif lower == "list" then
      local all = list.list("")
      if #all == 0 then return "nobody is marked " .. style.word .. "." end
      print_(#all .. " " .. style.word .. ":")
      for i = 1, math.min(#all, 15) do
        local k = all[i]
        print_("  " .. kos.describe(k) .. ", by " .. str(k.by) .. (str(k.reason) ~= "" and (": " .. k.reason) or ""))
      end
      return #all > 15 and ("  +" .. (#all - 15) .. " more: /ff marked") or nil
    elseif lower == "help" then
      ui.printHelp("/ff " .. style.cmd)
      return nil
    end
    local cleared = (lower == "clear" or lower == "remove") and "" or lower:match("^clear%s+(.*)$") or lower:match("^remove%s+(.*)$")
    if cleared then
      local who = text:sub(#text - #cleared + 1)
      if who == "" then
        local k = list.forUnit("target")
        if not k then
          return "your target isn't marked " .. style.word .. ". /ff " .. style.cmd .. " clear <name> clears one by name."
        end
        who = k.name
      end
      local k = list.clear(who)
      if not k then return kos.capitalize(who) .. " isn't marked " .. style.word .. "." end
      return k.name .. " is no longer marked " .. style.word .. "."
    end
    local info = kos.unitInfo("target")
    if info and (Sync.kosKey(info.name) == lower or Sync.kosKey(info.name):match("^(%S+)") == lower) then
      return list.markInfo(info, reason)
    end
    return list.markInfo({ name = kos.capitalize(text) }, reason)
  end
end

-- Why a player can't be marked toxic, or nil: it's you or your guild, or an enemy. Toxic is for players you'd group
-- with (the Director, 18 Dec: "it's more for players who are shitty to group with"); a name alone may be anyone.
function toxic.refused(info)
  local why = kos.refuse(info) or (kos.enemyKnown(info) and "toxic is for players on your side.")
  if why then return "can't mark " .. str(info.name) .. ": " .. why end
end

kos.sideUI(toxic, {
  icon = "Interface\\AddOns\\FantasyForce\\Media\\Toxic", word = "toxic", now = "is now marked toxic", cmd = "toxic",
  label = "Toxic", color = "|cff8cff3a", rgb = { 0.55, 1, 0.23 }, tint = { 0.35, 1, 0.1 }, badge = "the toxic badge",
  -- a mark on an enemy (made by name, or before) stays on the list, and shows nowhere on them
  size = 24, spot = kos.SPOT_LEFT, plateX = 26, friendsOnly = true, refused = toxic.refused,
  -- our "womp womp wooomp" with a sizzle building up to its last beat, and the game's own coughs (chokinggasses_impact_oneshot):
  -- one to open it, fading so it's softer, and two as the last womp dies away (tools/make-toxic-sound.mjs)
  sound = { { "Interface\\AddOns\\FantasyForce\\Media\\Toxic.ogg" }, { 4650556, 0, 350 }, { 4650566, 1.58 }, { 4650564, 1.9 } },
  switch = "toxicAlerts", seen = "toxicSeen",
  near = function(k) toxic.warn(k, "is near") end,
  -- "Marked by Grukka, 2 days ago: ninja looted the Lionheart Helm"
  tooltip = function(tt, k)
    tt:AddLine(toxic.ICON_TEXT .. " Toxic", 0.55, 1, 0.23)
    tt:AddLine("Marked by " .. str(k.by) .. ", " .. H.ago(k.added) .. (str(k.reason) ~= "" and (": " .. k.reason) or ""),
      0.75, 1, 0.6, true)
  end,
})
toxic.GREEN = toxic.color
toxic.WHISPER_EVERY = 300

-- One warning line: "Toxic: Jerk Face (60 Orc Rogue) invited you to a group: ninja looter".
function toxic.warn(k, what)
  print_(toxic.ICON_TEXT .. " " .. toxic.GREEN .. "Toxic:|r " .. kos.describe(k) .. " " .. what
    .. (str(k.reason) ~= "" and (": " .. k.reason) or "") .. gameColor("GRAY", true) .. " (marked by " .. str(k.by) .. ")|r")
end

-- A whisper came from author: warn once every 5 minutes for each toxic player.
function toxic.whispered(author)
  local k = toxic.find(stripRealm(str(author)))
  if not k then return end
  local key, now = Sync.kosKey(k.name), time()
  if toxic.seen[key] and now - toxic.seen[key] < toxic.WHISPER_EVERY then return end
  toxic.seen[key] = now
  toxic.warn(k, "is whispering you")
end

function toxic.invited(name)
  local k = toxic.find(stripRealm(str(name)))
  if not k then return end
  toxic.warn(k, "invited you to a group")
  kos.raidWarning() -- something to decide now
end

-- In your group is near: their sound (the raid warning when it's switched off, as it's more than nearby).
function toxic.groupChanged()
  toxic.groupScan(function(k)
    toxic.warn(k, "is in your group")
    toxic.met(k.name)
    if toxic.alertsOn() then toxic.play() else kos.raidWarning() end
  end)
end

-- The key binding: marks the target toxic.
function FantasyForce_MarkToxic()
  pcall(function()
    print_(toxic.markTarget())
  end)
end
BINDING_NAME_FANTASYFORCE_TOXIC = "Mark target toxic"

-- ------------------------------------------------------------------ GOATED --
-- A GOATED mark (the list and its sharing are in the sharing section): a quality player outside the guild, so the
-- whole guild knows them. Our golden goat (Media\Goat) at the top right of the target and focus portraits, a gold
-- "GOATED" line on the tooltip, and, when one is nearby, a goat bleat (Media\Goat.ogg), one chat line, and the
-- golden goat briefly over their nameplate (3.5s hold + 1.5s smooth fade-out so it isn't distracting).

-- A player who's in the guild (or yours) isn't GOATED: the list is for those outside it.
function goat.refused(info)
  local who = str(info.name)
  if kos.refuse(info) or kos.refuse({ name = names.fullOf(who) }) then
    local guild = myGuild()
    return (who:match("^(%S+)") or who) .. " is in " .. (guild ~= "" and guild or "Fantasy Force") .. " already."
  end
end

kos.sideUI(goat, {
  icon = "Interface\\AddOns\\FantasyForce\\Media\\Goat", word = "GOATED", now = "is now GOATED", cmd = "goat",
  label = "GOATED", color = "|cffffd100", rgb = { 1, 0.82, 0 }, tint = { 1, 0.72, 0.1 }, badge = "the golden goat",
  size = 26, spot = kos.SPOT_RIGHT, plateX = -26, plateHold = 3.5, plateFade = 1.5,
  sound = { { "Interface\\AddOns\\FantasyForce\\Media\\Goat.ogg" } }, switch = "goatAlerts", seen = "goatSeen",
  quietInGroup = true,
  near = function(k)
    local why = str(k.reason):gsub("[%.%s]+$", "")
    print_(goat.ICON_TEXT .. " " .. k.name .. " is GOATED" .. (why ~= "" and (": " .. why) or "")
      .. " (" .. str(k.by) .. ").")
  end,
  refused = goat.refused,
  tooltip = function(tt, k)
    tt:AddLine(goat.ICON_TEXT .. " GOATED" .. (str(k.reason) ~= "" and (": " .. k.reason) or "")
      .. " (" .. str(k.by) .. ")", 1, 0.82, 0, true)
  end,
})

function goat.groupChanged()
  goat.groupScan(goat.spotted)
end

-- The key binding: marks the target GOATED.
function FantasyForce_MarkGoated()
  pcall(function()
    print_(goat.markTarget())
  end)
end
BINDING_NAME_FANTASYFORCE_GOATED = "Mark target GOATED"

-- ----------------------------------------------- the tag menu, "Fantasy Force" --
-- Every mark for one player in one place, set or cleared: in the game's right-click menu where addons may add to it
-- (kos.hookMenus), and on Forever, where they mustn't, in a small menu of our own opened from our button on the
-- target's and focus's portraits (kos.makeMarkButton) or its key binding.
kos.prefix, toxic.prefix, goat.prefix = "k:", "t:", "g:"

-- The Marked tab on a player's mark, typing in its reason box.
function kos.editReason(list, mark)
  panel.open("Kos")
  local w = kosView
  if w.search then try(w.search.SetText, w.search, "") end
  kosView.reveal(list.prefix)
  w.pick, w.keepPick = list.prefix .. Sync.kosKey(mark.name), true
  if w.detail then w.detail.offset = 0 end
  pcall(ui.render, w)
  if w.reasonBox and w.reasonBox:IsShown() then w.reasonBox:SetFocus() end
end

-- What can be done for a player (kos.unitInfo's): { { label, run } }. A mark that's set offers Clear; a guildmate's
-- or your own offers nothing to set, and an enemy no toxic at all.
function kos.menuEntries(info)
  local out = {}
  local function add(label, fn)
    out[#out + 1] = { label = label, run = function() pcall(fn) end }
  end
  local newest, newestList
  for _, t in ipairs({ { kos, "kill on sight", not kos.refuse(info) and kos.enemy(info) },
    { toxic, "toxic", not toxic.refused(info) }, { goat, "GOATED", not goat.refused(info) } }) do
    local list, word, can = t[1], t[2], t[3]
    local m = list.forUnit(nil, info) -- toxic's leaves an enemy's out, marked or not
    if m then
      add("Clear " .. word, function() print_(list.command("clear " .. m.name)) end)
      if not newest or num(m.added, 0) >= num(newest.added, 0) then newest, newestList = m, list end
    elseif can then
      add("Mark " .. word, function()
        local copy = {}
        for f, v in pairs(info) do copy[f] = v end
        print_(list.markInfo(copy))
      end)
    end
  end
  if newest then add("Add a reason...", function() kos.editReason(newestList, newest) end) end
  return out
end

-- ------------------------------------------------------------- our menus --
-- A small list of choices beside what opened it: the tag menu on the portraits (below), an RP situation's lines
-- (RpChat.lua). One part for both. No UIDropDownMenu and no Menu API, so none of the game's menu code runs from ours.
-- Escape closes one (ui.closeOnEscape); so does a fight starting (with the controller interface Escape isn't ours in
-- a fight), and ui.watchMenu.
ui.MENU_W, ui.MENU_ROW, ui.MENU_IDLE = 170, 20, 10

-- While a menu is open: it closes after MENU_IDLE seconds with the mouse off it, or on a click elsewhere. The mouse is
-- only read (no hook on any frame of the game's), and a press on the button that opened it is left to that button's
-- own click, which closes it.
function ui.watchMenu(f, elapsed)
  local down = try(IsMouseButtonDown) and true or false
  local pressed = down and not f.down
  f.down = down
  if try(f.IsMouseOver, f) then
    f.idle = 0
    return
  end
  f.idle = f.idle + (elapsed or 0)
  if f.idle >= ui.MENU_IDLE or pressed and not (f.opener and try(f.opener.IsMouseOver, f.opener)) then f:Hide() end
end

-- A menu frame of our own, named name (nil where it can't be made), its title at the top.
function ui.menuFrame(name, title)
  local f = newFrame("Frame", name, UIParent)
  if not f then return nil end
  try(f.SetFrameStrata, f, "DIALOG")
  try(f.SetClampedToScreen, f, true)
  try(f.EnableMouse, f, true)
  local edge = f:CreateTexture(nil, "BACKGROUND")
  edge:SetAllPoints()
  H.setColor(edge, 0.55, 0.45, 0.2, 1)
  local bg = f:CreateTexture(nil, "BORDER")
  bg:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  H.setColor(bg, 0.06, 0.05, 0.04, 0.96)
  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -7)
  f.title:SetText(title or "Fantasy Force")
  f.buttons = {}
  f:SetScript("OnShow", function() end)
  f:SetScript("OnHide", H.hideTooltip)
  ui.closeOnEscape(f)
  pcall(f.RegisterEvent, f, "PLAYER_REGEN_DISABLED")
  f:SetScript("OnEvent", function(self) self:Hide() end)
  f:SetScript("OnUpdate", ui.watchMenu) -- runs only while it's shown
  ui.addDropShadow(f, { pad = 18, oy = -4, alpha = 0.60 })
  f:Hide()
  return f
end

function ui.menuRow(f, i)
  local b = f.buttons[i]
  if b then return b end
  b = newFrame("Button", nil, f)
  if not b then return nil end
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  H.setColor(hl, 1, 0.82, 0, 0.2)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  -- What the row does runs first, then the menu closes (unless what it did opened it again). Closing first ran the
  -- menu's OnHide inside the click (the tooltip's hide, and on the controller interface our Escape binding's change),
  -- and the game then blocked a chat line sent after it: an RP line picked from the picker failed with
  -- "Interface action failed because of an AddOn" (UNKNOWN()).
  b:SetScript("OnClick", function()
    local run, opened = b.run, f.opened
    if run then pcall(run) end
    if f.opened == opened then f:Hide() end
  end)
  f.buttons[i] = b
  return b
end

-- Opens menu f beside anchor with entries { label, run, wrap } for owner (what it's for: a unit, a situation): one
-- row each, MENU_ROW tall, or as tall as its text for a wrapped one. width: the menu's (MENU_W); title: a new title.
-- False with nothing to show.
function ui.openMenu(f, entries, anchor, owner, width, title)
  if not f or #entries == 0 then return false end
  width = width or ui.MENU_W
  if title then f.title:SetText(title) end
  local y = -22
  for i, e in ipairs(entries) do
    local b = ui.menuRow(f, i)
    if b then
      b.run = e.run
      local fs, h = b.text, ui.MENU_ROW
      fs:ClearAllPoints()
      if e.wrap then
        fs:SetPoint("TOPLEFT", b, "TOPLEFT", 6, -4)
        fs:SetWidth(width - 16)
        fs:SetJustifyH("LEFT")
        try(fs.SetWordWrap, fs, true)
        fs:SetText(e.label)
        h = math.max(h, num(try(fs.GetStringHeight, fs), 12) + 8)
      else
        fs:SetPoint("LEFT", b, "LEFT", 6, 0)
        fs:SetWidth(0)
        fs:SetText(e.label)
      end
      b:SetSize(width - 4, h)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", f, "TOPLEFT", 2, y)
      y = y - h
      b:Show()
    end
  end
  for i = #entries + 1, #f.buttons do f.buttons[i]:Hide() end
  f:SetSize(width, 2 - y)
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", anchor or UIParent, anchor and "TOPRIGHT" or "CENTER", 4, 0)
  f.owner, f.opener, f.idle = owner, anchor, 0
  f.opened = (f.opened or 0) + 1 -- each opening counted: a row's click closes the menu only if it didn't open it again
  f.down = try(IsMouseButtonDown) and true or false -- a button already held is no click
  H.hideTooltip()
  f:Show()
  return true
end

-- Whether menu f is open for owner (a second click on what opened it closes it).
function ui.menuOpenFor(f, owner)
  return f and f:IsShown() and f.owner == owner or false
end

-- The tag menu: the shared menu (false where it can't be made).
function kos.menuFrame()
  if kos.menu == nil then kos.menu = ui.menuFrame("FantasyForceTagMenu", "Fantasy Force") or false end
  return kos.menu or nil
end

function kos.openMenu(unit, anchor)
  local info = kos.unitInfo(unit)
  return ui.openMenu(kos.menuFrame(), info and kos.menuEntries(info) or {}, anchor, unit)
end

-- A second click (or key press) on what opened it closes it.
function kos.toggleMenu(unit, anchor)
  if ui.menuOpenFor(kos.menu, unit) then
    kos.menu:Hide()
    return true
  end
  return kos.openMenu(unit, anchor)
end

-- The target (or focus) changed: the menu was for whoever it was.
function kos.targetMoved(unit)
  if ui.menuOpenFor(kos.menu, unit) then kos.menu:Hide() end
end

-- The key binding: the tag menu for your target.
function FantasyForce_TagMenu()
  pcall(function()
    local b = kos.frames.target
    if not kos.toggleMenu("target", b and (b.markButton or b.host) or nil) then
      -- why not: nobody there, or what kos.refuse says of them (you, a guildmate)
      local info = kos.unitInfo("target")
      print_(not info and "target a player outside the guild first." or kos.refuse(info)
        or "the tag menu can't open here.")
    end
  end)
end
BINDING_NAME_FANTASYFORCE_TAGMENU = "Tag menu for target"

-- ------------------------------------------------------ the box that asks why --
-- A mark button on a portrait (kos.makeMarkButton: the skull, the toxic badge's, the goat) opens our own small box
-- beside the portrait, in the game's dialog look: "Toxic: Rauffle", one line to type why in (optional, and typed in at
-- once), Mark and Cancel. Enter marks, Escape cancels. A mark already set opens it with its reason: Save a new one, or
-- Clear the mark. It marks and clears with the Marked tab's own calls, so the guild gets it the same way. Our own frame
-- and plain buttons, never the game's popups or its Escape list: it works in a fight and with a controller. In a fight
-- the line isn't typed in by itself, and a fight starting takes the typing away, so the keys stay the game's.
kos.BOX_W, kos.BOX_H = 260, 102

function kos.boxFrame()
  if kos.box ~= nil then return kos.box or nil end
  local f = newFrame("Frame", "FantasyForceMarkBox", UIParent, "BackdropTemplate")
    or newFrame("Frame", "FantasyForceMarkBox", UIParent)
  kos.box = f or false
  if not f then return nil end
  f:SetSize(kos.BOX_W, kos.BOX_H)
  try(f.SetFrameStrata, f, "DIALOG")
  try(f.SetClampedToScreen, f, true)
  try(f.EnableMouse, f, true)
  if f.SetBackdrop then
    pcall(f.SetBackdrop, f, { bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border", tile = true, tileSize = 32, edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 } })
  else
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    H.setColor(bg, 0.05, 0.04, 0.03, 0.94)
  end
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetSize(24, 24)
  f.icon:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -11)
  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  f.title:SetPoint("LEFT", f.icon, "RIGHT", 7, 0)
  f.title:SetWidth(kos.BOX_W - 66)
  f.title:SetJustifyH("LEFT")
  try(f.title.SetWordWrap, f.title, false)
  f.edit = ui.inputBox(f, 22, -42, kos.BOX_W - 40, Sync and Sync.NOTE_MAX or 60)
  if f.edit then
    f.hint = f.edit:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.hint:SetPoint("LEFT", f.edit, "LEFT", 1, 0)
    f.hint:SetText("Why? (optional)")
    f.edit:SetScript("OnTextChanged", function(self)
      if str(self:GetText()) == "" then f.hint:Show() else f.hint:Hide() end
    end)
    f.edit:SetScript("OnEnterPressed", function() pcall(kos.boxDone, f) end)
    f.edit:SetScript("OnEscapePressed", function() f:Hide() end)
  end
  f.ok = ui.button(f, 0, -70, 80, "Mark", function() kos.boxDone(f) end)
  f.clear = ui.button(f, 0, -70, 80, "Clear", function() kos.boxClear(f) end)
  f.cancel = ui.button(f, 0, -70, 80, "Cancel", function() f:Hide() end)
  f:SetScript("OnHide", function(self)
    if self.edit then try(self.edit.ClearFocus, self.edit) end
    self.list, self.info, self.unit, self.mark = nil, nil, nil, nil
  end)
  -- Escape with the line not typed in: on Forever a binding of ours while it's open (ui.closeOnEscape); elsewhere that
  -- would mean writing our name into the game's Escape list, so there Cancel (or the button again) closes it
  if ui.padClient() then ui.closeOnEscape(f) end
  pcall(f.RegisterEvent, f, "PLAYER_REGEN_DISABLED")
  f:SetScript("OnEvent", function(self) if self.edit then try(self.edit.ClearFocus, self.edit) end end)
  f:Hide()
  return f
end

-- The box beside a unit frame's portrait, past the icons on its right: placed once on UIParent from where the portrait
-- is now (never anchored to the game's frame), else above the middle of the screen.
function kos.boxPlace(f, unit)
  f:ClearAllPoints()
  local host = _G[kos.UNIT_FRAMES[unit] or ""]
  local p = type(host) == "table" and kos.portraitOf(host) or nil
  local right, top = p and num(try(p.GetRight, p), 0) or 0, p and num(try(p.GetTop, p), 0) or 0
  local s = p and num(try(host.GetEffectiveScale, host), 0) or 0
  local u = num(try(UIParent.GetEffectiveScale, UIParent), 0)
  if right > 0 and s > 0 and u > 0 then
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", right * s / u + 26, top * s / u + 12)
  else
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 140)
  end
end

-- Opens the box for a list's mark on the player in unit (kos, toxic or goat). False when there's nobody to mark.
function kos.openBox(list, unit)
  local info = kos.unitInfo(unit)
  if not info or info.me then return false end
  local mark = list.find(info.name, info.class, info.guid)
  if not mark then
    local why = list == goat and goat.refused(info) or kos.refuse(info)
    if why then
      print_(list == goat and why or ("can't mark " .. info.name .. ": " .. why))
      return false
    end
  end
  local f = kos.boxFrame()
  if not f then return false end
  local copy = {}
  for k, v in pairs(info) do copy[k] = v end
  f.list, f.info, f.unit, f.mark = list, copy, unit, mark and mark.name or nil
  f.icon:SetTexture(list == kos and mark and kos.iconOf(mark) or list.ICON)
  f.title:SetText(list.label .. ": " .. (info.name:match("^(%S+)") or info.name))
  -- Mark and Cancel, or Save, Clear and Cancel, in the middle
  local row = mark and { f.ok, f.clear, f.cancel } or { f.ok, f.cancel }
  local w, gap = mark and 74 or 84, 8
  local x = floor((kos.BOX_W - (#row * w + (#row - 1) * gap)) / 2)
  for _, b in ipairs(row) do
    b:SetWidth(w)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", f, "TOPLEFT", x, -68)
    x = x + w + gap
  end
  if f.clear then if mark then f.clear:Show() else f.clear:Hide() end end
  if f.ok then f.ok:SetText(mark and "Save" or "Mark") end
  if f.edit then f.edit:SetText(mark and str(mark.reason) or "") end
  kos.boxPlace(f, unit)
  H.hideTooltip()
  f:Show()
  if f.edit and not try(InCombatLockdown) then f.edit:SetFocus() end
  return true
end

-- A second click on the button that opened it closes it; another button's click opens it for that mark.
function kos.toggleBox(list, unit)
  local f = kos.box
  if f and f:IsShown() and f.list == list and f.unit == unit then
    f:Hide()
    return true
  end
  return kos.openBox(list, unit)
end

-- Mark (or Save): the same as the Marked tab's buttons and its reason box. A reason that hasn't changed sends nothing.
function kos.boxDone(f)
  local list, info = f.list, f.info
  if not list or not info then return f:Hide() end
  local text = f.edit and str(f.edit:GetText()) or ""
  local now = f.mark and list.marks()[Sync.kosKey(f.mark)]
  f:Hide()
  if type(now) == "table" and now.state ~= "cleared" then
    if str(now.reason) == Sync.cleanNote(text) then return end
    print_(list.markInfo({ name = now.name }, text))
    return
  end
  print_(list.markInfo(info, text))
end

function kos.boxClear(f)
  local list, name = f.list, f.mark
  f:Hide()
  if list and name then print_(list.command("clear " .. name)) end
end

-- The target (or focus) is someone else now, or nobody (info: kos.unitInfo's, false for nobody): the box was for
-- whoever it was.
function kos.boxMoved(unit, info)
  local f = kos.box
  if not (f and f:IsShown() and f.unit == unit) then return end
  if not info or Sync.kosKey(info.name) ~= Sync.kosKey(f.info.name) then f:Hide() end
end

-- ---------------------------------------------------------- the Marked tab --
-- Who attacked you this session and isn't marked, then everyone marked, newest first; the picked one on the right,
-- with what can be done (all by plain clicks, so a controller can too). The header's three icons filter the lists:
-- none picked shows all, else only the picked ones (and with the skull, attackers: they're kill-on-sight candidates).

-- The filters, in the lists' order, keyed as their rows' keys start; word: in the footer, command: how to mark.
kosView.FILTERS = {
  { key = "k", button = "markButton", list = kos, title = "Kill on sight", word = "kill on sight",
    players = "kill-on-sight players, and who attacked you", command = "/ff kos" },
  { key = "t", button = "toxicButton", list = toxic, title = "Toxic", word = "toxic",
    players = "toxic players", command = "/ff toxic" },
  { key = "g", button = "goatButton", list = goat, title = "GOATED", word = "GOATED",
    players = "GOATED players", command = "/ff goat" },
}
kosView.only = {} -- the picked filters, by key

function kosView.shows(key)
  return next(kosView.only) == nil or kosView.only[key] == true
end

-- The filters are kept in FantasyForceDB.windows, as the Guild tab's are.
function kosView.remember()
  local t = {}
  for k in pairs(kosView.only) do t[k] = true end
  ui.state().kosFilters = next(t) ~= nil and t or nil
end

function kosView.restore()
  local saved = ui.state().kosFilters
  kosView.only = {}
  for _, f in ipairs(kosView.FILTERS) do
    if type(saved) == "table" and saved[f.key] then kosView.only[f.key] = true end
  end
end

-- A player about to be picked must be listed: their list joins a filter that leaves it out.
function kosView.reveal(prefix)
  local key = prefix:sub(1, 1)
  if kosView.shows(key) then return end
  kosView.only[key] = true
  kosView.remember()
end

-- "Showing toxic and GOATED only", nil with no filter.
function kosView.filterText()
  if next(kosView.only) == nil then return nil end
  local words = {}
  for _, f in ipairs(kosView.FILTERS) do
    if kosView.only[f.key] then
      if f.key == "k" then words[#words + 1] = "attackers" end
      words[#words + 1] = f.word
    end
  end
  local last = table.remove(words)
  return "Showing " .. (#words > 0 and (table.concat(words, ", ") .. " and ") or "") .. last .. " only"
end

-- The marks in force matching a search, newest first.
function kosView.marks(search)
  local out = {}
  for _, k in pairs(kos.marks()) do
    if type(k) == "table" and k.state == "kos" then
      local hay = (str(k.name) .. " " .. str(k.guild) .. " " .. str(k.reason) .. " " .. str(k.by) .. " "
        .. ui.className(k.class or "")):lower()
      if search == "" or hay:find(search, 1, true) then out[#out + 1] = k end
    end
  end
  table.sort(out, function(a, b)
    if num(a.added, 0) ~= num(b.added, 0) then return num(a.added, 0) > num(b.added, 0) end
    return a.name < b.name
  end)
  return out
end

function kosView.build(w)
  local search = searchText(w)
  local out = { rows = {}, filters = {}, empty = "Nobody is kill on sight yet.\n\nTarget an enemy player and type "
    .. "/ff kos, or click the skull on their portrait. When one attacks you, a notice offers Mark KOS." }
  w.entries = {} -- every entry by key, those under a folded heading too (the picked one stays picked)
  local function section(title, key, entries)
    if #entries == 0 or not kosView.shows(key:sub(-1) == "a" and "k" or key:sub(-1)) then return end
    out.rows[#out.rows + 1] = { header = true, cat = title, count = #entries, collapsed = w.collapsed[title], key = key }
    for _, e in ipairs(entries) do
      w.entries[e.key] = e
      if not w.collapsed[title] then out.rows[#out.rows + 1] = e end
    end
  end
  local fresh = {}
  for _, a in ipairs(kos.attackers) do
    if not kos.find(a.name, a.class, a.guid) and (search == "" or a.name:lower():find(search, 1, true)) then
      fresh[#fresh + 1] = { attacker = a, key = "a:" .. (a.guid or a.name) }
    end
  end
  section("Attacked you", "h:a", fresh)
  local marked = {}
  for _, k in ipairs(kosView.marks(search)) do marked[#marked + 1] = { mark = k, key = "k:" .. Sync.kosKey(k.name) } end
  section("Kill on sight", "h:k", marked)
  local tox = {}
  for _, k in ipairs(toxic.list(search)) do tox[#tox + 1] = { toxic = k, key = "t:" .. Sync.kosKey(k.name) } end
  section("Toxic", "h:t", tox)
  local goats = {}
  for _, k in ipairs(goat.list(search)) do goats[#goats + 1] = { goat = k, key = "g:" .. Sync.kosKey(k.name) } end
  section("GOATED", "h:g", goats)
  local filtered = kosView.filterText()
  if filtered then
    local commands = {}
    for _, f in ipairs(kosView.FILTERS) do
      if kosView.only[f.key] then commands[#commands + 1] = f.command end
    end
    out.empty = filtered .. ".\n\nNobody to show. Target a player and type " .. table.concat(commands, " or ")
      .. ", or click a lit icon above to take its filter off."
  end
  if #out.rows == 0 and search ~= "" then out.empty = "Nothing matches." .. (filtered and ("\n" .. filtered .. ".") or "") end
  local total, toxicCount = kos.index().count, toxic.index().count
  out.footer = (filtered and (filtered .. ".  ") or "") .. total .. (total == 1 and " player" or " players")
    .. " kill on sight, " .. toxicCount .. " toxic, " .. goat.index().count .. " GOATED, shared with the guild."
  return out
end

-- A row's list (nil for an attacker) and its player.
function kosView.entry(d)
  if d.mark then return kos, d.mark end
  if d.toxic then return toxic, d.toxic end
  if d.goat then return goat, d.goat end
  return nil, d.attacker
end

function kosView.fill(w, row, d)
  try(row.icon.SetTexCoord, row.icon, 0, 1, 0, 1)
  if d.header then return ui.fillHeader(row, d) end
  local list, p = kosView.entry(d)
  local side = (d.toxic or d.goat) and list
  row.icon:ClearAllPoints()
  row.icon:SetPoint("LEFT", row, "LEFT", 14, 0)
  row.label:SetTextColor(gameColor("HIGHLIGHT"))
  row.picked = w.pick == d.key
  ui.classTexture(row.icon, p.class)
  if not p.class then row.icon:SetTexture(d.mark and kos.iconOf(p) or side and side.ICON or QUESTION_ICON) end
  local name = (p.class and ui.nameHex(p.class) or "") .. p.name .. (p.class and "|r" or "")
  if d.mark and kos.dread(p) then name = kos.ICON_DREAD_TEXT .. " " .. name end
  if side then name = side.ICON_TEXT .. " " .. name end
  if p.guild then name = name .. ui.quiet(true) .. "  <" .. p.guild .. ">|r" end
  row.label:SetText(name)
  -- the reason, or when it has none who marked them and when (the pane says all of it)
  local when = ui.quiet(true) .. str(p.by) .. ", " .. kos.when(p.added) .. "|r"
  if side then
    row.right:SetText(str(p.reason) ~= "" and (ui.legibleCode(side.color) .. p.reason .. "|r") or when)
  elseif d.mark then
    local n = kos.kills(p)
    local kills = n > 0 and (ui.legibleCode(kos.RED) .. n .. (n == 1 and " kill" or " kills") .. "|r  ") or ""
    row.right:SetText(kills .. (str(p.reason) ~= "" and p.reason or when))
  else
    row.right:SetText(ui.quiet(true) .. (p.killed and "killed you " or "attacked you ") .. kos.when(p.at) .. "|r")
  end
end

function kosView.enter(w, row, d)
  local tt = GameTooltip
  if not tt or d.header then return end
  local list, p = kosView.entry(d)
  try(tt.SetOwner, tt, row, "ANCHOR_RIGHT")
  try(tt.SetText, tt, kos.describe(p))
  if d.toxic or d.goat then
    try(tt.AddLine, tt, list.ICON_TEXT .. " " .. list.label, list.rgb[1], list.rgb[2], list.rgb[3])
    try(tt.AddLine, tt, "Marked by " .. str(p.by) .. ", " .. kos.when(p.added), gameColor("HIGHLIGHT"))
    if str(p.reason) ~= "" then try(tt.AddLine, tt, p.reason, gameColor("NORMAL")) end
    try(tt.AddLine, tt, d.goat and "A goat bleats when they're near."
      or "You're warned when they whisper you, invite you or join your group.", gameColor("GRAY"))
  elseif d.mark then
    try(tt.AddLine, tt, "Kill on sight", 1, 0.19, 0.19)
    try(tt.AddLine, tt, "Marked by " .. str(p.by) .. ", " .. kos.when(p.added), gameColor("HIGHLIGHT"))
    if str(p.reason) ~= "" then try(tt.AddLine, tt, p.reason, gameColor("NORMAL")) end
    local kills = kos.killsLine(p, true)
    if kills then try(tt.AddLine, tt, kills, 1, 0.6, 0.6, true) end
    if not kos.dread(p) then
      try(tt.AddLine, tt, "The dread skull at " .. kos.DREAD_KILLS .. " kills", gameColor("GRAY"))
    end
  else
    local times = num(p.kills, 0) > 1 and (" (" .. p.kills .. " times)") or ""
    try(tt.AddLine, tt, (p.killed and "Killed you " or "Attacked you ") .. kos.when(p.at) .. times, gameColor("HIGHLIGHT"))
  end
  try(tt.Show, tt)
end

-- A click picks a player for the pane, or folds a heading.
function kosView.click(w, d)
  if d.header then return ui.toggleHeader(w, d) end
  H.hideTooltip()
  ui.setPick(w, d.key)
end

function kosView.isEmpty() return kos.index().count == 0 and toxic.index().count == 0 and goat.index().count == 0 end

-- Picks the row the player now has (their mark's, or their attacker's) and redraws.
function kosView.pickPlayer(w, prefix, name)
  kosView.reveal(prefix)
  w.pick = prefix .. Sync.kosKey(name)
  w.keepPick = true
  pcall(ui.render, w)
end

-- The pane's buttons.
function kosView.markKos(w, p)
  print_(kos.markInfo(p))
  kosView.pickPlayer(w, "k:", p.name)
end

function kosView.clear(w, p, list)
  print_(list.command("clear " .. p.name))
  pcall(ui.render, w)
end

-- Enter in the reason box: the same as /ff kos <name> - <reason> (or /ff toxic), for the guild.
function kosView.saveReason(w, text)
  local d = w.reasonBox.entry
  if not d then return end
  local list, p = kosView.entry(d)
  local now = list.marks()[Sync.kosKey(p.name)]
  if type(now) ~= "table" or now.state == "cleared" or str(now.reason) == Sync.cleanNote(text) then return end
  print_(list.markInfo({ name = now.name }, text))
  pcall(ui.render, w)
end

-- The picked player for the pane (ui.drawDetail's shape); reasonRow is the line the reason box lies over.
function kosView.describe(w, d)
  local list, p = kosView.entry(d)
  local who = kos.describe(p, true):sub(#p.name + 1):gsub("^ %(", ""):gsub("%)$", "")
  local lines = {}
  local function add(line) lines[#lines + 1] = line end
  local function button(label, tip, onClick) -- as wide as the pane's lines
    add({ text = "", button = { label = label, width = 228, tip = tip, onClick = onClick } })
  end
  local top = { name = (p.class and ui.nameHex(p.class) or "") .. p.name .. (p.class and "|r" or ""),
    sub = who ~= "" and who or "Player", lines = lines }
  if d.attacker then
    top.icon = "Interface\\Icons\\Ability_DualWield"
    local times = num(p.kills, 0) > 1 and (" (" .. p.kills .. " times)") or ""
    add({ text = (p.killed and (ui.legibleCode(kos.RED) .. "Killed you|r ") or "Attacked you ") .. kos.when(p.at) .. times })
    -- never toxic: they're an enemy, and toxic is for players on your side
    button("Mark kill on sight", "The skull on their portrait and nameplate, for everyone in the guild.",
      function() kosView.markKos(w, p) end)
    return top
  end
  local function title(l) return ui.legibleCode(l == kos and kos.RED or l.color) .. (l == kos and "Kill on sight" or l.label) .. "|r" end
  top.icon = d.mark and kos.iconOf(p) or list.ICON
  -- the mark, and Clear beside it
  add({ text = title(list), button = { label = "Clear", tip = "Take the mark off for the whole guild.",
    onClick = function() kosView.clear(w, p, list) end } })
  add({ text = "Marked by " .. str(p.by) })
  add({ text = kos.when(p.added), color = "GRAY" })
  add({ head = true, text = "Reason" })
  add({ text = "" })
  top.reasonRow = #lines
  add({ text = "Press Enter to save it for the guild.", color = "GRAY" })
  local n = d.mark and kos.kills(p) or 0
  if n > 0 then
    add({ head = true, text = "Kills by guildmates", b = tostring(n) })
    local list = {}
    for name, c in pairs(Sync.cleanKills(p.kills)) do list[#list + 1] = { name = name, n = c } end
    table.sort(list, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
    for i, e in ipairs(list) do
      if i > 5 then add({ text = "and " .. (#list - 5) .. " more", color = "GRAY" }) break end
      add({ text = e.name, b = tostring(e.n) })
    end
  end
  -- the player's marks on the other lists (two members may disagree), each with who made it
  for _, other in ipairs({ kos, toxic, goat }) do
    local m = other ~= list and other.find(p.name, p.class, p.guid)
    if m then
      add({ text = title(other) })
      add({ text = "Marked by " .. str(m.by) })
      if str(m.reason) ~= "" then add({ text = m.reason, color = "GRAY" }) end
    end
  end
  return top
end

-- The reason box over its line of the pane. What's being typed is left alone until another player is picked.
function kosView.placeReason(w, d, top)
  local box = w.reasonBox
  if not box then return end
  local line = top and top.reasonRow and w.detail.lines[top.reasonRow - w.detail.offset]
  if not line then
    box:ClearFocus()
    box:Hide()
    box.entry, box.key = nil, nil
    return
  end
  if box.key ~= d.key then box:ClearFocus() end
  box.entry, box.key = d, d.key
  box:ClearAllPoints()
  box:SetPoint("TOPLEFT", line.text, "TOPLEFT", 6, 4)
  local _, p = kosView.entry(d)
  if not box:HasFocus() then box:SetText(str(p.reason)) end
  box:Show()
end

-- After each redraw: the picked player (else the first one listed), in the pane.
function kosView.after(w, data)
  local d = w.pick and w.entries[w.pick]
  if not d then
    for _, r in ipairs(data.rows) do
      if not r.header then d = r break end
    end
  end
  local key = d and d.key or nil
  if key ~= w.pick then
    w.pick = key
    ui.draw(w)
  end
  w.shown = d
  ui.drawDetail(w, d and kosView.describe(w, d) or nil, #data.rows == 0 and "" or "Pick a player.")
  kosView.drawFilters()
end

-- The reason box goes with its line, when the pane scrolls too.
function kosView.drewDetail(w, top) kosView.placeReason(w, w.shown, top) end

-- A picked filter is bright and ringed, the others dim (never greyed: they're always clickable).
function kosView.drawFilters()
  for _, f in ipairs(kosView.FILTERS) do
    local b = kosView[f.button]
    if b then
      ui.setToggle(b, kosView.only[f.key], false)
      try(b.icon.SetAlpha, b.icon, b.on and 1 or 0.45)
    end
  end
end

-- What a click on a filter does, for its tooltip.
function kosView.filterTip(f)
  local only = kosView.only
  if next(only) == nil then return "Show only " .. f.players .. ". Click again to show all." end
  if not only[f.key] then return "Also show " .. f.players .. "." end
  for key in pairs(only) do
    if key ~= f.key then return "Stop showing " .. f.players .. "." end
  end
  return "Showing only " .. f.players .. ". Click to show all."
end

function kosView.make(w, host)
  ui.makeDetail(w, host)
  ui.makeAreas(w, host)
  w.collapsed = w.collapsed or {}
  kosView.restore()
  -- the list's labels, over what its rows say on the left and on the right
  local right = w.width - w.rightInset
  for i, label in ipairs({ "Player", "Reason" }) do
    local fs = ui.quietText(host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
    if i == 1 then fs:SetPoint("LEFT", host, "TOPLEFT", w.left + 8, ui.HEADER_Y - 11)
    else
      fs:SetPoint("RIGHT", host, "TOPLEFT", right - 4, ui.HEADER_Y - 11)
      w.reasonLabel = fs
    end
    fs:SetText(label)
  end
  -- the filters at the toolbar's right end
  local x = { g = right - 62, k = right - 35, t = right - 8 }
  for _, f in ipairs(kosView.FILTERS) do
    local b = ui.toggleIcon(host, 20, function(t) t:SetTexture(f.list.ICON) end, f.title,
      function() return kosView.filterTip(f) end, function()
        kosView.only[f.key] = not kosView.only[f.key] or nil
        kosView.remember()
        w.offset = 0
        pcall(ui.render, w)
      end)
    if b then b:SetPoint("TOPLEFT", host, "TOPLEFT", x[f.key], -5) end
    w[f.button] = b
  end
  w.reasonBox = ui.inputBox(host, 0, 0, 214, Sync and Sync.NOTE_MAX or 60)
  if w.reasonBox then
    w.reasonBox:SetScript("OnEnterPressed", function(self)
      local text = self:GetText()
      self:ClearFocus()
      kosView.saveReason(w, text)
    end)
    w.reasonBox:SetScript("OnEscapePressed", function(self)
      self:ClearFocus()
      pcall(ui.render, w)
    end)
    w.reasonBox:Hide()
  end
end

function kosView.onLayout(w)
  local host = w.frame
  if not host then return end
  local right = w.width - w.rightInset
  local extra = math.max(0, w.width - 748)
  w.nameWidth = 260 + floor(extra * 0.5)
  if w.search then w.search:SetWidth(200 + math.min(80, floor(extra * 0.35))) end
  if w.reasonLabel then
    w.reasonLabel:ClearAllPoints()
    w.reasonLabel:SetPoint("RIGHT", host, "TOPLEFT", right - 4, ui.HEADER_Y - 11)
  end
  local x = { g = right - 62, k = right - 35, t = right - 8 }
  for _, f in ipairs(kosView.FILTERS) do
    local b = w[f.button]
    if b then
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", host, "TOPLEFT", x[f.key], -5)
    end
  end
  if w.reasonBox then w.reasonBox:SetWidth((w.detail and w.detail.innerW or 228) - 14) end
end

-- Kill on sight's own events, on a frame of their own so the combat log (many events a second in a fight) is
-- looked at by one cheap check and never goes through the main handler below.
kos.events = CreateFrame and CreateFrame("Frame") or nil
if kos.events then
  local ev = kos.events
  for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "NAME_PLATE_UNIT_ADDED",
    "NAME_PLATE_UNIT_REMOVED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_DEAD", "DUEL_REQUESTED", "DUEL_FINISHED",
    "CHAT_MSG_WHISPER", "PARTY_INVITE_REQUEST", "GROUP_ROSTER_UPDATE", -- for toxic and GOATED marks
    "UPDATE_MOUSEOVER_UNIT", "PARTY_KILL" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  -- The combat log, only on a game that still lets addons read it. The newer engine (the one with secret values,
  -- issecretvalue) forbids it, and asking for it there brings up the game's "blocked from an action only available
  -- to the Blizzard UI" box at login; there attackers are found the other way (kos.hurt).
  if type(issecretvalue) ~= "function" and type(CombatLogGetCurrentEventInfo) == "function" then
    pcall(ev.RegisterEvent, ev, "COMBAT_LOG_EVENT_UNFILTERED")
  end
  -- the player's own hits only, where the client can filter by unit
  if not (ev.RegisterUnitEvent and pcall(ev.RegisterUnitEvent, ev, "UNIT_COMBAT", "player")) then
    pcall(ev.RegisterEvent, ev, "UNIT_COMBAT")
  end
  local groupSoon = share.throttled(3, function()
    pcall(toxic.groupChanged)
    pcall(goat.groupChanged)
  end)
  ev:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
      pcall(kos.combatLog)
    elseif event == "PARTY_KILL" then
      pcall(kos.partyKill, arg1, arg2)
    elseif event == "UNIT_COMBAT" then
      local isSec = type(issecretvalue) == "function" and issecretvalue
      if not (isSec and (isSec(arg1) or isSec(arg2))) and arg1 == "player" and arg2 ~= "HEAL" then pcall(kos.hurt) end
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
      pcall(toxic.seeUnit, "mouseover")
      pcall(goat.seeUnit, "mouseover")
    elseif event == "PLAYER_TARGET_CHANGED" then
      pcall(kos.targetMoved, "target")
      pcall(kos.updateUnit, "target")
    elseif event == "PLAYER_FOCUS_CHANGED" then
      pcall(kos.targetMoved, "focus")
      pcall(kos.updateUnit, "focus")
    elseif event == "NAME_PLATE_UNIT_ADDED" then
      pcall(kos.plateAdded, arg1)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
      pcall(kos.plateRemoved, arg1)
    elseif event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
      pcall(kos.refresh)
    elseif event == "PLAYER_DEAD" then
      pcall(kos.died)
    elseif event == "DUEL_REQUESTED" then
      kos.dueling = time()
    elseif event == "DUEL_FINISHED" then
      kos.dueling = nil
    elseif event == "CHAT_MSG_WHISPER" then
      pcall(toxic.whispered, arg2)
    elseif event == "PARTY_INVITE_REQUEST" then
      pcall(toxic.invited, arg1)
    elseif event == "GROUP_ROSTER_UPDATE" then
      groupSoon()
    elseif event == "PLAYER_LOGIN" then
      kos.guid = nil
      pcall(kos.hookMenus)
      pcall(goat.initGroup)
    end
  end)
end

-- ----------------------------------------------------------------- events --

local frame = CreateFrame and CreateFrame("Frame") or nil
local function initEvents()
  if not frame then return end
  local events = {
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED",
    "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "CHARACTER_POINTS_CHANGED",
    "PLAYER_GUILD_UPDATE", "GUILD_ROSTER_UPDATE", "PLAYER_LOGOUT",
    "GUILDBANKFRAME_OPENED", "GUILDBANKBAGSLOTS_CHANGED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "BAG_UPDATE_DELAYED",
    "PLAYERBANKSLOTS_CHANGED", "PLAYERREAGENTBANKSLOTS_CHANGED",
    "ZONE_CHANGED_NEW_AREA", "GROUP_ROSTER_UPDATE", "RAID_ROSTER_UPDATE",
    "ENCOUNTER_END", "BOSS_KILL", "CHAT_MSG_LOOT",
    "CHAT_MSG_ADDON", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT", "SPELL_DATA_LOAD_RESULT",
    "PLAYER_REGEN_ENABLED",
  }
  -- level and profession skills: what mains and alts share
  local function sharedSkills()
    local rec = initDB().characters[readName()]
    local parts = { tostring(rec and rec.level) }
    for _, p in ipairs(rec and rec.professions or {}) do parts[#parts + 1] = str(p.name) .. ":" .. tostring(p.skill) end
    return table.concat(parts, ",")
  end
  -- weapon skills and talents change all the time in a fight: recorded at most every 5 s, and passed on only
  -- when what's shared changed
  local characterSoon = share.throttled(5, function()
    local before = sharedSkills()
    recordCharacter()
    if sharedSkills() ~= before then onDataChanged() end
  end)
  local attendanceSoon = share.throttled(5, snapshotRaid)
  local rosterRedrawSoon = share.throttled(3, redrawSoon)

  for ev in pairs(RECIPE_EVENTS) do events[#events + 1] = ev end
  for _, ev in ipairs(events) do
    -- An event unknown to this client must not break loading.
    pcall(frame.RegisterEvent, frame, ev)
  end

  frame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4, arg5)
    if event == "CHAT_MSG_ADDON" then
      -- every addon's guild and raid messages come here: ours are picked out first thing
      pcall(share.onAddonMessage, arg1, arg2, arg3, arg4)
      return true
    end
    local ok = pcall(function()
      if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        loggedIn = true
        share.onLogin()
        pcall(ui.makeMinimap)
        recordCharacter()
        requestRoster()
        startTicker()
        snapshotRaid()
        if event == "PLAYER_LOGIN" then lastBagRecord = time() recordAltBank(false) end
        if event == "PLAYER_ENTERING_WORLD" and not asks.loginNotifyScheduled then
          asks.loginNotifyScheduled = true
          after(2.5, function() pcall(asks.loginNotify) end)
        end
      elseif event == "GUILDBANKFRAME_OPENED" then
        queryGuildBankTabs()
        recordGuildBank()
      elseif event == "GUILDBANKBAGSLOTS_CHANGED" then
        recordGuildBank()
      elseif event == "BANKFRAME_OPENED" then
        share.bankOpen = true
        recordAltBank(true)
      elseif event == "BANKFRAME_CLOSED" then
        share.bankOpen = false
      elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYERBANKSLOTS_CHANGED" or event == "PLAYERREAGENTBANKSLOTS_CHANGED" then
        -- bags (and the bank while it's open) at most every 10 s, the last change caught by one trailing record
        local now = time()
        if loggedIn and now - lastBagRecord >= 10 then
          lastBagRecord = now
          recordAltBank(share.bankOpen)
        elseif loggedIn and not share.bagsQueued then
          share.bagsQueued = true
          after(10 - (now - lastBagRecord), function()
            share.bagsQueued = false
            lastBagRecord = time()
            recordAltBank(share.bankOpen)
          end)
        end
      elseif event == "ZONE_CHANGED_NEW_AREA" or event == "GROUP_ROSTER_UPDATE" or event == "RAID_ROSTER_UPDATE" then
        if loggedIn then attendanceSoon() end
      elseif event == "ENCOUNTER_END" then
        -- encounterID, encounterName, difficultyID, groupSize, success
        if arg5 == 1 or arg5 == true then recordBossKill(arg2) end
      elseif event == "BOSS_KILL" then
        recordBossKill(arg2)
      elseif event == "CHAT_MSG_LOOT" then
        recordLoot(arg1)
      elseif event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" or event == "SPELL_DATA_LOAD_RESULT" then
        redrawSoon()
      elseif event == "PLAYER_REGEN_ENABLED" then
        if asks.loginNotifyPending then
          asks.loginNotifyPending = nil
          pcall(asks.loginNotify)
        end
        pcall(asks.showToasts) -- the request toasts that waited for the fight to end
      elseif event == "GUILD_ROSTER_UPDATE" then
        names.resolve(true) -- the roster may say our full name
        if loggedIn then recordGuild() end
        ui.online = nil -- who's online changed: the crafting window marks them
        rosterRedrawSoon()
      elseif event == "PLAYER_GUILD_UPDATE" then
        characterSoon()
        alts.index = nil
        requestRoster()
      elseif RECIPE_EVENTS[event] then
        if loggedIn then recordRecipes(event) end
      elseif event == "PLAYER_LOGOUT" then
        loggingOut = true
        pcall(goat.touchGroup)
        recordCharacter()
        recordAltBank(false)
      else
        if loggedIn then
          if event == "PLAYER_LEVEL_UP" then -- rare, and a level is in what mains and alts share
            recordCharacter()
            onDataChanged()
          else
            characterSoon()
          end
        end
      end
    end)
    return ok
  end)
end

initEvents()

-- ---------------------------------------------------------------- slash ----

-- The text summary /ff used to print, now /ff status.
function ui.printSummary()
  local db = initDB()
  local chars = 0
  local latest = 0
  for _, c in pairs(db.characters) do
    chars = chars + 1
    if type(c) == "table" and num(c.updated, 0) > latest then latest = c.updated end
  end
  local members, gupd = 0, 0
  if type(db.guild) == "table" then
    members = type(db.guild.members) == "table" and #db.guild.members or 0
    gupd = num(db.guild.updated, 0)
    if gupd > latest then latest = gupd end
  end
  local last = latest > 0 and date("%Y-%m-%d %H:%M", latest) or "never"
  local raids = type(db.raids) == "table" and #db.raids or 0
  local shared = 0
  for _ in pairs(db.shared.crafters) do shared = shared + 1 end
  print_(chars .. " characters, " .. members .. " guild members, " .. raids .. " raids, "
    .. shared .. " guildmates' crafters shared, last update " .. last
    .. ". " .. (isBankAlt() and "This character is a bank alt." or "Not a bank alt (/ff bankalt).")
    .. " /ff opens the window; /ff help lists every command."
    .. " Saved on logout or /reload. /ff reset clears.")
end

-- /ff words that open the window on a tab.
local TAB_COMMANDS = { bank = "Bank", crafts = "Crafts", craft = "Crafts", crafting = "Crafts", guild = "Guild",
  site = "Site", website = "Site", options = "Options", pvp = "Kos", marked = "Kos", tithe = "Tithe" }

-- /ff reset, once confirmed: everything recorded on this account goes, and this character is recorded again.
local function resetAll()
  FantasyForceDB = nil
  initDB()
  curRaid = nil -- the raid you're in is recorded into the new data, not the table just dropped
  kos.changed()
  toxic.changed()
  goat.changed()
  lastGuildRecord = 0
  lastRosterRequest = 0
  recordCharacter()
  if refreshWindows then refreshWindows() end
  ui.changed()
  print_("data cleared (this character re-recorded).")
end

-- Registered the standard way: our own SLASH_ name and one new key in the game's SlashCmdList. Never assign
-- the SlashCmdList global itself (SlashCmdList = SlashCmdList or {}): that taints every read of it by the
-- game's chat box, and the game then blocks its own slash commands and blames this addon.
SLASH_FANTASYFORCE1 = "/ff"
if type(SlashCmdList) == "table" then SlashCmdList["FANTASYFORCE"] = function(msg)
  local ok, err = pcall(function()
    local typed = str(msg):gsub("^%s+", ""):gsub("%s+$", "")
    msg = typed:lower()
    if msg == "kos" or msg:sub(1, 4) == "kos " then
      -- names and reasons as typed, not lower-cased
      local line = kos.command(typed:sub(5))
      if line then print_(line) end
    elseif msg == "toxic" or msg:sub(1, 6) == "toxic " then
      local line = toxic.command(typed:sub(7))
      if line then print_(line) end
    elseif msg == "goat" or msg:sub(1, 5) == "goat " or msg == "goated" or msg:sub(1, 7) == "goated " then
      local line = goat.command((typed:gsub("^%S+%s*", "")))
      if line then print_(line) end
    elseif msg:sub(1, 6) == "tithe " and ns.tithe then
      -- links and names as typed
      local line = ns.tithe.command(typed:sub(7))
      if line then print_(line) end
    elseif msg == "bankdiag" and ns.bankView and ns.bankView.diag then
      print_(ns.bankView.diag())
    elseif (msg == "dummy" or msg:sub(1, 6) == "dummy ") and ns.combatJuice and ns.combatJuice.toggleDummy then
      local sub = msg:sub(7):gsub("^%s+", ""):gsub("%s+$", "")
      if sub == "on" and ns.combatJuice.startDummy then
        ns.combatJuice.startDummy()
      elseif sub == "off" and ns.combatJuice.stopDummy then
        ns.combatJuice.stopDummy()
      elseif sub ~= "" and ns.combatJuice.startDummy then
        ns.combatJuice.startDummy(sub)
      else
        ns.combatJuice.toggleDummy()
      end
    elseif msg == "juiceprobe" and ns.combatJuice then
      ns.combatJuice.toggleProbe()
    elseif (msg == "juice" or msg:sub(1, 6) == "juice ") and ns.combatJuice then
      local line = ns.combatJuice.command(typed:sub(7))
      if line then print_(line) end
    elseif (msg == "pots" or msg:sub(1, 5) == "pots " or msg == "potions" or msg == "autopot" or msg == "consumables") and ns.autoPots then
      if ns.autoPots.command then ns.autoPots.command(msg:sub(1, 5) == "pots " and msg:sub(6) or "")
      else ns.autoPots.togglePanel() end -- the consumable macros (AutoPots.lua)
    elseif (msg:match("^favou?rs$") or msg:match("^favou?rs ")) and ns.favors then
      -- names and reasons as typed
      local line = ns.favors.command((typed:gsub("^%S+%s*", "")))
      if line then print_(line) end
    elseif (msg == "char" or msg:sub(1, 5) == "char ") and ns.char then -- the character panel (CharPanel.lua)
      local line = ns.char.command(msg:sub(6))
      if line then print_(line) end
    elseif (msg:match("^track$") or msg:match("^track ") or msg:match("^untrack")) and ns.matTrack then
      print_(ns.matTrack.command(typed)) -- names and links as typed (MatTrack.lua)
    elseif (msg == "charfont" or msg:sub(1, 9) == "charfont ") and ns.char and ns.char.fontCommand then
      -- how the character page's text is drawn: a as before, b smooth, c smooth with the game's small text
      local line = ns.char.fontCommand(msg:sub(10))
      if line then print_(line) end
    elseif msg == "" then
      if not panel.toggle(nil) then ui.printSummary() end
    elseif TAB_COMMANDS[msg] then
      if not (TAB_COMMANDS[msg] == "Crafts" and asks.openThank()) then panel.toggle(TAB_COMMANDS[msg]) end
    elseif msg == "status" then
      ui.printSummary()
    elseif msg == "help" then
      ui.printHelp("/ff", "/rp")
    elseif msg == "reset" then
      if not ui.confirmTyped("reset", "Clear everything Fantasy Force has recorded on this account, settings too?", resetAll) then
        print_("this clears everything recorded on this account: press Confirm, or type /ff reset again within a minute.")
      end
    elseif msg == "bankalt" then
      local line = ui.askBankAlt(nil, true)
      if line then print_(line) end
    elseif (msg == "ledger" or msg:sub(1, 7) == "ledger ") and ns.tradeLedger then
      local line = ns.tradeLedger.command(typed:sub(8))
      if line then print_(line) end
    elseif msg == "cook" or msg:sub(1, 5) == "cook " or msg == "cooking" or msg:sub(1, 8) == "cooking " then
      if ns.cookingUI and ns.cookingUI.command then
        local line = ns.cookingUI.command((typed:gsub("^%S+%s*", "")))
        if line then print_(line) end
      end
    elseif msg == "firstaid" or msg:sub(1, 9) == "firstaid " or msg == "aid" or msg:sub(1, 4) == "aid " then
      if ns.firstAidUI and ns.firstAidUI.command then
        local line = ns.firstAidUI.command((typed:gsub("^%S+%s*", "")))
        if line then print_(line) end
      end
    elseif ns.profStudio and ns.profStudio.resolveAlias and ns.profStudio.command and ns.profStudio.resolveAlias(msg:match("^(%S+)")) then
      ns.profStudio.command(ns.profStudio.resolveAlias(msg:match("^(%S+)")), (typed:gsub("^%S+%s*", "")))
    elseif msg == "sort" and ns.bankSort then
      local line = ns.bankSort.command() -- BankSort.lua: the bank alt's bags (and bank, while it's open) into the order
      if line then print_(line) end
    elseif msg == "scale" then
      local w = type(initDB().windows) == "table" and initDB().windows.Window
      -- in the character page it's at the page's size: its own size is reset for when it's on its own again
      if panel.docked then
        if type(w) == "table" then w.scale = nil end
      elseif panel.frame then
        ui.setWindowScale(panel.frame, "Window", 1)
      end
      print_("the window is back to its usual size.")
    elseif msg == "loot rare" or msg == "loot epic" then
      print_(cmd.loot(msg == "loot rare"))
    elseif msg == "main" then
      print_(cmd.main())
    elseif msg == "tags on" or msg == "tags off" then
      print_(cmd.tags(msg == "tags on"))
    elseif msg == "minimap on" or msg == "minimap off" then
      print_(cmd.minimap(msg == "minimap on"))
    elseif msg == "profui" or msg:sub(1, 7) == "profui " or msg == "blizzprof" or msg:sub(1, 10) == "blizzprof " then
      print_(cmd.profui((typed:gsub("^%S+%s*", ""))))
    else
      print_("there's no /ff " .. msg .. ": /ff help lists the commands.")
    end
  end)
  if not ok then print_("something went wrong (" .. tostring(err) .. ").") end
end end

-- For AccentChat.lua (loaded after this file) and the tests.
if type(ns) == "table" then
  ns.secret = function(v) return type(issecretvalue) == "function" and issecretvalue(v) and true or false end
  ns.try, ns.str, ns.print, ns.after = try, str, print_, after
  ns.printHelp, ns.onSettingChanged = ui.printHelp, ui.changed
  ns.curves, ns.gameSound = ui.curves, ui.gameSound -- for FavorsFx.lua: the shared easing curves and game-sound call
  ns.fullName = names.fullOf -- a member's full name from a first name typed alone (the accent line's /w)
  ns.ff = { ui = ui, panel = panel, cmd = cmd, asks = asks, names = names, kos = kos, toxic = toxic, goat = goat,
    views = { Bank = bankWindow, Crafts = craftsWindow, Guild = guildView, Kos = kosView, Site = siteView },
    -- a craft request addressed to one crafter (the character page's enchant chevrons): see asks.requestFrom
    requestFrom = asks.requestFrom,
    useBlizzardProfFrames = useBlizzardProfFrames,
    setUseBlizzardProfFrames = setUseBlizzardProfFrames }
  -- for Tithe.lua (loaded after this file): the pieces of this one it builds on
  ns.ffx = { initDB = initDB, num = num, secret = ns.secret, readName = readName, myGuild = myGuild, isOfficer = isOfficer,
    gameColor = gameColor, classHex = H.classHex, ago = H.ago, newFrame = newFrame, hideTooltip = H.hideTooltip,
    shiftDown = H.shiftDown, whisper = H.whisper, linkInChat = H.linkInChat, onlineNames = H.onlineNames,
    stripRealm = stripRealm, itemName = H.itemName, itemIcon = H.itemIcon, itemLink = H.itemLink, itemInfo = H.itemInfo,
    itemQualityColor = H.itemQualityColor, recipeTooltip = recipeTooltip, parseLink = parseLink,
    QUESTION_ICON = QUESTION_ICON, ONLINE_ICON = ONLINE_ICON, ROW_H = ROW_H,
    enqueue = enqueue, rand = rand, share = share, craftsIndex = craftsIndex, bankData = bankData, isBankAlt = isBankAlt,
    REQUEST_EVERY = share.REQUEST_EVERY, kosView = kosView, guildView = guildView, unqueue = unqueue,
    bankWindow = bankWindow, mainIndex = mainIndex, redrawSoon = redrawSoon, searchText = searchText,
    bagIds = bagIds, bankTabIds = bankTabIds, reagentIds = reagentIds, -- the bags' and bank's containers (BankSort.lua)
    refresh = function(what) if refreshWindows then refreshWindows(what) end end }
  -- the talent trees and their points (RpBuffs.lua's spec, for a double tap's self-buff)
  ns.ffx.readTrees = readTrees
end
