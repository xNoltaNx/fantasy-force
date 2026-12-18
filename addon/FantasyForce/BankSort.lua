-- FantasyForce BankSort: one logical order for the guild bank, so it's easy to read, and a Sort that moves the bank
-- alt's real bags and bank into it.
--   The order: trade goods by profession (herbs, metal and stone, cloth, leather, enchanting, cooking, elemental, the
--              rest), consumables by kind (flasks, elixirs, potions, food and drink, bandages, stones and oils, scrolls,
--              the rest), gear (weapons, then armour in the character sheet's slot order), recipes by profession,
--              bags, quest items and keys, other, and grey junk last. Within a group: by item (A to Z), then the
--              higher quality, then the bigger stack. From the item's class and subclass (GetItemInfoInstant), else
--              from what the addon knows (who gathers, makes and uses it: TitheData.lua), else its name.
--              ns.bankSort.groupOf and ns.bankSort.less; the guild window's Bank tab folds its items the same way.
-- Nothing of the game's is written to or hooked. Plain Lua 5.1; API calls are guarded.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx then return end
local x = ns.ffx
local try, str = ns.try, ns.str
local num, itemName = x.num, x.itemName
local type, pairs, ipairs, tostring, tonumber = type, pairs, ipairs, tostring, tonumber

local BS = {}
ns.bankSort = BS

-- ------------------------------------------------------------------ groups --
-- The groups in their order: { key, label }; each gets its rank (its place) as it's listed.
BS.GROUPS = {}
local byKey, byLabel = {}, {}
local function group(key, label)
  local g = { key = key, label = label, rank = #BS.GROUPS + 1 }
  BS.GROUPS[#BS.GROUPS + 1] = g
  byKey[key], byLabel[label] = g, g
  return g
end

-- A group's place by its label (the Bank tab's headers); anything else after them all.
function BS.rankOf(label)
  local g = byLabel[label]
  return g and g.rank or #BS.GROUPS + 1
end
for _, g in ipairs({
  -- trade goods, by profession
  { "herbs", "Herbs" }, { "metal", "Metal and stone" }, { "cloth", "Cloth" }, { "leather", "Leather" },
  { "enchanting", "Enchanting" }, { "cooking", "Cooking" }, { "elemental", "Elemental" }, { "tradegoods", "Other trade goods" },
  -- consumables, by kind
  { "flasks", "Flasks" }, { "elixirs", "Elixirs" }, { "potions", "Potions" }, { "food", "Food and drink" },
  { "bandages", "Bandages" }, { "stones", "Stones and oils" }, { "scrolls", "Scrolls" }, { "consumables", "Other consumables" },
  -- gear: weapons, then armour by slot, as the character sheet has them
  { "weapons", "Weapons" }, { "head", "Head" }, { "neck", "Neck" }, { "shoulder", "Shoulders" }, { "back", "Cloaks" },
  { "chest", "Chest" }, { "shirt", "Shirts" }, { "tabard", "Tabards" }, { "wrist", "Wrists" }, { "hands", "Hands" },
  { "waist", "Waist" }, { "legs", "Legs" }, { "feet", "Feet" }, { "finger", "Rings" }, { "trinket", "Trinkets" },
  { "offhand", "Off-hands" }, { "shield", "Shields" }, { "relic", "Relics" }, { "gear", "Other gear" },
  -- recipes, by profession
  { "r:Alchemy", "Alchemy recipes" }, { "r:Blacksmithing", "Blacksmithing recipes" }, { "r:Cooking", "Cooking recipes" },
  { "r:Enchanting", "Enchanting recipes" }, { "r:Engineering", "Engineering recipes" }, { "r:First Aid", "First Aid recipes" },
  { "r:Fishing", "Fishing recipes" }, { "r:Jewelcrafting", "Jewelcrafting recipes" },
  { "r:Leatherworking", "Leatherworking recipes" }, { "r:Tailoring", "Tailoring recipes" }, { "recipes", "Other recipes" },
  -- the rest
  { "bags", "Bags" }, { "quest", "Quest items and keys" }, { "other", "Other" }, { "junk", "Junk" },
}) do group(g[1], g[2]) end

-- Item classes and subclasses (Enum.ItemClass and its subclass enums).
local CLASS = { CONSUMABLE = 0, CONTAINER = 1, WEAPON = 2, GEM = 3, ARMOR = 4, REAGENT = 5, PROJECTILE = 6,
  TRADEGOODS = 7, ENHANCEMENT = 8, RECIPE = 9, QUIVER = 11, QUEST = 12, KEY = 13 }
BS.TRADE_SUB = { [9] = "herbs", [7] = "metal", [4] = "metal", [5] = "cloth", [6] = "leather", [12] = "enchanting",
  [8] = "cooking", [10] = "elemental", [1] = "tradegoods", [2] = "tradegoods", [3] = "tradegoods" }
BS.CONSUMABLE_SUB = { [3] = "flasks", [2] = "elixirs", [1] = "potions", [5] = "food", [7] = "bandages", [6] = "stones",
  [15] = "stones", [4] = "scrolls" }
BS.RECIPE_SUB = { [1] = "Leatherworking", [2] = "Tailoring", [3] = "Engineering", [4] = "Blacksmithing", [5] = "Cooking",
  [6] = "Alchemy", [7] = "First Aid", [8] = "Enchanting", [9] = "Fishing", [10] = "Jewelcrafting" }
BS.SLOTS = { INVTYPE_HEAD = "head", INVTYPE_NECK = "neck", INVTYPE_SHOULDER = "shoulder", INVTYPE_CLOAK = "back",
  INVTYPE_CHEST = "chest", INVTYPE_ROBE = "chest", INVTYPE_BODY = "shirt", INVTYPE_TABARD = "tabard",
  INVTYPE_WRIST = "wrist", INVTYPE_HAND = "hands", INVTYPE_WAIST = "waist", INVTYPE_LEGS = "legs", INVTYPE_FEET = "feet",
  INVTYPE_FINGER = "finger", INVTYPE_TRINKET = "trinket", INVTYPE_HOLDABLE = "offhand", INVTYPE_SHIELD = "shield",
  INVTYPE_RELIC = "relic", INVTYPE_WEAPON = "weapons", INVTYPE_2HWEAPON = "weapons", INVTYPE_WEAPONMAINHAND = "weapons",
  INVTYPE_WEAPONOFFHAND = "weapons", INVTYPE_RANGED = "weapons", INVTYPE_RANGEDRIGHT = "weapons", INVTYPE_THROWN = "weapons" }

-- What a profession's crafting says about a trade good: gathered, made, or used mostly by it.
local GATHERED = { Herbalism = "herbs", Mining = "metal", Skinning = "leather", Fishing = "cooking" }
local MADE = { Mining = "metal", Tailoring = "cloth", Leatherworking = "leather", Enchanting = "enchanting" }
local USED = { Tailoring = "cloth", Leatherworking = "leather", Enchanting = "enchanting", Cooking = "cooking" }
-- What making a consumable says: Cooking food, First Aid bandages, Blacksmithing, Enchanting and Leatherworking
-- stones, oils and armour kits.
local MADE_CONSUMABLE = { Cooking = "food", ["First Aid"] = "bandages", Blacksmithing = "stones", Enchanting = "stones",
  Leatherworking = "stones" }

-- Words in a name, when nothing else says: { pattern, group }, first match wins.
BS.TRADE_WORDS = { { "^Elemental ", "elemental" }, { "^Essence of ", "elemental" }, { "^Heart of ", "elemental" },
  { "^Breath of ", "elemental" }, { "^Globe of ", "elemental" }, { "^Living Essence", "elemental" }, { " Core$", "elemental" },
  { " Dust$", "enchanting" }, { " Essence$", "enchanting" }, { " Shard$", "enchanting" }, { "^Nexus Crystal", "enchanting" },
  { " Cloth$", "cloth" }, { "^Bolt of ", "cloth" }, { " Leather$", "leather" }, { " Hide$", "leather" },
  { " Bar$", "metal" }, { " Ore$", "metal" }, { " Stone$", "metal" } }
BS.CONSUMABLE_WORDS = { { "^Flask of ", "flasks" }, { "Elixir", "elixirs" }, { "Potion", "potions" },
  { "Bandage", "bandages" }, { "Sharpening Stone", "stones" }, { "Weightstone", "stones" }, { " Oil$", "stones" },
  { "Armor Kit", "stones" }, { "^Scroll of ", "scrolls" } }
BS.RECIPE_WORDS = { { "^Plans: ", "Blacksmithing" }, { "^Formula: ", "Enchanting" }, { "^Schematic: ", "Engineering" },
  { "^Manual: ", "First Aid" } }
local FOOD_SPELLS = { Food = true, Drink = true, Refreshment = true, ["Food & Drink"] = true }

-- Who gathers, makes and uses each item, from the recipe catalogue (TitheData.lua), worked out once.
local known
local function knowledge()
  if known then return known end
  known = { gathered = {}, made = {}, used = {} }
  local td = ns.titheData
  if type(td) ~= "table" then return known end
  for id, g in pairs(type(td.gather) == "table" and td.gather or {}) do
    if type(g) == "table" then known.gathered[id] = g[1] end
  end
  local profs = type(td.profs) == "table" and td.profs or {}
  for _, r in ipairs(type(td.recipes) == "table" and td.recipes or {}) do
    local prof = type(r) == "table" and profs[r[1]]
    if prof then
      local made = tonumber(r[2])
      if made and made > 0 then known.made[made] = known.made[made] or prof end
      for i = 5, #r, 2 do
        local id = tonumber(r[i])
        if id then
          local u = known.used[id] or {}
          u[prof] = (u[prof] or 0) + 1
          known.used[id] = u
        end
      end
    end
  end
  return known
end

local function byWords(name, words)
  name = str(name)
  if name == "" then return nil end
  for _, w in ipairs(words) do
    if name:find(w[1]) then return w[2] end
  end
  return nil
end

-- The profession that uses an item most, if it's most of the uses: at least twice as many recipes as any other
-- (Soothing Spices: 27 cooking recipes, 3 first aid).
local function mainUser(id)
  local best, n, second = nil, 0, 0
  for prof, uses in pairs(knowledge().used[id] or {}) do
    if uses > n then
      best, second, n = prof, n, uses
    elseif uses > second then
      second = uses
    end
  end
  if best and n >= 2 * second then return best end
  return nil
end

local function nameOf(e)
  local n = str(e.name)
  if n == "" then n = str(itemName(e.id)) end
  if n == "" then
    local td = ns.titheData
    local r = type(td) == "table" and type(td.reagents) == "table" and td.reagents[e.id]
    n = type(r) == "table" and str(r[1]) or ""
  end
  return n
end

local function qualityOf(id, quality)
  if tonumber(quality) then return tonumber(quality) end
  local q = try(C_Item and C_Item.GetItemQualityByID, id)
  return tonumber(q)
end

local function tradeGood(id, sub, name)
  local k = sub and BS.TRADE_SUB[sub]
  if k then return k end
  local kn = knowledge()
  local how = kn.gathered[id]
  if how and GATHERED[how] then return GATHERED[how] end
  local made = kn.made[id]
  if made and MADE[made] then return MADE[made] end
  local user = mainUser(id)
  if user and USED[user] then return USED[user] end
  return byWords(name, BS.TRADE_WORDS) or "tradegoods"
end

local function consumable(id, sub, name)
  local k = sub and BS.CONSUMABLE_SUB[sub]
  if k then return k end
  k = byWords(name, BS.CONSUMABLE_WORDS)
  if k then return k end
  local made = knowledge().made[id]
  if made and MADE_CONSUMABLE[made] then return MADE_CONSUMABLE[made] end
  local spell = try(C_Item and C_Item.GetItemSpell, id)
  if type(spell) == "string" and FOOD_SPELLS[spell] then return "food" end
  return "consumables"
end

local function recipe(sub, name)
  local prof = sub and BS.RECIPE_SUB[sub] or byWords(name, BS.RECIPE_WORDS)
  return prof and byKey["r:" .. prof] and ("r:" .. prof) or "recipes"
end

-- An item's group key, from its class and subclass, then what the addon knows, then its name.
local function groupKey(id, quality, name)
  if qualityOf(id, quality) == 0 then return "junk" end
  local _, _, _, equip, _, classID, subID = try((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, id)
  classID, subID, equip = tonumber(classID), tonumber(subID), str(equip)
  if classID == CLASS.TRADEGOODS then return tradeGood(id, subID, name) end
  if classID == CLASS.GEM then return "metal" end
  if classID == CLASS.CONSUMABLE then return consumable(id, subID, name) end
  if classID == CLASS.ENHANCEMENT then return "stones" end
  if classID == CLASS.WEAPON then return "weapons" end
  if classID == CLASS.ARMOR then
    local slot = BS.SLOTS[equip]
    return slot or "gear"
  end
  if classID == CLASS.RECIPE then return recipe(subID, name) end
  if classID == CLASS.CONTAINER or classID == CLASS.QUIVER then return "bags" end
  if classID == CLASS.QUEST or classID == CLASS.KEY then return "quest" end
  if classID then return "other" end
  -- not known to the game yet: what the addon knows, else its name
  local kn = knowledge()
  if kn.gathered[id] or kn.made[id] or kn.used[id] then
    local made = kn.made[id]
    if made and MADE_CONSUMABLE[made] then return MADE_CONSUMABLE[made] end
    return tradeGood(id, nil, name)
  end
  return byWords(name, BS.CONSUMABLE_WORDS) or byWords(name, BS.TRADE_WORDS) or "other"
end

-- An item's group { key, label, rank }: quality and name as known where it's kept (a bank record, a bag slot), else
-- the game's.
function BS.groupOf(id, quality, name)
  id = tonumber(id)
  if not id then return byKey.other end
  if name == nil then name = nameOf({ id = id }) end
  return byKey[groupKey(id, quality, name)] or byKey.other
end

-- A stack's place: { rank, name, quality, id, count }, worked out once per stack (e.sortKey).
function BS.key(e)
  local k = e.sortKey
  if k and k.id == e.id and k.count == e.count then return k end
  local name = nameOf(e)
  k = { rank = BS.groupOf(e.id, e.quality, name).rank, name = name, quality = qualityOf(e.id, e.quality) or 1,
    id = tonumber(e.id) or 0, count = num(e.count, 1) }
  e.sortKey = k
  return k
end

-- Whether stack a goes before stack b ({ id, count, quality?, name? }): by group, then by item (A to Z), then the
-- higher quality, then the bigger stack.
function BS.less(a, b)
  local ka, kb = BS.key(a), BS.key(b)
  if ka.rank ~= kb.rank then return ka.rank < kb.rank end
  if ka.name ~= kb.name then return ka.name < kb.name end
  if ka.quality ~= kb.quality then return ka.quality > kb.quality end
  if ka.id ~= kb.id then return ka.id < kb.id end
  return ka.count > kb.count
end
