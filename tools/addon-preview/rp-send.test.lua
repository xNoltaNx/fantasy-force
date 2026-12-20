-- How an RP line goes out (RpLines.lua, RpChat.lua), on a pretend troll mage (run by kos.test.ts): a line is an action,
-- speech, or both (an emote ending in its quote). On WoW Forever 1.60.1, sending /e (EMOTE) followed by /say
-- (SAY/YELL/PARTY/RAID) AND DoEmote works cleanly outdoors and inside dungeons/raids for both Talk clicks and spell
-- casts, while GUILD / OFFICER / WHISPER emit 1 single channel message (*act* said / *act* / said).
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
-- R.outgoing(line, chat, alt): { { text, chatType } } (each <= 255 bytes).
-- alt == true: 1 EMOTE (act only).
-- GUILD / OFFICER / WHISPER: 1 message on that channel (*act* said / *act* / said).
-- SAY / YELL / PARTY / RAID: action as EMOTE, then speech as its own message to chat (2-part /e + /say or /p / /ra).
do
  local both = { kind = "emote", text = "grins. \"Hey, mon.\"" }
  local actOnly = { kind = "emote", text = "grins." }
  local sayOnly = { kind = "say", text = "Hey, mon." }
  local function msgs(line, chat, alt)
    local raw = R.outgoing(line, chat, alt)
    check(#raw >= 1 and #raw <= 2, "R.outgoing emits 1-2 messages (" .. tostring(chat) .. "): " .. #raw)
    local out = {}
    for _, m in ipairs(raw) do out[#out + 1] = m.chatType .. ": " .. m.text end
    return table.concat(out, " / ")
  end
  check(msgs(both, "SAY") == "EMOTE: grins. / SAY: Hey, mon.", "SAY combo: /e then /say: " .. msgs(both, "SAY"))
  check(msgs(both, "YELL") == "EMOTE: grins. / YELL: Hey, mon.", "YELL combo: /e then /yell: " .. msgs(both, "YELL"))
  check(msgs(both, "WHISPER") == "WHISPER: *grins.* Hey, mon.", "WHISPER combo: 1 WHISPER message: " .. msgs(both, "WHISPER"))
  check(msgs(both, "CHANNEL") == "EMOTE: grins. / SAY: Hey, mon.", "fallback combo: /e then /say: " .. msgs(both, "CHANNEL"))
  local actTarget = { kind = "emote", text = "nods to %t. \"All good, mon.\"" }
  check(msgs(actTarget, "SAY") == "EMOTE: nods to %t. / SAY: All good, mon.", "SAY combo with %t in action emits /e + /say")
  check(msgs(both, "GUILD") == "GUILD: *grins.* Hey, mon.", "in guild chat, one message: " .. msgs(both, "GUILD"))
  check(msgs(both, "OFFICER") == "OFFICER: *grins.* Hey, mon.", "officer chat, one message: " .. msgs(both, "OFFICER"))
  check(msgs({ kind = "emote", text = "grins." }, "GUILD") == "GUILD: *grins.*", "an action alone, to the guild")
  check(msgs({ kind = "say", text = "Hey, mon." }, "OFFICER") == "OFFICER: Hey, mon.", "speech alone, to officers")
  check(msgs(both, "PARTY") == "EMOTE: grins. / PARTY: Hey, mon.", "party combo: /e then PARTY: " .. msgs(both, "PARTY"))
  check(msgs(both, "RAID") == "EMOTE: grins. / RAID: Hey, mon.", "raid combo: /e then RAID: " .. msgs(both, "RAID"))
  check(msgs(sayOnly, "PARTY") == "PARTY: Hey, mon.", "no action: the speech alone, to the party")
  check(msgs(actOnly, "PARTY") == "EMOTE: grins.", "an action alone, in a party: /e")
  check(msgs(actOnly, "RAID") == "EMOTE: grins.", "an action alone, in a raid: /e")
  check(msgs(both, "RAID", true) == "EMOTE: grins.", "Alt in a raid: the action alone as EMOTE")
  check(msgs({ kind = "emote", text = "grins." }, "SAY") == "EMOTE: grins.", "an action alone where you stand: /e")
  check(msgs({ kind = "say", text = "Hey, mon." }, "SAY") == "SAY: Hey, mon.", "speech alone: /say")
  check(msgs({ kind = "say", text = "Hey, mon." }, "YELL") == "YELL: Hey, mon.", "speech alone: /yell")
  check(msgs(both, "GUILD", true) == "EMOTE: grins.", "Alt: the action alone, as /e, whatever the chat")
  -- byte safety: oversized combo line is trimmed safely to <= 255 bytes per message
  local longAct = string.rep("a", 260) .. "."
  local longSaid = string.rep("b", 260) .. "."
  local huge = { kind = "emote", text = longAct .. ' "' .. longSaid .. '"' }
  for _, chat in ipairs({ "SAY", "YELL", "PARTY", "RAID", "GUILD", "WHISPER" }) do
    local o = R.outgoing(huge, chat, false)
    local wantN = (chat == "GUILD" or chat == "WHISPER") and 1 or 2
    check(#o == wantN, "oversized combo emits " .. wantN .. " message(s) in " .. chat .. ": " .. #o)
    for _, m in ipairs(o) do
      check(#m.text <= 255, "oversized combo trimmed <= 255B in " .. chat .. ": " .. #m.text)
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
local function press(line)
  local n = #(Z.said or {})
  slash(Z, "/rp test " .. line)
  return sent(Z, n)
end

-- where it goes is the Say or Group toggle's (rp-say-toggle.test.lua), never the chat box's
do
  local function on(chatType) Z.chatBox._attrs = { chatType = chatType } end
  for _, t in ipairs({ "SAY", "GUILD", "YELL", "WHISPER", "CHANNEL", "RAID_WARNING", "PARTY" }) do
    on(t)
    check(table.concat(press(3), " / ") == "EMOTE: grins. / SAY: Both, mon.", "Say, the chat box on " .. t .. ": /e then /say: "
      .. table.concat(press(3), " / "))
  end
  on("SAY")
  Z.ns.rp.setChatWay("group")
  check(table.concat(press(1), " / ") == "SAY: Just words.", "Group but in no group: /say")
  Z.env.IsInGroup = function() return true end
  check(table.concat(press(1), " / ") == "PARTY: Just words.", "Group in a group: to the party")
  check(table.concat(press(3), " / ") == "EMOTE: grins. / PARTY: Both, mon.", "in a group, both: /e then PARTY: "
    .. table.concat(press(3), " / "))
  check(table.concat(press(2), " / ") == "EMOTE: waves.", "in a group, an action alone: /e")
  Z.alt = true
  check(table.concat(press(3), " / ") == "EMOTE: grins.", "in a group, Alt: the action alone")
  Z.alt = false
  Z.env.IsInRaid = function() return true end
  check(table.concat(press(3), " / ") == "EMOTE: grins. / RAID: Both, mon.", "in a raid: /e then RAID")
  Z.env.IsInRaid = nil
  Z.shift = true
  check(table.concat(press(3), " / ") == "EMOTE: grins. / SAY: Both, mon.", "Shift: /e then /say")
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
do
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  for _, a in ipairs(R.ANIMS) do
    check(not BAD_ANIM[a:upper()], "R.ANIMS must not offer talk emote token: " .. a)
  end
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

-- --------------------------------------- Restored /e + /say + DoEmote on Forever 1.60.1 --
do
  local both = { kind = "emote", text = "grins. \"Hey, mon.\"", anim = "CHEER" }
  local actOnly = { kind = "emote", text = "grins." }
  local emotes = {}
  local prevDoEmote = Z.env.DoEmote
  Z.env.DoEmote = function(token, unit) emotes[#emotes + 1] = { token = token, unit = unit } end

  -- 1. Outdoors non-cast combo: /e + /say + DoEmote
  Z.inInstance, Z.instanceType = false, "none"
  local n = #(Z.said or {})
  emotes = {}
  check(Z.ns.rp.say(both, "SAY", false, { key = "hello", label = "Hello" }, false) == nil, "rp.say non-cast outdoors succeeds")
  run(1)
  check(table.concat(sent(Z, n), " / ") == "EMOTE: grins. / SAY: Hey, mon.",
    "rp.say non-cast outdoors emits EMOTE + SAY: " .. table.concat(sent(Z, n), " / "))
  check(#emotes == 1 and emotes[1].token == "CHEER", "Talk combo also plays DoEmote")

  -- 2. Conjure Water cast combo outdoors & inside instance: /e + /say + DoEmote
  local waterSit = R.find(Z.ns.rp.list(), "water")
  check(waterSit, "mage has Conjure Water situation")
  local wCombo
  for _, l in ipairs(waterSit.lines or {}) do
    local a, s = R.split(l)
    if a and s then wCombo = l break end
  end
  check(wCombo ~= nil, "Conjure Water has a built-in combo line")
  local wAct, wSaid = R.split(wCombo)
  for _, inst in ipairs({ false, true }) do
    Z.inInstance, Z.instanceType = inst, inst and "party" or "none"
    n = #(Z.said or {})
    emotes = {}
    check(Z.ns.rp.say(wCombo, "SAY", false, waterSit, true) == nil, "Conjure Water cast succeeds (inInstance=" .. tostring(inst) .. ")")
    run(1)
    local outW = sent(Z, n)
    check(#outW == 2 and outW[1] == "EMOTE: " .. wAct and outW[2] == "SAY: " .. wSaid,
      "Conjure Water combo emits EMOTE + SAY (inInstance=" .. tostring(inst) .. "): " .. table.concat(outW, " / "))
    if R.animOf(wCombo) then
      check(#emotes == 1 and emotes[1].token == R.animOf(wCombo), "Conjure Water combo plays DoEmote")
    end
  end

  -- 3. Pure action-only & pure speech-only still emit 1 message
  Z.inInstance, Z.instanceType = false, "none"
  n = #(Z.said or {})
  check(Z.ns.rp.say(actOnly, "SAY", false, nil, true) == nil, "rp.say action-only succeeds")
  check(table.concat(sent(Z, n), " / ") == "EMOTE: grins.", "action-only emits 1 EMOTE")

  -- 4. Stratholme Victory & Portal: Undercity in SAY and PARTY emit /e + SAY/PARTY
  do
    local S = mk("Zuljin Stratholme", { "Troll", "Troll" }, { known = { ["Portal: Undercity"] = true }, inInstance = true, instanceType = "party" })
    S.zone = "Stratholme"
    local SR = S.ns.RpLines
    local vicSit, ucSit = SR.find(S.ns.rp.list(), "victory"), SR.find(S.ns.rp.list(), "undercity")
    check(vicSit and ucSit, "Stratholme mage has victory and Portal: Undercity")
    local vicIdx, vicLine, ucLine
    for i, l in ipairs(vicSit.lines or {}) do local a, s = SR.split(l); if a and s then vicIdx, vicLine = i, l break end end
    for _, l in ipairs(ucSit.lines or {}) do local a, s = SR.split(l); if a and s then ucLine = l break end end
    check(vicLine and ucLine, "found built-in combo lines for Victory and Portal: Undercity")
    local vAct, vSaid = SR.split(vicLine)
    local uAct, uSaid = SR.split(ucLine)
    S.ns.rp.setChatWay("say")
    n = #(S.said or {})
    slash(S, "/rp victory " .. vicIdx)
    check(table.concat(sent(S, n), " / ") == "EMOTE: " .. vAct .. " / SAY: " .. vSaid,
      "Stratholme Victory /say emits EMOTE + SAY: " .. table.concat(sent(S, n), " / "))
    S.env.IsInGroup = function() return true end
    S.ns.rp.setChatWay("group")
    n = #(S.said or {})
    slash(S, "/rp victory " .. vicIdx)
    check(table.concat(sent(S, n), " / ") == "EMOTE: " .. vAct .. " / PARTY: " .. vSaid,
      "Stratholme Victory PARTY emits EMOTE + PARTY: " .. table.concat(sent(S, n), " / "))
    n = #(S.said or {})
    check(S.ns.rp.say(ucLine, "SAY", false, ucSit, true) == nil, "Stratholme Portal: Undercity SAY succeeds")
    check(table.concat(sent(S, n), " / ") == "EMOTE: " .. uAct .. " / SAY: " .. uSaid,
      "Stratholme Portal: Undercity SAY emits EMOTE + SAY: " .. table.concat(sent(S, n), " / "))
    S.alt = true
    S.ns.rp.setChatWay("say")
    n = #(S.said or {})
    slash(S, "/rp victory " .. vicIdx)
    S.alt = false
    check(table.concat(sent(S, n), " / ") == "EMOTE: " .. vAct, "Stratholme Alt-click Victory emits 1 EMOTE action-only")
    check(#FakeGame.tainted(S) == 0, "zero taint (Stratholme): " .. table.concat(FakeGame.tainted(S), "; "))
  end

  -- 5. Every built-in line across all voices & both factions stays <= 255 bytes per emitted message
  local V = Z.ns.RpVoices
  for _, v in ipairs(V.LIST or {}) do
    for _, fac in ipairs({ "Horde", "Alliance" }) do
      local built = R.builtin(R.who({ voice = v.key, race = "troll", strength = "thick", class = "MAGE", faction = fac }))
      for _, s in ipairs(built) do
        local groups = type(s.flyout) == "table" and s.flyout or { s }
        for _, g in ipairs(groups) do
          for _, l in ipairs(g.lines or {}) do
            for _, ch in ipairs({ "SAY", "YELL", "PARTY", "RAID", "GUILD", "WHISPER" }) do
              local o = R.outgoing(l, ch, false)
              local maxN = (ch == "GUILD" or ch == "WHISPER") and 1 or 2
              check(#o >= 1 and #o <= maxN, v.key .. "/" .. fac .. "/" .. g.key .. " (" .. ch .. "): #outgoing=" .. #o)
              for _, m in ipairs(o) do
                local expanded = R.withTarget(m.text, "Zuljin Ashtusk")
                check(#expanded <= 255, v.key .. "/" .. fac .. "/" .. g.key .. " (" .. ch .. "): " .. #expanded .. "B > 255B: " .. expanded)
              end
            end
          end
        end
      end
    end
  end
  Z.env.DoEmote = prevDoEmote
  check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
end

-- ------------------------------------------- Quiet /rp diag ring buffer --
do
  Z.ns.rp.diag("clear")
  check(#Z.ns.rp.diagEntries() == 0, "diag starts empty after clear")
  local chatBefore = #Z.chat
  -- Simulate a recent send followed by ADDON_ACTION_BLOCKED for SendChatMessage & DoEmote
  Z.ns.rp.say({ kind = "say", text = "Testing diag." }, "SAY", false, { key = "water", label = "Conjure Water" }, true)
  Z.inInstance = true
  Z.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "SendChatMessage()")
  Z.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "DoEmote()")
  -- Must be completely quiet in chat during play!
  check(#Z.chat == chatBefore, "ADDON_ACTION_BLOCKED never prints chat spam during play")
  local entries = Z.ns.rp.diagEntries()
  check(#entries == 2, "diag recorded 2 blocked actions, got: " .. #entries)
  check(entries[1].func == "SendChatMessage()" and entries[1].sit == "water" and entries[1].inInstance == true,
    "diag entry 1 captured func/sit/inInstance")
  check(entries[2].func == "DoEmote()", "diag entry 2 captured DoEmote")
  -- Readable via /rp diag and clearable via /rp diag clear
  local c0 = #Z.chat
  slash(Z, "/rp diag")
  check(printed(Z, "RP diag: 2 blocked action(s)", c0 + 1), "/rp diag prints summary on demand")
  check(printed(Z, "SendChatMessage()", c0 + 1), "/rp diag includes blocked function name")
  slash(Z, "/rp diag clear")
  check(#Z.ns.rp.diagEntries() == 0, "/rp diag clear empties ring buffer")
  -- Bounded ring buffer check
  for i = 1, 65 do
    Z.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "SendChatMessage()")
  end
  check(#Z.ns.rp.diagEntries() == Z.ns.rp.DIAG_MAX, "diag ring buffer caps at DIAG_MAX (" .. Z.ns.rp.DIAG_MAX .. ")")
  Z.ns.rp.diag("clear")
  Z.inInstance = false
end

-- ------------------------------------------- DoEmote target regression (Lua ternary trap) --
do
  local calls = {}
  local prevDoEmote = Z.env.DoEmote
  Z.env.DoEmote = function(token, unit)
    calls[#calls + 1] = { token = token, unit = unit }
  end
  local line = { kind = "say", text = "Thanks, %t.", anim = "THANK" }
  local untargetedLine = { kind = "say", text = "Thanks.", anim = "THANK" }
  local sitThanks = { key = "thanks", label = "Thanks", lines = { line } }

  Z.targetName = "Kaelor"
  Z.targetIsPlayer = true
  calls = {}
  check(Z.ns.rp.say(line, "SAY", false, sitThanks) == nil, "targeted Thanks succeeds")
  run(1)
  check(#calls == 1 and calls[1].token == "THANK" and calls[1].unit == nil,
    "targeted Thanks calls DoEmote(THANK) with nil target, got: " .. tostring(calls[1] and calls[1].unit))

  Z.targetName = nil
  calls = {}
  check(Z.ns.rp.say(untargetedLine, "SAY", false, sitThanks) == nil, "untargeted Thanks succeeds")
  run(1)
  check(#calls == 1 and calls[1].token == "THANK" and calls[1].unit == "none",
    "untargeted Thanks calls DoEmote(THANK, 'none'), got: " .. tostring(calls[1] and calls[1].unit))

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
