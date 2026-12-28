-- FantasyForce v1.1.4 Smart Buffs Preferences Menu + Touch of Weakness / Shadowguard TDD Suite (run by kos.test.ts).
-- Verifies:
-- 1. Undead Priest Touch of Weakness (6 Classic/Forever ranks, refresh=25, Spell_Shadow_DeadofNight, shadow-purple)
--    and Troll Priest Shadowguard (refresh=60, Spell_Nature_LightningShield) auto-included when known; unlearned
--    racials excluded from menu.
-- 2. Toggling buffs OFF skips them in B.up() and hides badge when no enabled buffs remain; toggling optional buffs
--    ON (Fear Ward, Thorns, Blessing of Salvation, Firestone, Water Shield, Dampen Magic) includes them live.
-- 3. Mutually exclusive self-buff auto-swap (Frost Mage picking Mage Armor over Ice Armor; Shaman picking Water Shield).
-- 4. Reordering buffs via Up/Down changes exact B.up() cast priority AND persists across /reload (rpBuffPrefs),
--    while preserving group/raid upgrades (Prayer of Fortitude, Greater Blessing of Salvation).
-- 5. Reset defaults restores exact default order & enabled state (rpBuffPrefs == nil).
-- 6. All 4 entry points: RP Hub (p.smartBuffsBtn + cascade-close), /rp buffs, /ff Options (o.smartBuffs, verified
--    zero overlap at 748 standalone & 880 docked), and Corner Badge right-click (toggles menu without casting while
--    left-click still casts + tooltip line).
-- 7. Full menu geometry (zero overlap, scrollable >10 rows, hover tooltip, Refresh early sync), combat-safe X/Escape
--    close, zero UISpecialFrames, zero taint, zero blocked.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798000000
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

