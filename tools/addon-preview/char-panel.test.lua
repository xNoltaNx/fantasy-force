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

print("char-panel: all checks passed")
