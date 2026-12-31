-- Smart Region Gear top-right bag & bank corner icon TDD suite (run by kos.test.ts):
-- 1. RG.rulePrimaryColor(rule) maps biome / creature / context / water / zone rules to crisp Warcraft colors.
-- 2. Baganator native corner widget API: RegisterCornerWidget("Region Gear", "ff_region_gear", ...,
--    { corner = "top_right", priority = 1 }, true), duplicate-register guard, onInit/onUpdate tri-state,
--    region color tinting, paused dimming, secret-value guards, live RequestItemButtonsRefresh on rule edits,
--    and late ADDON_LOADED("Baganator") registration.
-- 3. Blizzard default bags & bank (ContainerFrameCombinedBags, ContainerFrame1..13, BankFrameItem1..28):
--    TOPRIGHT corner medallion via module-local overlay table, zero fields written on Blizzard buttons,
--    zero taint, live updates on bag/bank events, EventRegistry open callbacks, and rule edits.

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
    if n > 20000 then error("timer storm in char-region-gear-bag-icons.test.lua", 2) end
  end
  now = stop
end

local function check(cond, msg)
  if not cond then error(msg or "check failed", 2) end
end

local function near(a, b, eps)
  return math.abs((tonumber(a) or 0) - (tonumber(b) or 0)) <= (eps or 0.02)
end

local ITEMS = {
  [2003] = { name = "Blackhand's Breadth", quality = 3, ilvl = 63, slot = 13, equip = "INVTYPE_TRINKET",
    icon = "Interface\\Icons\\INV_Misc_ArmorKit_17" },
  [2004] = { name = "Devilsaur Eye", quality = 3, ilvl = 60, slot = 14, equip = "INVTYPE_TRINKET",
    icon = "Interface\\Icons\\INV_Misc_Orb_03" },
  [91005] = { name = "Embercore Talisman", quality = 4, ilvl = 68, slot = 14, equip = "INVTYPE_TRINKET",
    icon = "Interface\\Icons\\INV_Misc_Gem_Fire_01",
    lines = { "Equip: While in Volcanic areas, increases Fire and Spell damage by 45." } },
  [91006] = { name = "Stillwater Striders", quality = 3, ilvl = 60, slot = 8, equip = "INVTYPE_FEET",
    icon = "Interface\\Icons\\INV_Boots_05",
    lines = { "Equip: While in or on water, increases swim speed by 30%." } },
  [91008] = { name = "Barrow Signet", quality = 3, ilvl = 62, slot = 12, equip = "INVTYPE_FINGER",
    icon = "Interface\\Icons\\INV_Jewelry_Ring_16",
    lines = { "Equip: When in Barrow Deeps, increases spell damage by 28." } },
  [94001] = { name = "Rune of the Dawn", quality = 3, ilvl = 63, slot = 14, equip = "INVTYPE_TRINKET",
    icon = "Interface\\Icons\\INV_Jewelry_Talisman_07",
    lines = { "Equip: Increases damage done to Undead by magical spells and effects by up to 48." } },
  [94002] = { name = "Seal of the Wyrmslayer", quality = 4, ilvl = 65, slot = 14, equip = "INVTYPE_TRINKET",
    icon = "Interface\\Icons\\INV_Jewelry_Talisman_08",
    lines = { "Equip: Increases Attack Power by 60 when fighting Dragonkin." } },
  [94003] = { name = "Warsong Pennant", quality = 3, ilvl = 60, slot = 14, equip = "INVTYPE_TRINKET",
    icon = "Interface\\Icons\\INV_BannerPVP_01",
    lines = { "Equip: While in Battlegrounds, increases Stamina by 30." } },
}

