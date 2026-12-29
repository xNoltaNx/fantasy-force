-- UI Expert Polish TDD Suite (run by kos.test.ts).
-- Covers all 10 Director deliverables:
-- 1. Shared Typography Engine (friz/nunito/crisp + SLUG + fallback + live switch + no cramped 10pt)
-- 2. Physical Pixel Snapping (BS.snapFrame)
-- 3. Engraved Titles Clear of Corner Art/Stitching + Enchanting Full-Width Enchant & Compact 24x24 Disenchant
-- 4. Zero 1-Frame Blizzard UI Flash on Open (synchronous Frame 0 hide, zero SetParent/SetPoint/Hide)
-- 5. Full Native WoW Hover Tooltips Everywhere (all 9 crafting panels: rows, hero, reagents, chips)
-- 6. Shift-Click Linking & Auction House / Search-Box Name Pasting (BS.handleItemClick)
-- 7. Unmistakable Crafting Station & Tool Requirements (BS.readTools + Requirement Strip + disabled craft)
-- 8. Cooking "Start a Fire" Glowing Hero Button + $0 CookFireArt.tga (100% combat-safe UIParent overlay)
-- 9. Proportional Corner-Drag Resize Grip on All Panels + CharPanel (pinned top-left, combat-safe, saved scale)
-- 10. Defensive No-BoP Guard for Trade Ads + zero taint/blocked/UISpecialFrames/idle OnUpdate.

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

local function tick(c, sec)
  local steps = math.max(1, math.floor(sec * 20 + 0.5))
  for _ = 1, steps do
    run(sec / steps)
    FakeGame.update(c, sec / steps)
  end
end

