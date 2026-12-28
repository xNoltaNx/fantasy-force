-- FantasyForce Cooking UI ("Hearth & Kettle") tests (run by kos.test.ts):
-- Covers 4 bespoke 32-bit RGBA TGA headers, zero-taint TradeSkillFrame/ProfessionsFrame override for Cooking ONLY
-- (never touching Alchemy/Enchanting/First Aid), Load-On-Demand ADDON_LOADED race, 1-click Blizzard UI fallback +
-- reopen icon, ESC & X close with zero UISpecialFrames and zero taint, smart highest-level recipe ranking (leveling
-- skill-ups vs maxed raid buff food), Ready/Skill-Ups/Buff Food/All filters + search, best-first Campfire Kit secure
-- bar with combat safety, Classic DoTradeSkill + 12.0 C_TradeSkillUI.CraftRecipe crafting, /ffcook standalone mode,
-- and pure-Lua OnUpdate cooking/crafted/campfire animations with 0 idle CPU.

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

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

local function shown(f) return f and f._shown and true or false end

local ITEMS = {
  -- Campfire kits (WoW Forever) & Classic Basic Campfire reagents
  [279960] = { name = "Basic Campfire Kit", quality = 1, icon = "Interface\\Icons\\spell_fire_fire", stack = 20 },
  [279961] = { name = "Journeyman Campfire Kit", quality = 2, icon = "Interface\\Icons\\spell_fire_fire", stack = 20 },
  [279962] = { name = "Expert Campfire Kit", quality = 3, icon = "Interface\\Icons\\spell_fire_fire", stack = 20 },
  [4470]   = { name = "Flint and Tinder", quality = 1, icon = "Interface\\Icons\\inv_stone_11", stack = 1 },
  [4471]   = { name = "Simple Wood", quality = 1, icon = "Interface\\Icons\\inv_tradeskillitem_01", stack = 20 },
  -- Cooked dishes
  [13931] = { name = "Nightfin Soup", quality = 1, ilvl = 45, level = 35, icon = "Interface\\Icons\\inv_drink_17", stack = 20 },
  [18254] = { name = "Runn Tum Tuber Surprise", quality = 1, ilvl = 55, level = 45, icon = "Interface\\Icons\\inv_misc_food_64", stack = 20 },
  [20452] = { name = "Smoked Desert Dumplings", quality = 1, ilvl = 60, level = 45, icon = "Interface\\Icons\\inv_misc_food_64", stack = 20 },
  [13928] = { name = "Grilled Squid", quality = 1, ilvl = 45, level = 35, icon = "Interface\\Icons\\inv_misc_fish_13", stack = 20 },
  [18045] = { name = "Tender Wolf Steak", quality = 1, ilvl = 50, level = 40, icon = "Interface\\Icons\\inv_misc_food_15", stack = 20 },
  [2680]  = { name = "Spiced Wolf Meat", quality = 1, ilvl = 5, level = 1, icon = "Interface\\Icons\\inv_misc_food_15", stack = 20 },
  [21217] = { name = "Sagefish Delight", quality = 1, ilvl = 40, level = 30, icon = "Interface\\Icons\\inv_misc_fish_13", stack = 20 },
  -- Reagents
  [13759] = { name = "Raw Nightfin Snapper", quality = 1, icon = "Interface\\Icons\\inv_misc_fish_13", stack = 20 },
  [159]   = { name = "Refreshing Spring Water", quality = 1, icon = "Interface\\Icons\\inv_drink_06", stack = 20 },
  [18255] = { name = "Runn Tum Tuber", quality = 1, icon = "Interface\\Icons\\inv_misc_food_wheat_02", stack = 20 },
  [3713]  = { name = "Soothing Spices", quality = 1, icon = "Interface\\Icons\\inv_misc_herb_07", stack = 20 },
  [20424] = { name = "Sandworm Meat", quality = 1, icon = "Interface\\Icons\\inv_misc_food_15", stack = 20 },
  [13755] = { name = "Winter Squid", quality = 1, icon = "Interface\\Icons\\inv_misc_fish_13", stack = 20 },
  [12208] = { name = "Tender Wolf Meat", quality = 1, icon = "Interface\\Icons\\inv_misc_food_15", stack = 20 },
  [2672]  = { name = "Stringy Wolf Meat", quality = 1, icon = "Interface\\Icons\\inv_misc_food_15", stack = 20 },
  [2678]  = { name = "Mild Spices", quality = 1, icon = "Interface\\Icons\\inv_misc_herb_11", stack = 20 },
  [21153] = { name = "Raw Greater Sagefish", quality = 1, icon = "Interface\\Icons\\inv_misc_fish_13", stack = 20 },
}

local COOKING_RECIPES = {
  { name = "Classic Cooking", diff = "header", isExpanded = true },
  {
    id = 2538, name = "Spiced Wolf Meat", item = 2680, diff = "trivial",
    desc = "Restores 61 health over 18 sec.",
    reagents = { { id = 2672, count = 1 }, { id = 2678, count = 1 } },
  },
  {
    id = 18244, name = "Nightfin Soup", item = 13931, diff = "medium",
    desc = "Restores 874 health over 27 sec and restores 8 mana per 5 sec for 10 min.",
    reagents = { { id = 13759, count = 1 }, { id = 159, count = 1 } },
  },
  {
    id = 22761, name = "Runn Tum Tuber Surprise", item = 18254, diff = "optimal",
    desc = "Restores 1933 health over 27 sec and increases Intellect by 10 for 10 min.",
    reagents = { { id = 18255, count = 1 }, { id = 3713, count = 1 } },
  },
  {
    id = 24801, name = "Smoked Desert Dumplings", item = 20452, diff = "optimal",
    desc = "Restores 2148 health over 30 sec and increases Strength by 20 for 15 min.",
    reagents = { { id = 20424, count = 1 }, { id = 3713, count = 1 } },
  },
  {
    id = 18240, name = "Grilled Squid", item = 13928, diff = "easy",
    desc = "Restores 874 health over 27 sec and increases Agility by 10 for 10 min.",
    reagents = { { id = 13755, count = 1 }, { id = 3713, count = 1 } },
  },
  {
    id = 22480, name = "Tender Wolf Steak", item = 18045, diff = "medium",
    desc = "Restores 1392 health over 30 sec and increases Stamina and Spirit by 12 for 15 min.",
    reagents = { { id = 12208, count = 1 }, { id = 3713, count = 1 } },
  },
  {
    id = 25954, name = "Sagefish Delight", item = 21217, diff = "easy",
    desc = "Restores 874 health and 1740 mana over 27 sec, plus 6 mana per 5 sec for 15 min.",
    reagents = { { id = 21153, count = 1 }, { id = 3713, count = 1 } },
  },
}

local DEFAULT_BAGS = {
  [0] = {
    { id = 279960, count = 5 }, -- Basic Campfire Kit
    { id = 279962, count = 3 }, -- Expert Campfire Kit (should win!)
    { id = 279961, count = 2 }, -- Journeyman Campfire Kit
    { id = 13759, count = 6 },  -- Raw Nightfin Snapper
    { id = 159,   count = 10 }, -- Refreshing Spring Water
    { id = 18255, count = 4 },  -- Runn Tum Tuber
    { id = 3713,  count = 12 }, -- Soothing Spices
    { id = 2672,  count = 8 },  -- Stringy Wolf Meat
    { id = 2678,  count = 8 },  -- Mild Spices
    { id = 12208, count = 2 },  -- Tender Wolf Meat
    -- Note: Sandworm Meat (20424), Winter Squid (13755), Raw Greater Sagefish (21153) missing -> 0 available!
  },
}

