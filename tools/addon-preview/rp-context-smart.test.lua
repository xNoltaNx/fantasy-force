-- Smart Context RP (RpContextSmart.lua) and the wheel's north slice (RpPie, RpPieTalk, RpWheel), on pretend characters
-- (run by kos.test.ts). What you hold or the form you're in is read live, no line contradicts it, and one press says a
-- line for the moment you're in. The oracle at the end judges each line by its own words and rules, written here apart
-- from the module's: it never asks the module whether a line was right.
-- WoW Forever 1.60.1+ (Classic+): ranged weapons sit in the ranged slot (18), as Classic's do.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1797000000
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

-- ---------------------------------------------------------------- the gear --
-- Classic's weapon subclasses (class 2), a shield (class 4, 6) and a held off-hand.
local function weapon(name, sub, equip, subName)
  return { name = name, quality = 3, classID = 2, subclassID = sub, type = "Weapon", sub = subName, equip = equip }
end
local ITEMS = {
  [101] = weapon("Test Staff", 10, "INVTYPE_2HWEAPON", "Staves"),
  [102] = weapon("Test Sword", 7, "INVTYPE_WEAPON", "One-Handed Swords"),
  [103] = weapon("Test Greatsword", 8, "INVTYPE_2HWEAPON", "Two-Handed Swords"),
  [104] = weapon("Test Dagger", 15, "INVTYPE_WEAPON", "Daggers"),
  [105] = weapon("Test Mace", 4, "INVTYPE_WEAPONMAINHAND", "One-Handed Maces"),
  [106] = weapon("Test Maul", 5, "INVTYPE_2HWEAPON", "Two-Handed Maces"),
  [107] = weapon("Test Axe", 0, "INVTYPE_WEAPON", "One-Handed Axes"),
  [108] = weapon("Test Greataxe", 1, "INVTYPE_2HWEAPON", "Two-Handed Axes"),
  [109] = weapon("Test Polearm", 6, "INVTYPE_2HWEAPON", "Polearms"),
  [110] = weapon("Test Claw", 13, "INVTYPE_WEAPON", "Fist Weapons"),
  [111] = weapon("Test Bow", 2, "INVTYPE_RANGED", "Bows"),
  [112] = weapon("Test Rifle", 3, "INVTYPE_RANGEDRIGHT", "Guns"),
  [113] = weapon("Test Crossbow", 18, "INVTYPE_RANGEDRIGHT", "Crossbows"),
  [114] = weapon("Test Wand", 19, "INVTYPE_RANGEDRIGHT", "Wands"),
  [115] = weapon("Test Fishing Pole", 20, "INVTYPE_2HWEAPON", "Fishing Poles"),
  [120] = { name = "Test Shield", quality = 3, classID = 4, subclassID = 6, type = "Armor", sub = "Shields", equip = "INVTYPE_SHIELD" },
  [121] = { name = "Test Orb", quality = 3, classID = 4, subclassID = 0, type = "Armor", sub = "Miscellaneous", equip = "INVTYPE_HOLDABLE" },
}

