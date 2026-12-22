-- FantasyForce Build 45 Workstream I: Recent Roll-Off Commentary (RpRollReact.lua)
-- Tests rolling 30s roll tracker (CHAT_MSG_SYSTEM /roll + CHAT_MSG_LOOT Need/Greed),
-- rapid re-roll deduplication (>12s batch gap / RR.consume), 7-outcome analyzer,
-- 7-voice reaction pools (ASCII, gender-neutral, valid R.ANIMS, <= 253B),
-- name & clickable hyperlink safety (accent-before-substitute + plain [Item] fallback),
-- untargeted Grats / Laugh / Comfort + /rp roll (/rp rolls, /rp dice) wiring,
-- strictly <= 1 SendChatMessage per click, secret-value safety, and zero taint.
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1797000000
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
local RR, R, V, rp = Z.ns.RpRollReact, Z.ns.RpLines, Z.ns.RpVoices, Z.ns.rp

-- ================================================================ PART 1 ==
-- TOC relative load order & exports
do
  local elIdx, rlIdx, rrIdx, gratsIdx
  for i, f in ipairs(ADDON_FILES) do
    if f == "RpEnemyLore.lua" then elIdx = i
    elseif f == "RpLines.lua" then rlIdx = i
    elseif f == "RpRollReact.lua" then rrIdx = i
    elseif f == "RpGrats.lua" then gratsIdx = i end
  end
  check(rrIdx ~= nil, "RpRollReact.lua listed in FantasyForce.toc")
  check((elIdx and rlIdx and rrIdx > elIdx and rrIdx < rlIdx) or (gratsIdx and rrIdx > gratsIdx),
    "RpRollReact.lua relative TOC order valid (el=" .. tostring(elIdx) .. ", rr=" .. tostring(rrIdx) .. ", rl=" .. tostring(rlIdx) .. ")")
  check(type(RR) == "table", "ns.RpRollReact exported")
  check(RR.WINDOW == 30, "RR.WINDOW == 30, got " .. tostring(RR.WINDOW))
  check(RR.BATCH_GAP == 12, "RR.BATCH_GAP == 12, got " .. tostring(RR.BATCH_GAP))
  check(type(RR.LINES) == "table", "RR.LINES exported")
  check(type(RR.parseSystem) == "function", "RR.parseSystem exported")
  check(type(RR.parseLoot) == "function", "RR.parseLoot exported")
  check(type(RR.record) == "function", "RR.record exported")
  check(type(RR.event) == "function", "RR.event exported")
  check(type(RR.analyze) == "function", "RR.analyze exported")
  check(type(RR.consume) == "function", "RR.consume exported")
  check(type(RR.clear) == "function", "RR.clear exported")
  check(type(RR.render) == "function", "RR.render exported")
  check(type(RR.pick) == "function", "RR.pick exported")
  check(R.ALIASES.rolls == "roll" and R.ALIASES.dice == "roll", "R.ALIASES maps rolls & dice to roll")
end