local function mkClient(extra)
  local errors = {}
  local opts = {
    name = "Vexa Brewmoor", class = "MAGE", rankIndex = 1,
    sources = SOURCES, db = {}, charDB = {}, items = ITEMS,
    time = function() return now end, now = function() return now end, after = after,
    bags = DEFAULT_BAGS,
    bagSizes = { [0] = 20, [1] = 16, [2] = 0, [3] = 0, [4] = 0 },
    pcall = function(fn, ...)
      local r = table.pack(pcall(fn, ...))
      if not r[1] then errors[#errors + 1] = tostring(r[2]) end
      return table.unpack(r, 1, r.n)
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.errors = errors
  c.fire("PLAYER_LOGIN")
  run(1)
  return c
end

-- ============================================================================
-- 1. Bespoke TGA header validation (all 6 files)
-- ============================================================================
do
  local expected = {
    ["CookBg.tga"]     = { w = 1024, h = 512 },
    ["CookSign.tga"]   = { w = 512,  h = 256 },
    ["CookSpoon.tga"]  = { w = 128,  h = 128 },
    ["CookFlame.tga"]  = { w = 128,  h = 128 },
    ["CookCrest.tga"]  = { w = 128,  h = 128 },
    ["CookDangle.tga"] = { w = 256,  h = 256 },
  }
  for fname, dim in pairs(expected) do
    local info = MEDIA_TGA_INFO and MEDIA_TGA_INFO[fname]
    check(info ~= nil, "Missing bespoke TGA in addon/FantasyForce/Media/: " .. fname)
    check(info.imgType == 2, fname .. " must be uncompressed true-color (imgType=2), got " .. tostring(info.imgType))
    check(info.bpp == 32, fname .. " must be 32-bit RGBA (bpp=32), got " .. tostring(info.bpp))
    check(info.width == dim.w and info.height == dim.h,
      fname .. " wrong dimensions: expected " .. dim.w .. "x" .. dim.h .. ", got " .. tostring(info.width) .. "x" .. tostring(info.height))
    check(info.desc == 0x08, fname .. " must be bottom-left origin 8-bit alpha (desc=0x08), got " .. tostring(info.desc))
    check(info.size == 18 + dim.w * dim.h * 4, fname .. " byte size mismatch")
  end
end

-- ============================================================================
-- 2. Zero-taint TradeSkillFrame override: Cooking ONLY!
-- ============================================================================
do
  local c = mkClient()
  local COOK = c.ns.cookingUI
  check(type(COOK) == "table", "ns.cookingUI must exist")
  check(COOK.replacesCooking() == true, "replacesCooking should default to true")

  -- Unrecognized professions (Skinning, Poison) must leave TradeSkillFrame untouched under UIParent;
  -- primary professions (Alchemy, Enchanting, Tailoring) must NEVER open Hearth & Kettle!
  for _, prof in ipairs({ "Skinning", "Poison" }) do
    c.openTradeSkill({ prof = prof, skill = 300, max = 300, list = { { id = 1, name = "Dummy " .. prof, diff = "optimal" } } })
    run(0.1)
    check(not COOK.isOpen(), "Hearth & Kettle must NOT open for " .. prof)
    check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, "TradeSkillFrame must stay under UIParent for " .. prof)
    check(shown(c.env.TradeSkillFrame), "TradeSkillFrame must remain shown for " .. prof)
    c.closeTradeSkill()
  end
  for _, prof in ipairs({ "Alchemy", "Enchanting", "Tailoring" }) do
    c.openTradeSkill({ prof = prof, skill = 300, max = 300, list = { { id = 1, name = "Dummy " .. prof, diff = "optimal" } } })
    run(0.1)
    check(not COOK.isOpen(), "Hearth & Kettle must NOT open for primary profession " .. prof)
    check(not COOK.isHidden(c.env.TradeSkillFrame), "CookingUI must NOT hide TradeSkillFrame for " .. prof)
    c.closeTradeSkill()
  end

  -- Opening Cooking hides TradeSkillFrame onto hiddenHost and opens Hearth & Kettle!
  c.openTradeSkill({ prof = "Cooking", skill = 285, max = 300, list = COOKING_RECIPES })
  run(0.1)
  check(COOK.isOpen(), "Hearth & Kettle must open when Cooking TradeSkill opens")
  check(COOK.isHidden(c.env.TradeSkillFrame), "TradeSkillFrame must be reparented to hiddenHost for Cooking")
  check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent and c.env.TradeSkillFrame:GetAlpha() == 0, "TradeSkillFrame stays on UIParent at alpha 0 while overridden")
  check(shown(c.env.TradeSkillFrame), "TradeSkillFrame:IsShown() stays true so server session stays alive")
  check(#(c.env.UISpecialFrames or {}) == 0, "NEVER touch UISpecialFrames")
  check(#FakeGame.tainted(c) == 0, "Zero taint allowed on Blizzard frames, got: " .. table.concat(FakeGame.tainted(c), ", "))
  check(#c.blocked == 0, "Zero blocked actions allowed")

  -- 1-click Blizzard UI fallback restores TradeSkillFrame without closing session & shows reopen icon
  local w = COOK.window
  check(w and w.blizzardBtn and shown(w.blizzardBtn), "Blizzard UI fallback button must be shown")
  FakeGame.click(c, w.blizzardBtn)
  check(not COOK.isOpen(), "Clicking Blizzard UI must hide Hearth & Kettle")
  check(c.tradeSkillOpen == true, "Blizzard UI fallback must keep server TradeSkill session open")
  check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, "Blizzard UI fallback must restore TradeSkillFrame to UIParent")
  check(COOK.reopenIcon and shown(COOK.reopenIcon), "Reopen icon must appear beside Blizzard TradeSkillFrame")

  -- Clicking reopen icon returns cleanly to Hearth & Kettle
  FakeGame.click(c, COOK.reopenIcon)
  check(COOK.isOpen(), "Clicking reopen icon must reopen Hearth & Kettle")
  check(COOK.isHidden(c.env.TradeSkillFrame), "Reopening must hide TradeSkillFrame again")
  check(not shown(COOK.reopenIcon), "Reopen icon hides once Hearth & Kettle is open")

  -- Live preference toggle off -> restores Blizzard UI; back on -> overrides again
  COOK.setReplacesCooking(false)
  check(COOK.replacesCooking() == false, "setReplacesCooking(false) must persist")
  check(c.env.FantasyForceCharDB.cookingUiReplace == false, "Saved to FantasyForceCharDB.cookingUiReplace")
  check(not COOK.isOpen(), "Turning override off closes Hearth & Kettle")
  check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, "Turning override off restores TradeSkillFrame")

  COOK.setReplacesCooking(true)
  check(COOK.replacesCooking() == true, "setReplacesCooking(true) re-enables override")
  check(COOK.isOpen(), "Turning override on live reopens Hearth & Kettle")
  check(COOK.isHidden(c.env.TradeSkillFrame), "Turning override on live hides TradeSkillFrame")

  -- Close via X button closes session & restores TradeSkillFrame parent
  FakeGame.click(c, w.closeBtn)
  check(not COOK.isOpen(), "Close button hides Hearth & Kettle")
  check(c.tradeSkillOpen == false, "Close button calls CloseTradeSkill()")
  check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, "Close restores TradeSkillFrame parent")

  -- Reopen and close via ESC override binding
  c.openTradeSkill({ prof = "Cooking", skill = 285, max = 300, list = COOKING_RECIPES })
  run(0.1)
  check(COOK.isOpen(), "Reopened Cooking")
  FakeGame.keyDown(c, "ESCAPE")
  check(not COOK.isOpen(), "ESC must close Hearth & Kettle")
  check(c.tradeSkillOpen == false, "ESC must close TradeSkill session")
  check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, "ESC restores TradeSkillFrame parent")
  check(#(c.env.UISpecialFrames or {}) == 0, "UISpecialFrames still empty after ESC")
  check(#FakeGame.tainted(c) == 0, "Still zero taint after full override/fallback/close lifecycle")
  check(#c.errors == 0, "Zero Lua errors: " .. table.concat(c.errors, "; "))
end

-- ============================================================================
-- 3. Load-On-Demand ADDON_LOADED("Blizzard_TradeSkillUI") race
-- ============================================================================
do
  local c = mkClient({ lodTradeSkill = true })
  local COOK = c.ns.cookingUI
  check(c.env.TradeSkillFrame == nil, "TradeSkillFrame starts unloaded in LoD test")
  c.openTradeSkill({ prof = "Cooking", skill = 285, max = 300, list = COOKING_RECIPES })
  run(0.05); check(COOK.isOpen(), "Hearth & Kettle opens even before Blizzard_TradeSkillUI finishes loading")
  c.loadBlizzardTradeSkill("Blizzard_TradeSkillUI")
  c.env.TradeSkillFrame:Show()
  run(0.1)
  check(COOK.isHidden(c.env.TradeSkillFrame), "LoD TradeSkillFrame must be hidden immediately on ADDON_LOADED/OnShow")
  check(#FakeGame.tainted(c) == 0, "Zero taint on LoD TradeSkillFrame")
  check(#c.errors == 0, "Zero errors in LoD test: " .. table.concat(c.errors, "; "))
end

-- ============================================================================
-- 4. Smart highest-level recipe ranking (leveling vs maxed) + filters + search
-- ============================================================================
do
  local c = mkClient()
  local COOK = c.ns.cookingUI
  -- Case A: Leveling (285/300) -> Ready first, then skill-up color (optimal > medium > easy > trivial)
  c.openTradeSkill({ prof = "Cooking", skill = 285, max = 300, list = COOKING_RECIPES })
  run(0.1)
  local w = COOK.window
  check(w.filter == "ready", "Default filter must be 'ready' when craftable recipes exist, got " .. tostring(w.filter))
  local list = w.visibleRecipes
  check(#list == 4, "Should have 4 craftable (Ready) recipes, got " .. tostring(#list))
  -- Optimal craftable: Runn Tum Tuber Surprise (1st)
  check(list[1].name == "Runn Tum Tuber Surprise", "Leveling #1 craftable optimal must be Runn Tum Tuber Surprise, got " .. tostring(list[1].name))
  -- Medium craftable: Nightfin Soup & Tender Wolf Steak before Trivial Spiced Wolf Meat
  check(list[4].name == "Spiced Wolf Meat", "Trivial Spiced Wolf Meat must sort last among Ready recipes, got " .. tostring(list[4].name))

  -- Filter: Skill-Ups (excludes trivial Spiced Wolf Meat)
  FakeGame.click(c, w.pills.skillups)
  check(w.filter == "skillups", "Skill-Ups pill activates skillups filter")
  for _, r in ipairs(w.visibleRecipes) do
    check(r.diff ~= "trivial", "Skill-Ups filter must exclude trivial recipe: " .. tostring(r.name))
  end

  -- Filter: Buff Food (only buff foods, excludes plain Spiced Wolf Meat)
  FakeGame.click(c, w.pills.buffs)
  check(w.filter == "buffs", "Buff Food pill activates buffs filter")
  for _, r in ipairs(w.visibleRecipes) do
    check(r.isBuffFood == true, "Buff Food filter must only show buff food: " .. tostring(r.name))
    check(r.name ~= "Spiced Wolf Meat", "Plain Spiced Wolf Meat must not appear in Buff Food")
  end

  -- Filter: All -> shows all 7 recipes, craftable still ahead of uncraftable
  FakeGame.click(c, w.pills.all)
  check(#w.visibleRecipes == 7, "All filter should show all 7 non-header recipes, got " .. tostring(#w.visibleRecipes))
  check(w.visibleRecipes[1].numAvailable > 0 and w.visibleRecipes[7].numAvailable == 0, "Ready recipes stay above uncraftable in All")

  -- Search filtering
  w.search:SetText("nightfin")
  if w.search._scripts.OnTextChanged then w.search._scripts.OnTextChanged(w.search) end
  check(#w.visibleRecipes == 1 and w.visibleRecipes[1].name == "Nightfin Soup", "Search 'nightfin' must match Nightfin Soup only")
  w.search:SetText("")
  if w.search._scripts.OnTextChanged then w.search._scripts.OnTextChanged(w.search) end

  -- Case B: Maxed (300/300) -> prioritizes highest-tier Buff Food / raid food & highest req/item level!
  c.opts.tradeskill.skill = 300
  c.opts.tradeskill.max = 300
  -- Mark all trivial as happens at 300/300 to test pure maxed ranking!
  local maxedList = {}
  for _, r in ipairs(COOKING_RECIPES) do
    local cp = {}
    for k, v in pairs(r) do cp[k] = v end
    if cp.diff ~= "header" then cp.diff = "trivial" end
    maxedList[#maxedList + 1] = cp
  end
  c.opts.tradeskill.list = maxedList
  c.fire("TRADE_SKILL_UPDATE")
  run(0.05)
  local topReady = w.visibleRecipes[1]
  check(topReady.isBuffFood == true and topReady.numAvailable > 0, "At 300/300, top recipe must be craftable high-tier Buff Food, got " .. tostring(topReady.name))
  check(topReady.name == "Runn Tum Tuber Surprise" or topReady.name == "Nightfin Soup" or topReady.name == "Tender Wolf Steak",
    "At 300/300, top craftable raid buff food should lead, got " .. tostring(topReady.name))
  -- Uncraftable highest-tier raid food (Smoked Desert Dumplings ilvl 60) sorts ahead of lower uncraftable
  local foundDumplings, foundSagefish = 0, 0
  for idx, r in ipairs(w.visibleRecipes) do
    if r.name == "Smoked Desert Dumplings" then foundDumplings = idx end
    if r.name == "Sagefish Delight" then foundSagefish = idx end
  end
  check(foundDumplings > 0 and foundSagefish > 0 and foundDumplings < foundSagefish,
    "At 300/300, Smoked Desert Dumplings (tier 60) must rank ahead of Sagefish Delight (tier 40)")

  -- Case C: When NO recipes are craftable, default filter falls back to 'all'
  c.closeTradeSkill()
  c.opts.bags = { [0] = {} }
  c.openTradeSkill({ prof = "Cooking", skill = 285, max = 300, list = COOKING_RECIPES })
  run(0.1)
  check(w.filter == "all", "When 0 recipes are craftable, default filter must fall back to 'all', got " .. tostring(w.filter))
  check(#c.errors == 0, "Zero errors in ranking/filter test: " .. table.concat(c.errors, "; "))
end

-- ============================================================================
-- 5. 1-Click Campfire Kit Bar (best-first + fallback + combat safety)
-- ============================================================================
do
  local c = mkClient()
  local COOK = c.ns.cookingUI
  c.openTradeSkill({ prof = "Cooking", skill = 285, max = 300, list = COOKING_RECIPES })
  run(0.1)
  local btn = c.env.FantasyForceCookCampfireBtn
  check(btn ~= nil, "FantasyForceCookCampfireBtn must be created")
  check(btn:GetAttribute("type") == "macro", "Campfire button must be secure macro type")
  check(btn:GetAttribute("macrotext") == "/use item:279962",
    "Must pick Expert Campfire Kit (279962) over Journeyman/Basic, got " .. tostring(btn:GetAttribute("macrotext")))
  check(COOK.window.campfireName:GetText() == "Light Fire · Expert Kit",
    "Campfire bar must display best kit label, got " .. tostring(COOK.window.campfireName:GetText()))
  check(COOK.window.campfireCount:GetText() == "x3",
    "Campfire bar must display live bag count (x3), got " .. tostring(COOK.window.campfireCount:GetText()))

  -- Remove Expert -> falls back to Journeyman (279961)
  c.opts.bags = { [0] = { { id = 279960, count = 5 }, { id = 279961, count = 2 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.05)
  check(btn:GetAttribute("macrotext") == "/use item:279961",
    "Must fall back to Journeyman (279961), got " .. tostring(btn:GetAttribute("macrotext")))

  -- Remove Journeyman -> falls back to Basic (279960)
  c.opts.bags = { [0] = { { id = 279960, count = 5 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.05)
  check(btn:GetAttribute("macrotext") == "/use item:279960",
    "Must fall back to Basic (279960), got " .. tostring(btn:GetAttribute("macrotext")))

  -- Remove all kits -> falls back to Basic Campfire spell
  c.opts.bags = { [0] = {} }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.05)
  check(btn:GetAttribute("macrotext") == "/cast Basic Campfire",
    "Must fall back to /cast Basic Campfire when no kits in bags, got " .. tostring(btn:GetAttribute("macrotext")))

  -- Combat lockdown: bag update must NEVER block or taint secure campfire button
  c.combat = true
  c.fire("PLAYER_REGEN_DISABLED")
  c.opts.bags = { [0] = { { id = 279962, count = 4 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.05)
  check(#c.blocked == 0, "Zero blocked actions during combat bag update")
  c.combat = false
  c.fire("PLAYER_REGEN_ENABLED")
  run(0.05)
  check(btn:GetAttribute("macrotext") == "/use item:279962", "Campfire button re-arms cleanly after leaving combat")
  check(#c.errors == 0, "Zero errors in campfire test: " .. table.concat(c.errors, "; "))
end

-- ============================================================================
-- 6. Cook 1, Cook All, Quantity Stepper (Classic + 12.0 C_TradeSkillUI)
-- ============================================================================
do
  -- Classic API
  local c = mkClient()
  local COOK = c.ns.cookingUI
  c.openTradeSkill({ prof = "Cooking", skill = 285, max = 300, list = COOKING_RECIPES })
  run(0.1)
  local w = COOK.window
  local picked = w.selected
  check(picked and picked.name == "Runn Tum Tuber Surprise", "Top recipe auto-selected")
  check(picked.numAvailable == 4, "Runn Tum Tuber Surprise has 4 craftable")

  -- Cook 1
  FakeGame.click(c, w.cookOneBtn)
  check(#c.crafted == 1 and c.crafted[1].api == "classic" and c.crafted[1].index == picked.index and c.crafted[1].count == 1,
    "Cook 1 must call DoTradeSkill(index, 1)")

  -- Stepper + to qty 3 then Cook Qty / Cook 1 -> wait: Cook 1 cooks stepper qty or 1? Let's verify:
  -- Stepper adjusts qty; Cook button cooks stepper qty (default 1 -> "Cook 1", when qty=3 -> "Cook 3"), and Cook All cooks numAvailable!
  FakeGame.click(c, w.qtyPlusBtn)
  FakeGame.click(c, w.qtyPlusBtn)
  check(w.qty == 3, "Qty stepper + twice should set qty = 3, got " .. tostring(w.qty))
  FakeGame.click(c, w.cookOneBtn)
  check(#c.crafted == 2 and c.crafted[2].count == 3, "Cook button must craft selected stepper qty (3)")

  -- Cook All
  FakeGame.click(c, w.cookAllBtn)
  check(#c.crafted == 3 and c.crafted[3].index == picked.index and c.crafted[3].count == 4,
    "Cook All must call DoTradeSkill(index, 4)")

  -- 12.0 C_TradeSkillUI API
  local c2 = mkClient({ modernTradeSkill = true })
  local COOK2 = c2.ns.cookingUI
  c2.openTradeSkill({ prof = "Cooking", skill = 285, max = 300, list = COOKING_RECIPES })
  run(0.1)
  check(COOK2.isOpen(), "Hearth & Kettle opens on 12.0 C_TradeSkillUI")
  check(COOK2.isHidden(c2.env.ProfessionsFrame), "ProfessionsFrame hidden on 12.0 Cooking")
  local sel2 = COOK2.window.selected
  check(sel2 and sel2.recipeID == 22761, "12.0 recipeID resolved cleanly")
  FakeGame.click(c2, COOK2.window.cookOneBtn)
  check(#c2.crafted == 1 and c2.crafted[1].api == "modern" and c2.crafted[1].recipeID == 22761 and c2.crafted[1].count == 1,
    "12.0 Cook 1 must call C_TradeSkillUI.CraftRecipe(22761, 1)")
  FakeGame.click(c2, COOK2.window.cookAllBtn)
  check(#c2.crafted == 2 and c2.crafted[2].api == "modern" and c2.crafted[2].recipeID == 22761 and c2.crafted[2].count == 4,
    "12.0 Cook All must call C_TradeSkillUI.CraftRecipe(22761, 4)")
  check(#FakeGame.tainted(c2) == 0, "Zero taint on 12.0 ProfessionsFrame")
  check(#c2.errors == 0, "Zero errors in 12.0 test: " .. table.concat(c2.errors, "; "))
end

-- ============================================================================
-- 7. Pure-Lua OnUpdate Animations (0 idle CPU + cooking + crafted + campfire)
-- ============================================================================
do
  local c = mkClient()
  local COOK = c.ns.cookingUI
  c.openTradeSkill({ prof = "Cooking", skill = 285, max = 300, list = COOKING_RECIPES })
  run(0.1)
  local w = COOK.window

  -- Idle: OnUpdate MUST be nil (0 idle CPU!)
  check(COOK.animFrame ~= nil, "COOK.animFrame must exist")
  check(COOK.animFrame:GetScript("OnUpdate") == nil, "OnUpdate must be nil when idle (0 idle CPU)")
  check(w.signWrap and w.signWrap:GetWidth() >= 280, "Enlarged signWrap width must be >= 280, got " .. tostring(w.signWrap and w.signWrap:GetWidth()))
  check(w.spoonTex ~= nil and w.spoonTex:IsShown(), "w.spoonTex must exist and stay visible at rest inside the kettle")
  check(w.flameA ~= nil and w.flameB ~= nil and w.kettleGlow ~= nil, "w.flameA, w.flameB, and w.kettleGlow must exist")
  check(not w.flameA:IsShown() and w.flameA:GetAlpha() == 0, "w.flameA must be hidden/zero when idle")
  check(not w.flameB:IsShown() and w.flameB:GetAlpha() == 0, "w.flameB must be hidden/zero when idle")
  check(not w.kettleGlow:IsShown() and w.kettleGlow:GetAlpha() == 0, "w.kettleGlow must be hidden/zero when idle")
  local _, _, _, restSpoonX, restSpoonY = w.spoonTex:GetPoint(1)
  local restSpoonRot = w.spoonTex:GetRotation()

  -- Start cooking cast -> OnUpdate activates, ember glow & steam wisps & cast bar animate
  c.casting = { name = "Runn Tum Tuber Surprise", startTimeMS = now * 1000, endTimeMS = (now + 2.0) * 1000, isTradeSkill = true }
  c.fire("UNIT_SPELLCAST_START", "player", "cast-cook-1", 22761)
  check(COOK.animFrame:GetScript("OnUpdate") ~= nil, "OnUpdate must be attached while cooking")
  COOK.stepAnim(0.35)
  local _, _, _, sx1, sy1 = w.spoonTex:GetPoint(1)
  local sr1 = w.spoonTex:GetRotation()
  check(w.flameA:IsShown() and w.flameA:GetAlpha() > 0.35, "w.flameA must glow brightly (> 0.35) while cooking, got " .. tostring(w.flameA:GetAlpha()))
  check(w.flameB:IsShown() and w.flameB:GetAlpha() > 0.35, "w.flameB must glow brightly (> 0.35) while cooking, got " .. tostring(w.flameB:GetAlpha()))
  check(w.kettleGlow:IsShown() and w.kettleGlow:GetAlpha() > 0.35, "w.kettleGlow must radiate warmly (> 0.35) while cooking, got " .. tostring(w.kettleGlow:GetAlpha()))
  check(w.flameA._blend == "ADD" and w.flameB._blend == "ADD" and w.kettleGlow._blend == "ADD", "Under-kettle flames & glow must use ADD blend mode")
  COOK.stepAnim(0.28)
  local _, _, _, sx2, sy2 = w.spoonTex:GetPoint(1)
  local sr2 = w.spoonTex:GetRotation()
  check(math.abs(sx2 - sx1) > 0.25 or math.abs(sy2 - sy1) > 0.15, "Spoon anchor offset must visibly stir across ticks")
  check(math.abs(sr2 - sr1) > 0.01, "Spoon rotation must visibly tilt across ticks, got " .. tostring(sr1) .. " -> " .. tostring(sr2))
  check(w.crestGlow:IsShown() and w.crestGlow:GetAlpha() > 0, "Hearth-ember glow must illuminate behind CookCrest while cooking")
  local anySteam = false
  for _, s in ipairs(w.steamWisps or {}) do
    if s:IsShown() and s:GetAlpha() > 0 then anySteam = true end
  end
  check(anySteam, "Rising steam wisps must be visible while cooking")
  check(w.castFill and w.castFill:GetWidth() > 0, "Cast progress bar must advance while cooking")

  -- Dish finished -> spring pop + golden sizzle burst + "+1" toast + crest pulse + session count++
  c.casting = nil
  c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-cook-1", 22761)
  check(COOK.sessionCooked == 1, "Session cooked counter must increment to 1")
  check(tostring(w.sessionText:GetText()):find("1 dish", 1, true) ~= nil, "Footer session pill must read '1 dish'")
  COOK.stepAnim(0.08)
  check(w.iconWrap:GetScale() > 1.05, "Recipe icon must spring-pop > 1.05x on completion, got " .. tostring(w.iconWrap:GetScale()))
  check(w.burstGlow:IsShown() and w.burstGlow:GetAlpha() > 0, "Sizzle burst glow must show on dish completion")
  check(w.burstRing:IsShown() and w.burstRing:GetAlpha() > 0, "Sizzle burst ring must show on dish completion")
  check(w.flameA:IsShown() and w.flameA:GetAlpha() > 0.35, "Under-kettle flameA must flare brightly on dish completion")
  check(w.kettleGlow:IsShown() and w.kettleGlow:GetAlpha() > 0.35, "Under-kettle kettleGlow must flare brightly on dish completion")
  check(w.toastWrap:IsShown() and w.toastWrap:GetAlpha() > 0, "Floating '+1' toast must show on dish completion")
  check(tostring(w.toastText:GetText()):find("+1 Runn Tum Tuber Surprise", 1, true) ~= nil,
    "Toast text must include dish name, got " .. tostring(w.toastText:GetText()))

  -- Campfire PostClick ember flash
  local campBtn = c.env.FantasyForceCookCampfireBtn
  if campBtn and campBtn._scripts.PostClick then campBtn._scripts.PostClick(campBtn) end
  COOK.stepAnim(0.06)
  check(w.campfireGlow:IsShown() and w.campfireGlow:GetAlpha() > 0, "Campfire button glow must flash on PostClick")

  -- Advance past all durations -> settles cleanly and clears OnUpdate to nil!
  for _ = 1, 60 do COOK.stepAnim(0.05) end
  check(COOK.animFrame:GetScript("OnUpdate") == nil, "OnUpdate must detach to nil once all animations finish (0 idle CPU)")
  check(math.abs(w.iconWrap:GetScale() - 1.0) < 0.001, "Icon scale restores to 1.0 at rest")
  check(not w.toastWrap:IsShown(), "Toast hides after settling")
  local _, _, _, settledSpoonX, settledSpoonY = w.spoonTex:GetPoint(1)
  local settledSpoonRot = w.spoonTex:GetRotation()
  check(math.abs(settledSpoonX - restSpoonX) < 0.01 and math.abs(settledSpoonY - restSpoonY) < 0.01, "Spoon must return cleanly to rest anchor after settling")
  check(math.abs(settledSpoonRot - restSpoonRot) < 0.001, "Spoon must return cleanly to rest rotation after settling")
  check(not w.flameA:IsShown() and w.flameA:GetAlpha() == 0, "w.flameA must hide/zero after settling")
  check(not w.flameB:IsShown() and w.flameB:GetAlpha() == 0, "w.flameB must hide/zero after settling")
  check(not w.kettleGlow:IsShown() and w.kettleGlow:GetAlpha() == 0, "w.kettleGlow must hide/zero after settling")

  -- Hiding mid-animation immediately stops OnUpdate
  COOK.startCookAnim("Nightfin Soup", 2.0)
  check(COOK.animFrame:GetScript("OnUpdate") ~= nil, "startCookAnim attaches OnUpdate")
  COOK.closeSession()
  check(COOK.animFrame:GetScript("OnUpdate") == nil, "Closing window clears OnUpdate immediately (0 idle CPU)")
  check(not w.flameA:IsShown() and not w.flameB:IsShown() and not w.kettleGlow:IsShown(), "Closing window hides flames immediately")
  check(#FakeGame.tainted(c) == 0, "Zero taint after full spoon/flame animation lifecycle")
  check(#c.blocked == 0, "Zero blocked actions after full spoon/flame animation lifecycle")
  check(#c.errors == 0, "Zero errors in animation test: " .. table.concat(c.errors, "; "))
end

-- ============================================================================
-- 8. Standalone /ffcook & COOK.command(rest)
-- ============================================================================
do
  local c = mkClient()
  local COOK = c.ns.cookingUI
  check(not COOK.isOpen(), "Starts closed")
  COOK.command("")
  check(COOK.isOpen(), "/ff cook with no session opens Hearth & Kettle in standalone prompt mode")
  check(COOK.window.openPrompt and shown(COOK.window.openPrompt), "Standalone mode shows 1-click Open Cooking secure prompt")
  check(COOK.window.openCookBtn and COOK.window.openCookBtn:GetAttribute("macrotext") == "/cast Cooking",
    "Standalone secure prompt button casts /cast Cooking")
  COOK.command("")
  check(not COOK.isOpen(), "Second /ff cook toggles closed")
  COOK.command("off")
  check(COOK.replacesCooking() == false, "/ff cook off disables override")
  COOK.command("on")
  check(COOK.replacesCooking() == true, "/ff cook on re-enables override")
  check(#c.errors == 0, "Zero errors in slash command test: " .. table.concat(c.errors, "; "))
end


-- ============================================================================
-- 9. Build 41 Polish: Antique Brass Bell Ding & Anim, Tall Hero Buttons, 5-Reagent Bounds & Uncached Reagent Auto-Load
-- ============================================================================
do
  local c = mkClient()
  local COOK = c.ns.cookingUI
  local BS = c.ns.btnSkin
  check(tostring(COOK.BELL_SOUND):find("CookBell.ogg", 1, true) ~= nil, "COOK.BELL_SOUND points to Media\\CookBell.ogg")

  local playedFiles = {}
  c.env.PlaySoundFile = function(path, channel)
    playedFiles[#playedFiles + 1] = { path = path, channel = channel }
  end

  local fiveReagentTS = {
    prof = "Cooking",
    skill = 300,
    max = 300,
    list = {
      {
        id = 99901,
        name = "Smoked Desert Dumplings",
        item = 20452,
        diff = "optimal",
        reagents = {
          { id = 20424, count = 1 },
          { id = 3713,  count = 1 },
          { id = 159,   count = 1 },
          { id = 13759, count = 1 },
          { id = 18255, count = 1 },
        },
      },
    },
  }
  c.openTradeSkill(fiveReagentTS)
  run(0.35)
  local w = COOK.window
  check(COOK.isOpen(), "Hearth & Kettle opened")
  check(w.leftW == 357, "Sculpted inset Cooking recipe list well == 357px (14px symmetrical gutter)")
  check(w.cookOneBtn:GetHeight() == 38 and w.cookOneBtn._ffBtnSkin.hero == true, "Cook 1 is 38px hero button")
  check(w.cookAllBtn:GetHeight() == 38 and w.cookAllBtn._ffBtnSkin.hero == true, "Cook All is 38px hero button")
  check(w.openCookBtn:GetHeight() == 38 and w.openCookBtn._ffBtnSkin.hero == true, "Open Cooking is 38px hero button")
  check(w.cookOneBtn.labelText._fontFile == BS.GAME_FONT, "Cook 1 uses crisp FRIZQT__.TTF hero font")
  check(w.campfireBtn:GetHeight() == 26, "Campfire Kit bar stays sleek 26px")

  -- 5-reagent vertical geometry: rows sit INSIDE the nested reagent well, then the stack runs
  -- Quantity -> Cook 1 / Cook All -> Ready bar -> footer (the order of the other 8 workbenches), zero overlap.
  local box = w.reagentBox
  check(w.reagentRows[5]:GetParent() == box and w.secBand ~= nil, "Ingredient rows and header band are parented inside reagentBox")
  local r5p, r5rel, _, r5X, r5Y = w.reagentRows[5]:GetPoint(1)
  check(r5rel == box and r5X == 6, "Ingredient rows inset 6px from the well's side rail, got x=" .. tostring(r5X))
  local r5Bot = r5Y - w.reagentRows[5]:GetHeight()
  check(r5Bot >= -box:GetHeight() + 6, "5th ingredient ends >= 6px above the well's bottom edge: " .. tostring(r5Bot))
  local _, r1Y = select(4, w.reagentRows[1]:GetPoint(1))
  check(r1Y <= -26, "1st ingredient sits under the in-well header (clear of the 12px top corner brackets): " .. tostring(r1Y))
  check(w.reagentRows[1]:GetWidth() <= box:GetWidth() - 18, "Rows leave room for the side rails and the 8px scrollbar")
  local _, _, _, _, boxY = box:GetPoint(1)
  local boxBot = boxY - box:GetHeight()
  local _, castY = select(4, w.castBar:GetPoint(1))
  local castBot = castY - w.castBar:GetHeight()
  local _, qtyY = select(4, w.qtyRow:GetPoint(1))
  local qtyBot = qtyY - w.qtyRow:GetHeight()
  local _, btnY = select(4, w.cookOneBtn:GetPoint(1))
  local btnBot = btnY - w.cookOneBtn:GetHeight()
  local footerTop = -w.bodyH + 36
  check(boxBot >= qtyY + 6, "Reagent well clears qtyRow by >= 6px: " .. tostring(boxBot) .. " vs " .. tostring(qtyY))
  check(qtyBot >= btnY + 6, "qtyRow clears 38px Cook buttons by >= 6px: " .. tostring(qtyBot) .. " vs " .. tostring(btnY))
  check(btnBot >= castY + 6, "Cook buttons clear the Ready bar by >= 6px: " .. tostring(btnBot) .. " vs " .. tostring(castY))
  check(castBot >= footerTop + 6, "Ready bar clears footer rule by >= 6px: " .. tostring(castBot) .. " vs " .. tostring(footerTop))
  check(w.qtyRow and w.maxQtyText and tostring(w.maxQtyText:GetText()):find("^Max: ") ~= nil, "Quantity row carries a 'Max: N' readout")
  check(w.reagentRows[1].countBadge and w.reagentRows[1].countBadge.bg ~= nil, "Ingredient counts are framed status pills")

  -- Antique brass bell chime & ringing animation on cook completion!
  local _, _, _, baseDX, baseDY = w.dangleWrap:GetPoint(1)
  c.fire("UNIT_SPELLCAST_START", "player", "bell-cast-1", "Smoked Desert Dumplings")
  c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "bell-cast-1", "Smoked Desert Dumplings")
  check(#playedFiles == 1 and playedFiles[1].path == COOK.BELL_SOUND and playedFiles[1].channel == "SFX",
    "Cook completion plays CookBell.ogg on SFX channel")
  check(COOK.anim.dangle and COOK.anim.dangle.mode == "bell", "Cook completion starts brass bell ring animation")
  COOK.stepAnim(0.14)
  check(w.bellGlow:IsShown() and w.bellGlow:GetAlpha() > 0.1, "bellGlow shines on CookDangle during bell chime")
  check(w.bellTwinkle:IsShown() and w.bellTwinkle:GetAlpha() > 0.1, "bellTwinkle sparkles on CookDangle during bell chime")
  local _, _, _, midDX, midDY = w.dangleWrap:GetPoint(1)
  check(math.abs(midDX - baseDX) > 0.1 or math.abs(midDY - baseDY) > 0.1, "CookDangle visibly swings/hops during bell ding")

  -- Settle -> exact rest pose, glint hidden, OnUpdate == nil (0 idle CPU)
  for _ = 1, 40 do COOK.stepAnim(0.05) end
  local _, _, _, endDX, endDY = w.dangleWrap:GetPoint(1)
  check(endDX == baseDX and endDY == baseDY, "CookDangle returns to exact rest anchor after bell ding")
  check(not w.bellGlow:IsShown() and w.bellGlow:GetAlpha() == 0, "bellGlow hides cleanly after chime")
  check(not w.bellTwinkle:IsShown() and w.bellTwinkle:GetAlpha() == 0, "bellTwinkle hides cleanly after chime")
  check(COOK.animFrame:GetScript("OnUpdate") == nil, "Cooking animFrame OnUpdate == nil at rest")

  -- Uncached ingredient auto-load via GET_ITEM_INFO_RECEIVED
  local reqIds = {}
  c.env.C_Item = c.env.C_Item or {}
  c.env.C_Item.RequestLoadItemDataByID = function(id) reqIds[#reqIds + 1] = id end
  local origRegLink = c.env.GetTradeSkillReagentItemLink
  c.env.GetTradeSkillReagentItemLink = function(i, j)
    return origRegLink(i, j) or "|cffffffff|Hitem:88502::::|h[]|h|r"
  end
  c.openTradeSkill({
    prof = "Cooking",
    skill = 300,
    max = 300,
    list = {
      { id = 99902, name = "Mystery Hearth Stew", diff = "optimal", reagents = { { id = 88502, count = 2 } } },
    },
  })
  run(0.10)
  check(w.reagentRows[1].name:GetText() == "Ingredient 1", "uncached ingredient initially shows fallback Ingredient 1, got " .. tostring(w.reagentRows[1].name:GetText()))
  c.opts.items[88502] = { name = "Tender Crocolisk Meat", quality = 1, icon = "Interface\\Icons\\INV_Misc_Food_14" }
  c.fire("GET_ITEM_INFO_RECEIVED", 88502, true)
  run(0.15)
  check(w.reagentRows[1].name:GetText() == "Tender Crocolisk Meat",
    "GET_ITEM_INFO_RECEIVED refreshes Cooking ingredient name live, got " .. tostring(w.reagentRows[1].name:GetText()))

  c.closeTradeSkill()
  run(0.05)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0, "Build 41 CookingUI polish: zero taint & zero blocked")
end

-- ============================================================================
-- 10. Stuck "Stoke the Hearth" Fix + Campfire Bar States & Tooltip + Needs Cooking Fire Cue
-- ============================================================================
do
  local c = mkClient()
  local COOK = c.ns.cookingUI
  c.openTradeSkill({ prof = "Cooking", skill = 285, max = 300, list = COOKING_RECIPES })
  run(0.1)
  local w = COOK.window
  check(COOK.atCooking == true, "COOK.atCooking must be true during active Cooking session")
  check(w and w.openPrompt ~= nil, "w.openPrompt must be assigned cleanly during makeWindow")
  check(w.openPrompt:IsShown() == false, "w.openPrompt ('Stoke the Hearth') must be hidden when COOK.atCooking == true")
  check(w.openCookBtn ~= nil, "w.openCookBtn must be created")
  local pt, relTo, relPt = w.openCookBtn:GetPoint(1)
  check(relTo == w.openPrompt, "openCookBtn must be anchored strictly to w.openPrompt Frame, got " .. tostring(relTo and relTo:GetObjectType()))
  check(relTo:GetObjectType() == "Frame", "openCookBtn anchor target must be a Frame (NEVER a FontString), got " .. tostring(relTo:GetObjectType()))
  check(pt == "TOP" and relPt == "TOP", "openCookBtn uses Frame TOP anchor")

  -- Campfire Bar State 1: Campfire Kits (Expert -> Journeyman -> Basic)
  local btn = c.env.FantasyForceCookCampfireBtn
  local best = COOK.bestCampfire()
  check(best.kind == "kit" and best.canLight == true and best.missingText == nil, "Expert kit reports canLight=true, missingText=nil")
  check(w.campfireName:GetText() == "Light Fire · Expert Kit", "Kit state 1 label: " .. tostring(w.campfireName:GetText()))
  check(w.campfireCount:GetText() == "x3", "Kit state 1 count: " .. tostring(w.campfireCount:GetText()))
  check(btn:GetAttribute("macrotext") == "/use item:279962", "Expert kit macrotext")

  c.opts.bags = { [0] = { { id = 279961, count = 2 }, { id = 4470, count = 1 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.05)
  check(w.campfireName:GetText() == "Light Fire · Journeyman", "Journeyman kit label: " .. tostring(w.campfireName:GetText()))
  check(w.campfireCount:GetText() == "x2", "Journeyman kit count: " .. tostring(w.campfireCount:GetText()))

  c.opts.bags = { [0] = { { id = 279960, count = 5 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.05)
  check(w.campfireName:GetText() == "Light Fire · Basic Kit", "Basic kit label: " .. tostring(w.campfireName:GetText()))
  check(w.campfireCount:GetText() == "x5", "Basic kit count: " .. tostring(w.campfireCount:GetText()))

  -- Campfire Bar State 2: Wood + Flint ready (no kit)
  c.opts.bags = { [0] = { { id = 4471, count = 2 }, { id = 4470, count = 1 }, { id = 18255, count = 4 }, { id = 3713, count = 4 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.05)
  best = COOK.bestCampfire()
  check(best.kind == "spell" and best.woodCount == 2 and best.flintCount == 1 and best.canLight == true and best.missingText == nil,
    "Wood+Flint ready reports woodCount=2, flintCount=1, canLight=true")
  check(w.campfireName:GetText() == "Light Campfire - Ready", "Wood+Flint label: " .. tostring(w.campfireName:GetText()))
  check(type(w.hearthChips) == "table" and #w.hearthChips == 3, "Cooking header shows 3 Hearth Supply chips")
  check(w.hearthChips[1].countText:GetText() == "x2" and w.hearthChips[2].countText:GetText() == "x1" and w.hearthChips[3].countText:GetText() == "x4",
    "Hearth Supply chips reflect live bag counts (Wood x2, Flint x1, Spices x4)")
  check(w.campfireCount:GetText() == "x2", "Wood+Flint count: " .. tostring(w.campfireCount:GetText()))
  check(btn:GetAttribute("macrotext") == "/cast Basic Campfire", "Wood+Flint arms /cast Basic Campfire")

  -- Campfire Bar State 3: Missing Simple Wood
  c.opts.bags = { [0] = { { id = 4470, count = 1 }, { id = 18255, count = 4 }, { id = 3713, count = 4 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.05)
  best = COOK.bestCampfire()
  check(best.woodCount == 0 and best.flintCount == 1 and best.canLight == false and best.missingText == "Need Simple Wood",
    "Missing Simple Wood state")
  check(w.campfireName:GetText() == "Need Simple Wood", "Missing Wood label: " .. tostring(w.campfireName:GetText()))
  check(w.campfireCount:GetText() == "0", "Missing Wood count: " .. tostring(w.campfireCount:GetText()))
  check(btn:GetAttribute("macrotext") == "/cast Basic Campfire", "Still arms /cast Basic Campfire when missing Wood")

  -- Campfire Bar State 4: Missing Flint & Tinder
  c.opts.bags = { [0] = { { id = 4471, count = 3 }, { id = 18255, count = 4 }, { id = 3713, count = 4 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.05)
  best = COOK.bestCampfire()
  check(best.woodCount == 3 and best.flintCount == 0 and best.canLight == false and best.missingText == "Need Flint & Tinder",
    "Missing Flint & Tinder state")
  check(w.campfireName:GetText() == "Need Flint & Tinder", "Missing Flint label: " .. tostring(w.campfireName:GetText()))
  check(w.campfireCount:GetText() == "0", "Missing Flint count: " .. tostring(w.campfireCount:GetText()))
  check(btn:GetAttribute("macrotext") == "/cast Basic Campfire", "Still arms /cast Basic Campfire when missing Flint")

  -- Campfire Bar State 5: Missing both Wood & Flint
  c.opts.bags = { [0] = { { id = 18255, count = 4 }, { id = 3713, count = 4 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.05)
  best = COOK.bestCampfire()
  check(best.woodCount == 0 and best.flintCount == 0 and best.canLight == false and best.missingText == "Need Wood & Flint",
    "Missing both Wood & Flint state")
  check(w.campfireName:GetText() == "Need Wood & Flint", "Missing both label: " .. tostring(w.campfireName:GetText()))
  check(w.campfireCount:GetText() == "0", "Missing both count: " .. tostring(w.campfireCount:GetText()))
  check(btn:GetAttribute("macrotext") == "/cast Basic Campfire", "Still arms /cast Basic Campfire when missing both")

  -- Dynamic Campfire Tooltip (OnEnter) live kit + reagent status lines
  c.opts.bags = { [0] = { { id = 279962, count = 3 }, { id = 4470, count = 1 }, { id = 18255, count = 4 }, { id = 3713, count = 4 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.05)
  local onEnter = btn:GetScript("OnEnter")
  check(type(onEnter) == "function", "Campfire bar must have dynamic OnEnter tooltip")
  onEnter(btn)
  local tt = c.env.GameTooltip
  check(tt._text == "Light a Cooking Fire", "Tooltip header must be 'Light a Cooking Fire', got " .. tostring(tt._text))
  local joined = table.concat(tt._lines or {}, "\n")
  check(joined:find("Active: Expert Campfire Kit (x3)", 1, true) ~= nil, "Tooltip shows active kit line")
  check(joined:find("Simple Wood: 0 / 1", 1, true) ~= nil, "Tooltip shows Simple Wood 0 / 1")
  check(joined:find("Flint and Tinder: 1 / 1", 1, true) ~= nil, "Tooltip shows Flint and Tinder 1 / 1")
  check(joined:find("Trade/General Goods vendor", 1, true) ~= nil, "Tooltip shows vendor tip")
  local onLeave = btn:GetScript("OnLeave")
  if onLeave then onLeave(btn) end

  -- Inline "Needs Cooking Fire" status cue when GetTradeSkillTools reports missing Cooking Fire
  c.env.GetTradeSkillTools = function(idx)
    return "Cooking Fire", false
  end
  COOK.drawWindow()
  check(w.selected and w.selected.needsFire == true and w.selected.hasFire == false,
    "Recipe must detect needsFire=true, hasFire=false from GetTradeSkillTools")
  local ct = tostring(w.castText:GetText() or "")
  check(ct:find("Needs Cooking Fire", 1, true) ~= nil and (ct:find("Start a Fire", 1, true) ~= nil or ct:find("Light Fire", 1, true) ~= nil),
    "When canLight=true and no fire nearby, castText cues Start a Fire / Light Fire, got: " .. ct)

  -- Remove fire kit & mats -> cues getting Simple Wood & Flint
  c.opts.bags = { [0] = { { id = 18255, count = 4 }, { id = 3713, count = 4 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.05)
  check(w.castText:GetText() == "Needs Cooking Fire - Get Simple Wood & Flint",
    "When canLight=false and no fire nearby, castText cues Simple Wood & Flint, got: " .. tostring(w.castText:GetText()))

  -- Color-coded red string fallback ("|cffff2020Cooking Fire|r") also detects missing fire
  c.env.GetTradeSkillTools = function(idx)
    return "|cffff2020Cooking Fire|r"
  end
  COOK.drawWindow()
  check(w.selected.needsFire == true and w.selected.hasFire == false, "Red color-coded Cooking Fire string detected as missing")
  check(w.castText:GetText() == "Needs Cooking Fire - Get Simple Wood & Flint", "Color-coded missing fire shows cue")

  -- When fire IS satisfied ("Cooking Fire", 1), returns to "Hearth ready · Pick quantity below"
  c.env.GetTradeSkillTools = function(idx)
    return "Cooking Fire", 1
  end
  COOK.drawWindow()
  check(w.selected.needsFire == true and w.selected.hasFire == true, "Present Cooking Fire detected as satisfied")
  check(w.castText:GetText() == "Ready - 4 craftable",
    "Satisfied Cooking Fire restores normal ready status, got: " .. tostring(w.castText:GetText()))

  c.closeTradeSkill()
  run(0.05)
  check(#FakeGame.tainted(c) == 0, "Zero taint in cooking-fire-fix test: " .. table.concat(FakeGame.tainted(c), ", "))
  check(#c.blocked == 0, "Zero blocked actions in cooking-fire-fix test")
  check(#c.errors == 0, "Zero Lua errors in cooking-fire-fix test: " .. table.concat(c.errors, "; "))
end

-- ============================================================================
-- 11. Scrollable 7-Ingredient List in Hearth & Kettle
-- ============================================================================
do
  local c = mkClient()
  local COOK = c.ns.cookingUI
  c.openTradeSkill({
    prof = "Cooking",
    skill = 300,
    max = 300,
    list = {
      { id = 99910, name = "Feast of Seven Spices", item = 20452, diff = "optimal",
        reagents = {
          { id = 13759, count = 1 }, { id = 159, count = 1 }, { id = 18255, count = 1 }, { id = 3713, count = 2 },
          { id = 20424, count = 1 }, { id = 13755, count = 1 }, { id = 12208, count = 1 },
        } },
      { id = 99911, name = "Spiced Wolf Meat", item = 2680, diff = "trivial",
        reagents = { { id = 2672, count = 1 }, { id = 2678, count = 1 } } },
    },
  })
  run(0.15)
  local w = COOK.window
  FakeGame.click(c, w.pills.all)
  for i = 1, COOK.LIST_ROWS do
    if w.recipeRows[i].recipe and w.recipeRows[i].recipe.name == "Feast of Seven Spices" then
      FakeGame.click(c, w.recipeRows[i])
      break
    end
  end
  check(#w.selected.reagents == 7, "CookingUI stores all 7 ingredients")
  check(w.reagentTitle:GetText() == "Ingredients 1-5 of 7", "Header reads 'Ingredients 1-5 of 7'")
  check(w.reagentScrollTrack:IsShown(), "Scrollbar shown for 7 ingredients")
  w.reagentRows[2]:GetScript("OnMouseWheel")(w.reagentRows[2], -2)
  check(w.reagentScroll == 2 and w.reagentTitle:GetText() == "Ingredients 3-7 of 7", "Scrolls cleanly to 3-7 of 7")
  check(w.reagentRows[5].reagent.id == 12208, "Row 5 binds ingredient #7")
  for i = 1, COOK.LIST_ROWS do
    if w.recipeRows[i].recipe and w.recipeRows[i].recipe.name == "Spiced Wolf Meat" then
      FakeGame.click(c, w.recipeRows[i])
      break
    end
  end
  check(w.reagentScroll == 0 and not w.reagentScrollTrack:IsShown() and w.reagentTitle:GetText() == "Ingredients",
    "Switching to 2-ingredient dish resets scroll, hides scrollbar, restores header")
  c.closeTradeSkill()
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "CookingUI 7-ingredient scroll clean")
end


-- ============================================================================
-- 12. Perf Memoization, Batch Remaining Time Countdown & Recipe Favorites
-- ============================================================================
do
  local regs = { 2672, 2678, 3713, 12208, 13755, 13759, 159, 20424 }
  local perfBags = { [0] = { { id = 279962, count = 3 } } }
  for _, id in ipairs(regs) do
    perfBags[0][#perfBags[0] + 1] = { id = id, count = 30 }
  end
  local c = mkClient({ bags = perfBags })
  local COOK = c.ns.cookingUI
  c.env.DoTradeSkill = function() end
  c.env.GetTradeSkillTools = function() return "Cooking Fire", 1 end

  for i, id in ipairs(regs) do
    c.opts.items[id] = { name = "Spice Ingredient " .. i, quality = 1, icon = "Interface\\Icons\\INV_Misc_Food_15" }
  end
  local list = {}
  for i = 1, 60 do
    local r1 = regs[((i - 1) % 8) + 1]
    local r2 = regs[((i + 2) % 8) + 1]
    list[i] = {
      id = 60000 + i,
      name = "Tavern Dish " .. string.format("%02d", i),
      item = 2680,
      diff = (i <= 20 and "optimal") or "trivial",
      reagents = { { id = r1, count = 2 }, { id = r2, count = 1 } },
    }
  end

  local counts = { itemCount = 0, tsInfo = 0, regInfo = 0 }
  local inFakeApi = 0
  local origCount = c.env.GetItemCount
  local origInfo = c.env.GetTradeSkillInfo
  local origReg = c.env.GetTradeSkillReagentInfo
  local function wrapCount(...)
    if inFakeApi == 0 then counts.itemCount = counts.itemCount + 1 end
    return origCount(...)
  end
  c.env.GetItemCount = wrapCount
  if c.env.C_Item then c.env.C_Item.GetItemCount = wrapCount end
  c.env.GetTradeSkillInfo = function(...)
    counts.tsInfo = counts.tsInfo + 1
    inFakeApi = inFakeApi + 1
    local a, b, d, e, f = origInfo(...)
    inFakeApi = inFakeApi - 1
    return a, b, d, e, f
  end
  c.env.GetTradeSkillReagentInfo = function(...)
    counts.regInfo = counts.regInfo + 1
    inFakeApi = inFakeApi + 1
    local a, b, d, e = origReg(...)
    inFakeApi = inFakeApi - 1
    return a, b, d, e
  end

  c.openTradeSkill({ prof = "Cooking", skill = 300, max = 300, list = list })
  c.fire("TRADE_SKILL_UPDATE")
  c.fire("TRADE_SKILL_UPDATE")
  run(0.15)
  local w = COOK.window
  check(COOK.isOpen() and #w.allRecipes == 60, "60 Cooking recipes loaded")
  check(counts.itemCount <= 20, "Cooking GetItemCount memoized per scan (<=20 vs 120+), got " .. counts.itemCount)
  check(counts.tsInfo <= 180, "Cooking TRADE_SKILL_UPDATE burst did not re-scan redundantly (<=180 across addon), got " .. counts.tsInfo)

  -- BAG_UPDATE_DELAYED fast count-only path
  counts.itemCount, counts.tsInfo, counts.regInfo = 0, 0, 0
  perfBags[0][2].count = 6
  c.fire("BAG_UPDATE_DELAYED")
  run(0.10)
  check(counts.tsInfo == 0 and counts.regInfo == 0,
    "Cooking BAG_UPDATE_DELAYED uses fast count-only path (0 GetTradeSkillInfo/ReagentInfo), got " .. counts.tsInfo .. "/" .. counts.regInfo)
  check(counts.itemCount <= 20, "Cooking BAG_UPDATE_DELAYED queries GetItemCount <= unique regs, got " .. counts.itemCount)

  -- Batch remaining time (Cook All with 2.0s cast)
  perfBags[0][2].count = 20
  c.fire("BAG_UPDATE_DELAYED")
  run(0.10)
  FakeGame.click(c, w.pills.all)
  FakeGame.click(c, w.recipeRows[1])
  local avail = w.selected.numAvailable
  check(avail >= 10, "Selected dish craftable >= 10")
  FakeGame.click(c, w.cookAllBtn)
  check(w.batch and w.batch.active and w.batch.total == avail, "Cook All starts batch")
  local t0 = c.env.GetTime()
  c.casting = { name = w.selected.name, text = w.selected.name, startTimeMS = t0 * 1000, endTimeMS = (t0 + 2.0) * 1000, spellId = w.selected.recipeID }
  c.fire("UNIT_SPELLCAST_START", "player", "ck1", w.selected.recipeID)
  check(tostring(w.castText:GetText()):find("Crafting 1/" .. avail .. " - ", 1, true) ~= nil,
    "Cooking cast bar shows batch remaining time, got: " .. tostring(w.castText:GetText()))
  c.casting = nil
  c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ck1", w.selected.recipeID)
  check(w.batch and w.batch.done == 1, "Cooking UNIT_SPELLCAST_SUCCEEDED increments batch.done")
  c.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "ck2", w.selected.recipeID)
  check(w.batch == nil, "Cooking interrupt clears batch cleanly")
  for _ = 1, 25 do COOK.stepAnim(0.1) end
  check(COOK.animFrame:GetScript("OnUpdate") == nil, "Cooking 0 idle CPU after settle")

  -- Favorites persistence & compact [star] Fav filter toggle flush-right of Search
  local r1 = w.recipeRows[1]
  local favName = r1.recipe.name
  check(r1.favBtn ~= nil and w.pills.fav ~= nil and w.favToggleBtn == w.pills.fav, "Cooking row star & compact Fav toggle exist")
  check(w.favToggleBtn.starTex ~= nil, "Cooking compact Fav toggle has star icon")
  FakeGame.click(c, r1.favBtn)
  check(w.pills.fav.label:GetText() == "Favs (1)", "Cooking Favs pill displays 'Favs (1)', got '" .. tostring(w.pills.fav.label:GetText()) .. "'")
  check(c.env.FantasyForceCharDB and c.env.FantasyForceCharDB.profFavs and c.env.FantasyForceCharDB.profFavs.cooking ~= nil,
    "Cooking favorite persisted in FantasyForceCharDB.profFavs.cooking")
  -- Verify zero overlap between Search box and compact Fav toggle
  local sl, sb, sw = FakeGame.rect(c, w.search)
  local fl, fb, fw = FakeGame.rect(c, w.favToggleBtn)
  local cl, _, cw = FakeGame.rect(c, w.leftList)
  check((sl + sw) <= (cl + cw) - 11.5 and fb < sb and (fl + fw) <= (cl + cw) - 11.5, "Cooking Search and Favs filter pill sit cleanly without overlap")
  FakeGame.click(c, w.pills.fav)
  check(#w.visibleRecipes == 1 and w.visibleRecipes[1].name == favName, "Cooking Fav filter isolates favorited dish")
  check(w.heroFavBtn and w.heroFavBtn:IsShown(), "Cooking hero header has favorite star")
  FakeGame.click(c, w.heroFavBtn)
  check(w.pills.fav.label:GetText() == "Favs", "Unfavoriting via hero star resets Favs pill label")
  check(#w.visibleRecipes == 0 and w.leftEmpty:IsShown()
    and w.leftEmpty:GetText() == "No favorite recipes yet - click a star to pin one.",
    "Cooking empty Fav filter shows helpful empty state")

  c.closeTradeSkill()
  run(0.05)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "CookingUI perf/batch/favorites clean")
end

-- ============================================================================
-- 13. Profession Workbench R2: Unified Cartouche, Icon Fallback, Sculpted Framing & Scrollbar
-- ============================================================================
do
  local c = mkClient()
  local COOK = c.ns.cookingUI
  local manyCook = {}
  for i = 1, 10 do
    manyCook[i] = {
      id = 65000 + i,
      name = "Hearty Feast " .. string.format("%02d", i),
      item = 2680,
      diff = "optimal",
      reagents = { { id = 13759, count = 1 }, { id = 3713, count = 1 } },
    }
  end
  c.openTradeSkill({ prof = "Cooking", skill = 300, max = 300, list = manyCook })
  run(0.1)
  local w = COOK.window
  check(w.frame._ffBgCleanFrame == true, "CookingUI uses cleanFrame background (zero ghost spine)")
  check(w.leftList._ffSubPanelSkin ~= nil and w.detail._ffSubPanelSkin ~= nil and w.reagentBox._ffSubPanelSkin ~= nil,
    "CookingUI leftList, detail, and reagentBox use sculpted 9-slice _ffSubPanelSkin")
  check(w.skillBar._ffCartouche == true and w.skillBar:GetWidth() == 340 and w.skillBar:GetHeight() == 30,
    "CookingUI uses the 340x30 inline header skill bar")
  check(w.skillBar._ffBarSkin.gameArt and w.skillFill:GetAtlas() == "Skillbar_Fill_Flipbook_Cooking", "in the game's bar art")
  do
    local kl, kb, kw = FakeGame.rect(c, w.skillBar)
    local tl, _, tw = FakeGame.rect(c, w.titleText)
    local bl, bb, _, bh = FakeGame.rect(c, w.blizzardBtn)
    local _, cb, _, ch = FakeGame.rect(c, w.campfireBtn)
    local vis = (w.skillBar._ffBarSkin.gameArt and w.skillBar._ffBarSkin.gameArt.bezel) or w.skillBar
    local _, vb, _, vh = FakeGame.rect(c, vis)
    check(tl + tw <= kl, "skill bar clears Hearth & Kettle title on the left")
    check(kl + kw <= bl - 10, "skill bar clears Blizzard UI button on the right")
    check(cb + ch <= kb and cb + ch <= vb - 6, "skill bar sits cleanly above the campfire & supplies strip")
    check(math.abs((vb + vh / 2) - (bb + bh / 2)) <= 1, "skill bar bezel aligns vertically with header buttons")
  end
  local pt, relTo, relPt = w.skillBar:GetPoint(1)
  check(pt == "RIGHT" and relTo == w.blizzardBtn and relPt == "LEFT", "CookingUI skillBar anchored inline RIGHT -> blizzardBtn LEFT")
  check(w.skillText:GetText() == "300 / 300", "CookingUI cartouche shows '300 / 300', got " .. tostring(w.skillText:GetText()))
  check(w.blizzardBtn:GetWidth() == 22 and w.blizzardBtn:GetHeight() == 22 and w.blizzardBtn.iconTex ~= nil,
    "CookingUI uses condensed 22x22 icon-only Blizzard UI button")

  local fl = FakeGame.rect(c, w.frame)
  local ll, _, lw = FakeGame.rect(c, w.leftList)
  local rl, _, rw = FakeGame.rect(c, w.detail)
  check((ll - fl) >= COOK.SAFE_L - 0.5 and (rl + rw - fl) <= COOK.SAFE_R + 0.5, "CookingUI sculpted wells sit cleanly inside SAFE_L..SAFE_R")
  check((rl - (ll + lw)) >= 10, "CookingUI has clean >= 10px gutter between sculpted panes")
  local _, _, _, _, titleY = w.titleText:GetPoint(1)
  local _, _, _, _, closeY = w.closeBtn:GetPoint(1)
  check((titleY or 0) <= -46 and (closeY or 0) <= -34, "CookingUI title & close button sit cleanly below top rail")
  local sl, _, sw = FakeGame.rect(c, w.search)
  local pl = FakeGame.rect(c, w.pills.ready)
  local al, _, aw_ = FakeGame.rect(c, w.pills.all)
  check(math.abs((sl - ll) - 12) < 0.5 and math.abs((ll + lw - (sl + sw)) - 12) < 0.5,
    "CookingUI leftList Search keeps symmetric 12px inner margins")
  check(math.abs((pl - ll) - 12) < 0.5 and math.abs((ll + lw - (al + aw_)) - 12) < 0.5,
    "CookingUI leftList filter pills keep symmetric 12px inner margins")

  check(w.leftScroll ~= nil and w.leftScroll._ffScrollSkin ~= nil and w.leftScroll:IsShown(), "CookingUI gold scrollbar visible when 10 > 6 recipes")
  local r1l, _, r1w = FakeGame.rect(c, w.recipeRows[1])
  local sbl = FakeGame.rect(c, w.leftScroll)
  check((r1l + r1w) <= sbl - 1, "CookingUI recipe rows strictly clear scrollbar")

  c.closeTradeSkill()
  run(0.05)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "CookingUI R2 verification clean")
end

-- ============================================================================
-- 14. Campfire Recipe Copy (Basic Campfire & Campfire Kit vs Normal Food)
-- ============================================================================
do
  local campBags = {
    [0] = {
      { id = 4471, count = 5 }, -- Simple Wood
      { id = 4470, count = 1 }, -- Flint and Tinder
      { id = 2672, count = 8 }, -- Stringy Wolf Meat
      { id = 2678, count = 8 }, -- Mild Spices
    },
  }
  local c = mkClient({ bags = campBags })
  local COOK = c.ns.cookingUI
  local campList = {
    { name = "Classic Cooking", diff = "header", isExpanded = true },
    {
      id = 818, name = "Basic Campfire", diff = "trivial",
      reagents = { { id = 4471, count = 1 } },
    },
    {
      id = 279960, name = "Basic Campfire Kit", item = 279960, diff = "easy",
      reagents = { { id = 4471, count = 1 } },
    },
    {
      id = 2538, name = "Spiced Wolf Meat", item = 2680, diff = "trivial",
      desc = "Restores 61 health over 18 sec.",
      reagents = { { id = 2672, count = 1 }, { id = 2678, count = 1 } },
    },
    {
      id = 99950, name = "Plain Hearth Bread", diff = "trivial",
      reagents = { { id = 2678, count = 1 } },
    },
  }
  c.openTradeSkill({ prof = "Cooking", skill = 285, max = 300, list = campList })
  run(0.1)
  local w = COOK.window
  FakeGame.click(c, w.pills.all)

  local function selectRecipeByName(target)
    for i = 1, COOK.LIST_ROWS do
      local row = w.recipeRows[i]
      if row and row.recipe and row.recipe.name == target then
        FakeGame.click(c, row)
        return row
      end
    end
    error("Recipe row not found: " .. tostring(target))
  end

  local function readTooltip(btn)
    local onEnter = btn:GetScript("OnEnter")
    check(type(onEnter) == "function", "Button must have OnEnter tooltip")
    onEnter(btn)
    local tt = c.env.GameTooltip
    local head = tostring(tt._text or "")
    local body = table.concat(tt._lines or {}, "\n")
    local onLeave = btn:GetScript("OnLeave")
    if onLeave then onLeave(btn) end
    return head, body
  end

  -- A) Basic Campfire selected (avail = 5)
  local campRow = selectRecipeByName("Basic Campfire")
  check(w.selected and w.selected.name == "Basic Campfire", "Basic Campfire selected")
  check(w.selected.buffNote == "Cooking fire",
    "Basic Campfire buffNote must be 'Cooking fire', got " .. tostring(w.selected.buffNote))
  check(w.activeNote:GetText() == "Cooking fire" and w.activeNote:GetText() ~= "Cooked dish",
    "Basic Campfire activeNote must say 'Cooking fire', got " .. tostring(w.activeNote:GetText()))
  check(campRow.sub:GetText() == "Cooking fire",
    "Basic Campfire list row subtext must say 'Cooking fire', got " .. tostring(campRow.sub:GetText()))
  check(w.canCookText:GetText() == "Can light: 5",
    "Basic Campfire canCookText must be 'Can light: 5', got " .. tostring(w.canCookText:GetText()))
  check(not tostring(w.canCookText:GetText()):find("Can cook", 1, true),
    "Basic Campfire canCookText must not say 'Can cook'")
  check(w.cookOneBtn.labelText:GetText() == "Light Campfire",
    "Basic Campfire primary button must say 'Light Campfire', got " .. tostring(w.cookOneBtn.labelText:GetText()))
  check(not tostring(w.cookOneBtn.labelText:GetText()):find("Cook", 1, true),
    "Basic Campfire primary button must not contain 'Cook'")
  check(w.cookAllBtn.labelText:GetText() == "Light All (5)",
    "Basic Campfire secondary button must say 'Light All (5)', got " .. tostring(w.cookAllBtn.labelText:GetText()))
  check(not tostring(w.cookAllBtn.labelText:GetText()):find("Cook", 1, true),
    "Basic Campfire secondary button must not contain 'Cook'")

  -- Stepper qty > 1 on Basic Campfire -> "Light 3"
  FakeGame.click(c, w.qtyPlusBtn)
  FakeGame.click(c, w.qtyPlusBtn)
  check(w.qty == 3 and w.cookOneBtn.labelText:GetText() == "Light 3",
    "Basic Campfire qty 3 button must say 'Light 3', got " .. tostring(w.cookOneBtn.labelText:GetText()))
  FakeGame.click(c, w.qtyMinusBtn)
  FakeGame.click(c, w.qtyMinusBtn)
  check(w.qty == 1 and w.cookOneBtn.labelText:GetText() == "Light Campfire",
    "Basic Campfire qty 1 restores 'Light Campfire'")

  -- Hover tooltips on Basic Campfire never mention Cook / dish
  local oneHead, oneBody = readTooltip(w.cookOneBtn)
  check(not oneHead:lower():find("cook", 1, true) and not oneBody:lower():find("dish", 1, true),
    "Basic Campfire primary tooltip must not say cook/dish, got: " .. oneHead .. " / " .. oneBody)
  local allHead, allBody = readTooltip(w.cookAllBtn)
  check(not allHead:lower():find("cook", 1, true) and not allBody:lower():find("dish", 1, true),
    "Basic Campfire secondary tooltip must not say cook/dish, got: " .. allHead .. " / " .. allBody)

  -- Cast bar during Basic Campfire cast -> "Lighting Basic Campfire..." (never "Simmering")
  c.casting = { name = "Basic Campfire", startTimeMS = now * 1000, endTimeMS = (now + 2.5) * 1000, isTradeSkill = true }
  c.fire("UNIT_SPELLCAST_START", "player", "camp-cast-1", 818)
  COOK.stepAnim(0.4)
  local campCastTxt = tostring(w.castText:GetText() or "")
  check(campCastTxt:find("Lighting Basic Campfire...", 1, true) ~= nil,
    "Basic Campfire cast bar must say 'Lighting Basic Campfire...', got: " .. campCastTxt)
  check(not campCastTxt:find("Simmering", 1, true),
    "Basic Campfire cast bar must NOT say 'Simmering', got: " .. campCastTxt)

  -- Completing Basic Campfire: does NOT increment sessionCooked & toast says "Lit Basic Campfire"
  c.casting = nil
  c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "camp-cast-1", 818)
  check((COOK.sessionCooked or 0) == 0,
    "Lighting Basic Campfire must NOT increment sessionCooked, got " .. tostring(COOK.sessionCooked))
  check(tostring(w.sessionText:GetText()):find("0 dishes", 1, true) ~= nil,
    "Footer must stay '0 dishes' after lighting Basic Campfire, got " .. tostring(w.sessionText:GetText()))
  check(tostring(w.toastText:GetText()) == "Lit Basic Campfire",
    "Basic Campfire toast must read 'Lit Basic Campfire', got " .. tostring(w.toastText:GetText()))
  for _ = 1, 40 do COOK.stepAnim(0.05) end

  -- B) Campfire Kit recipe -> Campfire kit / Can make / Make 1 / Make All / Making ...
  selectRecipeByName("Basic Campfire Kit")
  check(w.selected.buffNote == "Campfire kit",
    "Campfire kit buffNote must be 'Campfire kit', got " .. tostring(w.selected.buffNote))
  check(w.canCookText:GetText() == "Can make: 5",
    "Campfire kit canCookText must be 'Can make: 5', got " .. tostring(w.canCookText:GetText()))
  check(w.cookOneBtn.labelText:GetText() == "Make 1",
    "Campfire kit primary button must say 'Make 1', got " .. tostring(w.cookOneBtn.labelText:GetText()))
  check(w.cookAllBtn.labelText:GetText() == "Make All (5)",
    "Campfire kit secondary button must say 'Make All (5)', got " .. tostring(w.cookAllBtn.labelText:GetText()))
  c.casting = { name = "Basic Campfire Kit", startTimeMS = now * 1000, endTimeMS = (now + 2.0) * 1000, isTradeSkill = true }
  c.fire("UNIT_SPELLCAST_START", "player", "kit-cast-1", 279960)
  COOK.stepAnim(0.3)
  check(tostring(w.castText:GetText() or ""):find("Making Basic Campfire Kit...", 1, true) ~= nil,
    "Campfire kit cast bar must say 'Making Basic Campfire Kit...', got: " .. tostring(w.castText:GetText()))
  c.casting = nil
  c.fire("UNIT_SPELLCAST_STOP", "player", "kit-cast-1", 279960)

  -- C) Selecting a normal food recipe right after restores Cook / Can cook / Simmering / Cooked dish
  selectRecipeByName("Plain Hearth Bread")
  check(w.selected.buffNote == "Cooked dish",
    "Normal dish with no desc/reqLv keeps 'Cooked dish', got " .. tostring(w.selected.buffNote))

  selectRecipeByName("Spiced Wolf Meat")
  check(w.canCookText:GetText() == "Can cook: 8",
    "Normal food restores 'Can cook: 8', got " .. tostring(w.canCookText:GetText()))
  check(w.cookOneBtn.labelText:GetText() == "Cook 1",
    "Normal food restores 'Cook 1', got " .. tostring(w.cookOneBtn.labelText:GetText()))
  check(w.cookAllBtn.labelText:GetText() == "Cook All (8)",
    "Normal food restores 'Cook All (8)', got " .. tostring(w.cookAllBtn.labelText:GetText()))
  local foodOneHead, foodOneBody = readTooltip(w.cookOneBtn)
  check(foodOneHead == "Cook selected quantity" and foodOneBody:find("dish", 1, true) ~= nil,
    "Normal food restores primary Cook tooltip, got: " .. foodOneHead .. " / " .. foodOneBody)
  local foodAllHead = readTooltip(w.cookAllBtn)
  check(foodAllHead == "Cook All", "Normal food restores Cook All tooltip, got: " .. foodAllHead)

  c.casting = { name = "Spiced Wolf Meat", startTimeMS = now * 1000, endTimeMS = (now + 2.0) * 1000, isTradeSkill = true }
  c.fire("UNIT_SPELLCAST_START", "player", "food-cast-1", 2538)
  COOK.stepAnim(0.3)
  check(tostring(w.castText:GetText() or ""):find("Simmering Spiced Wolf Meat...", 1, true) ~= nil,
    "Normal food cast bar restores 'Simmering Spiced Wolf Meat...', got " .. tostring(w.castText:GetText()))
  c.casting = nil
  c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "food-cast-1", 2538)
  check(COOK.sessionCooked == 1, "Normal food still increments sessionCooked to 1, got " .. tostring(COOK.sessionCooked))
  check(tostring(w.toastText:GetText()) == "+1 Spiced Wolf Meat",
    "Normal food toast keeps '+1 Spiced Wolf Meat', got " .. tostring(w.toastText:GetText()))
  for _ = 1, 40 do COOK.stepAnim(0.05) end

  -- D) Missing supplies on Basic Campfire -> Light All (no Cook) & non-cooking idle text
  c.opts.bags = { [0] = {} }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.1)
  selectRecipeByName("Basic Campfire")
  check(w.cookAllBtn.labelText:GetText() == "Light All",
    "Unavailable Basic Campfire secondary button must say 'Light All', got " .. tostring(w.cookAllBtn.labelText:GetText()))
  check(not tostring(w.castText:GetText() or ""):lower():find("cooking", 1, true),
    "Unavailable Basic Campfire idle cast bar must not say 'cooking', got: " .. tostring(w.castText:GetText()))

  c.closeTradeSkill()
  run(0.05)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "Campfire recipe copy test clean")
end

-- ---------------------------------------- skill-up chevrons and coloured names --
-- (FakeGame.checkSkillUps: each row's chevrons, its name's colour, and nothing overlapping)
for _, noAtlas in ipairs({ false, true }) do
  local c = mkClient({ noAtlas = noAtlas })
  local COOK = c.ns.cookingUI
  for _, have in ipairs({ true, false }) do
    local list = {}
    for i, d in ipairs({ "optimal", "medium", "easy", "trivial" }) do
      list[i] = { id = 99100 + i, name = "Supper, " .. d, item = 13931, diff = d,
        reagents = { { id = have and 3713 or 20424, count = 1 } } }
    end
    c.openTradeSkill({ prof = "Cooking", skill = 285, max = 300, list = list })
    run(0.2)
    FakeGame.click(c, COOK.window.pills.all)
    local seen = FakeGame.checkSkillUps(c, COOK.window.recipeRows, "diff", noAtlas)
    for _, d in ipairs({ "optimal", "medium", "easy", "trivial" }) do
      check(seen[d .. (have and "+" or "-")], "a " .. d .. " recipe was on the list, mats " .. tostring(have))
    end
    c.closeTradeSkill()
    run(0.1)
  end
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "chevrons: clean")
end

-- A skill-up while it's up (counted at once, with a flash; none on opening), a batch's words once, and the opening
-- animation only from the T pie.
do
  local c = mkClient({ modernTradeSkill = true })
  local M, BS, wheel = c.ns.cookingUI, c.ns.btnSkin, c.ns.rpWheel
  local played, flashes = 0, 0
  local anim, flash = BS.playOpenAnim, BS.flashSkillBar
  BS.playOpenAnim = function(...) played = played + 1 return anim(...) end
  BS.flashSkillBar = function(...) flashes = flashes + 1 return flash(...) end
  local ts = { prof = "Cooking", skill = 82, max = 150, list = { { id = 99201, name = "Quick Supper", item = 13931, skillType = "optimal", diff = "optimal",
    numAvailable = 3, reagents = { { id = 3713, count = 1 } } } } }
  local function open(pie, want, what)
    wheel.isOpen = pie
    c.openTradeSkill(ts)
    wheel.isOpen = false
    run(0.05)
    check(M.isOpen() and played == want, what .. ": " .. played .. " openings played")
    if not pie then check(M.window.frame:GetAlpha() == 1 and M.window.frame:GetScale() == 1, what .. ": there at once") end
    run(0.5)
  end
  open(true, 1, "the pie")
  c.closeTradeSkill()
  run(0.2)
  open(false, 1, "K")
  local w = M.window
  check(w.skillText:GetText() == "82 / 150" and flashes == 0, "82, no flash on opening")
  for i, ev in ipairs({ "SKILL_LINES_CHANGED", "TRADE_SKILL_LIST_UPDATE", "CHAT_MSG_SKILL", "TRADE_SKILL_DATA_SOURCE_CHANGED" }) do
    ts.skill = 82 + i
    c.fire(ev)
    run(0.2)
    check(w.skillText:GetText() == ts.skill .. " / 150" and flashes == i, ev .. ": " .. w.skillText:GetText() .. ", " .. flashes .. " flashes")
    check(w.skillFill:GetWidth() == math.floor(332 * ts.skill / 150 + 0.5), ev .. ": the bar as far")
  end
  for _ = 1, 30 do FakeGame.update(c, 0.05) end
  check(w.skillBar:GetScript("OnUpdate") == nil, "nothing left running")
  -- a batch: its words in the bar, the session's under it
  w.batch = { total = 3, done = 0, active = true, castDur = 3, recipeName = "Quick Supper" }
  c.casting = { name = "Quick Supper", text = "Quick Supper", startTimeMS = now * 1000, endTimeMS = (now + 3) * 1000, spellId = 99201 }
  c.fire("UNIT_SPELLCAST_START", "player", "b1", 99201)
  M.drawWindow()
  check(tostring(w.castText:GetText()):find("1/3 - ", 1, true), "the batch in the bar: " .. tostring(w.castText:GetText()))
  check(tostring(w.sessionText:GetText()):find("this session: 0", 1, true), "the session under it: " .. tostring(w.sessionText:GetText()))
  c.casting = nil
  c.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "b1", 99201)
  c.closeTradeSkill()
  run(0.2)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "skill-up and opening: clean")
end

-- ============================================================ RC25 Audit & Flow Fixes ==
do
  local c = mkClient({
    skills = { { name = "Secondary Skills", header = true }, { name = "Cooking", rank = 245, max = 300, id = 185 } },
  })
  local COOK = c.ns.cookingUI
  local BS = c.ns.btnSkin

  -- P1-1: Standalone / dead-browse Cooking skill bar falls back to BS.skillRank("Cooking", 2550)
  c.env.UnitIsDeadOrGhost = function() return false end
  COOK.open()
  check(COOK.window.skillText:GetText() == "245 / 300",
    "P1-1: standalone Cooking skill bar shows real rank via BS.skillRank fallback, got: " .. tostring(COOK.window.skillText:GetText()))

  -- P1-7 & P0-2: Basic Campfire secure overlay hides on PLAYER_DEAD and returns on PLAYER_ALIVE
  local campOv = BS.getSecureOverlay(COOK.window.campfireBtn)
  check(campOv and campOv:IsShown(), "P1-7: Campfire overlay shown while alive")
  c.env.UnitIsDeadOrGhost = function() return true end
  c.fire("PLAYER_DEAD")
  check(not campOv:IsShown() and not COOK.window.openPrompt:IsShown(),
    "P1-7 & P0-2: PLAYER_DEAD hides Campfire overlay and openPrompt live")
  c.env.UnitIsDeadOrGhost = function() return false end
  c.fire("PLAYER_ALIVE")
  check(campOv:IsShown() and COOK.window.openPrompt:IsShown(),
    "P1-7 & P0-2: PLAYER_ALIVE restores Campfire overlay and openPrompt live")

  -- P2-2: COOK.close(true) is silent
  local s0 = #c.sounds
  COOK.close(true)
  check(#c.sounds == s0, "P2-2: COOK.close(true) suppresses close sound")

  -- Task 1: TRADE_SKILL_UPDATE with TradeSkillFrame shown opens CookingUI when data arrives late
  c.env.TradeSkillFrame:Show()
  local origLine = c.env.GetTradeSkillLine
  c.env.GetTradeSkillLine = function() return "Cooking", 245, 300 end
  COOK.atCooking = false
  c.fire("TRADE_SKILL_UPDATE")
  run(0.1)
  check(COOK.isOpen() and COOK.atCooking, "Task 1: TRADE_SKILL_UPDATE with TradeSkillFrame shown opens CookingUI")
  c.env.GetTradeSkillLine = origLine
  c.closeTradeSkill()
  run(0.1)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "RC25 CookingUI fixes: clean")
end
