-- FantasyForce Themed Quick Apply Popover (QuickApply.lua):
-- Crisp, Warcraft-themed 1-click Quick Apply popover when right-clicking target-item
-- consumables (Oils, Sharpening/Weightstones, Poisons, Armor Kits & Fishing Lures).
-- 100% combat-safe (ZERO SecureActionButtonTemplate children or anchors inside QA.frame;
-- all secure apply buttons float on UIParent via ns.btnSkin.attachSecureOverlay),
-- zero taint, zero UISpecialFrames, zero idle OnUpdate. Plain Lua 5.1.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx then return end

local ui, x = ns.ff.ui, ns.ffx
local try = ns.try
local num = x.num
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
local type, pairs, ipairs, pcall, tostring, tonumber = type, pairs, ipairs, pcall, tostring, tonumber

local QA = {}
ns.quickApply = QA

local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
local TEX_FRAME = MEDIA .. "BtnBevelFrame"
local TEX_FILL  = MEDIA .. "BtnFill"
local TEX_PILL  = MEDIA .. "BtnPillFrame"
local TEX_GLOW  = MEDIA .. "BtnHoverGlow"

local FONT_TITLE = "Fonts\\MORPHEUS.TTF"
local FONT_BODY  = "Fonts\\FRIZQT__.TTF"

local POPOVER_W = 296
local PAD_X     = 14
local CARD_W    = POPOVER_W - PAD_X * 2 -- 268px
local CARD_H    = 48
local CARD_GAP  = 6
local HEADER_H  = 54
local FOOTER_H  = 22
local MAX_CARDS = 4
local EDGE_PAD  = 16
local PENDING_WINDOW = 2.0
local FLASH_DUR        = 0.26
local FLASH_PEAK_ALPHA = 0.72
local ICON_GLOW_REST   = 0.55
local ICON_GLOW_PEAK   = 0.95

local function getBS()
  return ns.btnSkin
end

local function isSecret(v)
  if v == nil then return false end
  if type(ns.secret) == "function" then
    local ok, res = pcall(ns.secret, v)
    if ok and res then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, res = pcall(issecretvalue, v)
    if ok and res then return true end
  end
  return false
end

local function cleanNum(v)
  if isSecret(v) then return nil end
  return tonumber(v)
end

local function cleanStr(v)
  if isSecret(v) or type(v) ~= "string" then return nil end
  return v
end

local function cleanBool(v)
  if isSecret(v) then return false end
  return v and true or false
end

local function now()
  local t = try(GetTime)
  return cleanNum(t) or 0
end

local function inCombat()
  if type(InCombatLockdown) == "function" then
    local ok, res = pcall(InCombatLockdown)
    if ok and cleanBool(res) then return true end
  end
  return false
end

local function isTargeting()
  if type(SpellIsTargeting) == "function" then
    local ok, res = pcall(SpellIsTargeting)
    if ok and cleanBool(res) then return true end
  end
  return false
end

local function setFontSafe(fs, file, size, flags, fallbackFlags)
  if not (fs and type(fs.SetFont) == "function") then return end
  local ok, set = pcall(fs.SetFont, fs, file, size, flags or "")
  if (not ok or set == false) and fallbackFlags ~= nil then
    pcall(fs.SetFont, fs, file, size, fallbackFlags)
  end
  if type(fs.SetShadowOffset) == "function" then
    pcall(fs.SetShadowOffset, fs, 1, -1)
  end
  if type(fs.SetShadowColor) == "function" then
    pcall(fs.SetShadowColor, fs, 0.03, 0.02, 0.01, 0.94)
  end
end

local function paintSolid(tex, r, g, b, a)
  if not tex then return end
  if type(tex.SetColorTexture) == "function" then
    tex:SetColorTexture(r, g, b, a or 1)
  elseif ui and ui.paint then
    ui.paint(tex, { r, g, b, a or 1 })
  end
end

local function qualityRGB(q)
  local qn = cleanNum(q) or 1
  if type(ITEM_QUALITY_COLORS) == "table" and type(ITEM_QUALITY_COLORS[qn]) == "table" then
    local c = ITEM_QUALITY_COLORS[qn]
    return c.r or 1, c.g or 1, c.b or 1
  end
  if x and type(x.itemQualityColor) == "function" then
    local ok, r, g, b = pcall(x.itemQualityColor, qn)
    if ok and type(r) == "number" then return r, g, b end
  end
  return 1, 1, 1
end

-- ---------------------------------------------------------- Visual Themes --
QA.THEMES = {
  oil = {
    key        = "oil",
    title      = "Anoint Weapon",
    sound      = "enchanting",
    panelFill  = { 0.075, 0.065, 0.145, 0.97 },
    headerFill = { 0.125, 0.098, 0.245, 0.96 },
    edge       = { 0.92,  0.76,  0.34,  0.98 },
    accent     = { 0.62,  0.50,  0.98 },
    titleColor = { 1.00,  0.90,  0.56 },
    subColor   = { 0.86,  0.82,  1.00 },
    cardFill   = { 0.135, 0.105, 0.265, 0.98 },
    cardEdge   = { 0.86,  0.70,  0.34,  0.96 },
    plaqueFill = { 0.09,  0.075, 0.17,  0.96 },
    plaqueEdge = { 0.72,  0.58,  0.28,  0.94 },
    plaqueText = { 0.86,  0.82,  0.96 },
  },
  stone = {
    key        = "stone",
    title      = "Hone Weapon",
    sound      = "blacksmithing",
    panelFill  = { 0.088, 0.082, 0.084, 0.97 },
    headerFill = { 0.150, 0.128, 0.118, 0.96 },
    edge       = { 0.92,  0.52,  0.22,  0.98 },
    accent     = { 1.00,  0.58,  0.22 },
    titleColor = { 1.00,  0.84,  0.58 },
    subColor   = { 0.94,  0.88,  0.82 },
    cardFill   = { 0.155, 0.132, 0.126, 0.98 },
    cardEdge   = { 0.84,  0.48,  0.24,  0.96 },
    plaqueFill = { 0.105, 0.092, 0.090, 0.96 },
    plaqueEdge = { 0.70,  0.44,  0.24,  0.94 },
    plaqueText = { 0.92,  0.86,  0.78 },
  },
  poison = {
    key        = "poison",
    title      = "Coat Blade",
    sound      = "alchemy",
    panelFill  = { 0.055, 0.082, 0.062, 0.97 },
    headerFill = { 0.078, 0.140, 0.092, 0.96 },
    edge       = { 0.34,  0.86,  0.44,  0.98 },
    accent     = { 0.28,  0.94,  0.46 },
    titleColor = { 0.72,  1.00,  0.76 },
    subColor   = { 0.86,  0.96,  0.88 },
    cardFill   = { 0.082, 0.155, 0.098, 0.98 },
    cardEdge   = { 0.34,  0.80,  0.44,  0.96 },
    plaqueFill = { 0.062, 0.105, 0.072, 0.96 },
    plaqueEdge = { 0.28,  0.66,  0.38,  0.94 },
    plaqueText = { 0.80,  0.94,  0.82 },
  },
  kit = {
    key        = "kit",
    title      = "Reinforce Armor",
    sound      = "leatherworking",
    panelFill  = { 0.118, 0.082, 0.052, 0.97 },
    headerFill = { 0.190, 0.128, 0.076, 0.96 },
    edge       = { 0.86,  0.66,  0.34,  0.98 },
    accent     = { 0.92,  0.72,  0.36 },
    titleColor = { 1.00,  0.88,  0.60 },
    subColor   = { 0.96,  0.88,  0.74 },
    cardFill   = { 0.185, 0.122, 0.076, 0.98 },
    cardEdge   = { 0.82,  0.62,  0.32,  0.96 },
    plaqueFill = { 0.132, 0.092, 0.056, 0.96 },
    plaqueEdge = { 0.72,  0.54,  0.28,  0.94 },
    plaqueText = { 0.94,  0.86,  0.72 },
  },
  lure = {
    key        = "lure",
    title      = "Bait Pole",
    sound      = "fishing",
    panelFill  = { 0.048, 0.096, 0.118, 0.97 },
    headerFill = { 0.072, 0.158, 0.188, 0.96 },
    edge       = { 0.78,  0.68,  0.38,  0.98 },
    accent     = { 0.34,  0.84,  0.90 },
    titleColor = { 0.78,  0.96,  0.98 },
    subColor   = { 0.86,  0.95,  0.96 },
    cardFill   = { 0.076, 0.162, 0.194, 0.98 },
    cardEdge   = { 0.74,  0.64,  0.36,  0.96 },
    plaqueFill = { 0.056, 0.116, 0.142, 0.96 },
    plaqueEdge = { 0.64,  0.56,  0.34,  0.94 },
    plaqueText = { 0.82,  0.94,  0.96 },
  },
}

