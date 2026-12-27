-- Regression tests for v1.1.7:
-- 1. K-key (ToggleProfessionsBook) toggle reliability across ProfStudio (TradeSkill & Craft),
--    CookingUI, FirstAidUI, FishingMode, and Overview (run by kos.test.ts).
-- 2. First-class labeled [star] Favs filter pill in the Filter Pills row of every crafting panel.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now, timers = 1794000000, {}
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
  [2680]  = { name = "Spiced Wolf Meat", quality = 1, icon = "Interface\\Icons\\INV_Misc_Food_65", stack = 20 },
  [13444] = { name = "Major Mana Potion", quality = 1, icon = "Interface\\Icons\\INV_Potion_76", stack = 5 },
  [13463] = { name = "Dreamfoil", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_DreamFoil", stack = 20 },
  [14344] = { name = "Large Brilliant Shard", quality = 3, icon = "Interface\\Icons\\INV_Enchant_ShardBrilliantLarge", stack = 20 },
  [2840]  = { name = "Copper Bar", quality = 1, icon = "Interface\\Icons\\INV_Ingot_02", stack = 20 },
  [2770]  = { name = "Copper Ore", quality = 1, icon = "Interface\\Icons\\INV_Ore_Copper_01", stack = 20 },
}

local function recipesFor(prof)
  if prof == "Cooking" then
    return { prof = "Cooking", skill = 300, max = 300, list = {
      { id = 50001, name = "Spiced Wolf Meat", item = 2680, skillType = "optimal", diff = "optimal", numAvailable = 4, reagents = { { id = 14047, count = 1 } } },
      { id = 50002, name = "Grilled Squid", item = 2680, skillType = "trivial", diff = "trivial", numAvailable = 2, reagents = { { id = 14047, count = 1 } } },
    } }
  elseif prof == "First Aid" then
    return { prof = "First Aid", skill = 300, max = 300, list = {
      { id = 51001, name = "Heavy Runecloth Bandage", item = 14530, skillType = "optimal", diff = "optimal", numAvailable = 5, reagents = { { id = 14047, count = 2 } } },
      { id = 51002, name = "Anti-Venom", item = 14530, skillType = "trivial", diff = "trivial", numAvailable = 0, reagents = { { id = 14047, count = 1 } } },
    } }
  elseif prof == "Enchanting" then
    return { prof = "Enchanting", skill = 300, max = 300, list = {
      { id = 20034, name = "Enchant Weapon - Crusader", item = 14344, skillType = "optimal", diff = "optimal", numAvailable = 2, reagents = { { id = 14344, count = 1 } } },
      { id = 20025, name = "Enchant Chest - Greater Stats", item = 14344, skillType = "medium", diff = "medium", numAvailable = 2, reagents = { { id = 14344, count = 1 } } },
      { id = 20017, name = "Enchant Bracer - Superior Stamina", item = 14344, skillType = "easy", diff = "easy", numAvailable = 2, reagents = { { id = 14344, count = 1 } } },
    } }
  elseif prof == "Alchemy" then
    return { prof = "Alchemy", skill = 300, max = 300, list = {
      { id = 17556, name = "Major Mana Potion", item = 13444, skillType = "optimal", diff = "optimal", numAvailable = 3, reagents = { { id = 13463, count = 1 } } },
      { id = 17573, name = "Greater Arcane Elixir", item = 13444, skillType = "medium", diff = "medium", numAvailable = 3, reagents = { { id = 13463, count = 1 } } },
      { id = 17638, name = "Flask of Supreme Power", item = 13444, skillType = "optimal", diff = "optimal", numAvailable = 1, reagents = { { id = 13463, count = 1 } } },
    } }
  elseif prof == "Smelting" then
    return { prof = "Smelting", skill = 300, max = 300, list = {
      { id = 2657, name = "Smelt Copper", item = 2840, skillType = "optimal", diff = "optimal", numAvailable = 5, reagents = { { id = 2770, count = 1 } } },
      { id = 3304, name = "Smelt Tin", item = 2840, skillType = "trivial", diff = "trivial", numAvailable = 0, reagents = { { id = 2770, count = 1 } } },
    } }
  end
  return { prof = prof, skill = 300, max = 300, list = {
    { id = 60001, name = prof .. " Masterwork", item = 14530, skillType = "optimal", diff = "optimal", numAvailable = 3, reagents = { { id = 14047, count = 1 } } },
    { id = 60002, name = prof .. " Basic", item = 14530, skillType = "trivial", diff = "trivial", numAvailable = 2, reagents = { { id = 14047, count = 1 } } },
  } }
