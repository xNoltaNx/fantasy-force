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
