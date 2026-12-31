-- FantasyForce Primary Profession Themes (ProfThemes.lua):
-- Registers all 7 Primary Professions onto ns.profStudio with bespoke hand-painted media prefixes,
-- high-contrast Classic Warcraft palettes (>= 7:1 text legibility), live Mats-in-Bags bars,
-- custom filter category pills, optional secure actions, and distinct 0-idle-CPU animation profiles.
-- wallX: how far in from the frame's left the painted wall starts, on its *Bg.tga (the profession tabs hang there).
-- Plain Lua 5.1.

local _, ns = ...
if type(ns) ~= "table" or type(ns.profStudio) ~= "table" then return end
local PS = ns.profStudio

local PT = {}
ns.profThemes = PT

local THEMES = {
  -- 1. Alchemy: Alchemist's Apothecary (emerald-gold / apothecarial parchment)
  {
    key = "alchemy",
    title = "Alchemist's Apothecary",
    subtitle = "Potions, Elixirs & Flasks",
    accentRgb = { 0.275, 0.788, 0.471 },
    signBaseY = -13,
    wallX = 0,
    spell = "Alchemy",
    verb = "Brew",
    pastVerb = "Brewed",
    sessionUnit = "elixirs",
    icon = "Interface\\Icons\\Trade_Alchemy",
    mediaPrefix = "Interface\\AddOns\\FantasyForce\\Media\\Alch",
    animStyle = "alchemy",
    matchNames = { "alchemy" },
    categoryPill = {
      id = "cat",
      label = "Elixirs & Flasks",
      short = "Elixirs",
      match = { "flask", "elixir", "potion", "oil", "transmute" },
    },
    workbench = {
      mode = "purpose",
      tabs = {
        { id = "all",       label = "All",        w = 36, tip = "All Alchemy recipes." },
        { id = "flasks",    label = "Flasks",     w = 54, headers = { "flask" }, match = { "flask" }, tip = "Raid flasks." },
        { id = "elixirs",   label = "Elixirs",    w = 54, headers = { "elixir" }, match = { "elixir" }, tip = "Stat and combat elixirs." },
        { id = "potions",   label = "Potions",    w = 60, headers = { "potion", "protection" }, match = { "potion" }, tip = "Healing, mana, and protection potions." },
        { id = "transmute", label = "Transmutes", w = 80, headers = { "transmut" }, match = { "transmute" }, tip = "Elemental and Arcanite transmutes." },
        { id = "misc",      label = "Misc",       w = 46, catchAll = true, tip = "Oils, stones, and other Alchemy crafts." },
      },
      cooldown = {
        id = "transmute",
        label = "Xmute",
        tab = "transmute",
        match = { "transmute" },
        kind = "recipe",
      },
    },
    matsBar = {
      { id = 13468, name = "Black Lotus",          short = "Lotus",      icon = "Interface\\Icons\\INV_Misc_Herb_BlackLotus" },
      { id = 13463, name = "Dreamfoil",            short = "Dreamfoil",  icon = "Interface\\Icons\\INV_Misc_Herb_Dreamfoil" },
      { id = 13465, name = "Mountain Silversage",  short = "Silversage", icon = "Interface\\Icons\\INV_Misc_Herb_MountainSilverSage" },
      { id = 13466, name = "Plaguebloom",          short = "Plagueblm",  icon = "Interface\\Icons\\INV_Misc_Herb_Plaguebloom" },
      { id = 8846,  name = "Gromsblood",           short = "Gromsblood", icon = "Interface\\Icons\\INV_Misc_Herb_16" },
    },
    palette = {
      trayFill    = { 0.064, 0.056, 0.044, 0.94 },
      trayEdge    = { 0.80, 0.72, 0.44, 0.96 },
      bannerBg    = { 0.08, 0.19, 0.12, 0.96, to = { 0.05, 0.11, 0.08, 0.96 }, across = true },
      bannerRule  = { 0.72, 0.78, 0.38, 0.92 },
      accentBar   = { 0.34, 0.88, 0.54, 1.00 },
      skillFill   = { 0.07, 0.28, 0.15, 0.96, to = { 0.14, 0.42, 0.24, 0.96 }, across = true },
      progFill    = { 0.06, 0.26, 0.14, 0.96, to = { 0.12, 0.40, 0.22, 0.96 }, across = true },
      pickFill    = { 0.10, 0.24, 0.15, 0.98, to = { 0.06, 0.14, 0.09, 0.96 }, across = true },
      secHead     = { 0.09, 0.16, 0.11, 0.96, to = { 0.05, 0.09, 0.07, 0.96 }, across = true },
      glowRgb     = { 0.36, 0.98, 0.62 },
      ringRgb     = { 0.74, 0.96, 0.54 },
      pillActive  = { fill = { 0.10, 0.28, 0.16, 0.98 }, edge = { 0.64, 0.92, 0.46, 1 }, text = { 0.96, 1.00, 0.68 } },
      matPicked   = { fill = { 0.10, 0.26, 0.16, 0.98 }, edge = { 0.72, 0.94, 0.48, 1 }, text = { 0.98, 1.00, 0.90 }, count = { 0.94, 1.00, 0.56 } },
      btnPrimary  = { fill = { 0.10, 0.29, 0.17, 0.98 }, edge = { 0.64, 0.90, 0.46, 0.98 }, text = { 0.98, 1.00, 0.66 } },
    },
  },

  -- 2. Enchanting: Enchanter's Sanctum (royal violet / arcane gold)
  {
    key = "enchanting",
    title = "Enchanter's Sanctum",
    subtitle = "Runes, Formulas & Enchants",
    accentRgb = { 0.706, 0.478, 1.000 },
    signBaseY = -28,
    wallX = 0,
    spell = "Enchanting",
    verb = "Enchant",
    pastVerb = "Enchanted",
    sessionUnit = "enchants",
    isCraft = true,
    singleCraft = true,
    icon = "Interface\\Icons\\Trade_Engraving",
    mediaPrefix = "Interface\\AddOns\\FantasyForce\\Media\\Ench",
    animStyle = "enchanting",
    matchNames = { "enchanting" },
    actionBtn = {
      label = "Disenchant",
      spell = "Disenchant",
      icon = "Interface\\Icons\\Spell_Holy_RemoveCurse",
      tip = "Cast Disenchant to break down uncommon or better gear into enchanting materials.",
    },
    categoryPill = {
      id = "cat",
      label = "Weapon & Gear",
      short = "Gear",
      match = { "weapon", "bracer", "chest", "cloak", "gloves", "boots", "shield", "2h" },
    },
    workbench = {
      mode = "slots",
      tabs = {
        { id = "all",    label = "All",    w = 38, tip = "All Enchanting formulas." },
        { id = "weapon", label = "Weapon", w = 64, match = { "enchant weapon", "enchant 2h weapon", "2h weapon", "weapon" }, tip = "1H and 2H weapon enchants." },
        { id = "bracer", label = "Bracer", w = 58, match = { "enchant bracer", "bracer", "wrist" }, tip = "Bracer enchants." },
        { id = "chest",  label = "Chest",  w = 54, match = { "enchant chest", "chest" }, tip = "Chest armor enchants." },
        { id = "cloak",  label = "Cloak",  w = 54, match = { "enchant cloak", "cloak" }, tip = "Cloak enchants." },
        { id = "gloves", label = "Gloves", w = 58, match = { "enchant gloves", "gloves" }, tip = "Glove enchants." },
        { id = "boots",  label = "Boots",  w = 54, match = { "enchant boots", "boots" }, tip = "Boot enchants." },
        { id = "shield", label = "Shield", w = 56, match = { "enchant shield", "shield" }, tip = "Shield enchants." },
        { id = "misc",   label = "Misc",   w = 48, catchAll = true, tip = "Rods, Wizard/Mana Oils, Wands, Enchanted materials, and custom formulas." },
      },
    },
    matsBar = {
      { id = 14344, name = "Large Brilliant Shard",   short = "Lg Shard",   icon = "Interface\\Icons\\INV_Enchant_ShardBrilliantLarge" },
      { id = 16203, name = "Greater Eternal Essence", short = "Gr Essence", icon = "Interface\\Icons\\INV_Enchant_EssenceEternalLarge" },
      { id = 16204, name = "Illusion Dust",           short = "Illusion",   icon = "Interface\\Icons\\INV_Enchant_DustIllusion" },
      { id = 11176, name = "Dream Dust",              short = "Dream Dust", icon = "Interface\\Icons\\INV_Enchant_DustDream" },
      { id = 11137, name = "Vision Dust",             short = "Vision",     icon = "Interface\\Icons\\INV_Enchant_DustVision" },
    },
    palette = {
      trayFill    = { 0.052, 0.044, 0.078, 0.94 },
      trayEdge    = { 0.74, 0.64, 0.90, 0.96 },
      bannerBg    = { 0.18, 0.09, 0.28, 0.96, to = { 0.09, 0.055, 0.16, 0.96 }, across = true },
      bannerRule  = { 0.78, 0.62, 0.94, 0.92 },
      accentBar   = { 0.78, 0.48, 1.00, 1.00 },
      skillFill   = { 0.26, 0.14, 0.48, 0.94, to = { 0.46, 0.26, 0.74, 0.94 }, across = true },
      progFill    = { 0.20, 0.10, 0.38, 0.96, to = { 0.38, 0.20, 0.62, 0.96 }, across = true },
      pickFill    = { 0.22, 0.11, 0.34, 0.98, to = { 0.12, 0.07, 0.20, 0.96 }, across = true },
      secHead     = { 0.15, 0.085, 0.24, 0.96, to = { 0.08, 0.05, 0.14, 0.96 }, across = true },
      glowRgb     = { 0.78, 0.52, 1.00 },
      ringRgb     = { 0.96, 0.82, 0.48 },
      pillActive  = { fill = { 0.26, 0.12, 0.40, 0.98 }, edge = { 0.92, 0.76, 0.40, 1 }, text = { 1.00, 0.94, 0.60 } },
      matPicked   = { fill = { 0.24, 0.12, 0.38, 0.98 }, edge = { 0.94, 0.78, 0.44, 1 }, text = { 1.00, 0.96, 0.92 }, count = { 1.00, 0.92, 0.54 } },
      btnPrimary  = { fill = { 0.26, 0.11, 0.40, 0.98 }, edge = { 0.92, 0.76, 0.42, 0.98 }, text = { 1.00, 0.94, 0.62 } },
      btnAction   = { fill = { 0.22, 0.10, 0.38, 0.98 }, edge = { 0.86, 0.66, 1.00, 0.98 }, text = { 0.98, 0.92, 1.00 } },
    },
  },

  -- 3. Engineering: Tinker's Workbench (riveted copper / tesla cyan-gold)
  {
    key = "engineering",
    title = "Tinker's Workbench",
    subtitle = "Devices, Explosives & Schematics",
    accentRgb = { 0.235, 0.831, 0.941 },
    signBaseY = -13,
    wallX = 0,



    spell = "Engineering",
    verb = "Tinker",
    pastVerb = "Tinkered",
    sessionUnit = "gadgets",
    icon = "Interface\\Icons\\Trade_Engineering",
    mediaPrefix = "Interface\\AddOns\\FantasyForce\\Media\\Eng",
    animStyle = "engineering",
    matchNames = { "engineering" },
    categoryPill = {
      id = "cat",
      label = "Bombs & Gadgets",
      short = "Gadgets",
      match = { "bomb", "grenade", "sapper", "dynamite", "reflector", "goggles", "trinket", "scope", "target" },
    },
    workbench = {
      mode = "purpose",
      tabs = {
        { id = "all",        label = "All",        w = 36, tip = "All Engineering schematics." },
        { id = "explosives", label = "Explosives", w = 74, headers = { "explosive", "bomb", "dynamite" }, match = { "bomb", "grenade", "sapper", "dynamite", "mine", "explosive", "mortar", "ez-thro", "seaforium" }, tip = "Sappers, grenades, dynamite, and mines." },
        { id = "gadgets",    label = "Gadgets",    w = 64, headers = { "device", "gadget", "trinket", "goggles", "scope" }, match = { "reflector", "goggles", "trinket", "scope", "target dummy", "jumper", "net-o-matic", "death ray", "shrink ray", "teleporter", "transporter", "mind control", "rocket", "parachute", "alarm-o-bot", "repair bot", "arc charger", "mechanical", "dragonling" }, tip = "Trinkets, goggles, reflectors, and gizmos." },
        { id = "ammo",       label = "Ammo",       w = 52, headers = { "ammo", "ammunition", "projectile" }, match = { "bullet", "shell", "shot", "arrow", "slug", "thorium headed" }, tip = "Bullets, shells, and arrows." },
        { id = "parts",      label = "Parts",      w = 50, headers = { "part", "component", "powder" }, match = { "blasting powder", "bolt", "tube", "casing", "widget", "trigger", "gyro", "framework", "core", "capacitor", "fused wiring", "arcanite converter", "bronze", "iron strut", "handful of copper", "silver contact" }, tip = "Sub-assemblies, powders, and parts." },
        { id = "misc",       label = "Misc",       w = 46, catchAll = true, tip = "Other Engineering schematics." },
      },
    },
    matsBar = {
      { id = 12359, name = "Thorium Bar", short = "Thorium", icon = "Interface\\Icons\\INV_Ingot_07" },
      { id = 12365, name = "Dense Stone", short = "Dense",   icon = "Interface\\Icons\\INV_Misc_StoneTablet_07" },
      { id = 3860,  name = "Mithril Bar", short = "Mithril", icon = "Interface\\Icons\\INV_Ingot_06" },
      { id = 3575,  name = "Iron Bar",    short = "Iron",    icon = "Interface\\Icons\\INV_Ingot_Iron" },
      { id = 2841,  name = "Bronze Bar",  short = "Bronze",  icon = "Interface\\Icons\\INV_Ingot_Bronze" },
    },
    palette = {
      trayFill    = { 0.048, 0.054, 0.064, 0.94 },
      trayEdge    = { 0.78, 0.64, 0.48, 0.96 },
      bannerBg    = { 0.16, 0.12, 0.10, 0.96, to = { 0.06, 0.11, 0.14, 0.96 }, across = true },
      bannerRule  = { 0.42, 0.82, 0.92, 0.90 },
      accentBar   = { 0.30, 0.88, 1.00, 1.00 },
      skillFill   = { 0.06, 0.24, 0.34, 0.96, to = { 0.13, 0.40, 0.52, 0.96 }, across = true },
      progFill    = { 0.06, 0.24, 0.34, 0.96, to = { 0.11, 0.38, 0.50, 0.96 }, across = true },
      pickFill    = { 0.12, 0.20, 0.24, 0.98, to = { 0.08, 0.12, 0.15, 0.96 }, across = true },
      secHead     = { 0.14, 0.11, 0.09, 0.96, to = { 0.07, 0.09, 0.11, 0.96 }, across = true },
      glowRgb     = { 0.34, 0.90, 1.00 },
      ringRgb     = { 0.96, 0.76, 0.34 },
      pillActive  = { fill = { 0.10, 0.24, 0.30, 0.98 }, edge = { 0.42, 0.88, 1.00, 1 }, text = { 0.88, 0.98, 1.00 } },
      matPicked   = { fill = { 0.14, 0.24, 0.28, 0.98 }, edge = { 0.94, 0.74, 0.36, 1 }, text = { 0.96, 0.98, 1.00 }, count = { 1.00, 0.90, 0.48 } },
      btnPrimary  = { fill = { 0.26, 0.15, 0.08, 0.98 }, edge = { 0.44, 0.88, 1.00, 0.98 }, text = { 1.00, 0.94, 0.62 } },
    },
  },

  -- 4. Blacksmithing: Master's Forge (forged iron / molten amber)
  {
    key = "blacksmithing",
    title = "Master's Forge",
    subtitle = "Weapons, Armor & Stones",
    accentRgb = { 0.910, 0.541, 0.220 },
    signBaseY = -18,
    wallX = 0,
    spell = "Blacksmithing",
    verb = "Forge",
    pastVerb = "Forged",
    sessionUnit = "pieces",
    icon = "Interface\\Icons\\Trade_BlackSmithing",
    mediaPrefix = "Interface\\AddOns\\FantasyForce\\Media\\Smith",
    animStyle = "blacksmithing",


    matchNames = { "blacksmithing" },
    categoryPill = {
      id = "cat",
      label = "Weapons & Stones",
      short = "Weapons",
      match = { "blade", "sword", "axe", "mace", "hammer", "sharpening", "weightstone", "rod", "helm", "plate", "mail" },
    },
    workbench = {
      mode = "purpose",
      tabs = {
        { id = "all",     label = "All",         w = 36, tip = "All Blacksmithing plans." },
        { id = "stones",  label = "Stones",      w = 56, headers = { "stone", "weightstone", "sharpening" }, match = { "sharpening stone", "weightstone", "grinding stone" }, tip = "Sharpening, weight, and grinding stones." },
        { id = "armor",   label = "Armor",       w = 54, headers = { "armor", "plate", "mail", "helm", "chest", "gauntlets", "boots", "belt", "leggings", "shoulders", "bracer", "shield" }, match = { "helm", "plate", "mail", "breastplate", "cuirass", "hauberk", "gauntlets", "gloves", "boots", "greaves", "sabatons", "belt", "girdle", "leggings", "legplates", "shoulders", "pauldrons", "bracer", "vambrace", "shield" }, tip = "Plate and mail armor." },
        { id = "weapons", label = "Weapons",     w = 68, headers = { "weapon", "sword", "axe", "mace", "dagger", "polearm", "hammer" }, match = { "sword", "blade", "reaper", "axe", "mace", "hammer", "dagger", "shiv", "dirk", "claymore", "cleaver", "destroyer", "nightfall", "annihilator", "persuader", "ebon hand", "blackguard", "champion" }, tip = "Forged weapons." },
        { id = "rods",    label = "Rods & Keys", w = 84, headers = { "rod", "key", "skeleton" }, match = { "rod", "skeleton key", "lock", "chain", "spurs", "shield spike", "buckle" }, tip = "Enchanting rods, skeleton keys, and fittings." },
        { id = "misc",    label = "Misc",        w = 46, catchAll = true, tip = "Other Blacksmithing plans." },
      },
    },
    matsBar = {
      { id = 12360, name = "Arcanite Bar",   short = "Arcanite",   icon = "Interface\\Icons\\INV_Misc_StoneTablet_05" },
      { id = 12359, name = "Thorium Bar",    short = "Thorium",    icon = "Interface\\Icons\\INV_Ingot_07" },
      { id = 6037,  name = "Truesilver Bar", short = "Truesilver", icon = "Interface\\Icons\\INV_Ingot_08" },
      { id = 3860,  name = "Mithril Bar",    short = "Mithril",    icon = "Interface\\Icons\\INV_Ingot_06" },
      { id = 3575,  name = "Iron Bar",       short = "Iron",       icon = "Interface\\Icons\\INV_Ingot_Iron" },
    },
    palette = {
      trayFill    = { 0.050, 0.052, 0.058, 0.94 },
      trayEdge    = { 0.68, 0.70, 0.76, 0.96 },
      bannerBg    = { 0.22, 0.10, 0.055, 0.96, to = { 0.10, 0.065, 0.052, 0.96 }, across = true },
      bannerRule  = { 0.94, 0.56, 0.22, 0.92 },
      accentBar   = { 1.00, 0.52, 0.16, 1.00 },
      skillFill   = { 0.32, 0.12, 0.04, 0.96, to = { 0.54, 0.24, 0.07, 0.96 }, across = true },
      progFill    = { 0.30, 0.11, 0.04, 0.96, to = { 0.50, 0.22, 0.06, 0.96 }, across = true },
      pickFill    = { 0.28, 0.13, 0.065, 0.98, to = { 0.14, 0.08, 0.052, 0.96 }, across = true },
      secHead     = { 0.18, 0.10, 0.06, 0.96, to = { 0.09, 0.06, 0.048, 0.96 }, across = true },
      glowRgb     = { 1.00, 0.54, 0.18 },
      ringRgb     = { 1.00, 0.80, 0.34 },
      pillActive  = { fill = { 0.36, 0.14, 0.06, 0.98 }, edge = { 0.98, 0.64, 0.24, 1 }, text = { 1.00, 0.92, 0.56 } },
      matPicked   = { fill = { 0.32, 0.13, 0.06, 0.98 }, edge = { 1.00, 0.68, 0.26, 1 }, text = { 1.00, 0.96, 0.88 }, count = { 1.00, 0.90, 0.48 } },
      btnPrimary  = { fill = { 0.38, 0.14, 0.06, 0.98 }, edge = { 0.98, 0.64, 0.24, 0.98 }, text = { 1.00, 0.92, 0.54 } },
    },
  },

  -- 5. Tailoring: Weaver's Loom (royal crimson-gold / velvet)
  {
    key = "tailoring",
    title = "Weaver's Loom",
    subtitle = "Cloth, Bags & Garments",
    accentRgb = { 0.878, 0.322, 0.424 },
    signBaseY = -28,
    wallX = 0,
    spell = "Tailoring",
    verb = "Weave",
    pastVerb = "Woven",
    sessionUnit = "garments",
    icon = "Interface\\Icons\\Trade_Tailoring",
    mediaPrefix = "Interface\\AddOns\\FantasyForce\\Media\\Tailor",
    animStyle = "tailoring",
    matchNames = { "tailoring" },
    categoryPill = {
      id = "cat",
      label = "Bags & Cloth",
      short = "Bags",
      match = { "bag", "pouch", "mooncloth", "robe", "mantle", "gloves", "boots", "belt", "cloak", "vest" },
    },
    workbench = {
      mode = "purpose",
      tabs = {
        { id = "all",       label = "All",       w = 36, tip = "All Tailoring patterns." },
        { id = "bags",      label = "Bags",      w = 46, headers = { "bag" }, match = { "bag", "pouch", "satchel", "pack" }, tip = "Bags and storage pouches." },
        { id = "armor",     label = "Armor",     w = 54, headers = { "armor", "cloth", "chest", "head", "robe", "cloak", "gloves", "boots", "pants", "shoulders", "belt", "bracer", "shirt" }, match = { "robe", "tunic", "vest", "mantle", "shoulders", "gloves", "boots", "belt", "sash", "cloak", "cape", "cowl", "crown", "circlet", "hat", "hood", "pants", "leggings", "bracer", "wrist", "shirt", "dress" }, tip = "Cloth armor, cloaks, and shirts." },
        { id = "bolts",     label = "Bolts",     w = 48, headers = { "bolt" }, match = { "bolt of" }, tip = "Bolts of cloth." },
        { id = "mooncloth", label = "Mooncloth", w = 76, headers = { "mooncloth" }, match = { "mooncloth" }, tip = "Mooncloth cooldown and Mooncloth patterns." },
        { id = "misc",      label = "Misc",      w = 46, catchAll = true, tip = "Other Tailoring patterns." },
      },
      cooldown = {
        id = "mooncloth",
        label = "Mooncloth",
        tab = "mooncloth",
        exactName = "mooncloth",
        match = { "mooncloth" },
        kind = "recipe",
      },
    },
    matsBar = {
      { id = 14342, name = "Mooncloth",       short = "Mooncloth", icon = "Interface\\Icons\\INV_Fabric_MoonRag_01" },
      { id = 14047, name = "Runecloth",       short = "Runecloth", icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01" },
      { id = 4338,  name = "Mageweave Cloth", short = "Mageweave", icon = "Interface\\Icons\\INV_Fabric_Mageweave_01" },
      { id = 4306,  name = "Silk Cloth",      short = "Silk",      icon = "Interface\\Icons\\INV_Fabric_Silk_01" },
      { id = 2592,  name = "Wool Cloth",      short = "Wool",      icon = "Interface\\Icons\\INV_Fabric_Wool_01" },
    },
    palette = {
      trayFill    = { 0.070, 0.042, 0.050, 0.94 },
      trayEdge    = { 0.92, 0.74, 0.36, 0.96 },
      bannerBg    = { 0.26, 0.075, 0.11, 0.96, to = { 0.13, 0.048, 0.068, 0.96 }, across = true },
      bannerRule  = { 0.92, 0.74, 0.36, 0.92 },
      accentBar   = { 0.92, 0.28, 0.36, 1.00 },
      skillFill   = { 0.42, 0.10, 0.16, 0.94, to = { 0.68, 0.22, 0.28, 0.94 }, across = true },
      progFill    = { 0.32, 0.08, 0.13, 0.96, to = { 0.52, 0.15, 0.22, 0.96 }, across = true },
      pickFill    = { 0.30, 0.09, 0.13, 0.98, to = { 0.16, 0.06, 0.08, 0.96 }, across = true },
      secHead     = { 0.20, 0.075, 0.10, 0.96, to = { 0.10, 0.045, 0.06, 0.96 }, across = true },
      glowRgb     = { 1.00, 0.88, 0.62 },
      ringRgb     = { 0.98, 0.78, 0.42 },
      pillActive  = { fill = { 0.38, 0.09, 0.14, 0.98 }, edge = { 0.94, 0.78, 0.38, 1 }, text = { 1.00, 0.94, 0.58 } },
      matPicked   = { fill = { 0.34, 0.09, 0.14, 0.98 }, edge = { 0.96, 0.80, 0.40, 1 }, text = { 1.00, 0.96, 0.90 }, count = { 1.00, 0.92, 0.52 } },
      btnPrimary  = { fill = { 0.38, 0.09, 0.14, 0.98 }, edge = { 0.94, 0.78, 0.38, 0.98 }, text = { 1.00, 0.93, 0.56 } },
    },
  },

  -- 6. Leatherworking: Tanner's Saddlebench (saddle leather / antique brass)
  {
    key = "leatherworking",
    title = "Tanner's Saddlebench",
    subtitle = "Hides, Armor & Kits",
    accentRgb = { 0.831, 0.604, 0.314 },
    signBaseY = -26,
    wallX = 0,



    spell = "Leatherworking",
    verb = "Craft",
    pastVerb = "Crafted",
    sessionUnit = "leathers",
    icon = "Interface\\Icons\\INV_Misc_ArmorKit_17",
    mediaPrefix = "Interface\\AddOns\\FantasyForce\\Media\\Leather",
    animStyle = "leatherworking",
    matchNames = { "leatherworking" },
    categoryPill = {
      id = "cat",
      label = "Kits & Armor",
      short = "Armor",
      match = { "armor kit", "hide", "gloves", "helm", "tunic", "boots", "shoulders", "cloak", "quiver", "drum" },
    },
    workbench = {
      mode = "purpose",
      tabs = {
        { id = "all",    label = "All",    w = 36, tip = "All Leatherworking patterns." },
        { id = "armor",  label = "Armor",  w = 54, headers = { "armor", "mail", "leather", "helm", "chest", "gloves", "boots", "belt", "pants", "shoulders", "bracer" }, match = { "helm", "hood", "headband", "tunic", "vest", "breastplate", "cuirass", "hauberk", "armor", "gloves", "gauntlets", "boots", "greaves", "belt", "girdle", "pants", "leggings", "shoulders", "spaulders", "mantle", "bracer", "wrist", "quiver", "ammo pouch" }, tip = "Leather and mail armor, quivers, and pouches." },
        { id = "kits",   label = "Kits",   w = 44, headers = { "kit", "enhancement" }, match = { "armor kit", "kit", "drum" }, tip = "Armor kits and enhancements." },
        { id = "cloaks", label = "Cloaks", w = 56, headers = { "cloak", "back" }, match = { "cloak", "cape", "shroud" }, tip = "Leather and scale cloaks." },
        { id = "hides",  label = "Hides",  w = 50, headers = { "cured", "hide", "material" }, match = { "cured ", " hide", "heavy leather", "thick leather", "rugged leather", "medium leather", "refined deeprock salt" }, tip = "Cured hides, leathers, and Salt Shaker crafts." },
        { id = "misc",   label = "Misc",   w = 46, catchAll = true, tip = "Other Leatherworking patterns." },
      },
      cooldown = {
        id = "salt_shaker",
        label = "Salt Shaker",
        tab = "hides",
        itemID = 15846,
        match = { "refined deeprock salt", "cured rugged hide" },
        kind = "item",
      },
    },
    matsBar = {
      { id = 15407, name = "Cured Rugged Hide", short = "Rug Hide", icon = "Interface\\Icons\\INV_Misc_Pelt_Bear_03" },
      { id = 8170,  name = "Rugged Leather",    short = "Rugged",   icon = "Interface\\Icons\\INV_Misc_LeatherScrap_02" },
      { id = 4304,  name = "Thick Leather",     short = "Thick",    icon = "Interface\\Icons\\INV_Misc_LeatherScrap_08" },
      { id = 4234,  name = "Heavy Leather",     short = "Heavy",    icon = "Interface\\Icons\\INV_Misc_LeatherScrap_07" },
      { id = 2319,  name = "Medium Leather",    short = "Medium",   icon = "Interface\\Icons\\INV_Misc_LeatherScrap_05" },
    },
    palette = {
      trayFill    = { 0.066, 0.050, 0.038, 0.94 },
      trayEdge    = { 0.86, 0.66, 0.36, 0.96 },
      bannerBg    = { 0.22, 0.14, 0.075, 0.96, to = { 0.12, 0.08, 0.048, 0.96 }, across = true },
      bannerRule  = { 0.86, 0.66, 0.34, 0.92 },
      accentBar   = { 0.92, 0.64, 0.28, 1.00 },
      skillFill   = { 0.36, 0.22, 0.09, 0.94, to = { 0.62, 0.40, 0.16, 0.94 }, across = true },
      progFill    = { 0.28, 0.15, 0.05, 0.96, to = { 0.48, 0.26, 0.09, 0.96 }, across = true },
      pickFill    = { 0.28, 0.17, 0.085, 0.98, to = { 0.15, 0.10, 0.055, 0.96 }, across = true },
      secHead     = { 0.18, 0.12, 0.068, 0.96, to = { 0.10, 0.07, 0.044, 0.96 }, across = true },
      glowRgb     = { 0.96, 0.68, 0.32 },
      ringRgb     = { 0.96, 0.78, 0.40 },
      pillActive  = { fill = { 0.32, 0.18, 0.08, 0.98 }, edge = { 0.92, 0.74, 0.36, 1 }, text = { 1.00, 0.94, 0.58 } },
      matPicked   = { fill = { 0.30, 0.17, 0.08, 0.98 }, edge = { 0.94, 0.76, 0.38, 1 }, text = { 1.00, 0.96, 0.88 }, count = { 1.00, 0.92, 0.50 } },
      btnPrimary  = { fill = { 0.32, 0.18, 0.08, 0.98 }, edge = { 0.92, 0.72, 0.34, 0.98 }, text = { 1.00, 0.92, 0.54 } },
    },
  },

  -- 7. Smelting: Smelter's Crucible (cast-iron / molten gold-orange)
  {
    key = "smelting",
    title = "Smelter's Crucible",
    subtitle = "Ores, Bars & Alloys",
    accentRgb = { 0.941, 0.604, 0.227 },
    signBaseY = -18,
    wallX = 0,
    spell = "Smelting",
    verb = "Smelt",
    pastVerb = "Smelted",
    sessionUnit = "bars",
    icon = "Interface\\Icons\\Spell_Fire_FlameBlades",
    mediaPrefix = "Interface\\AddOns\\FantasyForce\\Media\\Smelt",
    animStyle = "smelting",
    matchNames = { "smelting", "mining" },
    categoryPill = {
      id = "cat",
      label = "High-Tier Bars",
      short = "Bars",
      match = { "thorium", "dark iron", "truesilver", "mithril", "gold", "enchanted", "steel" },
    },
    matsBar = {
      { id = 10620, name = "Thorium Ore", short = "Thorium", icon = "Interface\\Icons\\INV_Ore_Thorium_02" },
      { id = 3858,  name = "Mithril Ore", short = "Mithril", icon = "Interface\\Icons\\INV_Ore_Mithril_02" },
      { id = 2772,  name = "Iron Ore",    short = "Iron",    icon = "Interface\\Icons\\INV_Ore_Iron_01" },
      { id = 2771,  name = "Tin Ore",     short = "Tin",     icon = "Interface\\Icons\\INV_Ore_Tin_01" },
      { id = 2770,  name = "Copper Ore",  short = "Copper",  icon = "Interface\\Icons\\INV_Ore_Copper_01" },
    },
    palette = {
      trayFill    = { 0.052, 0.050, 0.054, 0.94 },
      trayEdge    = { 0.82, 0.64, 0.42, 0.96 },
      bannerBg    = { 0.24, 0.13, 0.05, 0.96, to = { 0.11, 0.07, 0.045, 0.96 }, across = true },
      bannerRule  = { 0.98, 0.72, 0.26, 0.92 },
      accentBar   = { 1.00, 0.72, 0.20, 1.00 },
      skillFill   = { 0.32, 0.16, 0.04, 0.96, to = { 0.54, 0.29, 0.07, 0.96 }, across = true },
      progFill    = { 0.30, 0.15, 0.04, 0.96, to = { 0.50, 0.26, 0.06, 0.96 }, across = true },
      pickFill    = { 0.30, 0.16, 0.06, 0.98, to = { 0.15, 0.09, 0.048, 0.96 }, across = true },
      secHead     = { 0.19, 0.11, 0.055, 0.96, to = { 0.09, 0.06, 0.044, 0.96 }, across = true },
      glowRgb     = { 1.00, 0.72, 0.22 },
      ringRgb     = { 1.00, 0.86, 0.36 },
      pillActive  = { fill = { 0.38, 0.18, 0.05, 0.98 }, edge = { 1.00, 0.76, 0.26, 1 }, text = { 1.00, 0.95, 0.60 } },
      matPicked   = { fill = { 0.34, 0.17, 0.05, 0.98 }, edge = { 1.00, 0.78, 0.28, 1 }, text = { 1.00, 0.96, 0.88 }, count = { 1.00, 0.92, 0.48 } },
      btnPrimary  = { fill = { 0.38, 0.18, 0.05, 0.98 }, edge = { 1.00, 0.74, 0.26, 0.98 }, text = { 1.00, 0.94, 0.58 } },
    },
  },

  -- 8. Poisons (Rogue): Venomist's Kit (shadow-obsidian / toxic venom emerald)
  {
    key = "poisons",
    title = "Venomist's Kit",
    subtitle = "Blade Poisons & Mixtures",
    accentRgb = { 0.322, 0.851, 0.392 },
    signBaseY = -13,
    wallX = 0,
    spell = "Poisons",
    verb = "Brew",
    pastVerb = "Brewed",
    sessionUnit = "vials",
    icon = "Interface\\Icons\\Trade_BrewPoison",
    mediaPrefix = "Interface\\AddOns\\FantasyForce\\Media\\Alch",
    animStyle = "alchemy",
    matchNames = { "poisons", "poison" },
    categoryPill = {
      id = "cat",
      label = "Combat Poisons",
      short = "Combat",
      match = { "instant", "deadly", "wound", "crippling", "mind-numbing", "blinding" },
    },
    workbench = {
      mode = "purpose",
      tabs = {
        { id = "all",       label = "All",       w = 36, tip = "All Rogue Poison formulas." },
        { id = "instant",   label = "Instant",   w = 56, match = { "instant poison" }, tip = "Instant Poison ranks." },
        { id = "deadly",    label = "Deadly",    w = 56, match = { "deadly poison" }, tip = "Deadly Poison ranks." },
        { id = "crippling", label = "Crippling", w = 68, match = { "crippling" }, tip = "Crippling Poison ranks." },
        { id = "mind",      label = "Mind",      w = 46, match = { "mind-numbing" }, tip = "Mind-numbing Poison ranks." },
        { id = "wound",     label = "Wound",     w = 52, match = { "wound poison" }, tip = "Wound Poison ranks." },
        { id = "misc",      label = "Misc",      w = 46, catchAll = true, tip = "Blinding Powder and other Rogue mixtures." },
      },
    },
    matsBar = {
      { id = 8924, name = "Dust of Deterioration", short = "Deterior.", icon = "Interface\\Icons\\INV_Misc_Dust_02" },
      { id = 8923, name = "Essence of Agony",      short = "Agony",     icon = "Interface\\Icons\\INV_Potion_19" },
      { id = 2928, name = "Dust of Decay",         short = "Decay",     icon = "Interface\\Icons\\INV_Misc_Dust_01" },
      { id = 5173, name = "Deathweed",             short = "Deathweed", icon = "Interface\\Icons\\INV_Misc_Herb_09" },
      { id = 8925, name = "Crystal Vial",          short = "Vial",      icon = "Interface\\Icons\\INV_Drink_06" },
    },
    palette = {
      trayFill    = { 0.044, 0.056, 0.042, 0.94 },
      trayEdge    = { 0.52, 0.84, 0.34, 0.96 },
      bannerBg    = { 0.07, 0.18, 0.08, 0.96, to = { 0.04, 0.09, 0.05, 0.96 }, across = true },
      bannerRule  = { 0.44, 0.88, 0.28, 0.92 },
      accentBar   = { 0.38, 0.96, 0.26, 1.00 },
      skillFill   = { 0.08, 0.30, 0.10, 0.96, to = { 0.18, 0.48, 0.16, 0.96 }, across = true },
      progFill    = { 0.07, 0.28, 0.09, 0.96, to = { 0.16, 0.46, 0.14, 0.96 }, across = true },
      pickFill    = { 0.10, 0.25, 0.11, 0.98, to = { 0.06, 0.14, 0.07, 0.96 }, across = true },
      secHead     = { 0.08, 0.16, 0.08, 0.96, to = { 0.05, 0.09, 0.05, 0.96 }, across = true },
      glowRgb     = { 0.42, 1.00, 0.30 },
      ringRgb     = { 0.72, 0.98, 0.38 },
      pillActive  = { fill = { 0.10, 0.28, 0.11, 0.98 }, edge = { 0.56, 0.94, 0.34, 1 }, text = { 0.92, 1.00, 0.62 } },
      matPicked   = { fill = { 0.10, 0.26, 0.11, 0.98 }, edge = { 0.64, 0.96, 0.38, 1 }, text = { 0.96, 1.00, 0.88 }, count = { 0.88, 1.00, 0.48 } },
      btnPrimary  = { fill = { 0.10, 0.29, 0.11, 0.98 }, edge = { 0.56, 0.94, 0.34, 0.98 }, text = { 0.94, 1.00, 0.60 } },
    },
  },
}

PT.LIST = {}
for _, def in ipairs(THEMES) do
  local reg = PS.register(def)
  if reg then
    PT[reg.key] = reg
    PT.LIST[#PT.LIST + 1] = reg
  end
end

-- ============================================================= All Professions ==
-- The page with every profession the character has (the Director, 23 Dec: "Professions Overview"): two primary, the
-- three secondary and the class's own, each with its skill and what it can do in a click. The K key opens it, and the
-- first tab on every profession window. It's here and not in a file of its own so a /reload is enough to get it.
if type(ns.btnSkin) ~= "table" or type(ns.ff) ~= "table" or type(ns.ffx) ~= "table" then return end
local BS, ui, x = ns.btnSkin, ns.ff.ui, ns.ffx
local try, after = ns.try, ns.after
local num = x.num
local floor, max, min = math.floor, math.max, math.min
local function isSecret(v) return type(issecretvalue) == "function" and issecretvalue(v) == true end

local O = { cards = {} }
ns.profOverview = O

local WIN_W, WIN_H = 840, 592
local LEFT, TOP, INNER_W, INNER_H = 18, -74, 804, 502 -- Modern Forever Slate overview cavity
local COL_GAP, SEC_GAP, HEAD_H, BAY_PAD_X, BAY_GAP_TOP, BAY_PAD_BOT = 10, 16, 30, 8, 8, 8
local PAD, PAD_Y, BAR_H, BTN_H = 14, 12, 22, 25
local SAVE_KEY = "ProfOverview"

local C = {
  cardFill = { 0.098, 0.118, 0.161, 0.98 },
  cardEdge = { 0.192, 0.227, 0.302, 1.00 },
  dimEdge  = { 0.145, 0.173, 0.227, 0.92 },
  iconRim  = { 0.047, 0.059, 0.078, 1 },
  iconEdge = { 0.255, 0.298, 0.384, 1 },
  rule     = { 0.157, 0.188, 0.251, 0.90, to = { 0.157, 0.188, 0.251, 0.14 }, across = true },
  gold     = { 0.957, 0.965, 0.984 },
  ivory    = { 0.860, 0.890, 0.950 },
  muted    = { 0.635, 0.686, 0.780 },
}
local SECONDARY_LOOK = {
  cooking  = {
    bar    = { 0.56, 0.26, 0.08, 0.96, to = { 0.88, 0.46, 0.16, 0.96 }, across = true },
    accent = { 1.000, 0.549, 0.220, 0.96 },
    edge   = { 0.192, 0.227, 0.302, 1.00 },
  },
  firstaid = {
    bar    = { 0.48, 0.12, 0.14, 0.96, to = { 0.80, 0.24, 0.26, 0.96 }, across = true },
    accent = { 0.902, 0.314, 0.314, 0.96 },
    edge   = { 0.192, 0.227, 0.302, 1.00 },
  },
  fishing  = {
    bar    = { 0.09, 0.32, 0.54, 0.96, to = { 0.20, 0.58, 0.86, 0.96 }, across = true },
    accent = { 0.251, 0.722, 0.941, 0.96 },
    edge   = { 0.192, 0.227, 0.302, 1.00 },
  },
}
local CLASS_LOOK = {
  MAGE        = { rgb = { 0.28, 0.78, 0.96 }, icon = "Spell_Holy_MagicalSentry", tag = "Mage Abilities" },
  ROGUE       = { rgb = { 0.96, 0.86, 0.34 }, icon = "INV_ThrowingKnife_04",     tag = "Rogue Abilities" },
  DEATHKNIGHT = { rgb = { 0.86, 0.22, 0.32 }, icon = "Spell_Deathknight_ClassIcon", tag = "Death Knight Abilities" },
}
local function classBayStyle()
  local _, cls = try(UnitClass, "player")
  local cache = O._classBayCache
  if cache and cache.cls == cls then return cache.st end
  local cl = CLASS_LOOK[cls] or {}
  local rc = type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[cls] or nil
  local r = (rc and rc.r) or (cl.rgb and cl.rgb[1]) or 0.48
  local g = (rc and rc.g) or (cl.rgb and cl.rgb[2]) or 0.68
  local b = (rc and rc.b) or (cl.rgb and cl.rgb[3]) or 0.94
  local st = {
    fill      = { 0.039, 0.049, 0.070, 0.99 },
    edge      = { r * 0.48 + 0.13, g * 0.48 + 0.13, b * 0.48 + 0.15, 0.96 },
    spine     = { r, g, b, 0.98 },
    headBg    = { r * 0.24 + 0.06, g * 0.24 + 0.07, b * 0.26 + 0.09, 0.99, to = { 0.082, 0.098, 0.138, 0.98 }, across = true },
    rule      = { r, g, b, 0.82, to = { r, g, b, 0.16 }, across = true },
    title     = { min(1, r * 0.45 + 0.55), min(1, g * 0.45 + 0.55), min(1, b * 0.45 + 0.55) },
    sub       = { 0.725, 0.776, 0.863 },
    cardFill  = { 0.098, 0.118, 0.161, 0.98 },
    cardEdge  = { 0.192, 0.227, 0.302, 1.00 },
    accent    = { r, g, b, 0.95 },
    icon      = cl.icon or "INV_Misc_Book_07",
    tag       = cl.tag or "Class Abilities",
    btn       = { fill = { r * 0.24 + 0.06, g * 0.24 + 0.07, b * 0.26 + 0.09, 0.98 },
                  edge = { r * 0.75 + 0.15, g * 0.75 + 0.15, b * 0.78 + 0.15, 0.96 },
                  text = { 0.96, 0.97, 1.00 } },
  }
  O._classBayCache = { cls = cls, st = st }
  return st
end
local BAY_STYLES = {
  primary = {
    fill     = { 0.039, 0.049, 0.070, 0.99 },
    edge     = { 0.460, 0.388, 0.235, 0.96 },
    spine    = { 0.890, 0.745, 0.400, 0.98 },
    headBg   = { 0.192, 0.157, 0.094, 0.99, to = { 0.092, 0.106, 0.145, 0.98 }, across = true },
    rule     = { 0.890, 0.745, 0.400, 0.82, to = { 0.890, 0.745, 0.400, 0.14 }, across = true },
    title    = { 1.000, 0.902, 0.608 },
    sub      = { 0.765, 0.745, 0.690 },
    cardFill = { 0.098, 0.118, 0.161, 0.98 },
    cardEdge = { 0.192, 0.227, 0.302, 1.00 },
    icon     = "Trade_BlackSmithing",
    tag      = "Core Specialties",
  },
  secondary = {
    fill     = { 0.039, 0.049, 0.070, 0.99 },
    edge     = { 0.215, 0.485, 0.390, 0.96 },
    spine    = { 0.310, 0.784, 0.588, 0.98 },
    headBg   = { 0.078, 0.176, 0.145, 0.99, to = { 0.082, 0.108, 0.138, 0.98 }, across = true },
    rule     = { 0.310, 0.784, 0.588, 0.82, to = { 0.310, 0.784, 0.588, 0.14 }, across = true },
    title    = { 0.686, 0.965, 0.843 },
    sub      = { 0.706, 0.820, 0.790 },
    cardFill = { 0.098, 0.118, 0.161, 0.98 },
    cardEdge = { 0.192, 0.227, 0.302, 1.00 },
    icon     = "Spell_Fire_Fire",
    tag      = "Camp & Survival",
  },
}
local BTN = {
  main  = { fill = { 0.165, 0.224, 0.314, 0.98 }, edge = { 0.376, 0.510, 0.710, 0.98 }, text = { 0.96, 0.98, 1.00 } },
  other = { fill = { 0.118, 0.141, 0.188, 0.98 }, edge = { 0.243, 0.286, 0.376, 0.96 }, text = { 0.88, 0.91, 0.96 } },
  chip  = { fill = { 0.098, 0.114, 0.153, 0.96 }, edge = { 0.180, 0.212, 0.278, 0.96 }, text = { 0.667, 0.714, 0.800 } },
}

-- line: the game's own number for the skill. acts, its buttons: opens (a profession window's key), cast (a spell), or
-- tacklebox; done: this page gives way to what it does. hint: said where there's no button.
local PRIMARY = {
  { key = "alchemy", name = "Alchemy", line = 171, icon = "Trade_Alchemy", acts = { { label = "Open", opens = "alchemy" } } },
  { key = "blacksmithing", name = "Blacksmithing", line = 164, icon = "Trade_BlackSmithing",
    acts = { { label = "Open", opens = "blacksmithing" } } },
  { key = "enchanting", name = "Enchanting", line = 333, icon = "Trade_Engraving",
    acts = { { label = "Open", opens = "enchanting" }, { label = "Disenchant", cast = { name = "Disenchant", spell = 13262 } } } },
  { key = "engineering", name = "Engineering", line = 202, icon = "Trade_Engineering",
    acts = { { label = "Open", opens = "engineering" } } },
  { key = "leatherworking", name = "Leatherworking", line = 165, icon = "INV_Misc_ArmorKit_17",
    acts = { { label = "Open", opens = "leatherworking" } } },
  { key = "tailoring", name = "Tailoring", line = 197, icon = "Trade_Tailoring", acts = { { label = "Open", opens = "tailoring" } } },
  { key = "mining", name = "Mining", line = 186, spell = 2575, icon = "Trade_Mining", theme = "smelting",
    hint = "Click a vein to mine it.",
    acts = { { label = "Smelting", opens = "smelting" }, { label = "Find Minerals", cast = { name = "Find Minerals", spell = 2580 } } } },
  { key = "herbalism", name = "Herbalism", line = 182, spell = 2366, icon = "Trade_Herbalism", hint = "Click an herb to pick it.",
    acts = { { label = "Find Herbs", cast = { name = "Find Herbs", spell = 2383 } } } },
  { key = "skinning", name = "Skinning", line = 393, spell = 8613, icon = "INV_Misc_Pelt_Wolf_01",
    hint = "Click a looted beast to skin it.", acts = {} },
}
local SECONDARY = {
  { key = "cooking", name = "Cooking", line = 185, icon = "INV_Misc_Food_15",
    acts = { { label = "Open", opens = "cooking" }, { label = "Basic Campfire", cast = { name = "Basic Campfire", spell = 818 } } } },
  { key = "firstaid", name = "First Aid", line = 129, icon = "Spell_Holy_SealOfSacrifice",
    acts = { { label = "Open", opens = "firstaid" } } },
  { key = "fishing", name = "Fishing", line = 356, spell = 7620, icon = "Trade_Fishing",
    acts = { { label = "Open Tacklebox", tacklebox = true, done = true },
      { label = "Cast Fishing", cast = { name = "Fishing", spell = 7620 }, done = true } } },
}
-- In view when one of its buttons is there to click.
local CLASS = {
  ROGUE = {
    { key = "poisons", name = "Poisons", line = 40, icon = "Trade_BrewPoison", acts = { { label = "Open", opens = "poisons" } } },
    { key = "lockpicking", name = "Lockpicking", line = 633, icon = "Spell_Nature_MoonKey",
      acts = { { label = "Pick Lock", cast = { name = "Pick Lock", spell = 1804 } } } },
  },
  MAGE = {
    { key = "comprehendscroll", name = "Comprehend Scroll", icon = "INV_Scroll_03", norank = true,
      acts = { { label = "Comprehend", cast = { name = "Comprehend Scroll" } } } },
    { key = "study", name = "Study", icon = "INV_Misc_Book_07", norank = true, acts = { { label = "Study", cast = { name = "Study" } } } },
  },
  DEATHKNIGHT = {
    { key = "runeforging", name = "Runeforging", line = 776, icon = "Spell_DeathKnight_FrozenRuneWeapon", norank = true,
      acts = { { label = "Open", opens = "runeforging" } } },
  },
}
local RANKS = { { 75, "Apprentice" }, { 150, "Journeyman" }, { 225, "Expert" }, { 300, "Artisan" }, { 375, "Master" } }

local function inCombat() return try(InCombatLockdown) and true or false end
local function visible(f) return type(f) == "table" and try(f.IsVisible, f) == true end
local function say(msg) if ns.print then ns.print(msg) end end
local function gameWindowsWanted()
  return type(ns.ff.useBlizzardProfFrames) == "function" and ns.ff.useBlizzardProfFrames() == true
end

local function rankTitle(most)
  for _, r in ipairs(RANKS) do if most <= r[1] then return r[2] end end
  return RANKS[#RANKS][2]
end

-- The spell a button casts, by its name here, once the character has it.
local function actSpell(act)
  if act.opens then
    local spec = BS.profTabSpec(act.opens)
    return spec and BS.knownSpell(spec)
  elseif act.cast then
    return BS.knownSpell(act.cast)
  end
end

-- ------------------------------------------------------------------ its cards --
local function actSpellId(act)
  if act.opens then
    local spec = BS.profTabSpec(act.opens)
    return spec and spec.spell or nil
  elseif act.tacklebox then
    return 7620
  elseif act.cast then
    return act.cast.spell or nil
  end
end

-- Picks up a profession or class ability spell onto the cursor so it can be dropped onto any action bar.
local function pickupProfSpell(spellName, spellId)
  if inCombat() then
    say("Dragging spells to action bars waits until combat ends.")
    return false
  end
  if not (spellName or spellId) then return false end
  if type(C_Spell) == "table" and type(C_Spell.PickupSpell) == "function" then
    if spellName then try(C_Spell.PickupSpell, spellName) end
    local hasCur = type(GetCursorInfo) == "function" and try(GetCursorInfo) ~= nil
    if not hasCur and spellId then try(C_Spell.PickupSpell, spellId) end
    if type(GetCursorInfo) ~= "function" or try(GetCursorInfo) ~= nil then return true end
  end
  if type(PickupSpell) == "function" then
    if spellName then try(PickupSpell, spellName) end
    local hasCur = type(GetCursorInfo) == "function" and try(GetCursorInfo) ~= nil
    if not hasCur and spellId then try(PickupSpell, spellId) end
    if type(GetCursorInfo) ~= "function" or try(GetCursorInfo) ~= nil then return true end
  end
  -- Fallback: find the spell in the player's spellbook and pick up its slot directly (handles ranked profession spellIDs)
  if type(spellName) == "string" and spellName ~= "" then
    local low = string.lower(spellName)
    local book = type(C_SpellBook) == "table" and C_SpellBook or nil
    if book and book.GetNumSpellBookSkillLines and book.GetSpellBookItemName and book.PickupSpellBookItem then
      local banks = type(Enum) == "table" and Enum.SpellBookSpellBank or nil
      local bank = type(banks) == "table" and banks.Player or 0
      for i = 1, num(try(book.GetNumSpellBookSkillLines), 0) do
        local line = try(book.GetSpellBookSkillLineInfo, i)
        if type(line) == "table" then
          local from = num(line.itemIndexOffset, 0)
          for slot = from + 1, from + num(line.numSpellBookItems, 0) do
            local nm = try(book.GetSpellBookItemName, slot, bank)
            if not isSecret(nm) and type(nm) == "string" and string.lower(nm) == low then
              try(book.PickupSpellBookItem, slot, bank)
              return true
            end
          end
        end
      end
    elseif type(GetNumSpellTabs) == "function" and type(GetSpellBookItemName) == "function" and type(PickupSpellBookItem) == "function" then
      local bank = BOOKTYPE_SPELL or "spell"
      for i = 1, num(try(GetNumSpellTabs), 0) do
        local _, _, from, n = try(GetSpellTabInfo, i)
        from = num(from, 0)
        for slot = from + 1, from + num(n, 0) do
          local nm = try(GetSpellBookItemName, slot, bank)
          if not isSecret(nm) and type(nm) == "string" and string.lower(nm) == low then
            try(PickupSpellBookItem, slot, bank)
            return true
          end
        end
      end
    end
  end
  return false
end
local function text(parent, role, size, colour, extra)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  local opts = { size = size }
  if type(extra) == "table" then
    for k, v in pairs(extra) do opts[k] = v end
  end
  BS.styleText(fs, role, opts)
  fs:SetJustifyH("LEFT")
  try(fs.SetWordWrap, fs, false)
  fs:SetTextColor(colour[1], colour[2], colour[3])
  return fs
end

local function borderedIcon(parent, size, icon)
  local function square(sub, grow, c)
    local t = parent:CreateTexture(nil, "ARTWORK", nil, sub)
    t:SetSize(size + grow, size + grow)
    if c then ui.paint(t, c) end
    return t
  end
  local edge, rim, tex = square(0, 4, C.iconEdge), square(1, 2, C.iconRim), square(2, 0)
  edge:SetPoint("CENTER", tex, "CENTER", 0, 0)
  rim:SetPoint("CENTER", tex, "CENTER", 0, 0)
  tex:SetTexture("Interface\\Icons\\" .. icon)
  tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  tex.edge = edge
  return tex
end

local function aim(b)
  local act = b.act
  if act.tacklebox then
    local fm, item = ns.fishingMode, nil
    if fm and fm.profFishingItem then item = try(fm.profFishingItem, { key = "fishing" }, true) end
    local macro = type(item) == "table" and item.macro or nil
    BS.aimSecure(b, macro and "macro" or nil, macro)
  elseif act.opens then
    BS.aimSecure(b, BS.profClick(act.opens, b.spellName))
  else
    BS.aimSecure(b, "spell", b.spellName)
  end
end

local function actTip(act, name)
  if act.opens then return "Open your " .. (act.opens == "smelting" and "Smelting" or name) .. " recipes." end
  if act.tacklebox then return "Put on your fishing gear and open the Tacklebox." end
  return "Cast " .. act.cast.name .. "."
end

-- One button of a card. A window with a secure button in it can't be moved or closed in a fight, so it's a plain one,
-- and the secure one that casts lies over it on UIParent (BS.attachSecureOverlay).
local function makeAct(card, act, i)
  local b = x.newFrame("Button", nil, card)
  if not b then return nil end
  b:Hide()
  b.act = act
  b.look = (card.kind == "class") and classBayStyle().btn or ((i == 1 and (act.opens or act.tacklebox)) and BTN.main or BTN.other)
  local fs = text(b, "button", nil, b.look.text)
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetJustifyH("CENTER")
  fs:SetText(act.label)
  b.labelText = fs
  try(b.SetFrameLevel, b, num(try(card.GetFrameLevel, card), 30) + 4)
  b:SetScript("OnEnter", function(self) if not inCombat() then aim(self) end end) -- a set tagged since it opened
  ui.tip(b, act.label, actTip(act, card.def.name))
  BS.skinButton(b, { kind = "button", slate = true, fill = b.look.fill, edge = b.look.edge, text = b.look.text, label = fs })
  BS.attachSecureOverlay(O.window.frame, b, "FantasyForceProfBook_" .. card.def.key .. "_" .. i, {
    clicks = "LeftButtonUp",
    dragHandles = { O.window.drag },
    shouldShow = function() return not (act.opens and BS.isPlayerDead and BS.isPlayerDead()) end,
    preClick = function()
      ns.ff._inSecureClick = true
      BS.releaseProfessions()
      if BS.clearBlizzardWanted then BS.clearBlizzardWanted() end
      if PS and PS.session then PS.session.blizzardFallback = false end
      if ns.cookingUI then ns.cookingUI.blizzardFallback = false end
      if ns.firstAidUI then ns.firstAidUI.blizzardFallback = false end
      if act.opens then
        if BS.noteProfSwap then BS.noteProfSwap() end
        if BS.saveProfPos then BS.saveProfPos(O.window.frame) end
      end
    end,
    postClick = function()
      ns.ff._inSecureClick = false
      if inCombat() then return end
      if act.done then
        if act.opens then
          after(0.15, function() if O.isOpen() then O.close(true) end end)
        else
          O.close()
        end
      end
      if act.tacklebox and ns.fishingMode and ns.fishingMode.onProfFishing then pcall(ns.fishingMode.onProfFishing) end
    end,
    onCombatClick = function(_, button)
      if inCombat() then
        say(act.label .. " waits until combat ends.")
      elseif act.opens and BS.isPlayerDead and BS.isPlayerDead() and (button == nil or button == "LeftButton") then
        if not (BS.openProfBrowse and BS.openProfBrowse(act.opens, O.window.frame)) then
          say("Cannot open " .. tostring(b.spellName or act.label) .. " while dead.")
        end
      end
    end,
  })
  return b
end

local function cardLook(def, kind)
  if kind == "primary" then
    local theme = PT[def.theme or def.key]
    local p = theme and theme.palette or {}
    local acc = (BS.slateAccent and BS.slateAccent(def.theme or def.key)) or (theme and theme.accentRgb)
    local topAcc = acc and { acc[1], acc[2], acc[3], 0.96 } or BAY_STYLES.primary.spine
    return BAY_STYLES.primary.cardFill, BAY_STYLES.primary.cardEdge, topAcc, p.skillFill
  elseif kind == "secondary" then
    local sl = SECONDARY_LOOK[def.key] or {}
    return BAY_STYLES.secondary.cardFill, sl.edge or BAY_STYLES.secondary.cardEdge, sl.accent or BAY_STYLES.secondary.spine, sl.bar
  elseif kind == "class" then
    local cs = classBayStyle()
    return cs.cardFill, cs.cardEdge, cs.accent, nil
  end
  return C.cardFill, C.dimEdge, nil, nil
end

local function makeCard(def, kind)
  local w = O.window
  local card = x.newFrame("Frame", nil, w.frame)
  if not card then return nil end
  card:Hide()
  card.def, card.kind, card.acts = def, kind, {}
  try(card.SetFrameLevel, card, w.level + 3)
  local cFill, cEdge, cAccent, barFill = cardLook(def, kind)
  card.edgeColor = cEdge
  BS.skinSlatePane(card, { fill = cFill, edge = kind == "empty" and C.dimEdge or cEdge })
  if cAccent and kind ~= "empty" then
    local bar = card:CreateTexture(nil, "ARTWORK", nil, 3)
    bar:SetHeight(2)
    bar:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", card, "TOPRIGHT", -1, -1)
    ui.paint(bar, cAccent)
    card.topAccent = bar
  end
  if kind == "empty" then
    card.name = text(card, "heroName", 14, C.muted)
    card.name:SetPoint("BOTTOM", card, "CENTER", 0, 2)
    card.name:SetText("Empty Primary Slot")
    card.hint = text(card, "body", nil, C.muted)
    card.hint:SetPoint("TOP", card, "CENTER", 0, -4)
    card.hint:SetText("A trainer in any city can teach you one.")
    return card
  end
  local big = kind == "primary"
  local iconSz = big and 40 or 30
  card.icon = borderedIcon(card, iconSz, def.icon)
  local iconBtn = x.newFrame("Button", nil, card)
  if iconBtn then
    iconBtn:SetSize(iconSz, iconSz)
    try(iconBtn.SetFrameLevel, iconBtn, num(try(card.GetFrameLevel, card), 30) + 3)
    iconBtn:EnableMouse(true)
    try(iconBtn.RegisterForDrag, iconBtn, "LeftButton")
    local hl = iconBtn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    ui.paint(hl, { 1.00, 0.88, 0.42, 0.22 })
    iconBtn:SetScript("OnDragStart", function()
      if card.known and (card.dragSpellName or card.dragSpellId) then
        pickupProfSpell(card.dragSpellName, card.dragSpellId)
      end
    end)
    ui.tip(iconBtn, function() return def.name end, function()
      if not card.known then return "Not learned yet." end
      if card.dragSpellName or card.dragSpellId then
        return "Drag to an action bar to place " .. tostring(card.dragSpellName or def.name) .. "."
      end
      return def.hint or ""
    end)
    card.iconBtn = iconBtn
  end
  card.name = text(card, "heroName", big and 16 or 14, C.gold)
  card.rank = text(card, "body", nil, C.ivory)
  card.hint = text(card, "body", nil, C.muted)
  card.hint:SetText("")
  if not def.norank and kind ~= "class" then
    card.bar, card.fill, card.barText = BS.makeSkillCartouche(card, {
      key = def.key, w = 204, h = BAR_H, fontSize = 13, fillColor = barFill, baseLvl = w.level - 3, slate = true,
    })
    card.bar.auraTex:Hide() -- its glow is for the top of a window
  end
  for i, act in ipairs(def.acts) do card.acts[i] = makeAct(card, act, i) end
  return card
end

-- Its pieces for a card cw wide and ch high.
local function layCard(card, cw, ch)
  card:SetSize(cw, ch)
  if card.kind == "empty" then return end
  local pad, padY, btnH, shown = PAD, PAD_Y, BTN_H, {}
  local size = num(try(card.icon.GetWidth, card.icon), 30)
  for _, b in ipairs(card.acts) do if b.on then shown[#shown + 1] = b end end
  local _wr = card.rank:GetText()
  local _laySig = tostring(cw) .. ":" .. tostring(ch) .. ":" .. tostring(#shown) .. ":" .. ((_wr ~= nil and _wr ~= "") and "1" or "0") .. ":" .. ((card.bar and card.bar:IsShown()) and "1" or "0")
  if card._laySig == _laySig then return end
  card._laySig = _laySig
  if card.kind == "class" then -- one line: the icon, its name and rank, its buttons at the right
    card.icon:ClearAllPoints()
    card.icon:SetPoint("LEFT", card, "LEFT", pad + 2, 0)
    if card.iconBtn then
      card.iconBtn:ClearAllPoints()
      card.iconBtn:SetSize(size, size)
      card.iconBtn:SetPoint("LEFT", card, "LEFT", pad + 2, 0)
    end
    local bx, bw = -pad, 104
    for i = #shown, 1, -1 do
      shown[i]:SetSize(bw, btnH)
      shown[i]:ClearAllPoints()
      shown[i]:SetPoint("RIGHT", card, "RIGHT", bx, 0)
      bx = bx - bw - 8
    end
    local withRank = card.rank:GetText()
    withRank = withRank ~= nil and withRank ~= ""
    card.name:ClearAllPoints()
    card.name:SetPoint("LEFT", card.icon, "RIGHT", 12, withRank and 8 or 0)
    card.name:SetWidth(max(40, cw + bx - pad - size - 18))
    card.rank:ClearAllPoints()
    card.rank:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -4)
    return
  end
  card.icon:ClearAllPoints()
  card.icon:SetPoint("TOPLEFT", card, "TOPLEFT", pad + 2, -padY)
  if card.iconBtn then
    card.iconBtn:ClearAllPoints()
    card.iconBtn:SetSize(size, size)
    card.iconBtn:SetPoint("TOPLEFT", card, "TOPLEFT", pad + 2, -padY)
  end
  card.name:ClearAllPoints()
  card.name:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 12, card.kind == "primary" and -3 or 0)
  card.name:SetWidth(cw - pad * 2 - size - 16)
  card.rank:ClearAllPoints()
  card.rank:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -3)
  local innerW = cw - pad * 2
  local btnGap = card.kind == "secondary" and 6 or 8
  local bw = floor((innerW - btnGap) / 2)
  for i, b in ipairs(shown) do
    b:SetSize(bw, btnH)
    b:ClearAllPoints()
    b:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", pad + (i - 1) * (bw + btnGap), padY)
  end
  card.hint:ClearAllPoints()
  if card.bar and card.bar:IsShown() then
    -- midway between what's over and under it
    local top, bottom = padY + size, padY + btnH
    card.bar:ClearAllPoints()
    card.bar:SetSize(innerW, BAR_H)
    card.bar:SetPoint("TOP", card, "TOP", 0, -floor((top + ch - bottom - BAR_H) / 2 + 0.5))
  end
  card.hint:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", pad + 2, padY + 6)
end

-- What a card says of its skill now.
local function drawSkill(card, rank, most, name)
  if card.kind == "empty" then return end
  BS.setTextIf(card.name, name or card.def.name)
  if not rank then
    if card.bar then card.bar:Hide() end
    return
  end
  if card.bar then
    BS.setTextIf(card.rank, rankTitle(most))
    card.bar:Show()
    BS.setTextIf(card.barText, rank .. " / " .. most)
    BS.setBarProgress(card.bar, most > 0 and min(1, rank / most) or 0)
    BS.noteSkill(card.bar, rank)
  else
    BS.setTextIf(card.rank, rank .. " / " .. most)
  end
end

local function readSkill(def, skillSnap)
  if def.norank then return nil end
  local spec = BS.profTabSpec(def.key)
  return BS.skillRank(def.name, def.spell or (spec and spec.spell), def.line, skillSnap)
end

-- Whether the character has it: its skill, else a spell of its own (a client whose list is silent).
local function known(def, rank)
  if rank then return true end
  for _, act in ipairs(def.acts) do if actSpell(act) then return true end end
  return def.spell ~= nil and BS.knownSpell(def) ~= nil
end

function O.knowsKey(key)
  if type(key) ~= "string" or key == "" then return false end
  local k = string.lower(key)
  if k == "overview" then return true end
  local spec = BS.profTabSpec and BS.profTabSpec(k) or nil
  if spec and BS.knownSpell and BS.knownSpell(spec) then return true end
  local wantKey = (k == "smelting") and "mining" or k
  local function checkList(list)
    for _, def in ipairs(list or {}) do
      if def.key == wantKey or def.theme == k then
        local rank = readSkill(def)
        if known(def, rank) then return true end
      end
    end
    return false
  end
  if checkList(PRIMARY) or checkList(SECONDARY) then return true end
  local _, class = try(UnitClass, "player")
  if checkList(CLASS[class]) then return true end
  return false
end

-- ------------------------------------------------------------------ its layout --
local function cardFor(def, kind)
  local card = O.cards[def.key]
  if not card then
    card = makeCard(def, kind)
    O.cards[def.key] = card
  end
  return card
end

local function drawCard(card, isKnown, rank, most, name)
  if card.kind == "empty" then return end
  card.known = isKnown
  local n = 0
  card.dragSpellName, card.dragSpellId = nil, nil
  for _, b in ipairs(card.acts) do
    b.spellName = b.act.tacklebox and (BS.knownSpell({ name = "Fishing", spell = 7620 }) or "Fishing") or actSpell(b.act)
    b.on = isKnown and b.spellName ~= nil
    if b.on then
      n = n + 1
      if not card.dragSpellName then
        card.dragSpellName = b.spellName
        card.dragSpellId = b.act.tacklebox and 7620 or actSpellId(b.act)
      end
    end
  end
  if not (isKnown and rank) then BS.setTextIf(card.rank, "") end
  if isKnown and not card.dragSpellName and card.def.spell and card.def.key ~= "skinning" then
    card.dragSpellName = BS.knownSpell(card.def)
    card.dragSpellId = card.def.spell
  end
  drawSkill(card, isKnown and rank or nil, most, name)
  BS.setTextIf(card.hint, not isKnown and "Not learned yet" or (n == 0 and card.def.hint) or "")
  if card.kind ~= "class" and isKnown and not rank then BS.setTextIf(card.rank, "Learned") end
  if card._lastKnown ~= isKnown then
    card._lastKnown = isKnown
    try(card.icon.SetDesaturated, card.icon, not isKnown)
    card.icon:SetAlpha(isKnown and 1 or 0.55)
    card.icon.edge:SetAlpha(isKnown and 1 or 0.45)
    local c = isKnown and C.gold or C.muted
    BS.setColorIf(card.name, c[1], c[2], c[3])
    if card.topAccent then card.topAccent:SetAlpha(isKnown and 0.92 or 0.25) end
    BS.skinSlatePane(card, { edge = isKnown and (card.edgeColor or C.cardEdge) or C.dimEdge })
  end
end

local function paintActs(fight)
  for _, card in pairs(O.cards) do
    for _, b in ipairs(card.acts) do BS.setButtonStyle(b, b.look, not fight) end
  end
end

-- Reads every profession and lays the page out. In a fight only the numbers move: buttons are made, aimed and placed
-- once it's over.
function O.refresh()
  local w = O.window
  if not (w and w.frame:IsShown()) then return false end
  local skillSnap = BS.skillRankSnapshot and BS.skillRankSnapshot() or nil
  if inCombat() then
    w.dirty = true
    for _, card in pairs(O.cards) do
      if card:IsShown() and card.known then drawSkill(card, readSkill(card.def, skillSnap)) end
    end
    paintActs(true)
    return false
  end
  w.dirty = false
  local sections = { { id = "primary", title = "Primary Professions", list = {}, entries = {} }, { id = "secondary", title = "Secondary Professions", list = {}, entries = {} },
    { id = "class", title = "Class Professions", list = {}, entries = {} } }
  local sigParts = { (BS.isPlayerDead and BS.isPlayerDead()) and "D" or "A" }
  local function add(sec, def, always)
    local rank, most, name = readSkill(def, skillSnap)
    local has = known(def, rank)
    if has or always then
      local aSig = ""
      for _, act in ipairs(def.acts or {}) do
        local sp = act.tacklebox and (BS.knownSpell({ name = "Fishing", spell = 7620 }) or "Fishing") or actSpell(act)
        aSig = aSig .. ((has and sp) and tostring(sp) or "") .. ","
      end
      sigParts[#sigParts + 1] = sec.id .. ":" .. def.key .. ":" .. (has and "1" or "0") .. ":" .. tostring(rank or "") .. ":" .. tostring(most or "") .. ":" .. tostring(name or "") .. ":" .. aSig
      sec.entries[#sec.entries + 1] = { def = def, has = has, rank = rank, most = most, name = name }
    end
  end
  for _, def in ipairs(PRIMARY) do add(sections[1], def) end
  for _, def in ipairs(SECONDARY) do add(sections[2], def, true) end
  local _, class = try(UnitClass, "player")
  for _, def in ipairs(CLASS[class] or {}) do
    for _, act in ipairs(def.acts) do
      if actSpell(act) then add(sections[3], def) break end
    end
  end
  local sig = table.concat(sigParts, "|")
  if w._lastRefreshSig == sig then
    return true
  end
  w._lastRefreshSig = sig
  for _, sec in ipairs(sections) do
    for _, en in ipairs(sec.entries) do
      local card = cardFor(en.def, sec.id)
      if card then
        card._lastRank, card._lastMost, card._lastName = en.rank, en.most, en.name
        drawCard(card, en.has, en.rank, en.most, en.name)
        sec.list[#sec.list + 1] = card
      end
    end
  end
  for i = #sections[1].list + 1, 2 do
    sections[1].list[i] = cardFor({ key = "empty" .. i, acts = {} }, "empty")
  end



  local withClass = #sections[3].list > 0
  local shares = withClass and { 0.425, 0.385, 0.19 } or { 0.52, 0.48, 0 }
  local n = withClass and 3 or 2
  local bayChrome = HEAD_H + BAY_GAP_TOP + BAY_PAD_BOT
  local room = INNER_H - n * bayChrome - (n - 1) * SEC_GAP
  local bayInnerW = INNER_W - BAY_PAD_X * 2
  local cs = classBayStyle()
  local styles = { BAY_STYLES.primary, BAY_STYLES.secondary, cs }
  local y, shown = TOP, {}
  for i, sec in ipairs(sections) do
    local bay, head, st = w.bays[i], w.heads[i], styles[i]
    if #sec.list == 0 then
      if bay then bay:Hide() end
      head:Hide()
    else
      local cols, ch = max(#sec.list, 2), floor(room * shares[i])
      local bayH = bayChrome + ch
      if bay then
        BS.setPointIf(bay, "TOPLEFT", w.frame, "TOPLEFT", LEFT, y)
        BS.setSizeIf(bay, INNER_W, bayH)
        ui.paint(bay.bg, st.fill)
        for _, e in ipairs(bay.edges) do ui.paint(e, st.edge) end
        ui.paint(bay.spine, st.spine)
        bay:Show()
      end
      BS.setPointIf(head, "TOPLEFT", w.frame, "TOPLEFT", LEFT + 5, y - 1)
      BS.setSizeIf(head, INNER_W - 6, HEAD_H)
      ui.paint(head.bg, st.headBg)
      ui.paint(head.rule, st.rule)
      BS.setTexIf(head.icon, "Interface\\Icons\\" .. st.icon)
      BS.setTextIf(head.label, sec.title)
      BS.setColorIf(head.label, st.title[1], st.title[2], st.title[3])
      BS.setTextIf(head.sub, st.tag or "")
      BS.setColorIf(head.sub, st.sub[1], st.sub[2], st.sub[3])
      head:Show()
      local cardY = y - HEAD_H - BAY_GAP_TOP
      local cw = floor((bayInnerW - (cols - 1) * COL_GAP) / cols)
      for j, card in ipairs(sec.list) do
        shown[card] = true
        layCard(card, cw, ch)
        BS.setPointIf(card, "TOPLEFT", w.frame, "TOPLEFT", LEFT + BAY_PAD_X + (j - 1) * (cw + COL_GAP), cardY)
        card:Show()
        if card.bar and card.known then drawSkill(card, card._lastRank, card._lastMost, card._lastName) end -- at its bar's new width
        for _, b in ipairs(card.acts) do
          if b.on then
            aim(b)
            b:Show()
          else
            b:Hide()
          end
        end
      end
      y = y - bayH - SEC_GAP
    end
  end
  for _, card in pairs(O.cards) do if not shown[card] then card:Hide() end end
  paintActs(false)
  BS.syncSecureOverlays(w.frame)
  return true
end

-- ------------------------------------------------------------------ its window --
local function savedPlace(f)
  local s = type(FantasyForceDB) == "table" and type(FantasyForceDB.windows) == "table" and FantasyForceDB.windows[SAVE_KEY] or nil
  f:ClearAllPoints()
  if type(s) == "table" and type(s.point) == "string" then
    f:SetPoint(s.point, UIParent, s.relPoint or s.point, num(s.x, 0), num(s.y, 0))
  else
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end
end

-- Where the window it's opened from is, so the tabs stay under the mouse; else the shared profession panel spot.
local function place(f, from)
  if BS.placeProfWindow then
    BS.placeProfWindow(f, from, SAVE_KEY)
    return
  end
  local left, top = nil, nil
  if from and visible(from) then left, top = try(from.GetLeft, from), try(from.GetTop, from) end
  local k = left and num(try(from.GetEffectiveScale, from), 1) / max(0.01, num(try(f.GetEffectiveScale, f), 1))
  if not (left and top) then return savedPlace(f) end
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * k, top * k)
end

local function makeWindow()
  if O.window then return O.window end
  local f = x.newFrame("Frame", "FantasyForceProfOverview", UIParent)
  if not f then return nil end
  f:SetSize(WIN_W, WIN_H)
  f:Hide()
  try(f.SetFrameStrata, f, "MEDIUM") -- above Blizzard ProfessionsFrame children (level 60), below WorldMapFrame (HIGH/FULLSCREEN)
  try(f.SetFrameLevel, f, 60)
  try(f.SetClampedToScreen, f, true)
  try(f.SetDontSavePosition, f, true)
  f:SetMovable(true)
  f:EnableMouse(true)
  savedPlace(f)
  if ui.addDropShadow then ui.addDropShadow(f, { pad = 26, oy = -5, alpha = 0.66 }) end
  BS.paintProfSlateFrame(f, { key = "overview", overview = true })
  local w = { frame = f, bays = {}, heads = {}, level = num(try(f.GetFrameLevel, f), 28) }
  O.window = w

  local drag = x.newFrame("Frame", nil, f)
  drag:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  drag:SetPoint("TOPRIGHT", f, "TOPRIGHT", -124, 0)
  drag:SetHeight(62)
  drag:EnableMouse(true)
  drag:RegisterForDrag("LeftButton")
  drag:SetScript("OnDragStart", function() f:StartMoving() end)
  drag:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    BS.snapFrame(f)
    if BS.saveProfPos then BS.saveProfPos(f)
    elseif ui.saveWindow then pcall(ui.saveWindow, f, SAVE_KEY) end
  end)
  w.drag = drag

  w.icon = borderedIcon(f, 34, "INV_Misc_Book_09")
  w.subtitle = text(f, "body", 11, BS.SLATE.subText)
  w.subtitle:SetPoint("TOPLEFT", f, "TOPLEFT", 62, -36)
  w.subtitle:SetText("Profession Overview & Quick Actions")
  w.icon:SetPoint("LEFT", f, "TOPLEFT", 18, -31)
  w.title = text(f, "title", 18, BS.SLATE.titleText)
  w.title:SetPoint("TOPLEFT", f, "TOPLEFT", 62, -13)
  w.title:SetText("All Professions")

  local close = x.newFrame("Button", nil, f)
  if close then
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -18, -19)
    close:SetScript("OnClick", function() O.close() end)
    ui.tip(close, "Close", "Close All Professions.")
    BS.skinClose(close)
  end
  w.closeBtn = close
  w.blizzardBtn = BS.makeBlizzardIconBtn(f, {
    anchorTo = close, gap = -8, slate = true, style = BTN.chip, onClick = function() O.showBlizzardUI() end,
    tipTitle = "Blizzard UI", tipText = "Open the game's own professions book this time.",
  })

  for i = 1, 3 do
    local bay = x.newFrame("Frame", nil, f)
    bay:SetSize(INNER_W, 80)
    try(bay.SetFrameLevel, bay, w.level + 1)
    bay.shadow = bay:CreateTexture(nil, "BACKGROUND", nil, -2)
    bay.shadow:SetPoint("TOPLEFT", bay, "TOPLEFT", -2, 0)
    bay.shadow:SetPoint("BOTTOMRIGHT", bay, "BOTTOMRIGHT", 2, -4)
    ui.paint(bay.shadow, { 0.004, 0.006, 0.012, 0.78 })
    bay.bg = bay:CreateTexture(nil, "BACKGROUND", nil, 0)
    bay.bg:SetAllPoints()
    local function mkEdge(p1, p2, wPx, hPx)
      local t = bay:CreateTexture(nil, "BORDER", nil, 1)
      t:SetPoint(p1, bay, p1, 0, 0)
      t:SetPoint(p2, bay, p2, 0, 0)
      if wPx then t:SetWidth(wPx) end
      if hPx then t:SetHeight(hPx) end
      return t
    end
    bay.edges = {
      mkEdge("TOPLEFT", "TOPRIGHT", nil, 1),
      mkEdge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1),
      mkEdge("TOPLEFT", "BOTTOMLEFT", 1, nil),
      mkEdge("TOPRIGHT", "BOTTOMRIGHT", 1, nil),
    }
    bay.spine = bay:CreateTexture(nil, "ARTWORK", nil, 1)
    bay.spine:SetWidth(4)
    bay.spine:SetPoint("TOPLEFT", bay, "TOPLEFT", 1, -1)
    bay.spine:SetPoint("BOTTOMLEFT", bay, "BOTTOMLEFT", 1, 1)
    bay:Hide()
    w.bays[i] = bay

    local head = x.newFrame("Frame", nil, f)
    head:SetSize(INNER_W - 6, HEAD_H)
    try(head.SetFrameLevel, head, w.level + 2)
    head.bg = head:CreateTexture(nil, "BACKGROUND", nil, 1)
    head.bg:SetAllPoints()
    local topSheen = head:CreateTexture(nil, "ARTWORK", nil, 1)
    topSheen:SetHeight(1)
    topSheen:SetPoint("TOPLEFT", head, "TOPLEFT", 0, 0)
    topSheen:SetPoint("TOPRIGHT", head, "TOPRIGHT", 0, 0)
    ui.paint(topSheen, { 1.00, 1.00, 1.00, 0.08 })
    head.topSheen = topSheen
    head.icon = borderedIcon(head, 18, "Trade_BlackSmithing")
    head.icon:SetPoint("LEFT", head, "LEFT", 10, 0)
    head.label = text(head, "section", 15, C.gold, { outline = true, shadowX = 1, shadowY = -1, shadowA = 0.98 })
    head.label:SetPoint("LEFT", head.icon, "RIGHT", 9, 0)
    head.sub = text(head, "body", 12, C.muted, { shadowX = 1, shadowY = -1, shadowA = 0.94 })
    head.sub:SetJustifyH("RIGHT")
    head.sub:SetPoint("RIGHT", head, "RIGHT", -12, 0)
    local rule = head:CreateTexture(nil, "ARTWORK", nil, 2)
    rule:SetHeight(2)
    rule:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 0, 0)
    rule:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", 0, 0)
    head.rule = rule
    head:Hide()
    w.heads[i] = head
  end

  if ui.closeOnEscape then ui.closeOnEscape(f, true, function() O.close() end) end
  BS.addResizeGrip(f, "prof_overview", { offsetX = -10, offsetY = 10 })
  w.profTabs = BS.attachProfTabs(f, "overview", { offsetX = 0, startY = BS.PROF_TABS_Y, dragHandles = { drag }, legacyPosKey = SAVE_KEY, close = function() O.close(true) end, hide = function() O.close(true) end })
  return w
