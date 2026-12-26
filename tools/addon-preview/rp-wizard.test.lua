-- The voice wizard (RpWizard.lua) on pretend characters (run by kos.test.ts): four questions of four picture cards
-- (your race the game's, never asked; a card's line under the mouse, the voice so far after each answer), then your
-- voice: its name over its portrait, two of its lines in your race's words, Light or Thick, Keep, Try again and every
-- voice in a row. Until a character keeps a voice, pressing the RP icon opens it on its welcome; the editor's Voice
-- button and /rp voice open it on the first question; what you keep is saved for that character.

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
  check(#Wz.QUESTIONS == 5, "five questions")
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
  -- every voice comes out of some way through, none rare: over all 1,024, each at least 40
  local wins = {}
  for a = 0, 1023 do
    local picks = {
      a % 4 + 1,
      math.floor(a / 4) % 4 + 1,
      math.floor(a / 16) % 4 + 1,
      math.floor(a / 64) % 4 + 1,
      math.floor(a / 256) % 4 + 1,
    }
    local v = Wz.score(picks)
    check(V.voice(v), "a voice from every way through")
    wins[v] = (wins[v] or 0) + 1
  end
  for _, v in ipairs(V.VOICES) do
    check((wins[v.key] or 0) >= 40, v.name .. " comes out often enough: " .. tostring(wins[v.key]))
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
-- The first time this character opens the wheel: the wizard's welcome (rp-welcome.test.lua), then the questions, for
-- your race (the game's).
do
  slash(Z, "/rp")
  local icon = Z.env.FantasyForceRpIcon
  press(Z, icon)
  local f = Z.env.FantasyForceRpVoice
  check(shown(f), "the first open of the wheel opens the wizard")
  check(not Z.ns.rpWheel.shown(), "and not the wheel")
  check(Wz.screen == "welcome", "on its welcome: " .. tostring(Wz.screen))
  tick(Z, 4)
  press(Z, Wz.welcome.go)
  for _ = 1, 60 do if Wz.screen ~= "welcome" then break end FakeGame.update(Z, 1 / 60) end
  -- no race to pick: the game knows it (UnitRace), so the welcome's button goes to the first question
  check(Wz.screen == 1 and Wz.title._text == Wz.QUESTIONS[1].title, "then the first question: " .. tostring(Wz.screen))
  check(Wz.race == "troll", "your race from the game: " .. tostring(Wz.race))
  check(Wz.raceButtons == nil and Wz.pickRace == nil, "no race screen")
  check(#Wz.cards == 4, "four cards")
  for i, c in ipairs(Wz.cards) do
    check(shown(c) and c.art._texture == Wz.QUESTIONS[1].cards[i].art, "card " .. i .. " shows its picture")
    check(c.label._text == Wz.QUESTIONS[1].cards[i].label, "and its name")
  end
  tick(Z, 1 / 60)
  check(Wz.cards[1]:GetAlpha() < 1 and Wz.cards[4]:GetAlpha() <= Wz.cards[1]:GetAlpha(), "the cards ease in, the first ahead")
  tick(Z, 0.3)
  check(Wz.cards[4]:GetAlpha() < 1, "easing, not snapping: about half a second")
  tick(Z, 0.5)
  for i, c in ipairs(Wz.cards) do check(c:GetAlpha() == 1, "card " .. i .. " in") end
  -- at rest nothing redraws: the window's OnUpdate is off
  check(f._scripts.OnUpdate == nil, "at rest, nothing redraws")

  -- hover: a card lifts and glows, easing; off it, it settles back and the redraws stop again
  local c1 = Wz.cards[1]
  c1._scripts.OnEnter(c1)
  check(f._scripts.OnUpdate ~= nil, "a hover wakes the window")
  tick(Z, 1 / 60)
  check(c1.lift > 0 and c1.lift < 1, "a card under the mouse lifts, easing: " .. c1.lift)
  tick(Z, 0.3)
  check(c1.lift == 1 and c1.glow:GetAlpha() > 0.5, "lifted and glowing")
  c1._scripts.OnLeave(c1)
  tick(Z, 0.4)
  check(c1.lift == 0 and c1.glow:GetAlpha() == 0 and f._scripts.OnUpdate == nil, "back down, and at rest")

  -- a pick: the card flashes, then the next question eases in
  local grim = {}
  for q, Q in ipairs(Wz.QUESTIONS) do
    grim[q] = 1
    for i, card in ipairs(Q.cards) do if card.voices[1] == "grim" then grim[q] = i end end
  end
  local picked = Wz.cards[grim[1]]
  press(Z, picked)
  tick(Z, 1 / 60)
  check(Wz.screen == 1 and picked.flash:GetAlpha() > 0, "the picked card flashes first")
  local other = Wz.cards[grim[1] == 1 and 2 or 1]
  tick(Z, 0.15)
  check(other:GetAlpha() < 1, "the others fade")
  press(Z, other)
  check(Wz.answers[1] == grim[1], "a second click while it flashes changes nothing")
  tick(Z, 0.4)
  check(Wz.screen == 2 and Wz.title._text == Wz.QUESTIONS[2].title, "then the next question")
  check(Wz.cards[1]:GetAlpha() < 1 and picked.flash:GetAlpha() == 0, "easing in, the flash gone")
  tick(Z, 0.4 + Wz.WRITE_T) -- (the voice so far's line writes in as its quill is heard)
  check(f._scripts.OnUpdate == nil, "and at rest again")

  -- the remaining answers, leaning Grim: the result
  for q = 2, #Wz.QUESTIONS do
    check(Wz.screen == q, "question " .. q)
    answer(Z, Wz.cards[grim[q]])
  end
  check(Wz.screen == "result" and Wz.voice == "grim", "the result: " .. tostring(Wz.voice))
  local r = Wz.result
  -- its name on a banner (the Director, 17 Dec: "make this a cool banner"): character creation's own cloth banner,
  -- dyed in the voice's colour, its rod gold, the name in the wizard's display font
  local b = r.banner
  check(b and shown(b) and b.name._text == "Grim" and shown(b.name), "its name, big, on its banner")
  check(r.name == b.name, "(the result's name is the banner's)")
  for _, t in ipairs(b.cloth) do
    check(t._texture == "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Banner", "character creation's own banner: " .. tostring(t._texture))
  end
  local dye = V.voice("grim").dye
  check(type(dye) == "table" and b.cloth[5]._vertex and b.cloth[5]._vertex[1] == dye[1] and b.cloth[5]._vertex[3] == dye[3],
    "dyed in the voice's colour")
  check(b.name._fontFile == "Fonts\\MORPHEUS.TTF", "its name in the wizard's display font: " .. tostring(b.name._fontFile))
  check(r.portrait._texture == "Interface\\AddOns\\FantasyForce\\Media\\RpVoiceGrim", "its portrait")
  local function allLines()
    local s = ""
    for _, w in ipairs(r.rows) do s = s .. w.line._text end
    return s
  end
  check(#r.rows == 5 and r.rows[1].line._text ~= "" and r.rows[5].line._text ~= "", "five of its lines (the rows' own test below)")
  check(shown(r.crest) and r.crest._texture:find("CHARACTERCREATE%-RACESROUND"), "your race's crest")
  tick(Z, 1.2)
  check(f._scripts.OnUpdate == nil, "the result at rest: nothing redraws")
  local before = allLines()
  -- Light or Thick, the accent's own setting: one switch, two ways
  local t = r.toggle
  check(t and shown(t) and t.value == "light", "Light or Thick, one switch, for a race with an accent")
  press(Z, t)
  check(Z.env.FantasyForceCharDB.strength == "thick" and t.value == "thick", "a click: Thick, the accent's own strength")
  check(allLines() ~= before, "and the lines show it at once: " .. before)
  tick(Z, 1 / 60)
  check(t.p > 0 and t.p < 1, "its knob eases across: " .. t.p)
  tick(Z, 0.6)
  check(t.p == 1 and f._scripts.OnUpdate == nil, "and rests")
  press(Z, t)
  check(Z.env.FantasyForceCharDB.strength == "light" and t.value == "light", "and back")
  -- every voice in a row: a click shows that one
  check(#r.voices == #V.VOICES and #r.voices == 13, "every voice in rows: " .. #r.voices)
  local row = {}
  for i, b in ipairs(r.voices) do
    check(b.icon._texture == "Interface\\AddOns\\FantasyForce\\Media\\" .. V.VOICES[i].art, V.VOICES[i].name .. "'s portrait in the row")
    row[b.voice] = b
  end
  press(Z, row.spiritual)
  check(Wz.voice == "spiritual" and r.banner.name._text == "Spiritual", "a voice in the row shows its result")
  local sd = V.voice("spiritual").dye
  check(r.banner.cloth[5]._vertex[1] == sd[1] and r.banner.cloth[5]._vertex[2] == sd[2], "its banner in its own colour")
  for _, v in ipairs(V.VOICES) do
    for _, o in ipairs(V.VOICES) do
      if o ~= v then check(v.dye[1] ~= o.dye[1] or v.dye[2] ~= o.dye[2] or v.dye[3] ~= o.dye[3], v.name .. " and " .. o.name .. ": a colour each") end
    end
  end
  for i, w in ipairs(r.rows) do check(w.line._text ~= "", "Spiritual has a line for its button " .. i) end
  press(Z, row.grim)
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
  for q = 1, #Ow.QUESTIONS do answer(O, Ow.cards[2]) end
  check(Ow.screen == "result", "five answers: the result")
  local v = Ow.voice
  -- the samples in an orc's words: an orc's lines made for that voice
  local made = V.build({ voice = v, race = "orc", strength = "light", class = "MAGE", raceName = "Orc" })
  local all = {}
  for _, s in ipairs(made) do for _, l in ipairs(s.lines) do all[l.text] = true end end
  for i = 1, #Ow.result.rows do
    local plain = Ow.result.rows[i].line._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local found = false
    for t in pairs(all) do if plain:find(t, 1, true) then found = true end end
    check(found, "sample " .. i .. " is one of the voice's lines in an orc's words: " .. plain)
  end
  -- Try again: back to the first question, the answers gone
  press(O, Ow.result.again)
  check(Ow.screen == 1 and Ow.title._text == Ow.QUESTIONS[1].title, "Try again goes back to the first question: " .. tostring(Ow.screen))
  check(next(Ow.answers) == nil, "with no answers kept")
  tick(O, 0.6)
  for _ = 1, #Ow.QUESTIONS do answer(O, Ow.cards[3]) end
  check(Ow.screen == "result", "five new answers: the result")
  local v2 = Ow.voice
  press(O, Ow.result.keep)
  local saved = O.env.FantasyForceCharDB.rpVoice
  check(saved.voice == v2 and saved.race == nil, "Keep saves the voice, and no race (the game has it)")
  check(not shown(f), "Keep closes the wizard")
  check(O.ns.rp.who().race == "orc" and O.ns.rp.who().voice == v2, "your lines: that voice, an orc's words")
  check(not O.ns.rpWheel.shown(), "/rp voice's Keep opens no wheel")
end

-- ------------------------------------------------- samples while picking --
-- You hear the voice while you pick: a card under the mouse shows one short line in the voice it leans to most, in a
-- bubble that eases in (none at rest); after each answer, a line in the voice leading so far, along the foot. Real
-- lines of the voice's set for your race, class and accent (Light unless you've picked Thick): your race's own and
-- short ones first, none naming a target, never the same twice in a run.
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
-- the line of voice's set for a troll mage a text shows (as it reads: the action after the name, the speech in
-- quotes), else nil
local function lineIn(R, me, shownText, voice, strength)
  local p = plain(shownText)
  for _, s in ipairs(V.build({ voice = voice, race = "troll", strength = strength or "light", class = "MAGE", raceName = "Troll", flair = true })) do
    for _, l in ipairs(s.lines) do
      local act, said = R.split(l)
      if said and p == (act and (me .. " " .. act .. " ") or "") .. '"' .. said .. '"' then return l end
    end
  end
end
do
  local S = mk("Zalazane Hexblade", { "Troll", "Troll" }, { charDB = { rpWizardSeen = true } })
  local Sw, R = S.ns.rpWizard, S.ns.RpLines
  local seen = {}
  local function heard(text, what)
    check(plain(text) ~= "", what .. ": a line")
    check(not seen[plain(text)], what .. ": never the same line twice in a run: " .. plain(text))
    seen[plain(text)] = true
  end
  slash(S, "/rp voice")
  local f = S.env.FantasyForceRpVoice
  tick(S, 1)
  for i, c in ipairs(Sw.cards) do check(c.bubble and c.bubble:GetAlpha() == 0, "card " .. i .. " at rest: no line, a clean card") end
  check(not shown(Sw.view.soFar), "no voice so far before an answer")

  -- Call the spirits leans Spiritual: its line is Spiritual's
  local spirits
  for i, cd in ipairs(Sw.QUESTIONS[1].cards) do if cd.voices[1] == "spiritual" then spirits = i end end
  local c = Sw.cards[spirits]
  c._scripts.OnEnter(c)
  tick(S, 1 / 60)
  check(c.bubble:GetAlpha() > 0 and c.bubble:GetAlpha() < 1, "under the mouse, its line eases in: " .. c.bubble:GetAlpha())
  tick(S, 0.4)
  check(c.bubble:GetAlpha() == 1 and f._scripts.OnUpdate == nil, "in, and at rest nothing redraws")
  local said = c.bubble.text._text
  local l = lineIn(R, "Zalazane Hexblade", said, "spiritual")
  check(l, "one of Spiritual's lines for a troll mage, Light: " .. plain(said))
  check(not R.named(l), "never one naming a target")
  check(#l.text <= Sw.SHORT, "a short one: " .. #l.text .. " letters")
  local shortFlair = false
  for _, s in ipairs(V.build({ voice = "spiritual", race = "troll", strength = "light", class = "MAGE", raceName = "Troll", flair = true })) do
    for _, k in ipairs(s.lines) do
      if k.flair and #k.text <= Sw.SHORT and select(2, R.split(k)) and not R.named(k) then shortFlair = true end
    end
  end
  check(shortFlair, "(a troll mage's Spiritual has a short line of the race's own)")
  check(l.flair, "the race's own line first, while it has a short one: " .. plain(said))
  heard(said, "Call the spirits")
  c._scripts.OnLeave(c)
  tick(S, 0.4)
  check(c.bubble:GetAlpha() == 0 and f._scripts.OnUpdate == nil, "off the card it fades, and rests")
  c._scripts.OnEnter(c)
  tick(S, 0.4)
  check(c.bubble.text._text == said, "the same card says the same line")
  c._scripts.OnLeave(c)
  tick(S, 0.4)

  -- every card of every question, the voice so far after each answer, then the result's two: all different
  for q = 1, #Sw.QUESTIONS do
    for i, card in ipairs(Sw.cards) do
      card._scripts.OnEnter(card)
      tick(S, 0.3)
      local t = card.bubble.text._text
      local cd = Sw.QUESTIONS[q].cards[i]
      check(lineIn(R, "Zalazane Hexblade", t, cd.voices[1]), cd.label .. ": a line in the voice it leans to most: " .. plain(t))
      if not (q == 1 and i == spirits) then heard(t, cd.label) end
      card._scripts.OnLeave(card)
      tick(S, 0.3)
    end
    answer(S, Sw.cards[q == 1 and spirits or 1])
    if q < #Sw.QUESTIONS then
      tick(S, 0.6 + Sw.WRITE_T) -- (its line writes in as its quill is heard)
      local lead, so = Sw.score(Sw.answers), Sw.view.soFar
      check(Sw.screen == q + 1 and shown(so) and so:GetAlpha() == 1, "after answer " .. q .. ", the voice so far")
      check(so.caption._text:find(V.voice(lead).name, 1, true), "named: " .. tostring(so.caption._text))
      check(lineIn(R, "Zalazane Hexblade", so.line._text, lead), "with a line in the voice leading: " .. plain(so.line._text))
      heard(so.line._text, "so far, after " .. q)
      check(f._scripts.OnUpdate == nil, "at rest, nothing redraws")
    end
  end
  check(Sw.screen == "result" and not shown(Sw.view.soFar), "the result: its own two lines take over")
  for i, w in ipairs(Sw.result.rows) do heard(w.line._text, "the result's line " .. i) end
  -- Try again: a new run
  press(S, Sw.result.again)
  tick(S, 1)
  check(not shown(Sw.view.soFar), "Try again: no voice so far")
  Sw.cards[spirits]._scripts.OnEnter(Sw.cards[spirits])
  tick(S, 0.4)
  check(Sw.cards[spirits].bubble:GetAlpha() == 1 and plain(Sw.cards[spirits].bubble.text._text) ~= "", "lines again")
  f:Hide()

  -- Thick, the accent's own setting: the lines made Thick
  local T = mk("Zalazane Hexblade", { "Troll", "Troll" }, { charDB = { rpWizardSeen = true, strength = "thick" } })
  local Tw = T.ns.rpWizard
  slash(T, "/rp voice")
  tick(T, 1)
  local tc = Tw.cards[1]
  tc._scripts.OnEnter(tc)
  tick(T, 0.4)
  check(lineIn(T.ns.RpLines, "Zalazane Hexblade", tc.bubble.text._text, Tw.QUESTIONS[1].cards[1].voices[1], "thick"),
    "Thick: the line made Thick: " .. plain(tc.bubble.text._text))
  T.env.FantasyForceRpVoice:Hide()
end

-- ------------------------------------------------ the result's lines, labelled --
-- The Director, 17 Dec: "show a few more messages and show which button press would generate them". Five of the
-- voice's lines, each by the RP wheel's button that says it, its picture and its name: Hello, Thanks, Fight, Victory and
-- Bye, the voice's range. Each line is that button's own, for this voice, race and accent; Light or Thick switches
-- them at once; none names a target; each fits its row, and every row the parchment, at the game's text sizes.
do
  -- the game font's sizes, near enough: a letter 0.55 of its size, a row 1.25, wrapped at the width asked
  local function measure(text, font, wrap)
    local size = tonumber(tostring(font or ""):match("^@(%d+)$")) or 12
    local s = tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local w, row = #s * size * 0.55, math.floor(size * 1.25 + 0.5)
    if wrap and wrap > 0 and w > wrap then
      local rows, cur = 1, 0
      for word in s:gmatch("%S+") do
        local ww = (#word + 1) * size * 0.55
        if cur > 0 and cur + ww > wrap then rows, cur = rows + 1, ww else cur = cur + ww end
      end
      return wrap, rows * row
    end
    return w, row
  end
  local me = "Zalazane Hexblade"
  local L = mk(me, { "Troll", "Troll" }, { charDB = { rpWizardSeen = true }, measure = measure })
  local Lw, R = L.ns.rpWizard, L.ns.RpLines
  -- the line of sit's that a row shows (as it reads: the action after the name, the speech in quotes), else nil
  local function inSit(sit, shownText)
    local p = plain(shownText)
    for _, l in ipairs(sit.lines) do
      local act, said = R.split(l)
      if said and p == (act and (me .. " " .. act .. " ") or "") .. '"' .. said .. '"' then return l end
    end
  end
  slash(L, "/rp voice")
  for _ = 1, #Lw.QUESTIONS do answer(L, Lw.cards[1]) end
  check(Lw.screen == "result", "the result")
  local r = Lw.result
  local LABELS = { "Hello", "Thanks", "Fight", "Victory", "Bye" }
  for _, voice in ipairs({ "spiritual", "grim", "boisterous", "cunning" }) do
    Lw.show(voice)
    tick(L, 1)
    local was = {}
    for _, strength in ipairs({ "light", "thick" }) do
      if r.toggle.value ~= strength then press(L, r.toggle) end
      check(L.env.FantasyForceCharDB.strength == strength, voice .. ": " .. strength)
      local set = L.ns.RpVoices.build({ voice = voice, race = "troll", strength = strength, class = "MAGE", raceName = "Troll" })
      check(#r.rows == 5, voice .. ": five lines: " .. #r.rows)
      local pl, pb, pw = FakeGame.rect(L, r.side)
      for i, row in ipairs(r.rows) do
        local what = voice .. ", " .. strength .. ", line " .. i
        check(shown(row) and row.name._text == LABELS[i], what .. ": by its button's name: " .. tostring(row.name._text))
        local sit = R.find(set, row.key)
        check(sit and sit.label == LABELS[i], what .. ": the button the wheel calls " .. LABELS[i])
        check(row.icon._texture == R.iconOf(sit), what .. ": the wheel's own picture for it: " .. tostring(row.icon._texture))
        local l = inSit(sit, row.line._text)
        check(l, what .. ": one of " .. LABELS[i] .. "'s own lines for a " .. strength .. " troll: " .. plain(row.line._text))
        check(not R.named(l), what .. ": naming no one")
        -- it fits: two rows at most, its row on the parchment
        check(row.line:GetStringHeight() <= 2 * 15, what .. ": two rows at most: " .. plain(row.line._text))
        local rl, rb, rw = FakeGame.rect(L, row)
        local heights = {}
        for k, o in ipairs(r.rows) do heights[k] = o:GetHeight() end
        check(rb >= pb + 4 and rl >= pl and rl + rw <= pl + pw, string.format("%s: on the parchment: its foot %d over the parchment's %d (rows %s)",
          what, rb, pb, table.concat(heights, ", ")))
        if strength == "thick" then
          check(row.key == was[i], what .. ": the same button either way")
        else
          was[i] = row.key
          was[i .. "text"] = row.line._text
        end
      end
      if strength == "thick" then
        local changed = 0
        for i, row in ipairs(r.rows) do if row.line._text ~= was[i .. "text"] then changed = changed + 1 end end
        check(changed >= 3, voice .. ": Thick shows in the lines at once: " .. changed .. " of 5 changed")
      end
    end
    press(L, r.toggle)
  end
  L.env.FantasyForceRpVoice:Hide()
end

-- --------------------------------------------------- the race from the game --
-- UnitRace's file name, else its name: the races with their own words (R2 E-1 added the four Alliance races); any
-- other takes the plain words, and nothing says so.
do
  for _, t in ipairs({ { { "Undead", "Scourge" }, "undead" }, { { "Tauren", "Tauren" }, "tauren" }, { { "Skyborne", "Skyborne" }, "skyborne" },
    { { "Troll", "Troll" }, "troll" }, { { "Night Elf", "NightElf" }, "nightelf" }, { { "Human", "Human" }, "human" },
    { { "Dwarf", "Dwarf" }, "dwarf" }, { { "Gnome", "Gnome" }, "gnome" }, { { "Goblin", "Goblin" }, "plain" },
    { { "", "" }, "plain" } }) do
    local c = mk("Someone", t[1], { charDB = { rpWizardSeen = true } })
    local printed = #c.chat
    slash(c, "/rp voice")
    check(c.ns.rpWizard.screen == 1 and c.ns.rpWizard.race == t[2], t[1][2] .. " takes " .. t[2] .. "'s words: " .. tostring(c.ns.rpWizard.race))
    check(#c.chat == printed, t[1][2] .. ": nothing printed: " .. tostring(c.chat[#c.chat]))
  end
end

-- ---------------------------------------------------- closed without Keep --
-- Closed without Keep: nothing kept, the next press of the icon opens the welcome again; the editor's Voice button
-- still opens the wizard straight on question 1, and another character on the same account gets their own welcome too.
do
  local K = mk("Kettle Brewgut", { "Troll", "Troll" })
  slash(K, "/rp")
  press(K, K.env.FantasyForceRpIcon)
  check(shown(K.env.FantasyForceRpVoice) and K.ns.rpWizard.screen == "welcome", "a new character: the wizard's welcome")
  K.env.FantasyForceRpVoice:Hide()
  check(K.env.FantasyForceCharDB.rpVoice == nil, "closed: nothing kept")
  press(K, K.env.FantasyForceRpIcon)
  check(shown(K.env.FantasyForceRpVoice) and K.ns.rpWizard.screen == "welcome" and not K.ns.rpWheel.shown(),
    "the next press opens the welcome again, never the wheel")
  check(K.ns.rp.who().voice == V.DEFAULT, "with the default voice")
  K.env.FantasyForceRpVoice:Hide()
  -- the editor's Voice button names your voice and opens the wizard
  slash(K, "/rp edit")
  local p = K.ns.rp.edit
  check(p.voiceButton and p.voiceButton:GetText() == "Voice: " .. V.voice(V.DEFAULT).name, "the editor names your voice: " ..
    tostring(p.voiceButton and p.voiceButton:GetText()))
  press(K, p.voiceButton)
  check(shown(K.env.FantasyForceRpVoice) and K.ns.rpWizard.screen == 1, "its Voice button opens the wizard")
  K.env.FantasyForceRpVoice:Hide()

  -- per character: another character on the same account gets their own welcome too
  local Alt = mk("Vol Alt", { "Troll", "Troll" }, { db = K.db() })
  slash(Alt, "/rp")
  press(Alt, Alt.env.FantasyForceRpIcon)
  check(shown(Alt.env.FantasyForceRpVoice) and Alt.ns.rpWizard.screen == "welcome", "another character: their own welcome")
  Alt.env.FantasyForceRpVoice:Hide()
end

-- ------------------------------------------------- nothing of the game's --
-- A whole run, Try again and Keep: no global of the game's written (no slash command but our own either), nothing
-- tainted; one look only, its window the game's own frames.
do
  local B = mk("Vol Brightspear", { "Troll", "Troll" }, { charDB = { rpWizardSeen = true } })
  local Bw = B.ns.rpWizard
  local before = {}
  for k in pairs(B.env) do before[k] = true end
  slash(B, "/rp voice")
  local f = B.env.FantasyForceRpVoice
  check(Bw.LOOKS == nil and Bw.setLook == nil and B.env.SLASH_FANTASYFORCERPWIZLOOK1 == nil, "one look, no switch")
  check(f:GetWidth() == Bw.W and f:GetHeight() == Bw.H, "the window its page's size")
  for _ = 1, #Bw.QUESTIONS do answer(B, Bw.cards[1]) end
  check(Bw.screen == "result", "the result")
  local r = Bw.result
  check(shown(r.name) and shown(r.portrait) and shown(r.crest) and shown(r.toggle) and #r.voices == 13,
    "the name, portrait, crest, switch and every voice")
  tick(B, 1.5)
  check(f._scripts.OnUpdate == nil, "at rest: nothing redraws")
  press(B, r.again)
  check(Bw.screen == 1, "Try again, the first question")
  for _ = 1, #Bw.QUESTIONS do answer(B, Bw.cards[2]) end
  local v = Bw.voice
  press(B, r.keep)
  check(not shown(f) and B.env.FantasyForceCharDB.rpVoice.voice == v, "Keep keeps it")
  for k in pairs(B.env) do
    check(before[k] or tostring(k):find("^FantasyForce"), "a global of the game's written: " .. tostring(k))
  end
  check(#FakeGame.tainted(B) == 0, "nothing tainted")
end

-- ------------------------------------------- the floating icon after Keep --
-- The Director, 23 Dec: the /rp floating icon is up by default once the wizard is done. /rp or /rp hide still puts it
-- away, and it stays away: through a /reload, and when a voice is changed later.
do
  local I = mk("Zentabra Mossback", { "Troll", "Troll" })
  local Iw, db = I.ns.rpWizard, I.env.FantasyForceCharDB
  local function up(c) return shown(c.env.FantasyForceRpIcon) end
  local function finish(c)
    slash(c, "/rp voice")
    for _ = 1, #c.ns.rpWizard.QUESTIONS do answer(c, c.ns.rpWizard.cards[1]) end
    check(c.ns.rpWizard.screen == "result", "the result")
  end
  check(not up(I) and db.rpIcon == nil, "a new character: no icon yet, nothing chosen")
  finish(I)
  I.env.FantasyForceRpVoice:Hide()
  check(not up(I) and db.rpIcon == nil, "closed without Keep: still none")
  finish(I)
  press(I, Iw.result.keep)
  check(up(I) and db.rpIcon == true, "Keep: the icon is on the screen, and kept so")
  check(not I.ns.rpWheel.shown(), "the icon alone, no wheel opened by it")
  -- after a /reload too
  local R1 = mk("Zentabra Mossback", { "Troll", "Troll" }, { db = I.db(), charDB = db })
  check(up(R1), "there after a /reload")
  -- put away: it stays away
  slash(I, "/rp hide")
  check(not up(I) and db.rpIcon == false, "/rp hide puts it away")
  local R2 = mk("Zentabra Mossback", { "Troll", "Troll" }, { db = I.db(), charDB = db })
  check(not up(R2), "and it stays away after a /reload")
  finish(R2)
  press(R2, R2.ns.rpWizard.result.keep)
  check(not up(R2) and db.rpIcon == false, "a voice changed later doesn't bring back an icon put away")
  slash(R2, "/rp")
  check(up(R2) and db.rpIcon == true, "/rp does")
  slash(R2, "/rp")
  check(not up(R2) and db.rpIcon == false, "and /rp again puts it away")
  -- a voice kept before this build, the icon never touched: it shows after the wizard
  local O = mk("Rokhan Tidewalker", { "Troll", "Troll" }, { charDB = { rpVoice = { voice = "jovial" } } })
  check(not up(O), "an older character with a voice: as it was")
  finish(O)
  press(O, O.ns.rpWizard.result.keep)
  check(up(O), "a new voice: the icon with it")
  -- hidden before there was ever a voice: the first voice brings it up all the same
  local E = mk("Zalazane Umbra", { "Troll", "Troll" }, { charDB = { rpIcon = false } })
  finish(E)
  press(E, E.ns.rpWizard.result.keep)
  check(up(E), "the first voice: the icon is up")
  check(#FakeGame.tainted(I) == 0 and #FakeGame.tainted(R2) == 0 and #(I.blocked or {}) == 0, "nothing tainted or blocked")
end

-- ---------------------------------------------------------- a plain race --
do
  -- (R2 E-1/E-7: humans have their own words and accent now; a goblin is still plain)
  local H = mk("Brightly Goblin", { "Goblin", "Goblin" })
  slash(H, "/rp voice")
  local Hw = H.ns.rpWizard
  check(Hw.race == "plain", "a race without an accent: the plain words")
  for _ = 1, #Hw.QUESTIONS do answer(H, Hw.cards[1]) end
  check(Hw.screen == "result", "the result")
  check(not shown(Hw.result.toggle), "no Light or Thick without an accent")
  check(#FakeGame.tainted(H) == 0 and #FakeGame.tainted(Z) == 0, "nothing of the game's touched")
end

-- --------------------------------------- Character panel keybind on result screen --
do
  local K = mk("Rokhan Keybinder", { "Troll", "Troll" })
  slash(K, "/rp voice")
  local Kw = K.ns.rpWizard
  for _ = 1, #Kw.QUESTIONS do answer(K, Kw.cards[1]) end
  tick(K, 1.2)
  local r = Kw.result
  check(Kw.screen == "result", "wizard on result screen")
  check(r.charKeyRow ~= nil and r.charKey ~= nil and shown(r.charKeyRow), "Voice Wizard result shows Character panel key spot")
  check(r.charKeyLabel and r.charKeyLabel:GetText() == "Char key", "Char key label present")
  -- Geometry: zero overlap between r.charKeyRow, r.keep, r.keyRow, r.keyStatus, and r.voices
  local kL, kR, kT, kB = r.keep:GetLeft(), r.keep:GetRight(), r.keep:GetTop(), r.keep:GetBottom()
  local cL, cR, cT, cB = r.charKeyRow:GetLeft(), r.charKeyRow:GetRight(), r.charKeyRow:GetTop(), r.charKeyRow:GetBottom()
  local wL, wR = r.keyRow:GetLeft(), r.keyRow:GetRight()
  local v1T = r.voices[1]:GetTop()
  check(cT <= kB - 4, "charKeyRow sits cleanly below Keep (gap=" .. tostring(kB - cT) .. ")")
  check(cB >= v1T + 8, "charKeyRow clears voice icons row below (gap=" .. tostring(cB - v1T) .. ")")
  check(cL >= wR + 12, "charKeyRow clears Wheel key row to the left (gap=" .. tostring(cL - wR) .. ")")
  check(math.abs(cR - kR) <= 1, "charKeyRow right edge aligns with Keep")
  -- Clicking binds FANTASYFORCE_CHARPANEL via CharTabs.lua's shared C.pageBind, writes to r.keyStatus, syncs everywhere
  FakeGame.click(K, r.charKey)
  check(K.ns.rpPie.listening == r.charKey, "clicking r.charKey starts listening")
  check(r.charKey.text:GetText() == "Press a key", "r.charKey prompts Press a key")
  r.charKey._scripts.OnKeyDown(r.charKey, "F4")
  check(r.charKey.text:GetText() == "F4", "r.charKey displays F4 after binding: " .. tostring(r.charKey.text:GetText()))
  check(K.ns.char.pageKeyText() == "F4", "CharTabs pageKeyText reports F4")
  check(tostring(r.keyStatus:GetText()):find("F4", 1, true), "r.keyStatus shows bind feedback: " .. tostring(r.keyStatus:GetText()))
  -- quietKey() stops listening & clears r.keyStatus when leaving result (Try again) or closing wizard
  FakeGame.click(K, r.charKey)
  check(K.ns.rpPie.listening == r.charKey, "listening again before Try again")
  press(K, r.again)
  check(K.ns.rpPie.listening == nil, "Try again (quietKey) stops listening on r.charKey")
  check(r.keyStatus:GetText() == "", "Try again clears r.keyStatus")
  check(not shown(r.charKeyRow), "leaving result hides r.charKeyRow")
  check(#(K.blocked or {}) == 0 and #FakeGame.tainted(K) == 0, "Voice Wizard char key: zero blocked, zero taint")
end
