-- Regression & TDD suite for 3 WoW Forever FantasyForce Professions & Pie Menu UX fixes:
--   1. RP Pie Menu opens custom profession panels while dead (held-flick AND tap-click + live death/resurrect events + Level-0 Professions slice).
--   2. Profession panels (ProfStudio, CookingUI, FirstAidUI) show cached recipes + live bag counts while dead
--      (from FantasyForceCharDB.profRecipeCache primary AND FantasyForceDB.characters[me].recipes zero-setup fallback),
--      disable crafting safely, update counts on BAG_UPDATE_DELAYED, patch on GET_ITEM_INFO_RECEIVED, and avoid
--      duplicated empty-state copy when no recipes are cached.
--   3. Search negates ALL filters (and workbench tabs) ONLY while searching, and snaps right back to your saved
--      filter/tab when cleared, across ProfStudio, CookingUI, and FirstAidUI.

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
local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function check(cond, msg) if not cond then error(msg, 2) end end
local function shown(f) return f and f:IsShown() and true or false end

local ITEMS = {
  -- Enchanting mats
  [16204] = { name = "Illusion Dust", quality = 1, icon = "Interface\\Icons\\INV_Enchant_DustIllusion", stack = 20 },
  [16203] = { name = "Greater Eternal Essence", quality = 2, icon = "Interface\\Icons\\INV_Enchant_EssenceEternalLarge", stack = 10 },
  [14344] = { name = "Large Brilliant Shard", quality = 3, icon = "Interface\\Icons\\INV_Enchant_ShardBrilliantLarge", stack = 20 },
  -- Alchemy mats & outputs
  [13468] = { name = "Black Lotus", quality = 2, icon = "Interface\\Icons\\INV_Misc_Herb_BlackLotus", stack = 20 },
  [13463] = { name = "Dreamfoil", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_Dreamfoil", stack = 20 },
  [13465] = { name = "Mountain Silversage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_MountainSilverSage", stack = 20 },
  [3821]  = { name = "Goldthorn", quality = 1, icon = "Interface\\Icons\\INV_Misc_Herb_15", stack = 20 },
  [13512] = { name = "Flask of Supreme Power", quality = 1, icon = "Interface\\Icons\\INV_Potion_41", stack = 5 },
  [13452] = { name = "Elixir of the Mongoose", quality = 1, icon = "Interface\\Icons\\INV_Potion_32", stack = 5 },
  [3829]  = { name = "Frost Oil", quality = 1, icon = "Interface\\Icons\\INV_Potion_20", stack = 5 },
  -- Cooking mats & outputs
  [13759] = { name = "Raw Nightfin Snapper", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_23", stack = 20 },
  [159]   = { name = "Refreshing Spring Water", quality = 1, icon = "Interface\\Icons\\INV_Drink_07", stack = 20 },
  [13931] = { name = "Nightfin Soup", quality = 1, icon = "Interface\\Icons\\INV_Drink_17", stack = 20 },
  [2673]  = { name = "Coyote Meat", quality = 1, icon = "Interface\\Icons\\INV_Misc_Food_14", stack = 20 },
  [2680]  = { name = "Spiced Wolf Meat", quality = 1, icon = "Interface\\Icons\\INV_Misc_Food_65", stack = 20 },
  [4470]  = { name = "Simple Wood", quality = 1, icon = "Interface\\Icons\\INV_TradeskillItem_01", stack = 20 },
  [4471]  = { name = "Flint and Tinder", quality = 1, icon = "Interface\\Icons\\INV_Stone_11", stack = 20 },
  -- First Aid mats & outputs
  [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01", stack = 20 },
  [14530] = { name = "Heavy Runecloth Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_12", stack = 20 },
  [1475]  = { name = "Small Venom Sac", quality = 1, icon = "Interface\\Icons\\INV_Misc_Organ_01", stack = 20 },
  [6452]  = { name = "Anti-Venom", quality = 1, icon = "Interface\\Icons\\INV_Misc_Slime_01", stack = 20 },
  -- Late-arriving item (starts missing from ITEMS until added)
  [99911] = nil,
}

local function mk(opts)
  local o = {
    name = "Vexa",
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "jovial" } },
    items = ITEMS,
    hardware = true,
    bindingsXml = BINDINGS_XML,
    now = function() return now end,
    time = function() return now end,
    after = after,
    resting = true,
    modernTradeSkill = false,
    roster = function() return { { name = "Vexa", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
  for k, v in pairs(opts or {}) do o[k] = v end
  local c = FakeGame.newClient(o)
  c.fire("PLAYER_LOGIN")
  run(0.5)
  return c
end

local function isBtnEnabled(btn)
  if not btn then return false end
  if btn._ffBtnEn == false then return false end
  if btn._ffBtnSkin and btn._ffBtnSkin.enabled == false then return false end
  if type(btn.IsEnabled) == "function" then
    local ok, en = pcall(btn.IsEnabled, btn)
    if ok and en == false then return false end
  end
  return true
end

local function pillIsActive(btn, activeStyle)
  if not (btn and btn._ffBtnSkin) then return false end
  return btn._ffBtnSkin.style == activeStyle
end

local function hasNoFunctionsOrFrames(tbl, path)
  path = path or "root"
  for k, v in pairs(tbl) do
    local t = type(v)
    check(t ~= "function", "SavedVariables must not contain function at " .. path .. "." .. tostring(k))
    check(k ~= "_searchKey", "SavedVariables must not contain _searchKey at " .. path)
    if t == "table" then
      check(v.GetObjectType == nil and v.SetPoint == nil, "SavedVariables must not contain frame at " .. path .. "." .. tostring(k))
      hasNoFunctionsOrFrames(v, path .. "." .. tostring(k))
    end
  end
end

local function clean(c, what)
  check(#FakeGame.tainted(c) == 0, what .. ": zero taint: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#c.blocked == 0, what .. ": zero blocked: " .. table.concat(c.blocked, "; "))
  check(#c.errors == 0, what .. ": zero errors: " .. table.concat(c.errors, "; "))
  for _, nm in ipairs(c.env.UISpecialFrames or {}) do
    check(nm == "FantasyForceRpMenu", what .. ": unexpected UISpecialFrames entry: " .. tostring(nm))
  end
end

-- ============================================================================
-- FIX 1: RP Pie Menu opens professions while dead (held-flick AND tap-click)
-- ============================================================================
do
  local dead = false
  local c = mk({
    known = {
      ["Arcane Intellect"] = true,
      Enchanting = true, Disenchant = true, Alchemy = true,
      Cooking = true, ["First Aid"] = true, Fishing = true,
    },
    skills = {
      { name = "Professions", header = true },
      { name = "Enchanting", rank = 300, max = 300 },
      { name = "Alchemy", rank = 300, max = 300 },
      { name = "Secondary Skills", header = true },
      { name = "Cooking", rank = 275, max = 300 },
      { name = "First Aid", rank = 300, max = 300 },
    },
  })
  c.env.UnitIsDeadOrGhost = function() return dead end

  local G, W, P, A = c.ns.rpPieRing, c.ns.rpWheel, c.ns.rpPie, c.ns.rpActions
  local PS, COOK, FA, O = c.ns.profStudio, c.ns.cookingUI, c.ns.firstAidUI, c.ns.profOverview
  local CX, CY = 720, 430

  local function sliceFor(key)
    for _, b in ipairs(W.slices or {}) do
      if b.sit and b.p > 0 and b.sit.key == key then return b end
    end
    error("no slice " .. tostring(key), 2)
  end
  local function ringButtonsOut()
    local out = {}
    for _, rb in ipairs(G.buttons or {}) do if rb.item and rb.p > 0 then out[#out + 1] = rb end end
    return out
  end
  local function flickOpenProf()
    FakeGame.moveCursor(c, CX, CY)
    FakeGame.keyDown(c, "T")
    tick(c, 0.3)
    local b = sliceFor("professions")
    local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
    FakeGame.moveCursor(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
    tick(c, 1 / 60)
    FakeGame.moveCursor(c, CX + b.spot.x * (r + 12) / r, CY + b.spot.y * (r + 12) / r)
    tick(c, 0.5)
    return b
  end
  local function flickProf(key)
    flickOpenProf()
    local rb
    for _, x in ipairs(ringButtonsOut()) do if x.item.opt and x.item.opt.key == key then rb = x end end
    check(rb, "flickProf: found " .. key .. " on Professions ring")
    local rx, ry = G.ringCentre()
    FakeGame.moveCursor(c, rx + math.sin(rb.angle) * 70, ry + math.cos(rb.angle) * 70)
    tick(c, 0.1)
    FakeGame.keyUp(c, "T")
    tick(c, 0.3)
  end

  -- 1a. Die and fire PLAYER_DEAD: armed Professions ring clears /cast macros automatically (no /reload)
  dead = true
  c.fire("PLAYER_DEAD")
  run(0.1)

  local profRingIdx, profRing
  for r, ring in ipairs(G.armed or {}) do
    if ring.sit and ring.sit.key == "professions" then profRingIdx, profRing = r, ring break end
  end
  check(profRing, "Professions ring is armed")
  for j, item in ipairs(profRing.items) do
    if item.opt and c.ns.btnSkin.hasProfWindow(item.opt.key) then
      check(item.macro == nil, "dead armed item.macro must be nil for " .. item.opt.key .. ", got " .. tostring(item.macro))
      check(P.button:GetAttribute("ff-r" .. profRingIdx .. "m" .. j) == nil,
        "dead armed ff-r<r>m<j> must be nil for " .. item.opt.key)
    end
  end

  -- 1b. Held-flick while dead opens Enchanting, Cooking, First Aid, Alchemy with ZERO /cast
  local casts0 = #(c.casts or {})
  flickProf("enchanting")
  check(not W.shown(), "dead held-flick enchanting closes pie")
  check(PS.isOpen("enchanting"), "dead held-flick enchanting opens Enchanter's Sanctum")
  check(#(c.casts or {}) == casts0, "dead held-flick enchanting executes zero /cast")
  PS.close("enchanting", true)

  flickProf("cooking")
  check(COOK.isOpen(), "dead held-flick cooking opens Hearth & Kettle")
  check(#(c.casts or {}) == casts0, "dead held-flick cooking executes zero /cast")
  COOK.close(true)

  flickProf("firstaid")
  check(FA.isOpen(), "dead held-flick firstaid opens Field Medic's Satchel")
  check(#(c.casts or {}) == casts0, "dead held-flick firstaid executes zero /cast")
  FA.close(true)

  flickProf("alchemy")
  check(PS.isOpen("alchemy"), "dead held-flick alchemy opens Alchemist's Apothecary")
  check(#(c.casts or {}) == casts0, "dead held-flick alchemy executes zero /cast")
  PS.close("alchemy", true)

  -- 1c. Held-flick release on Level-0 Professions parent slice while dead opens All Professions Overview
  local profSlice = flickOpenProf()
  local sx, sy = profSlice:GetCenter()
  FakeGame.moveCursor(c, sx, sy)
  tick(c, 0.1)
  FakeGame.keyUp(c, "T")
  tick(c, 0.3)
  check(O.isOpen(), "dead held-flick release on Professions parent slice opens Overview")
  check(#(c.casts or {}) == casts0, "dead parent slice flick executes zero /cast")
  O.close()

  -- 1d. Tap-click mode while dead: NO secure overlay laid over custom-window professions; left-click opens panel, right-click opens RP picker
  if not (c.env.FantasyForceRpIcon and c.env.FantasyForceRpIcon:IsVisible()) then FakeGame.runSlash(c, "/rp") end
  FakeGame.click(c, c.env.FantasyForceRpIcon, "LeftButton")
  tick(c, 0.4)
  local ps = sliceFor("professions")
  ps._scripts.OnEnter(ps)
  tick(c, 0.7)

  for _, k in ipairs({ "enchanting", "alchemy", "cooking", "firstaid" }) do
    local ov = c.env["FantasyForceRpCast_" .. k]
    check(not shown(ov), "dead tap mode must NOT show secure /cast overlay for " .. k)
  end

  local enchRb
  for _, rb in ipairs(ringButtonsOut()) do
    if rb.opt and rb.opt.key == "enchanting" then enchRb = rb break end
  end
  check(enchRb, "enchanting ring button present in tap mode")

  -- Right-click still opens RP line picker while dead
  FakeGame.click(c, enchRb, "RightButton")
  tick(c, 0.1)
  check(c.ns.rp.menu and c.ns.rp.menu:IsShown(), "dead tap right-click still opens RP line picker")
  check(not PS.isOpen("enchanting"), "dead tap right-click does not open Enchanting panel")
  if c.ns.rp.menu and c.ns.rp.menu.Hide then c.ns.rp.menu:Hide() end

  -- Left-click opens Enchanting directly with zero /cast
  FakeGame.click(c, enchRb, "LeftButton")
  tick(c, 0.2)
  check(not W.shown(), "dead tap left-click enchanting closes pie")
  check(PS.isOpen("enchanting"), "dead tap left-click enchanting opens Enchanter's Sanctum")
  check(#(c.casts or {}) == casts0, "dead tap left-click enchanting executes zero /cast")
  PS.close("enchanting", true)

  -- Tap-click Level-0 Professions parent slice while dead opens Overview
  FakeGame.click(c, c.env.FantasyForceRpIcon, "LeftButton")
  tick(c, 0.4)
  FakeGame.click(c, sliceFor("professions"), "LeftButton")
  tick(c, 0.2)
  check(O.isOpen(), "dead tap left-click Professions parent slice opens Overview")
  check(#(c.casts or {}) == casts0, "dead tap parent slice executes zero /cast")
  O.close()

  -- 1e. Live preRelease safety: armed while alive, die BEFORE PLAYER_DEAD fires -> preRelease still suppresses /cast and opens browse!
  dead = false
  c.fire("PLAYER_ALIVE")
  c.fire("PLAYER_UNGHOST")
  run(0.1)
  -- Verify alive re-arm restored /cast macros automatically
  for r, ring in ipairs(G.armed or {}) do
    if ring.sit and ring.sit.key == "professions" then profRingIdx, profRing = r, ring break end
  end
  local sawEnchMacro = false
  for j, item in ipairs(profRing.items) do
    if item.opt and item.opt.key == "enchanting" then
      sawEnchMacro = type(item.macro) == "string" and item.macro:find("/cast", 1, true) ~= nil
      check(P.button:GetAttribute("ff-r" .. profRingIdx .. "m" .. j) == item.macro, "alive re-arm sets ff-r<r>m<j>")
    end
  end
  check(sawEnchMacro, "PLAYER_ALIVE/PLAYER_UNGHOST re-armed Enchanting /cast macro automatically")

  -- Now turn dead WITHOUT firing PLAYER_DEAD yet, and flick enchanting
  dead = true
  casts0 = #(c.casts or {})
  flickProf("enchanting")
  check(PS.isOpen("enchanting"), "preRelease live dead check opens Enchanting even before PLAYER_DEAD fired")
  check(#(c.casts or {}) == casts0, "preRelease live dead check clears ff-r<r>m<j> so zero /cast runs")
  PS.close("enchanting", true)

  -- And vice versa: armed while dead, resurrect WITHOUT firing PLAYER_ALIVE yet -> preRelease restores /cast macro!
  c.fire("PLAYER_DEAD")
  run(0.1)
  dead = false
  casts0 = #(c.casts or {})
  flickProf("enchanting")
  check(#(c.casts or {}) > casts0 and c.casts[#c.casts].spell == "Enchanting",
    "preRelease live alive check restores /cast Enchanting even before PLAYER_ALIVE fired")

  -- 1f. Rogue Poisons while dead via held-flick
  local rogue = mk({
    name = "Shadowvex",
    class = "ROGUE",
    known = { Poisons = true, Cooking = true },
    skills = { { name = "Professions", header = true }, { name = "Poisons", rank = 300, max = 300 } },
  })
  rogue.env.UnitIsDeadOrGhost = function() return true end
  rogue.fire("PLAYER_DEAD")
  run(0.1)
  local rCasts0 = #(rogue.casts or {})
  FakeGame.moveCursor(rogue, CX, CY)
  FakeGame.keyDown(rogue, "T")
  tick(rogue, 0.3)
  local rProfSlice
  for _, b in ipairs(rogue.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 and b.sit.key == "professions" then rProfSlice = b break end end
  check(rProfSlice, "rogue has Professions slice")
  local rr = math.sqrt(rProfSlice.spot.x ^ 2 + rProfSlice.spot.y ^ 2)
  FakeGame.moveCursor(rogue, CX + rProfSlice.spot.x * 0.5, CY + rProfSlice.spot.y * 0.5)
  tick(rogue, 1 / 60)
  FakeGame.moveCursor(rogue, CX + rProfSlice.spot.x * (rr + 12) / rr, CY + rProfSlice.spot.y * (rr + 12) / rr)
  tick(rogue, 0.5)
  local poisRb
  for _, rb in ipairs(rogue.ns.rpPieRing.buttons or {}) do if rb.item and rb.p > 0 and rb.item.opt and rb.item.opt.key == "poisons" then poisRb = rb break end end
  check(poisRb, "rogue Professions ring has Poisons")
  local prx, pry = rogue.ns.rpPieRing.ringCentre()
  FakeGame.moveCursor(rogue, prx + math.sin(poisRb.angle) * 70, pry + math.cos(poisRb.angle) * 70)
  tick(rogue, 0.1)
  FakeGame.keyUp(rogue, "T")
  tick(rogue, 0.3)
  check(rogue.ns.profStudio.isOpen("poisons"), "dead rogue held-flick Poisons opens Poisons studio")
  check(#(rogue.casts or {}) == rCasts0, "dead rogue Poisons executes zero /cast")
  clean(c, "fix 1 pie dead")
  clean(rogue, "fix 1 rogue poisons dead")
end

-- ============================================================================
-- FIX 2: Profession panels show cached recipes + live bag counts while dead
-- ============================================================================
do
  -- 2a. Primary cache (FantasyForceCharDB.profRecipeCache) across ProfStudio (Enchanting + Alchemy), CookingUI, FirstAidUI
  local dead = false
  local bagCounts = {
    [16204] = 8,  -- Illusion Dust
    [16203] = 2,  -- Greater Eternal Essence
    [14344] = 1,  -- Large Brilliant Shard
    [13468] = 2,  -- Black Lotus
    [13463] = 8,  -- Dreamfoil
    [13465] = 4,  -- Mountain Silversage
    [13759] = 3,  -- Raw Nightfin Snapper
    [159]   = 5,  -- Refreshing Spring Water
    [4470]  = 2,  -- Simple Wood
    [4471]  = 2,  -- Flint and Tinder
    [14047] = 6,  -- Runecloth
  }
  local function buildBags()
    local slotList = {}
    for id, cnt in pairs(bagCounts) do
      if cnt > 0 then slotList[#slotList + 1] = { id = id, count = cnt } end
    end
    return { [0] = slotList }
  end

  local c = mk({
    known = { Enchanting = true, Alchemy = true, Cooking = true, ["First Aid"] = true },
    bags = buildBags(),
    skills = {
      { name = "Professions", header = true },
      { name = "Enchanting", rank = 300, max = 300 },
      { name = "Alchemy", rank = 300, max = 300 },
      { name = "Secondary Skills", header = true },
      { name = "Cooking", rank = 280, max = 300 },
      { name = "First Aid", rank = 300, max = 300 },
    },
  })
  c.env.UnitIsDeadOrGhost = function() return dead end

  local PS, COOK, FA, BS = c.ns.profStudio, c.ns.cookingUI, c.ns.firstAidUI, c.ns.btnSkin

  -- Open live Enchanting (Craft API) -> caches into FantasyForceCharDB.profRecipeCache.enchanting
  local enchCraft = {
    prof = "Enchanting", skill = 300, max = 300,
    list = {
      {
        id = 20034, name = "Enchant Weapon - Revelation", skillType = "optimal",
        tools = { { "Runed Arcanite Rod", true } },
        reagents = {
          { id = 16204, count = 4 },
          { id = 16203, count = 2 },
        },
      },
      {
        id = 20026, name = "Enchant Chest - Greater Stats", skillType = "medium",
        tools = { { "Runed Arcanite Rod", true } },
        reagents = {
          { id = 16204, count = 15 },
          { id = 14344, count = 4 },
        },
      },
    },
  }
  c.openCraft(enchCraft)
  run(0.2)
  check(PS.isOpen("enchanting"), "live Enchanting opens")
  local cache = c.env.FantasyForceCharDB.profRecipeCache
  check(type(cache) == "table" and type(cache.enchanting) == "table" and #cache.enchanting.recipes == 2,
    "live Enchanting scan populates FantasyForceCharDB.profRecipeCache.enchanting")
  hasNoFunctionsOrFrames(cache.enchanting, "profRecipeCache.enchanting")

  -- Linked tradeskill must NOT overwrite player's own cache
  c.env.IsTradeSkillLinked = function() return true end
  BS.saveProfCache("enchanting", { { name = "Someone Else Recipe", reagents = {} } }, 300, 300)
  check(#cache.enchanting.recipes == 2 and cache.enchanting.recipes[1].name ~= "Someone Else Recipe",
    "linked tradeskill must NEVER overwrite profRecipeCache")
  c.env.IsTradeSkillLinked = nil

  -- Close Enchanting
  c.closeCraft()
  run(0.1)

  -- Open live Cooking -> caches into profRecipeCache.cooking
  c.openTradeSkill({
    prof = "Cooking", skill = 280, max = 300,
    list = {
      {
        id = 18244, name = "Nightfin Soup", item = 13931, diff = "medium", skillType = "medium",
        tools = { { "Cooking Fire", false } },
        reagents = { { id = 13759, count = 1 }, { id = 159, count = 1 } },
      },
      {
        id = 2538, name = "Spiced Wolf Meat", item = 2680, diff = "trivial", skillType = "trivial",
        reagents = { { id = 2673, count = 1 } },
      },
    },
  })
  run(0.2)
  check(COOK.isOpen(), "live Cooking opens")
  check(type(cache.cooking) == "table" and #cache.cooking.recipes == 2, "live Cooking populates profRecipeCache.cooking")
  hasNoFunctionsOrFrames(cache.cooking, "profRecipeCache.cooking")
  c.closeTradeSkill()
  run(0.1)

  -- Open live First Aid -> caches into profRecipeCache.firstaid
  c.openTradeSkill({
    prof = "First Aid", skill = 300, max = 300,
    list = {
      {
        id = 18630, name = "Heavy Runecloth Bandage", item = 14530, skillType = "trivial",
        reagents = { { id = 14047, count = 2 } },
      },
      {
        id = 7934, name = "Anti-Venom", item = 6452, skillType = "trivial",
        reagents = { { id = 1475, count = 1 } },
      },
    },
  })
  run(0.2)
  check(FA.isOpen(), "live First Aid opens")
  check(type(cache.firstaid) == "table" and #cache.firstaid.recipes == 2, "live First Aid populates profRecipeCache.firstaid")
  hasNoFunctionsOrFrames(cache.firstaid, "profRecipeCache.firstaid")
  c.closeTradeSkill()
  run(0.1)

  -- Now DIE and change bag counts (Illusion Dust 8 -> 12, Greater Eternal Essence 2 -> 6 => 3x Revelation!)
  dead = true
  bagCounts[16204] = 12
  bagCounts[16203] = 6
  c.opts.bags = buildBags()
  BS.bumpBagRev()
  c.fire("PLAYER_DEAD")
  run(0.1)

  -- Open Enchanting while DEAD (not live!)
  local doCraftCalls = 0
  local origDoCraft = c.env.DoCraft
  c.env.DoCraft = function(...) doCraftCalls = doCraftCalls + 1; return origDoCraft and origDoCraft(...) end
  local doTsCalls = 0
  local origDoTS = c.env.DoTradeSkill
  c.env.DoTradeSkill = function(...) doTsCalls = doTsCalls + 1; return origDoTS and origDoTS(...) end

  BS.openProfBrowse("enchanting")
  run(0.1)
  local ew = PS.windows.enchanting
  check(PS.isOpen("enchanting"), "dead browse opens Enchanter's Sanctum")
  check(#ew.allRecipes == 2 and ew._isCached == true, "dead Enchanting loads 2 cached recipes, got " .. tostring(#ew.allRecipes))
  check(not shown(ew.standaloneBox), "dead Enchanting with cache hides standaloneBox")
  check(shown(ew.reagentBox) and shown(ew.ctrlBox), "dead Enchanting with cache shows full detail pane & reagents")

  -- Search "revelation" while dead
  ew.search:Type("revelation")
  check(#ew.visibleRecipes == 1 and ew.visibleRecipes[1].name == "Enchant Weapon - Revelation",
    "dead Enchanting search 'revelation' finds cached recipe")
  local rev = ew.selectedRecipe
  check(rev and rev.name == "Enchant Weapon - Revelation", "Revelation is selected")
  check(rev.numAvailable == 3, "dead Enchanting computes LIVE bag counts (12/4=3, 6/2=3), got " .. tostring(rev.numAvailable))
  check(rev.reagents[1].have == 12 and rev.reagents[2].have == 6, "reagents carry live have counts")
  check(shown(ew.reagentRows[1]) and ew.reagentRows[1].countBadge.label:GetText() == "12 / 4",
    "reagent row renders live 12 / 4 badge, got " .. tostring(ew.reagentRows[1].countBadge.label:GetText()))
  check(shown(ew.availBadge) and ew.availBadge.label:GetText() == "Can craft: 3",
    "availBadge shows live Can craft: 3, got " .. tostring(ew.availBadge.label:GetText()))
  check(shown(ew.diffBadge) and ew.diffBadge.label:GetText() == "Dead",
    "diffBadge shows Dead, got " .. tostring(ew.diffBadge.label:GetText()))
  check(not isBtnEnabled(ew.craftOneBtn), "dead Enchanting primary button MUST be disabled")
  check(ew.craftOneBtn.labelText:GetText() == "Resurrect to Enchant",
    "dead Enchanting button label is 'Resurrect to Enchant', got " .. tostring(ew.craftOneBtn.labelText:GetText()))
  check(PS.craft(rev, 1, "enchanting") == false and doCraftCalls == 0 and doTsCalls == 0,
    "PS.craft safely returns false and makes 0 DoCraft/DoTradeSkill calls while dead")

  -- BAG_UPDATE_DELAYED while open in dead cached mode updates counts in place WITHOUT clearing allRecipes!
  bagCounts[16204] = 4 -- 4/4 = 1
  c.opts.bags = buildBags()
  BS.bumpBagRev()
  c.fire("BAG_UPDATE_DELAYED")
  run(0.2)
  check(#ew.allRecipes == 2, "BAG_UPDATE_DELAYED in cached mode keeps allRecipes intact")
  check(ew.selectedRecipe.numAvailable == 1 and ew.selectedRecipe.reagents[1].have == 4,
    "BAG_UPDATE_DELAYED updates live bag counts in cached mode (got avail=" .. tostring(ew.selectedRecipe.numAvailable) .. ")")
  ew.search:Type("")
  PS.close("enchanting", true)

  -- Open Cooking while DEAD: cached recipes + live bag counts + Start a Fire hidden + Cook disabled
  bagCounts[13759] = 4 -- 4 Raw Nightfin Snapper, 5 Refreshing Spring Water -> 4 Nightfin Soup
  c.opts.bags = buildBags()
  BS.bumpBagRev()
  BS.openProfBrowse("cooking")
  run(0.1)
  local cw = COOK.window
  check(COOK.isOpen() and #cw.allRecipes == 2 and cw._isCached == true,
    "dead Cooking loads 2 cached recipes, got " .. tostring(#cw.allRecipes))
  check(not shown(cw.openPrompt), "dead Cooking with cache hides openPrompt")
  check(not shown(cw.startFireBtn), "dead Cooking MUST hide Start a Fire stage even when wood+flint carried")
  check(cw.selected and cw.selected.name == "Nightfin Soup" and cw.selected.numAvailable == 4,
    "dead Cooking shows Nightfin Soup with live numAvailable=4, got " .. tostring(cw.selected and cw.selected.numAvailable))
  check(not isBtnEnabled(cw.cookOneBtn) and not isBtnEnabled(cw.cookAllBtn),
    "dead Cooking Cook 1 and Cook All buttons MUST be disabled")
  check(cw.cookOneBtn.labelText:GetText() == "Resurrect to Cook",
    "dead Cooking button says 'Resurrect to Cook', got " .. tostring(cw.cookOneBtn.labelText:GetText()))
  FakeGame.click(c, cw.cookOneBtn)
  check(doTsCalls == 0, "clicking Cook while dead executes 0 DoTradeSkill calls")
  -- BAG_UPDATE_DELAYED updates Cooking cached counts live
  bagCounts[13759] = 2
  c.opts.bags = buildBags()
  BS.bumpBagRev()
  c.fire("BAG_UPDATE_DELAYED")
  run(0.2)
  check(cw.selected.numAvailable == 2 and #cw.allRecipes == 2,
    "dead Cooking BAG_UPDATE_DELAYED updates live count to 2, got " .. tostring(cw.selected.numAvailable))
  COOK.close(true)

  -- Open First Aid while DEAD: cached recipes + live bag counts + Craft disabled
  bagCounts[14047] = 10 -- 10 Runecloth -> 5 Heavy Runecloth Bandages
  c.opts.bags = buildBags()
  BS.bumpBagRev()
  BS.openProfBrowse("firstaid")
  run(0.1)
  local fw = FA.window
  check(FA.isOpen() and #fw.allRecipes == 2 and fw._isCached == true,
    "dead First Aid loads 2 cached recipes, got " .. tostring(#fw.allRecipes))
  check(not shown(fw.standaloneBox), "dead First Aid with cache hides standaloneBox")
  check(fw.selectedRecipe and fw.selectedRecipe.name == "Heavy Runecloth Bandage" and fw.selectedRecipe.numAvailable == 5,
    "dead First Aid shows Heavy Runecloth Bandage with live numAvailable=5, got " .. tostring(fw.selectedRecipe and fw.selectedRecipe.numAvailable))
  check(not isBtnEnabled(fw.craftOneBtn) and not isBtnEnabled(fw.craftAllBtn),
    "dead First Aid Craft buttons MUST be disabled")
  check(fw.craftOneBtn.labelText:GetText() == "Resurrect to Craft",
    "dead First Aid button says 'Resurrect to Craft', got " .. tostring(fw.craftOneBtn.labelText:GetText()))
  check(FA.craft(fw.selectedRecipe, 1) == false and doTsCalls == 0,
    "FA.craft returns false and executes 0 DoTradeSkill calls while dead")
  FA.close(true)

  -- 2b. Zero-setup fallback: empty profRecipeCache, pre-existing FantasyForceDB.characters["Vexa"].recipes!
  local c2 = mk({
    name = "Vexa",
    known = { Enchanting = true, Cooking = true, ["First Aid"] = true },
    db = {
      characters = {
        Vexa = {
          professions = {
            { name = "Enchanting", skill = 300, max = 300 },
            { name = "Cooking", skill = 250, max = 300 },
            { name = "First Aid", skill = 300, max = 300 },
          },
          recipes = {
            Enchanting = {
              { id = 20034, name = "Enchant Weapon - Revelation", reagents = { { item = 16204, count = 4, name = "Illusion Dust" }, { item = 99911, count = 1 } } },
            },
            Cooking = {
              { id = 18244, item = 13931, name = "Nightfin Soup", reagents = { { item = 13759, count = 1, name = "Raw Nightfin Snapper" } } },
            },
            ["First Aid"] = {
              { id = 18630, item = 14530, name = "Heavy Runecloth Bandage", reagents = { { item = 14047, count = 2, name = "Runecloth" } } },
            },
          },
        },
      },
    },
    charDB = {},
    bags = { [0] = { { id = 16204, count = 8 }, { id = 99911, count = 2 }, { id = 13759, count = 3 }, { id = 14047, count = 4 } } },
  })
  c2.env.UnitIsDeadOrGhost = function() return true end
  c2.fire("PLAYER_DEAD")
  run(0.1)

  -- Enchanting zero-setup fallback while dead
  c2.ns.btnSkin.openProfBrowse("enchanting")
  run(0.1)
  local ew2 = c2.ns.profStudio.windows.enchanting
  check(#ew2.allRecipes == 1 and ew2.allRecipes[1].name == "Enchant Weapon - Revelation",
    "zero-setup fallback loads Enchanting from FantasyForceDB.characters[me].recipes")
  check(ew2.allRecipes[1].numAvailable == 2, "zero-setup fallback computes live bag counts (min(8/4, 2/1)=2), got " .. tostring(ew2.allRecipes[1].numAvailable))
  check(not isBtnEnabled(ew2.craftOneBtn), "zero-setup fallback keeps craft button disabled while dead")

  -- GET_ITEM_INFO_RECEIVED patches arrived reagent item name/icon on cached recipe
  c2.opts.items[99911] = { name = "Crystal of Revelation", quality = 3, icon = "Interface\\Icons\\INV_Misc_Gem_Amethyst_02", stack = 20 }
  c2.fire("GET_ITEM_INFO_RECEIVED", 99911, true)
  run(0.2)
  check(ew2.allRecipes[1].reagents[2].name == "Crystal of Revelation",
    "GET_ITEM_INFO_RECEIVED patches cached reagent name, got " .. tostring(ew2.allRecipes[1].reagents[2].name))
  c2.ns.profStudio.close("enchanting", true)

  -- Cooking & First Aid zero-setup fallback while dead
  c2.ns.btnSkin.openProfBrowse("cooking")
  run(0.1)
  check(#c2.ns.cookingUI.window.allRecipes == 1 and c2.ns.cookingUI.window.selected.numAvailable == 3,
    "zero-setup fallback loads Cooking with live count 3")
  c2.ns.cookingUI.close(true)

  c2.ns.btnSkin.openProfBrowse("firstaid")
  run(0.1)
  check(#c2.ns.firstAidUI.window.allRecipes == 1 and c2.ns.firstAidUI.window.selectedRecipe.numAvailable == 2,
    "zero-setup fallback loads First Aid with live count 2")
  c2.ns.firstAidUI.close(true)

  -- 2c. True empty state (no cache, no fallback) while dead: NO duplicated "Resurrect to load recipes and craft."
  local c3 = mk({ name = "Freshchar", known = { Alchemy = true }, db = {}, charDB = {} })
  c3.env.UnitIsDeadOrGhost = function() return true end
  c3.ns.btnSkin.openProfBrowse("alchemy")
  run(0.1)
  local aw3 = c3.ns.profStudio.windows.alchemy
  local leftTxt = tostring(aw3.leftEmpty:GetText() or "")
  local sumTxt = tostring(aw3.heroSummary:GetText() or "")
  local standTxt = tostring(aw3.standMsg:GetText() or "")
  check(leftTxt:find("No saved recipes yet", 1, true) ~= nil and leftTxt:find("Resurrect", 1, true) ~= nil,
    "empty dead leftEmpty explains no saved recipes yet + Resurrect: " .. leftTxt)
  check(aw3.diffBadge.label:GetText() == "Dead", "empty dead diffBadge shows Dead")
  check(leftTxt ~= sumTxt and leftTxt ~= standTxt and sumTxt ~= standTxt,
    "empty dead state must NOT duplicate the same sentence across panes: left=" .. leftTxt .. " | sum=" .. sumTxt .. " | stand=" .. standTxt)
  clean(c, "fix 2 primary cache")
  clean(c2, "fix 2 fallback cache")
  clean(c3, "fix 2 empty dead")
end

-- ============================================================================
-- FIX 3: Search negates ALL filters ONLY while searching, and returns after
-- ============================================================================
do
  local c = mk({
    known = { Alchemy = true, Cooking = true, ["First Aid"] = true },
    bags = {
      [0] = {
        { id = 13468, count = 2 }, -- Black Lotus
        { id = 13463, count = 8 }, -- Dreamfoil
        { id = 13465, count = 4 }, -- Mountain Silversage
        { id = 13759, count = 2 }, -- Raw Nightfin Snapper
        { id = 159,   count = 2 }, -- Refreshing Spring Water
        { id = 14047, count = 4 }, -- Runecloth
      },
    },
  })
  local PS, COOK, FA, BS = c.ns.profStudio, c.ns.cookingUI, c.ns.firstAidUI, c.ns.btnSkin

  -- 3a. ProfStudio (Alchemy with workbench tabs: Ready + Flasks tab)
  c.openTradeSkill({
    prof = "Alchemy", skill = 300, max = 300,
    list = {
      { id = 17637, name = "Flask of Supreme Power", item = 13512, skillType = "trivial",
        reagents = { { id = 13468, count = 1 }, { id = 13463, count = 4 }, { id = 13465, count = 2 } } },
      { id = 17556, name = "Elixir of the Mongoose", item = 13452, skillType = "optimal",
        reagents = { { id = 13465, count = 2 }, { id = 3821, count = 2 } } }, -- 0 Goldthorn -> NOT ready
      { id = 3449, name = "Frost Oil", item = 3829, skillType = "trivial",
        reagents = { { id = 3821, count = 2 } } }, -- 0 Goldthorn -> NOT ready, in Misc tab
    },
  })
  run(0.2)
  local aw = PS.windows.alchemy
  local ast = aw.theme.style
  -- Pick Ready filter + Flasks workbench tab (only Flask of Supreme Power is visible!)
  FakeGame.click(c, aw.filterBtns.ready)
  FakeGame.click(c, aw.workbenchBtns.flasks)
  check(aw.filter == "ready" and aw.workbenchTab == "flasks", "pre-search: Ready + Flasks active")
  check(#aw.visibleRecipes == 1 and aw.visibleRecipes[1].name == "Flask of Supreme Power",
    "pre-search: only Flask visible under Ready + Flasks")
  check(pillIsActive(aw.filterBtns.ready, ast.pillActive), "pre-search: Ready pill highlighted")
  check(pillIsActive(aw.workbenchBtns.flasks, ast.pillActive), "pre-search: Flasks tab highlighted")

  -- Search "frost": negates BOTH Ready filter AND Flasks workbench tab, without overwriting saved filter/tab!
  aw.search:Type("frost")
  check(aw.filter == "ready" and aw.workbenchTab == "flasks", "searching MUST NOT overwrite saved w.filter or w.workbenchTab")
  check(#aw.visibleRecipes == 1 and aw.visibleRecipes[1].name == "Frost Oil",
    "searching 'frost' negates Ready + Flasks and finds Frost Oil, got " .. tostring(#aw.visibleRecipes))
  check(pillIsActive(aw.filterBtns.all, ast.pillActive) and not pillIsActive(aw.filterBtns.ready, ast.pillActive),
    "while searching: All pill highlighted, Ready pill un-highlighted")
  check(pillIsActive(aw.workbenchBtns.all, ast.pillQuiet) and not pillIsActive(aw.workbenchBtns.flasks, ast.pillActive),
    "while searching: All workbench tab highlighted, Flasks tab un-highlighted")

  -- Clear search -> immediately restores Ready + Flasks!
  aw.search:Type("")
  check(aw.filter == "ready" and aw.workbenchTab == "flasks", "after clear: saved filter + tab still Ready + Flasks")
  check(#aw.visibleRecipes == 1 and aw.visibleRecipes[1].name == "Flask of Supreme Power",
    "after clear: list snaps back to Flask of Supreme Power")
  check(pillIsActive(aw.filterBtns.ready, ast.pillActive) and not pillIsActive(aw.filterBtns.all, ast.pillActive),
    "after clear: Ready pill visually restored")
  check(pillIsActive(aw.workbenchBtns.flasks, ast.pillActive), "after clear: Flasks tab visually restored")

  -- Explicit filter click DURING search narrows search, persists on clear, and next search negates it again
  aw.search:Type("o") -- matches Flask of Supreme Power, Elixir of the Mongoose, Frost Oil
  check(#aw.visibleRecipes == 3, "search 'o' matches all 3 recipes regardless of Ready+Flasks, got " .. tostring(#aw.visibleRecipes))
  FakeGame.click(c, aw.filterBtns.skillups)
  check(#aw.visibleRecipes == 1 and aw.visibleRecipes[1].name == "Elixir of the Mongoose",
    "explicit Skill-Up click during search narrows to Elixir of the Mongoose")
  check(pillIsActive(aw.filterBtns.skillups, ast.pillActive), "explicit click highlights Skill-Up pill during search")
  -- Clear search via BS.clearSearch(aw)
  BS.clearSearch(aw)
  PS.drawWindow("alchemy")
  check(aw.filter == "skillups" and #aw.visibleRecipes == 0,
    "after clear: newly picked Skill-Up + Flasks stays active (0 skill-up flasks)")
  -- New search from empty negates Skill-Up + Flasks again!
  aw.search:Type("frost")
  check(#aw.visibleRecipes == 1 and aw.visibleRecipes[1].name == "Frost Oil",
    "new search from empty negates newly picked Skill-Up + Flasks again")
  aw.search:Type("")
  c.closeTradeSkill()
  run(0.1)

  -- 3b. CookingUI: Buffs filter hides Spiced Wolf Meat -> search "wolf" finds it -> clear restores Buffs!
  c.openTradeSkill({
    prof = "Cooking", skill = 280, max = 300,
    list = {
      { id = 18244, name = "Nightfin Soup", item = 13931, diff = "medium", skillType = "medium",
        reagents = { { id = 13759, count = 1 }, { id = 159, count = 1 } } },
      { id = 2538, name = "Spiced Wolf Meat", item = 2680, diff = "trivial", skillType = "trivial",
        reagents = { { id = 2673, count = 1 } } }, -- 0 Coyote Meat, non-buff
    },
  })
  run(0.2)
  local cw = COOK.window
  FakeGame.click(c, cw.pills.buffs)
  check(cw.filter == "buffs" and #cw.visibleRecipes == 1 and cw.visibleRecipes[1].name == "Nightfin Soup",
    "Cooking pre-search: Buffs shows only Nightfin Soup")
  local buffsActiveStyle = cw.pills.buffs._ffBtnSkin.style
  local allIdleStyle = cw.pills.all._ffBtnSkin.style

  cw.search:SetText("wolf")
  if cw.search._scripts.OnTextChanged then cw.search._scripts.OnTextChanged(cw.search) end
  check(cw.filter == "buffs", "Cooking search does NOT overwrite saved w.filter")
  check(#cw.visibleRecipes == 1 and cw.visibleRecipes[1].name == "Spiced Wolf Meat",
    "Cooking search 'wolf' negates Buffs filter and finds Spiced Wolf Meat, got " .. tostring(#cw.visibleRecipes))
  check(cw.pills.all._ffBtnSkin.style == buffsActiveStyle and cw.pills.buffs._ffBtnSkin.style == allIdleStyle,
    "Cooking while searching: All pill active, Buffs pill idle")

  cw.search:SetText("")
  if cw.search._scripts.OnTextChanged then cw.search._scripts.OnTextChanged(cw.search) end
  check(cw.filter == "buffs" and #cw.visibleRecipes == 1 and cw.visibleRecipes[1].name == "Nightfin Soup",
    "Cooking after clear: returns to Buffs filter (Nightfin Soup)")
  check(cw.pills.buffs._ffBtnSkin.style == buffsActiveStyle and cw.pills.all._ffBtnSkin.style == allIdleStyle,
    "Cooking after clear: Buffs pill active again")
  c.closeTradeSkill()
  run(0.1)

  -- 3c. FirstAidUI: Bandages filter hides Anti-Venom -> search "anti-venom" finds it -> clear restores Bandages!
  c.openTradeSkill({
    prof = "First Aid", skill = 300, max = 300,
    list = {
      { id = 18630, name = "Heavy Runecloth Bandage", item = 14530, skillType = "trivial",
        reagents = { { id = 14047, count = 2 } } },
      { id = 7934, name = "Anti-Venom", item = 6452, skillType = "trivial",
        reagents = { { id = 1475, count = 1 } } }, -- 0 venom sacs, non-bandage
    },
  })
  run(0.2)
  local fw = FA.window
  FakeGame.click(c, fw.filterBtns.bandages)
  check(fw.filter == "bandages" and #fw.visibleRecipes == 1 and fw.visibleRecipes[1].name == "Heavy Runecloth Bandage",
    "FirstAid pre-search: Bandages shows only Heavy Runecloth Bandage")
  local bandActiveStyle = fw.filterBtns.bandages._ffBtnSkin.style
  local faAllIdleStyle = fw.filterBtns.all._ffBtnSkin.style

  fw.search:Type("anti-venom")
  check(fw.filter == "bandages", "FirstAid search does NOT overwrite saved w.filter")
  check(#fw.visibleRecipes == 1 and fw.visibleRecipes[1].name == "Anti-Venom",
    "FirstAid search 'anti-venom' negates Bandages filter and finds Anti-Venom, got " .. tostring(#fw.visibleRecipes))
  check(fw.filterBtns.all._ffBtnSkin.style == bandActiveStyle and fw.filterBtns.bandages._ffBtnSkin.style == faAllIdleStyle,
    "FirstAid while searching: All pill active, Bandages pill idle")

  fw.search:Type("")
  check(fw.filter == "bandages" and #fw.visibleRecipes == 1 and fw.visibleRecipes[1].name == "Heavy Runecloth Bandage",
    "FirstAid after clear: returns to Bandages filter (Heavy Runecloth Bandage)")
  check(fw.filterBtns.bandages._ffBtnSkin.style == bandActiveStyle and fw.filterBtns.all._ffBtnSkin.style == faAllIdleStyle,
    "FirstAid after clear: Bandages pill active again")

  clean(c, "fix 3 search negates filters")
end