end

-- ------------------------------------------------------- the game's own windows --
local function closeTradeSkill()
  local T = type(C_TradeSkillUI) == "table" and C_TradeSkillUI or {}
  if type(T.CloseTradeSkill) == "function" then try(T.CloseTradeSkill) end
  if type(CloseTradeSkill) == "function" then try(CloseTradeSkill) end
end

local function gameFrame()
  for _, f in ipairs({ type(ProfessionsFrame) == "table" and ProfessionsFrame or false, type(TradeSkillFrame) == "table" and TradeSkillFrame or false }) do
    if visible(f) then return f end
  end
end

local function isSameSessionOpen(last)
  if not last or last == "overview" or last == "fishing" then return false end
  if last == "cooking" then
    local cook = ns.cookingUI
    return (cook and (cook.atCooking or (gameFrame() ~= nil and cook.isCookingOpen and cook.isCookingOpen()))) and true or false
  elseif last == "firstaid" then
    local aid = ns.firstAidUI
    return (aid and (aid.atFirstAid or (gameFrame() ~= nil and aid.isFirstAidOpen and aid.isFirstAidOpen()))) and true or false
  end
  if PS.session.open and PS.session.key == last then return true end
  if gameFrame() ~= nil then
    local prof = PS.currentProfession(false)
    local t = prof and PS.matchProfession(prof)
    if t and t.key == last then return true end
  end
  if visible(CraftFrame) then
    local prof, _, _, src = PS.currentProfession(true)
    local t = (src == "craft") and prof and PS.matchProfession(prof)
    if t and t.key == last then return true end
  end
  return false
