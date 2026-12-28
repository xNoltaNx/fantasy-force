-- FantasyForce First Aid UI ("Field Medic's Satchel") tests (run by kos.test.ts):
-- Covers all 4 bespoke 32-bit RGBA TGA headers, zero-taint TradeSkillFrame / ProfessionsFrame override
-- for First Aid ONLY (never Cooking/Alchemy/Enchanting), Load-On-Demand ADDON_LOADED race,
-- 1-click Blizzard UI fallback + reopen icon, ESC/X close without UISpecialFrames, live Cloth-in-Bags bar
-- & cloth chip jump, smart highest-level relevant recipe ranking (capped + leveling), filter pills + search,
-- Craft 1 / stepper / Craft All on both Classic DoTradeSkill and Retail/12.0 C_TradeSkillUI.CraftRecipe,
-- standalone /ffaid secure Open First Aid button, and pure-Lua OnUpdate mending animations with 0 idle CPU.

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
  -- Cloths
  [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01", stack = 20 },
  [4338]  = { name = "Mageweave Cloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_Mageweave_01", stack = 20 },
  [4306]  = { name = "Silk Cloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_Silk_01", stack = 20 },
  [2592]  = { name = "Wool Cloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_Wool_01", stack = 20 },
  [2589]  = { name = "Linen Cloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_Linen_01", stack = 20 },
  -- Venom sacs
  [19441] = { name = "Huge Venom Sac", quality = 1, icon = "Interface\\Icons\\INV_Misc_Organ_04", stack = 20 },
  [1288]  = { name = "Large Venom Sac", quality = 1, icon = "Interface\\Icons\\INV_Misc_Organ_04", stack = 20 },
  [1475]  = { name = "Small Venom Sac", quality = 1, icon = "Interface\\Icons\\INV_Misc_Organ_04", stack = 20 },
  -- Bandages & Anti-Venoms
  [14530] = { name = "Heavy Runecloth Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_12", stack = 20 },
  [14529] = { name = "Runecloth Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_11", stack = 20 },
  [19440] = { name = "Powerful Anti-Venom", quality = 1, icon = "Interface\\Icons\\INV_Drink_14", stack = 20 },
  [8545]  = { name = "Heavy Mageweave Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_20", stack = 20 },
  [8544]  = { name = "Mageweave Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_19", stack = 20 },
  [6453]  = { name = "Strong Anti-Venom", quality = 1, icon = "Interface\\Icons\\INV_Misc_Slime_01", stack = 20 },
  [6451]  = { name = "Heavy Silk Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_02", stack = 20 },
  [6450]  = { name = "Silk Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_01", stack = 20 },
  [3531]  = { name = "Heavy Wool Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_17", stack = 20 },
  [3530]  = { name = "Wool Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_14", stack = 20 },
  [6452]  = { name = "Anti-Venom", quality = 1, icon = "Interface\\Icons\\INV_Misc_Slime_01", stack = 20 },
  [2581]  = { name = "Heavy Linen Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_18", stack = 20 },
  [1251]  = { name = "Linen Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_15", stack = 20 },
}

local function makeFirstAidTS(skill, maxSkill)
  return {
    prof = "First Aid",
    skill = skill or 300,
    max = maxSkill or 300,
    list = {
      { name = "Bandages", skillType = "header" },
      { id = 3275,  name = "Linen Bandage", item = 1251, skillType = "trivial", reagents = { { id = 2589, count = 1 } } },
      { id = 3276,  name = "Heavy Linen Bandage", item = 2581, skillType = "trivial", reagents = { { id = 2589, count = 2 } } },
      { id = 3277,  name = "Wool Bandage", item = 3530, skillType = "trivial", reagents = { { id = 2592, count = 1 } } },
      { id = 3278,  name = "Heavy Wool Bandage", item = 3531, skillType = "trivial", reagents = { { id = 2592, count = 2 } } },
      { id = 7928,  name = "Silk Bandage", item = 6450, skillType = "trivial", reagents = { { id = 4306, count = 1 } } },
      { id = 7929,  name = "Heavy Silk Bandage", item = 6451, skillType = "easy", reagents = { { id = 4306, count = 2 } } },
      { id = 10840, name = "Mageweave Bandage", item = 8544, skillType = "medium", reagents = { { id = 4338, count = 1 } } },
      { id = 10841, name = "Heavy Mageweave Bandage", item = 8545, skillType = "medium", reagents = { { id = 4338, count = 2 } } },
      { id = 18629, name = "Runecloth Bandage", item = 14529, skillType = "easy", reagents = { { id = 14047, count = 1 } } },
      { id = 18630, name = "Heavy Runecloth Bandage", item = 14530, skillType = "optimal", reagents = { { id = 14047, count = 2 } } },
      { name = "Anti-Venoms", skillType = "header" },
      { id = 7934,  name = "Anti-Venom", item = 6452, skillType = "trivial", reagents = { { id = 1475, count = 1 } } },
      { id = 7935,  name = "Strong Anti-Venom", item = 6453, skillType = "trivial", reagents = { { id = 1288, count = 1 } } },
      { id = 23787, name = "Powerful Anti-Venom", item = 19440, skillType = "optimal", reagents = { { id = 19441, count = 1 } } },
    },
  }
end

local function makeClient(extra)
  extra = extra or {}
  local db = extra.db or {}
  local charDB = extra.charDB or {}
  local opts = {
    name = "Vexa Brewmoor",
    class = "MAGE",
    race = { "Troll", "Troll" },
    level = 60,
    guild = "Fantasy Force",
    sources = SOURCES,
    db = db,
    charDB = charDB,
    items = ITEMS,
    now = function() return now end,
    time = function() return now end,
    after = after,
    bags = extra.bags or {
      [0] = {
        { id = 14047, count = 20 },
        { id = 14047, count = 18 }, -- 38 Runecloth -> 19 Heavy Runecloth Bandage
        { id = 4338,  count = 14 }, -- 14 Mageweave -> 7 Heavy Mageweave
        { id = 4306,  count = 8 },  -- 8 Silk -> 4 Heavy Silk
        { id = 2592,  count = 6 },  -- 6 Wool -> 3 Heavy Wool
        { id = 19441, count = 3 },  -- 3 Huge Venom Sac -> 3 Powerful Anti-Venom
      },
    },
    delayTradeSkillUI = extra.delayTradeSkillUI,
    modernTradeSkill = extra.modernTradeSkill,
    delayProfessionsUI = extra.delayProfessionsUI,
    noAtlas = extra.noAtlas,
  }
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  run(0.2)
  return c
end

