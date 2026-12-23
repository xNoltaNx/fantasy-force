-- RP lines (RpLines.lua, RpChat.lua) on a pretend troll mage (run by kos.test.ts): the lines themselves, the shuffle
-- bag, /rp, the pictures, editing and restore, and lines going out exactly as written, accent or not. The floating
-- icon, its wheel and the picker are in rp-wheel.test.lua.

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

-- (each character has kept the default voice, so the wheel opens: rp-wizard.test.lua and rp-welcome.test.lua test no voice)
local function mk(name, race, extra)
  local opts = { name = name, class = "MAGE", race = race, faction = "Horde", sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } },
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function said(c, from)
  local out = {}
  for i = from or 1, #(c.said or {}) do out[#out + 1] = c.said[i] end
  return out
end

local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end

local function shown(f) return f and f._shown and true or false end

-- a dice that gives what it's told, in turn (1 when it runs out): math.random's shape
local function dice(list)
  local i = 0
  return function(n)
    i = i + 1
    local v = list[i] or 1
    if v > n then v = n end
    return v
  end
end

local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" })
local R = Z.ns.RpLines
check(R, "RpLines.lua loads")
-- the set a troll mage speaks before picking a voice: Jovial, light
local W = R.who({ voice = "jovial", race = "troll", class = "MAGE" })

