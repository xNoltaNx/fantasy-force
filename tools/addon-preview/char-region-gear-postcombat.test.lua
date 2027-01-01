-- Smart Region Gear post-combat silence & real-WoW async equipToSlot TDD suite (run by kos.test.ts):
-- 1. Mid-combat PLAYER_TARGET_CHANGED (targeting/switching/killing mobs during a fight) MUST NOT mutate
--    _targetCreature, MUST NOT arm RG.pending, and MUST dispatch ZERO gear equips when combat ends.
-- 2. Real-WoW asynchronous EquipCursorItem (GetInventoryItemID updates 100ms later, NOT synchronously):
--    - equipToSlot still records d.swap[slot] with accurate pre-pickup bag putSig and shows the swap banner.
--    - A second RG.evaluate while in-flight (< 1.5s) does NOT wipe d.swap or dispatch a duplicate equip.
--    - Async revertSlot still shows the Base Gear Restored banner and clears d.swap cleanly.
-- 3. Genuine mid-combat zone/water transitions STILL defer cleanly and swap with a visible banner after combat.
-- 4. /ff region debug reports current state and lastSwap for instant in-game troubleshooting.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1796700000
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
    if n > 20000 then error("timer storm in char-region-gear-postcombat.test.lua", 2) end
  end
  now = stop
end

local function check(cond, msg)
  if not cond then error(msg or "check failed", 2) end
end
local function shown(f) return f and f:IsVisible() and true or false end

