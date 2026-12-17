-- The voice wizard (RpWizard.lua) on pretend characters (run by kos.test.ts): your race first, four questions of four
-- picture cards, then your voice: its name over its portrait, two of its lines in your race's words, Light or Thick,
-- Keep, Try again and every voice in a row. It opens the first time a character opens the wheel, and again from the
-- editor or /rp voice; what you keep is saved for that character.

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
local function shown(f) return f and f:IsVisible() and true or false end
local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do FakeGame.update(c, 1 / 60) end
end
local function press(c, f, button)
  if f._scripts.OnMouseDown then f._scripts.OnMouseDown(f, button or "LeftButton") end
  if f._scripts.OnMouseUp then f._scripts.OnMouseUp(f, button or "LeftButton") end
  FakeGame.click(c, f, button or "LeftButton")
end
-- a card clicked, and the time it takes to flash and the next screen to ease in
local function answer(c, card)
  press(c, card)
  tick(c, 0.9)
end
local function words(n) -- a label's words
  local k = 0
  for _ in tostring(n):gmatch("%S+") do k = k + 1 end
  return k
end

local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" })
local Wz = Z.ns.rpWizard
check(Wz, "RpWizard.lua loads")
local V = Z.ns.RpVoices

-- --------------------------------------------------------------- the quiz --
-- Four questions, four cards each, every label one to three words; each card leans to a voice (2) and a second (1).
do
  check(#Wz.QUESTIONS == 4, "four questions")
  local seen = {}
  for q, Q in ipairs(Wz.QUESTIONS) do
    check(words(Q.title) >= 1 and words(Q.title) <= 3, "a question in one to three words: " .. Q.title)
    check(#Q.cards == 4, "four cards for " .. Q.title)
    for _, card in ipairs(Q.cards) do
      check(words(card.label) >= 1 and words(card.label) <= 3, "a card in one to three words: " .. card.label)
      check(V.voice(card.voices[1]) and V.voice(card.voices[2]) and card.voices[1] ~= card.voices[2], card.label .. " leans to two voices")
      check(card.art == "Interface\\AddOns\\FantasyForce\\Media\\RpCard" .. card.key, card.label .. " has its own picture")
      check(not seen[card.key], "each card once: " .. card.key)
      seen[card.key] = true
    end
  end
  -- every voice comes out of some way through, none rare: over all 256, each at least 30
  local wins = {}
  for a = 0, 255 do
    local picks = { a % 4 + 1, math.floor(a / 4) % 4 + 1, math.floor(a / 16) % 4 + 1, math.floor(a / 64) % 4 + 1 }
    local v = Wz.score(picks)
    check(V.voice(v), "a voice from every way through")
    wins[v] = (wins[v] or 0) + 1
  end
  for _, v in ipairs(V.VOICES) do
    check((wins[v.key] or 0) >= 30, v.name .. " comes out often enough: " .. tostring(wins[v.key]))
  end
  -- picking each voice's own card wherever it has one gives that voice
  for _, v in ipairs(V.VOICES) do
    local picks = {}
    for q, Q in ipairs(Wz.QUESTIONS) do
      picks[q] = 1
      for i, card in ipairs(Q.cards) do if card.voices[1] == v.key then picks[q] = i end end
      if Q.cards[picks[q]].voices[1] ~= v.key then
        for i, card in ipairs(Q.cards) do if card.voices[2] == v.key then picks[q] = i end end
      end
    end
    check(Wz.score(picks) == v.key, "leaning " .. v.name .. " all the way gives " .. v.name .. ": " .. Wz.score(picks))
  end
end

-- ------------------------------------------------------------- first open --
-- The first time this character opens the wheel: the wizard, starting at your race, your own picked.
do
  slash(Z, "/rp")
  local icon = Z.env.FantasyForceRpIcon
  press(Z, icon)
  local f = Z.env.FantasyForceRpVoice
  check(shown(f), "the first open of the wheel opens the wizard")
  check(not Z.ns.rpWheel.shown(), "and not the wheel")
  -- no race to pick: the game knows it (UnitRace), so the first screen is the first question
  check(Wz.screen == 1 and Wz.title._text == Wz.QUESTIONS[1].title, "it opens on the first question: " .. tostring(Wz.screen))
  check(Wz.race == "troll", "your race from the game: " .. tostring(Wz.race))
  check(Wz.raceButtons == nil and Wz.pickRace == nil, "no race screen")
  check(#Wz.cards == 4, "four cards")
  for i, c in ipairs(Wz.cards) do
    check(shown(c) and c.art._texture == Wz.QUESTIONS[1].cards[i].art, "card " .. i .. " shows its picture")
    check(c.label._text == Wz.QUESTIONS[1].cards[i].label, "and its name")
  end
  tick(Z, 1 / 60)
  check(Wz.cards[1]:GetAlpha() < 1 and Wz.cards[4]:GetAlpha() <= Wz.cards[1]:GetAlpha(), "the cards ease in, the first ahead")
  tick(Z, 0.5)
  for i, c in ipairs(Wz.cards) do check(c:GetAlpha() == 1, "card " .. i .. " in by half a second") end

  -- hover: a card lifts
  local c1 = Wz.cards[1]
  c1._scripts.OnEnter(c1)
  tick(Z, 0.2)
  check(c1.lift > 0, "a card under the mouse lifts")
  c1._scripts.OnLeave(c1)

  -- four answers, leaning Grim: the result
  local grim = {}
  for q, Q in ipairs(Wz.QUESTIONS) do
    grim[q] = 1
    for i, card in ipairs(Q.cards) do if card.voices[1] == "grim" then grim[q] = i end end
  end
  for q = 1, 4 do
    check(Wz.screen == q, "question " .. q)
    tick(Z, 0.5)
    press(Z, Wz.cards[grim[q]])
  end
  check(Wz.screen == "result" and Wz.voice == "grim", "the result: " .. tostring(Wz.voice))
  local r = Wz.result
  check(r.name._text == "Grim" and shown(r.name), "its name, big")
  check(r.portrait._texture == "Interface\\AddOns\\FantasyForce\\Media\\RpVoiceGrim", "over its portrait")
  check(#r.samples == 2 and r.samples[1]._text ~= "" and r.samples[2]._text ~= "", "two of its lines")
  check(not Wz.title._text or words(Wz.title._text) <= 3, "no sentence of explanation")
  local before = r.samples[1]._text .. r.samples[2]._text
  -- Light or Thick, the accent's own setting
  check(r.strength and shown(r.strength.buttons[1]), "Light or Thick, for a race with an accent")
  press(Z, r.strength.buttons[2])
  check(Z.env.FantasyForceCharDB.strength == "thick", "Thick sets the accent's own strength")
  check(r.samples[1]._text .. r.samples[2]._text ~= before, "and the lines show it at once: " .. before)
  press(Z, r.strength.buttons[1])
  check(Z.env.FantasyForceCharDB.strength == "light", "and back")
  -- every voice in a row: a click shows that one
  check(#r.voices == 6, "every voice in a row")
  for i, b in ipairs(r.voices) do
    check(b.icon._texture == "Interface\\AddOns\\FantasyForce\\Media\\" .. V.VOICES[i].art, V.VOICES[i].name .. "'s portrait in the row")
  end
  press(Z, r.voices[1])
  check(Wz.voice == V.VOICES[1].key and r.name._text == V.VOICES[1].name, "a voice in the row shows its result")
  press(Z, r.voices[5])
  check(Wz.voice == "grim", "and back to Grim")

  -- Keep: saved for this character, the wheel opens
  press(Z, r.keep)
  local saved = Z.env.FantasyForceCharDB.rpVoice
  check(saved and saved.voice == "grim" and saved.race == nil, "Keep saves the voice for this character")
  check(not shown(f) and Z.ns.rpWheel.shown(), "the wizard closes and the wheel opens")
  check(Z.ns.rp.who().voice == "grim", "your lines are Grim's now")
  local hello = Z.ns.RpLines.find(Z.ns.rp.list(), "hello")
  local made = V.build({ voice = "grim", race = "troll", strength = "light", class = "MAGE", raceName = "Troll" })
  check(hello.lines[1].text == made[2].lines[1].text, "the wheel says Grim's lines")
  Z.ns.rpWheel.close(true)
  tick(Z, 0.3)

  -- from now on the icon opens the wheel
  press(Z, icon)
  check(Z.ns.rpWheel.shown() and not shown(f), "the next open is the wheel")
  Z.ns.rpWheel.close(true)
  tick(Z, 0.3)
end

-- ------------------------------------------- /rp voice, again, Try again --
-- An orc whose save still holds a race picked on the old race screen (a troll's): the game's race wins.
do
  local O = mk("Grukka Stonefist", { "Orc", "Orc" }, { charDB = { rpWizardSeen = true, rpVoice = { voice = "jovial", race = "troll" } } })
  local Ow = O.ns.rpWizard
  check(O.ns.rp.who().race == "orc", "your lines are in your own race's words, whatever an old save says: " .. tostring(O.ns.rp.who().race))
  slash(O, "/rp voice")
  local f = O.env.FantasyForceRpVoice
  check(shown(f) and Ow.screen == 1, "/rp voice opens it again, on the first question")
  check(Ow.race == "orc", "for your race: " .. tostring(Ow.race))
  for q = 1, 4 do answer(O, Ow.cards[2]) end
  check(Ow.screen == "result", "four answers: the result")
  local v = Ow.voice
  -- the samples in an orc's words: an orc's lines made for that voice
  local made = V.build({ voice = v, race = "orc", strength = "light", class = "MAGE", raceName = "Orc" })
  local all = {}
  for _, s in ipairs(made) do for _, l in ipairs(s.lines) do all[l.text] = true end end
  for i = 1, 2 do
    local plain = Ow.result.samples[i]._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local found = false
    for t in pairs(all) do if plain:find(t, 1, true) then found = true end end
    check(found, "sample " .. i .. " is one of the voice's lines in an orc's words: " .. plain)
  end
  -- Try again: back to the first question, the answers gone
  press(O, Ow.result.again)
  check(Ow.screen == 1 and Ow.title._text == Ow.QUESTIONS[1].title, "Try again goes back to the first question: " .. tostring(Ow.screen))
  check(next(Ow.answers) == nil, "with no answers kept")
  tick(O, 0.6)
  for _ = 1, 4 do answer(O, Ow.cards[3]) end
  check(Ow.screen == "result", "four new answers: the result")
  local v2 = Ow.voice
  press(O, Ow.result.keep)
  local saved = O.env.FantasyForceCharDB.rpVoice
  check(saved.voice == v2 and saved.race == nil, "Keep saves the voice, and no race (the game has it)")
  check(not shown(f), "Keep closes the wizard")
  check(O.ns.rp.who().race == "orc" and O.ns.rp.who().voice == v2, "your lines: that voice, an orc's words")
  check(not O.ns.rpWheel.shown(), "/rp voice's Keep opens no wheel")
end

-- --------------------------------------------------- the race from the game --
-- UnitRace's file name, else its name: the five races with their own words; any other takes the plain words, and
-- nothing says so.
do
  for _, t in ipairs({ { { "Undead", "Scourge" }, "undead" }, { { "Tauren", "Tauren" }, "tauren" }, { { "Skyborne", "Skyborne" }, "skyborne" },
    { { "Troll", "Troll" }, "troll" }, { { "Night Elf", "NightElf" }, "plain" }, { { "Goblin", "Goblin" }, "plain" },
    { { "", "" }, "plain" } }) do
    local c = mk("Someone", t[1], { charDB = { rpWizardSeen = true } })
    local printed = #c.chat
    slash(c, "/rp voice")
    check(c.ns.rpWizard.screen == 1 and c.ns.rpWizard.race == t[2], t[1][2] .. " takes " .. t[2] .. "'s words: " .. tostring(c.ns.rpWizard.race))
    check(#c.chat == printed, t[1][2] .. ": nothing printed: " .. tostring(c.chat[#c.chat]))
  end
end

-- ---------------------------------------------------- closed without Keep --
-- The first time, closed: it doesn't come back by itself; the default voice stays.
do
  local K = mk("Kettle Brewgut", { "Troll", "Troll" })
  slash(K, "/rp")
  press(K, K.env.FantasyForceRpIcon)
  check(shown(K.env.FantasyForceRpVoice), "a new character: the wizard")
  K.env.FantasyForceRpVoice:Hide()
  check(K.env.FantasyForceCharDB.rpWizardSeen == true and K.env.FantasyForceCharDB.rpVoice == nil, "closed: seen, nothing kept")
  press(K, K.env.FantasyForceRpIcon)
  check(K.ns.rpWheel.shown() and not shown(K.env.FantasyForceRpVoice), "the next open is the wheel")
  check(K.ns.rp.who().voice == V.DEFAULT, "with the default voice")
  K.ns.rpWheel.close(true)
  -- the editor's Voice button names your voice and opens the wizard
  slash(K, "/rp edit")
  local p = K.ns.rp.edit
  check(p.voiceButton and p.voiceButton:GetText() == "Voice: " .. V.voice(V.DEFAULT).name, "the editor names your voice: " ..
    tostring(p.voiceButton and p.voiceButton:GetText()))
  press(K, p.voiceButton)
  check(shown(K.env.FantasyForceRpVoice) and K.ns.rpWizard.screen == 1, "its Voice button opens the wizard")
  K.env.FantasyForceRpVoice:Hide()

  -- per character: another character on the same account gets its own first open
  local Alt = mk("Vol Alt", { "Troll", "Troll" }, { db = K.db() })
  slash(Alt, "/rp")
  press(Alt, Alt.env.FantasyForceRpIcon)
  check(shown(Alt.env.FantasyForceRpVoice), "another character: their own first open")
  Alt.env.FantasyForceRpVoice:Hide()
end

-- ---------------------------------------------------------- a plain race --
do
  local H = mk("Brightly Human", { "Human", "Human" })
  slash(H, "/rp voice")
  local Hw = H.ns.rpWizard
  check(Hw.race == "plain", "a race without an accent: the plain words")
  for _ = 1, 4 do answer(H, Hw.cards[1]) end
  check(Hw.screen == "result", "the result")
  check(not shown(Hw.result.strength.buttons[1]), "no Light or Thick without an accent")
  check(#FakeGame.tainted(H) == 0 and #FakeGame.tainted(Z) == 0, "nothing of the game's touched")
end