-- ---------------------------------------------------------- Classifier DB --
local ITEM_KIND = {
  -- Wizard & Mana Oils (+ Classic weapon oils)
  [20744] = "oil", -- Minor Wizard Oil
  [20746] = "oil", -- Lesser Wizard Oil
  [20750] = "oil", -- Wizard Oil
  [20749] = "oil", -- Brilliant Wizard Oil
  [22522] = "oil", -- Superior Wizard Oil
  [23123] = "oil", -- Blessed Wizard Oil
  [20745] = "oil", -- Minor Mana Oil
  [20747] = "oil", -- Lesser Mana Oil
  [20748] = "oil", -- Brilliant Mana Oil
  [22521] = "oil", -- Superior Mana Oil
  [3824]  = "oil", -- Shadow Oil
  [3829]  = "oil", -- Frost Oil

  -- Sharpening Stones
  [2862]  = "stone", -- Rough Sharpening Stone
  [2863]  = "stone", -- Coarse Sharpening Stone
  [2871]  = "stone", -- Heavy Sharpening Stone
  [7964]  = "stone", -- Solid Sharpening Stone
  [12404] = "stone", -- Dense Sharpening Stone
  [18262] = "stone", -- Elemental Sharpening Stone
  [23122] = "stone", -- Consecrated Sharpening Stone
  [23528] = "stone", -- Fel Sharpening Stone
  [23529] = "stone", -- Adamantite Sharpening Stone

  -- Weightstones
  [3239]  = "stone", -- Rough Weightstone
  [3240]  = "stone", -- Coarse Weightstone
  [3241]  = "stone", -- Heavy Weightstone
  [7965]  = "stone", -- Solid Weightstone
  [12643] = "stone", -- Dense Weightstone
  [28420] = "stone", -- Fel Weightstone
  [28421] = "stone", -- Adamantite Weightstone

  -- Rogue Poisons
  [6947]  = "poison", -- Instant Poison
  [6949]  = "poison", -- Instant Poison II
  [6950]  = "poison", -- Instant Poison III
  [8926]  = "poison", -- Instant Poison IV
  [8927]  = "poison", -- Instant Poison V
  [8928]  = "poison", -- Instant Poison VI
  [21927] = "poison", -- Instant Poison VII
  [2892]  = "poison", -- Deadly Poison
  [2893]  = "poison", -- Deadly Poison II
  [8984]  = "poison", -- Deadly Poison III
  [8985]  = "poison", -- Deadly Poison IV
  [20844] = "poison", -- Deadly Poison V
  [22053] = "poison", -- Deadly Poison VI
  [22054] = "poison", -- Deadly Poison VII
  [3775]  = "poison", -- Crippling Poison
  [3776]  = "poison", -- Crippling Poison II
  [5237]  = "poison", -- Mind-Numbing Poison
  [6951]  = "poison", -- Mind-Numbing Poison II
  [9186]  = "poison", -- Mind-Numbing Poison III
  [10918] = "poison", -- Wound Poison
  [10920] = "poison", -- Wound Poison II
  [10921] = "poison", -- Wound Poison III
  [10922] = "poison", -- Wound Poison IV
  [22055] = "poison", -- Wound Poison V
  [21835] = "poison", -- Anesthetic Poison

  -- Armor Kits
  [2304]  = "kit", -- Light Armor Kit
  [2313]  = "kit", -- Medium Armor Kit
  [4265]  = "kit", -- Heavy Armor Kit
  [8173]  = "kit", -- Thick Armor Kit
  [15564] = "kit", -- Rugged Armor Kit
  [18251] = "kit", -- Core Armor Kit
  [25650] = "kit", -- Knothide Armor Kit
  [25651] = "kit", -- Vindicator's Armor Kit
  [25652] = "kit", -- Magister's Armor Kit
  [34330] = "kit", -- Heavy Knothide Armor Kit

  -- Fishing Lures
  [6529]  = "lure", -- Shiny Bauble
  [6530]  = "lure", -- Nightcrawlers
  [6532]  = "lure", -- Bright Baubles
  [6533]  = "lure", -- Aquadynamic Fish Attractor
  [6811]  = "lure", -- Aquadynamic Fish Lens
  [7307]  = "lure", -- Flesh Eating Worm
  [34861] = "lure", -- Sharpened Fish Hook
}
QA.ITEM_KIND = ITEM_KIND

local STONE_SUBTYPE = {
  [2862]  = "bladed", [2863]  = "bladed", [2871]  = "bladed", [7964]  = "bladed",
  [12404] = "bladed", [18262] = "bladed", [23122] = "bladed", [23528] = "bladed", [23529] = "bladed",
  [3239]  = "blunt",  [3240]  = "blunt",  [3241]  = "blunt",  [7965]  = "blunt",
  [12643] = "blunt",  [28420] = "blunt",  [28421] = "blunt",
}

local FISHING_POLE_IDS = {
  [6256]  = true, [6365]  = true, [6366]  = true, [6367]  = true,
  [12225] = true, [19022] = true, [19970] = true, [25978] = true,
  [44050] = true, [45858] = true,
}

local BLADED_SUBCLASSES = {
  [0] = true,  -- One-Handed Axes
  [1] = true,  -- Two-Handed Axes
  [6] = true,  -- Polearms
  [7] = true,  -- One-Handed Swords
  [8] = true,  -- Two-Handed Swords
  [15] = true, -- Daggers
}

local BLUNT_SUBCLASSES = {
  [4] = true,  -- One-Handed Maces
  [5] = true,  -- Two-Handed Maces
  [10] = true, -- Staves
  [13] = true, -- Fist Weapons
}

local SLOT_NAMES = {
  [5]  = "Chest",
  [7]  = "Legs",
  [8]  = "Feet",
  [10] = "Hands",
  [16] = "Main Hand",
  [17] = "Off-Hand",
}
QA.SLOT_NAMES = SLOT_NAMES

local ARMOR_KIT_SLOTS = { 5, 7, 10, 8 }

local RECIPE_PREFIXES = {
  "^formula:", "^recipe:", "^plans:", "^pattern:", "^schematic:", "^design:", "^manual:",
}

local POISON_PATTERNS = {
  "instant poison",
  "deadly poison",
  "crippling poison",
  "mind%-numbing poison",
  "wound poison",
  "anesthetic poison",
}

local LURE_PATTERNS = {
  "fish attractor",
  "bauble",
  "nightcrawler",
  "fishing lure",
  "flesh eating worm",
  "sharpened fish hook",
  "fish lens",
}

local function resolveItemName(id)
  if not id then return nil end
  if type(C_Item) == "table" and type(C_Item.GetItemNameByID) == "function" then
    local n = cleanStr(try(C_Item.GetItemNameByID, id))
    if n and n ~= "" then return n end
  end
  local getInfo = (type(C_Item) == "table" and C_Item.GetItemInfo) or GetItemInfo
  if type(getInfo) == "function" then
    local n = cleanStr(try(getInfo, id))
    if n and n ~= "" then return n end
  end
  return nil
end