-- ------------------------------------------------------------ the lines --
do
  local set = R.builtin(W)
  -- on the wheel as it comes (the extras, Dampen and Amplify Magic, off till ticked: their lines are checked below too;
  -- You're welcome, Sorry, Laugh, Yes, No, Hearthstone and Professions included)
  local onWheel = R.onWheel(set, nil)
  check(#onWheel >= 12 and #onWheel <= 40, "12 to 40 troll situations, not " .. #onWheel)
  local keys, labels = {}, {}
  for _, s in ipairs(set) do
    check(not keys[s.key], "one situation per command: " .. s.key)
    keys[s.key] = true
    check(not R.RESERVED[s.key] and s.key:match("^%l+$"), "a plain one-word command: " .. s.key)
    check(s.label:match("^[%a '&]+$"), "a label in plain words: " .. s.label)
    -- a ring's own (its spells speak too) at least 6, as the class lines' spec gives every class's rings
    check(#s.lines >= (s.flyout and 6 or 8), s.label .. " has about 10 lines, not " .. #s.lines)
    local kinds, texts = {}, {}
    for _, l in ipairs(s.lines) do
      kinds[l.kind] = (kinds[l.kind] or 0) + 1
      check(not texts[l.text], "no line twice in " .. s.label .. ": " .. l.text)
      texts[l.text] = true
      check(#l.text <= R.LIMIT, "fits chat: " .. l.text)
      check(R.problem(l) == nil, "a line the editor would keep: " .. l.text .. " (" .. tostring(R.problem(l)) .. ")")
      check(not l.text:find("[\128-\255]"), "plain letters: " .. l.text)
      if l.kind == "emote" then
        check(l.text:match("^%l"), "an emote reads after the name, in the third person: " .. l.text)
        check(not (" " .. l.text .. " "):find("[%s%p][Hh]is[%s%p]") and not (" " .. l.text .. " "):find("[%s%p][Hh]er[%s%p]"),
          "an emote fits any character: " .. l.text)
      end
    end
    check((kinds.say or 0) > 0 and (kinds.emote or 0) > 0, s.label .. " mixes spoken lines and emotes")
  end
  check(keys.mage, "the Director's example first: offering a mage's services")
  check(set[1].key == "mage", "and it's the first button")
  local taunt = select(1, R.find(set, "taunt"))
  local emotes, anims = 0, 0
  for _, l in ipairs(taunt.lines) do
    if l.kind == "emote" then emotes = emotes + 1 end
    if l.anim then anims = anims + 1 end
  end
  check(emotes > #taunt.lines / 2 and anims == #taunt.lines,
    "taunts are mostly emotes, each with an animation the Alliance can read")
  check(R.builtin(W)[1] ~= set[1], "builtin hands out copies")
end

-- ------------------------------------------------------------ the icons --
-- Every situation shows the game's picture for it: the built-in ones each their own, from the picker's choices (those
-- on the wheel as it comes: the extras wear their spells' own, as other classes' spells do).
do
  local set = R.builtin(W)
  local seen = {}
  for _, s in ipairs(R.onWheel(set, nil)) do
    local icon = R.iconOf(s)
    local isCustom = type(icon) == "string" and icon:find("^Interface\\AddOns\\FantasyForce\\Media\\Rp") ~= nil
    check(type(icon) == "string" and (icon:find("^Interface\\Icons\\") or isCustom), s.label .. " has a game or addon icon: " .. tostring(icon))
    check(not seen[icon], s.label .. " shares its icon with " .. tostring(seen[icon]))
    seen[icon] = s.label
    check(isCustom or R.choice(icon), s.label .. "'s icon is one of the picker's choices or a custom Talk medallion")
  end
  local by = {}
  for _, s in ipairs(set) do by[s.key] = R.iconOf(s) end
  check(by.water == "Interface\\Icons\\INV_Drink_18", "Water: Conjured Crystal Water")
  check(by.portal == "Interface\\Icons\\Spell_Arcane_PortalOrgrimmar", "Portal: a portal spell")
  check(by.intellect == "Interface\\Icons\\Spell_Holy_MagicalSentry", "Intellect: Arcane Intellect")
  check(#R.ICON_CHOICES >= 24 and #R.ICON_CHOICES <= 44, "a short grid of choices: " .. #R.ICON_CHOICES)
  for _, c in ipairs(R.ICON_CHOICES) do
    check(c[1]:match("^[%w_]+$") and type(c[2]) == "string" and c[2] ~= "", "a choice is a file name and a plain name: " .. tostring(c[1]))
  end

  -- a set saved before situations had icons keeps the built-in pictures
  local old = { key = "water", label = "Water", lines = {} }
  check(R.iconOf(old) == "Interface\\Icons\\INV_Drink_18", "a saved copy without icons shows the built-in ones")

  -- a new situation gets a picture no other situation has; any can be changed to another choice
  local db = {}
  local fish = R.addSituation(db, W, "Fishing")
  local icon = R.iconOf(fish)
  for _, s in ipairs(R.situations(db, W)) do
    check(s == fish or R.iconOf(s) ~= icon, "a new situation's icon is its own, not " .. s.label .. "'s")
  end
  check(R.choice(icon), "and one of the choices")
  local drum = "Interface\\Icons\\INV_Misc_Drum_01"
  check(R.choice(drum), "drums are a choice")
  check(R.setIcon(db, W, "fishing", drum) and R.iconOf(R.find(R.situations(db, W), "fishing")) == drum, "the icon changes")
  local ok, why = R.setIcon(db, W, "fishing", "Interface\\Icons\\Nope_Not_Real")
  check(not ok and why, "only the picker's choices: " .. tostring(why))
  check(R.setIcon(db, W, "water", drum), "a built-in situation's picture can change too")
  check(R.iconOf(R.find(R.builtin(W), "water")) == "Interface\\Icons\\INV_Drink_18", "the built-in set is untouched")
  R.restore(db, W)
  check(R.iconOf(R.find(R.situations(db, W), "water")) == "Interface\\Icons\\INV_Drink_18", "restore puts the built-in pictures back")
end

-- ----------------------------------------------------------- the voice --
do
  local V = Z.ns.RpVoices
  check(V.raceOf("Troll", "Troll") == "troll", "a troll speaks troll")
  check(V.raceOf("Orc", "Orc") == "orc" and V.raceOf("Scourge", "Undead") == "undead", "other Horde races have their words too")
  check(V.raceOf("Goblin", "Goblin") == "plain", "any other race gets plain words")
  check(V.raceOf("Human", "Human") == "human" and V.raceOf("Dwarf", "Dwarf") == "dwarf", "R2 E-1: the Alliance races have their words")
  check(#R.situations({}, R.who({ race = "orc", class = "NOBODY" })) == #V.SITUATIONS + 2,
    "every race has lines: the shared seventeen, Hearthstone and Professions for a class with none of its own")
end

-- ----------------------------------------------------- the shuffle bag --
do
  local db = {}
  local sit = select(1, R.find(R.situations(db, W), "mage"))
  local n = #sit.lines
  -- the whole bag: with the weapon not known no line is left out for it (rp-context-smart.test.lua tests that part)
  local Smart = Z.ns.rpContextSmart
  local equipment = Smart.equipment
  Smart.equipment = function() return { kind = "unknown" } end
  local seen, last = {}, nil
  math.randomseed(7)
  for round = 1, 5 do
    local this = {}
    for _ = 1, n do
      local line = R.next(db, W, sit, math.random)
      check(line ~= last, "never the same line twice in a row (round " .. round .. ")")
      check(not this[line.text], "every line once before any repeats (round " .. round .. ")")
      this[line.text], last = true, line
      seen[line.text] = true
    end
  end
  local count = 0
  for _ in pairs(seen) do count = count + 1 end
  check(count == n, "every line comes up")
  Smart.equipment = equipment

  -- a dice set on repeating: the first of a new round would be the last of the old one
  local db2 = {}
  local two = { key = "two", label = "Two", lines = { { kind = "say", text = "A" }, { kind = "say", text = "B" } } }
  local got = {}
  local rng = dice({ 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 })
  for i = 1, 6 do got[i] = R.next(db2, W, two, rng).text end
  for i = 2, 6 do check(got[i] ~= got[i - 1], "two lines alternate, whatever the dice: " .. table.concat(got, "")) end
  local one = { key = "one", label = "One", lines = { { kind = "say", text = "Only" } } }
  check(R.next(db2, W, one).text == "Only" and R.next(db2, W, one).text == "Only", "one line repeats, as it must")
  check(R.next(db2, W, { key = "none", label = "None", lines = {} }) == nil, "no lines, no line")
end

-- an edit mid-bag: a deleted line never comes, a new one joins
do
  local db = {}
  local list = R.own(db, W)
  local sit = list[1]
  R.next(db, W, sit, math.random) -- a bag in progress
  local gone = db.rpLines.bags[R.setKey(W)][sit.key].left[1]
  for i, l in ipairs(sit.lines) do if l.text == gone then R.removeLine(db, W, sit.key, i) break end end
  check(R.addLine(db, W, sit.key, { kind = "say", text = "A brand new line, mon." }), "a line added")
  local seen = {}
  for _ = 1, #sit.lines * 2 do
    local l = R.next(db, W, sit, math.random)
    check(l.text ~= gone, "a deleted line never comes from the bag")
    seen[l.text] = true
  end
  check(seen["A brand new line, mon."], "a new line joins when the bag refills")
end

-- ------------------------------------------------- finding and parsing --
do
  local list = R.situations({}, W)
  check(R.find(list, "mage").key == "mage" and R.find(list, "WATER").key == "water", "a situation by its command, any case")
  check(R.find(list, "Victory").key == "victory", "or by its label")
  check(R.find(list, "int").key == "intellect", "or the start of one command alone")
  check(R.find(list, "w") == nil, "never a guess between two (water, welcome)")
  check(R.find(list, "nosuch") == nil and R.find(list, "") == nil, "nothing for an unknown word")

  local p = R.parse("")
  check(p.verb == "toggle", "/rp alone shows or hides the icon")
  p = R.parse("  Mage  ")
  check(p.verb == "send" and p.key == "mage" and p.n == nil, "/rp mage: a random mage line")
  p = R.parse("mage 3")
  check(p.verb == "send" and p.key == "mage" and p.n == 3, "/rp mage 3: the third")
  for _, w in ipairs({ "edit", "list", "help", "restore" }) do
    check(R.parse(w).verb == w, "/rp " .. w)
  end
end

-- ------------------------------------------------------------ editing --
do
  local db = {}
  check(not R.edited(db, W), "built-in until something changes")
  local before = #R.situations(db, W)[1].lines
  check(R.addLine(db, W, "mage", { kind = "emote", text = "  waggles both ears.  ", anim = "wave" }), "add a line")
  check(R.edited(db, W) and db.rpLines.sets[R.setKey(W)], "the set's own copy is saved")
  local mage = R.situations(db, W)[1]
  check(#mage.lines == before + 1, "it's there")
  local l = mage.lines[#mage.lines]
  check(l.text == "waggles both ears." and l.kind == "emote" and l.anim == "WAVE", "kept trimmed, its animation as the game names it")
  check(#R.builtin(W)[1].lines == before, "the built-in set is untouched")

  local function refused(line, why)
    local ok, err = R.addLine(db, W, "mage", line)
    check(not ok and err and err:find(why, 1, true), "refused (" .. why .. "): " .. tostring(err))
  end
  refused({ kind = "say", text = "   " }, "Type the line")
  refused({ kind = "say", text = string.rep("x", R.LIMIT + 1) }, "Too long")
  refused({ kind = "shout", text = "Hi" }, "Say or Emote")
  refused({ kind = "say", text = "Hi", anim = "moonwalk" }, "No animation")
  refused({ kind = "emote", text = "waggles both ears." }, "there already")

  check(R.setLine(db, W, "mage", #mage.lines, { kind = "say", text = "Ears be waggled, mon." }), "change a line")
  check(mage.lines[#mage.lines].text == "Ears be waggled, mon." and mage.lines[#mage.lines].anim == nil, "changed")
  check(R.setLine(db, W, "mage", #mage.lines, { kind = "say", text = "Ears be waggled, mon." }), "kept as it was")
  check(R.removeLine(db, W, "mage", #mage.lines) and #mage.lines == before, "delete a line")

  local s = R.addSituation(db, W, "Fishing trip")
  check(s and s.key == "fishing" and s.label == "Fishing trip" and #s.lines == 0, "a new situation, its command from its name")
  check(R.addSituation(db, W, "fishing!").key == "fishing2", "a command that's taken gets a number")
  check(R.addSituation(db, W, "Edit").key == "edit2", "never one of /rp's own words")
  check(not R.addSituation(db, W, "  "), "a situation needs a name")
  check(R.renameSituation(db, W, "fishing", "Gone fishin'") and R.find(R.situations(db, W), "fishing").label == "Gone fishin'",
    "renamed, the command stays (macros keep working)")
  check(R.removeSituation(db, W, "fishing"), "deleted")
  for _, x in ipairs(R.situations(db, W)) do check(x.key ~= "fishing", "and gone") end

  check(R.restore(db, W) and not R.edited(db, W), "restore: back to the built-in set")
  check(#R.situations(db, W) == #R.builtin(W) and not R.find(R.situations(db, W), "fishing2"), "with nothing of ours left")

  -- another voice can be written from nothing
  local OW = R.who({ race = "orc", class = "WARRIOR" })
  local orc = R.addSituation(db, OW, "War cry")
  check(orc and R.addLine(db, OW, orc.key, { kind = "say", text = "Lok'tar!" }) and #R.situations(db, OW) == #R.builtin(OW) + 1,
    "an orc warrior adds their own to their set")
end

-- ---------------------------------------------------- what goes out --
do
  local say, emote = { kind = "say", text = "Hey, mon." }, { kind = "emote", text = "grins." }
  local o = R.outgoing(say, "SAY")[1]
  check(o.chatType == "SAY" and o.text == "Hey, mon.", "said where you stand")
  o = R.outgoing(emote, "SAY")[1]
  check(o.chatType == "EMOTE" and o.text == "grins.", "an emote, as /e")
  o = R.outgoing(emote, "PARTY")[1]
  check(o.chatType == "PARTY" and o.text == "*grins.*" and #R.outgoing(emote, "PARTY") == 1, "an emote to the party goes as *it*")
  o = R.outgoing(emote, "GUILD")[1]
  check(o.chatType == "GUILD" and o.text == "*grins.*", "an emote to the guild goes as *it*")
  o = R.outgoing(say, "RAID")[1]
  check(o.chatType == "RAID" and o.text == "Hey, mon.", "a spoken line to the raid as written")
  check(R.reads(emote, "Zuljin Ashtusk") == "Zuljin Ashtusk grins." and R.reads(say, "Zuljin") == "Zuljin says: Hey, mon.",
    "how each reads in chat")
end

-- ================================================================ in game --

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
-- the line of a situation that went out as messages n+1 on: its messages (to chat, /say by default) are what was sent
local function sentLine(c, key, n, chat)
  local sit = R.find(c.ns.rp.list(), key)
  local got = {}
  for i = n + 1, #(c.said or {}) do got[#got + 1] = c.said[i].chatType .. ":" .. c.said[i].msg end
  for _, l in ipairs(sit and sit.lines or {}) do
    local want = {}
    for _, m in ipairs(R.outgoing(l, chat or "SAY")) do want[#want + 1] = m.chatType .. ":" .. m.text end
    if #want > 0 and table.concat(want, "|") == table.concat(got, "|") then return l end
  end
  return nil
end
local function lineOf(c, key, text)
  local sit = R.find(c.ns.rp.list(), key)
  for _, l in ipairs(sit.lines) do if l.text == text then return l end end
  return nil
end

-- ---------------------------------------------------------- /rp <situation> --
do
  check(Z.env.SLASH_FANTASYFORCERP1 == "/rp" and type(Z.env.SlashCmdList.FANTASYFORCERP) == "function", "/rp is ours")
  check(#FakeGame.tainted(Z) == 0, "registered without touching the game's own: " .. table.concat(FakeGame.tainted(Z), "; "))
  local n = #(Z.said or {})
  check(slash(Z, "/rp mage"), "/rp runs")
  local out = said(Z, n + 1)
  check(#out == 1, "one press, one line (its action and its speech): " .. #out)
  local l = sentLine(Z, "mage", n)
  check(l, "a mage line, exactly as written: " .. tostring(out[1].msg))
  check(out[1].chatType == (l.kind == "emote" and "EMOTE" or "SAY"), "said aloud, or emoted: " .. out[1].chatType)
  local m = #Z.said
  check(slash(Z, "/rplines mage") and sentLine(Z, "mage", m), "/rplines too, in case another addon has /rp")
end

-- the nth line, the animation after it, and never through the accent
do
  run(1) -- the animations of the lines above play first
  local emotes = {}
  Z.env.DoEmote = function(token, unit) emotes[#emotes + 1] = token end
  local hello = R.find(Z.ns.rp.list(), "hello")
  local n = #Z.said
  slash(Z, "/rp hello 1")
  check(sentLine(Z, "hello", n) == hello.lines[1], "/rp hello 1 says the first hello line")
  check(hello.lines[1].anim == "WAVE" and #emotes == 0, "its wave waits a moment (the game slows emotes sent together)")
  run(1)
  check(emotes[1] == "WAVE" and #emotes == 1, "then the wave plays")

  -- thickest RP voice strength on: a custom line full of words Troll accent would change still goes as written
  Z.ns.AccentChat.setStrength("thick")
  local mine = "Thank you, friend, I am going with you to the bank. Hello!"
  check(Z.ns.Accent.convert(mine, "troll", "thick", { seed = 1 }) ~= mine, "the race accent would change it")
  check(Z.ns.AccentChat.convertOutgoing(mine, "SAY") == mine, "retired manual chat accent leaves outgoing text untouched")
  R.addLine(Z.db(), Z.ns.rp.who(), "hello", { kind = "say", text = mine })
  local list = Z.ns.rp.list()
  local at = #R.find(list, "hello").lines
  slash(Z, "/rp hello " .. at)
  check(Z.said[#Z.said].msg == mine, "an RP line never goes through the accent: " .. Z.said[#Z.said].msg)
  R.restore(Z.db(), Z.ns.rp.who())
  Z.ns.AccentChat.setStrength("light")

  -- in a fight the game takes no chat from addons: one note, nothing sent
  Z.combat = true
  n = #Z.said
  slash(Z, "/rp fight")
  check(FakeGame.combatNoted(Z, n), "a line in combat: the one note")
  Z.combat = false
  run(1)
end

-- a press is never silently ignored
do
  local n, c = #Z.said, #Z.chat
  slash(Z, "/rp nosuch")
  check(#Z.said == n and printed(Z, "/rp list", c + 1), "an unknown situation says where to look")
  c = #Z.chat
  slash(Z, "/rp mage 99")
  check(#Z.said == n and printed(Z, "1 to 13", c + 1), "a line that isn't there says which are (10 voice lines, 3 troll)")
  c = #Z.chat
  local db = Z.db()
  local empty = R.addSituation(db, W, "Quiet")
  slash(Z, "/rp quiet")
  check(#Z.said == n and printed(Z, "no lines", c + 1), "a situation with no lines says so")
  R.restore(db, W)

  local H = mk("Brightly Human", { "Human", "Human" })
  slash(H, "/rp mage")
  check(#(H.said or {}) >= 1, "another race speaks in plain words")
  local O = mk("Grok Orcson", { "Orc", "Orc" })
  slash(O, "/rp mage")
  check(#(O.said or {}) >= 1, "an orc speaks in its own words")

  -- the game blocks the send: one line says so, and the accent line stays on
  local send = Z.env.C_ChatInfo.SendChatMessage
  Z.env.C_ChatInfo.SendChatMessage = function() Z.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "SendChatMessage()") end
  c = #Z.chat
  slash(Z, "/rp mage")
  Z.env.C_ChatInfo.SendChatMessage = send
  local lines = #Z.chat - c
  check(lines == 1 and printed(Z, "blocked", c + 1) and printed(Z, "SendChatMessage", c + 1),
    "one line on what the game blocked: " .. tostring(Z.chat[#Z.chat]))
  check(not Z.ns.AccentChat.hooks.blocked, "the accent line stays on")
  -- unrelated ADDON_ACTION_BLOCKED outside an accent-line send never disables the accent line
  Z.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "UNKNOWN()")
  check(not Z.ns.AccentChat.hooks.blocked, "unrelated UNKNOWN() block leaves the accent line on")
end

-- ------------------------------------------------------------- the editor --
do
  local E = mk("Vol Editor", { "Troll", "Troll" })
  local rp = E.ns.rp
  slash(E, "/rp show")
  slash(E, "/rp edit")
  local ed = E.env.FantasyForceRpEdit
  check(shown(ed), "/rp edit opens the editor")
  local function sitRow(label)
    for _, r in ipairs(rp.edit.sitRows) do if r._shown and r.text._text:find(label, 1, true) then return r end end
    error("no situation row " .. label, 2)
  end
  local function lineRows()
    local out = {}
    for _, r in ipairs(rp.edit.lineRows) do if r._shown then out[#out + 1] = r end end
    return out
  end
  local function situation(key) return R.find(E.ns.rp.list(), key) end
  check(#lineRows() == math.min(#situation("mage").lines, rp.ED_LINES), "the first situation's lines are listed (it scrolls past ED_LINES)")

  FakeGame.click(E, sitRow("Water"))
  local p = rp.edit
  check(p.name._text == "Water" and p.command._text:find("/rp water", 1, true), "a situation's name and its command")
  check(#lineRows() == math.min(#situation("water").lines, rp.ED_LINES), "and its lines")

  -- a new line
  local count = #situation("water").lines
  FakeGame.click(E, p.newLine)
  p.kind.set("emote")
  FakeGame.click(E, p.kind.buttons[2])
  p.text:SetText("rattles a sack of conjured muffins. \"Two silver, mon.\"")
  p.anim:SetText("laugh")
  FakeGame.click(E, p.save)
  local water = situation("water")
  check(#water.lines == count + 1, "Save adds it: " .. #water.lines)
  local added = water.lines[#water.lines]
  check(added.kind == "emote" and added.anim == "LAUGH" and added.text:find("^rattles"), "as typed")
  check(E.db().rpLines.sets[R.setKey(E.ns.rp.who())], "kept in the saved file")
  check(#lineRows() == math.min(#water.lines, rp.ED_LINES), "and listed: " .. #lineRows() .. " rows for " .. #water.lines .. " lines, of " .. #rp.edit.lineRows)

  -- refused, with why
  FakeGame.click(E, p.newLine)
  p.text:SetText("   ")
  FakeGame.click(E, p.save)
  check(#situation("water").lines == count + 1 and p.status._text:find("Type the line", 1, true), "an empty line says why")
  p.text:SetText("Water!")
  p.anim:SetText("moonwalk")
  FakeGame.click(E, p.save)
  check(p.status._text:find("No animation", 1, true), "an unknown animation says why")

  -- change one (from the top of the list: race lines make it longer than its rows)
  p.lineOffset = 0
  rp.drawEditor()
  FakeGame.click(E, lineRows()[1])
  check(p.text._text == situation("water").lines[1].text and p.kind.value == situation("water").lines[1].kind, "a click loads a line")
  p.text:SetText("Water! Cold water! Get ya water, mon!")
  FakeGame.click(E, p.save)
  check(situation("water").lines[1].text == "Water! Cold water! Get ya water, mon!", "Save changes it")

  -- delete one
  FakeGame.click(E, lineRows()[1])
  FakeGame.click(E, p.delete)
  check(#situation("water").lines == count and situation("water").lines[1].text ~= "Water! Cold water! Get ya water, mon!", "Delete removes it")

  -- a new situation, renamed; it gets a button on the wheel, named as renamed: in Talk (it only speaks,
  -- RpPieTalk.lua), or on the wheel itself with Talk in one bubble off
  local before = #E.ns.rp.list()
  FakeGame.click(E, p.newSit)
  check(#E.ns.rp.list() == before + 1, "New situation adds one")
  p.name:SetText("Fishing")
  p.name._scripts.OnEnterPressed(p.name)
  local fish = E.ns.rp.list()[before + 1]
  check(fish.label == "Fishing", "renamed: " .. fish.label)
  local wheel = E.ns.rpWheel
  wheel.open()
  local inTalk = false
  for _, b in ipairs(wheel.slices) do
    for _, s in ipairs(b.sit and b.sit.talk and b.sit.items or {}) do if s.label == "Fishing" then inTalk = true end end
  end
  check(inTalk, "Talk holds it")
  wheel.close(true)
  E.ns.rpPieTalk.set(false)
  wheel.open()
  local onWheel = false
  for _, b in ipairs(wheel.slices) do if b.sit and b.label._text == "Fishing" then onWheel = true end end
  check(onWheel, "Talk off: the wheel has its button")
  wheel.close(true)
  E.ns.rpPieTalk.set(true)

  -- its picture: an icon beside its name; a click opens a short grid of the game's icons to pick from
  local pic = p.picture
  check(pic and shown(pic) and pic.icon._texture == R.iconOf(fish), "the situation's picture is in the editor")
  check(not (pic.text and pic.text._text and pic.text._text ~= ""), "as an icon, no word on it")
  FakeGame.click(E, pic)
  local grid = E.env.FantasyForceRpPictures
  check(shown(grid), "a click opens the pictures")
  local cells = {}
  for _, c in ipairs(grid.cells) do if c._shown then cells[#cells + 1] = c end end
  check(#cells == #R.ICON_CHOICES, "one per choice: " .. #cells)
  local drum
  for i, c in ipairs(cells) do
    check(c.icon._texture == R.ICON_DIR .. R.ICON_CHOICES[i][1], "each shows its picture")
    if R.ICON_CHOICES[i][2] == "Drum" then drum = c end
  end
  check(cells[1]._scripts.OnEnter, "each has a tooltip")
  cells[1]._scripts.OnEnter(cells[1])
  check(E.tooltip._text == R.ICON_CHOICES[1][2], "naming it plainly: " .. tostring(E.tooltip._text))
  cells[1]._scripts.OnLeave(cells[1])
  local mine
  for _, c in ipairs(cells) do if c.picked then mine = c end end
  check(mine and mine.icon._texture == R.iconOf(fish), "the situation's own is marked")
  FakeGame.click(E, drum)
  fish = R.find(E.ns.rp.list(), "fishing")
  check(R.iconOf(fish) == "Interface\\Icons\\INV_Misc_Drum_01", "picking one sets it: " .. R.iconOf(fish))
  check(not shown(grid) and pic.icon._texture == R.iconOf(fish), "the pictures close, the editor shows it")
  wheel.open()
  for _, b in ipairs(wheel.slices) do
    if b.sit and b.sit.key == "fishing" then check(b.icon._texture == R.iconOf(fish), "and so does the wheel") end
  end
  wheel.close(true)
  FakeGame.click(E, pic)
  FakeGame.pressEscape(E)
  check(not shown(grid), "Escape closes the pictures")

  -- delete a situation: it asks first
  FakeGame.click(E, p.deleteSit)
  local ask = E.ns.ff.ui.confirmPopup
  check(shown(ask) and #E.ns.rp.list() == before + 1, "deleting a situation asks first")
  FakeGame.click(E, ask.ok)
  check(#E.ns.rp.list() == before, "Confirm deletes it")

  -- restore: it asks first, then the built-in set is back
  FakeGame.click(E, p.restore)
  check(shown(ask), "restore asks first")
  FakeGame.click(E, ask.ok)
  check(not R.edited(E.db(), E.ns.rp.who()) and #situation("water").lines == count, "Confirm puts the built-in lines back")

  -- /rp restore asks too, and typed again confirms
  R.addLine(E.db(), E.ns.rp.who(), "mage", { kind = "say", text = "Mine, mon." })
  slash(E, "/rp restore")
  check(R.edited(E.db(), E.ns.rp.who()) and shown(ask), "/rp restore asks first")
  slash(E, "/rp restore")
  check(not R.edited(E.db(), E.ns.rp.who()), "typed again, it restores")

  -- /rp help and /rp list
  local c = #E.chat
  slash(E, "/rp help")
  check(printed(E, "/rp edit", c + 1) and printed(E, "/rp restore", c + 1), "/rp help lists /rp's commands")
  c = #E.chat
  slash(E, "/rp list")
  check(printed(E, "mage, hello", c + 1), "/rp list names the situations' commands")

  -- the header's buttons are icons (the X), never words
  check(not p.frame.CloseButton or not (p.frame.CloseButton.text and p.frame.CloseButton.text._text), "the editor's header has the X alone")
  check(#FakeGame.tainted(E) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(E), "; "))
end
