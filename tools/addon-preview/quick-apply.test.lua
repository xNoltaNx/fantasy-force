-- End-to-end TDD suite for FantasyForce Quick Apply Popover (QuickApply.lua).
-- Tests:
-- 1. Consumable classification across all 5 categories (Oils, Stones, Poisons, Armor Kits, Lures),
--    custom WoW Forever names, negative cases, and secret-value resilience.
-- 2. Target slot filtering: MH/OH weapon vs shield/frill exclusion, bladed vs blunt stone filtering
--    with unknown-subtype fallback, equipped-only Armor Kit slots, and Fishing Pole cue card.
-- 3. Five distinct Classic Warcraft visual themes, live GetWeaponEnchantInfo() readout, and tooltips.
-- 4. End-to-end zero-taint UseContainerItem -> SpellIsTargeting -> CURRENT_SPELL_CAST_CHANGED flow,
--    viewport clamping at cursor & screen corners, 1-click secure apply (targeting & non-targeting),
--    enable/disable toggle, stale-click timeout, and preview helper.
-- 5. Strict combat safety: ZERO secure children/anchors in QA.frame, UIParent overlays,
--    PLAYER_REGEN_DISABLED close & hide, Escape close with ZERO UISpecialFrames, zero taint,
--    zero blocked actions, zero idle OnUpdate, and ns.btnSkin == nil graceful fallback.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()

local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do
  SOURCES[i] = { name = name, src = ADDON_SOURCES[i] }
end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1796000000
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
  if not cond then error("FAIL: " .. tostring(msg), 2) end
end

local function tick(c, sec)
  local steps = math.max(1, math.floor(sec * 20 + 0.5))
  for _ = 1, steps do
    run(sec / steps)
    FakeGame.update(c, sec / steps)
  end
end

