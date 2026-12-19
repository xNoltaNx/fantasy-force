-- FantasyForce Fishing Mode: 1-click/flick Fishing Mode with best-pole auto-equip, RP Fishing set + linked transmog
-- look swap, Soft Target Interact auto-enable & restore, custom-art Tacklebox & Bait Supply UI (secure 1-click lure
-- application), taint-free Double-Right-Click cast & catch (GLOBAL_MOUSE_DOWN / GLOBAL_MOUSE_UP + override binding
-- on our own secure button), periodic RP cast & catch voice lines in all 7 voices, and 1-flick Combat Gear return
-- on the main T pie.
-- Nothing of the game's is written to or hooked: zero WorldFrame/ChatEdit hooks, zero UISpecialFrames entries.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWheel or not ns.rpPieRing or not ns.ff or not ns.ffx then return end

local rp, wheel, G, ff, x = ns.rp, ns.rpWheel, ns.rpPieRing, ns.ff, ns.ffx
local R, V, C = ns.RpLines, ns.RpVoices, ns.RpClasses
local ui = ff.ui
local try, str, print_, after = ns.try, ns.str, ns.print, ns.after
local num, initDB, newFrame, hideTooltip = x.num, x.initDB, x.newFrame, x.hideTooltip
local type, ipairs, pairs, pcall, tostring, tonumber = type, ipairs, pairs, pcall, tostring, tonumber
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
local strlower, strfind = string.lower, string.find
local sort = table.sort