local function resolveItemIcon(id)
  if not id then return nil end
  if type(C_Item) == "table" and type(C_Item.GetItemIconByID) == "function" then
    local ic = try(C_Item.GetItemIconByID, id)
    if not isSecret(ic) and ic and ic ~= 0 and ic ~= "" then return ic end
  end
  if type(GetItemIcon) == "function" then
    local ic = try(GetItemIcon, id)
    if not isSecret(ic) and ic and ic ~= 0 and ic ~= "" then return ic end
  end
  local getInst = (type(C_Item) == "table" and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if type(getInst) == "function" then
    local _, _, _, _, ic = try(getInst, id)
    if not isSecret(ic) and ic and ic ~= 0 and ic ~= "" then return ic end
  end
  return nil
end

function QA.classify(itemID, name)
  local id = cleanNum(itemID)
  if id and ITEM_KIND[id] then
    return ITEM_KIND[id]
  end

  local rawName = cleanStr(name)
  if (not rawName or rawName == "") and id then
    rawName = resolveItemName(id)
  end
  if not rawName or rawName == "" then return nil end

  local lower = rawName:lower()
  for _, pat in ipairs(RECIPE_PREFIXES) do
    if lower:match(pat) then return nil end
  end

  if lower:find("mana oil", 1, true) or lower:find("wizard oil", 1, true) then
    return "oil"
  end

  if lower:find("sharpening stone", 1, true) or lower:find("weightstone", 1, true) then
    return "stone"
  end

  for _, pat in ipairs(POISON_PATTERNS) do
    if lower:find(pat) then return "poison" end
  end

  if lower:find("armor kit", 1, true) then
    return "kit"
  end

  for _, pat in ipairs(LURE_PATTERNS) do
    if lower:find(pat, 1, true) then return "lure" end
  end

  return nil
end

function QA.stoneType(itemID, name)
  local id = cleanNum(itemID)
  if id and STONE_SUBTYPE[id] then return STONE_SUBTYPE[id] end
  local rawName = cleanStr(name) or (id and resolveItemName(id))
  if not rawName then return nil end
  local lower = rawName:lower()
  if lower:find("sharpening stone", 1, true) then return "bladed" end
  if lower:find("weightstone", 1, true) then return "blunt" end
  return nil
end

-- ---------------------------------------------------------- Slot Inspector --
local function inspectEquippedSlot(slotID)
  local id = cleanNum(try(GetInventoryItemID, "player", slotID))
  local link = cleanStr(try(GetInventoryItemLink, "player", slotID))
  if not id and link then
    id = cleanNum(link:match("item:(%d+)"))
  end
  if not id then return nil end

  local itemType, itemSub, equipLoc, instIcon, classID, subclassID
  local getInst = (type(C_Item) == "table" and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if type(getInst) == "function" then
    local _, it, sub, eq, ic, cid, scid = try(getInst, id)
    itemType   = cleanStr(it)
    itemSub    = cleanStr(sub)
    equipLoc   = cleanStr(eq)
    instIcon   = (not isSecret(ic)) and ic or nil
    classID    = cleanNum(cid)
    subclassID = cleanNum(scid)
  end

  local name, quality, icon
  local getInfo = (type(C_Item) == "table" and C_Item.GetItemInfo) or GetItemInfo
  if type(getInfo) == "function" then
    local gn, gl, gq, _, _, gType, gSub, _, gEquip, gIcon = try(getInfo, id)
    name = cleanStr(gn)
    if not link then link = cleanStr(gl) end
    quality = cleanNum(gq)
    if (not itemType or itemType == "") then itemType = cleanStr(gType) end
    if (not itemSub or itemSub == "") then itemSub = cleanStr(gSub) end
    if (not equipLoc or equipLoc == "") then equipLoc = cleanStr(gEquip) end
    if not isSecret(gIcon) and gIcon then icon = gIcon end
  end

  if (not name or name == "") and link then
    name = cleanStr(link:match("%[(.-)%]"))
  end
  if not name or name == "" then
    name = resolveItemName(id) or (SLOT_NAMES[slotID] or ("Slot " .. tostring(slotID)))
  end

  if not quality then
    quality = cleanNum(try(GetInventoryItemQuality, "player", slotID)) or 1
  end

  local tex = try(GetInventoryItemTexture, "player", slotID)
  if not isSecret(tex) and tex and tex ~= 0 and tex ~= "" then
    icon = tex
  end
  if not icon then
    icon = instIcon or resolveItemIcon(id) or x.QUESTION_ICON
  end

  return {
    slot       = slotID,
    slotName   = SLOT_NAMES[slotID] or ("Slot " .. tostring(slotID)),
    itemID     = id,
    link       = link,
    name       = name,
    icon       = icon,
    quality    = quality,
    classID    = classID,
    subclassID = subclassID,
    itemType   = itemType or "",
    itemSub    = itemSub or "",
    equipLoc   = equipLoc or "",
  }
end

local function isOffHandWeapon(info)
  if not info then return false end
  if info.classID == 2 then return true end
  if info.classID ~= nil and info.classID ~= 2 then return false end
  if info.equipLoc == "INVTYPE_SHIELD" or info.equipLoc == "INVTYPE_HOLDABLE" then
    return false
  end
  if info.equipLoc == "INVTYPE_WEAPON" or info.equipLoc == "INVTYPE_WEAPONOFFHAND" then
    return true
  end
  local t = info.itemType:lower()
  if t == "weapon" then return true end
  if t ~= "" and t ~= "weapon" then return false end
  return false
end

local function weaponEdgeKind(info)
  if not info then return nil end
  if info.subclassID ~= nil then
    if BLADED_SUBCLASSES[info.subclassID] then return "bladed" end
    if BLUNT_SUBCLASSES[info.subclassID] then return "blunt" end
  end
  local sub = (info.itemSub or ""):lower()
  if sub ~= "" then
    if sub:find("sword", 1, true) or sub:find("axe", 1, true) or sub:find("dagger", 1, true) or sub:find("polearm", 1, true) then
      return "bladed"
    end
    if sub:find("mace", 1, true) or sub:find("stave", 1, true) or sub:find("staff", 1, true) or sub:find("fist", 1, true) then
      return "blunt"
    end
  end
  return nil
end

local function classifyFishingPole(info)
  if not info then return "none" end
  if FISHING_POLE_IDS[info.itemID] then return "pole" end
  if info.subclassID == 20 then return "pole" end
  local sub = (info.itemSub or ""):lower()
  if sub:find("fishing", 1, true) then return "pole" end
  local nm = (info.name or ""):lower()
  if nm:find("fishing pole", 1, true) then return "pole" end
  if info.subclassID ~= nil or sub ~= "" or (info.classID ~= nil and info.classID ~= 2) then
    return "other"
  end
  return "unknown"
end

local function isWeaponEnchantable(info)
  if not info then return false end
  if info.classID ~= nil and info.classID ~= 2 then return false end
  if info.subclassID == 20 or info.subclassID == 14 then return false end
  if classifyFishingPole(info) == "pole" then return false end
  return true
end

function QA.targetSlots(kind, itemID, name)
  local out = {}
  if kind == "oil" or kind == "poison" then
    local mh = inspectEquippedSlot(16)
    if isWeaponEnchantable(mh) then
      out[#out + 1] = mh
    end
    local oh = inspectEquippedSlot(17)
    if oh and isOffHandWeapon(oh) and isWeaponEnchantable(oh) then
      out[#out + 1] = oh
    end
  elseif kind == "stone" then
    local wantEdge = QA.stoneType(itemID, name)
    local candidates = {}
    local mh = inspectEquippedSlot(16)
    if isWeaponEnchantable(mh) then
      candidates[#candidates + 1] = mh
    end
    local oh = inspectEquippedSlot(17)
    if oh and isOffHandWeapon(oh) and isWeaponEnchantable(oh) then
      candidates[#candidates + 1] = oh
    end
    for _, info in ipairs(candidates) do
      if not wantEdge then
        out[#out + 1] = info
      else
        local edge = weaponEdgeKind(info)
        if edge == nil or edge == wantEdge then
          out[#out + 1] = info
        end
      end
    end
  elseif kind == "kit" then
    for _, slotID in ipairs(ARMOR_KIT_SLOTS) do
      local info = inspectEquippedSlot(slotID)
      if info then out[#out + 1] = info end
    end
  elseif kind == "lure" then
    local mh = inspectEquippedSlot(16)
    local poleState = classifyFishingPole(mh)
    if mh and (poleState == "pole" or poleState == "unknown") then
      out[#out + 1] = mh
    end
  end
  return out
end

-- ---------------------------------------------------------- Enchant Readout --
local CHARGE_POISON_ENCHANT_IDS = {
  [323] = true, [324] = true, [325] = true, [623] = true, [624] = true, [625] = true, [2641] = true,
  [7] = true, [8] = true, [626] = true, [627] = true, [2630] = true, [2642] = true, [2643] = true,
  [703] = true, [704] = true, [705] = true, [706] = true, [2644] = true,
}

local function tooltipShowsDepletedCharges(slotID)
  if not slotID or type(C_TooltipInfo) ~= "table" or type(C_TooltipInfo.GetInventoryItem) ~= "function" then
    return false
  end
  local data = try(C_TooltipInfo.GetInventoryItem, "player", slotID)
  if isSecret(data) or type(data) ~= "table" or isSecret(data.lines) or type(data.lines) ~= "table" then
    return false
  end
  for _, line in ipairs(data.lines) do
    if type(line) == "table" and not isSecret(line) then
      local txt = cleanStr(line.leftText)
      if txt ~= "" then
        local lo = txt:lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        if lo:find("%(%s*0%s+charges?%s*%)") or lo:find("^%s*0%s+charges?%s*$") then
          return true
        end
        if (lo:find("instant poison", 1, true) or lo:find("deadly poison", 1, true) or lo:find("wound poison", 1, true))
          and not lo:find("%(%s*[1-9]%d*%s+charges?%s*%)") then
          return true
        end
      end
    end
  end
  return false
end

function QA.formatWeaponEnchant(has, expMs, charges, enchantID, slotID)
  if not cleanBool(has) then
    return "No weapon buff", false, false
  end
  local ms = cleanNum(expMs) or 0
  local ch = floor(cleanNum(charges) or 0)
  if ms <= 0 and ch <= 0 then
    return "No weapon buff", false, false
  end
  local timeStr = ""
  local isLow = false
  if ms > 0 then
    if ms >= 60000 then
      timeStr = tostring(ceil(ms / 60000)) .. "m left"
    else
      timeStr = tostring(max(1, ceil(ms / 1000))) .. "s left"
    end
    if ms < 300000 then isLow = true end
  end
  local eid = cleanNum(enchantID)
  if ch <= 0 and ((eid and CHARGE_POISON_ENCHANT_IDS[eid]) or (slotID and tooltipShowsDepletedCharges(slotID))) then
    if timeStr ~= "" then
      return "No charges \194\183 " .. timeStr, false, true
    end
    return "No charges", false, true
  end
  local chStr = ""
  if ch == 1 then
    chStr = " (1 charge)"
  elseif ch > 1 then
    chStr = " (" .. tostring(ch) .. " charges)"
  end
  if timeStr ~= "" then
    return "Active \194\183 " .. timeStr .. chStr, true, isLow
  end
  return "Active" .. chStr, true, isLow
end

local function readWeaponEnchants()
  if type(GetWeaponEnchantInfo) ~= "function" then
    return false, 0, 0, nil, false, 0, 0, nil
  end
  local hasMH, mhExp, mhCh, mhId, hasOH, ohExp, ohCh, ohId = try(GetWeaponEnchantInfo)
  return cleanBool(hasMH), cleanNum(mhExp) or 0, cleanNum(mhCh) or 0, cleanNum(mhId),
         cleanBool(hasOH), cleanNum(ohExp) or 0, cleanNum(ohCh) or 0, cleanNum(ohId)
end

-- ---------------------------------------------------------- Macro Builder --
local function buildApplyMacro(item, slotID, targetingNow)
  if not slotID then return "" end
  if targetingNow then
    return "/use " .. tostring(slotID)
  end
  if item and item.itemID then
    return "/use item:" .. tostring(item.itemID) .. "\n/use " .. tostring(slotID)
  end
  if item and item.bag ~= nil and item.slot ~= nil then
    return "/use " .. tostring(item.bag) .. " " .. tostring(item.slot) .. "\n/use " .. tostring(slotID)
  end
  return "/use " .. tostring(slotID)
end

-- ---------------------------------------------------------- UI Builder --
local function makeSlotCard(win, idx, headerDrag)
  local BS = getBS()
  local card = x.newFrame("Button", nil, win)
  card:SetSize(CARD_W, CARD_H)
  card:EnableMouse(true)
  card:Hide()

  -- Framed 34x34 equipped item icon
  local iconFrame = x.newFrame("Frame", nil, card)
  iconFrame:SetSize(36, 36)
  iconFrame:SetPoint("LEFT", card, "LEFT", 8, 0)
  iconFrame:EnableMouse(false)

  local iconBorder = iconFrame:CreateTexture(nil, "BORDER", nil, 1)
  iconBorder:SetAllPoints(iconFrame)
  paintSolid(iconBorder, 0.72, 0.58, 0.30, 0.92)

  local iconBg = iconFrame:CreateTexture(nil, "ARTWORK", nil, 0)
  iconBg:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", 1, -1)
  iconBg:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -1, 1)
  paintSolid(iconBg, 0.04, 0.03, 0.03, 0.98)

  local iconTex = iconFrame:CreateTexture(nil, "ARTWORK", nil, 2)
  iconTex:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", 1, -1)
  iconTex:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -1, 1)
  iconTex:SetTexCoord(0.07, 0.93, 0.07, 0.93)

  local slotLabel = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  slotLabel:SetPoint("TOPRIGHT", card, "TOPRIGHT", -10, -8)
  setFontSafe(slotLabel, FONT_BODY, 10, "SLUG", "")
  slotLabel:SetJustifyH("RIGHT")
  slotLabel:SetTextColor(0.86, 0.78, 0.60)

  local nameText = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  nameText:SetPoint("TOPLEFT", iconFrame, "TOPRIGHT", 10, -1)
  nameText:SetPoint("RIGHT", slotLabel, "LEFT", -6, 0)
  setFontSafe(nameText, FONT_BODY, 12, "SLUG", "")
  nameText:SetJustifyH("LEFT")
  nameText:SetWordWrap(false)

  local statusText = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  statusText:SetPoint("BOTTOMLEFT", iconFrame, "BOTTOMRIGHT", 10, 2)
  statusText:SetPoint("RIGHT", card, "RIGHT", -10, 0)
  setFontSafe(statusText, FONT_BODY, 10, "SLUG", "")
  statusText:SetJustifyH("LEFT")
  statusText:SetWordWrap(false)

  card.iconFrame  = iconFrame
  card.iconBorder = iconBorder
  card.iconTex    = iconTex
  card.slotLabel  = slotLabel
  card.nameText   = nameText
  card.statusText = statusText
  card.labelText  = nameText

  if BS and BS.skinButton then
    BS.skinButton(card, {
      kind   = "button",
      fill   = QA.THEMES.oil.cardFill,
      edge   = QA.THEMES.oil.cardEdge,
      label  = nameText,
      labels = { nameText, slotLabel, statusText },
      icon   = iconTex,
    })
  else
    local fbBg = card:CreateTexture(nil, "BACKGROUND", nil, -6)
    fbBg:SetAllPoints(card)
    paintSolid(fbBg, 0.14, 0.11, 0.22, 0.96)
    card.fallbackBg = fbBg
  end

  -- Hover tooltip (forwarded transparently by UIParent secure overlay!)
  card:SetScript("OnEnter", function(self)
    if not (self.slotID and GameTooltip) then return end
    try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_RIGHT")
    try(GameTooltip.SetInventoryItem, GameTooltip, "player", self.slotID)
    local cur = QA.current
    if cur and cur.name and cur.name ~= "" then
      local th = QA.THEMES[cur.kind] or QA.THEMES.oil
      local ac = th.accent or { 1.0, 0.88, 0.50 }
      try(GameTooltip.AddLine, GameTooltip, " ")
      try(GameTooltip.AddLine, GameTooltip, "Click to apply " .. cur.name, ac[1], ac[2], ac[3])
    end
    try(GameTooltip.Show, GameTooltip)
  end)
  card:SetScript("OnLeave", function()
    if x and type(x.hideTooltip) == "function" then
      x.hideTooltip()
    elseif GameTooltip then
      try(GameTooltip.Hide, GameTooltip)
    end
  end)

  -- Attach combat-safe UIParent secure overlay (ZERO secure children inside QA.frame!)
  if BS and BS.attachSecureOverlay then
    BS.attachSecureOverlay(win, card, "FantasyForceQuickApplySlot_" .. tostring(idx), {
      clicks = "AnyUp",
      attrs  = { type = "macro", macrotext = "" },
      clearMacroOnCombat = true,
      dragHandles = { headerDrag },
      shouldShow = function()
        return card.slotID ~= nil
      end,
      preClick = function(ov, _, down)
        if down or inCombat() then return end
        if QA.current and QA.current.preview then
          try(ov.SetAttribute, ov, "macrotext", "")
          return
        end
        local slotID = card.slotID
        if not slotID then return end
        local macro = buildApplyMacro(QA.current, slotID, isTargeting())
        try(ov.SetAttribute, ov, "type", "macro")
        try(ov.SetAttribute, ov, "macrotext", macro)
      end,
      postClick = function(_, _, down)
        if down then return end
        QA.close()
      end,
      onCombatClick = function()
        QA.close()
      end,
    })
  end

  return card
end

-- ---------------------------------------------------------- Open Flash --
local function applyFlashAlpha(win, intensity)
  if not win then return end
  local k = max(0, min(1, intensity or 0))
  if k > 0.005 then
    if win.openFlash then
      win.openFlash:SetAlpha(FLASH_PEAK_ALPHA * k)
      win.openFlash:Show()
    end
    if win.openFlashEdges then
      local ea = 0.85 * k
      for _, edge in ipairs(win.openFlashEdges) do
        edge:SetAlpha(ea)
        edge:Show()
      end
    end
    if win.iconGlow then
      win.iconGlow:SetAlpha(ICON_GLOW_REST + (ICON_GLOW_PEAK - ICON_GLOW_REST) * k)
    end
  else
    if win.openFlash then
      win.openFlash:SetAlpha(0)
      win.openFlash:Hide()
    end
    if win.openFlashEdges then
      for _, edge in ipairs(win.openFlashEdges) do
        edge:SetAlpha(0)
        edge:Hide()
      end
    end
    if win.iconGlow then
      win.iconGlow:SetAlpha(ICON_GLOW_REST)
    end
  end
end

local function tintOpenFlash(win, theme)
  if not (win and theme) then return end
  local ed = theme.edge or QA.THEMES.oil.edge
  local ac = theme.accent or QA.THEMES.oil.accent
  if win.openFlash then
    local fr = min(1, (ed[1] * 0.55 + ac[1] * 0.45) * 1.08 + 0.06)
    local fg = min(1, (ed[2] * 0.55 + ac[2] * 0.45) * 1.08 + 0.06)
    local fb = min(1, (ed[3] * 0.55 + ac[3] * 0.45) * 1.08 + 0.06)
    win.openFlash:SetVertexColor(fr, fg, fb)
  end
  if win.openFlashEdges then
    local er = min(1, ed[1] * 1.12 + 0.10)
    local eg = min(1, ed[2] * 1.12 + 0.10)
    local eb = min(1, ed[3] * 1.12 + 0.10)
    for _, edge in ipairs(win.openFlashEdges) do
      paintSolid(edge, er, eg, eb, 1)
    end
  end
end

local function stopOpenFlash(win)
  if not win then return end
  local st = win._flashState
  if st then
    st.active = false
    st.t = 0
    st.seq = (st.seq or 0) + 1
  end
  if win._flashDriver then
    win._flashDriver:SetScript("OnUpdate", nil)
  end
  applyFlashAlpha(win, 0)
end

local function playOpenFlash(win, theme)
  if not win then return end
  if theme then
    tintOpenFlash(win, theme)
  end
  local st = win._flashState
  if not st then
    st = { active = false, t = 0, dur = FLASH_DUR, seq = 0 }
    win._flashState = st
  end
  st.active = true
  st.t = 0
  st.dur = FLASH_DUR
  st.seq = (st.seq or 0) + 1
  local seq = st.seq

  applyFlashAlpha(win, 1)

  if win._flashDriver then
    win._flashDriver:SetScript("OnUpdate", function(_, dt)
      if not st.active or not win:IsShown() then
        stopOpenFlash(win)
        return
      end
      local step = min(max(cleanNum(dt) or 0, 0), 0.05)
      st.t = st.t + step
      if st.t >= st.dur then
        stopOpenFlash(win)
        return
      end
      local rem = 1 - (st.t / st.dur)
      applyFlashAlpha(win, rem * rem)
    end)
  end

  local function onSafetySettle()
    if st.active and st.seq == seq then
      stopOpenFlash(win)
    end
  end
  if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
    pcall(C_Timer.After, FLASH_DUR + 0.04, onSafetySettle)
  elseif type(ns.after) == "function" then
    ns.after(FLASH_DUR + 0.04, onSafetySettle)
  end
end

function QA.makeFrame()
  if QA.frame then return QA.frame end
  local BS = getBS()

  local win = x.newFrame("Frame", "FantasyForceQuickApplyFrame", UIParent)
  win:SetSize(POPOVER_W, 160)
  win:SetFrameStrata("DIALOG")
  win:SetClampedToScreen(true)
  win:SetMovable(true)
  win:EnableMouse(true)
  win:Hide()

  -- Soft drop shadow + painted beveled fill + 9-slice metallic perimeter
  local shadow = win:CreateTexture(nil, "BACKGROUND", nil, -8)
  shadow:SetPoint("TOPLEFT", win, "TOPLEFT", -3, 2)
  shadow:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", 4, -5)
  paintSolid(shadow, 0.01, 0.008, 0.006, 0.72)

  local panelBg = win:CreateTexture(nil, "BACKGROUND", nil, -6)
  panelBg:SetPoint("TOPLEFT", win, "TOPLEFT", 3, -3)
  panelBg:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -3, 3)
  panelBg:SetTexture(TEX_FILL)
  panelBg:SetVertexColor(0.075, 0.065, 0.145, 0.97)

  local panelSlice
  if BS and BS.makeNineSlice then
    panelSlice = BS.makeNineSlice(
      win, TEX_FRAME, "BORDER", 2,
      20 / 128, 108 / 128, 20 / 64, 44 / 64,
      10, 10, true
    )
  else
    local fbBorder = win:CreateTexture(nil, "BACKGROUND", nil, -7)
    fbBorder:SetAllPoints(win)
    paintSolid(fbBorder, 0.76, 0.62, 0.30, 0.95)
    win.fallbackBorder = fbBorder
  end

  -- Header band + draggable bar
  local headerBg = win:CreateTexture(nil, "BACKGROUND", nil, -4)
  headerBg:SetPoint("TOPLEFT", win, "TOPLEFT", 6, -6)
  headerBg:SetPoint("TOPRIGHT", win, "TOPRIGHT", -6, -6)
  headerBg:SetHeight(HEADER_H + 4)
  headerBg:SetTexture(TEX_FILL)
  headerBg:SetVertexColor(0.125, 0.098, 0.245, 0.96)

  local headerRule = win:CreateTexture(nil, "ARTWORK", nil, 1)
  headerRule:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -(HEADER_H + 10))
  headerRule:SetPoint("TOPRIGHT", win, "TOPRIGHT", -10, -(HEADER_H + 10))
  headerRule:SetHeight(1)
  paintSolid(headerRule, 0.92, 0.76, 0.34, 0.55)

  local headerDrag = x.newFrame("Frame", nil, win)
  headerDrag:SetPoint("TOPLEFT", win, "TOPLEFT", 6, -6)
  headerDrag:SetPoint("TOPRIGHT", win, "TOPRIGHT", -34, -6)
  headerDrag:SetHeight(HEADER_H + 4)
  headerDrag:EnableMouse(true)
  headerDrag:RegisterForDrag("LeftButton")
  headerDrag:SetScript("OnDragStart", function()
    try(win.StartMoving, win)
  end)
  headerDrag:SetScript("OnDragStop", function()
    try(win.StopMovingOrSizing, win)
    local b = getBS()
    if b and b.syncSecureOverlays then pcall(b.syncSecureOverlays, win) end
  end)

  -- Glowing bordered consumable icon in header
  local iconGlow = win:CreateTexture(nil, "ARTWORK", nil, 0)
  iconGlow:SetSize(52, 52)
  iconGlow:SetPoint("CENTER", win, "TOPLEFT", PAD_X + 18, -36)
  iconGlow:SetTexture(TEX_GLOW)
  try(iconGlow.SetBlendMode, iconGlow, "ADD")
  iconGlow:SetVertexColor(0.62, 0.50, 0.98)
  iconGlow:SetAlpha(0.55)

  local iconBox = x.newFrame("Frame", nil, win)
  iconBox:SetSize(36, 36)
  iconBox:SetPoint("TOPLEFT", win, "TOPLEFT", PAD_X, -18)
  iconBox:EnableMouse(false)

  local iconEdge = iconBox:CreateTexture(nil, "BORDER", nil, 1)
  iconEdge:SetAllPoints(iconBox)
  paintSolid(iconEdge, 0.92, 0.76, 0.34, 0.98)

  local headerIcon = iconBox:CreateTexture(nil, "ARTWORK", nil, 2)
  headerIcon:SetPoint("TOPLEFT", iconBox, "TOPLEFT", 2, -2)
  headerIcon:SetPoint("BOTTOMRIGHT", iconBox, "BOTTOMRIGHT", -2, 2)
  headerIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

  -- Header title (MORPHEUS) & consumable name (FRIZQT)
  local titleText = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  titleText:SetPoint("TOPLEFT", iconBox, "TOPRIGHT", 10, 1)
  titleText:SetPoint("RIGHT", win, "RIGHT", -36, 0)
  setFontSafe(titleText, FONT_TITLE, 15, "OUTLINE, SLUG", "OUTLINE")
  titleText:SetJustifyH("LEFT")
  titleText:SetWordWrap(false)

  local itemText = win:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  itemText:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -2)
  itemText:SetPoint("RIGHT", win, "RIGHT", -36, 0)
  setFontSafe(itemText, FONT_BODY, 12, "SLUG", "")
  itemText:SetJustifyH("LEFT")
  itemText:SetWordWrap(false)

  -- Sculpted close button
  local closeBtn = x.newFrame("Button", nil, win)
  closeBtn:SetSize(22, 22)
  closeBtn:SetPoint("TOPRIGHT", win, "TOPRIGHT", -10, -10)
  closeBtn:EnableMouse(true)
  local closeLbl = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  closeLbl:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
  closeLbl:SetText("X")
  closeBtn.labelText = closeLbl
  if BS and BS.skinClose then
    BS.skinClose(closeBtn)
  end
  closeBtn:SetScript("OnClick", function()
    QA.close()
  end)

  -- 4 reusable tactile slot cards (each backed by a UIParent secure overlay)
  local slotCards = {}
  for i = 1, MAX_CARDS do
    slotCards[i] = makeSlotCard(win, i, headerDrag)
  end

  -- Single non-secure cue card (e.g., "Equip a Fishing Pole first") — ZERO secure overlay!
  local cueCard = x.newFrame("Frame", nil, win)
  cueCard:SetSize(CARD_W, CARD_H)
  cueCard:SetPoint("TOPLEFT", win, "TOPLEFT", PAD_X, -(HEADER_H + 18))
  cueCard:Hide()
  local cueLabel = cueCard:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  cueLabel:SetPoint("CENTER", cueCard, "CENTER", 0, 0)
  setFontSafe(cueLabel, FONT_BODY, 12, "SLUG", "")
  cueLabel:SetJustifyH("CENTER")
  cueCard.label = cueLabel
  if BS and BS.skinPlaque then
    BS.skinPlaque(cueCard, {
      fill       = QA.THEMES.lure.plaqueFill,
      edge       = QA.THEMES.lure.plaqueEdge,
      text       = QA.THEMES.lure.plaqueText,
      label      = cueLabel,
      fixedWidth = true,
    })
  else
    local fbCue = cueCard:CreateTexture(nil, "BACKGROUND", nil, -6)
    fbCue:SetAllPoints(cueCard)
    paintSolid(fbCue, 0.08, 0.12, 0.14, 0.94)
  end

  -- Footer subtle hint plaque
  local footer = x.newFrame("Frame", nil, win)
  footer:SetSize(CARD_W, FOOTER_H)
  footer:SetPoint("BOTTOM", win, "BOTTOM", 0, 10)
  local footerText = footer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  footerText:SetPoint("CENTER", footer, "CENTER", 0, 0)
  setFontSafe(footerText, FONT_BODY, 10, "SLUG", "")
  footerText:SetText("Click a slot to apply \194\183 Esc to cancel")
  footer.label = footerText
  if BS and BS.skinPlaque then
    BS.skinPlaque(footer, {
      fill       = QA.THEMES.oil.plaqueFill,
      edge       = QA.THEMES.oil.plaqueEdge,
      text       = QA.THEMES.oil.plaqueText,
      label      = footerText,
      fixedWidth = true,
      shadow     = false,
    })
  end

  -- Additive open flash overlay (full-panel glow + crisp 2px border glint, zero motion/scale)
  local openFlash = win:CreateTexture(nil, "OVERLAY", nil, 6)
  openFlash:SetPoint("TOPLEFT", win, "TOPLEFT", 2, -2)
  openFlash:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -2, 2)
  openFlash:SetTexture(TEX_GLOW)
  try(openFlash.SetBlendMode, openFlash, "ADD")
  openFlash:SetVertexColor(0.92, 0.76, 0.34)
  openFlash:SetAlpha(0)
  openFlash:Hide()

  local function mkFlashEdge()
    local tex = win:CreateTexture(nil, "OVERLAY", nil, 7)
    try(tex.SetBlendMode, tex, "ADD")
    paintSolid(tex, 0.96, 0.84, 0.48, 1)
    tex:SetAlpha(0)
    tex:Hide()
    return tex
  end
  local flashTop = mkFlashEdge()
  flashTop:SetPoint("TOPLEFT", win, "TOPLEFT", 2, -2)
  flashTop:SetPoint("TOPRIGHT", win, "TOPRIGHT", -2, -2)
  flashTop:SetHeight(2)

  local flashBot = mkFlashEdge()
  flashBot:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 2, 2)
  flashBot:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -2, 2)
  flashBot:SetHeight(2)

  local flashLeft = mkFlashEdge()
  flashLeft:SetPoint("TOPLEFT", win, "TOPLEFT", 2, -4)
  flashLeft:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 2, 4)
  flashLeft:SetWidth(2)

  local flashRight = mkFlashEdge()
  flashRight:SetPoint("TOPRIGHT", win, "TOPRIGHT", -2, -4)
  flashRight:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -2, 4)
  flashRight:SetWidth(2)

  local flashDriver = x.newFrame("Frame", nil, win)
  if flashDriver then
    flashDriver:EnableMouse(false)
  end

  win.panelBg        = panelBg
  win.panelSlice     = panelSlice
  win.headerBg       = headerBg
  win.headerRule     = headerRule
  win.headerDrag     = headerDrag
  win.iconGlow       = iconGlow
  win.iconEdge       = iconEdge
  win.headerIcon     = headerIcon
  win.titleText      = titleText
  win.itemText       = itemText
  win.closeBtn       = closeBtn
  win.slotCards      = slotCards
  win.cueCard        = cueCard
  win.footer         = footer
  win.footerText     = footerText
  win.openFlash      = openFlash
  win.openFlashEdges = { flashTop, flashBot, flashLeft, flashRight }
  win._flashDriver   = flashDriver
  win._flashState    = { active = false, t = 0, dur = FLASH_DUR, seq = 0 }

  -- Close on Escape via override binding ONLY (ZERO UISpecialFrames!)
  if ui and type(ui.closeOnEscape) == "function" then
    ui.closeOnEscape(win, true, function()
      QA.close()
    end)
  end

  if type(win.HookScript) == "function" then
    pcall(win.HookScript, win, "OnHide", function(self)
      stopOpenFlash(self)
    end)
  end

  QA.frame = win
  return win
