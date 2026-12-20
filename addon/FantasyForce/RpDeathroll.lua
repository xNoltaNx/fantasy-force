-- FantasyForce Interactive Deathroll Gambling RP (RpDeathroll.lua):
-- Context-driven single-button Deathroll (/rp gamble, /rp deathroll, /rp dr, /rp bet)
-- with targeted or open-table offers, secret-safe CHAT_MSG_SYSTEM roll tracking,
-- stakes-aware 7-voice roll lines (normal / tense / coinflip), playful opponent nudges,
-- victory & pay-up reactions, and 180-second inactivity auto-expiry.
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
DR.DEFAULT_MAX = 100
DR.LIMIT = 253
DR.POOL_KEYS = { "offer_target", "offer_open", "roll_normal", "roll_tense", "roll_coinflip", "nudge", "win", "lose" }
DR.game = DR.game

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

-- ------------------------------------------------------------ argument parser --

-- Parses /rp gamble <rest> into { cmd = "reset"|"status"|"play", wagerText, startMax, explicit }.
function DR.parseArgs(rest)
  if isSecret(rest) or type(rest) ~= "string" then
    return { cmd = "play", wagerText = DR.DEFAULT_WAGER, startMax = DR.DEFAULT_MAX, explicit = false }
  end
  local trimmed = rest:gsub("^%s+", ""):gsub("%s+$", "")
  if trimmed == "" then
    return { cmd = "play", wagerText = DR.DEFAULT_WAGER, startMax = DR.DEFAULT_MAX, explicit = false }
  end
  local first = strlower(trimmed:match("^(%S+)") or "")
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
  local numStr = first:match("^(%d+)$")
  if numStr then
    local m = floor(tonumber(numStr) or DR.DEFAULT_MAX)
    return { cmd = "play", wagerText = nil, startMax = clamp(m, 2, 100000), explicit = true }
  end
  return { cmd = "play", wagerText = DR.DEFAULT_WAGER, startMax = DR.DEFAULT_MAX, explicit = false }
end

-- ------------------------------------------------------------ state machine --

function DR.reset()
  DR.game = nil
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
  local startMax = rawMax and max(2, floor(rawMax)) or DR.DEFAULT_MAX
  local wager = nil
  if type(opts.wager) == "string" and opts.wager ~= "" then
    wager = opts.wager
  elseif type(opts.wagerText) == "string" and opts.wagerText ~= "" then
    wager = opts.wagerText
  end
  DR.game = {
    state = "opening",
    opponent = opp,
    openTable = (opp == nil),
    wager = wager,
    startMax = startMax,
    cap = startMax,
    turn = "me",
    startedAt = t,
    updatedAt = t,
    rolls = 0,
  }
  return DR.game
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

  if g.state == "opening" then
    if isMe then
      g.rolls = g.rolls + 1
      g.updatedAt = t
      g.cap = val
      if val == 1 then
        g.state = "lost"
        g.turn = nil
        if g.opponent then
          return "[Deathroll] You rolled 1 (1-" .. maxV .. ") and lost to " .. g.opponent .. "! Press /rp gamble to pay up!"
        end
        return "[Deathroll] You rolled 1 (1-" .. maxV .. ") on the opening roll! Press /rp gamble to react!"
      end
      g.state = "active"
      g.turn = "them"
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
    g.rolls = g.rolls + 1
    g.updatedAt = t
    g.cap = val
    if val == 1 then
      g.state = "won"
      g.turn = nil
      return "[Deathroll] " .. roller .. " rolled 1 (1-" .. maxV .. ")! You WIN! Press /rp gamble to celebrate!"
    end
    g.state = "active"
    g.turn = "me"
    return "[Deathroll] " .. roller .. " rolled " .. val .. " (1-" .. maxV .. ")! Press /rp gamble to roll 1-" .. val .. "!"
  end

  if g.state == "active" then
    if g.turn == "me" then
      if not isMe then return nil end
      g.rolls = g.rolls + 1
      g.updatedAt = t
      g.cap = val
      if val == 1 then
        g.state = "lost"
        g.turn = nil
        return "[Deathroll] You rolled 1 (1-" .. maxV .. ")! " .. (g.opponent or "Your challenger") .. " wins! Press /rp gamble to pay up!"
      end
      g.turn = "them"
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
      g.rolls = g.rolls + 1
      g.updatedAt = t
      g.cap = val
      if val == 1 then
        g.state = "won"
        g.turn = nil
        return "[Deathroll] " .. roller .. " rolled 1 (1-" .. maxV .. ")! You WIN! Press /rp gamble to celebrate!"
      end
      g.turn = "me"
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
    return "[Deathroll] No active game. Use /rp gamble [wager] to start one (default 10g, 1-100)."
  end
  local opp = g.opponent or "open table"
  local stakes = g.wager or "friendly stakes"
  if g.state == "won" then
    return "[Deathroll] Won vs " .. opp .. " (" .. stakes .. ", " .. g.rolls .. " rolls). Press /rp gamble to celebrate!"
  end
  if g.state == "lost" then
    return "[Deathroll] Lost vs " .. opp .. " (" .. stakes .. ", " .. g.rolls .. " rolls). Press /rp gamble to pay up!"
  end
  local whoTurn = (g.state == "opening" or g.turn == "me") and "your turn" or ("waiting on " .. opp)
  return "[Deathroll] Active vs " .. opp .. " (" .. stakes .. ", cap 1-" .. g.cap .. ", " .. whoTurn .. ", " .. g.rolls .. " rolls)."
end

-- ------------------------------------------------------------ 7-voice pools --
-- 8 pools x 7 voices x 2 lines = 112 unique hand-crafted lines.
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

-- Renders all lines in poolKey for who & ctx.
-- CRITICAL: runs V.make BEFORE raw substitution of {opponent}, {cap}, {wager}, {rules}
-- so player names, numbers, wagers, and rules are NEVER mangled by race accents!
function DR.linesFor(who, poolKey, ctx)
  local byVoice = DR.POOLS[poolKey]
  if type(byVoice) ~= "table" then return {} end
  local R = type(ns) == "table" and ns.RpLines or nil
  local V = type(ns) == "table" and ns.RpVoices or nil
  local w = (R and R.who and R.who(who)) or (type(who) == "table" and who) or { voice = "jovial", race = "plain", strength = "light" }
  local list = byVoice[w.voice] or byVoice[V and V.DEFAULT or "jovial"]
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
  local R = type(ns) == "table" and ns.RpLines or nil
  local w = (R and R.who and R.who(who)) or (type(who) == "table" and who) or { voice = "jovial" }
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
