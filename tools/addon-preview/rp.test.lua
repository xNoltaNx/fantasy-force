-- RP lines (RpLines.lua, RpChat.lua) on a pretend troll mage (run by kos.test.ts): the lines themselves, the shuffle
-- bag, /rp, the bar and its picker, editing and restore, and lines going out exactly as written, accent or not.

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

-- ------------------------------------------------------------ the lines --
do
  local set = R.builtin("troll")
  check(#set >= 12 and #set <= 14, "12 to 14 troll situations, not " .. #set)
  local keys, labels = {}, {}
  for _, s in ipairs(set) do
    check(not keys[s.key], "one situation per command: " .. s.key)
    keys[s.key] = true
    check(not R.RESERVED[s.key] and s.key:match("^%l+$"), "a plain one-word command: " .. s.key)
    check(s.label:match("^[%a ]+$"), "a label in plain words: " .. s.label)
    check(#s.lines >= 8, s.label .. " has about 10 lines, not " .. #s.lines)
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
  check(not R.SETS.troll[1][3][1].kind, "the built-in set stays as written (builtin hands out copies)")
end

-- ------------------------------------------------------------ the icons --
-- Every situation shows the game's picture for it: the built-in ones each their own, from the picker's choices.
do
  local set = R.builtin("troll")
  local seen = {}
  for _, s in ipairs(set) do
    local icon = R.iconOf(s)
    check(type(icon) == "string" and icon:find("^Interface\\Icons\\"), s.label .. " has a game icon: " .. tostring(icon))
    check(not seen[icon], s.label .. " shares its icon with " .. tostring(seen[icon]))
    seen[icon] = s.label
    check(R.choice(icon), s.label .. "'s icon is one of the picker's choices")
  end
  local by = {}
  for _, s in ipairs(set) do by[s.key] = R.iconOf(s) end
  check(by.water == "Interface\\Icons\\INV_Drink_18", "Water: Conjured Crystal Water")
  check(by.portal == "Interface\\Icons\\Spell_Arcane_PortalOrgrimmar", "Portal: a portal spell")
  check(by.intellect == "Interface\\Icons\\Spell_Holy_MagicalSentry", "Intellect: Arcane Intellect")
  check(#R.ICON_CHOICES >= 24 and #R.ICON_CHOICES <= 40, "a short grid of choices: " .. #R.ICON_CHOICES)
  for _, c in ipairs(R.ICON_CHOICES) do
    check(c[1]:match("^[%w_]+$") and type(c[2]) == "string" and c[2] ~= "", "a choice is a file name and a plain name: " .. tostring(c[1]))
  end

  -- a set saved before situations had icons keeps the built-in pictures
  local old = { key = "water", label = "Water", lines = {} }
  check(R.iconOf(old) == "Interface\\Icons\\INV_Drink_18", "a saved copy without icons shows the built-in ones")

  -- a new situation gets a picture no other situation has; any can be changed to another choice
  local db = {}
  local fish = R.addSituation(db, "troll", "Fishing")
  local icon = R.iconOf(fish)
  for _, s in ipairs(R.situations(db, "troll")) do
    check(s == fish or R.iconOf(s) ~= icon, "a new situation's icon is its own, not " .. s.label .. "'s")
  end
  check(R.choice(icon), "and one of the choices")
  local drum = "Interface\\Icons\\INV_Misc_Drum_01"
  check(R.choice(drum), "drums are a choice")
  check(R.setIcon(db, "troll", "fishing", drum) and R.iconOf(R.find(R.situations(db, "troll"), "fishing")) == drum, "the icon changes")
  local ok, why = R.setIcon(db, "troll", "fishing", "Interface\\Icons\\Nope_Not_Real")
  check(not ok and why, "only the picker's choices: " .. tostring(why))
  check(R.setIcon(db, "troll", "water", drum), "a built-in situation's picture can change too")
  check(R.iconOf(R.builtin("troll")[5]) == "Interface\\Icons\\INV_Drink_18", "the built-in set is untouched")
  R.restore(db, "troll")
  check(R.iconOf(R.find(R.situations(db, "troll"), "water")) == "Interface\\Icons\\INV_Drink_18", "restore puts the built-in pictures back")
end

-- ----------------------------------------------------------- the voice --
do
  check(R.voiceOf("Troll", "Troll") == "troll", "a troll speaks troll")
  check(R.voiceOf("Orc", "Orc") == "orc" and R.voiceOf("Scourge", "Undead") == "undead", "other Horde races have a voice too")
  check(R.voiceOf("Human", "Human") == "off", "Alliance races have none, as /accent auto")
  check(#R.situations({}, "orc") == 0, "only troll ships lines")
end

-- ----------------------------------------------------- the shuffle bag --
do
  local db = {}
  local sit = select(1, R.find(R.situations(db, "troll"), "mage"))
  local n = #sit.lines
  local seen, last = {}, nil
  math.randomseed(7)
  for round = 1, 5 do
    local this = {}
    for _ = 1, n do
      local line = R.next(db, "troll", sit, math.random)
      check(line ~= last, "never the same line twice in a row (round " .. round .. ")")
      check(not this[line.text], "every line once before any repeats (round " .. round .. ")")
      this[line.text], last = true, line
      seen[line.text] = true
    end
  end
  local count = 0
  for _ in pairs(seen) do count = count + 1 end
  check(count == n, "every line comes up")

  -- a dice set on repeating: the first of a new round would be the last of the old one
  local db2 = {}
  local two = { key = "two", label = "Two", lines = { { kind = "say", text = "A" }, { kind = "say", text = "B" } } }
  local got = {}
  local rng = dice({ 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 })
  for i = 1, 6 do got[i] = R.next(db2, "troll", two, rng).text end
  for i = 2, 6 do check(got[i] ~= got[i - 1], "two lines alternate, whatever the dice: " .. table.concat(got, "")) end
  local one = { key = "one", label = "One", lines = { { kind = "say", text = "Only" } } }
  check(R.next(db2, "troll", one).text == "Only" and R.next(db2, "troll", one).text == "Only", "one line repeats, as it must")
  check(R.next(db2, "troll", { key = "none", label = "None", lines = {} }) == nil, "no lines, no line")
end

-- an edit mid-bag: a deleted line never comes, a new one joins
do
  local db = {}
  local list = R.own(db, "troll")
  local sit = list[1]
  R.next(db, "troll", sit, math.random) -- a bag in progress
  local gone = db.rpLines.bags.troll[sit.key].left[1]
  for i, l in ipairs(sit.lines) do if l.text == gone then R.removeLine(db, "troll", sit.key, i) break end end
  check(R.addLine(db, "troll", sit.key, { kind = "say", text = "A brand new line, mon." }), "a line added")
  local seen = {}
  for _ = 1, #sit.lines * 2 do
    local l = R.next(db, "troll", sit, math.random)
    check(l.text ~= gone, "a deleted line never comes from the bag")
    seen[l.text] = true
  end
  check(seen["A brand new line, mon."], "a new line joins when the bag refills")
end

-- ------------------------------------------------- finding and parsing --
do
  local list = R.situations({}, "troll")
  check(R.find(list, "mage").key == "mage" and R.find(list, "WATER").key == "water", "a situation by its command, any case")
  check(R.find(list, "Victory").key == "victory", "or by its label")
  check(R.find(list, "int").key == "intellect", "or the start of one command alone")
  check(R.find(list, "w") == nil, "never a guess between two (water, welcome)")
  check(R.find(list, "nope") == nil and R.find(list, "") == nil, "nothing for an unknown word")

  local p = R.parse("")
  check(p.verb == "toggle", "/rp alone shows or hides the bar")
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
  check(not R.edited(db, "troll"), "built-in until something changes")
  local before = #R.situations(db, "troll")[1].lines
  check(R.addLine(db, "troll", "mage", { kind = "emote", text = "  waggles both ears.  ", anim = "wave" }), "add a line")
  check(R.edited(db, "troll") and db.rpLines.sets.troll, "the set's own copy is saved")
  local mage = R.situations(db, "troll")[1]
  check(#mage.lines == before + 1, "it's there")
  local l = mage.lines[#mage.lines]
  check(l.text == "waggles both ears." and l.kind == "emote" and l.anim == "WAVE", "kept trimmed, its animation as the game names it")
  check(#R.builtin("troll")[1].lines == before and #R.SETS.troll[1][3] == before, "the built-in set is untouched")

  local function refused(line, why)
    local ok, err = R.addLine(db, "troll", "mage", line)
    check(not ok and err and err:find(why, 1, true), "refused (" .. why .. "): " .. tostring(err))
  end
  refused({ kind = "say", text = "   " }, "Type the line")
  refused({ kind = "say", text = string.rep("x", R.LIMIT + 1) }, "Too long")
  refused({ kind = "shout", text = "Hi" }, "Say or Emote")
  refused({ kind = "say", text = "Hi", anim = "moonwalk" }, "No animation")
  refused({ kind = "emote", text = "waggles both ears." }, "there already")

  check(R.setLine(db, "troll", "mage", #mage.lines, { kind = "say", text = "Ears be waggled, mon." }), "change a line")
  check(mage.lines[#mage.lines].text == "Ears be waggled, mon." and mage.lines[#mage.lines].anim == nil, "changed")
  check(R.setLine(db, "troll", "mage", #mage.lines, { kind = "say", text = "Ears be waggled, mon." }), "kept as it was")
  check(R.removeLine(db, "troll", "mage", #mage.lines) and #mage.lines == before, "delete a line")

  local s = R.addSituation(db, "troll", "Fishing trip")
  check(s and s.key == "fishing" and s.label == "Fishing trip" and #s.lines == 0, "a new situation, its command from its name")
  check(R.addSituation(db, "troll", "fishing!").key == "fishing2", "a command that's taken gets a number")
  check(R.addSituation(db, "troll", "Edit").key == "edit2", "never one of /rp's own words")
  check(not R.addSituation(db, "troll", "  "), "a situation needs a name")
  check(R.renameSituation(db, "troll", "fishing", "Gone fishin'") and R.find(R.situations(db, "troll"), "fishing").label == "Gone fishin'",
    "renamed, the command stays (macros keep working)")
  check(R.removeSituation(db, "troll", "fishing"), "deleted")
  for _, x in ipairs(R.situations(db, "troll")) do check(x.key ~= "fishing", "and gone") end

  check(R.restore(db, "troll") and not R.edited(db, "troll"), "restore: back to the built-in set")
  check(#R.situations(db, "troll") == #R.builtin("troll") and not R.find(R.situations(db, "troll"), "fishing2"), "with nothing of ours left")

  -- another voice can be written from nothing
  local orc = R.addSituation(db, "orc", "War cry")
  check(orc and R.addLine(db, "orc", orc.key, { kind = "say", text = "Lok'tar!" }) and #R.situations(db, "orc") == 1,
    "an orc writes their own")
end

-- ---------------------------------------------------- what goes out --
do
  local say, emote = { kind = "say", text = "Hey, mon." }, { kind = "emote", text = "grins." }
  local o = R.outgoing(say)
  check(o.chatType == "SAY" and o.text == "Hey, mon.", "said where you stand")
  o = R.outgoing(emote)
  check(o.chatType == "EMOTE" and o.text == "grins.", "an emote, as /e")
  o = R.outgoing(emote, "PARTY")
  check(o.chatType == "PARTY" and o.text == "*grins.*", "an emote to the group goes as *it*")
  o = R.outgoing(say, "RAID")
  check(o.chatType == "RAID" and o.text == "Hey, mon.", "a spoken line to the raid as written")
  check(R.reads(emote, "Zuljin Ashtusk") == "Zuljin Ashtusk grins." and R.reads(say, "Zuljin") == "Zuljin says: Hey, mon.",
    "how each reads in chat")
end

-- ================================================================ in game --

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function lineOf(c, key, text)
  local sit = R.find(R.situations(c.db(), "troll"), key)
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
  check(#out == 1, "one press, one line: " .. #out)
  local l = lineOf(Z, "mage", out[1].msg)
  check(l, "a mage line, exactly as written: " .. tostring(out[1].msg))
  check(out[1].chatType == (l.kind == "emote" and "EMOTE" or "SAY"), "said aloud, or emoted: " .. out[1].chatType)
  check(slash(Z, "/rplines mage") and #said(Z, n + 1) == 2, "/rplines too, in case another addon has /rp")
end

-- the nth line, the animation after it, and never through the accent
do
  run(1) -- the animations of the lines above play first
  local emotes = {}
  Z.env.DoEmote = function(token, unit) emotes[#emotes + 1] = token end
  local hello = R.find(R.situations(Z.db(), "troll"), "hello")
  local n = #Z.said
  slash(Z, "/rp hello 1")
  check(Z.said[n + 1].msg == hello.lines[1].text, "/rp hello 1 says the first hello line")
  check(hello.lines[1].anim == "WAVE" and #emotes == 0, "its wave waits a moment (the game slows emotes sent together)")
  run(1)
  check(emotes[1] == "WAVE" and #emotes == 1, "then the wave plays")

  -- the thickest accent on: a line of our own full of words it would change still goes as written
  Z.ns.AccentChat.setAccent("troll")
  Z.ns.AccentChat.setStrength("thick")
  local mine = "Thank you, friend, I am going with you to the bank. Hello!"
  check(Z.ns.AccentChat.convertOutgoing(mine, "SAY") ~= mine, "the accent would change it")
  R.addLine(Z.db(), "troll", "hello", { kind = "say", text = mine })
  local list = R.situations(Z.db(), "troll")
  local at = #R.find(list, "hello").lines
  slash(Z, "/rp hello " .. at)
  check(Z.said[#Z.said].msg == mine, "an RP line never goes through the accent: " .. Z.said[#Z.said].msg)
  R.restore(Z.db(), "troll")
  Z.ns.AccentChat.setAccent("off")

  -- in a fight it still goes: fight lines are for fights
  Z.combat = true
  n = #Z.said
  slash(Z, "/rp fight")
  check(#Z.said == n + 1, "a line in combat goes too")
  Z.combat = false
  run(1)
end

-- a press is never silently ignored
do
  local n, c = #Z.said, #Z.chat
  slash(Z, "/rp nope")
  check(#Z.said == n and printed(Z, "/rp list", c + 1), "an unknown situation says where to look")
  c = #Z.chat
  slash(Z, "/rp mage 99")
  check(#Z.said == n and printed(Z, "1 to 10", c + 1), "a line that isn't there says which are")
  c = #Z.chat
  local db = Z.db()
  local empty = R.addSituation(db, "troll", "Quiet")
  slash(Z, "/rp quiet")
  check(#Z.said == n and printed(Z, "no lines", c + 1), "a situation with no lines says so")
  R.restore(db, "troll")

  local H = mk("Brightly Human", { "Human", "Human" })
  slash(H, "/rp mage")
  check(#(H.said or {}) == 0 and printed(H, "your race", 1), "a race with no voice says so")
  local O = mk("Grok Orcson", { "Orc", "Orc" })
  slash(O, "/rp mage")
  check(#(O.said or {}) == 0 and printed(O, "/rp edit", 1), "an orc is told to write their own")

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
end

-- ---------------------------------------------------------------- the bar --
local function bar(c) return c.env.FantasyForceRpBar end
local function button(c, label)
  for _, b in ipairs(c.ns.rp.buttons or {}) do
    if b._shown and b.text._text == label then return b end
  end
  error("no " .. label .. " button", 2)
end
local function menu(c) return c.env.FantasyForceRpMenu end
local function menuRows(c)
  local out = {}
  for _, b in ipairs(menu(c).buttons) do
    if b._shown then out[#out + 1] = b end
  end
  return out
end

do
  run(1)
  check(not shown(bar(Z)), "no bar until it's asked for (the whole guild runs this addon)")
  slash(Z, "/rp")
  check(shown(bar(Z)) and Z.env.FantasyForceCharDB.rpBar == true, "/rp shows the bar, and it's remembered")
  local list = R.situations(Z.db(), "troll")
  local labels = {}
  for _, b in ipairs(Z.ns.rp.buttons) do if b._shown then labels[#labels + 1] = b.text._text end end
  local want = {}
  for _, s in ipairs(list) do want[#want + 1] = s.label end
  check(table.concat(labels, ",") == table.concat(want, ","), "a button per situation, in order: " .. table.concat(labels, ","))

  -- the header: icons with a tooltip, never words
  local edit = Z.ns.rp.editButton
  check(edit and shown(edit) and edit.icon and not (edit.text and edit.text._text), "the editor's button is an icon")
  edit._scripts.OnEnter(edit)
  check(Z.tooltip._shown and Z.tooltip._text ~= "", "with a tooltip")
  edit._scripts.OnLeave(edit)

  -- click: a random line of that situation; its tooltip says what each click does
  local water = button(Z, "Water")
  water._scripts.OnEnter(water)
  check(Z.tooltip._text == "Water" and table.concat(Z.tooltip._lines, " "):find("/rp water", 1, true),
    "a button's tooltip names its macro command")
  water._scripts.OnLeave(water)
  local n = #Z.said
  FakeGame.click(Z, water, "LeftButton")
  check(#Z.said == n + 1 and lineOf(Z, "water", Z.said[n + 1].msg), "a click says a water line")

  -- shift-click: to your group's chat
  Z.shift = true
  local c = #Z.chat
  FakeGame.click(Z, water, "LeftButton")
  check(#Z.said == n + 1 and printed(Z, "not in a group", c + 1), "alone, shift-click says it needs a group")
  Z.env.IsInGroup = function() return true end
  FakeGame.click(Z, water, "LeftButton")
  local last = Z.said[#Z.said]
  check(last.chatType == "PARTY" and lineOf(Z, "water", (last.msg:gsub("^%*(.*)%*$", "%1"))), "in a party, to party chat")
  Z.env.IsInRaid = function() return true end
  FakeGame.click(Z, water, "LeftButton")
  check(Z.said[#Z.said].chatType == "RAID", "in a raid, to raid chat")
  Z.shift, Z.env.IsInGroup, Z.env.IsInRaid = false, nil, nil

  -- right-click: the list, to pick one
  local portal = button(Z, "Portal")
  FakeGame.click(Z, portal, "RightButton")
  local sit = R.find(list, "portal")
  local rows = menuRows(Z)
  check(shown(menu(Z)) and #rows == #sit.lines, "right-click lists the situation's lines: " .. #rows)
  check(rows[3].text._text:find(sit.lines[3].text, 1, true), "each as it reads")
  n = #Z.said
  FakeGame.click(Z, rows[3])
  check(#Z.said == n + 1 and Z.said[n + 1].msg == sit.lines[3].text and not shown(menu(Z)), "picking one says it, and the list closes")
  FakeGame.click(Z, portal, "RightButton")
  FakeGame.click(Z, portal, "RightButton")
  check(not shown(menu(Z)), "a second right-click closes it")
  Z.combat = true
  FakeGame.click(Z, portal, "RightButton")
  check(shown(menu(Z)), "the list opens in a fight too")
  FakeGame.pressEscape(Z)
  Z.combat = false
  menu(Z):Hide()

  -- the tag menu shares the same menu part
  check(Z.ns.ff.ui.openMenu and Z.ns.ff.ui.menuFrame, "one menu part for the tag menu and the picker")

  slash(Z, "/rp")
  check(not shown(bar(Z)) and Z.env.FantasyForceCharDB.rpBar == false, "/rp again hides it")
  slash(Z, "/rp show")
  check(shown(bar(Z)), "/rp show shows it")

  -- after a reload it's back where it was
  local Z2 = mk("Zuljin Ashtusk", { "Troll", "Troll" }, { db = Z.db(), charDB = Z.env.FantasyForceCharDB })
  check(shown(bar(Z2)), "the bar is back after a reload")
  slash(Z2, "/rp hide")
  check(not shown(bar(Z2)), "/rp hide hides it")

  local H = mk("Another Human", { "Human", "Human" })
  slash(H, "/rp")
  check(not shown(bar(H)) and printed(H, "your race", 1), "no bar for a race without a voice, and it says why")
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
  local function situation(key) return R.find(R.situations(E.db(), "troll"), key) end
  check(#lineRows() == #situation("mage").lines, "the first situation's lines are listed")

  FakeGame.click(E, sitRow("Water"))
  local p = rp.edit
  check(p.name._text == "Water" and p.command._text:find("/rp water", 1, true), "a situation's name and its command")
  check(#lineRows() == #situation("water").lines, "and its lines")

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
  check(E.db().rpLines.sets.troll, "kept in the saved file")
  check(#lineRows() == #water.lines, "and listed: " .. #lineRows() .. " rows for " .. #water.lines .. " lines, of " .. #rp.edit.lineRows)

  -- refused, with why
  FakeGame.click(E, p.newLine)
  p.text:SetText("   ")
  FakeGame.click(E, p.save)
  check(#situation("water").lines == count + 1 and p.status._text:find("Type the line", 1, true), "an empty line says why")
  p.text:SetText("Water!")
  p.anim:SetText("moonwalk")
  FakeGame.click(E, p.save)
  check(p.status._text:find("No animation", 1, true), "an unknown animation says why")

  -- change one
  FakeGame.click(E, lineRows()[1])
  check(p.text._text == situation("water").lines[1].text and p.kind.value == situation("water").lines[1].kind, "a click loads a line")
  p.text:SetText("Water! Cold water! Get ya water, mon!")
  FakeGame.click(E, p.save)
  check(situation("water").lines[1].text == "Water! Cold water! Get ya water, mon!", "Save changes it")

  -- delete one
  FakeGame.click(E, lineRows()[1])
  FakeGame.click(E, p.delete)
  check(#situation("water").lines == count and situation("water").lines[1].text ~= "Water! Cold water! Get ya water, mon!", "Delete removes it")

  -- a new situation, renamed; it gets a button on the bar
  local before = #R.situations(E.db(), "troll")
  FakeGame.click(E, p.newSit)
  check(#R.situations(E.db(), "troll") == before + 1, "New situation adds one")
  p.name:SetText("Fishing")
  p.name._scripts.OnEnterPressed(p.name)
  local fish = R.situations(E.db(), "troll")[before + 1]
  check(fish.label == "Fishing", "renamed: " .. fish.label)
  local onBar = false
  for _, b in ipairs(rp.buttons) do if b._shown and b.text._text == "Fishing" then onBar = true end end
  check(onBar, "the bar has its button")

  -- delete a situation: it asks first
  FakeGame.click(E, p.deleteSit)
  local ask = E.ns.ff.ui.confirmPopup
  check(shown(ask) and #R.situations(E.db(), "troll") == before + 1, "deleting a situation asks first")
  FakeGame.click(E, ask.ok)
  check(#R.situations(E.db(), "troll") == before, "Confirm deletes it")

  -- restore: it asks first, then the built-in set is back
  FakeGame.click(E, p.restore)
  check(shown(ask), "restore asks first")
  FakeGame.click(E, ask.ok)
  check(not R.edited(E.db(), "troll") and #situation("water").lines == count, "Confirm puts the built-in lines back")

  -- /rp restore asks too, and typed again confirms
  R.addLine(E.db(), "troll", "mage", { kind = "say", text = "Mine, mon." })
  slash(E, "/rp restore")
  check(R.edited(E.db(), "troll") and shown(ask), "/rp restore asks first")
  slash(E, "/rp restore")
  check(not R.edited(E.db(), "troll"), "typed again, it restores")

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