end

-- ---------------------------------------------------------- Positioning --
function QA.positionNearCursor()
  local win = QA.frame
  if not win then return end
  local cx, cy = try(GetCursorPosition)
  cx = cleanNum(cx) or 0
  cy = cleanNum(cy) or 0

  local effScale = cleanNum(try(UIParent.GetEffectiveScale, UIParent)) or 1
  if effScale <= 0 then effScale = 1 end
  local ux = cx / effScale
  local uy = cy / effScale

  local sw = cleanNum(try(UIParent.GetWidth, UIParent)) or 0
  local sh = cleanNum(try(UIParent.GetHeight, UIParent)) or 0
  if sw <= 0 then sw = cleanNum(try(GetScreenWidth)) or 1440 end
  if sh <= 0 then sh = cleanNum(try(GetScreenHeight)) or 870 end

  local w = cleanNum(try(win.GetWidth, win)) or POPOVER_W
  local h = cleanNum(try(win.GetHeight, win)) or 160

  -- Prefer top-left of cursor so bags on the right stay unobstructed, with smart edge fallbacks
  local xPos = ux - w - 18
  if xPos < EDGE_PAD then
    xPos = ux + 18
  end
  xPos = max(EDGE_PAD, min(sw - EDGE_PAD - w, xPos))

  local yPos = uy + 14
  if yPos + h > sh - EDGE_PAD then
    yPos = uy - h - 14
  end
  yPos = max(EDGE_PAD, min(sh - EDGE_PAD - h, yPos))

  win:ClearAllPoints()
  win:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", floor(xPos + 0.5), floor(yPos + 0.5))

  local BS = getBS()
  if BS and BS.syncSecureOverlays then
    pcall(BS.syncSecureOverlays, win)
  end
