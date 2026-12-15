-- Force Favors, the receive moment and the rank banner (FavorsFx.lua), on pretend clients (run by kos.test.ts):
-- what the game would draw, frame by frame, as ns.favorsFx.play runs a moment. The spec is
-- docs/design/favors/receive-build-notes.md; its sizes are mock px at 1280x720, here UI units (u = px x 768/720).

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end } -- the game's bit library
CombatLogGetCurrentEventInfo = function() return nil end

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

local ROSTER = {
  { name = "Azujin Rimetusk", class = "SHAMAN", level = 33, online = true, rank = "Member", rankIndex = 3 },
  { name = "Grukka Bonesaw", class = "WARRIOR", level = 40, online = true, rank = "Member", rankIndex = 3 },
}

local clients = {}
local function mk(name, class, extra)
  local c
  local opts = { name = name, class = class, sources = SOURCES, db = {}, charDB = {},
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return ROSTER end,
    sendAddon = function() return 0 end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  c = FakeGame.newClient(opts)
  c.env.UnitAffectingCombat = function() return c.combat and true or false end
  clients[#clients + 1] = c
  return c
end

local function shown(f) return f and f._shown and true or false end

-- ------------------------------------------------------------------ helpers --
local PX = 768 / 720 -- u per mock px
local FPS = 60

-- Plays sec seconds of frames (the game's OnUpdate), and the clock with them.
local function frames(c, sec)
  for _ = 1, math.floor(sec * FPS + 0.5) do
    FakeGame.update(c, 1 / FPS)
    check(c.ns.favorsFx.lastError == nil, "the driver failed: " .. tostring(c.ns.favorsFx.lastError))
    run(1 / FPS)
  end
end

-- What the moment draws (the chip aside): its shown textures whose file ends in `name`, seen (alpha above 0).
local function drawn(c, name)
  local out = {}
  local function walk(f)
    for _, r in ipairs(f._regions) do
      if r._kind == "Texture" and r._shown and (r._alpha or 1) > 0.001 and tostring(r._texture or ""):match(name .. "$") then
        out[#out + 1] = r
      end
    end
    for _, ch in ipairs(f._children) do
      if ch._shown and ch ~= c.env.FantasyForceFavorChip then walk(ch) end
    end
  end
  local root = c.env.FantasyForceFavorFX
  if root and root._shown then walk(root) end
  return out
end

-- Its shown words, by text (a pattern).
local function words(c, pattern)
  local out = {}
  local function walk(f)
    for _, r in ipairs(f._regions) do
      if r._kind == "FontString" and r._shown and (r._alpha or 1) > 0.001 and tostring(r._text or ""):match(pattern) then
        out[#out + 1] = r
      end
    end
    for _, ch in ipairs(f._children) do if ch._shown then walk(ch) end end
  end
  local root = c.env.FantasyForceFavorFX
  if root and root._shown then walk(root) end
  return out
end

-- A region's centre and size in UI units from the screen's bottom left.
local function box(c, r)
  local l, b, w, h = FakeGame.rect(c, r)
  check(l, "it's placed")
  return l + w / 2, b + h / 2, w, h
end

local function near(a, b, tol, msg)
  check(type(a) == "number" and math.abs(a - b) <= tol, msg .. ": " .. tostring(a) .. ", wanted " .. tostring(b) .. " +-" .. tol)
end

local AWARD = { awards = { { n = 1, line = "Tithed 20 Peacebloom to the Alchemy cause." } }, from = 12, total = 13 }

-- ------------------------------------------------------------------ an award --
local A = mk("Azujin Rimetusk", "SHAMAN")
A.fire("PLAYER_LOGIN")
local fx = A.ns.favorsFx
check(type(fx) == "table" and type(fx.play) == "function" and type(fx.test) == "function", "ns.favorsFx has play and test")
local F = A.env.FantasyForceFavorFX
check(F and not shown(F), "the moment's frame waits hidden")

fx.play(AWARD)
check(shown(F), "a moment shows it")
local cx, cy = A.screenW / 2, A.screenH / 2
frames(A, 0.3)
local coin = drawn(A, "Favor256")
check(#coin == 1, "one coin: " .. #coin)
local x, y, w, h = box(A, coin[1])
near(w, 112 * PX, 2, "the coin is 112 px")
near(x, cx, 3, "in the middle")
near(y, cy + 171 - 0.055 * w, 3, "hung from its pin, 171 u up")
check(#words(A, "^%+1 Favor$") == 1, "+1 Favor under it")

-- the flight into the purse: the minimap button
local button = A.ns.ff.ui.minimapButton
check(shown(button), "the minimap button is up")
local bx, by = box(A, button)
frames(A, 0.6) -- 0.9 s
coin = drawn(A, "Favor256")
check(#coin == 1, "still one coin in flight")
x, y, w = box(A, coin[1])
check(x > cx + 40 and x < bx, "on its way to the button: " .. x)
check(w < 112 * PX * 0.8, "shrinking as it goes")
check(#drawn(A, "FavorStar") > 0 and #drawn(A, "FavorGlow") > 3, "with its wake and pastel dust")
check(#words(A, "Favor") == 0, "the label has gone")
check(#A.sounds == 0, "no sound before the landing")
frames(A, 0.18) -- 1.08 s
check(#A.sounds == 0, "nor just before it")
frames(A, 0.04) -- 1.12 s
check(A.sounds[1] == 120 and #A.sounds == 1, "the chime as it lands (the loot window's coin)")
check(#drawn(A, "Favor256") == 0, "the coin is in the purse")
local flash
for _, g in ipairs(drawn(A, "FavorGlow")) do
  local gx, gy = box(A, g)
  if math.abs(gx - bx) < 1 and math.abs(gy - by) < 1 then flash = g end
end
check(flash and flash._blend == "ADD", "the button flashes")
frames(A, 0.2)
local plus = words(A, "^%+1$")
check(#plus == 1, "+1 floats over the button")
local px_, py_ = box(A, plus[1])
check(math.abs(px_ - bx) < 1 and py_ > by + 24, "above it")

-- the chip under the minimap: the total rolled up, and the deed line
local Chip = A.env.FantasyForceFavorChip
check(shown(Chip), "the chip shows at the landing")
local ml, mb, mw = FakeGame.rect(A, A.env.Minimap)
local kl, kb, kw, kh = FakeGame.rect(A, Chip)
near(kl + kw, ml + mw + 10, 1, "its right edge 10 u past the minimap's")
near(kb + kh, mb - 14, 1, "its top 14 u under it")
near(kh, 62 * PX, 1, "two rows tall")
check(#words(A, "^12$") == 1 and #words(A, "^13$") == 1, "12 rolling up to 13")
frames(A, 0.1) -- the roll takes 0.26 s
check(#words(A, "^13$") == 1 and #words(A, "^12$") == 0, "13, rolled up from 12")
check(#words(A, "^Force Favors$") == 1, "Force Favors beside it")
check(#words(A, "^Tithed 20 Peacebloom to the Alchemy cause%.$") == 1, "the deed line under it")
local line = words(A, "^Tithed")[1]
check(FakeGame.rect(A, line) - kl < 13 * PX and kw * 1 >= line:GetStringWidth() + 22 * PX - 0.5, "as wide as its longest row plus 22 px")
check(not Chip._mouse and not F._mouse, "nothing takes the mouse")
frames(A, 2.75) -- 3.05 s after the landing
check(shown(Chip) and shown(F), "it holds 3 s after the landing")
frames(A, 0.35) -- 3.4 s after
check(not shown(Chip), "then fades")
check(not shown(F), "and the driver stops: nothing left playing")
