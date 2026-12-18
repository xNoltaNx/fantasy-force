-- Say or Group (RpChat.lua's rp.chatWay, run by kos.test.ts): one toggle decides where an RP line goes, not the game's
-- chat box (the Director, 18 Dec: "let's have a toggle for say vs party/raid chat"; "default to say for all lines").
-- Say: every line to /say. Group: your party's chat in a party, the raid's in a raid (the action a real /e, the speech
-- to the group), /say with no group. Shift sends that one press the other way. Kept per character, Say to start.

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

local cursor = { x = 700, y = 430 }

local function mk(name, extra)
  local opts = { name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpTalk = false },
    time = function() return now end, now = function() return now end, after = after,
    cursor = function() return cursor.x, cursor.y end,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
-- what went out since message n, as "TYPE: text" lines
local function sent(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg end
  return table.concat(out, " / ")
end

-- a situation of our own with one line, action and speech
local Z = mk("Zuljin Ashtusk")
local R, rp = Z.ns.RpLines, Z.ns.rp
local db, who = Z.db(), rp.who()
local test = R.addSituation(db, who, "Test")
check(R.addLine(db, who, test.key, { kind = "emote", text = "grins. \"Both, mon.\"" }), "a test line")
local function press(c)
  local n = #(c.said or {})
  slash(c, "/rp test 1")
  return sent(c, n)
end
local function party(c, on) c.env.IsInGroup = on and function() return true end or nil end
local function raid(c, on) c.env.IsInRaid = on and function() return true end or nil end

-- ------------------------------------------------------------------ Say --
-- Say to start: every line to /say, whatever the chat box is on, in a party or raid too
do
  check(rp.chatWay() == "say", "Say to start: " .. tostring(rp.chatWay()))
  check(press(Z) == "EMOTE: grins. / SAY: Both, mon.", "Say: the /e, then /say: " .. press(Z))
  Z.chatBox._attrs = { chatType = "PARTY" }
  party(Z, true)
  check(press(Z) == "EMOTE: grins. / SAY: Both, mon.", "Say in a party, the chat box on party: still /say: " .. press(Z))
  Z.chatBox._attrs = { chatType = "GUILD" }
  Z.env.IsInGuild = function() return true end
  check(press(Z) == "EMOTE: grins. / SAY: Both, mon.", "the chat box on guild: still /say: " .. press(Z))
  raid(Z, true)
  Z.chatBox._attrs = { chatType = "RAID" }
  check(press(Z) == "EMOTE: grins. / SAY: Both, mon.", "Say in a raid, the chat box on raid: /say: " .. press(Z))
  raid(Z, false)
  party(Z, false)
  Z.chatBox._attrs = { chatType = "SAY" }
end

-- ---------------------------------------------------------------- Group --
-- the party's chat in a party, the raid's in a raid (a real /e, then the speech to the group); /say with no group
do
  rp.setChatWay("group")
  check(rp.chatWay() == "group" and Z.env.FantasyForceCharDB.rpChat == "group", "Group, kept for this character")
  check(press(Z) == "EMOTE: grins. / SAY: Both, mon.", "Group with no group: /say: " .. press(Z))
  party(Z, true)
  check(press(Z) == "EMOTE: grins. / PARTY: Both, mon.", "Group in a party: a real /e, then the party: " .. press(Z))
  raid(Z, true)
  check(press(Z) == "EMOTE: grins. / RAID: Both, mon.", "Group in a raid: a real /e, then the raid: " .. press(Z))
  -- the chat box has no say in it
  Z.chatBox._attrs = { chatType = "GUILD" }
  check(press(Z) == "EMOTE: grins. / RAID: Both, mon.", "the chat box on guild: still the raid: " .. press(Z))
  Z.chatBox._attrs = { chatType = "SAY" }
  -- Alt: the action alone, as ever
  Z.alt = true
  check(press(Z) == "EMOTE: grins.", "Alt in Group: the action alone: " .. press(Z))
  Z.alt = false
end

-- ---------------------------------------------------------------- Shift --
-- Shift sends that one press the other way
do
  -- Group, in a raid: Shift is /say
  Z.shift = true
  check(press(Z) == "EMOTE: grins. / SAY: Both, mon.", "Group, Shift: /say: " .. press(Z))
  Z.shift = false
  check(press(Z) == "EMOTE: grins. / RAID: Both, mon.", "and the next press the raid again: " .. press(Z))
  -- Say, in a raid: Shift is the raid
  rp.setChatWay("say")
  Z.shift = true
  check(press(Z) == "EMOTE: grins. / RAID: Both, mon.", "Say in a raid, Shift: the raid: " .. press(Z))
  raid(Z, false)
  check(press(Z) == "EMOTE: grins. / PARTY: Both, mon.", "Say in a party, Shift: the party: " .. press(Z))
  party(Z, false)
  check(press(Z) == "EMOTE: grins. / SAY: Both, mon.", "Say with no group, Shift: /say: " .. press(Z))
  Z.shift = false
end

-- ------------------------------------------------------- per-situation default --
-- A situation that names its own way (Flight: "group") uses it whatever the toggle is on; every other situation still
-- follows the toggle.
do
  rp.setChatWay("say")
  party(Z, true)
  Z.onTaxi = true
  Z.fire("PLAYER_CONTROL_LOST")
  run(90)
  local n = #(Z.said or {})
  slash(Z, "/rp flight")
  local flightOut = sent(Z, n)
  check(flightOut:find("PARTY:", 1, true) and not flightOut:find("SAY:", 1, true),
    "Flight on a taxi in a party goes to PARTY even with toggle on Say: " .. flightOut)
  check(press(Z) == "EMOTE: grins. / SAY: Both, mon.",
    "another situation in the same party still follows the toggle (Say): " .. press(Z))
  rp.setChatWay("group")
  check(press(Z) == "EMOTE: grins. / PARTY: Both, mon.",
    "and follows the toggle to Group: " .. press(Z))
  Z.onTaxi = false
  Z.fire("PLAYER_CONTROL_GAINED")
  run(5)
  party(Z, false)
  rp.setChatWay("say")
end

-- ------------------------------------------------------------ kept --
-- per character: after a reload Group is still Group; another character on the account starts on Say
do
  rp.setChatWay("group")
  local Z2 = mk("Zuljin Ashtusk", { db = Z.db(), charDB = Z.env.FantasyForceCharDB })
  check(Z2.ns.rp.chatWay() == "group", "Group after a reload")
  local Alt = mk("Vol Alt", { db = Z.db() })
  check(Alt.ns.rp.chatWay() == "say", "another character starts on Say")
  -- anything odd in the save reads as Say
  Alt.env.FantasyForceCharDB.rpChat = "yell"
  check(Alt.ns.rp.chatWay() == "say", "an odd save is Say")
  rp.setChatWay("nonsense")
  check(rp.chatWay() == "say", "an odd way given is Say")
end

-- =================================================== Options and the editor --
local function shown(f) return f and f:IsVisible() and true or false end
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
local function rectOf(c, f, grow)
  local l, b, w, h = FakeGame.rect(c, f)
  grow = grow or 0
  return { l = l - grow, b = b - grow, r = l + w + grow, t = b + h + grow }
end
local function slices(c)
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit then out[#out + 1] = b end end
  return out
end
local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
-- a situation of c's own with one known line (action and speech), so what goes out is known
local function testLine(c)
  local cdb, cwho = c.db(), c.ns.rp.who()
  local s = c.ns.RpLines.addSituation(cdb, cwho, "Test")
  check(c.ns.RpLines.addLine(cdb, cwho, s.key, { kind = "emote", text = "grins. \"Both, mon.\"" }), "a test line")
  c.ns.rp.changed()
end

-- the same toggle, "Lines to [ Say ]": in the FF window's Options (its Roleplay section, at its title's right end) and
-- in the editor (under Spell lines); a click on either flips it, and both show it and follow the group at once
local function apart(c, f, g, what)
  local a, z = rectOf(c, f), rectOf(c, g)
  check(a.r <= z.l or z.r <= a.l or a.t <= z.b or z.t <= a.b, what .. ": " .. string.format(
    "%.0f..%.0f, %.0f..%.0f against %.0f..%.0f, %.0f..%.0f", a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end
local function within(c, f, g, what)
  local a, z = rectOf(c, f), rectOf(c, g)
  check(a.l >= z.l and a.r <= z.r and a.b >= z.b and a.t <= z.t, what)
end
do
  local O = mk("Kettle Options")
  local orp, panel = O.ns.rp, O.ns.ff.panel
  O.slash("options")
  local o = panel.options
  local sec = o.roleplaySection
  local opt = o.chatWay
  check(opt and shown(opt) and opt:GetText() == "Say", "Options' Roleplay: Lines to, reading Say")
  check(opt.label and opt.label._text == "Lines to", "named Lines to: " .. tostring(opt.label and opt.label._text))
  within(O, opt, sec, "in the Roleplay section")
  within(O, opt.label, sec, "its name in the section")
  for name, f in pairs({ title = sec.title, voice = o.voice, changeVoice = o.changeVoice, wheelKey = o.wheelKey,
    wheelKeyName = o.wheelKey.label }) do
    apart(O, opt, f, "clear of " .. name)
    apart(O, opt.label, f, "its name clear of " .. name)
  end
  check(rectOf(O, opt).l > rectOf(O, sec.title).r, "at the title's right end")
  -- the editor's: under Spell lines, in the window
  slash(O, "/rp edit")
  local p = orp.edit
  local ed = p.chat
  check(ed and shown(ed) and ed:GetText() == "Say" and ed.label._text == "Lines to", "the editor's Lines to, reading Say")
  within(O, ed, p.frame, "in the editor")
  check(rectOf(O, ed).t <= rectOf(O, p.rest).b, "under Spell lines")
  check(math.abs(rectOf(O, ed).l - rectOf(O, p.rest).l) < 0.5 and math.abs(rectOf(O, ed).r - rectOf(O, p.rest).r) < 0.5,
    "lined up with it")
  -- a click on Options': Group, the editor too; party -> Party, raid -> Raid, no group -> Group; editor flips back
  FakeGame.click(O, opt, "LeftButton")
  check(orp.chatWay() == "group" and opt:GetText() == "Group" and ed:GetText() == "Group", "Options flips it: both Group")
  party(O, true)
  O.fire("GROUP_ROSTER_UPDATE")
  check(opt:GetText() == "Party" and ed:GetText() == "Party", "in a party both read Party")
  raid(O, true)
  O.fire("GROUP_ROSTER_UPDATE")
  check(opt:GetText() == "Raid" and ed:GetText() == "Raid", "in a raid both read Raid")
  raid(O, false)
  party(O, false)
  O.fire("GROUP_ROSTER_UPDATE")
  check(opt:GetText() == "Group" and ed:GetText() == "Group", "with no group both read Group")
  -- its tooltip says what a click does and Shift, and follows a click in place
  opt._scripts.OnEnter(opt)
  local tip = table.concat(O.tooltip._lines, " ")
  check(O.tooltip._shown and tip:find("/say", 1, true) and tip:find("Click", 1, true) and tip:find("Shift", 1, true),
    "its tooltip: " .. tip)
  FakeGame.click(O, ed, "LeftButton")
  check(orp.chatWay() == "say" and opt:GetText() == "Say" and ed:GetText() == "Say", "the editor flips it back: both Say")
  tip = table.concat(O.tooltip._lines, " ")
  check(O.tooltip._text and O.tooltip._text:find("Say", 1, true) and tip:find("party or raid", 1, true),
    "the tooltip follows: " .. tip)
  opt._scripts.OnLeave(opt)
  -- a plain click: flips in a fight too, nothing blocked
  FakeGame.enterCombat(O)
  FakeGame.click(O, opt, "LeftButton")
  check(orp.chatWay() == "group" and opt:GetText() == "Group" and ed:GetText() == "Group", "in a fight: flips to Group")
  FakeGame.click(O, ed, "LeftButton")
  check(orp.chatWay() == "say" and opt:GetText() == "Say" and ed:GetText() == "Say", "in a fight: flips back to Say")
  FakeGame.leaveCombat(O)
  check(#O.blocked == 0, "nothing blocked: " .. table.concat(O.blocked, "; "))
  check(#FakeGame.tainted(O) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(O), "; "))
end

-- ------------------------------------ no chip on the wheel or the tapped pie --
-- The Director, 18 Dec: "i don't think i want the toggle on the wheel it's clutter".
-- Neither the icon's wheel nor the tapped-open pie makes or shows a chip; lines still follow Say or Group.
local function mkPie(name)
  return mk(name, { charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }, hardware = true, bindingsXml = BINDINGS_XML })
end
local function ringButton(c, key)
  for _, rb in ipairs(c.ns.rpPieRing.buttons) do
    if rb.item and rb.sit and rb.sit.key == key and rb:IsMouseEnabled() then return rb end
  end
  error("no " .. key .. " on the ring", 2)
end
do
  -- the icon's wheel: no chip frame made or shown
  local C = mk("Kettle Brewgut")
  local CW, crp = C.ns.rpWheel, C.ns.rp
  testLine(C)
  slash(C, "/rp")
  local icon = C.env.FantasyForceRpIcon
  FakeGame.click(C, icon, "LeftButton")
  tick(C, 0.4)
  check(CW.shown(), "the icon's wheel is open")
  check(CW.chip == nil, "no chip on the wheel")
  check(#C.env.FantasyForceRpWheel._children == #CW.slices,
    "wheel has only its slice buttons, no chip frame: " .. #C.env.FantasyForceRpWheel._children .. " vs " .. #CW.slices)
  check(#crp.chatToggles == 0, "the wheel registers no chat toggle")
  local ix, iy = centre(C, icon)
  cursor.x, cursor.y = ix, iy - 34
  check(FakeGame.clickTarget(C) == nil, "nothing under the icon's middle takes a click")
  -- lines from the wheel still obey Say or Group
  party(C, true)
  crp.setChatWay("group")
  local n = #(C.said or {})
  FakeGame.click(C, sliceFor(C, "test"), "LeftButton")
  check(sent(C, n) == "EMOTE: grins. / PARTY: Both, mon.", "wheel line obeys Group: " .. sent(C, n))
  tick(C, 0.4)
  check(#FakeGame.tainted(C) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(C), "; "))

  -- the tapped-open pie: no chip frame made or shown
  local P = mkPie("Pip Tusk")
  local PW, prp = P.ns.rpWheel, P.ns.rp
  testLine(P)
  P.ns.rpPie.setKey("Q")
  local CX, CY = 720, 430
  cursor.x, cursor.y = CX, CY
  FakeGame.keyDown(P, "Q")
  tick(P, 0.05)
  FakeGame.keyUp(P, "Q")
  tick(P, 0.3)
  check(PW.shown() and not PW.held, "a tap leaves the pie open")
  check(PW.chip == nil, "no chip on the tapped pie")
  check(#P.env.FantasyForceRpWheel._children == #PW.slices,
    "tapped pie has only its slice buttons, no chip frame: " .. #P.env.FantasyForceRpWheel._children .. " vs " .. #PW.slices)
  check(#prp.chatToggles == 0, "the pie registers no chat toggle")
  cursor.x, cursor.y = CX, CY - 34
  check(FakeGame.clickTarget(P) == nil, "nothing under the tapped pie's middle takes a click")
  -- lines from the tapped pie still obey Say or Group, in a fight too
  party(P, true)
  prp.setChatWay("group")
  FakeGame.click(P, sliceFor(P, "talk"), "LeftButton")
  tick(P, 0.7)
  n = #(P.said or {})
  FakeGame.click(P, ringButton(P, "test"), "LeftButton")
  check(sent(P, n) == "EMOTE: grins. / PARTY: Both, mon.", "tapped pie line obeys Group: " .. sent(P, n))
  tick(P, 0.4)
  FakeGame.enterCombat(P)
  prp.setChatWay("say")
  cursor.x, cursor.y = CX, CY
  FakeGame.keyDown(P, "Q")
  tick(P, 0.05)
  FakeGame.keyUp(P, "Q")
  tick(P, 0.3)
  FakeGame.click(P, sliceFor(P, "talk"), "LeftButton")
  tick(P, 0.7)
  n = #P.said
  FakeGame.click(P, ringButton(P, "test"), "LeftButton")
  check(sent(P, n) == "EMOTE: grins. / SAY: Both, mon.", "in a fight, the line goes to /say: " .. sent(P, n))
  FakeGame.leaveCombat(P)
  check(#P.blocked == 0, "nothing blocked: " .. table.concat(P.blocked, "; "))
  check(#FakeGame.tainted(P) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(P), "; "))
end