local function mk(name, class, race, extra)
  local opts = { name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    guild = "Fantasy Force", level = 60, sources = SOURCES, db = {}, items = ITEMS, equipped = {},
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(5)
  return c
end
-- what's worn: main hand, off hand, ranged (item ids, or nil)
local function wear(c, main, off, ranged)
  c.opts.equipped = { [16] = main and { main } or nil, [17] = off and { off } or nil, [18] = ranged and { ranged } or nil }
end

local M = mk("Zulmage", "MAGE")
local S = M.ns.rpContextSmart
check(type(S) == "table", "RpContextSmart.lua loads and is ns.rpContextSmart")

-- ================================================================ PART 1 ==
-- What you hold, and the form you're in
do
  local function eq(main, off, ranged)
    wear(M, main, off, ranged)
    return S.equipment()
  end
  local WANT = {
    { 101, nil, nil, "staff", "Staff", true }, { 102, nil, nil, "sword", "Sword", false }, { 103, nil, nil, "sword", "2H Sword", true },
    { 104, nil, nil, "dagger", "Dagger", false }, { 105, nil, nil, "mace", "Mace", false }, { 106, nil, nil, "mace", "2H Mace", true },
    { 107, nil, nil, "axe", "Axe", false }, { 108, nil, nil, "axe", "2H Axe", true }, { 109, nil, nil, "polearm", "Polearm", true },
    { 110, nil, nil, "fist", "Fist Weapon", false }, { nil, nil, 111, "bow", "Bow", false }, { nil, nil, 112, "gun", "Gun", false },
    { nil, nil, 113, "crossbow", "Crossbow", false }, { nil, nil, 114, "wand", "Wand", false }, { nil, nil, nil, "unarmed", "Unarmed", false },
    { 102, 121, nil, "sword", "Sword + Off-hand", false }, { 102, 120, nil, "sword", "Sword + Shield", false },
    { 104, 121, nil, "dagger", "Dagger + Off-hand", false }, { 102, 104, nil, "sword", "Sword + Dagger", false },
    { 105, 120, nil, "mace", "Mace + Shield", false }, { 115, nil, nil, "other", "Fishing Pole", true },
  }
  for _, w in ipairs(WANT) do
    local e = eq(w[1], w[2], w[3])
    check(e.kind == w[4] and e.label == w[5] and e.isTwoHand == w[6],
      w[5] .. ": got " .. tostring(e.kind) .. " / " .. tostring(e.label) .. " / " .. tostring(e.isTwoHand))
    check(e.hasShield == (w[2] == 120) and e.hasOffhand == (w[2] == 121), w[5] .. ": shield and off-hand")
    check(e.shifted == false and e.noWeapon == false, w[5] .. ": no form")
  end
  -- a mage's staff stays the staff with a wand in the ranged slot; a hunter's bow is what a hunter fights with
  check(eq(101, nil, 114).label == "Staff", "a wand in the ranged slot leaves the staff in hand")
  local H = mk("Zulhunt", "HUNTER")
  wear(H, 108, nil, 111)
  local he = H.ns.rpContextSmart.equipment()
  check(he.kind == "bow" and he.label == "Bow", "a hunter with an axe and a bow: the bow, got " .. tostring(he.label))
  -- the item's data not come yet: from its link, else unknown (never a guess)
  local instant, cinstant = M.env.GetItemInfoInstant, M.env.C_Item.GetItemInfoInstant
  wear(M, 102)
  M.env.GetItemInfoInstant, M.env.C_Item.GetItemInfoInstant = nil, nil
  check(S.equipment().kind == "sword", "no GetItemInfoInstant: from GetItemInfo's subtype")
  local info, cinfo = M.env.GetItemInfo, M.env.C_Item.GetItemInfo
  M.env.GetItemInfo, M.env.C_Item.GetItemInfo = nil, nil
  check(S.equipment().kind == "unknown", "no item data at all: unknown")
  M.env.GetItemInfoInstant, M.env.C_Item.GetItemInfoInstant = instant, cinstant
  M.env.GetItemInfo, M.env.C_Item.GetItemInfo = info, cinfo

  local FORMS = {
    { "Cat Form", "cat", "Cat Form", true, 1 }, { "Bear Form", "bear", "Bear Form", true, 5 }, { "Dire Bear Form", "bear", "Bear Form", true, 8 },
    { "Travel Form", "travel", "Travel Form", true, 3 }, { "Aquatic Form", "aquatic", "Aquatic Form", true, 4 },
    { "Ghost Wolf", "wolf", "Ghost Wolf", true, 16 }, { "Moonkin Form", "moonkin", "Moonkin Form", false, 31 },
    { "Tree of Life", "tree", "Tree of Life", false, 2 },
  }
  for _, f in ipairs(FORMS) do
    M.playerAuras = { f[1] }
    local e = eq(101)
    check(e.shifted == true and e.form == f[2] and e.label == f[3] and e.noWeapon == f[4], f[1] .. ": " .. tostring(e.form) .. " / " .. tostring(e.label))
    M.playerAuras = nil
    M.env.GetShapeshiftFormID = function() return f[5] end
    e = S.equipment()
    check(e.form == f[2] and e.noWeapon == f[4], f[1] .. " by its form number: " .. tostring(e.form))
    M.env.GetShapeshiftFormID = nil
  end
  M.playerAuras = { "Shadowform" }
  check(S.equipment().shifted == false, "Shadowform still holds its staff")
  M.playerAuras = nil
end

-- secrets: anything the game keeps from addons reads as not known, and nothing throws
local SECRET = setmetatable({}, { __eq = function() error("compared a secret") end, __lt = function() error("compared a secret") end,
  __concat = function() error("joined a secret") end, __index = function() error("read a secret") end,
  __tostring = function() error("printed a secret") end, __len = function() error("measured a secret") end })
local function isSecret(v) return rawequal(v, SECRET) end
do
  wear(M, 102, 120)
  M.env.issecretvalue = isSecret
  local id, link, aura = M.env.GetInventoryItemID, M.env.GetInventoryItemLink, M.env.C_UnitAuras.GetAuraDataByIndex
  M.env.GetInventoryItemID = function() return SECRET end
  local e = S.equipment()
  check(e.kind == "sword" and e.hasShield, "the item's number secret: read from its link")
  M.env.GetInventoryItemLink = function() return SECRET end
  e = S.equipment()
  check(e.kind == "unknown" and e.shifted == false, "both secret: unknown")
  M.env.GetInventoryItemID, M.env.GetInventoryItemLink = id, link
  M.env.C_UnitAuras.GetAuraDataByIndex = function(_, i) if i < 4 then return SECRET end end
  M.env.GetShapeshiftFormID = function() return SECRET end
  e = S.equipment()
  check(e.kind == "sword" and e.shifted == false, "auras and the form number secret: the sword, unshifted")
  M.env.C_UnitAuras.GetAuraDataByIndex, M.env.GetShapeshiftFormID = aura, nil
  local instant = M.env.C_Item.GetItemInfoInstant
  M.env.C_Item.GetItemInfoInstant = function() return SECRET, SECRET, SECRET, SECRET, SECRET, SECRET, SECRET end
  M.env.GetItemInfoInstant = M.env.C_Item.GetItemInfoInstant
  check(type(S.equipment().kind) == "string", "item data secret: no throw")
  M.env.C_Item.GetItemInfoInstant, M.env.GetItemInfoInstant = instant, instant
  M.env.issecretvalue = nil
end

-- ================================================================ PART 2 ==
-- No line names a weapon you aren't holding
do
  local fits = S.fitsWeaponAndForm
  wear(M, 102, 121)
  local sword = S.equipment()
  wear(M, 101)
  local staff = S.equipment()
  wear(M, 108)
  local axe = S.equipment()
  wear(M, 105, 120)
  local maceShield = S.equipment()
  wear(M)
  local empty = S.equipment()
  M.playerAuras = { "Cat Form" }
  wear(M, 101)
  local cat = S.equipment()
  M.playerAuras = nil
  local H = mk("Zulbow", "HUNTER")
  wear(H, 108, nil, 111)
  local bow = H.ns.rpContextSmart.equipment()
  local CASES = {
    -- text, sword + orb, staff, 2H axe, mace + shield, bare hands, cat, hunter's bow (with an axe)
    { "spins the staff, eyes blazing. \"Showtime!\"", false, true, false, false, false, false, false },
    { "draws a blade slowly. \"Come, then.\"", true, false, false, false, false, false, false },
    { "Lifts two fingers from a sword hilt.", true, false, false, false, false, false, false },
    { "My axe is thirsty.", false, false, true, false, false, false, true },
    { "raises the shield. \"Behind me!\"", false, false, false, true, false, false, false },
    { "My hammer falls hard.", false, false, false, true, false, false, false },
    { "nocks an arrow to the bow.", false, false, false, false, false, false, true },
    { "checks the rifle's sights.", false, false, false, false, false, false, false },
    { "Twin blades, twice the trouble.", false, false, false, false, false, false, false },
    { "Keep your weapon ready, friend.", true, true, true, true, false, false, true },
    { "Only cold steel ends this.", true, true, true, true, true, false, true },
    -- words that only look like weapons
    { "bows low to you all.", true, true, true, true, true, true, true },
    { "For the Darkspear!", true, true, true, true, true, true, true },
    { "I am a maceless, swordfish-loving bladder of wit.", true, true, true, true, true, true, true },
    { "The elbow of the road, under a rainbow.", true, true, true, true, true, true, true },
  }
  for _, c in ipairs(CASES) do
    for i, eq in ipairs({ sword, staff, axe, maceShield, empty, cat, bow }) do
      check((fits(c[1], eq) and true or false) == c[i + 1], eq.label .. ": \"" .. c[1] .. "\" should be " .. tostring(c[i + 1]))
    end
  end
  -- two swords may say so; a line as a table reads as its text; not known: nothing's ruled out
  wear(M, 102, 102)
  check(fits("Twin blades, twice the trouble.", S.equipment()), "two swords: twin blades")
  check(not fits({ kind = "say", text = "My staff hums." }, sword), "a line's own text is read")
  check(fits("My staff hums.", { kind = "unknown", held = { unknown = true } }), "weapon unknown: the filter rules nothing out")
  check(fits("My staff hums.", { kind = "staff" }) and not fits("My staff hums.", { kind = "sword" }), "a bare { kind } will do")

  local kept = S.filterCandidates({ { text = "My staff hums." }, { text = "My blade sings." }, { text = "Onward." } }, sword)
  check(#kept == 2 and kept[1].text == "My blade sings." and kept[2].text == "Onward.", "filterCandidates keeps what fits, in order")
  -- {weapon} and {edge}: what you hold, in a word
  check(S.fillWeapon("raises the {weapon}.", sword) == "raises the blade.", "{weapon} with a sword")
  check(S.fillWeapon("raises the {weapon}.", staff) == "raises the staff.", "{weapon} with a staff")
  check(S.fillWeapon("lifts the {edge}.", sword, { spec = "frost" }) == "lifts the frost-rimmed blade.", "{edge} for a frost mage")
  check(S.fillWeapon("lifts the {edge}.", axe, { spec = "arms" }) == "lifts the axe.", "{edge} with no school of magic")
  check(S.fillWeapon("raises the {weapon}.", empty) == "raises the fists.", "{weapon} with bare hands")

  -- the rest of the addon's lines keep to it too: Fight from the wheel or /rp, whatever comes out of the bag
  local n = #(M.said or {})
  wear(M, 102, 121)
  for _ = 1, 60 do FakeGame.runSlash(M, "/rp fight", M.chatBox) run(2) end
  check(#M.said > n + 50, "sixty Fight lines went")
  for i = n + 1, #M.said do
    check(not M.said[i].msg:lower():find("%f[%a]staff%f[%A]"), "Fight with a sword in hand says staff: " .. M.said[i].msg)
  end
end

-- ================================================================ PART 3 ==
-- The moment you're in. A scene sets the pretend world; everything it doesn't say is plain: awake, alone, outdoors.
--   scene(c, { zone, sub, indoors, resting, inst = "party" | "raid" | "pvp", combat, dead, ghost, hour, weather, group,
--     raid, merchant, log = { ... } (S.log), hard (seconds since a hard fight), worn = { main, off, ranged }, form,
--     target = { name, player, hostile, dead, race, class, guild, faction, reaction, rank, level, type, under, pet } })
local function scene(c, s)
  local env, t = c.env, s.target
  wear(c, table.unpack(s.worn or {}, 1, 3))
  c.playerAuras = s.form and { s.form } or nil
  c.targetName, c.targetNpc, c.targetHostile, c.targetDead = t and t.name, t and not t.player or nil, t and t.hostile, t and t.dead
  c.targetRace, c.targetClass, c.targetGuild = t and t.race, t and t.class, t and t.guild
  c.resting, c.inInstance, c.instanceType = s.resting or false, s.inst ~= nil, s.inst
  -- unlocked: a fight as it starts, before the lockdown (in it the game takes no chat from addons)
  c.combat, c.group = s.combat and not s.unlocked or false, s.group and { members = s.group, raid = s.raid } or nil
  env.UnitAffectingCombat = function(u) return u == "player" and (s.combat or c.combat) or false end
  env.GetRealZoneText = function() return s.zone or "Durotar" end
  env.GetZoneText = env.GetRealZoneText
  env.GetSubZoneText = function() return s.sub or "" end
  env.GetMinimapZoneText = env.GetSubZoneText
  env.IsIndoors = function() return s.indoors or false end
  env.GetGameTime = function() return s.hour or 12, 0 end
  env.GetWeatherInfo = function() return s.weather or 0, s.weather and 0.5 or 0 end
  env.UnitIsDeadOrGhost = function(u)
    if u == "player" then return s.dead or s.ghost or false end
    if u == "target" then return t and t.dead or false end
    return false
  end
  env.UnitIsGhost = function(u) return u == "player" and s.ghost or false end
  env.UnitReaction = function() return t and (t.reaction or (t.hostile and 2 or 5)) or nil end
  env.UnitIsFriend = function() return t ~= nil and not t.hostile and t.reaction ~= 4 end
  env.UnitIsEnemy = function() return t ~= nil and t.hostile or false end
  env.UnitClassification = function() return t and (t.rank or "normal") or nil end
  env.UnitCreatureType = function() return t and t.type or nil end
  env.UnitPlayerControlled = function() return t ~= nil and (t.player or t.pet) or false end
  env.UnitIsInMyGuild = function(u) return u == "target" and t ~= nil and t.guild == "Fantasy Force" end
  env.UnitInParty = function(u)
    for _, m in ipairs(u == "target" and t and s.group or {}) do if m.name == t.name then return true end end
    return false
  end
  env.UnitInRaid = function() return nil end
  env.IsMounted = function() return s.mounted or false end
  env.UnitChannelInfo = function(u) if u == "player" and s.fishing then return "Fishing" end end
  env.UnitPower = function(u) return u == "party2" and s.healerMana or 100 end
  env.UnitPowerMax = function() return 100 end
  c.ns.RpMemory.lastWipe = nil
  env.UnitFactionGroup = function(u) if u == "target" then return t and t.faction end return c.opts.faction end
  env.UnitLevel = function(u) if u == "target" then return t and t.level or 60 end return c.opts.level or 60 end
  env.C_TooltipInfo = { GetUnit = function() return { lines = { { leftText = t and t.name }, { leftText = t and t.under or "Level 60" } } } end }
  local rp_, Mem, CS = c.ns.rp, c.ns.RpMemory, c.ns.RpContextSignals
  rp_.merchantOpen, rp_.merchantName, rp_.lastMerchantAt = s.merchant and true or false, s.merchant, nil
  Mem.lastHardFight = s.hard and { at = now - s.hard, minSelfPct = s.hardPct or 20, minGroupPct = 40, groupDeaths = 0, foe = s.hardFoe } or nil
  CS.resurrectedAt, c.ns.rpContextSmart.log = nil, {}
  for k, sec in pairs(s.log or {}) do c.ns.rpContextSmart.log[k] = type(sec) == "number" and now - sec or sec end
end

local GUILDIE = { name = "Vexla", player = true, race = { "Orc", "Orc" }, class = "WARRIOR", guild = "Fantasy Force" }
local STRANGER = { name = "Moontusk", player = true, race = { "Tauren", "Tauren" }, class = "DRUID" }
local ENEMY = { name = "Aldric", player = true, hostile = true, race = { "Human", "Human" }, class = "PALADIN", faction = "Alliance" }
local BARON = { name = "Baron Rivendare", hostile = true, rank = "elite", level = 62, type = "Undead" }
local PARTY = { { name = "Vexla", class = "WARRIOR", guild = "Fantasy Force" }, { name = "Tharn", class = "PRIEST" } }
local STRAT = { zone = "Stratholme", inst = "party" }
local function with(base, more)
  local out = {}
  for k, v in pairs(base) do out[k] = v end
  for k, v in pairs(more) do out[k] = v end
  return out
end
do
  local WANT = {
    { "dead", { dead = true, target = GUILDIE } }, { "dead", with(STRAT, { ghost = true, target = BARON, combat = true }) },
    { "fallen", with(STRAT, { target = with(GUILDIE, { dead = true }), combat = true }) },
    { "boss", with(STRAT, { target = BARON }) }, { "boss", with(STRAT, { target = BARON, combat = true }) },
    { "boss", { zone = "Hyjal Summit", inst = "raid", target = { name = "Bandalar", hostile = true, rank = "worldboss", level = -1 } } },
    { "boss", { target = { name = "Some New Horror", hostile = true, rank = "elite", level = -1 } } },
    { "boss", { zone = "Molten Core", inst = "raid", target = { name = "Majordomo Executus", reaction = 4, rank = "worldboss" } } },
    -- half a boss's name is not a boss
    { "foe", { zone = "Dire Maul", inst = "party", target = { name = "Gordok Brute", hostile = true, rank = "elite", type = "Humanoid" } } },
    { "foe", { target = { name = "Hakkari Shadowcaster", hostile = true, rank = "elite", type = "Humanoid" }, combat = true } },
    { "pvp", { target = ENEMY } }, { "pvp", { target = ENEMY, resting = true, zone = "Gadgetzan" } }, { "pvp", { target = with(ENEMY, { level = -1 }), combat = true } },
    { "foe", { target = { name = "Venture Miner", hostile = true, type = "Humanoid" }, combat = true } },
    { "foe", { target = { name = "Plainstrider", reaction = 4, hostile = true, type = "Beast" } } },
    { "rally", { combat = true } }, { "rally", { combat = true, target = GUILDIE, group = PARTY } },
    { "revived", { log = { rose = 5, raised = true } } }, { "risen", { log = { rose = 5, raised = false } } },
    { "victory", { hard = 10 } }, { "victory", with(STRAT, { hard = 10, target = GUILDIE, group = PARTY }) },
    { "victory", with(STRAT, { target = with(BARON, { dead = true }) }) },
    -- never a victory: long past, lost, died in it, or home in town
    { "world", { hard = 100 } }, { "world", { hard = 10, log = { lost = 8 } } }, { "world", { hard = 10, hardPct = 0 } },
    { "rest", { hard = 10, resting = true, zone = "Orgrimmar" } }, { "rest", { log = { rose = 5, raised = true }, resting = true, zone = "Orgrimmar" } },
    { "vendor", { zone = "Orgrimmar", resting = true, target = { name = "Zargh", under = "Butcher" } } },
    { "vendor", { zone = "Orgrimmar", resting = true, merchant = "Zargh" } },
    -- goblins sell to anyone: neutral, and no enemy
    { "vendor", { zone = "Gadgetzan", resting = true, target = { name = "Vizzklick", reaction = 4, under = "Tailoring Supplies" } } },
    { "folk", { zone = "Orgrimmar", resting = true, target = { name = "Karolek", under = "Expert Leatherworking Trainer" } } },
    { "folk", { zone = "Orgrimmar", resting = true, target = { name = "Xon'cha", under = "Stable Master" } } },
    { "folk", { zone = "Orgrimmar", resting = true, target = { name = "Orgrimmar Grunt" } } },
    { "friend", { target = STRANGER } }, { "friend", { target = GUILDIE, resting = true, zone = "Orgrimmar" } },
    { "friend", with(STRAT, { target = GUILDIE, group = PARTY }) },
    { "instance", STRAT }, { "instance", { zone = "Warsong Gulch", inst = "pvp" } }, { "instance", { zone = "Barrow Deeps", inst = "raid", indoors = true } },
    { "rest", { zone = "Orgrimmar", resting = true } }, { "rest", { zone = "The Barrens", sub = "The Crossroads", resting = true, indoors = true } },
    -- just wiped, in a dungeon or together outside; not for ever, not since a win, not alone, and never over a boss in your sights
    { "wipe", with(STRAT, { log = { lost = 8 }, group = PARTY }) }, { "wipe", with(STRAT, { log = { lost = 100 }, group = PARTY }) },
    { "wipe", { log = { lost = 8 }, group = PARTY } }, { "wipe", with(STRAT, { log = { lost = 8 }, group = PARTY, target = GUILDIE }) },
    { "instance", with(STRAT, { log = { lost = 130 }, group = PARTY }) }, { "instance", with(STRAT, { log = { lost = 80, won = 60 }, group = PARTY }) },
    { "boss", with(STRAT, { log = { lost = 8 }, group = PARTY, target = BARON }) }, { "world", { log = { lost = 8 } } },
    -- the healer dry, in a dungeon; not out on the road
    { "healer_mana", with(STRAT, { group = PARTY, healerMana = 20 }) }, { "instance", with(STRAT, { group = PARTY, healerMana = 80 }) },
    { "world", { group = PARTY, healerMana = 20 } }, { "wipe", with(STRAT, { log = { lost = 8 }, group = PARTY, healerMana = 20 }) },
    -- a line in the water, or a pole in hand, in town too; a fight comes first
    { "fishing", { zone = "Feralas", fishing = true } }, { "fishing", { zone = "Feralas", worn = { 115 } } },
    { "fishing", { zone = "Orgrimmar", resting = true, fishing = true } }, { "rally", { fishing = true, combat = true } },
    { "friend", { fishing = true, target = GUILDIE } },
    -- in the saddle, outdoors; not in town, a fight or under a roof
    { "mounted", { zone = "Durotar", mounted = true } }, { "rally", { mounted = true, combat = true } }, { "world", { mounted = true, indoors = true } },
    { "rest", { zone = "Orgrimmar", resting = true, mounted = true } },
    { "world", { zone = "Durotar" } }, { "world", { zone = "Zephras Isle" } }, { "world", { zone = "Riverglades", target = { name = "Vexla's Wolf", pet = true } } },
  }
  for i, w in ipairs(WANT) do
    scene(M, w[2])
    local ctx = S.detect()
    check(ctx.kind == w[1], "scene " .. i .. " (" .. tostring(w[2].zone) .. ", " .. tostring(w[2].target and w[2].target.name) .. "): " .. w[1] .. ", got " .. tostring(ctx.kind))
    check(type(ctx.label) == "string" and ctx.label ~= "" and type(ctx.reason) == "string" and type(ctx.priority) == "number" and ctx.sit and ctx.eq,
      "scene " .. i .. ": label, reason, priority, sit and gear")
  end
  scene(M, with(STRAT, { target = BARON, worn = { 102, 121 } }))
  check(S.describe() == "Baron Rivendare (Stratholme) \194\183 Sword + Off-hand", "the mock's own readout: " .. S.describe())
  -- targeting yourself is targeting nobody
  scene(M, { target = { name = "Zulmage", player = true } })
  check(S.detect().kind == "world", "yourself targeted: the world")

  -- the events behind it, as the game sends them
  scene(M, {})
  M.fire("PLAYER_DEAD")
  M.fire("RESURRECT_REQUEST", "Tharn")
  run(3)
  M.fire("PLAYER_ALIVE")
  check(S.detect().kind == "revived", "raised by somebody: thanks")
  scene(M, {})
  M.fire("PLAYER_DEAD")
  scene(M, { ghost = true, log = { died = 0 } })
  M.fire("PLAYER_ALIVE") -- the spirit let go: no rise
  check(S.detect().kind == "dead" and S.log.rose == nil, "a spirit let go is still dead")
  scene(M, { log = { died = 30 } })
  M.fire("PLAYER_UNGHOST")
  check(S.detect().kind == "risen", "walked back: risen, with nobody to thank")
  run(60)
  check(S.detect().kind == "world", "a minute on, it's old news")
  scene(M, STRAT)
  M.fire("ENCOUNTER_END", 484, "Baron Rivendare", 1, 5, 1)
  check(S.detect().kind == "victory", "a boss down: victory")
  M.fire("ENCOUNTER_END", 484, "Baron Rivendare", 1, 5, 0)
  check(S.detect().kind == "wipe", "then a wipe: no victory")
  scene(M, with(STRAT, { group = PARTY }))
  M.ns.RpMemory.lastWipe = { at = now - 20, survived = true, groupSize = 5 }
  check(S.detect().kind == "wipe", "a wipe on trash, which the game sends no word of: RpMemory saw it")
  M.ns.RpMemory.lastWipe = nil
end

-- an Alliance player against the Horde: never a word against their own side
do
  local H = mk("Aldwyn", "WARRIOR", { "Human", "Human" }, { faction = "Alliance" })
  local Sa, voices = H.ns.rpContextSmart, H.ns.RpVoices.VOICES
  local foe = { name = "Grommok", player = true, hostile = true, race = { "Orc", "Orc" }, class = "WARRIOR", faction = "Horde" }
  for _, v in ipairs(voices) do
    H.ns.rp.setVoice(v.key)
    scene(H, { zone = "Elwynn Forest", target = foe, worn = { 103 } })
    for _ = 1, 8 do
      local ctx = Sa.detect()
      local line = Sa.pick(ctx)
      check(ctx.kind == "pvp" and line and not line.text:lower():find("alliance", 1, true), v.key .. ", at an orc: " .. tostring(line and line.text))
      check(not line.text:lower():find("%f[%a]staff%f[%A]") and not line.text:lower():find("%f[%a]axe%f[%A]"), v.key .. ", a greatsword in hand: " .. line.text)
      Sa.saidN = Sa.saidN + 1
      Sa.said[line.text] = Sa.saidN
    end
  end
end

-- every answer the game could give kept secret, one at a time and all at once: no throw, never a guess at a side
do
  local READS = { "UnitExists", "UnitName", "UnitIsPlayer", "UnitIsDeadOrGhost", "UnitCanAttack", "UnitIsFriend", "UnitIsEnemy", "UnitReaction",
    "UnitClassification", "UnitLevel", "UnitCreatureType", "UnitIsUnit", "UnitInParty", "UnitInRaid", "UnitIsInMyGuild", "UnitFactionGroup",
    "UnitAffectingCombat", "InCombatLockdown", "IsResting", "IsIndoors", "IsInInstance", "GetRealZoneText", "GetZoneText", "GetSubZoneText",
    "GetMinimapZoneText", "GetInventoryItemID", "GetInventoryItemLink", "UnitIsGhost", "IsInRaid", "IsInGroup", "GetNumGroupMembers",
    "UnitPlayerControlled", "UnitPowerType", "UnitHealth", "UnitHealthMax", "GetGameTime", "IsMounted", "UnitChannelInfo", "UnitPower", "UnitPowerMax",
    "UnitOnTaxi", "GetGuildInfo" }
  M.env.issecretvalue = isSecret
  local function keep(names)
    local was = {}
    for _, n in ipairs(names) do
      was[n] = M.env[n] or false
      M.env[n] = function() return SECRET end
    end
    local ok, ctx = pcall(S.detect)
    local said, why = pcall(function() return S.pick(ctx) end)
    for n, fn in pairs(was) do M.env[n] = fn or nil end
    return ok, ctx, said, why
  end
  for _, s in ipairs({ with(STRAT, { target = BARON, combat = true }), { target = ENEMY }, { target = GUILDIE, resting = true, zone = "Orgrimmar" }, {} }) do
    for _, n in ipairs(READS) do
      scene(M, s)
      local ok, ctx, said, why = keep({ n })
      check(ok, n .. " secret: detect threw " .. tostring(ctx))
      check(said and why ~= nil, n .. " secret: no line (" .. tostring(why) .. ")")
      if s.target and s.target.hostile then check(ctx.kind ~= "friend" and ctx.kind ~= "folk", n .. " secret: an enemy read as a friend") end
    end
    scene(M, s)
    local ok, ctx, said, why = keep(READS)
    check(ok and ctx.kind == "world" and said and why ~= nil, "everything secret: a plain line for the road (" .. tostring(ctx and ctx.kind or ctx) .. ", " .. tostring(why) .. ")")
  end
  M.env.issecretvalue = nil
end

-- ============================================================ NORTH SLICE ==
-- Talk, at 12:00: flick and let go (or click it) for Smart Context; push on (or hover it) for the Talk pie.
do
  local KNOWN = { ["Conjure Water"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true, ["Portal: Thunder Bluff"] = true,
    ["Conjure Food"] = true, ["Teleport: Orgrimmar"] = true, ["Slow Fall"] = true, ["Mage Armor"] = true }
  local CX, CY = 720, 430
  local function tick(c, sec)
    for _ = 1, math.floor(sec * 60 + 0.5) do run(1 / 60) FakeGame.update(c, 1 / 60) end
  end
  local function sliceFor(c, key)
    for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.sit.key == key and b.p > 0 then return b end end
    error("no " .. key .. " slice", 2)
  end
  local function centre(c, f)
    local l, b, w, h = FakeGame.rect(c, f)
    return l + w / 2, b + h / 2
  end
  local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
  local function away(c) mouse(c, CX, CY) tick(c, 0.6) end
  local function tap(c)
    mouse(c, CX, CY)
    FakeGame.keyDown(c, "T")
    FakeGame.keyUp(c, "T")
    tick(c, 0.4)
  end
  local function tipText(c) return tostring(c.env.GameTooltip._text) .. "\n" .. table.concat(c.env.GameTooltip._lines or {}, "\n") end
  -- one press of Smart Context went, for the moment it is; the wheel shut, no settings window opened
  local function fired(c, what, press)
    local Sm, n = c.ns.rpContextSmart, #(c.said or {})
    local before = Sm.saidN
    press()
    if c.combat then check(Sm.saidN == before and FakeGame.combatNoted(c, n), what .. ": the one note")
    else check(Sm.saidN == before + 1 and #(c.said or {}) > n, what .. ": one Smart Context line went") end
    check(not c.ns.rpWheel.shown() and not c.ns.rpPieRing.isOpen(), what .. ": the wheel closes")
    local rp_ = c.ns.rp
    check(not (rp_.edit and rp_.edit.frame and rp_.edit.frame:IsShown()), what .. ": no settings window")
    check(#c.blocked == 0 and #FakeGame.tainted(c) == 0, what .. ": nothing blocked, nothing tainted")
    away(c)
  end

  for _, layout in ipairs({ "bubble", "ring" }) do
    local N = mk("Zulnorth " .. layout, "MAGE", nil, { known = KNOWN, gamepad = true })
    local W, G, rp_, Sm = N.ns.rpWheel, N.ns.rpPieRing, N.ns.rp, N.ns.rpContextSmart
    G.setLayout(layout)
    scene(N, with(STRAT, { target = BARON, worn = { 102, 121 }, group = PARTY }))

    -- ten slices or fewer as before: nothing added to the wheel
    tap(N)
    local keys = {}
    for _, s in ipairs(W.list) do keys[#keys + 1] = s.key end
    check(table.concat(keys, ","):find("^talk,water,conjure,portal,teleport,intellect,slowfall,armor,hearthstone") and not table.concat(keys, ","):find("context", 1, true),
      "the same slices, none added: " .. table.concat(keys, ","))
    local talk = sliceFor(N, "talk")
    check(math.abs(talk.spot.x) < 1 and talk.spot.y > 0, "Talk is at the north")
    -- the pip: on Talk alone, small, at its top right, taking no mouse
    local pip = talk.contextPip
    check(pip and pip:IsShown() and pip:GetWidth() == 14 and pip:GetHeight() == 14, "Talk wears the 14 by 14 pip")
    check(tostring(pip:GetTexture()):find("RpContextPip", 1, true), "its own picture: " .. tostring(pip:GetTexture()))
    local point, on, rel = pip:GetPoint()
    check(on == talk.ring and tostring(rel or point):find("TOPRIGHT", 1, true), "at the slice's top right")
    for _, b in ipairs(W.slices) do
      if b ~= talk and b.sit then check(not (b.contextPip and b.contextPip:IsShown()), "no pip on " .. b.sit.key) end
    end

    -- hover: the Talk pie fans out, and the tooltip stays up saying what a click would fire
    mouse(N, centre(N, talk))
    talk._scripts.OnEnter(talk)
    tick(N, 0.5)
    check(G.isOpen() and G.cur.slice == talk and G.cur.mode == "tap", layout .. ": hover opens the Talk pie")
    local tip = tipText(N)
    check(N.env.GameTooltip:IsShown() and tip:find("Smart Context: Baron Rivendare (Stratholme) \194\183 Sword + Off-hand", 1, true), "the tooltip, live: " .. tip)
    check(tip:find("Click or quick flick North: fire Smart Context", 1, true) and tip:find("Hover/push deeper: open Talk wheel \194\183 Right-click: Voice Settings", 1, true),
      "the tooltip's two hints: " .. tip)
    -- it follows what happens: another target, a weapon swap
    scene(N, with(STRAT, { target = GUILDIE, worn = { 101 }, group = PARTY }))
    tick(N, 0.6)
    tip = tipText(N)
    check(tip:find("Smart Context: Vexla (Stratholme) \194\183 Staff", 1, true), "the tooltip moves with you: " .. tip)
    -- off Talk onto another slice, the hover's pie folds
    talk._scripts.OnLeave(talk)
    local water = sliceFor(N, "water")
    water._scripts.OnEnter(water)
    tick(N, 0.4)
    check(not G.isOpen() and W.shown(), "on to another slice: Talk folds, the wheel stays")
    water._scripts.OnLeave(water)

    -- left-click: fires, hovered or not, its pie out or not
    talk._scripts.OnEnter(talk)
    tick(N, 0.4)
    mouse(N, centre(N, talk))
    fired(N, layout .. ", left-click on Talk", function() check(FakeGame.mouseClick(N) == talk, "the click lands on Talk") end)
    check(Sm.last.ctx.kind == "friend" and Sm.last.ctx.target.name == "Vexla", "for the moment it was: " .. Sm.last.ctx.kind)

    -- right-click: voice settings, nothing said
    tap(N)
    talk = sliceFor(N, "talk")
    mouse(N, centre(N, talk))
    local n = #(N.said or {})
    FakeGame.mouseClick(N, "RightButton")
    tick(N, 0.3)
    check(rp_.edit and rp_.edit.frame and rp_.edit.frame:IsShown() and not W.shown(), layout .. ", right-click: RP Voice settings, the wheel shut")
    check(N.ns.rpSpells.frame:IsShown() and N.ns.rpSpells.filter == "talk", "with Talk's own list beside it")
    check(#(N.said or {}) == n, "and nothing said")
    rp_.edit.frame:Hide()
    away(N)

    -- held: flick north and let go on Talk, in a fight or not
    for _, fight in ipairs({ false, true }) do
      if fight then
        FakeGame.enterCombat(N)
        scene(N, with(STRAT, { target = BARON, combat = true, worn = { 102, 121 }, group = PARTY }))
      end
      local how = layout .. (fight and ", in a fight" or "")
      mouse(N, CX, CY)
      FakeGame.keyDown(N, "T")
      tick(N, 1 / 30)
      talk = sliceFor(N, "talk")
      mouse(N, CX + talk.spot.x * 0.7, CY + talk.spot.y * 0.7)
      tick(N, 1 / 30)
      fired(N, how .. ", a quick flick north", function() FakeGame.keyUp(N, "T") end)

      -- right onto the slice, its pie already out
      mouse(N, CX, CY)
      FakeGame.keyDown(N, "T")
      tick(N, 0.3)
      talk = sliceFor(N, "talk")
      mouse(N, CX + talk.spot.x * 0.5, CY + talk.spot.y * 0.5)
      tick(N, 1 / 60)
      local r = math.sqrt(talk.spot.x ^ 2 + talk.spot.y ^ 2)
      mouse(N, CX + talk.spot.x * (r + 12) / r, CY + talk.spot.y * (r + 12) / r)
      tick(N, 0.3)
      check(G.isOpen(), how .. ": pushed past, the Talk pie is out")
      mouse(N, centre(N, talk))
      tick(N, 0.1)
      fired(N, how .. ", let go on Talk with its pie out", function() FakeGame.keyUp(N, "T") end)

      -- pushed on to one of its buckets: that bucket, as ever, and Smart Context keeps quiet
      mouse(N, CX, CY)
      FakeGame.keyDown(N, "T")
      tick(N, 0.3)
      talk = sliceFor(N, "talk")
      mouse(N, CX + talk.spot.x * 0.5, CY + talk.spot.y * 0.5)
      tick(N, 1 / 60)
      mouse(N, CX + talk.spot.x * (r + 12) / r, CY + talk.spot.y * (r + 12) / r)
      tick(N, 0.3)
      local yes
      for _, rb in ipairs(G.buttons) do if rb.item and rb.item.sit and rb.item.sit.key == "yes" then yes = rb end end
      check(yes, how .. ": Yes is on the Talk pie")
      mouse(N, centre(N, yes))
      tick(N, 0.1)
      local before
      n, before = #(N.said or {}), Sm.saidN
      FakeGame.keyUp(N, "T")
      check((fight and FakeGame.combatNoted(N, n) or not fight and #(N.said or {}) > n) and Sm.saidN == before,
        how .. ": pushed on to Yes, Yes is said (in a fight: the one note) and Smart Context isn't")
      W.close(true)
      away(N)
    end
    check(#N.blocked == 0 and #FakeGame.tainted(N) == 0, layout .. ": nothing blocked, nothing tainted")
    check(#(N.env.UISpecialFrames or {}) == 0, layout .. ": in UISpecialFrames: " .. table.concat(N.env.UISpecialFrames or {}, ", "))
  end

  -- a fast flick that lands in the Talk pie's middle, where nothing is picked: Smart Context. Resting there: nothing
  local Q = mk("Zulquick", "MAGE", nil, { known = KNOWN, gamepad = true })
  local G, Sm = Q.ns.rpPieRing, Q.ns.rpContextSmart
  scene(Q, {})
  local function intoMiddle(rest)
    mouse(Q, CX, CY)
    FakeGame.keyDown(Q, "T")
    tick(Q, 1 / 30)
    local talk = sliceFor(Q, "talk")
    local r = math.sqrt(talk.spot.x ^ 2 + talk.spot.y ^ 2)
    mouse(Q, CX + talk.spot.x * 0.5, CY + talk.spot.y * 0.5)
    tick(Q, 1 / 60)
    mouse(Q, CX + talk.spot.x * (r + 12) / r, CY + talk.spot.y * (r + 12) / r)
    tick(Q, 1 / 30)
    mouse(Q, G.ringCentre())
    tick(Q, rest)
  end
  intoMiddle(1 / 60)
  fired(Q, "a fast flick into the Talk pie's middle", function() FakeGame.keyUp(Q, "T") end)
  intoMiddle(0.8)
  local n, before = #(Q.said or {}), Sm.saidN
  FakeGame.keyUp(Q, "T")
  check(#(Q.said or {}) == n and Sm.saidN == before and not Q.ns.rpWheel.shown(), "resting in the middle, then let go: nothing, as ever")

  -- /rp context, and /rp smart; the game's own list of slash commands keeps the one /rp
  local list, count = Q.env.SlashCmdList, 0
  for _, word in ipairs({ "/rp context", "/rp smart", "/rp CONTEXT" }) do
    before = Sm.saidN
    FakeGame.runSlash(Q, word, Q.chatBox)
    check(Sm.saidN == before + 1, word .. " fires it")
    run(2)
  end
  for i = 1, 20 do for k in pairs(list) do if Q.env["SLASH_" .. k .. i] == "/rp" then count = count + 1 end end end
  check(count == 1, "one /rp command, got " .. count)
end

-- the pip's file: 64 by 64, 32 bits, uncompressed, from the bottom left
do
  local info = MEDIA_TGA_INFO and MEDIA_TGA_INFO["RpContextPip.tga"]
  check(info and info.imgType == 2 and info.width == 64 and info.height == 64 and info.bpp == 32 and info.desc == 8, "RpContextPip.tga: a plain 64 by 64 RGBA")
  check(#HOST_readMedia("RpContextPip.tga") == 18 + 64 * 64 * 4, "RpContextPip.tga: whole")
end

-- its source: plain ASCII, no UISpecialFrames, and nothing of the game's assigned
for _, f in ipairs(SOURCES) do
  if f.name == "RpContextSmart.lua" then
    check(not f.src:find("[\128-\255]"), "RpContextSmart.lua is plain ASCII")
    check(not f.src:find("UISpecialFrames", 1, true) and not f.src:find("_G[", 1, true) and not f.src:find("SlashCmdList%s*[%[%.]"), "it writes to nothing of the game's")
    check(not f.src:find("hooksecurefunc", 1, true) and not f.src:find("setglobal", 1, true), "and hooks nothing of the game's")
  end
end

-- ================================================================ PART 4 ==
-- The oracle: ten thousand presses, each judged by what was said against what was going on. Its words and rules are its
-- own: a line is right when nothing in it is wrong for the scene, and something in it belongs there.
local REPORT = rawget(_G, "OUT") or function() end -- (a run by hand lists every line it heard)

local function has(s, list)
  for _, w in ipairs(list) do
    if w:find("[^%a']") then
      if s:find(w) then return w end
    elseif s:find("%f[%a]" .. w .. "%f[%A]") then return w end
  end
  return nil
end

-- What each kind of gear may never say.
local ARMS = {
  staff = { "staff", "staves" }, sword = { "sword", "swords", "greatsword", "longsword" }, blade = { "blade", "blades", "hilt", "scabbard", "sheathe", "unsheathe", "sheathes", "unsheathes", "pommel" },
  dagger = { "dagger", "daggers", "knife", "knives" }, mace = { "mace", "maces", "hammer", "hammers", "warhammer" }, axe = { "axe", "axes" },
  polearm = { "polearm", "spear", "spears", "halberd" }, bow = { "bow", "quiver", "arrow", "arrows", "bowstring" }, gun = { "gun", "guns", "rifle", "rifles" },
  crossbow = { "crossbow", "crossbows" }, wand = { "wand", "wands" }, shield = { "shield", "shields" },
}
local MAY = {
  staff = { "staff" }, sword = { "sword", "blade" }, dagger = { "dagger", "blade" }, swordshield = { "sword", "blade", "shield" }, axe = { "axe" },
  bow = { "bow", "axe" }, mace = { "mace" }, maceshield = { "mace", "shield" }, paws = {},
}
local function wrongArms(s, gear)
  local may = {}
  for _, k in ipairs(MAY[gear]) do may[k] = true end
  for k, list in pairs(ARMS) do
    local w = not may[k] and has(s, list)
    if w then return w end
  end
  if gear == "paws" then return has(s, { "weapon", "weapons", "steel" }) end
  return nil
end

local RAIDING = { "pull", "pulls", "boss", "bosses", "wipe", "wipes", "dungeon", "dungeons", "raid", "raids", "trash", "corridor", "loot", "next room", "next pack" }
local DESERT = { "leaves", "foliage", "golden trees", "harvest", "harvests" } -- nor any raid talk, on the road alone
for _, w in ipairs(RAIDING) do DESERT[#DESERT + 1] = w end
local SADDLED = { "boots", "sits on", "kneels", "stroll", "strolls", "stretch", "campfire" } -- on foot, from the saddle
for _, w in ipairs(DESERT) do SADDLED[#SADDLED + 1] = w end
local UNDER_SKY = { "sky", "campfire", "tavern", "inn", "breeze", "sunrise", "sunset", "sunlight", "sunshine", "horizon", "open road", "clouds", "starlight", "moonlight", "meadow" }
local KIND = { "welcome", "well met", "thank you", "thanks", "greetings", "hello", "good to see", "glad" }
local ALIVE = { "back again", "thanks", "thank", "rez", "alive", "grin", "grins", "laughs", "ready", "rises", "chuckles", "revival", "gratitude" }
-- their own pulse; an orc's warm heartbeat, or a year that exhales, is another matter
local PULSES = { "my breath", "my heartbeat", "my pulse", "my lungs", "sweat", "draws a breath", "still breathing", "breath in the lungs" }
local PULSES_DONE = { "exhales", "inhales", "breath", "breathes", "blushes", "sweat" } -- in what they do
-- A dungeon's insides out on the road, and the road inside a dungeon.
local INSIDE = { "cavern", "stronghold", "archway", "next room" }
local OUTSIDE = { "on the trail", "on da trail", "the ridge", "da ridge", "in the sun", "in da sun", "savanna", "bloodhoof" }
-- Cheering on whoever's beside you: never the foe you've targeted (@ is their name). And an answer when nobody spoke.
local ALLY = { "beside @", "strike hard, @", "front, @", "sharp, @", "stay close, @", "stay safe", "steady, @", "back closely", "hostiles", "let us clear", "let us prevail",
  "break their ranks", "smash their ranks", "their stance", "focus fire", "uninvited guests" }
local ANSWERS = { "all good", "no worries", "no sweat", "no harm", "well said", "well struck", "that one", "dat one", "mighty cheer", "grand cheer" }
local GARBLED = { "ogar is ours to take", "zug zug of it", "my dabu", "give dabu", "sincere dabu", "earth mother are", "earth mother watch%.", "thanks all for", "dabu all" }

-- What belongs: a scene's own words (any one of them).
local STRATHOLME = { "stratholme", "scourge", "ash", "ashes", "hall", "halls", "corridor", "corridors", "stone", "stones", "torchlight", "torches", "vaults", "vault",
  "depths", "down here", "deep", "dungeon", "undead", "dead", "city", "burning", "fires", "smoke", "lordaeron", "plague", "crypt", "festival", "square", "gauntlet", "arthas",
  "light", "graves", "cobbles", "streets", "gate", "service entrance", "slaughter", "ziggurat", "baron", "rivendare" }
local TOWN = { "orgrimmar", "valley", "city", "town", "street", "streets", "market", "square", "gate", "gates", "walls", "wall", "hearth", "roof", "lantern", "lanterns", "shop", "shops",
  "banner", "banners", "forge", "anvil", "home", "horde", "warchief", "thrall", "drag", "haven", "shelter", "rest", "stroll", "seat", "chair", "bench", "floor", "door", "doors", "room",
  "rooms", "table", "plaza", "promenade", "civilization", "auction", "bustling", "crowd", "bank", "gear", "supplies", "restock", "trade", "stands", "sits", "sit", "orc", "orcs",
  "indoors", "window", "corners", "strap", "sigh" }
local WILDS = { "durotar", "zephras", "isle", "stone", "stones", "sand", "sands", "road", "roads", "trail", "trails", "path", "land", "lands", "view", "cliff", "cliffs", "coast", "surf", "sea",
  "sky", "skies", "sun", "air", "wind", "winds", "noon", "midday", "day", "daylight", "horizon", "earth", "ground", "rock", "rocks", "canyon", "scorpid", "scorpids", "heat", "dust", "wilds",
  "autumn", "leaves", "harvest", "desert", "mile", "miles", "island", "islands", "clouds", "cloud", "edge", "drop", "pylon", "pylons", "elementals", "spires", "floating", "journey",
  "map", "boots", "water", "season", "weather", "place", "country", "crags", "red", "orgrimmar", "quilboar", "quillboar", "razor", "afternoon", "hour", "fall", "skyborne", "feathers", "tiragarde" }
local TRADE = { "food", "fresh", "freshest", "shelves", "stall", "show me what", "coin", "coins", "gold", "silver", "copper", "repair", "repairs", "goods", "wares", "merchant", "shopkeep", "salvage", "supplies", "reagents", "counter", "junk", "scrap",
  "provisions", "price", "prices", "stock", "trade", "buy", "sell", "bargain", "pack", "purse", "deal", "bill", "ledger", "patch", "mend", "barter", "business", "spoils", "bags", "customer",
  "shop", "store", "pouch", "discount", "haggle", "trinkets", "bits", "treasures", "treasure", "rations", "bag", "vendor" }
local FIGHTING = { "fight", "charge", "charges", "battle", "enemy", "foe", "hit", "strike", "swing", "swinging", "stand", "hold", "burn", "die", "dies", "pain", "blood", "fall", "falls", "come on",
  "come", "let us", "death", "blow", "victory", "fire", "frost", "flames", "war", "end", "ends", "dance", "stay", "behind", "trouble", "keep", "attack", "kill", "arcane", "beating", "ready",
  "party", "rest", "learning", "shadows", "shadow", "venom", "strikes", "steel", "weapon", "axe", "storm", "cleave", "aim", "shot", "shots", "claws", "claw", "light", "hunt", "prey", "roar",
  "roars", "growls", "guard", "worse", "steady", "wrath", "poison", "back", "stands", "darkspear", "loa", "dark lady", "horde", "face", "holy", "justice", "bite", "target" }
local WON = { "victory", "won", "win", "fought", "fell", "fall", "fallen", "down", "done", "over", "alive", "stand", "standing", "stands", "survived", "cheer", "cheers", "close", "job", "finished",
  "triumph", "day", "easy", "nice", "work", "foe", "fight", "battle", "field", "clean", "rest", "drink", "drinks", "bow", "bows", "proud", "wounds", "breathes", "breath", "tale", "story",
  "stories", "song", "deed", "blood", "beaten", "defeat", "defeated", "ours", "lost", "scars", "together", "dust", "wipes", "ash", "kill", "hunt", "enemy", "enemies", "good", "well", "glory",
  "walked", "crushed", "eureka", "neat", "tidy", "ta%-da", "another", "blade", "weapon", "sheathes", "grins", "grin", "dance", "dances" }

-- Lines with none of those words that do belong: every line each scene could draw was listed, for every character and
-- voice (EVERY below), and the ones no word above vouches for were read one at a time. A piece of each that was right
-- stands here; the ones that were wrong became rules (OUT_OF_PLACE, GARBLED, "alliance" at a mob), kept from the player.
local READ = {
  fight = { "adventure calls", "ambush on", "lok'tar ogar!", "for the forsaken", "for the earth mother", "omens are with us", "composure above all", "dirty tricks are just",
    "give me strength", "underestimates", "thunder bluff and", "a little cheating", "sloppy footwork", "craft and savagery", "hear dat rumbling", "hear that rumbling",
    "exciting part", "brisk skirmish", "hypothesis: ", "hoping .+ would show up", "look after one another", "shelter all of us", "no rules in", "no speeches",
    "is a surprise to", "mulgore's momentum", "protect one another", "plague take", "ride .+ tempest", "slow to anger", "do continue hitting", "watch .+ flank",
    "is what i got up for", "tell .+ bards", "do not falter", "take no side", "let dem see us", "let them see us", "teach these brutes", "teach dese brutes",
    "together now", "bleed on .+ carpet", "watch out ahead", "going right through", "mulgore welcome", "winds of skywall", "two fists for each", "science and skirmishes",
    "engage, ", "uncharted ruin has guardians", "no mercy for", "tidy fireball", "watch it bounce", "earn our look past", "sets both feet", "touch my notes", "calm and clear", "cracks both knuckles", "resort to violence", "ruin a perfectly good trek", "murmurs a low chant",
    "held on by stitches", "walks home afterwards", "already died once", "as the wind goes still", "clean technique", "who is next", "watch .+ quiet one",
    "blocks this expedition", "blocks dis expedition", "earned one scrap", "unstoppable might", "swift prayer before", "steps forward without haste", "sky is watching", "vigorous exercise" },
  won = { "exactly as foreseen", "praise da loa", "finest troll", "hypothesis confirmed", "fire burned out", "mystery rewards", "burnt to a crisp", "conjure fresh cold", "free of charge",
    "praise be", "shakes frost from", "every wingmate safe", "an'she shone", "told .+ so, but i did", "bravo, everyone", "cunning beats strength", "odds were in my favour", "came out on top", "did .+ see dat", "did .+ see that",
    "that is how .+ do it", "dat is how .+ do it", "that was diverting", "dat was diverting", "pulled that off", "pulled dat off", "i saw this ending", "i saw dis ending", "it is quiet again", "it be quiet again",
    "marvelous chaos", "marvellous chaos", "knocked them flat", "knocked dem flat", "path cleared", "roast boar", "burning resolve achieves", "targets cleared", "forgotten shadow was with us",
    "turned in our favor", "beyond .+ veil now", "saw .+ second plan", "tighter margins", "we did it", "we prevailed", "we were blessed today", "every friend safe", "better than my chalkboard",
    "clasps .+ nearest shoulder", "flips a coin high", "make way for .+ winners", "solve steep problems", "handle yourselves alright", "handle yaselves alright", "round of applause", "sing of our unstoppable",
    "worthy warriors", "about my cut", "satisfactory outcome", "suddenly heavier", "triumphant", "thirsts tonight", "cold cup of water" },
  taunt = { "means no respect", "easy to dodge", "staff down, sparks", "already behind dem", "already behind them", "bored by .+ inevitable", "conjured coins", "tiny flames crawl", "zero punch", "charming bluster", "come on, ", "grave is already dug", "grave be already dug", "charge straighter", "cleaner discipline", "endured far sharper", "quit dancing", "step forward and shatter",
    "bounces off", "outnumbered", "seen louder talkers", "make it simple", "try to leave a mark", "folds both arms", "learn why .+ living fear", "bawk", "feisty pulse", "hears .+ drums only",
    "loud bark", "mutters something rude", "raises one finger", "rolls up both sleeves", "budge for bluster", "try again", "stamps a foot", "come dance with me", "pretends to flap", "battle%-scowl",
    "for a real threat", "bellows a challenge", "rudest wink", "run along now", "prances in a happy circle" },
  -- in a party of three, in a dungeon: glad of the company
  company = { "together", "crew", "company", "companions", "squad", "allies", "group", "team", "banner", "beside me", "beside us", "stand beside", "standing next to mine", "backup like this", "backup like dis",
    "stay close, call", "rest a heartbeat",
    -- two of the three are Fantasy Force: a guild run, and its talk names the guild or the guildmate
    "fantasy force", "vexla" },
  raised = { "dabu", "reattaching my soul" },
  risen = { "inelegant detour" },
  wares = { "stopping by", "restock", "keeps a traveler breathing", "for this masterpiece", "for dis masterpiece" },
  post = { "long shift" },
  inn = { "ratchet ferry", "hot food" },
  ride = { "saddle", "mount", "ride", "rides", "riding", "rider", "miles", "faster", "league", "keep up with us", "gone before anyone", "best seat", "bend in", "at this speed", "carrying me" },
  -- a clear autumn noon with nothing overhead
  sky = { "short shadows", "blue expanse" },
}

-- Each scene, and what must hold for a line said in it: names (the one it must name), must (words, one of which belongs),
-- never (words that don't), and what the scene itself forbids (a town, a roof, an enemy).
local MOB = { name = "Venture Miner", hostile = true, type = "Humanoid" }
local BOAR = { name = "Elder Mottled Boar", hostile = true, reaction = 4, type = "Beast" }
local SCENES = {
  { "dead in the open", { dead = true }, never = ALIVE, quiet = true },
  { "a ghost by a guildmate", { ghost = true, target = GUILDIE }, never = ALIVE, quiet = true },
  { "a guildmate lies dead", with(STRAT, { target = with(GUILDIE, { dead = true }), group = PARTY }), roof = true, never = { "laughs", "grins", "hello", "haha", "cheers" },
    must = { "vexla", "fallen", "healer", "healers", "left behind", "quiet", "veil", "dirt", "loss", "road back", "losing", "oh dear", "poor thing", "falls", "meant for somebody" } },
  { "Baron Rivendare, first met", with(STRAT, { target = BARON, group = PARTY }), names = "rivendare", roof = true, foe = true },
  { "Baron Rivendare, well known", with(STRAT, { target = BARON, group = PARTY, kills = 5 }), names = "rivendare", roof = true, foe = true },
  { "Baron Rivendare, in the fight", with(STRAT, { target = BARON, combat = true, group = PARTY, kills = 5 }), names = "rivendare", roof = true, foe = true },
  { "a raid boss nobody wrote of", { zone = "Hyjal Summit", inst = "raid", group = PARTY, raid = true, target = { name = "Vorathis", hostile = true, rank = "worldboss", level = -1, type = "Demon" } }, names = "vorathis", foe = true },
  { "an enemy player", { target = ENEMY }, foe = true, read = "taunt", must = { "aldric", "alliance", "you", "your", "ya", "human", "humans" } },
  { "an enemy player, in a fight", { target = ENEMY, combat = true }, foe = true, read = "taunt", must = { "aldric", "alliance", "you", "your", "ya", "human", "humans" } },
  { "a miner, in a fight", { target = MOB, combat = true }, foe = true, nobodys = true, read = "fight", must = FIGHTING, orNames = "venture miner" },
  { "a boar, not yet fought", { target = BOAR }, foe = true, nobodys = true, names = "elder mottled boar" },
  { "a fight, nobody targeted", { combat = true, group = PARTY }, nobodys = true, read = "fight", must = FIGHTING },
  { "a fight, a friend targeted", with(STRAT, { combat = true, target = GUILDIE, group = PARTY }), roof = true, nobodys = true, read = "fight", must = FIGHTING },
  { "raised by a friend", with(STRAT, { log = { rose = 4, raised = true }, group = PARTY }), roof = true, read = "raised", must = { "thank", "thanks", "gratitude", "grateful", "owe", "back", "saved", "rescue", "bless", "rises", "obliged", "mercy", "debt", "appreciate" } },
  { "walked back from a graveyard", { log = { rose = 4, raised = false } }, read = "risen", never = { "thanks", "thank you", "rez" }, must = { "back", "graveyard", "death", "dead", "spirits", "spirit", "door", "ghost", "arrangement", "grave", "walk", "walked", "returned", "not stay" } },
  { "a hard fight won", with(STRAT, { hard = 8, group = PARTY }), roof = true, read = "won", must = WON },
  { "a butcher in Orgrimmar", { zone = "Orgrimmar", sub = "The Drag", resting = true, target = { name = "Zargh", under = "Butcher" } }, town = true, read = "wares", must = TRADE },
  { "a leatherworking trainer", { zone = "Orgrimmar", resting = true, target = { name = "Karolek", under = "Leatherworking Trainer" } }, town = true, read = "post", never = { "coin", "wares", "merchant", "shopkeep", "salvage", "repair" },
    must = { "good day", "hello", "respects", "peace", "keep you", "still", "hail", "pleasure", "work", "post", "duty", "you", "ya" } },
  { "a guildmate in Orgrimmar", { zone = "Orgrimmar", resting = true, target = GUILDIE }, town = true, names = "vexla" },
  { "a guildmate in Stratholme", with(STRAT, { target = GUILDIE, group = PARTY }), roof = true, names = "vexla" },
  { "a stranger on the road", { target = STRANGER }, names = "moontusk", never = { "dungeon", "wipe", "wipes", "you again", "ya again" } },
  { "Stratholme", with(STRAT, { group = PARTY, sub = "Festival Lane" }), roof = true, nobody = true, read = "company", must = STRATHOLME },
  { "Orgrimmar, in the open", { zone = "Orgrimmar", sub = "Valley of Strength", resting = true }, town = true, nobody = true, must = TOWN, orSky = true, sky = true },
  { "an inn at the Crossroads", { zone = "The Barrens", sub = "The Crossroads", resting = true, indoors = true }, town = true, roof = true, nobody = true, read = "inn", must = TOWN, orNames = "crossroads", orPlace = "barrens" },
  { "Durotar at noon", { zone = "Durotar" }, nobody = true, never = DESERT, must = WILDS, sky = true },
  { "Zephras Isle", { zone = "Zephras Isle" }, nobody = true, never = RAIDING, must = WILDS, sky = true },
  { "seconds after a wipe", with(STRAT, { log = { lost = 8 }, group = PARTY }), roof = true, nobody = true, never = { "smooth", "spotless", "precision", "flawless", "cheers", "we did it" },
    must = { "next time", "new plan", "round two", "another go", "another crack", "finer second", "dies here once", "patch up", "better manners", "wrong turn",
      "setback", "pull it clean", "hard teacher", "every trick", "what we did wrong", "regroup", "again", "run back", "fell", "defeat", "lesson", "corpses", "bodies", "fallen", "wiped", "back we go", "return", "better plan", "sideways", "long walk back", "rezzes" } },
  { "the healer out of mana", with(STRAT, { group = PARTY, healerMana = 15 }), roof = true, nobody = true, must = { "healer", "healers", "healer's" } },
  { "a line in the water", { zone = "Feralas", fishing = true }, nobody = true,
    must = { "fish", "fishes", "fishing", "fishin'", "bobber", "line", "water", "waters", "hook", "bite", "bites", "bitin'", "cast", "casts", "reels", "reel", "pole", "rod", "tackle", "catch", "got away", "shore", "deep",
      "swimmers", "swimmer", "knots", "pond", "river", "current", "lure", "nibble", "whopper", "boot", "depths", "tide", "bait", "minnow", "trout", "splash", "float", "cork", "ripple", "ripples", "dis long", "this long", "stillness" } },
  { "in the saddle", { zone = "Durotar", mounted = true }, nobody = true, never = SADDLED, must = WILDS, sky = true, read = "ride" },
}

-- Nil when said (the whole line, its action and its words) is right in sc, else what's wrong.
local function judge(sc, said, gear, c)
  local s = said:lower()
  local w = wrongArms(s, gear)
  if w then return "arms", w end
  w = sc.town and has(s, RAIDING)
  if w then return "dungeon talk in town", w end
  w = sc.roof and has((s:gsub("sky%-kin", "kin")), UNDER_SKY) -- (a Skyborne's word for a friend, not the sky)
  if w then return "sky or tavern under a roof", w end
  w = sc.foe and has(s, KIND)
  if w then return "kind to an enemy", w end
  w = sc.never and has(s, sc.never)
  if w then return "wrong here", w end
  if c.undead then
    w = has(s, PULSES)
    if w then return "a pulse in the dead", w end
    w = has(s:match("^(.-)\"") or "", PULSES_DONE)
    if w then return "a pulse in the dead", w end
  end
  w = has(s, sc[2].inst and OUTSIDE or not sc.roof and INSIDE or {})
  if w then return "not that sort of place", w end
  w = has(s, GARBLED)
  if w then return "broken wording", w end
  w = sc.nobodys and has(s, { "alliance" })
  if w then return "no Alliance here", w end
  w = sc.foe and sc[2].target and has(s:gsub(sc[2].target.name:lower(), "@"), ALLY)
  if w then return "said to a friend, at a foe", w end
  w = sc.nobody and has((s:gsub("[td][hu]?at one is on all of us", "")), ANSWERS) -- (the pull that went wrong, not an answer)
  if w then return "answers nobody", w end
  if s:find("{", 1, true) or s:find("%%t") then return "a word not filled in", s end
  if sc.names then
    if not s:find(sc.names, 1, true) then return "doesn't name " .. sc.names, "" end
  elseif sc.must and not has(s, sc.must) and not (sc.orNames and s:find(sc.orNames, 1, true)) and not (sc.orPlace and s:find(sc.orPlace, 1, true))
    and not (sc.orSky and has(s, WILDS)) and not (sc.read and has(s, READ[sc.read])) and not (sc.sky and has(s, READ.sky)) then
    return "nothing in it belongs here", ""
  end
  return nil
end

if not rawget(_G, "NO_ORACLE") then
  local ACTORS = {
    { "Zulfrost", "MAGE", { "Troll", "Troll" }, "Horde", { { "sword", 102, 121 }, { "staff", 101 } } },
    { "Morgrave", "ROGUE", { "Undead", "Scourge" }, "Horde", { { "dagger", 104, 104 }, { "sword", 102, 102 } }, undead = true },
    { "Windmane", "DRUID", { "Tauren", "Tauren" }, "Horde", { { "paws", 101, form = "Cat Form" }, { "paws", 101, form = "Dire Bear Form" }, { "paws", 105, form = "Travel Form" }, { "staff", 101, form = "Moonkin Form" } } },
    { "Gorehand", "WARRIOR", { "Orc", "Orc" }, "Horde", { { "axe", 108 }, { "swordshield", 102, 120 } } },
    { "Farshot", "HUNTER", { "Troll", "Troll" }, "Horde", { { "bow", 108, nil, 111 } } },
    { "Stormcall", "SHAMAN", { "Skyborne", "Skyborne" }, "Horde", { { "maceshield", 105, 120 }, { "paws", 105, 120, form = "Ghost Wolf" } } },
  }
  local PRESSES = 3 -- of each scene, for each voice and each way of being armed
  local total, right, byKind, wrong, heard, spoken = 0, 0, {}, {}, {}, {}
  local arms, combos = 0, 0
  local ONLY = rawget(_G, "ONLY_ACTOR") -- (a run by hand may take one of them, to run all six side by side)
  if ONLY then ACTORS = { ACTORS[ONLY] } end
  for _, a in ipairs(ACTORS) do
    local c = mk(a[1], a[2], a[3], { faction = a[4] })
    c.undead = a.undead
    local Sm, rp_, CR = c.ns.rpContextSmart, c.ns.rp, c.ns.RpLines
    -- the accent's work is most of a press and always the same for the same line: kept, so the oracle runs in seconds
    local make, made = c.ns.RpVoices.make, {}
    c.ns.RpVoices.make = function(text, race, strength, raceName, spec, class)
      local by = made[race or 0] or {}
      made[race or 0] = by
      local of = by[spec or 0] or {}
      by[spec or 0] = of
      if not of[text] then of[text] = make(text, race, strength, raceName, spec, class) end
      return of[text]
    end
    c.anims = {}
    c.env.DoEmote = function(token) c.anims[#c.anims + 1] = token end
    for _, voice in ipairs(c.ns.RpVoices.VOICES) do
      rp_.setVoice(voice.key)
      for _, gear in ipairs(a[5]) do
        for _, sc in ipairs(SCENES) do
          local s = with(sc[2], { unlocked = true, worn = { gear[2], gear[3], gear[4] }, form = not (sc[2].dead or sc[2].ghost) and gear.form or nil })
          local last
          for _ = 1, PRESSES do
            scene(c, s)
            c.ns.RpMemory.db().bosses = s.kills and { rivendare = { kills = s.kills, wipes = 0 } } or {}
            local n = #(c.said or {})
            FakeGame.runSlash(c, "/rp context", c.chatBox)
            run(2)
            local went = #(c.said or {}) - n
            total = total + 1
            local got = Sm.last
            check(went == 1, sc[1] .. " (" .. voice.key .. ", " .. a[1] .. "): " .. went .. " messages, not one press's one")
            local out = {}
            for i = n + 1, #c.said do
              out[#out + 1] = c.said[i].msg
              check(#c.said[i].msg <= 255 and not c.said[i].msg:find("[\128-\255]"), "a message chat can take: " .. c.said[i].msg)
            end
            local whole = CR.withTarget(got.line.text, rp_.targetFor(got.sit) or (type(rp_.vendorTargetFor(got.sit)) == "string" and rp_.vendorTargetFor(got.sit)) or nil,
              nil, rp_.locationInfo())
            -- an action with words and an animation is as meant; a bare action the animation only says again isn't
            local act, words = CR.split(got.line)
            if act and words and got.line.anim then combos = combos + 1 end
            local echo = act and not words and got.line.anim and act:lower():find("^" .. got.line.anim:lower() .. "e?s%f[%A]")
            local why, what = judge(sc, whole .. " " .. table.concat(out, " "), gear[1], c)
            if echo then why, what = "says its animation twice", got.line.anim end
            if whole == last then why, what = "said twice running", whole end
            last = whole
            if wrongArms((whole .. " " .. table.concat(out, " ")):lower(), gear[1]) then arms = arms + 1 end
            byKind[sc[1]] = byKind[sc[1]] or { 0, 0 }
            byKind[sc[1]][1] = byKind[sc[1]][1] + 1
            if why then
              wrong[#wrong + 1] = sc[1] .. " | " .. voice.key .. " | " .. a[1] .. " | " .. tostring(got.pool) .. " | " .. why .. ": " .. tostring(what) .. " | " .. whole
            else
              right = right + 1
              byKind[sc[1]][2] = byKind[sc[1]][2] + 1
            end
            local id = sc[1] .. " | " .. tostring(got.pool) .. " | " .. whole
            if not heard[id] then heard[id] = true spoken[#spoken + 1] = id end
          end
          -- by hand: every line that could have been drawn, not only the three that were
          if rawget(_G, "EVERY") then
            local ctx = Sm.detect()
            for _, p in ipairs(Sm.candidates(ctx, rp_.who())) do
              for _, l in ipairs(p.lines) do
                if not Sm.gate(l, ctx, rp_.who()) then
                  local whole = CR.withTarget(l.text, rp_.targetFor(p.sit) or (type(rp_.vendorTargetFor(p.sit)) == "string" and rp_.vendorTargetFor(p.sit)) or nil, nil, rp_.locationInfo())
                  local why, what = judge(sc, whole, gear[1], c)
                  if not why then REPORT("FINE | " .. sc[1] .. " | " .. p.key .. " | " .. whole) end
                  if why then REPORT("COULD | " .. sc[1] .. " | " .. voice.key .. " | " .. a[1] .. " | " .. p.key .. " | " .. why .. ": " .. tostring(what) .. " | " .. whole) end
                end
              end
            end
          end
        end
      end
    end
    check(#c.blocked == 0 and #FakeGame.tainted(c) == 0, a[1] .. ": nothing blocked, nothing tainted")
    check(#(c.env.UISpecialFrames or {}) == 0, a[1] .. ": nothing in UISpecialFrames")
  end
  local pct = right / total * 100
  for _, id in ipairs(spoken) do REPORT("HEARD | " .. id) end
  for _, w in ipairs(wrong) do REPORT("WRONG | " .. w) end
  print(string.format("rp-context-smart: %d presses, %d right (%.2f%%), %d different lines, %d said with action, words and animation, %d wrong weapons",
    total, right, pct, #spoken, combos, arms))
  for _, sc in ipairs(SCENES) do print(string.format("  %-34s %4d of %4d", sc[1], byKind[sc[1]][2], byKind[sc[1]][1])) end
  check(ONLY or total >= 10000, "ten thousand presses, got " .. total)
  check(arms == 0, arms .. " lines named a weapon not in hand")
  check(combos > 0, "lines with an action, words and an animation go out")
  check(pct >= 99, string.format("right %.2f%% of the time, 99 at least. First wrong: %s", pct, tostring(wrong[1])))
end

print("rp-context-smart: all checks passed")
