-- FantasyForce Build 48 RC30: In-Panel Worn & Bag Target Item Picker + Enchant/Personal-Loot Upgrade tests.
-- Covers:
--  1. Modern C_TradeSkillUI Enchanting (recipeType = 2): slot detection, [Worn] before [Bag] + Vellum,
--     auto-select, dropdown switch + Escape/outside close, hover tooltip, CraftEnchant(id, 1, {}, itemLocation).
--  2. Modern C_TradeSkillUI targeted recipe (recipeType = 2) in non-Enchanting professions (Tailoring/BS).
--  3. Personal-loot upgrade consumables (mode = "apply") across Blacksmithing, Leatherworking, Engineering,
--     Enchanting (Wizard/Mana Oil), Tailoring (Spellthread/Embroidery), and Poisons — including weapon/armor
--     subclass filters, Apply (0) -> BAG_UPDATE_DELAYED -> Apply (1), UIParent secure overlay macrotext,
--     combat hide/restore.
--  4. Classic DoCraft Enchanting path + instant Apply secure overlay when SpellIsTargeting() activates.
--  5. CharPanel targeting-mode reliability: SpellCanTargetItem nil/secret/absent handling, drag unregistered
--     while targeting (restored afterward), MEDIUM strata & level above slot, clean /use <slot>.
--  6. Zero-overlap geometry bounds for ordinary, enchant, and apply modes (with & without reqStrip),
--     plus 12.0 issecretvalue safety, zero UISpecialFrames, zero taint, zero blocked/forbidden actions.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()

local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do
  SOURCES[i] = { name = name, src = ADDON_SOURCES[i] }
end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1793500000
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