local FM = {
  WIN_W = 310,
  DOUBLE = 0.40,
  MAX_HOLD = 0.25,
  MAX_DRAG = 10,
  LINE_REST = 60,
  BTN_NAME = "FantasyForceFishBtn",
  FISH_ICON = "Interface\\Icons\\Trade_Fishing",
  FALLBACK_COMBAT_ICON = "Interface\\Icons\\Ability_DualWield",
  BG_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FishTackleBg",
  CREST_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FishCrest",
  SIGN_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FishSign",
  DANGLE_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FishDangle",
  BAIT_COLS = 6,
  BAIT_SIZE = 35,
  BAIT_GAP = 6,
  MAX_BAITS = 12,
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
  if not id then return nil end
  local fn = (type(C_Item) == "table" and C_Item.GetItemInfo) or GetItemInfo
  if type(fn) ~= "function" then return nil end
  local name, link, quality, ilvl, reqLevel, itemType, itemSubType = try(fn, id)
  if isSecret(name) then return nil end
  return name, link, quality, ilvl, reqLevel, itemType, itemSubType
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

local function findInBags(wantID)
  local fBag, fSlot
  iterBags(function(bag, slot, itemID)
    if not fBag and itemID == wantID then fBag, fSlot = bag, slot end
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
  local nm, _, q, ilvl, _, _, infoSub = getItemInfo(id)
  local sub = (type(instSub) == "string" and instSub ~= "" and instSub) or (type(infoSub) == "string" and infoSub) or ""
  local lowSub = strlower(sub)
  local name = nm or resolveItemName(id, link) or (known and known.name)
  local isPole = known ~= nil
    or (classID == 2 and subClassID == 20)
    or lowSub == "fishing poles" or lowSub == "fishing pole"
    or (type(name) == "string" and strfind(strlower(name), "fishing pole", 1, true) ~= nil)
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
  if best.equipped or try(GetInventoryItemID, "player", 16) == best.id then return true end
  if type(EquipItemByName) == "function" then
    pcall(EquipItemByName, best.id, 16)
  end
  if try(GetInventoryItemID, "player", 16) ~= best.id and best.bag ~= nil and best.slot ~= nil then
    equipBagSlot(best.bag, best.slot, 16)
  end
  return try(GetInventoryItemID, "player", 16) == best.id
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

function FM.findFishingSet()
  local sets = FM.setsList()
  if #sets == 0 then return nil end
  local db = FM.db()
  if db.fishingSet == false then return nil end -- user explicitly cycled to "Best pole only"
  if db.fishingSet ~= nil then
    for _, s in ipairs(sets) do
      if s.id == db.fishingSet or s.name == db.fishingSet then return s end
    end
  end
  for _, s in ipairs(sets) do
    if strfind(strlower(s.name), "fish", 1, true) then return s end
  end
  return nil
end

function FM.wornSet()
  for _, s in ipairs(FM.setsList()) do
    if s.worn then return s end
  end
  return nil
end

function FM.cycleFishingSet()
  if inCombat() then
    print_("Fishing outfit waits till the fight's over.")
    return
  end
  local sets = FM.setsList()
  if #sets <= 1 then return end
  local db = FM.db()
  local cur = FM.findFishingSet()
  local combatID = db.combatSet and db.combatSet.id or nil
  local choices = {}
  for _, s in ipairs(sets) do
    if s.id ~= combatID then choices[#choices + 1] = s end
  end
  if #choices == 0 then choices = sets end
  local nextIdx = 1
  if cur then
    for i, s in ipairs(choices) do
      if s.id == cur.id then nextIdx = i + 1 break end
    end
  end
  local picked = choices[nextIdx]
  if picked then
    db.fishingSet = picked.id
    try(C_EquipmentSet and C_EquipmentSet.UseEquipmentSet, picked.id)
    if type(ff.applySetLook) == "function" then pcall(ff.applySetLook, picked.id) end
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
  for slot = 1, 18 do
    local id = try(GetInventoryItemID, "player", slot)
    if id and not isSecret(id) then snap[slot] = tonumber(id) or id end
  end
  return snap
end

local function restoreSlots(snap)
  if type(snap) ~= "table" then return end
  for slot = 1, 18 do
    local want = snap[slot]
    if want then
      local cur = try(GetInventoryItemID, "player", slot)
      if cur ~= want then
        local bag, bagSlot = findInBags(want)
        if bag ~= nil and bagSlot ~= nil then
          equipBagSlot(bag, bagSlot, slot)
        elseif type(EquipItemByName) == "function" then
          pcall(EquipItemByName, want, slot)
        end
      end
    end
  end
end

function FM.enter()
  if inCombat() then
    print_("Fishing mode waits till the fight's over.")
    return false
  end
  local db = FM.db()
  local fishSet = FM.findFishingSet()
  local worn = FM.wornSet()
  local wearingFish = fishSet and worn and worn.id == fishSet.id

  -- Save combat gear snapshot (persisted across /reload)
  if not FM.active and not wearingFish then
    if worn then
      db.combatSet = { id = worn.id, name = worn.name, icon = worn.icon }
    else
      db.combatSet = nil
    end
    db.combatSlots = snapshotSlots()
  elseif not db.combatSlots then
    db.combatSlots = snapshotSlots()
  end

  -- Equip Fishing Equipment Set + linked transmog Look
  if fishSet then
    try(C_EquipmentSet and C_EquipmentSet.UseEquipmentSet, fishSet.id)
    if type(ff.applySetLook) == "function" then pcall(ff.applySetLook, fishSet.id) end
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
  FM.makeButton()
  FM.showTacklebox()
  pcall(rp.redraw)
  return true
end

function FM.exit(skipEquip)
  local db = FM.db()
  if inCombat() then
    if skipEquip then
      -- Secure /equipset already swapped weapons mid-combat; finish remaining armor, look, CVar & UI after combat
      FM.pendingExit = true
      local S = ns.rpPieSets
      if db.combatSet and S and S.armourLeft and S.armourLeft(db.combatSet.id) then
        print_("Combat gear: the rest once the fight's over.")
      end
      if db.combatSet and type(ff.applySetLook) == "function" then
        local ok, line = pcall(ff.applySetLook, db.combatSet.id)
        if ok and type(line) == "string" and line ~= "" then print_(line) end
      end
      return true
    end
    print_("Combat gear waits till the fight's over.")
    return false
  end

  FM.disarmClick()
  FM.pendingExit = false

  -- Restore combat gear (Equipment Set + linked Look, or slot-by-slot snapshot)
  local restoredSet = false
  if db.combatSet and type(C_EquipmentSet) == "table" then
    local name = try(C_EquipmentSet.GetEquipmentSetInfo, db.combatSet.id)
    if type(name) == "string" and name ~= "" then
      if not skipEquip then
        try(C_EquipmentSet.UseEquipmentSet, db.combatSet.id)
      end
      if type(ff.applySetLook) == "function" then pcall(ff.applySetLook, db.combatSet.id) end
      restoredSet = true
    end
  end
  if not restoredSet and type(db.combatSlots) == "table" then
    restoreSlots(db.combatSlots)
  end

  -- Restore exact previous SoftTargetInteract CVar
  if db.prevSoftInteract ~= nil and type(SetCVar) == "function" then
    pcall(SetCVar, "SoftTargetInteract", db.prevSoftInteract)
    db.prevSoftInteract = nil
  end

  FM.active = false
  db.active = false
  db.combatSet = nil
  db.combatSlots = nil
  FM.hideTacklebox()
  pcall(rp.redraw)
  return true
end

function FM.exitFromPie(usedEquipSet)
  wheel.close()
  return FM.exit(usedEquipSet)
end

-- ------------------------------------------------ Combat Gear slice & Professions flip --

function FM.shouldShowCombatSlice()
  if FM.active then return true end
  local db = FM.db()
  if db.combatSet then
    local fishSet = FM.findFishingSet()
    local worn = FM.wornSet()
    if fishSet and worn and worn.id == fishSet.id then return true end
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
  if db.combatSet and type(db.combatSet.name) == "string" and db.combatSet.name ~= "" then
    return "/equipset " .. db.combatSet.name
  end
  return nil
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
  released = function() FM.exitFromPie(true) end,
  clicked = function() FM.exitFromPie(false) end,
})

-- Professions -> Fishing slot handler: enters Fishing Mode, or focuses/re-shows Tacklebox / guides to main-pie Combat Gear
function FM.onProfFishing()
  if FM.active then
    if not (FM.frame and FM.frame:IsShown()) then
      FM.showTacklebox()
    else
      try(FM.frame.Raise, FM.frame)
      print_("Already in Fishing Mode \226\128\148 click Combat Gear on the main pie to exit.")
    end
    return true
  end
  return FM.enter()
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
      try(tt.AddLine, tt, "Click or flick: show the Tacklebox. Use Combat Gear on the main pie to exit.", 1, 0.82, 0, true)
    elseif inCombat() then
      try(tt.AddLine, tt, "Fishing mode waits till the fight's over.", 0.5, 0.85, 1, true)
    else
      try(tt.AddLine, tt, "Enter Fishing Mode: equips your fishing outfit & best pole and opens the Tacklebox.", 1, 1, 1, true)
      try(tt.AddLine, tt, "Click or flick: enter Fishing Mode. Right-click: pick a line.", 1, 0.82, 0, true)
    end
    try(tt.Show, tt)
  end
  return {
    label = known and "Fishing" or "Fishing: not learned yet",
    opt = enterOpt,
    grey = not known,
    icon = FM.FISH_ICON,
    macro = nil,
    fishingMode = "enter",
  }
end

-- ------------------------------------------------- periodic RP cast & catch lines --

FM.catchCache = {}

local function catchSituation(who)
  local key = R.setKey(who) .. ":" .. who.strength .. ":" .. (who.raceName or "")
  if FM.catchCache[key] then return FM.catchCache[key] end
  local byVoice = C and C.LINES and C.LINES.ALL and C.LINES.ALL.fishingcatch
  if type(byVoice) ~= "table" then return nil end
  local raw = byVoice[who.voice] or byVoice[V and V.DEFAULT or "jovial"]
  if type(raw) ~= "table" or #raw == 0 then return nil end
  local lines = {}
  for _, e in ipairs(raw) do
    local made = V and V.make(e[2], who.race, who.strength, who.raceName) or e[2]
    local normed = R.norm({ e[1], made, e[3] })
    if normed then lines[#lines + 1] = normed end
  end
  local sit = { key = "fishingcatch", label = "Fishing Catch", lines = lines }
  FM.catchCache[key] = sit
  return sit
end

function FM.maybeSpeak(kind)
  local t = now()
  if FM.lastLineAt and (t - FM.lastLineAt) < FM.LINE_REST then return false end
  local who = rp.who()
  local sit
  if kind == "catch" then
    sit = catchSituation(who)
  else
    sit = R.find(rp.all(), "fishing")
  end
  if not (sit and type(sit.lines) == "table" and #sit.lines > 0) then return false end
  local line = R.next(initDB(), who, sit, nil, rp.targetFor(sit))
  if not line then return false end
  local err = rp.say(line, rp.channel(false, sit), false, sit)
  if err == nil then
    FM.lastLineAt = t
    return true
  end
  return false
end

-- ------------------------------------------- taint-free Double-Right-Click cast & catch --

function FM.isChanneling()
  local spell = try(UnitChannelInfo, "player")
  return type(spell) == "string" and strlower(spell) == "fishing"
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
  FM.maybeSpeak("cast")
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
      if valid then FM.maybeSpeak("catch") end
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
  escBtn:SetScript("OnClick", function() f:Hide() end)
  local function bind()
    if inCombat() then return end
    try(ClearOverrideBindings, f)
    if f:IsShown() then try(SetOverrideBindingClick, f, true, "ESCAPE", escBtn:GetName()) end
  end
  f:HookScript("OnShow", bind)
  f:HookScript("OnHide", bind)
  FM.escRebind = bind
end

local function makeBaitSlot(parent, idx)
  local b = newFrame("Button", "FantasyForceFishBait" .. idx, parent, "SecureActionButtonTemplate")
  if not b then return nil end
  b:SetSize(FM.BAIT_SIZE, FM.BAIT_SIZE)
  b:RegisterForClicks("LeftButtonUp")
  b:SetAttribute("useOnKeyDown", false)
  b:SetAttribute("type", "macro")
  b:SetAttribute("macrotext", "")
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
  b:SetScript("OnEnter", function(self)
    if not (self.itemID and GameTooltip) then return end
    try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_RIGHT")
    try(GameTooltip.SetItemByID, GameTooltip, self.itemID)
    try(GameTooltip.Show, GameTooltip)
  end)
  b:SetScript("OnLeave", hideTooltip)
  b:SetScript("PostClick", function(self)
    if self.baitName then FM.lastBaitName = self.baitName end
  end)
  b:Hide()
  return b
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
local function makeCraftBtn(parent, w, h, label, fillC, edgeC, textC, onClick, tipText)
  local b = newFrame("Button", nil, parent)
  b:SetSize(w, h)
  paintBox(b, fillC, edgeC)
  local topHi = b:CreateTexture(nil, "BACKGROUND", nil, -3)
  ui.paint(topHi, { 1, 0.88, 0.55, 0.16 })
  topHi:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  topHi:SetPoint("TOPRIGHT", b, "TOPRIGHT", -1, -1)
  topHi:SetHeight(1)
  local botSh = b:CreateTexture(nil, "BACKGROUND", nil, -3)
  ui.paint(botSh, { 0, 0, 0, 0.45 })
  botSh:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 1, 1)
  botSh:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  botSh:SetHeight(1)
  local fs = b:CreateFontString(nil, "OVERLAY", h >= 25 and "GameFontNormal" or "GameFontNormalSmall")
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetText(label)
  fs:SetTextColor(textC[1], textC[2], textC[3])
  b.labelText = fs
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  ui.paint(hl, { 1, 0.86, 0.42, 0.18 })
  b:SetScript("OnClick", function() pcall(onClick) end)
  if tipText then ui.tip(b, label, tipText) end
  return b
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

  f:SetSize(W, 313)
  try(f.SetFrameStrata, f, "MEDIUM")
  try(f.SetFrameLevel, f, 30)
  try(f.SetClampedToScreen, f, true)
  try(f.SetDontSavePosition, f, true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:Hide()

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
    local point, _, relPoint, px, py = f:GetPoint(1)
    FM.db().pos = { point = point or "CENTER", relPoint = relPoint or point or "CENTER", x = num(px, 0), y = num(py, 0) }
  end)
  FM.dragHandle = drag

  -- Hand-painted burnished-brass angler's medallion overlapping the top-left corner clasp
  local crestWrap = newFrame("Frame", nil, f)
  crestWrap:SetSize(48, 48)
  crestWrap:SetPoint("TOPLEFT", f, "TOPLEFT", -5, 5)
  try(crestWrap.SetFrameLevel, crestWrap, 36)
  crestWrap:EnableMouse(false)
  local crestTex = crestWrap:CreateTexture(nil, "OVERLAY")
  crestTex:SetAllPoints(crestWrap)
  crestTex:SetTexture(FM.CREST_TEX)
  FM.crestWrap, FM.crestTex = crestWrap, crestTex

  -- Hand-painted askew "Gone Fishin'" wooden sign perched on top of the Tacklebox
  local signWrap = newFrame("Frame", nil, f)
  signWrap:SetSize(212, 106)
  signWrap:SetPoint("BOTTOM", f, "TOP", 10, -24)
  try(signWrap.SetFrameLevel, signWrap, 35)
  signWrap:EnableMouse(false)
  local signTex = signWrap:CreateTexture(nil, "OVERLAY")
  signTex:SetAllPoints(signWrap)
  signTex:SetTexture(FM.SIGN_TEX)
  FM.signWrap, FM.signTex = signWrap, signTex

  -- Hand-painted WoW-themed bait & lures hanging off the top-right brass corner clasp
  local dangleWrap = newFrame("Frame", nil, f)
  dangleWrap:SetSize(118, 118)
  dangleWrap:SetPoint("TOP", f, "TOPRIGHT", 0, -24)
  try(dangleWrap.SetFrameLevel, dangleWrap, 35)
  dangleWrap:EnableMouse(false)
  local dangleTex = dangleWrap:CreateTexture(nil, "OVERLAY")
  dangleTex:SetAllPoints(dangleWrap)
  dangleTex:SetTexture(FM.DANGLE_TEX)
  FM.dangleWrap, FM.dangleTex = dangleWrap, dangleTex

  -- Header band: "Fishing Mode" (left of center latch) + live status pill + X button (right of center latch)
  local titleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  titleText:SetPoint("LEFT", f, "TOPLEFT", 46, -40)
  titleText:SetText("Fishing Mode")
  titleText:SetTextColor(1.00, 0.88, 0.36)
  FM.titleText = titleText

  local closeBtn = newFrame("Button", nil, f)
  closeBtn:SetSize(20, 20)
  closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -INSET_X, -30)
  paintBox(closeBtn, { 0.38, 0.09, 0.08, 0.96 }, { 0.88, 0.70, 0.34, 0.98 })
  local closeX = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  closeX:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
  closeX:SetText("X")
  closeX:SetTextColor(1.00, 0.90, 0.42)
  local closeHl = closeBtn:CreateTexture(nil, "HIGHLIGHT")
  closeHl:SetAllPoints(closeBtn)
  ui.paint(closeHl, { 1, 0.86, 0.42, 0.22 })
  closeBtn:SetScript("OnClick", function() pcall(FM.exit) end)
  ui.tip(closeBtn, "Exit Fishing Mode", "Restore combat gear & close the Tacklebox.")
  FM.closeBtn = closeBtn

  local statusBadge = newFrame("Frame", nil, f)
  statusBadge:SetSize(52, 18)
  statusBadge:SetPoint("RIGHT", closeBtn, "LEFT", -5, 0)
  local sBg, sEdges = paintBox(statusBadge, { 0.04, 0.13, 0.09, 0.96 }, { 0.34, 0.78, 0.54, 0.95 })
  statusBadge.bg, statusBadge.edges = sBg, sEdges
  local statusText = statusBadge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  statusText:SetPoint("CENTER", statusBadge, "CENTER", 0, 0)
  statusText:SetText("Ready")
  statusText:SetTextColor(0.54, 0.98, 0.68)
  FM.statusBadge, FM.statusText = statusBadge, statusText

  -- Section 1: Recessed Pole & Bait Status compartment
  local poleCard = newFrame("Frame", nil, f)
  poleCard:SetPoint("TOPLEFT", f, "TOPLEFT", INSET_X, -69)
  poleCard:SetSize(IW, 48)
  paintTray(poleCard, { 0.06, 0.045, 0.034, 0.92 }, { 0.64, 0.49, 0.25, 0.90 })
  FM.poleCard = poleCard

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
  FM.poleName = poleName

  local baitStatus = poleCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  baitStatus:SetPoint("BOTTOMLEFT", poleSlot, "BOTTOMRIGHT", 8, 2)
  baitStatus:SetWidth(IW - 56)
  baitStatus:SetJustifyH("LEFT")
  try(baitStatus.SetWordWrap, baitStatus, false)
  FM.baitStatus = baitStatus

  -- Section 2: Bait & Lure Supply Compartment
  local baitHead = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  baitHead:SetPoint("TOPLEFT", f, "TOPLEFT", INSET_X + 2, -124)
  baitHead:SetText("Bait & Lure Supply")
  baitHead:SetTextColor(1.00, 0.86, 0.32)

  local baitSub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  baitSub:SetPoint("TOPRIGHT", f, "TOPRIGHT", -(INSET_X + 2), -124)
  baitSub:SetText("1-click to apply")
  baitSub:SetTextColor(0.84, 0.78, 0.66)

  local baitWell = newFrame("Frame", nil, f)
  baitWell:SetPoint("TOPLEFT", f, "TOPLEFT", INSET_X, -139)
  baitWell:SetSize(IW, 51)
  paintTray(baitWell, { 0.035, 0.026, 0.020, 0.93 }, { 0.56, 0.43, 0.22, 0.88 })
  FM.baitWell = baitWell

  local emptyText = baitWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  emptyText:SetPoint("CENTER", baitWell, "CENTER", 0, 0)
  emptyText:SetText("No baits or lures in bags.")
  emptyText:SetTextColor(0.84, 0.78, 0.66)
  emptyText:Hide()
  FM.emptyText = emptyText

  FM.baitButtons = {}
  for i = 1, FM.MAX_BAITS do
    FM.baitButtons[i] = makeBaitSlot(baitWell, i)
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
  FM.outfitText = outfitText

  local changeBtn = makeCraftBtn(
    outfitBox, 58, 22, "Change",
    { 0.22, 0.15, 0.09, 0.96 }, { 0.78, 0.60, 0.30, 0.95 }, { 1.00, 0.88, 0.38 },
    function() FM.cycleFishingSet() end,
    "Cycle which Equipment Set Fishing Mode equips."
  )
  changeBtn:SetPoint("RIGHT", outfitBox, "RIGHT", -4, 0)
  FM.changeBtn = changeBtn

  -- Section 4: Footer (Warcraft crimson-gold Combat Gear button + 2x Right-Click hint)
  local footer = newFrame("Frame", nil, f)
  footer:SetPoint("TOPLEFT", outfitBox, "BOTTOMLEFT", 0, -8)
  footer:SetSize(IW, 46)
  FM.footer = footer

  local combatBtn = makeCraftBtn(
    footer, IW, 26, "Combat Gear",
    { 0.34, 0.10, 0.07, 0.97 }, { 0.88, 0.70, 0.34, 0.98 }, { 1.00, 0.90, 0.42 },
    function() FM.exit() end,
    "Exit Fishing Mode & restore your combat gear, transmog look, and Soft Target Interact setting."
  )
  combatBtn:SetPoint("TOP", footer, "TOP", 0, 0)
  FM.combatBtn = combatBtn

  local hintText = footer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  hintText:SetPoint("TOP", combatBtn, "BOTTOM", 0, -6)
  hintText:SetText("2x Right-Click: Cast & Catch")
  hintText:SetTextColor(0.86, 0.80, 0.68)
  FM.hintText = hintText

  -- Restore saved position (or place neatly on the right-center of screen)
  local pos = FM.db().pos
  f:ClearAllPoints()
  if type(pos) == "table" and type(pos.point) == "string" then
    f:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, num(pos.x, 0), num(pos.y, 0))
  else
    f:SetPoint("CENTER", UIParent, "CENTER", 260, 40)
  end

  f:SetScript("OnHide", hideTooltip)
  closeOnEscapeSafe(f)
  return f