-- ================================================================ PART 2 ==
-- System /roll & CHAT_MSG_LOOT Need/Greed parsing + zero auto-chat
do
  local p1 = RR.parseSystem("Mira rolls 94 (1-100)")
  check(p1 and p1.name == "Mira" and p1.value == 94 and p1.min == 1 and p1.max == 100 and p1.itemLink == nil,
    "parses plain /roll")
  local p2 = RR.parseSystem("Mira-Forever rolls 88 (1-100)")
  check(p2 and p2.name == "Mira" and p2.value == 88, "strips -Realm from /roll")
  local p3 = RR.parseSystem("Mira Dawnfeather-Forever rolls 100 (1-100)")
  check(p3 and p3.name == "Mira" and p3.value == 100, "uses short first name from /roll")
  local p4 = RR.parseSystem("Kettle rolls 7 (1-10)")
  check(p4 and p4.name == "Kettle" and p4.value == 7 and p4.min == 1 and p4.max == 10, "parses custom range /roll")
  check(RR.parseSystem("You have joined a party.") == nil, "ignores non-roll system message")

  local TF = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r"
  local SHARD = "|cff0070dd|Hitem:14344::::::::60:::::|h[Large Brilliant Shard]|h|r"

  local l1 = RR.parseLoot("Need Roll - 94 for " .. TF .. " by Mira-Forever")
  check(l1 and l1.name == "Mira" and l1.value == 94 and l1.itemLink == TF and l1.kind == "need",
    "parses Need Roll - N for link by Name-Realm")
  local l2 = RR.parseLoot("Greed Roll - 42 for " .. TF .. " by Kettle.")
  check(l2 and l2.name == "Kettle" and l2.value == 42 and l2.itemLink == TF and l2.kind == "greed",
    "parses Greed Roll - N for link by Name.")
  local l3 = RR.parseLoot("Mira-Forever rolls Need: 96 for " .. SHARD)
  check(l3 and l3.name == "Mira" and l3.value == 96 and l3.itemLink == SHARD and l3.kind == "need",
    "parses Name rolls Need: N for link")
  local l4 = RR.parseLoot("Kettle rolls Greed: 12 for " .. SHARD)
  check(l4 and l4.name == "Kettle" and l4.value == 12 and l4.itemLink == SHARD and l4.kind == "greed",
    "parses Name rolls Greed: N for link")
  check(RR.parseLoot("Kettle receives loot: " .. TF .. ".") == nil, "ignores plain loot pickup")
  check(RR.parseLoot("Mira passed on: " .. TF) == nil, "ignores pass message")
  check(RR.parseLoot("You have selected Need for: " .. TF) == nil, "ignores selection confirmation")

  -- Firing roll events NEVER auto-sends chat
  RR.clear()
  local before = #(Z.said or {})
  Z.fire("CHAT_MSG_SYSTEM", "Mira rolls 94 (1-100)")
  Z.fire("CHAT_MSG_SYSTEM", "Kettle rolls 91 (1-100)")
  Z.fire("CHAT_MSG_LOOT", "Need Roll - 99 for " .. TF .. " by Vexa-Forever")
  run(1)
  check(#(Z.said or {}) == before, "roll events NEVER auto-send chat messages")
  RR.clear()
end

-- ================================================================ PART 3 ==
-- Windowing (30s), rapid re-roll dedupe, >12s batch gap, RR.consume()
do
  RR.clear()
  -- Rapid re-roll within 12s keeps player's FIRST roll
  RR.record("Mira-Forever", 94, 1, 100, now)
  RR.record("Mira-Forever", 12, 1, 100, now + 2)
  RR.record("Kettle", 50, 1, 100, now + 3)
  local info = RR.analyze(now + 4, "Zuljin")
  check(info and info.outcome == "win" and info.top1.name == "Mira" and info.top1.value == 94 and info.count == 2,
    "rapid re-roll keeps player's first roll (94, not 12): got " .. tostring(info and info.top1.value))

  -- >12s gap starts a fresh batch, letting Mira roll again cleanly
  RR.record("Mira", 99, 1, 100, now + 16) -- 16 - 3 = 13 > 12s gap
  info = RR.analyze(now + 17, "Zuljin")
  check(info and info.outcome == "clutch" and info.top1.name == "Mira" and info.top1.value == 99 and info.count == 1,
    ">12s gap starts fresh batch: count=" .. tostring(info and info.count) .. ", val=" .. tostring(info and info.top1.value))

  -- 30s expiry prunes stale rolls
  check(RR.analyze(now + 16 + 30, "Zuljin") ~= nil, "at exact 30s window still alive")
  check(RR.analyze(now + 16 + 31, "Zuljin") == nil, "past 30s window returns nil")

  -- RR.consume(now) stops repeat reactions and lets a brand-new roll start even at same timestamp
  RR.clear()
  RR.record("Mira", 85, 1, 100, now)
  RR.record("Kettle", 60, 1, 100, now + 1)
  check(RR.analyze(now + 2, "Zuljin") ~= nil, "unconsumed batch analyzes")
  RR.consume(now + 2)
  check(RR.analyze(now + 2, "Zuljin") == nil, "consumed batch returns nil")
  RR.record("Vexa", 98, 1, 100, now + 2)
  info = RR.analyze(now + 2, "Zuljin")
  check(info and info.outcome == "clutch" and info.top1.name == "Vexa" and info.top1.value == 98,
    "new roll right after consume at same timestamp starts fresh batch")

  -- Different itemLink starts a new loot batch so back-to-back drops don't collide
  RR.clear()
  local itemA = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r"
  local itemB = "|cff0070dd|Hitem:14344::::::::60:::::|h[Large Brilliant Shard]|h|r"
  RR.record("Mira", 90, 1, 100, now, itemA, "need")
  RR.record("Kettle", 50, 1, 100, now + 1, itemA, "need")
  RR.record("Mira", 3, 1, 100, now + 3, itemB, "need")
  info = RR.analyze(now + 4, "Zuljin")
  check(info and info.outcome == "tragic" and info.itemLink == itemB and info.count == 1,
    "new itemLink starts fresh batch without colliding with previous drop")
  RR.clear()
end

-- ================================================================ PART 4 ==
-- Smart Roll-Off Analyzer: all 7 outcomes + edge cases
do
  -- 1. tie
  RR.clear()
  RR.record("Mira", 88, 1, 100, now)
  RR.record("Kettle", 88, 1, 100, now + 1)
  local a = RR.analyze(now + 2, "Zuljin")
  check(a and a.outcome == "tie" and a.top1.name == "Mira" and a.top2.name == "Kettle" and a.top1.value == 88,
    "tie outcome classified: " .. tostring(a and a.outcome))

  -- 2. close (diff <= 5)
  RR.clear()
  RR.record("Mira", 94, 1, 100, now)
  RR.record("Kettle", 91, 1, 100, now + 1)
  a = RR.analyze(now + 2, "Zuljin")
  check(a and a.outcome == "close" and a.top1.name == "Mira" and a.top2.name == "Kettle" and a.top1.value == 94 and a.top2.value == 91,
    "close outcome (94 vs 91): " .. tostring(a and a.outcome))

  -- close boundary: diff == 5 -> close; diff == 6 -> win
  RR.clear()
  RR.record("Mira", 75, 1, 100, now)
  RR.record("Kettle", 70, 1, 100, now + 1)
  check(RR.analyze(now + 2, "Zuljin").outcome == "close", "diff 5 is close")
  RR.clear()
  RR.record("Mira", 76, 1, 100, now)
  RR.record("Kettle", 70, 1, 100, now + 1)
  check(RR.analyze(now + 2, "Zuljin").outcome == "win", "diff 6 is win")

  -- 3. clutch (98-100 multi-roll and solo 1-100)
  RR.clear()
  RR.record("Mira", 99, 1, 100, now)
  RR.record("Kettle", 40, 1, 100, now + 1)
  a = RR.analyze(now + 2, "Zuljin")
  check(a and a.outcome == "clutch" and a.top1.value == 99, "multi-roll 99 is clutch: " .. tostring(a and a.outcome))

  RR.clear()
  RR.record("Mira", 98, 1, 100, now)
  a = RR.analyze(now + 1, "Zuljin")
  check(a and a.outcome == "clutch" and a.count == 1 and a.top1.value == 98, "solo 98 on 1-100 is clutch")

  -- 4. contrast (count >= 2, lowest <= 5, lowest ~= winner)
  RR.clear()
  RR.record("Mira", 81, 1, 100, now)
  RR.record("Kettle", 3, 1, 100, now + 1)
  a = RR.analyze(now + 2, "Zuljin")
  check(a and a.outcome == "contrast" and a.top1.name == "Mira" and a.lowest.name == "Kettle" and a.lowest.value == 3,
    "contrast outcome (81 vs 3): " .. tostring(a and a.outcome))

  -- 5. win (clean multi-roll winner)
  RR.clear()
  RR.record("Mira", 78, 1, 100, now)
  RR.record("Kettle", 42, 1, 100, now + 1)
  RR.record("Vexa", 55, 1, 100, now + 2)
  a = RR.analyze(now + 3, "Zuljin")
  check(a and a.outcome == "win" and a.top1.name == "Mira" and a.top2.name == "Vexa" and a.lowest.name == "Kettle" and a.count == 3,
    "win outcome with 3 rollers: " .. tostring(a and a.outcome))

  -- 6. tragic (solo <= 5 on 1-100)
  RR.clear()
  RR.record("Kettle", 2, 1, 100, now)
  a = RR.analyze(now + 1, "Zuljin")
  check(a and a.outcome == "tragic" and a.lowest.name == "Kettle" and a.lowest.value == 2,
    "solo 2 on 1-100 is tragic: " .. tostring(a and a.outcome))

  -- 7. self_win (player wins multi-roll or solo 98-100 -> NEVER third person!)
  RR.clear()
  RR.record("Zuljin", 95, 1, 100, now)
  RR.record("Kettle", 60, 1, 100, now + 1)
  a = RR.analyze(now + 2, "Zuljin Ashtusk")
  check(a and a.outcome == "self_win" and a.selfWon == true and a.top1.value == 95,
    "player winning multi-roll classifies as self_win: " .. tostring(a and a.outcome))

  RR.clear()
  RR.record("Zuljin", 99, 1, 100, now)
  a = RR.analyze(now + 1, "Zuljin Ashtusk")
  check(a and a.outcome == "self_win" and a.selfWon == true, "player solo 99 classifies as self_win")

  -- Single mid roll (6..97) returns nil; non-100 range does not falsely trigger tragic/clutch
  RR.clear()
  RR.record("Mira", 52, 1, 100, now)
  check(RR.analyze(now + 1, "Zuljin") == nil, "single mid roll 52 returns nil")
  RR.clear()
  RR.record("Mira", 2, 1, 10, now)
  check(RR.analyze(now + 1, "Zuljin") == nil, "single 2 on 1-10 does not trigger tragic")
  RR.clear()
end

-- ================================================================ PART 5 ==
-- Full 7-Voice Reaction Pool Quality Audit (ASCII, gender-neutral, R.ANIMS, <= 253B)
do
  local VALID_ANIM = {}
  for _, a in ipairs(R.ANIMS) do VALID_ANIM[a:upper()] = true end
  local VALID_TOKENS = { winner = true, runner = true, loser = true, high = true, second = true, low = true, item = true }
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  local GENDER_WORDS = {
    "[Hh]e", "[Ss]he", "[Hh]im", "[Hh]er", "[Hh]is", "[Hh]imself", "[Hh]erself",
    "[Mm]an", "[Ww]oman", "[Mm]en", "[Ww]omen", "[Ll]ad", "[Ll]ass", "[Ll]ads", "[Ll]asses",
    "[Bb]rother", "[Ss]ister", "[Bb]rothers", "[Ss]isters", "[Bb]oy", "[Gg]irl", "[Gg]uy", "[Gg]al",
  }
  local QUOTE = '"'
  local seen = {}
  local totalLines = 0

  local function auditEntry(who, i, e)
    local kind, text, anim = e[1], e[2], e[3]
    check(kind == "say" or kind == "emote", who .. "[" .. i .. "]: say or emote")
    check(type(text) == "string" and text ~= "", who .. "[" .. i .. "]: non-empty text")
    check(not seen[text], who .. ": duplicate line (also in " .. tostring(seen[text]) .. "): " .. text)
    seen[text] = who .. "[" .. i .. "]"
    totalLines = totalLines + 1
    for b = 1, #text do
      local code = string.byte(text, b)
      check(code >= 32 and code <= 126, who .. "[" .. i .. "]: pure 7-bit ASCII only (byte " .. code .. "): " .. text)
    end
    for tok in text:gmatch("{(%a+)}") do
      check(VALID_TOKENS[tok:lower()], who .. "[" .. i .. "]: unknown token {" .. tok .. "}: " .. text)
    end
    local padded = " " .. text .. " "
    for _, bad in ipairs(GENDER_WORDS) do
      check(not padded:find("[^%a']" .. bad .. "[^%a']"), who .. "[" .. i .. "]: gender-neutral violation (" .. bad .. "): " .. text)
    end
    if kind == "emote" then
      check(text:match("^%l"), who .. "[" .. i .. "]: emote starts lowercase: " .. text)
      local q = select(2, text:gsub(QUOTE, ""))
      check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), who .. "[" .. i .. "]: valid emote quotes: " .. text)
    end
    if anim ~= nil then
      check(anim == anim:upper(), who .. "[" .. i .. "]: anim uppercase: " .. tostring(anim))
      check(not R.TALK_ANIMS[anim], who .. "[" .. i .. "]: banned TALK_ANIMS token: " .. tostring(anim))
      check(VALID_ANIM[anim], who .. "[" .. i .. "]: valid R.ANIMS token: " .. tostring(anim))
    end
  end

  local ITEM_OUTCOMES = { close = true, clutch = true, win = true, self_win = true }
  for _, v in ipairs(V.VOICES) do
    local vPool = RR.LINES[v.key]
    check(type(vPool) == "table", "RR.LINES has voice: " .. v.key)
    for _, outcome in ipairs(RR.OUTCOMES) do
      local list = vPool[outcome]
      check(type(list) == "table" and #list >= 3, v.key .. "." .. outcome .. ": at least 3 lines, got " .. tostring(list and #list))
      local plainCount, itemCount, emoteCount = 0, 0, 0
      for i, e in ipairs(list) do
        auditEntry(v.key .. "." .. outcome, i, e)
        if e[2]:find("{item}", 1, true) then itemCount = itemCount + 1 else plainCount = plainCount + 1 end
        if e[1] == "emote" then emoteCount = emoteCount + 1 end
        if outcome == "self_win" then
          check(not e[2]:find("{winner}", 1, true), v.key .. ".self_win must never use {winner}: " .. e[2])
        end
      end
      check(plainCount >= 2, v.key .. "." .. outcome .. ": at least 2 non-item lines, got " .. plainCount)
      if ITEM_OUTCOMES[outcome] then
        check(itemCount >= 1, v.key .. "." .. outcome .. ": at least 1 {item} line, got " .. itemCount)
      end
      check(emoteCount >= 1, v.key .. "." .. outcome .. ": at least 1 emote line for Alt-click")
    end
    local selfTragic = RR.SELF_TRAGIC and RR.SELF_TRAGIC[v.key]
    check(type(selfTragic) == "table" and #selfTragic >= 2, v.key .. ".SELF_TRAGIC has >= 2 lines")
    for i, e in ipairs(selfTragic) do
      auditEntry(v.key .. ".SELF_TRAGIC", i, e)
      check(not e[2]:find("{loser}", 1, true), v.key .. ".SELF_TRAGIC must not use third-person {loser}: " .. e[2])
    end
  end
  check(totalLines >= 160, "rich 7-voice line pool (>= 160 lines), got " .. totalLines)

  -- Render every line across all 6 races & thick/light accents: <= 253B, zero leftover tokens
  local SAMPLE_LINK = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r"
  local SAMPLE_INFO = {
    outcome = "close", count = 3,
    top1 = { name = "Shadowweaver", value = 99, min = 1, max = 100 },
    top2 = { name = "Thunderblade", value = 97, min = 1, max = 100 },
    lowest = { name = "Frosthammer", value = 2, min = 1, max = 100 },
    itemLink = SAMPLE_LINK,
  }
  for _, v in ipairs(V.VOICES) do
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local who = R.who({ voice = v.key, race = race, strength = strength, class = "MAGE", raceName = "Human" })
        for _, outcome in ipairs(RR.OUTCOMES) do
          for i, e in ipairs(RR.LINES[v.key][outcome]) do
            local rendered = RR.render(e, SAMPLE_INFO, who)
            check(rendered and type(rendered.text) == "string" and rendered.text ~= "",
              "render succeeded: " .. v.key .. "." .. outcome .. "[" .. i .. "]")
            check(not rendered.text:find("[{}]"),
              "no unfilled tokens (" .. v.key .. "/" .. race .. "/" .. outcome .. "): " .. rendered.text)
            check(#rendered.text <= R.LIMIT,
              "rendered <= 253B (" .. #rendered.text .. "B, " .. v.key .. "/" .. race .. "/" .. outcome .. "): " .. rendered.text)
            for _, ch in ipairs({ "SAY", "PARTY", "RAID" }) do
              local out = R.outgoing(rendered, ch, false, false)
              check(#out >= 1 and #out <= 2 and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT),
                "R.outgoing 1-2 msgs <= 255B (" .. ch .. "): " .. tostring(#out))
            end
          end
        end
      end
    end
  end
end

-- ================================================================ PART 6 ==
-- CRITICAL Name & Hyperlink Safety + 253-Byte Plain [Item Name] Fallback
do
  -- Names that match accent dictionary words MUST NEVER be mangled!
  local accentTraps = {
    { race = "troll", winner = "Friend", runner = "Man", loser = "Good" },
    { race = "orc", winner = "Great", runner = "Small", loser = "Friend" },
    { race = "tauren", winner = "Fast", runner = "Big", loser = "Friend" },
    { race = "undead", winner = "Alive", runner = "Happy", loser = "Great" },
    { race = "skyborne", winner = "Ground", runner = "Fast", loser = "Friend" },
  }
  for _, trap in ipairs(accentTraps) do
    local who = R.who({ voice = "jovial", race = trap.race, strength = "thick", class = "MAGE" })
    local info = {
      outcome = "contrast", count = 3,
      top1 = { name = trap.winner, value = 92, min = 1, max = 100 },
      top2 = { name = trap.runner, value = 89, min = 1, max = 100 },
      lowest = { name = trap.loser, value = 2, min = 1, max = 100 },
    }
    local entry = { "say", "The great roll goes to {winner} with {high}, while {loser} hits {low}!", "LAUGH" }
    local rendered = RR.render(entry, info, who)
    check(rendered.text:find(trap.winner, 1, true), trap.race .. " accent preserved winner name " .. trap.winner .. ": " .. rendered.text)
    check(rendered.text:find(trap.loser, 1, true), trap.race .. " accent preserved loser name " .. trap.loser .. ": " .. rendered.text)
    check(rendered.text:find("92", 1, true) and rendered.text:find("2", 1, true), "numbers preserved: " .. rendered.text)
  end

  -- Raw clickable WoW hyperlink preserved byte-for-byte under thick Troll accent
  local EPIC_LINK = "|cffa335ee|Hitem:19019:0:0:0:0:0:0:0:60:::::|h[Thunderfury, Blessed Blade of the Windseeker]|h|r"
  local trollWho = R.who({ voice = "boisterous", race = "troll", strength = "thick", class = "MAGE" })
  local shortEntry = { "say", "The great {winner} takes {item} with a mighty {high}!", "CHEER" }
  local infoLink = {
    outcome = "win", count = 2,
    top1 = { name = "Friend", value = 96, min = 1, max = 100 },
    top2 = { name = "Kettle", value = 44, min = 1, max = 100 },
    lowest = { name = "Kettle", value = 44, min = 1, max = 100 },
    itemLink = EPIC_LINK,
  }
  local rendered = RR.render(shortEntry, infoLink, trollWho)
  check(rendered.text:find(EPIC_LINK, 1, true), "clickable hyperlink preserved byte-for-byte intact: " .. rendered.text)
  check(rendered.text:find("Friend", 1, true), "player name Friend untouched by troll thick accent: " .. rendered.text)
  check(rendered.text:find("da ", 1, true) or rendered.text:find("Da ", 1, true), "prose still accented in troll: " .. rendered.text)
  check(#rendered.text <= R.LIMIT, "fits within 253B: " .. #rendered.text)

  -- Oversized hyperlink exceeding 253B gracefully falls back to plain [Item Name] (NEVER cuts inside |c...|r!)
  local HUGE_LINK = "|cffa335ee|Hitem:19019:1234:5678:9012:3456:7890:1234:5678:60:111:222:333:444:555:666:777:888:999|h[Thunderfury, Blessed Blade of the Windseeker]|h|r"
  local longEntry = { "say", string.rep("Cheers to the legend of the hall, ", 4) .. "{winner} claims {item} with {high}!", "CHEER" }
  local infoHuge = {
    outcome = "win", count = 2,
    top1 = { name = "Mira", value = 99, min = 1, max = 100 },
    top2 = { name = "Kettle", value = 40, min = 1, max = 100 },
    lowest = { name = "Kettle", value = 40, min = 1, max = 100 },
    itemLink = HUGE_LINK,
  }
  local fallback = RR.render(longEntry, infoHuge, trollWho)
  check(#fallback.text <= R.LIMIT, "oversized link fallback <= 253B (" .. #fallback.text .. "B): " .. fallback.text)
  check(fallback.text:find("[Thunderfury, Blessed Blade of the Windseeker]", 1, true),
    "oversized link falls back cleanly to plain [Item Name]: " .. fallback.text)
  check(not fallback.text:find("|c", 1, true) and not fallback.text:find("|H", 1, true),
    "no broken color/hyperlink codes left after fallback: " .. fallback.text)
end

-- ================================================================ PART 7 ==
-- In-game wiring: untargeted Grats, Laugh, Comfort, and /rp roll (/rp rolls, /rp dice)
do
  local C = mk("Gruk Stonejaw", { "Orc", "Orc" })
  local CRR = C.ns.RpRollReact
  local EPIC = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r"

  -- 1. Untargeted Grats reacts to multi-roll (close) & consumes it; second Grats falls back to normal Grats
  CRR.clear()
  C.targetName = nil
  C.fire("CHAT_MSG_SYSTEM", "Mira-Forever rolls 94 (1-100)")
  C.fire("CHAT_MSG_SYSTEM", "Kettle rolls 91 (1-100)")
  local n = #(C.said or {})
  check(slash(C, "/rp grats"), "untargeted Grats with close roll succeeds")
  local out1 = sent(C, n)
  local j1 = table.concat(out1, " ")
  check(#out1 >= 1 and #out1 <= 2, "1-2 SendChatMessage on Grats roll commentary, got " .. #out1)
  check(j1:find("Mira", 1, true) and j1:find("94", 1, true) and j1:find("Kettle", 1, true) and j1:find("91", 1, true),
    "Grats close-roll commentary names winner, runner, and scores: " .. j1)

  -- Second Grats immediately after does NOT repeat the same roll!
  n = #(C.said or {})
  check(slash(C, "/rp grats"), "second Grats succeeds")
  local out2 = sent(C, n)
  local j2 = table.concat(out2, " ")
  check(#out2 >= 1 and #out2 <= 2, "1-2 SendChatMessage on second Grats")
  check(not j2:find("94", 1, true) and not j2:find("91", 1, true),
    "consumed roll is not repeated on second Grats: " .. j2)

  -- 2. Targeted Grats (friendly player targeted) ignores pending roll-off and uses normal targeted Grats!
  CRR.clear()
  C.fire("CHAT_MSG_SYSTEM", "Mira rolls 99 (1-100)")
  C.fire("CHAT_MSG_SYSTEM", "Kettle rolls 40 (1-100)")
  C.targetName, C.targetHostile = "Vexa", nil
  n = #(C.said or {})
  check(slash(C, "/rp grats"), "targeted Grats succeeds")
  local outT = sent(C, n)
  local joinedT = table.concat(outT, " ")
  check(#outT >= 1 and #outT <= 2 and joinedT:find("Vexa", 1, true) and not joinedT:find("Mira", 1, true),
    "targeted Grats still names friendly target Vexa, not Mira: " .. joinedT)
  -- And the roll is STILL unconsumed, so untargeting and clicking Grats now comments on Mira's 99!
  C.targetName = nil
  n = #(C.said or {})
  check(slash(C, "/rp grats"), "untargeted Grats after targeted Grats comments on pending roll")
  local outU = sent(C, n)
  local joinedU = table.concat(outU, " ")
  check(#outU >= 1 and #outU <= 2 and joinedU:find("Mira", 1, true) and joinedU:find("99", 1, true),
    "pending roll still fires once untargeted: " .. joinedU)

  -- 3. Untargeted Grats with player self-win NEVER congratulates self in third person
  CRR.clear()
  C.targetName = nil
  C.fire("CHAT_MSG_SYSTEM", "Gruk rolls 95 (1-100)")
  C.fire("CHAT_MSG_SYSTEM", "Kettle rolls 42 (1-100)")
  n = #(C.said or {})
  check(slash(C, "/rp grats"), "self-win Grats succeeds")
  local outSelf = sent(C, n)
  local joinedSelf = table.concat(outSelf, " ")
  check(#outSelf >= 1 and #outSelf <= 2 and joinedSelf:find("95", 1, true) and not joinedSelf:find("Gruk", 1, true),
    "self-win reacts humbly without third-person Gruk: " .. joinedSelf)

  -- 4. Untargeted Grats with dungeon Need/Greed loot rolls preserves clickable item link!
  CRR.clear()
  C.targetName = nil
  C.fire("CHAT_MSG_LOOT", "Need Roll - 92 for " .. EPIC .. " by Mira-Forever")
  C.fire("CHAT_MSG_LOOT", "Need Roll - 55 for " .. EPIC .. " by Kettle")
  n = #(C.said or {})
  check(slash(C, "/rp grats"), "loot roll Grats succeeds")
  local outLoot = sent(C, n)
  local jLoot = table.concat(outLoot, " ")
  check(#outLoot >= 1 and #outLoot <= 2 and jLoot:find("Mira", 1, true) and jLoot:find("92", 1, true) and jLoot:find(EPIC, 1, true),
    "loot roll Grats preserves clickable item link: " .. jLoot)

  -- 5. Untargeted Grats does NOT hijack a solo tragic roll (1-5); untargeted Laugh & Comfort DO!
  CRR.clear()
  C.targetName = nil
  C.fire("CHAT_MSG_SYSTEM", "Kettle rolls 2 (1-100)")
  n = #(C.said or {})
  check(slash(C, "/rp grats"), "Grats on solo tragic 2 falls back to normal Grats")
  local outG = sent(C, n)
  check(#outG >= 1 and #outG <= 2 and not table.concat(outG, " "):find("Kettle", 1, true), "Grats ignores solo tragic 2: " .. table.concat(outG, " / "))

  -- Untargeted Laugh catches the tragic 2 and consumes it!
  n = #(C.said or {})
  check(slash(C, "/rp laugh"), "untargeted Laugh catches tragic 2")
  local outL = sent(C, n)
  local jL = table.concat(outL, " ")
  check(#outL >= 1 and #outL <= 2 and jL:find("Kettle", 1, true) and jL:find("2", 1, true),
    "untargeted Laugh comments on Kettle's 2: " .. jL)
  check(CRR.analyze(now, "Gruk") == nil, "Laugh consumed the tragic roll")

  -- Untargeted Comfort catches a tragic roll AND a contrast roll AND a close roll!
  CRR.clear()
  C.fire("CHAT_MSG_SYSTEM", "Kettle rolls 1 (1-100)")
  n = #(C.said or {})
  check(slash(C, "/rp comfort"), "untargeted Comfort catches tragic 1")
  local outC1 = sent(C, n)
  check(#outC1 >= 1 and #outC1 <= 2 and table.concat(outC1, " "):find("Kettle", 1, true) and table.concat(outC1, " "):find("1", 1, true),
    "untargeted Comfort comments on Kettle's 1: " .. table.concat(outC1, " / "))

  CRR.clear()
  C.fire("CHAT_MSG_SYSTEM", "Mira rolls 85 (1-100)")
  C.fire("CHAT_MSG_SYSTEM", "Kettle rolls 3 (1-100)")
  n = #(C.said or {})
  check(slash(C, "/rp laugh"), "untargeted Laugh catches contrast roll")
  local outContrast = sent(C, n)
  check(#outContrast >= 1 and #outContrast <= 2 and table.concat(outContrast, " "):find("Mira", 1, true) and table.concat(outContrast, " "):find("Kettle", 1, true) and table.concat(outContrast, " "):find("3", 1, true),
    "untargeted Laugh reacts to contrast 85 vs 3: " .. table.concat(outContrast, " / "))

  CRR.clear()
  C.fire("CHAT_MSG_SYSTEM", "Mira rolls 77 (1-100)")
  C.fire("CHAT_MSG_SYSTEM", "Kettle rolls 75 (1-100)")
  n = #(C.said or {})
  check(slash(C, "/rp comfort"), "untargeted Comfort catches close photo finish")
  local outClose = sent(C, n)
  check(#outClose >= 1 and #outClose <= 2 and table.concat(outClose, " "):find("Mira", 1, true) and table.concat(outClose, " "):find("Kettle", 1, true),
    "untargeted Comfort reacts to close finish: " .. table.concat(outClose, " / "))

  -- Targeted Laugh ignores pending roll
  CRR.clear()
  C.fire("CHAT_MSG_SYSTEM", "Kettle rolls 2 (1-100)")
  C.targetName = "Vexa"
  n = #(C.said or {})
  check(slash(C, "/rp laugh"), "targeted Laugh succeeds")
  local outTL = sent(C, n)
  check(#outTL >= 1 and #outTL <= 2 and not table.concat(outTL, " "):find("Kettle", 1, true), "targeted Laugh does not hijack pending roll: " .. table.concat(outTL, " / "))
  C.targetName = nil

  -- 6. Direct slash commands: /rp roll, /rp rolls, /rp dice (even when targeted!)
  CRR.clear()
  C.targetName = "Vexa"
  C.fire("CHAT_MSG_SYSTEM", "Mira rolls 88 (1-100)")
  C.fire("CHAT_MSG_SYSTEM", "Kettle rolls 88 (1-100)")
  n = #(C.said or {})
  slash(C, "/rp roll")
  local outRoll = sent(C, n)
  check(#outRoll >= 1 and #outRoll <= 2 and table.concat(outRoll, " "):find("Mira", 1, true) and table.concat(outRoll, " "):find("Kettle", 1, true) and table.concat(outRoll, " "):find("88", 1, true),
    "/rp roll comments on tie even when targeted: " .. table.concat(outRoll, " / "))

  -- No rolls left -> prints "No recent rolls to comment on yet."
  n = #(C.said or {})
  local chatBefore = #(C.chat or {})
  slash(C, "/rp roll")
  check(#(C.said or {}) == n, "/rp roll with no rolls sends no chat")
  check(printed(C, "No recent rolls to comment on yet.", chatBefore + 1),
    "/rp roll prints empty notice when no recent rolls")

  -- /rp rolls and /rp dice aliases work identically + respect Shift (group) & Alt (emote)
  C.env.IsInGroup = function() return true end
  CRR.clear()
  C.fire("CHAT_MSG_SYSTEM", "Mira rolls 99 (1-100)")
  C.shift = true
  n = #(C.said or {})
  slash(C, "/rp rolls")
  C.shift = false
  local outRolls = sent(C, n)
  check(#outRolls >= 1 and #outRolls <= 2 and table.concat(outRolls, " "):find("PARTY: ", 1, true) and table.concat(outRolls, " "):find("Mira", 1, true) and table.concat(outRolls, " "):find("99", 1, true),
    "/rp rolls with Shift sends PARTY message: " .. table.concat(outRolls, " / "))

  CRR.clear()
  C.fire("CHAT_MSG_SYSTEM", "Kettle rolls 4 (1-100)")
  C.alt = true
  n = #(C.said or {})
  slash(C, "/rp dice")
  C.alt = false
  local outDice = sent(C, n)
  check(#outDice == 1 and outDice[1]:find("^EMOTE: ") and outDice[1]:find("Kettle", 1, true),
    "/rp dice with Alt sends 1 EMOTE message: " .. tostring(outDice[1]))
  C.env.IsInGroup = nil
  C.targetName = nil

  -- 7. Fallback to normal RpGrats achievement when no roll is pending
  CRR.clear()
  local LINK = "|cffffff00|Hachievement:6:Player-1-00000001:1:12:17:26:4294967295:4294967295:4294967295:4294967295|h[Level 10]|h|r"
  -- (R2 M-9: an untargeted grats names someone near you; an achievement seen nearby is.)
  C.fire("CHAT_MSG_ACHIEVEMENT", "%s has earned the achievement " .. LINK .. "!", "Vexa Dawnsong")
  n = #(C.said or {})
  check(slash(C, "/rp grats"), "normal RpGrats achievement works when no roll pending")
  local outAch = sent(C, n)
  check(#outAch >= 1 and #outAch <= 2 and table.concat(outAch, " "):find("Vexa", 1, true), "normal RpGrats names achievement earner Vexa: " .. table.concat(outAch, " / "))

  -- 8. Secret-value safety (WoW Forever 12.0) on CHAT_MSG_SYSTEM & CHAT_MSG_LOOT
  CRR.clear()
  local secretVal = {}
  local prevSecret = C.env.issecretvalue
  C.env.issecretvalue = function(v) return v == secretVal end
  local ok1 = pcall(function() C.fire("CHAT_MSG_SYSTEM", secretVal, secretVal) end)
  local ok2 = pcall(function() C.fire("CHAT_MSG_LOOT", secretVal, secretVal) end)
  local ok3 = pcall(function() CRR.event("CHAT_MSG_SYSTEM", secretVal, "Mira") end)
  local ok4 = pcall(function() CRR.event(secretVal, "Mira rolls 99 (1-100)", "Mira") end)
  check(ok1 and ok2 and ok3 and ok4, "secret chat event args never error")
  check(CRR.analyze(now, "Gruk") == nil, "secret chat event args record nothing")
  C.env.issecretvalue = prevSecret

  check(#(C.blocked or {}) == 0, "nothing blocked")
  check(#FakeGame.tainted(C) == 0, "zero taint: " .. table.concat(FakeGame.tainted(C), "; "))
end

check(#(Z.blocked or {}) == 0, "Z nothing blocked")
check(#FakeGame.tainted(Z) == 0, "Z zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))

print("rp-roll-react: all checks passed")
