-- The guild bank's one order, on pretend clients (run by kos.test.ts): ns.bankSort puts every item in a group (herbs,
-- metal and stone ... potions ... weapons, armour by slot, recipes, bags, quest items, other, grey junk last), the
-- Bank tab folds its items under those groups, and the bank alt's Sort moves their real bags and bank into the same
-- order, one move at a time.
-- Orla is the bank alt; Grukka a guildmate.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end } -- the game's bit library
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1793000000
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

local ROSTER = {
  { name = "Orla Tidesong", class = "SHAMAN", level = 20, online = true, rank = "Bank", rankIndex = 4 },
  { name = "Grukka Bonesaw", class = "WARRIOR", level = 60, online = true, rank = "Member", rankIndex = 3 },
}

-- Items as the game gives them: GetItemInfoInstant's class, subclass and equip slot (a few say none, as some of
-- Forever's own items may), quality, stack size and bag family (32 herbs, 64 enchanting: what fits a special bag).
local function I(name, quality, classID, subclassID, more)
  local it = { name = name, quality = quality, classID = classID, subclassID = subclassID }
  for k, v in pairs(more or {}) do it[k] = v end
  return it
end
local ITEMS = {
  -- trade goods by their subclass: 9 herb, 7 metal and stone, 5 cloth, 6 leather, 12 enchanting, 8 cooking,
  -- 10 elemental, 1 parts, 11 other
  [13463] = I("Dreamfoil", 1, 7, 9, { family = 32 }), [2447] = I("Peacebloom", 1, 7, 9, { family = 32 }),
  [12359] = I("Thorium Bar", 1, 7, 7), [10620] = I("Thorium Ore", 1, 7, 7, { family = 1024 }),
  [14047] = I("Runecloth", 1, 7, 5), [14048] = I("Bolt of Runecloth", 1, 7, 5),
  [15417] = I("Devilsaur Leather", 1, 7, 6), [14344] = I("Large Brilliant Shard", 3, 7, 12, { family = 64 }),
  [16202] = I("Lesser Eternal Essence", 2, 7, 12, { family = 64 }), [11176] = I("Dream Dust", 1, 7, 12, { family = 64 }),
  [12205] = I("White Spider Meat", 1, 7, 8),
  [7068] = I("Elemental Fire", 1, 7, 10), [7078] = I("Essence of Fire", 2, 7, 10),
  [15992] = I("Dense Blasting Powder", 1, 7, 1), [8925] = I("Crystal Vial", 1, 7, 11),
  -- trade goods the game gives no subclass for: what the addon knows says (Golden Sansam is gathered by Herbalism,
  -- Soothing Spices only cook)
  [13464] = I("Golden Sansam", 1, 7, nil), [3713] = I("Soothing Spices", 1, 7, nil),
  -- consumables by subclass: 3 flask, 2 elixir, 1 potion, 5 food and drink, 7 bandage, 6 item enhancement, 4 scroll,
  -- 8 other
  [13510] = I("Flask of the Titans", 1, 0, 3), [13452] = I("Elixir of the Mongoose", 1, 0, 2),
  [13446] = I("Major Healing Potion", 1, 0, 1), [13931] = I("Nightfin Soup", 1, 0, 5),
  [14530] = I("Heavy Runecloth Bandage", 1, 0, 7), [12404] = I("Dense Sharpening Stone", 1, 0, 6),
  [20749] = I("Brilliant Wizard Oil", 1, 0, 6), [10307] = I("Scroll of Stamina IV", 1, 0, 4),
  [184937] = I("Chronoboon Displacer", 1, 0, 8),
  -- consumables with no subclass (subclass 0, as classic's often are): by their names, and what makes them
  [13457] = I("Greater Fire Protection Potion", 1, 0, 0), [3825] = I("Elixir of Fortitude", 1, 0, 0),
  [18045] = I("Tender Wolf Steak", 1, 0, 0), [15564] = I("Rugged Armor Kit", 1, 0, 0),
  -- gear: weapons, then armour by slot (the character sheet's order)
  [12784] = I("Arcanite Reaper", 3, 2, 1, { equip = "INVTYPE_2HWEAPON", stack = 1 }),
  [12640] = I("Lionheart Helm", 4, 4, 4, { equip = "INVTYPE_HEAD", stack = 1 }),
  [14152] = I("Robe of the Archmage", 4, 4, 1, { equip = "INVTYPE_ROBE", stack = 1 }),
  [15063] = I("Devilsaur Gauntlets", 3, 4, 2, { equip = "INVTYPE_HAND", stack = 1 }),
  [15062] = I("Devilsaur Leggings", 3, 4, 2, { equip = "INVTYPE_LEGS", stack = 1 }),
  [18821] = I("Quick Strike Ring", 4, 4, 0, { equip = "INVTYPE_FINGER", stack = 1 }),
  -- recipes by profession (subclass 6 alchemy, 4 blacksmithing)
  [13490] = I("Recipe: Greater Stoneshield Potion", 2, 9, 6, { stack = 1 }),
  [12699] = I("Plans: Fiery Plate Gauntlets", 3, 9, 4, { stack = 1 }),
  -- bags, quest items and keys, other, grey junk
  [14046] = I("Runecloth Bag", 1, 1, 0, { equip = "INVTYPE_BAG", stack = 1, family = 0 }),
  [22251] = I("Cenarion Herb Bag", 2, 1, 2, { equip = "INVTYPE_BAG", stack = 1, family = 32 }),
  [18422] = I("Head of Onyxia", 4, 12, 0, { stack = 1 }), [13704] = I("Skeleton Key", 1, 13, 0, { stack = 1 }),
  [6948] = I("Hearthstone", 1, 15, 0, { stack = 1 }), [11285] = I("Jagged Arrow", 2, 6, 2, { stack = 200 }),
  [3300] = I("Rabbit's Foot", 0, 15, 0), [2138] = I("Sharpened Letter Opener", 0, 2, 15, { equip = "INVTYPE_WEAPON", stack = 1 }),
}

local clients = {}
local function mk(name, class, extra)
  local c
  local opts = { name = name, class = class, sources = SOURCES, db = {}, charDB = {}, items = ITEMS,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return ROSTER end,
    sendAddon = function(prefix, msg, chan)
      for _, o in ipairs(clients) do
        if o ~= c then o.fire("CHAT_MSG_ADDON", prefix, msg, chan, name) end
      end
      return 0
    end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  c = FakeGame.newClient(opts)
  clients[#clients + 1] = c
  return c
end

local O = mk("Orla Tidesong", "SHAMAN", { rankIndex = 4, db = { bankAlts = { ["Orla Tidesong"] = true } } })
local G = mk("Grukka Bonesaw", "WARRIOR")
for _, c in ipairs(clients) do
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(30)

local BS = O.ns.bankSort
check(type(BS) == "table" and type(BS.groupOf) == "function" and type(BS.less) == "function",
  "ns.bankSort has the order: groupOf and less")

-- ---------------------------------------------------------------- the order --
-- Every item, shuffled, then put in order: the groups in the agreed order, and within one, by item (A to Z), then
-- higher quality first, then the bigger stack.
local function e(id, count) return { id = id, count = count or 1, quality = ITEMS[id].quality, name = ITEMS[id].name } end
local messy = { e(3300), e(13446, 20), e(12640), e(14047, 7), e(2138), e(18422), e(13463, 20), e(13452, 5),
  e(15062), e(12784), e(14530, 20), e(6948), e(10307, 3), e(14048, 4), e(12359, 20), e(14046), e(13510, 2),
  e(7078, 6), e(12699), e(13931, 10), e(7068, 12), e(14344, 3), e(15417, 9), e(3713, 10), e(16202, 6),
  e(18821), e(12404, 15), e(14152), e(22251), e(13704), e(2447, 14), e(13490), e(20749, 2), e(14047, 20),
  e(10620, 18), e(12205, 8), e(15992, 11), e(8925, 20), e(13464, 6), e(11285, 200), e(13457, 4), e(3825, 6),
  e(18045, 9), e(15564, 3), e(184937), e(15063) }
table.sort(messy, BS.less)
local got = {}
for _, x in ipairs(messy) do got[#got + 1] = BS.groupOf(x.id, x.quality).label .. ": " .. x.name .. " " .. x.count end
local want = {
  "Herbs: Dreamfoil 20", "Herbs: Golden Sansam 6", "Herbs: Peacebloom 14",
  "Metal and stone: Thorium Bar 20", "Metal and stone: Thorium Ore 18",
  "Cloth: Bolt of Runecloth 4", "Cloth: Runecloth 20", "Cloth: Runecloth 7",
  "Leather: Devilsaur Leather 9",
  "Enchanting: Large Brilliant Shard 3", "Enchanting: Lesser Eternal Essence 6",
  "Cooking: Soothing Spices 10", "Cooking: White Spider Meat 8",
  "Elemental: Elemental Fire 12", "Elemental: Essence of Fire 6",
  "Other trade goods: Crystal Vial 20", "Other trade goods: Dense Blasting Powder 11",
  "Flasks: Flask of the Titans 2",
  "Elixirs: Elixir of Fortitude 6", "Elixirs: Elixir of the Mongoose 5",
  "Potions: Greater Fire Protection Potion 4", "Potions: Major Healing Potion 20",
  "Food and drink: Nightfin Soup 10", "Food and drink: Tender Wolf Steak 9",
  "Bandages: Heavy Runecloth Bandage 20",
  "Stones and oils: Brilliant Wizard Oil 2", "Stones and oils: Dense Sharpening Stone 15", "Stones and oils: Rugged Armor Kit 3",
  "Scrolls: Scroll of Stamina IV 3",
  "Other consumables: Chronoboon Displacer 1",
  "Weapons: Arcanite Reaper 1",
  "Head: Lionheart Helm 1", "Chest: Robe of the Archmage 1", "Hands: Devilsaur Gauntlets 1",
  "Legs: Devilsaur Leggings 1", "Rings: Quick Strike Ring 1",
  "Alchemy recipes: Recipe: Greater Stoneshield Potion 1", "Blacksmithing recipes: Plans: Fiery Plate Gauntlets 1",
  "Bags: Cenarion Herb Bag 1", "Bags: Runecloth Bag 1",
  "Quest items and keys: Head of Onyxia 1", "Quest items and keys: Skeleton Key 1",
  "Other: Hearthstone 1", "Other: Jagged Arrow 200",
  "Junk: Rabbit's Foot 1", "Junk: Sharpened Letter Opener 1",
}
for i = 1, math.max(#want, #got) do
  check(got[i] == want[i], "in order, line " .. i .. ": got " .. tostring(got[i]) .. ", want " .. tostring(want[i])
    .. "\n" .. table.concat(got, "\n"))
end
-- one item of two qualities (Forever's own items may share a name): the better first
local a, b = { id = 900001, name = "Gnomish Widget", quality = 2, count = 1 }, { id = 900002, name = "Gnomish Widget", quality = 3, count = 1 }
check(BS.less(b, a) and not BS.less(a, b), "of two items with one name, the higher quality goes first")
-- the order is a strict one: nothing goes before itself
for _, x in ipairs(messy) do check(not BS.less(x, x), "nothing sorts before itself: " .. x.name) end
-- a group's rank says where it goes
check(BS.groupOf(13463).rank < BS.groupOf(13446).rank and BS.groupOf(13446).rank < BS.groupOf(12640).rank
  and BS.groupOf(12640).rank < BS.groupOf(3300, 0).rank, "herbs, then potions, then gear, junk last")
-- an item the game can't say yet goes by its name: any cloth (Runecloth, Felcloth, Mageweave Cloth) is cloth
for i, n in ipairs({ "Runecloth", "Felcloth", "Mageweave Cloth" }) do
  check(BS.groupOf(990000 + i, 1, n).label == "Cloth", n .. " by its name: " .. BS.groupOf(990000 + i, 1, n).label)
end

print("bank-sort: the order ok")

-- ------------------------------------------------------------ the Bank tab --
-- Grukka's Bank tab folds the bank alt's things under the same groups, in the same order, with readable headers; the
-- Name, Rarity, Level and Count headers still sort within a group, and Groups off gives one list.
local function rec(id, count) return { id = id, count = count, name = ITEMS[id].name, quality = ITEMS[id].quality } end
G.db().bank = { source = "alt", by = "Orla Tidesong", updated = now, tabs = {
  { name = "Bags", items = { rec(13446, 40), rec(3300, 2), rec(12784, 1), rec(13463, 20), rec(16202, 6) } },
  { name = "Bank", items = { rec(14047, 120), rec(12640, 1), rec(2447, 14), rec(13457, 4), rec(14048, 8), rec(14344, 3),
    rec(11176, 30) } } } }
G.slash("bank")
local gui = G.ns.ff.ui
local bv = G.ns.ff.panel.views.Bank
bv.master = nil
gui.render(bv)
local function headers(w)
  local out = {}
  for _, d in ipairs(w.items) do if d.header then out[#out + 1] = d.cat end end
  return table.concat(out, ", ")
end
local function under(w, cat)
  local out, inside = {}, false
  for _, d in ipairs(w.items) do
    if d.header then inside = d.cat == cat elseif inside then out[#out + 1] = d.name end
  end
  return table.concat(out, ", ")
end
check(headers(bv) == "Herbs, Cloth, Enchanting, Potions, Weapons, Head, Junk",
  "the Bank tab's groups, in the order: " .. headers(bv))
check(under(bv, "Herbs") == "Dreamfoil, Peacebloom" and under(bv, "Cloth") == "Bolt of Runecloth, Runecloth",
  "by name within a group: " .. under(bv, "Herbs") .. " / " .. under(bv, "Cloth"))
check(under(bv, "Enchanting") == "Dream Dust, Large Brilliant Shard, Lesser Eternal Essence", "A to Z: " .. under(bv, "Enchanting"))
gui.sortBy(bv, "rarity")
check(under(bv, "Enchanting") == "Large Brilliant Shard, Lesser Eternal Essence, Dream Dust",
  "Rarity sorts within the group, best first: " .. under(bv, "Enchanting"))
check(headers(bv) == "Herbs, Cloth, Enchanting, Potions, Weapons, Head, Junk", "and the groups keep their order")
gui.sortBy(bv, "count")
check(under(bv, "Cloth") == "Runecloth, Bolt of Runecloth", "Count: most first, within the group: " .. under(bv, "Cloth"))
gui.sortBy(bv, "name")
-- the picked item says its group
bv.pick = 13463
gui.render(bv)
check(bv.detail.top and bv.detail.top.sub == "Herbs", "the picked item's line under its name is its group: "
  .. tostring(bv.detail.top and bv.detail.top.sub))
-- Groups off: one list, A to Z across them all
FakeGame.click(G, bv.groupsBox)
check(headers(bv) == "" and bv.items[1].name == "Arcanite Reaper" and bv.items[#bv.items].name == "Runecloth",
  "Groups off: one list: " .. tostring(bv.items[1] and bv.items[1].name))
FakeGame.click(G, bv.groupsBox)
check(headers(bv) ~= "", "and back on")
G.slash("bank")

print("bank-sort: the Bank tab ok")

-- ---------------------------------------------------------------- the planner --
-- ns.bankSort.plan(area, contents): the moves that put an area's stacks in the order (each a pickup and a drop, as the
-- game does it: onto an empty slot it moves, onto another item they swap, onto the same item it stacks), and how it
-- ends. area = { { bag, size, family } } (family: what a special bag holds, 0 for a plain one); contents =
-- { [bag] = { [slot] = { id, count } or false } }.
local function s(id, count) return { id = id, count = count or 1 } end
local function plain(bag, size) return { bag = bag, size = size, family = 0 } end
local function lay(final, area)
  local out = {}
  for _, c in ipairs(area) do
    local row = {}
    for slot = 1, c.size do
      local st = final[c.bag] and final[c.bag][slot]
      row[#row + 1] = st and (ITEMS[st.id].name .. " " .. st.count) or "-"
    end
    out[#out + 1] = c.bag .. ": " .. table.concat(row, ", ")
  end
  return table.concat(out, " | ")
end
local A1 = { plain(0, 4) }
-- in order already: nothing to do
local moves, final = BS.plan(A1, { [0] = { s(13463, 20), s(14047, 20), s(13446, 5), false } })
check(#moves == 0 and lay(final, A1) == "0: Dreamfoil 20, Runecloth 20, Major Healing Potion 5, -",
  "in order already: no moves: " .. #moves)
-- two the wrong way round: one swap
moves, final = BS.plan(A1, { [0] = { s(14047, 20), s(13463, 20), s(13446, 5), false } })
check(#moves == 1 and lay(final, A1) == "0: Dreamfoil 20, Runecloth 20, Major Healing Potion 5, -",
  "two the wrong way round: one move: " .. #moves .. " " .. lay(final, A1))
-- three round in a ring: two moves
moves, final = BS.plan(A1, { [0] = { s(13446, 5), s(13463, 20), s(14047, 20), false } })
check(#moves == 2 and lay(final, A1) == "0: Dreamfoil 20, Runecloth 20, Major Healing Potion 5, -",
  "three in a ring: two moves: " .. #moves .. " " .. lay(final, A1))
-- gaps close up, each stack moved once at most
moves, final = BS.plan(A1, { [0] = { false, s(13463, 20), false, s(14047, 20) } })
check(#moves == 2 and lay(final, A1) == "0: Dreamfoil 20, Runecloth 20, -, -", "gaps close: " .. #moves .. " " .. lay(final, A1))
-- like stacks aren't shuffled among themselves
moves = BS.plan(A1, { [0] = { s(14047, 20), s(14047, 20), s(14047, 20), s(14047, 20) } })
check(#moves == 0, "four full stacks of one item: no moves: " .. #moves)
-- partial stacks of one item are put together first (Runecloth stacks to 20): 7 and 5 make 12, then the 20 goes first
local A2 = { plain(0, 4) }
moves, final = BS.plan(A2, { [0] = { s(14047, 7), s(14047, 20), s(14047, 5), s(13463, 3) } })
check(moves[1] and moves[1].from.bag == 0 and moves[1].from.slot == 3 and moves[1].to.slot == 1,
  "the first move stacks the last partial stack onto the first: " .. FakeGame.serialize(moves[1]))
check(#moves == 3 and lay(final, A2) == "0: Dreamfoil 3, Runecloth 20, Runecloth 12, -",
  "then the order: " .. #moves .. " " .. lay(final, A2))
-- three partial stacks that make more than one: 15 + 15 + 15 is 20, 20, 5
moves, final = BS.plan(A2, { [0] = { s(14047, 15), s(14047, 15), s(14047, 15), false } })
check(#moves == 2 and lay(final, A2) == "0: Runecloth 20, Runecloth 20, Runecloth 5, -",
  "15, 15, 15 make 20, 20, 5: " .. #moves .. " " .. lay(final, A2))
-- special bags take what fits them first: herbs into the herb bag (family 32), shards and dust into the enchanting
-- bag (64); the rest in order in the plain bags
local A3 = { plain(0, 4), { bag = 1, size = 2, family = 32 }, { bag = 2, size = 2, family = 64 } }
moves, final = BS.plan(A3, { [0] = { s(14047, 20), s(2447, 14), s(14344, 3), s(13463, 20) }, [1] = { false, false },
  [2] = { false, false } })
check(lay(final, A3) == "0: Runecloth 20, -, -, - | 1: Dreamfoil 20, Peacebloom 14 | 2: Large Brilliant Shard 3, -",
  "special bags first: " .. lay(final, A3))
check(#moves == 3, "three moves: " .. #moves)
-- more herbs than the herb bag holds: the rest go first in the plain bags, in order; nothing that doesn't fit is ever
-- swapped into a herb bag
local A4 = { plain(0, 3), { bag = 1, size = 1, family = 32 } }
moves, final = BS.plan(A4, { [0] = { s(14047, 20), s(13463, 20), false }, [1] = { s(2447, 14) } })
check(lay(final, A4) == "0: Peacebloom 14, Runecloth 20, - | 1: Dreamfoil 20", "herbs over: " .. lay(final, A4))
check(#moves == 2, "two moves: " .. #moves .. " " .. FakeGame.serialize(moves))
local seen = {}
local cur = { [0] = { s(14047, 20), s(13463, 20), false }, [1] = { s(2447, 14) } }
for _, m in ipairs(moves) do
  local moving = cur[m.from.bag][m.from.slot]
  local there = cur[m.to.bag][m.to.slot]
  check(not (m.to.bag == 1 and moving.id == 14047) and not (m.from.bag == 1 and there and there.id == 14047),
    "Runecloth never goes into the herb bag: " .. FakeGame.serialize(m))
  cur[m.from.bag][m.from.slot], cur[m.to.bag][m.to.slot] = there or false, moving
  seen[#seen + 1] = m
end
-- a bag in a bag goes in a plain bag, even a herb bag's (its family says what it holds, not what it fits)
moves, final = BS.plan(A4, { [0] = { s(22251, 1), false, false }, [1] = { false } })
check(lay(final, A4) == "0: Cenarion Herb Bag 1, -, - | 1: -", "a herb bag never goes in a herb bag: " .. lay(final, A4))

print("bank-sort: the planner ok")

-- ------------------------------------------------------------------ the rows --
-- ns.bankSort.rows(area, view): an area's slots in rows as the player sees them (Forever's own UI, branch forever):
-- each bag its own window, 4 a row, filled from its last slot at the bottom right, so the top row holds what's over;
-- the combined bag window 10 a row across every bag, filled the same way; the bank's tabs as one grid, 8 a row; a bank
-- whose tabs are seen one at a time, 14 a row each.
local function rowsText(rows)
  local out = {}
  for _, r in ipairs(rows) do
    local cells = {}
    for _, p in ipairs(r) do cells[#cells + 1] = p.bag .. ":" .. p.slot end
    out[#out + 1] = table.concat(cells, " ")
  end
  return table.concat(out, " | ")
end
-- "bag:a bag:a+1 ... bag:b"
local function run_(bag, a, b)
  local out = {}
  for i = a, b do out[#out + 1] = bag .. ":" .. i end
  return table.concat(out, " ")
end
local function sameRows(got, want, what)
  check(got == want, what .. ":\n got  " .. got .. "\n want " .. want)
end
-- a 14-slot bag (a Runecloth Bag): 2 on top, then rows of 4
sameRows(rowsText(BS.rows({ plain(2, 14) }, "bags")), "2:1 2:2 | " .. run_(2, 3, 6) .. " | " .. run_(2, 7, 10) .. " | "
  .. run_(2, 11, 14), "a 14-slot bag")
-- each bag window on its own: a full backpack row, then a 6-slot bag's 2 and 4
sameRows(rowsText(BS.rows({ plain(0, 4), plain(1, 6) }, "bags")), run_(0, 1, 4) .. " | 1:1 1:2 | " .. run_(1, 3, 6),
  "each bag its own window")
-- the combined window: 16 + 6 = 22 slots, 10 a row, the top row holding the 2 over
local COMBINED = { plain(0, 16), plain(1, 6) }
sameRows(rowsText(BS.rows(COMBINED, "combined")), "0:1 0:2 | " .. run_(0, 3, 12) .. " | " .. run_(0, 13, 16) .. " "
  .. run_(1, 1, 6), "the combined bag window")
-- the bank: its tabs as one grid, 8 a row, the second tab going on along the row the first ends on
sameRows(rowsText(BS.rows({ plain(6, 28), plain(7, 14) }, "bank")), run_(6, 1, 8) .. " | " .. run_(6, 9, 16) .. " | "
  .. run_(6, 17, 24) .. " | " .. run_(6, 25, 28) .. " " .. run_(7, 1, 4) .. " | " .. run_(7, 5, 12) .. " | 7:13 7:14",
  "the bank's tabs as one grid")
-- tabs seen one at a time: 14 a row, each its own
sameRows(rowsText(BS.rows({ plain(6, 20), plain(7, 14) }, "tabs")), run_(6, 1, 14) .. " | " .. run_(6, 15, 20) .. " | "
  .. run_(7, 1, 14), "tabs seen one at a time")
-- which view: the bags' from the game's Combined bags setting, the bank's from whether it shows its tabs as one
check(BS.viewOf("bags") == "bags" and BS.viewOf("bank") == "bank", "separate bag windows and one bank grid: "
  .. tostring(BS.viewOf("bags")) .. ", " .. tostring(BS.viewOf("bank")))
O.opts.cvars = { combinedBags = true }
O.opts.bankTabsApart = true
check(BS.viewOf("bags") == "combined" and BS.viewOf("bank") == "tabs", "Combined bags on, and tabs apart: "
  .. tostring(BS.viewOf("bags")) .. ", " .. tostring(BS.viewOf("bank")))
O.opts.cvars, O.opts.bankTabsApart = nil, nil

print("bank-sort: the rows ok")

-- ---------------------------------------------------------- families on rows --
-- With room, each family (Herbs, Cloth, Potions ...) starts a row as the player sees it, the rest of the row before
-- it left empty; the order is the same. An area says how it's seen (area.view; the bag windows' without one).
local function rowsOf(final, area)
  local out = {}
  for _, r in ipairs(BS.rows(area, area.view)) do
    local cells = {}
    for _, p in ipairs(r) do
      local st = final[p.bag] and final[p.bag][p.slot]
      cells[#cells + 1] = st and (ITEMS[st.id].name .. " " .. st.count) or "-"
    end
    out[#out + 1] = table.concat(cells, ", ")
  end
  return table.concat(out, " | ")
end
-- a bag's slots, listed (the rest empty)
local function bagOf(size, list)
  local out = {}
  for i = 1, size do out[i] = list[i] or false end
  return out
end
-- the backpack: herbs, cloth, a potion and a helm, each family on its own row
local R1 = { plain(0, 16) }
moves, final = BS.plan(R1, { [0] = bagOf(16, { s(12640), s(14047, 20), false, s(13463, 20), s(13446, 5), s(2447, 14) }) })
sameRows(rowsOf(final, R1), "Dreamfoil 20, Peacebloom 14, -, - | Runecloth 20, -, -, - | Major Healing Potion 5, -, -, - | "
  .. "Lionheart Helm 1, -, -, -", "each family on its own row of the backpack")
-- a 14-slot bag's top row holds 2: the herbs start there and run on, the cloth starts the next row
local R2 = { plain(2, 14) }
moves, final = BS.plan(R2, { [2] = bagOf(14, { s(14047, 20), s(2447, 14), s(13464, 6), false, s(13463, 20) }) })
sameRows(rowsOf(final, R2), "Dreamfoil 20, Golden Sansam 6 | Peacebloom 14, -, -, - | Runecloth 20, -, -, - | -, -, -, -",
  "a part-filled top row starts a row too")
-- the combined bag window, 10 a row, its top row 2: herbs fill it, cloth and the potion start the next rows
local R3 = { plain(0, 16), plain(1, 6), view = "combined" }
moves, final = BS.plan(R3, { [0] = bagOf(16, { s(13446, 5), false, s(14047, 20), s(13463, 20) }), [1] = bagOf(6, { s(2447, 14) }) })
sameRows(rowsOf(final, R3), "Dreamfoil 20, Peacebloom 14 | Runecloth 20, -, -, -, -, -, -, -, -, - | "
  .. "Major Healing Potion 5, -, -, -, -, -, -, -, -, -", "rows of the combined window")
-- the bank's tabs as one grid, 8 a row: the second tab goes on along the first's last row, and a family starts where
-- a row does, whichever tab that is
local R4 = { plain(6, 12), plain(7, 6), view = "bank" }
moves, final = BS.plan(R4, { [6] = bagOf(12, { s(13510, 2), s(12359, 20), false, s(14047, 20), s(10620, 18) }),
  [7] = bagOf(6, {}) })
sameRows(rowsOf(final, R4), "Thorium Bar 20, Thorium Ore 18, -, -, -, -, -, - | Runecloth 20, -, -, -, -, -, -, - | "
  .. "Flask of the Titans 2, -", "rows of the bank's grid, across its tabs")
-- special bags still take what fits them first; the rows are the plain bags'
local R5 = { plain(0, 8), { bag = 1, size = 4, family = 32 } }
moves, final = BS.plan(R5, { [0] = bagOf(8, { s(14047, 20), s(13463, 20), s(13446, 5), s(2447, 14) }), [1] = bagOf(4, {}) })
sameRows(rowsOf(final, R5), "Runecloth 20, -, -, - | Major Healing Potion 5, -, -, - | Dreamfoil 20, Peacebloom 14, -, -",
  "the herb bag first, then each family on its own row")

print("bank-sort: families on rows ok")

-- -------------------------------------------------------- when room is short --
-- Without room for every family's rows: the breaks between the big sections (trade goods, consumables, gear, recipes,
-- the rest) first; then those between families, the larger families' first; the rest packed. A sort never fails
-- for want of room, and the order is the same either way.
-- 8 slots, 5 stacks: trade goods (metal, cloth, leather) and consumables (an elixir, a potion). The consumables get
-- their own row; no family break fits after that.
local F1 = { plain(0, 8) }
moves, final = BS.plan(F1, { [0] = bagOf(8, { s(13446, 20), s(15417, 9), s(13452, 5), s(14047, 20), s(12359, 20) }) })
sameRows(rowsOf(final, F1), "Thorium Bar 20, Runecloth 20, Devilsaur Leather 9, - | Elixir of the Mongoose 5, "
  .. "Major Healing Potion 20, -, -", "the sections' break first")
-- the bank's grid, 16 slots: herbs (1 stack), metal (1), cloth (5). One family break fits: the cloth's, the largest.
local F2 = { plain(6, 16), view = "bank" }
moves, final = BS.plan(F2, { [6] = bagOf(16, { s(14047, 20), s(13463, 20), s(14047, 20), s(14048, 4), s(12359, 20),
  s(14047, 20), s(14047, 20) }) })
sameRows(rowsOf(final, F2), "Dreamfoil 20, Thorium Bar 20, -, -, -, -, -, - | Bolt of Runecloth 4, Runecloth 20, "
  .. "Runecloth 20, Runecloth 20, Runecloth 20, -, -, -", "the largest family's break next")
-- full: no room for any break, packed in the order
local F3 = { plain(0, 4) }
moves, final = BS.plan(F3, { [0] = { s(13446, 20), s(12640), s(14047, 20), s(13463, 20) } })
sameRows(rowsOf(final, F3), "Dreamfoil 20, Runecloth 20, Major Healing Potion 20, Lionheart Helm 1", "full: packed")

print("bank-sort: when room is short ok")

-- ------------------------------------------------------------------ the tabs --
-- Forever's bank shows its tabs as one grid (8 a row, 88 a page), so a tab's edge can't be seen: a section starts a
-- row, never a tab. A bank whose tabs are seen one at a time gives each big section its own tab, in the order, when
-- it fits whole in one; else rows.
local function dashes(n)
  local out = {}
  for i = 1, n do out[i] = "-" end
  return table.concat(out, ", ")
end
-- Forever's: two tabs of 12, as one grid. The potions start the second row, in the first tab.
local T1 = { plain(6, 12), plain(7, 12), view = "bank" }
moves, final = BS.plan(T1, { [6] = bagOf(12, { s(13446, 20), false, s(2447, 14) }), [7] = bagOf(12, { s(13457, 4), s(13463, 20) }) })
sameRows(rowsOf(final, T1), "Dreamfoil 20, Peacebloom 14, " .. dashes(6) .. " | Greater Fire Protection Potion 4, "
  .. "Major Healing Potion 20, " .. dashes(6) .. " | " .. dashes(8), "Forever's bank: the consumables start a row, not a tab")
-- tabs seen apart, two of 28: the consumables take the second tab
local T2 = { plain(6, 28), plain(7, 28), view = "tabs" }
moves, final = BS.plan(T2, { [6] = bagOf(28, { s(13446, 20), s(13464, 6), s(2447, 14) }), [7] = bagOf(28, { s(13457, 4), s(13463, 20) }) })
sameRows(rowsOf(final, T2), "Dreamfoil 20, Golden Sansam 6, Peacebloom 14, " .. dashes(11) .. " | " .. dashes(14) .. " | "
  .. "Greater Fire Protection Potion 4, Major Healing Potion 20, " .. dashes(12) .. " | " .. dashes(14),
  "tabs seen apart: the consumables' own tab")
-- tabs of 28 and 14, 15 potions: too many for the second tab whole, so they start the next row instead
local T3 = { plain(6, 28), plain(7, 14), view = "tabs" }
local pots = { s(2447, 14), s(13463, 20) }
for i = 1, 15 do pots[#pots + 1] = s(13446, 20) end
moves, final = BS.plan(T3, { [6] = bagOf(28, pots), [7] = bagOf(14, {}) })
local fifteen = {}
for i = 1, 14 do fifteen[i] = "Major Healing Potion 20" end
sameRows(rowsOf(final, T3), "Dreamfoil 20, Peacebloom 14, " .. dashes(12) .. " | " .. table.concat(fifteen, ", ") .. " | "
  .. "Major Healing Potion 20, " .. dashes(13), "a section too big for a tab: rows")

print("bank-sort: the tabs ok")

-- -------------------------------------------------------------- fewest moves --
-- The rows cost no extra moves: each stack out of place moves once (onto a free slot, or a swap that sends the other
-- on its way), and an area already in its rows needs none.
local MESSY_R1 = { [0] = bagOf(16, { s(12640), s(14047, 20), false, s(13463, 20), s(13446, 5), s(2447, 14) }) }
moves, final = BS.plan(R1, MESSY_R1)
check(#moves == 5, "five stacks out of place, five moves: " .. #moves .. " " .. FakeGame.serialize(moves))
check(#BS.plan(R1, final) == 0, "in its rows already: no moves")
for _, case in ipairs({ { F2, "the largest family's rows" }, { T2, "a section's own tab" }, { R4, "the bank's grid" } }) do
  local area = case[1]
  local cont = {}
  for _, c in ipairs(area) do cont[c.bag] = bagOf(c.size, {}) end
  cont[area[1].bag] = bagOf(area[1].size, { s(14047, 20), s(13446, 20), s(13463, 20), s(12359, 20), s(13510, 2) })
  local m, f = BS.plan(area, cont)
  check(#m <= 5 and #BS.plan(area, f) == 0, case[2] .. ": at most a move a stack, then none: " .. #m)
end

print("bank-sort: fewest moves ok")

-- ------------------------------------------------------------------ the Sort --
-- The bank alt's Sort moves their real bags and bank into the order, one move at a time: each pickup and drop waits for
-- the last move's slots to unlock (the server's answer). Orla's backpack (8 slots) and herb bag (4), and her bank's
-- first tab (bag 6, 12 slots), all in a mess.
local function messy()
  O.opts.bags = {
    [0] = { s(14047, 7), s(13446, 20), false, s(2447, 14), s(12640, 1), s(14047, 20), s(3300, 1), s(14047, 5) },
    [1] = { false, s(13463, 20), false, false },
    [6] = { s(15417, 9), false, s(12359, 20), s(13510, 2), false, s(12784, 1), s(7068, 12), s(14344, 3), false,
      s(13452, 5), s(10620, 18), false },
  }
end
O.opts.bagFamilies = { [1] = 32 }
O.opts.bankBags = { 6 }
-- The bags are seen as bag windows, 4 a row: the backpack's two rows hold the cloth, then the consumables' row (room
-- for the one section break only). The bank's tab is seen 8 a row: the trade goods' row, then the consumables' (and
-- the gear, with no room for a third row).
local BAGS = { plain(0, 8), { bag = 1, size = 4, family = 32 } }
local BANK = { plain(6, 12), view = "bank" }
local SORTED_BAGS = "0: Runecloth 20, Runecloth 12, -, -, Major Healing Potion 20, Lionheart Helm 1, Rabbit's Foot 1, - | "
  .. "1: Dreamfoil 20, Peacebloom 14, -, -"
local SORTED_BANK = "6: Thorium Bar 20, Thorium Ore 18, Devilsaur Leather 9, Large Brilliant Shard 3, Elemental Fire 12, "
  .. "-, -, -, Flask of the Titans 2, Elixir of the Mongoose 5, Arcanite Reaper 1, -"
local function said(c, text, from)
  for i = (from or 0) + 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end
local function copyBags()
  local out = {}
  for bag, list in pairs(O.opts.bags) do
    out[bag] = {}
    for i, st in pairs(list) do out[bag][i] = st and { id = st.id, count = st.count } or false end
  end
  return out
end

messy()
O.openBank()
run(1)
local planned = #BS.plan(BAGS, copyBags()) + #BS.plan(BANK, copyBags())
O.moves = 0
local seen = #O.chat
local began = now
O.db().bank = nil
O.slash("sort")
run(0.35)
check(tostring(BS.status()):match("^Sorting: %d+ of " .. planned .. "$"), "a progress line while it works: " .. tostring(BS.status()))
run(60)
check(lay(O.opts.bags, BANK) == SORTED_BANK, "the bank is in order: " .. lay(O.opts.bags, BANK))
check(lay(O.opts.bags, BAGS) == SORTED_BAGS, "the bags are in order: " .. lay(O.opts.bags, BAGS))
check(O.moves == planned, "in the planned moves: " .. O.moves .. " of " .. planned)
check(O.maxInFlight == 1 and O.lockViolations == 0, "one move at a time, each waiting for its slots to unlock: "
  .. O.maxInFlight .. " at once, " .. O.lockViolations .. " on a locked slot")
check(O.misfits == 0 and O.cursor == nil, "nothing put where it doesn't fit, nothing left on the cursor")
check(BS.status() == "Sorted: " .. planned .. " moves", "then the result in a few words: " .. tostring(BS.status()))
check(said(O, "Sorted: " .. planned .. " moves", seen), "/ff sort says it in chat too")
-- the bank alt's record is taken (and shared) as after any change
local shared = O.db().bank
check(shared and shared.source == "alt" and shared.updated > began and #shared.tabs == 2,
  "the bank alt's record is taken again after it: " .. FakeGame.serialize(shared and shared.updated))
-- sorted already: nothing moves
O.moves = 0
O.slash("sort")
run(30)
check(O.moves == 0 and BS.status() == "Already in order", "sorted already: " .. tostring(BS.status()))

print("bank-sort: the Sort ok")

-- ----------------------------------------------------- what it never does --
-- The bank only while it's open; the bags any time.
messy()
local bankBefore = lay(O.opts.bags, BANK)
O.closeBank()
run(1)
O.uiErrors = {}
O.slash("sort")
run(60)
check(lay(O.opts.bags, BAGS) == SORTED_BAGS, "with the bank shut, the bags are sorted: " .. lay(O.opts.bags, BAGS))
check(lay(O.opts.bags, BANK) == bankBefore and #O.uiErrors == 0, "and the bank isn't touched: " .. lay(O.opts.bags, BANK))

-- Never in combat: it won't start, and stops when a fight starts, nothing left on the cursor.
messy()
O.openBank()
run(1)
O.combat = true
seen = #O.chat
O.slash("sort")
check(said(O, "Not in combat.", seen) and BS.run == nil, "in combat it won't start")
O.combat = false
O.slash("sort")
run(1)
check(BS.run ~= nil, "out of combat it starts")
O.combat = true
O.fire("PLAYER_REGEN_DISABLED")
run(5)
check(BS.run == nil and BS.status() == "Stopped: combat." and O.cursor == nil, "a fight stops it: " .. tostring(BS.status()))
O.combat = false

-- Never with something on the cursor: it won't start; if the player picks something up, it stops and leaves it be.
messy()
O.env.C_Container.PickupContainerItem(0, 5) -- Orla holds her Lionheart Helm
seen = #O.chat
O.slash("sort")
check(said(O, "Put down what you're holding first.", seen) and BS.run == nil, "holding something, it won't start")
O.env.ClearCursor()
O.slash("sort")
run(1.5)
check(BS.run ~= nil, "it's under way")
run(0.31) -- the last move's slots unlock
local free
for slot = 1, 8 do
  if O.opts.bags[0][slot] and not O.locks["0:" .. slot] then free = slot break end
end
O.env.C_Container.PickupContainerItem(0, free)
local held = O.cursor and O.cursor.id
run(5)
check(BS.run == nil and BS.status() == "Stopped: you picked something up.", "the player picking something up stops it: "
  .. tostring(BS.status()))
check(O.cursor and O.cursor.id == held, "and what they hold stays theirs")
O.env.ClearCursor()

-- The bank closing stops it.
messy()
O.slash("sort")
run(1)
O.closeBank()
run(5)
check(BS.run == nil and BS.status() == "Stopped: the bank closed." and O.cursor == nil, "the bank closing stops it: "
  .. tostring(BS.status()))
O.openBank()

-- A move the server turns down stops it, nothing on the cursor.
messy()
O.moveFails = true
O.slash("sort")
run(30)
check(BS.run == nil and BS.status() == "Stopped: a move didn't work." and O.cursor == nil, "a move that doesn't take stops it: "
  .. tostring(BS.status()))
O.moveFails = false

-- Only the bank alt sorts.
G.opts.bags = { [0] = { s(14047, 20), s(13463, 20) } }
seen = #G.chat
G.slash("sort")
run(10)
check(said(G, "Only the bank alt sorts.", seen) and G.opts.bags[0][1].id == 14047, "Grukka isn't the bank alt: nothing moves")

print("bank-sort: the rules ok")

-- --------------------------------------------------------------- the Option --
-- Options > Character: "Sort the bank when I open it", under Bank alt, on the bank alt only, off to start. Ticked,
-- opening the bank sorts it (and the bags).
local function shown(f) return f and f._shown and true or false end
G.slash("options")
check(not shown(G.ns.ff.panel.options.sortOnOpen), "Grukka's Options have no such tick")
G.slash("options")
O.closeBank()
O.slash("options")
local tick = O.ns.ff.panel.options.sortOnOpen
check(shown(tick) and tick.label._text == "Sort the bank when I open it", "the bank alt's Options have it: "
  .. tostring(tick and tick.label._text))
check(not tick:GetChecked() and not BS.sortsOnOpen(), "off to start")
local bankAltBox = O.ns.ff.panel.options.bankAlt
check(tick:GetLeft() > bankAltBox:GetLeft() and tick:GetTop() < bankAltBox:GetTop(), "under Bank alt, a little in")
local section = O.ns.ff.panel.options.characterSection
check(tick:GetBottom() >= section:GetBottom(), "inside its section")
-- off: opening the bank leaves it be
messy()
O.moves = 0
O.openBank()
run(30)
check(O.moves == 0 and lay(O.opts.bags, BANK) ~= SORTED_BANK, "unticked, opening the bank sorts nothing")
O.closeBank()
FakeGame.click(O, tick)
check(tick:GetChecked() and BS.sortsOnOpen(), "ticked")
O.slash("options")
O.openBank()
run(60)
check(lay(O.opts.bags, BANK) == SORTED_BANK and lay(O.opts.bags, BAGS) == SORTED_BAGS,
  "ticked, opening the bank sorts it and the bags: " .. lay(O.opts.bags, BANK))
-- kept for this character only
check(O.env.FantasyForceCharDB.sortOnOpen == true, "kept per character")

print("bank-sort: the option ok")

-- -------------------------------------------------------------- the buttons --
-- Sort looks like the game's own clean-up button (the bag window's broom, 28 by 26), with a tooltip: beside the game's
-- bags and bank windows while they're open (our own frames, placed by reading where those windows are: nothing
-- written to them), and on the Bank tab. Only on the bank alt.
O.closeBank()
BS.setSortsOnOpen(false)
run(5)
local function side(c, which) return c.env["FantasyForceSort" .. which] end
check(not shown(side(O, "Bags")) and not shown(side(O, "Bank")), "nothing beside closed bags and bank")
-- the bags: just left of the topmost bag window (the herb bag's, over the backpack's), at its top
O.openBags()
local sb, top = side(O, "Bags"), O.env.ContainerFrame2
check(shown(sb) and shown(top), "opening the bags shows Sort beside them")
check(sb:GetRight() <= top:GetLeft() and sb:GetRight() >= top:GetLeft() - 8 and sb:GetTop() <= top:GetTop()
  and sb:GetTop() >= top:GetTop() - 40, "just left of the topmost bag window, at its top")
check(sb:GetParent() ~= top and sb.icon and sb.icon._atlas == "bags-button-autosort-up", "our own frame, the game's broom")
check(sb:GetWidth() == 28 and sb:GetHeight() == 26, "at the game's size")
sb._scripts.OnMouseDown(sb)
check(sb.icon._atlas == "bags-button-autosort-down", "pressed as the game's is")
sb._scripts.OnMouseUp(sb)
check(sb.icon._atlas == "bags-button-autosort-up", "and back up")
-- a client without that atlas gets the broom icon
O.opts.noAtlases = { ["bags-button-autosort-up"] = true }
local plain = BS.makeButton(O.env.UIParent, 28, 26)
check(plain.icon._texture == "Interface\\Icons\\INV_Pet_Broom" and not plain.icon._atlas, "without it, the broom icon")
plain:Hide()
O.opts.noAtlases = nil
O.closeBags()
check(not shown(sb), "closing the bags hides it")
-- the bank's, right of the bank window at its top; clicking it sorts (with the Guild Bank window off: while that's open
-- beside the bank, its own Sort is the one, and this one steps aside)
messy()
O.openBags()
O.openBank()
run(1)
local gb = O.ns.bankView.window
check(gb and gb.frame:IsShown() and not shown(side(O, "Bank")) and shown(gb.sortButton)
  and gb.sortButton.icon._atlas == "bags-button-autosort-up", "the Guild Bank window open: its Sort, none beside the bank")
O.closeBank()
O.ns.bankView.setOpensAtBank(false)
O.openBank()
run(1)
local kb, bankWin = side(O, "Bank"), O.env.BankFrame
check(shown(kb) and kb:GetLeft() >= bankWin:GetRight() and kb:GetLeft() <= bankWin:GetRight() + 8
  and kb:GetTop() <= bankWin:GetTop() and kb:GetTop() >= bankWin:GetTop() - 40, "Sort just right of the bank window")
O.moves = 0
FakeGame.click(O, kb)
run(0.35)
local line = kb.line
check(shown(line) and tostring(line._text):match("^Sorting: %d+ of %d+$"), "the progress line beside it: " .. tostring(line and line._text))
for _ = 1, 120 do
  if not BS.run then break end
  run(0.5)
end
check(lay(O.opts.bags, BANK) == SORTED_BANK and lay(O.opts.bags, BAGS) == SORTED_BAGS, "its click sorts the bank and bags")
check(shown(line) and line._text == "Sorted: " .. O.moves .. " moves", "then the result: " .. tostring(line._text))
run(10)
check(not shown(line), "which goes after a few seconds")
O.closeBank()
check(not shown(kb), "closing the bank hides it")
O.closeBags()
-- nothing written to the game's frames, nothing hooked
check(#O.taint == 0, "nothing of the game's tainted: " .. table.concat(O.taint, "; "))
-- Grukka never sees them
G.openBags()
G.openBank()
run(1)
check(not shown(side(G, "Bags")) and not shown(side(G, "Bank")), "not on Grukka")
G.closeBags()
G.closeBank()

-- The Bank tab: the broom at the right of its search row, on the bank alt only; while it sorts, the footer says how far.
O.closeBank()
messy()
O.slash("bank")
local ov = O.ns.ff.panel.views.Bank
O.ns.ff.ui.render(ov)
check(shown(ov.sortButton) and ov.sortButton.icon._atlas == "bags-button-autosort-up", "the Bank tab has Sort")
check(ov.sortButton:GetLeft() > ov.groupsBox:GetLeft(), "right of Groups")
O.moves = 0
FakeGame.click(O, ov.sortButton)
run(0.35)
check(tostring(ov.footer and ov.footer._text):match("Sorting: %d+ of %d+"), "the footer says how far: "
  .. tostring(ov.footer and ov.footer._text))
for _ = 1, 120 do
  if not BS.run then break end
  run(0.5)
end
check(lay(O.opts.bags, BAGS) == SORTED_BAGS, "with the bank shut, the Bank tab's Sort sorts the bags")
check(tostring(ov.footer._text):find("Sorted: " .. O.moves .. " moves", 1, true), "then the result: " .. tostring(ov.footer._text))
run(10)
check(not tostring(ov.footer._text):find("Sorted", 1, true), "and back to its count: " .. tostring(ov.footer._text))
O.slash("bank")
G.slash("bank")
local gv = G.ns.ff.panel.views.Bank
G.ns.ff.ui.render(gv)
check(not shown(gv.sortButton), "Grukka's Bank tab has no Sort")
G.slash("bank")

print("bank-sort: the buttons ok")

-- ------------------------------------------------------------------ the Grid --
-- The Bank tab's Grid (bag slots) shows the same rows as the bank alt's sorted bank: 8 a row, as Forever's bank, each
-- family starting a row, no headers (the list keeps them). Groups off: one run, A to Z.
local function gridRows(w)
  local out = {}
  for _, d in ipairs(w.items) do
    check(not d.header, "no headers in the Grid: " .. tostring(d.cat))
    if d.slots then
      local names = {}
      for _, e in ipairs(d.slots) do names[#names + 1] = e.name end
      out[#out + 1] = table.concat(names, ", ")
    end
  end
  return table.concat(out, " | ")
end
-- the names in each row of an area, empty rows left out
local function nameRows(final, area)
  local out = {}
  for _, r in ipairs(BS.rows(area, area.view)) do
    local names = {}
    for _, p in ipairs(r) do
      local st = final[p.bag] and final[p.bag][p.slot]
      if st then names[#names + 1] = ITEMS[st.id].name end
    end
    if #names > 0 then out[#out + 1] = table.concat(names, ", ") end
  end
  return table.concat(out, " | ")
end
-- Orla sorts a bank tab of 40 with room for every family's row; her Bank tab's Grid on Bank shows those rows
O.opts.bags[6] = bagOf(40, { s(13446, 20), s(14048, 4), s(12784), s(2447, 14), s(11176, 20), s(13457, 4), s(14344, 3),
  s(14047, 20), s(16202, 6), s(13463, 20) })
O.openBank()
run(1)
O.slash("sort")
for _ = 1, 120 do
  if not BS.run then break end
  run(0.5)
end
local ROOMY = { { bag = 6, size = 40, family = 0 }, view = "bank" }
local bankRows = nameRows(O.opts.bags, ROOMY)
sameRows(bankRows, "Dreamfoil, Peacebloom | Bolt of Runecloth, Runecloth | Dream Dust, Large Brilliant Shard, "
  .. "Lesser Eternal Essence | Greater Fire Protection Potion, Major Healing Potion | Arcanite Reaper",
  "Orla's bank, each family on its own row")
O.slash("bank")
local ov = O.ns.ff.panel.views.Bank
O.ns.ff.ui.state().bankGrid = true
ov.master = "Bank"
O.ns.ff.ui.render(ov)
sameRows(gridRows(ov), bankRows, "the Grid shows the bank's rows")
-- a family longer than a row runs on to the next, and the next family starts a new row
G.db().bank = { source = "alt", by = "Orla Tidesong", updated = now, tabs = { { name = "Bank", items = { rec(13463, 20),
  rec(14047, 40), rec(14048, 8), rec(13446, 5), { id = 990201, count = 20, name = "Linen Cloth" },
  { id = 990202, count = 20, name = "Wool Cloth" }, { id = 990203, count = 20, name = "Silk Cloth" },
  { id = 990204, count = 20, name = "Mageweave Cloth" }, { id = 990205, count = 20, name = "Felcloth" },
  { id = 990206, count = 20, name = "Mooncloth" }, { id = 990207, count = 20, name = "Netherweave Cloth" } } } } }
G.slash("bank")
local gw = G.ns.ff.panel.views.Bank
G.ns.ff.ui.state().bankGrid = true
gw.master = nil
G.ns.ff.ui.render(gw)
sameRows(gridRows(gw), "Dreamfoil | Bolt of Runecloth, Felcloth, Linen Cloth, Mageweave Cloth, Mooncloth, "
  .. "Netherweave Cloth, Runecloth, Silk Cloth | Wool Cloth | Major Healing Potion", "8 a row, a family's rows its own")
-- a row of 8 fits the list, clear of its scroll bar
local eighth
for _, r in ipairs(gw.rows) do
  if r.slots and r.slots[8] and shown(r.slots[8]) then eighth = r.slots[8] break end
end
check(eighth and eighth:GetRight() <= gw.list:GetRight() and eighth:GetLeft() > gw.list:GetLeft(),
  "the eighth slot inside the list: " .. tostring(eighth and eighth:GetRight()) .. " of " .. tostring(gw.list:GetRight()))
-- Groups off: one run, A to Z, 8 a row
FakeGame.click(G, gw.groupsBox)
sameRows(gridRows(gw), "Bolt of Runecloth, Dreamfoil, Felcloth, Linen Cloth, Mageweave Cloth, Major Healing Potion, "
  .. "Mooncloth, Netherweave Cloth | Runecloth, Silk Cloth, Wool Cloth", "Groups off: packed")
FakeGame.click(G, gw.groupsBox)
-- the list keeps its headers
G.ns.ff.ui.state().bankGrid = nil
G.ns.ff.ui.render(gw)
check(headers(gw) == "Herbs, Cloth, Potions", "the list keeps its headers: " .. headers(gw))
G.slash("bank")
O.ns.ff.ui.state().bankGrid = nil
O.slash("bank")
O.closeBank()
check(#O.taint == 0, "nothing of the game's tainted: " .. table.concat(O.taint, "; "))

print("bank-sort: the Grid ok")
