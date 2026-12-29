-- FantasyForce Auto-Potions (AutoPots.lua): six macros that always use the best consumable you carry.
--
-- FF Heal, FF Mana, FF Bandage, FF Food, FF Drink and FF Utility. Each is made only when "Put on Bar" is clicked (or
-- its preview icon is dragged), and from then on kept up to date out of combat as the bags, the cooldowns, the spells
-- known and the place change. The panel (/ff pots) picks what each may use and in which order; it's saved per character
-- in FantasyForceCharDB.autoPots.
--
-- How one press works. What shares a cooldown is a bucket (mana gems and runes; potions; each spell is its own). A
-- plain press goes down one bucket's items in order, so it uses the first one carried, and a spent stack falls through
-- to the next even in a fight, when macros can't change. The next bucket is on the backup key (Shift or right-click),
-- a third on Alt. No press reaches two buckets, so nothing is ever wasted: a thing whose cooldown isn't shared is never
-- chained after another.
--
-- The macro's icon is always the question mark, so its #showtooltip line gives the bar its icon, count and cooldown.
--
-- Macros can't be made, changed or picked up in combat: a change then waits for PLAYER_REGEN_ENABLED. No OnUpdate: one
-- timer, for the moment the next cooldown ends. Plain Lua 5.1, 7-bit ASCII.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpActions or not ns.ff or not ns.ffx then return end

local rp, A, x = ns.rp, ns.rpActions, ns.ffx
local try, str, print_ = ns.try, ns.str, ns.print
local num, newFrame = x.num, x.newFrame
local type, ipairs, pairs, pcall, tostring = type, ipairs, pairs, pcall, tostring
local max, min, floor = math.max, math.min, math.floor
local concat, insert, remove = table.concat, table.insert, table.remove

local AP = {
  ICON = "INV_MISC_QUESTIONMARK",
  LIMIT = 255, -- bytes in a macro
  GCD = 1.55, -- a cooldown no longer than this is the global one
  dirty = false, -- a change is waiting for the fight to end
  lastCount = {}, -- each item's last count the game would say
  spellKnown = {}, -- [spell] = whether it's known and castable, until the spells change
  iconSet = {}, -- [slot key] = the macro's icon is known to be the question mark, this session
  castCdUntil = {}, -- [bucket key] = GetTime() when a cast-tracked fallback cooldown ends
  lastCastAt = 0, -- GetTime() of the player's most recent UNIT_SPELLCAST_SUCCEEDED
  lastDrop = nil, -- { key, dur, at } for a CHAINS item whose count just fell before cast event
  timerGen = 0,
}
ns.autoPots = AP
ns.AutoPots = AP

-- ----------------------------------------------------------------- reading --

local function inCombat() return try(InCombatLockdown) and true or false end

-- A value the game keeps from addons (WoW Forever 12.0): asked before any test, comparison or index.
local function hidden(v)
  if type(issecretvalue) == "function" then
    local ok, s = pcall(issecretvalue, v)
    if not ok or s then return true end
  end
  if v == nil then return false end
  if type(canaccessvalue) == "function" then
    local ok, can = pcall(canaccessvalue, v)
    if ok and can == false then return true end
  end
  if type(issecrettable) == "function" and type(v) == "table" then
    local ok, s = pcall(issecrettable, v)
    if ok and s then return true end
  end
  return false
end
local function safeNum(v, d)
  if hidden(v) then return d end
  return num(v, d)
end

local function playerClass()
  local _, class = try(UnitClass, "player")
  return not hidden(class) and class or ""
end

