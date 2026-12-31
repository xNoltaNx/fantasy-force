-- FantasyForce Profession Panels Performance & Frame-Stall Benchmark + Regression Suite (run by kos.test.ts):
-- Simulates a realistic live 250-recipe profession (Alchemy TradeSkill, Enchanting Craft, plus Cooking 60 recipes,
-- First Aid 20 recipes, Professions Overview, and MatTrack) with 80+ bag items & 15 equipped slots.
-- Measures API calls, UI layout/paint mutations, Blizzard frame walks, idle OnUpdate hooks, and Lua ms across:
--   1. Steady-state TRADE_SKILL_UPDATE / CRAFT_UPDATE storms while open
--   2. GET_ITEM_INFO_RECEIVED burst (unrelated world items + pending reagent items)
--   3. BAG_UPDATE_DELAYED burst (no-op trash loot + real reagent count changes)
--   4. 20 rapid scroll-wheel / scrollbar ticks down & up
--   5. Enchanting target-item resolution across 15 recipe selections (80+ bag items + 15 worn slots)
--   6. Search typing & filter pill toggling & hovering
--   7. Idle OnUpdate hygiene (ProfStudio, CookingUI, FirstAidUI, ProfThemes, BtnSkin, MatTrack.place())
--   8. Initial 250-recipe scan cost & ProfThemes Overview SPELLS_CHANGED storms

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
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