local CHEST, T1, T2, MAIN = 5, 13, 14, 16
local ITEMS = {
  [2001] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, slot = CHEST, equip = "INVTYPE_ROBE" },
  [2002] = { name = "Staff of Dominance", quality = 4, ilvl = 70, slot = MAIN, equip = "INVTYPE_2HWEAPON" },
  [2003] = { name = "Blackhand's Breadth", quality = 3, ilvl = 63, slot = T1, equip = "INVTYPE_TRINKET" },
  [2004] = { name = "Devilsaur Eye", quality = 3, ilvl = 60, slot = T2, equip = "INVTYPE_TRINKET" },
  [19812] = { name = "Rune of the Dawn", quality = 3, ilvl = 63, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Equip: Increases damage done to Undead by magical spells and effects by up to 48." } },
  [91005] = { name = "Embercore Talisman", quality = 4, ilvl = 68, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Equip: While in Volcanic areas, increases Fire and Spell damage by 45." } },
  [91006] = { name = "Verdant Forest Charm", quality = 4, ilvl = 66, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Equip: While in Forest and Grassland areas, increases Spell damage by 42." } },
  [93001] = { name = "Drakefang Talisman", quality = 4, ilvl = 66, slot = T2, equip = "INVTYPE_TRINKET",
    lines = { "Equip: Increases Attack Power by 60 when fighting Dragonkin." } },
}

local function mk(extra)
  extra = extra or {}
  timers = {}
  local blocked = {}
  local c = FakeGame.newClient({
    name = "Nolta",
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    level = 60,
    sources = SOURCES,
    db = extra.db or {},
    charDB = extra.charDB or {},
    items = ITEMS,
    equipped = { [CHEST] = { 2001 }, [MAIN] = { 2002 }, [T1] = { 2003 }, [T2] = { 2004 } },
    bags = {
      [0] = {
        { id = 19812, count = 1 },
        { id = 91005, count = 1 },
        { id = 91006, count = 1 },
        { id = 93001, count = 1 },
        false,
      },
    },
    sets = {
      { id = 1, name = "Raid", icon = "Interface\\Icons\\INV_Staff_13",
        items = { [CHEST] = 2001, [MAIN] = 2002, [T1] = 2003, [T2] = 2004 } },
    },
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return math.floor(now) end,
    now = function() return now end,
    after = after,
    onBlocked = function(what) blocked[#blocked + 1] = what end,
    roster = function()
      return { { name = "Nolta", class = "MAGE", level = 60, online = true, rank = "Officer", rankIndex = 1 } }
    end,
  })
  c.blocked = blocked
  c.zone = extra.zone or "Tanaris"
  c.subZone = ""
  c.swimming = false
  c.target = nil
  c.env.GetRealZoneText = function() return c.zone end
  c.env.GetZoneText = function() return c.zone end
  c.env.GetSubZoneText = function() return c.subZone end
  c.env.IsSwimming = function() return c.swimming end
  c.env.IsMounted = function() return false end
  c.env.UnitOnTaxi = function(u) return u == "player" and (c.onTaxi and true or false) end
  c.env.IsFlying = function() return c.flying and true or false end
  c.env.UnitIsDeadOrGhost = function(u)
    if u == "target" then return c.target and c.target.dead or false end
    return false
  end
  c.env.UnitExists = function(u) return u == "player" or (u == "target" and c.target ~= nil) end
  c.env.UnitCanAttack = function(_, u) return u == "target" and c.target and c.target.hostile or false end
  c.env.UnitIsPlayer = function(u) return u == "player" or (u == "target" and c.target and c.target.isPlayer or false) end
  c.env.UnitCreatureType = function(u) return u == "target" and c.target and c.target.ctype or nil end
  c.wears = function(slot) return c.env.GetInventoryItemID("player", slot) end

  c.equipCalls = 0
  local origEquipCursor = c.env.EquipCursorItem
  local origPickupInv = c.env.PickupInventoryItem
  local origEquipByName = c.env.EquipItemByName
  c.asyncLag = extra.asyncLag or 0

  local function runOrDelay(fn, ...)
    c.equipCalls = c.equipCalls + 1
    if c.asyncLag > 0 then
      local args = { ... }
      -- Snapshot cursor item before ClearCursor wipes it right after EquipCursorItem!
      local cur = c.cursor
      after(c.asyncLag, function()
        local prev = c.cursor
        c.cursor = cur
        fn(table.unpack(args))
        c.cursor = prev
        c.fire("PLAYER_EQUIPMENT_CHANGED", args[1], false)
        c.fire("BAG_UPDATE_DELAYED")
      end)
    else
      fn(...)
    end
  end

  c.env.EquipCursorItem = function(slot) runOrDelay(origEquipCursor, slot) end
  c.env.PickupInventoryItem = function(slot) runOrDelay(origPickupInv, slot) end
  c.env.EquipItemByName = function(item, slot) runOrDelay(origEquipByName, item, slot) end

  c.fire("ADDON_LOADED", "FantasyForce")
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  c.fire("BAG_UPDATE_DELAYED")
  run(1.5)
  return c
end

-- ============================================================ 1. Zero post-combat swap from mid-combat targeting --
do
  local c = mk()
  local RG = c.ns.regionGear
  RG.addRule({ itemID = 19812, creatures = { undead = true }, slotMode = "auto" })
  RG.addRule({ itemID = 93001, creatures = { dragonkin = true }, slotMode = "auto" })
  run(0.5)
  check(c.wears(T2) == 2004, "starts in base trinket 2004")

  -- Enter combat, switch targets across Undead -> Dragonkin -> Humanoid -> dead target -> nil
  c.equipCalls = 0
  FakeGame.enterCombat(c)
  c.target = { hostile = true, ctype = "Undead" }
  c.fire("PLAYER_TARGET_CHANGED")
  c.target = { hostile = true, ctype = "Dragonkin" }
  c.fire("PLAYER_TARGET_CHANGED")
  c.target = { hostile = true, ctype = "Undead", dead = true }
  c.fire("PLAYER_TARGET_CHANGED")
  check(RG.pending == false, "mid-combat target changes must NOT arm RG.pending")

  -- Combat ends -> ZERO gear swaps, ZERO equip calls (complete silence after fight!)
  FakeGame.leaveCombat(c)
  run(1.5)
  check(c.equipCalls == 0, "leaving combat after mid-fight target changes dispatches ZERO equip calls, got " .. tostring(c.equipCalls))
  check(c.wears(T2) == 2004, "trinket remains 2004 after fight ends")

  -- Out-of-combat pre-pull targeting STILL equips immediately BEFORE the pull
  c.target = { hostile = true, ctype = "Undead" }
  c.fire("PLAYER_TARGET_CHANGED")
  run(0.2)
  check(c.wears(T2) == 19812, "pre-pull out-of-combat Undead target equips Rune of the Dawn")
  check(RG.banner and shown(RG.banner), "pre-pull swap shows Undead Gear banner")
  run(5.0)

  -- Fight with Rune of the Dawn on, briefly target a Humanoid add mid-fight, finish fight -> NO post-combat revert!
  c.equipCalls = 0
  FakeGame.enterCombat(c)
  c.target = { hostile = true, ctype = "Humanoid" }
  c.fire("PLAYER_TARGET_CHANGED")
  c.target = nil
  c.fire("PLAYER_TARGET_CHANGED")
  FakeGame.leaveCombat(c)
  run(1.5)
  check(c.equipCalls == 0, "mid-fight add target switch causes ZERO post-combat revert/clink, got " .. tostring(c.equipCalls))
  check(c.wears(T2) == 19812, "Rune of the Dawn stays quietly equipped after fight ends")
end

-- ============================================================ 2. Real-WoW async EquipCursorItem --
do
  local c = mk({ asyncLag = 0.12 })
  local RG = c.ns.regionGear
  RG.addRule({ itemID = 91005, biomes = { volcanic = true }, slotMode = "auto" })
  run(0.5)
  c.equipCalls = 0

  -- Enter Burning Steppes (Volcanic) with 120ms server lag on EquipCursorItem
  c.zone = "Burning Steppes"
  c.fire("ZONE_CHANGED_NEW_AREA")

  -- IMMEDIATELY (before server reply at +0.12s):
  -- 1) Swap dispatched once, 2) d.swap[14] recorded with pre-pickup putSig, 3) Volcanic Gear banner IS SHOWN!
  check(c.equipCalls == 1, "async zone entry dispatches exactly 1 equip call, got " .. tostring(c.equipCalls))
  check(RG.db().swap[T2] ~= nil and RG.db().swap[T2].putId == 91005,
    "async equip records d.swap[14] immediately before server reply")
  check(RG.banner and shown(RG.banner),
    "async equip STILL shows Volcanic Gear banner immediately (never a silent swap!)")
  check(tostring(RG.banner.headline:GetText() or ""):find("Volcanic", 1, true),
    "banner headline shows Volcanic Gear")

  -- 40ms later (swap STILL in flight on server!), a duplicate ZONE_CHANGED arrives:
  -- MUST NOT wipe d.swap[14] and MUST NOT dispatch a second duplicate equip!
  run(0.04)
  c.fire("ZONE_CHANGED")
  check(c.equipCalls == 1, "in-flight second ZONE_CHANGED must NOT double-equip, got " .. tostring(c.equipCalls))
  check(RG.db().swap[T2] ~= nil and RG.db().swap[T2].putId == 91005,
    "in-flight grace preserves d.swap[14] until server confirms")

  -- Server completes the equip at +0.12s
  run(0.20)
  check(c.wears(T2) == 91005, "server settled Embercore Talisman in slot 14")
  check(RG.activeCount() == 1, "activeCount is 1 after server settles")

  -- Wait for banner to fade, then leave Volcanic zone -> async revert MUST show Base Gear Restored banner!
  run(5.0)
  check(not shown(RG.banner), "equip banner faded")
  c.equipCalls = 0
  c.zone = "Orgrimmar"
  c.fire("ZONE_CHANGED_NEW_AREA")
  check(c.equipCalls == 1, "async leave-zone dispatches exactly 1 revert equip call")
  check(RG.banner and shown(RG.banner), "async revert STILL shows Base Gear Restored banner")
  check(tostring(RG.banner.headline:GetText() or ""):find("Base Gear Restored", 1, true),
    "revert banner says Base Gear Restored")
  run(0.25)
  check(c.wears(T2) == 2004 and RG.activeCount() == 0, "server settled base trinket 2004 back in slot 14")