-- How many of an item are in the bags; what it last was while the game won't say.
function AP.itemCount(id)
  local n = try((type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount, id)
  n = safeNum(n, nil)
  if n then AP.lastCount[id] = n end
  return n or AP.lastCount[id] or 0
end

-- Seconds left of a cooldown, plus whether any returned value was secret.
-- 0 when ready, only the global cooldown, disabled, or hidden.
local function cooldownLeft(start, dur, enable)
  if hidden(start) then return 0, true end
  if type(start) == "table" then
    local t = start
    start, dur, enable = t.startTime, t.duration, t.isEnabled
  end
  local sawSecret = hidden(start) or hidden(dur) or hidden(enable)
  if enable ~= nil and not hidden(enable) and (enable == false or safeNum(enable, 1) == 0) then
    return 0, sawSecret
  end
  start, dur = safeNum(start, 0), safeNum(dur, 0)
  if start <= 0 or dur <= AP.GCD then return 0, sawSecret end
  return min(dur, max(0, start + dur - safeNum(try(GetTime), 0))), sawSecret
end

local function bagSlotCooldown(id)
  local getSlots = (type(C_Container) == "table" and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local getId = (type(C_Container) == "table" and C_Container.GetContainerItemID) or GetContainerItemID
  local getCd = (type(C_Container) == "table" and C_Container.GetContainerItemCooldown) or GetContainerItemCooldown
  if type(getSlots) ~= "function" or type(getId) ~= "function" or type(getCd) ~= "function" then
    return 0, false
  end
  local lastBag, sawSecret = safeNum(NUM_BAG_SLOTS, 4), false
  for bag = 0, lastBag do
    local slots = safeNum(try(getSlots, bag), 0)
    for slot = 1, slots do
      local itemId = safeNum(try(getId, bag, slot), 0)
      if itemId == id then
        local start, dur, enable = try(getCd, bag, slot)
        local left, sec = cooldownLeft(start, dur, enable)
        if sec then sawSecret = true end
        if left > 0 then return left, sawSecret end
      end
    end
  end
  return 0, sawSecret
end

-- Shared cooldown key for cast-tracked fallback (when WoW 12.0 returns secret cooldown values).
local function bucketCdKey(slotKey, bucket)
  if bucket == "potion" then return "potion" end
  if bucket == "bandage" then return "bandage" end
  if bucket == "conjured" and slotKey then return slotKey .. ":conjured" end
  return nil
end

local function castCdLeft(slotKey, bucket)
  local key = bucketCdKey(slotKey, bucket)
  local untilAt = key and AP.castCdUntil[key]
  if not untilAt then return 0 end
  local rem = untilAt - safeNum(try(GetTime), 0)
  if rem <= 0 then
    AP.castCdUntil[key] = nil
    return 0
  end
  return rem
end

local function probeItemCooldown(id)
  local best, sawSecret = 0, false
  local function probe(fn)
    if type(fn) ~= "function" then return end
    local start, dur, enable = try(fn, id)
    local left, sec = cooldownLeft(start, dur, enable)
    if sec then sawSecret = true end
    if left > best then best = left end
  end
  if type(C_Item) == "table" then probe(C_Item.GetItemCooldown) end
  if best <= 0 and type(C_Container) == "table" then probe(C_Container.GetItemCooldown) end
  if best <= 0 then probe(GetItemCooldown) end
  if best <= 0 then
    local left, sec = bagSlotCooldown(id)
    if sec then sawSecret = true end
    if left > best then best = left end
  end
  return best, sawSecret
end

function AP.itemCooldownLeft(id, slotKey, bucket)
  local best = probeItemCooldown(id)
  if best > 0 then return best end
  if slotKey and bucket then
    local rem = castCdLeft(slotKey, bucket)
    if rem > 0 then return rem end
  end
  return 0
end

function AP.spellCooldownLeft(spell)
  if type(C_Spell) == "table" and type(C_Spell.GetSpellCooldown) == "function" then
    local cd = try(C_Spell.GetSpellCooldown, spell)
    if hidden(cd) then return 0 end
    if type(cd) == "table" then return cooldownLeft(cd.startTime, cd.duration) end
  end
  local start, dur = try(GetSpellCooldown, spell)
  return cooldownLeft(start, dur)
end

function AP.knowsSpell(spell)
  local yes = AP.spellKnown[spell]
  if yes == nil then
    yes = A.known(spell) ~= nil and not A.isSpellPassive(spell)
    AP.spellKnown[spell] = yes
  end
  return yes
end

-- The level an item asks for, when it's above yours (else nil): it's carried, but can't be used yet.
local function levelNeeded(id)
  local _, _, _, _, need = x.itemInfo(id)
  need = safeNum(need, 0)
  local level = safeNum(try(UnitLevel, "player"), 0)
  return level > 0 and need > level and need or nil
end

-- The battlegrounds by instance id (Classic's, and the reworked maps'): a battleground's own bandages work only there.
local BG_MAPS = { [30] = "AV", [489] = "WSG", [2106] = "WSG", [529] = "AB", [2107] = "AB" }

-- Whether you're in a battleground, and which when the game's id for it is one we know.
function AP.battleground()
  local inside, kind = try(IsInInstance)
  if hidden(inside) or hidden(kind) or not inside or kind ~= "pvp" then return false end
  local _, _, _, _, _, _, _, id = try(GetInstanceInfo)
  return true, BG_MAPS[safeNum(id, 0)]
end

-- ------------------------------------------------------------- what's in each --

-- An item: its name, its id (or its ids, best first: a healthstone's talent ranks), what it shares a cooldown with.
-- more: off (starts unticked), core (listed even when it isn't carried), bg (battlegrounds only; a map's name: that
-- one only), class (whose core it is).
local function item(name, ids, bucket, more)
  local d = more or {}
  if type(ids) ~= "table" then ids = { ids } end
  d.key, d.name, d.ids, d.bucket = "item:" .. ids[#ids], name, ids, bucket
  return d
end
-- A spell: its own bucket; listed only once it's known. self: always cast on yourself.
local function spell(name, more)
  local d = more or {}
  d.key, d.name, d.spell, d.bucket = "spell:" .. name, name, name, "spell:" .. name
  return d
end

local SLOTS = {
  {
    key = "heal", macro = "FF Heal", label = "Heal", conjured = "Stone",
    empty = function() return "potion" end,
    list = {
      item("Major Healthstone", { 19013, 19012, 9421 }, "conjured", { core = true }),
      item("Greater Healthstone", { 19011, 19010, 5510 }, "conjured"),
      item("Healthstone", { 19009, 19008, 5509 }, "conjured"),
      item("Lesser Healthstone", { 19007, 19006, 5511 }, "conjured"),
      item("Minor Healthstone", { 19005, 19004, 5512 }, "conjured"),
      item("Whipper Root Tuber", 11951, "conjured"),
      item("Night Dragon's Breath", 11952, "conjured", { off = true }),
      spell("Rapid Regeneration", { racial = true }),
      spell("Desperate Prayer"),
      spell("Stoneform", { off = true, racial = true }),
      spell("Lay on Hands", { off = true, self = true }),
      spell("Frenzied Regeneration", { off = true }),
      spell("Last Stand", { off = true }),
      spell("Cannibalize", { off = true, racial = true }),
      item("Major Healing Draught", 17348, "potion", { bg = true }),
      item("Superior Healing Draught", 17349, "potion", { bg = true }),
      item("Major Healing Potion", 13446, "potion", { core = true }),
      item("Combat Healing Potion", 18839, "potion"),
      item("Superior Healing Potion", 3928, "potion"),
      item("Greater Healing Potion", 1710, "potion"),
      item("Wildvine Potion", 9144, "potion"),
      item("Healing Potion", 929, "potion"),
      item("Discolored Healing Potion", 4596, "potion"),
      item("Lesser Healing Potion", 858, "potion"),
      item("Minor Healing Potion", 118, "potion"),
      item("Major Rejuvenation Potion", 18253, "potion", { off = true }),
      item("Minor Rejuvenation Potion", 2456, "potion", { off = true }),
    },
  },
  {
    key = "mana", macro = "FF Mana", label = "Mana", conjured = "Gem/Rune",
    empty = function(class) return class == "MAGE" and "conjured" or "potion" end,
    list = {
      item("Mana Ruby", 8008, "conjured", { core = true, class = "MAGE" }),
      item("Mana Citrine", 8007, "conjured", { core = true, class = "MAGE" }),
      item("Mana Jade", 5513, "conjured", { core = true, class = "MAGE" }),
      item("Mana Agate", 5514, "conjured", { core = true, class = "MAGE" }),
      item("Demonic Rune", 12662, "conjured", { core = true }),
      item("Dark Rune", 20520, "conjured", { core = true }),
      item("Night Dragon's Breath", 11952, "conjured", { off = true }),
      item("Major Mana Draught", 17351, "potion", { bg = true }),
      item("Superior Mana Draught", 17352, "potion", { bg = true }),
      item("Major Mana Potion", 13444, "potion", { core = true }),
      item("Combat Mana Potion", 18841, "potion"),
      item("Superior Mana Potion", 13443, "potion"),
      item("Greater Mana Potion", 6149, "potion"),
      item("Mana Potion", 3827, "potion"),
      item("Lesser Mana Potion", 3385, "potion"),
      item("Minor Mana Potion", 2455, "potion"),
      item("Major Rejuvenation Potion", 18253, "potion", { off = true }),
      item("Minor Rejuvenation Potion", 2456, "potion", { off = true }),
      spell("Evocation", { off = true }),
      spell("Innervate", { off = true, self = true }),
    },
  },
  {
    key = "bandage", macro = "FF Bandage", label = "Bandage", targeted = true,
    empty = function() return "bandage" end,
    list = {
      item("Alterac Heavy Runecloth Bandage", 19307, "bandage", { bg = "AV" }),
      item("Arathi Basin Runecloth Bandage", 20066, "bandage", { bg = "AB" }),
      item("Warsong Gulch Runecloth Bandage", 19066, "bandage", { bg = "WSG" }),
      item("Defiler's Runecloth Bandage", 20234, "bandage", { bg = "AB" }),
      item("Highlander's Runecloth Bandage", 20243, "bandage", { bg = "AB" }),
      item("Heavy Runecloth Bandage", 14530, "bandage", { core = true }),
      item("Runecloth Bandage", 14529, "bandage", { core = true }),
      item("Heavy Mageweave Bandage", 8545, "bandage"),
      item("Mageweave Bandage", 8544, "bandage"),
      item("Heavy Silk Bandage", 6451, "bandage"),
      item("Silk Bandage", 6450, "bandage"),
      item("Heavy Wool Bandage", 3531, "bandage"),
      item("Wool Bandage", 3530, "bandage"),
      item("Heavy Linen Bandage", 2581, "bandage"),
      item("Linen Bandage", 1251, "bandage"),
    },
  },
  {
    key = "food", macro = "FF Food", label = "Food", bagKind = "food",
    empty = function() return "food" end,
    list = {
      item("Conjured Cinnamon Roll", 22895, "food", { core = true }),
      item("Conjured Sweet Roll", 8076, "food"),
      item("Conjured Sourdough", 8075, "food"),
      item("Conjured Pumpernickel", 1487, "food"),
      item("Conjured Rye", 1114, "food"),
      item("Conjured Bread", 1113, "food"),
      item("Conjured Muffin", 5349, "food"),
      item("Alterac Swiss", 8932, "food"),
      item("Deep Fried Plantains", 8953, "food"),
      item("Roasted Quail", 8952, "food", { core = true }),
      item("Spinefin Halibut", 8957, "food"),
      item("Homemade Cherry Pie", 8950, "food"),
      item("Cured Ham Steak", 4599, "food"),
      item("Soft Banana Bread", 4601, "food"),
      item("Wild Hog Shank", 3771, "food"),
      item("Mulgore Spice Bread", 4544, "food"),
      item("Moist Cornbread", 4542, "food"),
      item("Freshly Baked Bread", 4541, "food"),
      item("Tough Hunk of Bread", 4540, "food"),
    },
  },
  {
    key = "drink", macro = "FF Drink", label = "Drink", bagKind = "drink",
    empty = function() return "drink" end,
    list = {
      item("Conjured Crystal Water", 8079, "drink", { core = true }),
      item("Conjured Sparkling Water", 8078, "drink"),
      item("Conjured Mineral Water", 8077, "drink"),
      item("Conjured Spring Water", 3772, "drink"),
      item("Conjured Purified Water", 2136, "drink"),
      item("Conjured Fresh Water", 2288, "drink"),
      item("Conjured Water", 5350, "drink"),
      item("Morning Glory Dew", 8766, "drink", { core = true }),
      item("Moonberry Juice", 1645, "drink"),
      item("Sweet Nectar", 1708, "drink"),
      item("Melon Juice", 1205, "drink"),
      item("Ice Cold Milk", 1179, "drink"),
      item("Refreshing Spring Water", 159, "drink"),
    },
  },
  {
    key = "utility", macro = "FF Utility", label = "Utility",
    empty = function() return "potion" end,
    list = {
      item("Free Action Potion", 5634, "potion", { core = true }),
      item("Living Action Potion", 20008, "potion", { core = true }),
      item("Limited Invulnerability Potion", 3387, "potion", { core = true }),
      item("Swiftness Potion", 2459, "potion", { core = true }),
      item("Restorative Potion", 9030, "potion"),
      item("Invisibility Potion", 9172, "potion"),
      item("Lesser Invisibility Potion", 3823, "potion"),
      item("Mighty Rage Potion", 13442, "potion", { core = true, class = "WARRIOR" }),
      item("Thistle Tea", 7676, "tea", { core = true, class = "ROGUE" }),
      item("Elixir of Poison Resistance", 3386, "cleanse"),
      item("Powerful Anti-Venom", 19440, "antivenom"),
      item("Strong Anti-Venom", 6453, "antivenom"),
      item("Anti-Venom", 6452, "antivenom"),
      item("Greater Fire Protection Potion", 13457, "potion"),
      item("Greater Shadow Protection Potion", 13459, "potion"),
      item("Greater Nature Protection Potion", 13458, "potion"),
      item("Greater Frost Protection Potion", 13456, "potion"),
      item("Greater Arcane Protection Potion", 13461, "potion"),
    },
  },
}
AP.SLOTS = SLOTS
local SLOT_BY_KEY = {}
for _, s in ipairs(SLOTS) do SLOT_BY_KEY[s.key] = s end

-- The buckets a press may run down: everything in one shares a cooldown. From any other bucket a press uses one thing.
local CHAINS = { conjured = true, potion = true, bandage = true }

-- ------------------------------------------------------------------- saved --

local MODIFIERS = { "shift", "alt", "ctrl", "none" }
AP.MODIFIERS = MODIFIERS

local function macroIndex(slot)
  if not slot then return nil end
  local idx = safeNum(try(GetMacroIndexByName, slot.macro), 0)
  return idx > 0 and idx or nil
end
function AP.hasMacro(slotKey) return macroIndex(SLOT_BY_KEY[slotKey]) ~= nil end

local function actionSlotBinding(s)
  if s >= 1 and s <= 12 then return "ACTIONBUTTON" .. s end
  if s >= 25 and s <= 36 then return "MULTIACTIONBAR3BUTTON" .. (s - 24) end
  if s >= 37 and s <= 48 then return "MULTIACTIONBAR4BUTTON" .. (s - 36) end
  if s >= 49 and s <= 60 then return "MULTIACTIONBAR2BUTTON" .. (s - 48) end
  if s >= 61 and s <= 72 then return "MULTIACTIONBAR1BUTTON" .. (s - 60) end
  if s >= 145 and s <= 156 then return "MULTIACTIONBAR5BUTTON" .. (s - 144) end
  if s >= 157 and s <= 168 then return "MULTIACTIONBAR6BUTTON" .. (s - 156) end
  if s >= 169 and s <= 180 then return "MULTIACTIONBAR7BUTTON" .. (s - 168) end
  return nil
end

local function modInKey(key)
  if type(key) ~= "string" or key == "" then return nil end
  local u = key:upper()
  if u:find("SHIFT-", 1, true) then return "shift" end
  if u:find("ALT-", 1, true) then return "alt" end
  if u:find("CTRL-", 1, true) then return "ctrl" end
  return nil
end

-- The action-bar key bound to this macro (if detectable on standard bars), preferring a modified bind.
function AP.boundKey(slotKey)
  if type(GetActionInfo) ~= "function" or type(GetBindingKey) ~= "function" then return nil end
  local slot = SLOT_BY_KEY[slotKey]
  local idx = macroIndex(slot)
  if not idx then return nil end
  local fallback
  for s = 1, 180 do
    local aType, aId = try(GetActionInfo, s)
    if not hidden(aType) and aType == "macro" then
      local matched = safeNum(aId, 0) == idx
      if not matched and type(GetActionText) == "function" then
        matched = str(try(GetActionText, s)) == slot.macro
      end
      if matched then
        local cmd = actionSlotBinding(s)
        local k1, k2
        if cmd then k1, k2 = try(GetBindingKey, cmd) end
        if (hidden(k1) or str(k1) == "") and (hidden(k2) or str(k2) == "") then
          k1, k2 = try(GetBindingKey, "CLICK BT4Button" .. s .. ":LeftButton")
        end
        for _, k in ipairs({ k1, k2 }) do
          if not hidden(k) and type(k) == "string" and k ~= "" then
            if modInKey(k) then return k end
            if not fallback then fallback = k end
          end
        end
      end
    end
  end
  return fallback
end

function AP.boundMod(slotKey)
  return modInKey(AP.boundKey(slotKey))
end

-- FantasyForceCharDB.autoPots = { scope, showAll, slots = { [slot key] = { order = { entry keys }, enabled =
-- { [entry key] = bool, only where it's not the default }, custom = { { id, name, bucket } }, mod, selfOnly,
-- autoDetectBagFood } } }
function AP.db()
  local c = rp.charDB()
  if type(c.autoPots) ~= "table" then c.autoPots = {} end
  if type(c.autoPots.slots) ~= "table" then c.autoPots.slots = {} end
  return c.autoPots
end

local NONE = {}
-- A macro's settings: to write them (its tables made if need be), or only to read.
local function cfgOf(slotKey, write)
  local slots = AP.db().slots
  local c = slots[slotKey]
  if type(c) ~= "table" then
    if not write then return NONE end
    c = {}
    slots[slotKey] = c
  end
  return c
end
local function tableIn(t, key, write)
  if type(t[key]) ~= "table" then
    if not write then return NONE end
    t[key] = {}
  end
  return t[key]
end

function AP.modifier(slotKey)
  local m = cfgOf(slotKey).mod
  for _, v in ipairs(MODIFIERS) do if m == v then return v end end
  if AP.boundMod(slotKey) == "shift" then return "none" end
  return "shift"
end

-- Bandages: only ever yourself, or a friend you're targeting first.
function AP.selfOnly() return cfgOf("bandage").selfOnly ~= false end
-- Food or drink found in the bags when nothing on the list is carried (per slot: "food" or "drink").
function AP.autoDetect(slotKey)
  local c = cfgOf(slotKey or AP.tab)
  if type(c.autoDetectBag) == "boolean" then return c.autoDetectBag end
  return c.autoDetectBagFood ~= false
end

-- The third bucket's modifier.
local function thirdModifier(mod) return mod == "alt" and "shift" or "alt" end

-- What a macro's own items may share a cooldown with. "other": with nothing, so it's never chained.
local BUCKETS = { food = { "food" }, drink = { "drink" }, bandage = { "bandage" } }
local COMBAT_BUCKETS = { "potion", "conjured", "other" }
function AP.bucketChoices(slotKey) return BUCKETS[slotKey] or COMBAT_BUCKETS end

-- The items the player added to a macro, as defs of ours.
local function customDefs(slotKey)
  local out, seen = {}, {}
  for _, c in ipairs(tableIn(cfgOf(slotKey), "custom")) do
    local id = type(c) == "table" and type(c.id) == "number" and c.id or nil
    if id and not seen[id] then
      seen[id] = true
      local bucket = AP.bucketChoices(slotKey)[1]
      for _, b in ipairs(AP.bucketChoices(slotKey)) do if c.bucket == b then bucket = b end end
      out[#out + 1] = item(type(c.name) == "string" and c.name or "Item " .. id, id,
        bucket == "other" and "other:" .. id or bucket, { custom = c, share = bucket })
    end
  end
  return out
end

-- A macro's things in the player's order: { def }. One not in the saved order yet (added by an update) goes after the
-- one it follows by default.
local function ordered(slotKey)
  local defs, byKey, out, placed = {}, {}, {}, {}
  for _, d in ipairs(SLOT_BY_KEY[slotKey].list) do defs[#defs + 1] = d end
  for _, d in ipairs(customDefs(slotKey)) do defs[#defs + 1] = d end
  local order = tableIn(cfgOf(slotKey), "order")
  if #order == 0 then return defs end
  for _, d in ipairs(defs) do byKey[d.key] = d end
  for _, key in ipairs(order) do
    if byKey[key] and not placed[key] then
      out[#out + 1] = byKey[key]
      placed[key] = true
    end
  end
  for i, d in ipairs(defs) do
    if not placed[d.key] then
      local at = 1
      for j, o in ipairs(out) do if i > 1 and o == defs[i - 1] then at = j + 1 end end
      insert(out, at, d)
      placed[d.key] = true
    end
  end
  return out
end

-- The one of a macro's things that is an item, or nil.
function AP.defFor(slotKey, id)
  for _, d in ipairs(ordered(slotKey)) do
    for _, i in ipairs(d.ids or NONE) do if i == id then return d end end
  end
end

-- ------------------------------------------------------------------ entries --

-- What the character can do with def right now: { def, key, name, bucket, enabled, count, steps = { { id or spell,
-- cd } }, available, cd, why }. Steps are what a macro line would use, one for each id carried; why says, in a word,
-- what keeps a carried thing from being used here.
local function entryOf(slotKey, def, inBG, map)
  local set = tableIn(cfgOf(slotKey), "enabled")[def.key]
  local e = { def = def, key = def.key, name = def.name, bucket = def.bucket, spell = def.spell, count = 0, steps = {} }
  if type(set) == "boolean" then e.enabled = set else e.enabled = not def.off end
  if def.spell then
    e.steps[1] = { spell = def.spell, self = def.self, cd = AP.spellCooldownLeft(def.spell) }
  else
    for _, id in ipairs(def.ids) do
      local n = AP.itemCount(id)
      if n > 0 then
        e.count = e.count + n
        local need = levelNeeded(id)
        if need then e.why = "Level " .. need
        else e.steps[#e.steps + 1] = { id = id, cd = AP.itemCooldownLeft(id, slotKey, def.bucket) } end
      end
    end
    if def.bg and (not inBG or (type(def.bg) == "string" and map and map ~= def.bg)) then
      e.why = "BG only"
      e.steps = {}
    end
  end
  e.available = #e.steps > 0
  for _, s in ipairs(e.steps) do e.cd = min(e.cd or s.cd, s.cd) end
  return e
end

-- Everything a macro may use, in the player's order; a spell only once it's known.
function AP.entries(slotKey)
  local out = {}
  local inBG, map = AP.battleground()
  for _, d in ipairs(ordered(slotKey)) do
    if not d.spell or AP.knowsSpell(d.spell) then out[#out + 1] = entryOf(slotKey, d, inBG, map) end
  end
  return out
end

-- The ones the panel lists: what's carried or known, and the few worth setting up before you have them; or all.
function AP.visibleEntries(slotKey)
  local all = AP.entries(slotKey)
  if AP.db().showAll then return all end
  local out, class = {}, playerClass()
  for _, e in ipairs(all) do
    local d = e.def
    if e.spell or e.count > 0 or (d.core and (not d.class or d.class == class)) then out[#out + 1] = e end
  end
  return out
end

-- ----------------------------------------------------------------- the macro --

-- The buckets with something enabled and usable now, in order: { key, cd, chain, steps }. In one, what's ready goes
-- before what isn't (a shared cooldown says the same of them all, and changes nothing).
local function bucketsOf(entries)
  local out, byKey = {}, {}
  for _, e in ipairs(entries) do
    if e.enabled and e.available then
      local b = byKey[e.bucket]
      if not b then
        b = { key = e.bucket, chain = CHAINS[e.bucket], ready = {}, waiting = {} }
        byKey[e.bucket] = b
        out[#out + 1] = b
      end
      for _, s in ipairs(e.steps) do insert(s.cd > 0 and b.waiting or b.ready, s) end
      b.cd = min(b.cd or e.cd, e.cd)
    end
  end
  for _, b in ipairs(out) do
    b.steps = b.ready
    for _, s in ipairs(b.waiting) do insert(b.steps, s) end
  end
  return out
end

-- Takes the first ready bucket out of the list; with none ready, the soonest (soonest) or the first.
local function take(buckets, soonest)
  local at
  for i, b in ipairs(buckets) do
    if b.cd <= 0 then at = i break end
  end
  if not at and soonest then
    for i, b in ipairs(buckets) do
      if not at or b.cd < buckets[at].cd then at = i end
    end
  end
  return remove(buckets, at or 1)
end

-- What an empty-handed macro shows: the first ticked item of the bucket the macro is known by, else of any.
local function fallbackStep(slot, entries)
  local want = slot.empty(playerClass())
  local function find(ok)
    for _, e in ipairs(entries) do
      if not e.spell and not e.def.bg and ok(e) then return { id = e.def.ids[1] } end
    end
  end
  return find(function(e) return e.enabled and e.bucket == want end) or find(function(e) return e.enabled end)
    or find(function() return true end)
end

-- Food that also buffs is saved for when it's wanted: by name (Classic's), and by what its spell says it does.
local BUFF_FOOD = {}
for _, name in ipairs({ "Smoked Desert Dumplings", "Grilled Squid", "Nightfin Soup", "Poached Sunscale Salmon",
  "Runn Tum Tuber Surprise", "Dirge's Kickin' Chimaerok Chops", "Tender Wolf Steak", "Monster Omelet", "Mightfish Steak",
  "Hot Smoked Bass", "Sagefish Delight", "Smoked Sagefish", "Dragonbreath Chili", "Spider Sausage", "Roast Raptor",
  "Carrion Surprise", "Jungle Stew", "Soothing Turtle Bisque", "Heavy Crocolisk Stew", "Hot Lion Chops", "Curiously Tasty Omelet",
  "Heavy Kodo Stew", "Giant Clam Scorcho", "Goldthorn Tea", "Lean Wolf Steak", "Barbecued Buzzard Wing",
  "Savory Deviate Delight", "Blessed Sunfruit", "Blessed Sunfruit Juice" }) do BUFF_FOOD[name:lower()] = true end
local BUFF_WORDS = { "well fed", "stamina", "spirit", "intellect", "agility", "strength", "attack power", "spell power",
  "mana every", "health every", "mana per 5", "health per 5", "increases" }

-- "food" or "drink" for a carried thing that's plainly one (it = A.bagUseItems's: { name, itemId, useSpell }), and
-- whether it buffs too; nil for anything else (strong drink included).
function AP.foodKind(it)
  local _, _, _, _, _, classID, subclassID = try((type(C_Item) == "table" and C_Item.GetItemInfoInstant) or GetItemInfoInstant, it.itemId)
  local isFood = safeNum(classID, -1) == 0 and safeNum(subclassID, -1) == 5
  local does, name = str(it.useSpell):lower(), str(it.name):lower()
  local kind
  if does == "drink" then kind = "drink"
  elseif does == "food" or does == "refreshment" then kind = "food"
  elseif isFood and not does:find("alcohol", 1, true) then
    kind = "food"
    for _, w in ipairs({ "water", "juice", "milk", "nectar", "dew", "drink" }) do
      if name:find(w, 1, true) then kind = "drink" end
    end
  end
  if not kind then return nil end
  if BUFF_FOOD[name] then return kind, true end
  local _, spellID = try((type(C_Item) == "table" and C_Item.GetItemSpell) or GetItemSpell, it.itemId)
  spellID = safeNum(spellID, 0)
  local says = str(try((type(C_Spell) == "table" and C_Spell.GetSpellDescription) or GetSpellDescription, spellID)):lower()
  for _, w in ipairs(BUFF_WORDS) do
    if says:find(w, 1, true) then return kind, true end
  end
  return kind, false
end

-- The best plain food and drink in the bags that the Food and Drink lists haven't got, by item level:
-- { food = item id, drink = item id }. Kept (AP.found) until the bags or the settings change.
local function foundInBags()
  if AP.found then return AP.found end
  local best, levels, listed = {}, {}, {}
  AP.found = best
  for _, slotKey in ipairs({ "food", "drink" }) do
    for _, d in ipairs(ordered(slotKey)) do
      for _, id in ipairs(d.ids) do listed[id] = true end
    end
  end
  for _, it in ipairs(A.bagUseItems()) do
    local kind, buffs = AP.foodKind(it)
    if kind and not buffs and not listed[it.itemId] and not levelNeeded(it.itemId) then
      local _, _, _, ilvl = x.itemInfo(it.itemId)
      ilvl = safeNum(ilvl, 0)
      if not best[kind] or ilvl > levels[kind] then best[kind], levels[kind] = it.itemId, ilvl end
    end
  end
  return best
end

-- Food or Drink slot: first ticked & carried item on its list, else the best plain matching one found in bags.
local function bagPlan(plan, entries)
  local kind = plan.slot.bagKind
  local step
  for _, e in ipairs(entries) do
    if e.enabled and e.available then step = e.steps[1] break end
  end
  if not step and AP.autoDetect(plan.slot.key) then
    local id = foundInBags()[kind]
    if id then step = { id = id, cd = 0, found = true } end
  end
  if step then plan.primary = { key = kind, steps = { step } }
  else plan.fallback = fallbackStep(plan.slot, entries) end
  return plan
end

-- What a macro does now: { primary, secondary, tertiary } (buckets, or nil), fallback (a step, with nothing usable),
-- soonest (the seconds till the next of its cooldowns ends, or nil).
function AP.plan(slotKey)
  local slot = SLOT_BY_KEY[slotKey]
  local entries = AP.entries(slotKey)
  local plan = { slot = slot }
  if slot.bagKind then return bagPlan(plan, entries) end
  local buckets = bucketsOf(entries)
  for _, b in ipairs(buckets) do
    for _, s in ipairs(b.steps) do
      if s.cd > 0 then plan.soonest = min(plan.soonest or s.cd, s.cd) end
    end
  end
  plan.primary = take(buckets, true)
  plan.secondary = take(buckets)
  plan.tertiary = take(buckets)
  if not plan.primary then plan.fallback = fallbackStep(slot, entries) end
  return plan
end

local function nameOf(step) return step.spell or ("item:" .. step.id) end

-- "/use [cond][cond] item:8008"; conds = { "mod:shift", "btn:2" }, any one of which will do.
local function useLine(step, conds)
  local groups = {}
  for i, c in ipairs(conds) do groups[i] = "[" .. c .. (step.self and ",@player" or "") .. "]" end
  if #groups == 0 and step.self then groups[1] = "[@player]" end
  return (step.spell and "/cast " or "/use ") .. concat(groups) .. (#groups > 0 and " " or "") .. nameOf(step)
end

-- The macro for a plan with its first n1 plain steps, n2 backup ones and n3 of the third bucket's. Each plain line
-- says which keys it isn't for; short: one /stopmacro after the backup's lines does that for them all, when a long
-- chain wouldn't fit. The third bucket's lines go first, with a /stopmacro of their own (Alt+Shift would reach two).
local function bodyWith(plan, n1, n2, n3, short)
  local p, s, t = plan.primary, plan.secondary, plan.tertiary
  local mod = AP.modifier(plan.slot.key)
  local alt = thirdModifier(mod)
  local tip = nameOf(p.steps[1])
  if s and mod ~= "none" then tip = "[mod:" .. mod .. "] " .. nameOf(s.steps[1]) .. "; " .. tip end
  if t then tip = "[mod:" .. alt .. "] " .. nameOf(t.steps[1]) .. "; " .. tip end
  local out = { "#showtooltip " .. tip }
  local function lines(bucket, n, conds)
    for i = 1, bucket and n or 0 do out[#out + 1] = useLine(bucket.steps[i], conds) end
  end
  if t then
    lines(t, n3, { "mod:" .. alt })
    out[#out + 1] = "/stopmacro [mod:" .. alt .. "]"
  end
  local backup = mod == "none" and { "btn:2" } or { "mod:" .. mod, "btn:2" }
  if plan.slot.targeted then
    lines(p, n1, AP.selfOnly() and { "@player" } or { "@target,help,nodead", "@player" })
  elseif short then
    lines(s, n2, backup)
    if s then out[#out + 1] = mod == "none" and "/stopmacro [btn:2]" or ("/stopmacro [mod:" .. mod .. "][btn:2]") end
    lines(p, n1, {})
  elseif mod == "none" then
    lines(p, n1, s and { "nobtn:2" } or {})
    lines(s, n2, backup)
  else
    lines(p, n1, { "nomod:" .. mod .. ",nobtn:2" })
    lines(s, n2, backup)
  end
  return concat(out, "\n")
end

-- The macro's text, at most 255 bytes: the whole plain chain, then as much of the others' as fits.
function AP.body(slotKey, plan)
  plan = plan or AP.plan(slotKey)
  if plan.fallback then return "#showtooltip " .. nameOf(plan.fallback) .. "\n/stopmacro" end
  if plan.slot.bagKind then
    local step = plan.primary.steps[1]
    return "#showtooltip " .. nameOf(step) .. "\n" .. useLine(step, {})
  end
  local function most(b) return b and (b.chain and #b.steps or 1) or 0 end
  local n1, n2, n3 = most(plan.primary), min(1, most(plan.secondary)), min(1, most(plan.tertiary))
  local function fits(a, b, c, short) return #bodyWith(plan, a, b, c, short) <= AP.LIMIT end
  local short = plan.secondary and not fits(n1, n2, n3) or false
  while n1 > 1 and not fits(n1, n2, n3, short) do n1 = n1 - 1 end
  while n2 < most(plan.secondary) and fits(n1, n2 + 1, n3, short) do n2 = n2 + 1 end
  while n3 < most(plan.tertiary) and fits(n1, n2, n3 + 1, short) do n3 = n3 + 1 end
  return bodyWith(plan, n1, n2, n3, short)
end

-- ------------------------------------------------------------ keeping it right --

-- Brings an existing macro up to date; only a change is written. The game gives a question mark's icon back as the
-- picture it's showing, a number: that says nothing, so it's set once a session and then left.
local function update(slot, idx, body)
  local _, icon, cur = try(GetMacroInfo, idx)
  if hidden(cur) then return end
  local iconOk = AP.iconSet[slot.key]
  if not hidden(icon) and type(icon) == "string" then iconOk = icon:upper():find(AP.ICON, 1, true) ~= nil
  elseif icon == 134400 then iconOk = true end
  if iconOk and str(cur):gsub("%s+$", "") == body then return end
  if pcall(EditMacro, idx, slot.macro, AP.ICON, body) then AP.iconSet[slot.key] = true end
end

-- One timer, for the moment the next cooldown ends. One already set for that moment or sooner does (it looks again).
local function wakeIn(sec)
  if not sec then return end
  local now = safeNum(try(GetTime), 0)
  local delay = max(sec, 0.05) + 0.15
  local at = now + delay
  if AP.wakeAt and AP.wakeAt > now and AP.wakeAt <= at + 0.05 then return end
  AP.timerGen = AP.timerGen + 1
  local gen = AP.timerGen
  AP.wakeAt = at
  ns.after(delay, function()
    if gen ~= AP.timerGen then return end
    AP.wakeAt = nil
    AP.refresh()
    AP.drawSoon()
  end)
end

-- Every macro of ours that exists, brought up to date: out of combat, else once it's over.
function AP.refresh()
  if inCombat() then
    AP.dirty = true
    return
  end
  AP.dirty = false
  local soonest
  for _, slot in ipairs(SLOTS) do
    local idx = macroIndex(slot)
    if idx then
      local plan = AP.plan(slot.key)
      update(slot, idx, AP.body(slot.key, plan))
      if plan.soonest then soonest = min(soonest or plan.soonest, plan.soonest) end
    end
  end
  wakeIn(soonest)
end

-- ------------------------------------------------------------------ settings --

function AP.draw() end -- the panel's, below

local function changed()
  AP.found, AP.message = nil, nil
  AP.refresh()
  AP.draw()
end

function AP.setEnabled(slotKey, key, on)
  for _, d in ipairs(ordered(slotKey)) do
    if d.key == key then
      local enabled = tableIn(cfgOf(slotKey, true), "enabled", true)
      on = on and true or false
      if on == not d.off then enabled[key] = nil else enabled[key] = on end
      changed()
      return true
    end
  end
  return false
end

-- Moves an entry one place up (-1) or down (1) among those the panel lists, past any hidden between.
function AP.moveEntry(slotKey, key, dir)
  local list, at = AP.visibleEntries(slotKey), nil
  for i, e in ipairs(list) do if e.key == key then at = i end end
  local other = at and list[at + dir]
  if not other then return false end
  local keys = {}
  for _, d in ipairs(ordered(slotKey)) do if d.key ~= key then keys[#keys + 1] = d.key end end
  for i, k in ipairs(keys) do
    if k == other.key then
      insert(keys, dir < 0 and i or i + 1, key)
      break
    end
  end
  cfgOf(slotKey, true).order = keys
  changed()
  return true
end

-- ---- items of the player's own

-- What an item most likely shares a cooldown with. Unsure: nothing, which can't waste it.
local function guessBucket(slotKey, it)
  if slotKey == "bandage" then return "bandage" end
  if slotKey == "food" then return "food" end
  if slotKey == "drink" then return "drink" end
  local name = str(it.name):lower()
  if name:find("potion", 1, true) or name:find("draught", 1, true) then return "potion" end
  if name:find("healthstone", 1, true) then return "conjured" end
  return "other"
end

-- The usable things in the bags a macro's list hasn't got: { { name, itemId, icon, useSpell, count } }, consumables first.
function AP.bagChoices(slotKey)
  local out = {}
  for _, it in ipairs(A.bagUseItems()) do
    if not AP.defFor(slotKey, it.itemId) then
      local _, _, _, _, _, classID = try((type(C_Item) == "table" and C_Item.GetItemInfoInstant) or GetItemInfoInstant, it.itemId)
      it.consumable = safeNum(classID, -1) == 0
      it.count = AP.itemCount(it.itemId)
      out[#out + 1] = it
    end
  end
  table.sort(out, function(a, b)
    if a.consumable ~= b.consumable then return a.consumable end
    return a.name < b.name
  end)
  return out
end

-- Adds an item to a macro's list; bucket nil: the likely one. One the list has already is ticked. Returns whether
-- anything changed, and the line that says what.
function AP.addCustom(slotKey, id, bucket)
  local have = AP.defFor(slotKey, id)
  if have then
    if have.custom then return false, have.name .. " is on the list already." end
    AP.setEnabled(slotKey, have.key, true)
    return true, have.name .. " is on the list: ticked."
  end
  local name = x.itemInfo(id)
  name = str(name)
  if name == "" then name = "Item " .. id end
  local ok = false
  for _, b in ipairs(AP.bucketChoices(slotKey)) do ok = ok or b == bucket end
  if not ok then bucket = guessBucket(slotKey, { itemId = id, name = name, useSpell = try((type(C_Item) == "table" and C_Item.GetItemSpell) or GetItemSpell, id) }) end
  insert(tableIn(cfgOf(slotKey, true), "custom", true), { id = id, name = name, bucket = bucket })
  changed()
  return true, name .. " added."
end

-- Takes one of the player's own items off a macro's list for good.
function AP.removeCustom(slotKey, key)
  for _, d in ipairs(customDefs(slotKey)) do
    if d.key == key then
      local cfg = cfgOf(slotKey, true)
      local list = tableIn(cfg, "custom", true)
      for i = #list, 1, -1 do if type(list[i]) == "table" and list[i].id == d.ids[1] then remove(list, i) end end
      if type(cfg.enabled) == "table" then cfg.enabled[key] = nil end
      if type(cfg.order) == "table" then
        for i = #cfg.order, 1, -1 do if cfg.order[i] == key then remove(cfg.order, i) end end
      end
      changed()
      return true
    end
  end
  return false
end

function AP.setCustomBucket(slotKey, key, bucket)
  for _, d in ipairs(customDefs(slotKey)) do
    if d.key == key then
      d.custom.bucket = bucket
      changed()
      return true
    end
  end
  return false
end

-- The item on the cursor, put back where it was: its id, or nil with none there.
function AP.takeCursor()
  local kind, id = try(GetCursorInfo)
  if hidden(kind) or kind ~= "item" then return nil end
  id = safeNum(id, nil)
  if id then try(ClearCursor) end
  return id
end

-- The item on the cursor onto a macro's list. Returns whether it was added, and the line that says so.
function AP.dropCursor(slotKey, bucket)
  local id = AP.takeCursor()
  if not id then return false end
  return AP.addCustom(slotKey, id, bucket)
end

-- Where a new macro goes: "char" (this character's) or "acct".
function AP.scope() return AP.db().scope == "acct" and "acct" or "char" end
function AP.setScope(scope) AP.db().scope = scope == "acct" and "acct" or nil end

function AP.setModifier(slotKey, mod)
  cfgOf(slotKey, true).mod = (mod == "shift" and AP.boundMod(slotKey) ~= "shift") and nil or mod
  changed()
end

function AP.setSelfOnly(on)
  cfgOf("bandage", true).selfOnly = on and true or false
  changed()
end

function AP.setAutoDetect(on, slotKey)
  cfgOf(slotKey or AP.tab, true).autoDetectBag = on and true or false
  changed()
end

function AP.resetSlot(slotKey)
  AP.db().slots[slotKey] = nil
  changed()
end

-- Makes a macro (or brings it up to date) and picks it up, to drop on an action bar. Returns true, or false and why.
function AP.putOnBar(slotKey)
  local slot = SLOT_BY_KEY[slotKey]
  local function no(why)
    print_(why)
    return false, why
  end
  if inCombat() then return no("macros can't change in combat: put " .. slot.macro .. " on your bar after the fight.") end
  if type(CreateMacro) ~= "function" or type(PickupMacro) ~= "function" then return no("this game won't let addons make macros.") end
  local plan = AP.plan(slotKey)
  local body, idx = AP.body(slotKey, plan), macroIndex(slot)
  if idx then
    update(slot, idx, body)
  else
    local acct = AP.scope() == "acct"
    local ok, got = pcall(CreateMacro, slot.macro, AP.ICON, body, not acct)
    idx = macroIndex(slot) or (ok and safeNum(got, nil))
    if not idx then
      return no(acct and "your account macros are full: delete one, or switch to Char."
        or "your character macros are full: delete one, or switch to Acct.")
    end
    AP.iconSet[slot.key] = true
  end
  wakeIn(plan.soonest)
  try(PickupMacro, idx)
  return true
end

-- -------------------------------------------------------------------- panel --
-- /ff pots: a tab for each macro, what each of its keys does now, its things in order, and the macro itself.

local ui = ns.ff.ui
local W, PAD, ROW_H, ROWS, PICK_ROWS, PICK_W = 448, 10, 26, 8, 10, 256
local INNER = W - 2 * PAD
local RIM_ON, RIM_OFF = { 0.72, 0.56, 0.28, 0.92 }, { 0.38, 0.36, 0.34, 0.85 }
local HOVER_FILL = { 0.66, 0.48, 0.15, 0.24, to = { 0.30, 0.22, 0.07, 0.06 }, across = true }
local GOLD, WHITE, READY, DIM = { 1, 0.82, 0 }, { 1, 1, 1 }, { 0.56, 0.92, 0.60 }, { 0.64, 0.61, 0.56 }
local MACRO_LINES = 5 -- of the macro that its box shows

AP.tab, AP.offset, AP.pickOffset = "heal", 0, 0
AP.tabs, AP.cells, AP.rows, AP.pickRows, AP.shown, AP.picks = {}, {}, {}, {}, {}, {}

local function cap(s) return (s:gsub("^%l", string.upper)) end
local function modLabel(mod) return mod == "none" and "R-Click" or cap(mod) end

local function clockText(sec)
  local s = floor(sec + 0.99)
  return "CD " .. floor(s / 60) .. ":" .. string.format("%02d", s % 60)
end

local function iconOf(def, entry)
  if def.spell then return A.bookSpellTexture(def.spell) end
  if type(entry) == "table" and type(entry.steps) == "table" and entry.steps[1] and entry.steps[1].id then
    local carried = x.itemIcon(entry.steps[1].id)
    if carried ~= nil and not hidden(carried) then return carried end
  end
  for _, id in ipairs(def.ids or NONE) do
    local tex = x.itemIcon(id)
    if tex ~= nil and not hidden(tex) then return tex end
  end
  return x.QUESTION_ICON
end

local function text(parent, font, look)
  local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
  fs:SetJustifyH("LEFT")
  try(fs.SetWordWrap, fs, false)
  if look then ui.textIn(fs, look) end
  return fs
end

local function rimmedIcon(parent, size, kind)
  local f = newFrame(kind or "Frame", nil, parent)
  f:SetSize(size + 2, size + 2)
  f.rim = f:CreateTexture(nil, "BORDER")
  f.rim:SetAllPoints(f)
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetSize(size, size)
  f.icon:SetPoint("CENTER", f, "CENTER", 0, 0)
  try(f.icon.SetTexCoord, f.icon, 0.08, 0.92, 0.08, 0.92)
  return f
end

local function setIcon(f, tex, lit)
  if f.icon:SetTexture(tex) == false then f.icon:SetTexture(x.QUESTION_ICON) end
  try(f.icon.SetDesaturated, f.icon, not lit)
  local rim = lit and RIM_ON or RIM_OFF
  f.rim:SetColorTexture(rim[1], rim[2], rim[3], rim[4])
end

local function setLabel(b, label) if b.text then b.text:SetText(label) else b:SetText(label) end end
local function show(f, on) if on then f:Show() else f:Hide() end end

-- What a thing shares a cooldown with, in a word.
local BUCKET_WORDS = { potion = "Potion", bandage = "Bandage", food = "Food", drink = "Drink", tea = "Tea",
  cleanse = "Elixir", antivenom = "Anti-Venom" }
local SHARE_WORDS = { potion = "Potions", conjured = "Gems, stones", other = "Nothing", food = "Food", drink = "Drink" }
local function bucketWord(def)
  if def.spell then return def.racial and "Racial" or "Spell" end
  if def.bucket == "conjured" then return SLOT_BY_KEY[AP.tab].conjured or "Gem/Stone" end
  return BUCKET_WORDS[def.bucket] or "Own CD"
end

local function rowTag(e)
  if e.available and e.cd > 0 then return clockText(e.cd), DIM end
  if e.count > 0 and not e.available then return e.why, DIM end
  local word = bucketWord(e.def)
  if e.def.bg then word = "BG " .. word:lower() end
  if e.count > 0 then return word .. " x" .. e.count, READY end
  return word, e.spell and READY or DIM
end

-- ---- what the panel does

-- The panel's line, till the next change.
local function say(msg)
  AP.message = msg
  if AP.statusText then AP.statusText:SetText(msg) end
end

local function statusLine()
  local slot = SLOT_BY_KEY[AP.tab]
  if AP.message then return AP.message end
  if AP.dirty and AP.hasMacro(AP.tab) then return "The macro changes when the fight ends." end
  if AP.hasMacro(AP.tab) and not (slot.targeted or slot.bagKind) then
    local curMod, bMod = AP.modifier(AP.tab), AP.boundMod(AP.tab)
    if bMod and bMod == curMod then
      return "Bound to " .. (AP.boundKey(AP.tab) or cap(bMod)) .. ": switch Backup to R-Click."
    end
  end
  if AP.hasMacro(AP.tab) then return slot.macro .. " keeps itself up to date." end
  return "Put on Bar makes " .. slot.macro .. "."
end

function AP.scroll(offset)
  offset = max(0, min(#AP.shown - ROWS, floor(num(offset, 0) + 0.5)))
  if offset ~= AP.offset then
    AP.offset = offset
    AP.draw()
  end
end

-- Scrolls the list just far enough to show an entry: one added or moved never lands out of sight.
local function reveal(key)
  for i, e in ipairs(AP.shown) do
    if e.key == key then return AP.scroll(max(i - ROWS, min(AP.offset, i - 1))) end
  end
end
local function moveRow(key, dir)
  if AP.moveEntry(AP.tab, key, dir) then reveal(key) end
end
local function addItem(id, bucket)
  local _, line = AP.addCustom(AP.tab, id, bucket)
  local def = AP.defFor(AP.tab, id)
  if def then reveal(def.key) end
  say(line)
end

-- Something let go over the list or Add from Bags: an item on the cursor joins the tab. True when there was one.
local function dropHere()
  local id = AP.takeCursor()
  if id then addItem(id) end
  return id ~= nil
end

function AP.selectTab(key)
  AP.tab, AP.offset, AP.pickOffset, AP.pickBucket, AP.message = key, 0, 0, nil, nil
  AP.draw()
end

local function nextOf(list, cur)
  for i, v in ipairs(list) do if v == cur then return list[i + 1] end end
  return list[1]
end

-- ---- its parts

local function rowTip(w)
  local e = w.entry
  if not e then return nil end
  local out = { e.enabled and "Ticked: the macro uses it." or "Not ticked: the macro leaves it alone." }
  if e.why then out[#out + 1] = e.why == "BG only" and "Only in the battleground it's for." or e.why .. " to use it." end
  if e.def.custom then
    out[#out + 1] = "Shares a cooldown with: " .. (SHARE_WORDS[e.def.share] or "Bandages") .. "."
    if #AP.bucketChoices(AP.tab) > 1 then out[#out + 1] = "Right-click to change that." end
  end
  return concat(out, "\n")
end

local function makeRow(i)
  local w = newFrame("Button", nil, AP.list)
  w:SetHeight(ROW_H)
  w:SetPoint("TOPLEFT", AP.list, "TOPLEFT", 2, -4 - (i - 1) * ROW_H)
  ui.lookRow(w)
  try(w.RegisterForClicks, w, "LeftButtonUp", "RightButtonUp")
  try(w.EnableMouseWheel, w, true)
  w:SetScript("OnMouseWheel", function(_, delta) AP.scroll(AP.offset - delta) end)
  local function toggle()
    if w.entry then AP.setEnabled(AP.tab, w.entry.key, not w.entry.enabled) end
  end
  w.check = ui.check(w, 0, 0, "", toggle)
  w.check:SetSize(18, 18)
  w.check:ClearAllPoints()
  w.check:SetPoint("LEFT", w, "LEFT", 6, 0)
  try(w.check.SetHitRectInsets, w.check, 0, 0, 0, 0)
  w.iconFrame = rimmedIcon(w, 18)
  w.iconFrame:SetPoint("LEFT", w.check, "RIGHT", 6, 0)
  local function small(label, title, onClick)
    local b = ui.button(w, 0, 0, 20, label, onClick, title)
    b:SetHeight(20)
    b:ClearAllPoints()
    return b
  end
  w.downBtn = small("v", "Move down", function() moveRow(w.entry.key, 1) end)
  w.downBtn:SetPoint("RIGHT", w, "RIGHT", -4, 0)
  w.upBtn = small("^", "Move up", function() moveRow(w.entry.key, -1) end)
  w.upBtn:SetPoint("RIGHT", w.downBtn, "LEFT", -3, 0)
  w.delBtn = small("x", "Take it off the list", function()
    local name = w.entry.name
    AP.removeCustom(AP.tab, w.entry.key)
    say(name .. " removed.")
  end)
  w.delBtn:SetPoint("RIGHT", w.upBtn, "LEFT", -3, 0)
  w.tag = text(w)
  w.tag:SetJustifyH("RIGHT")
  w.tag:SetWidth(92)
  w.label = text(w)
  w.label:SetPoint("LEFT", w.iconFrame, "RIGHT", 6, 0)
  w:SetScript("OnClick", function(_, button)
    if dropHere() then return end
    local e = w.entry
    if button == "RightButton" then
      local choices = AP.bucketChoices(AP.tab)
      if e and e.def.custom and #choices > 1 then
        local bucket = nextOf(choices, e.def.share) or choices[1]
        AP.setCustomBucket(AP.tab, e.key, bucket)
        say("Shares a cooldown with: " .. SHARE_WORDS[bucket] .. ".")
      end
    else
      toggle()
    end
  end)
  w:SetScript("OnReceiveDrag", dropHere)
  ui.tip(w, function() return w.entry and w.entry.name end, function() return rowTip(w) end)
  AP.rows[i] = w
  return w
end

local function makeCell(i)
  local c = newFrame("Frame", nil, AP.card)
  c:SetHeight(44)
  c.iconFrame = rimmedIcon(c, 30, "Button")
  c.iconFrame:SetPoint("LEFT", c, "LEFT", 0, 0)
  c.iconFrame:EnableMouse(true)
  try(c.iconFrame.RegisterForDrag, c.iconFrame, "LeftButton")
  local hl = c.iconFrame:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(c.iconFrame.icon)
  hl:SetColorTexture(1, 0.92, 0.55, 0.28)
  c.iconFrame:SetScript("OnDragStart", function()
    local ok, why = AP.putOnBar(AP.tab)
    AP.draw()
    say(ok and SLOT_BY_KEY[AP.tab].macro .. " is on your cursor: drop it on a bar." or cap(why))
  end)
  ui.tip(c.iconFrame, function() return SLOT_BY_KEY[AP.tab].macro end,
    "Drag onto an action bar to place this macro (or click Put on Bar).")
  for j, part in ipairs({ "keys", "name", "state" }) do
    c[part] = text(c, "GameFontHighlightSmall", j == 1 and GOLD or nil)
    c[part]:SetPoint("TOPLEFT", c, "TOPLEFT", 38, -2 - (j - 1) * 14)
  end
  AP.cells[i] = c
end

-- A list's scroll bar at its right edge, its scrolling left to onScroll.
local function sideBar(host, top, onScroll)
  local sl = ui.scrollBar(host, function(o) if not AP.drawing then onScroll(o) end end)
  sl:SetPoint("TOPRIGHT", host, "TOPRIGHT", -3, top)
  sl:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -3, 4)
  sl:Hide()
  return sl
end
local function setBar(sl, offset, most)
  sl:SetMinMaxValues(0, max(0, most))
  sl:SetValue(offset)
  show(sl, most > 0)
end

local function makePicker()
  local p = newFrame("Frame", "FantasyForceAutoPotsBagPicker", UIParent)
  p:Hide()
  p:SetFrameStrata("DIALOG")
  p:SetSize(PICK_W, 100)
  p:EnableMouse(true)
  try(p.SetClampedToScreen, p, true)
  try(p.EnableMouseWheel, p, true)
  ui.panel(p, ui.LOOK.detail, 0)
  ui.addDropShadow(p, { pad = 18, oy = -4, alpha = 0.6 })
  AP.picker = p
  local title = text(p, "GameFontNormalSmall")
  title:SetPoint("TOPLEFT", p, "TOPLEFT", 10, -9)
  title:SetText("Add from Bags")
  local close = newFrame("Button", nil, p, "UIPanelCloseButton")
  if close then
    close:SetSize(20, 20)
    close:ClearAllPoints()
    close:SetPoint("TOPRIGHT", p, "TOPRIGHT", -5, -5)
    close:SetScript("OnClick", function() p:Hide() end)
  end
  AP.bucketBtn = ui.button(p, 8, -28, PICK_W - 16, "", function()
    AP.pickBucket = nextOf(AP.bucketChoices(AP.tab), AP.pickBucket)
    AP.drawPicker()
  end)
  ui.tip(AP.bucketBtn, "Shared cooldown", "What the item you pick shares its cooldown with. The macro only ever "
    .. "chains things that share one, so a press never uses two. Auto goes by its name.")
  AP.pickSlider = sideBar(p, -54, function(o)
    AP.pickOffset = o
    AP.drawPicker()
  end)
  p:SetScript("OnMouseWheel", function(_, delta)
    AP.pickOffset = AP.pickOffset - delta
    AP.drawPicker()
  end)
  AP.pickNote = text(p, nil, ui.LOOK.quiet)
  AP.pickNote:SetText("Nothing else usable in your bags.")
  for i = 1, PICK_ROWS do
    local r = newFrame("Button", nil, p)
    r:SetHeight(22)
    local hover = r:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    ui.paint(hover, HOVER_FILL)
    r.iconFrame = rimmedIcon(r, 16)
    r.iconFrame:SetPoint("LEFT", r, "LEFT", 4, 0)
    r.count = text(r, nil, READY)
    r.count:SetJustifyH("RIGHT")
    r.count:SetWidth(36)
    r.count:SetPoint("RIGHT", r, "RIGHT", -6, 0)
    r.label = text(r)
    r.label:SetPoint("LEFT", r.iconFrame, "RIGHT", 6, 0)
    r.label:SetPoint("RIGHT", r.count, "LEFT", -4, 0)
    r:SetScript("OnClick", function() addItem(r.item.itemId, AP.pickBucket) end)
    ui.tip(r, function() return r.item and r.item.name end, function() return "On use: " .. str(r.item.useSpell) end)
    r:Hide()
    AP.pickRows[i] = r
  end
  ui.closeOnEscape(p, true)
end

function AP.drawPicker()
  local p = AP.picker
  if not (p and p:IsShown()) then return end
  local pickable = #AP.bucketChoices(AP.tab) > 1
  show(AP.bucketBtn, pickable)
  setLabel(AP.bucketBtn, "Shares cooldown: " .. (SHARE_WORDS[AP.pickBucket] or "Auto"))
  AP.picks = AP.bagChoices(AP.tab)
  local rows, top = min(#AP.picks, PICK_ROWS), pickable and 54 or 30
  local most = #AP.picks - rows
  AP.pickOffset = max(0, min(floor(num(AP.pickOffset, 0) + 0.5), most))
  p:SetHeight(top + max(1, rows) * 22 + 8)
  AP.drawing = true
  setBar(AP.pickSlider, AP.pickOffset, most)
  AP.drawing = false
  AP.pickNote:ClearAllPoints()
  AP.pickNote:SetPoint("TOPLEFT", p, "TOPLEFT", 10, -top - 4)
  show(AP.pickNote, rows == 0)
  for i, r in ipairs(AP.pickRows) do
    local it = i <= rows and AP.picks[AP.pickOffset + i] or nil
    r.item = it
    if it then
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", p, "TOPLEFT", 4, -top - (i - 1) * 22)
      r:SetWidth(PICK_W - 8 - (most > 0 and 16 or 0))
      setIcon(r.iconFrame, it.icon or x.QUESTION_ICON, true)
      r.label:SetText(it.name)
      r.count:SetText(it.count > 0 and "x" .. it.count or "")
    end
    show(r, it ~= nil)
  end
end

-- The bag list beside the panel: right where it fits, else left.
function AP.togglePicker()
  if not AP.picker then makePicker() end
  local p, win = AP.picker, AP.frame
  if p:IsShown() then return p:Hide() end
  local scale = num(try(win.GetEffectiveScale, win), 1) / num(try(UIParent.GetEffectiveScale, UIParent), 1)
  local room = num(try(UIParent.GetWidth, UIParent), 1024) - num(try(win.GetRight, win), 0) * scale
  p:ClearAllPoints()
  if room >= (PICK_W + 4) * scale then p:SetPoint("TOPLEFT", win, "TOPRIGHT", 4, -60)
  else p:SetPoint("TOPRIGHT", win, "TOPLEFT", -4, -60) end
  AP.pickOffset, AP.pickBucket = 0, nil
  p:Show()
  AP.drawPicker()
end

local function makePanel()
  local win = ui.makeChrome("AutoPots", "Auto-Potions", W, 516)
  AP.frame = win or false
  if not win then return end
  ui.addDropShadow(win, { pad = 22, oy = -4, alpha = 0.62 })
  win:HookScript("OnShow", function() ns.ff.panel.sound("IG_MAINMENU_OPEN", 850) end)
  win:HookScript("OnHide", function()
    if AP.picker then AP.picker:Hide() end
    ns.ff.panel.sound("IG_MAINMENU_CLOSE", 851)
  end)
  ui.closeOnEscape(win, true)
  local pg = rp.page(win)

  local tabW = floor((INNER - 4 * (#SLOTS - 1)) / #SLOTS)
  for i, slot in ipairs(SLOTS) do
    local b = ui.stockButton(pg, 22)
    b:SetSize(tabW, 22)
    b:SetPoint("TOPLEFT", pg, "TOPLEFT", PAD + (i - 1) * (tabW + 4), -32)
    setLabel(b, slot.label)
    b:SetScript("OnClick", function() AP.selectTab(slot.key) end)
    -- the picked tab is joined to the card below it by a gold bar: the lit button alone is easy to miss
    b.mark = b:CreateTexture(nil, "OVERLAY")
    b.mark:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 2, -1)
    b.mark:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, -5)
    ui.paint(b.mark, ui.LOOK.pickBar)
    AP.tabs[slot.key] = b
  end

  -- what each key does now, and the macro's own controls
  AP.card = newFrame("Frame", nil, pg)
  AP.card:SetPoint("TOPLEFT", pg, "TOPLEFT", PAD, -60)
  AP.card:SetSize(INNER, 88)
  ui.panel(AP.card, ui.LOOK.detail, 0)
  for i = 1, 3 do makeCell(i) end
  AP.putBtn = ui.button(AP.card, 6, -58, 100, "Put on Bar", function()
    local ok, why = AP.putOnBar(AP.tab)
    AP.draw()
    say(ok and SLOT_BY_KEY[AP.tab].macro .. " is on your cursor: drop it on a bar." or cap(why))
  end, "Makes the macro, or finds the one made before, and picks it up to drop on an action bar.")
  AP.scopeBtn = ui.button(AP.card, 112, -58, 96, "", function()
    AP.setScope(AP.scope() == "char" and "acct" or "char")
    AP.draw()
  end)
  ui.tip(AP.scopeBtn, "Where a new macro goes", "This character's macros (18), or the account's (120) when those are full.")
  AP.modBtn = ui.button(AP.card, 214, -58, 124, "", function()
    AP.setModifier(AP.tab, nextOf(MODIFIERS, AP.modifier(AP.tab)) or MODIFIERS[1])
  end)
  ui.tip(AP.modBtn, "Backup key", "Hold it, or right-click, for the next best thing on another cooldown. Pick R-Click if this macro is bound to Shift/Alt/Ctrl+key.")
  AP.selfCheck = ui.check(AP.card, 214, -57, "Self only", function(on) AP.setSelfOnly(on) end,
    "Always bandage yourself. Off: a friend you're targeting first.")
  AP.autoCheck = ui.check(AP.card, 214, -57, "Find in bags", function(on) AP.setAutoDetect(on, AP.tab) end,
    "With nothing on the list carried, uses the best plain match in your bags. Never food that buffs.")

  AP.showAllCheck = ui.check(pg, PAD - 2, -152, "Show all", function(on)
    AP.db().showAll = on or nil
    AP.offset = 0
    AP.draw()
  end, "Lists what you aren't carrying too, to set up ahead.")
  AP.addBtn = ui.button(pg, W - PAD - 130, -153, 130, "+ Add from Bags", function()
    if not dropHere() then AP.togglePicker() end
  end)
  ui.tip(AP.addBtn, "Add from Bags", "Any usable item in your bags. You can also drop one here.")
  AP.addBtn:SetScript("OnReceiveDrag", dropHere)

  AP.list = newFrame("Frame", nil, pg)
  AP.list:SetPoint("TOPLEFT", pg, "TOPLEFT", PAD, -180)
  AP.list:SetSize(INNER, ROWS * ROW_H + 8)
  ui.panel(AP.list, ui.LOOK.list, 0)
  AP.list:EnableMouse(true)
  try(AP.list.EnableMouseWheel, AP.list, true)
  AP.list:SetScript("OnMouseWheel", function(_, delta) AP.scroll(AP.offset - delta) end)
  AP.list:SetScript("OnReceiveDrag", dropHere)
  AP.list:SetScript("OnMouseUp", dropHere)
  AP.slider = sideBar(AP.list, -4, AP.scroll)
  for i = 1, ROWS do makeRow(i) end

  AP.macroBox = newFrame("Frame", nil, pg)
  AP.macroBox:SetPoint("TOPLEFT", pg, "TOPLEFT", PAD, -402)
  AP.macroBox:SetSize(INNER, 76)
  ui.panel(AP.macroBox, ui.LOOK.list, 0)
  AP.macroBox:EnableMouse(true)
  AP.macroText = text(AP.macroBox, nil, ui.LOOK.footer)
  AP.macroText:SetPoint("TOPLEFT", AP.macroBox, "TOPLEFT", 8, -5)
  AP.macroText:SetWidth(INNER - 16)
  ui.tip(AP.macroBox, function() return SLOT_BY_KEY[AP.tab].macro end, function() return AP.fullBody end)

  AP.resetBtn = ui.button(pg, W - PAD - 90, -484, 90, "Reset tab", function()
    AP.offset = 0
    AP.resetSlot(AP.tab)
    say(SLOT_BY_KEY[AP.tab].label .. " is back to its defaults.")
  end, "This tab's defaults again: its order, its ticks and its keys. Items you added go.")
  AP.counter = text(pg, nil, ui.LOOK.footer)
  AP.counter:SetJustifyH("RIGHT")
  AP.counter:SetWidth(60)
  AP.counter:SetPoint("RIGHT", AP.resetBtn, "LEFT", -8, 0)
  AP.statusText = text(pg, nil, ui.LOOK.footer)
  AP.statusText:SetPoint("LEFT", pg, "TOPLEFT", PAD + 2, -495)
  AP.statusText:SetPoint("RIGHT", AP.counter, "LEFT", -6, 0)
end

-- ---- drawing it

-- What each key does now, for the preview: { { keys, step, words when there's none } }.
local function keysOf(plan)
  local slot = plan.slot
  if plan.fallback then return { { "Press", plan.fallback, empty = true } } end
  local out = { { "Press", plan.primary.steps[1] } }
  if slot.targeted or slot.bagKind then return out end
  local mod = AP.modifier(slot.key)
  out[2] = { mod == "none" and "R-Click" or (cap(mod) .. " / R-Click"), plan.secondary and plan.secondary.steps[1] }
  if plan.tertiary then out[3] = { cap(thirdModifier(mod)), plan.tertiary.steps[1] } end
  return out
end

-- The i-th of n previews, sharing the card's width.
local function drawCell(c, key, i, n)
  show(c, key ~= nil)
  if not key then return end
  local wide = floor((INNER - 6 * (n + 1)) / n)
  c:SetWidth(wide)
  c:SetPoint("TOPLEFT", AP.card, "TOPLEFT", 6 + (i - 1) * (wide + 6), -6)
  for _, part in ipairs({ c.keys, c.name, c.state }) do part:SetWidth(wide - 38) end
  local step = key[2]
  c.keys:SetText(key[1])
  if not step then
    setIcon(c.iconFrame, x.QUESTION_ICON, false)
    c.name:SetText("Nothing")
    ui.textIn(c.name, DIM)
    c.state:SetText("")
    return
  end
  local def = step.id and AP.defFor(AP.tab, step.id) or { spell = step.spell, name = step.spell, ids = { step.id } }
  setIcon(c.iconFrame, step.spell and iconOf(def) or iconOf({ ids = { step.id } }), not key.empty)
  c.name:SetText(def.name or x.itemName(step.id) or (AP.tab == "drink" and "Drink" or "Food"))
  ui.textIn(c.name, key.empty and DIM or WHITE)
  local count = step.id and "x" .. AP.itemCount(step.id) or "Ready"
  local waiting = (step.cd or 0) > 0
  c.state:SetText(key.empty and "None carried" or waiting and clockText(step.cd) or count)
  ui.textIn(c.state, (key.empty or waiting) and DIM or READY)
end

local function drawRow(w, e, at, wide)
  w.entry = e
  show(w, e ~= nil)
  if not e then return end
  w:SetWidth(wide)
  ui.markRow(w, at % 2 == 0, false)
  w.check:SetChecked(e.enabled)
  local lit = e.enabled and e.available
  setIcon(w.iconFrame, iconOf(e.def, e), lit)
  w.label:SetText(e.name)
  ui.textIn(w.label, lit and WHITE or DIM)
  local tag, color = rowTag(e)
  w.tag:SetText(tag)
  ui.textIn(w.tag, e.enabled and color or DIM)
  show(w.delBtn, e.def.custom ~= nil)
  w.tag:ClearAllPoints()
  w.tag:SetPoint("RIGHT", e.def.custom and w.delBtn or w.upBtn, "LEFT", -6, 0)
  w.label:SetWidth(wide - 50 - 92 - 12 - (e.def.custom and 73 or 50))
  if at > 1 then w.upBtn:Enable() else w.upBtn:Disable() end
  if at < #AP.shown then w.downBtn:Enable() else w.downBtn:Disable() end
end

local function drawMacro(body)
  local lines = {}
  for line in (body .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
  AP.fullBody = body
  if #lines > MACRO_LINES then
    local more = #lines - MACRO_LINES + 1
    for i = #lines, MACRO_LINES, -1 do lines[i] = nil end
    lines[MACRO_LINES] = "... " .. more .. " more lines (point here)"
  end
  AP.macroText:SetText(concat(lines, "\n"))
  AP.counter:SetText(#body .. " / " .. AP.LIMIT)
end

function AP.draw()
  if not (AP.frame and AP.frame:IsShown()) then return end
  local slot = SLOT_BY_KEY[AP.tab]
  local plan = AP.plan(AP.tab)
  for key, b in pairs(AP.tabs) do
    ui.styleChoice(b, key == AP.tab)
    show(b.mark, key == AP.tab)
  end
  local keys = keysOf(plan)
  for i, c in ipairs(AP.cells) do drawCell(c, keys[i], i, #keys) end
  setLabel(AP.scopeBtn, AP.scope() == "acct" and "Macro: Acct" or "Macro: Char")
  setLabel(AP.modBtn, "Backup: " .. modLabel(AP.modifier(AP.tab)))
  show(AP.modBtn, not (slot.targeted or slot.bagKind))
  show(AP.selfCheck, slot.targeted)
  AP.selfCheck:SetChecked(AP.selfOnly())
  show(AP.autoCheck, slot.bagKind ~= nil)
  AP.autoCheck:SetChecked(AP.autoDetect(slot.key))
  AP.showAllCheck:SetChecked(AP.db().showAll and true or false)

  AP.shown = AP.visibleEntries(AP.tab)
  local most = #AP.shown - ROWS
  AP.offset = max(0, min(AP.offset, most))
  AP.drawing = true
  setBar(AP.slider, AP.offset, most)
  AP.drawing = false
  local waiting = false
  for _, e in ipairs(AP.shown) do waiting = waiting or (e.cd or 0) > 0 end
  for i, w in ipairs(AP.rows) do
    drawRow(w, AP.shown[AP.offset + i], AP.offset + i, INNER - 4 - (most > 0 and 14 or 0))
  end
  drawMacro(AP.body(AP.tab, plan))
  AP.statusText:SetText(statusLine())
  AP.drawPicker()
  if waiting then AP.drawSoon(1) end -- a cooldown on show counts down
end

-- One redraw a moment from now, however many ask; none while the panel is closed.
function AP.drawSoon(sec)
  if AP.drawWaiting or not (AP.frame and AP.frame:IsShown()) then return end
  AP.drawWaiting = true
  ns.after(sec or 0.1, function()
    AP.drawWaiting = false
    AP.draw()
  end)
end

local function placePanel(win, beside)
  win:ClearAllPoints()
  if beside and beside.IsShown and beside:IsShown() then
    local sw = num(try(UIParent.GetWidth, UIParent), 1024)
    local br = num(try(beside.GetRight, beside), 0)
    if br > 0 and br + W + 12 <= sw then
      win:SetPoint("TOPLEFT", beside, "TOPRIGHT", 8, 0)
    else
      win:SetPoint("TOPRIGHT", beside, "TOPLEFT", -8, 0)
    end
  else
    win:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
  end
end

function AP.openPanel(beside)
  if AP.frame == nil then makePanel() end
  if not AP.frame then return end
  AP.beside = beside or nil
  AP.message = nil
  placePanel(AP.frame, beside)
  AP.frame:Show()
  try(AP.frame.Raise, AP.frame)
  AP.draw()
end

function AP.closePanel()
  if AP.frame then AP.frame:Hide() end
  AP.beside = nil
end

function AP.togglePanel(beside)
  if AP.frame and AP.frame:IsShown() then AP.closePanel() else AP.openPanel(beside) end
end

-- ------------------------------------------------------------------ debug ----

local function dbgCooldown(fn, a, b)
  if type(fn) ~= "function" then return "n/a" end
  local start, dur, enable = try(fn, a, b)
  local left, sec = cooldownLeft(start, dur, enable)
  if sec then return "secret" end
  if left > 0 then return floor(left + 0.5) .. "s" end
  return "0"
end

local function dbgBagSlot(id)
  local getSlots = (type(C_Container) == "table" and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local getId = (type(C_Container) == "table" and C_Container.GetContainerItemID) or GetContainerItemID
  local getCd = (type(C_Container) == "table" and C_Container.GetContainerItemCooldown) or GetContainerItemCooldown
  if type(getSlots) ~= "function" or type(getId) ~= "function" or type(getCd) ~= "function" then return "n/a" end
  local lastBag = safeNum(NUM_BAG_SLOTS, 4)
  for bag = 0, lastBag do
    local slots = safeNum(try(getSlots, bag), 0)
    for slot = 1, slots do
      if safeNum(try(getId, bag, slot), 0) == id then
        return dbgCooldown(getCd, bag, slot)
      end
    end
  end
  return "none"
end

function AP.debug(slotKey)
  slotKey = str(slotKey):gsub("^%s+", ""):gsub("%s+$", ""):lower()
  if not SLOT_BY_KEY[slotKey] then slotKey = "mana" end
  local slot = SLOT_BY_KEY[slotKey]
  local idx = macroIndex(slot)
  local curBody
  if idx then
    local _, _, b = try(GetMacroInfo, idx)
    if not hidden(b) and type(b) == "string" then curBody = b:gsub("%s+$", ""):gsub("\n", " | ") end
  end
  print_("AutoPots debug (" .. slot.macro .. "): mod=" .. AP.modifier(slotKey)
    .. " bound=" .. (AP.boundKey(slotKey) or "none")
    .. " combat=" .. (inCombat() and "yes" or "no")
    .. " dirty=" .. (AP.dirty and "yes" or "no"))
  print_("  Macro: " .. (curBody or "not created"))
  local shownAny = false
  for _, e in ipairs(AP.entries(slotKey)) do
    if not e.spell and e.count > 0 then
      for _, id in ipairs(e.def.ids) do
        local cnt = AP.itemCount(id)
        if cnt > 0 then
          shownAny = true
          local eff = AP.itemCooldownLeft(id, slotKey, e.def.bucket)
          local cItem = dbgCooldown(type(C_Item) == "table" and C_Item.GetItemCooldown, id)
          local cCont = dbgCooldown(type(C_Container) == "table" and C_Container.GetItemCooldown, id)
          local cBag = dbgBagSlot(id)
          local cCast = floor(castCdLeft(slotKey, e.def.bucket) + 0.5)
          print_("  " .. e.name .. "(" .. id .. ") x" .. cnt .. " cd=" .. floor(eff + 0.5) .. "s"
            .. " [C_Item=" .. cItem .. " C_Cont=" .. cCont .. " bag=" .. cBag .. " cast=" .. cCast .. "s]")
        end
      end
    end
  end
  if not shownAny then print_("  No carried items in " .. slot.label .. ".") end
end

function AP.command(arg)
  local s = str(arg):gsub("^%s+", ""):gsub("%s+$", ""):lower()
  if s == "" then return AP.togglePanel() end
  if s == "debug" or s:sub(1, 6) == "debug " then return AP.debug(s:sub(7)) end
  if SLOT_BY_KEY[s] then
    AP.tab = s
    return AP.openPanel()
  end
  AP.togglePanel()
end

-- ------------------------------------------------------------------- events --

-- Classic consumable use spell IDs for cast-tracked fallback when GetItemCooldown returns secret values.
local KNOWN_ITEM_SPELLS = {
  [5405]  = { key = "mana:conjured", dur = 120 }, -- Mana Agate
  [5406]  = { key = "mana:conjured", dur = 120 }, -- Mana Jade
  [10052] = { key = "mana:conjured", dur = 120 }, -- Mana Citrine
  [10057] = { key = "mana:conjured", dur = 120 }, -- Mana Ruby
  [16666] = { key = "mana:conjured", dur = 120 }, -- Demonic Rune
  [27869] = { key = "mana:conjured", dur = 120 }, -- Dark Rune
  [16667] = { key = "heal:conjured", dur = 120 }, -- Whipper Root Tuber
  [16668] = { key = "mana:conjured", dur = 120, also = "heal:conjured" }, -- Night Dragon's Breath
}

local function matchItemSpell(sid)
  local hit = KNOWN_ITEM_SPELLS[sid]
  if hit then return hit end
  local getSpell = (type(C_Item) == "table" and C_Item.GetItemSpell) or GetItemSpell
  if type(getSpell) ~= "function" then return nil end
  for _, slot in ipairs(SLOTS) do
    if not slot.bagKind then
      for _, d in ipairs(ordered(slot.key)) do
        if not d.spell and CHAINS[d.bucket] then
          local k = bucketCdKey(slot.key, d.bucket)
          if k then
            for _, id in ipairs(d.ids) do
              local _, isid = try(getSpell, id)
              if safeNum(isid, 0) == sid then
                return { key = k, dur = d.bucket == "bandage" and 60 or 120 }
              end
            end
          end
        end
      end
    end
  end
  return nil
end

local function recordCastSpell(spellID)
  local now = safeNum(try(GetTime), 0)
  if hidden(spellID) then
    AP.lastCastAt = now
    if AP.lastDrop and (now - AP.lastDrop.at) <= 1.5 then
      AP.castCdUntil[AP.lastDrop.key] = now + AP.lastDrop.dur
      AP.lastDrop = nil
    end
    return
  end
  local sid = safeNum(spellID, 0)
  if sid > 0 then
    local hit = matchItemSpell(sid)
    if hit and hit.key then
      AP.castCdUntil[hit.key] = now + hit.dur
      if hit.also then AP.castCdUntil[hit.also] = now + hit.dur end
      AP.lastDrop = nil
    end
  end
end

local function detectCastConsumption()
  local now = safeNum(try(GetTime), 0)
  local recentSecretCast = AP.lastCastAt and AP.lastCastAt > 0 and (now - AP.lastCastAt) <= 1.5
  local getCount = (type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount
  if type(getCount) ~= "function" then return end
  for _, slot in ipairs(SLOTS) do
    if not slot.bagKind then
      for _, d in ipairs(ordered(slot.key)) do
        if not d.spell and CHAINS[d.bucket] then
          local k = bucketCdKey(slot.key, d.bucket)
          if k then
            for _, id in ipairs(d.ids) do
              local prev = AP.lastCount[id]
              if prev then
                local cur = safeNum(try(getCount, id), nil)
                if prev > 0 and cur and cur < prev then
                  local dur = d.bucket == "bandage" and 60 or 120
                  if recentSecretCast then AP.castCdUntil[k] = now + dur
                  else AP.lastDrop = { key = k, dur = dur, at = now } end
                elseif cur and cur > prev and AP.lastDrop and AP.lastDrop.key == k then
                  AP.lastDrop = nil
                end
              end
            end
          end
        end
      end
    end
  end
end

local SPELL_EVENTS = { PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, SPELLS_CHANGED = true, LEARNED_SPELL_IN_TAB = true }
local COOLDOWN_EVENTS = { SPELL_UPDATE_COOLDOWN = true, BAG_UPDATE_COOLDOWN = true }
local BAG_EVENTS = { BAG_UPDATE = true, BAG_UPDATE_DELAYED = true, BAG_UPDATE_COOLDOWN = true }
local SETTLE_EVENTS = {
  BAG_UPDATE = true, BAG_UPDATE_DELAYED = true, BAG_UPDATE_COOLDOWN = true,
  SPELL_UPDATE_COOLDOWN = true, UNIT_SPELLCAST_SUCCEEDED = true, PLAYER_REGEN_ENABLED = true,
}

-- A single debounced follow-up check so items/cooldowns (e.g. a freshly conjured Mana Gem) that settle a tick after
-- the event still flip the macro and panel cleanly.
local function settleSoon()
  if AP.settleWaiting then return end
  AP.settleWaiting = true
  ns.after(0.3, function()
    AP.settleWaiting = false
    AP.found = nil
    AP.refresh()
    AP.drawSoon()
  end)
end

function AP.onPlayerCast(arg1, arg2, arg3)
  recordCastSpell(arg3)
  AP.found = nil
  AP.refresh()
  AP.drawSoon()
  settleSoon()
end

function AP.event(event, arg1, arg2, arg3)
  if event == "UNIT_SPELLCAST_SUCCEEDED" then
    if hidden(arg1) or arg1 ~= "player" then return end
    return AP.onPlayerCast(arg1, arg2, arg3)
  end
  if BAG_EVENTS[event] then detectCastConsumption() end
  if SPELL_EVENTS[event] then AP.spellKnown = {} end
  if not COOLDOWN_EVENTS[event] then AP.found = nil end
  AP.refresh()
  AP.drawSoon()
  if SETTLE_EVENTS[event] then settleSoon() end
  if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
    -- the bags' items and the spells may still be loading
    ns.after(1, function()
      AP.spellKnown, AP.found = {}, nil
      AP.refresh()
      AP.drawSoon()
    end)
  end
end

local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "BAG_UPDATE", "BAG_UPDATE_DELAYED",
    "BAG_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN", "PLAYER_REGEN_ENABLED", "ZONE_CHANGED_NEW_AREA",
    "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "GET_ITEM_INFO_RECEIVED", "UNIT_SPELLCAST_SUCCEEDED",
    "ACTIONBAR_SLOT_CHANGED", "UPDATE_BINDINGS" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3) pcall(AP.event, event, arg1, arg2, arg3) end)
end

-- Player-only unit event filter so casts whose unit arg is secret (WoW Forever 12.0) are still caught.
local evMine = newFrame("Frame")
if evMine and type(evMine.RegisterUnitEvent) == "function" then
  pcall(evMine.RegisterUnitEvent, evMine, "UNIT_SPELLCAST_SUCCEEDED", "player")
  evMine:SetScript("OnEvent", function(_, _, arg1, arg2, arg3)
    if hidden(arg1) then pcall(AP.onPlayerCast, arg1, arg2, arg3) end
  end)
end