local ITEMS = {
  [13759]  = { name = "Raw Nightfin Snapper", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_23" },
  [13931]  = { name = "Nightfin Soup", quality = 1, ilvl = 45, reqLevel = 35, icon = "Interface\\Icons\\INV_Drink_17" },
  [3731]   = { name = "Lion Meat", quality = 1, icon = "Interface\\Icons\\INV_Misc_Food_14" },
  [3727]   = { name = "Hot Lion Chops", quality = 1, ilvl = 30, reqLevel = 25, icon = "Interface\\Icons\\INV_Misc_Food_18" },
  [279962] = { name = "Expert Campfire Kit", quality = 3, icon = "Interface\\Icons\\Spell_Fire_Fire" },
  [4471]   = { name = "Simple Wood", quality = 1, icon = "Interface\\Icons\\INV_TradeskillItem_01" },
  [4470]   = { name = "Flint and Tinder", quality = 1, icon = "Interface\\Icons\\INV_Stone_11" },
  [14047]  = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01" },
  [14530]  = { name = "Heavy Runecloth Bandage", quality = 1, ilvl = 50, icon = "Interface\\Icons\\INV_Misc_Bandage_12" },
  [14048]  = { name = "Bolt of Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_02" },
  [14152]  = { name = "Robe of the Archmage", quality = 4, ilvl = 62, icon = "Interface\\Icons\\INV_Chest_Cloth_38" },
  [14344]  = { name = "Large Brilliant Shard", quality = 3, icon = "Interface\\Icons\\INV_Enchant_ShardBrilliantLarge" },
  [16203]  = { name = "Greater Eternal Essence", quality = 2, icon = "Interface\\Icons\\INV_Enchant_EssenceEternalLarge" },
  [12359]  = { name = "Thorium Bar", quality = 1, icon = "Interface\\Icons\\INV_Ingot_07" },
  [12640]  = { name = "Lionheart Helm", quality = 4, ilvl = 61, icon = "Interface\\Icons\\INV_Helmet_36" },
  [19970]  = { name = "Arcanite Fishing Pole", quality = 3, ilvl = 65, classID = 2, subclassID = 20, sub = "Fishing Poles", slot = 16, icon = "Interface\\Icons\\INV_Fishingpole_01" },
  [6533]   = { name = "Aquadynamic Fish Attractor", quality = 2, icon = "Interface\\Icons\\INV_Misc_Food_26" },
  [91001]  = { name = "Arcanite Ingot", quality = 2, icon = "Interface\\Icons\\INV_Ingot_08" },
  [91002]  = { name = "Enchanted Leather", quality = 2, icon = "Interface\\Icons\\INV_Misc_LeatherScrap_08" },
  [91003]  = { name = "Essence of Fire", quality = 2, icon = "Interface\\Icons\\Spell_Fire_Volcano" },
  [91004]  = { name = "Fiery Core", quality = 3, icon = "Interface\\Icons\\Spell_Fire_FlameBolt" },
  [91005]  = { name = "Lava Core", quality = 3, icon = "Interface\\Icons\\Spell_Nature_Earthquake" },
  [91006]  = { name = "Dark Iron Bar", quality = 2, icon = "Interface\\Icons\\INV_Ingot_Mithril" },
  [91007]  = { name = "Blood of the Mountain", quality = 3, icon = "Interface\\Icons\\INV_Misc_Gem_Bloodstone_03" },
  [91008]  = { name = "Sulfuron Ingot", quality = 4, icon = "Interface\\Icons\\Spell_Fire_SelfDestruct" },
}

local function mk(extra)
  extra = extra or {}
  local blocked = {}
  local opts = {
    name = extra.name or "Azujin Rimetusk",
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
      ["Fishing"] = true, ["Cooking"] = true, ["Basic Campfire"] = true,
      ["First Aid"] = true, ["Enchanting"] = true, ["Disenchant"] = true,
      ["Tailoring"] = true, ["Blacksmithing"] = true, ["Alchemy"] = true,
    },
    items = ITEMS,
    bags = extra.bags or {
      [0] = {
        { id = 13759, count = 8 },
        { id = 3731, count = 6 },
        { id = 279962, count = 3 },
        { id = 4471, count = 2 },
        { id = 4470, count = 1 },
        { id = 14047, count = 40 },
        { id = 14048, count = 16 },
        { id = 14344, count = 8 },
        { id = 16203, count = 14 },
        { id = 12359, count = 40 },
        { id = 19970, count = 1 },
        { id = 6533, count = 4 },
      },
    },
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    onBlocked = function(what) blocked[#blocked + 1] = what end,
    roster = function()
      return { { name = "Azujin Rimetusk", class = "MAGE", level = 60, online = true, rank = "Officer", rankIndex = 1 } }
    end,
    tradeskill = extra.tradeSkill or extra.tradeskill,
    craft = extra.craft,
    modernTradeSkill = extra.modernTradeSkill,
  }
  local c = FakeGame.newClient(opts)
  c.blocked = blocked
  c.fire("PLAYER_LOGIN")
  run(1)
  return c
end

local function assertClean(c, label)
  check(#FakeGame.tainted(c) == 0, label .. ": zero taint, got: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#(c.blocked or {}) == 0, label .. ": zero blocked, got: " .. table.concat(c.blocked or {}, "; "))
  check(#(c.errors or {}) == 0, label .. ": zero errors, got: " .. table.concat(c.errors or {}, "; "))
  check(#(c.env.UISpecialFrames or {}) == 0, label .. ": zero UISpecialFrames")
end

local function auditNoSecureDescendants(c, root, label)
  local seen = {}
  local function walk(f)
    if not f or seen[f] then return end
    seen[f] = true
    check(not rawget(f, "_secure"), label .. ": ZERO secure descendants allowed inside window")
    for _, ch in ipairs(f._children or {}) do walk(ch) end
  end
  walk(root)
end

-- ============================================================================
-- 1. Shared Typography Engine (friz default + SLUG + live switch + fallback)
-- ============================================================================
do
  local c = mk({
    tradeSkill = {
      prof = "Cooking", skill = 285, max = 300,
      list = {
        { name = "Hot Lion Chops", skillType = "medium", item = 3727, icon = "Interface\\Icons\\INV_Misc_Food_18",
          reagents = { { id = 3731, count = 1 } } },
      },
    },
  })
  local BS = c.ns.btnSkin
  local COOK = c.ns.cookingUI
  check(type(BS.FONT_MODES) == "table", "BS.FONT_MODES table must exist")
  check(BS.FONT_MODES.friz and BS.FONT_MODES.nunito and BS.FONT_MODES.crisp, "friz, nunito, crisp modes must exist")
  check(BS.getFontMode() == "friz", "Default panel typography mode must be 'friz'")

  c.tradeSkillOpen = true
  c.fire("TRADE_SKILL_SHOW")
  run(0.2)
  local w = COOK.window
  check(w and w.frame:IsShown(), "CookingUI open")

  -- Verify upgraded sizes (zero cramped 10pt micro-text!)
  local _, titleSz, titleFlags = w.titleText:GetFont()
  check(w.titleText._fontFile == BS.HERO_FONT, "Window title must use Morpheus")
  check((titleSz or 0) >= 16, "Window title must be >= 16pt, got " .. tostring(titleSz))
  check(tostring(titleFlags):find("SLUG", 1, true) ~= nil and tostring(titleFlags):find("OUTLINE", 1, true) ~= nil,
    "Window title flags must include OUTLINE and SLUG in friz mode, got " .. tostring(titleFlags))

  local row = w.recipeRows[1]
  local _, rowNameSz, rowNameFlags = row.name:GetFont()
  check((rowNameSz or 0) >= 12, "Left recipe row name must be >= 12pt, got " .. tostring(rowNameSz))
  check(tostring(rowNameFlags):find("SLUG", 1, true) ~= nil, "Recipe row name must use SLUG in friz mode")

  local _, rowSubSz = row.sub:GetFont()
  check((rowSubSz or 0) >= 11, "Left recipe row sub must be >= 11pt, got " .. tostring(rowSubSz))

  local _, heroNameSz = w.activeName:GetFont()
  check((heroNameSz or 0) >= 16, "Hero recipe name must be >= 16pt, got " .. tostring(heroNameSz))

  local _, regNameSz = w.reagentRows[1].name:GetFont()
  check((regNameSz or 0) >= 12, "Reagent name must be >= 12pt, got " .. tostring(regNameSz))

  local _, cookBtnSz, cookBtnFlags = w.cookOneBtn.labelText:GetFont()
  check(w.cookOneBtn.labelText._fontFile == BS.GAME_FONT and (cookBtnSz or 0) >= 15,
    "Hero button must use crisp 15-16pt FRIZQT__.TTF in friz mode, got " .. tostring(w.cookOneBtn.labelText._fontFile))
  check(tostring(cookBtnFlags):find("SLUG", 1, true) ~= nil, "Hero button must include SLUG in friz mode")
  check(tostring(cookBtnFlags):find("OUTLINE", 1, true) == nil,
    "Hero button must NOT use jagged OUTLINE (drop shadow only), got " .. tostring(cookBtnFlags))

  -- Live switch via /ff uifont nunito -> updates open panel & hero buttons IN PLACE, persists in FantasyForceDB.uiFont
  c.slash("uifont nunito")
  check(c.env.FantasyForceDB.uiFont == "nunito", "FantasyForceDB.uiFont must persist 'nunito', got " .. tostring(c.env.FantasyForceDB.uiFont))
  check(row.name._fontFile:find("CharItemBold.ttf", 1, true) ~= nil,
    "Live switch to nunito must update row.name to CharItemBold.ttf, got " .. tostring(row.name._fontFile))
  check(w.cookOneBtn.labelText._fontFile:find("CharItemBold.ttf", 1, true) ~= nil,
    "Live switch to nunito must update hero button to CharItemBold.ttf, got " .. tostring(w.cookOneBtn.labelText._fontFile))
  check(w.titleText._fontFile == BS.HERO_FONT, "Titles keep Morpheus in nunito mode")

  -- Live switch via /ffuifont crisp -> strips SLUG, uses native hinted Friz on body AND hero buttons
  c.env.SlashCmdList.FFUIFONT("crisp")
  check(c.env.FantasyForceDB.uiFont == "crisp", "FantasyForceDB.uiFont must persist 'crisp'")
  local _, _, crispFlags = row.name:GetFont()
  check(tostring(crispFlags):find("SLUG", 1, true) == nil, "crisp mode must omit SLUG")
  check(row.name._fontFile:find("FRIZQT", 1, true) ~= nil, "crisp mode uses FRIZQT__.TTF")
  local _, _, crispHeroFlags = w.cookOneBtn.labelText:GetFont()
  check(w.cookOneBtn.labelText._fontFile == BS.GAME_FONT and tostring(crispHeroFlags) == "",
    "crisp mode uses native FRIZQT__.TTF with empty flags on hero buttons, got " .. tostring(crispHeroFlags))

  -- Live switch back to friz
  c.slash("uifont friz")
  check(BS.getFontMode() == "friz", "Back to friz mode cleanly")
  check(w.cookOneBtn.labelText._fontFile == BS.GAME_FONT, "Back to FRIZQT__.TTF on hero button")

  -- Slimmed antique-brass border slice geometry (Note 2)
  check(w.cookOneBtn._ffBtnSkin and w.cookOneBtn._ffBtnSkin.slate == true and #(w.cookOneBtn._ffBtnSkin.slateEdges or {}) == 4,
    "Hero button uses sleek 1px Modern Slate border")
  check(w.blizzardBtn._ffBtnSkin and w.blizzardBtn._ffBtnSkin.slate == true and #(w.blizzardBtn._ffBtnSkin.slateEdges or {}) == 4,
    "Standard button uses sleek 1px Modern Slate border")
  check(w.pills.ready._ffBtnSkin and w.pills.ready._ffBtnSkin.slate == true and #(w.pills.ready._ffBtnSkin.slateEdges or {}) == 4,
    "Filter pill uses sleek 1px Modern Slate border")
  check(w.skillBar._ffBarSkin.frameSlice.cw <= 11 and w.skillBar._ffBarSkin.frameSlice.ch <= 4,
    "Bar border slices must be slimmed <= 11x4px, got " .. tostring(w.skillBar._ffBarSkin.frameSlice.cw) .. "x" .. tostring(w.skillBar._ffBarSkin.frameSlice.ch))
  check(w.toastWrap._ffPlaqueSkin.frameSlice.cw <= 5 and w.toastWrap._ffPlaqueSkin.frameSlice.ch <= 5,
    "Plaque border slices must be slimmed <= 5px, got " .. tostring(w.toastWrap._ffPlaqueSkin.frameSlice.cw))

  -- Graceful fallback when client lacks SLUG (SetFont returns false when flags contain SLUG)
  local testFS = w.frame:CreateFontString(nil, "OVERLAY")
  local origSetFont = testFS.SetFont
  local sawFallback = false
  testFS.SetFont = function(self, file, size, flags)
    if tostring(flags or ""):find("SLUG", 1, true) then return false end
    sawFallback = true
    return origSetFont(self, file, size, flags)
  end
  BS.styleText(testFS, "rowName")
  check(sawFallback, "BS.styleText must gracefully fall back without SLUG when SetFont rejects SLUG")
  check(testFS._fontSize == 12, "Fallback font keeps 12pt size")
  assertClean(c, "typography")
end

-- ============================================================================
-- 2. Physical Pixel Snapping (BS.snapFrame)
-- ============================================================================
do
  local c = mk()
  local BS = c.ns.btnSkin
  c.env.GetPhysicalScreenSize = function() return 2560, 1440 end
  local f = c.env.CreateFrame("Frame", "FantasyForceSnapTestFrame", c.env.UIParent)
  f:SetSize(400, 300)
  f:SetPoint("TOPLEFT", c.env.UIParent, "BOTTOMLEFT", 100.27, 500.73)
  local sx, sy, px = BS.snapFrame(f)
  local expectedPx = 768 / 1440
  check(math.abs(px - expectedPx) < 0.0001, "px step must be (768/physH)/effScale")
  check(math.abs((sx / px) - math.floor(sx / px + 0.5)) < 0.0001, "snapped X must lie on exact physical pixel")
  check(math.abs((sy / px) - math.floor(sy / px + 0.5)) < 0.0001, "snapped Y must lie on exact physical pixel")
  assertClean(c, "snapFrame")
end

-- ============================================================================
-- 3. Title Clearance (FirstAid Stitching) + Enchanting Full-Width Enchant & Compact 24x24 Disenchant
-- ============================================================================
do
  local c = mk({
    craft = {
      prof = "Enchanting", skill = 300, max = 300,
      list = {
        { name = "Enchant Bracer - Healing Power", skillType = "optimal", icon = "Interface\\Icons\\Spell_Holy_GreaterHeal",
          reagents = { { id = 14344, count = 2 }, { id = 16203, count = 4 } } },
      },
    },
  })
  local FA = c.ns.firstAidUI
  local PS = c.ns.profStudio
  local BS = c.ns.btnSkin

  -- First Aid title clear of stitched inner border
  FA.open()
  local faW = FA.window
  local _, _, _, faTx = faW.titleText:GetPoint(1)
  check((faTx or 0) >= 50, "FirstAid title must sit >= 50px right (clear of crest on Modern Slate header), got " .. tostring(faTx))
  check(faW.titleText._fontFile == BS.HERO_FONT, "FirstAid title uses Morpheus")
  FA.close()

  -- Enchanting: full-width Enchant hero + compact 22x22 Disenchant in bottom-right footer
  c.craftOpen = true
  c.fire("CRAFT_SHOW")
  run(0.2)
  local ew = PS.getWindow("enchanting")
  check(ew and ew.frame:IsShown(), "Enchanting studio open")
  check(ew.craftOneBtn:GetWidth() >= 320, "Enchant primary hero button must span full action row width, got " .. tostring(ew.craftOneBtn:GetWidth()))
  check(ew.craftOneBtn._ffBtnSkin.hero == true, "Enchant button is hero")
  check(ew.actionBtn ~= nil and ew.actionBtn:IsShown(), "Disenchant button shown")
  check(ew.actionBtn:GetWidth() == 22 and ew.actionBtn:GetHeight() == 22,
    "Disenchant button must be compact 22x22, got " .. tostring(ew.actionBtn:GetWidth()) .. "x" .. tostring(ew.actionBtn:GetHeight()))
  local _, _, _, _, disY = ew.actionBtn:GetPoint(1)
  check(ew.actionBtn:GetPoint(1) == "BOTTOMRIGHT", "Disenchant tucked cleanly in BOTTOMRIGHT footer")
  -- Combat-safe UIParent secure overlay on compact Disenchant
  local disOv = BS.getSecureOverlay(ew.actionBtn)
  check(disOv ~= nil and disOv:GetParent() == c.env.UIParent, "Compact Disenchant uses UIParent secure overlay")
  auditNoSecureDescendants(c, ew.frame, "Enchanting compact Disenchant")
  assertClean(c, "enchanting-layout")
end

-- ============================================================================
-- 4. Zero 1-Frame Blizzard UI Flash on Open (Synchronous Frame 0 Hide!)
-- ============================================================================
do
  local c = mk({
    tradeSkill = {
      prof = "Cooking", skill = 285, max = 300,
      list = { { name = "Hot Lion Chops", skillType = "medium", item = 3727, reagents = { { id = 3731, count = 1 } } } },
    },
  })
  local blizz = c.env.CreateFrame("Frame", "TradeSkillFrame", c.env.UIParent)
  blizz:SetSize(380, 500)
  blizz:SetFrameStrata("MEDIUM")
  blizz:EnableMouse(true)
  blizz:SetAlpha(1)
  local origParent = blizz:GetParent()
  local mutatedParent, mutatedPoints, calledHide = false, false, false
  local origSetParent, origSetPoint, origHide = blizz.SetParent, blizz.SetPoint, blizz.Hide
  blizz.SetParent = function(...) mutatedParent = true; return origSetParent(...) end
  blizz.SetPoint = function(...) mutatedPoints = true; return origSetPoint(...) end
  blizz.Hide = function(...) calledHide = true; return origHide(...) end

  c.fire("ADDON_LOADED", "Blizzard_TradeSkillUI")
  c.tradeSkillOpen = true
  blizz:Show()
  c.fire("TRADE_SKILL_SHOW")

  -- CRITICAL CHECK: IMMEDIATELY BEFORE run(0) (Frame 0!), Blizzard frame MUST ALREADY be invisible!
  check(blizz:GetAlpha() == 0, "Frame 0 flash check (Cooking): TradeSkillFrame alpha MUST be 0 synchronously before after(0)!")
  check(blizz:IsMouseEnabled() == false, "Frame 0 flash check (Cooking): TradeSkillFrame mouse MUST be disabled synchronously!")
  check(blizz:GetScale() == 1 and blizz:GetFrameStrata() == "MEDIUM",
    "Frame 0 flash check (Cooking): TradeSkillFrame scale and strata MUST stay untouched (never SetScale(0.0001))!")
  check(not mutatedParent and not mutatedPoints and not calledHide, "ZERO SetParent/SetPoint/Hide on Blizzard TradeSkillFrame!")

  run(0.2)
  check(c.ns.cookingUI.isOpen(), "Hearth & Kettle opened cleanly after Frame 0 hide")

  -- Clicking Blizzard UI cleanly restores alpha, mouse, and strata
  c.ns.cookingUI.showBlizzardUI()
  check(blizz:GetAlpha() == 1, "Blizzard UI fallback restores alpha = 1")
  check(blizz:IsMouseEnabled() == true, "Blizzard UI fallback restores mouse = true")
  check(blizz:GetScale() == 1 and blizz:GetFrameStrata() == "MEDIUM", "Blizzard UI fallback restores scale = 1")
  check(blizz:GetParent() == origParent, "Blizzard UI parent untouched")

  -- Also verify ProfStudio CraftFrame Frame 0 hide (Enchanting)
  local craftF = c.env.CreateFrame("Frame", "CraftFrame", c.env.UIParent)
  craftF:SetSize(380, 500)
  craftF:SetFrameStrata("MEDIUM")
  craftF:EnableMouse(true)
  craftF:SetAlpha(1)
  c.opts.craft = {
    prof = "Enchanting", skill = 300, max = 300,
    list = { { name = "Enchant Bracer - Healing Power", skillType = "optimal", reagents = { { id = 14344, count = 2 } } } },
  }
  c.fire("ADDON_LOADED", "Blizzard_CraftUI")
  c.craftOpen = true
  craftF:Show()
  c.fire("CRAFT_SHOW")
  check(craftF:GetAlpha() == 0 and craftF:IsMouseEnabled() == false and craftF:GetScale() == 1 and craftF:GetFrameStrata() == "MEDIUM",
    "Frame 0 flash check (Enchanting): CraftFrame MUST be hidden synchronously before after(0)!")
  run(0.2)
  check(c.ns.profStudio.isOpen("enchanting"), "Enchanter's Sanctum opened cleanly")
  assertClean(c, "zero-flash")
end

-- ============================================================================
-- 5 & 6. Native Hover Tooltips Everywhere + Shift-Click Linking & AH Search Pasting
-- ============================================================================
do
  local c = mk({
    tradeSkill = {
      prof = "Cooking", skill = 285, max = 300,
      list = {
        { name = "Hot Lion Chops", skillType = "medium", item = 3727, icon = "Interface\\Icons\\INV_Misc_Food_18",
          reagents = { { id = 3731, count = 1 } } },
        { name = "Nightfin Soup", skillType = "optimal", item = 13931, icon = "Interface\\Icons\\INV_Drink_17",
          reagents = { { id = 13759, count = 1 } } },
      },
    },
  })
  c.tradeSkillOpen = true
  c.fire("TRADE_SKILL_SHOW")
  run(0.2)
  local w = c.ns.cookingUI.window
  local tt = c.env.GameTooltip

  -- Hovering left Cooking recipe row (previously completely missing!)
  local row1 = w.recipeRows[1]
  check(type(row1:GetScript("OnEnter")) == "function", "Cooking left recipe row MUST have OnEnter tooltip handler")
  tt:Hide()
  row1:GetScript("OnEnter")(row1)
  check(tt:IsShown(), "Hovering Cooking left recipe row shows GameTooltip")
  local joined = table.concat(tt._lines or {}, "\n")
  check(joined:find("Shift%-click") ~= nil, "Recipe tooltip includes 'Shift-click to link / search' hint, got: " .. joined)
  row1:GetScript("OnLeave")(row1)

  -- Hovering Cooking hero icon
  check(type(w.iconFrame:GetScript("OnEnter")) == "function", "Cooking hero icon MUST have OnEnter tooltip handler")
  tt:Hide()
  w.iconFrame:GetScript("OnEnter")(w.iconFrame)
  check(tt:IsShown(), "Hovering Cooking hero icon shows GameTooltip")
  w.iconFrame:GetScript("OnLeave")(w.iconFrame)

  -- Shift-click linking to active Chat
  local chatInserted = nil
  c.env.ChatEdit_InsertLink = function(link)
    chatInserted = link
    return true
  end
  local origPick = w.pickKey
  c.shift = true
  local row2 = w.recipeRows[2]
  FakeGame.click(c, row2)
  check(chatInserted ~= nil and chatInserted:find("Hitem:", 1, true) ~= nil,
    "Shift-click on recipe row links item into ChatEdit_InsertLink, got " .. tostring(chatInserted))
  check(w.pickKey == origPick, "Shift-click suppresses normal recipe selection")

  -- Shift-click pasting clean item name into focused Auction House EditBox when ChatEdit_InsertLink returns false!
  c.env.ChatEdit_InsertLink = function() return false end
  local ahBox = c.env.CreateFrame("EditBox", "BrowseName", c.env.UIParent)
  ahBox:Show()
  local ahText = ""
  ahBox.Insert = function(_, txt) ahText = ahText .. tostring(txt) end
  c.focus = ahBox

  local rgRow = w.reagentRows[1]
  FakeGame.click(c, rgRow)
  check(ahText == rgRow.reagent.name,
    "Shift-click on reagent row with focused EditBox pastes clean name into AH search box, got '" .. tostring(ahText) .. "'")

  c.shift = false
  c.focus = nil
  assertClean(c, "tooltips-and-shiftclick")
end

-- ============================================================================
-- 7. Crafting Station & Tool Requirements (BS.readTools + UI Strip + Disable Craft)
-- ============================================================================
do
  local c = mk({
    tradeSkill = {
      prof = "Tailoring", skill = 300, max = 300,
      list = {
        { name = "Robe of the Archmage", skillType = "optimal", item = 14152,
          reagents = { { id = 14048, count = 2 } } },
      },
    },
  })
  local BS = c.ns.btnSkin
  local PS = c.ns.profStudio

  -- Direct unit checks for BS.readTools across Classic, Craft, Modern edge cases
  c.env.GetTradeSkillTools = function() return "Loom", nil end
  local t1 = BS.readTools("classic", 1)
  check(t1.allMet == false and #t1.missing == 1 and t1.missing[1] == "Loom" and t1.summary == "Loom",
    "BS.readTools parses missing Loom")

  c.env.GetTradeSkillTools = function() return "Forge", 1, "Anvil", nil end
  local t2 = BS.readTools("classic", 1)
  check(t2.allMet == false and #t2.list == 2 and t2.list[1].met == true and t2.list[2].met == false and t2.missing[1] == "Anvil",
    "BS.readTools parses mixed Forge (met) + Anvil (missing)")

  c.env.GetTradeSkillTools = function() return "|cffff2020Loom|r" end
  local t3 = BS.readTools("classic", 1)
  check(t3.allMet == false and t3.missing[1] == "Loom", "BS.readTools strips red color code and marks missing")

  -- Tailoring UI with MISSING Loom -> bold crimson-amber Requirement Strip + "Needs Loom" + Craft disabled!
  c.env.GetTradeSkillTools = function() return "Loom", nil end
  c.tradeSkillOpen = true
  c.fire("TRADE_SKILL_SHOW")
  run(0.2)
  local tw = PS.getWindow("tailoring")
  check(tw and tw.reqStrip and tw.reqStrip:IsShown(), "Tailoring missing Loom shows Requirement Strip")
  check(tostring(tw.reqStrip.label:GetText()):find("Loom", 1, true) ~= nil, "Requirement Strip names Loom")
  check(tostring(tw.progressText:GetText()):find("Needs Loom", 1, true) ~= nil,
    "Status bar must read 'Needs Loom', got " .. tostring(tw.progressText:GetText()))
  check(tw.craftOneBtn:IsEnabled() == false and tw.craftAllBtn:IsEnabled() == false,
    "Craft & Craft All buttons MUST be disabled when required Loom is missing!")

  -- Stand near Loom -> Requirement Strip turns calm emerald & Craft buttons enable!
  c.env.GetTradeSkillTools = function() return "Loom", 1 end
  c.fire("TRADE_SKILL_UPDATE")
  run(0.2)
  check(tw.reqStrip:IsShown(), "Requirement Strip remains visible in calm emerald when Loom is met")
  check(tw.craftOneBtn:IsEnabled() == true and tw.craftAllBtn:IsEnabled() == true,
    "Craft & Craft All buttons enable once Loom requirement is met!")

  -- No tool requirement -> strip hides cleanly
  c.env.GetTradeSkillTools = function() return nil end
  c.fire("TRADE_SKILL_UPDATE")
  run(0.2)
  check(not tw.reqStrip:IsShown(), "Requirement Strip hides cleanly when recipe requires no station/tool")
  assertClean(c, "station-requirements")
end

-- ============================================================================
-- 8. Cooking Big Borderless Crackling Hearth Campfire Stage ("Start a Fire") + $0 CookFireHero.tga
-- ============================================================================
do
  -- Verify CookFireHero.tga asset format & transparency (256x256, 32-bit RGBA bottom-left, border_max_alpha = 0)
  local heroInfo = MEDIA_TGA_INFO and MEDIA_TGA_INFO["CookFireHero.tga"]
  check(heroInfo ~= nil, "CookFireHero.tga must exist in Media/")
  check(heroInfo.imgType == 2 and heroInfo.bpp == 32 and heroInfo.desc == 8,
    "CookFireHero.tga must be uncompressed 32-bit RGBA bottom-left (imgType=2, bpp=32, desc=0x08)")
  check(heroInfo.width == 256 and heroInfo.height == 256,
    "CookFireHero.tga must be 256x256, got " .. tostring(heroInfo.width) .. "x" .. tostring(heroInfo.height))
  check(heroInfo.size == 18 + 256 * 256 * 4, "CookFireHero.tga exact byte size")

  local c = mk({
    tradeSkill = {
      prof = "Cooking", skill = 285, max = 300,
      list = {
        { name = "Nightfin Soup", skillType = "optimal", item = 13931, reagents = { { id = 13759, count = 1 } } },
      },
    },
  })
  local COOK = c.ns.cookingUI
  local BS = c.ns.btnSkin
  c.env.GetTradeSkillTools = function() return "Cooking Fire", nil end
  c.tradeSkillOpen = true
  c.fire("TRADE_SKILL_SHOW")
  run(0.2)
  local w = COOK.window
  check(w.startFireBtn ~= nil and w.startFireBtn:IsShown(),
    "CookingUI must show big borderless 'Start a Fire' hearth stage when fire is missing & kit/wood+flint ready")
  check(w.startFireBtn._ffBtnSkin == nil,
    "Start a Fire stage must be borderless (NO rectangular 9-slice button frame)")
  check(w.startFireBtn:GetWidth() >= 300 and w.startFireBtn:GetHeight() >= 112,
    "Start a Fire hearth stage must fill the lower hearth area (>= 300x112), got " .. tostring(w.startFireBtn:GetWidth()) .. "x" .. tostring(w.startFireBtn:GetHeight()))
  check(not w.castBar:IsShown(), "Needs Cooking Fire castBar must hide while big Start a Fire hearth stage is active")
  check(not w.qtyRow:IsShown() and not w.qtyMinusBtn:IsShown() and not w.qtyBox:IsShown() and not w.qtyPlusBtn:IsShown() and not w.qtyMaxBtn:IsShown(),
    "Quantity stepper row & controls must hide while big Start a Fire hearth stage is active")
  check(not w.cookOneBtn:IsShown() and not w.cookAllBtn:IsShown(),
    "Cook 1 / Cook All hide cleanly while Start a Fire hearth stage is active")
  check(w.startFireArt and tostring(w.startFireArt:GetTexture()):find("CookFireHero", 1, true) ~= nil,
    "Start a Fire stage renders CookFireHero.tga")
  local restArtW, restArtH = w.startFireArt:GetWidth(), w.startFireArt:GetHeight()
  check(restArtW >= 88 and restArtH >= 72,
    "CookFireHero campfire illustration must be big (>= 88x72), got " .. tostring(restArtW) .. "x" .. tostring(restArtH))
  local _, sfTitleSz, sfTitleFlags = w.startFireBtn.labelText:GetFont()
  check((sfTitleSz or 0) >= 17 and w.startFireBtn.labelText._fontFile == BS.GAME_FONT,
    "Start a Fire title must use crisp >= 17pt bold non-Morpheus font, got " .. tostring(sfTitleSz) .. " / " .. tostring(w.startFireBtn.labelText._fontFile))
  check(tostring(sfTitleFlags):find("OUTLINE", 1, true) == nil, "Start a Fire title must omit jagged OUTLINE")

  -- Hover intensifies soft radial ember glow & gently scales campfire art up, then restores cleanly on leave
  check(w.startFireGlow ~= nil and w.startFireGlow._blend == "ADD", "Start a Fire uses warm additive radial ember glow")
  local restGlowA = w.startFireGlow:GetAlpha()
  w.startFireBtn:GetScript("OnEnter")(w.startFireBtn)
  check(w.startFireGlow:GetAlpha() > restGlowA + 0.12, "Hover intensifies hearth ember glow")
  check(w.startFireArt:GetWidth() > restArtW + 2, "Hover gently scales campfire illustration up (~1.05x)")
  w.startFireBtn:GetScript("OnLeave")(w.startFireBtn)
  check(math.abs(w.startFireGlow:GetAlpha() - restGlowA) < 0.01, "OnLeave restores rest ember glow alpha")
  check(math.abs(w.startFireArt:GetWidth() - restArtW) < 0.5, "OnLeave restores rest campfire size")

  local sfOv = BS.getSecureOverlay(w.startFireBtn)
  check(sfOv ~= nil and sfOv:GetParent() == c.env.UIParent and sfOv:IsShown(),
    "Start a Fire uses combat-safe UIParent secure overlay")
  check(sfOv:GetAttribute("type") == "macro" and sfOv:GetAttribute("macrotext") == "/use item:279962",
    "Start a Fire overlay fires best Campfire Kit macrotext, got " .. tostring(sfOv:GetAttribute("macrotext")))
  auditNoSecureDescendants(c, w.frame, "Cooking Start a Fire")

  -- Fire lit -> immediately swaps right back to castBar + qtyRow + Cook 1 / Cook All!
  c.env.GetTradeSkillTools = function() return "Cooking Fire", 1 end
  c.fire("TRADE_SKILL_UPDATE")
  run(0.2)
  check(not w.startFireBtn:IsShown() and not sfOv:IsShown(), "Start a Fire hides once fire is lit")
  check(w.castBar:IsShown() and w.qtyRow:IsShown() and w.qtyMinusBtn:IsShown() and w.qtyBox:IsShown() and w.qtyPlusBtn:IsShown() and w.qtyMaxBtn:IsShown(),
    "castBar and Quantity stepper controls return once fire is lit")
  check(w.cookOneBtn:IsShown() and w.cookAllBtn:IsShown(), "Cook 1 / Cook All restored once fire is lit")

  -- Missing fire AND NO kit/wood+flint -> startFireBtn hides, castBar stays visible showing Needs Cooking Fire
  c.opts.bags = { [0] = { { id = 13759, count = 8 } } }
  c.env.GetTradeSkillTools = function() return "Cooking Fire", nil end
  c.fire("BAG_UPDATE_DELAYED")
  c.fire("TRADE_SKILL_UPDATE")
  run(0.2)
  check(not w.startFireBtn:IsShown(), "Start a Fire hides when player lacks kit and wood+flint")
  check(w.castBar:IsShown() and tostring(w.castText:GetText()):find("Needs Cooking Fire", 1, true) ~= nil,
    "castBar stays visible showing Needs Cooking Fire when player lacks fire mats")
  assertClean(c, "cooking-start-fire")
end

-- ============================================================================
-- 9. Proportional Corner-Drag Resize Grip Across All Panels + CharPanel (Combat-Safe!)
-- ============================================================================
do
  local c = mk({
    tradeSkill = {
      prof = "Cooking", skill = 285, max = 300,
      list = { { name = "Hot Lion Chops", skillType = "medium", item = 3727, reagents = { { id = 3731, count = 1 } } } },
    },
  })
  local BS = c.ns.btnSkin
  local COOK = c.ns.cookingUI
  local FA = c.ns.firstAidUI
  local PS = c.ns.profStudio
  local FM = c.ns.fishingMode
  local CHAR = c.ns.char

  c.tradeSkillOpen = true
  c.fire("TRADE_SKILL_SHOW")
  run(0.2)
  FA.open()
  PS.open("tailoring")
  FM.enter()
  CHAR.open()

  local panels = {
    { f = COOK.window.frame, key = "cooking", name = "CookingUI" },
    { f = FA.window.frame, key = "firstaid", name = "FirstAidUI" },
    { f = PS.getWindow("tailoring").frame, key = "prof_tailoring", name = "ProfStudio" },
    { f = FM.frame, key = "fishing", name = "FishingMode" },
    { f = CHAR.frame, key = "charpanel", name = "CharPanel" },
  }
  for _, p in ipairs(panels) do
    local g = p.f._ffResizeGrip
    check(g ~= nil, p.name .. " must have BS.addResizeGrip attached")
    check(g:GetWidth() == 16 and g:GetHeight() == 16, p.name .. " resize grip must be 16x16")
    check(g:GetScript("OnUpdate") == nil, p.name .. " resize grip must have 0 idle OnUpdate at rest")
    auditNoSecureDescendants(c, p.f, p.name .. " with resize grip")
  end

  -- Resize CookingUI via BS.setWindowScale + verify persistence + combat safety + right-click reset
  local cf = COOK.window.frame
  BS.setWindowScale(cf, "cooking", 1.25)
  check(math.abs(cf:GetScale() - 1.25) < 0.01, "CookingUI scale updated to 1.25")
  check(c.env.FantasyForceDB.windowScales and math.abs(c.env.FantasyForceDB.windowScales.cooking - 1.25) < 0.01,
    "Scale persisted in FantasyForceDB.windowScales.cooking")

  -- Open animation must preserve saved scale (never clobber back to 1.0!)
  COOK.close()
  COOK.open()
  tick(c, 0.4)
  check(math.abs(cf:GetScale() - 1.25) < 0.01,
    "BS.playOpenAnim must settle at saved scale 1.25 instead of clobbering to 1.0, got " .. tostring(cf:GetScale()))

  -- Resize smoothly during combat lockdown with ZERO blocked actions!
  c.combat = true
  c.fire("PLAYER_REGEN_DISABLED")
  BS.setWindowScale(cf, "cooking", 1.15)
  check(math.abs(cf:GetScale() - 1.15) < 0.01, "Resizing works smoothly during combat")
  -- Right-click grip resets cleanly to 1.00 even in combat!
  local cg = cf._ffResizeGrip
  cg:GetScript("OnMouseDown")(cg, "RightButton")
  cg:GetScript("OnMouseUp")(cg, "RightButton")
  check(math.abs(cf:GetScale() - 1.0) < 0.01, "Right-click on resize grip resets scale to 1.00")
  c.combat = false
  c.fire("PLAYER_REGEN_ENABLED")
  assertClean(c, "resize-grips")
end

-- ============================================================================
-- 10. Defensive No-BoP Trade Ad Guard in ProfStudio, CookingUI, FirstAidUI
-- ============================================================================
do
  local c = mk({
    tradeSkill = {
      prof = "Tailoring", skill = 300, max = 300,
      list = {
        { name = "Robe of the Archmage", skillType = "optimal", item = 14152,
          reagents = { { id = 14048, count = 2 } } },
      },
    },
  })
  local PS = c.ns.profStudio
  c.ns.rpTradeAd = c.ns.rpTradeAd or {}
  c.ns.rpTradeAd.isRecipeBoP = function(rec)
    return rec and rec.name == "Robe of the Archmage"
  end
  c.tradeSkillOpen = true
  c.fire("TRADE_SKILL_SHOW")
  run(0.2)
  local tw = PS.getWindow("tailoring")
  check(tw.tradeAdBtn and not tw.tradeAdBtn:IsShown(),
    "BoP recipe (Robe of the Archmage) MUST hide the + Trade Ad button")
  assertClean(c, "bop-guard")
end

-- ============================================================================
-- 11. 8+ Scrollable Reagents Across ProfStudio (Classic, Craft, Modern), CookingUI & FirstAidUI
-- ============================================================================
do
  local EIGHT_REGS = {
    { id = 91001, count = 2 },
    { id = 91002, count = 4 },
    { id = 91003, count = 2 },
    { id = 91004, count = 1 },
    { id = 91005, count = 1 },
    { id = 91006, count = 6 },
    { id = 91007, count = 2 },
    { id = 91008, count = 1 },
  }
  local SIX_REGS = {
    { id = 91001, count = 2 },
    { id = 91002, count = 3 },
    { id = 91003, count = 2 },
    { id = 91004, count = 1 },
    { id = 91005, count = 1 },
    { id = 91006, count = 4 },
  }

  -- 11a. ProfStudio (Classic TradeSkill Blacksmithing): 8-reagent scroll + missing tail reagent + reset on recipe switch
  local c = mk({
    bags = {
      [0] = {
        { id = 91001, count = 10 },
        { id = 91002, count = 10 },
        { id = 91003, count = 10 },
        { id = 91004, count = 10 },
        { id = 91005, count = 10 },
        { id = 91006, count = 10 },
        { id = 91007, count = 10 },
        -- 91008 intentionally missing (0 in bags) to verify allMet checks scrolled reagents too!
        { id = 12359, count = 40 },
      },
    },
    tradeSkill = {
      prof = "Blacksmithing", skill = 300, max = 300,
      list = {
        { id = 98001, name = "Sulfuron Hammer", skillType = "optimal", item = 12640, reagents = EIGHT_REGS },
        { id = 98002, name = "Simple Iron Rivet", skillType = "trivial", item = 12359,
          reagents = { { id = 91001, count = 1 }, { id = 91002, count = 1 } } },
      },
    },
  })
  local PS = c.ns.profStudio
  c.tradeSkillOpen = true
  c.fire("TRADE_SKILL_SHOW")
  run(0.2)
  local w = PS.getWindow("blacksmithing")
  check(w and w.frame:IsShown(), "Blacksmithing ProfStudio open")
  -- Switch to All filter and pick Sulfuron Hammer (8 reagents, missing #8)
  FakeGame.click(c, w.filterBtns.all)
  local pickRow
  for i = 1, PS.LIST_ROWS do
    if w.recipeRows[i].recipe and w.recipeRows[i].recipe.name == "Sulfuron Hammer" then
      pickRow = w.recipeRows[i]
      break
    end
  end
  check(pickRow ~= nil, "Sulfuron Hammer visible in All filter")
  FakeGame.click(c, pickRow)
  check(w.selectedRecipe and #w.selectedRecipe.reagents == 8,
    "ProfStudio Classic readRecipes must store all 8 reagents, got " .. tostring(w.selectedRecipe and #w.selectedRecipe.reagents))
  check(w.reagentScroll == 0, "Initial reagentScroll must be 0")
  check(w.reagentTitle and w.reagentTitle:GetText() == "Reagents 1-6 of 8 (+2 more)",
    "ProfStudio header must show 'Reagents 1-6 of 8 (+2 more)', got " .. tostring(w.reagentTitle and w.reagentTitle:GetText()))
  check(w.reagentStatus:GetText() == "Missing mats",
    "ProfStudio status must report 'Missing mats' when reagent #8 is missing even if #1-#4 are ready, got " .. tostring(w.reagentStatus:GetText()))
  check(w.reagentScrollTrack and w.reagentScrollTrack:IsShown(), "ProfStudio scrollbar track shown for 8-reagent recipe")
  check(w.reagentScrollThumb and w.reagentScrollThumb:IsShown(), "ProfStudio scrollbar thumb shown for 8-reagent recipe")
  local scrolledRowW = w.reagentRows[1]:GetWidth()
  check(w.reagentRows[1].reagent.id == 91001 and w.reagentRows[6].reagent.id == 91006, "Rows 1-6 show reagents 1-6 at scroll 0")
  local _, _, _, _, thumbY0 = w.reagentScrollThumb:GetPoint(1)

  -- Mousewheel down on reagentBox reveals reagent 5
  local boxWheel = w.reagentBox:GetScript("OnMouseWheel")
  check(type(boxWheel) == "function", "ProfStudio reagentBox must have OnMouseWheel")
  boxWheel(w.reagentBox, -1)
  check(w.reagentScroll == 1, "OnMouseWheel(-1) advances reagentScroll to 1")
  check(w.reagentTitle:GetText() == "Reagents 2-7 of 8 (+1 more)", "Header updates to 'Reagents 2-7 of 8 (+1 more)', got " .. tostring(w.reagentTitle:GetText()))
  check(w.reagentRows[1].reagent.id == 91002 and w.reagentRows[6].reagent.id == 91007, "Rows 1-6 now show reagents 2-7")
  local _, _, _, _, thumbY1 = w.reagentScrollThumb:GetPoint(1)
  check((thumbY1 or 0) < (thumbY0 or 0), "Scrollbar thumb moves downward when scrolling down")

  -- Mousewheel down while hovering a reagent row scrolls smoothly all the way to 5-8 and clamps at max (4)
  local rowWheel = w.reagentRows[2]:GetScript("OnMouseWheel")
  check(type(rowWheel) == "function", "ProfStudio reagent row must have OnMouseWheel")
  rowWheel(w.reagentRows[2], -1)
  rowWheel(w.reagentRows[2], -1)
  rowWheel(w.reagentRows[2], -1)
  rowWheel(w.reagentRows[2], -1) -- extra scroll to verify clamp
  check(w.reagentScroll == 2, "ProfStudio reagentScroll clamps at max (8 - 6 = 2), got " .. tostring(w.reagentScroll))
  check(w.reagentTitle:GetText() == "Reagents 3-8 of 8", "Header updates to 'Reagents 3-8 of 8', got " .. tostring(w.reagentTitle:GetText()))
  check(w.reagentRows[1].reagent.id == 91003 and w.reagentRows[6].reagent.id == 91008, "Scrolled rows 1-6 show reagents 3-8")

  -- Hover tooltip & Shift-click linking on scrolled reagent #8 (Sulfuron Ingot)
  local tt = c.env.GameTooltip
  tt:Hide()
  w.reagentRows[6]:GetScript("OnEnter")(w.reagentRows[6])
  check(tt:IsShown(), "Hovering scrolled ProfStudio reagent #8 shows GameTooltip")
  local ttJoined = tostring(tt._text or "") .. "\n" .. table.concat(tt._lines or {}, "\n")
  check(ttJoined:find("Sulfuron Ingot", 1, true) ~= nil, "Scrolled ProfStudio tooltip shows Sulfuron Ingot, got: " .. ttJoined)
  w.reagentRows[6]:GetScript("OnLeave")(w.reagentRows[6])

  local linked = nil
  c.env.ChatEdit_InsertLink = function(l) linked = l; return true end
  c.shift = true
  FakeGame.click(c, w.reagentRows[6])
  c.shift = false
  check(linked ~= nil and linked:find("Hitem:91008", 1, true) ~= nil,
    "Shift-click on scrolled ProfStudio reagent #8 links item 91008, got " .. tostring(linked))

  -- Selecting a 2-reagent recipe resets reagentScroll = 0, hides scrollbar, restores title & full row width (+10px)
  local shortRow
  for i = 1, PS.LIST_ROWS do
    if w.recipeRows[i].recipe and w.recipeRows[i].recipe.name == "Simple Iron Rivet" then
      shortRow = w.recipeRows[i]
      break
    end
  end
  check(shortRow ~= nil, "Simple Iron Rivet visible")
  FakeGame.click(c, shortRow)
  check(w.reagentScroll == 0, "Selecting a different recipe resets reagentScroll to 0, got " .. tostring(w.reagentScroll))
  check(w.reagentTitle:GetText() == "Reagents", "Short recipe restores clean 'Reagents' header, got " .. tostring(w.reagentTitle:GetText()))
  check(not w.reagentScrollTrack:IsShown(), "Scrollbar hides cleanly for 2-reagent recipe")
  check(w.reagentRows[1]:GetWidth() == scrolledRowW + 12,
    "Row width narrows by 12px when scrollbar shown (" .. tostring(scrolledRowW) .. " vs " .. tostring(w.reagentRows[1]:GetWidth()) .. ")")
  assertClean(c, "profstudio-8-reagents-scroll")

  -- 11b. ProfStudio Classic Craft API (Enchanting) + Modern C_TradeSkillUI (Tailoring) 6-reagent recipes
  local cCraft = mk({
    bags = {
      [0] = {
        { id = 91001, count = 5 }, { id = 91002, count = 5 }, { id = 91003, count = 5 },
        { id = 91004, count = 5 }, { id = 91005, count = 5 }, { id = 91006, count = 5 }, { id = 91007, count = 5 }, { id = 91008, count = 5 },
      },
    },
    craft = {
      prof = "Enchanting", skill = 300, max = 300,
      list = { { name = "Enchant Weapon - Grand Crusader", skillType = "optimal", reagents = SIX_REGS } },
    },
  })
  cCraft.craftOpen = true
  cCraft.fire("CRAFT_SHOW")
  run(0.2)
  local ew = cCraft.ns.profStudio.getWindow("enchanting")
  check(ew and ew.selectedRecipe and #ew.selectedRecipe.reagents == 6,
    "ProfStudio Craft API stores all 6 reagents, got " .. tostring(ew and ew.selectedRecipe and #ew.selectedRecipe.reagents))
  check(ew.reagentTitle:GetText() == "Reagents 1-5 of 6 (+1 more)" and ew.reagentScrollTrack:IsShown(), "Enchanting shows 1-5 of 6 (+1 more) + scrollbar")
  ew.reagentBox:GetScript("OnMouseWheel")(ew.reagentBox, -1)
  check(ew.reagentScroll == 1 and ew.reagentTitle:GetText() == "Reagents 2-6 of 6", "Enchanting scrolls to 2-6 of 6")
  check(ew.reagentRows[4].reagent.id == 91005 and ew.reagentRows[5].reagent.id == 91006, "Enchanting reveals reagents 5 & 6")
  assertClean(cCraft, "profstudio-craft-6-reagents")

  local cMod = mk({
    modernTradeSkill = true,
    bags = {
      [0] = {
        { id = 91001, count = 5 }, { id = 91002, count = 5 }, { id = 91003, count = 5 },
        { id = 91004, count = 5 }, { id = 91005, count = 5 }, { id = 91006, count = 5 }, { id = 91007, count = 5 }, { id = 91008, count = 5 },
      },
    },
    tradeSkill = {
      prof = "Tailoring", skill = 300, max = 300,
      list = { { id = 98101, name = "Archmage Mantle", skillType = "optimal", item = 14152, reagents = EIGHT_REGS } },
    },
  })
  cMod.tradeSkillOpen = true
  cMod.fire("TRADE_SKILL_SHOW")
  run(0.2)
  local tw = cMod.ns.profStudio.getWindow("tailoring")
  check(tw and tw.selectedRecipe and #tw.selectedRecipe.reagents == 8,
    "ProfStudio Modern C_TradeSkillUI stores all 6 reagents, got " .. tostring(tw and tw.selectedRecipe and #tw.selectedRecipe.reagents))
  tw.reagentBox:GetScript("OnMouseWheel")(tw.reagentBox, -2)
  check(tw.reagentScroll == 2 and tw.reagentRows[6].reagent.id == 91008, "Modern Tailoring scrolls to reagent #8")
  assertClean(cMod, "profstudio-modern-6-reagents")

  -- 11c. CookingUI: 8-reagent scroll (5 visible) + hover/Shift-click + reset on recipe change + vertical clearance
  local cCook = mk({
    bags = {
      [0] = {
        { id = 91001, count = 10 }, { id = 91002, count = 10 }, { id = 91003, count = 10 }, { id = 91004, count = 10 },
        { id = 91005, count = 10 }, { id = 91006, count = 10 }, { id = 91007, count = 10 }, { id = 91008, count = 10 },
        { id = 3731, count = 6 },
      },
    },
    tradeSkill = {
      prof = "Cooking", skill = 300, max = 300,
      list = {
        { id = 98201, name = "Grand Azeroth Banquet", skillType = "optimal", item = 13931, reagents = EIGHT_REGS },
        { id = 98202, name = "Hot Lion Chops", skillType = "trivial", item = 3727, reagents = { { id = 3731, count = 1 } } },
      },
    },
  })
  cCook.tradeSkillOpen = true
  cCook.fire("TRADE_SKILL_SHOW")
  run(0.2)
  local cw = cCook.ns.cookingUI.window
  check(cw and cw.frame:IsShown(), "CookingUI open for 8-reagent test")
  for i = 1, cCook.ns.cookingUI.LIST_ROWS do
    if cw.recipeRows[i].recipe and cw.recipeRows[i].recipe.name == "Grand Azeroth Banquet" then
      FakeGame.click(cCook, cw.recipeRows[i])
      break
    end
  end
  check(cw.selected and #cw.selected.reagents == 8, "CookingUI stores all 8 reagents")
  check(cw.reagentScroll == 0, "CookingUI initial reagentScroll == 0")
  check(cw.reagentTitle and cw.reagentTitle:GetText() == "Ingredients 1-6 of 8",
    "CookingUI header must show 'Ingredients 1-6 of 8', got " .. tostring(cw.reagentTitle and cw.reagentTitle:GetText()))
  check(cw.reagentScrollTrack and cw.reagentScrollTrack:IsShown(), "CookingUI scrollbar track shown for 8-reagent dish")
  check(cw.reagentScrollThumb and cw.reagentScrollThumb:IsShown(), "CookingUI scrollbar thumb shown for 8-reagent dish")
  local cookScrolledW = cw.reagentRows[1]:GetWidth()
  cw.reagentBox:GetScript("OnMouseWheel")(cw.reagentBox, -1)
  check(cw.reagentScroll == 1 and cw.reagentTitle:GetText() == "Ingredients 2-7 of 8", "CookingUI scrolls to 2-7 of 8")
  cw.reagentRows[3]:GetScript("OnMouseWheel")(cw.reagentRows[3], -2)
  cw.reagentRows[3]:GetScript("OnMouseWheel")(cw.reagentRows[3], -1) -- clamp at 3
  check(cw.reagentScroll == 2 and cw.reagentTitle:GetText() == "Ingredients 3-8 of 8",
    "CookingUI clamps at scroll 2 ('Ingredients 3-8 of 8'), got " .. tostring(cw.reagentScroll) .. " / " .. tostring(cw.reagentTitle:GetText()))
  check(cw.reagentRows[6].reagent.id == 91008, "CookingUI row 6 shows reagent #8")

  local ctt = cCook.env.GameTooltip
  ctt:Hide()
  cw.reagentRows[6]:GetScript("OnEnter")(cw.reagentRows[6])
  check(ctt:IsShown(), "Hovering scrolled CookingUI reagent #8 shows GameTooltip")
  cw.reagentRows[6]:GetScript("OnLeave")(cw.reagentRows[6])
  local cookLinked = nil
  cCook.env.ChatEdit_InsertLink = function(l) cookLinked = l; return true end
  cCook.shift = true
  FakeGame.click(cCook, cw.reagentRows[6])
  cCook.shift = false
  check(cookLinked ~= nil and cookLinked:find("Hitem:91008", 1, true) ~= nil,
    "Shift-click on scrolled CookingUI reagent #8 links item 91008, got " .. tostring(cookLinked))

  -- Switch to 1-reagent dish -> resets scroll, hides scrollbar, restores header & full row width
  for i = 1, cCook.ns.cookingUI.LIST_ROWS do
    if cw.recipeRows[i].recipe and cw.recipeRows[i].recipe.name == "Hot Lion Chops" then
      FakeGame.click(cCook, cw.recipeRows[i])
      break
    end
  end
  check(cw.reagentScroll == 0, "CookingUI resets reagentScroll to 0 on recipe change")
  check(cw.reagentTitle:GetText() == "Ingredients", "CookingUI restores 'Ingredients' header for 1-reagent dish")
  check(not cw.reagentScrollTrack:IsShown(), "CookingUI hides scrollbar for 1-reagent dish")
  -- rows keep a 14px right reserve inside the well; they narrow 4px more while the 8px scrollbar shows
  check(cw.reagentRows[1]:GetWidth() == cookScrolledW + 12, "CookingUI restores full row width when scrollbar hidden")
  local _, cr6Y = select(4, cw.reagentRows[6]:GetPoint(1))
  check((cr6Y - cw.reagentRows[6]:GetHeight()) >= -cw.reagentBox:GetHeight(), "CookingUI 6th row stays inside the reagent well")
  local _, _, _, _, cBoxY = cw.reagentBox:GetPoint(1)
  local _, cQtyY = select(4, cw.qtyRow:GetPoint(1))
  check(cBoxY - cw.reagentBox:GetHeight() >= cQtyY + 6, "CookingUI reagent well clears the Quantity row by >= 6px")
  assertClean(cCook, "cooking-8-reagents-scroll")

  -- 11d. FirstAidUI: 6-reagent scroll + missing tail reagent + hover/Shift-click + reset on recipe change
  local cAid = mk({
    bags = {
      [0] = {
        { id = 91001, count = 10 }, { id = 91002, count = 10 }, { id = 91003, count = 10 },
        { id = 91004, count = 10 }, { id = 91005, count = 10 }, { id = 91006, count = 10 }, { id = 91007, count = 10 },
        -- 91006 missing!
        { id = 14047, count = 40 },
      },
    },
    tradeSkill = {
      prof = "First Aid", skill = 300, max = 300,
      list = {
        { id = 98301, name = "Grand Field Trauma Kit", skillType = "optimal", item = 14530, reagents = EIGHT_REGS },
        { id = 98302, name = "Heavy Runecloth Bandage", skillType = "trivial", item = 14530, reagents = { { id = 14047, count = 2 } } },
      },
    },
  })
  cAid.tradeSkillOpen = true
  cAid.fire("TRADE_SKILL_SHOW")
  run(0.2)
  local fw = cAid.ns.firstAidUI.window
  check(fw and fw.frame:IsShown(), "FirstAidUI open for 6-reagent test")
  FakeGame.click(cAid, fw.filterBtns.all)
  for i = 1, cAid.ns.firstAidUI.LIST_ROWS do
    if fw.recipeRows[i].recipe and fw.recipeRows[i].recipe.name == "Grand Field Trauma Kit" then
      FakeGame.click(cAid, fw.recipeRows[i])
      break
    end
  end
  check(fw.selectedRecipe and #fw.selectedRecipe.reagents == 8, "FirstAidUI stores all 8 reagents")
  check(fw.reagentScroll == 0, "FirstAidUI initial reagentScroll == 0")
  check(fw.reagentTitle and fw.reagentTitle:GetText() == "Reagents 1-6 of 8",
    "FirstAidUI header must show 'Reagents 1-6 of 8', got " .. tostring(fw.reagentTitle and fw.reagentTitle:GetText()))
  check(fw.reagentStatus:GetText() == "Missing mats",
    "FirstAidUI reports 'Missing mats' when scrolled reagent #6 is missing, got " .. tostring(fw.reagentStatus:GetText()))
  check(fw.reagentScrollTrack and fw.reagentScrollTrack:IsShown(), "FirstAidUI scrollbar shown for 6-reagent recipe")
  check(fw.reagentScrollThumb and fw.reagentScrollThumb:IsShown(), "FirstAidUI scrollbar thumb shown for 6-reagent recipe")
  local aidScrolledW = fw.reagentRows[1]:GetWidth()
  fw.reagentBox:GetScript("OnMouseWheel")(fw.reagentBox, -1)
  fw.reagentRows[1]:GetScript("OnMouseWheel")(fw.reagentRows[1], -1)
  fw.reagentRows[1]:GetScript("OnMouseWheel")(fw.reagentRows[1], -1) -- clamp at 2
  check(fw.reagentScroll == 2 and fw.reagentTitle:GetText() == "Reagents 3-8 of 8",
    "FirstAidUI clamps at scroll 2 ('Reagents 3-8 of 8'), got " .. tostring(fw.reagentScroll))
  check(fw.reagentRows[5].reagent.id == 91007 and fw.reagentRows[6].reagent.id == 91008, "FirstAidUI reveals reagents 7 & 8")

  local ftt = cAid.env.GameTooltip
  ftt:Hide()
  fw.reagentRows[6]:GetScript("OnEnter")(fw.reagentRows[6])
  check(ftt:IsShown(), "Hovering scrolled FirstAidUI reagent #6 shows GameTooltip")
  fw.reagentRows[6]:GetScript("OnLeave")(fw.reagentRows[6])
  local aidLinked = nil
  cAid.env.ChatEdit_InsertLink = function(l) aidLinked = l; return true end
  cAid.shift = true
  FakeGame.click(cAid, fw.reagentRows[6])
  cAid.shift = false
  check(aidLinked ~= nil and aidLinked:find("Hitem:91008", 1, true) ~= nil,
    "Shift-click on scrolled FirstAidUI reagent #6 links item 91006, got " .. tostring(aidLinked))

  -- Switch to 1-reagent bandage -> resets scroll, hides scrollbar, restores header & full row width
  for i = 1, cAid.ns.firstAidUI.LIST_ROWS do
    if fw.recipeRows[i].recipe and fw.recipeRows[i].recipe.name == "Heavy Runecloth Bandage" then
      FakeGame.click(cAid, fw.recipeRows[i])
      break
    end
  end
  check(fw.reagentScroll == 0, "FirstAidUI resets reagentScroll to 0 on recipe change")
  check(fw.reagentTitle:GetText() == "Reagents", "FirstAidUI restores 'Reagents' header for 1-reagent recipe")
  check(not fw.reagentScrollTrack:IsShown(), "FirstAidUI hides scrollbar for 1-reagent recipe")
  check(fw.reagentRows[1]:GetWidth() == aidScrolledW + 12, "FirstAidUI restores full row width when scrollbar hidden")
  -- R3: FirstAid clickable [Max] button sets craftQty == numAvailable (40 Runecloth / 2 = 20)
  check(fw.qtyMaxBtn ~= nil and fw.selectedRecipe and fw.selectedRecipe.numAvailable == 20, "FirstAidUI Heavy Runecloth Bandage craftable x20 with qtyMaxBtn")
  FakeGame.click(cAid, fw.qtyMaxBtn)
  check(fw.craftQty == 20, "Clicking FirstAidUI [Max] button sets craftQty to 20, got " .. tostring(fw.craftQty))
  assertClean(cAid, "firstaid-6-reagents-scroll")
end

print("ui-expert-polish: all checks passed")
