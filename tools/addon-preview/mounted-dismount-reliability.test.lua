-- Mounted set dismount reliability regressions (CharSheet.lua + CharRegionGear.lua):
-- Covers every real-world race that can leave a player stuck in mounted gear entering battle:
-- 1. Rapid UNIT_AURA("player") burst during async UseEquipmentSet restore (must not burn tries or wipe mountedSwap)
-- 2. Rapid UNIT_AURA("player") burst during async slot-by-slot restore (r.prior == nil, e.g. Region Gear / manual swap)
-- 3. Quick mount -> dismount while mount UseEquipmentSet is still in flight on the server
-- 4. Dismount by casting a spell -> immediate restore on UNIT_SPELLCAST_STOP (before 0.5s poll / combat pull)
-- 5. Stunned / Sapped out of combat (HasFullControl == false) -> waits without burning tries, restores on PLAYER_CONTROL_GAINED
-- 6. Die in mounted gear -> resurrect with 1-frame UnitIsDeadOrGhost lag on PLAYER_UNGHOST
-- 7. Combat entered after failed restore resets tries so post-combat PLAYER_REGEN_ENABLED restores cleanly
-- 8. Zoning through instance portal (PLAYER_ENTERING_WORLD after initial login) restores immediately without 1s blind spot
-- 9. Flight-path landing race with active mountedSwap (UnitOnTaxi clears before IsMounted, then IsMounted clears silently)
-- 10. Non-riding slot enchant change (weapon oil) + stale itemSig on distinct itemID must not block restore
-- 11. UseEquipmentSet(prior.id) failing (returns false) falls back to slot-by-slot restore
-- 12. Locked inventory slot pauses restore without burning tries, completes on ITEM_UNLOCKED
-- 13. Smart Region Gear active before mount -> mount -> dismount restores battle + region gear cleanly
-- 14. /ff mountset debug reports live mounted-set state without touching saved settings

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1797200000
local timers = {}
local function after(sec, fn) timers[#timers + 1] = { at = now + sec, fn = fn } end
local function run(sec)
  local stop, guard = now + sec, 0
  while true do
    local pick
    for i, t in ipairs(timers) do
      if t.at <= stop and (not pick or t.at < timers[pick].at) then pick = i end
    end
    if not pick then break end
    local t = table.remove(timers, pick)
    if t.at > now then now = t.at end
    t.fn()
    guard = guard + 1
    if guard > 5000 then error("timer storm in mounted-dismount-reliability.test.lua", 2) end
  end
  now = stop
end
local function check(cond, msg) if not cond then error(msg, 2) end end

local CHEST, FEET, HANDS, TRINKET, TRINKET2, MAIN, OFF = 5, 8, 10, 13, 14, 16, 17
local ITEMS = {
  [2001] = { name = "Robe of the Archmage", quality = 4, slot = CHEST, equip = "INVTYPE_ROBE" },
  [2002] = { name = "Staff of Dominance", quality = 4, slot = MAIN, equip = "INVTYPE_2HWEAPON" },
  [2003] = { name = "Boots of the Archmage", quality = 4, slot = FEET, equip = "INVTYPE_FEET" },
  [2004] = { name = "Gloves of the Archmage", quality = 4, slot = HANDS, equip = "INVTYPE_HAND" },
  [2005] = { name = "Talisman of Power", quality = 4, slot = TRINKET, equip = "INVTYPE_TRINKET" },
  [2006] = { name = "Mageblade", quality = 4, slot = MAIN, equip = "INVTYPE_WEAPONMAINHAND" },
  [2007] = { name = "Tome of the Ice Lord", quality = 3, slot = OFF, equip = "INVTYPE_HOLDABLE" },
  [2008] = { name = "Devilsaur Eye", quality = 3, slot = TRINKET2, equip = "INVTYPE_TRINKET" },
  [2011] = { name = "Bloodvine Vest", quality = 3, slot = CHEST, equip = "INVTYPE_CHEST" },
  [5001] = { name = "Mithril Spurred Boots", quality = 2, slot = FEET, equip = "INVTYPE_FEET" },
  [5002] = { name = "Riding Gloves", quality = 2, slot = HANDS, equip = "INVTYPE_HAND" },
  [11122] = { name = "Carrot on a Stick", quality = 2, slot = TRINKET, equip = "INVTYPE_TRINKET" },
  [91005] = { name = "Embercore Talisman", quality = 4, slot = TRINKET2, equip = "INVTYPE_TRINKET",
    lines = { "Equip: While in Volcanic areas, increases Fire and Spell damage by 45." } },
}

local RAID = { [CHEST] = 2001, [FEET] = 2003, [HANDS] = 2004, [TRINKET] = 2005, [TRINKET2] = 2008, [MAIN] = 2002 }
local function baseSets()
  return {
    { id = 1, name = "Raid", icon = 132644,
      items = { [CHEST] = 2001, [FEET] = 2003, [HANDS] = 2004, [TRINKET] = 2005, [TRINKET2] = 2008, [MAIN] = 2002 } },
    { id = 3, name = "Riding", icon = 132261, items = { [FEET] = 5001, [HANDS] = 5002, [TRINKET] = 11122 } },
  }
end

local function mk(extra)
  extra = extra or {}
  timers = {}
  local equipped = {}
  for slot, id in pairs(extra.worn or RAID) do equipped[slot] = { id } end
  local worn, bag = {}, {}
  for _, id in pairs(extra.worn or RAID) do worn[id] = true end
  for id in pairs(ITEMS) do
    if not worn[id] then bag[#bag + 1] = { id = id, count = 1 } end
  end
  table.sort(bag, function(a, b) return a.id < b.id end)
  for _ = 1, 6 do bag[#bag + 1] = false end
  local c = FakeGame.newClient({
    name = "Azujin Rimetusk", class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } },
    known = { Fishing = true }, items = ITEMS, equipped = equipped, bags = { [0] = bag },
    sets = baseSets(), strictOutfitProtection = true, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = "Azujin Rimetusk", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  })
  c.mounted = false
  c.env.IsMounted = function() return c.mounted end
  c.zone = "Orgrimmar"
  c.env.GetRealZoneText = function() return c.zone end
  c.env.GetZoneText = function() return c.zone end
  c.env.GetSubZoneText = function() return "" end
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  run(3)
  c.setCalls = {}
  return c, c.ns.char
end

local function mount(c) c.mounted = true c.fire("PLAYER_MOUNT_DISPLAY_CHANGED") end
local function dismount(c) c.mounted = false c.fire("PLAYER_MOUNT_DISPLAY_CHANGED") end
local function wears(c, want, what)
  for slot = 1, 19 do
    local id = c.env.GetInventoryItemID("player", slot)
    if id ~= want[slot] then
      error(what .. ": slot " .. slot .. " wears " .. tostring(id) .. ", not " .. tostring(want[slot]), 2)
    end
  end
end
local function with(base, more)
  local out = {}
  for k, v in pairs(base) do out[k] = v end
  for k, v in pairs(more) do if v == 0 then out[k] = nil else out[k] = v end end
  return out
end
local function uses(c)
  local out = {}
  for _, s in ipairs(c.setCalls) do if s[1] == "use" then out[#out + 1] = s[2] end end
  return table.concat(out, ",")
end
local function clean(c, what)
  check(#(c.blocked or {}) == 0, what .. ": blocked " .. tostring((c.blocked or {})[1]))
  check(#c.errors == 0, what .. ": errors " .. tostring(c.errors[1]))
  check(#FakeGame.tainted(c) == 0, what .. ": taint " .. tostring(FakeGame.tainted(c)[1]))
  check(#(c.env.UISpecialFrames or {}) == 0, what .. ": UISpecialFrames")
  check(c.ns.char.hookError == nil, what .. ": page error " .. tostring(c.ns.char.hookError))
end

local ONRIDE = with(RAID, { [FEET] = 5001, [HANDS] = 5002, [TRINKET] = 11122 })

-- ============================================================ Client 1: Set-based & event-race scenarios ==
do
  local c, C = mk()
  local E = c.env.C_EquipmentSet
  local origUse = E.UseEquipmentSet
  C.setMountedSet(3)

  -- 1. Rapid UNIT_AURA("player") burst during async dismount swap must NOT burn tries or wipe mountedSwap
  do
    mount(c)
    wears(c, ONRIDE, "1: mounted")
    local asked = 0
    E.UseEquipmentSet = function(id)
      asked = asked + 1
      after(0.4, function() origUse(id) end)
      return true
    end
    local chatBefore = #c.chat
    dismount(c)
    for _ = 1, 6 do
      run(0.01)
      c.fire("UNIT_AURA", "player")
    end
    check(C.mountSwapped(), "1: mountedSwap must NOT be wiped by rapid UNIT_AURA burst")
    check(asked == 1, "1: UseEquipmentSet must only be sent once while in-flight, got " .. tostring(asked))
    run(0.5)
    wears(c, RAID, "1: RAID gear fully restored after async server reply")
    check(not C.mountSwapped(), "1: mountedSwap cleared once restored")
    check(#c.chat == chatBefore, "1: no spurious 'look in your bags' error message")
    E.UseEquipmentSet = origUse
    run(1)
  end

  -- 3. Quick mount -> dismount while mount UseEquipmentSet is still in flight on the server
  do
    E.UseEquipmentSet = function(id)
      after(0.2, function() origUse(id) end)
      return true
    end
    mount(c)
    run(0.05) -- dismount BEFORE server equips Riding set!
    dismount(c)
    check(C.mountSwapped(), "3: mountedSwap must stay alive while mount swap is still in flight")
    run(1.5)
    wears(c, RAID, "3: late-arriving mount swap is caught and battle gear restored")
    check(not C.mountSwapped(), "3: mountedSwap cleared once battle gear is back")
    E.UseEquipmentSet = origUse
    run(1)
  end

  -- 4. Dismount by casting a spell restores IMMEDIATELY on UNIT_SPELLCAST_STOP (before 0.5s poll / combat pull)
  do
    mount(c)
    c.casting = "Frostbolt"
    dismount(c)
    run(0.1)
    wears(c, ONRIDE, "4: stays in riding gear while cast is in progress")
    check(C.pendingDismountRestore == true, "4: pending dismount restore while casting")
    c.casting = nil
    c.fire("UNIT_SPELLCAST_STOP", "player")
    wears(c, RAID, "4: RAID gear restored immediately on UNIT_SPELLCAST_STOP without waiting 0.5s")
    check(not C.mountSwapped(), "4: mountedSwap cleared immediately")
    run(1)
  end

  -- 5. Stunned / Sapped out of combat (HasFullControl == false) must NOT burn tries; restores on PLAYER_CONTROL_GAINED
  do
    mount(c)
    local hasControl = false
    local origHFC = c.env.HasFullControl
    c.env.HasFullControl = function() return hasControl end
    local chatBefore = #c.chat
    dismount(c)
    for _ = 1, 5 do
      run(0.5)
      c.fire("UNIT_AURA", "player")
    end
    wears(c, ONRIDE, "5: no swap while stunned/sapped")
    check(C.mountSwapped(), "5: mountedSwap preserved while stunned/sapped")
    check(#c.chat == chatBefore, "5: no 'look in your bags' error while stunned")
    hasControl = true
    c.fire("PLAYER_CONTROL_GAINED")
    wears(c, RAID, "5: RAID gear restored immediately on PLAYER_CONTROL_GAINED")
    check(not C.mountSwapped(), "5: mountedSwap cleared after control regained")
    c.env.HasFullControl = origHFC
    run(1)
  end

  -- 6. Die in mounted gear -> resurrect with 1-frame UnitIsDeadOrGhost lag on PLAYER_UNGHOST
  do
    mount(c)
    local dead = true
    local origDead = c.env.UnitIsDeadOrGhost
    c.env.UnitIsDeadOrGhost = function(u) return u == "player" and dead end
    dismount(c)
    run(1)
    wears(c, ONRIDE, "6: dead changes nothing")
    c.fire("PLAYER_UNGHOST")
    run(0.2)
    dead = false
    run(2)
    wears(c, RAID, "6: RAID gear restored after PLAYER_UNGHOST lag clears")
    check(not C.mountSwapped(), "6: mountedSwap cleared after rez")
    c.env.UnitIsDeadOrGhost = origDead
    run(1)
  end

  -- 7. Entering combat after failed restore resets tries so post-combat restore gets full attempts
  do
    mount(c)
    local blockAll = true
    local origRestore = c.ns.fishingMode.restoreSlots
    E.UseEquipmentSet = function(id) if blockAll then return false end return origUse(id) end
    c.ns.fishingMode.restoreSlots = function(on) if not blockAll then return origRestore(on) end end
    dismount(c)
    run(2.5)
    FakeGame.enterCombat(c)
    run(2)
    blockAll = false
    FakeGame.leaveCombat(c)
    run(1)
    wears(c, RAID, "7: RAID gear restored cleanly after combat even if pre-combat tries failed")
    check(not C.mountSwapped(), "7: mountedSwap cleared")
    E.UseEquipmentSet = origUse
    c.ns.fishingMode.restoreSlots = origRestore
    run(1)
  end

  -- 8. Zoning through instance portal (PLAYER_ENTERING_WORLD after login) restores IMMEDIATELY without 1s blind spot
  do
    mount(c)
    wears(c, ONRIDE, "8: riding outside dungeon")
    c.mounted = false
    c.fire("PLAYER_ENTERING_WORLD", false, false)
    wears(c, RAID, "8: RAID gear restored immediately on dungeon PLAYER_ENTERING_WORLD without 1s delay")
    check(not C.mountSwapped(), "8: mountedSwap cleared immediately")
    run(2)
  end

  -- 9. Flight-path landing race with active mountedSwap (UnitOnTaxi clears before IsMounted, then IsMounted clears silently)
  do
    mount(c)
    local onTaxi = true
    local origTaxi = c.env.UnitOnTaxi
    c.env.UnitOnTaxi = function() return onTaxi end
    c.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
    run(2)
    onTaxi = false
    c.fire("PLAYER_CONTROL_GAINED")
    run(0.2)
    c.mounted = false
    run(2)
    wears(c, RAID, "9: RAID gear restored after silent taxi landing race")
    check(not C.mountSwapped(), "9: mountedSwap cleared after taxi landing")
    c.env.UnitOnTaxi = origTaxi
    run(1)
  end

  -- 10. Unrelated weapon enchant drift + stale itemSig on distinct itemID must NOT block restore
  do
    local origLink = c.env.GetInventoryItemLink
    local wepLink = "|cffa335ee|Hitem:2002:2628::::::::60:::::|h[Staff of Dominance]|h|r"
    local feetLink = "|cffa335ee|Hitem:2003:911::::::::60:::::|h[Boots of the Archmage]|h|r"
    local rideFeetLink = "|cff1eff00|Hitem:5001:464::::::::60:::::|h[Mithril Spurred Boots]|h|r"
    c.env.GetInventoryItemLink = function(_, slot)
      local id = c.env.GetInventoryItemID("player", slot)
      if slot == MAIN and id == 2002 then return wepLink end
      if slot == FEET and id == 2003 then return feetLink end
      if slot == FEET and id == 5001 then return rideFeetLink end
      return origLink("player", slot)
    end
    c.setCalls = {}
    mount(c)
    wepLink = "|cffa335ee|Hitem:2002:0::::::::60:::::|h[Staff of Dominance]|h|r"
    c.env.FantasyForceCharDB.mountedSwap.itemSig[FEET] = "5001:999"
    dismount(c)
    wears(c, RAID, "10: RAID gear restored despite unrelated weapon enchant change and stale itemSig")
    check(uses(c) == "3,1", "10: used whole Raid set (not falsely marked touched): " .. uses(c))
    c.env.GetInventoryItemLink = origLink
    run(1)
  end

  -- 11. If UseEquipmentSet(prior.id) fails (returns false), fallback to slot-by-slot still restores battle gear
  do
    mount(c)
    E.UseEquipmentSet = function(id)
      if id == 1 then return false end
      return origUse(id)
    end
    dismount(c)
    run(2)
    wears(c, RAID, "11: slot-by-slot fallback restores RAID gear when UseEquipmentSet(prior) returns false")
    check(not C.mountSwapped(), "11: mountedSwap cleared after fallback restore")
    E.UseEquipmentSet = origUse
    run(1)
  end

  -- 12. Locked inventory slot pauses restore without burning tries, completes on ITEM_UNLOCKED
  do
    mount(c)
    local locked = true
    local origLocked = c.env.IsInventoryItemLocked
    c.env.IsInventoryItemLocked = function(slot) return slot == FEET and locked end
    local chatBefore = #c.chat
    dismount(c)
    for _ = 1, 5 do
      run(0.3)
      c.fire("UNIT_AURA", "player")
    end
    wears(c, ONRIDE, "12: waits while inventory slot is locked")
    check(C.mountSwapped(), "12: mountedSwap NOT wiped while slot is locked")
    check(#c.chat == chatBefore, "12: no spurious error while locked")
    locked = false
    c.fire("ITEM_UNLOCKED", nil, FEET)
    wears(c, RAID, "12: RAID gear restored immediately on ITEM_UNLOCKED")
    check(not C.mountSwapped(), "12: mountedSwap cleared")
    c.env.IsInventoryItemLocked = origLocked
    run(1)
  end

  -- 13. Smart Region Gear active before mount -> mount -> dismount restores battle + region gear cleanly
  do
    local RG = c.ns.regionGear
    RG.addRule({ itemID = 91005, biomes = { volcanic = true }, slotMode = "auto" })
    c.zone = "Burning Steppes"
    c.fire("ZONE_CHANGED_NEW_AREA")
    run(0.5)
    check(c.env.GetInventoryItemID("player", TRINKET2) == 91005, "13: Region Gear swapped Volcanic trinket on")
    mount(c)
    wears(c, with(ONRIDE, { [TRINKET2] = 91005 }), "13: riding with Volcanic trinket kept in T2")
    dismount(c)
    run(1)
    wears(c, with(RAID, { [TRINKET2] = 91005 }), "13: dismount restores battle boots/gloves/T1 and keeps Volcanic T2")
    check(not C.mountSwapped(), "13: mountedSwap cleared cleanly with Region Gear active")
  end

  -- 14. /ff mountset debug reports live mounted-set state without clearing mountedSet
  do
    local n = #c.chat
    FakeGame.runSlash(c, "/ff mountset debug")
    local out = table.concat(c.chat, "\n", n + 1)
    check(out:find("Mounted debug:", 1, true) ~= nil and out:find("Riding", 1, true) ~= nil,
      "14: /ff mountset debug prints diagnostic state, got: " .. out)
    check(C.isMountedSet(3), "14: /ff mountset debug preserves mountedSet")
  end

  clean(c, "client 1 dismount reliability")
end

-- ============================================================ Client 2: Slot-by-slot async UNIT_AURA burst ==
do
  local own = { [CHEST] = 2011, [FEET] = 2003, [HANDS] = 2004, [TRINKET2] = 2005, [MAIN] = 2006, [OFF] = 2007 }
  local c, C = mk({ worn = own })
  C.setMountedSet(3)
  mount(c)
  -- Client 2: Slot-by-slot async UNIT_AURA burst (delayed EquipCursorItem / takeOff like real WoW server latency)
  local origPickup = c.env.C_Container.PickupContainerItem
  local origPickupInv = c.env.PickupInventoryItem
  local origEquip = c.env.EquipCursorItem
  local origTakeOff = C.takeOff
  local lastBag, lastBagSlot
  local equipCalls = 0
  c.env.C_Container.PickupContainerItem = function(b, s) lastBag, lastBagSlot = b, s end
  local function delayedSlotEquip(invSlot)
    if lastBag == nil then return origPickupInv(invSlot) end
    equipCalls = equipCalls + 1
    local pb, ps = lastBag, lastBagSlot
    lastBag, lastBagSlot = nil, nil
    after(0.3, function()
      origPickup(pb, ps)
      origPickupInv(invSlot)
      c.fire("PLAYER_EQUIPMENT_CHANGED", invSlot)
    end)
  end
  c.env.PickupInventoryItem = delayedSlotEquip
  c.env.EquipCursorItem = delayedSlotEquip
  C.takeOff = function(arg)
    after(0.3, function()
      origTakeOff(arg)
      c.fire("PLAYER_EQUIPMENT_CHANGED", arg.data.slot)
    end)
  end
  local chatBefore = #c.chat
  dismount(c)
  for _ = 1, 6 do
    run(0.01)
    c.fire("UNIT_AURA", "player")
  end
  check(C.mountSwapped(), "2: mountedSwap stays live during async slot-by-slot restore")
  check(equipCalls == 2, "2: slot equip sent once per slot (2 slots) while in flight, got " .. tostring(equipCalls))
  run(0.4)
  wears(c, own, "2: slot-by-slot gear restored cleanly after async reply")
  check(not C.mountSwapped(), "2: mountedSwap cleared immediately on PLAYER_EQUIPMENT_CHANGED")
  check(#c.chat == chatBefore, "2: no spurious error line")
  c.env.C_Container.PickupContainerItem = origPickup
  c.env.PickupInventoryItem = origPickupInv
  c.env.EquipCursorItem = origEquip
  C.takeOff = origTakeOff
  clean(c, "client 2 slot-by-slot async")
end

print("mounted-dismount-reliability: all checks passed")
