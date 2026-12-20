-- In-Town Profession Set & Transmog Auto-Swap TDD tests (run by kos.test.ts).
-- Covers:
-- 1. C.setForProfession / ff.setForProfession normalization & lookup across all 10 professions (incl. id 0 & worn priority).
-- 2. C.profTownMacro / ff.profTownMacro (untagged, set-only, set+Look with force=true, [nocombat,resting], <=255B, Fishing/Disenchant untouched)
--    and C.combatRestoreMacro / ff.combatRestoreMacro.
-- 3. T-pie Professions sub-ring macros (held-T snippets + tap-T overlays), live updates on C.setProfessionTag / C.tieLook
--    without /reload (and combat-safe deferred re-arm), plus "In town: equips ..." tooltip cue.
-- 4. Combat state recording (lastCombatSet / lastCombatLook) on login, swap, outfit change, and before prof swap, never
--    overwriting with prof sets/looks, plus Combat/non-prof Set restore restoring tied Look (even on activeOutfit lag)
--    or lastCombatLook when the combat set has no tied Look.
-- 5. Zero taint (#FakeGame.tainted == 0), zero blocked (#blocked == 0), zero UISpecialFrames.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1794200000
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

local ALL_SPELLS = {
  ["Conjure Water"] = true, ["Arcane Intellect"] = true,
  Alchemy = true, Blacksmithing = true, Enchanting = true, Disenchant = true,
  Engineering = true, Leatherworking = true, Tailoring = true, Smelting = true,
  Cooking = true, ["First Aid"] = true, Fishing = true,
}

local ITEMS = {
  [2001] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, slot = 5, icon = "Interface\\Icons\\INV_Chest_Cloth_38" },
  [2002] = { name = "Staff of Dominance", quality = 4, ilvl = 70, slot = 16, icon = "Interface\\Icons\\INV_Staff_13" },
  [2011] = { name = "Bloodvine Vest", quality = 3, ilvl = 65, slot = 5, icon = "Interface\\Icons\\INV_Chest_Cloth_17" },
  [2012] = { name = "Mind Quickening Staff", quality = 4, ilvl = 71, slot = 16, icon = "Interface\\Icons\\INV_Staff_08" },
  [3010] = { name = "Lucky Fishing Hat", quality = 3, ilvl = 45, slot = 1, icon = "Interface\\Icons\\INV_Helmet_31" },
  [4010] = { name = "Chef's Hat", quality = 3, ilvl = 50, slot = 1, icon = "Interface\\Icons\\INV_Helmet_30" },
  [4020] = { name = "Enchanter's Cowl", quality = 3, ilvl = 50, slot = 1, icon = "Interface\\Icons\\INV_Helmet_29" },
  [4030] = { name = "Medic's Tunic", quality = 2, ilvl = 45, slot = 5, icon = "Interface\\Icons\\INV_Shirt_White_01" },
  [4040] = { name = "Alchemist's Apron", quality = 2, ilvl = 45, slot = 5, icon = "Interface\\Icons\\INV_Chest_Cloth_17" },
}

local OUTFITS = {
  { id = 10, name = "Battle Regalia", icon = "Interface\\Icons\\INV_Chest_Cloth_38", index = 1 },
  { id = 20, name = "Angler Look",    icon = "Interface\\Icons\\INV_Helmet_31",      index = 2 },
  { id = 30, name = "Mystic Robes",   icon = "Interface\\Icons\\INV_Helmet_29",      index = 3 },
  { id = 40, name = "Medic Whites",   icon = "Interface\\Icons\\INV_Shirt_White_01", index = 4 },
  { id = 50, name = "Chef Apron",     icon = "Interface\\Icons\\INV_Helmet_30",      index = 5 },
}

local function copySets(list)
  local out = {}
  for i, s in ipairs(list) do
    local t = {}
    for k, v in pairs(s) do
      if k == "items" then
        t.items = {}
        for sk, sv in pairs(v) do t.items[sk] = sv end
      else
        t[k] = v
      end
    end
    out[i] = t
  end
  return out
end

local function baseSets()
  return {
    { id = 0, name = "Raid",      icon = "Interface\\Icons\\INV_Staff_13",       items = { [5] = 2001, [16] = 2002 } },
    { id = 2, name = "Fire",      icon = "Interface\\Icons\\Spell_Fire_FlameBolt", items = { [5] = 2011, [16] = 2012 } },
    { id = 3, name = "Lakeside",  icon = "Interface\\Icons\\INV_Helmet_31",      items = { [1] = 3010 } },
    { id = 4, name = "Enchanter", icon = "Interface\\Icons\\INV_Helmet_29",      items = { [1] = 4020 } },
    { id = 5, name = "Chef",      icon = "Interface\\Icons\\INV_Helmet_30",      items = { [1] = 4010 } },
    { id = 6, name = "Medic",     icon = "Interface\\Icons\\INV_Shirt_White_01", items = { [5] = 4030 } },
  }
end

local function baseBags()
  return {
    [0] = {
      { id = 2011, count = 1 }, { id = 2012, count = 1 },
      { id = 3010, count = 1 }, { id = 4010, count = 1 },
      { id = 4020, count = 1 }, { id = 4030, count = 1 },
      { id = 4040, count = 1 },
      false, false, false, false,
    },
  }
end

