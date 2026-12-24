-- The Smart buff key (RpBuffKey.lua), on pretend characters (run by kos.test.ts): an optional key of its own to the next
-- buff you need (the Director, 23 Dec), as a double tap of the Wheel key casts it, which works as before. No key until
-- the player sets one, in Options, the editor or the game's Key Bindings; one press, one buff, through a secure button
-- of ours; nothing needed: "All buffed."; in a fight one line, nothing cast and nothing secure touched.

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

local COMMAND, WHEEL = "CLICK FantasyForceSmartBuff:LeftButton", "CLICK FantasyForceRpPie:LeftButton"
local LANDS = { ["Arcane Intellect"] = 1800, ["Mage Armor"] = 1800 }

local function mk(name, class, known, beforeLogin, combat)
  local c
  c = FakeGame.newClient({ name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES,
    db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }, known = known, hardware = true,
    bindingsXml = BINDINGS_XML, talents = { 32, 16, 3 }, combat = combat,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
    onCast = function(spell) if LANDS[spell] then c.auras[spell] = LANDS[spell] end end })
  c.auras = {}
  if beforeLogin then beforeLogin(c) end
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
local function printed(c, text, from)
  for i = from or 1, #c.chat do if tostring(c.chat[i]):find(text, 1, true) then return true end end
  return false
end
local function shown(f) return f and f:IsVisible() and true or false end
local function key(c, command) return (c.env.GetBindingKey(command or COMMAND)) end
local function press(c, f)
  if f._scripts.OnMouseDown then f._scripts.OnMouseDown(f, "LeftButton") end
  if f._scripts.OnMouseUp then f._scripts.OnMouseUp(f, "LeftButton") end
  FakeGame.click(c, f, "LeftButton")
