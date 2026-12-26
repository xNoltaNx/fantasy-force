-- Comprehensive WoW Forever (1.60.1) recommended enchants audit across all 9 classes, all roles, all specs, and all
-- enchantable slot kinds (CharData.lua + CharPanel.lua).
-- Verifies:
--   1. Priest healers & casters (and all healers/casters) see multiple glove enchants including Mystic Rugged Armor Kit.
--   2. Armor kits are listed FIRST whenever they are best (Mystic on Chest/Boots for all casters & healers and on Gloves
--      for healers, Shadow, Affliction/Demo and general casters; Forceful on Boots for Strength melee).
--   3. Spec overrides (Arcane, Fire, Frost, Destruction, Elemental, Balance, Retribution, Feral Combat) rank accurately.
--   4. Every recommended row across all 9 classes x roles x specs x slots is open, complete, non-duplicate, and valid.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now, timers = 1793000000, {}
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
local function plain(s)
  return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h", ""):gsub("|h", ""))
end
local function names(list)
  local out = {}
  for _, e in ipairs(list) do out[#out + 1] = e.name end
  return table.concat(out, ", ")
end
local function hasName(list, target)
  for _, e in ipairs(list) do
    if e.name == target then return true end
  end
  return false
end

local ITEMS = {
  [16692] = { name = "Devout Gloves", quality = 3, ilvl = 59, equip = "INVTYPE_HAND" },
  [16690] = { name = "Devout Robe", quality = 3, ilvl = 63, equip = "INVTYPE_ROBE" },
  [16691] = { name = "Devout Sandals", quality = 3, ilvl = 59, equip = "INVTYPE_FEET" },
  [16694] = { name = "Devout Skirt", quality = 3, ilvl = 60, equip = "INVTYPE_LEGS" },
  [18534] = { name = "Rod of the Ogre Magi", quality = 3, ilvl = 62, equip = "INVTYPE_2HWEAPON" },
}

local function mk(name, class, extra)
  local opts = {
    name = name, class = class, race = { "Troll", "Troll" }, level = 60,
    sources = SOURCES, db = {}, charDB = {}, items = ITEMS,
    now = function() return now end, time = function() return now end, after = after,
    roster = function() return {} end, sendAddon = function() return 0 end,
    equipped = { [5] = { 16690 }, [7] = { 16694 }, [8] = { 16691 }, [10] = { 16692 }, [16] = { 18534 } },
    enchantLines = {},
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  run(1)
  return c
end

local P = mk("Zulmend", "PRIEST")
local C, D = P.ns.char, P.ns.charData

local ALL_CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local ENCHANTABLE_KINDS = {
  "head", "neck", "shoulder", "cloak", "chest", "bracer", "gloves", "boots", "legs",
  "weapon", "2h", "shield", "offhand", "ranged",
}
local FORBIDDEN_NAMES = {
  ["Wild Leather Armor Kit"] = true,
  ["SAF-T Ultra Precision Scope"] = true,
  ["Ice Guard"] = true,
  ["Shadow Guard"] = true,
  ["Tinker: Teleport"] = true,
  ["Tinker: Nitro Boosts"] = true,
  ["Tinker: Magnetic Displacement"] = true,
  ["Spell Power"] = false, -- necklace Spell Power is open; MC weapon Spell Power is otherOnly
}

-- 1. Exhaustive structural audit across ALL 9 classes x ALL roles x ALL specs x ALL enchantable slots
do
  local checked = 0
  for _, class in ipairs(ALL_CLASSES) do
    local roles = D.CLASS_ROLES[class]
    local specs = D.SPECS[class]
    check(roles and #roles >= 1, class .. " has roles")
    check(specs and #specs == 3, class .. " has 3 specs")
    local specList = { false, specs[1], specs[2], specs[3] }
    for _, role in ipairs(roles) do
      for _, sp in ipairs(specList) do
        local spec = sp or nil
        for _, kind in ipairs(ENCHANTABLE_KINDS) do
          local list = C.bestEnchants(kind, class, role, 3, spec)
          checked = checked + 1
          local tag = class .. "/" .. role .. "/" .. tostring(spec or "none") .. "/" .. kind
          check(#list <= 3, tag .. ": at most 3 recommendations, got " .. #list)
          local seen = {}
          for idx, e in ipairs(list) do
            check(e.open == nil or e.open == "yes", tag .. ": non-open enchant shown: " .. tostring(e.name))
            check(not e.otherOnly, tag .. ": otherOnly enchant shown: " .. tostring(e.name))
            check(type(e.name) == "string" and e.name ~= "", tag .. " #" .. idx .. ": missing name")
            check(type(e.effect) == "string" and e.effect ~= "", tag .. " #" .. idx .. ": missing effect")
            check(type(e.source) == "string" and e.source ~= "", tag .. " #" .. idx .. ": missing source")
            check(type(e.enchant) == "number" and e.enchant > 0, tag .. " #" .. idx .. " (" .. e.name .. "): missing enchant ID")
            local validKind = (type(e.item) == "number" and e.item > 0)
              or (type(e.recipe) == "string" and e.recipe ~= "" and type(e.spell) == "number" and e.spell > 0)
            check(validKind, tag .. " #" .. idx .. " (" .. e.name .. "): needs item or recipe+spell")
            check(not seen[e.name], tag .. ": duplicate enchant name: " .. e.name)
            seen[e.name] = true
            check(not e.classes or e.classes[class], tag .. ": class-restricted enchant leaked: " .. e.name)
            check(not FORBIDDEN_NAMES[e.name], tag .. ": unopen enchant leaked: " .. e.name)
            if kind == "weapon" or kind == "2h" then
              check(e.name ~= "Spell Power" and e.name ~= "Healing Power", tag .. ": Molten Core weapon enchant leaked: " .. e.name)
            end
          end
        end
      end
    end
  end
  check(checked == 18 * 4 * #ENCHANTABLE_KINDS, "checked every class/role/spec/slot cell: " .. checked)
  -- Waist stays closed while Tinkers are unavailable
  check(not C.hasEnchants("waist"), "waist has no open enchants")
  check(#C.bestEnchants("waist", "MAGE", "caster", 10) == 0, "waist returns 0 recommendations")
end

-- 2. Director Request #1: Priest (and all healers/casters) see multiple glove enchants & Mystic Rugged Armor Kit
do
  for _, spec in ipairs({ nil, "Holy", "Discipline" }) do
    local g = C.bestEnchants("gloves", "PRIEST", "healer", 3, spec)
    check(#g >= 2, "Priest healer (" .. tostring(spec) .. ") sees multiple glove enchants: " .. names(g))
    check(g[1].name == "Mystic Rugged Armor Kit", "Priest healer (" .. tostring(spec) .. ") gloves #1 is Mystic Rugged: " .. names(g))
    check(g[2].name == "Minor Haste", "Priest healer (" .. tostring(spec) .. ") gloves #2 is Minor Haste: " .. names(g))
  end
  for _, spec in ipairs({ nil, "Shadow" }) do
    local g = C.bestEnchants("gloves", "PRIEST", "caster", 3, spec)
    check(#g >= 2, "Priest caster (" .. tostring(spec) .. ") sees multiple glove enchants: " .. names(g))
    check(g[1].name == "Mystic Rugged Armor Kit", "Priest caster (" .. tostring(spec) .. ") gloves #1 is Mystic Rugged: " .. names(g))
    check(g[2].name == "Minor Haste", "Priest caster (" .. tostring(spec) .. ") gloves #2 is Minor Haste: " .. names(g))
    check(g[3] and g[3].name == "Holy Power", "Priest caster (" .. tostring(spec) .. ") gloves #3 is Holy Power (below Mystic/Haste): " .. names(g))
  end

  -- ALL 4 healers & ALL casters see Mystic Rugged Armor Kit on chest, gloves, boots, and legs
  local MYSTIC_SLOTS = { "chest", "gloves", "boots", "legs" }
  for _, class in ipairs(ALL_CLASSES) do
    for _, role in ipairs(D.CLASS_ROLES[class]) do
      if role == "healer" or role == "caster" then
        for _, kind in ipairs(MYSTIC_SLOTS) do
          local list = C.bestEnchants(kind, class, role, 3)
          check(hasName(list, "Mystic Rugged Armor Kit"),
            class .. " " .. role .. " " .. kind .. " includes Mystic Rugged Armor Kit: " .. names(list))
          check(#list >= 2, class .. " " .. role .. " " .. kind .. " has >= 2 options: " .. names(list))
        end
      end
    end
  end
end

-- 3. Director Request #2: Armor Kit is listed FIRST whenever it is best
do
  -- Chest & Boots: Mystic Rugged Armor Kit is #1 for EVERY caster and healer
  for _, class in ipairs(ALL_CLASSES) do
    for _, role in ipairs(D.CLASS_ROLES[class]) do
      if role == "healer" or role == "caster" then
        local chest = C.bestEnchants("chest", class, role)
        check(chest[1].name == "Mystic Rugged Armor Kit",
          class .. " " .. role .. " chest #1 is Mystic Rugged: " .. names(chest))
        local boots = C.bestEnchants("boots", class, role)
        check(boots[1].name == "Mystic Rugged Armor Kit",
          class .. " " .. role .. " boots #1 is Mystic Rugged: " .. names(boots))
        local legs = C.bestEnchants("legs", class, role)
        check(legs[1].name == "Arcanum of Focus" and legs[2].name == "Mystic Rugged Armor Kit",
          class .. " " .. role .. " legs is Focus then Mystic Rugged: " .. names(legs))
      end
      -- Gloves: Mystic Rugged Armor Kit is #1 for ALL 4 healers
      if role == "healer" then
        local gloves = C.bestEnchants("gloves", class, role)
        check(gloves[1].name == "Mystic Rugged Armor Kit" and gloves[2].name == "Minor Haste",
          class .. " healer gloves is Mystic Rugged then Minor Haste: " .. names(gloves))
      end
      -- Boots: Forceful Rugged Armor Kit is #1 for Strength melee (+10 AP, +40 Armor vs 0-AP +7 Agility)
      if role == "melee" then
        local boots = C.bestEnchants("boots", class, role)
        check(boots[1].name == "Forceful Rugged Armor Kit",
          class .. " melee boots #1 is Forceful Rugged: " .. names(boots))
        local chest = C.bestEnchants("chest", class, role)
        check(chest[1].name == "Greater Stats" and chest[2].name == "Forceful Rugged Armor Kit",
          class .. " melee chest is Greater Stats then Forceful Rugged: " .. names(chest))
      end
      -- Agility & Hunter: Greater Agility #1 on boots, Greater Stats #1 then Forceful #2 on chest
      if role == "agility" or role == "hunter" then
        local boots = C.bestEnchants("boots", class, role)
        check(boots[1].name == "Greater Agility" and boots[2].name == "Speed" and boots[3].name == "Forceful Rugged Armor Kit",
          class .. " " .. role .. " boots: " .. names(boots))
        local chest = C.bestEnchants("chest", class, role)
        check(chest[1].name == "Greater Stats" and chest[2].name == "Forceful Rugged Armor Kit",
          class .. " " .. role .. " chest: " .. names(chest))
      end
      -- Tank: Major Stamina #1 on chest, Greater Stamina #1 on boots with Rugged #3
      if role == "tank" then
        local chest = C.bestEnchants("chest", class, role)
        check(chest[1].name == "Major Stamina" and chest[2].name == "Greater Stats" and chest[3].name == "Rugged Armor Kit",
          class .. " tank chest: " .. names(chest))
        local boots = C.bestEnchants("boots", class, role)
        check(boots[1].name == "Greater Stamina" and boots[2].name == "Speed" and boots[3].name == "Rugged Armor Kit",
          class .. " tank boots: " .. names(boots))
      end
    end
  end
end

-- 4. Spec-specific glove & bracer rankings
do
  check(names(C.bestEnchants("gloves", "MAGE", "caster", 3, "Arcane")) == "Arcane Power, Mystic Rugged Armor Kit, Minor Haste",
    "Arcane Mage gloves: " .. names(C.bestEnchants("gloves", "MAGE", "caster", 3, "Arcane")))
  check(names(C.bestEnchants("gloves", "MAGE", "caster", 3, "Fire")) == "Minor Haste, Mystic Rugged Armor Kit, Arcane Power",
    "Fire Mage gloves: " .. names(C.bestEnchants("gloves", "MAGE", "caster", 3, "Fire")))
  check(names(C.bestEnchants("gloves", "MAGE", "caster", 3, "Frost")) == "Minor Haste, Mystic Rugged Armor Kit, Arcane Power",
    "Frost Mage gloves: " .. names(C.bestEnchants("gloves", "MAGE", "caster", 3, "Frost")))
  check(names(C.bestEnchants("gloves", "WARLOCK", "caster", 3, "Affliction")) == "Mystic Rugged Armor Kit, Minor Haste",
    "Affliction Warlock gloves: " .. names(C.bestEnchants("gloves", "WARLOCK", "caster", 3, "Affliction")))
  check(names(C.bestEnchants("gloves", "WARLOCK", "caster", 3, "Demonology")) == "Mystic Rugged Armor Kit, Minor Haste",
    "Demonology Warlock gloves: " .. names(C.bestEnchants("gloves", "WARLOCK", "caster", 3, "Demonology")))
  check(names(C.bestEnchants("gloves", "WARLOCK", "caster", 3, "Destruction")) == "Minor Haste, Mystic Rugged Armor Kit",
    "Destruction Warlock gloves: " .. names(C.bestEnchants("gloves", "WARLOCK", "caster", 3, "Destruction")))
  check(names(C.bestEnchants("gloves", "SHAMAN", "caster", 3, "Elemental")) == "Natural Power, Mystic Rugged Armor Kit, Minor Haste",
    "Elemental Shaman gloves: " .. names(C.bestEnchants("gloves", "SHAMAN", "caster", 3, "Elemental")))
  check(names(C.bestEnchants("gloves", "DRUID", "caster", 3, "Balance")) == "Arcane Power, Natural Power, Mystic Rugged Armor Kit",
    "Balance Druid gloves: " .. names(C.bestEnchants("gloves", "DRUID", "caster", 3, "Balance")))
  check(names(C.bestEnchants("gloves", "PALADIN", "melee", 3, "Retribution")) == "Holy Power, Superior Strength, Greater Agility",
    "Ret Paladin gloves: " .. names(C.bestEnchants("gloves", "PALADIN", "melee", 3, "Retribution")))
  check(names(C.bestEnchants("gloves", "PALADIN", "tank", 3, "Protection")) == "Holy Power, Superior Strength, Rugged Armor Kit",
    "Prot Paladin gloves: " .. names(C.bestEnchants("gloves", "PALADIN", "tank", 3, "Protection")))
  check(names(C.bestEnchants("gloves", "WARRIOR", "tank", 3, "Protection")) == "Superior Strength, Rugged Armor Kit, Greater Agility",
    "Prot Warrior gloves: " .. names(C.bestEnchants("gloves", "WARRIOR", "tank", 3, "Protection")))
  check(names(C.bestEnchants("gloves", "DRUID", "agility", 3, "Feral Combat")) == "Superior Strength, Greater Agility, Minor Haste",
    "Feral Cat gloves: " .. names(C.bestEnchants("gloves", "DRUID", "agility", 3, "Feral Combat")))
  check(names(C.bestEnchants("gloves", "DRUID", "tank", 3, "Feral Combat")) == "Superior Strength, Rugged Armor Kit, Greater Agility",
    "Feral Bear gloves: " .. names(C.bestEnchants("gloves", "DRUID", "tank", 3, "Feral Combat")))
  check(names(C.bestEnchants("bracer", "PALADIN", "melee", 3, "Retribution")) == "Superior Strength, Greater Spellpower, Greater Strength",
    "Ret Paladin bracers: " .. names(C.bestEnchants("bracer", "PALADIN", "melee", 3, "Retribution")))
end

-- 5. Coverage across all other slots (cloak, bracer, weapon, 2h, shield, neck, head, shoulder, ranged)
do
  for _, class in ipairs(ALL_CLASSES) do
    for _, role in ipairs(D.CLASS_ROLES[class]) do
      for _, kind in ipairs({ "head", "shoulder", "cloak", "chest", "bracer", "boots", "legs" }) do
        local list = C.bestEnchants(kind, class, role, 3)
        check(#list == 3, class .. " " .. role .. " " .. kind .. " has 3 options, got " .. #list .. ": " .. names(list))
      end
      for _, kind in ipairs({ "gloves", "weapon", "2h" }) do
        local list = C.bestEnchants(kind, class, role, 3)
        check(#list >= 2, class .. " " .. role .. " " .. kind .. " has >= 2 options, got " .. #list .. ": " .. names(list))
      end
    end
  end
  check(names(C.bestEnchants("cloak", "PRIEST", "healer")) == "Greater Resistance, Superior Defense, Resistance",
    "Priest healer cloak: " .. names(C.bestEnchants("cloak", "PRIEST", "healer")))
  check(names(C.bestEnchants("shield", "WARRIOR", "tank")) == "Greater Stamina, Lesser Block, Thorium Shield Spike",
    "Warrior tank shield: " .. names(C.bestEnchants("shield", "WARRIOR", "tank")))
  check(names(C.bestEnchants("shield", "SHAMAN", "caster")) == "Greater Stamina, Superior Spirit",
    "Elemental Shaman shield: " .. names(C.bestEnchants("shield", "SHAMAN", "caster")))
  check(names(C.bestEnchants("weapon", "HUNTER", "hunter")) == "Agility, Mighty Intellect",
    "Hunter 1H weapon: " .. names(C.bestEnchants("weapon", "HUNTER", "hunter")))
  check(names(C.bestEnchants("weapon", "MAGE", "caster")) == "Mighty Intellect, Revelation",
    "Mage 1H weapon: " .. names(C.bestEnchants("weapon", "MAGE", "caster")))
  check(names(C.bestEnchants("neck", "ROGUE", "agility")) == "Agility, Strength",
    "Rogue neck: " .. names(C.bestEnchants("neck", "ROGUE", "agility")))
  check(names(C.bestEnchants("ranged", "HUNTER", "hunter")) == "Sniper Scope, Deadly Scope",
    "Hunter ranged: " .. names(C.bestEnchants("ranged", "HUNTER", "hunter")))
end

-- 6. New enchant IDs resolve cleanly in ENCHANT_TEXT and wornEnchant
do
  check(D.ENCHANT_TEXT[863] == "+2% Block", "863 Lesser Block text")
  check(D.ENCHANT_TEXT[1704] == "Deals 20-30 damage on block", "1704 Thorium Shield Spike text")
  check(D.ENCHANT_TEXT[903] == "+3 All Resistances", "903 Cloak Resistance text")
  check(D.ENCHANT_TEXT[927] == "+7 Strength", "927 Bracer Greater Strength text")
  check(D.ENCHANT_TEXT[8492] == "+6 Spell Power, +40 Armor", "8492 Mystic Rugged Armor Kit text")
  check(D.ENCHANT_TEXT[8491] == "+10 Attack Power, +40 Armor", "8491 Forceful Rugged Armor Kit text")
  check(C.wornEnchant("shield", 863).name == "Lesser Block", "wornEnchant shield 863")
  check(C.wornEnchant("shield", 1704).name == "Thorium Shield Spike", "wornEnchant shield 1704")
  check(C.wornEnchant("cloak", 903).name == "Resistance", "wornEnchant cloak 903")
  check(C.wornEnchant("bracer", 927).name == "Greater Strength", "wornEnchant bracer 927")
end

-- 7. Live tooltip UI check on Priest healer: Hands chevron displays Mystic Rugged Armor Kit #1 and Minor Haste #2
do
  P.slash("char")
  run(0.2)
  local tip = C.tipView
  local hands = C.aroundView.slots.hands
  hands.chevron._scripts.OnEnter(hands.chevron)
  check(tip:IsVisible(), "Priest healer hands tip opens")
  check(plain(tip.title:GetText()) == "Best for your Gloves", "Priest hands tip title: " .. plain(tip.title:GetText()))
  check(tip.entries[1] and tip.entries[1].data and tip.entries[1].data.name == "Mystic Rugged Armor Kit",
    "Priest hands tip entry 1 is Mystic Rugged Armor Kit")
  check(tip.entries[2] and tip.entries[2].data and tip.entries[2].data.name == "Minor Haste",
    "Priest hands tip entry 2 is Minor Haste")
  C.hideTip(true)
  P.slash("char")
  check(#FakeGame.tainted(P) == 0 and #P.errors == 0 and #P.blocked == 0, "Priest UI check: zero taint/errors/blocked")
end
