-- FantasyForce Full Drunk RP (RpDrunk.lua):
-- Tracks your own drunk tier (0 sober, 1 tipsy, 2 drunk, 3 completely smashed) via CHAT_MSG_SYSTEM
-- (with PLAYER_DEAD reset, /reload persistence in FantasyForceCharDB.rpDrunkState, and WoW-like
-- sober-up time decay) and nearby players' drunk states via CHAT_MSG_SYSTEM + SLURRED_SPEECH (...hic!)
-- across say/yell/party/raid chat. Provides 13-voice hand-crafted drunk lines, animal-form-safe drunk
-- emotes, tier-scaled emote/spell-cast drunken mannerisms (D.tintLine), and /rp drunk testing commands.
--
-- Plain Lua 5.1, pure 7-bit ASCII, gender-neutral, indoor-safe, weapon-agnostic, Forsaken-safe,
-- WoW Forever 12.0 secret-value-safe, zero Blizzard frame/global mutations, zero auto-chat.
-- Race accenting runs BEFORE {who} substitution so player names are never mangled by accents.

local _, ns = ...
local D = (type(ns) == "table" and ns.RpDrunk) or {}
if type(ns) == "table" then ns.RpDrunk = D end

local type, ipairs, pairs, tostring, tonumber, pcall = type, ipairs, pairs, tostring, tonumber, pcall
local math_floor, math_max, math_min = math.floor, math.max, math.min
local strlower, strupper = string.lower, string.upper
local tsort, tremove = table.sort, table.remove

D.TIERS = { [0] = nil, [1] = "Tipsy", [2] = "Drunk", [3] = "Completely Smashed" }
D.TIER_SHORT = { [0] = "sober", [1] = "tipsy", [2] = "drunk", [3] = "smashed" }

D.OTHER_WINDOW = 240         -- rolling window (seconds) for tracking drunk other players
D.OTHER_MAX = 24             -- max tracked other players
D.RECENT_NEARBY_WINDOW = 45  -- Smart Context untargeted nearby drunk window
D.TALK_NEARBY_WINDOW = 30    -- Talk (laugh/cheers/joke) untargeted nearby drunk window
D.COMMENT_COOLDOWN = 60      -- seconds before re-commenting on the same untargeted player
D.DECAY_STEP = 180           -- seconds per tier of automatic sober-up decay (~3 min)
D.OFFLINE_RESET = 600        -- reset to sober after ~10 min offline/stale
D.LIMIT = 253

D.OTHER_TARGET_CHANCE = 0.80
D.OTHER_UNTARGETED_CHANCE = 0.55
D.SELF_TALK_CHANCE = { [1] = 0.35, [2] = 0.60, [3] = 0.80 }
D.TINT_CHANCE = { [1] = 0.45, [2] = 0.75, [3] = 0.95 }

D.SOCIAL_SITS = {
  hello = true, cheers = true, laugh = true, joke = true, rest = true,
  setting = true, onward = true, victory = true, sorry = true, thanks = true,
  taunt = true, bye = true, yes = true, no = true, allgood = true,
}
D.OTHER_TALK_SITS = {
  hello = true, cheers = true, laugh = true, joke = true, comfort = true, grats = true,
}
D.OTHER_UNTARGETED_SITS = {
  laugh = true, cheers = true, joke = true,
}
D.TINT_SKIP_SITS = {
  tradead = true, gamble = true, deathroll = true, lore = true, bugreport = true,
  roll = true, flight = true, vendor = true, guild = true, guildrun = true,
  summoncall = true, death = true, drunk = true, drunk_self = true, drunk_other = true,
}

D.EVENTS = {
  "PLAYER_LOGIN",
  "PLAYER_DEAD",
  "CHAT_MSG_SYSTEM",
  "CHAT_MSG_SAY",
  "CHAT_MSG_YELL",
  "CHAT_MSG_PARTY",
  "CHAT_MSG_PARTY_LEADER",
  "CHAT_MSG_RAID",
  "CHAT_MSG_RAID_LEADER",
}

D.SLUR_EVENTS = {
  CHAT_MSG_SAY = true,
  CHAT_MSG_YELL = true,
  CHAT_MSG_PARTY = true,
  CHAT_MSG_PARTY_LEADER = true,
  CHAT_MSG_RAID = true,
  CHAT_MSG_RAID_LEADER = true,
}

D.state = D.state or { level = 0, at = 0, epoch = nil, _loaded = false }
D.others = D.others or {}

-- ------------------------------------------------------------ secret guards --

local function isSecret(v)
  if v == nil then return false end
  if type(ns) == "table" and type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, s = pcall(issecretvalue, v)
    if ok and s then return true end
  end
  return false
end

local function safeTime()
  if type(GetTime) == "function" then
    local ok, t = pcall(GetTime)
    if ok and not isSecret(t) and type(t) == "number" then return t end
  end
  return 0
end

local function safeEpoch()
  if type(time) == "function" then
    local ok, t = pcall(time)
    if ok and not isSecret(t) and type(t) == "number" then return t end
  end
  return nil
end

local function globalStr(name)
  if type(_G) ~= "table" then return nil end
  local ok, v = pcall(function() return _G[name] end)
  if not ok or isSecret(v) or type(v) ~= "string" or v == "" then return nil end
  return v
end

local function charDB()
  if type(ns) == "table" and ns.rp and type(ns.rp.charDB) == "function" then
    return ns.rp.charDB()
  end
  if type(ns) == "table" and ns.AccentChat and type(ns.AccentChat.charDB) == "function" then
    return ns.AccentChat.charDB()
  end
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  return FantasyForceCharDB
end

local function trim(s)
  return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- First word of a player name, realm suffix and trailing punctuation stripped. Nil when empty or secret.
function D.short(name)
  if isSecret(name) or type(name) ~= "string" then return nil end
  local s = name:gsub("^%s+", ""):gsub("%s+$", "")
  s = s:gsub("[%.!,;:%?]+$", "")
  s = s:gsub("%-.*$", "")
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  local first = s:match("^(%S+)")
  if not first or first == "" then return nil end
  return first
end

local function safeMyName()
  if type(ns) == "table" and type(ns.rp) == "table" and type(ns.rp.me) == "function" then
    local ok, n = pcall(ns.rp.me)
    if ok and not isSecret(n) and type(n) == "string" and n ~= "" then return D.short(n) end
  end
  if type(UnitName) == "function" then
    local ok, n = pcall(UnitName, "player")
    if ok and not isSecret(n) and type(n) == "string" and n ~= "" then return D.short(n) end
  end
  return nil
end

local function isMe(shortName)
  if not shortName then return false end
  local me = safeMyName()
  return me ~= nil and strlower(shortName) == strlower(me)
end

-- ------------------------------------------------------- per-char toggle --

function D.enabled()
  return charDB().rpDrunk ~= false
end

function D.setEnabled(on)
  if on then
    charDB().rpDrunk = nil
  else
    charDB().rpDrunk = false
  end
  if type(ns) == "table" and ns.ff and ns.ff.panel and ns.ff.panel.options and type(ns.ff.panel.refreshOptions) == "function" then
    pcall(ns.ff.panel.refreshOptions)
  end
  return D.enabled()
end

-- ------------------------------------------------- self state & persistence --

local function parseLevel(v)
  if isSecret(v) then return nil end
  if type(v) == "number" then
    local n = math_floor(v)
    if n < 0 then n = 0 elseif n > 3 then n = 3 end
    return n
  end
  if type(v) == "string" then
    local low = strlower(trim(v))
    if low == "0" or low == "sober" or low == "none" or low == "clear" then return 0 end
    if low == "1" or low == "tipsy" then return 1 end
    if low == "2" or low == "drunk" then return 2 end
    if low == "3" or low == "smashed" or low == "completely smashed" then return 3 end
  end
  return nil
end

local function saveSelfState()
  local cdb = charDB()
  if D.state.level and D.state.level > 0 then
    cdb.rpDrunkState = {
      level = D.state.level,
      at = D.state.at,
      epoch = D.state.epoch,
    }
  else
    cdb.rpDrunkState = nil
  end
end

function D.loadState(nowOverride, epochOverride)
  D.state._loaded = true
  local cdb = charDB()
  local saved = type(cdb.rpDrunkState) == "table" and cdb.rpDrunkState or nil
  if not saved then
    D.state.level, D.state.at, D.state.epoch = 0, 0, nil
    return 0
  end
  local lvl = parseLevel(saved.level) or 0
  if lvl <= 0 then
    D.state.level, D.state.at, D.state.epoch = 0, 0, nil
    cdb.rpDrunkState = nil
    return 0
  end
  local nowT = (not isSecret(nowOverride) and tonumber(nowOverride)) or safeTime()
  local nowE = (not isSecret(epochOverride) and tonumber(epochOverride)) or safeEpoch()
  local dt
  if type(saved.epoch) == "number" and type(nowE) == "number" then
    dt = nowE - saved.epoch
  elseif type(saved.at) == "number" and nowT >= saved.at then
    dt = nowT - saved.at
  else
    dt = 0
  end
  if dt < 0 or dt >= D.OFFLINE_RESET then
    D.state.level, D.state.at, D.state.epoch = 0, 0, nil
    cdb.rpDrunkState = nil
    return 0
  end
  local steps = math_floor(dt / D.DECAY_STEP)
  lvl = math_max(0, lvl - steps)
  if lvl <= 0 then
    D.state.level, D.state.at, D.state.epoch = 0, 0, nil
    cdb.rpDrunkState = nil
    return 0
  end
  local rem = dt - steps * D.DECAY_STEP
  D.state.level = lvl
  D.state.at = nowT - rem
  D.state.epoch = type(nowE) == "number" and (nowE - rem) or nil
  saveSelfState()
  return lvl