end

local function openProfPanel(key)
  if key == "cooking" then
    if ns.cookingUI and ns.cookingUI.open then ns.cookingUI.open() end
  elseif key == "firstaid" then
    if ns.firstAidUI and ns.firstAidUI.open then ns.firstAidUI.open() end
  elseif key == "fishing" then
    if ns.fishingMode and ns.fishingMode.open then ns.fishingMode.open() end
  else
    PS.open(key)
  end
end

-- Any profession that's open, closed as its own window closes it.
local function closeSessions(keepKey)
  if PS.session.open and (not keepKey or PS.session.key ~= keepKey) then
    PS.closeSession(PS.session.key)
  elseif PS.isOpen() and (not keepKey or PS.activeKey() ~= keepKey) then
    PS.closeSession()
  end
  local cook, aid = ns.cookingUI, ns.firstAidUI
  if cook and (cook.atCooking or cook.isOpen()) and keepKey ~= "cooking" then cook.closeSession() end
  if aid and (aid.atFirstAid or aid.isOpen()) and keepKey ~= "firstaid" then aid.closeSession() end
  local keepLive = keepKey and isSameSessionOpen(keepKey)
  if gameFrame() and not keepLive then closeTradeSkill() end
  if visible(CraftFrame) and not keepLive and type(CloseCraft) == "function" then try(CloseCraft) end
