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
  itemMeta = {}, -- [itemId] = cached food/drink/buff/combo/bg classification from tooltip + spell desc
  skippedBuff = {}, -- [slotKey] = true when Food/Drink skipped buff items and found no plain alternative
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
  local best, sawSec = probeItemCooldown(id)
  if best > 0 then return best, false end
  if slotKey and bucket then
    local rem = castCdLeft(slotKey, bucket)
    if rem > 0 then return rem, false end
  end
  return 0, sawSec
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
      item("Major Healthstone", { 19013, 19012, 9421 }, "conjured", { core = true, free = true }),
      item("Greater Healthstone", { 19011, 19010, 5510 }, "conjured", { free = true }),
      item("Healthstone", { 19009, 19008, 5509 }, "conjured", { free = true }),
      item("Lesser Healthstone", { 19007, 19006, 5511 }, "conjured", { free = true }),
      item("Minor Healthstone", { 19005, 19004, 5512 }, "conjured", { free = true }),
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
      item("Major Discolored Healing Potion", 241650, "potion"),
      item("Major Healing Potion", 13446, "potion", { core = true }),
      item("Combat Healing Potion", 18839, "potion"),
      item("Superior Healing Potion", 3928, "potion"),
      item("Superior Discolored Healing Potion", 247242, "potion"),
      item("Greater Healing Potion", 1710, "potion"),
      item("Greater Discolored Healing Potion", 247241, "potion"),
      item("Wildvine Potion", 9144, "potion"),
      item("Healing Potion", 929, "potion"),
      item("Discolored Healing Potion", 247240, "potion"),
      item("Discolored Healing Potion", 4596, "potion"),
      item("Lesser Healing Potion", 858, "potion"),
      item("Lesser Discolored Healing Potion", 247239, "potion"),
      item("Minor Healing Potion", 118, "potion"),
      item("Major Rejuvenation Potion", 18253, "potion", { off = true }),
      item("Minor Rejuvenation Potion", 2456, "potion", { off = true }),
    },
  },
  {
    key = "mana", macro = "FF Mana", label = "Mana", conjured = "Gem/Rune",
    empty = function(class) return class == "MAGE" and "conjured" or "potion" end,
    list = {
      item("Mana Ruby", 8008, "conjured", { core = true, class = "MAGE", free = true }),
      item("Mana Citrine", 8007, "conjured", { core = true, class = "MAGE", free = true }),
      item("Mana Jade", 5513, "conjured", { core = true, class = "MAGE", free = true }),
      item("Mana Agate", 5514, "conjured", { core = true, class = "MAGE", free = true }),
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
      item("Greater Dreamless Sleep Potion", 20002, "potion", { off = true }),
      item("Dreamless Sleep Potion", 12190, "potion", { off = true }),
      spell("Evocation", { off = true }),
      spell("Innervate", { off = true, self = true }),
      spell("Cannibalize", { off = true, racial = true }),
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
      item("Dense Runecloth Bandage", 232433, "bandage"),
      item("Crystal Infused Bandage", 23684, "bandage"),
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
      item("Conjured Cinnamon Roll", 22895, "food", { core = true, conjured = true, tier = 65, restore = 3180 }),
      item("Conjured Sweet Roll", 8076, "food", { conjured = true, tier = 55, restore = 2148 }),
      item("Conjured Sourdough", 8075, "food", { conjured = true, tier = 45, restore = 1392 }),
      item("Conjured Pumpernickel", 1487, "food", { conjured = true, tier = 35, restore = 874.8 }),
      item("Conjured Rye", 1114, "food", { conjured = true, tier = 25, restore = 552 }),
      item("Conjured Bread", 1113, "food", { conjured = true, tier = 15, restore = 243.6 }),
      item("Conjured Muffin", 5349, "food", { conjured = true, tier = 5, restore = 61.2 }),
      item("Alterac Swiss", 8932, "food", { tier = 55, restore = 2148 }),
      item("Deep Fried Plantains", 8953, "food", { tier = 55, restore = 2148 }),
      item("Roasted Quail", 8952, "food", { core = true, tier = 55, restore = 2148 }),
      item("Spinefin Halibut", 8957, "food", { tier = 55, restore = 2148 }),
      item("Homemade Cherry Pie", 8950, "food", { tier = 55, restore = 2148 }),
      item("Dried King Bolete", 8948, "food", { tier = 55, restore = 2148 }),
      item("Cured Ham Steak", 4599, "food", { tier = 45, restore = 1392 }),
      item("Soft Banana Bread", 4601, "food", { tier = 45, restore = 1392 }),
      item("Fine Aged Cheddar", 3927, "food", { tier = 45, restore = 1392 }),
      item("Moon Harvest Pumpkin", 4602, "food", { tier = 45, restore = 1392 }),
      item("Raw Black Truffle", 4608, "food", { tier = 45, restore = 1392 }),
      item("Striped Yellowtail", 21552, "food", { tier = 45, restore = 1392 }),
      item("Wild Hog Shank", 3771, "food", { tier = 35, restore = 874.8 }),
      item("Stormwind Brie", 1707, "food", { tier = 35, restore = 874.8 }),
      item("Goldenbark Apple", 4539, "food", { tier = 35, restore = 874.8 }),
      item("Delicious Cave Mold", 4607, "food", { tier = 35, restore = 874.8 }),
      item("Rockscale Cod", 4594, "food", { tier = 35, restore = 874.8 }),
      item("Mulgore Spice Bread", 4544, "food", { tier = 25, restore = 552 }),
      item("Mutton Chop", 3770, "food", { tier = 25, restore = 552 }),
      item("Dwarven Mild", 422, "food", { tier = 25, restore = 552 }),
      item("Snapvine Watermelon", 4538, "food", { tier = 25, restore = 552 }),
      item("Spongy Morel", 4606, "food", { tier = 25, restore = 552 }),
      item("Bristle Whisker Catfish", 4593, "food", { tier = 25, restore = 552 }),
      item("Moist Cornbread", 4542, "food", { tier = 15, restore = 243.6 }),
      item("Haunch of Meat", 2287, "food", { tier = 15, restore = 243.6 }),
      item("Dalaran Sharp", 414, "food", { tier = 15, restore = 243.6 }),
      item("Tel'Abim Banana", 4537, "food", { tier = 15, restore = 243.6 }),
      item("Red-speckled Mushroom", 4605, "food", { tier = 15, restore = 243.6 }),
      item("Freshly Baked Bread", 4541, "food", { tier = 10, restore = 61.2 }),
      item("Tough Hunk of Bread", 4540, "food", { tier = 5, restore = 61.2 }),
      item("Tough Jerky", 117, "food", { tier = 5, restore = 61.2 }),
      item("Darnassian Bleu", 2070, "food", { tier = 5, restore = 61.2 }),
      item("Shiny Red Apple", 4536, "food", { tier = 5, restore = 61.2 }),
      item("Forest Mushroom Cap", 4604, "food", { tier = 5, restore = 61.2 }),
    },
  },
  {
    key = "drink", macro = "FF Drink", label = "Drink", bagKind = "drink",
    empty = function() return "drink" end,
    list = {
      item("Conjured Crystal Water", 8079, "drink", { core = true, conjured = true, tier = 65, restore = 4200 }),
      item("Conjured Sparkling Water", 8078, "drink", { conjured = true, tier = 55, restore = 2934 }),
      item("Conjured Mineral Water", 8077, "drink", { conjured = true, tier = 45, restore = 1992 }),
      item("Conjured Spring Water", 3772, "drink", { conjured = true, tier = 35, restore = 1344 }),
      item("Conjured Purified Water", 2136, "drink", { conjured = true, tier = 25, restore = 835 }),
      item("Conjured Fresh Water", 2288, "drink", { conjured = true, tier = 15, restore = 436 }),
      item("Conjured Water", 5350, "drink", { conjured = true, tier = 5, restore = 151 }),
      item("Morning Glory Dew", 8766, "drink", { core = true, tier = 55, restore = 4200 }),
      item("Moonberry Juice", 1645, "drink", { tier = 45, restore = 1992 }),
      item("Sweet Nectar", 1708, "drink", { tier = 35, restore = 1344 }),
      item("Melon Juice", 1205, "drink", { tier = 25, restore = 835 }),
      item("Ice Cold Milk", 1179, "drink", { tier = 15, restore = 436 }),
      item("Refreshing Spring Water", 159, "drink", { tier = 5, restore = 151 }),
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
      item("Purification Potion", 13462, "potion"),
      item("Greater Stoneshield Potion", 13455, "potion"),
      item("Magic Resistance Potion", 9036, "potion"),
      item("Invisibility Potion", 9172, "potion"),
      item("Lesser Invisibility Potion", 3823, "potion"),
      item("Mighty Rage Potion", 13442, "potion", { core = true, class = "WARRIOR" }),
      item("Major Spellblasting Potion", 250937, "potion", { off = true }),
      item("Major Frenzy Potion", 250943, "potion", { off = true }),
      item("Major Mender's Potion", 250949, "potion", { off = true }),
      item("Thistle Tea", 7676, "tea", { core = true, class = "ROGUE" }),
      item("Elixir of Poison Resistance", 3386, "cleanse"),
      item("Powerful Anti-Venom", 19440, "antivenom"),
      item("Potent Anti-Venom", 255715, "antivenom"),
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
function AP.mouseover() return cfgOf("bandage").mouseover == true end
-- Food or drink found in the bags when nothing on the list is carried (per slot: "food" or "drink").
function AP.autoDetect(slotKey)
  local c = cfgOf(slotKey or AP.tab)
  if type(c.autoDetectBag) == "boolean" then return c.autoDetectBag end
  return c.autoDetectBagFood ~= false
end

local ORDER_MODES = { "best", "weakest" }
local BAG_ORDER_MODES = { "best", "weakest", "smallest" }
function AP.orderModes(slotKey)
  if slotKey == "utility" then return nil end
  if slotKey == "food" or slotKey == "drink" then return BAG_ORDER_MODES end
  return ORDER_MODES
end
function AP.pickOrder(slotKey)
  local modes = AP.orderModes(slotKey)
  if not modes then return "best" end
  local v = cfgOf(slotKey).pickOrder
  for _, m in ipairs(modes) do if v == m then return v end end
  return "best"
end
function AP.swapOnCd(slotKey) return cfgOf(slotKey).swapOnCd ~= false end
function AP.cycleCds(slotKey)
  if slotKey == "mana" then return cfgOf(slotKey).cycle ~= false end
  if slotKey == "heal" then return cfgOf(slotKey).cycle == true end
  return false
end
function AP.stopCast(slotKey) return cfgOf(slotKey).stopCast == true end
function AP.combatOnly(slotKey) return cfgOf(slotKey).combatOnly == true end
function AP.useBg(slotKey) return cfgOf(slotKey).useBg ~= false end
function AP.chainBucket(slotKey) return cfgOf(slotKey).chain ~= false end
function AP.ignoreBuff(slotKey) return cfgOf(slotKey or AP.tab).ignoreBuff ~= false end
function AP.preferConjured(slotKey) return cfgOf(slotKey or AP.tab).preferConjured ~= false end
function AP.ignoreCombo(slotKey) return cfgOf(slotKey or AP.tab).ignoreCombo == true end
local function canStealthEat() return playerClass() == "ROGUE" or AP.knowsSpell("Stealth") end
function AP.stealthEat() return cfgOf("food").stealthEat == true end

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

-- ------------------------------------------------------------------ food/drink --

-- Known buff foods & drinks (Classic + WoW Forever Cooking catalogue), fallback when tooltip isn't cached yet.
local BUFF_FOOD = {}
for _, name in ipairs({
  "Smoked Desert Dumplings", "Grilled Squid", "Nightfin Soup", "Poached Sunscale Salmon",
  "Runn Tum Tuber Surprise", "Dirge's Kickin' Chimaerok Chops", "Tender Wolf Steak", "Monster Omelet",
  "Mightfish Steak", "Hot Smoked Bass", "Sagefish Delight", "Smoked Sagefish", "Dragonbreath Chili",
  "Spider Sausage", "Roast Raptor", "Carrion Surprise", "Jungle Stew", "Soothing Turtle Bisque",
  "Heavy Crocolisk Stew", "Hot Lion Chops", "Curiously Tasty Omelet", "Heavy Kodo Stew",
  "Giant Clam Scorcho", "Goldthorn Tea", "Lean Wolf Steak", "Barbecued Buzzard Wing",
  "Savory Deviate Delight", "Savory Whimsyfin Delight", "Blessed Sunfruit", "Blessed Sunfruit Juice",
  "Baked Salmon", "Lobster Stew", "Steaming Stag Steak", "Bear Bruscitti", "Swiftstrike Steak",
  "Flank au Poivre", "Savory Stag Sliders", "Bear Brisket", "Plain Ol' Paletusk", "Bat Hachee",
  "Prehistoric Pulled Raptor", "Soaring Pamplona", "Raptor Rouladen", "Raging Raptor Ribs",
  "Twice-Spiced Raptor Slice", "Tasty Raptor Bites", "Clam Linguine", "Savory Turtle Stew",
  "Giant Scrambled Eggs", "Breakfast Omelette", "Skywall Souffle", "Briny Seafood Stew",
  "Plated Armorfish", "Sweetpaw Jam", "Peace Tea", "Royal Tea", "Root Tea", "Triage Tea",
  "Sunny Tea", "Sage's Tea", "Venomous Smoothie", "Slimy Smoothie", "Mrrggl Smrrthle",
  "Calcified Smoothie", "Spicy Smoothie", "Wicked Smoothie", "Redridge Goulash", "Seasoned Wolf Kabob",
  "Goretusk Liver Pie", "Westfall Stew", "Murloc Fin Soup", "Beer Basted Boar Ribs",
  "Cooked Glossy Mightfish", "Undermine Clam Chowder", "Spiced Chili Crab", "Hot Wolf Ribs",
  "Tasty Lion Steak", "Big Bear Steak", "Blood Sausage", "Dry Pork Ribs", "Lean Venison",
  "Succulent Pork Ribs", "Cooked Crab Claw", "Crispy Bat Wing", "Strider Stew", "Crab Cake",
  "Boiled Clams", "Herb Baked Egg", "Roasted Kodo Meat", "Clam Chowder", "Crispy Lizard Tail",
  "Goblin Deviled Clams", "Gooey Spider Cake", "Coyote Steak", "Crocolisk Steak", "Crocolisk Gumbo",
  "Spiced Wolf Meat", "Roasted Boar Meat", "Smoked Bear Meat", "Brilliant Smallfish",
  "Slitherskin Mackerel", "Longjaw Mud Snapper", "Mithril Headed Trout", "Rainbow Fin Albacore",
  "Spotted Yellowtail",
}) do BUFF_FOOD[name:lower()] = true end

local ALCOHOL_NAMES = {}
for _, name in ipairs({
  "Rumsey Rum", "Rumsey Rum Light", "Rumsey Rum Dark", "Rumsey Rum Black Label",
  "Gordok Green Grog", "Kreeg's Stout Beatdown", "Dwarven Stout", "Skin of Dwarven Stout",
  "Rhapsody Malt", "Thunder Ale", "Junglevine Wine", "Cuergo's Gold", "Cuergo's Gold with Worm",
  "Flagon of Mead", "Jug of Bourbon", "Cherry Grog", "Southshore Stout",
  "Darkmoon Special Reserve", "Holiday Spirits", "Winter Veil Egg Nog",
}) do ALCOHOL_NAMES[name:lower()] = true end

local NON_FOOD_NAMES = {
  ["savory deviate delight"] = true,
  ["savory whimsyfin delight"] = true,
  ["noggenfogger elixir"] = true,
  ["winterfall firewater"] = true,
}

local COMBO_FOOD = {}
for _, name in ipairs({
  "Enriched Manna Biscuit", "Alterac Manna Biscuit", "Conjured Mana Strudel",
  "Conjured Mana Biscuit", "Conjured Mana Cake", "Conjured Mana Pie", "Conjured Mana Bun",
}) do COMBO_FOOD[name:lower()] = true end

local BUFF_WORDS = {
  "well fed", "spend at least", "stamina", "spirit", "intellect", "agility", "strength",
  "attack power", "spell power", "spell damage", "healing done", "healing spell", "healing power", "bonus healing",
  "critical", "crit ", "hit chance", "chance to hit", "dodge", "parry", "defense", "armor",
  "resistance", "all stats", "all attributes", "experience", "bonus xp",
  "mana every 5", "health every 5", "mana per 5", "health per 5", "mp5", "hp5",
  "increases", "increase your", "increased by", "bonus ", "gain ", "grants ",
  "for 5 min", "for 10 min", "for 15 min", "for 20 min", "for 30 min", "for 45 min", "for 60 min",
  "for 1 hour", "for 2 hour",
  "transforms", "belch flame", "fire damage", "swim speed", "run speed", "movement speed",
  "underwater breathing", "stealth detection", "chance on hit", "chance when",
}

-- Scans carried bag slots once per refresh cycle: { list = { { id, bag, slot, link } }, byId = { [id] = ... } }.
local function scanBagSlots()
  if AP.bagSlots then return AP.bagSlots end
  local list, byId = {}, {}
  local res = { list = list, byId = byId }
  AP.bagSlots = res
  local C = type(C_Container) == "table" and C_Container or NONE
  local getSlots = C.GetContainerNumSlots or GetContainerNumSlots
  local getModern, getLegacy = C.GetContainerItemInfo, GetContainerItemInfo
  local getID = C.GetContainerItemID or GetContainerItemID
  if type(getSlots) ~= "function" then return res end
  local lastBag = safeNum(NUM_BAG_SLOTS, 4)
  for bag = 0, lastBag do
    local slots = safeNum(try(getSlots, bag), 0)
    for slot = 1, slots do
      local itemId, link
      if type(getModern) == "function" then
        local info = try(getModern, bag, slot)
        if type(info) == "table" and not hidden(info) then
          itemId = safeNum(info.itemID, nil)
          if not hidden(info.hyperlink) and type(info.hyperlink) == "string" then link = info.hyperlink end
        end
      elseif type(getLegacy) == "function" then
        local _, _, _, _, _, _, hlink, _, _, id = try(getLegacy, bag, slot)
        itemId = safeNum(id, nil)
        if not hidden(hlink) and type(hlink) == "string" then link = hlink end
      elseif type(getID) == "function" then
        itemId = safeNum(try(getID, bag, slot), nil)
      end
      if itemId and itemId > 0 and not byId[itemId] then
        local rec = { id = itemId, bag = bag, slot = slot, link = link }
        byId[itemId] = rec
        list[#list + 1] = rec
      end
    end
  end
  return res
end

local function extractTooltipLines(data)
  if not data or hidden(data) or type(data) ~= "table" or type(data.lines) ~= "table" or hidden(data.lines) then
    return nil, false
  end
  local out = {}
  for i = 1, #data.lines do
    local ln = data.lines[i]
    if type(ln) == "table" and not hidden(ln) and not hidden(ln.leftText) then
      local txt = str(ln.leftText)
      if txt ~= "" then
        if txt:lower():find("retrieving item", 1, true) then return nil, true end
        out[#out + 1] = txt
      end
    end
  end
  if #out >= 2 then return out, false end
  return nil, false
end

local function readItemTooltipLines(itemId, bag, slot, link)
  local sawRetrieving = false
  if type(C_TooltipInfo) == "table" then
    local lines, ret
    if bag ~= nil and slot ~= nil and type(C_TooltipInfo.GetBagItem) == "function" then
      lines, ret = extractTooltipLines(try(C_TooltipInfo.GetBagItem, bag, slot))
      if lines then return lines, false end
      if ret then sawRetrieving = true end
    end
    if type(link) == "string" and link ~= "" and type(C_TooltipInfo.GetHyperlink) == "function" then
      lines, ret = extractTooltipLines(try(C_TooltipInfo.GetHyperlink, link))
      if lines then return lines, false end
      if ret then sawRetrieving = true end
    end
    if type(C_TooltipInfo.GetItemByID) == "function" then
      lines, ret = extractTooltipLines(try(C_TooltipInfo.GetItemByID, itemId))
      if lines then return lines, false end
      if ret then sawRetrieving = true end
    end
    if sawRetrieving then return nil, true end
  end
  local tip = AP._scanTip
  if not tip then
    local ok, f = pcall(CreateFrame, "GameTooltip", "FantasyForceAutoPotsScanTip", UIParent, "GameTooltipTemplate")
    if not ok or not f then return nil, false end
    tip, AP._scanTip = f, f
  end
  try(tip.SetOwner, tip, UIParent, "ANCHOR_NONE")
  try(tip.ClearLines, tip)
  local populated = false
  if bag ~= nil and slot ~= nil and type(tip.SetBagItem) == "function" then
    populated = pcall(tip.SetBagItem, tip, bag, slot)
  end
  if not populated and type(tip.SetItemByID) == "function" then
    populated = pcall(tip.SetItemByID, tip, itemId)
  end
  if not populated and type(tip.SetHyperlink) == "function" then
    pcall(tip.SetHyperlink, tip, (type(link) == "string" and link ~= "") and link or ("item:" .. tostring(itemId)))
  end
  local n = safeNum(try(tip.NumLines, tip), 0)
  if n < 2 then return nil, false end
  local out = {}
  for i = 1, n do
    local fs = _G["FantasyForceAutoPotsScanTipTextLeft" .. i]
    if fs then
      local raw = try(fs.GetText, fs)
      if not hidden(raw) then
        local txt = str(raw)
        if txt ~= "" then
          if txt:lower():find("retrieving item", 1, true) then return nil, true end
          out[#out + 1] = txt
        end
      end
    end
  end
  return #out >= 2 and out or nil, false
end

local function clearUncachedMeta()
  for id, m in pairs(AP.itemMeta) do
    if type(m) == "table" and m.uncached then AP.itemMeta[id] = nil end
  end
end

local function hasUncachedMeta()
  for _, m in pairs(AP.itemMeta) do
    if type(m) == "table" and m.uncached then return true end
  end
  return false
end

local function parseNumStr(s)
  if type(s) ~= "string" then return 0 end
  return tonumber((s:gsub(",", ""))) or 0
end

local function parseRestoreStat(txt, stat)
  local flat, pct = 0, 0
  local pRate, pDur = txt:match("restores?%s+([%d,%.]+)%%%s+of%s+your%s+[%a%s]-" .. stat .. "[%a%s]-%s+per%s+sec%a*%s+for%s+(%d+)%s+sec")
  if pRate and pDur then pct = max(pct, parseNumStr(pRate) * parseNumStr(pDur)) end
  local pTick, pInt, pTot = txt:match("restores?%s+([%d,%.]+)%%%s+of%s+your%s+[%a%s]-" .. stat .. "[%a%s]-%s+every%s+(%d+)%s+sec%a*%s+for%s+(%d+)%s+sec")
  if pTick and pInt and pTot and parseNumStr(pInt) > 0 then
    pct = max(pct, parseNumStr(pTick) * (parseNumStr(pTot) / parseNumStr(pInt)))
  end
  if pct <= 0 then
    local pAll = txt:match("restores?%s+([%d,%.]+)%%%s+[%a%s]-" .. stat)
    if pAll then pct = max(pct, parseNumStr(pAll)) end
    if stat == "mana" and pct <= 0 then
      local pAnd = txt:match("and%s+([%d,%.]+)%%%s+[%a%s]-mana")
      if pAnd then pct = max(pct, parseNumStr(pAnd)) end
    end
  end
  local fRate, fDur = txt:match("restores?%s+([%d,%.]+)%s+%a*%s*" .. stat .. "%s+per%s+sec%a*%s+for%s+(%d+)%s+sec")
  if fRate and fDur then flat = max(flat, parseNumStr(fRate) * parseNumStr(fDur)) end
  local fTick, fInt, fTot = txt:match("restores?%s+([%d,%.]+)%s+%a*%s*" .. stat .. "%s+every%s+(%d+)%s+sec%a*%s+for%s+(%d+)%s+sec")
  if fTick and fInt and fTot and parseNumStr(fInt) > 0 then
    flat = max(flat, parseNumStr(fTick) * (parseNumStr(fTot) / parseNumStr(fInt)))
  end
  if flat <= 0 then
    local fAll = txt:match("restores?%s+([%d,%.]+)%s+%a*%s*" .. stat)
    if fAll then flat = max(flat, parseNumStr(fAll)) end
    if stat == "mana" and flat <= 0 then
      local fAnd = txt:match("and%s+([%d,%.]+)%s+%a*%s*mana")
      if fAnd then flat = max(flat, parseNumStr(fAnd)) end
    end
  end
  return flat, pct
end

-- Classifies a bag/listed item as food, drink, or combo (both), plus restore amounts and buffs/conjured/bg flags;
-- cached per itemId (uncached/placeholder reads stay retryable until item/tooltip data arrives).
-- Returns nil for non-food/drink items (including alcohol and non-restorative toys).
function AP.foodInfo(it)
  local id = it and it.itemId
  if not id then return nil end
  local cached = AP.itemMeta[id]
  if cached ~= nil then
    return (type(cached) == "table" and not cached.ignore) and cached or nil
  end
  local _, _, _, _, _, classID, subclassID = try((type(C_Item) == "table" and C_Item.GetItemInfoInstant) or GetItemInfoInstant, id)
  local isFoodClass = safeNum(classID, -1) == 0 and safeNum(subclassID, -1) == 5
  local loc = (it.bag == nil or it.slot == nil) and scanBagSlots().byId[id] or nil
  local bag = it.bag ~= nil and it.bag or (loc and loc.bag)
  local slot = it.slot ~= nil and it.slot or (loc and loc.slot)
  local link = it.link or (loc and loc.link)
  local getSpell = (type(C_Item) == "table" and C_Item.GetItemSpell) or GetItemSpell
  local does = str(it.useSpell):lower()
  local spellID = 0
  if type(getSpell) == "function" then
    local sp, sid = try(getSpell, id)
    if (hidden(sp) or str(sp) == "") and type(link) == "string" and link ~= "" then
      sp, sid = try(getSpell, link)
    end
    if does == "" and not hidden(sp) then does = str(sp):lower() end
    spellID = safeNum(sid, 0)
  end
  local name = str(it.name):lower()
  if name == "" and type(link) == "string" then
    local ln = link:match("%[(.-)%]")
    if ln then name = ln:lower() end
  end
  if ALCOHOL_NAMES[name] or NON_FOOD_NAMES[name] or does:find("alcohol", 1, true) then
    AP.itemMeta[id] = false
    return nil
  end
  local tipLines, retrieving = readItemTooltipLines(id, bag, slot, link)
  if retrieving then
    AP.itemMeta[id] = { uncached = true, ignore = true }
    return nil
  end
  local tipParts, useParts, hasUseTip = {}, {}, false
  if tipLines then
    if name == "" and tipLines[1] then name = tipLines[1]:lower() end
    for i = 2, #tipLines do
      local low = tipLines[i]:lower()
      tipParts[#tipParts + 1] = low
      local isQuote = low:sub(1, 1) == "\""
      if not isQuote and (low:find("use:", 1, true) or low:find("restores", 1, true)
        or low:find("while eating", 1, true) or low:find("while drinking", 1, true)
        or low:find("well fed", 1, true) or low:find("spend at least", 1, true)) then
        useParts[#useParts + 1] = low
        hasUseTip = true
      end
    end
  end
  local says = ""
  if spellID > 0 then
    local desc = try((type(C_Spell) == "table" and C_Spell.GetSpellDescription) or GetSpellDescription, spellID)
    if not hidden(desc) then says = str(desc):lower() end
  end
  local body = concat(tipParts, "\n")
  if says ~= "" then body = body ~= "" and (body .. "\n" .. says) or says end
  local useBody = concat(useParts, "\n")
  if says ~= "" then useBody = useBody ~= "" and (useBody .. "\n" .. says) or says end
  if useBody == "" then useBody = body end
  if body:find("alcoholic", 1, true) or body:find("drunk", 1, true) or body:find("inebriat", 1, true) or body:find("tipsy", 1, true) then
    AP.itemMeta[id] = false
    return nil
  end

  local restoreText = useBody:gsub("restores?%s+[%d,%.%%]+%s+%a+%s+per%s+5%s+sec[^%.]*", "")
    :gsub("restores?%s+[%d,%.%%]+%s+%a+%s+every%s+5%s+sec[^%.]*", "")
  local health, healthPct = parseRestoreStat(restoreText, "health")
  local mana, manaPct = parseRestoreStat(restoreText, "mana")

  local restoresHealth = health > 0 or healthPct > 0
    or restoreText:find("restores health", 1, true) ~= nil
    or restoreText:find("health over", 1, true) ~= nil
    or restoreText:find("while eating", 1, true) ~= nil
  local restoresMana = mana > 0 or manaPct > 0
    or restoreText:find("restores mana", 1, true) ~= nil
    or restoreText:find("mana over", 1, true) ~= nil
    or restoreText:find("while drinking", 1, true) ~= nil

  local isFood, isDrink = false, false
  if hasUseTip then
    isFood, isDrink = restoresHealth, restoresMana
    if not isFood and not isDrink then
      AP.itemMeta[id] = false
      return nil
    end
  else
    if COMBO_FOOD[name] or (restoresHealth and restoresMana) then
      isFood, isDrink = true, true
    elseif does == "drink" then
      isDrink = true
    elseif does == "food" or does == "refreshment" then
      isFood = true
    elseif isFoodClass then
      isFood = true
      for _, w in ipairs({ "water", "juice", "milk", "nectar", "dew", "drink", "tea", "smoothie" }) do
        if name:find(w, 1, true) then isFood, isDrink = false, true end
      end
    end
    if not isFood and not isDrink then
      if not tipLines and says == "" and safeNum(classID, -1) == 0 then
        AP.itemMeta[id] = { uncached = true, ignore = true }
      else
        AP.itemMeta[id] = false
      end
      return nil
    end
  end

  local buffs = false
  if not hasUseTip then
    buffs = BUFF_FOOD[name] and true or false
  end
  if not buffs and useBody ~= "" then
    for _, w in ipairs(BUFF_WORDS) do
      if useBody:find(w, 1, true) then buffs = true break end
    end
  end
  local conjured = (body:find("conjured item", 1, true) ~= nil) or (name:find("^conjured ") ~= nil)
  local bg
  if body:find("alterac valley", 1, true) then bg = "AV"
  elseif body:find("warsong gulch", 1, true) then bg = "WSG"
  elseif body:find("arathi basin", 1, true) then bg = "AB"
  elseif body:find("only usable in battleground", 1, true) or body:find("in battlegrounds", 1, true) then bg = true end

  local combo = (isFood and isDrink) or (COMBO_FOOD[name] and true or false)
  if combo then isFood, isDrink = true, true end
  local info = {
    kind = isFood and "food" or "drink",
    food = isFood, drink = isDrink, combo = combo,
    health = health, healthPct = healthPct,
    mana = mana, manaPct = manaPct,
    buffs = buffs, conjured = conjured, bg = bg,
    uncached = (not hasUseTip and says == ""),
  }
  AP.itemMeta[id] = info
  return info
end

-- "food" or "drink" for a carried thing that's plainly one (it = A.bagUseItems's: { name, itemId, useSpell }), and
-- whether it buffs too; nil for anything else (strong drink included).
function AP.foodKind(it)
  local info = AP.foodInfo(it)
  if not info then return nil end
  return info.kind, info.buffs, info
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
        else
          local cd, sec = AP.itemCooldownLeft(id, slotKey, def.bucket)
          e.steps[#e.steps + 1] = { id = id, cd = cd, secret = sec or nil, bg = def.bg, free = def.free }
        end
      end
    end
    if def.bg then
      if not AP.useBg(slotKey) then
        e.why = "BG off"
        e.steps = {}
      elseif not inBG or (type(def.bg) == "string" and map and map ~= def.bg) then
        e.why = "BG only"
        e.steps = {}
      end
    end
    if (slotKey == "food" or slotKey == "drink") and not def.custom and #e.steps > 0 then
      local info = AP.foodInfo({ itemId = e.steps[1].id, name = def.name })
      if info then
        e.info = info
        if info.buffs and AP.ignoreBuff(slotKey) then
          e.why = slotKey == "drink" and "Buff drink" or "Buff food"
          e.skippedBuff = true
          e.steps = {}
        elseif info.combo and AP.ignoreCombo(slotKey) then
          e.why = "Combo"
          e.steps = {}
        end
      end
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
local function orderStepsWeakest(steps)
  local bg, free, reg = {}, {}, {}
  for _, s in ipairs(steps) do
    if s.bg then bg[#bg + 1] = s
    elseif s.free then free[#free + 1] = s
    else reg[#reg + 1] = s end
  end
  local out = {}
  for _, grp in ipairs({ bg, free, reg }) do
    for i = #grp, 1, -1 do out[#out + 1] = grp[i] end
  end
  return out
end

local function bucketsOf(slotKey, entries)
  local out, byKey = {}, {}
  local weakest = AP.pickOrder(slotKey) == "weakest"
  local allowChain = slotKey ~= "utility" or AP.chainBucket(slotKey)
  for idx, e in ipairs(entries) do
    if e.enabled and e.available then
      local b = byKey[e.bucket]
      if not b then
        b = { key = e.bucket, chain = CHAINS[e.bucket] and allowChain or false, ready = {}, waiting = {}, maxCd = 0 }
        byKey[e.bucket] = b
        out[#out + 1] = b
      end
      for _, s in ipairs(e.steps) do
        s.entryIdx = idx
        if s.cd > 0 then
          if s.cd > b.maxCd then b.maxCd = s.cd end
          insert(b.waiting, s)
        else
          insert(b.ready, s)
        end
      end
    end
  end
  for _, b in ipairs(out) do
    -- In a shared-cooldown bucket, a real cooldown on any sibling propagates to secret-returned siblings.
    if CHAINS[b.key] and b.maxCd > 0 and #b.ready > 0 then
      local kept = {}
      for _, s in ipairs(b.ready) do
        if s.secret then
          s.cd = b.maxCd
          insert(b.waiting, s)
        else
          kept[#kept + 1] = s
        end
      end
      b.ready = kept
    end
    for _, s in ipairs(b.ready) do
      if not b.firstReadyAt or (s.entryIdx and s.entryIdx < b.firstReadyAt) then
        b.firstReadyAt = s.entryIdx
      end
    end
    if #b.ready > 0 then
      b.cd = 0
    else
      for _, s in ipairs(b.waiting) do b.cd = min(b.cd or s.cd, s.cd) end
      b.cd = b.cd or 0
    end
    if weakest and CHAINS[b.key] then
      b.ready = orderStepsWeakest(b.ready)
      b.waiting = orderStepsWeakest(b.waiting)
    end
    b.steps = b.ready
    for _, s in ipairs(b.waiting) do insert(b.steps, s) end
  end
  return out
end

-- Takes the highest-priority ready bucket (by its first ready item's list position); with none ready, the soonest.
local function take(buckets, soonest)
  local at, bestReadyAt
  for i, b in ipairs(buckets) do
    if b.cd <= 0 then
      local pos = b.firstReadyAt or i
      if not at or pos < bestReadyAt then
        at, bestReadyAt = i, pos
      end
    end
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
  return find(function(e) return e.enabled and e.def.core and e.bucket == want end)
    or find(function(e) return e.enabled and e.bucket == want end)
    or find(function(e) return e.enabled end)
    or find(function() return true end)
end














-- Cached classified bag food/drink items not already on the Food or Drink lists.
-- Scans bag slots directly (not only A.bagUseItems) so newly looted Food & Drink items whose
-- GetItemSpell/GetItemInfo hasn't hydrated yet are still inspected via live GetBagItem tooltips.
local function bagFoodItems()
  if AP.found then return AP.found end
  local out, listed = {}, {}
  AP.found = out
  for _, slotKey in ipairs({ "food", "drink" }) do
    for _, d in ipairs(ordered(slotKey)) do
      for _, id in ipairs(d.ids) do listed[id] = true end
    end
  end
  local getInstant = (type(C_Item) == "table" and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  local getSpell = (type(C_Item) == "table" and C_Item.GetItemSpell) or GetItemSpell
  local reqLoad = type(C_Item) == "table" and C_Item.RequestLoadItemDataByID or nil
  for i, loc in ipairs(scanBagSlots().list) do
    local id = loc.id
    if not listed[id] and not levelNeeded(id) then
      local _, _, _, _, _, classID, subclassID = try(getInstant, id)
      local isFoodClass = safeNum(classID, -1) == 0 and safeNum(subclassID, -1) == 5
      local useSpell
      if type(getSpell) == "function" then
        local sp = try(getSpell, id)
        if (hidden(sp) or str(sp) == "") and type(loc.link) == "string" and loc.link ~= "" then
          sp = try(getSpell, loc.link)
        end
        if not hidden(sp) and str(sp) ~= "" then useSpell = str(sp) end
      end
      if useSpell or isFoodClass then
        local nm, _, _, ilvl = x.itemInfo(id)
        if (hidden(nm) or str(nm) == "") and type(reqLoad) == "function" then
          pcall(reqLoad, id)
        end
        local name = (not hidden(nm) and str(nm) ~= "") and str(nm)
          or (type(loc.link) == "string" and loc.link:match("%[(.-)%]")) or ""
        local info = AP.foodInfo({
          itemId = id, name = name, useSpell = useSpell,
          bag = loc.bag, slot = loc.slot, link = loc.link,
        })
        if info then
          out[#out + 1] = {
            id = id, name = name, info = info, ilvl = safeNum(ilvl, 0),
            count = max(1, AP.itemCount(id)), idx = 10000 + i,
          }
        end
      end
    end
  end
  return out
end

local function effectiveRestore(kind, info, def)
  if info then
    local flat = kind == "drink" and info.mana or info.health
    local pct = kind == "drink" and info.manaPct or info.healthPct
    if pct and pct > 0 then
      local pool = kind == "drink"
        and safeNum(try(UnitPowerMax, "player", 0), 0)
        or safeNum(try(UnitHealthMax, "player"), 0)
      if pool <= 0 then pool = 2000 end
      local fromPct = pool * (pct / 100)
      if not flat or fromPct > flat then flat = fromPct end
    end
    if flat and flat > 0 then return flat end
  end
  return (def and def.restore) or 0
end

local function betterBagCand(a, b, order, prefConj)
  if a.bg ~= b.bg then return a.bg end
  if prefConj and a.conjured ~= b.conjured then return a.conjured end
  local bothHaveRestore = (a.restore or 0) > 0 and (b.restore or 0) > 0
  if order == "smallest" then
    if a.count ~= b.count then return a.count < b.count end
    if bothHaveRestore and a.restore ~= b.restore then return a.restore < b.restore end
    if a.ilvl ~= b.ilvl then return a.ilvl < b.ilvl end
  elseif order == "weakest" then
    if bothHaveRestore and a.restore ~= b.restore then return a.restore < b.restore end
    if a.ilvl ~= b.ilvl then return a.ilvl < b.ilvl end
    if a.count ~= b.count then return a.count < b.count end
  else
    if bothHaveRestore and a.restore ~= b.restore then return a.restore > b.restore end
    if a.ilvl ~= b.ilvl then return a.ilvl > b.ilvl end
  end
  return a.idx < b.idx
end

-- Food or Drink slot: ranks enabled carried items (plus bag-detected items when Find in bags is on) by tab options.
local function bagPlan(plan, entries)
  local slotKey, kind = plan.slot.key, plan.slot.bagKind
  local order = AP.pickOrder(slotKey)
  local prefConj = AP.preferConjured(slotKey)
  local ignBuff = AP.ignoreBuff(slotKey)
  local ignCombo = AP.ignoreCombo(slotKey)
  local inBG, map = AP.battleground()
  local sawBuff = false
  local listedCands = {}
  for idx, e in ipairs(entries) do
    if e.skippedBuff then sawBuff = true end
    if e.enabled and e.available then
      local st = e.steps[1]
      local _, _, _, ilvl = x.itemInfo(st.id)
      ilvl = safeNum(ilvl, 0)
      if ilvl <= 0 then ilvl = e.def.tier or 0 end
      local info = e.info
      local isConj = (e.def.conjured or (info and info.conjured)) and true or false
      local isBg = (e.def.bg or (info and info.bg)) and true or false
      listedCands[#listedCands + 1] = {
        step = st, ilvl = ilvl, restore = effectiveRestore(kind, info, e.def),
        conjured = isConj, bg = isBg,
        count = e.count > 0 and e.count or AP.itemCount(st.id), idx = idx,
      }
    end
  end
  local bagCands = {}
  if AP.autoDetect(slotKey) then
    for _, c in ipairs(bagFoodItems()) do
      local info = c.info
      if info[kind] then
        local bgOk = not info.bg or (inBG and (type(info.bg) ~= "string" or not map or map == info.bg))
        if bgOk then
          if info.combo and ignCombo then
            -- skipped by Ignore combo
          elseif info.buffs and ignBuff then
            sawBuff = true
          else
            bagCands[#bagCands + 1] = {
              step = { id = c.id, cd = 0, found = true }, ilvl = c.ilvl,
              restore = effectiveRestore(kind, info),
              conjured = info.conjured and true or false, bg = info.bg and true or false,
              count = c.count, idx = c.idx,
            }
          end
        end
      end
    end
  end
  local customOrder = #tableIn(cfgOf(slotKey), "order") > 0
  local best
  if customOrder and #listedCands > 0 then
    if order == "smallest" then
      for _, c in ipairs(listedCands) do
        if not best or c.count < best.count then best = c end
      end
    elseif order == "weakest" then
      best = listedCands[#listedCands]
    else
      best = listedCands[1]
    end
    for _, c in ipairs(bagCands) do
      if betterBagCand(c, best, order, prefConj) then best = c end
    end
  else
    for _, c in ipairs(listedCands) do
      if not best or betterBagCand(c, best, order, prefConj) then best = c end
    end
    for _, c in ipairs(bagCands) do
      if not best or betterBagCand(c, best, order, prefConj) then best = c end
    end
  end
  AP.skippedBuff[slotKey] = (not best and sawBuff and ignBuff) and true or false
  if best then plan.primary = { key = kind, steps = { best.step } }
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
  local buckets = bucketsOf(slotKey, entries)
  local swap = AP.swapOnCd(slotKey)
  if swap then
    for _, b in ipairs(buckets) do
      for _, s in ipairs(b.steps) do
        if s.cd > 0 then plan.soonest = min(plan.soonest or s.cd, s.cd) end
      end
    end
  end
  if swap then
    plan.primary = take(buckets, true)
    plan.secondary = take(buckets)
    plan.tertiary = take(buckets)
  else
    plan.primary = remove(buckets, 1)
    plan.secondary = remove(buckets, 1)
    plan.tertiary = remove(buckets, 1)
  end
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
  if not plan.slot.bagKind and not plan.slot.targeted and AP.combatOnly(plan.slot.key) then
    out[#out + 1] = "/stopmacro [nocombat]"
  end
  if not plan.slot.bagKind and AP.stopCast(plan.slot.key) then
    out[#out + 1] = "/stopcasting"
  end
  local function lines(bucket, n, conds)
    for i = 1, bucket and n or 0 do out[#out + 1] = useLine(bucket.steps[i], conds) end
  end
  if t then
    lines(t, n3, { "mod:" .. alt })
    out[#out + 1] = "/stopmacro [mod:" .. alt .. "]"
  end
  local backup = mod == "none" and { "btn:2" } or { "mod:" .. mod, "btn:2" }
  if plan.slot.targeted then
    local conds = {}
    if AP.mouseover() then conds[#conds + 1] = "@mouseover,help,nodead" end
    if not AP.selfOnly() then conds[#conds + 1] = "@target,help,nodead" end
    conds[#conds + 1] = "@player"
    lines(p, n1, conds)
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

-- Count-aware alternating sequence across two item cooldown buckets (e.g. Ruby, Pot, Citrine, Pot, Jade, Pot...)
-- so a single key alternates gems and potions live in combat via /castsequence without stalling on a spent stack.
local function weaveSteps(p, s, maxSteps)
  local function makePool(bucket)
    local pool = {}
    for _, st in ipairs(bucket.steps) do
      if st.id then
        pool[#pool + 1] = { step = st, rem = max(1, AP.itemCount(st.id)) }
      end
    end
    return pool
  end
  local function takeNext(pool)
    for _, entry in ipairs(pool) do
      if entry.rem > 0 then
        entry.rem = entry.rem - 1
        return entry.step
      end
    end
    return nil
  end
  local pPool, sPool = makePool(p), makePool(s)
  local seq = {}
  local limit = maxSteps or 10
  while #seq < limit do
    local a = takeNext(pPool)
    if a then seq[#seq + 1] = a end
    if #seq >= limit then break end
    local b = takeNext(sPool)
    if b then seq[#seq + 1] = b end
    if not a and not b then break end
  end
  return seq
end

local function cycleBodyWith(plan, seq, nSeq, n2, n3)
  local s, t = plan.secondary, plan.tertiary
  local mod = AP.modifier(plan.slot.key)
  local alt = thirdModifier(mod)
  -- Blank #showtooltip lets WoW update icon, stack count, and cooldown live in combat as /castsequence steps.
  local out = { "#showtooltip" }
  if AP.combatOnly(plan.slot.key) then
    out[#out + 1] = "/stopmacro [nocombat]"
  end
  if AP.stopCast(plan.slot.key) then
    out[#out + 1] = "/stopcasting"
  end
  local function lines(bucket, n, conds)
    for i = 1, bucket and n or 0 do out[#out + 1] = useLine(bucket.steps[i], conds) end
  end
  if t then
    lines(t, n3, { "mod:" .. alt })
    out[#out + 1] = "/stopmacro [mod:" .. alt .. "]"
  end
  local backup = mod == "none" and { "btn:2" } or { "mod:" .. mod, "btn:2" }
  if s and n2 > 0 then
    lines(s, n2, backup)
    out[#out + 1] = mod == "none" and "/stopmacro [btn:2]" or ("/stopmacro [mod:" .. mod .. "][btn:2]")
  end
  local parts = {}
  for i = 1, nSeq do parts[i] = nameOf(seq[i]) end
  out[#out + 1] = "/castsequence reset=combat " .. concat(parts, ", ")
  return concat(out, "\n")
end

-- The macro's text, at most 255 bytes: the whole plain chain, then as much of the others' as fits.
function AP.body(slotKey, plan)
  plan = plan or AP.plan(slotKey)
  if plan.fallback then return "#showtooltip " .. nameOf(plan.fallback) .. "\n/stopmacro" end
  if plan.slot.bagKind then
    local step = plan.primary.steps[1]
    local text = "#showtooltip " .. nameOf(step) .. "\n" .. useLine(step, {})
    if plan.slot.key == "food" and AP.stealthEat() and canStealthEat() then
      text = text .. "\n/cast [nocombat,nostealth] !Stealth"
    end
    return text
  end
  local function most(b) return b and (b.chain and #b.steps or 1) or 0 end
  local m1, m2, m3 = most(plan.primary), most(plan.secondary), most(plan.tertiary)
  if AP.cycleCds(slotKey) and AP.swapOnCd(slotKey)
    and plan.primary and plan.secondary
    and CHAINS[plan.primary.key] and CHAINS[plan.secondary.key] then
    local seq = weaveSteps(plan.primary, plan.secondary, 10)
    if #seq >= 2 then
      local nSeq, n2, n3 = #seq, min(1, m2), min(1, m3)
      while nSeq > 2 and #cycleBodyWith(plan, seq, nSeq, n2, n3) > AP.LIMIT do nSeq = nSeq - 1 end
      if #cycleBodyWith(plan, seq, nSeq, n2, n3) <= AP.LIMIT then
        local floorSeq = min(#seq, 8)
        while n2 < m2 do
          if #cycleBodyWith(plan, seq, nSeq, n2 + 1, n3) <= AP.LIMIT then
            n2 = n2 + 1
          elseif nSeq > floorSeq and #cycleBodyWith(plan, seq, floorSeq, n2 + 1, n3) <= AP.LIMIT then
            n2 = n2 + 1
            while nSeq > floorSeq and #cycleBodyWith(plan, seq, nSeq, n2, n3) > AP.LIMIT do nSeq = nSeq - 1 end
          else
            break
          end
        end
        while n3 < m3 and #cycleBodyWith(plan, seq, nSeq, n2, n3 + 1) <= AP.LIMIT do n3 = n3 + 1 end
        return cycleBodyWith(plan, seq, nSeq, n2, n3)
      end
    end
  end
  local function fits(a, b, c, short) return #bodyWith(plan, a, b, c, short) <= AP.LIMIT end
  local function pack(short)
    local a, b, c = m1, min(1, m2), min(1, m3)
    while a > 1 and not fits(a, b, c, short) do a = a - 1 end
    while b < m2 and fits(a, b + 1, c, short) do b = b + 1 end
    while c < m3 and fits(a, b, c + 1, short) do c = c + 1 end
    return a, b, c
  end
  local a, b, c = pack(false)
  if plan.secondary and (a < m1 or b < m2 or c < m3) then
    local sa, sb, sc = pack(true)
    if sa > a or (sa == a and (sb + sc) > (b + c)) then return bodyWith(plan, sa, sb, sc, true) end
  end
  return bodyWith(plan, a, b, c, false)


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
  AP.found, AP.bagSlots, AP.message = nil, nil, nil
  clearUncachedMeta()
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

function AP.setMouseover(on)
  cfgOf("bandage", true).mouseover = on and true or nil
  changed()
end

function AP.setAutoDetect(on, slotKey)
  cfgOf(slotKey or AP.tab, true).autoDetectBag = on and true or false
  changed()
end

function AP.setPickOrder(slotKey, mode)
  local modes, ok = AP.orderModes(slotKey), false
  for _, m in ipairs(modes or NONE) do ok = ok or m == mode end
  cfgOf(slotKey, true).pickOrder = (ok and mode ~= "best") and mode or nil
  changed()
end

function AP.setSwapOnCd(slotKey, on)
  local c = cfgOf(slotKey, true)
  if on then c.swapOnCd = nil else c.swapOnCd = false end
  changed()
end

function AP.setCycleCds(slotKey, on)
  local c = cfgOf(slotKey, true)
  local defOn = (slotKey == "mana")
  local val = on and true or false
  if val == defOn then c.cycle = nil else c.cycle = val end
  changed()
end

function AP.setStopCast(slotKey, on)
  cfgOf(slotKey, true).stopCast = on and true or nil
  changed()
end

function AP.setCombatOnly(slotKey, on)
  cfgOf(slotKey, true).combatOnly = on and true or nil
  changed()
end

function AP.setUseBg(slotKey, on)
  local c = cfgOf(slotKey, true)
  if on then c.useBg = nil else c.useBg = false end
  changed()
end

function AP.setChainBucket(slotKey, on)
  local c = cfgOf(slotKey, true)
  if on then c.chain = nil else c.chain = false end
  changed()
end

function AP.setIgnoreBuff(slotKey, on)
  local c = cfgOf(slotKey or AP.tab, true)
  if on then c.ignoreBuff = nil else c.ignoreBuff = false end
  changed()
end

function AP.setPreferConjured(slotKey, on)
  local c = cfgOf(slotKey or AP.tab, true)
  if on then c.preferConjured = nil else c.preferConjured = false end
  changed()
end

function AP.setIgnoreCombo(slotKey, on)
  cfgOf(slotKey or AP.tab, true).ignoreCombo = on and true or nil
  changed()
end

function AP.setStealthEat(on)
  cfgOf("food", true).stealthEat = on and true or nil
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
local W, PAD, ROW_H, ROWS, PICK_ROWS, PICK_W = 476, 10, 26, 8, 10, 256
local INNER = W - 2 * PAD
local RIM_ON, RIM_OFF = { 0.72, 0.56, 0.28, 0.92 }, { 0.38, 0.36, 0.34, 0.85 }
local HOVER_FILL = { 0.66, 0.48, 0.15, 0.24, to = { 0.30, 0.22, 0.07, 0.06 }, across = true }
local GOLD, WHITE, READY, DIM = { 1, 0.82, 0 }, { 1, 1, 1 }, { 0.56, 0.92, 0.60 }, { 0.64, 0.61, 0.56 }
local MACRO_LINES = 5 -- of the macro that its box shows

AP.tab, AP.offset, AP.pickOffset = "heal", 0, 0
AP.tabs, AP.cells, AP.rows, AP.pickRows, AP.shown, AP.picks = {}, {}, {}, {}, {}, {}

local function cap(s) return (s:gsub("^%l", string.upper)) end
local function modLabel(mod) return mod == "none" and "R-Click" or cap(mod) end
local ORDER_LABELS = { best = "Best", weakest = "Weakest", smallest = "Smallest" }
local function orderLabel(mode) return ORDER_LABELS[mode] or "Best" end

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
  if slot.bagKind and AP.skippedBuff[slot.key] then
    return "Skipped buff " .. slot.bagKind .. " in bags (untick Ignore buff "
      .. (slot.bagKind == "drink" and "drinks" or "food") .. " to use it)."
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
  if e.why then
    if e.why == "BG only" then out[#out + 1] = "Only in the battleground it's for."
    elseif e.why == "BG off" then out[#out + 1] = "Skipped while Use BG items is off."
    elseif e.why == "Buff food" or e.why == "Buff drink" then out[#out + 1] = "Skipped while Ignore buff " .. (AP.tab == "drink" and "drinks" or "food") .. " is on."
    elseif e.why == "Combo" then out[#out + 1] = "Restores health and mana; skipped while Ignore combo is on."
    else out[#out + 1] = e.why .. " to use it." end
  end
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
    ui.tip(r, function() return r.item and r.item.name end, function()
      if not r.item then return nil end
      local line = "On use: " .. str(r.item.useSpell)
      local info = AP.foodInfo(r.item)
      if info then
        local tags = {}
        if info.conjured then tags[#tags + 1] = "Conjured" end
        if info.combo then tags[#tags + 1] = "Food + Drink" end
        if info.buffs then tags[#tags + 1] = info.drink and not info.food and "Buff drink" or "Buff food" end
        if #tags > 0 then line = line .. "\n" .. concat(tags, " | ") end
      end
      return line
    end)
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
  local win = ui.makeChrome("AutoPots", "Auto-Potions", W, 544)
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
  AP.card:SetSize(INNER, 116)
  ui.panel(AP.card, ui.LOOK.detail, 0)
  AP.cardDiv = AP.card:CreateTexture(nil, "BORDER")
  AP.cardDiv:SetPoint("TOPLEFT", AP.card, "TOPLEFT", 6, -84)
  AP.cardDiv:SetPoint("TOPRIGHT", AP.card, "TOPRIGHT", -6, -84)
  AP.cardDiv:SetHeight(1)
  AP.cardDiv:SetColorTexture(0.54, 0.45, 0.28, 0.22)
  for i = 1, 3 do makeCell(i) end
  AP.putBtn = ui.button(AP.card, 6, -58, 92, "Put on Bar", function()
    local ok, why = AP.putOnBar(AP.tab)
    AP.draw()
    say(ok and SLOT_BY_KEY[AP.tab].macro .. " is on your cursor: drop it on a bar." or cap(why))
  end, "Makes the macro, or finds the one made before, and picks it up to drop on an action bar.")
  AP.scopeBtn = ui.button(AP.card, 104, -58, 92, "", function()
    AP.setScope(AP.scope() == "char" and "acct" or "char")
    AP.draw()
  end)
  ui.tip(AP.scopeBtn, "Where a new macro goes", "This character's macros (18), or the account's (120) when those are full.")
  AP.modBtn = ui.button(AP.card, 202, -58, 122, "", function()
    AP.setModifier(AP.tab, nextOf(MODIFIERS, AP.modifier(AP.tab)) or MODIFIERS[1])
  end)
  ui.tip(AP.modBtn, "Backup key", "Hold it, or right-click, for the next best thing on another cooldown. Pick R-Click if this macro is bound to Shift/Alt/Ctrl+key.")
  AP.orderBtn = ui.button(AP.card, 330, -58, 120, "", function()
    local modes = AP.orderModes(AP.tab)
    if modes then AP.setPickOrder(AP.tab, nextOf(modes, AP.pickOrder(AP.tab)) or modes[1]) end
  end)
  ui.tip(AP.orderBtn, "Item priority order", function()
    if AP.tab == "food" or AP.tab == "drink" then
      return "Best: highest level first.\nWeakest: lowest level first to burn old stacks.\nSmallest: smallest stack first to free bag slots."
    end
    return "Best: strongest item first within each group.\nWeakest: lowest tier first within each group (keeps free stones/gems ahead of potions & runes)."
  end)
  AP.selfCheck = ui.check(AP.card, 330, -57, "Self only", function(on) AP.setSelfOnly(on) end,
    "Always bandage yourself. Off: a friend you're targeting first.")
  AP.autoCheck = ui.check(AP.card, 330, -57, "Find in bags", function(on) AP.setAutoDetect(on, AP.tab) end,
    "Automatically finds matching items in your bags beyond the list below.")

  AP.swapCheck = ui.check(AP.card, 6, -85, "Swap on CD", function(on) AP.setSwapOnCd(AP.tab, on) end,
    "When the top cooldown group is cooling down, promote the next ready group to plain Press. Off: keep each group locked to its own key.")
  AP.cycleCheck = ui.check(AP.card, 6, -85, "Cycle CDs", function(on) AP.setCycleCds(AP.tab, on) end,
    "Alternates your cooldown groups live in combat via /castsequence (e.g. Mana Ruby -> Mana Potion -> Mana Citrine -> Mana Potion) so the button updates mid-fight without holding Shift.")
  AP.stopCastCheck = ui.check(AP.card, 6, -85, "Stop cast", function(on) AP.setStopCast(AP.tab, on) end,
    "Adds /stopcasting so pressing the macro cancels your current spell cast immediately.")
  AP.combatOnlyCheck = ui.check(AP.card, 6, -85, "Combat only", function(on) AP.setCombatOnly(AP.tab, on) end,
    "Adds /stopmacro [nocombat] so you can't accidentally burn a consumable out of combat.")
  AP.useBgCheck = ui.check(AP.card, 6, -85, "BG items", function(on) AP.setUseBg(AP.tab, on) end,
    "Use Battleground draughts/bandages automatically in their battleground. Off: save them and use regular items only.")
  AP.chainCheck = ui.check(AP.card, 6, -85, "Chain potions", function(on) AP.setChainBucket(AP.tab, on) end,
    "Fall through to the next ticked utility potion if your top stack runs out mid-combat. Off: use only the top utility potion.")
  AP.mouseoverCheck = ui.check(AP.card, 6, -85, "Mouseover", function(on) AP.setMouseover(on) end,
    "Bandage a friendly mouseover unit first ([@mouseover,help,nodead]) before your target or yourself.")
  AP.ignoreBuffCheck = ui.check(AP.card, 6, -85, "Ignore buff food", function(on) AP.setIgnoreBuff(AP.tab, on) end,
    "Skip food or drinks that grant Well Fed, stat buffs, or special effects. Untick to allow buff items in Find in bags.")
  AP.preferConjCheck = ui.check(AP.card, 6, -85, "Prefer conjured", function(on) AP.setPreferConjured(AP.tab, on) end,
    "Use free conjured food/water before paid items even if another item is higher level. Off: pick purely by Order.")
  AP.ignoreComboCheck = ui.check(AP.card, 6, -85, "Ignore combo", function(on) AP.setIgnoreCombo(AP.tab, on) end,
    "Skip food+drink items that restore both health and mana (like Enriched Manna Biscuit) so you save them.")
  AP.stealthEatCheck = ui.check(AP.card, 6, -85, "Stealth", function(on) AP.setStealthEat(on) end,
    "Rogue: eat and enter Stealth on the same press (/use food, then /cast [nocombat,nostealth] !Stealth). Eating doesn't trigger the GCD, and [nostealth] skips casting Stealth if you're already stealthed.")
  AP.optChecks = {
    AP.swapCheck, AP.cycleCheck, AP.mouseoverCheck, AP.stopCastCheck, AP.combatOnlyCheck, AP.useBgCheck,
    AP.chainCheck, AP.ignoreBuffCheck, AP.preferConjCheck, AP.ignoreComboCheck, AP.stealthEatCheck,
  }

  AP.showAllCheck = ui.check(pg, PAD - 2, -180, "Show all", function(on)
    AP.db().showAll = on or nil
    AP.offset = 0
    AP.draw()
  end, "Lists what you aren't carrying too, to set up ahead.")
  AP.addBtn = ui.button(pg, W - PAD - 130, -181, 130, "+ Add from Bags", function()
    if not dropHere() then AP.togglePicker() end
  end)
  ui.tip(AP.addBtn, "Add from Bags", "Any usable item in your bags. You can also drop one here.")
  AP.addBtn:SetScript("OnReceiveDrag", dropHere)

  AP.list = newFrame("Frame", nil, pg)
  AP.list:SetPoint("TOPLEFT", pg, "TOPLEFT", PAD, -208)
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
  AP.macroBox:SetPoint("TOPLEFT", pg, "TOPLEFT", PAD, -430)
  AP.macroBox:SetSize(INNER, 76)
  ui.panel(AP.macroBox, ui.LOOK.list, 0)
  AP.macroBox:EnableMouse(true)
  AP.macroText = text(AP.macroBox, nil, ui.LOOK.footer)
  AP.macroText:SetPoint("TOPLEFT", AP.macroBox, "TOPLEFT", 8, -5)
  AP.macroText:SetWidth(INNER - 16)
  ui.tip(AP.macroBox, function() return SLOT_BY_KEY[AP.tab].macro end, function() return AP.fullBody end)

  AP.resetBtn = ui.button(pg, W - PAD - 90, -512, 90, "Reset tab", function()
    AP.offset = 0
    AP.resetSlot(AP.tab)
    say(SLOT_BY_KEY[AP.tab].label .. " is back to its defaults.")
  end, "This tab's defaults again: its order, its ticks and its keys. Items you added go.")
  AP.counter = text(pg, nil, ui.LOOK.footer)
  AP.counter:SetJustifyH("RIGHT")
  AP.counter:SetWidth(60)
  AP.counter:SetPoint("RIGHT", AP.resetBtn, "LEFT", -8, 0)
  AP.statusText = text(pg, nil, ui.LOOK.footer)
  AP.statusText:SetPoint("LEFT", pg, "TOPLEFT", PAD + 2, -523)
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
  local hasBackup = not (slot.targeted or slot.bagKind)
  local hasOrder = AP.orderModes(slot.key) ~= nil
  show(AP.modBtn, hasBackup)
  show(AP.orderBtn, hasOrder)
  if hasOrder then
    setLabel(AP.orderBtn, "Order: " .. orderLabel(AP.pickOrder(slot.key)))
    AP.orderBtn:ClearAllPoints()
    AP.orderBtn:SetPoint("TOPLEFT", AP.card, "TOPLEFT", hasBackup and 330 or 202, -58)
  end
  show(AP.selfCheck, slot.targeted)
  AP.selfCheck:SetChecked(AP.selfOnly())
  show(AP.autoCheck, slot.bagKind ~= nil)
  AP.autoCheck:SetChecked(AP.autoDetect(slot.key))

  local isCombat = hasBackup
  local isCycleTab = slot.key == "heal" or slot.key == "mana"
  local isBgTab = slot.key == "heal" or slot.key == "mana" or slot.key == "bandage"
  local isBag = slot.bagKind ~= nil
  local isUtil = slot.key == "utility"
  local visOpts = {
    { AP.swapCheck,        isCombat,              AP.swapOnCd(slot.key) },
    { AP.cycleCheck,       isCycleTab,            AP.cycleCds(slot.key) },
    { AP.mouseoverCheck,   slot.targeted == true, AP.mouseover() },
    { AP.stopCastCheck,    not isBag,             AP.stopCast(slot.key) },
    { AP.combatOnlyCheck,  isCombat,              AP.combatOnly(slot.key) },
    { AP.useBgCheck,       isBgTab,               AP.useBg(slot.key) },
    { AP.chainCheck,       isUtil,                AP.chainBucket(slot.key) },
    { AP.ignoreBuffCheck,  isBag,                 AP.ignoreBuff(slot.key), slot.key == "drink" and "Ignore buff drinks" or "Ignore buff food" },
    { AP.preferConjCheck,  isBag,                 AP.preferConjured(slot.key) },
    { AP.ignoreComboCheck, isBag,                 AP.ignoreCombo(slot.key) },
    { AP.stealthEatCheck,  slot.key == "food" and canStealthEat(), AP.stealthEat() },
  }
  local shownCnt = 0
  for _, opt in ipairs(visOpts) do if opt[2] then shownCnt = shownCnt + 1 end end
  local gap = shownCnt >= 5 and 6 or (shownCnt >= 4 and 9 or 12)
  local ox = 6
  for _, opt in ipairs(visOpts) do
    local cb, on, val, lbl = opt[1], opt[2], opt[3], opt[4]
    show(cb, on)
    if on then
      if lbl and cb.label then cb.label:SetText(lbl) end
      cb:SetChecked(val and true or false)
      cb:ClearAllPoints()
      cb:SetPoint("TOPLEFT", AP.card, "TOPLEFT", ox, -87)
      local lw = num(try(cb.label and cb.label.GetStringWidth, cb.label), 60)
      try(cb.SetHitRectInsets, cb, 0, -(lw + 4), 0, 0)
      ox = ox + 24 + 2 + floor(lw + 0.99) + gap
    end
  end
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
  AP.found, AP.bagSlots, AP.message = nil, nil, nil
  clearUncachedMeta()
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
    .. " swapOnCd=" .. (AP.swapOnCd(slotKey) and "on" or "off")
    .. " bound=" .. (AP.boundKey(slotKey) or "none")
    .. " combat=" .. (inCombat() and "yes" or "no")
    .. " dirty=" .. (AP.dirty and "yes" or "no")
    .. " lastCast=" .. tostring(AP.lastCastId or "none"))
  print_("  Macro: " .. (curBody or "not created"))
  if slot.bagKind then
    local kind = slot.bagKind
    print_("  Options: order=" .. AP.pickOrder(slotKey)
      .. " findBags=" .. (AP.autoDetect(slotKey) and "on" or "off")
      .. " ignoreBuff=" .. (AP.ignoreBuff(slotKey) and "on" or "off")
      .. " prefConj=" .. (AP.preferConjured(slotKey) and "on" or "off")
      .. " ignoreCombo=" .. (AP.ignoreCombo(slotKey) and "on" or "off"))
    AP.found, AP.bagSlots = nil, nil
    local shownAny = false
    for _, e in ipairs(AP.entries(slotKey)) do
      if not e.spell and e.count > 0 then
        shownAny = true
        local id = e.def.ids[1]
        local _, _, _, ilvl = x.itemInfo(id)
        local r = floor(effectiveRestore(kind, e.info, e.def) + 0.5)
        local flags = {}
        if e.info and e.info.buffs then flags[#flags + 1] = "buff" end
        if e.def.conjured or (e.info and e.info.conjured) then flags[#flags + 1] = "conj" end
        if e.info and e.info.combo then flags[#flags + 1] = "combo" end
        if e.why then flags[#flags + 1] = e.why end
        if not e.enabled then flags[#flags + 1] = "off" end
        print_("  [list] " .. e.name .. "(" .. id .. ") x" .. e.count
          .. " restore=" .. r .. " ilvl=" .. safeNum(ilvl, e.def.tier or 0)
          .. (#flags > 0 and (" [" .. concat(flags, ",") .. "]") or ""))
      end
    end
    for _, c in ipairs(bagFoodItems()) do
      if c.info and c.info[kind] then
        shownAny = true
        local r = floor(effectiveRestore(kind, c.info) + 0.5)
        local flags = {}
        if c.info.buffs then flags[#flags + 1] = "buff" end
        if c.info.conjured then flags[#flags + 1] = "conj" end
        if c.info.combo then flags[#flags + 1] = "combo" end
        if c.info.bg then flags[#flags + 1] = "bg:" .. tostring(c.info.bg) end
        if c.info.uncached then flags[#flags + 1] = "uncached" end
        print_("  [bag] " .. (c.name ~= "" and c.name or ("Item " .. c.id)) .. "(" .. c.id .. ") x" .. c.count
          .. " restore=" .. r .. " ilvl=" .. c.ilvl
          .. (#flags > 0 and (" [" .. concat(flags, ",") .. "]") or ""))
      end
    end
    if not shownAny then print_("  No carried items in " .. slot.label .. ".") end
    return
  end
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

-- Classic / TBC / Forever consumable use spell IDs for cast-tracked fallback when GetItemCooldown returns secret values.
local KNOWN_ITEM_SPELLS = {
  [5405]  = { key = "mana:conjured", dur = 120 }, -- Replenish Mana (Mana Agate)
  [5406]  = { key = "mana:conjured", dur = 120 }, -- Replenish Mana (Mana Jade alt)
  [10052] = { key = "mana:conjured", dur = 120 }, -- Replenish Mana (Mana Jade / Citrine)
  [10057] = { key = "mana:conjured", dur = 120 }, -- Replenish Mana (Mana Citrine / Ruby)
  [10058] = { key = "mana:conjured", dur = 120 }, -- Replenish Mana (Mana Ruby)
  [10059] = { key = "mana:conjured", dur = 120 }, -- Replenish Mana (higher rank)
  [27103] = { key = "mana:conjured", dur = 120 }, -- Replenish Mana (Mana Emerald)
  [16666] = { key = "mana:conjured", dur = 120 }, -- Demonic Rune
  [27869] = { key = "mana:conjured", dur = 120 }, -- Dark Rune
  [6262]  = { key = "heal:conjured", dur = 120 }, -- Minor Healthstone
  [6263]  = { key = "heal:conjured", dur = 120 }, -- Lesser Healthstone
  [5720]  = { key = "heal:conjured", dur = 120 }, -- Healthstone
  [5723]  = { key = "heal:conjured", dur = 120 }, -- Greater Healthstone
  [11732] = { key = "heal:conjured", dur = 120 }, -- Major Healthstone
  [23468] = { key = "heal:conjured", dur = 120 }, -- Minor Healthstone (talented)
  [23469] = { key = "heal:conjured", dur = 120 },
  [23470] = { key = "heal:conjured", dur = 120 },
  [23471] = { key = "heal:conjured", dur = 120 },
  [23472] = { key = "heal:conjured", dur = 120 },
  [23473] = { key = "heal:conjured", dur = 120 },
  [23474] = { key = "heal:conjured", dur = 120 },
  [23475] = { key = "heal:conjured", dur = 120 },
  [23476] = { key = "heal:conjured", dur = 120 },
  [23477] = { key = "heal:conjured", dur = 120 },
  [16667] = { key = "heal:conjured", dur = 120 }, -- Whipper Root Tuber
  [16668] = { key = "mana:conjured", dur = 120, also = "heal:conjured" }, -- Night Dragon's Breath
}

local function spellNameById(sid)
  if type(C_Spell) == "table" and type(C_Spell.GetSpellInfo) == "function" then
    local info = try(C_Spell.GetSpellInfo, sid)
    if type(info) == "table" and not hidden(info) and not hidden(info.name) then
      local nm = str(info.name)
      if nm ~= "" then return nm end
    end
  end
  if type(GetSpellInfo) == "function" then
    local nm = try(GetSpellInfo, sid)
    if not hidden(nm) then
      nm = str(nm)
      if nm ~= "" then return nm end
    end
  end
  return nil
end

local function matchItemSpell(sid)
  local hit = KNOWN_ITEM_SPELLS[sid]
  if hit then return hit end
  local getSpell = (type(C_Item) == "table" and C_Item.GetItemSpell) or GetItemSpell
  if type(getSpell) == "function" then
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
  end
  local nm = spellNameById(sid)
  if nm then
    local low = nm:lower()
    if low == "replenish mana" or low == "demonic rune" or low == "dark rune" then
      return { key = "mana:conjured", dur = 120 }
    end
    if low:find("healthstone", 1, true)
      and not low:find("create", 1, true)
      and not low:find("conjure", 1, true)
      and not low:find("ritual", 1, true) then
      return { key = "heal:conjured", dur = 120 }
    end
  end
  return nil
end

-- Probes a consumed item AND all remaining carried items in its shared cooldown bucket.
-- Consuming a unique 1-stack gem (like Mana Ruby) removes it from bags so probing only the
-- consumed item returns non-secret (0,0,1) while remaining gems in bags return secret!
local function probeBucketCooldown(slotKey, bucket, extraId)
  local best, sawSec = 0, false
  if extraId then
    local l, s = probeItemCooldown(extraId)
    if l > best then best = l end
    if s then sawSec = true end
  end
  local getCount = (type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount
  if slotKey and bucket then
    local slot = SLOT_BY_KEY[slotKey]
    if slot and not slot.bagKind then
      for _, d in ipairs(ordered(slotKey)) do
        if not d.spell and d.bucket == bucket then
          for _, id in ipairs(d.ids) do
            if id ~= extraId then
              local cnt = type(getCount) == "function" and safeNum(try(getCount, id), 0) or 0
              if cnt > 0 then
                local l, s = probeItemCooldown(id)
                if l > best then best = l end
                if s then sawSec = true end
              end
            end
          end
        end
      end
    end
  end
  return best, sawSec
end

local function recordCastSpell(spellID)
  local now = safeNum(try(GetTime), 0)
  local isSec = hidden(spellID)
  AP.lastCastId = isSec and "secret" or safeNum(spellID, 0)
  if not isSec then
    local sid = safeNum(spellID, 0)
    if sid > 0 then
      local hit = matchItemSpell(sid)
      if hit and hit.key then
        AP.castCdUntil[hit.key] = now + hit.dur
        if hit.also then AP.castCdUntil[hit.also] = now + hit.dur end
        AP.lastDrop = nil
        return
      end
    end
  end
  AP.lastCastAt, AP.lastCastSecret = now, isSec
  if AP.lastDrop and (now - AP.lastDrop.at) <= 1.5 then
    local drop = AP.lastDrop
    local stillLower = not drop.id or AP.itemCount(drop.id) < (drop.prev or 1)
    if stillLower then
      local allow = isSec
      if not allow then
        local _, sawSec = probeBucketCooldown(drop.slotKey, drop.bucket, drop.id)
        allow = sawSec
      end
      if allow then AP.castCdUntil[drop.key] = now + drop.dur end
    end
    AP.lastDrop = nil
  end
end





local function detectCastConsumption()
  local now = safeNum(try(GetTime), 0)
  local recentCast = AP.lastCastAt and AP.lastCastAt > 0 and (now - AP.lastCastAt) <= 1.5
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
                  local allow = recentCast and AP.lastCastSecret
                  if recentCast and not allow then
                    local _, sawSec = probeBucketCooldown(slot.key, d.bucket, id)
                    allow = sawSec
                  end
                  if allow then AP.castCdUntil[k] = now + dur
                  else AP.lastDrop = { key = k, slotKey = slot.key, bucket = d.bucket, dur = dur, at = now, id = id, prev = prev } end
                elseif cur and cur > prev and AP.lastDrop and AP.lastDrop.key == k then
                  AP.lastDrop = nil
                end
                if cur ~= nil then AP.lastCount[id] = cur end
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
  PLAYER_LEVEL_UP = true,
}

-- A single debounced follow-up check so items/cooldowns (e.g. freshly looted food or a conjured Mana Gem)
-- that settle a tick after the event still flip the macro and panel cleanly.
local function settleSoon()
  if AP.settleWaiting then return end
  AP.settleWaiting = true
  ns.after(0.3, function()
    AP.settleWaiting = false
    AP.found, AP.bagSlots = nil, nil
    clearUncachedMeta()
    AP.refresh()
    AP.drawSoon()
  end)
end

function AP.onPlayerCast(arg1, arg2, arg3)
  recordCastSpell(arg3)
  -- Detect consumption BEFORE AP.refresh() overwrites AP.lastCount when cast arrives before BAG_UPDATE.
  detectCastConsumption()
  AP.found, AP.bagSlots = nil, nil
  AP.refresh()
  AP.drawSoon()
  settleSoon()
end

function AP.event(event, arg1, arg2, arg3)
  if event == "UNIT_SPELLCAST_SUCCEEDED" then
    if hidden(arg1) or arg1 ~= "player" then return end
    return AP.onPlayerCast(arg1, arg2, arg3)
  end
  if event == "TOOLTIP_DATA_UPDATE" then
    if not hasUncachedMeta() then return end
    clearUncachedMeta()
    AP.found, AP.bagSlots = nil, nil
    settleSoon()
    return
  end
  if BAG_EVENTS[event] or COOLDOWN_EVENTS[event] then detectCastConsumption() end
  if SPELL_EVENTS[event] then AP.spellKnown = {} end
  if event == "GET_ITEM_INFO_RECEIVED" then
    local id = safeNum(arg1, 0)
    if id > 0 and AP.itemMeta[id] ~= nil then AP.itemMeta[id] = nil end
  end
  if not COOLDOWN_EVENTS[event] then AP.found, AP.bagSlots = nil, nil end
  AP.refresh()
  AP.drawSoon()
  if SETTLE_EVENTS[event] then settleSoon() end
  if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
    -- the bags' items and the spells may still be loading
    ns.after(1, function()
      AP.spellKnown, AP.found, AP.bagSlots = {}, nil, nil
      clearUncachedMeta()
      AP.refresh()
      AP.drawSoon()
    end)
  end
end

local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "BAG_UPDATE", "BAG_UPDATE_DELAYED",
    "BAG_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN", "PLAYER_REGEN_ENABLED", "ZONE_CHANGED_NEW_AREA",
    "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "GET_ITEM_INFO_RECEIVED", "TOOLTIP_DATA_UPDATE",
    "PLAYER_LEVEL_UP", "UNIT_SPELLCAST_SUCCEEDED", "ACTIONBAR_SLOT_CHANGED", "UPDATE_BINDINGS" }) do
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
