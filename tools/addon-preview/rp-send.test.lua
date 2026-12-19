-- How an RP line goes out (RpLines.lua, RpChat.lua), on a pretend troll mage (run by kos.test.ts): a line is an action,
-- speech, or both (an emote ending in its quote); every line goes out as at most ONE SendChatMessage per press (WoW 12.0
-- allows one protected send per hardware event). Where you stand (SAY/YELL), action+speech goes as one EMOTE
-- ('act "said"'), action-only as EMOTE, speech-only as SAY/YELL. In PARTY, RAID, GUILD or OFFICER, every line goes as
-- one message to that channel (*action* speech, *action*, or speech). Shift sends the other way, Alt sends the action
-- only as EMOTE; a line naming the target (%t) is picked with a player targeted, with the name put in, and never without one.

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
-- R.outgoing(line, chat, alt): at most ONE message per press, { { text, chatType } }
do
  local both = { kind = "emote", text = "grins. \"Hey, mon.\"" }
  local function msgs(line, chat, alt)
    local raw = R.outgoing(line, chat, alt)
    check(#raw <= 1, "R.outgoing must emit at most 1 message (" .. tostring(chat) .. ", alt=" .. tostring(alt) .. "), got " .. #raw)
    local out = {}
    for _, m in ipairs(raw) do out[#out + 1] = m.chatType .. ": " .. m.text end
    return table.concat(out, " / ")
  end
  for _, chat in ipairs({ "SAY", "YELL", "PARTY", "RAID", "GUILD", "OFFICER" }) do
    check(#R.outgoing(both, chat, false) == 1, "combo line emits exactly 1 message in " .. chat)
    check(#R.outgoing(both, chat, true) == 1, "combo line with alt=true emits exactly 1 message in " .. chat)
  end
  check(msgs(both, "SAY") == 'EMOTE: grins. "Hey, mon."', "said where you stand: one EMOTE with quoted speech: " .. msgs(both, "SAY"))
  check(msgs(both, "YELL") == 'EMOTE: grins. "Hey, mon."', "yelled combo: one EMOTE with quoted speech: " .. msgs(both, "YELL"))
  check(msgs(both, "GUILD") == "GUILD: *grins.* Hey, mon.", "in guild chat, one message: " .. msgs(both, "GUILD"))
  check(msgs(both, "OFFICER") == "OFFICER: *grins.* Hey, mon.", "officer chat, one message: " .. msgs(both, "OFFICER"))
  check(msgs({ kind = "emote", text = "grins." }, "GUILD") == "GUILD: *grins.*", "an action alone, to the guild")
  check(msgs({ kind = "say", text = "Hey, mon." }, "OFFICER") == "OFFICER: Hey, mon.", "speech alone, to officers")
  -- party and raid: one message to the group (*action* speech, *action*, or speech) so everyone across the zone sees it
  check(msgs(both, "PARTY") == "PARTY: *grins.* Hey, mon.", "party combo: one PARTY message: " .. msgs(both, "PARTY"))
  check(msgs(both, "RAID") == "RAID: *grins.* Hey, mon.", "raid combo: one RAID message: " .. msgs(both, "RAID"))
  check(msgs({ kind = "say", text = "Hey, mon." }, "PARTY") == "PARTY: Hey, mon.", "no action: the speech alone, to the party")
  check(msgs({ kind = "emote", text = "grins." }, "PARTY") == "PARTY: *grins.*", "an action alone, in a party: *action* to party")
  check(msgs({ kind = "emote", text = "grins." }, "RAID") == "RAID: *grins.*", "an action alone, in a raid: *action* to raid")
  check(msgs(both, "RAID", true) == "EMOTE: grins.", "Alt in a raid: the action alone as EMOTE")
  check(msgs({ kind = "emote", text = "grins." }, "SAY") == "EMOTE: grins.", "an action alone where you stand: /e")
  check(msgs({ kind = "say", text = "Hey, mon." }, "SAY") == "SAY: Hey, mon.", "speech alone: /say")
  check(msgs({ kind = "say", text = "Hey, mon." }, "YELL") == "YELL: Hey, mon.", "speech alone: /yell")
  check(msgs(both, "GUILD", true) == "EMOTE: grins.", "Alt: the action alone, as /e, whatever the chat")
  -- byte safety: oversized combo line is trimmed safely to <= 255 bytes
  local longAct = string.rep("a", 140) .. "."
  local longSaid = string.rep("b", 140) .. "."
  local huge = { kind = "emote", text = longAct .. ' "' .. longSaid .. '"' }
  for _, chat in ipairs({ "SAY", "PARTY", "GUILD" }) do
    local o = R.outgoing(huge, chat, false)
    check(#o == 1 and #o[1].text <= 255, "oversized combo trimmed <= 255B in " .. chat .. ": " .. #o[1].text)
  end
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

-- where it goes is the Say or Group toggle's (rp-say-toggle.test.lua), never the chat box's: whatever the chat box is
-- on (a whisper, Trade, guild), Say is /say; Group in a group is the group's chat, each kind of line as it should go
do
  local function on(chatType) Z.chatBox._attrs = { chatType = chatType } end
  for _, t in ipairs({ "SAY", "GUILD", "YELL", "WHISPER", "CHANNEL", "RAID_WARNING", "PARTY" }) do
    on(t)
    local res = press(3)
    check(#res == 1 and res[1] == 'EMOTE: grins. "Both, mon."', "Say, the chat box on " .. t .. ": single EMOTE: "
      .. table.concat(res, " / "))
  end
  on("SAY")
  Z.ns.rp.setChatWay("group")
  check(table.concat(press(1), " / ") == "SAY: Just words.", "Group but in no group: /say")
  Z.env.IsInGroup = function() return true end
  check(table.concat(press(1), " / ") == "PARTY: Just words.", "Group in a group: to the party")
  local gp = press(3)
  check(#gp == 1 and gp[1] == "PARTY: *grins.* Both, mon.", "in a group, both: single PARTY message: "
    .. table.concat(gp, " / "))
  check(table.concat(press(2), " / ") == "PARTY: *waves.*", "in a group, an action alone: *action* to party")
  Z.alt = true
  check(table.concat(press(3), " / ") == "EMOTE: grins.", "in a group, Alt: the action alone")
  Z.alt = false
  Z.env.IsInRaid = function() return true end
  local rpRaid = press(3)
  check(#rpRaid == 1 and rpRaid[1] == "RAID: *grins.* Both, mon.", "in a raid: single RAID message")
  Z.env.IsInRaid = nil
  -- Shift: the other way, /say (single EMOTE for combo)
  Z.shift = true
  local sh = press(3)
  check(#sh == 1 and sh[1] == 'EMOTE: grins. "Both, mon."', "Shift: where you stand (single EMOTE)")
  Z.shift, Z.env.IsInGroup = false, nil
  Z.ns.rp.setChatWay("say")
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

-- ----------------------------------------- no TALK/TALKEX/TALKQ DoEmote spam --
-- DoEmote("TALK") prints "You want to talk things over with <target>." (or "You talk to yourself..."),
-- TALKEX prints "You talk excitedly with <target>.", TALKQ prints "You question <target>." — all out of
-- context after an RP line or portal cast (and /say already plays the talk animation automatically).
do
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  -- 1. R.ANIMS excludes talk/talkex/talkq
  for _, a in ipairs(R.ANIMS) do
    check(not BAD_ANIM[a:upper()], "R.ANIMS must not offer talk emote token: " .. a)
  end
  -- 2. Zero built-in lines across all voices, classes, flyouts and race flair carry TALK/TALKEX/TALKQ
  local V, C, RL = Z.ns.RpVoices, Z.ns.RpClasses, Z.ns.RpRaceLines
  for voice, sits in pairs(V.LINES or {}) do
    for sitKey, list in pairs(sits) do
      for i, l in ipairs(list) do
        check(not BAD_ANIM[l[3]], "RpVoiceLines " .. voice .. "." .. sitKey .. "[" .. i .. "] has " .. tostring(l[3]))
      end
    end
  end
  for cls, sits in pairs(C.LINES or {}) do
    for sitKey, voices in pairs(sits) do
      for voice, list in pairs(voices) do
        for i, l in ipairs(list) do
          check(not BAD_ANIM[l[3]], "RpClasses " .. cls .. "." .. sitKey .. "." .. voice .. "[" .. i .. "] has " .. tostring(l[3]))
        end
      end
    end
  end
  for scope, sits in pairs(RL.RACE_LINES or {}) do
    for sitKey, races in pairs(sits) do
      for race, voices in pairs(races) do
        for voice, list in pairs(voices) do
          for i, l in ipairs(list) do
            check(not BAD_ANIM[l[3]], "RpRaceLines " .. scope .. "." .. sitKey .. "." .. race .. "." .. voice .. "[" .. i .. "] has " .. tostring(l[3]))
          end
        end
      end
    end
  end
  -- 3. Portal casts (and Water/Intellect) with a player targeted never call DoEmote with TALK/TALKEX/TALKQ
  run(1)
  local emotes = {}
  Z.env.DoEmote = function(token) emotes[#emotes + 1] = token end
  Z.targetName, Z.targetNpc = "Farva Larv", nil
  Z.ns.rp.setVoice("spiritual")
  for _, key in ipairs({ "undercity", "orgrimmar", "thunderbluff", "portal", "water", "intellect" }) do
    local sit = R.find(Z.ns.rp.list(), key)
    check(sit, "situation exists: " .. key)
    for i = 1, #sit.lines do
      local before = #emotes
      slash(Z, "/rp " .. key .. " " .. i)
      run(1)
      for j = before + 1, #emotes do
        check(not BAD_ANIM[emotes[j]], key .. " line " .. i .. " called DoEmote(" .. tostring(emotes[j]) .. ")")
      end
    end
  end
  -- 4. Legacy saved edited lines still holding TALK/TALKEX/TALKQ never call DoEmote and never show (talk),
  --    while real emotes (BOW) still play
  local legacy = R.addSituation(db, Z.ns.rp.who(), "Legacy")
  legacy.lines[1] = { kind = "say", text = "Step through, mon.", anim = "TALK" }
  legacy.lines[2] = { kind = "say", text = "Portal up!", anim = "TALKEX" }
  legacy.lines[3] = { kind = "say", text = "Where to?", anim = "TALKQ" }
  legacy.lines[4] = { kind = "say", text = "Safe travels.", anim = "BOW" }
  emotes = {}
  slash(Z, "/rp legacy 1")
  slash(Z, "/rp legacy 2")
  slash(Z, "/rp legacy 3")
  run(1)
  check(#emotes == 0, "legacy TALK/TALKEX/TALKQ lines must not call DoEmote, got: " .. table.concat(emotes, ", "))
  check(not Z.ns.rp.lineLabel(legacy.lines[1]):find("(talk)", 1, true), "lineLabel hides legacy TALK token")
  slash(Z, "/rp legacy 4")
  run(1)
  check(#emotes == 1 and emotes[1] == "BOW", "genuine emote BOW still plays: " .. table.concat(emotes, ", "))
  Z.targetName = nil
  R.restore(db, Z.ns.rp.who())
  Z.ns.rp.setVoice("jovial")
end

-- --------------------------------------- Teleport & Portal single-send regression --
-- WoW Forever 12.0 outdoors allows at most ONE protected SendChatMessage per hardware press:
-- Teleport & Portal combo lines (action + quoted speech) must emit 1 single EMOTE in /say mode
-- and 1 single PARTY message (*action* speech) in /party mode, and every built-in line stays <= 255B.
do
  local sit = R.find(Z.ns.rp.list(), "teleport")
  check(sit and type(sit.flyout) == "table" and #sit.flyout > 0, "mage has teleport flyout")
  local comboSit, comboIdx, comboLine
  for _, f in ipairs(sit.flyout) do
    for i, l in ipairs(f.lines or {}) do
      local a, s = R.split(l)
      if a and s then comboSit, comboIdx, comboLine = f, i, l break end
    end
    if comboLine then break end
  end
  check(comboLine ~= nil, "found a built-in Teleport combo line")
  local act, said = R.split(comboLine)
  -- /say mode: 1 single EMOTE with quoted speech
  Z.ns.rp.setChatWay("say")
  local n = #(Z.said or {})
  slash(Z, "/rp " .. comboSit.key .. " " .. comboIdx)
  local outSay = sent(Z, n)
  check(#outSay == 1 and outSay[1] == 'EMOTE: ' .. act .. ' "' .. said .. '"',
    "Teleport combo in /say emits 1 single EMOTE: " .. table.concat(outSay, " / "))
  -- /party mode: 1 single PARTY with *action* speech
  Z.env.IsInGroup = function() return true end
  Z.ns.rp.setChatWay("group")
  n = #(Z.said or {})
  slash(Z, "/rp " .. comboSit.key .. " " .. comboIdx)
  local outParty = sent(Z, n)
  check(#outParty == 1 and outParty[1] == "PARTY: *" .. act .. "* " .. said,
    "Teleport combo in /party emits 1 single PARTY message: " .. table.concat(outParty, " / "))
  Z.env.IsInGroup = nil
  Z.ns.rp.setChatWay("say")
  -- Every built-in Teleport/Portal line across all 7 voices & both factions emits <= 1 message and <= 255 bytes
  local V = Z.ns.RpVoices
  for _, v in ipairs(V.LIST or {}) do
    for _, fac in ipairs({ "Horde", "Alliance" }) do
      local built = R.builtin(R.who({ voice = v.key, race = "troll", strength = "thick", class = "MAGE", faction = fac }))
      for _, s in ipairs(built) do
        local groups = type(s.flyout) == "table" and s.flyout or { s }
        for _, g in ipairs(groups) do
          for _, l in ipairs(g.lines or {}) do
            for _, ch in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
              local o = R.outgoing(l, ch, false)
              check(#o <= 1, v.key .. "/" .. fac .. "/" .. g.key .. " (" .. ch .. "): #outgoing=" .. #o)
              if o[1] then
                local expanded = R.withTarget(o[1].text, "Zuljin Ashtusk")
                check(#expanded <= 255, v.key .. "/" .. fac .. "/" .. g.key .. " (" .. ch .. "): " .. #expanded .. "B > 255B: " .. expanded)
              end
            end
          end
        end
      end
    end
  end
  check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
end
