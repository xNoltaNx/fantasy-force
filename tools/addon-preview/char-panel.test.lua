-- The character panel (CharPanel.lua, CharData.lua): your gear by slot with its rarity colour and enchant, the
-- enchant chevrons (missing ones, the best for your class and role, who in the guild can make them), your stats with
-- your class's best at the top, the portrait, and its ways in and out (/ff char, the key, the FF window's button, the
-- game's character window). Never a write to anything of the game's.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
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
-- text as the player reads it: no colours, inline icons or link codes
local function plain(s)
  return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h", ""):gsub("|h", ""))
end

-- A level 60 mage's gear as Forever has it today (dungeon sets, Onyxia): the bracers and the staff without an
-- enchant, the rest enchanted.
local ITEMS = {
  [16686] = { name = "Magister's Crown", quality = 3, ilvl = 61, equip = "INVTYPE_HEAD" },
  [17109] = { name = "Choker of Enlightenment", quality = 4, ilvl = 66, equip = "INVTYPE_NECK" },
  [16689] = { name = "Magister's Mantle", quality = 3, ilvl = 59, equip = "INVTYPE_SHOULDER" },
  [17078] = { name = "Sapphiron Drape", quality = 4, ilvl = 63, equip = "INVTYPE_CLOAK" },
  [14152] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, equip = "INVTYPE_ROBE" },
  [16683] = { name = "Magister's Bindings", quality = 3, ilvl = 57, equip = "INVTYPE_WRIST" },
  [16684] = { name = "Magister's Gloves", quality = 3, ilvl = 59, equip = "INVTYPE_HAND" },
  [16685] = { name = "Magister's Belt", quality = 3, ilvl = 58, equip = "INVTYPE_WAIST" },
  [16687] = { name = "Magister's Leggings", quality = 3, ilvl = 60, equip = "INVTYPE_LEGS" },
  [16682] = { name = "Magister's Boots", quality = 3, ilvl = 59, equip = "INVTYPE_FEET" },
  [18406] = { name = "Dragonslayer's Signet", quality = 4, ilvl = 74, equip = "INVTYPE_FINGER" },
  [13001] = { name = "Maiden's Circle", quality = 3, ilvl = 63, equip = "INVTYPE_FINGER" },
  [12930] = { name = "Briarwood Reed", quality = 3, ilvl = 65, equip = "INVTYPE_TRINKET" },
  [13968] = { name = "Eye of the Beast", quality = 3, ilvl = 62, equip = "INVTYPE_TRINKET" },
  [18534] = { name = "Rod of the Ogre Magi", quality = 3, ilvl = 62, equip = "INVTYPE_2HWEAPON" },
  [13938] = { name = "Bonecreeper Stylus", quality = 3, ilvl = 61, equip = "INVTYPE_RANGED" },
  [12345] = { name = "Draconian Deflector", quality = 3, ilvl = 60, equip = "INVTYPE_SHIELD" },
  [12346] = { name = "Ironfoe", quality = 4, ilvl = 60, equip = "INVTYPE_WEAPONMAINHAND" },
}
-- slot id -> { item id, enchant id }: wrist (9) and the staff (16) have none; the robe has Greater Stats (1891), the
-- cloak +5 all resistances (1888), the gloves and boots one each, the necklace a Forever enchant the table doesn't
-- know (its name comes from the item's tooltip)
local GEAR = {
  [1] = { 16686 }, [2] = { 17109, 7501 }, [3] = { 16689 }, [15] = { 17078, 1888 }, [5] = { 14152, 1891 },
  [9] = { 16683 }, [10] = { 16684, 931 }, [6] = { 16685 }, [7] = { 16687 }, [8] = { 16682, 929 },
  [11] = { 18406 }, [12] = { 13001 }, [13] = { 12930 }, [14] = { 13968 }, [16] = { 18534 }, [18] = { 13938 },
}
-- the green line each enchant puts on the item's tooltip, as the game shows it
local ENCHANT_LINES = { [1888] = "+5 All Resistances", [1891] = "+4 All Stats", [931] = "+1% Attack and Casting Speed",
  [929] = "+7 Stamina", [7501] = "+6 Spell Power" }

local function mk(name, class, extra)
  local opts = { name = name, class = class, sources = SOURCES, db = {}, charDB = {}, items = ITEMS, level = 60,
    race = { "Troll", "Troll" }, rankName = "Officer", rankIndex = 1,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return {} end, sendAddon = function() return 0 end, equipped = GEAR, enchantLines = ENCHANT_LINES }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  run(30)
  return c
end

local A = mk("Azujin Rimetusk", "MAGE")
local C = A.ns.char
check(type(C) == "table", "CharPanel.lua gives ns.char")

-- ---------------------------------------------------------------- item links --
do
  local l = C.parseLink("|cffa335ee|Hitem:17078:1888:0:0:0:0:0:0:60:0:0:0:0|h[Sapphiron Drape]|h|r")
  check(l and l.id == 17078, "the item id from a link")
  check(l.enchant == 1888, "the enchant id is the link's second field: " .. tostring(l.enchant))
  check(l.quality == 4, "the quality: " .. tostring(l.quality))
  l = C.parseLink("|cff0070dd|Hitem:99999:::::::|h[Unknown Thing]|h|r")
  check(l.quality == 3, "the quality from the link's colour when the game hasn't the item yet: " .. tostring(l.quality))
  l = C.parseLink("|cff0070dd|Hitem:16683::::::::60:::::|h[Magister's Bindings]|h|r")
  check(l.id == 16683 and l.enchant == nil, "an empty enchant field is no enchant")
  l = C.parseLink("|cffffffff|Hitem:2589:0:0:0|h[Linen Cloth]|h|r")
  check(l.enchant == nil, "a zero enchant field is no enchant")
  check(C.parseLink(nil) == nil and C.parseLink("|Hspell:123|h[x]|h") == nil, "no item, no answer")
end

-- -------------------------------------------------------- gear and enchants --
local function rowOf(c, key)
  for _, r in ipairs(c.ns.char.gear()) do if r.key == key then return r end end
end
do
  local rows = C.gear()
  check(#rows == 17, "a row for every slot, head to ranged: " .. #rows)
  check(rows[1].key == "head" and rows[#rows].key == "ranged", "in the game's order, head first, ranged last")
  local wrist, staff, cloak, neck = rowOf(A, "wrist"), rowOf(A, "mainhand"), rowOf(A, "back"), rowOf(A, "neck")
  check(wrist.item and wrist.item.name == "Magister's Bindings", "the item in the slot")
  check(wrist.enchantable and wrist.missing, "bracers with no enchant are missing one")
  check(staff.missing and staff.kind == "2h", "a two-hander is a 2H weapon, and missing its enchant")
  check(cloak.enchantable and not cloak.missing and cloak.enchantText == "+5 All Resistances",
    "an enchanted cloak names its enchant from the table: " .. tostring(cloak.enchantText))
  check(not neck.missing and neck.enchantText == "+6 Spell Power",
    "an enchant the table doesn't know is named from the item's tooltip: " .. tostring(neck.enchantText))
  local head, ranged, offhand = rowOf(A, "head"), rowOf(A, "ranged"), rowOf(A, "offhand")
  check(not head.enchantable and not head.missing, "Enchanting can't enchant a helm: no chevron, never missing")
  check(not ranged.enchantable, "nor a wand")
  check(offhand.item == nil and not offhand.missing, "an empty slot is never missing an enchant")
  local n = 0
  for _, r in ipairs(rows) do if r.missing then n = n + 1 end end
  check(n == 2, "two slots missing an enchant: " .. n)
  check(C.missingCount() == 2, "and the count says so")
end
-- a warrior's shield and one-hander
do
  local W = mk("Grukka Bonesaw", "WARRIOR", { race = { "Orc", "Orc" },
    equipped = { [16] = { 12346, 1900 }, [17] = { 12345 }, [5] = { 14152 } } })
  local mh, oh = rowOf(W, "mainhand"), rowOf(W, "offhand")
  check(mh.kind == "weapon" and not mh.missing and mh.enchantText == "Crusader", "a one-hander with Crusader")
  check(oh.kind == "shield" and oh.missing, "a shield without an enchant is missing one")
end

-- ------------------------------------------------------------ best enchants --
local function names(list)
  local out = {}
  for _, e in ipairs(list) do out[#out + 1] = e.name end
  return table.concat(out, ", ")
end
do
  check(C.role() == "caster", "a mage is a caster: " .. tostring(C.role()))
  local bracer = C.bestEnchants("bracer", "MAGE", "caster")
  check(bracer[1] and bracer[1].name == "Greater Spellpower" and bracer[1].effect == "+16 Spell Power",
    "a mage's best bracer enchant is Greater Spellpower: " .. names(bracer))
  check(#bracer <= 3, "three at most")
  local staff = C.bestEnchants("2h", "MAGE", "caster")
  check(staff[1].name == "Spellblasting", "a caster's two-hander: Spellblasting first: " .. names(staff))
  local gloves = names(C.bestEnchants("gloves", "MAGE", "caster"))
  check(gloves:find("Minor Haste", 1, true) and gloves:find("Arcane Power", 1, true), "a mage's gloves: Minor Haste and Arcane Power: " .. gloves)
  check(not gloves:find("Fire Power", 1, true), "never a formula nobody can get today (Ahn'Qiraj isn't open)")
  check(not names(C.bestEnchants("weapon", "MAGE", "caster")):find("^Spell Power"), "nor Molten Core's")
  check(not names(C.bestEnchants("gloves", "SHAMAN", "caster")):find("Arcane Power", 1, true), "Arcane Power is for mages and druids")
  -- every entry says what it gives, where its formula comes from, and its recipe
  for kind, list in pairs(A.ns.charData.ENCHANTS) do
    for _, e in ipairs(list) do
      check(e.name and e.effect and e.source and e.recipe and e.spell, "enchant " .. kind .. " " .. tostring(e.name) .. " is whole")
    end
  end
  -- other classes and roles
  check(C.bestEnchants("weapon", "WARRIOR", "melee")[1].name == "Crusader", "a warrior's weapon: Crusader")
  check(C.bestEnchants("gloves", "WARRIOR", "melee")[1].name == "Superior Strength", "a warrior's gloves: Superior Strength")
  check(C.bestEnchants("gloves", "ROGUE", "agility")[1].name == "Greater Agility", "a rogue's gloves: Greater Agility")
  check(C.bestEnchants("2h", "PRIEST", "healer")[1].name == "Mighty Healing Power", "a healer's staff: Mighty Healing Power")
  check(C.bestEnchants("bracer", "PRIEST", "healer")[1].name == "Healing Power", "a healer's bracers: Healing Power")
  check(C.bestEnchants("shield", "WARRIOR", "tank")[1].name == "Greater Stamina", "a tank's shield: Greater Stamina")
  check(C.bestEnchants("back", "WARRIOR", "tank")[1] == nil, "kinds, not slots: no list for 'back'")
  check(C.bestEnchants("cloak", "WARRIOR", "tank")[1].name == "Superior Defense", "a tank's cloak: Superior Defense")
  check(C.bestEnchants("2h", "HUNTER", "hunter")[1].name == "Agility", "a hunter's two-hander: +25 Agility")
  check(C.bestEnchants("offhand", "WARRIOR", "melee")[1] ~= nil, "a slot with nothing for the role still shows what there is")
  -- roles from the spec and the roles the player set
  check(C.roleFor("SHAMAN", "Enhancement", {}) == "melee" and C.roleFor("SHAMAN", "Elemental", {}) == "caster", "shamans by spec")
  check(C.roleFor("DRUID", "Feral Combat", { "dps" }) == "agility" and C.roleFor("DRUID", "Feral Combat", { "tank" }) == "tank", "druids by spec and role")
  check(C.roleFor("WARRIOR", "Protection", { "tank" }) == "tank" and C.roleFor("WARRIOR", "Arms", { "dps" }) == "melee", "warriors")
  check(C.roleFor("PRIEST", "Shadow", { "dps" }) == "caster" and C.roleFor("PRIEST", "", {}) == "healer", "priests")
  check(C.roleFor("PALADIN", "Retribution", { "dps" }) == "melee" and C.roleFor("HUNTER", "", {}) == "hunter", "paladins, hunters")
end
-- who in the guild can make each: a guildmate's shared crafting, and this account's own
do
  A.db().shared.crafters["Pip Ashwhistle"] = { class = "PRIEST", updated = now,
    professions = { Enchanting = { skill = 300, recipes = { { id = 1220624 }, { id = 13948 } } } } }
  A.db().characters["Azujin Rimetusk"].professions = { { name = "Enchanting", skill = 300 } }
  A.db().characters["Azujin Rimetusk"].recipes = { Enchanting = { { id = 13948 } } }
  A.ns.ff.ui.crafts = nil
  local gsp = C.bestEnchants("bracer", "MAGE", "caster")[1]
  local m = C.makers(gsp)
  check(#m.guild == 1 and m.guild[1].name == "Pip Ashwhistle" and not m.own, "a guildmate who can make it: " .. #m.guild)
  local haste
  for _, e in ipairs(C.bestEnchants("gloves", "MAGE", "caster")) do if e.name == "Minor Haste" then haste = e end end
  m = C.makers(haste)
  check(m.own and #m.guild == 1, "you can make it yourself, and so can a guildmate")
  local si
  for _, e in ipairs(C.bestEnchants("bracer", "MAGE", "caster")) do if e.name == "Superior Intellect" then si = e end end
  check(si and #C.makers(si).guild == 0, "nobody in the guild can make it")
end

-- ------------------------------------------------------------------- stats --
local function keys(list)
  local out = {}
  for _, s in ipairs(list) do out[#out + 1] = s.key end
  return table.concat(out, " ")
end
local function find(list, key)
  for _, s in ipairs(list) do if s.key == key then return s end end
end
do
  A.opts.stats = { str = 40, agi = 45, sta = 180, int = 280, spi = 150, armor = 900, sp = 210, heal = 60, crit = 6,
    spellCrit = 9.5, hit = 3, spellHit = 6, mp5 = 10, haste = 1 }
  local s = C.stats("MAGE", "caster")
  check(keys(s.best):find("^hit sp crit haste int spi"), "a mage's best stats, in order: " .. keys(s.best))
  check(s.best[1].rank == 1 and s.best[2].rank == 2, "each numbered")
  check(find(s.best, "sp").line == "More damage from every spell", "Spell Power, plainly: " .. tostring(find(s.best, "sp").line))
  check(find(s.best, "int").line:find("mana pool", 1, true) and find(s.best, "int").line:find("crit", 1, true),
    "Intellect: a bigger mana pool and more spell crit")
  check(find(s.best, "sp").value == "210" and find(s.best, "hit").value == "6%" and find(s.best, "crit").value == "9.5%",
    "the values the game gives, as the character sheet shows them")
  for _, list in ipairs({ s.best, s.also }) do
    for _, row in ipairs(list) do
      check(row.name and row.line and #row.line <= 60, "one short line for " .. tostring(row.key) .. ": " .. tostring(row.line))
    end
  end
  check(find(s.little, "str") and find(s.little, "agi") and not find(s.best, "str"), "Strength and Agility do little for a mage")
  check(not find(s.also, "parry") and not find(s.little, "parry"), "a tank's stats don't clutter a mage's list")
  local w = C.stats("WARRIOR", "melee")
  check(w.best[1].key == "hit" and find(w.best, "str"), "a warrior: Hit first, Strength among the best: " .. keys(w.best))
  check(find(w.little, "int"), "Intellect does little for a warrior")
  check(find(w.best, "hit").line ~= find(s.best, "hit").line, "Hit means something else to a warrior than a mage")
  local t = C.stats("WARRIOR", "tank")
  check(t.best[1].key == "sta" and find(t.best, "defense"), "a warrior tank: Stamina first, Defense among the best: " .. keys(t.best))
  local h = C.stats("PRIEST", "healer")
  check(h.best[1].key == "heal", "a healer: Healing first")
  check(C.stats("ROGUE", "agility").best[1].key == "weapon", "a rogue: weapon damage first")
  -- every class's every role has a list, from the data
  for class, roles in pairs(A.ns.charData.CLASS_ROLES) do
    for _, role in ipairs(roles) do
      check(#C.stats(class, role).best >= 4, class .. " " .. role .. " has its best stats")
    end
  end
end

print("char-panel: all checks passed")
