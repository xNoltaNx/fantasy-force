-- FantasyForce Primary Profession Studio Engine (ProfStudio.lua + ProfThemes.lua) tests (run by kos.test.ts):
-- Covers all 7 Primary Profession themes, 620x480 layout + 296x148 Sign + 64x64 Crest + 112x112 Dangle +
-- shared ui.addDropShadow, selective zero-taint override for TradeSkillFrame / ProfessionsFrame / CraftFrame
-- (NEVER hijacking Cooking, First Aid, or unrecognized professions), Load-On-Demand ADDON_LOADED races,
-- Classic CraftFrame + 12.0 C_TradeSkillUI Enchanting + combat-safe Disenchant secure button,
-- Live Mats-in-Bags strip & 1-click recipe jump, smart highest-level ranking (leveling + capped),
-- search + filter pills + quantity stepper (-, EditBox, +, Max) + Craft 1 / Craft All,
-- Blizzard UI fallback + reopen icon, ESC/X close without UISpecialFrames, FantasyForceCharDB.profUiReplace
-- persistence, PS.command(key, rest) standalone secure opener, all 7 deterministic PS.stepAnim(dt) animation
-- profiles with 0 idle CPU on settle/hide, and zero taint / zero blocked actions.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()

local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do
  SOURCES[i] = { name = name, src = ADDON_SOURCES[i] }
end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local function ensureProfStudioLoaded(c)
  -- Since FantasyForce.toc is wired during Build 36 integration, explicitly load ProfStudio.lua & ProfThemes.lua
  -- into the exact same client env & ns table when not already in FantasyForce.toc.
  if not c.ns.profStudio then
    local fn, err = loadfile("addon/FantasyForce/ProfStudio.lua", "t", c.env)
    assert(fn, "Failed to load ProfStudio.lua: " .. tostring(err))
    fn("FantasyForce", c.ns)
  end
  if not c.ns.profThemes then
    local fn, err = loadfile("addon/FantasyForce/ProfThemes.lua", "t", c.env)
    assert(fn, "Failed to load ProfThemes.lua: " .. tostring(err))
    fn("FantasyForce", c.ns)
  end