local ITEMS = {
  -- Reagents
  [14344] = { name = "Large Brilliant Shard", quality = 3, icon = "Interface\\Icons\\INV_Enchant_ShardBrilliantLarge" },
  [16203] = { name = "Greater Eternal Essence", quality = 2, icon = "Interface\\Icons\\INV_Enchant_EssenceEternalLarge" },
  [16204] = { name = "Illusion Dust", quality = 1, icon = "Interface\\Icons\\INV_Enchant_DustIllusion" },
  [12365] = { name = "Dense Stone", quality = 1, icon = "Interface\\Icons\\INV_Misc_StoneTablet_07" },
  [12359] = { name = "Thorium Bar", quality = 1, icon = "Interface\\Icons\\INV_Ingot_07" },
  [8170]  = { name = "Rugged Leather", quality = 1, icon = "Interface\\Icons\\INV_Misc_LeatherScrap_02" },
  [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01" },
  [8924]  = { name = "Dust of Deterioration", quality = 1, icon = "Interface\\Icons\\INV_Misc_Dust_02" },
  -- Enchanting Vellum
  [38682] = { name = "Enchanting Vellum", quality = 1, icon = "Interface\\Icons\\INV_Scroll_03", classID = 7, subclassID = 12 },
  -- Upgrade consumables
  [20749] = { name = "Brilliant Wizard Oil", quality = 1, icon = "Interface\\Icons\\INV_Potion_105" },
  [20748] = { name = "Brilliant Mana Oil", quality = 1, icon = "Interface\\Icons\\INV_Potion_100" },
  [12404] = { name = "Dense Sharpening Stone", quality = 1, icon = "Interface\\Icons\\INV_Stone_SharpeningStone_05" },
  [12643] = { name = "Dense Weightstone", quality = 1, icon = "Interface\\Icons\\INV_Stone_WeightStone_05" },
  [12645] = { name = "Thorium Shield Spike", quality = 1, icon = "Interface\\Icons\\INV_Misc_ArmorKit_20" },
  [7969]  = { name = "Mithril Spurs", quality = 1, icon = "Interface\\Icons\\Ability_Rogue_Sprint" },
  [6043]  = { name = "Iron Counterweight", quality = 1, icon = "Interface\\Icons\\INV_Misc_Orb_01" },
  [15564] = { name = "Rugged Armor Kit", quality = 1, icon = "Interface\\Icons\\INV_Misc_ArmorKit_09" },
  [10548] = { name = "Sniper Scope", quality = 1, icon = "Interface\\Icons\\INV_Misc_Spyglass_02" },
  [24274] = { name = "Runic Spellthread", quality = 3, icon = "Interface\\Icons\\Spell_Arcane_Arcane01" },
  [24275] = { name = "Cloak Embroidery", quality = 3, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01" },
  [8928]  = { name = "Instant Poison VI", quality = 1, icon = "Interface\\Icons\\Ability_Poisons" },
  -- Worn / Bag Gear
  [19352] = { name = "Chromatically Tempered Sword", quality = 4, icon = "Interface\\Icons\\INV_Sword_51", equip = "INVTYPE_WEAPON", classID = 2, subclassID = 7 },
  [18805] = { name = "Core Hound Tooth", quality = 4, icon = "Interface\\Icons\\INV_Weapon_ShortBlade_11", equip = "INVTYPE_WEAPON", classID = 2, subclassID = 15 },
  [19323] = { name = "The Unstoppable Force", quality = 4, icon = "Interface\\Icons\\INV_Hammer_13", equip = "INVTYPE_2HWEAPON", classID = 2, subclassID = 5 },
  [18534] = { name = "Rod of the Ogre Magi", quality = 3, icon = "Interface\\Icons\\INV_Staff_32", equip = "INVTYPE_2HWEAPON", classID = 2, subclassID = 10 },
  [19349] = { name = "Elementium Reinforced Bulwark", quality = 4, icon = "Interface\\Icons\\INV_Shield_17", equip = "INVTYPE_SHIELD", classID = 4, subclassID = 6 },
  [19315] = { name = "Therazane's Touch", quality = 4, icon = "Interface\\Icons\\INV_Misc_Branch_01", equip = "INVTYPE_HOLDABLE", classID = 4, subclassID = 0 },
  [19970] = { name = "Arcanite Fishing Pole", quality = 3, icon = "Interface\\Icons\\INV_Fishingpole_01", equip = "INVTYPE_2HWEAPON", classID = 2, subclassID = 20 },
  [19105] = { name = "Frost Runed Headdress", quality = 3, icon = "Interface\\Icons\\INV_Helmet_61", equip = "INVTYPE_HEAD", classID = 4, subclassID = 1 },
  [14152] = { name = "Robe of the Archmage", quality = 4, icon = "Interface\\Icons\\INV_Chest_Cloth_38", equip = "INVTYPE_ROBE", classID = 4, subclassID = 1 },
  [19374] = { name = "Bracers of Arcane Accuracy", quality = 4, icon = "Interface\\Icons\\INV_Bracer_07", equip = "INVTYPE_WRIST", classID = 4, subclassID = 1 },
  [19432] = { name = "Circle of Applied Force", quality = 4, icon = "Interface\\Icons\\INV_Jewelry_Ring_37", equip = "INVTYPE_FINGER", classID = 4, subclassID = 0 },
  [19136] = { name = "Mana Igniting Cord", quality = 4, icon = "Interface\\Icons\\INV_Belt_11", equip = "INVTYPE_WAIST", classID = 4, subclassID = 1 },
  [19165] = { name = "Flarecore Leggings", quality = 4, icon = "Interface\\Icons\\INV_Pants_06", equip = "INVTYPE_LEGS", classID = 4, subclassID = 1 },
  [19131] = { name = "Snowblind Shoes", quality = 4, icon = "Interface\\Icons\\INV_Boots_Cloth_05", equip = "INVTYPE_FEET", classID = 4, subclassID = 1 },
  [19387] = { name = "Chromatic Boots", quality = 4, icon = "Interface\\Icons\\INV_Boots_Plate_04", equip = "INVTYPE_FEET", classID = 4, subclassID = 4 },
  [19378] = { name = "Cloak of the Brood Lord", quality = 4, icon = "Interface\\Icons\\INV_Misc_Cape_20", equip = "INVTYPE_CLOAK", classID = 4, subclassID = 1 },
  [19407] = { name = "Ebony Flame Gloves", quality = 4, icon = "Interface\\Icons\\INV_Gauntlets_27", equip = "INVTYPE_HAND", classID = 4, subclassID = 1 },
  [19361] = { name = "Ashjre'thul, Crossbow of Smiting", quality = 4, icon = "Interface\\Icons\\INV_Weapon_Crossbow_09", equip = "INVTYPE_RANGEDRIGHT", classID = 2, subclassID = 18 },
  [19130] = { name = "Cold Snap", quality = 4, icon = "Interface\\Icons\\INV_Wand_01", equip = "INVTYPE_RANGEDRIGHT", classID = 2, subclassID = 19 },
  -- Spare bag bracer
  [18497] = { name = "Sublime Wristguards", quality = 3, icon = "Interface\\Icons\\INV_Bracer_13", equip = "INVTYPE_WRIST", classID = 4, subclassID = 1 },
  -- Spare bag 1H sword
  [17103] = { name = "Azuresong Mageblade", quality = 4, icon = "Interface\\Icons\\INV_Sword_39", equip = "INVTYPE_WEAPONMAINHAND", classID = 2, subclassID = 7 },
  -- Worn / bag Neck
  [18814] = { name = "Choker of the Fire Lord", quality = 4, icon = "Interface\\Icons\\INV_Jewelry_Amulet_05", equip = "INVTYPE_NECK", classID = 4, subclassID = 0 },
  [19377] = { name = "Prestor's Talisman of Connivery", quality = 4, icon = "Interface\\Icons\\INV_Jewelry_Necklace_17", equip = "INVTYPE_NECK", classID = 4, subclassID = 0 },
}

local function makeClient(opts)
  opts = opts or {}
  local c = FakeGame.newClient({
    name = opts.name or "Elara Spellweave",
    class = opts.class or "MAGE",
    race = { "Human", "Human" },
    level = 60,
    guild = "Fantasy Force",
    sources = SOURCES,
    items = ITEMS,
    equipped = opts.equipped or {},
    bags = opts.bags or { [0] = {} },
    modernTradeSkill = opts.modernTradeSkill,
    now = function() return now end,
    time = function() return now end,
    after = after,
  })
  c.fire("PLAYER_LOGIN")
  run(0.2)
  return c
end

local function pickRecipeByName(c, w, name)
  local PS = c.ns.profStudio
  FakeGame.click(c, w.filterBtns.all)
  for _, r in ipairs(w.allRecipes or {}) do
    if r.name == name then
      w.pickedKey = r.name
      w.selectedRecipe = r
      PS.drawWindow(w.theme.key)
      return r
    end
  end
  error("Recipe not found: " .. tostring(name))
end

-- =========================================== 1. Modern C_TradeSkillUI Enchanting ===========================================
do
  local equipped = {
    [5]  = { 14152 }, -- Robe of the Archmage (Chest)
    [8]  = { 19131 }, -- Snowblind Shoes (Feet)
    [9]  = { 19374 }, -- Bracers of Arcane Accuracy (Wrist)
    [10] = { 19407 }, -- Ebony Flame Gloves (Hands)
    [15] = { 19378 }, -- Cloak of the Brood Lord (Back)
    [16] = { 19352 }, -- Chromatically Tempered Sword (1H Sword)
    [17] = { 19349 }, -- Elementium Reinforced Bulwark (Shield)
  }
  local bags = {
    [0] = {
      { id = 14344, count = 10 },
      { id = 16203, count = 10 },
      { id = 16204, count = 20 },
      { id = 18497, count = 1 }, -- Sublime Wristguards (Bag Wrist)
      { id = 38682, count = 5 }, -- Enchanting Vellum (Bag Vellum)
      { id = 17103, count = 1 }, -- Azuresong Mageblade (Bag Weapon)
      { id = 18534, count = 1 }, -- Rod of the Ogre Magi (Bag 2H Staff)
    },
  }
  local c = makeClient({ modernTradeSkill = true, equipped = equipped, bags = bags })
  local PS = c.ns.profStudio

  c.openTradeSkill({
    prof = "Enchanting",
    skill = 300,
    max = 300,
    list = {
      { id = 20011, name = "Enchant Bracer - Superior Stamina", recipeType = 2, skillType = "optimal",
        reagents = { { id = 16204, count = 4 } } },
      { id = 22749, name = "Enchant Weapon - Spell Power", recipeType = 2, skillType = "optimal",
        reagents = { { id = 14344, count = 2 }, { id = 16203, count = 4 } } },
      { id = 20036, name = "Enchant 2H Weapon - Major Intellect", recipeType = 2, skillType = "medium",
        reagents = { { id = 16203, count = 3 } } },
      { id = 20017, name = "Enchant Shield - Greater Stamina", recipeType = 2, skillType = "medium",
        reagents = { { id = 16204, count = 5 } } },
      { id = 13890, name = "Enchant Boots - Minor Speed", recipeType = 2, skillType = "easy",
        reagents = { { id = 14344, count = 1 } } },
      { id = 20025, name = "Enchant Chest - Greater Stats", recipeType = 2, skillType = "optimal",
        reagents = { { id = 14344, count = 1 }, { id = 16204, count = 4 } } },
      { id = 20015, name = "Enchant Cloak - Superior Defense", recipeType = 2, skillType = "easy",
        reagents = { { id = 16204, count = 4 } } },
      { id = 25078, name = "Enchant Gloves - Fire Power", recipeType = 2, skillType = "optimal",
        reagents = { { id = 14344, count = 2 } } },
      { id = 25129, name = "Brilliant Wizard Oil", item = 20749, recipeType = 1, skillType = "trivial",
        reagents = { { id = 14344, count = 1 }, { id = 16204, count = 2 } } },
      { id = 17180, name = "Enchanted Leather", item = 12810, recipeType = 1, skillType = "trivial",
        reagents = { { id = 16204, count = 1 } } },
    },
  })
  run(0.2)
  local w = PS.getWindow("enchanting")
  check(w and w.frame:IsShown(), "Modern Enchanting opens ProfStudio")

  -- 1a. Bracer enchant: defaults to None (Cursor / Trade) so Trade-window enchants work; lists [Worn] before [Bag] + Vellum
  pickRecipeByName(c, w, "Enchant Bracer - Superior Stamina")
  check(w.targetRow:IsShown(), "targetRow shown for Enchant Bracer")
  check(not w.qtyRow:IsShown() and not w.craftAllBtn:IsShown(), "qtyRow & craftAllBtn hidden on direct enchant")
  check(w.selectedTarget == nil, "Direct enchant does NOT prefill a worn target (leaves Cursor / Trade mode by default)")
  check(w.targetName:GetText() == "None (Cursor / Trade)" and w.targetTag:GetText() == "[Cursor]",
    "targetBtn shows None (Cursor / Trade) + [Cursor] by default")
  check(#w.eligibleTargets == 3, "Bracer targets = worn bracer + bag bracer + bag vellum, got " .. tostring(#w.eligibleTargets))
  check(w.eligibleTargets[1].source == "equipped" and w.eligibleTargets[2].itemID == 18497 and w.eligibleTargets[3].itemID == 38682,
    "Order is [Worn] first, then [Bag] bracer, then [Bag] Vellum")

  -- Click Enchant with None (Cursor / Trade) -> calls CraftRecipe (arms cursor for Trade window), NOT CraftEnchant!
  c.enchantCrafts = {}
  c.crafted = {}
  FakeGame.click(c, w.craftOneBtn)
  check(#c.enchantCrafts == 0, "CraftEnchant NOT called when target is None (Cursor / Trade)")
  check(#c.crafted == 1 and c.crafted[1].recipeID == 20011, "CraftRecipe called to arm enchant cursor for Trade/bags")

  -- Open dropdown menu: Row 1 is None (Cursor / Trade), Row 2 is [Worn] Bracers, Row 3 is [Bag] Bracer, Row 4 is [Vellum]
  FakeGame.click(c, w.targetBtn)
  check(w.targetMenu:IsShown(), "Clicking targetBtn opens targetMenu")
  check(w.targetMenuRows[1]:IsShown() and w.targetMenuRows[1].target.isNone == true, "Row 1 is None (Cursor / Trade)")
  check(w.targetMenuRows[2]:IsShown() and w.targetMenuRows[4]:IsShown(), "Dropdown shows None + all 3 target rows")
  -- Escape closes dropdown menu WITHOUT closing ProfStudio window
  local escBtn = c.env["FantasyForceProfStudio_enchantingEscape"]
  check(escBtn ~= nil, "Escape override button exists")
  FakeGame.click(c, escBtn, "LeftButton")
  check(not w.targetMenu:IsShown() and w.frame:IsShown(), "First Escape closes targetMenu while keeping ProfStudio open")
  -- Re-open dropdown and pick [Worn] Bracers (Row 2) -> calls CraftEnchant(slot 9)
  FakeGame.click(c, w.targetBtn)
  FakeGame.click(c, w.targetMenuRows[2])
  check(w.selectedTarget and w.selectedTarget.source == "equipped" and w.selectedTarget.slot == 9 and w.selectedTarget.itemID == 19374,
    "Explicitly selected worn Bracers of Arcane Accuracy in slot 9")
  check(w.targetTag:GetText() == "[Worn]", "targetBtn shows [Worn] tag once selected")
  c.enchantCrafts = {}
  FakeGame.click(c, w.craftOneBtn)
  check(#c.enchantCrafts == 1, "CraftEnchant called once after selecting worn target")
  check(c.enchantCrafts[1].recipeID == 20011 and c.enchantCrafts[1].count == 1, "CraftEnchant recipeID=20011 count=1")
  check(c.enchantCrafts[1].itemLocation and c.enchantCrafts[1].itemLocation.equipmentSlotIndex == 9,
    "CraftEnchant passed ItemLocation for equipment slot 9")

  -- Overwrite confirmation: already-enchanted target asks before replacing!
  local origGetInvLink = c.env.GetInventoryItemLink
  c.env.GetInventoryItemLink = function(unit, slot)
    if slot == 9 then return "|cffa335ee|Hitem:19374:1886:0:0:0:0:0:0|h[Bracers of Arcane Accuracy]|h|r" end
    return origGetInvLink(unit, slot)
  end
  c.enchantCrafts = {}
  FakeGame.click(c, w.craftOneBtn)
  local cp = c.ns.ff and c.ns.ff.ui and c.ns.ff.ui.confirmPopup
  check(#c.enchantCrafts == 0, "Already-enchanted item does NOT overwrite without confirmation")
  check(cp and cp:IsShown(), "Overwrite confirmation popup shown for already-enchanted target")
  local cpText = cp and cp.text and cp.text:GetText() or ""
  check(cpText:find("Replace", 1, true) ~= nil and cpText:find("Bracers of Arcane Accuracy", 1, true) ~= nil,
    "Overwrite prompt names item and asks to replace: " .. tostring(cpText))
  FakeGame.click(c, cp.cancel)
  check(not cp:IsShown() and #c.enchantCrafts == 0, "Cancel on overwrite popup leaves item untouched")
  FakeGame.click(c, w.craftOneBtn)
  check(cp:IsShown(), "Overwrite popup re-opens on second attempt")
  FakeGame.click(c, cp.ok)
  check(not cp:IsShown() and #c.enchantCrafts == 1 and c.enchantCrafts[1].itemLocation.equipmentSlotIndex == 9,
    "Confirm on overwrite popup proceeds with CraftEnchant(slot 9)")
  c.env.GetInventoryItemLink = origGetInvLink

  -- Re-open dropdown and pick Vellum (Row 4) -> no overwrite prompt
  FakeGame.click(c, w.targetBtn)
  FakeGame.click(c, w.targetMenuRows[4])
  check(not w.targetMenu:IsShown(), "Picking target closes menu")
  check(w.selectedTarget and w.selectedTarget.source == "bag" and w.selectedTarget.bag == 0 and w.selectedTarget.bagSlot == 5 and w.selectedTarget.itemID == 38682,
    "Selected bag Enchanting Vellum (bag 0 slot 5)")
  c.enchantCrafts = {}
  FakeGame.click(c, w.craftOneBtn)
  check(#c.enchantCrafts == 1 and c.enchantCrafts[1].itemLocation.bagID == 0 and c.enchantCrafts[1].itemLocation.slotIndex == 5,
    "CraftEnchant passes bagID=0 slotIndex=5 for Vellum")

  -- Hover tooltip on targetBtn shows bag item (or inventory item when worn)
  w.targetBtn:GetScript("OnEnter")(w.targetBtn)
  check(c.tooltip._bagSlot == "0:5", "targetBtn hover tooltip calls SetBagItem for bag target")

  -- 1b. Weapon enchant: matches MH Sword (16), skips Shield (17)!
  pickRecipeByName(c, w, "Enchant Weapon - Spell Power")
  check(w.selectedTarget == nil, "Weapon enchant defaults to None (Cursor / Trade)")
  check(w.eligibleTargets[1] and w.eligibleTargets[1].slot == 16 and w.eligibleTargets[1].itemID == 19352,
    "Weapon enchant lists MH Sword (16) first, ignoring Shield (17)")
  for _, t in ipairs(w.eligibleTargets) do
    check(t.itemID ~= 19349, "Weapon enchant must NOT include Shield")
  end
  PS.selectTarget("enchanting", w.eligibleTargets[1])
  w.targetBtn:GetScript("OnEnter")(w.targetBtn)
  check(c.tooltip._invSlot == 16, "targetBtn hover tooltip calls SetInventoryItem for worn target")

  -- 1c. 2H Weapon enchant: MH is 1H sword so skipped; lists bag 2H staff (Rod of the Ogre Magi) before Vellum!
  pickRecipeByName(c, w, "Enchant 2H Weapon - Major Intellect")
  check(w.selectedTarget == nil, "2H Weapon enchant defaults to None (Cursor / Trade)")
  check(w.eligibleTargets[1] and w.eligibleTargets[1].source == "bag" and w.eligibleTargets[1].itemID == 18534,
    "2H Weapon enchant rejects 1H sword and lists bag 2H Staff (18534) first")
  -- Equip 2H Staff and fire PLAYER_EQUIPMENT_CHANGED -> updates eligible list to worn slot 16!
  equipped[16] = { 18534 }
  c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
  check(w.eligibleTargets[1] and w.eligibleTargets[1].source == "equipped" and w.eligibleTargets[1].slot == 16 and w.eligibleTargets[1].itemID == 18534,
    "PLAYER_EQUIPMENT_CHANGED updates eligible list to worn 2H Staff in slot 16")
  -- Restore MH 1H sword
  equipped[16] = { 19352 }
  c.fire("PLAYER_EQUIPMENT_CHANGED", 16)

  -- 1d. Remaining enchant slots: Shield (17), Boots (8), Chest (5), Cloak (15), Gloves (10)
  local slotCases = {
    { name = "Enchant Shield - Greater Stamina", slot = 17, id = 19349 },
    { name = "Enchant Boots - Minor Speed",      slot = 8,  id = 19131 },
    { name = "Enchant Chest - Greater Stats",    slot = 5,  id = 14152 },
    { name = "Enchant Cloak - Superior Defense", slot = 15, id = 19378 },
    { name = "Enchant Gloves - Fire Power",      slot = 10, id = 19407 },
  }
  for _, sc in ipairs(slotCases) do
    pickRecipeByName(c, w, sc.name)
    check(w.selectedTarget == nil and w.eligibleTargets[1] and w.eligibleTargets[1].source == "equipped" and w.eligibleTargets[1].slot == sc.slot and w.eligibleTargets[1].itemID == sc.id,
      sc.name .. " defaults to None and lists worn slot " .. tostring(sc.slot) .. " first")
    PS.selectTarget("enchanting", w.eligibleTargets[1])
    c.enchantCrafts = {}
    FakeGame.click(c, w.craftOneBtn)
    check(#c.enchantCrafts == 1 and c.enchantCrafts[1].itemLocation.equipmentSlotIndex == sc.slot,
      sc.name .. " called CraftEnchant on slot " .. tostring(sc.slot))
  end

  -- 1e. Non-upgrade recipe (Enchanted Leather): hides targetRow and restores batch crafting
  pickRecipeByName(c, w, "Enchanted Leather")
  check(not w.targetRow:IsShown(), "Ordinary Enchanted Leather hides targetRow")
  check(w.qtyRow:IsShown() and w.craftAllBtn:IsShown(), "Enchanted Leather shows qtyRow & craftAllBtn")

  -- 1f. Brilliant Wizard Oil (Enchanting apply-mode consumable, WITH compactFooterAction Disenchant!)
  pickRecipeByName(c, w, "Brilliant Wizard Oil")
  check(w.targetRow:IsShown() and w.qtyRow:IsShown(), "Brilliant Wizard Oil shows BOTH targetRow and qtyRow")
  check(w.selectedTarget and w.selectedTarget.slot == 16 and w.selectedTarget.itemID == 19352,
    "Wizard Oil selects MH weapon (16), ignoring Shield (17)")
  -- Verify Fishing Pole exclusion for Wizard Oil
  equipped[16] = { 19970 } -- Arcanite Fishing Pole
  c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
  for _, t in ipairs(w.eligibleTargets) do
    check(t.itemID ~= 19970, "Wizard Oil must NOT target Fishing Pole")
  end
  equipped[16] = { 19352 }
  c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
  check(w.targetApplyBtn:IsShown() and w.targetApplyBtn.labelText:GetText() == "Apply (0)",
    "Wizard Oil Apply button reads Apply (0) when 0 in bags")
  local ovEnch = c.ns.btnSkin.getSecureOverlay(w.targetApplyBtn)
  check(ovEnch and ovEnch:GetParent() == c.env.UIParent and not ovEnch:IsShown(),
    "Apply overlay is UIParent-parented and hidden when bagCount == 0")

  -- Add 2 Brilliant Wizard Oils to bags -> BAG_UPDATE_DELAYED lights up Apply (2) + arms macrotext!
  bags[0][#bags[0] + 1] = { id = 20749, count = 2 }
  c.fire("BAG_UPDATE_DELAYED")
  run(0.2)
  check(w.targetApplyBtn.labelText:GetText() == "Apply (2)", "BAG_UPDATE_DELAYED updates label to Apply (2)")
  check(ovEnch:IsShown() and ovEnch:GetFrameStrata() == "MEDIUM", "Apply overlay shown on MEDIUM strata")
  check(ovEnch:GetAttribute("type") == "macro" and ovEnch:GetAttribute("macrotext") == "/use item:20749\n/use 16",
    "Apply overlay macrotext is '/use item:20749\\n/use 16', got " .. tostring(ovEnch:GetAttribute("macrotext")))

  -- Geometry zero-overlap check on Enchanting apply-mode (reagentBox -> progressTrack -> targetRow -> docked qtyRow + hero buttons)
  do
    local _, regY = select(4, w.reagentBox:GetPoint(1))
    local regBot = regY - w.reagentBox:GetHeight()
    local _, progY = select(4, w.progressTrack:GetPoint(1))
    local progBot = progY - w.progressTrack:GetHeight()
    local _, ctrlY = select(4, w.ctrlBox:GetPoint(1))
    local ctrlBot = ctrlY - w.ctrlBox:GetHeight()
    local _, qtyRelY = select(4, w.qtyRow:GetPoint(1))
    local tgtBot = ctrlY - w.targetRow:GetHeight()
    local qtyTop = ctrlY + qtyRelY
    local btnTop = ctrlBot + w.craftOneBtn:GetHeight()
    local ql, _, qw = FakeGame.rect(c, w.qtyRow)
    local bl = FakeGame.rect(c, w.craftOneBtn)
    check(regBot >= progY + 6, "apply mode: reagentBox >= 6px above progressTrack (" .. regBot .. " vs " .. progY .. ")")
    check(progBot >= ctrlY + 6, "apply mode: progressTrack >= 6px above ctrlBox (" .. progBot .. " vs " .. ctrlY .. ")")
    check(tgtBot >= qtyTop + 4, "apply mode: targetRow >= 4px above qtyRow (" .. tgtBot .. " vs " .. qtyTop .. ")")
    check(tgtBot >= btnTop + 4, "apply mode: targetRow >= 4px above hero buttons (" .. tgtBot .. " vs " .. btnTop .. ")")
    check(ql + qw + 6 <= bl, "apply mode: docked qtyRow sits cleanly left of hero buttons (" .. (ql + qw) .. " vs " .. bl .. ")")
  end

  -- Combat lockdown hides overlay & clears macro, restores after combat!
  FakeGame.enterCombat(c)
  check(not ovEnch:IsShown() and ovEnch:GetAttribute("macrotext") == "", "Combat hides Apply overlay and clears macrotext")
  FakeGame.leaveCombat(c)
  check(ovEnch:IsShown() and ovEnch:GetAttribute("macrotext") == "/use item:20749\n/use 16",
    "Leaving combat restores Apply overlay and macrotext")

  c.closeTradeSkill()
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.forbidden == 0 and #c.env.UISpecialFrames == 0,
    "Modern Enchanting: zero taint, zero blocked/forbidden, zero UISpecialFrames")
end

-- =========================================== 2. Modern recipeType=2 in Non-Enchanting Profession (Tailoring) ===========================================
do
  local c = makeClient({
    modernTradeSkill = true,
    equipped = { [15] = { 19378 }, [7] = { 19165 } },
    bags = { [0] = { { id = 14047, count = 20 }, { id = 24274, count = 1 } } },
  })
  local PS = c.ns.profStudio
  c.openTradeSkill({
    prof = "Tailoring",
    skill = 300,
    max = 300,
    list = {
      { id = 55777, name = "Lightweave Cloak Embroidery", recipeType = 2, altVerb = "Embroider", skillType = "optimal",
        reagents = { { id = 14047, count = 4 } } },
      { id = 31373, name = "Runic Spellthread", item = 24274, recipeType = 1, skillType = "medium",
        reagents = { { id = 14047, count = 4 } } },
    },
  })
  run(0.2)
  local w = PS.getWindow("tailoring")
  pickRecipeByName(c, w, "Lightweave Cloak Embroidery")
  check(w.targetRow:IsShown() and not w.qtyRow:IsShown(), "Modern recipeType=2 in Tailoring gets target picker and hides qtyRow")
  check(w.craftOneBtn.labelText:GetText() == "Embroider", "Uses alternateVerb 'Embroider' on primary button")
  check(w.selectedTarget == nil and w.eligibleTargets[1] and w.eligibleTargets[1].slot == 15 and w.eligibleTargets[1].itemID == 19378,
    "Tailoring recipeType=2 defaults to None (Cursor/Trade) and lists worn Cloak (slot 15)")
  PS.selectTarget("tailoring", w.eligibleTargets[1])
  c.enchantCrafts = {}
  FakeGame.click(c, w.craftOneBtn)
  check(#c.enchantCrafts == 1 and c.enchantCrafts[1].recipeID == 55777 and c.enchantCrafts[1].itemLocation.equipmentSlotIndex == 15,
    "Tailoring recipeType=2 calls C_TradeSkillUI.CraftEnchant with Cloak slot 15")

  -- Tailoring Runic Spellthread (apply mode -> Legs slot 7)
  pickRecipeByName(c, w, "Runic Spellthread")
  check(w.targetRow:IsShown() and w.qtyRow:IsShown(), "Runic Spellthread shows targetRow + qtyRow")
  check(w.selectedTarget and w.selectedTarget.slot == 7 and w.selectedTarget.itemID == 19165, "Spellthread selects worn Legs (7)")
  local ovT = c.ns.btnSkin.getSecureOverlay(w.targetApplyBtn)
  check(ovT and ovT:IsShown() and ovT:GetAttribute("macrotext") == "/use item:24274\n/use 7",
    "Spellthread Apply overlay armed with /use item:24274 + /use 7")
  c.closeTradeSkill()
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.env.UISpecialFrames == 0, "Tailoring upgrade clean")
end

-- =========================================== 3. Personal-Loot Upgrades Across BS / LW / Eng / Poisons ===========================================
do
  -- 3a. Blacksmithing: Sharpening Stone (bladed only), Weightstone (blunt only), Shield Spike (shield only), Mithril Spurs (feet), Counterweight (2H)
  local equipped = {
    [8]  = { 19387 }, -- Chromatic Boots (Feet)
    [16] = { 19352 }, -- Chromatically Tempered Sword (1H Sword - bladed)
    [17] = { 19349 }, -- Elementium Reinforced Bulwark (Shield)
  }
  local bags = {
    [0] = {
      { id = 12365, count = 20 },
      { id = 12359, count = 20 },
      { id = 12404, count = 3 }, -- Dense Sharpening Stone
      { id = 12643, count = 2 }, -- Dense Weightstone
      { id = 12645, count = 1 }, -- Thorium Shield Spike
      { id = 7969,  count = 1 }, -- Mithril Spurs
      { id = 6043,  count = 1 }, -- Iron Counterweight
      { id = 19323, count = 1 }, -- The Unstoppable Force (Bag 2H Mace - blunt)
    },
  }
  local c = makeClient({ equipped = equipped, bags = bags })
  local PS = c.ns.profStudio
  c.openTradeSkill({
    prof = "Blacksmithing",
    skill = 300,
    max = 300,
    list = {
      { id = 16641, name = "Dense Sharpening Stone", item = 12404, skillType = "trivial", reagents = { { id = 12365, count = 1 } } },
      { id = 16640, name = "Dense Weightstone",      item = 12643, skillType = "trivial", reagents = { { id = 12365, count = 1 } } },
      { id = 16651, name = "Thorium Shield Spike",   item = 12645, skillType = "medium",  reagents = { { id = 12359, count = 4 } } },
      { id = 9987,  name = "Mithril Spurs",          item = 7969,  skillType = "easy",    reagents = { { id = 12359, count = 2 } } },
      { id = 7222,  name = "Iron Counterweight",     item = 6043,  skillType = "easy",    reagents = { { id = 12359, count = 2 } } },
    },
  })
  run(0.2)
  local w = PS.getWindow("blacksmithing")
  local ovBS = c.ns.btnSkin.getSecureOverlay(w.targetApplyBtn)

  -- Dense Sharpening Stone -> Sword (16), NOT Shield (17), NOT Bag 2H Mace (19323)
  pickRecipeByName(c, w, "Dense Sharpening Stone")
  check(w.selectedTarget and w.selectedTarget.slot == 16 and w.selectedTarget.itemID == 19352, "Sharpening Stone selects bladed MH Sword (16)")
  for _, t in ipairs(w.eligibleTargets) do
    check(t.itemID ~= 19323 and t.itemID ~= 19349, "Sharpening Stone excludes blunt mace & shield")
  end
  check(ovBS and ovBS:IsShown() and ovBS:GetAttribute("macrotext") == "/use item:12404\n/use 16", "Sharpening Stone macrotext matches /use item:12404 + /use 16")

  -- Dense Weightstone -> rejects Sword (16), selects Bag 2H Mace (bag 0 slot 8)!
  pickRecipeByName(c, w, "Dense Weightstone")
  check(w.selectedTarget and w.selectedTarget.source == "bag" and w.selectedTarget.itemID == 19323, "Weightstone excludes bladed sword and selects blunt Mace")
  check(ovBS:IsShown() and ovBS:GetAttribute("macrotext") == "/use item:12643\n/use 0 8",
    "Weightstone bag target macrotext is '/use item:12643\\n/use 0 8', got " .. tostring(ovBS:GetAttribute("macrotext")))

  -- Thorium Shield Spike -> Shield (17) ONLY (verify offhand orb is rejected!)
  pickRecipeByName(c, w, "Thorium Shield Spike")
  check(w.selectedTarget and w.selectedTarget.slot == 17 and w.selectedTarget.itemID == 19349, "Shield Spike selects Shield (17)")
  check(ovBS:GetAttribute("macrotext") == "/use item:12645\n/use 17", "Shield Spike macrotext matches /use 17")
  equipped[17] = { 19315 } -- Therazane's Touch (Held in Off-hand, NOT a shield)
  c.fire("PLAYER_EQUIPMENT_CHANGED", 17)
  check(#w.eligibleTargets == 0 and w.selectedTarget == nil, "Shield Spike rejects non-shield off-hand orb")
  equipped[17] = { 19349 }
  c.fire("PLAYER_EQUIPMENT_CHANGED", 17)

  -- Mithril Spurs -> Boots (8)
  pickRecipeByName(c, w, "Mithril Spurs")
  check(w.selectedTarget and w.selectedTarget.slot == 8 and w.selectedTarget.itemID == 19387, "Mithril Spurs selects Boots (8)")
  check(ovBS:GetAttribute("macrotext") == "/use item:7969\n/use 8", "Mithril Spurs macrotext matches /use 8")

  -- Iron Counterweight -> 2H Weapon only (rejects 1H sword, finds bag 2H mace)
  pickRecipeByName(c, w, "Iron Counterweight")
  check(w.selectedTarget and w.selectedTarget.source == "bag" and w.selectedTarget.itemID == 19323, "Counterweight targets 2H weapon only")
  c.closeTradeSkill()
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0, "Blacksmithing upgrades clean")
end

do
  -- 3b. Leatherworking (Rugged Armor Kit -> Chest/Legs/Feet/Hands), Engineering (Sniper Scope -> Crossbow NOT Wand), Poisons (Instant Poison -> melee)
  local equipped = {
    [5]  = { 14152 }, -- Chest
    [7]  = { 19165 }, -- Legs
    [8]  = { 19131 }, -- Feet
    [10] = { 19407 }, -- Hands
    [16] = { 19352 }, -- MH Sword
    [17] = { 18805 }, -- OH Dagger
    [18] = { 19130 }, -- Cold Snap (WAND - must be rejected by Sniper Scope!)
  }
  local bags = {
    [0] = {
      { id = 8170,  count = 20 },
      { id = 12359, count = 20 },
      { id = 8924,  count = 20 },
      { id = 15564, count = 2 }, -- Rugged Armor Kit
      { id = 10548, count = 1 }, -- Sniper Scope
      { id = 8928,  count = 5 }, -- Instant Poison VI
    },
  }
  local c = makeClient({ class = "ROGUE", equipped = equipped, bags = bags })
  local PS = c.ns.profStudio

  -- Leatherworking Rugged Armor Kit
  c.openTradeSkill({
    prof = "Leatherworking", skill = 300, max = 300,
    list = {
      { id = 19058, name = "Rugged Armor Kit", item = 15564, skillType = "trivial", reagents = { { id = 8170, count = 5 } } },
    },
  })
  run(0.2)
  local lw = PS.getWindow("leatherworking")
  check(lw.targetRow:IsShown() and #lw.eligibleTargets == 4, "Rugged Armor Kit finds Chest, Legs, Feet, Hands (4 slots)")
  check(lw.selectedTarget.slot == 5, "Rugged Armor Kit auto-selects Chest (5)")
  local ovLW = c.ns.btnSkin.getSecureOverlay(lw.targetApplyBtn)
  check(ovLW and ovLW:IsShown() and ovLW:GetAttribute("macrotext") == "/use item:15564\n/use 5", "Armor Kit macrotext /use item:15564 + /use 5")
  c.closeTradeSkill()

  -- Engineering Sniper Scope: rejects Wand (19130), accepts Crossbow (19361)!
  c.openTradeSkill({
    prof = "Engineering", skill = 300, max = 300,
    list = {
      { id = 12620, name = "Sniper Scope", item = 10548, skillType = "medium", reagents = { { id = 12359, count = 2 } } },
    },
  })
  run(0.2)
  local ew = PS.getWindow("engineering")
  check(ew.targetRow:IsShown() and #ew.eligibleTargets == 0 and ew.selectedTarget == nil, "Sniper Scope rejects Wand (subclass 19)")
  equipped[18] = { 19361 } -- Ashjre'thul, Crossbow of Smiting (subclass 18)
  c.fire("PLAYER_EQUIPMENT_CHANGED", 18)
  check(ew.selectedTarget and ew.selectedTarget.slot == 18 and ew.selectedTarget.itemID == 19361, "Sniper Scope selects Crossbow in slot 18")
  local ovEng = c.ns.btnSkin.getSecureOverlay(ew.targetApplyBtn)
  check(ovEng and ovEng:IsShown() and ovEng:GetAttribute("macrotext") == "/use item:10548\n/use 18", "Sniper Scope macrotext /use item:10548 + /use 18")
  c.closeTradeSkill()

  -- Poisons: Instant Poison VI -> MH Sword (16) and OH Dagger (17)
  c.openTradeSkill({
    prof = "Poisons", skill = 300, max = 300,
    list = {
      { id = 11340, name = "Instant Poison VI", item = 8928, skillType = "trivial", reagents = { { id = 8924, count = 4 } } },
    },
  })
  run(0.2)
  local pw = PS.getWindow("poisons")
  check(pw.targetRow:IsShown() and #pw.eligibleTargets == 2, "Instant Poison VI finds MH (16) & OH (17) melee weapons")
  check(pw.selectedTarget.slot == 16, "Auto-selects MH (16)")
  local ovPoi = c.ns.btnSkin.getSecureOverlay(pw.targetApplyBtn)
  check(ovPoi and ovPoi:IsShown() and ovPoi:GetAttribute("macrotext") == "/use item:8928\n/use 16", "Poison macrotext /use item:8928 + /use 16")
  -- Switch to OH Dagger (slot 17)
  PS.selectTarget("poisons", pw.eligibleTargets[2])
  check(ovPoi:GetAttribute("macrotext") == "/use item:8928\n/use 17", "Switching to OH updates Poison macrotext to /use 17")
  c.closeTradeSkill()
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.env.UISpecialFrames == 0, "LW/Eng/Poisons upgrades clean")
end

-- =========================================== 4. Classic DoCraft Enchanting + Instant Apply Overlay ===========================================
do
  local c = makeClient({
    equipped = { [16] = { 19352 } },
    bags = { [0] = { { id = 14344, count = 4 }, { id = 16203, count = 4 } } },
  })
  local PS = c.ns.profStudio
  local doCraftCalls = {}
  c.env.DoCraft = function(idx)
    doCraftCalls[#doCraftCalls + 1] = idx
    c.spellTargeting = true
    c.spellCanTargetItem = true
    c.fire("CURRENT_SPELL_CAST_CHANGED")
  end
  c.openCraft({
    prof = "Enchanting", skill = 300, max = 300,
    list = {
      { id = 22749, name = "Enchant Weapon - Spell Power", skillType = "optimal",
        reagents = { { id = 14344, count = 2 }, { id = 16203, count = 4 } } },
    },
  })
  run(0.2)
  local w = PS.getWindow("enchanting")
  check(w.targetRow:IsShown() and w.selectedTarget == nil and w.eligibleTargets[1] and w.eligibleTargets[1].slot == 16,
    "Classic Craft Enchanting defaults to None (Cursor/Trade) and lists worn weapon")
  PS.selectTarget("enchanting", w.eligibleTargets[1])
  check(not w.targetApplyBtn:IsShown(), "Classic enchant Apply button hidden before casting")
  FakeGame.click(c, w.craftOneBtn)
  check(#doCraftCalls == 1 and doCraftCalls[1] == 1, "Classic Enchant button still calls DoCraft(1)")
  check(w.targetApplyBtn:IsShown() and w.targetApplyBtn.labelText:GetText() == "Apply",
    "When SpellIsTargeting() activates, instant Apply button lights up")
  local ovClassic = c.ns.btnSkin.getSecureOverlay(w.targetApplyBtn)
  check(ovClassic and ovClassic:IsShown() and ovClassic:GetParent() == c.env.UIParent and ovClassic:GetAttribute("macrotext") == "/use 16",
    "Classic enchant Apply overlay armed with '/use 16' on UIParent")
  c.spellTargeting, c.spellCanTargetItem = false, false
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  check(not w.targetApplyBtn:IsShown() and not ovClassic:IsShown(), "Apply button hides cleanly once targeting ends")
  c.closeCraft()
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0, "Classic DoCraft enchant clean")
end

-- =========================================== 5. CharPanel Targeting-Mode Drag Safety & Nil/Secret Guard ===========================================
do
  local c = makeClient({
    equipped = { [16] = { 19352 }, [5] = { 14152 } },
  })
  local C = c.ns.char
  c.slash("char")
  run(0.2)
  check(c.env.FantasyForceCharPanel:IsVisible(), "CharPanel opens cleanly")

  -- SpellCanTargetItem returns nil -> spellTargetingItem() returns true safely
  c.spellTargeting = true
  local origCan = c.env.SpellCanTargetItem
  c.env.SpellCanTargetItem = function() return nil end
  check(C.spellTargetingItem() == true, "CharPanel spellTargetingItem() returns true when SpellCanTargetItem returns nil")

  -- SpellCanTargetItem returns secret -> spellTargetingItem() returns true safely when SpellIsTargeting is non-secret true
  c.env.SpellCanTargetItem = function() return "SECRET_CAN" end
  c.env.issecretvalue = function(v) return v == "SECRET_CAN" end
  check(C.spellTargetingItem() == true, "CharPanel spellTargetingItem() returns true when SpellCanTargetItem is secret")
  c.env.issecretvalue = nil
  c.env.SpellCanTargetItem = origCan

  -- Activate targeting -> drag unregistered on FantasyForceCharUse16, strata MEDIUM, level > frame & slot
  c.spellTargeting, c.spellCanTargetItem = true, true
  c.fire("CURRENT_SPELL_CAST_CHANGED")
  local o16 = c.env.FantasyForceCharUse16
  check(o16 and o16:IsShown(), "FantasyForceCharUse16 shown while targeting")
  check(o16._drag == false, "CharPanel secure overlay unregisters drag while targeting so 1px jitter cannot swallow enchant click")
  check(o16:GetFrameStrata() == "MEDIUM" and o16:GetFrameLevel() >= C.useOverlayLevel(),
    "CharPanel secure overlay on MEDIUM strata above CharPanel frame level")
  check(o16:GetAttribute("*type1") == "macro" and o16:GetAttribute("*macrotext1") == "/use 16",
    "CharPanel secure overlay armed with /use 16")

  -- Left-click applies /use 16 and restores drag afterward!
  FakeGame.click(c, o16, "LeftButton")
  run(0.2)
  check(#c.appliedItemTargets == 1 and c.appliedItemTargets[1] == 16, "CharPanel left-click applied enchant to slot 16")
  check(o16._drag == true, "CharPanel secure overlay restores LeftButton drag after targeting ends")
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.forbidden == 0, "CharPanel targeting clean")
end

-- =========================================== 6. WoW 12.0 issecretvalue Safety ===========================================
do
  local c = makeClient({
    modernTradeSkill = true,
    equipped = { [16] = { 19352 } },
    bags = { [0] = { { id = 14344, count = 4 } } },
  })
  local PS = c.ns.profStudio
  c.env.issecretvalue = function() return true end
  local spec = PS.targetSpec({ api = "modern", name = "Enchant Weapon - Spell Power", recipeType = 2 }, "enchanting")
  check(spec == nil, "Secret recipe name returns nil safely without error")
  local targets = PS.eligibleTargets({ api = "modern", name = "Enchant Weapon - Spell Power", targetSpec = { mode = "enchant", slots = { 16 } } }, "enchanting")
  check(type(targets) == "table" and #targets == 0, "Secret inventory/bag API returns empty targets safely without error")
  c.env.issecretvalue = nil
  check(#c.errors == 0, "Zero Lua errors under issecretvalue")
end

-- =========================================== 7. Forever Off-Hand & Necklace Enchants Strict Filtering ===========================================
do
  local eq = {
    [1]  = { 19105 }, -- Frost Runed Headdress (Head)
    [2]  = { 18814 }, -- Choker of the Fire Lord (Neck)
    [5]  = { 14152 }, -- Robe of the Archmage (Chest)
    [7]  = { 19165 }, -- Flarecore Leggings (Legs)
    [8]  = { 19131 }, -- Snowblind Shoes (Feet)
    [9]  = { 19374 }, -- Bracers of Arcane Accuracy (Wrist)
    [11] = { 19432 }, -- Circle of Applied Force (Finger)
    [16] = { 19352 }, -- Chromatically Tempered Sword (1H Sword)
    [17] = { 19349 }, -- Elementium Reinforced Bulwark (Shield — NOT a held-in-off-hand!)
  }
  local bg = {
    [0] = {
      { id = 19315, count = 1 }, -- Therazane's Touch (INVTYPE_HOLDABLE)
      { id = 19377, count = 1 }, -- Prestor's Talisman of Connivery (INVTYPE_NECK)
      { id = 18805, count = 1 }, -- Core Hound Tooth (1H Dagger — NOT a held-in-off-hand!)
    },
  }
  local c = makeClient({
    modernTradeSkill = true,
    equipped = eq,
    bags = bg,
  })
  local PS = c.ns.profStudio

  -- Enchant Off-Hand - Wisdom: must NOT list Head/Neck/Chest/Shield/Dagger; ONLY Therazane's Touch (INVTYPE_HOLDABLE)
  local ohSpec = PS.targetSpec({ api = "modern", name = "Enchant Off-Hand - Wisdom", header = "Off-Hand Enchants", recipeType = 2 }, "enchanting")
  check(ohSpec and ohSpec.mode == "enchant" and ohSpec.label == "Off-Hand" and not ohSpec.anySlot,
    "Enchant Off-Hand - Wisdom resolves strictly to Off-Hand slot rule")
  local ohTargets = PS.eligibleTargets({ api = "modern", name = "Enchant Off-Hand - Wisdom", header = "Off-Hand Enchants", recipeType = 2 }, "enchanting")
  check(#ohTargets == 1 and ohTargets[1].itemID == 19315 and ohTargets[1].source == "bag",
    "Enchant Off-Hand - Wisdom filters out Head, Neck, Chest, Shield, and Dagger — only matching Off-Hand remains")

  -- Wearing an Off-Hand puts it first as [Worn]
  eq[17] = { 19315 }
  bg[0] = { { id = 19377, count = 1 }, { id = 19349, count = 1 } }
  local ohWorn = PS.eligibleTargets({ api = "modern", name = "Enchant Off-Hand - Wisdom", recipeType = 2 }, "enchanting")
  check(#ohWorn == 1 and ohWorn[1].itemID == 19315 and ohWorn[1].source == "equipped" and ohWorn[1].slot == 17,
    "Enchant Off-Hand - Wisdom shows only worn Off-Hand when equipped")

  -- Enchant Necklace - Spell Power: must show ONLY worn Neck + bag Neck, never Head/Chest/Off-Hand
  local neckSpec = PS.targetSpec({ api = "modern", name = "Enchant Necklace - Spell Power", header = "Amulet Enchants", recipeType = 2 }, "enchanting")
  check(neckSpec and neckSpec.mode == "enchant" and neckSpec.label == "Neck" and not neckSpec.anySlot,
    "Enchant Necklace - Spell Power resolves strictly to Neck slot rule")
  local neckTargets = PS.eligibleTargets({ api = "modern", name = "Enchant Necklace - Spell Power", header = "Amulet Enchants", recipeType = 2 }, "enchanting")
  check(#neckTargets == 2 and neckTargets[1].itemID == 18814 and neckTargets[1].source == "equipped" and neckTargets[2].itemID == 19377 and neckTargets[2].source == "bag",
    "Enchant Necklace - Spell Power filters strictly to worn Neck first then bag Neck")

  -- Header fallback when enchant name omits slot keyword
  local hdrSpec = PS.targetSpec({ api = "modern", name = "Arcane Wisdom", header = "Off-Hand Enchants", recipeType = 2 }, "enchanting")
  check(hdrSpec and hdrSpec.label == "Off-Hand" and not hdrSpec.anySlot,
    "Header fallback maps Off-Hand Enchants category to Off-Hand slot rule")

  -- Non-collision: 'ring' inside 'Piercing' must NOT route Enchant Weapon to Finger
  local pierceSpec = PS.targetSpec({ api = "modern", name = "Enchant Weapon - Piercing Strike", recipeType = 2 }, "enchanting")
  check(pierceSpec and pierceSpec.label == "Weapon",
    "Word-boundary ring check prevents 'Piercing' from misrouting Weapon enchant to Finger")
  check(#c.errors == 0, "Zero Lua errors in Off-Hand & Necklace enchant target filtering")
end