end

-- What the game opened on its own with K: out of sight at once, then closed.
local put = {}
local function putAway(frame)
  if type(frame) == "table" and visible(frame) and BS.hideBlizzard(frame, "overview") then put[frame] = true end
end
-- all: the ones still up too. In a fight they wait until it's over.
local function giveBack(all)
  for frame in pairs(put) do
    if (all or not visible(frame)) and (BS.restoreBlizzard(frame, "overview") or not BS.isBlizzardHidden(frame, "overview")) then
      put[frame] = nil
    end
  end
end
local function dropAutoOpened(keepKey)
  local keepLive = keepKey and isSameSessionOpen(keepKey)
  if not keepLive then
    putAway(gameFrame())
    putAway(CraftFrame)
  end
  closeSessions(keepKey)
  giveBack()
end

-- The game's book, opened or closed without our K hook taking it.
local function toggleBook()
  O.bypass = true
  local A = ns.rpActions
  local ok = A and A.openProfessionsBook and A.openProfessionsBook()
  O.bypass = nil
  return ok and true or false
end

local function book() return type(ProfessionsBookFrame) == "table" and ProfessionsBookFrame or nil end

local bookClosedAt, bookWatched
local function watchBook()
  local b = book()
  if not b or bookWatched == b or type(b.HookScript) ~= "function" then return end
  bookWatched = b
  pcall(b.HookScript, b, "OnHide", function()
    if not O.bypass and O._blizzardBookOpen then
      bookClosedAt = try(GetTime)
    end
    O._blizzardBookOpen = false
    after(0, function() giveBack() end)
  end)
