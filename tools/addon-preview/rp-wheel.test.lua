-- The RP wheel (RpWheel.lua) on a pretend troll mage (run by kos.test.ts): the Fantasy Force icon that floats on the
-- screen, the situations fanning out round it when it's clicked, what each click does, closing, and the screen edge.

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

local cursor = { x = 100, y = 300 } -- where the mouse is, in screen units from the bottom left

-- (each character has kept the default voice, so the icon opens the wheel: rp-wizard.test.lua and rp-welcome.test.lua
-- test opening with no voice kept; and has Talk in one bubble off, so every situation is a button of its own here:
-- Talk, the default, is rp-pie-talk.test.lua's, on the wheel too)
local function mk(name, race, extra)
  local opts = { name = name, class = "MAGE", race = race, faction = "Horde", sources = SOURCES, db = {},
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

local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" })
local W = Z.ns.rpWheel
check(W, "RpWheel.lua loads")

-- ------------------------------------------------------------- the layout --
-- layout(n, cx, cy, screenW, screenH): where n buttons go round an icon at (cx, cy), as offsets from it (y up, as the
-- game's), in order. Every button whole on the screen, none on another, none on the icon.
local SW, SH = 1440, 870

local function onScreen(spots, cx, cy)
  local r = W.BTN / 2
  for i, p in ipairs(spots) do
    local x, y = cx + p.x, cy + p.y
    if x - r < 0 or x + r > SW or y - r < 0 or y + r > SH then return false, i end
  end
  return true, "-"
end

local function apart(spots)
  for i = 1, #spots do
    if math.sqrt(spots[i].x ^ 2 + spots[i].y ^ 2) < (W.BTN + W.ICON) / 2 then return false, "on the icon: " .. i end
    for j = i + 1, #spots do
      local d = math.sqrt((spots[i].x - spots[j].x) ^ 2 + (spots[i].y - spots[j].y) ^ 2)
      if d < W.BTN + 2 then return false, i .. " on " .. j end
    end
  end
  return true, "-"
end

do
  -- 14 in the middle of the screen: one even ring, the first at the top, going clockwise
  local spots = W.layout(14, SW / 2, SH / 2, SW, SH)
  check(#spots == 14, "a spot per button: " .. #spots)
  local r1 = math.sqrt(spots[1].x ^ 2 + spots[1].y ^ 2)
  for i, p in ipairs(spots) do
    check(math.abs(math.sqrt(p.x ^ 2 + p.y ^ 2) - r1) < 0.5, "one ring: button " .. i .. " is as far out as the first")
  end
  check(math.abs(spots[1].x) < 0.5 and spots[1].y > 0, "the first situation straight above the icon")
  check(spots[2].x > 0 and spots[14].x < 0, "then clockwise")
  check(apart(spots), "no button on another: " .. tostring(select(2, apart(spots))))
  check(r1 <= 130, "a compact ring, not a wide one: radius " .. r1)

  -- a few: a small ring, still clear of the icon
  local few = W.layout(3, SW / 2, SH / 2, SW, SH)
  check(#few == 3 and apart(few), "three buttons, apart")
  check(math.sqrt(few[1].x ^ 2 + few[1].y ^ 2) <= r1, "a few buttons sit no further out than 14")

  -- many (situations of your own): a second ring, still whole on the screen
  local many = W.layout(30, SW / 2, SH / 2, SW, SH)
  check(#many == 30 and apart(many), "30 buttons, none on another: " .. tostring(select(2, apart(many))))
  check(onScreen(many, SW / 2, SH / 2), "30 buttons on the screen")
end

-- near an edge the buttons fan out on the open side: every one whole on the screen, wherever the icon sits
do
  local places = { { 26, SH / 2, "the left edge" }, { SW - 26, SH / 2, "the right edge" }, { SW / 2, 26, "the bottom" },
    { SW / 2, SH - 26, "the top" }, { 26, 26, "the bottom left corner" }, { SW - 26, SH - 26, "the top right corner" },
    { 26, SH - 26, "the top left corner" }, { SW - 26, 26, "the bottom right corner" }, { 120, SH / 2, "near the left" } }
  for _, at in ipairs(places) do
    local cx, cy, where = at[1], at[2], at[3]
    for _, n in ipairs({ 3, 14, 24 }) do
      local spots = W.layout(n, cx, cy, SW, SH)
      check(#spots == n, n .. " spots at " .. where)
      local ok, i = onScreen(spots, cx, cy)
      check(ok, "at " .. where .. ", " .. n .. " buttons all on the screen (not button " .. tostring(i) .. ")")
      local fine, why = apart(spots)
      check(fine, "at " .. where .. ", " .. n .. " buttons apart (" .. tostring(why) .. ")")
    end
  end
  -- at the left edge they open to the right
  for _, p in ipairs(W.layout(14, 26, SH / 2, SW, SH)) do check(p.x > -0.5, "at the left edge no button is left of the icon") end
  for _, p in ipairs(W.layout(14, SW / 2, SH - 26, SW, SH)) do check(p.y < 0.5, "at the top no button is above the icon") end
  local high = W.layout(14, SW - 26, SH / 2, SW, SH)
  check(high[1].y > 0 and high[1].y >= high[14].y, "at the right edge the first situation is still the highest")
end

-- ================================================================ in game --

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function shown(f) return f and f:IsVisible() and true or false end
local function icon(c) return c.env.FantasyForceRpIcon end
local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end
-- a press as the mouse makes it: down, up, then the click
local function press(c, f, button)
  if f._scripts.OnMouseDown then f._scripts.OnMouseDown(f, button or "LeftButton") end
  if f._scripts.OnMouseUp then f._scripts.OnMouseUp(f, button or "LeftButton") end
  FakeGame.click(c, f, button or "LeftButton")
end
local function centre(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return l + w / 2, b + h / 2
end

-- ---------------------------------------------------------------- the icon --
do
  check(not shown(icon(Z)), "no icon until /rp (the whole guild runs this addon)")
  check(not Z.env.FantasyForceRpBar, "and the old bar is gone")
  slash(Z, "/rp")
  local b = icon(Z)
  check(shown(b) and Z.env.FantasyForceCharDB.rpIcon == true, "/rp shows the icon, remembered for this character")
  check(b:GetWidth() == W.ICON and b:GetHeight() == W.ICON, "one round icon, " .. W.ICON .. " across")
  check(b.icon and b.icon._texture == "Interface\\AddOns\\FantasyForce\\Media\\Icon", "the addon's own icon")
  check(b.ring and b.ring._texture == "Interface\\AddOns\\FantasyForce\\Media\\RpRing", "in a gold ring")
  check(b:IsMovable() and b._clamped and b._drag, "it drags anywhere, and stays on the screen")

  -- its circle is smooth at any size: trilinear, never snapped to whole pixels
  for name, t in pairs({ glow = b.glow, icon = b.icon, ring = b.ring }) do
    check(t._filter ~= "TRILINEAR", name .. " never requests TRILINEAR (Forever 1.60.1 crash guard)")
    check(t._snap == false and t._snapBias == 0, name .. " isn't snapped to the pixel grid")
  end
  -- an older client, whose SetTexture takes only a path and which has no pixel snapping, still gets the picture
  local old = {}
  function old:SetTexture(path, ...)
    if select("#", ...) > 0 then error("Usage: SetTexture(path)") end
    self.path = path
    return path ~= "missing"
  end
  check(W.smoothTex(old, W.RING_TEX) == true and old.path == W.RING_TEX, "an older client gets the plain picture")
  check(W.smoothTex(old, "missing") == false, "and a picture it lacks still says so")

  -- the ring's picture: both edges fade in over more than one pixel, and the outer one is soft before the picture ends
  local raw = HOST_readMedia("RpRing.tga")
  local w, h = raw:byte(13) + raw:byte(14) * 256, raw:byte(15) + raw:byte(16) * 256
  local soft, solid = 0, 0
  for x = 0, w - 1 do
    local alpha = raw:byte(18 + (math.floor(h / 2) * w + x) * 4 + 4)
    if alpha >= 250 then solid = solid + 1 elseif alpha > 5 then soft = soft + 1 end
    if x == 0 or x == w - 1 then check(alpha <= 12, "all but clear at the picture's own edge, so it never cuts off: " .. alpha) end
  end
  check(solid > 20 and soft >= 8, "a solid gold band with soft edges: " .. solid .. " solid, " .. soft .. " soft")

  -- hovering: its name and how to use it
  b._scripts.OnEnter(b)
  local tip = table.concat(Z.tooltip._lines, " ")
  check(Z.tooltip._shown and Z.tooltip._text == "Fantasy Force", "the tooltip names it: " .. tostring(Z.tooltip._text))
  check(tip:find("Click", 1, true) and tip:find("Right-click", 1, true) and tip:find("Drag", 1, true) and tip:find("/rp", 1, true),
    "and says how to use it: " .. tip)
  b._scripts.OnLeave(b)

  -- dragged: it stays where it's dropped, for the account
  b._scripts.OnDragStart(b, "LeftButton")
  b._points[1].x, b._points[1].y = 300, 500
  b._scripts.OnDragStop(b)
  local x, y = centre(Z, b)
  local pos = Z.db().windows and Z.db().windows.RpIcon
  check(pos and pos.point, "where it was dropped is saved")
  check(math.abs(x - (300 + W.ICON / 2)) < 1 and math.abs(y - (500 - W.ICON / 2)) < 1, "and it's there: " .. x .. ", " .. y)

  -- after a reload: shown, in the same place
  local Z2 = mk("Zuljin Ashtusk", { "Troll", "Troll" }, { db = Z.db(), charDB = Z.env.FantasyForceCharDB })
  check(shown(icon(Z2)), "the icon is back after a reload")
  local x2, y2 = centre(Z2, icon(Z2))
  check(math.abs(x2 - x) < 1 and math.abs(y2 - y) < 1, "where it was left: " .. x2 .. ", " .. y2)
  -- another character on the account: hidden (shown is per character), but it would sit in the same place
  local Alt = mk("Vol Alt", { "Troll", "Troll" }, { db = Z.db() })
  check(not shown(icon(Alt)), "another character's stays hidden until their own /rp")

  -- right-click: the editor
  FakeGame.click(Z, b, "LeftButton")
  check(not (Z.ns.rpWheel.shown()), "the press that ended a drag opens nothing")
  press(Z, b, "RightButton")
  check(shown(Z.env.FantasyForceRpEdit), "right-clicking the icon opens the editor")
  Z.env.FantasyForceRpEdit:Hide()

  slash(Z2, "/rp")
  check(not shown(icon(Z2)) and Z2.env.FantasyForceCharDB.rpIcon == false, "/rp again hides it")
  slash(Z2, "/rp show")
  check(shown(icon(Z2)), "/rp show shows it")
  slash(Z2, "/rp hide")
  check(not shown(icon(Z2)), "/rp hide hides it")

  local H = mk("Brightly Human", { "Human", "Human" })
  slash(H, "/rp")
  check(shown(icon(H)), "every race has lines now: the icon shows for a human too")
  check(#FakeGame.tainted(Z) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(Z), "; "))
end

-- --------------------------------------------------------------- the wheel --
local R = Z.ns.RpLines
local function slices(c)
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit then out[#out + 1] = b end end
  return out
end
local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
-- the game's frames going by: OnUpdate at 60 a second
local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do FakeGame.update(c, 1 / 60) end
end
local function lineOf(c, key, text)
  local sit = R.find(c.ns.rp.list(), key)
  for _, l in ipairs(sit.lines) do if l.text == text then return l end end
  return nil
end
-- the line of a situation that went out as messages n+1 on: its messages (to chat, /say by default) are what was sent
local function sentLine(c, key, n, chat)
  local sit = R.find(c.ns.rp.list(), key)
  local got = {}
  for i = n + 1, #(c.said or {}) do got[#got + 1] = c.said[i].chatType .. ":" .. c.said[i].msg end
  for _, l in ipairs(sit and sit.lines or {}) do
    local want = {}
    for _, m in ipairs(R.outgoing(l, chat or "SAY")) do want[#want + 1] = m.chatType .. ":" .. m.text end
    if #want > 0 and table.concat(want, "|") == table.concat(got, "|") then return l end
  end
  return nil
end
local function rectOf(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return { l = l, b = b, r = l + w, t = b + h }
end
local function overlap(a, b) return a.l < b.r and b.l < a.r and a.b < b.t and b.b < a.t end
-- a press and release of the mouse where the cursor is, seen by the frames' OnUpdate
local function clickAt(c, x, y)
  cursor.x, cursor.y = x, y
  c.mouseDown = true
  tick(c, 0.05)
  c.mouseDown = false
  tick(c, 0.02)
end

do
  local C = mk("Kettle Brewgut", { "Troll", "Troll" })
  slash(C, "/rp")
  local b = icon(C)
  local CW = C.ns.rpWheel
  local list = C.ns.rp.list()

  -- click: the situations fan out round the icon
  press(C, b)
  check(CW.shown(), "a click on the icon opens the wheel")
  local s = slices(C)
  check(#s == #list, "a button per situation: " .. #s)
  local icons = {}
  for i, x in ipairs(s) do
    check(x.sit.key == list[i].key, "in order: " .. x.sit.key)
    check(x.icon._texture == R.iconOf(list[i]), list[i].label .. " shows its picture: " .. tostring(x.icon._texture))
    check(not icons[x.icon._texture], list[i].label .. "'s picture is its own")
    icons[x.icon._texture] = true
    check(x.ring._texture == "Interface\\AddOns\\FantasyForce\\Media\\RpRing", "in the gold ring")
    check(x.label._text == list[i].label, "with its name, for the mouse")
  end

  -- the opening: out from the icon, growing and fading in, the first ahead of the last, open in 0.2 to 0.3 s
  check(CW.OPEN_T + CW.OPEN_SPREAD >= 0.2 and CW.OPEN_T + CW.OPEN_SPREAD <= 0.3, "the opening takes 0.2 to 0.3 s")
  local cx, cy = centre(C, b)
  tick(C, 0.05)
  local first, last = s[1], s[#s]
  check(shown(first) and first:GetAlpha() < 1, "the first is on its way, still fading in: " .. first:GetAlpha())
  local fx, fy = centre(C, first)
  local far = math.sqrt(first.spot.x ^ 2 + first.spot.y ^ 2)
  check(math.sqrt((fx - cx) ^ 2 + (fy - cy) ^ 2) < far and first:GetWidth() < W.BTN, "short of its place, and smaller")
  check(last.p < first.p, "the last starts after the first")
  tick(C, 0.25)
  for _, x in ipairs(s) do
    local x0, y0 = centre(C, x)
    check(x.p == 1 and x:GetAlpha() == 1 and math.abs(x:GetWidth() - W.BTN) < 0.01, x.sit.label .. " is open by 0.3 s")
    check(math.abs(x0 - (cx + x.spot.x)) < 0.01 and math.abs(y0 - (cy + x.spot.y)) < 0.01, x.sit.label .. " in its place")
    check(x.label:GetAlpha() == 0, "names hidden until the mouse is on one")
  end
  check(C.env.FantasyForceRpIcon:GetFrameStrata() == "HIGH", "the icon over the wheel's backing while it's open")
  C.tooltip:Hide()
  b._scripts.OnEnter(b)
  check(not C.tooltip._shown, "no tooltip on the icon while the wheel is open: " .. tostring(C.tooltip._text))
  b._scripts.OnLeave(b)

  -- a button sweeping out under a resting mouse takes it only once it's nearly in place (no tooltip flashing by)
  press(C, b)
  check(not s[1]:IsMouseEnabled(), "closing: the buttons take no mouse")
  tick(C, 0.3)
  press(C, b)
  tick(C, 1 / 60)
  check(not s[1]:IsMouseEnabled(), "a button just setting out takes no mouse")
  tick(C, 0.3)
  for _, x in ipairs(s) do check(x:IsMouseEnabled(), x.sit.label .. " takes the mouse once open") end

  -- under the mouse: a little larger, its name, and a tooltip with its name, a line and the three clicks
  local water = sliceFor(C, "water")
  water._scripts.OnEnter(water)
  tick(C, 0.15)
  check(water:GetWidth() > W.BTN * 1.1 and water:GetWidth() <= W.BTN * 1.2, "under the mouse a button grows a little: " .. water:GetWidth())
  check(water.label:GetAlpha() == 1, "and its name shows")
  local tip = table.concat(C.tooltip._lines, " ")
  check(C.tooltip._shown and C.tooltip._text == "Water", "the tooltip names it: " .. tostring(C.tooltip._text))
  check(tip:find(R.find(list, "water").lines[1].text, 1, true), "with a sample line: " .. tip)
  check(tip:find("Click", 1, true) and tip:find("Right-click: pick", 1, true) and tip:find("to /say", 1, true)
    and tip:find("Shift: your group", 1, true) and tip:find("Alt: emote only", 1, true), "and what each click does: " .. tip)
  check(not tip:find("typing in", 1, true), "the chat box no longer decides")
  -- the tooltip sits cleanly below (or above near bottom edge) the entire wheel, clear of slices & labels
  local tp = C.tooltip._points[1]
  local tl, tb, tw, th = FakeGame.rect(C, tp.rel)
  local tipY = tb + FakeGame.POINTS[tp.relPoint][2] * th + tp.y
  local name = rectOf(C, water.label)
  check((tp.point == "TOP" and tipY <= name.b) or (tp.point == "BOTTOM" and tipY >= name.t),
    "the tooltip sits clear of the button's label and the wheel's center")
  check(water:GetFrameLevel() > sliceFor(C, "portal"):GetFrameLevel(), "a button under the mouse lies over its neighbours")
  -- on another slice away from the bottom edge: still anchored below the wheel at TOOLTIP strata
  local death = sliceFor(C, "death")
  death._scripts.OnEnter(death)
  check(C.tooltip._points[1].point == "TOP" and C.tooltip:GetFrameStrata() == "TOOLTIP",
    "a button on the wheel: its tooltip sits below the wheel at TOOLTIP strata")
  death._scripts.OnLeave(death)
  water._scripts.OnLeave(water)
  tick(C, 0.15)
  check(math.abs(water:GetWidth() - W.BTN) < 0.01 and water.label:GetAlpha() == 0, "back when the mouse leaves")

  -- click: a random line of that situation, and the wheel closes
  local n = #(C.said or {})
  press(C, water)
  check(sentLine(C, "water", n), "a click says a water line")
  check(not CW.shown(), "and the wheel closes")
  -- the closing: the same played back, the last first, faster
  check(CW.CLOSE_T + CW.CLOSE_SPREAD < CW.OPEN_T + CW.OPEN_SPREAD, "closing is quicker than opening")
  tick(C, 0.04)
  check(shown(C.env.FantasyForceRpWheel) and s[#s].p < s[1].p, "folding back, the last first")
  tick(C, 0.14)
  check(not shown(C.env.FantasyForceRpWheel), "gone by 0.18 s")
  check(C.env.FantasyForceRpIcon:GetFrameStrata() == "MEDIUM", "and the icon back under your windows")

  -- Group in a party: a click goes to the party; shift-click to /say, that once (the toggle: rp-say-toggle.test.lua)
  press(C, b)
  tick(C, 0.3)
  C.ns.rp.setChatWay("group")
  C.env.IsInGroup = function() return true end
  n = #C.said
  press(C, sliceFor(C, "hello"))
  check(sentLine(C, "hello", n, "PARTY"), "Group in a party: to the party")
  check(not CW.shown(), "and the wheel closes")
  tick(C, 0.3)
  press(C, b)
  tick(C, 0.3)
  C.shift = true
  n = #C.said
  press(C, sliceFor(C, "hello"))
  check(sentLine(C, "hello", n, "SAY") and C.said[#C.said].chatType ~= "PARTY", "shift-click: /say, that once")
  -- tooltip in Group mode (party and raid) says Shift goes to /say
  tick(C, 0.3)
  press(C, b)
  tick(C, 0.3)
  local hs = sliceFor(C, "hello")
  hs._scripts.OnEnter(hs)
  local gtip = table.concat(C.tooltip._lines, " ")
  check(gtip:find("to your party. Shift: /say.", 1, true), "Group tooltip in party: " .. gtip)
  C.env.IsInRaid = function() return true end
  hs._scripts.OnEnter(hs)
  gtip = table.concat(C.tooltip._lines, " ")
  check(gtip:find("to your raid. Shift: /say.", 1, true), "Group tooltip in raid: " .. gtip)
  hs._scripts.OnLeave(hs)
  -- Say in raid / party / solo: Shift-click inverts to RAID / PARTY / SAY
  C.ns.rp.setChatWay("say")
  n = #C.said
  press(C, hs)
  check(sentLine(C, "hello", n, "RAID"), "Say in raid, shift-click: RAID")
  tick(C, 0.3)
  C.env.IsInRaid = nil
  press(C, b)
  tick(C, 0.3)
  n = #C.said
  press(C, sliceFor(C, "hello"))
  check(sentLine(C, "hello", n, "PARTY"), "Say in party, shift-click: PARTY")
  tick(C, 0.3)
  -- picker row click: Say + Shift -> PARTY, Group + Shift -> SAY
  press(C, b)
  tick(C, 0.3)
  press(C, sliceFor(C, "hello"), "RightButton")
  n = #C.said
  FakeGame.click(C, C.env.FantasyForceRpMenu.buttons[1])
  check(sentLine(C, "hello", n, "PARTY"), "Say in party, Shift-click in picker: PARTY")
  tick(C, 0.3)
  C.ns.rp.setChatWay("group")
  press(C, b)
  tick(C, 0.3)
  press(C, sliceFor(C, "hello"), "RightButton")
  n = #C.said
  FakeGame.click(C, C.env.FantasyForceRpMenu.buttons[1])
  check(sentLine(C, "hello", n, "SAY") and C.said[#C.said].chatType ~= "PARTY", "Group in party, Shift-click in picker: SAY")
  tick(C, 0.3)
  C.ns.rp.setChatWay("say")
  C.env.IsInGroup = nil
  press(C, b)
  tick(C, 0.3)
  n = #C.said
  press(C, sliceFor(C, "hello"))
  check(sentLine(C, "hello", n, "SAY"), "Say solo, shift-click: SAY fallback")
  C.shift, C.env.IsInGroup = false, nil
  C.ns.rp.setChatWay("say")
  tick(C, 0.3)

  -- right-click: that situation's picker, bottom-right of cursor; picking a line says it and closes the wheel
  local prevCx, prevCy = cursor.x, cursor.y
  cursor.x, cursor.y = 220, 650
  press(C, b)
  tick(C, 0.3)
  local portal = sliceFor(C, "portal")
  press(C, portal, "RightButton")
  local m = C.env.FantasyForceRpMenu
  check(shown(m) and CW.shown(), "right-click opens the situation's picker, the wheel stays open")
  local rows = {}
  for _, r in ipairs(m.buttons) do if r._shown then rows[#rows + 1] = r end end
  local lines = R.find(list, "portal").lines
  check(#rows == #lines + 2 and rows[#rows - 1].text._text == "Put on action bar" and rows[#rows].text._text == "Wheel spells...",
    "every portal line, then Put on action bar and Wheel spells...: " .. #rows)
  local mr = rectOf(C, m)
  check(math.abs(mr.l - (cursor.x + 4)) <= 1 and math.abs(mr.t - (cursor.y - 4)) <= 1,
    "the picker opens with its TOPLEFT bottom-right of cursor (" .. cursor.x .. "," .. cursor.y .. "), got (" .. mr.l .. "," .. mr.t .. ")")
  check(rows[3].text._text:find(lines[3].text, 1, true), "each line as it reads")
  press(C, portal, "RightButton")
  check(not shown(m) and CW.shown(), "a second right-click closes the picker")
  press(C, portal, "RightButton")
  check(shown(m), "and a third opens it again")
  check(C.ns.ff.ui.openMenu and C.ns.ff.ui.menuFrame, "one menu part for the tag menu and the picker")
  n = #C.said
  FakeGame.click(C, rows[3])
  check(sentLine(C, "portal", n) == lines[3], "picking a line says it")
  check(not CW.shown() and not shown(m), "and the wheel closes")
  cursor.x, cursor.y = prevCx, prevCy
  tick(C, 0.3)

  -- closing: the icon again
  press(C, b)
  tick(C, 0.3)
  press(C, b)
  check(not CW.shown(), "clicking the icon again closes it")
  tick(C, 0.3)
  -- Escape
  press(C, b)
  tick(C, 0.3)
  check(FakeGame.pressEscape(C), "Escape is taken")
  check(not CW.shown(), "Escape closes it")
  tick(C, 0.05)
  check(shown(C.env.FantasyForceRpWheel), "with its animation")
  tick(C, 0.3)
  check(not shown(C.env.FantasyForceRpWheel), "then it's gone")
  -- a click anywhere else
  press(C, b)
  tick(C, 0.3)
  clickAt(C, 1300, 760)
  check(not CW.shown(), "a click anywhere else closes it")
  tick(C, 0.3)
  -- but a press on one of its buttons, or the press that opened it, doesn't
  cursor.x, cursor.y = cx, cy
  C.mouseDown = true
  press(C, b)
  tick(C, 0.3)
  C.mouseDown = false
  tick(C, 0.05)
  check(CW.shown(), "the press that opened it is no click outside")
  local hx, hy = centre(C, sliceFor(C, "hello"))
  clickAt(C, hx, hy)
  check(CW.shown(), "a press on a situation is that situation's click, not a click outside")

  -- in a fight it opens too; the game takes no chat from addons there, so a press gets one note
  FakeGame.enterCombat(C)
  check(CW.shown(), "a fight starting leaves it open")
  n = #C.said
  press(C, sliceFor(C, "fight"))
  check(FakeGame.combatNoted(C, n) and not CW.shown(), "a fight line in combat: the one note, and it closes")
  FakeGame.leaveCombat(C)
  check(#C.blocked == 0, "nothing blocked: " .. table.concat(C.blocked, "; "))
  tick(C, 0.3)

  -- the screen edge: dragged into the top left corner, it opens whole on the screen
  b._scripts.OnMouseDown(b, "LeftButton")
  b._scripts.OnDragStart(b, "LeftButton")
  b._points[1].x, b._points[1].y = 0, SH
  b._scripts.OnDragStop(b)
  press(C, b)
  tick(C, 0.3)
  for _, x in ipairs(slices(C)) do
    local r = rectOf(C, x)
    check(r.l >= 0 and r.r <= SW and r.b >= 0 and r.t <= SH, x.sit.label .. " whole on the screen in the corner")
    check(not overlap(r, rectOf(C, b)), x.sit.label .. " clear of the icon")
  end
  press(C, b)
  tick(C, 0.3)

  -- a new situation in the editor gets a button on the wheel, with its own picture
  R.addSituation(C.db(), C.ns.rp.who(), "Fishing")
  C.ns.rp.changed()
  press(C, b)
  tick(C, 0.3)
  local fish = sliceFor(C, "fishing")
  check(shown(fish) and fish.icon._texture == R.iconOf(fish.sit), "a situation of your own is on the wheel")
  check(#FakeGame.tainted(C) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(C), "; "))
end

-- A line picked from the picker goes first thing in the row's own click, before the picker closes. Closing it first
-- ran its OnHide in the click: the tooltip's hide and, on Forever's controller interface, our Escape binding's change
-- (ClearOverrideBindings). The game then blocked the line ("Interface action failed because of an AddOn", and our
-- "the game blocked that line (UNKNOWN())"), while a plain click on a situation, which sends first, went.
do
  local P = mk("Pad Picker", { "Troll", "Troll" }, { gamepad = true })
  slash(P, "/rp")
  local b = icon(P)
  local PW = P.ns.rpWheel
  press(P, b)
  tick(P, 0.3)
  press(P, sliceFor(P, "portal"), "RightButton")
  local m = P.env.FantasyForceRpMenu
  check(shown(m), "the picker is open")
  local order = {}
  local send, clear, set = P.env.C_ChatInfo.SendChatMessage, P.env.ClearOverrideBindings, P.env.SetOverrideBindingClick
  P.env.C_ChatInfo.SendChatMessage = function(...) order[#order + 1] = "send" return send(...) end
  P.env.ClearOverrideBindings = function(...) order[#order + 1] = "binding" return clear(...) end
  P.env.SetOverrideBindingClick = function(...) order[#order + 1] = "binding" return set(...) end
  m:HookScript("OnHide", function() order[#order + 1] = "picker hidden" end)
  local row
  for _, r in ipairs(m.buttons) do if r._shown then row = r break end end
  local n, pending = #(P.said or {}), #timers
  FakeGame.click(P, row)
  check(#P.said > n, "the picked line went: " .. (#P.said - n))
  check(order[1] == "send", "it went first in the row's click, before the picker closed: " .. table.concat(order, ", "))
  check(#timers <= pending + 1, "and in the click itself, not after a timer (only its animation waits)")
  check(not shown(m) and not PW.shown(), "then the picker and the wheel close")
  P.env.C_ChatInfo.SendChatMessage, P.env.ClearOverrideBindings, P.env.SetOverrideBindingClick = send, clear, set
end

-- The RP button's own sound (the Director's pick, 17 Dec: parchment and gold): an open from its bag as the wheel fans
-- out, a close as it folds back, on the SFX channel and in place of the game's menu clicks. Never the same take twice
-- running; the rare fifth open now and then.
do
  local C = mk("Kettle Brewgut", { "Troll", "Troll" })
  slash(C, "/rp")
  local b = icon(C)
  local CW = C.ns.rpWheel
  local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
  local opens, closes, seen = {}, {}, {}
  local function took(kind)
    local got = C.soundFiles[#C.soundFiles]
    check(got and got.channel == "SFX", kind .. " plays on the SFX channel")
    local prefix = MEDIA .. (kind == "open" and "RpOpen" or "RpClose")
    local n = got.path:sub(1, #prefix) == prefix and got.path:sub(#prefix + 1):match("^(%d)%.ogg$")
    check(n, kind .. " plays one of its takes: " .. tostring(got.path))
    return tonumber(n)
  end
  for i = 1, 40 do
    local files, kits = #C.soundFiles, #C.sounds
    press(C, b)
    check(CW.shown(), "press " .. i .. " opens the wheel")
    check(#C.soundFiles == files + 1, "one sound as it opens")
    opens[#opens + 1] = took("open")
    tick(C, 0.3)
    files = #C.soundFiles
    press(C, b)
    check(not CW.shown(), "press " .. i .. " closes it")
    check(#C.soundFiles == files + 1, "one sound as it closes")
    closes[#closes + 1] = took("close")
    tick(C, 0.3)
    for k = kits + 1, #C.sounds do
      check(C.sounds[k] ~= 850 and C.sounds[k] ~= 851, "and no longer the game's menu clicks")
    end
  end
  local rare = 0
  for i, n in ipairs(opens) do
    check(n >= 1 and n <= 5, "an open is take 1 to 5")
    if i > 1 then check(n ~= opens[i - 1], "never the same open twice running: " .. table.concat(opens, " ")) end
    if n == 5 then rare = rare + 1 else seen[n] = true end
  end
  check(rare >= 1 and rare <= 20, "the fifth is the rare one: " .. rare .. " of 40")
  check(seen[1] and seen[2] and seen[3] and seen[4], "and every everyday take turns up")
  for i, n in ipairs(closes) do
    check(n >= 1 and n <= 4, "a close is take 1 to 4")
    if i > 1 then check(n ~= closes[i - 1], "never the same close twice running: " .. table.concat(closes, " ")) end
  end

  -- RC31: pie menu icons show circular cooldown swipes for spells and items (and clear when ready)
  do
    local D = mk("CoolMage", { "Troll", "Troll" }, { known = { ["Conjure Water"] = true, ["Portal: Orgrimmar"] = true }, bags = { [0] = { { id = 6948, count = 1 } } } })
    local DW = D.ns.rpWheel
    local cdStart, cdDur = now - 5, 60
    D.env.C_Spell = D.env.C_Spell or {}
    D.env.C_Spell.GetSpellCooldown = function(sp)
      if sp == "Conjure Water" then return { startTime = cdStart, duration = cdDur, isEnabled = true } end
      return { startTime = 0, duration = 0, isEnabled = true }
    end
    D.env.GetItemCooldown = function(id)
      if id == 6948 then return now - 10, 3600, 1 end
      return 0, 0, 1
    end
    DW.open({ x = 700, y = 400 })
    tick(D, 0.3)
    local wb = sliceFor(D, "water")
    check(wb and wb.cooldown and wb.cooldown:IsShown(), "pie slice on spell cooldown shows Cooldown swipe")
    local hb = sliceFor(D, "hello")
    check(hb and hb.cooldown and not hb.cooldown:IsShown(), "Talk slice with no spell/item keeps Cooldown hidden")
    -- Clearing cooldown and firing SPELL_UPDATE_COOLDOWN hides the swipe live
    cdStart, cdDur = 0, 0
    D.fire("SPELL_UPDATE_COOLDOWN")
    check(not wb.cooldown:IsShown(), "SPELL_UPDATE_COOLDOWN clears finished swipe on open pie")
    -- Secret cooldown values never error
    local secretVal = setmetatable({}, { __lt = function() error("secret") end, __eq = function() error("secret") end })
    D.env.issecretvalue = function(v) return rawequal(v, secretVal) end
    D.env.C_Spell.GetSpellCooldown = function(sp)
      if sp == "Conjure Water" then return { startTime = secretVal, duration = secretVal, isEnabled = true } end
      return { startTime = 0, duration = 0, isEnabled = true }
    end
    D.fire("SPELL_UPDATE_COOLDOWN")
    check(wb.cooldown:IsShown(), "secret cooldown values safely show Cooldown without throwing")
    DW.close(true)
  end
end