local failures = {}
local function check(cond, msg)
  if not cond then
    failures[#failures + 1] = msg
  end
end

-- --------------------------------------------------------- Realistic 250-recipe dataset --
local ITEMS = {
  -- Core Alchemy / Enchanting / Cooking / First Aid mats
  [13468] = { name = "Black Lotus", quality = 2, icon = "Interface\\Icons\\INV_Misc_Herb_BlackLotus", ilvl = 60, stack = 20 },
  [13463] = { name = "Dreamfoil", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_Dreamfoil", ilvl = 55, stack = 20 },
  [13465] = { name = "Mountain Silversage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_MountainSilverSage", ilvl = 55, stack = 20 },
  [13466] = { name = "Plaguebloom", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_Plaguebloom", ilvl = 55, stack = 20 },
  [8846]  = { name = "Gromsblood", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_16", ilvl = 50, stack = 20 },
  [8839]  = { name = "Blindweed", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_14", ilvl = 45, stack = 20 },
  [8838]  = { name = "Sungrass", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_18", ilvl = 45, stack = 20 },
  [8836]  = { name = "Arthas' Tears", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_13", ilvl = 45, stack = 20 },
  [8845]  = { name = "Ghost Mushroom", quality = 1, icon = "Interface\\Icons\\INV_Mushroom_08", ilvl = 50, stack = 20 },
  [13464] = { name = "Golden Sansam", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_SansamRoot", ilvl = 52, stack = 20 },
  [13467] = { name = "Icecap", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_IceCap", ilvl = 56, stack = 20 },
  [8925]  = { name = "Crystal Vial", quality = 1, icon = "Interface\\Icons\\INV_Drink_06", ilvl = 35, stack = 20 },
  [18256] = { name = "Imbued Vial", quality = 1, icon = "Interface\\Icons\\INV_Alchemy_ImbuedVial", ilvl = 55, stack = 20 },
  -- Enchanting mats
  [14344] = { name = "Large Brilliant Shard", quality = 3, icon = "Interface\\Icons\\INV_Enchant_ShardBrilliantLarge", ilvl = 60, stack = 20 },
  [16203] = { name = "Greater Eternal Essence", quality = 2, icon = "Interface\\Icons\\INV_Enchant_EssenceEternalLarge", ilvl = 58, stack = 20 },
  [16204] = { name = "Illusion Dust", quality = 1, icon = "Interface\\Icons\\INV_Enchant_DustIllusion", ilvl = 55, stack = 20 },
  [11176] = { name = "Dream Dust", quality = 1, icon = "Interface\\Icons\\INV_Enchant_DustDream", ilvl = 45, stack = 20 },
  [11137] = { name = "Vision Dust", quality = 1, icon = "Interface\\Icons\\INV_Enchant_DustVision", ilvl = 35, stack = 20 },
  [12811] = { name = "Righteous Orb", quality = 2, icon = "Interface\\Icons\\INV_Misc_Gem_Pearl_03", ilvl = 60, stack = 20 },
  [10940] = { name = "Strange Dust", quality = 1, icon = "Interface\\Icons\\INV_Enchant_DustStrange", ilvl = 15, stack = 20 },
  [11175] = { name = "Greater Nether Essence", quality = 2, icon = "Interface\\Icons\\INV_Enchant_EssenceNetherLarge", ilvl = 45, stack = 20 },
  [11178] = { name = "Large Radiant Shard", quality = 3, icon = "Interface\\Icons\\INV_Enchant_ShardRadientLarge", ilvl = 45, stack = 20 },
  -- Cooking / First Aid mats
  [279962] = { name = "Expert Campfire Kit", quality = 3, icon = "Interface\\Icons\\spell_fire_fire", stack = 20 },
  [13759]  = { name = "Raw Nightfin Snapper", quality = 1, icon = "Interface\\Icons\\inv_misc_fish_13", stack = 20 },
  [159]    = { name = "Refreshing Spring Water", quality = 1, icon = "Interface\\Icons\\inv_drink_06", stack = 20 },
  [3713]   = { name = "Soothing Spices", quality = 1, icon = "Interface\\Icons\\inv_misc_herb_07", stack = 20 },
  [14047]  = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01", stack = 20 },
  [4338]   = { name = "Mageweave Cloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_Mageweave_01", stack = 20 },
  [4306]   = { name = "Silk Cloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_Silk_01", stack = 20 },
  [2592]   = { name = "Wool Cloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_Wool_01", stack = 20 },
  [2589]   = { name = "Linen Cloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_Linen_01", stack = 20 },
  -- Vellums
  [38682] = { name = "Enchanting Vellum", quality = 1, icon = "Interface\\Icons\\INV_Inscription_ArmorScroll01", stack = 20 },
  -- Worn / bag gear for Enchanting target picker
  [19019] = { name = "Thunderfury, Blessed Blade", quality = 5, icon = "Interface\\Icons\\INV_Sword_39", ilvl = 80, classID = 2, subclassID = 7, equip = "INVTYPE_WEAPON", equipLoc = "INVTYPE_WEAPON" },
  [18842] = { name = "Staff of Dominance", quality = 4, icon = "Interface\\Icons\\INV_Staff_13", ilvl = 70, classID = 2, subclassID = 10, equip = "INVTYPE_2HWEAPON", equipLoc = "INVTYPE_2HWEAPON" },
  [16916] = { name = "Netherwind Robes", quality = 4, icon = "Interface\\Icons\\INV_Chest_Cloth_03", ilvl = 76, classID = 4, subclassID = 1, equip = "INVTYPE_ROBE", equipLoc = "INVTYPE_ROBE" },
  [16918] = { name = "Netherwind Bindings", quality = 4, icon = "Interface\\Icons\\INV_Bracer_09", ilvl = 76, classID = 4, subclassID = 1, equip = "INVTYPE_WRIST", equipLoc = "INVTYPE_WRIST" },
  [16912] = { name = "Netherwind Boots", quality = 4, icon = "Interface\\Icons\\INV_Boots_07", ilvl = 76, classID = 4, subclassID = 1, equip = "INVTYPE_FEET", equipLoc = "INVTYPE_FEET" },
  [16913] = { name = "Netherwind Gloves", quality = 4, icon = "Interface\\Icons\\INV_Gauntlets_14", ilvl = 76, classID = 4, subclassID = 1, equip = "INVTYPE_HAND", equipLoc = "INVTYPE_HAND" },
  [17078] = { name = "Sapphiron Drape", quality = 4, icon = "Interface\\Icons\\INV_Misc_Cape_16", ilvl = 74, classID = 4, subclassID = 1, equip = "INVTYPE_CLOAK", equipLoc = "INVTYPE_CLOAK" },
  [17106] = { name = "Malistar's Defender", quality = 4, icon = "Interface\\Icons\\INV_Shield_08", ilvl = 75, classID = 4, subclassID = 6, equip = "INVTYPE_SHIELD", equipLoc = "INVTYPE_SHIELD" },
  [19136] = { name = "Mana Igniting Cord", quality = 4, icon = "Interface\\Icons\\INV_Belt_11", ilvl = 71, classID = 4, subclassID = 1, equip = "INVTYPE_WAIST", equipLoc = "INVTYPE_WAIST" },
  [16914] = { name = "Netherwind Crown", quality = 4, icon = "Interface\\Icons\\INV_Helmet_70", ilvl = 76, classID = 4, subclassID = 1, equip = "INVTYPE_HEAD", equipLoc = "INVTYPE_HEAD" },
  [16917] = { name = "Netherwind Mantle", quality = 4, icon = "Interface\\Icons\\INV_Shoulder_32", ilvl = 76, classID = 4, subclassID = 1, equip = "INVTYPE_SHOULDER", equipLoc = "INVTYPE_SHOULDER" },
  [16915] = { name = "Netherwind Pants", quality = 4, icon = "Interface\\Icons\\INV_Pants_08", ilvl = 76, classID = 4, subclassID = 1, equip = "INVTYPE_LEGS", equipLoc = "INVTYPE_LEGS" },
  [18814] = { name = "Choker of the Fire Lord", quality = 4, icon = "Interface\\Icons\\INV_Jewelry_Amulet_05", ilvl = 78, classID = 4, subclassID = 0, equip = "INVTYPE_NECK", equipLoc = "INVTYPE_NECK" },
  [19147] = { name = "Ring of Spell Power", quality = 4, icon = "Interface\\Icons\\INV_Jewelry_Ring_38", ilvl = 66, classID = 4, subclassID = 0, equip = "INVTYPE_FINGER", equipLoc = "INVTYPE_FINGER" },
  [18820] = { name = "Talisman of Ephemeral Power", quality = 4, icon = "Interface\\Icons\\INV_Misc_StoneTablet_11", ilvl = 66, classID = 4, subclassID = 0, equip = "INVTYPE_TRINKET", equipLoc = "INVTYPE_TRINKET" },
  [19356] = { name = "Staff of the Shadow Flame", quality = 4, icon = "Interface\\Icons\\INV_Staff_06", ilvl = 81, classID = 2, subclassID = 10, equip = "INVTYPE_2HWEAPON", equipLoc = "INVTYPE_2HWEAPON" },
  -- Pending uncached reagent items (simulate client cache misses on open)
  [90001] = { name = "Astral Lotus Extract", quality = 2, icon = "Interface\\Icons\\INV_Potion_41", ilvl = 60, stack = 20, uncached = true },
  [90002] = { name = "Moonwell Dew", quality = 2, icon = "Interface\\Icons\\INV_Potion_76", ilvl = 58, stack = 20, uncached = true },
  [90003] = { name = "Sunfire Catalyst", quality = 2, icon = "Interface\\Icons\\INV_Potion_32", ilvl = 58, stack = 20, uncached = true },
  [90004] = { name = "Arcane Crystal Dust", quality = 2, icon = "Interface\\Icons\\INV_Enchant_DustIllusion", ilvl = 60, stack = 20, uncached = true },
  [90005] = { name = "Primal Essence Oil", quality = 2, icon = "Interface\\Icons\\INV_Potion_20", ilvl = 60, stack = 20, uncached = true },
  -- Trash / unrelated loot item
  [91001] = { name = "Ruined Pelt", quality = 0, icon = "Interface\\Icons\\INV_Misc_Pelt_Wolf_Ruin_01", stack = 20 },
  [91002] = { name = "Cracked Bill", quality = 0, icon = "Interface\\Icons\\INV_Misc_Birdbeck_01", stack = 20 },
}
-- Unrelated world/AH items for GET_ITEM_INFO_RECEIVED storm
for u = 1, 20 do
  ITEMS[95000 + u] = { name = "World Auction Item " .. u, quality = 2, icon = "Interface\\Icons\\INV_Misc_Gear_01", ilvl = 55 }
end
-- Generated Alchemy & Enchanting product items & bag filler items
for i = 1, 250 do
  ITEMS[70000 + i] = { name = "Alchemical Brew #" .. i, quality = (i % 4 == 0) and 2 or 1, icon = "Interface\\Icons\\INV_Potion_41", ilvl = 30 + (i % 35), stack = 20 }
  ITEMS[75000 + i] = { name = "Cooked Dish #" .. i, quality = 1, icon = "Interface\\Icons\\inv_misc_food_64", ilvl = 25 + (i % 35), stack = 20 }
end
for j = 1, 65 do
  ITEMS[80000 + j] = { name = "Bag Trinket & Junk #" .. j, quality = 1, icon = "Interface\\Icons\\INV_Misc_Bag_08", stack = 20 }
end

local ALCH_MATS = { 13468, 13463, 13465, 13466, 8846, 8839, 8838, 8836, 8845, 13464, 13467, 8925, 18256 }
local ENCH_MATS = { 14344, 16203, 16204, 11176, 11137, 12811, 10940, 11175, 11178 }

local function makeBags()
  local bags = { [0] = {}, [1] = {}, [2] = {}, [3] = {}, [4] = {} }
  local function put(b, id, count)
    bags[b][#bags[b] + 1] = { id = id, count = count }
  end
  -- Reagents
  put(0, 13468, 12); put(0, 13463, 40); put(0, 13465, 35); put(0, 13466, 28)
  put(0, 8846, 20);  put(0, 8839, 25);  put(0, 8838, 30);  put(0, 8836, 18)
  put(0, 8845, 16);  put(0, 13464, 24); put(0, 13467, 22); put(0, 8925, 60); put(0, 18256, 30)
  put(0, 90001, 5);  put(0, 90002, 5);  put(0, 90003, 5)
  put(1, 14344, 14); put(1, 16203, 24); put(1, 16204, 60); put(1, 11176, 30)
  put(1, 11137, 25); put(1, 12811, 8);  put(1, 10940, 40); put(1, 11175, 16); put(1, 11178, 12)
  put(1, 90004, 5);  put(1, 90005, 5)
  put(1, 279962, 5); put(1, 13759, 20); put(1, 159, 40);   put(1, 3713, 30)
  put(1, 14047, 40); put(1, 4338, 20);  put(1, 4306, 20);  put(1, 2592, 20); put(1, 2589, 20)
  -- Bag gear + Vellums for Enchanting target scanning
  put(2, 38682, 10)
  put(2, 18842, 1)
  put(2, 19019, 1)
  put(2, 16916, 1)
  put(2, 16918, 1)
  put(2, 17106, 1)
  -- Fill remaining slots across bags 2..4 so total bag items > 80 (realistic full-bag character!)
  local idx = 1
  for b = 2, 4 do
    while #bags[b] < 18 do
      put(b, 80000 + idx, 1 + (idx % 5))
      idx = idx + 1
    end
  end
  return bags
end

local EQUIPPED = {
  [1]  = { 16914, 0 },
  [2]  = { 18814, 0 },
  [3]  = { 16917, 0 },
  [5]  = { 16916, 1891 },
  [6]  = { 19136, 0 },
  [7]  = { 16915, 0 },
  [8]  = { 16912, 0 },
  [9]  = { 16918, 0 },
  [10] = { 16913, 0 },
  [11] = { 19147, 0 },
  [12] = { 19147, 0 },
  [13] = { 18820, 0 },
  [15] = { 17078, 0 },
  [16] = { 19019, 1900 },
  [17] = { 17106, 0 },
}

local function makeAlchemy250()
  local cats = { "Flasks", "Elixirs", "Potions", "Transmutes", "Oils & Utility" }
  local diffs = { "optimal", "medium", "easy", "trivial" }
  local list = {}
  local rIdx = 0
  for cIdx, cat in ipairs(cats) do
    list[#list + 1] = { name = cat, skillType = "header" }
    for n = 1, 50 do
      rIdx = rIdx + 1
      local nRegs = 3 + (rIdx % 3) -- 3..5 reagents per recipe
      local regs = {}
      for j = 1, nRegs do
        local rid
        if rIdx <= 3 and j == 1 then
          rid = 90000 + rIdx -- uncached reagent on first 3 recipes
        else
          rid = ALCH_MATS[((rIdx + j * 3) % #ALCH_MATS) + 1]
        end
        regs[j] = { id = rid, count = 1 + ((rIdx + j) % 3) }
      end
      local prefix = (cIdx == 1 and "Flask of ") or (cIdx == 2 and "Elixir of ") or (cIdx == 3 and "Major Potion ") or (cIdx == 4 and "Transmute: ") or "Alchemical Oil "
      list[#list + 1] = {
        id = 50000 + rIdx,
        name = prefix .. "Formula " .. rIdx,
        item = 70000 + rIdx,
        skillType = diffs[(rIdx % 4) + 1],
        reagents = regs,
        hasStone = (rIdx % 2 == 0),
        hasCooldown = (cIdx == 4),
      }
    end
  end
  return { prof = "Alchemy", skill = 295, max = 300, list = list }
end

local function makeEnchanting250()
  local slots = { "Weapon", "2H Weapon", "Chest", "Bracer", "Boots", "Gloves", "Cloak", "Shield" }
  local diffs = { "optimal", "medium", "easy", "trivial" }
  local list = {}
  for i = 1, 250 do
    local slot = slots[((i - 1) % #slots) + 1]
    local nRegs = 3 + (i % 3) -- 3..5 reagents
    local regs = {}
    for j = 1, nRegs do
      local rid
      if i <= 2 and j == 1 then
        rid = 90003 + i -- uncached reagent (90004, 90005)
      else
        rid = ENCH_MATS[((i + j * 2) % #ENCH_MATS) + 1]
      end
      regs[j] = { id = rid, count = 1 + ((i + j) % 4) }
    end
    list[#list + 1] = {
      id = 60000 + i,
      name = "Enchant " .. slot .. " - Arcane Power " .. i,
      skillType = diffs[(i % 4) + 1],
      reagents = regs,
      hasRod = (i <= 200),
    }
  end
  return { prof = "Enchanting", skill = 300, max = 300, list = list }
end

local function makeCooking60()
  local list = { { name = "Classic Cooking", diff = "header", isExpanded = true } }
  local diffs = { "optimal", "medium", "easy", "trivial" }
  for i = 1, 60 do
    list[#list + 1] = {
      id = 65000 + i,
      name = "Feast Dish #" .. i,
      item = 75000 + i,
      diff = diffs[(i % 4) + 1],
      reagents = {
        { id = 13759, count = 1 + (i % 2) },
        { id = 159, count = 1 },
        { id = 3713, count = 1 },
      },
    }
  end
  return { prof = "Cooking", skill = 290, max = 300, list = list }
end

local function makeFirstAid20()
  local list = { { name = "Bandages", skillType = "header" } }
  local cloths = { 14047, 4338, 4306, 2592, 2589 }
  local diffs = { "optimal", "medium", "easy", "trivial" }
  for i = 1, 20 do
    list[#list + 1] = {
      id = 68000 + i,
      name = "Field Bandage #" .. i,
      item = 70000 + i,
      skillType = diffs[(i % 4) + 1],
      reagents = { { id = cloths[((i - 1) % #cloths) + 1], count = 1 + (i % 2) } },
    }
  end
  return { prof = "First Aid", skill = 295, max = 300, list = list }
end

-- --------------------------------------------------------- Instrumentation & Counters --
local c = FakeGame.newClient({
  name = "Vexa Brewmoor",
  class = "MAGE",
  race = { "Troll", "Troll" },
  level = 60,
  guild = "Fantasy Force",
  sources = SOURCES,
  db = {},
  charDB = {},
  items = ITEMS,
  bags = makeBags(),
  equipped = EQUIPPED,
  profs = {
    { name = "Alchemy", skill = 295, max = 300 },
    { name = "Enchanting", skill = 300, max = 300 },
    { name = "Cooking", skill = 290, max = 300 },
    { name = "First Aid", skill = 295, max = 300 },
    { name = "Fishing", skill = 225, max = 300 },
  },
  now = function() return now end,
  time = function() return now end,
  after = after,
})

-- Add realistic nested children to Blizzard TradeSkillFrame & CraftFrame (simulating WoW's frame tree)
local function addBlizzChildren(root, count)
  if not root then return end
  for i = 1, count do
    local ch = c.mock("Frame", nil, root)
    ch:EnableMouse(true)
    local sub = c.mock("Button", nil, ch)
    sub:EnableMouse(true)
  end
end
addBlizzChildren(c.env.TradeSkillFrame, 25)
addBlizzChildren(c.env.CraftFrame, 25)

-- Provide GetTradeSkillTools / GetCraftSpellFocus / GetTradeSkillCooldown
c.env.GetTradeSkillTools = function(i)
  local ts = c.opts.tradeskill
  local r = ts and ts.list and ts.list[i]
  if r and r.hasStone then return "Philosopher's Stone", 1 end
  return nil
end
c.env.GetCraftSpellFocus = function(i)
  local cr = c.opts.craft
  local r = cr and cr.list and cr.list[i]
  if r and r.hasRod then return "Runed Arcanite Rod", 1 end
  return nil
end
c.env.GetTradeSkillCooldown = function(i)
  local ts = c.opts.tradeskill
  local r = ts and ts.list and ts.list[i]
  if r and r.hasCooldown then return 3600 end
  return nil
end

c.fire("PLAYER_LOGIN")
c.fire("PLAYER_ENTERING_WORLD")
run(25.0) -- let unrelated login-settled timers (CharRegionGear, AutoPots, hello/sync timers) finish before profession benchmarks

local cnt = {}
local insideGame = 0
local function resetCounts()
  cnt = {
    GetItemCount = 0,
    GetItemInfo = 0,
    GetItemInfoInstant = 0,
    GetTradeSkillInfo = 0,
    GetTradeSkillReagentInfo = 0,
    GetTradeSkillTools = 0,
    GetTradeSkillCooldown = 0,
    GetCraftInfo = 0,
    GetCraftReagentInfo = 0,
    GetCraftSpellFocus = 0,
    GetContainerItemInfo = 0,
    GetInventoryItemLink = 0,
    scanEnchant = 0,
    skillLines = 0,
    layoutCalls = 0,
    textCalls = 0,
    paintCalls = 0,
    blizzMouseOff = 0,
    syncOverlays = 0,
    matPlaceLayout = 0,
  }
end
resetCounts()

local function wrapEnv(tbl, key, metric, markGameApi)
  local orig = tbl[key]
  if type(orig) ~= "function" then return end
  tbl[key] = function(...)
    if insideGame == 0 then
      cnt[metric] = (cnt[metric] or 0) + 1
    end
    if markGameApi then
      insideGame = insideGame + 1
      local r1, r2, r3, r4, r5, r6, r7, r8, r9, r10, r11 = orig(...)
      insideGame = insideGame - 1
      return r1, r2, r3, r4, r5, r6, r7, r8, r9, r10, r11
    end
    return orig(...)
  end
end

-- Simulate WoW's real uncached reagent behavior: when ITEMS[id].uncached is true,
-- GetTradeSkillReagentInfo / GetCraftReagentInfo return nil name/icon while itemLink still carries the itemID
local origTSRegInfo = c.env.GetTradeSkillReagentInfo
c.env.GetTradeSkillReagentInfo = function(i, j)
  local ts = c.opts.tradeskill
  local reg = ts and ts.list and ts.list[i] and ts.list[i].reagents and ts.list[i].reagents[j]
  local it = reg and reg.id and ITEMS[reg.id]
  if it and it.uncached then
    return nil, nil, reg.count, 5
  end
  return origTSRegInfo(i, j)
end
local origTSRegLink = c.env.GetTradeSkillReagentItemLink
c.env.GetTradeSkillReagentItemLink = function(i, j)
  local ts = c.opts.tradeskill
  local reg = ts and ts.list and ts.list[i] and ts.list[i].reagents and ts.list[i].reagents[j]
  local it = reg and reg.id and ITEMS[reg.id]
  if it and it.uncached then
    return "|cffffffff|Hitem:" .. tostring(reg.id) .. "::::::::60:::::|h[]|h|r"
  end
  return origTSRegLink(i, j)
end
local origCrRegInfo = c.env.GetCraftReagentInfo
c.env.GetCraftReagentInfo = function(i, j)
  local cr = c.opts.craft
  local reg = cr and cr.list and cr.list[i] and cr.list[i].reagents and cr.list[i].reagents[j]
  local it = reg and reg.id and ITEMS[reg.id]
  if it and it.uncached then
    return nil, nil, reg.count, 5
  end
  return origCrRegInfo(i, j)
end
local origCrRegLink = c.env.GetCraftReagentItemLink
c.env.GetCraftReagentItemLink = function(i, j)
  local cr = c.opts.craft
  local reg = cr and cr.list and cr.list[i] and cr.list[i].reagents and cr.list[i].reagents[j]
  local it = reg and reg.id and ITEMS[reg.id]
  if it and it.uncached then
    return "|cffffffff|Hitem:" .. tostring(reg.id) .. "::::::::60:::::|h[]|h|r"
  end
  return origCrRegLink(i, j)
end

-- Wrap WoW API calls
wrapEnv(c.env, "GetItemCount", "GetItemCount", false)
if c.env.C_Item then
  c.env.C_Item.GetItemCount = c.env.GetItemCount
  wrapEnv(c.env.C_Item, "GetItemInfo", "GetItemInfo", false)
  c.env.GetItemInfo = c.env.C_Item.GetItemInfo
  wrapEnv(c.env.C_Item, "GetItemInfoInstant", "GetItemInfoInstant", false)
  c.env.GetItemInfoInstant = c.env.C_Item.GetItemInfoInstant
end
wrapEnv(c.env, "GetTradeSkillInfo", "GetTradeSkillInfo", true)
wrapEnv(c.env, "GetTradeSkillReagentInfo", "GetTradeSkillReagentInfo", true)
wrapEnv(c.env, "GetTradeSkillTools", "GetTradeSkillTools", true)
wrapEnv(c.env, "GetTradeSkillCooldown", "GetTradeSkillCooldown", true)
wrapEnv(c.env, "GetCraftInfo", "GetCraftInfo", true)
wrapEnv(c.env, "GetCraftReagentInfo", "GetCraftReagentInfo", true)
wrapEnv(c.env, "GetCraftSpellFocus", "GetCraftSpellFocus", true)
if c.env.C_Container then
  wrapEnv(c.env.C_Container, "GetContainerItemInfo", "GetContainerItemInfo", false)
  wrapEnv(c.env.C_Container, "GetContainerItemLink", "GetContainerItemInfo", false)
end
wrapEnv(c.env, "GetInventoryItemLink", "GetInventoryItemLink", false)
wrapEnv(c.env, "GetNumSkillLines", "skillLines", false)
wrapEnv(c.env, "GetProfessions", "skillLines", false)
if c.env.C_SkillInfo then
  wrapEnv(c.env.C_SkillInfo, "GetNumSkillLines", "skillLines", false)
end
if c.ns.char and type(c.ns.char.scanEnchant) == "function" then
  wrapEnv(c.ns.char, "scanEnchant", "scanEnchant", false)
end

-- Track Blizzard EnableMouse calls on TradeSkillFrame & CraftFrame descendants
local function wrapBlizzMouse(f, seen)
  if not f or seen[f] then return end
  seen[f] = true
  local orig = f.EnableMouse
  if type(orig) == "function" then
    rawset(f, "EnableMouse", function(self, ...)
      cnt.blizzMouseOff = cnt.blizzMouseOff + 1
      return orig(self, ...)
    end)
  end
  for _, ch in ipairs(f._children or {}) do wrapBlizzMouse(ch, seen) end
end
wrapBlizzMouse(c.env.TradeSkillFrame, {})
wrapBlizzMouse(c.env.CraftFrame, {})

-- Wrap addon frame layout/text/paint mutations (taint-free: only on addon-owned frames!)
local wrappedFrames = {}
local function wrapAddonFrameTree(f, isMatTrackerRoot)
  if not f or wrappedFrames[f] then return end
  wrappedFrames[f] = true
  local function hookM(name, bucket)
    local orig = f[name]
    if type(orig) == "function" then
      f[name] = function(self, ...)
        cnt[bucket] = cnt[bucket] + 1
        if isMatTrackerRoot and (name == "ClearAllPoints" or name == "SetPoint") then
          cnt.matPlaceLayout = cnt.matPlaceLayout + 1
        end
        return orig(self, ...)
      end
    end
  end
  hookM("ClearAllPoints", "layoutCalls")
  hookM("SetPoint", "layoutCalls")
  hookM("SetWidth", "layoutCalls")
  hookM("SetHeight", "layoutCalls")
  hookM("SetSize", "layoutCalls")
  hookM("SetText", "textCalls")
  hookM("SetTexture", "paintCalls")
  hookM("SetColorTexture", "paintCalls")
  hookM("SetVertexColor", "paintCalls")
  hookM("SetGradient", "paintCalls")
  hookM("SetBackdrop", "paintCalls")
  for _, ch in ipairs(f._children or {}) do wrapAddonFrameTree(ch, false) end
  for _, rg in ipairs(f._regions or {}) do wrapAddonFrameTree(rg, false) end
end

local origSyncOv = c.ns.btnSkin.syncSecureOverlays
c.ns.btnSkin.syncSecureOverlays = function(...)
  cnt.syncOverlays = cnt.syncOverlays + 1
  return origSyncOv(...)
end

local PS = c.ns.profStudio
local COOK = c.ns.cookingUI
local FA = c.ns.firstAidUI
local OV = c.ns.profOverview
local MT = c.ns.matTrack

local function measure(label, fn)
  resetCounts()
  local t0 = os.clock()
  fn()
  local ms = (os.clock() - t0) * 1000
  local snap = {}
  for k, v in pairs(cnt) do snap[k] = v end
  snap.ms = ms
  print(string.format(
    "[PERF] %-32s | ms=%6.1f | TSInfo=%4d | TSReg=%5d | Tools=%4d | CrInfo=%4d | CrReg=%5d | ItemCnt=%5d | ItemInf=%5d | BagSlot=%4d | Equip=%3d | Layout=%5d | Text=%4d | Paint=%5d | Blizz=%4d | Ov=%3d",
    label, ms, snap.GetTradeSkillInfo, snap.GetTradeSkillReagentInfo, snap.GetTradeSkillTools + snap.GetCraftSpellFocus,
    snap.GetCraftInfo, snap.GetCraftReagentInfo, snap.GetItemCount, snap.GetItemInfo,
    snap.GetContainerItemInfo, snap.GetInventoryItemLink, snap.layoutCalls, snap.textCalls, snap.paintCalls, snap.blizzMouseOff, snap.syncOverlays
  ))
  return snap
end

-- ============================================================
-- SCENARIO 1: Alchemy 250 recipes — Initial open + TRADE_SKILL_UPDATE storm
-- ============================================================
local alchData = makeAlchemy250()
local mAlchOpen = measure("1a. Alchemy 250 initial open", function()
  c.openTradeSkill(alchData)
  run(0.5)
end)
local wAlch = PS.windows.alchemy
check(wAlch and wAlch.frame and wAlch.frame:IsShown(), "Alchemy window opened")
check(#(wAlch.allRecipes or {}) == 250, "Alchemy scanned 250 recipes, got " .. tostring(#(wAlch.allRecipes or {})))
-- Open-latency budgets: single shared scan across FantasyForce + RpTradeAd + ProfStudio, lazy tools, low overlay/Blizzard churn!
check(mAlchOpen.GetTradeSkillInfo <= 265, "1a Alchemy initial open must share 1 recipe scan (GetTradeSkillInfo <= 265), got " .. mAlchOpen.GetTradeSkillInfo)
check(mAlchOpen.GetTradeSkillReagentInfo <= 1050, "1a Alchemy initial open must share 1 reagent scan (GetTradeSkillReagentInfo <= 1050), got " .. mAlchOpen.GetTradeSkillReagentInfo)
check(mAlchOpen.GetTradeSkillTools <= 3, "1a Alchemy initial open must lazy-load tools for selected recipe only (<= 3), got " .. mAlchOpen.GetTradeSkillTools)
check(mAlchOpen.syncOverlays <= 4, "1a Alchemy initial open must not thrash syncSecureOverlays (<= 4), got " .. mAlchOpen.syncOverlays)
-- Verify FantasyForceDB.characters[me].recipes["Alchemy"] was ALSO recorded from the shared scan!
local myRec = c.env.FantasyForceDB and c.env.FantasyForceDB.characters and c.env.FantasyForceDB.characters["Vexa Brewmoor"]
check(myRec and type(myRec.recipes) == "table" and type(myRec.recipes.Alchemy) == "table" and #myRec.recipes.Alchemy == 250,
  "1a Alchemy open must still record all 250 recipes in FantasyForceDB, got " .. tostring(myRec and myRec.recipes and myRec.recipes.Alchemy and #myRec.recipes.Alchemy))
wrapAddonFrameTree(wAlch.frame)

-- Close & reopen Alchemy (unchanged recipes -> O(1) reopen reuse, ZERO full rescans!)
c.closeTradeSkill()
run(0.2)
local mAlchReopen = measure("1a2. Alchemy 250 reopen", function()
  c.openTradeSkill(alchData)
  run(0.5)
end)
check(wAlch.frame:IsShown() and #(wAlch.allRecipes or {}) == 250, "1a2 Alchemy reopened cleanly with 250 recipes")
check(mAlchReopen.GetTradeSkillInfo <= 12, "1a2 Alchemy unchanged reopen must reuse live list (GetTradeSkillInfo <= 12), got " .. mAlchReopen.GetTradeSkillInfo)
check(mAlchReopen.GetTradeSkillReagentInfo == 0, "1a2 Alchemy unchanged reopen must do 0 reagent rescans, got " .. mAlchReopen.GetTradeSkillReagentInfo)
check(mAlchReopen.GetTradeSkillTools <= 3, "1a2 Alchemy reopen must lazy-load tools (<= 3), got " .. mAlchReopen.GetTradeSkillTools)
check(mAlchReopen.GetItemInfo == 0, "1a2 Alchemy unchanged reopen must do 0 GetItemInfo calls, got " .. mAlchReopen.GetItemInfo)
check(mAlchReopen.syncOverlays <= 4, "1a2 Alchemy reopen syncSecureOverlays <= 4, got " .. mAlchReopen.syncOverlays)

-- Advance well past the old 0.12s window
run(2.0)

local mAlchStorm = measure("1b. Alchemy 5x TS_UPDATE", function()
  for _ = 1, 5 do
    c.fire("TRADE_SKILL_UPDATE")
    run(0.40)
  end
end)
-- Budgets: steady-state unchanged TRADE_SKILL_UPDATE storm MUST NOT rescan 250 recipes or thrash layout/Blizzard frames
check(mAlchStorm.GetTradeSkillInfo == 0, "1b Alchemy TS_UPDATE storm must do 0 GetTradeSkillInfo rescans, got " .. mAlchStorm.GetTradeSkillInfo)
check(mAlchStorm.GetTradeSkillReagentInfo == 0, "1b Alchemy TS_UPDATE storm must do 0 GetTradeSkillReagentInfo, got " .. mAlchStorm.GetTradeSkillReagentInfo)
check(mAlchStorm.GetItemCount <= 20, "1b Alchemy TS_UPDATE storm GetItemCount <= 20, got " .. mAlchStorm.GetItemCount)
check(mAlchStorm.layoutCalls == 0, "1b Alchemy unchanged TS_UPDATE storm must do 0 layoutCalls, got " .. mAlchStorm.layoutCalls)
check(mAlchStorm.blizzMouseOff == 0, "1b Alchemy already-hidden TS_UPDATE must do 0 blizzMouseOff, got " .. mAlchStorm.blizzMouseOff)

-- ============================================================
-- SCENARIO 2: GET_ITEM_INFO_RECEIVED burst while Alchemy open
-- ============================================================
-- Uncache -> cache 5 pending items + fire 15 unrelated world items
local mItemInfo = measure("2. GET_ITEM_INFO burst (20)", function()
  for u = 1, 15 do
    c.fire("GET_ITEM_INFO_RECEIVED", 95000 + u, true)
  end
  for p = 1, 3 do
    ITEMS[90000 + p].uncached = false
    c.fire("GET_ITEM_INFO_RECEIVED", 90000 + p, true)
  end
  run(0.5)
end)
check(mItemInfo.GetTradeSkillInfo == 0, "2 GET_ITEM_INFO burst must do 0 full rescans (GetTradeSkillInfo), got " .. mItemInfo.GetTradeSkillInfo)
check(mItemInfo.GetTradeSkillReagentInfo == 0, "2 GET_ITEM_INFO burst must do 0 GetTradeSkillReagentInfo, got " .. mItemInfo.GetTradeSkillReagentInfo)
-- Verify the 3 pending reagents were actually patched in-place!
local patched90001 = false
for _, r in ipairs(wAlch.allRecipes) do
  for _, rg in ipairs(r.reagents or {}) do
    if rg.id == 90001 and rg.name == "Astral Lotus Extract" then patched90001 = true end
  end
end
check(patched90001, "2 GET_ITEM_INFO_RECEIVED must patch pending reagent 90001 name in-place to 'Astral Lotus Extract'")

-- ============================================================
-- SCENARIO 3: BAG_UPDATE_DELAYED burst (5 no-op junk + 5 reagent changes)
-- ============================================================
local mBagNoop = measure("3a. Alchemy 5x BAG_UPDATE noop", function()
  for step = 1, 5 do
    -- Loot/move unrelated junk item 91001
    c.opts.bags[4][18] = { id = 91001, count = step }
    c.fire("BAG_UPDATE_DELAYED")
    run(0.20)
  end
end)
check(mBagNoop.GetTradeSkillInfo == 0, "3a BAG_UPDATE noop must do 0 GetTradeSkillInfo, got " .. mBagNoop.GetTradeSkillInfo)
check(mBagNoop.GetItemCount <= 20, "3a BAG_UPDATE noop must use O(bags) snapshot (GetItemCount <= 20), got " .. mBagNoop.GetItemCount)
check(mBagNoop.layoutCalls == 0, "3a BAG_UPDATE noop (reagent counts unchanged) must skip drawWindow (0 layoutCalls), got " .. mBagNoop.layoutCalls)

local mBagReal = measure("3b. Alchemy 5x BAG_UPDATE mats", function()
  for step = 1, 5 do
    c.opts.bags[0][1].count = 12 - step -- Black Lotus changes
    c.fire("BAG_UPDATE_DELAYED")
    run(0.20)
  end
end)
check(mBagReal.GetTradeSkillInfo == 0, "3b BAG_UPDATE real mats must do 0 GetTradeSkillInfo, got " .. mBagReal.GetTradeSkillInfo)
check(mBagReal.GetItemCount <= 20, "3b BAG_UPDATE real mats must use O(bags) snapshot (GetItemCount <= 20), got " .. mBagReal.GetItemCount)
-- Verify Black Lotus reagent count actually updated to 7!
local lotusHave
for _, r in ipairs(wAlch.allRecipes) do
  for _, rg in ipairs(r.reagents or {}) do
    if rg.id == 13468 then lotusHave = rg.have; break end
  end
  if lotusHave ~= nil then break end
end
check(lotusHave == 7, "3b BAG_UPDATE must update Black Lotus have count to 7, got " .. tostring(lotusHave))

-- ============================================================
-- SCENARIO 4: 20 rapid scroll ticks down & up (Alchemy 250 recipes)
-- ============================================================
-- Make sure All filter is active so all 250 recipes scroll
wAlch.filter = "all"
wAlch.userPickedFilter = true
wAlch.listOffset = 0
PS.drawWindow("alchemy")
wrapAddonFrameTree(wAlch.frame) -- wrap any catList headers created

local mAlchScroll = measure("4a. Alchemy 20x scroll ticks", function()
  for _ = 1, 10 do wAlch.catList:Scroll(-1) end
  for _ = 1, 10 do wAlch.catList:Scroll(1) end
end)
check(mAlchScroll.GetTradeSkillCooldown == 0, "4a Scroll must do 0 GetTradeSkillCooldown, got " .. mAlchScroll.GetTradeSkillCooldown)
check(mAlchScroll.GetItemCount == 0, "4a Scroll must do 0 GetItemCount, got " .. mAlchScroll.GetItemCount)
check(mAlchScroll.GetContainerItemInfo == 0, "4a Scroll must do 0 GetContainerItemInfo, got " .. mAlchScroll.GetContainerItemInfo)
check(mAlchScroll.syncOverlays == 0, "4a Scroll must do 0 syncSecureOverlays, got " .. mAlchScroll.syncOverlays)
check(mAlchScroll.layoutCalls <= 400, "4a Scroll layoutCalls must be <= 400 across 20 ticks, got " .. mAlchScroll.layoutCalls)

-- ============================================================
-- SCENARIO 6a: Search typing & Filter toggles (Alchemy 250 recipes)
-- ============================================================
local mSearch = measure("6a. Alchemy search typing (6)", function()
  local seq = { "f", "fl", "fla", "flas", "flask", "" }
  for _, s in ipairs(seq) do
    wAlch.search:Type(s)
    run(0.15)
  end
end)
check(mSearch.GetItemCount == 0, "6a Search typing must do 0 GetItemCount, got " .. mSearch.GetItemCount)
check(mSearch.GetContainerItemInfo == 0, "6a Search typing must do 0 GetContainerItemInfo, got " .. mSearch.GetContainerItemInfo)
check(mSearch.GetTradeSkillCooldown == 0, "6a Search typing must do 0 GetTradeSkillCooldown, got " .. mSearch.GetTradeSkillCooldown)

-- Close Alchemy before Enchanting
c.closeTradeSkill()
run(0.2)

-- ============================================================
-- SCENARIO 1c + 4b + 5: Enchanting 250 recipes (Craft API + Target Picker)
-- ============================================================
local enchData = makeEnchanting250()
local mEnchOpen = measure("1c. Enchanting 250 init open", function()
  c.openCraft(enchData)
  run(0.5)
end)
local wEnch = PS.windows.enchanting
check(wEnch and wEnch.frame and wEnch.frame:IsShown(), "Enchanting window opened")
check(#(wEnch.allRecipes or {}) == 250, "Enchanting scanned 250 recipes, got " .. tostring(#(wEnch.allRecipes or {})))
check(mEnchOpen.GetCraftInfo <= 260, "1c Enchanting initial open must share 1 craft scan (GetCraftInfo <= 260), got " .. mEnchOpen.GetCraftInfo)
check(mEnchOpen.GetCraftReagentInfo <= 1050, "1c Enchanting initial open must share 1 reagent scan (<= 1050), got " .. mEnchOpen.GetCraftReagentInfo)
check(mEnchOpen.GetCraftSpellFocus <= 3, "1c Enchanting initial open must lazy-load spell focus (<= 3), got " .. mEnchOpen.GetCraftSpellFocus)
check(mEnchOpen.scanEnchant <= 2, "1c Enchanting initial open must not GameTooltip-scan all 15 worn slots (scanEnchant <= 2), got " .. mEnchOpen.scanEnchant)
check(mEnchOpen.syncOverlays <= 4, "1c Enchanting initial open syncSecureOverlays <= 4, got " .. mEnchOpen.syncOverlays)
wrapAddonFrameTree(wEnch.frame)

-- Close & reopen Enchanting (O(1) reuse!)
c.closeCraft()
run(0.2)
local mEnchReopen = measure("1c2. Enchanting 250 reopen", function()
  c.openCraft(enchData)
  run(0.5)
end)
check(wEnch.frame:IsShown() and #(wEnch.allRecipes or {}) == 250, "1c2 Enchanting reopened cleanly")
check(mEnchReopen.GetCraftInfo <= 12, "1c2 Enchanting unchanged reopen must reuse live list (GetCraftInfo <= 12), got " .. mEnchReopen.GetCraftInfo)
check(mEnchReopen.GetCraftReagentInfo == 0, "1c2 Enchanting unchanged reopen must do 0 reagent rescans, got " .. mEnchReopen.GetCraftReagentInfo)
check(mEnchReopen.GetCraftSpellFocus <= 3, "1c2 Enchanting reopen spell focus <= 3, got " .. mEnchReopen.GetCraftSpellFocus)
check(mEnchReopen.scanEnchant == 0, "1c2 Enchanting reopen scanEnchant == 0, got " .. mEnchReopen.scanEnchant)
check(mEnchReopen.syncOverlays <= 4, "1c2 Enchanting reopen syncSecureOverlays <= 4, got " .. mEnchReopen.syncOverlays)
run(2.0)

local mEnchStorm = measure("1d. Enchanting 5x CRAFT_UPD", function()
  for _ = 1, 5 do
    c.fire("CRAFT_UPDATE")
    run(0.40)
  end
end)
check(mEnchStorm.GetCraftInfo == 0, "1d Enchanting CRAFT_UPDATE storm must do 0 GetCraftInfo rescans, got " .. mEnchStorm.GetCraftInfo)
check(mEnchStorm.GetCraftReagentInfo == 0, "1d Enchanting CRAFT_UPDATE storm must do 0 GetCraftReagentInfo, got " .. mEnchStorm.GetCraftReagentInfo)
check(mEnchStorm.GetContainerItemInfo == 0, "1d Enchanting CRAFT_UPDATE storm must do 0 GetContainerItemInfo, got " .. mEnchStorm.GetContainerItemInfo)
check(mEnchStorm.layoutCalls == 0, "1d Enchanting unchanged CRAFT_UPDATE storm must do 0 layoutCalls, got " .. mEnchStorm.layoutCalls)
check(mEnchStorm.blizzMouseOff == 0, "1d Enchanting already-hidden CRAFT_UPDATE must do 0 blizzMouseOff, got " .. mEnchStorm.blizzMouseOff)

-- Scroll 20 ticks on Enchanting (must NOT re-scan bags/equipment for target picker!)
wEnch.filter = "all"
wEnch.userPickedFilter = true
wEnch.listOffset = 0
PS.drawWindow("enchanting")
wrapAddonFrameTree(wEnch.frame)

local mEnchScroll = measure("4b. Enchanting 20x scroll", function()
  for _ = 1, 10 do wEnch.catList:Scroll(-1) end
  for _ = 1, 10 do wEnch.catList:Scroll(1) end
end)
check(mEnchScroll.GetContainerItemInfo == 0, "4b Enchanting scroll must do 0 GetContainerItemInfo, got " .. mEnchScroll.GetContainerItemInfo)
check(mEnchScroll.GetInventoryItemLink == 0, "4b Enchanting scroll must do 0 GetInventoryItemLink, got " .. mEnchScroll.GetInventoryItemLink)
check(mEnchScroll.syncOverlays == 0, "4b Enchanting scroll must do 0 syncSecureOverlays, got " .. mEnchScroll.syncOverlays)

-- Scenario 5: Select 15 different Enchanting recipes in a row (Weapon, 2H, Chest, Bracer, Boots, Gloves, Cloak, Shield...)
local mEnchSelect = measure("5a. Enchanting 15x select rec", function()
  for i = 1, 15 do
    local rec = wEnch.allRecipes[i]
    wEnch.pickedKey = rec.name
    PS.drawWindow("enchanting")
  end
end)
-- With cached target inventory keyed by (bagRev, equipRev), selecting 15 recipes does 0 extra bag scans (already scanned once on open)!
check(mEnchSelect.GetContainerItemInfo <= 120, "5a Enchanting 15x recipe select must cache bag target scan (GetContainerItemInfo <= 120), got " .. mEnchSelect.GetContainerItemInfo)
check(mEnchSelect.GetInventoryItemLink <= 20, "5a Enchanting 15x recipe select must cache equipped scan (GetInventoryItemLink <= 20), got " .. mEnchSelect.GetInventoryItemLink)
-- Verify equipment change invalidates the target cache and picks up the new equipped weapon!
c.opts.equipped[16] = { 19356, 0 } -- swap Main Hand to Staff of the Shadow Flame
c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
run(0.2)
-- Pick a 2H Weapon enchant and verify Staff of the Shadow Flame is found as equipped
local ench2h
for _, r in ipairs(wEnch.allRecipes) do
  if r.name:find("2H Weapon", 1, true) then ench2h = r; break end
end
check(ench2h ~= nil, "5b Found 2H Weapon enchant")
wEnch.pickedKey = ench2h.name
PS.drawWindow("enchanting")
local foundShadowFlame = false
for _, t in ipairs(wEnch.eligibleTargets or {}) do
  if t.source == "equipped" and t.itemID == 19356 then foundShadowFlame = true end
end
check(foundShadowFlame, "5b PLAYER_EQUIPMENT_CHANGED must invalidate target cache and detect new equipped Staff of the Shadow Flame")

c.closeCraft()
run(0.2)

-- ============================================================
-- SCENARIO 1e + 4c: Cooking 60 recipes — TS_UPDATE storm & 20x scroll (bestCampfire cache!)
-- ============================================================
local cookData = makeCooking60()
local mCookOpen = measure("1e0. Cooking 60 initial open", function()
  c.openTradeSkill(cookData)
  run(0.5)
end)
local wCook = COOK.window
check(wCook and wCook.frame and wCook.frame:IsShown(), "Cooking window opened")
check(#(wCook.allRecipes or {}) == 60, "Cooking scanned 60 recipes")
check(mCookOpen.GetTradeSkillInfo <= 70, "1e0 Cooking initial open must share 1 recipe scan (<= 70), got " .. mCookOpen.GetTradeSkillInfo)
check(mCookOpen.GetTradeSkillTools <= 3, "1e0 Cooking initial open must lazy-load tools (<= 3), got " .. mCookOpen.GetTradeSkillTools)
check(mCookOpen.syncOverlays <= 4, "1e0 Cooking initial open syncSecureOverlays <= 4, got " .. mCookOpen.syncOverlays)
wrapAddonFrameTree(wCook.frame)

c.closeTradeSkill()
run(0.2)
local mCookReopen = measure("1e1. Cooking 60 reopen", function()
  c.openTradeSkill(cookData)
  run(0.5)
end)
check(wCook.frame:IsShown() and #(wCook.allRecipes or {}) == 60, "1e1 Cooking reopened cleanly")
check(mCookReopen.GetTradeSkillInfo <= 12, "1e1 Cooking unchanged reopen must reuse live list (<= 12), got " .. mCookReopen.GetTradeSkillInfo)
check(mCookReopen.GetTradeSkillReagentInfo == 0, "1e1 Cooking unchanged reopen must do 0 reagent rescans, got " .. mCookReopen.GetTradeSkillReagentInfo)
check(mCookReopen.GetTradeSkillTools <= 3, "1e1 Cooking reopen lazy tools <= 3, got " .. mCookReopen.GetTradeSkillTools)
run(2.0)

local mCookStorm = measure("1e. Cooking 5x TS_UPDATE", function()
  for _ = 1, 5 do
    c.fire("TRADE_SKILL_UPDATE")
    run(0.40)
  end
end)
check(mCookStorm.GetTradeSkillInfo == 0, "1e Cooking TS_UPDATE storm must do 0 GetTradeSkillInfo, got " .. mCookStorm.GetTradeSkillInfo)
check(mCookStorm.GetContainerItemInfo == 0, "1e Cooking unchanged TS_UPDATE must do 0 bestCampfire bag scans, got " .. mCookStorm.GetContainerItemInfo)
check(mCookStorm.layoutCalls == 0, "1e Cooking unchanged TS_UPDATE must do 0 layoutCalls, got " .. mCookStorm.layoutCalls)

wCook.filter = "all"
wCook.filterPickedByUser = true
wCook.listOffset = 0
COOK.drawWindow({ noRescan = true })
wrapAddonFrameTree(wCook.frame)

local mCookScroll = measure("4c. Cooking 20x scroll", function()
  for _ = 1, 10 do wCook.catList:Scroll(-1) end
  for _ = 1, 10 do wCook.catList:Scroll(1) end
end)
check(mCookScroll.GetContainerItemInfo == 0, "4c Cooking scroll must do 0 GetContainerItemInfo (bestCampfire cached!), got " .. mCookScroll.GetContainerItemInfo)
check(mCookScroll.syncOverlays == 0, "4c Cooking scroll must do 0 syncSecureOverlays, got " .. mCookScroll.syncOverlays)

c.closeTradeSkill()
run(0.2)

-- ============================================================
-- SCENARIO 1f: First Aid 20 recipes — TS_UPDATE storm & 20x scroll
-- ============================================================
local faData = makeFirstAid20()
local mFAOpen = measure("1f0. FirstAid 20 initial open", function()
  c.openTradeSkill(faData)
  run(0.5)
end)
local wFA = FA.window
check(wFA and wFA.frame and wFA.frame:IsShown(), "FirstAid window opened")
check(#(wFA.allRecipes or {}) == 20, "FirstAid scanned 20 recipes")
check(mFAOpen.GetTradeSkillInfo <= 28, "1f0 FirstAid initial open must share 1 recipe scan (<= 28), got " .. mFAOpen.GetTradeSkillInfo)
check(mFAOpen.GetTradeSkillTools <= 3, "1f0 FirstAid initial open must lazy-load tools (<= 3), got " .. mFAOpen.GetTradeSkillTools)
check(mFAOpen.syncOverlays <= 4, "1f0 FirstAid initial open syncSecureOverlays <= 4, got " .. mFAOpen.syncOverlays)
wrapAddonFrameTree(wFA.frame)

c.closeTradeSkill()
run(0.2)
local mFAReopen = measure("1f1. FirstAid 20 reopen", function()
  c.openTradeSkill(faData)
  run(0.5)
end)
check(wFA.frame:IsShown() and #(wFA.allRecipes or {}) == 20, "1f1 FirstAid reopened cleanly")
check(mFAReopen.GetTradeSkillInfo <= 12, "1f1 FirstAid unchanged reopen must reuse live list (<= 12), got " .. mFAReopen.GetTradeSkillInfo)
check(mFAReopen.GetTradeSkillReagentInfo == 0, "1f1 FirstAid unchanged reopen must do 0 reagent rescans, got " .. mFAReopen.GetTradeSkillReagentInfo)
check(mFAReopen.GetTradeSkillTools <= 3, "1f1 FirstAid reopen lazy tools <= 3, got " .. mFAReopen.GetTradeSkillTools)
run(2.0)

local mFAStorm = measure("1f. FirstAid 5x TS_UPDATE", function()
  for _ = 1, 5 do
    c.fire("TRADE_SKILL_UPDATE")
    run(0.40)
  end
end)
check(mFAStorm.GetTradeSkillInfo == 0, "1f FirstAid TS_UPDATE storm must do 0 GetTradeSkillInfo, got " .. mFAStorm.GetTradeSkillInfo)
check(mFAStorm.layoutCalls == 0, "1f FirstAid unchanged TS_UPDATE must do 0 layoutCalls, got " .. mFAStorm.layoutCalls)

c.closeTradeSkill()
run(0.2)

-- ============================================================
-- SCENARIO 7a: ProfThemes Overview panel — open + SPELLS_CHANGED burst
-- ============================================================
local mOvOpen = measure("7a0. Overview initial open", function()
  OV.open()
  run(0.2)
end)
check(OV.isOpen(), "Overview panel opened")
check(mOvOpen.skillLines <= 6, "7a0 Overview open must snapshot skill lines once (<= 6), got " .. mOvOpen.skillLines)
check(mOvOpen.syncOverlays <= 4, "7a0 Overview initial open syncSecureOverlays <= 4, got " .. mOvOpen.syncOverlays)
wrapAddonFrameTree(OV.window.frame)

OV.close()
run(0.1)
local mOvReopen = measure("7a1. Overview reopen", function()
  OV.open()
  run(0.2)
end)
check(OV.isOpen(), "Overview panel reopened")
check(mOvReopen.layoutCalls <= 6, "7a1 Overview unchanged reopen must skip full card relayout (<= 6), got " .. mOvReopen.layoutCalls)
check(mOvReopen.syncOverlays <= 4, "7a1 Overview reopen syncSecureOverlays <= 4, got " .. mOvReopen.syncOverlays)

local mOvStorm = measure("7a. Overview 5x SPELLS_CHANGED", function()
  for _ = 1, 5 do
    c.fire("SPELLS_CHANGED")
    run(0.10)
  end
end)
check(mOvStorm.layoutCalls <= 20, "7a Overview unchanged SPELLS_CHANGED must avoid layout thrash (<= 20), got " .. mOvStorm.layoutCalls)

OV.close()
run(0.2)

-- ============================================================
-- SCENARIO 7b: MatTrack idle OnUpdate (20x 0.5s ticks) & no-op BAG_UPDATE_DELAYED
-- ============================================================
-- Track a recipe with 3 reagents
local okTrack = c.ns.ff.trackMats("Flask of Supreme Power", {
  name = "Flask of Supreme Power",
  prof = "Alchemy",
  qty = 2,
  selfCraft = true,
  reagents = {
    { item = 13468, count = 1, name = "Black Lotus" },
    { item = 13463, count = 4, name = "Dreamfoil" },
    { item = 13465, count = 2, name = "Mountain Silversage" },
  },
})
check(okTrack == true, "7b MatTrack tracked Flask of Supreme Power")
check(MT.frame and MT.frame:IsShown(), "7b MatTrack frame shown")
wrapAddonFrameTree(MT.frame, true)

local mMatIdle = measure("7b. MatTrack 20x 0.5s idle", function()
  for _ = 1, 20 do
    FakeGame.update(c, 0.55)
  end
end)
check(mMatIdle.matPlaceLayout == 0, "7b MatTrack idle OnUpdate must do 0 ClearAllPoints/SetPoint when ObjectiveTracker hasn't moved, got " .. mMatIdle.matPlaceLayout)

-- Move ObjectiveTrackerFrame and verify MatTrack DOES reposition once!
if c.env.ObjectiveTrackerFrame then
  c.env.ObjectiveTrackerFrame:ClearAllPoints()
  c.env.ObjectiveTrackerFrame:SetPoint("TOPRIGHT", c.env.UIParent, "TOPRIGHT", -40, -180)
  resetCounts()
  FakeGame.update(c, 0.55)
  check(cnt.matPlaceLayout >= 2, "7b MatTrack must reposition when ObjectiveTrackerFrame moves, got " .. cnt.matPlaceLayout)
end

-- Fire 5 no-op BAG_UPDATE_DELAYED events on MatTrack
local mMatBagNoop = measure("7c. MatTrack 5x BAG_UPD noop", function()
  for step = 1, 5 do
    c.opts.bags[4][18] = { id = 91002, count = step }
    c.fire("BAG_UPDATE_DELAYED")
    run(0.10)
  end
end)
check(mMatBagNoop.layoutCalls == 0, "7c MatTrack unchanged BAG_UPDATE_DELAYED must skip redraw (0 layoutCalls), got " .. mMatBagNoop.layoutCalls)
check(mMatBagNoop.textCalls == 0, "7c MatTrack unchanged BAG_UPDATE_DELAYED must do 0 SetText calls, got " .. mMatBagNoop.textCalls)

-- ============================================================
-- SCENARIO 7d: Zero idle OnUpdate handlers on open profession panels
-- ============================================================
c.openTradeSkill(alchData)
run(1.0)
local PROF_FILES = {
  ["ProfStudio.lua"] = true, ["CookingUI.lua"] = true, ["FirstAidUI.lua"] = true,
  ["ProfThemes.lua"] = true, ["BtnSkin.lua"] = true,
}
local activeUpdaters = {}
for f, fn in pairs(c.updaters) do
  if f._scripts.OnUpdate == fn and f:IsVisible() and f ~= MT.frame then
    local info = debug and debug.getinfo and debug.getinfo(fn, "Sl") or {}
    local src = tostring(info.short_src or "")
    local isProf = false
    for name in pairs(PROF_FILES) do
      if src:find(name, 1, true) then isProf = true; break end
    end
    if isProf then
      activeUpdaters[#activeUpdaters + 1] = tostring(f._name or f._id) .. "(" .. src .. ":" .. tostring(info.linedefined or "?") .. ")"
    end
  end
end
check(#activeUpdaters == 0, "7d Zero active idle OnUpdate handlers on profession modules while Alchemy panel open, got: " .. table.concat(activeUpdaters, ", "))

-- Check zero taint across the entire benchmark!
check(#c.taint == 0, "Zero Blizzard taint, got: " .. table.concat(c.taint, "; "))

-- ============================================================
-- SCENARIO 8: Modern 12.0 C_TradeSkillUI (WoW Forever 1.60.1) Open Burst + Reopen + K-Key
-- ============================================================
do
  local mNow = 1794000000
  local mTimers = {}
  local function mAfter(sec, fn) mTimers[#mTimers + 1] = { at = mNow + sec, fn = fn } end
  local function mRun(sec)
    local stop = mNow + sec
    while true do
      local pick
      for i, t in ipairs(mTimers) do
        if t.at <= stop and (not pick or t.at < mTimers[pick].at) then pick = i end
      end
      if not pick then break end
      local t = table.remove(mTimers, pick)
      if t.at > mNow then mNow = t.at end
      t.fn()
    end
    mNow = stop
  end

  -- 250 learned + 50 unlearned recipes; first 5 learned recipes have uncached output items (GetItemInfo -> nil)
  local mItems = {}
  for k, v in pairs(ITEMS) do mItems[k] = v end
  for i = 1, 5 do
    mItems[71000 + i] = { name = "Uncached Forever Brew #" .. i, quality = 2, icon = "Interface\\Icons\\INV_Potion_41", ilvl = 60, uncached = true }
  end
  local mAlch = makeAlchemy250()
  local mList = {}
  local learnedMap = {}
  local idxLearned = 0
  for _, entry in ipairs(mAlch.list) do
    if entry.skillType ~= "header" then
      idxLearned = idxLearned + 1
      local copy = {}
      for k, v in pairs(entry) do copy[k] = v end
      if idxLearned <= 5 then copy.item = 71000 + idxLearned end
      mList[#mList + 1] = copy
      learnedMap[copy.id] = true
    end
  end
  for u = 1, 50 do
    local uid = 59000 + u
    mList[#mList + 1] = {
      id = uid,
      name = "Unlearned Recipe #" .. u,
      item = 70000 + u,
      skillType = "optimal",
      reagents = { { id = 13468, count = 1 } },
    }
    learnedMap[uid] = false
  end
  local mData = { prof = "Alchemy", skill = 295, max = 300, list = mList }

  local mc = FakeGame.newClient({
    name = "Vexa Brewmoor",
    class = "MAGE",
    race = { "Troll", "Troll" },
    level = 60,
    guild = "Fantasy Force",
    sources = SOURCES,
    db = {},
    charDB = {},
    items = mItems,
    bags = makeBags(),
    equipped = EQUIPPED,
    modernTradeSkill = true,
    profs = {
      { name = "Alchemy", skill = 295, max = 300 },
      { name = "Enchanting", skill = 300, max = 300 },
      { name = "Cooking", skill = 290, max = 300 },
      { name = "First Aid", skill = 295, max = 300 },
    },
    now = function() return mNow end,
    time = function() return mNow end,
    after = mAfter,
  })
  -- Populate realistic nested Blizzard ProfessionsFrame children (40 containers x 2 = 80 frames)
  addBlizzChildren(mc.env.ProfessionsFrame, 40)

  -- Uncached item mock on C_Item.GetItemInfo + C_TooltipInfo spy
  local mcCnt = {
    getAllIds = 0, getInfo = 0, getSchem = 0, getReqs = 0, tooltipInfo = 0,
    blizzMouse = 0, syncOv = 0, getItemInfo = 0,
  }
  local function resetMc()
    for k in pairs(mcCnt) do mcCnt[k] = 0 end
  end

  local origGetInfo = mc.env.C_TradeSkillUI.GetRecipeInfo
  mc.env.C_TradeSkillUI.GetRecipeInfo = function(rid)
    mcCnt.getInfo = mcCnt.getInfo + 1
    local info = origGetInfo(rid)
    if type(info) == "table" and learnedMap[rid] == false then
      info.learned = false
    end
    return info
  end
  local origGetAll = mc.env.C_TradeSkillUI.GetAllRecipeIDs
  mc.env.C_TradeSkillUI.GetAllRecipeIDs = function()
    mcCnt.getAllIds = mcCnt.getAllIds + 1
    return origGetAll()
  end
  local origGetSchem = mc.env.C_TradeSkillUI.GetRecipeSchematic
  mc.env.C_TradeSkillUI.GetRecipeSchematic = function(rid, ...)
    mcCnt.getSchem = mcCnt.getSchem + 1
    return origGetSchem(rid, ...)
  end
  mc.env.C_TradeSkillUI.GetRecipeRequirements = function(rid)
    mcCnt.getReqs = mcCnt.getReqs + 1
    return { { name = "Philosopher's Stone", met = true } }
  end
  -- Mirror true WoW Forever 1.60.1 (12.0 Modern C_TradeSkillUI without legacy Classic GetNumTradeSkills)
  mc.env.GetNumTradeSkills = nil
  local origItemInfo = mc.env.C_Item.GetItemInfo
  local function wrappedItemInfo(ref)
    mcCnt.getItemInfo = mcCnt.getItemInfo + 1
    local id = tonumber(ref) or (type(ref) == "string" and tonumber(ref:match("item:(%d+)")))
    if id and mItems[id] and mItems[id].uncached then
      return nil
    end
    local n, lk, q, il, rl, tp, sub, stk, eq, ic, sell, cid, scid, bt = origItemInfo(ref)
    if n and bt == nil then bt = 0 end
    return n, lk, q, il, rl, tp, sub, stk, eq, ic, sell, cid, scid, bt
  end
  mc.env.C_Item.GetItemInfo = wrappedItemInfo
  mc.env.GetItemInfo = wrappedItemInfo
  mc.env.C_TooltipInfo = {
    GetHyperlink = function()
      mcCnt.tooltipInfo = mcCnt.tooltipInfo + 1
      return { lines = { { leftText = "Tooltip" } } }
    end,
    GetItemByID = function()
      mcCnt.tooltipInfo = mcCnt.tooltipInfo + 1
      return { lines = { { leftText = "Tooltip" } } }
    end,
  }
  local function wrapMcBlizz(f, seen)
    if not f or seen[f] then return end
    seen[f] = true
    local orig = f.EnableMouse
    if type(orig) == "function" then
      rawset(f, "EnableMouse", function(self, ...)
        mcCnt.blizzMouse = mcCnt.blizzMouse + 1
        return orig(self, ...)
      end)
    end
    for _, ch in ipairs(f._children or {}) do wrapMcBlizz(ch, seen) end
  end
  wrapMcBlizz(mc.env.ProfessionsFrame, {})
  local origMcOv = mc.ns.btnSkin.syncSecureOverlays
  mc.ns.btnSkin.syncSecureOverlays = function(...)
    mcCnt.syncOv = mcCnt.syncOv + 1
    return origMcOv(...)
  end

  mc.fire("PLAYER_LOGIN")
  mc.fire("PLAYER_ENTERING_WORLD")
  mRun(25.0)

  -- 8a. Modern 12.0 realistic open burst: ProfessionsFrame:Show + SHOW + DATA_SOURCE_CHANGED + LIST_UPDATE + UPDATE
  resetMc()
  local t0 = os.clock()
  mc.opts.tradeskill = mData
  mc.tradeSkillOpen = true
  mc.env.ProfessionsFrame:Show()
  mc.fire("TRADE_SKILL_SHOW")
  mc.fire("TRADE_SKILL_DATA_SOURCE_CHANGED")
  mc.fire("TRADE_SKILL_LIST_UPDATE")
  mc.fire("TRADE_SKILL_UPDATE")
  mRun(0.5)
  local ms8a = (os.clock() - t0) * 1000
  print(string.format(
    "[PERF] %-32s | ms=%6.1f | AllIDs=%3d | RecInfo=%4d | Schem=%4d | Reqs=%4d | Tip=%3d | ItemInf=%4d | Blizz=%4d | Ov=%3d",
    "8a. Modern 250 open burst", ms8a, mcCnt.getAllIds, mcCnt.getInfo, mcCnt.getSchem, mcCnt.getReqs,
    mcCnt.tooltipInfo, mcCnt.getItemInfo, mcCnt.blizzMouse, mcCnt.syncOv
  ))
  local mw = mc.ns.profStudio.windows.alchemy
  check(mw and mw.frame and mw.frame:IsShown() and #(mw.allRecipes or {}) == 250,
    "8a Modern Alchemy opened with 250 learned recipes, got " .. tostring(mw and mw.allRecipes and #mw.allRecipes))
  check(mcCnt.getInfo <= 320, "8a Modern open burst must do 1 scan (GetRecipeInfo <= 320), got " .. mcCnt.getInfo)
  check(mcCnt.getSchem <= 260, "8a Modern open burst must do 1 schematic pass (GetRecipeSchematic <= 260), got " .. mcCnt.getSchem)
  check(mcCnt.getReqs <= 3, "8a Modern open burst must lazy-load requirements (GetRecipeRequirements <= 3), got " .. mcCnt.getReqs)
  check(mcCnt.tooltipInfo == 0, "8a Modern open burst must do 0 C_TooltipInfo calls on uncached items, got " .. mcCnt.tooltipInfo)
  check(mcCnt.syncOv <= 4, "8a Modern open burst syncSecureOverlays <= 4, got " .. mcCnt.syncOv)

  -- 8b. Modern close & reopen (O(1) reuse!)
  mc.closeTradeSkill()
  mRun(0.2)
  resetMc()
  t0 = os.clock()
  mc.tradeSkillOpen = true
  mc.env.ProfessionsFrame:Show()
  mc.fire("TRADE_SKILL_SHOW")
  mc.fire("TRADE_SKILL_DATA_SOURCE_CHANGED")
  mc.fire("TRADE_SKILL_LIST_UPDATE")
  mc.fire("TRADE_SKILL_UPDATE")
  mRun(0.5)
  local ms8b = (os.clock() - t0) * 1000
  print(string.format(
    "[PERF] %-32s | ms=%6.1f | AllIDs=%3d | RecInfo=%4d | Schem=%4d | Reqs=%4d | Tip=%3d | ItemInf=%4d | Blizz=%4d | Ov=%3d",
    "8b. Modern 250 reopen burst", ms8b, mcCnt.getAllIds, mcCnt.getInfo, mcCnt.getSchem, mcCnt.getReqs,
    mcCnt.tooltipInfo, mcCnt.getItemInfo, mcCnt.blizzMouse, mcCnt.syncOv
  ))
  check(mw.frame:IsShown() and #(mw.allRecipes or {}) == 250, "8b Modern Alchemy reopened with 250 recipes")
  check(mcCnt.getInfo <= 6, "8b Modern unchanged reopen must reuse live list (GetRecipeInfo <= 6), got " .. mcCnt.getInfo)
  check(mcCnt.getSchem == 0, "8b Modern unchanged reopen must do 0 GetRecipeSchematic calls, got " .. mcCnt.getSchem)
  check(mcCnt.getReqs <= 3, "8b Modern reopen GetRecipeRequirements <= 3, got " .. mcCnt.getReqs)
  check(mcCnt.tooltipInfo == 0, "8b Modern reopen C_TooltipInfo == 0, got " .. mcCnt.tooltipInfo)
  check(mcCnt.syncOv <= 4, "8b Modern reopen syncSecureOverlays <= 4, got " .. mcCnt.syncOv)

  check(#mc.taint == 0, "8 Zero Blizzard taint on modern client, got: " .. table.concat(mc.taint, "; "))
end

if #failures > 0 then
  error("PERF BENCHMARK FAILURES (" .. #failures .. "):\n  - " .. table.concat(failures, "\n  - "), 0)
end
print("[PERF] ALL PERFORMANCE BUDGETS & CORRECTNESS ASSERTIONS PASSED!")
