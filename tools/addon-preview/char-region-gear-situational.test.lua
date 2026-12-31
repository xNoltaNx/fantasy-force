-- Smart Region Gear situational & creature-type auto-detection suite (CharRegionGear.lua):
-- 1. Undead (Rune of the Dawn, Seal of the Dawn, Mark of the Champion, Argent Dawn Commission, Blessed Undead Slaying)
-- 2. Dragonkin (Onyxia Scale Cloak Shadow Flame, Dragonkin gear), Demons, Beasts, Elementals, Giants, Mechanical, BG/Dungeon/Raid, Water
-- 3. False-positive rejection (Arcanite Dragonling / summons / toys / flavor quotes)
-- 4. Zone/dungeon creature affinity auto-swap (Stratholme/Naxx -> Undead; BWL/UBRS/Onyxia -> Dragonkin)
-- 5. Live out-of-combat target creature-type auto-swap + sticky same-zone anti-flap + hostile-switch revert + zone-change clear
-- 6. Detected-in-bags "+ Enable" button geometry (zero "+ Ena..." clipping, zero overlap), creatures/contexts in picker & item hover tooltip
-- 7. WoW Forever custom zones (Shaper's Terrace, Alcaz Island Prison, Excavation Site: Wetlands)

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1797300000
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
    if n > 10000 then error("timer storm", 2) end
  end
  now = stop
end
local function check(cond, msg) if not cond then error(msg or "check failed", 2) end end
local function shown(f) return f and f:IsVisible() and true or false end

local HEAD, CHEST, T1, T2, BACK, F2, MAIN = 1, 5, 13, 14, 15, 12, 16
local ITEMS = {
  [2001] = { name = "Robe of the Archmage", quality = 4, slot = CHEST, equip = "INVTYPE_ROBE" },
  [2002] = { name = "Staff of Dominance", quality = 4, slot = MAIN, equip = "INVTYPE_2HWEAPON" },
  [2003] = { name = "Blackhand's Breadth", quality = 3, slot = T1, equip = "INVTYPE_TRINKET",
    lines = { "Equip: Improves your chance to get a critical strike by 2%." } },
  [2004] = { name = "Devilsaur Eye", quality = 3, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Use: Increases Attack Power by 150 for 20 sec." } },
  [2006] = { name = "Cape of the Black Baron", quality = 3, slot = BACK, equip = "INVTYPE_CLOAK" },
  [2009] = { name = "Tarnished Elven Ring", quality = 3, slot = F2, equip = "INVTYPE_FINGER" },
  -- Classic & Forever creature-type / situational items
  [19812] = { name = "Rune of the Dawn", quality = 3, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Equip: Increases damage done to Undead by magical spells and effects by up to 48.",
      "Equip: Allows the wearer to obtain Scourgestones from the Undead." } },
  [13209] = { name = "Seal of the Dawn", quality = 3, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Equip: Increases attack power by 81 when fighting Undead." } },
  [23207] = { name = "Mark of the Champion", quality = 4, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Equip: Increases damage done to Undead and Demons by magical spells and effects by up to 85." } },
  [12846] = { name = "Argent Dawn Commission", quality = 2, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Equip: Allows the wearer to obtain Scourgestones from the Undead." } },
  [15138] = { name = "Onyxia Scale Cloak", quality = 4, slot = BACK, equip = "INVTYPE_CLOAK",
    lines = { "Equip: Protects the wearer from Shadow Flame.", "\"Crafted from the scales of Onyxia.\"" } },
  [93001] = { name = "Drakefang Slaying Band", quality = 3, slot = F2, equip = "INVTYPE_FINGER",
    lines = { "Equip: Increases spell power by 40 against Dragonkin." } },
  [93002] = { name = "Felbane Charm", quality = 3, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Equip: Increases attack power by 60 against Demons." } },
  [93003] = { name = "Wildheart Talisman", quality = 3, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Equip: Increases critical strike chance by 3% against Beasts." } },
  [93004] = { name = "Tidecaller Loop", quality = 3, slot = F2, equip = "INVTYPE_FINGER",
    lines = { "Equip: Increases spell power by 30 against Elementals." } },
  [93005] = { name = "Titanbreaker Signet", quality = 3, slot = F2, equip = "INVTYPE_FINGER",
    lines = { "Equip: Increases attack power by 55 against Giants." } },
  [93006] = { name = "Sparkplug Charm", quality = 3, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Equip: Increases damage done to Mechanical targets by 5%." } },
  [93007] = { name = "Frostwolf Insignia", quality = 3, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Equip: While in Alterac Valley or Battlegrounds, increases Stamina by 25." } },
  [10506] = { name = "Deepdive Helmet", quality = 3, slot = HEAD, equip = "INVTYPE_HEAD",
    lines = { "Equip: Allows underwater breathing." } },
  -- False-positive traps (summons, toys, flavor text)
  [16022] = { name = "Arcanite Dragonling", quality = 3, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Use: Activates your Arcanite Dragonling to fight for you for 1 min." } },
  [10725] = { name = "Gnomish Battle Chicken", quality = 3, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Use: Summons a Mechanical Battle Chicken to fight for you." } },
  [94001] = { name = "Skeletal Bell", quality = 3, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Use: Summons an Undead minion to fight beside you." } },
  [94002] = { name = "Lorebound Ring", quality = 3, slot = F2, equip = "INVTYPE_FINGER",
    lines = { "+14 Intellect", "\"Forged to battle the Undead scourge.\"" } },
}

local function makeTipData(id)
  local it = ITEMS[tonumber(id) or 0]
  if not it then return nil end
  local lines = { { leftText = it.name } }
  for _, ln in ipairs(it.lines or {}) do lines[#lines + 1] = { leftText = ln } end
  return { lines = lines }
end

local function mk()
  timers = {}
  local bag = {}
  for id in pairs(ITEMS) do
    if id ~= 2001 and id ~= 2002 and id ~= 2003 and id ~= 2004 and id ~= 2006 and id ~= 2009 then
      bag[#bag + 1] = { id = id, count = 1 }
    end
  end
  table.sort(bag, function(a, b) return a.id < b.id end)
  bag[#bag + 1] = false
  local c = FakeGame.newClient({
    name = "Azujin Rimetusk", class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", level = 60,
    sources = SOURCES, db = {}, charDB = {}, known = { Fishing = true }, items = ITEMS,
    equipped = { [CHEST] = { 2001 }, [MAIN] = { 2002 }, [T1] = { 2003 }, [T2] = { 2004 }, [BACK] = { 2006 }, [F2] = { 2009 } },
    bags = { [0] = bag },
    sets = { { id = 1, name = "Raid", icon = 132644,
      items = { [CHEST] = 2001, [MAIN] = 2002, [T1] = 2003, [T2] = 2004, [BACK] = 2006, [F2] = 2009 } } },
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return math.floor(now) end, now = function() return now end, after = after,
    roster = function() return { { name = "Azujin Rimetusk", class = "MAGE", level = 60, online = true, rank = "Officer", rankIndex = 1 } } end,
  })
  c.zone, c.subZone, c.instType, c.resting = "Orgrimmar", "", "none", false
  c.target = nil
  c.env.GetRealZoneText = function() return c.zone end
  c.env.GetZoneText = function() return c.zone end
  c.env.GetSubZoneText = function() return c.subZone end
  c.env.IsInInstance = function() return c.instType ~= "none", c.instType end
  c.env.IsResting = function() return c.resting end
  c.env.UnitExists = function(u) return u == "target" and c.target ~= nil or u == "player" end
  c.env.UnitCanAttack = function(_, u) return u == "target" and c.target ~= nil and c.target.hostile == true end
  c.env.UnitIsDeadOrGhost = function(u) return u == "target" and c.target ~= nil and c.target.dead == true end
  c.env.UnitIsPlayer = function(u) return u == "target" and c.target ~= nil and c.target.player == true end
  c.env.UnitCreatureType = function(u) return u == "target" and c.target and c.target.ctype or nil end
  c.env.C_TooltipInfo = {
    GetBagItem = function(b, s)
      local e = c.opts.bags and c.opts.bags[b] and c.opts.bags[b][s]
      return e and e.id and makeTipData(e.id) or nil
    end,
    GetInventoryItem = function(_, sl)
      local id = c.env.GetInventoryItemID("player", sl)
      return id and makeTipData(id) or nil
    end,
  }
  c.wears = function(sl) return c.env.GetInventoryItemID("player", sl) end
  c.travel = function(z, sz, inst)
    c.zone, c.subZone = z or "", sz or ""
    if inst ~= nil then c.instType = inst end
    c.fire("ZONE_CHANGED_NEW_AREA")
    run(0.3)
  end
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  run(1.5)
  return c, c.ns.regionGear, c.ns.char
end

local function rectsOverlap(c, a, b)
  local al, ab, aw, ah = FakeGame.rect(c, a)
  local bl, bb, bw, bh = FakeGame.rect(c, b)
  check(al and bl, "both frames must resolve rects")
  return not ((al + aw <= bl + 0.5) or (bl + bw <= al + 0.5) or (ab + ah <= bb + 0.5) or (bb + bh <= ab + 0.5))
end

do
  local c, RG, C = mk()

  -- 1 & 2. Auto-detect all creature-type, Shadow Flame, BG, and Water items
  local inv = RG.scanInventory(true)
  local byId = {}
  for _, d in ipairs(inv.detected) do byId[d.itemID] = d end

  check(byId[19812] and byId[19812].creatures and byId[19812].creatures.undead, "1: detects Rune of the Dawn -> Undead")
  check(byId[13209] and byId[13209].creatures and byId[13209].creatures.undead, "1: detects Seal of the Dawn -> Undead")
  check(byId[23207] and byId[23207].creatures and byId[23207].creatures.undead and byId[23207].creatures.demon,
    "1: detects Mark of the Champion -> Undead + Demon")
  check(byId[12846] and byId[12846].creatures and byId[12846].creatures.undead, "1: detects Argent Dawn Commission -> Undead")
  check(byId[15138] and byId[15138].creatures and byId[15138].creatures.dragonkin
    and byId[15138].zones and byId[15138].zones["onyxia's lair"] and byId[15138].zones["blackwing lair"],
    "2: detects Onyxia Scale Cloak -> Dragonkin + Onyxia's Lair + BWL")
  check(byId[93001] and byId[93001].creatures and byId[93001].creatures.dragonkin, "2: detects Dragonkin ring")
  check(byId[93002] and byId[93002].creatures and byId[93002].creatures.demon, "2: detects Demon trinket")
  check(byId[93003] and byId[93003].creatures and byId[93003].creatures.beast, "2: detects Beast trinket")
  check(byId[93004] and byId[93004].creatures and byId[93004].creatures.elemental, "2: detects Elemental ring")
  check(byId[93005] and byId[93005].creatures and byId[93005].creatures.giant, "2: detects Giant ring")
  check(byId[93006] and byId[93006].creatures and byId[93006].creatures.mechanical, "2: detects Mechanical trinket")
  check(byId[93007] and byId[93007].contexts and byId[93007].contexts.bg and byId[93007].zones["alterac valley"],
    "2: detects Frostwolf Insignia -> Battleground + Alterac Valley")
  check(byId[10506] and byId[10506].water == true, "2: detects Deepdive Helmet -> Water")

  -- 3. False-positive rejection
  check(byId[16022] == nil, "3: Arcanite Dragonling summon must NOT auto-detect")
  check(byId[10725] == nil, "3: Gnomish Battle Chicken summon must NOT auto-detect")
  check(byId[94001] == nil, "3: Skeletal Bell summon must NOT auto-detect")
  check(byId[94002] == nil, "3: flavor quote mentioning Undead must NOT auto-detect")

  -- 4. WoW Forever custom zones classify cleanly
  c.zone, c.subZone = "Shaper's Terrace", ""
  check(RG.currentLocation().biomes.forest and RG.currentLocation().biomes.mountain, "7: Shaper's Terrace biomes")
  c.zone, c.subZone = "Alcaz Island Prison", ""
  check(RG.currentLocation().biomes.stronghold, "7: Alcaz Island Prison stronghold")
  c.zone, c.subZone = "Excavation Site: Wetlands", ""
  check(RG.currentLocation().biomes.marsh and RG.currentLocation().biomes.cavern, "7: Excavation Site: Wetlands biomes")

  -- 5. Drawer "+ Enable" button width >= 54px, zero overlap, clicking carries creatures into rule
  c.travel("Orgrimmar", "", "none")
  C.open() C.setColumn("sets") C.openRegionDrawer() run(0.2)
  local D = C.setsSheet.regionDrawer
  check(D.detRows[1] and shown(D.detRows[1]), "6: detected row shown")
  local det = D.detRows[1]
  check(det.addBtn:GetWidth() >= 54, "6: + Enable button wide enough to never clip (+ Ena...), got " .. tostring(det.addBtn:GetWidth()))
  check(not rectsOverlap(c, det.name, det.addBtn), "6: item name clear of + Enable button")
  check(not rectsOverlap(c, det.addBtn, det.ignBtn), "6: + Enable button clear of x ignore button")

  -- Enable Rune of the Dawn (Undead), Onyxia Scale Cloak (Dragonkin+Ony/BWL), Drakefang Band (Dragonkin)
  RG.addRule({ itemID = 19812, creatures = { undead = true }, slotMode = "auto" })
  RG.addRule({ itemID = 93001, creatures = { dragonkin = true }, slotMode = "auto" })
  RG.addRule({ itemID = 15138, creatures = { dragonkin = true },
    zones = { ["onyxia's lair"] = "Onyxia's Lair", ["blackwing lair"] = "Blackwing Lair" }, slotMode = "auto" })
  C.close()

  -- 6. Zone/dungeon creature affinity auto-swap
  c.travel("Stratholme", "", "party")
  check(c.wears(T2) == 19812, "4: Rune of the Dawn auto-equips in Stratholme (Undead dungeon)")
  c.travel("Orgrimmar", "", "none")
  check(c.wears(T2) == 2004, "4: Rune of the Dawn reverts when leaving Stratholme to Orgrimmar")

  c.travel("Blackwing Lair", "", "raid")
  check(c.wears(F2) == 93001 and c.wears(BACK) == 15138, "4: Dragonkin ring + Onyxia Cloak auto-equip in BWL")
  c.travel("Orgrimmar", "", "none")
  check(c.wears(F2) == 2009 and c.wears(BACK) == 2006, "4: Dragonkin gear reverts in Orgrimmar")

  -- 7. Live out-of-combat target creature-type auto-swap + sticky anti-flap + hostile switch revert
  c.travel("Burning Steppes", "", "none")
  check(c.wears(F2) == 2009, "5: Burning Steppes starts in base ring before targeting Dragonkin")
  c.target = { hostile = true, ctype = "Dragonkin" }
  c.fire("PLAYER_TARGET_CHANGED")
  run(0.2)
  check(c.wears(F2) == 93001, "5: targeting a hostile Dragonkin out of combat equips Drakefang Band")
  -- Clearing target between kills keeps Dragonkin ring sticky (no flapping while looting!)
  c.target = nil
  c.fire("PLAYER_TARGET_CHANGED")
  run(0.2)
  check(c.wears(F2) == 93001, "5: clearing target between mobs keeps Dragonkin ring sticky")
  -- Targeting a different hostile creature type (Humanoid) reverts cleanly!
  c.target = { hostile = true, ctype = "Humanoid" }
  c.fire("PLAYER_TARGET_CHANGED")
  run(0.2)
  check(c.wears(F2) == 2009, "5: targeting a hostile Humanoid reverts Dragonkin ring")
  -- Targeting an Undead mob in combat yields cleanly without blocked call or surprise post-combat swap
  FakeGame.enterCombat(c)
  c.target = { hostile = true, ctype = "Undead" }
  c.fire("PLAYER_TARGET_CHANGED")
  check(c.wears(T2) == 2004, "5: no swap in combat on target change")
  FakeGame.leaveCombat(c)
  run(0.5)
  check(c.wears(T2) == 2004, "5: leaving combat does not surprise-swap from mid-fight target")
  -- Targeting a living hostile Undead out of combat (pre-pull) equips immediately
  c.fire("PLAYER_TARGET_CHANGED")
  run(0.2)
  check(c.wears(T2) == 19812, "5: out-of-combat target Undead swap applies cleanly before pull")
  -- Zoning back to Orgrimmar clears target creature and reverts
  c.target = nil
  c.travel("Orgrimmar", "", "none")
  check(c.wears(T2) == 2004, "5: zoning clears sticky target creature and reverts")

  -- 8. Bag item hover tooltip shows Undead on Rune of the Dawn, and Blizzard SetInventoryItem shows active revert
  local bagSlot
  for idx, e in ipairs(c.opts.bags[0]) do if e and e.id == 19812 then bagSlot = idx break end end
  c.tooltip:SetBagItem(0, bagSlot)
  local tipTxt = table.concat(c.tooltip._lines or {}, "\n")
  check(tipTxt:find("Region Gear", 1, true) ~= nil and tipTxt:find("Undead", 1, true) ~= nil,
    "6: bag hover on Rune of the Dawn shows Region Gear & Undead, got: " .. tipTxt)
  c.travel("Stratholme", "", "party")
  c.tooltip:SetOwner(c.env.UIParent, "ANCHOR_NONE")
  c.tooltip:SetInventoryItem("player", T2)
  local invTxt = table.concat(c.tooltip._lines or {}, "\n")
  check(invTxt:find("Region Gear", 1, true) ~= nil and invTxt:find("Devilsaur Eye", 1, true) ~= nil,
    "6b: SetInventoryItem shows Active & Devilsaur Eye; invSlot=" .. tostring(c.tooltip._invSlot)
    .. " bagItem=" .. tostring(c.tooltip._bagItem)
    .. " owner=" .. tostring(c.tooltip:GetOwner() and c.tooltip:GetOwner():GetName())
    .. " active14=" .. tostring(RG.activeSwaps()[T2] ~= nil)
    .. " got: " .. invTxt)

  check(#(c.blocked or {}) == 0 and #c.errors == 0 and #FakeGame.tainted(c) == 0 and C.hookError == nil, "clean")
end

print("char-region-gear-situational: all checks passed")