-- --------------------------------------------------- 1. Bespoke TGA header checks --
do
  local expectTgas = {
    ["AidBg.tga"]     = { w = 1024, h = 512 },
    ["AidSign.tga"]   = { w = 512,  h = 256 },
    ["AidCrest.tga"]  = { w = 128,  h = 128 },
    ["AidDangle.tga"] = { w = 256,  h = 256 },
  }
  for file, dim in pairs(expectTgas) do
    local info = MEDIA_TGA_INFO[file]
    check(info ~= nil, "missing TGA in Media/: " .. file)
    check(info.imgType == 2, file .. ": expected uncompressed imgType=2, got " .. tostring(info.imgType))
    check(info.width == dim.w and info.height == dim.h,
      file .. ": expected " .. dim.w .. "x" .. dim.h .. ", got " .. tostring(info.width) .. "x" .. tostring(info.height))
    check(info.bpp == 32, file .. ": expected 32-bit RGBA, got " .. tostring(info.bpp))
    check(info.desc == 0x08, file .. ": expected bottom-left descriptor 0x08, got " .. tostring(info.desc))
    check(info.size == 18 + dim.w * dim.h * 4, file .. ": unexpected byte size " .. tostring(info.size))
  end
end

-- ------------------------------------------- 2. Zero-taint First Aid ONLY override --
do
  local c = makeClient()
  local FA = c.ns.firstAidUI
  check(type(FA) == "table", "ns.firstAidUI must exist")
  check(FA.replacesFirstAid() == true, "replacesFirstAid defaults to true")

  -- Unrecognized professions (Skinning, Poison) must leave TradeSkillFrame untouched under UIParent;
  -- primary professions (Alchemy, Enchanting, Tailoring) must NEVER open Field Medic's Satchel!
  for _, prof in ipairs({ "Skinning", "Poison" }) do
    c.openTradeSkill({
      prof = prof,
      skill = 300,
      max = 300,
      list = { { id = 999, name = prof .. " Recipe", skillType = "optimal", reagents = {} } },
    })
    run(0.1)
    check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, prof .. " must leave TradeSkillFrame parent on UIParent")
    check(c.env.TradeSkillFrame:IsVisible() == true, prof .. " must keep TradeSkillFrame visible")
    check(not FA.isOpen(), prof .. " must NOT open Field Medic's Satchel")
    c.closeTradeSkill()
    run(0.05)
  end
  for _, prof in ipairs({ "Alchemy", "Enchanting", "Tailoring" }) do
    c.openTradeSkill({
      prof = prof,
      skill = 300,
      max = 300,
      list = { { id = 999, name = prof .. " Recipe", skillType = "optimal", reagents = {} } },
    })
    run(0.1)
    check(not FA.isOpen(), prof .. " must NOT open Field Medic's Satchel")
    check(not FA.isHidden(c.env.TradeSkillFrame), "FirstAidUI must NOT hide TradeSkillFrame for " .. prof)
    c.closeTradeSkill()
    run(0.05)
  end

  -- Opening First Aid out of combat hides TradeSkillFrame via hiddenHost and opens Field Medic's Satchel
  c.openTradeSkill(makeFirstAidTS(300, 300))
  run(0.1)
  check(FA.isOpen(), "First Aid opens Field Medic's Satchel")
  check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent and c.env.TradeSkillFrame:GetAlpha() == 0, "TradeSkillFrame stays on UIParent at alpha 0")
  check(FA.isHidden(c.env.TradeSkillFrame) and c.env.TradeSkillFrame:GetAlpha() == 0 and c.env.TradeSkillFrame:IsVisible() == true, "TradeSkillFrame hidden off-screen at alpha 0 without firing OnHide")
  check(#c.env.UISpecialFrames == 0, "never touches UISpecialFrames")
  check(#FakeGame.tainted(c) == 0, "zero taint on First Aid override: " .. tostring(FakeGame.tainted(c)[1]))
  check(#c.blocked == 0, "zero blocked actions")

  -- Switching directly from First Aid to an unrecognized profession restores TradeSkillFrame and closes Field Medic's Satchel
  c.openTradeSkill({
    prof = "Skinning",
    skill = 300,
    max = 300,
    list = { { id = 888, name = "Thick Hide", skillType = "optimal", reagents = {} } },
  })
  run(0.1)
  check(not FA.isOpen(), "switching to Skinning closes Field Medic's Satchel")
  check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, "switching to Skinning restores TradeSkillFrame parent")
  check(c.env.TradeSkillFrame:IsVisible() == true, "Skinning TradeSkillFrame is visible")

  -- Re-open First Aid, test 1-click Blizzard UI fallback + reopen icon
  c.openTradeSkill(makeFirstAidTS(300, 300))
  run(0.1)
  check(FA.isOpen() and shown(FA.window.blizzardBtn), "Blizzard UI button visible in header")
  FakeGame.click(c, FA.window.blizzardBtn)
  run(0.05)
  check(not FA.isOpen(), "Blizzard UI fallback hides Field Medic's Satchel")
  check(c.tradeSkillOpen == true, "Blizzard UI fallback keeps trade skill session open")
  check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, "Blizzard UI fallback restores TradeSkillFrame parent")
  check(c.env.TradeSkillFrame:IsVisible() == true, "TradeSkillFrame is visible again")
  check(FA.reopenIcon and shown(FA.reopenIcon), "reopen icon shown beside TradeSkillFrame")

  -- Clicking reopen icon pops back into Field Medic's Satchel
  FakeGame.click(c, FA.reopenIcon)
  run(0.05)
  check(FA.isOpen(), "reopen icon opens Field Medic's Satchel again")
  check(FA.isHidden(c.env.TradeSkillFrame) and c.env.TradeSkillFrame:GetAlpha() == 0, "reopen icon hides TradeSkillFrame again")
  check(not shown(FA.reopenIcon), "reopen icon hidden when Satchel is open")

  -- ESC closes cleanly without UISpecialFrames and closes the trade skill session
  FakeGame.pressEscape(c)
  run(0.05)
  check(not FA.isOpen(), "ESC closes Field Medic's Satchel")
  check(c.tradeSkillOpen == false, "ESC closes trade skill session")
  check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, "ESC restores TradeSkillFrame parent")
  check(#c.env.UISpecialFrames == 0, "ESC never touches UISpecialFrames")

  -- X button also closes cleanly and closes session
  c.openTradeSkill(makeFirstAidTS(300, 300))
  run(0.1)
  check(FA.isOpen(), "reopened First Aid")
  FakeGame.click(c, FA.window.closeBtn)
  run(0.05)
  check(not FA.isOpen(), "X closes Field Medic's Satchel")
  check(c.tradeSkillOpen == false, "X closes trade skill session")
  check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, "X restores TradeSkillFrame parent")

  -- Live setReplacesFirstAid toggle
  c.openTradeSkill(makeFirstAidTS(300, 300))
  run(0.1)
  FA.setReplacesFirstAid(false)
  check(FA.replacesFirstAid() == false, "replacesFirstAid persisted false")
  check(c.env.FantasyForceCharDB.firstAidUiReplace == false, "persisted in FantasyForceCharDB.firstAidUiReplace")
  check(not FA.isOpen(), "turning off closes Satchel live")
  check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, "turning off restores TradeSkillFrame live")
  FA.setReplacesFirstAid(true)
  check(FA.replacesFirstAid() == true, "replacesFirstAid back to true")
  check(FA.isOpen(), "turning back on reopens Satchel live")
  check(FA.isHidden(c.env.TradeSkillFrame) and c.env.TradeSkillFrame:GetAlpha() == 0, "turning back on hides TradeSkillFrame live")

  check(#FakeGame.tainted(c) == 0, "zero taint across full override lifecycle")
  check(#c.blocked == 0, "zero blocked actions")
end

-- ------------------------------------------- 3. Load-On-Demand ADDON_LOADED race --
do
  local c = makeClient({ delayTradeSkillUI = true })
  local FA = c.ns.firstAidUI
  check(c.env.TradeSkillFrame == nil, "TradeSkillFrame not loaded yet")
  c.openTradeSkill(makeFirstAidTS(300, 300))
  run(0.05)
  check(FA.isOpen(), "Satchel opens even before Blizzard_TradeSkillUI loads")
  c.loadTradeSkillUI(false)
  c.env.TradeSkillFrame:Show()
  run(0.1)
  check(FA.isHidden(c.env.TradeSkillFrame) and c.env.TradeSkillFrame:GetAlpha() == 0, "ADDON_LOADED hides late-loaded TradeSkillFrame at alpha 0")
  check(FA.isHidden(c.env.TradeSkillFrame) and c.env.TradeSkillFrame:GetAlpha() == 0, "late-loaded TradeSkillFrame hidden off-screen at alpha 0")
  check(#FakeGame.tainted(c) == 0, "zero taint on Load-On-Demand race")
end

-- ---------------------- 4. Live Cloth-in-Bags Strip, Smart Sort, Filters & Search --
do
  local c = makeClient()
  local FA = c.ns.firstAidUI
  c.openTradeSkill(makeFirstAidTS(300, 300))
  run(0.1)
  local w = FA.window

  -- Live Cloth-in-Bags strip counts (Runecloth=38, Mageweave=14, Silk=8, Wool=6, Linen=0)
  local counts = FA.clothCounts()
  check(counts[14047] == 38, "Runecloth count = 38, got " .. tostring(counts[14047]))
  check(counts[4338] == 14, "Mageweave count = 14, got " .. tostring(counts[4338]))
  check(counts[4306] == 8, "Silk count = 8, got " .. tostring(counts[4306]))
  check(counts[2592] == 6, "Wool count = 6, got " .. tostring(counts[2592]))
  check(counts[2589] == 0, "Linen count = 0, got " .. tostring(counts[2589]))

  -- Smart ranking at 300/300: Heavy Runecloth Bandage #1, Powerful Anti-Venom #2, Runecloth Bandage #3, Heavy Mageweave #4
  check(w.filter == "ready", "defaults to Ready filter when craftables exist")
  check(#w.visibleRecipes >= 5, "Ready filter shows craftable recipes")
  check(w.visibleRecipes[1].name == "Heavy Runecloth Bandage",
    "top recipe at 300/300 must be Heavy Runecloth Bandage, got " .. tostring(w.visibleRecipes[1].name))
  check(w.visibleRecipes[2].name == "Powerful Anti-Venom",
    "second recipe at 300/300 must be Powerful Anti-Venom, got " .. tostring(w.visibleRecipes[2].name))
  check(w.visibleRecipes[3].name == "Runecloth Bandage",
    "third recipe at 300/300 must be Runecloth Bandage, got " .. tostring(w.visibleRecipes[3].name))
  check(w.selectedRecipe and w.selectedRecipe.name == "Heavy Runecloth Bandage", "auto-selects #1 recipe")

  -- Cloth chip click jumps straight to highest bandage for that cloth (e.g. Silk -> Heavy Silk Bandage)
  local silkChip
  for _, chip in ipairs(w.clothChips) do
    if chip.clothId == 4306 then silkChip = chip end
  end
  check(silkChip ~= nil, "Silk cloth chip exists")
  FakeGame.click(c, silkChip)
  check(w.selectedRecipe and w.selectedRecipe.name == "Heavy Silk Bandage",
    "clicking Silk chip jumps to Heavy Silk Bandage, got " .. tostring(w.selectedRecipe and w.selectedRecipe.name))

  -- Clicking Linen chip (0 count) switches to All so Heavy Linen Bandage can be selected!
  local linenChip
  for _, chip in ipairs(w.clothChips) do
    if chip.clothId == 2589 then linenChip = chip end
  end
  FakeGame.click(c, linenChip)
  check(w.filter == "all", "clicking 0-count cloth chip switches to All so its bandage is shown")
  check(w.selectedRecipe and w.selectedRecipe.name == "Heavy Linen Bandage",
    "clicking Linen chip jumps to Heavy Linen Bandage, got " .. tostring(w.selectedRecipe and w.selectedRecipe.name))

  -- Filter pills: Skill-Ups, Bandages, All, Ready
  FakeGame.click(c, w.filterBtns.skillups)
  check(w.filter == "skillups", "Skill-Ups filter active")
  for _, r in ipairs(w.visibleRecipes) do
    check(r.skillType == "optimal" or r.skillType == "medium" or r.skillType == "easy",
      "Skill-Ups filter only includes skill-up recipes, saw " .. tostring(r.skillType))
  end

  FakeGame.click(c, w.filterBtns.bandages)
  check(w.filter == "bandages", "Bandages filter active")
  for _, r in ipairs(w.visibleRecipes) do
    check(r.isBandage == true, "Bandages filter only includes bandages, saw " .. tostring(r.name))
  end

  -- Search box narrows live
  FakeGame.click(c, w.filterBtns.all)
  w.search:Type("anti-venom")
  check(#w.visibleRecipes == 3, "search 'anti-venom' matches 3 anti-venoms, got " .. #w.visibleRecipes)
  w.search:Type("")

  -- Leveling priority (265/300): skill-ups rank above higher-tier trivial craftables
  local lvlTs = {
    prof = "First Aid",
    skill = 265,
    max = 300,
    list = {
      { id = 18629, name = "Runecloth Bandage", item = 14529, skillType = "trivial", reagents = { { id = 14047, count = 1 } } },
      { id = 10841, name = "Heavy Mageweave Bandage", item = 8545, skillType = "optimal", reagents = { { id = 4338, count = 2 } } },
      { id = 7929,  name = "Heavy Silk Bandage", item = 6451, skillType = "easy", reagents = { { id = 4306, count = 2 } } },
    },
  }
  c.openTradeSkill(lvlTs)
  run(0.1)
  check(w.visibleRecipes[1].name == "Heavy Mageweave Bandage",
    "while leveling (265/300), optimal skill-up ranks #1 over trivial Runecloth, got " .. tostring(w.visibleRecipes[1].name))
  check(w.visibleRecipes[2].name == "Heavy Silk Bandage",
    "while leveling, easy skill-up ranks #2 over trivial Runecloth, got " .. tostring(w.visibleRecipes[2].name))
end

-- ------------------------- 5. Craft 1, Stepper & Craft All (Classic + Retail 12.0) --
do
  -- Classic DoTradeSkill
  local c = makeClient()
  local FA = c.ns.firstAidUI
  c.openTradeSkill(makeFirstAidTS(300, 300))
  run(0.1)
  local w = FA.window
  check(w.selectedRecipe.name == "Heavy Runecloth Bandage", "Heavy Runecloth Bandage selected")
  local wantIndex = w.selectedRecipe.index
  check(wantIndex == 11, "exact Classic TradeSkill index = 11, got " .. tostring(wantIndex))

  -- Craft 1
  FakeGame.click(c, w.craftOneBtn)
  check(#c.tradeSkillCrafts == 1, "Craft 1 invoked DoTradeSkill")
  check(c.tradeSkillCrafts[1].api == "classic" and c.tradeSkillCrafts[1].index == wantIndex and c.tradeSkillCrafts[1].count == 1,
    "Craft 1 called DoTradeSkill(11, 1)")

  -- Stepper +2 -> qty 3 -> Craft 3
  FakeGame.click(c, w.qtyPlusBtn)
  FakeGame.click(c, w.qtyPlusBtn)
  check(w.craftQty == 3, "stepper increased craftQty to 3")
  FakeGame.click(c, w.craftOneBtn)
  check(c.tradeSkillCrafts[2].index == wantIndex and c.tradeSkillCrafts[2].count == 3,
    "Craft button used stepped qty 3")

  -- Craft All -> count = 19 (38 Runecloth / 2)
  FakeGame.click(c, w.craftAllBtn)
  check(c.tradeSkillCrafts[3].index == wantIndex and c.tradeSkillCrafts[3].count == 19,
    "Craft All called DoTradeSkill(11, 19), got " .. tostring(c.tradeSkillCrafts[3].count))

  -- Retail / 12.0 C_TradeSkillUI.CraftRecipe + ProfessionsFrame override
  local c12 = makeClient({ modernTradeSkill = true })
  local FA12 = c12.ns.firstAidUI
  c12.openTradeSkill(makeFirstAidTS(300, 300))
  run(0.1)
  check(FA12.isOpen(), "12.0 First Aid opens Field Medic's Satchel")
  check(FA12.isHidden(c12.env.ProfessionsFrame) and c12.env.ProfessionsFrame:GetAlpha() == 0, "12.0 hides ProfessionsFrame at alpha 0 for First Aid")
  check(FA12.window.selectedRecipe.name == "Heavy Runecloth Bandage", "12.0 selects Heavy Runecloth Bandage")
  FakeGame.click(c12, FA12.window.craftOneBtn)
  check(#c12.tradeSkillCrafts == 1 and c12.tradeSkillCrafts[1].api == "modern"
    and c12.tradeSkillCrafts[1].recipeID == 18630 and c12.tradeSkillCrafts[1].count == 1,
    "12.0 Craft 1 called C_TradeSkillUI.CraftRecipe(18630, 1)")
  FakeGame.click(c12, FA12.window.craftAllBtn)
  check(c12.tradeSkillCrafts[2].api == "modern" and c12.tradeSkillCrafts[2].recipeID == 18630
    and c12.tradeSkillCrafts[2].count == 19,
    "12.0 Craft All called C_TradeSkillUI.CraftRecipe(18630, 19)")
  check(#FakeGame.tainted(c12) == 0, "zero taint on 12.0 ProfessionsFrame override")
end

-- ---------------------------- 6. Standalone /ffaid + Pure-Lua Animations (0 idle CPU) --
do
  local c = makeClient()
  local FA = c.ns.firstAidUI
  -- /ffaid opens standalone before casting First Aid
  check(type(c.env.SlashCmdList["FANTASYFORCEFIRSTAID"]) == "function", "/ffaid slash registered")
  c.env.SlashCmdList["FANTASYFORCEFIRSTAID"]("")
  check(FA.isOpen(), "/ffaid opens Satchel even without open trade session")
  check(FA.window.openProfBtn and shown(FA.window.openProfBtn), "standalone mode shows secure Open First Aid button")
  check(FA.window.openProfBtn:GetAttribute("type") == "spell", "Open First Aid button is secure spell button")
  check(FA.window.openProfBtn:GetAttribute("spell") == "First Aid", "Open First Aid casts First Aid")
  -- Calling /ffaid again toggles closed
  c.env.SlashCmdList["FANTASYFORCEFIRSTAID"]("")
  check(not FA.isOpen(), "second /ffaid toggles closed")

  -- Open live First Aid session and verify animations
  c.openTradeSkill(makeFirstAidTS(300, 300))
  run(0.1)
  local w = FA.window
  -- Idle: 0 idle CPU!
  check(FA.animFrame:GetScript("OnUpdate") == nil, "idle Satchel has OnUpdate == nil (0 idle CPU)")

  -- Start crafting via UNIT_SPELLCAST_START
  c.casting = {
    name = "Heavy Runecloth Bandage",
    text = "Heavy Runecloth Bandage",
    startTimeMS = now * 1000,
    endTimeMS = (now + 2.0) * 1000,
    spellId = 18630,
  }
  c.fire("UNIT_SPELLCAST_START", "player", "cast-fa-1", 18630)
  check(FA.anim.crafting ~= nil, "UNIT_SPELLCAST_START activates crafting animation")
  check(FA.animFrame:GetScript("OnUpdate") ~= nil, "OnUpdate attached while crafting")

  FA.stepAnim(0.45)
  check(shown(w.crestGlow) and w.crestGlow:GetAlpha() > 0.1, "mending glow active behind AidCrest while crafting")
  check(shown(w.progressGlow) and w.progressGlow:GetAlpha() > 0.1, "mending glow active on craft progress bar")
  local anySpark = false
  for _, sp in ipairs(w.mendSparkles) do
    if shown(sp) and sp:GetAlpha() > 0.05 then anySpark = true end
  end
  check(anySpark, "mending sparkles orbiting while crafting")

  -- Complete craft via UNIT_SPELLCAST_SUCCEEDED
  c.casting = nil
  c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-fa-1", 18630)
  check(FA.sessionCrafted == 1, "sessionCrafted incremented to 1")
  check(FA.anim.iconPop ~= nil and FA.anim.toast ~= nil and FA.anim.crestPulse ~= nil
    and FA.anim.signBounce ~= nil and FA.anim.dangleBounce ~= nil,
    "crafted completion triggers icon pop, toast, crest pulse, sign & dangle bounce")

  FA.stepAnim(0.10)
  check(w.heroIconWrap:GetScale() > 1.05, "hero recipe icon springs > 1.05x on craft")
  check(shown(w.burstGlow) and w.burstGlow:GetAlpha() > 0.1, "mend burst glow visible")
  check(shown(w.burstRing) and w.burstRing:GetAlpha() > 0.1, "mend burst ring expanding")
  check(shown(w.craftToastWrap) and w.craftToastWrap:GetAlpha() > 0.1, "floating +1 toast visible")
  check(tostring(w.craftToast:GetText()):find("Heavy Runecloth Bandage", 1, true) ~= nil, "toast names crafted item")
  check(w.crestInner:GetScale() > 1.02, "AidCrest brass medallion pulses > 1.02x")

  -- Step until all animations settle -> OnUpdate cleared to nil (0 idle CPU!)
  for _ = 1, 20 do FA.stepAnim(0.1) end
  check(not FA.hasActiveAnim(), "all animations settled after 2.0s")
  check(FA.animFrame:GetScript("OnUpdate") == nil, "OnUpdate cleared to nil after settling (0 idle CPU)")
  check(math.abs(w.heroIconWrap:GetScale() - 1.0) < 0.001, "hero icon scale restored to 1.0")
  check(math.abs(w.crestInner:GetScale() - 1.0) < 0.001, "crest scale restored to 1.0")
  check(not shown(w.craftToastWrap), "toast hidden after fade-out")

  -- Combat guard: no SetParent blocked in combat
  c.closeTradeSkill()
  run(0.05)
  c.combat = true
  c.fire("PLAYER_REGEN_DISABLED")
  c.openTradeSkill(makeFirstAidTS(300, 300))
  run(0.05)
  check(#c.blocked == 0, "opening First Aid in combat causes zero blocked actions")
  c.combat = false
  c.fire("PLAYER_REGEN_ENABLED")
end


-- ---------------------------- 7. Build 41 Polish: 3-4 Reagent Overflow Fix, Wide Uncluttered List, Tall Hero Buttons & Uncached Reagent Resolver --
do
  local c = makeClient()
  local FA = c.ns.firstAidUI
  local BS = c.ns.btnSkin
  check(FA.MAX_REAGENTS == 4, "FA.MAX_REAGENTS bumped to 4 for multi-reagent WoW Forever recipes")

  c.opts.items[8925]  = { name = "Crystal Vial", quality = 1, icon = "Interface\\Icons\\INV_Potion_100" }
  c.opts.items[3713]  = { name = "Soothing Spices", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_07" }
  c.opts.items[13464] = { name = "Golden Sansam", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_SansamRoot" }
  c.opts.items[13446] = { name = "Major Healing Potion", quality = 1, icon = "Interface\\Icons\\INV_Potion_54" }

  c.openTradeSkill({
    prof = "First Aid",
    skill = 300,
    max = 300,
    list = {
      {
        id = 17556,
        name = "Major Healing Potion",
        item = 13446,
        skillType = "optimal",
        reagents = {
          { id = 8925,  count = 1 },
          { id = 3713,  count = 1 },
          { id = 13464, count = 2 },
          { id = 14047, count = 1 },
        },
      },
    },
  })
  run(0.35)
  local w = FA.window
  check(FA.isOpen(), "Field Medic's Satchel opened for 4-reagent recipe")
  check(w.leftW >= 290, "Left recipe list widened to >= 290px, got " .. tostring(w.leftW))
  check(w.craftOneBtn:GetHeight() == 38 and w.craftOneBtn._ffBtnSkin.hero == true, "First Aid Craft 1 is 38px hero")
  check(w.craftAllBtn:GetHeight() == 38 and w.craftAllBtn._ffBtnSkin.hero == true, "First Aid Craft All is 38px hero")
  check(w.openProfBtn:GetHeight() == 38 and w.openProfBtn._ffBtnSkin.hero == true, "Open First Aid is 38px hero")
  check(w.craftOneBtn.labelText._fontFile == BS.GAME_FONT, "First Aid hero buttons use crisp FRIZQT__.TTF font")

  -- All 4 reagents shown AND strictly bounded with >= 8px vertical clearance above Quantity & 38px hero buttons!
  for i = 1, 4 do
    check(w.reagentRows[i] and shown(w.reagentRows[i]), "Reagent row " .. i .. " visible")
  end
  local _, regBoxY = select(4, w.reagentBox:GetPoint(1))
  local regBoxBot = regBoxY - w.reagentBox:GetHeight()
  local _, r4Y = select(4, w.reagentRows[4]:GetPoint(1))
  local r4Bot = regBoxY + r4Y - w.reagentRows[4]:GetHeight()
  local _, ctrlY = select(4, w.ctrlBox:GetPoint(1))
  local ctrlBot = ctrlY - w.ctrlBox:GetHeight()
  local qtyBot = ctrlY - w.qtyRow:GetHeight()
  local btnTop = ctrlBot + w.craftOneBtn:GetHeight()
  local _, progY = select(4, w.progressTrack:GetPoint(1))
  check(r4Bot >= regBoxBot, "4th reagent fits cleanly inside reagentBox: " .. tostring(r4Bot) .. " >= " .. tostring(regBoxBot))
  check(regBoxBot >= ctrlY + 8, "reagentBox has >= 8px clear gap above Quantity row: " .. tostring(regBoxBot) .. " vs " .. tostring(ctrlY))
  check(qtyBot >= btnTop + 8, "Quantity row has >= 8px clear gap above 38px hero buttons: " .. tostring(qtyBot) .. " vs " .. tostring(btnTop))
  check(ctrlBot >= progY + 6, "38px hero buttons have >= 6px clear gap above mending progress bar: " .. tostring(ctrlBot) .. " vs " .. tostring(progY))

  -- Uncluttered Line 1: AD badge sits BOTTOMRIGHT on Line 2
  local adPt = w.recipeRows[1].adBadge:GetPoint(1)
  check(adPt == "BOTTOMRIGHT", "First Aid Trade Ad badge sits BOTTOMRIGHT on Line 2, got " .. tostring(adPt))

  -- Uncached reagent auto-load via GET_ITEM_INFO_RECEIVED
  local reqIds = {}
  c.env.C_Item = c.env.C_Item or {}
  c.env.C_Item.RequestLoadItemDataByID = function(id) reqIds[#reqIds + 1] = id end
  local origRegLink = c.env.GetTradeSkillReagentItemLink
  c.env.GetTradeSkillReagentItemLink = function(i, j)
    return origRegLink(i, j) or "|cffffffff|Hitem:88603::::|h[]|h|r"
  end
  c.openTradeSkill({
    prof = "First Aid",
    skill = 300,
    max = 300,
    list = {
      { id = 99701, name = "Battlefield Poultice", skillType = "optimal", reagents = { { id = 88603, count = 2 } } },
    },
  })
  run(0.10)
  check(w.reagentRows[1].name:GetText() == "Reagent 1", "uncached First Aid reagent initially falls back to Reagent 1, got " .. tostring(w.reagentRows[1].name:GetText()))
  c.opts.items[88603] = { name = "Wild Steelbloom", quality = 1, icon = "Interface\\Icons\\INV_Misc_Flower_01" }
  c.fire("GET_ITEM_INFO_RECEIVED", 88603, true)
  run(0.15)
  check(w.reagentRows[1].name:GetText() == "Wild Steelbloom",
    "GET_ITEM_INFO_RECEIVED refreshes First Aid reagent name live, got " .. tostring(w.reagentRows[1].name:GetText()))

  c.closeTradeSkill()
  run(0.05)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0, "Build 41 FirstAidUI polish: zero taint & zero blocked")
end

-- ---------------------------- 8. Scrollable 6-Reagent Field Satchel List --
do
  local c = makeClient()
  local FA = c.ns.firstAidUI
  c.openTradeSkill({
    prof = "First Aid",
    skill = 300,
    max = 300,
    list = {
      { id = 99710, name = "Master Surgeon's Satchel", item = 14530, skillType = "optimal",
        reagents = {
          { id = 14047, count = 2 }, { id = 4338, count = 2 }, { id = 4306, count = 2 },
          { id = 2592, count = 2 }, { id = 2589, count = 2 }, { id = 19441, count = 1 },
        } },
      { id = 99711, name = "Heavy Runecloth Bandage", item = 14530, skillType = "trivial",
        reagents = { { id = 14047, count = 2 } } },
    },
  })
  run(0.15)
  local w = FA.window
  FakeGame.click(c, w.filterBtns.all)
  for i = 1, FA.LIST_ROWS do
    if w.recipeRows[i].recipe and w.recipeRows[i].recipe.name == "Master Surgeon's Satchel" then
      FakeGame.click(c, w.recipeRows[i])
      break
    end
  end
  check(#w.selectedRecipe.reagents == 6, "FirstAidUI stores all 6 reagents")
  check(w.reagentTitle:GetText() == "Reagents 1-4 of 6", "Header reads 'Reagents 1-4 of 6'")
  check(w.reagentScrollTrack:IsShown(), "Scrollbar shown for 6 reagents")
  w.reagentRows[1]:GetScript("OnMouseWheel")(w.reagentRows[1], -2)
  check(w.reagentScroll == 2 and w.reagentTitle:GetText() == "Reagents 3-6 of 6", "Scrolls cleanly to 3-6 of 6")
  check(w.reagentRows[4].reagent.id == 19441, "Row 4 binds reagent #6")
  for i = 1, FA.LIST_ROWS do
    if w.recipeRows[i].recipe and w.recipeRows[i].recipe.name == "Heavy Runecloth Bandage" then
      FakeGame.click(c, w.recipeRows[i])
      break
    end
  end
  check(w.reagentScroll == 0 and not w.reagentScrollTrack:IsShown() and w.reagentTitle:GetText() == "Reagents",
    "Switching to 1-reagent bandage resets scroll, hides scrollbar, restores header")
  c.closeTradeSkill()
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "FirstAidUI 6-reagent scroll clean")
end


-- ---------------------------- 9. Perf Memoization, Batch Remaining Time & Favorites --
do
  local regs = { 2589, 2592, 4306, 4338, 14047, 19441 }
  local perfBags = { [0] = {} }
  for i, id in ipairs(regs) do perfBags[0][i] = { id = id, count = 30 } end
  local c = makeClient({ bags = perfBags })
  local FA = c.ns.firstAidUI
  c.env.DoTradeSkill = function() end
  local list = {}
  for i = 1, 50 do
    local r1 = regs[((i - 1) % 6) + 1]
    list[i] = {
      id = 70000 + i,
      name = "Field Bandage " .. string.format("%02d", i),
      item = 14530,
      skillType = (i <= 15 and "optimal") or "trivial",
      reagents = { { id = r1, count = 2 } },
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

  c.openTradeSkill({ prof = "First Aid", skill = 300, max = 300, list = list })
  c.fire("TRADE_SKILL_UPDATE")
  c.fire("TRADE_SKILL_UPDATE")
  run(0.15)
  local w = FA.window
  check(FA.isOpen() and #w.allRecipes == 50, "50 First Aid recipes loaded")
  check(counts.itemCount <= 12, "FirstAid GetItemCount memoized per scan (<=12 vs 100+), got " .. counts.itemCount)
  check(counts.tsInfo <= 150, "FirstAid TRADE_SKILL_UPDATE burst skipped redundant rescans (<=150 across addon), got " .. counts.tsInfo)

  -- BAG_UPDATE_DELAYED fast count-only path
  counts.itemCount, counts.tsInfo, counts.regInfo = 0, 0, 0
  perfBags[0][1].count = 8
  c.fire("BAG_UPDATE_DELAYED")
  run(0.15)
  check(counts.tsInfo == 0 and counts.regInfo == 0,
    "FirstAid BAG_UPDATE_DELAYED uses fast count-only path (0 GetTradeSkillInfo/ReagentInfo), got " .. counts.tsInfo .. "/" .. counts.regInfo)
  check(counts.itemCount <= 12, "FirstAid BAG_UPDATE_DELAYED queries GetItemCount <= unique cloths, got " .. counts.itemCount)

  -- Batch remaining time (Craft All with 2.0s cast)
  perfBags[0][1].count = 20
  c.fire("BAG_UPDATE_DELAYED")
  run(0.15)
  FakeGame.click(c, w.filterBtns.all)
  FakeGame.click(c, w.recipeRows[1])
  local avail = w.selectedRecipe.numAvailable
  check(avail >= 10, "Selected bandage craftable >= 10")
  FakeGame.click(c, w.craftAllBtn)
  check(w.batch and w.batch.active and w.batch.total == avail, "FirstAid Craft All records active batch")
  local t0 = c.env.GetTime()
  c.casting = { name = w.selectedRecipe.name, text = w.selectedRecipe.name, startTimeMS = t0 * 1000, endTimeMS = (t0 + 2.0) * 1000, spellId = w.selectedRecipe.recipeID }
  c.fire("UNIT_SPELLCAST_START", "player", "fa1", w.selectedRecipe.recipeID)
  check(tostring(w.progressText:GetText()):find("Crafting 1/" .. avail .. " - ", 1, true) ~= nil,
    "FirstAid progress bar shows batch remaining time, got: " .. tostring(w.progressText:GetText()))
  c.casting = nil
  c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "fa1", w.selectedRecipe.recipeID)
  check(w.batch and w.batch.done == 1, "FirstAid UNIT_SPELLCAST_SUCCEEDED increments batch.done")
  c.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "fa2", w.selectedRecipe.recipeID)
  check(w.batch == nil, "FirstAid interrupt clears batch cleanly")
  for _ = 1, 25 do FA.stepAnim(0.1) end
  check(FA.animFrame:GetScript("OnUpdate") == nil, "FirstAid 0 idle CPU after settle")

  -- Favorites persistence & compact [star] Fav filter toggle flush-right of Search
  local r1 = w.recipeRows[1]
  local favName = r1.recipe.name
  check(r1.favBtn ~= nil and w.filterBtns.fav ~= nil and w.favToggleBtn == w.filterBtns.fav, "FirstAid row star & compact Fav toggle exist")
  check(w.favToggleBtn.starTex ~= nil, "FirstAid compact Fav toggle has star icon")
  FakeGame.click(c, r1.favBtn)
  check(w.filterBtns.fav.label:GetText() == "Favs (1)", "FirstAid Favs pill displays 'Favs (1)', got '" .. tostring(w.filterBtns.fav.label:GetText()) .. "'")
  check(c.env.FantasyForceCharDB and c.env.FantasyForceCharDB.profFavs and c.env.FantasyForceCharDB.profFavs.firstaid ~= nil,
    "FirstAid favorite persisted in FantasyForceCharDB.profFavs.firstaid")
  local sl, sb, sw = FakeGame.rect(c, w.search)
  local fl, fb, fw = FakeGame.rect(c, w.favToggleBtn)
  local cl, _, cw = FakeGame.rect(c, w.leftWell)
  check((sl + sw) <= (cl + cw) - 11.5 and fb < sb and (fl + fw) <= (cl + cw) - 11.5, "FirstAid Search and Favs filter pill sit cleanly without overlap")
  FakeGame.click(c, w.filterBtns.fav)
  check(#w.visibleRecipes == 1 and w.visibleRecipes[1].name == favName, "FirstAid Fav filter isolates favorited bandage")
  check(w.heroFavBtn and w.heroFavBtn:IsShown(), "FirstAid hero header has favorite star")
  FakeGame.click(c, w.heroFavBtn)
  check(w.filterBtns.fav.label:GetText() == "Favs", "Unfavoriting via hero star resets Favs pill label")
  check(#w.visibleRecipes == 0 and w.leftEmpty:IsShown()
    and w.leftEmpty:GetText() == "No favorite recipes yet - click a star to pin one.",
    "FirstAid empty Fav filter shows helpful empty state")

  c.closeTradeSkill()
  run(0.05)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "FirstAidUI perf/batch/favorites clean")
end

-- ---------------------------- 10. Profession Workbench R2: Unified Cartouche, Icon Fallback, Framing & Scrollbar --
do
  local c = makeClient()
  local FA = c.ns.firstAidUI
  local manyAid = {}
  for i = 1, 11 do
    manyAid[i] = {
      id = 75000 + i,
      name = "Field Dressing " .. string.format("%02d", i),
      item = 14530,
      skillType = "optimal",
      numAvailable = 4,
      reagents = { { id = 14047, count = 1 } },
    }
  end
  c.openTradeSkill({ prof = "First Aid", skill = 300, max = 300, list = manyAid })
  run(0.1)
  local w = FA.window
  check(w.frame._ffBgCleanFrame == true, "FirstAidUI uses cleanFrame background (zero ghost spine)")
  check(w.leftWell._ffSubPanelSkin ~= nil and w.rightWell._ffSubPanelSkin ~= nil and w.reagentBox._ffSubPanelSkin ~= nil,
    "FirstAidUI leftWell, rightWell, and reagentBox use sculpted 9-slice _ffSubPanelSkin")
  check(w.skillBar._ffCartouche == true and w.skillBar:GetWidth() == 340 and w.skillBar:GetHeight() == 30,
    "FirstAidUI uses the 340x30 inline header skill bar")
  check(w.skillBar._ffBarSkin.gameArt and w.skillFill:GetAtlas() == "Skillbar_Fill_Flipbook_FirstAid", "in the game's bar art")
  do
    local kl, kb, kw, kh = FakeGame.rect(c, w.skillBar)
    local tl, tb, tw, th = FakeGame.rect(c, w.titleText)
    local bl, bb, _, bh = FakeGame.rect(c, w.blizzardBtn)
    local _, c1b, _, c1h = FakeGame.rect(c, w.clothChips[1])
    local vis = (w.skillBar._ffBarSkin.gameArt and w.skillBar._ffBarSkin.gameArt.bezel) or w.skillBar
    local _, vb, _, vh = FakeGame.rect(c, vis)
    check(tl + tw <= kl, "skill bar clears Field Medic's Satchel title on the left")
    check(kl + kw <= bl - 10, "skill bar clears Blizzard UI button on the right")
    check(c1b + c1h <= kb + 0.5 and c1b + c1h <= vb - 3, "skill bar sits cleanly above the cloth strip")
    check(math.abs((vb + vh / 2) - (bb + bh / 2)) <= 1, "skill bar bezel aligns vertically with header buttons")
  end
  local pt, relTo, relPt = w.skillBar:GetPoint(1)
  check(pt == "RIGHT" and relTo == w.blizzardBtn and relPt == "LEFT", "FirstAidUI skillBar anchored inline RIGHT -> blizzardBtn LEFT")
  check(w.skillText:GetText() == "300 / 300", "FirstAidUI cartouche shows '300 / 300', got " .. tostring(w.skillText:GetText()))
  check(w.blizzardBtn:GetWidth() == 22 and w.blizzardBtn:GetHeight() == 22 and w.blizzardBtn.iconTex ~= nil,
    "FirstAidUI uses condensed 22x22 icon-only Blizzard UI button")

  local fl = FakeGame.rect(c, w.frame)
  local ll, _, lw = FakeGame.rect(c, w.leftWell)
  local rl, _, rw = FakeGame.rect(c, w.rightWell)
  check((ll - fl) >= FA.SAFE_L - 0.5 and (rl + rw - fl) <= FA.SAFE_R + 0.5, "FirstAidUI sculpted wells sit cleanly inside SAFE_L..SAFE_R")
  check((rl - (ll + lw)) >= 10, "FirstAidUI has clean >= 10px gutter between sculpted panes")
  local c1l = FakeGame.rect(c, w.clothChips[1])
  local c5l, _, c5w = FakeGame.rect(c, w.clothChips[5])
  check((c1l - fl) >= FA.SAFE_L - 0.5 and (c5l + c5w - fl) <= FA.SAFE_R + 0.5, "FirstAidUI 5-cloth strip sits strictly inside SAFE_L..SAFE_R")
  check((c1l - fl) >= 94 and (c5l + c5w - fl) <= (FA.WIN_W - 94) and math.abs((c1l - fl) - (FA.WIN_W - (c5l + c5w - fl))) <= 1.0,
    "FirstAidUI cloth strip keeps generous symmetric margins clear of crimson walls and inset inside wells")
  local _, _, _, _, titleY = w.titleText:GetPoint(1)
  local _, _, _, _, closeY = w.closeBtn:GetPoint(1)
  check((titleY or 0) <= -106 and (closeY or 0) <= -94, "FirstAidUI title & close button clear upper dashed leather stitching line")
  local _, _, _, _, chipY = w.clothChips[1]:GetPoint(1)
  check((chipY or 0) <= -124 and (chipY or 0) >= -129, "FirstAidUI cloth strip sits balanced between Row 1 and lower stitching line")
  local sl, _, sw = FakeGame.rect(c, w.search)
  local pl = FakeGame.rect(c, w.filterBtns.ready)
  local al, _, aw_ = FakeGame.rect(c, w.filterBtns.all)
  check(math.abs((sl - ll) - 12) < 0.5 and math.abs((ll + lw - (sl + sw)) - 12) < 0.5,
    "FirstAidUI leftWell Search keeps symmetric 12px inner margins")
  check(math.abs((pl - ll) - 12) < 0.5 and math.abs((ll + lw - (al + aw_)) - 12) < 0.5,
    "FirstAidUI leftWell filter pills keep symmetric 12px inner margins")

  check(w.leftScroll ~= nil and w.leftScroll._ffScrollSkin ~= nil and w.leftScroll:IsShown(), "FirstAidUI gold scrollbar visible when 11 > 7 recipes")
  local r1l, _, r1w = FakeGame.rect(c, w.recipeRows[1])
  local sbl = FakeGame.rect(c, w.leftScroll)
  check((r1l + r1w) <= sbl - 1, "FirstAidUI recipe rows strictly clear scrollbar")

  c.closeTradeSkill()
  run(0.05)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "FirstAidUI R2 verification clean")
end

-- ---------------------------------------- skill-up chevrons and coloured names --
-- (FakeGame.checkSkillUps: each row's chevrons, its name's colour, and nothing overlapping)
for _, noAtlas in ipairs({ false, true }) do
  local c = makeClient({ noAtlas = noAtlas })
  local FA = c.ns.firstAidUI
  for _, have in ipairs({ true, false }) do
    local list = {}
    for i, d in ipairs({ "optimal", "medium", "easy", "trivial" }) do
      list[i] = { id = 99100 + i, name = "Bandage, " .. d, item = 14530, skillType = d,
        reagents = { { id = have and 14047 or 2589, count = 1 } } }
    end
    c.openTradeSkill({ prof = "First Aid", skill = 300, max = 300, list = list })
    run(0.2)
    FakeGame.click(c, FA.window.filterBtns.all)
    local seen = FakeGame.checkSkillUps(c, FA.window.recipeRows, "skillType", noAtlas)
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
  local c = makeClient({ modernTradeSkill = true })
  local M, BS, wheel = c.ns.firstAidUI, c.ns.btnSkin, c.ns.rpWheel
  local played, flashes = 0, 0
  local anim, flash = BS.playOpenAnim, BS.flashSkillBar
  BS.playOpenAnim = function(...) played = played + 1 return anim(...) end
  BS.flashSkillBar = function(...) flashes = flashes + 1 return flash(...) end
  local ts = { prof = "First Aid", skill = 82, max = 150, list = { { id = 99201, name = "Quick Bandage", item = 14530, skillType = "optimal", diff = "optimal",
    numAvailable = 3, reagents = { { id = 14047, count = 1 } } } } }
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
  w.batch = { total = 3, done = 0, active = true, castDur = 3, recipeName = "Quick Bandage" }
  c.casting = { name = "Quick Bandage", text = "Quick Bandage", startTimeMS = now * 1000, endTimeMS = (now + 3) * 1000, spellId = 99201 }
  c.fire("UNIT_SPELLCAST_START", "player", "b1", 99201)
  M.drawWindow()
  check(tostring(w.progressText:GetText()):find("1/3 - ", 1, true), "the batch in the bar: " .. tostring(w.progressText:GetText()))
  check(tostring(w.sessionText:GetText()):find("this session: 0", 1, true), "the session under it: " .. tostring(w.sessionText:GetText()))
  c.casting = nil
  c.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "b1", 99201)
  c.closeTradeSkill()
  run(0.2)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "skill-up and opening: clean")
end

-- ============================================================ RC25 Audit & Flow Fixes ==
do
  local c = makeClient()
  local FA = c.ns.firstAidUI
  local BS = c.ns.btnSkin

  -- P0-2: Dead-state browse hides Open First Aid button & secure overlay, refreshes live on PLAYER_DEAD/PLAYER_ALIVE
  c.env.UnitIsDeadOrGhost = function() return false end
  FA.open()
  local w = FA.window
  local openOv = BS.getSecureOverlay(w.openProfBtn)
  check(w.openProfBtn:IsShown() and openOv and openOv:IsShown(), "FirstAid openProfBtn & overlay shown while alive")
  c.env.UnitIsDeadOrGhost = function() return true end
  c.fire("PLAYER_DEAD")
  check(not w.openProfBtn:IsShown() and not openOv:IsShown(),
    "P0-2: PLAYER_DEAD hides FirstAid openProfBtn & overlay")
  check(tostring(w.leftEmpty:GetText()):find("Resurrect", 1, true) ~= nil,
    "P0-2: FirstAid leftEmpty shows resurrect prompt while dead")
  c.env.UnitIsDeadOrGhost = function() return false end
  c.fire("PLAYER_ALIVE")
  check(w.openProfBtn:IsShown() and openOv:IsShown(), "P0-2: PLAYER_ALIVE restores FirstAid openProfBtn & overlay")

  -- P2-2: FA.close(true) is silent
  local s0 = #c.sounds
  FA.close(true)
  check(#c.sounds == s0, "P2-2: FA.close(true) suppresses close sound")

  -- P1-5: FF UI back button shows on Blizzard TradeSkillFrame even before FirstAid window was ever folded
  local c2 = makeClient()
  local FA2 = c2.ns.firstAidUI
  local BS2 = c2.ns.btnSkin
  c2.env.ProfessionsBookFrame = c2.env.ProfessionsBookFrame or c2.env.CreateFrame("Frame", "ProfessionsBookFrame", c2.env.UIParent)
  c2.env.ProfessionsBookFrame:Show()
  BS2.wantBlizzard(5)
  c2.openTradeSkill({
    prof = "First Aid", skill = 225, max = 300,
    list = { { name = "Runecloth Bandage", skillType = "optimal", reagents = { { id = 14047, count = 1 } } } },
  })
  run(0.1)
  check(not FA2.isOpen() and FA2.reopenIcon and FA2.reopenIcon:IsShown(),
    "P1-5: FirstAid FF UI back button shows on TradeSkillFrame even before window was ever folded")
  BS2.clearBlizzardWanted()
  c2.env.ProfessionsBookFrame:Hide()
  c2.closeTradeSkill()
  run(0.1)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0 and #c2.errors == 0, "RC25 FirstAidUI fixes: clean")
end