end

local function closeBook()
  local b = book()
  if not visible(b) then return end
  watchBook()
  putAway(b)
  O.bypass = true
  if type(HideUIPanel) == "function" then try(HideUIPanel, b) end
  if visible(b) then toggleBook() end
  O.bypass = nil
  giveBack()
end

-- --------------------------------------------------------------- open and close --
function O.isOpen() return O.window ~= nil and O.window.frame:IsShown() and true or false end

-- from: the window its tab was clicked on, which closes as this takes its place.
function O.open(from)
  if inCombat() then
    say("All Professions opens out of combat.")
    return false
  end
  O._blizzardBookOpen = false
  bookClosedAt = nil
  if BS.clearBlizzardWanted then BS.clearBlizzardWanted() end
  local w = makeWindow()
  if not w then return false end
  local was = O.isOpen()
  if not was then place(w.frame, from) end
  w.frame:Show()
  if BS.setLastProfPanel then BS.setLastProfPanel("overview") end
  O.refresh()
  if BS.closeOtherProfWindows then BS.closeOtherProfWindows(w.frame) end
  putAway(gameFrame())
  putAway(CraftFrame)
  closeSessions()
  closeBook()
  giveBack()
  BS.placeBackButton(O.backBtn, nil)
  if not was then
    BS.snapFrame(w.frame)
    BS.playPanelSound("overview", true)
  end
  after(0, function()
    if O.isOpen() and not inCombat() and BS.syncSecureOverlays then BS.syncSecureOverlays(w.frame) end
  end)
  return true
