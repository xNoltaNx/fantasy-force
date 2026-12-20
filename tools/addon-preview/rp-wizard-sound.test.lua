-- The voice wizard's sounds (RpWizard.lua, RpSound.lua), on pretend characters (run by kos.test.ts): which sound plays
-- at which moment, the bags never the same take twice running, the rare pick now and then, the welcome's flourish laid
-- on its animation's beats, and nothing at all with the game's sound effects off. Every sound is PlaySoundFile on the
-- SFX channel (fakegame.lua counts them in client.soundFiles).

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

local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
-- the sounds played since mark (an index into c.soundFiles), as their file names: { "RpWizWelcome.ogg", ... }
local function heard(c, mark)
  local out = {}
  for i = mark + 1, #c.soundFiles do
    local s = c.soundFiles[i]
    check(s.channel == "SFX", "on the SFX channel: " .. tostring(s.path) .. " on " .. tostring(s.channel))
    check(s.path:sub(1, #MEDIA) == MEDIA, "the addon's own file: " .. tostring(s.path))
    out[#out + 1] = s.path:sub(#MEDIA + 1)
  end
  return out
end
local function one(c, mark, pattern, what)
  local got = heard(c, mark)
  check(#got == 1 and got[1]:match(pattern), what .. ": " .. (#got > 0 and table.concat(got, ", ") or "nothing"))
  return got[1]
end
local function none(c, mark, what)
  local got = heard(c, mark)
  check(#got == 0, what .. ", nothing plays: " .. table.concat(got, ", "))
end

-- ---------------------------------------------------------------- the welcome --
-- The icon pressed with no voice kept: the welcome's flourish, once, as it opens (and not the wheel's open: the
-- wheel doesn't open).
do
  local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" })
  slash(Z, "/rp")
  local mark = #Z.soundFiles
  press(Z, Z.env.FantasyForceRpIcon)
  one(Z, mark, "^RpWizWelcome%.ogg$", "the welcome opens with its flourish")
  mark = #Z.soundFiles
  tick(Z, 4)
  none(Z, mark, "while the welcome plays out and lives")
  -- Find my voice: its own sound as it's pressed; the first question eases in under it, quiet
  local Wz = Z.ns.rpWizard
  mark = #Z.soundFiles
  press(Z, Wz.welcome.go)
  one(Z, mark, "^RpWizBegin%.ogg$", "Find my voice")
  mark = #Z.soundFiles
  tick(Z, 1.5)
  check(Wz.screen == 1, "on the first question")
  none(Z, mark, "as the first question eases in")
  -- a card under the mouse, and its line in a bubble: nothing (the game's own buttons say nothing on hover)
  Wz.cards[2]._scripts.OnEnter(Wz.cards[2])
  tick(Z, 0.5)
  Wz.cards[2]._scripts.OnLeave(Wz.cards[2])
  none(Z, mark, "a card under the mouse")
  -- a card picked: one take from the pick's bag, as it's clicked
  press(Z, Wz.cards[3])
  one(Z, mark, "^RpWizPick[1-5]%.ogg$", "a card picked")
  -- the next question, and the voice so far along its foot: a quill's stroke as the line first draws, not before
  mark = #Z.soundFiles
  local so = Wz.view.soFar
  local drawnAt
  for k = 1, 90 do
    tick(Z, 1 / 60)
    if not drawnAt and Wz.screen == 2 and shown(so) and so:GetAlpha() > 0 then drawnAt = #Z.soundFiles - mark end
    if drawnAt and drawnAt == 0 then check(false, "the so-far line drew (frame " .. k .. ") with no sound") end
  end
  check(drawnAt, "the voice so far shows")
  one(Z, mark, "^RpWizSoFar[1-3]%.ogg$", "the voice so far, written")
  -- the last two answers; the result, the reward, on the frame it first draws
  press(Z, Wz.cards[1])
  tick(Z, 1.2)
  check(Wz.screen == 3, "on the third question")
  press(Z, Wz.cards[2])
  tick(Z, 1.2)
  check(Wz.screen == 4, "on the fourth question")
  press(Z, Wz.cards[3])
  tick(Z, 1.2)
  check(Wz.screen == 5, "on the last question")
  mark = #Z.soundFiles
  press(Z, Wz.cards[4])
  one(Z, mark, "^RpWizPick[1-5]%.ogg$", "the last card picked")
  mark = #Z.soundFiles
  local frames = 0
  while not (Wz.screen == "result" and Wz.result.frame:GetAlpha() > 0) and frames < 60 do
    none(Z, mark, "before the result's portrait shows")
    FakeGame.update(Z, 1 / 60)
    frames = frames + 1
  end
  check(Wz.screen == "result" and Wz.result.frame:GetAlpha() > 0, "the result's portrait shows")
  one(Z, mark, "^RpWizResult%.ogg$", "the result, on the frame its portrait first shows")
  -- its banner unrolls from that frame, and the voice's name lands on it with the choir's bloom, Wz.BANNER_T later
  local b = Wz.result.banner
  check(shown(b) and b:GetAlpha() > 0 and b.unrolled > 0 and b.unrolled < 0.2, "the banner starts unrolling with the sound: " .. tostring(b.unrolled))
  check(b.name:GetAlpha() == 0, "its name not yet")
  local landed, was
  for k = 1, 40 do
    was = b.unrolled
    FakeGame.update(Z, 1 / 60)
    check(b.unrolled >= was, "it unrolls down, never back")
    if not landed and b.name:GetAlpha() > 0 then
      landed = k / 60
      check(b.unrolled == 1, "unrolled whole as its name shows")
    end
  end
  check(landed and math.abs(landed - Wz.BANNER_T) <= 1 / 60 + 1e-6,
    string.format("the name lands %.3f s after the sound, with the choir: at %s", Wz.BANNER_T, tostring(landed)))
  mark = #Z.soundFiles
  tick(Z, 2)
  none(Z, mark, "while the result eases in and rests")
  -- Keep: sealed; the wheel opens after it with its own open, and no close for the wizard going
  press(Z, Wz.result.keep)
  local got = heard(Z, mark)
  check(#got == 2 and got[1] == "RpWizKeep.ogg" and got[2]:match("^RpOpen[1-5]%.ogg$"),
    "Keep, then the wheel's open: " .. table.concat(got, ", "))
  check(Z.ns.rpWheel.shown(), "the wheel is open")
  Z.ns.rpWheel.close(true)
end

-- ------------------------------------------------------ the welcome's beats --
-- The welcome's flourish is one file laid on its animation's beats (tools/make-rp-sound.mjs reads them from WEL), from
-- the frame the welcome opens, when its sound starts: the crest lands with its flare at 1.20 s, the seven voices land
-- in their slots with a glint at 1.34 to 2.00 s (0.11 apart), and the red button starts to show at 2.10 s. Each is
-- drawn on its beat or the frame after (a fade starts from nothing on its beat): within a frame, 1/60 s, of its sound.
do
  local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" })
  local Wz = Z.ns.rpWizard
  slash(Z, "/rp")
  press(Z, Z.env.FantasyForceRpIcon)
  local w = Wz.welcome
  local crest, faces, go = nil, {}, nil
  for k = 1, 180 do
    FakeGame.update(Z, 1 / 60)
    local t = k / 60
    if not crest and w.crest.flash:GetAlpha() > 0 then crest = t end
    for i, b in ipairs(w.faces) do if not faces[i] and b.flash:GetAlpha() > 0 then faces[i] = t end end
    if not go and w.go:GetAlpha() > 0 then go = t end
  end
  local function on(t, beat, what)
    check(t and t >= beat - 1e-6 and t <= beat + 1 / 60 + 1e-6,
      string.format("%s draws on its beat, %.3f s: at %s", what, beat, t and string.format("%.3f s", t) or "never"))
  end
  on(crest, 1.20, "the crest's flare")
  for i = 1, #w.faces do on(faces[i], 1.34 + (i - 1) * 0.055, "voice " .. i .. "'s glint") end
  check(#w.faces == 13, "thirteen voices: " .. #w.faces)
  on(go, 2.10, "the red button")
  Z.env.FantasyForceRpVoice:Hide()
end

-- ------------------------------------------------- the voice so far, written --
-- Its line writes in left to right as its quill is heard, as the game's quest text writes in (the font's alpha
-- gradient): it starts on the frame the quill starts and is written whole on the frame the pen lifts, Wz.WRITE_T later
-- (the Director, 17 Dec: the note writing 2.5 times longer, 1.1 s of pen), within a frame; its caption shows whole.
do
  local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" }, { charDB = { rpWizardSeen = true } })
  local Wz = Z.ns.rpWizard
  check(Wz.WRITE_T >= 1.05 and Wz.WRITE_T <= 1.25, "the line writes for 2.5 times the 0.49 s the quill was: " .. tostring(Wz.WRITE_T))
  slash(Z, "/rp voice")
  tick(Z, 1)
  press(Z, Wz.cards[4])
  local so, mark = Wz.view.soFar, #Z.soundFiles
  -- how much of the line shows written: 0 to 1, by its gradient's start over its letters
  local function written()
    local g = so.line._gradient
    if not g then return 1 end
    local n = #(so.line._text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    return math.min(1, g.start / math.max(1, n))
  end
  local heardAt, wholeAt, before
  for k = 1, 150 do
    FakeGame.update(Z, 1 / 60)
    local t = k / 60
    if Wz.screen == 2 and shown(so) and so:GetAlpha() > 0 then
      local w = written()
      if not heardAt then
        check(#Z.soundFiles > mark, "the line shows on the frame its quill starts, not before")
        heardAt = t
        check(w < 0.1, "it starts written from nothing: " .. w)
      else
        check(w >= before, "and writes on, left to right: " .. before .. " then " .. w)
      end
      if not wholeAt and w >= 1 then wholeAt = t end
      before = w
    end
  end
  one(Z, mark, "^RpWizSoFar[1-3]%.ogg$", "the voice so far's quill")
  check(heardAt and wholeAt, "the line written whole")
  check(math.abs((wholeAt - heardAt) - Wz.WRITE_T) <= 1 / 60 + 1e-6,
    string.format("written whole as the pen lifts, %.3f s after it starts: at %.3f s", Wz.WRITE_T, wholeAt - heardAt))
  check(so.caption:GetAlpha() > 0 and so.caption._gradient == nil, "its caption shows whole")
  check(Z.env.FantasyForceRpVoice._scripts.OnUpdate == nil, "then at rest, nothing redraws")
  Z.env.FantasyForceRpVoice:Hide()
end

-- --------------------------------------------------- closing, and the rest --
-- Closed without Keep (its X, Escape, the welcome's Later): the RP button's own close. /rp voice and the editor's Voice
-- button open it on a question: the button's own open. Try again, and a voice from the result's row.
do
  local K = mk("Kettle Brewgut", { "Troll", "Troll" })
  local Wz = K.ns.rpWizard
  slash(K, "/rp")
  for _, how in ipairs({ "x", "escape", "later" }) do
    press(K, K.env.FantasyForceRpIcon)
    tick(K, 3)
    local mark = #K.soundFiles
    if how == "x" then press(K, Wz.view.close)
    elseif how == "escape" then FakeGame.pressEscape(K)
    else press(K, Wz.welcome.later) end
    check(not shown(K.env.FantasyForceRpVoice), how .. " closes it")
    one(K, mark, "^RpClose[1-4]%.ogg$", "closed by " .. how)
  end
  local mark = #K.soundFiles
  slash(K, "/rp voice")
  check(Wz.screen == 1, "/rp voice: the first question")
  one(K, mark, "^RpOpen[1-5]%.ogg$", "/rp voice opens it")
  press(K, Wz.view.close)
  slash(K, "/rp edit")
  mark = #K.soundFiles
  press(K, K.ns.rp.edit.voiceButton)
  one(K, mark, "^RpOpen[1-5]%.ogg$", "the editor's Voice button opens it")
  for _ = 1, #Wz.QUESTIONS do press(K, Wz.cards[1]) tick(K, 1.2) end
  check(Wz.screen == "result", "the result")
  mark = #K.soundFiles
  press(K, Wz.result.voices[3])
  one(K, mark, "^RpWizPick[1-5]%.ogg$", "a voice from the row")
  mark = #K.soundFiles
  press(K, Wz.result.again)
  one(K, mark, "^RpWizAgain%.ogg$", "Try again")
  check(Wz.screen == 1, "back to the first question")
  K.env.FantasyForceRpVoice:Hide()
end

-- ------------------------------------------------------------------ the bags --
-- A card picked, eighty times over twenty runs: never the same take twice running, every take heard, the rare fifth
-- now and then (about one in four). The voice so far too, never the same stroke twice running.
do
  local B = mk("Vol Brightspear", { "Troll", "Troll" })
  local Wz = B.ns.rpWizard
  slash(B, "/rp voice")
  local picks, strokes = {}, {}
  for run = 1, 20 do
    for q = 1, #Wz.QUESTIONS do
      local mark = #B.soundFiles
      press(B, Wz.cards[(run + q) % 4 + 1])
      tick(B, 1.2)
      for _, f in ipairs(heard(B, mark)) do
        local p = f:match("^RpWizPick(%d)%.ogg$")
        local s = f:match("^RpWizSoFar(%d)%.ogg$")
        if p then picks[#picks + 1] = tonumber(p) end
        if s then strokes[#strokes + 1] = tonumber(s) end
      end
    end
    check(Wz.screen == "result", "run " .. run .. ": the result")
    press(B, Wz.result.again)
  end
  check(#picks == 100 and #strokes == 80, "a pick each answer, a stroke each so-far: " .. #picks .. ", " .. #strokes)
  local seen, rare = {}, 0
  for i, n in ipairs(picks) do
    if i > 1 then check(n ~= picks[i - 1], "never the same pick twice running: " .. table.concat(picks, " ")) end
    seen[n] = true
    if n == 5 then rare = rare + 1 end
  end
  for n = 1, 5 do check(seen[n], "pick take " .. n .. " heard") end
  check(rare >= 10 and rare <= 40, "the fifth is the rare one: " .. rare .. " of 100")
  for i, n in ipairs(strokes) do
    if i > 1 then check(n ~= strokes[i - 1], "never the same stroke twice running: " .. table.concat(strokes, " ")) end
  end
  B.env.FantasyForceRpVoice:Hide()
end

-- The RP button's open is one bag, the wheel's and the wizard's: never the same take twice running between them.
do
  local O = mk("Grukka Stonefist", { "Orc", "Orc" })
  O.env.FantasyForceCharDB.rpVoice = { voice = "grim" }
  slash(O, "/rp")
  local W, Wz = O.ns.rpWheel, O.ns.rpWizard
  local opens = {}
  for i = 1, 30 do
    local mark = #O.soundFiles
    if i % 2 == 0 then
      press(O, O.env.FantasyForceRpIcon)
      check(W.shown(), "the wheel opens")
      W.close(true)
    else
      slash(O, "/rp voice")
      O.env.FantasyForceRpVoice:Hide()
    end
    local got = heard(O, mark)
    local n = got[1] and got[1]:match("^RpOpen(%d)%.ogg$")
    check(n, "an open: " .. table.concat(got, ", "))
    opens[#opens + 1] = tonumber(n)
  end
  for i = 2, #opens do
    check(opens[i] ~= opens[i - 1], "one bag: never the same open twice running: " .. table.concat(opens, " "))
  end
end

-- ------------------------------------------------------------- sound off --
-- The game's sound effects off (Sound_EnableSFX), or all its sound (Sound_EnableAllSound): nothing plays, the wizard's
-- or the button's, all the way through.
do
  for _, cvar in ipairs({ "Sound_EnableSFX", "Sound_EnableAllSound" }) do
    local Q = mk("Quiet Mooncaller", { "Troll", "Troll" })
    local Wz = Q.ns.rpWizard
    Q.cvars[cvar] = "0"
    slash(Q, "/rp")
    local mark = #Q.soundFiles
    press(Q, Q.env.FantasyForceRpIcon)
    tick(Q, 4)
    press(Q, Wz.welcome.later)
    press(Q, Q.env.FantasyForceRpIcon)
    tick(Q, 4)
    press(Q, Wz.welcome.go)
    tick(Q, 1.2)
    for _ = 1, #Wz.QUESTIONS do press(Q, Wz.cards[2]) tick(Q, 1.2) end
    press(Q, Wz.result.voices[1])
    press(Q, Wz.result.again)
    for _ = 1, #Wz.QUESTIONS do press(Q, Wz.cards[3]) tick(Q, 1.2) end
    press(Q, Wz.result.keep)
    check(Q.ns.rpWheel.shown(), "kept: the wheel opens")
    press(Q, Q.env.FantasyForceRpIcon)
    tick(Q, 0.5)
    press(Q, Q.env.FantasyForceRpIcon)
    tick(Q, 0.5)
    none(Q, mark, cvar .. " off: the welcome, the questions, the result, Keep and the wheel")
  end
end