local function mk(extra)
  extra = extra or {}
  local name = extra.name or "Azujin Rimetusk"
  local blocked = {}
  local opts = {
    name = name,
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = extra.db or {},
    charDB = extra.charDB or { rpVoice = { voice = "jovial" }, rpNested = "ring", rpTalk = false },
    known = extra.known or ALL_SPELLS,
    items = ITEMS,
    equipped = extra.equipped or { [5] = { 2001 }, [16] = { 2002 } },
    bags = extra.bags or baseBags(),
    sets = extra.sets or copySets(baseSets()),
    outfits = extra.outfits or OUTFITS,
    outfit = extra.outfit ~= nil and extra.outfit or 10,
    resting = extra.resting ~= nil and extra.resting or true,
    strictOutfitProtection = true,
    hardware = true,
    gamepad = true,
    bindingsXml = BINDINGS_XML,
    cvars = { ActionButtonUseKeyDown = "1", SoftTargetInteract = "1" },
    time = function() return now end,
    now = function() return now end,
    after = after,
    onBlocked = function(what) blocked[#blocked + 1] = what end,
    roster = function()
      return { { name = name, class = "MAGE", level = 60, online = true, rank = "Officer", rankIndex = 1 } }
    end,
  }
  local c = FakeGame.newClient(opts)
  c.blocked = blocked
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(5)
  return c
end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end

local function assertClean(c, label)
  check(#FakeGame.tainted(c) == 0, label .. ": zero taint, got: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#(c.blocked or {}) == 0, label .. ": zero blocked, got: " .. table.concat(c.blocked or {}, "; "))
  check(#(c.directOutfitCalls or {}) == 0, label .. ": zero direct ChangeToOutfit calls")
  check(#(c.env.UISpecialFrames or {}) == 0, label .. ": zero UISpecialFrames entries")
end

local function findArmedProfMacro(c, profKey)
  local G = c.ns.rpPieRing
  local b = c.ns.rpPie.button
  for r, ring in ipairs(G.armed or {}) do
    if ring.sit and ring.sit.key == "professions" then
      for j, item in ipairs(ring.items or {}) do
        if item.opt and item.opt.key == profKey then
          return item.macro, b:GetAttribute("ff-r" .. r .. "m" .. j), item
        end
      end
    end
  end
  return nil, nil, nil
end

local function tooltipLines(c)
  local tt = c.env.GameTooltip
  local out = {}
  for _, l in ipairs((tt and tt._lines) or {}) do
    out[#out + 1] = type(l) == "table" and tostring(l.text or l[1] or "") or tostring(l)
  end
  return out
end

local function hasTipLine(c, needle)
  for _, line in ipairs(tooltipLines(c)) do
    if line:find(needle, 1, true) then return true, line end
  end
  return false, table.concat(tooltipLines(c), " | ")
end

local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do
    if b.sit and b.p > 0 and b.sit.key == key then return b end
  end
  error("slice not found: " .. tostring(key), 2)
end

-- ============================================================================
-- 1. C.setForProfession / ff.setForProfession normalization & lookup (all 10)
-- ============================================================================
do
  local sets = {}
  local ALL10 = {
    { key = "fishing",        friendly = "Fishing",        id = 10, name = "FishSet" },
    { key = "cooking",        friendly = "Cooking",        id = 11, name = "CookSet" },
    { key = "firstaid",       friendly = "First Aid",      id = 12, name = "AidSet" },
    { key = "alchemy",        friendly = "Alchemy",        id = 13, name = "AlchSet" },
    { key = "enchanting",     friendly = "Enchanting",     id = 14, name = "EnchSet" },
    { key = "engineering",    friendly = "Engineering",    id = 15, name = "EngSet" },
    { key = "blacksmithing",  friendly = "Blacksmithing",  id = 16, name = "SmithSet" },
    { key = "tailoring",      friendly = "Tailoring",      id = 17, name = "TailorSet" },
    { key = "leatherworking", friendly = "Leatherworking", id = 18, name = "LeatherSet" },
    { key = "smelting",       friendly = "Smelting",       id = 19, name = "SmeltSet" },
  }
  sets[#sets + 1] = { id = 0, name = "Combat", icon = 132644, items = { [5] = 2001, [16] = 2002 } }
  for _, p in ipairs(ALL10) do
    sets[#sets + 1] = { id = p.id, name = p.name, icon = 132644, items = { [1] = 4020 } }
  end
  -- Second Enchanting set that is actually worn to test worn preference!
  sets[#sets + 1] = { id = 25, name = "EnchWorn", icon = 132644, items = { [5] = 2001, [16] = 2002 } }

  local c = mk({ sets = sets, equipped = { [5] = { 2001 }, [16] = { 2002 } } })
  local C, ff = c.ns.char, c.ns.ff

  check(type(C.setForProfession) == "function", "C.setForProfession exported")
  check(type(ff.setForProfession) == "function", "ff.setForProfession exported")

  -- All return nil when untagged
  for _, p in ipairs(ALL10) do
    check(C.setForProfession(p.key) == nil, "untagged " .. p.key .. " returns nil")
  end

  -- Tag all 10 and test canonical + friendly + whitespace/hyphen variants
  for _, p in ipairs(ALL10) do
    C.setProfessionTag(p.id, p.key)
    local s1 = C.setForProfession(p.key)
    local s2 = ff.setForProfession(p.friendly)
    local s3 = C.setForProfession("  " .. p.friendly:upper() .. "  ")
    check(s1 and s1.id == p.id and s1.name == p.name, "canonical lookup failed for " .. p.key)
    check(s2 and s2.id == p.id, "friendly lookup failed for " .. p.friendly)
    check(s3 and s3.id == p.id, "trimmed uppercase lookup failed for " .. p.friendly)
  end
  check(C.setForProfession("first-aid") and C.setForProfession("first-aid").id == 12, "first-aid hyphen normalized")
  check(C.setForProfession("first_aid") and C.setForProfession("first_aid").id == 12, "first_aid underscore normalized")
  check(C.setForProfession("disenchant") == nil, "disenchant returns nil")
  check(C.setForProfession("herbalism") == nil, "herbalism returns nil")
  check(C.setForProfession("") == nil and C.setForProfession(nil) == nil, "empty/nil returns nil")

  -- Multiple sets for one profession: prefers already-worn set (id 25) over earlier unworn set (id 14)
  C.setProfessionTag(25, "enchanting")
  local pref = C.setForProfession("enchanting")
  check(pref and pref.id == 25 and pref.name == "EnchWorn",
    "prefers already-worn tagged set when multiple exist, got: " .. tostring(pref and pref.name))

  assertClean(c, "section 1")
end

-- ============================================================================
-- 2. C.profTownMacro / ff.profTownMacro & C.combatRestoreMacro
-- ============================================================================
do
  local c = mk()
  local C, ff = c.ns.char, c.ns.ff

  check(type(C.profTownSwapMacro) == "function" and type(ff.profTownSwapMacro) == "function", "profTownSwapMacro exported")
  check(type(C.profTownMacro) == "function" and type(ff.profTownMacro) == "function", "profTownMacro exported")
  check(type(C.combatRestoreMacro) == "function" and type(ff.combatRestoreMacro) == "function", "combatRestoreMacro exported")

  -- 2a. No tagged set -> profTownSwapMacro is nil, profTownMacro is plain /cast Enchanting
  check(C.profTownSwapMacro("enchanting") == nil, "no tagged set: profTownSwapMacro returns nil")
  check(C.profTownMacro("enchanting", "Enchanting") == "/cast Enchanting",
    "no tagged set returns plain /cast Enchanting: " .. tostring(C.profTownMacro("enchanting", "Enchanting")))

  -- 2b. Tagged set without Look -> swap-only /equipset [nocombat,resting], profTownMacro prepends /cast
  C.setProfessionTag(4, "enchanting")
  check(C.profTownSwapMacro("enchanting") == "/equipset [nocombat,resting] Enchanter",
    "swap-only tagged set without look: " .. tostring(C.profTownSwapMacro("enchanting")))
  check(not C.profTownSwapMacro("enchanting"):find("/cast", 1, true), "profTownSwapMacro never contains /cast")
  check(C.profTownMacro("enchanting", "Enchanting") == "/cast Enchanting\n/equipset [nocombat,resting] Enchanter",
    "tagged set without look: " .. tostring(C.profTownMacro("enchanting", "Enchanting")))

  -- 2c. Tagged set WITH tied Look -> appends /click [nocombat,resting] FantasyForceLookBtn_3
  C.tieLook(4, "Enchanter", 30) -- index 3
  local wantSwapEnch = "/equipset [nocombat,resting] Enchanter\n/click [nocombat,resting] FantasyForceLookBtn_3"
  check(ff.profTownSwapMacro("Enchanting") == wantSwapEnch,
    "swap-only tagged set with look: " .. tostring(ff.profTownSwapMacro("Enchanting")))
  check(not wantSwapEnch:find("/cast", 1, true) and #wantSwapEnch <= 255, "swap macro has no /cast and <= 255B")
  local wantEnch = "/cast Enchanting\n/equipset [nocombat,resting] Enchanter\n/click [nocombat,resting] FantasyForceLookBtn_3"
  check(ff.profTownMacro("enchanting", "Enchanting") == wantEnch,
    "tagged set with look: " .. tostring(ff.profTownMacro("enchanting", "Enchanting")))
  check(#wantEnch <= 255, "macro length <= 255 bytes")

  -- Even when activeOutfit() already equals 30 (server-echo lag test), force=true STILL emits /click!
  c.opts.outfit = 30
  check(C.profTownSwapMacro("Enchanting") == wantSwapEnch,
    "profTownSwapMacro force=true emits Look click even when activeOutfit matches")
  check(C.profTownMacro("Enchanting", "Enchanting") == wantEnch,
    "force=true emits Look click even when activeOutfit matches")
  c.opts.outfit = 10

  -- Friendly name First Aid with tied Look 40 (index 4)
  C.setProfessionTag(6, "firstaid")
  C.tieLook(6, "Medic", 40)
  check(C.profTownSwapMacro("First Aid") ==
    "/equipset [nocombat,resting] Medic\n/click [nocombat,resting] FantasyForceLookBtn_4",
    "First Aid friendly name swap macro: " .. tostring(C.profTownSwapMacro("First Aid")))
  check(C.profTownMacro("First Aid", "First Aid") ==
    "/cast First Aid\n/equipset [nocombat,resting] Medic\n/click [nocombat,resting] FantasyForceLookBtn_4",
    "First Aid friendly name macro: " .. tostring(C.profTownMacro("First Aid", "First Aid")))

  -- 2d. Fishing, Disenchant, and Mage Services are UNTOUCHED even when sets exist!
  C.setProfessionTag(3, "fishing")
  C.tieLook(3, "Lakeside", 20)
  check(C.profTownSwapMacro("fishing") == nil, "profTownSwapMacro returns nil for fishing")
  check(C.profTownSwapMacro("Mage Services") == nil, "profTownSwapMacro returns nil for Mage Services")
  check(C.profTownMacro("fishing", "Fishing") == "/cast Fishing",
    "fishing untouched: " .. tostring(C.profTownMacro("fishing", "Fishing")))
  check(C.profTownMacro("disenchant", "Disenchant") == "/cast Disenchant",
    "disenchant untouched: " .. tostring(C.profTownMacro("disenchant", "Disenchant")))

  -- 2e. Macro length guard (<= 255 bytes) with absurdly long set name
  c.opts.sets[#c.opts.sets + 1] = { id = 99, name = string.rep("A", 240), icon = 132644, items = { [1] = 4020 } }
  C.setProfessionTag(99, "tailoring")
  local longMac = C.profTownMacro("tailoring", "Tailoring")
  check(type(longMac) == "string" and #longMac <= 255, "long set name macro stays <= 255 bytes: " .. tostring(longMac and #longMac))

  -- 2f. C.combatRestoreMacro()
  -- Player logged in wearing Raid (id 0) + Look 10 (index 1)
  check(c.env.FantasyForceCharDB.lastCombatSet == 0, "login recorded lastCombatSet == 0")
  check(c.env.FantasyForceCharDB.lastCombatLook == 10, "login recorded lastCombatLook == 10")
  check(C.combatRestoreMacro() == "/equipset [nocombat] Raid\n/click [nocombat] FantasyForceLookBtn_1",
    "combatRestoreMacro with untied Raid + lastCombatLook: " .. tostring(C.combatRestoreMacro()))

  -- With tied Look on Raid (even if activeOutfit is 10)
  C.tieLook(0, "Raid", 10)
  c.opts.outfit = 10
  check(ff.combatRestoreMacro() == "/equipset [nocombat] Raid\n/click [nocombat] FantasyForceLookBtn_1",
    "combatRestoreMacro forces Look click: " .. tostring(ff.combatRestoreMacro()))

  -- With no saved combat set, only lastCombatLook
  c.env.FantasyForceCharDB.lastCombatSet = nil
  check(C.combatRestoreMacro() == "/click [nocombat] FantasyForceLookBtn_1",
    "combatRestoreMacro with look only: " .. tostring(C.combatRestoreMacro()))

  -- With neither saved
  c.env.FantasyForceCharDB.lastCombatLook = nil
  check(C.combatRestoreMacro() == nil, "combatRestoreMacro returns nil when nothing saved")

  assertClean(c, "section 2")
end

-- ============================================================================
-- 3. T-Pie Professions Sub-Ring Wiring, Live Rebuild, and Tooltip Cue
-- ============================================================================
do
  local c = mk()
  local C, W, G = c.ns.char, c.ns.rpWheel, c.ns.rpPieRing

  -- Initially untagged -> Enchanting, Cooking, Alchemy all carry plain /cast
  local mEnch, attrEnch = findArmedProfMacro(c, "enchanting")
  check(mEnch == "/cast Enchanting" and attrEnch == "/cast Enchanting",
    "untagged Enchanting armed as /cast Enchanting: " .. tostring(attrEnch))

  -- Live update: tag Enchanter (4) as enchanting -> T-pie updates IMMEDIATELY (no /reload!)
  C.setProfessionTag(4, "enchanting")
  mEnch, attrEnch = findArmedProfMacro(c, "enchanting")
  check(attrEnch == "/cast Enchanting\n/equipset [nocombat,resting] Enchanter",
    "live update after C.setProfessionTag: " .. tostring(attrEnch))

  -- Live update: tie Mystic Robes (30, index 3) to Enchanter -> T-pie updates IMMEDIATELY!
  C.tieLook(4, "Enchanter", 30)
  mEnch, attrEnch = findArmedProfMacro(c, "enchanting")
  check(attrEnch == "/cast Enchanting\n/equipset [nocombat,resting] Enchanter\n/click [nocombat,resting] FantasyForceLookBtn_3",
    "live update after C.tieLook: " .. tostring(attrEnch))

  -- Tag Chef (5) as cooking (no look) & Lakeside (3) as fishing + Angler Look (20)
  C.setProfessionTag(5, "cooking")
  C.setProfessionTag(3, "fishing")
  C.tieLook(3, "Lakeside", 20)

  local _, attrCook = findArmedProfMacro(c, "cooking")
  check(attrCook == "/cast Cooking\n/equipset [nocombat,resting] Chef",
    "Cooking armed with Chef set swap: " .. tostring(attrCook))

  local _, attrAlch = findArmedProfMacro(c, "alchemy")
  check(attrAlch == "/cast Alchemy", "untagged Alchemy stays plain /cast Alchemy: " .. tostring(attrAlch))

  local _, attrDis = findArmedProfMacro(c, "disenchant")
  check(attrDis == "/cast Disenchant", "Disenchant stays plain /cast Disenchant: " .. tostring(attrDis))

  local _, attrFish = findArmedProfMacro(c, "fishing")
  check(attrFish == nil or not tostring(attrFish):find("[nocombat,resting]", 1, true),
    "Fishing uses Fishing Mode flow, not town-only crafting macro: " .. tostring(attrFish))

  -- Tap-T / Icon Wheel mode: secure overlays carry the exact profTownMacro AND tooltips show "In town: equips ..."
  FakeGame.runSlash(c, "/rp")
  FakeGame.click(c, c.env.FantasyForceRpIcon, "LeftButton")
  tick(c, 0.4)
  local ps = sliceFor(c, "professions")
  ps._scripts.OnEnter(ps)
  tick(c, 0.7)

  local enchOverlay = c.env.FantasyForceRpCast_enchanting
  check(enchOverlay and enchOverlay:IsShown(), "Enchanting secure overlay shown in tap mode")
  check(enchOverlay:GetAttribute("*macrotext1") ==
    "/cast Enchanting\n/equipset [nocombat,resting] Enchanter\n/click [nocombat,resting] FantasyForceLookBtn_3",
    "Enchanting tap overlay macrotext: " .. tostring(enchOverlay:GetAttribute("*macrotext1")))

  local cookOverlay = c.env.FantasyForceRpCast_cooking
  check(cookOverlay and cookOverlay:IsShown(), "Cooking secure overlay shown in tap mode")
  check(cookOverlay:GetAttribute("*macrotext1") == "/cast Cooking\n/equipset [nocombat,resting] Chef",
    "Cooking tap overlay macrotext: " .. tostring(cookOverlay:GetAttribute("*macrotext1")))

  -- Tooltip cue on Enchanting (set + look)
  enchOverlay._scripts.OnEnter(enchOverlay)
  local okEnchTip, enchLines = hasTipLine(c, "In town: equips Enchanter + Mystic Robes")
  check(okEnchTip, "Enchanting tooltip shows set + look cue, got: " .. tostring(enchLines))

  -- Tooltip cue on Cooking (set only, no look)
  cookOverlay._scripts.OnEnter(cookOverlay)
  local okCookTip, cookLines = hasTipLine(c, "In town: equips Chef")
  check(okCookTip and not cookLines:find("In town: equips Chef +", 1, true),
    "Cooking tooltip shows set-only cue, got: " .. tostring(cookLines))

  -- Tooltip on untagged Alchemy: NO "In town: equips" line
  local alchOverlay = c.env.FantasyForceRpCast_alchemy
  check(alchOverlay and alchOverlay:IsShown(), "Alchemy secure overlay shown")
  alchOverlay._scripts.OnEnter(alchOverlay)
  local hasAlchCue = hasTipLine(c, "In town: equips")
  check(not hasAlchCue, "untagged Alchemy has no In town: equips cue")

  -- Tooltip on Disenchant: NO "In town: equips" line
  local disOverlay = c.env.FantasyForceRpCast_disenchant
  check(disOverlay and disOverlay:IsShown(), "Disenchant secure overlay shown")
  disOverlay._scripts.OnEnter(disOverlay)
  check(not hasTipLine(c, "In town: equips"), "Disenchant has no In town: equips cue")

  -- Live untag while wheel is open -> tooltip & overlay update cleanly!
  C.setProfessionTag(4, nil)
  tick(c, 0.1)
  local _, attrAfterClear = findArmedProfMacro(c, "enchanting")
  check(attrAfterClear == "/cast Enchanting", "clearing tag live-reverts Enchanting macro: " .. tostring(attrAfterClear))
  check(enchOverlay:GetAttribute("*macrotext1") == "/cast Enchanting",
    "open tap overlay also live-reverts: " .. tostring(enchOverlay:GetAttribute("*macrotext1")))

  W.close(true)
  tick(c, 0.3)

  -- In combat: tagging sets G.dirty without touching secure attributes; PLAYER_REGEN_ENABLED re-arms
  FakeGame.enterCombat(c)
  C.setProfessionTag(4, "enchanting")
  check(G.dirty == true, "in combat: live tag marks G.dirty for post-combat re-arm")
  assertClean(c, "section 3 in combat")
  FakeGame.leaveCombat(c)
  run(1)
  local _, attrPostCombat = findArmedProfMacro(c, "enchanting")
  check(attrPostCombat == "/cast Enchanting\n/equipset [nocombat,resting] Enchanter\n/click [nocombat,resting] FantasyForceLookBtn_3",
    "post-combat re-armed Enchanting macro: " .. tostring(attrPostCombat))

  assertClean(c, "section 3")
end

-- ============================================================================
-- 4. Combat State Recording & Non-Profession Set / Combat Look Restore
-- ============================================================================
do
  local c = mk()
  local C, ff, W, G, S = c.ns.char, c.ns.ff, c.ns.rpWheel, c.ns.rpPieRing, c.ns.rpPieSets

  -- Raid (0) has tied Look 10 (Battle Regalia, index 1).
  -- Fire (2) has NO explicitly tied Look!
  -- Enchanter (4) is tagged enchanting + tied Look 30 (Mystic Robes, index 3).
  C.tieLook(0, "Raid", 10)
  C.setProfessionTag(4, "enchanting")
  C.tieLook(4, "Enchanter", 30)

  -- Wearing Raid (0) + Look 10 on login -> combat state recorded
  check(c.env.FantasyForceCharDB.lastCombatSet == 0, "combat set recorded as Raid (0)")
  check(c.env.FantasyForceCharDB.lastCombatLook == 10, "combat look recorded as Battle Regalia (10)")

  -- Held-T flick to Professions -> Enchanting triggers G.preRelease -> records combat state before firing
  local CX, CY = 720, 430
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local ps = sliceFor(c, "professions")
  local r = math.sqrt(ps.spot.x ^ 2 + ps.spot.y ^ 2)
  FakeGame.moveCursor(c, CX + ps.spot.x * 0.5, CY + ps.spot.y * 0.5)
  tick(c, 1 / 60)
  FakeGame.moveCursor(c, CX + ps.spot.x * (r + 12) / r, CY + ps.spot.y * (r + 12) / r)
  tick(c, 0.4)
  local enchBtn
  for _, rb in ipairs(G.buttons or {}) do
    if rb.item and rb.item.opt and rb.item.opt.key == "enchanting" and rb.p > 0 then enchBtn = rb end
  end
  check(enchBtn ~= nil, "Enchanting button found in Professions ring")
  local rx, ry = G.ringCentre()
  FakeGame.moveCursor(c, rx + math.sin(enchBtn.angle) * 70, ry + math.cos(enchBtn.angle) * 70)
  tick(c, 0.1)
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
  -- Look click inside the profTownMacro ran securely (/click [nocombat,resting] FantasyForceLookBtn_3)!
  check(c.opts.outfit == 30, "held-T Enchanting swapped Look securely to Mystic Robes (30): " .. tostring(c.opts.outfit))

  -- Simulate WoW finishing the /equipset [nocombat,resting] Enchanter + outfit change events
  c.env.C_EquipmentSet.UseEquipmentSet(4)
  c.fire("TRANSMOG_DISPLAYED_OUTFIT_CHANGED")
  run(1)

  -- CRITICAL: lastCombatSet & lastCombatLook MUST NOT be overwritten with Enchanter (4) or Mystic Robes (30)!
  check(c.env.FantasyForceCharDB.lastCombatSet == 0,
    "lastCombatSet stayed Raid (0) after prof swap, got: " .. tostring(c.env.FantasyForceCharDB.lastCombatSet))
  check(c.env.FantasyForceCharDB.lastCombatLook == 10,
    "lastCombatLook stayed Battle Regalia (10) after prof swap, got: " .. tostring(c.env.FantasyForceCharDB.lastCombatLook))

  -- Case 4a: Restoring Raid (tied Look 10) EVEN WHEN activeOutfit() LAGS and still reports 10!
  c.opts.outfit = 10 -- simulate server-echo lag!
  local raidMacroLag = S.macroFor({ id = 0, name = "Raid" })
  check(raidMacroLag == "/equipset Raid\n/click FantasyForceLookBtn_1",
    "restoring Raid while wearing Enchanter forces Look click even on activeOutfit lag: " .. tostring(raidMacroLag))

  -- Case 4b: Restoring Fire (NO explicitly tied Look!) while wearing Enchanter + Look 30 -> restores lastCombatLook (10)!
  c.opts.outfit = 30
  local fireMacro = S.macroFor({ id = 2, name = "Fire" })
  check(fireMacro == "/equipset Fire\n/click FantasyForceLookBtn_1",
    "restoring untied Fire from Enchanter restores lastCombatLook (10): " .. tostring(fireMacro))

  -- Actually execute tap-T Sets overlay click on Fire -> equips Fire AND restores Battle Regalia (10)!
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
  local setsBtn
  for _, b in ipairs(W.slices or {}) do if b.sit and b.sit.sets then setsBtn = b end end
  check(setsBtn ~= nil, "Sets slice present")
  FakeGame.click(c, setsBtn, "LeftButton")
  tick(c, 0.5)
  local fireOverlay = c.env.FantasyForceRpSetBtn_2
  check(fireOverlay and fireOverlay:IsShown(), "Fire tap overlay shown")
  check(fireOverlay:GetAttribute("macrotext") == "/equipset Fire\n/click FantasyForceLookBtn_1",
    "Fire tap overlay armed with lastCombatLook restore: " .. tostring(fireOverlay:GetAttribute("macrotext")))
  FakeGame.click(c, fireOverlay, "LeftButton")
  tick(c, 0.4)
  check(c.env.GetInventoryItemID("player", 5) == 2011 and c.env.GetInventoryItemID("player", 16) == 2012,
    "Fire gear equipped cleanly")
  check(c.opts.outfit == 10, "lastCombatLook (10) restored cleanly when leaving Enchanting robes: " .. tostring(c.opts.outfit))
  check(c.env.FantasyForceCharDB.lastCombatSet == 2,
    "now wearing non-prof Fire -> lastCombatSet updated to Fire (2), got: " .. tostring(c.env.FantasyForceCharDB.lastCombatSet))

  -- Now that we are back in normal combat gear (Fire, untied), C.setMacro(fire) returns plain "/equipset Fire"
  check(C.setMacro({ id = 2, name = "Fire" }) == "/equipset Fire",
    "in normal combat gear, untied Fire macro stays plain /equipset Fire: " .. tostring(C.setMacro({ id = 2, name = "Fire" })))

  assertClean(c, "section 4")
end

-- ============================================================================
-- 5. Trade Ad In-Town Set & Look Auto-Swap (T-Pie 1-item, Sub-Nest & Picker)
-- ============================================================================
do
  local function seedRecipes(c, onlyEnch)
    local rec = c.db().characters and c.db().characters[c.name]
    if not rec then
      c.db().characters = c.db().characters or {}
      c.db().characters[c.name] = {}
      rec = c.db().characters[c.name]
    end
    if onlyEnch then
      rec.recipes = {
        Enchanting = { { id = 20034, name = "Enchant Weapon - Crusader" } },
      }
    else
      rec.recipes = {
        Enchanting = { { id = 20034, name = "Enchant Weapon - Crusader" } },
        Cooking = { { id = 18240, name = "Nightfin Soup" } },
        Alchemy = { { id = 17638, name = "Flask of the Titans" } },
      }
    end
  end

  -- 5a. Single-item Trade Ad wedge (Enchanting only, no Trade Ledger):
  --     armed with profTownSwapMacro, executes swap on BOTH held-flick & tap-mode overlay click AND posts ad cleanly!
  local c1 = mk({
    known = { Enchanting = true, Disenchant = true, Fishing = true },
  })
  c1.ns.tradeLedger = nil
  c1.tradeChannel = 2
  seedRecipes(c1, true)
  local C1, W1, G1 = c1.ns.char, c1.ns.rpWheel, c1.ns.rpPieRing
  C1.setProfessionTag(4, "enchanting")
  C1.tieLook(4, "Enchanter", 30) -- Mystic Robes (index 3)

  local wantSwap = "/equipset [nocombat,resting] Enchanter\n/click [nocombat,resting] FantasyForceLookBtn_3"
  local mTrade, attrTrade = findArmedProfMacro(c1, "trade")
  check(mTrade == wantSwap and attrTrade == wantSwap,
    "1-item Trade wedge armed with profTownSwapMacro: " .. tostring(attrTrade))

  -- Held-T flick release on 1-item Trade wedge -> swaps Look + equips set AND posts Trade Ad!
  local CX, CY = 720, 430
  FakeGame.moveCursor(c1, CX, CY)
  FakeGame.keyDown(c1, "T")
  tick(c1, 0.3)
  local ps1 = sliceFor(c1, "professions")
  local r1 = math.sqrt(ps1.spot.x ^ 2 + ps1.spot.y ^ 2)
  FakeGame.moveCursor(c1, CX + ps1.spot.x * 0.5, CY + ps1.spot.y * 0.5)
  tick(c1, 1 / 60)
  FakeGame.moveCursor(c1, CX + ps1.spot.x * (r1 + 12) / r1, CY + ps1.spot.y * (r1 + 12) / r1)
  tick(c1, 0.4)
  local tradeHeldBtn
  for _, rb in ipairs(G1.buttons or {}) do
    if rb.item and rb.item.opt and rb.item.opt.key == "trade" and rb.p > 0 then tradeHeldBtn = rb end
  end
  check(tradeHeldBtn ~= nil, "1-item Trade button found in held Professions ring")
  local rx1, ry1 = G1.ringCentre()
  FakeGame.moveCursor(c1, rx1 + math.sin(tradeHeldBtn.angle) * 70, ry1 + math.cos(tradeHeldBtn.angle) * 70)
  tick(c1, 0.1)
  local saidBefore1 = #(c1.said or {})
  c1.opts.outfit = 10
  FakeGame.keyUp(c1, "T")
  tick(c1, 0.3)
  check(c1.opts.outfit == 30, "1-item Trade held-flick swapped Look to Mystic Robes (30): " .. tostring(c1.opts.outfit))
  check(#(c1.said or {}) == saidBefore1 + 1 and c1.said[#c1.said].chatType == "CHANNEL" and c1.said[#c1.said].target == 2,
    "1-item Trade held-flick posted ad to Trade (/2)")
  check(c1.env.FantasyForceCharDB.lastCombatSet == 0 and c1.env.FantasyForceCharDB.lastCombatLook == 10,
    "1-item Trade held-flick preserved combat state")

  -- Tap-mode overlay click on 1-item Trade wedge (FantasyForceRpCast_trade)
  c1.opts.outfit = 10
  FakeGame.moveCursor(c1, CX, CY)
  FakeGame.keyDown(c1, "T")
  FakeGame.keyUp(c1, "T")
  tick(c1, 0.4)
  sliceFor(c1, "professions")._scripts.OnEnter(sliceFor(c1, "professions"))
  tick(c1, 0.7)
  local tradeOverlay = c1.env.FantasyForceRpCast_trade
  check(tradeOverlay and tradeOverlay:IsShown(), "1-item Trade secure overlay FantasyForceRpCast_trade shown")
  check(tradeOverlay:GetAttribute("*macrotext1") == wantSwap,
    "1-item Trade overlay carries profTownSwapMacro: " .. tostring(tradeOverlay:GetAttribute("*macrotext1")))
  tradeOverlay._scripts.OnEnter(tradeOverlay)
  local okTip1, tipLines1 = hasTipLine(c1, "In town: equips Enchanter + Mystic Robes")
  check(okTip1, "1-item Trade tooltip shows linked set + look: " .. tostring(tipLines1))
  local saidBefore1b = #(c1.said or {})
  FakeGame.click(c1, tradeOverlay, "LeftButton")
  tick(c1, 0.3)
  check(c1.opts.outfit == 30, "1-item Trade tap overlay swapped Look to Mystic Robes (30)")
  check(#(c1.said or {}) == saidBefore1b + 1 and c1.said[#c1.said].chatType == "CHANNEL",
    "1-item Trade tap overlay posted ad to Trade (/2)")
  check(not W1.shown(), "1-item Trade tap overlay closed wheel cleanly")
  assertClean(c1, "section 5a")

  -- 5b. 2nd-level Trade Ad sub-nest + Trade Ad Picker secure Post button:
  local c2 = mk({
    known = { ["Conjure Water"] = true, Enchanting = true, Cooking = true, Alchemy = true, Fishing = true },
  })
  c2.ns.tradeLedger = nil
  c2.tradeChannel = 2
  seedRecipes(c2)
  local C2, W2, G2, TA2 = c2.ns.char, c2.ns.rpWheel, c2.ns.rpPieRing, c2.ns.rpTradeAd
  C2.setProfessionTag(4, "enchanting")
  C2.tieLook(4, "Enchanter", 30) -- Mystic Robes (index 3)
  C2.setProfessionTag(5, "cooking") -- Chef (set-only, no look)

  -- Tap-mode -> Professions -> Trade -> sub-nest overlays:
  -- Enchanting Ad has set+Look overlay, Cooking Ad has set-only overlay, Water & Portals & untagged Alchemy have NO overlay
  FakeGame.moveCursor(c2, CX, CY)
  FakeGame.keyDown(c2, "T")
  FakeGame.keyUp(c2, "T")
  tick(c2, 0.4)
  sliceFor(c2, "professions")._scripts.OnEnter(sliceFor(c2, "professions"))
  tick(c2, 0.6)
  local tradeParent
  for _, rb in ipairs(G2.buttons or {}) do
    if rb.item and rb.item.opt and rb.item.opt.key == "trade" and rb.p > 0 then tradeParent = rb end
  end
  check(tradeParent ~= nil, "Trade parent button present")
  tradeParent._scripts.OnEnter(tradeParent)
  tick(c2, 0.7)

  local enchAdOv = c2.env.FantasyForceRpCast_tradead_enchanting
  local cookAdOv = c2.env.FantasyForceRpCast_tradead_cooking
  local alchAdOv = c2.env.FantasyForceRpCast_tradead_alchemy
  local mageAdOv = c2.env.FantasyForceRpCast_tradead_mage
  check(enchAdOv and enchAdOv:IsShown() and enchAdOv:GetAttribute("*macrotext1") == wantSwap,
    "Enchanting Ad sub-nest overlay carries set+Look swap macro: " .. tostring(enchAdOv and enchAdOv:GetAttribute("*macrotext1")))
  check(cookAdOv and cookAdOv:IsShown() and cookAdOv:GetAttribute("*macrotext1") == "/equipset [nocombat,resting] Chef",
    "Cooking Ad sub-nest overlay carries set-only swap macro: " .. tostring(cookAdOv and cookAdOv:GetAttribute("*macrotext1")))
  check(not (alchAdOv and alchAdOv:IsShown()), "Untagged Alchemy Ad has no secure swap overlay")
  check(not (mageAdOv and mageAdOv:IsShown()), "Mage Services Ad has no secure swap overlay")

  -- Tooltip checks on sub-nest wedges
  enchAdOv._scripts.OnEnter(enchAdOv)
  check(hasTipLine(c2, "In town: equips Enchanter + Mystic Robes"), "Enchanting Ad tooltip shows set + look")
  cookAdOv._scripts.OnEnter(cookAdOv)
  local okCookAdTip, cookAdTip = hasTipLine(c2, "In town: equips Chef")
  check(okCookAdTip and not cookAdTip:find("In town: equips Chef +", 1, true), "Cooking Ad tooltip shows set-only")

  -- Clicking Enchanting Ad tap overlay swaps Look AND posts ad!
  c2.opts.outfit = 10
  local saidBefore2 = #(c2.said or {})
  FakeGame.click(c2, enchAdOv, "LeftButton")
  tick(c2, 0.3)
  check(c2.opts.outfit == 30, "Enchanting Ad sub-nest tap overlay swapped Look to 30")
  check(#(c2.said or {}) == saidBefore2 + 1 and c2.said[#c2.said].chatType == "CHANNEL",
    "Enchanting Ad sub-nest tap overlay posted ad to Trade (/2)")
  check(not W2.shown(), "Enchanting Ad sub-nest tap overlay closed wheel")

  -- Held-T flick into 2nd-level Trade sub-nest -> Enchanting Ad -> swaps Look AND posts ad!
  c2.opts.outfit = 10
  FakeGame.moveCursor(c2, CX, CY)
  FakeGame.keyDown(c2, "T")
  tick(c2, 0.3)
  local ps2 = sliceFor(c2, "professions")
  local r2 = math.sqrt(ps2.spot.x ^ 2 + ps2.spot.y ^ 2)
  FakeGame.moveCursor(c2, CX + ps2.spot.x * 0.5, CY + ps2.spot.y * 0.5)
  tick(c2, 1 / 60)
  FakeGame.moveCursor(c2, CX + ps2.spot.x * (r2 + 12) / r2, CY + ps2.spot.y * (r2 + 12) / r2)
  tick(c2, 0.4)
  local tpHeld
  for _, rb in ipairs(G2.buttons or {}) do
    if rb.item and rb.item.opt and rb.item.opt.key == "trade" and rb.p > 0 then tpHeld = rb end
  end
  local rx2, ry2 = G2.ringCentre()
  local tl, tb, tw, th = FakeGame.rect(c2, tpHeld)
  local tx2, ty2 = tl + tw / 2, tb + th / 2
  local dx2, dy2 = tx2 - rx2, ty2 - ry2
  local d2 = math.sqrt(dx2 * dx2 + dy2 * dy2)
  FakeGame.moveCursor(c2, tx2 + dx2 / d2 * 38, ty2 + dy2 / d2 * 38)
  tick(c2, 0.35)
  local enchSubHeld
  for _, sb in ipairs(G2.subButtons or {}) do
    if sb.item and sb.item.key == "tradead_enchanting" and sb.p > 0 then enchSubHeld = sb end
  end
  check(enchSubHeld ~= nil, "Enchanting Ad sub-button present in held Trade sub-nest")
  local sl, sb2, sw, sh = FakeGame.rect(c2, enchSubHeld)
  FakeGame.moveCursor(c2, sl + sw / 2, sb2 + sh / 2)
  tick(c2, 0.1)
  local saidBefore2b = #(c2.said or {})
  FakeGame.keyUp(c2, "T")
  tick(c2, 0.3)
  check(c2.opts.outfit == 30, "Enchanting Ad held sub-nest flick swapped Look to 30")
  check(#(c2.said or {}) == saidBefore2b + 1 and c2.said[#c2.said].chatType == "CHANNEL",
    "Enchanting Ad held sub-nest flick posted ad to Trade (/2)")

  -- Trade Ad Picker Post button (SecureActionButtonTemplate):
  -- Armed for tagged profs (Enchanting, Cooking), cleared ("") for Mage Services & untagged Alchemy,
  -- live-updates on tag changes & deferred post-combat re-arm!
  TA2.openPicker("Enchanting")
  local pBtn = TA2.picker.postBtn
  check(rawget(pBtn, "_secure") == true, "Picker postBtn is a SecureActionButtonTemplate")
  check(pBtn:GetAttribute("type") == "macro" and pBtn:GetAttribute("macrotext") == wantSwap,
    "Picker postBtn armed with Enchanting town-swap macro: " .. tostring(pBtn:GetAttribute("macrotext")))
  c2.opts.outfit = 10
  local saidBeforePick = #(c2.said or {})
  FakeGame.click(c2, pBtn, "LeftButton")
  check(c2.opts.outfit == 30, "Clicking Picker postBtn in town swapped Look to Mystic Robes (30)")
  check(#(c2.said or {}) == saidBeforePick + 1 and c2.said[#c2.said].chatType == "CHANNEL",
    "Clicking Picker postBtn posted ad to Trade (/2)")

  TA2.selectProf("Cooking")
  check(pBtn:GetAttribute("macrotext") == "/equipset [nocombat,resting] Chef",
    "Picker postBtn updates to Cooking set-only swap macro: " .. tostring(pBtn:GetAttribute("macrotext")))
  TA2.selectProf("Mage Services")
  check(pBtn:GetAttribute("macrotext") == "",
    "Picker postBtn clears macrotext for Mage Services: " .. tostring(pBtn:GetAttribute("macrotext")))
  TA2.selectProf("Alchemy")
  check(pBtn:GetAttribute("macrotext") == "",
    "Picker postBtn clears macrotext for untagged Alchemy: " .. tostring(pBtn:GetAttribute("macrotext")))

  -- Combat-safe deferred re-arm on PLAYER_REGEN_ENABLED
  FakeGame.enterCombat(c2)
  TA2.selectProf("Enchanting")
  check(TA2.postBtnDirty == true, "Selecting prof in combat marks TA.postBtnDirty without touching secure attr")
  assertClean(c2, "section 5b in combat")
  FakeGame.leaveCombat(c2)
  run(1)
  check(pBtn:GetAttribute("macrotext") == wantSwap,
    "PLAYER_REGEN_ENABLED re-arms Picker postBtn: " .. tostring(pBtn:GetAttribute("macrotext")))
  TA2.picker.frame:Hide()

  assertClean(c2, "section 5b")
end

print("prof-town-swap: all checks passed")