end
local function clean(c, what)
  check(#c.blocked == 0, what .. ": nothing blocked: " .. table.concat(c.blocked, "; "))
  check(#FakeGame.tainted(c) == 0, what .. ": nothing of the game's touched: " .. table.concat(FakeGame.tainted(c), "; "))
end
-- One press of k: what it cast, whether it said a line, and where chat was.
local function tap(c, k)
  local casts, said, chat = #(c.casts or {}), #(c.said or {}), #c.chat
  FakeGame.keyDown(c, k)
  local onDown = #(c.casts or {}) - casts
  tick(c, 0.1)
  FakeGame.keyUp(c, k)
  local n = #(c.casts or {}) - casts
  local got = { n = n, onDown = onDown, spell = n > 0 and c.casts[#c.casts].spell or nil, said = #(c.said or {}) - said,
    from = chat + 1, open = c.ns.rpWheel.shown() and true or false }
  tick(c, 0.3)
  run(2)
  return got
end
local function takers(c)
  local out = {}
  for _, f in ipairs(c.keyboardTakers()) do out[#out + 1] = f end
  return out
end

local Z = mk("Zuljin", "MAGE", { ["Mage Armor"] = true, ["Arcane Intellect"] = true, ["Conjure Water"] = true })
local rp, K, env = Z.ns.rp, Z.ns.rpBuffKey, Z.env

-- ---------------------------------------------------------------- at first --
do
  check(Z.bindingDefs[COMMAND] and Z.bindingDefs[COMMAND].category == "ADDONS", "in the game's Key Bindings")
  check(env["BINDING_NAME_" .. COMMAND] == "Smart buff", "named Smart buff: " .. tostring(env["BINDING_NAME_" .. COMMAND]))
  check(key(Z) == nil and rp.buffKeyText() == nil, "no key until the player sets one")
  check(key(Z, WHEEL) == "T", "the wheel has its own default")
  local b = env.FantasyForceSmartBuff
  check(b and b == K.button and b:GetParent() == env.UIParent and not b:IsMouseEnabled(), "its button: on UIParent, no mouse")
  check(b:GetAttribute("*type1") == nil and b:GetAttribute("*macrotext1") == nil, "with nothing to cast at rest")
end

-- ----------------------------------------------------------- the key spots --
-- In Options under the Wheel key, and in the editor under it: the same spot, on a key of its own.
do
  local function rect(f)
    local l, b, w, h = FakeGame.rect(Z, f)
    return { l = l, r = l + w, b = b, t = b + h }
  end
  local function within(f, g, what)
    local a, z = rect(f), rect(g)
    check(a.l >= z.l and a.r <= z.r and a.b >= z.b and a.t <= z.t, what .. " inside")
  end
  local function apart(f, g, what)
    local a, z = rect(f), rect(g)
    check(a.r <= z.l or z.r <= a.l or a.t <= z.b or z.t <= a.b, what .. " overlap")
  end
  Z.slash("options")
  local o = Z.ns.ff.panel.options
  local s = o.buffKey
  check(s and shown(s) and s:GetText() == "None" and s.label._text == "Smart buff key", "Options: Smart buff key [ None ]")
  within(s, o.roleplaySection, "the spot in Roleplay")
  within(s.label, o.roleplaySection, "its name in Roleplay")
  check(math.abs(rect(s).r - rect(o.wheelKey).r) < 1 and rect(s).t <= rect(o.wheelKey).b, "under the Wheel key, their ends lined up")
  for name, f in pairs({ wheelKey = o.wheelKey, wheelName = o.wheelKey.label, autoYell = o.autoYell, refresh = o.buffRefresh,
    autoYellName = o.autoYell.label, change = o.changeVoice, voice = o.voice }) do
    apart(s, f, "the spot and " .. name)
    apart(s.label, f, "its name and " .. name)
  end
  check(rect(o.roleplaySection).b > rect(o.status).t, "the sections still end above the footer")
  s._scripts.OnEnter(s)
  check(Z.tooltip._text == "Smart buff key" and table.concat(Z.tooltip._lines, " "):find("next buff", 1, true), "its tooltip")
  s._scripts.OnLeave(s)

  -- a click waits for a key, alone; the key is Smart buff's, the wheel's untouched
  check(#takers(Z) == 0, "at rest it takes no keys")
  press(Z, s)
  check(s:GetText() == "Press a key" and #takers(Z) == 1 and takers(Z)[1] == s, "a click: it waits")
  press(Z, o.wheelKey)
  check(s:GetText() == "None" and takers(Z)[1] == o.wheelKey, "a click on the Wheel key: that waits instead")
  press(Z, s)
  FakeGame.keyDown(Z, "F")
  check(key(Z) == "F" and key(Z, WHEEL) == "T", "F is Smart buff, T still the wheel")
  check(s:GetText() == "F" and o.wheelKey:GetText() == "T" and o.status._text == "F is Smart buff.", "both say so: " .. tostring(o.status._text))
  check(#takers(Z) == 0, "and it lets go of the keyboard")
  check(Z.savedBindings and Z.savedBindings.set == env.GetCurrentBindingSet(), "saved, as the game saves its keys")

  -- the editor's
  check(not rp.openEditor(), "(the editor opens)")
  local e = rp.edit.buffKey
  check(e and shown(e) and e ~= s and e:GetText() == "F", "the editor's spot shows it too")
  local left = { new = rp.edit.newSit, pie = rp.edit.pieKey, nested = rp.edit.nestedLabel, talk = rp.edit.talk,
    rest = rp.edit.rest, chat = rp.edit.chat, chase = rp.edit.chaseLoot }
  for name, f in pairs(left) do
    apart(e, f, "the editor's spot and " .. name)
    within(f, rp.edit.frame, name .. " in the editor")
  end
  check(rect(rp.edit.chaseLoot).b - rect(rp.edit.frame).b >= 8, "the column ends above the editor's edge")
  -- set in the game's Key Bindings: every spot follows
  env.SetBinding("F")
  env.SetBinding("R", COMMAND)
  env.SaveBindings(2)
  check(e:GetText() == "R" and s:GetText() == "R", "the game's Key Bindings: both show R")
  -- a key that did something else, the wheel's own
  press(Z, e)
  FakeGame.keyDown(Z, "T")
  check(key(Z) == "T" and key(Z, WHEEL) == nil and rp.edit.pieKey:GetText() == "None", "the wheel's key, taken on purpose")
  check(rp.edit.status._text == "T was RP wheel: it's Smart buff now.", "said plainly: " .. tostring(rp.edit.status._text))
  Z.ns.rpPie.setKey("T")
  check(key(Z) == nil and e:GetText() == "None", "and given back to the wheel")
  -- Escape clears it, the editor staying
  K.setKey("F")
  press(Z, e)
  check(FakeGame.pressEscape(Z), "Escape is taken")
  check(key(Z) == nil and e:GetText() == "None" and rp.edit.status._text == "No Smart buff key now.", "Escape clears it")
  check(shown(rp.edit.frame), "the editor stays")
  -- in a fight: why not; a fight starting while it waits: it stops
  K.setKey("F")
  press(Z, e)
  FakeGame.enterCombat(Z)
  check(#takers(Z) == 0 and e:GetText() == "F", "a fight starting: it stops waiting")
  press(Z, e)
  check(#takers(Z) == 0 and rp.edit.status._text == K.FIGHT, "in a fight: why not: " .. tostring(rp.edit.status._text))
  check(K.setKey("G") == K.FIGHT and key(Z) == "F", "and nothing changes")
  FakeGame.leaveCombat(Z)
  rp.edit.frame:Hide()
  Z.slash("options")
  clean(Z, "the spots")
end

-- ------------------------------------------------------------- one press --
do
  local b = K.button
  local got = tap(Z, "F")
  check(got.n == 1 and got.onDown == 0 and got.spell == "Mage Armor", "a press: your own armor first: " .. tostring(got.spell))
  check(not got.open, "the wheel doesn't open")
  check(b:GetAttribute("*type1") == nil and b:GetAttribute("*macrotext1") == nil and rp.castOn == nil, "nothing left on its button")
  got = tap(Z, "F")
  check(got.n == 1 and got.spell == "Arcane Intellect" and got.said == 1, "again: Arcane Intellect, and its line")
  got = tap(Z, "F")
  check(got.n == 0 and got.said == 0 and printed(Z, "All buffed.", got.from), "nothing needed: All buffed.")

  -- a key of Ctrl-F: its own Ctrl forces no resting line
  run(310)
  rp.setRest(300)
  Z.auras = {}
  K.setKey("CTRL-F")
  check(tap(Z, "F").n == 0, "F alone isn't it now")
  Z.ctrl = true
  tap(Z, "F")
  got = tap(Z, "F")
  check(got.spell == "Arcane Intellect" and got.said == 1, "Ctrl-F: Arcane Intellect says its line")
  Z.auras["Arcane Intellect"] = nil
  got = tap(Z, "F")
  Z.ctrl = false
  check(got.spell == "Arcane Intellect" and got.said == 0, "its line rests: Ctrl is the key's own")
  check(rp.ctrlTaken == nil and rp.shiftTaken == nil and rp.altTaken == nil, "nothing left held")
  rp.setRest(0)
  K.setKey("F")

  -- the corner badge's tooltip names it
  local BB = Z.ns.rpBuffBadge
  rp.showIcon(true)
  Z.auras = {}
  BB.refresh()
  BB.badge._scripts.OnEnter(BB.badge)
  local tip = table.concat(Z.tooltip._lines, " ")
  check(tip:find("F, or double-tap T, also smart-buffs", 1, true), "the badge names both ways: " .. tip)
  BB.badge._scripts.OnLeave(BB.badge)
  -- and the badge moves on after a press
  tap(Z, "F")
  check(BB.state and BB.state.nextPick and BB.state.nextPick.spell == "Arcane Intellect", "the badge goes on to the next")
  rp.showIcon(false)
  clean(Z, "pressing it")
end

-- ---------------------------------------------------------------- a fight --
do
  Z.auras = {}
  FakeGame.enterCombat(Z)
  local got = tap(Z, "F")
  check(got.n == 0 and got.said == 0 and printed(Z, "Buffs wait till the fight's over.", got.from), "in a fight: why, nothing cast")
  -- a fight starting between the key going down and up
  FakeGame.leaveCombat(Z)
  local casts, from = #Z.casts, #Z.chat + 1
  FakeGame.keyDown(Z, "F")
  FakeGame.enterCombat(Z)
  FakeGame.keyUp(Z, "F")
  check(#Z.casts == casts and printed(Z, "Buffs wait till the fight's over.", from), "the fight starting mid-press: the same")
  check(K.button:GetAttribute("*type1") == nil, "nothing armed in the fight")
  FakeGame.leaveCombat(Z)
  tick(Z, 0.3)
  got = tap(Z, "F")
  check(got.spell == "Mage Armor", "the fight over: it casts")
  clean(Z, "a fight")
end

-- ------------------------------------------------------- the Wheel key --
-- With a Smart buff key set, the wheel's double tap still buffs, and its tap still opens the wheel.
do
  Z.auras = {}
  FakeGame.moveCursor(Z, 720, 430)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.1)
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.15)
  check(Z.ns.rpWheel.shown(), "a tap opens the wheel")
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.1)
  local casts = #Z.casts
  FakeGame.keyUp(Z, "T")
  check(#Z.casts == casts + 1 and Z.casts[#Z.casts].spell == "Mage Armor" and not Z.ns.rpWheel.shown(), "a double tap: your next buff")
  run(5)
  clean(Z, "both keys")
end

-- ------------------------------------------------------- others at login --
-- A login in a fight: the button right after it, and a key set earlier works. A rogue with nothing to buff: one line.
do
  local F = mk("Fightlogin", "ROGUE", { Stealth = true }, function(c)
    c.bindings[COMMAND] = { "F" }
  end, true)
  check(F.ns.rpBuffKey.button == nil, "no secure button made in the fight")
  FakeGame.leaveCombat(F)
  check(F.ns.rpBuffKey.button and key(F) == "F", "made right after it, the key kept")
  local got = tap(F, "F")
  check(got.n == 0 and printed(F, "All buffed.", got.from), "a rogue: All buffed.")
  clean(F, "a login in a fight")
end

print("rp-buff-key: all checks passed")
