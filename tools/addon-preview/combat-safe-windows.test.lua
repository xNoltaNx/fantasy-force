-- Combat-Safe Windows TDD Audit & Verification Suite (run by kos.test.ts).
-- Proves ALL 6 major FantasyForce custom windows (CharPanel, CookingUI, FirstAidUI,
-- ProfStudio [all 7 professions + Disenchant], FishingMode [Tacklebox + Cooler], RpTradeAd)
-- are 100% free of protected SecureActionButtonTemplate descendants AND anchor dependents:
-- 1. Recursive descendant & global-anchor audit: ZERO secure descendants under ANY window,
--    and ZERO secure frames anchored to ANY window or descendant.
-- 2. Out-of-combat alignment, hover/tooltip forwarding, tactile press-in, and drag re-alignment.
-- 3. Combat entry (PLAYER_REGEN_DISABLED): EVERY secure overlay hides cleanly before lockdown;
--    EVERY window can :StartMoving() / :StopMovingOrSizing() AND :Hide() / close in combat
--    with ZERO ADDON_ACTION_BLOCKED, ZERO errors, ZERO taint, and ZERO UISpecialFrames.
-- 4. Combat visual fallback clicks (FishingMode closeBtnVisual closes Tacklebox + Cooler cleanly;
--    RpTradeAd postBtnVisual posts ad cleanly; Cooking/FirstAid/ProfStudio stay 100% safe).
-- 5. First-time window creation inside combat + deferred lazy overlay creation on PLAYER_REGEN_ENABLED.
-- 6. Post-combat reopen: EVERY secure overlay re-arms, re-aligns, and fires its secure macro/spell cleanly.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1795000000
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

local function tick(c, sec)
  local steps = math.max(1, math.floor(sec * 20 + 0.5))
  for _ = 1, steps do
    run(sec / steps)
    FakeGame.update(c, sec / steps)
  end
end

local ITEMS = {
  [2001]   = { name = "Robe of the Archmage", quality = 4, ilvl = 62, slot = 5, icon = "Interface\\Icons\\INV_Chest_Cloth_38" },
  [2002]   = { name = "Staff of Dominance", quality = 4, ilvl = 70, slot = 16, icon = "Interface\\Icons\\INV_Staff_13" },
  [2011]   = { name = "Bloodvine Vest", quality = 3, ilvl = 65, slot = 5, icon = "Interface\\Icons\\INV_Chest_Cloth_17" },
  [2012]   = { name = "Mind Quickening Staff", quality = 4, ilvl = 71, slot = 16, icon = "Interface\\Icons\\INV_Staff_08" },
  [3011]   = { name = "Lucky Fishing Hat", quality = 3, ilvl = 45, slot = 1, icon = "Interface\\Icons\\INV_Helmet_31" },
  [19970]  = { name = "Arcanite Fishing Pole", quality = 3, ilvl = 65, classID = 2, subclassID = 20, sub = "Fishing Poles", slot = 16, icon = "Interface\\Icons\\INV_Fishingpole_01" },
  [6533]   = { name = "Aquadynamic Fish Attractor", quality = 1, icon = "Interface\\Icons\\INV_Misc_Food_26" },
  [6532]   = { name = "Bright Baubles", quality = 1, icon = "Interface\\Icons\\INV_Misc_Gem_Variety_02" },
  [279962] = { name = "Expert Campfire Kit", quality = 2, icon = "Interface\\Icons\\Spell_Fire_Fire" },
  [4470]   = { name = "Simple Wood", quality = 1, icon = "Interface\\Icons\\INV_TradeskillItem_01" },
  [4471]   = { name = "Flint and Tinder", quality = 1, icon = "Interface\\Icons\\INV_Stone_11" },
  [10940]  = { name = "Strange Dust", quality = 1, icon = "Interface\\Icons\\INV_Enchant_DustStrange" },
  [14047]  = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01" },
}

local OUTFITS = {
  { id = 10, name = "Battle Regalia", icon = "Interface\\Icons\\INV_Chest_Cloth_38", index = 1 },
  { id = 20, name = "Angler Look",    icon = "Interface\\Icons\\INV_Helmet_31",      index = 2 },
  { id = 30, name = "Mystic Robes",   icon = "Interface\\Icons\\INV_Staff_08",       index = 3 },
}

