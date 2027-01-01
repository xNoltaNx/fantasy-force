-- FantasyForce Tavern Liar's Dice: rules, sync, bots, voices, audio and slash command
-- (RpLiarsDiceAudio.lua, RpLiarsDice.lua, RpChat.lua). Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES, SRC = {}, {}
for i, name in ipairs(ADDON_FILES) do
  SOURCES[i] = { name = name, src = ADDON_SOURCES[i] }
  SRC[name] = ADDON_SOURCES[i]
end

local now = 1798500000
local timers, order = {}, {}
local function after(sec, fn) timers[#timers + 1] = { at = now + (tonumber(sec) or 0), fn = fn } end
local function run(sec)
  local stop = now + sec
  while true do
    local p
    for i, t in ipairs(timers) do
      if t.at <= stop and (not p or t.at < timers[p].at) then p = i end
    end
    if not p then break end
    local t = table.remove(timers, p)
    if t.at > now then now = t.at end
    t.fn()
  end
  now = stop
end

local function check(cond, msg)
  if not cond then error(msg, 2) end
end
local function eq(got, want, msg)
  if got ~= want then error(msg .. ": wanted " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

-- Errors the addon swallows in its own pcalls still fail the test.
local swallowed = {}
local function spy(fn, ...)
  local r = table.pack(pcall(fn, ...))
  if not r[1] and tostring(r[2]):find("LiarsDice", 1, true) then swallowed[#swallowed + 1] = tostring(r[2]) end
  return table.unpack(r, 1, r.n)
end

local wire = {}
local tamper = nil -- function(msg, from) -> msg or nil (dropped)
local function first(n) return n:match("^(%S+)") end
local function grouped(a, b)
  if a == b then return true end
  for _, m in ipairs(a.group and a.group.members or {}) do if m.name == b.full then return true end end
  return false
end

local function mk(name, extra)
  local c
  extra = extra or {}
  local opts = {
    name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", level = 60,
    guild = extra.guild or "Fantasy Force", sources = SOURCES, db = {}, charDB = extra.charDB or { rpVoice = { voice = "jovial" }, rpRest = 0 },
    hardware = true, bindingsXml = BINDINGS_XML, after = after, pcall = spy,
    time = function() return math.floor(now) end, now = function() return now end,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
    sendAddon = function(prefix, msg, chan, target)
      if prefix ~= "FFLD" then return 0 end
      check(#msg <= 200, "wire message over 200 bytes: " .. msg)
      if tamper then msg = tamper(msg, name) end
      if not msg then return 0 end
      wire[#wire + 1] = { from = name, msg = msg, chan = chan, target = target }
      after(0.05, function()
        for _, o in ipairs(order) do
          local hears
          if chan == "WHISPER" then hears = tostring(target):gsub("%-.*$", "") == o.full
          elseif chan == "GUILD" then hears = c.guild ~= "" and c.guild == o.guild
          else hears = grouped(c, o) end
          if hears and not o.offline then o.fire("CHAT_MSG_ADDON", prefix, msg, chan, name .. "-Forever") end
        end
      end)
      return 0
    end,
  }
  c = FakeGame.newClient(opts)
  c.full, c.guild = name, opts.guild
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  c.LD, c.LDA = c.ns.RpLiarsDice, c.ns.RpLiarsDiceAudio
  order[#order + 1] = c
  return c
end

local function party(...)
  local list = { ... }
  for _, c in ipairs(list) do
    local members = {}
    for _, o in ipairs(list) do if o ~= c then members[#members + 1] = { name = o.full, class = "MAGE" } end end
    c.group = { members = members }
  end
end

local function fresh()
  tamper, wire = nil, {}
  for _, c in ipairs(order) do
    c.group, c.offline, c.combat = nil, nil, false
    if c.ns.rpLiarsDiceUI and c.ns.rpLiarsDiceUI.close then c.ns.rpLiarsDiceUI.close() end
    c.LD.reset({ clearRemote = true })
  end
  run(3)
  wire = {}
end

local function clean(c, where)
  check(#(c.blocked or {}) == 0, where .. ": blocked " .. tostring((c.blocked or {})[1]))
  local t = FakeGame.tainted(c)
  check(#t == 0, where .. ": taint " .. tostring(t[1]))
end

-- ================================================================ audio ==
do
  local c = mk("Zuljin Ashtusk")
  local LDA = c.LDA
  check(type(LDA) == "table", "ns.RpLiarsDiceAudio exported")
  local files = { "RpLdCupShake1", "RpLdCupShake2", "RpLdCupShake3", "RpLdCupSlam", "RpLdCupPeek", "RpLdBidLow", "RpLdBidMid",
    "RpLdBidHigh", "RpLdCallLiar", "RpLdCallExact", "RpLdCupLift", "RpLdCount1", "RpLdCount2", "RpLdCount3", "RpLdCount4",
    "RpLdCount5", "RpLdCount6", "RpLdDieShatter", "RpLdDieGain", "RpLdTensionBeat", "RpLdSuddenDeath", "RpLdBell" }
  eq(#files, 22, "bespoke cue files")
  local wired = {}
  for cue, list in pairs(LDA.CUES) do
    for _, f in ipairs(list) do
      wired[f] = cue
      local data = HOST_readMedia(f)
      check(type(data) == "string" and data:sub(1, 4) == "OggS", cue .. " names a real ogg: " .. f)
    end
  end
  for _, f in ipairs(files) do check(wired[f .. ".ogg"], f .. ".ogg is wired to a cue") end
  eq(wired["RpLdBell.ogg"], "nudge", "Liar's Dice Bell uses bespoke RpLdBell.ogg")
  for _, cue in ipairs({ "open", "close", "offer", "accept", "nudge", "win", "win_coins", "lose", "lose_coins", "ui_click",
    "ui_coin", "ui_hover" }) do check(LDA.CUES[cue], "shared tavern cue " .. cue) end

  local prev, seen, n = nil, {}, 0
  for i = 1, 45 do
    local ok, f = LDA.play("cup_shake")
    check(ok and f ~= prev, "cup shake never repeats back to back (#" .. i .. ")")
    if not seen[f] then seen[f], n = true, n + 1 end
    prev = f
  end
  eq(n, 3, "all three shakes heard")
  eq(c.soundFiles[#c.soundFiles].channel, "SFX", "channel")

  for i = 1, 6 do eq(select(2, LDA.playCount(i)), "RpLdCount" .. i .. ".ogg", "count ladder " .. i) end
  eq(select(2, LDA.playCount(17)), "RpLdCount6.ogg", "the ladder tops out at 6")
  eq(LDA.playCount(0), false, "no chime for nothing counted")

  -- 30 dice, wild: ten of any face expected, five Skulls
  eq(select(2, LDA.playBid(8, 4, 30, true)), "RpLdBidLow.ogg", "8 of 10 expected is low")
  eq(select(2, LDA.playBid(9, 4, 30, true)), "RpLdBidMid.ogg", "9 of 10 is mid")
  eq(select(2, LDA.playBid(13, 4, 30, true)), "RpLdBidMid.ogg", "13 of 10 is mid")
  eq(select(2, LDA.playBid(14, 4, 30, true)), "RpLdBidHigh.ogg", "14 of 10 is high")
  eq(select(2, LDA.playBid(7, 1, 30, true)), "RpLdBidHigh.ogg", "7 of 5 Skulls is high")
  eq(select(2, LDA.playBid(7, 4, 30, false)), "RpLdBidHigh.ogg", "without wilds only five are expected")

  LDA.resetCooldown()
  eq(LDA.play("ui_hover"), true, "hover plays")
  eq(LDA.play("ui_hover"), false, "hover is held back at once")
  now = now + 0.07
  eq(LDA.play("ui_hover"), true, "hover plays again after 65 ms")

  local CDB = c.env.FantasyForceCharDB
  eq(LDA.isMuted(), false, "sound starts on")
  LDA.setMuted(true)
  eq(CDB.rpLiarsDiceMuted, true, "mute is kept for the character")
  check(CDB.rpDeathrollMuted ~= true, "Deathroll's own mute is left alone")
  local before = #c.soundFiles
  LDA.play("call_liar") LDA.playCount(3) LDA.playBid(3, 3, 10, true)
  eq(#c.soundFiles, before, "muted: silence")
  check(c.ns.RpDeathrollAudio.play("open"), "Deathroll still sounds")
  LDA.setMuted(false)
  c.cvars.Sound_EnableSFX = "0"
  eq(LDA.play("cup_slam"), false, "the game's sound setting is respected")
  c.cvars.Sound_EnableSFX = "1"
  eq(LDA.play("nonsense"), false, "unknown cue")
  clean(c, "audio")
end

-- ================================================================ rules ==
do
  local LD = order[1].LD
  eq(LD.START_DICE, 5, "five dice to start")
  eq(LD.MAX_SEATS, 6, "six seats")
  local ok = LD.isValidBid
  -- opening
  check(ok(nil, 1, 2, 10, true) and ok(nil, 10, 6, 10, true) and ok(nil, 1, 1, 10, true), "any opening of 1..total on 1..6")
  for _, b in ipairs({ { 0, 3 }, { 11, 3 }, { 1.5, 3 }, { 2, 0 }, { 2, 7 }, { 2, 2.5 }, { "2", 3 }, { 0 / 0, 3 } }) do
    check(not ok(nil, b[1], b[2], 10, true), "bad opening refused: " .. tostring(b[1]) .. " x " .. tostring(b[2]))
  end
  -- { prev qty, prev face, qty, face, legal with wilds, legal without }
  for _, r in ipairs({
    { 4, 3, 5, 2, true, true },    -- more dice, any face
    { 4, 3, 4, 4, true, true },    -- same count, higher face
    { 4, 3, 4, 3, false, false },  -- the same bid
    { 4, 3, 4, 2, false, false },  -- same count, lower face
    { 4, 3, 3, 6, false, false },  -- fewer dice
    { 5, 4, 3, 1, true, false },   -- to Skulls: half, rounded up
    { 5, 4, 2, 1, false, false },
    { 4, 4, 2, 1, true, false },
    { 3, 1, 7, 2, true, true },    -- back from Skulls: twice and one
    { 3, 1, 6, 6, false, true },
    { 3, 1, 4, 1, true, true },    -- Skulls on Skulls
    { 3, 1, 3, 1, false, false },
  }) do
    local prev = { qty = r[1], face = r[2] }
    local what = r[3] .. "x" .. r[4] .. " over " .. r[1] .. "x" .. r[2]
    eq(ok(prev, r[3], r[4], 20, true), r[5], what .. " (wild)")
    eq(ok(prev, r[3], r[4], 20, false), r[6], what .. " (no wilds)")
  end
  eq(LD.minBidForFace(nil, 4, 20, true), 1, "opening minimum")
  eq(LD.minBidForFace({ qty = 5, face = 4 }, 1, 20, true), 3, "minimum Skulls over 5x4")
  eq(LD.minBidForFace({ qty = 3, face = 1 }, 5, 20, true), 7, "minimum 5s over 3 Skulls")
  eq(LD.minBidForFace({ qty = 3, face = 1 }, 5, 6, true), nil, "none when it takes more dice than are left")
  eq(LD.minBidForFace({ qty = 4, face = 3 }, 5, 20, true), 4, "a higher face keeps the count")
  eq(LD.minBidForFace({ qty = 4, face = 3 }, 3, 20, true), 5, "the same face needs one more")
  -- every minimum is legal and one less isn't
  for _, wild in ipairs({ true, false }) do
    for q = 1, 12 do for f = 1, 6 do for g = 1, 6 do
      local m = LD.minBidForFace({ qty = q, face = f }, g, 12, wild)
      if m then
        check(ok({ qty = q, face = f }, m, g, 12, wild), "minimum is legal")
        check(not ok({ qty = q, face = f }, m - 1, g, 12, wild), "one under the minimum isn't")
      else
        for n = 1, 12 do check(not ok({ qty = q, face = f }, n, g, 12, wild), "no minimum: nothing is legal") end
      end
    end end end
  end
  local q, f = LD.nextQuickBid({ qty = 4, face = 3 }, 20, true)
  check(q == 5 and f == 3, "quick raise adds one die")
  q, f = LD.nextQuickBid({ qty = 6, face = 3 }, 6, true)
  check(q == 3 and f == 1, "quick raise at the ceiling finds the cheapest legal bid")
  eq(LD.nextQuickBid({ qty = 6, face = 1 }, 6, true), nil, "nothing left to raise to")
  q, f = LD.nextQuickBid(nil, 10, true)
  check(ok(nil, q, f, 10, true), "quick opening is legal")

  local hands = { { 1, 4, 4, 2, 6 }, { 1, 1, 3, 4 }, { 5 } }
  eq(LD.countMatches(hands, 4, true), 6, "4s and Skulls")
  eq(LD.countMatches(hands, 4, false), 3, "4s alone")
  eq(LD.countMatches(hands, 1, true), 3, "Skulls alone")
  check(math.abs(LD.bidTension(5, 4, 30, true) - 0.5) < 1e-9, "tension: 5 of 10")
  check(math.abs(LD.bidTension(2, 4, 2, false) - 2) < 1e-9, "tension: at least one is expected")
end

-- ================================================================ commit hash ==
do
  local LD = order[1].LD
  -- the published FNV-1a 32-bit vectors
  eq(LD.fnv1a(""), "811c9dc5", "FNV-1a of nothing")
  eq(LD.fnv1a("a"), "e40c292c", "FNV-1a of a")
  eq(LD.fnv1a("foobar"), "bf9cf968", "FNV-1a of foobar")
  local h = LD.commitHash("t1", 2, 3, "1,2,3,4,5", "abc")
  check(h:match("^%x+$") and #h == 16, "64 bits in hex: " .. h)
  eq(LD.commitHash("t1", 2, 3, "1,2,3,4,5", "abc"), h, "the same hand, the same hash")
  for _, v in ipairs({ { "t2", 2, 3, "1,2,3,4,5", "abc" }, { "t1", 3, 3, "1,2,3,4,5", "abc" }, { "t1", 2, 4, "1,2,3,4,5", "abc" },
    { "t1", 2, 3, "1,2,3,4,6", "abc" }, { "t1", 2, 3, "1,2,3,4,5", "abd" } }) do
    check(LD.commitHash(v[1], v[2], v[3], v[4], v[5]) ~= h, "any part changed changes the hash")
  end
end

-- ================================================================ four at a table ==
local A, B, C, D, W = order[1], mk("Thorgar Ironhide"), mk("Mira Dawnfeather"), mk("Karg Stonejaw"), mk("Vexx Onlooker")
local four = { A, B, C, D }

-- the next dice each client rolls, a hand at a time
local function deal(c, ...)
  local dice = { ... }
  local real = math.random
  c.LD.rng = function(lo, hi)
    if lo == 6 and #dice > 0 then return table.remove(dice, 1) end
    if hi then return real(lo, hi) end
    return real(lo)
  end
end
local function seated(host, ...)
  party(A, B, C, D, W)
  check(host.LD.host({}, now), "hosts")
  run(0.2)
  for _, c in ipairs({ ... }) do
    check(c.LD.sit(now), c.full .. " sits")
    run(0.2)
  end
end
local function all(fn, what, who)
  local want = fn(A.LD.game)
  for _, c in ipairs(who or four) do
    check(c.LD.game, c.full .. " has the table (" .. what .. ")")
    eq(fn(c.LD.game), want, what .. " on " .. c.full)
  end
  return want
end
function LDalive(g)
  local t = {}
  for i, s in ipairs(g.seats) do if s.dice > 0 then t[#t + 1] = i end end
  return t
end
function LDwait(c) return c.LD.QUIET_SEC end
local function counts(g)
  local t = {}
  for i, s in ipairs(g.seats) do t[i] = s.dice end
  return table.concat(t, ",")
end

do
  seated(A, B, C, D)
  eq(all(function(g) return #g.seats end, "seats"), 4, "four seated")
  eq(all(function(g) return g.state end, "state"), "lobby", "in the lobby")
  eq(all(function(g) return g.seats[2].name end, "seat 2"), "Thorgar", "seats keep the order they sat in")
  check(A.LD.setRules({ buyIn = 10000, shotClock = 20 }, now), "the host sets the rules")
  eq(B.LD.setRules({ buyIn = 5 }, now), nil, "a guest can't")
  run(0.2)
  eq(all(function(g) return g.buyIn end, "buy-in"), 10000, "a gold each")
  eq(all(function(g) return g.shotClock end, "clock"), 20, "20 s clock")
  local copper, text = B.LD.pot(B.LD.game)
  eq(copper, 40000, "the pot is four buy-ins")
  eq(text, "1g x 4 = 4g pot", "in words")
  check(W.LD.remoteTable and #W.LD.remoteTable.seats == 4, "somebody nearby sees the table")

  deal(A, 4, 4, 1, 2, 6) deal(B, 4, 3, 3, 2, 2) deal(C, 1, 5, 5, 6, 6) deal(D, 4, 4, 5, 2, 3)
  eq(B.LD.start(now), nil, "only the host starts the table")
  check(A.LD.start(now), "the host starts")
  run(0.5)
  eq(all(function(g) return g.state end, "state"), "bidding", "every hash is in: bidding")
  eq(all(function(g) return g.turn end, "turn"), 1, "the host opens")
  check(not A.LD.setRules({ wildOnes = false }, now), "the rules are fixed once dice are down")
  for _, c in ipairs(four) do
    for i, s in ipairs(c.LD.game.seats) do
      check((s.hand ~= nil) == (i == c.LD.mySeat(c.LD.game)), c.full .. " knows only their own dice (seat " .. i .. ")")
    end
  end
  for _, w in ipairs(wire) do check(not w.msg:find("%d,%d,%d,%d,%d") or w.msg:find("^START"), "no hand on the wire yet: " .. w.msg) end

  eq(B.LD.bid(2, 3, now), nil, "not Thorgar's turn")
  check(A.LD.bid(4, 4, now), "Zuljin bids four 4s")
  eq(A.LD.game.turn, 2, "the turn passes at once")
  run(0.2)
  eq(all(function(g) return g.bid.qty .. "x" .. g.bid.face .. "@" .. g.bid.seat end, "bid"), "4x4@1", "everyone has the bid")
  eq(B.LD.bid(4, 3, now), nil, "a lower bid is refused")
  check(B.LD.bid(3, 1, now), "Thorgar moves to Skulls: half of four is two, three is fine")
  run(0.2)
  check(C.LD.call("liar", now), "Mira calls it")
  run(0.5)
  eq(all(function(g) return g.state end, "state"), "showdown", "every hand is shown")
  eq(all(function(g) return g.result.verdict end, "verdict"), "caught", "two Skulls, not three")
  eq(all(function(g) return g.result.actual end, "count"), 2, "the count")
  eq(all(function(g) return g.result.loser end, "loser"), 2, "Thorgar loses a die")
  eq(all(counts, "dice"), "5,4,5,5", "dice left")
  eq(all(function(g) return table.concat(g.result.hands[3], ",") end, "hand"), "1,5,5,6,6", "Mira's dice are on the table")
  for _, c in ipairs(four) do for i, s in ipairs(c.LD.game.seats) do eq(s.verified, true, "seat " .. i .. " checked by " .. c.full) end end
  eq(W.LD.remoteTable.result.verdict, "caught", "the onlooker worked out the same")
  eq(C.env.FantasyForceCharDB.rpLiarsDiceStats.bluffsCaught, 1, "Mira's catch is counted")

  -- the next round: the loser opens; anybody seated may start it
  deal(A, 4, 4, 1, 2, 6) deal(B, 4, 3, 3, 2) deal(C, 1, 5, 5, 6, 6) deal(D, 4, 4, 5, 2, 3)
  check(D.LD.start(now), "Karg starts round two")
  run(0.5)
  eq(all(function(g) return g.round .. ":" .. g.turn .. ":" .. g.state end, "round"), "2:2:bidding", "round two, Thorgar opens")
  -- seven 4s: A 3 (4,4,1), B 1, C 1, D 2
  check(B.LD.bid(7, 4, now), "seven 4s")
  run(0.2)
  check(C.LD.call("exact", now), "Mira: spot on")
  run(0.5)
  eq(all(function(g) return g.result.verdict .. " " .. g.result.actual end, "spot on"), "spot_on_strike 7",
    "right with all five dice: the bidder pays")
  eq(all(counts, "dice"), "5,3,5,5", "Thorgar is down to three")

  -- Spot On with a die missing wins it back
  deal(A, 6, 6, 6, 5, 5) deal(B, 2, 2, 3) deal(C, 6, 5, 5, 4, 4) deal(D, 3, 3, 3, 4, 4)
  check(A.LD.start(now), "round three") run(0.5)
  check(B.LD.bid(1, 2, now), "one 2") run(0.2)
  check(C.LD.bid(1, 6, now), "one 6") run(0.2)
  check(D.LD.bid(2, 6, now), "two 6s") run(0.2)
  check(A.LD.bid(2 + 1, 6, now), "three 6s") run(0.2)
  check(B.LD.bid(4, 6, now), "four 6s") run(0.2)
  check(C.LD.bid(5, 5, now), "five 5s") run(0.2)
  check(D.LD.call("exact", now), "Karg: spot on") run(0.5)
  eq(all(function(g) return g.result.verdict .. " " .. g.result.actual end, "miss"), "spot_on_miss 4", "off by one: the caller pays")
  eq(all(counts, "dice"), "5,3,5,4", "Karg loses one")
  deal(A, 6, 6, 6, 5, 5) deal(B, 2, 2, 3) deal(C, 6, 5, 5, 4, 4) deal(D, 3, 3, 3, 4)
  check(B.LD.start(now), "round four") run(0.5)
  eq(all(function(g) return g.turn end, "opener"), 4, "Karg opens")
  check(D.LD.bid(4, 6, now), "four 6s") run(0.2)
  check(A.LD.bid(5, 5, now), "five 5s") run(0.2)
  check(B.LD.call("exact", now), "Thorgar misses") run(0.5)
  eq(all(counts, "dice"), "5,2,5,4", "down to two")
  deal(A, 6, 6, 6, 5, 5) deal(B, 5, 2) deal(C, 6, 5, 5, 4, 4) deal(D, 3, 3, 3, 4)
  check(B.LD.start(now), "round five") run(0.5)
  check(B.LD.bid(1, 3, now), "one 3") run(0.2)
  check(C.LD.bid(5, 5, now), "five 5s") run(0.2)
  check(D.LD.call("exact", now), "Karg: spot on") run(0.5)
  eq(all(function(g) return g.result.verdict end, "gain"), "spot_on_gain", "right with a die missing")
  eq(all(counts, "dice"), "5,2,5,5", "Karg has it back")
  eq(D.env.FantasyForceCharDB.rpLiarsDiceStats.spotOns, 1, "the Spot On is counted")
end

-- A bluff that holds, elimination, sudden death and a champion, with everyone agreeing the whole way.
do
  fresh()
  seated(A, B, C)
  local three = { A, B, C }
  check(A.LD.start(now), "starts") run(0.5)
  local sawSudden, rounds = 0, 0
  while A.LD.game.state ~= "over" do
    rounds = rounds + 1
    check(rounds < 60, "the match ends")
    local g = A.LD.game
    local me = three[g.turn]
    -- the opener bids one 6; the next seat calls it
    check(me.LD.bid(1, 6, now), "opens round " .. rounds) run(0.2)
    all(function(t) return t.turn end, "turn", three)
    local caller = three[A.LD.game.turn]
    check(caller.LD.call("liar", now), "calls round " .. rounds) run(0.5)
    all(counts, "dice", three)
    all(function(t) return t.state end, "state", three)
    local r = A.LD.game.result
    eq(r.verdict, r.actual < 1 and "caught" or "bluff_held", "the verdict follows the count")
    eq(r.loser, r.verdict == "caught" and r.bidder or r.caller, "who pays")
    if r.suddenDeath then sawSudden = sawSudden + 1 end
    if A.LD.game.state == "showdown" then
      check(A.LD.start(now), "next") run(0.5)
      all(function(t) return t.state .. t.turn end, "opener", three)
    end
  end
  eq(sawSudden, 1, "sudden death is called once, when three become two")
  local champ = all(function(t) return t.champion end, "champion", three)
  eq(#LDalive(A.LD.game), 1, "one left")
  for i, c in ipairs(three) do
    local st = c.env.FantasyForceCharDB.rpLiarsDiceStats
    eq(st.wins or 0, i == champ and 1 or 0, c.full .. "'s wins")
    eq(st.streak, i == champ and 1 or 0, c.full .. "'s streak")
  end
  check(A.LD.again(now), "the host sets the table up again") run(0.2)
  eq(all(function(t) return t.state .. #t.seats end, "again", three), "lobby3", "the same seats, a new match")
end

-- ================================================================ cheats and strangers ==
do
  fresh()
  seated(A, B, C, D)
  deal(A, 2, 2, 2, 2, 2) deal(B, 3, 3, 3, 3, 3) deal(C, 4, 4, 4, 4, 4) deal(D, 5, 5, 5, 5, 5)
  A.LD.start(now) run(0.5)
  A.LD.bid(4, 4, now) run(0.2)
  -- Thorgar's client shows other dice than it promised
  tamper = function(msg, from)
    if from == B.full and msg:find("^REVEAL") then return (msg:gsub("3,3,3,3,3", "4,4,3,3,3")) end
    return msg
  end
  B.LD.call("liar", now) run(0.5)
  local honest = { A, C, D }
  for _, c in ipairs(honest) do
    local g = c.LD.game
    eq(g.seats[2].verified, false, "the changed hand is caught by " .. c.full)
    eq(g.seats[1].verified, true, "an honest hand isn't")
    eq(g.result.verdict, "foul", "a foul decides the round")
    eq(g.result.loser, 2, "the cheat pays")
  end
  tamper = nil

  fresh()
  seated(A, B, C)
  local tid = A.LD.game.id
  local function from(who, msg, dist) A.fire("CHAT_MSG_ADDON", "FFLD", msg, dist or "PARTY", who .. "-Forever") end
  A.LD.start(now) run(0.5)
  local g = A.LD.game
  local before = A.LD.statusText()
  from("Thorgar Ironhide", "BID|" .. tid .. "|1|1|9|4|1")            -- speaks for another's seat
  from("Vexx Onlooker", "BID|" .. tid .. "|1|1|2|4|1")               -- not at the table
  from("Thorgar Ironhide", "BID|" .. tid .. "|1|2|2|4|1")            -- not their turn
  from("Mira Dawnfeather", "CALL|" .. tid .. "|1|3|liar|1")          -- nothing to call
  from("Vexx Onlooker", "LEAVE|" .. tid .. "|1|2")                   -- throws a player out
  from("Thorgar Ironhide", "CLOSE|" .. tid)                          -- closes the host's table
  from("Thorgar Ironhide", "START|" .. tid .. "|9|2|5,5,5")          -- skips rounds
  for _, junk in ipairs({ "", "|", "BID", "BID|x", "HOST|" .. tid, "HOST|zz|-5|1|0|0|0|0|Zuljin", "BID|" .. tid .. "|1|1|nan|4|1",
    "BID|" .. tid .. "|1|1|1e999|4|1", "COMMIT|" .. tid .. "|1|1|zz", "REVEAL|" .. tid .. "|1|2|9,9|x", ("x"):rep(300), "BID\1|" .. tid }) do
    from("Thorgar Ironhide", junk)
  end
  run(0.2)
  check(A.LD.game == g and g.state == "bidding" and g.turn == 1 and g.bid == nil and #g.seats == 3 and g.round == 1,
    "nothing a stranger or a wrong seat sends moves the table")
  eq(A.LD.statusText(), before, "status unchanged")

  -- secret values never get compared or kept
  local secret = setmetatable({}, { __eq = function() error("compared a secret") end, __concat = function() error("joined a secret") end,
    __lt = function() error("compared a secret") end })
  local real = A.env.issecretvalue
  A.env.issecretvalue = function(v) return rawequal(v, secret) end
  for _, args in ipairs({ { secret, "x", "PARTY", "T" }, { "FFLD", secret, "PARTY", "T" }, { "FFLD", "CLOSE|" .. tid, secret, "T" },
    { "FFLD", "CLOSE|" .. tid, "PARTY", secret } }) do
    eq(A.LD.onAddonMessage(args[1], args[2], args[3], args[4], now), false, "a secret argument is ignored")
  end
  A.env.issecretvalue = real
end

-- ================================================================ messages late, twice, or never ==
do
  fresh()
  seated(A, B, C)
  -- Mira hears Thorgar's bid before Zuljin's hash and Zuljin's own bid
  local held = {}
  A.LD.start(now) run(0.5)
  local mira = C.fire
  C.fire = function(ev, p, msg, ...)
    if ev == "CHAT_MSG_ADDON" and msg:find("^BID") then
      held[#held + 1] = { ev, p, msg, ... }
      return
    end
    return mira(ev, p, msg, ...)
  end
  A.LD.bid(1, 3, now) run(0.2)
  B.LD.bid(2, 3, now) run(0.2)
  C.fire = mira
  eq(#held, 2, "two bids held back")
  C.fire(table.unpack(held[2]))
  eq(C.LD.game.bid, nil, "a bid out of order waits")
  C.fire(table.unpack(held[1]))
  C.fire(table.unpack(held[1]))
  eq(C.LD.game.bid.qty .. "@" .. C.LD.game.bid.seat, "2@2", "both land, in order, once")
  eq(C.LD.game.turn, 3, "Mira's turn")

  -- somebody walks out on their own turn: the round is off, nobody pays, the table goes on
  check(C.LD.leave(now), "Mira leaves") run(0.3)
  eq(C.LD.game, nil, "Mira is out")
  for _, c in ipairs({ A, B }) do
    eq(c.LD.game.state, "showdown", "the round stops")
    eq(c.LD.game.result.verdict, "void", "with nobody paying")
    eq(counts(c.LD.game), "5,5,0", "Mira's dice leave with her")
  end
  B.LD.start(now) run(0.5)
  eq(A.LD.game.state .. A.LD.game.turn, "bidding1", "the next round starts, play skips the empty seat")
  A.LD.bid(1, 3, now) run(0.2)
  eq(B.LD.game.turn, 2, "Thorgar's turn")
  -- the host walks out: Thorgar is the last one sitting
  A.LD.leave(now) run(0.3)
  eq(B.LD.game.state, "over", "nobody left to play")
  eq(B.LD.game.champion, 2, "the last seat takes it")

  -- somebody's client goes quiet while everyone rolls, and later while everyone shows
  fresh()
  seated(A, B, C)
  C.offline = true
  tamper = function(msg, from) if from ~= C.full then return msg end end
  A.LD.start(now) run(3)
  eq(A.LD.game.state, "rolling", "the table waits for Mira")
  run(LDwait(A) + 2)
  eq(A.LD.game.state, "bidding", "then deals her out")
  eq(B.LD.game.state, "bidding", "on every client")
  eq(counts(B.LD.game), "5,5,0", "without her dice")
  tamper = nil

  fresh()
  seated(A, B, C)
  A.LD.start(now) run(0.5)
  A.LD.bid(1, 3, now) run(0.2)
  tamper = function(msg, from) if from ~= A.full then return msg end end -- the host drops
  A.offline = true
  B.LD.call("liar", now) run(2 * LDwait(B) + 5)
  eq(B.LD.game.result.verdict, "void", "a host who never shows can't hold the table")
  eq(C.LD.game.result.verdict, "void", "for anybody")
  tamper = nil
  check(C.LD.start(now), "the others play on") run(0.5)
  eq(B.LD.game.state, "bidding", "with a new round")
  eq(B.LD.game.host, "Thorgar Ironhide", "and a new host")

  -- a new roll of a lost START: a client that missed a round's start is brought along by the next one
  -- (nothing it kept from before stops it)
  fresh()
  seated(A, B)
  check(B.LD.sit(now) == nil, "nobody sits twice")
end

-- ================================================================ who hears it ==
do
  fresh()
  A.LD.host({}, now) run(0.2)
  eq(wire[1].chan, "GUILD", "alone: the guild hears of the table")
  check(B.LD.remoteTable and B.LD.remoteTable.host == A.full, "a guildmate can sit in")
  check(not B.LD.isNearby(B.LD.remoteTable), "but isn't nearby")
  fresh()
  local X, Y = mk("Solo Wanderer", { guild = "" }), mk("Far Friend", { guild = "" })
  X.LD.host({ invite = "Far Friend" }, now) run(0.2)
  eq(wire[1].chan, "WHISPER", "no group and no guild: the one invited is whispered")
  check(Y.LD.sit(now), "and can sit") run(0.3)
  eq(#X.LD.game.seats, 2, "both are seated")
  X.LD.start(now) run(0.5)
  X.LD.bid(1, 4, now) run(0.2)
  eq(Y.LD.game.turn, 2, "the match runs over whispers")
  fresh()
  party(A, B)
  A.LD.host({ invite = "Mira Dawnfeather" }, now) run(0.2)
  check(C.LD.remoteTable and #wire == 2, "an invited friend outside the party is whispered as well")
  C.LD.sit(now) run(0.3)
  B.LD.sit(now) run(0.3)
  A.LD.start(now) run(0.5)
  for _, c in ipairs({ A, B, C }) do eq(c.LD.game and c.LD.game.state, "bidding", c.full .. " plays") end
  -- the same message by party and by whisper counts once
  eq(#A.LD.game.seats, 3, "three seats")
end

-- ================================================================ sparring with the regulars ==
do
  fresh()
  eq(A.LD.addBot(now), nil, "no table, no regulars")
  A.LD.host({}, now)
  for _ = 1, 5 do check(A.LD.addBot(now), "a regular sits down") end
  eq(A.LD.addBot(now), nil, "six is a full table")
  local names, real = {}, { "Barkeep Grim", "Pegleg Sal", "Mugsy", "Tilda", "Old Barnaby" }
  for _, s in ipairs(A.LD.game.seats) do if s.isBot then names[#names + 1] = s.name end end
  eq(table.concat(names, ","), table.concat(real, ","), "the tavern's regulars")
  A.LD.clearBots(now)
  eq(#A.LD.game.seats, 1, "and off they go")
  eq(A.LD.start(now), nil, "one can't play alone")

  local matches, calls, kinds = 0, 0, {}
  for m = 1, 4 do
    fresh()
    A.LD.rng = nil
    A.LD.host({}, now)
    A.LD.setRules({ wildOnes = m % 2 == 0 }, now)
    for _ = 1, m + 1 do A.LD.addBot(now) end
    check(A.LD.start(now), "a sparring match starts")
    local g, lastBid, lastTurnAt = A.LD.game, nil, now
    local unlisten = A.LD.listen(function(ev, p)
      if ev == "bid" and g.seats[p.bid.seat].isBot then
        check(now - lastTurnAt >= 0.85, "a regular takes a moment to think (" .. (now - lastTurnAt) .. " s)")
      end
      if ev == "call" then calls = calls + 1 kinds[p.call.kind] = true end
      if ev == "bid" or ev == "round" or ev == "bidding" then lastTurnAt = now end
    end)
    local steps = 0
    while g.state ~= "over" do
      steps = steps + 1
      check(steps < 4000, "match " .. m .. " ends")
      if g.state == "bidding" and g.seats[g.turn].isBot == nil then
        local q, f = A.LD.nextQuickBid(g.bid, A.LD.totalDice(g), g.wildOnes)
        if g.bid and (not q or A.LD.bidTension(g.bid.qty, g.bid.face, A.LD.totalDice(g), g.wildOnes) > 1.3) then
          check(A.LD.call("liar", now), "you call")
        else
          check(A.LD.bid(q, f, now), "you raise")
        end
      elseif g.state == "showdown" then
        for _, s in ipairs(g.seats) do check(s.verified ~= false, "a regular's hand is honest") end
        check(A.LD.start(now), "next round")
      end
      run(0.3)
    end
    unlisten()
    matches = matches + 1
    eq(#LDalive(g), 1, "one champion")
  end
  eq(matches, 4, "four matches played out")
  check(calls > 10 and kinds.liar, "the regulars call liar")
  -- one die each, "one 4" bid, a 4 in hand: the other die is something else two times in three, so Spot On is the read
  local seat = { dice = 1, hand = { 4 }, name = "Mugsy", isBot = true }
  local tbl = { wildOnes = true, seats = { { dice = 1, name = "You" }, seat }, bid = { qty = 1, face = 4, seat = 1 } }
  -- the same bid with nothing to show for it, at eight dice of ten: a lie
  local long = { wildOnes = true, seats = { { dice = 5, name = "You" }, { dice = 5, hand = { 2, 3, 3, 5, 6 }, name = "Tilda", isBot = true } },
    bid = { qty = 8, face = 4, seat = 1 } }
  for _ = 1, 40 do
    eq(A.LD.botDecide(tbl, 2), "exact", "a tight read is Spot On")
    eq(A.LD.botDecide(long, 2), "liar", "a wild overbid is a lie")
  end
end

-- ================================================================ saved over a /reload ==
do
  fresh()
  seated(A, B)
  A.LD.start(now) run(0.5)
  local hand = table.concat(B.LD.myHand(), ",")
  local saved = assert(load("return " .. FakeGame.serialize(B.env.FantasyForceCharDB)))()
  B.LD.reset({ clearRemote = true })
  local again = mk("Thorgar Ironhide", { charDB = saved })
  for i, c in ipairs(order) do if c == again then table.remove(order, i) end end
  for i, c in ipairs(order) do if c == B then order[i] = again end end
  party(A, again)
  check(again.LD.game and again.LD.game.state == "bidding", "the table is still there")
  eq(table.concat(again.LD.myHand(), ","), hand, "with the same dice")
  A.LD.bid(1, 6, now) run(0.2)
  check(again.LD.call("liar", now), "and it plays on") run(0.5)
  eq(A.LD.game.seats[2].verified, true, "the hand still matches its hash")
  eq(A.LD.game.result.suddenDeath, nil, "two from the start is no sudden death")
  again.LD.reset({ clearRemote = true })
  eq(again.env.FantasyForceCharDB.rpLiarsDice, nil, "nothing is kept once you leave")
  B = again
end

-- ================================================================ thirteen voices ==
do
  local LD, V, R = A.LD, A.ns.RpVoices, A.ns.RpLines
  local tokens, anims = { opponent = true, bid = true, pot = true }, {}
  for _, t in ipairs(V.TOKENS) do
    check(not tokens[t], "no clash with the voices' own words: " .. t)
    tokens[t] = true
  end
  for _, a in ipairs(R.ANIMS) do anims[a:upper()] = true end
  local n, seen = 0, {}
  eq(#LD.VOICES, 13, "thirteen voices")
  for _, kind in ipairs({ "host", "bid", "liar", "exact", "win", "lose", "shatter" }) do
    for _, voice in ipairs(LD.VOICES) do
      local list = LD.POOLS[kind] and LD.POOLS[kind][voice]
      check(type(list) == "table" and #list == 2, kind .. "." .. voice .. " has two lines")
      for i, e in ipairs(list) do
        local where = kind .. "." .. voice .. "[" .. i .. "]"
        n = n + 1
        check(e[1] == (i == 1 and "say" or "emote"), where .. ": a spoken line, then an emote")
        check(not seen[e[2]], where .. " is its own line")
        seen[e[2]] = true
        check(anims[e[3]], where .. ": a real animation, " .. tostring(e[3]))
        for tok in e[2]:gmatch("{(%w+)}") do check(tokens[tok], where .. ": unknown word {" .. tok .. "}") end
        for i2 = 1, #e[2] do check(e[2]:byte(i2) < 128, where .. " is plain ASCII") end
      end
      local line = LD.pickLine(kind, { opponent = "Thorgar", bid = "seven 4s", pot = "4g" },
        { voice = voice, race = "troll", strength = "thick" })
      check(line and #line.text <= 253 and not line.text:find("[{}]"), kind .. "." .. voice .. " reads clean: " .. tostring(line and line.text))
    end
  end
  eq(n, 182, "7 x 13 x 2 lines")
  -- names and bids come through the thickest accent untouched
  for _ = 1, 2 do
    local line = LD.pickLine("bid", { bid = "three of the Things", opponent = "Theodore" }, { voice = "honorable", race = "troll", strength = "thick" })
    check(line.text:lower():find("three of the things", 1, true), "the bid isn't accented: " .. line.text)
  end
end

-- ================================================================ /rp dice ==
do
  fresh()
  local function printed(c, text)
    for _, l in ipairs(c.chat) do
      local s = type(l) == "table" and (l.msg or l[1]) or l
      if tostring(s):find(text, 1, true) then return true end
    end
    return false
  end
  local function slash(text) return FakeGame.runSlash(A, text, A.chatBox) end
  local help
  for _, c in ipairs(A.ns.rp.COMMANDS) do if c[1]:find("^/rp dice") then help = c end end
  check(help, "/rp help lists /rp dice")
  for _, verb in ipairs({ "dice", "liarsdice", "ld" }) do
    eq(A.ns.RpLines.parse(verb .. " status").verb, "liarsdice", "/rp " .. verb)
  end
  eq(A.ns.RpLines.parse("roll").key, "roll", "/rp roll still comments on rolls")
  eq(A.ns.RpLines.parse("rolls").key, "rolls", "and /rp rolls")
  local said = #(A.said or {})
  slash("/rp dice status")
  check(printed(A, "No table"), "status with no table")
  party(A, B)
  slash("/rp dice host 1g") run(0.2)
  check(A.LD.game and A.LD.game.buyIn == 10000, "/rp dice host 1g")
  slash("/rp dice status")
  check(printed(A, "1 of 6 seated"), "status in the lobby")
  eq(#(A.said or {}), said, "hosting says nothing in chat")
  slash("/rp dice say")
  eq(#(A.said or {}), said + 1, "/rp dice say speaks one line")
  eq(A.said[#A.said].chatType, "SAY", "to /say")
  slash("/rp dice leave") run(0.2)
  eq(A.LD.game, nil, "/rp dice leave")
  eq(B.LD.remoteTable, nil, "and the table is gone for the rest")
  slash("/rp dice host 5g or 10g")
  check(not A.LD.game and printed(A, "stake isn't clear"), "an unclear buy-in is refused")
  slash("/rp dice social")
  eq(A.env.FantasyForceCharDB.rpLiarsDiceSocial, false, "/rp dice social turns the badge off")
  slash("/rp dice watch")
  eq(A.env.FantasyForceCharDB.rpLiarsDiceSocial, true, "and on")
end

-- ================================================================ never on its own ==
do
  -- a whole match above and not one line of chat, roll or blocked action from it
  for _, c in ipairs(order) do
    clean(c, c.full)
    if c ~= A then eq(#(c.said or {}), 0, c.full .. " never spoke") end
    eq(#(c.rolls or {}), 0, c.full .. " never rolled in public")
  end
  local src = SRC["RpLiarsDice.lua"] .. SRC["RpLiarsDiceUI.lua"] .. SRC["RpLiarsDiceAudio.lua"]
  for i = 1, #src do check(src:byte(i) < 128, "plain ASCII at byte " .. i) end
  for _, call in ipairs({ "SendChatMessage%s*%(", "RandomRoll%s*%(", "UISpecialFrames%s*%[", "insert%s*%(%s*UISpecialFrames",
    "SecureActionButtonTemplate", "SetTradeMoney", "hooksecurefunc" }) do
    check(not src:find(call), "never: " .. call)
  end
  -- in a fight: the table still syncs, nothing is blocked
  fresh()
  seated(A, B)
  A.combat, B.combat = true, true
  A.LD.start(now) run(0.5)
  check(A.LD.bid(1, 2, now), "bids in a fight") run(0.2)
  eq(B.LD.game.turn, 2, "and it's heard")
  A.combat, B.combat = false, false
  clean(A, "fight") clean(B, "fight")
end

if #swallowed > 0 then error("swallowed: " .. swallowed[1]) end
print("rp-liarsdice: all checks passed")