end

-- quiet: another window is taking its place, with a sound of its own.
function O.close(quiet)
  if not O.isOpen() then return false end
  O.window.frame:Hide()
  if not quiet then BS.playPanelSound("overview", false) end
  return true
end

local function placeBack(frame)
  if not frame then return end
  O.backBtn = O.backBtn or BS.makeBackButton("FantasyForceProfOverviewReopenIcon", "All Professions", function() O.open() end)
  BS.placeBackButton(O.backBtn, frame)
end

-- The game's own book this time, with "FF UI" over it. On a client that opens the last profession instead, over that.
function O.showBlizzardUI()
  if inCombat() then
    say("The professions book opens out of combat.")
    return false
  end
  O.close(true)
  BS.releaseProfessions()
  BS.wantBlizzard(2)
  giveBack(true)
  if not visible(book()) then toggleBook() end
  watchBook()
  O._blizzardBookOpen = visible(book()) and true or false
  placeBack(visible(book()) and book() or gameFrame())
  after(0.05, function()
    if BS.blizzardWanted() and not O.isOpen() then
      placeBack(visible(book()) and book() or gameFrame())
    end
  end)
  return true
end

-- ----------------------------------------------------------------------- the K key --
-- Runs after the game's own ToggleProfessionsBook, which K is bound to: nothing of it is replaced. In a fight, from the
-- pie or Blizzard UI, or with the game's own windows picked in the options, the game's book stays.
function O.onBookToggled()
  watchBook()
  if O.bypass or ns.ff._profBookBypass or inCombat() or gameWindowsWanted() then
    if ns.ff._profBookBypass and not O.bypass and visible(book()) then
      O._blizzardBookOpen = true
    end
    return
  end

  local openKey = (BS.activeProfPanel and BS.activeProfPanel())
    or (BS.takeProfSwitchedOut and BS.takeProfSwitchedOut())
    or (O.isOpen() and "overview" or nil)
  if openKey then
    bookClosedAt = nil
    O._blizzardBookOpen = false
    if BS.setLastProfPanel then BS.setLastProfPanel(openKey) end
    if BS.bumpProfGen then BS.bumpProfGen() end
    BS.holdProfessions(1.5)
    if O.isOpen() then O.close(openKey ~= "overview") end
    if ns.cookingUI and (ns.cookingUI.atCooking or ns.cookingUI.isOpen()) then ns.cookingUI.closeSession() end
    if ns.firstAidUI and (ns.firstAidUI.atFirstAid or ns.firstAidUI.isOpen()) then ns.firstAidUI.closeSession() end
    if ns.fishingMode and ns.fishingMode.hideTacklebox then
      local fmOpen = (ns.fishingMode.isOpen and ns.fishingMode.isOpen())
        or (ns.fishingMode.frame and visible(ns.fishingMode.frame))
      if fmOpen then ns.fishingMode.hideTacklebox() end
    end
    if PS.session.open or PS.isOpen() then PS.closeSession() end
    closeBook()
    dropAutoOpened()
    return
  end

  -- K closed the game's own book, which was explicitly opened from "Blizzard UI" or the pie: that's all it was for
  local closed = bookClosedAt ~= nil and bookClosedAt == try(GetTime) and not visible(book())
  bookClosedAt = nil
  if closed then return end

  local last = BS.getLastProfPanel and BS.getLastProfPanel() or nil
  if last and last ~= "overview" and O.knowsKey(last) then
    if BS.clearBlizzardWanted then BS.clearBlizzardWanted() end
    if last == "fishing" then
      if BS.bumpProfGen then BS.bumpProfGen() end
      BS.holdProfessions(1.5)
      closeBook()
      dropAutoOpened()
      if ns.fishingMode and ns.fishingMode.open then ns.fishingMode.open() end
      return
    end
    local alreadySame = isSameSessionOpen(last)
    if alreadySame then
      BS.holdProfessions(1.5, last)
      closeBook()
      if last == "cooking" then
        if ns.cookingUI then
          ns.cookingUI.atCooking = true
          ns.cookingUI.blizzardFallback = false
          local bf = gameFrame()
          if bf and ns.cookingUI.hideBlizzard then ns.cookingUI.hideBlizzard(bf) end
        end
      elseif last == "firstaid" then
        if ns.firstAidUI then
          ns.firstAidUI.atFirstAid = true
          ns.firstAidUI.blizzardFallback = false
          local bf = gameFrame()
          if bf and ns.firstAidUI.hideBlizzard then ns.firstAidUI.hideBlizzard(bf) end
        end
      else
        if not PS.session.open or PS.session.key ~= last then
          local _, _, _, src = PS.currentProfession(visible(CraftFrame) and not gameFrame())
          PS.session.open = true
          PS.session.key = last
          PS.session.api = src or (visible(CraftFrame) and "craft" or "classic")
          PS.session.blizzardFallback = false
        end
        local bf = PS.session.api == "craft" and (visible(CraftFrame) and CraftFrame or nil) or gameFrame()
        if bf and PS.hideBlizzard then PS.hideBlizzard(bf) end
      end
      openProfPanel(last)
      return
    end

    if BS.bumpProfGen then BS.bumpProfGen() end
    BS.holdProfessions(1.5, last)
    closeBook()
    dropAutoOpened(last)
    local skillLine = BS.PROF_SKILL_LINES and BS.PROF_SKILL_LINES[last] or nil
    local hasOpenTS = skillLine and type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.OpenTradeSkill) == "function"
    if hasOpenTS then
      pcall(C_TradeSkillUI.OpenTradeSkill, skillLine)
    end
    openProfPanel(last)
    return
  end

  if BS.bumpProfGen then BS.bumpProfGen() end
  BS.holdProfessions(1.5)
  putAway(gameFrame())
  O.open()
  giveBack()