local function baseSets()
  return {
    { id = 0, name = "Raid",      icon = "Interface\\Icons\\INV_Staff_13",       items = { [5] = 2001, [16] = 2002 } },
    { id = 1, name = "Fishing",   icon = "Interface\\Icons\\INV_Helmet_31",      items = { [1] = 3011, [16] = 19970 } },
    { id = 2, name = "Enchanter", icon = "Interface\\Icons\\INV_Chest_Cloth_17", items = { [5] = 2011, [16] = 2012 } },
  }
end

local function baseBags()
  return {
    [0] = {
      { id = 2011, count = 1 },
      { id = 2012, count = 1 },
      { id = 3011, count = 1 },
      { id = 19970, count = 1 },
      { id = 6533, count = 3 },
      { id = 6532, count = 5 },
      { id = 279962, count = 2 },
      { id = 4470, count = 2 },
      { id = 4471, count = 1 },
      { id = 10940, count = 12 },
      { id = 14047, count = 20 },
    },
  }
end

local COOKING_RECIPES = {
  { name = "Roasted Quail", type = "optimal", avail = 2, icon = "Interface\\Icons\\INV_Misc_Food_15",
    reagents = { { name = "Simple Wood", icon = "Interface\\Icons\\INV_TradeskillItem_01", count = 1, have = 2, id = 4470 } } },
}

local ENCHANT_RECIPES = {
  { name = "Enchant Bracer - Minor Health", type = "optimal", avail = 4, icon = "Interface\\Icons\\Spell_Holy_GreaterHeal",
    reagents = { { name = "Strange Dust", icon = "Interface\\Icons\\INV_Enchant_DustStrange", count = 1, have = 12, id = 10940 } } },
}

