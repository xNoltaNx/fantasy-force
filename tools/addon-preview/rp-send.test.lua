-- How an RP line goes out (RpLines.lua, RpChat.lua), on a pretend troll mage (run by kos.test.ts): a line is an action,
-- speech, or both (an emote ending in its quote). The game (12.0, Forever 1.60.1) takes one SendChatMessage a click or
-- key, outdoors and in, so every line is one message: Talk's a real /say or /yell bubble (its action in the DoEmote), a
-- spell's or an event's one /e, a group's or the guild's *act* said; an action alone is /e where you stand.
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
-- R.outgoing(line, chat, alt, how): { { text, chatType } }, never more than one (<= 255 bytes).
-- alt == true: 1 EMOTE (act only).
-- PARTY / RAID / GUILD / OFFICER / WHISPER: 1 message on that channel (*act* said / *act* / said).
-- SAY / YELL, how true (a spell's line) or "noclick" (from an event): 1 EMOTE (act "said" / act / says, "said").
-- SAY / YELL else (Talk, social RP): 1 SAY / YELL with the speech; 1 EMOTE with it all when only the act names someone.
do
  local both = { kind = "emote", text = "grins. \"Hey, mon.\"" }
  local actOnly = { kind = "emote", text = "grins." }
  local sayOnly = { kind = "say", text = "Hey, mon." }
  local function msgs(line, chat, alt, how)
    local raw = R.outgoing(line, chat, alt, how)
    check(#raw <= 1, "R.outgoing never more than one message (" .. tostring(chat) .. ", " .. tostring(how) .. "): " .. #raw)
    local out = {}
    for _, m in ipairs(raw) do out[#out + 1] = m.chatType .. ": " .. m.text end
    return table.concat(out, " / ")
  end
  check(msgs(both, "SAY") == "SAY: Hey, mon.", "SAY combo: one /say bubble: " .. msgs(both, "SAY"))
  check(msgs(both, "YELL") == "YELL: Hey, mon.", "YELL combo: one /yell bubble: " .. msgs(both, "YELL"))
  check(msgs(both, "WHISPER") == "WHISPER: *grins.* Hey, mon.", "WHISPER combo: 1 WHISPER message: " .. msgs(both, "WHISPER"))
  check(msgs(both, "CHANNEL") == "SAY: Hey, mon.", "fallback combo: one /say bubble: " .. msgs(both, "CHANNEL"))
  local actTarget = { kind = "emote", text = "nods to %t. \"All good, mon.\"" }
  check(msgs(actTarget, "SAY") == 'EMOTE: nods to %t. "All good, mon."', "the target named only in the act: one /e with it all: " .. msgs(actTarget, "SAY"))
  -- someone only the act names is never lost, whoever they are; named in the speech too, it's a bubble
  for _, token in ipairs({ "%t", "{titled}", "{title}", "{tguild}", "{mate}", "{mate2}", "{mates}", "{guest}", "{allies}" }) do
    local act = { kind = "emote", text = "nods to " .. token .. ". \"All good, mon.\"" }
    local also = { kind = "emote", text = "nods to " .. token .. ". \"All good, " .. token .. ".\"" }
    check(msgs(act, "SAY") == "EMOTE: " .. act.text and msgs(act, "YELL") == "EMOTE: " .. act.text, token .. " only in the act: one /e")
    check(msgs(also, "SAY") == "SAY: All good, " .. token .. ".", token .. " in the speech too: a bubble: " .. msgs(also, "SAY"))
  end
  check(msgs({ kind = "emote", text = "blesses %t. \"There you are, {titled}.\"" }, "SAY") == "SAY: There you are, {titled}.", "{titled} says %t's name: a bubble")
  check(msgs({ kind = "emote", text = "nods to {titled}. \"There you are, %t.\"" }, "SAY") == "SAY: There you are, %t.", "%t is {titled}'s name: a bubble")
  check(msgs({ kind = "emote", text = "salutes %t. \"Hail, {tguild}!\"" }, "SAY") == "EMOTE: salutes %t. \"Hail, {tguild}!\"", "a guild in the speech isn't the target's name")
  check(msgs({ kind = "emote", text = "salutes {mate}. \"Hail, {mate2}!\"" }, "SAY") == "EMOTE: salutes {mate}. \"Hail, {mate2}!\"", "one mate isn't another")
  -- a spell's line, or one from an event: one /e, whatever it is; to a group or the guild as any other
  for _, how in ipairs({ true, "noclick" }) do
    for _, chat in ipairs({ "SAY", "YELL", "CHANNEL" }) do
      check(msgs(both, chat, false, how) == 'EMOTE: grins. "Hey, mon."', tostring(how) .. " " .. chat .. " combo: one /e: " .. msgs(both, chat, false, how))
      check(msgs(sayOnly, chat, false, how) == 'EMOTE: says, "Hey, mon."', tostring(how) .. " " .. chat .. " speech alone: one /e")
      check(msgs(actOnly, chat, false, how) == "EMOTE: grins.", tostring(how) .. " " .. chat .. " action alone: one /e")
    end
    for _, chat in ipairs({ "PARTY", "RAID", "GUILD", "OFFICER", "WHISPER" }) do
      check(msgs(both, chat, false, how) == chat .. ": *grins.* Hey, mon.", tostring(how) .. " " .. chat .. " combo: one message there")
    end
    check(msgs(both, "SAY", true, how) == "EMOTE: grins.", tostring(how) .. " with Alt: the action alone")
  end
  check(#R.outgoing(sayOnly, "SAY", true) == 0, "Alt on speech alone: nothing of its own to send")
  check(msgs(both, "GUILD") == "GUILD: *grins.* Hey, mon.", "in guild chat, one message: " .. msgs(both, "GUILD"))
  check(msgs(both, "OFFICER") == "OFFICER: *grins.* Hey, mon.", "officer chat, one message: " .. msgs(both, "OFFICER"))
  check(msgs({ kind = "emote", text = "grins." }, "GUILD") == "GUILD: *grins.*", "an action alone, to the guild")
  check(msgs({ kind = "say", text = "Hey, mon." }, "OFFICER") == "OFFICER: Hey, mon.", "speech alone, to officers")
  check(msgs(both, "PARTY") == "PARTY: *grins.* Hey, mon.", "party combo: one PARTY message: " .. msgs(both, "PARTY"))
  check(msgs(both, "RAID") == "RAID: *grins.* Hey, mon.", "raid combo: one RAID message: " .. msgs(both, "RAID"))
  check(msgs(sayOnly, "PARTY") == "PARTY: Hey, mon.", "no action: the speech alone, to the party")
  check(msgs(actOnly, "PARTY") == "PARTY: *grins.*", "an action alone, to the party: *action*")
  check(msgs(actOnly, "RAID") == "RAID: *grins.*", "an action alone, to the raid: *action*")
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
    for _, how in ipairs({ false, true, "noclick" }) do
      local o = R.outgoing(huge, chat, false, how)
      check(#o == 1, "oversized combo emits 1 message in " .. chat .. ": " .. #o)
      check(#o[1].text <= 255, "oversized combo trimmed <= 255B in " .. chat .. ": " .. #o[1].text)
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
    check(table.concat(press(3), " / ") == "SAY: Both, mon.", "Say, the chat box on " .. t .. ": one /say bubble: "
      .. table.concat(press(3), " / "))
  end
  on("SAY")
  Z.ns.rp.setChatWay("group")
  check(table.concat(press(1), " / ") == "SAY: Just words.", "Group but in no group: /say")
  Z.env.IsInGroup = function() return true end
  check(table.concat(press(1), " / ") == "PARTY: Just words.", "Group in a group: to the party")
  check(table.concat(press(3), " / ") == "PARTY: *grins.* Both, mon.", "in a group, both: one PARTY message: "
    .. table.concat(press(3), " / "))
  check(table.concat(press(2), " / ") == "PARTY: *waves.*", "in a group, an action alone: *action* to the party")
  Z.alt = true
  check(table.concat(press(3), " / ") == "EMOTE: grins.", "in a group, Alt: the action alone")
  Z.alt = false
  Z.env.IsInRaid = function() return true end
  check(table.concat(press(3), " / ") == "RAID: *grins.* Both, mon.", "in a raid: one RAID message")
  Z.env.IsInRaid = nil
  Z.shift = true
  check(table.concat(press(3), " / ") == "SAY: Both, mon.", "Shift: one /say bubble")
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

-- ------------------------------------------- one message, and its DoEmote, on Forever 1.60.1 --
do
  local both = { kind = "emote", text = "grins. \"Hey, mon.\"", anim = "CHEER" }
  local actOnly = { kind = "emote", text = "grins." }
  local emotes = {}
  local prevDoEmote = Z.env.DoEmote
  Z.env.DoEmote = function(token, unit) emotes[#emotes + 1] = { token = token, unit = unit } end

  -- 1. Outdoors non-cast combo: one /say, and the DoEmote
  Z.inInstance, Z.instanceType = false, "none"
  local n = #(Z.said or {})
  emotes = {}
  check(Z.ns.rp.say(both, "SAY", false, { key = "hello", label = "Hello" }, false) == nil, "rp.say non-cast outdoors succeeds")
  run(1)
  check(table.concat(sent(Z, n), " / ") == "SAY: Hey, mon.",
    "rp.say non-cast outdoors emits one SAY bubble: " .. table.concat(sent(Z, n), " / "))
  check(#emotes == 1 and emotes[1].token == "CHEER", "Talk combo also plays DoEmote")

  -- 2. Conjure Water cast combo outdoors & inside instance: one /e, and its DoEmote unless the /e already says it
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
    check(#outW == 1 and outW[1] == "EMOTE: " .. wAct .. ' "' .. wSaid .. '"',
      "Conjure Water combo emits one EMOTE (inInstance=" .. tostring(inst) .. "): " .. table.concat(outW, " / "))
    if R.animOf(wCombo) and not R.animEchoes(wCombo) then
      check(#emotes == 1 and emotes[1].token == R.animOf(wCombo), "Conjure Water combo plays DoEmote")
    else
      check(#emotes == 0, "Conjure Water combo's /e says its act: no DoEmote beside it")
    end
  end

  -- 3. Pure action-only & pure speech-only still emit 1 message
  Z.inInstance, Z.instanceType = false, "none"
  n = #(Z.said or {})
  check(Z.ns.rp.say(actOnly, "SAY", false, nil, true) == nil, "rp.say action-only succeeds")
  check(table.concat(sent(Z, n), " / ") == "EMOTE: grins.", "action-only emits 1 EMOTE")

  -- 4. Stratholme Victory & Portal: Undercity in SAY and PARTY: one message each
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
    check(table.concat(sent(S, n), " / ") == "SAY: " .. vSaid,
      "Stratholme Victory /say emits one SAY bubble: " .. table.concat(sent(S, n), " / "))
    S.env.IsInGroup = function() return true end
    S.ns.rp.setChatWay("group")
    n = #(S.said or {})
    slash(S, "/rp victory " .. vicIdx)
    check(table.concat(sent(S, n), " / ") == "PARTY: *" .. vAct .. "* " .. vSaid,
      "Stratholme Victory PARTY emits one PARTY message: " .. table.concat(sent(S, n), " / "))
    n = #(S.said or {})
    check(S.ns.rp.say(ucLine, "SAY", false, ucSit, true) == nil, "Stratholme Portal: Undercity SAY succeeds")
    check(table.concat(sent(S, n), " / ") == "SAY: " .. uSaid,
      "Stratholme Portal: Undercity SAY emits one SAY bubble: " .. table.concat(sent(S, n), " / "))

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
              for _, how in ipairs({ false, true, "noclick" }) do
                local o = R.outgoing(l, ch, false, how)
                local where = v.key .. "/" .. fac .. "/" .. g.key .. " (" .. ch .. ", " .. tostring(how) .. ")"
                check(#o == 1, where .. ": #outgoing=" .. #o)
                local expanded = R.withTarget(o[1].text, "Zuljin Ashtusk")
                check(#expanded <= 255, where .. ": " .. #expanded .. "B > 255B: " .. expanded)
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


-- ------------------------------------------- Portals & Summon as /say chat bubbles (RC26) --
do
  -- 1. SAY_CAST_SITS map
  local wantSay = { "portal", "orgrimmar", "undercity", "thunderbluff", "stormwind", "ironforge", "darnassus", "summon" }
  for _, k in ipairs(wantSay) do
    check(Z.ns.rp.SAY_CAST_SITS and Z.ns.rp.SAY_CAST_SITS[k] == true,
      "rp.SAY_CAST_SITS must include " .. k)
  end

  -- 2. Horde Mage (explorer voice has mixed action-only + spoken lines in orgrimmar!):
  --    portals emit 1 SAY bubble + DoEmote, non-portals (water, intellect, tporgrimmar) stay EMOTE.
  local M = mk("PortalMage", { "Troll", "Troll" }, {
    class = "MAGE",
    faction = "Horde",
    charDB = { rpVoice = { voice = "explorer" }, rpRest = 0 },
    known = {
      ["Conjure Water"] = true, ["Arcane Intellect"] = true,
      ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
      ["Teleport: Orgrimmar"] = true,
    },
  })
  local mEmotes = {}
  local origMDoEmote = M.env.DoEmote
  M.env.DoEmote = function(tok, unit) mEmotes[#mEmotes + 1] = { tok = tok, unit = unit } end

  -- Repeated portal casts ALWAYS pick a spoken line and send SAY (never action-only EMOTE!)
  for _, pk in ipairs({ "orgrimmar", "undercity", "thunderbluff", "portal" }) do
    for i = 1, 12 do
      local n0 = #(M.said or {})
      mEmotes = {}
      local why = M.ns.rp.send(pk, nil, false, false, true)
      check(why == nil, "Mage portal cast " .. pk .. " #" .. i .. " succeeded: " .. tostring(why))
      check(#(M.said or {}) == n0 + 1, "Mage portal " .. pk .. " #" .. i .. " emits strictly 1 message")
      check(M.said[#M.said].chatType == "SAY",
        "Mage portal " .. pk .. " #" .. i .. " must send SAY bubble, got " .. tostring(M.said[#M.said].chatType) .. ": " .. tostring(M.said[#M.said].msg))
    end
  end

  -- Deferred cast-end DoEmote still fires after UNIT_SPELLCAST_SUCCEEDED on portal cast
  mEmotes = {}
  M.fire("UNIT_SPELLCAST_START", "player")
  check(M.ns.rp.send("orgrimmar", nil, false, false, true) == nil, "portal during cast start succeeds")
  run(1)
  check(#mEmotes == 0, "portal DoEmote waits while casting")
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player")
  check(#mEmotes == 1, "portal DoEmote fires on UNIT_SPELLCAST_SUCCEEDED, got " .. #mEmotes)

  -- Alt-click on portal still sends EMOTE action-only
  local nAlt = #(M.said or {})
  check(M.ns.rp.send("orgrimmar", nil, false, true, true) == nil, "Alt-click portal succeeds")
  check(#(M.said or {}) == nAlt + 1 and M.said[#M.said].chatType == "EMOTE",
    "Alt-click portal sends EMOTE action-only, got " .. tostring(M.said[#M.said].chatType))

  -- PARTY channel on portal keeps PARTY *act* said formatting
  M.group = { members = { { name = "Vexla", class = "WARRIOR" } }, raid = false }
  M.ns.rp.setChatWay("group")
  local nGrp = #(M.said or {})
  check(M.ns.rp.send("orgrimmar", nil, false, false, true) == nil, "Group portal succeeds")
  check(#(M.said or {}) == nGrp + 1 and M.said[#M.said].chatType == "PARTY",
    "Group portal sends to PARTY, got " .. tostring(M.said[#M.said].chatType))
  M.ns.rp.setChatWay("say")
  M.group = nil

  -- Combat silence kept for portal casts (cast == true)
  FakeGame.enterCombat(M)
  local nCmb = #(M.said or {})
  local whyCmb = M.ns.rp.send("orgrimmar", nil, false, false, true)
  check(whyCmb == nil and #(M.said or {}) == nCmb, "portal cast stays silent in combat")
  FakeGame.leaveCombat(M)

  -- Non-portal spells (water, intellect, tporgrimmar) keep going out as EMOTE!
  for _, sk in ipairs({ "water", "intellect", "tporgrimmar" }) do
    local n0 = #(M.said or {})
    local why = M.ns.rp.send(sk, nil, false, false, true)
    check(why == nil and #(M.said or {}) == n0 + 1, "non-portal spell " .. sk .. " sends 1 message")
    check(M.said[#M.said].chatType == "EMOTE",
      "non-portal spell " .. sk .. " must stay EMOTE, got " .. tostring(M.said[#M.said].chatType))
  end

  -- Custom portal pool with ONLY action-only emotes falls back cleanly to full pool
  local ownM = M.ns.RpLines.own(M.db(), M.ns.rp.who())
  local orgSit = M.ns.RpLines.find(ownM, "orgrimmar")
  orgSit.lines = { { kind = "emote", text = "opens a silent shimmer to Orgrimmar." } }
  M.ns.rp.changed()
  local nCust = #(M.said or {})
  check(M.ns.rp.send("orgrimmar", nil, false, false, true) == nil, "action-only custom portal pool falls back cleanly")
  check(#(M.said or {}) == nCust + 1 and M.said[#M.said].chatType == "EMOTE", "action-only fallback sends EMOTE")
  M.env.DoEmote = origMDoEmote

  -- 3. Alliance Mage portals (stormwind, ironforge, darnassus) -> SAY bubbles
  local AM = mk("AllyMage", { "Human", "Human" }, {
    class = "MAGE",
    faction = "Alliance",
    charDB = { rpVoice = { voice = "honorable" }, rpRest = 0 },
    known = { ["Portal: Stormwind"] = true, ["Portal: Ironforge"] = true, ["Portal: Darnassus"] = true },
  })
  for _, pk in ipairs({ "stormwind", "ironforge", "darnassus" }) do
    local n0 = #(AM.said or {})
    check(AM.ns.rp.send(pk, nil, false, false, true) == nil, "Alliance portal " .. pk .. " succeeds")
    check(#(AM.said or {}) == n0 + 1 and AM.said[#AM.said].chatType == "SAY",
      "Alliance portal " .. pk .. " sends SAY bubble, got " .. tostring(AM.said[#AM.said].chatType))
  end

  -- 4. Warlock Ritual of Summoning (summon) -> SAY bubble + DoEmote
  local WL = mk("SummonLock", { "Undead", "Scourge" }, {
    class = "WARLOCK",
    faction = "Horde",
    charDB = { rpVoice = { voice = "mystic" }, rpRest = 0 },
    known = { ["Ritual of Summoning"] = true },
  })
  WL.targetName, WL.targetIsPlayer, WL.targetHostile, WL.targetDead = "Vexla", true, false, false
  for i = 1, 8 do
    local n0 = #(WL.said or {})
    check(WL.ns.rp.send("summon", nil, false, false, true) == nil, "Warlock summon #" .. i .. " succeeds")
    check(#(WL.said or {}) == n0 + 1 and WL.said[#WL.said].chatType == "SAY",
      "Warlock summon #" .. i .. " sends SAY bubble, got " .. tostring(WL.said[#WL.said].chatType) .. ": " .. tostring(WL.said[#WL.said].msg))
  end

  -- 5. RC31 regression: Spiritual Mage Portal: Thunder Bluff prefers pure "say" announcements (never stripped
  -- emote fragments like "Walk gently there." without their action prefix).
  local SP = mk("SpiritMage", { "Troll", "Troll" }, {
    class = "MAGE",
    faction = "Horde",
    charDB = { rpVoice = { voice = "spiritual" }, rpRest = 0 },
    known = { ["Portal: Thunder Bluff"] = true },
  })
  for i = 1, 20 do
    local n0 = #(SP.said or {})
    check(SP.ns.rp.send("thunderbluff", nil, false, false, true) == nil, "Spiritual Thunder Bluff #" .. i .. " succeeds")
    local msg = tostring(SP.said[#SP.said] and SP.said[#SP.said].msg or "")
    check(#(SP.said or {}) == n0 + 1 and SP.said[#SP.said].chatType == "SAY",
      "Spiritual Thunder Bluff #" .. i .. " sends SAY")
    check(not msg:lower():find("walk gently", 1, true),
      "Spiritual Thunder Bluff #" .. i .. " never emits stripped emote fragment: " .. msg)
  end
end
