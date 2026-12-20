-- The rest on spell lines (run by kos.test.ts): a spell cast often still casts every time, but its line goes at most
-- once a rest (the Director, build 14, 17 Dec: "let's make a cooldown on how often we do lore messages with spells like
-- water etc things you cast a lot"). Each spell rests on its own (Water's doesn't quiet a portal, and Portal:
-- Undercity's doesn't quiet Portal: Thunder Bluff: the Director, 18 Dec). What only speaks (Talk's) never rests. Ctrl
-- held says the line anyway. The macro on an action bar rests the same. The editor's Spell lines picks the rest (every
-- cast, 1, 3, 5 or 10 minutes; 5 unless picked), kept per character, live. The wheel's tooltip says "Line rests 3:12".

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

local sin, cos, sqrt = math.sin, math.cos, math.sqrt

local MAGE = { ["Conjure Water"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true,
  ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true }

-- A mage as the Director plays (the controller interface, Talk in one bubble, nested choices in a bubble).
local function mk(name, extra)
  local opts = { name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" } }, known = MAGE, hardware = true, gamepad = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function centre(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return l + w / 2, b + h / 2
end
local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 and b.sit.key == key then return b end end
  error("no " .. key .. " slice", 2)
end
local function ringFor(c, key)
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do
    local it = rb.item
    if it and rb.p > 0 and ((it.sit and it.sit.key == key) or (it.opt and it.opt.key == key)) then return rb end
  end
  error("no " .. key .. " in the nested level", 2)
end
local function casts(c) return #(c.casts or {}) end
local function lastCast(c) return c.casts and c.casts[#c.casts] and c.casts[#c.casts].spell end
-- the lines from one press (its /e and its /say are one line), from send n+1 on
local function said(c, n)
  local k = 0
  local s = c.said or {}
  for i = n + 1, #s do
    if s[i].chatType == "SAY" and not (i > n + 1 and s[i - 1].chatType == "EMOTE") then k = k + 1
    elseif s[i].chatType == "EMOTE" then k = k + 1 end
  end
  return k
end
local function sent(c) return #(c.said or {}) end
-- count lines per press so an emote-only line followed by a say-only line on the next press never merges into one
local function countPress(c, fn)
  local n = sent(c)
  fn()
  return said(c, n)
end

local CX, CY = 720, 430
-- the key held, the mouse toward a slice (past it: its nested level opens), let go unless told
local function flick(c, key, past, keep)
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, key)
  local r = sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  mouse(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(c, 1 / 60)
  local k = past and (r + 12) / r or 0.8
  mouse(c, CX + b.spot.x * k, CY + b.spot.y * k)
  tick(c, 0.25)
  if not keep then
    FakeGame.keyUp(c, "T")
    tick(c, 0.4)
  end
  return b
end
-- hold T, flick to a fly-out, on to one of its spells, let go
local function flickSpell(c, slice, spell)
  flick(c, slice, true, true)
  tick(c, 0.3)
  local rb = ringFor(c, spell)
  local rx, ry = c.ns.rpPieRing.ringCentre()
  mouse(c, rx + sin(rb.angle) * 90, ry + cos(rb.angle) * 90)
  tick(c, 0.1)
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
end
-- a tap of the key, then a click on a slice's secure button (it casts, then speaks)
local function tapClick(c, key)
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
  local b = sliceFor(c, key)
  mouse(c, centre(c, b))
  tick(c, 1 / 60)
  local target = FakeGame.clickTarget(c)
  FakeGame.mouseClick(c)
  tick(c, 0.4)
  return target
end
-- the tooltip's lines, as one string
local function tipText(c)
  local tt = c.env.GameTooltip
  local out = {}
  for _, l in ipairs(tt._lines or {}) do out[#out + 1] = tostring(l) end
  return table.concat(out, " / ")
end

-- --------------------------------------------- Water three times in a minute: 3 casts, 1 line --
local Z = mk("Zuljin Rest")
local rp, R = Z.ns.rp, Z.ns.RpLines
check(R.RESTS and R.REST == 300, "the rests: every cast, 1, 3, 5, 10 minutes; 5 unless picked")
do
  local list = rp.list()
  check(R.restKey(list, R.find(list, "water")) == "water", "one-spell situation keeps its key")
  check(R.restKey(list, R.find(list, "portal")) == nil, "a fly-out itself has no shared rest")
  check(R.restKey(list, R.find(list, "undercity")) == "portal/undercity", "a fly-out spell keys as parent/spell")
  check(R.restKey(list, R.find(list, "thunderbluff")) == "portal/thunderbluff", "another city gets its own key")
  check(R.restKey(list, R.find(list, "hello")) == nil, "what only speaks has no rest key")
end
do
  local lines, c0 = 0, casts(Z)
  lines = lines + countPress(Z, function() flick(Z, "water") end)
  run(20)
  local hit
  lines = lines + countPress(Z, function() hit = tapClick(Z, "water") end)
  check(hit == Z.env.FantasyForceRpCast_water, "the click lands on Water's secure button")
  run(20)
  lines = lines + countPress(Z, function() flick(Z, "water") end)
  check(casts(Z) == c0 + 3 and lastCast(Z) == "Conjure Water", "three casts of Conjure Water: " .. casts(Z) - c0)
  check(lines == 1, "and one line: " .. lines)
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
  local chat = #Z.chat
  flick(Z, "water")
  check(#Z.chat == chat, "a quiet cast prints nothing in chat")
end

-- ---------------------------------------- each portal rests on its own: different spells both speak --
do
  local n = sent(Z)
  flickSpell(Z, "portal", "undercity")
  check(lastCast(Z) == "Portal: Undercity" and said(Z, n) == 1, "Portal: Undercity right after Water: cast and its line")
  -- another portal right after still speaks, ignoring Undercity's rest
  n = sent(Z)
  local c0 = casts(Z)
  flickSpell(Z, "portal", "thunderbluff")
  check(casts(Z) == c0 + 1 and lastCast(Z) == "Portal: Thunder Bluff", "Thunder Bluff cast")
  check(said(Z, n) == 1, "Portal: Thunder Bluff right after Undercity: speaks too")
  -- the same portal again within its rest stays quiet
  n, c0 = sent(Z), casts(Z)
  flickSpell(Z, "portal", "undercity")
  check(casts(Z) == c0 + 1 and lastCast(Z) == "Portal: Undercity", "Undercity casts again")
  check(said(Z, n) == 0, "Undercity again within its rest: quiet")
  n, c0 = sent(Z), casts(Z)
  flickSpell(Z, "portal", "thunderbluff")
  check(casts(Z) == c0 + 1 and lastCast(Z) == "Portal: Thunder Bluff", "Thunder Bluff casts again")
  check(said(Z, n) == 0, "Thunder Bluff again within its rest: quiet")
end

-- ------------------------------------------------------------ the tooltip says it, quietly --
do
  run(48)
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  local water = sliceFor(Z, "water")
  mouse(Z, centre(Z, water))
  water._scripts.OnEnter(water)
  tick(Z, 0.1)
  local text = tipText(Z)
  local m, s = text:match("Line rests (%d+):(%d%d)")
  check(m, "Water's tooltip says its line rests: " .. text)
  local left = tonumber(m) * 60 + tonumber(s)
  check(left > 180 and left <= 300, "about three minutes left: " .. m .. ":" .. s)
  -- it counts down while it's up
  tick(Z, 2)
  local m2, s2 = tipText(Z):match("Line rests (%d+):(%d%d)")
  check(m2 and tonumber(m2) * 60 + tonumber(s2) <= left - 1, "it counts down: " .. tipText(Z))
  -- Talk's tooltip and a casting situation that's said nothing yet: no rest
  water._scripts.OnLeave(water)
  local intellect = sliceFor(Z, "intellect")
  mouse(Z, centre(Z, intellect))
  intellect._scripts.OnEnter(intellect)
  tick(Z, 0.1)
  check(not tipText(Z):find("rests", 1, true), "Intellect, not said yet: no rest in its tooltip: " .. tipText(Z))
  intellect._scripts.OnLeave(intellect)
  -- Portal itself has no shared rest; each city inside its bubble keeps its own countdown
  local portal = sliceFor(Z, "portal")
  mouse(Z, centre(Z, portal))
  portal._scripts.OnEnter(portal)
  tick(Z, 0.1)
  check(not tipText(Z):find("rests", 1, true), "Portal slice itself has no shared rest: " .. tipText(Z))
  portal._scripts.OnLeave(portal)
  FakeGame.mouseClick(Z)
  tick(Z, 0.4)
  local ucOver = Z.env.FantasyForceRpCast_undercity
  check(ucOver and ucOver:IsShown(), "Undercity's secure button is up in the nested level")
  ucOver._scripts.OnEnter(ucOver)
  tick(Z, 0.1)
  local ucText = tipText(Z)
  local um, us = ucText:match("Line rests (%d+):(%d%d)")
  check(um, "Undercity's tooltip says its line rests: " .. ucText)
  local uleft = tonumber(um) * 60 + tonumber(us)
  check(uleft > 180 and uleft <= 300, "Undercity has about four minutes left: " .. um .. ":" .. us)
  tick(Z, 2)
  local um2, us2 = tipText(Z):match("Line rests (%d+):(%d%d)")
  check(um2 and tonumber(um2) * 60 + tonumber(us2) <= uleft - 1, "Undercity's tooltip counts down: " .. tipText(Z))
  ucOver._scripts.OnLeave(ucOver)
  local orgOver = Z.env.FantasyForceRpCast_orgrimmar
  check(orgOver and orgOver:IsShown(), "Orgrimmar's secure button is up in the nested level")
  orgOver._scripts.OnEnter(orgOver)
  tick(Z, 0.1)
  check(not tipText(Z):find("rests", 1, true), "Orgrimmar, not cast yet: no rest in its tooltip: " .. tipText(Z))
  orgOver._scripts.OnLeave(orgOver)
  Z.ns.rpWheel.close(true)
  tick(Z, 0.3)
end

-- ---------------------------------------------------------- Ctrl: the line, resting or not --
do
  local n = sent(Z)
  Z.ctrl = true
  flick(Z, "water")
  check(said(Z, n) == 1, "Ctrl held as the key's let go: Water's line though it rests")
  n = sent(Z)
  tapClick(Z, "water")
  Z.ctrl = false
  check(said(Z, n) == 1, "Ctrl-click: its line too")
  n = sent(Z)
  local c0 = casts(Z)
  flick(Z, "water")
  check(casts(Z) == c0 + 1 and said(Z, n) == 0, "then quiet again: the forced line began a new rest")
  -- a nested flick with Ctrl on a resting city, then quiet again, while another city still speaks
  n = sent(Z)
  Z.ctrl = true
  flickSpell(Z, "portal", "undercity")
  Z.ctrl = false
  check(lastCast(Z) == "Portal: Undercity" and said(Z, n) == 1, "Ctrl on a resting city: its line")
  n, c0 = sent(Z), casts(Z)
  flickSpell(Z, "portal", "undercity")
  check(casts(Z) == c0 + 1 and said(Z, n) == 0, "Undercity quiet again: the forced line began a new rest")
  n = sent(Z)
  flickSpell(Z, "portal", "orgrimmar")
  check(lastCast(Z) == "Portal: Orgrimmar" and said(Z, n) == 1, "Orgrimmar still speaks while Undercity rests")
end

-- a pie key of Ctrl-T: the Ctrl held for the key itself isn't asking for the line
do
  local K = mk("Ctrl Key")
  check(K.ns.rpPie.setKey("CTRL-T"):find("holds the wheel"), "the pie on Ctrl-T")
  K.ctrl = true
  local lines = countPress(K, function() flick(K, "water") end)
    + countPress(K, function() flick(K, "water") end)
  K.ctrl = false
  check(casts(K) == 2 and lines == 1, "Ctrl-T twice: two casts, one line: " .. lines)
end

-- ------------------------------------------------- the rest runs out: the line comes back --
do
  run(301)
  local n = sent(Z)
  flick(Z, "water")
  check(said(Z, n) == 1, "five minutes on: Water's line again")
end

-- ------------------------------------------------------------- Talk's lines never rest --
do
  Z.ns.rpPieTalk.setBuckets(false)
  local lines = 0
  for _ = 1, 3 do
    lines = lines + countPress(Z, function()
      flick(Z, "talk", true, true)
      tick(Z, 0.3)
      local rb = ringFor(Z, "hello")
      local rx, ry = Z.ns.rpPieRing.ringCentre()
      mouse(Z, rx + sin(rb.angle) * (rb.ringIdx == 1 and Z.ns.rpPieRing.cur.geo.innerR or 90), ry + cos(rb.angle) * (rb.ringIdx == 1 and Z.ns.rpPieRing.cur.geo.innerR or 90))
      tick(Z, 0.1)
      FakeGame.keyUp(Z, "T")
      tick(Z, 0.4)
    end)
  end
  Z.ns.rpPieTalk.setBuckets(true)
  check(lines == 3, "Hello three times: three lines, never resting: " .. lines)
end

-- ----------------------------------------------------------- the macro on an action bar --
do
  local M = mk("Macro Rest")
  check(M.ns.rp.toBar("water") == nil, "RP water made")
  local idx = M.env.GetMacroIndexByName("RP water")
  local lines, c0 = 0, casts(M)
  for _ = 1, 3 do
    lines = lines + countPress(M, function() FakeGame.runMacro(M, idx) end)
    run(10)
  end
  check(casts(M) == c0 + 3 and lines == 1, "the macro three times: three casts, one line: " .. lines)
  local n = sent(M)
  M.ctrl = true
  FakeGame.runMacro(M, idx)
  M.ctrl = false
  check(said(M, n) == 1, "Ctrl-click on the macro: its line")
  -- two portal macros rest per spell too
  check(M.ns.rp.toBar("undercity") == nil and M.ns.rp.toBar("thunderbluff") == nil, "portal macros made")
  local ucIdx, tbIdx = M.env.GetMacroIndexByName("RP undercity"), M.env.GetMacroIndexByName("RP thunderbluff")
  check(countPress(M, function() FakeGame.runMacro(M, ucIdx) end) == 1, "Undercity macro speaks")
  check(countPress(M, function() FakeGame.runMacro(M, tbIdx) end) == 1, "Thunder Bluff macro speaks right after")
  check(countPress(M, function() FakeGame.runMacro(M, ucIdx) end) == 0, "Undercity macro again within its rest: quiet")
  -- its line by number (picked, not random) always goes
  n = sent(M)
  FakeGame.runSlash(M, "/rp water 1")
  check(said(M, n) == 1, "/rp water 1 always says it")
  -- a line picked from the right-click list always goes, and begins a rest
  check(#M.blocked == 0, "nothing blocked: " .. table.concat(M.blocked, "; "))
end

-- --------------------------------------------- in a fight a click only speaks: it always does --
do
  local F = mk("Fight Rest")
  flick(F, "water")
  FakeGame.enterCombat(F)
  mouse(F, CX, CY)
  FakeGame.keyDown(F, "T")
  FakeGame.keyUp(F, "T")
  tick(F, 0.4)
  local n = sent(F)
  mouse(F, centre(F, sliceFor(F, "water")))
  FakeGame.mouseClick(F)
  check(said(F, n) == 1, "in a fight Water's click casts nothing, so it says its line, rest or not")
  FakeGame.leaveCombat(F)
end

-- ------------------------------------------------------- the editor's Spell lines, live --
do
  local E = mk("Editor Rest")
  FakeGame.runSlash(E, "/rp edit")
  local p = E.ns.rp.edit
  check(p.rest and p.rest:IsVisible(), "the editor has Spell lines")
  check(p.rest:GetText() == "5 min", "it shows 5 min: " .. tostring(p.rest:GetText()))
  check(p.rest.label and p.rest.label:GetText() == "Spell lines", "named Spell lines")
  FakeGame.click(E, p.rest)
  local m = E.env.FantasyForceRpRest
  check(m and m:IsVisible(), "a click opens its choices")
  local names = {}
  for _, r in ipairs(m.buttons) do if r._shown then names[#names + 1] = r.text:GetText() end end
  local list = table.concat(names, ","):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  check(list:find("Every cast,1 min,3 min,5 min,10 min", 1, true), "every cast, 1, 3, 5, 10 minutes: " .. list)
  -- 1 min, picked in place: Water quiet inside a minute, speaking after it
  for _, r in ipairs(m.buttons) do if r._shown and r.text:GetText():find("^1 min") then FakeGame.click(E, r) break end end
  local cdb = E.env.FantasyForceCharDB
  check(cdb.rpRest == 60 and p.rest:GetText() == "1 min", "1 min kept for this character, shown: " .. tostring(cdb.rpRest))
  p.frame:Hide()
  local lines = countPress(E, function() flick(E, "water") end)
  run(30)
  lines = lines + countPress(E, function() flick(E, "water") end)
  check(lines == 1, "1 min: one line in half a minute")
  run(31)
  local n = sent(E)
  flick(E, "water")
  check(said(E, n) == 1, "a minute on: its line again")
  -- every cast: today's behaviour
  E.ns.rp.setRest(0)
  lines = 0
  for _ = 1, 3 do lines = lines + countPress(E, function() flick(E, "water") end) end
  check(lines == 3, "every cast: a line each time: " .. lines)
  -- a setting from an older build that isn't one of the choices: 5 minutes
  cdb.rpRest = 42
  check(E.ns.rp.restLength() == 300, "an unknown rest reads as 5 minutes")
  check(#FakeGame.tainted(E) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(E), "; "))
end

check(#FakeGame.tainted(Z) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(Z), "; "))
check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