end

function FM.refreshStatus()
  if not FM.statusBadge then return end
  local ch = FM.isChanneling()
  if ch then
    FM.statusText:SetText("Fishing...")
    FM.statusText:SetTextColor(0.56, 0.90, 1.00)
    ui.paint(FM.statusBadge.bg, { 0.04, 0.11, 0.18, 0.96 })
    for _, e in ipairs(FM.statusBadge.edges) do ui.paint(e, { 0.36, 0.76, 0.98, 0.95 }) end
    FM.statusBadge:SetWidth(66)
  else
    FM.statusText:SetText("Ready")
    FM.statusText:SetTextColor(0.54, 0.98, 0.68)
    ui.paint(FM.statusBadge.bg, { 0.04, 0.13, 0.09, 0.96 })
    for _, e in ipairs(FM.statusBadge.edges) do ui.paint(e, { 0.34, 0.78, 0.54, 0.95 }) end
    FM.statusBadge:SetWidth(52)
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
      local b = FM.baitButtons[i]
      local it = baits[i]
      if b then
        if it then
          local col = (i - 1) % FM.BAIT_COLS
          local row = floor((i - 1) / FM.BAIT_COLS)
          b.itemID, b.baitName = it.id, it.name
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
          b:Hide()
        end
      end
    end
    f:SetHeight(262 + wellH)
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
  if #sets > 1 then
    FM.changeBtn:Show()
    FM.outfitText:SetWidth(IW - 72)
  else
    FM.changeBtn:Hide()
    FM.outfitText:SetWidth(IW - 16)
  end