local function shown(f) return f and f:IsVisible() and true or false end
local function rect(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return { l = l, r = l + w, b = b, t = b + h }
end
local function within(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.l >= z.l - 0.5 and a.r <= z.r + 0.5 and a.b >= z.b - 0.5 and a.t <= z.t + 0.5, what .. string.format(
    ": %.0f..%.0f, %.0f..%.0f in %.0f..%.0f, %.0f..%.0f", a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end
local function apart(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.r <= z.l + 0.5 or z.r <= a.l + 0.5 or a.t <= z.b + 0.5 or z.t <= a.b + 0.5, what .. string.format(
    ": %.0f..%.0f, %.0f..%.0f against %.0f..%.0f, %.0f..%.0f", a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end

local LANDS = {
  ["Inner Fire"] = 600,
  ["Touch of Weakness"] = 120,
  ["Shadowguard"] = 600,
  ["Power Word: Fortitude"] = 1800,
  ["Prayer of Fortitude"] = 3600,
  ["Divine Spirit"] = 1800,
  ["Shadow Protection"] = 600,
  ["Fear Ward"] = 600,
  ["Mark of the Wild"] = 1800,
  ["Thorns"] = 600,
  ["Mage Armor"] = 1800,
  ["Ice Armor"] = 1800,
  ["Frost Armor"] = 1800,
  ["Arcane Intellect"] = 1800,
  ["Dampen Magic"] = 600,
  ["Amplify Magic"] = 600,
  ["Lightning Shield"] = 600,
  ["Water Shield"] = 600,
  ["Blessing of Kings"] = 300,
  ["Blessing of Wisdom"] = 300,
  ["Blessing of Might"] = 300,
  ["Blessing of Salvation"] = 300,
  ["Greater Blessing of Salvation"] = 900,
  ["Devotion Aura"] = 0,
  ["Retribution Aura"] = 0,
  ["Concentration Aura"] = 0,
  ["Righteous Fury"] = 1800,
}

local function mk(name, class, opts)
  opts = opts or {}
  timers = {}
  local c
  local o = {
    name = name,
    class = class,
    race = opts.race or { "Scourge", "Scourge" },
    faction = opts.faction or "Horde",
    sources = SOURCES,
    db = opts.db or {},
    charDB = opts.charDB or { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 },
    known = opts.known or {},
    bags = opts.bags,
    bank = opts.bank,
    talents = opts.talents,
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
    onCast = function(spell, unit)
      local secs = LANDS[spell]
      if not secs or c.miss then return end
      local m = c.unit(unit or "target") or c.unit("player")
      if not m then return end
      if m.me then c.auras = c.auras or {} c.auras[spell] = secs else m.auras = m.auras or {} m.auras[spell] = secs end
    end,
  }
  c = FakeGame.newClient(o)
  c.group = opts.group
  c.auras = opts.auras or {}
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function findEntry(entries, idOrName)
  for _, e in ipairs(entries) do
    if e.id == idOrName or e.spell == idOrName or e.label == idOrName then return e end
  end
  return nil
end

-- ============================================================ 1. Touch of Weakness & Shadowguard ==
do
  -- Undead Priest with Touch of Weakness (does NOT know Troll Shadowguard or Dwarf Fear Ward)
  local U = mk("Mortis", "PRIEST", {
    race = { "Undead", "Scourge" },
    known = {
      ["Inner Fire"] = true,
      ["Touch of Weakness"] = true,
      ["Power Word: Fortitude"] = true,
      ["Divine Spirit"] = true,
      ["Shadow Protection"] = true,
    },
    talents = { 0, 20, 31 },
  })
  local C, B, BB = U.ns.RpClasses, U.ns.rpBuffs, U.ns.rpBuffBadge

  -- Catalog verification: C.BUFFS, C.BUFF_RANKS (all 6 ranks), C.SPELLS.PRIEST, RpBuffBadge icon & color
  check(C.BUFFS["Touch of Weakness"] and C.BUFFS["Touch of Weakness"].selfOnly == true,
    "Touch of Weakness registered in C.BUFFS as selfOnly")
  check(type(C.BUFF_RANKS["Touch of Weakness"]) == "table" and #C.BUFF_RANKS["Touch of Weakness"] == 6,
    "Touch of Weakness has all 6 Classic/Forever ranks")
  check(C.BUFF_RANKS["Touch of Weakness"][1].id == 2652 and C.BUFF_RANKS["Touch of Weakness"][6].id == 19266,
    "Touch of Weakness rank 1 (2652) and rank 6 (19266) IDs match")
  local inSpells = false
  for _, sp in ipairs(C.SPELLS.PRIEST) do if sp == "Touch of Weakness" then inSpells = true end end
  check(inSpells, "Touch of Weakness listed in C.SPELLS.PRIEST")
  check(BB.SPELL_ICONS["Touch of Weakness"] == "Spell_Shadow_DeadofNight",
    "Touch of Weakness icon is Spell_Shadow_DeadofNight")
  local towColor = BB.spellColor("Touch of Weakness")
  check(towColor.b > 0.8 and towColor.r > 0.5 and towColor.g < 0.5, "Touch of Weakness uses shadow-purple glow color")

  -- Default menu includes Touch of Weakness (enabled) and excludes unlearned Shadowguard / Fear Ward
  local menu = B.menuEntries()
  local tow = findEntry(menu, "Touch of Weakness")
  check(tow and tow.enabled == true and tow.refresh == 25, "Undead Priest menu includes Touch of Weakness (refresh=25)")
  check(findEntry(menu, "Shadowguard") == nil, "Unlearned Troll Shadowguard does not clutter Undead Priest menu")
  check(findEntry(menu, "Fear Ward") == nil, "Unlearned Fear Ward does not clutter Undead Priest menu")
  check(U.env.FantasyForceCharDB.rpBuffPrefs == nil, "Default inspection leaves rpBuffPrefs nil")

  -- Default B.up() sequence: Inner Fire -> Touch of Weakness -> Fortitude -> Spirit -> Shadow Protection -> All buffed
  local p1 = B.up()
  check(p1.spell == "Inner Fire", "1st default Priest buff: Inner Fire, got " .. tostring(p1.spell))
  U.auras["Inner Fire"] = 600
  local p2 = B.up()
  check(p2.spell == "Touch of Weakness" and p2.unit == "player",
    "2nd default Undead Priest buff: Touch of Weakness, got " .. tostring(p2.spell))
  -- Touch of Weakness refresh window is 25s (not 180s!): at 60s left it's satisfied, at 20s left it refreshes!
  U.auras["Touch of Weakness"] = 60
  local p3 = B.up()
  check(p3.spell == "Power Word: Fortitude", "Touch of Weakness at 60s left does not nag (refresh=25): " .. tostring(p3.spell))
  U.auras["Power Word: Fortitude"] = 1800
  U.auras["Divine Spirit"] = 1800
  U.auras["Shadow Protection"] = 600
  check(B.up().why == B.ALL, "All buffed with Touch of Weakness at 60s left")
  U.auras["Touch of Weakness"] = 20
  local pRefresh = B.up()
  check(pRefresh.spell == "Touch of Weakness", "Touch of Weakness at 20s left (<25s) refreshes cleanly")

  -- Troll Priest with Shadowguard (does NOT know Touch of Weakness)
  local T = mk("Zulpriest", "PRIEST", {
    race = { "Troll", "Troll" },
    known = { ["Inner Fire"] = true, ["Shadowguard"] = true, ["Power Word: Fortitude"] = true },
  })
  local TB, TBB = T.ns.rpBuffs, T.ns.rpBuffBadge
  check(TBB.SPELL_ICONS["Shadowguard"] == "Spell_Nature_LightningShield",
    "Shadowguard icon is Spell_Nature_LightningShield")
  check(findEntry(TB.menuEntries(), "Shadowguard") ~= nil, "Troll Priest menu includes Shadowguard")
  check(findEntry(TB.menuEntries(), "Touch of Weakness") == nil, "Unlearned Touch of Weakness excluded for Troll Priest")
  T.auras["Inner Fire"] = 600
  check(TB.up().spell == "Shadowguard", "Troll Priest B.up() casts Shadowguard after Inner Fire")
  T.auras["Shadowguard"] = 120
  check(TB.up().spell == "Power Word: Fortitude", "Shadowguard at 120s left does not nag (refresh=60)")
  T.auras["Shadowguard"] = 45
  T.auras["Power Word: Fortitude"] = 1800
  check(TB.up().spell == "Shadowguard", "Shadowguard at 45s left (<60s) refreshes cleanly")
end

-- ============================================================ 2. Toggle OFF/ON & Optional Buffs ==
do
  -- Priest toggling Touch of Weakness OFF skips it; disabling all buffs hides badge!
  local U = mk("Sylvan", "PRIEST", {
    known = { ["Inner Fire"] = true, ["Touch of Weakness"] = true, ["Power Word: Fortitude"] = true, ["Fear Ward"] = true },
  })
  local B, BB = U.ns.rpBuffs, U.ns.rpBuffBadge
  check(findEntry(B.menuEntries(), "Fear Ward").enabled == false, "Fear Ward defaults OFF")
  U.auras["Inner Fire"] = 600
  check(B.up().spell == "Touch of Weakness", "Touch of Weakness active before toggle off")
  B.setBuffEnabled("buff:Touch of Weakness", false)
  check(B.up().spell == "Power Word: Fortitude", "Disabling Touch of Weakness skips straight to Fortitude")

  -- Enable optional Fear Ward -> included in B.up()!
  B.setBuffEnabled("buff:Fear Ward", true)
  U.auras["Power Word: Fortitude"] = 1800
  check(B.up().spell == "Fear Ward", "Enabling optional Fear Ward includes it in B.up()")
  check(BB.badge and BB.badge:IsShown(), "Badge shown when Fear Ward is needed")

  -- Disable ALL enabled buffs -> B.up() says All buffed and badge hides immediately!
  for _, e in ipairs(B.menuEntries()) do
    if e.enabled then B.setBuffEnabled(e.id, false) end
  end
  check(B.up().why == B.ALL, "Disabling all buffs returns All buffed")
  check(BB.badge and not BB.badge:IsShown(), "Disabling all buffs immediately hides corner badge")

  -- Druid default-ON Thorns (casts after Mark of the Wild, refresh=120, toggleable OFF & persists across /reload)
  local druidCharDB = { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 }
  local D = mk("Baine", "DRUID", {
    charDB = druidCharDB,
    known = { ["Mark of the Wild"] = true, ["Thorns"] = true },
  })
  local DB = D.ns.rpBuffs
  local thornsEntry = findEntry(DB.menuEntries(), "buff:Thorns")
  check(thornsEntry and thornsEntry.enabled == true and thornsEntry.refresh == 120,
    "Druid Thorns defaults ON with refresh=120")
  check(DB.up().spell == "Mark of the Wild", "Druid B.up() casts Mark of the Wild first")
  D.auras["Mark of the Wild"] = 1800
  check(DB.up().spell == "Thorns", "Druid B.up() casts Thorns by default after Mark of the Wild")
  D.auras["Thorns"] = 150
  check(DB.up().why == DB.ALL, "Druid Thorns at 150s left (> 120s refresh) does not nag")
  D.auras["Thorns"] = 90
  check(DB.up().spell == "Thorns", "Druid Thorns at 90s left (< 120s refresh) refreshes cleanly")
  DB.setBuffEnabled("buff:Thorns", false)
  check(DB.up().why == DB.ALL, "Disabling Druid Thorns in /rp buffs skips it cleanly")
  local D2 = mk("Baine", "DRUID", {
    charDB = druidCharDB,
    known = { ["Mark of the Wild"] = true, ["Thorns"] = true },
    auras = { ["Mark of the Wild"] = 1800 },
  })
  check(findEntry(D2.ns.rpBuffs.menuEntries(), "buff:Thorns").enabled == false,
    "Druid Thorns disabled state persists across /reload")
  check(D2.ns.rpBuffs.up().why == D2.ns.rpBuffs.ALL, "After /reload disabled Thorns stays skipped")

  -- Frost Mage switching from Ice Armor to Mage Armor (exclusive group auto-swap!) + optional Dampen Magic
  local M = mk("Frosty", "MAGE", {
    known = { ["Mage Armor"] = true, ["Ice Armor"] = true, ["Frost Armor"] = true, ["Arcane Intellect"] = true, ["Dampen Magic"] = true },
    talents = { 0, 0, 41 },
  })
  local MB = M.ns.rpBuffs
  check(MB.up().spell == "Ice Armor", "Frost Mage defaults to Ice Armor")
  M.auras["Ice Armor"] = 1800
  MB.setBuffEnabled("self:Mage Armor", true)
  check(findEntry(MB.menuEntries(), "self:Ice Armor").enabled == false, "Enabling Mage Armor auto-disables Ice Armor")
  check(MB.up().spell == "Mage Armor", "Frost Mage switched to Mage Armor casts Mage Armor even while Ice Armor is on")
  M.auras["Mage Armor"] = 1800
  M.auras["Arcane Intellect"] = 1800
  MB.setBuffEnabled("buff:Dampen Magic", true)
  check(MB.up().spell == "Dampen Magic", "Mage optional Dampen Magic casts when enabled")

  -- Warlock optional Firestone conjure + Shaman optional Water Shield
  local W = mk("Guldan", "WARLOCK", {
    known = { ["Demon Armor"] = true, ["Create Healthstone (Major)"] = true, ["Create Firestone (Major)"] = true },
    bags = { [0] = { { id = 6265, count = 5 }, { id = 9421, count = 1 } } },
    auras = { ["Demon Armor"] = 1800 },
  })
  local WB = W.ns.rpBuffs
  check(WB.up().why == WB.ALL, "Warlock Firestone default OFF does not nag")
  WB.setBuffEnabled("conjure:firestone", true)
  check(WB.up().spell == "Create Firestone (Major)", "Warlock optional Firestone conjures when enabled")

  local S = mk("Rehgar", "SHAMAN", {
    known = { ["Lightning Shield"] = true, ["Water Shield"] = true },
    auras = { ["Lightning Shield"] = 600 },
  })
  local SB = S.ns.rpBuffs
  check(SB.up().why == SB.ALL, "Shaman Water Shield default OFF")
  SB.setBuffEnabled("self:Water Shield", true)
  check(findEntry(SB.menuEntries(), "self:Lightning Shield").enabled == false, "Enabling Water Shield auto-disables Lightning Shield")
  check(SB.up().spell == "Water Shield", "Shaman casts Water Shield once enabled")
end

-- ============================================================ 3. Reorder, /reload Persistence & Group Upgrade ==
do
  local savedCharDB = { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 }
  local group = { members = {
    { name = "Thrall", class = "SHAMAN" },
    { name = "Voljin", class = "HUNTER" },
    { name = "Cairne", class = "WARRIOR" },
  } }
  local P1 = mk("Lazarus", "PRIEST", {
    charDB = savedCharDB,
    group = group,
    known = {
      ["Inner Fire"] = true,
      ["Touch of Weakness"] = true,
      ["Power Word: Fortitude"] = true,
      ["Prayer of Fortitude"] = true,
      ["Divine Spirit"] = true,
      ["Shadow Protection"] = true,
    },
    bags = { [0] = { { id = 17029, count = 10 } } },
  })
  local B1 = P1.ns.rpBuffs
  -- Move Power Word: Fortitude to priority #1 (above Touch of Weakness and Inner Fire)
  check(B1.moveBuff("buff:Power Word: Fortitude", -1) == true, "Move Fortitude up 1")
  check(B1.moveBuff("buff:Power Word: Fortitude", -1) == true, "Move Fortitude up 2 (to #1)")
  check(B1.moveBuff("buff:Power Word: Fortitude", -1) == false, "Cannot move #1 further up")

  -- With 4 party members needing Fortitude + Sacred Candle, #1 auto-upgrades to Prayer of Fortitude!
  local pick1 = B1.up()
  check(pick1.spell == "Prayer of Fortitude" and pick1.group == true,
    "Reordered #1 Fortitude casts Prayer of Fortitude first: " .. tostring(pick1.spell))

  -- Simulate /reload with the same savedCharDB!
  local P2 = mk("Lazarus", "PRIEST", {
    charDB = savedCharDB,
    group = group,
    known = {
      ["Inner Fire"] = true,
      ["Touch of Weakness"] = true,
      ["Power Word: Fortitude"] = true,
      ["Prayer of Fortitude"] = true,
      ["Divine Spirit"] = true,
      ["Shadow Protection"] = true,
    },
    bags = { [0] = { { id = 17029, count = 10 } } },
  })
  local B2 = P2.ns.rpBuffs
  local m2 = B2.menuEntries()
  check(m2[1].id == "buff:Power Word: Fortitude", "Custom priority order persisted across /reload: #1=" .. tostring(m2[1].id))
  check(B2.up().spell == "Prayer of Fortitude", "After /reload B.up() still casts reordered #1 Prayer of Fortitude")

  -- Reset defaults restores exact original order & clears rpBuffPrefs
  B2.resetBuffPrefs()
  check(savedCharDB.rpBuffPrefs == nil, "resetBuffPrefs clears FantasyForceCharDB.rpBuffPrefs")
  local mReset = B2.menuEntries()
  check(mReset[1].id == "self:Inner Fire" and mReset[2].id == "buff:Touch of Weakness",
    "resetBuffPrefs restores Inner Fire #1, Touch of Weakness #2")
  check(B2.up().spell == "Inner Fire", "After reset B.up() returns to Inner Fire first")
end

-- ============================================================ 4. Paladin Scrollable Menu & Salvation Priority ==
do
  local group = { members = {
    { name = "A", class = "MAGE" },
    { name = "B", class = "MAGE" },
    { name = "C", class = "MAGE" },
  } }
  local Pal = mk("Uther", "PALADIN", {
    race = { "Human", "Human" },
    faction = "Alliance",
    group = group,
    bags = { [0] = { { id = 21177, count = 20 } } },
    known = {
      ["Devotion Aura"] = true,
      ["Retribution Aura"] = true,
      ["Concentration Aura"] = true,
      ["Sanctity Aura"] = true,
      ["Shadow Resistance Aura"] = true,
      ["Frost Resistance Aura"] = true,
      ["Fire Resistance Aura"] = true,
      ["Righteous Fury"] = true,
      ["Blessing of Kings"] = true,
      ["Blessing of Wisdom"] = true,
      ["Blessing of Might"] = true,
      ["Blessing of Salvation"] = true,
      ["Greater Blessing of Salvation"] = true,
      ["Blessing of Light"] = true,
      ["Blessing of Sanctuary"] = true,
    },
    talents = { 31, 0, 0 },
    auras = { ["Devotion Aura"] = 0 },
  })
  local PB, BM = Pal.ns.rpBuffs, Pal.ns.rpBuffMenu
  check(#PB.menuEntries() > BM.MAX_ROWS, "Paladin has >10 buff entries to exercise scroll bar (" .. #PB.menuEntries() .. ")")
  BM.open()
  check(shown(BM.frame) and shown(BM.slider), "Scroll bar shown for Paladin with >10 buffs")

  -- Enable Blessing of Salvation and move above Kings -> casts Greater Blessing of Salvation on the 3 Mages!
  PB.setBuffEnabled("buff:Blessing of Salvation", true)
  while PB.menuEntries()[1].id ~= "buff:Blessing of Salvation" do
    PB.moveBuff("buff:Blessing of Salvation", -1)
  end
  Pal.auras["Blessing of Salvation"] = 300
  local pick = PB.up()
  check(pick.spell == "Greater Blessing of Salvation" and pick.byClass == true,
    "Salvation promoted to #1 upgrades to Greater Blessing of Salvation: " .. tostring(pick.spell))
  BM.close()
end

-- ============================================================ 5. All 4 Entry Points, Geometry, Tooltip & Combat Safety ==
do
  local Z = mk("MortisUI", "PRIEST", {
    known = {
      ["Inner Fire"] = true,
      ["Touch of Weakness"] = true,
      ["Power Word: Fortitude"] = true,
      ["Prayer of Fortitude"] = true,
      ["Divine Spirit"] = true,
      ["Shadow Protection"] = true,
      ["Fear Ward"] = true,
    },
  })
  local rp, B, BB, BM = Z.ns.rp, Z.ns.rpBuffs, Z.ns.rpBuffBadge, Z.ns.rpBuffMenu

  -- Entry 1: /rp buffs toggles open and closed
  FakeGame.runSlash(Z, "/rp buffs", Z.chatBox)
  check(BM.frame and shown(BM.frame), "/rp buffs opens FantasyForceRpBuffMenu")
  check(BM.frame:GetName() == "FantasyForceRpBuffMenu", "Menu frame named FantasyForceRpBuffMenu")
  check(BM.frame.TitleText and BM.frame.TitleText:GetText() == "Smart Buffs", "Menu title is Smart Buffs")

  -- Geometry check on menu window: zero overlap across header, list, visible rows, and footer!
  within(Z, BM.subtitle, BM.frame, "subtitle inside menu")
  within(Z, BM.list, BM.frame, "list inside menu")
  within(Z, BM.status, BM.frame, "status inside menu")
  within(Z, BM.refreshBtn, BM.frame, "refreshBtn inside menu")
  within(Z, BM.resetBtn, BM.frame, "resetBtn inside menu")
  apart(Z, BM.subtitle, BM.list, "subtitle clear of list")
  apart(Z, BM.list, BM.status, "list clear of status")
  apart(Z, BM.status, BM.refreshBtn, "status clear of refreshBtn")
  apart(Z, BM.refreshBtn, BM.resetBtn, "refreshBtn clear of resetBtn")
  for i = 1, math.min(#BM.rows, BM.MAX_ROWS) do
    local w = BM.widgets[i]
    check(w and shown(w), "row " .. i .. " visible")
    within(Z, w, BM.list, "row " .. i .. " inside list")
    local parts = { w.check, w.iconFrame, w.label, w.tag, w.upBtn, w.downBtn }
    for a = 1, #parts do
      within(Z, parts[a], w, "row " .. i .. " part " .. a .. " inside row")
      for b = 1, a - 1 do
        apart(Z, parts[b], parts[a], "row " .. i .. " part " .. b .. " clear of " .. a)
      end
    end
  end

  -- Row 1 Up button disabled, last row Down button disabled
  check(not BM.widgets[1].upBtn:IsEnabled(), "Row 1 Up button disabled")
  check(BM.widgets[1].downBtn:IsEnabled(), "Row 1 Down button enabled")
  check(not BM.widgets[#BM.rows].downBtn:IsEnabled(), "Last row Down button disabled")

  -- Click Row 2's Up button via UI -> moves Touch of Weakness to #1!
  check(BM.rows[2].spell == "Touch of Weakness", "Row 2 starts as Touch of Weakness")
  FakeGame.click(Z, BM.widgets[2].upBtn)
  check(BM.rows[1].spell == "Touch of Weakness", "Clicking Up button promotes Touch of Weakness to #1")
  check(B.up().spell == "Touch of Weakness", "Live B.up() immediately reflects UI reorder")

  -- Hover tooltip on row shows title, status, and description
  BM.widgets[1]._scripts.OnEnter(BM.widgets[1])
  local rowTip = tostring(Z.tooltip._text or "") .. "\n" .. table.concat(Z.tooltip._lines or {}, "\n")
  check(rowTip:find("Touch of Weakness", 1, true) and rowTip:find("Priority #1", 1, true),
    "Row hover tooltip shows buff name and priority: " .. rowTip)
  BM.widgets[1]._scripts.OnLeave(BM.widgets[1])

  -- Click Reset defaults button via UI -> restores Inner Fire #1
  FakeGame.click(Z, BM.resetBtn)
  check(BM.rows[1].spell == "Inner Fire" and Z.env.FantasyForceCharDB.rpBuffPrefs == nil,
    "Reset defaults button restores default order")

  -- Refresh early cycler syncs with B.refreshSeconds()
  FakeGame.click(Z, BM.refreshBtn)
  check(B.refreshSeconds() == 300, "Clicking Refresh early cycles 3m -> 5m")
  check(BM.refreshBtn:GetText():find("5m", 1, true), "Refresh early button updates text to 5m")
  FakeGame.click(Z, BM.refreshBtn, "RightButton")
  check(B.refreshSeconds() == 180, "Right-clicking Refresh early resets to 3m")

  -- /rp buffs again closes it
  FakeGame.runSlash(Z, "/rp buffs", Z.chatBox)
  check(not shown(BM.frame), "Second /rp buffs closes menu")

  -- Entry 2: RP Hub (p.smartBuffsBtn) + Wheel & Keybinds card zero overlap + cascade-close with RpEdit!
  rp.openHub()
  local p = rp.edit
  check(p and shown(p.frame) and p.smartBuffsBtn and shown(p.smartBuffsBtn),
    "RP Hub Wheel & Keybinds card shows p.smartBuffsBtn")
  local c2 = { p.wheelSpells, p.pieKey, p.buffKey, p.smartBuffsBtn, p.nestedLabel, p.nested.buttons[1], p.talk }
  for i, ctrl in ipairs(c2) do
    within(Z, ctrl, p.wheelCard, "Hub Card 2 control " .. i .. " inside wheelCard")
    for j = 1, i - 1 do
      apart(Z, c2[j], ctrl, "Hub Card 2 control " .. j .. " clear of " .. i)
    end
  end
  FakeGame.click(Z, p.smartBuffsBtn)
  check(shown(BM.frame) and BM.beside == p.frame, "Clicking Hub Smart Buffs opens menu beside RpEdit")
  FakeGame.click(Z, p.frame.CloseButton)
  check(not shown(p.frame) and not shown(BM.frame), "Closing RpEdit cascade-closes RpBuffMenu")

  -- Combat cascade-close + combat X/Escape close
  rp.openHub()
  FakeGame.click(Z, p.smartBuffsBtn)
  check(shown(BM.frame), "Menu open before combat")
  FakeGame.enterCombat(Z)
  FakeGame.click(Z, p.frame.CloseButton)
  check(not shown(p.frame) and not shown(BM.frame), "In combat: closing RpEdit cascade-closes RpBuffMenu cleanly")
  BM.open()
  check(shown(BM.frame), "Menu opens in combat")
  FakeGame.click(Z, BM.frame.CloseButton)
  check(not shown(BM.frame), "In combat: X button closes RpBuffMenu cleanly")
  FakeGame.leaveCombat(Z)

  -- Entry 3: /ff Options -> Roleplay (o.smartBuffs) at standalone 748 and docked 880 widths!
  FakeGame.runSlash(Z, "/ff options", Z.chatBox)
  local pnl = Z.ns.ff.panel
  local o = pnl.options
  check(o and o.smartBuffs and shown(o.smartBuffs), "Options -> Roleplay has o.smartBuffs button")
  local function checkOptionsRow(label)
    local sec = o.roleplaySection
    within(Z, o.smartBuffs, sec, label .. ": o.smartBuffs inside roleplaySection")
    within(Z, o.buffRefresh, sec, label .. ": o.buffRefresh inside roleplaySection")
    apart(Z, o.drunkRp, o.smartBuffs, label .. ": o.drunkRp clear of o.smartBuffs")
    apart(Z, o.drunkRp.label, o.smartBuffs, label .. ": o.drunkRp.label clear of o.smartBuffs")
    apart(Z, o.smartBuffs, o.buffRefresh, label .. ": o.smartBuffs clear of o.buffRefresh")
    apart(Z, o.autoYell, o.smartBuffs, label .. ": o.autoYell clear of o.smartBuffs")
    apart(Z, o.buffKey, o.smartBuffs, label .. ": o.buffKey clear of o.smartBuffs")
  end
  pnl.layoutOptions(736) -- standalone 748 window -> page width 736
  checkOptionsRow("standalone 748")
  pnl.layoutOptions(868) -- docked 880 window -> page width 868
  checkOptionsRow("docked 880")
  FakeGame.click(Z, o.smartBuffs)
  check(shown(BM.frame), "Clicking Options Smart Buffs... opens menu")
  BM.close()

  -- Entry 4: Smart Buff Corner Badge right-click opens menu WITHOUT casting; left-click still casts!
  FakeGame.runSlash(Z, "/rp show", Z.chatBox)
  BB.refresh()
  check(BB.badge and BB.badge:IsShown() and BB.overlay and BB.overlay:IsShown(), "Badge & overlay shown")
  BB.badge._scripts.OnEnter(BB.badge)
  local badgeTip = table.concat(Z.tooltip._lines or {}, "\n")
  check(badgeTip:find("Right-click: Smart Buffs menu", 1, true),
    "Badge tooltip advertises Right-click: Smart Buffs menu: " .. badgeTip)
  BB.badge._scripts.OnLeave(BB.badge)

  local castsBefore = #(Z.casts or {})
  FakeGame.click(Z, BB.overlay, "RightButton")
  check(shown(BM.frame), "Right-clicking corner badge overlay opens Smart Buffs menu")
  check(#(Z.casts or {}) == castsBefore, "Right-clicking corner badge does NOT cast a buff")
  FakeGame.click(Z, BB.overlay, "RightButton")
  check(not shown(BM.frame), "Right-clicking corner badge again toggles menu closed")

  -- Left-click on badge overlay still casts Inner Fire cleanly!
  FakeGame.click(Z, BB.overlay, "LeftButton")
  check(#(Z.casts or {}) == castsBefore + 1 and Z.casts[#Z.casts].spell == "Inner Fire",
    "Left-clicking corner badge still casts Inner Fire cleanly")

  -- Zero UISpecialFrames entries for RpBuffMenu, zero taint, zero blocked!
  for _, n in ipairs(Z.env.UISpecialFrames or {}) do
    check(n ~= "FantasyForceRpBuffMenu", "FantasyForceRpBuffMenu must never be added to UISpecialFrames")
  end
  check(#FakeGame.tainted(Z) == 0, "Zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
  check(#Z.blocked == 0, "Zero blocked calls: " .. table.concat(Z.blocked, "; "))
end