end

local function ensureLoaded(nowOverride)
  if not D.state._loaded then
    D.loadState(nowOverride)
  end
end

function D.setSelf(level, nowOverride, epochOverride)
  local lvl = parseLevel(level)
  if lvl == nil then lvl = 0 end
  local nowT = (not isSecret(nowOverride) and tonumber(nowOverride)) or safeTime()
  local nowE = (not isSecret(epochOverride) and tonumber(epochOverride)) or safeEpoch()
  D.state._loaded = true
  if lvl <= 0 then
    D.state.level, D.state.at, D.state.epoch = 0, 0, nil
  else
    D.state.level = lvl
    D.state.at = nowT
    D.state.epoch = nowE
  end
  saveSelfState()
  return D.state.level
end

function D.selfLevel(nowOverride)
  ensureLoaded(nowOverride)
  local lvl = D.state.level or 0
  if lvl <= 0 then return 0 end
  local nowT = (not isSecret(nowOverride) and tonumber(nowOverride)) or safeTime()
  local dt = nowT - (D.state.at or 0)
  if dt < 0 then return lvl end
  if dt >= D.OFFLINE_RESET then
    D.state.level, D.state.at, D.state.epoch = 0, 0, nil
    saveSelfState()
    return 0
  end
  if dt >= D.DECAY_STEP then
    local steps = math_floor(dt / D.DECAY_STEP)
    lvl = math_max(0, lvl - steps)
    if lvl <= 0 then
      D.state.level, D.state.at, D.state.epoch = 0, 0, nil
    else
      D.state.level = lvl
      D.state.at = (D.state.at or 0) + steps * D.DECAY_STEP
      if type(D.state.epoch) == "number" then
        D.state.epoch = D.state.epoch + steps * D.DECAY_STEP
      end
    end
    saveSelfState()
  end
  return D.state.level
end

function D.selfLabel(lvl)
  if lvl == nil then lvl = D.selfLevel() end
  return D.TIERS[lvl]
end

function D.isDrunk(nowOverride)
  return D.selfLevel(nowOverride) >= 1
end

-- ---------------------------------------------- system & slurred parsing --

local function fmtToPattern(fmt)
  if isSecret(fmt) or type(fmt) ~= "string" or fmt == "" then return nil end
  local pat = fmt:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
  pat = pat:gsub("%%%%%d*%$?s", "(.+)")
  pat = pat:gsub("%s+", "%%s+")
  return "^" .. pat .. "$"
end

local SELF_GLOBALS = {
  { "DRUNK_MESSAGE_ITEM_SELF4", 3 }, { "DRUNK_MESSAGE_SELF4", 3 },
  { "DRUNK_MESSAGE_ITEM_SELF3", 2 }, { "DRUNK_MESSAGE_SELF3", 2 },
  { "DRUNK_MESSAGE_ITEM_SELF2", 1 }, { "DRUNK_MESSAGE_SELF2", 1 },
  { "DRUNK_MESSAGE_ITEM_SELF1", 0 }, { "DRUNK_MESSAGE_SELF1", 0 },
}

local OTHER_GLOBALS = {
  { "DRUNK_MESSAGE_ITEM_OTHER4", 3 }, { "DRUNK_MESSAGE_OTHER4", 3 },
  { "DRUNK_MESSAGE_ITEM_OTHER3", 2 }, { "DRUNK_MESSAGE_OTHER3", 2 },
  { "DRUNK_MESSAGE_ITEM_OTHER2", 1 }, { "DRUNK_MESSAGE_OTHER2", 1 },
  { "DRUNK_MESSAGE_ITEM_OTHER1", 0 }, { "DRUNK_MESSAGE_OTHER1", 0 },
}

-- Parses CHAT_MSG_SYSTEM drunk notifications (Blizzard localized globals + English fallbacks).
-- Returns { kind = "self", level = 0..3 } or { kind = "other", name = shortName, level = 0..3 } or nil.
function D.parseSystem(text)
  if isSecret(text) or type(text) ~= "string" or text == "" then return nil end
  local clean = trim(text)
  if clean == "" then return nil end

  -- 1. Self localized global strings (highest tier first)
  for _, spec in ipairs(SELF_GLOBALS) do
    local g = globalStr(spec[1])
    if g then
      local pat = fmtToPattern(g)
      if pat and clean:match(pat) then
        return { kind = "self", level = spec[2] }
      end
    end
  end

  -- 2. Self English fallbacks
  local low = strlower(clean)
  if low:find("^you%s+feel%s+completely%s+smashed")
    or low:find("^you%s+are%s+completely%s+smashed")
    or low:find("^you%s+feel%s+smashed") then
    return { kind = "self", level = 3 }
  end
  if low:find("^you%s+feel%s+drunk") or low:find("^you%s+are%s+drunk") then
    return { kind = "self", level = 2 }
  end
  if low:find("^you%s+feel%s+tipsy") or low:find("^you%s+are%s+tipsy") then
    return { kind = "self", level = 1 }
  end
  if low:find("^you%s+feel%s+sober")
    or low:find("^you%s+are%s+completely%s+sober")
    or low:find("^you%s+are%s+sober")
    or low:find("no%s+longer%s+drunk") then
    return { kind = "self", level = 0 }
  end

  -- 3. Other-player localized global strings (highest tier first)
  for _, spec in ipairs(OTHER_GLOBALS) do
    local g = globalStr(spec[1])
    if g then
      local pat = fmtToPattern(g)
      if pat then
        local cap = clean:match(pat)
        if cap then
          local who = D.short(cap)
          if who and strlower(who) ~= "you" then
            return { kind = "other", name = who, level = spec[2] }
          end
        end
      end
    end
  end

  -- 4. Other-player English fallbacks (match against lowercased string, extract original-case name)
  local function matchOther(pat, lvl)
    local s, e = low:find(pat)
    if not s then return nil end
    local rawName = clean:sub(1, s - 1)
    local who = D.short(rawName)
    if who and strlower(who) ~= "you" then
      return { kind = "other", name = who, level = lvl }
    end
    return nil
  end

  local res = matchOther("%s+looks%s+completely%s+smashed", 3)
    or matchOther("%s+is%s+completely%s+smashed", 3)
    or matchOther("%s+looks%s+smashed", 3)
    or matchOther("%s+looks%s+drunk", 2)
    or matchOther("%s+is%s+drunk", 2)
    or matchOther("%s+has%s+drunk%s+too%s+much", 2)
    or matchOther("%s+looks%s+tipsy", 1)
    or matchOther("%s+is%s+tipsy", 1)
    or matchOther("%s+looks%s+sober", 0)
    or matchOther("%s+is%s+completely%s+sober", 0)
    or matchOther("%s+is%s+sober", 0)
  return res
end

