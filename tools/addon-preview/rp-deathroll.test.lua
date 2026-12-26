-- FantasyForce Build 46 Workstream 1: Interactive Deathroll Gambling RP (RpDeathroll.lua)
-- Tests TOC order, R.RESERVED & R.parse, DR.parseArgs, targeted & open-table state machines,
-- CHAT_MSG_SYSTEM tracking (zero auto-chat), RandomRoll(1, cap) calls, stakes-aware roll pools
-- (normal / tense / coinflip), nudge, win/lose reset, turn-1 edge cases, 180s timeout expiry,
-- secret-value safety, zero taint, and exhaustive 112-line audit across all 7 voices x 6 races
-- x light/thick x 4 chat channels.
-- Run by kos.test.ts.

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

local function mk(name, race, extra)
  local opts = { name = name, class = "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    level = 60, sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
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
  for i = from or 1, #(c.chat or {}) do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end

local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" })
local DR, R, V, rp = Z.ns.RpDeathroll, Z.ns.RpLines, Z.ns.RpVoices, Z.ns.rp

-- ================================================================ PART 1 ==
-- TOC relative load order, exports, R.RESERVED, and R.parse
do
  local rrIdx, drIdx, rlIdx
  for i, f in ipairs(ADDON_FILES) do
    if f == "RpRollReact.lua" then rrIdx = i
    elseif f == "RpDeathroll.lua" then drIdx = i
    elseif f == "RpLines.lua" then rlIdx = i end
  end
  check(drIdx ~= nil, "RpDeathroll.lua listed in FantasyForce.toc")
  check(rrIdx and rlIdx and drIdx > rrIdx and drIdx < rlIdx,
    "RpDeathroll.lua loaded after RpRollReact.lua and before RpLines.lua (rr=" .. tostring(rrIdx) .. ", dr=" .. tostring(drIdx) .. ", rl=" .. tostring(rlIdx) .. ")")

  check(type(DR) == "table", "ns.RpDeathroll exported")
  check(DR.TIMEOUT == 180, "DR.TIMEOUT == 180, got " .. tostring(DR.TIMEOUT))
  check(DR.DEFAULT_CAP == 500 and DR.DEFAULT_MAX == 500, "DR.DEFAULT_CAP == 500, got " .. tostring(DR.DEFAULT_CAP))
  check(type(DR.wagerTier) == "function", "DR.wagerTier exported")
  check(type(DR.POOLS) == "table", "DR.POOLS exported")
  check(type(DR.parseArgs) == "function", "DR.parseArgs exported")
  check(type(DR.start) == "function", "DR.start exported")
  check(type(DR.reset) == "function", "DR.reset exported")
  check(type(DR.onSystemRoll) == "function", "DR.onSystemRoll exported")
  check(type(DR.action) == "function", "DR.action exported")
  check(type(DR.linesFor) == "function", "DR.linesFor exported")
  check(type(DR.pick) == "function", "DR.pick exported")
  check(type(DR.statusText) == "function", "DR.statusText exported")
  check(type(rp.sendGamble) == "function", "rp.sendGamble exported")

  check(R.RESERVED.gamble == true, "R.RESERVED.gamble == true")
  check(R.RESERVED.deathroll == true, "R.RESERVED.deathroll == true")
  check(R.RESERVED.dr == true, "R.RESERVED.dr == true")
  check(R.RESERVED.bet == true, "R.RESERVED.bet == true")

  local p1 = R.parse("gamble 50g")
  check(p1.verb == "gamble" and p1.rest == "50g", "R.parse('gamble 50g')")
  local p2 = R.parse("deathroll reset")
  check(p2.verb == "gamble" and p2.rest == "reset", "R.parse('deathroll reset')")
  local p3 = R.parse("dr status")
  check(p3.verb == "gamble" and p3.rest == "status", "R.parse('dr status')")
  local p4 = R.parse("bet")
  check(p4.verb == "gamble" and p4.rest == "", "R.parse('bet')")
end

-- ================================================================ PART 2 ==
-- DR.parseArgs tests
do
  local a0 = DR.parseArgs("")
  check(a0.cmd == "play" and a0.wagerText == "10g" and a0.startMax == 500 and not a0.explicit,
    "empty args default to 10g / 500")
  local ac = DR.parseArgs("50c")
  check(ac.cmd == "play" and ac.wagerText == "50c" and ac.startMax == 500 and ac.explicit,
    "50c -> 500")
  local a1 = DR.parseArgs("10g")
  check(a1.cmd == "play" and a1.wagerText == "10g" and a1.startMax == 500 and a1.explicit,
    "10g -> 500, never the loot roll's 1-100")
  local a2 = DR.parseArgs("50g")
  check(a2.cmd == "play" and a2.wagerText == "50g" and a2.startMax == 500 and a2.explicit,
    "50g -> 500")
  local a3 = DR.parseArgs("100g")
  check(a3.cmd == "play" and a3.wagerText == "100g" and a3.startMax == 1000 and a3.explicit,
    "100g -> 1000")
  local a4 = DR.parseArgs("5000g")
  check(a4.cmd == "play" and a4.wagerText == "5000g" and a4.startMax == 10000,
    "5000g clamps cap to 10000")
  local a5 = DR.parseArgs("5s")
  check(a5.cmd == "play" and a5.wagerText == "5s" and a5.startMax == 50 and a5.explicit,
    "5s -> 50")
  local a6 = DR.parseArgs("500s")
  check(a6.cmd == "play" and a6.wagerText == "500s" and a6.startMax == 1000,
    "500s clamps cap to 1000")
  local a7 = DR.parseArgs("500")
  check(a7.cmd == "play" and a7.wagerText == nil and a7.startMax == 500 and a7.explicit,
    "plain 500 -> cap 500, wagerText nil")
  local a8 = DR.parseArgs("1000")
  check(a8.cmd == "play" and a8.wagerText == nil and a8.startMax == 1000,
    "plain 1000 -> cap 1000, wagerText nil")
  local a9 = DR.parseArgs("1")
  check(a9.cmd == "play" and a9.wagerText == nil and a9.startMax == 2,
    "plain 1 clamps cap to 2")
  local a10 = DR.parseArgs("999999")
  check(a10.cmd == "play" and a10.wagerText == nil and a10.startMax == 100000,
    "plain 999999 clamps cap to 100000")
  check(DR.parseArgs("reset").cmd == "reset", "reset")
  check(DR.parseArgs("cancel").cmd == "reset", "cancel")
  check(DR.parseArgs("stop").cmd == "reset", "stop")
  check(DR.parseArgs("status").cmd == "status", "status")
  check(DR.parseArgs("RESET").cmd == "reset", "case-insensitive RESET")
end

-- ================================================================ PART 3 ==
-- Full targeted Deathroll walkthrough (win), self-loss, turn-1 loss, early opponent roll
do
  DR.reset()
  Z.targetName, Z.targetHostile, Z.targetNpc = "Thorgar", nil, nil

  -- 1. /rp gamble 25g targeting Thorgar -> 1 challenge line, NO initial RandomRoll (Offer -> Decide Wager -> Roll)
  local nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  check(slash(Z, "/rp gamble 25g"), "/rp gamble 25g succeeds")
  local out1 = sent(Z, nSaid)
  check(#out1 == 1, "1 SendChatMessage on offer, got " .. #out1)
  local out1s = table.concat(out1, " "); check(out1s:find("Thorgar", 1, true), "offer names Thorgar: " .. out1s)
  check(out1s:find("25g", 1, true), "offer names 25g: " .. out1s)
  check(out1s:find("1-250", 1, true) and out1s:find("first to 1 loses", 1, true),
    "offer explains rules with 1-250: " .. out1[1])
  check(#Z.rolls == nRolls, "offer does NOT call RandomRoll initially")
  check(DR.game and DR.game.offerOnly == true and DR.game.opponentAccepted == false, "offer initialized offerOnly=true, opponentAccepted=false")

  check(DR.game and DR.game.state == "opening" and DR.game.opponent == "Thorgar" and DR.game.cap == 250 and not DR.game.openTable,
    "game initialized in opening state")

  -- 2. System event: Zuljin rolls 84 (1-250) -> cap=84, turn="them", ZERO auto-chat
  nSaid = #(Z.said or {})
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 84 (1-250)")
  check(#(Z.said or {}) == nSaid, "opening system roll sends ZERO auto-chat")
  check(DR.game.state == "active" and DR.game.cap == 84 and DR.game.turn == "them" and DR.game.rolls == 1,
    "after opening roll: active, cap=84, turn=them")

  -- 3. /rp gamble while turn=="them" -> nudges Thorgar to /roll 84, NO RandomRoll
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  check(slash(Z, "/rp gamble"), "/rp gamble nudge succeeds")
  local outNudge = sent(Z, nSaid)
  check(#outNudge == 1, "nudge emits 1 SendChatMessage")
  local outNudgeS = table.concat(outNudge, " "); check(outNudgeS:find("Thorgar", 1, true) and outNudgeS:find("84", 1, true),
    "nudge names Thorgar and cap 84: " .. outNudge[1])
  check(#Z.rolls == nRolls, "nudge does NOT call RandomRoll")

  -- Unrelated rolls ignored (wrong player, wrong cap, wrong min)
  Z.fire("CHAT_MSG_SYSTEM", "Bystander rolls 50 (1-84)")
  check(DR.game.cap == 84 and DR.game.turn == "them", "bystander roll ignored in targeted game")
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 50 (1-100)")
  check(DR.game.cap == 84 and DR.game.turn == "them", "wrong-cap roll ignored")
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 50 (2-84)")
  check(DR.game.cap == 84 and DR.game.turn == "them", "non-1 min roll ignored")
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 50 (1-84)")
  check(DR.game.cap == 84 and DR.game.turn == "them", "own out-of-turn roll ignored")

  -- 4. System event: Thorgar rolls 9 (1-84) -> cap=9, turn="me", local prompt, ZERO auto-chat
  nSaid = #(Z.said or {})
  local chatBefore = #(Z.chat or {})
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar-Forever rolls 9 (1-84)")
  check(#(Z.said or {}) == nSaid, "opponent roll sends ZERO auto-chat")
  check(DR.game.cap == 9 and DR.game.turn == "me" and DR.game.rolls == 2,
    "after Thorgar 9: cap=9, turn=me")
  check(printed(Z, "[Deathroll] Thorgar rolled 9 (1-84)! Press /rp gamble to roll 1-9!", chatBefore + 1),
    "prints crisp local prompt for player's turn")

  -- Verify DR.action classifies cap 9 as roll_tense
  local actT, poolT = DR.action(now)
  check(actT == "roll" and poolT == "roll_tense", "cap 9 -> roll / roll_tense, got " .. tostring(actT) .. "/" .. tostring(poolT))

  -- 5. /rp gamble -> speaks roll_tense + calls RandomRoll(1, 9)
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  check(slash(Z, "/rp gamble"), "/rp gamble roll_tense succeeds")
  local outTense = sent(Z, nSaid)
  check(#outTense == 1, "roll_tense emits 1 SendChatMessage")
  check(table.concat(outTense, " "):find("9", 1, true), "roll_tense mentions cap 9: " .. table.concat(outTense, " "))
  check(#Z.rolls == nRolls + 1 and Z.rolls[#Z.rolls].min == 1 and Z.rolls[#Z.rolls].max == 9,
    "roll_tense called RandomRoll(1, 9)")

  -- 6. System event: Zuljin rolls 2 (1-9) -> cap=2, turn="them"
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 2 (1-9)")
  check(DR.game.cap == 2 and DR.game.turn == "them", "after Zuljin 2: cap=2, turn=them")

  -- 7. System event: Thorgar rolls 1 (1-2) -> state="won", ZERO auto-chat -> next /rp gamble celebrates & resets!
  nSaid = #(Z.said or {})
  chatBefore = #(Z.chat or {})
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 1 (1-2)")
  check(#(Z.said or {}) == nSaid, "winning roll sends ZERO auto-chat")
  check(DR.game.state == "won", "state transitions to won")
  check(printed(Z, "Thorgar rolled 1 (1-2)", chatBefore + 1), "local win prompt printed")

  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  check(slash(Z, "/rp gamble"), "/rp gamble victory celebration succeeds")
  local outWin = sent(Z, nSaid)
  check(#outWin == 1, "win celebration emits 1 SendChatMessage")
  local outWinS = table.concat(outWin, " "); check(outWinS:find("Thorgar", 1, true) and outWinS:find("25g", 1, true),
    "win celebration names Thorgar and 25g: " .. outWin[1])
  check(#Z.rolls == nRolls, "win celebration does NOT call RandomRoll")
  check(DR.game == nil, "game resets to idle after win celebration")
  check(DR.lastResult and DR.lastResult.state == "won" and DR.lastResult.settled, "the result is kept until it's cleared")

  -- 8. Self-loss walkthrough (including roll_coinflip on cap==2!)
  Z.targetName = "Thorgar"
  check(slash(Z, "/rp gamble 10g"), "start second game for self-loss")
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 5 (1-500)")
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 2 (1-5)")
  local actC, poolC = DR.action(now)
  check(actC == "roll" and poolC == "roll_coinflip", "cap 2 -> roll / roll_coinflip")
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  check(slash(Z, "/rp gamble"), "roll_coinflip succeeds")
  local nCf = #sent(Z, nSaid); check(nCf == 1 and #Z.rolls == nRolls + 1 and Z.rolls[#Z.rolls].max == 2,
    "roll_coinflip spoke 1 line and rolled 1")
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 1 (1-2)")
  check(DR.game and DR.game.state == "lost", "Zuljin rolling 1 sets state = lost")
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  check(slash(Z, "/rp gamble"), "lose reaction succeeds")
  local outLose = sent(Z, nSaid)
  local outLoseS = table.concat(outLose, " "); check(#outLose == 1 and outLoseS:find("Thorgar", 1, true) and outLoseS:find("10g", 1, true),
    "lose reaction names Thorgar and 10g: " .. tostring(outLose[1]))
  check(#Z.rolls == nRolls, "lose reaction does NOT call RandomRoll")
  check(DR.game == nil, "game resets to idle after lose reaction")

  -- 9. Turn-1 self-loss (1-500 -> 1!)
  Z.targetName = "Thorgar"
  check(slash(Z, "/rp gamble 10g"), "start game for turn-1 self-loss")
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 1 (1-500)")
  check(DR.game and DR.game.state == "lost", "turn-1 roll of 1 sets state = lost")
  check(slash(Z, "/rp gamble"), "turn-1 lose reaction clears game")
  check(DR.game == nil, "cleared after turn-1 lose")

  -- 10. Opponent rolls 1-N before player's own opening roll lands
  Z.targetName = "Thorgar"
  check(slash(Z, "/rp gamble 50g"), "start game for early opponent roll")
  check(DR.game.state == "opening" and DR.game.cap == 500, "opening at 500")
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 120 (1-500)")
  check(DR.game.state == "active" and DR.game.cap == 120 and DR.game.turn == "me",
    "early opponent roll advances to active, cap=120, turn=me")
  local actN, poolN = DR.action(now)
  check(actN == "roll" and poolN == "roll_normal", "cap 120 -> roll / roll_normal")
  DR.reset()
end

-- ================================================================ PART 4 ==
-- Open-table, aliases, status/reset, 180s expiry, Shift/Alt, secret safety
do
  DR.reset()
  Z.targetName = nil

  -- Open-table untargeted offer asks about the first challenger who rolls 1-cap, then locks onto them
  local nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  check(slash(Z, "/rp deathroll 500"), "untargeted /rp deathroll 500 succeeds")
  local outOpen = sent(Z, nSaid)
  local outOpenS = table.concat(outOpen, " "); check(#outOpen == 1 and outOpenS:find("1-500", 1, true) and outOpenS:find("friendly stakes", 1, true),
    "open offer explains 1-500 for friendly stakes: " .. tostring(outOpen[1]))
  check(#Z.rolls == nRolls, "open-table /rp deathroll 500 does NOT call RandomRoll initially")
  check(DR.game and DR.game.offerOnly == true and DR.game.opponentAccepted == false, "open-table offer waits for acceptance")
  check(DR.game and DR.game.openTable == true and DR.game.opponent == nil and DR.game.wager == nil,
    "openTable true, opponent nil, wager nil")

  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 210 (1-500)")
  check(DR.game.cap == 210 and DR.game.turn == "them" and DR.game.openTable == true, "still openTable awaiting challenger")
  Z.fire("CHAT_MSG_SYSTEM", "Mira-Forever rolls 45 (1-210)")
  check(DR.game.openTable == true and DR.game.cap == 210 and DR.action(now) == "claim", "nobody is seated without your word")
  check(slash(Z, "/rp gamble"), "/rp gamble seats the challenger")
  check(DR.game.opponent == "Mira" and DR.game.openTable == false and DR.game.cap == 45 and DR.game.turn == "me",
    "open table locked onto Mira on her 1-210 roll once seated")
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 30 (1-45)")
  Z.fire("CHAT_MSG_SYSTEM", "Kettle rolls 12 (1-30)")
  check(DR.game.cap == 30 and DR.game.turn == "them" and DR.game.opponent == "Mira",
    "bystander Kettle ignored once opponent locked to Mira")

  -- /rp dr status -> local print, 0 chat sends, 0 RandomRoll
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  local chatBefore = #(Z.chat or {})
  check(slash(Z, "/rp dr status"), "/rp dr status succeeds")
  check(#(Z.said or {}) == nSaid and #Z.rolls == nRolls, "status sends 0 chat and 0 rolls")
  check(printed(Z, "Mira", chatBefore + 1) and printed(Z, "1-30", chatBefore + 1),
    "status prints opponent and cap locally")

  -- /rp bet reset -> resets game cleanly, 0 chat sends, 0 RandomRoll
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  chatBefore = #(Z.chat or {})
  check(slash(Z, "/rp bet reset"), "/rp bet reset succeeds")
  check(#(Z.said or {}) == nSaid and #Z.rolls == nRolls, "reset sends 0 chat and 0 rolls")
  check(DR.game == nil, "reset clears DR.game")
  check(printed(Z, "[Deathroll]", chatBefore + 1), "reset prints local notice")

  -- 180s inactivity timeout
  Z.targetName = "Thorgar"
  check(slash(Z, "/rp gamble 10g"), "start game for timeout test")
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 55 (1-500)")
  check(DR.action(now + 180) == "nudge", "at exact 180s game is still alive")
  check(DR.action(now + 181) == "offer", "past 180s game expires and returns offer")
  check(DR.game == nil, "expired game off the table")
  check(DR.stalled and DR.stalled.cap == 55, "and stalled, not deleted")
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 20 (1-55)")
  check(DR.game and DR.game.cap == 20 and DR.game.turn == "me" and DR.stalled == nil, "a late roll by the opponent brings it back")
  DR.reset()

  -- Shift (PARTY) and Alt (EMOTE) modifiers respected
  Z.env.IsInGroup = function() return true end
  Z.targetName = "Thorgar"
  Z.shift = true
  nSaid = #(Z.said or {})
  check(slash(Z, "/rp gamble 10g"), "Shift /rp gamble sends to PARTY")
  Z.shift = false
  local outP = sent(Z, nSaid)
  check(#outP == 1 and outP[#outP]:find("^PARTY: "), "Shift sends 1 msg ending in PARTY: " .. tostring(outP[#outP]))

  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 40 (1-500)")
  Z.alt = true
  nSaid = #(Z.said or {})
  check(slash(Z, "/rp gamble"), "Alt /rp gamble sends EMOTE")
  Z.alt = false
  local outE = sent(Z, nSaid)
  check(#outE == 1 and outE[1]:find("^EMOTE: "), "Alt sends 1 EMOTE message: " .. tostring(outE[1]))
  Z.env.IsInGroup = nil
  DR.reset()

  -- Secret-value safety
  local secretVal = {}
  local prevSecret = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == secretVal end
  Z.targetName = "Thorgar"
  slash(Z, "/rp gamble 10g")
  local ok1 = pcall(function() Z.fire("CHAT_MSG_SYSTEM", secretVal, secretVal) end)
  local ok2 = pcall(function() DR.onSystemRoll(secretVal, "Zuljin", now) end)
  local ok3 = pcall(function() DR.onSystemRoll("Zuljin rolls 50 (1-100)", secretVal, now) end)
  local ok4 = pcall(function() DR.parseArgs(secretVal) end)
  check(ok1 and ok2 and ok3 and ok4, "secret values never error")
  check(DR.game and DR.game.state == "opening" and DR.game.cap == 500, "secret roll does not mutate game")
  Z.env.issecretvalue = prevSecret
  DR.reset()
end

-- ================================================================ PART 5 ==
-- Exhaustive 112-line audit across all 7 voices x 6 races x light/thick x 4 channels
do
  local VALID_ANIM = {}
  for _, a in ipairs(R.ANIMS) do VALID_ANIM[a:upper()] = true end
  local VALID_TOKENS = { opponent = true, cap = true, wager = true, rules = true }
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  local GENDER_WORDS = {
    "[Hh]e", "[Ss]he", "[Hh]im", "[Hh]er", "[Hh]is", "[Hh]imself", "[Hh]erself",
    "[Mm]an", "[Ww]oman", "[Mm]en", "[Ww]omen", "[Ll]ad", "[Ll]ass", "[Ll]ads", "[Ll]asses",
    "[Bb]rother", "[Ss]ister", "[Bb]rothers", "[Ss]isters", "[Bb]oy", "[Gg]irl", "[Gg]uy", "[Gg]al",
  }
  local POOL_KEYS = { "offer_target", "offer_open", "roll_normal", "roll_tense", "roll_coinflip", "nudge", "win", "lose" }
  local QUOTE = '"'
  local seen = {}
  local totalLines = 0

  for _, poolKey in ipairs(POOL_KEYS) do
    local byVoice = DR.POOLS[poolKey]
    check(type(byVoice) == "table", "DR.POOLS has pool: " .. poolKey)
    for _, v in ipairs(V.VOICES) do
      local list = byVoice[v.key]
      check(type(list) == "table" and #list == 2,
        poolKey .. "." .. v.key .. ": expected 2 lines, got " .. tostring(list and #list))
      local emoteCount = 0
      for i, e in ipairs(list) do
        local where = poolKey .. "." .. v.key .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", where .. ": say or emote")
        check(type(text) == "string" and text ~= "", where .. ": non-empty text")
        check(not seen[text], where .. ": duplicate line (also in " .. tostring(seen[text]) .. "): " .. text)
        seen[text] = where
        totalLines = totalLines + 1
        if kind == "emote" then emoteCount = emoteCount + 1 end
        for b = 1, #text do
          local code = string.byte(text, b)
          check(code >= 32 and code <= 126, where .. ": pure 7-bit ASCII only (byte " .. code .. "): " .. text)
        end
        for tok in text:gmatch("{(%a+)}") do
          check(VALID_TOKENS[tok:lower()], where .. ": unknown token {" .. tok .. "}: " .. text)
        end
        local padded = " " .. text .. " "
        for _, bad in ipairs(GENDER_WORDS) do
          check(not padded:find("[^%a']" .. bad .. "[^%a']"), where .. ": gender-neutral violation (" .. bad .. "): " .. text)
        end
        check(not R.isOutdoorLine(text), where .. ": must be indoor-safe (no tavern/campfire/inn): " .. text)
        if kind == "emote" then
          check(text:match("^%l"), where .. ": emote starts lowercase: " .. text)
          local q = select(2, text:gsub(QUOTE, ""))
          check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), where .. ": valid emote quotes: " .. text)
        end
        if anim ~= nil then
          check(anim == anim:upper(), where .. ": anim uppercase: " .. tostring(anim))
          check(not R.TALK_ANIMS[anim], where .. ": banned TALK_ANIMS token: " .. tostring(anim))
          check(VALID_ANIM[anim], where .. ": valid R.ANIMS token: " .. tostring(anim))
        end
      end
      check(emoteCount >= 1, poolKey .. "." .. v.key .. ": at least 1 emote line for Alt-click")
    end
  end
  check(totalLines == #V.VOICES * #POOL_KEYS * 2, "expected " .. (#V.VOICES * #POOL_KEYS * 2) .. " total lines, got " .. totalLines)

  -- Stress render every line across all 7 voices x 6 races x light/thick x 4 chat channels
  local WORST_CTX = { opponent = "TheodoraMoonstar", cap = 10000, wager = "1000g" }
  for _, v in ipairs(V.VOICES) do
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local who = R.who({ voice = v.key, race = race, strength = strength, class = "MAGE", raceName = "Human" })
        for _, poolKey in ipairs(POOL_KEYS) do
          local lines = DR.linesFor(who, poolKey, WORST_CTX)
          check(#lines == 2, "linesFor returned 2 lines for " .. v.key .. "/" .. race .. "/" .. poolKey)
          for i, line in ipairs(lines) do
            local label = v.key .. "/" .. race .. "/" .. strength .. "/" .. poolKey .. "[" .. i .. "]"
            check(type(line.text) == "string" and line.text ~= "", label .. ": non-empty")
            check(not line.text:find("[{}]"), label .. ": no unfilled tokens: " .. line.text)
            check(#line.text <= R.LIMIT, label .. ": <= 253B (got " .. #line.text .. "B): " .. line.text)
            for b = 1, #line.text do
              local code = string.byte(line.text, b)
              check(code >= 32 and code <= 126, label .. ": rendered pure 7-bit ASCII (byte " .. code .. ")")
            end
            for _, ch in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
              local out = R.outgoing(line, ch, false, false)
              check(#out == 1 and #out[1].text <= R.CHAT_LIMIT,
                label .. " (" .. ch .. "): R.outgoing 1 msg <= 255B (got " .. tostring(out[1] and #out[1].text) .. ")")
            end
          end
        end
      end
    end
  end

  -- Accent-trap opponent name preservation (especially "Theodora" under thick Troll accent!)
  local trollWho = R.who({ voice = "jovial", race = "troll", strength = "thick", class = "MAGE" })
  for _, poolKey in ipairs({ "offer_target", "roll_normal", "roll_tense", "roll_coinflip", "nudge", "win", "lose" }) do
    local lines = DR.linesFor(trollWho, poolKey, { opponent = "Theodora", cap = 42, wager = "100g" })
    for i, line in ipairs(lines) do
      check(line.text:find("Theodora", 1, true),
        "thick Troll accent preserved Theodora in " .. poolKey .. "[" .. i .. "]: " .. line.text)
    end
  end

  local traps = {
    { race = "troll", name = "Friend" },
    { race = "orc", name = "Great" },
    { race = "tauren", name = "Fast" },
    { race = "undead", name = "Alive" },
    { race = "skyborne", name = "Ground" },
  }
  for _, trap in ipairs(traps) do
    local who = R.who({ voice = "cunning", race = trap.race, strength = "thick", class = "MAGE" })
    local lines = DR.linesFor(who, "nudge", { opponent = trap.name, cap = 50, wager = "25g" })
    for i, line in ipairs(lines) do
      check(line.text:find(trap.name, 1, true),
        trap.race .. " thick accent preserved opponent " .. trap.name .. ": " .. line.text)
    end
  end
end

-- ================================================================ PART 6 ==
-- 10-Tier Wager Coin-Stack Classification (DR.wagerTier) & First-Opponent isAccept
do
  local cases = {
    { input = nil,          tier = "none",        tex = nil,                     copper = 0 },
    { input = "",           tier = "none",        tex = nil,                     copper = 0 },
    { input = "   ",        tier = "none",        tex = nil,                     copper = 0 },
    { input = "Open",       tier = "none",        tex = nil,                     copper = 0 },
    { input = "0",          tier = "none",        tex = nil,                     copper = 0 },
    { input = "50c",        tier = "copper",      tex = "RpDrPotCopper.tga",     copper = 50 },
    { input = "99 copper",  tier = "copper",      tex = "RpDrPotCopper.tga",     copper = 99 },
    { input = "1s",         tier = "silver_low",  tex = "RpDrPotSilverLow.tga",  copper = 100 },
    { input = "100c",       tier = "silver_low",  tex = "RpDrPotSilverLow.tga",  copper = 100 },
    { input = "10s",        tier = "silver_low",  tex = "RpDrPotSilverLow.tga",  copper = 1000 },
    { input = "24s 99c",    tier = "silver_low",  tex = "RpDrPotSilverLow.tga",  copper = 2499 },
    { input = "25s",        tier = "silver_high", tex = "RpDrPotSilverHigh.tga", copper = 2500 },
    { input = "50 silver",  tier = "silver_high", tex = "RpDrPotSilverHigh.tga", copper = 5000 },
    { input = "99s 99c",    tier = "silver_high", tex = "RpDrPotSilverHigh.tga", copper = 9999 },
    { input = "1g",         tier = "gold_1",      tex = "RpDrPotGoldSingle.tga", copper = 10000 },
    { input = "1g 50s",     tier = "gold_1",      tex = "RpDrPotGoldSingle.tga", copper = 15000 },
    { input = "1",          tier = "gold_1",      tex = "RpDrPotGoldSingle.tga", copper = 10000 },
    { input = "2g",         tier = "gold_2",      tex = "RpDrPotGoldLow.tga",    copper = 20000 },
    { input = "4g 99s",     tier = "gold_2",      tex = "RpDrPotGoldLow.tga",    copper = 49900 },
    { input = "5g",         tier = "gold_5",      tex = "RpDrPotGold5.tga",      copper = 50000 },
    { input = "5",          tier = "gold_5",      tex = "RpDrPotGold5.tga",      copper = 50000 },
    { input = "10g",        tier = "gold_10",     tex = "RpDrPotGold10.tga",     copper = 100000 },
    { input = "24g 50s",    tier = "gold_10",     tex = "RpDrPotGold10.tga",     copper = 245000 },
    { input = "25g",        tier = "gold_25",     tex = "RpDrPotGold25.tga",     copper = 250000 },
    { input = "50g",        tier = "gold_50",     tex = "RpDrPotGold50.tga",     copper = 500000 },
    { input = "100g",       tier = "hoard",       tex = "RpDrPotHoard.tga",      copper = 1000000 },
    { input = "250 gold",   tier = "hoard",       tex = "RpDrPotHoard.tga",      copper = 2500000 },
    { input = "150",        tier = "hoard",       tex = "RpDrPotHoard.tga",      copper = 1500000 },
  }
  for _, tc in ipairs(cases) do
    local k, info = DR.wagerTier(tc.input)
    check(k == tc.tier, "wagerTier(" .. tostring(tc.input) .. ") expected " .. tc.tier .. ", got " .. tostring(k))
    check(type(info) == "table" and info.tex == tc.tex and info.copper == tc.copper,
      "wagerTier(" .. tostring(tc.input) .. ") info mismatch: tex=" .. tostring(info and info.tex) .. " copper=" .. tostring(info and info.copper))
  end

  -- Secret-safe wagerTier
  local sec = {}
  local prevS = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == sec end
  local sk, sinfo = DR.wagerTier(sec)
  check(sk == "none" and sinfo.copper == 0, "wagerTier handles secret values safely")
  Z.env.issecretvalue = prevS

  -- First opponent roll emits isAccept=true once only
  local accepts = 0
  local unsub = DR.listen(function(ev, p)
    if ev == "roll" and type(p) == "table" and p.isAccept then accepts = accepts + 1 end
  end)
  DR.reset()
  DR.start({ opponent = "Thorgar", wager = "5g", startMax = 500 }, now)
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 240 (1-500)")
  check(accepts == 0, "own opening roll does not trigger isAccept")
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 88 (1-240)")
  check(accepts == 1, "first opponent roll triggers isAccept=true")
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 40 (1-88)")
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 19 (1-40)")
  check(accepts == 1, "second opponent roll does NOT re-trigger isAccept")
  unsub()
  DR.reset()

  -- 3-step Offer -> Decide Wager -> Roll flow via slash + addon sync
  Z.targetName = "Thorgar"
  local rollsStart = #(Z.rolls or {})
  check(slash(Z, "/rp gamble 15g"), "3-step /rp gamble 15g offers without rolling")
  check(#(Z.rolls or {}) == rollsStart, "Step 1 Offer emits zero RandomRoll calls")
  check(DR.game and DR.game.state == "opening" and DR.game.offerOnly == true and DR.game.opponentAccepted == false,
    "Step 1 game is opening, offerOnly=true, opponentAccepted=false")
  check(DR.statusText(now):find("waiting on Thorgar to accept", 1, true) ~= nil,
    "Step 1 statusText says waiting to accept: " .. DR.statusText(now))
  -- Step 2: opponent sends JOIN -> sets opponentAccepted=true
  local acceptedEvents = 0
  local unsubAcc = DR.listen(function(ev) if ev == "accepted" then acceptedEvents = acceptedEvents + 1 end end)
  Z.fire("CHAT_MSG_ADDON", "FFDR", "JOIN|Thorgar Ironhide|Zuljin Ashtusk|150", "PARTY", "Thorgar-Forever")
  check(acceptedEvents == 1 and DR.game.opponentAccepted == true, "Step 2 JOIN sets opponentAccepted=true and emits accepted event")
  check(#(Z.rolls or {}) == rollsStart, "Step 2 JOIN still emits zero RandomRoll calls")
  -- Step 3: now /rp gamble casts the opening roll 1-150
  check(slash(Z, "/rp gamble"), "Step 3 /rp gamble rolls 1-150")
  check(#(Z.rolls or {}) == rollsStart + 1 and Z.rolls[#Z.rolls].max == 150, "Step 3 called RandomRoll(1, 150)")
  unsubAcc()
  DR.reset()
end

check(#(Z.blocked or {}) == 0, "Z nothing blocked")
check(#FakeGame.tainted(Z) == 0, "Z zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))

print("rp-deathroll: all checks passed")
