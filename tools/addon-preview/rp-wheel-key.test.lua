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
