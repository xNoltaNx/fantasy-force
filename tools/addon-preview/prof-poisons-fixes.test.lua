-- Regression suite for Rogue Poisons & Profession Studio fixes (run by kos.test.ts):
--   1. Lazy-created Blizzard ProfessionsFrame children (ScrollBox/SchematicForm) & deep descendants
--      must be mouse-disabled after open and on TRADE_SKILL_LIST_UPDATE (no invisible UI click-eater).
--   2. Closing ProfStudio / FirstAidUI calls BOTH C_TradeSkillUI.CloseTradeSkill and CloseTradeSkill.
--   3. BS.PROF_SKILL_LINES.poisons == 40 so K-key re-opens live Poisons instead of stale cache.
--   4. Cached-mode "Open Poisons" / "Open Cooking" / "Open First Aid" buttons are enabled while alive
--      with working UIParent SecureActionButtonTemplate overlays that open the live session in 1 click.
--   5. Training a new recipe (Instant Poison II) on WoW 12.0 modern API (where #GetAllRecipeIDs() is
--      constant because unlearned IDs are already included) triggers an immediate rescan via
--      NEW_RECIPE_LEARNED and TRADE_SKILL_LIST_UPDATE.
--   6. Empty-selection transition (sel == nil -> poison selected again) keeps w.qtyRow anchored at
--      y = -28 below w.targetRow (never stuck at y = 0 overlapping Target picker).

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1794000000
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

local function check(cond, msg) if not cond then error(msg, 2) end end
local function shown(f) return f ~= nil and f:IsShown() == true end
local function isBtnEnabled(btn)
  if not btn then return false end
  if type(btn.IsEnabled) == "function" then
    local ok, en = pcall(btn.IsEnabled, btn)
    if ok and en == false then return false end
  end
  if btn._ffBtnSkin and btn._ffBtnSkin.enabled == false then return false end
  return true
end

