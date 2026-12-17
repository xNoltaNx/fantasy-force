-- The voice wizard's welcome (RpWizard.lua), on pretend characters (run by kos.test.ts): the first time a character
-- opens the wheel, a welcome comes before the four questions. A painted Horde gathering place eases and drifts in,
-- embers rise off its fire, your name and race crest arrive, the seven voices flip into their slots one by one, and the
-- glue screens' red button (its glow breathing) goes on to the first question; Later closes it and opens the wheel.
-- Until a voice is kept, the wheel itself has a way back: a "Find your voice" slot that opens the welcome.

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
  check(Wz.view.header._text == "Welcome", "the header plate says Welcome: " .. tostring(Wz.view.header._text))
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
  for i, c in ipairs(Wz.cards) do check(shown(c), "card " .. i .. " shows") end
  check(not shown(w.scene) and not shown(w.go), "the welcome gone")
  f:Hide()
end

-- the wheel's "Find your voice" slot, when it's up (nil when not)
local function spotOf(c)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do
    if b.sit and b.sit.voiceSpot and shown(b) then return b end
  end
end
local function openWheel(c)
  c.ns.rpWheel.open()
  tick(c, 0.5)
end

-- ------------------------------------------------------------------- Later --
-- Later closes it as the window's X does (it won't open by itself again; the default voice stays), and opens the wheel.
do
  local K = mk("Kettle Brewgut", { "Troll", "Troll" })
  local Wz, V = K.ns.rpWizard, K.ns.RpVoices
  slash(K, "/rp")
  press(K, K.env.FantasyForceRpIcon)
  tick(K, 4)
  check(Wz.screen == "welcome", "a new character: the welcome")
  press(K, Wz.welcome.later)
  local c = K.env.FantasyForceCharDB
  check(not shown(K.env.FantasyForceRpVoice), "Later closes it")
  check(c.rpWizardSeen == true and c.rpVoice == nil, "as closing does: seen, nothing kept")
  check(K.ns.rp.who().voice == V.DEFAULT, "the default voice")
  check(K.ns.rpWheel.shown(), "and the wheel opens")
  tick(K, 0.5)
  -- until a voice is kept, the wheel has a way back: its Find your voice slot, in the wheel's own look
  local spot = spotOf(K)
  check(spot, "the wheel's Find your voice slot, after Later")
  check(spot.sit.label == "Find your voice", "named: " .. tostring(spot.sit.label))
  check(spot.icon._texture == "Interface\\AddOns\\FantasyForce\\Media\\" .. V.voice(V.DEFAULT).art, "wearing your voice's portrait: " ..
    tostring(spot.icon._texture))
  check(spot.glow:GetAlpha() > 0.3, "glowing gold, the mouse not on it: " .. spot.glow:GetAlpha())
  K.ns.rpWheel.close(true)
  tick(K, 0.3)
  -- the next open is the wheel, never the welcome by itself, and the slot is still there
  press(K, K.env.FantasyForceRpIcon)
  tick(K, 0.5)
  check(K.ns.rpWheel.shown() and not shown(K.env.FantasyForceRpVoice), "the next open is the wheel")
  spot = spotOf(K)
  check(spot, "still with its Find your voice slot")
  -- the slot: the welcome (no question yet); the wheel closes
  press(K, spot)
  check(shown(K.env.FantasyForceRpVoice) and Wz.screen == "welcome", "the slot opens the welcome: " .. tostring(Wz.screen))
  check(not K.ns.rpWheel.shown(), "and the wheel closes")
  -- closed with its X: the slot stays
  K.env.FantasyForceRpVoice:Hide()
  openWheel(K)
  check(spotOf(K), "closed, the slot stays")
  -- through to Keep: the wheel opens, the slot gone
  press(K, spotOf(K))
  tick(K, 4)
  press(K, Wz.welcome.go)
  for _ = 1, 60 do if Wz.screen == 1 then break end tick(K, 1 / 60) end
  for _ = 1, 4 do
    press(K, Wz.cards[1])
    tick(K, 0.9)
  end
  check(Wz.screen == "result", "four answers: the result")
  press(K, Wz.result.keep)
  check(c.rpVoice and c.rpVoice.voice == Wz.voice, "Keep keeps the voice")
  check(K.ns.rpWheel.shown(), "the wheel opens after Keep")
  tick(K, 0.5)
  check(not spotOf(K), "and its Find your voice slot is gone")
  K.ns.rpWheel.close(true)
  tick(K, 0.3)
  openWheel(K)
  check(not spotOf(K), "for good")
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
-- Your name and race are the game's (UnitName, UnitRace), never asked: the greeting, the crest, the race's words.
do
  for _, t in ipairs({ { "Mooka Hornhoof", { "Tauren", "Tauren" }, "a Tauren's words", { 0, 1 } },
    { "Grukka Stonefist", { "Orc", "Orc" }, "an Orc's words", { 3, 1 } },
    { "Sylas Mournwick", { "Undead", "Scourge" }, "the Forsaken's words", { 1, 1 } },
    { "Zephyra Windborne", { "Skyborne", "Skyborne" }, "the Skyborne's words", nil },
    { "Brightly Human", { "Human", "Human" }, nil, { 0, 0 } } }) do
    local c = mk(t[1], t[2])
    local Wz = c.ns.rpWizard
    slash(c, "/rp")
    press(c, c.env.FantasyForceRpIcon)
    tick(c, 4)
    local w = Wz.welcome
    check(w.name._text == t[1], "greeted by name: " .. tostring(w.name._text))
    local l1 = plain(w.line1._text)
    if t[3] then
      check(l1:find(t[3], 1, true), t[2][1] .. ": in " .. t[3] .. ": " .. l1)
    else
      check(not l1:find("words", 1, true), t[2][1] .. ": no race's words for a race without its own: " .. l1)
    end
    check(l1:find("wheel", 1, true) and l1:find("voice", 1, true), "what RP lines does: " .. l1)
    check(plain(w.line2._text) == "Four questions find that voice.", "and what the questions are for: " .. plain(w.line2._text))
    if t[4] then
      local tc = w.crest.face._texCoord
      check(shown(w.crest) and w.crest.face._texture:find("CHARACTERCREATE%-RACESROUND"), t[2][1] .. ": the race's crest")
      check(math.abs(tc[1] - t[4][1] * 0.125) < 1e-6 and math.abs(tc[3] - t[4][2] * 0.25) < 1e-6, t[2][1] .. ": its own face on the sheet")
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
-- The welcome, its voices' lines, the red button, Later and the wheel's slot: no global of the game's written, nothing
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
  tick(B, 0.5)
  press(B, spotOf(B))
  tick(B, 4)
  press(B, Bw.welcome.go)
  tick(B, 1)
  for _ = 1, 4 do press(B, Bw.cards[2]) tick(B, 0.9) end
  press(B, Bw.result.keep)
  for k in pairs(B.env) do
    check(before[k] or tostring(k):find("^FantasyForce"), "a global of the game's written: " .. tostring(k))
  end
  check(#FakeGame.tainted(B) == 0, "nothing tainted: " .. table.concat(FakeGame.tainted(B), "; "))
end