end

function FM.showTacklebox()
  local f = FM.makeTacklebox()
  if not f then return nil end
  FM.refreshTacklebox()
  f:Show()
  return f
end

function FM.hideTacklebox()
  if FM.frame and FM.frame:IsShown() then
    FM.frame:Hide()
  end
end

-- --------------------------------------------------------------- /rp fish --

function FM.slash(rest)
  local arg = strlower(trim(rest))
  if arg == "on" or arg == "enter" or arg == "start" then
    FM.enter()
    return nil
  elseif arg == "off" or arg == "exit" or arg == "stop" or arg == "combat" then
    FM.exit()
    return nil
  elseif arg == "box" or arg == "ui" or arg == "tacklebox" then
    if FM.active then FM.showTacklebox() else FM.enter() end
    return nil
  end
  if FM.active then FM.exit() else FM.enter() end
  return nil
end

-- ---------------------------------------------------------------- events --

function FM.onEvent(event, arg1)
  if event == "GLOBAL_MOUSE_DOWN" then
    FM.onGlobalMouseDown(arg1)
  elseif event == "GLOBAL_MOUSE_UP" then
    FM.onGlobalMouseUp(arg1)
  elseif event == "PLAYER_REGEN_DISABLED" then
    FM.disarmClick()
    if FM.frame and FM.escRebind then try(ClearOverrideBindings, FM.frame) end
  elseif event == "PLAYER_REGEN_ENABLED" then
    if FM.escRebind then pcall(FM.escRebind) end
    if FM.pendingExit then
      FM.exit(false)
      return
    end
    if FM.dirty and FM.frame and FM.frame:IsShown() then
      FM.refreshTacklebox()
    end
  elseif event == "BAG_UPDATE_DELAYED" or event == "UNIT_INVENTORY_CHANGED" then
    if event == "UNIT_INVENTORY_CHANGED" and arg1 and arg1 ~= "player" then return end
    if FM.frame and FM.frame:IsShown() then
      FM.refreshTacklebox()
    end
  elseif event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
    if arg1 and arg1 ~= "player" then return end
    FM.refreshStatus()
  elseif event == "EQUIPMENT_SETS_CHANGED" then
    if FM.frame and FM.frame:IsShown() then FM.refreshTacklebox() end
    if FM.active or FM.shouldShowCombatSlice() then pcall(rp.redraw) end
  elseif event == "PLAYER_LOGIN" then
    local db = FM.db()
    if db.active then
      FM.active = true
      if not inCombat() then
        FM.makeButton()
        FM.showTacklebox()
      end
      pcall(rp.redraw)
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
    "UNIT_SPELLCAST_CHANNEL_START",
    "UNIT_SPELLCAST_CHANNEL_STOP",
    "EQUIPMENT_SETS_CHANGED",
  }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event, ...) pcall(FM.onEvent, event, ...) end)
end
