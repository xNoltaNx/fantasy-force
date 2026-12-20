-- The voice wizard's welcome (RpWizard.lua), on pretend characters (run by kos.test.ts): until a character keeps a
-- voice, pressing the RP icon opens a welcome before the four questions, every time. A painted Horde gathering place
-- eases and drifts in, embers rise off its fire, your name and race crest arrive, the seven voices flip into their
-- slots one by one, and the glue screens' red button (its glow breathing) goes on to the first question; Later closes
-- it (as its X and Escape do) without opening the wheel. After Keep, the wheel opens with only situations.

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
-- ticks until the wizard shows screen (at most two seconds)
local function reach(c, Wz, screen)
  for _ = 1, 120 do
    if Wz.screen == screen then return true end
    FakeGame.update(c, 1 / 60)
  end
  return Wz.screen == screen
end
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- ---------------------------------------------------------- the first open --
-- The first time a character opens the wheel: the welcome, before any question. Its red button goes on to the first.
do
  local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" })
  local Wz = Z.ns.rpWizard
  slash(Z, "/rp")
  press(Z, Z.env.FantasyForceRpIcon)
  local f = Z.env.FantasyForceRpVoice
  check(shown(f), "the first open of the wheel opens the wizard")
  check(not Z.ns.rpWheel.shown(), "and not the wheel")
  check(Wz.screen == "welcome", "on its welcome, before any question: " .. tostring(Wz.screen))
  local w = Wz.welcome
  -- a banner across its top (the Director, 17 Dec: "a banner that clearly shows it's the RP character wizard"), in
  -- place of the header plate: the wizard's name big, and under it, plainly, that this is your roleplay character
  check(w.banner and shown(w.banner) and w.banner.name._text == "Fireside Tales", "the wizard's name on its banner: " ..
    tostring(w.banner and w.banner.name._text))
  check(w.banner.sub._text == "Roleplay Character", "and plainly what it is: " .. tostring(w.banner.sub._text))
  check(not shown(Wz.view.header) and not shown(Wz.view.plate), "the banner in place of the header plate")
  for _, t in ipairs(w.banner.cloth) do
    check(t._texture == "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Banner", "character creation's own banner")
  end
  -- it unrolls as the welcome opens, and its name lands before yours comes: one big word at a time
  local titled, named
  for k = 1, 90 do
    FakeGame.update(Z, 1 / 60)
    if not titled and w.banner.name:GetAlpha() > 0 then titled = k / 60 end
    if not named and w.nameF:GetAlpha() > 0 then named = k / 60 end
  end
  check(titled and named and titled < named, "the title lands before your name comes: " .. tostring(titled) .. ", " .. tostring(named))
  for i, c in ipairs(Wz.cards) do check(not shown(c), "no question's card yet: " .. i) end
  check(not shown(Wz.title), "no question's title yet")
  tick(Z, 5)
  check(shown(w.scene) and shown(w.go) and shown(w.later) and shown(w.name), "the painting, the name, the red button and Later")
  check(w.go.label._text == "Find my voice", "the red button: " .. tostring(w.go.label._text))
  check(w.later.label._text == "Later", "and a quiet Later: " .. tostring(w.later.label._text))
  -- the red button: the first question, easing in
  press(Z, w.go)
  check(reach(Z, Wz, 1),"the red button goes on to the first question: " .. tostring(Wz.screen))
  check(Wz.title._text == Wz.QUESTIONS[1].title and Wz.view.header._text == "Your Voice", "question 1, under Your Voice")
  check(shown(Wz.view.header) and shown(Wz.view.plate) and not shown(w.banner), "the header plate back, the banner gone")
  for i, c in ipairs(Wz.cards) do check(shown(c), "card " .. i .. " shows") end
  check(not shown(w.scene) and not shown(w.go), "the welcome gone")
  f:Hide()
end

