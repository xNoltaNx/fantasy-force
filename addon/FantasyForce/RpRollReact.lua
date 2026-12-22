-- FantasyForce Recent Roll-Off Commentary (RpRollReact.lua):
-- Tracks recent /roll (CHAT_MSG_SYSTEM) and dungeon Need/Greed loot rolls (CHAT_MSG_LOOT)
-- in a rolling 30-second window, classifies dramatic roll-offs (tie, close, clutch, contrast,
-- win, self_win, tragic), and speaks 13-voice hand-crafted commentary on untargeted Grats,
-- untargeted Laugh / Comfort, or /rp roll (/rp rolls, /rp dice).
--
-- Plain Lua 5.1 with zero Blizzard frame/global mutations and zero auto-chat.
-- Race accenting runs BEFORE player-name, roll-number, and clickable item-hyperlink
-- substitution so names and |c...|Hitem:...|h[...]|h|r links are never mangled.

local _, ns = ...
local RR = (type(ns) == "table" and ns.RpRollReact) or {}
if type(ns) == "table" then ns.RpRollReact = RR end

local type, ipairs, pairs, tostring, tonumber, pcall = type, ipairs, pairs, tostring, tonumber, pcall
local strlower, strupper = string.lower, string.upper
local tsort, tremove = table.sort, table.remove

RR.WINDOW = 30
RR.BATCH_GAP = 12
RR.KEEP = 40
RR.LIMIT = 253

RR.OUTCOMES = { "tie", "close", "clutch", "contrast", "win", "self_win", "tragic" }
RR.GRATS_OUTCOMES = { tie = true, close = true, clutch = true, contrast = true, win = true, self_win = true }
RR.LAUGH_OUTCOMES = { tragic = true, contrast = true, close = true }
RR.COMFORT_OUTCOMES = { tragic = true, contrast = true, close = true }
RR.EVENTS = { "CHAT_MSG_SYSTEM", "CHAT_MSG_LOOT" }

RR.rolls = RR.rolls or {}
RR.consumedAt = RR.consumedAt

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

-- ------------------------------------------------------------ name & parsing --

-- First word of a player name, realm suffix and trailing punctuation stripped. Nil when empty or secret.
function RR.short(name)
  if isSecret(name) or type(name) ~= "string" then return nil end
  local s = name:gsub("^%s+", ""):gsub("%s+$", "")
  s = s:gsub("[%.!,;:%?]+$", "")
  s = s:gsub("%-.*$", "")
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  local first = s:match("^(%S+)")
  if not first or first == "" then return nil end
  return first
end

-- Plain "[Item Name]" extracted from a WoW colored item hyperlink (used when full link exceeds 253B).
function RR.plainItem(link)
  if isSecret(link) or type(link) ~= "string" then return "" end
  local bracketed = link:match("|h(%[.-%])|h")
  if bracketed and bracketed ~= "" then return bracketed end
  local stripped = link:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%s+", ""):gsub("%s+$", "")
  if stripped == "" then return "" end
  if stripped:sub(1, 1) == "[" and stripped:sub(-1) == "]" then return stripped end
  return "[" .. stripped .. "]"
end

-- Parses WoW's CHAT_MSG_SYSTEM /roll output: "<Name> rolls <N> (<min>-<max>)".
function RR.parseSystem(text)
  if isSecret(text) or type(text) ~= "string" or text == "" then return nil end
  local rawName, valStr, minStr, maxStr = text:match("^(.-) rolls (%d+) %((%d+)%-(%d+)%)$")
  if not rawName then return nil end
  local who = RR.short(rawName)
  local val, minV, maxV = tonumber(valStr), tonumber(minStr), tonumber(maxStr)
  if not (who and val and minV and maxV) or minV > maxV then return nil end
  return { name = who, value = val, min = minV, max = maxV, itemLink = nil, kind = "roll" }
end

-- Parses WoW's CHAT_MSG_LOOT Need/Greed group-loot roll lines, capturing the clickable itemLink.
function RR.parseLoot(text)
  if isSecret(text) or type(text) ~= "string" or text == "" then return nil end
  local valStr, link, rawName, kind
  valStr, link, rawName = text:match("Need Roll %- (%d+) for (|c%x+|Hitem:.-|h%[.-%]|h|r) by ([^%s]+)")
  if valStr then
    kind = "need"
  else
    valStr, link, rawName = text:match("Greed Roll %- (%d+) for (|c%x+|Hitem:.-|h%[.-%]|h|r) by ([^%s]+)")
    if valStr then
      kind = "greed"
    else
      rawName, valStr, link = text:match("^(.-) rolls Need: (%d+) for (|c%x+|Hitem:.-|h%[.-%]|h|r)")
      if rawName then
        kind = "need"
      else
        rawName, valStr, link = text:match("^(.-) rolls Greed: (%d+) for (|c%x+|Hitem:.-|h%[.-%]|h|r)")
        if rawName then kind = "greed" end
      end
    end
  end
  if not kind then return nil end
  local who = RR.short(rawName)
  local val = tonumber(valStr)
  if not (who and val and type(link) == "string" and link ~= "") then return nil end
  return { name = who, value = val, min = 1, max = 100, itemLink = link, kind = kind }
end

-- ------------------------------------------------------------ roll tracking --

function RR.clear()
  RR.rolls = {}
  RR.consumedAt = nil
end

function RR.consume(now)
  local t = (not isSecret(now) and tonumber(now)) or safeTime()
  RR.consumedAt = t
  RR.rolls = {}
end

local function pruneOld(now)
  for i = #RR.rolls, 1, -1 do
    if (now - RR.rolls[i].at) > RR.WINDOW then
      tremove(RR.rolls, i)
    end
  end
end

