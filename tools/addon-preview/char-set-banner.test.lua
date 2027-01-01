-- Gear Set change zone-style banner TDD suite (run by kos.test.ts):
-- 1. Manual / Character Panel / /equipset / Blizzard Equipment Manager set switches show the same subtle,
--    click-through zone-style banner as Region Gear, tinted by context (Gold combat, Amber mounted,
--    Cyan fishing, Copper profession, Silver base restore) with a small "Sets" link.
-- 2. Avoids awkward "Set Gear"/"Gear Gear" duplication when set names already end in "Gear" or "Set".
-- 3. Mounted set equip & dismount restore (both full-set restore and mixed slot-by-slot restore), plus
--    manual set pick while mounted (no stray "Dismounted" banner).
-- 4. Unified single banner when a set switch also triggers an immediate Region Gear swap on the same tick.
-- 5. Dedupe guard (no double-flash on retry), failed swap & secret-value safety, /ff region banner set,
--    zero login popups, zero OnUpdate, zero taint, strictly 7-bit ASCII.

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
    if n > 20000 then error("timer storm in char-set-banner.test.lua", 2) end
  end
  now = stop
end

local function check(cond, msg)
  if not cond then error(msg or "check failed", 2) end
end
local function shown(f) return f and f:IsVisible() and true or false end

local HEAD, CHEST, T1, T2, MAIN = 1, 5, 13, 14, 16