-- checks that an open wheel holds only situations, with no "Find your voice" slot anywhere
local function onlySituations(c, label)
  local W = c.ns.rpWheel
  check(c.ns.rp.voiceSpot == nil and W.SPOT_GLOW == nil, label .. ": no voiceSpot or SPOT_GLOW")
  -- (those that only speak are in Talk's bubble: RpPieTalk.lua)
  local n = 0
  for _, s in ipairs(W.list) do n = n + (s.talk and #s.items or 1) end
  check(n == #c.ns.rp.list(), label .. ": only situations (" .. n .. " vs " .. #c.ns.rp.list() .. ")")
  for _, b in ipairs(W.slices or {}) do
    if b.sit then
      check(not b.sit.voiceSpot and b.sit.key ~= "findvoice" and b.sit.label ~= "Find your voice",
        label .. ": no Find your voice slot: " .. tostring(b.sit.label))
    end
  end
end

-- ----------------------------------------- until a voice is kept, and Later --
-- With no voice kept, every icon press opens the welcome and never the wheel — after Later, after X, after Escape,
-- and even if an older save has rpWizardSeen. Later just closes it. After Keep, the wheel opens with only situations.
do
  local K = mk("Kettle Brewgut", { "Troll", "Troll" })
  local Wz, V = K.ns.rpWizard, K.ns.RpVoices
  local c = K.env.FantasyForceCharDB
  slash(K, "/rp")
  press(K, K.env.FantasyForceRpIcon)
  tick(K, 4)
  check(Wz.screen == "welcome" and not K.ns.rpWheel.shown(), "a new character: the welcome, no wheel")
  -- Later: closes without opening the wheel
  press(K, Wz.welcome.later)
  check(not shown(K.env.FantasyForceRpVoice), "Later closes it")
  check(not K.ns.rpWheel.shown(), "Later does not open the wheel")
  check(c.rpVoice == nil and K.ns.rp.who().voice == V.DEFAULT, "nothing kept: the default voice")
  -- next icon press after Later: the welcome again, no wheel
  press(K, K.env.FantasyForceRpIcon)
  check(shown(K.env.FantasyForceRpVoice) and Wz.screen == "welcome" and not K.ns.rpWheel.shown(),
    "after Later, the icon opens the welcome again")
  -- closed with X: no wheel, and the next press brings the welcome back
  press(K, Wz.view.close)
  check(not shown(K.env.FantasyForceRpVoice) and not K.ns.rpWheel.shown(), "X closes without opening the wheel")
  press(K, K.env.FantasyForceRpIcon)
  check(shown(K.env.FantasyForceRpVoice) and Wz.screen == "welcome" and not K.ns.rpWheel.shown(),
    "after X, the icon opens the welcome again")
  -- closed with Escape: no wheel, and the next press brings the welcome back
  check(FakeGame.pressEscape(K), "Escape is taken by the welcome")
  check(not shown(K.env.FantasyForceRpVoice) and not K.ns.rpWheel.shown(), "Escape closes without opening the wheel")
  -- even an older save with rpWizardSeen still gets the welcome when no voice is kept
  c.rpWizardSeen = true
  press(K, K.env.FantasyForceRpIcon)
  check(shown(K.env.FantasyForceRpVoice) and Wz.screen == "welcome" and not K.ns.rpWheel.shown(),
    "after Escape (and with rpWizardSeen), the icon opens the welcome again")
  -- right-click on the icon still opens the editor, unchanged
  press(K, Wz.welcome.later)
  press(K, K.env.FantasyForceRpIcon, "RightButton")
  check(shown(K.ns.rp.edit and K.ns.rp.edit.frame) and not shown(K.env.FantasyForceRpVoice),
    "right-click still opens the editor")
  K.ns.rp.edit.frame:Hide()
  -- through to Keep: the wheel opens with only situations
  press(K, K.env.FantasyForceRpIcon)
  tick(K, 4)
  press(K, Wz.welcome.go)
  check(reach(K, Wz, 1), "Find my voice goes to question 1")
  for _ = 1, #Wz.QUESTIONS do
    press(K, Wz.cards[1])
    tick(K, 0.9)
  end
  check(Wz.screen == "result", "four answers: the result")
  press(K, Wz.result.keep)
  check(c.rpVoice and c.rpVoice.voice == Wz.voice, "Keep keeps the voice")
  check(K.ns.rpWheel.shown(), "the wheel opens after Keep")
  tick(K, 0.5)
  onlySituations(K, "after Keep")
  K.ns.rpWheel.close(true)
  tick(K, 0.3)
  -- next icon press after Keep: opens the wheel directly, still only situations
  press(K, K.env.FantasyForceRpIcon)
  tick(K, 0.5)
  check(K.ns.rpWheel.shown() and not shown(K.env.FantasyForceRpVoice), "after Keep, the icon opens the wheel")
  onlySituations(K, "on later opens")
  K.ns.rpWheel.close(true)
end

-- ------------------------------------------------- the Voice button, /rp voice --
-- They go straight to the first question: the welcome is the wheel's.
do
  local O = mk("Grukka Stonefist", { "Orc", "Orc" })
  local Ow = O.ns.rpWizard
  slash(O, "/rp voice")
  check(shown(O.env.FantasyForceRpVoice) and Ow.screen == 1, "/rp voice: the first question, no welcome: " .. tostring(Ow.screen))
  check(Ow.view.header._text == "Your Voice", "under Your Voice")
  O.env.FantasyForceRpVoice:Hide()
  slash(O, "/rp edit")
  press(O, O.ns.rp.edit.voiceButton)
  check(shown(O.env.FantasyForceRpVoice) and Ow.screen == 1, "the editor's Voice button: the first question: " .. tostring(Ow.screen))
  O.env.FantasyForceRpVoice:Hide()
end

-- ------------------------------------------------------- what the game knows --
-- Your name and race are the game's (UnitName, UnitRace), never asked: the greeting, the crest, and what it's for in
-- warm, plain words with your name in them (the Director, 17 Dec, of the line before: "this line needs work it's robot
-- speak"): no colons, no race's words.
do
  for _, t in ipairs({ { "Mooka Hornhoof", { "Tauren", "Tauren" }, { 0, 1 } },
    { "Grukka Stonefist", { "Orc", "Orc" }, { 3, 1 } },
    { "Sylas Mournwick", { "Undead", "Scourge" }, { 1, 1 } },
    { "Zephyra Windborne", { "Skyborne", "Skyborne" }, nil },
    { "Brightly Human", { "Human", "Human" }, { 0, 0 } } }) do
    local c = mk(t[1], t[2])
    local Wz = c.ns.rpWizard
    slash(c, "/rp")
    press(c, c.env.FantasyForceRpIcon)
    tick(c, 4)
    local w = Wz.welcome
    check(w.name._text == t[1], "greeted by name: " .. tostring(w.name._text))
    local l1, l2 = plain(w.line1._text), plain(w.line2._text)
    check(l1 == "Answer five questions by the fire.", "what the questions are: " .. l1)
    check(l2 == "Then every press of your RP wheel speaks in " .. t[1] .. "'s voice.", "and what they're for: " .. l2)
    for _, l in ipairs({ l1, l2 }) do
      check(not l:find(":", 1, true) and not l:find("words", 1, true), "plain, no colons, no race's words: " .. l)
    end
    if t[3] then
      local tc = w.crest.face._texCoord
      check(shown(w.crest) and w.crest.face._texture:find("CHARACTERCREATE%-RACESROUND"), t[2][1] .. ": the race's crest")
      check(math.abs(tc[1] - t[3][1] * 0.125) < 1e-6 and math.abs(tc[3] - t[3][2] * 0.25) < 1e-6, t[2][1] .. ": its own face on the sheet")
    else
      check(not shown(w.crest), t[2][1] .. ": no crest on the sheet, none shown")
    end
    c.env.FantasyForceRpVoice:Hide()
  end
end

-- ------------------------------------------------------------- the moment --
-- It opens like a moment: the painting fades in as it drifts into place, the crest arrives, the voices flip into their
-- slots one by one (each landing with a glint), then the words and the button. While it's open, embers rise and the
-- button's glow breathes, made of the textures it already has; closed or left for a question, it all stops.
do
  local M = mk("Zuljin Ashtusk", { "Troll", "Troll" })
  local Wz = M.ns.rpWizard
  local f
  slash(M, "/rp")
  press(M, M.env.FantasyForceRpIcon)
  f = M.env.FantasyForceRpVoice
  local w, T = Wz.welcome, Wz.WELCOME
  local function span() local tc = w.scene._texCoord return tc[2] - tc[1] end
  tick(M, 1 / 60)
  check(w.stage:GetAlpha() > 0 and w.stage:GetAlpha() < 0.5, "the painting fades in: " .. w.stage:GetAlpha())
  check(span() < 0.95, "from nearer: it drifts out into place: " .. span())
  check(w.crest:GetAlpha() == 0 and w.go:GetAlpha() == 0, "the crest and the button wait their turn")
  for i, b in ipairs(w.faces) do check(b:GetAlpha() == 0, "voice " .. i .. " waits") end
  -- the crest arrives after the painting has begun, with the cooldown flare
  tick(M, T.crestAt + 0.6)
  check(w.crest:GetAlpha() == 1 and w.crest.landed and w.crest.flash:GetAlpha() > 0, "the crest arrives, flaring: " ..
    w.crest:GetAlpha() .. " " .. tostring(w.crest.landed) .. " " .. w.crest.flash:GetAlpha())
  -- the voices flip in one by one, the first before the last, each landing with a glint
  local first, last = w.faces[1], w.faces[#w.faces]
  local t0 = T.crestAt + 0.6 + 1 / 60
  tick(M, T.facesAt + T.flipT + 0.06 - t0)
  check(first.landed and first.flash:GetAlpha() > 0, "the first voice is in its slot, with a glint")
  check(not last.landed and last:GetAlpha() < 1, "the last still to come")
  local midFlip = false
  for _ = 1, 60 do
    tick(M, 1 / 60)
    if last.p > 0.1 and last.p < 0.8 and last.icon._w < T.faces.size * 0.95 then midFlip = true end
  end
  check(midFlip, "a voice flips into its slot: narrow, then its full width")
  check(last.landed and last.icon._w == T.faces.size, "all seven in: " .. tostring(last.icon._w))
  -- then the words and the button; the drift settles
  tick(M, 2)
  check(w.go:GetAlpha() == 1 and w.later:GetAlpha() == 1, "the button and Later in")
  check(math.abs(span() - 1) < 1e-9, "the painting at rest, its whole width shown: " .. span() .. " at " .. w.t)
  -- open, it lives: embers rise and the button's glow breathes, on the textures it has
  check(f._scripts.OnUpdate ~= nil, "while it's open, its one OnUpdate runs")
  local made = M.nextId
  local glow, lit, moved = {}, 0, false
  local e = w.embers[1]
  for k = 1, 150 do
    local x1 = e.tex._points[1] and e.tex._points[1].x
    local y1 = e.tex._points[1] and e.tex._points[1].y
    tick(M, 1 / 60)
    local p = e.tex._points[1]
    if p and (p.x ~= x1 or p.y ~= y1) then moved = true end
    glow[#glow + 1] = w.go.halo:GetAlpha()
    for _, em in ipairs(w.embers) do if em.tex:GetAlpha() > 0.05 then lit = lit + 1 end end
  end
  check(moved, "an ember moves")
  check(lit > 150, "embers glow over the fire: " .. lit)
  local lo, hi = 1, 0
  for _, a in ipairs(glow) do lo, hi = math.min(lo, a), math.max(hi, a) end
  check(hi - lo > 0.3, "the red button's glow breathes: " .. lo .. " to " .. hi)
  check(M.nextId == made, "nothing made while it runs: " .. (M.nextId - made))
  -- a voice under the mouse: a glint, a lift, and a line in its voice over it
  local grim
  for _, b in ipairs(w.faces) do if b.voice == "grim" then grim = b end end
  grim._scripts.OnEnter(grim)
  tick(M, 1 / 60)
  check(grim.flash:GetAlpha() > 0, "a glint")
  tick(M, 0.4)
  check(grim.lift == 1 and grim.glow:GetAlpha() > 0.5, "lifted and glowing")
  local said = plain(grim.bubble.text._text)
  check(grim.bubble:GetAlpha() == 1 and said ~= "", "a line in a bubble: " .. said)
  local found = false
  local V, R = M.ns.RpVoices, M.ns.RpLines
  for _, s in ipairs(V.build({ voice = "grim", race = "troll", strength = "light", class = "MAGE", raceName = "Troll", flair = true })) do
    for _, l in ipairs(s.lines) do
      local act, sp = R.split(l)
      if sp and said == (act and ("Zuljin Ashtusk " .. act .. " ") or "") .. '"' .. sp .. '"' then found = true end
    end
  end
  check(found, "in Grim's voice, a Troll's words: " .. said)
  grim._scripts.OnLeave(grim)
  tick(M, 0.4)
  check(grim.bubble:GetAlpha() == 0 and grim.lift == 0, "off it, the line fades")
  -- closed: it all stops
  f:Hide()
  check(f._scripts.OnUpdate == nil, "closed, nothing runs")
  -- on to a question: the welcome's life stops there too
  M.ns.rp.openWelcome(nil)
  tick(M, 4)
  press(M, w.go)
  tick(M, 1.5)
  check(Wz.screen == 1 and f._scripts.OnUpdate == nil, "on the first question at rest, nothing redraws")
  f:Hide()
end

-- ------------------------------------------------- nothing of the game's --
-- The welcome, its voices' lines, the red button, Later, X and Escape: no global of the game's written, nothing
-- tainted.
do
  local B = mk("Vol Brightspear", { "Troll", "Troll" })
  local Bw = B.ns.rpWizard
  local before = {}
  for k in pairs(B.env) do before[k] = true end
  slash(B, "/rp")
  press(B, B.env.FantasyForceRpIcon)
  tick(B, 4)
  for _, b in ipairs(Bw.welcome.faces) do b._scripts.OnEnter(b) tick(B, 0.2) b._scripts.OnLeave(b) end
  press(B, Bw.welcome.later)
  press(B, B.env.FantasyForceRpIcon)
  press(B, Bw.view.close)
  press(B, B.env.FantasyForceRpIcon)
  FakeGame.pressEscape(B)
  press(B, B.env.FantasyForceRpIcon)
  tick(B, 4)
  press(B, Bw.welcome.go)
  tick(B, 1)
  for _ = 1, #Bw.QUESTIONS do press(B, Bw.cards[2]) tick(B, 0.9) end
  press(B, Bw.result.keep)
  for k in pairs(B.env) do
    check(before[k] or tostring(k):find("^FantasyForce"), "a global of the game's written: " .. tostring(k))
  end
  check(#FakeGame.tainted(B) == 0, "nothing tainted: " .. table.concat(FakeGame.tainted(B), "; "))
end