-- Records a roll into the active batch. Dedupes rapid re-rolls by keeping the player's first roll
-- unless a new batch starts after >12s gap (RR.BATCH_GAP), a different loot itemLink appears, or RR.consume().
function RR.record(name, value, minV, maxV, at, itemLink, kind)
  if isSecret(name) or isSecret(value) or isSecret(minV) or isSecret(maxV) or isSecret(at) or isSecret(itemLink) then
    return false
  end
  local who = RR.short(name)
  local val = tonumber(value)
  if not (who and val) then return false end
  local lo = tonumber(minV) or 1
  local hi = tonumber(maxV) or 100
  -- H6: Ignore non-standard 1-100 rolls (e.g. Deathroll 1-500, 1-210, 1-12, 1-5) so Deathroll never pollutes RollReact.
  if lo ~= 1 or hi ~= 100 then return false end
  local t = tonumber(at) or safeTime()
  local link = (type(itemLink) == "string" and itemLink ~= "") and itemLink or nil

  pruneOld(t)
  if #RR.rolls > 0 then
    local last = RR.rolls[#RR.rolls]
    if (t - last.at) > RR.BATCH_GAP then
      RR.rolls = {}
    elseif link and last.itemLink and link ~= last.itemLink then
      RR.rolls = {}
    end
  end

  local whoLow = strlower(who)
  for _, r in ipairs(RR.rolls) do
    if strlower(r.name) == whoLow then
      return false
    end
  end

  RR.rolls[#RR.rolls + 1] = {
    name = who,
    value = val,
    min = lo,
    max = hi,
    at = t,
    itemLink = link,
    kind = kind or "roll",
  }
  while #RR.rolls > RR.KEEP do tremove(RR.rolls, 1) end
  return true
end

-- L-5: whether a deathroll is still being played (so its /roll lines belong to it, not to roll reactions): your own
-- game opening or in play, or a table offered or in play and fresh. A game won or lost, or a stale table, holds no
-- rolls, so a normal /roll 1-100 after it reacts again. Reads RpDeathroll's state only (never writes it).
RR.DEATHROLL_LIVE_GAME = { opening = true, active = true }
RR.DEATHROLL_LIVE_TABLE = { offer = true, active = true }
function RR.deathrollLive(DR, now)
  if type(DR) ~= "table" then return false end
  local g = DR.game
  if type(g) == "table" and not isSecret(g.state) and RR.DEATHROLL_LIVE_GAME[g.state] then return true end
  local rt = DR.remoteTable
  if type(rt) == "table" and not isSecret(rt.state) and RR.DEATHROLL_LIVE_TABLE[rt.state] then
    local t = (not isSecret(now) and tonumber(now)) or safeTime()
    local upd = tonumber(rt.updatedAt)
    local limit = tonumber(DR.TIMEOUT) or 180
    if not upd or (t - upd) <= limit then return true end
  end
  return false
end

-- Secret-safe chat event handler for CHAT_MSG_SYSTEM and CHAT_MSG_LOOT. Never auto-sends chat.
function RR.event(event, text, author, now)
  if isSecret(event) or isSecret(text) or isSecret(author) then return false end
  if type(event) ~= "string" or type(text) ~= "string" then return false end
  local parsed
  if event == "CHAT_MSG_SYSTEM" then
    parsed = RR.parseSystem(text)
  elseif event == "CHAT_MSG_LOOT" then
    parsed = RR.parseLoot(text)
  else
    return false
  end
  if not parsed then return false end
  local t = (not isSecret(now) and tonumber(now)) or safeTime()
  return RR.record(parsed.name, parsed.value, parsed.min, parsed.max, t, parsed.itemLink, parsed.kind)
end

-- ------------------------------------------------------------ analyzer --

-- Analyzes active unconsumed rolls within RR.WINDOW of now.
-- Returns { outcome, count, top1, top2, lowest, itemLink, selfWon, hasTragic, selfTragic, rolls } or nil.
function RR.analyze(now, myName)
  local t = (not isSecret(now) and tonumber(now)) or safeTime()
  pruneOld(t)
  if #RR.rolls == 0 then return nil end

  local sorted = {}
  for i, r in ipairs(RR.rolls) do
    sorted[i] = {
      name = r.name,
      value = r.value,
      min = r.min,
      max = r.max,
      at = r.at,
      itemLink = r.itemLink,
      kind = r.kind,
      _ord = i,
    }
  end
  tsort(sorted, function(a, b)
    if a.value ~= b.value then return a.value > b.value end
    if a.at ~= b.at then return a.at < b.at end
    return a._ord < b._ord
  end)

  local count = #sorted
  local top1 = sorted[1]
  local top2 = sorted[2]
  local lowest = sorted[count]

  local itemLink = top1.itemLink
  if not itemLink then
    for _, r in ipairs(sorted) do
      if r.itemLink then itemLink = r.itemLink break end
    end
  end

  local rawMe = (not isSecret(myName) and type(myName) == "string" and myName ~= "") and myName or safeMyName()
  local meShort = rawMe and RR.short(rawMe) or nil
  local meLow = meShort and strlower(meShort) or nil

  local topIs100 = (top1.min == 1 and top1.max == 100)
  local lowIs100 = (lowest.min == 1 and lowest.max == 100)
  local selfWon = (meLow ~= nil and strlower(top1.name) == meLow)
  local hasTragic = lowIs100 and lowest.value <= 5
  local selfTragic = hasTragic and (meLow ~= nil and strlower(lowest.name) == meLow)

  local outcome
  if count >= 2 and top1.value == top2.value then
    outcome = "tie"
  elseif selfWon and (count >= 2 or (topIs100 and top1.value >= 98)) then
    outcome = "self_win"
  elseif count >= 2 and (top1.value - top2.value) <= 5 then
    outcome = "close"
  elseif topIs100 and top1.value >= 98 then
    outcome = "clutch"
  elseif count >= 2 and hasTragic and strlower(lowest.name) ~= strlower(top1.name) then
    outcome = "contrast"
  elseif count >= 2 then
    outcome = "win"
  elseif hasTragic then
    outcome = "tragic"
  else
    return nil
  end

  return {
    outcome = outcome,
    count = count,
    top1 = top1,
    top2 = top2,
    lowest = lowest,
    itemLink = itemLink,
    selfWon = selfWon,
    hasTragic = hasTragic,
    selfTragic = selfTragic,
    rolls = sorted,
  }
end

-- ----------------------------------------------------------- 13-voice lines --
-- Pure 7-bit ASCII, gender-neutral, valid R.ANIMS tokens only.
-- Every combo emote puts essential roll tokens in the quoted speech so /say bubbles carry full detail,
-- while Alt-click (action-only) also reads cleanly.

RR.LINES = {
  honorable = {
    tie = {
      { "say", "An exact tie at {high} between {winner} and {runner}! Let the dice decide it cleanly.", "NOD" },
      { "say", "Fortune splits even on {high} for {winner} and {runner}. Roll again with honor!", "SALUTE" },
      { "emote", "raises a gloved hand for {winner} and {runner}. \"Matched at {high}! A fair roll-off settles this.\"", "APPLAUD" },
    },
    close = {
      { "say", "What a contest! {winner} takes it by a hair with {high} over {runner}'s {second}.", "APPLAUD" },
      { "say", "Well contested by both, yet {winner} edges out {runner}, {high} to {second}.", "SALUTE" },
      { "emote", "salutes {winner} and {runner} alike. \"A close call! {winner} claims it at {high} to {runner}'s {second}.\"", "CONGRATULATE" },
      { "say", "A razor-thin contest for {item}! {winner} claims it at {high} over {runner}'s {second}.", "CONGRATULATE" },
      { "emote", "bows respectfully to {winner} and {runner}. \"{winner} earns {item} at {high} over {runner}'s {second}.\"", "BOW" },
    },
    clutch = {
      { "say", "A commanding {high} from {winner}! Fortune salutes true resolve.", "SALUTE" },
      { "say", "Well struck, {winner}! Few can answer a roll of {high}.", "CONGRATULATE" },
      { "emote", "strikes a fist to the chest for {winner}. \"A noble {high} from {winner}! Well earned.\"", "APPLAUD" },
      { "say", "A peerless {high} from {winner} to claim {item}! Bear it with honor.", "CONGRATULATE" },
      { "emote", "salutes {winner} briskly. \"With a {high}, {winner} claims {item} beyond all doubt!\"", "SALUTE" },
    },
    contrast = {
      { "say", "{winner} stands tall with {high}, while fortune tests {loser} with a humble {low}.", "NOD" },
      { "say", "Honor to {winner} on {high}, and steadiness to {loser} after rolling {low}.", "SALUTE" },
      { "emote", "offers {loser} a steadying nod. \"{winner} takes it at {high}, {loser}, though your {low} will be redeemed.\"", "APPLAUD" },
    },
    win = {
      { "say", "Fairly won, {winner}! A clean {high} settles the matter.", "CONGRATULATE" },
      { "say", "My congratulations to {winner} on a decisive {high}.", "SALUTE" },
      { "emote", "applauds {winner} warmly. \"Well won, {winner}, with a solid {high}!\"", "APPLAUD" },
      { "say", "May {item} serve you well, {winner}! Cleanly won with a {high}.", "CONGRATULATE" },
      { "emote", "gives {winner} an approving salute. \"{winner} claims {item} fairly with a {high}.\"", "SALUTE" },
    },
    self_win = {
      { "say", "A {high} in my favor! My thanks to everyone who rolled fairly.", "BOW" },
      { "say", "Fortune smiles on me with a {high}. I shall put it to worthy use.", "SALUTE" },
      { "emote", "inclines the head humbly. \"A {high}! My gratitude for a fair contest, {pal}.\"", "THANK" },
      { "say", "I accept {item} with gratitude on a {high}. It will serve our cause well.", "BOW" },
      { "emote", "bows with quiet pride. \"Fortune grants me {item} with a {high}. My thanks to all.\"", "THANK" },
    },
    tragic = {
      { "say", "A {low} for {loser}! Keep your chin up, fortune turns swift on the next drop.", "NOD" },
      { "say", "Hold steady, {loser}. Even a hero rolls {low} before triumph comes.", "SALUTE" },
      { "emote", "offers {loser} a reassuring salute. \"A harsh {low}, {loser}, yet better rolls await you.\"", "BOW" },
    },
  },

  boisterous = {
    tie = {
      { "say", "HA! Dead tie at {high} between {winner} and {runner}! Throw them again!", "ROAR" },
      { "say", "Both {winner} and {runner} slammed a {high}! Roll-off time, let us hear the thunder!", "CHEER" },
      { "emote", "slams a fist down grinning at {winner} and {runner}. \"Tied at {high}! Roll it off, {winner} and {runner}!\"", "LAUGH" },
    },
    close = {
      { "say", "WHOA! What a finish! {winner} steals it with {high} over {runner}'s {second}!", "CHEER" },
      { "say", "By the edge of a blade! {winner} beats {runner}, {high} to {second}!", "ROAR" },
      { "emote", "bellows with excitement at {winner} and {runner}. \"{winner} takes the photo finish at {high} over {runner}'s {second}!\"", "APPLAUD" },
      { "say", "What a brawl for {item}! {winner} snatches it at {high} over {runner}'s {second}!", "CHEER" },
      { "emote", "roars with glee over the roll for {winner} and {runner}. \"{winner} nabs {item} at {high} to {runner}'s {second}!\"", "ROAR" },
    },
    clutch = {
      { "say", "BOOM! {winner} drops a monstrous {high}! Pack it up, folks!", "ROAR" },
      { "say", "A {high} from {winner}?! That is how you crush a roll!", "CHEER" },
      { "emote", "lets out a booming cheer for {winner}. \"WHAT A ROLL! {winner} slams down a {high}!\"", "FLEX" },
      { "say", "HAHA! {winner} blasts a {high} to claim {item}! Absolute legend!", "CHEER" },
      { "emote", "pumps both fists for {winner}. \"{winner} takes {item} with a colossal {high}!\"", "ROAR" },
    },
    contrast = {
      { "say", "HAHA! {winner} roars in with {high} while {loser} trips over a {low}!", "LAUGH" },
      { "say", "Big cheers for {winner}'s {high}, and pour a stout ale for {loser}'s {low}!", "CHEER" },
      { "emote", "roars with laughter, clapping {loser} on the back. \"{winner} hits {high} and {loser} rolls {low}! Classic!\"", "LAUGH" },
    },
    win = {
      { "say", "GRATS {winner}! A hearty {high} brings home the glory!", "CHEER" },
      { "say", "Raise a mug for {winner}! That {high} takes the prize!", "CONGRATULATE" },
      { "emote", "cheers loudly for {winner}. \"Big grats to {winner} on that {high}!\"", "APPLAUD" },
      { "say", "GRATS {winner} on {item}! That {high} sealed it loud and clear!", "CHEER" },
      { "emote", "claps thunderously for {winner}. \"{winner} walks off with {item} on a {high}!\"", "CONGRATULATE" },
    },
    self_win = {
      { "say", "HAHA! A {high}! Drinks are on me at the next tavern!", "CHEER" },
      { "say", "BOOM! {high} on the board! Sometimes the dice just love you!", "FLEX" },
      { "emote", "grins wide and pumps a fist. \"A {high}! Did you see that roll?!\"", "DANCE" },
      { "say", "WHOO! {item} is mine with a {high}! What a glorious day!", "CHEER" },
      { "emote", "flexes with a booming laugh. \"Claimed {item} on a {high}! Wait till the guild sees this!\"", "FLEX" },
    },
    tragic = {
      { "say", "OH NO! {loser} rolled a {low}! Somebody get {loser} some lucky dice!", "LAUGH" },
      { "say", "A {low} from {loser}?! HA! At least you got the bad luck out early!", "CHUCKLE" },
      { "emote", "howls with laughter and claps {loser} on the shoulder. \"A {low}, {loser}?! Next one is a hundred, guaranteed!\"", "LAUGH" },
    },
  },

  mystic = {
    tie = {
      { "say", "The threads of fate knot at {high} for {winner} and {runner}. Cast the lots again.", "NOD" },
      { "say", "A rare resonance: {winner} and {runner} both echo {high}. Roll once more to break the balance.", "APPLAUD" },
      { "emote", "traces a gleaming rune between {winner} and {runner}. \"Mirrored at {high}! Another cast must tip the scales.\"", "POINT" },
    },
    close = {
      { "say", "Fate trembled on a whisper! {winner} prevails at {high} over {runner}'s {second}.", "APPLAUD" },
      { "say", "A hair's breadth in the weave: {winner} takes {high} to {runner}'s {second}.", "NOD" },
      { "emote", "tilts the head in wonder at {winner} and {runner}. \"So close! {winner} edges {runner}, {high} to {second}.\"", "CHUCKLE" },
      { "say", "The ley lines barely parted for {item}: {winner} claims it at {high} over {runner}'s {second}.", "CONGRATULATE" },
      { "emote", "inclines a brow toward {winner} and {runner}. \"{winner} takes {item} by a sliver, {high} to {runner}'s {second}.\"", "APPLAUD" },
    },
    clutch = {
      { "say", "A radiant {high} from {winner}! The stars aligned for that cast.", "APPLAUD" },
      { "say", "Remarkable! {winner} pulls a {high} straight from the loom of chance.", "CONGRATULATE" },
      { "emote", "nods slowly in quiet awe of {winner}. \"A {high} from {winner}! Fate clearly chose its champion.\"", "BOW" },
      { "say", "Destiny spoke loud for {item}: {winner} claims it with a stunning {high}!", "CONGRATULATE" },
      { "emote", "gestures gracefully toward {winner}. \"With a {high}, {winner} bends fortune to claim {item}.\"", "APPLAUD" },
    },
    contrast = {
      { "say", "Light and shadow in one roll: {winner} ascends with {high} while {loser} touches {low}.", "CHUCKLE" },
      { "say", "Balance in all things: {winner} rises on {high}, and {loser} pays the toll with {low}.", "NOD" },
      { "emote", "gives {loser} a knowing glance. \"{winner} takes it at {high}, while {loser} draws a fateful {low}.\"", "CHUCKLE" },
    },
    win = {
      { "say", "The omens favored {winner} today with a clean {high}. Well won.", "CONGRATULATE" },
      { "say", "A clear verdict from chance: {winner} takes it on {high}.", "APPLAUD" },
      { "emote", "offers {winner} a serene nod. \"Fortune turns to {winner} with a {high}. Congratulations.\"", "BOW" },
      { "say", "The weave delivers {item} to {winner} on a {high}. May its power serve you.", "CONGRATULATE" },
      { "emote", "inclines the head to {winner}. \"{winner} claims {item} with a decisive {high}.\"", "APPLAUD" },
    },
    self_win = {
      { "say", "A {high}! The currents of chance flowed kindly my way.", "BOW" },
      { "say", "Even I did not foresee a {high}. My thanks to the weave.", "CHUCKLE" },
      { "emote", "smiles faintly with a quiet bow. \"A {high} in my favor. Fate is generous today.\"", "THANK" },
      { "say", "The stars place {item} in my hands with a {high}. I shall study it well.", "BOW" },
      { "emote", "traces a grateful sign in the air. \"A {high} brings {item} to me. My thanks, {pal}.\"", "THANK" },
    },
    tragic = {
      { "say", "A {low} for {loser}! The stars are surely saving your true luck for a greater prize.", "CHUCKLE" },
      { "say", "Fear not that {low}, {loser}. Every trough in fate heralds a rising crest.", "NOD" },
      { "emote", "offers {loser} a sympathetic smile. \"A humble {low}, {loser}, yet the next omen will shine brighter.\"", "BOW" },
    },
  },

  cunning = {
    tie = {
      { "say", "Dead lock at {high} between {winner} and {runner}! Nobody touch the loot till the rematch.", "CHUCKLE" },
      { "say", "Both {winner} and {runner} hit {high}? Odds on the tie-breaker are wide open!", "LAUGH" },
      { "emote", "rubs the palms together watching {winner} and {runner}. \"Tied at {high}! Roll again, let us settle the bet.\"", "POINT" },
    },
    close = {
      { "say", "Cold robbery! {winner} slips past {runner} at {high} to {second}.", "CHUCKLE" },
      { "say", "Talk about a heist: {winner} edges out {runner}, {high} to {second}!", "APPLAUD" },
      { "emote", "smirks sideways at {winner} and {runner}. \"{winner} picks {runner}'s pocket at {high} to {second}!\"", "LAUGH" },
      { "say", "Smooth steal on {item}! {winner} takes it at {high} over {runner}'s {second}.", "APPLAUD" },
      { "emote", "gives a slow clap for {winner} and {runner}. \"{winner} snags {item} by a whisker, {high} to {runner}'s {second}.\"", "CHUCKLE" },
    },
    clutch = {
      { "say", "Check those dice! {winner} just dropped a filthy {high}!", "LAUGH" },
      { "say", "A {high} from {winner}? Teach me where you bought those weighted dice!", "APPLAUD" },
      { "emote", "squints playfully at {winner}'s dice. \"A {high} from {winner}! Suspiciously smooth.\"", "CHUCKLE" },
      { "say", "Somebody inspect {winner}'s sleeves! A {high} straight onto {item}!", "CONGRATULATE" },
      { "emote", "whistles low at {winner}. \"{winner} walks away with {item} on a slick {high}.\"", "APPLAUD" },
    },
    contrast = {
      { "say", "{winner} cashes out at {high}, while {loser} gets mugged by a {low}!", "LAUGH" },
      { "say", "Rough market today: {winner} takes {high} and {loser} is stuck holding a {low}.", "CHUCKLE" },
      { "emote", "snickers softly, nodding at {loser}. \"{winner} cleans up at {high} while {loser} eats a {low}.\"", "LAUGH" },
    },
    win = {
      { "say", "Clean take, {winner}! A {high} gets the job done.", "CONGRATULATE" },
      { "say", "Smart money was on {winner} with that {high}. Grats!", "APPLAUD" },
      { "emote", "gives {winner} a sly nod. \"Nicely played, {winner}. That {high} takes the pot.\"", "CHUCKLE" },
      { "say", "Nice score on {item}, {winner}! A {high} seals the deal.", "CONGRATULATE" },
      { "emote", "tips a sly salute to {winner}. \"{winner} pockets {item} on a clean {high}.\"", "APPLAUD" },
    },
    self_win = {
      { "say", "A {high}! Pure skill, completely unloaded dice, I swear.", "CHUCKLE" },
      { "say", "Would you look at that {high}. Good thing I bet on myself.", "LAUGH" },
      { "emote", "flashes a wicked grin. \"A {high}! Never tell me the odds.\"", "SHY" },
      { "say", "A {high} for {item}! Finders keepers, and the dice agree.", "CHUCKLE" },
      { "emote", "tucks {item} away with a sly grin. \"Took {item} on a {high}. Smooth as silk.\"", "CHEER" },
    },
    tragic = {
      { "say", "Oof, {loser}, a {low}! Those dice owe you a refund.", "LAUGH" },
      { "say", "A {low} from {loser}? Tough beat, {pal}, burn those dice right now.", "CHUCKLE" },
      { "emote", "winces with a sly grin at {loser}. \"A {low}, {loser}! Even a rigged table would treat you kinder.\"", "CHUCKLE" },
    },
  },

  grim = {
    tie = {
      { "say", "Tied at {high}. {winner} and {runner}, roll again and settle it.", "NOD" },
      { "say", "Both {winner} and {runner} hit {high}. Fate stalls. Cast again.", "POINT" },
      { "emote", "folds the arms, eyeing {winner} and {runner}. \"Matched at {high}. Throw again and be done with it.\"", "NOD" },
    },
    close = {
      { "say", "Barely. {winner} takes it at {high} over {runner}'s {second}.", "NOD" },
      { "say", "Narrow margin. {winner} beats {runner}, {high} to {second}.", "APPLAUD" },
      { "emote", "gives a curt nod to {winner} and {runner}. \"Close enough to sting. {winner} wins at {high} to {runner}'s {second}.\"", "CHUCKLE" },
      { "say", "Thin margin on {item}. {winner} takes it at {high} over {runner}'s {second}.", "NOD" },
      { "emote", "grants {winner} and {runner} a rare nod. \"{winner} claims {item} at {high} over {runner}'s {second}.\"", "APPLAUD" },
    },
    clutch = {
      { "say", "A {high} from {winner}. Decisive.", "NOD" },
      { "say", "{winner} hits {high}. Nothing left to argue about.", "SALUTE" },
      { "emote", "gives {winner} a single sharp nod. \"A {high} from {winner}. Cold and clean.\"", "APPLAUD" },
      { "say", "{winner} claims {item} with a {high}. Put it to work.", "CONGRATULATE" },
      { "emote", "salutes {winner} curtly. \"{winner} takes {item} on a {high}. Well struck.\"", "SALUTE" },
    },
    contrast = {
      { "say", "{winner} takes {high}. {loser} gets {low}. Such is the cruelty of dice.", "CHUCKLE" },
      { "say", "Merciless spread: {winner} on {high}, {loser} buried at {low}.", "NOD" },
      { "emote", "lets out a dry chuckle toward {loser}. \"{winner} takes {high}, and {loser} draws a grim {low}.\"", "CHUCKLE" },
    },
    win = {
      { "say", "Well won, {winner}. That {high} settles it.", "NOD" },
      { "say", "{winner} takes it with {high}. Carry on.", "CONGRATULATE" },
      { "emote", "gives {winner} a brief nod of respect. \"Grats, {winner}. Clean {high}.\"", "SALUTE" },
      { "say", "{item} goes to {winner} on a {high}. Make it count.", "CONGRATULATE" },
      { "emote", "nods once to {winner}. \"{winner} earns {item} with a {high}.\"", "NOD" },
    },
    self_win = {
      { "say", "A {high}. Rare that fortune bothers to favor me.", "NOD" },
      { "say", "{high}. I will take it and put it to good use.", "SALUTE" },
      { "emote", "permits a faint, grim smirk. \"A {high}. Even dark days turn.\"", "CHUCKLE" },
      { "say", "{item} on a {high}. It will not go to waste.", "NOD" },
      { "emote", "checks the edge of {item} quietly. \"Took {item} with a {high}. Good.\"", "SALUTE" },
    },
    tragic = {
      { "say", "A {low}, {loser}. Brutal. Shake it off and keep moving.", "NOD" },
      { "say", "{loser} rolled {low}. The dice show no mercy today.", "CHUCKLE" },
      { "emote", "gives {loser} a grim pat on the arm. \"A {low}, {loser}. Worse luck has been survived.\"", "NOD" },
    },
  },

  jovial = {
    tie = {
      { "say", "Whoa, dead tie at {high} between {winner} and {runner}! Roll-off time!", "CHEER" },
      { "say", "No way! {winner} and {runner} both rolled {high}! Let us see the tie-breaker!", "LAUGH" },
      { "emote", "grins wide at {winner} and {runner}. \"Matched at {high}! Toss them again, {winner} and {runner}!\"", "APPLAUD" },
    },
    close = {
      { "say", "Ooh, nail-biter! {winner} sneaks past {runner}, {high} to {second}!", "CHEER" },
      { "say", "What a photo finish! {winner} takes it at {high} over {runner}'s {second}!", "APPLAUD" },
      { "emote", "claps eagerly for {winner} and {runner}. \"So close! {winner} edges out {runner}, {high} to {second}!\"", "CONGRATULATE" },
      { "say", "What a cliffhanger for {item}! {winner} wins it at {high} over {runner}'s {second}!", "CHEER" },
      { "emote", "beams at {winner} and {runner}. \"Nail-biter on {item}! {winner} takes it at {high} to {runner}'s {second}!\"", "CONGRATULATE" },
    },
    clutch = {
      { "say", "Whoa! A {high} from {winner}! Save some luck for the rest of us!", "CHEER" },
      { "say", "Huge {high} by {winner}! That roll deserves a round of applause!", "CONGRATULATE" },
      { "emote", "cheers happily for {winner}. \"What a clutch {high} from {winner}! Grats, {pal}!\"", "APPLAUD" },
      { "say", "Grats {winner}! A clutch {high} takes home {item}!", "CONGRATULATE" },
      { "emote", "claps with a bright grin for {winner}. \"{winner} nails a {high} for {item}! Awesome roll!\"", "CHEER" },
    },
    contrast = {
      { "say", "Big grats to {winner} on {high}, and a big hug for {loser}'s {low}!", "LAUGH" },
      { "say", "Highs and lows! {winner} celebrates {high} while {loser} cries over {low}!", "CHUCKLE" },
      { "emote", "chuckles warmly, patting {loser}'s back. \"{winner} takes it at {high}, {loser}, your {low} gave us a good laugh!\"", "LAUGH" },
    },
    win = {
      { "say", "Grats {winner}! That {high} takes the win!", "CONGRATULATE" },
      { "say", "Nice roll, {winner}! A solid {high} brings it home!", "CHEER" },
      { "emote", "applauds {winner} with a cheerful grin. \"Grats to {winner} on the {high}!\"", "APPLAUD" },
      { "say", "Grats {winner} on {item}! Clean win with a {high}!", "CONGRATULATE" },
      { "emote", "cheers warmly for {winner}. \"{winner} takes {item} with a crisp {high}! Grats!\"", "CHEER" },
    },
    self_win = {
      { "say", "Woohoo, a {high}! Thanks for the lucky rolls, everyone!", "CHEER" },
      { "say", "A {high}! Hey, the dice finally remembered my name!", "LAUGH" },
      { "emote", "does a happy little hop. \"A {high}! Thanks for rolling, {pal}!\"", "DANCE" },
      { "say", "Awesome, a {high} for {item}! Thanks so much, everyone!", "CHEER" },
      { "emote", "beams gratefully over {item}. \"Won {item} with a {high}! What a great run!\"", "THANK" },
    },
    tragic = {
      { "say", "Aww, {loser}, a {low}! Do not worry, the next drop has your name on it!", "CHUCKLE" },
      { "say", "Ouch, a {low} for {loser}! Here is hoping all the bad luck is gone now!", "LAUGH" },
      { "emote", "winces playfully and pats {loser} on the shoulder. \"Ouch, {loser}, a {low}! Better rolls next time!\"", "CHUCKLE" },
    },
  },

  spiritual = {
    tie = {
      { "say", "{spirits} hold the scales even at {high} for {winner} and {runner}. Roll once more.", "BOW" },
      { "say", "Both {winner} and {runner} are blessed with {high}! Cast again in peace.", "NOD" },
      { "emote", "bows gently toward {winner} and {runner}. \"Balanced at {high}! Let another roll show the path.\"", "APPLAUD" },
    },
    close = {
      { "say", "By the grace of {spirits}, what a close roll! {winner} takes {high} over {runner}'s {second}.", "APPLAUD" },
      { "say", "Both were favored, yet {winner} edges {runner} at {high} to {second}.", "CONGRATULATE" },
      { "emote", "smiles warmly at {winner} and {runner}. \"So close! {winner} claims it at {high} to {runner}'s {second}.\"", "BOW" },
      { "say", "A narrow blessing on {item}! {winner} receives it at {high} over {runner}'s {second}.", "CONGRATULATE" },
      { "emote", "offers a grateful bow to {winner} and {runner}. \"{winner} earns {item} at {high} over {runner}'s {second}.\"", "APPLAUD" },
    },
    clutch = {
      { "say", "{spirits} shine bright on {winner} with a {high}! Blessings upon you.", "CHEER" },
      { "say", "A wondrous {high} from {winner}! Truly blessed by {spirits} today.", "CONGRATULATE" },
      { "emote", "raises both hands in praise for {winner}. \"A radiant {high} from {winner}! May {spirits} smile on you.\"", "APPLAUD" },
      { "say", "Blessings on {winner} for {item}! That {high} is a gift from {spirits}.", "CONGRATULATE" },
      { "emote", "bows in joyful praise for {winner}. \"{winner} claims {item} with a blessed {high}!\"", "CHEER" },
    },
    contrast = {
      { "say", "Praise for {winner}'s {high}, and gentle comfort for {loser}'s humble {low}.", "NOD" },
      { "say", "{spirits} lift {winner} with {high} and teach patience to {loser} with {low}.", "CHUCKLE" },
      { "emote", "offers {loser} a kind nod. \"{winner} is blessed with {high}, {loser}, and your {low} will soon turn.\"", "BOW" },
    },
    win = {
      { "say", "Blessings to {winner} on that {high}! Well earned.", "CONGRATULATE" },
      { "say", "May {spirits} bless your {high}, {winner}! Joyful congratulations.", "CHEER" },
      { "emote", "bows with a warm smile for {winner}. \"Well won, {winner}, with a clean {high}!\"", "APPLAUD" },
      { "say", "May {item} bring you strength, {winner}! Blessedly won with a {high}.", "CONGRATULATE" },
      { "emote", "offers a warm blessing to {winner}. \"{winner} receives {item} on a {high}. May it serve well.\"", "BOW" },
    },
    self_win = {
      { "say", "Praise {spirits} for a {high}! I receive this gift with humble thanks.", "BOW" },
      { "say", "A {high}! My gratitude to {spirits} and to every friend beside me.", "THANK" },
      { "emote", "bows deeply in gratitude. \"A {high}! Blessings on all who share this road.\"", "BOW" },
      { "say", "With thanks to {spirits}, I accept {item} on a {high}.", "THANK" },
      { "emote", "clasps the hands over {item} humbly. \"Blessed with {item} on a {high}. My thanks, {pal}.\"", "BOW" },
    },
    tragic = {
      { "say", "Take heart, {loser}. A {low} is only a passing cloud; {spirits} will brighten your next roll.", "BOW" },
      { "say", "Peace to you, {loser}, even on a {low}. Greater blessings wait ahead.", "NOD" },
      { "emote", "offers {loser} a comforting smile. \"A humble {low}, {loser}. May {spirits} bless your very next cast.\"", "BOW" },
    },
  },

  explorer = {
    tie = {
      { "say", "Whoa! Exact tie at {high} for {winner} and {runner}! Roll-off adventure!", "CHEER" },
      { "say", "Chart-worthy deadlock! {winner} and {runner} both hit {high} - roll again!", "POINT" },
      { "emote", "jots a quick note grinning at {winner} and {runner}. \"Matched at {high}! Toss again, {winner} and {runner}!\"", "APPLAUD" },
    },
    close = {
      { "say", "What a cliffhanger! {winner} edges past {runner}, {high} to {second}!", "CHEER" },
      { "say", "By a compass hair! {winner} takes {high} over {runner}'s {second}!", "APPLAUD" },
      { "emote", "cheers eagerly for {winner} and {runner}. \"Narrow ridge! {winner} claims it at {high} to {runner}'s {second}!\"", "CONGRATULATE" },
      { "say", "Thrilling finish for {item}! {winner} claims it at {high} over {runner}'s {second}!", "CHEER" },
      { "emote", "salutes {winner} and {runner} brightly. \"{winner} wins {item} at {high} over {runner}'s {second}!\"", "CONGRATULATE" },
    },
    clutch = {
      { "say", "Summit roll! {winner} blasts a towering {high}!", "CHEER" },
      { "say", "Mark that on the map! {winner} drops an incredible {high}!", "CONGRATULATE" },
      { "emote", "applauds wildly for {winner}. \"What a peak {high} from {winner}!\"", "APPLAUD" },
      { "say", "Rare find unlocked! {winner} claims {item} with a huge {high}!", "CHEER" },
      { "emote", "cheers proudly for {winner}. \"{winner} bags {item} on a stunning {high}!\"", "CONGRATULATE" },
    },
    contrast = {
      { "say", "Peaks and valleys! {winner} climbs to {high} while {loser} tumbles to {low}!", "LAUGH" },
      { "say", "Wild trail today: {winner} celebrates {high} while {loser} explores {low}!", "CHUCKLE" },
      { "emote", "pats {loser} cheerfully on the pack. \"{winner} hits {high} while {loser} scouts a {low}!\"", "LAUGH" },
    },
    win = {
      { "say", "Trailblazer's luck, {winner}! That {high} takes the prize!", "CONGRATULATE" },
      { "say", "Nicely rolled, {winner}! A crisp {high} wins the day!", "CHEER" },
      { "emote", "salutes {winner} with bright energy. \"Well won, {winner}, with a solid {high}!\"", "APPLAUD" },
      { "say", "Awesome find, {winner}! That {high} brings home {item}!", "CONGRATULATE" },
      { "emote", "cheers warmly for {winner}. \"{winner} claims {item} cleanly with a {high}!\"", "CHEER" },
    },
    self_win = {
      { "say", "Woohoo, a {high}! Best discovery of the whole expedition!", "CHEER" },
      { "say", "A {high}! Going straight into my adventure log tonight!", "SALUTE" },
      { "emote", "fist-pumps with sparkling eyes. \"A {high}! Thanks for the thrilling roll, {pal}!\"", "DANCE" },
      { "say", "Yes! A {high} brings {item} into my pack! Thank you all!", "CHEER" },
      { "emote", "beams proudly with sparkling eyes. \"Won {item} on a {high}! What a legendary find!\"", "THANK" },
    },
    tragic = {
      { "say", "Oof, {loser}, a {low}! Every explorer hits a pothole before finding gold!", "CHUCKLE" },
      { "say", "A {low} for {loser}! Shake the dust off - rare luck waits round the next bend!", "CHEER" },
      { "emote", "gives {loser} a cheerful pat. \"A rocky {low}, {loser}, yet better rolls lie ahead!\"", "NOD" },
    },
  },

  refined = {
    tie = {
      { "say", "How delightfully symmetrical - {winner} and {runner} tied at {high}. Do roll again.", "NOD" },
      { "say", "An exact deadlock at {high} between {winner} and {runner}. A proper rematch is required.", "APPLAUD" },
      { "emote", "arches an intrigued brow at {winner} and {runner}. \"Both {winner} and {runner} at {high}? How charming - cast once more.\"", "SALUTE" },
    },
    close = {
      { "say", "A deliciously narrow triumph! {winner} prevails at {high} over {runner}'s {second}.", "APPLAUD" },
      { "say", "Most suspenseful - {winner} edges past {runner}, {high} to {second}.", "CONGRATULATE" },
      { "emote", "offers crisp applause to {winner} and {runner}. \"{winner} claims it by a whisker, {high} to {runner}'s {second}.\"", "APPLAUD" },
      { "say", "Exquisite drama for {item}: {winner} takes it at {high} over {runner}'s {second}.", "CONGRATULATE" },
      { "emote", "inclines the chin graciously to {winner} and {runner}. \"{winner} secures {item}, {high} to {runner}'s {second}.\"", "BOW" },
    },
    clutch = {
      { "say", "Magnificent form, {winner} - a {high} leaves no room for vulgar debate.", "APPLAUD" },
      { "say", "Splendid {high}, {winner}. Naturally, excellence speaks for itself.", "CONGRATULATE" },
      { "emote", "claps politely with velvet poise for {winner}. \"A truly regal {high} from {winner}.\"", "SALUTE" },
      { "say", "Superb! {winner} claims {item} with an unimpeachable {high}.", "CONGRATULATE" },
      { "emote", "bows admiringly toward {winner}. \"{winner} acquires {item} with a dazzling {high}.\"", "APPLAUD" },
    },
    contrast = {
      { "say", "What stark theater: {winner} ascends with {high}, while {loser} endures a dreadful {low}.", "CHUCKLE" },
      { "say", "Splendid {high} for {winner}; my sincerest sympathies to {loser} on that tragic {low}.", "NOD" },
      { "emote", "offers {loser} a wry, gloved nod. \"{winner} commands {high}, while {loser} suffers a rather bleak {low}.\"", "CHUCKLE" },
    },
    win = {
      { "say", "Splendid roll, {winner} - a crisp {high} settles matters with grace.", "CONGRATULATE" },
      { "say", "My warmest felicitations to {winner} on that fine {high}.", "APPLAUD" },
      { "emote", "applauds smoothly for {winner}. \"Well achieved, {winner}, with a tidy {high}.\"", "BOW" },
      { "say", "Do wear {item} well, {winner} - handsomely won with a {high}.", "CONGRATULATE" },
      { "emote", "offers {winner} a poised salute. \"{winner} claims {item} cleanly on a {high}.\"", "SALUTE" },
    },
    self_win = {
      { "say", "A {high}. Naturally, fortune recognizes impeccable taste.", "BOW" },
      { "say", "How gratifying - a {high} in my favor. My thanks for a civilized contest.", "THANK" },
      { "emote", "inclines the head with understated poise. \"A {high}. One accepts with grace.\"", "BOW" },
      { "say", "Splendid - {item} is mine on a {high}. I shall put it to distinguished use.", "THANK" },
      { "emote", "inclines the head with effortless elegance. \"Secured {item} with a {high}. Much obliged.\"", "BOW" },
    },
    tragic = {
      { "say", "A {low}, {loser}? How dreadfully rude of the dice. Better fortune next time.", "CHUCKLE" },
      { "say", "Chin up, {loser} - even aristocracy suffers an occasional {low}.", "NOD" },
      { "emote", "offers {loser} a sympathetic incline. \"A most unfortunate {low}, {loser}. Composure endures.\"", "BOW" },
    },
  },

  eccentric = {
    tie = {
      { "say", "WHOA! Quantum dice overlap! {winner} and {runner} both hit {high} - roll again!", "CHEER" },
      { "say", "Identical {high} from {winner} and {runner}?! Fascinating probability anomaly - rematch!", "LAUGH" },
      { "emote", "scribbles furiously eyeing {winner} and {runner}. \"{winner} and {runner} matched at {high}! Cast again for science!\"", "POINT" },
    },
    close = {
      { "say", "By one tiny gear-tooth! {winner} zips past {runner}, {high} to {second}!", "CHEER" },
      { "say", "Microscopic margin! {winner} takes {high} over {runner}'s {second}!", "APPLAUD" },
      { "emote", "giggles eagerly at {winner} and {runner}. \"Hair-trigger finish! {winner} wins at {high} to {runner}'s {second}!\"", "CONGRATULATE" },
      { "say", "Electric finish for {item}! {winner} grabs it at {high} over {runner}'s {second}!", "CHEER" },
      { "emote", "claps brightly for {winner} and {runner}. \"{winner} snags {item} at {high} to {runner}'s {second}!\"", "APPLAUD" },
    },
    clutch = {
      { "say", "EUREKA! {winner} just bent probability with a sizzling {high}!", "CHEER" },
      { "say", "A {high} from {winner}?! Those dice are positively vibrating with shiny luck!", "CONGRATULATE" },
      { "emote", "bounces excitedly clapping for {winner}. \"Magnificent {high} from {winner}! Pure dice wizardry!\"", "APPLAUD" },
      { "say", "Sparkling jackpot! {winner} claims {item} with an astonishing {high}!", "CHEER" },
      { "emote", "beams wildly at {winner}. \"{winner} scoops up {item} on a dazzling {high}!\"", "CONGRATULATE" },
    },
    contrast = {
      { "say", "What a wild seesaw: {winner} rockets to {high} while {loser} plunges to {low}!", "LAUGH" },
      { "say", "Textbook chaos: {winner} nabs {high} while {loser} invents a tiny {low}!", "CHUCKLE" },
      { "emote", "chuckles warmly nodding at {loser}. \"{winner} hits {high} while {loser} tests gravity with {low}!\"", "LAUGH" },
    },
    win = {
      { "say", "Huzzah, {winner}! That {high} wins the experiment!", "CONGRATULATE" },
      { "say", "Brilliant roll, {winner}! A crisp {high} takes the shiny prize!", "CHEER" },
      { "emote", "applauds enthusiastically for {winner}. \"Bravo, {winner}, on that splendid {high}!\"", "APPLAUD" },
      { "say", "Shiny treasure alert! {winner} wins {item} with a {high}!", "CONGRATULATE" },
      { "emote", "grins brightly for {winner}. \"{winner} claims {item} with a sparkling {high}!\"", "CHEER" },
    },
    self_win = {
      { "say", "EUREKA! A {high}! My lucky pocket pebble totally worked!", "CHEER" },
      { "say", "A {high}?! Quick, write down the wind direction before the luck fades!", "LAUGH" },
      { "emote", "does a gleeful little spin. \"A {high}! Dice physics smiled on me!\"", "DANCE" },
      { "say", "OH SHINY! Won {item} with a {high}! Best souvenir ever!", "CHEER" },
      { "emote", "beams wildly and claps once. \"Claimed {item} on a {high}! Thanks, everyone!\"", "THANK" },
    },
    tragic = {
      { "say", "Whoa, {loser}, a {low}! Your dice clearly rolled upside down!", "LAUGH" },
      { "say", "A {low} for {loser}?! Fascinatingly tiny - next roll has to bounce sky-high!", "CHUCKLE" },
      { "emote", "pats {loser}'s sleeve cheerfully. \"A quirky {low}, {loser}! Toss those cubes in glitter for luck!\"", "CHUCKLE" },
    },
  },

  zealous = {
    tie = {
      { "say", "Locked in fierce deadlock at {high}! {winner} and {runner}, cast again for glory!", "ROAR" },
      { "say", "Equal fire at {high} between {winner} and {runner}! Roll once more and claim triumph!", "POINT" },
      { "emote", "raises a bold fist toward {winner} and {runner}. \"{winner} and {runner} matched at {high}! Settle this duel of fate!\"", "SALUTE" },
    },
    close = {
      { "say", "A blazing finish! {winner} triumphs at {high} over {runner}'s {second}!", "ROAR" },
      { "say", "Fiercely fought! {winner} edges out {runner}, {high} to {second}!", "CHEER" },
      { "emote", "salutes {winner} and {runner} ardently. \"What resolve! {winner} claims it at {high} to {runner}'s {second}!\"", "CONGRATULATE" },
      { "say", "Glory to {winner}! By fierce fortune, {item} is won at {high} over {runner}'s {second}!", "CHEER" },
      { "emote", "raises steel in tribute to {winner} and {runner}. \"{winner} wins {item}, {high} to {runner}'s {second}!\"", "SALUTE" },
    },
    clutch = {
      { "say", "THUNDEROUS {high} from {winner}! Fate bows to fierce conviction!", "ROAR" },
      { "say", "A blazing {high} by {winner}! Unstoppable fortune!", "CHEER" },
      { "emote", "cheers with burning fervor for {winner}. \"A righteous {high} from {winner}!\"", "CONGRATULATE" },
      { "say", "Behold! {winner} claims {item} with an overwhelming {high}!", "ROAR" },
      { "emote", "salutes {winner} proudly. \"{winner} takes {item} with a triumphant {high}!\"", "CHEER" },
    },
    contrast = {
      { "say", "Glory crowns {winner} at {high}, while {loser} endures the trial of a {low}!", "SALUTE" },
      { "say", "{winner} blazes ahead with {high}, yet {loser}'s {low} shall be avenged on the next drop!", "CHEER" },
      { "emote", "nods fiercely to {loser}. \"{winner} prevails at {high}, {loser} - rise stronger from that {low}!\"", "SALUTE" },
    },
    win = {
      { "say", "Triumph to {winner}! That {high} claims victory cleanly!", "CONGRATULATE" },
      { "say", "Well conquered, {winner}! A commanding {high}!", "CHEER" },
      { "emote", "salutes {winner} boldly. \"Glory to {winner} on that decisive {high}!\"", "APPLAUD" },
      { "say", "Wield {item} in triumph, {winner}! Earned with a mighty {high}!", "CONGRATULATE" },
      { "emote", "cheers fervently for {winner}. \"{winner} claims {item} with a blazing {high}!\"", "SALUTE" },
    },
    self_win = {
      { "say", "A {high}! Destiny answers with blazing favor!", "ROAR" },
      { "say", "Fortune crowns my roll with {high}! I shall wield this blessing fiercely!", "SALUTE" },
      { "emote", "strikes the chest in fiery gratitude. \"A {high}! Glory to our banner!\"", "CHEER" },
      { "say", "By righteous fortune, {item} is mine on a {high}! Onward!", "ROAR" },
      { "emote", "salutes proudly with blazing gratitude. \"Claimed {item} with a {high}! My thanks, allies!\"", "SALUTE" },
    },
    tragic = {
      { "say", "A harsh {low} for {loser}! Stand unbowed - victory returns on the next roll!", "SALUTE" },
      { "say", "Do not falter over a {low}, {loser}! True grit outlasts cold dice!", "CHEER" },
      { "emote", "claps a resolute fist to the chest for {loser}. \"Endure that {low}, {loser} - triumph awaits!\"", "NOD" },
    },
  },

  grizzled = {
    tie = {
      { "say", "Dead even at {high}, {winner} and {runner}. Toss again and get it over with.", "NOD" },
      { "say", "{winner} and {runner} both hit {high}. Roll it off.", "POINT" },
      { "emote", "grunts eyeing {winner} and {runner}. \"{winner} and {runner} tied at {high}. Roll again, you two.\"", "NOD" },
    },
    close = {
      { "say", "Tight scrape. {winner} beats {runner}, {high} to {second}.", "NOD" },
      { "say", "Close one - {winner} edges {runner} at {high} to {second}.", "APPLAUD" },
      { "emote", "gives {winner} and {runner} a gruff nod. \"Photo finish. {winner} takes {high} over {runner}'s {second}.\"", "NOD" },
      { "say", "Close scrap for {item}. {winner} takes it at {high} over {runner}'s {second}.", "CONGRATULATE" },
      { "emote", "nods sharply to {winner} and {runner}. \"{winner} grabs {item}, {high} to {runner}'s {second}.\"", "SALUTE" },
    },
    clutch = {
      { "say", "Big {high} from {winner}. Case closed.", "NOD" },
      { "say", "{winner} drops a {high}. Hard to argue with that.", "SALUTE" },
      { "emote", "tips a weathered salute to {winner}. \"Clean {high} from {winner}. Well rolled.\"", "APPLAUD" },
      { "say", "{winner} takes {item} on a {high}. Put it to hard work.", "CONGRATULATE" },
      { "emote", "gives {winner} an approving grunt. \"{winner} locks down {item} with a {high}.\"", "SALUTE" },
    },
    contrast = {
      { "say", "{winner} walks with {high}, {loser} eats a {low}. Seen worse luck, barely.", "CHUCKLE" },
      { "say", "Rough split: {winner} on {high}, {loser} stuck at {low}.", "NOD" },
      { "emote", "lets out a dry grunt toward {loser}. \"{winner} gets {high} and {loser} pulls a {low}. Brutal.\"", "CHUCKLE" },
    },
    win = {
      { "say", "Solid {high}, {winner}. Take it and roll on.", "CONGRATULATE" },
      { "say", "Good roll, {winner}. {high} wins clean.", "NOD" },
      { "emote", "gives {winner} a curt salute. \"Grats, {winner}. Nice {high}.\"", "SALUTE" },
      { "say", "{item} goes to {winner} on {high}. Use it well.", "CONGRATULATE" },
      { "emote", "nods once toward {winner}. \"{winner} earns {item} with a {high}.\"", "NOD" },
    },
    self_win = {
      { "say", "A {high}. About time the dice pulled their weight.", "NOD" },
      { "say", "{high}. Works for me. Moving on.", "SALUTE" },
      { "emote", "lets out a brief, satisfied grunt. \"A {high}. I will take it.\"", "CHUCKLE" },
      { "say", "Got {item} on a {high}. Saves me another ten runs.", "NOD" },
      { "emote", "gives a gruff, satisfied nod. \"Took {item} with a {high}. Thanks, squad.\"", "SALUTE" },
    },
    tragic = {
      { "say", "Ouch, {loser}. A {low}. Dust off and keep moving.", "NOD" },
      { "say", "{loser} rolled {low}. Seen worse, lived through it.", "CHUCKLE" },
      { "emote", "gives {loser} a firm pat on the shoulder. \"Rough {low}, {loser}. Shake it off.\"", "NOD" },
    },
  },

  humble = {
    tie = {
      { "say", "Oh my, a tie at {high} between {winner} and {runner}! Wishing you both luck on the reroll!", "CHEER" },
      { "say", "{winner} and {runner} both rolled {high}! How exciting - good luck on the tie-breaker!", "APPLAUD" },
      { "emote", "smiles warmly at {winner} and {runner}. \"Matched at {high}! Best of luck rolling again, {winner} and {runner}!\"", "BOW" },
    },
    close = {
      { "say", "Oh, how close! Well done to both, with {winner} taking {high} over {runner}'s {second}!", "APPLAUD" },
      { "say", "Such a narrow roll! Congrats to {winner} on {high}, and lovely try to {runner} on {second}!", "CONGRATULATE" },
      { "emote", "claps kindly for {winner} and {runner}. \"So close! {winner} wins at {high} over {runner}'s {second}.\"", "BOW" },
      { "say", "What a gentle nail-biter for {item}! {winner} takes it at {high} over {runner}'s {second}!", "CONGRATULATE" },
      { "emote", "smiles warmly toward {winner} and {runner}. \"{winner} earns {item}, {high} to {runner}'s {second}!\"", "APPLAUD" },
    },
    clutch = {
      { "say", "Oh wonderful, {winner}! What a marvelous {high}!", "CHEER" },
      { "say", "My goodness, a {high} from {winner}! So happy for you!", "CONGRATULATE" },
      { "emote", "claps delightedly for {winner}. \"A brilliant {high} from {winner}! Well deserved!\"", "APPLAUD" },
      { "say", "Hooray, {winner}! So thrilled to see you win {item} with a {high}!", "CONGRATULATE" },
      { "emote", "bows joyfully toward {winner}. \"{winner} claims {item} with a wonderful {high}!\"", "CHEER" },
    },
    contrast = {
      { "say", "Warm congrats to {winner} on {high}, and sending big luck to {loser} after that {low}!", "BOW" },
      { "say", "Hooray for {winner}'s {high}, and chin up, {loser} - that {low} means your luck is saving up!", "NOD" },
      { "emote", "offers {loser} a kind smile. \"{winner} takes {high}, {loser}, and I am rooting for you after that {low}!\"", "BOW" },
    },
    win = {
      { "say", "Oh, well deserved, {winner}! Wonderful {high}!", "CONGRATULATE" },
      { "say", "So happy for you, {winner} - that {high} was lovely!", "CHEER" },
      { "emote", "claps warmly for {winner}. \"Congratulations, {winner}, on a fine {high}!\"", "APPLAUD" },
      { "say", "Enjoy {item}, {winner}! So glad that {high} went your way!", "CONGRATULATE" },
      { "emote", "smiles kindly at {winner}. \"{winner} wins {item} with a lovely {high}!\"", "BOW" },
    },
    self_win = {
      { "say", "Oh my, a {high}! Thank you all ever so much for letting me roll!", "THANK" },
      { "say", "Goodness, a {high}! I feel so lucky - thank you kindly, everyone!", "BOW" },
      { "emote", "bows with earnest gratitude. \"A {high}! I truly appreciate everyone here.\"", "THANK" },
      { "say", "Oh, thank you so kindly - a {high} for {item}! I will treasure it!", "THANK" },
      { "emote", "clasps hands happily with a warm bow. \"Won {item} on a {high}! Thank you so much, {pal}!\"", "BOW" },
    },
    tragic = {
      { "say", "Oh dear, {loser}, a {low}! Sending you all my warmest luck for the next roll!", "BOW" },
      { "say", "Aw, do not feel bad about a {low}, {loser} - brighter drops are right around the corner!", "NOD" },
      { "emote", "offers {loser} a gentle, encouraging smile. \"Tough {low}, {loser} - I am cheering for your next roll!\"", "BOW" },
    },
  },
}

-- First-person self-roast lines when YOU yourself rolled a tragic 1-5 (never third person!).
RR.SELF_TRAGIC = {
  honorable = {
    { "say", "A {low}! Even a steadfast warrior must endure a humbling roll.", "SHY" },
    { "emote", "salutes the terrible dice with a wry nod. \"A {low}. Let us hope my blade strikes truer than my roll.\"", "NOD" },
  },
  boisterous = {
    { "say", "HAHA! A {low}?! Somebody toss these cursed dice into the campfire!", "LAUGH" },
    { "emote", "bursts out laughing at the dreadful roll. \"A {low}! Now THAT takes real talent!\"", "LAUGH" },
  },
  mystic = {
    { "say", "A {low}. Clearly the ley lines are testing my patience today.", "CHUCKLE" },
    { "emote", "peers grimly at the fateful roll. \"A {low}. An ominous reading, to be sure.\"", "NOD" },
  },
  cunning = {
    { "say", "A {low}?! Note to self: never bring these dice to Booty Bay.", "LAUGH" },
    { "emote", "inspects the dice suspiciously. \"A {low}. Somebody swapped my lucky pair.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "A {low}. Naturally. Fortune never did like me.", "NOD" },
    { "emote", "exhales slowly at the dismal roll. \"A {low}. Expected nothing less.\"", "CHUCKLE" },
  },
  jovial = {
    { "say", "Oof, a {low}! Well, at least I got the worst roll out of the way!", "LAUGH" },
    { "emote", "grins sheepishly at the tiny roll. \"A {low}! Anybody want to trade dice?\"", "SHY" },
  },
  spiritual = {
    { "say", "A {low}! {spirits} clearly want me to practice humility today.", "BOW" },
    { "emote", "smiles gently at the humbling roll. \"A {low}. May {spirits} bless the next drop instead.\"", "CHUCKLE" },
  },
  explorer = {
    { "say", "Whoa, a {low}! Well, at least I charted the very bottom of the dice table!", "LAUGH" },
    { "emote", "sketches a tiny crater in the air grinning. \"A {low}! Nowhere to go from here but uphill!\"", "CHUCKLE" },
  },
  refined = {
    { "say", "A {low}. How delightfully humbling - one must never become too spoiled by fortune.", "CHUCKLE" },
    { "emote", "raises a serene brow at the meager roll. \"A {low}. Naturally, I was simply being generous.\"", "BOW" },
  },
  eccentric = {
    { "say", "A {low}?! Incredible! My dice just achieved historic low-altitude flight!", "LAUGH" },
    { "emote", "shakes the dice beside one ear grinning. \"A {low}! Definitely need to recalibrate these cubes!\"", "CHUCKLE" },
  },
  zealous = {
    { "say", "A {low}! Fate tests my grit today - yet my resolve stands unbroken!", "SALUTE" },
    { "emote", "nods fiercely at the dismal roll. \"A {low}! Mere adversity before the next triumph!\"", "NOD" },
  },
  grizzled = {
    { "say", "A {low}. Par for the course. Move on.", "NOD" },
    { "emote", "grunts once at the rock-bottom roll. \"A {low}. Seen worse luck on worse days.\"", "CHUCKLE" },
  },
  humble = {
    { "say", "Oh dear, a {low}! Haha, well, I am glad someone else gets the bright luck today!", "SHY" },
    { "emote", "smiles sheepishly at the tiny roll. \"A {low}! Better luck next time, I hope!\"", "CHUCKLE" },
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

-- Renders one line entry { kind, template, anim } against analyzer info & character who.
-- CRITICAL: runs race accenting FIRST on the template with placeholders intact, THEN substitutes
-- exact player names, numbers, and raw clickable {item} hyperlink. Falls back to plain "[Item Name]"
-- if the full colored hyperlink would exceed R.LIMIT (253 bytes).
function RR.render(entry, info, who)
  if type(entry) ~= "table" or type(entry[2]) ~= "string" then return nil end
  local R = type(ns) == "table" and ns.RpLines or nil
  local V = type(ns) == "table" and ns.RpVoices or nil
  local w = (R and R.who and R.who(who)) or (type(who) == "table" and who) or {}
  local limit = (R and R.LIMIT) or RR.LIMIT

  -- 1. Accent prose FIRST while {winner}, {runner}, {loser}, {high}, {second}, {low}, {item} are untouched tokens.
  local accented = entry[2]
  if V and type(V.make) == "function" then
    accented = V.make(accented, w.race, w.strength, w.raceName, w.spec, w.class)
  end

  -- 2. Substitute exact player names, roll numbers, and raw clickable hyperlink AFTER accenting.
  local map = {
    winner = (info and info.top1 and info.top1.name) or "",
    runner = (info and info.top2 and info.top2.name) or "",
    loser = (info and info.lowest and info.lowest.name) or "",
    high = (info and info.top1 and info.top1.value ~= nil) and tostring(info.top1.value) or "",
    second = (info and info.top2 and info.top2.value ~= nil) and tostring(info.top2.value) or "",
    low = (info and info.lowest and info.lowest.value ~= nil) and tostring(info.lowest.value) or "",
    item = (info and info.itemLink) or "",
  }
  local text = subTokens(accented, map)

  -- 3. Enforce 253-byte limit: if full colored link exceeds limit, fall back cleanly to plain "[Item Name]".
  if #text > limit and info and info.itemLink and accented:find("{item}", 1, true) then
    map.item = RR.plainItem(info.itemLink)
    text = subTokens(accented, map)
  end
  if #text > limit then
    if text:find("|H", 1, true) and info and info.itemLink then
      map.item = RR.plainItem(info.itemLink)
      text = subTokens(accented, map)
    end
    text = trimToLimit(text, limit)
  end

  local anim = type(entry[3]) == "string" and entry[3] ~= "" and strupper(entry[3]) or nil
  return { kind = entry[1], text = text, anim = anim }
end

-- Picks and renders a non-repeating roll commentary line for info & who using R.next's shuffle bag.
function RR.pick(info, who, db, rng, opts)
  if type(info) ~= "table" then return nil end
  local R = type(ns) == "table" and ns.RpLines or nil
  local V = type(ns) == "table" and ns.RpVoices or nil
  local w = (R and R.who and R.who(who)) or (type(who) == "table" and who) or { voice = "jovial" }
  local outcome = (type(opts) == "table" and opts.outcome) or info.outcome
  if not outcome then return nil end

  local pool
  local selfTragic = (outcome == "tragic" and info.selfTragic == true)
  if selfTragic then
    pool = RR.SELF_TRAGIC[w.voice] or RR.SELF_TRAGIC[V and V.DEFAULT or "jovial"]
  else
    local byVoice = RR.LINES[w.voice] or RR.LINES[V and V.DEFAULT or "jovial"]
    pool = type(byVoice) == "table" and byVoice[outcome] or nil
  end
  if type(pool) ~= "table" or #pool == 0 then return nil end

  local hasItem = type(info.itemLink) == "string" and info.itemLink ~= ""
  local candidates = {}
  if hasItem then
    for _, e in ipairs(pool) do
      if e[2]:find("{item}", 1, true) then candidates[#candidates + 1] = e end
    end
  end
  if #candidates == 0 then
    for _, e in ipairs(pool) do
      if not e[2]:find("{item}", 1, true) then candidates[#candidates + 1] = e end
    end
  end
  if #candidates == 0 then return nil end

  if type(opts) == "table" and opts.preferEmote then
    local emotes = {}
    for _, e in ipairs(candidates) do
      if e[1] == "emote" then emotes[#emotes + 1] = e end
    end
    if #emotes > 0 then candidates = emotes end
  end

  local chosen
  if R and type(R.next) == "function" and type(db) == "table" then
    local bagLines = {}
    for i, e in ipairs(candidates) do
      bagLines[i] = { kind = e[1], text = e[2], anim = e[3], id = outcome .. ":" .. i, _entry = e }
    end
    local bagKey = "@roll:" .. outcome .. (hasItem and ":item" or "") .. (selfTragic and ":self" or "")
    local picked = R.next(db, w, { key = bagKey, lines = bagLines }, rng)
    chosen = picked and picked._entry or candidates[1]
  else
    local idx = 1
    if #candidates > 1 then
      local r = (rng or math.random)(#candidates)
      if type(r) == "number" then
        if r >= 0 and r < 1 then idx = math.floor(r * #candidates) + 1
        else idx = math.max(1, math.min(#candidates, math.floor(r))) end
      end
    end
    chosen = candidates[idx]
  end

  return RR.render(chosen, info, w)
end

return RR
