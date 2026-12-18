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

-- ================================================================= the chip --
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
local function overlap(a, b) return a.l < b.r and b.l < a.r and a.b < b.t and b.b < a.t end
local function slices(c)
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit then out[#out + 1] = b end end
  return out
end
local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
-- a real click where the mouse is (the frame on top there takes it), seen by the frames' OnUpdate too
local function clickAt(c, x, y)
  cursor.x, cursor.y = x, y
  FakeGame.moveCursor(c, x, y)
  c.mouseDown = true
  tick(c, 1 / 60)
  local f = FakeGame.mouseClick(c, "LeftButton")
  c.mouseDown = false
  tick(c, 1 / 60)
  return f
end
-- whether a rect (l, b, r, t) touches a round button at (x, y), rad across half
local function onRound(rc, x, y, rad)
  local nx, ny = math.max(rc.l, math.min(x, rc.r)), math.max(rc.b, math.min(y, rc.t))
  return (nx - x) ^ 2 + (ny - y) ^ 2 < rad * rad
end
-- the chip sits clear of every slice's round button, each at its largest (under the mouse)
local function clear(c)
  local W = c.ns.rpWheel
  local cr = rectOf(c, W.chip)
  local f = c.env.FantasyForceRpWheel
  local fx, fy = centre(c, f)
  for _, b in ipairs(slices(c)) do
    if onRound(cr, fx + b.spot.x, fy + b.spot.y, W.BTN * W.HOVER / 2) then return false, b.sit.label end
  end
  return true, "-"
end

-- every wheel the layout can make, near an edge or not, few slices or many: the chip at its widest is on none of them
do
  local W = Z.ns.rpWheel
  local SW, SH = 1440, 870
  local hw, hh = W.CHIP_MAX / 2, W.CHIP_H / 2
  for _, at in ipairs({ { SW / 2, SH / 2 }, { 26, SH / 2 }, { SW - 26, SH / 2 }, { SW / 2, 26 }, { SW / 2, SH - 26 },
    { 26, 26 }, { SW - 26, SH - 26 }, { 120, 300 } }) do
    for _, n in ipairs({ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 18, 24, 30 }) do
      for _, y in ipairs({ W.CHIP_Y, -W.CHIP_Y }) do
        local rc = { l = -hw, r = hw, b = y - hh, t = y + hh }
        for i, s in ipairs(W.layout(n, at[1], at[2], SW, SH)) do
          check(not onRound(rc, s.x, s.y, W.BTN * W.HOVER / 2), "the chip on slice " .. i .. " of " .. n .. " at "
            .. at[1] .. ", " .. at[2])
        end
      end
    end
  end
  -- and never on the icon, nor on the pie's middle mark
  check(math.abs(W.CHIP_Y) - W.CHIP_H / 2 >= W.ICON / 2 and math.abs(W.CHIP_Y) - W.CHIP_H / 2 > W.DEAD,
    "clear of the icon and the middle")
end

-- on the icon's wheel: a small chip under the middle reads where lines go; a click flips it in place
-- a situation of c's own with one known line (action and speech), so what goes out is known
local function testLine(c)
  local cdb, cwho = c.db(), c.ns.rp.who()
  local s = c.ns.RpLines.addSituation(cdb, cwho, "Test")
  check(c.ns.RpLines.addLine(cdb, cwho, s.key, { kind = "emote", text = "grins. \"Both, mon.\"" }), "a test line")
  c.ns.rp.changed()
end
do
  local C = mk("Kettle Brewgut")
  local CW, crp = C.ns.rpWheel, C.ns.rp
  testLine(C)
  slash(C, "/rp")
  local icon = C.env.FantasyForceRpIcon
  FakeGame.click(C, icon, "LeftButton")
  tick(C, 0.4)
  local chip = CW.chip
  check(chip and shown(chip) and chip:GetAlpha() > 0.99, "the wheel shows the chip")
  check(chip.text._text == "Say", "it reads Say to start: " .. tostring(chip.text._text))
  local ok, on = clear(C)
  check(ok, "clear of every slice: not on " .. tostring(on))
  local ix, iy = centre(C, icon)
  local x, y = centre(C, chip)
  check(math.abs(x - ix) < 0.5 and y < iy, "just under the icon")
  local ir, cr = rectOf(C, icon), rectOf(C, chip)
  check(not overlap(ir, cr), "never on the icon")
  -- in a party: one click and it reads Party, the wheel still open; the next line goes to the party
  party(C, true)
  C.fire("GROUP_ROSTER_UPDATE")
  check(chip.text._text == "Say", "Say in a party still reads Say")
  check(clickAt(C, x, y) == chip, "a click there lands on the chip")
  check(crp.chatWay() == "group" and chip.text._text == "Party", "one click: Party: " .. tostring(chip.text._text))
  check(CW.shown(), "and the wheel stays open")
  tick(C, 0.2)
  ok, on = clear(C)
  check(ok, "still clear of every slice, reading Party: not on " .. tostring(on))
  local n = #(C.said or {})
  FakeGame.click(C, sliceFor(C, "test"), "LeftButton")
  check(sent(C, n) == "EMOTE: grins. / PARTY: Both, mon.", "the next line goes to the party: " .. sent(C, n))
  tick(C, 0.4)
  -- the party becomes a raid: it reads Raid
  FakeGame.click(C, icon, "LeftButton")
  tick(C, 0.4)
  raid(C, true)
  C.fire("GROUP_ROSTER_UPDATE")
  check(chip.text._text == "Raid", "in a raid it reads Raid: " .. tostring(chip.text._text))
  -- no group: Group, lines to /say till you join one
  raid(C, false)
  party(C, false)
  C.fire("GROUP_ROSTER_UPDATE")
  check(chip.text._text == "Group", "Group with no group reads Group: " .. tostring(chip.text._text))
  -- its tooltip: what it does, and Shift
  chip._scripts.OnEnter(chip)
  local tip = table.concat(C.tooltip._lines, " ")
  check(C.tooltip._shown and tip:find("/say", 1, true) and tip:find("Shift", 1, true), "its tooltip says what a click does and Shift: " .. tip)
  -- a click flips it back in place, the tooltip following
  FakeGame.click(C, chip, "LeftButton")
  check(crp.chatWay() == "say" and chip.text._text == "Say", "a click: Say again")
  tip = table.concat(C.tooltip._lines, " ")
  check(C.tooltip._text and C.tooltip._text:find("Say", 1, true) and tip:find("party or raid", 1, true), "the tooltip follows: " .. tip)
  chip._scripts.OnLeave(chip)
  -- the wheel closing takes it with it
  FakeGame.click(C, icon, "LeftButton")
  tick(C, 0.4)
  check(not shown(chip), "gone with the wheel")
  -- the icon at the screen's foot: the chip above the middle, whole on the screen
  icon:ClearAllPoints()
  icon:SetPoint("CENTER", C.env.UIParent, "BOTTOMLEFT", 400, 24)
  FakeGame.click(C, icon, "LeftButton")
  tick(C, 0.4)
  local _, cy = centre(C, chip)
  local _, iy2 = centre(C, icon)
  check(cy > iy2 and rectOf(C, chip).b >= 0, "at the screen's foot: above the middle, on the screen")
  ok, on = clear(C)
  check(ok, "and clear of every slice there: not on " .. tostring(on))
  FakeGame.click(C, icon, "LeftButton")
  tick(C, 0.4)
  check(#FakeGame.tainted(C) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(C), "; "))
end

-- ------------------------------------------------- Options and the editor --
-- the same toggle, "Lines to [ Say ]": in the FF window's Options (its Roleplay section, at its title's right end) and
-- in the editor (under Spell lines); a click on either flips it, and every one shows it at once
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
  -- a click on Options': Group, the editor too; in a party both read Party; a click on the editor's: Say, both
  FakeGame.click(O, opt, "LeftButton")
  check(orp.chatWay() == "group" and opt:GetText() == "Group" and ed:GetText() == "Group", "Options flips it: both Group")
  party(O, true)
  O.fire("GROUP_ROSTER_UPDATE")
  check(opt:GetText() == "Party" and ed:GetText() == "Party", "in a party both read Party")
  FakeGame.click(O, ed, "LeftButton")
  check(orp.chatWay() == "say" and opt:GetText() == "Say" and ed:GetText() == "Say", "the editor flips it back: both Say")
  -- and the wheel's chip with them
  slash(O, "/rp")
  FakeGame.click(O, O.env.FantasyForceRpIcon, "LeftButton")
  tick(O, 0.4)
  local chip = O.ns.rpWheel.chip
  check(chip.text._text == "Say", "the chip agrees")
  FakeGame.click(O, chip, "LeftButton")
  check(opt:GetText() == "Party" and ed:GetText() == "Party", "the chip flips them too")
  -- its tooltip says what a click does, and Shift
  opt._scripts.OnEnter(opt)
  local tip = table.concat(O.tooltip._lines, " ")
  check(O.tooltip._shown and tip:find("Click", 1, true) and tip:find("Shift", 1, true), "its tooltip: " .. tip)
  opt._scripts.OnLeave(opt)
  party(O, false)
  check(#FakeGame.tainted(O) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(O), "; "))
end

-- ---------------------------------------------------------- the RP pie --
-- held: no chip (a flick never meets it); tapped open: the chip, to click, over the slices' secure buttons
local function mkPie(name)
  return mk(name, { charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }, hardware = true, bindingsXml = BINDINGS_XML })
end
-- the button for situation key on the ring out now (Talk's)
local function ringButton(c, key)
  for _, rb in ipairs(c.ns.rpPieRing.buttons) do
    if rb.item and rb.sit and rb.sit.key == key and rb:IsMouseEnabled() then return rb end
  end
  error("no " .. key .. " on the ring", 2)
end
do
  local P = mkPie("Pip Tusk")
  local PW, prp = P.ns.rpWheel, P.ns.rp
  testLine(P)
  P.ns.rpPie.setKey("Q")
  local CX, CY = 720, 430
  cursor.x, cursor.y = CX, CY
  FakeGame.keyDown(P, "Q")
  tick(P, 0.3)
  local chip = PW.chip
  check(PW.shown() and PW.held and not shown(chip), "held: the pie, no chip")
  -- a flick down, through where the chip would be: the slice that way, never the chip
  local low
  for _, b in ipairs(slices(P)) do if not low or b.spot.y < low.spot.y then low = b end end
  cursor.x, cursor.y = CX, CY + PW.CHIP_Y
  tick(P, 0.1)
  check(not shown(chip) and not chip:IsMouseEnabled(), "a flick past its place: still no chip")
  check(low.hover, "the slice that way is picked: " .. low.sit.label)
  cursor.x, cursor.y = CX, CY
  FakeGame.keyUp(P, "Q")
  tick(P, 0.4)
  check(not PW.shown() and not shown(chip), "let go in the middle: closed")
  -- a tap: open to click
  FakeGame.keyDown(P, "Q")
  tick(P, 0.05)
  FakeGame.keyUp(P, "Q")
  tick(P, 0.3)
  check(PW.shown() and not PW.held, "a tap leaves the pie open")
  check(shown(chip) and chip:IsMouseEnabled() and chip.text._text == "Say", "tapped open: the chip, reading Say")
  local ok, on = clear(P)
  check(ok, "clear of every slice: not on " .. tostring(on))
  -- every corner of it is its own (over the casting slices' secure buttons), and every slice's middle is the slice's
  local rc = rectOf(P, chip)
  for _, pt in ipairs({ { rc.l + 1, rc.b + 1 }, { rc.r - 1, rc.b + 1 }, { rc.l + 1, rc.t - 1 }, { rc.r - 1, rc.t - 1 } }) do
    cursor.x, cursor.y = pt[1], pt[2]
    check(FakeGame.clickTarget(P) == chip, "its corner at " .. pt[1] .. ", " .. pt[2] .. " is the chip's")
  end
  local fx, fy = centre(P, P.env.FantasyForceRpWheel)
  for _, b in ipairs(slices(P)) do
    cursor.x, cursor.y = fx + b.spot.x, fy + b.spot.y
    check(FakeGame.clickTarget(P) ~= chip, b.sit.label .. "'s middle is never the chip's")
  end
  -- in a party, one click: Party, the pie still open
  party(P, true)
  P.fire("GROUP_ROSTER_UPDATE")
  local x, y = centre(P, chip)
  check(clickAt(P, x, y) == chip and chip.text._text == "Party" and PW.shown(), "one click: Party, the pie open")
  -- a ring out (Talk's, clicked): the chip goes with the pie behind it, and comes back
  FakeGame.click(P, sliceFor(P, "talk"), "LeftButton")
  tick(P, 0.3)
  check(not shown(chip) and not chip:IsMouseEnabled(), "a ring out: the chip goes with the pie behind it")
  FakeGame.click(P, sliceFor(P, "talk"), "LeftButton")
  tick(P, 0.4)
  check(shown(chip) and chip:IsMouseEnabled(), "the ring folds: the chip is back")
  -- the next line goes to the party (Talk's choices come out one after another: all of them in 0.7 s)
  FakeGame.click(P, sliceFor(P, "talk"), "LeftButton")
  tick(P, 0.7)
  local n = #(P.said or {})
  FakeGame.click(P, ringButton(P, "test"), "LeftButton")
  check(sent(P, n) == "EMOTE: grins. / PARTY: Both, mon.", "the next line goes to the party: " .. sent(P, n))
  tick(P, 0.4)

  -- --------------------------------------------------------- in a fight --
  -- a plain click: it flips in a fight, the line follows it, nothing blocked
  FakeGame.enterCombat(P)
  cursor.x, cursor.y = CX, CY
  FakeGame.keyDown(P, "Q")
  tick(P, 0.05)
  FakeGame.keyUp(P, "Q")
  tick(P, 0.3)
  check(shown(chip) and chip:IsMouseEnabled(), "tapped open in a fight: the chip")
  x, y = centre(P, chip)
  check(clickAt(P, x, y) == chip and prp.chatWay() == "say" and chip.text._text == "Say", "in a fight, a click: Say")
  FakeGame.click(P, sliceFor(P, "talk"), "LeftButton")
  tick(P, 0.7)
  n = #P.said
  FakeGame.click(P, ringButton(P, "test"), "LeftButton")
  check(sent(P, n) == "EMOTE: grins. / SAY: Both, mon.", "in a fight, the line goes to /say: " .. sent(P, n))
  FakeGame.leaveCombat(P)
  check(#P.blocked == 0, "nothing blocked: " .. table.concat(P.blocked, "; "))
  check(#FakeGame.tainted(P) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(P), "; "))
end
