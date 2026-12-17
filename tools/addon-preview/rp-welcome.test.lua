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
