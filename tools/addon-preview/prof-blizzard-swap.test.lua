-- The game's own profession and bank windows, and ours in their place (run by kos.test.ts): ours puts the game's away
-- without touching its strata, parent or points (its skill bars stay put), brings back its exact scale, alpha and mouse
-- whichever of our three windows had it, and an "FF UI" button over the game's window goes straight back to ours.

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
local function shown(f) return f and f:IsShown() and true or false end

local ITEMS = {
  [14530] = { name = "Heavy Runecloth Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_12", stack = 20 },
  [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01", stack = 20 },
}
local function mk(extra)
  local opts = { name = "Vexa", class = "MAGE", race = { "Troll", "Troll" }, sources = SOURCES, db = {}, charDB = {},
    items = ITEMS, now = function() return now end, time = function() return now end, after = after,
    bags = { [0] = { { id = 14047, count = 20 } } }, modernTradeSkill = true }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  run(0.5)
  return c
end
local function open(c, prof)
  c.openTradeSkill({ prof = prof, skill = 300, max = 300, list = { { id = 99001, name = prof .. " thing", item = 14530,
    skillType = "optimal", diff = "optimal", reagents = { { id = 14047, count = 1 } } } } })
  run(0.2)
end
local function clean(c, what)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, what .. ": zero taint, zero blocked")
end

local MODULES = {
  { prof = "Leatherworking", ns = "profStudio", key = "leatherworking", title = "studio" },
  { prof = "Cooking", ns = "cookingUI", title = "Hearth & Kettle" },
  { prof = "First Aid", ns = "firstAidUI", title = "Satchel" },
}

-- ------------------------------------------------- the game's window put away --
do
  local c = mk()
  local pf = c.env.ProfessionsFrame
  pf._scale, pf._mouse = 0.9, true -- the player's own scale for it
  -- the spies: none of these is ever called on it
  local touched = {}
  for _, m in ipairs({ "SetFrameStrata", "SetFrameLevel", "SetParent", "SetPoint", "ClearAllPoints" }) do
    rawset(pf, m, function() touched[#touched + 1] = m end)
  end
  local function away(what)
    check(pf:GetAlpha() == 0 and pf:GetScale() < 0.001 and not pf:IsMouseEnabled(), what .. ": the game's window is away")
  end
  local function back(what)
    check(pf:GetAlpha() == 1 and pf:GetScale() == 0.9 and pf:IsMouseEnabled(),
      what .. ": back as it was: alpha " .. tostring(pf:GetAlpha()) .. ", scale " .. tostring(pf:GetScale()))
  end

  -- one to the next, the window never closed between them: each finds it put away by the one before
  for round = 1, 2 do
    for _, m in ipairs(MODULES) do
      open(c, m.prof)
      check(c.ns[m.ns].isOpen(m.key), m.prof .. ": ours is open")
      away(m.prof .. ", round " .. round)
    end
  end
  c.ns.firstAidUI.showBlizzardUI()
  back("after all three")
  c.closeTradeSkill()
  run(0.2)

  -- and each alone: away, then the game's, closed, and reopened as ours
  for _, m in ipairs(MODULES) do
    open(c, m.prof)
    away(m.prof)
    c.ns[m.ns].showBlizzardUI(m.key)
    back(m.prof .. ", Blizzard UI")
    c.closeTradeSkill()
    run(0.2)
    open(c, m.prof)
    away(m.prof .. " again")
    c.closeTradeSkill()
    run(0.2)
    back(m.prof .. ", closed")
  end

  -- a profession of ours, then one whose window is the game's: it comes back
  open(c, "Cooking")
  away("Cooking")
  open(c, "Fishing")
  back("a profession we have no window for")
  c.closeTradeSkill()
  run(0.2)
  check(#touched == 0, "its strata, level, parent and points are never set: " .. table.concat(touched, ", "))
  clean(c, "the game's window put away")

  -- ours stands over whatever the game's window has at HIGH
  for _, m in ipairs(MODULES) do
    open(c, m.prof)
    local w = m.key and c.ns[m.ns].getWindow(m.key) or c.ns[m.ns].window
    check(w.frame:GetFrameStrata() == "HIGH", m.prof .. ": our window at HIGH")
    c.closeTradeSkill()
    run(0.2)
  end
end

-- a fight: nothing on the game's window changes until it's over
do
  local c = mk()
  local pf, BS = c.env.ProfessionsFrame, c.ns.btnSkin
  FakeGame.enterCombat(c)
  check(BS.hideBlizzard(pf, "cooking") == false and pf:GetAlpha() == 1 and pf:GetScale() == 1, "never put away in a fight")
  FakeGame.leaveCombat(c)
  check(BS.hideBlizzard(pf, "cooking") and BS.hideBlizzard(pf, "firstAid"), "two of ours, one frame")
  check(not BS.restoreBlizzard(pf, "cooking") and pf:GetAlpha() == 0, "the first one closing leaves it to the second")
  check(BS.isBlizzardHidden(pf, "firstAid") and not BS.isBlizzardHidden(pf, "cooking"), "it's the second's now")
  check(BS.restoreBlizzard(pf, "firstAid") and pf:GetAlpha() == 1 and pf:GetScale() == 1, "and it brings it back whole")
  clean(c, "a fight")
end

-- -------------------------------------------------------------- "FF UI" --
local function backButton(c, b, frame, what, reopened)
  check(shown(b) and b:IsVisible() and b.label:GetText() == "FF UI", what .. ": an FF UI button")
  check(b:GetParent() == c.env.UIParent and b:GetFrameStrata() == "HIGH", what .. ": ours, on UIParent")
  local fl, fb, fw, fh = FakeGame.rect(c, frame)
  local l, bottom, w, h = FakeGame.rect(c, b)
  check(math.abs((l + w) - (fl + fw)) < 12 and math.abs(bottom - (fb + fh)) < 12, what .. ": at its top right corner")
  local il, _, iw = FakeGame.rect(c, b.icon)
  local tl = FakeGame.rect(c, b.label)
  check(il >= l and il + iw <= tl and tl + 32 <= l + w, what .. ": picture and words fit in it")
  -- a fight: gone, and back after it
  FakeGame.enterCombat(c)
  check(not shown(b), what .. ": gone for a fight")
  FakeGame.leaveCombat(c)
  check(shown(b), what .. ": back after it")
  FakeGame.click(c, b)
  run(0.2)
  check(reopened() and not shown(b), what .. ": one click, ours again and the button gone")
end

do
  local c = mk()
  local pf = c.env.ProfessionsFrame
  for _, m in ipairs(MODULES) do
    local M = c.ns[m.ns]
    open(c, m.prof)
    check(not shown(M.reopenIcon), m.prof .. ": none while ours is up")
    M.showBlizzardUI(m.key)
    backButton(c, M.reopenIcon, pf, m.prof, function() return M.isOpen(m.key) and pf:GetAlpha() == 0 end)
    -- the game's window closing takes it along, at once
    M.showBlizzardUI(m.key)
    check(shown(M.reopenIcon), m.prof .. ": and again")
    pf:Hide()
    check(not shown(M.reopenIcon), m.prof .. ": gone with the game's window")
    c.closeTradeSkill()
    run(0.2)
    -- the next visit is ours again
    open(c, m.prof)
    check(M.isOpen(m.key), m.prof .. ": the next visit opens ours")
    c.closeTradeSkill()
    run(0.2)
  end
  for _, field in ipairs({ "over", "title", "reopenIcon", "_ffBack" }) do
    check(rawget(pf, field) == nil, "nothing written on the game's window: " .. field)
  end
  clean(c, "FF UI")
end
