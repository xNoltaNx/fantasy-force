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
frames(A, 0.15)
local ring = drawn(A, "FavorRing")
check(#ring == 1 and ring[1]._blend == "ADD", "a ring spreads behind the pop")
local rx_, ry_, rw_ = box(A, ring[1])
check(math.abs(rx_ - cx) < 1 and math.abs(ry_ - (cy + 171)) < 1 and rw_ > 90 * PX and rw_ < 185 * PX, "from the pin, 90 to 185 px")
frames(A, 0.15)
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
local host = flash._parent
check(FakeGame.strata(host) == FakeGame.strata(button) and FakeGame.level(host) < FakeGame.level(button),
  "a halo behind it, not over it")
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

-- ------------------------------------------------------------------ in combat --
-- A hop in the corner: a small coin beside the button, nothing in the middle, no label, a softer chime.
A.env.SOUNDKIT.LOOT_WINDOW_COIN_SOUND, A.env.SOUNDKIT.IG_BACKPACK_COIN_SELECT = 120, 1203
A.sounds = {}
A.combat = true
fx.play({ awards = { { n = 2, line = "Struck down Itz Shifty, marked kill on sight." } }, from = 13, total = 15 })
frames(A, 0.2)
coin = drawn(A, "Favor256")
check(#coin == 1, "one small coin")
x, y, w = box(A, coin[1])
near(w, 40 * PX, 2, "40 px")
near(x, bx - 68 * PX, 3, "68 px left of the button")
for _, t in ipairs(drawn(A, "")) do
  local tx = box(A, t)
  check(tx > cx + 300, "nothing in the middle")
end
check(#words(A, "^%+") == 0, "no label")
frames(A, 0.33) -- 0.53 s
check(#A.sounds == 0, "no sound before it lands")
frames(A, 0.04) -- 0.57 s
check(A.sounds[1] == 1203 and #A.sounds == 1, "a softer chime as it lands at 0.55 s")
check(#drawn(A, "Favor256") == 0, "in the purse")
frames(A, 0.3)
check(#words(A, "^15$") == 1 and #words(A, "^Struck down Itz Shifty") == 1, "the chip ticks as usual")
A.combat = false
frames(A, 3.5)
check(not shown(F), "done")

-- ------------------------------------------------------------------ several at once --
-- One moment, a coin per deed up to three, fanned; they leave 0.06 s apart and each landing ticks the count.
A.sounds = {}
fx.test("many") -- 2, 1 and 2 Favors, from 33
frames(A, 0.4)
coin = drawn(A, "Favor256")
check(#coin == 3, "three coins: " .. #coin)
table.sort(coin, function(a, b) return box(A, a) < box(A, b) end)
local lx = box(A, coin[1])
local fxx = box(A, coin[2])
local rx = box(A, coin[3])
near(fxx, cx, 3, "the front coin in the middle")
near(lx, cx - 30 * PX, 3, "one behind it to the left")
near(rx, cx + 30 * PX, 3, "one to the right")
check(coin[1]._vertex[1] < 0.85 and coin[2]._vertex[1] > 0.95, "those behind are shaded")
check(coin[1]._layer == coin[2]._layer and coin[1]._sublevel < coin[2]._sublevel and coin[3]._sublevel < coin[2]._sublevel,
  "and drawn behind the front one")
check(#words(A, "^%+5 Favors$") == 1 and #words(A, "^for 3 deeds$") == 1, "+5 Favors, for 3 deeds")
frames(A, 0.72) -- 1.12 s
check(#A.sounds == 1 and A.sounds[1] == 1203, "the first lands at 1.10 s, a softer note")
frames(A, 0.06) -- 1.18 s
check(#A.sounds == 2 and A.sounds[2] == 1203, "the second at 1.16 s")
frames(A, 0.06) -- 1.24 s
check(#A.sounds == 3 and A.sounds[3] == 120, "the front coin at 1.22 s, the full chime")
frames(A, 0.3)
check(#words(A, "^38$") == 1, "33, 35, 36, 38")
check(#words(A, "^%+5$") == 1, "only the last landing floats +5")
check(#words(A, "^and 2 more deeds in your Chronicle$") == 1, "the chip's third row")
local _, _, _, kh3 = FakeGame.rect(A, Chip)
near(kh3, 80 * PX, 1, "three rows tall")
frames(A, 4)
check(not shown(F), "done")

-- four deeds: still three coins, the front one carrying the rest
fx.play({ awards = { { n = 1, line = "a" }, { n = 1, line = "b" }, { n = 1, line = "c" }, { n = 1, line = "d" } }, from = 1, total = 5 })
frames(A, 0.5)
check(#drawn(A, "Favor256") == 3, "never more than three coins")
frames(A, 5)

-- ------------------------------------------------------------------ a new rank --
-- An award's pop, then the coin lifts to the crest over a crimson banner with the new title for about 3 s, and
-- flies to the purse at 5.10 s.
A.env.SOUNDKIT.IG_QUEST_LIST_COMPLETE = 878
A.sounds = {}
fx.test("rank") -- +2, 38 to 40, Knight of the Force
frames(A, 0.4)
check(#drawn(A, "Favor256") == 1 and #words(A, "^%+2 Favors$") == 1, "it starts as an award")
check(#drawn(A, "FavorBanner") == 0, "no banner yet")
frames(A, 0.53) -- 0.93 s
check(#A.sounds == 0, "no sound before the burst")
frames(A, 0.04) -- 0.97 s
check(A.sounds[1] == 878 and #A.sounds == 1, "a short fanfare as the banner unfurls at 0.95 s")
frames(A, 1.03) -- 2.0 s
local band = drawn(A, "FavorBanner")
check(#band == 1, "the band")
x, y, w, h = box(A, band[1])
near(x, cx, 1, "across the middle")
near(y, cy + 171, 1, "171 u up")
near(w, 600 * PX, 1, "600 px wide")
near(h, 112 * PX, 1, "112 px tall")
local ends = drawn(A, "FavorBannerEnd")
check(#ends == 2, "its two swallowtail ends")
table.sort(ends, function(a, b) return box(A, a) < box(A, b) end)
check(ends[1]._texCoord[1] > ends[1]._texCoord[2] and ends[2]._texCoord[1] < ends[2]._texCoord[2], "the left one mirrored")
check(#drawn(A, "FavorBannerFold") == 2, "the folds under its corners")
coin = drawn(A, "Favor256")
check(#coin == 1, "the crest coin")
x, y, w = box(A, coin[1])
near(w, 112 * 1.2 * PX, 1, "at 1.2 size")
near(x, cx, 1, "over the middle")
near(y, cy + 271 - 0.055 * w, 3, "its pin at the crest, 271 u up")
local LAYER = { BACKGROUND = 0, BORDER = 1, ARTWORK = 2, OVERLAY = 3 }
local function depth(t) return LAYER[t._layer] * 16 + (t._sublevel or 0) end
check(depth(coin[1]) < depth(band[1]) and depth(coin[1]) < depth(ends[1]), "drawn behind the band")
check(#drawn(A, "FavorRays") == 1 and drawn(A, "FavorRays")[1]._blend == "ADD", "rays behind the crest")
check(#drawn(A, "FavorStar") >= 15, "the pastel burst")
check(#words(A, "^NEW RANK$") == 1 and #words(A, "^Knight of the Force$") == 1, "NEW RANK, and the title")
check(#drawn(A, "FavorRule") == 2, "with a gold rule either side")
frames(A, 2.0) -- 4.0 s
check(#drawn(A, "FavorBanner") == 1 and #words(A, "^Knight of the Force$") == 1, "it holds")
frames(A, 0.65) -- 4.65 s
check(#drawn(A, "FavorBanner") == 0 and #words(A, "^Knight") == 0, "and furls by 4.58 s")
check(#drawn(A, "Favor256") == 1, "leaving the coin")
frames(A, 0.43) -- 5.08 s
check(#A.sounds == 1, "no landing yet")
frames(A, 0.04) -- 5.12 s
check(A.sounds[2] == 120, "the chime as it lands at 5.10 s")
frames(A, 0.4)
check(#words(A, "^40$") == 1, "38 to 40")
local rankRow = words(A, "^New rank: Knight of the Force$")
check(#rankRow == 1 and rankRow[1]._color[3] < 0.5, "the chip's third row, in gold")
frames(A, 4)
check(not shown(F), "done")

-- ------------------------------------------------------------------ awards while one plays --
-- Before the wind-up (0.62 s) an award joins the moment: the label re-stamps and a coin fans out. After it, the
-- award waits and starts 0.15 s after the landing.
A.sounds = {}
fx.play(AWARD) -- +1, 12 to 13
frames(A, 0.3)
fx.play({ awards = { { n = 2, line = "Made 10 Thorium Grenades for Grukka Bonesaw." } }, from = 13, total = 15 })
frames(A, 0.15)
check(#drawn(A, "Favor256") == 2, "it joins: a second coin fans out")
check(#words(A, "^%+3 Favors$") == 1 and #words(A, "^for 2 deeds$") == 1 and #words(A, "^%+1 Favor$") == 0, "the label re-stamps")
frames(A, 0.3) -- 0.75 s, past the wind-up
fx.play({ awards = { { n = 1, line = "Struck down Itz Shifty, marked kill on sight." } }, from = 15, total = 16 })
frames(A, 0.43) -- 1.18 s
check(#A.sounds == 2, "the two coins land at 1.10 and 1.16 s")
local function inMiddle()
  for _, t in ipairs(drawn(A, "Favor256")) do
    local tx, ty = box(A, t)
    if math.abs(tx - cx) < 2 and math.abs(ty - (cy + 171)) < 30 then return true end
  end
  return false
end
check(not inMiddle(), "the third waits")
frames(A, 0.1) -- 1.28 s
check(not inMiddle(), "until 0.15 s after the landing")
frames(A, 0.1) -- 1.38 s
check(inMiddle(), "then it pops up as its own moment")
frames(A, 1.3)
check(#A.sounds == 3 and #words(A, "^16$") == 1, "and lands")
frames(A, 4)
check(not shown(F), "done")

-- ------------------------------------------------------------------ a new rank in combat --
-- The count ticks at once, as a combat award; the banner waits for the fight's end plus 1 s, then plays from the
-- crest (no flight from the middle, no tick at its landing). A fight starting while it's up cuts to the furl.
A.sounds = {}
A.combat = true
fx.test("rank")
frames(A, 0.2)
coin = drawn(A, "Favor256")
x, y, w = box(A, coin[1])
check(#coin == 1 and w < 50 and x > cx + 300, "a hop in the corner")
frames(A, 0.7)
check(#A.sounds == 1 and #words(A, "^40$") == 1, "the count ticks at once")
frames(A, 2)
check(#drawn(A, "FavorBanner") == 0 and #drawn(A, "Favor256") == 0, "no banner while fighting")
A.combat = false
A.fire("PLAYER_REGEN_ENABLED")
frames(A, 0.9)
check(#drawn(A, "Favor256") == 0, "it waits a second after the fight")
frames(A, 0.25)
coin = drawn(A, "Favor256")
check(#coin == 1, "then the coin pops in")
x, y, w = box(A, coin[1])
near(x, cx, 2, "at the crest")
check(y > cy + 230, "up at the crest, not in the middle")
check(#words(A, "^%+") == 0, "with no label")
frames(A, 1.2)
check(#drawn(A, "FavorBanner") == 1 and #words(A, "^Knight of the Force$") == 1, "the banner")
check(#A.sounds == 2 and A.sounds[2] == 878, "with its fanfare")
A.combat = true
A.fire("PLAYER_REGEN_DISABLED")
frames(A, 0.4)
check(#drawn(A, "FavorBanner") == 0 and #words(A, "^Knight") == 0, "a fight cuts it straight to the furl")
frames(A, 0.6)
check(#A.sounds == 3 and A.sounds[3] == 120, "the coin flies to the button and flashes it")
check(#words(A, "^%+") == 0 and #words(A, "^40$") == 1 and #words(A, "^41$") == 0, "with no tick")
frames(A, 0.3)
check(#words(A, "^New rank: Knight of the Force$") == 1, "the chip says the new rank")
A.combat = false
frames(A, 4)
check(not shown(F), "done")

-- ------------------------------------------------------------------ the button punches --
-- On its textures, about its middle, never SetScale on the anchored button; all put back after.
local function regions(f)
  local out = {}
  for _, r in ipairs(f._regions) do
    if r._kind == "Texture" then
      local l, b, w2, h2 = FakeGame.rect(A, r)
      out[#out + 1] = { r = r, l = l, b = b, w = w2, h = h2, points = #r._points }
    end
  end
  return out
end
local before = regions(button)
fx.play(AWARD)
frames(A, 1.13)
local icon = button.icon
local il, ib, iw = FakeGame.rect(A, icon)
check(iw > 20 * 1.1, "the button's icon swells as the coin lands: " .. iw)
check(button._scale == nil, "the button itself isn't scaled")
local bx2, by2 = box(A, button)
check(math.abs(il + iw / 2 - (before[2].l + before[2].w / 2)) < 0.5, "about where it was")
frames(A, 1.2)
local after_ = regions(button)
for i, r in ipairs(before) do
  local a = after_[i]
  check(a.l == r.l and a.b == r.b and a.w == r.w and a.h == r.h and a.points == r.points, "and back as it was")
end
check(bx2 == bx and by2 == by, "the button never moved")
frames(A, 4)
check(not shown(F), "done")

-- ------------------------------------------------------------------ the window's counter --
-- While the /ff window is open, the coin flies to its counter (Favors.lua's ns.favors.counter), which ticks at the
-- landing; its true total is put back when the moment's done.
A.ns.ff.panel.open()
local win = A.ns.ff.panel.frame
check(shown(win), "the window is open")
local counter = A.env.CreateFrame("Button", nil, win)
counter:SetSize(60, 20)
counter:SetPoint("TOPLEFT", win, "TOPLEFT", 200, -30)
counter.icon = counter:CreateTexture(nil, "ARTWORK")
counter.icon:SetSize(16, 16)
counter.icon:SetPoint("LEFT", counter, "LEFT", 0, 0)
counter.text = counter:CreateFontString(nil, "OVERLAY")
counter.text:SetPoint("LEFT", counter.icon, "RIGHT", 4, 0)
counter.text:SetText("15") -- the ledger already counts the new award
local refreshed = 0
A.ns.favors = { counter = counter, refreshCounter = function() refreshed = refreshed + 1 counter.text:SetText("15") end }
local ix, iy = box(A, counter.icon)
fx.play({ awards = { { n = 2, line = "Made 10 Thorium Grenades for Grukka Bonesaw." } }, from = 13, total = 15 })
frames(A, 0.2)
check(counter.text:GetText() == "13", "the counter shows the old total until the coin lands")
frames(A, 0.93) -- 1.13 s
flash = nil
for _, g in ipairs(drawn(A, "FavorGlow")) do
  local gx, gy = box(A, g)
  if math.abs(gx - ix) < 1 and math.abs(gy - iy) < 1 then flash = g end
end
check(flash, "the coin lands on the counter's icon")
check(counter.text:GetText() == "15", "which ticks")
check(select(3, FakeGame.rect(A, counter.icon)) > 16, "and punches")
frames(A, 5)
check(not shown(F) and refreshed > 0 and select(3, FakeGame.rect(A, counter.icon)) == 16, "its true total and size put back")
A.ns.favors = nil
win:Hide()

-- ------------------------------------------------------------------ the button off --
-- With the minimap button off and the window shut, the chip shows first and the coin lands on its icon.
A.slash("minimap off")
check(not shown(button), "the button is off")
fx.play(AWARD)
frames(A, 0.4)
check(not shown(Chip), "no chip yet")
frames(A, 0.3) -- 0.7 s, the flight's start
check(shown(Chip) and #words(A, "^12$") == 1, "the chip shows first, with the total so far")
local chipIcon = Chip.icon
local cix, ciy = box(A, chipIcon)
frames(A, 0.43) -- 1.13 s
flash = nil
for _, g in ipairs(drawn(A, "FavorGlow")) do
  local gx, gy = box(A, g)
  if math.abs(gx - cix) < 1.5 and math.abs(gy - ciy) < 1.5 then flash = g end
end
check(flash, "the coin lands on the chip's icon")
check(select(3, FakeGame.rect(A, chipIcon)) > 20 * PX * 1.05, "which punches")
frames(A, 0.3)
check(#words(A, "^13$") == 1, "and the count ticks")
frames(A, 4)
check(not shown(F) and math.abs(select(3, FakeGame.rect(A, chipIcon)) - 20 * PX) < 0.01, "done")

-- the button off and the window open (no counter on it yet): the coin lands on the window's portrait
A.ns.ff.panel.open()
local portrait = A.ns.ff.ui.portraitOf(A.ns.ff.panel.frame) or A.ns.ff.panel.badge
check(type(portrait) == "table", "the window has its round portrait")
local wx, wy = box(A, portrait)
fx.play(AWARD)
frames(A, 1.13)
flash = nil
for _, g in ipairs(drawn(A, "FavorGlow")) do
  local gx, gy = box(A, g)
  if math.abs(gx - wx) < 1 and math.abs(gy - wy) < 1 then flash = g end
end
check(flash, "the coin lands on the window's portrait")
frames(A, 4)
check(not shown(F), "done")
A.ns.ff.panel.frame:Hide()
A.slash("minimap on")

-- ------------------------------------------------------------------ Quiet Favors --
-- moment.quiet: the corner hop out of combat too; a new rank still gets its banner.
fx.play({ awards = { { n = 1, line = "a" } }, from = 1, total = 2, quiet = true })
frames(A, 0.2)
coin = drawn(A, "Favor256")
check(#coin == 1 and select(3, box(A, coin[1])) < 50, "a quiet award hops in the corner")
frames(A, 4)
fx.play({ awards = { { n = 1, line = "a" } }, from = 9, total = 10, rank = "Squire", quiet = true })
frames(A, 2)
check(#drawn(A, "FavorBanner") == 1, "a quiet rank still unfurls its banner")
frames(A, 7)
check(not shown(F), "done")

-- ------------------------------------------------------------------ a failure mid-moment --
-- Should a frame of the moment fail, everything it put up goes (the chip too) and the counter gets its true total
-- back; the next moment starts clean.
fx.play(AWARD)
frames(A, 1.5)
check(shown(Chip), "the chip is up")
local restored = 0
A.ns.favors = setmetatable({}, { __index = function(_, k)
  if k == "refreshCounter" then return function() restored = restored + 1 end end
  error("boom")
end })
FakeGame.update(A, 1 / FPS)
check(fx.lastError and tostring(fx.lastError):find("boom"), "the frame failed")
check(not shown(F) and not shown(Chip), "nothing is left on screen")
check(restored == 1, "the counter's true total is put back")
A.ns.favors, fx.lastError = nil, nil
fx.play({ awards = { { n = 1, line = "A fresh deed." } }, from = 20, total = 21 })
frames(A, 1.3)
check(#words(A, "^Tithed") == 0 and #words(A, "^A fresh deed%.$") == 1, "the next moment's chip starts clean")
frames(A, 4)
check(not shown(F), "done")

-- ------------------------------------------------------------------ Forever's controller interface --
-- On a client with GamepadMode, every moment hooks nothing, writes nothing onto the game's frames, adds nothing to
-- its Escape list, and nothing of it takes the mouse.
local P = mk("Pad Player", "ROGUE", { gamepad = true })
P.fire("PLAYER_LOGIN")
local hooks, taints, specials = #P.hooks, #P.taint, #P.env.UISpecialFrames
local mouse = {}
local function watchMouse(f)
  if f._mouse then mouse[#mouse + 1] = tostring(f._name or f._kind) end
  for _, ch in ipairs(f._children) do watchMouse(ch) end
end
for _, kind in ipairs({ "award", "many", "combat", "rank" }) do
  P.ns.favorsFx.test(kind ~= "award" and kind or nil)
  for _ = 1, 12 do
    frames(P, 0.5)
    watchMouse(P.env.FantasyForceFavorFX)
  end
end
P.combat = true
P.ns.favorsFx.test("rank")
frames(P, 1)
P.combat = false
P.fire("PLAYER_REGEN_ENABLED")
frames(P, 10)
check(not shown(P.env.FantasyForceFavorFX), "all played out")
check(#P.hooks == hooks, "nothing hooked")
check(#P.taint == taints, "nothing written onto the game's frames or globals: " .. table.concat(P.taint, ", "))
check(#P.env.UISpecialFrames == specials, "nothing added to the Escape list")
check(#mouse == 0, "nothing takes the mouse: " .. table.concat(mouse, ", "))
check(P.ns.favorsFx.test("nonsense") == false, "an unknown test kind plays nothing")
