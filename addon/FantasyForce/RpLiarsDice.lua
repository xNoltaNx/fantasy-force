-- FantasyForce Tavern Liar's Dice (RpLiarsDice.lua): the rules, the table and its live sync. Perudo with Spot On:
-- 2-6 seats, five dice each, 1s wild unless the host turns them off. The window is RpLiarsDiceUI.lua.
--
-- Plain Lua 5.1 with zero Blizzard frame/global mutations and zero auto-chat: nothing here ever calls SendChatMessage or
-- RandomRoll. A line is only picked here (LD.pickLine); it is said from a click or a typed /rp dice say (RpChat.lua).
-- The buy-in is a promise between players: no gold is moved or recorded.
--
-- Where things are:
--   LD.game         the table you sit at, from the lobby to its champion
--   LD.remoteTable  someone else's table: one you watch, or one you can sit in at
-- Both are the same kind of table, moved on by the same messages (the ON handlers), so every client works out the same
-- game: nobody is asked who won.
--
-- How a round stays honest: every seat rolls on its own client and sends only a hash of its dice (COMMIT). When a bid is
-- called, every seat shows its dice and the word it mixed in (REVEAL), and every client checks them against that hash.
-- A hand that doesn't match its hash loses the round, whatever the count. (The hash is there to catch a changed hand,
-- not to stop a client that was written to roll itself good dice.)

local _, ns = ...
local LD = (type(ns) == "table" and ns.RpLiarsDice) or {}
if type(ns) == "table" then ns.RpLiarsDice = LD end
local DR = type(ns) == "table" and ns.RpDeathroll or nil
if type(DR) ~= "table" or type(DR.kit) ~= "table" then return LD end

local type, ipairs, pairs, tostring, tonumber, pcall = type, ipairs, pairs, tostring, tonumber, pcall
local floor, ceil, max, min, random = math.floor, math.ceil, math.max, math.min, math.random
local kit = DR.kit
local isSecret, clockOr = kit.isSecret, kit.clockOr

LD.ADDON_PREFIX = "FFLD"
LD.START_DICE = 5
LD.MAX_SEATS = 6

-- ------------------------------------------------------------------ rules --

local function whole(v, lo, hi)
  return type(v) == "number" and v == v and v >= lo and v <= hi and v == floor(v)
end

-- The fewest dice a bid on face may name after prevBid, with no ceiling.
local function floorBid(prevBid, face, wildOnes)
  if prevBid == nil then return 1 end
  if wildOnes and prevBid.face ~= 1 and face == 1 then return ceil(prevBid.qty / 2) end
  if wildOnes and prevBid.face == 1 and face ~= 1 then return prevBid.qty * 2 + 1 end
  return face > prevBid.face and prevBid.qty or prevBid.qty + 1
end

-- The fewest dice you may bid on face now, or nil when that's more than the table holds.
function LD.minBidForFace(prevBid, face, totalDice, wildOnes)
  if not whole(face, 1, 6) then return nil end
  local n = floorBid(prevBid, face, wildOnes)
  return n <= max(1, totalDice) and n or nil
end

function LD.isValidBid(prevBid, qty, face, totalDice, wildOnes)
  if not (whole(qty, 1, max(1, totalDice)) and whole(face, 1, 6)) then return false end
  return qty >= floorBid(prevBid, face, wildOnes)
end

-- The one-click raise: one more of the same, else the bid that names the fewest dice. Nil: only a call is left.
function LD.nextQuickBid(prevBid, totalDice, wildOnes)
  if prevBid == nil then return max(1, floor(totalDice / 6)), 2 end
  if prevBid.qty + 1 <= totalDice then return prevBid.qty + 1, prevBid.face end
  local qty, face
  for f = 1, 6 do
    local n = LD.minBidForFace(prevBid, f, totalDice, wildOnes)
    if n and (not qty or n < qty) then qty, face = n, f end
  end
  return qty, face
end

function LD.matches(die, face, wildOnes)
  return die == face or (wildOnes and die == 1) or false
end

function LD.countMatches(hands, face, wildOnes)
  local n = 0
  for _, hand in pairs(hands) do
    for _, d in ipairs(hand) do if LD.matches(d, face, wildOnes) then n = n + 1 end end
  end
  return n
end

-- How far a bid reaches: 1 is just what the table's dice should hold.
function LD.bidTension(qty, face, totalDice, wildOnes)
  local expected = totalDice / ((wildOnes and face ~= 1) and 3 or 6)
  return qty / max(1, expected)
end

-- ------------------------------------------------------------------- words --

local NUMBERS = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
  "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty" }

-- "Skulls", "4s"; for one of them "Skull", "4".
function LD.faceName(face, one)
  if face == 1 then return one and "Skull" or "Skulls" end
  return tostring(face) .. (one and "" or "s")
end

-- "seven 4s", "one Skull"
function LD.bidText(bid)
  return (NUMBERS[bid.qty] or tostring(bid.qty)) .. " " .. LD.faceName(bid.face, bid.qty == 1)
end

-- ------------------------------------------------------------- commit hash --
-- FNV-1a, 32 bits, in plain arithmetic: Lua 5.1 has no bit operators, and doubles hold every step exactly.

local XOR4 = {}
for a = 0, 15 do
  XOR4[a] = {}
  for b = 0, 15 do
    local r, bit, x, y = 0, 1, a, b
    for _ = 1, 4 do
      if x % 2 ~= y % 2 then r = r + bit end
      x, y, bit = floor(x / 2), floor(y / 2), bit * 2
    end
    XOR4[a][b] = r
  end
end

local TWO32, TWO24 = 2 ^ 32, 2 ^ 24
local function fnv(s, h)
  for i = 1, #s do
    local low, byte = floor(h % 256), s:byte(i)
    local x = XOR4[floor(low / 16)][floor(byte / 16)] * 16 + XOR4[low % 16][byte % 16]
    h = h - low + x
    -- the prime is 2^24 + 403
    h = ((x * TWO24) + h * 403.0) % TWO32
  end
  return h
end

local function hex32(h)
  return ("%04x%04x"):format(floor(h / 65536), floor(h % 65536))
end

local BASIS, BASIS2 = 2166136261.0, 3735928559.0
function LD.fnv1a(s) return hex32(fnv(s, BASIS)) end

-- 64 bits in hex: the hand and its secret word, bound to this table, round and seat. The second half starts elsewhere
-- and reads the first, so the two can't be matched one at a time.
function LD.commitHash(tableId, roundNo, seatIdx, diceCsv, nonce)
  local s = table.concat({ tostring(tableId), tostring(roundNo), tostring(seatIdx), tostring(diceCsv), tostring(nonce) }, ":")
  local a = LD.fnv1a(s)
  return a .. hex32(fnv(a .. s:reverse(), BASIS2))
end

-- ------------------------------------------------------------------ tables --

LD.QUIET_SEC = 14      -- how long the table waits for a client to roll or show before it's dealt out
LD.QUIET_HOST = 4      -- how much longer when the quiet one is the host
LD.INTRO_SEC = 1.7     -- cups shaken, slammed and peeked under: the first turn's clock starts after it
LD.BOT_THINK = { 0.9, 1.5 }
LD.NUDGE_SEC = 4
LD.WATCH_KEEP = 180    -- a table you only watch, gone quiet
LD.OVER_KEEP = 120
LD.GAME_KEEP = 1800
LD.RELOAD_KEEP = 180
LD.POLL_SEC = 5
LD.SYNC_MAX_BYTES = 200
LD.MAX_BUYIN = 1e8
LD.BUYINS = { 0, 1000, 5000, 10000, 20000, 50000, 100000, 250000 }
LD.CLOCKS = { 0, 20, 30 }
LD.BOTS = { "Barkeep Grim", "Pegleg Sal", "Mugsy", "Tilda", "Old Barnaby" }

LD.listeners = LD.listeners or {}

local function alive(tbl)
  local n, last = 0, nil
  for i, s in ipairs(tbl.seats) do if s.dice > 0 then n, last = n + 1, i end end
  return n, last
end
LD.alive = alive

function LD.totalDice(tbl)
  local n = 0
  for _, s in ipairs(tbl.seats) do n = n + s.dice end
  return n
end

function LD.nextAlive(tbl, i)
  for k = 1, #tbl.seats do
    local j = (i + k - 1) % #tbl.seats + 1
    if tbl.seats[j].dice > 0 then return j end
  end
  return i
end

local function seatOf(tbl, name)
  for i, s in ipairs(tbl.seats) do
    if not s.isBot and not s.left and DR.sameName(s.full, name) then return i, s end
  end
  return nil
end

function LD.mySeat(tbl) return tbl and seatOf(tbl, DR.me()) or nil end
function LD.isHost(tbl) return tbl ~= nil and tbl == LD.game and DR.sameName(tbl.host, DR.me()) ~= nil end
function LD.myHand()
  local i = LD.mySeat(LD.game)
  return i and LD.game.seats[i].hand or nil
end
function LD.current() return LD.game or LD.remoteTable end
function LD.inPlay(tbl) return tbl.state ~= "lobby" and tbl.state ~= "over" end

-- Who may move a seat: its player; a regular's, the host.
local function owns(tbl, i, name)
  local s = tbl.seats[i]
  if not s then return false end
  return DR.sameName(s.isBot and tbl.host or s.full, name) ~= nil
end
local function mine(tbl, i) return tbl == LD.game and owns(tbl, i, DR.me()) end

-- Who takes the table over should its host go: the next player still sitting.
local function heir(tbl)
  for _, s in ipairs(tbl.seats) do
    if not s.isBot and not s.left and not DR.sameName(s.full, tbl.host) then return s.full end
  end
  return nil
end

-- The pot, a promise between players: copper and words ("1g x 4 = 4g pot"), or 0 and nil.
function LD.pot(tbl)
  if (tbl.buyIn or 0) <= 0 then return 0, nil end
  local n = tbl.potSeats or #tbl.seats
  return tbl.buyIn * n, DR.money(tbl.buyIn) .. " x " .. n .. " = " .. DR.money(tbl.buyIn * n) .. " pot"
end