end

local ALL_KNOWN = {
  Alchemy = true, Blacksmithing = true, Enchanting = true, Engineering = true,
  Leatherworking = true, Tailoring = true, Smelting = true, Mining = true,
  Cooking = true, ["First Aid"] = true, Fishing = true,
}
local ALL_SKILLS = {
  { name = "Professions", header = true },
  { name = "Alchemy", rank = 300, max = 300, id = 171 },
  { name = "Blacksmithing", rank = 300, max = 300, id = 164 },
  { name = "Enchanting", rank = 300, max = 300, id = 333 },
  { name = "Engineering", rank = 300, max = 300, id = 202 },
  { name = "Leatherworking", rank = 300, max = 300, id = 165 },
  { name = "Tailoring", rank = 300, max = 300, id = 197 },
  { name = "Mining", rank = 300, max = 300, id = 186 },
  { name = "Secondary Skills", header = true },
  { name = "Cooking", rank = 300, max = 300, id = 185 },
  { name = "First Aid", rank = 300, max = 300, id = 129 },
  { name = "Fishing", rank = 300, max = 300, id = 356 },
}

local function mk(extra)
  timers = {}
  local opts = {
    name = "Vexa", class = "MAGE", race = { "Troll", "Troll" },
    sources = SOURCES, db = {}, charDB = {}, items = ITEMS,
    known = ALL_KNOWN, skills = ALL_SKILLS,
    bags = { [0] = { { id = 14047, count = 20 }, { id = 13463, count = 20 }, { id = 14344, count = 10 }, { id = 2770, count = 10 } } },
    now = function() return now end, time = function() return now end, after = after,
    modernTradeSkill = true,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  local b = c.env.CreateFrame("Frame", "ProfessionsBookFrame", c.env.UIParent)
  b:SetSize(550, 520)
  b:SetPoint("CENTER", c.env.UIParent, "CENTER", 0, 0)
  b:Hide()
  c.fire("PLAYER_LOGIN")
  run(0.5)
  return c
end

local function clean(c, what)
  check(#FakeGame.tainted(c) == 0, what .. ": zero taint")
  check(#(c.blocked or {}) == 0, what .. ": zero blocked")
  check(#(c.errors or {}) == 0, what .. ": zero errors")
end

-- ============================================================================
-- TASK 1: K-KEY (ToggleProfessionsBook) RELIABILITY
-- ============================================================================

-- 1a. Synchronous TRADE_SKILL_CLOSE inside ToggleProfessionsBook before O.onBookToggled
--     must CLOSE the open FF panel (ProfStudio, Cooking, First Aid), NOT re-open it!
do
  local SKILL_PROF = { [165] = "Leatherworking", [171] = "Alchemy", [185] = "Cooking", [129] = "First Aid" }
  local c = mk({
    onProfessionsBook = function(cl)
      -- Simulate WoW closing the currently open TradeSkill synchronously inside ToggleProfessionsBook
      if cl.tradeSkillOpen then
        cl.closeTradeSkill()
      end
      local b = cl.env.ProfessionsBookFrame
      if b then b:Show() end
    end,
  })
  c.env.C_TradeSkillUI.OpenTradeSkill = function(id)
    local pname = SKILL_PROF[id]
    if pname then c.openTradeSkill(recipesFor(pname)) end
  end
  local BS, O = c.ns.btnSkin, c.ns.profOverview
  local K = function() c.env.ToggleProfessionsBook() end

  for _, tc in ipairs({
    { key = "leatherworking", prof = "Leatherworking" },
    { key = "cooking", prof = "Cooking" },
    { key = "firstaid", prof = "First Aid" },
  }) do
    c.openTradeSkill(recipesFor(tc.prof))
    run(0.2)
    check(BS.activeProfPanel() == tc.key, "1a setup: " .. tc.key .. " open")
    K()
    run(0.2)
    check(BS.activeProfPanel() == nil and not O.isOpen(),
      "1a: K closes " .. tc.key .. " even when ToggleProfessionsBook fires TRADE_SKILL_CLOSE synchronously (got " .. tostring(BS.activeProfPanel()) .. ")")
    check(BS.getLastProfPanel() == tc.key, "1a: K remembers " .. tc.key)
    K()
    run(0.2)
    check(BS.activeProfPanel() == tc.key and not O.isOpen(),
      "1a: next K re-opens " .. tc.key .. " (got " .. tostring(BS.activeProfPanel()) .. ")")
    K()
    run(0.2)
    check(BS.activeProfPanel() == nil, "1a: third K closes " .. tc.key .. " again")
    run(1.6)
  end
  clean(c, "1a sync TRADE_SKILL_CLOSE")
end

-- 1b. Synchronous CRAFT_CLOSE inside ToggleProfessionsBook (Classic Enchanting Craft API)
do
  local c = mk({
    modernTradeSkill = false,
    onProfessionsBook = function(cl)
      if cl.craftOpen then cl.closeCraft() end
      local b = cl.env.ProfessionsBookFrame
      if b then b:Show() end
    end,
  })
  local BS, O = c.ns.btnSkin, c.ns.profOverview
  local K = function() c.env.ToggleProfessionsBook() end

  c.openCraft(recipesFor("Enchanting"))
  run(0.2)
  check(BS.activeProfPanel() == "enchanting", "1b setup: Classic Enchanting Craft open")
  K()
  run(0.2)
  check(BS.activeProfPanel() == nil and not O.isOpen(),
    "1b: K closes Enchanting even when ToggleProfessionsBook fires CRAFT_CLOSE synchronously (got " .. tostring(BS.activeProfPanel()) .. ")")
  check(BS.getLastProfPanel() == "enchanting", "1b: K remembers enchanting")
  K()
  run(0.2)
  check(BS.activeProfPanel() == "enchanting" and not O.isOpen(),
    "1b: next K re-opens Enchanting panel even without OpenTradeSkill for Craft API (got " .. tostring(BS.activeProfPanel()) .. ")")
  K()
  run(0.2)
  check(BS.activeProfPanel() == nil, "1b: third K closes Enchanting cleanly")
  clean(c, "1b sync CRAFT_CLOSE")
end

-- 1c. Synchronous TRADE_SKILL_SHOW + queued after(0) on K-close AND no double OpenTradeSkill toggle-close on K-open
do
  local openTSCalls = 0
  local autoOpenProf = "Cooking"
  local c = mk({
    onProfessionsBook = function(cl)
      if autoOpenProf then
        cl.openTradeSkill(recipesFor(autoOpenProf))
      end
    end,
  })
  -- Simulate WoW Classic/Forever behavior where OpenTradeSkill(id) on an ALREADY-OPEN skillLine toggles it CLOSED!
  local SKILL_PROF = { [171] = "Alchemy", [185] = "Cooking", [129] = "First Aid" }
  c.env.C_TradeSkillUI.OpenTradeSkill = function(id)
    openTSCalls = openTSCalls + 1
    local pname = SKILL_PROF[id]
    if not pname then return end
    if c.tradeSkillOpen and c.opts.tradeskill and c.opts.tradeskill.prof == pname then
      c.closeTradeSkill() -- WoW toggle-close bug!
    else
      c.openTradeSkill(recipesFor(pname))
    end
  end
  local BS, O = c.ns.btnSkin, c.ns.profOverview
  local K = function() c.env.ToggleProfessionsBook() end

  -- Case 1c-i: Alchemy is open; K triggers synchronous TRADE_SKILL_SHOW for Cooking (queues Cooking after(0))
  -- Must close Alchemy AND must NOT allow queued after(0) to open Cooking!
  autoOpenProf = "Cooking"
  c.openTradeSkill(recipesFor("Alchemy"))
  run(0.2)
  check(BS.activeProfPanel() == "alchemy", "1c-i setup: Alchemy open")
  K()
  run(0.2)
  check(BS.activeProfPanel() == nil and not O.isOpen() and not c.tradeSkillOpen,
    "1c-i: K closes Alchemy and cancels queued Cooking after(0) (got " .. tostring(BS.activeProfPanel()) .. ")")
  check(BS.getLastProfPanel() == "alchemy", "1c-i: remembered alchemy")

  -- Case 1c-ii: Nothing open (after 1.5s hold settles), last="alchemy"; K triggers ToggleProfessionsBook which ALREADY opens Alchemy!
  -- Must NOT call OpenTradeSkill(171) again (which would toggle it CLOSED!), and Alchemy must open live!
  run(1.6)
  autoOpenProf = "Alchemy"
  openTSCalls = 0
  K()
  run(0.2)
  check(openTSCalls == 0, "1c-ii: must NOT double-call C_TradeSkillUI.OpenTradeSkill when same session already open (calls=" .. tostring(openTSCalls) .. ")")
  check(BS.activeProfPanel() == "alchemy" and c.tradeSkillOpen,
    "1c-ii: Alchemy stays open and live (panel=" .. tostring(BS.activeProfPanel()) .. ", live=" .. tostring(c.tradeSkillOpen) .. ")")

  -- Case 1c-iii: Close Alchemy, then K-open Cooking while ToggleProfessionsBook auto-opens Alchemy (different prof).
  -- OpenTradeSkill(185) closes Alchemy (fires TRADE_SKILL_CLOSE) and opens Cooking: Cooking must stay open & live!
  K()
  run(0.2)
  check(BS.activeProfPanel() == nil, "1c-iii setup: closed")
  BS.setLastProfPanel("cooking")
  autoOpenProf = "Alchemy"
  openTSCalls = 0
  K()
  run(0.2)
  check(openTSCalls == 1, "1c-iii: OpenTradeSkill(185) called once to switch from auto-opened Alchemy to Cooking")
  check(BS.activeProfPanel() == "cooking" and c.ns.cookingUI.atCooking,
    "1c-iii: Cooking opens live and survives Alchemy TRADE_SKILL_CLOSE (panel=" .. tostring(BS.activeProfPanel()) .. ", atCooking=" .. tostring(c.ns.cookingUI.atCooking) .. ")")

  -- Case 1c-iv: Same for First Aid!
  K()
  run(0.2)
  BS.setLastProfPanel("firstaid")
  autoOpenProf = "Alchemy"
  K()
  run(0.2)
  check(BS.activeProfPanel() == "firstaid" and c.ns.firstAidUI.atFirstAid,
    "1c-iv: First Aid opens live and survives Alchemy TRADE_SKILL_CLOSE (panel=" .. tostring(BS.activeProfPanel()) .. ")")
  clean(c, "1c after(0) race and alreadySame")
end

-- 1d. bookClosedAt false swallow: stray/background ProfessionsBookFrame:OnHide must NEVER swallow K!
do
  local strayHide = true
  local c = mk({
    onProfessionsBook = function(cl)
      local b = cl.env.ProfessionsBookFrame
      if not b then return end
      if strayHide then
        -- Background/stray hide happens synchronously during ToggleProfessionsBook
        b:Show()
        b:Hide()
      else
        if b:IsShown() then b:Hide() else b:Show() end
      end
    end,
  })
  local BS, O = c.ns.btnSkin, c.ns.profOverview
  local K = function() c.env.ToggleProfessionsBook() end

  -- 1d-i: Open Alchemy -> stray book hide on K -> MUST close Alchemy!
  c.openTradeSkill(recipesFor("Alchemy"))
  run(0.2)
  check(BS.activeProfPanel() == "alchemy", "1d-i setup: Alchemy open")
  K()
  run(0.2)
  check(BS.activeProfPanel() == nil, "1d-i: stray ProfessionsBookFrame:OnHide must NOT prevent K from closing Alchemy")

  -- 1d-ii: Nothing open -> stray book hide on K -> MUST open remembered Alchemy!
  K()
  run(0.2)
  check(BS.activeProfPanel() == "alchemy", "1d-ii: stray ProfessionsBookFrame:OnHide without explicit Blizzard UI must NOT swallow K open")
  K()
  run(0.2)
  check(BS.activeProfPanel() == nil, "1d-ii cleanup: closed")

  -- 1d-iii: Explicit O.showBlizzardUI() -> K closes Blizzard book and does NOT open FF!
  strayHide = false
  O.open()
  run(0.1)
  O.showBlizzardUI()
  run(0.1)
  check(shown(c.env.ProfessionsBookFrame) and not O.isOpen(), "1d-iii setup: Blizzard book explicitly opened")
  K()
  run(0.2)
  check(not shown(c.env.ProfessionsBookFrame) and not O.isOpen() and BS.activeProfPanel() == nil,
    "1d-iii: K closes explicitly opened Blizzard book and stays closed")
  clean(c, "1d bookClosedAt guard")
end

-- 1e. Rapid repeated K presses (open -> close -> open -> close) across all 5 panel types
do
  local SKILL_PROF = { [171] = "Alchemy", [185] = "Cooking", [129] = "First Aid" }
  local c = mk({
    onProfessionsBook = function(cl)
      local b = cl.env.ProfessionsBookFrame
      if b then if b:IsShown() then b:Hide() else b:Show() end end
    end,
  })
  c.env.C_TradeSkillUI.OpenTradeSkill = function(id)
    local pname = SKILL_PROF[id]
    if pname then c.openTradeSkill(recipesFor(pname)) end
  end
  local BS, O = c.ns.btnSkin, c.ns.profOverview
  local K = function() c.env.ToggleProfessionsBook() end

  for _, key in ipairs({ "alchemy", "cooking", "firstaid", "fishing", "overview" }) do
    BS.setLastProfPanel(key)
    for cycle = 1, 3 do
      K()
      run(0.02)
      check(BS.activeProfPanel() == key,
        "1e rapid open " .. key .. " cycle " .. cycle .. " (got " .. tostring(BS.activeProfPanel()) .. ")")
      K()
      run(0.02)
      check(BS.activeProfPanel() == nil and not O.isOpen(),
        "1e rapid close " .. key .. " cycle " .. cycle .. " (got " .. tostring(BS.activeProfPanel()) .. ")")
    end
  end
  clean(c, "1e rapid K presses")
end

-- ============================================================================
-- TASK 2: FIRST-CLASS LABELED [star] Favs FILTER PILL IN EVERY CRAFTING PANEL
-- ============================================================================

local function assertPillRowLayout(c, container, searchBox, pillsOrdered, favPill, what)
  local cl, _, cw = FakeGame.rect(c, container)
  local innerW = cw - 24

  -- Search box gets full clean leftW - 24 width with symmetric 12px margins
  local sl, sb, sw = FakeGame.rect(c, searchBox)
  check(math.abs((sl - cl) - 12) < 0.5 and math.abs((cl + cw - (sl + sw)) - 12) < 0.5,
    what .. ": Search box keeps full inner width with symmetric 12px margins (w=" .. tostring(sw) .. ", innerW=" .. tostring(innerW) .. ")")

  -- Favs pill is IN the Filter Pills row (same Y as first pill, below Search!)
  local _, pb0 = FakeGame.rect(c, pillsOrdered[1])
  local _, fpb = FakeGame.rect(c, favPill)
  check(math.abs(fpb - pb0) < 0.5, what .. ": Favs pill sits on the Filter Pills row (y=" .. tostring(fpb) .. " vs " .. tostring(pb0) .. ")")
  check(fpb < sb - 5, what .. ": Favs pill sits below Search box (not beside Search)")

  -- Star icon is 11x11 TEX_FAV_STAR + labeled text
  check(favPill.starTex ~= nil and favPill.starTex:GetTexture() == c.ns.btnSkin.TEX_FAV_STAR,
    what .. ": Favs pill has TEX_FAV_STAR icon")
  check(favPill.starTex:GetWidth() == 11 and favPill.starTex:GetHeight() == 11,
    what .. ": Favs pill star is 11x11 (got " .. tostring(favPill.starTex:GetWidth()) .. "x" .. tostring(favPill.starTex:GetHeight()) .. ")")

  -- Symmetric 12px margins, zero overflow, zero overlap between adjacent pills
  local firstL = FakeGame.rect(c, pillsOrdered[1])
  local lastL, _, lastW = FakeGame.rect(c, pillsOrdered[#pillsOrdered])
  check(math.abs((firstL - cl) - 12) < 0.5, what .. ": first pill starts at x=12 (got " .. tostring(firstL - cl) .. ")")
  check(math.abs((cl + cw - (lastL + lastW)) - 12) < 0.5,
    what .. ": last pill ends at inner right margin 12px (right gap=" .. tostring(cl + cw - (lastL + lastW)) .. ")")
  check((lastL + lastW - firstL) <= innerW + 0.5, what .. ": pills total width <= innerW")

  for i = 1, #pillsOrdered - 1 do
    local l1, _, w1 = FakeGame.rect(c, pillsOrdered[i])
    local l2 = FakeGame.rect(c, pillsOrdered[i + 1])
    check((l1 + w1) <= l2 + 0.01, what .. ": pill " .. i .. " does not overlap pill " .. (i + 1))
  end
end

-- 2a. ProfStudio: all 7 primary professions (workbench + non-workbench, with & without Trade Ad)
do
  for _, allowAd in ipairs({ true, false }) do
    local c = mk()
    if not allowAd and c.ns.rpTradeAd then
      c.ns.rpTradeAd.supportsProfession = function() return false end
    end
    local PS = c.ns.profStudio
    for _, key in ipairs(PS.keys()) do
      local w = PS.makeWindow(key)
      local hasWB = #(w.workbenchTabList or {}) > 0
      local hasAd = w.filterBtns.tradead ~= nil
      local order
      if hasWB and hasAd then
        order = { w.filterBtns.ready, w.filterBtns.skillups, w.filterBtns.fav, w.filterBtns.tradead, w.filterBtns.all }
      elseif hasWB then
        order = { w.filterBtns.ready, w.filterBtns.skillups, w.filterBtns.fav, w.filterBtns.all }
      elseif hasAd then
        order = { w.filterBtns.ready, w.filterBtns.skillups, w.filterBtns.cat, w.filterBtns.fav, w.filterBtns.tradead, w.filterBtns.all }
      else
        order = { w.filterBtns.ready, w.filterBtns.skillups, w.filterBtns.cat, w.filterBtns.fav, w.filterBtns.all }
      end
      check(w.favToggleBtn == w.filterBtns.fav, key .. ": favToggleBtn == filterBtns.fav")
      assertPillRowLayout(c, w.leftWell, w.search, order, w.filterBtns.fav, "ProfStudio/" .. key .. (allowAd and "/ad" or "/noad"))
      check(w.filterBtns.fav.label:GetText() == "Favs", key .. ": Favs pill reads 'Favs' when 0, got '" .. tostring(w.filterBtns.fav.label:GetText()) .. "'")
    end
    clean(c, "2a ProfStudio layout ad=" .. tostring(allowAd))
  end

  -- Functional: filtering, toggle back to all, live count updates, and Workbench sub-tab auto-reset!
  local c = mk()
  local PS = c.ns.profStudio
  c.openTradeSkill(recipesFor("Enchanting"))
  run(0.2)
  local w = PS.getWindow("enchanting")
  FakeGame.click(c, w.filterBtns.all)
  check(w.filterBtns.fav.label:GetText() == "Favs", "Enchanting Favs starts at 'Favs'")

  -- Favorite "Enchant Chest - Greater Stats" (armor tab, NOT weapon tab!)
  local chestRow
  for _, row in ipairs(w.recipeRows) do
    if row.recipe and row.recipe.name:find("Chest", 1, true) then chestRow = row break end
  end
  check(chestRow ~= nil, "Found Enchant Chest row")
  FakeGame.click(c, chestRow.favBtn)
  check(w.filterBtns.fav.label:GetText() == "Favs (1)", "Favs updates to 'Favs (1)', got '" .. tostring(w.filterBtns.fav.label:GetText()) .. "'")

  -- Switch to Workbench sub-tab "weapon" (which has 0 favorites!)
  w.workbenchTab = "weapon"
  PS.drawWindow("enchanting")
  check(w.workbenchTab == "weapon", "Switched to weapon workbench tab")

  -- Click Favs pill -> must auto-reset w.workbenchTab to "all" so the Chest favorite shows immediately!
  FakeGame.click(c, w.filterBtns.fav)
  check(w.filter == "fav", "Favs pill activates fav filter")
  check(w.workbenchTab == "all", "Clicking Favs when active workbench tab has 0 favs auto-resets workbenchTab to 'all' (got " .. tostring(w.workbenchTab) .. ")")
  check(#w.visibleRecipes == 1 and w.visibleRecipes[1].name:find("Chest", 1, true), "Chest favorite is immediately visible")

  -- Clicking Favs again while active toggles cleanly back to "all"
  FakeGame.click(c, w.filterBtns.fav)
  check(w.filter == "all", "Clicking active Favs toggles back to 'all'")
  check(#w.visibleRecipes == 3, "All 3 enchanting recipes visible again")

  -- If active workbench tab DOES have a favorite (chest tab has Chest), clicking Favs preserves it!
  w.workbenchTab = "chest"
  PS.drawWindow("enchanting")
  FakeGame.click(c, w.filterBtns.fav)
  check(w.filter == "fav" and w.workbenchTab == "chest" and #w.visibleRecipes == 1,
    "Clicking Favs when active workbench tab HAS favs preserves that workbench tab")

  -- Unfavorite via hero star updates pill label back to "Favs" and empties list
  FakeGame.click(c, w.heroFavBtn)
  check(w.filterBtns.fav.label:GetText() == "Favs", "Unfavoriting resets pill label to 'Favs'")
  check(#w.visibleRecipes == 0, "Visible recipes empty after unfavoriting last fav")
  clean(c, "2a ProfStudio functional")
end

-- 2b. CookingUI: layout (with & without Trade Ad) + functional
do
  for _, allowAd in ipairs({ true, false }) do
    local c = mk()
    if not allowAd and c.ns.rpTradeAd then
      c.ns.rpTradeAd.supportsProfession = function() return false end
    end
    local COOK = c.ns.cookingUI
    c.openTradeSkill(recipesFor("Cooking"))
    run(0.2)
    local w = COOK.window
    check(w.favToggleBtn == w.pills.fav, "Cooking: favToggleBtn == pills.fav")
    local order = allowAd
      and { w.pills.ready, w.pills.skillups, w.pills.buffs, w.pills.fav, w.pills.tradead, w.pills.all }
      or  { w.pills.ready, w.pills.skillups, w.pills.buffs, w.pills.fav, w.pills.all }
    assertPillRowLayout(c, w.leftList, w.search, order, w.pills.fav, "CookingUI" .. (allowAd and "/ad" or "/noad"))
    check(w.pills.fav.label:GetText() == "Favs", "Cooking Favs starts at 'Favs'")

    FakeGame.click(c, w.recipeRows[1].favBtn)
    check(w.pills.fav.label:GetText() == "Favs (1)", "Cooking Favs updates to 'Favs (1)', got '" .. tostring(w.pills.fav.label:GetText()) .. "'")
    FakeGame.click(c, w.pills.fav)
    check(w.filter == "fav" and #w.visibleRecipes == 1, "Cooking Favs filters to 1 recipe")
    FakeGame.click(c, w.pills.fav)
    check(w.filter == "all" and #w.visibleRecipes == 2, "Cooking clicking active Favs toggles back to 'all'")
    clean(c, "2b CookingUI ad=" .. tostring(allowAd))
  end
end

-- 2c. FirstAidUI: layout (with & without Trade Ad) + functional
do
  for _, allowAd in ipairs({ true, false }) do
    local c = mk()
    if not allowAd and c.ns.rpTradeAd then
      c.ns.rpTradeAd.supportsProfession = function() return false end
    end
    local FA = c.ns.firstAidUI
    c.openTradeSkill(recipesFor("First Aid"))
    run(0.2)
    local w = FA.window
    check(w.favToggleBtn == w.filterBtns.fav, "FirstAid: favToggleBtn == filterBtns.fav")
    local order = allowAd
      and { w.filterBtns.ready, w.filterBtns.skillups, w.filterBtns.bandages, w.filterBtns.fav, w.filterBtns.tradead, w.filterBtns.all }
      or  { w.filterBtns.ready, w.filterBtns.skillups, w.filterBtns.bandages, w.filterBtns.fav, w.filterBtns.all }
    assertPillRowLayout(c, w.leftWell, w.search, order, w.filterBtns.fav, "FirstAidUI" .. (allowAd and "/ad" or "/noad"))
    check(w.filterBtns.fav.label:GetText() == "Favs", "FirstAid Favs starts at 'Favs'")

    FakeGame.click(c, w.recipeRows[1].favBtn)
    check(w.filterBtns.fav.label:GetText() == "Favs (1)", "FirstAid Favs updates to 'Favs (1)', got '" .. tostring(w.filterBtns.fav.label:GetText()) .. "'")
    FakeGame.click(c, w.filterBtns.fav)
    check(w.filter == "fav" and #w.visibleRecipes == 1, "FirstAid Favs filters to 1 recipe")
    FakeGame.click(c, w.filterBtns.fav)
    check(w.filter == "all" and #w.visibleRecipes == 2, "FirstAid clicking active Favs toggles back to 'all'")
    clean(c, "2c FirstAidUI ad=" .. tostring(allowAd))
  end
end
