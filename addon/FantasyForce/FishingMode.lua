-- FantasyForce Fishing Mode: 1-click/flick Fishing Mode with best-pole auto-equip, RP Fishing set + linked transmog
-- look swap, Soft Target Interact auto-enable & restore, custom-art Tacklebox & Bait Supply UI (secure 1-click lure
-- application), taint-free Double-Right-Click cast & catch (GLOBAL_MOUSE_DOWN / GLOBAL_MOUSE_UP + override binding
-- on our own secure button), periodic RP cast & catch voice lines in all 13 voices, and 1-flick Combat Gear return
-- on the main T pie.
-- Nothing of the game's is written to or hooked: zero WorldFrame/ChatEdit hooks, zero UISpecialFrames entries.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWheel or not ns.rpPieRing or not ns.ff or not ns.ffx then return end

local rp, wheel, G, ff, x = ns.rp, ns.rpWheel, ns.rpPieRing, ns.ff, ns.ffx
local R, V, C = ns.RpLines, ns.RpVoices, ns.RpClasses
local ui = ff.ui
local try, str, print_, after = ns.try, ns.str, ns.print, ns.after
local num, initDB, newFrame, hideTooltip = x.num, x.initDB, x.newFrame, x.hideTooltip
local type, ipairs, pairs, next, pcall, tostring, tonumber = type, ipairs, pairs, next, pcall, tostring, tonumber
local floor, ceil, max, min, sin, cos, exp, abs, pi = math.floor, math.ceil, math.max, math.min, math.sin, math.cos, math.exp, math.abs, math.pi
local strlower, strfind = string.lower, string.find
local sort = table.sort

local FM = {
  WIN_W = 310,
  DOUBLE = 0.40,
  MAX_HOLD = 0.25,
  MAX_DRAG = 10,
  -- periodic lines: at least LINE_REST seconds between any two, SAME_REST before the same kind (cast or catch) again.
  -- One rest for both starved the cast lines: it nearly always ran out while waiting on the bobber, so a catch took it.
  LINE_REST = 45,
  SAME_REST = 75,
  BTN_NAME = "FantasyForceFishBtn",
  FISH_ICON = "Interface\\Icons\\Trade_Fishing",
  FALLBACK_COMBAT_ICON = "Interface\\Icons\\Ability_DualWield",
  BG_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FishTackleBg",
  CREST_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FishCrest",
  SIGN_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FishSign",
  DANGLE_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FishDangle",
  COOLER_BG_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FishCoolerBg",
  GLOW_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FavorGlow",
  RING_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FavorRing",
  TWINKLE_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FavorTwinkle",
  BAIT_COLS = 6,
  BAIT_SIZE = 35,
  BAIT_GAP = 6,
  MAX_BAITS = 12,
  COOLER_COLS = 5,
  COOLER_SIZE = 40,
  COOLER_GAP = 9,
  COOLER_MAX_SLOTS = 20,
  active = false,
}
ns.fishingMode = FM

-- ---------------------------------------------------------- Classic + Forever tables --

FM.POLES = {
  [19970] = { name = "Arcanite Fishing Pole", bonus = 35, ilvl = 65, quality = 3, icon = "Interface\\Icons\\INV_Fishingpole_01" },
  [19022] = { name = "Nat Pagle's Extreme Angler FC-5000", bonus = 25, ilvl = 45, quality = 2, icon = "Interface\\Icons\\INV_Fishingpole_01" },
  [6367]  = { name = "Big Iron Fishing Pole", bonus = 20, ilvl = 30, quality = 2, icon = "Interface\\Icons\\INV_Fishingpole_01" },
  [6366]  = { name = "Darkwood Fishing Pole", bonus = 15, ilvl = 20, quality = 2, icon = "Interface\\Icons\\INV_Fishingpole_02" },
  [6365]  = { name = "Strong Fishing Pole", bonus = 5,  ilvl = 10, quality = 1, icon = "Interface\\Icons\\INV_Fishingpole_02" },
  [12225] = { name = "Blump Family Fishing Pole", bonus = 3,  ilvl = 10, quality = 1, icon = "Interface\\Icons\\INV_Fishingpole_02" },
  [6256]  = { name = "Fishing Pole", bonus = 0,  ilvl = 5,  quality = 1, icon = "Interface\\Icons\\INV_Fishingpole_02" },
}

FM.BAITS = {
  [6533]  = { name = "Aquadynamic Fish Attractor", bonus = 100, order = 1, quality = 2, icon = "Interface\\Icons\\INV_Misc_Food_26" },
  [34861] = { name = "Sharpened Fish Hook", bonus = 100, order = 2, quality = 2, icon = "Interface\\Icons\\INV_Misc_Hook_01" },
  [46006] = { name = "Glow Worm", bonus = 100, order = 3, quality = 2, icon = "Interface\\Icons\\INV_Misc_Slime_01" },
  [7307]  = { name = "Flesh Eating Worm", bonus = 75,  order = 4, quality = 2, icon = "Interface\\Icons\\INV_Misc_MonsterTail_03" },
  [6532]  = { name = "Bright Baubles", bonus = 75,  order = 5, quality = 1, icon = "Interface\\Icons\\INV_Misc_Gem_Variety_02" },
  [6530]  = { name = "Nightcrawlers", bonus = 50,  order = 6, quality = 1, icon = "Interface\\Icons\\INV_Misc_MonsterTail_03" },
  [6529]  = { name = "Shiny Bauble", bonus = 25,  order = 7, quality = 1, icon = "Interface\\Icons\\INV_Misc_Orb_03" },
}

FM.ENCHANT_NAMES = {
  [2603] = "Aquadynamic Fish Attractor",
  [263]  = "Shiny Bauble",
  [264]  = "Nightcrawlers",
  [265]  = "Bright Baubles",
  [266]  = "Flesh Eating Worm",
  [3868] = "Sharpened Fish Hook",
  [4225] = "Glow Worm",
}

local BAIT_PATTERNS = { "bauble", "lure", "bait", "worm", "crawler", "attractor", "fish hook" }

-- Curated Classic + Forever raw fish IDs & names for the Fishing Cooler In Bags filter
FM.RAW_FISH = {
  [6358]  = true, -- Oily Blackmouth
  [6359]  = true, -- Firefin Snapper
  [13422] = true, -- Stonescale Eel
  [6522]  = true, -- Deviate Fish
  [13755] = true, -- Winter Squid
  [13888] = true, -- Darkclaw Lobster
  [13759] = true, -- Raw Nightfin Snapper
  [13760] = true, -- Raw Sunscale Salmon
  [13754] = true, -- Raw Glossy Mightfish
  [13893] = true, -- Large Raw Mightfish
  [4603]  = true, -- Raw Spotted Yellowtail
  [8365]  = true, -- Raw Mithril Head Trout
  [13756] = true, -- Raw Summer Bass
  [13758] = true, -- Raw Redgill
  [13889] = true, -- Raw Whitescale Salmon
  [21071] = true, -- Raw Sagefish
  [21153] = true, -- Raw Greater Sagefish
  [6291]  = true, -- Raw Brilliant Smallfish
  [6289]  = true, -- Raw Longjaw Mud Snapper
  [6308]  = true, -- Raw Bristle Whisker Catfish
  [6362]  = true, -- Raw Rockscale Cod
  [6361]  = true, -- Raw Rainbow Fin Albacore
  [6303]  = true, -- Raw Slitherskin Mackerel
  [6317]  = true, -- Raw Loch Frenzy
  [13757] = true, -- Lightning Eel
  [13890] = true, -- Plated Armorfish
  [13891] = true, -- Spinefin Halibut
  [6299]  = true, -- Sickly Looking Fish
}

FM.RAW_FISH_NAMES = {
  ["oily blackmouth"] = true, ["firefin snapper"] = true, ["stonescale eel"] = true, ["stonscale eel"] = true,
  ["deviate fish"] = true, ["winter squid"] = true, ["darkclaw lobster"] = true, ["nightfin snapper"] = true,
  ["raw nightfin snapper"] = true, ["sunscale salmon"] = true, ["raw sunscale salmon"] = true,
  ["glossy mightfish"] = true, ["raw glossy mightfish"] = true, ["large raw mightfish"] = true,
  ["spotted yellowtail"] = true, ["raw spotted yellowtail"] = true, ["mithril head trout"] = true,
  ["raw mithril head trout"] = true, ["summer bass"] = true, ["raw summer bass"] = true,
  ["redgill"] = true, ["raw redgill"] = true, ["whitescale salmon"] = true, ["raw whitescale salmon"] = true,
  ["sagefish"] = true, ["raw sagefish"] = true, ["greater sagefish"] = true, ["raw greater sagefish"] = true,
  ["brilliant smallfish"] = true, ["raw brilliant smallfish"] = true, ["longjaw mud snapper"] = true,
  ["raw longjaw mud snapper"] = true, ["bristle whisker catfish"] = true, ["raw bristle whisker catfish"] = true,
  ["rockscale cod"] = true, ["raw rockscale cod"] = true, ["rainbow fin albacore"] = true,
  ["raw rainbow fin albacore"] = true, ["slitherskin mackerel"] = true, ["raw slitherskin mackerel"] = true,
  ["loch frenzy"] = true, ["raw loch frenzy"] = true, ["lightning eel"] = true, ["plated armorfish"] = true,
  ["spinefin halibut"] = true, ["sickly looking fish"] = true,
}

local FISH_EXCLUDE_PATTERNS = {
  "cooked", "smoked", "grilled", "baked", "roasted", "poached", "fried", "stew", "soup", "bisque", "chowder",
  "steak", "fillet", "filet", "delight", "surprise", "oil", "potion", "elixir", "flask",
  "recipe:", "pattern:", "schematic:", "plans:", "formula:", "feather", "powder", "rune", "stone",
  " bar", " ore", "cloth", "leather", "herb", "meat", "loin", "ribs", "haunch", "wing", "flesh",
  "chops", "sausage", "pie", "cake", "bread", "cheese", "water", "ale", "rum", "wine", "juice", "tea",
  "boar", "wolf", "raptor", "tiger", "bear", "kodo", "spider", "bat", "buzzard", "coyote", "condor",
  "crocolisk", "turtle", "omelet", "jerky", "kebab", "curry", "dumpling",
}

local FISH_INCLUDE_PATTERNS = {
  "fish", "snapper", "eel", "squid", "lobster", "salmon", "trout", "bass", "redgill", "yellowtail",
  "catfish", "cod", "albacore", "mackerel", "halibut", "blackmouth", "frenzy", "tuna", "herring",
  "perch", "carp", "pike", "minnow", "guppy", "shark", "barracuda", "grouper", "flounder", "sardine",
  "anchovy", "puffer", "crab", "shrimp", "crawdad", "crayfish",
}

local QUALITY_RGB = {
  [0] = { 0.62, 0.62, 0.62 },
  [1] = { 0.92, 0.88, 0.78 },
  [2] = { 0.25, 0.92, 0.30 },
  [3] = { 0.25, 0.65, 1.00 },
  [4] = { 0.76, 0.42, 0.98 },
  [5] = { 1.00, 0.58, 0.14 },
}

local function inCombat() return try(InCombatLockdown) and true or false end
local function now() return num(try(GetTime), 0) end

local function isSecret(v)
  if type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

local function trim(s)
  return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function cursorPos()
  local cx, cy = try(GetCursorPosition)
  local s = num(try(UIParent.GetEffectiveScale, UIParent), 1)
  if s <= 0 then s = 1 end
  return num(cx, 0) / s, num(cy, 0) / s
end

-- Per-character persisted state in FantasyForceCharDB.fishingMode
function FM.db()
  local c = rp.charDB()
  if type(c.fishingMode) ~= "table" then c.fishingMode = {} end
  return c.fishingMode
end

-- ------------------------------------------------------- item & container helpers --

local function getItemInfo(id)
  if not id or isSecret(id) then return nil end
  local fn = (type(C_Item) == "table" and C_Item.GetItemInfo) or GetItemInfo
  if type(fn) ~= "function" then return nil end
  local name, link, quality, ilvl, reqLevel, itemType, itemSubType, stackCount, equipLoc, icon, sellPrice = try(fn, id)
  if isSecret(name) then return nil end
  if isSecret(link) then link = nil end
  if isSecret(quality) then quality = nil end
  if isSecret(ilvl) then ilvl = nil end
  if isSecret(reqLevel) then reqLevel = nil end
  if isSecret(itemType) then itemType = nil end
  if isSecret(itemSubType) then itemSubType = nil end
  if isSecret(stackCount) then stackCount = nil end
  if isSecret(equipLoc) then equipLoc = nil end
  if isSecret(icon) then icon = nil end
  if isSecret(sellPrice) then sellPrice = 0 end
  return name, link, quality, ilvl, reqLevel, itemType, itemSubType, stackCount, equipLoc, icon, sellPrice
end