end

-- ---------------------------------------------------------- Theme & Refresh --
local function applyTheme(win, theme)
  local BS = getBS()
  local pf = theme.panelFill
  local hf = theme.headerFill
  local ed = theme.edge
  local ac = theme.accent
  local tc = theme.titleColor
  local sc = theme.subColor

  win.panelBg:SetVertexColor(pf[1], pf[2], pf[3], pf[4] or 0.97)
  win.headerBg:SetVertexColor(hf[1], hf[2], hf[3], hf[4] or 0.96)
  paintSolid(win.headerRule, ed[1], ed[2], ed[3], 0.55)
  win.iconGlow:SetVertexColor(ac[1], ac[2], ac[3])
  paintSolid(win.iconEdge, ed[1], ed[2], ed[3], ed[4] or 0.98)
  win.titleText:SetTextColor(tc[1], tc[2], tc[3])
  win.itemText:SetTextColor(sc[1], sc[2], sc[3])

  if win.panelSlice then
    win.panelSlice:SetTint(ed[1], ed[2], ed[3], ed[4] or 0.98)
  elseif win.fallbackBorder then
    paintSolid(win.fallbackBorder, ed[1], ed[2], ed[3], ed[4] or 0.95)
  end

  if BS and BS.setPlaqueStyle then
    BS.setPlaqueStyle(win.footer, {
      fill = theme.plaqueFill,
      edge = theme.plaqueEdge,
      text = theme.plaqueText,
    })
    BS.setPlaqueStyle(win.cueCard, {
      fill = theme.plaqueFill,
      edge = theme.plaqueEdge,
      text = theme.plaqueText,
    })
  end

  tintOpenFlash(win, theme)