end

local bookHooked
local function hookBook()
  if bookHooked or type(ToggleProfessionsBook) ~= "function" or type(hooksecurefunc) ~= "function" then return end
  bookHooked = pcall(hooksecurefunc, "ToggleProfessionsBook", function() pcall(O.onBookToggled) end)
end
hookBook()

local ev = x.newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_LOGIN", "ADDON_LOADED", "SKILL_LINES_CHANGED", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE",
    "CRAFT_SHOW", "CRAFT_CLOSE", "UNIT_SPELLCAST_SENT", "GLOBAL_MOUSE_DOWN" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event, arg1)
    pcall(function()
      if event == "PLAYER_LOGIN" or event == "ADDON_LOADED" then
        hookBook()
      elseif event == "SKILL_LINES_CHANGED" or event == "SPELLS_CHANGED" then
        O.refresh()
      elseif event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
        if O.isOpen() and not inCombat() and BS.syncSecureOverlays then BS.syncSecureOverlays(O.window.frame) end
      elseif event == "PLAYER_REGEN_DISABLED" then
        if O.window then O.window._lastRefreshSig = nil end
        paintActs(true)
      elseif event == "PLAYER_REGEN_ENABLED" then
        giveBack()
        if O.isOpen() then O.refresh() end
      elseif event == "UNIT_SPELLCAST_SENT" or event == "GLOBAL_MOUSE_DOWN" then
        -- a cast or a click of the player's since K: a profession it opens is asked for
        if (event == "GLOBAL_MOUSE_DOWN" or (not isSecret(arg1) and arg1 == "player")) and (BS.professionsHeld() or 0) > 0.05 then BS.releaseProfessions() end
      elseif event == "TRADE_SKILL_CLOSE" or event == "CRAFT_CLOSE" then
        after(0, function() giveBack() end)
      elseif BS.professionsHeld() then
        -- the last profession, opened by the game along with its book
        local keepKey = BS.professionsHeldKeep and BS.professionsHeldKeep() or nil
        dropAutoOpened(keepKey)
        after(0, function() -- its window can come up after this event
          if BS.professionsHeld() then dropAutoOpened(BS.professionsHeldKeep and BS.professionsHeldKeep() or nil) end
        end)
      elseif BS.blizzardWanted() then
        after(0.05, function()
          if not visible(book()) then placeBack(gameFrame()) end
        end)
      elseif O.isOpen() then
        after(0, function() O.close(true) end) -- it gives way to the profession just opened
      end
    end)
  end)
end
