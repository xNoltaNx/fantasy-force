-- Gear Set Companion / Vanity Mini-Pet Support (CharSheet.lua) end-to-end TDD tests (run by kos.test.ts):
-- 1. Priority 1 Modern Pet Journal (C_PetJournal): enumeration (owned only, customName/speciesName, dedupe, alpha sort,
--    secret-value safety), active detection, summon, CRITICAL no-double-dismiss guard, speciesID/name fallback, dismiss.
-- 2. Priority 2 Classic / WotLK Companion API (GetNumCompanions("CRITTER")): enumeration preserving true index across
--    alpha sort, active detection, CallCompanion summon, no re-call when active, dismiss, secret safety.
-- 3. Priority 3 Classic Bag Companion Items ([15, 2]): bag scan, UseContainerItem out of combat, refused in combat.
-- 4. Combat & Safety Guards: InCombatLockdown, UnitAffectingCombat, UnitIsDeadOrGhost, UnitCastingInfo, UnitChannelInfo,
--    IsStealthed (including secret value), pending combat equip -> summons after combat ends.
-- 5. Persistence in FantasyForceDB.charPanel.setPets[player][setId]: per-character isolation, rename migration (card +
--    external), deleted-ID reuse protection, cleanup on set delete.
-- 6. Set Editor Card UI & Pet Picker: Pet row + popup open/filter/pick/1-click Current pet/Save/Cancel/Escape/0-pets
--    graceful handling, ZERO geometry overlap across card & picker, keyboard-focus safety.
-- 7. Sets List Row subtitle & tooltip ("Pet: <Name>"), Equip button state, auto-summon via C.equipSet & secure S.equip,
--    zero taint, zero blocked calls, zero UISpecialFrames, combat-safe closing.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1796000000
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
local function shown(f) return f and f:IsVisible() and true or false end
local function plain(s)
  return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h", ""):gsub("|h", ""))
end

local ITEMS = {
  [2001] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, slot = 5, icon = "Interface\\Icons\\INV_Chest_Cloth_38" },
  [2002] = { name = "Staff of Dominance", quality = 4, ilvl = 70, slot = 16, icon = "Interface\\Icons\\INV_Staff_13" },
  [2011] = { name = "Bloodvine Vest", quality = 3, ilvl = 65, slot = 5, icon = "Interface\\Icons\\INV_Chest_Cloth_17" },
  [2012] = { name = "Mind Quickening Staff", quality = 4, ilvl = 71, slot = 16, icon = "Interface\\Icons\\INV_Staff_08" },
  [8485] = { name = "Cat Carrier (Bombay)", quality = 1, classID = 15, subclassID = 2, icon = "Interface\\Icons\\INV_Box_PetCarrier_01" },
  [8491] = { name = "Cat Carrier (Black Tabby)", quality = 1, classID = 15, subclassID = 2, icon = "Interface\\Icons\\INV_Box_PetCarrier_01" },
  [11474] = { name = "Sprite Darter Egg", quality = 3, classID = 15, subclassID = 2, icon = "Interface\\Icons\\INV_Egg_02" },
  [2589] = { name = "Linen Cloth", quality = 1, classID = 7, subclassID = 5, icon = "Interface\\Icons\\INV_Fabric_Linen_01" },
}

local OUTFITS = {
  { id = 10, name = "Battle Regalia", icon = "Interface\\Icons\\INV_Chest_Cloth_38", index = 1 },
  { id = 20, name = "Fire Regalia", icon = "Interface\\Icons\\INV_Staff_08", index = 2 },
}

local function baseSets()
  return {
    { id = 1, name = "Raid", icon = "Interface\\Icons\\INV_Staff_13", items = { [5] = 2001, [16] = 2002 } },
    { id = 2, name = "Fire", icon = "Interface\\Icons\\INV_Staff_08", items = { [5] = 2011, [16] = 2012 } },
    { id = 3, name = "Town", icon = "Interface\\Icons\\INV_Chest_Cloth_38", items = { [5] = 2001 } },
  }
end

local function baseBags()
  return {
    [0] = {
      { id = 2011, count = 1 },
      { id = 2012, count = 1 },
      { id = 2589, count = 10 },
      false, false, false,
    },
  }
end

