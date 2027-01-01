-- FantasyForce Deathroll & Liar's Dice Game Tally + Unified Trade Ledger Debt Payment tests:
-- Covers Deathroll gold-stake auto-recording, Liar's Dice multi-player direct-to-winner auto-recording
-- (skipping bots & friendly games, waiting for champion even if eliminated early, supporting rematches),
-- unified Deathroll + Liar's Dice + crafting mat balances, SetTradeMoney 1-click Pay + shortage/idempotency/combat
-- guards, partial & full trade auto-netting + auto-settle, Undo, Open Trade via target/party, table Tab pills
-- with live updates, layout non-overlap, and zero Blizzard frame taint.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1793200000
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

local function shown(f) return f and f._shown and true or false end

local ROSTER = {
  { name = "Vexa Brewmoor", class = "MAGE", level = 60, online = true, rank = "Officer", rankIndex = 1 },
  { name = "Thrallbro", class = "WARRIOR", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Morwen Hollowmere", class = "PRIEST", level = 60, online = true, rank = "Member", rankIndex = 3 },
}

local ITEMS = {
  [14344] = { name = "Large Brilliant Shard", quality = 3, icon = "Interface\\Icons\\inv_enchant_shardbrilliantlarge", classID = 7, subclassID = 12, stack = 20 },
}

local function mkClient(extra)
  local errors = {}
  local opts = {
    name = "Vexa Brewmoor", class = "MAGE", rankIndex = 1,
    sources = SOURCES, db = {}, charDB = {}, items = ITEMS,
    money = 500000, -- 50g
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return ROSTER end,
    sendAddon = function() return 0 end,
    bags = { [0] = { { id = 14344, count = 4 } } },
    bagSizes = { [0] = 16, [1] = 0, [2] = 0, [3] = 0, [4] = 0 },
    pcall = function(fn, ...)
      local r = table.pack(pcall(fn, ...))
      if not r[1] then errors[#errors + 1] = tostring(r[2]) end
      return table.unpack(r, 1, r.n)
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c._errors = errors
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(5)
  return c
end

local function rectOverlaps(aL, aB, aW, aH, bL, bB, bW, bH)
  if aW <= 0 or aH <= 0 or bW <= 0 or bH <= 0 then return false end
  return (aL < bL + bW - 0.5) and (aL + aW > bL + 0.5) and (aB < bB + bH - 0.5) and (aB + aH > bB + 0.5)
end

-- Helper: play a full Deathroll match to completion
local function playDeathroll(c, opp, wager, weWin)
  local DR = c.ns.RpDeathroll
  DR.start({ opponent = opp, startMax = 1000, wager = wager }, now)
  DR.markRoll(1000, now)
  DR.onSystemRoll("Vexa Brewmoor rolls 500 (1-1000)", "Vexa Brewmoor", now)
  now = now + 2
  if weWin then
    DR.onSystemRoll(opp .. " rolls 1 (1-500)", "Vexa Brewmoor", now)
  else
    DR.onSystemRoll(opp .. " rolls 250 (1-500)", "Vexa Brewmoor", now)
    now = now + 2
    DR.markRoll(250, now)
    DR.onSystemRoll("Vexa Brewmoor rolls 1 (1-250)", "Vexa Brewmoor", now)
  end
  now = now + 2
end

-- ----------------------------------------- 1. Deathroll auto-recording & netting --
local c = mkClient()
local L = c.ns.tradeLedger
local DR = c.ns.RpDeathroll

check(type(L.recordGame) == "function", "L.recordGame is exported")
check(type(L.gameBalance) == "function", "L.gameBalance is exported")
check(type(L.gameSummary) == "function", "L.gameSummary is exported")
check(type(L.undoLastGame) == "function", "L.undoLastGame is exported")
check(type(L.putGoldInTrade) == "function", "L.putGoldInTrade is exported")
check(type(L.openTradeWith) == "function", "L.openTradeWith is exported")
check(type(L.openFor) == "function", "L.openFor is exported")

-- Lose 10g to Thrallbro
playDeathroll(c, "Thrallbro", "10g", false)
local rec = L.findOpen("Thrallbro")
check(rec ~= nil, "Deathroll loss created open Trade Ledger record")
check(L.gameBalance(rec) == -100000, "loss of 10g records -100000 copper, got " .. tostring(L.gameBalance(rec)))
check(rec.games and #rec.games == 1 and rec.games[1].game == "deathroll" and rec.games[1].delta == -100000,
  "game history entry recorded for Deathroll")

-- Win 5g back from Thrallbro -> nets to -5g
playDeathroll(c, "Thrallbro", "5g", true)
rec = L.findOpen("Thrallbro")
check(L.gameBalance(rec) == -50000, "win of 5g nets balance to -50000, got " .. tostring(L.gameBalance(rec)))
check(#rec.games == 2, "second game appended")

-- Win 15g from Thrallbro -> flips to +10g owed to you
playDeathroll(c, "Thrallbro", "15g", true)
rec = L.findOpen("Thrallbro")
check(L.gameBalance(rec) == 100000, "win of 15g flips balance to +100000, got " .. tostring(L.gameBalance(rec)))
check(#rec.games == 3, "third game appended")

-- Friendly / non-gold wagers are skipped
playDeathroll(c, "Thrallbro", "friendly", false)
playDeathroll(c, "Thrallbro", "a mug of ale", false)
check(L.gameBalance(L.findOpen("Thrallbro")) == 100000 and #L.findOpen("Thrallbro").games == 3,
  "friendly and non-gold Deathrolls do not alter game tab")

-- Watched third-party Deathroll does NOT record into your Trade Ledger
DR.onSystemRoll("Morwen rolls 400 (1-1000)", "Vexa Brewmoor", now)
DR.onSystemRoll("Bob rolls 1 (1-400)", "Vexa Brewmoor", now)
check(L.findOpen("Morwen") == nil and L.findOpen("Bob") == nil,
  "watched third-party Deathrolls do not enter your Trade Ledger")

-- Undo pops the +15g win -> back to -5g
local uok, umsg = L.undoLastGame("Thrallbro")
check(uok, "undoLastGame succeeded: " .. tostring(umsg))
check(L.gameBalance(L.findOpen("Thrallbro")) == -50000 and #L.findOpen("Thrallbro").games == 2,
  "undo reversed +15g back to -5g")
print("game-tally-ledger: Deathroll auto-record, netting, friendly skip, and undo ok")

-- -------------------- 2. Liar's Dice multi-player direct-to-winner recording --
local function mkLdNetwork(buyIn)
  local clients = {}
  local function wire(cl)
    cl.opts.sendAddon = function(prefix, msg, dist, target)
      if prefix ~= "FFLD" then return 0 end
      after(0.05, function()
        for _, dst in ipairs(clients) do
          local hears = (dist ~= "WHISPER") or (tostring(target):gsub("%-.*$", "") == dst.name)
          if hears then
            dst.fire("CHAT_MSG_ADDON", prefix, msg, dist, cl.name .. "-Forever")
          end
        end
      end)
      return 0
    end
  end
  local a = mkClient({ name = "Vexa Brewmoor", class = "MAGE" })
  local b = mkClient({ name = "Thrallbro", class = "WARRIOR" })
  local m = mkClient({ name = "Morwen Hollowmere", class = "PRIEST" })
  clients = { a, b, m }
  for _, cl in ipairs(clients) do
    local members = {}
    for _, o in ipairs(clients) do
      if o ~= cl then members[#members + 1] = { name = o.name, class = o.opts.class } end
    end
    cl.group = { members = members }
    wire(cl)
  end

  -- Host Vexa opens a buy-in table with Thrallbro, Morwen, and a Bot regular
  a.ns.RpLiarsDice.host({ buyIn = buyIn, wildOnes = true, shotClock = 0 }, now)
  run(0.5)
  a.ns.RpLiarsDice.addBot(now)
  run(0.5)
  b.ns.RpLiarsDice.sit(now)
  run(0.5)
  m.ns.RpLiarsDice.sit(now)
  run(0.5)
  return a, b, m
end

-- Helper: plays real FFLD commit/bid/call/reveal protocol until winnerName is the sole champion!
local function finishLiarsDice(hostClient, allClients, winnerName)
  local LD = hostClient.ns.RpLiarsDice
  local tbl = LD.game
  local origBotDecide = LD.botDecide
  LD.botDecide = function(t, i)
    local tot = LD.totalDice(t)
    if t.bid and t.bid.qty >= tot then return "liar" end
    -- Bid an impossible max-quantity face so the human caller eliminates the bot cleanly
    for f = 6, 2, -1 do
      if LD.isValidBid(t.bid, tot, f, tot, t.wildOnes) then return "bid", tot, f end
    end
    return "liar"
  end
  for _, cl in ipairs(allClients) do
    cl.ns.RpLiarsDice.START_DICE = 1
    local t = cl.ns.RpLiarsDice.game
    if t then for _, s in ipairs(t.seats) do s.dice = 1 end end
  end
  LD.start(now)
  run(2)

  local function seatClient(idx)
    local full = tbl.seats[idx].full
    for _, cl in ipairs(allClients) do
      if cl.name == full then return cl end
    end
    return nil
  end

  local guard = 0
  while tbl.state ~= "over" and guard < 40 do
    guard = guard + 1
    if tbl.state == "showdown" then
      LD.start(now)
      run(2)
    end
    run(2)
    if tbl.state == "over" then break end
    if tbl.state == "showdown" then
      LD.start(now)
      run(2)
      if tbl.state == "over" then break end
    end
    check(tbl.state == "bidding", "expected bidding state, got " .. tostring(tbl.state))

    local total = LD.totalDice(tbl)
    -- Count exact matches of any face across all alive seats (for deterministic test driver)
    local function trueCount(face)
      local n = 0
      for idx, s in ipairs(tbl.seats) do
        if s.dice > 0 then
          local clS = seatClient(idx)
          local h = (clS and clS.ns.RpLiarsDice.myHand()) or (tbl.private and tbl.private[idx] and tbl.private[idx].hand) or s.hand or {}
          for _, d in ipairs(h) do
            if d == face or (tbl.wildOnes and d == 1) then n = n + 1 end
          end
        end
      end
      return n
    end
    local badFace = 6
    for f = 6, 2, -1 do
      if trueCount(f) < total then badFace = f break end
    end
    local turnIdx = tbl.turn
    local seat = tbl.seats[turnIdx]
    local isWinner = (seat.full == winnerName or seat.name == winnerName)
    local cl = seatClient(turnIdx)

    if not tbl.bid then
      if isWinner then
        local h = cl.ns.RpLiarsDice.myHand()
        local safeFace = (h and h[1] and h[1] >= 2) and h[1] or 2
        cl.ns.RpLiarsDice.bid(1, safeFace, now)
        run(0.5)
      elseif seat.isBot then
        tbl.botAt = now
        LD.tick(now + 1)
        run(0.5)
      else
        cl.ns.RpLiarsDice.bid(total, badFace, now)
        run(0.5)
      end
    else
      local bidder = tbl.seats[tbl.bid.seat]
      local bidderIsWinner = (bidder.full == winnerName or bidder.name == winnerName)
      if seat.isBot then
        tbl.botAt = now
        LD.tick(now + 1)
        run(2)
      elseif isWinner then
        if not bidderIsWinner and trueCount(tbl.bid.face) < tbl.bid.qty then
          cl.ns.RpLiarsDice.call("liar", now)
          run(2)
        else
          -- Find a guaranteed-true legal bid, or else raise minimal
          local placed = false
          for q = tbl.bid.qty, total do
            for f = 2, 6 do
              if LD.isValidBid(tbl.bid, q, f, total, tbl.wildOnes) and trueCount(f) >= q then
                cl.ns.RpLiarsDice.bid(q, f, now)
                placed = true
                break
              end
            end
            if placed then break end
          end
          if not placed then
            local q, f = LD.nextQuickBid(tbl.bid, total, tbl.wildOnes)
            if q then cl.ns.RpLiarsDice.bid(q, f, now) else cl.ns.RpLiarsDice.call("liar", now) end
          end
          run(1)
        end
      elseif not bidderIsWinner and trueCount(tbl.bid.face) < tbl.bid.qty then
        cl.ns.RpLiarsDice.call("liar", now)
        run(2)
      else
        -- Non-winner deliberately makes an impossible bid (or calls liar on winner's true bid!)
        if LD.isValidBid(tbl.bid, total, badFace, total, tbl.wildOnes) then
          cl.ns.RpLiarsDice.bid(total, badFace, now)
          run(0.5)
        else
          cl.ns.RpLiarsDice.call("liar", now)
          run(2)
        end
      end
    end
  end
  LD.botDecide = origBotDecide
  for _, cl in ipairs(allClients) do cl.ns.RpLiarsDice.START_DICE = 5 end
  check(tbl.state == "over", "Liar's Dice match reached over state (state=" .. tostring(tbl.state) .. ")")
  check(tbl.seats[tbl.champion].full == winnerName or tbl.seats[tbl.champion].name == winnerName,
    "expected champion " .. winnerName .. ", got " .. tostring(tbl.seats[tbl.champion] and tbl.seats[tbl.champion].name))
end

-- Case A: Vexa wins 4-player 5g buy-in (Vexa + Thrallbro + Morwen + Bot) -> +5g from Thrallbro, +5g from Morwen, Bot skipped!
do
  local a, b, m = mkLdNetwork(50000)
  finishLiarsDice(a, { a, b, m }, "Vexa Brewmoor")
  local LA, LB, LM = a.ns.tradeLedger, b.ns.tradeLedger, m.ns.tradeLedger
  check(#LA.db().open == 2, "winner records 2 real opponents and skips bot (got " .. #LA.db().open .. ")")
  check(LA.gameBalance(LA.findOpen("Thrallbro")) == 50000, "winner is owed +5g by Thrallbro")
  check(LA.gameBalance(LA.findOpen("Morwen Hollowmere")) == 50000, "winner is owed +5g by Morwen")
  check(LB.gameBalance(LB.findOpen("Vexa Brewmoor")) == -50000, "Thrallbro owes -5g to winner Vexa")
  check(LM.gameBalance(LM.findOpen("Vexa Brewmoor")) == -50000, "Morwen owes -5g to winner Vexa")

  -- Rematch (LD.again): Vexa is eliminated FIRST, then Thrallbro wins -> Vexa owes Thrallbro -5g (nets to 0!)
  a.ns.RpLiarsDice.again(now)
  run(1)
  finishLiarsDice(a, { a, b, m }, "Thrallbro")
  check(LA.gameBalance(LA.findOpen("Thrallbro")) == 0,
    "rematch loss to Thrallbro nets Vexa's +5g with -5g to 0 (got " .. tostring(LA.gameBalance(LA.findOpen("Thrallbro"))) .. ")")
  check(LA.gameBalance(LA.findOpen("Morwen Hollowmere")) == 50000,
    "Morwen's +5g owed to Vexa stays intact")
  check(LB.gameBalance(LB.findOpen("Vexa Brewmoor")) == 0,
    "Thrallbro's tab with Vexa also nets to 0")
  check(LB.gameBalance(LB.findOpen("Morwen Hollowmere")) == 50000,
    "Thrallbro is now owed +5g directly by Morwen")
  check(LM.gameBalance(LM.findOpen("Thrallbro")) == -50000,
    "Morwen owes -5g directly to champion Thrallbro")
end

-- Case B: Friendly 0c Liar's Dice records NOTHING
do
  local a, b, m = mkLdNetwork(0)
  finishLiarsDice(a, { a, b, m }, "Vexa Brewmoor")
  check(#a.ns.tradeLedger.db().open == 0 and #b.ns.tradeLedger.db().open == 0,
    "0c friendly Liar's Dice records nothing")
end
print("game-tally-ledger: Liar's Dice multi-player direct-to-winner, bot skip, and rematch ok")

-- ---------- 3. Unified Crafting + Games, Pay Gold, Partial/Full Auto-Netting & Auto-Settle ----------
local c3 = mkClient({ money = 200000 }) -- 20g carried
local L3 = c3.ns.tradeLedger

-- Thrallbro gives 4x Large Brilliant Shard for crafting
c3.openTrade("Thrallbro", { class = "WARRIOR", target = { [1] = { id = 14344, count = 4 } } })
c3.completeTrade()
run(1)

-- Then Thrallbro beats us in Deathroll (10g) and Liar's Dice (5g) -> total -15g game debt
L3.recordGame("Thrallbro", -100000, { game = "deathroll", stake = 100000, won = false, note = "Deathroll (10g)" })
L3.recordGame("Thrallbro", -50000, { game = "liarsdice", stake = 50000, won = false, note = "Liar's Dice (5g buy-in)" })

local trec = L3.findOpen("Thrallbro")
check(trec ~= nil and L3.heldStats(trec) == 4 and L3.gameBalance(trec) == -150000,
  "unified record holds both 4 crafting shards and -15g game debt")

-- Return all 4 shards WITHOUT paying the 15g -> MUST NOT auto-settle while game debt remains!
c3.openTrade("Thrallbro", { class = "WARRIOR" })
L3.returnAll("Thrallbro")
c3.completeTrade()
run(1)
trec = L3.findOpen("Thrallbro")
check(trec ~= nil and L3.heldStats(trec) == 0 and L3.gameBalance(trec) == -150000,
  "returning all crafting mats does NOT auto-settle while -15g game debt remains")

-- Guards on putGoldInTrade: trade closed, wrong partner, combat
local ok, msg = L3.putGoldInTrade(150000, "Thrallbro")
check(not ok and msg:find("Open trade"), "putGoldInTrade refuses when trade closed: " .. tostring(msg))

c3.openTrade("Morwen Hollowmere", { class = "PRIEST" })
ok, msg = L3.putGoldInTrade(150000, "Thrallbro")
check(not ok and msg:find("Thrallbro"), "putGoldInTrade refuses wrong trade partner: " .. tostring(msg))
c3.cancelTrade()

-- Open trade via L.openTradeWith (target & party!)
ok, msg = L3.openTradeWith("Thrallbro")
check(not ok and msg:find("Target Thrallbro"), "openTradeWith gives clear prompt when not targeted/in party: " .. tostring(msg))

c3.targetName, c3.targetClass = "Thrallbro", "WARRIOR"
c3.combat = true
ok, msg = L3.openTradeWith("Thrallbro")
check(not ok and msg:find("fight") and c3.initiatedTrade == nil, "openTradeWith refuses in combat with zero protected calls")
c3.combat = false

ok, msg = L3.openTradeWith("Thrallbro")
check(ok and c3.trade.open and c3.trade.partner == "Thrallbro" and c3.initiatedTrade.unit == "target",
  "openTradeWith opens trade with targeted player: " .. tostring(msg))

-- Combat guard on putGoldInTrade
c3.combat = true
local beforeMoneyCalls = c3.tradeMoneyCalls or 0
ok, msg = L3.putGoldInTrade(150000, "Thrallbro")
check(not ok and msg:find("fight") and (c3.tradeMoneyCalls or 0) == beforeMoneyCalls,
  "putGoldInTrade refuses in combat with zero SetTradeMoney calls")
c3.combat = false

-- Partial payment: pay 6g -> gameBalance reduces from -15g to -9g (stays open!)
ok, msg = L3.putGoldInTrade(60000, "Thrallbro")
check(ok and c3.trade.playerMoney == 60000, "putGoldInTrade placed 6g")
c3.completeTrade()
run(1)
trec = L3.findOpen("Thrallbro")
check(trec ~= nil and L3.gameBalance(trec) == -90000,
  "partial 6g payment reduced game debt from -15g to -9g (got " .. tostring(trec and L3.gameBalance(trec)) .. ")")

-- Shortage check: drop carried gold to 4g while owing 9g -> places 4g and warns short 5g!
c3.money = 40000
c3.openTrade("Thrallbro", { class = "WARRIOR" })
ok, msg = L3.putGoldInTrade(nil, "Thrallbro") -- nil defaults to full remaining debt (9g)
check(ok and c3.trade.playerMoney == 40000 and msg:find("short"),
  "shortage places carried 4g and reports short 5g: " .. tostring(msg))
c3.cancelTrade()

-- Restore carried gold to 20g, click Pay in Live Trade Drawer -> idempotent, then complete -> auto-settles!
c3.money = 200000
c3.openTrade("Thrallbro", { class = "WARRIOR" })
local drawer = L3.drawer
check(shown(drawer and drawer.frame), "Live Trade Drawer opens for Thrallbro game debt")
check(shown(drawer.payBtn), "Live Trade Drawer shows Pay button for owed game debt")
FakeGame.click(c3, drawer.payBtn)
check(c3.trade.playerMoney == 90000, "clicking drawer Pay button placed exact 9g via SetTradeMoney")
local callsAfterPay = c3.tradeMoneyCalls
ok, msg = L3.putGoldInTrade(nil, "Thrallbro")
check(ok and msg:find("Already") and c3.tradeMoneyCalls == callsAfterPay,
  "putGoldInTrade is idempotent when exact amount already in trade")

c3.completeTrade()
run(1)
check(L3.findOpen("Thrallbro") == nil, "full debt payment auto-settled Thrallbro")
check(#L3.db().history == 1 and L3.db().history[1].statusNote == "Debt paid",
  "settled history notes Debt paid: " .. tostring(L3.db().history[1] and L3.db().history[1].statusNote))

-- Incoming payment netting: Morwen owes us 10g, she trades us 10g -> auto-settles!
L3.recordGame("Morwen Hollowmere", 100000, { game = "deathroll", stake = 100000, won = true, note = "Deathroll (10g)" })
c3.openTrade("Morwen Hollowmere", { class = "PRIEST", targetMoney = 100000 })
c3.completeTrade()
run(1)
check(L3.findOpen("Morwen Hollowmere") == nil and L3.db().history[1].partner == "Morwen Hollowmere",
  "incoming gold trade matching owed balance auto-settles cleanly")

-- Reopen restores gameBalance & games cleanly
L3.reopen(L3.db().history[1].id)
check(L3.findOpen("Morwen Hollowmere") ~= nil and #(L3.findOpen("Morwen Hollowmere").games or {}) == 1,
  "reopen preserves game entries")
print("game-tally-ledger: unified mats+games, Pay gold, partial/full netting, auto-settle, and reopen ok")

-- -------------------- 4. UI: Table Tab pills, /ff ledger Game Tab & Open Trade, non-overlap, zero taint --
local cUI = mkClient({ money = 500000 })
local LUI = cUI.ns.tradeLedger
cUI.group = { members = { { name = "Thrallbro", class = "WARRIOR" }, { name = "Morwen Hollowmere", class = "PRIEST" } } }

LUI.recordGame("Thrallbro", -150000, { game = "deathroll", stake = 150000, won = false, note = "Deathroll (15g)" })
LUI.recordGame("Morwen Hollowmere", 100000, { game = "liarsdice", stake = 100000, won = true, note = "Liar's Dice (10g buy-in)" })

local sum = LUI.gameSummary("Thrallbro")
check(sum.owedByMe == 150000 and sum.owedToMe == 100000 and sum.net == -50000 and sum.debtors == 2 and sum.focusBalance == -150000,
  "gameSummary reports exact totals and focus balance")

-- Deathroll UI Tab pill
local DRUI = cUI.ns.rpDeathrollUI
DRUI.open()
run(1)
check(DRUI.tabBtn ~= nil and shown(DRUI.tabBtn), "Deathroll UI displays Tab pill button")
local drTabLabel = DRUI.tabBtn.labelText and DRUI.tabBtn.labelText:GetText() or ""
check(drTabLabel:find("Tab", 1, true), "Deathroll Tab pill shows Tab balance: " .. tostring(drTabLabel))
-- Non-overlap on Deathroll header row
do
  local buttons = { DRUI.socialBtn, DRUI.guideBtn, DRUI.tabBtn, DRUI.muteBtn, DRUI.closeBtn }
  for i = 1, #buttons do
    local aL, aB, aW, aH = FakeGame.rect(cUI, buttons[i])
    for j = i + 1, #buttons do
      local bL, bB, bW, bH = FakeGame.rect(cUI, buttons[j])
      check(not rectOverlaps(aL, aB, aW, aH, bL, bB, bW, bH),
        "Deathroll header buttons " .. i .. " and " .. j .. " must not overlap")
    end
  end
end

-- Clicking Deathroll Tab pill opens /ff ledger pre-selected on active game debtor!
FakeGame.click(cUI, DRUI.tabBtn)
check(shown(LUI.window and LUI.window.frame), "clicking Deathroll Tab pill opens /ff ledger")
check(LUI.window.selectedRec ~= nil, "/ff ledger selects an active debtor")

-- Verify /ff ledger shows Game Tab section, Pay button, Undo button, and Open Trade button with zero overlap
local w = LUI.window
local thrall = LUI.findOpen("Thrallbro")
w.pickId = thrall.id
LUI.drawWindow()
local sawGameHead, sawGameRow = false, false
for _, r in ipairs(w.detailRows) do
  if shown(r) and r.spec then
    if r.spec.kind == "head" and r.spec.section == "games" then sawGameHead = true end
    if r.spec.kind == "gameSummary" or r.spec.kind == "game" then sawGameRow = true end
  end
end
check(sawGameHead and sawGameRow, "/ff ledger renders Game Tab section and game entries")
check(shown(w.payBtn) and shown(w.tradeBtn) and shown(w.undoGameBtn),
  "/ff ledger shows Pay, Undo, and Open Trade buttons in footer")
do
  local fBtns = { w.payBtn, w.undoGameBtn, w.tradeBtn }
  for i = 1, #fBtns do
    local aL, aB, aW, aH = FakeGame.rect(cUI, fBtns[i])
    for j = i + 1, #fBtns do
      local bL, bB, bW, bH = FakeGame.rect(cUI, fBtns[j])
      check(not rectOverlaps(aL, aB, aW, aH, bL, bB, bW, bH),
        "/ff ledger footer buttons must not overlap")
    end
  end
end

-- Clicking Open Trade in /ff ledger opens trade with party member Thrallbro!
FakeGame.click(cUI, w.tradeBtn)
check(cUI.trade.open and cUI.trade.partner == "Thrallbro" and cUI.initiatedTrade.unit == "party1",
  "clicking Open Trade in /ff ledger initiates trade with party member Thrallbro")
cUI.cancelTrade()
FakeGame.pressEscape(cUI)
DRUI.close()

-- Liar's Dice UI Tab pill
local LDUI = cUI.ns.rpLiarsDiceUI
LDUI.open()
run(1)
check(LDUI.tabBtn ~= nil and shown(LDUI.tabBtn), "Liar's Dice UI displays Tab pill button")
do
  local buttons = { LDUI.rulesBtn, LDUI.socialBtn, LDUI.tabBtn, LDUI.guideBtn, LDUI.muteBtn, LDUI.closeBtn }
  for i = 1, #buttons do
    local aL, aB, aW, aH = FakeGame.rect(cUI, buttons[i])
    for j = i + 1, #buttons do
      local bL, bB, bW, bH = FakeGame.rect(cUI, buttons[j])
      check(not rectOverlaps(aL, aB, aW, aH, bL, bB, bW, bH),
        "Liar's Dice header buttons " .. i .. " and " .. j .. " must not overlap")
    end
  end
end
FakeGame.click(cUI, LDUI.tabBtn)
check(shown(LUI.window and LUI.window.frame), "clicking Liar's Dice Tab pill opens /ff ledger")

-- Live update check: settling debts refreshes Deathroll/Liar's Dice Tab pill automatically!
LUI.markDone("Thrallbro", "Forgiven")
LUI.markDone("Morwen Hollowmere", "Forgiven")
local ldTabAfter = LDUI.tabBtn.labelText and LDUI.tabBtn.labelText:GetText() or ""
check(ldTabAfter == "Tab", "Tab pill resets to plain 'Tab' live when balances settle (got " .. tostring(ldTabAfter) .. ")")

-- Zero errors, zero UISpecialFrames, zero taint across all clients!
for _, cl in ipairs({ c, c3, cUI }) do
  check(#cl._errors == 0, "zero Lua errors: " .. table.concat(cl._errors, " | "))
  check(#cl.env.UISpecialFrames == 0, "UISpecialFrames untouched")
  check(#FakeGame.tainted(cl) == 0, "ZERO Blizzard frame taint: " .. table.concat(FakeGame.tainted(cl), ", "))
end
print("game-tally-ledger: table Tab pills, /ff ledger Game Tab, Open Trade, non-overlap, and zero taint ok")