local ITEMS = {
  [2928] = { name = "Dust of Decay", quality = 1, icon = "Interface\\Icons\\INV_Misc_Dust_01", stack = 20 },
  [3371] = { name = "Empty Vial", quality = 1, icon = "Interface\\Icons\\INV_Drink_06", stack = 20 },
  [3372] = { name = "Leaded Vial", quality = 1, icon = "Interface\\Icons\\INV_Drink_06", stack = 20 },
  [8924] = { name = "Dust of Deterioration", quality = 1, icon = "Interface\\Icons\\INV_Misc_Dust_02", stack = 20 },
  [6947] = { name = "Instant Poison", quality = 1, icon = "Interface\\Icons\\Ability_Poisons", stack = 20 },
  [6949] = { name = "Instant Poison II", quality = 1, icon = "Interface\\Icons\\Ability_Poisons", stack = 20 },
  [6220] = { name = "Meteor Shard", quality = 3, icon = "Interface\\Icons\\INV_Weapon_ShortBlade_01", classID = 2, subclassID = 15, equipLoc = "INVTYPE_WEAPON" },
  [13759] = { name = "Raw Nightfin Snapper", quality = 1, icon = "Interface\\Icons\\inv_misc_fish_13", stack = 20 },
  [159] = { name = "Refreshing Spring Water", quality = 1, icon = "Interface\\Icons\\inv_drink_06", stack = 20 },
  [13931] = { name = "Nightfin Soup", quality = 1, icon = "Interface\\Icons\\inv_drink_17", stack = 20 },
  [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01", stack = 20 },
  [14530] = { name = "Heavy Runecloth Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_12", stack = 20 },
}

local function makeRogueClient()
  local dead = false
  local activeProf = nil
  local learnedIP2 = false
  local openTradeSkillCalls = {}
  local closeModernCalls = 0
  local closeClassicCalls = 0

  local bagCounts = {
    [2928] = 6,   -- Dust of Decay
    [3371] = 10,  -- Empty Vial
    [3372] = 10,  -- Leaded Vial
    [8924] = 8,   -- Dust of Deterioration
    [6947] = 14,  -- Instant Poison in bags
    [13759] = 4,
    [159] = 6,
    [14047] = 10,
  }
  local function buildBags()
    local b0 = {}
    for id, cnt in pairs(bagCounts) do
      if cnt > 0 then b0[#b0 + 1] = { id = id, count = cnt } end
    end
    return { [0] = b0 }
  end

  local c = FakeGame.newClient({
    name = "Shifty",
    class = "ROGUE",
    race = { "Undead", "Scourge" },
    faction = "Horde",
    level = 28,
    sources = SOURCES,
    hardware = true,
    bindingsXml = BINDINGS_XML,
    now = function() return now end,
    time = function() return now end,
    after = after,
    items = ITEMS,
    bags = buildBags(),
    equipped = { [16] = { 6220, 0 } },
    known = { Poisons = true, Cooking = true, ["First Aid"] = true },
    skills = {
      { name = "Poisons", rank = 121, max = 140, id = 40 },
      { name = "Cooking", rank = 250, max = 300, id = 185 },
      { name = "First Aid", rank = 225, max = 300, id = 129 },
    },
    db = {},
    charDB = {},
  })

  -- Modern 12.0 ProfessionsFrame + ProfessionsBookFrame + C_TradeSkillUI
  local profFrame = c.env.CreateFrame("Frame", "ProfessionsFrame", c.env.UIParent)
  profFrame:SetSize(940, 655)
  profFrame:EnableMouse(true)
  profFrame:Hide()
  c.env.ProfessionsFrame = profFrame

  local bookFrame = c.env.CreateFrame("Frame", "ProfessionsBookFrame", c.env.UIParent)
  bookFrame:SetSize(640, 500)
  bookFrame:EnableMouse(true)
  bookFrame:Hide()
  c.env.ProfessionsBookFrame = bookFrame

  -- Helper to spawn a deeply nested lazy ScrollBox/SchematicForm button tree inside ProfessionsFrame
  local lazyButtons = {}
  local function spawnLazyBlizzardTree(depth)
    local cur = profFrame
    for d = 1, depth do
      local f = c.env.CreateFrame("Frame", nil, cur)
      f:EnableMouse(true)
      f:SetMouseClickEnabled(true)
      f:SetMouseMotionEnabled(true)
      f:EnableMouseWheel(true)
      cur = f
    end
    local btn = c.env.CreateFrame("Button", nil, cur)
    btn:EnableMouse(true)
    btn:SetMouseClickEnabled(true)
    btn:SetMouseMotionEnabled(true)
    btn:EnableMouseWheel(true)
    lazyButtons[#lazyButtons + 1] = btn
    return btn
  end

  local RECIPES_BY_PROF = {
    Poisons = function()
      return {
        allIds = { 28421, 28422 },
        byId = {
          [28421] = {
            recipeID = 28421, name = "Instant Poison", learned = true,
            difficulty = "optimal", itemID = 6947, icon = "Interface\\Icons\\Ability_Poisons",
            reagents = { { itemID = 2928, qty = 1 }, { itemID = 3371, qty = 1 } },
          },
          [28422] = {
            recipeID = 28422, name = "Instant Poison II", learned = learnedIP2,
            difficulty = "optimal", itemID = 6949, icon = "Interface\\Icons\\Ability_Poisons",
            reagents = { { itemID = 8924, qty = 1 }, { itemID = 3372, qty = 1 } },
          },
        },
        skill = 121, maxSkill = 140,
      }
    end,
    Cooking = function()
      return {
        allIds = { 18244 },
        byId = {
          [18244] = {
            recipeID = 18244, name = "Nightfin Soup", learned = true,
            difficulty = "medium", itemID = 13931, icon = "Interface\\Icons\\inv_drink_17",
            reagents = { { itemID = 13759, qty = 1 }, { itemID = 159, qty = 1 } },
          },
        },
        skill = 250, maxSkill = 300,
      }
    end,
    ["First Aid"] = function()
      return {
        allIds = { 18630 },
        byId = {
          [18630] = {
            recipeID = 18630, name = "Heavy Runecloth Bandage", learned = true,
            difficulty = "trivial", itemID = 14530, icon = "Interface\\Icons\\INV_Misc_Bandage_12",
            reagents = { { itemID = 14047, qty = 2 } },
          },
        },
        skill = 225, maxSkill = 300,
      }
    end,
  }

  local function currentData()
    return activeProf and RECIPES_BY_PROF[activeProf] and RECIPES_BY_PROF[activeProf]() or nil
  end

  local function openModernProf(profName)
    activeProf = profName
    profFrame:Show()
    c.fire("TRADE_SKILL_SHOW")
  end

  local function closeModernProf()
    if activeProf or profFrame:IsShown() then
      activeProf = nil
      profFrame:Hide()
      c.fire("TRADE_SKILL_CLOSE")
    end
  end

  c.env.UnitIsDeadOrGhost = function() return dead end
  c.env.HideUIPanel = function(f) if f and f.Hide then f:Hide() end end
  local origToggleBook = c.env.ToggleProfessionsBook
  local function pressK()
    if bookFrame:IsShown() then bookFrame:Hide() else bookFrame:Show() end
    if type(origToggleBook) == "function" then origToggleBook() else c.ns.profOverview.onBookToggled() end
  end

  local openTSAllowed = true
  c.env.C_TradeSkillUI = {
    GetBaseProfessionInfo = function()
      local d = currentData()
      if not d then return nil end
      return { professionName = activeProf, skillLevel = d.skill, maxSkillLevel = d.maxSkill }
    end,
    GetChildProfessionInfo = function()
      local d = currentData()
      if not d then return nil end
      return { professionName = activeProf, skillLevel = d.skill, maxSkillLevel = d.maxSkill }
    end,
    GetAllRecipeIDs = function()
      local d = currentData()
      return d and d.allIds or {}
    end,
    GetRecipeInfo = function(id)
      local d = currentData()
      local r = d and d.byId[id] or nil
      if not r then return nil end
      return {
        recipeID = r.recipeID, name = r.name, learned = r.learned,
        difficulty = r.difficulty, itemID = r.itemID, icon = r.icon,
        hyperlink = "|cff71d5ff|Henchant:" .. r.recipeID .. "|h[" .. r.name .. "]|h|r",
      }
    end,
    GetRecipeSchematic = function(id)
      local d = currentData()
      local r = d and d.byId[id] or nil
      if not r then return nil end
      local slots = {}
      for _, rg in ipairs(r.reagents) do
        slots[#slots + 1] = { required = true, quantityRequired = rg.qty, reagents = { { itemID = rg.itemID } } }
      end
      return { outputItemID = r.itemID, reagentSlotSchematics = slots }
    end,
    GetRecipeItemLink = function(id)
      local d = currentData()
      local r = d and d.byId[id] or nil
      return r and ("|cffffffff|Hitem:" .. r.itemID .. "::::::::28:::::::|h[" .. ITEMS[r.itemID].name .. "]|h|r") or ""
    end,
    OpenTradeSkill = function(skillLine)
      openTradeSkillCalls[#openTradeSkillCalls + 1] = skillLine
      if not openTSAllowed then return false end
      if skillLine == 40 then openModernProf("Poisons"); return true end
      if skillLine == 185 then openModernProf("Cooking"); return true end
      if skillLine == 129 then openModernProf("First Aid"); return true end
      return false
    end,
    CloseTradeSkill = function()
      closeModernCalls = closeModernCalls + 1
      closeModernProf()
    end,
    CraftRecipe = function() return true end,
  }
  -- Classic CloseTradeSkill also exists as a stub (mirrors Forever 12.0!) and does NOT close modern ProfessionsFrame
  c.env.CloseTradeSkill = function()
    closeClassicCalls = closeClassicCalls + 1
  end

  -- Intercept secure spell/macro clicks so clicking "Open Poisons" / "Open Cooking" / "Open First Aid" opens live prof
  local origClick = FakeGame.click
  local function clickSecure(btn)
    local ov = c.ns.btnSkin.getSecureOverlay(btn)
    check(ov ~= nil and ov:IsShown(), "expected visible secure overlay on button")
    local pre = ov:GetScript("PreClick")
    if pre then pre(ov, "LeftButton", false) end
    local tp = ov:GetAttribute("type")
    local sp = ov:GetAttribute("spell")
    local mt = ov:GetAttribute("macrotext")
    local castName = (tp == "spell" and sp) or (tp == "macro" and mt and mt:match("/cast%s+([^\n]+)")) or nil
    check(castName ~= nil and castName ~= "", "secure overlay must cast a spell (type=" .. tostring(tp) .. ", spell=" .. tostring(sp) .. ", macro=" .. tostring(mt) .. ")")
    if castName == "Poisons" or castName == "Cooking" or castName == "First Aid" then
      openModernProf(castName)
    end
    local post = ov:GetScript("PostClick")
    if post then post(ov, "LeftButton", false) end
    return castName
  end

  -- Re-hook ToggleProfessionsBook onto our custom toggle function (already loaded, so wrap via PLAYER_LOGIN)
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  run(0.2)

  return c, {
    profFrame = profFrame,
    bookFrame = bookFrame,
    spawnLazyBlizzardTree = spawnLazyBlizzardTree,
    openModernProf = openModernProf,
    closeModernProf = closeModernProf,
    setLearnedIP2 = function(v) learnedIP2 = v end,
    setDead = function(v) dead = v end,
    setOpenTSAllowed = function(v) openTSAllowed = v end,
    getOpenTradeSkillCalls = function() return openTradeSkillCalls end,
    getCloseCounts = function() return closeModernCalls, closeClassicCalls end,
    clickSecure = clickSecure,
    origClick = origClick,
    pressK = pressK,
  }
end

local c, h = makeRogueClient()
local BS = c.ns.btnSkin
local PS = c.ns.profStudio
local COOK = c.ns.cookingUI
local FA = c.ns.firstAidUI

-- ============================================================
-- 1. Bug 1: Lazy-created Blizzard children (depth 15) must NOT eat mouse clicks
-- ============================================================
h.openModernProf("Poisons")
-- Simulate Blizzard lazily creating ScrollBox/SchematicForm buttons 1 frame AFTER TRADE_SKILL_SHOW!
local lazyBtn1 = h.spawnLazyBlizzardTree(14)
run(0.08)
local w = PS.windows.poisons
check(PS.isOpen("poisons") and PS.session.open and PS.session.key == "poisons", "1a: Venomist's Kit opened live")
check(h.profFrame:GetAlpha() == 0, "1a: Blizzard ProfessionsFrame faded out")
check(lazyBtn1:IsMouseEnabled() == false, "1b: lazy deep Blizzard child MUST have EnableMouse(false) after after(0)/after(0.05) sweep")
check(lazyBtn1:IsMouseClickEnabled() == false, "1b: lazy deep Blizzard child MUST have MouseClickEnabled(false)")
check(lazyBtn1:IsMouseMotionEnabled() == false, "1b: lazy deep Blizzard child MUST have MouseMotionEnabled(false)")
check(lazyBtn1:IsMouseWheelEnabled() == false, "1b: lazy deep Blizzard child MUST have MouseWheelEnabled(false)")

-- Simulate Blizzard creating ANOTHER button when TRADE_SKILL_LIST_UPDATE fires (e.g. learning a recipe)
local lazyBtn2 = h.spawnLazyBlizzardTree(15)
c.fire("TRADE_SKILL_LIST_UPDATE")
run(0.15)
check(lazyBtn2:IsMouseEnabled() == false, "1c: child created before TRADE_SKILL_LIST_UPDATE MUST be mouse-disabled")

-- ============================================================
-- 2. Bug 3: Training Instant Poison II on modern API (constant #GetAllRecipeIDs()!)
-- ============================================================
check(#(w.allRecipes or {}) == 1 and w.allRecipes[1].name == "Instant Poison",
  "2a: initially 1 learned poison, got " .. tostring(#(w.allRecipes or {})))
h.setLearnedIP2(true)
-- First test via TRADE_SKILL_LIST_UPDATE (even if NEW_RECIPE_LEARNED didn't fire)
c.fire("TRADE_SKILL_LIST_UPDATE")
run(0.2)
check(#(w.allRecipes or {}) == 2,
  "2b: TRADE_SKILL_LIST_UPDATE must discover Instant Poison II even when #GetAllRecipeIDs() stays 2, got " .. tostring(#(w.allRecipes or {})))

-- Now test NEW_RECIPE_LEARNED specifically
h.setLearnedIP2(false)
PS.refresh("poisons")
check(#(w.allRecipes or {}) == 1, "2c: reset to 1 learned poison")
h.setLearnedIP2(true)
c.fire("NEW_RECIPE_LEARNED", 28422)
run(0.2)
check(#(w.allRecipes or {}) == 2,
  "2d: NEW_RECIPE_LEARNED must discover Instant Poison II immediately, got " .. tostring(#(w.allRecipes or {})))

-- ============================================================
-- 3. Bug 4 (image-1.png): qtyRow must NOT overlap targetRow after empty filter/tab
-- ============================================================
local function qtyOffsetY()
  local _, _, _, _, y = w.qtyRow:GetPoint(1)
  return y
end
check(w.selectedRecipe ~= nil and w.targetRow:IsShown(), "3a: poison selected with targetRow shown")
check(qtyOffsetY() == -28, "3a: initial qtyRow Y offset must be -28, got " .. tostring(qtyOffsetY()))

-- Switch to an empty tab ("Deadly") -> sel becomes nil!
w.workbenchTab = "deadly"
PS.drawWindow("poisons")
check(w.selectedRecipe == nil, "3b: Deadly tab has 0 matching recipes (sel == nil)")
check(qtyOffsetY() == 0, "3b: qtyRow moves to 0 when sel == nil, got " .. tostring(qtyOffsetY()))

-- Switch back to "All" -> poison selected again -> qtyRow MUST move back to -28!
w.workbenchTab = "all"
PS.drawWindow("poisons")
check(w.selectedRecipe ~= nil and w.targetRow:IsShown(), "3c: poison selected again with targetRow shown")
check(qtyOffsetY() == -28, "3c: qtyRow MUST return to -28 below targetRow (no overlap!), got " .. tostring(qtyOffsetY()))

-- ============================================================
-- 4. Bug 1b: PS.closeSession must call BOTH C_TradeSkillUI.CloseTradeSkill and CloseTradeSkill
-- ============================================================
local cm0, cc0 = h.getCloseCounts()
PS.closeSession("poisons")
run(0.2)
local cm1, cc1 = h.getCloseCounts()
check(cm1 == cm0 + 1, "4a: PS.closeSession MUST call C_TradeSkillUI.CloseTradeSkill even when CloseTradeSkill exists")
check(cc1 == cc0 + 1, "4a: PS.closeSession also calls CloseTradeSkill")
check(not h.profFrame:IsShown() and h.profFrame:GetAlpha() == 1, "4b: Blizzard ProfessionsFrame closed & restored cleanly")
check(lazyBtn1:IsMouseEnabled() == true and lazyBtn2:IsMouseEnabled() == true, "4c: Blizzard child mouse flags restored on close")

-- ============================================================
-- 5. Bug 2a: BS.PROF_SKILL_LINES.poisons == 40 & K-key re-opens LIVE Poisons
-- ============================================================
check(BS.PROF_SKILL_LINES and BS.PROF_SKILL_LINES.poisons == 40,
  "5a: BS.PROF_SKILL_LINES.poisons must be 40, got " .. tostring(BS.PROF_SKILL_LINES and BS.PROF_SKILL_LINES.poisons))
h.pressK()
run(0.25)
local ots = h.getOpenTradeSkillCalls()
check(#ots >= 1 and ots[#ots] == 40, "5b: K-key must call C_TradeSkillUI.OpenTradeSkill(40) for remembered poisons")
check(PS.isOpen("poisons") and PS.session.open and PS.session.key == "poisons",
  "5c: K-key opens Venomist's Kit LIVE (not stuck in cached mode)")
check(w.craftOneBtn.labelText:GetText() == "Brew 1" and isBtnEnabled(w.craftOneBtn),
  "5d: live Venomist's Kit shows enabled 'Brew 1', got " .. tostring(w.craftOneBtn.labelText:GetText()))
local craftOvLive = BS.getSecureOverlay(w.craftOneBtn)
check(not shown(craftOvLive), "5e: craftOneBtn secure Open overlay MUST stay hidden when live")

PS.closeSession("poisons")
run(0.2)

-- ============================================================
-- 6. Bug 2b: Cached-mode "Open Poisons" / "Open Cooking" / "Open First Aid" works in 1 click!
-- ============================================================
-- Simulate K when C_TradeSkillUI.OpenTradeSkill(40) fails (returns false) -> cached Venomist's Kit opens!
h.setOpenTSAllowed(false)
h.pressK()
run(0.25)
check(PS.isOpen("poisons") and not PS.session.open, "6a: fallback opens cached Venomist's Kit")
check(w.craftOneBtn.labelText:GetText() == "Open Poisons",
  "6b: cached Venomist's Kit labels primary button 'Open Poisons', got " .. tostring(w.craftOneBtn.labelText:GetText()))
check(isBtnEnabled(w.craftOneBtn), "6c: cached alive 'Open Poisons' button MUST be enabled!")
local openCast = h.clickSecure(w.craftOneBtn)
run(0.25)
check(openCast == "Poisons", "6d: clicking 'Open Poisons' casts Poisons")
check(PS.session.open and PS.session.key == "poisons", "6e: clicking 'Open Poisons' transitions Venomist's Kit to LIVE!")
check(w.craftOneBtn.labelText:GetText() == "Brew 1", "6f: once live, button switches to 'Brew 1'")
check(not shown(BS.getSecureOverlay(w.craftOneBtn)), "6g: once live, secure Open overlay hides so Brew clicks work")
PS.closeSession("poisons")
run(0.2)

-- Same for Cooking (cached alive -> clickable "Open Cooking" -> goes live!)
h.openModernProf("Cooking")
run(0.2)
check(COOK.isOpen() and COOK.atCooking, "6h: live Cooking populates cache")
COOK.closeSession()
run(0.2)
COOK.open()
run(0.1)
local cw = COOK.window
check(COOK.isOpen() and not COOK.atCooking, "6i: cached Cooking opens offline")
check(cw.cookOneBtn.labelText:GetText() == "Open Cooking" and isBtnEnabled(cw.cookOneBtn),
  "6j: cached alive Cooking 'Open Cooking' button MUST be enabled!")
local cookCast = h.clickSecure(cw.cookOneBtn)
run(0.25)
check(cookCast == "Cooking" and COOK.atCooking, "6k: clicking 'Open Cooking' opens live Cooking!")
check(not shown(BS.getSecureOverlay(cw.cookOneBtn)), "6l: once live, Cooking Open overlay hides")
COOK.closeSession()
run(0.2)

-- Same for First Aid (cached alive -> clickable "Open First Aid" -> goes live, plus closeSession calls modern CloseTradeSkill!)
h.openModernProf("First Aid")
run(0.2)
check(FA.isOpen() and FA.atFirstAid, "6m: live First Aid populates cache")
local faCm0 = select(1, h.getCloseCounts())
FA.closeSession()
run(0.2)
check(select(1, h.getCloseCounts()) == faCm0 + 1, "6n: FA.closeSession calls C_TradeSkillUI.CloseTradeSkill")
FA.open()
run(0.1)
local fw = FA.window
check(FA.isOpen() and not FA.atFirstAid, "6o: cached First Aid opens offline")
check(fw.craftOneBtn.labelText:GetText() == "Open First Aid" and isBtnEnabled(fw.craftOneBtn),
  "6p: cached alive First Aid 'Open First Aid' button MUST be enabled!")
local faCast = h.clickSecure(fw.craftOneBtn)
run(0.25)
check(faCast == "First Aid" and FA.atFirstAid, "6q: clicking 'Open First Aid' opens live First Aid!")
check(not shown(BS.getSecureOverlay(fw.craftOneBtn)), "6r: once live, First Aid Open overlay hides")
FA.closeSession()
run(0.2)

-- Verify zero taint, zero blocked, zero errors across entire scenario
check(#FakeGame.tainted(c) == 0, "zero taint: " .. table.concat(FakeGame.tainted(c), "; "))
check(#c.blocked == 0, "zero blocked: " .. table.concat(c.blocked, "; "))
check(#c.errors == 0, "zero errors: " .. table.concat(c.errors, "; "))
