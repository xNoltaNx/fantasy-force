-- FantasyForce Build 45 Workstream J: Global /ff Options setting
-- "Use Blizzard profession frames" (FantasyForceDB.useBlizzardProfFrames).
-- Tests default state, account-wide persistence, per-profession preference preservation,
-- zero interception across Cooking / First Aid / all 7 Primary Professions (TradeSkillFrame,
-- ProfessionsFrame, CraftFrame), live in-place switching without /reload, combat safety,
-- /ff profui and /ff blizzprof slash commands, Options UI checkbox & disabled states,
-- multi-width (narrow/default/wide) zero-overlap layout, and zero taint / zero UISpecialFrames.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do
  SOURCES[i] = { name = name, src = ADDON_SOURCES[i] }
end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1793000000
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

local function shown(f) return f and f._shown and true or false end

local function measure(text, _, wrap)
  local s = tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "##")
  local w = #s * 5
  if wrap and wrap > 0 and w > wrap then return wrap, math.ceil(w / wrap) * 12 end
  return w, 12
end

local ITEMS = {
  [2672]  = { name = "Stringy Wolf Meat", quality = 1, icon = "Interface\\Icons\\inv_misc_food_15" },
  [2678]  = { name = "Mild Spices", quality = 1, icon = "Interface\\Icons\\inv_misc_herb_11" },
  [2680]  = { name = "Spiced Wolf Meat", quality = 1, icon = "Interface\\Icons\\inv_misc_food_15" },
  [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01" },
  [14530] = { name = "Heavy Runecloth Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_12" },
  [13463] = { name = "Dreamfoil", quality = 1, icon = "Interface\\Icons\\INV_Herb_DreamFoil" },
  [929]   = { name = "Healing Potion", quality = 1, icon = "Interface\\Icons\\INV_Potion_51" },
  [14344] = { name = "Large Brilliant Shard", quality = 3, icon = "Interface\\Icons\\INV_Enchant_ShardBrilliantLarge" },
  [16203] = { name = "Greater Eternal Essence", quality = 2, icon = "Interface\\Icons\\INV_Enchant_EssenceEternalLarge" },
}

local BAGS = {
  [0] = {
    { id = 2672, count = 4 },
    { id = 2678, count = 4 },
    { id = 14047, count = 10 },
    { id = 13463, count = 10 },
    { id = 14344, count = 4 },
    { id = 16203, count = 4 },
  },
}

local ROSTER = {
  { name = "Azujin Rimetusk", class = "SHAMAN", level = 60, online = true, rank = "Officer", rankIndex = 1 },
  { name = "Orla Tidesong", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 },
}

local function makeClient(opts)
  opts = opts or {}
  local errors = {}
  local c = FakeGame.newClient({
    name = opts.name or "Azujin Rimetusk",
    class = opts.class or "SHAMAN",
    rankIndex = opts.rankIndex or 1,
    sources = SOURCES,
    db = opts.db or {},
    charDB = opts.charDB or {},
    items = ITEMS,
    bags = BAGS,
    measure = measure,
    gamepad = opts.gamepad,
    modernTradeSkill = opts.modernTradeSkill,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function() return ROSTER end,
    sendAddon = function() return 0 end,
    pcall = function(fn, ...)
      local r = table.pack(pcall(fn, ...))
      if not r[1] then errors[#errors + 1] = tostring(r[2]) end
      return table.unpack(r, 1, r.n)
    end,
  })
  c.errors = errors
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(0.5)
  return c
end

local function makeCookingTS()
  return {
    prof = "Cooking",
    skill = 300,
    max = 300,
    list = {
      { name = "Classic Cooking", skillType = "header" },
      { id = 2538, name = "Spiced Wolf Meat", item = 2680, skillType = "trivial",
        reagents = { { id = 2672, count = 1 }, { id = 2678, count = 1 } } },
    },
  }
end

local function makeFirstAidTS()
  return {
    prof = "First Aid",
    skill = 300,
    max = 300,
    list = {
      { name = "Bandages", skillType = "header" },
      { id = 18630, name = "Heavy Runecloth Bandage", item = 14530, skillType = "optimal",
        reagents = { { id = 14047, count = 2 } } },
    },
  }
end

local function makeAlchemyTS()
  return {
    prof = "Alchemy",
    skill = 300,
    max = 300,
    list = {
      { name = "Potions", skillType = "header" },
      { id = 3171, name = "Healing Potion", item = 929, skillType = "trivial",
        reagents = { { id = 13463, count = 1 } } },
    },
  }
end

local function makeEnchantingCraft()
  return {
    prof = "Enchanting",
    skill = 300,
    max = 300,
    list = {
      { id = 20034, name = "Enchant Weapon - Crusader", skillType = "optimal",
        desc = "Permanently enchant a melee weapon to often heal and increase Strength.",
        reagents = { { id = 14344, count = 2 }, { id = 16203, count = 2 } } },
    },
  }
end

-- ============================================================================
-- 1. Default state, helper exports, DB persistence & account-wide sharing
-- ============================================================================
do
  local sharedDB = {}
  local c = makeClient({ db = sharedDB })
  local ff = c.ns.ff
  local COOK = c.ns.cookingUI
  local FA = c.ns.firstAidUI
  local PS = c.ns.profStudio

  check(type(ff.useBlizzardProfFrames) == "function", "ns.ff.useBlizzardProfFrames must be exported")
  check(type(ff.setUseBlizzardProfFrames) == "function", "ns.ff.setUseBlizzardProfFrames must be exported")

  -- Defaults to false (nil in FantasyForceDB)
  check(ff.useBlizzardProfFrames() == false, "useBlizzardProfFrames defaults to false")
  check(c.db().useBlizzardProfFrames == nil, "FantasyForceDB.useBlizzardProfFrames defaults to nil")
  check(COOK.replacesCooking() == true, "Cooking replaces defaults true")
  check(FA.replacesFirstAid() == true, "First Aid replaces defaults true")
  for _, k in ipairs(PS.keys()) do
    check(PS.replaces(k) == true, "ProfStudio replaces(" .. k .. ") defaults true")
  end

  -- Turn ON: disables all 9 custom profession UIs
  ff.setUseBlizzardProfFrames(true)
  check(ff.useBlizzardProfFrames() == true, "useBlizzardProfFrames returns true after enabling")
  check(c.db().useBlizzardProfFrames == true, "FantasyForceDB.useBlizzardProfFrames stored as true")
  check(COOK.replacesCooking() == false, "Cooking replaces returns false when global Blizzard option is ON")
  check(FA.replacesFirstAid() == false, "First Aid replaces returns false when global Blizzard option is ON")
  for _, k in ipairs(PS.keys()) do
    check(PS.replaces(k) == false, "ProfStudio replaces(" .. k .. ") returns false when global Blizzard option is ON")
  end

  -- Account-wide: a second character sharing the same FantasyForceDB inherits ON immediately
  local alt = makeClient({ name = "Orla Tidesong", class = "MAGE", rankIndex = 3, db = c.db(), charDB = {} })
  check(alt.ns.ff.useBlizzardProfFrames() == true, "alt character inherits account-wide useBlizzardProfFrames == true")
  check(alt.ns.cookingUI.replacesCooking() == false, "alt Cooking respects global Blizzard option")
  check(alt.ns.firstAidUI.replacesFirstAid() == false, "alt First Aid respects global Blizzard option")
  for _, k in ipairs(alt.ns.profStudio.keys()) do
    check(alt.ns.profStudio.replaces(k) == false, "alt ProfStudio " .. k .. " respects global Blizzard option")
  end

  -- Turn OFF: clears DB field back to nil and restores custom profession UIs
  ff.setUseBlizzardProfFrames(false)
  check(ff.useBlizzardProfFrames() == false, "useBlizzardProfFrames returns false after disabling")
  check(c.db().useBlizzardProfFrames == nil, "FantasyForceDB.useBlizzardProfFrames cleared to nil")
  check(COOK.replacesCooking() == true, "Cooking replaces restored to true")
  check(FA.replacesFirstAid() == true, "First Aid replaces restored to true")
  for _, k in ipairs(PS.keys()) do
    check(PS.replaces(k) == true, "ProfStudio replaces(" .. k .. ") restored to true")
  end

  check(#c.errors == 0 and #FakeGame.tainted(c) == 0 and #c.blocked == 0, "section 1: clean")
end

-- ============================================================================
-- 2. Underlying per-profession preferences preserved across global toggle
-- ============================================================================
do
  local c = makeClient()
  local ff = c.ns.ff
  local COOK = c.ns.cookingUI
  local FA = c.ns.firstAidUI
  local PS = c.ns.profStudio

  -- User previously turned off Cooking and Alchemy only
  COOK.setReplacesCooking(false)
  PS.setReplaces("alchemy", false)
  check(COOK.replacesCooking() == false, "Cooking individually OFF")
  check(FA.replacesFirstAid() == true, "First Aid individually ON")
  check(PS.replaces("alchemy") == false, "Alchemy individually OFF")
  check(PS.replaces("enchanting") == true, "Enchanting individually ON")

  -- Turn global Blizzard frames ON
  ff.setUseBlizzardProfFrames(true)
  check(COOK.replacesCooking() == false, "Cooking OFF under global")
  check(FA.replacesFirstAid() == false, "First Aid OFF under global")
  check(PS.replaces("alchemy") == false, "Alchemy OFF under global")
  check(PS.replaces("enchanting") == false, "Enchanting OFF under global")
  -- Underlying per-character DB untouched
  check(c.env.FantasyForceCharDB.cookingUiReplace == false, "charDB cookingUiReplace preserved")
  check(c.env.FantasyForceCharDB.firstAidUiReplace == nil, "charDB firstAidUiReplace preserved")
  check(c.env.FantasyForceCharDB.profUiReplace.alchemy == false, "charDB profUiReplace.alchemy preserved")

  -- Turn global Blizzard frames OFF -> previous choices restored!
  ff.setUseBlizzardProfFrames(false)
  check(COOK.replacesCooking() == false, "Cooking stays OFF after unchecking global")
  check(FA.replacesFirstAid() == true, "First Aid restored ON after unchecking global")
  check(PS.replaces("alchemy") == false, "Alchemy stays OFF after unchecking global")
  for _, k in ipairs(PS.keys()) do
    if k ~= "alchemy" then
      check(PS.replaces(k) == true, k .. " restored ON after unchecking global")
    end
  end

  check(#c.errors == 0 and #FakeGame.tainted(c) == 0 and #c.blocked == 0, "section 2: clean")
end

-- ============================================================================
-- 3. Zero interception when global Blizzard setting is ON (all professions)
-- ============================================================================
do
  local c = makeClient({ db = { useBlizzardProfFrames = true } })
  local COOK = c.ns.cookingUI
  local FA = c.ns.firstAidUI
  local PS = c.ns.profStudio

  -- Cooking: Blizzard TradeSkillFrame stays visible & untouched
  c.openTradeSkill(makeCookingTS())
  run(0.2)
  check(not COOK.isOpen(), "CookingUI does not open when useBlizzardProfFrames is ON")
  check(not COOK.isHidden(c.env.TradeSkillFrame), "TradeSkillFrame not hidden for Cooking")
  check(c.env.TradeSkillFrame:GetAlpha() == 1, "TradeSkillFrame alpha remains 1 for Cooking")
  check(not shown(COOK.reopenIcon), "Cooking reopen icon stays hidden under global Blizzard mode")
  -- Calling setReplacesCooking(true) while global ON does not hijack Blizzard's frame
  COOK.setReplacesCooking(true)
  run(0.1)
  check(not COOK.isOpen() and not COOK.isHidden(c.env.TradeSkillFrame),
    "setReplacesCooking(true) must not hijack while global Blizzard mode is ON")
  c.closeTradeSkill()
  run(0.1)

  -- First Aid: Blizzard TradeSkillFrame stays visible & untouched
  c.openTradeSkill(makeFirstAidTS())
  run(0.2)
  check(not FA.isOpen(), "FirstAidUI does not open when useBlizzardProfFrames is ON")
  check(not FA.isHidden(c.env.TradeSkillFrame), "TradeSkillFrame not hidden for First Aid")
  check(c.env.TradeSkillFrame:GetAlpha() == 1, "TradeSkillFrame alpha remains 1 for First Aid")
  check(not shown(FA.reopenIcon), "First Aid reopen icon stays hidden under global Blizzard mode")
  FA.setReplacesFirstAid(true)
  run(0.1)
  check(not FA.isOpen() and not FA.isHidden(c.env.TradeSkillFrame),
    "setReplacesFirstAid(true) must not hijack while global Blizzard mode is ON")
  c.closeTradeSkill()
  run(0.1)

  -- Primary Profession via TradeSkillFrame (Alchemy)
  c.openTradeSkill(makeAlchemyTS())
  run(0.2)
  check(not PS.isOpen(), "ProfStudio does not open for Alchemy when useBlizzardProfFrames is ON")
  check(not PS.isHidden(c.env.TradeSkillFrame), "TradeSkillFrame not hidden for Alchemy")
  check(c.env.TradeSkillFrame:GetAlpha() == 1, "TradeSkillFrame alpha remains 1 for Alchemy")
  check(not shown(PS.reopenIcon), "ProfStudio reopen icon stays hidden under global Blizzard mode")
  PS.setReplaces("alchemy", true)
  run(0.1)
  check(not PS.isOpen() and not PS.isHidden(c.env.TradeSkillFrame),
    "PS.setReplaces(alchemy, true) must not hijack while global Blizzard mode is ON")
  c.closeTradeSkill()
  run(0.1)

  -- Primary Profession via CraftFrame (Classic Enchanting)
  c.openCraft(makeEnchantingCraft())
  run(0.2)
  check(not PS.isOpen(), "ProfStudio does not open for Enchanting when useBlizzardProfFrames is ON")
  check(not PS.isHidden(c.env.CraftFrame), "CraftFrame not hidden for Enchanting")
  check(c.env.CraftFrame:GetAlpha() == 1, "CraftFrame alpha remains 1 for Enchanting")
  check(not shown(PS.reopenIcon), "ProfStudio reopen icon stays hidden for CraftFrame under global Blizzard mode")
  c.closeCraft()
  run(0.1)

  check(#c.errors == 0 and #FakeGame.tainted(c) == 0 and #c.blocked == 0, "section 3: clean")
  check(#(c.env.UISpecialFrames or {}) == 0, "section 3: zero UISpecialFrames")
end

-- ============================================================================
-- 4. Live in-place switching without /reload (Cooking, First Aid, Alchemy, Enchanting)
-- ============================================================================
do
  local c = makeClient()
  local ff = c.ns.ff
  local COOK = c.ns.cookingUI
  local FA = c.ns.firstAidUI
  local PS = c.ns.profStudio

  -- A. Cooking live switch ON -> restores Blizzard TradeSkillFrame & closes CookingUI; OFF -> restores CookingUI
  c.openTradeSkill(makeCookingTS())
  run(0.2)
  check(COOK.isOpen() and COOK.isHidden(c.env.TradeSkillFrame), "Cooking custom UI initially open")
  ff.setUseBlizzardProfFrames(true)
  run(0.1)
  check(not COOK.isOpen(), "Cooking custom UI closed immediately on global ON")
  check(not COOK.isHidden(c.env.TradeSkillFrame) and c.env.TradeSkillFrame:GetAlpha() == 1,
    "Blizzard TradeSkillFrame restored immediately for Cooking")
  check(not shown(COOK.reopenIcon), "Cooking reopen icon not left floating on global ON")
  ff.setUseBlizzardProfFrames(false)
  run(0.1)
  check(COOK.isOpen() and COOK.isHidden(c.env.TradeSkillFrame),
    "Cooking custom UI restored live on global OFF")
  c.closeTradeSkill()
  run(0.1)

  -- B. First Aid live switch ON -> restores Blizzard TradeSkillFrame & closes FirstAidUI; OFF -> restores FirstAidUI
  c.openTradeSkill(makeFirstAidTS())
  run(0.2)
  check(FA.isOpen() and FA.isHidden(c.env.TradeSkillFrame), "First Aid custom UI initially open")
  ff.setUseBlizzardProfFrames(true)
  run(0.1)
  check(not FA.isOpen(), "First Aid custom UI closed immediately on global ON")
  check(not FA.isHidden(c.env.TradeSkillFrame) and c.env.TradeSkillFrame:GetAlpha() == 1,
    "Blizzard TradeSkillFrame restored immediately for First Aid")
  check(not shown(FA.reopenIcon), "First Aid reopen icon not left floating on global ON")
  ff.setUseBlizzardProfFrames(false)
  run(0.1)
  check(FA.isOpen() and FA.isHidden(c.env.TradeSkillFrame),
    "First Aid custom UI restored live on global OFF")
  c.closeTradeSkill()
  run(0.1)

  -- C. Alchemy (TradeSkillFrame) live switch ON -> restores Blizzard; OFF -> restores Apothecary
  c.openTradeSkill(makeAlchemyTS())
  run(0.2)
  check(PS.isOpen("alchemy") and PS.isHidden(c.env.TradeSkillFrame), "Alchemy custom UI initially open")
  ff.setUseBlizzardProfFrames(true)
  run(0.1)
  check(not PS.isOpen("alchemy"), "Alchemy custom UI closed immediately on global ON")
  check(not PS.isHidden(c.env.TradeSkillFrame) and c.env.TradeSkillFrame:GetAlpha() == 1,
    "Blizzard TradeSkillFrame restored immediately for Alchemy")
  check(not shown(PS.reopenIcon), "Alchemy reopen icon not left floating on global ON")
  ff.setUseBlizzardProfFrames(false)
  run(0.1)
  check(PS.isOpen("alchemy") and PS.isHidden(c.env.TradeSkillFrame),
    "Alchemy custom UI restored live on global OFF")
  c.closeTradeSkill()
  run(0.1)

  -- D. Enchanting (CraftFrame) live switch ON -> restores Blizzard CraftFrame; OFF -> restores Sanctum
  c.openCraft(makeEnchantingCraft())
  run(0.2)
  check(PS.isOpen("enchanting") and PS.isHidden(c.env.CraftFrame), "Enchanting custom UI initially open")
  ff.setUseBlizzardProfFrames(true)
  run(0.1)
  check(not PS.isOpen("enchanting"), "Enchanting custom UI closed immediately on global ON")
  check(not PS.isHidden(c.env.CraftFrame) and c.env.CraftFrame:GetAlpha() == 1,
    "Blizzard CraftFrame restored immediately for Enchanting")
  check(not shown(PS.reopenIcon), "Enchanting reopen icon not left floating on global ON")
  ff.setUseBlizzardProfFrames(false)
  run(0.1)
  check(PS.isOpen("enchanting") and PS.isHidden(c.env.CraftFrame),
    "Enchanting custom UI restored live on global OFF")
  c.closeCraft()
  run(0.1)

  -- E. Combat safety: toggling in combat causes zero taint / zero blocked actions / zero errors
  FakeGame.enterCombat(c)
  ff.setUseBlizzardProfFrames(true)
  ff.setUseBlizzardProfFrames(false)
  FakeGame.leaveCombat(c)
  run(0.1)

  check(#c.errors == 0 and #FakeGame.tainted(c) == 0 and #c.blocked == 0, "section 4: clean")
  check(#(c.env.UISpecialFrames or {}) == 0, "section 4: zero UISpecialFrames")
end

-- ============================================================================
-- 5. Slash commands: /ff profui [blizzard|custom] and /ff blizzprof [on|off]
-- ============================================================================
do
  local c = makeClient()
  local ff = c.ns.ff

  local function lastMsg(beforeCount)
    check(#c.chat == beforeCount + 1, "expected exactly 1 chat line, got " .. tostring(#c.chat - beforeCount))
    return tostring(c.chat[#c.chat] or "")
  end

  local n = #c.chat
  c.slash("profui")
  local m = lastMsg(n)
  check(m:lower():find("custom", 1, true) ~= nil, "/ff profui reports custom state: " .. m)

  n = #c.chat
  c.slash("profui blizzard")
  m = lastMsg(n)
  check(ff.useBlizzardProfFrames() == true, "/ff profui blizzard enables global Blizzard setting")
  check(m:lower():find("blizzard", 1, true) ~= nil, "/ff profui blizzard prints Blizzard confirmation: " .. m)

  n = #c.chat
  c.slash("profui")
  m = lastMsg(n)
  check(m:lower():find("blizzard", 1, true) ~= nil, "/ff profui reports Blizzard state: " .. m)

  n = #c.chat
  c.slash("profui custom")
  m = lastMsg(n)
  check(ff.useBlizzardProfFrames() == false, "/ff profui custom disables global Blizzard setting")
  check(m:lower():find("custom", 1, true) ~= nil, "/ff profui custom prints custom confirmation: " .. m)

  n = #c.chat
  c.slash("blizzprof on")
  m = lastMsg(n)
  check(ff.useBlizzardProfFrames() == true, "/ff blizzprof on enables global Blizzard setting")
  check(m:lower():find("blizzard", 1, true) ~= nil, "/ff blizzprof on prints one-line confirmation: " .. m)

  n = #c.chat
  c.slash("blizzprof off")
  m = lastMsg(n)
  check(ff.useBlizzardProfFrames() == false, "/ff blizzprof off disables global Blizzard setting")
  check(m:lower():find("custom", 1, true) ~= nil, "/ff blizzprof off prints one-line confirmation: " .. m)

  n = #c.chat
  c.slash("blizzprof")
  m = lastMsg(n)
  check(m:lower():find("custom", 1, true) ~= nil, "/ff blizzprof reports state in one line: " .. m)

  check(#c.errors == 0 and #FakeGame.tainted(c) == 0 and #c.blocked == 0, "section 5: clean")
end

-- ============================================================================
-- 6. /ff Options UI checkbox behavior & multi-width zero-overlap layout checks
-- ============================================================================
do
  local c = makeClient({ gamepad = true })
  local ff = c.ns.ff
  local panel = ff.panel
  local COOK = c.ns.cookingUI
  local FA = c.ns.firstAidUI
  local PS = c.ns.profStudio

  -- Pre-disable Cooking individually to verify visual restoration after global toggle
  COOK.setReplacesCooking(false)

  c.slash("options")
  local o = panel.options
  check(o.useBlizzProf ~= nil and shown(o.useBlizzProf), "Options has visible useBlizzProf checkbox")
  check(o.useBlizzProf.label and o.useBlizzProf.label._text == "Use Blizzard profession frames",
    "Checkbox label must be exact: " .. tostring(o.useBlizzProf.label and o.useBlizzProf.label._text))
  check(not o.useBlizzProf:GetChecked(), "useBlizzProf defaults unchecked")
  check(not o.cookingReplace:GetChecked() and o.cookingReplace:IsEnabled(), "Cooking box unchecked & enabled")
  check(o.firstAidReplace:GetChecked() and o.firstAidReplace:IsEnabled(), "First Aid box checked & enabled")
  check(o.profReplace:GetChecked() and o.profReplace:IsEnabled(), "Primary profs box checked & enabled")

  -- Click "Use Blizzard profession frames" ON
  FakeGame.click(c, o.useBlizzProf)
  check(o.useBlizzProf:GetChecked(), "useBlizzProf checked after click")
  check(ff.useBlizzardProfFrames() == true, "DB updated on click")
  check(not o.cookingReplace:GetChecked() and not o.cookingReplace:IsEnabled(), "Cooking box unchecked & disabled")
  check(not o.firstAidReplace:GetChecked() and not o.firstAidReplace:IsEnabled(), "First Aid box unchecked & disabled")
  check(not o.profReplace:GetChecked() and not o.profReplace:IsEnabled(), "Primary profs box unchecked & disabled")
  check((o.cookingReplace.label._alpha or 1) < 0.9, "Cooking label dimmed while global Blizzard ON")
  check((o.firstAidReplace.label._alpha or 1) < 0.9, "First Aid label dimmed while global Blizzard ON")
  check((o.profReplace.label._alpha or 1) < 0.9, "Primary profs label dimmed while global Blizzard ON")

  -- Clicking disabled per-profession boxes must not alter underlying prefs
  FakeGame.click(c, o.firstAidReplace)
  FakeGame.click(c, o.profReplace)
  check(c.env.FantasyForceCharDB.firstAidUiReplace == nil, "disabled First Aid box ignored click")

  -- Click "Use Blizzard profession frames" OFF -> restores enabled state + previous checked states
  FakeGame.click(c, o.useBlizzProf)
  check(not o.useBlizzProf:GetChecked(), "useBlizzProf unchecked after second click")
  check(ff.useBlizzardProfFrames() == false, "DB cleared on second click")
  check(o.cookingReplace:IsEnabled() and not o.cookingReplace:GetChecked(),
    "Cooking re-enabled & preserved unchecked")
  check(o.firstAidReplace:IsEnabled() and o.firstAidReplace:GetChecked(),
    "First Aid re-enabled & preserved checked")
  check(o.profReplace:IsEnabled() and o.profReplace:GetChecked(),
    "Primary profs re-enabled & preserved checked")
  check((o.cookingReplace.label._alpha or 1) == 1, "Cooking label alpha restored to 1")
  check((o.firstAidReplace.label._alpha or 1) == 1, "First Aid label alpha restored to 1")
  check((o.profReplace.label._alpha or 1) == 1, "Primary profs label alpha restored to 1")

  -- Layout & non-overlap verification at narrow (600), default (748), and wide (960) widths
  local function box(f)
    local l, b, w, h = FakeGame.rect(c, f)
    if l then return l, l + w, b, b + h end
  end
  local function checkBoxRect(cb)
    local l1, r1, b1, t1 = box(cb)
    local l2, r2, b2, t2 = box(cb.label)
    return math.min(l1, l2), math.max(r1, r2), math.min(b1, b2), math.max(t1, t2)
  end
  local function overlaps(a, b)
    return a[1] < b[2] and b[1] < a[2] and a[3] < b[4] and b[3] < a[4]
  end

  local function verifyLayout(width, tag)
    panel.layoutOptions(width)
    panel.refreshOptions()
    c.memo = {}
    local sl, sr, sb, st = box(o.characterSection)
    local items = {}
    local checks = {
      { name = "minimap", cb = o.minimap },
      { name = "bankReplace", cb = o.bankReplace },
      { name = "bankAlt", cb = o.bankAlt },
      { name = "tradeLedger", cb = o.tradeLedger },
      { name = "useBlizzProf", cb = o.useBlizzProf },
      { name = "cookingReplace", cb = o.cookingReplace },
      { name = "firstAidReplace", cb = o.firstAidReplace },
      { name = "profReplace", cb = o.profReplace },
      { name = "bankView", cb = o.bankView },
      { name = "sortOnOpen", cb = o.sortOnOpen },
    }
    for _, item in ipairs(checks) do
      if item.cb and shown(item.cb) then
        local l, r, b, t = checkBoxRect(item.cb)
        check(l >= sl - 1 and r <= sr + 1 and b >= sb - 1 and t <= st + 1,
          tag .. ": " .. item.name .. " inside characterSection (" .. l .. "," .. r .. "," .. b .. "," .. t
          .. " vs " .. sl .. "," .. sr .. "," .. sb .. "," .. st .. ")")
        items[#items + 1] = { name = item.name, rect = { l, r, b, t } }
      end
    end
    for i = 1, #items do
      for j = i + 1, #items do
        check(not overlaps(items[i].rect, items[j].rect),
          tag .. ": overlap between " .. items[i].name .. " and " .. items[j].name)
      end
    end
    if shown(o.loot.buttons[1]) then
      local ll, lr, lb, lt = box(o.loot.buttons[1])
      check(ll >= sl - 1 and lr <= sr + 1 and lb >= sb - 1 and lt <= st + 1,
        tag .. ": Raid loot inside characterSection")
      for _, it in ipairs(items) do
        check(not overlaps({ ll, lr, lb, lt }, it.rect),
          tag .. ": Raid loot overlaps " .. it.name)
      end
    end
    -- Section stacking: characterSection above chatSection above roleplaySection
    local _, _, cb, ct = box(o.chatSection)
    local _, _, rb, rt = box(o.roleplaySection)
    check(ct < sb, tag .. ": chatSection below characterSection")
    check(rt < cb, tag .. ": roleplaySection below chatSection")
  end

  for _, w in ipairs({ 600, 748, 960 }) do
    verifyLayout(w, "w=" .. w .. " default")
  end
  -- With More open
  FakeGame.click(c, o.moreCharacter)
  panel.refreshOptions()
  for _, w in ipairs({ 600, 748, 960 }) do
    verifyLayout(w, "w=" .. w .. " more-open")
  end
  -- With Bank Alt enabled (shows bankView & sortOnOpen too)
  c.db().bankAlt = "Azujin Rimetusk"
  panel.refreshOptions()
  for _, w in ipairs({ 600, 748, 960 }) do
    verifyLayout(w, "w=" .. w .. " bank-alt+more")
  end

  check(#c.errors == 0 and #FakeGame.tainted(c) == 0 and #c.blocked == 0, "section 6: clean")
  check(#(c.env.UISpecialFrames or {}) == 0, "section 6: zero UISpecialFrames")
end

print("blizzard-prof-option: all checks passed")
