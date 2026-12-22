-- FantasyForce Interactive Deathroll Gambling RP (RpDeathroll.lua):
-- Context-driven Deathroll (/rp gamble, /rp deathroll, /rp dr, /rp bet) with
-- Tavern Table UI sync, targeted or open-table offers, blank/open-wager invitations,
-- secret-safe CHAT_MSG_SYSTEM roll tracking, addon-to-addon live dice sync ("FFDR"),
-- live roll history chain, observer callbacks, stakes-aware 13-voice roll lines
-- (normal / tense / coinflip), nudges, victory/pay-up reactions, rematches, and
-- 180-second inactivity auto-expiry.
--
-- Plain Lua 5.1 with zero Blizzard frame/global mutations and zero auto-chat.
-- Never calls SendChatMessage or RandomRoll from any event handler.
-- Race accenting runs BEFORE raw placeholder substitution ({opponent}, {cap}, {wager},
-- {rules}) so player names, numbers, wagers, and rules are never mangled.

local _, ns = ...
local DR = (type(ns) == "table" and ns.RpDeathroll) or {}
if type(ns) == "table" then ns.RpDeathroll = DR end

local type, ipairs, pairs, tostring, tonumber, pcall = type, ipairs, pairs, tostring, tonumber, pcall
local floor, max, min = math.floor, math.max, math.min
local strlower, strupper = string.lower, string.upper

DR.TIMEOUT = 180
DR.DEFAULT_WAGER = "10g"
DR.DEFAULT_CAP = 500
DR.DEFAULT_MAX = DR.DEFAULT_CAP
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
DR.remoteTable = DR.remoteTable
DR.lastMatch = DR.lastMatch
DR.listeners = DR.listeners or {}
DR.lastSyncAt = DR.lastSyncAt or -1e9
DR.lastSyncByKind = DR.lastSyncByKind or {}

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

-- First word of a player name with realm suffix and trailing punctuation stripped; nil when empty or secret.
function DR.short(name)
  if isSecret(name) or type(name) ~= "string" then return nil end
  local s = name:gsub("^%s+", ""):gsub("%s+$", "")
  s = s:gsub("[%.!,;:%?]+$", "")
  s = s:gsub("%-.*$", "")
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  local first = s:match("^(%S+)")
  if not first or first == "" then return nil end
  return first
end

local function clamp(n, lo, hi)
  if n < lo then return lo end
  if n > hi then return hi end
  return n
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

function DR.notify(event, payload)
  if type(DR.onChange) == "function" then
    pcall(DR.onChange, event, payload)
  end
  for _, fn in ipairs(DR.listeners) do
    pcall(fn, event, payload)
  end
end

-- ------------------------------------------------------- addon live sync --

function DR.registerPrefix()
  local reg = (type(C_ChatInfo) == "table" and C_ChatInfo.RegisterAddonMessagePrefix) or RegisterAddonMessagePrefix
  if type(reg) ~= "function" then return false end
  local ok, res = pcall(reg, DR.ADDON_PREFIX)
  return ok and res and true or false
end

