-- How an RP line goes out (RpLines.lua, RpChat.lua), on a pretend troll mage (run by kos.test.ts): a line is an action,
-- speech, or both (an emote ending in its quote); the action goes as /e and the speech as its own message (a chat
-- bubble), to the chat the game's chat box is on (say, yell, party or raid; guild and officer chat take one message,
-- *action* speech); Shift sends to /say, Alt sends the action only; a line naming the target (%t) is picked with a
-- player targeted, with the name put in, and never without one.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1793000000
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
  local opts = { name = name, class = "MAGE", race = race, faction = "Horde", sources = SOURCES, db = {}, charDB = {},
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
local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end
-- what went out since message n, as "TYPE: text" lines
local function sent(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg end
  return out
end

local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" })
local R = Z.ns.RpLines

-- ------------------------------------------------------------ the shape --
do
  local a, s = R.split({ kind = "say", text = "Time to burn, mon!" })
  check(a == nil and s == "Time to burn, mon!", "a say is speech")
  a, s = R.split({ kind = "emote", text = "cracks the knuckles." })
  check(a == "cracks the knuckles." and s == nil, "an emote without a quote is an action")
  a, s = R.split({ kind = "emote", text = "taps a tusk and grins. \"Water, bread, portals. Name it, mon.\"" })
  check(a == "taps a tusk and grins." and s == "Water, bread, portals. Name it, mon.", "an emote ending in its quote is both: "
    .. tostring(a) .. " | " .. tostring(s))
  a, s = R.split({ kind = "emote", text = "nods, \"Aye.\"" })
  check(a == "nods." and s == "Aye.", "an action ending in a comma before its quote ends in a full stop alone: " .. tostring(a))
end

-- ----------------------------------------------------------- the chats --
-- R.outgoing(line, chat, alt): the messages, in order, { text, chatType }
do
  local both = { kind = "emote", text = "grins. \"Hey, mon.\"" }
  local function msgs(line, chat, alt)
    local out = {}
    for _, m in ipairs(R.outgoing(line, chat, alt)) do out[#out + 1] = m.chatType .. ": " .. m.text end
    return table.concat(out, " / ")
  end
  check(msgs(both, "SAY") == "EMOTE: grins. / SAY: Hey, mon.", "said where you stand: the action, then the speech: " .. msgs(both, "SAY"))
  check(msgs(both, "YELL") == "EMOTE: grins. / YELL: Hey, mon.", "yelled: " .. msgs(both, "YELL"))
  check(msgs(both, "GUILD") == "GUILD: *grins.* Hey, mon.", "in guild chat, one message: " .. msgs(both, "GUILD"))
  check(msgs(both, "OFFICER") == "OFFICER: *grins.* Hey, mon.", "officer chat, one message: " .. msgs(both, "OFFICER"))
  check(msgs({ kind = "emote", text = "grins." }, "GUILD") == "GUILD: *grins.*", "an action alone, to the guild")
  check(msgs({ kind = "say", text = "Hey, mon." }, "OFFICER") == "OFFICER: Hey, mon.", "speech alone, to officers")
  -- party and raid (the Director, 17 Dec: "Party/raid: real emote"): the action as a real /e, then the speech to the
  -- group as its own message, as where you stand
  check(msgs(both, "PARTY") == "EMOTE: grins. / PARTY: Hey, mon.", "party: a real /e, then the speech: " .. msgs(both, "PARTY"))
  check(msgs(both, "RAID") == "EMOTE: grins. / RAID: Hey, mon.", "raid: a real /e, then the speech: " .. msgs(both, "RAID"))
  check(msgs({ kind = "say", text = "Hey, mon." }, "PARTY") == "PARTY: Hey, mon.", "no action: the speech alone, to the party")
  check(msgs({ kind = "emote", text = "grins." }, "RAID") == "EMOTE: grins.", "an action alone, in a raid: the /e alone")
  check(msgs(both, "RAID", true) == "EMOTE: grins.", "Alt in a raid: the action alone")
  check(msgs({ kind = "emote", text = "grins." }, "SAY") == "EMOTE: grins.", "an action alone where you stand: /e")
  check(msgs({ kind = "say", text = "Hey, mon." }, "SAY") == "SAY: Hey, mon.", "speech alone: /say")
  check(msgs(both, "GUILD", true) == "EMOTE: grins.", "Alt: the action alone, as /e, whatever the chat")
end

-- ------------------------------------------------------------- in game --
-- a situation of our own with known lines: speech, an action, both, and one naming the target
local db = Z.db()
local who = Z.ns.rp.who()
local test = R.addSituation(db, who, "Test")
for _, l in ipairs({ { kind = "say", text = "Just words." }, { kind = "emote", text = "waves." },
  { kind = "emote", text = "grins. \"Both, mon.\"" }, { kind = "say", text = "Hello, %t!" } }) do
  check(R.addLine(db, who, test.key, l), "a test line: " .. l.text)
end
local function press(line, extra)
  local n = #(Z.said or {})
  slash(Z, "/rp test " .. line)
  return sent(Z, n)
end

-- the chat box's chat: say, yell, party, raid, guild, officer; anything else is /say
do
  local function on(chatType) Z.chatBox._attrs = { chatType = chatType } end
  on("SAY")
  check(table.concat(press(3), " / ") == "EMOTE: grins. / SAY: Both, mon.", "on say: /e, then /say: " .. table.concat(press(3), " / "))
  on("GUILD")
  check(table.concat(press(3), " / ") == "GUILD: *grins.* Both, mon.", "on guild: one message to the guild")
  on("YELL")
  check(table.concat(press(1), " / ") == "YELL: Just words.", "on yell: yelled")
  on("WHISPER")
  check(table.concat(press(1), " / ") == "SAY: Just words.", "a whisper never: /say")
  on("CHANNEL")
  check(table.concat(press(1), " / ") == "SAY: Just words.", "Trade or General never: /say")
  on("RAID_WARNING")
  check(table.concat(press(1), " / ") == "SAY: Just words.", "anything else: /say")
  on("PARTY")
  check(table.concat(press(1), " / ") == "SAY: Just words.", "on party but in no group: /say")
  Z.env.IsInGroup = function() return true end
  check(table.concat(press(1), " / ") == "PARTY: Just words.", "in a group: to the party")
  check(table.concat(press(3), " / ") == "EMOTE: grins. / PARTY: Both, mon.", "in a group, both: a real /e, then the party: "
    .. table.concat(press(3), " / "))
  check(table.concat(press(2), " / ") == "EMOTE: waves.", "in a group, an action alone: the /e alone")
  Z.alt = true
  check(table.concat(press(3), " / ") == "EMOTE: grins.", "in a group, Alt: the action alone")
  Z.alt = false
  Z.env.IsInRaid = function() return true end
  on("RAID")
  check(table.concat(press(3), " / ") == "EMOTE: grins. / RAID: Both, mon.", "in a raid: a real /e, then the raid")
  Z.env.IsInRaid = nil
  on("PARTY")
  -- Shift: /say, whatever the chat box is on
  Z.shift = true
  check(table.concat(press(3), " / ") == "EMOTE: grins. / SAY: Both, mon.", "Shift: where you stand")
  Z.shift, Z.env.IsInGroup = false, nil
  on("SAY")
end

-- Alt: the action only, never a bubble; speech alone takes an action from the situation
do
  Z.alt = true
  check(table.concat(press(3), " / ") == "EMOTE: grins.", "Alt on both: the action alone")
  local out = press(1)
  check(#out == 1 and out[1]:find("^EMOTE: ") and (out[1] == "EMOTE: waves." or out[1] == "EMOTE: grins."),
    "Alt on speech alone: an action from the situation: " .. table.concat(out, " / "))
  out = {}
  local n = #(Z.said or {})
  slash(Z, "/rp test")
  for _, m in ipairs(sent(Z, n)) do out[#out + 1] = m end
  check(#out == 1 and out[1]:find("^EMOTE: "), "Alt on a random line: one /e: " .. table.concat(out, " / "))
  Z.alt = false
end

-- %t: with a player targeted, lines naming them come first, the name put in; never without one
do
  Z.targetName, Z.targetNpc = "Brightly", nil
  local got = {}
  for _ = 1, 4 do
    local n = #Z.said
    slash(Z, "/rp test")
    got[#got + 1] = table.concat(sent(Z, n), " / ")
  end
  check(got[1] == "SAY: Hello, Brightly!", "a player targeted: the line naming them, with the name in: " .. got[1])
  Z.targetName = nil
  for _ = 1, 12 do
    local n = #Z.said
    slash(Z, "/rp test")
    local out = table.concat(sent(Z, n), " / ")
    check(not out:find("%t", 1, true) and not out:find("Brightly", 1, true), "nobody targeted: never a line naming the target: " .. out)
  end
  Z.targetName, Z.targetNpc = "Plainstrider", true
  for _ = 1, 8 do
    local n = #Z.said
    slash(Z, "/rp test")
    check(not table.concat(sent(Z, n), " "):find("Plainstrider", 1, true), "a creature targeted counts as nobody")
  end
  Z.targetName, Z.targetNpc = nil, nil
  -- the nth line asked for by number, naming the target, with nobody targeted: one line says why, nothing goes
  local n, c = #Z.said, #Z.chat
  slash(Z, "/rp test 4")
  check(#Z.said == n and printed(Z, "target", c + 1), "a line naming the target, nobody targeted: it says so")
  Z.targetName = "Brightly"
  n = #Z.said
  slash(Z, "/rp test 4")
  check(Z.said[n + 1].msg == "Hello, Brightly!", "with a target it goes")
  Z.targetName = nil
end
R.restore(db, who)