local function mk(extra)
  extra = extra or {}
  local name = extra.name or "Azujin Rimetusk"
  local blocked = {}
  local opts = {
    name = name,
    class = extra.class or "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = extra.db or {},
    charDB = extra.charDB or {},
    known = { ["Conjure Water"] = true, Fishing = true },
    items = ITEMS,
    equipped = extra.equipped or { [5] = { 2001 }, [16] = { 2002 } },
    bags = extra.bags or baseBags(),
    sets = extra.sets or baseSets(),
    outfits = extra.outfits ~= nil and extra.outfits or OUTFITS,
    outfit = extra.outfit ~= nil and extra.outfit or 10,
    talents = extra.talents or { trees = { "Arcane", "Fire", "Frost" }, active = 1, groups = { { 32, 16, 3 }, { 0, 51, 0 } } },
    strictOutfitProtection = true,
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    onBlocked = function(what) blocked[#blocked + 1] = what end,
    roster = function()
      return { { name = name, class = extra.class or "MAGE", level = 60, online = true, rank = "Officer", rankIndex = 1 } }
    end,
  }
  local c = FakeGame.newClient(opts)
  c.blocked = blocked
  c.dead = false
  c.stealthed = false
  c.env.UnitIsDeadOrGhost = function(u) return u == "player" and c.dead end
  c.env.IsStealthed = function() return c.stealthed end
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(5)
  return c
end

-- Stub Priority 1 Modern Pet Journal on a FakeGame client
local function attachJournal(c, pets, activeGUID)
  local state = { pets = pets or {}, active = activeGUID, calls = {}, dismissCalls = 0 }
  c.journal = state
  c.env.C_PetJournal = {
    GetNumPets = function()
      local owned = 0
      for _, p in ipairs(state.pets) do if p.owned then owned = owned + 1 end end
      return #state.pets, owned
    end,
    GetPetInfoByIndex = function(i)
      local p = state.pets[i]
      if not p then return nil end
      return p.guid, p.speciesID, p.owned, p.customName, p.level or 1, p.favorite or false,
        p.revoked or false, p.speciesName, p.icon, p.petType or 1
    end,
    GetPetInfoByPetID = function(guid)
      for _, p in ipairs(state.pets) do
        if p.guid == guid then
          return p.speciesID, p.customName, p.level or 1, 0, 100, 0, p.favorite or false, p.speciesName, p.icon, p.petType or 1
        end
      end
      return nil
    end,
    GetSummonedPetGUID = function()
      if state.secretActive then return state.secretActive end
      return state.active
    end,
    SummonPetByGUID = function(guid)
      state.calls[#state.calls + 1] = guid
      if state.active == guid then
        -- Real WoW toggles/dismisses if SummonPetByGUID is called on the already-summoned pet!
        state.active = nil
      else
        state.active = guid
      end
    end,
  }
  return state
end

-- Stub Priority 2 Classic / WotLK Companion API on a FakeGame client
local function attachCritters(c, list)
  local state = { list = list or {}, calls = {}, dismissCalls = 0 }
  c.critters = state
  c.env.C_PetJournal = nil
  c.env.GetNumCompanions = function(kind)
    if kind ~= "CRITTER" then return 0 end
    return #state.list
  end
  c.env.GetCompanionInfo = function(kind, i)
    if kind ~= "CRITTER" then return nil end
    local p = state.list[i]
    if not p then return nil end
    return p.creatureID, p.name, p.spellID, p.icon, p.active
  end
  c.env.CallCompanion = function(kind, i)
    if kind ~= "CRITTER" then return end
    state.calls[#state.calls + 1] = i
    for idx, p in ipairs(state.list) do
      p.active = (idx == i)
    end
  end
  c.env.DismissCompanion = function(kind)
    if kind ~= "CRITTER" then return end
    state.dismissCalls = state.dismissCalls + 1
    for _, p in ipairs(state.list) do p.active = false end
  end
  return state
end

local function assertClean(c, label)
  check(#FakeGame.tainted(c) == 0, label .. ": zero taint, got: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#(c.blocked or {}) == 0, label .. ": zero blocked, got: " .. table.concat(c.blocked or {}, "; "))
  check(#(c.errors or {}) == 0, label .. ": zero errors, got: " .. table.concat(c.errors or {}, "; "))
  check(#(c.env.UISpecialFrames or {}) == 0, label .. ": zero UISpecialFrames")
  check(c.ns.char.hookError == nil, label .. ": zero hookError, got: " .. tostring(c.ns.char.hookError))
end

local function rectsOverlap(c, a, b)
  local al, ab, aw, ah = FakeGame.rect(c, a)
  local bl, bb, bw, bh = FakeGame.rect(c, b)
  check(al and bl, "both frames must resolve rects")
  local sepX = (al + aw <= bl + 0.5) or (bl + bw <= al + 0.5)
  local sepY = (ab + ah <= bb + 0.5) or (bb + bh <= ab + 0.5)
  return not (sepX or sepY)
end

local function setRow(S, name)
  for _, r in ipairs(S.rows or {}) do
    if r:IsShown() and r.data and r.data.name == name then return r end
  end
  error("set row not found: " .. tostring(name), 2)
end

-- ============================================================================
-- 1. Priority 1: Modern Pet Journal (C_PetJournal)
-- ============================================================================
do
  local c = mk()
  local C, ff = c.ns.char, c.ns.ff
  local SECRET = setmetatable({}, {})
  c.env.issecretvalue = function(v) return v == SECRET end

  local J = attachJournal(c, {
    { guid = "Pet-003", speciesID = 30, owned = true, speciesName = "Worg Pup", icon = 132195 },
    { guid = "Pet-001", speciesID = 10, owned = true, customName = "Biscuit", speciesName = "Bombay Cat", icon = 132599 },
    { guid = "Pet-002", speciesID = 20, owned = false, speciesName = "Unowned Dragon", icon = 132540 },
    { guid = "Pet-004", speciesID = 30, owned = true, speciesName = "Worg Pup", icon = 132195 }, -- duplicate species + same name
    { guid = "Pet-005", speciesID = 40, owned = true, speciesName = "Mini Diablo", icon = 136154 },
    { guid = "Pet-006", speciesID = 50, owned = true, revoked = true, speciesName = "Revoked Pet", icon = 132599 },
    { guid = SECRET, speciesID = 60, owned = true, speciesName = "Secret GUID Pet", icon = 132599 },
    { guid = "Pet-007", speciesID = 70, owned = true, speciesName = SECRET, icon = 132599 },
    { guid = "Pet-008", speciesID = 80, owned = true, speciesName = "Ancona Chicken", icon = 132598 },
  }, nil)

  -- Exported APIs
  check(type(C.companions) == "function" and type(ff.companions) == "function", "companions exported")
  check(type(C.activeCompanion) == "function" and type(ff.activeCompanion) == "function", "activeCompanion exported")
  check(type(C.setCompanion) == "function" and type(ff.setCompanion) == "function", "setCompanion exported")
  check(type(C.setCompanionTag) == "function" and type(ff.setCompanionTag) == "function", "setCompanionTag exported")
  check(type(C.summonCompanion) == "function" and type(ff.summonCompanion) == "function", "summonCompanion exported")

  -- Enumeration: owned only, non-revoked, non-secret, customName preferred, deduped, sorted alphabetically
  local list = C.companions()
  check(#list == 4, "4 valid owned deduplicated journal pets, got " .. #list)
  check(list[1].name == "Ancona Chicken" and list[1].guid == "Pet-008", "1st sorted: Ancona Chicken")
  check(list[2].name == "Biscuit" and list[2].guid == "Pet-001" and list[2].speciesID == 10, "2nd sorted: customName Biscuit")
  check(list[3].name == "Mini Diablo" and list[3].guid == "Pet-005", "3rd sorted: Mini Diablo")
  check(list[4].name == "Worg Pup" and list[4].guid == "Pet-003", "4th sorted: Worg Pup (deduped)")
  for _, p in ipairs(list) do
    check(p.kind == "journal" and p.icon ~= nil, p.name .. " has kind=journal and icon")
  end

  -- Active companion detection
  check(C.activeCompanion() == nil, "no companion summoned initially")
  J.active = "Pet-005"
  local act = C.activeCompanion()
  check(act and act.guid == "Pet-005" and act.name == "Mini Diablo", "activeCompanion detects Mini Diablo")

  -- Summon another pet
  local ok = C.summonCompanion(list[2]) -- Biscuit (Pet-001)
  check(ok == true and J.active == "Pet-001" and #J.calls == 1, "summons Biscuit cleanly")

  -- CRITICAL: Calling summonCompanion when Biscuit is ALREADY out must NOT call SummonPetByGUID (would dismiss it!)
  local okAgain = C.summonCompanion(list[2])
  check(okAgain == false and J.active == "Pet-001" and #J.calls == 1, "already out: zero double-dismiss!")

  -- nil means "don't change pet"
  check(C.summonCompanion(nil) == false and J.active == "Pet-001" and #J.calls == 1, "nil leaves pet untouched")

  -- Secret active GUID: must NOT risk calling SummonPetByGUID
  J.secretActive = SECRET
  check(C.activeCompanion() == nil, "secret summoned GUID returns nil safely")
  check(C.summonCompanion(list[3]) == false and #J.calls == 1, "secret summoned GUID skips summon safely")
  J.secretActive = nil

  -- Species fallback when saved GUID changed (re-caged / renamed)
  local staleBySpecies = { kind = "journal", guid = "Pet-OLD-999", speciesID = 40, name = "Old Diablo Name" }
  check(C.summonCompanion(staleBySpecies) == true and J.active == "Pet-005" and #J.calls == 2,
    "stale GUID falls back to speciesID=40 (Mini Diablo)")
  -- And calling again with stale GUID while resolved target Pet-005 is active must NOT double-dismiss!
  check(C.summonCompanion(staleBySpecies) == false and J.active == "Pet-005" and #J.calls == 2,
    "stale GUID fallback also prevents double-dismiss")

  -- Name fallback when both GUID and speciesID are missing/mismatched
  local staleByName = { kind = "journal", guid = "Pet-GONE", speciesID = 9999, name = "worg pup" }
  check(C.summonCompanion(staleByName) == true and J.active == "Pet-003" and #J.calls == 3,
    "stale GUID/species falls back to case-insensitive name match (Worg Pup)")

  -- Dismiss pet option
  check(C.summonCompanion({ kind = "dismiss", name = "Dismiss pet" }) == true and J.active == nil and #J.calls == 4,
    "dismiss toggles off active journal pet")
  check(C.summonCompanion("dismiss") == false and J.active == nil and #J.calls == 4,
    "dismiss when no pet is out does nothing")

  assertClean(c, "section 1 C_PetJournal")
end

-- ============================================================================
-- 2. Priority 2: Classic / WotLK Companion API (GetNumCompanions("CRITTER"))
-- ============================================================================
do
  local c = mk()
  local C = c.ns.char
  local SECRET = setmetatable({}, {})
  c.env.issecretvalue = function(v) return v == SECRET end

  local CR = attachCritters(c, {
    { creatureID = 7385, name = "Cockatiel", spellID = 10680, icon = 132191, active = false },
    { creatureID = 7382, name = "Bombay", spellID = 10673, icon = 132599, active = true },
    { creatureID = 7391, name = "Senegal", spellID = 10684, icon = 132192, active = false },
    { creatureID = 9999, name = SECRET, spellID = 99999, icon = 132599, active = false },
  })

  local list = C.companions()
  check(#list == 3, "3 valid critters enumerated, got " .. #list)
  check(list[1].name == "Bombay" and list[1].index == 2 and list[1].kind == "critter",
    "Bombay sorted 1st while preserving true API index 2: got idx=" .. tostring(list[1].index))
  check(list[2].name == "Cockatiel" and list[2].index == 1, "Cockatiel sorted 2nd with true index 1")
  check(list[3].name == "Senegal" and list[3].index == 3, "Senegal sorted 3rd with true index 3")

  local act = C.activeCompanion()
  check(act and act.name == "Bombay" and act.index == 2, "activeCompanion detects active critter Bombay")

  -- Already active: must NOT call CallCompanion!
  check(C.summonCompanion(list[1]) == false and #CR.calls == 0, "active critter: zero CallCompanion call")

  -- Summon inactive critter (Cockatiel, true index 1)
  check(C.summonCompanion(list[2]) == true and #CR.calls == 1 and CR.calls[1] == 1,
    "summons Cockatiel via CallCompanion('CRITTER', 1)")
  check(C.activeCompanion().name == "Cockatiel", "Cockatiel is now active")

  -- Calling again does nothing
  check(C.summonCompanion(list[2]) == false and #CR.calls == 1, "Cockatiel already active: no duplicate call")

  -- Dismiss critter
  check(C.summonCompanion({ kind = "dismiss" }) == true and CR.dismissCalls == 1 and C.activeCompanion() == nil,
    "dismiss calls DismissCompanion('CRITTER')")
  check(C.summonCompanion({ kind = "dismiss" }) == false and CR.dismissCalls == 1,
    "dismiss when none active does nothing")

  assertClean(c, "section 2 Classic CRITTER")
end

-- ============================================================================
-- 3. Priority 3: Classic Bag Companion Items ([15, 2])
-- ============================================================================
do
  local c = mk({
    bags = {
      [0] = {
        { id = 11474, count = 1 }, -- Sprite Darter Egg [15, 2]
        { id = 2589, count = 20 }, -- Linen Cloth [7, 5] (NOT a companion)
        { id = 8485, count = 1 },  -- Cat Carrier (Bombay) [15, 2]
        { id = 8491, count = 1 },  -- Cat Carrier (Black Tabby) [15, 2]
        { id = 8485, count = 1 },  -- duplicate Bombay
      },
    },
  })
  local C = c.ns.char
  c.env.C_PetJournal = nil
  c.env.GetNumCompanions = nil
  local usedBags = {}
  c.env.C_Container.UseContainerItem = function(bag, slot)
    usedBags[#usedBags + 1] = { bag = bag, slot = slot }
  end

  local list = C.companions()
  check(#list == 3, "3 deduplicated bag companion items found, got " .. #list)
  check(list[1].name == "Cat Carrier (Black Tabby)" and list[1].kind == "item" and list[1].itemID == 8491, "1st bag item")
  check(list[2].name == "Cat Carrier (Bombay)" and list[2].itemID == 8485, "2nd bag item")
  check(list[3].name == "Sprite Darter Egg" and list[3].itemID == 11474, "3rd bag item")

  -- Out of combat: uses container item
  check(C.summonCompanion(list[3]) == true and #usedBags == 1 and usedBags[1].bag == 0 and usedBags[1].slot == 1,
    "summons bag companion item out of combat")

  -- In combat: MUST NOT call UseContainerItem!
  c.combat = true
  check(C.summonCompanion(list[1]) == false and #usedBags == 1, "bag companion item refused in combat")
  c.combat = false

  assertClean(c, "section 3 Bag Companion Items")
end

-- ============================================================================
-- 4. Combat, Dead, Casting, Channeling & Stealth Safety Guards
-- ============================================================================
do
  local c = mk({ class = "ROGUE" })
  local C = c.ns.char
  local J = attachJournal(c, {
    { guid = "Pet-A", speciesID = 11, owned = true, speciesName = "Black Tabby", icon = 132599 },
    { guid = "Pet-B", speciesID = 12, owned = true, speciesName = "Sprite Darter", icon = 132540 },
  }, nil)
  local petA = C.companions()[1]
  local petB = C.companions()[2]
  C.setCompanionTag(2, petB)

  -- InCombatLockdown
  c.combat = true
  check(not C.canSummonCompanion() and C.summonCompanion(petA) == false and #J.calls == 0, "blocked in combat")
  c.combat = false

  -- Dead / Ghost
  c.dead = true
  check(not C.canSummonCompanion() and C.summonCompanion(petA) == false and #J.calls == 0, "blocked while dead/ghost")
  c.dead = false

  -- Casting
  c.casting = "Hearthstone"
  check(not C.canSummonCompanion() and C.summonCompanion(petA) == false and #J.calls == 0, "blocked while casting")
  c.casting = nil

  -- Channeling
  c.env.UnitChannelInfo = function(u) return u == "player" and "Evocation" or nil end
  check(not C.canSummonCompanion() and C.summonCompanion(petA) == false and #J.calls == 0, "blocked while channeling")
  c.env.UnitChannelInfo = function() return nil end

  -- Stealth: equipping gear set swaps gear WITHOUT summoning pet (never breaks Rogue/Druid stealth!)
  c.stealthed = true
  check(not C.canSummonCompanion(), "canSummonCompanion false while stealthed")
  C.equipSet(2)
  check(c.env.GetInventoryItemID("player", 5) == 2011, "gear swapped cleanly while stealthed")
  check(#J.calls == 0 and J.active == nil, "CRITICAL: companion NOT summoned while stealthed")
  c.stealthed = false

  -- Secret IsStealthed: treated conservatively as stealthed
  local SECRET = setmetatable({}, {})
  c.env.issecretvalue = function(v) return v == SECRET end
  local realStealth = c.env.IsStealthed
  c.env.IsStealthed = function() return SECRET end
  check(not C.canSummonCompanion() and C.summonCompanion(petA) == false and #J.calls == 0,
    "secret IsStealthed blocks summon safely")
  c.env.IsStealthed = realStealth
  c.env.issecretvalue = nil

  -- Pending equip in combat -> summons linked pet once combat ends!
  C.setCompanionTag(1, petA)
  FakeGame.enterCombat(c)
  C.equipSet(1)
  check(C.pendingSet == 1 and #J.calls == 0, "in combat: set queued, no pet summon")
  FakeGame.leaveCombat(c)
  run(2)
  check(C.pendingSet == nil and J.active == "Pet-A" and #J.calls == 1,
    "after combat ends: queued set equips and summons linked pet")

  assertClean(c, "section 4 Safety Guards")
end

-- ============================================================================
-- 5. Persistence in FantasyForceDB.charPanel + Rename / Delete / ID-Reuse
-- ============================================================================
do
  local sharedDB = {}
  local c1 = mk({ name = "Azujin Rimetusk", db = sharedDB })
  local C1 = c1.ns.char
  attachJournal(c1, {
    { guid = "Pet-10", speciesID = 100, owned = true, speciesName = "Mini Tyrael", icon = 135913 },
  }, nil)
  local pet = C1.companions()[1]

  C1.setCompanionTag(2, pet)
  check(sharedDB.charPanel and sharedDB.charPanel.setPets and sharedDB.charPanel.setPets["Azujin Rimetusk"]
    and sharedDB.charPanel.setPets["Azujin Rimetusk"][2], "stored in FantasyForceDB.charPanel.setPets[player][id]")
  local rec = sharedDB.charPanel.setPets["Azujin Rimetusk"][2]
  check(rec.kind == "journal" and rec.guid == "Pet-10" and rec.speciesID == 100 and rec.name == "Mini Tyrael"
    and rec.icon == 135913 and rec.setName == "Fire", "minimal stable persisted fields")
  check(C1.setCompanion(2).name == "Mini Tyrael" and C1.setCompanion({ id = 2 }).guid == "Pet-10",
    "setCompanion accepts numeric id and set table")

  -- Per-character isolation on same FantasyForceDB
  local c2 = mk({ name = "Grukka Bonesaw", db = sharedDB })
  check(c2.ns.char.setCompanion(2) == nil, "character B does not inherit character A's set pet")

  -- External rename migration (same set ID across two EQUIPMENT_SETS_CHANGED snapshots)
  c1.fire("EQUIPMENT_SETS_CHANGED")
  c1.opts.sets[2].name = "Scorch"
  c1.fire("EQUIPMENT_SETS_CHANGED")
  check(C1.setCompanion(2) and C1.setCompanion(2).name == "Mini Tyrael" and rec.setName == "Scorch",
    "external set rename migrates setName cleanly")

  -- Deleted-ID reuse protection: set 2 removed in snapshot, later a brand new set gets ID 2
  table.remove(c1.opts.sets, 2)
  c1.fire("EQUIPMENT_SETS_CHANGED")
  table.insert(c1.opts.sets, 2, { id = 2, name = "BrandNew", icon = 134400, items = { [5] = 2001 } })
  c1.fire("EQUIPMENT_SETS_CHANGED")
  check(C1.setCompanion(2) == nil, "reused set ID with different name does not inherit old set's pet")

  assertClean(c1, "section 5 Persistence")
end

-- ============================================================================
-- 6. Set Editor Card UI, Pet Picker, Geometry Zero-Overlap, Save/Cancel/Delete
-- ============================================================================
do
  local c = mk()
  local C = c.ns.char
  local J = attachJournal(c, {
    { guid = "Pet-1", speciesID = 1, owned = true, speciesName = "Clockwork Rocket Bot", icon = 133873 },
    { guid = "Pet-2", speciesID = 2, owned = true, speciesName = "Green Wing Macaw", icon = 132191 },
    { guid = "Pet-3", speciesID = 3, owned = true, speciesName = "Mini Diablo", icon = 136154 },
    { guid = "Pet-4", speciesID = 4, owned = true, speciesName = "Onyxian Whelpling", icon = 132540 },
    { guid = "Pet-5", speciesID = 5, owned = true, speciesName = "Phoenix Hatchling", icon = 135826 },
    { guid = "Pet-6", speciesID = 6, owned = true, speciesName = "Sprite Darter", icon = 132541 },
    { guid = "Pet-7", speciesID = 7, owned = true, speciesName = "Worg Pup", icon = 132195 },
  }, "Pet-3") -- Mini Diablo currently summoned!

  C.open()
  C.setColumn("sets")
  local S = C.setsSheet
  local card = S.card
  local picker = S.petPicker

  -- Open Fire set editor card
  local fireRow = setRow(S, "Fire")
  FakeGame.click(c, fireRow)
  FakeGame.click(c, fireRow.cog)
  check(shown(card), "set card opens")
  check(shown(card.petLabel) and plain(card.petLabel:GetText()) == "Pet", "Pet label shown on set card")
  check(shown(card.petBtn) and plain(card.petBtn.text:GetText()) == "None", "Pet selector defaults to None")
  check(not shown(picker), "petPicker hidden until clicked")

  -- Geometry zero-overlap audit on Set Editor Card!
  check(not rectsOverlap(c, card.petLabel, card.petBtn), "petLabel and petBtn do not overlap")
  check(not rectsOverlap(c, card.petBtn, card.profLabel), "petBtn and profLabel do not overlap")
  for i, r in ipairs(card.lookRows or {}) do
    if r:IsShown() then
      check(not rectsOverlap(c, r, card.petLabel), "lookRow " .. i .. " does not overlap petLabel")
      check(not rectsOverlap(c, r, card.petBtn), "lookRow " .. i .. " does not overlap petBtn")
    end
  end
  for i, b in ipairs(card.profButtons or {}) do
    if b:IsShown() then
      check(not rectsOverlap(c, b, card.petBtn), "profButton " .. i .. " does not overlap petBtn")
    end
  end
  check(not rectsOverlap(c, card.petBtn, card.save), "petBtn clear of Save button")
  check(not rectsOverlap(c, card.petBtn, card.cancel), "petBtn clear of Cancel button")
  local _, lb = FakeGame.rect(c, card.lookLabel)
  local _, ptb, _, pth = FakeGame.rect(c, card.petLabel)
  local _, prb, _, prh = FakeGame.rect(c, card.profLabel)
  check(ptb + pth <= lb + 1, "Pet sits below Look")
  check(prb + prh <= ptb + 1, "Profession sits below Pet")

  local REACH = { ["Interface\\DialogFrame\\UI-DialogBox-Gold-Border"] = 6.5 / 16, ["Interface\\Tooltips\\UI-Tooltip-Border"] = 5 / 16 }
  local badCard = {}
  for _, tg in ipairs(FakeGame.tangents(c, card, REACH, C.CLEAR)) do badCard[#badCard + 1] = plain(tg.text) .. " " .. tg.side end
  check(#badCard == 0, "set card text clear of borders: " .. table.concat(badCard, "; "))

  -- Click Pet row -> opens picker!
  FakeGame.click(c, card.petBtn)
  check(shown(picker), "clicking card.petBtn opens petPicker")
  check(not shown(S.equip), "secure Equip overlay stays hidden while petPicker is open")
  check(c.focus == nil, "opening petPicker does not hijack keyboard focus unexpectedly")

  -- Picker items: None, Dismiss, Current pet: Mini Diablo, plus 7 owned pets = 10 rows
  local shownRows = {}
  for _, r in ipairs(picker.rows) do if r:IsShown() then shownRows[#shownRows + 1] = r end end
  check(#shownRows == 10, "picker shows None + Dismiss + Current pet + 7 owned = 10 rows, got " .. #shownRows)
  check(plain(shownRows[1].name:GetText()) == "None (don't change pet)", "row 1 is None")
  check(plain(shownRows[2].name:GetText()) == "Dismiss pet", "row 2 is Dismiss pet")
  check(plain(shownRows[3].name:GetText()) == "Current pet: Mini Diablo", "row 3 is 1-click Current pet shortcut")
  check(shown(shownRows[3].badge) and plain(shownRows[3].badge:GetText()) == "Out", "Current pet row marked Out")
  check(plain(shownRows[4].name:GetText()) == "Clockwork Rocket Bot", "row 4 is 1st alphabetical owned pet")

  -- Geometry zero-overlap audit inside petPicker!
  check(not rectsOverlap(c, picker.title, picker.close), "picker title clear of close X button")
  check(not rectsOverlap(c, picker.title, picker.search), "picker title clear of search box")
  check(not rectsOverlap(c, picker.search, picker.clip), "picker search box clear of scroll clip")
  for i = 2, #shownRows do
    check(not rectsOverlap(c, shownRows[i - 1], shownRows[i]), "picker rows " .. (i - 1) .. " and " .. i .. " do not overlap")
  end
  local badPicker = {}
  for _, tg in ipairs(FakeGame.tangents(c, picker, REACH, C.CLEAR)) do badPicker[#badPicker + 1] = plain(tg.text) .. " " .. tg.side end
  check(#badPicker == 0, "petPicker text clear of borders: " .. table.concat(badPicker, "; "))

  -- Filter search narrows list cleanly
  picker.search:SetText("phoenix")
  local filt = {}
  for _, r in ipairs(picker.rows) do if r:IsShown() then filt[#filt + 1] = plain(r.name:GetText()) end end
  check(#filt == 1 and filt[1] == "Phoenix Hatchling", "filter 'phoenix' matches Phoenix Hatchling, got: " .. table.concat(filt, ", "))
  picker.search:SetText("zzzznotapet")
  check(shown(picker.empty) and plain(picker.empty:GetText()) == "No matching pets", "unmatched filter shows 'No matching pets'")
  picker.search:SetText("")

  -- Escape closes petPicker first, leaving card open!
  FakeGame.pressEscape(c)
  check(not shown(picker) and shown(card), "1st Escape closes petPicker, card stays open")

  -- Open again, pick Phoenix Hatchling, then click Cancel -> MUST discard unsaved edit!
  FakeGame.click(c, card.petBtn)
  local phoenixRow
  for _, r in ipairs(picker.rows) do
    if r:IsShown() and plain(r.name:GetText()) == "Phoenix Hatchling" then phoenixRow = r break end
  end
  check(phoenixRow ~= nil, "Phoenix Hatchling row found")
  FakeGame.click(c, phoenixRow)
  check(not shown(picker), "picking a pet closes picker")
  check(plain(card.petBtn.text:GetText()) == "Phoenix Hatchling", "card.petBtn updates immediately to Phoenix Hatchling")
  FakeGame.click(c, card.cancel)
  check(not shown(card) and C.setCompanion(2) == nil, "Cancel discards unsaved pet edit")

  -- Re-open, use 1-click "Current pet: Mini Diablo", Save -> persisted!
  FakeGame.click(c, setRow(S, "Fire").cog)
  check(plain(card.petBtn.text:GetText()) == "None", "reopened after Cancel shows None")
  FakeGame.click(c, card.petBtn)
  FakeGame.click(c, picker.rows[3]) -- Current pet: Mini Diablo
  check(plain(card.petBtn.text:GetText()) == "Mini Diablo", "1-click Current pet picks Mini Diablo")
  FakeGame.click(c, card.save)
  check(not shown(card), "Save closes card")
  check(C.setCompanion(2) and C.setCompanion(2).guid == "Pet-3" and C.setCompanion(2).name == "Mini Diablo",
    "Save persisted Mini Diablo on Fire set")

  -- Set row subtitle & tooltip display "Pet: Mini Diablo"
  local fireRow2 = setRow(S, "Fire")
  check(plain(fireRow2.state:GetText()):find("Pet: Mini Diablo", 1, true),
    "set row subtitle includes 'Pet: Mini Diablo', got: " .. plain(fireRow2.state:GetText()))
  fireRow2._scripts.OnEnter(fireRow2)
  local tip = plain(table.concat(c.tooltip._lines or {}, "\n"))
  check(tip:find("Pet: Mini Diablo", 1, true), "set row tooltip includes 'Pet: Mini Diablo', got: " .. tip)
  fireRow2._scripts.OnLeave(fireRow2)

  -- Rename Fire -> Blaze via Set card -> pet stays linked & migrated!
  FakeGame.click(c, fireRow2)
  FakeGame.click(c, fireRow2.cog)
  check(plain(card.petBtn.text:GetText()) == "Mini Diablo", "reopened card loads saved pet Mini Diablo")
  card.name:SetText("Blaze")
  FakeGame.click(c, card.save)
  check(C.setCompanion(2) and C.setCompanion(2).name == "Mini Diablo", "renamed set keeps linked pet")
  check(c.db().charPanel.setPets["Azujin Rimetusk"][2].setName == "Blaze", "persisted setName updated to Blaze")

  -- Assign Phoenix Hatchling to Raid (id 1) and Dismiss pet to Town (id 3), then test Equip auto-summon!
  local raidRow = setRow(S, "Raid")
  FakeGame.click(c, raidRow)
  FakeGame.click(c, raidRow.cog)
  FakeGame.click(c, card.petBtn)
  for _, r in ipairs(picker.rows) do
    if r:IsShown() and plain(r.name:GetText()) == "Phoenix Hatchling" then FakeGame.click(c, r) break end
  end
  FakeGame.click(c, card.save)
  check(C.setCompanion(1) and C.setCompanion(1).guid == "Pet-5", "Raid linked to Phoenix Hatchling")

  -- Raid is already worn, but Mini Diablo (Pet-3) is out instead of Phoenix Hatchling (Pet-5) -> Equip button is enabled!
  FakeGame.click(c, setRow(S, "Raid"))
  check(S.equip:IsEnabled(), "worn set with wrong active pet enables Equip button")
  FakeGame.click(c, S.equip)
  run(1)
  check(J.active == "Pet-5", "clicking secure S.equip summons Phoenix Hatchling (Pet-5)")
  c.fire("COMPANION_UPDATE")
  run(0.5)
  check(not S.equip:IsEnabled(), "once linked pet is out, Equip disables cleanly")

  -- Double-click Blaze (set 2) -> C.equipSet equips Blaze AND summons Mini Diablo (Pet-3)!
  local callsBefore = #J.calls
  FakeGame.click(c, setRow(S, "Blaze"))
  C.equipSet(2)
  check(J.active == "Pet-3" and #J.calls == callsBefore + 1, "C.equipSet summons Blaze's Mini Diablo")
  -- Calling C.equipSet(2) again must NOT double-dismiss Mini Diablo!
  C.equipSet(2)
  check(J.active == "Pet-3" and #J.calls == callsBefore + 1, "re-equipping Blaze does NOT dismiss Mini Diablo")

  -- Link Dismiss pet to Town (set 3) and equip Town -> dismisses Mini Diablo!
  C.setCompanionTag(3, "dismiss")
  C.equipSet(3)
  check(J.active == nil, "equipping set linked to Dismiss pet dismisses active pet")

  -- New set created with a pet -> persisted!
  FakeGame.click(c, S.newRow)
  card.name:SetText("PetWalk")
  FakeGame.click(c, card.petBtn)
  for _, r in ipairs(picker.rows) do
    if r:IsShown() and plain(r.name:GetText()) == "Worg Pup" then FakeGame.click(c, r) break end
  end
  FakeGame.click(c, card.save)
  local pwRow = setRow(S, "PetWalk")
  check(pwRow and C.setCompanion(pwRow.data.id) and C.setCompanion(pwRow.data.id).name == "Worg Pup",
    "new set created with Worg Pup persists pet cleanly")

  -- Delete Blaze (set 2) -> cleans up persisted pet entry!
  local blazeRow = setRow(S, "Blaze")
  FakeGame.click(c, blazeRow)
  FakeGame.click(c, blazeRow.cog)
  FakeGame.click(c, card.delete)
  FakeGame.click(c, S.confirm.yes)
  check(C.setCompanion(2) == nil and c.db().charPanel.setPets["Azujin Rimetusk"][2] == nil,
    "deleting set cleans up FantasyForceDB.charPanel.setPets[player][id]")

  -- Combat-safe closing while petPicker is open!
  FakeGame.click(c, setRow(S, "Raid"))
  FakeGame.click(c, setRow(S, "Raid").cog)
  FakeGame.click(c, card.petBtn)
  check(shown(picker), "petPicker open before combat")
  FakeGame.enterCombat(c)
  C.close()
  check(not shown(C.frame) and not shown(picker) and not shown(card),
    "closing Character Panel in combat hides panel, card, and petPicker with zero blocked actions")
  FakeGame.leaveCombat(c)

  assertClean(c, "section 6 UI & Equip")
end

-- ============================================================================
-- 7. Zero Companion Pets Owned: Graceful Empty State
-- ============================================================================
do
  local c = mk()
  local C = c.ns.char
  attachJournal(c, {}, nil) -- 0 pets owned!
  check(#C.companions() == 0, "0 owned companions")
  check(C.activeCompanion() == nil, "no active companion")

  C.open()
  C.setColumn("sets")
  local S = C.setsSheet
  FakeGame.click(c, setRow(S, "Raid"))
  FakeGame.click(c, setRow(S, "Raid").cog)
  FakeGame.click(c, S.card.petBtn)
  local p = S.petPicker
  check(shown(p), "petPicker opens cleanly with 0 pets")
  check(shown(p.empty) and plain(p.empty:GetText()) == "No companion pets owned",
    "shows muted 'No companion pets owned', got: " .. tostring(p.empty and plain(p.empty:GetText())))
  local shownRows = 0
  for _, r in ipairs(p.rows) do if r:IsShown() then shownRows = shownRows + 1 end end
  check(shownRows == 2, "still shows None and Dismiss rows cleanly when 0 pets owned, got " .. shownRows)
  FakeGame.click(c, p.close)
  check(not shown(p), "close X button closes petPicker")
  FakeGame.click(c, S.card.cancel)
  C.close()

  assertClean(c, "section 7 0-Pets Graceful Handling")
end

-- ============================================================================
-- 8. WoW 12.0 Live Fixes (DismissSummonedPet(petID), GetOwnedPetIDs, zero GUID,
--    IsCurrentlySummoned, secure bag-item /use macro, Mounted set pet swap)
-- ============================================================================
do
  local c = mk()
  local C = c.ns.char
  local pets = {
    { guid = "Pet-101", speciesID = 101, owned = true, speciesName = "Sprite Darter", icon = 132541 },
    { guid = "Pet-102", speciesID = 102, owned = true, speciesName = "Worg Pup", icon = 132195 },
  }
  local state = { active = "Pet-101", calls = {}, dismissArgs = {} }
  c.env.C_PetJournal = {
    -- Simulates unloaded/filtered Pet Journal (GetNumPets == 0) while GetOwnedPetIDs still lists all owned pets!
    GetNumPets = function() return 0, 2 end,
    GetPetInfoByIndex = function() return nil end,
    GetOwnedPetIDs = function() return { "Pet-101", "Pet-102" } end,
    GetPetInfoByPetID = function(guid)
      for _, p in ipairs(pets) do
        if p.guid == guid then
          return p.speciesID, p.customName, 1, 0, 100, 0, false, p.speciesName, p.icon, 1
        end
      end
      return nil
    end,
    GetSummonedPetGUID = function()
      return state.active or "0x0000000000000000"
    end,
    IsCurrentlySummoned = function(guid)
      return state.active ~= nil and state.active == guid
    end,
    FindPetIDByName = function(name)
      for _, p in ipairs(pets) do
        if p.speciesName:lower() == tostring(name or ""):lower() then return p.speciesID, p.guid end
      end
      return nil, nil
    end,
    SummonPetByGUID = function(guid)
      state.calls[#state.calls + 1] = guid
      if state.active == guid then state.active = nil else state.active = guid end
    end,
    -- Real WoW 12.0 requires petID argument (throws error if called with nil)!
    DismissSummonedPet = function(guid)
      if type(guid) ~= "string" or guid == "" then
        error("Usage: C_PetJournal.DismissSummonedPet(petID)")
      end
      state.dismissArgs[#state.dismissArgs + 1] = guid
      if state.active == guid then state.active = nil end
    end,
  }

  -- 8a. GetOwnedPetIDs enumerates owned pets even when GetNumPets() == 0 (unopened/filtered Pet Journal)
  local list = C.companions()
  check(#list == 2 and list[1].guid == "Pet-101" and list[2].guid == "Pet-102",
    "GetOwnedPetIDs enumerates pets when GetNumPets()==0, got " .. #list)

  -- 8b. DismissSummonedPet receives active.guid (not 0 args!)
  check(C.summonCompanion({ kind = "dismiss", name = "Dismiss pet" }) == true,
    "dismiss succeeds with real 12.0 DismissSummonedPet(petID)")
  check(#state.dismissArgs == 1 and state.dismissArgs[1] == "Pet-101" and state.active == nil,
    "DismissSummonedPet called with active.guid Pet-101")

  -- 8c. Zero-GUID string "0x0000000000000000" treated as no pet active (never "Companion")
  check(C.activeCompanion() == nil, "0x0000000000000000 is treated as nil activeCompanion")

  -- 8d. Direct pet.guid / FindPetIDByName fallback even when BOTH GetNumPets() and GetOwnedPetIDs() return empty
  local realOwned = c.env.C_PetJournal.GetOwnedPetIDs
  c.env.C_PetJournal.GetOwnedPetIDs = function() return {} end
  check(C.summonCompanion({ kind = "journal", guid = "Pet-102", speciesID = 102, name = "Worg Pup" }) == true
    and state.active == "Pet-102",
    "summons saved journal pet even when journal list is empty/filtered")
  c.env.C_PetJournal.GetOwnedPetIDs = realOwned

  -- 8e. Classic 12.0 IsCurrentlySummoned detection when GetSummonedPetGUID is absent
  local realGetSummoned = c.env.C_PetJournal.GetSummonedPetGUID
  c.env.C_PetJournal.GetSummonedPetGUID = nil
  local actClassic = C.activeCompanion()
  check(actClassic and actClassic.guid == "Pet-102", "activeCompanion detects active pet via IsCurrentlySummoned")
  local callsBefore = #state.calls
  check(C.summonCompanion({ kind = "journal", guid = "Pet-102", speciesID = 102, name = "Worg Pup" }) == false
    and #state.calls == callsBefore,
    "IsCurrentlySummoned prevents double-dismiss when GetSummonedPetGUID is absent")
  c.env.C_PetJournal.GetSummonedPetGUID = realGetSummoned

  -- 8f. Mounted set auto-swap summons Mounted set's pet and dismount restores prior set's pet
  c.mounted = false
  c.env.IsMounted = function() return c.mounted end
  C.setCompanionTag(1, { kind = "journal", guid = "Pet-101", speciesID = 101, name = "Sprite Darter", icon = 132541 })
  C.setCompanionTag(2, { kind = "journal", guid = "Pet-102", speciesID = 102, name = "Worg Pup", icon = 132195 })
  C.setMountedSet(2, "Fire")
  C.syncMount()
  run(1)
  state.active = "Pet-101"
  c.mounted = true
  c.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
  run(1)
  check(state.active == "Pet-102", "mounting up into Mounted set summons its linked pet Pet-102")
  c.mounted = false
  c.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
  run(1)
  check(state.active == "Pet-101", "dismounting restores prior set's linked pet Pet-101")

  -- 8f2. Gear-identical Mounted set (Town shares Raid's chest) still swaps pet on mount and restores on dismount
  C.chooseSet(1)
  C.setCompanionTag(3, { kind = "journal", guid = "Pet-102", speciesID = 102, name = "Worg Pup", icon = 132195 })
  C.setMountedSet(3, "Town")
  state.active = "Pet-101"
  c.mounted = true
  c.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
  run(1)
  check(state.active == "Pet-102", "gear-identical Mounted set still summons its pet Pet-102 on mount")
  c.mounted = false
  c.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
  run(1)
  check(state.active == "Pet-101", "dismounting from gear-identical Mounted set restores prior set pet Pet-101")

  -- 8f3. Profession town swap summons profession set's companion when resting (and never outside town)
  C.setProfessionTag(2, "cooking")
  C.setCompanionTag(2, { kind = "journal", guid = "Pet-102", speciesID = 102, name = "Worg Pup", icon = 132195 })
  state.active = "Pet-101"
  c.env.IsResting = function() return false end
  check(C.applyProfSetCompanion("cooking") == false and state.active == "Pet-101",
    "applyProfSetCompanion skips outside town")
  c.env.IsResting = function() return true end
  check(C.applyProfSetCompanion("cooking") == true and state.active == "Pet-102",
    "applyProfSetCompanion summons profession set's pet in town")

  assertClean(c, "section 8a-8f PetJournal 12.0 fixes")
end

-- 8g. Bag companion item uses secure /use [nocombat,nostealth] item:<id> macro on S.equip (zero insecure UseContainerItem!)
do
  local c = mk({
    bags = {
      [0] = {
        { id = 2011, count = 1 },
        { id = 2012, count = 1 },
        { id = 11474, count = 1 }, -- Sprite Darter Egg [15, 2]
      },
    },
  })
  local C = c.ns.char
  c.env.C_PetJournal = nil
  c.env.GetNumCompanions = nil
  local insecureUseCalls = 0
  c.env.C_Container.UseContainerItem = function()
    insecureUseCalls = insecureUseCalls + 1
  end
  local egg = C.companions()[1]
  check(egg and egg.kind == "item" and egg.itemID == 11474, "finds Sprite Darter Egg bag companion")
  C.setCompanionTag(2, egg)
  local sets = C.equipmentSets()
  local fireSet
  for _, s in ipairs(sets) do if s.id == 2 then fireSet = s end end
  local macro = C.setMacro(fireSet)
  check(type(macro) == "string" and macro:find("/use %[nocombat,nostealth%] item:11474") ~= nil,
    "setMacro includes secure /use [nocombat,nostealth] item:11474, got: " .. tostring(macro))
  C.open()
  C.setColumn("sets")
  local S = C.setsSheet
  FakeGame.click(c, setRow(S, "Fire"))
  FakeGame.click(c, S.equip)
  run(1)
  check(insecureUseCalls == 0, "secure S.equip must NOT call protected UseContainerItem in PostClick, got " .. insecureUseCalls)
  assertClean(c, "section 8g bag item secure macro")
end

print("char-set-pet: all checks passed")