local function sanitizeField(v, maxLen)
  if isSecret(v) or v == nil then return "*" end
  local s = tostring(v):gsub("^%s+", ""):gsub("%s+$", "")
  if s == "" then return "*" end
  local out = {}
  local limit = maxLen or 24
  for i = 1, #s do
    local b = string.byte(s, i)
    if b >= 32 and b <= 126 and b ~= 124 then
      out[#out + 1] = string.char(b)
      if #out >= limit then break end
    end
  end
  local clean = table.concat(out):gsub("^%s+", ""):gsub("%s+$", "")
  if clean == "" then return "*" end
  return clean
end

local function safeBoolCall(fn)
  if type(fn) ~= "function" then return false end
  local ok, v = pcall(fn)
  if not ok or isSecret(v) then return false end
  return v and true or false
end

local function safeNumCall(fn)
  if type(fn) ~= "function" then return 0 end
  local ok, v = pcall(fn)
  if not ok or isSecret(v) then return 0 end
  return tonumber(v) or 0
end

function DR.syncChannel()
  if safeBoolCall(IsInRaid) or safeNumCall(GetNumRaidMembers) > 0 then return "RAID" end
  if safeBoolCall(IsInGroup) or safeNumCall(GetNumPartyMembers) > 0 then return "PARTY" end
  if safeBoolCall(IsInGuild) then return "GUILD" end
  return nil
end

function DR.sendSync(kind, payload, now, force)
  if type(payload) ~= "string" or payload == "" or #payload > DR.SYNC_MAX_BYTES then return false end
  local chan = DR.syncChannel()
  if not chan then return false end
  local t = (not isSecret(now) and tonumber(now)) or safeTime()
  local key = tostring(kind or "SYNC")
  local last = DR.lastSyncByKind[key] or -1e9
  if not force and (t - last) < DR.SYNC_THROTTLE then return false end
  local sendFn = (type(C_ChatInfo) == "table" and C_ChatInfo.SendAddonMessage) or SendAddonMessage
  if type(sendFn) ~= "function" then return false end
  DR.lastSyncByKind[key] = t
  DR.lastSyncAt = t
  local ok = pcall(sendFn, DR.ADDON_PREFIX, payload, chan)
  return ok and true or false
end

function DR.broadcastOffer(game, now)
  local g = type(game) == "table" and game or DR.game
  if not g then return false end
  local starter = sanitizeField(DR.short(safeMyName()) or "Player", 24)
  local opp = sanitizeField(g.opponent, 24)
  local wager = sanitizeField(g.wager, 20)
  local startMax = tostring(floor(tonumber(g.startMax) or DR.DEFAULT_MAX))
  local msg = "OFFER|" .. starter .. "|" .. opp .. "|" .. wager .. "|" .. startMax
  return DR.sendSync("OFFER", msg, now)
end

function DR.broadcastRoll(roller, opponent, val, prevCap, wager, now)
  local rName = sanitizeField(DR.short(roller) or DR.short(safeMyName()) or "Player", 24)
  local opp = sanitizeField(opponent, 24)
  local vNum = floor(tonumber(val) or 0)
  local cNum = floor(tonumber(prevCap) or 0)
  if vNum < 1 or cNum < 2 or vNum > cNum then return false end
  local wField = sanitizeField(wager, 20)
  local msg = "ROLL|" .. rName .. "|" .. opp .. "|" .. tostring(vNum) .. "|" .. tostring(cNum) .. "|" .. wField
  return DR.sendSync("ROLL", msg, now)
end

function DR.broadcastReset(now)
  local who = sanitizeField(DR.short(safeMyName()) or "Player", 24)
  local msg = "RESET|" .. who
  return DR.sendSync("RESET", msg, now)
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
DR.REMOTE_MAX = 1000000
local function peerNum(s, lo)
  local n = tonumber(s)
  if type(n) ~= "number" or n ~= n or n < lo or n > DR.REMOTE_MAX then return nil end
  return floor(n)
end

-- Whether the watched table is a live duel between two known players (not ended, not timed out).
local function liveDuel(rt, t)
  return type(rt) == "table" and rt.state ~= "ended" and rt.starter ~= nil and rt.opponent ~= nil
    and (t - (tonumber(rt.updatedAt) or 0)) <= DR.TIMEOUT
end

local function samePlayer(a, b)
  return type(a) == "string" and type(b) == "string" and strlower(a) == strlower(b)
end

local function pushHistory(tbl, entry)
  if type(tbl.history) ~= "table" then tbl.history = {} end
  tbl.history[#tbl.history + 1] = entry
  while #tbl.history > DR.HISTORY_MAX do
    table.remove(tbl.history, 1)
  end
  tbl.lastRoll = entry
end

-- Secret-safe CHAT_MSG_ADDON handler for prefix "FFDR".
-- Updates DR.remoteTable and notifies UI observers; NEVER sends public chat or rolls.
function DR.onAddonMessage(prefix, msg, dist, sender, now)
  if isSecret(prefix) or isSecret(msg) or isSecret(dist) or isSecret(sender) or isSecret(now) then
    return false
  end
  if prefix ~= DR.ADDON_PREFIX then return false end
  if type(msg) ~= "string" or msg == "" or #msg > DR.SYNC_MAX_BYTES then return false end
  for i = 1, #msg do
    local b = string.byte(msg, i)
    if b < 32 or b > 126 then return false end
  end

  local me = DR.short(safeMyName())
  local from = DR.short(sender)
  if me and from and strlower(me) == strlower(from) then return false end

  local t = tonumber(now) or safeTime()
  local parts = splitPipe(msg)
  local kind = parts[1]

  if kind == "OFFER" then
    local starter = DR.short(parts[2]) or from
    local opp = (parts[3] and parts[3] ~= "*" and parts[3] ~= "") and DR.short(parts[3]) or nil
    local wager = (parts[4] and parts[4] ~= "*" and parts[4] ~= "") and parts[4] or nil
    local startMax = peerNum(parts[5], 2)
    if not (starter and startMax) then return false end
    DR.remoteTable = {
      state = "offer",
      starter = starter,
      opponent = opp,
      wager = wager,
      startMax = startMax,
      cap = startMax,
      history = {},
      lastRoll = nil,
      updatedAt = t,
      dist = type(dist) == "string" and dist or nil,
    }
    DR.notify("peer_offer", {
      remote = DR.remoteTable,
      starter = starter,
      opponent = opp,
      wager = wager,
      startMax = startMax,
      dist = DR.remoteTable.dist,
    })
    return true
  end

  if kind == "ROLL" then
    local roller = DR.short(parts[2]) or from
    local opp = (parts[3] and parts[3] ~= "*" and parts[3] ~= "") and DR.short(parts[3]) or nil
    local val = peerNum(parts[4], 1)
    local prevCap = peerNum(parts[5], 2)
    local wager = (parts[6] and parts[6] ~= "*" and parts[6] ~= "") and parts[6] or nil
    if not (roller and val and prevCap) then return false end
    if val > prevCap then return false end
    local rt = DR.remoteTable
    if liveDuel(rt, t) then
      -- a second duel in the same raid or guild never hijacks the one being watched (its next OFFER may replace it,
      -- or this one ends or times out), and a stale or repeated copy of a roll never pushes the cap back up
      if not (samePlayer(roller, rt.starter) or samePlayer(roller, rt.opponent)) then return false end
      if prevCap > (tonumber(rt.cap) or prevCap) then return false end
    end
    if type(rt) ~= "table" or (t - (tonumber(rt.updatedAt) or 0)) > DR.TIMEOUT or rt.state == "ended" then
      rt = {
        state = "active",
        starter = roller,
        opponent = opp,
        wager = wager,
        startMax = prevCap,
        cap = prevCap,
        history = {},
        lastRoll = nil,
        updatedAt = t,
        dist = type(dist) == "string" and dist or nil,
      }
      DR.remoteTable = rt
    end
    if not rt.opponent then
      -- an open table: whoever rolls against the starter took it (their message names the starter as opponent)
      if not samePlayer(roller, rt.starter) then rt.opponent = roller
      elseif opp then rt.opponent = opp end
    end
    if wager and not rt.wager then rt.wager = wager end
    local entry = { who = roller, val = val, cap = prevCap, at = t, isMe = false }
    pushHistory(rt, entry)
    rt.cap = val
    rt.updatedAt = t
    rt.state = (val == 1) and "ended" or "active"
    DR.notify("peer_roll", {
      remote = rt,
      roller = roller,
      opponent = rt.opponent or opp,
      val = val,
      cap = prevCap,
      wager = rt.wager or wager,
      isLoss = (val == 1),
      dist = type(dist) == "string" and dist or nil,
    })
    return true
  end

  if kind == "RESET" then
    local who = DR.short(parts[2]) or from
    DR.remoteTable = nil
    DR.notify("peer_reset", { who = who })
    return true
  end

  return false
end

pcall(DR.registerPrefix)

-- ------------------------------------------------------- 10-tier wager pots --

local function parseWagerCopper(wagerStr)
  if isSecret(wagerStr) or type(wagerStr) ~= "string" then return 0 end
  local s = strlower(wagerStr):gsub("^%s+", ""):gsub("%s+$", "")
  if s == "" or s == "open" or s == "ask" or s == "friendly" or s == "none" then return 0 end
  local total = 0
  local matched = false
  for numPart, unit in s:gmatch("(%d+%.?%d*)%s*(%a+)") do
    local val = tonumber(numPart)
    if val and val > 0 then
      if unit == "g" or unit == "gold" then
        total = total + floor(val * 10000 + 0.5)
        matched = true
      elseif unit == "s" or unit == "silver" then
        total = total + floor(val * 100 + 0.5)
        matched = true
      elseif unit == "c" or unit == "copper" then
        total = total + floor(val + 0.5)
        matched = true
      end
    end
  end
  if matched then return max(0, total) end
  local bare = s:match("^(%d+%.?%d*)$")
  if bare then
    local val = tonumber(bare)
    if val and val > 0 then
      return floor(val * 10000 + 0.5)
    end
  end
  return 0
end

-- Classifies any wager string into one of 11 visual pot tiers (none + 10 coin-stack tiers).
-- Returns tierKey, info = { key, tex, path, label, copper, tier }.
function DR.wagerTier(wagerStr)
  local copper = parseWagerCopper(wagerStr)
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
    label = chosen.label,
    copper = copper,
    tier = chosen.tier,
  }
  return chosen.key, info
end

-- ------------------------------------------------------------ argument parser --

-- Parses /rp gamble <rest> into { cmd = "ui"|"reset"|"status"|"play", wagerText, startMax, explicit }.
function DR.parseArgs(rest)
  if isSecret(rest) or type(rest) ~= "string" then
    return { cmd = "play", wagerText = DR.DEFAULT_WAGER, startMax = DR.DEFAULT_CAP, explicit = false }
  end
  local trimmed = rest:gsub("^%s+", ""):gsub("%s+$", "")
  if trimmed == "" then
    return { cmd = "play", wagerText = DR.DEFAULT_WAGER, startMax = DR.DEFAULT_CAP, explicit = false }
  end
  local first = strlower(trimmed:match("^(%S+)") or "")
  if first == "ui" or first == "table" or first == "open" then
    return { cmd = "ui" }
  end
  if first == "reset" or first == "cancel" or first == "stop" then
    return { cmd = "reset" }
  end
  if first == "status" then
    return { cmd = "status" }
  end
  local goldStr = first:match("^(%d+)g$")
  if goldStr then
    local n = floor(tonumber(goldStr) or 0)
    if n < 1 then n = 1 end
    return { cmd = "play", wagerText = n .. "g", startMax = clamp(n * 10, 10, 10000), explicit = true }
  end
  local silverStr = first:match("^(%d+)s$")
  if silverStr then
    local n = floor(tonumber(silverStr) or 0)
    if n < 1 then n = 1 end
    return { cmd = "play", wagerText = n .. "s", startMax = clamp(n * 10, 10, 1000), explicit = true }
  end
  local copperStr = first:match("^(%d+)c$")
  if copperStr then
    local n = floor(tonumber(copperStr) or 0)
    if n < 1 then n = 1 end
    return { cmd = "play", wagerText = n .. "c", startMax = DR.DEFAULT_CAP, explicit = true }
  end
  local numStr = first:match("^(%d+)$")
  if numStr then
    local m = floor(tonumber(numStr) or DR.DEFAULT_CAP)
    return { cmd = "play", wagerText = nil, startMax = clamp(m, 2, 100000), explicit = true }
  end
  return { cmd = "play", wagerText = DR.DEFAULT_WAGER, startMax = DR.DEFAULT_CAP, explicit = false }
end

-- ------------------------------------------------------------ state machine --

function DR.reset(opts)
  local had = DR.game ~= nil
  DR.game = nil
  if type(opts) == "table" and opts.clearRemote then
    DR.remoteTable = nil
  end
  if had and type(opts) == "table" and opts.broadcast then
    DR.broadcastReset(opts.now)
  end
  DR.notify("reset", { had = had })
  return true
end

local function expireIfStale(now)
  local g = DR.game
  if type(g) ~= "table" then
    DR.game = nil
    return nil
  end
  local t = (not isSecret(now) and tonumber(now)) or safeTime()
  local last = tonumber(g.updatedAt) or tonumber(g.startedAt) or 0
  if (t - last) > DR.TIMEOUT then
    DR.game = nil
    DR.notify("expired", {})
    return nil
  end
  return g
end

-- Starts a fresh Deathroll match (targeted when opts.opponent is given, open-table otherwise).
function DR.start(opts, now)
  opts = type(opts) == "table" and opts or {}
  local t = (not isSecret(now) and tonumber(now)) or safeTime()
  local opp = DR.short(opts.opponent)
  local rawMax = tonumber(opts.startMax)
  local startMax = rawMax and max(2, floor(rawMax)) or DR.DEFAULT_CAP
  local wager = nil
  if type(opts.wager) == "string" and opts.wager ~= "" then
    wager = opts.wager
  elseif type(opts.wagerText) == "string" and opts.wagerText ~= "" then
    wager = opts.wagerText
  end
  local openWager = (wager == nil) and (opts.openWager and true or false)
  DR.game = {
    state = "opening",
    opponent = opp,
    openTable = (opp == nil),
    wager = wager,
    openWager = openWager,
    offerOnly = opts.offerOnly and true or false,
    startMax = startMax,
    cap = startMax,
    turn = "me",
    startedAt = t,
    updatedAt = t,
    rolls = 0,
    opponentAccepted = false,
    history = {},
    lastRoll = nil,
  }
  DR.lastMatch = {
    opponent = opp,
    wager = wager,
    openWager = openWager,
    startMax = startMax,
  }
  DR.notify("start", { game = DR.game })
  return DR.game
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

-- Secret-safe CHAT_MSG_SYSTEM roll listener. Updates state and returns a crisp local prompt string or nil.
-- Strictly zero SendChatMessage and zero RandomRoll calls.
function DR.onSystemRoll(text, myName, now)
  if isSecret(text) or isSecret(myName) or isSecret(now) then return nil end
  if type(text) ~= "string" or text == "" then return nil end
  local t = tonumber(now) or safeTime()
  local g = expireIfStale(t)
  if not g then return nil end
  if g.state == "won" or g.state == "lost" then return nil end

  local rawName, valStr, minStr, maxStr = text:match("^(.-) rolls (%d+) %((%d+)%-(%d+)%)$")
  if not rawName then return nil end
  local roller = DR.short(rawName)
  local val, minV, maxV = tonumber(valStr), tonumber(minStr), tonumber(maxStr)
  if not (roller and val and minV and maxV) then return nil end
  if minV ~= 1 or maxV ~= g.cap or val < 1 or val > maxV then return nil end

  local me = DR.short(type(myName) == "string" and myName ~= "" and myName or safeMyName())
  local rollerLow = strlower(roller)
  local isMe = (me ~= nil and rollerLow == strlower(me))

  local function recordRoll(entry, isAccept)
    pushHistory(g, entry)
    if g.opponent and type(DR.lastMatch) == "table" then
      DR.lastMatch.opponent = g.opponent
    end
    if isMe then
      DR.broadcastRoll(roller, g.opponent, val, maxV, g.wager, t)
    end
    DR.notify("roll", {
      game = g,
      roll = entry,
      isBust = (val == 1),
      isLoss = (val == 1 and isMe),
      isWin = (val == 1 and not isMe),
      isMe = isMe,
      isAccept = isAccept and true or false,
    })
  end

  if g.state == "opening" then
    if isMe then
      g.rolls = g.rolls + 1
      g.updatedAt = t
      g.cap = val
      local entry = { who = roller, val = val, cap = maxV, at = t, isMe = true }
      if val == 1 then
        g.state = "lost"
        g.turn = nil
        recordRoll(entry, false)
        if g.opponent then
          return "[Deathroll] You rolled 1 (1-" .. maxV .. ") and lost to " .. g.opponent .. "! Press /rp gamble to pay up!"
        end
        return "[Deathroll] You rolled 1 (1-" .. maxV .. ") on the opening roll! Press /rp gamble to react!"
      end
      g.state = "active"
      g.turn = "them"
      recordRoll(entry, false)
      if g.opponent then
        return "[Deathroll] You rolled " .. val .. " (1-" .. maxV .. "). Waiting on " .. g.opponent .. " to /roll " .. val .. "."
      end
      return "[Deathroll] You rolled " .. val .. " (1-" .. maxV .. "). Open table! Waiting on a challenger to /roll " .. val .. "."
    end
    -- Someone else rolled 1-startMax right after our offer before our own opening roll landed.
    if g.openTable then
      g.opponent = roller
      g.openTable = false
    elseif not (g.opponent and strlower(g.opponent) == rollerLow) then
      return nil
    end
    local isAccept = not g.opponentAccepted
    g.opponentAccepted = true
    g.rolls = g.rolls + 1
    g.updatedAt = t
    g.cap = val
    local entry = { who = roller, val = val, cap = maxV, at = t, isMe = false }
    if val == 1 then
      g.state = "won"
      g.turn = nil
      recordRoll(entry, isAccept)
      return "[Deathroll] " .. roller .. " rolled 1 (1-" .. maxV .. ")! You WIN! Press /rp gamble to celebrate!"
    end
    g.state = "active"
    g.turn = "me"
    recordRoll(entry, isAccept)
    return "[Deathroll] " .. roller .. " rolled " .. val .. " (1-" .. maxV .. ")! Press /rp gamble to roll 1-" .. val .. "!"
  end

  if g.state == "active" then
    if g.turn == "me" then
      if not isMe then return nil end
      g.rolls = g.rolls + 1
      g.updatedAt = t
      g.cap = val
      local entry = { who = roller, val = val, cap = maxV, at = t, isMe = true }
      if val == 1 then
        g.state = "lost"
        g.turn = nil
        recordRoll(entry, false)
        return "[Deathroll] You rolled 1 (1-" .. maxV .. ")! " .. (g.opponent or "Your challenger") .. " wins! Press /rp gamble to pay up!"
      end
      g.turn = "them"
      recordRoll(entry, false)
      return "[Deathroll] You rolled " .. val .. " (1-" .. maxV .. "). Waiting on " .. (g.opponent or "a challenger") .. " to /roll " .. val .. "."
    end
    if g.turn == "them" then
      if isMe then return nil end
      if g.openTable then
        g.opponent = roller
        g.openTable = false
      elseif not (g.opponent and strlower(g.opponent) == rollerLow) then
        return nil
      end
      local isAccept = not g.opponentAccepted
      g.opponentAccepted = true
      g.rolls = g.rolls + 1
      g.updatedAt = t
      g.cap = val
      local entry = { who = roller, val = val, cap = maxV, at = t, isMe = false }
      if val == 1 then
        g.state = "won"
        g.turn = nil
        recordRoll(entry, isAccept)
        return "[Deathroll] " .. roller .. " rolled 1 (1-" .. maxV .. ")! You WIN! Press /rp gamble to celebrate!"
      end
      g.turn = "me"
      recordRoll(entry, isAccept)
      return "[Deathroll] " .. roller .. " rolled " .. val .. " (1-" .. maxV .. ")! Press /rp gamble to roll 1-" .. val .. "!"
    end
  end

  return nil
end

-- Returns the next action ("offer"|"roll"|"nudge"|"win"|"lose") and poolKey for a /rp gamble press.
function DR.action(now)
  local g = expireIfStale(now)
  if not g then return "offer", nil end
  if g.state == "opening" or (g.state == "active" and g.turn == "me") then
    local poolKey = "roll_normal"
    if g.cap == 2 then
      poolKey = "roll_coinflip"
    elseif g.cap <= 10 then
      poolKey = "roll_tense"
    end
    return "roll", poolKey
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

-- Crisp local status line for /rp gamble status (zero chat sends).
function DR.statusText(now)
  local g = expireIfStale(now)
  if not g then
    return "[Deathroll] No active game. Use /rp gamble [wager] to start one (default 10g, 1-" .. tostring(DR.DEFAULT_CAP) .. ")."
  end
  local opp = g.opponent or "open table"
  local stakes = g.wager or (g.openWager and "open wager" or "friendly stakes")
  if g.state == "won" then
    return "[Deathroll] Won vs " .. opp .. " (" .. stakes .. ", " .. g.rolls .. " rolls). Press /rp gamble to celebrate!"
  end
  if g.state == "lost" then
    return "[Deathroll] Lost vs " .. opp .. " (" .. stakes .. ", " .. g.rolls .. " rolls). Press /rp gamble to pay up!"
  end
  local whoTurn = (g.state == "opening" or g.turn == "me") and "your turn" or ("waiting on " .. opp)
  return "[Deathroll] Active vs " .. opp .. " (" .. stakes .. ", cap 1-" .. g.cap .. ", " .. whoTurn .. ", " .. g.rolls .. " rolls)."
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
  local byVoice = DR.POOLS[poolKey]
  if type(byVoice) ~= "table" then return {} end
  local w, voiceKey, R, V = resolveVoiceAndWho(who, byVoice)
  local list = byVoice[voiceKey] or byVoice[V and V.DEFAULT or "jovial"]
  if type(list) ~= "table" then return {} end

  local g = type(ctx) == "table" and ctx or (type(DR.game) == "table" and DR.game or {})
  local opp = (type(g.opponent) == "string" and g.opponent ~= "") and g.opponent or "challenger"
  local capVal = tonumber(g.cap) or tonumber(g.startMax) or DR.DEFAULT_MAX
  local capStr = tostring(floor(capVal))
  local wagerStr = (type(g.wager) == "string" and g.wager ~= "") and g.wager or "friendly stakes"
  local rulesStr = (type(g.rules) == "string" and g.rules ~= "") and g.rules
    or ("Roll 1-" .. capStr .. ", match the last roll, first to 1 loses!")
  local map = {
    opponent = opp,
    cap = capStr,
    wager = wagerStr,
    rules = rulesStr,
  }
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
  local lines = DR.linesFor(who, poolKey, ctx)
  if #lines == 0 then return nil, lines end
  local candidates = lines
  if type(opts) == "table" and opts.preferEmote then
    local emotes = {}
    for _, l in ipairs(lines) do
      if l.kind == "emote" then emotes[#emotes + 1] = l end
    end
    if #emotes > 0 then candidates = emotes end
  end
  local byVoice = DR.POOLS[poolKey]
  local w, _, R = resolveVoiceAndWho(who, byVoice)
  if R and type(R.next) == "function" and type(db) == "table" then
    local bagKey = "@deathroll:" .. tostring(poolKey)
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

return DR