-- Detects WoW's SLURRED_SPEECH suffix on chat messages (localized global + literal ...hic! fallback).
function D.isSlurred(text)
  if isSecret(text) or type(text) ~= "string" or text == "" then return false end
  local g = globalStr("SLURRED_SPEECH")
  if g then
    local pat = fmtToPattern(g)
    if pat and text:match(pat) then return true end
    local suffix = g:gsub("%%[%d%$]*s", "")
    suffix = trim(suffix)
    if suffix ~= "" and text:find(suffix, 1, true) then
      local tail = trim(text)
      if tail:sub(-#suffix) == suffix then return true end
    end
  end
  local low = strlower(trim(text))
  if low:find("%.%.%.%s*hic!%s*$") then return true end
  return false
end

-- -------------------------------------------------- other-player tracking --

function D.pruneOthers(nowOverride)
  local t = (not isSecret(nowOverride) and tonumber(nowOverride)) or safeTime()
  local list = {}
  for k, e in pairs(D.others) do
    if type(e) ~= "table" or type(e.at) ~= "number" or (t - e.at) > D.OTHER_WINDOW or (t - e.at) < -5 then
      D.others[k] = nil
    else
      list[#list + 1] = { key = k, at = e.at }
    end
  end
  if #list > D.OTHER_MAX then
    tsort(list, function(a, b) return a.at < b.at end)
    local drop = #list - D.OTHER_MAX
    for i = 1, drop do
      D.others[list[i].key] = nil
    end
  end
end

function D.recordOther(name, level, nowOverride, keepHigher)
  if isSecret(name) or isSecret(level) then return false end
  local who = D.short(name)
  if not who or isMe(who) then return false end
  local lvl = parseLevel(level)
  if lvl == nil then return false end
  local key = strlower(who)
  if lvl == 0 then
    D.others[key] = nil
    return true
  end
  local t = (not isSecret(nowOverride) and tonumber(nowOverride)) or safeTime()
  local prev = D.others[key]
  local finalLvl = lvl
  if keepHigher and type(prev) == "table" and type(prev.level) == "number" and prev.level > finalLvl then
    finalLvl = prev.level
  end
  local commentedAt = (type(prev) == "table" and prev.level == finalLvl) and prev.commentedAt or nil
  D.others[key] = {
    name = who,
    level = finalLvl,
    at = t,
    commentedAt = commentedAt,
  }
  D.pruneOthers(t)
  return true
end

function D.otherState(name, nowOverride)
  if isSecret(name) then return nil end
  local who = D.short(name)
  if not who or isMe(who) then return nil end
  local t = (not isSecret(nowOverride) and tonumber(nowOverride)) or safeTime()
  D.pruneOthers(t)
  local e = D.others[strlower(who)]
  if not e then return nil end
  return { name = e.name, level = e.level, at = e.at, commentedAt = e.commentedAt }
end

function D.markCommented(name, nowOverride)
  if isSecret(name) then return false end
  local who = D.short(name)
  if not who then return false end
  local e = D.others[strlower(who)]
  if not e then return false end
  e.commentedAt = (not isSecret(nowOverride) and tonumber(nowOverride)) or safeTime()
  return true
end

function D.recentOther(preferName, nowOverride, opts)
  local t = (not isSecret(nowOverride) and tonumber(nowOverride)) or safeTime()
  D.pruneOthers(t)
  if preferName ~= nil and not isSecret(preferName) then
    local st = D.otherState(preferName, t)
    if st then return st end
  end
  opts = type(opts) == "table" and opts or {}
  local maxAge = tonumber(opts.maxAge) or D.OTHER_WINDOW
  local skipCommented = opts.skipCommented ~= false
  local best
  for _, e in pairs(D.others) do
    if not isMe(e.name) then
      local age = t - (e.at or 0)
      if age >= 0 and age <= maxAge then
        local onCd = skipCommented and type(e.commentedAt) == "number" and (t - e.commentedAt) < D.COMMENT_COOLDOWN
        if not onCd then
          if not best or e.at > best.at then
            best = e
          end
        end
      end
    end
  end
  if not best then return nil end
  return { name = best.name, level = best.level, at = best.at, commentedAt = best.commentedAt }
end

function D.clearOthers()
  D.others = {}
end

function D.clear()
  D.others = {}
  D.setSelf(0)
end

-- ---------------------------------------------------------- event handler --
-- Strictly read-only: NEVER sends chat or plays emotes from events (zero UNKNOWN() risk).

function D.event(event, arg1, arg2, nowOverride)
  if isSecret(event) or type(event) ~= "string" then return false end
  if event == "PLAYER_LOGIN" then
    D.loadState(nowOverride)
    return true
  elseif event == "PLAYER_DEAD" then
    D.setSelf(0, nowOverride)
    return true
  elseif event == "CHAT_MSG_SYSTEM" then
    if isSecret(arg1) or type(arg1) ~= "string" then return false end
    local parsed = D.parseSystem(arg1)
    if not parsed then return false end
    local t = (not isSecret(nowOverride) and tonumber(nowOverride)) or safeTime()
    if parsed.kind == "self" then
      D.setSelf(parsed.level, t)
      return true
    elseif parsed.kind == "other" then
      return D.recordOther(parsed.name, parsed.level, t, false)
    end
    return false
  elseif D.SLUR_EVENTS[event] then
    if isSecret(arg1) or isSecret(arg2) then return false end
    if type(arg1) ~= "string" or type(arg2) ~= "string" then return false end
    if D.isSlurred(arg1) then
      local t = (not isSecret(nowOverride) and tonumber(nowOverride)) or safeTime()
      return D.recordOther(arg2, 2, t, true)
    end
    return false
  end
  return false
end

do
  if not D.frame and type(CreateFrame) == "function" then
    local ok, f = pcall(CreateFrame, "Frame")
    if ok and f then
      D.frame = f
      for _, ev in ipairs(D.EVENTS) do
        pcall(f.RegisterEvent, f, ev)
      end
      f:SetScript("OnEvent", function(_, event, arg1, arg2)
        pcall(D.event, event, arg1, arg2)
      end)
    end
  end
end

-- -------------------------------------------------------- animal form check --

local ANIMAL_FORMS = {
  cat = true, bear = true, wolf = true, travel = true, aquatic = true, flight = true,
}

function D.inAnimalForm()
  local Smart = type(ns) == "table" and ns.rpContextSmart or nil
  if Smart and type(Smart.onPaws) == "function" then
    local ok, paws = pcall(Smart.onPaws)
    if ok and paws == true then return true end
  end
  local FV = type(ns) == "table" and ns.RpFormVoice or nil
  if FV and type(FV.form) == "function" then
    local ok, fm = pcall(FV.form)
    if ok and ANIMAL_FORMS[fm or ""] then return true end
  end
  return false
end

-- ----------------------------------------------------- 13-voice drunk lines --
-- Pure 7-bit ASCII, gender-neutral, indoor-safe, weapon-agnostic, Forsaken-safe,
-- valid RpLines.ANIMS tokens only, zero artificial /say slurring (WoW slurs /say natively).
-- Categories per voice: self_tipsy, self_drunk, self_smashed, other_sober, other_both.

D.CATEGORIES = { "self_tipsy", "self_drunk", "self_smashed", "other_sober", "other_both" }

D.LINES = {
  honorable = {
    self_tipsy = {
      { "say", "That brew carries a noble kick, {pal}. My resolve stands firm, though the floor feels remarkably buoyant.", "CHUCKLE" },
      { "say", "One honest cup warms the spirit! Even a steadfast champion enjoys a fine draft now and then.", "CHEER" },
      { "emote", "adjusts the posture with dignified care. \"Merely a light glow from good ale. Duty remains crystal clear.\"", "NOD" },
      { "say", "A modest buzz sharpens camaraderie, {pal}. Raise another round when honor permits!", "SALUTE" },
    },
    self_drunk = {
      { "say", "Hold steady! The ground appears to be marching slightly to the left, yet I refuse to yield an inch!", "SALUTE" },
      { "emote", "sways off balance, hiccups quietly, and straightens up at once. \"A tactical lean! Nothing more!\"", "NOD" },
      { "say", "I swear by my oath I can walk a straight line, {pal} - provided the line stops wiggling.", "CHUCKLE" },
      { "say", "Double the enemies just means double the glory! Though I suspect one of those chairs is a decoy.", "LAUGH" },
    },
    self_smashed = {
      { "emote", "stumbles sideways, hiccups loudly, and inclines with solemn grace to an empty corner. \"Your valor moves me deeply!\"", "BOW" },
      { "say", "I am completely sober! It is the entire room that has forgotten its discipline and begun to spin!", "NO" },
      { "emote", "wobbles dramatically and lets out a proud hiccup. \"My honor is unshaken! My knees, however, are negotiating!\"", "SALUTE" },
      { "say", "Listen well, {pal} - you are the finest hero I have ever seen, and so is your identical twin beside you!", "CHEER" },
    },
    other_sober = {
      { "say", "Easy there, {who}! Your footing looks like a skirmish with gravity, and gravity is gaining ground.", "CHUCKLE" },
      { "say", "A stout effort at the keg, {who}, though perhaps water is the wiser ally for the next round!", "NOD" },
      { "emote", "offers a steadying shoulder toward {who}. \"Stand tall, {who} - I have your flank if the floor decides to charge.\"", "SALUTE" },
      { "say", "Impressive endurance, {who}! Let us make sure you reach a bench before your boots stage a mutiny.", "LAUGH" },
    },
    other_both = {
      { "say", "To us, {who}! Two pillars of absolute, unshakable sobriety leaning slightly to the right!", "CHEER" },
      { "emote", "sways beside {who} with a solemn hiccup. \"If we hold each other upright, {who}, neither of us can possibly fall!\"", "SALUTE" },
      { "say", "We shall march at dawn, {who}! Right after this spinning floor agrees to hold still!", "LAUGH" },
      { "say", "A toast to your magnificent courage, {who}! Only true heroes can outlast a whole barrel!", "APPLAUD" },
    },
  },

  boisterous = {
    self_tipsy = {
      { "say", "HA! Now THAT is proper brew! Warmed right up and ready for a second round, {pal}!", "CHEER" },
      { "say", "Everything just got twice as loud and three times as funny! Pour another one!", "LAUGH" },
      { "emote", "grins wide and lets out a cheerful hiccup. \"Just getting warmed up, {pal}! Best draft all week!\"", "FLEX" },
      { "say", "Feeling light on my feet and mighty fine! Who wants to arm-wrestle a barrel?!", "ROAR" },
    },
    self_drunk = {
      { "say", "WHOA! Somebody bolted this floor onto a rowboat! HAHA, I love it!", "LAUGH" },
      { "emote", "staggers a big step, hiccups loudly, and throws both arms wide. \"Still standing! Still undefeated!\"", "CHEER" },
      { "say", "I am not drunk, {pal}, I am just celebrating in surround sound! Bring on the next keg!", "ROAR" },
      { "say", "Watch me balance on one foot! Alright, bad idea - both feet are barely agreeing right now!", "DANCE" },
    },
    self_smashed = {
      { "emote", "wobbles like a runaway wagon and lets out a booming hiccup. \"HAHA! The walls are dancing with me!\"", "DANCE" },
      { "say", "EVERYBODY LISTEN! You are ALL legends, this floor is a trampoline, and I can wrestle a mountain!", "ROAR" },
      { "emote", "nearly tips sideways, catches balance with a wild grin, and hiccups. \"Gravity tried to tackle me and MISSED!\"", "FLEX" },
      { "say", "I swear I only had two rounds, {pal} - granted, each round was roughly barrel-sized!", "LAUGH" },
    },
    other_sober = {
      { "say", "HAHA! Look at {who} trying to out-stare the floor! Pace yourself, champ!", "LAUGH" },
      { "say", "Whoa there, {who}! Somebody get {who} a giant jug of water before they wrestle a lamppost!", "CHEER" },
      { "emote", "grins broadly watching {who} sway. \"Now THAT is champion-grade dedication, {who}! Hold on tight!\"", "APPLAUD" },
      { "say", "Easy on the keg, {who}! Leave a little brew for the rest of Azeroth!", "CHUCKLE" },
    },
    other_both = {
      { "say", "HAHA! {who}! You and me, best drinking squad on the continent! Let us go punch a dragon!", "ROAR" },
      { "emote", "bumps shoulders with {who} and lets out a loud hiccup. \"Nobody can tell we have been drinking, {who}! NOT A SOUL!\"", "LAUGH" },
      { "say", "TO {who}! And to the other {who} standing right next to you! Drinks for both of you!", "CHEER" },
      { "say", "Grab onto me, {who} - if we spin fast enough we will cancel out the room spinning!", "DANCE" },
    },
  },

  mystic = {
    self_tipsy = {
      { "say", "Curious... a modest vintage loosens the veil between thought and mirth, {pal}.", "CHUCKLE" },
      { "say", "The arcane currents hum with a pleasantly warm shimmer after a single draft.", "NOD" },
      { "emote", "blinks slowly with a faint, crooked smile. \"An intriguing elixir. My focus drifts only a hair.\"", "CHUCKLE" },
      { "say", "Even seers indulge in a gentle cup now and again, {pal}. The omens seem unusually cheerful.", "BOW" },
    },
    self_drunk = {
      { "say", "Fascinating... I am currently perceiving two identical realities, and both of them are tilting sideways.", "CHUCKLE" },
      { "emote", "sways gently and hiccups mid-gesture. \"Do not alarm yourself - the ley lines simply shifted three feet left.\"", "NOD" },
      { "say", "I foresaw that I would be dizzy today, {pal}, yet I chose to drink the brew anyway. Wisdom has limits.", "LAUGH" },
      { "say", "Every candle flame has sprouted a twin! Truly, fermented alchemy is a mysterious art.", "POINT" },
    },
    self_smashed = {
      { "emote", "wobbles in a slow mystic circle and hiccups softly. \"Behold! The cosmos rotates directly beneath my boots!\"", "DANCE" },
      { "say", "I have achieved total enlightenment, {pal}, and the secret of the universe is... wait, I just dropped it.", "LAUGH" },
      { "emote", "squints deeply at empty air and lets out a dramatic hiccup. \"Fascinating! Even the silence has an echo!\"", "NOD" },
      { "say", "I am entirely lucid! It is merely the astral plane attempting to knock me sideways!", "NO" },
    },
    other_sober = {
      { "say", "The omens suggest {who} is one cup away from conversing with the floorboards.", "CHUCKLE" },
      { "say", "Tread gently, {who} - your aura is listing sharply to starboard.", "NOD" },
      { "emote", "observes {who} swaying with quiet amusement. \"A potent brew has clearly claimed your equilibrium, {who}.\"", "CHUCKLE" },
      { "say", "I foresee cold water and a quiet bench in your immediate future, {who}.", "BOW" },
    },
    other_both = {
      { "say", "Tell me, {who} - do you also see three doorways where there used to be one?", "CHUCKLE" },
      { "emote", "sways in slow harmony with {who} and hiccups. \"Our visions align, {who} - neither of us can stand straight!\"", "LAUGH" },
      { "say", "We have unlocked ancient cellar wisdom here, {who}. Tomorrow we shall forget all of it.", "CHEER" },
      { "say", "Stay near, {who} - together we form almost one fully balanced mystic!", "WAVE" },
    },
  },

  cunning = {
    self_tipsy = {
      { "say", "One smooth drink to loosen the room - still sharp enough to count every coin on the table, {pal}.", "CHUCKLE" },
      { "say", "Nice little buzz. Just enough to make bad ideas sound like brilliant schemes.", "NOD" },
      { "emote", "tilts the chin with an easy, lopsided smirk. \"Still on the clock, {pal}, just enjoying the perks.\"", "CHUCKLE" },
      { "say", "Good brew! Almost good enough to make me forget who owes me gold. Almost.", "LAUGH" },
    },
    self_drunk = {
      { "say", "Alright, slight snag - whoever brewed this cut it with pure liquid mischief. The walls are moving.", "CHUCKLE" },
      { "emote", "leans casually against empty air, catches balance, and hiccups. \"Meant to do that. Pure style.\"", "SHY" },
      { "say", "Do not bet against me right now, {pal} - when I see double, my odds look twice as good!", "LAUGH" },
      { "say", "Note to self: stop letting bartenders talk me into the top-shelf barrel.", "NOD" },
    },
    self_smashed = {
      { "emote", "stumbles sideways, hiccups sharply, and flashes a crooked grin. \"Totally in control! Everything is part of the plan!\"", "LAUGH" },
      { "say", "Listen, {pal}, I have the greatest heist idea of all time: we steal back my sense of balance!", "POINT" },
      { "emote", "wobbles hard and lets out a loud hiccup. \"Somebody rigged the floor! I demand a rematch!\"", "NO" },
      { "say", "Completely sober, {pal}! Look, I can even count all three of you right now!", "CHEER" },
    },
    other_sober = {
      { "say", "Whoa, {who} is swaying like a loose lantern! Good thing I am not taking bets on your footing.", "CHUCKLE" },
      { "say", "Easy on the refill, {who} - you are about two sips away from trading your finest gear for cheese.", "LAUGH" },
      { "emote", "eyes {who} with a sly grin. \"Keep one hand on your coin purse, {who}, you look wonderfully distractible.\"", "CHUCKLE" },
      { "say", "Somebody pour {who} some cold water before they start spilling all their best secrets!", "NOD" },
    },
    other_both = {
      { "say", "Hear me out, {who} - we are BOTH geniuses right now, and nobody here can stop our master plan!", "LAUGH" },
      { "emote", "leans in crookedly toward {who} and hiccups. \"Keep your voice down, {who}, I think the floor is onto us.\"", "CHUCKLE" },
      { "say", "You watch my left, {who}, and I will watch both of your rights! Flawless teamwork!", "CHEER" },
      { "say", "If anybody asks, {who}, we are totally sober and this wobble is advanced footwork!", "SALUTE" },
    },
  },

  grim = {
    self_tipsy = {
      { "say", "Strong stuff. Takes the sharp edge off a long day, {pal}.", "NOD" },
      { "say", "One drink. Enough to dull the aches, not enough to drop my guard.", "CHUCKLE" },
      { "emote", "blinks slowly, letting a rare crooked smirk slip out. \"Decent brew. Could be worse.\"", "NOD" },
      { "say", "Not bad, {pal}. Even dark days deserve a stiff pour now and then.", "SALUTE" },
    },
    self_drunk = {
      { "say", "Great. Now the floor is picking a fight with me too.", "NO" },
      { "emote", "sways half a step, hiccups flatly, and scowls at the ground. \"Stop moving.\"", "NOD" },
      { "say", "Had one too many, {pal}. Everything looks blurry, which is frankly an improvement.", "CHUCKLE" },
      { "say", "Do not laugh. My balance is merely taking a tactical retreat.", "NO" },
    },
    self_smashed = {
      { "emote", "stumbles sideways, lets out a sharp hiccup, and glares at nothing. \"I am fine. The room is drunk.\"", "NO" },
      { "say", "Listen, {pal}... I never say this, so do not get used to it, but you are alright. Both of you.", "NOD" },
      { "emote", "wobbles hard and hiccups twice with grim dignity. \"Gravity wins this round. Barely.\"", "CHUCKLE" },
      { "say", "Completely sober. Just testing how low the floor really sits.", "SHY" },
    },
    other_sober = {
      { "say", "Careful, {who}. The floor hits harder than it looks.", "NOD" },
      { "say", "You are listing sideways, {who}. Drink some water before you eat dirt.", "CHUCKLE" },
      { "emote", "watches {who} wobble with a dry, quiet smirk. \"Steady, {who}. Tomorrow is going to hurt enough.\"", "NOD" },
      { "say", "Slow down on the brew, {who}. Somebody has to walk out of here upright.", "NO" },
    },
    other_both = {
      { "say", "Look at us, {who}. Two fierce veterans defeated by a wooden keg.", "CHUCKLE" },
      { "emote", "sways alongside {who} with a flat hiccup. \"Lean on me, {who}. If we fall, we fall together.\"", "NOD" },
      { "say", "To survival, {who}. And to surviving whatever headache hits in the morning.", "SALUTE" },
      { "say", "You are alright, {who}. Do not tell anyone I said that while sober.", "CHUCKLE" },
    },
  },

  jovial = {
    self_tipsy = {
      { "say", "Ooh, that brew has a cheerful kick, {pal}! Everything already feels like a festival!", "CHEER" },
      { "say", "Just a cozy little buzz - enough to make my jokes twice as good, right {pal}?", "LAUGH" },
      { "emote", "grins brightly and does a tiny upbeat sway. \"Mmm, top-notch brew! Cheers, {pal}!\"", "CHUCKLE" },
      { "say", "Feeling light, breezy, and ready for another round of laughs!", "WAVE" },
    },
    self_drunk = {
      { "say", "Whoa-ho! Did somebody tilt the room, or are my boots dancing without permission again?", "LAUGH" },
      { "emote", "wobbles happily and lets out a bubbly hiccup. \"Oops! Excuse me - that ale has bounce!\"", "SHY" },
      { "say", "Haha, I am seeing two of everything, {pal}, which just means twice as many friends!", "CHEER" },
      { "say", "I swear I can walk straight! Watch - nope, that was a definite zigzag!", "DANCE" },
    },
    self_smashed = {
      { "emote", "stumbles in a joyful little circle and hiccups loudly. \"Wheee! Who needs a merry-go-round?!\"", "DANCE" },
      { "say", "I am NOT drunk, {pal}! I am just aggressively enthusiastic about gravity right now!", "LAUGH" },
      { "emote", "wobbles wildly, hiccups twice, and gestures warmly at a nearby wall. \"Hey there, buddy! Looking sturdy!\"", "WAVE" },
      { "say", "Best time ever! Somebody please remind me where I parked my legs!", "CHEER" },
    },
    other_sober = {
      { "say", "Whoa there, {who}! Looks like that last round had a serious kick - hang on tight!", "LAUGH" },
      { "say", "Haha, easy does it, {who}! Want some cold water or a steadying arm?", "CHUCKLE" },
      { "emote", "beams warmly as {who} wobbles. \"Having a great time over there, {who}? Watch out for sneaky chairs!\"", "WAVE" },
      { "say", "Cheers to your heroic stamina, {who}, though maybe take a quick breather before round ten!", "APPLAUD" },
    },
    other_both = {
      { "say", "HAHA! {who}, we are officially the life of the party - even if neither of us can walk straight!", "CHEER" },
      { "emote", "sways cheerfully beside {who} with a loud hiccup. \"Best drinking buddy ever, {who}! High five - oops, missed!\"", "LAUGH" },
      { "say", "Quick, {who}, act sober! Nobody suspects a thing while we wobble in sync!", "DANCE" },
      { "say", "Here is to you, {who}, and to your twin over there! Let us go on a totally sensible adventure!", "WAVE" },
    },
  },

  spiritual = {
    self_tipsy = {
      { "say", "A gentle draft warms the spirit and brings gladness to good company, {pal}.", "BOW" },
      { "say", "Even {spirits} smile upon a joyful cup shared in peace.", "CHUCKLE" },
      { "emote", "smiles serenely with a slight, peaceful sway. \"A fine vintage indeed. My spirit feels light.\"", "NOD" },
      { "say", "Blessings on the brewer, {pal} - that first cup carries a cheerful glow.", "CHEER" },
    },
    self_drunk = {
      { "say", "Oh my... the ground drifts like calm water today, {pal}. May {spirits} steady my steps!", "CHUCKLE" },
      { "emote", "sways softly, lets out a gentle hiccup, and bows apologetically. \"Forgive me - the brew was stronger than I knew.\"", "SHY" },
      { "say", "Peace and harmony to all! Though I confess the room is circling more briskly than usual.", "LAUGH" },
      { "say", "May {spirits} guide my boots in a straight line, for they seem quite determined to wander!", "NOD" },
    },
    self_smashed = {
      { "emote", "wobbles gently, hiccups loudly, and inclines respectfully to a pillar. \"Blessings upon you, noble stone!\"", "BOW" },
      { "say", "Truly, {spirits} work in wondrous ways - for there appear to be two of every friend here right now!", "CHEER" },
      { "emote", "stumbles sideways and lets out a cheerful hiccup. \"All is in balance! Well, nearly all!\"", "LAUGH" },
      { "say", "I walk in total serenity, {pal}, mostly because walking in a straight line is presently impossible!", "WAVE" },
    },
    other_sober = {
      { "say", "May {spirits} steady your stride, {who} - that brew clearly carries a mighty blessing!", "CHUCKLE" },
      { "say", "Walk softly, {who}, and let a friend offer cool water when you are ready to rest.", "BOW" },
      { "emote", "smiles kindly as {who} sways. \"Peace to you, {who} - take care the floor does not rise to greet you!\"", "NOD" },
      { "say", "What cheerful spirits you are in, {who}! Lean here a moment if the room begins to drift.", "WAVE" },
    },
    other_both = {
      { "say", "Blessings upon us both, {who} - may {spirits} keep our boots somewhere near the ground!", "CHEER" },
      { "emote", "sways peacefully alongside {who} and hiccups. \"Together we find balance, {who}, if only sideways!\"", "BOW" },
      { "say", "What a joyous fellowship, {who}! Even the walls seem to be nodding along with us!", "LAUGH" },
      { "say", "Lean steady on me, {who} - two wandering souls make one sturdy pillar!", "NOD" },
    },
  },

  explorer = {
    self_tipsy = {
      { "say", "Ooh, local vintage! Always sample the regional specialties on an expedition, {pal}!", "CHEER" },
      { "say", "Warm, bright, and slightly tingly - definitely giving this brew top marks in my notes!", "CHUCKLE" },
      { "emote", "grins brightly with a light sway. \"Trail legs are feeling delightfully bouncy after that round!\"", "NOD" },
      { "say", "Nothing beats a crisp local draft after miles of adventure, {pal}!", "WAVE" },
    },
    self_drunk = {
      { "say", "Whoa! My inner compass is spinning like a weathervane right now, {pal}!", "LAUGH" },
      { "emote", "wobbles a step left, hiccups loudly, and grins. \"Uncharted territory! Even the floor feels like a rope bridge!\"", "POINT" },
      { "say", "Good news: I found a brand new route across this room! Bad news: it is shaped like a corkscrew!", "CHUCKLE" },
      { "say", "Note for the travel log: this local brew packs twice the punch of mountain cider!", "CHEER" },
    },
    self_smashed = {
      { "emote", "stumbles sideways, hiccups wildly, and gestures triumphantly upward. \"Look! North is EVERYWHERE!\"", "POINT" },
      { "say", "I am totally ready to chart a new continent, {pal} - just as soon as this room stops tilting!", "LAUGH" },
      { "emote", "wobbles hard and lets out a loud hiccup. \"Expedition update: gravity has increased by roughly three hundred percent!\"", "DANCE" },
      { "say", "Best field research ever! Though I may need a guide just to locate the nearest bench!", "CHEER" },
    },
    other_sober = {
      { "say", "Whoa, {who} is navigating without a compass! Careful around the corners, explorer!", "LAUGH" },
      { "say", "Looks like you sampled the extra-strong local vintage, {who}! Need a trail guide to a seat?", "CHUCKLE" },
      { "emote", "grins watching {who} weave sideways. \"Bold new footpath you are blazing there, {who}!\"", "WAVE" },
      { "say", "Hydrate soon, {who} - smart adventurers always balance strong brew with plenty of water!", "NOD" },
    },
    other_both = {
      { "say", "Grab your gear, {who}! Neither of us knows which way is north, which makes this a REAL adventure!", "CHEER" },
      { "emote", "sways beside {who} with an excited hiccup. \"Two fearless scouts, {who}, charting the exact tilt of this floor!\"", "POINT" },
      { "say", "Follow me, {who}! Wait - no, I will follow you - actually, let us both follow the wall!", "LAUGH" },
      { "say", "This is going straight into my journal, {who}, assuming I can read my handwriting tomorrow!", "WAVE" },
    },
  },

  refined = {
    self_tipsy = {
      { "say", "A remarkably lively vintage, {pal}. One feels positively radiant - and ever so slightly amused.", "CHUCKLE" },
      { "say", "Most agreeable! A modest glass brings out one's finest conversational sparkle.", "NOD" },
      { "emote", "tilts the chin gracefully with a warm, crooked smile. \"An exquisite bouquet. Quite uplifting.\"", "BOW" },
      { "say", "Naturally, one retains impeccable poise - even when the vintage has a spirited bite.", "SALUTE" },
    },
    self_drunk = {
      { "say", "How dreadfully impolite of this floor to slope so unevenly. One is attempting to stand with grace!", "NO" },
      { "emote", "sways with aristocratic poise, hiccups delicately, and blinks. \"Pardon. A mere draft in the air.\"", "SHY" },
      { "say", "I assure you, {pal}, I am not inebriated - I am simply observing the room from a daring new angle.", "CHUCKLE" },
      { "say", "That vintage had far more ambition than advertised. Quite bold. Perhaps slightly too bold.", "LAUGH" },
    },
    self_smashed = {
      { "emote", "stumbles grandly, hiccups with regal flair, and inclines to thin air. \"Splendid company! Do carry on!\"", "BOW" },
      { "say", "One is ENTIRELY sober! Kindly tell the furniture to cease waltzing immediately!", "NO" },
      { "emote", "wobbles extravagantly and lets out a startled hiccup. \"How utterly scandalous! Gravity has lost all manners!\"", "SHY" },
      { "say", "My dear {pal}, you are marvelous company - and your identical twin standing beside you is equally charming!", "APPLAUD" },
    },
    other_sober = {
      { "say", "My word, {who}, you appear to have indulged rather enthusiastically in the cellar reserves.", "CHUCKLE" },
      { "say", "Do mind your step, {who} - sprawling across the floor is terribly out of fashion.", "NOD" },
      { "emote", "arches an amused brow at {who}. \"A glass of crisp water might do wonders for your poise, {who}.\"", "BOW" },
      { "say", "Spirited form, {who}! Though perhaps one should pause before challenging the chandelier to a duel.", "CHUCKLE" },
    },
    other_both = {
      { "say", "Cheers to us, {who} - clearly the two most distinguished and composed souls in the room!", "APPLAUD" },
      { "emote", "sways elegantly toward {who} with a soft hiccup. \"Pay no mind to the rumors, {who} - we look positively regal!\"", "BOW" },
      { "say", "Shall we promenade, {who}? Slowly, mind you, as the floorboards seem frightfully slippery.", "CHUCKLE" },
      { "say", "To impeccable taste and questionable moderation, {who}! Marvelous company!", "CHEER" },
    },
  },

  eccentric = {
    self_tipsy = {
      { "say", "WHOA! Fascinating alchemy! Every neuron just started doing tiny celebratory cartwheels, {pal}!", "CHEER" },
      { "say", "Ooh, tingly! My brain just invented six new theories and four of them rhyme!", "LAUGH" },
      { "emote", "blinks rapidly with a delighted, crooked grin. \"Prime fermentation! Peak effervescence!\"", "CHUCKLE" },
      { "say", "Hypothesis confirmed: one good brew makes gravity feel fifteen percent bouncier!", "NOD" },
    },
    self_drunk = {
      { "say", "EUREKA! I just discovered that this floor rotates counter-clockwise! Somebody write that down!", "POINT" },
      { "emote", "wobbles enthusiastically and lets out a squeaky hiccup. \"Aha! Acoustic resonance in my own ribs!\"", "LAUGH" },
      { "say", "Hold everything, {pal}! I am seeing in stereo! Two floors, two ceilings, double the data!", "CHEER" },
      { "say", "My equilibrium has officially wandered off on a solo research trip! Send a postcard!", "WAVE" },
    },
    self_smashed = {
      { "emote", "spins half-way sideways, hiccups loudly, and beams enthusiastically. \"BRILLIANT! Gravity just reversed!\"", "APPLAUD" },
      { "say", "I am COMPLETELY sober, {pal}! It is merely the planet spinning three times faster for science!", "DANCE" },
      { "emote", "stumbles wildly, hiccups twice, and stares intently at the air. \"Fascinating! The sparkles are singing!\"", "LAUGH" },
      { "say", "Quick, {pal}, hold my thoughts - they are floating away like soap bubbles!", "CHEER" },
    },
    other_sober = {
      { "say", "Fascinating wobble geometry, {who}! Your tilt angle is defying at least three laws of physics!", "POINT" },
      { "say", "Whoa, {who} has entered maximum fermentation mode! Somebody fetch hydrating fluids at once!", "LAUGH" },
      { "emote", "peers excitedly as {who} sways. \"Marvelous data, {who}! Please try not to test the hardness of the floor!\"", "CHUCKLE" },
      { "say", "Steady there, {who}! Your internal gyroscope is clearly running on fermented juice!", "WAVE" },
    },
    other_both = {
      { "say", "GENIUS IDEA, {who}! If we lean in opposite directions, we form a self-stabilizing tripod!", "CHEER" },
      { "emote", "bobs crookedly beside {who} and hiccups. \"Look at us, {who}! Peer-reviewed champions of pure chaos!\"", "LAUGH" },
      { "say", "Do not move, {who}! The room is orbiting US now! We are the center of the universe!", "DANCE" },
      { "say", "Wait, {who} - why are there TWO of you?! Amazing cloning breakthrough!", "POINT" },
    },
  },

  zealous = {
    self_tipsy = {
      { "say", "Even righteous warriors celebrate victory with a hearty draft, {pal}! My spirit burns bright!", "CHEER" },
      { "say", "A fierce, bold brew! My fervor only grows stronger with a warm cup!", "SALUTE" },
      { "emote", "stands tall with a bright, crooked grin. \"A celebratory draft! My purpose remains unshakable!\"", "NOD" },
      { "say", "Glory to the brewer who forged such spirited ale, {pal}!", "ROAR" },
    },
    self_drunk = {
      { "say", "Stand back! This treacherous floor attempts to unbalance me, yet my zeal will NOT yield!", "ROAR" },
      { "emote", "sways dramatically, hiccups loudly, and raises a bold chin. \"Even sideways, my conviction stands tall!\"", "SALUTE" },
      { "say", "I see twice as many shadows to vanquish, {pal}! Let them come - right after I steady my boots!", "CHEER" },
      { "say", "A mighty brew indeed! Clearly brewed to test the mettle of true champions!", "LAUGH" },
    },
    self_smashed = {
      { "emote", "stumbles sideways, lets out a thunderous hiccup, and faces a nearby wall proudly. \"Hold the line, noble wall!\"", "SALUTE" },
      { "say", "I AM COMPLETELY SOBER! It is merely the wicked power of gravity trying to test my devotion!", "ROAR" },
      { "emote", "wobbles hard and hiccups twice with blazing pride. \"No mere barrel can break my spirit! My knees, maybe!\"", "FLEX" },
      { "say", "To glory, {pal}! And to whichever direction forward happens to be right now!", "CHEER" },
    },
    other_sober = {
      { "say", "Hold firm, {who}! Do not let a mere barrel conquer your footing!", "SALUTE" },
      { "say", "Your spirit is mighty, {who}, though your knees appear to be retreating! Drink some water!", "CHUCKLE" },
      { "emote", "steadies a watchful stance beside {who}. \"Stand tall, {who}! No champion falls to ale on my watch!\"", "NOD" },
      { "say", "Fierce dedication at the keg, {who}! Now rally your balance before the floor claims victory!", "CHEER" },
    },
    other_both = {
      { "say", "SIDE BY SIDE, {who}! Neither spinning walls nor slippery floors shall break our glorious stand!", "ROAR" },
      { "emote", "sways fiercely alongside {who} and hiccups. \"Onward, {who}! Together we march - mostly diagonally!\"", "SALUTE" },
      { "say", "Glory to you, {who}, and glory to the second {who} standing just to your left!", "CHEER" },
      { "say", "Nobody doubts our resolve, {who}! Now hold onto my shoulder before we charge the nearest table!", "LAUGH" },
    },
  },

  grizzled = {
    self_tipsy = {
      { "say", "Heh. Good stout brew. Takes the rust right out of the old joints, {pal}.", "NOD" },
      { "say", "Not bad. Tastes like a well-earned break after a rough shift.", "CHUCKLE" },
      { "emote", "grunts approvingly with a lopsided grin. \"Proper pour. Hits the spot.\"", "NOD" },
      { "say", "One warm drink and even the old aches quiet down a notch, {pal}.", "SALUTE" },
    },
    self_drunk = {
      { "say", "Alright, that keg packed a heavier punch than I figured. Floor is tilting.", "CHUCKLE" },
      { "emote", "sways a rough half-step, hiccups gruffly, and scowls. \"Still standing. Barely.\"", "NOD" },
      { "say", "Seen worse storms at sea than this room spinning, {pal}. Barely.", "LAUGH" },
      { "say", "Too old to be challenging top-shelf barrels, and yet here I am.", "NO" },
    },
    self_smashed = {
      { "emote", "stumbles sideways, lets out a gruff hiccup, and steadies against nothing. \"Room's crooked. Not me.\"", "NO" },
      { "say", "Listen here, {pal} - I am sober as a stone! Just happens this stone is rolling downhill!", "LAUGH" },
      { "emote", "wobbles hard and hiccups twice with weathered stubbornness. \"Knees are on strike. Send reinforcements.\"", "CHUCKLE" },
      { "say", "Tell you what, {pal}, you are a solid sort. Both of you. Hang in there.", "SALUTE" },
    },
    other_sober = {
      { "say", "Easy there, {who}. Floor's harder than your skull - drink some water.", "NOD" },
      { "say", "Heh, look at {who} listing like a busted wagon. Pace yourself, rookie.", "CHUCKLE" },
      { "emote", "gives {who} a gruff, amused nod. \"Steady on, {who}. Morning's gonna hit like a freight cart.\"", "NOD" },
      { "say", "Been there, {who}. Sit down before the floor comes up to meet you.", "NO" },
    },
    other_both = {
      { "say", "Heh, look at us, {who} - survived monsters, wars, and battles, laid low by a barrel.", "CHUCKLE" },
      { "emote", "sways beside {who} with a gruff hiccup. \"Hold onto my shoulder, {who}. We'll limp out together.\"", "SALUTE" },
      { "say", "Here is to us, {who}. Tomorrow is future-us's problem.", "CHEER" },
      { "say", "You're alright, {who}. Just quit standing in two places at once.", "LAUGH" },
    },
  },

  humble = {
    self_tipsy = {
      { "say", "Oh my, what a warm, lovely brew! I feel ever so cheerful and light-footed, {pal}!", "CHUCKLE" },
      { "say", "Goodness, that went right to my head! Everything seems extra cozy right now!", "SHY" },
      { "emote", "smiles warmly with a gentle little sway. \"Oh, that is quite strong! Quite nice, though!\"", "BOW" },
      { "say", "I do not drink often, {pal}, yet this brew is truly delightful!", "CHEER" },
    },
    self_drunk = {
      { "say", "Oh dear! Excuse me, {pal}, I think the floor just wiggled right under my feet!", "SHY" },
      { "emote", "sways apologetically and lets out a tiny hiccup. \"Oh! Pardon me! That brew is much stronger than it tasted!\"", "BOW" },
      { "say", "Hehe, oh goodness - everything looks so wonderfully wiggly right now!", "LAUGH" },
      { "say", "I am so sorry if I bump into anyone - my sense of direction wandered off for a moment!", "WAVE" },
    },
    self_smashed = {
      { "emote", "wobbles sideways, hiccups loudly, and inclines politely to a chair. \"Oh, pardon me! After you!\"", "BOW" },
      { "say", "Oh goodness, {pal}, you are just the kindest soul - and so is your twin standing right beside you!", "CHEER" },
      { "emote", "stumbles gently and lets out two sheepish hiccups. \"Oh my! I believe I may have overdone it just a teeny bit!\"", "SHY" },
      { "say", "I am completely fine, truly! Wait - why is the ceiling leaning over to say hello?!", "LAUGH" },
    },
    other_sober = {
      { "say", "Oh my, easy there, {who}! Let me fetch you a nice cool glass of water if the room is spinning!", "BOW" },
      { "say", "Hehe, looks like you are having a wonderful time, {who}! Please do mind your footing!", "CHUCKLE" },
      { "emote", "smiles kindly and keeps an eye on {who}. \"Steady now, {who} - I am right here if you need a steadying arm!\"", "WAVE" },
      { "say", "Oh goodness, {who}, that brew must have been extra strong! Take a gentle breather whenever you like!", "NOD" },
    },
    other_both = {
      { "say", "Oh hehe, {who}, I think we both had a little too much! Let us help each other stay upright!", "LAUGH" },
      { "emote", "sways gently beside {who} with a bashful hiccup. \"Oh dear, {who} - pardon me, we make quite a wobbly pair!\"", "SHY" },
      { "say", "Cheers to you, {who}! Even if the floor is spinning, it is lovely company!", "CHEER" },
      { "say", "Please hold on, {who} - if we walk very slowly together, I am sure we will reach a bench!", "BOW" },
    },
  },
}

-- Pure animal-form-safe drunk emotes (zero hands/fingers/mugs/cups/clothes/weapons, zero spoken words, anim = nil).
D.ANIMAL_LINES = {
  self_tipsy = {
    { "emote", "tilts crookedly on four paws, blinks slowly, and lets out a tiny amused hiccup." },
    { "emote", "sways a little sideways, ears drooping lazily, clearly enjoying a warm buzz." },
    { "emote", "takes an extra bouncy step, hiccups softly, and shakes out ruffled fur with a grin." },
    { "emote", "blinks lopsidedly at the ground and pads in a slightly crooked line." },
  },
  self_drunk = {
    { "emote", "wobbles sideways on crooked paws, hiccups loudly, and squints at the tilting floor." },
    { "emote", "stumbles half a step off balance, hiccups twice, and pretends nothing happened." },
    { "emote", "weaves in a dizzy little loop, blinking cross-eyed after a bit too much strong brew." },
    { "emote", "lists sharply to one side, catches balance with a clumsy hop, and lets out a loud hiccup." },
  },
  self_smashed = {
    { "emote", "stumbles wildly on four paws, hiccups dramatically, and stares in awe at the spinning floor." },
    { "emote", "wobbles like a dizzy cub, hiccups twice, and flops sideways trying to walk straight." },
    { "emote", "blinks crookedly at empty air, hiccups loudly, and circles unsteadily in place." },
    { "emote", "trips over its own paws, lets out a proud hiccup, and nods solemnly at nothing at all." },
  },
  other_sober = {
    { "emote", "sniffs the strong brew fumes around {who}, tilts its head crookedly, and lets out an amused huff." },
    { "emote", "watches {who} wobble with wide, amused eyes and nudges gently to keep {who} upright." },
    { "emote", "pads calmly beside {who}, ears perked in amusement at every crooked step." },
    { "emote", "blinks slowly at {who}'s dizzy swaying and lets out a quiet, teasing snort." },
  },
  other_both = {
    { "emote", "wobbles crookedly beside {who}, hiccups loudly, and leans sideways so neither topples over." },
    { "emote", "blinks cross-eyed at {who}, lets out a cheerful hiccup, and stumbles along in dizzy solidarity." },
    { "emote", "sways in crooked rhythm with {who}, hiccuping happily as the whole room tilts." },
    { "emote", "nudges {who} playfully, trips half a step, and hiccups with wild glee." },
  },
}

-- ---------------------------------------------------------- rendering & pick --

local function trimToLimit(text, limit)
  if #text <= limit then return text end
  local tail = text:sub(-1)
  local close = (tail == '"') and '"' or ""
  local lim = limit - #close
  if lim < 1 then return text:sub(1, limit) end
  local cut = text:sub(1, lim)
  local sp = cut:match("^(.*)%s+%S*$")
  if sp and #sp >= lim - 40 then cut = sp end
  return cut .. close
end

-- Renders one line entry { kind, template, anim } against character who & optional targetName.
-- CRITICAL: runs race accenting FIRST with {who} untouched, THEN substitutes exact targetName.
function D.render(entry, who, targetName, isAnimal)
  if type(entry) ~= "table" or type(entry[2]) ~= "string" then return nil end
  local R = type(ns) == "table" and ns.RpLines or nil
  local V = type(ns) == "table" and ns.RpVoices or nil
  local w = (R and R.who and R.who(who)) or (type(who) == "table" and who) or {}
  local limit = (R and R.LIMIT) or D.LIMIT

  local accented = entry[2]
  if not isAnimal and V and type(V.make) == "function" then
    accented = V.make(accented, w.race, w.strength, w.raceName, w.spec, w.class)
  end

  local text = accented
  if type(targetName) == "string" and targetName ~= "" then
    text = text:gsub("{[Ww]ho}", function() return targetName end)
  end
  if #text > limit then
    text = trimToLimit(text, limit)
  end

  local anim = (not isAnimal) and type(entry[3]) == "string" and entry[3] ~= "" and strupper(entry[3]) or nil
  if anim and R and R.TALK_ANIMS and R.TALK_ANIMS[anim] then anim = nil end
  return { kind = entry[1], text = text, anim = anim, _drunk = true }
end

-- Returns rendered candidate lines for a poolKey ("self_tipsy"|"self_drunk"|"self_smashed"|"other_sober"|"other_both").
function D.linesFor(who, poolKey, targetName, isAnimal)
  local R = type(ns) == "table" and ns.RpLines or nil
  local V = type(ns) == "table" and ns.RpVoices or nil
  local w = (R and R.who and R.who(who)) or (type(who) == "table" and who) or { voice = "jovial" }
  local animal = isAnimal == true or (isAnimal == nil and D.inAnimalForm())
  local raw
  if animal then
    raw = D.ANIMAL_LINES[poolKey]
  else
    local byVoice = D.LINES[w.voice] or D.LINES[V and V.DEFAULT or "jovial"]
    raw = type(byVoice) == "table" and byVoice[poolKey] or nil
  end
  if type(raw) ~= "table" or #raw == 0 then return {} end
  local out = {}
  for _, e in ipairs(raw) do
    local rendered = D.render(e, w, targetName, animal)
    if rendered then out[#out + 1] = rendered end
  end
  return out
end

-- Picks one non-repeating rendered line from poolKey using R.next's shuffle bag when db is provided.
function D.pick(who, poolKey, targetName, db, rng, opts)
  opts = type(opts) == "table" and opts or {}
  local animal = opts.animal
  if animal == nil then animal = D.inAnimalForm() end
  local lines = D.linesFor(who, poolKey, targetName, animal)
  if #lines == 0 then return nil end

  if opts.preferEmote then
    local emotes = {}
    for _, l in ipairs(lines) do
      if l.kind == "emote" then emotes[#emotes + 1] = l end
    end
    if #emotes > 0 then lines = emotes end
  end

  local R = type(ns) == "table" and ns.RpLines or nil
  if R and type(R.next) == "function" and type(db) == "table" then
    local w = R.who and R.who(who) or who
    local bagLines = {}
    for i, l in ipairs(lines) do
      bagLines[i] = { kind = l.kind, text = l.text, anim = l.anim, id = poolKey .. ":" .. i, _drunk = true }
    end
    local picked = R.next(db, w, { key = "@drunk:" .. poolKey, lines = bagLines }, rng)
    if picked then return picked end
  end

  local idx = 1
  if #lines > 1 then
    local r = (rng or math.random)(#lines)
    if type(r) == "number" then
      if r >= 0 and r < 1 then idx = math_floor(r * #lines) + 1
      else idx = math_max(1, math_min(#lines, math_floor(r))) end
    end
  end
  return lines[idx]
end

-- ------------------------------------------ emote / spell drunk mannerisms --
-- Tier-scaled physical flavoring for non-drunk /e emotes & spell casts when you are drunk.
-- Pure 7-bit ASCII, gender-neutral, indoor-safe, weapon-agnostic, Forsaken-safe, animal-safe.

D.TINT_BEATS = {
  [1] = {
    "sways slightly, then ",
    "grins lopsidedly and ",
    "blinks a little too slowly, then ",
  },
  [2] = {
    "sways sideways with a quiet hiccup, then ",
    "squints one eye to aim straight, then ",
    "wobbles a half-step off balance and ",
    "lets out a soft hiccup and ",
  },
  [3] = {
    "stumbles wildly, hiccups loudly, and ",
    "wobbles like a ship in a gale, hiccups, and ",
    "nearly tips over sideways, catches balance, and ",
    "hiccups with dramatic flair, sways hard, and ",
  },
}

D.TINT_ANIMAL_BEATS = {
  [1] = {
    "sways a little crookedly, then ",
    "blinks lopsidedly, then ",
  },
  [2] = {
    "wobbles sideways with a tiny hiccup, then ",
    "tilts crookedly off balance and ",
  },
  [3] = {
    "stumbles sideways with a loud hiccup, then ",
    "wobbles wildly, hiccups twice, and ",
  },
}

D.TINT_SMASHED_ANIMS = { "LAUGH", "CHUCKLE", "CHEER", "DANCE" }

local function pickFrom(list, rng)
  if type(list) ~= "table" or #list == 0 then return nil end
  if #list == 1 then return list[1] end
  local r = (rng or math.random)(#list)
  local idx = 1
  if type(r) == "number" then
    if r >= 0 and r < 1 then idx = math_floor(r * #list) + 1
    else idx = math_max(1, math_min(#list, math_floor(r))) end
  end
  return list[idx]
end

local function isSkippedSit(sit)
  if type(sit) == "string" then
    return D.TINT_SKIP_SITS[strlower(trim(sit))] == true
  end
  if type(sit) == "table" then
    if sit.silent == true then return true end
    local k = type(sit.key) == "string" and strlower(trim(sit.key)) or ""
    if D.TINT_SKIP_SITS[k] then return true end
  end
  return false
end

function D.shouldTint(sit, line, level, rng)
  if not D.enabled() then return false end
  if type(line) ~= "table" or line._drunk == true then return false end
  if isSkippedSit(sit) then return false end
  local lvl = level or D.selfLevel()
  if not lvl or lvl < 1 then return false end
  local chance = D.TINT_CHANCE[lvl] or 0.5
  return (rng or math.random)() < chance
end

-- Returns a NEW tinted copy of line (never mutates input), or line unchanged when ineligible / over limit.
function D.tintLine(line, sit, level, rng)
  if type(line) ~= "table" or type(line.text) ~= "string" or line.text == "" then return line end
  if line._drunk == true then return line end
  if not D.enabled() then return line end
  if isSkippedSit(sit) then return line end
  local lvl = parseLevel(level)
  if lvl == nil then lvl = D.selfLevel() end
  if not lvl or lvl < 1 then return line end

  local animal = D.inAnimalForm()
  local R = type(ns) == "table" and ns.RpLines or nil
  local limit = (R and R.LIMIT) or D.LIMIT
  local newText = line.text
  local newAnim = line.anim

  -- Only add physical beats to /e emote actions starting with a lowercase verb; never alter /say speech words
  -- (WoW natively slurs /say) and never truncate or mangle clickable |H...|h links.
  if line.kind == "emote" and line.text:find("^%l") then
    local pool = animal and D.TINT_ANIMAL_BEATS[lvl] or D.TINT_BEATS[lvl]
    local beat = pickFrom(pool, rng)
    if beat then
      local candidate = beat .. line.text
      if #candidate <= limit then
        newText = candidate
      end
    end
  end

  if lvl >= 3 and not animal and (newAnim == nil or newAnim == "") then
    newAnim = pickFrom(D.TINT_SMASHED_ANIMS, rng)
  end

  if newText == line.text and newAnim == line.anim then
    return line
  end
  local out = {}
  for k, v in pairs(line) do out[k] = v end
  out.text = newText
  out.anim = newAnim
  out._drunk = true
  return out
end

-- ---------------------------------------------------------- /rp drunk --

function D.slash(rest)
  local raw = trim(rest)
  local words = {}
  for w in raw:gmatch("%S+") do words[#words + 1] = w end
  local cmd = strlower(words[1] or "")

  if cmd == "" or cmd == "status" then
    local lvl = D.selfLevel()
    local lbl = D.selfLabel(lvl) or "Sober"
    D.pruneOthers()
    local others = {}
    for _, e in pairs(D.others) do
      others[#others + 1] = e.name .. " (" .. (D.TIER_SHORT[e.level] or "drunk") .. ")"
    end
    tsort(others)
    local otherStr = #others > 0 and table.concat(others, ", ") or "none"
    return "Drunk RP is " .. (D.enabled() and "ON" or "OFF")
      .. " | Self: " .. lbl .. " (" .. tostring(lvl) .. ")"
      .. " | Nearby drunk: " .. otherStr .. "."
  elseif cmd == "on" or cmd == "true" then
    D.setEnabled(true)
    return "Drunk RP is ON: you will act drunk across RP lines and comment on drunk players."
  elseif cmd == "off" or cmd == "false" then
    D.setEnabled(false)
    return "Drunk RP is OFF: drunk RP overrides and mannerisms are paused."
  elseif cmd == "toggle" then
    local nowOn = D.setEnabled(not D.enabled())
    return nowOn
      and "Drunk RP is ON: you will act drunk across RP lines and comment on drunk players."
      or "Drunk RP is OFF: drunk RP overrides and mannerisms are paused."
  elseif cmd == "sober" or cmd == "0" or cmd == "clear" then
    D.setSelf(0)
    return "Drunk RP: self set to Sober (0)."
  elseif cmd == "tipsy" or cmd == "1" then
    D.setSelf(1)
    return "Drunk RP: self set to Tipsy (1)."
  elseif cmd == "drunk" or cmd == "2" then
    D.setSelf(2)
    return "Drunk RP: self set to Drunk (2)."
  elseif cmd == "smashed" or cmd == "3" then
    D.setSelf(3)
    return "Drunk RP: self set to Completely Smashed (3)."
  elseif cmd == "other" then
    local target = words[2]
    if not target or target == "" then
      return "Usage: /rp drunk other <name> [tipsy|drunk|smashed|sober]"
    end
    local lvl = words[3] and parseLevel(words[3]) or 2
    if lvl == nil then
      return "Usage: /rp drunk other <name> [tipsy|drunk|smashed|sober]"
    end
    local shortName = D.short(target)
    if not shortName then return "Usage: /rp drunk other <name> [tipsy|drunk|smashed|sober]" end
    if isMe(shortName) then
      return "Drunk RP: cannot track yourself as another player (use /rp drunk tipsy|drunk|smashed)."
    end
    D.recordOther(shortName, lvl)
    if lvl == 0 then
      return "Drunk RP: cleared " .. shortName .. " (sober)."
    end
    return "Drunk RP: marked " .. shortName .. " as " .. (D.selfLabel(lvl) or "Drunk") .. " (" .. tostring(lvl) .. ")."
  end
  return "Usage: /rp drunk [status|on|off|tipsy|drunk|smashed|sober|other <name> [level]]"
end

return D
