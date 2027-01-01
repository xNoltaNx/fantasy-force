-- Smart Region Gear (CharRegionGear.lua) end-to-end TDD suite (run by kos.test.ts):
-- 1. WoW Forever 10-biome zone/subzone classifier, multi-biome zones, water, secret-value guards.
-- 2. Tooltip scanner (C_TooltipInfo + hidden GameTooltip fallback): detects Forever region/biome/zone/water bonuses,
--    rejects flavor quotes, teleports, non-equippable items, and secret values.
-- 3. Unified slot-override engine: Trinkets first (smart dual-slot T2->T1, explicit T1/T2, priority reorder,
--    unique-equipped guard) + any slot (Cloak for Onyxia's Lair, Boots for water, dual Rings).
-- 4. Clean revert, region-to-region chaining (preserves base item), hand-swap preservation, /reload persistence,
--    Auto OFF / rule disable revert.
-- 5. Equipment Set layering + per-rule set filter (All combat sets vs specific sets), Mounted set yield & dismount
--    re-eval, Fishing Mode / profession set yield, Combat / Dead / Casting deferral via ff.swapWaits.
-- 6. 1-click Discovery Toast: shows on entering matching region with unconfigured item, Enable & Equip, Ignore,
--    suppressed in combat/mounted/fishing, auto-dismisses with zero OnUpdate.
-- 7. Character Panel -> Sets -> Region drawer UI, inline Add Item / Region / Set Filter pickers, paperdoll RG slot
--    badges (around + list views) & tooltip lines, Escape stacking, secure S.equip suppression, zero geometry overlap,
--    zero taint, zero blocked calls, zero errors, zero UISpecialFrames, /ff region commands.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1796500000
local timers = {}
local function after(sec, fn) timers[#timers + 1] = { at = now + (tonumber(sec) or 0), fn = fn } end
local function run(sec)
  local stop, n = now + sec, 0
  while true do
    local pick
    for i, t in ipairs(timers) do
      if t.at <= stop and (not pick or t.at < timers[pick].at) then pick = i end
    end
    if not pick then break end
    local t = table.remove(timers, pick)
    if t.at > now then now = t.at end
    t.fn()
    n = n + 1
    if n > 20000 then error("timer storm in char-region-gear.test.lua", 2) end
  end
  now = stop
end

local function check(cond, msg)
  if not cond then error(msg or "check failed", 2) end
end
local function shown(f) return f and f:IsVisible() and true or false end

local HEAD, CHEST, FEET, F1, F2, T1, T2, BACK, MAIN = 1, 5, 8, 11, 12, 13, 14, 15, 16

local ITEMS = {
  -- General combat gear
  [2001] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, slot = CHEST, equip = "INVTYPE_ROBE", icon = "Interface\\Icons\\INV_Chest_Cloth_38" },
  [2002] = { name = "Staff of Dominance", quality = 4, ilvl = 70, slot = MAIN, equip = "INVTYPE_2HWEAPON", icon = "Interface\\Icons\\INV_Staff_13" },
  [2003] = { name = "Blackhand's Breadth", quality = 3, ilvl = 63, slot = T1, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Misc_ArmorKit_17",
    lines = { "Unique-Equipped", "Equip: Improves your chance to get a critical strike by 2%." } },
  [2004] = { name = "Devilsaur Eye", quality = 3, ilvl = 60, slot = T2, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Misc_Orb_03",
    use = "Devilsaur Fury", lines = { "Use: Increases Attack Power by 150 for 20 sec." } },
  [2005] = { name = "Insignia of the Horde", quality = 2, ilvl = 60, slot = T2, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Jewelry_TrinketPVP_02",
    use = "PvP Trinket", lines = { "Use: Dispels all charm, fear and polymorph effects." } },
  [2006] = { name = "Cape of the Black Baron", quality = 3, ilvl = 63, slot = BACK, equip = "INVTYPE_CLOAK", icon = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01" },
  [2007] = { name = "Boots of the Archmage", quality = 4, ilvl = 62, slot = FEET, equip = "INVTYPE_FEET", icon = "Interface\\Icons\\INV_Boots_Cloth_03" },
  [2008] = { name = "Band of Accuria", quality = 4, ilvl = 78, slot = F1, equip = "INVTYPE_FINGER", icon = "Interface\\Icons\\INV_Misc_Gem_Ruby_01" },
  [2009] = { name = "Tarnished Elven Ring", quality = 3, ilvl = 63, slot = F2, equip = "INVTYPE_FINGER", icon = "Interface\\Icons\\INV_Misc_Gem_Sapphire_01" },
  -- Riding & Fishing gear
  [11122] = { name = "Carrot on a Stick", quality = 2, ilvl = 50, slot = T2, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Misc_Food_54",
    lines = { "Equip: Increases mount speed by 3%." } },
  [19970] = { name = "Arcanite Fishing Pole", quality = 3, ilvl = 65, slot = MAIN, equip = "INVTYPE_2HWEAPON", classID = 2, subclassID = 20, sub = "Fishing Poles",
    icon = "Interface\\Icons\\INV_Fishingpole_01" },
  [3011] = { name = "Lucky Fishing Hat", quality = 3, ilvl = 45, slot = HEAD, equip = "INVTYPE_HEAD", icon = "Interface\\Icons\\INV_Helmet_31" },
  -- WoW Forever region-bonus trinkets & non-trinket items
  [91001] = { name = "Briarwood Reed", quality = 3, ilvl = 60, slot = T2, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Misc_Root_02",
    lines = { "Equip: Increases damage and healing done by magical spells and effects by up to 29.",
      "Equip: While in Marsh and Swamp areas, increases spell damage and healing by an additional 25." } },
  [91002] = { name = "Rune of the Guard Captain", quality = 2, ilvl = 56, slot = T2, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Jewelry_Talisman_05",
    lines = { "Equip: +20 Attack Power.",
      "Equip: Grants an additional +35 Attack Power while in Forest and Grassland areas." } },
  [91003] = { name = "Frozen Heart of the Mountain", quality = 3, ilvl = 64, slot = T2, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Misc_Gem_Ice_01",
    lines = { "Equip: +15 Stamina.",
      "Equip: In Snowy areas, restores 12 mana per 5 sec and increases Frost damage by 30." } },
  [91004] = { name = "Deepstone Lantern", quality = 3, ilvl = 65, slot = T2, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Misc_Lantern_01",
    lines = { "Equip: While in Cavernous and Underground areas, increases spell critical strike chance by 3%." } },
  [91005] = { name = "Embercore Talisman", quality = 4, ilvl = 68, slot = T2, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Misc_Gem_Fire_01",
    lines = { "Equip: While in Volcanic areas, increases Fire and Spell damage by 45." } },
  [91006] = { name = "Stillwater Striders", quality = 3, ilvl = 60, slot = FEET, equip = "INVTYPE_FEET", icon = "Interface\\Icons\\INV_Boots_05",
    lines = { "Equip: While in or on water, increases swim speed by 30% and restores 15 health per 5 sec." } },
  [91007] = { name = "Onyxia Scale Cloak", quality = 4, ilvl = 66, slot = BACK, equip = "INVTYPE_CLOAK", icon = "Interface\\Icons\\INV_Misc_Cape_05",
    lines = { "Equip: Protects the wearer from Shadow Flame.",
      "\"Crafted from the scales of Onyxia.\"" } },
  [91008] = { name = "Barrow Signet", quality = 3, ilvl = 62, slot = F2, equip = "INVTYPE_FINGER", icon = "Interface\\Icons\\INV_Jewelry_Ring_16",
    lines = { "Equip: When in Barrow Deeps, increases spell damage by 28." } },
  [91009] = { name = "Wastewanderer Rations", quality = 3, ilvl = 58, slot = T2, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Misc_Bag_11",
    lines = { "Equip: While in Wasteland areas, increases Stamina by 22." } },
  -- False-positive traps (MUST NOT auto-detect as region gear)
  [92001] = { name = "Lorefire Ring", quality = 3, ilvl = 60, slot = F2, equip = "INVTYPE_FINGER", icon = "Interface\\Icons\\INV_Jewelry_Ring_05",
    lines = { "+12 Intellect", "\"Forged in the volcanic depths of Blackrock Mountain.\"" } },
  [92002] = { name = "Signet of Stormwind", quality = 3, ilvl = 60, slot = F2, equip = "INVTYPE_FINGER", icon = "Interface\\Icons\\INV_Jewelry_Ring_07",
    lines = { "Use: Teleports the caster to Stormwind City." } },
  [92003] = { name = "Marsh Bloom", quality = 1, ilvl = 1, classID = 7, subclassID = 9, icon = "Interface\\Icons\\INV_Misc_Herb_01",
    lines = { "Collected while in Marsh and Swamp areas." } },
}

local function baseSets()
  return {
    { id = 1, name = "Raid", icon = "Interface\\Icons\\INV_Staff_13",
      items = { [CHEST] = 2001, [MAIN] = 2002, [T1] = 2003, [T2] = 2004, [BACK] = 2006, [FEET] = 2007, [F1] = 2008, [F2] = 2009 } },
    { id = 2, name = "PvP", icon = "Interface\\Icons\\INV_Jewelry_TrinketPVP_02",
      items = { [CHEST] = 2001, [MAIN] = 2002, [T1] = 2003, [T2] = 2005, [BACK] = 2006, [FEET] = 2007 } },
    { id = 3, name = "Riding", icon = "Interface\\Icons\\INV_Misc_Food_54",
      items = { [T2] = 11122 } },
    { id = 4, name = "Fishing", icon = "Interface\\Icons\\INV_Helmet_31",
      items = { [HEAD] = 3011, [MAIN] = 19970 } },
  }
end

local function baseBags()
  return {
    [0] = {
      { id = 2005, count = 1 },
      { id = 11122, count = 1 },
      { id = 19970, count = 1 },
      { id = 3011, count = 1 },
      { id = 91001, count = 1 },
      { id = 91002, count = 1 },
      { id = 91003, count = 1 },
      { id = 91004, count = 1 },
      { id = 91005, count = 1 },
      { id = 91006, count = 1 },
      { id = 91007, count = 1 },
      { id = 91008, count = 1 },
      { id = 92001, count = 1 },
      { id = 92002, count = 1 },
      { id = 92003, count = 5 },
      false,
    },
  }
end

local function makeTooltipData(itemId)
  local it = ITEMS[tonumber(itemId) or 0]
  if not it then return nil end
  local lines = { { leftText = it.name } }
  for _, ln in ipairs(it.lines or {}) do
    lines[#lines + 1] = { leftText = ln }
  end
  return { lines = lines }
end

local function mk(extra)
  extra = extra or {}
  timers = {}
  local name = extra.name or "Azujin Rimetusk"
  local blocked = {}
  local worn = extra.equipped or {
    [CHEST] = { 2001 }, [MAIN] = { 2002 }, [T1] = { 2003 }, [T2] = { 2004 },
    [BACK] = { 2006 }, [FEET] = { 2007 }, [F1] = { 2008 }, [F2] = { 2009 },
  }
  local opts = {
    name = name,
    class = extra.class or "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    level = 60,
    sources = SOURCES,
    db = extra.db or {},
    charDB = extra.charDB or {},
    known = { ["Conjure Water"] = true, Fishing = true },
    items = ITEMS,
    equipped = worn,
    bags = extra.bags or baseBags(),
    sets = extra.sets ~= nil and extra.sets or baseSets(),
    hardware = true,
    noTooltipProcessor = extra.noTooltipProcessor,
    bindingsXml = BINDINGS_XML,
    time = function() return math.floor(now) end,
    now = function() return now end,
    after = after,
    onBlocked = function(what) blocked[#blocked + 1] = what end,
    roster = function()
      return { { name = name, class = extra.class or "MAGE", level = 60, online = true, rank = "Officer", rankIndex = 1 } }
    end,
  }
  local c = FakeGame.newClient(opts)
  c.blocked = blocked
  c.zone = extra.zone or "Orgrimmar"
  c.subZone = extra.subZone or "Valley of Strength"
  c.swimming = extra.swimming or false
  c.mounted = extra.mounted or false
  c.dead = false
  c.env.GetRealZoneText = function() return c.zone end
  c.env.GetZoneText = function() return c.zone end
  c.env.GetSubZoneText = function() return c.subZone end
  c.env.IsSwimming = function() return c.swimming and true or false end
  c.env.IsMounted = function() return c.mounted and true or false end
  c.env.UnitIsDeadOrGhost = function(u) return u == "player" and c.dead end
  if not extra.noTooltipInfo then
    c.env.C_TooltipInfo = {
      GetBagItem = function(bag, slot)
        local s = c.opts.bags and c.opts.bags[bag] and c.opts.bags[bag][slot]
        return s and s.id and makeTooltipData(s.id) or nil
      end,
      GetInventoryItem = function(unit, slot)
        if unit ~= "player" then return nil end
        local e = c.opts.equipped and c.opts.equipped[slot]
        return e and e[1] and makeTooltipData(e[1]) or nil
      end,
    }
  end
  c.wears = function(slot) return c.env.GetInventoryItemID("player", slot) end
  c.travel = function(zone, subZone, swim)
    c.zone = zone or ""
    c.subZone = subZone or ""
    if swim ~= nil then c.swimming = swim end
    c.fire("ZONE_CHANGED_NEW_AREA")
    c.fire("ZONE_CHANGED")
    run(1)
  end
  c.fire("ADDON_LOADED", "FantasyForce")
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  c.fire("BAG_UPDATE_DELAYED")
  run(3)
  return c
end

local function assertClean(c, label)
  check(#FakeGame.tainted(c) == 0, label .. ": taint: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#(c.blocked or {}) == 0, label .. ": blocked: " .. table.concat(c.blocked or {}, "; "))
  check(#(c.errors or {}) == 0, label .. ": errors: " .. table.concat(c.errors or {}, "; "))
  check(#(c.env.UISpecialFrames or {}) == 0, label .. ": UISpecialFrames must stay empty")
  check(c.ns.char.hookError == nil, label .. ": hookError: " .. tostring(c.ns.char.hookError))
end

local function rectsOverlap(c, a, b)
  local al, ab, aw, ah = FakeGame.rect(c, a)
  local bl, bb, bw, bh = FakeGame.rect(c, b)
  check(al and bl, "both frames must resolve rects")
  local sepX = (al + aw <= bl + 0.5) or (bl + bw <= al + 0.5)
  local sepY = (ab + ah <= bb + 0.5) or (bb + bh <= ab + 0.5)
  return not (sepX or sepY)
end

-- =========================================================================
-- 1. WoW Forever 10-Biome Classifier, Multi-Biome Zones, Water, Secrets
-- =========================================================================
do
  local c = mk({ zone = "Swamp of Sorrows", subZone = "Misty Reed Strand" })
  local RG = c.ns.regionGear
  check(type(RG) == "table", "ns.regionGear must load")
  check(#RG.BIOMES == 10, "must bundle all 10 WoW Forever biomes")

  local loc = RG.currentLocation()
  check(loc.biomes.marsh == true, "Swamp of Sorrows must classify as marsh")

  local expectedZones = {
    { "Elwynn Forest", "", "forest" },
    { "Wetlands", "", "marsh" },
    { "Blasted Lands", "", "wasteland" },
    { "Tanaris", "", "desert" },
    { "Winterspring", "", "snowy" },
    { "Redridge Mountains", "", "mountain" },
    { "Duskwood", "", "haunted" },
    { "Deadmines", "", "cavern" },
    { "Stormwind City", "", "stronghold" },
    { "Molten Core", "", "volcanic" },
  }
  for _, z in ipairs(expectedZones) do
    c.zone, c.subZone = z[1], z[2]
    local l = RG.currentLocation()
    check(l.biomes[z[3]] == true, z[1] .. " must include biome " .. z[3])
  end

  -- Multi-biome zones (Classic + WoW Forever custom dungeons/zones)
  c.zone, c.subZone = "Barrow Deeps", "Chillhowl Cavern"
  local bd = RG.currentLocation()
  check(bd.biomes.cavern and bd.biomes.snowy, "Barrow Deeps Chillhowl must be cavern + snowy")

  c.zone, c.subZone = "Alterac Valley", ""
  local av = RG.currentLocation()
  check(av.biomes.snowy and av.biomes.forest, "Alterac Valley must be snowy + forest")

  c.zone, c.subZone = "Blackrock Depths", ""
  local brd = RG.currentLocation()
  check(brd.biomes.cavern and brd.biomes.volcanic and brd.biomes.stronghold, "BRD must be cavern + volcanic + stronghold")

  c.zone, c.subZone, c.swimming = "Un'Goro Crater", "Fire Plume Ridge", true
  local ug = RG.currentLocation()
  check(ug.biomes.forest and ug.biomes.volcanic and ug.water == true, "Fire Plume Ridge swimming must add volcanic + water")

  -- Secret-value resilience on zone text
  local SECRET = setmetatable({}, {})
  c.env.issecretvalue = function(v) return v == SECRET end
  c.zone = SECRET
  c.subZone = SECRET
  local secLoc = RG.currentLocation()
  check(secLoc.zone == "" and secLoc.subZone == "", "secret zone strings must safely degrade to empty")
  assertClean(c, "1. classifier")
end

-- =========================================================================
-- 2. Tooltip Scanner (C_TooltipInfo + Hidden GameTooltip Fallback)
-- =========================================================================
do
  local c = mk({ zone = "Orgrimmar" })
  local RG = c.ns.regionGear
  local inv = RG.scanInventory(true)

  local byId = {}
  for _, d in ipairs(inv.detected) do byId[d.itemID] = d end

  check(byId[91001] and byId[91001].biomes.marsh, "detects Briarwood Reed -> marsh")
  check(byId[91002] and byId[91002].biomes.forest, "detects Rune of the Guard Captain -> forest")
  check(byId[91003] and byId[91003].biomes.snowy, "detects Frozen Heart -> snowy")
  check(byId[91004] and byId[91004].biomes.cavern, "detects Deepstone Lantern -> cavern")
  check(byId[91005] and byId[91005].biomes.volcanic, "detects Embercore Talisman -> volcanic")
  check(byId[91006] and byId[91006].water == true, "detects Stillwater Striders -> water")
  check(byId[91008] and byId[91008].zones["barrow deeps"], "detects Barrow Signet -> exact zone Barrow Deeps")

  -- False positives rejected
  check(byId[92001] == nil, "flavor quote mentioning volcanic must NOT auto-detect")
  check(byId[92002] == nil, "teleport to Stormwind City must NOT auto-detect")
  check(byId[92003] == nil, "non-equippable herb must NOT auto-detect")
  check(byId[2003] == nil and byId[2004] == nil, "regular trinkets must NOT auto-detect")

  -- Fallback scan when C_TooltipInfo is absent
  local c2 = mk({ zone = "Orgrimmar", noTooltipInfo = true })
  local inv2 = c2.ns.regionGear.scanInventory(true)
  local foundMarsh = false
  for _, d in ipairs(inv2.detected) do
    if d.itemID == 91001 and d.biomes.marsh then foundMarsh = true end
  end
  check(foundMarsh, "fallback hidden GameTooltip scanner must detect region items when C_TooltipInfo is nil")
  assertClean(c, "2. scanner C_TooltipInfo")
  assertClean(c2, "2. scanner fallback")
end

-- =========================================================================
-- 3. Smart Dual-Trinket Allocation, Non-Trinket Slots, Unique Guard
-- =========================================================================
do
  local c = mk({ zone = "Orgrimmar" })
  local RG = c.ns.regionGear

  -- Add 2 rules that both match Barrow Deeps (cavern + snowy): priority 1 = Deepstone Lantern, priority 2 = Frozen Heart
  local r1 = RG.addRule({ itemID = 91004, biomes = { cavern = true }, slotMode = "auto" })
  local r2 = RG.addRule({ itemID = 91003, biomes = { snowy = true }, slotMode = "auto" })
  -- Add non-trinket rules: Cloak for exact zone Onyxia's Lair, Boots for Water, Ring for Barrow Deeps
  local rCloak = RG.addRule({ itemID = 91007, zones = { ["onyxia's lair"] = "Onyxia's Lair" }, slotMode = "auto" })
  local rBoots = RG.addRule({ itemID = 91006, water = true, slotMode = "auto" })
  local rRing = RG.addRule({ itemID = 91008, zones = { ["barrow deeps"] = "Barrow Deeps" }, slotMode = "auto" })
  check(r1 and r2 and rCloak and rBoots and rRing, "all rules must create")

  -- In Orgrimmar: none match, base gear untouched
  check(c.wears(T1) == 2003 and c.wears(T2) == 2004 and c.wears(BACK) == 2006 and c.wears(F2) == 2009,
    "base gear untouched in Orgrimmar")

  -- Enter Deadmines (cavern only): single auto trinket fills Trinket 2 (slot 14), leaving Trinket 1 (slot 13) alone!
  c.travel("Deadmines", "")
  check(c.wears(T2) == 91004, "single auto trinket goes to Trinket 2 (slot 14), got " .. tostring(c.wears(T2)))
  check(c.wears(T1) == 2003, "Trinket 1 stays Blackhand's Breadth")

  -- Enter Barrow Deeps / Chillhowl Cavern (cavern + snowy + exact zone Barrow Deeps):
  -- Deepstone Lantern -> T2 (14), Frozen Heart -> T1 (13), Barrow Signet -> Ring 2 (12)!
  c.travel("Barrow Deeps", "Chillhowl Cavern")
  check(c.wears(T2) == 91004, "priority 1 trinket in T2")
  check(c.wears(T1) == 91003, "priority 2 trinket in T1, got " .. tostring(c.wears(T1)))
  check(c.wears(F2) == 91008 and c.wears(F1) == 2008, "auto ring goes to Ring 2 (12), Ring 1 untouched")
  check(RG.activeCount() == 3, "3 slots overridden in Barrow Deeps, got " .. tostring(RG.activeCount()))

  -- Explicit slot override: cycle r1 from auto -> 13 (Trinket 1)
  RG.cycleRuleSlot(r1.id)
  check(r1.slotMode == 13, "cycle auto -> T1 (13)")
  run(0.5)
  check(c.wears(T1) == 91004 and c.wears(T2) == 91003, "explicit T1 places Deepstone in T1 and Frozen Heart in T2")

  -- Chain directly into Onyxia's Lair (cavern + exact zone Onyxia's Lair):
  -- Frozen Heart (snowy) & Barrow Signet revert! Deepstone Lantern stays (cavern)! Onyxia Scale Cloak equips!
  c.travel("Onyxia's Lair", "")
  check(c.wears(BACK) == 91007, "Onyxia Scale Cloak equips in Onyxia's Lair")
  check(c.wears(F2) == 2009, "Barrow Signet reverted to Tarnished Elven Ring")
  check(c.wears(T2) == 2004, "Frozen Heart reverted to Devilsaur Eye")
  check(c.wears(T1) == 91004, "Deepstone Lantern stays active in cavern Onyxia's Lair")

  -- Enter water in Elwynn Forest: Onyxia Cloak & Deepstone Lantern revert to original base items, Stillwater Striders equip!
  c.travel("Elwynn Forest", "Crystal Lake", true)
  check(c.wears(T1) == 2003 and c.wears(T2) == 2004 and c.wears(BACK) == 2006,
    "all prior chained overrides reverted to original base items")
  check(c.wears(FEET) == 91006, "Stillwater Striders equipped when swimming")

  -- Leave water: Boots revert to Boots of the Archmage
  c.travel("Elwynn Forest", "Goldshire", false)
  check(c.wears(FEET) == 2007 and RG.activeCount() == 0, "Stillwater Striders reverted cleanly")

  -- Unique-equipped guard: if player already wears 91004 in T1, an auto rule for 91004 must NOT double-equip into T2
  c.opts.equipped[T1] = { 91004 }
  c.opts.equipped[T2] = { 2004 }
  r1.slotMode = "auto"
  c.travel("Deadmines", "")
  check(c.wears(T1) == 91004 and c.wears(T2) == 2004, "already-equipped region trinket in T1 must not duplicate into T2")
  assertClean(c, "3. dual-trinket + multi-slot")
end

-- =========================================================================
-- 4. Chaining Preserves Base Item, Hand-Swap Preservation, /reload, Toggle OFF
-- =========================================================================
do
  local c = mk({ zone = "Orgrimmar" })
  local RG = c.ns.regionGear
  local rMarsh = RG.addRule({ itemID = 91001, biomes = { marsh = true }, slotMode = "auto" })
  local rVolc = RG.addRule({ itemID = 91005, biomes = { volcanic = true }, slotMode = "auto" })

  -- Swamp of Sorrows -> Burning Steppes -> Orgrimmar: base item (2004 Devilsaur Eye) preserved through chain!
  c.travel("Swamp of Sorrows", "")
  check(c.wears(T2) == 91001, "Marsh trinket equipped in Swamp")
  c.travel("Burning Steppes", "")
  check(c.wears(T2) == 91005, "Volcanic trinket chains directly in slot 14")
  local sw = RG.db().swap[T2]
  check(sw and sw.hadId == 2004, "chained swap must preserve original base item 2004, got " .. tostring(sw and sw.hadId))

  -- Simulate /reload while in Burning Steppes with active override
  local savedCharDB = c.env.FantasyForceCharDB
  local savedBags = c.opts.bags
  local savedEq = c.opts.equipped
  local cReload = mk({ zone = "Burning Steppes", charDB = savedCharDB, bags = savedBags, equipped = savedEq })
  check(cReload.wears(T2) == 91005, "still wearing Volcanic trinket after /reload")
  cReload.travel("Orgrimmar", "")
  check(cReload.wears(T2) == 2004, "leaving region after /reload reverts to original base item 2004")

  -- Hand-swap preservation: player manually equips Insignia (2005) while Marsh override is on -> leaving keeps 2005!
  cReload.travel("Swamp of Sorrows", "")
  check(cReload.wears(T2) == 91001, "Marsh trinket back on")
  cReload.env.EquipItemByName(2005, T2)
  check(cReload.wears(T2) == 2005, "player hand-swapped 2005 into T2")
  cReload.travel("Orgrimmar", "")
  check(cReload.wears(T2) == 2005, "leaving region must NOT overwrite player's hand-swapped item")

  -- Master Auto OFF immediately reverts active override
  cReload.env.EquipItemByName(2004, T2)
  cReload.travel("Swamp of Sorrows", "")
  check(cReload.wears(T2) == 91001, "Marsh trinket on again")
  cReload.ns.regionGear.setEnabled(false)
  check(cReload.wears(T2) == 2004 and cReload.ns.regionGear.activeCount() == 0,
    "Auto OFF must immediately revert active overrides")
  cReload.ns.regionGear.setEnabled(true)
  check(cReload.wears(T2) == 91001, "Auto ON re-applies matching override")
  cReload.ns.regionGear.toggleRule(rMarsh.id, false)
  check(cReload.wears(T2) == 2004, "disabling a rule reverts its override immediately")
  assertClean(c, "4. chain")
  assertClean(cReload, "4. reload + hand-swap")
end

-- =========================================================================
-- 5. Equipment Set Layering, Set Filter, Mounted, Fishing, Combat Deferral
-- =========================================================================
do
  local c = mk({ zone = "Orgrimmar" })
  local C, RG, FM = c.ns.char, c.ns.regionGear, c.ns.fishingMode
  C.chooseSet(1) -- Raid
  C.setMountedSet(3, "Riding")
  C.setProfessionTag(4, "fishing")

  -- Rule filtered ONLY to Raid set (id 1)
  local rRaid = RG.addRule({ itemID = 91001, biomes = { marsh = true }, slotMode = "auto", sets = { [1] = "Raid" } })
  -- Rule for All combat sets (sets = nil)
  local rAll = RG.addRule({ itemID = 91002, biomes = { forest = true }, slotMode = "auto", sets = nil })

  -- Enter Marsh in Raid set -> applies
  c.travel("Swamp of Sorrows", "")
  check(c.wears(T2) == 91001, "Raid-filtered rule applies when wearing Raid set")

  -- Switch to PvP set (id 2) while in Swamp -> Raid-filtered rule must NOT override PvP's Insignia (2005)!
  C.equipSet(2)
  run(1)
  check(c.wears(T2) == 2005, "switching to PvP set clears Raid-only override and keeps Insignia")

  -- Enter Forest while in PvP set -> All-combat-sets rule layers on top of PvP's Insignia!
  c.travel("Elwynn Forest", "")
  check(c.wears(T2) == 91002, "All-combat-sets rule layers on top of PvP set")
  c.travel("Orgrimmar", "")
  check(c.wears(T2) == 2005, "leaving Forest reverts cleanly to PvP's Insignia (2005)")

  -- Mounted interaction: while riding in Elwynn -> zone into Swamp -> Mounted Carrot stays until dismount!
  C.equipSet(1) -- back to Raid
  run(1)
  c.travel("Elwynn Forest", "")
  check(c.wears(T2) == 91002, "Forest trinket on before mounting")
  c.mounted = true
  c.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
  run(1.5)
  check(C.mountSwapped() and c.wears(T2) == 11122, "Mounted set put Carrot on a Stick in T2")
  c.travel("Swamp of Sorrows", "")
  check(c.wears(T2) == 11122, "zoning while mounted must NOT overwrite Carrot on a Stick")
  c.mounted = false
  c.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
  run(2)
  check(not C.mountSwapped() and c.wears(T2) == 91001,
    "dismounting restores and immediately applies Swamp region override, got " .. tostring(c.wears(T2)))

  -- Fishing Mode pauses Region Gear, exiting Fishing Mode re-evaluates!
  FM.enter({ set = { id = 4, name = "Fishing" } })
  run(1)
  check(FM.isActive(), "Fishing Mode active")
  c.travel("Elwynn Forest", "")
  check(c.wears(T2) ~= 91002, "Region Gear must pause while Fishing Mode is active")
  FM.exit(false)
  run(1.5)
  check(not FM.isActive() and c.wears(T2) == 91002,
    "exiting Fishing Mode re-evaluates Region Gear for Elwynn Forest, got " .. tostring(c.wears(T2)))

  -- Combat deferral: enter combat, zone to Orgrimmar (no swap in combat), leave combat -> reverts cleanly!
  FakeGame.enterCombat(c)
  c.travel("Orgrimmar", "")
  check(c.wears(T2) == 91002 and RG.pending == true, "in combat: swap deferred cleanly")
  FakeGame.leaveCombat(c)
  run(1.5)
  check(c.wears(T2) == 2004 and RG.pending == false,
    "after combat: deferred revert restores Raid's Devilsaur Eye (2004), got " .. tostring(c.wears(T2))
      .. " pending=" .. tostring(RG.pending)
      .. " swap=" .. tostring(RG.db().swap[T2] and (tostring(RG.db().swap[T2].putId) .. "->" .. tostring(RG.db().swap[T2].hadId)) or "nil")
      .. " activeSet=" .. tostring(C.activeSet() and C.activeSet().name or "nil")
      .. " mount=" .. tostring(C.mountSwapped()) .. " fish=" .. tostring(FM.isActive()))
  check(rRaid and rAll, "rules kept")
  assertClean(c, "5. sets + mount + fishing + combat")
end

-- =========================================================================
-- 6. 1-Click Discovery Toast (Show, Enable & Equip, Ignore, Suppression)
-- =========================================================================
do
  local c = mk({ zone = "Orgrimmar" })
  local RG = c.ns.regionGear

  -- No rules yet; carry Briarwood Reed (91001) in bags. Enter Swamp -> subtle zone-style message strip!
  c.travel("Swamp of Sorrows", "")
  check(shown(RG.toast), "discovery toast must appear for unconfigured matching bag item")
  check(RG.toast.item and RG.toast.item.itemID == 91001, "toast must name Briarwood Reed")
  check(not RG.toast:IsMouseEnabled(), "toast container must be click-through like zone message, not a heavy box")
  check(RG.toast.headline and tostring(RG.toast.headline:GetText() or ""):lower():find("|cff" .. RG.regionColor("marsh").hex:lower(), 1, true) ~= nil,
    "toast headline colors Marsh in its biome color")
  check(RG.toast.settingsBtn ~= nil and RG.toast.settingsBtn:GetWidth() <= 64 and RG.toast.settingsBtn:GetHeight() <= 18,
    "toast has a small unobtrusive Settings deep-link")
  -- Zero OnUpdate scripts on toast (one-shot ns.after auto-dismiss only)
  check(RG.toast:GetScript("OnUpdate") == nil, "toast must NOT use OnUpdate")

  -- Clicking small Settings link deep-links directly into Character Panel -> Sets -> Region drawer!
  local C = c.ns.char
  FakeGame.click(c, RG.toast.settingsBtn)
  run(0.2)
  check(not shown(RG.toast), "toast hides after clicking Settings deep-link")
  check(shown(C.frame) and C.setsSheet and shown(C.setsSheet.regionDrawer),
    "toast Settings deep-link opens Character Panel -> Sets -> Region drawer")
  C.close()

  -- Re-enter Swamp -> toast returns for 1-click Equip!
  c.travel("Orgrimmar", "")
  c.travel("Swamp of Sorrows", "")
  check(shown(RG.toast), "toast returns when re-entering Swamp before enabling")
  FakeGame.click(c, RG.toast.enableBtn)
  run(0.5)
  check(not shown(RG.toast), "toast hides after Enable & Equip")
  check(c.wears(T2) == 91001 and #RG.db().rules == 1, "1-click Enable & Equip adds rule and equips item")

  -- Enter Elwynn Forest -> toast for Rune of the Guard Captain (91002); click Ignore!
  c.travel("Elwynn Forest", "")
  check(shown(RG.toast) and RG.toast.item.itemID == 91002, "toast offers Rune of the Guard Captain in Forest")
  FakeGame.click(c, RG.toast.ignoreBtn)
  run(0.5)
  check(not shown(RG.toast) and RG.db().ignored[91002] == true, "Ignore hides toast and persists ignore flag")

  -- Re-enter Elwynn Forest -> ignored item never toasts again
  c.travel("Orgrimmar", "")
  c.travel("Elwynn Forest", "")
  check(not shown(RG.toast), "ignored item must never re-toast")

  -- Combat suppresses toast
  FakeGame.enterCombat(c)
  c.travel("Winterspring", "")
  check(not shown(RG.toast), "toast must not pop during combat")
  FakeGame.leaveCombat(c)
  run(1)

  -- Auto-dismiss after timeout when not clicked
  c.travel("Burning Steppes", "")
  check(shown(RG.toast) and RG.toast.item.itemID == 91005, "toast offers Embercore Talisman in Burning Steppes")
  run(16)
  check(not shown(RG.toast), "toast auto-dismisses cleanly after timeout")
  assertClean(c, "6. discovery toast")
end

-- =========================================================================
-- 7. Character Panel -> Sets UI, Paperdoll Slot Badges, Tooltip, Escape, /ff region
-- =========================================================================
do
  local c = mk({ zone = "Orgrimmar" })
  local C, RG = c.ns.char, c.ns.regionGear
  RG.addRule({ itemID = 91004, biomes = { cavern = true }, slotMode = "auto" })
  c.travel("Deadmines", "")
  check(c.wears(T2) == 91004, "Deadmines override active")

  C.open()
  C.setColumn("sets")
  C.refresh()
  run(0.5)

  local S = C.setsSheet
  check(shown(S.regionBtn), "Region button visible on Sets tab")
  check(not rectsOverlap(c, S.equipVisual, S.regionBtn), "Region button must not overlap Equip")
  check(not rectsOverlap(c, S.save, S.regionBtn), "Region button must not overlap Save")
  check(tostring(S.regionBtn:GetText() or ""):find("1", 1, true) ~= nil,
    "Region button shows active override count (1), got: " .. tostring(S.regionBtn:GetText()))

  -- Paperdoll slot badge visible on Trinket 2 (slot 14) in around view AND list view, hidden on Trinket 1
  local aroundT2 = C.aroundView.slots.trinket2
  local aroundT1 = C.aroundView.slots.trinket1
  check(aroundT2.regionBadge and shown(aroundT2.regionBadge), "around-hero Trinket 2 shows RG badge")
  check(not aroundT2.regionBadge:IsMouseEnabled(), "RG badge must have EnableMouse(false)")
  check(not (aroundT1.regionBadge and shown(aroundT1.regionBadge)), "non-overridden Trinket 1 hides RG badge")

  -- Hovering overridden slot appends Region Gear tooltip info
  aroundT2._scripts.OnEnter(aroundT2)
  local tipJoined = table.concat(c.tooltip._lines or {}, "\n")
  check(tipJoined:find("Region Gear", 1, true) ~= nil and tipJoined:find("Devilsaur Eye", 1, true) ~= nil,
    "overridden slot tooltip must show Region Gear & revert item, got: " .. tipJoined)
  aroundT2._scripts.OnLeave(aroundT2)

  -- Switch to List view -> badge also visible on list Trinket 2 row
  C.setView("list")
  C.refresh()
  local listT2Shown = false
  for _, w in ipairs(C.allSlots or {}) do
    if w.slot and w.data and w.data.slot == T2 and w.regionBadge and shown(w.regionBadge) then
      listT2Shown = true
    end
  end
  check(listT2Shown, "list-view Trinket 2 row must show RG badge")
  C.setView("around")
  C.refresh()

  -- Open Region drawer -> S.equip secure overlay MUST hide cleanly!
  FakeGame.click(c, S.regionBtn)
  run(0.3)
  check(shown(S.regionDrawer), "Region drawer opens on click")
  check(not (S.equip and S.equip:IsShown()), "secure S.equip overlay must hide while Region drawer is open")

  -- Check zero overlap on drawer top controls & footer
  check(not rectsOverlap(c, S.regionDrawer.backBtn, S.regionDrawer.autoBtn), "Back and Auto buttons must not overlap")
  check(not rectsOverlap(c, S.regionDrawer.addBtn, S.regionDrawer.scanBtn), "Add and Scan buttons must not overlap")
  check(not rectsOverlap(c, S.regionDrawer.locBox, S.regionDrawer.clip), "Location box and scroll clip must not overlap")

  -- Open Add Item picker -> Trinkets sorted first -> pick Onyxia Scale Cloak (91007)
  FakeGame.click(c, S.regionDrawer.addBtn)
  run(0.2)
  check(shown(S.regionAddPicker), "Add Item picker opens")
  check(S.regionAddPicker.rows[1] and S.regionAddPicker.rows[1].data
    and S.regionAddPicker.rows[1].data.equipLoc == "INVTYPE_TRINKET",
    "Add Item picker must sort Trinkets first")

  -- Escape closes Add Item picker first, then Region drawer, leaving Character Panel open!
  check(C.closeLayer() == true and not shown(S.regionAddPicker) and shown(S.regionDrawer),
    "first Escape closes Add Item picker only")
  check(C.closeLayer() == true and not shown(S.regionDrawer) and shown(C.frame),
    "second Escape closes Region drawer, keeping Character Panel open")

  -- Slash command /ff region
  FakeGame.runSlash(c, "/ff region off")
  check(RG.db().enabled == false and c.wears(T2) == 2004, "/ff region off disables & reverts")
  FakeGame.runSlash(c, "/ff region on")
  check(RG.db().enabled == true and c.wears(T2) == 91004, "/ff region on re-enables & equips")
  FakeGame.runSlash(c, "/ff region open")
  check(shown(C.frame) and shown(S.regionDrawer), "/ff region open opens Character Panel -> Sets -> Region drawer")

  -- Combat-safe check: close panel in combat with Region drawer open
  FakeGame.enterCombat(c)
  C.close()
  FakeGame.leaveCombat(c)
  run(0.5)
  assertClean(c, "7. UI + badges + slash + combat")
end

-- =========================================================================
-- 8. Zone-Style Region Gear Swap Notification Banner (region-colored)
-- =========================================================================
do
  local c = mk({ zone = "Orgrimmar" })
  local RG = c.ns.regionGear

  -- Every biome + water + zone + revert has a valid, readable color entry
  check(type(RG.REGION_COLORS) == "table" and type(RG.regionColor) == "function",
    "RG.REGION_COLORS and RG.regionColor must exist")
  for _, b in ipairs(RG.BIOMES) do
    local col = RG.regionColor(b.key)
    check(type(col) == "table" and type(col.hex) == "string" and #col.hex == 6
      and type(col[1]) == "number" and col[1] >= 0 and col[1] <= 1,
      "valid region color for biome " .. b.key)
  end
  for _, extraKey in ipairs({ "water", "zone", "revert" }) do
    local col = RG.regionColor(extraKey)
    check(type(col) == "table" and type(col.hex) == "string" and #col.hex == 6,
      "valid region color for " .. extraKey)
  end
  check(RG.regionColor("volcanic").hex ~= RG.regionColor("forest").hex
    and RG.regionColor("snowy").hex ~= RG.regionColor("desert").hex,
    "distinct region colors across biomes")

  -- Add rules for Volcanic (91005), Cavern (91004), Snowy (91003), Water (91006)
  RG.addRule({ itemID = 91005, biomes = { volcanic = true }, slotMode = "auto" })
  RG.addRule({ itemID = 91004, biomes = { cavern = true }, slotMode = "auto" })
  RG.addRule({ itemID = 91003, biomes = { snowy = true }, slotMode = "auto" })
  RG.addRule({ itemID = 91006, water = true, slotMode = "auto" })

  -- In Orgrimmar nothing swapped -> banner stays hidden
  check(not (RG.banner and shown(RG.banner)), "banner stays hidden when no gear swapped")

  -- Travel into Burning Steppes (Volcanic) -> equips Embercore Talisman -> Volcanic-colored banner appears!
  c.travel("Burning Steppes", "")
  check(RG.banner and shown(RG.banner), "banner must appear when Region Gear equips an item")
  check(not RG.banner:IsMouseEnabled(), "banner must be click-through (EnableMouse false)")
  check(RG.banner._scripts == nil or RG.banner._scripts.OnUpdate == nil, "banner must use zero OnUpdate scripts")
  local headTxt = tostring(RG.banner.headline:GetText() or "")
  local subTxt = tostring(RG.banner.detail:GetText() or "")
  local volcHex = RG.regionColor("volcanic").hex
  check(headTxt:find("Volcanic", 1, true) ~= nil, "headline names Volcanic region: " .. headTxt)
  check(headTxt:lower():find("|cff" .. volcHex:lower(), 1, true) ~= nil,
    "headline colors Volcanic with its region hex " .. volcHex .. ": " .. headTxt)
  check(subTxt:find("Embercore Talisman", 1, true) ~= nil, "detail names equipped item: " .. subTxt)
  -- Anchored cleanly above default WoW ZoneTextFrame so banners stay out of center view (TOP, UIParent, TOP, 0, -132)
  local ptPoint, _, ptRelPoint, ptX, ptY = RG.banner:GetPoint(1)
  check(ptPoint == "TOP" and ptRelPoint == "TOP" and ptX == 0 and ptY <= -120 and ptY >= -145,
    "banner anchored cleanly above default WoW zone text area, got y=" .. tostring(ptY))

  -- Re-evaluating in the same zone with zero actual swaps must NOT re-trigger banner
  local genBefore = RG._bannerGen
  RG.evaluate("noop")
  check(RG._bannerGen == genBefore, "no-op evaluate must not re-fire banner")

  -- Auto-hides cleanly after fade duration
  run(5)
  check(not shown(RG.banner), "banner must auto-hide after display window")

  -- Multi-region swap: Barrow Deeps (Cavern + Snowy) equips both trinkets -> both regions colored in headline!
  c.travel("Barrow Deeps", "Chillhowl Cavern")
  check(shown(RG.banner), "banner appears on multi-region swap")
  local multiHead = tostring(RG.banner.headline:GetText() or "")
  local multiSub = tostring(RG.banner.detail:GetText() or "")
  check(multiHead:find("Cavern", 1, true) ~= nil and multiHead:find("Snowy", 1, true) ~= nil,
    "multi-region headline names both Cavern and Snowy: " .. multiHead)
  check(multiSub:find("Deepstone Lantern", 1, true) ~= nil, "multi-region detail includes first item: " .. multiSub)

  -- Leave into Orgrimmar -> reverts overridden slots -> subtle Base Gear Restored banner
  c.travel("Orgrimmar", "")
  check(shown(RG.banner), "banner appears when reverting back to base gear")
  local revHead = tostring(RG.banner.headline:GetText() or "")
  local revSub = tostring(RG.banner.detail:GetText() or "")
  check(revHead:find("Base Gear Restored", 1, true) ~= nil, "revert headline says Base Gear Restored: " .. revHead)
  check(revSub:find("Devilsaur Eye", 1, true) ~= nil or revSub:find("Blackhand's Breadth", 1, true) ~= nil,
    "revert detail names restored base item: " .. revSub)
  run(5)
  check(not shown(RG.banner), "revert banner auto-hides")

  -- Water swap shows Water-colored banner
  c.travel("Elwynn Forest", "Crystal Lake", true)
  check(shown(RG.banner), "banner appears on Water swap")
  local wHead = tostring(RG.banner.headline:GetText() or "")
  check(wHead:find("Water", 1, true) ~= nil
    and wHead:lower():find("|cff" .. RG.regionColor("water").hex:lower(), 1, true) ~= nil,
    "Water banner uses water color: " .. wHead)

  -- Slash preview: /ff region banner forest
  run(5)
  FakeGame.runSlash(c, "/ff region banner forest")
  check(shown(RG.banner), "/ff region banner forest shows preview banner")
  check(tostring(RG.banner.headline:GetText() or ""):find("Forest", 1, true) ~= nil,
    "preview banner shows Forest region")

  -- Small Settings deep-link on the swap banner opens Character Panel -> Sets -> Region directly
  check(RG.banner.settingsBtn ~= nil and RG.banner.settingsBtn:GetWidth() <= 64 and RG.banner.settingsBtn:GetHeight() <= 18,
    "swap banner has a small unobtrusive Settings deep-link")
  local C = c.ns.char
  FakeGame.click(c, RG.banner.settingsBtn)
  run(0.2)
  check(not shown(RG.banner), "clicking Settings hides banner")
  check(shown(C.frame) and C.setsSheet and shown(C.setsSheet.regionDrawer),
    "banner Settings deep-link opens Character Panel -> Sets -> Region drawer")
  C.close()

  -- Stacking: when banner and bag-discovery toast appear together, toast shifts above banner cleanly
  RG.showBanner({
    kind = "equip",
    items = { { name = "Embercore Talisman", quality = 4, icon = "Interface\\Icons\\INV_Misc_Gem_Fire_01", regionLabel = "Volcanic", regionKey = "volcanic" } },
  })
  RG.showToast({ itemID = 91001, name = "Briarwood Reed", quality = 3, icon = "Interface\\Icons\\INV_Misc_Root_02", biomes = { marsh = true } }, "Marsh", "marsh")
  local _, _, _, _, bY = RG.banner:GetPoint(1)
  local _, _, _, _, tY = RG.toast:GetPoint(1)
  check(tY >= bY + 60 and tY <= -40,
    "toast stacks cleanly above active swap banner without overlapping or clipping top: bY=" .. tostring(bY) .. " tY=" .. tostring(tY))
  RG.hideBanner()
  RG.hideToast()

  -- Reverse-order stacking: toast shown first at primary slot shifts above banner when banner opens
  RG.showToast({ itemID = 91001, name = "Briarwood Reed", quality = 3, icon = "Interface\\Icons\\INV_Misc_Root_02", biomes = { marsh = true } }, "Marsh", "marsh")
  local _, _, _, _, tSoloY = RG.toast:GetPoint(1)
  check(tSoloY <= -120 and tSoloY >= -145, "solo toast sits at primary above-zone-text slot, got y=" .. tostring(tSoloY))
  RG.showBanner({
    kind = "equip",
    items = { { name = "Embercore Talisman", quality = 4, icon = "Interface\\Icons\\INV_Misc_Gem_Fire_01", regionLabel = "Volcanic", regionKey = "volcanic" } },
  })
  local _, _, _, _, bY2 = RG.banner:GetPoint(1)
  local _, _, _, _, tY2 = RG.toast:GetPoint(1)
  check(tY2 >= bY2 + 60 and tY2 <= -40,
    "already-visible toast bumps above banner when banner appears: bY=" .. tostring(bY2) .. " tY=" .. tostring(tY2))
  RG.hideBanner()
  RG.hideToast()

  assertClean(c, "8. region swap banner")
end

-- =========================================================================
-- 9. Item Hover Tooltip Indicator (Biome / Region Auto-Use)
-- =========================================================================
do
  local c = mk({ zone = "Orgrimmar" })
  local RG = c.ns.regionGear
  local C = c.ns.char

  -- Configure Volcanic (91005), multi-biome Forest+Mountain (91002), Water (91006), and Raid-only Cavern (91004)
  RG.addRule({ itemID = 91005, biomes = { volcanic = true }, slotMode = "auto" })
  RG.addRule({ itemID = 91002, biomes = { forest = true, mountain = true }, slotMode = "auto" })
  RG.addRule({ itemID = 91006, water = true, slotMode = "auto" })
  local cavRule = RG.addRule({ itemID = 91004, biomes = { cavern = true }, sets = { [1] = "Raid" }, slotMode = "auto" })

  local function findBagSlot(itemID)
    for idx, entry in ipairs(c.opts.bags[0]) do
      if entry and entry.id == itemID then return 0, idx end
    end
    error("item " .. tostring(itemID) .. " not in bag 0", 2)
  end

  local function tipText(tt)
    return table.concat((tt or c.tooltip)._lines or {}, "\n")
  end

  local function countMatches(str, needle)
    local n, pos = 0, 1
    while true do
      local i = str:find(needle, pos, true)
      if not i then break end
      n = n + 1
      pos = i + #needle
    end
    return n
  end

  -- 9.1 Hovering a configured Volcanic item in bags shows Region Gear auto-use + Volcanic
  local b, s = findBagSlot(91005)
  c.tooltip:SetBagItem(b, s)
  local txtVolc = tipText()
  check(txtVolc:find("Region Gear", 1, true) ~= nil and txtVolc:find("Volcanic", 1, true) ~= nil,
    "9.1: bag hover on Volcanic item must show Region Gear & Volcanic, got: " .. txtVolc)
  check(countMatches(txtVolc, "Region Gear") == 1,
    "9.1: Region Gear line must appear exactly once, got: " .. txtVolc)

  -- 9.2 Hovering a multi-biome item in bags lists both biomes
  b, s = findBagSlot(91002)
  c.tooltip:SetBagItem(b, s)
  local txtMulti = tipText()
  check(txtMulti:find("Forest", 1, true) ~= nil and txtMulti:find("Mountain", 1, true) ~= nil,
    "9.2: bag hover on multi-biome item must list Forest and Mountain, got: " .. txtMulti)

  -- 9.3 Hovering a Water item in bags shows Water
  b, s = findBagSlot(91006)
  c.tooltip:SetBagItem(b, s)
  local txtWater = tipText()
  check(txtWater:find("Region Gear", 1, true) ~= nil and txtWater:find("Water", 1, true) ~= nil,
    "9.3: bag hover on Water item must show Water, got: " .. txtWater)

  -- 9.4 Hovering a set-restricted item in bags shows the set filter (Raid)
  b, s = findBagSlot(91004)
  c.tooltip:SetBagItem(b, s)
  local txtSet = tipText()
  check(txtSet:find("Cavern", 1, true) ~= nil and txtSet:find("Raid", 1, true) ~= nil,
    "9.4: bag hover on set-restricted item must show Cavern and Raid, got: " .. txtSet)

  -- 9.5 Hovering a PAUSED rule still identifies it as a biome set item, labeled Paused
  RG.toggleRule(cavRule.id, false)
  c.tooltip:SetBagItem(b, s)
  local txtPaused = tipText()
  check(txtPaused:find("Region Gear", 1, true) ~= nil and txtPaused:find("Paused", 1, true) ~= nil
    and txtPaused:find("Cavern", 1, true) ~= nil,
    "9.5: paused rule bag hover must show Paused and Cavern, got: " .. txtPaused)
  RG.toggleRule(cavRule.id, true)

  -- 9.6 Hovering a NORMAL non-Region-Gear item adds ZERO Region Gear lines
  b, s = findBagSlot(2005)
  c.tooltip:SetBagItem(b, s)
  local txtNorm = tipText()
  check(txtNorm:find("Region Gear", 1, true) == nil,
    "9.6: normal item hover must not show Region Gear, got: " .. txtNorm)

  -- 9.7 Travel into Burning Steppes (Volcanic) -> Embercore Talisman auto-equips -> paperdoll slot hover shows Active + Reverts to WITHOUT duplicates!
  c.travel("Burning Steppes", "")
  check(c.wears(T2) == 91005, "9.7: Embercore Talisman auto-equipped in Volcanic zone")
  C.open()
  C.refresh()
  local aroundT2 = C.aroundView.slots.trinket2
  aroundT2._scripts.OnEnter(aroundT2)
  local txtEquipped = tipText()
  check(txtEquipped:find("Region Gear", 1, true) ~= nil and txtEquipped:find("Volcanic", 1, true) ~= nil
    and txtEquipped:find("Devilsaur Eye", 1, true) ~= nil,
    "9.7: equipped active slot hover shows Region Gear, Volcanic & revert item, got: " .. txtEquipped)
  check(countMatches(txtEquipped, "Region Gear") == 1,
    "9.7: paperdoll slot hover must NOT duplicate Region Gear lines, got: " .. txtEquipped)
  aroundT2._scripts.OnLeave(aroundT2)
  C.close()

  -- 9.8 Blizzard GameTooltip:SetInventoryItem (without FantasyForce panel) also shows active override + revert item
  c.tooltip:SetOwner(c.env.UIParent, "ANCHOR_NONE")
  c.tooltip:SetInventoryItem("player", T2)
  local txtBlizzSlot = tipText()
  check(txtBlizzSlot:find("Region Gear", 1, true) ~= nil and txtBlizzSlot:find("Devilsaur Eye", 1, true) ~= nil,
    "9.8: Blizzard inventory slot hover shows active override & revert item, got: " .. txtBlizzSlot)
  check(countMatches(txtBlizzSlot, "Region Gear") == 1,
    "9.8: Blizzard inventory slot hover must appear once, got: " .. txtBlizzSlot)

  -- 9.9 Item link hover (ItemRefTooltip) also shows Region Gear biome info
  if c.env.ItemRefTooltip then
    c.env.ItemRefTooltip:SetHyperlink("|cffa335ee|Hitem:91005::::::::60:::::|h[Embercore Talisman]|h|r")
    local txtRef = tipText(c.env.ItemRefTooltip)
    check(txtRef:find("Region Gear", 1, true) ~= nil and txtRef:find("Volcanic", 1, true) ~= nil,
      "9.9: ItemRefTooltip link hover shows Region Gear & Volcanic, got: " .. txtRef)
  end

  -- 9.10 Secret tooltip data does not throw
  local SECRET = setmetatable({}, { __tostring = function() error("secret") end })
  c.env.issecretvalue = function(v) return rawequal(v, SECRET) end
  if c.ttItemPost then
    c.ttItemPost(c.tooltip, SECRET)
    c.ttItemPost(c.tooltip, { id = SECRET })
  end

  assertClean(c, "9. item hover tooltip indicator")
end

-- Legacy client without TooltipDataProcessor: paperdoll C.regionSlotTip fallback still works with zero hooks!
do
  local c = mk({ zone = "Orgrimmar", noTooltipProcessor = true })
  local RG = c.ns.regionGear
  local C = c.ns.char
  RG.addRule({ itemID = 91005, biomes = { volcanic = true }, slotMode = "auto" })
  c.travel("Burning Steppes", "")
  C.open()
  C.refresh()
  local aroundT2 = C.aroundView.slots.trinket2
  aroundT2._scripts.OnEnter(aroundT2)
  local txtLegacy = table.concat(c.tooltip._lines or {}, "\n")
  check(txtLegacy:find("Region Gear", 1, true) ~= nil and txtLegacy:find("Devilsaur Eye", 1, true) ~= nil,
    "9.11: legacy client without TooltipDataProcessor still shows paperdoll Region Gear tooltip, got: " .. txtLegacy)
  aroundT2._scripts.OnLeave(aroundT2)
  C.close()
  assertClean(c, "9.11 legacy tooltip fallback")
end