local function newSeat(name, isBot)
  return { name = isBot and name or DR.short(name), full = isBot and name or DR.full(name), isBot = isBot and true or nil,
    dice = LD.START_DICE }
end

local function newTable(id, host, t)
  return { id = id, host = host, state = "lobby", seats = {}, round = 0, seq = 0, buyIn = 0, wildOnes = true, shotClock = 0,
    updatedAt = t }
end

function LD.listen(fn)
  LD.listeners[#LD.listeners + 1] = fn
  return function()
    for i = #LD.listeners, 1, -1 do if LD.listeners[i] == fn then table.remove(LD.listeners, i) end end
  end
end

-- Every change ends here: it's kept for a /reload, the one timer is set for what's due next, the window is told.
function LD.notify(event, payload)
  LD.save()
  LD.arm()
  for _, fn in ipairs(LD.listeners) do pcall(fn, event, payload or {}) end
end

-- -------------------------------------------------------------------- wire --

function LD.registerPrefix()
  local reg = (type(C_ChatInfo) == "table" and C_ChatInfo.RegisterAddonMessagePrefix) or RegisterAddonMessagePrefix
  if type(reg) ~= "function" then return false end
  local ok, res = pcall(reg, LD.ADDON_PREFIX)
  return ok and res and true or false
end

-- To the group, else the guild; and by whisper to every player when the table has somebody neither reaches.
local function send(tbl, msg)
  if tbl.private or #msg > LD.SYNC_MAX_BYTES then return false end
  local fn = (type(C_ChatInfo) == "table" and C_ChatInfo.SendAddonMessage) or SendAddonMessage
  if type(fn) ~= "function" then return false end
  local chan = DR.syncChannel()
  if chan then pcall(fn, LD.ADDON_PREFIX, msg, chan) end
  if tbl.direct then
    local function whisper(full, raw)
      local to = DR.whisperTarget(full, raw)
      if to then pcall(fn, LD.ADDON_PREFIX, msg, "WHISPER", to) end
    end
    for _, s in ipairs(tbl.seats) do
      if not s.isBot and not s.left and not DR.sameName(s.full, DR.me()) then whisper(s.full, s.raw) end
    end
    if tbl.invite and not seatOf(tbl, tbl.invite) then whisper(tbl.invite) end
  end
  return true
end

local function int(v) return ("%.0f"):format(v) end
local function csv(list)
  local t = {}
  for i, v in ipairs(list) do t[i] = int(v) end
  return table.concat(t, ",")
end
local function num(s, lo, hi)
  local n = tonumber(s)
  return whole(n, lo, hi) and floor(n) or nil
end
-- "5,4,0" as numbers from lo to hi, at most most of them; nil when anything in it isn't
local function list(s, lo, hi, most)
  if type(s) ~= "string" or not s:find("^%d[%d,]*$") then return nil end
  local out = {}
  for part in (s .. ","):gmatch("([^,]*),") do
    local n = num(part, lo, hi)
    if not n or #out >= most then return nil end
    out[#out + 1] = n
  end
  return out
end

-- The whole table in one message: HOST|id|flags|buy-in|clock|round|first seat|dice left|names (a regular's after ~).
-- Names are whole; when that's too long, first names, but for two who share one. Nil when it can't be said.
local function hostMsg(tbl)
  local dice = {}
  for i, s in ipairs(tbl.seats) do dice[i] = s.dice end
  local flags = (tbl.wildOnes and "w" or "") .. (tbl.direct and "d" or "")
  local head = table.concat({ "HOST", tbl.id, flags == "" and "-" or flags, int(tbl.buyIn), int(tbl.shotClock), int(tbl.round),
    int(tbl.first or 0), csv(dice) }, "|")
  for _, brief in ipairs({ false, true }) do
    local parts = { head }
    for _, s in ipairs(tbl.seats) do
      local name = s.full
      if brief and not s.isBot then
        local shared = 0
        for _, o in ipairs(tbl.seats) do if o.name == s.name then shared = shared + 1 end end
        if shared < 2 then name = s.name end
      end
      parts[#parts + 1] = (s.isBot and "~" or "") .. kit.field(name, 50, true)
    end
    local msg = table.concat(parts, "|")
    if #msg <= LD.SYNC_MAX_BYTES then return msg end
  end
  return nil
end

local function announce(tbl)
  local msg = hostMsg(tbl)
  return msg and send(tbl, msg) or false
end

-- ------------------------------------------------------------------- stats --

function LD.stats()
  if type(FantasyForceCharDB) ~= "table" then return {} end
  local st = FantasyForceCharDB.rpLiarsDiceStats
  if type(st) ~= "table" then
    st = { wins = 0, played = 0, bluffsCaught = 0, spotOns = 0, streak = 0 }
    FantasyForceCharDB.rpLiarsDiceStats = st
  end
  return st
end

local function bump(key, by) local st = LD.stats() st[key] = (tonumber(st[key]) or 0) + (by or 1) end

-- Your match is settled: once, when you're out, or the last one in.
local function record(tbl, won)
  if tbl ~= LD.game or tbl.recorded or tbl.round < 1 then return end
  tbl.recorded = true
  bump("played")
  if won then
    bump("wins")
    bump("streak")
  else
    LD.stats().streak = 0
  end
end

-- --------------------------------------------------------------- the rounds --

local function setTurn(tbl, i, t)
  tbl.turn, tbl.turnAt = i, t
  tbl.botAt = tbl.seats[i].isBot and (t + LD.BOT_THINK[1] + random() * (LD.BOT_THINK[2] - LD.BOT_THINK[1])) or nil
end

local function startBidding(tbl, t)
  tbl.state = "bidding"
  setTurn(tbl, tbl.first, max(t, tbl.roundAt + LD.INTRO_SEC))
  LD.notify("bidding", { table = tbl })
end

local function allIn(tbl, key)
  for _, s in ipairs(tbl.seats) do if s.dice > 0 and not s[key] then return false end end
  return true
end

local function beginRound(tbl, round, first, t)
  tbl.round, tbl.first, tbl.state = round, first, "rolling"
  tbl.bid, tbl.call, tbl.result, tbl.turn, tbl.turnAt, tbl.botAt, tbl.late = nil, nil, nil, nil, nil, nil, nil
  tbl.seq, tbl.roundAt, tbl.waitAt, tbl.untold = 0, t, t, true
  for _, s in ipairs(tbl.seats) do
    s.commit, s.nonce, s.hand, s.shown, s.verified, s.lastBid = nil, nil, nil, nil, nil, nil
  end
  LD.notify("round", { table = tbl })
end

-- The end of a round, after its dice moved: who's out, sudden death, the champion, who opens next.
local function closeRound(tbl, r, before, opener, t)
  local left, last = alive(tbl)
  r.after = {}
  for i, s in ipairs(tbl.seats) do
    r.after[i] = s.dice
    if (r.before[i] or 0) > 0 and s.dice == 0 then r.out = i end
  end
  tbl.result, tbl.waitAt, tbl.turn, tbl.turnAt, tbl.botAt = r, nil, nil, nil, nil
  if left <= 1 then
    tbl.state, tbl.champion, r.champion = "over", last, last
  else
    tbl.state = "showdown"
    if before >= 3 and left == 2 then tbl.suddenDeath, r.suddenDeath = true, true end
    tbl.first = tbl.seats[opener].dice > 0 and opener or LD.nextAlive(tbl, opener)
  end
  local me = tbl == LD.game and LD.mySeat(tbl) or nil
  if me and tbl.champion then
    record(tbl, tbl.champion == me)
    if not tbl.ledgerRecorded then
      local buyIn = tonumber(tbl.buyIn) or 0
      if buyIn > 0 and ns.tradeLedger and type(ns.tradeLedger.recordGame) == "function" then
        tbl.ledgerRecorded = true
        local champ = tbl.seats[tbl.champion]
        local note = "Liar's Dice (" .. DR.money(buyIn) .. " buy-in)"
        if tbl.champion == me then
          for i, s in ipairs(tbl.seats) do
            if i ~= me and not s.isBot and (s.full or s.name) then
              ns.tradeLedger.recordGame(s.full or s.name, buyIn, {
                game = "liarsdice",
                stake = buyIn,
                won = true,
                note = note,
              })
            end
          end
        elseif champ and not champ.isBot and (champ.full or champ.name) then
          ns.tradeLedger.recordGame(champ.full or champ.name, -buyIn, {
            game = "liarsdice",
            stake = buyIn,
            won = false,
            note = note,
          })
        end
      end
    end
  elseif me and tbl.seats[me].dice == 0 then
    record(tbl, false)
  end
  LD.notify("result", { table = tbl, result = r })
end

local function diceNow(tbl)
  local t = {}
  for i, s in ipairs(tbl.seats) do t[i] = s.dice end
  return t
end

-- Every hand is on the table: the count, and who pays. Each client works this out from the same dice.
local function resolve(tbl, t)
  local bid, caller, bidder = tbl.bid, tbl.call.seat, tbl.bid.seat
  local hands, foul = {}, nil
  for i, s in ipairs(tbl.seats) do
    if s.dice > 0 then
      hands[i] = s.hand
      if s.verified == false and not foul then foul = i end
    end
  end
  local r = { kind = tbl.call.kind, bid = bid, caller = caller, bidder = bidder, hands = hands, before = diceNow(tbl),
    actual = LD.countMatches(hands, bid.face, tbl.wildOnes) }
  if foul then
    r.verdict, r.loser = "foul", foul
  elseif r.kind == "liar" then
    local lied = r.actual < bid.qty
    r.verdict, r.loser = lied and "caught" or "bluff_held", lied and bidder or caller
  elseif r.actual ~= bid.qty then
    r.verdict, r.loser = "spot_on_miss", caller
  elseif tbl.seats[caller].dice < LD.START_DICE then
    r.verdict, r.gainer = "spot_on_gain", caller
  else
    r.verdict, r.loser = "spot_on_strike", bidder
  end
  local before = alive(tbl)
  if r.loser then tbl.seats[r.loser].dice = tbl.seats[r.loser].dice - 1 end
  if r.gainer then tbl.seats[r.gainer].dice = tbl.seats[r.gainer].dice + 1 end
  if tbl == LD.game and caller == LD.mySeat(tbl) then
    if r.verdict == "caught" then bump("bluffsCaught") end
    if r.verdict == "spot_on_gain" or r.verdict == "spot_on_strike" then bump("spotOns") end
  end
  closeRound(tbl, r, before, r.loser or r.gainer, t)
end

-- ---------------------------------------------------------------- messages --
-- What each message does to a table, whoever sent it (your own moves go through here too). true: done; false: not
-- theirs to say, or it makes no sense now; "later": it's ahead of what this client has heard, so it's kept and tried again.

local ON = {}

-- The round a message is for, against the table's: nil when it's this one.
local function when(tbl, p)
  local round = num(p[3], 1, 9999)
  if not round or round < tbl.round then return false end
  if round > tbl.round or tbl.state == "lobby" then return "later" end
  return nil
end

-- START|id|round|first seat|dice left: the host opens the match, any player at the table opens a later round.
function ON.START(tbl, from, p, t)
  local round, first, dice = num(p[3], 1, 9999), num(p[4], 1, #tbl.seats), list(p[5], 0, LD.START_DICE, LD.MAX_SEATS)
  if not (round and first and dice and #dice == #tbl.seats) then return false end
  if tbl.state == "lobby" then
    if round ~= 1 or #tbl.seats < 2 or not DR.sameName(from, tbl.host) then return false end
    tbl.potSeats, tbl.recorded, tbl.ledgerRecorded, tbl.suddenDeath, tbl.champion = #tbl.seats, nil, nil, nil, nil
    for _, s in ipairs(tbl.seats) do s.dice = LD.START_DICE end
    beginRound(tbl, 1, 1, t)
    return true
  end
  if round ~= tbl.round + 1 or not seatOf(tbl, from) then return false end
  if tbl.state ~= "showdown" then return tbl.state ~= "over" and "later" or false end
  beginRound(tbl, round, tbl.first, t)
  return true
end

-- COMMIT|id|round|seat|hash
function ON.COMMIT(tbl, from, p, t)
  local w = when(tbl, p)
  if w ~= nil then return w end
  local i = num(p[4], 1, #tbl.seats)
  local s = i and tbl.seats[i]
  if not s or tbl.state ~= "rolling" or s.commit or s.dice < 1 or not owns(tbl, i, from) then return false end
  if type(p[5]) ~= "string" or not p[5]:find("^%x+$") or #p[5] ~= 16 then return false end
  s.commit = p[5]
  if allIn(tbl, "commit") then startBidding(tbl, t) else LD.notify("commit", { table = tbl, seat = i }) end
  return true
end

-- Whether seat i may move now, by the number of its message. A table picked up halfway takes the first move it hears.
local function turnFor(tbl, from, i, seq, t)
  if not (i and seq and owns(tbl, i, from)) then return false end
  if tbl.late and tbl.state ~= "revealing" and tbl.state ~= "showdown" and seq > tbl.seq then
    if tbl.state == "rolling" or i ~= tbl.turn or seq > tbl.seq + 1 then
      tbl.state, tbl.seq = "bidding", seq - 1
      setTurn(tbl, i, t)
    end
  end
  if tbl.state == "rolling" then return "later" end
  if tbl.state ~= "bidding" or seq <= tbl.seq then return false end
  if seq > tbl.seq + 1 then return "later" end
  return i == tbl.turn
end

-- BID|id|round|seat|how many|face|move number
function ON.BID(tbl, from, p, t)
  local w = when(tbl, p)
  if w ~= nil then return w end
  local i, qty, face, seq = num(p[4], 1, #tbl.seats), num(p[5], 1, 999), num(p[6], 1, 6), num(p[7], 1, 9999)
  if not (qty and face) then return false end
  local ok = turnFor(tbl, from, i, seq, t)
  if ok ~= true then return ok end
  if not LD.isValidBid(tbl.bid, qty, face, LD.totalDice(tbl), tbl.wildOnes) then return false end
  tbl.seq = seq
  tbl.bid = { qty = qty, face = face, seat = i }
  tbl.seats[i].lastBid = tbl.bid
  setTurn(tbl, LD.nextAlive(tbl, i), t)
  LD.notify("bid", { table = tbl, bid = tbl.bid })
  return true
end

-- CALL|id|round|seat|liar or exact|move number
function ON.CALL(tbl, from, p, t)
  local w = when(tbl, p)
  if w ~= nil then return w end
  local i, seq, how = num(p[4], 1, #tbl.seats), num(p[6], 1, 9999), p[5]
  if how ~= "liar" and how ~= "exact" then return false end
  local ok = turnFor(tbl, from, i, seq, t)
  if ok ~= true then return ok end
  if not tbl.bid then return false end
  tbl.seq = seq
  tbl.call = { kind = how, seat = i }
  tbl.state, tbl.waitAt, tbl.turnAt, tbl.botAt = "revealing", t, nil, nil
  LD.notify("call", { table = tbl, call = tbl.call })
  return true
end

-- REVEAL|id|round|seat|dice|secret word
function ON.REVEAL(tbl, from, p, t)
  local w = when(tbl, p)
  if w ~= nil then return w end
  local i, dice, nonce = num(p[4], 1, #tbl.seats), list(p[5], 1, 6, LD.START_DICE), p[6]
  local s = i and tbl.seats[i]
  if not (s and dice and nonce) or not owns(tbl, i, from) or s.shown or #dice ~= s.dice then return false end
  if tbl.state == "bidding" or tbl.state == "rolling" then return "later" end
  if tbl.state ~= "revealing" then return false end
  s.hand, s.shown = dice, true
  if s.commit then s.verified = LD.commitHash(tbl.id, tbl.round, i, p[5], nonce) == s.commit end
  if allIn(tbl, "shown") then resolve(tbl, t) else LD.notify("reveal", { table = tbl, seat = i }) end
  return true
end

-- Whether seat i has kept the table waiting to roll or show.
local function quiet(tbl, i, t)
  local s = tbl.seats[i]
  if not s or s.dice < 1 then return false end
  if s.offSince and t - s.offSince >= LD.QUIET_SEC then return true end
  if not tbl.waitAt or t - tbl.waitAt < LD.QUIET_SEC then return false end
  return (tbl.state == "rolling" and not s.commit) or (tbl.state == "revealing" and not s.shown)
end

local function drop(tbl, event)
  if tbl == LD.game then LD.game = nil end
  if tbl == LD.remoteTable then LD.remoteTable = nil end
  LD.notify(event, { table = tbl })
end

-- LEAVE|id|round|seat: a player's own, or the host's for somebody who went quiet (the next in line's, for a quiet host).
-- A round with dice down stops there, with nobody paying: a hand that left can't be counted.
function ON.LEAVE(tbl, from, p, t)
  local i = num(p[4], 1, LD.MAX_SEATS)
  local s = i and tbl.seats[i]
  if not s or s.left then return false end
  local isHost = not s.isBot and DR.sameName(s.full, tbl.host) ~= nil
  local allowed = owns(tbl, i, from) or DR.sameName(from, tbl.host)
    or (isHost and quiet(tbl, i, t) and DR.sameName(from, heir(tbl)))
  if not allowed then return false end
  if tbl.state == "lobby" then
    if isHost then
      drop(tbl, "closed")
      return true
    end
    table.remove(tbl.seats, i)
    LD.notify("seats", { table = tbl, left = s.name })
    return true
  end
  local before, dice, turn = alive(tbl), diceNow(tbl), tbl.turn
  local dealtOut = tbl == LD.game and i == LD.mySeat(tbl)
  if dealtOut then record(tbl, false) end
  s.left, s.dice, s.hand = true, 0, nil
  if isHost then
    -- the regulars' dice were on the host's client
    for _, o in ipairs(tbl.seats) do if o.isBot then o.left, o.dice, o.hand = true, 0, nil end end
    tbl.host = heir(tbl) or tbl.host
  end
  if tbl.state == "over" then
    LD.notify("seats", { table = tbl, left = s.name })
  elseif tbl.state == "rolling" and alive(tbl) > 1 then
    if tbl.seats[tbl.first].dice < 1 then tbl.first = LD.nextAlive(tbl, tbl.first) end
    if before >= 3 and alive(tbl) == 2 then tbl.suddenDeath = true end
    if allIn(tbl, "commit") then startBidding(tbl, t) else LD.notify("seats", { table = tbl, left = s.name }) end
  elseif dice[i] > 0 or isHost then
    local r = tbl.state == "showdown" and tbl.result or { verdict = "void", hands = {}, before = dice, leaver = i }
    closeRound(tbl, r, before, turn or tbl.first, t)
  else
    LD.notify("seats", { table = tbl, left = s.name })
  end
  if dealtOut then
    -- you can still watch it out
    LD.game, LD.remoteTable = nil, tbl
    LD.notify("dealt_out", { table = tbl })
  end
  return true
end

-- NUDGE|id|seat: a ring of the bell for whoever's turn it is.
function ON.NUDGE(tbl, from, p, t)
  local i = num(p[3], 1, #tbl.seats)
  if not i or i ~= tbl.turn or not seatOf(tbl, from) then return false end
  if tbl.nudgedAt and t - tbl.nudgedAt < LD.NUDGE_SEC then return false end
  tbl.nudgedAt = t
  LD.notify("nudge", { table = tbl, seat = i, from = DR.short(from), me = mine(tbl, i) and not tbl.seats[i].isBot })
  return true
end

function ON.CLOSE(tbl, from)
  if not DR.sameName(from, tbl.host) then return false end
  drop(tbl, "closed")
  return true
end

-- JOIN|id|name: heard by everybody, answered by the host.
function ON.JOIN(tbl, from, p, t)
  if not LD.isHost(tbl) then return false end
  if tbl.state == "lobby" and #tbl.seats < LD.MAX_SEATS and not seatOf(tbl, from) then
    local seat = newSeat(from)
    tbl.seats[#tbl.seats + 1] = seat
    if hostMsg(tbl) then
      LD.notify("seats", { table = tbl, joined = seat.name })
    else
      table.remove(tbl.seats) -- no room for the name in one message: the table is full
    end
  end
  announce(tbl)
  return true
end

local follow

-- Tries what came early again, for as long as something in it fits now.
local function drain(tbl, t)
  local again = true
  while again and tbl.later and #tbl.later > 0 do
    again = false
    local keep = tbl.later
    tbl.later = {}
    for _, m in ipairs(keep) do
      local r = again and "later" or ON[m.p[1]](tbl, m.from, m.p, t)
      if r == "later" then tbl.later[#tbl.later + 1] = m elseif r then again = true end
    end
  end
end

-- One message for one table: applied, and whatever it lets this client do next.
local function process(tbl, from, p, t)
  local r = ON[p[1]](tbl, from, p, t)
  if r == "later" then
    tbl.later = tbl.later or {}
    if #tbl.later < 60 then tbl.later[#tbl.later + 1] = { from = from, p = p, at = t } end
    LD.arm()
    return true
  end
  if not r then return false end
  tbl.updatedAt = t
  drain(tbl, t)
  follow(tbl, t)
  return true
end

-- A move of your own (or a regular's): made here, then sent.
local function act(tbl, t, ...)
  local msg = table.concat({ ... }, "|")
  local p = kit.split(msg)
  local r = ON[p[1]](tbl, DR.me(), p, t)
  if r ~= true then return false end
  tbl.updatedAt = t
  send(tbl, msg)
  drain(tbl, t)
  follow(tbl, t)
  return true
end

local function secretWord()
  local t = {}
  for i = 1, 4 do t[i] = ("%04x"):format(random(0, 65535)) end
  return table.concat(t)
end

local function rollHand(n)
  local hand = {}
  for i = 1, n do hand[i] = (LD.rng or random)(6) end
  table.sort(hand)
  return hand
end

-- What this client owes the table without being asked: its hash once a round starts, its dice once a bid is called, and
-- (the host) the table's state for anybody who only just came by.
follow = function(tbl, t)
  if tbl ~= LD.game then return end
  if tbl.untold then
    tbl.untold = nil
    if LD.isHost(tbl) then announce(tbl) end
  end
  if tbl.state == "rolling" then
    for i, s in ipairs(tbl.seats) do
      if s.dice > 0 and not s.commit and mine(tbl, i) then
        s.hand, s.nonce = rollHand(s.dice), secretWord()
        act(tbl, t, "COMMIT", tbl.id, int(tbl.round), int(i), LD.commitHash(tbl.id, tbl.round, i, csv(s.hand), s.nonce))
        return -- act came back through here for the rest
      end
    end
  elseif tbl.state == "revealing" then
    for i, s in ipairs(tbl.seats) do
      if s.dice > 0 and not s.shown and s.hand and mine(tbl, i) then
        act(tbl, t, "REVEAL", tbl.id, int(tbl.round), int(i), csv(s.hand), s.nonce)
        return
      end
    end
  end
end

local function liveRemote(t)
  local rt = LD.remoteTable
  if not rt then return false end
  return t - rt.updatedAt <= (rt.state == "over" and LD.OVER_KEEP or LD.WATCH_KEEP)
end

-- The host's word on a table: a new one to see, a lobby that changed, or (once you asked) your seat at it.
local function onHost(from, p, dist, raw, t)
  local id, flags = p[2], p[3]
  if type(id) ~= "string" or not id:find("^%x+$") or #id > 12 or type(flags) ~= "string" then return false end
  local buyIn, clock, round = num(p[4], 0, LD.MAX_BUYIN), num(p[5], 0, 600), num(p[6], 0, 9999)
  local first, dice = num(p[7], 0, LD.MAX_SEATS), list(p[8], 0, LD.START_DICE, LD.MAX_SEATS)
  if not (buyIn and clock and round and first and dice) or #dice ~= #p - 8 then return false end
  local seats, hosting = {}, false
  for i = 9, #p do
    local bot = p[i]:sub(1, 1) == "~"
    local full = DR.full(bot and p[i]:sub(2) or p[i])
    if not full then return false end
    local s = newSeat(full, bot)
    s.dice = dice[i - 8]
    if not bot and DR.sameName(full, from) then
      hosting, s.full, s.raw = true, from, raw
    end
    seats[#seats + 1] = s
  end
  if not hosting then return false end

  local tbl = LD.game
  if not (tbl and tbl.id == id) then tbl = LD.remoteTable end
  if tbl and tbl.id == id then
    if not DR.sameName(tbl.host, from) then return false end
    -- a table in play goes by its own messages; one you only watch and lost track of starts over from here
    local lost = tbl == LD.remoteTable and round > tbl.round
    if tbl.state ~= "lobby" and not (tbl.state == "over" and round == 0) and not lost then return false end
    if tbl.state == "lobby" and round > 0 and tbl == LD.game then return false end
  else
    if LD.game and LD.inPlay(LD.game) and dist ~= "WHISPER" then return false end
    -- the table you're looking at stays, unless this one asks for you by name
    if liveRemote(t) and LD.remoteTable.state ~= "over" and dist ~= "WHISPER" then return false end
    tbl = newTable(id, from, t)
    LD.remoteTable = tbl
  end
  local known = {}
  for _, s in ipairs(tbl.seats) do known[s.full] = s.raw end
  for _, s in ipairs(seats) do s.raw = s.raw or known[s.full] end
  local grew = #seats > #tbl.seats
  tbl.host, tbl.seats, tbl.updatedAt, tbl.dist = from, seats, t, dist
  tbl.buyIn, tbl.shotClock, tbl.wildOnes = buyIn, clock, flags:find("w", 1, true) ~= nil
  tbl.direct = flags:find("d", 1, true) ~= nil or dist == "WHISPER" or nil
  if round > 0 then
    beginRound(tbl, round, max(1, min(first, #seats)), t)
    tbl.late, tbl.potSeats = true, #seats
  else
    tbl.state, tbl.round, tbl.potSeats, tbl.champion, tbl.result, tbl.bid, tbl.call = "lobby", 0, nil, nil, nil, nil, nil
    tbl.later, tbl.suddenDeath, tbl.recorded, tbl.ledgerRecorded = nil, nil, nil, nil
  end
  local me = LD.mySeat(tbl)
  if tbl == LD.game and not me then
    LD.game, LD.remoteTable = nil, tbl
  elseif tbl == LD.remoteTable and me and tbl.asked and t - tbl.asked <= 30 and tbl.state == "lobby" then
    LD.game, LD.remoteTable = tbl, nil
    LD.notify("seated", { table = tbl })
    return true
  end
  LD.notify("table", { table = tbl, dist = dist, grew = grew })
  return true
end

-- CHAT_MSG_ADDON for "FFLD" (RpChat.lua). Whoever a message speaks for must be who sent it. Never sends chat.
function LD.onAddonMessage(prefix, msg, dist, sender, now)
  if isSecret(prefix) or isSecret(msg) or isSecret(dist) or isSecret(sender) or isSecret(now) then return false end
  if prefix ~= LD.ADDON_PREFIX or type(msg) ~= "string" or msg == "" or #msg > LD.SYNC_MAX_BYTES then return false end
  if msg:find("[%z\1-\31\127]") then return false end
  local from = DR.full(sender)
  if not from or DR.sameName(from, DR.me()) then return false end
  local t = clockOr(now)
  -- the same message by two channels (party and whisper) counts once
  local seen = LD._seen or {}
  LD._seen = seen
  for k, v in pairs(seen) do if t - v.t > 1.5 then seen[k] = nil end end
  local key = from .. "\n" .. msg
  if seen[key] and seen[key].dist ~= dist then return false end
  seen[key] = { t = t, dist = dist }

  local p = kit.split(msg)
  if p[1] == "HOST" then return onHost(from, p, dist, sender, t) end
  if not ON[p[1]] then return false end
  local tbl = LD.game
  if not (tbl and tbl.id == p[2]) then tbl = LD.remoteTable end
  if not (tbl and tbl.id == p[2]) then return false end
  local _, s = seatOf(tbl, from)
  if s then s.raw = sender end
  return process(tbl, from, p, t)
end

-- ---------------------------------------------------------------- your moves --
-- Each returns true, or nil and why not.

LD.BUSY_HELP = "Leave the table you're at first."

-- opts: buyIn (copper), wildOnes, shotClock, invite (a player's name: they hear of it even outside your group and guild).
function LD.host(opts, now)
  opts = opts or {}
  if LD.game and LD.game.state ~= "over" then return nil, LD.BUSY_HELP end
  local t, me = clockOr(now), DR.me()
  if not me then return nil, "Your name isn't known yet: try again in a moment." end
  local tbl = newTable(LD.fnv1a(me .. ":" .. t .. ":" .. random(0, 65535)), me, t)
  tbl.seats[1] = newSeat(me)
  tbl.wildOnes = opts.wildOnes ~= false
  tbl.buyIn = whole(opts.buyIn, 0, LD.MAX_BUYIN) and opts.buyIn or 0
  tbl.shotClock = whole(opts.shotClock, 0, 600) and opts.shotClock or 0
  local invite, chan = DR.full(opts.invite), DR.syncChannel()
  if invite then
    tbl.invite = invite
    local reached
    if chan == "GUILD" then reached = kit.inMyGuild(invite) elseif chan then reached = kit.inMyGroup(invite) end
    if not reached then tbl.direct = true end
  end
  LD.game = tbl
  announce(tbl)
  LD.notify("seated", { table = tbl, hosted = true })
  return tbl
end

local function hostLobby()
  local tbl = LD.game
  return tbl and tbl.state == "lobby" and LD.isHost(tbl) and tbl or nil
end

function LD.setRules(rules, now)
  local tbl = hostLobby()
  if not tbl then return nil, "Only the host sets the rules, before the dice are down." end
  if rules.buyIn ~= nil and whole(rules.buyIn, 0, LD.MAX_BUYIN) then tbl.buyIn = rules.buyIn end
  if rules.shotClock ~= nil and whole(rules.shotClock, 0, 600) then tbl.shotClock = rules.shotClock end
  if rules.wildOnes ~= nil then tbl.wildOnes = rules.wildOnes and true or false end
  tbl.updatedAt = clockOr(now)
  announce(tbl)
  LD.notify("table", { table = tbl })
  return true
end

function LD.addBot(now)
  local tbl = hostLobby()
  if not tbl then return nil, "Host a table first." end
  if #tbl.seats >= LD.MAX_SEATS then return nil, "The table is full." end
  local used = {}
  for _, s in ipairs(tbl.seats) do if s.isBot then used[s.name] = true end end
  for _, name in ipairs(LD.BOTS) do
    if not used[name] then
      tbl.seats[#tbl.seats + 1] = newSeat(name, true)
      announce(tbl)
      LD.notify("seats", { table = tbl, joined = name })
      return true
    end
  end
  return nil, "Every regular is at the table."
end

function LD.clearBots(now)
  local tbl = hostLobby()
  if not tbl then return nil end
  for i = #tbl.seats, 1, -1 do if tbl.seats[i].isBot then table.remove(tbl.seats, i) end end
  announce(tbl)
  LD.notify("seats", { table = tbl })
  return true
end

-- Whether you can sit in at the table you're looking at.
function LD.canSit(tbl)
  return tbl ~= nil and tbl == LD.remoteTable and tbl.state == "lobby" and #tbl.seats < LD.MAX_SEATS
    and not (LD.game and LD.game.state ~= "over")
end

function LD.sit(now)
  local tbl = LD.remoteTable
  if LD.game and LD.game.state ~= "over" then return nil, LD.BUSY_HELP end
  if not tbl then return nil, "No table to sit at." end
  if not LD.canSit(tbl) then return nil, tbl.state == "lobby" and "The table is full." or "They're in the middle of a match." end
  tbl.asked = clockOr(now)
  send(tbl, "JOIN|" .. tbl.id .. "|" .. kit.field(DR.me(), 50, true))
  LD.notify("asked", { table = tbl })
  return true
end

-- The match, or its next round.
function LD.start(now)
  local tbl, t = LD.game, clockOr(now)
  if not tbl then return nil, "No table here." end
  if tbl.state == "lobby" then
    if not LD.isHost(tbl) then return nil, "The host starts the match." end
    if #tbl.seats < 2 then return nil, "It takes two to play. Add a regular, or wait for a friend." end
    local people = 0
    for _, s in ipairs(tbl.seats) do if not s.isBot then people = people + 1 end end
    if people == 1 and DR.syncChannel() == "GUILD" then
      -- a sparring match is nobody else's business: the guild's lists drop it
      send(tbl, "CLOSE|" .. tbl.id)
      tbl.private = true
    end
  elseif tbl.state ~= "showdown" then
    return nil, "The round isn't over."
  end
  return act(tbl, t, "START", tbl.id, int(tbl.round + 1), int(tbl.state == "lobby" and 1 or tbl.first), csv(diceNow(tbl))) or nil
end

-- The host sets a finished table up again, with everybody still there.
function LD.again(now)
  local tbl = LD.game
  if not (tbl and tbl.state == "over" and LD.isHost(tbl)) then return nil end
  for i = #tbl.seats, 1, -1 do
    local s = tbl.seats[i]
    if s.left then table.remove(tbl.seats, i) else
      local fresh = newSeat(s.full, s.isBot)
      fresh.raw = s.raw
      tbl.seats[i] = fresh
    end
  end
  tbl.state, tbl.round, tbl.first, tbl.updatedAt, tbl.private = "lobby", 0, nil, clockOr(now), nil
  tbl.result, tbl.champion, tbl.bid, tbl.call, tbl.later, tbl.suddenDeath, tbl.recorded, tbl.ledgerRecorded, tbl.potSeats = nil, nil, nil, nil, nil, nil, nil, nil, nil
  announce(tbl)
  LD.notify("table", { table = tbl })
  return true
end

function LD.myTurn()
  local tbl = LD.game
  return tbl ~= nil and tbl.state == "bidding" and tbl.turn == LD.mySeat(tbl)
end

function LD.bid(qty, face, now)
  local tbl = LD.game
  if not LD.myTurn() then return nil, "Wait for your turn." end
  if not LD.isValidBid(tbl.bid, qty, face, LD.totalDice(tbl), tbl.wildOnes) then return nil, "Bid higher, or call it." end
  return act(tbl, clockOr(now), "BID", tbl.id, int(tbl.round), int(tbl.turn), int(qty), int(face), int(tbl.seq + 1)) or nil
end

function LD.call(how, now)
  local tbl = LD.game
  if not LD.myTurn() then return nil, "Wait for your turn." end
  if not tbl.bid then return nil, "There's no bid to call." end
  return act(tbl, clockOr(now), "CALL", tbl.id, int(tbl.round), int(tbl.turn), how, int(tbl.seq + 1)) or nil
end

function LD.nudge(now)
  local tbl = LD.game
  if not (tbl and tbl.state == "bidding") or LD.myTurn() then return nil, "Nobody to ring for." end
  return act(tbl, clockOr(now), "NUDGE", tbl.id, int(tbl.turn)) or nil
end

-- The host deals a player out (one who walked away from the keys on their turn).
function LD.dealOut(i, now)
  local tbl = LD.game
  if not LD.isHost(tbl) or i == LD.mySeat(tbl) then return nil end
  local ok = act(tbl, clockOr(now), "LEAVE", tbl.id, int(tbl.round), int(i))
  if ok and tbl.state == "lobby" then announce(tbl) end
  return ok or nil
end

function LD.leave(now)
  local tbl = LD.game
  if not tbl then return nil end
  local t, i = clockOr(now), LD.mySeat(tbl)
  if LD.inPlay(tbl) then record(tbl, false) end
  if tbl.state == "lobby" and LD.isHost(tbl) then
    act(tbl, t, "CLOSE", tbl.id)
  elseif i then
    LD.game = nil -- the table is theirs from here: what's left of it isn't yours to play
    send(tbl, table.concat({ "LEAVE", tbl.id, int(tbl.round), int(i) }, "|"))
  end
  LD.game = nil
  LD.notify("left", { table = tbl })
  return true
end

-- Clears your side of it and tells nobody.
function LD.reset(opts)
  LD.game = nil
  if opts and opts.clearRemote then LD.remoteTable = nil end
  LD.notify("reset", {})
end

-- -------------------------------------------------------------- the regulars --

-- The chance of at least k of n dice matching, each with chance p; and of exactly k.
local function odds(n, k, p)
  local function exactly(j)
    if j < 0 or j > n then return 0 end
    local c = 1
    for a = 1, j do c = c * (n - a + 1) / a end
    return c * p ^ j * (1 - p) ^ (n - j)
  end
  local sum = 0
  for j = max(0, k), n do sum = sum + exactly(j) end
  return min(1, sum), exactly(k)
end

-- What a regular does on their turn: "bid" and what, "liar" or "exact". They know their own dice and guess the rest.
function LD.botDecide(tbl, i)
  local hand, total, wild = tbl.seats[i].hand or {}, LD.totalDice(tbl), tbl.wildOnes
  local hidden = total - #hand
  local function chance(face) return (wild and face ~= 1) and 1 / 3 or 1 / 6 end
  local function own(face) return LD.countMatches({ hand }, face, wild) end
  local function hunch() return (random() - 0.5) * 0.1 end

  if not tbl.bid then
    local face, best = 2, -1
    for f = 1, 6 do
      local n = own(f) + random() * 0.5
      if n > best and (f ~= 1 or not wild) then face, best = f, n end
    end
    local held = own(face) + hidden * chance(face)
    return "bid", kit.clamp(floor(held * (0.5 + random() * 0.4)), 1, total), face
  end

  local pick, value, spare = nil, -1, {}
  for f = 1, 6 do
    local n = LD.minBidForFace(tbl.bid, f, total, wild)
    if n then
      local p = odds(hidden, n - own(f), chance(f))
      -- a bid that's false still stands when the next one doesn't call it
      local v = p + (1 - p) * 0.35 + hunch()
      if p > 0.12 then spare[#spare + 1] = { n, f } end
      if v > value then pick, value = { n, f }, v end
    end
  end
  local holds, exact = odds(hidden, tbl.bid.qty - own(tbl.bid.face), chance(tbl.bid.face))
  local lie = 1 - holds + hunch()
  local spot = exact + (#hand < LD.START_DICE and 0.1 or 0) + hunch()
  if exact >= 0.3 and spot > value and spot > lie then return "exact" end
  if not pick or lie > value then return "liar" end
  if #spare > 1 and random() < 0.12 then pick = spare[random(#spare)] end
  local n, f = pick[1], pick[2]
  if n < total and own(f) + hidden * chance(f) - n >= 2 and random() < 0.35 then n = n + 1 end
  return "bid", n, f
end

local function botMove(tbl, t)
  local i = tbl.turn
  local how, qty, face = LD.botDecide(tbl, i)
  if how == "bid" then
    act(tbl, t, "BID", tbl.id, int(tbl.round), int(i), int(qty), int(face), int(tbl.seq + 1))
  else
    act(tbl, t, "CALL", tbl.id, int(tbl.round), int(i), how, int(tbl.seq + 1))
  end
end

-- -------------------------------------------------------------- what's due --

-- Whether the game says a player in your group is offline: true, false, or nil when it can't tell.
local function offline(full)
  for _, u in ipairs(kit.groupUnits) do
    if kit.boolCall(UnitExists, u) and DR.sameName(DR.unitName(u), full) then
      if type(UnitIsConnected) ~= "function" then return nil end
      local ok, on = pcall(UnitIsConnected, u)
      if not ok or isSecret(on) then return nil end
      return not on
    end
  end
  return nil
end

-- Whether it's on you to deal a quiet player out, and how much longer you give them.
local function warden(tbl)
  if LD.isHost(tbl) then return true, 0 end
  return DR.sameName(heir(tbl), DR.me()) ~= nil, LD.QUIET_HOST
end

-- A client that missed the end of a round is stuck on it. When two others are already on the next one, it goes along.
local function catchUp(tbl, t)
  local start, froms, n = nil, {}, 0
  for _, m in ipairs(tbl.later or {}) do
    if num(m.p[3], 1, 9999) == tbl.round + 1 then
      if not froms[m.from] then froms[m.from], n = true, n + 1 end
      if m.p[1] == "START" and t - m.at >= 3 then start = m end
    end
  end
  if not start or n < 2 or tbl.state == "lobby" then return end
  local first, dice = num(start.p[4], 1, #tbl.seats), list(start.p[5], 0, LD.START_DICE, LD.MAX_SEATS)
  for i, s in ipairs(tbl.seats) do s.dice = s.left and 0 or dice[i] end
  beginRound(tbl, tbl.round + 1, first, t)
  drain(tbl, t)
  follow(tbl, t)
end

function LD.tick(now)
  local t, tbl = clockOr(now), LD.game
  if tbl and t - tbl.updatedAt > LD.GAME_KEEP then
    drop(tbl, "expired")
    tbl = nil
  end
  if tbl and LD.inPlay(tbl) then
    catchUp(tbl, t)
    local on, extra = warden(tbl)
    if on then
      for i, s in ipairs(tbl.seats) do
        if s.dice > 0 and not s.isBot and not mine(tbl, i) then
          s.offSince = offline(s.full) and (s.offSince or t) or nil
          local host = DR.sameName(s.full, tbl.host) ~= nil
          if tbl.state ~= "showdown" and (host or extra == 0) and quiet(tbl, i, t - extra) then
            act(tbl, t, "LEAVE", tbl.id, int(tbl.round), int(i))
          end
        end
      end
    end
    if tbl == LD.game and tbl.state == "bidding" and tbl.botAt and t >= tbl.botAt and LD.isHost(tbl) then botMove(tbl, t) end
  end
  if LD.remoteTable then
    if not liveRemote(t) then drop(LD.remoteTable, "expired") else catchUp(LD.remoteTable, t) end
  end
  LD.arm(t)
end

-- One timer, for the next thing due: a regular's move, a client gone quiet, a table to forget.
function LD.arm(now)
  local after = type(C_Timer) == "table" and C_Timer.After
  if type(after) ~= "function" then return end
  local t, due = clockOr(now), nil
  local function by(at) if at and (not due or at < due) then due = at end end
  for _, tbl in ipairs({ LD.game or false, LD.remoteTable or false }) do
    if tbl then
      if tbl.later and #tbl.later > 0 then by(t + 3) end
      if tbl == LD.game then
        if LD.isHost(tbl) then by(tbl.botAt) end
        if LD.inPlay(tbl) and tbl.state ~= "showdown" and warden(tbl) then
          for _, s in ipairs(tbl.seats) do if not s.isBot and not s.left and not DR.sameName(s.full, DR.me()) then by(t + LD.POLL_SEC) end end
        end
        by(tbl.updatedAt + LD.GAME_KEEP + 1)
      else
        by(tbl.updatedAt + (tbl.state == "over" and LD.OVER_KEEP or LD.WATCH_KEEP) + 1)
      end
    end
  end
  if not due then return end
  due = max(due, t) + 0.02
  if LD.timerDue and LD.timerDue > t and LD.timerDue <= due + 0.01 then return end
  LD.timerDue = due
  pcall(after, due - t, function()
    if LD.timerDue ~= due then return end
    LD.timerDue = nil
    LD.tick()
  end)
end

-- ---------------------------------------------------- saved over a /reload --

function LD.save()
  if type(FantasyForceCharDB) ~= "table" then return end
  LD.restored = true
  FantasyForceCharDB.rpLiarsDice = LD.game and { at = kit.epoch(), clock = clockOr(), game = LD.game } or nil
end

local TIMES = { "updatedAt", "turnAt", "waitAt", "botAt", "roundAt", "nudgedAt", "asked" }
local STATES = { lobby = true, rolling = true, bidding = true, revealing = true, showdown = true, over = true }

function LD.restore(now)
  if LD.restored or type(FantasyForceCharDB) ~= "table" then return false end
  LD.restored = true
  local kept, e, t = FantasyForceCharDB.rpLiarsDice, kit.epoch(), clockOr(now)
  local g = type(kept) == "table" and kept.game or nil
  if type(g) ~= "table" or not e or type(kept.at) ~= "number" or type(kept.clock) ~= "number" or e - kept.at > LD.RELOAD_KEEP
    or not STATES[g.state] or type(g.seats) ~= "table" or type(g.id) ~= "string" or type(g.host) ~= "string"
    or not whole(g.round, 0, 9999) or type(g.updatedAt) ~= "number" then
    FantasyForceCharDB.rpLiarsDice = nil
    return false
  end
  for _, s in ipairs(g.seats) do
    if type(s) ~= "table" or type(s.full) ~= "string" or type(s.name) ~= "string" or not whole(s.dice, 0, LD.START_DICE) then
      FantasyForceCharDB.rpLiarsDice = nil
      return false
    end
  end
  -- the game's clock can start over between the two
  local shift = t - max(0, e - kept.at) - kept.clock
  for _, k in ipairs(TIMES) do if type(g[k]) == "number" then g[k] = g[k] + shift end end
  g.later = nil
  LD.game = g
  LD.notify("restored", { table = g })
  follow(g, t)
  return true
end

pcall(LD.registerPrefix)
if type(CreateFrame) == "function" then
  local ok, f = pcall(CreateFrame, "Frame")
  if ok and f and f.RegisterEvent and f.SetScript then
    pcall(f.RegisterEvent, f, "ADDON_LOADED")
    pcall(f.RegisterEvent, f, "PLAYER_LOGIN")
    f:SetScript("OnEvent", function(self, event, name)
      if event == "ADDON_LOADED" and name ~= "FantasyForce" then return end
      pcall(LD.registerPrefix)
      -- your name is known from PLAYER_LOGIN on, and the table needs it to tell your seat
      if event == "PLAYER_LOGIN" then
        pcall(LD.restore)
        pcall(self.UnregisterAllEvents, self)
      end
    end)
  end
end

-- ------------------------------------------------------------ who hears of it --

-- Whether anybody at the table is in your group and close by.
function LD.isNearby(tbl)
  for _, s in ipairs(tbl.seats) do
    if not s.isBot and not s.left and DR.isNearbyGroup(s.full) then return true end
  end
  return false
end

function LD.isSocial()
  return not (type(FantasyForceCharDB) == "table" and FantasyForceCharDB.rpLiarsDiceSocial == false)
end
function LD.setSocial(on)
  if type(FantasyForceCharDB) == "table" then FantasyForceCharDB.rpLiarsDiceSocial = on and true or false end
  LD.notify("social", {})
  return on and true or false
end

-- One line on the table, for /rp dice status.
function LD.statusText()
  local tbl = LD.current()
  if not tbl then return "[Liar's Dice] No table. /rp dice host [buy-in] opens one." end
  local head = "[Liar's Dice] " .. tostring(DR.short(tbl.host)) .. "'s table: "
  local _, pot = LD.pot(tbl)
  pot = pot and (", " .. pot) or ""
  if tbl.state == "lobby" then return head .. #tbl.seats .. " of " .. LD.MAX_SEATS .. " seated" .. pot .. "." end
  if tbl.state == "over" then return head .. tbl.seats[tbl.champion or 1].name .. " is the champion" .. pot .. "." end
  local line = head .. "round " .. tbl.round .. ", " .. LD.totalDice(tbl) .. " dice left" .. pot
  if tbl.bid then line = line .. ", " .. tbl.seats[tbl.bid.seat].name .. " bid " .. LD.bidText(tbl.bid) end
  if tbl.turn then line = line .. ", " .. (LD.myTurn() and "your" or tbl.seats[tbl.turn].name .. "'s") .. " turn" end
  return line .. "."
end

-- /rp dice <rest>: { cmd = "ui" | "social" | "leave" | "status" | "say" | "host" | "bad", buyIn, why }
local VERBS = { [""] = "ui", ui = "ui", table = "ui", open = "ui", social = "social", watch = "social", leave = "leave", reset = "leave",
  stop = "leave", cancel = "leave", status = "status", say = "say", speak = "say", host = "host", sit = "sit", join = "sit",
  help = "bad" }
LD.HELP = "Try /rp dice, or /rp dice host [buy-in], sit, say, watch, leave or status."
function LD.parseArgs(rest)
  local word, more = (type(rest) == "string" and rest or ""):match("^%s*(%S*)%s*(.-)%s*$")
  local cmd = VERBS[string.lower(word)]
  if not cmd or cmd == "bad" then return { cmd = "bad", why = LD.HELP } end
  if cmd ~= "host" then return { cmd = cmd } end
  local copper, unclear = DR.parseStake(more)
  if unclear or copper > LD.MAX_BUYIN then return { cmd = "bad", why = DR.STAKE_HELP } end
  return { cmd = "host", buyIn = copper }
end

-- ------------------------------------------------------------ thirteen voices --
-- 7 moments x 13 voices x 2 lines (a spoken one, an emote with its words in quotes). Plain ASCII, no he or she.
-- {opponent}, {bid} and {pot} go in after the accent, so no name or number is ever mangled.

LD.VOICES = DR.VOICES

local function L(say, sayAnim, emote, emoteAnim)
  return { { "say", say, sayAnim }, { "emote", emote, emoteAnim } }
end

LD.POOLS = {
  host = {
    honorable = L("A seat and five dice for any honest player. Liar's Dice, for {pot}!", "SALUTE",
      "sets a leather cup on the table and stands back from it. \"Liar's Dice for {pot}. Lie well, and pay your debts.\"", "BOW"),
    boisterous = L("LIAR'S DICE! Five bones, one cup, no shame! {pot} on the table!", "ROAR",
      "slams a dice cup down hard enough to spill three drinks. \"Who wants to lose at Liar's Dice? Playing for {pot}!\"", "CHEER"),
    mystic = L("The cups are waiting, and they already know who will lie. Liar's Dice for {pot}.", "NOD",
      "passes a hand slowly over an upturned cup. \"Sit. The bones have a secret, and {pot} for whoever hears it.\"", "POINT"),
    spiritual = L("Come, share a table and a few harmless lies! Liar's Dice for {pot}.", "WAVE",
      "blesses the dice with a quick word and a grin. \"May {spirits} forgive our fibs. Liar's Dice for {pot}!\"", "BOW"),
    cunning = L("Liar's Dice, for {pot}. I never bluff. Ask anyone I have paid to say so.", "CHUCKLE",
      "rolls a skull die across the knuckles and lets it vanish. \"Pull up a chair. {pot}, and you may even keep your boots.\"", "WAVE"),
    grim = L("Five dice each. Lose them all and you are done. Liar's Dice, for {pot}.", "NOD",
      "turns a cup over on the table without a word, then two. \"Liar's Dice. {pot}. Sit or do not.\"", "POINT"),
    jovial = L("Who is up for Liar's Dice? Playing for {pot}, and I am a terrible liar!", "WAVE",
      "drums on a dice cup with two fingers. \"Come on, one round of Liar's Dice for {pot}! Fine, five rounds.\"", "CHEER"),
    explorer = L("I learned this one in a harbor tavern. Liar's Dice for {pot}, who will chart it with me?", "WAVE",
      "unrolls a worn felt mat and sets out the cups. \"Every port plays Liar's Dice. Here it goes for {pot}!\"", "POINT"),
    refined = L("A civilized evening of lying to one another, perhaps? Liar's Dice, for {pot}.", "BOW",
      "aligns the cups with great care. \"Liar's Dice, for {pot}. Do try to deceive me with some style.\"", "SALUTE"),
    eccentric = L("The little cubes are lonely! Liar's Dice for {pot}, and no feeding the skulls!", "CHUCKLE",
      "whispers into a dice cup and nods at the answer. \"They say yes! Liar's Dice for {pot}!\"", "DANCE"),
    zealous = L("Let falsehood be dragged into the light! Liar's Dice for {pot}, step forward!", "SALUTE",
      "plants both hands on the table. \"Every lie told here will be judged! Liar's Dice for {pot}!\"", "ROAR"),
    grizzled = L("Pull up a stool. Liar's Dice, {pot}, same rules as last war.", "NOD",
      "blows the dust out of an old dice cup. \"Been beating fresh faces at this for years. {pot}. Who is next?\"", "WAVE"),
    humble = L("If anyone has a moment, there is room for Liar's Dice. Just {pot}, nothing fancy.", "WAVE",
      "wipes the table and sets out the cups. \"Room for a few more at Liar's Dice, if you like. For {pot}.\"", "BOW"),
  },
  bid = {
    honorable = L("I say there are {bid}, and I will stand by it.", "NOD",
      "rests a hand on the cup. \"{bid}. You have my word, for what it is worth in this game.\"", "SALUTE"),
    boisterous = L("{bid}! HA! Go on, tell me I am wrong!", "ROAR",
      "pounds the table so the cups jump. \"{bid}! And I dare you to go higher!\"", "FLEX"),
    mystic = L("I see {bid} in the dark beneath the leather.", "NOD",
      "closes both eyes and tilts an ear to the cup. \"{bid}. The bones speak plainly tonight.\"", "POINT"),
    spiritual = L("With a hopeful heart, I say {bid}!", "BOW",
      "looks up, then down at the cup, then up again. \"{bid}, if {spirits} are kind!\"", "NOD"),
    cunning = L("{bid}. Would this face lie to you?", "CHUCKLE",
      "peeks under the cup and smiles far too warmly. \"{bid}. Easy. Do go on.\"", "WAVE"),
    grim = L("{bid}. Your move.", "NOD",
      "does not look at the dice. \"{bid}. Somebody pays for it soon.\"", "POINT"),
    jovial = L("Oh, I like this one! {bid}!", "CHEER",
      "peeks, giggles and covers it up fast. \"{bid}! That was my honest face, by the way!\"", "LAUGH"),
    explorer = L("By my reckoning there are {bid} on this table.", "POINT",
      "sketches a quick sum on the tabletop with a finger. \"All signs lead to {bid}!\"", "NOD"),
    refined = L("I should think {bid}. Do keep up.", "NOD",
      "lifts the edge of the cup with one finger and lowers it again. \"{bid}, naturally.\"", "BOW"),
    eccentric = L("The big one says {bid}, and the small one never lies!", "CHUCKLE",
      "holds a short argument with the cup and loses. \"Fine, fine! {bid}!\"", "SHY"),
    zealous = L("I declare {bid}, and I do not waver!", "SALUTE",
      "raises the cup a finger's width and slams it home. \"{bid}! Doubt me at your peril!\"", "ROAR"),
    grizzled = L("Seen worse hands win wars. {bid}.", "NOD",
      "grunts at the dice and lets the cup drop. \"{bid}. Been here before.\"", "CHUCKLE"),
    humble = L("I may well be wrong, but I will say {bid}.", "SHY",
      "checks the dice twice to be sure. \"Would {bid} be all right?\"", "NOD"),
  },
  liar = {
    honorable = L("I cannot let that stand, {opponent}. {bid}? You are lying.", "POINT",
      "meets {opponent}'s gaze across the table. \"With respect, {opponent}: LIAR! There are not {bid} here.\"", "NO"),
    boisterous = L("LIAR! {opponent}, there is no way there are {bid}!", "ROAR",
      "leaps up and knocks the stool over. \"LIAR! {bid}?! Show us, {opponent}!\"", "POINT"),
    mystic = L("The bones shudder at your words, {opponent}. {bid} is a lie.", "NO",
      "lets a long silence settle on {opponent}. \"A lie. I felt {bid} fade as you spoke it.\"", "POINT"),
    spiritual = L("Oh, {opponent}. {spirits} heard that one. Liar!", "NO",
      "shakes a gentle finger at {opponent}. \"{bid}? Confess, and lift the cup!\"", "LAUGH"),
    cunning = L("I know a lie when I hear one, {opponent}. I sell them. {bid}? Liar.", "CHUCKLE",
      "leans in close to {opponent}. \"Nice try. {bid}? Liar. Cups up.\"", "POINT"),
    grim = L("Liar. Lift the cup, {opponent}.", "POINT",
      "stares {opponent} down. \"{bid}. No. Cups up.\"", "NO"),
    jovial = L("Ooh, {opponent}, your nose twitched! {bid}? LIAR!", "LAUGH",
      "gasps with great delight at {opponent}. \"Liar, liar! There are never {bid}!\"", "POINT"),
    explorer = L("That does not match any map I know, {opponent}. {bid}? Liar!", "POINT",
      "squints at {opponent} as if at a far coast. \"No land there! {bid} is a lie!\"", "NO"),
    refined = L("How charming, {opponent}. {bid}? You are lying, of course.", "NO",
      "sets a glass down with a soft click. \"{opponent}, dear liar. Let us see these {bid}.\"", "CHUCKLE"),
    eccentric = L("My skull die is laughing at you, {opponent}! {bid}? LIAR!", "LAUGH",
      "points at {opponent}, then at the cup, then at the ceiling. \"Liar! {bid} do not even live here!\"", "CHICKEN"),
    zealous = L("FALSEHOOD! {opponent}, answer for your {bid}!", "ROAR",
      "thrusts a finger at {opponent}. \"LIAR! Lift the cup and be judged!\"", "POINT"),
    grizzled = L("Heard better lies from kobolds, {opponent}. {bid}? Liar.", "NO",
      "snorts into a mug. \"{bid}, says {opponent}. Liar. Cups up.\"", "CHUCKLE"),
    humble = L("Sorry, {opponent}, I do not think there are {bid}. Liar?", "SHY",
      "raises a hand rather quietly. \"I am so sorry, {opponent}. I think that is a lie.\"", "NO"),
  },
  exact = {
    honorable = L("You speak true, {opponent}, and to the die: exactly {bid}. Spot on!", "SALUTE",
      "nods slowly at {opponent}. \"Not one more and not one less than {bid}. Spot on.\"", "NOD"),
    boisterous = L("SPOT ON! Exactly {bid}! Count them and weep!", "ROAR",
      "throws both arms wide. \"{bid}, to the very last die! SPOT ON!\"", "FLEX"),
    mystic = L("The count is whole. {bid}, no more. Spot on.", "NOD",
      "draws a perfect circle on the felt. \"{bid}. Exactly. It was always so.\"", "BOW"),
    spiritual = L("I have faith in {bid} exactly! Spot on!", "CHEER",
      "clasps both hands together. \"Let it be {bid}, and not a die more! Spot on!\"", "KNEEL"),
    cunning = L("{bid}, {opponent}. Exactly that. I counted while you were busy smiling.", "CHUCKLE",
      "taps the table once for each die. \"Spot on, {opponent}. {bid}. Lift them.\"", "POINT"),
    grim = L("Exactly {bid}. Spot on.", "NOD",
      "folds both arms. \"Spot on. {bid}. Count.\"", "POINT"),
    jovial = L("I have a silly feeling it is exactly {bid}. Spot on!", "CHEER",
      "bounces on the stool. \"Spot on! It is {bid}, it has to be {bid}!\"", "DANCE"),
    explorer = L("X marks the spot: exactly {bid}!", "POINT",
      "jabs a finger down on the felt. \"Here lies the treasure! {bid}, spot on!\"", "CHEER"),
    refined = L("Precisely {bid}. One does so enjoy precision. Spot on.", "BOW",
      "adjusts a cuff. \"Exactly {bid}, {opponent}. Shall we count together?\"", "NOD"),
    eccentric = L("{bid}! Exactly! The cup told me, and the cup owes me a favor!", "CHUCKLE",
      "counts on fingers, then on somebody else's. \"Spot on! {bid}!\"", "DANCE"),
    zealous = L("I stake my honor on it: exactly {bid}! Spot on!", "SALUTE",
      "strikes the table with an open palm. \"{bid}! Exactly! Let the cups bear witness!\"", "FLEX"),
    grizzled = L("Do this long enough and you smell it. Exactly {bid}. Spot on.", "NOD",
      "scratches at an old scar. \"{bid}, on the nose. Spot on.\"", "CHUCKLE"),
    humble = L("It might just be exactly {bid}. Spot on, I hope?", "SHY",
      "winces and pushes a finger forward. \"Spot on? Exactly {bid}? Oh, I hope so.\"", "BEG"),
  },
  win = {
    honorable = L("Well lied, all of you. An honor to take {pot} from such a table.", "SALUTE",
      "stands and salutes each empty cup in turn. \"A fine match. I will wear {pot} with pride.\"", "BOW"),
    boisterous = L("LAST CUP STANDING! {pot} is MINE! Drinks! DRINKS!", "ROAR",
      "climbs onto the table with the cup held high. \"CHAMPION OF LIARS! Hand over {pot}!\"", "FLEX"),
    mystic = L("The last die speaks for me. {pot} finds its way home.", "NOD",
      "gathers the skull dice into one palm. \"It was written. All but {pot}, which I had to win.\"", "BOW"),
    spiritual = L("Praise {spirits}, and thank you all for the game! {pot}, imagine that!", "CHEER",
      "bows deeply to the whole table. \"A blessed run of the bones! {pot}, and good company besides.\"", "THANK"),
    cunning = L("Honesty pays, friends. So does whatever I was doing. {pot}, please.", "LAUGH",
      "stacks everyone's dice into a neat little tower. \"And that is {pot}. Always a pleasure.\"", "CHUCKLE"),
    grim = L("Everyone lies. I lie longer. {pot}.", "NOD",
      "turns the last cup upright. \"Done. {pot}.\"", "SALUTE"),
    jovial = L("I won?! I WON! {pot}! I was sure I was out ages ago!", "DANCE",
      "hugs the dice cup like an old friend. \"{pot}! We did it, little cup!\"", "CHEER"),
    explorer = L("Land ho! {pot}, claimed at last!", "CHEER",
      "plants a tiny flag in the dice. \"I claim this table, and {pot} with it!\"", "SALUTE"),
    refined = L("A pleasure, as ever, to be the finest liar in the room. {pot}, if you please.", "BOW",
      "collects the dice with perfect calm. \"{pot}. You all lied beautifully. Nearly.\"", "APPLAUD"),
    eccentric = L("The cubes have chosen their ruler! Bring me {pot} and a tiny crown!", "DANCE",
      "places a die on top of the head like a crown. \"All hail! {pot} for the realm!\"", "LAUGH"),
    zealous = L("Truth wins out! Well, mostly truth. {pot} is mine!", "ROAR",
      "lifts the cup like a relic. \"VICTORY! {pot}, by conviction alone!\"", "SALUTE"),
    grizzled = L("Old dogs, old tricks. I will take {pot}.", "CHUCKLE",
      "drains a mug and rakes the dice in. \"{pot}. Told you I had been here before.\"", "NOD"),
    humble = L("Oh! Thank you, everyone. I hardly deserve {pot}.", "SHY",
      "looks round for whoever really won. \"Me? {pot}? You all played so well.\"", "THANK"),
  },
  lose = {
    honorable = L("Beaten fairly by {opponent}. I pay what I owe.", "SALUTE",
      "sets an empty cup before {opponent}. \"Well played. My debt is good.\"", "BOW"),
    boisterous = L("BAH! {opponent}, you magnificent liar! I am OUT!", "LAUGH",
      "throws the empty cup over one shoulder. \"Not one die left! Curse you, {opponent}!\"", "ROAR"),
    mystic = L("My cup is empty, and so are my visions. The table is yours, {opponent}.", "NOD",
      "watches the last die fade. \"I did not foresee that, {opponent}.\"", "BOW"),
    spiritual = L("The bones are gone, but the fun was not! Bless you, {opponent}.", "BOW",
      "lets go of the cup with a peaceful sigh. \"{spirits} favor you tonight, {opponent}.\"", "APPLAUD"),
    cunning = L("Robbed! By {opponent}! I am almost proud.", "CHUCKLE",
      "pats every pocket and finds nothing. \"Cleaned out. Teach me that one, {opponent}.\"", "CRY"),
    grim = L("No dice left. So be it, {opponent}.", "NOD",
      "slides the empty cup away. \"That is that. Yours, {opponent}.\"", "SALUTE"),
    jovial = L("And there goes my last one! You got me, {opponent}!", "LAUGH",
      "peers into the empty cup, then shakes it to be sure. \"Hello? Anyone? Fine, {opponent}, fine!\"", "CRY"),
    explorer = L("Shipwrecked! {opponent} has my last die.", "CHUCKLE",
      "mimes a slowly sinking ship. \"Lost with all hands. Fair winds, {opponent}!\"", "WAVE"),
    refined = L("How very embarrassing. The evening is yours, {opponent}.", "BOW",
      "turns the empty cup upside down with dignity. \"I shall deny this ever happened, {opponent}.\"", "NOD"),
    eccentric = L("My dice ran away! {opponent}, did you leave the door open?", "CRY",
      "searches under the table on hands and knees. \"Come back! {opponent} did not mean it!\"", "BEG"),
    zealous = L("I fall, but I do not kneel! Well fought, {opponent}!", "SALUTE",
      "breaks into fierce applause. \"A worthy foe! {opponent}, the table is yours!\"", "APPLAUD"),
    grizzled = L("Cannot win them all. Drink is on me, {opponent}.", "NOD",
      "tosses the empty cup to {opponent}. \"Keep it. It never liked me.\"", "CHUCKLE"),
    humble = L("That was my last one. Thank you for the game, {opponent}!", "THANK",
      "claps softly for {opponent}. \"You earned it. Really.\"", "APPLAUD"),
  },
  shatter = {
    honorable = L("A die lost, and fairly so. On with it.", "NOD",
      "sweeps up the broken bone without complaint. \"The price of a bold word.\"", "SALUTE"),
    boisterous = L("MY DIE! That one was my FAVORITE!", "CRY",
      "howls at the splinters on the felt. \"You will pay for that one! ALL of you!\"", "ROAR"),
    mystic = L("One voice under the cup falls silent.", "NOD",
      "gathers the shards into a small pattern. \"It broke along the truth.\"", "BOW"),
    spiritual = L("Go in peace, little die.", "BOW",
      "holds a moment of silence for the splinters. \"It served {spirits} well.\"", "KNEEL"),
    cunning = L("I never needed that one. That one was a spy.", "CHUCKLE",
      "flicks the splinters off the table. \"All part of the plan. A later part.\"", "NOD"),
    grim = L("One less.", "NOD",
      "watches the die crack and says nothing for a while. \"They all go in the end.\"", "SALUTE"),
    jovial = L("Aww, not the little one! Ah well, more room in the cup!", "LAUGH",
      "gives the broken die a tiny funeral. \"It was so young! Two rounds!\"", "CRY"),
    explorer = L("Overboard! We have a die overboard!", "WAVE",
      "makes a careful note in a small book. \"Lost a die in unknown waters.\"", "NOD"),
    refined = L("That was imported.", "SHY",
      "brushes a splinter from one sleeve. \"No matter. One has others.\"", "NOD"),
    eccentric = L("It is not broken! It is TWO dice now! No? No.", "CRY",
      "tries to stick the halves together with ale. \"Hold still, I am helping!\"", "CHUCKLE"),
    zealous = L("A sacrifice! It shall not be in vain!", "SALUTE",
      "raises the shards to the rafters. \"The rest of the cup will avenge it!\"", "ROAR"),
    grizzled = L("Lost teeth that hurt more than that.", "CHUCKLE",
      "nudges the shards aside with a thumb. \"Still got enough to beat you with.\"", "FLEX"),
    humble = L("My mistake. I will do better with the rest.", "SHY",
      "tidies the splinters into a little pile. \"Sorry, small one.\"", "BOW"),
  },
}

-- What the lines put in: who you're talking to, the bid, and what's played for.
local function lineWords(ctx)
  local tbl, words = LD.current(), {}
  if tbl then
    local copper = LD.pot(tbl)
    if copper > 0 then words.pot = tbl.state == "lobby" and (DR.money(tbl.buyIn) .. " a seat") or DR.money(copper) end
    if tbl.bid then words.bid = LD.bidText(tbl.bid) end
    local r = tbl.result
    local other = tbl.champion or r and r.bidder or tbl.bid and tbl.bid.seat
    if other and tbl == LD.game and other == LD.mySeat(tbl) then other = r and r.caller or tbl.turn end
    if other and tbl.seats[other] then words.opponent = tbl.seats[other].name end
  end
  for k, v in pairs(ctx or {}) do words[k] = v end
  return { opponent = words.opponent or "friend", bid = words.bid or "a bold bid", pot = words.pot or "bragging rights" }
end

-- One line for a moment (LD.POOLS' keys), in who's voice (yours, when not given), its words from the table or ctx.
function LD.pickLine(kind, ctx, who, db, rng, opts)
  local byVoice = LD.POOLS[kind]
  if not who and type(ns.rp) == "table" and type(ns.rp.who) == "function" then who = ns.rp.who() end
  local lines = DR.renderPool(byVoice, who, kind, lineWords(ctx))
  -- a line or a sentence that opens with the bid ("seven 4s. Your move.")
  for _, l in ipairs(lines) do
    local text = l.text:gsub("[%.!%?] %l", string.upper):gsub("\"%l", string.upper)
    l.text = l.kind == "say" and text:gsub("^%l", string.upper) or text
  end
  return DR.pickLine(lines, byVoice, who, "@liarsdice:" .. tostring(kind), db, rng, opts)
end

-- The moment your next line is about.
function LD.lineKind()
  local tbl = LD.game
  local me = LD.mySeat(tbl)
  if not me or tbl.state == "lobby" then return "host" end
  if tbl.champion then return tbl.champion == me and "win" or "lose" end
  if tbl.seats[me].dice == 0 then return "lose" end
  if tbl.call and tbl.call.seat == me and tbl.state == "revealing" then return tbl.call.kind end
  if tbl.state == "showdown" and tbl.result then
    if tbl.result.loser == me then return "shatter" end
    if tbl.call and tbl.call.seat == me then return tbl.call.kind end
  end
  return "bid"
end

return LD