local ITEMS = {
  -- Consumables: Oils
  [20744] = { name = "Minor Wizard Oil",          quality = 1, icon = "Interface\\Icons\\INV_Potion_105" },
  [20746] = { name = "Lesser Wizard Oil",         quality = 1, icon = "Interface\\Icons\\INV_Potion_104" },
  [20750] = { name = "Wizard Oil",                quality = 1, icon = "Interface\\Icons\\INV_Potion_103" },
  [20749] = { name = "Brilliant Wizard Oil",      quality = 2, icon = "Interface\\Icons\\INV_Potion_105" },
  [22522] = { name = "Superior Wizard Oil",       quality = 2, icon = "Interface\\Icons\\INV_Potion_141" },
  [23123] = { name = "Blessed Wizard Oil",        quality = 2, icon = "Interface\\Icons\\INV_Potion_26" },
  [20745] = { name = "Minor Mana Oil",            quality = 1, icon = "Interface\\Icons\\INV_Potion_98" },
  [20747] = { name = "Lesser Mana Oil",           quality = 1, icon = "Interface\\Icons\\INV_Potion_99" },
  [20748] = { name = "Brilliant Mana Oil",        quality = 2, icon = "Interface\\Icons\\INV_Potion_100" },
  [22521] = { name = "Superior Mana Oil",         quality = 2, icon = "Interface\\Icons\\INV_Potion_138" },

  -- Consumables: Stones
  [2862]  = { name = "Rough Sharpening Stone",       quality = 1, icon = "Interface\\Icons\\INV_Stone_SharpeningStone_01" },
  [2863]  = { name = "Coarse Sharpening Stone",      quality = 1, icon = "Interface\\Icons\\INV_Stone_SharpeningStone_02" },
  [2871]  = { name = "Heavy Sharpening Stone",       quality = 1, icon = "Interface\\Icons\\INV_Stone_SharpeningStone_03" },
  [7964]  = { name = "Solid Sharpening Stone",       quality = 1, icon = "Interface\\Icons\\INV_Stone_SharpeningStone_04" },
  [12404] = { name = "Dense Sharpening Stone",       quality = 1, icon = "Interface\\Icons\\INV_Stone_SharpeningStone_05" },
  [18262] = { name = "Elemental Sharpening Stone",   quality = 2, icon = "Interface\\Icons\\INV_Stone_02" },
  [23122] = { name = "Consecrated Sharpening Stone", quality = 2, icon = "Interface\\Icons\\INV_Stone_SharpeningStone_02" },
  [3239]  = { name = "Rough Weightstone",            quality = 1, icon = "Interface\\Icons\\INV_Stone_WeightStone_01" },
  [3240]  = { name = "Coarse Weightstone",           quality = 1, icon = "Interface\\Icons\\INV_Stone_WeightStone_02" },
  [3241]  = { name = "Heavy Weightstone",            quality = 1, icon = "Interface\\Icons\\INV_Stone_WeightStone_03" },
  [7965]  = { name = "Solid Weightstone",            quality = 1, icon = "Interface\\Icons\\INV_Stone_WeightStone_04" },
  [12643] = { name = "Dense Weightstone",            quality = 1, icon = "Interface\\Icons\\INV_Stone_WeightStone_05" },

  -- Consumables: Poisons
  [8928]  = { name = "Instant Poison VI",         quality = 1, icon = "Interface\\Icons\\Ability_Poisons" },
  [20844] = { name = "Deadly Poison V",           quality = 1, icon = "Interface\\Icons\\Ability_Rogue_DualWeild" },
  [3776]  = { name = "Crippling Poison II",       quality = 1, icon = "Interface\\Icons\\INV_Potion_19" },
  [9186]  = { name = "Mind-Numbing Poison III",   quality = 1, icon = "Interface\\Icons\\Spell_Nature_NullifyDisease" },
  [10922] = { name = "Wound Poison IV",           quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_16" },

  -- Consumables: Armor Kits
  [2304]  = { name = "Light Armor Kit",           quality = 1, icon = "Interface\\Icons\\INV_Misc_ArmorKit_17" },
  [2313]  = { name = "Medium Armor Kit",          quality = 1, icon = "Interface\\Icons\\INV_Misc_ArmorKit_15" },
  [4265]  = { name = "Heavy Armor Kit",           quality = 1, icon = "Interface\\Icons\\INV_Misc_ArmorKit_16" },
  [8173]  = { name = "Thick Armor Kit",           quality = 1, icon = "Interface\\Icons\\INV_Misc_ArmorKit_07" },
  [15564] = { name = "Rugged Armor Kit",          quality = 1, icon = "Interface\\Icons\\INV_Misc_ArmorKit_09" },
  [18251] = { name = "Core Armor Kit",            quality = 2, icon = "Interface\\Icons\\INV_Misc_ArmorKit_05" },

  -- Consumables: Lures
  [6529]  = { name = "Shiny Bauble",              quality = 1, icon = "Interface\\Icons\\INV_Misc_Orb_03" },
  [6530]  = { name = "Nightcrawlers",             quality = 1, icon = "Interface\\Icons\\INV_Misc_MonsterTail_03" },
  [6532]  = { name = "Bright Baubles",            quality = 1, icon = "Interface\\Icons\\INV_Misc_Gem_Variety_02" },
  [7307]  = { name = "Flesh Eating Worm",         quality = 1, icon = "Interface\\Icons\\INV_Misc_MonsterTail_03" },
  [6533]  = { name = "Aquadynamic Fish Attractor",quality = 1, icon = "Interface\\Icons\\INV_Misc_Food_26" },
  [34861] = { name = "Sharpened Fish Hook",       quality = 1, icon = "Interface\\Icons\\INV_Misc_Hook_01" },

  -- Non-supported consumables / items (negative tests)
  [6948]   = { name = "Hearthstone",               quality = 1, icon = "Interface\\Icons\\INV_Misc_Rune_01" },
  [13444]  = { name = "Major Mana Potion",         quality = 1, icon = "Interface\\Icons\\INV_Potion_76" },
  [8079]   = { name = "Conjured Crystal Water",    quality = 1, icon = "Interface\\Icons\\INV_Drink_18" },
  [1288]   = { name = "Large Venom Sac",           quality = 1, icon = "Interface\\Icons\\INV_Misc_Organ_01" },
  [8956]   = { name = "Oil of Immolation",         quality = 1, icon = "Interface\\Icons\\INV_Potion_11" },
  [6370]   = { name = "Blackmouth Oil",            quality = 1, icon = "Interface\\Icons\\INV_Drink_12" },
  [20753]  = { name = "Formula: Brilliant Mana Oil", quality = 2, icon = "Interface\\Icons\\INV_Misc_Note_01" },
  [279962] = { name = "Expert Campfire Kit",       quality = 2, icon = "Interface\\Icons\\Spell_Fire_Fire" },

  -- Equipped gear
  [18842] = { name = "Staff of Dominance",        quality = 4, classID = 2, subclassID = 10, type = "Weapon", sub = "Staves",             equip = "INVTYPE_2HWEAPON",      icon = "Interface\\Icons\\INV_Staff_13" },
  [17103] = { name = "Azuresong Mageblade",       quality = 4, classID = 2, subclassID = 7,  type = "Weapon", sub = "One-Handed Swords",  equip = "INVTYPE_WEAPONMAINHAND", icon = "Interface\\Icons\\INV_Sword_39" },
  [19309] = { name = "Tome of Shadow Force",      quality = 4, classID = 4, subclassID = 0,  type = "Armor",  sub = "Miscellaneous",      equip = "INVTYPE_HOLDABLE",      icon = "Interface\\Icons\\INV_Misc_Book_06" },
  [17066] = { name = "Drillborer Disk",           quality = 4, classID = 4, subclassID = 6,  type = "Armor",  sub = "Shields",            equip = "INVTYPE_SHIELD",        icon = "Interface\\Icons\\INV_Shield_10" },
  [18816] = { name = "Perdition's Blade",         quality = 4, classID = 2, subclassID = 15, type = "Weapon", sub = "Daggers",            equip = "INVTYPE_WEAPON",        icon = "Interface\\Icons\\INV_Sword_48" },
  [18805] = { name = "Core Hound Tooth",          quality = 4, classID = 2, subclassID = 15, type = "Weapon", sub = "Daggers",            equip = "INVTYPE_WEAPON",        icon = "Interface\\Icons\\INV_Weapon_ShortBlade_11" },
  [19335] = { name = "Spineshatter",              quality = 4, classID = 2, subclassID = 4,  type = "Weapon", sub = "One-Handed Maces",   equip = "INVTYPE_WEAPON",        icon = "Interface\\Icons\\INV_Mace_06" },
  [99001] = { name = "Mysterious Relic",          quality = 3, icon = "Interface\\Icons\\INV_Misc_QuestionMark" },
  [19970] = { name = "Arcanite Fishing Pole",     quality = 3, classID = 2, subclassID = 20, type = "Weapon", sub = "Fishing Poles",      equip = "INVTYPE_2HWEAPON",      icon = "Interface\\Icons\\INV_Fishingpole_01" },
  [14152] = { name = "Robe of the Archmage",      quality = 4, classID = 4, subclassID = 1,  type = "Armor",  sub = "Cloth",              equip = "INVTYPE_ROBE",          icon = "Interface\\Icons\\INV_Chest_Cloth_38" },
  [16915] = { name = "Netherwind Pants",          quality = 4, classID = 4, subclassID = 1,  type = "Armor",  sub = "Cloth",              equip = "INVTYPE_LEGS",          icon = "Interface\\Icons\\INV_Pants_08" },
  [16913] = { name = "Netherwind Gloves",         quality = 4, classID = 4, subclassID = 1,  type = "Armor",  sub = "Cloth",              equip = "INVTYPE_HAND",          icon = "Interface\\Icons\\INV_Gauntlets_14" },
  [16912] = { name = "Netherwind Boots",          quality = 4, classID = 4, subclassID = 1,  type = "Armor",  sub = "Cloth",              equip = "INVTYPE_FEET",          icon = "Interface\\Icons\\INV_Boots_07" },
}

local function mk(extra)
  extra = extra or {}
  timers = {}
  local blocked = {}
  local c = FakeGame.newClient({
    name = extra.name or "Azujin",
    class = extra.class or "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    zone = "Orgrimmar",
    sources = SOURCES,
    db = extra.db or {},
    charDB = extra.charDB or {},
    items = extra.items or ITEMS,
    equipped = extra.equipped or { [5] = { 14152 }, [16] = { 18842 } },
    bags = extra.bags or {
      [0] = {
        { id = 20748, count = 3 }, -- Brilliant Mana Oil
        { id = 12404, count = 5 }, -- Dense Sharpening Stone
        { id = 8928,  count = 4 }, -- Instant Poison VI
        { id = 15564, count = 2 }, -- Rugged Armor Kit
        { id = 6533,  count = 3 }, -- Aquadynamic Fish Attractor
        { id = 13444, count = 5 }, -- Major Mana Potion (not supported)
        { id = 12643, count = 4 }, -- Dense Weightstone
      },
    },
    screen = extra.screen or { w = 1440, h = 870 },
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    onBlocked = function(what) blocked[#blocked + 1] = what end,
  })
  c.blocked = blocked
  if not c.ns.quickApply then
    local chunk, err = loadfile("addon/FantasyForce/QuickApply.lua", "t", c.env)
    assert(chunk, "failed to load QuickApply.lua: " .. tostring(err))
    chunk("FantasyForce", c.ns)
  end
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  run(1)
  return c
end

local function collectDescendants(root)
  local set, list = {}, {}
  local function walk(f)
    if not f or set[f] then return end
    set[f] = true
    list[#list + 1] = f
    for _, ch in ipairs(f._children or {}) do walk(ch) end
  end
  walk(root)
  return set, list
end

local function auditWindowClean(c, root, label)
  check(root ~= nil, label .. ": window frame must exist")
  local descSet, descList = collectDescendants(root)
  local badDesc = {}
  for _, node in ipairs(descList) do
    if rawget(node, "_secure") then
      badDesc[#badDesc + 1] = tostring(rawget(node, "_name") or node._kind or "anonymous")
    end
  end
  check(#badDesc == 0, label .. ": ZERO secure descendants allowed, found: " .. table.concat(badDesc, ", "))

  local badAnchors = {}
  for _, f in pairs(c.frames or {}) do
    if rawget(f, "_secure") then
      for _, pt in ipairs(f._points or {}) do
        if pt.rel and descSet[pt.rel] then
          badAnchors[#badAnchors + 1] = tostring(rawget(f, "_name") or "anonymous")
        end
      end
    end
  end
  check(#badAnchors == 0, label .. ": ZERO secure frames may anchor to window/descendants, found: " .. table.concat(badAnchors, ", "))
end

local function countActiveUpdaters(c, root)
  local descSet = collectDescendants(root)
  local n = 0
  for f, fn in pairs(c.updaters or {}) do
    if fn ~= nil and descSet[f] then
      n = n + 1
    end
  end
  return n
end

local function assertClean(c, label)
  check(#FakeGame.tainted(c) == 0, label .. ": zero taint, got: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#(c.blocked or {}) == 0, label .. ": zero blocked, got: " .. table.concat(c.blocked or {}, "; "))
  check(#(c.errors or {}) == 0, label .. ": zero errors, got: " .. table.concat(c.errors or {}, "; "))
  check(#(c.env.UISpecialFrames or {}) == 0, label .. ": zero UISpecialFrames entries")
end

-- ============================================================================
-- 1. Consumable Classifier (All 5 Categories + Custom Names + Negative Cases)
-- ============================================================================
do
  local c = mk()
  local QA = c.ns.quickApply
  check(type(QA) == "table", "ns.quickApply module registered")
  check(type(QA.classify) == "function", "QA.classify exported")

  -- Oils by ID & name
  for _, id in ipairs({ 20744, 20746, 20750, 20749, 22522, 23123, 20745, 20747, 20748, 22521 }) do
    check(QA.classify(id) == "oil", "oil by ID " .. id)
    check(QA.classify(nil, ITEMS[id].name) == "oil", "oil by name " .. ITEMS[id].name)
  end
  check(QA.classify(999101, "Arcane Sovereign Mana Oil") == "oil", "custom WoW Forever mana oil")
  check(QA.classify(999102, "Eternium Wizard Oil") == "oil", "custom WoW Forever wizard oil")

  -- Stones by ID & name
  for _, id in ipairs({ 2862, 2863, 2871, 7964, 12404, 18262, 23122, 3239, 3240, 3241, 7965, 12643 }) do
    check(QA.classify(id) == "stone", "stone by ID " .. id)
    check(QA.classify(nil, ITEMS[id].name) == "stone", "stone by name " .. ITEMS[id].name)
  end
  check(QA.classify(999201, "Mythril Sharpening Stone") == "stone", "custom sharpening stone")
  check(QA.classify(999202, "Titanium Weightstone") == "stone", "custom weightstone")

  -- Poisons by ID & name
  for _, id in ipairs({ 8928, 20844, 3776, 9186, 10922 }) do
    check(QA.classify(id) == "poison", "poison by ID " .. id)
    check(QA.classify(nil, ITEMS[id].name) == "poison", "poison by name " .. ITEMS[id].name)
  end
  check(QA.classify(999301, "Instant Poison IX") == "poison", "custom instant poison")
  check(QA.classify(999302, "Deadly Poison VIII") == "poison", "custom deadly poison")
  check(QA.classify(999303, "Crippling Poison III") == "poison", "custom crippling poison")
  check(QA.classify(999304, "Mind-Numbing Poison IV") == "poison", "custom mind-numbing poison")
  check(QA.classify(999305, "Wound Poison VI") == "poison", "custom wound poison")

  -- Armor Kits by ID & name
  for _, id in ipairs({ 2304, 2313, 4265, 8173, 15564, 18251 }) do
    check(QA.classify(id) == "kit", "kit by ID " .. id)
    check(QA.classify(nil, ITEMS[id].name) == "kit", "kit by name " .. ITEMS[id].name)
  end
  check(QA.classify(999401, "Vicious Armor Kit") == "kit", "custom Vicious Armor Kit")
  check(QA.classify(999402, "Dragonscale Armor Kit") == "kit", "custom Dragonscale Armor Kit")

  -- Fishing Lures by ID & name
  for _, id in ipairs({ 6529, 6530, 6532, 7307, 6533, 34861 }) do
    check(QA.classify(id) == "lure", "lure by ID " .. id)
    check(QA.classify(nil, ITEMS[id].name) == "lure", "lure by name " .. ITEMS[id].name)
  end
  check(QA.classify(999501, "Deepsea Nightcrawlers") == "lure", "custom nightcrawlers")
  check(QA.classify(999502, "Gnomish Fish Attractor") == "lure", "custom fish attractor")
  check(QA.classify(999503, "Glowfin Bauble") == "lure", "custom bauble")
  check(QA.classify(999504, "Sunscale Fishing Lure") == "lure", "custom fishing lure")

  -- Negative cases -> MUST return nil!
  local negatives = {
    { 6948, "Hearthstone" },
    { 13444, "Major Mana Potion" },
    { 8079, "Conjured Crystal Water" },
    { 1288, "Large Venom Sac" },
    { 999901, "Venom Sac" },
    { 999902, "Spider Venom" },
    { 999903, "Anti-Venom" },
    { 8956, "Oil of Immolation" },
    { 6370, "Blackmouth Oil" },
    { 999904, "Fire Oil" },
    { 999905, "Stonescale Oil" },
    { 20753, "Formula: Brilliant Mana Oil" },
    { 999906, "Pattern: Rugged Armor Kit" },
    { 999907, "Plans: Elemental Sharpening Stone" },
    { 279962, "Expert Campfire Kit" },
    { nil, nil },
    { nil, "" },
  }
  for _, tc in ipairs(negatives) do
    local res = QA.classify(tc[1], tc[2])
    check(res == nil, "negative case must return nil for " .. tostring(tc[2]) .. ", got " .. tostring(res))
  end
  assertClean(c, "section 1 classifier")
end

-- ============================================================================
-- 2. Slot Filtering (Staff, Sword+Book, Sword+Shield, Dual-Wield, Stones, Kits, Lures)
-- ============================================================================
do
  -- 2a. Mage with Staff (Main Hand only)
  local c1 = mk({ equipped = { [16] = { 18842 } } })
  local s1 = c1.ns.quickApply.targetSlots("oil", 20748, "Brilliant Mana Oil")
  check(#s1 == 1 and s1[1].slot == 16, "Mage with Staff gets MH only (got " .. #s1 .. ")")

  -- 2b. Mage with Sword + Off-Hand Book -> MUST exclude Off-Hand frill!
  local c2 = mk({ equipped = { [16] = { 17103 }, [17] = { 19309 } } })
  local s2 = c2.ns.quickApply.targetSlots("oil", 20748, "Brilliant Mana Oil")
  check(#s2 == 1 and s2[1].slot == 16, "Sword + Off-Hand Book MUST exclude slot 17 (got " .. #s2 .. ")")

  -- 2c. Warrior/Paladin with Sword + Shield -> MUST exclude Shield!
  local c3 = mk({ equipped = { [16] = { 17103 }, [17] = { 17066 } } })
  local s3 = c3.ns.quickApply.targetSlots("oil", 20749, "Brilliant Wizard Oil")
  check(#s3 == 1 and s3[1].slot == 16, "Sword + Shield MUST exclude slot 17 (got " .. #s3 .. ")")

  -- 2d. Dual-Wield Rogue (MH Dagger + OH Dagger) -> BOTH slots 16 & 17!
  local c4 = mk({ class = "ROGUE", equipped = { [16] = { 18816 }, [17] = { 18805 } } })
  local s4Oil = c4.ns.quickApply.targetSlots("oil", 20748, "Brilliant Mana Oil")
  check(#s4Oil == 2 and s4Oil[1].slot == 16 and s4Oil[2].slot == 17, "Dual-Wielder oil gets MH + OH")
  local s4Poi = c4.ns.quickApply.targetSlots("poison", 8928, "Instant Poison VI")
  check(#s4Poi == 2 and s4Poi[1].slot == 16 and s4Poi[2].slot == 17, "Dual-Wielder poison gets MH + OH")

  -- 2e. Sharpening Stone (bladed) vs Weightstone (blunt) + unknown-subtype fallback
  local c5 = mk({ class = "WARRIOR", equipped = { [16] = { 17103 }, [17] = { 19335 } } }) -- Sword + Mace
  local sSharp = c5.ns.quickApply.targetSlots("stone", 12404, "Dense Sharpening Stone")
  check(#sSharp == 1 and sSharp[1].slot == 16, "Sharpening Stone selects bladed MH Sword only (got " .. #sSharp .. ")")
  local sWeight = c5.ns.quickApply.targetSlots("stone", 12643, "Dense Weightstone")
  check(#sWeight == 1 and sWeight[1].slot == 17, "Weightstone selects blunt OH Mace only (got " .. #sWeight .. ")")

  local c5u = mk({ equipped = { [16] = { 99001 } } }) -- Unknown subtype
  local sUnk = c5u.ns.quickApply.targetSlots("stone", 12404, "Dense Sharpening Stone")
  check(#sUnk == 1 and sUnk[1].slot == 16, "Unknown weapon subtype falls back cleanly to MH")

  -- 2f. Armor Kit shows ONLY equipped Chest(5), Legs(7), Hands(10), Feet(8)
  local c6 = mk({ equipped = { [5] = { 14152 }, [8] = { 16912 }, [16] = { 18842 } } })
  local sKit2 = c6.ns.quickApply.targetSlots("kit", 15564, "Rugged Armor Kit")
  check(#sKit2 == 2 and sKit2[1].slot == 5 and sKit2[2].slot == 8, "Armor Kit skips unequipped Legs & Hands")

  c6.opts.equipped = { [5] = { 14152 }, [7] = { 16915 }, [10] = { 16913 }, [8] = { 16912 } }
  local sKit4 = c6.ns.quickApply.targetSlots("kit", 15564, "Rugged Armor Kit")
  check(#sKit4 == 4 and sKit4[1].slot == 5 and sKit4[2].slot == 7 and sKit4[3].slot == 10 and sKit4[4].slot == 8,
    "Armor Kit returns all 4 equipped slots in order Chest, Legs, Hands, Feet")

  -- 2g. Fishing Lure: Fishing Pole equipped vs Staff equipped (cue card) vs unknown MH fallback
  local c7 = mk({ equipped = { [16] = { 19970 } } })
  local sLurePole = c7.ns.quickApply.targetSlots("lure", 6533, "Aquadynamic Fish Attractor")
  check(#sLurePole == 1 and sLurePole[1].slot == 16, "Fishing Lure shows MH Fishing Pole")

  c7.opts.equipped = { [16] = { 18842 } } -- Staff, NOT a Fishing Pole
  local sLureNoPole = c7.ns.quickApply.targetSlots("lure", 6533, "Aquadynamic Fish Attractor")
  check(#sLureNoPole == 0, "Fishing Lure with Staff returns 0 apply slots")
  c7.ns.quickApply.open({ itemID = 6533, name = "Aquadynamic Fish Attractor", icon = ITEMS[6533].icon, kind = "lure", preview = true })
  local w7 = c7.ns.quickApply.frame
  check(w7 and w7:IsShown(), "Fishing Lure without pole still opens cue popover")
  check(w7.cueCard and w7.cueCard:IsShown(), "Cue card shown when no Fishing Pole equipped")
  check(w7.cueCard.label:GetText() == "Equip a Fishing Pole first", "Cue card text matches: " .. tostring(w7.cueCard.label:GetText()))
  local ovLure1 = c7.env.FantasyForceQuickApplySlot_1
  check(not ovLure1 or not ovLure1:IsShown(), "Cue card has NO active secure overlay")

  -- Live UNIT_INVENTORY_CHANGED refresh: equipping a Fishing Pole while popover is open swaps cue card -> live slot card!
  c7.opts.equipped = { [16] = { 19970 } }
  c7.fire("UNIT_INVENTORY_CHANGED", "player")
  check(not w7.cueCard:IsShown(), "UNIT_INVENTORY_CHANGED hides cue card once pole equipped")
  check(w7.slotCards[1]:IsShown() and w7.slotCards[1].nameText:GetText() == "Arcanite Fishing Pole",
    "UNIT_INVENTORY_CHANGED refreshes slot card to Arcanite Fishing Pole")
  check(c7.env.FantasyForceQuickApplySlot_1 and c7.env.FantasyForceQuickApplySlot_1:IsShown(),
    "UNIT_INVENTORY_CHANGED arms & shows secure overlay for newly equipped pole")
  c7.ns.quickApply.close()

  c7.opts.equipped = { [16] = { 99001 } } -- Unknown MH item
  local sLureUnk = c7.ns.quickApply.targetSlots("lure", 6533, "Aquadynamic Fish Attractor")
  check(#sLureUnk == 1 and sLureUnk[1].slot == 16, "Fishing Lure with unknown MH falls back to MH")

  assertClean(c1, "section 2a")
  assertClean(c4, "section 2d")
  assertClean(c7, "section 2g")
end

-- ============================================================================
-- 3. Themes, Live GetWeaponEnchantInfo() Readout & Tooltips
-- ============================================================================
do
  local c = mk({ class = "ROGUE", equipped = { [16] = { 18816 }, [17] = { 18805 } } })
  local QA = c.ns.quickApply

  -- All 5 themes present with exact titles
  local expectedTitles = {
    oil = "Anoint Weapon",
    stone = "Hone Weapon",
    poison = "Coat Blade",
    kit = "Reinforce Armor",
    lure = "Bait Pole",
  }
  for k, title in pairs(expectedTitles) do
    local th = QA.THEMES and QA.THEMES[k]
    check(type(th) == "table", "QA.THEMES." .. k .. " exists")
    check(th.title == title, "QA.THEMES." .. k .. ".title == " .. title .. " (got " .. tostring(th.title) .. ")")
  end

  -- Active weapon enchant on MH (24m left, 5 charges) + none on OH
  c.weaponEnchant = { hasMH = true, mhExp = 24 * 60 * 1000, mhCharges = 5, hasOH = false, ohExp = 0, ohCharges = 0 }
  QA.preview("oil")
  tick(c, 0.35)
  local win = QA.frame
  check(win and win:IsShown(), "preview('oil') opens themed popover")
  check(win.titleText:GetText() == "Anoint Weapon", "Oil title is Anoint Weapon")
  check(win.titleText._fontFile == "Fonts\\MORPHEUS.TTF", "Header title uses MORPHEUS.TTF")
  check(win.itemText:GetText() == "Brilliant Mana Oil", "Header item name is Brilliant Mana Oil")
  check(win.itemText._fontFile == "Fonts\\FRIZQT__.TTF", "Consumable name uses FRIZQT__.TTF")

  local card1, card2 = win.slotCards[1], win.slotCards[2]
  check(card1:IsShown() and card2:IsShown(), "Both MH & OH cards shown for dual-wield")
  check(card1.nameText:GetText() == "Perdition's Blade", "MH card shows equipped item name")
  check(card1.slotLabel:GetText() == "Main Hand", "MH card shows Main Hand label")
  check(card1.statusText:GetText() == "Active \194\183 24m left (5 charges)",
    "MH active enchant readout: got " .. tostring(card1.statusText:GetText()))
  local r1, g1, b1 = card1.statusText:GetTextColor()
  check(g1 > 0.8 and g1 > r1, "Active enchant with >=5m renders in bright emerald")

  check(card2.nameText:GetText() == "Core Hound Tooth", "OH card shows equipped item name")
  check(card2.slotLabel:GetText() == "Off-Hand", "OH card shows Off-Hand label")
  check(card2.statusText:GetText() == "No weapon buff", "OH inactive readout: got " .. tostring(card2.statusText:GetText()))

  -- Low-time active enchant (< 5m) switches to warm amber
  c.weaponEnchant = { hasMH = true, mhExp = 3 * 60 * 1000, mhCharges = 1, hasOH = true, ohExp = 45 * 1000, ohCharges = 0 }
  QA.refresh()
  check(card1.statusText:GetText() == "Active \194\183 3m left (1 charge)",
    "Low-time singular charge readout: got " .. tostring(card1.statusText:GetText()))
  local lr, lg = card1.statusText:GetTextColor()
  check(lr > 0.9 and lg > 0.65, "Low-time enchant renders in warm amber")
  check(card2.statusText:GetText() == "Active \194\183 45s left",
    "Sub-minute enchant without charges: got " .. tostring(card2.statusText:GetText()))

  -- Depleted 0-charge poison (by enchantID) must NOT show green Active
  c.weaponEnchant = {
    hasMH = true, mhExp = 8 * 60 * 1000, mhCharges = 0, mhID = 324, -- Instant Poison II (0 charges)
    hasOH = true, ohExp = 19 * 60 * 1000, ohCharges = 59, ohID = 324,
  }
  QA.refresh()
  check(card1.statusText:GetText() == "No charges \194\183 8m left",
    "0-charge poison MH must show No charges: got " .. tostring(card1.statusText:GetText()))
  local dr, dg, db = card1.statusText:GetTextColor()
  check(dr > 0.9 and dg < 0.7 and db < 0.5, "0-charge poison renders in coral-amber, not green")
  check(card2.statusText:GetText() == "Active \194\183 19m left (59 charges)",
    "OH with 59 charges remains Active: got " .. tostring(card2.statusText:GetText()))
  local okR, okG = card2.statusText:GetTextColor()
  check(okG > 0.8 and okG > okR, "OH with 59 charges stays bright emerald")

  -- Unknown/custom enchantID with tooltip showing depleted poison or (0 charges)
  local prevTooltipInfo = c.env.C_TooltipInfo
  c.env.C_TooltipInfo = {
    GetInventoryItem = function(_, slotID)
      if slotID == 16 then
        return { lines = { { leftText = "Meathook Slicer" }, { leftText = "|cff00ff00Instant Poison II (8 min)|r" } } }
      elseif slotID == 17 then
        return { lines = { { leftText = "Core Hound Tooth" }, { leftText = "|cff00ff00Brilliant Wizard Oil (22 min)|r" } } }
      end
      return nil
    end,
  }
  c.weaponEnchant = {
    hasMH = true, mhExp = 8 * 60 * 1000, mhCharges = 0, mhID = 99999,
    hasOH = true, ohExp = 22 * 60 * 1000, ohCharges = 0, ohID = 2628, -- Brilliant Wizard Oil (no charges)
  }
  QA.refresh()
  check(card1.statusText:GetText() == "No charges \194\183 8m left",
    "Tooltip-detected 0-charge poison shows No charges: got " .. tostring(card1.statusText:GetText()))
  check(card2.statusText:GetText() == "Active \194\183 22m left",
    "Duration-only Wizard Oil with 0 charges stays Active: got " .. tostring(card2.statusText:GetText()))
  c.env.C_TooltipInfo = prevTooltipInfo

  -- Zero duration + zero charges -> No weapon buff
  local zTxt, zAct, zLow = QA.formatWeaponEnchant(true, 0, 0, 324, 16)
  check(zTxt == "No weapon buff" and not zAct and not zLow,
    "has=true with 0ms and 0 charges reads No weapon buff: got " .. tostring(zTxt))

  -- Tooltip forwarding via UIParent secure overlay
  local ov1 = c.env.FantasyForceQuickApplySlot_1
  check(ov1 ~= nil and ov1:IsShown(), "Secure overlay 1 exists and is shown")
  ov1._scripts.OnEnter(ov1)
  check(c.tooltip:IsShown(), "Overlay OnEnter shows GameTooltip")
  check(c.tooltip._invSlot == 16, "GameTooltip shows inventory item for slot 16")
  local foundHint = false
  for _, ln in ipairs(c.tooltip._lines or {}) do
    if tostring(ln):find("Click to apply Brilliant Mana Oil", 1, true) then foundHint = true end
  end
  check(foundHint, "GameTooltip includes Click to apply hint")
  ov1._scripts.OnLeave(ov1)
  check(not c.tooltip:IsShown(), "Overlay OnLeave hides GameTooltip")

  -- Cycle all 5 themes via QA.preview
  for k, title in pairs(expectedTitles) do
    QA.preview(k)
    check(win.titleText:GetText() == title, "preview('" .. k .. "') updates title to " .. title)
  end
  QA.close()
  assertClean(c, "section 3 themes & enchant readout")
end

-- ============================================================================
-- 4. End-to-End Bag Right-Click Trigger, Clamping, 1-Click Apply & Toggle
-- ============================================================================
do
  local c = mk({ equipped = { [16] = { 17103 }, [17] = { 19309 } } }) -- Sword + Off-Hand Book
  local QA = c.ns.quickApply

  -- 4a. Right-click Brilliant Mana Oil (bag 0, slot 1) -> SpellIsTargeting -> CURRENT_SPELL_CAST_CHANGED
  c.cursorX, c.cursorY = 600, 380
  c.env.C_Container.UseContainerItem(0, 1)
  check(QA.pending ~= nil and QA.pending.itemID == 20748 and QA.pending.kind == "oil",
    "UseContainerItem records pending Brilliant Mana Oil")
  check(not (QA.frame and QA.frame:IsShown()), "Popover waits for SpellIsTargeting before opening")

  c.spellTargeting = true
  c.spellCanTargetItem = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  tick(c, 0.35)

  local win = QA.frame
  check(win and win:IsShown(), "Popover opens on CURRENT_SPELL_CAST_CHANGED while SpellIsTargeting")
  check(win.titleText:GetText() == "Anoint Weapon", "Header theme set to oil")
  check(win.itemText:GetText() == "Brilliant Mana Oil", "Header displays Brilliant Mana Oil")

  -- Check clamping inside [16, sw - 16] x [16, sh - 16]
  local l, b, w, h = FakeGame.rect(c, win)
  check(l >= 16 and (l + w) <= (1440 - 16) and b >= 16 and (b + h) <= (870 - 16),
    string.format("Popover clamped in viewport: (%.1f, %.1f, %.1f, %.1f)", l, b, w, h))

  -- Test extreme top-right and bottom-left corners clamp strictly inside [16, sw-16] x [16, sh-16]
  c.cursorX, c.cursorY = 1438, 868
  QA.positionNearCursor()
  local lTR, bTR, wTR, hTR = FakeGame.rect(c, win)
  check(lTR >= 16 and (lTR + wTR) <= (1440 - 16) and bTR >= 16 and (bTR + hTR) <= (870 - 16),
    string.format("Top-right corner clamped: (%.1f, %.1f, %.1f, %.1f)", lTR, bTR, wTR, hTR))

  c.cursorX, c.cursorY = 0, 0
  QA.positionNearCursor()
  local lBL, bBL, wBL, hBL = FakeGame.rect(c, win)
  check(lBL >= 16 and (lBL + wBL) <= (1440 - 16) and bBL >= 16 and (bBL + hBL) <= (870 - 16),
    string.format("Bottom-left corner clamped: (%.1f, %.1f, %.1f, %.1f)", lBL, bBL, wBL, hBL))

  -- Click secure overlay while SpellIsTargeting() == true -> runs /use 16 and closes popover!
  local ov1 = c.env.FantasyForceQuickApplySlot_1
  local ov2 = c.env.FantasyForceQuickApplySlot_2
  check(ov1 and ov1:IsShown(), "MH overlay shown")
  check(not ov2 or not ov2:IsShown(), "OH overlay hidden because OH is a Book")

  local applied0 = #(c.appliedItemTargets or {})
  FakeGame.click(c, ov1, "LeftButton")
  check(ov1:GetAttribute("type") == "macro", "Overlay arms type=macro")
  check(ov1:GetAttribute("macrotext") == "/use 16",
    "When targeting, macrotext is '/use 16', got: " .. tostring(ov1:GetAttribute("macrotext")))
  check(#(c.appliedItemTargets or {}) == applied0 + 1 and c.appliedItemTargets[#c.appliedItemTargets] == 16,
    "Clicking overlay applied oil to slot 16")
  check(not win:IsShown(), "Popover closes cleanly after applying")
  check(not ov1:IsShown(), "Overlay hides cleanly when popover closes")

  -- 4b. Non-targeting 1-click apply (re-armed real item without active cursor) + preview click safety (P2-3)
  c.spellTargeting = false
  c.spellCanTargetItem = false
  QA.open({ itemID = 20748, name = "Brilliant Mana Oil", icon = ITEMS[20748].icon, kind = "oil", preview = false })
  tick(c, 0.35)
  check(win:IsShown() and ov1:IsShown(), "Re-opened popover shows overlay")
  local uses0 = #(c.uses or {})
  FakeGame.click(c, ov1, "LeftButton")
  check(ov1:GetAttribute("macrotext") == "/use item:20748\n/use 16",
    "When not targeting, macrotext is '/use item:20748\\n/use 16', got: " .. tostring(ov1:GetAttribute("macrotext")))
  check(#(c.uses or {}) == uses0 + 2 and c.uses[uses0 + 1].item == "item:20748" and c.uses[uses0 + 2].slot == 16,
    "Non-targeting click runs /use item:20748 then /use 16")
  check(not win:IsShown(), "Popover closes after non-targeting 1-click apply")

  -- 4b2. Preview mode click MUST NOT consume any real item (P2-3)
  QA.preview("oil")
  tick(c, 0.35)
  check(win:IsShown() and ov1:IsShown() and QA.current and QA.current.preview == true, "Preview popover open")
  local usesPrev = #(c.uses or {})
  FakeGame.click(c, ov1, "LeftButton")
  check(ov1:GetAttribute("macrotext") == "", "Preview click clears macrotext to '' (never consumes real item)")
  check(#(c.uses or {}) == usesPrev, "Preview click executed 0 /use commands")
  check(not win:IsShown(), "Preview popover closes cleanly after click")

  -- 4c. SpellIsTargeting() turning false closes live popover
  c.env.C_Container.UseContainerItem(0, 1)
  c.spellTargeting = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(win:IsShown(), "Popover opened on live targeting")
  c.spellTargeting = false
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(not win:IsShown(), "Popover closes automatically when SpellIsTargeting turns false")

  -- 4d. Stale click (> 2.0s ago) does NOT open popover
  c.env.C_Container.UseContainerItem(0, 1)
  run(2.5)
  c.spellTargeting = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(not win:IsShown(), "Click older than 2.0s does NOT trigger popover")
  c.spellTargeting = false

  -- 4e. Non-supported consumable (Major Mana Potion, bag 0 slot 6) does NOT trigger popover
  c.env.C_Container.UseContainerItem(0, 6)
  c.spellTargeting = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(not win:IsShown(), "Non-supported consumable does NOT trigger popover")
  c.spellTargeting = false

  -- 4f. Enable / disable toggle (FantasyForceDB.quickApply)
  check(QA.isEnabled() == true, "Quick Apply enabled by default")
  QA.setEnabled(false)
  check(QA.isEnabled() == false and c.env.FantasyForceDB.quickApply == false, "QA.setEnabled(false) persists to FantasyForceDB.quickApply")
  c.env.C_Container.UseContainerItem(0, 1)
  c.spellTargeting = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(not win:IsShown(), "Disabled Quick Apply never opens popover")
  c.spellTargeting = false
  QA.setEnabled(true)
  check(QA.isEnabled() == true and c.env.FantasyForceDB.quickApply == true, "QA.setEnabled(true) re-enables Quick Apply")

  assertClean(c, "section 4 trigger & 1-click apply")
end

-- ============================================================================
-- 5. Combat Safety, Escape Close, Drag Sync, Secret Values, Zero Idle OnUpdate
-- ============================================================================
do
  local c = mk({ class = "ROGUE", equipped = { [16] = { 18816 }, [17] = { 18805 } } })
  local QA = c.ns.quickApply

  c.env.C_Container.UseContainerItem(0, 3) -- Instant Poison VI
  c.spellTargeting = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  tick(c, 0.35)

  local win = QA.frame
  local ov1 = c.env.FantasyForceQuickApplySlot_1
  local ov2 = c.env.FantasyForceQuickApplySlot_2

  -- 5a. Strict descendant & anchor audit
  auditWindowClean(c, win, "QuickApply popover")
  check(ov1 and rawget(ov1, "_secure") == true and ov1:GetParent() == c.env.UIParent, "ov1 is UIParent-parented secure button")
  check(ov2 and rawget(ov2, "_secure") == true and ov2:GetParent() == c.env.UIParent, "ov2 is UIParent-parented secure button")
  for _, ov in ipairs({ ov1, ov2 }) do
    for _, pt in ipairs(ov._points or {}) do
      check(pt.rel == c.env.UIParent, "overlay anchor relativeTo MUST be UIParent")
    end
  end

  -- 5b. Zero idle OnUpdate after open animation settles
  check(countActiveUpdaters(c, win) == 0, "Zero idle OnUpdate while popover rests open")

  -- 5c. Header drag re-aligns overlays
  local beforeL = FakeGame.rect(c, ov1)
  win:ClearAllPoints()
  win:SetPoint("BOTTOMLEFT", c.env.UIParent, "BOTTOMLEFT", 420, 320)
  if win.headerDrag and win.headerDrag._scripts.OnDragStop then
    win.headerDrag._scripts.OnDragStop(win.headerDrag)
  end
  local afterL = FakeGame.rect(c, ov1)
  local visL = FakeGame.rect(c, win.slotCards[1])
  check(afterL ~= beforeL and math.abs(afterL - visL) <= 1.5, "Header drag re-aligns UIParent secure overlay")

  -- 5d. Escape closes popover with ZERO UISpecialFrames
  check(#(c.env.UISpecialFrames or {}) == 0, "Zero UISpecialFrames before Escape")
  FakeGame.keyDown(c, "ESCAPE")
  FakeGame.keyUp(c, "ESCAPE")
  check(not win:IsShown(), "ESCAPE closes Quick Apply popover via override binding")
  check(not ov1:IsShown() and not ov2:IsShown(), "ESCAPE hides all secure overlays")
  check(#(c.env.UISpecialFrames or {}) == 0, "Zero UISpecialFrames after Escape")

  -- 5e. PLAYER_REGEN_DISABLED closes popover, hides overlays, and window remains combat-safe
  c.env.C_Container.UseContainerItem(0, 3)
  c.spellTargeting = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  tick(c, 0.35)
  check(win:IsShown() and ov1:IsShown(), "Popover & overlays open before combat")

  FakeGame.enterCombat(c)
  check(not win:IsShown(), "PLAYER_REGEN_DISABLED closes popover")
  check(not ov1:IsShown() and not ov2:IsShown(), "PLAYER_REGEN_DISABLED hides all overlays")

  -- Even if opened or moved in combat, zero blocked/errors!
  win:StartMoving()
  win:StopMovingOrSizing()
  win:Hide()
  FakeGame.leaveCombat(c)
  c.spellTargeting = false

  -- 5f. Secret value (issecretvalue) resilience across classify, onItemUse, and GetWeaponEnchantInfo
  local secretTag = {}
  c.env.issecretvalue = function(v) return v == secretTag end
  check(QA.classify(secretTag, secretTag) == nil, "classify guards secret values cleanly")
  check(QA.onItemUse(secretTag, secretTag, secretTag, secretTag) == nil, "onItemUse guards secret values cleanly")
  local origEnch = c.env.GetWeaponEnchantInfo
  c.env.GetWeaponEnchantInfo = function() return secretTag, secretTag, secretTag, secretTag, secretTag, secretTag, secretTag, secretTag end
  QA.preview("oil")
  tick(c, 0.35)
  check(win:IsShown(), "Popover renders cleanly even when GetWeaponEnchantInfo returns secret values")
  QA.close()
  c.env.GetWeaponEnchantInfo = origEnch
  c.env.issecretvalue = nil

  -- 5g. Zero idle OnUpdate after closing
  check(countActiveUpdaters(c, win) == 0, "Zero idle OnUpdate after close")

  assertClean(c, "section 5 combat safety & secret guards")
end

-- ============================================================================
-- 6. Graceful Fallback When ns.btnSkin Is Nil + Pure CRLF Verification
-- ============================================================================
do
  local c = mk({ equipped = { [16] = { 18842 } } })
  c.ns.btnSkin = nil
  local QA = c.ns.quickApply
  QA.preview("stone")
  check(QA.frame and QA.frame:IsShown(), "Popover still builds & opens cleanly when ns.btnSkin is nil")
  check(QA.frame.titleText:GetText() == "Hone Weapon", "Theme title set when ns.btnSkin is nil")
  QA.close()
  assertClean(c, "section 6 ns.btnSkin nil fallback")
end

-- ============================================================================
-- 7. Top-Left Cursor Placement, Instant Appear & Additive Open Flash
-- ============================================================================
do
  local c = mk({ equipped = { [16] = { 18842 } } })
  local QA = c.ns.quickApply

  -- 7a. Default placement: top-left of cursor when space fits (cursor at 900, 380)
  c.cursorX, c.cursorY = 900, 380
  c.env.C_Container.UseContainerItem(0, 1) -- Brilliant Mana Oil
  c.spellTargeting = true
  c.spellCanTargetItem = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")

  local win = QA.frame
  check(win and win:IsShown(), "section 7: popover opens immediately on trigger")

  -- Instant appear: full scale=1, alpha=1, exact final rect immediately on open (no motion/scale anim)
  check(win:GetScale() == 1, "section 7: win:GetScale() == 1 immediately on open (got " .. tostring(win:GetScale()) .. ")")
  check(win:GetAlpha() == 1, "section 7: win:GetAlpha() == 1 immediately on open (got " .. tostring(win:GetAlpha()) .. ")")
  local l0, b0, w0, h0 = FakeGame.rect(c, win)
  check((l0 + w0) < 900 and b0 > 380,
    string.format("section 7: default placement is top-left of cursor (900,380): got l=%.1f r=%.1f b=%.1f", l0, l0 + w0, b0))

  -- Eye-catching flash: visible, additive OVERLAY, bright right on open, boosts iconGlow
  check(win.openFlash ~= nil, "section 7: win.openFlash exists")
  check(win.openFlash:IsShown(), "section 7: win.openFlash is visible immediately on open")
  check(win.openFlash._blend == "ADD", "section 7: win.openFlash uses ADD blend mode")
  check(win.openFlash._layer == "OVERLAY", "section 7: win.openFlash renders on OVERLAY layer")
  local peakAlpha = win.openFlash:GetAlpha()
  check(peakAlpha >= 0.65 and peakAlpha <= 0.85,
    "section 7: win.openFlash starts bright (~0.72), got " .. tostring(peakAlpha))
  check(win.iconGlow and win.iconGlow:GetAlpha() >= 0.90,
    "section 7: win.iconGlow boosts on open (~0.95), got " .. tostring(win.iconGlow and win.iconGlow:GetAlpha()))
  check(win._flashDriver ~= nil and not win._flashDriver:IsMouseEnabled(),
    "section 7: win._flashDriver exists with mouse disabled")

  -- Mid-flash check: window does NOT move or scale; flash dims smoothly
  tick(c, 0.10)
  check(win:GetScale() == 1 and win:GetAlpha() == 1, "section 7: scale & alpha stay 1 mid-flash")
  local lm, bm, wm, hm = FakeGame.rect(c, win)
  check(lm == l0 and bm == b0 and wm == w0 and hm == h0,
    "section 7: window rect never shifts during open flash")
  local midAlpha = win.openFlash:GetAlpha()
  check(win.openFlash:IsShown() and midAlpha > 0 and midAlpha < peakAlpha,
    "section 7: win.openFlash fades smoothly mid-flash (peak=" .. tostring(peakAlpha) .. ", mid=" .. tostring(midAlpha) .. ")")

  -- After settle (total >= 0.35s): flash hidden, iconGlow restored to 0.55, zero idle OnUpdate
  tick(c, 0.25)
  check(not win.openFlash:IsShown(), "section 7: win.openFlash hides cleanly after settle")
  check(win.openFlash:GetAlpha() == 0, "section 7: win.openFlash alpha is 0 after settle")
  check(math.abs(win.iconGlow:GetAlpha() - 0.55) < 0.01,
    "section 7: win.iconGlow settles back to 0.55 (got " .. tostring(win.iconGlow:GetAlpha()) .. ")")
  check(countActiveUpdaters(c, win) == 0, "section 7: zero idle OnUpdate after flash settles")
  local l1, b1, w1, h1 = FakeGame.rect(c, win)
  check(l1 == l0 and b1 == b0 and w1 == w0 and h1 == h0,
    "section 7: window rect unchanged from open through settle")

  -- 7b. Near left edge (100, 380): flips cleanly RIGHT of cursor while staying ABOVE
  c.cursorX, c.cursorY = 100, 380
  QA.positionNearCursor()
  local lL, bL, wL, hL = FakeGame.rect(c, win)
  check(lL > 100 and bL > 380,
    string.format("section 7: near left edge (100,380) flips right & stays above: l=%.1f b=%.1f", lL, bL))
  check(lL >= 16 and (lL + wL) <= (1440 - 16) and bL >= 16 and (bL + hL) <= (870 - 16),
    "section 7: near left edge stays clamped in viewport")

  -- 7c. Near top edge (900, 820): flips cleanly BELOW cursor while staying LEFT
  c.cursorX, c.cursorY = 900, 820
  QA.positionNearCursor()
  local lT, bT, wT, hT = FakeGame.rect(c, win)
  check((lT + wT) < 900 and (bT + hT) < 820,
    string.format("section 7: near top edge (900,820) flips below & stays left: l=%.1f r=%.1f b=%.1f t=%.1f", lT, lT + wT, bT, bT + hT))
  check(lT >= 16 and (lT + wT) <= (1440 - 16) and bT >= 16 and (bT + hT) <= (870 - 16),
    "section 7: near top edge stays clamped in viewport")

  -- 7d. Close mid-flash stops flash & clears OnUpdate immediately
  QA.close()
  c.spellTargeting = false
  c.cursorX, c.cursorY = 900, 380
  QA.preview("poison")
  check(win.openFlash:IsShown(), "section 7: flash active right after preview reopen")
  QA.close()
  check(not win.openFlash:IsShown(), "section 7: QA.close() hides openFlash immediately")
  check(countActiveUpdaters(c, win) == 0, "section 7: QA.close() clears OnUpdate immediately")

  -- 7e. Direct win:Hide() mid-flash stops flash via OnHide hook
  QA.preview("stone")
  check(win.openFlash:IsShown(), "section 7: flash active before direct Hide()")
  win:Hide()
  check(not win.openFlash:IsShown(), "section 7: OnHide stops openFlash immediately")
  check(countActiveUpdaters(c, win) == 0, "section 7: OnHide clears OnUpdate immediately")
  QA.close()

  -- 7f. C_Timer.After safety fallback settles flash even when OnUpdate never ticks
  QA.preview("kit")
  check(win.openFlash:IsShown(), "section 7: flash active before timer-only settle")
  run(0.35)
  check(not win.openFlash:IsShown(), "section 7: C_Timer.After fallback hides openFlash without OnUpdate ticks")
  check(countActiveUpdaters(c, win) == 0, "section 7: C_Timer.After fallback clears OnUpdate")
  QA.close()

  auditWindowClean(c, win, "section 7 flash & instant open")
  assertClean(c, "section 7 top-left placement, instant appear & flash")
end

-- ============================================================
-- 8. Action bars, macros & C++ secure action clicks (GetMouseFoci)
-- ============================================================
do
  local c = mk({
    class = "ROGUE",
    equipped = { [16] = { 18816 }, [17] = { 18805 } },
  })
  local QA = c.ns.quickApply
  local slots = {
    [12] = { kind = "item", id = 20748 }, -- Brilliant Mana Oil
    [13] = { kind = "item", id = 8928 },  -- Instant Poison VI
    [14] = { kind = "macro", id = 5 },
  }
  local macros = {
    [5] = { name = "Deadly Poison V", link = "|cffffffff|Hitem:20844::::::::60:::::::|h[Deadly Poison V]|h|r" },
  }
  c.env.GetActionInfo = function(slot)
    local r = slots[slot]
    if r then return r.kind, r.id end
    return nil
  end
  c.env.GetMacroItem = function(idx)
    local m = macros[idx]
    if m then return m.name, m.link end
    return nil
  end
  local origUseAction = function(slot)
    if slots[slot] then c.spellTargeting = true end
  end
  c.env.UseAction = origUseAction
  local origUseByName = function(item)
    if item then c.spellTargeting = true end
  end
  c.env.UseItemByName = origUseByName
  c.env.C_Item = c.env.C_Item or {}
  c.env.C_Item.UseItemByName = origUseByName
  QA._hooksInstalled = false
  QA.installHooks()

  -- 8a. Direct UseAction on an item slot (Brilliant Mana Oil on action bar)
  c.spellTargeting = false
  c.env.UseAction(12)
  check(QA.frame and QA.frame:IsShown(), "section 8: UseAction(oil slot) opens QuickApply")
  check(QA.current and QA.current.kind == "oil", "section 8: oil slot classified as oil")
  QA.close()
  c.spellTargeting = false

  -- 8b. Direct UseAction on a macro slot (/use Deadly Poison)
  c.env.UseAction(14)
  check(QA.frame and QA.frame:IsShown(), "section 8: UseAction(macro slot) opens QuickApply")
  check(QA.current and QA.current.kind == "poison", "section 8: macro slot classified as poison")
  QA.close()
  c.spellTargeting = false

  -- 8c. C++ secure click bypassing Lua UseAction: GetMouseFoci() inspects button under cursor on CURRENT_SPELL_CAST_CHANGED
  QA.pending = nil
  local fakeBtn = { action = 13 }
  c.env.GetMouseFoci = function() return { fakeBtn } end
  c.spellTargeting = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(QA.frame and QA.frame:IsShown(), "section 8: GetMouseFoci action button opens QuickApply on CURRENT_SPELL_CAST_CHANGED")
  check(QA.current and QA.current.kind == "poison", "section 8: GetMouseFoci slot classified as poison")
  QA.close()
  c.spellTargeting = false
  c.env.GetMouseFoci = nil

  -- 8d. UseItemByName hook (e.g. /use Brilliant Mana Oil)
  QA.pending = nil
  c.env.UseItemByName("Brilliant Mana Oil")
  check(QA.frame and QA.frame:IsShown(), "section 8: UseItemByName opens QuickApply")
  check(QA.current and QA.current.kind == "oil", "section 8: UseItemByName classified as oil")
  QA.close()
  c.spellTargeting = false
  run(0.05)
  assertClean(c, "section 8 action bar & macro hooks")
end

-- ============================================================
-- 9. RC25 Audit Regressions (P0-3, P1-5, P2-2)
-- ============================================================
do
  local c = mk({
    class = "MAGE",
    equipped = { [16] = { 19970 } }, -- Arcanite Fishing Pole (subclassID = 20)
  })
  local QA = c.ns.quickApply

  -- 9a. P2-2: Fishing Pole (subclassID 20) & misc weapon (subclassID 14) excluded from oil/poison/stone
  check(#QA.targetSlots("oil", 20748, "Brilliant Mana Oil") == 0, "Fishing Pole excluded from oil targets")
  check(#QA.targetSlots("poison", 8928, "Instant Poison VI") == 0, "Fishing Pole excluded from poison targets")
  check(#QA.targetSlots("stone", 12404, "Dense Sharpening Stone") == 0, "Fishing Pole excluded from stone targets")
  check(#QA.targetSlots("lure", 6533, "Aquadynamic Fish Attractor") == 1, "Fishing Pole STILL eligible for lures")

  ITEMS[99014] = { name = "Mining Pick", icon = "Interface\\Icons\\INV_Pick_02", quality = 1, classID = 2, subclassID = 14, itemType = "Weapon", itemSub = "Miscellaneous", equipLoc = "INVTYPE_WEAPON" }
  c.opts.equipped = { [16] = { 99014 } }
  check(#QA.targetSlots("oil", 20748, "Brilliant Mana Oil") == 0, "Misc weapon (subclass 14) excluded from oil")
  check(#QA.targetSlots("stone", 12404, "Dense Sharpening Stone") == 0, "Misc weapon (subclass 14) excluded from stone")

  -- 9b. P0-3: Stale QA.pending cleared on QA.open & QA.close so Disenchant within 2s NEVER pops QuickApply!
  c.opts.equipped = { [16] = { 18842 } }
  c.env.C_Container.UseContainerItem(0, 1) -- Brilliant Mana Oil -> sets QA.pending
  c.spellTargeting = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(QA.frame and QA.frame:IsShown(), "Oil opens QuickApply")
  check(QA.pending == nil, "QA.pending cleared when QuickApply opens")
  c.spellTargeting = false
  c.fire("CURRENT_SPELL_CAST_CHANGED") -- closes QuickApply (cancel/finish)
  check(not QA.frame:IsShown() and QA.pending == nil, "QA.pending stays nil after QA.close()")
  -- Within 0.5s, player clicks Disenchant (targeting cursor starts, NO QuickApply item used)
  run(0.5)
  c.spellTargeting = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(not QA.frame:IsShown(), "Disenchant within 2s MUST NOT re-open QuickApply from stale oil pending!")
  c.spellTargeting = false

  -- 9c. P0-3: inspectMouseAction skips forbidden frames & NEVER calls ActionButton_CalculateAction on bag slots
  local calcCalled = 0
  c.env.ActionButton_CalculateAction = function()
    calcCalled = calcCalled + 1
    return 12
  end
  c.env.GetActionInfo = function(slot)
    if slot == 12 then return "item", 20748 end
    return nil
  end
  local forbiddenFrame = setmetatable({
    IsForbidden = function() return true end,
  }, {
    __index = function(_, k)
      if k == "action" or k == "_state_action" then error("forbidden field access") end
      return nil
    end,
  })
  local bagSlotFrame = {
    GetID = function() return 12 end,
    GetAttribute = function(_, attr) return attr == "type" and "item" or nil end,
  }
  c.env.GetMouseFoci = function() return { forbiddenFrame, bagSlotFrame } end
  QA.pending = nil
  c.spellTargeting = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(calcCalled == 0, "ActionButton_CalculateAction MUST NOT be called when type ~= 'action' (bag slot)")
  check(not QA.frame:IsShown(), "Bag slot + forbidden frame do NOT falsely open QuickApply")
  c.spellTargeting = false

  -- When type == 'action', ActionButton_CalculateAction IS called and opens cleanly
  local actionBtnFrame = {
    GetAttribute = function(_, attr) return attr == "type" and "action" or nil end,
  }
  c.env.GetMouseFoci = function() return { actionBtnFrame } end
  c.spellTargeting = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(calcCalled == 1 and QA.frame:IsShown() and QA.current and QA.current.kind == "oil",
    "type == 'action' button invokes ActionButton_CalculateAction cleanly")
  QA.close()
  c.spellTargeting = false

  -- 9d. P1-5: Multi-line /use macro body fallback (GetMacroInfo & macrotext attribute) when GetMacroItem returns nil
  c.env.GetActionInfo = function(slot)
    if slot == 21 then return "macro", 9 end
    if slot == 22 then return "macro", 10 end
    return nil
  end
  c.env.GetMacroItem = function() return nil end
  c.env.GetMacroInfo = function(idx)
    if idx == 9 then return "OilMac", 134400, "/stopcasting\n/use Brilliant Wizard Oil" end
    if idx == 10 then return "IdMac", 134400, "#showtooltip\n/use 13\n/use item:20748" end
    return nil
  end
  c.env.GetMouseFoci = function() return { { action = 21 } } end
  c.spellTargeting = true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(QA.frame:IsShown() and QA.current and QA.current.kind == "oil",
    "Multi-line /stopcasting + /use Brilliant Wizard Oil opens QuickApply via GetMacroInfo fallback")
  QA.close()

  c.env.GetMouseFoci = function() return { { action = 22 } } end
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(QA.frame:IsShown() and QA.current and QA.current.itemID == 20748,
    "Multi-line /use item:20748 skips /use 13 and opens QuickApply")
  QA.close()

  local macroTextBtn = {
    GetAttribute = function(_, attr)
      if attr == "type" then return "macro" end
      if attr == "macrotext" then return "/stopcasting\n/use [mod] 14; Instant Poison VI" end
      return nil
    end,
  }
  c.env.GetMouseFoci = function() return { macroTextBtn } end
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(QA.frame:IsShown() and QA.current and QA.current.kind == "poison",
    "Custom secure macrotext button opens QuickApply via scanMacroBodyForItem")
  QA.close()
  c.spellTargeting = false
  c.env.GetMouseFoci = nil

  assertClean(c, "section 9 RC25 audit regressions")
end

if type(io) == "table" and type(io.open) == "function" then
  for _, path in ipairs({ "addon/FantasyForce/QuickApply.lua", "tools/addon-preview/quick-apply.test.lua" }) do
    local f = io.open(path, "rb")
    check(f ~= nil, "file exists for CRLF check: " .. path)
    local data = f:read("*a")
    f:close()
    local stripped = data:gsub("\r\n", "")
    check(stripped:find("\n", 1, true) == nil, path .. " must have pure CRLF (bareLF == 0)")
  end
end

print("quick-apply: all checks passed")
