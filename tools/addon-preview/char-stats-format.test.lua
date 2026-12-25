-- Best stats & All stats row formatting (CharData.lua, CharPanel.lua, CharSheet.lua):
-- No stat label may ever overlap its right-aligned value across any class/role (regression for
-- Rogue's "Weapon damage" colliding with "25.3 a sec" in the narrow Stats column).

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now, timers = 1793000000, {}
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
local function check(cond, msg) if not cond then error(msg, 2) end end
local function visible(f) return f and f:IsShown() and true or false end

local function mk(name, class, extra)
  local opts = {
    name = name, class = class, race = { "Troll", "Troll" }, level = 60,
    sources = SOURCES, db = {}, charDB = {},
    now = function() return now end, time = function() return now end, after = after,
    stats = {
      str = 180, agi = 290, sta = 240, int = 260, spi = 190, armor = 2400,
      ap = 1245, rap = 1380, sp = 520, heal = 890, mp5 = 65, pierce = 40,
      hit = 6.5, crit = 24.58, haste = 8.4, expertise = 4.2, defense = 415,
      dodge = 18.2, parry = 12.4, block = 14.8,
      mh = { 180, 320, 1.75 }, oh = { 90, 160, 1.4 }, ranged = { 140, 240, 2.8 },
    },
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  run(0.3)
  return c
end

local function checkNoRowOverlap(c, rows, label)
  for idx, r in ipairs(rows or {}) do
    if r.name and r.value and visible(r.name) and visible(r.value) then
      local nt = tostring(r.name:GetText() or "")
      local vt = tostring(r.value:GetText() or "")
      if nt ~= "" and vt ~= "" then
        local nl, _, nw = FakeGame.rect(c, r.name)
        local vl = FakeGame.rect(c, r.value)
        local textW = r.name:GetStringWidth()
        check(nl + nw <= vl - 3, label .. " row " .. idx .. " (" .. nt .. " | " .. vt .. "): name box overlaps value (" .. tostring(nl + nw) .. " > " .. tostring(vl) .. ")")
        check(nl + textW <= vl - 3, label .. " row " .. idx .. " (" .. nt .. " | " .. vt .. "): name text overlaps value (" .. tostring(nl + textW) .. " > " .. tostring(vl) .. ")")
      end
    end
  end
end

-- 1. Rogue: Weapon DPS row shows clean "Weapon DPS" + numeric DPS without colliding
do
  local c = mk("Vexblade", "ROGUE", {
    stats = {
      str = 51, agi = 91, sta = 87, int = 30, spi = 40, armor = 420,
      ap = 164, hit = 0, expertise = 0, crit = 10.58, haste = 0,
      dmgMin = 32, dmgMax = 54, speed = 1.7,
    },
  })
  c.slash("char")
  run(0.3)
  local C = c.ns.char
  local r1 = C.statsView.rows[1]
  check(r1 and r1.name:GetText() == "Weapon DPS", "Rogue row 1 label is 'Weapon DPS', got: " .. tostring(r1 and r1.name:GetText()))
  check(r1.value:GetText() == "25.3", "Rogue row 1 value is crisp '25.3' (no 'a sec' overflow), got: " .. tostring(r1.value:GetText()))
  checkNoRowOverlap(c, C.statsView.rows, "Rogue Best")

  -- All stats sheet: Main Hand / Off Hand use compact "DPS" suffix and zero overlap
  C.setStatsMode("all")
  run(0.1)
  local foundMh = false
  for _, r in ipairs(C.allStats.rows or {}) do
    if visible(r.name) and r.name:GetText() == "Main Hand" then
      foundMh = true
      check(r.value:GetText() == "25.3 DPS", "All stats Main Hand uses '25.3 DPS', got: " .. tostring(r.value:GetText()))
    end
  end
  check(foundMh, "All stats includes Main Hand row")
  checkNoRowOverlap(c, C.allStats.rows, "Rogue All")
  check(#FakeGame.tainted(c) == 0 and #c.errors == 0 and #c.blocked == 0, "Rogue: zero taint/errors/blocked")
end

-- 2. Hunter: Ranged AP + high 4-digit numbers never collide
do
  local c = mk("Vexshot", "HUNTER")
  c.slash("char")
  run(0.3)
  local C = c.ns.char
  local foundRap = false
  for _, r in ipairs(C.statsView.rows or {}) do
    if visible(r.name) and r.name:GetText() == "Ranged AP" then foundRap = true end
  end
  check(foundRap, "Hunter Best stats uses concise 'Ranged AP'")
  checkNoRowOverlap(c, C.statsView.rows, "Hunter Best")
  C.setStatsMode("all")
  run(0.1)
  checkNoRowOverlap(c, C.allStats.rows, "Hunter All")
  check(#FakeGame.tainted(c) == 0 and #c.errors == 0 and #c.blocked == 0, "Hunter: zero taint/errors/blocked")
end

-- 3. Title Case consistency & zero overlap across every class/role
do
  local c = mk("Vexpriest", "PRIEST")
  c.slash("char")
  run(0.3)
  local C, D = c.ns.char, c.ns.charData
  check(D.STAT_NAMES.weapon == "Weapon DPS", "STAT_NAMES.weapon is 'Weapon DPS'")
  check(D.STAT_NAMES.mp5 == "Mana Regen", "STAT_NAMES.mp5 is 'Mana Regen'")
  check(D.STAT_NAMES.rap == "Ranged AP", "STAT_NAMES.rap is 'Ranged AP'")
  for class, roles in pairs(D.BEST_STATS) do
    c.opts.class = class
    for role in pairs(roles) do
      C.setRole(role)
      C.drawStats()
      checkNoRowOverlap(c, C.statsView.rows, class .. "/" .. role)
    end
  end
  check(#FakeGame.tainted(c) == 0 and #c.errors == 0 and #c.blocked == 0, "All classes: zero taint/errors/blocked")
end