end

local function cueMessageFor(item)
  if item.kind == "lure" then
    return "Equip a Fishing Pole first"
  elseif item.kind == "stone" then
    local st = QA.stoneType(item.itemID, item.name)
    if st == "bladed" then return "No bladed weapon equipped" end
    if st == "blunt" then return "No blunt weapon equipped" end
    return "No weapon equipped"
  elseif item.kind == "kit" then
    return "No reinforceable armor equipped"
  end
  return "No weapon equipped"
end

function QA.refresh()
  local win = QA.frame
  local item = QA.current
  if not (win and item) then return end

  local BS = getBS()
  local theme = QA.THEMES[item.kind] or QA.THEMES.oil
  applyTheme(win, theme)

  win.titleText:SetText(theme.title)
  win.itemText:SetText(item.name or "Consumable")
  win.headerIcon:SetTexture(item.icon or resolveItemIcon(item.itemID) or x.QUESTION_ICON)

  local slots = QA.targetSlots(item.kind, item.itemID, item.name)
  local count = min(MAX_CARDS, #slots)
  local hasMH, mhExp, mhCh, mhId, hasOH, ohExp, ohCh, ohId = readWeaponEnchants()
  local targetingNow = isTargeting()

  local topY = -(HEADER_H + 18)
  if count == 0 then
    for i = 1, MAX_CARDS do
      local card = win.slotCards[i]
      card.slotID = nil
      card:Hide()
    end
    win.cueCard:ClearAllPoints()
    win.cueCard:SetPoint("TOPLEFT", win, "TOPLEFT", PAD_X, topY)
    win.cueCard.label:SetText(cueMessageFor(item))
    win.cueCard:Show()
    win.footerText:SetText("Esc to close")
  else
    win.cueCard:Hide()
    win.footerText:SetText("Click a slot to apply \194\183 Esc to cancel")
    for i = 1, MAX_CARDS do
      local card = win.slotCards[i]
      local info = slots[i]
      if info then
        card.slotID = info.slot
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", win, "TOPLEFT", PAD_X, topY - (i - 1) * (CARD_H + CARD_GAP))

        card.iconTex:SetTexture(info.icon or x.QUESTION_ICON)
        local qr, qg, qb = qualityRGB(info.quality)
        paintSolid(card.iconBorder, qr, qg, qb, 0.92)
        card.nameText:SetText(info.name or info.slotName)
        card.nameText:SetTextColor(qr, qg, qb)
        card.slotLabel:SetText(info.slotName)

        if info.slot == 16 or info.slot == 17 then
          local has, expMs, ch, eid
          if info.slot == 16 then
            has, expMs, ch, eid = hasMH, mhExp, mhCh, mhId
          else
            has, expMs, ch, eid = hasOH, ohExp, ohCh, ohId
          end
          local text, active, isLow = QA.formatWeaponEnchant(has, expMs, ch, eid, info.slot)
          card.statusText:SetText(text)
          if active then
            if isLow then
              card.statusText:SetTextColor(1.00, 0.80, 0.34)
            else
              card.statusText:SetTextColor(0.38, 0.98, 0.58)
            end
          elseif isLow then
            card.statusText:SetTextColor(0.96, 0.56, 0.44)
          else
            card.statusText:SetTextColor(0.72, 0.68, 0.62)
          end
        else
          card.statusText:SetText("Ready to reinforce")
          card.statusText:SetTextColor(0.78, 0.74, 0.66)
        end

        if BS and BS.setButtonStyle then
          BS.setButtonStyle(card, {
            fill = theme.cardFill,
            edge = theme.cardEdge,
            text = { qr, qg, qb },
          }, true)
        elseif card.fallbackBg then
          local cf = theme.cardFill
          paintSolid(card.fallbackBg, cf[1], cf[2], cf[3], cf[4] or 0.96)
        end

        -- Pre-arm secure macro attribute cleanly out of combat
        if not inCombat() and type(card.SetAttribute) == "function" then
          local macro = buildApplyMacro(item, info.slot, targetingNow)
          card:SetAttribute("type", "macro")
          card:SetAttribute("macrotext", macro)
        end

        card:Show()
      else
        card.slotID = nil
        card:Hide()
      end
    end
  end

  local visibleRows = max(1, count)
  local cardsH = visibleRows * CARD_H + max(0, visibleRows - 1) * CARD_GAP
  local totalH = (HEADER_H + 18) + cardsH + 8 + FOOTER_H + 10
  win:SetSize(POPOVER_W, totalH)
  if win.panelSlice then
    win.panelSlice:Layout(POPOVER_W, totalH)
  end

  if BS and BS.syncSecureOverlays then
    pcall(BS.syncSecureOverlays, win)
  end
end

-- ---------------------------------------------------------- Public API --
function QA.isEnabled()
  if type(FantasyForceDB) == "table" and FantasyForceDB.quickApply == false then
    return false
  end
  return true
end

function QA.setEnabled(on)
  local val = (on ~= false)
  if type(FantasyForceDB) ~= "table" then
    if x and type(x.initDB) == "function" then pcall(x.initDB) end
  end
  if type(FantasyForceDB) == "table" then
    FantasyForceDB.quickApply = val
  end
  if not val then
    QA.pending = nil
    QA.close()
  end
  return QA.isEnabled()
end

function QA.open(item)
  if type(item) ~= "table" or inCombat() then return false end
  local kind = item.kind or QA.classify(item.itemID, item.name)
  if not kind or not QA.THEMES[kind] then return false end
  QA.pending = nil

  local win = QA.makeFrame()
  local wasShown = win:IsShown()
  QA.current = {
    bag     = cleanNum(item.bag),
    slot    = cleanNum(item.slot),
    itemID  = cleanNum(item.itemID),
    link    = cleanStr(item.link),
    name    = cleanStr(item.name) or resolveItemName(cleanNum(item.itemID)) or "Consumable",
    icon    = (not isSecret(item.icon)) and item.icon or resolveItemIcon(cleanNum(item.itemID)) or x.QUESTION_ICON,
    kind    = kind,
    at      = cleanNum(item.at) or now(),
    preview = item.preview and true or false,
  }

  QA.refresh()
  if not wasShown then
    QA.positionNearCursor()
  end
  try(win.SetScale, win, 1)
  try(win.SetAlpha, win, 1)
  win:Show()
  try(win.Raise, win)

  local BS = getBS()
  if BS and BS.syncSecureOverlays then
    pcall(BS.syncSecureOverlays, win)
  end
  if not wasShown then
    local theme = QA.THEMES[kind]
    playOpenFlash(win, theme)
    if BS and BS.playPanelSound and theme and theme.sound then
      pcall(BS.playPanelSound, theme.sound, true)
    end
  end
  return true
end

function QA.close()
  QA.pending = nil
  QA.current = nil
  local win = QA.frame
  if not win then return end
  stopOpenFlash(win)
  if win:IsShown() then
    win:Hide()
  end
  local BS = getBS()
  if GameTooltip and type(GameTooltip.GetOwner) == "function" then
    local owner = try(GameTooltip.GetOwner, GameTooltip)
    if owner and not isSecret(owner) then
      for i = 1, MAX_CARDS do
        if owner == win.slotCards[i] then
          if x and type(x.hideTooltip) == "function" then
            x.hideTooltip()
          else
            try(GameTooltip.Hide, GameTooltip)
          end
          break
        end
      end
    end
  end
  if BS and BS.syncSecureOverlays and not inCombat() then
    pcall(BS.syncSecureOverlays, win)
  end
end

local PREVIEW_SAMPLES = {
  oil    = { itemID = 20748, name = "Brilliant Mana Oil",         icon = "Interface\\Icons\\INV_Potion_100",             kind = "oil",    preview = true },
  stone  = { itemID = 12404, name = "Dense Sharpening Stone",     icon = "Interface\\Icons\\INV_Stone_SharpeningStone_05", kind = "stone",  preview = true },
  poison = { itemID = 8928,  name = "Instant Poison VI",          icon = "Interface\\Icons\\Ability_Poisons",            kind = "poison", preview = true },
  kit    = { itemID = 15564, name = "Rugged Armor Kit",           icon = "Interface\\Icons\\INV_Misc_ArmorKit_09",       kind = "kit",    preview = true },
  lure   = { itemID = 6533,  name = "Aquadynamic Fish Attractor", icon = "Interface\\Icons\\INV_Misc_Food_26",           kind = "lure",   preview = true },
}

function QA.preview(kind)
  local k = cleanStr(kind)
  k = k and k:lower() or "oil"
  local sample = PREVIEW_SAMPLES[k] or PREVIEW_SAMPLES.oil
  return QA.open(sample)
end

-- ---------------------------------------------------------- Trigger Hooks --
function QA.onItemUse(itemID, link, bag, slot)
  if not QA.isEnabled() or inCombat() then return nil end

  local id = cleanNum(itemID)
  local lnk = cleanStr(link)
  if not id and lnk then
    id = cleanNum(lnk:match("item:(%d+)"))
  end
  local b = cleanNum(bag)
  local s = cleanNum(slot)

  local name
  if lnk then
    name = cleanStr(lnk:match("%[(.-)%]"))
  end
  if (not name or name == "") and id then
    name = resolveItemName(id)
  end

  local kind = QA.classify(id, name)
  if not kind then
    QA.pending = nil
    return nil
  end

  local rec = {
    bag    = b,
    slot   = s,
    itemID = id,
    link   = lnk,
    name   = name or "Consumable",
    icon   = resolveItemIcon(id) or x.QUESTION_ICON,
    kind   = kind,
    at     = now(),
  }
  QA.pending = rec

  if isTargeting() and not inCombat() then
    QA.open(rec)
  end
  return rec
end

local function onContainerUse(bag, slot)
  if not QA.isEnabled() or inCombat() then return end
  local b = cleanNum(bag)
  local s = cleanNum(slot)
  if not b or not s then return end

  local itemID, link, icon
  if type(C_Container) == "table" and type(C_Container.GetContainerItemInfo) == "function" then
    local info = try(C_Container.GetContainerItemInfo, b, s)
    if type(info) == "table" and not isSecret(info) then
      itemID = cleanNum(info.itemID)
      link   = cleanStr(info.hyperlink)
      if not isSecret(info.iconFileID) then icon = info.iconFileID end
    end
  end
  if not itemID and type(C_Container) == "table" and type(C_Container.GetContainerItemID) == "function" then
    itemID = cleanNum(try(C_Container.GetContainerItemID, b, s))
  elseif not itemID and type(GetContainerItemID) == "function" then
    itemID = cleanNum(try(GetContainerItemID, b, s))
  end
  if not link and type(C_Container) == "table" and type(C_Container.GetContainerItemLink) == "function" then
    link = cleanStr(try(C_Container.GetContainerItemLink, b, s))
  elseif not link and type(GetContainerItemLink) == "function" then
    link = cleanStr(try(GetContainerItemLink, b, s))
  end

  local rec = QA.onItemUse(itemID, link, b, s)
  if rec and icon and icon ~= 0 and icon ~= "" and icon ~= x.QUESTION_ICON and rec.icon == x.QUESTION_ICON then
    rec.icon = icon
    if QA.current and QA.current.itemID == rec.itemID and QA.frame and QA.frame.headerIcon then
      QA.current.icon = icon
      QA.frame.headerIcon:SetTexture(icon)
    end
  end
end

local function onItemNameUse(item)
  if not QA.isEnabled() or inCombat() then return nil end
  local id = cleanNum(item)
  local s = cleanStr(item)
  local link
  if not id and s then
    id = cleanNum(s:match("item:(%d+)"))
    if s:find("|Hitem:", 1, true) then link = s end
    if not id then
      if type(C_Item) == "table" and type(C_Item.GetItemInfoInstant) == "function" then
        id = cleanNum(try(C_Item.GetItemInfoInstant, s))
      elseif type(GetItemInfoInstant) == "function" then
        id = cleanNum(try(GetItemInfoInstant, s))
      end
    end
  end
  if id or link or s then
    return QA.onItemUse(id, link or (s and not s:find("^item:") and ("[" .. s .. "]") or nil))
  end
  return nil
end

local function scanMacroBodyForItem(body)
  local txt = cleanStr(body)
  if not txt or txt == "" then return nil end
  for rawLine in (txt:gsub("\r\n", "\n"):gsub("\r", "\n") .. "\n"):gmatch("(.-)\n") do
    local line = rawLine:match("^%s*(.-)%s*$")
    local cmd, rest = line:match("^/(%a+)%s+(.+)$")
    if cmd and (cmd:lower() == "use" or cmd:lower() == "useitem") and rest then
      for clause in (rest .. ";"):gmatch("([^;]+);") do
        local target = clause:gsub("%b[]", ""):match("^%s*(.-)%s*$")
        if target and target ~= "" and not target:match("^%d+$") and not target:match("^%d+%s+%d+$") then
          local rec = onItemNameUse(target)
          if rec then return rec end
        end
      end
    end
  end
  return nil
end

local function onActionSlotUse(slot)
  if not QA.isEnabled() or inCombat() then return nil end
  local s = cleanNum(slot)
  if not s or type(GetActionInfo) ~= "function" then return nil end
  local kind, id = try(GetActionInfo, s)
  kind = cleanStr(kind)
  if kind == "item" then
    local itemID = cleanNum(id)
    if itemID then return QA.onItemUse(itemID) end
  elseif kind == "macro" then
    local mIdx = cleanNum(id)
    if mIdx then
      if type(GetMacroItem) == "function" then
        local name, link = try(GetMacroItem, mIdx)
        name, link = cleanStr(name), cleanStr(link)
        if link or name then
          local iid = link and cleanNum(link:match("item:(%d+)")) or nil
          if not iid and name and type(C_Item) == "table" and type(C_Item.GetItemInfoInstant) == "function" then
            iid = cleanNum(try(C_Item.GetItemInfoInstant, name))
          elseif not iid and name and type(GetItemInfoInstant) == "function" then
            iid = cleanNum(try(GetItemInfoInstant, name))
          end
          local rec = QA.onItemUse(iid, link or (name and ("[" .. name .. "]") or nil))
          if rec then return rec end
        end
      end
      if type(GetMacroInfo) == "function" then
        local _, _, body = try(GetMacroInfo, mIdx)
        local rec = scanMacroBodyForItem(body)
        if rec then return rec end
      end
    end
  end
  return nil
end

-- Read-only inspection of the action button under the cursor when SpellIsTargeting() fires from a C++ secure click.
local function inspectMouseAction()
  if not QA.isEnabled() or inCombat() then return nil end
  local frames = {}
  if type(GetMouseFoci) == "function" then
    local list = try(GetMouseFoci)
    if type(list) == "table" and not isSecret(list) then
      for i = 1, min(#list, 6) do frames[#frames + 1] = list[i] end
    end
  elseif type(GetMouseFocus) == "function" then
    local mf = try(GetMouseFocus)
    if mf and not isSecret(mf) then frames[1] = mf end
  end
  for _, f in ipairs(frames) do
    if type(f) == "table" and not isSecret(f) then
      local forbidden = type(f.IsForbidden) == "function" and cleanBool(try(f.IsForbidden, f))
      if not forbidden then
        local okA, fa = pcall(function() return f.action end)
        local okS, fsa = pcall(function() return f._state_action end)
        local slot = (okA and cleanNum(fa)) or (okS and cleanNum(fsa))
        local hasAttr = type(f.GetAttribute) == "function"
        local btnType = hasAttr and cleanStr(try(f.GetAttribute, f, "type")) or nil
        if not slot and hasAttr then
          slot = cleanNum(try(f.GetAttribute, f, "action"))
          if not slot and btnType == "action" and type(ActionButton_CalculateAction) == "function" then
            slot = cleanNum(try(ActionButton_CalculateAction, f))
          end
        end
        if slot and slot > 0 then
          local rec = onActionSlotUse(slot)
          if rec then return rec end
        end
        if hasAttr then
          local itemAttr = try(f.GetAttribute, f, "item")
          if itemAttr ~= nil and not isSecret(itemAttr) then
            local rec = onItemNameUse(itemAttr)
            if rec then return rec end
          end
          local macroText = try(f.GetAttribute, f, "macrotext")
          if macroText ~= nil and not isSecret(macroText) then
            local rec = scanMacroBodyForItem(macroText)
            if rec then return rec end
          end
          if btnType == "macro" and type(GetMacroInfo) == "function" then
            local macroAttr = try(f.GetAttribute, f, "macro")
            if macroAttr ~= nil and not isSecret(macroAttr) then
              local _, _, body = try(GetMacroInfo, macroAttr)
              local rec = scanMacroBodyForItem(body)
              if rec then return rec end
            end
          end
        end
      end
    end
  end
  return nil
end

function QA.installHooks()
  if QA._hooksInstalled then return true end
  QA._hooksInstalled = true
  if type(hooksecurefunc) == "function" then
    if type(C_Container) == "table" and type(C_Container.UseContainerItem) == "function" then
      pcall(hooksecurefunc, C_Container, "UseContainerItem", onContainerUse)
    end
    if type(UseContainerItem) == "function" then
      pcall(hooksecurefunc, "UseContainerItem", onContainerUse)
    end
    if type(UseAction) == "function" then
      pcall(hooksecurefunc, "UseAction", onActionSlotUse)
    end
    if type(C_Item) == "table" and type(C_Item.UseItemByName) == "function" then
      pcall(hooksecurefunc, C_Item, "UseItemByName", onItemNameUse)
    end
    if type(UseItemByName) == "function" then
      pcall(hooksecurefunc, "UseItemByName", onItemNameUse)
    end
  end
  return true
end

-- ---------------------------------------------------------- Events --
local evFrame = x.newFrame("Frame")
QA.eventFrame = evFrame
if evFrame then
  pcall(evFrame.RegisterEvent, evFrame, "CURRENT_SPELL_CAST_CHANGED")
  pcall(evFrame.RegisterEvent, evFrame, "UNIT_INVENTORY_CHANGED")
  pcall(evFrame.RegisterEvent, evFrame, "PLAYER_EQUIPMENT_CHANGED")
  pcall(evFrame.RegisterEvent, evFrame, "PLAYER_REGEN_DISABLED")
  evFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "PLAYER_REGEN_DISABLED" then
      QA.pending = nil
      QA.close()
    elseif event == "CURRENT_SPELL_CAST_CHANGED" then
      if inCombat() then
        QA.pending = nil
        QA.close()
        return
      end
      if isTargeting() then
        local p = QA.pending
        QA.pending = nil
        local opened = false
        if p and QA.isEnabled() then
          local dt = now() - (p.at or 0)
          if dt >= 0 and dt <= PENDING_WINDOW then opened = QA.open(p) and true or false end
        end
        if not opened and QA.isEnabled() then inspectMouseAction() end
      else
        if QA.frame and QA.frame:IsShown() and QA.current and not QA.current.preview then
          QA.close()
        end
      end
    elseif event == "UNIT_INVENTORY_CHANGED" then
      local unit = cleanStr(arg1)
      if (unit == "player" or unit == nil) and QA.frame and QA.frame:IsShown() and QA.current then
        QA.refresh()
      end
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
      if QA.frame and QA.frame:IsShown() and QA.current then
        QA.refresh()
      end
    end
  end)
end

QA.installHooks()
