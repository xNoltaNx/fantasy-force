-- FantasyForce BankSort: one logical order for the guild bank, so it's easy to read, and a Sort that moves the bank
-- alt's real bags and bank into it.
--   The order: trade goods by profession (herbs, metal and stone, cloth, leather, enchanting, cooking, elemental, the
--              rest), consumables by kind (flasks, elixirs, potions, food and drink, bandages, stones and oils, scrolls,
--              the rest), gear (weapons, then armour in the character sheet's slot order), recipes by profession,
--              bags, quest items and keys, other, and grey junk last. Within a group: by item (A to Z), then the
--              higher quality, then the bigger stack. From the item's class and subclass (GetItemInfoInstant), else
--              from what the addon knows (who gathers, makes and uses it: TitheData.lua), else its name.
--              ns.bankSort.groupOf and ns.bankSort.less; the guild window's Bank tab folds its items the same way.
--   The rows:  each family (a group: Herbs, Cloth, Potions ...) starts a row as the player sees it, where there's room
--              (ns.bankSort.rows: each window's width, from the game's own UI; ns.bankSort.lay: where things go). When
--              room is short, the breaks between the big sections (trade goods, consumables, gear, recipes, the rest)
--              come first, then those between families, the larger first, and the rest packs tight. The Guild Bank
--              view (BankView.lua) shows the same order by section and family, whatever the slots.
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
-- The groups in their order: { key, label, section }; each gets its rank (its place) as it's listed. The sections
-- are the big parts of the order: trade goods, consumables, gear, recipes and the rest.
BS.GROUPS = {}
local byKey, byLabel = {}, {}
local function group(key, label, section)
  local g = { key = key, label = label, rank = #BS.GROUPS + 1, section = section }
  BS.GROUPS[#BS.GROUPS + 1] = g
  byKey[key], byLabel[label] = g, g
  return g
end

-- A group's place by its label (the Bank tab's headers); anything else after them all.
function BS.rankOf(label)
  local g = byLabel[label]
  return g and g.rank or #BS.GROUPS + 1
end
for _, part in ipairs({
  -- trade goods, by profession
  { "trade", { { "herbs", "Herbs" }, { "metal", "Metal and stone" }, { "cloth", "Cloth" }, { "leather", "Leather" },
    { "enchanting", "Enchanting" }, { "cooking", "Cooking" }, { "elemental", "Elemental" },
    { "tradegoods", "Other trade goods" } } },
  -- consumables, by kind
  { "consumables", { { "flasks", "Flasks" }, { "elixirs", "Elixirs" }, { "potions", "Potions" }, { "food", "Food and drink" },
    { "bandages", "Bandages" }, { "stones", "Stones and oils" }, { "scrolls", "Scrolls" },
    { "consumables", "Other consumables" } } },
  -- gear: weapons, then armour by slot, as the character sheet has them
  { "gear", { { "weapons", "Weapons" }, { "head", "Head" }, { "neck", "Neck" }, { "shoulder", "Shoulders" },
    { "back", "Cloaks" }, { "chest", "Chest" }, { "shirt", "Shirts" }, { "tabard", "Tabards" }, { "wrist", "Wrists" },
    { "hands", "Hands" }, { "waist", "Waist" }, { "legs", "Legs" }, { "feet", "Feet" }, { "finger", "Rings" },
    { "trinket", "Trinkets" }, { "offhand", "Off-hands" }, { "shield", "Shields" }, { "relic", "Relics" },
    { "gear", "Other gear" } } },
  -- recipes, by profession
  { "recipes", { { "r:Alchemy", "Alchemy recipes" }, { "r:Blacksmithing", "Blacksmithing recipes" },
    { "r:Cooking", "Cooking recipes" }, { "r:Enchanting", "Enchanting recipes" }, { "r:Engineering", "Engineering recipes" },
    { "r:First Aid", "First Aid recipes" }, { "r:Fishing", "Fishing recipes" }, { "r:Jewelcrafting", "Jewelcrafting recipes" },
    { "r:Leatherworking", "Leatherworking recipes" }, { "r:Tailoring", "Tailoring recipes" }, { "recipes", "Other recipes" } } },
  -- the rest
  { "rest", { { "bags", "Bags" }, { "quest", "Quest items and keys" }, { "other", "Other" }, { "junk", "Junk" } } },
}) do
  for _, g in ipairs(part[2]) do group(g[1], g[2], part[1]) end
end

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
  { "[Cc]loth$", "cloth" }, { "^Bolt of ", "cloth" }, { " Leather$", "leather" }, { " Hide$", "leather" },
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

-- -------------------------------------------------------------------- rows --
-- How the game shows an area, so each family can start a row as the player sees it. From Forever's own UI
-- (github.com/Gethe/wow-ui-source, branch forever, Interface/AddOns/Blizzard_UIPanels_Game):
--   bags      each bag its own window, 4 a row (Mainline/ContainerFrame.lua: ContainerFrameMixin:GetColumns), laid
--             from its last slot at the bottom right (GridLayoutMixin.Direction.BottomRightToTopLeft), so the top row
--             holds what's over: a 14-slot bag shows 2 on top, then rows of 4.
--   combined  the one bag window (the game's Combined bags: the combinedBags setting): 10 a row, every bag in turn
--             from the backpack, laid the same way.
--   bank      the bank's tabs as one grid, as Forever's is (C_Bank.ShouldUsePlayerBagsInBank; Mainline/
--             BankFrameTemplates.lua: BankPanelMixin:GenerateItemSlotsForSelectedTab): 8 a row from the top left,
--             each tab going on along the row the one before ends on. 88 a page (Camelot/BankFrame.xml): 11 whole
--             rows, so a page starts a row too.
--   tabs      a bank whose tabs are seen one at a time: 14 a row each, from the top left.
--   classic   a bank without tabs (no C_Bank): its own slots NUM_BANKBAGSLOTS a row from the top left
--             (Vanilla/BankFrame.lua), its bags as bag windows.
-- An account without an authenticator also sees 4 locked slots after the backpack's own
-- (ContainerFrame_GetContainerNumSlots); they change no row: 4 more in its window, and before every other slot in the
-- combined one, which is laid from the end.
BS.VIEWS = {
  bags = { columns = 4, fromEnd = true, each = true },
  combined = { columns = 10, fromEnd = true },
  bank = { columns = 8 },
  tabs = { columns = 14, each = true, apart = true },
  classic = { columns = 4, fromEnd = true, each = true },
}

-- The view an area is seen in: the bags' by the game's Combined bags setting, the bank's by whether it shows its tabs
-- as one (ids: the area's containers; the classic bank's start with -1).
function BS.viewOf(name, ids)
  if name == "bags" then
    local get = type(C_CVar) == "table" and C_CVar.GetCVarBool or GetCVarBool
    return try(get, "combinedBags") == true and "combined" or "bags"
  end
  if name == "bank" then
    if type(ids) == "table" and ids[1] == -1 then return "classic" end
    return try(type(C_Bank) == "table" and C_Bank.ShouldUsePlayerBagsInBank) == false and "tabs" or "bank"
  end
  return "tabs"
end

-- An area's slots in rows as the player sees them, top to bottom, each window in turn: { { { bag, slot } } }.
function BS.rows(area, view)
  local v = BS.VIEWS[view] or BS.VIEWS.bags
  local wins = {}
  for _, c in ipairs(area) do
    local w = wins[#wins]
    if v.each or not w then
      w = { list = {}, columns = v.columns, fromEnd = v.fromEnd }
      if view == "classic" and c.bag == -1 then w.columns, w.fromEnd = num(NUM_BANKBAGSLOTS, 7), false end
      wins[#wins + 1] = w
    end
    for slot = 1, num(c.size, 0) do w.list[#w.list + 1] = { bag = c.bag, slot = slot } end
  end
  local rows = {}
  for _, w in ipairs(wins) do
    local over = w.fromEnd and (w.columns - #w.list % w.columns) % w.columns or 0 -- the top row's empty places
    local row
    for i, p in ipairs(w.list) do
      if not row or (over + i - 1) % w.columns == 0 then
        row = {}
        rows[#rows + 1] = row
      end
      row[#row + 1] = p
    end
  end
  return rows
end

-- ------------------------------------------------------------------ layout --
-- Where a run of things in the order goes in a run of places (the bank alt's slots): each
-- family starts a row as the player sees it where there's room, the rest of the row before it left empty; the order
-- stays the same, only the gaps change. groups[i]: the i-th thing's group (BS.GROUPS); places[j]: { row, tab } (places
-- in one row share its row; tab only where a bank's tabs are seen one at a time). Returns at[i], the i-th thing's
-- place; nil only when there are more things than places.
-- Without room for every break, they're kept in turn while they fit: where tabs are seen apart, a big section on a
-- tab of its own (when it fits whole in it); then the breaks between the big sections; then those between families;
-- within each, the larger blocks' first (the bigger of the two it sits between), then the earlier. What's left packs
-- tight.
function BS.lay(groups, places)
  local n = #places
  local function starts(j, field) return j == 1 or places[j][field] ~= places[j - 1][field] end
  local function place(keep)
    local at, j = {}, 1
    for i = 1, #groups do
      local field = keep[i]
      if field then
        while j <= n and not starts(j, field) do j = j + 1 end
      end
      if j > n then return nil end
      at[i], j = j, j + 1
    end
    -- a section on its own tab stays in it
    for i, field in pairs(keep) do
      if field == "tab" then
        local last = i
        while groups[last + 1] and groups[last + 1].section == groups[i].section do last = last + 1 end
        if places[at[last]].tab ~= places[at[i]].tab then return nil end
      end
    end
    return at
  end
  -- each family's and section's size, and the breaks between them
  local size = {}
  for _, g in ipairs(groups) do
    size[g] = (size[g] or 0) + 1
    size[g.section] = (size[g.section] or 0) + 1
  end
  local tabs = n > 0 and places[1].tab ~= nil
  local breaks = {}
  for i = 2, #groups do
    local a, b = groups[i - 1], groups[i]
    if a ~= b then
      local section = a.section ~= b.section
      local ka, kb = section and a.section or a, section and b.section or b
      local sz = math.max(size[ka], size[kb])
      if section and tabs then breaks[#breaks + 1] = { i = i, field = "tab", tier = 0, size = sz } end
      breaks[#breaks + 1] = { i = i, field = "row", tier = section and 1 or 2, size = sz }
    end
  end
  table.sort(breaks, function(x, y)
    if x.tier ~= y.tier then return x.tier < y.tier end
    if x.size ~= y.size then return x.size > y.size end
    return x.i < y.i
  end)
  local keep = {}
  for _, br in ipairs(breaks) do
    if not keep[br.i] then
      keep[br.i] = br.field
      if not place(keep) then keep[br.i] = nil end
    end
  end
  return place(keep)
end

-- ----------------------------------------------------------------- planner --
-- An area (the bags, or the bank) is sorted on its own: { { bag, size, family } } in the game's order, family the
-- bag family a special bag holds (GetContainerNumFreeSlots' second answer: 32 herbs, 64 enchanting ...; 0 plain).
-- Its stacks are first put together (the last partial stack of an item onto the first), then each slot gets the stack
-- the order puts there: special bags filled first with what fits them, then the plain bags in order. A move is a
-- pickup and a drop, as the game does it: onto an empty slot it moves, onto another item the two swap, onto the same
-- item it stacks (and what doesn't fit stays where it was).

-- How many of an item make a stack, and the bags it fits.
function BS.maxStack(id)
  local n = tonumber(try(C_Item and C_Item.GetItemMaxStackSizeByID, id))
  if not n then
    local _, _, _, _, _, _, _, stack = try((C_Item and C_Item.GetItemInfo) or GetItemInfo, id)
    n = tonumber(stack)
  end
  return n and n > 0 and n or 1
end
local function band(a, b)
  if bit and bit.band then return bit.band(a, b) end
  local r, p = 0, 1
  while a > 0 and b > 0 do
    if a % 2 == 1 and b % 2 == 1 then r = r + p end
    a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2
  end
  return r
end
function BS.fits(id, family)
  family = num(family, 0)
  if family == 0 then return true end
  -- a bag's own family says what it holds, not what it fits: bags only go in plain bags
  local _, _, _, _, _, classID = try((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, id)
  if tonumber(classID) == CLASS.CONTAINER or tonumber(classID) == CLASS.QUIVER then return false end
  local f = num(try(C_Item and C_Item.GetItemFamily, id) or try(GetItemFamily, id), 0)
  return band(f, family) ~= 0
end

local function same(a, b)
  if not a or not b then return not a and not b end
  return a.id == b.id and a.count == b.count
end

-- The positions of an area, special bags' first: { bag, slot, family, n (its place in the game's order), row (the row
-- the player sees it in: BS.rows, by area.view), tab (its bag, where the bank's tabs are seen one at a time) }.
local function positions(area)
  local rowOf = {}
  for r, row in ipairs(BS.rows(area, area.view)) do
    for _, q in ipairs(row) do rowOf[q.bag .. ":" .. q.slot] = r end
  end
  local apart = (BS.VIEWS[area.view] or BS.VIEWS.bags).apart
  local list, n = {}, 0
  for _, c in ipairs(area) do
    for slot = 1, num(c.size, 0) do
      n = n + 1
      list[#list + 1] = { bag = c.bag, slot = slot, family = num(c.family, 0), n = n, row = rowOf[c.bag .. ":" .. slot],
        tab = apart and c.bag or nil }
    end
  end
  local special, plainOnes = {}, {}
  for _, p in ipairs(list) do
    if p.family ~= 0 then special[#special + 1] = p else plainOnes[#plainOnes + 1] = p end
  end
  return list, special, plainOnes
end

-- A drop as the game does it: from's stack onto to (moved, swapped or stacked).
local function drop(cur, from, to)
  local a, b = cur[from], cur[to]
  if b and a and b.id == a.id then
    local room = BS.maxStack(a.id) - b.count
    if room > 0 then
      local n = math.min(room, a.count)
      cur[to] = { id = b.id, count = b.count + n, quality = b.quality, name = b.name }
      cur[from] = a.count - n > 0 and { id = a.id, count = a.count - n, quality = a.quality, name = a.name } or nil
      return
    end
  end
  cur[from], cur[to] = b, a
end

-- The moves that sort an area's contents ({ [bag] = { [slot] = { id, count } or false } }), at most limit of them,
-- and the contents once they're made: moves = { { from = { bag, slot }, to = { bag, slot } } }.
function BS.plan(area, contents, limit)
  limit = limit or math.huge
  local all, special, plainOnes = positions(area)
  local cur, at = {}, {}
  for _, p in ipairs(all) do
    local st = contents[p.bag] and contents[p.bag][p.slot]
    if type(st) == "table" and tonumber(st.id) then
      cur[p] = { id = tonumber(st.id), count = num(st.count, 1), quality = st.quality, name = st.name }
    end
  end
  local moves = {}
  local function move(from, to)
    drop(cur, from, to)
    moves[#moves + 1] = { from = { bag = from.bag, slot = from.slot }, to = { bag = to.bag, slot = to.slot } }
    return #moves < limit
  end
  local function result()
    local out = {}
    for _, p in ipairs(all) do
      out[p.bag] = out[p.bag] or {}
      out[p.bag][p.slot] = cur[p] or false
    end
    return moves, out
  end

  -- 1. partial stacks of one item put together: the last onto the first, until at most one isn't full
  local order, partials = {}, {}
  for _, p in ipairs(all) do
    local st = cur[p]
    if st and st.count < BS.maxStack(st.id) then
      if not partials[st.id] then
        partials[st.id] = {}
        order[#order + 1] = st.id
      end
      table.insert(partials[st.id], p)
    end
  end
  for _, id in ipairs(order) do
    local list = partials[id]
    local i, j, max = 1, #list, BS.maxStack(id)
    while i < j do
      local dst, src = list[i], list[j]
      if not move(src, dst) then return result() end
      if not cur[src] then j = j - 1 end
      if cur[dst] and cur[dst].count >= max then i = i + 1 end
    end
  end

  -- 2. where each stack goes: special bags take what fits them first (in the order), then the plain bags the rest,
  -- each family starting a row where there's room (BS.lay)
  local stacks = {}
  for _, p in ipairs(all) do if cur[p] then stacks[#stacks + 1] = cur[p] end end
  table.sort(stacks, BS.less)
  local want, placed = {}, {}
  for _, p in ipairs(special) do
    for i, st in ipairs(stacks) do
      if not placed[i] and BS.fits(st.id, p.family) then
        want[p], placed[i] = st, true
        break
      end
    end
  end
  local rest, groups = {}, {}
  for i, st in ipairs(stacks) do
    if not placed[i] then
      rest[#rest + 1] = st
      groups[#rest] = BS.GROUPS[BS.key(st).rank]
    end
  end
  local at = BS.lay(groups, plainOnes) or {}
  for i, st in ipairs(rest) do
    if at[i] then want[plainOnes[at[i]]] = st end
  end

  -- 3. each slot in turn (special bags' first) gets its stack from wherever one like it is: a swap when it's full,
  -- closing a pair at once when it can; what's there goes to an empty slot first when it doesn't fit there
  local fixed = {}
  for _, p in ipairs(all) do fixed[p] = same(cur[p], want[p]) end
  local function settle(p) fixed[p] = same(cur[p], want[p]) end
  local queue = {}
  for _, p in ipairs(special) do queue[#queue + 1] = p end
  for _, p in ipairs(plainOnes) do queue[#queue + 1] = p end
  for _, p in ipairs(queue) do
    if not fixed[p] and want[p] then
      local q, pair
      for _, c in ipairs(all) do
        if c ~= p and not fixed[c] and same(cur[c], want[p]) then
          if not q then q = c end
          if cur[p] and same(want[c], cur[p]) then pair = c break end
        end
      end
      q = pair or q
      if q then
        local there = cur[p]
        if there and not BS.fits(there.id, q.family) then
          -- what's here can't go where the wanted stack is: to an empty slot it fits first
          local free
          for _, e in ipairs(all) do
            if not cur[e] and e ~= p and BS.fits(there.id, e.family) and not want[e] then free = e break end
          end
          if not free then
            for _, e in ipairs(all) do
              if not cur[e] and e ~= p and BS.fits(there.id, e.family) then free = e break end
            end
          end
          if free then
            if not move(p, free) then return result() end
            settle(free)
          end
        end
        if not cur[p] or BS.fits(cur[p].id, q.family) then
          if not move(q, p) then return result() end
          settle(p)
          settle(q)
        end
      end
    end
  end
  return result()
end

-- ----------------------------------------------------------------- the Sort --
-- The bank alt's own bags, and their bank (and reagent bank) while it's open, each area on its own, bank first: one
-- move at a time (C_Container.PickupContainerItem, then again where it goes), each waiting until the last one's slots
-- unlock (ITEM_LOCK_CHANGED, BAG_UPDATE_DELAYED, or a look every POLL seconds), planned again from what's really
-- there before each. Never in combat or with something on the cursor; it stops cleanly (nothing of its own left on
-- the cursor) when combat starts, the player picks something up, the bank closes, or a move doesn't take.
BS.POLL, BS.WAITS = 0.2, 50 -- a look every 0.2 s; a slot still locked after 50 looks (10 s): the move didn't take
BS.atBank = false

local function container() return type(C_Container) == "table" and C_Container or {} end

-- An area's containers: { bag, size, family }, and how it's seen (out.view: BS.VIEWS' name).
function BS.area(ids, view)
  local C, out = container(), { view = view }
  for _, bag in ipairs(ids or {}) do
    local size = num(try(C.GetContainerNumSlots or GetContainerNumSlots, bag), 0)
    if size > 0 then
      local _, family = try(C.GetContainerNumFreeSlots or GetContainerNumFreeSlots, bag)
      out[#out + 1] = { bag = bag, size = size, family = num(family, 0) }
    end
  end
  return out
end

-- What an area holds now, as the planner takes it, and whether any of its slots is locked (a move under way).
function BS.read(area)
  local C, contents, locked = container(), {}, false
  for _, c in ipairs(area) do
    local list = {}
    contents[c.bag] = list
    for slot = 1, c.size do
      local a, b, l, q, _, _, link = try(C.GetContainerItemInfo or GetContainerItemInfo, c.bag, slot)
      local id, count, name
      if type(a) == "table" then
        id, count, l, q, name, link = tonumber(a.itemID), a.stackCount, a.isLocked, a.quality, a.itemName, a.hyperlink
      elseif a ~= nil then
        count = b -- older clients: icon, count, locked, quality, readable, lootable, link
      end
      if a ~= nil and not id then id = tonumber(str(link):match("item:(%d+)")) end
      if id then
        list[slot] = { id = id, count = num(count, 1), quality = tonumber(q), name = name }
        if l then locked = true end
      else
        list[slot] = false
      end
    end
  end
  return contents, locked
end

-- The areas a sort covers now: the bank and reagent bank while the bank is open, then the bags; each with how the
-- game shows it (BS.viewOf).
function BS.areas()
  local list = {}
  local function add(name, ids, bank)
    list[#list + 1] = { name = name, ids = ids, bank = bank, view = BS.viewOf(name, ids) }
  end
  if BS.atBank then
    add("bank", x.bankTabIds(), true)
    local r = x.reagentIds()
    if #r > 0 then add("reagents", r, true) end
  end
  add("bags", x.bagIds())
  return list
end

local function cursorBusy() return try(GetCursorInfo) ~= nil or try(CursorHasItem) == true end
local function inCombat() return try(InCombatLockdown) == true end

-- The line it shows (beside the bags and bank, and on the Bank tab): "Sorting: 12 of 46", then "Sorted: 46 moves".
BS.line, BS.lineAt, BS.listeners = nil, 0, {}
function BS.status() return BS.line end
function BS.onStatus(fn) BS.listeners[#BS.listeners + 1] = fn end
local function say(text)
  BS.line, BS.lineAt = text, time()
  for _, fn in ipairs(BS.listeners) do pcall(fn, text) end
end

-- The next look: the newest asked for wins, so two never run at once.
local ticket = 0
function BS.schedule(sec)
  ticket = ticket + 1
  local mine = ticket
  ns.after(sec or 0, function() if mine == ticket then BS.step() end end)
end

local function finish(text)
  local run = BS.run
  BS.run = nil
  ticket = ticket + 1
  say(text)
  if run and run.how == "slash" then ns.print(text) end
end

function BS.stop(why) if BS.run then finish(why) end end

-- Whether this character may sort, and why not: { ok, why }.
function BS.canSort()
  if not x.isBankAlt() then return false, "Only the bank alt sorts." end
  if BS.run then return false, "Already sorting." end
  if inCombat() then return false, "Not in combat." end
  if cursorBusy() then return false, "Put down what you're holding first." end
  return true
end

-- Starts a sort (how: "slash", "button" or "open"): true, or false and why not.
function BS.start(how)
  local ok, why = BS.canSort()
  if not ok then return false, why end
  local run = { areas = {}, i = 1, done = 0, total = 0, waits = 0, how = how }
  for _, a in ipairs(BS.areas()) do
    local area = BS.area(a.ids, a.view)
    if #area > 0 then
      run.total = run.total + #BS.plan(area, (BS.read(area)))
      run.areas[#run.areas + 1] = a
    end
  end
  BS.run = run
  if run.total == 0 then
    finish("Already in order")
    return true
  end
  say("Sorting: 0 of " .. run.total)
  BS.schedule(0)
  return true
end

-- One step: wait while a move is under way, else make the next one (or move on to the next area, or finish).
function BS.step()
  local run = BS.run
  if not run then return end
  if inCombat() then return BS.stop("Stopped: combat.") end
  if cursorBusy() then return BS.stop("Stopped: you picked something up.") end
  local a = run.areas[run.i]
  if not a then
    return finish(run.done == 0 and "Already in order" or ("Sorted: " .. run.done .. (run.done == 1 and " move" or " moves")))
  end
  if a.bank and not BS.atBank then return BS.stop("Stopped: the bank closed.") end
  local area = BS.area(a.ids, a.view)
  local contents, locked = BS.read(area)
  if locked then
    run.waits = run.waits + 1
    if run.waits > BS.WAITS then return BS.stop("Stopped: a move didn't work.") end
    return BS.schedule(BS.POLL)
  end
  run.waits = 0
  local m = BS.plan(area, contents, 1)[1]
  if not m then
    run.i, run.last = run.i + 1, nil
    return BS.step()
  end
  local last = run.last
  if last and last.from.bag == m.from.bag and last.from.slot == m.from.slot and last.to.bag == m.to.bag
    and last.to.slot == m.to.slot then
    return BS.stop("Stopped: a move didn't work.") -- the same move again: the last one didn't take
  end
  run.last = m
  local C = container()
  local pickup = C.PickupContainerItem or PickupContainerItem
  try(pickup, m.from.bag, m.from.slot)
  if cursorBusy() then
    try(pickup, m.to.bag, m.to.slot)
    if cursorBusy() then
      try(ClearCursor) -- the drop wasn't taken: back where it was
      return BS.stop("Stopped: a move didn't work.")
    end
    run.done = run.done + 1
    if run.done > run.total then run.total = run.done end
    say("Sorting: " .. run.done .. " of " .. run.total)
  end
  BS.schedule(BS.POLL)
end

-- /ff sort: a line to print when it can't start (its result is printed when it's done).
function BS.command()
  local ok, why = BS.start("slash")
  if not ok then return why end
  return nil
end

-- Options > Bank alt > "Sort the bank when I open it": off to start, kept per character
-- (FantasyForceCharDB.sortOnOpen).
function BS.sortsOnOpen() return type(FantasyForceCharDB) == "table" and FantasyForceCharDB.sortOnOpen == true end
function BS.setSortsOnOpen(on)
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  FantasyForceCharDB.sortOnOpen = on and true or nil
end
BS.OPEN_DELAY = 0.5 -- the bank's things arrive a moment after it opens

-- ----------------------------------------------------------------- buttons --
-- Sort is the game's own clean-up button (its bag window's BagItemAutoSortButton: the broom atlas, pressed and
-- highlighted as that one is; the broom icon where the game has no such atlas), with a tooltip: on the Bank tab
-- (bankWindow.make puts it at the right of the search row), and beside the game's bag and bank windows while they're
-- open: our own frames on UIParent, placed by reading where those windows are (their left, right and top), nothing
-- written to them. Each shows its line beside it: how far it's got, then the result, for a few seconds. Only on the
-- bank alt.
BS.ATLAS, BS.ATLAS_DOWN = "bags-button-autosort-up", "bags-button-autosort-down"
BS.ICON, BS.SHOW_FOR = "Interface\\Icons\\INV_Pet_Broom", 6
local ui = ns.ff.ui

-- The line while it works and SHOW_FOR seconds after: nil the rest of the time.
function BS.note()
  if BS.run then return BS.line end
  if BS.line and time() - num(BS.lineAt, 0) < BS.SHOW_FOR then return BS.line end
  return nil
end

local function tipText()
  if BS.atBank then
    return "Puts your bank and bags in the guild bank's order: herbs, metal and stone, cloth and the other trade goods, "
      .. "then flasks, potions and food, gear, recipes, bags, quest items, and grey junk last. Each kind starts a row "
      .. "where there's room."
  end
  return "Puts your bags in the guild bank's order (and your bank too, while it's open), each kind starting a row where "
    .. "there's room."
end

-- A Sort button, w by h (the game's is 28 by 26).
function BS.makeButton(parent, w, h, name)
  local b = ui.iconButton(parent, BS.ICON, h, "Sort", tipText, function()
    local ok, why = BS.start("button")
    if not ok and not BS.run then say(why) end
  end, name)
  if not b then return nil end
  local atlas = type(C_Texture) == "table" and try(C_Texture.GetAtlasInfo, BS.ATLAS)
  if atlas then
    b:SetSize(w, h)
    b.icon:SetAtlas(BS.ATLAS)
    b.hl:ClearAllPoints()
    b.hl:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.hl:SetSize(w * 24 / 28, h * 23 / 26)
    b.hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    b:SetScript("OnMouseDown", function(self) self.icon:SetAtlas(BS.ATLAS_DOWN) end)
    b:SetScript("OnMouseUp", function(self) self.icon:SetAtlas(BS.ATLAS) end)
  end
  return b
end

local sides = {}
local function sideButton(which)
  local b = sides[which]
  if b or not UIParent then return b end
  b = BS.makeButton(UIParent, 28, 26, "FantasyForceSort" .. which)
  if not b then return nil end
  try(b.SetFrameStrata, b, "HIGH")
  b.line = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  if which == "Bags" then
    b.line:SetPoint("RIGHT", b, "LEFT", -8, 0)
    b.line:SetJustifyH("RIGHT")
  else
    b.line:SetPoint("LEFT", b, "RIGHT", 8, 0)
    b.line:SetJustifyH("LEFT")
  end
  -- a dark backing, as a tooltip's, so the line reads over the world
  b.lineBg = b:CreateTexture(nil, "BACKGROUND")
  b.lineBg:SetPoint("TOPLEFT", b.line, "TOPLEFT", -5, 4)
  b.lineBg:SetPoint("BOTTOMRIGHT", b.line, "BOTTOMRIGHT", 5, -4)
  b.lineBg:SetColorTexture(0, 0, 0, 0.75)
  b.line:Hide()
  b.lineBg:Hide()
  b:Hide()
  sides[which] = b
  return b
end

local function scaleOf(f) return num(try(f.GetEffectiveScale, f), 1) / num(try(UIParent.GetEffectiveScale, UIParent), 1) end
local function showing(f) return type(f) == "table" and try(f.IsShown, f) == true end

-- The bag window to sit beside: the combined bags, else the topmost open one.
function BS.bagWindow()
  if showing(ContainerFrameCombinedBags) then return ContainerFrameCombinedBags end
  local best, bestTop
  for i = 1, num(NUM_CONTAINER_FRAMES, 13) do
    local f = _G and _G["ContainerFrame" .. i]
    local top = showing(f) and try(f.GetTop, f)
    if top and (not bestTop or top > bestTop) then best, bestTop = f, top end
  end
  return best
end

-- Puts each side button beside its window, or away: the bags' just left of the bag window's top, the bank's just right
-- of the bank window's.
function BS.placeButtons()
  local alt = x.isBankAlt()
  local bag = alt and BS.bagWindow()
  local b = (bag or sides.Bags) and sideButton("Bags")
  if b then
    local l, t = bag and try(bag.GetLeft, bag), bag and try(bag.GetTop, bag)
    if l and t then
      local s = scaleOf(bag)
      b:ClearAllPoints()
      b:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", l * s - 2, t * s - 6)
      b:Show()
    else
      b:Hide()
    end
  end
  -- (while the Guild Bank window is open beside the bank, its own Sort is the one: BankView.lua)
  local bank = alt and BS.atBank and showing(BankFrame) and not (ns.bankView and ns.bankView.isOpen()) and BankFrame
  b = (bank or sides.Bank) and sideButton("Bank")
  if b then
    local r, t = bank and try(bank.GetRight, bank), bank and try(bank.GetTop, bank)
    if r and t then
      local s = scaleOf(bank)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", r * s + 2, t * s - 6)
      b:Show()
    else
      b:Hide()
    end
  end
  BS.drawLines()
end

-- The line beside each side button, and the Bank tab's footer.
function BS.drawLines()
  local note = BS.note()
  for _, b in pairs(sides) do
    if note and b:IsShown() then
      b.line:SetText(note)
      b.line:Show()
      b.lineBg:Show()
    else
      b.line:Hide()
      b.lineBg:Hide()
    end
  end
  local w = x.bankWindow
  if w and w.frame and ui.visible(w.frame) then pcall(ui.render, w) end
end

-- After a result, the lines go once it's been shown long enough.
local shownFor = 0
BS.onStatus(function()
  shownFor = shownFor + 1
  local mine = shownFor
  BS.drawLines()
  if not BS.run then ns.after(BS.SHOW_FOR + 0.1, function() if mine == shownFor then BS.drawLines() end end) end
end)

-- The game's bag windows say when they open and close (its callback registry); the bank has its events.
if type(EventRegistry) == "table" and EventRegistry.RegisterCallback then
  local owner = {}
  local function soon() BS.placeButtons() ns.after(0.05, BS.placeButtons) end
  for _, ev in ipairs({ "ContainerFrame.OpenBag", "ContainerFrame.CloseBag", "ContainerFrame.OpenAllBags",
    "ContainerFrame.CloseAllBags" }) do
    pcall(EventRegistry.RegisterCallback, EventRegistry, ev, function() pcall(soon) end, owner)
  end
end

-- ------------------------------------------------------------------ events --
local frame = CreateFrame and CreateFrame("Frame") or nil
if frame then
  for _, ev in ipairs({ "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "ITEM_LOCK_CHANGED", "BAG_UPDATE_DELAYED",
    "PLAYER_REGEN_DISABLED" }) do
    pcall(frame.RegisterEvent, frame, ev)
  end
  frame:SetScript("OnEvent", function(_, event)
    pcall(function()
      if event == "BANKFRAME_OPENED" then
        BS.atBank = true
        pcall(BS.placeButtons)
        ns.after(0.05, function() pcall(BS.placeButtons) end) -- once the game has put its window in place
        if BS.sortsOnOpen() and x.isBankAlt() then
          ns.after(BS.OPEN_DELAY, function() if BS.atBank and not BS.run then BS.start("open") end end)
        end
      elseif event == "BANKFRAME_CLOSED" then
        BS.atBank = false
        if BS.run then BS.step() end
        pcall(BS.placeButtons)
      elseif event == "PLAYER_REGEN_DISABLED" then
        BS.stop("Stopped: combat.")
      elseif BS.run then
        BS.schedule(0) -- a slot unlocked, or the bags settled: look again now
      end
    end)
  end)
end
