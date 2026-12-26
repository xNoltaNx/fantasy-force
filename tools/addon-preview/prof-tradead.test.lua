-- Trade Ad Highlighting, Filter Pill, Top-Pinning & 1-Click Toggle across all crafting UIs (run by kos.test.ts):
-- Tests ns.rpTradeAd shared helpers (activeRecipeSet, isInTradeAd, toggleRecipe live sync without open picker),
-- ProfStudio.lua (Enchanting, Alchemy, plus Smelting unsupported guard), CookingUI.lua, and FirstAidUI.lua,
-- verifying gold AD row badge + accent, top-of-tier sorting, Trade Ad filter pill (including 0-avail recipes),
-- detail pane + Trade Ad / In Trade Ad toggle button, live sync, zero overlap in pill strip, and zero taint/blocks.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do
  SOURCES[i] = { name = name, src = ADDON_SOURCES[i] }
end
bit = { band = function(a, b) return a & b end }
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

local function shown(f) return f and f._shown and true or false end

local ITEMS = {
  -- Alchemy
  [13468] = { name = "Black Lotus", quality = 2, icon = "Interface\\Icons\\INV_Herb_BlackLotus", ilvl = 60 },
  [13463] = { name = "Dreamfoil", quality = 1, icon = "Interface\\Icons\\INV_Herb_DreamFoil", ilvl = 55 },
  [13465] = { name = "Mountain Silversage", quality = 1, icon = "Interface\\Icons\\INV_Herb_MountainSilverSage", ilvl = 55 },
  [13466] = { name = "Plaguebloom", quality = 1, icon = "Interface\\Icons\\INV_Herb_PlagueBloom", ilvl = 55 },
  [8846]  = { name = "Gromsblood", quality = 1, icon = "Interface\\Icons\\INV_Herb_16", ilvl = 50 },
  [13512] = { name = "Flask of Supreme Power", quality = 2, icon = "Interface\\Icons\\INV_Potion_41", ilvl = 60 },
  [13447] = { name = "Elixir of the Mongoose", quality = 1, icon = "Interface\\Icons\\INV_Potion_32", ilvl = 56 },
  [13444] = { name = "Major Mana Potion", quality = 1, icon = "Interface\\Icons\\INV_Potion_76", ilvl = 55 },
  [3829]  = { name = "Frost Oil", quality = 1, icon = "Interface\\Icons\\INV_Potion_20", ilvl = 40 },
  [929]   = { name = "Healing Potion", quality = 1, icon = "Interface\\Icons\\INV_Potion_51", ilvl = 22 },
  -- Enchanting
  [14344] = { name = "Large Brilliant Shard", quality = 3, icon = "Interface\\Icons\\INV_Enchant_ShardBrilliantLarge", ilvl = 60 },
  [16203] = { name = "Greater Eternal Essence", quality = 2, icon = "Interface\\Icons\\INV_Enchant_EssenceEternalLarge", ilvl = 58 },
  [16204] = { name = "Illusion Dust", quality = 1, icon = "Interface\\Icons\\INV_Enchant_DustIllusion", ilvl = 55 },
  [11176] = { name = "Dream Dust", quality = 1, icon = "Interface\\Icons\\INV_Enchant_DustDream", ilvl = 45 },
  [7078]  = { name = "Essence of Fire", quality = 2, icon = "Interface\\Icons\\Spell_Fire_Volcano", ilvl = 55 },
  [7080]  = { name = "Essence of Water", quality = 2, icon = "Interface\\Icons\\Spell_Frost_SummonWaterElemental", ilvl = 55 },
  -- Cooking
  [13931] = { name = "Nightfin Soup", quality = 1, ilvl = 45, level = 35, icon = "Interface\\Icons\\inv_drink_17" },
  [18254] = { name = "Runn Tum Tuber Surprise", quality = 1, ilvl = 55, level = 45, icon = "Interface\\Icons\\inv_misc_food_64" },
  [20452] = { name = "Smoked Desert Dumplings", quality = 1, ilvl = 60, level = 45, icon = "Interface\\Icons\\inv_misc_food_64" },
  [2680]  = { name = "Spiced Wolf Meat", quality = 1, ilvl = 5, level = 1, icon = "Interface\\Icons\\inv_misc_food_15" },
  [13759] = { name = "Raw Nightfin Snapper", quality = 1, icon = "Interface\\Icons\\inv_misc_fish_13" },
  [159]   = { name = "Refreshing Spring Water", quality = 1, icon = "Interface\\Icons\\inv_drink_06" },
  [18255] = { name = "Runn Tum Tuber", quality = 1, icon = "Interface\\Icons\\inv_misc_food_wheat_02" },
  [3713]  = { name = "Soothing Spices", quality = 1, icon = "Interface\\Icons\\inv_misc_herb_07" },
  [20424] = { name = "Sandworm Meat", quality = 1, icon = "Interface\\Icons\\inv_misc_food_15" },
  [2672]  = { name = "Stringy Wolf Meat", quality = 1, icon = "Interface\\Icons\\inv_misc_food_15" },
  [2678]  = { name = "Mild Spices", quality = 1, icon = "Interface\\Icons\\inv_misc_herb_11" },
  -- First Aid
  [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01" },
  [4338]  = { name = "Mageweave Cloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_Mageweave_01" },
  [19441] = { name = "Huge Venom Sac", quality = 1, icon = "Interface\\Icons\\INV_Misc_Organ_04" },
  [14530] = { name = "Heavy Runecloth Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_12" },
  [14529] = { name = "Runecloth Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_11" },
  [19440] = { name = "Powerful Anti-Venom", quality = 1, icon = "Interface\\Icons\\INV_Drink_14" },
  [8545]  = { name = "Heavy Mageweave Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_20" },
  -- Smelting
  [10620] = { name = "Thorium Ore", quality = 1, icon = "Interface\\Icons\\INV_Ore_Thorium_02" },
  [12359] = { name = "Thorium Bar", quality = 1, icon = "Interface\\Icons\\INV_Ingot_07" },
}

local DEFAULT_BAGS = {
  [0] = {
    { id = 13468, count = 2 },  -- Black Lotus
    { id = 13463, count = 20 }, -- Dreamfoil
    { id = 13465, count = 16 }, -- Mountain Silversage
    { id = 13466, count = 10 }, -- Plaguebloom
    { id = 14344, count = 6 },  -- Large Brilliant Shard
    { id = 16203, count = 14 }, -- Greater Eternal Essence
    { id = 16204, count = 24 }, -- Illusion Dust
    -- Note: Essence of Fire (7078), Essence of Water (7080), Dream Dust (11176) missing -> 0 craftable for Spell Power & Impact!
    { id = 13759, count = 6 },  -- Raw Nightfin Snapper
    { id = 159,   count = 10 }, -- Refreshing Spring Water
    { id = 18255, count = 4 },  -- Runn Tum Tuber
    { id = 3713,  count = 12 }, -- Soothing Spices
    { id = 2672,  count = 8 },  -- Stringy Wolf Meat
    { id = 2678,  count = 8 },  -- Mild Spices
    -- Note: Sandworm Meat (20424) missing -> Smoked Desert Dumplings is 0 craftable!
    { id = 14047, count = 20 }, -- Runecloth
    { id = 4338,  count = 10 }, -- Mageweave Cloth
    -- Note: Huge Venom Sac (19441) missing -> Powerful Anti-Venom is 0 craftable!
    { id = 10620, count = 10 }, -- Thorium Ore
  },
}

local function makeClient(extra)
  extra = extra or {}
  local errors = {}
  local c = FakeGame.newClient({
    name = "Azujin Rimetusk",
    class = "MAGE",
    race = { "Troll", "Troll" },
    level = 60,
    guild = "Fantasy Force",
    sources = SOURCES,
    db = extra.db or {},
    charDB = extra.charDB or {},
    items = ITEMS,
    now = function() return now end,
    time = function() return now end,
    after = after,
    bags = extra.bags or DEFAULT_BAGS,
    pcall = function(fn, ...)
      local r = table.pack(pcall(fn, ...))
      if not r[1] then errors[#errors + 1] = tostring(r[2]) end
      return table.unpack(r, 1, r.n)
    end,
  })
  c.errors = errors
  c.fire("PLAYER_LOGIN")
  run(0.2)
  return c
end

local function checkPillsFit(c, container, pills, label)
  local cl, _, cw = FakeGame.rect(c, container)
  local cr = cl + cw
  local rects = {}
  for k, p in pairs(pills) do
    if shown(p) then
      local l, b, w, h = FakeGame.rect(c, p)
      check(l >= cl and (l + w) <= cr,
        string.format("%s pill '%s' overflows container (pill=%.1f..%.1f, well=%.1f..%.1f)", label, k, l, l + w, cl, cr))
      rects[#rects + 1] = { key = k, l = l, r = l + w, b = b, t = b + h }
    end
  end
  -- 2D bounding-box non-overlap (supports multi-row layouts like Search + [star] toggle above 5 filter pills)
  for i = 1, #rects do
    for j = i + 1, #rects do
      local a, b = rects[i], rects[j]
      local overlapX = (a.l < b.r - 0.01) and (b.l < a.r - 0.01)
      local overlapY = (a.b < b.t - 0.01) and (b.b < a.t - 0.01)
      check(not (overlapX and overlapY),
        string.format("%s pills '%s' and '%s' overlap in 2D (x:%.1f..%.1f vs %.1f..%.1f, y:%.1f..%.1f vs %.1f..%.1f)",
          label, a.key, b.key, a.l, a.r, b.l, b.r, a.b, a.t, b.b, b.t))
    end
  end
end

local function checkAdIconBadge(c, row, label, wantAlpha)
  local b = row.adBadge
  check(b and shown(b), label .. ": shows compact Trade Ad icon badge")
  check(b:GetWidth() <= 14 and b:GetHeight() <= 14,
    label .. ": Trade Ad badge <= 14x14, got " .. tostring(b:GetWidth()) .. "x" .. tostring(b:GetHeight()))
  check(b.icon ~= nil and tostring(b.icon:GetTexture() or "") ~= "",
    label .. ": Trade Ad badge renders icon texture")
  check(not b:IsMouseEnabled(), label .. ": Trade Ad icon badge does not steal row clicks")
  if wantAlpha == "muted" then
    check(b:GetAlpha() < 0.85, label .. ": outside Trade Ad tab badge is muted, got alpha=" .. tostring(b:GetAlpha()))
  elseif wantAlpha == "full" then
    check(b:GetAlpha() == 1, label .. ": inside Trade Ad tab badge is full alpha=1, got " .. tostring(b:GetAlpha()))
  end
  if row.badge and shown(row.badge) then
    local _, badgeB = FakeGame.rect(c, row.badge)
    local _, adB, _, adH = FakeGame.rect(c, b)
    local adTop = adB + adH
    check(adTop <= badgeB - 2,
      string.format("%s: zero vertical overlap between count badge (bottom=%.1f) and Trade Ad icon (top=%.1f)",
        label, badgeB, adTop))
  end
end

-- ============================================================================
-- 1. RpTradeAd shared helpers: activeRecipeSet, isInTradeAd, toggleRecipe
-- ============================================================================
do
  local c = makeClient()
  local TA = c.ns.rpTradeAd
  check(type(TA) == "table", "ns.rpTradeAd must exist")
  check(type(TA.activeRecipeSet) == "function", "TA.activeRecipeSet must be exported")
  check(type(TA.isInTradeAd) == "function", "TA.isInTradeAd must be exported")

  -- Seed a long Enchanting recipe list so only top spotlights + pinned fit in 255 bytes
  local recList = {
    { id = 20034, name = "Enchant Weapon - Crusader" },
    { id = 22749, name = "Enchant Weapon - Spell Power" },
    { id = 20025, name = "Enchant Chest - Greater Stats" },
    { id = 23802, name = "Enchant Bracer - Healing Power" },
    { id = 20015, name = "Enchant Cloak - Superior Defense" },
    { id = 7418,  name = "Enchant Bracer - Minor Health" },
  }
  for i = 1, 25 do
    recList[#recList + 1] = { id = 50000 + i, name = "Enchant Cloak - Filler Formula " .. i }
  end
  local db = c.db()
  db.characters["Azujin Rimetusk"] = db.characters["Azujin Rimetusk"] or {}
  db.characters["Azujin Rimetusk"].recipes = { Enchanting = recList }

  -- Auto-featured spotlights match, including case-insensitive & stripped Enchant / Formula: prefixes!
  local set, count = TA.activeRecipeSet("Enchanting")
  check(type(set) == "table" and type(count) == "number" and count >= 3,
    "activeRecipeSet returns lookup table and positive count, got count=" .. tostring(count))
  check(TA.isInTradeAd("Enchanting", "Enchant Weapon - Spell Power") == true,
    "isInTradeAd matches exact Enchanting name")
  check(TA.isInTradeAd("Enchanting", "enchant weapon - spell power") == true,
    "isInTradeAd matches case-insensitively")
  check(TA.isInTradeAd("Enchanting", "Formula: Enchant Weapon - Spell Power") == true,
    "isInTradeAd matches with Formula: prefix")
  check(TA.isInTradeAd("Enchanting", "Weapon - Spell Power") == true,
    "isInTradeAd matches without Enchant prefix")
  check(TA.isInTradeAd("Enchanting", "Enchant Cloak - Filler Formula 25") == false,
    "low-priority overflow recipe is NOT in Trade Ad")

  -- Explicitly pinned recipe is included even if not a spotlight or bumped by byte cap
  local prefs = TA.prefs("Enchanting")
  prefs.pinned["Enchant Bracer - Minor Health"] = true
  check(TA.isInTradeAd("Enchanting", "Enchant Bracer - Minor Health") == true,
    "explicitly pinned recipe is included in activeRecipeSet / isInTradeAd")

  -- Explicitly hidden recipe is excluded even if spotlight
  prefs.hidden["Enchant Weapon - Crusader"] = true
  check(TA.isInTradeAd("Enchanting", "Enchant Weapon - Crusader") == false,
    "hidden spotlight recipe is excluded from activeRecipeSet / isInTradeAd")

  -- Unsupported profession (Smelting) returns empty set, 0 count, false
  local smSet, smCount = TA.activeRecipeSet("Smelting")
  check(type(smSet) == "table" and smCount == 0, "Smelting returns empty set and 0 count")
  check(TA.isInTradeAd("Smelting", "Smelt Thorium") == false, "Smelting isInTradeAd returns false")

  -- TA.toggleRecipe works cleanly when TA.picker is NOT open (nil)
  check(TA.picker == nil, "picker is not open yet")
  TA.toggleRecipe("Enchanting", "Enchant Weapon - Spell Power", true)
  check(TA.isInTradeAd("Enchanting", "Enchant Weapon - Spell Power") == false,
    "toggleRecipe with picker closed removes active recipe cleanly")
  TA.toggleRecipe("Enchanting", "Enchant Weapon - Spell Power", false)
  check(TA.isInTradeAd("Enchanting", "Enchant Weapon - Spell Power") == true,
    "toggleRecipe with picker closed re-pins recipe cleanly")
  check(#c.errors == 0, "zero errors in RpTradeAd helper tests: " .. table.concat(c.errors, "; "))
end

-- ============================================================================
-- 2. ProfStudio.lua: Enchanting (CraftFrame) + Alchemy + Smelting guard
-- ============================================================================
do
  local c = makeClient()
  local PS = c.ns.profStudio
  local TA = c.ns.rpTradeAd

  -- Hide some recipes so ONLY Spell Power (0 avail!) and Bracer - Greater Intellect (craftable, low tier) are in Trade Ad!
  -- This tests BOTH top-of-readiness-tier pinning AND 0-avail visibility under the Trade Ad filter!
  local enchList = {
    { id = 22749, name = "Enchant Weapon - Spell Power", skillType = "optimal",
      desc = "+30 Spell Damage.",
      reagents = { { id = 14344, count = 4 }, { id = 7078, count = 2 }, { id = 7080, count = 2 } } }, -- 0 avail!
    { id = 20034, name = "Enchant Weapon - Crusader", skillType = "optimal",
      desc = "Crusader heal & +100 Str.",
      reagents = { { id = 14344, count = 2 }, { id = 16203, count = 2 } } }, -- craftable!
    { id = 20025, name = "Enchant Chest - Greater Stats", skillType = "medium",
      desc = "+4 All Stats.",
      reagents = { { id = 14344, count = 1 }, { id = 16204, count = 4 } } }, -- craftable!
    { id = 20008, name = "Enchant Bracer - Greater Intellect", skillType = "trivial",
      desc = "+7 Intellect.",
      reagents = { { id = 16203, count = 1 }, { id = 16204, count = 2 } } }, -- craftable, low tier!
    { id = 13695, name = "Enchant 2H Weapon - Impact", skillType = "easy",
      desc = "+5 Damage.",
      reagents = { { id = 11176, count = 4 } } }, -- 0 avail!
  }
  local ep = TA.prefs("Enchanting")
  ep.hidden["Enchant Weapon - Crusader"] = true
  ep.hidden["Enchant Chest - Greater Stats"] = true
  ep.hidden["Enchant 2H Weapon - Impact"] = true
  ep.pinned["Enchant Bracer - Greater Intellect"] = true
  ep.pinned["Enchant Weapon - Spell Power"] = true

  c.openCraft({ prof = "Enchanting", skill = 300, max = 300, list = enchList })
  run(0.1)

  local w = PS.getWindow("enchanting")
  check(PS.isOpen("enchanting") and w ~= nil, "Enchanter's Sanctum opened")
  check(w.filterBtns.tradead ~= nil and shown(w.filterBtns.tradead), "Enchanting shows Trade Ad filter pill")
  checkPillsFit(c, w.leftWell, w.filterBtns, "ProfStudio Enchanting")

  -- Trade Ad filter pill displays count of active Trade Ad recipes (2)
  local pillTxt = tostring(w.filterBtns.tradead.label:GetText())
  check(pillTxt:find("2", 1, true) ~= nil, "Trade Ad filter pill shows count 2, got '" .. pillTxt .. "'")

  -- Direction A sort order: Ready -> Fav -> Skill-Up/Tier -> Ad -> Name!
  check(w.visibleRecipes[1].name == "Enchant Weapon - Crusader",
    "High-tier Crusader stays #1 in Ready (Ad doesn't hijack top sort), got " .. tostring(w.visibleRecipes[1] and w.visibleRecipes[1].name))
  local bracerRow
  for i = 1, PS.LIST_ROWS do
    if shown(w.recipeRows[i]) and w.recipeRows[i].recipe.name == "Enchant Bracer - Greater Intellect" then
      bracerRow = w.recipeRows[i]
      break
    end
  end
  check(bracerRow ~= nil, "Found Bracer - Greater Intellect row in Ready")
  checkAdIconBadge(c, bracerRow, "ProfStudio Enchanting Ready", "muted")
  check(bracerRow.adBar and shown(bracerRow.adBar), "Trade Ad row shows accent bar")
  check(w.recipeRows[1].adBadge and not shown(w.recipeRows[1].adBadge), "Non-Ad Crusader row hides AD badge")

  -- In All: craftable tier first (Crusader #1), then uncraftable tier (Spell Power ahead of Impact)
  FakeGame.click(c, w.filterBtns.all)
  check(#w.visibleRecipes == 5, "All shows all 5 enchants")
  check(w.visibleRecipes[1].name == "Enchant Weapon - Crusader", "All #1 = highest-tier craftable")
  check(w.visibleRecipes[4].name == "Enchant Weapon - Spell Power",
    "Uncraftable Trade Ad (Spell Power) pins above uncraftable non-Ad (Impact), got " .. tostring(w.visibleRecipes[4] and w.visibleRecipes[4].name))
  check(w.visibleRecipes[5].name == "Enchant 2H Weapon - Impact", "Uncraftable non-Ad sorts last")

  -- Clicking Trade Ad filter pill shows ONLY active Trade Ad recipes (both craftable AND 0-avail!)
  FakeGame.click(c, w.filterBtns.tradead)
  check(w.filter == "tradead", "Trade Ad filter active")
  check(#w.visibleRecipes == 2, "Trade Ad filter shows exactly 2 recipes (1 craftable + 1 uncraftable), got " .. tostring(#w.visibleRecipes))
  check(w.visibleRecipes[1].name == "Enchant Bracer - Greater Intellect", "Trade Ad filter #1 is craftable Ad recipe")
  checkAdIconBadge(c, w.recipeRows[1], "ProfStudio Enchanting Trade Ad tab", "full")
  check(w.visibleRecipes[2].name == "Enchant Weapon - Spell Power" and w.visibleRecipes[2].numAvailable == 0,
    "Trade Ad filter includes 0-avail Trade Ad recipe for customer mats!")

  -- Detail pane 1-click Trade Ad toggle button
  check(w.tradeAdBtn ~= nil and shown(w.tradeAdBtn), "Detail pane shows Trade Ad toggle button")
  check(w.tradeAdBtn.label:GetText() == "In Trade Ad",
    "Active recipe shows 'In Trade Ad', got '" .. tostring(w.tradeAdBtn.label:GetText()) .. "'")

  -- Switch to All, select Crusader (NOT in Trade Ad) -> button shows '+ Trade Ad'
  FakeGame.click(c, w.filterBtns.all)
  local crusaderRow
  for i = 1, PS.LIST_ROWS do
    if shown(w.recipeRows[i]) and w.recipeRows[i].recipe.name == "Enchant Weapon - Crusader" then
      crusaderRow = w.recipeRows[i]
      break
    end
  end
  check(crusaderRow ~= nil, "Found Crusader row")
  FakeGame.click(c, crusaderRow)
  check(w.selectedRecipe.name == "Enchant Weapon - Crusader", "Selected Crusader")
  check(w.tradeAdBtn.label:GetText() == "+ Trade Ad",
    "Non-Ad recipe shows '+ Trade Ad', got '" .. tostring(w.tradeAdBtn.label:GetText()) .. "'")

  -- Click '+ Trade Ad' -> toggles ON live in ns.rpTradeAd, updates button, badge, and count immediately!
  FakeGame.click(c, w.tradeAdBtn)
  check(TA.isInTradeAd("Enchanting", "Enchant Weapon - Crusader") == true, "Clicking + Trade Ad adds Crusader to Trade Ad")
  check(w.tradeAdBtn.label:GetText() == "In Trade Ad", "Button flips immediately to 'In Trade Ad'")
  check(tostring(w.filterBtns.tradead.label:GetText()):find("3", 1, true) ~= nil, "Trade Ad pill count updates to 3")

  -- Click 'In Trade Ad' -> removes Crusader live!
  FakeGame.click(c, w.tradeAdBtn)
  check(TA.isInTradeAd("Enchanting", "Enchant Weapon - Crusader") == false, "Clicking In Trade Ad removes Crusader")
  check(w.tradeAdBtn.label:GetText() == "+ Trade Ad", "Button flips back to '+ Trade Ad'")
  check(tostring(w.filterBtns.tradead.label:GetText()):find("2", 1, true) ~= nil, "Trade Ad pill count returns to 2")

  -- Live sync: calling TA.toggleRecipe directly refreshes open ProfStudio window immediately!
  TA.toggleRecipe("Enchanting", "Enchant Weapon - Crusader", false)
  check(w.tradeAdBtn.label:GetText() == "In Trade Ad", "Direct TA.toggleRecipe live-syncs open ProfStudio button")
  check(tostring(w.filterBtns.tradead.label:GetText()):find("3", 1, true) ~= nil, "Direct TA.toggleRecipe live-syncs pill count")

  c.closeCraft()
  run(0.05)

  -- Alchemy (TradeSkillFrame) also has Trade Ad support
  local alchList = {
    { id = 17637, name = "Flask of Supreme Power", item = 13512, skillType = "trivial",
      reagents = { { id = 13468, count = 1 }, { id = 13463, count = 4 }, { id = 13465, count = 2 } } },
    { id = 3171,  name = "Healing Potion", item = 929, skillType = "trivial",
      reagents = { { id = 13463, count = 1 } } },
    { id = 3452,  name = "Frost Oil", item = 3829, skillType = "easy",
      reagents = { { id = 8846, count = 2 } } }, -- 0 avail
  }
  local ap = TA.prefs("Alchemy")
  ap.hidden["Flask of Supreme Power"] = true
  ap.pinned["Healing Potion"] = true
  ap.pinned["Frost Oil"] = true
  c.openTradeSkill({ prof = "Alchemy", skill = 300, max = 300, list = alchList })
  run(0.1)
  local aw = PS.getWindow("alchemy")
  check(PS.isOpen("alchemy") and aw.filterBtns.tradead ~= nil and shown(aw.filterBtns.tradead), "Alchemy shows Trade Ad pill")
  checkPillsFit(c, aw.leftWell, aw.filterBtns, "ProfStudio Alchemy")
  check(aw.visibleRecipes[1].name == "Flask of Supreme Power",
    "High-tier Flask of Supreme Power stays #1 in Alchemy Ready (Ad doesn't hijack sort), got " .. tostring(aw.visibleRecipes[1].name))
  FakeGame.click(c, aw.filterBtns.tradead)
  check(#aw.visibleRecipes == 2, "Alchemy Trade Ad filter shows Healing Potion + 0-avail Frost Oil")
  c.closeTradeSkill()
  run(0.05)

  -- Smelting (NOT supported by RpTradeAd) cleanly hides Trade Ad pill & button
  c.openTradeSkill({
    prof = "Smelting", skill = 300, max = 300,
    list = { { id = 16153, name = "Smelt Thorium", item = 12359, skillType = "trivial", reagents = { { id = 10620, count = 1 } } } },
  })
  run(0.1)
  local sw = PS.getWindow("smelting")
  check(PS.isOpen("smelting"), "Smelting opened")
  check(not shown(sw.filterBtns.tradead), "Smelting hides Trade Ad filter pill")
  check(not shown(sw.tradeAdBtn), "Smelting hides Trade Ad detail button")
  checkPillsFit(c, sw.leftWell, sw.filterBtns, "ProfStudio Smelting")
  c.closeTradeSkill()
  run(0.05)

  check(#FakeGame.tainted(c) == 0, "zero taint in ProfStudio Trade Ad tests")
  check(#c.blocked == 0, "zero blocked actions in ProfStudio Trade Ad tests")
  check(#(c.env.UISpecialFrames or {}) == 0, "zero UISpecialFrames in ProfStudio Trade Ad tests")
  check(#c.errors == 0, "zero errors in ProfStudio Trade Ad tests: " .. table.concat(c.errors, "; "))
end

-- ============================================================================
-- 3. CookingUI.lua: Trade Ad badge, pinning, filter pill, toggle & live sync
-- ============================================================================
do
  local c = makeClient()
  local COOK = c.ns.cookingUI
  local TA = c.ns.rpTradeAd

  local cookList = {
    { id = 22761, name = "Runn Tum Tuber Surprise", item = 18254, diff = "optimal",
      desc = "+10 Intellect.", reagents = { { id = 18255, count = 1 }, { id = 3713, count = 1 } } },
    { id = 18244, name = "Nightfin Soup", item = 13931, diff = "medium",
      desc = "+8 Mana/5s.", reagents = { { id = 13759, count = 1 }, { id = 159, count = 1 } } },
    { id = 24801, name = "Smoked Desert Dumplings", item = 20452, diff = "optimal",
      desc = "+20 Strength.", reagents = { { id = 20424, count = 1 }, { id = 3713, count = 1 } } }, -- 0 avail!
    { id = 2538,  name = "Spiced Wolf Meat", item = 2680, diff = "trivial",
      desc = "Restores health.", reagents = { { id = 2672, count = 1 }, { id = 2678, count = 1 } } },
  }
  -- Hide Runn Tum & Nightfin, pin Spiced Wolf Meat (craftable, trivial) & Dumplings (0 avail)
  local cp = TA.prefs("Cooking")
  cp.hidden["Runn Tum Tuber Surprise"] = true
  cp.hidden["Nightfin Soup"] = true
  cp.pinned["Spiced Wolf Meat"] = true
  cp.pinned["Smoked Desert Dumplings"] = true

  c.openTradeSkill({ prof = "Cooking", skill = 300, max = 300, list = cookList })
  run(0.1)

  local w = COOK.window
  check(COOK.isOpen() and w ~= nil, "CookingUI opened")
  check(w.pills.tradead ~= nil and shown(w.pills.tradead), "CookingUI shows Trade Ad filter pill")
  checkPillsFit(c, w.leftList, w.pills, "CookingUI")

  -- Spiced Wolf Meat (Trade Ad, craftable) pins to #1 above Runn Tum Tuber Surprise (non-Ad, craftable)
  check(w.visibleRecipes[1].name == "Spiced Wolf Meat",
    "Pinned Trade Ad dish sorts #1 in Cooking Ready, got " .. tostring(w.visibleRecipes[1] and w.visibleRecipes[1].name))
  checkAdIconBadge(c, w.recipeRows[1], "CookingUI Ready", "muted")
  check(w.recipeRows[1].adBar and shown(w.recipeRows[1].adBar), "Cooking row 1 shows gold accent bar")
  check(w.recipeRows[2].adBadge and not shown(w.recipeRows[2].adBadge), "Non-Ad Cooking row 2 hides AD badge")

  -- Trade Ad filter pill shows Spiced Wolf Meat (craftable) + Smoked Desert Dumplings (0 avail)
  FakeGame.click(c, w.pills.tradead)
  check(w.filter == "tradead", "Cooking Trade Ad filter active")
  checkAdIconBadge(c, w.recipeRows[1], "CookingUI Trade Ad tab", "full")
  check(#w.visibleRecipes == 2, "Cooking Trade Ad filter shows 2 recipes (incl. 0-avail), got " .. tostring(#w.visibleRecipes))
  check(w.visibleRecipes[2].name == "Smoked Desert Dumplings" and w.visibleRecipes[2].numAvailable == 0,
    "Cooking Trade Ad filter includes 0-avail Dumplings")

  -- Detail toggle button flips state & syncs with ns.rpTradeAd
  check(w.tradeAdBtn ~= nil and shown(w.tradeAdBtn), "Cooking detail shows Trade Ad toggle button")
  check(w.tradeAdBtn.label:GetText() == "In Trade Ad", "Selected Ad dish shows 'In Trade Ad'")
  FakeGame.click(c, w.tradeAdBtn)
  check(TA.isInTradeAd("Cooking", "Spiced Wolf Meat") == false, "Clicking In Trade Ad removes Spiced Wolf Meat")
  check(#w.visibleRecipes == 1, "Trade Ad filter list drops immediately to 1 recipe after toggle off")

  -- Live sync from TA.toggleRecipe
  TA.toggleRecipe("Cooking", "Nightfin Soup", false)
  check(#w.visibleRecipes == 2, "Direct TA.toggleRecipe adds Nightfin Soup live in open CookingUI")
  check(tostring(w.pills.tradead.label:GetText()):find("2", 1, true) ~= nil, "Cooking Trade Ad pill updates live to 2")

  c.closeTradeSkill()
  run(0.05)
  check(#FakeGame.tainted(c) == 0, "zero taint in CookingUI Trade Ad tests")
  check(#c.blocked == 0, "zero blocked actions in CookingUI Trade Ad tests")
  check(#(c.env.UISpecialFrames or {}) == 0, "zero UISpecialFrames in CookingUI Trade Ad tests")
  check(#c.errors == 0, "zero errors in CookingUI Trade Ad tests: " .. table.concat(c.errors, "; "))
end

-- ============================================================================
-- 4. FirstAidUI.lua: Trade Ad badge, pinning, filter pill, toggle & live sync
-- ============================================================================
do
  local c = makeClient()
  local FA = c.ns.firstAidUI
  local TA = c.ns.rpTradeAd

  local faList = {
    { id = 18630, name = "Heavy Runecloth Bandage", item = 14530, skillType = "optimal", reagents = { { id = 14047, count = 2 } } },
    { id = 18629, name = "Runecloth Bandage", item = 14529, skillType = "easy", reagents = { { id = 14047, count = 1 } } },
    { id = 10841, name = "Heavy Mageweave Bandage", item = 8545, skillType = "trivial", reagents = { { id = 4338, count = 2 } } },
    { id = 23787, name = "Powerful Anti-Venom", item = 19440, skillType = "optimal", reagents = { { id = 19441, count = 1 } } }, -- 0 avail!
  }
  local fp = TA.prefs("First Aid")
  fp.hidden["Heavy Runecloth Bandage"] = true
  fp.hidden["Runecloth Bandage"] = true
  fp.pinned["Heavy Mageweave Bandage"] = true
  fp.pinned["Powerful Anti-Venom"] = true

  c.openTradeSkill({ prof = "First Aid", skill = 300, max = 300, list = faList })
  run(0.1)

  local w = FA.window
  check(FA.isOpen() and w ~= nil, "FirstAidUI opened")
  check(w.filterBtns.tradead ~= nil and shown(w.filterBtns.tradead), "FirstAidUI shows Trade Ad filter pill")
  checkPillsFit(c, w.leftWell, w.filterBtns, "FirstAidUI")

  -- Heavy Mageweave Bandage (Trade Ad, craftable) pins to #1 above Heavy Runecloth Bandage (non-Ad, craftable)
  check(w.visibleRecipes[1].name == "Heavy Mageweave Bandage",
    "Pinned Trade Ad bandage sorts #1 in First Aid Ready, got " .. tostring(w.visibleRecipes[1] and w.visibleRecipes[1].name))
  checkAdIconBadge(c, w.recipeRows[1], "FirstAidUI Ready", "muted")
  check(w.recipeRows[1].adBar and shown(w.recipeRows[1].adBar), "First Aid row 1 shows gold accent bar")
  check(w.recipeRows[2].adBadge and not shown(w.recipeRows[2].adBadge), "Non-Ad First Aid row 2 hides AD badge")

  -- Trade Ad filter shows Heavy Mageweave Bandage + 0-avail Powerful Anti-Venom
  FakeGame.click(c, w.filterBtns.tradead)
  check(w.filter == "tradead", "First Aid Trade Ad filter active")
  checkAdIconBadge(c, w.recipeRows[1], "FirstAidUI Trade Ad tab", "full")
  check(#w.visibleRecipes == 2, "First Aid Trade Ad filter shows 2 recipes (incl. 0-avail), got " .. tostring(#w.visibleRecipes))
  check(w.visibleRecipes[2].name == "Powerful Anti-Venom" and w.visibleRecipes[2].numAvailable == 0,
    "First Aid Trade Ad filter includes 0-avail Powerful Anti-Venom")

  -- Detail toggle button toggles cleanly and live-syncs
  check(w.tradeAdBtn ~= nil and shown(w.tradeAdBtn), "First Aid detail shows Trade Ad toggle button")
  check(w.tradeAdBtn.label:GetText() == "In Trade Ad", "Selected Ad recipe shows 'In Trade Ad'")
  FakeGame.click(c, w.tradeAdBtn)
  check(TA.isInTradeAd("First Aid", "Heavy Mageweave Bandage") == false, "Clicking In Trade Ad removes Heavy Mageweave Bandage")
  check(#w.visibleRecipes == 1, "First Aid Trade Ad list drops to 1 after toggle off")

  -- Live sync from direct TA.toggleRecipe call
  TA.toggleRecipe("First Aid", "Heavy Runecloth Bandage", false)
  check(#w.visibleRecipes == 2, "Direct TA.toggleRecipe adds Heavy Runecloth Bandage live in open FirstAidUI")
  check(tostring(w.filterBtns.tradead.label:GetText()):find("2", 1, true) ~= nil, "First Aid Trade Ad pill updates live to 2")

  c.closeTradeSkill()
  run(0.05)
  check(#FakeGame.tainted(c) == 0, "zero taint in FirstAidUI Trade Ad tests")
  check(#c.blocked == 0, "zero blocked actions in FirstAidUI Trade Ad tests")
  check(#(c.env.UISpecialFrames or {}) == 0, "zero UISpecialFrames in FirstAidUI Trade Ad tests")
  check(#c.errors == 0, "zero errors in FirstAidUI Trade Ad tests: " .. table.concat(c.errors, "; "))
end
