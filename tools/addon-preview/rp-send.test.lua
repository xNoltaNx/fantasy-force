-- How an RP line goes out (RpLines.lua, RpChat.lua), on a pretend troll mage (run by kos.test.ts): a line is an action,
-- speech, or both (an emote ending in its quote). WoW 12.0 allows at most ONE (<= 1) SendChatMessage per hardware click
-- both outdoors and inside dungeons/raids, so R.outgoing ALWAYS emits <= 1 message:
--   - Alt-click: 1 EMOTE with action only.
--   - PARTY / RAID / GUILD / OFFICER (Talk & casts): 1 message on that channel (*act* said / *act* / said).
--   - SAY / YELL with cast == true (outdoors & instances): 1 EMOTE (act "said" / act / says, "said").
--   - SAY / YELL with cast ~= true (Talk / social RP): 1 SAY/YELL with said (real speech bubble), or 1 EMOTE if pure action.
-- Shift sends the other way; a line naming the target (%t) is picked with a player targeted, with the name put in, and never without one.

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
-- R.outgoing(line, chat, alt, cast): { { text, chatType } } (STRICTLY <= 1 message, each <= 255 bytes).
-- alt == true: 1 EMOTE (act only).
-- PARTY/RAID/GUILD/OFFICER (both cast=false and cast=true): 1 message on that channel (*act* said / *act* / said).
-- SAY/YELL with cast == true (outdoors & instances): 1 EMOTE (act "said" / act / says, "said").
-- SAY/YELL with cast ~= true (Talk / social RP): 1 SAY/YELL speech bubble when said ~= "", else 1 EMOTE (act).
do
  local both = { kind = "emote", text = "grins. \"Hey, mon.\"" }
  local actOnly = { kind = "emote", text = "grins." }
  local sayOnly = { kind = "say", text = "Hey, mon." }
  local function msgs(line, chat, alt, cast)
    local raw = R.outgoing(line, chat, alt, cast)
    check(#raw <= 1, "R.outgoing ALWAYS <= 1 (" .. tostring(chat) .. ", cast=" .. tostring(cast) .. "): " .. #raw)
    local out = {}
    for _, m in ipairs(raw) do out[#out + 1] = m.chatType .. ": " .. m.text end
    return table.concat(out, " / ")
  end
  -- Talk / social RP (cast == nil / false): real SAY/YELL speech bubble for combo, single *act* said in PARTY/RAID/GUILD/OFFICER
  check(msgs(both, "SAY") == "SAY: Hey, mon.", "Talk SAY combo: 1 real /say bubble: " .. msgs(both, "SAY"))
  check(msgs(both, "SAY", false, false) == "SAY: Hey, mon.", "cast=false SAY combo: 1 real /say bubble")
  check(msgs(both, "YELL") == "YELL: Hey, mon.", "Talk YELL combo: 1 real /yell bubble: " .. msgs(both, "YELL"))
  check(msgs(both, "WHISPER") == "SAY: Hey, mon.", "Talk fallback combo: 1 real /say bubble: " .. msgs(both, "WHISPER"))
  local actTarget = { kind = "emote", text = "nods to %t. \"All good, mon.\"" }
  check(msgs(actTarget, "SAY") == 'EMOTE: nods to %t. "All good, mon."', "Talk SAY combo with %t only in action keeps target in 1 EMOTE")
  check(msgs(both, "GUILD") == "GUILD: *grins.* Hey, mon.", "in guild chat, one message: " .. msgs(both, "GUILD"))
  check(msgs(both, "OFFICER") == "OFFICER: *grins.* Hey, mon.", "officer chat, one message: " .. msgs(both, "OFFICER"))
  check(msgs({ kind = "emote", text = "grins." }, "GUILD") == "GUILD: *grins.*", "an action alone, to the guild")
  check(msgs({ kind = "say", text = "Hey, mon." }, "OFFICER") == "OFFICER: Hey, mon.", "speech alone, to officers")
  -- party and raid (cast ~= true): 1 single message on that channel
  check(msgs(both, "PARTY") == "PARTY: *grins.* Hey, mon.", "party combo: 1 PARTY message: " .. msgs(both, "PARTY"))
  check(msgs(both, "RAID") == "RAID: *grins.* Hey, mon.", "raid combo: 1 RAID message: " .. msgs(both, "RAID"))
  check(msgs(sayOnly, "PARTY") == "PARTY: Hey, mon.", "no action: the speech alone, to the party")
  check(msgs(actOnly, "PARTY") == "PARTY: *grins.*", "an action alone, in a party: *action*")
  check(msgs(actOnly, "RAID") == "RAID: *grins.*", "an action alone, in a raid: *action*")
  check(msgs(both, "RAID", true) == "EMOTE: grins.", "Alt in a raid: the action alone as EMOTE")
  check(msgs({ kind = "emote", text = "grins." }, "SAY") == "EMOTE: grins.", "an action alone where you stand: /e")
  check(msgs({ kind = "say", text = "Hey, mon." }, "SAY") == "SAY: Hey, mon.", "speech alone: /say")
  check(msgs({ kind = "say", text = "Hey, mon." }, "YELL") == "YELL: Hey, mon.", "speech alone: /yell")
  check(msgs(both, "GUILD", true) == "EMOTE: grins.", "Alt: the action alone, as /e, whatever the chat")
  -- cast == true (spell cast outdoors & instances): <= 1 message, EMOTE in SAY/YELL, *act* said in PARTY/RAID/GUILD/OFFICER
  for _, chat in ipairs({ "SAY", "YELL", "PARTY", "RAID", "GUILD", "OFFICER" }) do
    check(#R.outgoing(both, chat, false, true) == 1, "cast=true combo emits 1 message in " .. chat)
    check(#R.outgoing(both, chat, true, true) == 1, "cast=true alt=true emits 1 message in " .. chat)
    check(#R.outgoing(both, chat, false, false) == 1, "cast=false combo emits 1 message in " .. chat)
    check(#R.outgoing(both, chat, true, false) == 1, "cast=false alt=true emits 1 message in " .. chat)
  end
  check(msgs(both, "SAY", false, true) == 'EMOTE: grins. "Hey, mon."', "single=true SAY combo: safe single EMOTE: " .. msgs(both, "SAY", false, true))
  check(msgs(both, "YELL", false, true) == 'EMOTE: grins. "Hey, mon."', "single=true YELL combo: safe single EMOTE: " .. msgs(both, "YELL", false, true))
  check(msgs(both, "WHISPER", false, true) == 'EMOTE: grins. "Hey, mon."', "single=true fallback combo: safe single EMOTE")
  check(msgs(actOnly, "SAY", false, true) == "EMOTE: grins.", "single=true SAY action-only: /e")
  check(msgs(actOnly, "YELL", false, true) == "EMOTE: grins.", "single=true YELL action-only: /e")
  check(msgs(sayOnly, "SAY", false, true) == 'EMOTE: says, "Hey, mon."', "single=true SAY speech-only: safe single EMOTE")
  check(msgs(sayOnly, "YELL", false, true) == 'EMOTE: says, "Hey, mon."', "single=true YELL speech-only: safe single EMOTE")
  check(msgs(both, "PARTY", false, true) == "PARTY: *grins.* Hey, mon.", "single=true PARTY combo: one PARTY message")
  check(msgs(both, "RAID", false, true) == "RAID: *grins.* Hey, mon.", "single=true RAID combo: one RAID message")
  check(msgs(actOnly, "PARTY", false, true) == "PARTY: *grins.*", "single=true PARTY action-only: *action*")
  check(msgs(actOnly, "RAID", false, true) == "RAID: *grins.*", "single=true RAID action-only: *action*")
  check(msgs(sayOnly, "PARTY", false, true) == "PARTY: Hey, mon.", "single=true PARTY speech-only")
  check(msgs(both, "PARTY", true, true) == "EMOTE: grins.", "single=true Alt: EMOTE only")
  -- byte safety: oversized combo line is trimmed safely to <= 255 bytes in both modes, always strictly 1 message
  local longAct = string.rep("a", 260) .. "."
  local longSaid = string.rep("b", 260) .. "."
  local huge = { kind = "emote", text = longAct .. ' "' .. longSaid .. '"' }
  for _, cast in ipairs({ false, true }) do
    for _, chat in ipairs({ "SAY", "YELL", "PARTY", "RAID", "GUILD" }) do
      local o = R.outgoing(huge, chat, false, cast)
      check(#o == 1, "oversized combo emits 1 message in " .. chat .. " cast=" .. tostring(cast) .. ": " .. #o)
      for _, m in ipairs(o) do
        check(#m.text <= 255, "oversized combo trimmed <= 255B in " .. chat .. " cast=" .. tostring(cast) .. ": " .. #m.text)
      end
    end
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
    check(table.concat(press(3), " / ") == "SAY: Both, mon.", "Say, the chat box on " .. t .. ": 1 real /say bubble: "
      .. table.concat(press(3), " / "))
  end
  on("SAY")
  Z.ns.rp.setChatWay("group")
  check(table.concat(press(1), " / ") == "SAY: Just words.", "Group but in no group: /say")
  Z.env.IsInGroup = function() return true end
  check(table.concat(press(1), " / ") == "PARTY: Just words.", "Group in a group: to the party")
  check(table.concat(press(3), " / ") == "PARTY: *grins.* Both, mon.", "in a group, both: 1 PARTY message: "
    .. table.concat(press(3), " / "))
  check(table.concat(press(2), " / ") == "PARTY: *waves.*", "in a group, an action alone: 1 PARTY *action*")
  Z.alt = true
  check(table.concat(press(3), " / ") == "EMOTE: grins.", "in a group, Alt: the action alone")
  Z.alt = false
  Z.env.IsInRaid = function() return true end
  check(table.concat(press(3), " / ") == "RAID: *grins.* Both, mon.", "in a raid: 1 RAID message")
  Z.env.IsInRaid = nil
  -- Shift: the other way, /say
  Z.shift = true
  check(table.concat(press(3), " / ") == "SAY: Both, mon.", "Shift: 1 real /say bubble")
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

-- --------------------------------------- Outdoor cast vs Talk / instance regression --
-- Talk / social RP clicks outdoors AND all spell casts inside instances emit the classic /e + /say (or /p / /ra)
-- combo. Outdoor spell casts (cast truthy & IsInInstance() == false) emit at most ONE message: a real /say speech
-- bubble for combo lines (never silent /e), /e for action-only, and single *action* speech in party/raid.
do
  local both = { kind = "emote", text = "grins. \"Hey, mon.\"" }
  local actOnly = { kind = "emote", text = "grins." }

  -- 1. Direct rp.say: non-cast outdoors -> 1 SAY bubble / 1 PARTY *act* said
  Z.inInstance, Z.instanceType = false, "none"
  local n = #(Z.said or {})
  check(Z.ns.rp.say(both, "SAY", false, nil, false) == nil, "rp.say non-cast outdoors succeeds")
  check(table.concat(sent(Z, n), " / ") == "SAY: Hey, mon.",
    "rp.say non-cast outdoors emits 1 SAY bubble: " .. table.concat(sent(Z, n), " / "))
  n = #(Z.said or {})
  check(Z.ns.rp.say(both, "PARTY", false, nil, false) == nil, "rp.say non-cast outdoors PARTY succeeds")
  check(table.concat(sent(Z, n), " / ") == "PARTY: *grins.* Hey, mon.",
    "rp.say non-cast outdoors PARTY emits 1 PARTY message: " .. table.concat(sent(Z, n), " / "))

  -- 2. Direct rp.say: spell cast outdoors -> single real /say speech bubble (or /e for action-only, single *act* said in group)
  n = #(Z.said or {})
  check(Z.ns.rp.say(both, "SAY", false, nil, true) == nil, "rp.say outdoor cast SAY succeeds")
  local outCastSay = sent(Z, n)
  check(#outCastSay == 1 and outCastSay[1] == 'EMOTE: grins. "Hey, mon."',
    "rp.say outdoor cast combo emits 1 real SAY speech bubble: " .. table.concat(outCastSay, " / "))
  n = #(Z.said or {})
  check(Z.ns.rp.say(actOnly, "SAY", false, nil, true) == nil, "rp.say outdoor cast action-only succeeds")
  local outCastAct = sent(Z, n)
  check(#outCastAct == 1 and outCastAct[1] == "EMOTE: grins.",
    "rp.say outdoor cast action-only emits 1 EMOTE: " .. table.concat(outCastAct, " / "))
  n = #(Z.said or {})
  check(Z.ns.rp.say(both, "PARTY", false, nil, true) == nil, "rp.say outdoor cast PARTY succeeds")
  local outCastParty = sent(Z, n)
  check(#outCastParty == 1 and outCastParty[1] == "PARTY: *grins.* Hey, mon.",
    "rp.say outdoor cast PARTY emits 1 PARTY message: " .. table.concat(outCastParty, " / "))
  n = #(Z.said or {})
  check(Z.ns.rp.say(both, "RAID", false, nil, true) == nil, "rp.say outdoor cast RAID succeeds")
  local outCastRaid = sent(Z, n)
  check(#outCastRaid == 1 and outCastRaid[1] == "RAID: *grins.* Hey, mon.",
    "rp.say outdoor cast RAID emits 1 RAID message: " .. table.concat(outCastRaid, " / "))

  -- 3. Direct rp.say: spell cast inside an instance -> STILL strictly 1 message (zero UNKNOWN()!)
  Z.inInstance, Z.instanceType = true, "party"
  n = #(Z.said or {})
  check(Z.ns.rp.say(both, "SAY", false, nil, true) == nil, "rp.say instance cast SAY succeeds")
  check(table.concat(sent(Z, n), " / ") == 'EMOTE: grins. "Hey, mon."',
    "rp.say instance cast SAY emits 1 EMOTE: " .. table.concat(sent(Z, n), " / "))
  n = #(Z.said or {})
  check(Z.ns.rp.say(both, "PARTY", false, nil, true) == nil, "rp.say instance cast PARTY succeeds")
  check(table.concat(sent(Z, n), " / ") == "PARTY: *grins.* Hey, mon.",
    "rp.say instance cast PARTY emits 1 PARTY message: " .. table.concat(sent(Z, n), " / "))
  Z.inInstance, Z.instanceType = true, "raid"
  n = #(Z.said or {})
  check(Z.ns.rp.say(both, "RAID", false, nil, true) == nil, "rp.say raid instance cast RAID succeeds")
  check(table.concat(sent(Z, n), " / ") == "RAID: *grins.* Hey, mon.",
    "rp.say raid instance cast RAID emits 1 RAID message: " .. table.concat(sent(Z, n), " / "))

  -- 3b. Director's exact Stratholme scenarios (inInstance = true, party dungeon)
  do
    local S = mk("Zuljin Stratholme", { "Troll", "Troll" }, { known = { ["Portal: Undercity"] = true }, inInstance = true, instanceType = "party" })
    S.zone = "Stratholme"
    local SR = S.ns.RpLines
    local vicSit, ucSit = SR.find(S.ns.rp.list(), "victory"), SR.find(S.ns.rp.list(), "undercity")
    check(vicSit and ucSit, "Stratholme mage has victory and Portal: Undercity")
    local vicIdx, vicLine, ucIdx, ucLine
    for i, l in ipairs(vicSit.lines or {}) do local a, s = SR.split(l); if a and s then vicIdx, vicLine = i, l break end end
    for i, l in ipairs(ucSit.lines or {}) do local a, s = SR.split(l); if a and s then ucIdx, ucLine = i, l break end end
    check(vicLine and ucLine, "found built-in combo lines for Victory and Portal: Undercity")
    local vAct, vSaid = SR.split(vicLine)
    local uAct, uSaid = SR.split(ucLine)
    S.ns.rp.setChatWay("say")
    n = #(S.said or {})
    slash(S, "/rp victory " .. vicIdx)
    local out1 = sent(S, n)
    check(#out1 == 1 and out1[1] == "SAY: " .. vSaid, "Stratholme Victory /say emits 1 SAY bubble: " .. table.concat(out1, " / "))
    S.env.IsInGroup = function() return true end
    S.ns.rp.setChatWay("group")
    n = #(S.said or {})
    slash(S, "/rp victory " .. vicIdx)
    local out2 = sent(S, n)
    check(#out2 == 1 and out2[1] == "PARTY: *" .. vAct .. "* " .. vSaid, "Stratholme Victory PARTY emits 1 PARTY *act* said: " .. table.concat(out2, " / "))
    n = #(S.said or {})
    check(S.ns.rp.say(ucLine, "PARTY", false, ucSit, true) == nil, "Stratholme Portal: Undercity PARTY succeeds")
    local out3 = sent(S, n)
    check(#out3 == 1 and out3[1] == "PARTY: *" .. uAct .. "* " .. uSaid, "Stratholme Portal: Undercity PARTY emits 1 PARTY *act* said: " .. table.concat(out3, " / "))
    n = #(S.said or {})
    check(S.ns.rp.say(ucLine, "SAY", false, ucSit, true) == nil, "Stratholme Portal: Undercity SAY succeeds")
    local out4 = sent(S, n)
    check(#out4 == 1 and out4[1] == 'EMOTE: ' .. uAct .. ' "' .. uSaid .. '"', "Stratholme Portal: Undercity SAY emits 1 EMOTE: " .. table.concat(out4, " / "))
    S.alt = true
    S.ns.rp.setChatWay("say")
    n = #(S.said or {})
    slash(S, "/rp victory " .. vicIdx)
    local out5 = sent(S, n)
    S.alt = false
    check(#out5 == 1 and out5[1] == "EMOTE: " .. vAct, "Stratholme Alt-click Victory emits 1 EMOTE action-only: " .. table.concat(out5, " / "))
    check(#FakeGame.tainted(S) == 0, "zero taint (Stratholme): " .. table.concat(FakeGame.tainted(S), "; "))
  end

  -- 4. Secret IsInInstance return on spell cast -> fails safe to single-send (no error, no taint)
  local prevSecret = Z.env.issecretvalue
  local secretVal = {}
  Z.env.issecretvalue = function(v) return v == secretVal end
  Z.inInstance = secretVal
  n = #(Z.said or {})
  check(Z.ns.rp.say(both, "SAY", false, nil, true) == nil, "rp.say secret IsInInstance succeeds safely")
  local outSec = sent(Z, n)
  check(#outSec == 1 and outSec[1] == 'EMOTE: grins. "Hey, mon."',
    "secret IsInInstance fails safe to single SAY: " .. table.concat(outSec, " / "))
  Z.env.issecretvalue = prevSecret
  Z.inInstance, Z.instanceType = false, "none"

  -- 5. Real Teleport combo line with Teleport spell known: outdoors = 1 SAY / 1 PARTY; instance = EMOTE + SAY / EMOTE + PARTY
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
  local spName = comboSit.spell or (comboSit.action and comboSit.action.spell)
  check(type(spName) == "string" and spName ~= "", "Teleport combo has a spell name")
  local K = mk("Zuljin Known", { "Troll", "Troll" }, { known = { [spName] = true } })
  -- Outdoors /say: 1 single SAY speech bubble
  K.ns.rp.setChatWay("say")
  K.inInstance, K.instanceType = false, "none"
  n = #(K.said or {})
  slash(K, "/rp " .. comboSit.key .. " " .. comboIdx)
  local outSay = sent(K, n)
  check(#outSay == 1 and outSay[1] == 'EMOTE: ' .. act .. ' "' .. said .. '"',
    "Teleport combo outdoors in /say emits 1 real SAY bubble: " .. table.concat(outSay, " / "))
  -- Outdoors /party: 1 single PARTY with *action* speech
  K.env.IsInGroup = function() return true end
  K.ns.rp.setChatWay("group")
  n = #(K.said or {})
  slash(K, "/rp " .. comboSit.key .. " " .. comboIdx)
  local outParty = sent(K, n)
  check(#outParty == 1 and outParty[1] == "PARTY: *" .. act .. "* " .. said,
    "Teleport combo outdoors in /party emits 1 single PARTY message: " .. table.concat(outParty, " / "))
  -- Inside an instance: full /e + /say and /e + /p
  K.inInstance, K.instanceType = true, "party"
  K.ns.rp.setChatWay("say")
  n = #(K.said or {})
  slash(K, "/rp " .. comboSit.key .. " " .. comboIdx)
  local instSay = sent(K, n)
  check(#instSay == 1 and instSay[1] == 'EMOTE: ' .. act .. ' "' .. said .. '"',
    "Teleport combo inside instance in /say emits 1 EMOTE: " .. table.concat(instSay, " / "))
  K.ns.rp.setChatWay("group")
  n = #(K.said or {})
  slash(K, "/rp " .. comboSit.key .. " " .. comboIdx)
  local instParty = sent(K, n)
  check(#instParty == 1 and instParty[1] == "PARTY: *" .. act .. "* " .. said,
    "Teleport combo inside instance in /party emits 1 PARTY message: " .. table.concat(instParty, " / "))
  K.env.IsInGroup = nil
  K.ns.rp.setChatWay("say")
  check(#FakeGame.tainted(K) == 0, "zero taint (known mage): " .. table.concat(FakeGame.tainted(K), "; "))
  -- 6. Every built-in line across all 7 voices & both factions stays <= 255 bytes in both default and single modes
  local V = Z.ns.RpVoices
  for _, v in ipairs(V.LIST or {}) do
    for _, fac in ipairs({ "Horde", "Alliance" }) do
      local built = R.builtin(R.who({ voice = v.key, race = "troll", strength = "thick", class = "MAGE", faction = fac }))
      for _, s in ipairs(built) do
        local groups = type(s.flyout) == "table" and s.flyout or { s }
        for _, g in ipairs(groups) do
          for _, l in ipairs(g.lines or {}) do
            for _, ch in ipairs({ "SAY", "YELL", "PARTY", "RAID", "GUILD" }) do
              for _, single in ipairs({ false, true }) do
                local o = R.outgoing(l, ch, false, single)
                check(#o <= 1, v.key .. "/" .. fac .. "/" .. g.key .. " (" .. ch .. ", cast=" .. tostring(single) .. "): #outgoing=" .. #o)
                for _, m in ipairs(o) do
                  local expanded = R.withTarget(m.text, "Zuljin Ashtusk")
                  check(#expanded <= 255, v.key .. "/" .. fac .. "/" .. g.key .. " (" .. ch .. ", single=" .. tostring(single) .. "): " .. #expanded .. "B > 255B: " .. expanded)
                end
              end
            end
          end
        end
      end
    end
  end
  check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
end

-- ------------------------------------------- DoEmote target regression (Lua ternary trap) --
-- `target and nil or "none"` in Lua always evaluates to "none" because nil is falsy, which caused
-- `DoEmote("THANK", "none")` -> "You thank everyone around you." even when a player was targeted.
do
  local calls = {}
  local prevDoEmote = Z.env.DoEmote
  Z.env.DoEmote = function(token, unit)
    calls[#calls + 1] = { token = token, unit = unit }
  end
  local line = { kind = "say", text = "Thanks, %t.", anim = "THANK" }
  local untargetedLine = { kind = "say", text = "Thanks.", anim = "THANK" }
  local sitThanks = { key = "thanks", label = "Thanks", lines = { line } }

  -- 1. With a friendly player targeted ("Kaelor"): DoEmote("THANK") called with nil 2nd arg (never "none")!
  Z.targetName = "Kaelor"
  Z.targetIsPlayer = true
  calls = {}
  check(Z.ns.rp.say(line, "SAY", false, sitThanks) == nil, "targeted Thanks succeeds")
  run(1)
  check(#calls == 1 and calls[1].token == "THANK" and calls[1].unit == nil,
    "targeted Thanks calls DoEmote(THANK) with nil target, got: " .. tostring(calls[1] and calls[1].unit))

  -- 2. With no target: DoEmote("THANK", "none") called so untargeted speech never thanks a stray mob
  Z.targetName = nil
  calls = {}
  check(Z.ns.rp.say(untargetedLine, "SAY", false, sitThanks) == nil, "untargeted Thanks succeeds")
  run(1)
  check(#calls == 1 and calls[1].token == "THANK" and calls[1].unit == "none",
    "untargeted Thanks calls DoEmote(THANK, 'none'), got: " .. tostring(calls[1] and calls[1].unit))

  -- 3. Smart-buff castOn unit ("party2") passes that exact unit token to DoEmote
  Z.targetName = "Ragnaros"
  Z.targetIsPlayer = false
  Z.ns.rp.castOn = { unit = "party2", name = "Zuljin" }
  calls = {}
  check(Z.ns.rp.say(line, "SAY", false, sitThanks) == nil, "smart-buff party2 Thanks succeeds")
  run(1)
  check(#calls == 1 and calls[1].token == "THANK" and calls[1].unit == "party2",
    "smart-buff castOn passes party2 to DoEmote, got: " .. tostring(calls[1] and calls[1].unit))
  Z.ns.rp.castOn = nil
  Z.targetName = nil
  Z.targetIsPlayer = true
  Z.env.DoEmote = prevDoEmote
end
