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
  -- a wand: a gun, crossbow or wand is worn as INVTYPE_RANGEDRIGHT; its subclass (19) says it's a wand
  [13938] = { name = "Bonecreeper Stylus", quality = 3, ilvl = 61, equip = "INVTYPE_RANGEDRIGHT", classID = 2, subclassID = 19 },
  [18738] = { name = "Carapace Spine Crossbow", quality = 3, ilvl = 65, equip = "INVTYPE_RANGEDRIGHT", classID = 2, subclassID = 18 },
  [18713] = { name = "Rhok'delar, Longbow of the Ancient Keepers", quality = 4, ilvl = 75, equip = "INVTYPE_RANGED" },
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
  check(#rows == 19, "a row for every slot, head to ranged, the shirt and tabard too: " .. #rows)
  check(rows[1].key == "head" and rows[#rows].key == "ranged", "in the game's order, head first, ranged last")
  local looks = {}
  for _, r in ipairs(rows) do if r.def.look then looks[#looks + 1] = r.key end end
  check(table.concat(looks, " ") == "shirt tabard", "the shirt and tabard are worn for their look: " .. table.concat(looks, " "))
  local wrist, staff, cloak, neck = rowOf(A, "wrist"), rowOf(A, "mainhand"), rowOf(A, "back"), rowOf(A, "neck")
  check(wrist.item and wrist.item.name == "Magister's Bindings", "the item in the slot")
  check(wrist.enchantable and wrist.missing, "bracers with no enchant are missing one")
  check(staff.missing and staff.kind == "2h", "a two-hander is a 2H weapon, and missing its enchant")
  check(cloak.enchantable and not cloak.missing and cloak.enchantText == "+5 All Resistances",
    "an enchanted cloak names its enchant from the table: " .. tostring(cloak.enchantText))
  check(not neck.missing and neck.enchantText == "+6 Spell Power",
    "an enchant the table doesn't know is named from the item's tooltip: " .. tostring(neck.enchantText))
  local head, ranged, offhand = rowOf(A, "head"), rowOf(A, "ranged"), rowOf(A, "offhand")
  -- a helm takes an arcanum now (item-enchants.md): one without is missing one
  check(head.kind == "head" and head.enchantable and head.missing, "a helm takes an arcanum: missing one")
  check(not ranged.enchantable and ranged.kind == nil, "a wand takes no scope")
  local waist = rowOf(A, "waist")
  check(waist.item and not waist.enchantable and not waist.missing, "nothing for a belt is open today: no chevron, never missing")
  check(offhand.item == nil and not offhand.missing, "an empty slot is never missing an enchant")
  local n, which = 0, {}
  for _, r in ipairs(rows) do if r.missing then n = n + 1 which[#which + 1] = r.key end end
  check(table.concat(which, " ") == "head shoulder wrist legs mainhand",
    "five slots missing an enchant, head, shoulders and legs among them: " .. table.concat(which, " "))
  check(C.missingCount() == 5, "and the count says so")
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
  -- every entry says what it gives and where it comes from: a formula its recipe; an item (an arcanum, a mantle, a
  -- kit, a scope) the item and the enchant id it puts on the gear
  for kind, list in pairs(A.ns.charData.ENCHANTS) do
    for _, e in ipairs(list) do
      local whole = e.name and e.effect and e.source and e.roles and (e.item and e.enchant or e.recipe and e.spell)
      check(whole, "enchant " .. kind .. " " .. tostring(e.name) .. " is whole")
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

-- ------------------------------------------------------------ item enchants --
-- Forever's item enchants (the research, 17 Dec: item-enchants.md and .json): arcanums for the head and legs (a libram
-- turned in with reagents), the Argent Dawn's mantles for the shoulders, leatherworkers' armor kits for chest, legs,
-- hands and feet, engineers' scopes for a bow, gun or crossbow. In D.ENCHANTS' shape, ranked with the formulas
-- (enchant-fixes.json's ranks); only what's open today shows: the belt's Tinkers aren't, so a belt has no chevron.
do
  local function visible(f) return f and f:IsVisible() and true or false end
  local D = A.ns.charData
  check(D.KIND_NAMES.head == "Head" and D.KIND_NAMES.legs == "Legs" and D.KIND_NAMES.shoulder == "Shoulders"
    and D.KIND_NAMES.waist == "Belt" and D.KIND_NAMES.ranged == "Ranged weapon", "the new kinds, named")
  local kinds = {}
  for _, s in ipairs(D.SLOTS) do kinds[s.key] = s.enchant end
  check(kinds.head == "head" and kinds.legs == "legs" and kinds.shoulder == "shoulder" and kinds.waist == "waist"
    and kinds.ranged == "ranged", "the head, shoulders, belt, legs and a ranged weapon take enchants")
  -- the head and legs: arcanums, each the libram's turn-in
  local head = C.bestEnchants("head", "MAGE", "caster")
  check(names(head) == "Arcanum of Focus, Lesser Arcanum of Voracity (Intellect), Lesser Arcanum of Rumination",
    "a caster's head: " .. names(head))
  local focus = head[1]
  check(focus.effect == "+8 Spell Damage and Healing" and focus.item == 18330 and focus.enchant == 2544,
    "Focus: what it gives, its item, the enchant id it puts on")
  check(plain(focus.source):find("Lydros", 1, true) and plain(focus.source):find("Dire Maul", 1, true),
    "where it comes from: " .. plain(focus.source))
  local takes = plain(C.takes(focus))
  check(takes:find("Libram of Focus", 1, true) and takes:find("1 Pristine Black Diamond", 1, true)
    and takes:find("4 Large Brilliant Shard", 1, true) and takes:find("2 Skin of Shadow", 1, true), "what it takes: " .. takes)
  local vor = head[2]
  check(plain(C.takes(vor)):find("30 gold", 1, true) and plain(C.takes(vor)):find("Black Diamond", 1, true),
    "a lesser arcanum: its gold and reagents: " .. plain(C.takes(vor)))
  check(names(C.bestEnchants("legs", "MAGE", "caster")) == "Arcanum of Focus, Mystic Rugged Armor Kit, Lesser Arcanum of Voracity (Intellect)",
    "a caster's legs, the Mystic kit second: " .. names(C.bestEnchants("legs", "MAGE", "caster")))
  check(C.bestEnchants("head", "WARRIOR", "tank")[1].name == "Arcanum of Protection", "a tank's head: Protection")
  check(C.bestEnchants("legs", "PRIEST", "healer")[1].name == "Arcanum of Focus", "a healer's legs: Focus")
  local rap = C.bestEnchants("head", "ROGUE", "agility")[1]
  check(rap.name == "Arcanum of Rapidity" and plain(rap.effect):find("attack speed", 1, true) and plain(rap.effect):find("not casts", 1, true),
    "Rapidity, attack speed only, not casts: " .. plain(rap.effect))
  -- the shoulders: the Chromatic Mantle first for everyone, at Exalted for Valor Tokens
  for class, roles in pairs(D.CLASS_ROLES) do
    for _, role in ipairs(roles) do
      local s = C.bestEnchants("shoulder", class, role)
      check(s[1] and s[1].name == "Chromatic Mantle of the Dawn", class .. " " .. role .. "'s shoulders: the Chromatic Mantle")
      for _, k in ipairs({ "head", "legs" }) do
        for _, e in ipairs(C.bestEnchants(k, class, role)) do
          check(not ((role == "caster" or role == "healer") and e.name == "Arcanum of Rapidity"), "Rapidity is never a caster's")
        end
      end
    end
  end
  local mantle = C.bestEnchants("shoulder", "MAGE", "caster")[1]
  check(plain(mantle.source):find("Exalted", 1, true) and plain(C.takes(mantle)):find("25 Argent Dawn Valor Token", 1, true),
    "Exalted, and 25 Valor Tokens: " .. plain(mantle.source) .. " / " .. plain(C.takes(mantle)))
  -- only what's open today: never one not confirmed open or not released
  for kind in pairs(D.ENCHANTS) do
    for class, roles in pairs(D.CLASS_ROLES) do
      for _, role in ipairs(roles) do
        for _, e in ipairs(C.bestEnchants(kind, class, role, 20)) do
          check(e.open == nil or e.open == "yes", kind .. ": " .. e.name .. " isn't open (" .. tostring(e.open) .. ")")
        end
      end
    end
  end
  check(D.ENCHANTS.waist and #D.ENCHANTS.waist == 3 and #C.bestEnchants("waist", "MAGE", "caster", 20) == 0,
    "the belt's Tinkers kept for when they open, none shown")
  -- the fixes the research made to the formulas' ranks (enchant-fixes.json)
  check(names(C.bestEnchants("2h", "WARRIOR", "melee")):find("^Crusader"), "a warrior's two-hander: Crusader first: " .. names(C.bestEnchants("2h", "WARRIOR", "melee")))
  check(names(C.bestEnchants("2h", "ROGUE", "agility")):find("^Crusader, Agility"), "an agility two-hander: Crusader, then Agility")
  check(C.bestEnchants("2h", "MAGE", "caster")[1].name == "Spellblasting", "a caster's still Spellblasting")
  check(C.bestEnchants("weapon", "WARRIOR", "tank")[1].name == "Crusader", "a tank's one-hander: Crusader")
  check(C.bestEnchants("gloves", "WARRIOR", "tank")[1].name == "Superior Strength", "a tank's gloves: Superior Strength")
  check(names(C.bestEnchants("chest", "MAGE", "caster")) == "Mystic Rugged Armor Kit, Greater Stats, Major Intellect",
    "a caster's chest: the Mystic kit first: " .. names(C.bestEnchants("chest", "MAGE", "caster")))
  check(names(C.bestEnchants("boots", "MAGE", "caster")) == "Mystic Rugged Armor Kit, Speed, Greater Stamina",
    "a caster's boots: " .. names(C.bestEnchants("boots", "MAGE", "caster")))
  check(C.bestEnchants("chest", "WARRIOR", "melee", 20)[1].name == "Greater Stats", "a fighter's chest still Greater Stats")
  -- a spec's own pick (an optional specs key): Arcane Power first on an Arcane mage's gloves, Minor Haste on a Fire one's
  check(C.bestEnchants("gloves", "MAGE", "caster", 3, "Arcane")[1].name == "Arcane Power", "an Arcane mage's gloves: Arcane Power")
  check(C.bestEnchants("gloves", "MAGE", "caster", 3, "Fire")[1].name == "Minor Haste", "a Fire mage's: Minor Haste")
  check(C.bestEnchants("gloves", "DRUID", "caster", 3, "Balance")[1].name == "Arcane Power", "a Balance druid's: Arcane Power")
  -- a ranged weapon: scopes for a bow, gun or crossbow, never a wand
  local H = mk("Tavi Longshot", "HUNTER", { race = { "Orc", "Orc" }, equipped = { [18] = { 18738 } } })
  local cross = rowOf(H, "ranged")
  check(cross.kind == "ranged" and cross.missing, "a hunter's crossbow takes a scope: missing one")
  check(names(H.ns.char.bestEnchants("ranged", "HUNTER", "hunter")) == "Sniper Scope, Deadly Scope",
    "a hunter's scopes, open ones: " .. names(H.ns.char.bestEnchants("ranged", "HUNTER", "hunter")))
  H.opts.equipped = { [18] = { 18713 } }
  check(rowOf(H, "ranged").kind == "ranged", "a bow too")
  -- a worn enchant told by the link's enchant id: the Director's own (FF13, 17 Dec): chest 913, wrist 927, hands 8492
  local N = mk("Nolta Embercall", "MAGE", { equipped = { [5] = { 14152, 913 }, [9] = { 16683, 927 }, [10] = { 16684, 8492 },
    [1] = { 16686 }, [7] = { 16687 } }, enchantLines = {} })
  local NC = N.ns.char
  check(rowOf(N, "hands").enchantText == "+6 Spell Power, +40 Armor", "the Mystic kit by its id: " .. tostring(rowOf(N, "hands").enchantText))
  check(rowOf(N, "chest").enchantText == "+8 Intellect", "913, Forever's +8 Intellect: " .. tostring(rowOf(N, "chest").enchantText))
  check(rowOf(N, "wrist").enchantText == "+7 Strength" and not rowOf(N, "wrist").missing, "927 on the wrist")
  local worn = NC.wornEnchant("gloves", 8492)
  check(worn and worn.name == "Mystic Rugged Armor Kit", "the gloves' Mystic kit known by its id")
  check(NC.wornEnchant("chest", 1891).name == "Greater Stats" and NC.wornEnchant("gloves", 931).name == "Minor Haste",
    "a formula's too")
  check(NC.wornEnchant("head", 2544).name == "Arcanum of Focus" and NC.wornEnchant("shoulder", 2488).name == "Chromatic Mantle of the Dawn",
    "an arcanum's and a mantle's")
  -- the tip marks the one on the gear
  N.slash("char")
  local tip = NC.tipView
  local hands = NC.aroundView.slots.hands
  hands.chevron._scripts.OnEnter(hands.chevron)
  local on = {}
  for _, e in ipairs(tip.entries) do
    if e.data and visible(e.name) and plain(e.name:GetText()):find("On it", 1, true) then on[#on + 1] = e.data.name end
  end
  check(table.concat(on, ",") == "Mystic Rugged Armor Kit", "the gloves' tip marks the kit that's on them: " .. table.concat(on, ","))
  NC.hideTip(true)
  -- an item enchant's tip says where it comes from and what it takes, as a formula's says where its formula comes from;
  -- no maker for an arcanum (a turn-in), so no Request and no makers
  local headSlot = NC.aroundView.slots.head
  headSlot.chevron._scripts.OnEnter(headSlot.chevron)
  check(plain(tip.title:GetText()) == "Best for your Head", "the head's tip: " .. plain(tip.title:GetText()))
  local first = tip.entries[1]
  check(plain(first.name:GetText()):find("Arcanum of Focus", 1, true), "Focus first")
  check(plain(first.source:GetText()):find("Lydros", 1, true), "where: " .. plain(first.source:GetText()))
  check(first.takes and visible(first.takes) and plain(first.takes:GetText()):find("Libram of Focus", 1, true)
    and plain(first.takes:GetText()):find("Pristine Black Diamond", 1, true), "what it takes")
  check(not visible(first.who) and not visible(first.ask), "no maker: no makers' line, no Request")
  -- Track mats, where it has reagents: by its item, the libram and reagents with it
  local calls, tracked = {}, {}
  N.ns.ff.trackMats = function(what, opts)
    calls[#calls + 1] = { what = what, opts = opts }
    tracked[what] = true
    return true
  end
  N.ns.ff.isMatsTracked = function(what) return tracked[what] or false end
  NC.hideTip(true)
  headSlot.chevron._scripts.OnEnter(headSlot.chevron)
  first = tip.entries[1]
  check(visible(first.track), "Track mats under an arcanum")
  FakeGame.click(N, first.track)
  check(#calls == 1 and calls[1].what == 18330, "tracked by its item: " .. tostring(calls[1] and calls[1].what))
  local r = calls[1].opts.reagents
  check(r and r[1].item == 18333 and r[2].item == 18335 and r[2].count == 1, "the libram, then the reagents")
  check(first.track:GetText() == "Tracked", "it reads Tracked")
  N.ns.ff.trackMats, N.ns.ff.isMatsTracked = nil, nil
  NC.hideTip(true)
  -- a kit has a maker (Leatherworking): who in the guild makes it
  local legs = NC.aroundView.slots.legs
  legs.chevron._scripts.OnEnter(legs.chevron)
  local kit
  for _, e in ipairs(tip.entries) do if e.data and e.data.name == "Mystic Rugged Armor Kit" then kit = e end end
  check(kit and visible(kit.who) and plain(kit.who:GetText()):find("No one in the guild has it yet", 1, true),
    "a kit: who makes it: " .. (kit and plain(kit.who:GetText()) or "no kit"))
  NC.hideTip(true)
  N.slash("char")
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
  -- Defense as Forever's own sheet reads it: UnitDefenseSkill's base and its modifier (UnitDefense is only an event
  -- there, so the page showed nothing) [ST]
  check(A.env.UnitDefense == nil, "(the fake game has no UnitDefense, as Forever)")
  A.opts.stats.defense, A.opts.stats.defenseMod = 420, 20
  check(C.readStat("defense", "tank") == "440", "Defense: the skill and its modifier: " .. tostring(C.readStat("defense", "tank")))
  -- Haste as Forever's sheet reads it, by role: a caster's or healer's spell haste, a hunter's ranged haste and its
  -- ammo's, the rest their melee haste; never GetHaste, which Forever's sheet never calls [ST]
  A.env.GetHaste = function() return 99 end
  local st = A.opts.stats
  st.spellHaste, st.meleeHaste, st.rangedHaste, st.ammoHaste = 2, 3, 4, 1.5
  check(C.READ.haste("caster") == "2%" and C.READ.haste("healer") == "2%", "a caster's haste: spell haste: " .. tostring(C.READ.haste("caster")))
  check(C.READ.haste("hunter") == "5.5%", "a hunter's: ranged haste and the ammo's: " .. tostring(C.READ.haste("hunter")))
  for _, r in ipairs({ "melee", "tank", "agility" }) do
    check(C.READ.haste(r) == "3%", "a " .. r .. "'s: melee haste: " .. tostring(C.READ.haste(r)))
  end
  A.env.GetHaste = nil
end

-- -------------------------------------------------------- opening and closing --
local function shown(f) return f and f._shown and true or false end
local function visible(f) return f and f:IsVisible() and true or false end
do
  local uiBefore = #A.env.UISpecialFrames
  A.slash("char")
  local f = A.env.FantasyForceCharPanel
  check(visible(f), "/ff char opens the panel")
  A.slash("char")
  check(not visible(f), "and again closes it")
  check(type(A.env.FantasyForce_ToggleCharPanel) == "function" and A.env.BINDING_NAME_FANTASYFORCE_CHARPANEL
    and BINDINGS_XML:find("FANTASYFORCE_CHARPANEL", 1, true), "a key binding opens and closes it")
  A.env.FantasyForce_ToggleCharPanel()
  check(visible(f), "the key opens it")
  FakeGame.pressEscape(A)
  check(not visible(f), "Escape closes it")
  check(#A.env.UISpecialFrames == uiBefore, "without writing to the game's list of windows Escape closes")
  -- the FF window's header has a button for it
  A.slash("")
  local b = A.ns.ff.panel.charButton
  check(visible(b), "the FF window's header has the character panel's button")
  FakeGame.click(A, b)
  check(visible(f), "which opens it")
  A.slash("char")
  A.slash("")
  -- beside the game's character window, when the player asks for that
  check(not C.settings().withCharacter, "off until asked")
  A.slash("char auto on")
  check(C.settings().withCharacter, "/ff char auto on: it opens with the character window")
  A.env.CharacterFrame:Show()
  FakeGame.update(A, 0.5)
  check(visible(f), "the character window opened: so does the panel")
  check(math.abs(f:GetLeft() - A.env.CharacterFrame:GetRight()) < 40, "beside it, on its right")
  A.env.CharacterFrame:Hide()
  FakeGame.update(A, 0.5)
  check(not visible(f), "and closes with it")
  A.slash("char")
  A.env.CharacterFrame:Show()
  FakeGame.update(A, 0.5)
  A.env.CharacterFrame:Hide()
  FakeGame.update(A, 0.5)
  check(visible(f), "opened by hand, it stays when the character window closes")
  A.slash("char")
  A.slash("char auto off")
  A.env.CharacterFrame:Show()
  FakeGame.update(A, 0.5)
  check(not visible(f), "off again: the character window opens alone")
  A.env.CharacterFrame:Hide()
end

-- ------------------------------------------------------------ what it shows --
local function rowOf(key)
  for _, r in ipairs(C.gearView.rows) do if r.data and r.data.key == key then return r end end
end
local function fontFile(fs)
  local fo = A.env[fs._font or ""]
  return type(fo) == "table" and fo._fontFile or ""
end
do
  A.slash("char")
  local f = A.env.FantasyForceCharPanel
  check(visible(f), "open for a look")
  C.setView("list")
  check(#C.gearView.rows == 17 and not rowOf("shirt") and not rowOf("tabard"), "the list leaves out the shirt and tabard")
  -- each part draws without an error (the panel's own refresh would hide one)
  C.drawGear()
  C.drawStats()
  C.drawHero()
  local wrist, back, neck, head, chest = rowOf("wrist"), rowOf("back"), rowOf("neck"), rowOf("head"), rowOf("chest")
  check(wrist.name:GetText() == "Magister's Bindings", "each slot's item by name")
  local r, g, b = wrist.name:GetTextColor()
  check(b > r and b > 0.8, "in its rarity's colour: rare blue")
  r, g, b = chest.name:GetTextColor()
  check(r > g and b > g, "an epic purple")
  check(wrist.level:GetText() == "57", "its item level")
  check(plain(wrist.sub:GetText()) == "No enchant" and visible(wrist.chevron), "a missing enchant says so, by its chevron")
  local c = wrist.chevron.icon._vertex
  check(c[1] == 1 and c[3] < 0.4, "an amber chevron")
  check(plain(back.sub:GetText()) == "+5 All Resistances", "an enchant, named")
  r, g, b = back.sub:GetTextColor()
  check(g > 0.8 and r < 0.5, "in green")
  check(plain(neck.sub:GetText()) == "+6 Spell Power", "one the table doesn't know, named from the item's tooltip")
  check(visible(head.chevron) and plain(head.sub:GetText()) == "No enchant", "a helm with no arcanum: its chevron, amber")
  check(not visible(rowOf("waist").chevron) and visible(back.chevron), "a chevron only where something can go: none on the belt")
  check(plain(C.gearView.summary:GetText()) == "5 enchants missing", "how many are missing, at the top")
  -- the Director's pick of the three, on qr_01MA3DAT5J0SW9NNT11S83: B, Nunito Bold
  check(fontFile(wrist.name):find("CharItemBold.ttf", 1, true), "the gear in the item font, Nunito Bold to start")
  check(C.ITEM_FONT_DEFAULT == "bold", "Bold, the default: " .. tostring(C.ITEM_FONT_DEFAULT))
  check(fontFile(C.gearView.summary):find("CharBody.ttf", 1, true), "the rest in the panel's own reading font")
  check(fontFile(C.hero.name):find("CharHeading.ttf", 1, true), "and its heading font for the name")
  -- hovering an item shows the game's own tooltip for it
  wrist._scripts.OnEnter(wrist)
  check(A.tooltip._shown and A.tooltip._owner == wrist and plain(A.tooltip._text):find("Magister's Bindings", 1, true),
    "hovering an item shows its game tooltip")
  wrist._scripts.OnLeave(wrist)
  -- (integration: this build has the guild's crafts and mat tracker, so their ns.ff.requestFrom and trackMats are
  -- taken away first; the checks below start without them, as on the char-panel branch, and put stand-ins in)
  A.ns.ff.requestFrom, A.ns.ff.trackMats, A.ns.ff.isMatsTracked, A.ns.ff.untrackMats = nil, nil, nil, nil
  -- the chevron's tip: the best for a mage's bracers, what each gives, where it comes from, who can make it
  wrist.chevron._scripts.OnEnter(wrist.chevron)
  local tip = C.tipView
  check(visible(tip), "hovering the chevron opens its tip")
  check(plain(tip.title:GetText()) == "Best for your Bracers", "titled by the slot: " .. plain(tip.title:GetText()))
  check(plain(tip.sub:GetText()):find("No enchant", 1, true), "it says this one has none")
  local first = tip.entries[1]
  check(plain(first.name:GetText()):find("Greater Spellpower", 1, true) and plain(first.effect:GetText()):find("+16 Spell Power", 1, true),
    "the best first, with what it gives")
  check(plain(first.source:GetText()):find("Beneris", 1, true), "and where its formula comes from")
  check(plain(first.who:GetText()):find("Pip Ashwhistle", 1, true) and visible(first.ask), "who in the guild can make it, and Request")
  check(not visible(tip.entries[2].ask) or plain(tip.entries[2].who:GetText()):find("Guild", 1, true), "Request only where someone can make it")
  wrist.chevron._scripts.OnLeave(wrist.chevron)
  run(1)
  check(not visible(tip), "it goes when the mouse leaves")
  -- a click keeps it; Request opens the Crafting tab's own request wizard with that enchant picked
  FakeGame.click(A, wrist.chevron)
  check(visible(tip) and visible(tip.close), "a click keeps it open, with a close button")
  FakeGame.click(A, tip.entries[1].ask)
  local w = A.ns.ff.views.Crafts
  check(visible(A.ns.ff.panel.frame) and A.ns.ff.panel.current == "Crafts", "Request opens the Crafting tab")
  check(w.wizard and visible(w.wizard) and w.wiz.key == "Enchanting#s1220624" and w.wiz.step == 2,
    "on its request wizard, step 2, Greater Spellpower picked: " .. tostring(w.wiz and w.wiz.key))
  check(not visible(tip), "and the tip closes")
  A.ns.ff.panel.frame:Hide()
  check(not first.makers or not first.makers[1] or not visible(first.makers[1].ask),
    "without the guild's one-crafter requests (ns.ff.requestFrom), Request as before, no Ask per maker")
  -- With them (ns.ff.requestFrom, the guild's crafts), each maker under an enchant has their own Ask: a request to
  -- them alone for this enchant (its spell), on the item in that slot, from Enchanting; the tip says who was asked,
  -- and when they were last seen if they're offline, or why it couldn't.
  local link = rowOf("wrist").data.item.link
  local asked = {}
  A.ns.ff.requestFrom = function(name, what, opts)
    asked[#asked + 1] = { name = name, what = what, opts = opts }
    return true, 7, { crafter = "Pip Ashwhistle", online = false, seen = "Last seen 3 days ago" }
  end
  FakeGame.click(A, wrist.chevron)
  check(visible(tip), "(the tip kept open)")
  first = tip.entries[1]
  local maker = first.makers and first.makers[1]
  check(maker and visible(maker.name) and plain(maker.name:GetText()) == "Pip Ashwhistle", "each maker on a line of their own")
  check(visible(maker.ask) and maker.ask:GetText() == "Ask", "with an Ask")
  check(not visible(first.ask), "no Request for the whole guild beside them")
  local nobody = 0
  for _, e in ipairs(tip.entries) do
    if e.data and plain(e.who:GetText()) == "No one in the guild has it yet" then
      nobody = nobody + 1
      check(not (e.makers[1] and visible(e.makers[1].ask)) and not visible(e.ask), "an enchant no one makes has no Ask")
    end
  end
  check(nobody > 0, "(an enchant no one in the guild makes, in the tip)")
  FakeGame.click(A, maker.ask)
  check(#asked == 1 and asked[1].name == "Pip Ashwhistle" and asked[1].what == 1220624,
    "Ask asks that maker for this enchant, by its spell: " .. tostring(asked[1] and asked[1].what))
  check(asked[1].opts.on == link and asked[1].opts.prof == "Enchanting", "on the bracers worn, from Enchanting")
  check(visible(tip) and visible(first.result), "the tip stays, saying what happened")
  check(plain(first.result:GetText()) == "Asked Pip Ashwhistle (offline, last seen 3 days ago).",
    "who was asked, and when they were last seen: " .. plain(first.result:GetText()))
  A.ns.ff.requestFrom = function(name)
    asked[#asked + 1] = { name = name }
    return true, 8, { crafter = name, online = true }
  end
  FakeGame.click(A, maker.ask)
  check(plain(first.result:GetText()) == "Asked Pip Ashwhistle.", "online: just who: " .. plain(first.result:GetText()))
  A.ns.ff.requestFrom = function() return false, "Pip Ashwhistle can't make that, as far as the guild knows." end
  FakeGame.click(A, maker.ask)
  check(plain(first.result:GetText()) == "Pip Ashwhistle can't make that, as far as the guild knows.", "or why not")
  -- Track mats (ns.ff.trackMats, the guild's mat tracker), once under each enchant: it tracks the mats for this enchant
  -- (its spell), for the item in that slot, from Enchanting; tracked, it reads Tracked and a click stops tracking (the
  -- tracker's ns.ff.isMatsTracked and untrackMats); it says why when it can't. No tracker, no button.
  check(not visible(first.track), "no Track mats without the mat tracker")
  local tracked, calls = {}, {}
  A.ns.ff.trackMats = function(what, opts)
    calls[#calls + 1] = { what = what, opts = opts }
    tracked[what] = true
    return true, { key = "Enchanting#s" .. what }
  end
  A.ns.ff.isMatsTracked = function(what) return tracked[what] or false end
  A.ns.ff.untrackMats = function(what) local was = tracked[what] tracked[what] = nil return was or false end
  C.hideTip(true)
  FakeGame.click(A, wrist.chevron)
  first = tip.entries[1]
  check(visible(first.track) and first.track:GetText() == "Track mats", "Track mats under the enchant")
  local n = 0
  for _, e in ipairs(tip.entries) do if e.data and visible(e.track) then n = n + 1 end end
  check(n == #C.bestEnchants("bracer", "MAGE", "caster"), "once under each enchant: " .. n)
  check(plain(first.result:GetText()) == "", "a fresh tip says nothing yet")
  FakeGame.click(A, first.track)
  check(#calls == 1 and calls[1].what == 1220624, "it tracks this enchant, by its spell")
  check(calls[1].opts.on == link and calls[1].opts.prof == "Enchanting" and calls[1].opts.name == (first.data.recipe or first.data.name), "for the bracers worn, from Enchanting, with its recipe name")
  check(first.track:GetText() == "Tracked" and visible(tip), "it reads Tracked, the tip still open")
  FakeGame.click(A, first.track)
  check(not tracked[1220624] and #calls == 1 and first.track:GetText() == "Track mats", "a click on Tracked stops tracking")
  A.ns.ff.trackMats = function() return false, "Its reagents aren't known yet." end
  FakeGame.click(A, first.track)
  check(plain(first.result:GetText()) == "Its reagents aren't known yet." and first.track:GetText() == "Track mats",
    "it says why when it can't")
  -- the tip's text keeps clear of its edge with the makers and buttons in it
  local bad = {}
  for _, t in ipairs(FakeGame.tangents(A, tip, { ["Interface\\Tooltips\\UI-Tooltip-Border"] = 5 / 16 }, C.CLEAR)) do
    bad[#bad + 1] = plain(t.text) .. " " .. t.side
  end
  check(#bad == 0, "the tip's text clear of its edge: " .. table.concat(bad, "; "))
  A.ns.ff.requestFrom, A.ns.ff.trackMats, A.ns.ff.isMatsTracked, A.ns.ff.untrackMats = nil, nil, nil, nil
  C.hideTip(true)
  -- the stats: a mage's best in order, numbered, each with its line and value; then what else counts
  local s = C.statsView
  check(plain(s.rows[1].name:GetText()) == "Hit" and s.rows[1].num:GetText() == "1" and s.rows[1].value:GetText() == "6%",
    "a mage's best stat first, numbered, with its value: " .. plain(s.rows[1].name:GetText()))
  check(plain(s.rows[2].name:GetText()) == "Spell Power" and s.rows[2].bars[1].tipText == "More damage from every spell",
    "then Spell Power, plainly (on its bar's hover)")
  check(plain(s.rows[3].name:GetText()) == "Crit" and s.rows[3].line:GetText() == "More spells crit, for half again the damage",
    "a stat with no bar says it under its name")
  check(plain(s.little:GetText()):find("Strength", 1, true) and s.little:GetAlpha() < 1, "what does little, faded")
  check(not visible(s.chips[1]), "a mage has one role: no role switch")
  -- Hit as Forever's own character sheet counts it: the hit rating's bonus as well as the hit modifier (the Director's
  -- mage in game, 17 Dec: GetSpellHitModifier 6, GetCombatRatingBonus(CR_HIT_SPELL) 5, the melee rating's 5 with a
  -- hit modifier of 0: 11% spell hit, where the page said 6%)
  A.env.CR_HIT_MELEE, A.env.CR_HIT_SPELL = 6, 8
  local ratingBonus = A.env.GetCombatRatingBonus
  A.env.GetCombatRatingBonus = function(cr) return (cr == 8 or cr == 6) and 5 or 0 end
  local hitMod = A.env.GetHitModifier
  A.env.GetHitModifier = function() return 0 end
  C.drawStats()
  check(s.rows[1].value:GetText() == "11%", "a caster's Hit: 6 + the spell hit rating's 5: " .. s.rows[1].value:GetText())
  check(C.READ.hit("melee") == "5%", "a fighter's: 0 + the melee rating's 5: " .. tostring(C.READ.hit("melee")))
  A.env.GetHitModifier = hitMod
  -- in a fight the game may hide a unit's stats (secret values, which can't be counted with): the page keeps the last
  -- it read, never a blank or an error
  local int = s.rows[5].value:GetText()
  check(plain(s.rows[5].name:GetText()) == "Intellect" and int ~= "", "(Intellect read: " .. int .. ")")
  local SECRET = setmetatable({}, { __add = function() error("attempt to perform arithmetic on a secret value") end })
  local unitStat = A.env.UnitStat
  A.env.issecretvalue = function(v) return v == SECRET end
  A.env.C_Secrets = { ShouldUnitStatsBeSecret = function() return true end }
  A.env.UnitStat = function() return SECRET, SECRET end
  C.drawStats()
  check(s.rows[5].value:GetText() == int, "stats hidden: the last read kept: " .. tostring(s.rows[5].value:GetText()))
  A.env.C_Secrets = nil
  C.drawStats()
  check(s.rows[5].value:GetText() == int, "a hidden value read anyway is never shown: " .. tostring(s.rows[5].value:GetText()))
  A.env.UnitStat, A.env.issecretvalue, A.env.GetCombatRatingBonus = unitStat, nil, ratingBonus
  C.drawStats()
  -- equipment changes: enchant the bracers and the panel says so
  GEAR[9] = { 16683, 1883 }
  A.opts.enchantLines[1883] = "+7 Intellect"
  A.fire("PLAYER_EQUIPMENT_CHANGED", 9, false)
  run(1)
  check(plain(rowOf("wrist").sub:GetText()) == "+7 Intellect", "a new enchant shows at once: " .. plain(rowOf("wrist").sub:GetText()))
  check(plain(C.gearView.summary:GetText()) == "4 enchants missing", "and the count follows")
  GEAR[9] = { 16683 }
  A.fire("PLAYER_EQUIPMENT_CHANGED", 9, false)
  run(1)
  A.slash("char")
end

-- ---------------------------------------------------------- round the hero --
-- The game's own character window: the left column head to wrist, the right hands to the trinkets, the weapons along
-- the bottom, each slot by its inventory id, round the model; each item's name on the slot's outer side, its enchant
-- under it, and the chevron. One icon in the header switches it with the list, at once, kept per character.
local function slotOf(key) return C.aroundView and C.aroundView.slots[key] end
local LEFT = { { "head", 1 }, { "neck", 2 }, { "shoulder", 3 }, { "back", 15 }, { "chest", 5 }, { "shirt", 4 },
  { "tabard", 19 }, { "wrist", 9 } }
local RIGHT = { { "hands", 10 }, { "waist", 6 }, { "legs", 7 }, { "feet", 8 }, { "finger1", 11 }, { "finger2", 12 },
  { "trinket1", 13 }, { "trinket2", 14 } }
local BOTTOM = { { "mainhand", 16 }, { "offhand", 17 }, { "ranged", 18 } }
do
  local f = A.env.FantasyForceCharPanel
  C.setView("around")
  A.slash("char")
  check(visible(C.aroundView) and not visible(C.gearView), "round the hero, the list hidden")
  local bl, bb, bw, bh = FakeGame.rect(A, C.box)
  check(bl and bw > 250, "the hero stays the centrepiece: " .. tostring(bw))
  local function place(list, side)
    local last
    for _, s in ipairs(list) do
      local w = slotOf(s[1])
      check(w and visible(w) and w.data and w.data.slot == s[2], s[1] .. " is inventory slot " .. s[2] .. ", shown")
      local l, b, iw, ih = FakeGame.rect(A, w.icon)
      local nl, nb, nw, nh = FakeGame.rect(A, w.name)
      if side == "left" then
        check(l + iw <= bl + 1, s[1] .. " sits left of the hero")
        check(nl + nw <= l + 1, s[1] .. "'s name on its outer side, left of the icon")
        check(not last or b + ih <= last, s[1] .. " in the game's order, top to bottom")
        last = b
      elseif side == "right" then
        check(l >= bl + bw - 1, s[1] .. " sits right of the hero")
        check(nl >= l + iw - 1, s[1] .. "'s name on its outer side, right of the icon")
        check(not last or b + ih <= last, s[1] .. " in the game's order, top to bottom")
        last = b
      else
        check(b + ih <= bb + 1, s[1] .. " sits below the hero")
        check(nl + nw <= l + 1 or nl >= l + iw - 1, s[1] .. "'s name beside its icon")
        check(not last or l >= last, s[1] .. " in the game's order, left to right")
        last = l + iw
      end
    end
  end
  place(LEFT, "left")
  place(RIGHT, "right")
  place(BOTTOM, "bottom")
  -- each slot its own plate, on one grid: the columns' plates and the weapons' level with each other row by row,
  -- none over the hero's card or the stats column, none over another
  local cl, cb, cw, ch = FakeGame.rect(A, C.hero)
  local sl = FakeGame.rect(A, C.statsView)
  local plates = {}
  for _, list in ipairs({ LEFT, RIGHT, BOTTOM }) do
    for _, s in ipairs(list) do
      local w = slotOf(s[1])
      local l, b, pw, ph = FakeGame.rect(A, w)
      check(w._backdrop and w._backdrop.edgeFile, s[1] .. " sits on a plate in the game's edge")
      check(l + pw <= cl + 1 or l >= cl + cw - 1 or b + ph <= cb + 1, s[1] .. "'s plate clear of the hero's card")
      check(l + pw <= sl - 1, s[1] .. "'s plate clear of the stats column")
      for _, o in ipairs(plates) do
        check(l + pw <= o[1] or o[1] + o[3] <= l or b + ph <= o[2] or o[2] + o[4] <= b, s[1] .. " clear of " .. o[5])
      end
      plates[#plates + 1] = { l, b, pw, ph, s[1] }
    end
  end
  for i = 1, 8 do
    local _, lb = FakeGame.rect(A, slotOf(LEFT[i][1]))
    local _, rb = FakeGame.rect(A, slotOf(RIGHT[i][1]))
    check(lb == rb, LEFT[i][1] .. " level with " .. RIGHT[i][1])
  end
  local _, mb = FakeGame.rect(A, slotOf("mainhand"))
  local _, ob = FakeGame.rect(A, slotOf("offhand"))
  local _, rb = FakeGame.rect(A, slotOf("ranged"))
  check(mb == ob and ob == rb, "the weapons in one row")
  -- the weapons as the game has them (the Director, 17 Dec: "weapons should occupy this space or have margins on the
  -- bottom"): the three together in the band under the hero, centred under it, a real margin under them; the columns
  -- end at Wrist and Trinket 2, level, above the band
  local ml, _, mw, mh = FakeGame.rect(A, slotOf("mainhand"))
  local rl, _, rw = FakeGame.rect(A, slotOf("ranged"))
  check(math.abs((ml + rl + rw) / 2 - (bl + bw / 2)) <= 1, "the weapons' row centred under the hero")
  local _, pb = FakeGame.rect(A, C.page)
  check(mb - pb >= 10, "a margin under the weapons: " .. tostring(mb - pb))
  local _, wb = FakeGame.rect(A, slotOf("wrist"))
  local _, tb = FakeGame.rect(A, slotOf("trinket2"))
  check(wb == tb and wb >= mb + mh + 6, "the columns end at Wrist and Trinket 2, level, clear above the weapons")
  local _, hb = FakeGame.rect(A, C.hero)
  check(mb + mh <= hb - 6, "the weapons' band under the hero's card, apart from it")
  -- the same items, colours and enchants as the list
  local wrist, back, head, chest = slotOf("wrist"), slotOf("back"), slotOf("head"), slotOf("chest")
  check(wrist.name:GetText() == "Magister's Bindings", "each slot's item by name")
  local r, g, b = wrist.name:GetTextColor()
  check(b > r and b > 0.8, "in its rarity's colour")
  r, g, b = chest.name:GetTextColor()
  check(r > g and b > g, "an epic purple")
  check(plain(wrist.sub:GetText()) == "No enchant" and visible(wrist.chevron), "a missing enchant under it, and its chevron")
  local c = wrist.chevron.icon._vertex
  check(c[1] == 1 and c[3] < 0.4, "an amber chevron")
  check(plain(back.sub:GetText()) == "+5 All Resistances", "an enchant, named")
  r, g, b = back.sub:GetTextColor()
  check(g > 0.8 and r < 0.5, "in green")
  check(visible(head.chevron) and not visible(slotOf("waist").chevron) and visible(back.chevron),
    "a chevron only where something can go: the helm's, none on the belt")
  check(plain(slotOf("shirt").name:GetText()) == "Shirt", "an empty slot says what goes there")
  wrist.chevron._scripts.OnEnter(wrist.chevron)
  check(visible(C.tipView) and plain(C.tipView.title:GetText()) == "Best for your Bracers", "the chevron's tip, as in the list")
  wrist.chevron._scripts.OnLeave(wrist.chevron)
  run(1)
  wrist._scripts.OnEnter(wrist)
  check(A.tooltip._shown and A.tooltip._owner == wrist, "hovering a slot shows the item's game tooltip")
  wrist._scripts.OnLeave(wrist)
  -- the switch: one icon in the header, live (no reload), kept per character
  local sw = C.switchButton
  check(visible(sw) and sw.icon._texture == "Interface\\Icons\\INV_Misc_Note_01", "the header's switch shows the list's icon")
  sw._scripts.OnEnter(sw)
  check(plain(A.tooltip._text) == "List", "its tooltip names the view it switches to")
  sw._scripts.OnLeave(sw)
  local model = C.model
  FakeGame.click(A, sw)
  check(visible(C.gearView) and not visible(C.aroundView), "a click: the list, at once")
  check(C.model == model and visible(f), "the same window and hero, nothing made again")
  local lbw = select(3, FakeGame.rect(A, C.box))
  check(lbw > bw, "the hero takes its list-view size again")
  check(A.db().charPanel.views["Azujin Rimetusk"] == "list", "kept for this character")
  check(sw.icon._texture ~= "Interface\\Icons\\INV_Misc_Note_01", "and the switch now shows round the hero")
  -- another character on the account opens round the hero, and keeps its own
  local B = mk("Brakka Ironhide", "WARRIOR", { db = A.db(), race = { "Orc", "Orc" },
    equipped = { [16] = { 12346, 1900 }, [17] = { 12345 } } })
  B.slash("char")
  check(B.ns.char.view() == "around" and visible(B.ns.char.aroundView), "another character: round the hero first")
  B.slash("char")
  check(C.view() == "list", "this one keeps the list")
  FakeGame.click(A, sw)
  check(C.view() == "around" and A.db().charPanel.views["Azujin Rimetusk"] == nil, "round the hero again, the default")
  A.slash("char")
end

-- No text touches a frame's line (the Director, 17 Dec: "need ui margins on the text that's causing tangents"): every
-- line of text on a framed plate, card or column keeps C.CLEAR units inside where the frame's edge art reaches (the
-- game's gold dialog edge 6.5 units in at size 16, its tooltip edge 5 at 16; measured on the art), in both views and
-- with the chevron's tip open. Measured with each font's own size, a little on the large side.
local REACH = { ["Interface\\DialogFrame\\UI-DialogBox-Gold-Border"] = 6.5 / 16,
  ["Interface\\Tooltips\\UI-Tooltip-Border"] = 5 / 16 }
local function tangents(c, root)
  local list = {}
  for _, t in ipairs(FakeGame.tangents(c, root, REACH, c.ns.char.CLEAR)) do
    list[#list + 1] = string.format("%q %s %.1f < %.1f", plain(t.text), t.side, t.gap, t.need)
  end
  return list
end
do
  local M = mk("Azujin Rimetusk", "MAGE", { measure = FakeGame.sizedMeasure })
  local MC = M.ns.char
  check(MC.CLEAR >= 4, "a margin to keep")
  M.env.FantasyForceCharDB.rpVoice = { voice = "mystic" }
  MC.setView("around")
  M.slash("char")
  local f = M.env.FantasyForceCharPanel
  check(visible(f) and visible(MC.aroundView), "(the page open, round the hero)")
  local hero = MC.hero
  check(plain(hero.line:GetText()):find("Level 60") and plain(hero.rank:GetText()) ~= "", "(the hero's lines shown)")
  check(plain(hero.epithet:GetText()) == "the Mystic", "(the epithet under the name)")
  local bad = tangents(M, f)
  check(#bad == 0, "round the hero, text clear of every frame's line: " .. table.concat(bad, "; "))
  -- a mage's best stats fit the column whole, nothing cut at its foot (a longer list scrolls, clear of the gold)
  local s = MC.statsView
  check(s.list.length <= s.clip.view, "a mage's best stats fit the column: " .. s.list.length .. " of " .. s.clip.view)
  check(visible(s.little) and plain(s.little:GetText()):find("Strength"), "(little use to you, shown)")
  -- the hero's lines in from the card's gold as far as the name's plate keeps its own
  local hl = FakeGame.rect(M, hero)
  local ll = FakeGame.glyphs(M, hero.line)
  check(ll - hl >= 6.5 + MC.CLEAR, "the level line in from the card's edge: " .. (ll - hl))
  local wrist = MC.aroundView.slots.wrist
  wrist.chevron._scripts.OnEnter(wrist.chevron)
  check(visible(MC.tipView), "(the chevron's tip open)")
  bad = tangents(M, MC.tipView)
  check(#bad == 0, "the chevron's tip, text clear of its lines: " .. table.concat(bad, "; "))
  wrist.chevron._scripts.OnLeave(wrist.chevron)
  run(1)
  -- and no frame touches its neighbour (the Director, 17 Dec: "need margins on the sides here"): round the hero,
  -- every slot's plate (its item-slot frame's gold as far as the art reaches: 0.625 of the texture, measured), the
  -- hero's card and the stats column keep MC.GUTTER apart, side to side and row to row
  check(MC.GUTTER and MC.GUTTER >= 12, "a gutter between frames: " .. tostring(MC.GUTTER))
  local frames, names = { MC.hero, MC.statsView }, { "the hero's card", "the stats column" }
  for key, w in pairs(MC.aroundView.slots) do
    frames[#frames + 1], names[#names + 1] = w, key
  end
  local close = {}
  for _, p in ipairs(FakeGame.crowding(M, frames, MC.GUTTER, { ["Interface\\Buttons\\UI-Quickslot2"] = 0.625 }, names)) do
    close[#close + 1] = string.format("%s and %s %.1f apart", p.a, p.b, p.gap)
  end
  table.sort(close)
  check(#close == 0, "round the hero, each frame " .. MC.GUTTER .. " from the next: " .. table.concat(close, "; "))
  -- the gutters come out of the slots' plates, not past the page: the stats column where it was, the plates inside
  local pl = FakeGame.rect(M, MC.page)
  local sl = FakeGame.rect(M, MC.statsView)
  check(sl == pl + MC.statsX, "the stats column where it was")
  for key, w in pairs(MC.aroundView.slots) do
    check(FakeGame.rect(M, w) >= pl, key .. " inside the page")
  end
  -- the gutters narrowed the plates: a name too long for its line keeps the plates' size (the one-size block below has
  -- the rest); over its enchant line, Choker of Enlightenment ends in the game's "..."
  local function size(fs) return tonumber(M.measureFont(fs):match("|([%d%.]+)$")) end
  local neck, head = MC.aroundView.slots.neck, MC.aroundView.slots.head
  local plate = MC.ITEM_SIZE.plate
  check(size(neck.name) == plate and neck.name:IsTruncated(), "the Choker the plates' size, its long name cut short: "
    .. tostring(size(neck.name)))
  check(size(head.name) == plate, "Magister's Crown the plates' size")
  bad = tangents(M, f)
  check(#bad == 0, "round the hero, a long name still clear of every line: " .. table.concat(bad, "; "))
  MC.setView("list")
  bad = tangents(M, f)
  check(#bad == 0, "the list, text clear of every frame's line: " .. table.concat(bad, "; "))
  M.slash("char")
end

-- The chevron's tip opens at the mouse, as a tooltip does: its top left at the pointer, below and to the right of it,
-- flipped to stay on the screen near its right or bottom edge. A click keeps it there; another chevron moves it;
-- Escape or a click elsewhere closes it. The stats column keeps showing the stats.
do
  A.slash("char")
  local f = A.env.FantasyForceCharPanel
  check(visible(f) and C.view() == "around", "(the page open, round the hero)")
  local tip, s = C.tipView, C.statsView
  local wrist, hands = C.aroundView.slots.wrist, C.aroundView.slots.hands
  local function at(x, y) A.opts.cursor = function() return x, y end end
  local function edges(fr) local l, b, w, h = FakeGame.rect(A, fr) return l, b + h, l + w, b end -- left, top, right, bottom
  local sl, st, sr, sb = edges(s)
  local function clearOfStats(what)
    -- the stats stay shown where they are; the tip is placed by the pointer, never at the stats column's place
    local l = edges(tip)
    local nl, nt, nr, nb = edges(s)
    check(visible(s) and nl == sl and nt == st and plain(s.rows[1].name:GetText()) == "Hit", what .. ": the stats column as it was")
    check(math.abs(l - (sl + 4)) > 2, what .. ": the tip not at the stats column's place")
  end
  at(300, 420)
  wrist.chevron._scripts.OnEnter(wrist.chevron)
  local l, t, r, b = edges(tip)
  check(visible(tip) and plain(tip.title:GetText()) == "Best for your Bracers", "hovering a chevron opens its tip")
  check(l >= 300 and l <= 312 and t <= 420 and t >= 408, "its top left at the pointer: " .. l .. ", " .. t)
  check(r > l + 100 and b < t - 60, "below and to the right of it")
  clearOfStats("by the bracers")
  check(visible(s) and plain(s.rows[1].name:GetText()) == "Hit", "the stats column still shows the stats")
  wrist.chevron._scripts.OnLeave(wrist.chevron)
  run(1)
  check(not visible(tip), "it goes when the mouse leaves")
  -- near the screen's right edge it opens to the pointer's left; near the bottom, above it
  at(A.screenW - 30, 420)
  wrist.chevron._scripts.OnEnter(wrist.chevron)
  l, t, r, b = edges(tip)
  check(r <= A.screenW - 30 and r >= A.screenW - 44 and l >= 0 and t <= 420 and t >= 408, "flipped left at the right edge: " .. l .. " to " .. r)
  wrist.chevron._scripts.OnLeave(wrist.chevron)
  run(1)
  at(300, 30)
  wrist.chevron._scripts.OnEnter(wrist.chevron)
  l, t, r, b = edges(tip)
  check(b >= 30 and b <= 44 and t <= A.screenH and l >= 300, "flipped up at the bottom: " .. b .. " to " .. t)
  wrist.chevron._scripts.OnLeave(wrist.chevron)
  run(1)
  -- a click keeps it where it opened, the mouse gone
  at(300, 420)
  FakeGame.click(A, wrist.chevron)
  wrist.chevron._scripts.OnLeave(wrist.chevron)
  run(1)
  l, t = edges(tip)
  check(visible(tip) and visible(tip.close) and l >= 300 and l <= 312, "a click keeps it there, with a close button")
  -- another chevron moves it there, with that slot's enchants
  at(900, 600)
  hands.chevron._scripts.OnEnter(hands.chevron)
  l, t = edges(tip)
  check(plain(tip.title:GetText()) == "Best for your Gloves" and l >= 900 and l <= 912 and t <= 600 and t >= 588,
    "another chevron moves it: " .. plain(tip.title:GetText()) .. " at " .. l .. ", " .. t)
  clearOfStats("by the gloves")
  -- Escape closes the tip and leaves the page open
  FakeGame.click(A, hands.chevron)
  check(visible(tip), "(kept)")
  FakeGame.pressEscape(A)
  check(not visible(tip) and visible(f), "Escape closes the tip, the page stays")
  -- a click elsewhere closes it; a click on it doesn't
  FakeGame.click(A, hands.chevron)
  l, t, r, b = edges(tip)
  at((l + r) / 2, (t + b) / 2)
  A.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  check(visible(tip), "a click on the tip keeps it")
  at(40, 40)
  A.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  check(not visible(tip), "a click elsewhere closes it")
  A.opts.cursor = nil
  A.slash("char")
end

-- Text in its box (the Director, 17 Dec, build 11: "we need to make sure text always stays in the box like the minor
-- haste text over runs the box"): every shown line of text lies inside the frame it's drawn on, side to side, and top
-- to bottom where nothing scrolls it. A line cut short with the game's "..." stays in its box; a tip's lines are whole.
-- Measured with each font's own size, a little on the large side.
local function overflows(c, root, whole)
  local out = {}
  local function walk(f, clipped)
    if not f:IsVisible() then return end
    clipped = clipped or rawget(f, "_clips")
    local fl, fb, fw, fh = FakeGame.rect(c, f)
    for _, r in ipairs(f._regions) do
      if fl and r._kind == "FontString" and r:IsVisible() and plain(r._text) ~= "" then
        local gl, gb, gw, gh = FakeGame.glyphs(c, r)
        if gl then
          local what = string.format("%q", plain(r._text):sub(1, 40))
          if gl < fl - 0.5 or gl + gw > fl + fw + 0.5 then
            out[#out + 1] = what .. string.format(" past its box's side (%.0f to %.0f in %.0f to %.0f)", gl, gl + gw, fl, fl + fw)
          end
          if not clipped and (gb < fb - 0.5 or gb + gh > fb + fh + 0.5) then
            out[#out + 1] = what .. string.format(" past its box's top or foot (%.0f to %.0f in %.0f to %.0f)", gb, gb + gh, fb, fb + fh)
          end
          if whole and r._w and r._wrap == false and c.measure(r._text, c.measureFont(r)) > r._w + 0.5 then
            out[#out + 1] = what .. " cut short"
          end
        end
      end
    end
    for _, ch in ipairs(f._children) do walk(ch, clipped) end
  end
  walk(root)
  return out
end

-- The rank on each of your best (Option C, Warcraft Enamel Crest Plaque, picked by the Director on
-- qr_01MA5SKJQS7RXPAAWQS2Z6): a bevelled heraldic shield-octagon crest (CharBadge, 128x128; char-art.test.mjs checks
-- the art) tinted by tier (#1 bright crowned gold, #2-3 antique gold, #4-6 burnished bronze), with a subtle FavorGlow
-- aura behind #1 only; luminous ivory-gold Cinzel serif numerals (CharHeading) with a crisp dark shadow, optically
-- centered at both 24px (Best stats) and 15px (All stats), non-clickable indicators with zero overlap/overflow.
do
  local B = mk("Azujin Rimetusk", "MAGE", { measure = FakeGame.sizedMeasure })
  local BC = B.ns.char
  B.slash("char")
  run(0.3)
  local s = BC.statsView
  local function lin(v) return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
  local function lum(c) return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3]) end
  local function nearColor(a, b)
    return a and b and math.abs(a[1] - b[1]) < 0.005 and math.abs(a[2] - b[2]) < 0.005 and math.abs(a[3] - b[3]) < 0.005
  end
  -- Peak royal-slate enamel well RGB in CharBadge.tga (worst-case brightest well pixel for WCAG contrast check)
  local WELL_PEAK = { 0.14, 0.18, 0.26 }
  local sl, sb, sw, sh = FakeGame.rect(B, s)
  local ranked, prevBottom = 0, nil
  for i, r in ipairs(s.rows) do
    if visible(r.badge) then
      ranked = ranked + 1
      check(r.badge._texture:find("CharBadge$"), i .. ": enamel crest badge: " .. tostring(r.badge._texture))
      check(r.badge._kind == "Texture" and not r.badgeLit and not r.badge._mouse, i .. ": non-clickable indicator")
      local file, size = B.measureFont(r.num):match("^@(.-)|([%d%.]+)$")
      local bl, bb, bw, bh = FakeGame.rect(B, r.badge)
      check(math.abs(bw - 24) < 0.5 and math.abs(bh - 24) < 0.5, i .. ": 24px Best stats badge")
      check(file and file:find("CharHeading", 1, true) and tonumber(size) >= bh * 0.60 and tonumber(size) <= bh * 0.72,
        i .. ": Cinzel serif numeral proportional to badge: " .. tostring(B.measureFont(r.num)) .. " on " .. bh)
      -- optical centering: centered horizontally, -0.5pt vertical anchor drop, glyphs inside badge middle
      local pt = r.num._points and r.num._points[1]
      check(pt and pt.point == "CENTER" and pt.relPoint == "CENTER" and pt.rel == r.badge
        and math.abs((pt.x or 0)) < 0.01 and math.abs((pt.y or 0) + 0.5) < 0.01,
        i .. ": optical center anchor (0, -0.5)")
      local gl, gb, gw, gh = FakeGame.glyphs(B, r.num)
      check(math.abs((gl + gw / 2) - (bl + bw / 2)) < 1 and math.abs((gb + gh / 2) - (bb + bh / 2)) < 1.5,
        i .. ": numeral glyphs centered in badge")
      check(gl >= bl and gl + gw <= bl + bw and gb >= bb and gb + gh <= bb + bh,
        i .. ": numeral stays inside badge bounds")
      -- crisp shadow under luminous ivory-gold numeral
      check(r.num._shadowColor and r.num._shadowColor[4] >= 0.90, i .. ": crisp numeral shadow")
      check(r.num._shadowOffset and r.num._shadowOffset[1] == 1 and r.num._shadowOffset[2] == -1,
        i .. ": 1,-1 numeral shadow offset")
      -- solid badge alpha and high contrast (>= 8:1) against tinted royal-slate enamel well
      local rim, ink = r.badge._vertex, r.num._color
      check((r.badge._alpha or 1) == 1 and rim and (rim[4] or 1) == 1, i .. ": solid crest alpha")
      local wellTinted = { WELL_PEAK[1] * rim[1], WELL_PEAK[2] * rim[2], WELL_PEAK[3] * rim[3] }
      local a, b = lum(ink), lum(wellTinted)
      local ratio = (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
      check(ratio >= 8.0, string.format("%d: high numeral contrast on enamel well %.2f:1", i, ratio))
      -- zero overlap / overflow with column frame, stat icon, stat name, and previous row's badge
      check(bl >= sl + 6 and bl + bw <= sl + sw - 6 and bb >= sb and bb + bh <= sb + sh,
        i .. ": badge inside stats column bounds")
      local il = FakeGame.rect(B, r.icon)
      local nl = FakeGame.rect(B, r.name)
      check(bl + bw + 2 <= il and bl + bw + 2 <= nl, i .. ": badge clear of stat icon and name")
      if prevBottom then check(bb + bh <= prevBottom, i .. ": badge does not overlap row above") end
      prevBottom = bb
    end
  end
  check(ranked == 6, "(a mage's 6 best stats ranked: " .. ranked .. ")")
  -- Tiered vertex & ink colors: #1 bright crowned gold > #2-3 antique gold > #4-6 burnished bronze
  local T = BC.BADGE.tiers
  check(T and nearColor(s.rows[1].badge._vertex, T[1].rim) and nearColor(s.rows[1].num._color, T[1].ink), "#1 bright gold tier")
  for i = 2, 3 do
    check(T and nearColor(s.rows[i].badge._vertex, T[2].rim) and nearColor(s.rows[i].num._color, T[2].ink), "#" .. i .. " antique gold tier")
  end
  for i = 4, 6 do
    check(T and nearColor(s.rows[i].badge._vertex, T[3].rim) and nearColor(s.rows[i].num._color, T[3].ink), "#" .. i .. " burnished bronze tier")
  end
  check(lum(s.rows[1].badge._vertex) > lum(s.rows[2].badge._vertex)
    and lum(s.rows[2].badge._vertex) > lum(s.rows[4].badge._vertex), "tiered badge brightness descends #1 > #2-3 > #4-6")
  -- Subtle FavorGlow aura behind #1 only; hidden for #2-6
  local r1 = s.rows[1]
  check(visible(r1.ring) and r1.ring._texture:find("FavorGlow$") and r1.ring._blend == "ADD"
    and (r1.ring._sublevel or 0) < (r1.badge._sublevel or 0), "#1 subtle additive FavorGlow aura behind crest")
  for i = 2, ranked do check(not visible(s.rows[i].ring), i .. ": no glow aura on #2-6") end
  B.slash("char")
end

-- One size in a set of boxes (the Director, 17 Dec, build 12, of two plates: "i don't think i like text being different
-- sizes in these boxes": "Rune of the Dawn" big beside "Royal Seal of Eldre'T..." made smaller and still cut short).
-- Every item name in the slot boxes is one size, in both views; a long name never shrinks: it wraps to a second line at
-- the same size, and only past two lines ends in "...". A plate with an enchant line under its name has the room for
-- one line of it (a long one ends in "..."). Nothing on the page sizes its text to fit: the same page with the
-- Director's gear and with the longest names there are has every line of text in the same font and size.
do
  local items = {}
  for id, it in pairs(ITEMS) do items[id] = it end
  items[18468] = { name = "Royal Seal of Eldre'Thalas", quality = 3, ilvl = 62, equip = "INVTYPE_TRINKET" }
  items[19812] = { name = "Rune of the Dawn", quality = 3, ilvl = 63, equip = "INVTYPE_TRINKET" }
  items[21207] = { name = "Signet Ring of the Bronze Dragonflight", quality = 4, ilvl = 70, equip = "INVTYPE_FINGER" }
  items[19019] = { name = "Thunderfury, Blessed Blade of the Windseeker", quality = 5, ilvl = 80,
    equip = "INVTYPE_WEAPONMAINHAND" }
  items[18814] = { name = "Choker of the Fire Lord", quality = 4, ilvl = 78, equip = "INVTYPE_NECK" }
  -- (a name longer than any the game has: past two lines)
  items[99001] = { name = "Ancient Petrified Leaf of the Eternal Grove's Keepers", quality = 4, ilvl = 70,
    equip = "INVTYPE_TRINKET" }
  -- the Director's: their enchants (chest, wrist, hands), the seal and the rune as trinkets
  local gear = {}
  for slot, g in pairs(GEAR) do gear[slot] = { g[1], g[2] } end
  gear[5], gear[9], gear[10] = { 14152, 913 }, { 16683, 927 }, { 16684, 8492 }
  gear[13], gear[14] = { 18468 }, { 19812 }
  local L = mk("Azujin Rimetusk", "MAGE", { measure = FakeGame.sizedMeasure, items = items, equipped = gear })
  local LC = L.ns.char
  LC.setView("around")
  L.slash("char")
  local f = L.env.FantasyForceCharPanel
  check(visible(f), "(the page open)")
  local function fontOf(fs) return L.measureFont(fs) end
  -- every line of text on the page, in both views and every column, and its font
  local function fonts()
    local out = {}
    local function walk(fr)
      for _, r in ipairs(fr._regions) do if r._kind == "FontString" then out[r] = fontOf(r) end end
      for _, ch in ipairs(fr._children) do walk(ch) end
    end
    walk(f)
    return out
  end
  local plates, rows = LC.aroundView.slots, {}
  for _, r in ipairs(LC.gearView.rows or {}) do if r.data then rows[r.data.key] = r end end
  local plate, list = "|" .. LC.ITEM_SIZE.plate, "|" .. LC.ITEM_SIZE.list
  local function oneSize(what)
    local odd = {}
    for key, w in pairs(plates) do
      if not fontOf(w.name):find(plate, 1, true) then odd[#odd + 1] = key .. " " .. fontOf(w.name) end
    end
    for key, r in pairs(rows) do
      if not fontOf(r.name):find(list, 1, true) then odd[#odd + 1] = "list " .. key .. " " .. fontOf(r.name) end
    end
    table.sort(odd)
    check(#odd == 0, what .. ", every name its boxes' one size: " .. table.concat(odd, "; "))
  end
  oneSize("the Director's gear")
  local before = fonts()
  -- the seal wraps to a second line at the plates' size, whole, inside its plate; the rune on one line
  local seal, rune = plates.trinket1, plates.trinket2
  check(plain(seal.name:GetText()) == "Royal Seal of Eldre'Thalas", "(the seal on the first trinket)")
  check(seal.name:GetNumLines() == 2 and not seal.name:IsTruncated(),
    "the seal's long name on two lines, whole: " .. seal.name:GetNumLines() .. " lines, cut " .. tostring(seal.name:IsTruncated()))
  check(rune.name:GetNumLines() == 1 and not rune.name:IsTruncated(), "Rune of the Dawn on one line")
  local _, gb, _, gh = FakeGame.glyphs(L, seal.name)
  local _, pb, _, ph = FakeGame.rect(L, seal)
  check(gb >= pb + 3.8 + LC.CLEAR - 0.5 and gb + gh <= pb + ph - 3.8 - LC.CLEAR + 0.5,
    string.format("both lines inside the plate's gold: %.1f to %.1f in %.1f to %.1f", gb, gb + gh, pb, pb + ph))
  local bad = overflows(L, f)
  check(#bad == 0, "round the hero, every line in its box: " .. table.concat(bad, "; "))
  LC.setView("list")
  bad = overflows(L, f)
  check(#bad == 0, "the list, every line in its box: " .. table.concat(bad, "; "))
  LC.setView("around")
  -- the longest names: one size still, nothing on the page changed its font or size
  L.opts.equipped[11], L.opts.equipped[16], L.opts.equipped[2], L.opts.equipped[13] = { 21207 }, { 19019 }, { 18814 }, { 99001 }
  L.opts.equipped[17] = nil
  L.fire("PLAYER_EQUIPMENT_CHANGED", 16)
  run(1)
  check(plain(plates.mainhand.name:GetText()):find("Thunderfury", 1, true), "(the longest names worn)")
  oneSize("the longest names")
  local changed = {}
  for fs, font in pairs(fonts()) do
    if before[fs] and before[fs] ~= font then changed[#changed + 1] = plain(fs:GetText()):sub(1, 30) .. " " .. before[fs] .. " to " .. font end
  end
  check(#changed == 0, "nothing on the page sizes its text to fit: " .. table.concat(changed, "; "))
  -- past two lines, the game's "..." on the second; where the enchant line takes the room, one line and its "..."
  local leaf = plates.trinket1
  check(leaf.name:GetNumLines() == 2 and leaf.name:IsTruncated(), "a name past two lines ends on the second")
  local tf = plates.mainhand
  check(plain(tf.sub:GetText()) ~= "" and tf.name:GetNumLines() == 1 and tf.name:IsTruncated(),
    "over an enchant line, one line of name: " .. tf.name:GetNumLines())
  bad = overflows(L, f)
  check(#bad == 0, "the longest names, every line in its box: " .. table.concat(bad, "; "))
  LC.setView("list")
  bad = overflows(L, f)
  check(#bad == 0, "the list, the longest names in their boxes: " .. table.concat(bad, "; "))
  LC.setView("around")
  -- no shrink-to-fit left in the page's code
  local looked = 0
  for _, s in ipairs(SOURCES) do
    if s.name:find("Char", 1, true) then
      looked = looked + 1
      check(not s.src:find("%f[%w_]fitName%f[^%w_]"), s.name .. ": no name fitted by a smaller size")
    end
  end
  check(looked >= 4, "(the page's files looked through: " .. looked .. ")")
  L.slash("char")
end

-- The enchant tip, from the Director's Notes in game (17 Dec, build 11): "It's also too hard to see just the hover over
-- window we should dim the character panel while hovering and make it easier to not 'lose' the hover over window right
-- now only the chevron shows it so it's easy to move your mouse off and just see the item like gloves".
do
  local T = mk("Azujin Rimetusk", "MAGE", { measure = FakeGame.sizedMeasure })
  local TC = T.ns.char
  local function visible(f) return f and f:IsVisible() and true or false end
  T.slash("char")
  local f = T.env.FantasyForceCharPanel
  check(visible(f) and TC.view() == "around", "(the page open, round the hero)")
  -- text in its box: the whole page, both views, and every chevron's tip with its makers and Track mats
  local bad = overflows(T, f)
  check(#bad == 0, "round the hero, every line in its box: " .. table.concat(bad, "; "))
  TC.setView("list")
  bad = overflows(T, f)
  check(#bad == 0, "the list, every line in its box: " .. table.concat(bad, "; "))
  TC.setView("around")
  T.db().shared.crafters["Pip Ashwhistle"] = { class = "PRIEST", updated = now,
    professions = { Enchanting = { skill = 300, recipes = { { id = 1220624 }, { id = 13948 }, { id = 1213626 } } } } }
  T.ns.ff.ui.crafts = nil
  T.ns.ff.requestFrom = function() return true, 1, {} end
  T.ns.ff.trackMats = function() return true end
  T.ns.ff.isMatsTracked = function() return false end
  local tip = TC.tipView
  -- its buttons (the Director, 17 Dec, build 12, of Request jammed against the tip's edge with "Faster casts" running
  -- under it: "needs more margin"): each the tip's full inner margin (its text's, 12) in from its right, and no line
  -- of text under or over one: a line beside a button wraps before it. (The pinned tip's X sits on its corner, as a
  -- window's does.)
  local function buttonsClear(c, what)
    local tl, _, tw = FakeGame.rect(c, tip)
    local btns, texts, out = {}, {}, {}
    local function walk(f)
      for _, r in ipairs(f._regions) do
        if r._kind == "FontString" and r:IsVisible() and plain(r._text) ~= "" then texts[#texts + 1] = r end
      end
      for _, ch in ipairs(f._children) do
        if ch:IsVisible() then
          if ch._kind == "Button" and ch ~= tip.close then btns[#btns + 1] = ch end
          walk(ch)
        end
      end
    end
    walk(tip)
    for _, b in ipairs(btns) do
      local bl, bb, bw, bh = FakeGame.rect(c, b)
      local name = plain(b:GetText() or "?")
      if bl + bw > tl + tw - 12 + 0.5 then
        out[#out + 1] = string.format("%s %.1f in from the tip's right", name, tl + tw - bl - bw)
      end
      for _, fs in ipairs(texts) do
        if fs:GetParent() ~= b then
          local gl, gb, gw, gh = FakeGame.glyphs(c, fs)
          if gl and gl < bl + bw - 0.5 and gl + gw > bl + 0.5 and gb < bb + bh - 0.5 and gb + gh > bb + 0.5 then
            out[#out + 1] = string.format("%q under %s", plain(fs._text):sub(1, 30), name)
          end
        end
      end
    end
    check(#out == 0, what .. ", its buttons clear: " .. table.concat(out, "; "))
    return #btns
  end
  local seen, buttons = 0, 0
  for key, w in pairs(TC.aroundView.slots) do
    if visible(w.chevron) then
      w.chevron._scripts.OnEnter(w.chevron)
      check(visible(tip), "(" .. key .. "'s tip open)")
      seen = seen + 1
      bad = overflows(T, tip, true)
      check(#bad == 0, key .. "'s tip, every line whole and in its box: " .. table.concat(bad, "; "))
      buttons = buttons + buttonsClear(T, key .. "'s tip")
      local _, _, tw = FakeGame.rect(T, tip)
      check(tw <= 300, key .. "'s tip a tooltip's width: " .. tw)
      TC.hideTip(true)
    end
  end
  check(seen >= 8, "(every chevron's tip looked at: " .. seen .. ")")
  -- and where the guild's request is one Request button (no asking makers one by one), as the Director's build had it
  local requestFrom = T.ns.ff.requestFrom
  T.ns.ff.requestFrom = nil
  local requests = 0
  for key, w in pairs(TC.aroundView.slots) do
    if visible(w.chevron) then
      w.chevron._scripts.OnEnter(w.chevron)
      for _, e in ipairs(tip.entries) do if e.ask and e.ask:IsVisible() then requests = requests + 1 end end
      buttonsClear(T, key .. "'s tip with Request")
      bad = overflows(T, tip, true)
      check(#bad == 0, key .. "'s tip with Request, every line whole and in its box: " .. table.concat(bad, "; "))
      TC.hideTip(true)
    end
  end
  check(buttons >= 3 and requests >= 2, "(buttons looked at: " .. buttons .. ", Request " .. requests .. ")")
  T.ns.ff.requestFrom = requestFrom
  -- the gloves' Minor Haste (a Fire mage's #1), the line the Director saw run past the edge, wraps inside it
  T.opts.talents = { 0, 31, 20 }
  local hands = TC.aroundView.slots.hands
  hands.chevron._scripts.OnEnter(hands.chevron)
  local haste
  for _, e in ipairs(tip.entries) do if e.data and e.data.name == "Minor Haste" then haste = e end end
  check(haste and plain(haste.effect:GetText()):find("Faster casts and swings", 1, true), "(Minor Haste's line and its note)")
  local tl, _, tw = FakeGame.rect(T, tip)
  local el, _, ew = FakeGame.glyphs(T, haste.effect)
  check(el + ew <= tl + tw - 4, "Minor Haste's line inside the tip: " .. (el + ew) .. " of " .. (tl + tw))
  -- (the check sees build 11's fault: the same line given no width runs past the tip's side)
  haste.effect:SetWidth(0)
  bad = overflows(T, tip, true)
  check(#bad > 0 and bad[1]:find("past its box's side", 1, true), "(the check catches a line past its box)")
  haste.effect:SetWidth(TC.TIP_W - 24)
  TC.hideTip(true)
  T.opts.talents = nil
  T.ns.ff.requestFrom, T.ns.ff.trackMats, T.ns.ff.isMatsTracked = nil, nil, nil

  -- the page dims behind the tip: a dark scrim over the whole window, the tip bright above it, the mouse going through
  -- it (the chevrons and slots under it still answer); it eases in and out
  local function at(x, y) T.opts.cursor = function() return x, y end end
  local function mid(fr) local l, b, w, h = FakeGame.rect(T, fr) return l + w / 2, b + h / 2 end
  local wrist = TC.aroundView.slots.wrist
  at(mid(wrist.chevron))
  wrist.chevron._scripts.OnEnter(wrist.chevron)
  for _ = 1, 10 do FakeGame.update(T, 0.03) end
  local scrim = TC.scrim
  check(visible(scrim), "a scrim while the tip is up")
  local sl, sb, sw, sh = FakeGame.rect(T, scrim)
  local fl, fb, fw, fh = FakeGame.rect(T, f)
  check(sl <= fl and sb <= fb and sl + sw >= fl + fw and sb + sh >= fb + fh, "over the whole window")
  check(scrim.fill and scrim.fill._colorTex and scrim.fill._colorTex[1] < 0.1 and scrim:GetAlpha() * scrim.fill._colorTex[4] >= 0.45,
    "dark, about half over the page: " .. scrim:GetAlpha() * ((scrim.fill and scrim.fill._colorTex or { 0, 0, 0, 0 })[4]))
  local S = FakeGame.STRATA
  local function above(a, b)
    local sa, sb2 = S[FakeGame.strata(a)], S[FakeGame.strata(b)]
    if sa ~= sb2 then return sa > sb2 end
    return FakeGame.level(a) > FakeGame.level(b)
  end
  check(above(tip, scrim), "the tip above it")
  check(above(scrim, TC.page) and above(scrim, TC.hero) and above(scrim, TC.statsView) and above(scrim, wrist), "the page under it")
  check(not scrim:IsMouseEnabled(), "the mouse goes through it")
  check(FakeGame.mouseAt(T, mid(wrist.chevron)) == wrist.chevron, "the chevron under it still takes the mouse")
  check(tip:GetAlpha() == 1, "the tip itself bright")

  -- hover intent: off the chevron toward the tip, the tip waits; on the tip, it stays. The tip opens a few units below
  -- and right of the pointer; the mouse slides off the chevron's right side and along over the plate, beside the tip's
  -- top, before dropping into it.
  local cx, cy = mid(wrist.chevron)
  local cl, cb, cw, ch = FakeGame.rect(T, wrist.chevron)
  local l, b, w, h = FakeGame.rect(T, tip)
  local function off(dx, dy) return cl + cw + dx, cy + dy end -- right of the chevron
  local function onTip(x, y) return x >= l and x <= l + w and y >= b and y <= b + h end
  local function onChevron(x, y) return x >= cl and x <= cl + cw and y >= cb and y <= cb + ch end
  local px, py = off(24, 1)
  check(not onTip(px, py) and not onChevron(px, py), "(along the way: on neither)")
  at(off(1, 0))
  wrist.chevron._scripts.OnLeave(wrist.chevron)
  -- partway along the way, over the bracers' own plate
  at(off(12, 1))
  wrist._scripts.OnEnter(wrist)
  check(not (T.tooltip._shown and T.tooltip._owner == wrist), "the bracers' own tooltip doesn't show while the tip is up")
  run(0.3)
  at(off(24, 1))
  run(0.3)
  check(visible(tip), "on its way to the tip, the tip waits (past the moment's grace)")
  at(l + w / 2, b + h / 2)
  tip._scripts.OnEnter(tip)
  run(3)
  check(visible(tip) and visible(scrim), "on the tip, it stays")
  -- over a button in it (its own OnLeave fires as the mouse goes onto the button), still on the tip
  tip._scripts.OnLeave(tip)
  run(1)
  check(visible(tip), "on a button in the tip, it stays")
  -- off it, away from both: a moment, then it goes, and the scrim with it
  at(fl + 10, fb + 10)
  tip._scripts.OnLeave(tip)
  run(0.1)
  check(visible(tip), "off the tip, a moment's grace")
  run(1)
  for _ = 1, 10 do FakeGame.update(T, 0.03) end
  check(not visible(tip) and not visible(scrim), "then it goes, the scrim with it")
  -- back on the item, its own tooltip again
  at(mid(wrist))
  wrist._scripts.OnEnter(wrist)
  check(T.tooltip._shown and T.tooltip._owner == wrist, "the tip gone, the item's tooltip again")
  wrist._scripts.OnLeave(wrist)
  -- off the chevron the other way, away from the tip: it goes after the moment
  at(mid(wrist.chevron))
  wrist.chevron._scripts.OnEnter(wrist.chevron)
  check(visible(tip), "(open again)")
  l, b, w, h = FakeGame.rect(T, tip)
  at(cl - 1, cy)
  wrist.chevron._scripts.OnLeave(wrist.chevron)
  at(cl - 30, cy + 20)
  run(1)
  check(not visible(tip), "off the chevron, away from the tip: it goes")
  -- on the way but never arriving: it goes once the grace is over
  at(mid(wrist.chevron))
  wrist.chevron._scripts.OnEnter(wrist.chevron)
  l, b, w, h = FakeGame.rect(T, tip)
  at(off(1, 0))
  wrist.chevron._scripts.OnLeave(wrist.chevron)
  at(off(30, 1))
  run(0.6)
  check(visible(tip), "(waiting on the way)")
  run(3)
  check(not visible(tip), "stopped on the way, it goes in time")
  -- on the way, passing over another chevron doesn't take the tip there
  at(mid(wrist.chevron))
  wrist.chevron._scripts.OnEnter(wrist.chevron)
  l, b, w, h = FakeGame.rect(T, tip)
  at(off(1, 0))
  wrist.chevron._scripts.OnLeave(wrist.chevron)
  local other = TC.aroundView.slots.chest
  at(off(20, 1))
  other.chevron._scripts.OnEnter(other.chevron)
  check(plain(tip.title:GetText()) == "Best for your Bracers", "crossing another chevron on the way: the tip stays the bracers'")
  other.chevron._scripts.OnLeave(other.chevron)
  at(l + w / 2, b + h / 2)
  tip._scripts.OnEnter(tip)
  run(1)
  check(visible(tip) and plain(tip.title:GetText()) == "Best for your Bracers", "and reaches it")
  -- a click pins it: leaving both, it stays; Escape closes it, and the scrim
  FakeGame.click(T, wrist.chevron)
  at(fl + 10, fb + 10)
  tip._scripts.OnLeave(tip)
  run(2)
  check(visible(tip) and visible(tip.close), "pinned: it stays, with its X")
  FakeGame.pressEscape(T)
  for _ = 1, 10 do FakeGame.update(T, 0.03) end
  check(not visible(tip) and not visible(scrim) and visible(f), "Escape closes it and the scrim, the page stays")
  -- a click outside closes a pinned tip; a click on the page outside an unpinned one closes it too
  at(mid(wrist.chevron))
  FakeGame.click(T, wrist.chevron)
  at(fl + 10, fb + 10)
  T.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  check(not visible(tip), "a click outside closes it")
  at(mid(wrist.chevron))
  wrist.chevron._scripts.OnEnter(wrist.chevron)
  at(fl + 10, fb + 10)
  T.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  check(not visible(tip), "and an unpinned one")
  T.opts.cursor = nil
  T.slash("char")
end

-- a class with roles: a priest healer sees the role chips, and picking Caster changes the list
do
  local P = mk("Mirelle Dawnsong", "PRIEST", { stats = { int = 300, spi = 260, sp = 180, heal = 520, crit = 4, spellCrit = 7, mp5 = 30 },
    talents = { 21, 30, 0 } })
  local PC = P.ns.char
  P.slash("char")
  check(P.env.FantasyForceCharPanel:IsVisible(), "a priest's panel opens")
  PC.drawStats()
  local s = PC.statsView
  check(visible(s.chips[1]) and visible(s.chips[2]) and plain(s.chips[1].text:GetText()) == "Healer", "a priest's roles to pick from")
  check(plain(s.rows[1].name:GetText()) == "Healing", "a healer's best first: " .. plain(s.rows[1].name:GetText()))
  FakeGame.click(P, s.chips[2])
  run(1)
  PC.drawStats()
  check(plain(s.rows[1].name:GetText()) == "Hit", "picking Caster: a caster's best first: " .. plain(s.rows[1].name:GetText()))
  check(PC.spec() == "Holy", "the spec from the tree with the most points")
end

-- A talent's rank, from Forever's talent window (C_Traits: the active group's config, each node's rank and the
-- spell its entry teaches) [ST]: read out of a fight and kept, read again when the talents change.
do
  local ranks = { { [11222] = 5, [29438] = 3, [11080] = 2 }, { [11222] = 0, [29438] = 3 } }
  local K = mk("Kettle Brewgut", "MAGE", { talents = { trees = { "Arcane", "Fire", "Frost" }, active = 1,
    groups = { { 32, 16, 3 }, { 0, 48, 3 } }, ranks = ranks } })
  local KC = K.ns.char
  check(KC.talentRank(11222) == 5 and KC.talentRank(29438) == 3, "Arcane Focus 5/5 and Precision 3/3: "
    .. tostring(KC.talentRank(11222)) .. ", " .. tostring(KC.talentRank(29438)))
  check(KC.talentRank(12345) == 0, "a talent not taken: 0")
  -- kept: the window isn't read again till the talents change
  ranks[1][11222] = 3
  check(KC.talentRank(11222) == 5, "kept till the talents change")
  K.fire("TRAIT_CONFIG_UPDATED", 1001)
  check(KC.talentRank(11222) == 3, "read again when they do: " .. tostring(KC.talentRank(11222)))
  -- in a fight the last read stands; after it, the new one
  K.combat = true
  ranks[1][11222] = 4
  K.fire("TRAIT_CONFIG_UPDATED", 1001)
  check(KC.talentRank(11222) == 3, "in a fight: the last read: " .. tostring(KC.talentRank(11222)))
  K.combat = false
  K.fire("PLAYER_REGEN_ENABLED")
  check(KC.talentRank(11222) == 4, "after it, read again: " .. tostring(KC.talentRank(11222)))
  -- the other group's, once it's the active one
  K.opts.talents.active = 2
  K.fire("ACTIVE_TALENT_GROUP_CHANGED", 2, 1)
  check(KC.talentRank(11222) == 0 and KC.talentRank(29438) == 3, "the other group's ranks: " .. tostring(KC.talentRank(11222)))
  -- a game that won't say: 0, never an error
  check(C.talentRank(11222) == 0, "no talent window to read: 0")
end

-- How far each best stat is from what's worth reaching (stat-targets.md and .json [ST]): a bar with its breakpoints,
-- the caps (the game's own rules) and the guides (a guide's gear list, not a cap), and how much is still to go.
local function statRow(st, key) for _, r in ipairs(st.best) do if r.key == key then return r end end end
local function marks(b)
  local out = {}
  for _, m in ipairs(b.marks) do out[#out + 1] = m.value .. " " .. m.label .. " " .. m.kind end
  return table.concat(out, ", ")
end
local DIRECTOR_TALENTS = { trees = { "Arcane", "Fire", "Frost" }, active = 1, groups = { { 32, 16, 3 } },
  ranks = { { [11222] = 5, [29438] = 3 } } }
do
  -- the Director's mage in game, 17 Dec (FF4): 6% from Precision and 5% from gear, Arcane Focus 5/5, 365 spell power
  local M = mk("Azujin Rimetusk", "MAGE", { stats = { spellHit = 6, spellHitRating = 5, sp = 365, spellCrit = 9.11,
    int = 296, spi = 150, sta = 180 }, talents = DIRECTOR_TALENTS })
  local MC, D = M.ns.char, M.ns.charData
  local st = MC.stats("MAGE", "caster")
  local hit = statRow(st, "hit")
  local b = hit.bars and hit.bars[1]
  check(b and b.value == 11 and b.unit == "%", "Hit has its bar, at the sheet's 11%")
  -- the caps: players 4%, a raid boss 17%; never the level-62 boss, which nothing in game has settled
  check(marks(b) == "4 Players cap, 17 Raid boss cap", "Hit's breakpoints: " .. marks(b))
  check(b.aim and b.aim.value == 17 and b.caption == "6% to go · 60 rating", "6% short of a raid boss's 17%: " .. tostring(b.caption))
  check(b.color == D.STAT_COLORS.hit, "in Hit's own colour")
  -- Arcane Focus helps Arcane spells only, so the sheet's number leaves it out: a lighter fill on top, each school
  -- named (the rest by the tree with the points: Fire)
  check(b.extra == 5, "Arcane Focus 5/5 adds 5% to Arcane spells: " .. tostring(b.extra))
  check(b.split == "Fire 11% · Arcane 16% of 17%", "the split: " .. tostring(b.split))
  -- spell power's: Method's pre-raid gear list, a guide
  local sp = statRow(st, "sp").bars[1]
  check(sp.value == 365 and marks(sp) == "377 Pre-raid gear guide" and sp.caption == "12 to go",
    "Spell Power's guide: " .. marks(sp) .. "; " .. tostring(sp.caption))
  -- the stats with nothing to reach have no bar
  check(not statRow(st, "crit").bars and not statRow(st, "int").bars, "Crit and Intellect: no bar")
  -- the bar runs past its last mark, so the mark shows
  check(b.max > 17 and b.max < 22 and sp.max > 377, "the bar's end past its last mark: " .. b.max)
  -- reached: capped (a cap) or reached (a guide)
  M.opts.stats.spellHitRating, M.opts.stats.sp = 11, 400
  st = MC.stats("MAGE", "caster")
  b, sp = statRow(st, "hit").bars[1], statRow(st, "sp").bars[1]
  check(b.aim == nil and b.caption == "Capped", "at 17%: capped: " .. tostring(b.caption))
  check(sp.aim == nil and sp.caption == "Reached", "past the guide: reached: " .. tostring(sp.caption))
  M.opts.stats.spellHitRating, M.opts.stats.sp = 5, 365
  -- a mage leaning Frost: Frost; level: both
  M.opts.talents.groups[1] = { 31, 0, 20 }
  check(statRow(MC.stats("MAGE", "caster"), "hit").bars[1].split == "Frost 11% · Arcane 16% of 17%", "leaning Frost")
  M.opts.talents.groups[1] = { 51, 0, 0 }
  check(statRow(MC.stats("MAGE", "caster"), "hit").bars[1].split == "Fire and Frost 11% · Arcane 16% of 17%",
    "neither: " .. tostring(statRow(MC.stats("MAGE", "caster"), "hit").bars[1].split))
  M.opts.talents.groups[1] = { 32, 16, 3 }
  -- without Arcane Focus: no lighter fill, no split
  M.opts.talents.ranks[1][11222] = 0
  M.fire("TRAIT_CONFIG_UPDATED", 1001)
  b = statRow(MC.stats("MAGE", "caster"), "hit").bars[1]
  check(b.extra == 0 and b.split == nil and b.caption == "6% to go · 60 rating", "no Arcane Focus: one number")
  M.opts.talents.ranks[1][11222] = 5
  M.fire("TRAIT_CONFIG_UPDATED", 1001)
  -- in a fight the game hides the stats: the bar keeps the last read
  local SECRET = setmetatable({}, { __add = function() error("attempt to perform arithmetic on a secret value") end })
  M.env.issecretvalue = function(v) return v == SECRET end
  M.env.C_Secrets = { ShouldUnitStatsBeSecret = function() return true end }
  M.opts.stats.spellHitRating = SECRET
  b = statRow(MC.stats("MAGE", "caster"), "hit").bars[1]
  check(b.value == 11 and b.extra == 5 and b.split == "Fire 11% · Arcane 16% of 17%", "hidden: the last read, its marks kept")
  M.env.C_Secrets, M.env.issecretvalue = nil, nil
  M.opts.stats.spellHitRating = 5
end

-- a tank: Defense from its skill and modifier, 440 the cap; Hit and Expertise against a raid boss
do
  local W = mk("Brakka Ironhide", "WARRIOR", { stats = { defense = 420, defenseMod = 20, hit = 3, meleeHitRating = 2,
    expertise = 3.5, sta = 300 }, talents = { 0, 5, 46 } })
  local WC = W.ns.char
  local st = WC.stats("WARRIOR", "tank")
  local d = statRow(st, "defense").bars[1]
  check(statRow(st, "defense").value == "440" and d.value == 440 and marks(d) == "440 Raid boss can't crit you cap"
    and d.caption == "Capped", "a tank at 440 Defense: capped: " .. marks(d) .. "; " .. tostring(d.caption))
  W.opts.stats.defenseMod = 0
  d = statRow(WC.stats("WARRIOR", "tank"), "defense").bars[1]
  check(d.caption == "20 to go", "at 420: 20 to go (a point of Defense is a point of rating): " .. tostring(d.caption))
  local h = statRow(st, "hit").bars[1]
  check(h.value == 5 and marks(h) == "5 Players cap, 8 Raid boss cap" and h.caption == "3% to go · 30 rating",
    "a tank's Hit: " .. marks(h) .. "; " .. tostring(h.caption))
  local e = statRow(st, "expertise").bars[1]
  check(marks(e) == "6.5 Raid boss dodges cap" and e.caption == "3% to go · 30 rating", "Expertise: " .. tostring(e.caption))
  -- a warrior with two weapons: their swings miss a raid boss till 27%
  st = WC.stats("WARRIOR", "melee")
  check(marks(statRow(st, "hit").bars[1]) == "5 Players cap, 8 Raid boss cap", "one weapon: to 8%")
  W.opts.dualWielding = true
  W.opts.stats.meleeHitRating = 7
  h = statRow(WC.stats("WARRIOR", "melee"), "hit").bars[1]
  check(marks(h) == "5 Players cap, 8 Raid boss cap, 27 Raid boss, two weapons' swings cap" and h.caption == "17% to go · 170 rating",
    "two weapons: on to 27%: " .. marks(h) .. "; " .. tostring(h.caption))
  check(WC.statLine("hit", "WARRIOR", "melee") == "8% for strikes, 27% for two weapons' swings", "and its line says so")
end

-- hybrids: a second bar for their spells; the healers' guides; every class's every role
do
  local P = mk("Sir Hallow", "PALADIN", { stats = { hit = 3, meleeHitRating = 2, spellHit = 3, spellHitRating = 2, heal = 520 },
    talents = { trees = { "Holy", "Protection", "Retribution" }, active = 1, groups = { { 0, 10, 41 } },
      ranks = { { [1310904] = 2 } } } })
  local PC = P.ns.char
  local bars = statRow(PC.stats("PALADIN", "melee"), "hit").bars
  check(#bars == 2 and bars[2].label == "Holy spells", "a paladin's Hit: a second bar for Holy spells")
  check(bars[2].value == 5 and bars[2].extra == 8 and bars[2].caption == "Holy spells 13% of 17%",
    "spell hit and Divine Precision's 8%: " .. tostring(bars[2].caption))
  check(marks(bars[2]) == "4 Players cap, 17 Raid boss cap", "its own caps")
  check(PC.statLine("hit", "PALADIN", "melee") == "8% for swings, 17% for Holy spells", "and the line")
  local heal = statRow(PC.stats("PALADIN", "healer"), "heal").bars[1]
  check(marks(heal) == "673 Pre-raid gear guide, 854 Raid gear guide" and heal.caption == "153 to go" and heal.aim.value == 673,
    "a healer aims at the next guide: " .. tostring(heal.caption))
  P.opts.stats.heal = 700
  check(statRow(PC.stats("PALADIN", "healer"), "heal").bars[1].caption == "154 to go", "then the raid gear's")
  local S = mk("Thrall Stormfist", "SHAMAN", { stats = { hit = 8, spellHit = 3 } })
  bars = statRow(S.ns.char.stats("SHAMAN", "melee"), "hit").bars
  check(bars[1].caption == "Capped" and bars[2].label == "Shocks" and bars[2].caption == "Shocks 3% of 17%",
    "a shaman's strikes capped, its shocks not: " .. tostring(bars[2].caption))
  local R = mk("Pell Swiftarrow", "HUNTER", { stats = { hit = 3, rangedHitRating = 2, meleeHitRating = 9 } })
  check(statRow(R.ns.char.stats("HUNTER", "hunter"), "hit").bars[1].value == 5, "a hunter's Hit: ranged")
  check(R.ns.char.statLine("hit", "HUNTER", "hunter") == "Shots land: 8% means none miss a raid boss", "a hunter's line")
  local Q = mk("Mirelle Dawnsong", "PRIEST", { stats = { spellHit = 2, sp = 300 }, talents = { trees = { "Discipline", "Holy", "Shadow" },
    active = 1, groups = { { 10, 0, 41 } }, ranks = { { [15260] = 5 } } } })
  local qs = Q.ns.char.stats("PRIEST", "caster")
  check(statRow(qs, "hit").bars[1].split == "Other spells 2% · Shadow 7% of 17%", "a shadow priest: " .. tostring(statRow(qs, "hit").bars[1].split))
  check(statRow(qs, "sp").bars[1].caption == "76 to go", "a priest's own guide, 376")
  -- every class's every role: a bar for each best stat with a target, its marks in order and sure, a short caption
  for class, roles in pairs(A.ns.charData.CLASS_ROLES) do
    for _, role in ipairs(roles) do
      for _, r in ipairs(C.stats(class, role).best) do
        local t = C.statTarget(class, role, r.key)
        local what = class .. " " .. role .. " " .. r.key
        check((t ~= nil and r.value ~= nil) == (r.bars ~= nil), what .. ": a bar where there's a target and a value")
        for _, bar in ipairs(r.bars or {}) do
          local last = -1
          for _, m in ipairs(bar.marks) do
            check(m.value > last and (m.kind == "cap" or m.kind == "guide") and not m.label:find("62", 1, true), what .. ": " .. marks(bar))
            last = m.value
          end
          check(#bar.marks > 0 and bar.max > last and #bar.caption > 0 and #bar.caption <= 30, what .. ": " .. tostring(bar.caption))
        end
      end
    end
  end
end

-- The bars drawn: under each best stat's line, in the game's status-bar art, filled in the stat's colour to its value;
-- a talent the sheet leaves out a lighter fill past it; each breakpoint a tick, named on hover, the caps in the stat's
-- colour and the guides quieter; the target beside the value; what's to go under the bar.
do
  local M = mk("Azujin Rimetusk", "MAGE", { measure = FakeGame.sizedMeasure, stats = { spellHit = 6, spellHitRating = 5,
    sp = 365, spellCrit = 9.11, int = 296, spi = 150, sta = 180 }, talents = DIRECTOR_TALENTS })
  local MC, D = M.ns.char, M.ns.charData
  local function visible(f) return f and f:IsVisible() and true or false end
  M.slash("char")
  MC.drawStats()
  local s, P = MC.statsView, MC.STATS
  local r = s.rows[1]
  check(plain(r.name:GetText()) == "Hit" and r.value:GetText() == "11%" and plain(r.target:GetText()) == "/ 17%",
    "Hit: 11% of 17%: " .. plain(r.target:GetText()))
  local bar = r.bars[1]
  check(visible(bar), "its bar shows")
  -- in the plain line's place, under the name, from the name's edge to the column's side; the line on its hover
  local _, nb = FakeGame.glyphs(M, r.name)
  local bl, bb, bw, bh = FakeGame.rect(M, bar)
  local sl = FakeGame.rect(M, s)
  check(bb + bh <= nb, "the bar under the stat's name")
  check(not visible(r.line) or plain(r.line:GetText()) == "", "its plain line not under it")
  bar._scripts.OnEnter(bar)
  check(plain(M.tooltip._text) == "Hit" and plain(M.tooltip._lines[1] or "") == "Spells land: 17% means none miss a raid boss",
    "the line on the bar's hover: " .. plain(M.tooltip._lines[1] or ""))
  bar._scripts.OnLeave(bar)
  check(math.abs(bl - (sl + P.nameX)) < 1 and math.abs(bl + bw - (sl + s.w - P.pad)) < 1 and bh <= 8,
    string.format("slim, across the row: %.0f to %.0f, %.0f high", bl - sl, bl + bw - sl, bh))
  -- the page's one bar (C.statusBar, the game's skill-bar art), filled to 11 of its 19 in Hit's own colour (no words on
  -- it to deepen it for); Arcane Focus's 5 a lighter fill past it, under it
  check(bar.fill._texture == MC.BAR.fill and bar.frame and bar.frame[1]._texture == MC.BAR.frame, "the page's one bar")
  local b = MC.stats("MAGE", "caster").best[1].bars[1]
  local fl, _, fw = FakeGame.rect(M, bar.fill)
  check(math.abs(fl - bl) < 0.5 and math.abs(fw - bw * 11 / b.max) < 1.5, string.format("filled to 11%%: %.1f of %.1f", fw, bw))
  local c = D.STAT_COLORS.hit
  local fc = c
  check(bar.fill._vertex[1] == fc[1] and bar.fill._vertex[2] == fc[2] and bar.fill._vertex[3] == fc[3], "in Hit's colour")
  local x = bar.extraFill
  local xl, _, xw = FakeGame.rect(M, x)
  check(visible(x) and math.abs(xl - fl) < 0.5 and math.abs(xw - bw * 16 / b.max) < 1.5,
    string.format("the lighter fill to 16%%: %.1f", xw))
  check(x._vertex[1] >= fc[1] and x._vertex[2] > fc[2] and x._vertex[3] > fc[3], "lighter")
  check(x._layer == bar.fill._layer and x._sublevel < bar.fill._sublevel, "under the sheet's fill")
  -- the ticks: Players 4% and a raid boss 17%, in Hit's colour, each where its value is
  local ticks = {}
  for _, t in ipairs(bar.ticks) do if visible(t) then ticks[#ticks + 1] = t end end
  check(#ticks == 2, "two ticks: " .. #ticks)
  for i, want in ipairs({ 4, 17 }) do
    local tl, _, tw = FakeGame.rect(M, ticks[i].line)
    check(math.abs(tl + tw / 2 - (bl + bw * want / b.max)) < 1.5, "the " .. want .. "% tick where " .. want .. "% is")
    check(ticks[i].line._vertex[1] == c[1] and ticks[i].line._vertex[4] == 1, "a cap in Hit's colour")
    local _, tb, _, th = FakeGame.rect(M, ticks[i].line)
    check(th > bh and tb < bb, "standing out of the bar")
  end
  -- named on hover
  ticks[2]._scripts.OnEnter(ticks[2])
  check(plain(M.tooltip._text) == "Raid boss 17%" and plain(M.tooltip._lines[1] or ""):find("cap", 1, true),
    "the raid boss's tick named: " .. plain(M.tooltip._text) .. " / " .. plain(M.tooltip._lines[1] or ""))
  ticks[2]._scripts.OnLeave(ticks[2])
  -- the schools apart and what's to go, under the bar
  check(plain(r.splits[1]:GetText()) == "Fire 11% · Arcane 16% of 17%", "the split: " .. plain(r.splits[1]:GetText()))
  check(plain(r.captions[1]:GetText()) == "6% to go · 60 rating", "what's to go: " .. plain(r.captions[1]:GetText()))
  local _, cb = FakeGame.glyphs(M, r.captions[1])
  local _, sb = FakeGame.glyphs(M, r.splits[1])
  check(sb + 0.5 < bb and cb < sb, "under the bar, in that order")
  -- Spell Power's guide: quieter than a cap, never in the stat's colour
  r = s.rows[2]
  check(plain(r.name:GetText()) == "Spell Power" and plain(r.target:GetText()) == "/ 377" and plain(r.captions[1]:GetText()) == "12 to go",
    "Spell Power: 365 of 377, 12 to go")
  local g
  for _, t in ipairs(r.bars[1].ticks) do if visible(t) then g = t end end
  check(g and g.line._vertex[4] < 1 and g.line._vertex[1] ~= D.STAT_COLORS.sp[1], "a guide's tick quieter")
  g._scripts.OnEnter(g)
  check(plain(M.tooltip._text) == "Pre-raid gear 377" and plain(M.tooltip._lines[1] or ""):find("guide", 1, true),
    "named a guide: " .. plain(M.tooltip._lines[1] or ""))
  g._scripts.OnLeave(g)
  -- the stats with nothing to reach: no bar, no target
  r = s.rows[3]
  check(plain(r.name:GetText()) == "Crit" and not visible(r.bars[1]) and plain(r.target:GetText()) == "", "Crit: no bar")
  -- in their boxes, nothing over the column's edge; the best stats still fit it
  local bad = overflows(M, s)
  check(#bad == 0, "the stats' text in its box: " .. table.concat(bad, "; "))
  check(s.list.length <= s.clip.view, "the Director's best stats fit the column: " .. s.list.length .. " of " .. s.clip.view)
  -- a paladin's second bar, for its Holy spells
  local Pa = mk("Sir Hallow", "PALADIN", { measure = FakeGame.sizedMeasure, stats = { hit = 3, meleeHitRating = 2, spellHit = 3,
    spellHitRating = 2 }, talents = { 0, 10, 41 } })
  Pa.slash("char")
  Pa.ns.char.setRole("melee")
  Pa.ns.char.drawStats()
  r = Pa.ns.char.statsView.rows[1]
  check(plain(r.name:GetText()) == "Hit" and visible(r.bars[1]) and visible(r.bars[2])
    and plain(r.captions[2]:GetText()) == "Holy spells 5% of 17%", "a paladin's Hit: two bars")
  local _, b2, _, h2 = FakeGame.rect(Pa, r.bars[2])
  local _, c1 = FakeGame.glyphs(Pa, r.captions[1])
  check(b2 + h2 <= c1, "the second under the first's caption")
  check(#overflows(Pa, Pa.ns.char.statsView) == 0, "in its box")
end

-- --------------------------------------------------------------- the hero --
do
  check(C.model and C.model._modelUnit == "player", "the hero page shows your own character in 3D")
  check(C.model._sheathed == false, "weapons drawn")
  check(plain(C.hero.name:GetText()) == "Azujin Rimetusk", "your name, big")
  check(plain(C.hero.line:GetText()):find("Level 60 Troll", 1, true) and plain(C.hero.line:GetText()):find("Mage", 1, true),
    "level, race and class: " .. plain(C.hero.line:GetText()))
  check(plain(C.hero.rank:GetText()) == "Officer of Fantasy Force", "and your guild rank")
  check(plain(C.hero.epithet:GetText()) == "", "no epithet without an RP voice")
  -- the race picks the painting, the spec the light and effects, the RP voice the mood
  check(C.box.art._texture:find("CharLandTroll", 1, true), "a troll's painting")
  check(C.look().spec == nil and C.look().fx == A.ns.charData.CLASS_LOOK.MAGE, "no talents: the class's look")
  A.opts.talents = { 31, 0, 20 }
  A.env.FantasyForceCharDB.rpVoice = { voice = "mystic" }
  A.fire("CHARACTER_POINTS_CHANGED", 0)
  run(1)
  C.drawHero()
  check(C.look().spec == "Arcane" and C.look().fx == A.ns.charData.SPEC_LOOK.MAGE.Arcane, "talents: the spec's look")
  check(plain(C.hero.epithet:GetText()) == "the Mystic", "the RP voice's epithet under the name")
  check(plain(C.hero.line:GetText()):find("Arcane Mage", 1, true), "the spec in the title line")
  check(C.box.runes:IsShown(), "arcane and mystic: the rune ring")
  A.opts.talents = { 20, 20, 0 }
  check(C.spec() == nil, "two trees level: no spec")
  A.opts.talents = { 31, 0, 20 }
  -- every spec of every class has a look, every race's painting is in the data, every voice a mood
  local D = A.ns.charData
  for class, specs in pairs(D.SPECS) do
    for _, sp in ipairs(specs) do
      local fx = D.SPEC_LOOK[class] and D.SPEC_LOOK[class][sp]
      check(fx and fx.tint and fx.parts and #fx.parts > 0, class .. " " .. sp .. " has its look")
    end
    check(D.CLASS_LOOK[class], class .. " has a look with no spec")
  end
  for _, race in ipairs({ "Troll", "Orc", "Tauren", "Scourge", "Skyborne", "neutral" }) do
    local first = D.RACE_ART[race] and D.RACE_ART[race][1]
    check(first and first.file and first.fog and first.name, race .. " has its painting, its first place the default")
  end
  for _, v in ipairs({ "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }) do
    check(D.MOODS[v] and D.EPITHETS[v], v .. " has its mood and epithet")
  end
  -- the particles move and come back
  A.slash("char")
  for _ = 1, 30 do FakeGame.update(A, 0.1) end
  local live = 0
  for _, p in ipairs(C.parts.list) do if p.on then live = live + 1 end end
  check(live > 0, "the spec's particles drift: " .. live)
  -- the animation: one icon (the playing animation's own picture) opens a radial of the animations this model plays,
  -- each with its picture and name, the current one marked; a pick plays at once, kept for this character. Idle, the
  -- calm one, until one is picked.
  local me = "Azujin Rimetusk"
  check(C.pose().key == "idle" and C.model._anim == 0, "never picked: Idle, the calm default: " .. tostring(C.pose().key))
  check(A.db().charPanel.hero[me].anim == nil, "and nothing kept for it")
  check(C.poseButton.icon._texture == C.pose().icon, "the icon shows the animation playing")
  local pk = C.picker
  check(pk and not visible(pk), "the picker starts closed")
  FakeGame.click(A, C.poseButton)
  check(visible(pk), "a click on the icon opens the picker")
  local first = pk.items[1]
  local a0 = first:GetAlpha()
  FakeGame.update(A, 0.05)
  check(a0 < 1 and first:GetAlpha() > a0, "it opens animated, the choices fanning out: " .. a0 .. " then " .. first:GetAlpha())
  check(first.label:GetAlpha() < 0.5, "each name comes in as its choice arrives, never mid-flight: " .. first.label:GetAlpha())
  for _ = 1, 20 do FakeGame.update(A, 0.03) end
  check(first.label:GetAlpha() == 1, "open, every name shown")
  local function item(key) for _, it in ipairs(pk.items) do if it.pose and it.pose.key == key then return it end end end
  local function shownKeys()
    local keys = {}
    for _, it in ipairs(pk.items) do if it:IsShown() then keys[#keys + 1] = it.pose.key end end
    return table.concat(keys, " ")
  end
  check(shownKeys() == "idle ready casting channelling roar salute flex cheer laugh dance kneel sit",
    "every animation the model plays, Idle first: " .. shownKeys())
  local bl, bb, bw, bh = FakeGame.rect(A, C.box)
  local placed = {}
  for _, it in ipairs(pk.items) do
    if it:IsShown() then
      local k = it.pose.key
      check(it:GetAlpha() == 1, k .. " in place, fully shown")
      check(it.icon._texture == it.pose.icon and plain(it.label:GetText()) == it.pose.name, k .. ": its picture and its name")
      local l, b, w, h = FakeGame.rect(A, it)
      check(l >= bl and l + w <= bl + bw and b >= bb and b + h <= bb + bh, k .. " inside the hero's frame")
      local ll, lb, lw, lh = FakeGame.rect(A, it.label)
      check(ll >= bl and ll + lw <= bl + bw and lb >= bb, k .. "'s name inside it too")
      for _, o in ipairs(placed) do
        check(ll + lw <= o[1] or o[1] + o[3] <= ll or lb + lh <= o[2] or o[2] + o[4] <= lb, k .. "'s name clear of " .. o[5] .. "'s")
      end
      placed[#placed + 1] = { ll, lb, lw, lh, k }
    end
  end
  -- a dozen round the hero: each name clear of every other choice's picture too (the side ones' names sit inside the
  -- ring, beside their pictures; the top and bottom ones' under them)
  for _, it in ipairs(pk.items) do
    if it:IsShown() then
      local ll, lb, lw, lh = FakeGame.rect(A, it.label)
      for _, o in ipairs(pk.items) do
        if o ~= it and o:IsShown() then
          local ol, ob, ow, oh = FakeGame.rect(A, o)
          check(ll + lw <= ol or ol + ow <= ll or lb + lh <= ob or ob + oh <= lb,
            it.pose.key .. "'s name clear of " .. o.pose.key .. "'s picture")
        end
      end
    end
  end
  check(item("idle").current:IsShown() and not item("cheer").current:IsShown(), "the current one marked")
  -- hovering one plays it on the hero at once, to see before picking; leaving goes back
  item("dance")._scripts.OnEnter(item("dance"))
  check(C.model._anim == 69, "hovering Dance: the hero dances")
  item("dance")._scripts.OnLeave(item("dance"))
  check(C.model._anim == 0, "the mouse gone: Idle again")
  -- picking the one already playing under the mouse goes on with it, never back to its first frame (a pop); the mouse
  -- leaving it as the picker folds away keeps it going too
  item("cheer")._scripts.OnEnter(item("cheer"))
  for _ = 1, 5 do FakeGame.update(A, 0.1) end
  FakeGame.click(A, item("cheer"))
  check(C.model._anim == 68 and C.poseClock >= 0.45, "the cheer hovered, then picked: it goes on (" .. tostring(C.poseClock) .. " s in)")
  item("cheer")._scripts.OnLeave(item("cheer"))
  check(C.model._anim == 68 and C.poseClock >= 0.45, "and the mouse leaving it as the picker folds: still going")
  check(C.pose().key == "cheer" and C.model._anim == 68, "a pick plays at once: a cheer")
  check(A.db().charPanel.hero[me].anim == "cheer", "kept for this character")
  check(C.poseButton.icon._texture == item("cheer").pose.icon, "the icon shows it")
  FakeGame.update(A, 0.05)
  check(visible(pk) and item("sit"):GetAlpha() > 0 and item("sit").label:GetAlpha() == 0,
    "folding away, the names go first, never piled on the icon: " .. item("sit").label:GetAlpha())
  for _ = 1, 20 do FakeGame.update(A, 0.03) end
  check(not visible(pk), "the picker closes")
  -- an emote now and then, the calm stance between
  for _ = 1, 30 do FakeGame.update(A, 0.1) end
  check(C.model._anim == 0, "after the cheer, standing calm")
  for _ = 1, 60 do FakeGame.update(A, 0.1) end
  check(C.model._anim == 68, "then the cheer again")
  -- open again: the cheer is marked; a click outside, or the icon again, closes it with nothing picked
  FakeGame.click(A, C.poseButton)
  for _ = 1, 20 do FakeGame.update(A, 0.03) end
  check(item("cheer").current:IsShown() and not item("idle").current:IsShown(), "the cheer marked now")
  FakeGame.click(A, pk.catcher)
  for _ = 1, 20 do FakeGame.update(A, 0.03) end
  check(not visible(pk) and C.pose().key == "cheer", "a click beside the choices closes it, nothing picked")
  FakeGame.click(A, C.poseButton)
  FakeGame.click(A, C.poseButton)
  for _ = 1, 20 do FakeGame.update(A, 0.03) end
  check(not visible(pk), "the icon again closes it")
  -- Escape closes the picker, the page stays open
  FakeGame.click(A, C.poseButton)
  FakeGame.pressEscape(A)
  for _ = 1, 20 do FakeGame.update(A, 0.03) end
  check(not visible(pk) and visible(A.env.FantasyForceCharPanel), "Escape closes the picker, the page stays")
  -- Ready takes the stance for what's in the hands
  FakeGame.click(A, C.poseButton)
  FakeGame.click(A, item("ready"))
  check(C.pose().key == "ready" and C.model._anim == 27, "Ready: a two-hander's stance")
  -- Idle, the default, keeps nothing
  FakeGame.click(A, C.poseButton)
  FakeGame.click(A, item("idle"))
  check(C.model._anim == 0 and A.db().charPanel.hero[me].anim == nil, "Idle again keeps nothing")
  -- only what this model plays: one without a dance has no Dance; one not loaded yet (it says none) shows them all
  local all = {}
  for _, p in ipairs(C.POSES) do if type(p.anim) == "number" then all[p.anim] = true end end
  for _, id in ipairs({ 25, 26, 27 }) do all[id] = true end
  all[69] = nil
  A.opts.modelAnims = all
  FakeGame.click(A, C.poseButton)
  check(not shownKeys():find("dance", 1, true) and shownKeys():find("cheer", 1, true), "no dance on this model: " .. shownKeys())
  FakeGame.click(A, C.poseButton)
  A.opts.modelAnims = {}
  FakeGame.click(A, C.poseButton)
  check(shownKeys():find("dance", 1, true), "a model that isn't loaded yet: all of them")
  FakeGame.click(A, C.poseButton)
  A.opts.modelAnims = nil
  for _ = 1, 20 do FakeGame.update(A, 0.03) end
  -- Casting is a mage's cast (the Director, 17 Dec: "casting doesn't seem to play the cast animation like we do when
  -- casting mage spells either, it's more of the cast for hearthstone? do we have both?"): the hands held to cast
  -- (the game's ReadySpellDirected, 51), the spell let go at the pick and now and then after (SpellCastDirected, 53).
  -- The hearthstone's arms-wide stance (ReadySpellOmni, 52) stays, as Channelling, after it.
  check(C.poseOf("casting").name == "Casting" and C.poseOf("channelling").name == "Channelling", "both, by name")
  check(C.poseOf("casting").icon ~= C.poseOf("channelling").icon, "each its own picture")
  FakeGame.click(A, C.poseButton)
  FakeGame.click(A, item("casting"))
  check(C.model._anim == 53, "Casting: the spell let go at once: " .. tostring(C.model._anim))
  for _ = 1, 12 do FakeGame.update(A, 0.1) end
  check(C.model._anim == 51, "then the hands held, ready to cast: " .. tostring(C.model._anim))
  for _ = 1, 60 do FakeGame.update(A, 0.1) end
  check(C.model._anim == 51, "held a while")
  for _ = 1, 10 do FakeGame.update(A, 0.1) end
  check(C.model._anim == 53, "then let go again")
  check(A.db().charPanel.hero[me].anim == "casting", "kept for this character")
  FakeGame.click(A, C.poseButton)
  FakeGame.click(A, item("channelling"))
  check(C.model._anim == 52, "Channelling: the arms-wide stance (52)")
  for _ = 1, 100 do FakeGame.update(A, 0.1) end
  check(C.model._anim == 52, "held, no beat")
  -- a model without the cast's let-go: the hands held, nothing else; one with neither: no Casting
  local held = {}
  for k in pairs(all) do held[k] = true end
  held[69], held[53] = true, nil
  A.opts.modelAnims = held
  C.setPose("casting")
  check(C.model._anim == 51, "no let-go on this model: the hands held: " .. tostring(C.model._anim))
  for _ = 1, 100 do FakeGame.update(A, 0.1) end
  check(C.model._anim == 51, "and only that")
  held[51] = nil
  A.opts.modelAnims = held
  FakeGame.click(A, C.poseButton)
  check(not shownKeys():find("casting", 1, true) and shownKeys():find("channelling", 1, true), "no Casting on a model without it: " .. shownKeys())
  FakeGame.click(A, C.poseButton)
  A.opts.modelAnims = nil
  C.setPose("idle")
  for _ = 1, 20 do FakeGame.update(A, 0.03) end
  -- another character on the account: Idle, its own; one that kept the old default (Ready, once written for everyone)
  -- is calm too; one that picked another keeps it
  local old = A.db().charPanel.hero
  old["Grosh Redfang"] = { pose = "ready" }
  old["Brakka Ironhide"] = { pose = "roar" }
  local G = mk("Grosh Redfang", "WARRIOR", { db = A.db(), race = { "Orc", "Orc" } })
  check(G.ns.char.pose().key == "idle", "the old default kept: Idle now")
  local K = mk("Brakka Ironhide", "WARRIOR", { db = A.db(), race = { "Orc", "Orc" } })
  check(K.ns.char.pose().key == "roar", "an old pick kept: " .. K.ns.char.pose().key)
  check(C.pose().key == "idle", "this one keeps its own")
  -- the painting in its own colour: nothing over it but a soft haze at the hero's feet, a fade (a vertex colour set on
  -- a fade flattens it, in the game, into a band with a hard top edge: the washed-out half with a line across)
  local hz = C.box.haze
  check(hz._gradient and not hz._vertex, "the haze is a fade, never a flat band")
  check(hz._gradient[5] <= 0.3 and hz._gradient[9] == 0, "soft at the feet, clear at its top: " .. hz._gradient[5])
  local _, _, _, hzh = FakeGame.rect(A, hz)
  check(hzh <= bh * 0.3, "only round the feet: " .. hzh .. " of " .. bh)
  for _, t in ipairs({ C.box.vTop, C.box.vBottom, C.box.vLeft, C.box.vRight }) do
    check(t._gradient and not t._vertex, "the vignette's fades kept as fades")
  end
  check(C.box.glow:GetAlpha() <= 0.15, "the light behind the hero soft, not a milky veil: " .. C.box.glow:GetAlpha())
  -- the feet on the ground: the shadow on the line the model's feet stand on (C.FEET of the model's height below its
  -- middle, the game's framing, measured on the Director's screenshot), at every zoom
  local model = C.model
  for _, z in ipairs({ C.HERO.minZoom, 1, C.HERO.maxZoom }) do
    C.heroState().zoom = z
    C.placeGround()
    local _, mb, _, mh = FakeGame.rect(A, model)
    local _, fb, _, fh = FakeGame.rect(A, C.box.floor)
    local feet = mb + mh / 2 - C.FEET * mh / z
    check(math.abs(fb + fh / 2 - feet) < 1, "the shadow at the feet, zoom " .. z .. ": " .. (fb + fh / 2) .. " for " .. feet)
    check(fb >= bb, "inside the frame")
  end
  C.heroState().zoom = 1
  model._scripts.OnMouseWheel(model, -1)
  local _, mb, _, mh = FakeGame.rect(A, model)
  local _, fb, _, fh = FakeGame.rect(A, C.box.floor)
  check(math.abs(fb + fh / 2 - (mb + mh / 2 - C.FEET * mh / C.heroState().zoom)) < 1, "the wheel moves the shadow with the feet")
  C.heroState().zoom = 1
  C.drawHero()
  -- a cheer for Hero View below
  C.setPose("cheer")
  -- the backdrop: a race with two places (a troll: Sen'jin Village, then Stranglethorn's troll ruins) has a switch; a
  -- click shows the next place at once, kept for this character
  local pb = C.backdropButton
  check(visible(pb), "a troll has the backdrop switch")
  check(C.box.art._texture:find("CharLandTroll$"), "Sen'jin first: " .. C.box.art._texture)
  pb._scripts.OnEnter(pb)
  check(plain(A.tooltip._text) == "Backdrop: Sen'jin Village", "its tooltip names the place shown: " .. plain(A.tooltip._text))
  check(plain(A.tooltip._lines[1]):find("Stranglethorn", 1, true), "and the one a click goes to: " .. plain(A.tooltip._lines[1]))
  pb._scripts.OnLeave(pb)
  local model = C.model
  FakeGame.click(A, pb)
  check(C.box.art._texture:find("CharLandTrollStranglethorn", 1, true), "a click: Stranglethorn's ruins, at once: " .. C.box.art._texture)
  check(C.model == model, "nothing made again")
  check(A.db().charPanel.hero["Azujin Rimetusk"].backdrop == "stranglethorn", "kept for this character")
  check(C.look().art.name:find("Stranglethorn", 1, true), "the hero's look takes the place's painting and fog")
  FakeGame.click(A, pb)
  check(C.box.art._texture:find("CharLandTroll$"), "round to Sen'jin")
  check(A.db().charPanel.hero["Azujin Rimetusk"].backdrop == nil, "Sen'jin, the default, keeps nothing")
  -- a race with one place has no switch
  local O = mk("Grosh Redfang", "WARRIOR", { race = { "Orc", "Orc" } })
  O.slash("char")
  check(not visible(O.ns.char.backdropButton), "an orc, one place: no switch")
  check(O.ns.char.box.art._texture:find("CharLandOrc", 1, true), "an orc's painting")
  O.slash("char")
  -- drag to turn, and it turns back to face you
  A.opts.cursor = function() return 100, 300 end
  C.model._scripts.OnMouseDown(C.model, "LeftButton")
  A.opts.cursor = function() return 160, 300 end
  FakeGame.update(A, 0.05)
  check(math.abs(C.model._facing - C.HERO.facing) > 0.3, "dragging turns the character")
  C.model._scripts.OnMouseUp(C.model, "LeftButton")
  run(2)
  for _ = 1, 60 do FakeGame.update(A, 0.1) end
  check(math.abs(C.model._facing - C.HERO.facing) < 0.01, "and it turns back to its hero angle")
  A.opts.cursor = nil
end

-- -------------------------------------------------------- the hero's card, top to bottom --
-- The Director, 17 Dec (game build 11): "let's put the 'troll mage and health stats at the bottom and have the 3d view
-- in the middle of the title and the level". The card, top to bottom, in both views: the name's plate, the 3D view,
-- then level, race and class, the guild rank and the three figures at its foot, clear of the card's gold.
do
  local H = mk("Kettle Stacker", "MAGE", { measure = FakeGame.sizedMeasure })
  local HC = H.ns.char
  for _, view in ipairs({ "around", "list" }) do
    HC.setView(view)
    if not visible(H.env.FantasyForceCharPanel) then H.slash("char") end
    run(1)
    local hero = HC.hero
    local _, hb, _, hh = FakeGame.rect(H, hero)
    local top = hb + hh
    local _, nb, _, nh = FakeGame.rect(H, hero.banner)
    local bl, bb, bw, bh = FakeGame.rect(H, HC.box)
    local _, lb, _, lh = FakeGame.rect(H, hero.line)
    local _, rb, _, rh = FakeGame.rect(H, hero.rank)
    check(nb + nh == top, view .. ": the name's plate at the top")
    check(bb + bh <= nb and bb + bh >= nb - 6, view .. ": the 3D view right under it: " .. (nb - bb - bh))
    check(lb + lh <= bb - 4, view .. ": level, race and class under the 3D view: " .. (bb - lb - lh))
    check(rb + rh <= lb, view .. ": the guild rank under that")
    local left, shown = nil, 0
    for i, fig in ipairs(hero.figs) do
      if visible(fig) then
        shown = shown + 1
        local fl, fb, fw, fh = FakeGame.rect(H, fig)
        check(fb + fh <= rb, view .. ": figure " .. i .. " under the rank")
        check(fb - hb >= HC.INNER, view .. ": figure " .. i .. " clear of the card's gold foot: " .. (fb - hb))
        check(not left or fl >= left, view .. ": the figures side by side")
        left = fl + fw
      end
    end
    -- (nothing worn here has durability: no fourth figure; the durability test has it)
    check(shown == 3, view .. ": health, mana and item level: " .. shown)
    check(plain(hero.line:GetText()):find("Level 60 Troll", 1, true), view .. ": (the line's text as before)")
    check(bh >= hh * 0.62, view .. ": the 3D view still most of the card: " .. bh .. " of " .. hh)
  end
  -- round the hero the card ends where it did: the weapons' band a gutter under it
  HC.setView("around")
  local _, hb = FakeGame.rect(H, HC.hero)
  local _, mb, _, mh = FakeGame.rect(H, HC.aroundView.slots.mainhand)
  check(hb - (mb + mh) >= HC.GUTTER, "the weapons a gutter under the card: " .. (hb - mb - mh))
  H.slash("char")
end

-- -------------------------------------------------------------- the item font --
-- The Director, 17 Dec (game build 11): "I want a more readable font for our item fonts it's a bit hard on the eyes,
-- too thin." The gear's names and enchant lines (round the hero and in the list) were the page's body font, Nunito
-- SemiBold, at 12 and 11. Now a heavier one a size up, with a full shadow, of three: Nunito Bold, Nunito ExtraBold or
-- the game's own (Friz Quadrata, as its bags and tooltips). A switch in the header goes round them in place: the page
-- redrawn, nothing made again, no reload. Kept for the account.
do
  local F = mk("Kettle Fontwise", "MAGE")
  local FC = F.ns.char
  F.slash("char")
  run(1)
  local function font(fs)
    local file, size = F.measureFont(fs):match("^@(.-)|([%d%.]+)$")
    return file, tonumber(size)
  end
  local function fontObj(fs) return F.env[fs._font] end
  local keys = {}
  for i, c in ipairs(FC.ITEM_FONTS) do keys[i] = c.key end
  check(table.concat(keys, ",") == "bold,heavy,game", "three: " .. table.concat(keys, ","))
  check(FC.itemFont().key == FC.ITEM_FONT_DEFAULT, "the default until one's picked")
  local head, frame = FC.aroundView.slots.head, FC.frame
  local listRow
  for _, r in ipairs(FC.gearView.rows or {}) do if r.data and r.data.key == "head" then listRow = r end end
  check(listRow, "the list's head row")
  local b = FC.itemFontButton
  check(visible(b), "a switch in the header")
  local _, _, bw = FakeGame.rect(F, b)
  check(bw <= 22, "an icon, no word: " .. bw)
  for i, c in ipairs(FC.ITEM_FONTS) do
    if FC.itemFont().key ~= c.key then FakeGame.click(F, b) end
    if FC.itemFont().key ~= c.key then FakeGame.click(F, b) end
    check(FC.itemFont().key == c.key, "round to " .. c.key)
    check(F.db().charPanel.itemFont == (c.key ~= FC.ITEM_FONT_DEFAULT and c.key or nil), "kept for the account: " .. c.key)
    local file, size = font(head.name)
    check(file == c.file and size == 13, c.name .. " on a plate's name, a size up: " .. tostring(file) .. " " .. tostring(size))
    file, size = font(head.sub)
    check(file == c.file and size == 12, "and its enchant line: " .. tostring(size))
    file, size = font(listRow.name)
    check(file == c.file and size == 14, "the list's names too: " .. tostring(size))
    local fo = fontObj(head.name)
    check(fo._shadow and fo._shadow[4] == 1, "a full shadow under it")
    check(FC.frame == frame and FC.aroundView.slots.head == head, "switched in place: nothing made again")
    b._scripts.OnEnter(b)
    check(plain(F.tooltip._text):find(c.name, 1, true), "its tip names the one on: " .. plain(F.tooltip._text))
    b._scripts.OnLeave(b)
    -- a long name the plates' one size in every font, never fitted smaller
    local neck = FC.aroundView.slots.neck
    local _, ns = font(neck.name)
    check(ns == 13, "Choker of Enlightenment the plates' size: " .. ns)
  end
  check(FC.ITEM_FONTS[3].file == (F.env.STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"), "the game's own: its standard font")
  F.db().charPanel.itemFont = nil
  F.slash("char")
end

-- ------------------------------------------------------- the model holds still --
-- The Director, 17 Dec (game build 11): "I was seeing our 3d view in the character panel flashing weird"; "can we just
-- swap out the bg instead of replaying the character animation when swapping backdrops?"; "let's remove the hover over
-- when hoving in the 3d view also". Every page refresh (a stat, an aura, item data arriving, a fight's edge; 0.2 s
-- apart at most) set the model again: SetUnit, which the game answers by loading it afresh (a blank frame, then the
-- model), its camera and facing put back and its animation started over; the backdrop's switch the same. Now the model
-- is set once per real change (the page opening, a piece of gear, the outfit, the game saying the model changed), and
-- nothing else touches it: no frame, refresh, bag, backdrop or mouse over it. The 3D view has no hover at all.
local function modelCalls(c, from, names)
  local out = {}
  for i = from + 1, #c.modelCalls do
    local n = c.modelCalls[i][1]
    if not names or names[n] then out[#out + 1] = n end
  end
  return out
end
local LOADS = { SetUnit = true, RefreshUnit = true, ClearModel = true }
do
  local H = mk("Kettle Brewgut", "MAGE")
  local HC = H.ns.char
  local function settle() run(0.3) for _ = 1, 6 do FakeGame.update(H, 0.05) end end
  H.slash("char")
  settle()
  local m = HC.model
  check(#modelCalls(H, 0, LOADS) == 1, "opened: the model set once: " .. table.concat(modelCalls(H, 0), ","))
  check(m._anim == 0, "Idle, from the start")
  -- frames passing, standing still: not one model call
  local n = #H.modelCalls
  for _ = 1, 180 do FakeGame.update(H, 1 / 60) end
  check(#modelCalls(H, n) == 0, "three seconds of frames: the model untouched: " .. table.concat(modelCalls(H, n), ","))
  -- what refreshes the page, but never changes how you look: the model left as it is
  for _, ev in ipairs({ { "UNIT_AURA", "player" }, { "UNIT_STATS", "player" }, { "GET_ITEM_INFO_RECEIVED", 16686 },
    { "BAG_UPDATE", 0 }, { "BAG_UPDATE_DELAYED" }, { "UNIT_INVENTORY_CHANGED", "player" }, { "PLAYER_REGEN_DISABLED" },
    { "PLAYER_REGEN_ENABLED" }, { "CHARACTER_POINTS_CHANGED" }, { "PLAYER_GUILD_UPDATE" }, { "UNIT_PET", "player" },
    { "EQUIPMENT_SETS_CHANGED" }, { "UNIT_MODEL_CHANGED", "target" }, { "CURSOR_CHANGED" } }) do
    n = #H.modelCalls
    H.fire(ev[1], ev[2])
    settle()
    check(#modelCalls(H, n) == 0, ev[1] .. " (" .. tostring(ev[2]) .. "): no model call: " .. table.concat(modelCalls(H, n), ","))
  end
  -- many at once (an aura storm in a fight): still none
  n = #H.modelCalls
  for _ = 1, 40 do H.fire("UNIT_AURA", "player") FakeGame.update(H, 1 / 60) run(1 / 60) end
  settle()
  check(#modelCalls(H, n) == 0, "forty auras: none")
  -- the mouse over the 3D view: nothing at all (no tip, no highlight), and nothing set
  check(m._scripts.OnEnter == nil and m._scripts.OnLeave == nil, "no hover on the 3D view")
  check(m._scripts.OnMouseDown and m._scripts.OnMouseWheel and m._scripts.OnReceiveDrag, "its drag, wheel and drop kept")
  -- the backdrop's switch: the painting and the fog only, the old place fading out under the new
  n = #H.modelCalls
  local animWas, facingWas = m._anim, m._facing
  FakeGame.click(H, HC.backdropButton)
  check(HC.box.art._texture:find("Stranglethorn", 1, true), "the new place at once")
  check(visible(HC.box.artWas) and HC.box.artWas._texture:find("CharLandTroll$") and HC.box.artWas:GetAlpha() > 0.9,
    "the old one over it, to fade")
  FakeGame.update(H, 0.1)
  local mid = HC.box.artWas:GetAlpha()
  check(mid > 0.05 and mid < 0.95, "fading: " .. mid)
  for _ = 1, 30 do FakeGame.update(H, 1 / 60) end
  check(not visible(HC.box.artWas), "faded away")
  check(#modelCalls(H, n) == 0, "a backdrop switch: no model call at all: " .. table.concat(modelCalls(H, n), ","))
  check(m._anim == animWas and m._facing == facingWas, "its animation and turn go on")
  local fog = HC.look().art.fog
  check(m._fog and m._fog[1] == fog[1] and m._fog[2] == fog[2], "the model takes the new place's air")
  FakeGame.click(H, HC.backdropButton)
  for _ = 1, 40 do FakeGame.update(H, 1 / 60) end
  -- a real change: set again, once each
  for _, ev in ipairs({ { "PLAYER_EQUIPMENT_CHANGED", 1 }, { "UNIT_MODEL_CHANGED", "player" },
    { "TRANSMOG_DISPLAYED_OUTFIT_CHANGED" } }) do
    n = #H.modelCalls
    H.fire(ev[1], ev[2])
    H.fire("UNIT_INVENTORY_CHANGED", "player")
    settle()
    check(#modelCalls(H, n, LOADS) == 1, ev[1] .. ": set again, once: " .. table.concat(modelCalls(H, n), ","))
    check(m._anim == 0, "its animation back on")
  end
  -- a gear swap's burst (several slots, several events): once
  n = #H.modelCalls
  for slot = 1, 5 do H.fire("PLAYER_EQUIPMENT_CHANGED", slot) H.fire("UNIT_INVENTORY_CHANGED", "player") end
  settle()
  check(#modelCalls(H, n, LOADS) == 1, "five pieces in one swap: once")
  -- closed: nothing; opened again: once
  H.slash("char")
  n = #H.modelCalls
  H.fire("PLAYER_EQUIPMENT_CHANGED", 1)
  settle()
  check(#modelCalls(H, n) == 0, "closed: nothing")
  H.slash("char")
  settle()
  check(#modelCalls(H, n, LOADS) == 1, "opened again: once")
  H.slash("char")
end

-- ----------------------------------------------------- the darker backdrop --
-- The Director, 17 Dec (build 12, the troll over Sen'jin's bright, busy village): "let's have a soft vignette behind our
-- character to make it a little more in focus"; of a veil of air behind the figure, "i want to darken the bg not
-- brighten it only behind the player"; and, picking 78% of one darker toward its edges, "i don't like how this is
-- lowering the contrast of the bg. i just want a multiply slightly darker bg"; and of that, "something more like this
-- with radial falloff", circling the figure. So one multiply: black over the painting (and the one fading out), under
-- the model, never on it, its alpha our falloff (CharFalloff, char-art.test.mjs: none inside the oval round the figure,
-- easing smoothly to full at every edge and corner): each pixel of the painting scaled by its own factor, x1 round the
-- figure, never brighter, no tint, no blend but the plain one, so it keeps its own contrast. The edges x0.8 by default
-- (the Director's pick on the knob: "Backdrop edges darker 20%"); x0.9, x0.7 and x0.6 on a switch that changes it in
-- place, kept for the account. The same over every backdrop, a swap
-- touching nothing of the model; the 3D view's size in both views. (live_prep4.py checks it on the painting as drawn.)
do
  local V = mk("Kettle Vignette", "MAGE")
  local VC = V.ns.char
  V.slash("char")
  run(0.3)
  local box = VC.box
  local v = box.darken
  check(v and v._kind == "Texture" and tostring(v._texture):find("FantasyForce\\Media\\CharFalloff$"),
    "our falloff on the hero's box: " .. tostring(v and v._texture))
  check(v._vertex and v._vertex[1] == 0 and v._vertex[2] == 0 and v._vertex[3] == 0 and v._vertex[4] == 1
    and not v._gradient and (v._blend == nil or v._blend == "BLEND"), "black, no tint or gradient, the plain blend")
  check(not v._texCoord or table.concat(v._texCoord, " ") == "0 1 0 1", "the whole falloff over the box")
  -- over the whole backdrop drawn on the box (the painting and the one fading out, its grade and haze, the spec's light
  -- and rays, the runes, the floor's shadow, the edges' fades), so all of it is scaled alike; under the model, the
  -- rim and the buttons, which are frames over the box
  local ORDER = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4 }
  check(v:GetParent() == box and ORDER[v._layer], "the box's own texture")
  local under = 0
  for _, t in ipairs(box._regions) do
    if t ~= v and t._layer ~= "HIGHLIGHT" then
      under = under + 1
      check(ORDER[t._layer] < ORDER[v._layer] or (t._layer == v._layer and t._sublevel < v._sublevel),
        "over the backdrop's " .. tostring(t._texture) .. " (" .. tostring(t._layer) .. " " .. tostring(t._sublevel) .. ")")
    end
  end
  check(under >= 10, "(the backdrop's layers: " .. under .. ")")
  check(VC.model:GetParent() == box and v:GetParent() ~= VC.model, "never on the model")
  local function same(a, b)
    local al, ab, aw, ah = FakeGame.rect(V, a)
    local bl, bb, bw, bh = FakeGame.rect(V, b)
    return al and math.abs(al - bl) < 0.5 and math.abs(ab - bb) < 0.5 and math.abs(aw - bw) < 0.5 and math.abs(ah - bh) < 0.5
  end
  -- the 3D view's size in both views
  VC.setView("around")
  check(same(v, box), "round the hero: the box's size")
  VC.setView("list")
  check(same(v, box), "the list: the box's size")
  -- x0.8 by default (black at 0.2), nothing kept; x0.9, x0.7, x0.6 in place (nothing made again), kept for the account
  local function near(a, b) return math.abs(a - b) < 1e-9 end
  check(VC.darken() == 0.8 and near(v:GetAlpha(), 0.2), "x0.8 by default: black at " .. v:GetAlpha())
  check((V.db().charPanel or {}).darken == nil, "the default keeps nothing")
  check(table.concat(VC.DARKEN, " ") == "0.9 0.8 0.7 0.6", "the steps: " .. table.concat(VC.DARKEN, " "))
  for _, f in ipairs({ 0.9, 0.7, 0.6, 0.8 }) do
    VC.setDarken(f)
    check(box.darken == v and VC.darken() == f and near(v:GetAlpha(), 1 - f), "x" .. f .. " in place: " .. v:GetAlpha())
    check(V.db().charPanel.darken == (f ~= 0.8 and f or nil), "kept for the account: " .. f)
  end
  VC.setDarken(0.75)
  check(VC.darken() == 0.8, "no step but its own")
  -- the same over the next backdrop, untinted, the model untouched
  local n, alpha = #V.modelCalls, v:GetAlpha()
  FakeGame.click(V, VC.backdropButton)
  for _ = 1, 30 do FakeGame.update(V, 1 / 60) end
  check(VC.look().art.key == "stranglethorn", "(the next place)")
  check(box.darken == v and v:GetAlpha() == alpha and v._vertex[1] == 0 and v._vertex[2] == 0 and v._vertex[3] == 0,
    "the same plain black over it")
  check(#modelCalls(V, n) == 0, "a backdrop switch: still no model call: " .. table.concat(modelCalls(V, n), ","))
  FakeGame.click(V, VC.backdropButton)
  V.slash("char")
end

-- --------------------------------------------------------------- Hero View --
-- The interface is dimmed away (UIParent:SetAlpha(0)), never hidden: UIParent hidden or shown from the addon's call
-- runs every game frame's OnHide or OnShow tainted, and the game's own buttons then say an addon stopped them.
-- The camera (the Director, 17 Dec, build 12: "something seems to have broken my character forward direction whne i
-- hold right mouse / walk forward to reset camera behind me", "its like sligthly off to the side"; "reload fixed it"):
-- Hero View kept the camera in the game's saved view 5 (SaveView, SetView), so the game brought it back, as you
-- walked, to that view's turn, a little off behind if it was when Hero View started; and wrote over the player's own
-- view 5. Now it touches no saved view: it turns back exactly what it turned (eased over a moment, or at once while you
-- move) and zooms back to where you were; after it nothing runs or stays set.
do
  local cam = A.camera
  local UI = A.env.UIParent
  -- the camera a little off straight behind (as a player's often is), and the player's own view 5
  cam.yaw = 7
  cam.views[5] = { zoom = 20, yaw = 30 }
  local YAW0, ZOOM0 = 7, 15
  local function ang(a, b) local d = math.abs((a - b) % 360) return math.min(d, 360 - d) end
  -- as it was: its turn and zoom, behind you still straight behind you, the view in use and the player's view 5 as
  -- they were, no saved view read or written, nothing turning
  local function home(c)
    c = c or cam
    return ang(c.yaw, YAW0) < 1e-6 and c.zoom == ZOOM0 and not c.spin and c.rest == 0 and c.view == 0
      and c.calls.SaveView == 0 and c.calls.SetView == 0 and c.views[5].yaw == 30 and c.views[5].zoom == 20
  end
  local function says(c)
    c = c or cam
    return string.format("yaw %.4f, zoom %s, rest %s, view %s, SaveView %d, SetView %d", c.yaw, tostring(c.zoom),
      tostring(c.rest), tostring(c.view), c.calls.SaveView, c.calls.SetView)
  end
  -- after it, nothing left: off, nothing turned, and no frame of its still turning the camera
  local function still(what)
    check(C.hv.on == false and C.hv.turned == 0, what .. ": off, nothing turned: " .. tostring(C.hv.turned))
    local n = #cam.flips
    for _ = 1, 30 do FakeGame.update(A, 1 / 60) end
    check(#cam.flips == n and not cam.spin, what .. ": nothing turns after: " .. (#cam.flips - n))
  end
  local function settle() for _ = 1, 30 do FakeGame.update(A, 1 / 60) end end
  local function start()
    FakeGame.click(A, C.viewButton)
  end
  local function dimmed() return UI:IsShown() and UI:GetAlpha() == 0 end
  local function back(alpha) return UI:IsShown() and UI:GetAlpha() == (alpha or 1) end
  local function ui() return "shown " .. tostring(UI:IsShown()) .. ", alpha " .. tostring(UI:GetAlpha()) end
  check(visible(C.viewButton), "the hero page has Hero View")
  -- its tooltip names no saved view (it uses none)
  C.viewButton._scripts.OnEnter(C.viewButton)
  local said = plain(table.concat(A.tooltip._lines, "\n"))
  check(said:find("Click: see your character", 1, true) or said:find("See your character", 1, true), "(its tooltip)")
  check(not said:find("view 5", 1, true) and not said:find("replac", 1, true), "the eye's tooltip names no saved view: " .. said)
  C.viewButton._scripts.OnLeave(C.viewButton)
  start()
  local catcher = A.env.FantasyForceHeroView
  check(catcher and catcher:IsVisible(), "Hero View: our full-screen catcher shows")
  check(dimmed(), "the interface dims away, still shown: " .. ui())
  check(#FakeGame.tainted(A) == 0, "nothing of the game's hidden or shown: " .. table.concat(FakeGame.tainted(A), "; "))
  check(cam.zoom == C.VIEW_DIST, "the camera comes in to frame you whole")
  -- the turn to face you: eased in and out, under a second, at 60 frames a second; it runs on into a slow, even orbit
  -- at the speed it ends on (no stop, no jump, no crawl); the game's own slow spin (MoveViewRightStart) isn't used
  local f0 = #cam.flips
  for _ = 1, 150 do FakeGame.update(A, 1 / 60) end
  local d, sum, top, faced = {}, 0, 0, nil
  for i = f0 + 1, #cam.flips do
    d[#d + 1] = cam.flips[i]
    sum = sum + cam.flips[i]
    if cam.flips[i] > top then top = cam.flips[i] end
    if not faced and sum >= 180 - 1e-6 then faced = #d end
  end
  check(faced and faced <= 60, "facing you within a second: frame " .. tostring(faced))
  check(d[1] < 1 and d[1] < top / 8, "eased in, never a jump: " .. d[1] .. " first, " .. top .. " at most")
  check(top < 7, "no frame turns far at 60 fps: " .. top)
  for i = 1, #d do check(d[i] > 0, "never stops between the turn and the orbit: frame " .. i) end
  local orbit = d[#d]
  check(orbit * 60 >= 8 and orbit * 60 <= 30, "then a slow, even orbit: " .. orbit * 60 .. " degrees a second")
  for i = faced + 3, #d do check(math.abs(d[i] - orbit) < 1e-6, "even, frame " .. i .. ": " .. d[i]) end
  for i = 2, #d do check(math.abs(d[i] - d[i - 1]) < 0.5, "no judder: frames " .. (i - 1) .. " to " .. i) end
  check(not cam.spin, "no MoveView crawl")
  check(A.emotes[#A.emotes] == "CHEER", "the picked animation's emote: a cheer")
  check(not visible(A.env.FantasyForceCharPanel), "the panel steps aside")
  -- Escape ends it, and puts everything back as it was: the camera turned back the way it came, eased over a moment
  -- (you're standing still), never a cut
  FakeGame.pressEscape(A)
  check(back() and not catcher:IsShown(), "Escape brings the interface back: " .. ui())
  local fb = #cam.flips
  settle()
  check(home(), "and the camera as it was: " .. says())
  check(#cam.flips - fb >= 8, "turned back over a moment, not at once: " .. (#cam.flips - fb) .. " turns")
  for i = fb + 2, #cam.flips do check(math.abs(cam.flips[i]) < 40, "eased, never a jump: " .. cam.flips[i]) end
  still("after Escape")
  check(visible(A.env.FantasyForceCharPanel), "and the panel")
  check(A.keyCommand("ESCAPE") ~= "CLICK FantasyForceHeroView:LeftButton", "Escape is the game's again")
  -- while it's dimmed, the catcher takes every click and mouseover on the screen, so nothing unseen is clicked: the
  -- game's windows on top too (its item-link window, open from a link: TOOLTIP strata, takes the mouse)
  local linkWin = A.mock("GameTooltip", "ItemRefTooltip", UI)
  linkWin._strata, linkWin._mouse = "TOOLTIP", true
  linkWin:SetSize(320, 160)
  linkWin:SetPoint("CENTER", UI, "CENTER", 0, 0)
  local cx, cy = A.screenW / 2, A.screenH / 2
  check(FakeGame.mouseAt(A, cx, cy) == linkWin, "(the item-link window takes the mouse first)")
  start()
  local function name(f) return f and tostring(f._name or f._kind) or "the world" end
  for x = 5, A.screenW - 5, 120 do
    for y = 5, A.screenH - 5, 120 do
      local at = FakeGame.mouseAt(A, x, y)
      check(at == catcher, "the catcher takes the mouse at " .. x .. ", " .. y .. ", not " .. name(at))
    end
  end
  FakeGame.pressEscape(A)
  check(FakeGame.mouseAt(A, cx, cy) == linkWin, "after, the item-link window has it again")
  linkWin:Hide()
  -- the interface's own alpha, whatever it was, comes back
  UI:SetAlpha(0.8)
  start()
  check(dimmed(), "dimmed from 0.8 too: " .. ui())
  FakeGame.pressEscape(A)
  check(back(0.8), "and back to 0.8: " .. ui())
  UI:SetAlpha(1)
  -- a click ends it: mid-orbit (well past the half turn), the camera comes back where it started
  settle()
  start()
  for _ = 1, 150 do FakeGame.update(A, 1 / 60) end
  check(C.hv.turned > 200, "(into the orbit: " .. C.hv.turned .. ")")
  FakeGame.click(A, catcher)
  check(back(), "a click ends it: " .. ui())
  settle()
  check(home(), "a click mid-orbit: the camera back where it started: " .. says())
  still("after a click")
  -- moving ends it: W pressed mid-turn puts the camera back at once (the game's own follow then has it)
  start()
  for _ = 1, 20 do FakeGame.update(A, 1 / 60) end
  check(ang(cam.yaw, YAW0) > 20, "(mid-turn: " .. cam.yaw .. ")")
  A.speed = 7
  local fm = #cam.flips
  FakeGame.update(A, 1 / 60)
  check(back() and not cam.spin, "moving ends it: " .. ui())
  check(home() and #cam.flips - fm == 1, "W mid-turn: back where it started, at once: " .. says() .. ", "
    .. (#cam.flips - fm) .. " turns")
  still("after moving")
  A.speed = 0
  start()
  for _ = 1, 30 do FakeGame.update(A, 1 / 60) end
  A.fire("PLAYER_STARTED_MOVING")
  check(back() and home(), "so does the game saying you moved, at once: " .. ui() .. "; " .. says())
  still("after the game said you moved")
  -- a fight ends it (the game says so before its lockdown), and it won't start in one
  start()
  A.fire("PLAYER_REGEN_DISABLED")
  A.combat = true
  settle()
  check(back() and home(), "a fight starting ends it: " .. ui() .. "; " .. says())
  start()
  check(back() and not catcher:IsShown(), "and it won't start in a fight: " .. ui())
  A.combat = false
  A.fire("PLAYER_REGEN_ENABLED")
  -- it ends by itself after a while
  start()
  for _ = 1, 45 do FakeGame.update(A, 1) end
  check(back(), "it ends by itself: " .. ui())
  -- closing the character page ends it too, and the page stays closed: its key, or /ff char
  start()
  A.env.FantasyForce_ToggleCharPanel()
  check(back() and not catcher:IsShown(), "the page's key ends it: " .. ui())
  check(not visible(A.env.FantasyForceCharPanel), "and closes the page")
  settle()
  check(home(), "the camera as it was: " .. says())
  A.slash("char")
  check(visible(C.viewButton), "(the page open again)")
  start()
  A.slash("char")
  check(back() and not catcher:IsShown() and not visible(A.env.FantasyForceCharPanel), "/ff char too: " .. ui())
  -- and the game's character window closing, when the page opened with it
  local auto = C.settings().withCharacter
  C.setWithCharacter(true)
  A.env.CharacterFrame:Show()
  FakeGame.update(A, 0.3)
  check(visible(C.viewButton) and C.openedBy == "character", "(the page opened with the game's character window)")
  start()
  A.env.CharacterFrame:Hide()
  FakeGame.update(A, 0.3)
  check(back() and not catcher:IsShown(), "the character window closing ends it: " .. ui())
  check(not visible(A.env.FantasyForceCharPanel), "and the page closes with it")
  C.setWithCharacter(auto)
  A.slash("char")
  check(visible(C.viewButton), "(the page open again)")
  -- a /reload mid-view (well into the orbit): the game builds its interface again (shown, alpha 1) and keeps its
  -- camera where Hero View left it; back in, the camera is put back as it was. (The new client gets the camera as the
  -- old one left it, a copy: the old one, gone in the game, ends its own below.)
  settle()
  start()
  for _ = 1, 100 do FakeGame.update(A, 1 / 60) end
  local function copy(t) local o = {} for k, v in pairs(t) do o[k] = type(v) == "table" and copy(v) or v end return o end
  local camR = copy(cam)
  local R = mk("Azujin Rimetusk", "MAGE", { db = A.db(), charDB = copy(A.env.FantasyForceCharDB), camera = camR })
  R.fire("PLAYER_ENTERING_WORLD", false, true)
  for _ = 1, 30 do FakeGame.update(R, 1 / 60) end
  check(R.env.UIParent:IsShown() and R.env.UIParent:GetAlpha() == 1, "after a /reload mid-view, the interface is back")
  check(home(camR), "and the camera as it was: " .. says(camR))
  check(R.env.FantasyForceCharDB.heroView == nil, "nothing kept once it's put back")
  check(#FakeGame.tainted(R) == 0, "nothing of the game's written: " .. table.concat(FakeGame.tainted(R), "; "))
  -- a fresh login (not a /reload): the game starts its camera afresh behind you, so nothing is turned, only the mark
  -- cleared
  local camL = copy(cam)
  camL.yaw, camL.zoom, camL.flips = YAW0, ZOOM0, {}
  local L2 = mk("Azujin Rimetusk", "MAGE", { db = A.db(), charDB = copy(A.env.FantasyForceCharDB), camera = camL })
  L2.fire("PLAYER_ENTERING_WORLD", true, false)
  for _ = 1, 30 do FakeGame.update(L2, 1 / 60) end
  check(#camL.flips == 0 and home(camL) and L2.env.FantasyForceCharDB.heroView == nil,
    "a fresh login: nothing turned, the mark cleared: " .. says(camL))
  FakeGame.pressEscape(A)
  settle()
  check(home(), "(the old client's own ended: " .. says() .. ")")
  -- each animation's emote in the world; Idle, the calm one, none
  C.setPose("salute")
  start()
  check(A.emotes[#A.emotes] == "SALUTE", "a salute")
  FakeGame.pressEscape(A)
  local n = #A.emotes
  C.setPose("idle")
  start()
  check(#A.emotes == n, "Idle: no emote")
  FakeGame.pressEscape(A)
  settle()
  check(home(), "and back as it was: " .. says())
  still("at the end")
  cam.yaw = 0
end

-- ------------------------------------------------------------ swapping gear --
-- An item dragged from the bags onto a slot (round the hero or its list row) goes on; the slots that can take what's
-- held light softly; a slot dragged to the bags, or right-clicked, comes off. Only the game's own calls; in a fight
-- only the weapons change, and a press that can't do anything says why in one short line.
local BAG_ITEMS = {
  [18497] = { name = "Sublime Wristguards", quality = 3, ilvl = 61, equip = "INVTYPE_WRIST" },
  [19147] = { name = "Ring of Spell Power", quality = 4, ilvl = 66, equip = "INVTYPE_FINGER" },
  [22267] = { name = "Spellweaver's Turban", quality = 3, ilvl = 63, equip = "INVTYPE_HEAD" },
  [13964] = { name = "Witchblade", quality = 3, ilvl = 61, equip = "INVTYPE_WEAPON" },
  [11904] = { name = "Spirit of Aquementas", quality = 3, ilvl = 54, equip = "INVTYPE_HOLDABLE" },
  [12940] = { name = "Dal'Rend's Sacred Charge", quality = 3, ilvl = 63, equip = "INVTYPE_WEAPONMAINHAND" },
  [12939] = { name = "Dal'Rend's Tribal Guardian", quality = 3, ilvl = 63, equip = "INVTYPE_WEAPONOFFHAND" },
}
for id, it in pairs(ITEMS) do BAG_ITEMS[id] = BAG_ITEMS[id] or it end
local function swapper(name, class, gear, bag, extra)
  local opts = { items = BAG_ITEMS, equipped = gear, bags = { [0] = bag } }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local P = mk(name, class, opts)
  P.slash("char")
  local PC = P.ns.char
  local s = {}
  s.P, s.C = P, PC
  s.slot = function(key) return PC.aroundView.slots[key] end
  s.row = function(key) for _, r in ipairs(PC.gearView.rows) do if r.data.key == key then return r end end end
  -- the bag's own pick-up (the player's doing), then the panel reads the cursor
  s.hold = function(bagSlot) P.env.C_Container.PickupContainerItem(0, bagSlot) FakeGame.update(P, 0.25) end
  -- the slots lit round the hero, in the game's order
  s.lit = function()
    local out = {}
    for _, d in ipairs(P.ns.charData.SLOTS) do
      local w = s.slot(d.key)
      if w.lit:IsShown() then out[#out + 1] = d.key end
    end
    return table.concat(out, " ")
  end
  s.worn = function(slot) local e = P.opts.equipped[slot] return e and e[1] end
  s.held = function() local kind, id = P.env.GetCursorInfo() return kind == "item" and id or nil end
  s.note = function() local n = PC.noteView return n and n:IsVisible() and plain(n.text:GetText()) or nil end
  return s
end
do
  local G = { [1] = { 16686 }, [9] = { 16683 }, [10] = { 16684, 931 }, [11] = { 18406 }, [16] = { 18534 }, [18] = { 13938 } }
  local S = swapper("Ysolde Frostwhisper", "MAGE", G, { { id = 18497, count = 1 }, { id = 19147, count = 1 },
    { id = 22267, count = 1 }, { id = 13964, count = 1 }, { id = 11904, count = 1 }, { id = 12345, count = 1 },
    { id = 12940, count = 1 }, false })
  local P, PC = S.P, S.C
  local hooks = #P.hooks
  check(S.lit() == "", "nothing held: nothing lit")
  -- what lights, by the kind of item held
  S.hold(1)
  check(S.lit() == "wrist", "bracers held: the wrist lights: " .. S.lit())
  check(S.row("wrist").lit:IsShown() and not S.row("head").lit:IsShown(), "and its list row")
  local lr, lb, lw, lh = FakeGame.rect(P, S.slot("wrist").lit)
  local ir, ib, iw, ih = FakeGame.rect(P, S.slot("wrist").icon)
  check(lr == ir and lb == ib and lw == iw and lh == ih, "the light on the icon only, nothing behind the names")
  P.env.ClearCursor()
  FakeGame.update(P, 0.25)
  check(S.lit() == "", "put back: nothing lit")
  S.hold(2)
  check(S.lit() == "finger1 finger2", "a ring: both ring slots: " .. S.lit())
  P.env.ClearCursor()
  S.hold(4)
  check(S.lit() == "mainhand", "a one-hander, for a mage who can't wield two: the main hand only: " .. S.lit())
  P.env.ClearCursor()
  S.hold(5)
  check(S.lit() == "offhand", "a held-in-off-hand item: the off hand: " .. S.lit())
  P.env.ClearCursor()
  S.hold(6)
  check(S.lit() == "", "a shield, for a mage: nowhere: " .. S.lit())
  P.env.ClearCursor()
  FakeGame.update(P, 0.25)
  check(table.concat(PC.dropSlots(18534), " ") == "16", "a two-hander: the main hand only")
  check(table.concat(PC.dropSlots(12940), " ") == "16" and table.concat(PC.dropSlots(12939), " ") == "",
    "a main-hand weapon: the main hand; an off-hand weapon, for one who can't wield two: nowhere")
  check(table.concat(PC.dropSlots(16686), " ") == "1" and #PC.dropSlots(2589) == 0, "a helm: the head; cloth: nowhere")
  -- dropped on its slot: it goes on, what was there goes where it came from
  S.hold(1)
  local wrist = S.slot("wrist")
  wrist._scripts.OnReceiveDrag(wrist)
  run(1)
  check(S.worn(9) == 18497 and not S.held(), "dropped on the wrist: the new bracers go on: " .. tostring(S.worn(9)))
  check(P.opts.bags[0][1].id == 16683, "the old ones go where the new came from")
  check(wrist.name:GetText() == "Sublime Wristguards", "and the panel shows them at once")
  check(S.lit() == "", "nothing held, nothing lit")
  -- dropped where it doesn't go: it stays held, the slots it fits still lit, and one short line says so
  S.hold(3)
  local neck = S.slot("neck")
  neck._scripts.OnReceiveDrag(neck)
  check(S.held() == 22267 and S.worn(2) == nil, "a helm dropped on the neck: still held, nothing changed")
  check(S.note() == "That doesn't go there.", "one short line says so: " .. tostring(S.note()))
  check(S.lit() == "head", "the head still lit")
  for _ = 1, 40 do FakeGame.update(P, 0.1) end
  check(not S.note(), "the line fades")
  -- a click with it held puts it on, as the game's own slot does; in the list too
  PC.setView("list")
  FakeGame.click(P, S.row("head"))
  run(1)
  check(S.worn(1) == 22267 and P.opts.bags[0][3].id == 16686, "clicked on the list's head row: the helm goes on")
  -- dropped on the hero: where the game puts it (an empty ring slot first)
  PC.setView("around")
  S.hold(2)
  PC.model._scripts.OnReceiveDrag(PC.model)
  run(1)
  check(S.worn(12) == 19147 and S.worn(11) == 18406, "a ring dropped on the hero goes on the empty ring slot")
  -- right-click: off, into the bag's first empty slot
  FakeGame.click(P, S.slot("wrist"), "RightButton")
  run(1)
  check(S.worn(9) == nil and P.opts.bags[0][2] and P.opts.bags[0][2].id == 18497, "right-click: the bracers off, into the bag")
  check(S.slot("wrist").name:GetText() == "Wrist", "the slot shows empty")
  -- a drag from a slot lifts it onto the cursor, for a bag (or another slot)
  local hands = S.slot("hands")
  hands._scripts.OnDragStart(hands)
  check(S.held() == 16684, "dragging the gloves lifts them")
  check(S.lit() == "hands", "their own slot lit, to put them back")
  P.env.PutItemInBackpack() -- the backpack takes them, as when they're dropped on it
  run(1)
  check(S.worn(10) == nil and not S.held(), "dropped on the bags: off")
  -- a ring dragged to the other ring slot: the two change places
  local r1 = S.slot("finger1")
  r1._scripts.OnDragStart(r1)
  S.slot("finger2")._scripts.OnReceiveDrag(S.slot("finger2"))
  run(1)
  check(S.worn(11) == 19147 and S.worn(12) == 18406, "the rings change places")
  -- the bags full: right-click says so and it stays on
  P.opts.bags[0] = { { id = 2589, count = 20 } }
  FakeGame.click(P, S.slot("head"), "RightButton")
  check(S.worn(1) == 22267 and not S.held() and S.note() == "Your bags are full.", "bags full: it stays on, and says so")
  check(#P.errors == 0, "the game never had to refuse: " .. table.concat(P.errors, "; "))
  -- in a fight: armour can't change, weapons can
  P.opts.bags[0] = { { id = 22267, count = 1 }, { id = 12940, count = 1 }, false, false }
  P.opts.equipped[1] = { 16686 }
  P.fire("PLAYER_EQUIPMENT_CHANGED", 1, true)
  run(1)
  P.combat = true
  P.fire("PLAYER_REGEN_DISABLED")
  run(1)
  S.hold(1)
  check(S.lit() == "", "a helm held in a fight: nothing lights")
  S.slot("head")._scripts.OnReceiveDrag(S.slot("head"))
  check(S.worn(1) == 16686 and not S.held(), "dropped on the head: nothing changes, it goes back to the bag")
  check(S.note() == "Only weapons change in a fight.", "one short line says why: " .. tostring(S.note()))
  FakeGame.click(P, S.slot("head"), "RightButton")
  check(S.worn(1) == 16686 and S.note() == "Only weapons change in a fight.", "right-click in a fight: the same line")
  S.slot("head")._scripts.OnDragStart(S.slot("head"))
  check(not S.held() and S.worn(1) == 16686, "nor does a drag lift armour")
  S.hold(1)
  PC.model._scripts.OnReceiveDrag(PC.model)
  check(S.worn(1) == 16686 and not S.held() and S.note() == "Only weapons change in a fight.", "nor on the hero")
  S.hold(2)
  check(S.lit() == "mainhand", "a weapon held in a fight: the main hand lights: " .. S.lit())
  S.slot("mainhand")._scripts.OnReceiveDrag(S.slot("mainhand"))
  run(1)
  check(S.worn(16) == 12940 and P.opts.bags[0][2].id == 18534, "weapons swap in a fight")
  P.combat = false
  P.fire("PLAYER_REGEN_ENABLED")
  check(#P.errors == 0, "the game never had to refuse: " .. table.concat(P.errors, "; "))
  -- only the game's calls: nothing of its written, no hook on anything of its
  check(#FakeGame.tainted(P) == 0, "nothing of the game's written: " .. table.concat(FakeGame.tainted(P), "; "))
  check(#P.hooks == hooks, "no hook on anything of the game's")
end
-- a warrior who wields two: a one-hander lights both hands; a shield the off hand; the game's own answer comes first
do
  local S = swapper("Grukka Stonefist", "WARRIOR", { [16] = { 12346 } }, { { id = 13964, count = 1 }, { id = 12345, count = 1 },
    { id = 12939, count = 1 }, { id = 18534, count = 1 }, false }, { dualWield = true, race = { "Orc", "Orc" } })
  local P = S.P
  S.hold(1)
  check(S.lit() == "mainhand offhand", "a one-hander, for one who wields two: both hands: " .. S.lit())
  P.env.ClearCursor()
  S.hold(2)
  check(S.lit() == "offhand", "a shield, for a warrior: the off hand: " .. S.lit())
  S.slot("offhand")._scripts.OnReceiveDrag(S.slot("offhand"))
  run(1)
  check(S.worn(17) == 12345, "on it goes")
  S.hold(4)
  check(S.lit() == "mainhand", "a two-hander: the main hand: " .. S.lit())
  S.slot("mainhand")._scripts.OnReceiveDrag(S.slot("mainhand"))
  run(1)
  check(S.worn(16) == 18534 and S.worn(17) == nil, "a two-hander on: the shield comes off (the game's doing)")
  -- where the game judges itself (CursorCanGoInSlot), its answer counts
  local W = swapper("Thrall Rockhide", "WARRIOR", {}, { { id = 13964, count = 1 }, false }, { dualWield = true,
    cursorCanGo = function(cur, slot) return slot == 17 end })
  W.hold(1)
  check(W.lit() == "offhand", "the game's own answer: " .. W.lit())
end

-- ------------------------------------------------------------- using items --
-- The Director, 18 Dec (build 16): "I can't activate trinkets and necks and stuff ... from the new character ui". A
-- right-click on a slot whose item has a Use effect uses it, as the game's own character window does: the game's
-- protected UseInventoryItem, reached only through a secure button of ours over the slot's icon (the click is the
-- game's, so it may). Out of a fight only: in one the buttons are hidden, and the page says why not in one short line. An item without a Use effect still comes off on a right-click.
local USE_ITEMS = {
  [18820] = { name = "Talisman of Ephemeral Power", quality = 4, ilvl = 66, equip = "INVTYPE_TRINKET",
    use = "Ephemeral Power", useId = 23271, cooldown = 90 },
  [11832] = { name = "Burst of Knowledge", quality = 3, ilvl = 54, equip = "INVTYPE_TRINKET",
    use = "Burst of Knowledge", useId = 15283, cooldown = 300 },
  [10726] = { name = "Gnomish Mind Control Cap", quality = 3, ilvl = 47, equip = "INVTYPE_HEAD",
    use = "Gnomish Mind Control Cap", useId = 13180, cooldown = 1800 },
}
for id, it in pairs(BAG_ITEMS) do USE_ITEMS[id] = USE_ITEMS[id] or it end
local function user(name, gear, bag, extra)
  local o = { items = USE_ITEMS }
  for k, v in pairs(extra or {}) do o[k] = v end
  local S = swapper(name, "MAGE", gear, bag or { false, false, false }, o)
  local P = S.P
  -- what the game gives a click on a slot's icon to: the frame on top at its middle
  S.atIcon = function(key)
    local l, b, w, h = FakeGame.rect(P, S.slot(key).icon)
    return FakeGame.mouseAt(P, l + w / 2, b + h / 2)
  end
  -- the player's right-click on a slot's icon, as the game routes it
  S.rightClick = function(key) local f = S.atIcon(key) FakeGame.click(P, f, "RightButton") return f end
  S.used = function() return table.concat(P.used, " ") end
  return S
end
do
  -- out of a fight: the trinket is used and stays on
  local S = user("Thalindra Sunweave", { [13] = { 18820 }, [2] = { 17109, 7501 }, [9] = { 16683 } })
  local P = S.P
  local f = S.rightClick("trinket1")
  run(1)
  check(S.used() == "13", "right-click on the trinket: the game uses it: " .. S.used())
  check(S.worn(13) == 18820 and not S.held(), "and it stays on")
  check(f and f ~= S.slot("trinket1") and f:GetName() == "FantasyForceCharUse13", "through a secure button of ours")
  check(#P.forbidden == 0 and #P.blocked == 0 and #P.errors == 0, "nothing forbidden, blocked or refused: "
    .. table.concat(P.forbidden, "; ") .. table.concat(P.blocked, "; ") .. table.concat(P.errors, "; "))
  -- a right-click on its plate off the icon (its name): it stays on, and one short line points to the icon
  FakeGame.click(P, S.slot("trinket1"), "RightButton")
  run(1)
  check(S.worn(13) == 18820 and S.used() == "13", "off the icon: nothing taken off or used")
  check(S.note() == "Right-click its icon to use it.", "one short line: " .. tostring(S.note()))
  -- no Use effect: a right-click takes it off into the bags, as before
  check(S.atIcon("neck") == S.slot("neck"), "nothing of ours over the necklace's icon")
  S.rightClick("neck")
  run(1)
  check(S.worn(2) == nil and P.opts.bags[0][1] and P.opts.bags[0][1].id == 17109, "the necklace comes off into the bag")
  check(S.used() == "13", "and nothing is used")
  -- the left button on the trinket's icon is the slot's, as ever: a drag lifts it, a click with an item held puts that on
  local o = S.atIcon("trinket1")
  o._scripts.OnDragStart(o)
  check(S.held() == 18820, "a drag from its icon lifts the trinket")
  o._scripts.OnReceiveDrag(o)
  run(1)
  check(S.worn(13) == 18820 and not S.held(), "dropped back on it: on again")
  P.opts.bags[0][2] = { id = 11832, count = 1 }
  S.hold(2)
  FakeGame.click(P, S.atIcon("trinket1"), "LeftButton")
  run(1)
  check(S.worn(13) == 11832 and P.opts.bags[0][2].id == 18820, "another trinket clicked onto its icon goes on")
  check(S.atIcon("trinket1"):GetName() == "FantasyForceCharUse13", "it has a Use effect too: the button stays")
end
do
  -- in a fight, the page open as it began: the game hides our buttons for it, so none is ever left where the page was
  -- (the Director, 23 Dec: hide them in every fight). A right-click says why not; the trinket stays on.
  local S = user("Brannoc Emberfall", { [13] = { 18820 }, [14] = { 11832 }, [1] = { 10726 } })
  local P = S.P
  local o13, o14, o1 = P.env.FantasyForceCharUse13, P.env.FantasyForceCharUse14, P.env.FantasyForceCharUse1
  check(o13:IsShown() and o14:IsShown() and o1:IsShown(), "out of a fight: a button over each Use item")
  local function none(when)
    check(not o13:IsShown() and not o14:IsShown() and not o1:IsShown(), "no button of ours " .. when)
  end
  P.fire("PLAYER_REGEN_DISABLED")
  P.combat = true
  none("from the fight's first moment")
  P.fire("UNIT_AURA", "player")
  run(1)
  for _ = 1, 5 do FakeGame.update(P, 0.25) end
  none("in the fight, the page redrawn")
  S.rightClick("trinket1")
  S.rightClick("head")
  run(1)
  check(S.used() == "" and S.worn(13) == 18820 and S.worn(1) == 10726, "nothing used, nothing taken off: " .. S.used())
  check(S.note() == S.C.SAY.useFight, "one short line why not: " .. tostring(S.note()))
  -- another side tab, or the page closed, in the fight: nothing unseen where the trinket was
  local l, b, w, h = FakeGame.rect(P, S.slot("trinket2").icon)
  local function there()
    local f = FakeGame.mouseAt(P, l + w / 2, b + h / 2)
    return f and tostring(f:GetName()):find("^FantasyForceCharUse") and f:GetName() or nil
  end
  S.C.setTab("ff")
  check(S.C.tab() == "ff", "(another tab)")
  FakeGame.update(P, 0.25)
  check(there() == nil, "another tab: nothing of ours where the trinket was")
  S.C.setTab("character")
  P.slash("char")
  run(1)
  FakeGame.update(P, 0.25)
  none("the page closed")
  check(FakeGame.mouseAt(P, l + w / 2, b + h / 2) == nil, "a click there is the world's")
  check(#P.blocked == 0 and #P.forbidden == 0, "nothing secure touched in the fight: " .. table.concat(P.blocked, "; "))
  -- the fight over with the page closed: the game's driver doesn't bring them back
  P.combat = false
  P.fire("PLAYER_REGEN_ENABLED")
  run(1)
  FakeGame.update(P, 0.25)
  none("after the fight, the page closed")
  check(next(P.stateDrivers) == nil, "no driver left on a button put away")
  -- the page open again, a fight and its end: they come back by themselves
  P.slash("char")
  run(1)
  check(o13:IsShown() and o14:IsShown(), "the page open: there again")
  P.fire("PLAYER_REGEN_DISABLED")
  P.combat = true
  none("in the next fight")
  P.combat = false
  P.fire("PLAYER_REGEN_ENABLED")
  run(1)
  S.rightClick("trinket2")
  check(S.used() == "14", "after it, used as ever: " .. S.used())
  check(#P.blocked == 0 and #P.forbidden == 0 and #FakeGame.tainted(P) == 0, "nothing blocked: " .. table.concat(P.blocked, "; "))
end
do
  -- closed out of a fight: nothing of ours stays where it was
  local S = user("Mirela Dawnspire", { [13] = { 18820 } })
  local P = S.P
  local l, b, w, h = FakeGame.rect(P, S.slot("trinket1").icon)
  P.slash("char")
  check(FakeGame.mouseAt(P, l + w / 2, b + h / 2) == nil, "the page closed: nothing of ours where the trinket was")
  -- opened mid-fight: a right-click says why not in one short line, and nothing changes
  P.fire("PLAYER_REGEN_DISABLED")
  P.combat = true
  P.slash("char")
  run(1)
  for _ = 1, 5 do FakeGame.update(P, 0.25) end
  S.rightClick("trinket1")
  check(S.used() == "" and S.worn(13) == 18820, "nothing used, the trinket still on")
  check(S.note() == "Not from here in a fight: use your bars.", "one short line why not: " .. tostring(S.note()))
  check(#P.blocked == 0 and #P.forbidden == 0, "nothing secure touched: " .. table.concat(P.blocked, "; "))
  -- the fight over: right-click uses it again
  P.combat = false
  P.fire("PLAYER_REGEN_ENABLED")
  run(1)
  S.rightClick("trinket1")
  check(S.used() == "13", "after the fight it's used: " .. S.used())
end
do
  -- the mouse on a Use item's icon: its own tooltip, and "Right-click to use" under it; none for an item without one
  local S = user("Oswin Brightquill", { [13] = { 18820 }, [14] = { 11832 }, [1] = { 10726 }, [2] = { 17109, 7501 } },
    { { id = 11832, count = 1 }, false, false })
  local P = S.P
  local hooks = #P.hooks
  local tt = P.env.GameTooltip
  local function hover(key)
    local f = S.atIcon(key)
    f._scripts.OnEnter(f)
    local lines = { plain(tt._text) }
    for _, l in ipairs(tt._lines) do lines[#lines + 1] = plain(l) end
    f._scripts.OnLeave(f)
    return table.concat(lines, " | ")
  end
  check(hover("trinket1") == "Talisman of Ephemeral Power | Right-click to use", "the trinket's tooltip: " .. hover("trinket1"))
  check(not hover("neck"):find("Right%-click"), "the necklace's says nothing of it: " .. hover("neck"))
  -- used: the game's cooldown swipe on its icon, in both views, for as long as the game says
  local function swipe(w)
    for _, c in ipairs(w._children) do
      if c._kind == "Cooldown" then
        local cl, cb, cw, ch = FakeGame.rect(P, c)
        local il, ib, iw, ih = FakeGame.rect(P, w.icon)
        check(cl == il and cb == ib and cw == iw and ch == ih, "the swipe over the icon")
        return c._cooldown and (c._cooldown[1] .. "+" .. c._cooldown[2]) or "none"
      end
    end
    return "no swipe"
  end
  check(swipe(S.slot("trinket1")) == "none", "not used yet: no swipe")
  S.rightClick("trinket1")
  local at = now
  check(swipe(S.slot("trinket1")) == at .. "+90", "used: its 90 seconds swept: " .. swipe(S.slot("trinket1")))
  check(swipe(S.row("trinket1")) == at .. "+90", "on its list row too: " .. swipe(S.row("trinket1")))
  check(swipe(S.slot("neck")) == "none", "nothing on the necklace")
  -- the button only over the icon: the slot's chevron and swap tab still answer, and an open swap list is over it
  local function at(f) local l, b, w, h = FakeGame.rect(P, f) return FakeGame.mouseAt(P, l + w / 2, b + h / 2) end
  check(at(S.slot("trinket1").swapTab) == S.slot("trinket1").swapTab, "the swap tab answers")
  S.C.openSwap(S.slot("trinket1"))
  local sl, sb, sw, sh = FakeGame.rect(P, S.C.swapView)
  local covered = 0
  for _, key in ipairs({ "trinket1", "trinket2", "head" }) do
    local il, ib, iw, ih = FakeGame.rect(P, S.slot(key).icon)
    local cx, cy = il + iw / 2, ib + ih / 2
    if cx > sl and cx < sl + sw and cy > sb and cy < sb + sh then
      covered = covered + 1
      local f = FakeGame.mouseAt(P, cx, cy)
      check(not (f and tostring(f:GetName()):find("^FantasyForceCharUse")), "the swap list over " .. key .. "'s button")
    end
  end
  check(covered > 0, "the swap list lies over a Use item's icon")
  S.C.closeSwap()
  -- the list view: the button follows to its row's icon a moment later; another side tab: none
  S.C.setView("list")
  FakeGame.update(P, 0.25)
  check(S.atIcon("trinket1") == S.slot("trinket1") or not S.slot("trinket1"):IsVisible(), "nothing left round the hero")
  local row = S.row("trinket1")
  local l, b, w, h = FakeGame.rect(P, row.icon)
  local hit = FakeGame.mouseAt(P, l + w / 2, b + h / 2)
  check(hit and hit:GetName() == "FantasyForceCharUse13", "over the list row's icon: " .. tostring(hit and hit:GetName()))
  run(91) -- its cooldown over
  FakeGame.click(P, hit, "RightButton")
  check(S.used() == "13 13", "used from the list: " .. S.used())
  S.C.setTab("ff")
  check(S.C.tab() == "ff", "the Fantasy Force tab")
  FakeGame.update(P, 0.25)
  check(FakeGame.mouseAt(P, l + w / 2, b + h / 2) ~= hit, "another tab: our button gone")
  S.C.setTab("character")
  S.C.setView("around")
  check(#FakeGame.tainted(P) == 0, "nothing of the game's written: " .. table.concat(FakeGame.tainted(P), "; "))
  check(#P.forbidden == 0 and #P.blocked == 0, "nothing forbidden or blocked")
  check(#P.hooks == hooks, "no hook on anything of the game's")
  -- opened mid-fight: its tooltip says why not instead
  P.slash("char")
  P.fire("PLAYER_REGEN_DISABLED")
  P.combat = true
  P.slash("char")
  run(1)
  check(hover("trinket1") == "Talisman of Ephemeral Power | Not from here in a fight: use your bars.",
    "opened mid-fight: " .. hover("trinket1"))
  P.combat = false
  P.fire("PLAYER_REGEN_ENABLED")
end

-- ------------------------------------------------ item-targeted spells (oils, enchants, kits) --
-- Applying Brilliant Mana Oil, Wizard Oil, Sharpening Stones, Weightstones, Poisons, Armor Kits and Enchants onto
-- equipped gear slots: while SpellIsTargeting() + SpellCanTargetItem(), every visible occupied slot gets a secure
-- left-click "/use <slot>" overlay (no right-click trinket activation), lights up, and disarms cleanly once applied
-- or cancelled — with zero taint, zero ADDON_ACTION_BLOCKED, and zero accidental unequipping.
do
  local function startOil(P)
    P.spellTargeting = true
    P.spellCanTargetItem = true
    P.fire("CURRENT_SPELL_CAST_CHANGED")
  end
  local function applied(P) return table.concat(P.appliedItemTargets, " ") end

  -- Order A: Character Panel already open -> right-click Mana Oil -> CURRENT_SPELL_CAST_CHANGED fires
  local S = user("Lyra Oilweaver", { [16] = { 18534 }, [5] = { 14152, 1891 }, [2] = { 17109, 7501 }, [13] = { 18820 } })
  local P, SC = S.P, S.C
  local uiBefore = #P.env.UISpecialFrames
  check(not SC.spellTargetingItem(), "not item-targeting initially")
  check(S.atIcon("mainhand") == S.slot("mainhand"), "no secure overlay over Main Hand normally")

  -- Non-item targeting spell (e.g. Polymorph: SpellIsTargeting true, SpellCanTargetItem false) must NOT arm overlays
  P.spellTargeting = true
  P.spellCanTargetItem = false
  P.fire("CURRENT_SPELL_CAST_CHANGED")
  check(not SC.spellTargetingItem(), "unit-targeting spell is not item-targeting")
  check(S.atIcon("mainhand") == S.slot("mainhand") and not S.slot("mainhand").lit:IsShown(), "unit-targeting does not arm or glow slots")
  P.spellTargeting = false
  P.fire("CURRENT_SPELL_CAST_CHANGED")

  -- Secret value guard: never error if SpellIsTargeting / SpellCanTargetItem returns a secret
  P.spellTargeting, P.spellCanTargetItem = true, true
  P.env.issecretvalue = function() return true end
  check(not SC.spellTargetingItem(), "secret value from targeting API returns false safely")
  P.env.issecretvalue = nil
  P.spellTargeting, P.spellCanTargetItem = false, false

  -- Activate Mana Oil targeting while panel is open
  startOil(P)
  check(SC.spellTargetingItem(), "item-targeting detected immediately")
  local o16 = P.env.FantasyForceCharUse16
  check(o16 and o16:IsShown(), "Order A: FantasyForceCharUse16 shown immediately on CURRENT_SPELL_CAST_CHANGED")
  check(o16:GetAttribute("*type1") == "macro" and o16:GetAttribute("*macrotext1") == "/use 16",
    "Order A: Main Hand armed with *type1=macro /use 16")
  check(o16:GetAttribute("*type2") == nil and o16:GetAttribute("*macrotext2") == nil,
    "Order A: *type2 cleared while targeting")
  check(S.atIcon("mainhand") == o16, "Order A: clicking Main Hand icon hits FantasyForceCharUse16")
  local pl, pb, pw, ph = FakeGame.rect(P, S.slot("mainhand"))
  check(FakeGame.mouseAt(P, pl + pw / 2, pb + ph / 2) == o16, "Order A: clicking Main Hand plate hits FantasyForceCharUse16")
  check(S.slot("mainhand").lit:IsShown() and S.slot("chest").lit:IsShown() and S.slot("trinket1").lit:IsShown(),
    "Order A: visible occupied slots highlight while targeting")
  check(not S.slot("offhand").lit:IsShown() and not P.env.FantasyForceCharUse17,
    "Order A: empty offhand slot is neither highlighted nor armed")

  -- Left-click Main Hand to apply Mana Oil
  FakeGame.click(P, o16, "LeftButton")
  run(1)
  check(applied(P) == "16", "Order A: Mana Oil applied to slot 16: " .. applied(P))
  check(S.worn(16) == 18534 and not S.held(), "Order A: weapon stayed equipped and was NOT lifted")
  check(not P.env.SpellIsTargeting() and not SC.spellTargetingItem(), "Order A: spell targeting cleared")
  check(o16:GetAttribute("*type1") == nil and o16:GetAttribute("*macrotext1") == nil,
    "Order A: *type1 disarmed back to nil")
  check(not o16:IsShown(), "Order A: FantasyForceCharUse16 hidden after targeting ends")
  check(not S.slot("mainhand").lit:IsShown() and not S.slot("chest").lit:IsShown(),
    "Order A: slot highlights cleared after targeting ends")
  check(#P.forbidden == 0 and #P.blocked == 0, "Order A: zero forbidden or blocked actions")

  -- Order B: Right-click Mana Oil FIRST while panel is closed -> THEN open Character Panel
  P.slash("char")
  check(not P.env.FantasyForceCharPanel:IsVisible(), "Order B: panel closed first")
  startOil(P)
  P.slash("char")
  check(P.env.FantasyForceCharPanel:IsVisible(), "Order B: panel opened while targeting")
  check(o16:IsShown() and o16:GetAttribute("*type1") == "macro" and o16:GetAttribute("*macrotext1") == "/use 16",
    "Order B: FantasyForceCharUse16 armed immediately on open")
  check(S.slot("mainhand").lit:IsShown(), "Order B: occupied slots highlighted immediately on open")
  FakeGame.click(P, S.atIcon("mainhand"), "LeftButton")
  run(1)
  check(applied(P) == "16 16", "Order B: applied on left-click after open: " .. applied(P))
  check(S.worn(16) == 18534 and not S.held() and not o16:IsShown(), "Order B: weapon stays on and overlay hides")

  -- Armor slot (Chest slot 5 for Enchants / Armor Kits)
  startOil(P)
  local o5 = P.env.FantasyForceCharUse5
  check(o5 and o5:IsShown() and o5:GetAttribute("*type1") == "macro" and o5:GetAttribute("*macrotext1") == "/use 5",
    "Chest slot 5 armed for Enchant / Armor Kit")
  FakeGame.click(P, S.atIcon("chest"), "LeftButton")
  run(1)
  check(applied(P) == "16 16 5", "Enchant / Armor Kit applied to Chest slot 5: " .. applied(P))
  check(S.worn(5) == 14152 and not S.held() and not o5:IsShown(), "Chest stays on and overlay hides")

  -- Gear List view: applying oil onto Main Hand row works cleanly too
  SC.setView("list")
  startOil(P)
  local mhRow = S.row("mainhand")
  local rl, rb, rw, rh = FakeGame.rect(P, mhRow.icon)
  local rowHit = FakeGame.mouseAt(P, rl + rw / 2, rb + rh / 2)
  check(rowHit == o16 and o16:IsShown(), "Gear List: FantasyForceCharUse16 covers Main Hand row")
  FakeGame.click(P, rowHit, "LeftButton")
  run(1)
  check(applied(P) == "16 16 5 16", "Gear List: oil applied to slot 16: " .. applied(P))
  check(S.worn(16) == 18534 and not S.held() and not o16:IsShown(), "Gear List: weapon stays on and overlay hides")
  SC.setView("around")
  FakeGame.update(P, 0.25)

  -- Trinket slot with r.use == true: Right-click cancels targeting WITHOUT firing trinket /use, then normal use resumes
  local o13 = P.env.FantasyForceCharUse13
  check(o13 and o13:IsShown() and o13:GetAttribute("*type2") == "macro" and o13:GetAttribute("*macrotext2") == "/use 13",
    "trinket normally armed for right-click /use 13")
  startOil(P)
  check(o13:GetAttribute("*type1") == "macro" and o13:GetAttribute("*macrotext1") == "/use 13"
    and o13:GetAttribute("*type2") == nil and o13:GetAttribute("*macrotext2") == nil,
    "trinket switched to left-click targeting and *type2 cleared")
  FakeGame.click(P, o13, "RightButton")
  run(1)
  check(not P.env.SpellIsTargeting() and not SC.spellTargetingItem(), "right-click on trinket cancelled targeting")
  check(S.used() == "" and applied(P) == "16 16 5 16", "right-click while targeting did NOT fire trinket /use or apply")
  check(S.worn(13) == 18820 and not S.held(), "trinket stayed equipped")
  check(o13:IsShown() and o13:GetAttribute("*type1") == nil and o13:GetAttribute("*type2") == "macro"
    and o13:GetAttribute("*macrotext2") == "/use 13",
    "trinket restored to right-click /use 13 after targeting cancelled")
  -- Also test left-clicking trinket while targeting (applies target, does NOT lift trinket!)
  startOil(P)
  FakeGame.click(P, o13, "LeftButton")
  run(1)
  check(applied(P) == "16 16 5 16 13" and S.used() == "", "left-click on trinket while targeting applied target only")
  check(S.worn(13) == 18820 and not S.held(), "trinket NOT lifted after applying target")
  check(o13:IsShown() and o13:GetAttribute("*type1") == nil and o13:GetAttribute("*type2") == "macro",
    "trinket overlay restored after left-click target apply")
  -- Normal right-click trinket /use 13 still works after targeting cleared
  S.rightClick("trinket1")
  run(1)
  check(S.used() == "13", "normal right-click trinket /use 13 works again after targeting ends: " .. S.used())

  -- Direct slotClick fallback while targeting: RightButton cancels without unequipping; LeftButton warns without lifting
  startOil(P)
  FakeGame.click(P, S.slot("mainhand"), "LeftButton")
  check(S.worn(16) == 18534 and not S.held(), "slotClick LeftButton while targeting never lifts weapon")
  check(S.note() == "Click the slot's icon to apply.", "slotClick LeftButton tells player to click the icon: " .. tostring(S.note()))
  FakeGame.click(P, S.slot("mainhand"), "RightButton")
  check(not P.env.SpellIsTargeting() and S.worn(16) == 18534 and not o16:IsShown(),
    "slotClick RightButton while targeting cancels cleanly without unequipping")

  -- After targeting ends, normal Left-click lift/drag, Shift-click chat link, and Right-click unequip work identically
  FakeGame.click(P, S.slot("mainhand"), "LeftButton")
  check(S.held() == 18534, "normal Left-click lifts Main Hand after targeting ends")
  FakeGame.click(P, S.slot("mainhand"), "LeftButton")
  check(S.worn(16) == 18534 and not S.held(), "clicking back equips Main Hand again")
  P.shift = true
  FakeGame.click(P, S.slot("mainhand"), "LeftButton")
  P.shift = false
  local chatLine = P.ns.AccentChat and P.ns.AccentChat.describeLine and P.ns.AccentChat.describeLine() or ""
  check(chatLine:find("Rod of the Ogre Magi", 1, true) and not S.held(),
    "Shift-click links weapon in chat without lifting: " .. tostring(chatLine))
  if P.ns.AccentChat and P.ns.AccentChat.line and P.ns.AccentChat.line.close then P.ns.AccentChat.line.close() end
  S.rightClick("neck")
  run(1)
  check(S.worn(2) == nil and P.opts.bags[0][1] and P.opts.bags[0][1].id == 17109,
    "Right-click unequips non-Use item into bag as before")

  -- Combat safety: InCombatLockdown() == true -> zero protected calls, zero taint, zero UISpecialFrames
  P.fire("PLAYER_REGEN_DISABLED")
  P.combat = true
  startOil(P)
  for _ = 1, 3 do FakeGame.update(P, 0.25) end
  FakeGame.click(P, S.slot("mainhand"), "LeftButton")
  FakeGame.click(P, S.slot("mainhand"), "RightButton")
  P.combat = false
  P.fire("PLAYER_REGEN_ENABLED")
  check(#P.blocked == 0 and #P.forbidden == 0, "combat safety: zero blocked or forbidden calls: "
    .. table.concat(P.blocked, "; ") .. table.concat(P.forbidden, "; "))
  check(#FakeGame.tainted(P) == 0, "combat safety: zero taint: " .. table.concat(FakeGame.tainted(P), "; "))
  check(#P.env.UISpecialFrames == uiBefore, "combat safety: UISpecialFrames untouched")
end

-- ------------------------------------------------------- the swap drop-down --
-- The Director, 17 Dec: "let's add an item swap drop down on the character page that shows only items of that type to
-- quickly swap items". Each slot has the game's own flyout tab (its equipment flyout's art) inside its plate's outer
-- edge, clear of the enchant chevron and the text; it drops a list of what in the bags goes there for this character,
-- by the game's own judgement (GetInventoryItemsForSlot: both ring slots every ring, the hands by the weapon rules, only
-- what the class wears): what's worn on top, marked Worn, then the rest best first, each with its icon, its name in its
-- rarity's colour (the bold item font, in its box), its item level and an arrow up or down against what's worn; under
-- the mouse the item's own tooltip with the game's compare. A click puts it on in that very slot (the game's own
-- pick-ups, as its flyout), closes the list, and the slot and the model change once; in a fight armour can't, and one
-- plain line says why. Escape, a click elsewhere or the tab again close it; nothing in the bags says so.
do
  local SW = {
    [19374] = { name = "Bracers of Arcane Accuracy", quality = 4, ilvl = 75, equip = "INVTYPE_WRIST" },
    [19682] = { name = "Bloodvine Vest", quality = 3, ilvl = 65, equip = "INVTYPE_CHEST", classes = { MAGE = true, PRIEST = true, WARLOCK = true } },
    [10021] = { name = "Embroidered Robe", quality = 2, ilvl = 52, equip = "INVTYPE_ROBE" },
    [16865] = { name = "Breastplate of Might", quality = 4, ilvl = 66, equip = "INVTYPE_CHEST", classes = { WARRIOR = true } },
    [19147] = { name = "Ring of Spell Power", quality = 4, ilvl = 66, equip = "INVTYPE_FINGER" },
    [19403] = { name = "Band of Forced Concentration", quality = 4, ilvl = 75, equip = "INVTYPE_FINGER" },
    [12930] = { name = "Briarwood Reed", quality = 3, ilvl = 65, equip = "INVTYPE_TRINKET" },
    [18820] = { name = "Talisman of Ephemeral Power", quality = 4, ilvl = 66, equip = "INVTYPE_TRINKET" },
    [18842] = { name = "Staff of Dominance", quality = 4, ilvl = 71, equip = "INVTYPE_2HWEAPON" },
    [19356] = { name = "Staff of the Shadow Flame", quality = 5, ilvl = 81, equip = "INVTYPE_2HWEAPON" },
    [19347] = { name = "Claw of Chromaggus", quality = 4, ilvl = 77, equip = "INVTYPE_WEAPONMAINHAND" },
    [19366] = { name = "Master Dragonslayer's Orb", quality = 4, ilvl = 83, equip = "INVTYPE_HOLDABLE" },
    [13964] = { name = "Witchblade", quality = 3, ilvl = 61, equip = "INVTYPE_WEAPON" },
  }
  for id, it in pairs(BAG_ITEMS) do SW[id] = SW[id] or it end
  local bag = { { id = 19682, count = 1 }, { id = 10021, count = 1 }, { id = 16865, count = 1 }, { id = 19147, count = 1 },
    { id = 19403, count = 1 }, { id = 18820, count = 1 }, { id = 18842, count = 1 }, { id = 19347, count = 1 },
    { id = 19366, count = 1 }, { id = 13964, count = 1 }, { id = 2589, count = 20 }, false }
  local G = {}
  for s, e in pairs(GEAR) do G[s] = { e[1], e[2] } end
  local P = mk("Ysolde Frostwhisper", "MAGE", { items = SW, equipped = G, bags = { [0] = bag } })
  P.slash("char")
  run(1)
  local PC = P.ns.char
  local hooks = #P.hooks
  local function slot(key) return PC.aroundView.slots[key] end
  local function at(x, y) P.opts.cursor = function() return x, y end end
  local function mid(fr) local l, b, w, h = FakeGame.rect(P, fr) return l + w / 2, b + h / 2 end
  local function rect(fr) local l, b, w, h = FakeGame.rect(P, fr) return { l = l, b = b, r = l + w, t = b + h, w = w, h = h } end
  local function apart(a, b) return a.r <= b.l or b.r <= a.l or a.t <= b.b or b.t <= a.b end
  local list = function() return PC.swapView end
  -- the list as read: each shown row's name, level and its mark (Worn, up, down or nothing)
  local function rows()
    local out = {}
    for _, r in ipairs(list().rows) do
      if r:IsVisible() then
        local mark = r.worn:IsShown() and "Worn" or (r.arrow:IsShown() and r.arrow.way) or "-"
        out[#out + 1] = plain(r.name:GetText()) .. " " .. plain(r.level:GetText()) .. " " .. mark
      end
    end
    return table.concat(out, " | ")
  end
  local function open(key) FakeGame.click(P, slot(key).swapTab) return rows() end
  local function rowOf(name)
    for _, r in ipairs(list().rows) do if r:IsVisible() and plain(r.name:GetText()) == name then return r end end
  end
  local function close() if visible(list()) then FakeGame.click(P, list().from.swapTab) end end
  local worn = function(s) local e = P.opts.equipped[s] return e and e[1] end

  local function sameCoord(got, want)
    if type(got) ~= "table" or #got ~= #want then return false end
    for i = 1, #want do if math.abs(got[i] - want[i]) > 1e-4 then return false end end
    return true
  end

  -- the tab: our custom antique-bronze & obsidian swap tab on end, inside each plate's outer edge, centred on it;
  -- clear of the chevron, the text and the icon; on every slot round the hero and every list row
  local TAB_TEX = "Interface\\AddOns\\FantasyForce\\Media\\CharSwapTab"
  check(PC.FLYOUT_TAB == TAB_TEX, "C.FLYOUT_TAB points to CharSwapTab")
  for key, w in pairs(PC.aroundView.slots) do
    local tab = w.swapTab
    check(tab and visible(tab), key .. ": a tab")
    check(tab.icon._texture == TAB_TEX, key .. ": custom antique-bronze CharSwapTab art on icon")
    check(tab.lit and tab.lit._texture == TAB_TEX and tab.lit._blend == "ADD", key .. ": CharSwapTab ADD highlight bound on lit")
    local wantWay = w.outer == "LEFT" and "left" or "right"
    check(tab.way == wantWay and sameCoord(tab.icon._texCoord, PC.TAB_COORDS[wantWay]) and sameCoord(tab.lit._texCoord, PC.TAB_LIT[wantWay]),
      key .. ": closed tab points outward (" .. wantWay .. ")")
    check(math.abs(tab.icon:GetAlpha() - PC.TAB_REST_ALPHA) < 1e-3, key .. ": subtle resting alpha")
    local tr, pr = rect(tab), rect(w)
    check(tr.h > tr.w * 2, key .. ": on end, as side tabs: " .. tr.w .. " x " .. tr.h)
    local leftSide = w.data and select(1, mid(w.icon)) > select(1, mid(w))
    local gap = leftSide and (tr.l - pr.l) or (pr.r - tr.r)
    check(gap >= 3 and gap <= 6, key .. ": inside the plate's outer edge: " .. gap)
    check(math.abs(select(2, mid(tab)) - select(2, mid(w))) < 1, key .. ": centred on it")
    check((not visible(w.chevron) or apart(tr, rect(w.chevron))) and apart(tr, rect(w.icon)),
      key .. ": clear of the chevron and the icon")
    for _, fs in ipairs({ w.name, w.sub }) do
      if fs:GetText() ~= "" then
        local gl, gb, gw, gh = FakeGame.glyphs(P, fs)
        check(apart(tr, { l = gl - 2, b = gb, r = gl + gw + 2, t = gb + gh }), key .. ": clear of its text: " .. fs:GetText())
      end
    end
  end
  for _, r in ipairs(PC.gearView.rows) do
    check(r.swapTab and r.swapTab.icon._texture == TAB_TEX and r.swapTab.lit._texture == TAB_TEX and r.swapTab.lit._blend == "ADD",
      "the list rows bind CharSwapTab on icon and ADD lit")
    check(r.swapTab.way == "right" and sameCoord(r.swapTab.icon._texCoord, PC.TAB_COORDS.right) and sameCoord(r.swapTab.lit._texCoord, PC.TAB_LIT.right),
      "list row tab points right at rest")
  end
  -- hover raises alpha to 1.0, leave returns to resting alpha while closed
  local chestTab = slot("chest").swapTab
  chestTab._scripts.OnEnter(chestTab)
  check(math.abs(chestTab.icon:GetAlpha() - 1) < 1e-3, "hovered swap tab reaches full alpha")
  chestTab._scripts.OnLeave(chestTab)
  check(math.abs(chestTab.icon:GetAlpha() - PC.TAB_REST_ALPHA) < 1e-3, "unhovered closed tab returns to resting alpha")
  check(not visible(list()), "no list until asked")

  -- the chest: what's worn on top, then the bags' chest pieces this mage wears, best first; not the warrior's plate,
  -- nor anything else in the bags
  local n0 = #P.modelCalls
  check(open("chest") == "Robe of the Archmage 62 Worn | Bloodvine Vest 65 up | Embroidered Robe 52 down",
    "the chest's list: " .. rows())
  check(visible(list()) and list().from == slot("chest"), "open, from the chest")
  check(chestTab.way == "right" and sameCoord(chestTab.icon._texCoord, PC.TAB_COORDS.right) and sameCoord(chestTab.lit._texCoord, PC.TAB_LIT.right)
    and math.abs(chestTab.icon:GetAlpha() - 1) < 1e-3, "left-column chest tab flips inward (right) and lifts to full alpha when open")
  local lr, cr = rect(list()), rect(slot("chest"))
  check(lr.t <= cr.b and lr.t >= cr.b - 6 and math.abs(lr.l - cr.l) < 1, "dropped from the plate, its outer edge in line")
  -- each row: its icon, its name in its rarity's colour in the bold item font, inside the row
  local vest = rowOf("Bloodvine Vest")
  check(vest.icon._texture == (SW[19682].icon or 134400), "its icon")
  local q = FakeGame.QUALITY_COLORS[3]
  local nr, ng, nb = vest.name:GetTextColor()
  check(math.abs(nr - q.r) < 0.25 and math.abs(ng - q.g) < 0.25 and math.abs(nb - q.b) < 0.25, "its rarity's colour")
  check(P.measureFont(vest.name):find("CharItemBold", 1, true), "the bold item font: " .. P.measureFont(vest.name))
  for _, r in ipairs(list().rows) do
    if r:IsVisible() then
      local gl, gb, gw = FakeGame.glyphs(P, r.name)
      local rr = rect(r)
      check(gl >= rr.l and gl + gw <= rect(r.level).l, "the name in its box: " .. plain(r.name:GetText()))
    end
  end
  check(vest.arrow.way == "up" and rowOf("Embroidered Robe").arrow.way == "down", "better up, worse down")
  -- the mouse on a row: the item's own tooltip, compared with what's worn
  local tt = P.env.GameTooltip
  vest._scripts.OnEnter(vest)
  check(visible(tt) and tt._owner == vest and tt._bagItem and tt._bagItem[1] == 0 and tt._bagItem[2] == 1 and tt._compared,
    "its tooltip, from the bag, with the game's compare")
  vest._scripts.OnLeave(vest)
  local wornRow = rowOf("Robe of the Archmage")
  wornRow._scripts.OnEnter(wornRow)
  check(visible(tt) and tt._text == "Robe of the Archmage" and not tt._bagItem, "the worn one's own tooltip")
  wornRow._scripts.OnLeave(wornRow)
  check(#P.modelCalls == n0, "opening it touches nothing of the model")

  -- rings: both ring slots list every ring in the bags, each against what it wears
  close()
  check(open("finger1") == "Dragonslayer's Signet 74 Worn | Band of Forced Concentration 75 up | Ring of Spell Power 66 down",
    "the first ring slot: " .. rows())
  check(open("finger2") == "Maiden's Circle 63 Worn | Band of Forced Concentration 75 up | Ring of Spell Power 66 up",
    "the other slot's tab switches the list: the second ring slot: " .. rows())
  check(list().from == slot("finger2"), "(from the second)")
  close()
  check(open("trinket1") == "Briarwood Reed 65 Worn | Talisman of Ephemeral Power 66 up", "a trinket: " .. rows())
  close()
  check(open("trinket2") == "Eye of the Beast 62 Worn | Talisman of Ephemeral Power 66 up", "the other trinket: " .. rows())
  close()
  -- the hands: two-handers and main-hand weapons in the main hand, a one-hander there too; the off hand only what a mage
  -- holds there (no one-hander: a mage doesn't wield two)
  check(open("mainhand") == "Rod of the Ogre Magi 62 Worn | Claw of Chromaggus 77 up | Staff of Dominance 71 up | Witchblade 61 down",
    "the main hand: " .. rows())
  close()
  check(open("offhand") == "Master Dragonslayer's Orb 83 up", "the off hand, nothing worn there: " .. rows())
  close()
  -- nothing in the bags fits: says so, under what's worn
  check(open("neck") == "Choker of Enlightenment 66 Worn", "the neck: " .. rows())
  check(visible(list().empty) and plain(list().empty:GetText()) == "Nothing in your bags fits", "nothing else fits")
  close()
  check(open("shirt") == "" and visible(list().empty), "nothing worn, nothing to wear: the line alone")

  -- closing: the tab again, Escape (the page stays), a click elsewhere; a click on the list keeps it
  FakeGame.click(P, slot("shirt").swapTab)
  check(not visible(list()), "the tab again closes it")
  open("chest")
  FakeGame.pressEscape(P)
  check(not visible(list()) and visible(PC.frame), "Escape closes it, the page stays")
  open("chest")
  at(mid(list()))
  P.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  check(visible(list()), "a click on it keeps it")
  at(mid(slot("legs")))
  P.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  check(not visible(list()), "a click elsewhere closes it")
  P.opts.cursor = nil
  -- the keyboard never taken: no key script on it or its tabs
  for _, f in ipairs({ list(), slot("chest").swapTab }) do
    check(not f._scripts.OnKeyDown and not f._scripts.OnKeyUp and not f._scripts.OnChar and not f:IsKeyboardEnabled(),
      "no key taken")
  end

  -- a click puts it on, in that very slot: the chest
  open("chest")
  local n1 = #P.modelCalls
  FakeGame.click(P, rowOf("Bloodvine Vest"))
  check(not visible(list()), "the list closes")
  run(1)
  check(worn(5) == 19682 and P.opts.bags[0][1].id == 14152, "the vest on, the robe in its bag slot")
  check(plain(slot("chest").name:GetText()) == "Bloodvine Vest", "the slot shows it")
  check(#modelCalls(P, n1, LOADS) == 1, "the model set once: " .. table.concat(modelCalls(P, n1, LOADS), ","))
  check(#P.errors == 0 and not P.env.GetCursorInfo(), "nothing held, no error")
  -- the second ring slot's list puts a ring on the second ring slot, the first untouched
  open("finger2")
  FakeGame.click(P, rowOf("Band of Forced Concentration"))
  run(1)
  check(worn(12) == 19403 and worn(11) == 18406, "the band on the second ring slot, the first as it was")
  -- a one-hander in the main hand from its list; a two-hander back over it
  open("mainhand")
  FakeGame.click(P, rowOf("Claw of Chromaggus"))
  run(1)
  check(worn(16) == 19347, "the main-hand weapon on")
  open("offhand")
  FakeGame.click(P, rowOf("Master Dragonslayer's Orb"))
  run(1)
  check(worn(17) == 19366, "the orb in the off hand")
  check(#P.errors == 0, "the game never refused: " .. table.concat(P.errors, "; "))

  -- in a fight: armour stays, one plain line says why, no error; weapons still change
  P.combat = true
  P.fire("PLAYER_REGEN_DISABLED")
  run(1)
  open("chest")
  FakeGame.click(P, rowOf("Robe of the Archmage") or rowOf("Embroidered Robe"))
  run(1)
  check(worn(5) == 19682 and not P.env.GetCursorInfo(), "the chest as it was, nothing held")
  check(visible(PC.noteView) and plain(PC.noteView.text:GetText()) == "Only weapons change in a fight.",
    "one plain line says why: " .. tostring(PC.noteView.text:GetText()))
  check(#P.errors == 0, "never the game's error")
  open("mainhand")
  FakeGame.click(P, rowOf("Staff of Dominance"))
  run(1)
  check(worn(16) == 18842 and worn(17) == nil, "a weapon changes in a fight (the two-hander takes the off hand)")
  P.combat = false
  P.fire("PLAYER_REGEN_ENABLED")

  -- the list view's rows: the same tab, the same list
  PC.setView("list")
  local row
  for _, r in ipairs(PC.gearView.rows) do if r.data.key == "finger1" then row = r end end
  check(row.swapTab.way == "right" and sameCoord(row.swapTab.icon._texCoord, PC.TAB_COORDS.right), "list row closed tab points right")
  FakeGame.click(P, row.swapTab)
  check(visible(list()) and list().from == row and rows():find("^Dragonslayer's Signet 74 Worn"), "from a list row: " .. rows())
  check(row.swapTab.way == "left" and sameCoord(row.swapTab.icon._texCoord, PC.TAB_COORDS.left) and sameCoord(row.swapTab.lit._texCoord, PC.TAB_LIT.left)
    and math.abs(row.swapTab.icon:GetAlpha() - 1) < 1e-3, "list row open tab flips inward (left) at full alpha")
  local rr, rw = rect(row.swapTab), rect(row)
  check(rw.r - rr.r >= 2 and rw.r - rr.r <= 6 and apart(rr, rect(row.chevron)) and apart(rr, rect(row.level)),
    "at the row's end, clear of its chevron and level")
  PC.setView("around")
  check(not visible(list()), "a view switch closes it")
  check(row.swapTab.way == "right" and sameCoord(row.swapTab.icon._texCoord, PC.TAB_COORDS.right)
    and math.abs(row.swapTab.icon:GetAlpha() - PC.TAB_REST_ALPHA) < 1e-3, "closing returns list row tab to outward right at resting alpha")
  -- right-column hero slot flip check (open -> left, close -> right)
  open("finger1")
  local f1Tab = slot("finger1").swapTab
  check(f1Tab.way == "left" and sameCoord(f1Tab.icon._texCoord, PC.TAB_COORDS.left) and sameCoord(f1Tab.lit._texCoord, PC.TAB_LIT.left),
    "right-column finger1 tab flips inward (left) when open")
  close()
  check(f1Tab.way == "right" and sameCoord(f1Tab.icon._texCoord, PC.TAB_COORDS.right)
    and math.abs(f1Tab.icon:GetAlpha() - PC.TAB_REST_ALPHA) < 1e-3, "right-column finger1 tab flips back outward (right) when closed")

  check(#FakeGame.tainted(P) == 0, "nothing of the game's written: " .. table.concat(FakeGame.tainted(P), "; "))
  check(#P.hooks == hooks, "no hook on anything of the game's")
end

-- ------------------------------------------------------ the tip lets go fast --
-- The Director, 17 Dec (game build 13): "if we pull far away from the enchant area fast we should hide and relight the
-- main panel faster." The mouse moved a frame at a time (60 a second) along paths, entering and leaving the chevrons
-- and the tip as it goes. Pulled away from the chevron and the tip fast, or far, the tip goes and the page is lit
-- again within 0.1 s; a slow drift, or a way toward the tip, keeps it; a kept one stays; from one chevron to another the
-- tip moves over, the page dim all the way.
do
  local T = mk("Azujin Flicker", "MAGE")
  local TC = T.ns.char
  TC.setView("around")
  T.slash("char")
  run(0.5)
  local f, tip, scrim = T.env.FantasyForceCharPanel, TC.tipView, TC.scrim
  local FRAME = 1 / 60
  local mx, my = -1000, -1000
  T.opts.cursor = function() return mx, my end
  local function rectOf(fr) local l, b, w, h = FakeGame.rect(T, fr) return { l = l, b = b, r = l + w, t = b + h } end
  local function inside(r, x, y) return x >= r.l and x <= r.r and y >= r.b and y <= r.t end
  local function mid(fr) local r = rectOf(fr) return (r.l + r.r) / 2, (r.b + r.t) / 2 end
  local function gap(r, x, y)
    local dx = x < r.l and r.l - x or x > r.r and x - r.r or 0
    local dy = y < r.b and r.b - y or y > r.t and y - r.t or 0
    return math.sqrt(dx * dx + dy * dy)
  end
  local chevrons = {}
  for _, w in pairs(TC.aroundView.slots) do if visible(w.chevron) then chevrons[#chevrons + 1] = w end end
  -- the tip or the chevron under the mouse (the tip above), told it's entered and left as the mouse goes
  local under
  local function hit()
    if visible(tip) and inside(rectOf(tip), mx, my) then return tip end
    for _, w in ipairs(chevrons) do if inside(rectOf(w.chevron), mx, my) then return w.chevron end end
  end
  local function moved()
    local now2 = hit()
    if now2 == under then return end
    if under then under._scripts.OnLeave(under) end
    under = now2
    if under then under._scripts.OnEnter(under) end
  end
  local function frame()
    run(FRAME)
    FakeGame.update(T, FRAME)
  end
  local function settle(sec) for _ = 1, math.floor(sec / FRAME + 0.5) do frame() end end
  -- the mouse from where it is to (x, y) at speed units a second, a frame at a time; each(t) after every frame
  local function glide(x, y, speed, each)
    local sx, sy = mx, my
    local n = math.max(1, math.ceil(math.sqrt((x - sx) ^ 2 + (y - sy) ^ 2) / speed / FRAME))
    for i = 1, n do
      mx, my = sx + (x - sx) * i / n, sy + (y - sy) * i / n
      moved()
      frame()
      if each then each(i * FRAME) end
    end
  end
  -- the mouse on a chevron, its tip open and the page dim
  local function hover(w)
    mx, my = -1000, -1000
    moved()
    TC.hideTip(true)
    settle(0.3)
    mx, my = mid(w.chevron)
    moved()
    settle(0.3)
    check(visible(tip) and TC.tipRow == w and scrim:GetAlpha() == 1, "(" .. w.data.key .. "'s tip open, the page dim)")
    return mx, my
  end
  local wrist = TC.aroundView.slots.wrist
  local fl = rectOf(f).l
  local cx, cy = hover(wrist)
  check(rectOf(tip).l > cx, "(the tip opens right of the bracers' chevron; left is away from it)")

  -- pulled away fast: gone within 0.1 s, the page lit again
  local gone, lit
  glide(fl - 300, cy, 1500, function(t)
    if not gone and not visible(tip) then gone = t end
    if not lit and not visible(scrim) then lit = t end
  end)
  check(gone and gone <= 0.1 + 1e-6, "pulled away fast: the tip goes within 0.1 s: " .. tostring(gone))
  check(lit and lit <= 0.1 + 1e-6, "and the page is lit again within 0.1 s: " .. tostring(lit))

  -- pulled away slowly, but far: once it's TIP_FAR past both, gone within 0.1 s; till then it waits
  hover(wrist)
  local tR, cR = rectOf(tip), rectOf(wrist.chevron)
  local far, gone2, lit2
  glide(fl - 300, cy, 400, function(t)
    if not far and math.min(gap(tR, mx, my), gap(cR, mx, my)) > TC.TIP_FAR then far = t end
    if not far then check(visible(tip), "a slow pull, still near: the tip waits") end
    if not gone2 and not visible(tip) then gone2 = t end
    if not lit2 and not visible(scrim) then lit2 = t end
  end)
  check(far and gone2 and gone2 - far <= 0.1 + 1e-6, "pulled far: gone within 0.1 s of being far: " .. tostring(gone2) .. " " .. tostring(far))
  check(lit2 and lit2 - far <= 0.1 + 1e-6, "the page lit within 0.1 s of it: " .. tostring(lit2))
  check(TC.TIP_FAR >= 50 and TC.TIP_FAR <= 70, "(the margin about 60: " .. TC.TIP_FAR .. ")")

  -- a slow drift away, still near: the moment's grace as before, then it goes
  hover(wrist)
  glide(cx - 30, cy, 100, function() check(visible(tip) and scrim:GetAlpha() == 1, "a slow drift away, still near: it waits") end)
  settle(1)
  check(not visible(tip), "then goes after its moment, as before")

  -- a slow way to the tip (off the chevron's right side, along beside the tip's top, then into it): it stays
  hover(wrist)
  tR = rectOf(tip)
  local cr = rectOf(wrist.chevron).r
  glide(cr + 1, cy + 1, 150)
  glide(tR.l + 100, cy + 1, 150, function() check(visible(tip) and scrim:GetAlpha() == 1, "drifting slowly toward the tip: it stays") end)
  -- (the tip below the pointer, or above it where it would run off the screen's foot)
  glide(tR.l + 100, tR.b > cy and tR.b + 20 or tR.t - 20, 150, function() check(visible(tip), "and on into it") end)
  check(under == tip, "(on the tip)")
  settle(2)
  check(visible(tip) and scrim:GetAlpha() == 1, "on it, it stays, the page dim")

  -- kept (a click): a fast pull far away leaves it, the page dim; Escape closes it
  hover(wrist)
  FakeGame.click(T, wrist.chevron)
  check(TC.tipPinned == wrist, "(kept)")
  glide(fl - 300, cy, 1500, function() check(visible(tip) and scrim:GetAlpha() == 1, "kept: a fast pull away leaves it up") end)
  settle(1)
  check(visible(tip) and visible(tip.close), "still up, with its X")
  FakeGame.pressEscape(T)
  settle(0.3)
  check(not visible(tip) and not visible(scrim), "Escape closes it, the page lit")

  -- from one chevron to another, fast or not, close by or across a gap: the tip moves over, the page dim all the way
  local function above(a)
    local ax, ay = mid(a.chevron)
    local best, bd
    for _, w in ipairs(chevrons) do
      local x2, y2 = mid(w.chevron)
      if w ~= a and math.abs(x2 - ax) < 4 and y2 > ay and (not bd or y2 - ay < bd) then best, bd = w, y2 - ay end
    end
    return best, bd
  end
  local adj
  for _, w in ipairs(chevrons) do
    local b, d = above(w)
    if b and (not adj or d < adj.d) then adj = { a = w, b = b, d = d } end
  end
  local up, upD = above(wrist)
  check(adj and adj.d <= 70, "(two chevrons one over the other: " .. tostring(adj and adj.d) .. ")")
  check(up and upD > 100, "(the bracers' and the next chevron up, a gap between: " .. tostring(upD) .. ")")
  for _, pr in ipairs({ adj, { a = wrist, b = up } }) do
    for _, speed in ipairs({ 1500, 600 }) do
      hover(pr.a)
      local low = 1
      local bx, by = mid(pr.b.chevron)
      glide(bx, by, speed, function() low = math.min(low, visible(scrim) and scrim:GetAlpha() or 0) end)
      settle(0.4)
      local what = pr.a.data.key .. " to " .. pr.b.data.key .. " at " .. speed
      check(visible(tip) and TC.tipRow == pr.b, "chevron to chevron, the tip moves over: " .. what)
      check(low >= 0.999 and scrim:GetAlpha() >= 0.999, "the page dim all the way, no flicker: " .. what .. ": " .. low)
    end
  end
  mx, my = -1000, -1000
  moved()
  TC.hideTip(true)
  T.opts.cursor = nil
  T.slash("char")
  check(#FakeGame.tainted(T) == 0, "nothing of the game's written: " .. table.concat(FakeGame.tainted(T), "; "))
end

-- --------------------------------------------------------------- durability --
-- The Director, 17 Dec (game build 13): "can we show a condensed durability information somewhere on the character
-- page?" A fourth figure on the hero's card: the lowest worn item's percent, plain while all's well, the game's yellow
-- at its warning (5 points or fewer left), its red when one is broken, in the figures' one font and size, inside its
-- frame; its hover each item's, lowest first, with the repair cost at a merchant who repairs. A worn or broken item's
-- slot edged in the colour, a broken one's icon red as the game's own. Read only when the game says durability changed
-- (or what's worn did), never on a redraw or a frame.
do
  local DURA = { [1] = { 60, 60 }, [3] = { 50, 50 }, [5] = { 100, 100 }, [6] = { 30, 30 }, [7] = { 65, 65 },
    [8] = { 40, 40 }, [9] = { 35, 35 }, [10] = { 30, 30 }, [16] = { 100, 100 }, [18] = { 55, 55 } }
  local function fresh() local t = {} for k, v in pairs(DURA) do t[k] = { v[1], v[2] } end return t end
  local gear = {}
  for k, v in pairs(GEAR) do gear[k] = { v[1], v[2] } end
  local D = mk("Kettle Mender", "MAGE", { measure = FakeGame.sizedMeasure, durability = fresh(), equipped = gear })
  local DC = D.ns.char
  DC.setView("around")
  D.slash("char")
  run(0.5)
  local f, hero = D.env.FantasyForceCharPanel, DC.hero
  local fig = hero.dura
  local function near(c, w) return c and math.abs(c[1] - w[1]) < 0.01 and math.abs(c[2] - w[2]) < 0.01 and math.abs(c[3] - w[3]) < 0.01 end
  local function lin(v) return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
  local function lum(c) return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3]) end
  local function reads(c) local a, b = lum(c), lum(DC.INK.well) return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05) end
  local YELLOW, RED = { 1, 0.82, 0.18 }, { 0.93, 0.07, 0.07 }
  local function value() return plain(fig.value:GetText()) end
  -- a slot's look: "yellow", "red" (its edge), "broken" (its icon red too) or "" (as ever)
  local function wear(w)
    local v, i = w.border._vertex, w.icon._vertex
    local red = i and i[1] > 0.85 and i[2] < 0.05 and i[3] < 0.05
    if near(v, RED) then return red and "broken" or "red" end
    if near(v, YELLOW) then return "yellow" end
    if red then return "icon red" end
    return ""
  end
  local function allWear()
    local out = {}
    for _, w in ipairs(DC.allSlots) do
      local s = w.data and wear(w) or ""
      if s ~= "" then out[#out + 1] = w.data.key .. " " .. s end
    end
    table.sort(out)
    return table.concat(out, ", ")
  end
  local function inside(view)
    DC.setView(view)
    run(0.3)
    local bad = overflows(D, hero, true)
    check(#bad == 0, view .. ": every figure's text in its frame: " .. table.concat(bad, "; "))
    bad = tangents(D, hero)
    check(#bad == 0, view .. ": clear of its edge: " .. table.concat(bad, "; "))
    local gl, _, gw = FakeGame.glyphs(D, fig.label)
    local l, _, w = FakeGame.rect(D, fig)
    check(gl >= l + DC.FIG_IN - 0.5 and gl + gw <= l + w - DC.FIG_IN + 0.5, view .. ": \"durability\" inside its frame's margin")
  end

  -- all whole: 100%, plain; the four figures side by side, one font and size; no slot marked
  check(visible(fig) and value() == "100%" and plain(fig.label:GetText()) == "durability", "all whole: 100% durability: " .. value())
  check(near(fig.value._color, DC.INK.text), "in the page's plain text colour while all's well")
  local shown, left = 0, nil
  for i, fg in ipairs(hero.figs) do
    if visible(fg) then
      shown = shown + 1
      local fl2, _, fw2 = FakeGame.rect(D, fg)
      check(not left or fl2 >= left, "the figures side by side (" .. i .. ")")
      left = fl2 + fw2
    end
  end
  check(shown == 4, "health, mana, item level and durability: " .. shown)
  local vf, lf = D.measureFont(fig.value), D.measureFont(fig.label)
  check(vf:find("CharItemBold", 1, true) and vf == D.measureFont(hero.figs[1].value) and vf == D.measureFont(hero.figs[3].value),
    "the bold item font, the size of its neighbours: " .. vf .. " / " .. D.measureFont(hero.figs[1].value))
  check(lf == D.measureFont(hero.figs[1].label) and lf:find("CharItemBold", 1, true), "its name too: " .. lf)
  check(allWear() == "", "no slot marked while all's well: " .. allWear())
  inside("around")
  inside("list")
  DC.setView("around")
  run(0.3)

  -- worn: the lowest's percent; plain till the game's warning, its yellow at it, the slot's edge yellow
  D.opts.durability[5] = { 46, 100 }
  D.fire("UPDATE_INVENTORY_DURABILITY")
  check(value() == "46%" and near(fig.value._color, DC.INK.text), "a worn robe: 46%, still plain: " .. value())
  check(allWear() == "", "and no slot marked: " .. allWear())
  D.opts.durability[10] = { 4, 30 }
  D.fire("UPDATE_INVENTORY_DURABILITY")
  local c = fig.value._color
  check(value() == "13%", "gloves with 4 of 30 left: 13%: " .. value())
  check(c[1] > 0.9 and c[2] > 0.7 and c[2] < 0.9 and c[3] < 0.4 and reads(c) >= 4.5, "in the game's yellow, readable: " .. table.concat(c, ", "))
  check(allWear() == "hands yellow, hands yellow", "the gloves' slot edged yellow, round the hero and in the list: " .. allWear())
  inside("around")
  DC.setView("around")

  -- broken: red, the slot's edge red and its icon as the game's own character window has it
  D.opts.durability[8] = { 0, 40 }
  D.fire("UPDATE_INVENTORY_DURABILITY")
  c = fig.value._color
  check(value() == "0%", "broken boots: 0%: " .. value())
  check(c[1] > 0.8 and c[2] < 0.4 and c[3] < 0.4 and reads(c) >= 4.5, "in the game's red, readable: " .. table.concat(c, ", "))
  check(allWear() == "feet broken, feet broken, hands yellow, hands yellow", "the boots red, the gloves yellow: " .. allWear())

  -- its hover: each item lowest first, its percent in its colour; no repair cost away from a merchant
  local tt = D.tooltip
  fig._scripts.OnEnter(fig)
  check(tt._shown and tt._owner == fig and plain(tt._text) == "Durability", "its hover")
  local lines = {}
  for i = 1, #tt._lines do
    local d = tt._doubles[i]
    if d then lines[#lines + 1] = d end
  end
  local order = {}
  for _, d in ipairs(lines) do order[#order + 1] = d.left .. " " .. d.right end
  check(#lines == 10 and order[1] == "Magister's Boots 0%" and order[2] == "Magister's Gloves 13%" and order[3] == "Robe of the Archmage 46%"
    and order[4] == "Magister's Crown 100%" and order[10] == "Bonecreeper Stylus 100%", "every worn item, lowest first: " .. table.concat(order, "; "))
  -- each percent in its colour, readable on the game's tooltip
  local function onTip(c2) local a, b = lum(c2), lum(DC.GAME_TIP_BG) return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05) end
  local r1, y2, w3 = lines[1].rightColor, lines[2].rightColor, lines[3].rightColor
  check(r1[1] > 0.8 and r1[2] < 0.45 and r1[3] < 0.45 and onTip(r1) >= 4.5, "broken in the game's red: " .. table.concat(r1, ", ") .. " " .. onTip(r1))
  check(y2[1] > 0.9 and y2[2] > 0.7 and y2[3] < 0.45 and onTip(y2) >= 4.5, "worn in its yellow: " .. table.concat(y2, ", "))
  check(near(w3, DC.INK.text), "whole in plain text")
  check(not table.concat(tt._lines, "\n"):find("Repair", 1, true), "no merchant: no repair cost")
  fig._scripts.OnLeave(fig)
  -- at a merchant who repairs: what it all costs; at one who doesn't, or gone, nothing
  D.opts.repairCost = 123456
  D.fire("MERCHANT_SHOW")
  fig._scripts.OnEnter(fig)
  local last = tt._doubles[#tt._lines]
  check(last and last.left == "Repair all" and last.right:find("^12|T") and last.right:find("UI-GoldIcon", 1, true),
    "at a merchant: Repair all, its cost: " .. tostring(last and last.right))
  -- repaired while it's up: read on the game's word, the hover again
  D.opts.durability = fresh()
  D.opts.repairCost = 0
  D.fire("UPDATE_INVENTORY_DURABILITY")
  check(tt._owner == fig and tt._doubles[1].right == "100%" and not table.concat(tt._lines, "\n"):find("Repair", 1, true),
    "repaired: the hover says so at once, no cost left")
  check(value() == "100%" and allWear() == "", "the figure and the slots as ever")
  fig._scripts.OnLeave(fig)
  D.opts.durability[8] = { 0, 40 }
  D.opts.repairCost = 5000
  D.opts.merchantRepairs = false
  D.fire("UPDATE_INVENTORY_DURABILITY")
  fig._scripts.OnEnter(fig)
  check(not table.concat(tt._lines, "\n"):find("Repair", 1, true), "a merchant who doesn't repair: no cost")
  fig._scripts.OnLeave(fig)
  D.opts.merchantRepairs = nil
  D.fire("MERCHANT_CLOSED")
  fig._scripts.OnEnter(fig)
  check(not table.concat(tt._lines, "\n"):find("Repair", 1, true), "the merchant gone: no cost")
  fig._scripts.OnLeave(fig)

  -- read on the game's word only: never on a redraw or a frame
  D.opts.durability = fresh()
  D.fire("UPDATE_INVENTORY_DURABILITY")
  local n = D.duraReads
  DC.refresh()
  DC.refresh()
  for _ = 1, 30 do FakeGame.update(D, 0.03) end
  D.fire("UNIT_STATS", "player")
  run(1)
  check(D.duraReads == n, "never read on a redraw or a frame: " .. (D.duraReads - n))
  D.opts.durability[5] = { 20, 100 }
  DC.refresh()
  check(value() == "100%", "a change the game hasn't told of isn't seen")
  D.fire("UPDATE_INVENTORY_DURABILITY")
  check(D.duraReads > n and value() == "20%", "the game's word: read at once: " .. value())
  -- what's worn changes: read once at the redraw
  n = D.duraReads
  D.opts.equipped[5] = nil
  D.fire("PLAYER_EQUIPMENT_CHANGED")
  run(1)
  check(value() == "100%" and D.duraReads > n, "the robe off: read again: " .. value())
  n = D.duraReads
  run(1)
  DC.refresh()
  check(D.duraReads == n, "once")
  -- closed: the game's word kept for when it opens
  D.slash("char")
  check(not visible(f), "(closed)")
  D.opts.durability[7] = { 13, 65 }
  D.fire("UPDATE_INVENTORY_DURABILITY")
  check(D.duraReads == n, "closed: not read")
  D.slash("char")
  run(0.5)
  check(value() == "20%" and D.duraReads > n, "read as it opens: " .. value())
  n = D.duraReads
  D.slash("char")
  D.slash("char")
  run(0.5)
  check(D.duraReads == n, "opened again with nothing new: not read")

  -- nothing worn with durability: no figure, the other three share the row
  D.opts.durability = {}
  D.fire("UPDATE_INVENTORY_DURABILITY")
  check(not visible(fig), "nothing with durability: no figure")
  shown = 0
  local hl, _, hw = FakeGame.rect(D, hero)
  local right = 0
  for _, fg in ipairs(hero.figs) do
    if visible(fg) then
      shown = shown + 1
      local fl2, _, fw2 = FakeGame.rect(D, fg)
      right = math.max(right, fl2 + fw2)
    end
  end
  check(shown == 3 and math.abs(right - (hl + hw - DC.HERO_PAD)) <= 3, "the other three across the row: " .. shown .. " " .. right .. " " .. (hl + hw))
  check(allWear() == "", "no slot marked")
  D.slash("char")
  check(#FakeGame.tainted(D) == 0, "nothing of the game's written: " .. table.concat(FakeGame.tainted(D), "; "))
end

-- ------------------------------------------------------- Escape closes the panel --
-- The Director, 18 Dec: "ESC should close our character panel." On Forever (gamepad client, ActionButtonUseKeyDown on),
-- Escape fires on key-down as well as release, never writes UISpecialFrames, closes popups first (without double-firing
-- on a press+release), re-binds after combat, and leaves no stray override bindings.
do
  for _, pad in ipairs({ true, false }) do
    local tag = pad and "Forever" or "standard"
    local E = mk("Kettle Escaper", "MAGE", { gamepad = pad, equipped = GEAR, sets = {
      { id = 0, name = "Raid", icon = 134400, items = { [1] = 16686 } } },
      bags = { [0] = { { id = 22267, count = 1 } } },
      items = { [22267] = { name = "Spellweaver's Turban", quality = 3, ilvl = 63, slot = "INVTYPE_HEAD",
        icon = "Interface\\Icons\\INV_Helmet_29" } } })
    local EC = E.ns.char
    local uiBefore = #E.env.UISpecialFrames

    -- /ff char, key-down Escape (Forever's ActionButtonUseKeyDown / key-down click)
    E.slash("char")
    local f = E.env.FantasyForceCharPanel
    check(visible(f), tag .. ": /ff char opens")
    check(E.keyCommand("ESCAPE") == "CLICK " .. f:GetName() .. "Escape:LeftButton", tag .. ": Escape bound to CharPanel")
    check(FakeGame.pressEscape(E, "down") and not visible(f), tag .. ": Escape key-down closes CharPanel")
    check(E.keyCommand("ESCAPE") == nil, tag .. ": no stray Escape override after close")
    check(#E.env.UISpecialFrames == uiBefore, tag .. ": never added to UISpecialFrames")

    -- opening via key binding (C key / FantasyForce_ToggleCharPanel) and closing via full press+release and release-only
    E.env.FantasyForce_ToggleCharPanel()
    check(visible(f), tag .. ": key binding opens")
    check(FakeGame.pressEscape(E) and not visible(f), tag .. ": Escape press+release closes")
    check(E.keyCommand("ESCAPE") == nil, tag .. ": override cleared after press+release")
    E.env.FantasyForce_ToggleCharPanel()
    check(visible(f), tag .. ": key binding opens again")
    check(FakeGame.pressEscape(E, "up") and not visible(f), tag .. ": Escape release-only still closes")

    -- popups close first, never double-firing on a single press+release: swap list, pose picker, pinned tip, set card
    E.slash("char")
    local head
    for _, w in ipairs(EC.allSlots) do if w.data and w.data.key == "head" and w:IsShown() then head = w break end end
    check(head, tag .. ": head slot")
    EC.openSwap(head)
    check(visible(EC.swapView), tag .. ": swap list open")
    check(FakeGame.pressEscape(E) and not visible(EC.swapView) and visible(f), tag .. ": 1st Escape closes swap list, panel stays")
    check(FakeGame.pressEscape(E) and not visible(f), tag .. ": 2nd Escape closes panel")

    E.slash("char")
    EC.openPicker()
    check(visible(EC.picker), tag .. ": pose picker open")
    check(FakeGame.pressEscape(E) and (not visible(EC.picker) or EC.picker.closing) and visible(f),
      tag .. ": 1st Escape closes pose picker, panel stays")
    for _ = 1, 12 do FakeGame.update(E, 0.05) end
    check(FakeGame.pressEscape(E) and not visible(f), tag .. ": 2nd Escape closes panel after picker")

    E.slash("char")
    local hands
    for _, w in ipairs(EC.allSlots) do if w.data and w.data.key == "hands" and w:IsShown() then hands = w break end end
    FakeGame.click(E, hands.chevron)
    check(visible(EC.tipView), tag .. ": pinned tip open")
    check(FakeGame.pressEscape(E) and not visible(EC.tipView) and visible(f), tag .. ": 1st Escape closes tip, panel stays")
    check(FakeGame.pressEscape(E) and not visible(f), tag .. ": 2nd Escape closes panel after tip")

    -- equipment set card (when name box is NOT focused): 1st Escape closes card, 2nd closes panel
    E.slash("char")
    FakeGame.click(E, EC.columnButton("sets"))
    FakeGame.click(E, EC.setsSheet.newRow)
    local card = EC.setsSheet.card
    check(visible(card), tag .. ": set card open")
    card.name:ClearFocus()
    check(FakeGame.pressEscape(E) and not visible(card) and visible(f), tag .. ": 1st Escape closes set card, panel stays")
    check(FakeGame.pressEscape(E) and not visible(f), tag .. ": 2nd Escape closes panel after set card")
    FakeGame.click(E, EC.columnButton("stats"))

    -- combat: opened mid-fight -> combat ends -> Escape binds and closes it; closed mid-fight -> combat ends -> stays clear
    E.fire("PLAYER_REGEN_DISABLED")
    E.combat = true
    E.slash("char")
    check(visible(f) and E.keyCommand("ESCAPE") == nil, tag .. ": opened in combat: no Escape override yet")
    E.combat = false
    E.fire("PLAYER_REGEN_ENABLED")
    check(E.keyCommand("ESCAPE") == "CLICK " .. f:GetName() .. "Escape:LeftButton", tag .. ": combat over: Escape re-bound")
    check(FakeGame.pressEscape(E, "down") and not visible(f) and E.keyCommand("ESCAPE") == nil, tag .. ": closes after combat")

    E.slash("char")
    E.fire("PLAYER_REGEN_DISABLED")
    E.combat = true
    f:Hide()
    E.combat = false
    E.fire("PLAYER_REGEN_ENABLED")
    check(E.keyCommand("ESCAPE") == nil, tag .. ": closed in combat: stays unbound after combat")

    -- Hero View: key-down Escape returns to CharPanel, matching key-up does NOT close restored CharPanel, next Escape closes it
    E.slash("char")
    EC.heroView(true)
    check(EC.hv.on and not visible(f), tag .. ": Hero View on")
    check(FakeGame.pressEscape(E, "down") and not EC.hv.on and visible(f), tag .. ": Hero View exits on key-down Escape")
    check(FakeGame.pressEscape(E, "up") and visible(f), tag .. ": matching key-up does not close restored CharPanel")
    check(FakeGame.pressEscape(E, "down") and not visible(f) and E.keyCommand("ESCAPE") == nil,
      tag .. ": next Escape closes restored CharPanel")
    check(#FakeGame.tainted(E) == 0, tag .. ": nothing tainted: " .. table.concat(FakeGame.tainted(E), "; "))
  end
end

-- -------------------------------------------------- spell power school tooltip --
-- Hovering Spell Power (in Best stats, in Also counts, and on the All stats sheet) shows all six spell schools
-- (Arcane, Fire, Frost, Holy, Nature, Shadow) with whole numbers consistent with the headline value, highlighting
-- any school above the lowest in crisp green.
do
  local function visible(f) return f and f:IsVisible() and true or false end
  local function lin(v) return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
  local function lum(c) return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3]) end
  local function contrast(a, b)
    local la, lb = lum(a), lum(b)
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
  end
  local function near(a, b)
    return a and b and math.abs(a[1] - b[1]) < 0.02 and math.abs(a[2] - b[2]) < 0.02 and math.abs(a[3] - b[3]) < 0.02
  end
  local function mid(c, f)
    local l, b, w, h = FakeGame.rect(c, f)
    return l + w / 2, b + h / 2
  end
  local function doubles(tt)
    local out = {}
    for i = 1, #tt._lines do if tt._doubles and tt._doubles[i] then out[#out + 1] = tt._doubles[i] end end
    return out
  end
  local function findStatRow(rows, name)
    for _, r in ipairs(rows or {}) do
      if r.name and visible(r.name) and plain(r.name:GetText()) == name then return r end
    end
  end

  -- 1. Best stats: a Mage with +40 Fire spell damage (Fire 276, other schools 236)
  local M = mk("Azujin Rimetusk", "MAGE", {
    talents = { 0, 31, 20 },
    stats = { int = 296, spi = 150, sta = 180, sp = 236, spSchools = { [3] = 276 }, spellCrit = 9.11, spellHit = 11, haste = 1 },
  })
  local MC = M.ns.char
  M.slash("char")
  run(0.3)

  check(type(MC.spellPowerSchools) == "function", "C.spellPowerSchools helper exists")
  local schools, lo, hi = MC.spellPowerSchools()
  check(#schools == 6 and lo == 236 and hi == 276, "six schools read with lo=236 hi=276: " .. tostring(#schools) .. " " .. tostring(lo) .. " " .. tostring(hi))
  local spRow = findStatRow(MC.statsView.rows, "Spell Power")
  check(spRow and spRow.value:GetText() == "276", "Spell Power headline shows highest school (276): " .. tostring(spRow and spRow.value:GetText()))
  check(spRow.hit and visible(spRow.hit) and spRow.hit:IsMouseEnabled(), "Spell Power row has a visible mouse-enabled hit frame")

  -- mouse over the Spell Power label hits spRow.hit
  local nx, ny = mid(M, spRow.name)
  check(FakeGame.mouseAt(M, nx, ny) == spRow.hit, "mouse on Spell Power name hits its hover frame")

  -- hover Best stats Spell Power row
  local tt = M.env.GameTooltip
  spRow.hit._scripts.OnEnter(spRow.hit)
  check(tt:IsShown() and tt._owner == spRow.hit, "hovering Spell Power shows GameTooltip owned by the row")
  check(tt._text == "Spell Power", "tooltip title is Spell Power: " .. tostring(tt._text))
  check(tt._lines[1] == "More damage from every spell", "tooltip includes Spell Power description: " .. tostring(tt._lines[1]))
  local dl = doubles(tt)
  check(#dl == 6, "six school rows in tooltip: " .. #dl)
  local expect = {
    { "Arcane", "+236", false }, { "Fire", "+276", true }, { "Frost", "+236", false },
    { "Holy", "+236", false }, { "Nature", "+236", false }, { "Shadow", "+236", false },
  }
  for i, e in ipairs(expect) do
    local d = dl[i]
    check(d.left == e[1] and d.right == e[2], "school " .. i .. ": expected " .. e[1] .. " " .. e[2] .. ", got " .. tostring(d.left) .. " " .. tostring(d.right))
    check(contrast(d.color, MC.GAME_TIP_BG) >= 4.5, e[1] .. " label contrast >= 4.5: " .. contrast(d.color, MC.GAME_TIP_BG))
    check(contrast(d.rightColor, MC.GAME_TIP_BG) >= 4.5, e[1] .. " value contrast >= 4.5: " .. contrast(d.rightColor, MC.GAME_TIP_BG))
    if e[3] then
      check(near(d.rightColor, { 0.2, 1, 0.2 }), e[1] .. " boosted value highlighted crisp green: " .. table.concat(d.rightColor, ", "))
    else
      check(near(d.rightColor, MC.INK.text), e[1] .. " base value in plain text: " .. table.concat(d.rightColor, ", "))
    end
  end
  spRow.hit._scripts.OnLeave(spRow.hit)
  check(not tt:IsShown(), "leaving Spell Power hides GameTooltip")

  -- hovering the Spell Power stat bar ALSO shows the 6-school breakdown, while its guide tick still shows its breakpoint
  local bar = spRow.bars[1]
  check(bar and visible(bar), "Mage Spell Power has its guide bar")
  bar._scripts.OnEnter(bar)
  check(tt:IsShown() and tt._text == "Spell Power" and #doubles(tt) == 6 and doubles(tt)[2].right == "+276",
    "hovering the Spell Power bar also shows the 6-school breakdown")
  bar._scripts.OnLeave(bar)
  check(not tt:IsShown(), "leaving the Spell Power bar hides GameTooltip")
  local tick
  for _, t in ipairs(bar.ticks) do if visible(t) then tick = t end end
  check(tick ~= nil, "Spell Power bar has a visible guide tick")
  tick._scripts.OnEnter(tick)
  check(tt:IsShown() and tt._text == "Pre-raid gear 377", "hovering the guide tick still shows the guide breakpoint: " .. tostring(tt._text))
  tick._scripts.OnLeave(tick)

  -- equal schools: none highlighted green
  M.opts.stats.spSchools = nil
  spRow.hit._scripts.OnEnter(spRow.hit)
  dl = doubles(tt)
  check(#dl == 6, "equal schools still show all 6 rows")
  for _, d in ipairs(dl) do
    check(d.right == "+236" and near(d.rightColor, MC.INK.text), d.left .. " equal school not green: " .. tostring(d.right))
  end
  spRow.hit._scripts.OnLeave(spRow.hit)

  -- secret values (combat): keeps last cached per-school values without erroring
  M.opts.stats.spSchools = { [3] = 276 }
  MC.spellPowerSchools(false)
  M.env.C_Secrets = { ShouldUnitStatsBeSecret = function() return true end }
  spRow.hit._scripts.OnEnter(spRow.hit)
  dl = doubles(tt)
  check(#dl == 6 and dl[2].left == "Fire" and dl[2].right == "+276", "in combat (hidden stats), last per-school values still show")
  spRow.hit._scripts.OnLeave(spRow.hit)
  M.env.C_Secrets = nil

  -- non-SP stat row does not hijack the mouse with a visible hit frame
  local critRow = findStatRow(MC.statsView.rows, "Crit")
  check(critRow and not visible(critRow.hit), "non-SP stat rows keep their hit frame hidden")
  check(#overflows(M, MC.statsView) == 0, "no text overflow in statsView")
  check(#FakeGame.tainted(M) == 0, "Mage SP hover: zero taint: " .. table.concat(FakeGame.tainted(M), "; "))

  -- 2. Also counts / Other (faded) stats: an Enhancement Shaman where Spell Power sits in st.also
  local S = mk("Thrallmar Earth", "SHAMAN", {
    talents = { 0, 31, 20 },
    stats = { str = 180, agi = 140, sta = 210, int = 160, spi = 120, sp = 110, spSchools = { [4] = 150 }, hit = 8, crit = 15, haste = 2 },
  })
  local SC = S.ns.char
  S.slash("char")
  run(0.3)
  check(SC.role() == "melee", "Enhancement shaman role is melee: " .. tostring(SC.role()))
  local alsoSp = findStatRow(SC.statsView.rows, "Spell Power")
  check(alsoSp and not visible(alsoSp.badge), "Enhancement shaman's Spell Power is in Also counts (unranked)")
  check(alsoSp.value:GetText() == "150", "Also counts Spell Power shows highest school (150): " .. tostring(alsoSp.value:GetText()))
  check(alsoSp.hit and visible(alsoSp.hit), "Also counts Spell Power has a visible hover frame")
  local stt = S.env.GameTooltip
  alsoSp.hit._scripts.OnEnter(alsoSp.hit)
  check(stt:IsShown() and stt._text == "Spell Power", "hovering Also counts Spell Power opens GameTooltip")
  local sdl = doubles(stt)
  check(#sdl == 6 and sdl[5].left == "Nature" and sdl[5].right == "+150" and near(sdl[5].rightColor, { 0.2, 1, 0.2 }),
    "Also counts Spell Power highlights boosted Nature (+150) in green")
  check(sdl[1].left == "Arcane" and sdl[1].right == "+110" and near(sdl[1].rightColor, SC.INK.text),
    "Also counts Spell Power shows base Arcane (+110) in plain text")
  alsoSp.hit._scripts.OnLeave(alsoSp.hit)
  check(not stt:IsShown(), "leaving Also counts Spell Power hides GameTooltip")
  check(#FakeGame.tainted(S) == 0, "Shaman Also counts SP hover: zero taint: " .. table.concat(FakeGame.tainted(S), "; "))

  -- 3. All stats sheet (CharSheet.lua): a Resto Druid healer where Spell Power appears under Modifiers
  local D2 = mk("Orla Leafwind", "DRUID", {
    talents = { 11, 0, 40 },
    stats = { str = 70, agi = 50, sta = 210, int = 260, spi = 240, armor = 1400, sp = 120, spSchools = { [7] = 165 }, heal = 610, mp5 = 42 },
  })
  local DC2 = D2.ns.char
  D2.slash("char")
  run(0.3)
  DC2.setStatsMode("all")
  local allSp = findStatRow(DC2.allStats.rows, "Spell Power")
  check(allSp and allSp.value:GetText() == "165", "All stats Spell Power shows 165: " .. tostring(allSp and allSp.value:GetText()))
  check(allSp.hit and visible(allSp.hit), "All stats Spell Power has a visible hover frame")
  local dtt = D2.env.GameTooltip
  allSp.hit._scripts.OnEnter(allSp.hit)
  check(dtt:IsShown() and dtt._text == "Spell Power", "hovering All stats Spell Power opens GameTooltip")
  local ddl = doubles(dtt)
  check(#ddl == 6 and ddl[1].left == "Arcane" and ddl[1].right == "+165" and near(ddl[1].rightColor, { 0.2, 1, 0.2 }),
    "All stats Spell Power highlights boosted Arcane (+165) in green")
  allSp.hit._scripts.OnLeave(allSp.hit)
  check(not dtt:IsShown(), "leaving All stats Spell Power hides GameTooltip")
  check(#FakeGame.tainted(D2) == 0, "Druid All stats SP hover: zero taint: " .. table.concat(FakeGame.tainted(D2), "; "))
end

-- ----------------------------------------------- equipped tooltips, no compare --
-- Hovering an already-equipped gear slot (Around view, List view, or the Swap list's Worn row) must never show a
-- duplicate "Equipped" comparison tooltip beside GameTooltip, even with alwaysCompareItems = 1, GameTooltip_OnUpdate,
-- or an async/hooked compare addon. Bag rows in the Swap list MUST keep their comparison tooltip. Zero taint.
do
  local acItems = {}
  for id, it in pairs(ITEMS) do acItems[id] = it end
  acItems[19682] = { name = "Bloodvine Vest", quality = 3, ilvl = 65, equip = "INVTYPE_CHEST" }
  local AC = mk("Nolta Compare", "MAGE", {
    alwaysCompare = true,
    items = acItems,
    bags = { [0] = { { id = 19682, count = 1 } } },
  })
  local ACC = AC.ns.char
  local tt = AC.env.GameTooltip
  local st1, st2 = AC.env.ShoppingTooltip1, AC.env.ShoppingTooltip2
  check(st1 and st2 and tt.shoppingTooltips and tt.shoppingTooltips[1] == st1, "(fake game models ShoppingTooltips)")
  AC.slash("char")

  -- a) Around view: hovering an equipped slot suppresses ShoppingTooltip1/2 immediately, on UpdateTooltip, and on ticks
  local chest = ACC.aroundView.slots.chest
  chest._scripts.OnEnter(chest)
  check(visible(tt) and tt:GetOwner() == chest and plain(tt._text) == "Robe of the Archmage",
    "Around view: hovering equipped chest shows GameTooltip")
  check(not visible(st1) and not visible(st2),
    "Around view: alwaysCompare must not show duplicate ShoppingTooltip1/2 on equipped slot")
  check(type(chest.UpdateTooltip) == "function", "Around view: equipped slot defines UpdateTooltip on our own frame")
  chest:UpdateTooltip()
  FakeGame.update(AC, 0.25)
  check(visible(tt) and not visible(st1) and not visible(st2),
    "Around view: ShoppingTooltip1/2 stay hidden after UpdateTooltip and OnUpdate")
  -- async/third-party compare pop caught by our read-only OnUpdate guard while C.frame is visible
  st1:Show()
  st2:Show()
  FakeGame.update(AC, 0.05)
  check(visible(tt) and not visible(st1) and not visible(st2),
    "Around view: async/hooked compare tooltips suppressed by guard")
  chest._scripts.OnLeave(chest)
  check(not visible(tt) and not visible(st1) and not visible(st2), "Around view: OnLeave hides tooltips")

  -- a2) List view: hovering an equipped gear row also suppresses ShoppingTooltip1/2
  ACC.setView("list")
  local chestRow
  for _, r in ipairs(ACC.gearView.rows) do
    if r.data and r.data.key == "chest" then chestRow = r break end
  end
  check(chestRow ~= nil, "(list view has chest row)")
  chestRow._scripts.OnEnter(chestRow)
  check(visible(tt) and tt:GetOwner() == chestRow and plain(tt._text) == "Robe of the Archmage",
    "List view: hovering equipped chest shows GameTooltip")
  check(not visible(st1) and not visible(st2),
    "List view: alwaysCompare must not show duplicate ShoppingTooltip1/2 on equipped row")
  chestRow:UpdateTooltip()
  FakeGame.update(AC, 0.25)
  check(visible(tt) and not visible(st1) and not visible(st2),
    "List view: ShoppingTooltip1/2 stay hidden after UpdateTooltip and OnUpdate")
  st1:Show()
  st2:Show()
  FakeGame.update(AC, 0.05)
  check(visible(tt) and not visible(st1) and not visible(st2),
    "List view: async/hooked compare tooltips suppressed by guard")
  chestRow._scripts.OnLeave(chestRow)

  -- b & c) Swap list: Worn row suppresses compare, Bag row KEEPS compare!
  ACC.setView("around")
  FakeGame.click(AC, chest.swapTab)
  local wornRow, bagRow
  for _, r in ipairs(ACC.swapView.rows) do
    if r:IsVisible() and r.data then
      if r.data.bag then bagRow = r else wornRow = r end
    end
  end
  check(wornRow and bagRow, "(swap list has both Worn and Bag rows)")

  -- b) Swap list Worn row
  wornRow._scripts.OnEnter(wornRow)
  check(visible(tt) and tt:GetOwner() == wornRow and plain(tt._text) == "Robe of the Archmage",
    "Swap Worn row: shows GameTooltip")
  check(not visible(st1) and not visible(st2),
    "Swap Worn row: suppresses ShoppingTooltip1/2")
  wornRow:UpdateTooltip()
  FakeGame.update(AC, 0.25)
  check(visible(tt) and not visible(st1) and not visible(st2),
    "Swap Worn row: stays hidden after UpdateTooltip and OnUpdate")
  st1:Show()
  st2:Show()
  FakeGame.update(AC, 0.05)
  check(visible(tt) and not visible(st1) and not visible(st2),
    "Swap Worn row: async/hooked compare tooltips suppressed by guard")

  -- c) Swap list Bag item row MUST keep ShoppingTooltip1 compare working
  bagRow._scripts.OnEnter(bagRow)
  check(visible(tt) and tt:GetOwner() == bagRow and tt._bagItem and plain(tt._text) == "Bloodvine Vest",
    "Swap Bag row: shows bag item GameTooltip")
  check(visible(st1) and tt._compared,
    "Swap Bag row: keeps ShoppingTooltip1 compare visible")
  if type(bagRow.UpdateTooltip) == "function" then bagRow:UpdateTooltip() end
  FakeGame.update(AC, 0.25)
  check(visible(tt) and visible(st1) and tt._compared,
    "Swap Bag row: guard never suppresses ShoppingTooltip1 for bag items")

  -- moving straight from Bag row to Worn row without OnLeave clears compare immediately
  wornRow._scripts.OnEnter(wornRow)
  check(visible(tt) and tt:GetOwner() == wornRow and not visible(st1) and not visible(st2),
    "Bag row -> Worn row: hides ShoppingTooltip1 immediately")
  wornRow._scripts.OnLeave(wornRow)
  check(not visible(tt) and not visible(st1) and not visible(st2), "Swap row OnLeave hides tooltips")

  -- d) zero Blizzard frame taint
  AC.slash("char")
  check(#FakeGame.tainted(AC) == 0, "no Blizzard frame taint: " .. table.concat(FakeGame.tainted(AC), "; "))
end

-- ------------------------------------------------------------ unified list row hover --
-- Gear List view rows and Swap list rows share the unified C.HOVER wash + 2 px left gold accent bar on HIGHLIGHT;
-- the 3D hero viewport remains completely hover-free (Director, 17 Dec).
do
  local HR = mk("Azujin Rimetusk", "MAGE", {
    bags = { [0] = { { id = 14152, count = 1 }, false } },
  })
  local HRC = HR.ns.char
  HR.slash("char")
  local H = HRC.HOVER
  check(type(H) == "table" and type(HRC.addRowHover) == "function", "CharPanel exposes shared C.HOVER and C.addRowHover")

  -- Gear List view rows
  HRC.setView("list")
  local gRow = HRC.gearView.rows[1]
  check(gRow and gRow.hover and gRow.hover._layer == "HIGHLIGHT" and gRow.hover._vertex and gRow.hover._vertex[4] >= 0.14,
    "Gear List row has unified HIGHLIGHT hover wash")
  check(gRow.hoverEdge and gRow.hoverEdge._layer == "HIGHLIGHT" and gRow.hoverEdge._w == H.edgeW
    and gRow.hoverEdge._vertex and gRow.hoverEdge._vertex[4] >= 0.85,
    "Gear List row has unified HIGHLIGHT 2px left gold accent bar")

  -- Swap list rows
  HRC.setView("around")
  local chestSlot = HRC.aroundView.slots.chest
  FakeGame.click(HR, chestSlot.swapTab)
  local sRow = HRC.swapView and HRC.swapView.rows and HRC.swapView.rows[1]
  check(sRow and sRow.hover and sRow.hover._layer == "HIGHLIGHT" and sRow.hover._vertex and sRow.hover._vertex[4] >= 0.14,
    "Swap list row has unified HIGHLIGHT hover wash")
  check(sRow.hoverEdge and sRow.hoverEdge._layer == "HIGHLIGHT" and sRow.hoverEdge._w == H.edgeW
    and sRow.hoverEdge._vertex and sRow.hoverEdge._vertex[4] >= 0.85,
    "Swap list row has unified HIGHLIGHT 2px left gold accent bar")
  HRC.closeSwap()

  -- 3D hero viewport stays hover-free
  check(HRC.box and not HRC.box.hover and not HRC.box.hoverEdge
    and HRC.model and not HRC.model.hover and not HRC.model.hoverEdge
    and not (HRC.model._scripts and HRC.model._scripts.OnEnter),
    "3D hero viewport stays hover-free")

  HR.slash("char")
  check(#FakeGame.tainted(HR) == 0, "Gear/Swap hover: zero Blizzard frame taint")
end

-- ---------------------------------------- MEDIUM strata & Blizzard windows over CharPanel --
-- CharPanel and its UIParent secure overlays (FantasyForceCharUse* & FantasyForceCharSetsEquip) sit in MEDIUM strata
-- with SetToplevel(true), so Blizzard MEDIUM windows (InspectFrame, MailFrame, etc.) open cleanly OVER both CharPanel
-- and its overlays without invisible DIALOG buttons stealing clicks, while clicking CharPanel raises it and refreshes
-- overlay levels back above its own slots. Transient popovers stay DIALOG; Hero View backdrop stays TOOLTIP.
do
  local M = mk("Noltan Strata", "MAGE", {
    items = USE_ITEMS,
    equipped = { [1] = { 16686 }, [5] = { 14152 }, [13] = { 18820 }, [16] = { 18534 } },
    sets = {
      { id = 1, name = "Raid", icon = 134400, items = { [1] = 16686, [5] = 14152, [13] = 18820, [16] = 18534 } },
      { id = 2, name = "Frost", icon = 134400, items = { [1] = 22267, [5] = 14152, [16] = 18534 } },
    },
  })
  local origCreate = M.env.CreateFrame
  M.env.CreateFrame = function(...)
    local f = origCreate(...)
    if f then
      f.SetToplevel = function(self, on) self._toplevel = on and true or false end
      f.IsToplevel = function(self) return self._toplevel and true or false end
    end
    return f
  end

  local MC = M.ns.char
  M.slash("char")
  MC.setColumn("sets")
  local S = MC.setsSheet
  for _, r in ipairs(S.rows or {}) do
    if r.data and r.data.name == "Frost" then FakeGame.click(M, r) break end
  end
  FakeGame.update(M, 0.3)

  -- 1. C.frame sits in MEDIUM strata with SetToplevel(true); popovers stay DIALOG
  check(MC.frame:GetFrameStrata() == "MEDIUM", "CharPanel sits in MEDIUM strata, got " .. tostring(MC.frame:GetFrameStrata()))
  check(MC.frame:IsToplevel() == true, "CharPanel has SetToplevel(true)")
  check(MC.tipView:GetFrameStrata() == "DIALOG", "CharPanel tipView stays DIALOG")
  check(MC.scrim:GetFrameStrata() == "DIALOG", "CharPanel scrim stays DIALOG")
  check(MC.swapView:GetFrameStrata() == "DIALOG", "CharPanel swapView stays DIALOG")
  check(MC.noteView:GetFrameStrata() == "DIALOG", "CharPanel noteView stays DIALOG")

  -- 2. Secure overlays sit on MEDIUM above C.frame's frame level and catch clicks when CharPanel is on top
  local o13 = M.env.FantasyForceCharUse13
  local eq = M.env.FantasyForceCharSetsEquip
  check(o13 and o13:IsShown(), "trinket1 secure overlay shown")
  check(eq and eq:IsShown(), "Sets Equip secure overlay shown")
  check(o13:GetFrameStrata() == "MEDIUM", "FantasyForceCharUse13 sits on MEDIUM strata, got " .. tostring(o13:GetFrameStrata()))
  check(eq:GetFrameStrata() == "MEDIUM", "FantasyForceCharSetsEquip sits on MEDIUM strata, got " .. tostring(eq:GetFrameStrata()))
  check(o13:GetFrameLevel() > MC.frame:GetFrameLevel(),
    "FantasyForceCharUse13 level (" .. o13:GetFrameLevel() .. ") > C.frame (" .. MC.frame:GetFrameLevel() .. ")")
  check(eq:GetFrameLevel() > MC.frame:GetFrameLevel(),
    "FantasyForceCharSetsEquip level (" .. eq:GetFrameLevel() .. ") > C.frame (" .. MC.frame:GetFrameLevel() .. ")")

  local tSlot = MC.aroundView.slots.trinket1
  local tl, tb, tw, th = FakeGame.rect(M, tSlot.icon)
  local el, eb, ew, eh = FakeGame.rect(M, S.equipVisual)
  check(FakeGame.mouseAt(M, tl + tw / 2, tb + th / 2) == o13, "when CharPanel is on top, trinket1 icon hits FantasyForceCharUse13")
  check(FakeGame.mouseAt(M, el + ew / 2, eb + eh / 2) == eq, "when CharPanel is on top, Equip button hits FantasyForceCharSetsEquip")

  -- 3. Simulated Blizzard MEDIUM window (InspectFrame / MailFrame) raised over CharPanel wins over C.frame AND overlays
  local inspect = M.env.CreateFrame("Frame", "InspectFrame", M.env.UIParent)
  inspect:SetFrameStrata("MEDIUM")
  inspect:SetAllPoints(MC.frame)
  inspect:EnableMouse(true)
  inspect:Show()
  inspect:Raise()
  check(inspect:GetFrameStrata() == "MEDIUM", "InspectFrame is MEDIUM strata")
  check(inspect:GetFrameLevel() > MC.frame:GetFrameLevel()
    and inspect:GetFrameLevel() > o13:GetFrameLevel()
    and inspect:GetFrameLevel() > eq:GetFrameLevel(),
    "raised InspectFrame sits above C.frame and both secure overlays")
  check(FakeGame.mouseAt(M, tl + tw / 2, tb + th / 2) == inspect,
    "InspectFrame over CharPanel catches clicks over trinket1 (overlay never steals)")
  check(FakeGame.mouseAt(M, el + ew / 2, eb + eh / 2) == inspect,
    "InspectFrame over CharPanel catches clicks over Equip button (overlay never steals)")
  -- Periodic sync while InspectFrame is on top keeps overlays below InspectFrame
  FakeGame.update(M, 0.3)
  check(FakeGame.mouseAt(M, tl + tw / 2, tb + th / 2) == inspect
    and FakeGame.mouseAt(M, el + ew / 2, eb + eh / 2) == inspect,
    "periodic overlay sync leaves raised InspectFrame cleanly on top")

  -- 4. Clicking/raising CharPanel brings C.frame AND refreshes its secure overlays back above InspectFrame & own slots
  MC.frame:Raise()
  if MC.frame._scripts.OnMouseDown then MC.frame._scripts.OnMouseDown(MC.frame, "LeftButton") end
  check(o13:GetFrameLevel() > MC.frame:GetFrameLevel() and o13:GetFrameLevel() > inspect:GetFrameLevel(),
    "raising/clicking CharPanel refreshes FantasyForceCharUse13 above C.frame and InspectFrame")
  check(eq:GetFrameLevel() > MC.frame:GetFrameLevel() and eq:GetFrameLevel() > inspect:GetFrameLevel(),
    "raising/clicking CharPanel refreshes FantasyForceCharSetsEquip above C.frame and InspectFrame")
  check(FakeGame.mouseAt(M, tl + tw / 2, tb + th / 2) == o13,
    "after raising CharPanel, trinket1 icon hits FantasyForceCharUse13 again")
  check(FakeGame.mouseAt(M, el + ew / 2, eb + eh / 2) == eq,
    "after raising CharPanel, Equip button hits FantasyForceCharSetsEquip again")

  -- 5. Raising/clicking CharPanel in combat makes zero blocked calls
  M.fire("PLAYER_REGEN_DISABLED")
  M.combat = true
  MC.frame:Raise()
  if MC.frame._scripts.OnMouseDown then MC.frame._scripts.OnMouseDown(MC.frame, "LeftButton") end
  if MC.frame._scripts.OnDragStart then MC.frame._scripts.OnDragStart(MC.frame) end
  if MC.frame._scripts.OnDragStop then MC.frame._scripts.OnDragStop(MC.frame) end
  check(#M.blocked == 0, "clicking/dragging CharPanel in combat makes zero blocked calls: " .. table.concat(M.blocked, "; "))
  M.combat = false
  M.fire("PLAYER_REGEN_ENABLED")

  -- 6. Hero View backdrop stays TOOLTIP
  MC.heroView(true)
  check(MC.hv and MC.hv.catcher and MC.hv.catcher:GetFrameStrata() == "TOOLTIP", "Hero View catcher stays TOOLTIP strata")
  MC.heroView(false)

  inspect:Hide()
  M.slash("char")
  check(#FakeGame.tainted(M) == 0, "MEDIUM strata check: zero Blizzard frame taint")
end

-- ---------------------------------------- On-use Chest (Robe of the Archmage) & Cooldown Swipes --
-- Equipped on-use chest/tinker/custom items (slot 5) are detected via GetItemSpell(link), GetItemSpell(id) fallback,
-- and FantasyForceCharScan tooltip "Use:" fallback (cached per item.id:enchant); cooldown swipes explicitly enable
-- swipe/edge/countdown numbers above the icon, refresh on BAG/SPELL/ACTIONBAR_UPDATE_COOLDOWN + OnShow, fall back to
-- GetItemCooldown(item.id), and never clear 12.0 secret cooldown values.
do
  -- Case A: Robe of the Archmage detected via GetItemSpell(item.id) fallback (when GetItemSpell(link) returns nil)
  local itemsA = {}
  for id, it in pairs(ITEMS) do itemsA[id] = it end
  itemsA[14152] = {
    name = "Robe of the Archmage", quality = 4, ilvl = 62, level = 57, equip = "INVTYPE_ROBE",
    icon = "Interface\\Icons\\INV_Chest_Cloth_17",
    use = "Restore Mana", useId = 18382, cooldown = 300,
    lines = { "Binds when picked up", "Use: Restores 375 to 625 mana. (5 Min Cooldown)" },
  }
  local RA = mk("Archmage IdFallback", "MAGE", {
    items = itemsA,
    equipped = { [5] = { 14152 }, [16] = { 18534 } },
  })
  -- Spy Cooldown methods via CreateFrame before C.make() runs
  local origCF = RA.env.CreateFrame
  RA.env.CreateFrame = function(kind, ...)
    local f = origCF(kind, ...)
    if f and kind == "Cooldown" then
      f.SetDrawSwipe = function(self, on) self._drawSwipe = on end
      f.SetDrawEdge = function(self, on) self._drawEdge = on end
      f.SetHideCountdownNumbers = function(self, hide) self._hideNums = hide end
    end
    return f
  end
  -- Force GetItemSpell to ONLY succeed on numeric item.id (returning nil on link string)
  local origSpell = RA.env.GetItemSpell
  RA.env.GetItemSpell = function(q)
    if type(q) == "number" then return origSpell(q) end
    return nil
  end
  if RA.env.C_Item then RA.env.C_Item.GetItemSpell = RA.env.GetItemSpell end

  local RAC = RA.ns.char
  RA.slash("char")
  local chestSlot = RAC.aroundView.slots.chest
  check(chestSlot and chestSlot.data and chestSlot.data.use == true,
    "Case A: Robe of the Archmage detected via GetItemSpell(item.id) fallback")
  local o5 = RA.env.FantasyForceCharUse5
  check(o5 and o5:IsShown(), "Case A: FantasyForceCharUse5 shown over Chest slot")
  check(o5:GetFrameStrata() == "MEDIUM" and o5:GetFrameLevel() > RAC.frame:GetFrameLevel(),
    "Case A: FantasyForceCharUse5 sits on MEDIUM above C.frame")
  check(o5:GetAttribute("*type2") == "macro" and o5:GetAttribute("*macrotext2") == "/use 5",
    "Case A: FantasyForceCharUse5 armed with right-click /use 5")
  local cl, cb, cw, ch = FakeGame.rect(RA, chestSlot.icon)
  check(FakeGame.mouseAt(RA, cl + cw / 2, cb + ch / 2) == o5, "Case A: Chest icon click hits FantasyForceCharUse5")
  FakeGame.click(RA, o5, "RightButton")
  run(1)
  check(table.concat(RA.used, " ") == "5", "Case A: right-clicking Chest activates slot 5: " .. table.concat(RA.used, " "))

  -- Cooldown frame setup: swipe/edge/countdown numbers enabled, above slot frame level
  local cd = chestSlot.cooldown
  check(cd and cd._drawSwipe == true and cd._drawEdge == true and cd._hideNums == false,
    "Case A: Cooldown enables swipe, edge, and countdown numbers")
  check(cd:GetFrameLevel() > chestSlot:GetFrameLevel(),
    "Case A: Cooldown frame level (" .. cd:GetFrameLevel() .. ") > slot (" .. chestSlot:GetFrameLevel() .. ")")
  check(cd._cooldown and cd._cooldown[2] == 300, "Case A: Robe of the Archmage 300s cooldown shown on Chest slot")

  -- SPELL_UPDATE_COOLDOWN, ACTIONBAR_UPDATE_COOLDOWN, BAG_UPDATE_COOLDOWN, and OnShow all refresh w.cooldown
  local cdStart, cdDur = 5000, 300
  RA.env.GetInventoryItemCooldown = function(unit, slot)
    if unit == "player" and slot == 5 then return cdStart, cdDur, 1 end
    return 0, 0, 1
  end
  RA.fire("SPELL_UPDATE_COOLDOWN")
  check(cd._cooldown and cd._cooldown[1] == 5000 and cd._cooldown[2] == 300,
    "SPELL_UPDATE_COOLDOWN refreshes Chest cooldown")
  cdStart, cdDur = 5120, 180
  RA.fire("ACTIONBAR_UPDATE_COOLDOWN")
  check(cd._cooldown and cd._cooldown[1] == 5120 and cd._cooldown[2] == 180,
    "ACTIONBAR_UPDATE_COOLDOWN refreshes Chest cooldown")
  cdStart, cdDur = 5200, 120
  RA.fire("BAG_UPDATE_COOLDOWN")
  check(cd._cooldown and cd._cooldown[1] == 5200 and cd._cooldown[2] == 120,
    "BAG_UPDATE_COOLDOWN refreshes Chest cooldown")
  -- OnShow refreshes cooldown too
  RA.slash("char")
  cdStart, cdDur = 5300, 60
  RA.slash("char")
  check(cd._cooldown and cd._cooldown[1] == 5300 and cd._cooldown[2] == 60,
    "OnShow refreshes Chest cooldown")

  -- C_Item.GetItemCooldown(item.id) fallback when GetInventoryItemCooldown reports 0, 0
  cdStart, cdDur = 0, 0
  RA.env.C_Item = RA.env.C_Item or {}
  RA.env.C_Item.GetItemCooldown = function(id)
    if id == 14152 then return 6000, 300, 1 end
    return 0, 0, 1
  end
  RA.fire("SPELL_UPDATE_COOLDOWN")
  check(cd._cooldown and cd._cooldown[1] == 6000 and cd._cooldown[2] == 300,
    "C_Item.GetItemCooldown fallback updates Chest cooldown when inventory CD returns 0")

  -- 12.0 secret cooldown values: passed straight to cd:SetCooldown without clearing!
  local SECRET_START, SECRET_DUR = {}, {}
  RA.env.issecretvalue = function(v) return v == SECRET_START or v == SECRET_DUR end
  local secretCalls, clearCalls = 0, 0
  local origSetCd, origClear = cd.SetCooldown, cd.Clear
  cd.SetCooldown = function(self, s, d)
    if s == SECRET_START and d == SECRET_DUR then secretCalls = secretCalls + 1 end
    return origSetCd(self, s, d)
  end
  cd.Clear = function(self)
    clearCalls = clearCalls + 1
    return origClear(self)
  end
  RA.env.GetInventoryItemCooldown = function(unit, slot)
    if unit == "player" and slot == 5 then return SECRET_START, SECRET_DUR, 1 end
    return 0, 0, 1
  end
  RA.fire("SPELL_UPDATE_COOLDOWN")
  check(secretCalls == 1 and clearCalls == 0,
    "secret cooldown values pass straight to SetCooldown without clearing (set=" .. secretCalls .. ", clear=" .. clearCalls .. ")")
  RA.env.issecretvalue = nil
  RA.slash("char")
  check(#RA.blocked == 0 and #FakeGame.tainted(RA) == 0, "Case A: zero blocked, zero taint")

  -- Case B: Tooltip "Use:" fallback when GetItemSpell returns nil for BOTH link and item.id (e.g. custom/tinker chest)
  local itemsB = {}
  for id, it in pairs(ITEMS) do itemsB[id] = it end
  itemsB[14152] = {
    name = "Robe of the Archmage", quality = 4, ilvl = 62, level = 57, equip = "INVTYPE_ROBE",
    icon = "Interface\\Icons\\INV_Chest_Cloth_17",
    use = "Restore Mana", useId = 18382, cooldown = 300,
    lines = { "Binds when picked up", "Use: Restores 375 to 625 mana. (5 Min Cooldown)" },
  }
  local RB = mk("Archmage TipFallback", "MAGE", {
    items = itemsB,
    equipped = { [5] = { 14152 }, [16] = { 18534 } },
  })
  -- GetItemSpell returns nil for EVERYTHING -> must fall back to FantasyForceCharScan tooltip "Use:" line!
  RB.env.GetItemSpell = function() return nil end
  if RB.env.C_Item then RB.env.C_Item.GetItemSpell = function() return nil end end

  local RBC = RB.ns.char
  RB.slash("char")
  local chestB = RBC.aroundView.slots.chest
  check(chestB and chestB.data and chestB.data.use == true,
    "Case B: Robe of the Archmage detected via tooltip 'Use:' fallback")
  check(RBC.useSeen["14152:0"] == true, "Case B: tooltip 'Use:' scan cached in C.useSeen['14152:0']")
  local o5b = RB.env.FantasyForceCharUse5
  check(o5b and o5b:IsShown() and o5b:GetFrameStrata() == "MEDIUM" and o5b:GetFrameLevel() > RBC.frame:GetFrameLevel(),
    "Case B: FantasyForceCharUse5 shown on MEDIUM above C.frame via tooltip fallback")
  check(o5b:GetAttribute("*type2") == "macro" and o5b:GetAttribute("*macrotext2") == "/use 5",
    "Case B: FantasyForceCharUse5 armed with right-click /use 5")
  local bl, bb, bw, bh = FakeGame.rect(RB, chestB.icon)
  check(FakeGame.mouseAt(RB, bl + bw / 2, bb + bh / 2) == o5b, "Case B: Chest icon click hits FantasyForceCharUse5")
  FakeGame.click(RB, o5b, "RightButton")
  run(1)
  check(table.concat(RB.used, " ") == "5", "Case B: right-clicking Chest activates slot 5: " .. table.concat(RB.used, " "))
  check(chestB.cooldown and chestB.cooldown._cooldown and chestB.cooldown._cooldown[2] == 300,
    "Case B: Chest cooldown updates after activation")
  RB.slash("char")
  check(#RB.blocked == 0 and #FakeGame.tainted(RB) == 0, "Case B: zero blocked, zero taint")
end

-- -------------------------------------------- ctrl-click: the Dressing Room --
-- The Director, 23 Dec: "ctrl click items in character panel should show them in the dressing room (so i can see look
-- of item if i have a transmog changing it)". A slot, a slot under a secure use button, and the swap list's rows.
do
  local S = user("Maelis Brightloom", { [1] = { 16686 }, [9] = { 16683, 931 }, [13] = { 18820 } },
    { { id = 18497, count = 1 }, false, false })
  local P, PC = S.P, S.C
  local shown, roomOpen = {}, false
  P.env.DressUpItemLink = function(link) shown[#shown + 1] = link return true end
  P.env.DressUpFrame = { IsShown = function() return roomOpen end }
  local function ctrlClick(f, button)
    P.ctrl = true
    FakeGame.click(P, f, button)
    P.ctrl = false
    run(1)
  end

  -- a worn item: its own link (enchant and all), and it stays on
  ctrlClick(S.slot("wrist"))
  check(#shown == 1 and shown[1] == P.env.GetInventoryItemLink("player", 9) and shown[1]:find("item:16683", 1, true),
    "ctrl-click: the worn item's own link goes to the Dressing Room: " .. tostring(shown[1]))
  check(S.worn(9) == 16683 and not S.held(), "ctrl-click never lifts it")
  -- the gear list's row too
  PC.setView("list")
  ctrlClick(S.row("head"))
  check(#shown == 2 and shown[2]:find("item:16686", 1, true) and not S.held(), "from the gear list too: " .. tostring(shown[2]))
  PC.setView("around")
  -- an empty slot: nothing
  ctrlClick(S.slot("neck"))
  check(#shown == 2 and not S.held(), "an empty slot: nothing to show")
  -- an item with a Use effect, through its secure button: shown, neither lifted nor used
  local o = S.atIcon("trinket1")
  check(o:GetName() == "FantasyForceCharUse13", "the trinket's icon is under its secure button")
  ctrlClick(o)
  check(#shown == 3 and shown[3]:find("item:18820", 1, true), "ctrl-click through the secure button: " .. tostring(shown[3]))
  check(S.worn(13) == 18820 and not S.held() and S.used() == "", "neither lifted nor used")

  -- the swap list: the worn row and a bag row, the list left open and nothing swapped
  PC.openSwap(S.slot("wrist"))
  local list = PC.swapView
  check(list.rows[1].data.worn and list.rows[2].data.bag, "the list: what's worn, then the bag's bracers")
  ctrlClick(list.rows[1])
  check(#shown == 4 and shown[4]:find("item:16683", 1, true) and visible(list), "the worn row: shown, the list still open")
  ctrlClick(list.rows[2])
  check(#shown == 5 and shown[5]:find("item:18497", 1, true) and visible(list), "a bag row: shown, the list still open")
  check(S.worn(9) == 16683 and P.opts.bags[0][1].id == 18497 and not S.held(), "and nothing swapped")
  FakeGame.click(P, list.rows[2])
  run(1)
  check(S.worn(9) == 18497 and #shown == 5 and not visible(list), "a plain click on the row still swaps")

  -- shift-click still links, a plain click still lifts
  P.shift = true
  FakeGame.click(P, S.slot("head"))
  P.shift = false
  local AC = P.ns.AccentChat
  check(tostring(AC.describeLine()):find("Magister's Crown", 1, true) and #shown == 5 and not S.held(), "shift-click still links")
  AC.line.close()
  FakeGame.click(P, S.slot("head"))
  check(S.held() == 16686 and #shown == 5, "a plain click still lifts")
  FakeGame.click(P, S.slot("head"))
  run(1)
  check(S.worn(1) == 16686 and not S.held(), "and puts it back")

  -- in a fight the game won't let an addon open the room: a line says so; open already, it takes the item
  P.fire("PLAYER_REGEN_DISABLED")
  P.combat = true
  ctrlClick(S.slot("head"))
  check(#shown == 5 and S.note() == "Preview it after the fight.", "in a fight, the room shut: " .. tostring(S.note()))
  roomOpen = true
  ctrlClick(S.slot("head"))
  ctrlClick(S.atIcon("trinket1"))
  check(#shown == 7 and shown[7]:find("item:18820", 1, true) and not S.held() and S.used() == "",
    "in a fight, the room open: the item goes in, nothing lifted or used")
  P.combat = false
  P.fire("PLAYER_REGEN_ENABLED")

  -- no link, or one the game keeps secret: the id; no DressUpItemLink: DressUpLink; neither: nothing breaks
  PC.dressUp(nil, 16686)
  check(shown[8] == "item:16686", "no link: by its id: " .. tostring(shown[8]))
  local SECRET, was = {}, P.env.issecretvalue
  P.env.issecretvalue = function(v) return v == SECRET end
  PC.dressUp(SECRET, 16683)
  check(shown[9] == "item:16683", "a secret link: by its id: " .. tostring(shown[9]))
  P.env.issecretvalue = was
  PC.dressUp(nil, nil)
  check(#shown == 9, "neither: nothing")
  P.env.DressUpItemLink = nil
  P.env.DressUpLink = function(link) shown[#shown + 1] = "any " .. link return true end
  PC.dressUp(nil, 16686)
  check(shown[10] == "any item:16686", "a client with only DressUpLink: " .. tostring(shown[10]))
  P.env.DressUpLink = nil
  ctrlClick(S.slot("head"))
  check(#shown == 10 and S.worn(1) == 16686 and not S.held(), "a client with neither: nothing, and nothing lifted")
  check(#P.blocked == 0 and #P.forbidden == 0 and #P.errors == 0 and #FakeGame.tainted(P) == 0,
    "zero blocked, forbidden, refused or tainted")
end

-- -------------------- Options Character panel keybind & Header Report Bug button --
do
  local C = A.ns.char
  C.open()
  local f = C.frame
  -- 1. Top-left grey header "Report Bug" button
  local bug = C.bugButton
  check(bug ~= nil and bug:IsShown(), "Character Panel has Report Bug button in top-left header")
  check(bug:GetName() == "FantasyForceCharPanelBugBtn", "Report Bug button name: " .. tostring(bug:GetName()))
  check(bug.label and bug.label:GetText() == "Report Bug", "Report Bug button label")
  check(not bug._template or not tostring(bug._template):find("Secure", 1, true), "Report Bug is not a secure button")
  local fL, fT = f:GetLeft(), f:GetTop()
  local bL, bR, bT, bB = bug:GetLeft(), bug:GetRight(), bug:GetTop(), bug:GetBottom()
  check(bL - fL >= 64, "Report Bug clears top-left circular crest: offset=" .. tostring(bL - fL))
  check(fT - bT >= 26 and fT - bB <= 56, "Report Bug sits vertically inside grey header bar")
  if C.keySpot then
    local kL = C.keySpot:GetLeft()
    check(bR + 40 < kL, "Report Bug clears top-right Key controls with wide margin")
  end
  -- Clicking opens Bug Report modal both out of combat and in combat
  local BR = A.ns.rpBugReport
  check(BR ~= nil, "rpBugReport loaded")
  FakeGame.click(A, bug)
  check(BR.frame and BR.frame:IsShown(), "clicking Report Bug opens Bug Report modal")
  BR.frame:Hide()
  FakeGame.enterCombat(A)
  FakeGame.click(A, bug)
  check(BR.frame and BR.frame:IsShown(), "clicking Report Bug opens Bug Report modal in combat")
  BR.frame:Hide()
  FakeGame.leaveCombat(A)

  -- 2. /ff Options Character panel keybind setter (o.charKey), layout & bidirectional sync
  FakeGame.runSlash(A, "/ff", A.chatBox)
  local panel = A.ns.ff.panel
  panel.select("options")
  local o = panel.options
  check(o and o.charKey ~= nil, "/ff Options has Character panel key spot (o.charKey)")
  check(o.charKey.label and o.charKey.label:GetText() == "Character panel key", "o.charKey label matches")
  -- Reflow at both standalone (748) and docked (880) widths with zero overlap
  for _, w in ipairs({ 748, 880 }) do
    panel.layoutOptions(w)
    local _, _, _, lx, ly = o.charKey.label:GetPoint(1)
    local _, _, _, bx, by = o.charKey:GetPoint(1)
    local _, _, _, ux, uy = o.useBlizzProf:GetPoint(1)
    check(ly == -87 and by == -82 and uy == -82, "o.charKey aligns on row y=-82 at width " .. w)
    check(lx > ux + 200 and bx > lx + 100, "o.charKey sits cleanly in right column with zero overlap at width " .. w)
    local bw = o.charKey:GetWidth() or 98
    check(bx + bw <= w - 8, "o.charKey fits inside Character section at width " .. w)
  end
  -- Binding via Options o.charKey updates Character Panel's header Key spot
  FakeGame.click(A, o.charKey)
  check(A.ns.rpPie.listening == o.charKey, "clicking o.charKey starts listening")
  o.charKey._scripts.OnKeyDown(o.charKey, "F2")
  check(o.charKey:GetText() == "F2", "o.charKey shows F2 after binding: " .. tostring(o.charKey:GetText()))
  check(C.keySpot:GetText() == "F2", "Character Panel Key spot synced live to F2: " .. tostring(C.keySpot:GetText()))
  check(tostring(o.status:GetText()):find("F2", 1, true), "Options footer status shows feedback: " .. tostring(o.status:GetText()))
  -- Changing via Character Panel Key spot syncs back to Options o.charKey
  FakeGame.click(A, C.keySpot)
  check(C.keyListening == true, "Character Panel Key spot listening")
  C.keySpot._scripts.OnKeyDown(C.keySpot, "F3")
  check(C.keySpot:GetText() == "F3" and o.charKey:GetText() == "F3",
    "Character Panel -> Options synced live to F3: " .. tostring(o.charKey:GetText()))
  -- Escape clears binding in both places
  FakeGame.click(A, o.charKey)
  o.charKey._scripts.OnKeyDown(o.charKey, "ESCAPE")
  check(o.charKey:GetText() == "None" and C.keySpot:GetText() == "None", "Escape clears key in both spots")
  if panel.frame then panel.frame:Hide() end
  C.close()
end

-- -- On-use Neck detection (C_TooltipInfo / GetInventoryItemCooldown) & SetToplevel raise --
do
  -- (a1) Custom on-use Necklace (slot 2) where GetItemSpell returns nil, detected via C_TooltipInfo.GetInventoryItem
  local neckItems = {}
  for id, it in pairs(USE_ITEMS) do neckItems[id] = it end
  neckItems[99001] = { name = "Amulet of the Forever", quality = 4, level = 65, equip = "INVTYPE_NECK",
    icon = "Interface\\Icons\\INV_Jewelry_Necklace_11", use = "Forever Mana", cooldown = 120 }
  neckItems[99002] = { name = "Talisman of Cooldowns", quality = 4, level = 65, equip = "INVTYPE_NECK",
    icon = "Interface\\Icons\\INV_Jewelry_Necklace_12", use = "Cooldown Surge", cooldown = 120 }

  local N1 = mk("NeckTooltip", "MAGE", { items = neckItems, equipped = { [2] = { 99001 } } })
  N1.env.GetItemSpell = function() return nil end
  if N1.env.C_Item then N1.env.C_Item.GetItemSpell = N1.env.GetItemSpell end
  N1.env.C_TooltipInfo = {
    GetInventoryItem = function(unit, slot)
      if unit == "player" and slot == 2 then
        return { lines = {
          { leftText = "Amulet of the Forever" },
          { leftText = "Binds when picked up" },
          { leftText = "|cff00ff00Use: Restores 400 mana.|r" },
        } }
      end
      return nil
    end,
  }
  local N1C = N1.ns.char
  N1.slash("char")
  local neckSlot1 = N1C.aroundView.slots.neck
  check(neckSlot1 and neckSlot1.data and neckSlot1.data.use == true,
    "on-use Neck detected via C_TooltipInfo.GetInventoryItem when GetItemSpell is nil")
  local o2 = N1.env.FantasyForceCharUse2
  check(o2 and o2:IsShown(), "FantasyForceCharUse2 shown over Neck slot")
  check(o2:GetAttribute("*type2") == "macro" and o2:GetAttribute("*macrotext2") == "/use 2",
    "FantasyForceCharUse2 armed with right-click /use 2")

  -- (b) Simulate C.frame:SetToplevel(true) raising C.frame + child slots to a higher level:
  --     hovering slot w (OnEnter) or C.syncUse() re-raises FantasyForceCharUse2 above w so right-click still hits o2!
  local raisedLvl = (N1C.frame:GetFrameLevel() or 1) + 40
  N1C.frame:SetFrameLevel(raisedLvl)
  neckSlot1:SetFrameLevel(raisedLvl + 5)
  neckSlot1._scripts.OnEnter(neckSlot1)
  check(o2:GetFrameLevel() >= neckSlot1:GetFrameLevel() + 25,
    "FantasyForceCharUse2 raised >= wLvl+25 after SetToplevel raise: o2=" .. tostring(o2:GetFrameLevel())
    .. " w=" .. tostring(neckSlot1:GetFrameLevel()))
  local nl, nb, nw, nh = FakeGame.rect(N1, neckSlot1.icon)
  check(FakeGame.mouseAt(N1, nl + nw / 2, nb + nh / 2) == o2,
    "mouseAt over Neck icon STILL hits FantasyForceCharUse2 after C.frame raise")
  FakeGame.click(N1, o2, "RightButton")
  run(1)
  check(table.concat(N1.used, " ") == "2", "right-clicking Neck fires /use 2 cleanly: " .. table.concat(N1.used, " "))
  check(#N1.blocked == 0 and #N1.forbidden == 0 and #N1.errors == 0 and #FakeGame.tainted(N1) == 0,
    "Neck C_TooltipInfo: zero blocked, forbidden, errors, or taint")

  -- (a2) Custom on-use Necklace detected via GetInventoryItemCooldown enable == 1 when GetItemSpell & tooltips return nil
  local N2 = mk("NeckCooldownEnable", "MAGE", { items = neckItems, equipped = { [2] = { 99002 } } })
  N2.env.GetItemSpell = function() return nil end
  if N2.env.C_Item then N2.env.C_Item.GetItemSpell = N2.env.GetItemSpell end
  N2.env.C_TooltipInfo = nil
  N2.env.GetInventoryItemCooldown = function(unit, slot)
    if unit == "player" and slot == 2 then return 0, 0, 1 end
    return 0, 0, 0
  end
  local N2C = N2.ns.char
  N2.slash("char")
  local neckSlot2 = N2C.aroundView.slots.neck
  check(neckSlot2 and neckSlot2.data and neckSlot2.data.use == true,
    "on-use Neck detected via GetInventoryItemCooldown enable == 1 when GetItemSpell & tooltips are nil")
  local o2b = N2.env.FantasyForceCharUse2
  check(o2b and o2b:IsShown() and o2b:GetAttribute("*macrotext2") == "/use 2",
    "FantasyForceCharUse2 shown and armed with /use 2 via cooldown enable == 1")
  FakeGame.click(N2, o2b, "RightButton")
  run(1)
  check(table.concat(N2.used, " ") == "2", "right-clicking Neck (enable==1) fires /use 2: " .. table.concat(N2.used, " "))
  check(#N2.blocked == 0 and #N2.forbidden == 0 and #N2.errors == 0 and #FakeGame.tainted(N2) == 0,
    "Neck cooldown enable: zero blocked, forbidden, errors, or taint")
end

-- ------------------------------------------------------------ never the game's --
do
  check(#FakeGame.tainted(A) == 0, "nothing of the game's written: " .. table.concat(FakeGame.tainted(A), "; "))
  for _, n in ipairs(A.env.UISpecialFrames) do
    check(not n:find("Char", 1, true) and not n:find("HeroView", 1, true), "never in the game's list of windows: " .. n)
  end
  for k in pairs(A.env.CharacterFrame) do
    check(type(k) ~= "string" or k:sub(1, 1) == "_", "nothing written on the game's character window: " .. tostring(k))
  end
  -- no addon file hides or shows UIParent, run or not in these tests (dimming it, SetAlpha, is the way): comments
  -- aside, any UIParent:Hide, UIParent.Show (as pcall takes it) or SetShown fails here
  local NEVER = { Hide = true, Show = true, SetShown = true }
  for i, name in ipairs(ADDON_FILES) do
    local n = 0
    for line in (ADDON_SOURCES[i] .. "\n"):gmatch("([^\n]*)\n") do
      n = n + 1
      local code = line:gsub("%-%-.*$", "")
      for method in code:gmatch("UIParent%s*[:%.]%s*([%a_]+)") do
        check(not NEVER[method], name .. ":" .. n .. " calls UIParent:" .. method .. " (dim it with SetAlpha instead): " .. line)
      end
    end
  end
end

print("char-panel: all checks passed")