local ITEMS = {
  [2001] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, slot = CHEST, equip = "INVTYPE_ROBE", icon = "Interface\\Icons\\INV_Chest_Cloth_38" },
  [2002] = { name = "Staff of Dominance", quality = 4, ilvl = 70, slot = MAIN, equip = "INVTYPE_2HWEAPON", icon = "Interface\\Icons\\INV_Staff_13" },
  [2003] = { name = "Blackhand's Breadth", quality = 3, ilvl = 63, slot = T1, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Misc_ArmorKit_17" },
  [2004] = { name = "Devilsaur Eye", quality = 3, ilvl = 60, slot = T2, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Misc_Orb_03" },
  [2005] = { name = "Insignia of the Horde", quality = 2, ilvl = 60, slot = T2, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Jewelry_TrinketPVP_02" },
  [2010] = { name = "Fireweave Robe", quality = 4, ilvl = 66, slot = CHEST, equip = "INVTYPE_ROBE", icon = "Interface\\Icons\\INV_Chest_Cloth_25" },
  [11122] = { name = "Carrot on a Stick", quality = 2, ilvl = 50, slot = T2, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Misc_Food_54" },
  [19970] = { name = "Arcanite Fishing Pole", quality = 3, ilvl = 65, slot = MAIN, equip = "INVTYPE_2HWEAPON", classID = 2, subclassID = 20, sub = "Fishing Poles",
    icon = "Interface\\Icons\\INV_Fishingpole_01" },
  [3011] = { name = "Lucky Fishing Hat", quality = 3, ilvl = 45, slot = HEAD, equip = "INVTYPE_HEAD", icon = "Interface\\Icons\\INV_Helmet_31" },
  [3020] = { name = "Chef's Hat", quality = 3, ilvl = 50, slot = HEAD, equip = "INVTYPE_HEAD", icon = "Interface\\Icons\\INV_Helmet_51" },
  [91005] = { name = "Embercore Talisman", quality = 4, ilvl = 68, slot = T2, equip = "INVTYPE_TRINKET", icon = "Interface\\Icons\\INV_Misc_Gem_Fire_01",
    lines = { "Equip: While in Volcanic areas, increases Fire and Spell damage by 45." } },
}

local function baseSets()
  return {
    { id = 1, name = "Frost", icon = "Interface\\Icons\\Spell_Frost_FrostBolt02",
      items = { [CHEST] = 2001, [MAIN] = 2002, [T1] = 2003, [T2] = 2004 } },
    { id = 2, name = "Fire", icon = "Interface\\Icons\\Spell_Fire_Fireball02",
      items = { [CHEST] = 2010, [MAIN] = 2002, [T1] = 2003, [T2] = 2004 } },
    { id = 3, name = "PvP Set", icon = "Interface\\Icons\\INV_Jewelry_TrinketPVP_02",
      items = { [CHEST] = 2001, [MAIN] = 2002, [T1] = 2003, [T2] = 2005 } },
    { id = 4, name = "Riding", icon = "Interface\\Icons\\Ability_Mount_RidingHorse",
      items = { [T2] = 11122 } },
    { id = 5, name = "Fishing", icon = "Interface\\Icons\\INV_Fishingpole_01",
      items = { [HEAD] = 3011, [MAIN] = 19970 } },
    { id = 6, name = "Cooking", icon = "Interface\\Icons\\INV_Misc_Food_15",
      items = { [HEAD] = 3020 } },
  }
end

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
    known = { Fishing = true, Cooking = true },
    items = ITEMS,
    equipped = extra.equipped or { [CHEST] = { 2001 }, [MAIN] = { 2002 }, [T1] = { 2003 }, [T2] = { 2004 } },
    bags = extra.bags or {
      [0] = {
        { id = 2010, count = 1 },
        { id = 2005, count = 1 },
        { id = 11122, count = 1 },
        { id = 19970, count = 1 },
        { id = 3011, count = 1 },
        { id = 3020, count = 1 },
        { id = 91005, count = 1 },
        false,
      },
    },
    sets = extra.sets or baseSets(),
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
  c.zone = extra.zone or "Orgrimmar"
  c.subZone = extra.subZone or "Valley of Strength"
  c.mounted = false
  c.env.GetRealZoneText = function() return c.zone end
  c.env.GetZoneText = function() return c.zone end
  c.env.GetSubZoneText = function() return c.subZone end
  c.env.IsSwimming = function() return false end
  c.env.IsMounted = function() return c.mounted and true or false end
  c.env.UnitIsDeadOrGhost = function() return false end
  c.fire("ADDON_LOADED", "FantasyForce")
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  c.fire("BAG_UPDATE_DELAYED")
  run(1.5)
  return c
end

-- ============================================================ 1. Combat & named gear sets --
do
  local c = mk()
  local C, RG = c.ns.char, c.ns.regionGear

  -- Zero stray banner on login/reload
  check(not (RG.banner and shown(RG.banner)), "no banner on login/reload")

  -- Equip Fire set via Character Panel (triggers EQUIPMENT_SWAP_FINISHED)
  C.equipSet(2)
  check(RG.banner and shown(RG.banner), "banner appears when equipping Fire gear set")
  check(not RG.banner:IsMouseEnabled(), "gear set banner is click-through (EnableMouse false)")
  check(RG.banner._scripts == nil or RG.banner._scripts.OnUpdate == nil, "gear set banner uses zero OnUpdate")
  local ptPoint, _, ptRelPoint, ptX, ptY = RG.banner:GetPoint(1)
  check(ptPoint == "TOP" and ptRelPoint == "TOP" and ptX == 0 and ptY <= -120 and ptY >= -145,
    "gear set banner sits above Blizzard zone text out of center view, got y=" .. tostring(ptY))
  local head = tostring(RG.banner.headline:GetText() or "")
  local det = tostring(RG.banner.detail:GetText() or "")
  check(head:find("Fire", 1, true) and head:find("Gear", 1, true), "headline reads Fire Gear: " .. head)
  check(det:find("Equipped", 1, true), "detail reads Equipped: " .. det)
  check(RG.banner.settingsBtn and RG.banner.settingsBtn.text:GetText() == "Sets",
    "gear set banner link says 'Sets', got " .. tostring(RG.banner.settingsBtn and RG.banner.settingsBtn.text:GetText()))

  -- Clicking "Sets" hides banner and opens Character Panel to Sets tab (without opening Region drawer)
  FakeGame.click(c, RG.banner.settingsBtn)
  check(not shown(RG.banner), "clicking Sets link hides banner")
  check(C.frame and shown(C.frame) and C.column() == "sets", "clicking Sets opens Character Panel -> Sets")
  check(not (C.setsSheet and C.setsSheet.regionDrawer and shown(C.setsSheet.regionDrawer)),
    "clicking Sets keeps Region drawer closed")

  -- Set whose name already ends in "Set" must NOT say "PvP Set Gear"
  C.equipSet(3)
  check(shown(RG.banner), "banner appears when equipping PvP Set")
  local pvpHead = tostring(RG.banner.headline:GetText() or "")
  check(pvpHead:find("PvP Set", 1, true) and not pvpHead:find("PvP Set Gear", 1, true),
    "no duplicate 'Gear' suffix on 'PvP Set': " .. pvpHead)

  -- Auto-hides cleanly after fade window
  run(5.0)
  check(not shown(RG.banner), "gear set banner auto-hides after display window")

  -- Duplicate swap event for exact same set within 1.5s is deduped
  C.equipSet(1)
  local gen1 = RG._bannerGen
  run(0.3)
  c.fire("EQUIPMENT_SWAP_FINISHED", true, 1)
  check(RG._bannerGen == gen1, "duplicate EQUIPMENT_SWAP_FINISHED within 1.5s is deduped")

  -- Switching immediately to a DIFFERENT set within 0.5s DOES update banner
  C.equipSet(2)
  check(RG._bannerGen > gen1, "switching to a different set updates banner immediately")
  check(tostring(RG.banner.headline:GetText() or ""):find("Fire", 1, true), "banner shows new set Fire")

  -- Failed swap or secret setID does nothing and throws zero errors
  local genFail = RG._bannerGen
  c.fire("EQUIPMENT_SWAP_FINISHED", false, 1)
  check(RG._bannerGen == genFail, "failed EQUIPMENT_SWAP_FINISHED(false) does not trigger banner")
  local sec = {}
  c.env.issecretvalue = function(v) return v == sec end
  c.fire("EQUIPMENT_SWAP_FINISHED", true, sec)
  c.env.issecretvalue = nil
  check(RG._bannerGen == genFail, "secret setID does not trigger banner or error")
end

-- ============================================================ 2. Fishing & Profession sets --
do
  local c = mk()
  local C, RG = c.ns.char, c.ns.regionGear
  C.setProfessionTag(6, "cooking")

  -- Fishing set -> ocean cyan tint & "Fishing Mode" detail
  C.equipSet(5)
  check(shown(RG.banner), "banner appears on Fishing set equip")
  local fHead = tostring(RG.banner.headline:GetText() or "")
  local fDet = tostring(RG.banner.detail:GetText() or "")
  check(fHead:find("Fishing", 1, true) and fHead:lower():find(RG.REGION_COLORS.water.hex, 1, true),
    "Fishing set uses ocean-cyan accent: " .. fHead)
  check(fDet:find("Fishing Mode", 1, true), "Fishing set detail names Fishing Mode: " .. fDet)

  -- Profession set -> copper tint & profession name detail
  run(2.0)
  C.equipSet(6)
  check(shown(RG.banner), "banner appears on Cooking set equip")
  local pHead = tostring(RG.banner.headline:GetText() or "")
  local pDet = tostring(RG.banner.detail:GetText() or "")
  check(pHead:find("Cooking", 1, true), "Cooking set headline names Cooking: " .. pHead)
  check(pDet:find("Cooking", 1, true), "Cooking set detail names Cooking profession: " .. pDet)
end

-- ============================================================ 3. Mounted set & dismount restore --
do
  local c = mk()
  local C, RG = c.ns.char, c.ns.regionGear
  C.setMountedSet(4, "Riding")

  -- Mount up -> Riding Gear banner with "Mounted" detail
  c.mounted = true
  c.fire("UNIT_AURA", "player")
  run(0.2)
  check(shown(RG.banner), "banner appears on mount into Riding set")
  local mHead = tostring(RG.banner.headline:GetText() or "")
  local mDet = tostring(RG.banner.detail:GetText() or "")
  check(mHead:find("Riding", 1, true), "mount banner names Riding set: " .. mHead)
  check(mDet:find("Mounted", 1, true), "mount banner detail says Mounted: " .. mDet)

  -- Dismount -> Frost restored with "Dismounted" detail
  run(2.0)
  c.mounted = false
  c.fire("UNIT_AURA", "player")
  run(1.0)
  check(shown(RG.banner), "banner appears on dismount restore")
  local dHead = tostring(RG.banner.headline:GetText() or "")
  local dDet = tostring(RG.banner.detail:GetText() or "")
  check(dHead:find("Frost", 1, true), "dismount banner names restored set Frost: " .. dHead)
  check(dDet:find("Dismounted", 1, true), "dismount banner detail says Dismounted: " .. dDet)

  -- Dismount restoring mixed base gear (not matching any saved set) -> "Base Gear Restored" / "Dismounted"
  run(2.0)
  c.opts.equipped[CHEST] = { 2010 }
  c.opts.equipped[T2] = { 2005 } -- mix Fire chest + PvP trinket -> matches no saved set
  c.mounted = true
  c.fire("UNIT_AURA", "player")
  run(0.5)
  c.mounted = false
  c.fire("UNIT_AURA", "player")
  run(1.5)
  check(shown(RG.banner), "banner appears on slot-by-slot dismount restore")
  local bHead = tostring(RG.banner.headline:GetText() or "")
  local bDet = tostring(RG.banner.detail:GetText() or "")
  check(bHead:find("Base Gear Restored", 1, true), "mixed dismount headline says Base Gear Restored: " .. bHead)
  check(bDet:find("Dismounted", 1, true), "mixed dismount detail says Dismounted: " .. bDet)

  -- Manually equipping another set while mounted shows ONLY the picked set (no stray "Dismounted" banner)
  run(2.0)
  c.opts.equipped[CHEST] = { 2001 }
  c.mounted = true
  c.fire("UNIT_AURA", "player")
  run(0.5)
  C.equipSet(2) -- pick Fire while mounted
  local pickHead = tostring(RG.banner.headline:GetText() or "")
  local pickDet = tostring(RG.banner.detail:GetText() or "")
  check(pickHead:find("Fire", 1, true) and pickDet:find("Equipped", 1, true),
    "manual set pick while mounted shows Fire Equipped, got: " .. pickHead .. " / " .. pickDet)
end

-- ============================================================ 4. Unified banner with Region Gear --
do
  local c = mk({ zone = "Burning Steppes", subZone = "" })
  local C, RG = c.ns.char, c.ns.regionGear
  -- Restrict Embercore Talisman (Volcanic) to Fire set only
  RG.addRule({ itemID = 91005, biomes = { volcanic = true }, sets = { [2] = "Fire" } })
  run(5.0)
  check(not shown(RG.banner), "banner clear before switching to Fire in Volcanic zone")

  local genBefore = RG._bannerGen
  C.equipSet(2)
  check(shown(RG.banner), "unified banner appears when switching to Fire in Volcanic zone")
  check(RG._bannerGen == genBefore + 1, "fires ONE unified banner instead of two flashes, delta=" .. tostring(RG._bannerGen - genBefore))
  local uHead = tostring(RG.banner.headline:GetText() or "")
  local uDet = tostring(RG.banner.detail:GetText() or "")
  check(uHead:find("Fire", 1, true) and uHead:find("Volcanic", 1, true),
    "unified headline names both Fire set and Volcanic region: " .. uHead)
  check(uDet:find("Embercore Talisman", 1, true),
    "unified detail names auto-equipped Volcanic trinket: " .. uDet)
  check(RG.banner.settingsBtn.text:GetText() == "Settings",
    "region-merged banner restores 'Settings' link")
end

-- ============================================================ 5. Slash preview & hygiene --
do
  local c = mk()
  local RG = c.ns.regionGear
  local out = RG.command("banner set")
  check(type(out) == "string" and out:find("banner", 1, true), "/ff region banner set returns preview notice")
  check(shown(RG.banner), "/ff region banner set shows preview banner")
  check(#FakeGame.tainted(c) == 0, "ZERO taint")
  check(#c.blocked == 0, "ZERO blocked calls")
end

for i, name in ipairs(ADDON_FILES) do
  if name == "CharRegionGear.lua" or name == "CharSheet.lua" then
    local src = ADDON_SOURCES[i]
    for b = 1, #src do
      local ch = string.byte(src, b)
      check(ch <= 127, name .. " must stay strictly 7-bit ASCII (found byte " .. tostring(ch) .. " at " .. tostring(b) .. ")")
    end
  end
end
