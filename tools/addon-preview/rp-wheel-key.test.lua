-- The RP wheel's key in more than one place (RpPie.lua's key spots), on pretend characters (run by kos.test.ts): the
-- editor's Wheel key, the voice wizard's last screen and the FF window's Options (the Director, 18 Dec: "let's make it
-- so players can change their rp wheel key at the end of the wizard if desired and make it easy from the ff addon").
-- Each parent its own spot; every spot shows the key wherever it changed (another spot, the game's Key Bindings, the
-- login default); one waits for a key at a time, and only it takes the keyboard, only while it waits.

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

local COMMAND = "CLICK FantasyForceRpPie:LeftButton"

local function mk(name, extra)
  local opts = { name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" } }, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  local beforeLogin = extra and extra.beforeLogin
  for k, v in pairs(extra or {}) do if k ~= "beforeLogin" then opts[k] = v end end
  local c = FakeGame.newClient(opts)
  if beforeLogin then beforeLogin(c) end
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function shown(f) return f and f:IsVisible() and true or false end
local function press(c, f, button)
  if f._scripts.OnMouseDown then f._scripts.OnMouseDown(f, button or "LeftButton") end
  if f._scripts.OnMouseUp then f._scripts.OnMouseUp(f, button or "LeftButton") end
  FakeGame.click(c, f, button or "LeftButton")
end
local function takers(c)
  local out = {}
  for _, f in ipairs(c.keyboardTakers()) do out[#out + 1] = f end
  return out
end
local function key(c) return (c.env.GetBindingKey(COMMAND)) end

-- --------------------------------------------------------- a spot a parent --
-- rp.pieKeySpot(parent, x, y, width) gives each parent its own spot (the character page may make one on a tab of its
-- own): the same parent again, the same spot. Every spot shows the key; one set anywhere shows in all.
do
  local A = mk("Kettle Twospots")
  local rp, env = A.ns.rp, A.env
  local one = env.CreateFrame("Frame", nil, env.UIParent)
  local two = env.CreateFrame("Frame", nil, env.UIParent)
  local s1 = rp.pieKeySpot(one, 8, -8, 160)
  local s2 = rp.pieKeySpot(two, 8, -8, 160)
  check(s1 and s2 and s1 ~= s2, "two parents, two spots")
  check(rp.pieKeySpot(one, 8, -8, 160) == s1, "the same parent again: its own spot, not another")
  check(s1:GetText() == "T" and s2:GetText() == "T", "both show the login default T: "
    .. tostring(s1:GetText()) .. ", " .. tostring(s2:GetText()))
  check(#takers(A) == 0 and not s1._scripts.OnKeyDown and not s2._scripts.OnKeyDown,
    "at rest neither has a key script or the keyboard")
  -- one waits at a time: a click on the second stops the first
  press(A, s1)
  check(s1:GetText() == "Press a key" and takers(A)[1] == s1 and #takers(A) == 1, "the first waits, and alone takes keys")
  press(A, s2)
  check(s2:GetText() == "Press a key" and s1:GetText() == "T", "a click on the second: it waits, the first stops")
  check(#takers(A) == 1 and takers(A)[1] == s2 and not s1._scripts.OnKeyDown and not s1:IsKeyboardEnabled(),
    "only the second takes keys")
  FakeGame.keyDown(A, "G")
  check(key(A) == "G", "the key pressed holds the wheel: " .. tostring(key(A)))
  check(s1:GetText() == "G" and s2:GetText() == "G", "both spots show it: " .. tostring(s1:GetText()) .. ", " .. tostring(s2:GetText()))
  check(#takers(A) == 0, "and nothing takes keys")
  -- set in the game's Key Bindings: every spot follows
  env.SetBinding("G")
  env.SetBinding("R", COMMAND)
  env.SaveBindings(2)
  check(s1:GetText() == "R" and s2:GetText() == "R", "the game's Key Bindings: both show R")
  -- a fight starting while one waits: it stops
  press(A, s1)
  FakeGame.enterCombat(A)
  check(#takers(A) == 0 and s1:GetText() == "R", "a fight starting: it stops waiting")
  press(A, s2)
  check(#takers(A) == 0 and s2:GetText() == "R", "in a fight a spot doesn't wait")
  FakeGame.leaveCombat(A)
  -- hidden while it waits (its window closed): it stops
  press(A, s1)
  s1:Hide()
  check(#takers(A) == 0 and not s1._scripts.OnKeyDown, "hidden while waiting: it stops")
  s1:Show()
  check(s1:GetText() == "R", "shown again, it shows the key")
  check(#FakeGame.tainted(A) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(A), "; "))
end

-- the login default shows in every spot made before it (in a fight at login: right after it)
do
  local F = mk("Kettle Fightlogin", { beforeLogin = function(c) c.combat = true end })
  local rp, env = F.ns.rp, F.env
  local s1 = rp.pieKeySpot(env.CreateFrame("Frame", nil, env.UIParent), 8, -8, 160)
  local s2 = rp.pieKeySpot(env.CreateFrame("Frame", nil, env.UIParent), 8, -8, 160)
  check(s1:GetText() == "None" and s2:GetText() == "None", "no key yet in the fight")
  FakeGame.leaveCombat(F)
  check(key(F) == "T" and s1:GetText() == "T" and s2:GetText() == "T", "the default after it: every spot shows T")
end

-- ------------------------------------------------------ the wizard's last screen --
-- The result shows the wheel's key under the accent's switch, in the wizard's own frames: "Wheel key [ T ]". It's
-- there if wanted: Keep does what it did, the key untouched. A click waits for a key (the cap says so, a line under it
-- says how); the key pressed holds the wheel, said on that line, the wizard staying on the result; Escape clears it.
-- Left (Try again) or closed while it waits: it stops.
local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function rect(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return { l = l, r = l + w, b = b, t = b + h }
end
local function apart(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.r <= z.l or z.r <= a.l or a.t <= z.b or z.t <= a.b, what .. ": " .. string.format(
    "%.0f..%.0f, %.0f..%.0f against %.0f..%.0f, %.0f..%.0f", a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end
local function within(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.l >= z.l and a.r <= z.r and a.b >= z.b and a.t <= z.t, what)
end
local function result(c, voice)
  local Wz = c.ns.rpWizard
  c.ns.rp.openWizard()
  Wz.voice = voice or "jovial"
  Wz.go("result")
  tick(c, 1.5)
  return Wz.result
end

do
  local W = mk("Kettle Wizardkey")
  local rp, Wz = W.ns.rp, W.ns.rpWizard
  local r = result(W)
  local k = r.key
  check(k and shown(k), "the result has a wheel key")
  check(k:GetText() == "T", "showing the key: " .. tostring(k:GetText()))
  check(r.keyLabel and shown(r.keyLabel) and r.keyLabel._text == "Wheel key", "named Wheel key: " .. tostring(r.keyLabel and r.keyLabel._text))
  check(k.track and k.track._texture == Wz.GAME.plaque, "on the game's plaque, as the accent's switch")
  -- in the window, clear of the rest of the result
  local inner = W.env.CreateFrame("Frame", nil, Wz.frame)
  inner:SetPoint("TOPLEFT", Wz.frame, "TOPLEFT", 16, -16)
  inner:SetPoint("BOTTOMRIGHT", Wz.frame, "BOTTOMRIGHT", -16, 16)
  within(W, k, inner, "the key inside the window's edge")
  within(W, r.keyLabel, inner, "its name inside the window's edge")
  for name, f in pairs({ keep = r.keep, switch = r.toggle, accent = r.accent, parchment = r.side, again = r.again,
    portrait = r.frame }) do
    apart(W, k, f, "the key clear of " .. name)
    apart(W, r.keyLabel, f, "its name clear of " .. name)
  end
  for i, v in ipairs(r.voices) do
    apart(W, k, v, "the key clear of voice " .. i)
    apart(W, r.keyStatus, v, "its line clear of voice " .. i)
  end
  check(rect(W, k).t < rect(W, r.toggle).b and math.abs(rect(W, k).l - rect(W, r.toggle).l) < 1,
    "under the accent's switch, lined up with it")
  -- at rest it takes no keys
  check(#takers(W) == 0 and not k._scripts.OnKeyDown, "at rest it takes no keys")
  -- a click: it waits, and says how
  press(W, k)
  check(k:GetText() == "Press a key" and #takers(W) == 1 and takers(W)[1] == k, "a click: it waits, alone taking keys")
  check(shown(r.keyStatus) and (r.keyStatus._text or "") ~= "", "a line under it says how: " .. tostring(r.keyStatus._text))
  FakeGame.keyDown(W, "K")
  check(key(W) == "K" and k:GetText() == "K", "K holds the wheel: " .. tostring(key(W)))
  check(r.keyStatus._text:find("K", 1, true) and r.keyStatus._text:find("holds", 1, true), "said on its line: " .. r.keyStatus._text)
  check(#takers(W) == 0, "and it lets go of the keyboard")
  check(shown(Wz.frame) and Wz.screen == "result", "the wizard stays on the result")
  -- Escape clears it, the wizard staying
  press(W, k)
  check(FakeGame.pressEscape(W), "Escape is taken")
  check(key(W) == nil and k:GetText() == "None", "Escape clears the key")
  check(shown(Wz.frame), "the wizard stays open")
  -- in a fight: a line why not, on the wizard
  FakeGame.enterCombat(W)
  press(W, k)
  check(#takers(W) == 0 and r.keyStatus._text:find("fight", 1, true), "in a fight: why not, on its line: " .. r.keyStatus._text)
  FakeGame.leaveCombat(W)
  -- closed while it waits: it stops; open again, the key as it is and the line clear
  press(W, k)
  Wz.frame:Hide()
  check(#takers(W) == 0, "closed while waiting: it stops")
  W.env.SetBinding("T", COMMAND)
  W.env.SaveBindings(2)
  r = result(W, "grim")
  check(r.key == k and k:GetText() == "T" and (r.keyStatus._text or "") == "", "open again: the key, no old line")
  -- Try again while it waits: it stops
  press(W, k)
  press(W, r.again)
  check(#takers(W) == 0, "Try again while it waits: it stops")
  r = result(W, "grim")
  -- Keep is what it was: the voice kept, the wizard closed, the key as it is
  press(W, r.keep)
  check(not shown(Wz.frame) and rp.charDB().rpVoice.voice == "grim", "Keep keeps the voice and closes")
  check(key(W) == "T", "Keep leaves the key as it is")
  check(#FakeGame.tainted(W) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(W), "; "))
end

-- --------------------------------------------------------- the FF window's Options --
-- A Roleplay section after Accent, beside Force Favors (the page fits the window with both More open): your voice
-- with Change voice (the wizard), and the Wheel key spot, its lines on the page's footer.
do
  local O = mk("Kettle Options")
  local rp, panel, Wz = O.ns.rp, O.ns.ff.panel, O.ns.rpWizard
  O.slash("options")
  local o = panel.options
  local sec = o.roleplaySection
  check(sec and shown(sec) and sec.title and sec.title._text == "Roleplay", "a Roleplay section")
  check(rect(O, sec).t < rect(O, o.chatSection).b, "after Chat")
  check(math.abs(rect(O, o.favorsSection).t - rect(O, sec).t) < 1 and rect(O, o.favorsSection).l > rect(O, sec).r,
    "Force Favors beside it")
  -- your voice, and Change voice
  check(o.voice._text == "Voice: Jovial", "your voice: " .. tostring(o.voice._text))
  check(o.changeVoice:GetText() == "Change voice", "and Change voice")
  within(O, o.voice, sec, "the voice in its section")
  within(O, o.changeVoice, sec, "Change voice in its section")
  press(O, o.changeVoice)
  check(shown(Wz.frame) and Wz.screen == 1, "Change voice: the wizard, on its first question")
  Wz.voice = "grim"
  Wz.go("result")
  tick(O, 1.5)
  press(O, Wz.result.keep)
  check(o.voice._text == "Voice: Grim", "a voice kept: Options shows it: " .. tostring(o.voice._text))
  -- the wheel key
  local k = o.wheelKey
  check(k and shown(k) and k:GetText() == "T", "the Wheel key spot, showing the key")
  within(O, k, sec, "the Wheel key in its section")
  within(O, k.label, sec, "its name in its section")
  apart(O, k.label, o.changeVoice, "its name clear of Change voice")
  check(#takers(O) == 0, "at rest Options takes no keys")
  press(O, k)
  check(k:GetText() == "Press a key" and takers(O)[1] == k, "a click: it waits")
  check(o.status._text:find("Escape", 1, true), "the footer says how: " .. tostring(o.status._text))
  FakeGame.keyDown(O, "K")
  check(key(O) == "K" and k:GetText() == "K", "K holds the wheel")
  check(o.status._text:find("K holds", 1, true), "the footer says so: " .. tostring(o.status._text))
  check(#takers(O) == 0, "and lets go of the keyboard")
  -- the editor's spot shows it too
  rp.openEditor()
  check(rp.edit.pieKey:GetText() == "K", "the editor's spot shows it")
  rp.edit.frame:Hide()
  -- in a fight: why not, on the footer
  FakeGame.enterCombat(O)
  press(O, k)
  check(#takers(O) == 0 and o.status._text:find("fight", 1, true), "in a fight: why not: " .. tostring(o.status._text))
  FakeGame.leaveCombat(O)
  -- another tab and back: the footer is the page's own again
  O.slash("bank")
  O.slash("options")
  check(not o.status._text:find("fight", 1, true), "back on Options: the old line is gone: " .. tostring(o.status._text))
  check(#FakeGame.tainted(O) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(O), "; "))
end

-- no voice kept yet: Find my voice
do
  local N = mk("Kettle Novoice", { charDB = {} })
  N.slash("options")
  local o = N.ns.ff.panel.options
  check(o.voice._text == "No voice yet" and o.changeVoice:GetText() == "Find my voice",
    "no voice yet: " .. tostring(o.voice._text) .. ", " .. tostring(o.changeVoice:GetText()))
end

-- without the RP files: no Roleplay section, and Force Favors across the page as before
do
  local only = {}
  for _, f in ipairs(SOURCES) do if not f.name:find("^Rp") then only[#only + 1] = f end end
  local X = mk("Kettle Plainui", { sources = only })
  X.slash("options")
  local o = X.ns.ff.panel.options
  check(o and not o.roleplaySection and not o.wheelKey, "no RP: no Roleplay section")
  check(math.abs(rect(X, o.favorsSection).r - rect(X, o.chatSection).r) < 1, "Force Favors across the page")
end

-- ------------------------------------------------------------------ the words --
-- The Director calls it the RP wheel key: every word a player reads of the key says Wheel key or RP wheel, never pie.
-- The Key Bindings command stays the same, so a key players already set is kept.
local function noPie(s, what)
  check(not tostring(s):lower():find("%f[%a]pie%f[%A]"), what .. " says pie: " .. tostring(s))
end
do
  local Wd = mk("Kettle Words")
  local P, rp, env = Wd.ns.rpPie, Wd.ns.rp, Wd.env
  check(P.COMMAND == COMMAND and Wd.bindingDefs[COMMAND], "the binding's command as it was: " .. P.COMMAND)
  check(env["BINDING_NAME_" .. COMMAND] == "RP wheel", "Key Bindings names it RP wheel: " .. tostring(env["BINDING_NAME_" .. COMMAND]))
  for name, s in pairs({ tip = P.TIP, fight = P.FIGHT, wait = P.WAIT, sets = Wd.ns.rpPieSets.FIGHT_CLICK }) do noPie(s, name) end
  local set, cleared = P.setKey("K"), P.setKey(nil)
  noPie(set, "a key set")
  noPie(cleared, "a key cleared")
  check(set == "K holds the wheel." and cleared == "No wheel key now.", "what it says: " .. set .. " / " .. cleared)
  P.setKey("K")
  -- the editor's spot: its name and tooltip
  rp.openEditor()
  local s = rp.edit.pieKey
  check(s.label._text == "Wheel key", "the editor's spot is Wheel key: " .. tostring(s.label._text))
  s._scripts.OnEnter(s)
  local tip = table.concat(Wd.tooltip._lines, " ")
  check(Wd.tooltip._text == "Wheel key", "its tooltip's title: " .. tostring(Wd.tooltip._text))
  noPie(tip, "its tooltip")
  s._scripts.OnLeave(s)
  rp.edit.frame:Hide()
  -- the icon's tooltip names the key
  rp.showIcon(true)
  local icon = env.FantasyForceRpIcon
  icon._scripts.OnEnter(icon)
  tip = table.concat(Wd.tooltip._lines, " ")
  check(tip:find("Wheel key: K", 1, true), "the icon's tooltip names the Wheel key: " .. tip)
  icon._scripts.OnLeave(icon)
  -- every slice's tooltip (a fly-out's, Talk's, Sets') says how the key flicks to it, in the same words
  local W = Wd.ns.rpWheel
  W.open()
  tick(Wd, 0.5)
  local held = 0
  for _, b in ipairs(W.slices or {}) do
    if b.sit and b:IsShown() and b._scripts.OnEnter then
      b._scripts.OnEnter(b)
      tip = table.concat(Wd.tooltip._lines or {}, " ")
      noPie(tip, b.sit.label .. "'s tooltip")
      if tip:find("wheel key", 1, true) then held = held + 1 end
      if b._scripts.OnLeave then b._scripts.OnLeave(b) end
    end
  end
  check(held >= 2, "the fly-out's and Talk's tooltips name the held wheel key: " .. held)
  W.close(true)
  rp.showIcon(false)
end

-- the login default's lines: RP wheel, and where to change it
do
  local S = mk("Kettle Stockwords", { beforeLogin = function(c)
    c.bindings.ATTACKTARGET = { "T" }
    c.env.BINDING_NAME_ATTACKTARGET = "Attack Target"
  end })
  local line
  for _, l in ipairs(S.chat) do if tostring(l):find("Attack Target", 1, true) then line = tostring(l) end end
  check(line and line:find("RP wheel", 1, true) and line:find("Wheel key", 1, true) and line:find("/ff options", 1, true),
    "taking T says so, in the wheel's words, and where to change it: " .. tostring(line))
  noPie(line, "the default's line")
  local B = mk("Kettle Takenwords", { beforeLogin = function(c)
    c.bindings.TOGGLEAUTORUN = { "T" }
    c.bindings.ASSISTTARGET = { "G" }
  end })
  line = nil
  for _, l in ipairs(B.chat) do if tostring(l):find("TOGGLEAUTORUN", 1, true) then line = tostring(l) end end
  check(line and line:find("RP wheel", 1, true) and line:find("Wheel key", 1, true) and line:find("/ff options", 1, true),
    "T and G taken: one line, in the wheel's words, where to set one: " .. tostring(line))
  noPie(line, "the taken line")
end

-- a race without an accent: no switch, the key in its place
do
  -- (R2 E-7: humans have an accent now; a goblin still has none)
  local H = mk("Brightly Keyed", { race = { "Goblin", "Goblin" } })
  local r = result(H)
  check(not shown(r.toggle) and shown(r.key), "no switch, and the key")
  local Wz = H.ns.rpWizard
  local at = rect(H, Wz.frame).t + Wz.RESULT.rowY -- the switch row's top, where an accent has it
  check(math.abs(rect(H, r.keyRow).t - at) < 1, "the key in the switch's place: " .. rect(H, r.keyRow).t .. ", " .. at)
end