end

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
  -- Alchemy mats & products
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
  -- Enchanting mats
  [14344] = { name = "Large Brilliant Shard", quality = 3, icon = "Interface\\Icons\\INV_Enchant_ShardBrilliantLarge", ilvl = 60 },
  [16203] = { name = "Greater Eternal Essence", quality = 2, icon = "Interface\\Icons\\INV_Enchant_EssenceEternalLarge", ilvl = 58 },
  [16204] = { name = "Illusion Dust", quality = 1, icon = "Interface\\Icons\\INV_Enchant_DustIllusion", ilvl = 55 },
  [11176] = { name = "Dream Dust", quality = 1, icon = "Interface\\Icons\\INV_Enchant_DustDream", ilvl = 45 },
  [11137] = { name = "Vision Dust", quality = 1, icon = "Interface\\Icons\\INV_Enchant_DustVision", ilvl = 35 },
  -- Engineering mats & products
  [12359] = { name = "Thorium Bar", quality = 1, icon = "Interface\\Icons\\INV_Ingot_07", ilvl = 55 },
  [12365] = { name = "Dense Stone", quality = 1, icon = "Interface\\Icons\\INV_Misc_StoneTablet_07", ilvl = 55 },
  [3860]  = { name = "Mithril Bar", quality = 1, icon = "Interface\\Icons\\INV_Ingot_06", ilvl = 40 },
  [3575]  = { name = "Iron Bar", quality = 1, icon = "Interface\\Icons\\INV_Ingot_Iron", ilvl = 30 },
  [2841]  = { name = "Bronze Bar", quality = 1, icon = "Interface\\Icons\\INV_Ingot_Bronze", ilvl = 20 },
  [10646] = { name = "Goblin Sapper Charge", quality = 1, icon = "Interface\\Icons\\Spell_Fire_SelfDestruct", ilvl = 55 },
  [15993] = { name = "Thorium Grenade", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bomb_08", ilvl = 52 },
  -- Blacksmithing mats & products
  [12360] = { name = "Arcanite Bar", quality = 2, icon = "Interface\\Icons\\INV_Misc_StoneTablet_05", ilvl = 60 },
  [6037]  = { name = "Truesilver Bar", quality = 2, icon = "Interface\\Icons\\INV_Ingot_08", ilvl = 45 },
  [12784] = { name = "Arcanite Reaper", quality = 3, icon = "Interface\\Icons\\INV_Axe_09", ilvl = 63 },
  [12404] = { name = "Dense Sharpening Stone", quality = 1, icon = "Interface\\Icons\\INV_Stone_SharpeningStone_05", ilvl = 55 },
  -- Tailoring mats & products
  [14342] = { name = "Mooncloth", quality = 2, icon = "Interface\\Icons\\INV_Fabric_MoonRag_01", ilvl = 60 },
  [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01", ilvl = 55 },
  [4338]  = { name = "Mageweave Cloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_Mageweave_01", ilvl = 40 },
  [4306]  = { name = "Silk Cloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_Silk_01", ilvl = 30 },
  [2592]  = { name = "Wool Cloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_Wool_01", ilvl = 20 },
  [14155] = { name = "Mooncloth Bag", quality = 2, icon = "Interface\\Icons\\INV_Misc_Bag_14", ilvl = 60 },
  [14046] = { name = "Runecloth Bag", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bag_19", ilvl = 52 },
  -- Leatherworking mats & products
  [15407] = { name = "Cured Rugged Hide", quality = 2, icon = "Interface\\Icons\\INV_Misc_Pelt_Bear_03", ilvl = 60 },
  [8170]  = { name = "Rugged Leather", quality = 1, icon = "Interface\\Icons\\INV_Misc_LeatherScrap_02", ilvl = 55 },
  [4304]  = { name = "Thick Leather", quality = 1, icon = "Interface\\Icons\\INV_Misc_LeatherScrap_08", ilvl = 40 },
  [4234]  = { name = "Heavy Leather", quality = 1, icon = "Interface\\Icons\\INV_Misc_LeatherScrap_07", ilvl = 30 },
  [2319]  = { name = "Medium Leather", quality = 1, icon = "Interface\\Icons\\INV_Misc_LeatherScrap_05", ilvl = 20 },
  [15062] = { name = "Devilsaur Gauntlets", quality = 3, icon = "Interface\\Icons\\INV_Gauntlets_26", ilvl = 60 },
  [15564] = { name = "Rugged Armor Kit", quality = 1, icon = "Interface\\Icons\\INV_Misc_ArmorKit_09", ilvl = 55 },
  -- Smelting mats & products
  [10620] = { name = "Thorium Ore", quality = 1, icon = "Interface\\Icons\\INV_Ore_Thorium_02", ilvl = 55 },
  [3858]  = { name = "Mithril Ore", quality = 1, icon = "Interface\\Icons\\INV_Ore_Mithril_02", ilvl = 40 },
  [2772]  = { name = "Iron Ore", quality = 1, icon = "Interface\\Icons\\INV_Ore_Iron_01", ilvl = 30 },
  [2771]  = { name = "Tin Ore", quality = 1, icon = "Interface\\Icons\\INV_Ore_Tin_01", ilvl = 20 },
  [2770]  = { name = "Copper Ore", quality = 1, icon = "Interface\\Icons\\INV_Ore_Copper_01", ilvl = 10 },
  [2840]  = { name = "Copper Bar", quality = 1, icon = "Interface\\Icons\\INV_Ingot_02", ilvl = 10 },
}

local DEFAULT_BAGS = {
  [0] = {
    { id = 13468, count = 4 },  -- Black Lotus
    { id = 13463, count = 20 }, -- Dreamfoil
    { id = 13465, count = 16 }, -- Mountain Silversage
    { id = 13466, count = 10 }, -- Plaguebloom
    { id = 14344, count = 6 },  -- Large Brilliant Shard
    { id = 16203, count = 12 }, -- Greater Eternal Essence
    { id = 16204, count = 24 }, -- Illusion Dust
    { id = 12359, count = 20 }, -- Thorium Bar
    { id = 12365, count = 18 }, -- Dense Stone
    { id = 12360, count = 5 },  -- Arcanite Bar
    { id = 14342, count = 4 },  -- Mooncloth
    { id = 14047, count = 20 }, -- Runecloth
    { id = 15407, count = 3 },  -- Cured Rugged Hide
    { id = 8170,  count = 20 }, -- Rugged Leather
    { id = 10620, count = 14 }, -- Thorium Ore
    { id = 3858,  count = 8 },  -- Mithril Ore
  },
}

local function makeClient(extra)
  extra = extra or {}
  local c = FakeGame.newClient({
    name = "Vexa Brewmoor",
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
    delayTradeSkillUI = extra.delayTradeSkillUI,
    delayCraftUI = extra.delayCraftUI,
    modernTradeSkill = extra.modernTradeSkill,
    delayProfessionsUI = extra.delayProfessionsUI,
    gamepad = extra.gamepad,
    noAtlas = extra.noAtlas,
  })
  ensureProfStudioLoaded(c)
  c.fire("PLAYER_LOGIN")
  run(0.2)
  return c
end

local function makeAlchemyTS(skill, maxSkill)
  return {
    prof = "Alchemy",
    skill = skill or 300,
    max = maxSkill or 300,
    list = {
      { name = "Flasks & Elixirs", skillType = "header" },
      { id = 17637, name = "Flask of Supreme Power", item = 13512, skillType = "trivial",
        reagents = { { id = 13468, count = 1 }, { id = 13463, count = 4 }, { id = 13465, count = 2 } } },
      { id = 17571, name = "Elixir of the Mongoose", item = 13447, skillType = "medium",
        reagents = { { id = 13465, count = 2 }, { id = 13466, count = 2 } } },
      { id = 17580, name = "Major Mana Potion", item = 13444, skillType = "optimal",
        reagents = { { id = 13463, count = 3 }, { id = 13465, count = 2 } } },
      { id = 3452,  name = "Frost Oil", item = 3829, skillType = "easy",
        reagents = { { id = 8846, count = 2 } } }, -- 0 Gromsblood in default bags -> 0 craftable
      { id = 3171,  name = "Healing Potion", item = 929, skillType = "trivial",
        reagents = { { id = 13463, count = 1 } } },
    },
  }
end

local function makeEnchantingCraft(skill, maxSkill)
  return {
    prof = "Enchanting",
    skill = skill or 300,
    max = maxSkill or 300,
    list = {
      { id = 20034, name = "Enchant Weapon - Crusader", skillType = "optimal",
        desc = "Permanently enchant a melee weapon to often heal and increase Strength.",
        reagents = { { id = 14344, count = 2 }, { id = 16203, count = 2 } } },
      { id = 20025, name = "Enchant Chest - Greater Stats", skillType = "medium",
        desc = "Permanently enchant chest armor to grant +4 to all stats.",
        reagents = { { id = 14344, count = 1 }, { id = 16204, count = 4 } } },
      { id = 13695, name = "Enchant 2H Weapon - Impact", skillType = "easy",
        desc = "Permanently enchant a two-handed weapon to do +5 damage.",
        reagents = { { id = 11176, count = 4 } } }, -- 0 Dream Dust in bags
      { id = 20008, name = "Enchant Bracer - Greater Intellect", skillType = "trivial",
        desc = "Permanently enchant bracers to increase Intellect by 7.",
        reagents = { { id = 16203, count = 1 }, { id = 16204, count = 2 } } },
    },
  }
end

-- ------------------------------------------- 1. All 7 Themes Registered & Layout Spec --
do
  local c = makeClient()
  local PS = c.ns.profStudio
  local PT = c.ns.profThemes
  check(type(PS) == "table", "ns.profStudio must exist")
  check(type(PT) == "table", "ns.profThemes must exist")

  local keys = PS.keys()
  check(#keys == 8, "Expected 8 registered Profession Studio themes, got " .. tostring(#keys))

  local expect = {
    alchemy        = { title = "Alchemist's Apothecary", spell = "Alchemy",        verb = "Brew",    prefix = "Interface\\AddOns\\FantasyForce\\Media\\Alch",    anim = "alchemy",        unit = "elixirs",  cat = "Elixirs & Flasks", firstMat = 13468 },
    enchanting     = { title = "Enchanter's Sanctum",    spell = "Enchanting",     verb = "Enchant", prefix = "Interface\\AddOns\\FantasyForce\\Media\\Ench",    anim = "enchanting",     unit = "enchants", cat = "Weapon & Gear",    firstMat = 14344 },
    engineering    = { title = "Tinker's Workbench",     spell = "Engineering",    verb = "Tinker",  prefix = "Interface\\AddOns\\FantasyForce\\Media\\Eng",     anim = "engineering",    unit = "gadgets",  cat = "Bombs & Gadgets",  firstMat = 12359 },
    blacksmithing  = { title = "Master's Forge",         spell = "Blacksmithing",  verb = "Forge",   prefix = "Interface\\AddOns\\FantasyForce\\Media\\Smith",   anim = "blacksmithing",  unit = "pieces",   cat = "Weapons & Stones", firstMat = 12360 },
    tailoring      = { title = "Weaver's Loom",          spell = "Tailoring",      verb = "Weave",   prefix = "Interface\\AddOns\\FantasyForce\\Media\\Tailor",  anim = "tailoring",      unit = "garments", cat = "Bags & Cloth",     firstMat = 14342 },
    leatherworking = { title = "Tanner's Saddlebench",   spell = "Leatherworking", verb = "Craft",   prefix = "Interface\\AddOns\\FantasyForce\\Media\\Leather", anim = "leatherworking", unit = "leathers", cat = "Kits & Armor",     firstMat = 15407 },
    smelting       = { title = "Smelter's Crucible",     spell = "Smelting",       verb = "Smelt",   prefix = "Interface\\AddOns\\FantasyForce\\Media\\Smelt",   anim = "smelting",       unit = "bars",     cat = "High-Tier Bars",   firstMat = 10620 },
    poisons        = { title = "Venomist's Kit",         spell = "Poisons",        verb = "Brew",    prefix = "Interface\\AddOns\\FantasyForce\\Media\\Alch",    anim = "alchemy",        unit = "vials",    cat = "Combat Poisons",   firstMat = 8924  },
  }

  for k, ex in pairs(expect) do
    local t = PS.get(k)
    check(t ~= nil, "Missing theme: " .. k)
    check(t.title == ex.title, k .. " title mismatch: " .. tostring(t.title))
    check(t.spell == ex.spell, k .. " spell mismatch: " .. tostring(t.spell))
    check(t.verb == ex.verb, k .. " verb mismatch: " .. tostring(t.verb))
    check(t.sessionUnit == ex.unit, k .. " sessionUnit mismatch: " .. tostring(t.sessionUnit))
    check(t.animStyle == ex.anim, k .. " animStyle mismatch: " .. tostring(t.animStyle))
    check(t.bgTex == ex.prefix .. "Bg", k .. " bgTex mismatch: " .. tostring(t.bgTex))
    check(t.signTex == ex.prefix .. "Sign", k .. " signTex mismatch: " .. tostring(t.signTex))
    check(t.crestTex == ex.prefix .. "Crest", k .. " crestTex mismatch: " .. tostring(t.crestTex))
    check(t.dangleTex == ex.prefix .. "Dangle", k .. " dangleTex mismatch: " .. tostring(t.dangleTex))
    check(t.categoryPill and t.categoryPill.label == ex.cat, k .. " categoryPill label mismatch")
    check(type(t.matsBar) == "table" and #t.matsBar == 5 and t.matsBar[1].id == ex.firstMat, k .. " matsBar mismatch")
    check(PS.replaces(k) == true, k .. " replaces defaults to true")

    local w = PS.makeWindow(k)
    check(w and w.frame, k .. " window created")
    check(w.frame:GetWidth() == 840 and w.frame:GetHeight() == 592, k .. " panel must be 840x592")
    check(w.signWrap:GetWidth() == 280 and w.signWrap:GetHeight() == 140, k .. " topper Sign must be 280x140")
    check(w.crestWrap:GetWidth() == 64 and w.crestWrap:GetHeight() == 64, k .. " Crest must be 64x64")
    check(w.dangleWrap:GetWidth() == 88 and w.dangleWrap:GetHeight() == 88, k .. " Dangle must be 88x88")
    check(w.frame._ffShadow ~= nil and #w.frame._ffShadow.slices == 9, k .. " must attach shared ui.addDropShadow")
    check(w.frame._ffShadow:GetFrameLevel() < w.frame:GetFrameLevel(), k .. " drop shadow must be below panel level")
    check(w.frame._ffSlateFrame ~= nil, k .. " Modern Forever Slate shell wired")
    check(w.signTex:GetTexture() == t.signTex, k .. " signTex wired")
    check(w.crestTex:GetTexture() == t.crestTex, k .. " crestTex wired")
    check(w.dangleTex:GetTexture() == t.dangleTex, k .. " dangleTex wired")
  end
  check(#FakeGame.tainted(c) == 0, "zero taint building all 7 windows")
  check(#c.env.UISpecialFrames == 0, "zero UISpecialFrames entries")
end

-- ------------------------------------------- 2. Selective TradeSkill Override (NEVER Cooking/First Aid!) --
do
  local c = makeClient()
  local PS = c.ns.profStudio
  local FA = c.ns.firstAidUI

  -- Cooking & unrecognized professions MUST leave TradeSkillFrame untouched and NOT open ProfStudio
  for _, prof in ipairs({ "Herbalism", "Lockpicking" }) do
    c.openTradeSkill({
      prof = prof,
      skill = 300,
      max = 300,
      list = { { id = 999, name = prof .. " Recipe", skillType = "optimal", reagents = {} } },
    })
    run(0.1)
    check(not PS.isOpen(), prof .. " must NOT open ProfStudio")
    check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, prof .. " leaves TradeSkillFrame on UIParent")
    check(c.env.TradeSkillFrame:IsVisible() == true, prof .. " leaves TradeSkillFrame visible")
    c.closeTradeSkill()
    run(0.05)
  end

  -- Poisons opens custom Venomist's Kit in ProfStudio
  c.openTradeSkill({
    prof = "Poisons",
    skill = 115,
    max = 150,
    list = { { id = 2842, name = "Instant Poison", skillType = "optimal", reagents = {} } },
  })
  run(0.1)
  check(PS.isOpen("poisons") and PS.getWindow("poisons").frame:GetFrameStrata() == "MEDIUM",
    "Poisons opens Venomist's Kit on MEDIUM strata (below WorldMapFrame)")
  c.closeTradeSkill()
  run(0.05)

  -- Cooking must STILL go to Hearth & Kettle, NEVER ProfStudio!
  c.openTradeSkill({
    prof = "Cooking",
    skill = 300,
    max = 300,
    list = { { id = 18244, name = "Nightfin Soup", skillType = "optimal", reagents = {} } },
  })
  run(0.1)
  check(not PS.isOpen(), "Cooking must NOT open ProfStudio")
  check(c.ns.cookingUI and c.ns.cookingUI.isOpen(), "Cooking still opens Hearth & Kettle cleanly")
  c.closeTradeSkill()
  run(0.05)

  -- First Aid must STILL go to Field Medic's Satchel, NEVER ProfStudio!
  c.openTradeSkill({
    prof = "First Aid",
    skill = 300,
    max = 300,
    list = { { id = 18630, name = "Heavy Runecloth Bandage", item = 14530, skillType = "optimal", reagents = { { id = 14047, count = 2 } } } },
  })
  run(0.1)
  check(not PS.isOpen(), "First Aid must NOT open ProfStudio")
  check(FA.isOpen(), "First Aid still opens Field Medic's Satchel cleanly")
  c.closeTradeSkill()
  run(0.05)

  -- All 6 TradeSkill primary professions (including Mining/Smelting) override TradeSkillFrame cleanly
  local tsProfs = {
    { prof = "Alchemy",        key = "alchemy" },
    { prof = "Engineering",    key = "engineering" },
    { prof = "Blacksmithing",  key = "blacksmithing" },
    { prof = "Tailoring",      key = "tailoring" },
    { prof = "Leatherworking", key = "leatherworking" },
    { prof = "Smelting",       key = "smelting" },
    { prof = "Mining",         key = "smelting" },
  }
  for _, p in ipairs(tsProfs) do
    c.openTradeSkill({
      prof = p.prof,
      skill = 300,
      max = 300,
      list = { { id = 1000, name = p.prof .. " Masterwork", skillType = "optimal", reagents = { { id = 12359, count = 1 } } } },
    })
    run(0.1)
    check(PS.isOpen(p.key), p.prof .. " must open ProfStudio key " .. p.key)
    check(PS.activeKey() == p.key, "activeKey() == " .. p.key)
    check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent and PS.isHidden(c.env.TradeSkillFrame), p.prof .. " hides TradeSkillFrame at alpha 0 without SetParent")
    check(PS.isHidden(c.env.TradeSkillFrame) and c.env.TradeSkillFrame:GetAlpha() == 0 and c.env.TradeSkillFrame:IsVisible() == true, p.prof .. " TradeSkillFrame hidden off-screen at alpha 0 without firing OnHide")
    c.closeTradeSkill()
    run(0.05)
    check(not PS.isOpen(p.key), p.prof .. " closes cleanly on TRADE_SKILL_CLOSE")
    check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, p.prof .. " restores TradeSkillFrame parent on close")
  end

  -- Switching directly from Alchemy -> Cooking restores TradeSkillFrame and closes Alchemy
  c.openTradeSkill(makeAlchemyTS(300, 300))
  run(0.1)
  check(PS.isOpen("alchemy"), "Alchemy opened")
  c.openTradeSkill({
    prof = "Cooking",
    skill = 300,
    max = 300,
    list = { { id = 888, name = "Smoked Desert Dumplings", skillType = "optimal", reagents = {} } },
  })
  run(0.1)
  check(not PS.isOpen(), "Switching Alchemy -> Cooking closes ProfStudio")
  check(c.ns.cookingUI and c.ns.cookingUI.isOpen(), "Switching Alchemy -> Cooking hands off cleanly to Hearth & Kettle")
  c.openTradeSkill({
    prof = "Skinning",
    skill = 300,
    max = 300,
    list = { { id = 889, name = "Thick Hide", skillType = "optimal", reagents = {} } },
  })
  run(0.1)
  check(not PS.isOpen() and not c.ns.cookingUI.isOpen(), "Switching to Skinning closes custom UIs")
  check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, "Switching to Skinning restores TradeSkillFrame")
  check(c.env.TradeSkillFrame:IsVisible() == true, "Skinning TradeSkillFrame visible")
  c.closeTradeSkill()
  run(0.05)

  check(#FakeGame.tainted(c) == 0, "zero taint across selective TradeSkill overrides")
  check(#c.blocked == 0, "zero blocked actions")
end

-- ------------------------------------------- 3. Classic CraftFrame + 12.0 Enchanting + Disenchant --
do
  -- Classic CraftFrame Enchanting
  local c = makeClient()
  local PS = c.ns.profStudio
  c.openCraft(makeEnchantingCraft(300, 300))
  run(0.1)

  check(PS.isOpen("enchanting"), "Classic CRAFT_SHOW opens Enchanter's Sanctum")
  check(PS.activeKey() == "enchanting", "activeKey is enchanting")
  check(c.env.CraftFrame:GetParent() == c.env.UIParent and PS.isHidden(c.env.CraftFrame), "CraftFrame hidden at alpha 0 without SetParent")
  check(PS.isHidden(c.env.CraftFrame) and c.env.CraftFrame:GetAlpha() == 0 and c.env.CraftFrame:IsVisible() == true, "CraftFrame hidden off-screen at alpha 0 without firing OnHide -> CloseCraft")

  local w = PS.getWindow("enchanting")
  check(w.selectedRecipe and w.selectedRecipe.name == "Enchant Weapon - Crusader",
    "Crusader ranked #1, got " .. tostring(w.selectedRecipe and w.selectedRecipe.name))
  check(not shown(w.craftAllBtn), "singleCraft hides Craft All button for Enchanting")
  check(w.craftOneBtn.labelText:GetText() == "Enchant",
    "Enchanting primary button says 'Enchant', got " .. tostring(w.craftOneBtn.labelText:GetText()))

  -- Clicking Enchant invokes Classic DoCraft(index)
  FakeGame.click(c, w.craftOneBtn)
  check(#c.craftCrafts == 1 and c.craftCrafts[1].api == "craft" and c.craftCrafts[1].index == 1,
    "Enchant clicked DoCraft(1)")

  -- 1-click Disenchant secure button (type="spell", spell="Disenchant", combat-safe!)
  check(w.actionBtn ~= nil and shown(w.actionBtn), "Disenchant action button shown")
  check(w.actionBtn:GetAttribute("type") == "spell", "Disenchant button type == spell")
  check(w.actionBtn:GetAttribute("spell") == "Disenchant", "Disenchant button spell == Disenchant")
  check(w.actionBtn:IsEnabled() == true, "Disenchant enabled out of combat")

  -- Entering combat cleanly disables Disenchant without any blocked action, and updates tooltip
  FakeGame.enterCombat(c)
  check(w.actionBtn:IsEnabled() == false, "Disenchant disabled cleanly in combat")
  check(#c.blocked == 0, "entering combat with Disenchant causes zero blocked actions")
  w.actionBtn:GetScript("OnEnter")(w.actionBtn)
  check(tostring(c.env.GameTooltip._text):find("In Combat", 1, true) ~= nil, "Disenchant combat tooltip explains combat disable")
  w.actionBtn:GetScript("OnLeave")(w.actionBtn)
  FakeGame.leaveCombat(c)
  check(w.actionBtn:IsEnabled() == true, "Disenchant re-enabled after combat")
  w.actionBtn:GetScript("OnEnter")(w.actionBtn)
  check(tostring(c.env.GameTooltip._text) == "Disenchant", "Disenchant normal tooltip restored out of combat")
  w.actionBtn:GetScript("OnLeave")(w.actionBtn)

  -- Blizzard UI fallback + reopen icon on Classic CraftFrame
  FakeGame.click(c, w.blizzardBtn)
  run(0.05)
  check(not PS.isOpen("enchanting"), "Blizzard UI fallback hides Enchanter's Sanctum")
  check(c.craftOpen == true, "Blizzard UI fallback keeps Craft session open")
  check(c.env.CraftFrame:GetParent() == c.env.UIParent and c.env.CraftFrame:IsVisible() == true, "CraftFrame restored & visible")
  check(PS.reopenIcon and shown(PS.reopenIcon), "Reopen icon shown beside CraftFrame")
  FakeGame.click(c, PS.reopenIcon)
  run(0.05)
  check(PS.isOpen("enchanting") and PS.isHidden(c.env.CraftFrame) and c.env.CraftFrame:GetAlpha() == 0, "Reopen icon returns to Enchanter's Sanctum")

  -- ESC closes Enchanting Craft session cleanly without UISpecialFrames
  FakeGame.pressEscape(c)
  run(0.05)
  check(not PS.isOpen("enchanting"), "ESC closes Enchanter's Sanctum")
  check(c.craftOpen == false, "ESC calls CloseCraft")
  check(c.env.CraftFrame:GetParent() == c.env.UIParent, "ESC restores CraftFrame parent")
  check(#c.env.UISpecialFrames == 0, "ESC never touches UISpecialFrames")
  check(#FakeGame.tainted(c) == 0, "zero taint on Classic CraftFrame override")
  check(#c.blocked == 0, "zero blocked actions")

  -- Load-On-Demand Blizzard_CraftUI race
  local cLod = makeClient({ delayCraftUI = true })
  local PSLod = cLod.ns.profStudio
  check(cLod.env.CraftFrame == nil, "CraftFrame not loaded yet")
  cLod.openCraft(makeEnchantingCraft(300, 300))
  run(0.05)
  check(PSLod.isOpen("enchanting"), "Sanctum opens even before Blizzard_CraftUI loads")
  cLod.loadCraftUI()
  cLod.env.CraftFrame:Show()
  run(0.1)
  check(PSLod.isHidden(cLod.env.CraftFrame) and cLod.env.CraftFrame:GetAlpha() == 0,
    "ADDON_LOADED immediately hides late-loaded CraftFrame")
  check(#FakeGame.tainted(cLod) == 0, "zero taint on CraftUI Load-On-Demand race")

  -- Retail / 12.0 C_TradeSkillUI Enchanting (ProfessionsFrame override + CraftRecipe) + LOD Professions race
  local c12 = makeClient({ modernTradeSkill = true, delayProfessionsUI = true })
  local PS12 = c12.ns.profStudio
  check(c12.env.ProfessionsFrame == nil, "ProfessionsFrame not loaded yet")
  c12.openTradeSkill(makeEnchantingCraft(300, 300))
  run(0.1)
  check(PS12.isOpen("enchanting"), "12.0 C_TradeSkillUI Enchanting opens Enchanter's Sanctum")
  c12.loadTradeSkillUI(true)
  c12.env.ProfessionsFrame:Show()
  run(0.1)
  check(PS12.isHidden(c12.env.ProfessionsFrame) and c12.env.ProfessionsFrame:GetAlpha() == 0,
    "12.0 ADDON_LOADED hides late-loaded ProfessionsFrame for Enchanting")
  FakeGame.click(c12, PS12.getWindow("enchanting").craftOneBtn)
  check(#c12.tradeSkillCrafts == 1 and c12.tradeSkillCrafts[1].api == "modern" and c12.tradeSkillCrafts[1].recipeID == 20034,
    "12.0 Enchanting invokes C_TradeSkillUI.CraftRecipe")
  check(#FakeGame.tainted(c12) == 0, "zero taint on 12.0 Enchanting override")

  -- Load-On-Demand Blizzard_TradeSkillUI race for Alchemy
  local cTsLod = makeClient({ delayTradeSkillUI = true })
  local PSTsLod = cTsLod.ns.profStudio
  check(cTsLod.env.TradeSkillFrame == nil, "TradeSkillFrame not loaded yet")
  cTsLod.openTradeSkill(makeAlchemyTS(300, 300))
  run(0.05)
  check(PSTsLod.isOpen("alchemy"), "Alchemy opens even before Blizzard_TradeSkillUI loads")
  cTsLod.loadTradeSkillUI(false)
  cTsLod.env.TradeSkillFrame:Show()
  run(0.1)
  check(PSTsLod.isHidden(cTsLod.env.TradeSkillFrame) and cTsLod.env.TradeSkillFrame:GetAlpha() == 0,
    "ADDON_LOADED immediately hides late-loaded TradeSkillFrame for Alchemy")
  check(#FakeGame.tainted(cTsLod) == 0, "zero taint on TradeSkillUI Load-On-Demand race")
end

-- ---------------------- 4. Mats-in-Bags Jump, Smart Ranking, Search, Filters, Stepper & Commands --
do
  local c = makeClient()
  local PS = c.ns.profStudio
  c.openTradeSkill(makeAlchemyTS(300, 300))
  run(0.1)
  local w = PS.getWindow("alchemy")

  -- Live Mats-in-Bags counts
  local counts = PS.matCounts("alchemy")
  check(counts[13468] == 4, "Black Lotus count = 4")
  check(counts[13463] == 20, "Dreamfoil count = 20")
  check(counts[13465] == 16, "Mountain Silversage count = 16")
  check(counts[13466] == 10, "Plaguebloom count = 10")
  check(counts[8846] == 0, "Gromsblood count = 0")

  -- Maxed (300/300): Ready craftables first, highest-tier / highest-reagent-value (Flask of Supreme Power) #1!
  check(w.filter == "ready", "Defaults to Ready filter when craftables exist")
  check(w.visibleRecipes[1].name == "Flask of Supreme Power",
    "Maxed Alchemy ranks Flask of Supreme Power #1, got " .. tostring(w.visibleRecipes[1] and w.visibleRecipes[1].name))
  check(w.selectedRecipe.name == "Flask of Supreme Power", "Auto-selects #1 recipe")

  -- Direction A: Alchemy top strip uses Purpose Category Tabs (All | Flasks | Elixirs | Potions | Transmutes | Misc)
  check(#w.workbenchTabList >= 6, "Alchemy renders Purpose Category workbench tabs")
  local elixTab, miscTab = w.workbenchBtns.elixirs, w.workbenchBtns.misc
  check(elixTab ~= nil and miscTab ~= nil, "Alchemy has Elixirs and Misc purpose tabs")
  FakeGame.click(c, elixTab)
  check(w.workbenchTab == "elixirs", "Clicking Elixirs purpose tab activates 'elixirs'")
  check(#w.visibleRecipes == 1 and w.visibleRecipes[1].name == "Elixir of the Mongoose",
    "Elixirs tab filters Ready recipes to Elixir of the Mongoose, got " .. tostring(w.visibleRecipes[1] and w.visibleRecipes[1].name))
  FakeGame.click(c, elixTab)
  check(w.workbenchTab == "all", "Clicking active purpose tab toggles back to 'all'")

  -- Left filter bar: Skill-Up, All, Ready (combinable with top workbench tabs!)
  FakeGame.click(c, w.filterBtns.skillups)
  check(w.filter == "skillups", "Skill-Up pill active")
  for _, r in ipairs(w.visibleRecipes) do
    check(r.isSkillUp == true, "Skill-Up pill only shows skill-up recipes")
  end
  FakeGame.click(c, w.filterBtns.all)
  FakeGame.click(c, miscTab)
  check(w.workbenchTab == "misc" and #w.visibleRecipes >= 1 and w.visibleRecipes[1].name == "Frost Oil",
    "All + Misc tab reveals Frost Oil cleanly, got " .. tostring(w.visibleRecipes[1] and w.visibleRecipes[1].name))
  FakeGame.click(c, miscTab)

  -- Search box narrows live
  FakeGame.click(c, w.filterBtns.all)
  w.search:Type("mongoose")
  check(#w.visibleRecipes == 1 and w.visibleRecipes[1].name == "Elixir of the Mongoose", "Search filters live")
  w.search:Type("")

  -- Quantity stepper (-, EditBox, +, Max) + Brew N + Craft All (N)
  FakeGame.click(c, w.filterBtns.ready)
  FakeGame.click(c, w.recipeRows[1])
  -- Flask of Supreme Power: 4 Lotus, 20 Dreamfoil (20/4=5), 16 Silversage (16/2=8) -> max 4 craftable
  check(w.selectedRecipe.name == "Flask of Supreme Power", "Back on Flask of Supreme Power")
  check(w.craftOneBtn.labelText:GetText() == "Brew 1", "Primary button says 'Brew 1'")
  check(w.craftAllBtn.labelText:GetText() == "Craft All (4)", "Craft All button says 'Craft All (4)'")
  FakeGame.click(c, w.qtyPlusBtn)
  check(w.craftQty == 2 and w.craftOneBtn.labelText:GetText() == "Brew 2", "+ increments qty to 2")
  FakeGame.click(c, w.qtyMinusBtn)
  check(w.craftQty == 1 and w.craftOneBtn.labelText:GetText() == "Brew 1", "- decrements qty to 1")
  FakeGame.click(c, w.qtyMaxBtn)
  check(w.craftQty == 4 and w.craftOneBtn.labelText:GetText() == "Brew 4", "Max sets qty to 4")
  w.qtyInput:Type("3")
  check(w.craftQty == 3 and w.craftOneBtn.labelText:GetText() == "Brew 3", "EditBox sets qty to 3")
  FakeGame.click(c, w.craftOneBtn)
  check(#c.tradeSkillCrafts == 1 and c.tradeSkillCrafts[1].count == 3, "Brew 3 called DoTradeSkill(idx, 3)")
  FakeGame.click(c, w.craftAllBtn)
  check(#c.tradeSkillCrafts == 2 and c.tradeSkillCrafts[2].count == 4, "Craft All called DoTradeSkill(idx, 4)")

  -- Leveling ranking (275/300): optimal skill-up (Major Mana Potion) ranks above trivial Flask!
  c.openTradeSkill(makeAlchemyTS(275, 300))
  run(0.1)
  check(w.visibleRecipes[1].name == "Major Mana Potion",
    "While leveling (275/300), optimal skill-up ranks #1 over trivial Flask, got " .. tostring(w.visibleRecipes[1].name))
  check(w.visibleRecipes[2].name == "Elixir of the Mongoose",
    "While leveling, medium skill-up ranks #2, got " .. tostring(w.visibleRecipes[2].name))

  -- Per-profession toggle persistence in FantasyForceCharDB.profUiReplace[key] + PS.command
  PS.command("alchemy", "off")
  check(PS.replaces("alchemy") == false, "command 'off' disables alchemy override")
  check(c.env.FantasyForceCharDB.profUiReplace.alchemy == false, "persisted in FantasyForceCharDB.profUiReplace.alchemy")
  check(PS.replaces("blacksmithing") == true, "other professions remain enabled")
  check(not PS.isOpen("alchemy") and c.env.TradeSkillFrame:GetParent() == c.env.UIParent, "turning off restores Blizzard UI live")

  PS.command("alchemy", "on")
  check(PS.replaces("alchemy") == true and PS.isOpen("alchemy"), "command 'on' re-enables and opens live")

  PS.command("alchemy", "toggle")
  check(PS.replaces("alchemy") == false, "command 'toggle' flips off")
  PS.command("alchemy", "toggle")
  check(PS.replaces("alchemy") == true, "command 'toggle' flips back on")
  PS.command("alchemy", "status")

  PS.command("alchemy", "blizz")
  check(not PS.isOpen("alchemy") and c.env.TradeSkillFrame:IsVisible() == true, "command 'blizz' switches to Blizzard UI")
  c.closeTradeSkill()
  run(0.05)

  -- Standalone preview via PS.command("tailoring", "") -> secure Open Tailoring button
  PS.command("tailoring", "")
  check(PS.isOpen("tailoring"), "PS.command standalone opens Weaver's Loom")
  local tw = PS.getWindow("tailoring")
  check(shown(tw.openProfBtn), "Standalone shows secure Open Tailoring button")
  check(tw.openProfBtn:GetAttribute("type") == "spell" and tw.openProfBtn:GetAttribute("spell") == "Tailoring",
    "Standalone Open button casts Tailoring")
  PS.command("tailoring", "")
  check(not PS.isOpen("tailoring"), "Second PS.command toggles closed")
end

-- ------------------------------------------- 5. All 7 Deterministic Animation Profiles (0 Idle CPU!) --
do
  local c = makeClient()
  local PS = c.ns.profStudio

  local animCases = {
    {
      key = "alchemy", prof = "Alchemy", recipe = "Flask of Supreme Power", spellId = 17637, unit = "elixirs", past = "Brewed",
      checkActive = function(w)
        check(shown(w.fx.underGlow) and w.fx.underGlow:GetAlpha() > 0.05, "alchemy under-retort burner glow active")
        local n = 0
        for _, sp in ipairs(w.fx.wisps or {}) do if shown(sp) and sp:GetAlpha() > 0.05 then n = n + 1 end end
        check(n == 3, "alchemy 3 rising vapor wisps active, got " .. n)
      end,
      checkRest = function(w)
        check(not shown(w.fx.underGlow), "alchemy burner glow hidden at rest")
        for _, sp in ipairs(w.fx.wisps or {}) do check(not shown(sp), "alchemy wisp hidden at rest") end
      end,
    },
    {
      key = "enchanting", prof = "Enchanting", recipe = "Enchant Weapon - Crusader", spellId = 20034, unit = "enchants", past = "Enchanted", craft = true,
      checkActive = function(w)
        check(shown(w.fx.sanctumHalo) and w.fx.sanctumHalo:GetAlpha() > 0.05, "enchanting sanctum halo active")
        local _, _, _, _, sy = w.signWrap:GetPoint(1)
        check(math.abs((sy or -28) - (-28)) > 0.5, "enchanting topper crystal levitates during craft")
        local n = 0
        for _, sp in ipairs(w.fx.orbitSparks or {}) do if shown(sp) and sp:GetAlpha() > 0.05 then n = n + 1 end end
        check(n == 3, "enchanting 3 orbiting rune sparkles active, got " .. n)
      end,
      checkRest = function(w)
        check(not shown(w.fx.sanctumHalo), "enchanting sanctum halo hidden at rest")
        local _, _, _, _, sy = w.signWrap:GetPoint(1)
        check(math.abs((sy or 0) - (-28)) < 0.001, "enchanting topper crystal restored to rest pose")
        for _, sp in ipairs(w.fx.orbitSparks or {}) do check(not shown(sp), "enchanting spark hidden at rest") end
      end,
    },
    {
      key = "engineering", prof = "Engineering", recipe = "Goblin Sapper Charge", spellId = 12755, unit = "gadgets", past = "Tinkered",
      checkActive = function(w)
        check(shown(w.fx.gearShimmer) and w.fx.gearShimmer:GetAlpha() > 0.05, "engineering rotating gear shimmer active")
        check(math.abs(w.fx.gearShimmer:GetRotation()) > 0.05, "engineering gear shimmer rotates via SetRotation")
        local ts, st = 0, 0
        for _, sp in ipairs(w.fx.teslaSparks or {}) do if shown(sp) and sp:GetAlpha() > 0.05 then ts = ts + 1 end end
        for _, sp in ipairs(w.fx.steamPuffs or {}) do if shown(sp) and sp:GetAlpha() > 0.05 then st = st + 1 end end
        check(ts >= 1 and st >= 1, "engineering tesla sparks and steam puffs active")
      end,
      checkRest = function(w)
        check(not shown(w.fx.gearShimmer), "engineering gear shimmer hidden at rest")
        for _, sp in ipairs(w.fx.teslaSparks or {}) do check(not shown(sp), "engineering tesla hidden at rest") end
        for _, sp in ipairs(w.fx.steamPuffs or {}) do check(not shown(sp), "engineering steam hidden at rest") end
      end,
    },
    {
      key = "blacksmithing", prof = "Blacksmithing", recipe = "Arcanite Reaper", spellId = 16745, unit = "pieces", past = "Forged",
      checkActive = function(w)
        check(shown(w.fx.forgeGlow) and w.fx.forgeGlow:GetAlpha() > 0.05, "blacksmithing forge under-glow active")
        local n = 0
        for _, sp in ipairs(w.fx.forgeSparks or {}) do if shown(sp) and sp:GetAlpha() > 0.05 then n = n + 1 end end
        check(n >= 2, "blacksmithing showering forge sparks active, got " .. n)
      end,
      checkFlare = function(w)
        check(shown(w.fx.hammerFlash) and w.fx.hammerFlash:GetAlpha() > 0.05, "blacksmithing hammer strike flash active on forge")
      end,
      checkRest = function(w)
        check(not shown(w.fx.forgeGlow), "blacksmithing forge glow hidden at rest")
        check(not shown(w.fx.hammerFlash), "blacksmithing hammer flash hidden at rest")
        for _, sp in ipairs(w.fx.forgeSparks or {}) do check(not shown(sp), "blacksmithing spark hidden at rest") end
      end,
    },
    {
      key = "tailoring", prof = "Tailoring", recipe = "Mooncloth Bag", spellId = 18449, unit = "garments", past = "Woven",
      checkActive = function(w)
        check(shown(w.fx.threadSweep) and w.fx.threadSweep:GetAlpha() > 0.05, "tailoring golden-silver thread sweep active")
        local n = 0
        for _, sp in ipairs(w.fx.silkMotes or {}) do if shown(sp) and sp:GetAlpha() > 0.05 then n = n + 1 end end
        check(n >= 2, "tailoring drifting silk motes active, got " .. n)
      end,
      checkRest = function(w)
        check(not shown(w.fx.threadSweep), "tailoring thread sweep hidden at rest")
        for _, sp in ipairs(w.fx.silkMotes or {}) do check(not shown(sp), "tailoring silk mote hidden at rest") end
      end,
    },
    {
      key = "leatherworking", prof = "Leatherworking", recipe = "Devilsaur Gauntlets", spellId = 19097, unit = "leathers", past = "Crafted",
      checkActive = function(w)
        check(shown(w.fx.burnishSweep) and w.fx.burnishSweep:GetAlpha() > 0.05, "leatherworking copper-amber burnish sweep active")
        check(shown(w.fx.stitchPulse) and w.fx.stitchPulse:GetAlpha() > 0.05, "leatherworking awl-stitch pulse active")
        local n = 0
        for _, sp in ipairs(w.fx.rivetSparks or {}) do if shown(sp) and sp:GetAlpha() > 0.05 then n = n + 1 end end
        check(n >= 1, "leatherworking brass rivet sparkles active")
      end,
      checkRest = function(w)
        check(not shown(w.fx.burnishSweep), "leatherworking burnish sweep hidden at rest")
        check(not shown(w.fx.stitchPulse), "leatherworking stitch pulse hidden at rest")
        for _, sp in ipairs(w.fx.rivetSparks or {}) do check(not shown(sp), "leatherworking rivet spark hidden at rest") end
      end,
    },
    {
      key = "smelting", prof = "Smelting", recipe = "Smelt Thorium", spellId = 16153, unit = "bars", past = "Smelted",
      checkActive = function(w)
        check(shown(w.fx.furnaceGlow) and w.fx.furnaceGlow:GetAlpha() > 0.05, "smelting molten-gold furnace glow active")
        local n = 0
        for _, sp in ipairs(w.fx.emberMotes or {}) do if shown(sp) and sp:GetAlpha() > 0.05 then n = n + 1 end end
        check(n >= 2, "smelting rising ember motes active, got " .. n)
      end,
      checkFlare = function(w)
        check(shown(w.fx.goldFlare) and w.fx.goldFlare:GetAlpha() > 0.05, "smelting liquid-gold flare active on smelt")
      end,
      checkRest = function(w)
        check(not shown(w.fx.furnaceGlow), "smelting furnace glow hidden at rest")
        check(not shown(w.fx.goldFlare), "smelting gold flare hidden at rest")
        for _, sp in ipairs(w.fx.emberMotes or {}) do check(not shown(sp), "smelting ember mote hidden at rest") end
      end,
    },
  }

  for _, tc in ipairs(animCases) do
    local payload = {
      prof = tc.prof,
      skill = 300,
      max = 300,
      list = { { id = tc.spellId, name = tc.recipe, skillType = "optimal", numAvailable = 5, reagents = {} } },
    }
    if tc.craft then
      c.openCraft(payload)
    else
      c.openTradeSkill(payload)
    end
    run(0.1)
    local w = PS.getWindow(tc.key)
    check(PS.isOpen(tc.key), tc.key .. " open for animation test")
    check(w.animFrame:GetScript("OnUpdate") == nil, tc.key .. " idle OnUpdate == nil (0 idle CPU)")

    -- Start crafting
    c.casting = {
      name = tc.recipe,
      text = tc.recipe,
      startTimeMS = now * 1000,
      endTimeMS = (now + 2.0) * 1000,
      spellId = tc.spellId,
    }
    c.fire("UNIT_SPELLCAST_START", "player", "cast-" .. tc.key, tc.spellId)
    check(w.anim.crafting ~= nil, tc.key .. " crafting anim started")
    check(w.animFrame:GetScript("OnUpdate") ~= nil, tc.key .. " OnUpdate attached while crafting")

    PS.stepAnim(0.35)
    check(shown(w.crestGlow) and w.crestGlow:GetAlpha() > 0.05, tc.key .. " crest glow active")
    tc.checkActive(w)

    -- Complete crafting
    c.casting = nil
    c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-" .. tc.key, tc.spellId)
    check(w.sessionCrafted == 1, tc.key .. " sessionCrafted == 1")
    check(tostring(w.sessionText:GetText()):find(tc.past .. " this session: 1", 1, true) ~= nil,
      tc.key .. " footer says '" .. tc.past .. " this session: 1 ...', got " .. tostring(w.sessionText:GetText()))

    PS.stepAnim(0.10)
    check(w.heroIconWrap:GetScale() > 1.05, tc.key .. " hero icon spring pop > 1.05x")
    check(shown(w.burstGlow) and shown(w.burstRing) and shown(w.burstTwinkle), tc.key .. " radial burst visible")
    check(shown(w.craftToastWrap) and tostring(w.craftToast:GetText()):find("+1 " .. tc.recipe, 1, true) ~= nil,
      tc.key .. " rising +1 toast visible")
    if tc.checkFlare then tc.checkFlare(w) end

    -- Step until settled -> full rest + OnUpdate == nil
    for _ = 1, 25 do PS.stepAnim(0.1) end
    check(not PS.hasActiveAnim(tc.key), tc.key .. " animations settled")
    check(w.animFrame:GetScript("OnUpdate") == nil, tc.key .. " OnUpdate detached to nil on settle (0 idle CPU)")
    check(math.abs(w.heroIconWrap:GetScale() - 1.0) < 0.001, tc.key .. " hero icon restored to 1.0")
    check(not shown(w.craftToastWrap), tc.key .. " toast hidden after settle")
    tc.checkRest(w)

    -- Hide mid-craft also immediately clears OnUpdate to nil!
    c.casting = { name = tc.recipe, text = tc.recipe, startTimeMS = now * 1000, endTimeMS = (now + 2.0) * 1000, spellId = tc.spellId }
    c.fire("UNIT_SPELLCAST_START", "player", "cast2-" .. tc.key, tc.spellId)
    check(w.animFrame:GetScript("OnUpdate") ~= nil, tc.key .. " OnUpdate re-attached")
    if tc.craft then c.closeCraft() else c.closeTradeSkill() end
    run(0.05)
    check(w.animFrame:GetScript("OnUpdate") == nil, tc.key .. " OnUpdate cleared immediately on hide (0 idle CPU)")
    c.casting = nil
  end

  check(#FakeGame.tainted(c) == 0, "zero taint across all 7 animation profiles")
  check(#c.blocked == 0, "zero blocked actions across all 7 animation profiles")
end

-- ------------------------------------------- 10. Direct Switch Coexistence: Alchemy <-> Cooking <-> First Aid <-> Enchanting --
do
  local c = makeClient({ gamepad = true })
  local PS, COOK, FA = c.ns.profStudio, c.ns.cookingUI, c.ns.firstAidUI
  check(PS and COOK and FA, "ProfStudio, CookingUI, and FirstAidUI all loaded together")

  -- 1. Open Alchemy -> ProfStudio owns TradeSkillFrame
  c.openTradeSkill(makeAlchemyTS(300, 300))
  run(0.1)
  check(PS.isOpen("alchemy") and not COOK.isOpen() and not FA.isOpen(), "Alchemy opens only ProfStudio")
  check(PS.isHidden(c.env.TradeSkillFrame), "ProfStudio hides TradeSkillFrame for Alchemy")

  -- 2. Direct switch Alchemy -> Cooking -> CookingUI takes over cleanly without fighting
  c.openTradeSkill({ prof = "Cooking", skill = 300, max = 300, list = { { id = 18238, name = "Nightfin Soup", skillType = "optimal", reagents = {} } } })
  run(0.1)
  check(COOK.isOpen() and not PS.isOpen() and not FA.isOpen(), "Direct switch to Cooking opens only CookingUI")
  check(COOK.isHidden(c.env.TradeSkillFrame), "CookingUI holds TradeSkillFrame hidden")
  check(COOK.isHidden(c.env.TradeSkillFrame) and c.env.TradeSkillFrame:GetAlpha() == 0, "TradeSkillFrame stays hidden at alpha 0")

  -- 3. Direct switch Cooking -> First Aid -> FirstAidUI takes over cleanly
  c.openTradeSkill({ prof = "First Aid", skill = 300, max = 300, list = { { id = 18630, name = "Heavy Runecloth Bandage", skillType = "optimal", reagents = {} } } })
  run(0.1)
  check(FA.isOpen() and not COOK.isOpen() and not PS.isOpen(), "Direct switch to First Aid opens only FirstAidUI")
  check(FA.isHidden(c.env.TradeSkillFrame), "FirstAidUI holds TradeSkillFrame hidden")
  check(FA.isHidden(c.env.TradeSkillFrame) and c.env.TradeSkillFrame:GetAlpha() == 0, "TradeSkillFrame stays hidden at alpha 0 for First Aid")

  -- 4. Direct switch First Aid -> Alchemy -> ProfStudio takes over cleanly again
  c.openTradeSkill(makeAlchemyTS(300, 300))
  run(0.1)
  check(PS.isOpen("alchemy") and not COOK.isOpen() and not FA.isOpen(), "Direct switch back to Alchemy opens only ProfStudio")
  check(PS.isHidden(c.env.TradeSkillFrame), "ProfStudio holds TradeSkillFrame hidden again")

  -- 5. Close TradeSkill and open Classic CraftFrame Enchanting -> CraftFrame hidden & Enchanter's Sanctum opens
  c.closeTradeSkill()
  run(0.05)
  check(c.env.TradeSkillFrame:GetParent() == c.env.UIParent, "Closing restores TradeSkillFrame to UIParent")
  c.openCraft(makeEnchantingCraft(300, 300))
  run(0.1)
  check(PS.isOpen("enchanting") and PS.isHidden(c.env.CraftFrame), "Enchanting opens Enchanter's Sanctum via CraftFrame")
  c.closeCraft()
  run(0.05)
  check(not PS.isOpen() and c.env.CraftFrame:GetParent() == c.env.UIParent, "Closing Craft restores CraftFrame to UIParent")

  -- 6. Slash commands + Options master toggle "Replace Primary Profession UIs (All 7)"
  local aliasChecks = {
    { "alchemy", "alchemy" }, { "alch", "alchemy" },
    { "enchanting", "enchanting" }, { "ench", "enchanting" },
    { "engineering", "engineering" }, { "eng", "engineering" },
    { "blacksmithing", "blacksmithing" }, { "smith", "blacksmithing" }, { "bs", "blacksmithing" },
    { "tailoring", "tailoring" }, { "tailor", "tailoring" },
    { "leatherworking", "leatherworking" }, { "lw", "leatherworking" },
    { "smelting", "smelting" }, { "smelt", "smelting" }, { "mining", "smelting" },
  }
  for _, pair in ipairs(aliasChecks) do
    c.slash(pair[1])
    check(PS.isOpen(pair[2]), "/ff " .. pair[1] .. " must open " .. pair[2])
    c.slash(pair[1])
    check(not PS.isOpen(pair[2]), "/ff " .. pair[1] .. " second call must close " .. pair[2])
  end

  c.slash("options")
  local o = c.ns.ff.panel.options
  check(o.profReplace ~= nil and shown(o.profReplace), "Options shows Replace Primary Profession UIs checkbox")
  check(o.profReplace:GetChecked(), "Master toggle defaults ON")
  FakeGame.click(c, o.profReplace)
  check(not o.profReplace:GetChecked(), "Unchecking master toggle sets unchecked")
  for _, k in ipairs(PS.keys()) do
    check(not PS.replaces(k), "Unchecking master toggle disables " .. k)
  end
  FakeGame.click(c, o.profReplace)
  check(o.profReplace:GetChecked(), "Re-checking master toggle sets checked")
  for _, k in ipairs(PS.keys()) do
    check(PS.replaces(k), "Re-checking master toggle enables " .. k)
  end
  -- RC29 regression: partial off (e.g. enchanting/tailoring false while poisons true) shows master toggle unchecked,
  -- and clicking it once re-enables all professions; opening a per-prof-off profession still shows FF UI back button.
  PS.setReplaces("enchanting", false)
  PS.setReplaces("tailoring", false)
  c.ns.ff.panel.refreshOptions()
  check(not o.profReplace:GetChecked(), "RC29: partial off (enchanting/tailoring off, poisons on) shows master toggle unchecked")
  FakeGame.click(c, o.profReplace)
  check(o.profReplace:GetChecked() and PS.replaces("enchanting") and PS.replaces("tailoring"),
    "RC29: clicking unchecked master toggle re-enables enchanting and tailoring")

  check(#FakeGame.tainted(c) == 0, "coexistence & wiring: zero taint")
  check(#c.blocked == 0, "coexistence & wiring: zero blocked actions")
  check(#(c.env.UISpecialFrames or {}) == 0, "coexistence & wiring: zero UISpecialFrames")
end

-- ------------------------------------------- 10. RP Pie / SecureClick Deferred Open (Enchanting Crash Fix) --
do
  local c = makeClient()
  local PS = c.ns.profStudio
  c.ns.rpWheel = { isOpen = true }
  c.openCraft(makeEnchantingCraft(300, 300))
  -- Synchronously during the pie's SecureActionButtonTemplate click: session recorded, ZERO sync makeWindow/SetParent
  check(PS.session.open and PS.session.key == "enchanting", "pie CRAFT_SHOW records enchanting session immediately")
  check(not PS.isOpen("enchanting"), "pie CRAFT_SHOW defers PS.open out of secure click stack")
  check(c.env.CraftFrame:GetParent() == c.env.UIParent, "pie CRAFT_SHOW defers CraftFrame SetParent out of secure click stack")
  -- Pie PostClick closes wheel, then next frame after(0) timer fires cleanly outside SecureHandlerWrapScript
  c.ns.rpWheel.isOpen = false
  run(0.05)
  check(PS.isOpen("enchanting"), "deferred after(0) opens Enchanter's Sanctum once pie closes")
  check(PS.isHidden(c.env.CraftFrame), "deferred after(0) hides CraftFrame cleanly")
  check(#FakeGame.tainted(c) == 0, "pie Enchanting open: zero taint")
  check(#c.blocked == 0, "pie Enchanting open: zero blocked actions")
  check(#(c.env.UISpecialFrames or {}) == 0, "pie Enchanting open: zero UISpecialFrames")
end

-- ------------------------------------------- 11. CraftFrame OnHide -> CloseCraft Non-Trigger Regression --
do
  local c = makeClient()
  local PS = c.ns.profStudio
  local onHideFired = 0
  c.env.CraftFrame:HookScript("OnHide", function()
    onHideFired = onHideFired + 1
    c.env.CloseCraft()
  end)
  c.openCraft(makeEnchantingCraft(300, 300))
  run(0.1)
  check(onHideFired == 0, "hiding CraftFrame off-screen must NOT trigger Blizzard OnHide -> CloseCraft")
  check(PS.isOpen("enchanting"), "Enchanter's Sanctum stays open instead of instantly closing")
  check(PS.isHidden(c.env.CraftFrame) and c.env.CraftFrame:GetAlpha() == 0, "CraftFrame is invisible at alpha 0")
  -- Switching to Blizzard UI restores full alpha & UIParent cleanly
  PS.showBlizzardUI("enchanting")
  check(c.env.CraftFrame:GetParent() == c.env.UIParent and c.env.CraftFrame:GetAlpha() == 1, "Blizzard UI restores CraftFrame alpha=1 and UIParent")
end


-- ------------------------------------------- 12. Build 41 Polish: Hero Buttons, Wide Uncluttered Rows, Vertical Bounds & Uncached Reagent Auto-Load --
do
  local c = makeClient()
  local PS = c.ns.profStudio
  local BS = c.ns.btnSkin

  -- 12a. Enchanting: 38px Morpheus hero buttons (Enchant + Disenchant side-by-side) & uncluttered wide recipe row Line 1
  c.openCraft(makeEnchantingCraft(300, 300))
  run(0.35)
  local ew = PS.getWindow("enchanting")
  check(ew.leftW == 344 and ew.rightW == 456, "ProfStudio Modern Forever Slate panes: leftW=344, rightW=456 (12px gutter)")
  check(ew.craftOneBtn:GetHeight() >= 38 and ew.craftOneBtn:GetWidth() >= 320 and ew.craftOneBtn._ffBtnSkin.hero == true, "Enchant button is full-width hero")
  check(ew.craftOneBtn.labelText._fontFile == BS.GAME_FONT, "Enchant button uses crisp FRIZQT__.TTF hero font")
  check(ew.actionBtn and ew.actionBtn:GetWidth() == 22 and ew.actionBtn:GetHeight() == 22 and ew.actionBtn.iconTex ~= nil, "Disenchant button is compact 22x22 icon button in footer corner")
  local dePt, _, _, deX, deY = ew.actionBtn:GetPoint(1)
  check(dePt == "BOTTOMRIGHT", "Disenchant button anchored BOTTOMRIGHT of rightWell, got " .. tostring(dePt))
  check(deX == -14 and deY == 12, "Disenchant sits cleanly in bottom-right footer corner, got " .. tostring(deX) .. "," .. tostring(deY))
  local sL = select(4, ew.sessionText:GetPoint(1))
  local sR = select(4, ew.sessionText:GetPoint(2))
  check(sL == -sR, "Enchanting footer text has symmetric insets (centred under the well), got " .. tostring(sL) .. "/" .. tostring(sR))
  check(PS.LIST_ROW_H == 24 and PS.LIST_ROWS * PS.LIST_ROW_H + (PS.LIST_ROWS - 1) * PS.LIST_ROW_GAP + 52 <= 470 - 6,
    "16 single-line 24px recipe rows fit cleanly inside 470px left pane")
  check(ew.openProfBtn:GetHeight() == 38 and ew.openProfBtn._ffBtnSkin.hero == true, "Standalone Open Enchanting button is 38px hero")
  -- Single-line 24px row: muted AD pill sits RIGHT inline before craftable count
  local r1 = ew.recipeRows[1]
  check(r1 and shown(r1), "Enchanting row 1 shown")
  local adPt = r1.adBadge:GetPoint(1)
  check(adPt == "RIGHT", "Trade Ad pill anchored RIGHT inline on 24px row, got " .. tostring(adPt))
  check(r1.name:GetWidth() >= 200,
    "Wide single-line recipe title width >= 200px, got " .. tostring(r1.name:GetWidth()))
  c.closeCraft()
  run(0.05)

  -- 12b. Alchemy 4-reagent Modern Forever Slate geometry: ZERO overlap across reagentBox -> textured progressTrack -> docked ctrlBox (qtyRow beside 38px hero buttons)
  c.openTradeSkill(makeAlchemyTS(300, 300))
  run(0.35)
  local aw = PS.getWindow("alchemy")
  check(aw.craftOneBtn:GetHeight() == 38 and aw.craftAllBtn:GetHeight() == 38, "Alchemy Brew & Craft All are 38px hero buttons")
  check(aw.craftAllBtn.labelText._fontFile == BS.GAME_FONT, "Craft All uses crisp FRIZQT__.TTF hero font")
  local _, regBoxY = select(4, aw.reagentBox:GetPoint(1))
  local regBoxBot = regBoxY - aw.reagentBox:GetHeight()
  local _, r4Y = select(4, aw.reagentRows[4]:GetPoint(1))
  local r4Bot = regBoxY + r4Y - aw.reagentRows[4]:GetHeight()
  local _, progY = select(4, aw.progressTrack:GetPoint(1))
  local progBot = progY - aw.progressTrack:GetHeight()
  local _, ctrlY = select(4, aw.ctrlBox:GetPoint(1))
  local ql, _, qw = FakeGame.rect(c, aw.qtyRow)
  local b1l = FakeGame.rect(c, aw.craftOneBtn)
  check(r4Bot >= regBoxBot - 0.5, "Reagent row 4 fits inside reagentBox: " .. tostring(r4Bot) .. " >= " .. tostring(regBoxBot))
  check(regBoxBot >= progY + 6, "reagentBox has >= 6px gap above progressTrack: " .. tostring(regBoxBot) .. " vs " .. tostring(progY))
  check(progBot >= ctrlY + 10, "textured progressTrack has >= 10px gap above docked craft bar: " .. tostring(progBot) .. " vs " .. tostring(ctrlY))
  check(ql + qw + 6 <= b1l, "docked qtyRow sits cleanly left of 38px hero buttons: " .. tostring(ql + qw) .. " vs " .. tostring(b1l))
  check(aw.progressFill and aw.progressFill:GetTexture() == BS.TEX_BAR_FILL, "Alchemy progressTrack keeps textured BarFill.tga fill")

  -- 12c. Uncached reagent resolver: GetItemInfo nil -> RequestLoadItemDataByID -> GET_ITEM_INFO_RECEIVED -> auto-refresh
  local reqIds = {}
  c.env.C_Item = c.env.C_Item or {}
  c.env.C_Item.RequestLoadItemDataByID = function(id) reqIds[#reqIds + 1] = id end
  local origRegLink = c.env.GetTradeSkillReagentItemLink
  c.env.GetTradeSkillReagentItemLink = function(i, j)
    return origRegLink(i, j) or "|cffffffff|Hitem:88401::::|h[]|h|r"
  end
  c.openTradeSkill({
    prof = "Alchemy",
    skill = 300,
    max = 300,
    list = {
      { id = 99801, name = "Elixir of Hidden Lore", skillType = "optimal",
        reagents = { { id = 88401, count = 2 } } },
    },
  })
  run(0.10)
  check(aw.reagentRows[1] and aw.reagentRows[1].name:GetText() == "Reagent 1",
    "initially uncached reagent shows fallback Item 88401, got " .. tostring(aw.reagentRows[1] and aw.reagentRows[1].name:GetText()))
  local sawReq = false
  for _, rid in ipairs(reqIds) do if rid == 88401 then sawReq = true end end
  check(sawReq, "RequestLoadItemDataByID(88401) requested for uncached reagent")
  c.opts.items[88401] = { name = "Sungrass", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_18" }
  c.fire("GET_ITEM_INFO_RECEIVED", 88401, true)
  run(0.15)
  check(aw.reagentRows[1].name:GetText() == "Sungrass",
    "GET_ITEM_INFO_RECEIVED auto-refreshes reagent detail row to 'Sungrass', got " .. tostring(aw.reagentRows[1].name:GetText()))
  check(tostring(aw.recipeRows[1].sub:GetText()):find("Sungrass", 1, true) ~= nil,
    "GET_ITEM_INFO_RECEIVED auto-refreshes left recipe sub-line with 'Sungrass', got " .. tostring(aw.recipeRows[1].sub:GetText()))
  c.closeTradeSkill()
  run(0.05)

  check(#FakeGame.tainted(c) == 0, "Build 41 ProfStudio polish: zero taint")
  check(#c.blocked == 0, "Build 41 ProfStudio polish: zero blocked")
end

-- ------------------------------------------- 13. Scrollable 8-Reagent List --
do
  local c = makeClient()
  local PS = c.ns.profStudio
  c.openTradeSkill({
    prof = "Alchemy",
    skill = 300,
    max = 300,
    list = {
      { id = 99810, name = "Flask of Endless Elements", skillType = "optimal", item = 13512,
        reagents = {
          { id = 13468, count = 1 }, { id = 13463, count = 2 }, { id = 13465, count = 2 }, { id = 13466, count = 2 },
          { id = 8846, count = 1 }, { id = 13512, count = 1 }, { id = 13447, count = 1 }, { id = 13444, count = 1 },
        } },
      { id = 99811, name = "Minor Tonic", skillType = "trivial", item = 929,
        reagents = { { id = 13463, count = 1 } } },
    },
  })
  run(0.15)
  local w = PS.getWindow("alchemy")
  FakeGame.click(c, w.filterBtns.all)
  for i = 1, PS.LIST_ROWS do
    if w.recipeRows[i].recipe and w.recipeRows[i].recipe.name == "Flask of Endless Elements" then
      FakeGame.click(c, w.recipeRows[i])
      break
    end
  end
  check(#w.selectedRecipe.reagents == 8, "ProfStudio stores all 8 reagents")
  check(w.reagentTitle:GetText() == "Reagents 1-6 of 8 (+2 more)", "Header reads 'Reagents 1-6 of 8 (+2 more)', got " .. tostring(w.reagentTitle:GetText()))
  check(w.reagentScrollTrack:IsShown(), "Scrollbar shown for 8 reagents")
  w.reagentBox:GetScript("OnMouseWheel")(w.reagentBox, -2)
  check(w.reagentScroll == 2 and w.reagentTitle:GetText() == "Reagents 3-8 of 8", "Scrolls cleanly to 3-8 of 8")
  check(w.reagentRows[6].reagent.id == 13444, "Row 6 binds reagent #8")
  for i = 1, PS.LIST_ROWS do
    if w.recipeRows[i].recipe and w.recipeRows[i].recipe.name == "Minor Tonic" then
      FakeGame.click(c, w.recipeRows[i])
      break
    end
  end
  check(w.reagentScroll == 0 and not w.reagentScrollTrack:IsShown() and w.reagentTitle:GetText() == "Reagents",
    "Switching to 1-reagent recipe resets scroll, hides scrollbar, restores header")
  c.closeTradeSkill()
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "ProfStudio 8-reagent scroll clean")
end

-- ---------------------------------------- Enchanting batch crafting (Enchanted Leather, etc.) --
do
  local c = makeClient()
  local PS = c.ns.profStudio
  local craftCalls = {}
  c.env.DoCraft = function(idx, n) craftCalls[#craftCalls + 1] = { idx = idx, n = n } end
  -- uses default makeClient bags (Illusion Dust 16204)



  c.openCraft({
    prof = "Enchanting", skill = 300, max = 300,
    list = {
      { id = 22749, name = "Enchant Weapon - Spell Power", skillType = "optimal",
        reagents = { { id = 14344, count = 2 }, { id = 16203, count = 4 } } },
      { id = 17180, name = "Enchanted Leather", skillType = "trivial", item = 12810,
        reagents = { { id = 16204, count = 1 } } },
    },
  })
  run(0.15)
  local w = PS.getWindow("enchanting")
  check(w and w.frame:IsShown(), "Enchanting studio opens")
  FakeGame.click(c, w.filterBtns.all)
  for i = 1, PS.LIST_ROWS do
    if w.recipeRows[i].recipe and w.recipeRows[i].recipe.name == "Enchant Weapon - Spell Power" then
      FakeGame.click(c, w.recipeRows[i])
      break
    end
  end
  check(not w.qtyRow:IsShown() and not w.craftAllBtn:IsShown(), "Gear enchant hides qtyRow & craftAllBtn")
  check(w.craftOneBtn.labelText:GetText() == "Enchant", "Gear enchant button reads Enchant")
  for i = 1, PS.LIST_ROWS do
    if w.recipeRows[i].recipe and w.recipeRows[i].recipe.name == "Enchanted Leather" then
      FakeGame.click(c, w.recipeRows[i])
      break
    end
  end
  check(w.qtyRow:IsShown() and w.craftAllBtn:IsShown(), "Enchanted Leather shows qtyRow & craftAllBtn")
  local avail = w.selectedRecipe and w.selectedRecipe.numAvailable or 0; check(avail >= 3 and w.craftAllBtn.labelText:GetText() == ("Craft All (" .. avail .. ")"), "Craft All shows avail: " .. tostring(w.craftAllBtn.labelText:GetText()))
  FakeGame.click(c, w.qtyPlusBtn)
  FakeGame.click(c, w.qtyPlusBtn)
  check(w.craftQty == 3 and w.craftOneBtn.labelText:GetText() == "Craft 3", "Quantity stepper sets Craft 3")
  craftCalls = {}
  FakeGame.click(c, w.craftOneBtn)
  check(#craftCalls == 1 and craftCalls[1].n == 3, "Craft 3 calls DoCraft(idx, 3)")
  craftCalls = {}
  FakeGame.click(c, w.craftAllBtn)
  check(#craftCalls == 1 and craftCalls[1].n == avail, "Craft All calls DoCraft(idx, avail)")
  c.closeCraft()
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "Enchanting batch craft clean")
end


-- ------------------------------------------- 14. Perf Regression Benchmark (200 Recipes, 15 Reagents, Burst + Bag Update) --
do
  local sharedRegs = {
    16204, 16203, 14344, 14343, 16202,
    11176, 11175, 11174, 11137, 11135,
    11134, 11083, 11082, 10940, 10939,
  }
  local perfBags = { [0] = {} }
  for i, id in ipairs(sharedRegs) do
    perfBags[0][i] = { id = id, count = 40 }
  end
  local c = makeClient({ bags = perfBags })
  local PS = c.ns.profStudio
  for i, id in ipairs(sharedRegs) do
    c.opts.items[id] = { name = "Arcane Reagent " .. i, quality = 1, icon = "Interface\\Icons\\INV_Enchant_DustIllusion" }
  end
  c.opts.items[12810] = { name = "Enchanted Leather", quality = 1, icon = "Interface\\Icons\\INV_Misc_Rune_05", ilvl = 55 }

  local bigList = {}
  for i = 1, 200 do
    local r1 = sharedRegs[((i - 1) % 15) + 1]
    local r2 = sharedRegs[((i + 3) % 15) + 1]
    local r3 = sharedRegs[((i + 7) % 15) + 1]
    bigList[i] = {
      id = 50000 + i,
      name = "Enchant Gear - Formula " .. string.format("%03d", i),
      skillType = (i <= 40 and "optimal") or (i <= 100 and "medium") or "trivial",
      item = 12810,
      reagents = {
        { id = r1, count = 2 },
        { id = r2, count = 1 },
        { id = r3, count = 3 },
      },
    }
  end

  local counts = { itemCount = 0, itemInfo = 0, craftInfo = 0, craftLink = 0, reagentInfo = 0 }
  local inFakeApi = 0
  local origGetItemCount = c.env.GetItemCount
  local origGetItemInfo = c.env.GetItemInfo
  local origGetCraftInfo = c.env.GetCraftInfo
  local origGetCraftItemLink = c.env.GetCraftItemLink
  local origGetCraftReagentInfo = c.env.GetCraftReagentInfo

  local function wrapCount(...)
    if inFakeApi == 0 then counts.itemCount = counts.itemCount + 1 end
    return origGetItemCount(...)
  end
  c.env.GetItemCount = wrapCount
  if c.env.C_Item then c.env.C_Item.GetItemCount = wrapCount end
  c.env.GetItemInfo = function(...) counts.itemInfo = counts.itemInfo + 1; return origGetItemInfo(...) end
  if c.env.C_Item then c.env.C_Item.GetItemInfo = c.env.GetItemInfo end
  c.env.GetCraftInfo = function(...)
    counts.craftInfo = counts.craftInfo + 1
    inFakeApi = inFakeApi + 1
    local a, b, d, e, f, g, h = origGetCraftInfo(...)
    inFakeApi = inFakeApi - 1
    return a, b, d, e, f, g, h
  end
  c.env.GetCraftItemLink = function(...) counts.craftLink = counts.craftLink + 1; return origGetCraftItemLink(...) end
  c.env.GetCraftReagentInfo = function(...)
    counts.reagentInfo = counts.reagentInfo + 1
    inFakeApi = inFakeApi + 1
    local a, b, d, e = origGetCraftReagentInfo(...)
    inFakeApi = inFakeApi - 1
    return a, b, d, e
  end

  -- Open 200-recipe Enchanting book + immediate 3-event CRAFT_SHOW -> CRAFT_UPDATE -> CRAFT_UPDATE burst!
  c.openCraft({ prof = "Enchanting", skill = 300, max = 300, list = bigList })
  c.fire("CRAFT_UPDATE")
  c.fire("CRAFT_UPDATE")
  run(0.25)

  local openCounts = {
    itemCount = counts.itemCount,
    itemInfo = counts.itemInfo,
    craftInfo = counts.craftInfo,
    reagentInfo = counts.reagentInfo,
  }
  print(string.format("prof-studio perf (200 recipes x 3 regs, 3-event open burst): addonGetItemCount=%d GetItemInfo=%d GetCraftInfo=%d GetCraftReagentInfo=%d",
    openCounts.itemCount, openCounts.itemInfo, openCounts.craftInfo, openCounts.reagentInfo))

  local w = PS.getWindow("enchanting")
  check(PS.isOpen("enchanting") and #w.allRecipes == 200, "200-recipe Enchanting book loaded")
  -- Addon GetItemCount: <=22 (15 unique reagents + mat chips, vs 1800+ before!)
  check(openCounts.itemCount <= 22, "GetItemCount memoized per scan (<=22 vs 1800+), got " .. openCounts.itemCount)
  -- GetItemInfo across entire addon: <=30 (vs 4450+ before!)
  check(openCounts.itemInfo <= 30, "GetItemInfo memoized across book (<=30 vs 4450+), got " .. openCounts.itemInfo)
  -- GetCraftInfo across entire addon: 600 (1x ProfStudio + 1x FantasyForce + 1x RpTradeAd, ZERO burst duplicates vs 2000 before!)
  check(openCounts.craftInfo <= 600, "CRAFT_UPDATE open burst skipped duplicate full scans across addon (<=600 vs 2000), got " .. openCounts.craftInfo)
  check(openCounts.reagentInfo <= 1200, "No duplicate reagent scans on CRAFT_UPDATE burst (<=1200 vs 3000), got " .. openCounts.reagentInfo)

  -- BAG_UPDATE_DELAYED fast count-only path (0 GetCraftInfo/Link/ReagentInfo calls!)
  counts.itemCount, counts.itemInfo, counts.craftInfo, counts.craftLink, counts.reagentInfo = 0, 0, 0, 0, 0
  perfBags[0][1].count = 4
  c.fire("BAG_UPDATE_DELAYED")
  run(0.15)
  print(string.format("prof-studio perf (BAG_UPDATE_DELAYED fast path): GetItemCount=%d GetItemInfo=%d GetCraftInfo=%d GetCraftItemLink=%d GetCraftReagentInfo=%d",
    counts.itemCount, counts.itemInfo, counts.craftInfo, counts.craftLink, counts.reagentInfo))
  check(counts.craftInfo == 0 and counts.craftLink == 0 and counts.reagentInfo == 0,
    "BAG_UPDATE_DELAYED uses fast count-only path with 0 full-scan Craft API calls")
  check(counts.itemCount <= 22, "BAG_UPDATE_DELAYED queries GetItemCount <= unique reagents, got " .. counts.itemCount)
  local foundF1
  for _, rec in ipairs(w.allRecipes) do
    if rec.name == "Enchant Gear - Formula 001" then foundF1 = rec break end
  end
  check(foundF1 and foundF1.numAvailable == 2, "Fast count-only refresh updated Formula 001 numAvailable to 2, got " .. tostring(foundF1 and foundF1.numAvailable))

  c.closeCraft()
  run(0.05)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "Perf benchmark clean")
end

-- ------------------------------------------- 15. Batch Remaining Time Display (Craft All Countdown + Interrupt) --
do
  local c = makeClient({
    bags = { [0] = { { id = 13465, count = 20 }, { id = 13466, count = 20 }, { id = 8925, count = 20 } } },
  })
  local PS = c.ns.profStudio
  c.env.DoTradeSkill = function() end
  c.openTradeSkill({
    prof = "Alchemy", skill = 300, max = 300,
    list = {
      { id = 17556, name = "Elixir of the Mongoose", skillType = "optimal", numAvailable = 10,
        reagents = { { id = 13465, count = 2 }, { id = 13466, count = 2 }, { id = 8925, count = 1 } } },
    },
  })
  run(0.15)
  local w = PS.getWindow("alchemy")
  check(PS.isOpen("alchemy"), "Alchemy open for batch timer test")

  FakeGame.click(c, w.craftAllBtn)
  check(w.batch and w.batch.active and w.batch.total == 10 and w.batch.done == 0, "Craft All records active batch (total=10)")

  local t0 = c.env.GetTime()
  c.casting = { name = "Elixir of the Mongoose", text = "Elixir of the Mongoose", startTimeMS = t0 * 1000, endTimeMS = (t0 + 2.0) * 1000, spellId = 17556 }
  c.fire("UNIT_SPELLCAST_START", "player", "b1", 17556)
  check(w.progressText:GetText() == "Crafting 1/10 - 20s left",
    "Progress bar shows 'Crafting 1/10 - 20s left', got: " .. tostring(w.progressText:GetText()))
  -- the batch's words in the bar alone: the footer under it keeps the session's count, whatever draws it
  local function once(n)
    check(w.sessionText:GetText() == "Brewed this session: " .. n .. " elixirs", "the footer keeps the session's count, got: " .. tostring(w.sessionText:GetText()))
  end
  once(0)
  PS.drawWindow("alchemy")
  once(0)

  PS.stepAnim(1.0)
  once(0)
  check(w.progressText:GetText() == "Crafting 1/10 - 19s left",
    "Progress bar ticks down to 19s left, got: " .. tostring(w.progressText:GetText()))

  c.casting = nil
  c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "b1", 17556)
  check(w.batch and w.batch.done == 1, "UNIT_SPELLCAST_SUCCEEDED increments batch.done to 1")
  local t1 = c.env.GetTime()
  c.casting = { name = "Elixir of the Mongoose", text = "Elixir of the Mongoose", startTimeMS = t1 * 1000, endTimeMS = (t1 + 2.0) * 1000, spellId = 17556 }
  c.fire("UNIT_SPELLCAST_START", "player", "b2", 17556)
  check(w.progressText:GetText() == "Crafting 2/10 - 18s left",
    "Second craft shows 'Crafting 2/10 - 18s left', got: " .. tostring(w.progressText:GetText()))
  once(1)

  c.casting = nil
  c.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "b2", 17556)
  check(w.batch == nil, "UNIT_SPELLCAST_INTERRUPTED clears batch cleanly")
  check(tostring(w.sessionText:GetText()):find("Brewed this session: 1", 1, true) ~= nil,
    "Interrupt restores session footer text, got: " .. tostring(w.sessionText:GetText()))
  for _ = 1, 25 do PS.stepAnim(0.1) end
  check(w.animFrame:GetScript("OnUpdate") == nil, "0 idle CPU after batch interrupt settles")

  c.closeTradeSkill()
  run(0.05)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "Batch remaining time test clean")
end

-- ------------------------------------------- 16. Director Notes M1, M2, M3 & Session Footer Overflow Fix --
do
  local c = makeClient()
  local PS = c.ns.profStudio
  c.openCraft(makeEnchantingCraft(300, 300))
  run(0.15)
  local w = PS.getWindow("enchanting")

  check(w.footerHint == nil, "M1: Click mat to jump hint removed completely")
  check(w.sessionText ~= nil and w.sessionPill == nil,
    "M1/R3: clean engraved sessionText spans beside Disenchant without second plaque box")
  w.sessionCrafted = 120
  PS.drawWindow("enchanting")
  check(w.sessionText:GetText() == "Enchanted this session: 120 enchants", "Session text supports 3-digit count")

  check(w.blizzardBtn and w.blizzardBtn:GetWidth() == 22 and w.blizzardBtn:GetHeight() == 22 and w.blizzardBtn.iconTex ~= nil,
    "M2: Blizzard UI shrunk to compact 22x22 icon-only header button")

  FakeGame.checkCenteredSkillBar(c, w, "enchanting")
  check(w.skillText:GetText() == "300 / 300", "M3: skill cartouche shows crisp '300 / 300', got: " .. tostring(w.skillText:GetText()))

  FakeGame.click(c, w.blizzardBtn)
  check(not PS.isOpen("enchanting") and c.env.CraftFrame:GetParent() == c.env.UIParent,
    "M2: Compact Blizzard UI button preserves 1-click fallback")

  c.closeCraft()
  run(0.05)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "M1/M2/M3 layout clean")
end

-- ------------------------------------------- 17. Recipe Favorites Persistence & Fav Filter Pill --
do
  local c = makeClient()
  local PS = c.ns.profStudio
  c.openCraft(makeEnchantingCraft(300, 300))
  run(0.15)
  local w = PS.getWindow("enchanting")
  FakeGame.click(c, w.filterBtns.all)
  check(w.favToggleBtn and w.filterBtns.fav == w.favToggleBtn and w.favToggleBtn.label:GetText() == "Favs", "Favs filter pill starts with 'Favs'")

  local r1 = w.recipeRows[1]
  local favName = r1.recipe.name
  check(r1.favBtn ~= nil, "Recipe row has clickable favorite star button")
  FakeGame.click(c, r1.favBtn)
  check(w.favToggleBtn.label:GetText() == "Favs (1)", "Favs filter pill updates count to 'Favs (1)'")
  check(c.env.FantasyForceCharDB and c.env.FantasyForceCharDB.profFavs and c.env.FantasyForceCharDB.profFavs.enchanting ~= nil,
    "Favorite persisted in FantasyForceCharDB.profFavs.enchanting")

  FakeGame.click(c, w.filterBtns.fav)
  check(#w.visibleRecipes == 1 and w.visibleRecipes[1].name == favName, "Fav filter shows only favorited recipe")

  c.closeCraft()
  run(0.05)
  c.openCraft(makeEnchantingCraft(300, 300))
  run(0.15)
  check(w.favToggleBtn.label:GetText() == "Favs (1)", "Favorite survives close/reopen")

  FakeGame.click(c, w.filterBtns.fav)
  check(w.heroFavBtn and w.heroFavBtn:IsShown(), "Hero header has clickable favorite star")
  FakeGame.click(c, w.heroFavBtn)
  check(w.favToggleBtn.label:GetText() == "Favs", "Unfavoriting resets Favs filter pill label")
  check(#w.visibleRecipes == 0 and w.leftEmpty:IsShown()
    and w.leftEmpty:GetText() == "No favorite recipes yet - click a star to pin one.",
    "Empty Fav filter shows helpful empty state")

  c.closeCraft()
  run(0.05)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "Favorites test clean")
end

-- ------------------------------------------- 18. Direction A Workbench Strip + Whole-Panel Cleanup Bundle --
do
  local c = makeClient({
    bags = {
      [0] = {
        { id = 14344, count = 4 },  -- Large Brilliant Shard
        { id = 16203, count = 4 },  -- Greater Eternal Essence
        { id = 16204, count = 10 }, -- Illusion Dust
        { id = 11176, count = 4 },  -- Dream Dust
        { id = 13468, count = 2 },  -- Black Lotus
        { id = 13463, count = 12 }, -- Dreamfoil
        { id = 13465, count = 8 },  -- Mountain Silversage
        { id = 15846, count = 1 },  -- Salt Shaker
        { id = 14047, count = 20 }, -- Runecloth
        { id = 10620, count = 12 }, -- Thorium Ore
      },
    },
    items = (function()
      local t = {}
      for k, v in pairs(ITEMS) do t[k] = v end
      t[15846] = { name = "Salt Shaker", quality = 1, icon = "Interface\\Icons\\INV_Egg_05" }
      t[15407] = { name = "Cured Rugged Hide", quality = 1, icon = "Interface\\Icons\\INV_Misc_Pelt_Bear_03" }
      t[14342] = { name = "Mooncloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_MoonRag_01" }
      t[12360] = { name = "Arcanite Bar", quality = 2, icon = "Interface\\Icons\\INV_Misc_StoneTablet_05" }
      t[16207] = { name = "Runed Arcanite Rod", quality = 1, icon = "Interface\\Icons\\INV_Wand_09" }
      t[20749] = { name = "Brilliant Wizard Oil", quality = 1, icon = "Interface\\Icons\\INV_Potion_105" }
      t[11287] = { name = "Lesser Magic Wand", quality = 2, icon = "Interface\\Icons\\INV_Staff_02" }
      t[12810] = { name = "Enchanted Leather", quality = 1, icon = "Interface\\Icons\\INV_Misc_LeatherScrap_06" }
      t[11811] = { name = "Smoking Heart of the Mountain", quality = 3, icon = "Interface\\Icons\\INV_Misc_Gem_Bloodstone_01" }
      return t
    end)(),
  })
  local PS = c.ns.profStudio

  -- 18a. Unified #11141a top utility strip + sleek workbench underline tabs inside leftWell across ALL 8 professions
  for _, key in ipairs(PS.keys()) do
    local w = PS.makeWindow(key)
    local fl, _, fw = FakeGame.rect(c, w.frame)
    local ll, _, lw = FakeGame.rect(c, w.leftWell)
    local controls = (#(w.workbenchTabList or {}) > 0) and w.workbenchTabList or w.matChips
    check(#controls > 0, key .. " has workbench tabs or matChips")
    if #(w.workbenchTabList or {}) > 0 then
      -- Underline workbench tabs sit cleanly inside leftWell with zero 2D overlap
      local rects = {}
      for idx, ctrl in ipairs(controls) do
        local l, b, cw, ch = FakeGame.rect(c, ctrl)
        check(l >= ll - 0.5 and (l + cw) <= ll + lw + 0.5,
          string.format("%s workbench tab #%d stays strictly inside leftWell (%.1f..%.1f vs %.1f..%.1f)", key, idx, l, l + cw, ll, ll + lw))
        rects[#rects + 1] = { l = l, r = l + cw, b = b, t = b + ch }
      end
      for i = 1, #rects do
        for j = i + 1, #rects do
          local a, b = rects[i], rects[j]
          check(not (a.l < b.r - 0.01 and b.l < a.r - 0.01 and a.b < b.t - 0.01 and b.b < a.t - 0.01),
            key .. " workbench tabs #" .. i .. " and #" .. j .. " do not overlap")
        end
      end
      -- Filter pills + right-aligned Guild Asks / Cooldown sit inside top utility strip with zero overlap
      local al, _, aw_ = FakeGame.rect(c, w.filterBtns.all)
      if w.guildAsksBtn then
        local gl = FakeGame.rect(c, w.guildAsksBtn)
        check(al + aw_ <= gl + 0.5, key .. ": top-strip filter pills clear Guild Asks button")
      end
    else
      -- Smelting matChips sit right-aligned on top utility strip cleanly clear of filter pills
      local al, _, aw_ = FakeGame.rect(c, w.filterBtns.all)
      local prevR = al + aw_
      for idx, ctrl in ipairs(controls) do
        local l, _, cw = FakeGame.rect(c, ctrl)
        check(l >= prevR - 0.1 and (l + cw) <= fl + PS.SAFE_R + 0.5,
          string.format("%s matChip #%d within top strip & non-overlapping (%.1f..%.1f, prevR=%.1f)", key, idx, l, l + cw, prevR))
        prevR = l + cw
      end
    end
  end

  -- 18b. Enchanting Gear Slot Workbench Strip: Weapon catches 1H+2H, Misc catch-all leaves ZERO orphans!
  local enchRecipes = {
    { id = 22749, name = "Enchant Weapon - Spell Power", skillType = "optimal",
      reagents = { { id = 14344, count = 4 }, { id = 7078, count = 2 }, { id = 7080, count = 2 } } }, -- missing Fire/Water -> 0 avail
    { id = 13695, name = "Enchant 2H Weapon - Impact", skillType = "medium",
      reagents = { { id = 11176, count = 4 } } }, -- craftable
    { id = 20008, name = "Enchant Bracer - Greater Intellect", skillType = "easy",
      reagents = { { id = 16203, count = 2 } } }, -- craftable
    { id = 20025, name = "Enchant Chest - Greater Stats", skillType = "optimal",
      reagents = { { id = 14344, count = 4 }, { id = 16204, count = 10 } } }, -- craftable
    { id = 20015, name = "Enchant Cloak - Superior Defense", skillType = "trivial",
      reagents = { { id = 16204, count = 8 } } }, -- craftable
    { id = 20012, name = "Enchant Gloves - Greater Agility", skillType = "optimal",
      reagents = { { id = 16203, count = 4 } } }, -- craftable
    { id = 20023, name = "Enchant Boots - Greater Agility", skillType = "optimal",
      reagents = { { id = 16203, count = 4 } } }, -- craftable
    { id = 20017, name = "Enchant Shield - Greater Stamina", skillType = "medium",
      reagents = { { id = 11176, count = 4 } } }, -- craftable
    { id = 20219, name = "Runed Arcanite Rod", skillType = "optimal",
      reagents = { { id = 14344, count = 4 }, { id = 16203, count = 2 }, { id = 16204, count = 10 }, { id = 11176, count = 2 }, { id = 7078, count = 1 }, { id = 7080, count = 1 } } }, -- 6 reagents, missing Fire/Water!
    { id = 25130, name = "Brilliant Wizard Oil", skillType = "trivial",
      reagents = { { id = 14344, count = 2 } } },
    { id = 14293, name = "Lesser Magic Wand", skillType = "trivial",
      reagents = { { id = 11176, count = 1 } } },
    { id = 17181, name = "Enchanted Leather", skillType = "trivial",
      reagents = { { id = 16203, count = 1 } } },
    { id = 15596, name = "Smoking Heart of the Mountain", skillType = "optimal",
      reagents = { { id = 14344, count = 1 } } },
    { id = 99991, name = "Forever Arcane Sigil", skillType = "optimal",
      reagents = { { id = 16204, count = 2 } } },
  }
  c.openCraft({ prof = "Enchanting", skill = 300, max = 300, list = enchRecipes })
  run(0.15)
  local ew = PS.getWindow("enchanting")
  check(#ew.workbenchTabList == 9, "Enchanting has 9 gear-slot workbench pills (All + 7 slots + Misc)")

  -- Hide Optimal diffBadge at 300/300!
  check(not ew.diffBadge:IsShown(), "Maxed 300/300 hides 'Optimal' difficulty badge cleanly")

  -- All top utility filter pills fit cleanly inside w.frame with zero overlap
  local wl, _, ww = FakeGame.rect(c, ew.frame)
  local prevR = wl
  for _, fk in ipairs({ "ready", "skillups", "fav", "tradead", "all" }) do
    local p = ew.filterBtns[fk]
    check(p and p:IsShown(), "Enchanting filter pill '" .. fk .. "' shown")
    local l, _, pw = FakeGame.rect(c, p)
    check(l >= prevR - 0.01 and (l + pw) <= wl + ww - 13.5, "Enchanting filter pill '" .. fk .. "' fits cleanly on top utility strip")
    prevR = l + pw
  end

  -- Weapon tab catches BOTH Enchant Weapon & Enchant 2H Weapon!
  local function wbBtn(w, k) return w.workbenchBtns and w.workbenchBtns[k] end
  FakeGame.click(c, ew.filterBtns.all)
  FakeGame.click(c, wbBtn(ew, "weapon"))
  check(ew.workbenchTab == "weapon" and #ew.visibleRecipes == 2,
    "Weapon tab + All shows both 1H and 2H weapon enchants, got " .. tostring(#ew.visibleRecipes))

  -- Combinable Top Tab x Left Filter: Weapon + Ready narrows to only 2H Impact (Spell Power is 0 avail)
  FakeGame.click(c, ew.filterBtns.ready)
  check(#ew.visibleRecipes == 1 and ew.visibleRecipes[1].name == "Enchant 2H Weapon - Impact",
    "Weapon + Ready combines cleanly to 1 craftable weapon enchant")

  -- Clicking active Weapon tab again returns to All
  FakeGame.click(c, wbBtn(ew, "weapon"))
  check(ew.workbenchTab == "all", "Re-clicking active Weapon tab resets to All")

  -- Misc tab catches Rods, Oils, Wands, Enchanted Leather, Smoking Heart, and custom Forever crafts (6 items, 0 orphans!)
  FakeGame.click(c, ew.filterBtns.all)
  FakeGame.click(c, wbBtn(ew, "misc"))
  check(#ew.visibleRecipes == 6, "Misc catch-all catches all 6 non-slot recipes (zero orphans), got " .. tostring(#ew.visibleRecipes))

  -- Verify EVERY recipe belongs to at least one non-all tab (0 orphans!)
  for _, rec in ipairs(ew.allRecipes) do
    local hasSlot = false
    for k, v in pairs(rec.workbenchTabs or {}) do if v and k ~= "all" then hasSlot = true end end
    check(hasSlot, "Recipe '" .. rec.name .. "' belongs to a workbench tab (0 orphans)")
  end

  -- Quieter rows: uncraftable Runed Arcanite Rod hides its framed "0" badge!
  local rodRow
  for i = 1, PS.LIST_ROWS do
    if ew.recipeRows[i]:IsShown() and ew.recipeRows[i].recipe.name == "Runed Arcanite Rod" then
      rodRow = ew.recipeRows[i]
      break
    end
  end
  check(rodRow ~= nil, "Runed Arcanite Rod visible under Misc + All")
  check(not rodRow.badge:IsShown(), "Uncraftable row hides framed '0' count badge")

  -- 18c. Interactive Track Missing Mats button + spacious 6-row reagent section on 6-reagent Runed Arcanite Rod!
  FakeGame.click(c, rodRow)
  check(ew.selectedRecipe.name == "Runed Arcanite Rod", "Selected Runed Arcanite Rod (6 reagents, missing mats)")
  check(ew.reagentTitle:GetText() == "Reagents",
    "6-reagent rod fits all 6 reagents cleanly without scrolling, got " .. tostring(ew.reagentTitle:GetText()))
  check(ew.reagentRows[6]:IsShown() and not ew.reagentScrollTrack:IsShown(), "All 6 reagent rows shown with no scrollbar needed")
  check(ew.trackMatsBtn and ew.trackMatsBtn:IsShown(), "Idle missing-mats recipe shows interactive Track Missing Mats button")
  check(not ew.progressTrack:IsShown(), "Redundant static 'Missing reagents in bags' bar is hidden")
  check(ew.trackMatsBtn.labelText:GetText() == "Track Missing Mats",
    "Track button starts at 'Track Missing Mats', got '" .. tostring(ew.trackMatsBtn.labelText:GetText()) .. "'")

  -- Clicking Track Missing Mats tracks it in MatTrack with selfCraft = true and flips label!
  FakeGame.click(c, ew.trackMatsBtn)
  check(c.ns.ff.isMatsTracked("Runed Arcanite Rod") == true, "Clicking Track Missing Mats tracks recipe in MatTrack")
  local trackedEntry = c.ns.matTrack.find("Runed Arcanite Rod")
  check(trackedEntry and trackedEntry.selfCraft == true, "Tracked entry marks selfCraft = true")
  check(ew.trackMatsBtn.labelText:GetText() == "Tracking Mats (click to clear)",
    "Button flips to 'Tracking Mats (click to clear)', got '" .. tostring(ew.trackMatsBtn.labelText:GetText()) .. "'")

  -- Clicking again untracks cleanly!
  FakeGame.click(c, ew.trackMatsBtn)
  check(c.ns.ff.isMatsTracked("Runed Arcanite Rod") == false, "Second click untracks recipe cleanly")
  check(ew.trackMatsBtn.labelText:GetText() == "Track Missing Mats", "Button flips back to 'Track Missing Mats'")

  -- Leveling skill (275/300) DOES show Optimal badge!
  c.openCraft({ prof = "Enchanting", skill = 275, max = 300, list = enchRecipes })
  run(0.1)
  check(ew.diffBadge:IsShown(), "Leveling 275/300 shows difficulty badge")
  c.closeCraft()
  run(0.05)

  -- 18d. Alchemy Cooldown Badge (Transmute) + profCooldowns Cache + Guild Asks Badge!
  -- Seed an open guild craft request for Alchemy -> Flask of Supreme Power
  local reqId = c.ns.Sync.craftRequestId("Grukka Bonesaw", "Alchemy#i13512")
  c.db().requests[reqId] = {
    id = reqId, asker = "Grukka Bonesaw", to = nil,
    prof = "Alchemy", key = "Alchemy#i13512", item = 13512, name = "Flask of Supreme Power",
    qty = 2, state = "open", created = now - 60, updated = now - 60,
  }
  c.ns.ff.asks.changed()

  local alchCdList = {
    { id = 17637, name = "Flask of Supreme Power", item = 13512, skillType = "trivial",
      reagents = { { id = 13468, count = 1 }, { id = 13463, count = 4 }, { id = 13465, count = 2 } } },
    { id = 17187, name = "Transmute: Arcanite", item = 12360, skillType = "trivial", cooldown = 51600, -- 14h 20m
      reagents = { { id = 13463, count = 1 } } },
  }
  c.openTradeSkill({ prof = "Alchemy", skill = 300, max = 300, list = alchCdList })
  run(0.1)
  local aw = PS.getWindow("alchemy")
  check(aw.cooldownBtn and aw.cooldownBtn:IsShown(), "Alchemy shows live Transmute cooldown badge")
  check(tostring(aw.cooldownBtn.label:GetText()):find("Xmute", 1, true) ~= nil
    and tostring(aw.cooldownBtn.label:GetText()):find("14h 20m", 1, true) ~= nil,
    "Alchemy cooldown badge reads 'Xmute 14h 20m', got '" .. tostring(aw.cooldownBtn.label:GetText()) .. "'")
  check(c.env.FantasyForceCharDB and c.env.FantasyForceCharDB.profCooldowns and c.env.FantasyForceCharDB.profCooldowns.alchemy
    and c.env.FantasyForceCharDB.profCooldowns.alchemy.expiresAt > now,
    "Transmute cooldown expiry cached in FantasyForceCharDB.profCooldowns.alchemy")

  -- Clicking cooldown badge jumps to Transmutes tab!
  FakeGame.click(c, aw.cooldownBtn)
  check(aw.workbenchTab == "transmute", "Clicking Xmute cooldown badge jumps to Transmutes tab")

  -- Guild Asks badge visible when guildmate has an open request; clicking jumps to Flask of Supreme Power!
  check(aw.guildAsksBtn and aw.guildAsksBtn:IsShown(), "Alchemy shows Guild Asks badge when open request exists")
  check(aw.guildAsksBtn.label:GetText() == "Guild Asks: 1", "Guild Asks badge reads 'Guild Asks: 1', got '" .. tostring(aw.guildAsksBtn.label:GetText()) .. "'")
  FakeGame.click(c, aw.guildAsksBtn)
  check(aw.selectedRecipe and aw.selectedRecipe.name == "Flask of Supreme Power",
    "Clicking Guild Asks badge jumps to requested recipe 'Flask of Supreme Power'")

  -- Ready Transmute (cooldown = 0) displays 'Xmute: READY'; no Transmute learned hides badge (no false Ready!)
  alchCdList[2].cooldown = 0
  c.openTradeSkill({ prof = "Alchemy", skill = 300, max = 300, list = alchCdList })
  run(0.1)
  check(aw.cooldownBtn:IsShown() and aw.cooldownBtn.label:GetText() == "Xmute: READY",
    "Ready Transmute shows 'Xmute: READY', got '" .. tostring(aw.cooldownBtn.label:GetText()) .. "'")
  c.openTradeSkill({ prof = "Alchemy", skill = 300, max = 300, list = { alchCdList[1] } })
  run(0.1)
  check(not aw.cooldownBtn:IsShown(), "Unlearned Transmute hides cooldown badge (zero false Ready)")
  c.closeTradeSkill()
  run(0.05)

  -- 18e. Tailoring Mooncloth cooldown badge + Leatherworking Salt Shaker (item 15846) cooldown badge!
  c.openTradeSkill({
    prof = "Tailoring", skill = 300, max = 300,
    list = {
      { id = 18560, name = "Mooncloth", item = 14342, skillType = "trivial", cooldown = 0,
        reagents = { { id = 14047, count = 2 } } },
    },
  })
  run(0.1)
  local tw = PS.getWindow("tailoring")
  check(tw.cooldownBtn and tw.cooldownBtn:IsShown() and tw.cooldownBtn.label:GetText() == "Mooncloth: READY",
    "Tailoring shows 'Mooncloth: READY', got '" .. tostring(tw.cooldownBtn and tw.cooldownBtn.label:GetText()) .. "'")
  c.closeTradeSkill()
  run(0.05)

  -- Leatherworking Salt Shaker (item 15846) on cooldown via C_Container.GetItemCooldown
  c.itemCooldowns[15846] = { start = c.env.GetTime(), duration = 187200 } -- 2d 4h
  c.openTradeSkill({
    prof = "Leatherworking", skill = 300, max = 300,
    list = {
      { id = 19047, name = "Cured Rugged Hide", item = 15407, skillType = "trivial",
        reagents = { { id = 14047, count = 1 } } },
    },
  })
  run(0.1)
  local lw = PS.getWindow("leatherworking")
  check(lw.cooldownBtn and lw.cooldownBtn:IsShown(), "Leatherworking shows Salt Shaker cooldown badge")
  check(tostring(lw.cooldownBtn.label:GetText()):find("Salt", 1, true) ~= nil
    and tostring(lw.cooldownBtn.label:GetText()):find("2d 4h", 1, true) ~= nil,
    "Leatherworking Salt Shaker reads 'Salt 2d 4h', got '" .. tostring(lw.cooldownBtn.label:GetText()) .. "'")
  c.closeTradeSkill()
  run(0.05)

  -- 18e2. Live cooldown ticking while profession window stays open (Mooncloth + Salt Shaker + cooldown events)
  local moonExpires = now + 34
  local moonLiveOn = true
  local origGetTSCd = c.env.GetTradeSkillCooldown
  local origModernCd = c.env.C_TradeSkillUI and c.env.C_TradeSkillUI.GetRecipeCooldown
  local function liveMoonRem()
    return math.max(0, moonExpires - now)
  end
  c.env.GetTradeSkillCooldown = function(i)
    if moonLiveOn and i == 1 then
      local rem = liveMoonRem()
      return rem > 0 and rem or nil
    end
    return origGetTSCd(i)
  end
  if c.env.C_TradeSkillUI and origModernCd then
    c.env.C_TradeSkillUI.GetRecipeCooldown = function(recipeID)
      if moonLiveOn and recipeID == 18560 then
        return liveMoonRem(), false, 0, 0
      end
      return origModernCd(recipeID)
    end
  end
  c.openTradeSkill({
    prof = "Tailoring", skill = 300, max = 300,
    list = {
      { id = 18560, name = "Mooncloth", item = 14342, skillType = "trivial", liveMoon = true,
        reagents = { { id = 14047, count = 2 } } },
    },
  })
  run(0.1)
  local twLive = PS.getWindow("tailoring")
  check(twLive.cooldownBtn and twLive.cooldownBtn:IsShown() and twLive.cooldownBtn.label:GetText() == "Mooncloth 34s",
    "Tailoring live cooldown starts at 'Mooncloth 34s', got '" .. tostring(twLive.cooldownBtn and twLive.cooldownBtn.label:GetText()) .. "'")
  -- Advances live every second while open with ZERO clicks!
  run(1.05)
  check(twLive.cooldownBtn.label:GetText() == "Mooncloth 33s",
    "Mooncloth ticks live to 'Mooncloth 33s' without clicking, got '" .. tostring(twLive.cooldownBtn.label:GetText()) .. "'")
  run(10.0)
  check(twLive.cooldownBtn.label:GetText() == "Mooncloth 23s",
    "Mooncloth ticks live to 'Mooncloth 23s' without clicking, got '" .. tostring(twLive.cooldownBtn.label:GetText()) .. "'")
  run(23.5)
  check(twLive.cooldownBtn.label:GetText() == "Mooncloth: READY",
    "Mooncloth transitions live to 'Mooncloth: READY' at 0s, got '" .. tostring(twLive.cooldownBtn.label:GetText()) .. "'")
  check(not twLive._cdTickActive, "Mooncloth cooldown timer stops once READY")
  -- SPELL_UPDATE_COOLDOWN refreshes pill immediately when a new cooldown starts while open
  moonExpires = now + 20
  c.fire("SPELL_UPDATE_COOLDOWN")
  check(twLive.cooldownBtn.label:GetText() == "Mooncloth 20s",
    "SPELL_UPDATE_COOLDOWN updates Mooncloth pill immediately to 'Mooncloth 20s', got '" .. tostring(twLive.cooldownBtn.label:GetText()) .. "'")
  check(twLive._cdTickActive, "Mooncloth live timer re-armed when cooldown starts")
  c.closeTradeSkill()
  run(0.05)
  check(not twLive._cdTickActive, "Mooncloth live timer cancels cleanly on window hide")
  moonLiveOn = false
  c.env.GetTradeSkillCooldown = origGetTSCd
  if c.env.C_TradeSkillUI and origModernCd then c.env.C_TradeSkillUI.GetRecipeCooldown = origModernCd end

  -- Leatherworking Salt Shaker live countdown via BAG_UPDATE_COOLDOWN + timer (zero clicks)
  c.itemCooldowns[15846] = { start = c.env.GetTime(), duration = 3 }
  c.openTradeSkill({
    prof = "Leatherworking", skill = 300, max = 300,
    list = {
      { id = 19047, name = "Cured Rugged Hide", item = 15407, skillType = "trivial",
        reagents = { { id = 14047, count = 1 } } },
    },
  })
  run(0.1)
  local lwLive = PS.getWindow("leatherworking")
  check(lwLive.cooldownBtn and lwLive.cooldownBtn:IsShown() and lwLive.cooldownBtn.label:GetText() == "Salt Shaker 3s",
    "Salt Shaker starts at 'Salt Shaker 3s', got '" .. tostring(lwLive.cooldownBtn and lwLive.cooldownBtn.label:GetText()) .. "'")
  run(1.05)
  check(lwLive.cooldownBtn.label:GetText() == "Salt Shaker 2s",
    "Salt Shaker ticks live to 'Salt Shaker 2s', got '" .. tostring(lwLive.cooldownBtn.label:GetText()) .. "'")
  run(2.5)
  check(lwLive.cooldownBtn.label:GetText() == "Salt Shaker: READY",
    "Salt Shaker transitions live to 'Salt Shaker: READY', got '" .. tostring(lwLive.cooldownBtn.label:GetText()) .. "'")
  c.itemCooldowns[15846] = { start = c.env.GetTime(), duration = 8 }
  c.fire("BAG_UPDATE_COOLDOWN")
  check(lwLive.cooldownBtn.label:GetText() == "Salt Shaker 8s",
    "BAG_UPDATE_COOLDOWN updates Salt Shaker pill immediately to 'Salt Shaker 8s', got '" .. tostring(lwLive.cooldownBtn.label:GetText()) .. "'")
  c.closeTradeSkill()
  run(0.05)

  -- 18f. Smelting retains linear ore stock strip (matChips) + crest clearance
  c.openTradeSkill({
    prof = "Smelting", skill = 300, max = 300,
    list = { { id = 16153, name = "Smelt Thorium", item = 12359, skillType = "trivial", reagents = { { id = 10620, count = 1 } } } },
  })
  run(0.1)
  local sw = PS.getWindow("smelting")
  check(#sw.matChips == 5 and #(sw.workbenchTabList or {}) == 0, "Smelting retains its 5-ore linear stock strip")
  c.closeTradeSkill()
  run(0.05)

  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0,
    "Direction A + Whole-Panel Cleanup suite clean: " .. table.concat(c.errors, "; "))
end

-- ------------------------------------------- 19. Profession Workbench R2: All 7 Primaries Framing, Scrollbars & Insets --
do
  local c = makeClient()
  local PS = c.ns.profStudio

  local manyRecipes = {}
  for i = 1, 20 do
    manyRecipes[i] = {
      id = 80000 + i,
      name = "Masterwork Recipe " .. string.format("%02d", i),
      item = 13512,
      skillType = "optimal",
      numAvailable = 3,
      reagents = { { id = 13463, count = 1 } },
    }
  end
  manyRecipes[20].name = "Transmute: Arcanite"
  manyRecipes[20].cooldown = 0

  for _, key in ipairs(PS.keys()) do
    local w = PS.makeWindow(key)
    check(w.frame._ffSlateFrame ~= nil, key .. " uses Modern Forever Slate shell")
    check(w.leftWell._ffSlatePane ~= nil and w.rightWell._ffSlatePane ~= nil,
      key .. " leftWell and rightWell use flat Modern Slate panes")
    check(w.leftScroll ~= nil and w.leftScroll._ffScrollSkin ~= nil and w.leftScroll:GetWidth() == 8,
      key .. " uses sleek 8px slate scrollbar")
    check(w.blizzardBtn ~= nil and w.blizzardBtn:GetWidth() == 22 and w.blizzardBtn:GetHeight() == 22,
      key .. " has condensed 22x22 icon-only Blizzard UI button")
    check(w.skillBar ~= nil and w.skillBar:GetWidth() == 340 and w.skillBar:GetHeight() == 30,
      key .. " has the unified 340x30 centered header skill bar")
    local KIT = { alchemy = "Alchemy", blacksmithing = "Blacksmithing", enchanting = "Enchanting", engineering = "Engineering", leatherworking = "Leatherworking", poisons = "Alchemy", smelting = "Mining", tailoring = "Tailoring" }
    check(w.skillBar._ffBarSkin.gameArt and w.skillFill:GetAtlas() == "Skillbar_Fill_Flipbook_" .. KIT[key], key .. ": the game's bar art, its own fill")
    FakeGame.checkCenteredSkillBar(c, w, key)
    check(w.progressFill and w.progressFill:GetTexture() == c.ns.btnSkin.TEX_BAR_FILL, key .. ": craft progress bar uses textured BarFill.tga")
    local fl = FakeGame.rect(c, w.frame)
    local ll, _, lw = FakeGame.rect(c, w.leftWell)
    local rl, _, rw = FakeGame.rect(c, w.rightWell)
    check((ll - fl) >= PS.SAFE_L - 0.5, key .. " leftWell sits cleanly inside SAFE_L")
    check((rl + rw - fl) <= PS.SAFE_R + 0.5, key .. " rightWell sits cleanly inside SAFE_R")
    check((rl - (ll + lw)) >= 12, key .. " clean >= 12px gutter between Left and Right panes")
    local cl, _, cw = FakeGame.rect(c, w.closeBtn)
    check((cl + cw - fl) <= PS.SAFE_R + 0.5, key .. " closeBtn sits inside SAFE_R")
    local _, _, _, titleX, titleY = w.titleText:GetPoint(1)
    local _, _, _, _, closeY = w.closeBtn:GetPoint(1)
    check(titleX == 52 and titleY == -13 and closeY == -24, key .. " aligns to unified Modern Forever Slate header grid")
  end

  -- Verify visible scrollbar + strict row clearance when 20 recipes overflow 16 visible rows
  c.openTradeSkill({ prof = "Alchemy", skill = 300, max = 300, list = manyRecipes })
  run(0.1)
  local aw = PS.getWindow("alchemy")
  check(aw.leftScroll:IsShown(), "Alchemy leftScroll visibly shown when 20 > 16 recipes")
  local r1l, _, r1w = FakeGame.rect(c, aw.recipeRows[1])
  local sbl = FakeGame.rect(c, aw.leftScroll)
  check((r1l + r1w) <= sbl - 1, "Alchemy recipe row strictly clears scrollbar (" .. tostring(r1l + r1w) .. " <= " .. tostring(sbl - 1) .. ")")
  if aw.cooldownBtn and aw.cooldownBtn:IsShown() then
    local fl = FakeGame.rect(c, aw.frame)
    local cdl, _, cdw = FakeGame.rect(c, aw.cooldownBtn)
    check((cdl + cdw - fl) <= PS.SAFE_R + 0.5, "Alchemy Xmute cooldown badge sits strictly inside SAFE_R")
  end
  c.closeTradeSkill()
  run(0.05)

  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "ProfStudio R2 verification clean")
end

-- ---------------------------------------- Modern Slate 24px single-line rows & difficulty pips --
for _, noAtlas in ipairs({ false, true }) do
  local c = makeClient({ noAtlas = noAtlas })
  local PS = c.ns.profStudio
  for _, have in ipairs({ true, false }) do
    local list = {}
    for i, d in ipairs({ "optimal", "medium", "easy", "trivial" }) do
      list[i] = { id = 99100 + i, name = "Elixir of " .. d, item = 13447, skillType = d,
        reagents = { { id = have and 13463 or 8846, count = 1 } } }
    end
    c.openTradeSkill({ prof = "Alchemy", skill = 300, max = 300, list = list })
    run(0.2)
    local w = PS.getWindow("alchemy")
    FakeGame.click(c, w.filterBtns.all)
    local seen = FakeGame.checkDiffPips(c, w.recipeRows, "skillType")
    for _, d in ipairs({ "optimal", "medium", "easy", "trivial" }) do
      check(seen[d .. (have and "+" or "-")], "a " .. d .. " recipe was on the list, mats " .. tostring(have))
    end
    c.closeTradeSkill()
    run(0.1)
  end
  -- all-grey list keeps consistent single-line pip + name alignment
  c.openTradeSkill({ prof = "Alchemy", skill = 300, max = 300,
    list = { { id = 99105, name = "Old Elixir", item = 13447, skillType = "trivial", reagents = { { id = 13463, count = 1 } } } } })
  run(0.2)
  local w = PS.getWindow("alchemy")
  local rowL, nameL = FakeGame.rect(c, w.recipeRows[1]), FakeGame.rect(c, w.recipeRows[1].name)
  check(math.abs(nameL - rowL - 18) < 0.01, "single-line row keeps crisp 18px name inset right of difficulty pip")
  c.closeTradeSkill()
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "chevrons: clean")
end

-- ------------------------------------------------- a skill-up while the window's up --
-- The game says so by one event or another, and its answers catch up one by one: the bar and its words follow the
-- highest, with a flash; none on opening.
do
  local c = makeClient({ modernTradeSkill = true })
  local PS, BS = c.ns.profStudio, c.ns.btnSkin
  local ts = makeAlchemyTS(82, 150)
  c.openTradeSkill(ts)
  run(0.3)
  local w = PS.getWindow("alchemy")
  local bar = w.skillBar
  local flashes = 0
  local plain = BS.flashSkillBar
  BS.flashSkillBar = function(b) check(b == bar, "this window's bar") flashes = flashes + 1 return plain(b) end
  local function at(skill, n, what)
    run(0.2)
    check(w.skill == skill and w.skillText:GetText() == skill .. " / 150", what .. ": " .. skill .. ", got " .. tostring(w.skillText:GetText()))
    check(w.skillFill:GetWidth() == math.floor(332 * skill / 150 + 0.5), what .. ": the bar as far")
    check(flashes == n, what .. ": " .. n .. " flashes, got " .. flashes)
  end
  at(82, 0, "opened")
  check(bar:GetScript("OnUpdate") == nil, "no flash on opening")

  ts.skill = 85
  c.fire("SKILL_LINES_CHANGED")
  at(85, 1, "SKILL_LINES_CHANGED")
  check(type(bar:GetScript("OnUpdate")) == "function", "it plays")
  for _ = 1, 30 do FakeGame.update(c, 0.05) end
  check(bar:GetScript("OnUpdate") == nil and math.abs(bar.auraTex:GetAlpha() - 0.24) < 0.001, "and is over, nothing left running")
  c.fire("SKILL_LINES_CHANGED")
  at(85, 1, "said again")

  -- each of the others; a recipe's colour goes with it
  local rec
  for _, r in ipairs(ts.list) do if r.name == "Elixir of the Mongoose" then rec = r end end
  rec.skillType = "easy"
  for i, ev in ipairs({ "TRADE_SKILL_LIST_UPDATE", "CHAT_MSG_SKILL", "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_UPDATE" }) do
    ts.skill = 85 + i
    c.fire(ev, "Your skill in Alchemy has increased to " .. ts.skill .. ".")
    at(85 + i, 1 + i, ev)
  end
  local found
  for _, r in ipairs(w.allRecipes) do if r.name == rec.name then found = r.skillType end end
  check(found == "easy", "the recipe is easier now: " .. tostring(found))

  -- after a craft, with no event of its own
  ts.skill = 90
  c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "s1", 17571)
  at(90, 6, "a craft")

  -- the first answer lagging behind: the expansion's own line, or the skill list
  local T = c.env.C_TradeSkillUI
  T.GetChildProfessionInfo = function() return { professionName = "Classic Alchemy", parentProfessionName = "Alchemy", skillLevel = 91, maxSkillLevel = 150 } end
  c.fire("SKILL_LINES_CHANGED")
  at(91, 7, "GetChildProfessionInfo ahead")
  c.env.C_SkillInfo = { GetNumSkillLines = function() return 2 end,
    GetSkillLineInfo = function(i) return { name = i == 1 and "Tailoring" or "Alchemy", rank = i == 1 and 140 or 92, maxRank = 150 } end }
  c.fire("SKILL_LINES_CHANGED")
  at(92, 8, "the skill list ahead, by its own line")
  -- another player's, opened from a link: as it says, not yours
  T.IsTradeSkillLinked = function() return true end
  local _, linked = PS.readSkill(false)
  check(linked == 90, "a linked profession is theirs: " .. tostring(linked))
  T.IsTradeSkillLinked = function() return false end

  -- closed, more skill, opened again
  c.closeTradeSkill()
  run(0.2)
  check(bar:GetScript("OnUpdate") == nil, "closed: nothing running")
  ts.skill = 120
  c.openTradeSkill(ts)
  at(120, 8, "opened again")
  c.closeTradeSkill()
  run(0.1)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "skill-up: clean")
end

-- ------------------------------ categories, tabs and mats: what's asked for is shown, one of it --
-- (the categories and the outside asks themselves: prof-categories-overview.test.lua)
do
  local c = makeClient()
  local PS, BS = c.ns.profStudio, c.ns.btnSkin
  local ts = makeAlchemyTS(300, 300)
  table.insert(ts.list, 4, { name = "Potions & Oils", skillType = "header" })
  c.openTradeSkill(ts)
  run(0.1)
  local w = PS.getWindow("alchemy")
  local function heads()
    local out = {}
    for _, h in ipairs(w.catList.heads) do if h:IsShown() then out[#out + 1] = h.cat .. (h.collapsed and "+" or "-") end end
    return table.concat(out, ",")
  end
  local function inView(name)
    for _, r in ipairs(w.recipeRows) do if r:IsShown() and r.recipe.name == name then return true end end
    return false
  end
  check(heads() == "Flasks & Elixirs-,Potions & Oils-", "the profession's two categories: " .. heads())
  check(w.selectedRecipe.name == "Flask of Supreme Power" and inView("Flask of Supreme Power"), "the best recipe is still the one picked")

  -- behind a purpose tab, a filter and a fold: all three give way, and it's one of it
  FakeGame.click(c, w.workbenchBtns.elixirs)
  check(heads() == "" and #w.visibleRecipes == 1, "one kind in view: no line for it")
  FakeGame.click(c, w.qtyPlusBtn)
  w.collapsedCats["Potions & Oils"] = true
  check(BS.askRecipe(3452, "Frost Oil"), "asked for from outside")
  check(w.selectedRecipe.name == "Frost Oil" and inView("Frost Oil"), "picked and in view: " .. w.selectedRecipe.name)
  check(w.workbenchTab == "all" and w.filter == "all" and w.craftQty == 1, "All, All, and one")
  check(heads() == "Flasks & Elixirs-,Potions & Oils-", "its category open again")

  -- a click in the mats bar goes to its recipe the same way
  w.collapsedCats["Flasks & Elixirs"] = true
  PS.drawWindow("alchemy")
  check(not inView("Flask of Supreme Power"), "folded away")
  PS.jumpToMat("alchemy", 13468)
  check(w.selectedRecipe.name == "Flask of Supreme Power" and inView("Flask of Supreme Power"), "Black Lotus goes to the flask, its category open")

  -- while it's folded the pick stays what it was: Craft never changes under the player
  FakeGame.click(c, w.catList.heads[1])
  check(w.selectedRecipe.name == "Flask of Supreme Power" and not inView("Flask of Supreme Power"), "folding picks nothing else")
  PS.closeSession("alchemy")
  run(0.1)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "asked for: clean")
end

-- ------------------------------------------- the opening animation is the T pie's alone --
do
  local c = makeClient({ modernTradeSkill = true })
  local PS, BS = c.ns.profStudio, c.ns.btnSkin
  local wheel = c.ns.rpWheel
  local played = 0
  local plain = BS.playOpenAnim
  BS.playOpenAnim = function(...) played = played + 1 return plain(...) end
  local function opens(fromPie, want, what)
    wheel.isOpen = fromPie
    c.openTradeSkill(makeAlchemyTS(200, 300))
    wheel.isOpen = false -- gone before the window opens
    run(0.05)
    local f = PS.getWindow("alchemy").frame
    check(PS.isOpen("alchemy") and played == want, what .. ": " .. played .. " played")
    if not fromPie then check(f:GetAlpha() == 1 and f:GetScale() == 1, what .. ": there whole at once") end
    run(0.5)
  end
  opens(false, 0, "K")
  -- the game's window and back by FF UI
  PS.showBlizzardUI("alchemy")
  FakeGame.click(c, PS.reopenIcon)
  run(0.1)
  check(PS.isOpen("alchemy") and played == 0, "FF UI: none")
  c.closeTradeSkill()
  run(0.1)
  opens(true, 1, "the pie")
  c.closeTradeSkill()
  run(0.1)
  opens(false, 1, "K again")
  c.closeTradeSkill()
  run(0.1)
  PS.open("alchemy")
  check(played == 1, "by its command: none")
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "opening: clean")
end

-- -- Tailoring & Enchanting override resilience (transient nil update, delayed data, stale fallback) --
do
  local c = makeClient({ modernTradeSkill = true })
  local PS = c.ns.profStudio

  -- 1. Transient nil profession info on TRADE_SKILL_UPDATE must NOT tear down Tailoring or restore Blizzard UI
  c.openTradeSkill({
    prof = "Tailoring", skill = 300, max = 300,
    list = { { id = 18560, name = "Mooncloth", item = 14342, skillType = "trivial", reagents = { { id = 14047, count = 2 } } } },
  })
  run(0.1)
  check(PS.isOpen("tailoring") and PS.isHidden(c.env.ProfessionsFrame), "Tailoring opens custom UI and hides ProfessionsFrame")
  local origBase = c.env.C_TradeSkillUI.GetBaseProfessionInfo
  local origLine = c.env.GetTradeSkillLine
  c.env.C_TradeSkillUI.GetBaseProfessionInfo = function() return { professionName = "" } end
  c.env.GetTradeSkillLine = function() return "UNKNOWN", 0, 0 end
  c.fire("TRADE_SKILL_UPDATE")
  run(0.05)
  check(PS.isOpen("tailoring") and PS.isHidden(c.env.ProfessionsFrame),
    "transient empty/UNKNOWN profession on TRADE_SKILL_UPDATE keeps Tailoring UI open and ProfessionsFrame hidden")
  c.env.C_TradeSkillUI.GetBaseProfessionInfo = origBase
  c.env.GetTradeSkillLine = origLine

  -- 2. Delayed profession info: TRADE_SKILL_SHOW fires empty, then TRADE_SKILL_UPDATE delivers Tailoring while ProfessionsFrame is shown
  c.closeTradeSkill()
  run(0.05)
  c.env.C_TradeSkillUI.GetBaseProfessionInfo = function() return { professionName = "" } end
  c.env.GetTradeSkillLine = function() return "UNKNOWN", 0, 0 end
  c.env.ProfessionsFrame:Show()
  c.fire("TRADE_SKILL_SHOW")
  run(0.05)
  check(not PS.isOpen("tailoring"), "empty TRADE_SKILL_SHOW does not open yet")
  c.env.C_TradeSkillUI.GetBaseProfessionInfo = function() return { professionName = "", parentProfessionName = "Tailoring", skillLevel = 300, maxSkillLevel = 300 } end
  c.fire("TRADE_SKILL_UPDATE")
  run(0.1)
  check(PS.isOpen("tailoring") and PS.isHidden(c.env.ProfessionsFrame),
    "delayed Tailoring info (via parentProfessionName) on TRADE_SKILL_UPDATE opens custom UI and hides ProfessionsFrame")

  -- 3. Stale blizzardFallback resets cleanly on a fresh TRADE_SKILL_SHOW
  PS.session.blizzardFallback = true
  c.fire("TRADE_SKILL_SHOW")
  run(0.1)
  check(PS.session.blizzardFallback == false and PS.isOpen("tailoring"),
    "fresh TRADE_SKILL_SHOW clears stale blizzardFallback when blizzardWanted() is false")

  -- 4. Transient nil on CRAFT_UPDATE must NOT tear down Enchanting (even if TradeSkill still reports Tailoring)
  c.closeTradeSkill()
  run(0.05)
  c.openCraft({
    prof = "Enchanting", skill = 300, max = 300,
    list = { { name = "Enchant Bracer - Minor Health", skillType = "trivial", reagents = { { id = 10940, count = 1 } } } },
  })
  run(0.1)
  check(PS.isOpen("enchanting") and PS.isHidden(c.env.CraftFrame), "Enchanting opens custom UI and hides CraftFrame")
  local origCraftLine, origCraftName = c.env.GetCraftDisplaySkillLine, c.env.GetCraftName
  c.env.GetCraftDisplaySkillLine = function() return nil end
  c.env.GetCraftName = function() return nil end
  c.fire("CRAFT_UPDATE")
  run(0.05)
  check(PS.isOpen("enchanting") and PS.isHidden(c.env.CraftFrame),
    "transient nil on CRAFT_UPDATE keeps Enchanting custom UI open and CraftFrame hidden")
  c.env.GetCraftDisplaySkillLine, c.env.GetCraftName = origCraftLine, origCraftName
  c.env.C_TradeSkillUI.GetBaseProfessionInfo = origBase
  c.env.GetTradeSkillLine = origLine
  c.closeCraft()
  run(0.05)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "override resilience: clean")
end

-- ============================================================ RC25 Audit & Flow Fixes ==
do
  local c = makeClient({ modernTradeSkill = false })
  local PS = c.ns.profStudio
  local BS = c.ns.btnSkin

  -- P1-2 & P2-1: Poisons slash aliases & panel SFX
  check(PS.resolveAlias("poisons") == "poisons" and PS.resolveAlias("poison") == "poisons",
    "P1-2: poisons/poison resolve to poisons")
  check(BS.PANEL_SOUNDS and BS.PANEL_SOUNDS.poisons and BS.PANEL_SOUNDS.poisons.open and BS.PANEL_SOUNDS.poisons.close,
    "P2-1: BS.PANEL_SOUNDS.poisons defined")

  -- P0-2 & P2-5: Dead-state browse mode hides Open button + overlay, updates on PLAYER_DEAD/PLAYER_ALIVE, workbench heroSummary
  c.env.UnitIsDeadOrGhost = function() return false end
  PS.open("alchemy")
  local w = PS.windows.alchemy
  check(w and w.standaloneBox:IsShown() and w.openProfBtn:IsShown(), "Alchemy standby shows openProfBtn while alive")
  local openOv = BS.getSecureOverlay(w.openProfBtn)
  check(openOv and openOv:IsShown(), "Alchemy openProfBtn secure overlay shown while alive")
  check(not tostring(w.heroSummary:GetText()):find("Live bag materials ready above", 1, true),
    "P2-5: Alchemy workbench standby does not say 'Live bag materials ready above.': " .. tostring(w.heroSummary:GetText()))

  c.env.UnitIsDeadOrGhost = function() return true end
  c.fire("PLAYER_DEAD")
  check(not w.openProfBtn:IsShown() and not openOv:IsShown(),
    "P0-2: PLAYER_DEAD hides openProfBtn & its secure overlay in ProfStudio")
  check(tostring(w.leftEmpty:GetText()):find("Resurrect", 1, true) ~= nil,
    "P0-2: leftEmpty prompts to resurrect while dead: " .. tostring(w.leftEmpty:GetText()))
  c.env.UnitIsDeadOrGhost = function() return false end
  c.fire("PLAYER_ALIVE")
  check(w.openProfBtn:IsShown() and openOv:IsShown(),
    "P0-2: PLAYER_ALIVE restores openProfBtn & secure overlay")

  -- P2-2: PS.close(key, true) is silent
  local s0 = #c.sounds
  PS.close("alchemy", true)
  check(#c.sounds == s0, "P2-2: PS.close(key, true) suppresses close sound")

  -- P1-5 & Task 1: FF UI back button shows on Blizzard TradeSkillFrame even before window was ever folded, with raised level
  c.env.ProfessionsBookFrame = c.env.ProfessionsBookFrame or c.env.CreateFrame("Frame", "ProfessionsBookFrame", c.env.UIParent)
  c.env.ProfessionsBookFrame:Show()
  c.env.TradeSkillFrame:SetFrameStrata("MEDIUM")
  c.env.TradeSkillFrame:SetFrameLevel(35)
  BS.wantBlizzard(5)
  c.openTradeSkill({
    prof = "Tailoring", skill = 200, max = 300,
    list = { { name = "Bolt of Silk Cloth", skillType = "optimal", reagents = { { id = 4306, count = 4 } } } },
  })
  run(0.1)
  check(not PS.isOpen("tailoring") and PS.reopenIcon and PS.reopenIcon:IsShown(),
    "P1-5: FF UI back button shows on Blizzard TradeSkillFrame even before Tailoring window was ever folded")
  check(PS.reopenIcon:GetFrameStrata() == "MEDIUM" and PS.reopenIcon:GetFrameLevel() >= 60,
    "Task 1: FF UI back button mirrors strata and sits >= frameLevel + 25 (" .. tostring(PS.reopenIcon:GetFrameLevel()) .. ")")
  BS.clearBlizzardWanted()
  c.env.ProfessionsBookFrame:Hide()
  c.closeTradeSkill()
  run(0.1)

  -- Task 1: ADDON_LOADED enforces override even during _inSecureClick
  c.openTradeSkill({
    prof = "Tailoring", skill = 200, max = 300,
    list = { { name = "Bolt of Silk Cloth", skillType = "optimal", reagents = { { id = 4306, count = 4 } } } },
  })
  run(0.1)
  c.env.TradeSkillFrame:SetAlpha(1)
  c.ns.ff._inSecureClick = true
  c.fire("ADDON_LOADED", "Blizzard_TradeSkillUI")
  c.ns.ff._inSecureClick = false
  check(c.env.TradeSkillFrame:GetAlpha() == 0, "Task 1: ADDON_LOADED enforces override even during _inSecureClick")
  c.closeTradeSkill()
  run(0.1)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "RC25 ProfStudio fixes: clean")
end
