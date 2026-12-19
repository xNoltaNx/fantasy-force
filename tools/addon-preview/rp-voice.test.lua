-- Voices (RpVoices.lua, RpVoiceLines.lua) and the voice wizard (RpWizard.lua) on pretend characters (run by
-- kos.test.ts): the race words a voice's lines are filled with, the accent run once when a line is made, the wizard's
-- steps and scoring, the mage-only situations, and each character's voice kept for that character.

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

local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" })
local V, R, A = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.Accent
check(V, "RpVoices.lua loads")

-- ------------------------------------------------------------ race words --
-- A voice's lines are written once, in plain words with {tokens}; each race fills them with its own.
do
  local line = "May {spirits} watch over {home}, {pal}."
  check(V.fill(line, "troll") == "May the loa watch over the Echo Isles, mon.", V.fill(line, "troll"))
  check(V.fill(line, "orc") == "May the ancestors watch over Orgrimmar, friend.", V.fill(line, "orc"))
  check(V.fill(line, "tauren") == "May the Earth Mother watch over Thunder Bluff, friend.", V.fill(line, "tauren"))
  check(V.fill(line, "undead") == "May the shadows watch over the Undercity, friend.", V.fill(line, "undead"))
  check(V.fill(line, "skyborne") == "May the winds watch over Zephras Isle, friend.", V.fill(line, "skyborne"))
  check(V.fill(line, "plain") == "May the spirits watch over my homeland, friend.", "another race gets plain words: " .. V.fill(line, "plain"))
  -- a capital token at the start of a sentence: its word starts with a capital
  check(V.fill("{Farewell}, {pal}!", "orc") == "Strength and honor, friend!", V.fill("{Farewell}, {pal}!", "orc"))
  check(V.fill("{Spirits} saw it.", "troll") == "The loa saw it.", "capitalised")
  -- a plain race's own word is its name
  check(V.fill("this {race} mage", "plain", "Night Elf") == "this night elf mage", V.fill("this {race} mage", "plain", "Night Elf"))
  check(V.fill("this {race} mage", "undead") == "this Forsaken mage", "the Forsaken by their name")
  -- every race has every word
  for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
    for _, token in ipairs(V.TOKENS) do
      local w = V.fill("{" .. token .. "}", race, "Human")
      check(w ~= "" and not w:find("[{}]"), race .. " has a word for {" .. token .. "}: " .. w)
    end
  end
  check(#V.TOKENS >= 6, "spirits, home, people, war cry, farewell and the like: " .. #V.TOKENS)
  -- the race a character is, as Accent.lua names it, else plain
  check(V.raceOf("Troll", "Troll") == "troll" and V.raceOf("Scourge", "Undead") == "undead", "a Horde race is its accent's")
  check(V.raceOf("Human", "Human") == "plain", "another race is plain")
end

-- ------------------------------------------------------- making a line --
-- Filled, then through the race's accent once, at the character's strength; no closing line tacked on.
do
  local line = "I am going with you to {home}, {pal}."
  check(V.make(line, "troll", "light") == "I be going with ya to da Echo Isles, mon.", V.make(line, "troll", "light"))
  check(V.make(line, "troll", "thick") == "I be goin' wit ya to da Echo Isles, mon.", V.make(line, "troll", "thick"))
  check(V.make(line, "tauren", "thick") == "I am going with you to Thunder Bluff, kindred.", V.make(line, "tauren", "thick"))
  check(V.make(line, "plain", "thick", "Human") == "I am going with you to my homeland, friend.", "plain words, no accent")
  -- never a closing line: "Ya mon!" after an emote's quote would read wrong
  for seed = 1, 30 do
    local l = "grins. \"Line " .. string.rep("a", seed) .. ", {pal}.\""
    check(V.make(l, "troll", "thick"):sub(-1) == "\"", "no closing line on " .. V.make(l, "troll", "thick"))
  end
end

-- ------------------------------------------------------- a voice's set --
-- The shared situations, and the class's own (RpClasses.lua): first ones at the top, the rest after Thanks, each with
-- its picture, its action or fly-out; a shared line marked for a class only for that class.
do
  local C = Z.ns.RpClasses
  V.LINES.testy = {
    hello = { { "say", "Hello from {home}!", "WAVE" }, { "emote", "nods.", nil, "tester" }, { "emote", "waves." } },
    thanks = { { "say", "Thanks!" } },
    taunt = { { "emote", "laughs.", "LAUGH" } },
  }
  C.CLASSES.TESTER = {
    { key = "trick", label = "Trick", icon = "Spell_Fire_Fire", first = true },
    { key = "brew", label = "Brew", icon = "INV_Drink_04", action = { spell = "Brew Tea" } },
    { key = "hop", label = "Hop", icon = "INV_Misc_Map_01", flyout = {
      { key = "near", label = "Near", spell = "Hop: Near", icon = "INV_Misc_Map_01", on = "friend" },
      { key = "far", label = "Far", spell = { "Hop: Farther", "Hop: Far" }, icon = "INV_Misc_Book_09" } } },
    { key = "poke", label = "Poke", icon = "Ability_Warrior_Charge", action = { spell = "Poke", on = "enemy" } },
  }
  C.LINES.TESTER = {
    trick = { testy = { { "say", "Watch this, {pal}." } } },
    brew = { testy = { { "emote", "pours. \"Tea?\"" } } },
    hop = { jovial = { { "say", "Off we hop!" } } }, -- a voice without its own speaks Jovial's
    near = { testy = { { "say", "Next door!" } } },
    far = { testy = { { "say", "To {home}!" } } },
    poke = { testy = { { "emote", "pokes %t." } } },
  }
  local function keys(set)
    local out = {}
    for _, s in ipairs(set) do out[#out + 1] = s.key end
    return table.concat(out, ",")
  end
  local mine = V.build({ voice = "testy", race = "troll", strength = "light", class = "TESTER" })
  -- (the shared situations testy has no lines for are Jovial's: a voice never has an empty one)
  check(keys(mine) == "trick,hello,bye,thanks,yw,sorry,laugh,yes,no,brew,hop,poke,group,fight,victory,grats,death,welcome,recruit,taunt",
    "the class's first at the top, its others after Sorry: " .. keys(mine))
  local function sit(k) for _, s in ipairs(mine) do if s.key == k then return s end end end
  check(mine[2].label == "Hello" and mine[2].icon == R.ICONS.hello, "each with its label and picture")
  check(mine[2].lines[1].text == "Hello from da Echo Isles!" and mine[2].lines[1].anim == "WAVE" and mine[2].lines[1].kind == "say",
    "its lines made for the race: " .. mine[2].lines[1].text)
  check(#mine[2].lines == 3, "a line marked for the class is there for it")
  check(mine[1].icon == "Spell_Fire_Fire" and mine[1].lines[1].text == "Watch dis, mon.", "a class situation, made: " .. mine[1].lines[1].text)
  check(sit("brew").action and sit("brew").action.spell == "Brew Tea", "its action")
  check(sit("hop").lines[1].text == "Off we hop!", "a voice without its own lines speaks Jovial's")
  local fly = sit("hop").flyout
  check(fly and #fly == 2 and fly[1].spell == "Hop: Near" and fly[2].lines[1].text == "To da Echo Isles!", "a fly-out, each button with its spell and lines")
  check(fly[1].on == "friend" and fly[2].on == nil, "a fly-out button cast on a friend keeps its on")
  check(type(fly[2].spell) == "table" and fly[2].spell[1] == "Hop: Farther" and fly[2].spell[2] == "Hop: Far",
    "a spell named by rank: the list, highest first")
  check(fly[2].spell ~= C.CLASSES.TESTER[3].flyout[2].spell, "the list copied, not shared")
  check(sit("poke").action.on == "enemy", "an action cast on your hostile target")
  -- a class situation's own picture, any Interface\Icons name, though not one of the choices for your own
  check(not R.choice("Ability_Warrior_Charge"), "(not one of the choices)")
  check(R.iconOf(sit("poke")) == R.ICON_DIR .. "Ability_Warrior_Charge", "a class situation shows its own picture: " .. R.iconOf(sit("poke")))
  check(R.iconOf({ key = "x", icon = "..\\..\\Something" }) == R.ICON_DIR .. R.ICON_NONE, "never a path out of the icons")
  check(not mine[2].lines[1].mage, "a made line is plain: kind, text, anim")
  local other = V.build({ voice = "testy", race = "troll", strength = "light", class = "NOBODY" })
  check(keys(other) == "hello,bye,thanks,yw,sorry,laugh,yes,no,group,fight,victory,grats,death,welcome,recruit,taunt", "another class: only the shared ones: " .. keys(other))
  check(#other[1].lines == 2 and other[1].lines[2].text == "waves.", "and no line marked for another class")
  local fresh = V.build({ voice = "testy", race = "troll", strength = "light", class = "TESTER" })
  check(fresh[1] ~= mine[1] and fresh[1].lines ~= mine[1].lines, "a fresh copy each time (callers may change it)")
  V.LINES.testy, C.CLASSES.TESTER, C.LINES.TESTER = nil, nil, nil
end

-- the mage's set: Mage first, Water, Portal (its three cities) and Intellect after Sorry
do
  local mage = V.build({ voice = "grim", race = "orc", strength = "thick", class = "MAGE" })
  local function at(key) for i, s in ipairs(mage) do if s.key == key then return i, s end end end
  check(at("mage") == 1 and at("thanks") == 4 and at("yw") == 5 and at("sorry") == 6 and at("laugh") == 7 and at("yes") == 8 and at("no") == 9 and at("water") == 10 and at("portal") == 11 and at("intellect") == 12 and #mage == 20,
    "a mage's seventeen")
  local _, portal = at("portal")
  check(#portal.flyout == 3 and portal.flyout[2].spell == "Portal: Undercity" and #portal.flyout[3].lines >= 5, "Portal flies out three cities")
  check(select(2, at("water")).action.spell == "Conjure Water", "Water casts Conjure Water")
  check(select(2, at("intellect")).action.on == "friend", "Intellect on a friend, else yourself")
  check(#V.build({ voice = "grim", race = "orc", strength = "thick", class = "NOBODY" }) == 16, "a class with no set of its own has the shared sixteen")
end

-- race flair (RpRaceLines.lua): a race's lines join the situation's own, for that race and voice only, made in its words
do
  local RL = Z.ns.RpRaceLines
  check(RL and RL.RACE_LINES and RL.RACE_LINES.SHARED, "RpRaceLines.lua loads, with its shared table")
  local C = Z.ns.RpClasses
  C.CLASSES.TESTER = { { key = "hop", label = "Hop", icon = "INV_Misc_Map_01", flyout = {
    { key = "near", label = "Near", spell = "Hop: Near", icon = "INV_Misc_Map_01" },
    { key = "far", label = "Far", spell = "Hop: Far", icon = "INV_Misc_Book_09" } } } }
  C.LINES.TESTER = { hop = { grim = { { "say", "Hop." } } }, near = { grim = { { "say", "Near." } } }, far = { grim = { { "say", "Far." } } } }
  local realHello = RL.RACE_LINES.SHARED.hello -- the shipped lines, put back after
  RL.RACE_LINES.SHARED.hello = {
    Troll = { grim = { { "say", "Da loa see you, {pal}.", "BOW" }, { "emote", "touches a tusk. \"{Spirits} keep you.\"" } } },
    Skyborne = { grim = { { "say", "Wind at your back." } } },
    Human = { grim = { { "say", "Light keep you, {pal}." } } },
  }
  RL.RACE_LINES.TESTER = { near = { Scourge = { grim = { { "say", "Near the graves." } } } } }
  local function lines(set, key)
    for _, s in ipairs(set) do
      if s.key == key then return s.lines end
      for _, f in ipairs(s.flyout or {}) do if f.key == key then return f.lines end end
    end
    return {}
  end
  local function has(list, text) for _, l in ipairs(list) do if l.text == text then return l end end end
  local plainHello = #lines(V.build({ voice = "grim", race = "orc", strength = "light", class = "TESTER" }), "hello")
  local troll = V.build({ voice = "grim", race = "troll", strength = "light", class = "TESTER", raceName = "Troll" })
  local hello = lines(troll, "hello")
  check(#hello == plainHello + 2, "a troll's Hello has its two race lines beside the voice's own: " .. #hello .. " vs " .. plainHello)
  local l = has(hello, "Da loa see ya, mon.")
  check(l and l.anim == "BOW" and l.kind == "say", "made in the race's words and accent, with its animation")
  check(has(hello, "touches a tusk. \"Da loa keep ya.\""), "an action and speech, tokens filled")
  check(#lines(V.build({ voice = "mystic", race = "troll", strength = "light", class = "TESTER" }), "hello")
    == #lines(V.build({ voice = "mystic", race = "orc", strength = "light", class = "TESTER" }), "hello"), "another voice: none")
  check(has(lines(V.build({ voice = "grim", race = "skyborne", strength = "light", class = "TESTER" }), "hello"), "Wind at your back."),
    "Skyborne by its name")
  check(has(lines(V.build({ voice = "grim", race = "plain", strength = "light", class = "TESTER", raceName = "Human" }), "hello"),
    "Light keep you, friend."), "a race with no accent, by its own name")
  check(not has(lines(V.build({ voice = "grim", race = "plain", strength = "light", class = "TESTER", raceName = "Gnome" }), "hello"),
    "Light keep you, friend."), "and not another")
  local near = lines(V.build({ voice = "grim", race = "undead", strength = "light", class = "TESTER" }), "near")
  check(#near == 2 and near[2].text:find("grave"), "a class's fly-out button, for Scourge: the Forsaken")
  check(#lines(V.build({ voice = "grim", race = "troll", strength = "light", class = "TESTER" }), "near") == 1, "a troll's: none")
  -- a voice with no flair of its own has its near voice's (Spiritual: Mystic's), never the default voice's
  RL.RACE_LINES.SHARED.hello.Troll.mystic = { { "say", "The smoke rises, {pal}." } }
  RL.RACE_LINES.SHARED.hello.Troll.jovial = { { "say", "Jolly good, {pal}." } }
  local function flairOf(voice)
    local n = {}
    for _, l in ipairs(lines(V.build({ voice = voice, race = "troll", strength = "light", class = "TESTER" }), "hello")) do
      if l.text:find("smoke") then n[#n + 1] = "smoke" end
      if l.text:find("Jolly") then n[#n + 1] = "jolly" end
    end
    return table.concat(n, ",")
  end
  check(flairOf("spiritual") == "smoke", "Spiritual's troll flair is Mystic's: " .. flairOf("spiritual"))
  check(flairOf("cunning") == "", "Cunning has none of its own: none, never Jovial's: " .. flairOf("cunning"))
  -- marked flair only when asked (the wizard's samples); a set's lines are otherwise plain
  local marked, plain = 0, 0
  for _, l in ipairs(lines(V.build({ voice = "grim", race = "troll", strength = "light", class = "TESTER", flair = true }), "hello")) do
    if l.flair then marked = marked + 1 end
  end
  for _, l in ipairs(hello) do if l.flair ~= nil then plain = plain + 1 end end
  check(marked == 2 and plain == 0, "the two race lines marked when asked, else none: " .. marked .. ", " .. plain)
  RL.RACE_LINES.SHARED.hello, RL.RACE_LINES.TESTER, C.CLASSES.TESTER, C.LINES.TESTER = realHello, nil, nil, nil
end

-- every class's set (RpClasses.lua) builds in every voice: lines made, every token filled, short enough for chat, a
-- fly-out of 2 to 5, each spell a name or a list of names
do
  local C = Z.ns.RpClasses
  for class in pairs(C.CLASSES) do
    for _, v in ipairs(V.VOICES) do
      local set = V.build({ voice = v.key, race = "troll", strength = "thick", class = class, raceName = "Troll" })
      for _, s in ipairs(set) do
        local function spellOk(sp)
          if type(sp) == "string" then return sp ~= "" end
          if type(sp) ~= "table" or #sp == 0 then return false end
          for _, n in ipairs(sp) do if type(n) ~= "string" or n == "" then return false end end
          return true
        end
        local function linesOk(lines, what)
          check(#lines >= 3, class .. " " .. v.key .. " " .. what .. " has lines: " .. #lines)
          for _, l in ipairs(lines) do
            check(l.text ~= "" and not l.text:find("[{}]") and #l.text <= R.LIMIT, class .. " " .. v.key .. " " .. what .. ": " .. l.text)
          end
        end
        linesOk(s.lines, s.key)
        if s.action then check(spellOk(s.action.spell), class .. " " .. s.key .. "'s spell") end
        if s.flyout then
          check(#s.flyout >= 2 and #s.flyout <= 5, class .. " " .. s.key .. ": a fly-out of 2 to 5")
          for _, f in ipairs(s.flyout) do
            check(spellOk(f.spell), class .. " " .. f.key .. "'s spell")
            linesOk(f.lines, f.key)
          end
        end
      end
    end
  end
end

-- Spiritual, the seventh voice (open faith and praise), with its own lines everywhere a voice has some: every shared
-- situation, every class's own and their fly-outs, and every race's flair where Mystic has flair. A voice with no
-- line for a situation would speak its nearest voice's (Spiritual: Mystic's), else the default voice's: never an
-- empty situation; with Spiritual's own in, that never happens for a built-in one.
do
  check(#V.VOICES == 7, "seven voices: " .. #V.VOICES)
  local sp = V.voice("spiritual")
  check(sp and sp.name == "Spiritual" and sp.art == "RpVoiceSpiritual", "Spiritual, with its own portrait")
  local C, RL = Z.ns.RpClasses, Z.ns.RpRaceLines
  local function has(list) return type(list) == "table" and #list > 0 end
  local missing = {}
  for _, s in ipairs(V.SITUATIONS) do
    if not has(V.LINES.spiritual and V.LINES.spiritual[s[1]]) then missing[#missing + 1] = s[1] end
  end
  for class, byKey in pairs(C.LINES) do
    for key, byVoice in pairs(byKey) do
      if not has(byVoice.spiritual) then missing[#missing + 1] = class .. " " .. key end
    end
  end
  for scope, byKey in pairs(RL.RACE_LINES) do
    for key, byRace in pairs(byKey) do
      for race, byVoice in pairs(byRace) do
        if has(byVoice.mystic) and not has(byVoice.spiritual) then missing[#missing + 1] = scope .. " " .. key .. " " .. race end
      end
    end
  end
  check(#missing == 0, "Spiritual has its own lines everywhere: none for " .. table.concat(missing, ", "))

  -- the fallback, with Spiritual's own lines set aside (put back after)
  local aside = {}
  local function setAside(byVoice)
    if type(byVoice) == "table" and byVoice.spiritual then aside[#aside + 1] = { byVoice, byVoice.spiritual } byVoice.spiritual = nil end
  end
  for _, byKey in pairs(C.LINES) do for _, byVoice in pairs(byKey) do setAside(byVoice) end end
  for _, byKey in pairs(RL.RACE_LINES) do for _, byRace in pairs(byKey) do for _, byVoice in pairs(byRace) do setAside(byVoice) end end end
  -- (a voice's own lines, its race flair aside: flair is each voice's own, or its near voice's)
  local function texts(set)
    local out = {}
    for _, s in ipairs(set) do
      local t = {}
      for _, l in ipairs(s.lines) do if not l.flair then t[#t + 1] = l.text end end
      for _, f in ipairs(s.flyout or {}) do
        for _, l in ipairs(f.lines) do if not l.flair then t[#t + 1] = f.key .. ":" .. l.text end end
      end
      out[s.key] = table.concat(t, "|")
    end
    return out
  end
  local who = function(voice) return { voice = voice, race = "troll", strength = "light", class = "MAGE", raceName = "Troll", flair = true } end
  local own = V.LINES.spiritual
  -- only a Hello of its own: every other situation, the mage's own and Portal's cities too, is Mystic's
  V.LINES.spiritual = { hello = { { "say", "Blessings, {pal}." } } }
  local set, mystic = texts(V.build(who("spiritual"))), texts(V.build(who("mystic")))
  check(set.hello:find("^Blessings, mon%.") and not set.hello:find(mystic.hello, 1, true), "its own Hello: " .. tostring(set.hello))
  local n = 0
  for key, t in pairs(mystic) do
    n = n + 1
    if key ~= "hello" then check(set[key] == t, "without its own, " .. key .. " is Mystic's") end
  end
  check(n >= 14, "every situation: " .. n)
  -- none of its own and none of Mystic's: the default voice's
  local bye = V.LINES.mystic.bye
  V.LINES.mystic.bye = nil
  check(texts(V.build(who("spiritual"))).bye == texts(V.build(who(V.DEFAULT))).bye, "with Mystic's gone too, the default voice's")
  check(texts(V.build(who("mystic"))).bye == texts(V.build(who(V.DEFAULT))).bye, "and so for Mystic")
  V.LINES.mystic.bye, V.LINES.spiritual = bye, own
  for _, a in ipairs(aside) do a[1].spiritual = a[2] end
  check(#aside > 0, "(Spiritual's own class and race lines were set aside: " .. #aside .. ")")
  -- as the voice it is now: never an empty situation, none of them Mystic's
  local set, mystic = texts(V.build(who("spiritual"))), texts(V.build(who("mystic")))
  for _, s in ipairs(V.build(who("spiritual"))) do
    check(#s.lines > 0 or s.flyout, "Spiritual " .. s.key .. " has lines")
    check(set[s.key] ~= mystic[s.key], "Spiritual's own " .. s.key .. ", not Mystic's")
  end
end

-- the 32 Mystic lines of praise and prayer moved to Spiritual (17 Dec): each sits in Spiritual's list and no longer
-- Mystic's, builds cleanly under Spiritual (tokens such as {pal} filled, %t kept, mage-only kept for mages), and
-- leaves no Mystic situation, cast or race flair empty
do
  local C, RL = Z.ns.RpClasses, Z.ns.RpRaceLines
  local MOVED = {
    { "DRUID", "innervate", nil, "points at %t and the whole forest seems to lean in, offering up its breath." },
    { "HUNTER", "cheetah", nil, "To run is to pray with the feet." },
    { "PALADIN", "blessings", nil, "A blessing is a hand held out in the dark. Take it, {pal}." },
    { "PALADIN", "blessings", nil, "To bless is to remember someone is worth the effort." },
    { "PALADIN", "might", nil, "shakes the wrist and a pulse of crimson light rolls up the arm. \"Feel that? That is faith.\"" },
    { "PALADIN", "redemption", nil, "lays a hand upon %t and prays a slow, certain prayer. \"Rise. The Light has not forgotten your name.\"" },
    { "PALADIN", "wisdom", nil, "Mana is a prayer the mind keeps making. Let it keep making it." },
    { "PRIEST", "fortitude", nil, "Endure, {pal}. That is all this blessing asks." },
    { "PRIEST", "prayers", nil, "A prayer is only a hope that has learned how to be heard." },
    { "PRIEST", "shield", nil, "Steel breaks upon prayer more often than steel expects." },
    { "ROGUE", "stealth", nil, "creeps along the wall on silent feet, humming no tune. \"Quiet is a kind of prayer.\"" },
    { "SHAMAN", "waterwalk", nil, "Faith is a bridge. Water is only a very honest bridge." },
    { "SHAMAN", "waterwalk", nil, "blesses the soles of the feet with a gentle breath of mist. \"Mist, hold.\"" },
    { "SHARED", "bye", nil, "closes the eyes and breathes out slowly. \"Travel with a blessing on the wind.\"" },
    { "SHARED", "thanks", nil, "lets a drop of conjured water fall, glittering, from a fingertip. \"A blessing returned.\"", "mage" },
    { "SHARED", "thanks", nil, "places a hand over the heart and bows the head. \"Gratitude.\"" },
    { "WARLOCK", "felhunter", nil, "scratches the felhunter behind an ear-ridge and listens to its low, rumbling content. \"Faithful hound. Hunt well.\"" },
    { "DRUID", "mark", "Skyborne", "breathes out slowly, and a small green wind curls round the ankles of the group. \"Shadowgale Forest taught me this blessing. It asks only that you listen.\"" },
    { "HUNTER", "wild", "Troll", "breathes out a gentle green mist, which swirls around the whole group. \"The jungle is a mother, a hunter and a ghost. All three bless you.\"" },
    { "MAGE", "water", "Troll", "cups a conjured flask and murmurs a blessing to the loa of the rain. \"Water that never fell from a cloud. The loa find this very funny.\"" },
    { "PALADIN", "blessings", "Scourge", "holds out a hand where Light and Shadow seem to meet, golden and green. \"Even the dead are touched, if the faith runs deep enough. Here is a little.\"" },
    { "PALADIN", "kings", "Scourge", "traces a crown of pale gold above %t, the eye sockets alight. \"The old kings are dust, but their blessing is not. It wishes to rest on you.\"" },
    { "PALADIN", "kings", "Scourge", "Crowns fall, bloodlines end, but the blessing endures. It chooses a head, and today it chose yours. Lordaeron's last gift." },
    { "SHAMAN", "earthtotem", "Skyborne", "runs the fingers through the dust and lets it fall around the foot of the totem like a quiet blessing, a feather resting atop." },
    { "SHARED", "thanks", "Tauren", "touches the brow to the ground, quiet as a prayer. \"The wind brought you at the needed hour. The Earth Mother does nothing by chance.\"" },
    { "SHARED", "thanks", "Tauren", "breathes slowly onto a palm and opens it toward %t, as if releasing a small spirit. \"Take my gratitude upon the wind, like seed over the plains. It will find you again.\"" },
    { "SHARED", "victory", "Skyborne", "A victory is only a wind that blew our way, {pal}. Be grateful it did, and quiet." },
    { "WARRIOR", "battleshout", "Skyborne", "Listen, {pal}. Every war cry is a prayer, and every prayer is a kind of wind." },
    { "WARRIOR", "battleshout", "Troll", "A war cry is only a prayer to the loa spoken at full speed." },
    { "WARRIOR", "battlestance", "Troll", "settles into a stance and murmurs a prayer to Gonk under the breath. \"The hunt begins with the first careful step. This is mine.\"" },
    { "WARRIOR", "charge", "Tauren", "Every charge is a prayer, and the Earth Mother will catch you." },
    { "WARRIOR", "stances", "Troll", "stands completely still and the shadows lean in, as if listening. \"A stance is a prayer for the body, to the loa. Some prayers are answered.\"" },
  }
  check(#MOVED == 32, "32 moved praise lines")

  local RACE_KEY = { Troll = "troll", Orc = "orc", Tauren = "tauren", Scourge = "undead", Skyborne = "skyborne" }
  local function countIn(list, text)
    local n = 0
    for _, e in ipairs(list or {}) do if e[2] == text then n = n + 1 end end
    return n
  end
  local function builtLines(who, key)
    for _, s in ipairs(V.build(who)) do
      if s.key == key then return s.lines end
      for _, f in ipairs(s.flyout or {}) do if f.key == key then return f.lines end end
    end
    return {}
  end
  local function hasBuilt(list, text)
    for _, l in ipairs(list) do if l.text == text then return l end end
  end

  for _, m in ipairs(MOVED) do
    local scope, key, race, text, onlyClass = m[1], m[2], m[3], m[4], m[5]
    local where = (race and ("race " .. scope .. " " .. key .. " " .. race) or (scope .. " " .. key))
    local listM, listS
    if race then
      local byV = RL.RACE_LINES[scope] and RL.RACE_LINES[scope][key] and RL.RACE_LINES[scope][key][race]
      listM, listS = byV and byV.mystic, byV and byV.spiritual
    elseif scope == "SHARED" then
      listM, listS = V.LINES.mystic and V.LINES.mystic[key], V.LINES.spiritual and V.LINES.spiritual[key]
    else
      local byV = C.LINES[scope] and C.LINES[scope][key]
      listM, listS = byV and byV.mystic, byV and byV.spiritual
    end
    check(countIn(listS, text) == 1, "in Spiritual (" .. where .. "): " .. text)
    check(countIn(listM, text) == 0, "no longer in Mystic (" .. where .. "): " .. text)

    local rKey = race and RACE_KEY[race] or "troll"
    local rName = race or "Troll"
    local class = scope == "SHARED" and "MAGE" or scope
    local filled = V.fill(text, rKey, rName)
    local made = V.make(text, rKey, "light", rName)
    check(not made:find("[{}]"), "tokens filled under Spiritual (" .. where .. "): " .. made)
    if text:find("%%t") then check(made:find("%%t"), "%t kept under Spiritual (" .. where .. "): " .. made) end
    if text:find("{pal}") then
      local wantPal = V.WORDS[rKey].pal
      check(filled:find(wantPal, 1, true), "{pal} filled as " .. wantPal .. " under Spiritual (" .. where .. "): " .. filled)
    end
    check(hasBuilt(builtLines({ voice = "spiritual", race = rKey, strength = "light", class = class, raceName = rName }, key), made),
      "V.build includes moved line for Spiritual (" .. where .. "): " .. made)
    check(not hasBuilt(builtLines({ voice = "mystic", race = rKey, strength = "light", class = class, raceName = rName }, key), made),
      "V.build drops moved line from Mystic (" .. where .. "): " .. made)
    if onlyClass == "mage" then
      check(not hasBuilt(builtLines({ voice = "spiritual", race = rKey, strength = "light", class = "WARRIOR", raceName = rName }, key), made),
        "mage-only line stays mage-only under Spiritual: " .. made)
    end
  end

  -- no shared situation, class cast/fly-out or race flair Mystic had is left with none
  for _, s in ipairs(V.SITUATIONS) do
    check(type(V.LINES.mystic[s[1]]) == "table" and #V.LINES.mystic[s[1]] > 0, "Mystic still has lines for shared " .. s[1])
  end
  for class, byKey in pairs(C.LINES) do
    for key, byVoice in pairs(byKey) do
      check(type(byVoice.mystic) == "table" and #byVoice.mystic > 0, "Mystic still has lines for " .. class .. " " .. key)
    end
  end
  for scope, byKey in pairs(RL.RACE_LINES) do
    for key, byRace in pairs(byKey) do
      for race, byVoice in pairs(byRace) do
        check(type(byVoice.mystic) == "table" and #byVoice.mystic > 0, "Mystic still has race lines for " .. scope .. " " .. key .. " " .. race)
      end
    end
  end
end

-- every voice, made for every race at both strengths, for a mage: lines chat takes, nothing left unfilled, an emote
-- reading after the name and ending in its quote, a few lines that name the target in each shared situation
do
  local QUOTE = '"'
  for _, voice in ipairs(V.VOICES) do
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local set = V.build({ voice = voice.key, race = race, strength = strength, class = "MAGE", raceName = "Night Elf" })
        check(#set == 20, voice.name .. " has every situation for a " .. race .. " mage: " .. #set)
        for _, sit in ipairs(set) do
          local all, named = {}, 0
          for _, l in ipairs(sit.lines) do all[#all + 1] = l end
          for _, f in ipairs(sit.flyout or {}) do for _, l in ipairs(f.lines) do all[#all + 1] = l end end
          check(#all >= 8, voice.name .. " " .. sit.label .. ": at least 8 lines")
          for _, l in ipairs(all) do
            local where = voice.name .. " " .. race .. " " .. strength .. " " .. sit.label .. ": " .. l.text
            check(#l.text:gsub("%%t", "Zuljin Ashtusk") <= R.LIMIT, "fits chat with a long name in: " .. where)
            check(not l.text:find("[{}]"), "no token left: " .. where)
            check(R.problem(l) == nil, "a line the editor would keep: " .. where)
            if l.kind == "emote" then
              check(l.text:match("^%l"), "an emote reads after the name: " .. where)
              local q = select(2, l.text:gsub(QUOTE, ""))
              check(q == 0 or (q == 2 and l.text:sub(-1) == QUOTE), "an emote's speech is one quote at its end: " .. where)
            end
            if l.text:find("%%t") then named = named + 1 end
          end
          if not R.ICONS[sit.key] or sit.key == "mage" or sit.action or sit.flyout then
          elseif (V.LINES[voice.key] or {})[sit.key] then
            check(named >= 2, voice.name .. " " .. sit.label .. ": a few lines name the target (%t): " .. named)
          end
        end
      end
    end
  end
end

-- the accent runs once per line, when the set is made, and never on send
do
  local C = mk("Kettle Brewgut", { "Troll", "Troll" })
  local CV, CR, CA = C.ns.RpVoices, C.ns.RpLines, C.ns.Accent
  C.ns.AccentChat.setStrength("thick")
  local fit, calls = CA.fit, 0
  CA.fit = function(...) calls = calls + 1 return fit(...) end
  local who = C.ns.rp.who()
  local list = CR.situations(C.db(), who)
  local lines = 0
  for _, s in ipairs(list) do
    lines = lines + #s.lines
    for _, f in ipairs(s.flyout or {}) do lines = lines + #f.lines end -- Portal's cities
  end
  check(lines > 0 and calls == lines, "one accent pass per line: " .. calls .. " for " .. lines)
  calls = 0
  CR.situations(C.db(), who)
  check(calls == 0, "made once, then kept")
  local n = #(C.said or {})
  FakeGame.runSlash(C, "/rp hello 1", C.chatBox)
  check(calls == 0, "nothing accented on send")
  check(C.said[n + 1].msg == CR.find(list, "hello").lines[1].text, "the line goes exactly as made")
  CA.fit = fit
end

-- Conjure Water (MAGE.water): strictly water/drink/mana/thirst — zero bread/food/eating references in any voice or
-- race, both in the raw tables (RpClasses.lua, RpRaceLines.lua) and as built by V.build.
do
  local C, RL = Z.ns.RpClasses, Z.ns.RpRaceLines
  local FOOD_WORDS = {}
  for _, w in ipairs({
    "bread", "breads", "food", "foods", "loaf", "loaves", "eat", "eats", "eating", "eaten", "ate",
    "hungry", "hungrier", "hungriest", "hunger", "snack", "snacks", "feast", "feasts", "meal", "meals",
    "pastry", "pastries", "muffin", "muffins", "bake", "baked", "baking", "oven", "crumb", "crumbs",
    "bite", "bites", "belly", "bellies", "stomach", "biscuit", "biscuits", "roll", "rolls",
    "supper", "dinner", "lunch", "breakfast", "chew", "chews", "chewing", "munch", "munches", "munching",
    "starve", "starved", "starving", "cook", "cooking", "roast", "roasting",
  }) do FOOD_WORDS[w] = true end
  local PRONOUNS = { he = true, she = true, his = true, her = true, himself = true, herself = true }
  local bad = {}
  local function scanText(text, where)
    for w in tostring(text or ""):lower():gmatch("%a+") do
      if FOOD_WORDS[w] then bad[#bad + 1] = where .. " [food:" .. w .. "]: " .. tostring(text) end
      if PRONOUNS[w] then bad[#bad + 1] = where .. " [pronoun:" .. w .. "]: " .. tostring(text) end
    end
  end
  local function scanEntry(e, where)
    scanText(e[2], where)
    local anim = type(e[3]) == "string" and e[3]:upper() or nil
    if anim and R.TALK_ANIMS[anim] then bad[#bad + 1] = where .. " [talk anim:" .. anim .. "]" end
  end

  -- 1. Direct scan of RpClasses.C.LINES.MAGE.water across all 7 voices
  for _, v in ipairs(V.VOICES) do
    local list = C.LINES.MAGE.water[v.key]
    check(type(list) == "table" and #list >= 8, "C.LINES.MAGE.water." .. v.key .. " has >= 8 lines: " .. tostring(list and #list))
    local seen = {}
    for i, e in ipairs(list) do
      local where = "RpClasses.MAGE.water." .. v.key .. "[" .. i .. "]"
      scanEntry(e, where)
      check(not seen[e[2]], "duplicate line in " .. where .. ": " .. tostring(e[2]))
      seen[e[2]] = true
    end
  end

  -- 2. Direct scan of RpRaceLines.RL.RACE_LINES.MAGE.water across all races x all voices
  for race, byVoice in pairs(RL.RACE_LINES.MAGE.water) do
    for voice, list in pairs(byVoice) do
      local seen = {}
      for i, e in ipairs(list) do
        local where = "RpRaceLines.MAGE.water." .. race .. "." .. voice .. "[" .. i .. "]"
        scanEntry(e, where)
        check(not seen[e[2]], "duplicate line in " .. where .. ": " .. tostring(e[2]))
        seen[e[2]] = true
      end
    end
  end

  -- 3. Built water lines via V.build for MAGE across all 7 voices and all races
  local BUILD_RACES = {
    { race = "troll", raceName = "Troll" },
    { race = "orc", raceName = "Orc" },
    { race = "tauren", raceName = "Tauren" },
    { race = "undead", raceName = "Undead" },
    { race = "skyborne", raceName = "Skyborne" },
    { race = "plain", raceName = "Human" },
  }
  for _, v in ipairs(V.VOICES) do
    for _, rc in ipairs(BUILD_RACES) do
      for _, strength in ipairs({ "light", "thick" }) do
        local set = V.build({ voice = v.key, race = rc.race, strength = strength, class = "MAGE", raceName = rc.raceName })
        local water
        for _, s in ipairs(set) do if s.key == "water" then water = s break end end
        check(water and #water.lines >= 8, "V.build water lines for " .. v.key .. "/" .. rc.race)
        for i, l in ipairs(water.lines) do
          local where = "V.build(" .. v.key .. "," .. rc.race .. "," .. strength .. ").water[" .. i .. "]"
          scanText(l.text, where)
          if l.anim and R.TALK_ANIMS[l.anim] then bad[#bad + 1] = where .. " [talk anim:" .. l.anim .. "]" end
        end
      end
    end
  end

  check(#bad == 0, "MAGE water lines must contain zero bread/food references (" .. #bad .. " hits):\n  " .. table.concat(bad, "\n  "))
end