end

-- ============================================================ 3. Mid-combat zone change still defers + /ff region debug --
do
  local c = mk({ asyncLag = 0.08 })
  local RG = c.ns.regionGear
  RG.addRule({ itemID = 91005, biomes = { volcanic = true }, slotMode = "auto" })
  run(0.5)
  c.equipCalls = 0

  FakeGame.enterCombat(c)
  c.zone = "Burning Steppes"
  c.fire("ZONE_CHANGED_NEW_AREA")
  check(c.equipCalls == 0 and RG.pending == true, "mid-combat zone change defers cleanly")
  FakeGame.leaveCombat(c)
  run(0.25)
  check(c.equipCalls == 1 and c.wears(T2) == 91005, "post-combat deferred zone swap equips once cleanly")
  check(RG.banner and shown(RG.banner), "deferred zone swap shows banner so player knows why gear swapped")

  local dbg = RG.command("debug")
  check(type(dbg) == "string" and dbg:find("Region debug:", 1, true) and dbg:find("lastSwap=", 1, true),
    "/ff region debug reports diagnostic line: " .. tostring(dbg))

  check(#FakeGame.tainted(c) == 0, "ZERO taint")
  check(#c.blocked == 0, "ZERO blocked calls")
end

-- ============================================================ 4. Flight / taxi suppression & zone-text clearance --
do
  local c = mk({ zone = "Orgrimmar" })
  local RG = c.ns.regionGear
  -- Configure Volcanic rule (91005) and leave Undead item (19812) unconfigured in bags (would toast in Duskwood!)
  RG.addRule({ itemID = 91005, biomes = { volcanic = true }, slotMode = "auto" })
  run(0.5)
  c.equipCalls = 0

  -- Board a flight path (UnitOnTaxi = true) and fly over Duskwood -> Burning Steppes -> Tanaris
  c.onTaxi = true
  c.fire("PLAYER_CONTROL_LOST")
  c.zone = "Duskwood"
  c.fire("ZONE_CHANGED_NEW_AREA")
  run(0.2)
  check(not (RG.toast and shown(RG.toast)), "flying over Duskwood suppresses Undead 'Gear in Bags' toast")
  check(c.equipCalls == 0, "flying over Duskwood triggers zero gear swaps")

  c.zone = "Burning Steppes"
  c.fire("ZONE_CHANGED_NEW_AREA")
  run(0.2)
  check(c.equipCalls == 0 and c.wears(T2) == 2004, "flying over Burning Steppes does NOT equip Volcanic trinket")
  check(not (RG.banner and shown(RG.banner)), "flying over Burning Steppes shows zero swap banners")
  check(not (RG.toast and shown(RG.toast)), "still zero discovery toasts in flight")

  -- Land in Burning Steppes with realistic 0.15s UnitOnTaxi lag after PLAYER_CONTROL_GAINED
  c.fire("PLAYER_CONTROL_GAINED")
  after(0.15, function() c.onTaxi = false end)
  run(0.6)
  check(c.wears(T2) == 91005, "landing in Burning Steppes equips Volcanic trinket once off the taxi")
  check(RG.banner and shown(RG.banner), "landing swap shows Volcanic Gear banner")
  -- Banner sits above Blizzard's ZoneTextFrame so zone names never overlap and center view stays clear
  local ptPoint, _, ptRelPoint, ptX, ptY = RG.banner:GetPoint(1)
  check(ptPoint == "TOP" and ptRelPoint == "TOP" and ptX == 0 and ptY <= -120 and ptY >= -145,
    "banner sits cleanly above Blizzard ZoneTextFrame, got y=" .. tostring(ptY))

  -- Flying mount (IsFlying = true) also suppresses swaps while airborne
  run(5.0)
  c.equipCalls = 0
  c.flying = true
  c.zone = "Orgrimmar"
  c.fire("ZONE_CHANGED_NEW_AREA")
  run(0.2)
  check(c.equipCalls == 0 and c.wears(T2) == 91005, "flying mount suppresses mid-air zone revert")
  c.flying = false
  c.fire("ZONE_CHANGED")
  run(0.2)
  check(c.wears(T2) == 2004, "touching down reverts Volcanic trinket cleanly")

  check(#FakeGame.tainted(c) == 0, "ZERO taint in flight checks")
  check(#c.blocked == 0, "ZERO blocked calls in flight checks")
end

-- ============================================================ 5. Hyjal Forest zone + never restore another region rule item as base --
do
  local c = mk({ zone = "Orgrimmar" })
  local RG = c.ns.regionGear
  RG.addRule({ itemID = 19812, creatures = { undead = true }, slotMode = "auto" })
  RG.addRule({ itemID = 91006, biomes = { forest = true }, slotMode = "auto" })
  run(0.5)

  -- 5a. Entering "Hyjal" (WoW Forever real zone text) matches Forest + Mountain biomes and equips Forest trinket
  c.zone = "Hyjal"
  c.fire("ZONE_CHANGED_NEW_AREA")
  run(0.3)
  local loc = RG.currentLocation()
  check(loc.biomes.forest == true and loc.biomes.mountain == true, "Hyjal maps to forest and mountain biomes")
  check(c.wears(T2) == 91006, "entering Hyjal equips Forest trinket 91006, got " .. tostring(c.wears(T2)))

  -- 5b. Even if d.swap[T2].hadId was polluted with Rune of the Dawn (19812, an enabled Undead rule item),
  -- reverting out of Forest self-heals via the active combat set (Raid -> 2004) instead of restoring Rune of the Dawn!
  RG.db().swap[T2].hadId = 19812
  RG.db().swap[T2].hadSig = "19812:0"
  RG.db().swap[T2].hadName = "Rune of the Dawn"
  c.zone = "Orgrimmar"
  c.fire("ZONE_CHANGED_NEW_AREA")
  run(0.3)
  check(c.wears(T2) == 2004, "revert self-heals to combat set base trinket 2004 instead of Rune of the Dawn, got " .. tostring(c.wears(T2)))

  -- 5c. If Rune of the Dawn (19812) is worn in T2 without an active swap record when entering Hyjal (Forest),
  -- recording the new swap resolves hadId to combat set base trinket 2004 (not 19812), so leaving restores 2004!
  c.env.EquipItemByName(19812, T2)
  check(c.wears(T2) == 19812, "setup: stale Rune of the Dawn worn in T2")
  RG.db().swap = {}
  c.zone = "Hyjal"
  c.fire("ZONE_CHANGED_NEW_AREA")
  run(0.3)
  check(c.wears(T2) == 91006, "Hyjal equips Forest trinket 91006 over stale Rune of the Dawn")
  check(RG.db().swap[T2] and RG.db().swap[T2].hadId == 2004, "recorded hadId resolved to combat set base 2004, got " .. tostring(RG.db().swap[T2] and RG.db().swap[T2].hadId))
  c.zone = "Orgrimmar"
  c.fire("ZONE_CHANGED_NEW_AREA")
  run(0.3)
  check(c.wears(T2) == 2004, "leaving Hyjal restores base trinket 2004 cleanly")

  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0, "ZERO taint/blocked in Hyjal & base-resolve checks")
end