local FIRSTAID_RECIPES = {
  { name = "Heavy Runecloth Bandage", type = "optimal", avail = 10, icon = "Interface\\Icons\\INV_Misc_Bandage_12",
    reagents = { { name = "Runecloth", icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01", count = 2, have = 20, id = 14047 } } },
}

local function mk(extra)
  extra = extra or {}
  local name = extra.name or "Azujin Rimetusk"
  local blocked = {}
  local opts = {
    name = name,
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    zone = "Orgrimmar",
    resting = true,
    channels = { { 2, "Trade - City" } },
    sources = SOURCES,
    db = extra.db or {},
    charDB = extra.charDB or {},
    known = {
      ["Conjure Water"] = true,
      ["Fishing"] = true,
      ["Cooking"] = true,
      ["Basic Campfire"] = true,
      ["First Aid"] = true,
      ["Enchanting"] = true,
      ["Disenchant"] = true,
      ["Alchemy"] = true,
      ["Tailoring"] = true,
    },
    items = ITEMS,
    equipped = extra.equipped or { [5] = { 2001 }, [16] = { 2002 } },
    bags = extra.bags or baseBags(),
    sets = extra.sets or baseSets(),
    outfits = extra.outfits or OUTFITS,
    outfit = extra.outfit ~= nil and extra.outfit or 10,
    strictOutfitProtection = true,
    hardware = true,
    bindingsXml = BINDINGS_XML,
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
  if c.ns.char and c.ns.char.tieLook then
    c.ns.char.tieLook(0, "Raid", 10)
    c.ns.char.tieLook(1, "Fishing", 20)
    c.ns.char.tieLook(2, "Enchanter", 30)
  end
  if c.ns.char and c.ns.char.setProfessionTag then
    c.ns.char.setProfessionTag(2, "enchanting")
  end
  return c
end

local function collectDescendants(root)
  local set, list = {}, {}
  local function walk(f)
    if not f or set[f] then return end
    set[f] = true
    list[#list + 1] = f
    for _, ch in ipairs(f._children or {}) do walk(ch) end
  end
  walk(root)
  return set, list
end

local function auditWindowClean(c, root, label)
  check(root ~= nil, label .. ": window frame must exist")
  local descSet, descList = collectDescendants(root)

  -- 1. ZERO SecureActionButtonTemplate / protected descendants anywhere in the subtree
  local badDesc = {}
  for _, node in ipairs(descList) do
    if rawget(node, "_secure") then
      badDesc[#badDesc + 1] = tostring(rawget(node, "_name") or node._kind or "anonymous")
    end
  end
  check(#badDesc == 0, label .. ": ZERO secure descendants allowed, found: " .. table.concat(badDesc, ", "))

  -- 2. ZERO SecureActionButtonTemplate frames anywhere in the client anchored to this window or any descendant
  local badAnchors = {}
  for _, f in pairs(c.frames or {}) do
    if rawget(f, "_secure") then
      for _, pt in ipairs(f._points or {}) do
        if pt.rel and descSet[pt.rel] then
          badAnchors[#badAnchors + 1] = tostring(rawget(f, "_name") or "anonymous") .. " -> " .. tostring(rawget(pt.rel, "_name") or pt.rel._kind or "node")
        end
      end
    end
  end
  check(#badAnchors == 0, label .. ": ZERO secure frames may anchor to window/descendants, found: " .. table.concat(badAnchors, ", "))
  return descSet
end

local function assertClean(c, label)
  check(#FakeGame.tainted(c) == 0, label .. ": zero taint, got: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#(c.blocked or {}) == 0, label .. ": zero blocked, got: " .. table.concat(c.blocked or {}, "; "))
  check(#(c.errors or {}) == 0, label .. ": zero errors, got: " .. table.concat(c.errors or {}, "; "))
  check(#(c.directOutfitCalls or {}) == 0, label .. ": zero direct ChangeToOutfit calls")
  check(#(c.env.UISpecialFrames or {}) == 0, label .. ": zero UISpecialFrames entries")
end

local function assertAligned(c, ov, vis, label)
  local al, ab, aw, ah = FakeGame.rect(c, ov)
  local bl, bb, bw, bh = FakeGame.rect(c, vis)
  check(al and bl, label .. ": both overlay and visual must have resolved rects")
  check(math.abs(al - bl) <= 1.5 and math.abs(ab - bb) <= 1.5 and math.abs(aw - bw) <= 1.5 and math.abs(ah - bh) <= 1.5,
    string.format("%s: rect mismatch ov=(%.1f,%.1f,%.1f,%.1f) vs vis=(%.1f,%.1f,%.1f,%.1f)",
      label, al, ab, aw, ah, bl, bb, bw, bh))
end

local function assertOverlayParentAndAnchors(c, ov, label)
  check(ov ~= nil, label .. ": overlay must exist")
  check(rawget(ov, "_secure") == true, label .. ": overlay must be SecureActionButtonTemplate")
  check(ov:GetParent() == c.env.UIParent, label .. ": overlay parent MUST be UIParent")
  local wantStrata = (ov._hostWin and ov._hostWin.GetFrameStrata and ov._hostWin:GetFrameStrata()) or "DIALOG"
  check(ov:GetFrameStrata() == wantStrata, label .. ": overlay mirrors host window strata (" .. tostring(wantStrata) .. ")")
  check(#(ov._points or {}) > 0, label .. ": overlay has UIParent anchor points")
  for _, pt in ipairs(ov._points or {}) do
    check(pt.rel == c.env.UIParent, label .. ": overlay anchor relativeTo MUST be UIParent")
  end
end

-- ============================================================================
-- 1. Full 6-Window Descendant & Anchor Audit + Alignment & Hover Forwarding
-- ============================================================================
do
  local c = mk()
  local C = c.ns.char
  local COOK = c.ns.cookingUI
  local FA = c.ns.firstAidUI
  local PS = c.ns.profStudio
  local FM = c.ns.fishingMode
  local TA = c.ns.rpTradeAd

  -- 1a. CharPanel + Sets tab
  C.open()
  C.setColumn("sets")
  auditWindowClean(c, C.frame, "CharPanel")

  -- 1b. CookingUI (standalone + live Cooking session)
  COOK.open()
  tick(c, 0.4)
  auditWindowClean(c, COOK.window.frame, "CookingUI standalone")
  local cookCampOv = c.env.FantasyForceCookCampfireBtn
  local cookOpenOv = c.env.FantasyForceCookOpenBtn
  assertOverlayParentAndAnchors(c, cookCampOv, "CookingUI Campfire overlay")
  assertOverlayParentAndAnchors(c, cookOpenOv, "CookingUI Open Cooking overlay")
  check(cookCampOv:IsShown() and cookOpenOv:IsShown(), "CookingUI standalone shows both Campfire & Open overlays")
  assertAligned(c, cookCampOv, COOK.window.campfireBtn, "CookingUI Campfire aligned")
  assertAligned(c, cookOpenOv, COOK.window.openCookBtn, "CookingUI Open Cooking aligned")

  -- Hover forwarding on Campfire overlay locks highlight and shows tooltip
  cookCampOv._scripts.OnEnter(cookCampOv)
  check(COOK.window.campfireBtn._lockHighlight == true, "Campfire overlay OnEnter locks highlight on visual button")
  check(c.tooltip:IsShown() and c.tooltip._text == "Light a Cooking Fire", "Campfire overlay OnEnter forwards tooltip")
  cookCampOv._scripts.OnLeave(cookCampOv)
  check(COOK.window.campfireBtn._lockHighlight == false, "Campfire overlay OnLeave unlocks highlight")

  -- Live Cooking session hides Open Cooking overlay while keeping Campfire overlay shown
  c.openTradeSkill({ prof = "Cooking", skill = 285, max = 300, list = COOKING_RECIPES })
  tick(c, 0.4)
  check(cookCampOv:IsShown() and not cookOpenOv:IsShown(), "Live Cooking session hides Open Cooking overlay, keeps Campfire")
  auditWindowClean(c, COOK.window.frame, "CookingUI live")

  -- 1c. FirstAidUI (standalone)
  FA.open()
  tick(c, 0.4)
  auditWindowClean(c, FA.window.frame, "FirstAidUI standalone")
  local faOpenOv = c.env.FantasyForceOpenFirstAidBtn
  assertOverlayParentAndAnchors(c, faOpenOv, "FirstAidUI Open overlay")
  check(faOpenOv:IsShown(), "FirstAidUI standalone shows Open First Aid overlay")
  assertAligned(c, faOpenOv, FA.window.openProfBtn, "FirstAidUI Open aligned")

  -- 1d. ProfStudio (Enchanting standalone + live Enchanting with Disenchant, plus ALL 7 professions!)
  for _, key in ipairs(PS.keys()) do
    local pw = PS.makeWindow(key)
    auditWindowClean(c, pw.frame, "ProfStudio[" .. key .. "]")
  end
  PS.open("enchanting")
  tick(c, 0.4)
  local ew = PS.windows.enchanting
  local enchOpenOv = c.env.FantasyForceOpenProf_enchanting
  local enchDisOv = c.env.FantasyForceProfAction_enchanting
  assertOverlayParentAndAnchors(c, enchOpenOv, "Enchanting Open overlay")
  check(enchOpenOv:IsShown(), "Enchanting standalone shows Open Enchanting overlay")
  check(not enchDisOv:IsShown(), "Enchanting standalone hides Disenchant overlay while ctrlBox hidden")
  assertAligned(c, enchOpenOv, ew.openProfBtn, "Enchanting Open aligned")

  c.openCraft({ prof = "Enchanting", skill = 300, max = 300, list = ENCHANT_RECIPES })
  tick(c, 0.4)
  auditWindowClean(c, ew.frame, "ProfStudio Enchanting live")
  assertOverlayParentAndAnchors(c, enchDisOv, "Enchanting Disenchant overlay")
  check(enchDisOv:IsShown() and not enchOpenOv:IsShown(), "Live Enchanting shows Disenchant overlay & hides Open overlay")
  assertAligned(c, enchDisOv, ew.actionBtn, "Enchanting Disenchant aligned")

  -- 1e. FishingMode (Tacklebox + Cooler)
  FM.enter()
  FM.showTacklebox()
  if not (FM.cooler and FM.cooler:IsShown()) then FM.toggleCooler() end
  tick(c, 0.4)
  auditWindowClean(c, FM.frame, "FishingMode Tacklebox")
  auditWindowClean(c, FM.cooler, "FishingMode Cooler")
  local bait1Ov = c.env.FantasyForceFishBait1
  local closeOv = c.env.FantasyForceFishCloseBtn
  local exitOv  = c.env.FantasyForceFishExitBtn
  assertOverlayParentAndAnchors(c, bait1Ov, "FishingMode Bait1 overlay")
  assertOverlayParentAndAnchors(c, closeOv, "FishingMode Close overlay")
  assertOverlayParentAndAnchors(c, exitOv, "FishingMode Exit overlay")
  check(bait1Ov:IsShown() and closeOv:IsShown() and exitOv:IsShown(), "FishingMode shows Bait1, Close & Exit overlays")
  assertAligned(c, bait1Ov, FM.baitVisuals[1], "FishingMode Bait1 aligned")
  assertAligned(c, closeOv, FM.closeBtnVisual, "FishingMode Close aligned")
  assertAligned(c, exitOv, FM.exitBtnVisual, "FishingMode Exit aligned")

  -- 1f. RpTradeAd Picker
  TA.openPicker("Enchanting")
  tick(c, 0.2)
  auditWindowClean(c, TA.picker.frame, "RpTradeAd Picker")
  local postOv = c.env.FantasyForceTradeAdPostBtn
  assertOverlayParentAndAnchors(c, postOv, "RpTradeAd Post overlay")
  check(postOv:IsShown(), "RpTradeAd shows Post to Trade overlay")
  assertAligned(c, postOv, TA.picker.postBtnVisual, "RpTradeAd Post aligned")

  -- 1g. Drag re-alignment test (RpTradeAd moved -> OnDragStop re-aligns overlay!)
  local beforeL = FakeGame.rect(c, postOv)
  TA.picker.frame:ClearAllPoints()
  TA.picker.frame:SetPoint("TOPLEFT", c.env.UIParent, "BOTTOMLEFT", 420, 680)
  if TA.picker.frame._scripts.OnDragStop then TA.picker.frame._scripts.OnDragStop(TA.picker.frame) end
  local afterL = FakeGame.rect(c, postOv)
  check(afterL ~= beforeL, "Dragging RpTradeAd updates overlay UIParent coordinates")
  assertAligned(c, postOv, TA.picker.postBtnVisual, "RpTradeAd Post re-aligned after drag")

  assertClean(c, "section 1 audit & alignment")
end

-- ============================================================================
-- 2. Enter Combat While ALL 6 Windows Open: Overlays Hide, Every Window Moves & Closes!
-- ============================================================================
do
  local c = mk()
  local C = c.ns.char
  local COOK = c.ns.cookingUI
  local FA = c.ns.firstAidUI
  local PS = c.ns.profStudio
  local FM = c.ns.fishingMode
  local TA = c.ns.rpTradeAd

  -- Open all 6 windows simultaneously out of combat (enter Fishing Mode first so its set swap doesn't auto-close Cooking/FirstAid)
  FM.enter()
  FM.showTacklebox()
  if not (FM.cooler and FM.cooler:IsShown()) then FM.toggleCooler() end
  C.open()
  C.setColumn("sets")
  PS.open("enchanting")
  c.openCraft({ prof = "Enchanting", skill = 300, max = 300, list = ENCHANT_RECIPES })
  TA.openPicker("Enchanting")
  tick(c, 0.4)

  local overlays = {
    { "CharSetsEquip",    c.env.FantasyForceCharSetsEquip },
    { "CookCampfire",     c.env.FantasyForceCookCampfireBtn },
    { "CookOpen",         c.env.FantasyForceCookOpenBtn },
    { "FirstAidOpen",     c.env.FantasyForceOpenFirstAidBtn },
    { "EnchDisenchant",   c.env.FantasyForceProfAction_enchanting },
    { "EnchOpen",         c.env.FantasyForceOpenProf_enchanting },
    { "FishBait1",        c.env.FantasyForceFishBait1 },
    { "FishBait2",        c.env.FantasyForceFishBait2 },
    { "FishClose",        c.env.FantasyForceFishCloseBtn },
    { "FishOutfit",       c.env.FantasyForceFishOutfitBtn },
    { "FishExit",         c.env.FantasyForceFishExitBtn },
    { "TradeAdPost",      c.env.FantasyForceTradeAdPostBtn },
  }

  -- Enter combat (PLAYER_REGEN_DISABLED -> combat lockdown)
  FakeGame.enterCombat(c)
  for _, pair in ipairs(overlays) do
    local name, ov = pair[1], pair[2]
    if ov then
      check(not ov:IsShown(), "PLAYER_REGEN_DISABLED MUST hide overlay: " .. name)
    end
  end

  -- Move AND close EVERY ONE of the 6 windows during active combat lockdown!
  local windows = {
    { "CharPanel",   C.frame,                function() C.close() end },
    { "ProfStudio",  PS.windows.enchanting.frame, function() PS.close("enchanting") end },
    { "FishingMode", FM.frame,               function() FakeGame.click(c, FM.closeBtnVisual, "LeftButton") end },
    { "RpTradeAd",   TA.picker.frame,        function() TA.picker.frame:Hide() end },
  }

  for _, entry in ipairs(windows) do
    local label, win, closeFn = entry[1], entry[2], entry[3]
    check(win:IsShown(), label .. " shown at start of combat")
    win:StartMoving()
    win:StopMovingOrSizing()
    closeFn()
    check(not win:IsShown(), label .. " MUST hide cleanly during combat")
  end
  check(not FM.cooler:IsShown(), "FishingMode closeBtnVisual in combat also hides Cooler cleanly")

  -- Test CookingUI & FirstAidUI individually in combat (single-window prof swap keeps one prof panel open at a time)
  FakeGame.leaveCombat(c)
  COOK.open()
  tick(c, 0.2)
  FakeGame.enterCombat(c)
  check(not (c.env.FantasyForceCookCampfireBtn and c.env.FantasyForceCookCampfireBtn:IsShown()), "Cooking Campfire overlay hidden in combat")
  check(not (c.env.FantasyForceCookOpenBtn and c.env.FantasyForceCookOpenBtn:IsShown()), "Cooking Open overlay hidden in combat")
  check(COOK.window.frame:IsShown(), "CookingUI shown at start of combat")
  COOK.window.frame:StartMoving()
  COOK.window.frame:StopMovingOrSizing()
  COOK.close()
  check(not COOK.window.frame:IsShown(), "CookingUI MUST hide cleanly during combat")

  FakeGame.leaveCombat(c)
  FA.open()
  tick(c, 0.2)
  FakeGame.enterCombat(c)
  check(not (c.env.FantasyForceOpenFirstAidBtn and c.env.FantasyForceOpenFirstAidBtn:IsShown()), "FirstAid Open overlay hidden in combat")
  check(FA.window.frame:IsShown(), "FirstAidUI shown at start of combat")
  FA.window.frame:StartMoving()
  FA.window.frame:StopMovingOrSizing()
  FA.close()
  check(not FA.window.frame:IsShown(), "FirstAidUI MUST hide cleanly during combat")

  -- Re-open RpTradeAd in combat and click Post to Trade visual fallback -> the one note (no addon chat in a fight)
  TA.openPicker("Enchanting")
  local said0 = #(c.said or {})
  FakeGame.click(c, TA.picker.postBtnVisual, "LeftButton")
  check(FakeGame.combatNoted(c, said0) and (TA.picker.statusText:GetText() or "") == "",
    "RpTradeAd postBtnVisual during combat: the one note, no wrong reason beside it")
  TA.picker.frame:Hide()

  -- Re-open CookingUI & FirstAidUI in combat and click visual buttons -> zero blocked/errors!
  COOK.open()
  FakeGame.click(c, COOK.window.campfireBtn, "LeftButton")
  FakeGame.click(c, COOK.window.openCookBtn, "LeftButton")
  COOK.window.frame:Hide()

  FA.open()
  FakeGame.click(c, FA.window.openProfBtn, "LeftButton")
  FA.window.frame:Hide()

  assertClean(c, "section 2 combat move + close + fallback clicks")

  -- ============================================================================
  -- 3. Leave Combat -> Reopen All Windows -> Overlays Re-Arm & Fire Macros Cleanly
  -- ============================================================================
  FakeGame.leaveCombat(c)
  run(0.5)

  -- Re-open CookingUI -> Campfire overlay re-armed & fires /use item:279962
  COOK.open()
  tick(c, 0.4)
  local campOv = c.env.FantasyForceCookCampfireBtn
  check(campOv:IsShown(), "CookingUI Campfire overlay shown after combat")
  check(campOv:GetAttribute("macrotext") == "/use item:279962", "Campfire overlay macrotext re-armed: " .. tostring(campOv:GetAttribute("macrotext")))
  local uses0 = #(c.uses or {})
  FakeGame.click(c, campOv, "LeftButton")
  check(#(c.uses or {}) == uses0 + 1 and c.uses[#c.uses].item == "item:279962", "Campfire overlay fires /use item:279962 after combat")

  -- Re-open ProfStudio Enchanting -> Disenchant overlay shown & casts Disenchant
  PS.open("enchanting")
  c.openCraft({ prof = "Enchanting", skill = 300, max = 300, list = ENCHANT_RECIPES })
  tick(c, 0.4)
  local disOv = c.env.FantasyForceProfAction_enchanting
  check(disOv:IsShown() and disOv:GetAttribute("type") == "spell" and disOv:GetAttribute("spell") == "Disenchant",
    "Disenchant overlay re-armed & shown after combat")
  local casts0 = #(c.casts or {})
  FakeGame.click(c, disOv, "LeftButton")
  check(#(c.casts or {}) == casts0 + 1 and c.casts[#c.casts].spell == "Disenchant", "Disenchant overlay casts Disenchant after combat")

  -- Re-open FishingMode -> Bait1 & Close overlays re-armed & fire cleanly
  FM.showTacklebox()
  tick(c, 0.4)
  local b1Ov = c.env.FantasyForceFishBait1
  check(b1Ov:IsShown() and b1Ov:GetAttribute("macrotext") == "/use item:6533\n/use 16", "Bait1 overlay re-armed after combat")
  local u1 = #(c.uses or {})
  FakeGame.click(c, b1Ov, "LeftButton")
  check(#(c.uses or {}) == u1 + 2 and c.uses[u1 + 1].item == "item:6533", "Bait1 overlay fires bait macro after combat")

  local closeOv = c.env.FantasyForceFishCloseBtn
  check(closeOv:IsShown(), "FishingMode Close overlay shown after combat")
  FakeGame.click(c, closeOv, "LeftButton")
  check(not FM.active and not FM.frame:IsShown(), "FishingMode Close overlay exits Fishing Mode cleanly after combat")

  -- Re-open RpTradeAd -> Post overlay re-armed with town-swap macro & swaps Look + posts ad!
  c.opts.outfit = 10
  TA.openPicker("Enchanting")
  tick(c, 0.2)
  local postOv = c.env.FantasyForceTradeAdPostBtn
  check(postOv:IsShown(), "RpTradeAd Post overlay shown after combat")
  check(tostring(postOv:GetAttribute("macrotext")):find("/equipset [nocombat,resting] Enchanter", 1, true) ~= nil,
    "RpTradeAd Post overlay re-armed with Enchanting town-swap macro: " .. tostring(postOv:GetAttribute("macrotext")))
  local said1 = #(c.said or {})
  FakeGame.click(c, postOv, "LeftButton")
  check(c.opts.outfit == 30, "RpTradeAd Post overlay swaps Look to Mystic Robes (30) after combat")
  check(#(c.said or {}) == said1 + 1, "RpTradeAd Post overlay posts ad after combat")

  assertClean(c, "section 3 post-combat re-arm & execute")
end

-- ============================================================================
-- 4. First-Time Window Creation INSIDE Combat + Deferred Overlay Creation
-- ============================================================================
do
  local c = mk()
  local COOK = c.ns.cookingUI
  local FA = c.ns.firstAidUI
  local PS = c.ns.profStudio
  local FM = c.ns.fishingMode
  local TA = c.ns.rpTradeAd

  -- Enter combat BEFORE any of the 5 windows have ever been constructed
  FakeGame.enterCombat(c)

  COOK.open()
  FA.open()
  PS.open("enchanting")
  FM.showTacklebox()
  TA.openPicker("Enchanting")

  -- Overlays must NOT have been created during combat lockdown
  check(c.env.FantasyForceCookCampfireBtn == nil, "Campfire overlay deferred during combat")
  check(c.env.FantasyForceOpenFirstAidBtn == nil, "FirstAid Open overlay deferred during combat")
  check(c.env.FantasyForceProfAction_enchanting == nil, "Disenchant overlay deferred during combat")
  check(c.env.FantasyForceFishCloseBtn == nil, "Fishing Close overlay deferred during combat")
  check(c.env.FantasyForceTradeAdPostBtn == nil, "TradeAd Post overlay deferred during combat")

  -- All 5 windows must move & close cleanly in combat
  for _, win in ipairs({ COOK.window.frame, FA.window.frame, PS.windows.enchanting.frame, FM.frame, TA.picker.frame }) do
    win:StartMoving()
    win:StopMovingOrSizing()
    auditWindowClean(c, win, "first-time combat window")
  end
  assertClean(c, "section 4 inside-combat creation")

  -- Leave combat -> deferred overlays lazily created on UIParent, aligned, and shown (re-open exclusive prof windows to verify theirs too)!
  FakeGame.leaveCombat(c)
  run(0.5)
  check(c.env.FantasyForceOpenProf_enchanting ~= nil and c.env.FantasyForceOpenProf_enchanting:IsShown(), "Enchanting Open overlay lazily created after combat")
  check(c.env.FantasyForceFishCloseBtn ~= nil and c.env.FantasyForceFishCloseBtn:IsShown(), "Fishing Close overlay lazily created after combat")
  check(c.env.FantasyForceTradeAdPostBtn ~= nil and c.env.FantasyForceTradeAdPostBtn:IsShown(), "TradeAd Post overlay lazily created after combat")
  COOK.open()
  check(c.env.FantasyForceCookCampfireBtn ~= nil and c.env.FantasyForceCookCampfireBtn:IsShown(), "Campfire overlay lazily created after combat")
  FA.open()
  check(c.env.FantasyForceOpenFirstAidBtn ~= nil and c.env.FantasyForceOpenFirstAidBtn:IsShown(), "FirstAid Open overlay lazily created after combat")
  check(TA.picker.postBtn == c.env.FantasyForceTradeAdPostBtn, "TA.picker.postBtn upgraded to lazy overlay via onCreated")
  check(FM.closeBtn == c.env.FantasyForceFishCloseBtn, "FM.closeBtn upgraded to lazy overlay via onCreated")
  assertClean(c, "section 4 post-combat lazy creation")
end

-- ============================================================================
-- 5. All Professions (ProfThemes.lua): the same, with every button of its cards
-- ============================================================================
do
  local c = mk()
  local O = c.ns.profOverview
  -- not opened in a fight, nor anything of it made in one
  FakeGame.enterCombat(c)
  check(O.open() == false and O.window == nil, "All Professions doesn't open in a fight")
  FakeGame.leaveCombat(c)
  check(O.open(), "All Professions opens")
  local function each(fn)
    local n = 0
    for _, card in pairs(O.cards) do
      for _, b in ipairs(card.acts) do
        if b:IsShown() then
          n = n + 1
          fn(b, c.ns.btnSkin.getSecureOverlay(b), "All Professions " .. card.def.key .. " " .. b.act.label)
        end
      end
    end
    return n
  end
  auditWindowClean(c, O.window.frame, "All Professions")
  check(each(function(b, ov, label)
    assertOverlayParentAndAnchors(c, ov, label)
    check(ov:IsShown(), label .. ": shown")
    assertAligned(c, ov, b, label)
  end) >= 8, "Alchemy, Tailoring, Enchanting's two, Cooking's two, First Aid's and Fishing's two")
  -- a fight: hidden before it locks, and the window moves and closes
  FakeGame.enterCombat(c)
  each(function(_, ov, label) check(not ov:IsShown(), label .. ": hidden in a fight") end)
  O.window.frame:StartMoving()
  O.window.frame:StopMovingOrSizing()
  O.window.drag._scripts.OnDragStop(O.window.drag)
  auditWindowClean(c, O.window.frame, "All Professions in a fight")
  FakeGame.click(c, O.window.closeBtn)
  check(not O.isOpen(), "closed in a fight")
  FakeGame.leaveCombat(c)
  O.open()
  each(function(b, ov, label)
    check(ov:IsShown(), label .. ": back after it")
    assertAligned(c, ov, b, label .. " after it")
  end)
  assertClean(c, "section 5 All Professions")
end

-- ============================================================================
-- 6. RC25 Task 3: Main Panel (ui.makeChrome), ui.popup & Tithe CloseButtons Hide in Combat
-- ============================================================================
do
  local c = mk()
  c.ns.ff.panel.open("Crafts")
  local mainF = c.ns.ff.panel.frame
  local pop = c.ns.ff.ui.popup(c.env.UIParent, 200, 120)
  pop:Show()
  local titheP = c.ns.tithe and c.ns.tithe.makeMailPanel and c.ns.tithe.makeMailPanel()
  if titheP then titheP:Show() end

  FakeGame.enterCombat(c)
  check(mainF and mainF:IsShown() and mainF.CloseButton ~= nil, "Main FantasyForce panel open with CloseButton in combat")
  check(mainF.CloseButton:GetFrameLevel() > mainF:GetFrameLevel(), "Main panel CloseButton raised above frame level")
  FakeGame.click(c, mainF.CloseButton, "LeftButton")
  check(not mainF:IsShown(), "Task 3: clicking main FantasyForce CloseButton hides cleanly during combat")

  check(pop:IsShown() and pop.close ~= nil, "ui.popup shown with close button")
  FakeGame.click(c, pop.close, "LeftButton")
  check(not pop:IsShown(), "Task 3: clicking ui.popup CloseButton hides cleanly during combat")

  if titheP then
    check(titheP:IsShown() and titheP.close ~= nil, "Tithe mail panel shown with close button")
    FakeGame.click(c, titheP.close, "LeftButton")
    check(not titheP:IsShown(), "Task 3: clicking Tithe mail panel CloseButton hides cleanly during combat")
  end
  FakeGame.leaveCombat(c)
  check(#c.blocked == 0 and #c.errors == 0 and #FakeGame.tainted(c) == 0,
    "Task 3 combat CloseButtons: zero blocked, zero errors, zero taint")
end

print("combat-safe-windows: all checks passed")