local function makeBaganatorMock()
  local state = {
    widgets = {},
    widgetOrder = {},
    refreshes = {},
    registerCalls = 0,
  }
  local api = {
    Constants = {
      RefreshReason = {
        ItemWidgets = 4,
      },
    },
    API = {
      RegisterCornerWidget = function(label, id, onUpdate, onInit, defaultPosition, isFast)
        state.registerCalls = state.registerCalls + 1
        assert(not state.widgets[id], "duplicate Baganator corner widget id: " .. tostring(id))
        state.widgets[id] = {
          label = label,
          id = id,
          onUpdate = onUpdate,
          onInit = onInit,
          defaultPosition = defaultPosition,
          isFast = isFast,
        }
        state.widgetOrder[#state.widgetOrder + 1] = id
      end,
      RequestItemButtonsRefresh = function(reasons)
        state.refreshes[#state.refreshes + 1] = reasons or true
      end,
    },
  }
  return api, state
end

local function mk(extra)
  extra = extra or {}
  timers = {}
  local blocked = {}
  local bags = extra.bags or {
    [-1] = {
      { id = 94003, count = 1 },
      { id = 2004, count = 1 },
      false,
    },
    [0] = {
      { id = 91005, count = 1 },
      { id = 94001, count = 1 },
      { id = 94002, count = 1 },
      { id = 2003, count = 1 },
      false,
    },
    [1] = {
      { id = 91006, count = 1 },
      { id = 91008, count = 1 },
    },
  }
  local c = FakeGame.newClient({
    name = "Nolta",
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    level = 60,
    sources = {},
    db = extra.db or {},
    charDB = extra.charDB or {},
    items = ITEMS,
    equipped = { [13] = { 2003 }, [14] = { 2004 } },
    bags = bags,
    sets = {},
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
  c.env.GetRealZoneText = function() return "Orgrimmar" end
  c.env.GetZoneText = function() return "Orgrimmar" end
  c.env.GetSubZoneText = function() return "Valley of Strength" end
  c.env.IsSwimming = function() return false end
  c.env.IsMounted = function() return false end
  c.env.UnitIsDeadOrGhost = function() return false end
  if extra.baganator then
    c.env.Baganator = extra.baganator
  end
  if extra.beforeLoad then extra.beforeLoad(c) end
  local ns = {}
  for _, s in ipairs(SOURCES) do
    assert(load(s.src, "@" .. s.name, "t", c.env))("FantasyForce", ns)
  end
  c.ns = ns
  c.fire("ADDON_LOADED", "FantasyForce")
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  c.fire("BAG_UPDATE_DELAYED")
  run(1.0)
  return c
end

-- ============================================================ 1. rulePrimaryColor --
do
  local c = mk()
  local RG = c.ns.regionGear
  check(type(RG.rulePrimaryColor) == "function", "RG.rulePrimaryColor exported")

  local colVolc = RG.rulePrimaryColor({ biomes = { volcanic = true } })
  check(colVolc == RG.REGION_COLORS.volcanic, "volcanic biome resolves volcanic color")

  local colUndead = RG.rulePrimaryColor({ creatures = { undead = true } })
  check(colUndead == RG.REGION_COLORS.undead, "undead creature resolves undead color")

  local colBg = RG.rulePrimaryColor({ contexts = { bg = true } })
  check(colBg == RG.REGION_COLORS.bg, "battleground context resolves bg color")

  local colWater = RG.rulePrimaryColor({ water = true })
  check(colWater == RG.REGION_COLORS.water, "water rule resolves water color")

  local colZone = RG.rulePrimaryColor({ zones = { ["barrow deeps"] = "Barrow Deeps" } })
  check(colZone == RG.REGION_COLORS.zone, "zone rule resolves zone color")

  local colFallback = RG.rulePrimaryColor({})
  check(type(colFallback) == "table" and colFallback[1] ~= nil, "empty rule resolves safe fallback color")
end

-- ============================================================ 2. Baganator native corner widget --
do
  local bagApi, bagState = makeBaganatorMock()
  local c = mk({ baganator = bagApi })
  local RG = c.ns.regionGear

  check(bagState.registerCalls == 1, "registered Baganator widget exactly once on load, got " .. tostring(bagState.registerCalls))
  local w = bagState.widgets["ff_region_gear"]
  check(w ~= nil, "registered under id 'ff_region_gear'")
  check(w.label == "Region Gear", "displayName is 'Region Gear', got " .. tostring(w.label))
  check(type(w.defaultPosition) == "table"
    and w.defaultPosition.corner == "top_right"
    and w.defaultPosition.priority == 1,
    "defaultPosition places widget in top_right at priority 1")
  check(w.isFast == true, "widget registered as isFast = true")

  -- Duplicate call guard (must never trigger Baganator duplicate-ID assert!)
  RG.registerBaganator()
  check(bagState.registerCalls == 1, "re-calling registerBaganator is a safe no-op")

  -- Create a mock Baganator itemButton and run onInit
  local bagBtn = c.env.CreateFrame("Button", nil, c.env.UIParent)
  bagBtn:SetSize(37, 37)
  local cornerFrame = w.onInit(bagBtn)
  check(cornerFrame ~= nil, "onInit returns corner widget frame")
  check(cornerFrame:GetWidth() == 14 and cornerFrame:GetHeight() == 14,
    "corner widget sized 14x14 to fit cleanly beside ilvl text")
  check(cornerFrame.ring ~= nil and cornerFrame.star ~= nil,
    "corner widget has ring (CharBadge) and star (FavorStar) textures")
  check(tostring(cornerFrame.ring._texture or ""):find("CharBadge", 1, true),
    "ring uses CharBadge texture (zero new TGA files)")
  check(tostring(cornerFrame.star._texture or ""):find("FavorStar", 1, true),
    "star uses FavorStar compass texture (zero new TGA files)")
  check(cornerFrame._mouse == false, "corner widget is click-through (EnableMouse false)")
  check(not cornerFrame:IsShown(), "corner widget starts hidden")

  -- Non-rule items & unconfigured auto-detected items return false
  check(w.onUpdate(cornerFrame, {}) == false, "empty slot returns false")
  check(w.onUpdate(cornerFrame, { itemID = 2003 }) == false, "ordinary item returns false")
  check(w.onUpdate(cornerFrame, { itemID = 91005 }) == false, "unconfigured auto-detected item returns false")

  -- Secret-value safety on details / itemID / itemLink
  local secVal = {}
  c.env.issecretvalue = function(v) return v == secVal end
  check(w.onUpdate(cornerFrame, secVal) == false, "secret details table returns false safely")
  check(w.onUpdate(cornerFrame, { itemID = secVal, itemLink = secVal }) == false,
    "secret itemID & itemLink return false safely")
  c.env.issecretvalue = nil

  -- Add rules -> triggers immediate Baganator refresh & shows colored compass star
  local prevRef = #bagState.refreshes
  local rVolc = RG.addRule({ itemID = 91005, biomes = { volcanic = true } })
  check(#bagState.refreshes > prevRef, "addRule requests live Baganator refresh")
  local lastReasons = bagState.refreshes[#bagState.refreshes]
  check(type(lastReasons) == "table" and lastReasons[1] == 4,
    "refresh passes RefreshReason.ItemWidgets")

  local rUndead = RG.addRule({ itemID = 94001, creatures = { undead = true } })
  local rWater = RG.addRule({ itemID = 91006, water = true })

  -- Match by itemID (Volcanic)
  check(w.onUpdate(cornerFrame, { itemID = 91005 }) == true, "enabled Volcanic rule returns true")
  local vc = RG.REGION_COLORS.volcanic
  check(cornerFrame.star._vertex and near(cornerFrame.star._vertex[1], vc[1]) and near(cornerFrame.star._vertex[2], vc[2]) and near(cornerFrame.star._vertex[3], vc[3]),
    "Volcanic rule tints compass star with volcanic orange")
  check(near(cornerFrame:GetAlpha(), 1.0), "active rule renders at full alpha 1.0")

  -- Match by itemLink fallback when details.itemID is absent (Undead)
  check(w.onUpdate(cornerFrame, { itemLink = "|cff0070dd|Hitem:94001:0:0:0|h[Rune of the Dawn]|h|r" }) == true,
    "enabled Undead rule matches via itemLink fallback")
  local uc = RG.REGION_COLORS.undead
  check(cornerFrame.star._vertex and near(cornerFrame.star._vertex[1], uc[1]) and near(cornerFrame.star._vertex[2], uc[2]),
    "Undead rule tints compass star with undead lime-green")

  -- Match Water rule
  check(w.onUpdate(cornerFrame, { itemID = 91006 }) == true, "Water rule returns true")
  local wc = RG.REGION_COLORS.water
  check(cornerFrame.star._vertex and near(cornerFrame.star._vertex[1], wc[1]) and near(cornerFrame.star._vertex[3], wc[3]),
    "Water rule tints compass star with water cyan")

  -- Changing a rule's regions refreshes Baganator live and updates color
  prevRef = #bagState.refreshes
  RG.setRuleRegions(rVolc.id, { snowy = true }, {}, false)
  check(#bagState.refreshes > prevRef, "setRuleRegions triggers live Baganator refresh")
  check(w.onUpdate(cornerFrame, { itemID = 91005 }) == true, "updated Snowy rule returns true")
  local sc = RG.REGION_COLORS.snowy
  check(cornerFrame.star._vertex and near(cornerFrame.star._vertex[1], sc[1]) and near(cornerFrame.star._vertex[3], sc[3]),
    "updated rule immediately reflects new Snowy ice-blue tint")

  -- Toggling an individual rule OFF hides its icon and triggers refresh
  prevRef = #bagState.refreshes
  RG.toggleRule(rUndead.id, false)
  check(#bagState.refreshes > prevRef, "toggleRule OFF triggers live Baganator refresh")
  check(w.onUpdate(cornerFrame, { itemID = 94001 }) == false, "individually disabled rule returns false")

  -- Global Region Gear pause dims enabled rules instead of hiding them
  prevRef = #bagState.refreshes
  RG.setEnabled(false)
  check(#bagState.refreshes > prevRef, "global pause triggers live Baganator refresh")
  check(w.onUpdate(cornerFrame, { itemID = 91005 }) == true, "globally paused enabled rule still marks item")
  check(cornerFrame:GetAlpha() <= 0.60, "globally paused badge dims cleanly, alpha=" .. tostring(cornerFrame:GetAlpha()))
  RG.setEnabled(true)
  check(w.onUpdate(cornerFrame, { itemID = 91005 }) == true and near(cornerFrame:GetAlpha(), 1.0),
    "unpausing restores full alpha 1.0")

  -- Removing a rule hides its icon and refreshes Baganator
  prevRef = #bagState.refreshes
  RG.removeRule(rWater.id)
  check(#bagState.refreshes > prevRef, "removeRule triggers live Baganator refresh")
  check(w.onUpdate(cornerFrame, { itemID = 91006 }) == false, "removed rule returns false")

  check(#FakeGame.tainted(c) == 0, "zero taint during Baganator integration")
end

-- ============================================================ 3. Baganator late ADDON_LOADED --
do
  local c = mk() -- no Baganator at load
  local RG = c.ns.regionGear
  check(not RG._baganatorRegistered, "not registered before Baganator loads")
  local bagApi, bagState = makeBaganatorMock()
  c.fire("ADDON_LOADED", "SomeOtherAddon")
  check(not RG._baganatorRegistered, "unrelated ADDON_LOADED before Baganator does not fail")
  c.env.Baganator = bagApi
  c.fire("ADDON_LOADED", "Baganator")
  check(RG._baganatorRegistered == true, "ADDON_LOADED('Baganator') registers corner widget")
  check(bagState.registerCalls == 1, "late Baganator registration called once")
  check(#bagState.refreshes >= 1, "late Baganator registration triggers initial refresh")
  c.fire("ADDON_LOADED", "AnotherLateAddon")
  check(bagState.registerCalls == 1, "subsequent ADDON_LOADED never double-registers")
end

-- ============================================================ 4. Blizzard default bags & bank (zero taint) --
do
  local writesToBlizz = {}
  local function makeBlizzSlot(c, name, parent, bag, slot)
    local raw = c.mock("Button", name, parent)
    raw._bagId = bag
    raw._slotId = slot
    raw.GetBagID = function(self) return self._bagId end
    raw.GetID = function(self) return self._slotId end
    local baseMt = getmetatable(raw)
    -- Strict zero-taint guard: ANY addon field write on a Blizzard bag/bank button records a violation!
    setmetatable(raw, {
      __index = baseMt.__index,
      __newindex = function(t, k, v)
        if type(k) == "string" and k:sub(1, 1) ~= "_" then
          writesToBlizz[#writesToBlizz + 1] = (name or "BlizzSlot") .. "." .. k
        end
        rawset(t, k, v)
      end,
    })
    return raw
  end

  local combinedBtns, sepBtns, bankBtns = {}, {}, {}
  local c = mk({
    beforeLoad = function(cl)
      -- Combined Bags (12.0 default, ipairs-style EnumerateValidItems returning idx, btn)
      local comb = cl.mock("Frame", "ContainerFrameCombinedBags", cl.env.UIParent)
      comb:Show()
      for slot = 1, 5 do
        combinedBtns[slot] = makeBlizzSlot(cl, "CombinedSlot" .. slot, comb, 0, slot)
      end
      comb.EnumerateValidItems = function()
        return ipairs(combinedBtns)
      end
      cl.env.ContainerFrameCombinedBags = comb

      -- Separate Bag 1 (ContainerFrame2 showing bag 1)
      local cf2 = cl.mock("Frame", "ContainerFrame2", cl.env.UIParent)
      cf2:Show()
      cf2.GetID = function() return 1 end
      cf2.size = 2
      for slot = 1, 2 do
        local b = makeBlizzSlot(cl, "ContainerFrame2Item" .. slot, cf2, 1, slot)
        cl.env["ContainerFrame2Item" .. slot] = b
        sepBtns[slot] = b
      end
      cl.env.ContainerFrame2 = cf2
      cl.env.NUM_CONTAINER_FRAMES = 5

      -- Classic Bank (BankFrame + BankFrameItem1..3)
      local bf = cl.mock("Frame", "BankFrame", cl.env.UIParent)
      bf:Show()
      cl.env.BankFrame = bf
      cl.env.BANK_CONTAINER = -1
      for slot = 1, 3 do
        local b = makeBlizzSlot(cl, "BankFrameItem" .. slot, bf, -1, slot)
        cl.env["BankFrameItem" .. slot] = b
        bankBtns[slot] = b
      end
    end,
  })

  local RG = c.ns.regionGear
  local function findCornerBadge(btn)
    for _, ch in ipairs(btn._children or {}) do
      if ch.ffRegionCornerBadge then return ch end
    end
    return nil
  end

  -- Before adding rules: zero overlay frames allocated on regular items
  check(findCornerBadge(combinedBtns[1]) == nil, "no overlay created before rule exists")
  check(findCornerBadge(bankBtns[1]) == nil, "no bank overlay created before rule exists")

  -- Add rules for bag 0 slot 1 (91005 Volcanic), bag 1 slot 1 (91006 Water), bank slot 1 (94003 BG)
  local rVolc = RG.addRule({ itemID = 91005, biomes = { volcanic = true } })
  RG.addRule({ itemID = 91006, water = true })
  RG.addRule({ itemID = 94003, contexts = { bg = true } })

  -- Combined Bags slot 1 (91005) shows TOPRIGHT badge automatically; slot 4 (2003) & slot 5 (empty) do not
  local b1 = findCornerBadge(combinedBtns[1])
  check(b1 ~= nil and b1:IsShown(), "CombinedBags slot 1 (Volcanic trinket) shows corner badge")
  check(b1._points and b1._points[1] and b1._points[1].point == "TOPRIGHT" and b1._points[1].relPoint == "TOPRIGHT",
    "Blizzard bag corner badge anchored TOPRIGHT")
  check(b1._mouse == false, "Blizzard bag corner badge is click-through")
  check(findCornerBadge(combinedBtns[4]) == nil, "non-region item slot stays clean (no badge)")
  check(findCornerBadge(combinedBtns[5]) == nil, "empty bag slot stays clean (no badge)")

  -- Separate Bag (ContainerFrame2) slot 1 (91006 Water) shows badge; slot 2 (91008 unconfigured) does not
  local s1 = findCornerBadge(sepBtns[1])
  check(s1 ~= nil and s1:IsShown(), "separate ContainerFrame slot shows Water corner badge")
  check(findCornerBadge(sepBtns[2]) == nil, "unconfigured separate bag item stays clean")

  -- Bank slot 1 (94003 Battleground) shows badge; bank slot 2 (2004) does not
  c.fire("BANKFRAME_OPENED")
  local bk1 = findCornerBadge(bankBtns[1])
  check(bk1 ~= nil and bk1:IsShown(), "BankFrameItem1 shows Battleground corner badge")
  local bgc = RG.REGION_COLORS.bg
  check(bk1.star._vertex and near(bk1.star._vertex[1], bgc[1]) and near(bk1.star._vertex[2], bgc[2]),
    "Bank badge tinted with Battleground red")
  check(findCornerBadge(bankBtns[2]) == nil, "ordinary bank item stays clean")

  -- Moving item out of slot 1 to slot 5 updates badges live on BAG_UPDATE_DELAYED
  c.opts.bags[0][5] = c.opts.bags[0][1]
  c.opts.bags[0][1] = false
  c.fire("BAG_UPDATE_DELAYED")
  check(not b1:IsShown(), "old slot 1 hides badge when item moves out")
  local b5 = findCornerBadge(combinedBtns[5])
  check(b5 ~= nil and b5:IsShown(), "new slot 5 shows badge immediately on BAG_UPDATE_DELAYED")

  -- EventRegistry bag open callback refreshes cleanly when bags reopen
  c.env.ContainerFrameCombinedBags:Hide()
  c.opts.bags[0][1] = c.opts.bags[0][5]
  c.opts.bags[0][5] = false
  c.env.ContainerFrameCombinedBags:Show()
  c.env.EventRegistry:TriggerEvent("ContainerFrame.OpenAllBags")
  run(0.1)
  check(b1:IsShown() and not b5:IsShown(), "EventRegistry ContainerFrame.OpenAllBags refreshes badges cleanly")

  -- Removing rule hides Blizzard badge live
  RG.removeRule(rVolc.id)
  check(not b1:IsShown(), "removing rule hides Blizzard corner badge immediately")

  -- Zero fields written to any Blizzard slot button & zero taint!
  check(#writesToBlizz == 0, "ZERO fields written to Blizzard bag/bank buttons, got: " .. table.concat(writesToBlizz, ", "))
  check(#FakeGame.tainted(c) == 0, "ZERO taint on Blizzard bag/bank frames")
  check(#c.blocked == 0, "ZERO blocked calls")
end

-- ============================================================ 5. Static ASCII hygiene --
for i, name in ipairs(ADDON_FILES) do
  if name == "CharRegionGear.lua" then
    local src = ADDON_SOURCES[i]
    for b = 1, #src do
      local ch = string.byte(src, b)
      check(ch <= 127, "CharRegionGear.lua must stay strictly 7-bit ASCII (found byte " .. tostring(ch) .. " at " .. tostring(b) .. ")")
    end
  end
end