local function getItemInstant(id)
  if not id then return nil end
  local fn = (type(C_Item) == "table" and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if type(fn) ~= "function" then return nil end
  return try(fn, id)
end

local function resolveItemName(id, link)
  if id and type(C_Item) == "table" and type(C_Item.GetItemNameByID) == "function" then
    local nm = try(C_Item.GetItemNameByID, id)
    if type(nm) == "string" and nm ~= "" and not isSecret(nm) then return nm end
  end
  local nm = getItemInfo(id)
  if type(nm) == "string" and nm ~= "" then return nm end
  if type(link) == "string" and not isSecret(link) then
    local inside = link:match("|h%[(.-)%]|h")
    if inside and inside ~= "" and inside ~= "x" then return inside end
  end
  return nil
end

local function resolveItemIcon(id, slotIcon, fallback)
  if slotIcon ~= nil and not isSecret(slotIcon) and slotIcon ~= "" and slotIcon ~= 0 and slotIcon ~= 134400 then
    return slotIcon
  end
  if id then
    local icon = try(C_Item and C_Item.GetItemIconByID, id)
    if icon ~= nil and not isSecret(icon) and icon ~= "" and icon ~= 0 and icon ~= 134400 then return icon end
    local _, _, _, _, instIcon = getItemInstant(id)
    if instIcon ~= nil and not isSecret(instIcon) and instIcon ~= "" and instIcon ~= 0 and instIcon ~= 134400 then
      return instIcon
    end
  end
  return fallback or FM.FISH_ICON
end

local function resolveItemQuality(id, fallback)
  if id and type(C_Item) == "table" and type(C_Item.GetItemQualityByID) == "function" then
    local q = try(C_Item.GetItemQualityByID, id)
    if type(q) == "number" and not isSecret(q) then return q end
  end
  local _, _, q = getItemInfo(id)
  if type(q) == "number" then return q end
  return fallback or 1
end

local function iterBags(fn)
  local getSlots = (type(C_Container) == "table" and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local getModern = type(C_Container) == "table" and C_Container.GetContainerItemInfo or nil
  local getLegacy = GetContainerItemInfo
  if type(getSlots) ~= "function" or (type(getModern) ~= "function" and type(getLegacy) ~= "function") then return end
  local maxBag = num(NUM_BAG_SLOTS, 4)
  for bag = 0, maxBag do
    local slots = num(try(getSlots, bag), 0)
    for slot = 1, slots do
      local itemID, stack, slotIcon, link
      if type(getModern) == "function" then
        local info = try(getModern, bag, slot)
        if type(info) == "table" and not isSecret(info) then
          itemID, stack, slotIcon, link = info.itemID, info.stackCount, info.iconFileID, info.hyperlink
        end
      elseif type(getLegacy) == "function" then
        local tex, cnt, _, _, _, _, hlink, _, _, id = try(getLegacy, bag, slot)
        itemID, stack, slotIcon, link = id, cnt, tex, hlink
      end
      if itemID ~= nil and not isSecret(itemID) then
        itemID = tonumber(itemID) or itemID
        stack = (stack ~= nil and not isSecret(stack)) and num(stack, 1) or 1
        if stack > 0 then fn(bag, slot, itemID, stack, slotIcon, link) end
      end
    end
  end
end

-- used: bag slots to pass over (keyed bag * 100 + slot), one already taken from in this same go.
local function findInBags(wantID, used)
  local fBag, fSlot
  iterBags(function(bag, slot, itemID)
    if not fBag and itemID == wantID and not (used and used[bag * 100 + slot]) then fBag, fSlot = bag, slot end
  end)
  return fBag, fSlot
end

local function equipBagSlot(bag, slot, invSlot)
  local pickup = (type(C_Container) == "table" and C_Container.PickupContainerItem) or PickupContainerItem
  if type(pickup) == "function" and type(EquipCursorItem) == "function" then
    try(ClearCursor)
    try(pickup, bag, slot)
    try(EquipCursorItem, invSlot)
    try(ClearCursor)
    return true
  end
  return false
end

-- ---------------------------------------------------------- pole & bait scanning --

local function classifyPole(id, slotIcon, link)
  if not id then return nil end
  local known = FM.POLES[id]
  local _, _, instSub, _, instIcon, classID, subClassID = getItemInstant(id)
  if isSecret(instSub) then instSub = nil end
  if isSecret(instIcon) then instIcon = nil end
  if isSecret(classID) then classID = nil end
  if isSecret(subClassID) then subClassID = nil end
  local nm, _, q, ilvl, _, _, infoSub = getItemInfo(id)
  local sub = (type(instSub) == "string" and instSub ~= "" and instSub) or (type(infoSub) == "string" and infoSub) or ""
  local lowSub = strlower(sub)
  local name = nm or resolveItemName(id, link) or (known and known.name)
  local isPole = known ~= nil
    or (not isSecret(classID) and not isSecret(subClassID) and classID == 2 and subClassID == 20)
    or lowSub == "fishing poles" or lowSub == "fishing pole"
    or (type(name) == "string" and not isSecret(name) and strfind(strlower(name), "fishing pole", 1, true) ~= nil)
  if not isPole then return nil end
  local effIlvl = (type(ilvl) == "number" and ilvl > 0) and ilvl or (known and known.ilvl or 0)
  return {
    id = id,
    name = name or "Fishing Pole",
    bonus = known and known.bonus or nil,
    ilvl = effIlvl,
    quality = resolveItemQuality(id, known and known.quality or q or 1),
    icon = resolveItemIcon(id, slotIcon or instIcon, known and known.icon or FM.FISH_ICON),
  }
end

local function poleBetter(a, b)
  if not b then return true end
  if a.bonus ~= nil and b.bonus ~= nil then
    if a.bonus ~= b.bonus then return a.bonus > b.bonus end
    if a.ilvl ~= b.ilvl then return a.ilvl > b.ilvl end
  elseif a.bonus == nil and b.bonus == nil then
    if a.ilvl ~= b.ilvl then return a.ilvl > b.ilvl end
  else
    -- Compare known pole vs custom Forever pole by itemLevel when dynamic ilvl is known
    if a.ilvl ~= b.ilvl then return a.ilvl > b.ilvl end
    if a.bonus ~= nil and a.bonus > 0 then return true end
    if b.bonus ~= nil and b.bonus > 0 then return false end
  end
  if a.equipped and not b.equipped then return true end
  return false
end

-- Scans equipped main-hand (slot 16) + bags (0..4) for the best Fishing Pole.
function FM.bestPole()
  local best
  local eqID = try(GetInventoryItemID, "player", 16)
  if eqID and not isSecret(eqID) then
    eqID = tonumber(eqID) or eqID
    local p = classifyPole(eqID)
    if p then
      p.equipped = true
      best = p
    end
  end
  iterBags(function(bag, slot, itemID, _, slotIcon, link)
    local p = classifyPole(itemID, slotIcon, link)
    if p then
      p.equipped = false
      p.bag, p.slot = bag, slot
      if poleBetter(p, best) then best = p end
    end
  end)
  return best
end

function FM.equippedPole()
  local eqID = try(GetInventoryItemID, "player", 16)
  if not eqID or isSecret(eqID) then return nil end
  eqID = tonumber(eqID) or eqID
  local p = classifyPole(eqID)
  if p then p.equipped = true end
  return p
end

function FM.equipBestPole()
  if inCombat() then return false end
  local best = FM.bestPole()
  if not best then return false end
  local function curMainHand()
    local cur = try(GetInventoryItemID, "player", 16)
    if cur == nil or isSecret(cur) then return nil end
    return tonumber(cur) or cur
  end
  if best.equipped or curMainHand() == best.id then return true end
  if type(EquipItemByName) == "function" then
    pcall(EquipItemByName, best.id, 16)
  end
  if curMainHand() ~= best.id and best.bag ~= nil and best.slot ~= nil then
    equipBagSlot(best.bag, best.slot, 16)
  end
  return curMainHand() == best.id
end

local function isCustomBait(id, name)
  if not name or name == "" then return false end
  if classifyPole(id) then return false end
  local low = strlower(name)
  for _, pat in ipairs(BAIT_PATTERNS) do
    if strfind(low, pat, 1, true) then return true end
  end
  return false
end

-- Scans bags (0..4) for all Classic + Forever baits & lures, ordered strongest first.
function FM.baits()
  local byID = {}
  iterBags(function(_, _, itemID, stack, slotIcon, link)
    local known = FM.BAITS[itemID]
    local name = resolveItemName(itemID, link) or (known and known.name)
    if known or isCustomBait(itemID, name) then
      local rec = byID[itemID]
      if not rec then
        rec = {
          id = itemID,
          name = name or (known and known.name) or ("Bait " .. tostring(itemID)),
          bonus = known and known.bonus or 0,
          order = known and known.order or 99,
          quality = resolveItemQuality(itemID, known and known.quality or 1),
          icon = resolveItemIcon(itemID, slotIcon, known and known.icon or FM.FISH_ICON),
          count = 0,
        }
        byID[itemID] = rec
      end
      rec.count = rec.count + stack
    end
  end)
  local list = {}
  for _, rec in pairs(byID) do
    if rec.count > 0 then list[#list + 1] = rec end
  end
  sort(list, function(a, b)
    if a.bonus ~= b.bonus then return a.bonus > b.bonus end
    if a.order ~= b.order then return a.order < b.order end
    if a.quality ~= b.quality then return a.quality > b.quality end
    return strlower(a.name) < strlower(b.name)
  end)
  return list
end

-- --------------------------------------------------- Fishing Cooler: session & raw fish --

function FM.sessionTable()
  local db = FM.db()
  if type(db.session) ~= "table" then db.session = {} end
  return db.session
end

function FM.isCoolerOpen()
  local db = FM.db()
  if db.coolerOpen == nil then db.coolerOpen = true end
  return db.coolerOpen == true
end

function FM.coolerTab()
  local db = FM.db()
  return db.coolerTab == "bags" and "bags" or "session"
end

function FM.isRawFish(id, name, classID)
  if not id or isSecret(id) then return false end
  -- Always include any item caught in the current Fishing Session so custom Forever fish/trunks show in bags!
  local sess = FM.sessionTable()
  if sess[id] and num(sess[id].count, 0) > 0 then return true end
  -- Never include fishing poles or baits/lures
  if classifyPole(id) or FM.BAITS[id] then return false end
  if name and not isSecret(name) and isCustomBait(id, name) then return false end
  if FM.RAW_FISH[id] then return true end
  if classID == 1 or classID == 2 or classID == 4 or classID == 9 then return false end
  if type(name) ~= "string" or name == "" or isSecret(name) then return false end
  local low = strlower(name)
  if FM.RAW_FISH_NAMES[low] then return true end
  for _, pat in ipairs(FISH_EXCLUDE_PATTERNS) do
    if strfind(low, pat, 1, true) then return false end
  end
  for _, pat in ipairs(FISH_INCLUDE_PATTERNS) do
    if strfind(low, pat, 1, true) then return true end
  end
  if string.sub(low, 1, 4) == "raw " then return true end
  return false
end

local function itemSellPrice(id)
  if not id or isSecret(id) then return 0 end
  local _, _, _, _, _, _, _, _, _, _, sp = getItemInfo(id)
  return (type(sp) == "number" and not isSecret(sp) and sp > 0) and sp or 0
end

local function formatCoins(copper)
  copper = floor(num(copper, 0))
  if copper <= 0 then return nil end
  local g = floor(copper / 10000)
  local s = floor(copper / 100) % 100
  local c = copper % 100
  local parts = {}
  if g > 0 then parts[#parts + 1] = "|cffffd700" .. tostring(g) .. "g|r" end
  if s > 0 then parts[#parts + 1] = "|cffd8dee6" .. tostring(s) .. "s|r" end
  if c > 0 or #parts == 0 then parts[#parts + 1] = "|cffe8a068" .. tostring(c) .. "c|r" end
  return table.concat(parts, " ")
end

function FM.snapBags()
  local snap = {}
  iterBags(function(_, _, itemID, stack)
    snap[itemID] = (snap[itemID] or 0) + stack
  end)
  FM.bagSnap = snap
  return snap
end

function FM.recordCatch(itemID, qty, name, quality, icon, link)
  if isSecret(itemID) or isSecret(qty) then return false end
  itemID = tonumber(itemID)
  if not itemID or itemID <= 0 then return false end
  qty = max(1, floor(num(qty, 1)))
  if isSecret(name) then name = nil end
  if isSecret(quality) then quality = nil end
  if isSecret(icon) then icon = nil end
  if isSecret(link) then link = nil end

  local sess = FM.sessionTable()
  local rec = sess[itemID]
  local nm, infoLink, infoQ, _, _, _, _, _, _, infoIcon, sp = getItemInfo(itemID)
  local finalName = nm or (type(name) == "string" and name ~= "" and name) or resolveItemName(itemID, link or infoLink) or ("Item " .. tostring(itemID))
  local finalQ = resolveItemQuality(itemID, (type(quality) == "number" and quality) or infoQ or (rec and rec.quality) or 1)
  local finalIcon = resolveItemIcon(itemID, icon or infoIcon, (rec and rec.icon) or FM.FISH_ICON)
  local finalSell = (type(sp) == "number" and sp > 0) and sp or (rec and num(rec.sellPrice, 0)) or 0
  local finalLink = (type(link) == "string" and link ~= "" and link) or infoLink or (rec and rec.link) or nil
  local t = now()
  if not rec then
    rec = {
      id = itemID,
      name = finalName,
      count = 0,
      quality = finalQ,
      icon = finalIcon,
      sellPrice = finalSell,
      link = finalLink,
      firstAt = t,
      lastAt = t,
    }
    sess[itemID] = rec
  else
    rec.name = finalName
    rec.quality = finalQ
    rec.icon = finalIcon
    if finalSell > 0 then rec.sellPrice = finalSell end
    if finalLink then rec.link = finalLink end
    rec.lastAt = t
  end
  rec.count = num(rec.count, 0) + qty
  FM.lastCatchAt = t
  if FM.refreshCooler then FM.refreshCooler() end
  if FM.playCatchAnim then FM.playCatchAnim(itemID, qty, finalName, finalQ, finalIcon) end
  if FM.reeledIn() then pcall(FM.maybeSpeak, "catch", true) end
  return true
end

-- Whether loot coming in now is off the line: the fishing loot window, or a cast that ended a moment ago (a corpse
-- looted with Fishing Mode on earns no catch line).
function FM.reeledIn()
  if not FM.active then return false end
  local t = now()
  return (FM.lootRecordedAt ~= nil and (t - FM.lootRecordedAt) <= 2)
    or (FM.fishStoppedAt ~= nil and (t - FM.fishStoppedAt) <= 5) or FM.isChanneling()
end

function FM.clearSession()
  FM.db().session = {}
  FM.recentLootByID = {}
  if FM.refreshCooler then FM.refreshCooler() end
end

function FM.sessionItems()
  local sess = FM.sessionTable()
  local list, total, value = {}, 0, 0
  for id, rec in pairs(sess) do
    if type(rec) == "table" and num(rec.count, 0) > 0 then
      local numID = tonumber(rec.id or id) or id
      local cnt = num(rec.count, 0)
      local sp = num(rec.sellPrice, 0)
      if sp <= 0 then
        sp = itemSellPrice(numID)
        if sp > 0 then rec.sellPrice = sp end
      end
      local nm = resolveItemName(numID, rec.link) or rec.name or ("Item " .. tostring(numID))
      local q = resolveItemQuality(numID, rec.quality or 1)
      local ic = resolveItemIcon(numID, rec.icon, FM.FISH_ICON)
      local fBag, fSlot = findInBags(numID)
      list[#list + 1] = {
        id = numID,
        name = nm,
        count = cnt,
        quality = q,
        icon = ic,
        link = rec.link,
        sellPrice = sp,
        sessionCount = cnt,
        bag = fBag,
        slot = fSlot,
        lastAt = num(rec.lastAt, 0),
      }
      total = total + cnt
      value = value + sp * cnt
    end
  end
  sort(list, function(a, b)
    if a.quality ~= b.quality then return a.quality > b.quality end
    if a.count ~= b.count then return a.count > b.count end
    if a.lastAt ~= b.lastAt then return a.lastAt > b.lastAt end
    return strlower(a.name) < strlower(b.name)
  end)
  return list, total, value
end

function FM.bagFish()
  local byID = {}
  local sess = FM.sessionTable()
  iterBags(function(bag, slot, itemID, stack, slotIcon, link)
    local _, _, _, _, instIcon, classID = getItemInstant(itemID)
    local name = resolveItemName(itemID, link)
    if FM.isRawFish(itemID, name, classID) then
      local rec = byID[itemID]
      if not rec then
        local sp = itemSellPrice(itemID)
        local srec = sess[itemID]
        rec = {
          id = itemID,
          name = name or (srec and srec.name) or ("Fish " .. tostring(itemID)),
          quality = resolveItemQuality(itemID, srec and srec.quality or 1),
          icon = resolveItemIcon(itemID, slotIcon or instIcon, (srec and srec.icon) or FM.FISH_ICON),
          link = (type(link) == "string" and not isSecret(link)) and link or (srec and srec.link),
          sellPrice = sp > 0 and sp or (srec and num(srec.sellPrice, 0) or 0),
          sessionCount = srec and num(srec.count, 0) or 0,
          bag = bag,
          slot = slot,
          count = 0,
        }
        byID[itemID] = rec
      end
      rec.count = rec.count + stack
    end
  end)
  local list, total, value = {}, 0, 0
  for _, rec in pairs(byID) do
    if rec.count > 0 then
      list[#list + 1] = rec
      total = total + rec.count
      value = value + rec.sellPrice * rec.count
    end
  end
  sort(list, function(a, b)
    if a.quality ~= b.quality then return a.quality > b.quality end
    if a.count ~= b.count then return a.count > b.count end
    return strlower(a.name) < strlower(b.name)
  end)
  return list, total, value
end

function FM.onFishingLootWindow()
  if not FM.active then return end
  local isFish = try(IsFishingLoot)
  if isSecret(isFish) or not isFish then return end
  local t = now()
  if FM.lootWindowRecorded and (t - (FM.lootRecordedAt or 0)) < 1.0 then return end
  local n = try(GetNumLootItems)
  if isSecret(n) then return end
  n = num(n, 0)
  if n <= 0 then return end
  FM.lootWindowRecorded = true
  FM.lootRecordedAt = t
  FM.recentLootByID = FM.recentLootByID or {}
  FM.recentLootAt = t
  local itemSlotType = LOOT_SLOT_ITEM or 1
  for i = 1, n do
    local st = try(GetLootSlotType, i)
    if not isSecret(st) and (st == nil or st == itemSlotType) then
      local icon, nm, qty, _, quality = try(GetLootSlotInfo, i)
      local link = try(GetLootSlotLink, i)
      if not isSecret(link) and type(link) == "string" and not isSecret(qty) then
        local idStr = link:match("|Hitem:(%d+)")
        local itemID = idStr and tonumber(idStr) or nil
        if itemID then
          local cnt = max(1, floor(num(qty, 1)))
          if FM.recordCatch(itemID, cnt, nm, quality, icon, link) then
            FM.recentLootByID[itemID] = (FM.recentLootByID[itemID] or 0) + cnt
          end
        end
      end
    end
  end
end

local function isSelfLootMsg(msg)
  if type(msg) ~= "string" or msg == "" then return false end
  if strfind(msg, "You receive loot:", 1, true) == 1
    or strfind(msg, "You receive item:", 1, true) == 1 then
    return true
  end
  -- Support localized LOOT_ITEM_SELF prefix if present on non-enUS clients
  if type(LOOT_ITEM_SELF) == "string" and not isSecret(LOOT_ITEM_SELF) then
    local pfx = LOOT_ITEM_SELF:gsub("%%s.*$", "")
    if pfx ~= "" and strfind(msg, pfx, 1, true) == 1 then return true end
  end
  return false
end

function FM.onChatLoot(msg)
  if not FM.active then return end
  if isSecret(msg) or type(msg) ~= "string" then return end
  if not isSelfLootMsg(msg) then return end
  local fullLink, idStr, itemName = msg:match("(|c%x+|Hitem:(%d+):[^|]*|h%[(.-)%]|h|r)")
  if not idStr then
    fullLink, idStr, itemName = msg:match("(|Hitem:(%d+):[^|]*|h%[(.-)%]|h)")
  end
  local itemID = idStr and tonumber(idStr) or nil
  if not itemID then return end
  if classifyPole(itemID) or FM.BAITS[itemID] then return end
  local qtyStr = msg:match("|h|rx(%d+)") or msg:match("|hx(%d+)") or msg:match("x(%d+)%.?$")
  local qty = max(1, floor(num(qtyStr, 1)))
  -- Deduplicate against immediate LOOT_READY / LOOT_OPENED capture
  if FM.recentLootAt and (now() - FM.recentLootAt) <= 2.0 and FM.recentLootByID then
    local seen = num(FM.recentLootByID[itemID], 0)
    if seen > 0 then
      local sub = min(qty, seen)
      FM.recentLootByID[itemID] = seen - sub
      qty = qty - sub
      if qty <= 0 then return end
    end
  end
  FM.recordCatch(itemID, qty, itemName, nil, nil, fullLink)
end

function FM.checkBagDeltaCatch()
  local prev = FM.bagSnap
  local cur = FM.snapBags()
  if not FM.active or type(prev) ~= "table" then return end
  local t = now()
  if not FM.fishStoppedAt or (t - FM.fishStoppedAt) > 3.0 then return end
  if FM.lastCatchAt and (t - FM.lastCatchAt) <= 1.5 then return end
  for id, cnt in pairs(cur) do
    local delta = cnt - num(prev[id], 0)
    if delta > 0 and not classifyPole(id) and not FM.BAITS[id] then
      FM.recordCatch(id, delta)
    end
  end
end

-- ---------------------------------------------------------- equipment sets & looks --

function FM.setsList()
  local S = ns.rpPieSets
  if S and type(S.list) == "function" then
    local ok, list = pcall(S.list)
    if ok and type(list) == "table" then return list end
  end
  return {}
end

function FM.setHasLook(setID)
  if setID == nil or type(ff.setLook) ~= "function" then return false end
  local ok, lk = pcall(ff.setLook, setID)
  return ok and lk and true or false
end

function FM.isActive()
  return FM.active and true or false
end

local function findSetById(setID)
  setID = tonumber(setID)
  if setID == nil then return nil end
  for _, s in ipairs(FM.setsList()) do
    if s.id == setID then return s end
  end
  return nil
end

-- A set's name says fishing by a whole word: "Fishing", "Town Fishing", "Fisherman", "Angler". Not "FishFry Normal", a
-- fighting set named for its hero, nor "Mangle" (CharSheet.lua asks here too).
function FM.namedForFishing(name)
  if isSecret(name) or type(name) ~= "string" then return false end
  for w in strlower(name):gmatch("%a+") do
    if w == "fish" or w:find("^fishing") or w:find("^fisher") or w:find("^angler") or w:find("^angling") then return true end
  end
  return false
end

-- A fishing set: tagged for it on the character page, or untagged and named for it.
function FM.isFishingSet(set)
  if set == nil then return false end
  if type(set) ~= "table" or set.name == nil then
    set = findSetById(type(set) == "table" and set.id or set)
    if not set then return false end
  end
  local prof
  if type(ff.setProfession) == "function" then
    local ok, p = pcall(ff.setProfession, set)
    if ok then prof = p end
  end
  if prof == "fishing" then return true end
  if prof ~= nil then return false end
  return FM.namedForFishing(set.name)
end

function FM.fishingSets()
  local out = {}
  for _, s in ipairs(FM.setsList()) do
    if FM.isFishingSet(s) then out[#out + 1] = s end
  end
  return out
end

local function isFishingLook(outfitId)
  if outfitId == nil or type(ff.setLook) ~= "function" then return false end
  for _, s in ipairs(FM.fishingSets()) do
    local ok, lk = pcall(ff.setLook, s.id)
    if ok and lk and lk.outfit == outfitId then return true end
  end
  local fishSet = FM.findFishingSet()
  if fishSet then
    local ok, lk = pcall(ff.setLook, fishSet.id)
    if ok and lk and lk.outfit == outfitId then return true end
  end
  return false
end

function FM.findFishingSet()
  local sets = FM.setsList()
  if #sets == 0 then return nil end
  local db = FM.db()
  if db.fishingSet == false then return nil end -- user explicitly cycled to "Best pole only"
  if db.fishingSet ~= nil then
    for _, s in ipairs(sets) do
      -- a fishing set only: Change once kept any other set too (to Build 47), and putting that on ends Fishing Mode
      if (s.id == db.fishingSet or s.name == db.fishingSet) and FM.isFishingSet(s) then return s end
    end
  end
  -- Prefer explicitly tagged "fishing" sets first, then untagged fishing-keyword sets
  if type(ff.setProfession) == "function" then
    for _, s in ipairs(sets) do
      local ok, p = pcall(ff.setProfession, s)
      if ok and p == "fishing" then return s end
    end
  end
  for _, s in ipairs(sets) do
    if FM.isFishingSet(s) then return s end
  end
  return nil
end

-- The set you're in while all of it is on, as the character page tells it (two sets can hold the same gear); nil with a
-- piece changed by hand, so that comes back slot by slot. Without the page: the first worn.
function FM.wornSet()
  if type(ff.wornSet) == "function" then
    local ok, s = pcall(ff.wornSet)
    if ok then return s end
  end
  for _, s in ipairs(FM.setsList()) do
    if s.worn then return s end
  end
  return nil
end

-- The set you're in, all of it on or not, as { id, name, icon }; nil when it's a fishing set or there's none.
local function activeCombatSet()
  if type(ff.activeSet) ~= "function" then return nil end
  local ok, s = pcall(ff.activeSet)
  if not ok or type(s) ~= "table" or FM.isFishingSet(s) then return nil end
  return { id = s.id, name = s.name, icon = s.icon }
end

-- Whether a fishing set's gear is on, chosen or not.
local function fishingSetWorn()
  for _, s in ipairs(FM.setsList()) do
    if s.worn and FM.isFishingSet(s) then return true end
  end
  return false
end

-- The line saying why a set can't go on now, its tied talents not being able to change (CharSheet.lua's
-- C.talentSwitchBlock); nil when it can.
local function talentsBlock(set)
  if type(set) ~= "table" or type(ff.talentSwitchBlock) ~= "function" then return nil end
  local ok, why, msg = pcall(ff.talentSwitchBlock, set.id)
  return ok and why and msg or nil
end

local function setMacroFor(set)
  if type(set) ~= "table" or talentsBlock(set) then return nil end
  if type(ff.setMacro) == "function" then
    local ok, m = pcall(ff.setMacro, set)
    if ok and type(m) == "string" and m ~= "" then return m end
  end
  return (type(set.name) == "string" and set.name ~= "") and ("/equipset " .. set.name) or nil
end

function FM.enterMacro()
  local fishSet = FM.findFishingSet()
  return fishSet and setMacroFor(fishSet) or nil
end

-- What Change goes to after the set in use: the next fishing set, then nil ("Best pole only"). Never any other set:
-- putting one on is how Fishing Mode is left (FM.onSetEquipped).
local function nextOutfit(choices)
  local cur = FM.findFishingSet()
  if cur then
    for i, s in ipairs(choices) do
      if s.id == cur.id then return choices[i + 1] end
    end
  end
  return choices[1]
end

function FM.outfitTarget()
  local choices = FM.fishingSets()
  if #choices == 0 then return nil, nil, false end
  local cur = FM.findFishingSet()
  if #choices == 1 and cur and choices[1].id == cur.id and type(ff.lookMacro) == "function" then
    local ok, lm = pcall(ff.lookMacro, cur.id)
    if ok and type(lm) == "string" and lm ~= "" then
      return cur, "applyLook", true
    end
  end
  if #FM.setsList() <= 1 then return nil, nil, false end
  return nextOutfit(choices), "cycle", true
end

function FM.onOutfitClicked()
  if inCombat() then
    print_("Fishing outfit waits till the fight's over.")
    return
  end
  local b = FM.outfitBtn
  if b and b.pendingMode == "applyLook" then
    local no = talentsBlock(b.pendingTarget)
    if no then print_(no) return end
    if b.pendingTarget then FM.db().fishingSet = b.pendingTarget.id end
    FM.equipBestPole()
    FM.refreshTacklebox()
    return
  end
  -- the button's macro put the set on, unless it was armed empty (its talents couldn't change then, and can now)
  FM.cycleFishingSet(not (b and b:GetAttribute("macrotext") == ""))
end

function FM.cycleFishingSet(skipEquip)
  if inCombat() then
    print_("Fishing outfit waits till the fight's over.")
    return
  end
  local choices = FM.fishingSets()
  if #choices == 0 or #FM.setsList() <= 1 then return end
  local db = FM.db()
  local picked = nextOutfit(choices)
  local no = talentsBlock(picked)
  if no then print_(no) return end
  if picked then
    db.fishingSet = picked.id
    if not skipEquip then
      FM._internalSwap = true
      try(C_EquipmentSet and C_EquipmentSet.UseEquipmentSet, picked.id)
      FM._internalSwap = false
    end
    -- Look swaps only via secure button/macro (never direct insecure ChangeToOutfit)
    FM.equipBestPole()
  else
    db.fishingSet = false
    FM.equipBestPole()
  end
  FM.refreshTacklebox()
end

-- ---------------------------------------------------------- enter / exit Fishing Mode --

local function snapshotSlots()
  local snap = {}
  for slot = 1, 19 do
    local id = try(GetInventoryItemID, "player", slot)
    if id and not isSecret(id) then snap[slot] = tonumber(id) or id end
  end
  return snap
end

local function restoreSlots(snap)
  if type(snap) ~= "table" then return end
  -- the bags still show an item until the server answers: a pair of the same ring needs both its bag slots
  local used = {}
  for slot = 1, 19 do
    local want = snap[slot]
    if want then
      local cur = try(GetInventoryItemID, "player", slot)
      if not isSecret(cur) and cur ~= want then
        local bag, bagSlot = findInBags(want, used)
        if bag ~= nil and bagSlot ~= nil then
          used[bag * 100 + bagSlot] = true
          equipBagSlot(bag, bagSlot, slot)
        elseif type(EquipItemByName) == "function" then
          pcall(EquipItemByName, want, slot)
        end
      end
    end
  end
end
-- { [slot] = item id } put back on from the bags, out of a fight (CharSheet.lua's Mounted set uses it on dismount)
FM.restoreSlots = restoreSlots

-- The set you're in with a piece changed by hand: kept slot by slot, as no whole set. Looked at a moment after the
-- change, when no other set turned out to be going on (its pieces come one by one before the game says it's done).
FM.SETTLE = 2
local settleTurn = 0
local function settleCombat(id)
  settleTurn = settleTurn + 1
  local turn = settleTurn
  ns.after(FM.SETTLE, function()
    if turn ~= settleTurn or FM.active or inCombat() or FM.wornSet() or fishingSetWorn() or FM.equippedPole() then return end
    if type(ff.mountSwapped) == "function" and ff.mountSwapped() then return end
    local now = activeCombatSet()
    if not now or now.id ~= id then return end
    local db = FM.db()
    db.lastCombatSet, db.lastCombatSlots = nil, snapshotSlots()
  end)
end

function FM.recordCombatState()
  if FM.active then return end
  local db = FM.db()
  local fishSet = FM.findFishingSet()
  local worn = FM.wornSet()
  -- riding gear (CharSheet.lua's Mounted set) is never the combat gear to go back to
  if type(ff.mountSwapped) == "function" and ff.mountSwapped() then return end
  local active = activeCombatSet()
  local ride = active and type(ff.mountedSet) == "function" and ff.mountedSet() or nil
  if ride and ride.id == active.id then return end
  if active then db.lastCombatActive = active end
  if worn and not FM.isFishingSet(worn) and (not fishSet or worn.id ~= fishSet.id) then
    db.lastCombatSet = { id = worn.id, name = worn.name, icon = worn.icon }
    db.lastCombatSlots = snapshotSlots()
  elseif active and not worn then
    settleCombat(active.id)
  end
  local activeLook = type(ff.activeOutfit) == "function" and ff.activeOutfit() or nil
  if activeLook and not isFishingLook(activeLook) then
    db.lastCombatLook = activeLook
  end
end

function FM.enter(opts)
  local fromSetSwap = type(opts) == "table" and opts.fromSetSwap and true or false
  local speak = type(opts) == "table" and opts.speak and true or false
  local wasActive = FM.active and true or false
  local swapSet = type(opts) == "table" and opts.set or nil
  if inCombat() then
    if not fromSetSwap then print_("Fishing mode waits till the fight's over.") end
    return false
  end
  if fromSetSwap and FM.active then return false end
  local no = not fromSetSwap and talentsBlock(swapSet or FM.findFishingSet()) or nil
  if no then print_(no) return false end
  FM.recordCombatState()
  -- from the saddle: the gear to go back to is what the Mounted set took off, and Fishing Mode brings it back now
  local ride = not FM.active and type(ff.takeMountSwap) == "function" and ff.takeMountSwap() or nil
  local db = FM.db()
  local fishSet = swapSet or FM.findFishingSet()
  local worn = FM.wornSet()
  local wearingFish = fishingSetWorn() or (fishSet and worn and worn.id == fishSet.id)
  local activeLook = type(ff.activeOutfit) == "function" and ff.activeOutfit() or nil

  -- Save combat gear & transmog look snapshot (persisted across /reload)
  if not FM.active then
    db.combatActive = activeCombatSet() or db.lastCombatActive
    if not wearingFish then
      -- no whole set worn (an upgrade not saved to it yet): exactly what's worn, slot by slot, comes back
      db.combatSet = worn and { id = worn.id, name = worn.name, icon = worn.icon } or nil
      db.combatSlots = snapshotSlots()
      db.combatLook = (activeLook and not isFishingLook(activeLook)) and activeLook or db.lastCombatLook
    else
      if not db.combatSet and db.lastCombatSet then
        db.combatSet = { id = db.lastCombatSet.id, name = db.lastCombatSet.name, icon = db.lastCombatSet.icon }
      end
      if not db.combatSlots then
        db.combatSlots = db.lastCombatSlots or snapshotSlots()
      end
      if not db.combatLook then
        db.combatLook = (activeLook and not isFishingLook(activeLook)) and activeLook or db.lastCombatLook
      end
    end
  elseif not db.combatSlots then
    db.combatSlots = db.lastCombatSlots or snapshotSlots()
  end
  if ride then
    db.combatSet = ride.set and not FM.isFishingSet(ride.set) and ride.set or nil
    db.combatSlots = ride.slots
  end

  -- Equip Fishing Equipment Set + linked transmog Look (skip redundant swap when triggered by set swap)
  if not wasActive and speak and not FM._spokeStart then pcall(FM.speakStart) end
  if fishSet and not fromSetSwap then
    FM._internalSwap = true
    try(C_EquipmentSet and C_EquipmentSet.UseEquipmentSet, fishSet.id)
    FM._internalSwap = false
    if type(ff.applySetCompanion) == "function" then
      pcall(ff.applySetCompanion, fishSet.id, { skipItem = true })
    end
    -- Look swaps only via secure button/macro (never direct insecure ChangeToOutfit)
  end

  -- Equip best Fishing Pole
  FM.equipBestPole()

  -- Auto-enable Soft Target Interact (save original CVar once)
  if db.prevSoftInteract == nil then
    local prev = try(GetCVar, "SoftTargetInteract")
    db.prevSoftInteract = prev ~= nil and tostring(prev) or ""
  end
  if type(SetCVar) == "function" then
    pcall(SetCVar, "SoftTargetInteract", "3")
  end

  FM.active = true
  FM.pendingExit = false
  db.active = true
  db.boxHidden = nil
  FM.snapBags()
  FM.makeButton()
  FM.showTacklebox()
  if not wasActive and FM.playEnterAnim then FM.playEnterAnim() end
  pcall(rp.redraw)
  return true
end

function FM.exit(arg)
  local skipEquip, speak, keepCurrentGear
  if type(arg) == "table" then
    skipEquip = arg.skipEquip and true or false
    speak = arg.speak and true or false
    keepCurrentGear = arg.keepCurrentGear and true or false
  else
    skipEquip = arg and true or false
    speak = false
    keepCurrentGear = false
  end
  local db = FM.db()
  local no = not keepCurrentGear and talentsBlock(db.combatSet) or nil
  if no then print_(no) return false end
  if inCombat() then
    if skipEquip then
      -- Secure /equipset already swapped weapons mid-combat; finish remaining armor, look, CVar & UI after combat
      FM.pendingExit = true
      local S = ns.rpPieSets
      if db.combatSet and S and S.armourLeft and S.armourLeft(db.combatSet.id) then
        print_("Combat gear: the rest once the fight's over.")
      end
      -- Look swaps only via secure button/macro (never direct insecure ChangeToOutfit)
      return true
    end
    print_("Combat gear waits till the fight's over.")
    return false
  end
  -- dead, or in a cast: the game would refuse the gear, and the way back to it would be lost
  local why = not keepCurrentGear and type(ff.swapBlock) == "function" and ff.swapBlock() or nil
  if why then
    if not FM.pendingExit then
      if speak and why ~= "dead" then pcall(FM.speakDone) end -- now, on the click: chat needs it
      print_(why == "dead" and "Combat gear goes on once you're alive again." or "Combat gear goes on once your cast is done.")
    end
    FM.pendingExit = true
    ff.syncSwaps()
    return true
  end

  -- Speak BEFORE ClearOverrideBindings / hiding UI so the hardware event is not spent!
  if speak then
    pcall(FM.speakDone)
  end

  FM.disarmClick()
  FM.pendingExit = false

  -- Restore combat gear (Equipment Set + linked Look, or slot-by-slot snapshot)
  if not keepCurrentGear then
    local restoredSet = false
    if db.combatSet and type(C_EquipmentSet) == "table" then
      local name = try(C_EquipmentSet.GetEquipmentSetInfo, db.combatSet.id)
      if type(name) == "string" and name ~= "" then
        if not skipEquip then
          if type(ff.checkWorn) == "function" then ff.checkWorn(db.combatSet.id) end
          FM._internalSwap = true
          try(C_EquipmentSet.UseEquipmentSet, db.combatSet.id)
          FM._internalSwap = false
        end
        -- Look swaps only via secure button/macro (never direct insecure ChangeToOutfit)
        restoredSet = true
      end
    end
    if not restoredSet and type(db.combatSlots) == "table" then
      restoreSlots(db.combatSlots)
    end
    -- and the set you were in, all of it on or not, is the one you're in again
    local back = restoredSet and db.combatSet or db.combatActive
    if type(ff.chooseSet) == "function" then pcall(ff.chooseSet, back and back.id or nil) end
    if back and back.id ~= nil and type(ff.applySetCompanion) == "function" then
      pcall(ff.applySetCompanion, back.id, { skipItem = true })
    end
  end

  -- Restore exact previous SoftTargetInteract CVar
  if db.prevSoftInteract ~= nil and type(SetCVar) == "function" then
    pcall(SetCVar, "SoftTargetInteract", db.prevSoftInteract)
    db.prevSoftInteract = nil
  end

  FM.active = false
  FM.lureSnap = nil
  db.active = false
  db.combatSet = nil
  db.combatActive = nil
  db.combatSlots = nil
  db.combatLook = nil
  FM._spokeStart = false; FM.hideTacklebox()
  db.boxHidden = nil
  if ns.btnSkin and ns.btnSkin.getLastProfPanel and ns.btnSkin.setLastProfPanel
    and ns.btnSkin.getLastProfPanel() == "fishing" then
    ns.btnSkin.setLastProfPanel(nil)
  end
  if keepCurrentGear then FM.recordCombatState() end
  if ns.regionGear and type(ns.regionGear.onContextChanged) == "function" then
    pcall(ns.regionGear.onContextChanged, "fishing-exit")
  end
  pcall(rp.redraw)
  return true
end

-- Leaving it in a fight, dead or in a cast waits for the gear, with every other set that does (CharSheet.lua)
ff.swapWaits = type(ff.swapWaits) == "table" and ff.swapWaits or {}
table.insert(ff.swapWaits, { waiting = function() return FM.pendingExit end, go = function() FM.exit(false) end })

-- Auto-enter Fishing Mode when equipping a Fishing set; auto-exit cleanly when equipping any non-Fishing set.
function FM.onSetEquipped(setOrId, speak)
  if inCombat() or FM._internalSwap or setOrId == nil then return end
  local set = type(setOrId) == "table" and setOrId or findSetById(setOrId)
  if not set then return end
  -- the Mounted set going on or coming off by itself is no pick of the player's
  if type(ff.isMountSwap) == "function" and ff.isMountSwap(set.id) then return end
  -- (the game's own event reaches this file before the character page's)
  if type(ff.chooseSet) == "function" then pcall(ff.chooseSet, set.id) end
  if FM.isFishingSet(set) then
    if not FM.isActive() then
      FM.enter({ fromSetSwap = true, set = set, speak = speak })
    end
  else
    if FM.isActive() then
      FM.exit({ keepCurrentGear = true })
    else
      if ns.btnSkin and ns.btnSkin.getLastProfPanel and ns.btnSkin.setLastProfPanel
        and ns.btnSkin.getLastProfPanel() == "fishing" then
        ns.btnSkin.setLastProfPanel(nil)
      end
      FM.recordCombatState()
    end
  end
end

function FM.exitFromButton(skipEquip)
  return FM.exit({ skipEquip = skipEquip and true or false, speak = true })
end

function FM.exitFromPie(usedEquipSet)
  local res = FM.exit(usedEquipSet)
  wheel.close()
  return res
end

-- ------------------------------------------------ Combat Gear slice & Professions flip --

function FM.shouldShowCombatSlice()
  if FM.active then return true end
  local db = FM.db()
  if db.combatSet then
    local fishSet = FM.findFishingSet()
    if fishSet and fishSet.worn then return true end
  end
  return false
end

function FM.combatIcon()
  local db = FM.db()
  if db.combatSet and db.combatSet.icon then return db.combatSet.icon end
  return FM.FALLBACK_COMBAT_ICON
end

function FM.combatMacro()
  local db = FM.db()
  if db.combatSet and talentsBlock(db.combatSet) then return nil end
  local cond = db.combatSet and db.combatSet.id ~= nil and type(ff.talentCond) == "function"
    and ff.talentCond(db.combatSet.id) or nil
  local parts = {}
  if db.combatSet and type(db.combatSet.name) == "string" and db.combatSet.name ~= "" then
    parts[#parts + 1] = "/equipset " .. (cond and ("[" .. cond .. "] ") or "") .. db.combatSet.name
  end
  local lookLine
  if db.combatSet and db.combatSet.id ~= nil and type(ff.lookMacro) == "function" then
    local ok, m = pcall(ff.lookMacro, db.combatSet.id, true)
    if ok and type(m) == "string" and m ~= "" then lookLine = m end
  end
  if not lookLine and db.combatLook ~= nil and type(ff.lookMacroForOutfit) == "function" then
    local ok, m = pcall(ff.lookMacroForOutfit, db.combatLook, true)
    if ok and type(m) == "string" and m ~= "" then lookLine = m end
  end
  if not lookLine and db.lastCombatLook ~= nil and type(ff.lookMacroForOutfit) == "function" then
    local ok, m = pcall(ff.lookMacroForOutfit, db.lastCombatLook, true)
    if ok and type(m) == "string" and m ~= "" then lookLine = m end
  end
  if lookLine then
    local lookCond = cond or "nocombat"
    parts[#parts + 1] = lookLine:gsub("^/click ", "/click [" .. lookCond .. "] ")
  end
  if #parts == 0 then return nil end
  return table.concat(parts, "\n")
end

function FM.combatSlice()
  if not FM.shouldShowCombatSlice() then return nil end
  local db = FM.db()
  return {
    key = "combatgear",
    label = "Combat Gear",
    texture = FM.combatIcon(),
    macro = FM.combatMacro(),
    combatGear = true,
    lines = {},
    click = function(b, mouse, cast)
      if mouse == "RightButton" then
        rp.togglePicker(b.sit, b, wheel.placePicker, function() wheel.close() end)
        return
      end
      FM.exitFromPie(cast and FM.combatMacro() ~= nil)
    end,
    tip = function(tt)
      try(tt.SetText, tt, "Combat Gear")
      if db.combatSet and db.combatSet.name then
        try(tt.AddLine, tt, "Exit Fishing Mode & restore " .. db.combatSet.name .. ".", 1, 1, 1, true)
      else
        try(tt.AddLine, tt, "Exit Fishing Mode & restore combat gear.", 1, 1, 1, true)
      end
      try(tt.AddLine, tt, "Click or flick: swap back to combat gear.", 1, 0.82, 0, true)
      try(tt.Show, tt)
    end,
  }
end

-- 1-item secure ring for main T pie Combat Gear slice so held-flick runs /equipset even mid-combat!
FM.COMBAT_KIND = G.kind({
  match = function(sit) return sit.combatGear and sit.macro ~= nil end,
  items = function(sit)
    return { { label = sit.label, icon = sit.texture, macro = sit.macro, combatGear = true } }
  end,
  macro = function() return FM.combatMacro() end,
  released = function() FM.exitFromPie(true) end,
  clicked = function() FM.exitFromPie(false) end,
})

-- Professions -> Fishing slot handler: enters Fishing Mode, or focuses/re-shows Tacklebox / guides to main-pie Combat Gear
function FM.onProfFishing()
  if FM.active then
    if not (FM.frame and FM.frame:IsShown()) then
      FM.showTacklebox()
    else
      if not inCombat() and ns.btnSkin and ns.btnSkin.syncSecureOverlays then ns.btnSkin.syncSecureOverlays(FM.frame) end
      print_("Already in Fishing Mode \226\128\148 click Combat Gear on the main wheel to exit.")
    end
    return true
  end
  return FM.enter({ speak = true })
end

-- Professions -> Fishing slot descriptor (called by RpPieRing.lua's G.FLYOUT).
-- Always stays classic Trade_Fishing / "Fishing" (never duplicates the main T pie's Combat Gear slice).
function FM.profFishingItem(opt, known)
  local enterOpt = {}
  for k, v in pairs(opt) do enterOpt[k] = v end
  enterOpt.fishingEnter = true
  enterOpt.tip = function(tt)
    try(tt.SetText, tt, "Fishing")
    if not known then
      try(tt.AddLine, tt, "Fishing: not learned yet.", 0.5, 0.85, 1, true)
    elseif FM.active then
      try(tt.AddLine, tt, "Fishing Mode is active.", 1, 1, 1, true)
      try(tt.AddLine, tt, "Click or flick: show the Tacklebox. Use Combat Gear on the main wheel to exit.", 1, 0.82, 0, true)
    elseif inCombat() then
      try(tt.AddLine, tt, "Fishing mode waits till the fight's over.", 0.5, 0.85, 1, true)
    else
      try(tt.AddLine, tt, "Enter Fishing Mode: equips your fishing outfit & best pole and opens the Tacklebox.", 1, 1, 1, true)
      try(tt.AddLine, tt, "Click or flick: enter Fishing Mode. Right-click: pick a line.", 1, 0.82, 0, true)
    end
    try(tt.Show, tt)
  end
  -- its set's look, on the same click; never where the set itself can't go on for its talents (FM.enter says why)
  local set = known and not FM.active and type(ff.lookMacro) == "function" and FM.findFishingSet() or nil
  local look = set and not talentsBlock(set) and ff.lookMacro(set.id) or nil
  local cond = look and type(ff.talentCond) == "function" and ff.talentCond(set.id) or "nocombat"
  return {
    label = known and "Fishing" or "Fishing: not learned yet",
    opt = enterOpt,
    grey = not known,
    icon = FM.FISH_ICON,
    macro = look and (look:gsub("^/click ", "/click [" .. cond .. "] ")) or nil,
    fishingMode = "enter",
  }
end

-- ------------------------------------------------- periodic RP cast, catch & exit lines --

FM.EXIT_LABELS = {
  honorable  = "Back to Duty",
  boisterous = "Back to Action!",
  mystic     = "Back to Work",
  cunning    = "Back to Business",
  grim       = "Back to Work",
  jovial     = "Back to Work!",
  spiritual  = "Back to Duty",
  explorer   = "Back to the Trail",
  refined    = "Duty Calls",
  eccentric  = "Back to Mischief!",
  zealous    = "Back to Battle!",
  grizzled   = "Back to the Grind",
  humble     = "Back to Helping",
}

-- byVoice's entry for a voice, else its near voice's (RpVoices.lua's near), and theirs; nil when none has one.
local function inVoice(byVoice, voice)
  local k, seen = voice, {}
  while type(k) == "string" and not seen[k] do
    seen[k] = true
    local got = byVoice[k]
    if got ~= nil and not (type(got) == "table" and #got == 0) then return got end
    local v = V and type(V.voice) == "function" and V.voice(k) or nil
    k = v and v.near or nil
  end
  return nil
end

function FM.exitLabel()
  local voice
  if ns.rp and type(ns.rp.who) == "function" then
    local ok, who = pcall(ns.rp.who)
    if ok and type(who) == "table" and type(who.voice) == "string" and who.voice ~= "" then
      local c = type(ns.rp.charDB) == "function" and ns.rp.charDB() or nil
      local saved = type(c) == "table" and type(c.rpVoice) == "table" and c.rpVoice.voice or nil
      local validSaved = saved ~= nil and (not (V and V.voice) or V.voice(saved) ~= nil)
      -- rp.who() defaults to V.DEFAULT ("jovial") before a voice is saved; use neutral fallback when no voice is set
      if validSaved or who.voice ~= (V and V.DEFAULT or "jovial") then
        voice = who.voice
      end
    end
  end
  return (voice and inVoice(FM.EXIT_LABELS, voice)) or "Back to Work"
end

FM.startCache = {}
FM.catchCache = {}
FM.doneCache = {}

local function voiceSituation(cache, lineKey, label, who)
  local key = R.setKey(who) .. ":" .. who.strength .. ":" .. (who.raceName or "")
  if cache[key] then return cache[key] end
  local byVoice = C and C.LINES and C.LINES.ALL and C.LINES.ALL[lineKey]
  if type(byVoice) ~= "table" then return nil end
  local raw = inVoice(byVoice, who.voice) or byVoice[V and V.DEFAULT or "jovial"]
  if type(raw) ~= "table" or #raw == 0 then return nil end
  local lines = {}
  for _, e in ipairs(raw) do
    local made = V and V.make(e[2], who.race, who.strength, who.raceName) or e[2]
    local normed = R.norm({ e[1], made, e[3] })
    if normed then lines[#lines + 1] = normed end
  end
  local sit = { key = lineKey, label = label, lines = lines }
  cache[key] = sit
  return sit
end

local function startSituation(who)
  return voiceSituation(FM.startCache, "fishingstart", "Gone Fishin'", who)
end

local function catchSituation(who)
  return voiceSituation(FM.catchCache, "fishingcatch", "Fishing Catch", who)
end

local function doneSituation(who)
  return voiceSituation(FM.doneCache, "fishingdone", "Back to Work", who)
end

function FM.speakStart()
  if inCombat() then return false end
  if not (ns.rp and type(ns.rp.who) == "function" and type(ns.rp.say) == "function" and R) then return false end
  local okWho, who = pcall(ns.rp.who)
  if not okWho or type(who) ~= "table" then return false end
  local sit = startSituation(who)
  if not (sit and type(sit.lines) == "table" and #sit.lines > 0) then return false end
  local line = R.next(initDB(), who, sit, nil, ns.rp.targetFor(sit))
  if not line then return false end
  local err = ns.rp.say(line, ns.rp.channel(false, sit), false, sit)
  if err == nil then
    FM.lastLineAt, FM.lastLineKind = now(), nil; FM._spokeStart = true
    return true
  end
  return false
end

function FM.speakDone()
  if inCombat() then return false end
  if not (ns.rp and type(ns.rp.who) == "function" and type(ns.rp.say) == "function" and R) then return false end
  local okWho, who = pcall(ns.rp.who)
  if not okWho or type(who) ~= "table" then return false end
  local sit = doneSituation(who)
  if not (sit and type(sit.lines) == "table" and #sit.lines > 0) then return false end
  local line = R.next(initDB(), who, sit, nil, ns.rp.targetFor(sit))
  if not line then return false end
  local err = ns.rp.say(line, ns.rp.channel(false, sit), false, sit)
  return err == nil
end

-- A periodic line, kind "cast" or "catch", when the last one has rested (FM.LINE_REST, FM.SAME_REST). noClick: from an
-- event (a cast begun, loot come in), not the player's own press: the game takes /say only from a press, so it goes as
-- one /e (rp.say's "noclick"), or to your group when your lines go there. From a press it goes out as any line of yours
-- does (rp.say: /say or /e, and its animation).
function FM.maybeSpeak(kind, noClick)
  if not FM.active or inCombat() then return false end
  local t = now()
  if FM.lastLineAt then
    local rest = FM.lastLineKind == kind and FM.SAME_REST or FM.LINE_REST
    if (t - FM.lastLineAt) < rest then return false end
  end
  local who = rp.who()
  local sit
  if kind == "catch" then
    sit = catchSituation(who)
  else
    sit = R.find(rp.all(), "fishing")
  end
  if not (sit and type(sit.lines) == "table" and #sit.lines > 0) then return false end
  local ch = rp.channel(false, sit)
  -- WoW 12.0 hardware-event rule: open-world SAY/EMOTE/YELL require a hardware click (non-click events fail with UNKNOWN())
  if noClick and (ch == "SAY" or ch == "EMOTE" or ch == "YELL") then return false end
  local line = R.next(initDB(), who, sit, nil, rp.targetFor(sit))
  if not line then return false end
  local err = rp.say(line, ch, false, sit, noClick and "noclick" or nil)
  if err == nil then
    FM.lastLineAt, FM.lastLineKind = t, kind
    return true
  end
  return false
end

-- ------------------------------------------- taint-free Double-Right-Click cast & catch --

function FM.isChanneling()
  local spell = try(UnitChannelInfo, "player")
  -- 12.0: a secret channel name can't be lowered or compared (its OnUpdate callers aren't all in a pcall)
  return not isSecret(spell) and type(spell) == "string" and strlower(spell) == "fishing"
end

function FM.overWorld()
  if type(GetMouseFoci) == "function" then
    local foci = try(GetMouseFoci)
    if type(foci) == "table" then
      if #foci == 0 then return true end
      if #foci == 1 and foci[1] == WorldFrame then return true end
      return false
    end
  end
  if type(GetMouseFocus) == "function" then
    local f = try(GetMouseFocus)
    return f == nil or f == WorldFrame
  end
  return true
end

function FM.makeButton()
  if FM.btn then return FM.btn end
  if inCombat() then return nil end
  local b = newFrame("Button", FM.BTN_NAME, UIParent, "SecureActionButtonTemplate")
  if not b then return nil end
  FM.btn = b
  b:SetSize(1, 1)
  b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
  b:EnableMouse(false)
  b:RegisterForClicks("AnyDown", "AnyUp")
  b:SetAttribute("useOnKeyDown", false)
  b:SetAttribute("type", "macro")
  b:SetAttribute("macrotext", "/cast Fishing")
  b:SetScript("PostClick", function(_, _, down)
    if not down then pcall(FM.onCastClick) end
  end)
  return b
end

function FM.disarmClick()
  FM.armed = nil
  FM.secondDown = false
  FM.armUntil = nil
  FM.downInfo = nil
  if FM.btn and not inCombat() then
    try(ClearOverrideBindings, FM.btn)
  end
end

function FM.armClick()
  if not FM.active or inCombat() then return end
  local b = FM.makeButton()
  if not b then return end
  local mode = FM.isChanneling() and "catch" or "cast"
  FM.armSeq = (FM.armSeq or 0) + 1
  local seq = FM.armSeq
  FM.armed = mode
  FM.secondDown = false
  FM.armUntil = now() + FM.DOUBLE
  if mode == "cast" then
    b:SetAttribute("type", "macro")
    b:SetAttribute("macrotext", "/cast Fishing")
    try(SetOverrideBindingClick, b, true, "BUTTON2", FM.BTN_NAME)
  else
    try(SetOverrideBinding, b, true, "BUTTON2", "INTERACTTARGET")
  end
  after(FM.DOUBLE + 0.01, function()
    if FM.armSeq == seq and FM.armed then FM.disarmClick() end
  end)
end

-- Called from FantasyForceFishBtn PostClick on the 2nd right-click release (cast).
-- Speak BEFORE ClearOverrideBindings so the hardware event is not spent!
function FM.onCastClick()
  if FM.armed ~= "cast" then return end
  pcall(FM.maybeSpeak, "cast")
  FM.disarmClick()
end

function FM.onGlobalMouseDown(button)
  if button ~= "RightButton" or not FM.active or inCombat() then return end
  if FM.armed then
    if now() > (FM.armUntil or 0) then
      FM.disarmClick()
    else
      FM.secondDown = true
      return
    end
  end
  if not FM.overWorld() then
    FM.downInfo = nil
    return
  end
  local cx, cy = cursorPos()
  FM.downInfo = { t = now(), x = cx, y = cy }
end

function FM.onGlobalMouseUp(button)
  if button ~= "RightButton" then return end
  if FM.armed then
    if FM.armed == "catch" then
      local valid = FM.secondDown and now() <= (FM.armUntil or 0)
      if valid then pcall(FM.maybeSpeak, "catch") end
      FM.disarmClick()
      return
    end
    -- "cast" is handled & disarmed in FantasyForceFishBtn PostClick; if it didn't fire, disarm cleanly
    if not FM.secondDown or now() > (FM.armUntil or 0) then
      FM.disarmClick()
    end
    return
  end
  local d = FM.downInfo
  FM.downInfo = nil
  if not d or not FM.active or inCombat() then return end
  if not FM.overWorld() then return end
  local held = now() - d.t
  local cx, cy = cursorPos()
  local dx, dy = cx - d.x, cy - d.y
  if held > FM.MAX_HOLD or (dx * dx + dy * dy) > (FM.MAX_DRAG * FM.MAX_DRAG) then
    return
  end
  FM.armClick()
end

-- ------------------------------------------------- Tacklebox & Bait Supply UI --

local SIGN_BASE_X, SIGN_BASE_Y = 10, -24
local DANGLE_BASE_X, DANGLE_BASE_Y = 0, -24
local COOLER_BASE_X, COOLER_BASE_Y = 0, 5

local TOAST_RGB = {
  [0] = { 0.72, 0.72, 0.74 },
  [1] = { 0.96, 0.96, 0.90 },
  [2] = { 0.30, 0.98, 0.36 },
  [3] = { 0.40, 0.78, 1.00 },
  [4] = { 0.82, 0.54, 1.00 },
  [5] = { 1.00, 0.66, 0.22 },
}

local function makeAddTex(parent, texPath, layer, sublevel, r, g, b)
  local t = parent:CreateTexture(nil, layer or "OVERLAY", nil, sublevel or 4)
  t:SetTexture(texPath)
  try(t.SetBlendMode, t, "ADD")
  if r then try(t.SetVertexColor, t, r, g, b, 1) end
  t:SetAlpha(0)
  t:Hide()
  return t
end

local function paintBox(f, fillC, edgeC)
  local bg = f:CreateTexture(nil, "BACKGROUND", nil, -6)
  ui.paint(bg, fillC)
  bg:SetAllPoints(f)
  local top = f:CreateTexture(nil, "BACKGROUND", nil, -4)
  ui.paint(top, edgeC)
  top:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  top:SetHeight(1)
  local bot = f:CreateTexture(nil, "BACKGROUND", nil, -4)
  ui.paint(bot, edgeC)
  bot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  bot:SetHeight(1)
  local left = f:CreateTexture(nil, "BACKGROUND", nil, -4)
  ui.paint(left, edgeC)
  left:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
  left:SetWidth(1)
  local right = f:CreateTexture(nil, "BACKGROUND", nil, -4)
  ui.paint(right, edgeC)
  right:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  right:SetWidth(1)
  return bg, { top, bot, left, right }
end

local function closeOnEscapeSafe(f)
  f:HookScript("OnHide", function()
    if FM.active then FM.db().boxHidden = true end
  end)
  if ui.padClient and ui.padClient() then
    ui.closeOnEscape(f, true)
    return
  end
  -- Never touch UISpecialFrames on any client: use our own ESC override button while shown
  if type(SetOverrideBindingClick) ~= "function" or type(ClearOverrideBindings) ~= "function" then return end
  local name = f:GetName()
  if not name then return end
  local escBtn = newFrame("Button", name .. "Escape", UIParent)
  if not escBtn then return end
  try(escBtn.RegisterForClicks, escBtn, "AnyUp")
  escBtn:SetScript("OnClick", function()
    if FM.active then FM.db().boxHidden = true end
    f:Hide()
  end)
  local function bind()
    if inCombat() then return end
    try(ClearOverrideBindings, f)
    if f:IsShown() then try(SetOverrideBindingClick, f, true, "ESCAPE", escBtn:GetName()) end
  end
  f:HookScript("OnShow", bind)
  f:HookScript("OnHide", bind)
  FM.escRebind = bind
end

local function makeBaitSlot(hostWin, parent, idx, dragHandles)
  local b = newFrame("Button", nil, parent)
  if not b then return nil, nil end
  b:SetSize(FM.BAIT_SIZE, FM.BAIT_SIZE)
  local bg, borders = paintBox(b, { 0.08, 0.07, 0.06, 0.95 }, { 0.55, 0.44, 0.24, 0.95 })
  b.bg, b.borders = bg, borders
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
  b.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
  b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(b)
  hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
  try(hl.SetBlendMode, hl, "ADD")
  -- Stack count badge at bottom-right with dark pill backing for high contrast over any icon
  local pill = b:CreateTexture(nil, "OVERLAY", nil, 1)
  ui.paint(pill, { 0.05, 0.04, 0.03, 0.88 })
  pill:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
  pill:SetSize(18, 13)
  b.countPill = pill
  b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
  try(b.count.SetDrawLayer, b.count, "OVERLAY", 2)
  b.count:SetPoint("CENTER", pill, "CENTER", 0, 0)
  b.count:SetJustifyH("CENTER")
  b.count:SetTextColor(1, 0.98, 0.92)
  b.shimmerGlow = makeAddTex(b, FM.GLOW_TEX, "OVERLAY", 5, 1.00, 0.86, 0.38)
  b.shimmerGlow:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.shimmerGlow:SetSize(40, 40)
  b.shimmerTwinkle = makeAddTex(b, FM.TWINKLE_TEX, "OVERLAY", 6, 0.62, 0.96, 0.92)
  b.shimmerTwinkle:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.shimmerTwinkle:SetSize(22, 22)
  b:SetScript("OnEnter", function(self)
    if not (self.itemID and GameTooltip) then return end
    try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_RIGHT")
    try(GameTooltip.SetItemByID, GameTooltip, self.itemID)
    try(GameTooltip.Show, GameTooltip)
  end)
  b:SetScript("OnLeave", hideTooltip)
  b:Hide()
  local ov
  if ns.btnSkin and ns.btnSkin.attachSecureOverlay then
    ov = ns.btnSkin.attachSecureOverlay(hostWin, b, "FantasyForceFishBait" .. idx, {
      clicks = "LeftButtonUp",
      attrs = { type = "macro", macrotext = "" },
      postClick = function()
        if b.baitName then FM.lastBaitName = b.baitName end
        if b.itemID and FM.playBaitAnim then FM.playBaitAnim(b) end
      end,
      onCombatClick = function()
        print_("Bait waits until combat ends.")
      end,
      mirrorFields = { "shimmerGlow", "shimmerTwinkle", "icon", "count", "countPill", "borders", "bg" },
      dragHandles = dragHandles,
      onCreated = function(createdOv)
        if FM.baitButtons then FM.baitButtons[idx] = createdOv end
      end,
    })
  end
  return b, ov
end

function FM.formatLureStatus()
  local hasMH, mhExp, _, mhID = try(GetWeaponEnchantInfo)
  if hasMH and not isSecret(hasMH) then
    local name = (mhID and FM.ENCHANT_NAMES[tonumber(mhID) or 0]) or FM.lastBaitName or "Bait active"
    local ms = (type(mhExp) == "number" and not isSecret(mhExp)) and mhExp or 0
    local timeStr
    if ms >= 60000 then
      timeStr = tostring(ceil(ms / 60000)) .. "m left"
    elseif ms > 0 then
      timeStr = tostring(ceil(ms / 1000)) .. "s left"
    else
      timeStr = "active"
    end
    return name .. " \194\183 " .. timeStr, true
  end
  return "No bait active", false
end

-- Recessed wooden compartment tray: dark interior fill + antique-brass outer rim + subtle inner bevel
local function paintTray(f, fillC, edgeC)
  local bg, edges = paintBox(f, fillC, edgeC)
  local inTop = f:CreateTexture(nil, "BACKGROUND", nil, -3)
  ui.paint(inTop, { 0.01, 0.008, 0.005, 0.85 })
  inTop:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  inTop:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
  inTop:SetHeight(1)
  local inLeft = f:CreateTexture(nil, "BACKGROUND", nil, -3)
  ui.paint(inLeft, { 0.01, 0.008, 0.005, 0.75 })
  inLeft:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  inLeft:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
  inLeft:SetWidth(1)
  local inBot = f:CreateTexture(nil, "BACKGROUND", nil, -3)
  ui.paint(inBot, { 0.38, 0.28, 0.15, 0.42 })
  inBot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
  inBot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  inBot:SetHeight(1)
  return bg, edges
end

-- Warm Warcraft brass-framed action button (tactile, high-contrast, matches Tacklebox timber & clasps)
local function makeCraftBtn(parent, w, h, label, fillC, edgeC, textC, onClick, tipText, secureName, kind, isHero, hostWin, dragHandles, onCreated)
  local b = newFrame("Button", nil, parent)
  b:SetSize(w, h)
  local fs = b:CreateFontString(nil, "OVERLAY", h >= 25 and "GameFontNormal" or "GameFontNormalSmall")
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetTextColor(textC[1], textC[2], textC[3])
  b.labelText = fs
  b.Text = fs
  try(b.SetFontString, b, fs)
  b:SetText(label)
  if not secureName and onClick then
    b:SetScript("OnClick", function() pcall(onClick) end)
  end
  if tipText then ui.tip(b, label, tipText) end
  if ns.btnSkin then
    ns.btnSkin.skinButton(b, {
      kind = kind or "button",
      hero = isHero and true or false,
      fontSize = isHero and 14 or nil,
      fill = fillC,
      edge = edgeC,
      text = textC,
      label = fs,
    })
  else
    local bg, edges = paintBox(b, fillC, edgeC)
    b.bg, b.edges = bg, edges
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    ui.paint(hl, { 1, 0.86, 0.42, 0.18 })
  end
  local ov
  if secureName and ns.btnSkin and ns.btnSkin.attachSecureOverlay then
    ov = ns.btnSkin.attachSecureOverlay(hostWin or parent, b, secureName, {
      clicks = { "AnyDown", "AnyUp" },
      attrs = { type = "macro", macrotext = "" },
      clearMacroOnCombat = true,
      preClick = function(_, _, down) if not down then FM._internalSwap = true end end,
      postClick = function(_, mouse, down) if not down then FM._internalSwap = false; pcall(onClick, b, mouse) end end,
      onCombatClick = function(_, mouse) pcall(onClick, b, mouse) end,
      mirrorText = true,
      mirrorFields = { "labelText", "Text" },
      dragHandles = dragHandles,
      onCreated = onCreated,
    })
  end
  return b, ov
end

function FM.makeTacklebox()
  if FM.frame ~= nil then return FM.frame or nil end
  local f = newFrame("Frame", "FantasyForceFishingTacklebox", UIParent)
  FM.frame = f or false
  if not f then return nil end
  local W = FM.WIN_W
  local INSET_X = 28
  local IW = W - INSET_X * 2 -- 254px cleanly inside the carved oak frame & nautical rope
  local TOP_H = 63           -- natural aspect height of top oak rail + brass latch + teal header + brass moulding
  local BOT_H = 26           -- natural aspect height of bottom rope + oak rail + brass clasps
  local V_TOP = 208 / 1024   -- exact bottom of horizontal brass divider moulding in FishTackleBg.tga
  local V_BOT = 938 / 1024   -- exact top of bottom rope trim in FishTackleBg.tga

  f:SetSize(W, 321)
  try(f.SetFrameStrata, f, "MEDIUM")
  try(f.SetFrameLevel, f, 30)
  try(f.SetClampedToScreen, f, true)
  try(f.SetDontSavePosition, f, true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:Hide()
  if ui and ui.addDropShadow then ui.addDropShadow(f, { pad = 26, oy = -5, alpha = 0.66 }) end

  -- Hand-painted Classic WoW wooden angler's tackle box (3-slice vertical stretch so clasps/latch never distort)
  local bgTop = f:CreateTexture(nil, "BACKGROUND", nil, -7)
  bgTop:SetTexture(FM.BG_TEX)
  bgTop:SetTexCoord(0, 1, 0, V_TOP)
  bgTop:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  bgTop:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  bgTop:SetHeight(TOP_H)

  local bgMid = f:CreateTexture(nil, "BACKGROUND", nil, -7)
  bgMid:SetTexture(FM.BG_TEX)
  bgMid:SetTexCoord(0, 1, V_TOP, V_BOT)
  bgMid:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -TOP_H)
  bgMid:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, BOT_H)

  local bgBot = f:CreateTexture(nil, "BACKGROUND", nil, -7)
  bgBot:SetTexture(FM.BG_TEX)
  bgBot:SetTexCoord(0, 1, V_BOT, 1)
  bgBot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
  bgBot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  bgBot:SetHeight(BOT_H)
  FM.bgTex, FM.bgMid, FM.bgBot = bgTop, bgMid, bgBot

  -- Title drag handle (covers top oak rail, latch & teal header; excludes close button)
  local drag = newFrame("Frame", nil, f)
  drag:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  drag:SetPoint("TOPRIGHT", f, "TOPRIGHT", -52, 0)
  drag:SetHeight(56)
  drag:EnableMouse(true)
  drag:RegisterForDrag("LeftButton")
  drag:SetScript("OnDragStart", function() f:StartMoving() end)
  drag:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    if ns.btnSkin and ns.btnSkin.snapFrame then ns.btnSkin.snapFrame(f) end
    local point, _, relPoint, px, py = f:GetPoint(1)
    FM.db().pos = { point = point or "CENTER", relPoint = relPoint or point or "CENTER", x = num(px, 0), y = num(py, 0) }
  end)
  FM.dragHandle = drag

  -- Dedicated lightweight OnUpdate animation host (attached only while animations or Fishing channel are active)
  local animFrame = newFrame("Frame", nil, f)
  animFrame:EnableMouse(false)
  FM.animFrame = animFrame

  -- Hand-painted burnished-brass angler's medallion overlapping the top-left corner clasp
  local crestWrap = newFrame("Frame", nil, f)
  crestWrap:SetSize(48, 48)
  crestWrap:SetPoint("TOPLEFT", f, "TOPLEFT", -5, 5)
  try(crestWrap.SetFrameLevel, crestWrap, 36)
  crestWrap:EnableMouse(false)
  local crestGlow = makeAddTex(crestWrap, FM.GLOW_TEX, "OVERLAY", 1, 1.00, 0.86, 0.42)
  crestGlow:SetPoint("CENTER", crestWrap, "CENTER", 0, 0)
  crestGlow:SetSize(66, 66)
  local crestInner = newFrame("Frame", nil, crestWrap)
  crestInner:SetSize(48, 48)
  crestInner:SetPoint("CENTER", crestWrap, "CENTER", 0, 0)
  crestInner:EnableMouse(false)
  local crestTex = crestInner:CreateTexture(nil, "OVERLAY")
  crestTex:SetAllPoints(crestInner)
  crestTex:SetTexture(FM.CREST_TEX)
  FM.crestWrap, FM.crestInner, FM.crestTex, FM.crestGlow = crestWrap, crestInner, crestTex, crestGlow

  -- Hand-painted askew "Gone Fishin'" wooden sign perched on top of the Tacklebox
  local signWrap = newFrame("Frame", nil, f)
  signWrap:SetSize(212, 106)
  signWrap:SetPoint("BOTTOM", f, "TOP", SIGN_BASE_X, SIGN_BASE_Y)
  try(signWrap.SetFrameLevel, signWrap, 35)
  signWrap:EnableMouse(true)
  try(signWrap.SetHitRectInsets, signWrap, 16, 16, 14, 12)
  signWrap:RegisterForDrag("LeftButton")
  signWrap:SetScript("OnDragStart", function() f:StartMoving() end)
  signWrap:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    if ns.btnSkin and ns.btnSkin.snapFrame then ns.btnSkin.snapFrame(f) end
    local point, _, relPoint, px, py = f:GetPoint(1)
    FM.db().pos = { point = point or "CENTER", relPoint = relPoint or point or "CENTER", x = num(px, 0), y = num(py, 0) }
  end)
  local signTex = signWrap:CreateTexture(nil, "OVERLAY")
  signTex:SetAllPoints(signWrap)
  signTex:SetTexture(FM.SIGN_TEX)
  FM.signWrap, FM.signTex = signWrap, signTex

  -- Hand-painted WoW-themed bait & lures hanging off the top-right brass corner clasp
  local dangleWrap = newFrame("Frame", nil, f)
  dangleWrap:SetSize(118, 118)
  dangleWrap:SetPoint("TOP", f, "TOPRIGHT", DANGLE_BASE_X, DANGLE_BASE_Y)
  try(dangleWrap.SetFrameLevel, dangleWrap, 35)
  dangleWrap:EnableMouse(false)
  local dangleTex = dangleWrap:CreateTexture(nil, "OVERLAY")
  dangleTex:SetAllPoints(dangleWrap)
  dangleTex:SetTexture(FM.DANGLE_TEX)
  FM.dangleWrap, FM.dangleTex = dangleWrap, dangleTex

  -- Header band: "Fishing Mode" (left of center latch) + live status pill + X button (right of center latch)
  local titleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  titleText:SetPoint("LEFT", f, "TOPLEFT", 48, -40)
  titleText:SetText("Fishing Mode")
  titleText:SetTextColor(1.00, 0.88, 0.36)
  if ns.btnSkin and ns.btnSkin.styleText then
    ns.btnSkin.styleText(titleText, "title", { size = 14, color = { 1.00, 0.88, 0.36 } })
  end
  FM.titleText = titleText

  local closeBtn = newFrame("Button", nil, f)
  closeBtn:SetSize(22, 22)
  closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -INSET_X, -29)
  closeBtn:SetScript("OnClick", function() pcall(FM.exit, false) end)
  ui.tip(closeBtn, "Exit Fishing Mode", "Restore combat gear & close the Tacklebox.")
  if ns.btnSkin then
    ns.btnSkin.skinClose(closeBtn)
  else
    paintBox(closeBtn, { 0.38, 0.09, 0.08, 0.96 }, { 0.88, 0.70, 0.34, 0.98 })
    local closeX = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    closeX:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
    closeX:SetText("X")
    closeX:SetTextColor(1.00, 0.90, 0.42)
  end
  local closeOv
  if ns.btnSkin and ns.btnSkin.attachSecureOverlay then
    closeOv = ns.btnSkin.attachSecureOverlay(f, closeBtn, "FantasyForceFishCloseBtn", {
      clicks = { "AnyDown", "AnyUp" },
      attrs = { type = "macro", macrotext = "" },
      clearMacroOnCombat = true,
      preClick = function(_, _, down) if not down then FM._internalSwap = true end end,
      postClick = function(_, _, down) if not down then FM._internalSwap = false; pcall(FM.exit, not inCombat() and FM.db().combatSet ~= nil) end end,
      onCombatClick = function()
        FM.hideTacklebox()
        print_("Combat gear waits until combat ends.")
      end,
      dragHandles = { drag, signWrap },
      onCreated = function(ov) FM.closeBtn = ov end,
    })
  end
  FM.closeBtnVisual = closeBtn
  FM.closeBtn = closeOv or closeBtn

  local statusBadge = newFrame("Frame", nil, f)
  statusBadge:SetSize(58, 20)
  statusBadge:SetPoint("RIGHT", closeBtn, "LEFT", -5, 0)
  local statusText = statusBadge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  statusText:SetPoint("CENTER", statusBadge, "CENTER", 0, 0)
  statusText:SetText("Ready")
  statusText:SetTextColor(0.54, 0.98, 0.68)
  if ns.btnSkin and ns.btnSkin.skinPlaque then
    ns.btnSkin.skinPlaque(statusBadge, {
      fill = { 0.04, 0.13, 0.09, 0.96 },
      edge = { 0.34, 0.78, 0.54, 0.96 },
      text = { 0.54, 0.98, 0.68 },
      label = statusText,
      padX = 20,
      minW = 58,
      maxW = 86,
      shadow = false,
    })
  else
    local sBg, sEdges = paintBox(statusBadge, { 0.04, 0.13, 0.09, 0.96 }, { 0.34, 0.78, 0.54, 0.95 })
    statusBadge.bg, statusBadge.edges = sBg, sEdges
  end
  -- statusText initialized above
  -- statusText configured above
  local statusGlow = makeAddTex(statusBadge, FM.GLOW_TEX, "OVERLAY", 5, 0.26, 0.88, 1.00)
  statusGlow:SetPoint("CENTER", statusBadge, "CENTER", 0, 0)
  statusGlow:SetSize(88, 34)
  FM.statusBadge, FM.statusText, FM.statusGlow = statusBadge, statusText, statusGlow

  -- Section 1: Recessed Pole & Bait Status compartment
  local poleCard = newFrame("Frame", nil, f)
  poleCard:SetPoint("TOPLEFT", f, "TOPLEFT", INSET_X, -69)
  poleCard:SetSize(IW, 48)
  paintTray(poleCard, { 0.06, 0.045, 0.034, 0.92 }, { 0.64, 0.49, 0.25, 0.90 })
  local poleGlow = makeAddTex(poleCard, FM.GLOW_TEX, "OVERLAY", 5, 0.48, 0.96, 0.78)
  poleGlow:SetPoint("CENTER", poleCard, "LEFT", 20, 0)
  poleGlow:SetSize(96, 44)
  local poleTwinkle = makeAddTex(poleCard, FM.TWINKLE_TEX, "OVERLAY", 6, 1.00, 0.92, 0.54)
  poleTwinkle:SetPoint("CENTER", poleCard, "LEFT", 32, 0)
  poleTwinkle:SetSize(24, 24)
  FM.poleCard, FM.poleGlow, FM.poleTwinkle = poleCard, poleGlow, poleTwinkle

  local poleSlot = newFrame("Frame", nil, poleCard)
  poleSlot:SetSize(34, 34)
  poleSlot:SetPoint("LEFT", poleCard, "LEFT", 7, 0)
  local _, pEdges = paintBox(poleSlot, { 0.04, 0.03, 0.025, 1 }, { 0.80, 0.64, 0.32, 0.96 })
  FM.poleEdges = pEdges
  local poleIcon = poleSlot:CreateTexture(nil, "ARTWORK")
  poleIcon:SetPoint("TOPLEFT", poleSlot, "TOPLEFT", 1, -1)
  poleIcon:SetPoint("BOTTOMRIGHT", poleSlot, "BOTTOMRIGHT", -1, 1)
  poleIcon:SetTexture(FM.FISH_ICON)
  poleIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  FM.poleIcon = poleIcon

  local poleName = poleCard:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  poleName:SetPoint("TOPLEFT", poleSlot, "TOPRIGHT", 8, -2)
  poleName:SetWidth(IW - 56)
  poleName:SetJustifyH("LEFT")
  try(poleName.SetWordWrap, poleName, false)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(poleName, "rowName") end
  FM.poleName = poleName

  local baitStatus = poleCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  baitStatus:SetPoint("BOTTOMLEFT", poleSlot, "BOTTOMRIGHT", 8, 2)
  baitStatus:SetWidth(IW - 56)
  baitStatus:SetJustifyH("LEFT")
  try(baitStatus.SetWordWrap, baitStatus, false)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(baitStatus, "rowSub") end
  FM.baitStatus = baitStatus

  -- Section 2: Bait & Lure Supply Compartment
  local baitHead = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  baitHead:SetPoint("TOPLEFT", f, "TOPLEFT", INSET_X + 2, -124)
  baitHead:SetText("Bait & Lure Supply")
  baitHead:SetTextColor(1.00, 0.86, 0.32)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(baitHead, "section", { color = { 1.00, 0.86, 0.32 } }) end

  local baitSub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  baitSub:SetPoint("TOPRIGHT", f, "TOPRIGHT", -(INSET_X + 2), -124)
  baitSub:SetText("1-click to apply")
  baitSub:SetTextColor(0.84, 0.78, 0.66)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(baitSub, "rowSub") end

  local baitWell = newFrame("Frame", nil, f)
  baitWell:SetPoint("TOPLEFT", f, "TOPLEFT", INSET_X, -139)
  baitWell:SetSize(IW, 51)
  paintTray(baitWell, { 0.035, 0.026, 0.020, 0.93 }, { 0.56, 0.43, 0.22, 0.88 })
  FM.baitWell = baitWell

  local emptyText = baitWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  emptyText:SetPoint("CENTER", baitWell, "CENTER", 0, 0)
  emptyText:SetText("No baits or lures in bags.")
  emptyText:SetTextColor(0.84, 0.78, 0.66)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(emptyText, "rowSub") end
  emptyText:Hide()
  FM.emptyText = emptyText

  FM.baitVisuals = {}
  FM.baitButtons = {}
  for i = 1, FM.MAX_BAITS do
    local bVis, bOv = makeBaitSlot(f, baitWell, i, { drag, signWrap })
    FM.baitVisuals[i] = bVis
    FM.baitButtons[i] = bOv or bVis
  end

  -- Section 3: RP Fishing Outfit compartment
  local outfitBox = newFrame("Frame", nil, f)
  outfitBox:SetPoint("TOPLEFT", baitWell, "BOTTOMLEFT", 0, -7)
  outfitBox:SetSize(IW, 30)
  paintTray(outfitBox, { 0.06, 0.045, 0.034, 0.92 }, { 0.60, 0.46, 0.24, 0.88 })
  FM.outfitBox = outfitBox

  local outfitText = outfitBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  outfitText:SetPoint("LEFT", outfitBox, "LEFT", 8, 0)
  outfitText:SetWidth(IW - 72)
  outfitText:SetJustifyH("LEFT")
  try(outfitText.SetWordWrap, outfitText, false)
  outfitText:SetTextColor(0.95, 0.91, 0.82)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(outfitText, "chip") end
  FM.outfitText = outfitText

  local changeBtn, changeOv = makeCraftBtn(
    outfitBox, 58, 22, "Change",
    { 0.22, 0.15, 0.09, 0.96 }, { 0.78, 0.60, 0.30, 0.95 }, { 1.00, 0.88, 0.38 },
    function() FM.onOutfitClicked() end,
    "Cycle which Equipment Set Fishing Mode equips.",
    "FantasyForceFishOutfitBtn", nil, nil, f, { drag, signWrap },
    function(ov) FM.changeBtn = ov; FM.outfitBtn = ov end
  )
  changeBtn:SetPoint("RIGHT", outfitBox, "RIGHT", -4, 0)
  FM.changeBtnVisual = changeBtn
  FM.outfitBtnVisual = changeBtn
  FM.changeBtn = changeOv or changeBtn
  FM.outfitBtn = changeOv or changeBtn

  -- Section 4: Footer (RP-voice "Back to Work" exit button + 1-click Cooler fold/unfold toggle + 2x Right-Click hint)
  local footer = newFrame("Frame", nil, f)
  footer:SetPoint("TOPLEFT", outfitBox, "BOTTOMLEFT", 0, -8)
  footer:SetSize(IW, 54)
  FM.footer = footer

  local exitBtn, exitOv = makeCraftBtn(
    footer, 148, 34, FM.exitLabel(),
    { 0.34, 0.10, 0.07, 0.97 }, { 0.88, 0.70, 0.34, 0.98 }, { 1.00, 0.90, 0.42 },
    function() FM.exitFromButton(not inCombat() and FM.db().combatSet ~= nil) end,
    nil,
    "FantasyForceFishExitBtn", "button", true, f, { drag, signWrap },
    function(ov) FM.exitBtn = ov; FM.combatBtn = ov end
  )
  ui.tip(exitBtn, FM.exitLabel, "Close Fishing UI, equip your combat gear & transmog look, and say a line in your RP voice.")
  exitBtn:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, 0)
  FM.exitBtnVisual = exitBtn
  FM.combatBtnVisual = exitBtn
  FM.exitBtn = exitOv or exitBtn
  FM.combatBtn = exitOv or exitBtn

  local coolerBtn = makeCraftBtn(
    footer, 100, 34, "Cooler",
    { 0.07, 0.14, 0.20, 0.97 }, { 0.46, 0.76, 0.92, 0.96 }, { 0.90, 0.96, 1.00 },
    function() FM.toggleCooler() end,
    "Fold or unfold the docked Fishing Cooler icebox underneath the Tacklebox.",
    nil, "button", true
  )
  coolerBtn:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, 0)
  FM.coolerBtn = coolerBtn

  local hintText = footer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  hintText:SetPoint("TOP", footer, "TOP", 0, -40)
  hintText:SetText("2x Right-Click: Cast & Catch")
  hintText:SetTextColor(0.86, 0.80, 0.68)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(hintText, "rowSub") end
  FM.hintText = hintText

  -- Floating quality-tinted "+1 <Fish Name>" catch toast (rises cleanly above Cooler slot/header)
  local toastWrap = newFrame("Frame", nil, f)
  toastWrap:SetSize(188, 24)
  try(toastWrap.SetFrameLevel, toastWrap, 42)
  toastWrap:EnableMouse(false)
  toastWrap:SetAlpha(0)
  toastWrap:Hide()
  local toastText = toastWrap:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  toastText:SetPoint("CENTER", toastWrap, "CENTER", 0, 0)
  toastText:SetJustifyH("CENTER")
  toastText:SetTextColor(0.96, 0.96, 0.90)
  local toastBg, toastEdges
  if ns.btnSkin and ns.btnSkin.skinPlaque then
    local pk = ns.btnSkin.skinPlaque(toastWrap, {
      fill = { 0.04, 0.07, 0.10, 0.96 },
      edge = { 0.52, 0.80, 0.96, 0.96 },
      text = { 0.96, 0.96, 0.90 },
      label = toastText,
      padX = 28,
      minW = 132,
      maxW = 264,
    })
    toastBg = pk and pk.fillTex or nil
  else
    toastBg, toastEdges = paintBox(toastWrap, { 0.03, 0.05, 0.07, 0.88 }, { 0.52, 0.80, 0.96, 0.90 })
  end
  -- toastText configured above
  FM.catchToastWrap, FM.catchToast, FM.catchToastBg, FM.catchToastEdges = toastWrap, toastText, toastBg, toastEdges

  -- Restore saved position (or place neatly on the right-center of screen)
  local pos = FM.db().pos
  f:ClearAllPoints()
  if type(pos) == "table" and type(pos.point) == "string" then
    f:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, num(pos.x, 0), num(pos.y, 0))
  else
    f:SetPoint("CENTER", UIParent, "CENTER", 260, 40)
  end

  f:SetScript("OnHide", function()
    hideTooltip()
    if FM.resetAnims then FM.resetAnims() end
    if FM.cooler and FM.cooler:IsShown() then FM.cooler:Hide() end
  end)
  closeOnEscapeSafe(f)
  if ns.btnSkin and ns.btnSkin.addResizeGrip then
    ns.btnSkin.addResizeGrip(f, "fishing", {
      offsetX = -8,
      offsetY = 8,
      onResize = function() FM.syncCoolerVisibility(true) end,
    })
  end
  FM.makeCooler(f)
  return f
end

-- --------------------------------------------------- Docked Fishing Cooler UI --

local function styleCraftBtn(b, fillC, edgeC, textC)
  if not b then return end
  if b._ffBtnSkin and ns.btnSkin then
    ns.btnSkin.setButtonStyle(b, { fill = fillC, edge = edgeC, text = textC }, true)
    return
  end
  if b.bg then ui.paint(b.bg, fillC) end
  if b.edges then
    for _, e in ipairs(b.edges) do ui.paint(e, edgeC) end
  end
  if b.labelText and textC then b.labelText:SetTextColor(textC[1], textC[2], textC[3]) end
end

local function makeCoolerSlot(parent, idx)
  local b = newFrame("Button", "FantasyForceFishCoolerSlot" .. idx, parent)
  if not b then return nil end
  b:SetSize(FM.COOLER_SIZE, FM.COOLER_SIZE)
  b:RegisterForClicks("LeftButtonUp")
  local bg, borders = paintBox(b, { 0.04, 0.05, 0.065, 0.96 }, { 0.55, 0.65, 0.75, 0.95 })
  b.bg, b.borders = bg, borders
  local iconWrap = newFrame("Frame", nil, b)
  iconWrap:SetSize(FM.COOLER_SIZE - 4, FM.COOLER_SIZE - 4)
  iconWrap:SetPoint("CENTER", b, "CENTER", 0, 0)
  iconWrap:EnableMouse(false)
  b.iconWrap = iconWrap
  b.icon = iconWrap:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints(iconWrap)
  b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

  -- Additive ice-gold catch burst (FavorGlow + FavorRing, hidden & 0 alpha at rest)
  b.burstGlow = makeAddTex(b, FM.GLOW_TEX, "OVERLAY", 5, 0.78, 0.94, 1.00)
  b.burstGlow:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.burstGlow:SetSize(44, 44)
  b.burstRing = makeAddTex(b, FM.RING_TEX, "OVERLAY", 6, 1.00, 0.90, 0.56)
  b.burstRing:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.burstRing:SetSize(32, 32)

  -- Warm frost-gold hover frame
  local hoverGlow = b:CreateTexture(nil, "OVERLAY", nil, 0)
  ui.paint(hoverGlow, { 1.00, 0.88, 0.48, 0.24 })
  hoverGlow:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  hoverGlow:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  hoverGlow:Hide()
  b.hoverGlow = hoverGlow

  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(b)
  hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
  try(hl.SetBlendMode, hl, "ADD")

  -- Obsidian + antique-gold-rimmed bottom-right stack count pill (House count-badge rule)
  local pillWrap = newFrame("Frame", nil, b)
  pillWrap:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
  pillWrap:SetSize(18, 14)
  try(pillWrap.SetFrameLevel, pillWrap, (b:GetFrameLevel() or 32) + 2)
  pillWrap:EnableMouse(false)
  local pillBg, pillEdges = paintBox(pillWrap, { 0.04, 0.04, 0.05, 0.95 }, { 0.88, 0.72, 0.30, 0.96 })
  b.countPill, b.countPillBg, b.countPillEdges = pillWrap, pillBg, pillEdges
  b.count = pillWrap:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
  try(b.count.SetDrawLayer, b.count, "OVERLAY", 3)
  b.count:SetPoint("CENTER", pillWrap, "CENTER", 0, 0)
  b.count:SetJustifyH("CENTER")
  b.count:SetTextColor(1.00, 0.98, 0.92)

  b:SetScript("OnEnter", function(self)
    if self.hoverGlow then self.hoverGlow:Show() end
    for _, e in ipairs(self.borders) do ui.paint(e, { 1.00, 0.88, 0.45, 1.00 }) end
    if not (self.itemID and GameTooltip) then return end
    local cx = FM.cooler and FM.cooler:GetCenter()
    local sw = num(try(UIParent.GetWidth, UIParent), 1440)
    local flipLeft = cx and cx > sw * 0.62
    try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_NONE")
    try(GameTooltip.ClearAllPoints, GameTooltip)
    if FM.cooler then
      if flipLeft then
        try(GameTooltip.SetPoint, GameTooltip, "TOPRIGHT", FM.cooler, "TOPLEFT", -8, -80)
      else
        try(GameTooltip.SetPoint, GameTooltip, "TOPLEFT", FM.cooler, "TOPRIGHT", 8, -80)
      end
    else
      try(GameTooltip.SetOwner, GameTooltip, self, flipLeft and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
    end
    if self.useBagTip and self.bag ~= nil and self.slot ~= nil and type(GameTooltip.SetBagItem) == "function" then
      try(GameTooltip.SetBagItem, GameTooltip, self.bag, self.slot)
    else
      try(GameTooltip.SetItemByID, GameTooltip, self.itemID)
    end
    local sc = num(self.sessionCount, 0)
    if sc > 0 then
      try(GameTooltip.AddLine, GameTooltip, "Caught this session: " .. tostring(sc), 0.68, 0.92, 1.00, false)
    end
    try(GameTooltip.Show, GameTooltip)
  end)
  b:SetScript("OnLeave", function(self)
    if self.hoverGlow then self.hoverGlow:Hide() end
    local qc = QUALITY_RGB[self.itemQuality or 1] or QUALITY_RGB[1]
    for _, e in ipairs(self.borders) do ui.paint(e, { qc[1], qc[2], qc[3], 0.96 }) end
    hideTooltip()
  end)
  b:SetScript("OnClick", function(self)
    if not self.itemID then return end
    if ns.btnSkin and ns.btnSkin.handleItemClick then
      if ns.btnSkin.handleItemClick(self.itemLink, self.itemName, self.itemID) then return end
    end
    if try(IsShiftKeyDown) and type(ChatEdit_InsertLink) == "function" then
      local link = self.itemLink
      if not (type(link) == "string" and link ~= "") then
        local _, infoLink = getItemInfo(self.itemID)
        link = infoLink
      end
      if type(link) == "string" and link ~= "" then
        try(ChatEdit_InsertLink, link)
      end
    end
  end)
  b:Hide()
  return b
end

function FM.makeCooler(parent)
  if FM.cooler ~= nil then return FM.cooler or nil end
  parent = parent or FM.frame
  if not parent then return nil end
  local c = newFrame("Frame", "FantasyForceFishingCooler", parent)
  FM.cooler = c or false
  if not c then return nil end

  local W = FM.WIN_W
  local INSET_X = 28
  local IW = W - INSET_X * 2 -- 254px matching Tacklebox interior
  local TOP_H = 79           -- natural aspect height of frosted oak top rail + brass docking straps + glacier header + divider
  local BOT_H = 24           -- natural aspect height of bottom braided rope + oak rail + brass clasps
  local V_TOP = 260 / 1024   -- exact bottom of horizontal frosted oak/brass divider in FishCoolerBg.tga
  local V_BOT = 946 / 1024   -- exact top of bottom braided rope trim in FishCoolerBg.tga

  c:SetSize(W, 191)
  try(c.SetFrameStrata, c, "MEDIUM")
  try(c.SetFrameLevel, c, 31)
  c:EnableMouse(true)
  -- Physically latched/strapped directly beneath the Tacklebox so dragging moves both together
  c:SetPoint("TOP", parent, "BOTTOM", COOLER_BASE_X, COOLER_BASE_Y)
  c:Hide()
  if ui and ui.addDropShadow then ui.addDropShadow(c, { pad = 24, oy = -5, alpha = 0.64, level = 29 }) end

  -- 3-slice vertical backdrop so top frost/straps & bottom clasps never distort at 0, 1, or 2+ rows
  local bgTop = c:CreateTexture(nil, "BACKGROUND", nil, -7)
  bgTop:SetTexture(FM.COOLER_BG_TEX)
  bgTop:SetTexCoord(0, 1, 0, V_TOP)
  bgTop:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
  bgTop:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, 0)
  bgTop:SetHeight(TOP_H)

  local bgMid = c:CreateTexture(nil, "BACKGROUND", nil, -7)
  bgMid:SetTexture(FM.COOLER_BG_TEX)
  bgMid:SetTexCoord(0, 1, V_TOP, V_BOT)
  bgMid:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -TOP_H)
  bgMid:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 0, BOT_H)

  local bgBot = c:CreateTexture(nil, "BACKGROUND", nil, -7)
  bgBot:SetTexture(FM.COOLER_BG_TEX)
  bgBot:SetTexCoord(0, 1, V_BOT, 1)
  bgBot:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 0, 0)
  bgBot:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 0, 0)
  bgBot:SetHeight(BOT_H)
  FM.coolerBgTop, FM.coolerBgMid, FM.coolerBgBot = bgTop, bgMid, bgBot

  -- Header mode tabs: Session (N) + In Bags (M) + compact Clear button (Session tab only)
  local tabSession = makeCraftBtn(
    c, 98, 21, "Session (0)",
    { 0.08, 0.17, 0.24, 0.97 }, { 0.56, 0.84, 0.98, 0.98 }, { 0.95, 0.98, 1.00 },
    function() FM.setCoolerTab("session") end,
    "Fish, trunks, and catches looted during this Fishing Mode session.",
    nil, "pill"
  )
  tabSession:SetPoint("TOPLEFT", c, "TOPLEFT", INSET_X, -44)
  FM.coolerTabSession = tabSession

  local tabBags = makeCraftBtn(
    c, 94, 21, "In Bags (0)",
    { 0.06, 0.08, 0.11, 0.94 }, { 0.44, 0.50, 0.56, 0.90 }, { 0.82, 0.88, 0.94 },
    function() FM.setCoolerTab("bags") end,
    "Raw fish (and session catches) currently carried in your bags.",
    nil, "pill"
  )
  tabBags:SetPoint("LEFT", tabSession, "RIGHT", 4, 0)
  FM.coolerTabBags = tabBags

  local clearBtn = makeCraftBtn(
    c, 48, 21, "Clear",
    { 0.28, 0.09, 0.08, 0.95 }, { 0.80, 0.62, 0.30, 0.95 }, { 1.00, 0.90, 0.46 },
    function() FM.clearSession() end,
    "Clear the Fishing Cooler session log.",
    nil, "pill"
  )
  clearBtn:SetPoint("TOPRIGHT", c, "TOPRIGHT", -INSET_X, -44)
  FM.coolerClearBtn = clearBtn

  -- Recessed chilled catch slot well
  local well = newFrame("Frame", nil, c)
  well:SetPoint("TOPLEFT", c, "TOPLEFT", INSET_X, -84)
  well:SetSize(IW, 56)
  paintTray(well, { 0.035, 0.045, 0.058, 0.93 }, { 0.44, 0.60, 0.72, 0.86 })
  FM.coolerWell = well

  local emptyText = well:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  emptyText:SetPoint("CENTER", well, "CENTER", 0, 0)
  emptyText:SetText("Cast a line to fill the cooler.")
  emptyText:SetTextColor(0.86, 0.92, 0.96)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(emptyText, "rowSub") end
  emptyText:Hide()
  FM.coolerEmptyText = emptyText

  FM.coolerSlots = {}
  for i = 1, FM.COOLER_MAX_SLOTS do
    FM.coolerSlots[i] = makeCoolerSlot(well, i)
  end

  -- 1-line Summary Footer strip
  local foot = newFrame("Frame", nil, c)
  foot:SetPoint("TOPLEFT", well, "BOTTOMLEFT", 0, -5)
  foot:SetSize(IW, 22)
  FM.coolerFooter = foot

  local footText = foot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  footText:SetPoint("LEFT", foot, "LEFT", 10, 0)
  footText:SetPoint("RIGHT", foot, "RIGHT", -10, 0)
  footText:SetJustifyH("CENTER")
  try(footText.SetWordWrap, footText, false)
  footText:SetTextColor(0.92, 0.96, 1.00)
  if ns.btnSkin and ns.btnSkin.skinPlaque then
    ns.btnSkin.skinPlaque(foot, {
      fill = { 0.045, 0.068, 0.095, 0.96 },
      edge = { 0.48, 0.72, 0.88, 0.94 },
      text = { 0.92, 0.96, 1.00 },
      label = footText,
      fixedWidth = true,
      shadow = false,
    })
  else
    paintBox(foot, { 0.04, 0.05, 0.068, 0.90 }, { 0.36, 0.48, 0.58, 0.80 })
  end
  FM.coolerFooterText = footText

  -- footText initialized above
  -- footText anchored above
  -- footText styled above
  FM.coolerFooterText = footText

  return c
end

-- ----------------------------------------- Tactile Pure-Lua OnUpdate Animations --

local DROP_DUR = 0.36
local DROP_ARC_H = 32
local DROPLET_SPECS = {
  { vx = -46, vy = 82,  g = -310, size = 12, rot = -3.2, tex = "TWINKLE_TEX" },
  { vx = -22, vy = 104, g = -330, size = 14, rot = -2.0, tex = "GLOW_TEX" },
  { vx =   4, vy = 114, g = -340, size = 11, rot =  1.8, tex = "TWINKLE_TEX" },
  { vx =  26, vy = 98,  g = -325, size = 13, rot =  2.4, tex = "GLOW_TEX" },
  { vx =  48, vy = 78,  g = -305, size = 10, rot =  3.5, tex = "TWINKLE_TEX" },
}

FM.anim = {
  drop = nil,
  splash = nil,
  coolerThump = nil,
  coolerBtnGlow = nil,
  slotPops = {},
  baitShimmers = {},
  toast = nil,
  sign = nil,
  dangle = nil,
  pole = nil,
  crest = nil,
  cooler = nil,
  channeling = false,
  channelPhase = 0,
}

local function ensureDropWidgets()
  if not FM.frame then return end
  if not FM.dropFish then
    local df = newFrame("Frame", nil, FM.frame)
    if df then
      df:SetSize(36, 36)
      try(df.SetFrameStrata, df, "MEDIUM")
      try(df.SetFrameLevel, df, 48)
      df:EnableMouse(false)
      df:SetAlpha(0)
      df:Hide()
      local glow = makeAddTex(df, FM.GLOW_TEX, "BACKGROUND", 0, 0.72, 0.94, 1.00)
      glow:SetPoint("CENTER", df, "CENTER", 0, 0)
      glow:SetSize(52, 52)
      local icon = df:CreateTexture(nil, "ARTWORK")
      icon:SetAllPoints(df)
      icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
      df.icon = icon
      df.glow = glow
      FM.dropFish, FM.dropFishIcon, FM.dropFishGlow = df, icon, glow
    end
  end
  if not FM.splashHost then
    local sh = newFrame("Frame", nil, FM.frame)
    if sh then
      sh:SetSize(1, 1)
      try(sh.SetFrameStrata, sh, "MEDIUM")
      try(sh.SetFrameLevel, sh, 49)
      sh:EnableMouse(false)
      sh:Hide()
      local ring = makeAddTex(sh, FM.RING_TEX, "OVERLAY", 5, 0.45, 0.88, 1.00)
      ring:SetPoint("CENTER", sh, "CENTER", 0, 0)
      ring:SetSize(24, 24)
      local drops = {}
      for i, spec in ipairs(DROPLET_SPECS) do
        local d = makeAddTex(sh, FM[spec.tex], "OVERLAY", 6, 0.62, 0.94, 1.00)
        d:SetPoint("CENTER", sh, "CENTER", 0, 0)
        d:SetSize(spec.size, spec.size)
        drops[i] = d
      end
      FM.splashHost, FM.splashRing, FM.splashDrops = sh, ring, drops
    end
  end
  if FM.coolerBtn and not FM.coolerBtnGlow then
    local cg = makeAddTex(FM.coolerBtn, FM.GLOW_TEX, "OVERLAY", 5, 0.82, 0.95, 0.72)
    cg:SetPoint("CENTER", FM.coolerBtn, "CENTER", 0, 0)
    cg:SetSize(112, 40)
    FM.coolerBtnGlow = cg
  end
end

local function clearDropVisuals()
  if FM.dropFish then
    FM.dropFish:SetAlpha(0)
    try(FM.dropFish.SetScale, FM.dropFish, 1.0)
    FM.dropFish:Hide()
  end
  if FM.dropFishGlow then
    FM.dropFishGlow:SetAlpha(0)
    FM.dropFishGlow:Hide()
  end
  if FM.dropFishIcon then
    try(FM.dropFishIcon.SetRotation, FM.dropFishIcon, 0)
  end
end

local function clearSplashVisuals()
  if FM.splashRing then
    FM.splashRing:SetAlpha(0)
    FM.splashRing:Hide()
  end
  if FM.splashDrops then
    for _, d in ipairs(FM.splashDrops) do
      d:SetAlpha(0)
      d:Hide()
      try(d.SetRotation, d, 0)
    end
  end
  if FM.splashHost then
    FM.splashHost:Hide()
  end
end

local function clearCoolerBtnGlow()
  if FM.coolerBtnGlow then
    FM.coolerBtnGlow:SetAlpha(0)
    FM.coolerBtnGlow:Hide()
  end
end

local function restoreCoolerRest()
  if FM.cooler and FM.frame then
    FM.cooler:ClearAllPoints()
    FM.cooler:SetPoint("TOP", FM.frame, "BOTTOM", COOLER_BASE_X, COOLER_BASE_Y)
  end
end

local function restoreSignRest()
  if FM.signWrap and FM.frame then
    FM.signWrap:ClearAllPoints()
    FM.signWrap:SetPoint("BOTTOM", FM.frame, "TOP", SIGN_BASE_X, SIGN_BASE_Y)
  end
  if FM.signTex then try(FM.signTex.SetRotation, FM.signTex, 0) end
end

local function restoreDangleRest()
  if FM.dangleWrap and FM.frame then
    FM.dangleWrap:ClearAllPoints()
    FM.dangleWrap:SetPoint("TOP", FM.frame, "TOPRIGHT", DANGLE_BASE_X, DANGLE_BASE_Y)
  end
  if FM.dangleTex then try(FM.dangleTex.SetRotation, FM.dangleTex, 0) end
end

local function clearSlotAnimVisuals(b)
  if not b then return end
  if b.iconWrap then try(b.iconWrap.SetScale, b.iconWrap, 1.0) end
  if b.burstGlow then b.burstGlow:SetAlpha(0); b.burstGlow:Hide() end
  if b.burstRing then b.burstRing:SetAlpha(0); b.burstRing:Hide() end
end

local function clearBaitAnimVisuals(b)
  if not b then return end
  if b.shimmerGlow then b.shimmerGlow:SetAlpha(0); b.shimmerGlow:Hide() end
  if b.shimmerTwinkle then
    b.shimmerTwinkle:SetAlpha(0)
    b.shimmerTwinkle:Hide()
    try(b.shimmerTwinkle.SetRotation, b.shimmerTwinkle, 0)
  end
end

function FM.hasActiveAnim()
  local a = FM.anim
  if a.drop or a.splash or a.coolerThump or a.coolerBtnGlow then return true end
  if a.channeling or a.toast or a.sign or a.dangle or a.pole or a.crest or a.cooler then return true end
  if next(a.slotPops) ~= nil or next(a.baitShimmers) ~= nil then return true end
  return false
end

function FM.stopAnimDriver()
  if FM.animFrame then
    FM.animFrame:SetScript("OnUpdate", nil)
  end
end

function FM.onAnimUpdate(_, dt)
  dt = min(max(num(dt, 0), 0), 0.05)
  FM.stepAnim(dt)
end

function FM.syncAnimDriver()
  if FM.animFrame and FM.frame and FM.frame:IsShown() and FM.hasActiveAnim() then
    if not FM.animFrame:GetScript("OnUpdate") then
      FM.animFrame:SetScript("OnUpdate", FM.onAnimUpdate)
    end
  else
    FM.stopAnimDriver()
  end
end

function FM.resetAnims()
  local a = FM.anim
  for idx in pairs(a.slotPops) do
    clearSlotAnimVisuals(FM.coolerSlots and FM.coolerSlots[idx])
    a.slotPops[idx] = nil
  end
  for b in pairs(a.baitShimmers) do
    clearBaitAnimVisuals(b)
    a.baitShimmers[b] = nil
  end
  a.drop, a.splash, a.coolerThump, a.coolerBtnGlow = nil, nil, nil, nil
  a.toast, a.sign, a.dangle, a.pole, a.crest, a.cooler = nil, nil, nil, nil, nil, nil
  a.channeling, a.channelPhase = false, 0
  clearDropVisuals()
  clearSplashVisuals()
  clearCoolerBtnGlow()
  if FM.catchToastWrap then
    FM.catchToastWrap:SetAlpha(0)
    FM.catchToastWrap:Hide()
  end
  restoreSignRest()
  restoreDangleRest()
  if FM.poleGlow then FM.poleGlow:SetAlpha(0); FM.poleGlow:Hide() end
  if FM.poleTwinkle then
    FM.poleTwinkle:SetAlpha(0)
    FM.poleTwinkle:Hide()
    try(FM.poleTwinkle.SetRotation, FM.poleTwinkle, 0)
  end
  if FM.crestInner then try(FM.crestInner.SetScale, FM.crestInner, 1.0) end
  if FM.crestGlow then FM.crestGlow:SetAlpha(0); FM.crestGlow:Hide() end
  if FM.statusGlow then FM.statusGlow:SetAlpha(0); FM.statusGlow:Hide() end
  if FM.cooler and FM.frame then
    FM.cooler:ClearAllPoints()
    FM.cooler:SetPoint("TOP", FM.frame, "BOTTOM", COOLER_BASE_X, COOLER_BASE_Y)
    FM.cooler:SetAlpha(1)
  end
  FM.stopAnimDriver()
end

function FM.playDangle(mode, dur)
  if not (FM.frame and FM.frame:IsShown() and FM.dangleWrap) then return end
  FM.anim.dangle = { t = 0, dur = dur or 0.45, mode = mode or "bait" }
  FM.syncAnimDriver()
end

local function triggerCatchLanding(st, remDt)
  local a = FM.anim
  clearDropVisuals()

  -- 1. Ice-water splash ring + 5 gravity droplets at the landing slot or Cooler button
  if FM.splashHost then
    local rel = (st.target and st.target:IsVisible()) and st.target
      or ((FM.cooler and FM.cooler:IsShown()) and FM.cooler)
      or FM.coolerBtn or FM.footer or FM.frame
    if rel then
      FM.splashHost:ClearAllPoints()
      FM.splashHost:SetPoint("CENTER", rel, "CENTER", 0, 0)
      FM.splashHost:Show()
      a.splash = { t = 0, ringDur = 0.38, dropDur = 0.42, rel = rel, _useDt = remDt }
    end
  end

  -- 2. Cooler plop thump (open Cooler) or icy-gold flash on folded Cooler button
  if (st.landMode == "slot" or st.landMode == "cooler") and FM.cooler and FM.cooler:IsShown() and not a.cooler then
    a.coolerThump = { t = 0, dur = 0.28, _useDt = remDt }
  elseif st.landMode == "button" and FM.coolerBtnGlow then
    a.coolerBtnGlow = { t = 0, dur = 0.40, _useDt = remDt }
  end

  -- 3. Caught slot spring pop (1.28x -> 1.0x) + ice-gold burst
  if st.hitSlot and st.hitIdx and st.hitSlot:IsShown() and st.hitSlot.itemID == st.itemID then
    a.slotPops[st.hitIdx] = { t = 0, popDur = 0.35, burstDur = 0.45, _useDt = remDt }
  end

  -- 4. Rising quality-tinted "+1 <Fish Name>" floating toast (~20px over 1.4s)
  if FM.catchToastWrap and FM.catchToast and st.toastRel then
    a.toast = { t = 0, dur = 1.40, rel = st.toastRel, baseY = st.toastBaseY or 4, _useDt = remDt }
  end

  -- 5. Playful spring bob on Gone Fishin' sign and hanging lures
  if FM.signWrap then a.sign = { t = 0, dur = 0.50, _useDt = remDt } end
  if FM.dangleWrap then a.dangle = { t = 0, dur = 0.50, mode = "catch", _useDt = remDt } end
end

function FM.playEnterAnim()
  if not (FM.frame and FM.frame:IsShown()) then return end
  local a = FM.anim
  if FM.signWrap then a.sign = { t = 0, dur = 0.78, mode = "nod" } end
  if FM.dangleWrap then a.dangle = { t = 0, dur = 0.72, mode = "bait" } end
  FM.syncAnimDriver()
end

function FM.playCatchAnim(itemID, qty, name, quality, icon)
  if not (FM.frame and FM.frame:IsShown()) then return end
  ensureDropWidgets()
  local a = FM.anim

  -- Find the caught fish's Cooler slot (if Cooler is open/shown & item is present)
  local hitSlot, hitIdx
  if FM.cooler and FM.cooler:IsShown() and FM.coolerSlots then
    for i = 1, FM.COOLER_MAX_SLOTS do
      local b = FM.coolerSlots[i]
      if b and b:IsShown() and b.itemID == itemID then
        hitSlot, hitIdx = b, i
        break
      end
    end
  end

  local targetFrame, landMode
  if hitSlot then
    targetFrame, landMode = hitSlot, "slot"
  elseif FM.cooler and FM.cooler:IsShown() then
    targetFrame, landMode = FM.cooler, "cooler"
  elseif FM.coolerBtn then
    targetFrame, landMode = FM.coolerBtn, "button"
  else
    targetFrame, landMode = FM.frame, "frame"
  end

  local fishIcon = icon
  if not fishIcon and hitSlot and hitSlot.icon then
    fishIcon = try(hitSlot.icon.GetTexture, hitSlot.icon)
  end
  if not fishIcon then
    local sess = FM.sessionTable()
    local srec = sess and sess[itemID]
    fishIcon = (srec and srec.icon) or resolveItemIcon(itemID, nil, FM.FISH_ICON)
  end

  -- Prepare rising quality-tinted "+1 <Fish Name>" toast (rises on landing at t = 0.36s)
  local toastRel, toastBaseY
  if FM.catchToastWrap and FM.catchToast then
    local label = "+" .. tostring(max(1, floor(num(qty, 1)))) .. " " .. tostring(name or "Fish")
    local tc = TOAST_RGB[quality or 1] or TOAST_RGB[1]
    if FM.catchToastWrap._ffPlaqueSkin and ns.btnSkin then
      ns.btnSkin.setPlaqueText(FM.catchToastWrap, label, {
        fill = { 0.04, 0.07, 0.10, 0.96 },
        edge = { tc[1], tc[2], tc[3], 0.94 },
        text = tc,
      }, { padX = 28, minW = 132, maxW = 264 })
    else
      FM.catchToast:SetText(label)
      FM.catchToast:SetTextColor(tc[1], tc[2], tc[3])
      if FM.catchToastEdges then
        for _, e in ipairs(FM.catchToastEdges) do ui.paint(e, { tc[1], tc[2], tc[3], 0.90 }) end
      end
      FM.catchToastWrap:SetWidth(max(120, min(260, #label * 7 + 22)))
    end
    -- toast edges & width set above
    if hitSlot then
      toastRel, toastBaseY = hitSlot, 4
    elseif FM.cooler and FM.cooler:IsShown() then
      toastRel, toastBaseY = FM.cooler, 2
    else
      toastRel, toastBaseY = FM.footer or FM.frame, 4
    end
    FM.catchToastWrap:ClearAllPoints()
    FM.catchToastWrap:SetPoint("BOTTOM", toastRel, "TOP", 0, toastBaseY)
    FM.catchToastWrap:SetAlpha(0)
    FM.catchToastWrap:Hide()
  end

  -- Stage 1: Parabolic fish drop arc (0.00s -> 0.36s) into caught slot or folded Cooler button
  if FM.dropFish and FM.dropFishIcon and targetFrame then
    FM._dropSide = -(FM._dropSide or -1)
    local startX, startY = 32 * FM._dropSide, 76
    local fcx = try(FM.frame.GetCenter, FM.frame)
    local tcx = try(targetFrame.GetCenter, targetFrame)
    if type(fcx) == "number" and type(tcx) == "number" then
      local dx = fcx - tcx
      if abs(dx) >= 20 then
        startX = max(-56, min(56, dx * 0.65))
      end
    end
    FM.dropFishIcon:SetTexture(fishIcon)
    try(FM.dropFishIcon.SetRotation, FM.dropFishIcon, 0)
    FM.dropFish:ClearAllPoints()
    FM.dropFish:SetPoint("CENTER", targetFrame, "CENTER", startX, startY)
    try(FM.dropFish.SetScale, FM.dropFish, 0.95)
    FM.dropFish:SetAlpha(1)
    FM.dropFish:Show()
    if FM.dropFishGlow then
      FM.dropFishGlow:SetAlpha(0.55)
      FM.dropFishGlow:Show()
    end
    a.drop = {
      t = 0,
      dur = DROP_DUR,
      startX = startX,
      startY = startY,
      arcH = DROP_ARC_H,
      dir = startX <= 0 and -1 or 1,
      target = targetFrame,
      landMode = landMode,
      hitSlot = hitSlot,
      hitIdx = hitIdx,
      itemID = itemID,
      toastRel = toastRel,
      toastBaseY = toastBaseY,
    }
  else
    triggerCatchLanding({
      target = targetFrame,
      landMode = landMode,
      hitSlot = hitSlot,
      hitIdx = hitIdx,
      itemID = itemID,
      toastRel = toastRel,
      toastBaseY = toastBaseY,
    }, 0)
  end

  FM.syncAnimDriver()
end

function FM.playBaitAnim(baitBtn)
  if not (FM.frame and FM.frame:IsShown()) then return end
  local a = FM.anim
  if baitBtn and baitBtn.shimmerGlow and baitBtn.shimmerTwinkle then
    a.baitShimmers[baitBtn] = { t = 0, dur = 0.55 }
  end
  if FM.poleCard and FM.poleGlow and FM.poleTwinkle then
    a.pole = { t = 0, dur = 0.55 }
  end
  if FM.crestInner and FM.crestGlow then
    a.crest = { t = 0, dur = 0.55 }
  end
  FM.playDangle("bait", 0.45)
  FM.syncAnimDriver()
end

function FM.stepAnim(dt)
  dt = num(dt, 0)
  if dt < 0 then dt = 0 end
  local a = FM.anim

  -- 0. Stage 1: Parabolic Fish Drop Arc (0.00s -> 0.36s)
  if a.drop then
    local st = a.drop
    st.t = st.t + dt
    if st.t < st.dur and FM.dropFish and FM.frame and FM.frame:IsShown() then
      local u = st.t / st.dur
      local x = st.startX * (1 - u)
      local y = st.startY * (1 - u) + 4 * st.arcH * u * (1 - u)
      local s
      if u < 0.45 then
        s = 0.95 + 0.23 * sin((u / 0.45) * (pi * 0.5))
      else
        local v = (u - 0.45) / 0.55
        s = 1.18 - 0.30 * (v * v)
      end
      local rot = st.dir * (0.61 * u - 0.14 * sin(u * pi))
      local rel = (st.target and st.target:IsVisible()) and st.target
        or ((FM.cooler and FM.cooler:IsShown()) and FM.cooler)
        or FM.coolerBtn or FM.frame
      FM.dropFish:ClearAllPoints()
      FM.dropFish:SetPoint("CENTER", rel, "CENTER", x, y)
      try(FM.dropFish.SetScale, FM.dropFish, s)
      FM.dropFish:SetAlpha(1)
      FM.dropFish:Show()
      if FM.dropFishIcon then try(FM.dropFishIcon.SetRotation, FM.dropFishIcon, rot) end
      if FM.dropFishGlow then
        FM.dropFishGlow:SetAlpha(0.55 + 0.30 * sin(u * pi))
        FM.dropFishGlow:Show()
      end
    else
      local rem = max(0, st.t - st.dur)
      a.drop = nil
      if FM.frame and FM.frame:IsShown() then
        triggerCatchLanding(st, rem)
      else
        clearDropVisuals()
      end
    end
  end

  -- 0b. Stage 2: Ice-water splash ring (0.38s) + 5 gravity droplets (0.42s)
  if a.splash then
    local st = a.splash
    local step = st._useDt ~= nil and st._useDt or dt
    st._useDt = nil
    st.t = st.t + step
    if st.t < st.dropDur and FM.splashHost and FM.frame and FM.frame:IsShown() then
      local rel = (st.rel and st.rel:IsVisible()) and st.rel or FM.coolerBtn or FM.footer or FM.frame
      FM.splashHost:ClearAllPoints()
      FM.splashHost:SetPoint("CENTER", rel, "CENTER", 0, 0)
      FM.splashHost:Show()

      if FM.splashRing then
        if st.t < st.ringDur then
          local u = st.t / st.ringDur
          local easeOut = 1 - (1 - u) ^ 2
          local alpha = u < 0.12 and (u / 0.12) or ((1 - (u - 0.12) / 0.88) ^ 1.7)
          FM.splashRing:SetSize(22 + 54 * easeOut, 22 + 54 * easeOut)
          FM.splashRing:SetAlpha(0.90 * alpha)
          FM.splashRing:Show()
        else
          FM.splashRing:SetAlpha(0)
          FM.splashRing:Hide()
        end
      end

      if FM.splashDrops then
        local u = st.t / st.dropDur
        local alpha = u < 0.10 and (u / 0.10) or ((1 - (u - 0.10) / 0.90) ^ 1.5)
        for i, d in ipairs(FM.splashDrops) do
          local spec = DROPLET_SPECS[i]
          local dx = spec.vx * st.t
          local dy = spec.vy * st.t + 0.5 * spec.g * st.t * st.t
          local sz = spec.size * (1 - 0.30 * u)
          d:ClearAllPoints()
          d:SetPoint("CENTER", FM.splashHost, "CENTER", dx, dy)
          d:SetSize(sz, sz)
          d:SetAlpha(0.95 * alpha)
          try(d.SetRotation, d, spec.rot * st.t)
          d:Show()
        end
      end
    else
      clearSplashVisuals()
      a.splash = nil
    end
  end

  -- 0c. Stage 2: Cooler plop thump (0.28s damped vertical recoil, settles to exact (0, 5))
  if a.coolerThump then
    local st = a.coolerThump
    local step = st._useDt ~= nil and st._useDt or dt
    st._useDt = nil
    st.t = st.t + step
    if a.cooler or not (FM.cooler and FM.cooler:IsShown() and FM.frame) then
      a.coolerThump = nil
      if not a.cooler then restoreCoolerRest() end
    elseif st.t < st.dur then
      local u = st.t / st.dur
      local dy = -3.5 * sin(u * pi) * exp(-4 * u)
      FM.cooler:ClearAllPoints()
      FM.cooler:SetPoint("TOP", FM.frame, "BOTTOM", COOLER_BASE_X, COOLER_BASE_Y + dy)
    else
      restoreCoolerRest()
      a.coolerThump = nil
    end
  end

  -- 0d. Stage 2: Folded Cooler button icy-gold glow flash (0.40s)
  if a.coolerBtnGlow then
    local st = a.coolerBtnGlow
    local step = st._useDt ~= nil and st._useDt or dt
    st._useDt = nil
    st.t = st.t + step
    if st.t < st.dur and FM.coolerBtnGlow and FM.coolerBtn and FM.coolerBtn:IsShown() then
      local u = st.t / st.dur
      local s = sin(u * pi)
      FM.coolerBtnGlow:SetSize(108 + 26 * u, 38 + 14 * u)
      FM.coolerBtnGlow:SetAlpha(0.90 * (s ^ 1.2))
      FM.coolerBtnGlow:Show()
    else
      clearCoolerBtnGlow()
      a.coolerBtnGlow = nil
    end
  end

  -- 1. Cooler slot pop (1.28x -> 1.0x over 0.35s) + ice-gold burst (0.45s)
  for idx, st in pairs(a.slotPops) do
    local b = FM.coolerSlots and FM.coolerSlots[idx]
    local step = st._useDt ~= nil and st._useDt or dt
    st._useDt = nil
    st.t = st.t + step
    if not b or not b:IsShown() then
      clearSlotAnimVisuals(b)
      a.slotPops[idx] = nil
    else
      if st.t < st.popDur then
        local u = st.t / st.popDur
        local s
        if u < 0.22 then
          s = 1.0 + 0.28 * sin((u / 0.22) * (pi * 0.5))
        else
          local v = (u - 0.22) / 0.78
          s = 1.0 + 0.28 * exp(-5.0 * v) * cos(v * pi * 2.2) * (1 - v)
        end
        if b.iconWrap then try(b.iconWrap.SetScale, b.iconWrap, s) end
      elseif b.iconWrap then
        try(b.iconWrap.SetScale, b.iconWrap, 1.0)
      end

      if st.t < st.burstDur then
        local u = st.t / st.burstDur
        local alpha = u < 0.12 and (u / 0.12) or ((1 - (u - 0.12) / 0.88) ^ 1.8)
        local easeOut = 1 - (1 - u) ^ 2
        if b.burstGlow then
          b.burstGlow:SetSize(42 + 24 * easeOut, 42 + 24 * easeOut)
          b.burstGlow:SetAlpha(0.88 * alpha)
          b.burstGlow:Show()
        end
        if b.burstRing then
          b.burstRing:SetSize(30 + 48 * easeOut, 30 + 48 * easeOut)
          b.burstRing:SetAlpha(0.82 * alpha)
          b.burstRing:Show()
        end
      else
        if b.burstGlow then b.burstGlow:SetAlpha(0); b.burstGlow:Hide() end
        if b.burstRing then b.burstRing:SetAlpha(0); b.burstRing:Hide() end
      end

      if st.t >= st.popDur and st.t >= st.burstDur then
        clearSlotAnimVisuals(b)
        a.slotPops[idx] = nil
      end
    end
  end

  -- 2. Rising "+1 <Fish Name>" floating catch toast (~20px rise over 1.4s)
  if a.toast then
    local st = a.toast
    local step = st._useDt ~= nil and st._useDt or dt
    st._useDt = nil
    st.t = st.t + step
    if st.t < st.dur and FM.catchToastWrap then
      local u = st.t / st.dur
      local dy = 20 * (1 - (1 - u) ^ 2.2)
      local alpha
      if u < 0.10 then
        alpha = u / 0.10
      elseif u < 0.62 then
        alpha = 1.0
      else
        alpha = (1 - (u - 0.62) / 0.38) ^ 1.6
      end
      local rel = (st.rel and st.rel:IsVisible()) and st.rel or (FM.footer or FM.frame)
      FM.catchToastWrap:ClearAllPoints()
      FM.catchToastWrap:SetPoint("BOTTOM", rel, "TOP", 0, st.baseY + dy)
      FM.catchToastWrap:SetAlpha(alpha)
      FM.catchToastWrap:Show()
    else
      if FM.catchToastWrap then
        FM.catchToastWrap:SetAlpha(0)
        FM.catchToastWrap:Hide()
        FM.catchToastWrap:ClearAllPoints()
        FM.catchToastWrap:SetPoint("BOTTOM", st.rel, "TOP", 0, st.baseY)
      end
      a.toast = nil
    end
  end

  -- 3. Playful damped spring bob/rock on Gone Fishin' sign (0.50s)
  if a.sign then
    local st = a.sign
    local step = st._useDt ~= nil and st._useDt or dt
    st._useDt = nil
    st.t = st.t + step
    if st.t < st.dur and FM.signWrap and FM.frame then
      local u = st.t / st.dur
      local dx, dy, rot
      if st.mode == "nod" then
        -- Welcoming double-nod dip & gentle tilt when activating Fishing Mode
        local decay = exp(-2.2 * u) * (1 - u)
        local wave = sin(u * pi * 2.0)
        local dip = (sin(u * pi * 2.0) ^ 2) * (1 - 0.35 * u)
        dx = 2.8 * wave * decay
        dy = -7.2 * dip * (1 - u) + 1.8 * sin(u * pi) * decay
        rot = -0.115 * wave * decay
      else
        local decay = exp(-4.8 * u) * (1 - u)
        dx = 2.0 * sin(u * pi * 2.0) * decay
        dy = 5.5 * sin(u * pi * 2.5) * decay
        rot = 0.065 * sin(u * pi * 2.5) * decay
      end
      FM.signWrap:ClearAllPoints()
      FM.signWrap:SetPoint("BOTTOM", FM.frame, "TOP", SIGN_BASE_X + dx, SIGN_BASE_Y + dy)
      if FM.signTex then try(FM.signTex.SetRotation, FM.signTex, rot) end
    else
      restoreSignRest()
      a.sign = nil
    end
  end

  -- 4. Hanging lure cluster bob/sway (catch bob, bait horizontal sway, or cast soft bob)
  if a.dangle then
    local st = a.dangle
    local step = st._useDt ~= nil and st._useDt or dt
    st._useDt = nil
    st.t = st.t + step
    if st.t < st.dur and FM.dangleWrap and FM.frame then
      local u = st.t / st.dur
      local dx, dy, rot = 0, 0, 0
      if st.mode == "catch" then
        local decay = exp(-4.2 * u) * (1 - u)
        dx = 4.5 * sin(u * pi * 3.0) * decay
        dy = -3.5 * sin(u * pi * 2.5) * decay
        rot = 0.09 * sin(u * pi * 3.0) * decay
      elseif st.mode == "bait" then
        local decay = exp(-3.5 * u) * (1 - u)
        dx = 4.0 * sin(u * pi * 2.5) * decay
        rot = 0.075 * sin(u * pi * 2.5) * decay
      else
        local decay = exp(-4.0 * u) * (1 - u)
        dx = 2.4 * sin(u * pi * 2.0) * decay
        dy = -2.8 * sin(u * pi * 2.0) * decay
        rot = 0.055 * sin(u * pi * 2.0) * decay
      end
      FM.dangleWrap:ClearAllPoints()
      FM.dangleWrap:SetPoint("TOP", FM.frame, "TOPRIGHT", DANGLE_BASE_X + dx, DANGLE_BASE_Y + dy)
      if FM.dangleTex then try(FM.dangleTex.SetRotation, FM.dangleTex, rot) end
    else
      restoreDangleRest()
      a.dangle = nil
    end
  end

  -- 5. Clicked bait slot additive shimmer & twinkle (0.55s)
  for b, st in pairs(a.baitShimmers) do
    st.t = st.t + dt
    if st.t < st.dur and b:IsShown() then
      local u = st.t / st.dur
      local s = sin(u * pi)
      b.shimmerGlow:SetSize(38 + 14 * u, 38 + 14 * u)
      b.shimmerGlow:SetAlpha(0.85 * s * (1 - 0.35 * u))
      b.shimmerGlow:Show()
      b.shimmerTwinkle:SetSize(16 + 14 * s, 16 + 14 * s)
      b.shimmerTwinkle:SetAlpha(0.95 * (s ^ 1.5))
      try(b.shimmerTwinkle.SetRotation, b.shimmerTwinkle, u * 1.6)
      b.shimmerTwinkle:Show()
    else
      clearBaitAnimVisuals(b)
      a.baitShimmers[b] = nil
    end
  end

  -- 6. Pole/Lure status bar warm gold/sea-teal shimmer sweep (0.55s)
  if a.pole then
    local st = a.pole
    st.t = st.t + dt
    if st.t < st.dur and FM.poleCard and FM.poleGlow and FM.poleTwinkle then
      local u = st.t / st.dur
      local IW = FM.WIN_W - 56
      local sweepX = 18 + (IW - 36) * (1 - (1 - u) ^ 1.6)
      local s = sin(u * pi)
      FM.poleGlow:ClearAllPoints()
      FM.poleGlow:SetPoint("CENTER", FM.poleCard, "LEFT", sweepX, 0)
      FM.poleGlow:SetAlpha(0.78 * s)
      FM.poleGlow:Show()
      FM.poleTwinkle:ClearAllPoints()
      FM.poleTwinkle:SetPoint("CENTER", FM.poleCard, "LEFT", sweepX + 12, 4 * sin(u * pi * 2))
      FM.poleTwinkle:SetSize(20 + 10 * s, 20 + 10 * s)
      FM.poleTwinkle:SetAlpha(0.92 * (s ^ 1.4))
      try(FM.poleTwinkle.SetRotation, FM.poleTwinkle, u * 2.2)
      FM.poleTwinkle:Show()
    else
      if FM.poleGlow then FM.poleGlow:SetAlpha(0); FM.poleGlow:Hide() end
      if FM.poleTwinkle then
        FM.poleTwinkle:SetAlpha(0)
        FM.poleTwinkle:Hide()
        try(FM.poleTwinkle.SetRotation, FM.poleTwinkle, 0)
      end
      a.pole = nil
    end
  end

  -- 7. Angler medallion gentle pulse (0.55s)
  if a.crest then
    local st = a.crest
    st.t = st.t + dt
    if st.t < st.dur and FM.crestInner and FM.crestGlow then
      local u = st.t / st.dur
      local s = sin(u * pi)
      try(FM.crestInner.SetScale, FM.crestInner, 1.0 + 0.12 * s)
      FM.crestGlow:SetAlpha(0.72 * s)
      FM.crestGlow:Show()
    else
      if FM.crestInner then try(FM.crestInner.SetScale, FM.crestInner, 1.0) end
      if FM.crestGlow then FM.crestGlow:SetAlpha(0); FM.crestGlow:Hide() end
      a.crest = nil
    end
  end

  -- 8. Soft ocean-teal breathing glow on Fishing... status pill while channeling
  if a.channeling then
    if FM.isChanneling() and FM.frame and FM.frame:IsShown() and FM.statusGlow then
      a.channelPhase = (a.channelPhase or 0) + dt
      local ramp = min(1, a.channelPhase / 0.25)
      local wave = 0.5 - 0.5 * cos(a.channelPhase * (2 * pi / 1.8))
      FM.statusGlow:SetAlpha(ramp * (0.24 + 0.52 * wave))
      FM.statusGlow:Show()
    else
      a.channeling = false
      a.channelPhase = 0
      if FM.statusGlow then FM.statusGlow:SetAlpha(0); FM.statusGlow:Hide() end
    end
  end

  -- 9. Docked Cooler fold/unfold alpha + slide ease (~0.16s)
  if a.cooler then
    local st = a.cooler
    st.t = st.t + dt
    if st.t < st.dur and FM.cooler and FM.frame then
      local u = st.t / st.dur
      local ease = 1 - (1 - u) ^ 2
      local p = st.from + (st.to - st.from) * ease
      st.cur = p
      local slideY = COOLER_BASE_Y + 14 * (1 - p)
      FM.cooler:ClearAllPoints()
      FM.cooler:SetPoint("TOP", FM.frame, "BOTTOM", COOLER_BASE_X, slideY)
      FM.cooler:SetAlpha(p)
      FM.cooler:Show()
    else
      if FM.cooler and FM.frame then
        FM.cooler:ClearAllPoints()
        FM.cooler:SetPoint("TOP", FM.frame, "BOTTOM", COOLER_BASE_X, COOLER_BASE_Y)
        if st.to >= 0.5 then
          FM.cooler:SetAlpha(1)
          FM.cooler:Show()
        else
          FM.cooler:SetAlpha(0)
          FM.cooler:Hide()
        end
      end
      a.cooler = nil
    end
  end

  FM.syncAnimDriver()
end

function FM.styleCoolerToggle()
  if not FM.coolerBtn then return end
  if FM.isCoolerOpen() then
    styleCraftBtn(FM.coolerBtn, { 0.08, 0.17, 0.24, 0.97 }, { 0.50, 0.82, 0.96, 0.98 }, { 0.92, 0.97, 1.00 })
  else
    styleCraftBtn(FM.coolerBtn, { 0.10, 0.11, 0.13, 0.95 }, { 0.54, 0.45, 0.28, 0.92 }, { 0.86, 0.88, 0.92 })
  end
end

function FM.syncCoolerVisibility(snap)
  if not FM.cooler then return end
  FM.styleCoolerToggle()
  if not snap and FM.anim.cooler then return end
  FM.anim.cooler = nil
  FM.anim.coolerThump = nil
  local shouldShow = FM.frame and FM.frame:IsShown() and FM.isCoolerOpen()
  if FM.frame then
    FM.cooler:ClearAllPoints()
    FM.cooler:SetPoint("TOP", FM.frame, "BOTTOM", COOLER_BASE_X, COOLER_BASE_Y)
  end
  FM.cooler:SetAlpha(1)
  if shouldShow then
    FM.cooler:Show()
  else
    FM.cooler:Hide()
  end
end

function FM.toggleCooler()
  local db = FM.db()
  local open = not FM.isCoolerOpen()
  db.coolerOpen = open
  FM.styleCoolerToggle()
  if ns.btnSkin and ns.btnSkin.playPanelSound then
    ns.btnSkin.playPanelSound("fishing", open)
  end
  if FM.frame and FM.frame:IsShown() and FM.cooler then
    local cur = FM.anim.cooler and FM.anim.cooler.cur or (FM.cooler:IsShown() and 1 or 0)
    local target = open and 1 or 0
    if open then FM.refreshCooler(true) end
    if abs(target - cur) < 0.001 then
      FM.syncCoolerVisibility(true)
    else
      FM.anim.coolerThump = nil
      FM.anim.cooler = { t = 0, dur = 0.16, from = cur, to = target, cur = cur }
      FM.cooler:Show()
      FM.cooler:SetAlpha(cur)
      FM.cooler:ClearAllPoints()
      FM.cooler:SetPoint("TOP", FM.frame, "BOTTOM", COOLER_BASE_X, COOLER_BASE_Y + 14 * (1 - cur))
      FM.syncAnimDriver()
    end
  else
    FM.syncCoolerVisibility(true)
    if open then FM.refreshCooler(true) end
  end
end

function FM.setCoolerTab(tab)
  FM.db().coolerTab = tab == "bags" and "bags" or "session"
  FM.refreshCooler()
end

function FM.refreshCooler(skipVis)
  local c = FM.cooler
  if not c then return end
  local IW = FM.WIN_W - 56
  local tab = FM.coolerTab()

  local sessItems, sessTotal, sessValue = FM.sessionItems()
  local bagItems, bagTotal, bagValue = FM.bagFish()

  -- Update mode tab labels & active styling
  if FM.coolerTabSession then
    FM.coolerTabSession.labelText:SetText("Session (" .. tostring(sessTotal) .. ")")
    if tab == "session" then
      styleCraftBtn(FM.coolerTabSession, { 0.08, 0.18, 0.26, 0.98 }, { 0.58, 0.86, 1.00, 0.98 }, { 0.96, 0.99, 1.00 })
    else
      styleCraftBtn(FM.coolerTabSession, { 0.06, 0.08, 0.10, 0.92 }, { 0.40, 0.48, 0.56, 0.86 }, { 0.82, 0.88, 0.93 })
    end
  end
  if FM.coolerTabBags then
    FM.coolerTabBags.labelText:SetText("In Bags (" .. tostring(bagTotal) .. ")")
    if tab == "bags" then
      styleCraftBtn(FM.coolerTabBags, { 0.08, 0.18, 0.26, 0.98 }, { 0.58, 0.86, 1.00, 0.98 }, { 0.96, 0.99, 1.00 })
    else
      styleCraftBtn(FM.coolerTabBags, { 0.06, 0.08, 0.10, 0.92 }, { 0.40, 0.48, 0.56, 0.86 }, { 0.82, 0.88, 0.93 })
    end
  end
  if FM.coolerClearBtn then
    if tab == "session" then FM.coolerClearBtn:Show() else FM.coolerClearBtn:Hide() end
  end

  local items = tab == "bags" and bagItems or sessItems
  local total = tab == "bags" and bagTotal or sessTotal
  local value = tab == "bags" and bagValue or sessValue
  local kinds = #items
  local shown = min(kinds, FM.COOLER_MAX_SLOTS)

  -- Layout catch slot grid (5 columns of 40x40 icons)
  local wellH
  if shown == 0 then
    wellH = 44
    FM.coolerEmptyText:SetText(tab == "bags" and "No raw fish in your bags." or "Cast a line to fill the cooler.")
    FM.coolerEmptyText:Show()
  else
    local rows = ceil(shown / FM.COOLER_COLS)
    wellH = 16 + rows * FM.COOLER_SIZE + (rows - 1) * FM.COOLER_GAP
    FM.coolerEmptyText:Hide()
  end
  FM.coolerWell:SetHeight(wellH)

  local step = FM.COOLER_SIZE + FM.COOLER_GAP
  local rowW = FM.COOLER_COLS * FM.COOLER_SIZE + (FM.COOLER_COLS - 1) * FM.COOLER_GAP
  local padX = floor((IW - rowW) / 2)
  for i = 1, FM.COOLER_MAX_SLOTS do
    local b = FM.coolerSlots[i]
    local it = items[i]
    if b then
      if it then
        local col = (i - 1) % FM.COOLER_COLS
        local row = floor((i - 1) / FM.COOLER_COLS)
        b.itemID = it.id
        b.itemName = it.name
        b.itemQuality = it.quality or 1
        b.itemLink = it.link
        b.sessionCount = it.sessionCount or 0
        b.bag, b.slot = it.bag, it.slot
        b.useBagTip = (tab == "bags" and it.bag ~= nil and it.slot ~= nil)
        b.icon:SetTexture(it.icon)
        local qc = QUALITY_RGB[b.itemQuality] or QUALITY_RGB[1]
        for _, e in ipairs(b.borders) do ui.paint(e, { qc[1], qc[2], qc[3], 0.96 }) end
        local cntStr = it.count > 999 and "999+" or tostring(it.count)
        b.count:SetText(cntStr)
        b.countPill:SetWidth(max(16, #cntStr * 7 + 6))
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", FM.coolerWell, "TOPLEFT", padX + col * step, -8 - row * step)
        b:Show()
      else
        b.itemID, b.itemName, b.itemLink, b.bag, b.slot = nil, nil, nil, nil, nil
        b:Hide()
      end
    end
  end

  -- 1-line summary footer
  if FM.coolerFooterText then
    local noun = tab == "bags" and "raw fish" or "caught"
    local kindWord = kinds == 1 and "kind" or "kinds"
    local summary
    if total == 0 then
      summary = tab == "bags" and "0 raw fish in bags" or "0 caught"
    else
      summary = tostring(total) .. " " .. noun .. " (" .. tostring(kinds) .. " " .. kindWord .. ")"
      local valStr = formatCoins(value)
      if valStr then summary = summary .. " \194\183 " .. valStr end
    end
    FM.coolerFooterText:SetText(summary)
  end

  c:SetHeight(139 + wellH)
  if not skipVis then FM.syncCoolerVisibility() end
end

function FM.refreshStatus()
  if not FM.statusBadge then return end
  local ch = FM.isChanneling()
  if ch then
    if FM.statusBadge._ffPlaqueSkin and ns.btnSkin then
      ns.btnSkin.setPlaqueText(FM.statusBadge, "Fishing...", {
        fill = { 0.04, 0.11, 0.18, 0.96 },
        edge = { 0.36, 0.76, 0.98, 0.96 },
        text = { 0.56, 0.90, 1.00 },
      }, { padX = 20, minW = 72, maxW = 92 })
    else
      FM.statusText:SetText("Fishing...")
      FM.statusText:SetTextColor(0.56, 0.90, 1.00)
      ui.paint(FM.statusBadge.bg, { 0.04, 0.11, 0.18, 0.96 })
      for _, e in ipairs(FM.statusBadge.edges or {}) do ui.paint(e, { 0.36, 0.76, 0.98, 0.95 }) end
      FM.statusBadge:SetWidth(66)
    end
    if not FM.anim.channeling then
      FM.anim.channeling = true
      FM.anim.channelPhase = 0
      FM.playDangle("cast", 0.38)
    end
    FM.syncAnimDriver()
  else
    if FM.statusBadge._ffPlaqueSkin and ns.btnSkin then
      ns.btnSkin.setPlaqueText(FM.statusBadge, "Ready", {
        fill = { 0.04, 0.13, 0.09, 0.96 },
        edge = { 0.34, 0.78, 0.54, 0.96 },
        text = { 0.54, 0.98, 0.68 },
      }, { padX = 20, minW = 58, maxW = 86 })
    else
      FM.statusText:SetText("Ready")
      FM.statusText:SetTextColor(0.54, 0.98, 0.68)
      ui.paint(FM.statusBadge.bg, { 0.04, 0.13, 0.09, 0.96 })
      for _, e in ipairs(FM.statusBadge.edges or {}) do ui.paint(e, { 0.34, 0.78, 0.54, 0.95 }) end
      FM.statusBadge:SetWidth(52)
    end
    -- statusBadge ready styled above
    FM.anim.channeling = false
    FM.anim.channelPhase = 0
    if FM.statusGlow then FM.statusGlow:SetAlpha(0); FM.statusGlow:Hide() end
    FM.syncAnimDriver()
  end
end

function FM.refreshTacklebox()
  local f = FM.frame
  if not f then return end
  local IW = FM.WIN_W - 56

  -- 1. Live status badge
  FM.refreshStatus()

  -- 2. Equipped pole + live bait enchant readout
  local pole = FM.equippedPole()
  if pole then
    FM.poleIcon:SetTexture(pole.icon)
    FM.poleName:SetText(pole.name)
    local qc = QUALITY_RGB[pole.quality] or QUALITY_RGB[1]
    local lr, lg, lb = ui.legible(qc[1], qc[2], qc[3], { 0.06, 0.045, 0.034 })
    FM.poleName:SetTextColor(lr, lg, lb)
    for _, e in ipairs(FM.poleEdges) do ui.paint(e, { qc[1], qc[2], qc[3], 0.95 }) end
  else
    FM.poleIcon:SetTexture(FM.FISH_ICON)
    FM.poleName:SetText("No fishing pole equipped")
    FM.poleName:SetTextColor(0.98, 0.78, 0.38)
    for _, e in ipairs(FM.poleEdges) do ui.paint(e, { 0.64, 0.49, 0.25, 0.90 }) end
  end

  local lureText, hasLure = FM.formatLureStatus()
  FM.baitStatus:SetText(lureText)
  if hasLure then
    FM.baitStatus:SetTextColor(0.50, 0.96, 0.60)
  else
    FM.baitStatus:SetTextColor(1.00, 0.82, 0.38)
  end

  -- Detect lure activation or duration refresh via GetWeaponEnchantInfo()
  local hasMH, mhExp, _, mhID = try(GetWeaponEnchantInfo)
  local hasNow = (hasMH and not isSecret(hasMH)) and true or false
  local expNow = (hasNow and type(mhExp) == "number" and not isSecret(mhExp)) and mhExp or 0
  local idNow = (hasNow and not isSecret(mhID)) and (tonumber(mhID) or 0) or 0
  local prevLure = FM.lureSnap
  FM.lureSnap = { has = hasNow, id = idNow, exp = expNow }
  if prevLure and hasNow and f:IsShown() then
    local activated = not prevLure.has
    local swapped = prevLure.has and idNow ~= 0 and prevLure.id ~= 0 and idNow ~= prevLure.id
    local refreshed = prevLure.has and expNow > (prevLure.exp + 5000)
    if activated or swapped or refreshed then
      FM.playBaitAnim(nil)
    end
  end

  -- 3. Bait & Lure Supply grid (out of combat only for secure button attributes/layout)
  if inCombat() then
    FM.dirty = true
  else
    FM.dirty = false
    local baits = FM.baits()
    local shown = min(#baits, FM.MAX_BAITS)
    local wellH
    if shown == 0 then
      wellH = 38
      FM.emptyText:Show()
    else
      local rows = ceil(shown / FM.BAIT_COLS)
      wellH = 16 + rows * FM.BAIT_SIZE + (rows - 1) * FM.BAIT_GAP
      FM.emptyText:Hide()
    end
    FM.baitWell:SetHeight(wellH)

    local step = FM.BAIT_SIZE + FM.BAIT_GAP
    local cols = (shown > 0 and shown < FM.BAIT_COLS) and shown or FM.BAIT_COLS
    local rowW = cols * FM.BAIT_SIZE + (cols - 1) * FM.BAIT_GAP
    local padX = floor((IW - rowW) / 2)
    for i = 1, FM.MAX_BAITS do
      local b = FM.baitVisuals and FM.baitVisuals[i] or FM.baitButtons[i]
      local ov = FM.baitButtons and FM.baitButtons[i]
      local it = baits[i]
      if b then
        if it then
          local col = (i - 1) % FM.BAIT_COLS
          local row = floor((i - 1) / FM.BAIT_COLS)
          b.itemID, b.baitName = it.id, it.name
          if ov and ov ~= b then ov.itemID, ov.baitName = it.id, it.name end
          b:SetAttribute("type", "macro")
          b:SetAttribute("macrotext", "/use item:" .. tostring(it.id) .. "\n/use 16")
          b.icon:SetTexture(it.icon)
          local qc = QUALITY_RGB[it.quality] or QUALITY_RGB[1]
          for _, e in ipairs(b.borders) do ui.paint(e, { qc[1], qc[2], qc[3], 0.95 }) end
          local cntStr = it.count > 99 and "99+" or tostring(it.count)
          b.count:SetText(cntStr)
          b.countPill:SetWidth(max(16, #cntStr * 7 + 6))
          b:ClearAllPoints()
          b:SetPoint("TOPLEFT", FM.baitWell, "TOPLEFT", padX + col * step, -8 - row * step)
          b:Show()
        else
          b.itemID, b.baitName = nil, nil
          if ov and ov ~= b then ov.itemID, ov.baitName = nil, nil end
          b:Hide()
        end
      end
    end
    f:SetHeight(270 + wellH)
  end

  -- 4. RP Fishing Outfit strip
  local sets = FM.setsList()
  local fishSet = FM.findFishingSet()
  if fishSet then
    local suffix = FM.setHasLook(fishSet.id) and " (+ Look)" or ""
    FM.outfitText:SetText("Outfit: " .. fishSet.name .. suffix)
  else
    FM.outfitText:SetText("Outfit: Best pole only")
  end
  if not inCombat() then
    local combatMac = FM.combatMacro() or ""
    if FM.exitBtn then FM.exitBtn:SetAttribute("macrotext", combatMac) end
    if FM.closeBtn then FM.closeBtn:SetAttribute("macrotext", combatMac) end
    local tgt, mode, showBtn = FM.outfitTarget()
    if FM.outfitBtn then
      FM.outfitBtn.pendingTarget = tgt
      FM.outfitBtn.pendingMode = mode
      FM.outfitBtn:SetAttribute("macrotext", tgt and (setMacroFor(tgt) or "") or "")
      if showBtn then
        if FM.outfitBtnVisual then FM.outfitBtnVisual:Show() else FM.outfitBtn:Show() end
        FM.outfitText:SetWidth(IW - 72)
      else
        if FM.outfitBtnVisual then FM.outfitBtnVisual:Hide() else FM.outfitBtn:Hide() end
        FM.outfitText:SetWidth(IW - 16)
      end
    end
  end

  -- 5. RP-voice exit button label refresh & Docked Fishing Cooler sync
  if FM.exitBtn then FM.exitBtn:SetText(FM.exitLabel()) end
  FM.refreshCooler()
  if ns.btnSkin and ns.btnSkin.syncSecureOverlays then
    ns.btnSkin.syncSecureOverlays(f)
  end
end

function FM.showTacklebox()
  local f = FM.makeTacklebox()
  if not f then return nil end
  FM.db().boxHidden = nil
  local wasShown = f:IsShown() and true or false
  if FM.exitBtn then FM.exitBtn:SetText(FM.exitLabel()) end
  f:Show()
  if ns.btnSkin and ns.btnSkin.setLastProfPanel then ns.btnSkin.setLastProfPanel("fishing") end
  if ns.btnSkin and ns.btnSkin.snapFrame then ns.btnSkin.snapFrame(f) end
  FM.refreshTacklebox()
  if not wasShown and ns.btnSkin then
    if ns.btnSkin.playPanelSound then ns.btnSkin.playPanelSound("fishing", true) end
    if ns.btnSkin.playOpenAnim then
      ns.btnSkin.playOpenAnim(f, {
        signWrap = FM.signWrap,
        signTex = FM.signTex,
        signPoint = "BOTTOM",
        signRelPoint = "TOP",
        signBaseX = SIGN_BASE_X,
        signBaseY = SIGN_BASE_Y,
        dangleWrap = FM.dangleWrap,
        dangleTex = FM.dangleTex,
        danglePoint = "TOP",
        dangleRelPoint = "TOPRIGHT",
        dangleBaseX = DANGLE_BASE_X,
        dangleBaseY = DANGLE_BASE_Y,
        crestGlow = FM.crestGlow,
        isSignBusy = function() return FM.anim and FM.anim.sign ~= nil end,
        isDangleBusy = function() return FM.anim and FM.anim.dangle ~= nil end,
      })
    end
  end
  return f
end

function FM.hideTacklebox()
  if FM.active then FM.db().boxHidden = true end
  if FM.cooler and FM.cooler:IsShown() then
    FM.cooler:Hide()
  end
  if FM.frame and FM.frame:IsShown() then
    FM.frame:Hide()
    if ns.btnSkin and ns.btnSkin.playPanelSound then
      ns.btnSkin.playPanelSound("fishing", false)
    end
  end
end

function FM.isOpen() return FM.frame ~= nil and FM.frame:IsShown() and true or false end
function FM.open() return FM.showTacklebox() ~= nil end
function FM.close() FM.hideTacklebox() end

-- --------------------------------------------------------------- /rp fish --

function FM.slash(rest)
  local arg = strlower(trim(rest))
  if arg == "on" or arg == "enter" or arg == "start" then
    FM.enter({ speak = true })
    return nil
  elseif arg == "off" or arg == "exit" or arg == "stop" or arg == "combat" then
    FM.exit()
    return nil
  elseif arg == "box" or arg == "ui" or arg == "tacklebox" then
    if FM.active then FM.showTacklebox() else FM.enter({ speak = true }) end
    return nil
  end
  if FM.active then FM.exit() else FM.enter({ speak = true }) end
  return nil
end

-- ---------------------------------------------------------------- events --

function FM.onEvent(event, arg1, arg2)
  if event == "GLOBAL_MOUSE_DOWN" then
    FM.onGlobalMouseDown(arg1)
  elseif event == "GLOBAL_MOUSE_UP" then
    FM.onGlobalMouseUp(arg1)
  elseif event == "PLAYER_REGEN_DISABLED" then
    FM.disarmClick()
    if not inCombat() then
      if FM.exitBtn then FM.exitBtn:SetAttribute("macrotext", "") end
      if FM.closeBtn then FM.closeBtn:SetAttribute("macrotext", "") end
      if FM.outfitBtn then FM.outfitBtn:SetAttribute("macrotext", "") end
    end
    if FM.frame and FM.escRebind then try(ClearOverrideBindings, FM.frame) end
  elseif event == "PLAYER_REGEN_ENABLED" then
    if FM.escRebind then pcall(FM.escRebind) end
    if FM.pendingExit then
      FM.exit(false)
      return
    end
    if FM.frame and FM.frame:IsShown() then
      FM.refreshTacklebox()
    end
  elseif event == "BAG_UPDATE_DELAYED" or event == "UNIT_INVENTORY_CHANGED" then
    if event == "UNIT_INVENTORY_CHANGED" and (isSecret(arg1) or (arg1 and arg1 ~= "player")) then return end
    if event == "BAG_UPDATE_DELAYED" then
      FM.checkBagDeltaCatch()
    end
    if FM.frame and FM.frame:IsShown() then
      FM.refreshTacklebox()
    end
  elseif event == "LOOT_READY" or event == "LOOT_OPENED" then
    FM.onFishingLootWindow()
  elseif event == "LOOT_CLOSED" then
    FM.lootWindowRecorded = false
  elseif event == "CHAT_MSG_LOOT" then
    FM.onChatLoot(arg1)
  elseif event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
    if isSecret(arg1) or (arg1 and arg1 ~= "player") then return end
    if event == "UNIT_SPELLCAST_CHANNEL_START" then
      if FM.isChanneling() then
        FM.wasChannelingFish = true
        if FM.active then
          FM.snapBags()
          -- cast from an action bar, a key or the pie (a double right-click has spoken already, and rests this one)
          pcall(FM.maybeSpeak, "cast", true)
        end
      end
    else
      if FM.wasChannelingFish then
        FM.wasChannelingFish = false
        FM.fishStoppedAt = now()
      end
    end
    FM.refreshStatus()
  elseif event == "EQUIPMENT_SWAP_FINISHED" then
    if FM._internalSwap then return end
    if not isSecret(arg1) and arg1 and not isSecret(arg2) and arg2 ~= nil and not inCombat() then
      local set = findSetById(arg2)
      if set then
        FM.onSetEquipped(set)
      elseif not FM.active then
        FM.recordCombatState()
      end
    elseif not FM.active then
      FM.recordCombatState()
    end
  elseif event == "PLAYER_EQUIPMENT_CHANGED" then
    if not FM.active then FM.recordCombatState() end
  elseif event == "EQUIPMENT_SETS_CHANGED" or event == "TRANSMOG_DISPLAYED_OUTFIT_CHANGED" or event == "TRANSMOG_OUTFITS_CHANGED" then
    if not FM.active then FM.recordCombatState() end
    if FM.active or (FM.frame and FM.frame:IsShown()) then FM.refreshTacklebox() end
    if FM.active or FM.shouldShowCombatSlice() then pcall(rp.redraw) end
  elseif event == "PLAYER_LOGIN" then
    local db = FM.db()
    if db.active then
      local hasPole = FM.equippedPole() ~= nil
      local wornFish = false
      if not hasPole then
        for _, s in ipairs(FM.setsList()) do
          if s.worn and FM.isFishingSet(s) then wornFish = true break end
        end
      end
      if not hasPole and not wornFish then
        -- Stale Fishing Mode flag (player no longer holds a pole or wears a fishing set): clear cleanly.
        FM.active = false
        db.active = false
        db.boxHidden = nil
        if db.prevSoftInteract ~= nil and type(SetCVar) == "function" then
          pcall(SetCVar, "SoftTargetInteract", db.prevSoftInteract)
          db.prevSoftInteract = nil
        end
        if ns.btnSkin and ns.btnSkin.getLastProfPanel and ns.btnSkin.setLastProfPanel
          and ns.btnSkin.getLastProfPanel() == "fishing" then
          ns.btnSkin.setLastProfPanel(nil)
        end
        FM.recordCombatState()
      else
        FM.active = true
        FM.snapBags()
        if not inCombat() then
          FM.makeButton()
          if not db.boxHidden then FM.showTacklebox() end
        end
        pcall(rp.redraw)
      end
    else
      if ns.btnSkin and ns.btnSkin.getLastProfPanel and ns.btnSkin.setLastProfPanel
        and ns.btnSkin.getLastProfPanel() == "fishing" then
        ns.btnSkin.setLastProfPanel(nil)
      end
      FM.recordCombatState()
    end
  end
end

local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({
    "PLAYER_LOGIN",
    "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED",
    "GLOBAL_MOUSE_DOWN",
    "GLOBAL_MOUSE_UP",
    "BAG_UPDATE_DELAYED",
    "UNIT_INVENTORY_CHANGED",
    "EQUIPMENT_SWAP_FINISHED",
    "PLAYER_EQUIPMENT_CHANGED",
    "UNIT_SPELLCAST_CHANNEL_START",
    "UNIT_SPELLCAST_CHANNEL_STOP",
    "EQUIPMENT_SETS_CHANGED",
    "TRANSMOG_DISPLAYED_OUTFIT_CHANGED",
    "TRANSMOG_OUTFITS_CHANGED",
    "LOOT_READY",
    "LOOT_OPENED",
    "LOOT_CLOSED",
    "CHAT_MSG_LOOT",
  }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event, ...) pcall(FM.onEvent, event, ...) end)
end

-- Keep the Tacklebox RP-voice exit label synced live whenever the player switches RP Voices
local origRedraw = rp.redraw
if type(origRedraw) == "function" then
  rp.redraw = function(...)
    local res = origRedraw(...)
    if FM.exitBtn then pcall(FM.exitBtn.SetText, FM.exitBtn, FM.exitLabel()) end
    return res
  end
end
