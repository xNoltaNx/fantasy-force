-- FantasyForce Interactive Deathroll Gambling RP (RpDeathroll.lua):
-- Context-driven Deathroll (/rp gamble, /rp deathroll, /rp dr, /rp bet) with
-- Tavern Table UI sync, targeted or open-table offers, blank/open-wager invitations,
-- secret-safe CHAT_MSG_SYSTEM roll tracking, addon-to-addon live dice sync ("FFDR"),
-- live roll history chain, observer callbacks, stakes-aware 13-voice roll lines
-- (normal / tense / coinflip), nudges, victory/loss reactions, rematches, and a
-- 180-second quiet limit that stalls a match (its late roll still counts).
--
-- Plain Lua 5.1 with zero Blizzard frame/global mutations and zero auto-chat.
-- Never calls SendChatMessage or RandomRoll from any event handler.
-- Your own match moves only on the public roll lines the server writes: an addon message
-- can offer, accept, name a stake or a seat, never roll. No gold is moved or recorded here.
-- Race accenting runs BEFORE raw placeholder substitution ({opponent}, {cap}, {wager},
-- {rules}) so player names, numbers, wagers, and rules are never mangled.
--
-- Where things are:
--   DR.game         your match: opening, active, or won/lost until you react to it
--   DR.stalled      a match gone quiet for DR.TIMEOUT: a late roll by the right player brings it back
--   DR.lastResult   the last result you reacted to (or watched yourself play), shown until dismissed
--   DR.remoteTable  someone else's table: one you watch, or an offer you can take (DR.invite)

local _, ns = ...
local DR = (type(ns) == "table" and ns.RpDeathroll) or {}
if type(ns) == "table" then ns.RpDeathroll = DR end

local type, ipairs, pairs, tostring, tonumber, pcall = type, ipairs, pairs, tostring, tonumber, pcall
local floor, max, min = math.floor, math.max, math.min
local strlower, strupper = string.lower, string.upper

DR.TIMEOUT = 180
DR.STALL_KEEP = 1800      -- how old a quiet match may be and still come back after a /reload, or be taken up again
DR.RESULT_KEEP = 43200    -- how old a result may be and still come back after a /reload
DR.WATCH_END_KEEP = 120   -- how long a finished table you only watched stays up
DR.PENDING_SEC = 3        -- how long a roll you pressed may take to come back
DR.CROSS_SEC = 5          -- two offers to each other this close together crossed on the way
DR.JOIN_KEEP = 30
DR.SEEN_KEEP = 180
DR.DEFAULT_WAGER = "10g"
DR.DEFAULT_CAP = 500
DR.DEFAULT_MAX = DR.DEFAULT_CAP
DR.CAP_MAX = 1000000      -- the most /roll takes
DR.LOOT_CAP = 100         -- what everybody rolls for loot
DR.WAGER_MAX = 24         -- the stake box's length
DR.LIMIT = 253
DR.HISTORY_MAX = 12
DR.ADDON_PREFIX = "FFDR"
DR.SYNC_MAX_BYTES = 120
DR.SYNC_THROTTLE = 0.5
DR.MEDIA_BASE = "Interface\\AddOns\\FantasyForce\\Media\\"
DR.VOICES = {
  "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim", "jovial",
  "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}
DR.POOL_KEYS = {
  "offer_target", "offer_open", "offer_target_openwager", "offer_open_openwager",
  "roll_normal", "roll_tense", "roll_coinflip", "nudge", "win", "lose", "rematch",
}
DR.WAGER_TIERS = {
  { key = "none",        minCopper = 0,       tex = nil,                      label = "Open Wager",    tier = 0 },
  { key = "copper",      minCopper = 1,       tex = "RpDrPotCopper.tga",      label = "Copper Stakes", tier = 1 },
  { key = "silver_low",  minCopper = 100,     tex = "RpDrPotSilverLow.tga",   label = "Silver Purse",  tier = 2 },
  { key = "silver_high", minCopper = 2500,    tex = "RpDrPotSilverHigh.tga",  label = "Heavy Silver",  tier = 3 },
  { key = "gold_1",      minCopper = 10000,   tex = "RpDrPotGoldSingle.tga",  label = "Gold Coin",     tier = 4 },
  { key = "gold_2",      minCopper = 20000,   tex = "RpDrPotGoldLow.tga",     label = "Gold Stack",    tier = 5 },
  { key = "gold_5",      minCopper = 50000,   tex = "RpDrPotGold5.tga",       label = "Five-Gold Pot", tier = 6 },
  { key = "gold_10",     minCopper = 100000,  tex = "RpDrPotGold10.tga",      label = "Ten-Gold Pot",  tier = 7 },
  { key = "gold_25",     minCopper = 250000,  tex = "RpDrPotGold25.tga",      label = "High Stakes",   tier = 8 },
  { key = "gold_50",     minCopper = 500000,  tex = "RpDrPotGold50.tga",      label = "Tavern Chest",  tier = 9 },
  { key = "hoard",       minCopper = 1000000, tex = "RpDrPotHoard.tga",       label = "Dragon Hoard",  tier = 10 },
}
DR.game = DR.game
DR.stalled = DR.stalled
DR.lastResult = DR.lastResult
DR.remoteTable = DR.remoteTable
DR.lastMatch = DR.lastMatch
DR.listeners = DR.listeners or {}
DR.lastSyncAt = DR.lastSyncAt or -1e9
DR.lastSyncByKind = DR.lastSyncByKind or {}
DR.lines = {}             -- the last public roll lines, to settle two offers that crossed
DR.lineId = 0
DR.lastEndId = 0          -- the line that ended the last match
DR.seen = {}              -- full names lately seen on roll lines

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

local function clockOr(now)
  return (not isSecret(now) and tonumber(now)) or safeTime()
end

local function safeMyName()
  if type(ns) == "table" and type(ns.rp) == "table" and type(ns.rp.me) == "function" then
    local ok, n = pcall(ns.rp.me)
    if ok and not isSecret(n) and type(n) == "string" and n ~= "" then return n end
  end
  if type(UnitName) == "function" then
    local ok, n = pcall(UnitName, "player")
    if ok and not isSecret(n) and type(n) == "string" and n ~= "" then return n end
  end
  return nil
end

local function clamp(n, lo, hi)
  if n < lo then return lo end
  if n > hi then return hi end
  return n
end

-- ------------------------------------------------------------------ names --
-- WoW Forever's characters have a first and a last name. Players are told apart by the whole name with the realm
-- stripped, never the last name (as FantasyForce.lua does); the first name alone is only for the window and the lines.

-- "Thorgar Ironhide-Forever" -> "Thorgar Ironhide"; nil when empty or secret.
function DR.full(name)
  if isSecret(name) or type(name) ~= "string" then return nil end
  local s = name:gsub("%-.*$", "")
  s = s:gsub("[%.!,;:%?%s]+$", ""):gsub("^%s+", ""):gsub("%s+", " ")
  if s == "" then return nil end
  return s
end

-- The first word of a player's name: what the window and the chat lines call them.
function DR.short(name)
  local s = DR.full(name)
  return s and s:match("^(%S+)") or nil
end

local function hasLast(name)
  return type(name) == "string" and name:find(" ", 1, true) ~= nil
end

-- "exact" when two names are the same; "loose" when one of them is only a first name and it fits; nil when they differ.
local function sameName(a, b)
  a, b = DR.full(a), DR.full(b)
  if not (a and b) then return nil end
  a, b = strlower(a), strlower(b)
  if a == b then return "exact" end
  local fa, fb = a:match("^(%S+)"), b:match("^(%S+)")
  if fa == fb and (a == fa or b == fb) then return "loose" end
  return nil
end
DR.sameName = sameName

-- This character's own name, first and last once the game or the guild roster gave both.
function DR.me(given)
  local n = DR.full(given) or DR.full(safeMyName())
  if not n or hasLast(n) then return n end
  local known
  local ff = type(ns) == "table" and ns.ff or nil
  if type(ff) == "table" and type(ff.names) == "table" and type(ff.names.resolve) == "function" then
    local ok, v = pcall(ff.names.resolve)
    if ok then known = DR.full(v) end
  end
  if not known and type(FantasyForceCharDB) == "table" then known = DR.full(FantasyForceCharDB.fullName) end
  if known and sameName(known, n) then return known end
  return n
end

-- A unit's name, first and last when the game gives both.
function DR.unitName(unit)
  local best
  if type(UnitName) == "function" then
    local ok, v = pcall(UnitName, unit)
    if ok then best = DR.full(v) end
  end
  if best and not hasLast(best) and type(GetUnitName) == "function" then
    local ok, v = pcall(GetUnitName, unit, true)
    local n = ok and DR.full(v) or nil
    if n and hasLast(n) and sameName(n, best) then best = n end
  end
  if best and not hasLast(best) and type(UnitFullName) == "function" then
    local ok, v = pcall(UnitFullName, unit)
    local n = ok and DR.full(v) or nil
    if n and hasLast(n) and sameName(n, best) and (unit == "player" or not sameName(n, DR.me())) then best = n end
  end
  if best and not hasLast(best) and type(ns) == "table" and type(ns.fullName) == "function" then
    local ok, v = pcall(ns.fullName, best)
    local n = ok and DR.full(v) or nil
    if n and hasLast(n) and sameName(n, best) then best = n end
  end
  return best
end

-- Your target's name when it's another player you could play: a friend, and one the game says so of (a hidden answer
-- counts as no). First and last name when the game gives both.
function DR.friendlyTarget()
  local rp = type(ns) == "table" and ns.rp or nil
  if type(rp) ~= "table" or type(rp.target) ~= "function" then return nil end
  local ok, name = pcall(rp.target)
  name = ok and DR.full(name) or nil
  if not name then return nil end
  local function ask(fn, a, b)
    if type(fn) ~= "function" then return nil end
    local ran, v = pcall(fn, a, b)
    if not ran or isSecret(v) then return nil end
    return v and true or false
  end
  local foe = ask(UnitCanAttack, "player", "target")
  if foe or (foe == nil and not ask(UnitIsFriend, "player", "target")) then return nil end
  local own = ask(UnitIsUnit, "target", "player")
  if own or (own == nil and sameName(name, DR.me()) == "exact") then return nil end
  local full = DR.unitName("target")
  return sameName(full, name) and full or name
end

local UNITS = { "target","focus", "mouseover", "targettarget" }
for i = 1, 4 do UNITS[#UNITS + 1] = "party" .. i end
for i = 1, 40 do UNITS[#UNITS + 1] = "raid" .. i end
for i = 1, 40 do UNITS[#UNITS + 1] = "nameplate" .. i end

-- Whether a first name alone could mean somebody else near you than the player we have in mind (full may be a first
-- name too, when that's all we know of them).
local function sharedFirst(name, full)
  local first = DR.short(name)
  if not first then return false end
  first = strlower(first)
  local found, n = {}, 0
  local function add(v)
    if not hasLast(v) then return end
    local low = strlower(v)
    if low:match("^(%S+)") == first and not found[low] then
      found[low] = true
      n = n + 1
    end
  end
  for _, u in ipairs(UNITS) do
    local ok, isP = false, nil
    if type(UnitIsPlayer) == "function" then ok, isP = pcall(UnitIsPlayer, u) end
    if ok and not isSecret(isP) and isP then add(DR.unitName(u)) end
  end
  local t = safeTime()
  for k, at in pairs(DR.seen) do
    if t - at <= DR.SEEN_KEEP then add(k) end
  end
  add(DR.me())
  full = DR.full(full)
  if hasLast(full) then return n - (found[strlower(full)] and 1 or 0) > 0 end
  return n > 1
end

local function rememberName(full, t)
  if not hasLast(full) then return end
  for k, at in pairs(DR.seen) do
    if t - at > DR.SEEN_KEEP then DR.seen[k] = nil end
  end
  DR.seen[full] = t
end

-- --------------------------------------------------------------- observers --

function DR.listen(fn)
  if type(fn) ~= "function" then return nil end
  for _, existing in ipairs(DR.listeners) do
    if existing == fn then
      return function() DR.unlisten(fn) end
    end
  end
  DR.listeners[#DR.listeners + 1] = fn
  return function() DR.unlisten(fn) end
end

function DR.unlisten(fn)
  for i = #DR.listeners, 1, -1 do
    if DR.listeners[i] == fn then table.remove(DR.listeners, i) end
  end
end

-- Every change of a match or a table ends here: it's saved, the one timer is set for the next deadline, and the
-- window is told.
function DR.notify(event, payload)
  DR.save()
  DR.arm()
  if type(DR.onChange) == "function" then
    pcall(DR.onChange, event, payload)
  end
  for _, fn in ipairs(DR.listeners) do
    pcall(fn, event, payload)
  end
end

-- ------------------------------------------------------------------ stakes --

local COINS = {
  g = 10000, gp = 10000, gold = 10000, golds = 10000,
  s = 100, sp = 100, silver = 100, silvers = 100,
  c = 1, cp = 1, copper = 1, coppers = 1,
}
local NO_STAKE = { [""] = true, open = true, ask = true, friendly = true, none = true }
local JOINERS = { [""] = true, ["and"] = true, [","] = true, ["+"] = true, ["&"] = true }
DR.STAKE_HELP = "That stake isn't clear. Try 5g, 1g 50s or 1,000g."
DR.BUSY_HELP = "Finish or reset your match first."

-- Reads the coin in a stake text: copper, nil, { n, coin of its first amount }. "1g 50s", "1,000g", "1 000g", "1000 gp",
-- "10 golds" and a bare "5" (gold) are read; text with no coin in it ("a cold beer") is 0 copper. A text that could be
-- taken two ways ("-5g", "5g or 10g", "10-20g", "1.000g", "2k") is 0 copper and "unclear": never offered.
function DR.parseStake(text)
  if isSecret(text) or type(text) ~= "string" then return 0 end
  local s = strlower(text):gsub("^%s+", ""):gsub("%s+$", "")
  if NO_STAKE[s] then return 0 end
  if s:find("|", 1, true) then return 0, "unclear" end
  local i, total, amounts, bare, used, first, lastEnd = 1, 0, 0, nil, {}, nil, nil
  while i <= #s do
    if not s:find("^%d", i) then
      i = i + 1
    else
      -- what stands right before the number: a minus or a range, a letter, a stray point
      local dash = s:sub(1, i - 1):match("(.?)%-%s*$")
      if dash and not dash:find("%a") then return 0, "unclear" end
      if i > 1 and i ~= lastEnd and s:find("^[%a%.,]", i - 1) then return 0, "unclear" end
      local digits = s:match("^%d+", i)
      local j = i + #digits
      local sep = s:sub(j, j)
      if #digits <= 3 and (sep == "," or sep == " ") then
        while s:sub(j, j) == sep and s:find("^%d%d%d", j + 1) and not s:find("^%d", j + 4) do
          digits = digits .. s:sub(j + 1, j + 3)
          j = j + 4
        end
      end
      local frac = s:match("^%.(%d+)", j)
      if frac then
        if #frac == 3 then return 0, "unclear" end
        j = j + 1 + #frac
        digits = digits .. "." .. frac
      end
      if s:find("^[%.,]%d", j) then return 0, "unclear" end
      local val = tonumber(digits)
      local gap, word = s:match("^(%s*)(%a*)", j)
      local after = j + #gap + #word
      local coin = COINS[word]
      if coin then
        if used[coin] then return 0, "unclear" end
        if amounts > 0 then
          local between = s:sub(lastEnd, i - 1):gsub("%s+", "")
          if not JOINERS[between] then return 0, "unclear" end
        end
        used[coin] = true
        amounts = amounts + 1
        total = total + floor((val + 0.0) * coin + 0.5)
        first = first or { n = floor(val), coin = coin }
        lastEnd = after
      else
        if word ~= "" and gap == "" and s:find("^%d", after) then return 0, "unclear" end
        if word == "k" or word == "kg" then return 0, "unclear" end
        if word == "" then bare = (bare == nil) and val or false end
      end
      i = max(after, i + 1)
    end
  end
  if amounts > 0 and bare ~= nil then return 0, "unclear" end
  if amounts == 0 and bare and s:find("^[%d%., ]+$") then
    total = floor((bare + 0.0) * 10000 + 0.5)
    first = { n = floor(bare), coin = 10000 }
  end
  if total ~= total or total > 1e11 then return 0, "unclear" end
  return total, nil, first
end

function DR.money(copper)
  local g, s, c = floor(copper / 10000), floor(copper / 100) % 100, copper % 100
  local t = {}
  if g > 0 then t[#t + 1] = ("%.0fg"):format(g) end
  if s > 0 then t[#t + 1] = ("%.0fs"):format(s) end
  if c > 0 then t[#t + 1] = ("%.0fc"):format(c) end
  return table.concat(t, " ")
end

-- Classifies any wager string into one of 11 visual pot tiers (none + 10 coin-stack tiers).
-- Returns tierKey, info = { key, tex, path, label, copper, tier }.
function DR.wagerTier(wagerStr)
  local copper, why = DR.parseStake(wagerStr)
  local chosen = DR.WAGER_TIERS[1]
  if copper > 0 then
    for i = #DR.WAGER_TIERS, 2, -1 do
      local spec = DR.WAGER_TIERS[i]
      if copper >= spec.minCopper then
        chosen = spec
        break
      end
    end
  end
  local info = {
    key = chosen.key,
    tex = chosen.tex,
    path = chosen.tex and (DR.MEDIA_BASE .. chosen.tex) or nil,
    label = why and "Unclear Stake" or chosen.label,
    copper = copper,
    tier = chosen.tier,
  }
  return chosen.key, info
end

-- "friendly" (or "none") as a stake: nothing rides on it. A blank box is an open wager instead: either side may name it.
local function readWager(wager, openWager)
  local w = (not isSecret(wager) and type(wager) == "string" and wager ~= "") and wager or nil
  if w then
    local low = strlower(w):gsub("^%s+", ""):gsub("%s+$", "")
    if low == "friendly" or low == "none" then return nil, false, true end
    if low == "open" or low == "ask" or low == "" then return nil, true, false end
    return w, false, false
  end
  if openWager then return nil, true, false end
  return nil, false, true
end
DR.readWager = readWager

-- A starting cap /roll takes: a whole number from 2 to DR.CAP_MAX; anything else is the default.
function DR.cleanCap(v)
  local n = tonumber(v)
  if type(n) ~= "number" or n ~= n or n > DR.CAP_MAX or n == -math.huge then return DR.DEFAULT_CAP end
  return max(2, floor(n))
end

-- ------------------------------------------------------------- roll lines --

-- The game's own roll line ("%s rolls %d (%d-%d)" in the client's language, its fields in any order) as a pattern.
local function rollPattern(fmt)
  local out, order, pos, auto = { "^" }, {}, 1, 0
  while pos <= #fmt do
    local a, b, idx, conv = fmt:find("^%%(%d+)%$([sd])", pos)
    if not a then
      a, b, conv = fmt:find("^%%([sd])", pos)
      if a then
        auto = auto + 1
        idx = auto
      end
    end
    if a then
      order[#order + 1] = tonumber(idx)
      out[#out + 1] = conv == "s" and "(.-)" or "(%d+)"
      pos = b + 1
    else
      local ch = fmt:sub(pos, pos)
      if ch == "%" and fmt:sub(pos + 1, pos + 1) == "%" then pos = pos + 1 end
      out[#out + 1] = ch:find("%w") and ch or (ch:byte() < 128 and "%" .. ch or ch)
      pos = pos + 1
    end
  end
  out[#out + 1] = "$"
  local has = {}
  for _, n in ipairs(order) do has[n] = true end
  if #order ~= 4 or not (has[1] and has[2] and has[3] and has[4]) then return nil end
  return { pattern = table.concat(out), order = order }
end
local ENGLISH = rollPattern("%s rolls %d (%d-%d)")
local patterns = {}

local function readLine(text, p)
  local got = { text:match(p.pattern) }
  if got[1] == nil then return nil end
  local f = {}
  for i, n in ipairs(p.order) do f[n] = got[i] end
  local val, lo, hi = tonumber(f[2]), tonumber(f[3]), tonumber(f[4])
  if not (type(f[1]) == "string" and val and lo and hi) then return nil end
  return f[1], val, lo, hi
end

-- A public roll line's name, roll and range, or nil: the client's language first, then English.
function DR.parseRollLine(text)
  if isSecret(text) or type(text) ~= "string" or text == "" then return nil end
  local fmt = RANDOM_ROLL_RESULT
  if not isSecret(fmt) and type(fmt) == "string" and fmt ~= "" then
    if patterns[fmt] == nil then patterns[fmt] = rollPattern(fmt) or false end
    if patterns[fmt] then
      local name, val, lo, hi = readLine(text, patterns[fmt])
      if name then return name, val, lo, hi end
    end
  end
  return readLine(text, ENGLISH)
end

-- ---------------------------------------------------- saved over a /reload --

local function epoch()
  if type(time) == "function" then
    local ok, v = pcall(time)
    if ok and not isSecret(v) and type(v) == "number" then return v end
  end
  return nil
end

local GAME_FIELDS = { "state", "opponent", "opponentFull", "openTable", "wager", "openWager", "friendly", "offerOnly",
  "startMax", "cap", "turn", "rolls", "opponentAccepted", "fromOpen", "settled" }
local LAST_FIELDS = { "opponent", "opponentFull", "wager", "openWager", "friendly", "startMax" }

local function pick(from, fields)
  local out = {}
  for _, k in ipairs(fields) do
    local v = from[k]
    if type(v) == "string" or type(v) == "number" or type(v) == "boolean" then out[k] = v end
  end
  return out
end

local function packGame(g, t, e)
  if type(g) ~= "table" then return nil end
  local s = pick(g, GAME_FIELDS)
  s.at = e - max(0, t - (tonumber(g.updatedAt) or t))
  s.history = {}
  for i, h in ipairs(g.history or {}) do
    s.history[i] = { who = h.who, val = h.val, cap = h.cap, isMe = h.isMe and true or false }
  end
  return s
end

-- Keeps the match, a quiet one, the last result and the rematch details for this character.
function DR.save()
  if type(FantasyForceCharDB) ~= "table" then return end
  DR.restored = true
  if not (DR.game or DR.stalled or DR.lastResult or DR.lastMatch) then
    FantasyForceCharDB.rpDeathroll = nil
    return
  end
  local e = epoch()
  if not e then return end
  local t = safeTime()
  FantasyForceCharDB.rpDeathroll = {
    game = packGame(DR.game, t, e),
    stalled = packGame(DR.stalled, t, e),
    result = packGame(DR.lastResult, t, e),
    last = type(DR.lastMatch) == "table" and pick(DR.lastMatch, LAST_FIELDS) or nil,
  }
end

local STATES = { opening = true, active = true, won = true, lost = true }
local function wholeIn(v, lo, hi)
  return type(v) == "number" and v == v and v >= lo and v <= hi and v == floor(v)
end

local function unpackGame(s, t, e)
  if type(s) ~= "table" or not STATES[s.state] or type(s.at) ~= "number" then return nil end
  if not (wholeIn(s.startMax, 2, DR.CAP_MAX) and wholeIn(s.cap, 1, s.startMax) and wholeIn(s.rolls, 0, 1e6)) then return nil end
  if s.state == "active" and s.turn ~= "me" and s.turn ~= "them" then return nil end
  local g = pick(s, GAME_FIELDS)
  local age = max(0, e - s.at)
  g.updatedAt, g.startedAt = t - age, t - age
  g.crossed = true
  g.history = {}
  for _, h in ipairs(type(s.history) == "table" and s.history or {}) do
    if type(h) == "table" and wholeIn(h.val, 1, DR.CAP_MAX) and wholeIn(h.cap, 2, DR.CAP_MAX) then
      g.history[#g.history + 1] = { who = type(h.who) == "string" and h.who or "?", val = h.val, cap = h.cap,
        at = g.updatedAt, isMe = h.isMe and true or false }
    end
  end
  g.lastRoll = g.history[#g.history]
  return g, age
end

local function isOver(g)
  return type(g) == "table" and (g.state == "won" or g.state == "lost")
end

-- Puts back what a /reload or a disconnect took, when it's recent.
function DR.restore(now)
  if DR.restored or type(FantasyForceCharDB) ~= "table" then return false end
  DR.restored = true
  local s, e, t = FantasyForceCharDB.rpDeathroll, epoch(), clockOr(now)
  if type(s) ~= "table" or not e then return false end
  if type(s.last) == "table" and not DR.lastMatch then DR.lastMatch = pick(s.last, LAST_FIELDS) end
  if DR.game then return false end
  local g, age = unpackGame(s.game or s.stalled, t, e)
  if g and isOver(g) then
    if age <= DR.RESULT_KEEP then DR.game = g end
  elseif g then
    if age <= DR.TIMEOUT and s.game then
      DR.game = g
    elseif age <= DR.STALL_KEEP and g.rolls > 0 and g.opponent then
      g.stalled = true
      DR.stalled = g
    end
  end
  local r, rAge = unpackGame(s.result, t, e)
  if r and isOver(r) and rAge <= DR.RESULT_KEEP and not DR.game then DR.lastResult = r end
  DR.notify("restored", { game = DR.game })
  return true
end

-- ------------------------------------------------------- addon live sync --

function DR.registerPrefix()
  local reg = (type(C_ChatInfo) == "table" and C_ChatInfo.RegisterAddonMessagePrefix) or RegisterAddonMessagePrefix
  if type(reg) ~= "function" then return false end
  local ok, res = pcall(reg, DR.ADDON_PREFIX)
  return ok and res and true or false
end

-- wide: letters outside ASCII are kept (a name's); a stake is plain ASCII.
local function sanitizeField(v, maxLen, wide)
  if isSecret(v) or v == nil then return "*" end
  local s = tostring(v):gsub("^%s+", ""):gsub("%s+$", "")
  if s == "" then return "*" end
  local out = {}
  local limit = maxLen or 24
  for i = 1, #s do
    local b = string.byte(s, i)
    if (b >= 32 and b <= 126 and b ~= 124) or (wide and b >= 128) then
      out[#out + 1] = string.char(b)
      if #out >= limit then break end
    end
  end
  local clean = table.concat(out):gsub("^%s+", ""):gsub("%s+$", "")
  if clean == "" then return "*" end
  return clean
end

local function safeBoolCall(fn, ...)
  if type(fn) ~= "function" then return false end
  local ok, v = pcall(fn, ...)
  if not ok or isSecret(v) then return false end
  return v and true or false
end

local function safeNumCall(fn)
  if type(fn) ~= "function" then return 0 end
  local ok, v = pcall(fn)
  if not ok or isSecret(v) then return 0 end
  return tonumber(v) or 0
end

local GROUP_UNITS = {}
for i = 1, 4 do GROUP_UNITS[#GROUP_UNITS + 1] = "party" .. i end
for i = 1, 40 do GROUP_UNITS[#GROUP_UNITS + 1] = "raid" .. i end

-- Whether a party/raid unit is physically nearby (~28-40 yds out of combat; ~100 yds visibility fallback).
local function unitNearby(u)
  if not safeBoolCall(UnitExists, u) or not safeBoolCall(UnitIsPlayer, u) then return false end
  if safeBoolCall(UnitIsUnit, u, "player") then return false end
  if not safeBoolCall(InCombatLockdown) and type(CheckInteractDistance) == "function" then
    local ok, close = pcall(CheckInteractDistance, u, 4)
    if ok and not isSecret(close) and close == true then return true end
  end
  if type(UnitInRange) == "function" then
    local ok, inR, checked = pcall(UnitInRange, u)
    if ok and not isSecret(checked) and checked == true and not isSecret(inR) then
      return inR == true
    end
  end
  if type(UnitIsVisible) == "function" then
    local ok, vis = pcall(UnitIsVisible, u)
    if ok and not isSecret(vis) then return vis == true end
  end
  return false
end

-- Whether either named player is a nearby member of our current party or raid.
function DR.isNearbyGroup(who, opp)
  if not (who or opp) then return false end
  for _, u in ipairs(GROUP_UNITS) do
    if safeBoolCall(UnitExists, u) and safeBoolCall(UnitIsPlayer, u) and not safeBoolCall(UnitIsUnit, u, "player") then
      local n = DR.unitName(u)
      if n and ((who and sameName(n, who)) or (opp and sameName(n, opp))) then
        if unitNearby(u) then return true end
      end
    end
  end
  return false
end

local function targetMatches(opp)
  if not opp then return false end
  if not safeBoolCall(UnitExists, "target") or not safeBoolCall(UnitIsPlayer, "target") then return false end
  return sameName(DR.unitName("target"), opp) ~= nil
end

-- true: confirmed in our party/raid; false: confirmed NOT in our party/raid; nil: unknown.
local function unitInMyGroup(opp)
  if not opp then return nil end
  if targetMatches(opp) and (type(UnitInParty) == "function" or type(UnitInRaid) == "function") then
    if safeBoolCall(UnitInParty, "target") or safeBoolCall(UnitInRaid, "target") then return true end
    return false
  end
  local sawAny = false
  for _, u in ipairs(GROUP_UNITS) do
    if safeBoolCall(UnitExists, u) and safeBoolCall(UnitIsPlayer, u) and not safeBoolCall(UnitIsUnit, u, "player") then
      sawAny = true
      local n = DR.unitName(u)
      if n and sameName(n, opp) then return true end
    end
  end
  return sawAny and false or nil
end

-- true: confirmed in our guild; false: confirmed NOT in our guild; nil: unknown.
local function unitInMyGuild(opp)
  if not opp or not safeBoolCall(IsInGuild) then return false end
  local myG
  if type(GetGuildInfo) == "function" then
    local ok, g = pcall(GetGuildInfo, "player")
    if ok and not isSecret(g) and type(g) == "string" and g ~= "" then myG = g end
  end
  if targetMatches(opp) and type(GetGuildInfo) == "function" then
    local ok, tg = pcall(GetGuildInfo, "target")
    if ok and not isSecret(tg) and type(tg) == "string" and tg ~= "" then
      return myG ~= nil and tg == myG
    end
  end
  local nMembers = safeNumCall(GetNumGuildMembers)
  if nMembers > 0 and type(GetGuildRosterInfo) == "function" then
    for i = 1, nMembers do
      local ok, rName = pcall(GetGuildRosterInfo, i)
      if ok and not isSecret(rName) and type(rName) == "string" and sameName(rName, opp) then
        return true
      end
    end
    return false
  end
  if type(FantasyForceDB) == "table" and type(FantasyForceDB.guild) == "table"
    and type(FantasyForceDB.guild.members) == "table" then
    local any = false
    for mName in pairs(FantasyForceDB.guild.members) do
      any = true
      if sameName(mName, opp) then return true end
    end
    if any then return false end
  end
  return nil
end

-- Resolves a WHISPER-deliverable name for a peer (preserves raw sender when learned from CHAT_MSG_ADDON).
function DR.whisperTarget(opp, raw)
  if not isSecret(raw) and type(raw) == "string" and raw ~= "" then return raw end
  if not opp then return nil end
  if targetMatches(opp) then
    if type(UnitFullName) == "function" then
      local ok, n, r = pcall(UnitFullName, "target")
      if ok and not isSecret(n) and type(n) == "string" and sameName(n, opp) and not sameName(n, DR.me()) then
        local full = DR.unitName("target")
        if full and hasLast(full) and not hasLast(n) and sameName(full, n) then n = full end
        if not isSecret(r) and type(r) == "string" and r ~= "" then return n .. "-" .. r end
        return n
      end
    end
    if type(GetUnitName) == "function" then
      local ok, v = pcall(GetUnitName, "target", true)
      if ok and not isSecret(v) and type(v) == "string" and sameName(v, opp) then return v end
    end
  end
  if type(ns) == "table" and type(ns.fullName) == "function" then
    local ok, full = pcall(ns.fullName, opp)
    if ok and not isSecret(full) and type(full) == "string" and full ~= "" and sameName(full, opp) then return full end
  end
  return DR.full(opp)
end

function DR.syncChannel()
  -- a dungeon finder's or a battleground's group talks in its own channel, not in party or raid
  if type(LE_PARTY_CATEGORY_INSTANCE) == "number" and safeBoolCall(IsInGroup, LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
  if safeBoolCall(IsInRaid) or safeNumCall(GetNumRaidMembers) > 0 then return "RAID" end
  if safeBoolCall(IsInGroup) or safeNumCall(GetNumPartyMembers) > 0 then return "PARTY" end
  if safeBoolCall(IsInGuild) then return "GUILD" end
  return nil
end

function DR.sendSync(kind, payload, now, force, targetOpp, targetRaw, viaWhisper)
  if type(payload) ~= "string" or payload == "" or #payload > DR.SYNC_MAX_BYTES then return false end
  local chan = DR.syncChannel()
  local wTarget = targetOpp and DR.whisperTarget(targetOpp, targetRaw) or nil
  if not chan and not wTarget then return false end
  local t = clockOr(now)
  local key = tostring(kind or "SYNC")
  local last = DR.lastSyncByKind[key] or -1e9
  if not force and (t - last) < DR.SYNC_THROTTLE then return false end
  local sendFn = (type(C_ChatInfo) == "table" and C_ChatInfo.SendAddonMessage) or SendAddonMessage
  if type(sendFn) ~= "function" then return false end
  DR.lastSyncByKind[key] = t
  DR.lastSyncAt = t
  local sent = false
  if chan then
    local ok = pcall(sendFn, DR.ADDON_PREFIX, payload, chan)
    if ok then sent = true end
  end
  if targetOpp then
    local needDirect, useGuild = false, false
    if viaWhisper or not chan then
      needDirect = true
    elseif chan == "PARTY" or chan == "RAID" or chan == "INSTANCE_CHAT" then
      if unitInMyGroup(targetOpp) == false then
        if safeBoolCall(IsInGuild) and unitInMyGuild(targetOpp) == true then
          useGuild = true
        else
          needDirect = true
        end
      end
    elseif chan == "GUILD" then
      if unitInMyGuild(targetOpp) == false then
        needDirect = true
      end
    end
    if useGuild then
      local ok = pcall(sendFn, DR.ADDON_PREFIX, payload, "GUILD")
      if ok then sent = true end
    elseif needDirect and wTarget then
      local ok = pcall(sendFn, DR.ADDON_PREFIX, payload, "WHISPER", wTarget)
      if ok then sent = true end
    end
  end
  return sent
end

-- KIND|from|to|...: full names, or first names if the message would be too long.
local function wireMsg(kind, from, to, ...)
  local rest = table.concat({ ... }, "|")
  if rest ~= "" then rest = "|" .. rest end
  local msg = kind .. "|" .. sanitizeField(DR.full(from), 40, true) .. "|" .. sanitizeField(DR.full(to), 40, true) .. rest
  if #msg > DR.SYNC_MAX_BYTES then
    msg = kind .. "|" .. sanitizeField(DR.short(from), 24, true) .. "|" .. sanitizeField(DR.short(to), 24, true) .. rest
  end
  return msg
end

local function wireStake(g)
  if g.wager then return sanitizeField(g.wager, DR.WAGER_MAX) end
  return g.friendly and "friendly" or "*"
end

local function opponentOf(g)
  return g.opponentFull or g.opponent
end

function DR.broadcastOffer(game, now)
  local g = type(game) == "table" and game or DR.game
  if not g then return false end
  local t = clockOr(now)
  local startMax = ("%.0f"):format(floor(tonumber(g.startMax) or DR.DEFAULT_MAX))
  local fields = { wireStake(g), startMax }
  -- "again": this offer follows a match with the same player, so it isn't one that crossed with theirs
  local e = DR.lastEnd
  if e and t - e.at <= 2 * DR.CROSS_SEC and sameName(e.opponent, opponentOf(g)) then fields[3] = "again" end
  local opp = opponentOf(g)
  return DR.sendSync("OFFER", wireMsg("OFFER", DR.me() or "Player", opp, fields[1], fields[2], fields[3]),
    now, true, opp, g.peerRaw, g.viaWhisper)
end

function DR.broadcastRoll(roller, opponent, val, prevCap, wager, now, peerRaw, viaWhisper)
  local vNum = floor(tonumber(val) or 0)
  local cNum = floor(tonumber(prevCap) or 0)
  if vNum < 1 or cNum < 2 or vNum > cNum then return false end
  local msg = wireMsg("ROLL", DR.full(roller) or DR.me() or "Player", opponent, ("%.0f"):format(vNum), ("%.0f"):format(cNum),
    sanitizeField(wager, DR.WAGER_MAX))
  local g = DR.game or DR.stalled
  if peerRaw == nil and type(g) == "table" and opponent and sameName(opponentOf(g), opponent) then
    peerRaw, viaWhisper = g.peerRaw, g.viaWhisper
  end
  return DR.sendSync("ROLL", msg, now, false, opponent, peerRaw, viaWhisper)
end

function DR.broadcastReset(now, targetOpp, peerRaw, viaWhisper)
  return DR.sendSync("RESET", "RESET|" .. sanitizeField(DR.me() or "Player", 40, true), now, true, targetOpp, peerRaw, viaWhisper)
end

local function splitPipe(msg)
  local parts = {}
  local pos = 1
  local len = #msg
  while pos <= len do
    local sep = msg:find("|", pos, true)
    if sep then
      parts[#parts + 1] = msg:sub(pos, sep - 1)
      pos = sep + 1
      if pos > len then parts[#parts + 1] = "" end
    else
      parts[#parts + 1] = msg:sub(pos)
      break
    end
  end
  return parts
end

-- A peer's roll number: a whole number from lo to DR.REMOTE_MAX, else nil. tonumber takes "1e999" (inf) and, on some
-- clients, "nan" and "inf": a nan passes every range check (each comparison is false) and showed "rolled nan".
DR.REMOTE_MAX = DR.CAP_MAX
local function peerNum(s, lo)
  local n = tonumber(s)
  if type(n) ~= "number" or n ~= n or n < lo or n > DR.REMOTE_MAX then return nil end
  return floor(n)
end

local function peerField(s)
  if s == nil or s == "" or s == "*" then return nil end
  return s
end

-- A stake as a message carries it: wager, openWager, friendly.
local function peerStake(s)
  s = peerField(s)
  if not s then return nil, true, false end
  return readWager(s:sub(1, DR.WAGER_MAX), true)
end

local function isMe(name)
  return sameName(name, DR.me()) ~= nil
end

local function starterOf(rt) return rt.starterFull or rt.starter end
local function takerOf(rt) return rt.opponentFull or rt.opponent end

-- Whether you're one of a table's two players.
local function mineTable(rt)
  return type(rt) == "table" and ((rt.opponent ~= nil and isMe(takerOf(rt))) or isMe(starterOf(rt)))
end

local function inTable(rt, name)
  return sameName(starterOf(rt), name) ~= nil or (rt.opponent ~= nil and sameName(takerOf(rt), name) ~= nil)
end

-- Whether a watched table is still going (not ended, not timed out). One you play in by typing /roll waits longer.
local function liveTable(rt, t)
  if type(rt) ~= "table" or rt.state == "ended" then return false end
  local keep = (rt.lastRoll and mineTable(rt)) and DR.STALL_KEEP or DR.TIMEOUT
  return (t - (tonumber(rt.updatedAt) or 0)) <= keep
end

local function newTable(state, starter, opp, startMax, t, dist, senderRaw)
  DR._tableSeq = (DR._tableSeq or 0) + 1
  return {
    id = DR._tableSeq,
    state = state,
    starter = DR.short(starter), starterFull = DR.full(starter),
    opponent = DR.short(opp), opponentFull = DR.full(opp),
    startMax = startMax, cap = startMax,
    history = {}, lastRoll = nil, rolls = 0, updatedAt = t,
    dist = type(dist) == "string" and dist or nil,
    senderRaw = type(senderRaw) == "string" and senderRaw ~= "" and senderRaw or nil,
    viaWhisper = dist == "WHISPER" and true or false,
  }
end

local function pushHistory(tbl, entry)
  if type(tbl.history) ~= "table" then tbl.history = {} end
  tbl.history[#tbl.history + 1] = entry
  while #tbl.history > DR.HISTORY_MAX do
    table.remove(tbl.history, 1)
  end
  tbl.lastRoll = entry
end

local function setLastMatch(g)
  DR.lastMatch = {
    opponent = g.opponent, opponentFull = g.opponentFull,
    wager = g.wager, openWager = g.openWager, friendly = g.friendly,
    startMax = g.startMax,
  }
end

-- One roll on a watched table, from the public line or from the roller's own message: whichever comes second is the
-- same roll and counts once. A table you play in by typing /roll leaves you its result.
local function watchRoll(rt, name, val, cap, t, src, dist, quiet)
  for _, h in ipairs(rt.history) do
    if h.val == val and h.cap == cap and not h[src] and t - h.at <= 10 and sameName(h.full, name) then
      h[src] = true
      return false
    end
  end
  local entry = { who = DR.short(name), full = DR.full(name), val = val, cap = cap, at = t, isMe = isMe(name), [src] = true }
  pushHistory(rt, entry)
  rt.rolls = rt.rolls + 1
  rt.cap = val
  rt.updatedAt = t
  rt.state = (val == 1) and "ended" or "active"
  local mine = mineTable(rt)
  if val == 1 and mine and not DR.game then
    local other = isMe(starterOf(rt)) and takerOf(rt) or starterOf(rt)
    local r = {
      state = entry.isMe and "lost" or "won",
      opponent = DR.short(other), opponentFull = DR.full(other),
      wager = rt.wager, openWager = rt.openWager, friendly = rt.friendly,
      startMax = rt.startMax, cap = 1, rolls = rt.rolls,
      history = rt.history, lastRoll = entry, startedAt = t, updatedAt = t, opponentAccepted = true,
    }
    DR.lastResult = r
    DR.lastEndId = DR.lineId
    DR.lastEnd = { opponent = other, at = t }
    setLastMatch(r)
    quiet = false
  end
  if quiet then return true end -- caught up with, not seen happen: the window just shows it
  DR.notify("peer_roll", {
    remote = rt,
    roller = entry.who,
    opponent = rt.opponent,
    val = val,
    cap = cap,
    wager = rt.wager,
    isMe = entry.isMe,
    isLoss = (val == 1 and mine and entry.isMe),
    isWin = (val == 1 and mine and not entry.isMe),
    isSpectator = not mine,
    dist = type(dist) == "string" and dist or nil,
  })
  return true
end

-- The offer you can take: a table naming you, or an open one, that's still going. Returns the table, whether it names
-- you, and whether the next roll is yours. Nil while you're in a match.
function DR.invite(now)
  local rt = DR.remoteTable
  if (DR.game and not isOver(DR.game)) or DR.stalled or not liveTable(rt, clockOr(now)) then return nil end
  if isMe(starterOf(rt)) and not (rt.opponent and sameName(takerOf(rt), DR.me()) == "exact") then return nil end
  if rt.opponent and not isMe(takerOf(rt)) then return nil end
  local last = rt.lastRoll
  return rt, rt.opponent ~= nil, not (last and last.isMe)
end

local playLine, commit, crossOffers, takeSeat, watchLine

local function onOffer(parts, who, opp, dist, t, senderRaw)
  local startMax = peerNum(parts[5], 2)
  if not startMax then return false end
  local wager, openWager, friendly = peerStake(parts[4])
  local toMe = opp ~= nil and isMe(opp)
  if toMe and crossOffers(who, { wager = wager, openWager = openWager, friendly = friendly, startMax = startMax,
    again = parts[6] == "again" }, t) then
    if DR.game and type(senderRaw) == "string" and senderRaw ~= "" then
      DR.game.peerRaw = senderRaw
      if dist == "WHISPER" then DR.game.viaWhisper = true end
    end
    return true
  end
  local rt = DR.remoteTable
  if liveTable(rt, t) and rt.opponent and not inTable(rt, who) then
    -- a duel keeps its table until it ends; only an offer to you outranks one you merely watch
    if mineTable(rt) or not toMe then return false end
  end
  rt = newTable("offer", who, opp, startMax, t, dist, senderRaw)
  rt.wager, rt.openWager, rt.friendly = wager, openWager, friendly
  DR.remoteTable = rt
  -- the public line of its opening roll can come in before the offer itself
  for _, line in ipairs(DR.lines) do
    if line.id > DR.lastEndId and t - line.at <= DR.CROSS_SEC then watchLine(line, t, true) end
  end
  DR.notify("peer_offer", {
    remote = rt,
    starter = rt.starter,
    opponent = rt.opponent,
    wager = wager,
    startMax = startMax,
    toMe = toMe,
    dist = rt.dist,
  })
  return true
end

local function onPeerRoll(parts, who, opp, dist, t, senderRaw)
  local val = peerNum(parts[4], 1)
  local prevCap = peerNum(parts[5], 2)
  if not (val and prevCap) or val > prevCap then return false end
  local rt = DR.remoteTable
  local live = liveTable(rt, t)
  if not (live and inTable(rt, who)) and (opp == nil or isMe(opp)) then
    -- your own match's rolls are read from the public lines, never from here
    for _, g in ipairs({ DR.game or false, DR.stalled or false, DR.lastResult or false }) do
      if g and sameName(opponentOf(g), who) then return false end
    end
  end
  if live and rt.opponent then
    -- a second duel in the same raid or guild never hijacks the one being watched (its next OFFER may replace it,
    -- or this one ends or times out), and a stale or repeated copy of a roll never pushes the cap back up
    if not inTable(rt, who) or (opp and not inTable(rt, opp)) then return false end
  end
  if live and prevCap > (tonumber(rt.cap) or prevCap) then return false end
  if not live then
    rt = newTable("active", who, opp, prevCap, t, dist, senderRaw)
    rt.wager, rt.openWager, rt.friendly = peerStake(parts[6])
    DR.remoteTable = rt
  end
  if not rt.opponent then
    -- an open table: whoever rolls against the starter took it (their message names the starter as opponent)
    local taker = not sameName(who, starterOf(rt)) and who or opp
    if taker then rt.opponent, rt.opponentFull = DR.short(taker), DR.full(taker) end
  end
  if not rt.wager and rt.openWager then rt.wager, rt.openWager, rt.friendly = peerStake(parts[6]) end
  watchRoll(rt, who, val, prevCap, t, "sync", dist)
  return true
end

local function applyStake(g, text)
  g.wager, g.openWager, g.friendly = readWager(text, false)
  setLastMatch(g)
end

local function onStake(parts, who, opp, t)
  local text = peerField(parts[4])
  local g = DR.game or DR.lastResult
  local ours = g and opp and isMe(opp) and sameName(opponentOf(g), who)
  if not text then
    -- "no": they had the second roll before your stake reached them, so it stays open
    if not ours or g.stakeBy ~= "me" or t - (g.stakeAt or 0) > DR.CROSS_SEC then return false end
    g.wager, g.openWager, g.friendly, g.stakeBy = nil, true, false, nil
    setLastMatch(g)
    DR.notify("stake", { game = g })
    return true, "[Deathroll] Too late for a stake: the second roll was in. It stays an open wager."
  end
  if select(2, DR.parseStake(text)) then return false end
  text = text:sub(1, DR.WAGER_MAX)
  if ours then
    local open = g.openWager and not g.wager
    local canAdjust = (g.rolls or 0) == 0 and g.state == "opening" and not g.stakeBy and not isOver(g)
    if (open and g.rolls < 2 and not isOver(g)) or canAdjust then
      applyStake(g, text)
      g.stakeBy, g.stakeAt = "them", t
    elseif g.stakeBy == "me" and not g.stakeCrossed and t - (g.stakeAt or 0) <= DR.CROSS_SEC then
      -- both named one at once: the same name order as crossed offers
      g.stakeCrossed = true
      if strlower(who) < strlower(DR.me() or "") then applyStake(g, text) end
    else
      if open then DR.sendSync("STAKE", wireMsg("STAKE", DR.me() or "Player", who, "*"), t, true, who, g.peerRaw, g.viaWhisper) end
      return false
    end
    DR.notify("stake", { game = g, by = g.stakeBy })
    local label = g.wager or (g.friendly and "friendly") or nil
    return true, label and ("[Deathroll] The stake is " .. label .. ", named by " .. (g.opponent or "your opponent") .. ".") or nil
  end
  local rt = DR.remoteTable
  if liveTable(rt, t) and inTable(rt, who) and ((not rt.wager and rt.openWager) or (rt.rolls or 0) == 0) then
    rt.wager, rt.openWager, rt.friendly = readWager(text, false)
    DR.notify("peer_stake", { remote = rt })
    return true
  end
  return false
end

local function onSeat(parts, who, seat, t)
  if not seat then return false end
  local g = DR.game
  if g and not isOver(g) and sameName(opponentOf(g), who) then
    if isMe(seat) then
      -- seated: the host's stake stands
      local wager, openWager, friendly = peerStake(parts[4])
      if g.rolls <= 2 and t - g.startedAt <= DR.JOIN_KEEP and not g.stakeBy and (wager ~= nil or friendly) and wager ~= g.wager then
        g.wager, g.openWager, g.friendly = wager, openWager, friendly
        setLastMatch(g)
        DR.notify("stake", { game = g, by = "them" })
      end
      return true
    elseif g.fromOpen then
      DR.game = nil
      DR.notify("seat_taken", { opponent = g.opponent, seat = DR.short(seat) })
      return true, "[Deathroll] " .. DR.short(seat) .. " got to " .. tostring(g.opponent) .. "'s table first. Your roll doesn't count."
    end
    return false
  end
  local rt = DR.remoteTable
  if liveTable(rt, t) and sameName(starterOf(rt), who) and not rt.opponent then
    rt.opponent, rt.opponentFull = DR.short(seat), DR.full(seat)
    DR.notify("peer_seat", { remote = rt })
    return true
  end
  return false
end

local function broadcastSeat(g, now)
  local opp = opponentOf(g)
  return DR.sendSync("SEAT", wireMsg("SEAT", DR.me() or "Player", opp, wireStake(g)), now, true, opp, g.peerRaw, g.viaWhisper)
end

local function onJoin(who, host, t, dist, senderRaw)
  local g = DR.game
  if g and not isOver(g) and host and isMe(host) then
    if type(senderRaw) == "string" and senderRaw ~= "" then
      g.peerRaw = senderRaw
      if dist == "WHISPER" then g.viaWhisper = true end
    end
    if g.openTable then
      g.joined = g.joined or {}
      g.joined[#g.joined + 1] = { full = who, at = t }
      for _, c in ipairs(g.claims or {}) do
        if c.kind == "seat" and sameName(c.line.full, who) then return true, takeSeat(g, c.line, t) end
      end
      do
        g.opponent, g.opponentFull = DR.short(who), DR.full(who)
        g.openTable = false
        g.opponentAccepted = true
        g.updatedAt = t
        setLastMatch(g)
        broadcastSeat(g, t)
        DR.notify("accepted", { game = g, opponent = g.opponent, by = who })
      end
      return true
    end
    if sameName(opponentOf(g), who) then
      if hasLast(who) and not hasLast(g.opponentFull) then g.opponentFull = who end
      if not g.opponentAccepted then
        g.opponentAccepted = true
        g.updatedAt = t
        setLastMatch(g)
        DR.notify("accepted", { game = g, opponent = g.opponent, by = who })
      end
      return true
    end
    -- too late: somebody has the seat, and this tells them so
    if g.wasOpen and not sameName(opponentOf(g), who) then broadcastSeat(g, t) end
    return true
  end
  -- Spectator update: a peer accepted the watched table (targeted or open)
  local rt = DR.remoteTable
  if liveTable(rt, t) and host and sameName(starterOf(rt), host) then
    if not rt.opponent then
      rt.opponent, rt.opponentFull = DR.short(who), DR.full(who)
    end
    if sameName(takerOf(rt), who) and not rt.accepted then
      rt.accepted = true
      rt.updatedAt = t
      DR.notify("peer_join", {
        remote = rt,
        starter = rt.starter,
        opponent = rt.opponent,
        who = DR.short(who),
        dist = rt.dist,
      })
      return true
    end
  end
  return false
end

-- Secret-safe CHAT_MSG_ADDON handler for prefix "FFDR".
-- Updates DR.remoteTable and notifies UI observers; NEVER sends public chat or rolls. The player a message speaks for
-- must be the one who sent it. Returns whether it was used, and a local line to print, if any.
function DR.onAddonMessage(prefix, msg, dist, sender, now)
  if isSecret(prefix) or isSecret(msg) or isSecret(dist) or isSecret(sender) or isSecret(now) then
    return false
  end
  if prefix ~= DR.ADDON_PREFIX then return false end
  if type(msg) ~= "string" or msg == "" or #msg > DR.SYNC_MAX_BYTES then return false end
  for i = 1, #msg do
    local b = string.byte(msg, i)
    if b < 32 or b == 127 then return false end
  end
  local from = DR.full(sender)
  if not from then return false end
  local parts = splitPipe(msg)
  local who = DR.full(peerField(parts[2])) or from
  if not sameName(who, from) then
    -- an older version drops a name's letters outside ASCII: compare it with the sender's name written the same way
    if not sameName(who, sanitizeField(from, 24)) then return false end
    who = from
  elseif not hasLast(who) then
    who = from
  end
  if isMe(who) and isMe(from) then return false end
  local opp = DR.full(peerField(parts[3]))
  local t = tonumber(now) or safeTime()
  -- Dual-channel dedup (e.g. GUILD/PARTY + WHISPER copy of the same message within 1.5s)
  DR._seenMsg = DR._seenMsg or {}
  local dKey = strlower(from) .. "\0" .. msg
  local prev = DR._seenMsg[dKey]
  if prev and (t - prev.t) <= 1.5 and prev.dist ~= dist then
    if dist == "WHISPER" then
      if type(DR.remoteTable) == "table" and sameName(starterOf(DR.remoteTable), who) then
        DR.remoteTable.senderRaw = sender
        DR.remoteTable.viaWhisper = true
      end
      if type(DR.game) == "table" and sameName(opponentOf(DR.game), who) then
        DR.game.peerRaw = sender
        DR.game.viaWhisper = true
      end
    end
    return false
  end
  for k, v in pairs(DR._seenMsg) do
    if t - v.t > 5 then DR._seenMsg[k] = nil end
  end
  DR._seenMsg[dKey] = { t = t, dist = dist }
  local kind = parts[1]
  if kind == "OFFER" then return onOffer(parts, who, opp, dist, t, sender) end
  if kind == "ROLL" then return onPeerRoll(parts, who, opp, dist, t, sender) end
  if kind == "STAKE" then return onStake(parts, who, opp, t) end
  if kind == "JOIN" then return onJoin(who, opp, t, dist, sender) end
  if kind == "SEAT" then return onSeat(parts, who, opp, t) end
  if kind == "RESET" then
    local rt = DR.remoteTable
    if type(rt) ~= "table" or not inTable(rt, who) then return false end
    DR.remoteTable = nil
    DR.lastEndId = DR.lineId
    DR.notify("peer_reset", { who = DR.short(who) })
    return true
  end
  return false
end

pcall(DR.registerPrefix)

-- ------------------------------------------------------------ argument parser --

-- A stake's own starting cap: ten times its first number, but never the 1-100 everybody rolls for loot.
local function stakeCap(first)
  if not first or first.coin == 1 then return DR.DEFAULT_CAP end
  local cap = clamp(max(1, first.n) * 10, 10, first.coin == 10000 and 10000 or 1000)
  return cap == DR.LOOT_CAP and DR.DEFAULT_CAP or cap
end

local COMMANDS = {
  ui = "ui", table = "ui", open = "ui",
  reset = "reset", cancel = "reset", stop = "reset",
  status = "status",
  social = "social", watch = "social",
  accept = "accept", join = "accept", yes = "accept",
  skip = "skip", no = "skip",
}

-- Parses /rp gamble <rest> into { cmd = "ui"|"reset"|"status"|"accept"|"skip"|"bad"|"play", wagerText, startMax, explicit }.
function DR.parseArgs(rest)
  local default = { cmd = "play", wagerText = DR.DEFAULT_WAGER, startMax = DR.DEFAULT_CAP, explicit = false }
  if isSecret(rest) or type(rest) ~= "string" then return default end
  local trimmed = rest:gsub("^%s+", ""):gsub("%s+$", "")
  if trimmed == "" then return default end
  local first = strlower(trimmed:match("^(%S+)") or "")
  if COMMANDS[first] then return { cmd = COMMANDS[first] } end
  local cap = trimmed:match("^%d[%d,]*$")
  if cap then
    local m = floor(tonumber((cap:gsub(",", ""))) or DR.DEFAULT_CAP)
    return { cmd = "play", wagerText = nil, startMax = clamp(m, 2, 100000), explicit = true }
  end
  local copper, why, amount = DR.parseStake(trimmed)
  if why then return { cmd = "bad", why = DR.STAKE_HELP } end
  if amount then
    if copper <= 0 then return { cmd = "play", wagerText = nil, startMax = DR.DEFAULT_CAP, explicit = true } end
    local text = strlower(trimmed)
    if not text:find("^%d+[gsc]$") then
      local coinsOnly = not text:gsub("%a+", function(w) return COINS[w] and "" or nil end):find("%a")
      text = (coinsOnly or #trimmed > DR.WAGER_MAX) and DR.money(copper) or trimmed
    end
    return { cmd = "play", wagerText = text, startMax = stakeCap(amount), explicit = true }
  end
  local num = first:match("^(%d+)$")
  if num then
    return { cmd = "play", wagerText = nil, startMax = clamp(floor(tonumber(num) or DR.DEFAULT_CAP), 2, 100000), explicit = true }
  end
  return default
end

-- ------------------------------------------------------------ state machine --

-- Clears the table: your match, a quiet one, and the last result.
function DR.reset(opts)
  local prev = DR.game or DR.stalled
  local had = prev ~= nil
  local prevOpp = prev and opponentOf(prev) or nil
  local prevRaw = prev and prev.peerRaw or nil
  local prevWhisper = prev and prev.viaWhisper or false
  DR.game = nil
  DR.stalled = nil
  DR.lastResult = nil
  if type(opts) == "table" and opts.clearRemote then
    DR.remoteTable = nil
  end
  if had and type(opts) == "table" and opts.broadcast then
    DR.broadcastReset(opts.now, prevOpp, prevRaw, prevWhisper)
  end
  DR.notify("reset", { had = had })
  return true
end

-- Closes a finished match once you've reacted to it. The result stays up until you clear it or a new match starts.
function DR.settle(now)
  local g = isOver(DR.game) and DR.game or DR.lastResult
  if not isOver(g) then return false end
  if DR.game == g then DR.broadcastReset(now, opponentOf(g), g.peerRaw, g.viaWhisper) end
  g.settled = true
  DR.game = nil
  DR.lastResult = g
  DR.notify("settled", { game = g })
  return true
end

-- What the window shows as yours: the match, a quiet one, or the last result.
function DR.current()
  return DR.game or DR.stalled or DR.lastResult
end

-- Whether a new match would throw away one that's still on, gone quiet, or won or lost and not reacted to.
function DR.busy(now)
  DR.expire(now)
  if DR.game or DR.stalled then return true end
  return DR.lastResult ~= nil and not DR.lastResult.settled
end

-- A match with no roll for DR.TIMEOUT stalls: it's off the table, but the right player's late roll still counts. An offer
-- nobody took just lapses. A result never times out.
function DR.expire(now)
  local g = DR.game
  if type(g) ~= "table" then
    DR.game = nil
    return nil
  end
  if isOver(g) then return g end
  local last = tonumber(g.updatedAt) or tonumber(g.startedAt) or 0
  if (clockOr(now) - last) <= DR.TIMEOUT then return g end
  DR.game = nil
  g.rollPending = nil
  if (g.rolls or 0) > 0 and g.opponent then
    g.stalled = true
    DR.stalled = g
    DR.notify("stalled", { game = g })
  else
    DR.notify("expired", { game = g })
  end
  return nil
end

-- One timer for every deadline here: a quiet match, a roll that never came back, a watched table to clear.
function DR.tick(now)
  local t = clockOr(now)
  DR.expire(t)
  local g = DR.game or DR.stalled
  if g and g.rollPending and t - g.rollPending.at >= DR.PENDING_SEC then
    g.rollPending = nil
    DR.notify("pending", { game = g })
  end
  local rt = DR.remoteTable
  if type(rt) == "table" then
    local over = rt.state == "ended" and (t - (tonumber(rt.updatedAt) or 0)) >= DR.WATCH_END_KEEP
    if over or (rt.state ~= "ended" and not liveTable(rt, t)) then
      DR.remoteTable = nil
      DR.notify("peer_expired", {})
    end
  end
  DR.arm()
end

function DR.arm()
  local after = type(C_Timer) == "table" and C_Timer.After
  if type(after) ~= "function" then return end
  local due
  local function by(at) if not due or at < due then due = at end end
  local g = DR.game
  if type(g) == "table" and not isOver(g) then by((tonumber(g.updatedAt) or 0) + DR.TIMEOUT) end
  g = g or DR.stalled
  if type(g) == "table" and g.rollPending then by(g.rollPending.at + DR.PENDING_SEC) end
  local rt = DR.remoteTable
  if type(rt) == "table" then
    local keep = rt.state == "ended" and DR.WATCH_END_KEEP or (rt.lastRoll and mineTable(rt)) and DR.STALL_KEEP or DR.TIMEOUT
    by((tonumber(rt.updatedAt) or 0) + keep)
  end
  local t = safeTime()
  if not due then return end
  -- never set further ahead than DR.TIMEOUT: a far deadline is set again on the way, so none is left behind when it changes
  due = min(max(due, t), t + DR.TIMEOUT) + 0.05
  if DR.timerDue and DR.timerDue > t and DR.timerDue <= due + 0.01 then return end
  DR.timerDue = due
  pcall(after, due - t, function()
    if DR.timerDue ~= due then return end
    DR.timerDue = nil
    DR.tick()
  end)
end

local function newGame(opp, t)
  return {
    state = "opening",
    opponent = DR.short(opp), opponentFull = DR.full(opp),
    openTable = (DR.full(opp) == nil),
    turn = "me",
    startedAt = t, updatedAt = t,
    rolls = 0,
    opponentAccepted = false,
    history = {}, lastRoll = nil,
    minId = DR.lastEndId,
  }
end

-- Starts a fresh Deathroll match (targeted when opts.opponent is given, open-table otherwise).
function DR.start(opts, now)
  opts = type(opts) == "table" and opts or {}
  local g = newGame(opts.opponent, clockOr(now))
  g.wager, g.openWager, g.friendly = readWager(opts.wager or opts.wagerText, opts.openWager)
  g.offerOnly = opts.offerOnly and true or false
  g.startMax = DR.cleanCap(opts.startMax)
  g.cap = g.startMax
  g.mine = true
  g.wasOpen = g.openTable
  DR.game, DR.stalled, DR.lastResult = g, nil, nil
  if mineTable(DR.remoteTable) then DR.remoteTable = nil end
  setLastMatch(g)
  DR.notify("start", { game = g })
  return g
end

-- Starts a match and broadcasts the offer over addon sync WITHOUT triggering a local roll.
function DR.offerOnly(opts, now)
  local o = {}
  if type(opts) == "table" then
    for k, v in pairs(opts) do o[k] = v end
  end
  o.offerOnly = true
  local g = DR.start(o, now)
  DR.broadcastOffer(g, now)
  DR.notify("offer", { game = g })
  return g
end

-- Takes the offer DR.invite gives: the same opponent, stake, starting cap, current cap and turn as theirs.
function DR.accept(now, opts)
  local t = clockOr(now)
  local rt, named, myRoll = DR.invite(t)
  if not (rt and myRoll) then return nil end
  local other = starterOf(rt)
  local g = newGame(other, t)
  g.wager, g.openWager, g.friendly = rt.wager, rt.openWager, rt.friendly
  g.startMax, g.cap = rt.startMax, rt.cap
  g.rolls = rt.rolls
  for _, h in ipairs(rt.history) do pushHistory(g, h) end
  g.state = g.rolls > 0 and "active" or "opening"
  g.opponentAccepted = true
  g.fromOpen = not named
  g.peerRaw = rt.senderRaw
  g.viaWhisper = rt.viaWhisper and true or false
  local stakeChanged = false
  if type(opts) == "table" and opts.wagerChanged and g.rolls == 0 then
    if opts.friendly then
      g.wager, g.openWager, g.friendly = nil, false, true
      g.stakeBy, g.stakeAt = "me", t
      stakeChanged = true
    elseif type(opts.wager) == "string" and opts.wager ~= "" and not select(2, DR.parseStake(opts.wager)) then
      local clean = sanitizeField(opts.wager, DR.WAGER_MAX)
      applyStake(g, clean)
      g.stakeBy, g.stakeAt = "me", t
      stakeChanged = true
    end
  end
  DR.game, DR.stalled, DR.lastResult, DR.remoteTable = g, nil, nil, nil
  setLastMatch(g)
  DR.sendSync("JOIN", wireMsg("JOIN", DR.me() or "Player", other, ("%.0f"):format(g.cap)), t, true, other, g.peerRaw, g.viaWhisper)
  if stakeChanged then
    DR.sendSync("STAKE", wireMsg("STAKE", DR.me() or "Player", other, wireStake(g)), t, true, other, g.peerRaw, g.viaWhisper)
  end
  DR.notify("start", { game = g, accepted = true })
  return g
end

-- Names the stake of an open wager: once, by either side, before the second roll. Returns true, or false and why.
function DR.setStake(text, now)
  local g = DR.game
  if not g or isOver(g) or not (g.openWager and not g.wager) then return false end
  local copper, why = DR.parseStake(text)
  if why then return false, DR.STAKE_HELP end
  if (g.rolls or 0) >= 2 then return false, "Too late to name a stake: the second roll is in." end
  local wager, openWager = readWager(text, true)
  if openWager then return false end
  if wager then wager = sanitizeField(wager, DR.WAGER_MAX) end
  applyStake(g, wager)
  local t = clockOr(now)
  g.stakeBy, g.stakeAt = "me", t
  if g.opponent then
    local opp = opponentOf(g)
    DR.sendSync("STAKE", wireMsg("STAKE", DR.me() or "Player", opp, wireStake(g)), t, true, opp, g.peerRaw, g.viaWhisper)
  else
    DR.broadcastOffer(g, t)
  end
  DR.notify("stake", { game = g, by = "me", copper = copper })
  return true
end

-- A roll you pressed is on its way: no second one until its line is back, or DR.PENDING_SEC have passed.
function DR.markRoll(cap, now)
  local g = DR.game or DR.stalled
  if not g then return end
  if g.stalled then
    g.stalled = nil
    DR.game, DR.stalled = g, nil
  end
  local t = clockOr(now)
  g.updatedAt = t
  g.rollPending = { cap = cap, at = t }
  DR.notify("pending", { game = g })
end

function DR.rollPending(now)
  local g = DR.game or DR.stalled
  local p = g and g.rollPending
  return (p and clockOr(now) - p.at < DR.PENDING_SEC) and true or false
end

-- Whose roll a public line is in this match: "me", "them", "seat" (a challenger at an open table) or nil; and whether
-- that's in doubt, because the line gives a first name that two players near you share.
local function whose(g, line)
  local n, me, opp = line.full, line.me, opponentOf(g)
  local asMe, asOpp = sameName(n, me), opp and sameName(n, opp) or nil
  if hasLast(n) then
    if asMe == "exact" then return "me", false end
    if asOpp == "exact" then return "them", false end
    if asMe and line.pressed then return "me", false end
    if asMe then return "me", sharedFirst(n, me) end
    if asOpp then return "them", sharedFirst(n, opp) end
  else
    if asMe and line.pressed then return "me", false end
    if asMe and asOpp then return g.turn == "them" and "them" or "me", true end
    if asMe then return "me", sharedFirst(n, me) end
    if asOpp then return "them", sharedFirst(n, opp) end
  end
  if g.openTable then return "seat", false end
  return nil, false
end

-- Whether a line is the next roll of the match, by the rules: the cap it was rolled at, and whose turn it is.
local function fits(g, line, side)
  if not side or line.cap ~= g.cap then return false end
  if g.state == "active" then return (side == "me") == (g.turn == "me") end
  -- your own 1-100 may be for loot: at that cap your opening roll is the one you pressed
  return g.state == "opening" and not (side == "me" and line.cap == DR.LOOT_CAP and not line.pressed)
end

local function step(g, line, side)
  local mine = side == "me"
  local entry = { who = line.who, full = line.full, val = line.val, cap = line.cap, at = line.at, isMe = mine, id = line.id }
  g.rolls = (g.rolls or 0) + 1
  g.cap = line.val
  if line.val == 1 then
    g.state = mine and "lost" or "won"
    g.turn = nil
  else
    g.state = "active"
    g.turn = mine and "them" or "me"
  end
  if not mine then g.opponentAccepted = true end
  pushHistory(g, entry)
  return entry
end

local function closed(g, t)
  DR.lastEndId = DR.lineId
  DR.lastEnd = { opponent = opponentOf(g), at = t }
  if g == DR.game and not g.ledgerRecorded and not g.friendly
    and ns.tradeLedger and type(ns.tradeLedger.recordGame) == "function" then
    local opp = opponentOf(g)
    local copper = select(1, DR.parseStake(g.wager))
    if opp and opp ~= "" and copper and copper > 0 and (g.state == "won" or g.state == "lost") then
      g.ledgerRecorded = true
      local delta = g.state == "won" and copper or -copper
      ns.tradeLedger.recordGame(opp, delta, {
        game = "deathroll",
        stake = copper,
        won = g.state == "won",
        note = "Deathroll (" .. DR.money(copper) .. ")",
      })
    end
  end
end

-- The local line after a roll.
local function hintFor(g, line, side)
  local range = "(1-" .. ("%.0f"):format(line.cap) .. ")"
  local val = ("%.0f"):format(line.val)
  if side == "me" then
    if line.val == 1 then
      if g.opponent then
        return "[Deathroll] You rolled 1 " .. range .. " and lost to " .. g.opponent .. "! Press /rp gamble to concede."
      end
      return "[Deathroll] You rolled 1 " .. range .. " on the opening roll! Press /rp gamble to react!"
    end
    if g.opponent then
      return "[Deathroll] You rolled " .. val .. " " .. range .. ". Waiting on " .. g.opponent .. " to /roll " .. val .. "."
    end
    return "[Deathroll] You rolled " .. val .. " " .. range .. ". Open table! Waiting on a challenger to /roll " .. val .. "."
  end
  if line.val == 1 then
    return "[Deathroll] " .. line.who .. " rolled 1 " .. range .. "! You WIN! Press /rp gamble to celebrate!"
  end
  return "[Deathroll] " .. line.who .. " rolled " .. val .. " " .. range .. "! Press /rp gamble to roll 1-" .. val .. "!"
end

local function announce(g, entry, isAccept)
  local bust = entry.val == 1
  DR.notify("roll", {
    game = g,
    roll = entry,
    isBust = bust,
    isLoss = bust and entry.isMe,
    isWin = bust and not entry.isMe,
    isMe = entry.isMe,
    isAccept = isAccept and true or false,
  })
end

-- Counts a line in the match (bringing back a quiet one) and tells everyone. Returns the local line.
commit = function(g, line, side, t)
  if g.stalled then
    g.stalled = nil
    DR.game, DR.stalled = g, nil
  end
  g.claims = nil
  if side == "them" and hasLast(line.full) and not hasLast(g.opponentFull) then g.opponentFull = line.full end
  local isAccept = side == "them" and not g.opponentAccepted
  local entry = step(g, line, side)
  g.updatedAt = t
  setLastMatch(g)
  if entry.val == 1 then closed(g, t) end
  if entry.isMe then
    DR.broadcastRoll(DR.me(), opponentOf(g), entry.val, entry.cap, wireStake(g), t)
  end
  announce(g, entry, isAccept)
  return hintFor(g, line, side)
end

takeSeat = function(g, line, t)
  g.opponent, g.opponentFull = DR.short(line.full), DR.full(line.full)
  g.openTable = false
  broadcastSeat(g, t)
  return commit(g, line, "them", t)
end

-- A roll that needs your word first: a challenger for your open table ("seat"), or a line whose first name two players
-- near you share ("who"). Your target comes first, then the order they rolled in.
function DR.claim()
  local g = DR.game or DR.stalled
  local list = g and g.claims
  if not list or not list[1] then return nil end
  local target = DR.unitName("target")
  for i, c in ipairs(list) do
    if c.kind == "seat" and target and sameName(c.line.full, target) then return c, i, g end
  end
  return list[1], 1, g
end

-- Yes to the claim: that roll counts. Returns the local line.
function DR.claimYes(now)
  local c, _, g = DR.claim()
  if not c then return nil end
  local t = clockOr(now)
  if c.kind == "seat" then return takeSeat(g, c.line, t) end
  return commit(g, c.line, c.side, t)
end

-- No: that roll had nothing to do with your match.
function DR.claimNo()
  local c, i, g = DR.claim()
  if not c then return false end
  table.remove(g.claims, i)
  if not g.claims[1] then g.claims = nil end
  DR.notify("claim", { game = g })
  return true
end

local function askAbout(g, line, side, kind)
  g.claims = g.claims or {}
  if kind == "seat" then
    for _, c in ipairs(g.claims) do
      if sameName(c.line.full, line.full) then return nil end -- their first roll is the one that counts
    end
  end
  if #g.claims >= 5 then return nil end
  g.claims[#g.claims + 1] = { kind = kind, side = side, line = line }
  DR.notify("claim", { game = g })
  local rolled = line.who .. " rolled " .. ("%.0f"):format(line.val) .. " (1-" .. ("%.0f"):format(line.cap) .. ")"
  if kind == "seat" then
    return "[Deathroll] " .. rolled .. ". Taking your table? /rp gamble seats " .. line.who .. ", /rp gamble skip doesn't."
  end
  return "[Deathroll] " .. rolled .. ", and there's more than one " .. line.who .. " here. /rp gamble counts it, /rp gamble skip doesn't."
end

-- A public line in your own match. Returns whether it was one, and the local line.
playLine = function(g, line, t)
  local side, doubt = whose(g, line)
  if not fits(g, line, side) then return false end
  if side == "seat" then
    for _, j in ipairs(g.joined or {}) do
      if t - j.at <= DR.JOIN_KEEP and sameName(j.full, line.full) then return true, takeSeat(g, line, t) end
    end
    return true, askAbout(g, line, "them", "seat")
  end
  if doubt then return true, askAbout(g, line, side, "who") end
  return true, commit(g, line, side, t)
end

-- A public line at a table you watch, or play in by typing /roll.
watchLine = function(line, t, quiet)
  local rt = DR.remoteTable
  if not liveTable(rt, t) or line.cap ~= rt.cap then return end
  if DR.game and not isOver(DR.game) then return end
  local last = rt.lastRoll
  local starter, taker = sameName(line.full, starterOf(rt)), rt.opponent and sameName(line.full, takerOf(rt))
  if not (starter or taker) then
    -- an open table is yours once you roll at it, unless that was a loot roll
    if rt.opponent or not isMe(line.full) or line.cap == DR.LOOT_CAP then return end
    rt.opponent, rt.opponentFull = DR.short(line.full), DR.full(line.full)
  end
  if not hasLast(line.full) and sharedFirst(line.full, starter and starterOf(rt) or takerOf(rt)) then return end
  if last and sameName(last.full, line.full) then return end -- never twice in a row
  watchRoll(rt, starter and starterOf(rt) or takerOf(rt), line.val, line.cap, line.at, "line", rt.dist, quiet)
end

-- Two offers to each other passed on the way: both sides keep the same one, the offer of whoever's full name comes first
-- (an open wager still takes the other's stake), and both replay the public lines since, so cap and turn agree too.
crossOffers = function(who, offer, t)
  local g = DR.game
  if not (g and g.mine and g.opponent and not g.crossed and t - g.startedAt <= DR.CROSS_SEC) then return false end
  if not sameName(opponentOf(g), who) or (isOver(g) and offer.again) then return false end
  g.crossed = true
  if hasLast(who) then g.opponentFull = who end
  g.opponentAccepted = true
  local mine = { wager = g.wager, openWager = g.openWager, friendly = g.friendly, startMax = g.startMax }
  local stands, falls = offer, mine
  if strlower(DR.me() or "") < strlower(who) then stands, falls = mine, offer end
  local stake = (stands.openWager and not stands.wager) and falls or stands
  g.wager, g.openWager, g.friendly = stake.wager, stake.openWager, stake.friendly
  do
    local try = newGame(opponentOf(g), g.startedAt)
    try.startMax, try.cap, try.opponentAccepted = stands.startMax, stands.startMax, true
    for _, line in ipairs(DR.lines) do
      if line.id > (g.minId or 0) and line.at >= g.startedAt - DR.CROSS_SEC and not isOver(try) then
        local side, doubt = whose(try, line)
        if not doubt and fits(try, line, side) then step(try, line, side) end
      end
    end
    local known = g.lastRoll and g.lastRoll.id
    -- a result you've seen on the cap that stands is final: the replay may only add a roll it missed before it
    local final = isOver(g) and stands.startMax == g.startMax
    if final and not (isOver(try) and try.lastRoll.id == known) then
      try = g
    end
    if try.startMax ~= g.startMax or try.cap ~= g.cap or try.turn ~= g.turn or try.rolls ~= g.rolls then
      for _, k in ipairs({ "state", "turn", "cap", "startMax", "rolls", "history", "lastRoll", "opponentAccepted" }) do
        g[k] = try[k]
      end
      if isOver(g) and g.lastRoll.id ~= known then
        closed(g, t)
        setLastMatch(g)
        announce(g, g.lastRoll, false)
        return true
      end
    end
  end
  setLastMatch(g)
  DR.notify("crossed", { game = g })
  return true
end

-- Secret-safe CHAT_MSG_SYSTEM roll listener. Updates state and returns a crisp local prompt string or nil.
-- Strictly zero SendChatMessage and zero RandomRoll calls.
function DR.onSystemRoll(text, myName, now)
  if isSecret(text) or isSecret(myName) or isSecret(now) then return nil end
  local rawName, val, lo, hi = DR.parseRollLine(text)
  local full = rawName and DR.full(rawName)
  local t = tonumber(now) or safeTime()
  DR.expire(t)
  if not full or lo ~= 1 or val < 1 or val > hi or hi < 2 then return nil end
  DR.lineId = DR.lineId + 1
  local line = { id = DR.lineId, who = DR.short(full), full = full, val = val, cap = hi, at = t,
    me = DR.me(type(myName) == "string" and myName or nil) }
  local g = DR.game or DR.stalled
  if isOver(g) then g = nil end
  local p = g and g.rollPending
  local answered = p and p.cap == hi and sameName(full, line.me)
  if answered then
    line.pressed = true
    g.rollPending = nil
  end
  DR.lines[#DR.lines + 1] = line
  while #DR.lines > 12 do table.remove(DR.lines, 1) end
  if g then
    local used, hint = playLine(g, line, t)
    if used then
      rememberName(full, t)
      return hint
    end
  end
  rememberName(full, t)
  watchLine(line, t)
  if answered then DR.notify("pending", { game = g }) end
  return nil
end

-- Returns the next action ("offer"|"roll"|"nudge"|"claim"|"win"|"lose") and poolKey for a /rp gamble press.
function DR.action(now)
  local g = DR.expire(now)
  if not g and DR.stalled and (DR.stalled.claims or DR.stalled.turn == "me") then g = DR.stalled end
  if not g then
    local r = DR.lastResult
    if r and not r.settled then return r.state == "won" and "win" or "lose", r.state == "won" and "win" or "lose" end
    return "offer", nil
  end
  if g.claims then return "claim", nil end
  if g.state == "opening" or (g.state == "active" and g.turn == "me") then
    return "roll", DR.rollPool(g.cap)
  end
  if g.state == "active" and g.turn == "them" then
    return "nudge", "nudge"
  end
  if g.state == "won" then
    return "win", "win"
  end
  if g.state == "lost" then
    return "lose", "lose"
  end
  return "offer", nil
end

function DR.rollPool(cap)
  if cap == 2 then return "roll_coinflip" end
  if cap <= 10 then return "roll_tense" end
  return "roll_normal"
end

-- What to do about a loss: the addon moves no gold, so it says who to trade and how much.
function DR.lossText(g)
  if type(g) == "table" and g.wager and g.opponent then
    return "Loss acknowledged. Trade " .. g.opponent .. " " .. g.wager .. "."
  end
  return "Loss acknowledged."
end

-- Crisp local status line for /rp gamble status (zero chat sends).
function DR.statusText(now)
  DR.expire(now)
  local g = DR.current()
  if not g then
    return "[Deathroll] No active game. Use /rp gamble [wager] to start one (default 10g, 1-" .. tostring(DR.DEFAULT_CAP) .. ")."
  end
  local opp = g.opponent or "open table"
  local stakes = g.wager or (g.openWager and "open wager" or "friendly stakes")
  local after = g.settled and "" or (g.state == "won" and " Press /rp gamble to celebrate!" or " Press /rp gamble to concede.")
  if g.state == "won" then
    return "[Deathroll] Won vs " .. opp .. " (" .. stakes .. ", " .. g.rolls .. " rolls)." .. after
  end
  if g.state == "lost" then
    return "[Deathroll] Lost vs " .. opp .. " (" .. stakes .. ", " .. g.rolls .. " rolls)." .. after
  end
  local whoTurn
  if g.state == "opening" and g.offerOnly and not g.opponentAccepted then
    whoTurn = "waiting on " .. opp .. " to accept"
  elseif g.state == "opening" and g.opponentAccepted and g.openWager and not g.wager then
    whoTurn = "accepted - set wager or roll"
  else
    whoTurn = (g.state == "opening" or g.turn == "me") and "your turn" or ("waiting on " .. opp)
  end
  return "[Deathroll] " .. (g.stalled and "Stalled" or "Active") .. " vs " .. opp .. " (" .. stakes .. ", cap 1-" .. g.cap .. ", "
    .. whoTurn .. ", " .. g.rolls .. " rolls)."
end

-- This character's saved match, once the saved variables are there.
if type(CreateFrame) == "function" then
  local ok, f = pcall(CreateFrame, "Frame")
  if ok and f and f.RegisterEvent and f.SetScript then
    pcall(f.RegisterEvent, f, "ADDON_LOADED")
    pcall(f.RegisterEvent, f, "PLAYER_LOGIN")
    f:SetScript("OnEvent", function(self, event, name)
      if event == "ADDON_LOADED" and name ~= "FantasyForce" then return end
      pcall(DR.registerPrefix)
      pcall(DR.restore)
      if event == "PLAYER_LOGIN" then pcall(self.UnregisterAllEvents, self) end
    end)
  end
end

-- ----------------------------------------------------------- 13-voice pools --
-- 11 pools x 13 voices x 2 lines = 286 unique hand-crafted lines.
-- Pure 7-bit ASCII, gender-neutral, indoor-safe, valid uppercase R.ANIMS tokens only.
-- Every combo emote puts essential tokens inside the quoted speech for clean /say bubbles.

DR.POOLS = {
  offer_target = {
    honorable = {
      { "say", "{opponent}, care for a fair Deathroll for {wager}? {rules}", "SALUTE" },
      { "emote", "offers {opponent} a steady salute and shakes the dice. \"A Deathroll for {wager}, {opponent}? {rules}\"", "BOW" },
    },
    boisterous = {
      { "say", "HA! {opponent}, step up for a Deathroll at {wager}! {rules}", "ROAR" },
      { "emote", "rattles the dice loudly at {opponent} with a wide grin. \"Deathroll for {wager}, {opponent}! {rules}\"", "CHEER" },
    },
    mystic = {
      { "say", "{opponent}, shall we test fate in a Deathroll for {wager}? {rules}", "NOD" },
      { "emote", "turns two gleaming dice in palm toward {opponent}. \"A Deathroll for {wager}, {opponent}? {rules}\"", "POINT" },
    },
    cunning = {
      { "say", "Hey {opponent}, feeling lucky enough for a Deathroll at {wager}? {rules}", "CHUCKLE" },
      { "emote", "flashes a sly grin and jingles coin toward {opponent}. \"Deathroll for {wager}, {opponent}? {rules}\"", "POINT" },
    },
    grim = {
      { "say", "{opponent}. Deathroll for {wager}. Simple rules: {rules}", "NOD" },
      { "emote", "drops a heavy pair of dice on the floor before {opponent}. \"Deathroll for {wager}, {opponent}. {rules}\"", "POINT" },
    },
    jovial = {
      { "say", "Hey {opponent}, want a quick Deathroll for {wager}? {rules}", "WAVE" },
      { "emote", "grins brightly and tosses a die in the air toward {opponent}. \"Deathroll for {wager}, {opponent}? {rules}\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "{opponent}, let {spirits} judge a friendly Deathroll for {wager}! {rules}", "BOW" },
      { "emote", "inclines the head warmly to {opponent}. \"A Deathroll for {wager}, {opponent}? {rules}\"", "NOD" },
    },
    explorer = {
      { "say", "{opponent}, fancy charting our luck in a Deathroll for {wager}? {rules}", "WAVE" },
      { "emote", "produces weathered travel dice for {opponent}. \"Care for a Deathroll at {wager}, {opponent}? {rules}\"", "POINT" },
    },
    refined = {
      { "say", "{opponent}, might I invite you to a civil Deathroll for {wager}? {rules}", "BOW" },
      { "emote", "presents ivory dice to {opponent} with poised grace. \"A Deathroll for {wager}, {opponent}? {rules}\"", "SALUTE" },
    },
    eccentric = {
      { "say", "Oho! {opponent}, my lucky cubes demand a Deathroll for {wager}! {rules}", "CHUCKLE" },
      { "emote", "juggles two clicking dice past {opponent}. \"Deathroll for {wager}, {opponent}! {rules}\"", "WAVE" },
    },
    zealous = {
      { "say", "{opponent}, test your conviction in a bold Deathroll for {wager}! {rules}", "SALUTE" },
      { "emote", "holds the dice aloft before {opponent} with fierce resolve. \"Deathroll for {wager}, {opponent}! {rules}\"", "POINT" },
    },
    grizzled = {
      { "say", "{opponent}, seen plenty of tables -- up for a Deathroll at {wager}? {rules}", "NOD" },
      { "emote", "slides battered bone dice toward {opponent}. \"Deathroll for {wager}, {opponent}. {rules}\"", "POINT" },
    },
    humble = {
      { "say", "{opponent}, if you have a spare moment, care to Deathroll for {wager}? {rules}", "BOW" },
      { "emote", "offers the dice gently toward {opponent}. \"A modest Deathroll for {wager}, {opponent}? {rules}\"", "NOD" },
    },
  },

  offer_open = {
    honorable = {
      { "say", "Who will answer an honorable Deathroll for {wager}? {rules}", "SALUTE" },
      { "emote", "holds the dice high for any challenger. \"An open Deathroll for {wager}! {rules}\"", "WAVE" },
    },
    boisterous = {
      { "say", "WHO WANTS ACTION?! Open Deathroll for {wager}, step right up! {rules}", "ROAR" },
      { "emote", "slams a fist down and rattles the dice for the crowd. \"Open Deathroll for {wager}! {rules}\"", "CHEER" },
    },
    mystic = {
      { "say", "Who dares tempt the weave in an open Deathroll for {wager}? {rules}", "POINT" },
      { "emote", "casts a glance across the room with poised dice. \"An open Deathroll for {wager}. {rules}\"", "NOD" },
    },
    cunning = {
      { "say", "Table is open! Who wants a Deathroll for {wager}? {rules}", "CHUCKLE" },
      { "emote", "flicks a bright coin in the air with a smirk. \"Anyone up for a Deathroll at {wager}? {rules}\"", "WAVE" },
    },
    grim = {
      { "say", "Open table. Deathroll for {wager}. Step up if you have nerve. {rules}", "NOD" },
      { "emote", "sets the dice down coldly and looks around. \"Deathroll for {wager}, open to all. {rules}\"", "POINT" },
    },
    jovial = {
      { "say", "Anyone game for a fun Deathroll for {wager}? {rules}", "WAVE" },
      { "emote", "shakes the dice cheerfully for anyone nearby. \"Open Deathroll for {wager}, {pal}! {rules}\"", "CHEER" },
    },
    spiritual = {
      { "say", "Who will join a spirited Deathroll for {wager}? {rules}", "BOW" },
      { "emote", "raises the dice with a warm smile for the group. \"An open Deathroll for {wager}! {rules}\"", "WAVE" },
    },
    explorer = {
      { "say", "Who is bold enough for an open Deathroll at {wager}? {rules}", "WAVE" },
      { "emote", "taps a compass beside the dice for any taker. \"Open Deathroll for {wager}! {rules}\"", "CHEER" },
    },
    refined = {
      { "say", "Does any distinguished guest desire an open Deathroll for {wager}? {rules}", "BOW" },
      { "emote", "sets polished dice neatly on display. \"An open Deathroll for {wager}, if you please. {rules}\"", "NOD" },
    },
    eccentric = {
      { "say", "Step right up! My singing dice crave an open Deathroll for {wager}! {rules}", "CHUCKLE" },
      { "emote", "rattles dice in a strange rhythm for nearby folk. \"Open Deathroll for {wager}! {rules}\"", "WAVE" },
    },
    zealous = {
      { "say", "Who stands ready for an open Deathroll at {wager}? Prove your fortune! {rules}", "ROAR" },
      { "emote", "calls out boldly with dice held high. \"Open Deathroll for {wager}! Step forward! {rules}\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Dice are out. Open Deathroll for {wager}, any takers? {rules}", "NOD" },
      { "emote", "nods toward the open space with worn dice ready. \"Open Deathroll for {wager}. {rules}\"", "POINT" },
    },
    humble = {
      { "say", "Anyone care to share a friendly Deathroll for {wager}? {rules}", "BOW" },
      { "emote", "holds out two simple dice with a quiet smile. \"Open Deathroll for {wager}, if anyone wishes. {rules}\"", "WAVE" },
    },
  },

  offer_target_openwager = {
    honorable = {
      { "say", "Care for a fair Deathroll, {opponent}? Name your wager! {rules}", "SALUTE" },
      { "emote", "salutes {opponent} with dice in hand. \"Deathroll, {opponent}? Set the stakes you favor! {rules}\"", "BOW" },
    },
    boisterous = {
      { "say", "EY {opponent}! Let us Deathroll -- you call the wager! {rules}", "ROAR" },
      { "emote", "grins huge and shakes the dice at {opponent}. \"Name your stakes for a Deathroll, {opponent}! {rules}\"", "CHEER" },
    },
    mystic = {
      { "say", "{opponent}, let us play a Deathroll -- name the stakes fate demands. {rules}", "NOD" },
      { "emote", "offers the dice silently to {opponent}. \"A Deathroll, {opponent}? You choose the wager. {rules}\"", "POINT" },
    },
    cunning = {
      { "say", "Feeling bold, {opponent}? Let us Deathroll -- you name the wager! {rules}", "CHUCKLE" },
      { "emote", "winks at {opponent} while spinning a die. \"Deathroll, {opponent}? Pick whatever stakes you dare! {rules}\"", "POINT" },
    },
    grim = {
      { "say", "{opponent}. Deathroll. Name your price. {rules}", "NOD" },
      { "emote", "sets the dice before {opponent} with steady eyes. \"Deathroll, {opponent}. You name the wager. {rules}\"", "POINT" },
    },
    jovial = {
      { "say", "Hey {opponent}, want a Deathroll? You pick the wager! {rules}", "WAVE" },
      { "emote", "shakes the dice playfully at {opponent}. \"Care for a Deathroll, {opponent}? Name your stakes! {rules}\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "{opponent}, let us share a Deathroll -- set whatever wager feels right! {rules}", "BOW" },
      { "emote", "bows gently to {opponent} with poised dice. \"A Deathroll, {opponent}? You name the stakes. {rules}\"", "NOD" },
    },
    explorer = {
      { "say", "{opponent}, care for a Deathroll? You pick the stakes for this run! {rules}", "WAVE" },
      { "emote", "grins brightly and rolls a die toward {opponent}. \"Deathroll, {opponent}? Name your wager! {rules}\"", "POINT" },
    },
    refined = {
      { "say", "{opponent}, care for a Deathroll? Pray name a wager to your liking. {rules}", "BOW" },
      { "emote", "inclines the head courteously to {opponent}. \"A Deathroll, {opponent}? Set the stakes at your pleasure. {rules}\"", "SALUTE" },
    },
    eccentric = {
      { "say", "Aha! {opponent}, Deathroll time -- name any wild wager you please! {rules}", "CHUCKLE" },
      { "emote", "taps two lucky dice together facing {opponent}. \"Deathroll, {opponent}? Pick the stakes! {rules}\"", "WAVE" },
    },
    zealous = {
      { "say", "{opponent}, face me in a Deathroll and name your wager boldly! {rules}", "SALUTE" },
      { "emote", "raises the dice before {opponent} with bright fervor. \"Deathroll, {opponent}! Declare your stakes! {rules}\"", "POINT" },
    },
    grizzled = {
      { "say", "{opponent}, up for a Deathroll? Call whatever wager suits you. {rules}", "NOD" },
      { "emote", "rattles worn dice once at {opponent}. \"Deathroll, {opponent}. Your call on the stakes. {rules}\"", "POINT" },
    },
    humble = {
      { "say", "{opponent}, would you like a Deathroll? Whatever wager you suggest is fine! {rules}", "BOW" },
      { "emote", "smiles warmly toward {opponent} with dice ready. \"Care to Deathroll, {opponent}? You pick the stakes. {rules}\"", "NOD" },
    },
  },

  offer_open_openwager = {
    honorable = {
      { "say", "Open table for a fair Deathroll -- step up and name your wager! {rules}", "SALUTE" },
      { "emote", "raises the dice cleanly for the room. \"Open Deathroll! Challenger names the stakes! {rules}\"", "WAVE" },
    },
    boisterous = {
      { "say", "OPEN DEATHROLL! Step right up and shout your wager! {rules}", "ROAR" },
      { "emote", "waves the dice high with a booming grin. \"Who wants a Deathroll? Name your stakes! {rules}\"", "CHEER" },
    },
    mystic = {
      { "say", "The dice await a challenger -- step up and name your wager! {rules}", "POINT" },
      { "emote", "holds two gleaming dice open to all. \"Open Deathroll -- you declare the stakes. {rules}\"", "NOD" },
    },
    cunning = {
      { "say", "Open Deathroll! Step up, name your stakes, and test your luck! {rules}", "CHUCKLE" },
      { "emote", "leans forward with a sly grin and poised dice. \"Anyone for a Deathroll? Name your wager! {rules}\"", "WAVE" },
    },
    grim = {
      { "say", "Open Deathroll. Step up and name the price. {rules}", "NOD" },
      { "emote", "lays two heavy dice down and waits. \"Open Deathroll. Challenger names the wager. {rules}\"", "POINT" },
    },
    jovial = {
      { "say", "Anyone up for a Deathroll? Step right up and pick the wager! {rules}", "WAVE" },
      { "emote", "rattles the dice cheerfully for anyone listening. \"Open Deathroll, {pal}! Name your stakes! {rules}\"", "CHEER" },
    },
    spiritual = {
      { "say", "Who wishes to share an open Deathroll? Name whatever stakes feel fair! {rules}", "BOW" },
      { "emote", "offers the dice openly with a calm smile. \"Open Deathroll! Step up and choose the wager. {rules}\"", "WAVE" },
    },
    explorer = {
      { "say", "Open Deathroll for any daring soul -- step up and call the wager! {rules}", "WAVE" },
      { "emote", "tosses a travel die in palm for nearby folk. \"Open Deathroll! You pick the stakes! {rules}\"", "CHEER" },
    },
    refined = {
      { "say", "An open Deathroll awaits -- any challenger may name the wager. {rules}", "BOW" },
      { "emote", "gestures gracefully toward two ivory dice. \"Open Deathroll! Pray suggest the stakes. {rules}\"", "NOD" },
    },
    eccentric = {
      { "say", "The dice are restless! Open Deathroll -- step up and invent the wager! {rules}", "CHUCKLE" },
      { "emote", "bounces the dice playfully for the group. \"Open Deathroll! Challenger chooses the stakes! {rules}\"", "WAVE" },
    },
    zealous = {
      { "say", "Who dares an open Deathroll?! Step forth and declare your wager! {rules}", "ROAR" },
      { "emote", "lifts the dice high with ringing spirit. \"Open Deathroll! Name your stakes and test fate! {rules}\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Open Deathroll. Pull up a seat and name the stakes. {rules}", "NOD" },
      { "emote", "taps two scarred dice down once. \"Open Deathroll -- challenger sets the wager. {rules}\"", "POINT" },
    },
    humble = {
      { "say", "Anyone care for an open Deathroll? Any wager you like is welcome! {rules}", "BOW" },
      { "emote", "holds out the dice with an easy smile. \"Open Deathroll -- feel free to name the stakes. {rules}\"", "WAVE" },
    },
  },

  roll_normal = {
    honorable = {
      { "say", "My turn, {opponent}. Casting 1-{cap} with a steady hand.", "NOD" },
      { "emote", "squares the shoulders and rolls against {opponent}. \"Throwing 1-{cap}, {opponent}. May fortune hold true!\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Watch this, {opponent}! Sending 1-{cap} right back at you!", "CHEER" },
      { "emote", "blows on the dice and hurls them toward {opponent}. \"Rolling 1-{cap}, {opponent}! Stay high!\"", "ROAR" },
    },
    mystic = {
      { "say", "The threads narrow, {opponent}. Casting 1-{cap} into the weave.", "NOD" },
      { "emote", "traces a quick sigil before rolling against {opponent}. \"1-{cap} on the line, {opponent}. Let chance speak.\"", "POINT" },
    },
    cunning = {
      { "say", "Still plenty of breathing room, {opponent}. Rolling 1-{cap}!", "CHUCKLE" },
      { "emote", "gives the dice a slick shake at {opponent}. \"Easy odds at 1-{cap}, {opponent}. Watch and learn.\"", "LAUGH" },
    },
    grim = {
      { "say", "My turn, {opponent}. 1-{cap}. Let it fall.", "NOD" },
      { "emote", "tosses the dice without blinking at {opponent}. \"Rolling 1-{cap}, {opponent}. No fear.\"", "POINT" },
    },
    jovial = {
      { "say", "Alright {opponent}, rolling 1-{cap}! Come on, big number!", "CHUCKLE" },
      { "emote", "gives the dice a lucky shake at {opponent}. \"Here goes 1-{cap}, {opponent}! Keep me alive!\"", "CHEER" },
    },
    spiritual = {
      { "say", "May {spirits} steady this cast of 1-{cap}, {opponent}.", "BOW" },
      { "emote", "whispers a quiet blessing before rolling to {opponent}. \"Casting 1-{cap}, {opponent}. Guide these dice, {spirits}.\"", "NOD" },
    },
    explorer = {
      { "say", "Into uncharted odds at 1-{cap}, {opponent}! Here goes!", "WAVE" },
      { "emote", "gives the dice a brisk toss toward {opponent}. \"Rolling 1-{cap}, {opponent} -- let us see where it lands!\"", "POINT" },
    },
    refined = {
      { "say", "Very well, {opponent}. I shall cast 1-{cap} with composure.", "NOD" },
      { "emote", "flicks the wrist smoothly toward {opponent}. \"A measured cast of 1-{cap}, {opponent}.\"", "BOW" },
    },
    eccentric = {
      { "say", "Spin, little cubes! Casting 1-{cap} straight at {opponent}!", "CHUCKLE" },
      { "emote", "whispers a secret to the dice facing {opponent}. \"Rolling 1-{cap}, {opponent}! Surprise us both!\"", "WAVE" },
    },
    zealous = {
      { "say", "With unwavering heart I cast 1-{cap}, {opponent}!", "SALUTE" },
      { "emote", "casts the dice firmly before {opponent}. \"1-{cap}, {opponent}! Fortune rewards the bold!\"", "POINT" },
    },
    grizzled = {
      { "say", "Plenty of room left at 1-{cap}, {opponent}. Rolling.", "NOD" },
      { "emote", "drops a practiced roll toward {opponent}. \"1-{cap}, {opponent}. Seen worse odds.\"", "POINT" },
    },
    humble = {
      { "say", "My turn, {opponent} -- rolling 1-{cap}, hoping for a kind bounce!", "BOW" },
      { "emote", "casts the dice gently before {opponent}. \"Throwing 1-{cap}, {opponent}. Best of luck to us both!\"", "NOD" },
    },
  },

  roll_tense = {
    honorable = {
      { "say", "Down to 1-{cap}, {opponent}! Nerve and honor decide it now.", "SALUTE" },
      { "emote", "draws a calm breath facing {opponent}. \"Single digits at 1-{cap}, {opponent}! Hold the line!\"", "NOD" },
    },
    boisterous = {
      { "say", "WHOA! 1-{cap} against {opponent}?! My heart is pounding!", "ROAR" },
      { "emote", "sweats bullets while grinning wildly at {opponent}. \"1-{cap}, {opponent}! Anything but a one!\"", "FLEX" },
    },
    mystic = {
      { "say", "A razor edge at 1-{cap}, {opponent}. Fate holds its breath.", "NOD" },
      { "emote", "narrows the eyes as the dice hover near {opponent}. \"Only 1-{cap} left, {opponent}. The omen tightens!\"", "POINT" },
    },
    cunning = {
      { "say", "Danger zone at 1-{cap}, {opponent}! Time to sweat.", "CHUCKLE" },
      { "emote", "taps the table nervously beside {opponent}. \"1-{cap}, {opponent}! Come on dice, do not betray me now!\"", "SHY" },
    },
    grim = {
      { "say", "1-{cap}, {opponent}. The blade is at my throat.", "NOD" },
      { "emote", "stares coldly down at the dice before {opponent}. \"1-{cap}, {opponent}. Sink or survive.\"", "POINT" },
    },
    jovial = {
      { "say", "Ooh, nail-biter! 1-{cap} against {opponent}, here we go!", "CHUCKLE" },
      { "emote", "peeks through fingers at {opponent}. \"1-{cap}, {opponent}! Please be anything higher than one!\"", "SHY" },
    },
    spiritual = {
      { "say", "Grant me grace at 1-{cap}, {spirits}! Steady now, {opponent}.", "BOW" },
      { "emote", "clasps the dice reverently before {opponent}. \"Down to 1-{cap}, {opponent}. May {spirits} shield this roll!\"", "NOD" },
    },
    explorer = {
      { "say", "Narrow ledge at 1-{cap}, {opponent}! One slip and I tumble!", "CHUCKLE" },
      { "emote", "leans in intently across from {opponent}. \"1-{cap}, {opponent}! Navigating thin ice right now!\"", "SHY" },
    },
    refined = {
      { "say", "Delicate margins at 1-{cap}, {opponent}. Poise under pressure.", "NOD" },
      { "emote", "adjusts the cuffs calmly before {opponent}. \"1-{cap}, {opponent}. A true test of composure.\"", "BOW" },
    },
    eccentric = {
      { "say", "Tiny numbers! 1-{cap} against {opponent} -- behave, you mischievous cubes!", "LAUGH" },
      { "emote", "wiggles fingers dramatically over the dice at {opponent}. \"1-{cap}, {opponent}! No ones allowed!\"", "SHY" },
    },
    zealous = {
      { "say", "The crucible narrows to 1-{cap}, {opponent}! I will not falter!", "ROAR" },
      { "emote", "grips the dice tightly facing {opponent}. \"1-{cap}, {opponent}! Stand firm against the one!\"", "FLEX" },
    },
    grizzled = {
      { "say", "Tight corner at 1-{cap}, {opponent}. Sweat does not help -- rolling.", "NOD" },
      { "emote", "exhales slowly and eyes {opponent}. \"1-{cap}, {opponent}. Here is where nerves crack.\"", "POINT" },
    },
    humble = {
      { "say", "Oh my, down to 1-{cap} against {opponent}! Fingers crossed!", "SHY" },
      { "emote", "holds breath politely facing {opponent}. \"Rolling 1-{cap}, {opponent} -- please stay clear of one!\"", "NOD" },
    },
  },

  roll_coinflip = {
    honorable = {
      { "say", "A pure 1-{cap} coin flip, {opponent}! Stand witness to fate!", "SALUTE" },
      { "emote", "salutes {opponent} before the final cast. \"1-{cap}, {opponent}! All honor on a single flip!\"", "BOW" },
    },
    boisterous = {
      { "say", "FIFTY-FIFTY! 1-{cap} against {opponent}! DO OR DIE!", "ROAR" },
      { "emote", "roars to the rafters eyeing {opponent}. \"1-{cap}, {opponent}! GIVE ME A TWO!\"", "CHEER" },
    },
    mystic = {
      { "say", "Two paths remain at 1-{cap}, {opponent}. One lives, one falls.", "POINT" },
      { "emote", "suspends the final die before {opponent}. \"1-{cap}, {opponent}. The ultimate coin flip of fate!\"", "NOD" },
    },
    cunning = {
      { "say", "Heads I live, tails I pay {opponent}! Rolling 1-{cap}!", "LAUGH" },
      { "emote", "grins through gritted teeth at {opponent}. \"1-{cap}, {opponent}! Pure fifty-fifty madness!\"", "SHY" },
    },
    grim = {
      { "say", "1-{cap}, {opponent}. Coin flip for survival.", "NOD" },
      { "emote", "releases the final die without flinching at {opponent}. \"1-{cap}, {opponent}. End it.\"", "POINT" },
    },
    jovial = {
      { "say", "IT IS A 1-{cap} COIN FLIP, {opponent}! Hold onto your hat!", "CHEER" },
      { "emote", "clenches both fists tightly facing {opponent}. \"1-{cap}, {opponent}! Come on lucky two!\"", "SHY" },
    },
    spiritual = {
      { "say", "1-{cap}, {opponent}! Everything rests in the hands of {spirits}!", "BOW" },
      { "emote", "closes the eyes in calm faith before {opponent}. \"1-{cap}, {opponent}. Let {spirits} choose!\"", "KNEEL" },
    },
    explorer = {
      { "say", "The edge of the map, {opponent}! 1-{cap} coin flip -- leap of faith!", "CHEER" },
      { "emote", "flips the final die skyward before {opponent}. \"1-{cap}, {opponent}! Show me a two!\"", "ROAR" },
    },
    refined = {
      { "say", "A stark 1-{cap} duel of chance, {opponent}. How deliciously dramatic!", "BOW" },
      { "emote", "raises a poised brow at {opponent}. \"1-{cap}, {opponent}. One single cast decides everything.\"", "SALUTE" },
    },
    eccentric = {
      { "say", "BEEP-BOOP COIN FLIP! 1-{cap} against {opponent} -- TWO, TWO, TWO!", "CHEER" },
      { "emote", "spins once before tossing the die at {opponent}. \"1-{cap}, {opponent}! Defy gravity and land on two!\"", "LAUGH" },
    },
    zealous = {
      { "say", "1-{cap}, {opponent}! Judgment arrives on a razor flip -- GIVE ME TWO!", "ROAR" },
      { "emote", "slams the final cast down before {opponent}. \"1-{cap}, {opponent}! Victory or ruin!\"", "FLEX" },
    },
    grizzled = {
      { "say", "1-{cap}, {opponent}. Fifty-fifty. Toss it and live with it.", "NOD" },
      { "emote", "flips the die with a hardened scowl at {opponent}. \"1-{cap}, {opponent}. Two keeps me breathing.\"", "POINT" },
    },
    humble = {
      { "say", "Down to 1-{cap}, {opponent}! What a finish -- here goes nothing!", "SHY" },
      { "emote", "clasps hands briefly before rolling to {opponent}. \"1-{cap}, {opponent}! Hoping gently for a two!\"", "BOW" },
    },
  },

  nudge = {
    honorable = {
      { "say", "The dice wait on you, {opponent}. Your turn to /roll {cap}.", "POINT" },
      { "emote", "gestures politely toward {opponent}. \"Your cast, {opponent} -- give us a /roll {cap}!\"", "NOD" },
    },
    boisterous = {
      { "say", "Come on, {opponent}! Do not freeze up -- /roll {cap} already!", "LAUGH" },
      { "emote", "drums fingers impatiently toward {opponent}. \"Your turn, {opponent}! Slam down that /roll {cap}!\"", "POINT" },
    },
    mystic = {
      { "say", "Fate pauses for your cast, {opponent}. /roll {cap} when ready.", "NOD" },
      { "emote", "inclines a brow toward {opponent}. \"The weave awaits your /roll {cap}, {opponent}.\"", "POINT" },
    },
    cunning = {
      { "say", "Getting cold feet, {opponent}? Step up and /roll {cap}!", "CHUCKLE" },
      { "emote", "taps a foot with a sly smirk at {opponent}. \"Clock is ticking, {opponent} -- /roll {cap}!\"", "CHICKEN" },
    },
    grim = {
      { "say", "Your turn, {opponent}. /roll {cap}.", "POINT" },
      { "emote", "folds the arms and stares at {opponent}. \"We wait on your /roll {cap}, {opponent}.\"", "NOD" },
    },
    jovial = {
      { "say", "You are up, {opponent}! Let us see that /roll {cap}!", "WAVE" },
      { "emote", "grins encouragingly at {opponent}. \"Your roll, {opponent}! Give /roll {cap} a good shake!\"", "CHEER" },
    },
    spiritual = {
      { "say", "Take your breath, {opponent}, and cast /roll {cap} when ready.", "BOW" },
      { "emote", "nods patiently toward {opponent}. \"Your turn in the circle, {opponent} -- /roll {cap}.\"", "NOD" },
    },
    explorer = {
      { "say", "Your move on the trail, {opponent}! Give us a /roll {cap}!", "WAVE" },
      { "emote", "points toward the dice for {opponent}. \"Ready when you are, {opponent} -- /roll {cap}!\"", "POINT" },
    },
    refined = {
      { "say", "Whenever it suits you, {opponent}, the table awaits your /roll {cap}.", "BOW" },
      { "emote", "gestures gracefully toward {opponent}. \"Your cast, {opponent} -- a /roll {cap}, if you please.\"", "NOD" },
    },
    eccentric = {
      { "say", "Yoo-hoo, {opponent}! The cubes are getting sleepy -- /roll {cap}!", "WAVE" },
      { "emote", "tilts the head curiously at {opponent}. \"Your turn to /roll {cap}, {opponent}! Shake them up!\"", "CHUCKLE" },
    },
    zealous = {
      { "say", "Do not hesitate, {opponent}! Step forward and cast /roll {cap}!", "POINT" },
      { "emote", "eyes {opponent} with eager fire. \"Fate calls your name, {opponent} -- /roll {cap}!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "We are not getting any younger, {opponent}. /roll {cap}.", "NOD" },
      { "emote", "taps the ground patiently facing {opponent}. \"Your cast, {opponent}. Let us see /roll {cap}.\"", "POINT" },
    },
    humble = {
      { "say", "No rush at all, {opponent} -- it is your turn to /roll {cap}!", "WAVE" },
      { "emote", "nods warmly toward {opponent}. \"Whenever you are ready, {opponent} -- /roll {cap}!\"", "BOW" },
    },
  },

  win = {
    honorable = {
      { "say", "A hard-fought Deathroll, {opponent}! Victory is mine for {wager}.", "SALUTE" },
      { "emote", "salutes {opponent} with genuine respect. \"Well contested, {opponent}! I claim the match for {wager}.\"", "BOW" },
    },
    boisterous = {
      { "say", "BOOM! Better luck next round, {opponent}! I take it for {wager}!", "ROAR" },
      { "emote", "throws both fists skyward laughing at {opponent}. \"HAHA! Victory over {opponent} for {wager}!\"", "DANCE" },
    },
    mystic = {
      { "say", "The final one claimed you, {opponent}. Fortune grants me {wager}.", "BOW" },
      { "emote", "inclines the head calmly to {opponent}. \"Fate has spoken, {opponent}. The match for {wager} is mine.\"", "APPLAUD" },
    },
    cunning = {
      { "say", "Smooth win over {opponent}! I will gladly collect on {wager}.", "LAUGH" },
      { "emote", "holds out an open palm with a wicked grin at {opponent}. \"Tough break, {opponent} -- pay up on {wager}!\"", "CHUCKLE" },
    },
    grim = {
      { "say", "You hit one, {opponent}. The match for {wager} is mine.", "NOD" },
      { "emote", "gives {opponent} a curt nod of closure. \"Finished, {opponent}. Settle up for {wager}.\"", "SALUTE" },
    },
    jovial = {
      { "say", "Woohoo! Good game, {opponent}! That settles it for {wager}!", "CHEER" },
      { "emote", "beams brightly and claps for {opponent}. \"What a thriller, {opponent}! I win the match for {wager}!\"", "DANCE" },
    },
    spiritual = {
      { "say", "Praise {spirits}! A spirited match, {opponent}, won for {wager}.", "BOW" },
      { "emote", "bows gratefully to {opponent}. \"Thank you for a joyful contest, {opponent}! Fortune grants me {wager}.\"", "THANK" },
    },
    explorer = {
      { "say", "What a ride, {opponent}! I claim the expedition prize of {wager}!", "CHEER" },
      { "emote", "raises a triumphant fist toward {opponent}. \"Fortune charted my win for {wager}, {opponent}!\"", "APPLAUD" },
    },
    refined = {
      { "say", "A splendidly played match, {opponent}. I believe {wager} comes to me.", "BOW" },
      { "emote", "offers {opponent} a polite flourish. \"Well played, {opponent}. Shall we settle {wager}?\"", "SALUTE" },
    },
    eccentric = {
      { "say", "THE CUBES OBEYED! Hooray! Good game, {opponent}, I claim {wager}!", "DANCE" },
      { "emote", "does a happy little hop facing {opponent}. \"One claimed you, {opponent}! Victory for {wager}!\"", "CHEER" },
    },
    zealous = {
      { "say", "Triumph! Fortune crowns my resolve over {opponent} for {wager}!", "ROAR" },
      { "emote", "salutes {opponent} with blazing pride. \"Well met, {opponent}! The prize of {wager} is mine!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Still got it. Tough roll, {opponent} -- I take {wager}.", "NOD" },
      { "emote", "gives {opponent} a dry, knowing nod. \"House rules, {opponent}. Hand over {wager}.\"", "CHUCKLE" },
    },
    humble = {
      { "say", "Oh, lucky bounce for me! Thank you for a lovely match, {opponent}, for {wager}!", "THANK" },
      { "emote", "bows appreciatively to {opponent}. \"Good game, {opponent}! Fortune smiled on me for {wager}.\"", "BOW" },
    },
  },

  lose = {
    honorable = {
      { "say", "A one! Fairly beaten, {opponent}. You win the match for {wager}.", "BOW" },
      { "emote", "offers {opponent} a crisp salute of defeat. \"Well won, {opponent}! Honor binds me to settle {wager}.\"", "CONGRATULATE" },
    },
    boisterous = {
      { "say", "GAH, A ONE! You got me good, {opponent}! Well won for {wager}!", "LAUGH" },
      { "emote", "slaps a palm to the forehead laughing at {opponent}. \"Cleaned out by {opponent} for {wager}! Rematch soon!\"", "APPLAUD" },
    },
    mystic = {
      { "say", "Fate turned against me with a one, {opponent}. You earn {wager}.", "BOW" },
      { "emote", "inclines the head graciously to {opponent}. \"The dice favored you, {opponent}. Consider {wager} yours.\"", "CONGRATULATE" },
    },
    cunning = {
      { "say", "Burn these cursed dice! You win this time, {opponent}, for {wager}.", "LAUGH" },
      { "emote", "groans with a rueful smirk at {opponent}. \"Alright {opponent}, you earned {wager}. Double or nothing later!\"", "SHY" },
    },
    grim = {
      { "say", "One. You win, {opponent}. I will pay up on {wager}.", "NOD" },
      { "emote", "gives {opponent} a stony nod. \"A debt is a debt, {opponent}. You took {wager} clean.\"", "SALUTE" },
    },
    jovial = {
      { "say", "Oof, rolled a one! Nice win, {opponent}! Enjoy {wager}!", "LAUGH" },
      { "emote", "grins sheepishly and applauds {opponent}. \"Good game, {opponent}! You take the match for {wager}!\"", "CONGRATULATE" },
    },
    spiritual = {
      { "say", "Humility arrives as a one! Blessings on your win, {opponent}, for {wager}.", "BOW" },
      { "emote", "bows with serene grace to {opponent}. \"May {spirits} bless your victory, {opponent}! You earn {wager}.\"", "CONGRATULATE" },
    },
    explorer = {
      { "say", "Hit a snag with a one! Well navigated, {opponent} -- {wager} is yours!", "APPLAUD" },
      { "emote", "tips the brow cheerfully to {opponent}. \"You outlasted me, {opponent}! Settling up on {wager}.\"", "CONGRATULATE" },
    },
    refined = {
      { "say", "A dreadful one! My compliments, {opponent} -- I shall settle {wager} at once.", "BOW" },
      { "emote", "bows with dignified grace to {opponent}. \"Well played, {opponent}. {wager} is squarely yours.\"", "APPLAUD" },
    },
    eccentric = {
      { "say", "BETRAYED BY MY OWN CUBES! A one! Enjoy {wager}, {opponent}!", "LAUGH" },
      { "emote", "stares in mock horror at the dice before bowing to {opponent}. \"You win {wager}, {opponent}!\"", "CONGRATULATE" },
    },
    zealous = {
      { "say", "I fell to a one! A worthy triumph, {opponent} -- take {wager} with honor!", "SALUTE" },
      { "emote", "salutes {opponent} firmly despite the loss. \"Well won, {opponent}! I pay {wager} without complaint!\"", "CONGRATULATE" },
    },
    grizzled = {
      { "say", "Rolled a one. Fair and square, {opponent} -- {wager} is yours.", "NOD" },
      { "emote", "shakes the head with a wry grin at {opponent}. \"You got me, {opponent}. Paying up on {wager}.\"", "SALUTE" },
    },
    humble = {
      { "say", "Haha, a one! Well deserved victory, {opponent} -- let me settle {wager}!", "CONGRATULATE" },
      { "emote", "claps warmly for {opponent}. \"Wonderful round, {opponent}! Happy to settle {wager}.\"", "BOW" },
    },
  },

  rematch = {
    honorable = {
      { "say", "{opponent}, shall we meet again in a rematch Deathroll for {wager}? {rules}", "SALUTE" },
      { "emote", "salutes {opponent} and gathers the dice anew. \"A rematch for {wager}, {opponent}? {rules}\"", "BOW" },
    },
    boisterous = {
      { "say", "RUN IT BACK, {opponent}! Rematch Deathroll for {wager}! {rules}", "ROAR" },
      { "emote", "slams the dice ready with a roaring grin at {opponent}. \"Rematch for {wager}, {opponent}! {rules}\"", "CHEER" },
    },
    mystic = {
      { "say", "Shall we spin the threads once more, {opponent}? Rematch for {wager}! {rules}", "NOD" },
      { "emote", "lifts the dice again before {opponent}. \"Another Deathroll for {wager}, {opponent}? {rules}\"", "POINT" },
    },
    cunning = {
      { "say", "Care to press your luck, {opponent}? Rematch Deathroll for {wager}! {rules}", "CHUCKLE" },
      { "emote", "flashes a sharp grin and shakes the dice at {opponent}. \"One more round for {wager}, {opponent}? {rules}\"", "POINT" },
    },
    grim = {
      { "say", "Again, {opponent}. Rematch Deathroll for {wager}. {rules}", "NOD" },
      { "emote", "resets the dice coolly before {opponent}. \"Rematch for {wager}, {opponent}. {rules}\"", "POINT" },
    },
    jovial = {
      { "say", "That was a blast, {opponent}! Up for a rematch at {wager}? {rules}", "WAVE" },
      { "emote", "scoops up the dice cheerfully facing {opponent}. \"Another round for {wager}, {opponent}? {rules}\"", "CHEER" },
    },
    spiritual = {
      { "say", "Shall we honor {spirits} with a rematch Deathroll, {opponent}, for {wager}? {rules}", "BOW" },
      { "emote", "inclines the head warmly toward {opponent}. \"Another Deathroll for {wager}, {opponent}? {rules}\"", "NOD" },
    },
    explorer = {
      { "say", "Ready for round two, {opponent}? Rematch Deathroll for {wager}! {rules}", "WAVE" },
      { "emote", "shakes the dice eagerly toward {opponent}. \"Another run at {wager}, {opponent}? {rules}\"", "CHEER" },
    },
    refined = {
      { "say", "{opponent}, might I tempt you with a rematch Deathroll for {wager}? {rules}", "BOW" },
      { "emote", "presents the dice once more to {opponent}. \"Shall we play a rematch for {wager}, {opponent}? {rules}\"", "SALUTE" },
    },
    eccentric = {
      { "say", "Encore! Encore! {opponent}, rematch Deathroll for {wager}! {rules}", "CHUCKLE" },
      { "emote", "wiggles the dice playfully at {opponent}. \"My cubes demand a rematch for {wager}, {opponent}! {rules}\"", "WAVE" },
    },
    zealous = {
      { "say", "Once more into the fire, {opponent}! Rematch Deathroll for {wager}! {rules}", "ROAR" },
      { "emote", "holds the dice high facing {opponent}. \"A rematch for {wager}, {opponent}! Let fate roar! {rules}\"", "SALUTE" },
    },
    grizzled = {
      { "say", "One more round, {opponent}? Rematch Deathroll at {wager}. {rules}", "NOD" },
      { "emote", "pushes the dice back into play before {opponent}. \"Rematch for {wager}, {opponent}. {rules}\"", "POINT" },
    },
    humble = {
      { "say", "Would you care for another round, {opponent}? Rematch for {wager}! {rules}", "BOW" },
      { "emote", "offers the dice gently again to {opponent}. \"Care for a rematch at {wager}, {opponent}? {rules}\"", "NOD" },
    },
  },
}

-- ------------------------------------------------------------ rendering --

local function subTokens(text, map)
  return (text:gsub("{(%a+)}", function(tok)
    local v = map[strlower(tok)]
    if v == nil then return nil end
    return v
  end))
end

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

local function resolveVoiceAndWho(who, byVoice)
  local R = type(ns) == "table" and ns.RpLines or nil
  local V = type(ns) == "table" and ns.RpVoices or nil
  local rawVoice = type(who) == "table" and type(who.voice) == "string" and strlower(who.voice) or nil
  local w = (R and R.who and R.who(who)) or (type(who) == "table" and who) or { voice = "jovial", race = "plain", strength = "light" }
  local voiceKey = (rawVoice and type(byVoice) == "table" and byVoice[rawVoice]) and rawVoice or w.voice
  if voiceKey ~= w.voice then
    local copy = {}
    for k, v in pairs(w) do copy[k] = v end
    copy.voice = voiceKey
    w = copy
  end
  return w, voiceKey, R, V
end

-- Renders all lines in poolKey for who & ctx.
-- CRITICAL: runs V.make BEFORE raw substitution of {opponent}, {cap}, {wager}, {rules}
-- so player names, numbers, wagers, and rules are NEVER mangled by race accents!
function DR.linesFor(who, poolKey, ctx)
  local g = type(ctx) == "table" and ctx or (type(DR.game) == "table" and DR.game or {})
  local opp = (type(g.opponent) == "string" and g.opponent ~= "") and g.opponent or "challenger"
  local capVal = tonumber(g.cap) or tonumber(g.startMax) or DR.DEFAULT_MAX
  local capStr = tostring(floor(capVal))
  local wagerStr = (type(g.wager) == "string" and g.wager ~= "") and g.wager or "friendly stakes"
  local rulesStr = (type(g.rules) == "string" and g.rules ~= "") and g.rules
    or ("Roll 1-" .. capStr .. ", match the last roll, first to 1 loses!")
  return DR.renderPool(DR.POOLS[poolKey], who, poolKey, {
    opponent = opp,
    cap = capStr,
    wager = wagerStr,
    rules = rulesStr,
  })
end

-- who's lines of a game's pool ({ voice = { { kind, text, anim }, ... } }): accented, then map's words put in. Every
-- tavern game's lines go through here (Liar's Dice's too, RpLiarsDice.lua).
function DR.renderPool(byVoice, who, poolKey, map)
  if type(byVoice) ~= "table" then return {} end
  local w, voiceKey, R, V = resolveVoiceAndWho(who, byVoice)
  local list = byVoice[voiceKey] or byVoice[V and V.DEFAULT or "jovial"]
  if type(list) ~= "table" then return {} end
  local limit = (R and R.LIMIT) or DR.LIMIT
  local out = {}
  for i, e in ipairs(list) do
    local accented = e[2]
    if V and type(V.make) == "function" then
      accented = V.make(accented, w.race, w.strength, w.raceName, w.spec, w.class)
    end
    local text = trimToLimit(subTokens(accented, map), limit)
    local anim = type(e[3]) == "string" and e[3] ~= "" and strupper(e[3]) or nil
    out[i] = { kind = e[1], text = text, anim = anim, id = poolKey .. ":" .. i }
  end
  return out
end

-- Picks one non-repeating rendered line from poolKey using R.next's shuffle bag (@deathroll:<poolKey>).
function DR.pick(who, poolKey, ctx, db, rng, opts)
  return DR.pickLine(DR.linesFor(who, poolKey, ctx), DR.POOLS[poolKey], who, "@deathroll:" .. tostring(poolKey), db, rng, opts)
end

-- One of a game's rendered lines, by the shuffle bag kept under bagKey.
function DR.pickLine(lines, byVoice, who, bagKey, db, rng, opts)
  if #lines == 0 then return nil, lines end
  local candidates = lines
  if type(opts) == "table" and opts.preferEmote then
    local emotes = {}
    for _, l in ipairs(lines) do
      if l.kind == "emote" then emotes[#emotes + 1] = l end
    end
    if #emotes > 0 then candidates = emotes end
  end
  local w, _, R = resolveVoiceAndWho(who, byVoice)
  if R and type(R.next) == "function" and type(db) == "table" then
    local chosen = R.next(db, w, { key = bagKey, lines = candidates }, rng)
    return chosen or candidates[1], lines
  end
  local idx = 1
  if #candidates > 1 then
    local r = (rng or math.random)(#candidates)
    if type(r) == "number" then
      if r >= 0 and r < 1 then idx = floor(r * #candidates) + 1
      else idx = clamp(floor(r), 1, #candidates) end
    end
  end
  return candidates[idx], lines
end

-- What another tavern game's rules share with this one (RpLiarsDice.lua).
DR.kit = {
  isSecret = isSecret, clockOr = clockOr, epoch = epoch, clamp = clamp, boolCall = safeBoolCall,
  field = sanitizeField, split = splitPipe, inMyGroup = unitInMyGroup, inMyGuild = unitInMyGuild, groupUnits = GROUP_UNITS,
}

return DR
