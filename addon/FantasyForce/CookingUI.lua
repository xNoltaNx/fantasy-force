-- FantasyForce Hearth & Kettle: custom hand-painted Classic Warcraft Cooking UI that cleanly overrides
-- Blizzard's TradeSkillFrame / ProfessionsFrame ONLY for Cooking (never touching Alchemy, Enchanting,
-- Tailoring, First Aid, or any other profession), with a 1-click "Blizzard UI" fallback + reopen icon,
-- 1-click best-first Campfire Kit bar (Expert -> Journeyman -> Basic -> Basic Campfire spell), smart
-- highest-level relevant recipe ranking (skill-ups while leveling, raid/buff food when maxed), Ready /
-- Skill-Ups / Buff Food / All filters, tactile Cook 1 / Cook All & stepper controls, and pure-Lua OnUpdate
-- cooking animations (flickering hearth embers, rising steam wisps, simmering pot bob, sizzle burst,
-- spring-pop icon, floating "+1 <Dish>" toast, 0 idle CPU!).
-- Nothing of the game's is written to or hooked destructively (zero fields written onto Blizzard frames,
-- zero UISpecialFrames entries, zero combat taint). Plain Lua 5.1; all API calls are guarded.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx then return end
local x, ui = ns.ffx, ns.ff.ui
local try, str, after = ns.try, ns.str, ns.after
local num = x.num
local floor, ceil, max, min, abs = math.floor, math.ceil, math.max, math.min, math.abs
local sin, cos, exp, pi = math.sin, math.cos, math.exp, math.pi
local type, pairs, ipairs, next, pcall, tostring, tonumber = type, pairs, ipairs, next, pcall, tostring, tonumber
local strlower, strfind = string.lower, string.find

local COOK = {}
ns.cookingUI = COOK

COOK.WIN_W, COOK.WIN_H = 840, 592
COOK.SAFE_L, COOK.SAFE_R = 14, 826
COOK.LIST_ROWS, COOK.LIST_ROW_H, COOK.LIST_ROW_GAP = 16, 24, 1
COOK.MAX_REAGENTS = 6
COOK.SAY_FOR = 4

COOK.ICON = "Interface\\Icons\\INV_Misc_Food_15"
COOK.CAMPFIRE_ICON = "Interface\\Icons\\Spell_Fire_Fire"
COOK.FIRE_ART_TEX = "Interface\\AddOns\\FantasyForce\\Media\\CookFireArt"
COOK.FIRE_HERO_TEX = "Interface\\AddOns\\FantasyForce\\Media\\CookFireHero"
COOK.BG_TEX = "Interface\\AddOns\\FantasyForce\\Media\\CookBg"
COOK.SIGN_TEX = "Interface\\AddOns\\FantasyForce\\Media\\CookSign"
COOK.SPOON_TEX = "Interface\\AddOns\\FantasyForce\\Media\\CookSpoon"
COOK.FLAME_TEX = "Interface\\AddOns\\FantasyForce\\Media\\CookFlame"
COOK.CREST_TEX = "Interface\\AddOns\\FantasyForce\\Media\\CookCrest"
COOK.DANGLE_TEX = "Interface\\AddOns\\FantasyForce\\Media\\CookDangle"
COOK.GLOW_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FavorGlow"
COOK.RING_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FavorRing"
COOK.TWINKLE_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FavorTwinkle"
COOK.WISP_TEX = "Interface\\AddOns\\FantasyForce\\Media\\CharWisp"
COOK.BELL_SOUND = "Interface\\AddOns\\FantasyForce\\Media\\CookBell.ogg"

local SIGN_BASE_X, SIGN_BASE_Y = 0, -10
local DANGLE_BASE_X, DANGLE_BASE_Y = 24, -6
local SPOON_BASE_X, SPOON_BASE_Y, SPOON_SIZE, SPOON_REST_ROT = 2, 45, 72, 0
local FLAME_BASE_Y = -13
local KETTLE_GLOW_X, KETTLE_GLOW_Y = 0, -2

-- Classic / Forever Basic Campfire & Hearth Supply reagent IDs
COOK.SIMPLE_WOOD_ID = 4471
COOK.FLINT_TINDER_ID = 4470
COOK.SOOTHING_SPICES_ID = 3713

COOK.HEARTH_SUPPLIES = {
  { id = 4471, name = "Simple Wood",      short = "Wood",   icon = "Interface\\Icons\\INV_TradeskillItem_01" },
  { id = 4470, name = "Flint and Tinder", short = "Flint",  icon = "Interface\\Icons\\INV_Stone_11" },
  { id = 3713, name = "Soothing Spices",  short = "Spices", icon = "Interface\\Icons\\INV_Misc_Herb_07" },
}

-- WoW Forever Campfire Kits in best-first priority order (Expert -> Journeyman -> Basic)
COOK.CAMPFIRE_KITS = {
  { id = 279962, name = "Expert Campfire Kit",     shortLabel = "Light Fire - Expert Kit",     tier = 3, quality = 3, icon = COOK.CAMPFIRE_ICON },
  { id = 279961, name = "Journeyman Campfire Kit", shortLabel = "Light Fire - Journeyman",     tier = 2, quality = 2, icon = COOK.CAMPFIRE_ICON },
  { id = 279960, name = "Basic Campfire Kit",      shortLabel = "Light Fire - Basic Kit",      tier = 1, quality = 1, icon = COOK.CAMPFIRE_ICON },
}

-- Curated Classic + Forever high-value Buff Food / Raid Food metadata (lowercase name -> { tier, note })
local BUFF_FOOD_DB = {
  ["dirge's kickin' chimaerok chops"] = { tier = 65, note = "+25 Stamina (15m) - Raid Buff" },
  ["smoked desert dumplings"]         = { tier = 60, note = "+20 Strength (15m) - Raid Buff" },
  ["runn tum tuber surprise"]         = { tier = 58, note = "+10 Intellect (10m) - Caster Buff" },
  ["nightfin soup"]                   = { tier = 56, note = "+8 Mana/5s (10m) - Caster Buff" },
  ["grilled squid"]                   = { tier = 55, note = "+10 Agility (10m) - Raid Buff" },
  ["blessed sunfruit"]                = { tier = 54, note = "+10 Strength (10m) - Raid Buff" },
  ["blessed sunfruit juice"]          = { tier = 54, note = "+10 Spirit (10m) - Caster Buff" },
  ["tender wolf steak"]               = { tier = 52, note = "+12 Stam & Spirit (15m)" },
  ["monster omelet"]                  = { tier = 50, note = "+12 Stam & Spirit (15m)" },
  ["spiced chili crab"]               = { tier = 50, note = "+12 Stam & Spirit (15m)" },
  ["baked salmon"]                    = { tier = 48, note = "High Health Restore - Lv45" },
  ["poached sunscale salmon"]         = { tier = 47, note = "+6 Health/5s (10m) - Buff Food" },
  ["mightfish steak"]                 = { tier = 46, note = "+10 Stamina (10m) - Buff Food" },
  ["hot smoked bass"]                 = { tier = 45, note = "+10 Stamina (10m) - Buff Food" },
  ["sagefish delight"]                = { tier = 44, note = "+6 Mana/5s (15m) - Caster Buff" },
  ["smoked sagefish"]                 = { tier = 34, note = "+3 Mana/5s (15m) - Caster Buff" },
  ["dragonbreath chili"]              = { tier = 42, note = "Fire Breath Proc (10m) - Buff Food" },
  ["spider sausage"]                  = { tier = 41, note = "+12 Stam & Spirit (15m) - Buff Food" },
  ["roast raptor"]                    = { tier = 38, note = "+8 Stam & Spirit (15m) - Buff Food" },
  ["carrion surprise"]                = { tier = 38, note = "+8 Stam & Spirit (15m) - Buff Food" },
  ["jungle stew"]                     = { tier = 38, note = "+8 Stam & Spirit (15m) - Buff Food" },
  ["soothing turtle bisque"]          = { tier = 36, note = "+8 Stam & Spirit (15m) - Buff Food" },
  ["heavy crocolisk stew"]            = { tier = 32, note = "+6 Stam & Spirit (15m) - Buff Food" },
  ["hot lion chops"]                  = { tier = 30, note = "+6 Stam & Spirit (15m) - Buff Food" },
  ["savory deviate delight"]          = { tier = 30, note = "Pirate / Ninja Transform - Fun" },
}

local BUFF_DESC_PATS = {
  "spell power", "mana per 5", "mp5", "intellect", "stamina", "spirit",
  "agility", "strength", "attack power", "well fed", "increases ", "health per 5",
  "critical strike", "fire damage", "frost damage", "nature damage", "shadow damage",
}

local DIFF_RANK = { optimal = 4, medium = 3, easy = 2, trivial = 1 }
local DIFF_STYLE = {
  optimal = {
    label = "Orange",
    text  = { 1.00, 0.65, 0.32 },
    fill  = { 0.22, 0.12, 0.06, 0.94 },
    edge  = { 0.76, 0.44, 0.18, 0.90 },
  },
  medium = {
    label = "Yellow",
    text  = { 0.95, 0.83, 0.35 },
    fill  = { 0.20, 0.17, 0.06, 0.94 },
    edge  = { 0.70, 0.60, 0.20, 0.90 },
  },
  easy = {
    label = "Green",
    text  = { 0.43, 0.89, 0.60 },
    fill  = { 0.07, 0.18, 0.11, 0.94 },
    edge  = { 0.24, 0.58, 0.36, 0.90 },
  },
  trivial = {
    label = "Grey",
    text  = { 0.61, 0.65, 0.73 },
    fill  = { 0.10, 0.12, 0.16, 0.94 },
    edge  = { 0.22, 0.26, 0.34, 0.90 },
  },
}

local COOK_ACCENT = { 1.000, 0.549, 0.220 }
local STYLE = {
  accentRgb   = COOK_ACCENT,
  trayFill    = { 0.059, 0.071, 0.094, 0.98 },
  trayEdge    = { 0.153, 0.176, 0.227, 1.00 },
  supplyReady = { fill = { 0.098, 0.118, 0.157, 0.96 }, edge = { 0.212, 0.251, 0.329, 0.96 }, text = { 0.86, 0.90, 0.96 }, count = { 0.427, 0.890, 0.596 } },
  supplyEmpty = { fill = { 0.075, 0.088, 0.116, 0.94 }, edge = { 0.153, 0.180, 0.235, 0.88 }, text = { 0.58, 0.63, 0.72 }, count = { 1.000, 0.490, 0.439 } },
  bannerBg    = { 0.086, 0.102, 0.137, 0.00 },
  bannerRule  = { 0.157, 0.188, 0.251, 0.92 },
  goldBar     = { 1.000, 0.549, 0.220, 0.96 },
  rowOdd      = { 0.059, 0.071, 0.094, 0.00 },
  rowEven     = { 0.074, 0.086, 0.114, 0.42 },
  rowLine     = { 0.141, 0.165, 0.220, 0.35 },
  hoverFill   = { 0.92, 0.95, 1.00, 0.07 },
  pickFill    = { 1.000, 0.549, 0.220, 0.16 },
  pickLine    = { 1.000, 0.549, 0.220, 0.45, to = { 1.000, 0.549, 0.220, 0.06 }, across = true },
  secHead     = { 0.082, 0.098, 0.133, 0.98 },
  secRule     = { 0.157, 0.188, 0.251, 0.90 },
  secTitle    = { 0.576, 0.627, 0.722 },
  ivory       = { 0.902, 0.922, 0.961 },
  brightIvory = { 0.949, 0.957, 0.976 },
  softSilver  = { 0.612, 0.651, 0.729 },
  chipActive  = { fill = { 0.288, 0.200, 0.150, 0.98 }, edge = { 1.000, 0.549, 0.220, 0.95 }, text = { 0.98, 0.99, 1.00 } },
  chipIdle    = { fill = { 0.094, 0.114, 0.153, 0.96 }, edge = { 0.180, 0.212, 0.278, 0.96 }, text = { 0.667, 0.714, 0.800 } },
  btnPrimary  = { fill = { 0.420, 0.255, 0.145, 0.98 }, edge = { 1.000, 0.549, 0.220, 0.98 }, text = { 0.98, 0.99, 1.00 } },
  btnGold     = { fill = { 0.240, 0.160, 0.110, 0.98 }, edge = { 1.000, 0.549, 0.220, 0.95 }, text = { 0.98, 0.96, 0.90 } },
  btnBronze   = { fill = { 0.106, 0.125, 0.165, 0.98 }, edge = { 0.216, 0.255, 0.333, 0.96 }, text = { 0.88, 0.91, 0.96 } },
  btnDisabled = { fill = { 0.078, 0.090, 0.118, 0.94 }, edge = { 0.157, 0.184, 0.243, 0.88 }, text = { 0.58, 0.63, 0.72 } },
  btnEmerald  = { fill = { 0.118, 0.141, 0.188, 0.98 }, edge = { 0.243, 0.286, 0.376, 0.96 }, text = { 0.90, 0.93, 0.98 } },
  badgeReady  = { fill = { 0.071, 0.173, 0.122, 0.94 }, edge = { 0.220, 0.540, 0.360, 0.90 }, text = { 0.427, 0.890, 0.596 } },
  badgeShort  = { fill = { 0.200, 0.082, 0.086, 0.94 }, edge = { 0.620, 0.260, 0.260, 0.90 }, text = { 1.000, 0.490, 0.439 } },
  emeraldText = { 0.427, 0.890, 0.596 },
  goldTitle   = { 0.949, 0.957, 0.976 },
  pillReady   = { fill = { 0.071, 0.173, 0.122, 0.94 }, edge = { 0.220, 0.540, 0.360, 0.90 }, text = { 0.427, 0.890, 0.596 } },
  pillShort   = { fill = { 0.098, 0.114, 0.153, 0.94 }, edge = { 0.196, 0.231, 0.302, 0.90 }, text = { 0.612, 0.651, 0.729 } },
  pillBuff    = { fill = { 0.22, 0.14, 0.07, 0.94 }, edge = { 0.76, 0.46, 0.18, 0.90 }, text = { 1.00, 0.76, 0.42 } },
  pillSess    = { fill = { 0.086, 0.102, 0.137, 0.96 }, edge = { 0.157, 0.188, 0.251, 0.95 }, text = { 0.612, 0.651, 0.729 } },
  emberBar    = { 0.46, 0.18, 0.05, 0.98, to = { 0.84, 0.40, 0.12, 0.98 }, across = true },
  skillBar    = { 0.38, 0.16, 0.05, 0.98, to = { 0.74, 0.34, 0.10, 0.98 }, across = true },
  troughFill  = { 0.047, 0.059, 0.078, 0.96 },
  troughEdge  = { 0.157, 0.184, 0.243, 0.95 },
}

local TOAST_RGB = {
  [0] = { 0.78, 0.78, 0.78 },
  [1] = { 1.00, 0.93, 0.62 },
  [2] = { 0.42, 0.98, 0.48 },
  [3] = { 0.45, 0.78, 1.00 },
  [4] = { 0.85, 0.58, 1.00 },
  [5] = { 1.00, 0.68, 0.24 },
}

-- ---------------------------------------------------------------- safety --
local function isSecret(v)
  if v == nil then return false end
  if type(ns.secret) == "function" then
    local ok, res = pcall(ns.secret, v)
    if ok and res then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, res = pcall(issecretvalue, v)
    if ok and res then return true end
  end
  return false
end

local function safeStr(v)
  if isSecret(v) or type(v) ~= "string" then return "" end
  return v
end

local function safeNum(v, default)
  if isSecret(v) then return default end
  return num(v, default)
end

local function inCombat()
  return try(InCombatLockdown) == true
end

local function nowTime()
  return safeNum(try(GetTime), 0)
end

local function trim(s)
  return (safeStr(s):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function recipeNameLower(recOrName)
  if type(recOrName) == "table" then
    return strlower(safeStr(recOrName.name))
  end
  return strlower(safeStr(recOrName))
end

local function isCampfireRecipe(recOrName)
  local low = recipeNameLower(recOrName)
  return low ~= "" and strfind(low, "campfire", 1, true) ~= nil
end

local function isCampfireKit(recOrName)
  local low = recipeNameLower(recOrName)
  return low ~= "" and strfind(low, "campfire", 1, true) ~= nil and strfind(low, "kit", 1, true) ~= nil
end

local function castVerb(recOrName)
  if isCampfireKit(recOrName) then return "Making" end
  if isCampfireRecipe(recOrName) then return "Lighting" end
  return "Simmering"
end

local function batchVerb(recOrName)
  if isCampfireKit(recOrName) then return "Making" end
  if isCampfireRecipe(recOrName) then return "Lighting" end
  return "Crafting"
end

local function clickSound()
  local kit = type(SOUNDKIT) == "table" and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856
  try(PlaySound, kit, "SFX")
end

-- ---------------------------------------------------------- painting helpers --
local function paintColor(tex, c)
  if tex and c then ui.paint(tex, c) end
end

local function paintBox(f, fillC, edgeC)
  local bg = f:CreateTexture(nil, "BACKGROUND", nil, -6)
  bg:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  paintColor(bg, fillC)
  local top = f:CreateTexture(nil, "BORDER")
  top:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  top:SetHeight(1)
  local bot = f:CreateTexture(nil, "BORDER")
  bot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  bot:SetHeight(1)
  local left = f:CreateTexture(nil, "BORDER")
  left:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
  left:SetWidth(1)
  local right = f:CreateTexture(nil, "BORDER")
  right:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  right:SetWidth(1)
  local edges = { top, bot, left, right }
  for _, e in ipairs(edges) do paintColor(e, edgeC) end
  return bg, edges
end

local function paintTray(f, fillC, edgeC, opts)
  opts = type(opts) == "table" and opts or {}
  if ns.btnSkin and ns.btnSkin.skinSlatePane then
    local sk = ns.btnSkin.skinSlatePane(f, {
      fill = fillC or STYLE.trayFill,
      edge = edgeC or STYLE.trayEdge,
      glowRgb = opts.glowRgb,
      glowAlpha = opts.glowAlpha,
    })
    return sk and sk.bg, sk and sk.edges
  end
  return paintBox(f, fillC or STYLE.trayFill, edgeC or STYLE.trayEdge)
end

local function applyCraftStyle(b, on)
  if not (b and b._styleOn) then return end
  local st = on and b._styleOn or STYLE.btnDisabled
  if b._ffBtnSkin and ns.btnSkin then
    ns.btnSkin.setButtonStyle(b, st, on)
    return
  end
  paintColor(b.bg, st.fill)
  for _, e in ipairs(b.edges or {}) do paintColor(e, st.edge) end
  if b.labelText and st.text then
    b.labelText:SetTextColor(st.text[1], st.text[2], st.text[3])
  end
  if b.topHi then b.topHi:SetAlpha(on and 1 or 0.25) end
end

local function setButtonEnabled(b, on)
  if not b then return end
  local en = on and true or false
  if b._ffBtnEn ~= en then
    b._ffBtnEn = en
    if b.SetEnabled then
      try(b.SetEnabled, b, en)
    elseif en then
      try(b.Enable, b)
    else
      try(b.Disable, b)
    end
  end
  applyCraftStyle(b, en)
end

local function makeCraftBtn(parent, w, h, label, styleOn, onClick, tipTitle, tipText, isHero)
  local b = x.newFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(w, h)
  b._styleOn = styleOn or STYLE.btnPrimary
  local font = (isHero and "GameFontNormalLarge") or (h >= 26 and "GameFontNormal") or "GameFontNormalSmall"
  local fs = b:CreateFontString(nil, "OVERLAY", font)
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetTextColor(b._styleOn.text[1], b._styleOn.text[2], b._styleOn.text[3])
  try(fs.SetWordWrap, fs, false)
  b.labelText = fs
  fs:SetText(label)
  if onClick then b:SetScript("OnClick", function() pcall(onClick) end) end
  if tipTitle then
    if tipText then ui.tip(b, tipTitle, tipText) else ui.tip(b, label, tipTitle) end
  end
  if ns.btnSkin then
    ns.btnSkin.skinButton(b, {
      kind = "button",
      slate = true,
      hero = isHero and true or false,
      fontSize = isHero and 15 or nil,
      fill = b._styleOn.fill,
      edge = b._styleOn.edge,
      text = b._styleOn.text,
      label = fs,
    })
  else
    b.bg, b.edges = paintBox(b, b._styleOn.fill, b._styleOn.edge)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    ui.paint(hl, { 1, 0.86, 0.42, 0.22 })
  end
  return b
end

local function makeCloseBtn(parent, size, onClick, tipText)
  local b = x.newFrame("Button", nil, parent)
  if not b then return nil end
  local sz = max(22, size or 22)
  b:SetSize(sz, sz)
  b:SetScript("OnClick", function() pcall(onClick) end)
  if tipText then ui.tip(b, "Close", tipText) end
  if ns.btnSkin then
    ns.btnSkin.skinClose(b)
  else
    paintBox(b, { 0.40, 0.09, 0.07, 0.98 }, { 0.92, 0.70, 0.30, 0.98 })
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("CENTER", b, "CENTER", 0, 0)
    fs:SetText("X")
    fs:SetTextColor(1.00, 0.91, 0.46)
  end
  return b
end

local function stylePill(b, active)
  if not b then return end
  local st = active and STYLE.chipActive or STYLE.chipIdle
  if b._ffBtnSkin and ns.btnSkin then
    ns.btnSkin.setButtonStyle(b, st, true)
    return
  end
  paintColor(b.bg, st.fill)
  for _, e in ipairs(b.edges or {}) do paintColor(e, st.edge) end
  if b.label then b.label:SetTextColor(st.text[1], st.text[2], st.text[3]) end
end

local function makePill(parent, w, h, text, onClick, tipTitle, tipText)
  local b = x.newFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(w, h)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
  try(b.label.SetWordWrap, b.label, false)
  b.label:SetText(text)
  b:SetScript("OnClick", function() pcall(onClick) end)
  if tipTitle then ui.tip(b, tipTitle, tipText) end
  if ns.btnSkin then
    ns.btnSkin.skinButton(b, {
      kind = "pill",
      slate = true,
      fill = STYLE.chipIdle.fill,
      edge = STYLE.chipIdle.edge,
      text = STYLE.chipIdle.text,
      label = b.label,
    })
  else
    b.bg, b.edges = paintBox(b, STYLE.chipIdle.fill, STYLE.chipIdle.edge)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    ui.paint(hl, { 1, 1, 1, 0.14 })
  end
  stylePill(b, false)
  return b
end

local function makeBorderedIcon(parent, size)
  local f = x.newFrame("Frame", nil, parent)
  if not f then return nil end
  f:SetSize(size, size)
  f.border = f:CreateTexture(nil, "BACKGROUND")
  f.border:SetAllPoints()
  ui.paint(f.border, { 0.235, 0.275, 0.353, 1.00 })
  f.tex = f:CreateTexture(nil, "ARTWORK")
  f.tex:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  f.tex:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  f.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  f.tex:SetTexture(COOK.ICON)
  return f
end

local function makeBadge(parent, width, height)
  local f = x.newFrame("Frame", nil, parent)
  if not f then return nil end
  f:SetSize(width, height)
  f.bg, f.edges = paintBox(f, STYLE.pillReady.fill, STYLE.pillReady.edge)
  f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.label:SetPoint("CENTER", f, "CENTER", 0, 0)
  try(f.label.SetWordWrap, f.label, false)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(f.label, "badge") end
  return f
end

local function setBadge(badge, text, style, minW)
  if not badge then return end
  local st = style or STYLE.pillReady
  local txt = text or ""
  local lo = minW or 28
  if badge._ffBdgTxt == txt and badge._ffBdgSt == st and badge._ffBdgLo == lo and badge._ffBdgW then
    return badge._ffBdgW
  end
  if badge._ffBdgSt ~= st then
    badge._ffBdgSt = st
    paintColor(badge.bg, st.fill)
    for _, e in ipairs(badge.edges or {}) do paintColor(e, st.edge) end
    if st.text then badge.label:SetTextColor(st.text[1], st.text[2], st.text[3]) end
  end
  if badge._ffBdgTxt ~= txt then
    badge._ffBdgTxt = txt
    badge.label:SetText(txt)
  end
  badge._ffBdgLo = lo
  local tw = safeNum(try(badge.label.GetStringWidth, badge.label), 0)
  local wantW = max(lo, floor(tw + 12))
  if badge._ffBdgW ~= wantW then
    badge._ffBdgW = wantW
    badge:SetWidth(wantW)
  end
  return wantW
end




-- -------------------------------------------------- safe Blizzard UI hiding --
-- Zero-mutation Blizzard frame hiding: NEVER calls SetParent/ClearAllPoints/SetPoint on Blizzard UIPanels
-- (avoids WoW 12.0 C++ UIPanel crashes and OnHide -> CloseCraft()/CloseTradeSkill() instant-close chains), nor
-- SetFrameStrata (it buried the game's skill bars). One helper and one store with the studios and First Aid: BtnSkin.lua.
local hookedFrames = {}
local reparenting = false

local function inPieOrSecureClick()
  return (type(ns.rpWheel) == "table" and ns.rpWheel.isOpen and true)
    or (type(ns.ff) == "table" and ns.ff._inSecureClick and true) or false
end

function COOK.hideBlizzard(frame, force) return ns.btnSkin.hideBlizzard(frame, "cooking", force) end
function COOK.restoreBlizzard(frame) return ns.btnSkin.restoreBlizzard(frame, "cooking") end
function COOK.isHidden(frame) return ns.btnSkin.isBlizzardHidden(frame, "cooking") end

local function activeBlizzardFrames()
  local out = {}
  if type(TradeSkillFrame) == "table" then out[#out + 1] = TradeSkillFrame end
  if type(ProfessionsFrame) == "table" then out[#out + 1] = ProfessionsFrame end
  return out
end

local function visibleBlizzardFrame()
  if type(ProfessionsFrame) == "table" and try(ProfessionsFrame.IsShown, ProfessionsFrame) == true then
    return ProfessionsFrame
  end
  if type(TradeSkillFrame) == "table" and try(TradeSkillFrame.IsShown, TradeSkillFrame) == true then
    return TradeSkillFrame
  end
  return nil
end

-- ------------------------------------------------------------ state & prefs --
COOK.atCooking = false
COOK.blizzardFallback = false
COOK.sessionCooked = 0
COOK.window = nil
COOK.reopenIcon = nil
COOK.animFrame = CreateFrame and CreateFrame("Frame") or nil
COOK.anim = {
  cooking = nil,     -- { name, startAt, dur, elapsed, phase }
  iconPop = nil,     -- { t, popDur, burstDur }
  toast = nil,       -- { t, dur }
  crest = nil,       -- { t, dur }
  sign = nil,        -- { t, dur }
  dangle = nil,      -- { t, dur, mode }
  campfire = nil,    -- { t, dur }
  pendingName = nil, -- active recipe name expected to finish
}

function COOK.replacesCooking()
  if ns.ff and ns.ff.useBlizzardProfFrames and ns.ff.useBlizzardProfFrames() then return false end
  return not (type(FantasyForceCharDB) == "table" and FantasyForceCharDB.cookingUiReplace == false)
end

-- ---------------------------------------------------- profession detection --
local function isLinkedOrNPC()
  if type(C_TradeSkillUI) == "table" then
    if try(C_TradeSkillUI.IsTradeSkillLinked) == true
      or try(C_TradeSkillUI.IsTradeSkillGuild) == true
      or try(C_TradeSkillUI.IsNPCCrafting) == true then
      return true
    end
  end
  if try(IsTradeSkillLinked) == true then return true end
  return false
end

function COOK.currentProfession()
  if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetBaseProfessionInfo) == "function" then
    local info = try(C_TradeSkillUI.GetBaseProfessionInfo)
    if type(info) == "table" and not isSecret(info) then
      local nm = safeStr(info.professionName)
      if nm ~= "" then
        return nm, safeNum(info.skillLevel, 0), safeNum(info.maxSkillLevel, 300)
      end
    end
  end
  if type(GetTradeSkillLine) == "function" then
    local nm, rank, maxRank = try(GetTradeSkillLine)
    nm = safeStr(nm)
    if nm ~= "" and nm ~= "UNKNOWN" then
      return nm, safeNum(rank, 0), safeNum(maxRank, 300)
    end
  end
  return nil, 0, 300
end

-- COOK.currentProfession with the skill as it is this moment (BtnSkin.lua's liveSkill).
function COOK.readSkill()
  local prof, skill, maxSkill = COOK.currentProfession()
  if prof then skill, maxSkill = ns.btnSkin.liveSkill(prof, skill, maxSkill) end
  return prof, skill, maxSkill
end

function COOK.isCookingOpen()
  if isLinkedOrNPC() then return false end
  local prof = COOK.currentProfession()
  if not prof then return false end
  return strlower(prof) == "cooking"
end

-- ------------------------------------------------------- campfire kit scan --
local itemInfoCache = {}
COOK._itemInfoCache = itemInfoCache

local function setTexIfChanged(tex, path)
  if not tex then return end
  if tex._ffLastTex ~= path then
    tex._ffLastTex = path
    tex:SetTexture(path)
  end
end

local function resolveItemInfo(id)
  if not id or isSecret(id) then return nil end
  local c = itemInfoCache[id]
  if c then
    return c[1], c[2], c[3], c[4], c[5], c[6]
  end
  local fn = (type(C_Item) == "table" and C_Item.GetItemInfo) or GetItemInfo
  if type(fn) ~= "function" then return nil end
  local nm, link, q, ilvl, reqLv, _, _, _, _, icon = try(fn, id)
  if isSecret(nm) then return nil end
  local snm = safeStr(nm)
  local slink = safeStr(link)
  local sq = safeNum(q, 1)
  local sil = safeNum(ilvl, 0)
  local srl = safeNum(reqLv, 0)
  if snm ~= "" then
    itemInfoCache[id] = { snm, slink, sq, sil, srl, icon }
  end
  return snm, slink, sq, sil, srl, icon
end

local function itemBagCount(id)
  if not id then return 0 end
  local fn = (type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount
  if type(fn) == "function" then
    local n = safeNum(try(fn, id), 0)
    if n > 0 then return n end
  end
  return 0
end

local function itemBagCountCached(id, cache)
  if not id then return 0 end
  if ns.btnSkin and ns.btnSkin.getBagCount then return ns.btnSkin.getBagCount(id, cache) end
  if not id then return 0 end
  if cache then
    local v = cache[id]
    if v ~= nil then return v end
    v = itemBagCount(id)
    cache[id] = v
    return v
  end
  return itemBagCount(id)
end

-- Scans bags (0..NUM_BAG_SLOTS) for best WoW Forever Campfire Kit: Expert (279962) > Journeyman (279961) > Basic (279960),
-- plus Classic/Forever Basic Campfire reagents: Simple Wood (4471) and Flint and Tinder (4470).
-- Falls back to Basic Campfire spell when no kit is carried.
function COOK.bestCampfire()
  local byId, byName = {}, {}
  for idx, spec in ipairs(COOK.CAMPFIRE_KITS) do
    byId[spec.id] = idx
    byName[strlower(spec.name)] = idx
  end
  local counts = {}
  local foundIcons = {}
  local foundIds = {}
  local woodCount = 0
  local flintCount = 0
  local sawItem = false

  local getSlots = (type(C_Container) == "table" and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local getModern = type(C_Container) == "table" and C_Container.GetContainerItemInfo or nil
  local getLegacy = GetContainerItemInfo
  if type(getSlots) == "function" and (type(getModern) == "function" or type(getLegacy) == "function") then
    local maxBag = safeNum(NUM_BAG_SLOTS, 4)
    for bag = 0, maxBag do
      local slots = safeNum(try(getSlots, bag), 0)
      for slot = 1, slots do
        local itemID, stack, slotIcon, link
        if type(getModern) == "function" then
          local info = try(getModern, bag, slot)
          if type(info) == "table" and not isSecret(info) then
            itemID, stack, slotIcon, link = info.itemID, info.stackCount, info.iconFileID, info.hyperlink
          end
        elseif type(getLegacy) == "function" then
          local tex, cnt, _, _, _, _, hlink, _, _, id = try(getLegacy, bag, slot)
          itemID, stack, slotIcon, link = id, cnt, tex, hlink
        end
        if itemID ~= nil and not isSecret(itemID) then
          sawItem = true
          itemID = tonumber(itemID) or itemID
          stack = safeNum(stack, 1)
          local idx = byId[itemID]
          local lowNm = ""
          if not idx and itemID ~= COOK.SIMPLE_WOOD_ID and itemID ~= COOK.FLINT_TINDER_ID then
            local nm = (type(link) == "string" and not isSecret(link)) and (link:match("|h%[(.-)%]|h") or "") or ""
            if nm == "" then nm = resolveItemInfo(itemID) or "" end
            if nm ~= "" then lowNm = strlower(nm); idx = byName[lowNm] end
          end



          if idx and stack > 0 then
            counts[idx] = (counts[idx] or 0) + stack
            foundIds[idx] = itemID
            if slotIcon and not isSecret(slotIcon) and slotIcon ~= 0 and slotIcon ~= 134400 then
              foundIcons[idx] = slotIcon
            end
          end
          if stack > 0 then
            if itemID == COOK.SIMPLE_WOOD_ID or lowNm == "simple wood" then
              woodCount = woodCount + stack
            elseif itemID == COOK.FLINT_TINDER_ID or lowNm == "flint and tinder" then
              flintCount = flintCount + stack
            end
          end
        end
      end
    end
  end

  -- Fallback via GetItemCount if container slots weren't populated
  if not sawItem then
  for idx, spec in ipairs(COOK.CAMPFIRE_KITS) do
    if (counts[idx] or 0) <= 0 then
      local n = itemBagCount(spec.id)
      if n > 0 then
        counts[idx] = n
        foundIds[idx] = spec.id
      end
    end
  end
  if woodCount <= 0 then woodCount = itemBagCount(COOK.SIMPLE_WOOD_ID) end
  if flintCount <= 0 then flintCount = itemBagCount(COOK.FLINT_TINDER_ID) end
  end

  for idx, spec in ipairs(COOK.CAMPFIRE_KITS) do
    if (counts[idx] or 0) > 0 then
      local useId = foundIds[idx] or spec.id
      return {
        kind = "kit",
        id = useId,
        name = spec.name,
        shortLabel = spec.shortLabel or ("Light Fire - " .. spec.name),
        count = counts[idx],
        quality = spec.quality,
        icon = foundIcons[idx] or spec.icon,
        macrotext = "/use item:" .. tostring(useId),
        woodCount = woodCount,
        flintCount = flintCount,
        canLight = true,
        missingText = nil,
      }
    end
  end

  local canLight = (woodCount >= 1 and flintCount >= 1)
  local missingText
  if woodCount == 0 and flintCount == 0 then
    missingText = "Need Wood & Flint"
  elseif woodCount == 0 then
    missingText = "Need Simple Wood"
  elseif flintCount == 0 then
    missingText = "Need Flint & Tinder"
  end

  return {
    kind = "spell",
    id = nil,
    name = "Basic Campfire",
    shortLabel = canLight and "Light Campfire - Ready" or missingText,
    count = canLight and woodCount or 0,
    quality = 1,
    icon = COOK.CAMPFIRE_ICON,
    macrotext = "/cast Basic Campfire",
    woodCount = woodCount,
    flintCount = flintCount,
    canLight = canLight,
    missingText = missingText,
  }
end

-- ---------------------------------------------------- dual-API recipe reader --
local function parseItemId(link)
  local s = safeStr(link)
  if s == "" then return nil end
  return tonumber(s:match("Hitem:(%d+)"))
end

local function normalizeDiff(d)
  if type(d) == "number" then
    if d == 0 then return "optimal" end
    if d == 1 then return "medium" end
    if d == 2 then return "easy" end
    return "trivial"
  end
  local s = strlower(safeStr(d))
  if DIFF_RANK[s] then return s end
  return "trivial"
end

local function classifyRecipe(rec)
  local lowName = strlower(rec.name or "")
  local lowDesc = strlower(rec.desc or "")
  local curated = BUFF_FOOD_DB[lowName]
  local isBuff = false
  local buffNote = ""
  local tier = 0

  if curated then
    isBuff = true
    buffNote = curated.note
    tier = curated.tier
  elseif not isCampfireRecipe(rec) then
    for _, pat in ipairs(BUFF_DESC_PATS) do
      if strfind(lowDesc, pat, 1, true) then
        isBuff = true
        break
      end
    end
  end

  local ilvl, reqLv, quality = 0, 0, 1
  if rec.itemID then
    local _, _, q, il, rl = resolveItemInfo(rec.itemID)
    if q then quality = q end
    if il and il > 0 then ilvl = il end
    if rl and rl > 0 then reqLv = rl end
  end

  if buffNote == "" then
    if rec.desc and rec.desc ~= "" then
      buffNote = rec.desc
    elseif isCampfireRecipe(rec) then
      buffNote = isCampfireKit(rec) and "Campfire kit" or "Cooking fire"
    elseif isBuff then
      buffNote = "Buff Food"
    else
      buffNote = reqLv > 0 and ("Restores health - Lv" .. tostring(reqLv)) or "Cooked dish"
    end
  end

  rec.isBuffFood = isBuff
  rec.buffNote = buffNote
  rec.ilvl = ilvl
  rec.reqLevel = reqLv
  rec.quality = quality
  rec.tier = max(tier, ilvl, reqLv)
  rec._searchKey = lowName .. "\n" .. strlower(buffNote or "")
  return rec
end

local function resolveCookReagent(itemID, liveName, liveIcon, fallbackIdx, liveLink)
  if ns.btnSkin and ns.btnSkin.itemInfo then
    local nm, ic, lk = ns.btnSkin.itemInfo(itemID, "Ingredient " .. tostring(fallbackIdx or 1), COOK.ICON, liveName, liveIcon, liveLink)
    return nm, ic, lk
  end
  local nm = safeStr(liveName)
  local ic = (not isSecret(liveIcon) and liveIcon and liveIcon ~= "") and liveIcon or nil
  local lk = ""
  if itemID and (nm == "" or not ic) then
    local rName, rLink, _, _, _, rIcon = resolveItemInfo(itemID)
    if nm == "" and rName and rName ~= "" then nm = rName end
    if not ic and rIcon then ic = rIcon end
    if safeStr(rLink) ~= "" then lk = safeStr(rLink) end
  end
  if nm == "" then nm = itemID and ("Item " .. tostring(itemID)) or ("Ingredient " .. tostring(fallbackIdx or 1)) end
  return nm, ic or COOK.ICON, lk
end

local function detectFireTool(idx)
  if type(GetTradeSkillTools) ~= "function" then return false, true end
  local ok, a, b, c, d, e, f = pcall(GetTradeSkillTools, idx)
  if not ok then return false, true end
  local vals = { a, b, c, d, e, f }
  local i = 1
  while i <= 6 do
    local v = vals[i]
    if v == nil then
      i = i + 1
    elseif not isSecret(v) and type(v) == "string" then
      local raw = v
      local plain = raw:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
      local low = strlower(plain)
      local nxt = vals[i + 1]
      local hasFlag
      if nxt ~= nil and not isSecret(nxt) and (type(nxt) == "boolean" or type(nxt) == "number") then
        hasFlag = (nxt == true or (type(nxt) == "number" and nxt ~= 0))
        i = i + 2
      else
        local rHex, gHex, bHex = raw:match("|c%x%x(%x%x)(%x%x)(%x%x)")
        if rHex then
          local rr = tonumber(rHex, 16) or 255
          local gg = tonumber(gHex, 16) or 255
          local bb = tonumber(bHex, 16) or 255
          hasFlag = not (rr >= 180 and gg <= 96 and bb <= 96)
        else
          hasFlag = false
        end
        i = i + 1
      end
      if strfind(low, "cooking fire", 1, true) then
        return true, hasFlag
      end
    else
      i = i + 1
    end
  end
  return false, true
end

local function detectModernFireTool(rid)
  if type(C_TradeSkillUI) ~= "table" or type(C_TradeSkillUI.GetRecipeRequirements) ~= "function" then
    return false, true
  end
  local reqs = try(C_TradeSkillUI.GetRecipeRequirements, rid)
  if type(reqs) ~= "table" or isSecret(reqs) then return false, true end
  for _, rq in ipairs(reqs) do
    if type(rq) == "table" and not isSecret(rq) then
      local nm = safeStr(rq.name)
      if strfind(strlower(nm), "cooking fire", 1, true) then
        return true, (not isSecret(rq.met) and rq.met == true)
      end
    end
  end
  return false, true
end

local function extractFireFromTools(tools)
  if type(tools) == "table" and type(tools.list) == "table" then
    for _, rq in ipairs(tools.list) do
      if strfind(strlower(safeStr(rq.name)), "cooking fire", 1, true) then
        return true, (not isSecret(rq.met) and rq.met == true)
      end
    end
  end
  return false, true
end

local function readCookTools(api, idxOrID, toolCache)
  if ns.btnSkin and ns.btnSkin.readTools then
    return ns.btnSkin.readTools(api, idxOrID, toolCache)
  end
  local nf, hf = (api == "modern") and detectModernFireTool(idxOrID) or detectFireTool(idxOrID)
  if nf then
    return {
      list = { { name = "Cooking Fire", met = hf } },
      missing = hf and {} or { "Cooking Fire" },
      allMet = hf,
      summary = "Cooking Fire",
      missingSummary = hf and "" or "Cooking Fire",
    }
  end
  return { list = {}, missing = {}, allMet = true, summary = "", missingSummary = "" }
end

local function ensureCookTools(rec, live, force)
  if not rec then return nil end
  if rec.tools ~= nil and not force then return rec.tools end
  if not live then return rec.tools end
  local arg = (rec.api == "modern") and rec.recipeID or rec.index
  if not arg then return rec.tools end
  local tools = readCookTools(rec.api or "classic", arg)
  local nf, hf = extractFireFromTools(tools)
  rec.tools = tools
  rec.needsFire = nf
  rec.hasFire = hf
  return tools
end

local function recipesFromSnapshot(snap, countCache)
  local list = {}
  local isModern = (snap.api == "modern")
  for _, e in ipairs(snap.entries or {}) do
    local reagents = {}
    local computedAvail
    for _, rg in ipairs(e.reagents or {}) do
      if not isModern or rg.required ~= false then
        local rIdx = #reagents + 1
        local need = max(1, safeNum(rg.count, 1))
        local rId = rg.id
        local rLink = safeStr(rg.link)
        local have = isModern and (rId and itemBagCountCached(rId, countCache) or 0) or safeNum(rg.have, 0)
        local nm, ic, lk = resolveCookReagent(rId, rg.name, rg.icon, rIdx, rLink)
        rLink = (rLink ~= "") and rLink or safeStr(lk)
        if not rId and rLink ~= "" then rId = parseItemId(rLink) end
        reagents[rIdx] = {
          index = rg.index or rIdx,
          id = rId,
          link = rLink,
          name = nm,
          icon = ic,
          need = need,
          have = have,
        }
        local can = floor(have / need)
        computedAvail = computedAvail and min(computedAvail, can) or can
      end
    end
    local avail = e.numAvailable ~= nil and safeNum(e.numAvailable, 0) or (computedAvail or 0)
    local rec = {
      api = snap.api,
      index = e.index,
      header = e.header or "",
      headerPath = e.headerPath,
      recipeID = e.recipeID,
      key = isModern and ("m:" .. tostring(e.recipeID)) or ("c:" .. tostring(e.index) .. ":" .. e.name),
      name = e.name,
      diff = normalizeDiff(isModern and (e.relativeDifficulty ~= nil and e.relativeDifficulty or e.difficulty) or e.skillType),
      numAvailable = avail,
      icon = e.icon or COOK.ICON,
      itemID = e.itemID,
      itemLink = e.itemLink or "",
      desc = isModern and safeStr(e.description) or "",
      reagents = reagents,
      tools = nil,
      needsFire = nil,
      hasFire = nil,
    }
    list[#list + 1] = classifyRecipe(rec)
  end
  return list
end

function COOK.readRecipes()
  local list = {}
  local countCache = (ns.btnSkin and ns.btnSkin.buildBagCountCache) and ns.btnSkin.buildBagCountCache(true) or {}
  local cats = {}
  local isModern = type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function"
  local api = isModern and "modern" or "classic"
  local rawCount, fp = 0, nil

  local snap = (ns.btnSkin and ns.btnSkin.readOpenProfSnapshot)
    and ns.btnSkin.readOpenProfSnapshot({ api = api, prof = "Cooking" }) or nil
  if snap and type(snap.entries) == "table" then
    list = recipesFromSnapshot(snap, countCache)
    rawCount = snap.rawCount or #list
    fp = snap.fp
    return ns.btnSkin.tagCategories(list), rawCount, fp, snap.api or api
  end

  if isModern then
    local ids = try(C_TradeSkillUI.GetAllRecipeIDs)
    if type(ids) == "table" then
      rawCount = #ids
      for _, rid in ipairs(ids) do
        local info = try(C_TradeSkillUI.GetRecipeInfo, rid)
        if type(info) == "table" and not isSecret(info) and info.learned ~= false then
          local name = safeStr(info.name)
          if name ~= "" then
            local schematic = try(C_TradeSkillUI.GetRecipeSchematic, rid, false)
            if isSecret(schematic) then schematic = nil end
            local reagents = {}
            local computedAvail
            if type(schematic) == "table" and not isSecret(schematic.reagentSlotSchematics) and type(schematic.reagentSlotSchematics) == "table" then
              for _, slot in ipairs(schematic.reagentSlotSchematics) do
                if type(slot) == "table" and not isSecret(slot) and (isSecret(slot.required) or slot.required ~= false)
                  and not isSecret(slot.reagents) and type(slot.reagents) == "table"
                  and type(slot.reagents[1]) == "table" and not isSecret(slot.reagents[1]) then
                  local rgId = safeNum(slot.reagents[1].itemID, nil)
                  if rgId then
                  local need = max(1, safeNum(slot.quantityRequired, 1))
                  local have = itemBagCountCached(rgId, countCache)
                  local rName, rIcon, rLink = resolveCookReagent(rgId, nil, nil, #reagents + 1)
                  reagents[#reagents + 1] = {
                    index = #reagents + 1,
                    id = rgId,
                    link = safeStr(rLink),
                    name = rName,
                    icon = rIcon,
                    need = need,
                    have = have,
                  }
                  local can = floor(have / need)
                    computedAvail = computedAvail and min(computedAvail, can) or can
                  end
                end
              end
            end
            local numAvail = info.numAvailable ~= nil and safeNum(info.numAvailable, 0) or (computedAvail or 0)
            local itemID = safeNum(info.outputItemID, nil) or (type(schematic) == "table" and safeNum(schematic.outputItemID, nil)) or parseItemId(info.hyperlink)
            local itemLink = safeStr(info.hyperlink)
            if itemLink == "" and type(C_TradeSkillUI.GetRecipeItemLink) == "function" then
              itemLink = safeStr(try(C_TradeSkillUI.GetRecipeItemLink, rid))
            end
            local header, headerPath = ns.btnSkin.recipeCategory(info.categoryID, cats)
            local rec = {
              api = "modern",
              header = header,
              headerPath = headerPath,
              recipeID = rid,
              key = "m:" .. tostring(rid),
              name = name,
              diff = normalizeDiff(info.relativeDifficulty),
              numAvailable = numAvail,
              icon = info.icon or (schematic and schematic.icon) or COOK.ICON,
              itemID = itemID,
              itemLink = itemLink,
              desc = safeStr(info.description),
              reagents = reagents,
              tools = nil,
              needsFire = nil,
              hasFire = nil,
            }
            list[#list + 1] = classifyRecipe(rec)
          end
        end
      end
    end
  elseif type(GetNumTradeSkills) == "function" then
    local n = safeNum(try(GetNumTradeSkills), 0)
    rawCount = n
    local header = ""
    for i = 1, n do
      local name, diff, numAvail = try(GetTradeSkillInfo, i)
      name = safeStr(name)
      diff = strlower(safeStr(diff))
      if diff == "header" or diff == "subheader" then
        header = name
      elseif name ~= "" then
        local itemLink = safeStr(try(GetTradeSkillItemLink, i))
        local recipeLink = safeStr((try(GetTradeSkillRecipeLink, i)))
        local itemID = parseItemId(itemLink)
        local icon = try(GetTradeSkillIcon, i) or COOK.ICON
        local desc = "" -- avoid WoW 12.0 Classic DB2 GetTradeSkillDescription C++ crash
        local reagents = {}
        local nReg = safeNum(try(GetTradeSkillNumReagents, i), 0)
        local computedAvail
        for j = 1, nReg do
          local rName, rIcon, rNeed, rHave = try(GetTradeSkillReagentInfo, i, j)
          local rLink = safeStr(try(GetTradeSkillReagentItemLink, i, j))
          local rId = parseItemId(rLink)
          rNeed = max(1, safeNum(rNeed, 1))
          rHave = safeNum(rHave, 0)
          local nm, ic, lk = resolveCookReagent(rId, rName, rIcon, j, rLink)
          rLink = (rLink ~= "") and rLink or safeStr(lk)
          if not rId and rLink ~= "" then rId = parseItemId(rLink) end
          reagents[#reagents + 1] = {
            index = j,
            id = rId,
            link = rLink,
            name = nm,
            icon = ic,
            need = rNeed,
            have = rHave,
          }
          local can = floor(rHave / rNeed)
          computedAvail = computedAvail and min(computedAvail, can) or can
        end
        local avail = numAvail ~= nil and safeNum(numAvail, 0) or (computedAvail or 0)
        local rec = {
          api = "classic",
          index = i,
          header = header,
          recipeID = tonumber(recipeLink:match("Henchant:(%d+)") or recipeLink:match("Hspell:(%d+)")),
          key = "c:" .. tostring(i) .. ":" .. name,
          name = name,
          diff = normalizeDiff(diff),
          numAvailable = avail,
          icon = icon,
          itemID = itemID,
          itemLink = itemLink,
          desc = desc,
          reagents = reagents,
          tools = nil,
          needsFire = nil,
          hasFire = nil,
        }
        list[#list + 1] = classifyRecipe(rec)
      end
    end
  end

  return ns.btnSkin.tagCategories(list), rawCount, fp, api
end

-- Smart highest-level relevant recipe sorting:
-- 1. Craftable NOW (numAvailable > 0) ALWAYS first!
-- 2. While leveling (skill < maxSkill): Skill-up color (optimal > medium > easy > trivial), then Buff Food & tier!
-- 3. When maxed (skill >= maxSkill): Buff Food / Raid Food first, then highest tier / ilvl / reqLevel!
local function tradeAdStyle()
  local TA = ns.rpTradeAd
  return type(TA) == "table" and TA.UI_STYLE or nil
end

local function supportsTradeAd()
  local TA = ns.rpTradeAd
  return type(TA) == "table" and type(TA.supportsProfession) == "function" and TA.supportsProfession("Cooking") == true
end

local function tagTradeAdRecipes(list)
  local TA = ns.rpTradeAd
  if type(TA) == "table" and type(TA.tagRecipes) == "function" then
    return TA.tagRecipes("Cooking", list)
  end
  for _, r in ipairs(list or {}) do r.isTradeAd = false end
  return 0, false
end

local function styleTradeAdToggle(b, on)
  local TA = ns.rpTradeAd
  if type(TA) == "table" and type(TA.styleToggleButton) == "function" then
    TA.styleToggleButton(b, on)
  end
end

function COOK.sortRecipes(recipes, skill, maxSkill)
  local maxed = maxSkill > 0 and skill >= maxSkill
  table.sort(recipes, function(a, b)
    local ra = (a.numAvailable or 0) > 0
    local rb = (b.numAvailable or 0) > 0
    if ra ~= rb then return ra end
    local af, bf = (a.isFav == true), (b.isFav == true)
    if af ~= bf then return af end
    local aad, bad = (a.isTradeAd == true), (b.isTradeAd == true)
    if aad ~= bad then return aad end

    if maxed then
      if (a.isBuffFood and true or false) ~= (b.isBuffFood and true or false) then
        return a.isBuffFood == true
      end
      if (a.tier or 0) ~= (b.tier or 0) then return (a.tier or 0) > (b.tier or 0) end
      if (a.ilvl or 0) ~= (b.ilvl or 0) then return (a.ilvl or 0) > (b.ilvl or 0) end
      if (a.reqLevel or 0) ~= (b.reqLevel or 0) then return (a.reqLevel or 0) > (b.reqLevel or 0) end
    else
      local da = DIFF_RANK[a.diff] or 0
      local db = DIFF_RANK[b.diff] or 0
      if da ~= db then return da > db end
      if (a.isBuffFood and true or false) ~= (b.isBuffFood and true or false) then
        return a.isBuffFood == true
      end
      if (a.tier or 0) ~= (b.tier or 0) then return (a.tier or 0) > (b.tier or 0) end
      if (a.ilvl or 0) ~= (b.ilvl or 0) then return (a.ilvl or 0) > (b.ilvl or 0) end
    end

    if (a.numAvailable or 0) ~= (b.numAvailable or 0) then
      return (a.numAvailable or 0) > (b.numAvailable or 0)
    end
    return strlower(a.name or "") < strlower(b.name or "")
  end)
  return recipes
end

-- ---------------------------------------------------------- animation engine --
-- Pure-Lua OnUpdate animation driver: attaches OnUpdate ONLY while an animation is running,
-- and detaches to nil immediately once settled or hidden (0 idle CPU!).

local function restoreSpoonRest()
  local w = COOK.window
  if w and w.spoonTex and w.signWrap then
    w.spoonTex:ClearAllPoints()
    w.spoonTex:SetPoint("CENTER", w.signWrap, "CENTER", SPOON_BASE_X, SPOON_BASE_Y)
    try(w.spoonTex.SetRotation, w.spoonTex, SPOON_REST_ROT)
    w.spoonTex:Show()
  end
end

local function hideKettleFlames()
  local w = COOK.window
  if not w then return end
  if w.flameA then
    w.flameA:SetAlpha(0)
    w.flameA:Hide()
  end
  if w.flameB then
    w.flameB:SetAlpha(0)
    w.flameB:Hide()
  end
  if w.kettleGlow then
    w.kettleGlow:SetAlpha(0)
    w.kettleGlow:Hide()
  end
end

local function restoreSignRest()
  local w = COOK.window
  if w and w.signWrap and w.frame then
    w.signWrap:ClearAllPoints()
    w.signWrap:SetPoint("BOTTOM", w.frame, "TOP", SIGN_BASE_X, SIGN_BASE_Y)
  end
  if w and w.signTex then try(w.signTex.SetRotation, w.signTex, 0) end
end

local function restoreDangleRest()
  local w = COOK.window
  if w and w.dangleWrap and w.frame then
    w.dangleWrap:ClearAllPoints()
    w.dangleWrap:SetPoint("TOP", w.frame, "TOPRIGHT", DANGLE_BASE_X, DANGLE_BASE_Y)
  end
  if w and w.dangleTex then try(w.dangleTex.SetRotation, w.dangleTex, 0) end
  if w and w.bellGlow then w.bellGlow:SetAlpha(0); w.bellGlow:Hide() end
  if w and w.bellTwinkle then
    w.bellTwinkle:SetAlpha(0)
    w.bellTwinkle:Hide()
    try(w.bellTwinkle.SetRotation, w.bellTwinkle, 0)
  end
end

local function hideSteamWisps()
  local w = COOK.window
  if not (w and w.steamWisps) then return end
  for _, sp in ipairs(w.steamWisps) do
    sp:SetAlpha(0)
    sp:Hide()
  end
end

function COOK.hasActiveAnim()
  local a = COOK.anim
  return (a.cooking or a.iconPop or a.toast or a.crest or a.sign or a.dangle or a.campfire or a.kettleFlare) ~= nil
end

function COOK.stopAnimDriver()
  if COOK.animFrame then
    COOK.animFrame:SetScript("OnUpdate", nil)
  end
end

function COOK.onAnimUpdate(_, dt)
  dt = min(max(safeNum(dt, 0), 0), 0.05)
  COOK.stepAnim(dt)
end

function COOK.syncAnimDriver()
  local w = COOK.window
  if COOK.animFrame and w and w.frame and w.frame:IsShown() and COOK.hasActiveAnim() then
    if not COOK.animFrame:GetScript("OnUpdate") then
      COOK.animFrame:SetScript("OnUpdate", COOK.onAnimUpdate)
    end
  else
    COOK.stopAnimDriver()
  end
end

function COOK.resetAnims()
  local a = COOK.anim
  a.cooking, a.iconPop, a.toast, a.crest, a.sign, a.dangle, a.campfire, a.kettleFlare = nil, nil, nil, nil, nil, nil, nil, nil
  local w = COOK.window
  if w then
    if w.iconWrap then try(w.iconWrap.SetScale, w.iconWrap, 1.0) end
    if w.burstGlow then w.burstGlow:SetAlpha(0); w.burstGlow:Hide() end
    if w.burstRing then w.burstRing:SetAlpha(0); w.burstRing:Hide() end
    if w.burstTwinkle then
      w.burstTwinkle:SetAlpha(0)
      w.burstTwinkle:Hide()
      try(w.burstTwinkle.SetRotation, w.burstTwinkle, 0)
    end
    if w.toastWrap then w.toastWrap:SetAlpha(0); w.toastWrap:Hide() end
    if w.crestInner then try(w.crestInner.SetScale, w.crestInner, 1.0) end
    if w.crestGlow then w.crestGlow:SetAlpha(0); w.crestGlow:Hide() end
    if w.castGlow then w.castGlow:SetAlpha(0); w.castGlow:Hide() end
    if w.campfireGlow then w.campfireGlow:SetAlpha(0); w.campfireGlow:Hide() end
    if w.headerGlow then w.headerGlow:SetAlpha(0); w.headerGlow:Hide() end
    hideSteamWisps()
    hideKettleFlames()
    restoreSpoonRest()
    restoreSignRest()
    restoreDangleRest()
  end
  COOK.stopAnimDriver()
end

function COOK.startCookAnim(recipeName, dur)
  local w = COOK.window
  if not (w and w.frame and w.frame:IsShown()) then return end
  dur = max(0.3, safeNum(dur, 2.0))
  local resolvedName = safeStr(recipeName) ~= "" and recipeName or (w.selected and w.selected.name) or "Dish"
  COOK.anim.cooking = {
    name = resolvedName,
    startAt = nowTime(),
    dur = dur,
    elapsed = 0,
    phase = 0,
  }
  COOK.anim.pendingName = COOK.anim.cooking.name
  if w.batch and w.batch.active and w.castText and ns.btnSkin and ns.btnSkin.formatBatchProgress then
    local btxt = ns.btnSkin.formatBatchProgress(w.batch, dur, batchVerb(resolvedName))
    if btxt then
      w._lastBatchText = btxt
      w.castText:SetTextColor(STYLE.brightIvory[1], STYLE.brightIvory[2], STYLE.brightIvory[3])
      w.castText:SetText(btxt)
    end
  elseif w.castText then
    local fallback = isCampfireKit(resolvedName) and "Campfire Kit" or (isCampfireRecipe(resolvedName) and "Campfire" or "Dish")
    w.castText:SetTextColor(STYLE.brightIvory[1], STYLE.brightIvory[2], STYLE.brightIvory[3])
    w.castText:SetText(string.format("%s %s... %.1fs", castVerb(resolvedName), resolvedName ~= "" and resolvedName or fallback, dur))
  end
  COOK.syncAnimDriver()
end

local function updateCastStatus(w)
  if not (w and w.castText) or COOK.anim.cooking then return end
  if w.batch and w.batch.active and ns.btnSkin and ns.btnSkin.formatBatchProgress then
    local btxt = ns.btnSkin.formatBatchProgress(w.batch, w.batch.castDur or 2.0, batchVerb(w.batch.recipeName or w.selected))
    if btxt then
      w.castText:SetTextColor(STYLE.brightIvory[1], STYLE.brightIvory[2], STYLE.brightIvory[3])
      w.castText:SetText(btxt)
      return
    end
  end
  local sel = w.selected
  local canCook = sel and (sel.numAvailable or 0) > 0
  local dead = ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()
  if dead then
    w.castText:SetText(canCook and ("Dead - " .. tostring(sel.numAvailable or 0) .. " craftable once alive") or "Resurrect to cook")
    w.castText:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
    if w.castBar and w.castBar._ffBarSkin and ns.btnSkin then
      ns.btnSkin.setBarProgress(w.castBar, 0, { hide = true })
    end
    return
  elseif not COOK.atCooking then
    w.castText:SetText("Open Cooking to cook")
    w.castText:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
    if w.castBar and w.castBar._ffBarSkin and ns.btnSkin then
      ns.btnSkin.setBarProgress(w.castBar, 0, { hide = true })
    end
    return
  end
  if sel then ensureCookTools(sel, COOK.atCooking and true or false, false) end
  local missingFire = sel and sel.needsFire == true and sel.hasFire == false
  if missingFire then
    local best = w.bestCampfire or COOK.bestCampfire()
    if best and best.canLight then
      w.castText:SetText("Needs Cooking Fire - Start a Fire below")
      w.castText:SetTextColor(1.00, 0.78, 0.34)
    else
      w.castText:SetText("Needs Cooking Fire - Get Simple Wood & Flint")
      w.castText:SetTextColor(1.00, 0.56, 0.48)
    end
  elseif sel and sel.tools and sel.tools.allMet == false then
    w.castText:SetText("Needs " .. tostring(sel.tools.missingSummary or sel.tools.summary or "Station"))
    w.castText:SetTextColor(1.00, 0.68, 0.34)
  elseif canCook then
    w.castText:SetText("Ready - " .. tostring(sel.numAvailable or 0) .. " craftable")
    w.castText:SetTextColor(STYLE.emeraldText[1], STYLE.emeraldText[2], STYLE.emeraldText[3])
    -- faint full idle fill under the green Ready text, as ProfStudio / FirstAidUI draw it
    if w.castBar and w.castBar._ffBarSkin and ns.btnSkin then
      ns.btnSkin.setBarProgress(w.castBar, 1.0, { trackW = w.castTrackW, alpha = 0.28 })
    end
    return
  else
    if isCampfireKit(sel) then
      w.castText:SetText("Gather supplies to make this kit")
    elseif isCampfireRecipe(sel) then
      w.castText:SetText("Gather supplies to light a campfire")
    else
      w.castText:SetText("Gather ingredients to begin cooking")
    end
    w.castText:SetTextColor(STYLE.brightIvory[1], STYLE.brightIvory[2], STYLE.brightIvory[3])
  end
  if w.castBar and w.castBar._ffBarSkin and ns.btnSkin then
    ns.btnSkin.setBarProgress(w.castBar, 0, { hide = true })
  end
end

function COOK.stopCookAnim()
  COOK.anim.cooking = nil
  local w = COOK.window
  if w then
    if w.castGlow then w.castGlow:SetAlpha(0); w.castGlow:Hide() end
    if w.castBar and w.castBar._ffBarSkin and ns.btnSkin then
      ns.btnSkin.setBarProgress(w.castBar, 0, { hide = true })
    elseif w.castFill then
      w.castFill:SetWidth(0); w.castFill:Hide()
    end
    if w.castHi then w.castHi:Hide() end
    updateCastStatus(w)
    hideSteamWisps()
    if not COOK.anim.crest and w.crestGlow then w.crestGlow:SetAlpha(0); w.crestGlow:Hide() end
    if not COOK.anim.sign then restoreSignRest() end
    if not COOK.anim.kettleFlare then
      hideKettleFlames()
      restoreSpoonRest()
    end
    if not COOK.anim.dangle then restoreDangleRest() end
  end
  COOK.syncAnimDriver()
end

function COOK.playCraftedAnim(name, quality)
  local w = COOK.window
  if not (w and w.frame and w.frame:IsShown()) then return end
  local a = COOK.anim
  a.cooking = nil
  hideSteamWisps()
  if w.castGlow then w.castGlow:SetAlpha(0); w.castGlow:Hide() end
  if w.castBar and w.castBar._ffBarSkin and ns.btnSkin then
    ns.btnSkin.setBarProgress(w.castBar, 0, { hide = true })
  elseif w.castFill then
    w.castFill:SetWidth(0); w.castFill:Hide()
  end

  a.iconPop = { t = 0, popDur = 0.35, burstDur = 0.48 }
  a.crest   = { t = 0, dur = 0.50 }
  a.sign    = { t = 0, dur = 0.50 }
  a.dangle  = { t = 0, dur = 0.90, mode = "bell" }
  a.kettleFlare = { t = 0, dur = 0.45 }
  if type(PlaySoundFile) == "function" then
    try(PlaySoundFile, COOK.BELL_SOUND, "SFX")
  end

  if w.toastWrap and w.toastText then
    local isCampSpell = isCampfireRecipe(name) and not isCampfireKit(name)
    local label = isCampSpell and ("Lit " .. tostring(name or "Campfire")) or ("+1 " .. tostring(name or "Dish"))
    local tc = TOAST_RGB[quality or 1] or TOAST_RGB[1]
    if w.toastWrap._ffPlaqueSkin and ns.btnSkin then
      ns.btnSkin.setPlaqueText(w.toastWrap, label, {
        fill = { 0.11, 0.068, 0.036, 0.97 },
        edge = { tc[1], tc[2], tc[3], 0.96 },
        text = tc,
      }, { padX = 28, minW = 148, maxW = 290 })
    else
      w.toastText:SetText(label)
      w.toastText:SetTextColor(tc[1], tc[2], tc[3])
      for _, e in ipairs(w.toastEdges or {}) do ui.paint(e, { tc[1], tc[2], tc[3], 0.92 }) end
      w.toastWrap:SetWidth(max(132, min(280, #label * 7 + 26)))
    end
    w.toastWrap:ClearAllPoints()
    w.toastWrap:SetPoint("BOTTOM", w.castBar or w.detail, "TOP", 0, 8)
    w.toastWrap:SetAlpha(0)
    w.toastWrap:Show()
    a.toast = { t = 0, dur = 1.40 }
  end

  COOK.syncAnimDriver()
end

function COOK.playCampfireAnim()
  local w = COOK.window
  if not (w and w.frame and w.frame:IsShown()) then return end
  COOK.anim.campfire = { t = 0, dur = 0.65 }
  COOK.anim.dangle = { t = 0, dur = 0.42, mode = "campfire" }
  COOK.syncAnimDriver()
end

function COOK.stepAnim(dt)
  dt = max(0, safeNum(dt, 0))
  local w = COOK.window
  if not w then COOK.stopAnimDriver() return end
  local a = COOK.anim

  -- 1. Active cooking: flickering hearth-ember glow, 4 rising steam wisps, simmering sign bob, dangle sway & cast bar
  if a.cooking then
    local st = a.cooking
    st.elapsed = st.elapsed + dt
    st.phase = st.phase + dt
    local p = min(1, st.elapsed / max(0.05, st.dur))
    local rem = max(0, st.dur - st.elapsed)

    -- Flickering hearth-ember glow behind CookCrest & cast progress bar
    local flicker = 0.55 + 0.30 * sin(st.phase * 7.5) + 0.15 * sin(st.phase * 13.0)
    if w.crestGlow then
      w.crestGlow:SetAlpha(min(0.95, max(0.18, 0.72 * flicker)))
      w.crestGlow:Show()
    end
    if w.castBar and w.castBar._ffBarSkin and ns.btnSkin then
      ns.btnSkin.setBarProgress(w.castBar, p, { trackW = w.castTrackW })
    elseif w.castFill and w.castTrackW then
      local fw = max(2, floor(w.castTrackW * p))
      w.castFill:SetWidth(fw)
      w.castFill:Show()
      if w.castHi then w.castHi:Show() end
    end
    if w.castGlow and w.castTrackW then
      w.castGlow:ClearAllPoints()
      w.castGlow:SetPoint("CENTER", w.castBar, "LEFT", max(10, floor(3 + w.castTrackW * p)), 0)
      w.castGlow:SetAlpha(min(0.88, 0.72 * flicker))
      w.castGlow:Show()
    end
    if w.castText then
      w.castText:SetTextColor(STYLE.brightIvory[1], STYLE.brightIvory[2], STYLE.brightIvory[3])
      if w.batch and w.batch.active and ns.btnSkin and ns.btnSkin.formatBatchProgress then
        local btxt = ns.btnSkin.formatBatchProgress(w.batch, rem, batchVerb(st.name or w.batch.recipeName))
        if btxt and btxt ~= w._lastBatchText then
          w._lastBatchText = btxt
          w.castText:SetText(btxt)
        end
      else
        local fallback = isCampfireKit(st.name) and "Campfire Kit" or (isCampfireRecipe(st.name) and "Campfire" or "Dish")
        w.castText:SetText(string.format("%s %s... %.1fs", castVerb(st.name), st.name or fallback, rem))
      end
    end

    -- 4 translucent rising steam wisps floating upward from the recipe icon + 2 from the simmering topper stewpot
    if w.steamWisps and w.iconFrame then
      for i, sp in ipairs(w.steamWisps) do
        local u = (st.phase * 0.58 + (i - 1) * 0.25) % 1.0
        local alpha = u < 0.18 and (u / 0.18) or ((1 - (u - 0.18) / 0.82) ^ 1.3)
        if i <= 4 then
          local dx = ((i - 2.5) * 9) + 5.0 * sin(u * pi * 2.0 + i * 1.3)
          local dy = 2 + u * 26
          local sz = 20 + u * 16
          sp:SetSize(sz, sz)
          sp:ClearAllPoints()
          sp:SetPoint("CENTER", w.iconFrame, "TOP", dx, dy)
          sp:SetAlpha(0.74 * alpha)
        elseif w.signWrap then
          local k = i - 4
          local dx = (k == 1 and -10 or 8) + 4.5 * sin(u * pi * 2.0 + k * 2.1)
          local dy = -16 + u * 36
          local sz = 28 + u * 20
          sp:SetSize(sz, sz)
          sp:ClearAllPoints()
          sp:SetPoint("CENTER", w.signWrap, "TOP", dx, dy)
          sp:SetAlpha(0.68 * alpha)
        end
        sp:Show()
      end
    end

    -- Live stirring wooden spoon inside the stewpot mouth (elliptical sweep + gentle tilt)
    if w.spoonTex and w.signWrap then
      local stirSpeed = 4.4
      local sdx = cos(st.phase * stirSpeed) * 7.5
      local sdy = sin(st.phase * stirSpeed) * 2.1
      local srot = -0.16 * sin(st.phase * stirSpeed + 0.35)
      w.spoonTex:ClearAllPoints()
      w.spoonTex:SetPoint("CENTER", w.signWrap, "CENTER", SPOON_BASE_X + sdx, SPOON_BASE_Y + sdy)
      try(w.spoonTex.SetRotation, w.spoonTex, srot)
      w.spoonTex:Show()
    end

    -- Glowing flickering flames & warm firelight directly underneath the cast-iron kettle belly
    if w.signWrap then
      local flA = 0.68 + 0.18 * sin(st.phase * 9.2) + 0.10 * sin(st.phase * 15.7)
      local flB = 0.66 + 0.18 * sin(st.phase * 10.6 + 2.3) + 0.10 * cos(st.phase * 14.3)
      if w.kettleGlow then
        w.kettleGlow:SetSize(104 + 14 * flicker, 52 + 10 * flicker)
        w.kettleGlow:SetAlpha(min(0.92, max(0.46, 0.78 * flicker)))
        w.kettleGlow:Show()
      end
      if w.flameA then
        w.flameA:SetSize(62 + 8 * sin(st.phase * 8.1), 36 + 11 * flA)
        w.flameA:ClearAllPoints()
        w.flameA:SetPoint("BOTTOM", w.signWrap, "CENTER", -7 + 2.4 * sin(st.phase * 6.4), FLAME_BASE_Y)
        w.flameA:SetAlpha(min(0.96, max(0.48, 0.88 * flA)))
        w.flameA:Show()
      end
      if w.flameB then
        w.flameB:SetSize(56 + 8 * cos(st.phase * 9.3), 34 + 10 * flB)
        w.flameB:ClearAllPoints()
        w.flameB:SetPoint("BOTTOM", w.signWrap, "CENTER", 8 + 2.2 * cos(st.phase * 7.1), FLAME_BASE_Y + 1)
        w.flameB:SetAlpha(min(0.92, max(0.45, 0.84 * flB)))
        w.flameB:Show()
      end
    end

    -- Gentle simmering rock/bob on CookSign & warm sway on CookDangle
    if not a.sign and w.signWrap and w.frame then
      local bobY = 2.4 * sin(st.phase * 5.2)
      local rot  = 0.028 * sin(st.phase * 3.8)
      w.signWrap:ClearAllPoints()
      w.signWrap:SetPoint("BOTTOM", w.frame, "TOP", SIGN_BASE_X, SIGN_BASE_Y + bobY)
      if w.signTex then try(w.signTex.SetRotation, w.signTex, rot) end
    end
    if not a.dangle and w.dangleWrap and w.frame then
      local swayX = 2.2 * sin(st.phase * 3.1)
      local rot   = 0.042 * sin(st.phase * 3.1)
      w.dangleWrap:ClearAllPoints()
      w.dangleWrap:SetPoint("TOP", w.frame, "TOPRIGHT", DANGLE_BASE_X + swayX, DANGLE_BASE_Y)
      if w.dangleTex then try(w.dangleTex.SetRotation, w.dangleTex, rot) end
    end

    if st.elapsed >= st.dur + 0.15 then
      COOK.stopCookAnim()
    end
  end

  -- 2. Dish cooked springy 1.28x -> 1.0x recipe icon pop (0.35s) + golden sizzle burst (0.48s)
  if a.iconPop then
    local st = a.iconPop
    st.t = st.t + dt
    if st.t < st.popDur then
      local u = st.t / st.popDur
      local s
      if u < 0.22 then
        s = 1.0 + 0.28 * sin((u / 0.22) * (pi * 0.5))
      else
        local v = (u - 0.22) / 0.78
        s = 1.0 + 0.28 * exp(-5.0 * v) * cos(v * pi * 2.2) * (1 - v)
      end
      if w.iconWrap then try(w.iconWrap.SetScale, w.iconWrap, s) end
    elseif w.iconWrap then
      try(w.iconWrap.SetScale, w.iconWrap, 1.0)
    end

    if st.t < st.burstDur then
      local u = st.t / st.burstDur
      local alpha = u < 0.12 and (u / 0.12) or ((1 - (u - 0.12) / 0.88) ^ 1.8)
      local easeOut = 1 - (1 - u) ^ 2
      if w.burstGlow then
        w.burstGlow:SetSize(52 + 32 * easeOut, 52 + 32 * easeOut)
        w.burstGlow:SetAlpha(0.90 * alpha)
        w.burstGlow:Show()
      end
      if w.burstRing then
        w.burstRing:SetSize(38 + 56 * easeOut, 38 + 56 * easeOut)
        w.burstRing:SetAlpha(0.84 * alpha)
        w.burstRing:Show()
      end
      if w.burstTwinkle then
        w.burstTwinkle:SetSize(22 + 16 * sin(u * pi), 22 + 16 * sin(u * pi))
        w.burstTwinkle:SetAlpha(0.92 * alpha)
        try(w.burstTwinkle.SetRotation, w.burstTwinkle, u * 2.2)
        w.burstTwinkle:Show()
      end
    else
      if w.burstGlow then w.burstGlow:SetAlpha(0); w.burstGlow:Hide() end
      if w.burstRing then w.burstRing:SetAlpha(0); w.burstRing:Hide() end
      if w.burstTwinkle then w.burstTwinkle:SetAlpha(0); w.burstTwinkle:Hide() end
    end

    if st.t >= st.popDur and st.t >= st.burstDur then
      if w.iconWrap then try(w.iconWrap.SetScale, w.iconWrap, 1.0) end
      if w.burstGlow then w.burstGlow:SetAlpha(0); w.burstGlow:Hide() end
      if w.burstRing then w.burstRing:SetAlpha(0); w.burstRing:Hide() end
      if w.burstTwinkle then w.burstTwinkle:SetAlpha(0); w.burstTwinkle:Hide() end
      a.iconPop = nil
    end
  end

  -- 3. Rising quality-tinted "+1 <Dish Name>" floating toast (~20px over 1.4s)
  if a.toast then
    local st = a.toast
    st.t = st.t + dt
    if st.t < st.dur and w.toastWrap then
      local u = st.t / st.dur
      local dy = 20 * (1 - (1 - u) ^ 2.2)
      local alpha
      if u < 0.10 then
        alpha = u / 0.10
      elseif u < 0.64 then
        alpha = 1.0
      else
        alpha = (1 - (u - 0.64) / 0.36) ^ 1.6
      end
      w.toastWrap:ClearAllPoints()
      w.toastWrap:SetPoint("BOTTOM", w.castBar or w.detail, "TOP", 0, 8 + dy)
      w.toastWrap:SetAlpha(alpha)
      w.toastWrap:Show()
    else
      if w.toastWrap then
        w.toastWrap:SetAlpha(0)
        w.toastWrap:Hide()
      end
      a.toast = nil
    end
  end

  -- 4. CookCrest medallion pulse (1.0 -> 1.14 -> 1.0)
  if a.crest then
    local st = a.crest
    st.t = st.t + dt
    if st.t < st.dur and w.crestInner then
      local u = st.t / st.dur
      local s = sin(u * pi)
      try(w.crestInner.SetScale, w.crestInner, 1.0 + 0.14 * s)
      if w.crestGlow then
        w.crestGlow:SetAlpha(0.80 * s)
        w.crestGlow:Show()
      end
    else
      if w.crestInner then try(w.crestInner.SetScale, w.crestInner, 1.0) end
      if not a.cooking and w.crestGlow then w.crestGlow:SetAlpha(0); w.crestGlow:Hide() end
      a.crest = nil
    end
  end

  -- 5. Celebratory damped bounce on CookSign (0.50s)
  if a.sign then
    local st = a.sign
    st.t = st.t + dt
    if st.t < st.dur and w.signWrap and w.frame then
      local u = st.t / st.dur
      local decay = exp(-4.8 * u) * (1 - u)
      local dx = 2.4 * sin(u * pi * 2.0) * decay
      local dy = 6.0 * sin(u * pi * 2.5) * decay
      local rot = 0.068 * sin(u * pi * 2.5) * decay
      w.signWrap:ClearAllPoints()
      w.signWrap:SetPoint("BOTTOM", w.frame, "TOP", SIGN_BASE_X + dx, SIGN_BASE_Y + dy)
      if w.signTex then try(w.signTex.SetRotation, w.signTex, rot) end
    else
      restoreSignRest()
      a.sign = nil
    end
  end

  -- 6. Celebratory sway/bob on CookDangle (0.50s)
  if a.dangle then
    local st = a.dangle
    st.t = st.t + dt
    if st.t < st.dur and w.dangleWrap and w.frame then
      local u = st.t / st.dur
      local dx, dy, rot
      if st.mode == "bell" then
        -- Brisk damped pendulum swing + tiny lively vertical hop as the brass bell chimes
        local decay = exp(-3.4 * u) * (1 - u)
        dx = 6.2 * sin(u * pi * 5.0) * decay
        dy = 3.2 * abs(sin(u * pi * 4.0)) * exp(-4.8 * u) * (1 - u)
        rot = 0.145 * sin(u * pi * 5.0) * decay
        if u < 0.72 then
          local gu = u / 0.72
          local ga = gu < 0.10 and (gu / 0.10) or ((1 - (gu - 0.10) / 0.90) ^ 1.8)
          if w.bellGlow then
            w.bellGlow:SetSize(42 + 24 * (1 - (1 - gu) ^ 2), 42 + 24 * (1 - (1 - gu) ^ 2))
            w.bellGlow:SetAlpha(0.88 * ga)
            w.bellGlow:Show()
          end
          if w.bellTwinkle then
            w.bellTwinkle:SetSize(18 + 14 * sin(gu * pi), 18 + 14 * sin(gu * pi))
            w.bellTwinkle:SetAlpha(0.95 * ga)
            try(w.bellTwinkle.SetRotation, w.bellTwinkle, gu * 2.4)
            w.bellTwinkle:Show()
          end
        else
          if w.bellGlow then w.bellGlow:SetAlpha(0); w.bellGlow:Hide() end
          if w.bellTwinkle then w.bellTwinkle:SetAlpha(0); w.bellTwinkle:Hide() end
        end
      else
        local decay = exp(-4.0 * u) * (1 - u)
        dx = (st.mode == "crafted" and 5.0 or 3.6) * sin(u * pi * 3.0) * decay
        dy = (st.mode == "crafted" and -3.4 or -1.8) * sin(u * pi * 2.5) * decay
        rot = (st.mode == "crafted" and 0.095 or 0.070) * sin(u * pi * 3.0) * decay
      end
      w.dangleWrap:ClearAllPoints()
      w.dangleWrap:SetPoint("TOP", w.frame, "TOPRIGHT", DANGLE_BASE_X + dx, DANGLE_BASE_Y + dy)
      if w.dangleTex then try(w.dangleTex.SetRotation, w.dangleTex, rot) end
    else
      restoreDangleRest()
      a.dangle = nil
    end
  end

  -- 6b. Dish-completion under-kettle flame flare & finishing spoon swirl (0.45s)
  if a.kettleFlare then
    local st = a.kettleFlare
    st.t = st.t + dt
    if st.t < st.dur and w.signWrap then
      local u = st.t / st.dur
      local env = u < 0.18 and (u / 0.18) or ((1 - (u - 0.18) / 0.82) ^ 1.35)
      if not a.cooking then
        -- Finishing flame flare underneath the kettle + happy finishing spoon swirl easing back to rest
        if w.kettleGlow then
          w.kettleGlow:SetSize(118 + 18 * env, 60 + 12 * env)
          w.kettleGlow:SetAlpha(min(0.96, 0.92 * env))
          w.kettleGlow:Show()
        end
        if w.flameA then
          w.flameA:SetSize(68 + 10 * env, 42 + 16 * env)
          w.flameA:ClearAllPoints()
          w.flameA:SetPoint("BOTTOM", w.signWrap, "CENTER", -6 + 2.0 * sin(u * pi * 3.0), FLAME_BASE_Y)
          w.flameA:SetAlpha(min(0.98, 0.96 * env))
          w.flameA:Show()
        end
        if w.flameB then
          w.flameB:SetSize(62 + 10 * env, 40 + 15 * env)
          w.flameB:ClearAllPoints()
          w.flameB:SetPoint("BOTTOM", w.signWrap, "CENTER", 7 + 2.0 * cos(u * pi * 3.0), FLAME_BASE_Y + 1)
          w.flameB:SetAlpha(min(0.95, 0.92 * env))
          w.flameB:Show()
        end
        if w.spoonTex then
          local decay = 1 - u
          local sdx = sin(u * pi * 2.0) * 6.5 * decay
          local sdy = sin(u * pi * 2.0 + 1.2) * 2.0 * decay
          local srot = 0.22 * sin(u * pi * 2.0) * decay
          w.spoonTex:ClearAllPoints()
          w.spoonTex:SetPoint("CENTER", w.signWrap, "CENTER", SPOON_BASE_X + sdx, SPOON_BASE_Y + sdy)
          try(w.spoonTex.SetRotation, w.spoonTex, srot)
          w.spoonTex:Show()
        end
      end
    else
      if not a.cooking then
        hideKettleFlames()
        restoreSpoonRest()
      end
      a.kettleFlare = nil
    end
  end
  -- 7. Campfire ember flash + gentle header warm glow pulse (0.65s)
  if a.campfire then
    local st = a.campfire
    st.t = st.t + dt
    if st.t < st.dur then
      local u = st.t / st.dur
      local s = sin(u * pi)
      if w.campfireGlow then
        w.campfireGlow:SetAlpha(0.88 * s)
        w.campfireGlow:Show()
      end
      if w.headerGlow then
        w.headerGlow:SetAlpha(0.32 * s)
        w.headerGlow:Show()
      end
    else
      if w.campfireGlow then w.campfireGlow:SetAlpha(0); w.campfireGlow:Hide() end
      if w.headerGlow then w.headerGlow:SetAlpha(0); w.headerGlow:Hide() end
      a.campfire = nil
    end
  end

  COOK.syncAnimDriver()
end

-- ------------------------------------------------------------ craft actions --
local function craftRecipe(rec, count)
  if not rec then return false end
  if not COOK.atCooking then return false end
  if ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead() then return false end
  count = max(1, floor(safeNum(count, 1)))
  COOK.anim.pendingName = rec.name
  local w = COOK.window
  if w then
    if count > 1 then
      w.batch = {
        total = count,
        done = 0,
        active = true,
        recipeName = rec.name,
        recipeID = rec.recipeID,
        castDur = nil,
        castEnd = nil,
      }
      w._lastBatchText = nil
    else
      w.batch = nil
      w._lastBatchText = nil
    end
  end
  if rec.api == "modern" and type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.CraftRecipe) == "function" then
    try(C_TradeSkillUI.CraftRecipe, rec.recipeID, count)
    return true
  elseif rec.index and type(DoTradeSkill) == "function" then
    try(DoTradeSkill, rec.index, count)
    return true
  end
  return false
end

local function updateCampfireButton(force, countCache)
  local w = COOK.window
  if not (w and w.campfireBtn) then return false end
  local bagRev = (ns.btnSkin and ns.btnSkin.getBagRev) and ns.btnSkin.getBagRev() or 0
  local comb = inCombat()
  if not force and w.bestCampfire and w._lastCampRev == bagRev and w._lastCampCombat == comb then
    return false
  end
  w._lastCampRev, w._lastCampCombat = bagRev, comb
  local best = COOK.bestCampfire()
  w.bestCampfire = best
  if w.campfireIcon then setTexIfChanged(w.campfireIcon, best.icon or COOK.CAMPFIRE_ICON) end
  if w.campfireName then
    w.campfireName:SetText(best.shortLabel or best.name)
    if best.kind == "kit" then
      w.campfireName:SetTextColor(1.00, 0.92, 0.56)
    elseif best.canLight then
      w.campfireName:SetTextColor(1.00, 0.88, 0.48)
    else
      w.campfireName:SetTextColor(1.00, 0.62, 0.48)
    end
  end
  if w.campfireCount then
    if best.kind == "kit" then
      w.campfireCount:SetText("x" .. tostring(best.count))
      w.campfireCount:SetTextColor(0.64, 0.98, 0.70)
    elseif best.canLight then
      w.campfireCount:SetText("x" .. tostring(best.woodCount or 0))
      w.campfireCount:SetTextColor(1.00, 0.88, 0.48)
    else
      w.campfireCount:SetText("0")
      w.campfireCount:SetTextColor(1.00, 0.54, 0.48)
    end
  end
  if not inCombat() then
    try(w.campfireBtn.SetAttribute, w.campfireBtn, "type", "macro")
    try(w.campfireBtn.SetAttribute, w.campfireBtn, "macrotext", best.macrotext)
    if w.startFireBtn then
      try(w.startFireBtn.SetAttribute, w.startFireBtn, "type", "macro")
      try(w.startFireBtn.SetAttribute, w.startFireBtn, "macrotext", best.macrotext)
    end
  end
  if w.startFireSub then
    if best.kind == "kit" then
      w.startFireSub:SetText(tostring(best.name) .. " (x" .. tostring(best.count or 0) .. ")")
    elseif best.canLight then
      w.startFireSub:SetText("Simple Wood & Flint - Ready")
    else
      w.startFireSub:SetText(tostring(best.missingText or "Need Wood & Flint"))
    end
  end
  if type(w.hearthChips) == "table" then
    for _, chip in ipairs(w.hearthChips) do
      local cnt = 0
      if chip.itemId == COOK.SIMPLE_WOOD_ID then
        cnt = best.woodCount or itemBagCount(chip.itemId)
      elseif chip.itemId == COOK.FLINT_TINDER_ID then
        cnt = best.flintCount or itemBagCount(chip.itemId)
      else
        cnt = itemBagCountCached(chip.itemId, countCache)
      end
      chip.count = cnt
      local cs = cnt > 0 and STYLE.supplyReady or STYLE.supplyEmpty
      if chip._ffBtnSkin and ns.btnSkin then
        ns.btnSkin.setButtonStyle(chip, cs, cnt > 0)
      end
      if chip.nameText then ns.btnSkin.setColorIf(chip.nameText, cs.text[1], cs.text[2], cs.text[3]) end
      if chip.countText then
        ns.btnSkin.setTextIf(chip.countText, "x" .. tostring(cnt))
        ns.btnSkin.setColorIf(chip.countText, cs.count[1], cs.count[2], cs.count[3])
      end
      if chip.icon and chip.icon.tex then
        local _, _, _, _, _, liveIcon = resolveItemInfo(chip.itemId)
        setTexIfChanged(chip.icon.tex, liveIcon or (chip.spec and chip.spec.icon) or COOK.ICON)
        try(chip.icon.tex.SetDesaturated, chip.icon.tex, cnt == 0)
      end
    end
  end
  local campSig = tostring(best.kind) .. ":" .. tostring(best.id or "") .. ":" .. tostring(best.count or 0)
    .. ":" .. tostring(best.woodCount or 0) .. ":" .. tostring(best.flintCount or 0) .. ":" .. tostring(best.macrotext or "")
  if type(w.hearthChips) == "table" then
    for _, chip in ipairs(w.hearthChips) do campSig = campSig .. ":" .. tostring(chip.count or 0) end
  end
  local campChanged = (w._lastCampSig ~= campSig) or (force == true)
  w._lastCampSig = campSig
  if campChanged then
    if ns.btnSkin and ns.btnSkin.syncSecureOverlays then
      ns.btnSkin.syncSecureOverlays(w.frame)
    end
    updateCastStatus(w)
  end
  return campChanged
end

-- ------------------------------------------------------------- window build --
local function makeRecipeRow(w, idx)
  local rowW = w.leftW - 12
  local r = x.newFrame("Button", nil, w.leftList)
  r:SetSize(rowW, COOK.LIST_ROW_H)
  r:SetPoint("TOPLEFT", w.leftList, "TOPLEFT", 6, -8 - (idx - 1) * (COOK.LIST_ROW_H + COOK.LIST_ROW_GAP))

  r.bg = r:CreateTexture(nil, "BACKGROUND")
  r.bg:SetAllPoints()
  local adSt = tradeAdStyle()
  r.adBar = r:CreateTexture(nil, "BORDER")
  r.adBar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
  r.adBar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
  r.adBar:SetWidth(2)
  if adSt then ui.paint(r.adBar, adSt.adBar) end
  r.adBar:Hide()

  r.pickBar = r:CreateTexture(nil, "BORDER")
  r.pickBar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
  r.pickBar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
  r.pickBar:SetWidth(2)
  ui.paint(r.pickBar, STYLE.goldBar)
  r.pickBar:Hide()

  r.pickEdge = r:CreateTexture(nil, "BORDER")
  r.pickEdge:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
  r.pickEdge:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, 0)
  r.pickEdge:SetHeight(1)
  ui.paint(r.pickEdge, STYLE.pickLine)
  r.pickEdge:Hide()

  r.botRule = r:CreateTexture(nil, "BORDER")
  r.botRule:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 6, 0)
  r.botRule:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -6, 0)
  r.botRule:SetHeight(1)
  ui.paint(r.botRule, STYLE.rowLine)

  local hl = r:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  ui.paint(hl, STYLE.hoverFill)

  if ns.btnSkin and ns.btnSkin.makeDiffPip then
    r.diffPip = ns.btnSkin.makeDiffPip(r, 8)
  end

  r.icon = makeBorderedIcon(r, 18)
  r.icon:SetPoint("LEFT", r, "LEFT", 6, 0)
  r.icon:Hide()

  r.badge = makeBadge(r, 28, 16)
  r.badge:SetPoint("RIGHT", r, "RIGHT", -8, 0)
  if r.badge.bg then r.badge.bg:Hide() end
  for _, e in ipairs(r.badge.edges or {}) do e:Hide() end
  r.badge.label:ClearAllPoints()
  r.badge.label:SetPoint("RIGHT", r.badge, "RIGHT", 0, 0)
  r.badge.label:SetJustifyH("RIGHT")

  if ns.btnSkin and ns.btnSkin.makeTradeAdBadge then
    r.adBadge = ns.btnSkin.makeTradeAdBadge(r, nil, { slate = true })
  else
    r.adBadge = makeBadge(r, 22, 14)
    try(r.adBadge.EnableMouse, r.adBadge, false)
  end
  if r.adBadge then
    r.adBadge:SetPoint("RIGHT", r, "RIGHT", -34, 0)
    r.adBadge:Hide()
  end
  if ns.btnSkin and ns.btnSkin.makeFavStar then
    r.favBtn = ns.btnSkin.makeFavStar(r, 14, function()
      if not r.recipe then return end
      clickSound()
      ns.btnSkin.toggleRecipeFavorite("cooking", r.recipe)
      w._sortDirty = true
      COOK.drawWindow({ noRescan = true })
    end)
    if r.favBtn then
      r.favBtn:SetPoint("RIGHT", r, "RIGHT", -36, 0)
      local fHook = r.favBtn.HookScript or r.favBtn.SetScript
      fHook(r.favBtn, "OnEnter", function()
        r._hovered = true
        if r.favBtn then r.favBtn:SetAlpha(1.0) end
      end)
      fHook(r.favBtn, "OnLeave", function()
        r._hovered = false
        if r.favBtn then
          r.favBtn:SetAlpha((r.recipe and r.recipe.isFav == true) and 1.0 or 0)
        end
      end)
    end
  end

  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  r.name:SetPoint("LEFT", r, "LEFT", 18, 0)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(r.name, "rowName") end
  r.name:SetWidth(rowW - 76)
  r.name:SetJustifyH("LEFT")
  try(r.name.SetWordWrap, r.name, false)

  r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.sub:SetPoint("LEFT", r, "LEFT", 18, 0)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(r.sub, "rowSub") end
  r.sub:SetWidth(rowW - 76)
  r.sub:SetJustifyH("LEFT")
  r.sub:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  try(r.sub.SetWordWrap, r.sub, false)
  r.sub:Hide()

  r:SetScript("OnClick", function(self)
    if not self.recipe then return end
    if ns.btnSkin and ns.btnSkin.handleItemClick and ns.btnSkin.handleItemClick(self.recipe.itemLink, self.recipe.name, self.recipe.itemID) then
      return
    end
    clickSound()
    if w.pickKey ~= self.recipe.key then
      w.reagentScroll = 0
    end
    w.pickKey = self.recipe.key
    w.qty = 1
    COOK.drawWindow({ noRescan = true })
  end)
  r:SetScript("OnEnter", function(self)
    self._hovered = true
    if self.favBtn then
      self.favBtn:SetAlpha((self.recipe and self.recipe.isFav == true) and 1.0 or 0.75)
    end
    if not self.recipe then return end
    if ns.btnSkin and ns.btnSkin.showRecipeTooltip then
      ns.btnSkin.showRecipeTooltip(self, self.recipe)
    end
  end)
  r:SetScript("OnLeave", function(self)
    self._hovered = false
    if self.favBtn then
      self.favBtn:SetAlpha((self.recipe and self.recipe.isFav == true) and 1.0 or 0)
    end
    x.hideTooltip()
  end)
  r:Hide()
  return r
end

local function scrollReagents(w, delta)
  if not (w and w.selected) then return end
  local regs = w.selected.reagents
  local nRegs = type(regs) == "table" and #regs or 0
  local maxOff = max(0, nRegs - (w._visibleReagentRows or COOK.MAX_REAGENTS))
  local cur = w.reagentScroll or 0
  local nxt = max(0, min(maxOff, cur - safeNum(delta, 0)))
  if nxt ~= cur then
    w.reagentScroll = nxt
    COOK.drawWindow({ noRescan = true })
  end
end

COOK.REAGENT_ROW_H, COOK.REAGENT_PITCH, COOK.REAGENT_TOP = 34, 38, 24
COOK.REAGENT_BOX_Y, COOK.REAGENT_BOX_H = -88, 248
COOK.REAGENT_BOX_Y_REQ, COOK.REAGENT_BOX_H_REQ = -114, 210
COOK.CAST_Y, COOK.QTY_Y, COOK.BTN_Y = -344, -384, -384

local function makeReagentRow(w, idx)
  local rowW = w.rightW - 32
  local host = w.reagentBox or w.detail
  local r = x.newFrame("Button", nil, host)
  r:SetSize(rowW, COOK.REAGENT_ROW_H)
  r:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -COOK.REAGENT_TOP - (idx - 1) * COOK.REAGENT_PITCH)
  try(r.SetFrameLevel, r, safeNum(try(host.GetFrameLevel, host), 0) + 3)

  if ns.btnSkin and ns.btnSkin.skinSlatePane then
    local sk = ns.btnSkin.skinSlatePane(r, {
      fill = ns.btnSkin.SLATE.reagentBg,
      edge = ns.btnSkin.SLATE.reagentEdge,
    })
    r.bg = sk and sk.bg
  else
    r.bg = paintBox(r, { 0.047, 0.059, 0.078, 0.98 }, { 0.141, 0.169, 0.220, 1.00 })
  end

  local hl = r:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  ui.paint(hl, STYLE.hoverFill)

  r.icon = makeBorderedIcon(r, 24)
  r.icon:SetPoint("LEFT", r, "LEFT", 8, 0)
  if r.icon then try(r.icon.EnableMouse, r.icon, false) end

  r.countBadge = makeBadge(r, 64, 18)
  r.countBadge:SetPoint("RIGHT", r, "RIGHT", -10, 0)
  if r.countBadge.bg then r.countBadge.bg:Hide() end
  for _, e in ipairs(r.countBadge.edges or {}) do e:Hide() end
  r.countBadge.label:ClearAllPoints()
  r.countBadge.label:SetPoint("RIGHT", r.countBadge, "RIGHT", 0, 0)
  r.countBadge.label:SetJustifyH("RIGHT")
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(r.countBadge.label, "reagentName") end
  if r.countBadge then try(r.countBadge.EnableMouse, r.countBadge, false) end
  r.count = r.countBadge.label

  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.name:SetPoint("LEFT", r.icon, "RIGHT", 10, 0)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(r.name, "reagentName", { color = { 0.910, 0.929, 0.969 } }) end
  r.name:SetPoint("RIGHT", r.countBadge, "LEFT", -8, 0)
  r.name:SetJustifyH("LEFT")
  r.name:SetTextColor(0.910, 0.929, 0.969)
  try(r.name.SetWordWrap, r.name, false)

  try(r.EnableMouseWheel, r, true)
  r:SetScript("OnMouseWheel", function(_, delta) scrollReagents(w, delta) end)
  r:SetScript("OnClick", function(self)
    local rg = self.reagent
    if rg and ns.btnSkin and ns.btnSkin.handleItemClick then
      ns.btnSkin.handleItemClick(rg.link, rg.name, rg.id, w.selected, rg.index)
    end
  end)
  r:SetScript("OnEnter", function(self)
    local rg = self.reagent
    if rg and ns.btnSkin and ns.btnSkin.showReagentTooltip then
      ns.btnSkin.showReagentTooltip(self, rg, { recipe = w.selected })
      return
    end
    local tt = GameTooltip
    if not (rg and tt) then return end
    try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
    if rg.id and tt.SetItemByID then
      try(tt.SetItemByID, tt, rg.id)
    elseif w.selected and w.selected.index and rg.index and tt.SetTradeSkillReagentItem then
      try(tt.SetTradeSkillReagentItem, tt, w.selected.index, rg.index)
    else
      try(tt.SetText, tt, rg.name or "Ingredient", 1, 0.90, 0.46)
    end
    try(tt.Show, tt)
  end)
  r:SetScript("OnLeave", function() x.hideTooltip() end)
  r:Hide()
  return r
end

local function setQty(w, val)
  local maxAvail = (w.selected and w.selected.numAvailable or 0)
  local cap = max(1, maxAvail)
  local q = max(1, min(cap, floor(safeNum(val, 1))))
  w.qty = q
  if w.qtyBox then
    w.qtySuppress = true
    w.qtyBox:SetText(tostring(q))
    w.qtySuppress = false
  end
  if w.cookOneBtn and w.cookOneBtn.labelText then
    local sel = w.selected
    if isCampfireKit(sel) then
      if COOK.atCooking and not (ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()) then ns.btnSkin.setTextIf(w.cookOneBtn.labelText, q == 1 and "Make 1" or ("Make " .. tostring(q))) end
    elseif isCampfireRecipe(sel) then
      if COOK.atCooking and not (ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()) then ns.btnSkin.setTextIf(w.cookOneBtn.labelText, q == 1 and "Light Campfire" or ("Light " .. tostring(q))) end
    else
      if COOK.atCooking and not (ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()) then ns.btnSkin.setTextIf(w.cookOneBtn.labelText, q == 1 and "Cook 1" or ("Cook " .. tostring(q))) end
    end
  end
end

function COOK.makeWindow()
  if COOK.window then return COOK.window end
  local f = x.newFrame("Frame", "FantasyForceCookingUI", UIParent)
  if not f then return nil end
  f:SetSize(COOK.WIN_W, COOK.WIN_H)
  f:Hide()
  try(f.SetFrameStrata, f, "MEDIUM") -- above Blizzard ProfessionsFrame children (level 60), below WorldMapFrame (HIGH/FULLSCREEN)
  try(f.SetFrameLevel, f, 60)
  try(f.SetClampedToScreen, f, true)
  try(f.SetDontSavePosition, f, true)
  f:SetMovable(true)
  f:EnableMouse(true)

  local savedPos = type(FantasyForceDB) == "table" and type(FantasyForceDB.windows) == "table" and FantasyForceDB.windows.CookingUI or nil
  f:ClearAllPoints()
  if type(savedPos) == "table" and type(savedPos.point) == "string" then
    f:SetPoint(savedPos.point, UIParent, savedPos.relPoint or savedPos.point, safeNum(savedPos.x, 0), safeNum(savedPos.y, 0))
  else
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end

  if ui.addDropShadow then ui.addDropShadow(f, { pad = 26, oy = -5, alpha = 0.66 }) end
  local BS = ns.btnSkin
  local S = BS and BS.SLATE or {}
  local bgTex
  if BS and BS.paintProfSlateFrame then
    local slate = BS.paintProfSlateFrame(f, { key = "cooking", accentRgb = COOK_ACCENT })
    bgTex = slate and slate.outerBg
  else
    bgTex = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    bgTex:SetAllPoints(f)
    ui.paint(bgTex, { 0.078, 0.090, 0.118, 0.98 })
  end

  -- Subtle warm header flash glow (triggered when lighting a campfire)
  local headerGlow = f:CreateTexture(nil, "BACKGROUND", nil, -3)
  headerGlow:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -4)
  headerGlow:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -4)
  headerGlow:SetHeight(58)
  headerGlow:SetTexture(COOK.GLOW_TEX)
  try(headerGlow.SetBlendMode, headerGlow, "ADD")
  try(headerGlow.SetVertexColor, headerGlow, 1.00, 0.56, 0.16, 1)
  headerGlow:SetAlpha(0)
  headerGlow:Hide()

  -- Drag handle on header rail
  local drag = x.newFrame("Frame", nil, f)
  drag:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  drag:SetPoint("TOPRIGHT", f, "TOPRIGHT", -120, 0)
  drag:SetHeight(62)
  drag:EnableMouse(true)
  drag:RegisterForDrag("LeftButton")
  drag:SetScript("OnDragStart", function() f:StartMoving() end)
  drag:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    if BS and BS.snapFrame then BS.snapFrame(f) end
    if BS and BS.saveProfPos then BS.saveProfPos(f)
    elseif ui.saveWindow then pcall(ui.saveWindow, f, "CookingUI") end
  end)

  -- Proud top-left 64x64 circular Chef's Guild Medallion cleanly seated over top-left corner
  local crestWrap = x.newFrame("Frame", nil, f)
  crestWrap:SetSize(64, 64)
  crestWrap:SetPoint("TOPLEFT", f, "TOPLEFT", -22, 22)
  try(crestWrap.SetFrameLevel, crestWrap, safeNum(try(f.GetFrameLevel, f), 26) + 8)
  crestWrap:EnableMouse(false)

  local crestGlow = crestWrap:CreateTexture(nil, "BACKGROUND")
  crestGlow:SetSize(88, 88)
  crestGlow:SetPoint("CENTER", crestWrap, "CENTER", 0, 0)
  crestGlow:SetTexture(COOK.GLOW_TEX)
  try(crestGlow.SetBlendMode, crestGlow, "ADD")
  try(crestGlow.SetVertexColor, crestGlow, 1.00, 0.54, 0.14, 1)
  crestGlow:SetAlpha(0)
  crestGlow:Hide()

  local crestInner = x.newFrame("Frame", nil, crestWrap)
  crestInner:SetSize(64, 64)
  crestInner:SetPoint("CENTER", crestWrap, "CENTER", 0, 0)
  crestInner:EnableMouse(false)
  local crestTex = crestInner:CreateTexture(nil, "OVERLAY")
  crestTex:SetAllPoints(crestInner)
  crestTex:SetTexture(COOK.CREST_TEX)

  -- Hand-painted simmering stewpot & herbs topper sign (288x144 >= 280 wide, cleanly seated on top rim)
  local signWrap = x.newFrame("Frame", nil, f)
  signWrap:SetSize(288, 144)
  signWrap:SetPoint("BOTTOM", f, "TOP", SIGN_BASE_X, SIGN_BASE_Y)
  try(signWrap.SetFrameLevel, signWrap, safeNum(try(f.GetFrameLevel, f), 26) + 7)
  signWrap:EnableMouse(true)
  try(signWrap.SetHitRectInsets, signWrap, 28, 28, 18, 22)
  signWrap:RegisterForDrag("LeftButton")
  signWrap:SetScript("OnDragStart", function() f:StartMoving() end)
  signWrap:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    if BS and BS.snapFrame then BS.snapFrame(f) end
    if BS and BS.saveProfPos then BS.saveProfPos(f)
    elseif ui.saveWindow then pcall(ui.saveWindow, f, "CookingUI") end
  end)
  local signTex = signWrap:CreateTexture(nil, "ARTWORK")
  signTex:SetAllPoints(signWrap)
  signTex:SetTexture(COOK.SIGN_TEX)

  -- Separate carved wooden spoon resting inside the stewpot mouth (stirs smoothly while cooking)
  local spoonTex = signWrap:CreateTexture(nil, "OVERLAY", nil, 1)
  spoonTex:SetSize(SPOON_SIZE, SPOON_SIZE)
  spoonTex:SetPoint("CENTER", signWrap, "CENTER", SPOON_BASE_X, SPOON_BASE_Y)
  spoonTex:SetTexture(COOK.SPOON_TEX)
  try(spoonTex.SetRotation, spoonTex, SPOON_REST_ROT)

  -- Warm additive hearth firelight & dual counter-phased flame clusters directly under the kettle belly
  local kettleGlow = signWrap:CreateTexture(nil, "OVERLAY", nil, 2)
  kettleGlow:SetSize(106, 54)
  kettleGlow:SetPoint("CENTER", signWrap, "CENTER", KETTLE_GLOW_X, KETTLE_GLOW_Y)
  kettleGlow:SetTexture(COOK.GLOW_TEX)
  try(kettleGlow.SetBlendMode, kettleGlow, "ADD")
  try(kettleGlow.SetVertexColor, kettleGlow, 1.00, 0.46, 0.10, 1)
  kettleGlow:SetAlpha(0)
  kettleGlow:Hide()

  local flameA = signWrap:CreateTexture(nil, "OVERLAY", nil, 3)
  flameA:SetSize(64, 42)
  flameA:SetPoint("BOTTOM", signWrap, "CENTER", -7, FLAME_BASE_Y)
  flameA:SetTexture(COOK.FLAME_TEX)
  try(flameA.SetBlendMode, flameA, "ADD")
  try(flameA.SetVertexColor, flameA, 1.00, 0.88, 0.62, 1)
  flameA:SetAlpha(0)
  flameA:Hide()

  local flameB = signWrap:CreateTexture(nil, "OVERLAY", nil, 4)
  flameB:SetSize(58, 38)
  flameB:SetPoint("BOTTOM", signWrap, "CENTER", 8, FLAME_BASE_Y + 1)
  flameB:SetTexture(COOK.FLAME_TEX)
  try(flameB.SetTexCoord, flameB, 1, 0, 0, 1)
  try(flameB.SetBlendMode, flameB, "ADD")
  try(flameB.SetVertexColor, flameB, 1.00, 0.72, 0.34, 1)
  flameB:SetAlpha(0)
  flameB:Hide()

  -- 88x88 Right-hanging Dangle cleanly off top-right corner (100% clear of X, Blizzard UI, and side tabs)
  local dangleWrap = x.newFrame("Frame", nil, f)
  dangleWrap:SetSize(88, 88)
  dangleWrap:SetPoint("TOP", f, "TOPRIGHT", DANGLE_BASE_X, DANGLE_BASE_Y)
  try(dangleWrap.SetFrameLevel, dangleWrap, safeNum(try(f.GetFrameLevel, f), 26) + 7)
  dangleWrap:EnableMouse(false)
  local dangleTex = dangleWrap:CreateTexture(nil, "OVERLAY")
  dangleTex:SetAllPoints(dangleWrap)
  dangleTex:SetTexture(COOK.DANGLE_TEX)
  if BS and BS.applyDecoValue then BS.applyDecoValue(nil, crestTex, signTex, spoonTex, dangleTex) end

  -- Warm golden chime glint anchored directly over the antique brass bell on CookDangle
  local bellGlow = dangleWrap:CreateTexture(nil, "OVERLAY", nil, 3)
  bellGlow:SetSize(42, 42)
  bellGlow:SetPoint("CENTER", dangleWrap, "CENTER", 14, -11)
  bellGlow:SetTexture(COOK.GLOW_TEX)
  try(bellGlow.SetBlendMode, bellGlow, "ADD")
  try(bellGlow.SetVertexColor, bellGlow, 1.00, 0.84, 0.34, 1)
  bellGlow:SetAlpha(0)
  bellGlow:Hide()

  local bellTwinkle = dangleWrap:CreateTexture(nil, "OVERLAY", nil, 4)
  bellTwinkle:SetSize(22, 22)
  bellTwinkle:SetPoint("CENTER", dangleWrap, "CENTER", 14, -11)
  bellTwinkle:SetTexture(COOK.TWINKLE_TEX)
  try(bellTwinkle.SetBlendMode, bellTwinkle, "ADD")
  try(bellTwinkle.SetVertexColor, bellTwinkle, 1.00, 0.96, 0.68, 1)
  bellTwinkle:SetAlpha(0)
  bellTwinkle:Hide()

  local titleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  titleText:SetPoint("TOPLEFT", f, "TOPLEFT", 52, -13)
  titleText:SetWidth(192)
  titleText:SetJustifyH("LEFT")
  try(titleText.SetWordWrap, titleText, false)
  if BS and BS.styleText then BS.styleText(titleText, "title", { size = 16, color = STYLE.goldTitle }) end
  titleText:SetText("Hearth & Kettle")
  titleText:SetTextColor(STYLE.goldTitle[1], STYLE.goldTitle[2], STYLE.goldTitle[3])

  local subtitleText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  subtitleText:SetPoint("TOPLEFT", f, "TOPLEFT", 52, -35)
  subtitleText:SetWidth(192)
  subtitleText:SetJustifyH("LEFT")
  try(subtitleText.SetWordWrap, subtitleText, false)
  if BS and BS.styleText then BS.styleText(subtitleText, "body", { size = 11, color = STYLE.softSilver }) end
  subtitleText:SetText("Feasts, Campfires & Provisions")
  subtitleText:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])

  -- Close X button & 1-click Blizzard UI fallback button
  local closeBtn = makeCloseBtn(f, 24, function() COOK.closeSession() end, "Close Hearth & Kettle and Cooking.")
  if closeBtn then closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -18, -24) end

  local blizzardBtn
  if BS and BS.makeBlizzardIconBtn then
    blizzardBtn = BS.makeBlizzardIconBtn(f, {
      anchorTo = closeBtn,
      gap = -8,
      slate = true,
      style = STYLE.chipIdle,
      onClick = function() COOK.showBlizzardUI() end,
      tipTitle = "Blizzard UI",
      tipText = "Switch back to Blizzard's default Cooking window for this session.",
    })
  else
    blizzardBtn = makeCraftBtn(f, 22, 22, "B", STYLE.btnBronze, function()
      COOK.showBlizzardUI()
    end, "Blizzard UI", "Switch back to Blizzard's default Cooking window for this session.")
    if blizzardBtn then blizzardBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0) end
  end

  local baseLvl = safeNum(try(f.GetFrameLevel, f), 26)

  -- Director Note 1 (MANDATORY): Textured Skill Bar centered horizontally directly under the top sign art
  local skillBar, skillFill, skillText, skillTrackW = BS.makeSkillCartouche(f, {
    key = "cooking",
    spell = "Cooking",
    initialText = "0 / 300",
    centerUnderTop = true,
    centerY = -36,
    w = 340,
    h = 30,
    slate = true,
    baseLvl = baseLvl,
    glowTex = COOK.GLOW_TEX,
    glowColor = { 1.00, 0.64, 0.22 },
    fillColor = STYLE.skillBar,
    edgeColor = { COOK_ACCENT[1], COOK_ACCENT[2], COOK_ACCENT[3], 0.85 },
    troughColor = STYLE.troughFill,
    sparkColor = { 1.00, 0.88, 0.44, 1 },
  })

  -- Right side of Unified #11141a Utility Strip: 1-Click Campfire button (h = 26) + 3 Hearth Supply chips
  local campBtn = x.newFrame("Button", nil, f)
  if campBtn then
    campBtn:SetSize(168, 26)
    campBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 424, -69)

    campBtn.campfireGlow = campBtn:CreateTexture(nil, "OVERLAY")
    campBtn.campfireGlow:SetSize(190, 42)
    campBtn.campfireGlow:SetPoint("CENTER", campBtn, "CENTER", 0, 0)
    campBtn.campfireGlow:SetTexture(COOK.GLOW_TEX)
    try(campBtn.campfireGlow.SetBlendMode, campBtn.campfireGlow, "ADD")
    try(campBtn.campfireGlow.SetVertexColor, campBtn.campfireGlow, 1.00, 0.54, 0.12, 1)
    campBtn.campfireGlow:SetAlpha(0)
    campBtn.campfireGlow:Hide()

    local iconF = makeBorderedIcon(campBtn, 16)
    iconF:SetPoint("LEFT", campBtn, "LEFT", 6, 0)
    iconF.tex:SetTexture(COOK.CAMPFIRE_ICON)
    campBtn.iconTex = iconF.tex

    local cntFs = campBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cntFs:SetPoint("RIGHT", campBtn, "RIGHT", -6, 0)
    cntFs:SetJustifyH("RIGHT")
    try(cntFs.SetWordWrap, cntFs, false)
    campBtn.countText = cntFs

    local nmFs = campBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    nmFs:SetPoint("LEFT", iconF, "RIGHT", 5, 0)
    nmFs:SetPoint("RIGHT", cntFs, "LEFT", -4, 0)
    nmFs:SetJustifyH("LEFT")
    nmFs:SetTextColor(1.00, 0.92, 0.56)
    try(nmFs.SetWordWrap, nmFs, false)
    campBtn.nameText = nmFs

    campBtn:SetScript("OnEnter", function(self)
      local tt = GameTooltip
      if not tt then return end
      local best = COOK.bestCampfire()
      try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
      try(tt.SetText, tt, "Light a Cooking Fire", 1.00, 0.90, 0.46)
      try(tt.AddLine, tt, "Click to drop a fire for recipes that require a Cooking Fire.", 0.92, 0.87, 0.78, true)
      if best.kind == "kit" then
        try(tt.AddLine, tt, "Active: " .. tostring(best.name) .. " (x" .. tostring(best.count or 0) .. ")", 0.42, 0.96, 0.56, true)
      end
      local wc = best.woodCount or 0
      local fc = best.flintCount or 0
      if wc >= 1 then
        try(tt.AddLine, tt, "Simple Wood: " .. tostring(wc) .. " / 1", 0.42, 0.96, 0.56, false)
      else
        try(tt.AddLine, tt, "Simple Wood: 0 / 1", 1.00, 0.50, 0.44, false)
      end
      if fc >= 1 then
        try(tt.AddLine, tt, "Flint and Tinder: " .. tostring(fc) .. " / 1", 0.42, 0.96, 0.56, false)
      else
        try(tt.AddLine, tt, "Flint and Tinder: 0 / 1", 1.00, 0.50, 0.44, false)
      end
      try(tt.AddLine, tt, "Buy Simple Wood & Flint and Tinder from any Trade/General Goods vendor, or carry a Campfire Kit.", 0.84, 0.78, 0.68, true)
      try(tt.Show, tt)
    end)
    campBtn:SetScript("OnLeave", function() x.hideTooltip() end)
    if BS then
      BS.skinButton(campBtn, {
        kind = "button",
        slate = true,
        fill = { 0.24, 0.13, 0.08, 0.98 },
        edge = { COOK_ACCENT[1], COOK_ACCENT[2], COOK_ACCENT[3], 0.92 },
        labels = { nmFs, cntFs },
      })
      if BS.attachSecureOverlay then
        BS.attachSecureOverlay(f, campBtn, "FantasyForceCookCampfireBtn", {
          clicks = "AnyUp",
          shouldShow = function()
            return not (BS and BS.isPlayerDead and BS.isPlayerDead())
          end,
          postClick = function() COOK.playCampfireAnim() end,
          onCombatClick = function()
            if inCombat() then
              if ns.print then ns.print("Can't light a Cooking Fire during combat.") end
            elseif BS and BS.isPlayerDead and BS.isPlayerDead() then
              if ns.print then ns.print("Resurrect before lighting a Cooking Fire.") end
            end
          end,
          dragHandles = { drag, signWrap },
        })
      end
    else
      campBtn.bg, campBtn.edges = paintBox(campBtn, { 0.24, 0.13, 0.08, 0.98 }, { COOK_ACCENT[1], COOK_ACCENT[2], COOK_ACCENT[3], 0.92 })
    end
  end

  -- 3 compact flat slate Hearth Supply chips flush-right on Utility Strip (x = 598..826, variable widths)
  local hearthChips = {}
  local hearthWidths = { 70, 68, 84 }
  local chipX = 598
  for idx, spec in ipairs(COOK.HEARTH_SUPPLIES) do
    local cw = hearthWidths[idx] or 74
    local chip = x.newFrame("Button", nil, f)
    if chip then
      chip:SetSize(cw, 24)
      chip:SetPoint("TOPLEFT", f, "TOPLEFT", chipX, -70)
      try(chip.SetFrameLevel, chip, baseLvl + 4)
      chip.itemId = spec.id
      chip.spec = spec
      chip.count = 0
      chip.icon = makeBorderedIcon(chip, 14)
      chip.icon:SetPoint("LEFT", chip, "LEFT", 4, 0)
      chip.icon.tex:SetTexture(spec.icon)
      local cntFs = chip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      cntFs:SetPoint("RIGHT", chip, "RIGHT", -4, 0)
      cntFs:SetJustifyH("RIGHT")
      try(cntFs.SetWordWrap, cntFs, false)
      cntFs:SetText("x0")
      if BS and BS.styleText then BS.styleText(cntFs, "chip", { size = 10 }) end
      chip.countText = cntFs
      local nmFs = chip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      nmFs:SetPoint("LEFT", chip.icon, "RIGHT", 3, 0)
      nmFs:SetPoint("RIGHT", cntFs, "LEFT", -2, 0)
      nmFs:SetJustifyH("LEFT")
      try(nmFs.SetWordWrap, nmFs, false)
      nmFs:SetText(spec.short)
      if BS and BS.styleText then BS.styleText(nmFs, "chip", { size = 10 }) end
      chip.nameText = nmFs
      if BS and BS.skinButton then
        BS.skinButton(chip, {
          kind = "chip",
          slate = true,
          fill = STYLE.supplyEmpty.fill,
          edge = STYLE.supplyEmpty.edge,
          labels = { nmFs, cntFs },
        })
      else
        paintBox(chip, STYLE.supplyEmpty.fill, STYLE.supplyEmpty.edge)
      end
      chip:SetScript("OnEnter", function(self)
        local tt = GameTooltip
        if not tt then return end
        try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
        if self.itemId and tt.SetItemByID then
          try(tt.SetItemByID, tt, self.itemId)
        else
          try(tt.SetText, tt, spec.name, 1.00, 0.90, 0.46)
        end
        try(tt.AddLine, tt, "In bags: " .. tostring(self.count or 0), 0.92, 0.87, 0.78, false)
        try(tt.Show, tt)
      end)
      chip:SetScript("OnLeave", function() x.hideTooltip() end)
      hearthChips[#hearthChips + 1] = chip
    end
    chipX = chipX + cw + 3
  end

  local w = {
    frame = f,
    bgTex = bgTex,
    headerGlow = headerGlow,
    crestWrap = crestWrap,
    crestInner = crestInner,
    crestGlow = crestGlow,
    crestTex = crestTex,
    signWrap = signWrap,
    signTex = signTex,
    spoonTex = spoonTex,
    kettleGlow = kettleGlow,
    flameA = flameA,
    flameB = flameB,
    dangleWrap = dangleWrap,
    dangleTex = dangleTex,
    bellGlow = bellGlow,
    bellTwinkle = bellTwinkle,
    titleText = titleText,
    subtitleText = subtitleText,
    closeBtn = closeBtn,
    blizzardBtn = blizzardBtn,
    campfireBtn = campBtn,
    campfireIcon = campBtn and campBtn.iconTex or nil,
    campfireName = campBtn and campBtn.nameText or nil,
    campfireCount = campBtn and campBtn.countText or nil,
    campfireGlow = campBtn and campBtn.campfireGlow or nil,
    hearthChips = hearthChips,
    skillBar = skillBar,
    skillFill = skillFill,
    skillText = skillText,
    skillTrackW = skillTrackW,
    leftW = 344,
    rightW = 456,
    bodyH = 470,
    filter = "ready",
    filterPickedByUser = false,
    listOffset = 0,
    reagentScroll = 0,
    _lastReagentRecipeKey = nil,
    pickKey = nil,
    qty = 1,
    allRecipes = {},
    visibleRecipes = {},
    selected = nil,
    recipeRows = {},
    reagentRows = {},
    pills = {},
    steamWisps = {},
  }

  -- Left side of Unified #11141a Utility Strip: Search + Filter Pills (Ready, Skill-Up, Buffs, Favs, [Ad], All)
  local sb = x.newFrame("EditBox", "FantasyForceCookingSearch", f, "SearchBoxTemplate")
    or x.newFrame("EditBox", "FantasyForceCookingSearchInput", f, "InputBoxTemplate")
  if sb then
    sb:SetSize(96, 22)
    sb:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -71)
    sb:SetAutoFocus(false)
    local function changed()
      if not BS.searchTyped(w) then return end
      w.listOffset = 0
      pcall(COOK.drawWindow, { noRescan = true })
    end
    if sb.HookScript then sb:HookScript("OnTextChanged", changed) else sb:SetScript("OnTextChanged", changed) end
    if sb.HookScript then
      sb:HookScript("OnEscapePressed", function(self) self:ClearFocus() end)
      sb:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)
    end
    w.search = sb
  end

  local hasAd = supportsTradeAd()
  local pillSpecs, pillGap
  if hasAd then
    pillGap = 2
    pillSpecs = {
      { key = "ready",    w = 68, label = "Ready (0)", tip = "Craftable recipes you have all ingredients for right now." },
      { key = "skillups", w = 50, label = "Skill-Up",  tip = "Recipes that can still grant Cooking skill-ups (orange, yellow, green)." },
      { key = "buffs",    w = 40, label = "Buffs",     tip = "Stat-boosting raid and dungeon buff foods." },
      { key = "fav",      w = 64, label = "Favs",      tip = "Show only your starred favorite recipes for this character." },
      { key = "tradead",  w = 46, label = "Ad",        tip = "Recipes featured in your Trade Ad (/rp ad), even if missing ingredients." },
      { key = "all",      w = 28, label = "All",       tip = "Every learned Cooking recipe." },
    }
  else
    pillGap = 3
    pillSpecs = {
      { key = "ready",    w = 76, label = "Ready (0)", tip = "Craftable recipes you have all ingredients for right now." },
      { key = "skillups", w = 58, label = "Skill-Up",  tip = "Recipes that can still grant Cooking skill-ups (orange, yellow, green)." },
      { key = "buffs",    w = 48, label = "Buffs",     tip = "Stat-boosting raid and dungeon buff foods." },
      { key = "fav",      w = 68, label = "Favs",      tip = "Show only your starred favorite recipes for this character." },
      { key = "all",      w = 36, label = "All",       tip = "Every learned Cooking recipe." },
    }
  end
  local function onFavClick()
    clickSound()
    local curEff = BS.effectiveSearchFilters(w)
    w.filter = (curEff == "fav") and "all" or "fav"
    w.filterPickedByUser = true
    BS.noteFilterPick(w)
    w.listOffset = 0
    COOK.drawWindow({ noRescan = true })
  end
  local px = 114
  for _, ps in ipairs(pillSpecs) do
    local p
    if ps.key == "fav" and BS and BS.makeFavFilterBtn then
      p = BS.makeFavFilterBtn(f, ps.w, 24, STYLE.chipIdle, STYLE.chipActive, onFavClick, { slate = true })
      w.favToggleBtn = p
    else
      p = makePill(f, ps.w, 24, ps.label, function()
        if ps.key == "fav" then onFavClick(); return end
        clickSound()
        w.filter = ps.key
        w.filterPickedByUser = true
        BS.noteFilterPick(w)
        w.listOffset = 0
        COOK.drawWindow({ noRescan = true })
      end, ps.key == "tradead" and "Trade Ad" or ps.label, ps.tip)
    end
    if p then
      p:SetPoint("TOPLEFT", f, "TOPLEFT", px, -70)
      w.pills[ps.key] = p
      px = px + ps.w + pillGap
    end
  end

  -- Left Recipe Pane (x = 14, y = -108, w = 344, h = 470)
  local leftList = x.newFrame("Frame", nil, f)
  leftList:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -108)
  leftList:SetSize(w.leftW, w.bodyH)
  try(leftList.SetFrameLevel, leftList, baseLvl + 4)
  paintTray(leftList, S.leftBg or STYLE.trayFill, S.leftEdge or STYLE.trayEdge)
  try(leftList.EnableMouseWheel, leftList, true)
  leftList:SetScript("OnMouseWheel", function(_, delta) w.catList:Scroll(delta) end)
  w.leftList = leftList

  local function onCookScroll(o)
    if o ~= w.listOffset then
      w.listOffset = o
      COOK.drawWindow({ noRescan = true, scrollOnly = true })
    end
  end
  w.leftScroll = (BS and BS.makeScrollBar)
    and BS.makeScrollBar(leftList, { width = 8, slate = true, edge = S.leftEdge or STYLE.trayEdge, thumb = STYLE.goldBar, onScroll = onCookScroll })
    or ui.scrollBar(leftList, onCookScroll)
  if w.leftScroll then
    w.leftScroll:SetPoint("TOPRIGHT", leftList, "TOPRIGHT", -4, -8)
    w.leftScroll:SetPoint("BOTTOMRIGHT", leftList, "BOTTOMRIGHT", -4, 8)
    w.leftScroll:Hide()
  end

  w.leftEmpty = leftList:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.leftEmpty:SetPoint("TOPLEFT", leftList, "TOPLEFT", 14, -22)
  w.leftEmpty:SetWidth(w.leftW - 28)
  w.leftEmpty:SetJustifyH("LEFT")
  w.leftEmpty:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  w.leftEmpty:Hide()

  for i = 1, COOK.LIST_ROWS do
    w.recipeRows[i] = makeRecipeRow(w, i)
  end
  BS.makeCatList(w, { parent = leftList, x = 6, y = -8, count = COOK.LIST_ROWS, rowH = COOK.LIST_ROW_H, gap = COOK.LIST_ROW_GAP,
    style = STYLE, sound = clickSound, draw = function(scrollOnly) COOK.drawWindow({ noRescan = true, scrollOnly = scrollOnly and true or false }) end })

  -- Right Active Recipe & Hearth Detail Pane (x = 370, y = -108, w = 456, h = 470)
  local detail = x.newFrame("Frame", nil, f)
  detail:SetPoint("TOPLEFT", f, "TOPLEFT", 370, -108)
  detail:SetSize(w.rightW, w.bodyH)
  try(detail.SetFrameLevel, detail, baseLvl + 4)
  paintTray(detail, S.rightBg, S.rightEdge, { glowRgb = COOK_ACCENT, glowAlpha = 0.08 })
  w.detail = detail
  local innerW = w.rightW - 32

  -- 46x46 framed active recipe icon with spring-pop wrapper, sizzle burst, and 4 rising steam wisps
  local iconFrame = x.newFrame("Button", nil, detail)
  iconFrame:SetSize(46, 46)
  iconFrame:SetPoint("TOPLEFT", detail, "TOPLEFT", 16, -16)
  w.iconFrame = iconFrame
  iconFrame:SetScript("OnEnter", function(self)
    if w.selected and BS and BS.showRecipeTooltip then
      BS.showRecipeTooltip(self, w.selected)
    end
  end)
  iconFrame:SetScript("OnLeave", function() x.hideTooltip() end)
  iconFrame:SetScript("OnClick", function()
    if w.selected and BS and BS.handleItemClick then
      BS.handleItemClick(w.selected.itemLink, w.selected.name, w.selected.itemID)
    end
  end)

  local burstGlow = iconFrame:CreateTexture(nil, "OVERLAY")
  burstGlow:SetSize(56, 56)
  burstGlow:SetPoint("CENTER", iconFrame, "CENTER", 0, 0)
  burstGlow:SetTexture(COOK.GLOW_TEX)
  try(burstGlow.SetBlendMode, burstGlow, "ADD")
  try(burstGlow.SetVertexColor, burstGlow, 1.00, 0.70, 0.20, 1)
  burstGlow:SetAlpha(0)
  burstGlow:Hide()
  w.burstGlow = burstGlow

  local burstRing = iconFrame:CreateTexture(nil, "OVERLAY")
  burstRing:SetSize(46, 46)
  burstRing:SetPoint("CENTER", iconFrame, "CENTER", 0, 0)
  burstRing:SetTexture(COOK.RING_TEX)
  try(burstRing.SetBlendMode, burstRing, "ADD")
  try(burstRing.SetVertexColor, burstRing, 1.00, 0.84, 0.34, 1)
  burstRing:SetAlpha(0)
  burstRing:Hide()
  w.burstRing = burstRing

  local burstTwinkle = iconFrame:CreateTexture(nil, "OVERLAY")
  burstTwinkle:SetSize(24, 24)
  burstTwinkle:SetPoint("CENTER", iconFrame, "TOPRIGHT", -4, -4)
  burstTwinkle:SetTexture(COOK.TWINKLE_TEX)
  try(burstTwinkle.SetBlendMode, burstTwinkle, "ADD")
  try(burstTwinkle.SetVertexColor, burstTwinkle, 1.00, 0.94, 0.62, 1)
  burstTwinkle:SetAlpha(0)
  burstTwinkle:Hide()
  w.burstTwinkle = burstTwinkle

  local iconWrap = x.newFrame("Frame", nil, iconFrame)
  iconWrap:SetSize(46, 46)
  iconWrap:SetPoint("CENTER", iconFrame, "CENTER", 0, 0)
  local activeIcon = makeBorderedIcon(iconWrap, 46)
  activeIcon:SetAllPoints(iconWrap)
  w.iconWrap = iconWrap
  w.activeIcon = activeIcon

  -- 4 rising translucent steam wisps above the recipe icon + 2 rising from the simmering stewpot topper
  for i = 1, 6 do
    local sp = (i <= 4 and detail or f):CreateTexture(nil, "OVERLAY")
    sp:SetSize(20, 20)
    sp:SetTexture(i % 2 == 1 and COOK.WISP_TEX or COOK.GLOW_TEX)
    try(sp.SetBlendMode, sp, "ADD")
    try(sp.SetVertexColor, sp, 1.00, 0.94, 0.80, 1)
    sp:SetAlpha(0)
    sp:Hide()
    w.steamWisps[i] = sp
  end

  -- Rising quality-tinted "+1 <Dish Name>" floating toast
  local toastWrap = x.newFrame("Frame", nil, f)
  toastWrap:SetSize(188, 24)
  toastWrap:SetPoint("BOTTOM", iconFrame, "TOP", 72, 6)
  try(toastWrap.SetFrameLevel, toastWrap, baseLvl + 12)
  toastWrap:EnableMouse(false)
  local toastText = toastWrap:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  toastText:SetPoint("CENTER", toastWrap, "CENTER", 0, 0)
  try(toastText.SetWordWrap, toastText, false)
  local tEdges
  if BS and BS.skinPlaque then
    BS.skinPlaque(toastWrap, {
      fill = STYLE.trayFill,
      edge = { COOK_ACCENT[1], COOK_ACCENT[2], COOK_ACCENT[3], 0.96 },
      text = STYLE.goldTitle,
      label = toastText,
      padX = 28,
      minW = 148,
      maxW = 290,
    })
  else
    local _, te = paintBox(toastWrap, { 0.059, 0.071, 0.094, 0.96 }, { COOK_ACCENT[1], COOK_ACCENT[2], COOK_ACCENT[3], 0.95 })
    tEdges = te
  end
  toastWrap:SetAlpha(0)
  toastWrap:Hide()
  w.toastWrap, w.toastText, w.toastEdges = toastWrap, toastText, tEdges

  local adBtn = makePill(detail, 78, 22, "+ Trade Ad", function()
    if w.selected and ns.rpTradeAd and type(ns.rpTradeAd.toggleRecipe) == "function" then
      clickSound()
      if type(ns.rpTradeAd.isRecipeBoP) == "function" and ns.rpTradeAd.isRecipeBoP(w.selected) == true then return end
      ns.rpTradeAd.toggleRecipe("Cooking", w.selected.name, w.selected.isTradeAd == true)
    end
  end)
  if adBtn then
    adBtn:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -16, -12)
    local adHook = adBtn.HookScript or adBtn.SetScript
    adHook(adBtn, "OnEnter", function(self)
      if ns.rpTradeAd and type(ns.rpTradeAd.showToggleTip) == "function" then
        ns.rpTradeAd.showToggleTip(self, self._isTradeAd)
      end
    end)
    adHook(adBtn, "OnLeave", x.hideTooltip)
    adBtn:Hide()
  end
  w.tradeAdBtn = adBtn

  if BS and BS.makeFavStar then
    w.heroFavBtn = BS.makeFavStar(detail, 20, function()
      if not w.selected then return end
      clickSound()
      BS.toggleRecipeFavorite("cooking", w.selected)
      w._sortDirty = true
      COOK.drawWindow({ noRescan = true })
    end)
    if w.heroFavBtn then
      w.heroFavBtn:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -16, -13)
    end
  end

  w.activeName = detail:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  w.activeName:SetPoint("TOPLEFT", detail, "TOPLEFT", 74, -11)
  if BS and BS.styleText then BS.styleText(w.activeName, "heroName", { size = 18, color = STYLE.goldTitle }) end
  w.activeName:SetWidth(innerW - 166)
  w.activeName:SetJustifyH("LEFT")
  w.activeName:SetTextColor(STYLE.goldTitle[1], STYLE.goldTitle[2], STYLE.goldTitle[3])
  try(w.activeName.SetWordWrap, w.activeName, false)

  w.activeNote = detail:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.activeNote:SetPoint("TOPLEFT", detail, "TOPLEFT", 74, -34)
  if BS and BS.styleText then BS.styleText(w.activeNote, "body", { size = 12, color = STYLE.softSilver }) end
  w.activeNote:SetWidth(innerW - 60)
  w.activeNote:SetJustifyH("LEFT")
  w.activeNote:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  try(w.activeNote.SetWordWrap, w.activeNote, false)

  w.diffBadge = makeBadge(detail, 54, 16)
  w.diffBadge:SetPoint("TOPLEFT", detail, "TOPLEFT", 74, -53)

  w.buffBadge = makeBadge(detail, 64, 16)
  w.buffBadge:SetPoint("LEFT", w.diffBadge, "RIGHT", 6, 0)
  setBadge(w.buffBadge, "Buff Food", STYLE.pillBuff, 60)
  w.buffBadge:Hide()

  -- Little Flourish Divider between recipe header and Ingredients
  if BS and BS.makeFlourishDivider then
    w.flourishDiv = BS.makeFlourishDivider(detail, COOK_ACCENT)
    w.flourishDiv:SetPoint("TOPLEFT", detail, "TOPLEFT", 16, -74)
    w.flourishDiv:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -16, -74)
  end

  if BS and BS.makeReqStrip then
    local reqStrip, reqText = BS.makeReqStrip(detail, innerW, 22)
    if reqStrip then
      reqStrip:SetPoint("TOPLEFT", detail, "TOPLEFT", 16, -88)
      w.reqStrip, w.reqText = reqStrip, reqText
    end
  end

  -- Borderless Spacious Ingredients Section (up to 6x 34px rows)
  local reagentBox = x.newFrame("Frame", nil, detail)
  reagentBox:SetPoint("TOPLEFT", detail, "TOPLEFT", 16, COOK.REAGENT_BOX_Y)
  reagentBox:SetSize(innerW, COOK.REAGENT_BOX_H)
  try(reagentBox.EnableMouse, reagentBox, true)
  try(reagentBox.EnableMouseWheel, reagentBox, true)
  reagentBox:SetScript("OnMouseWheel", function(_, delta) scrollReagents(w, delta) end)
  w.reagentBox = reagentBox

  local ingTitle = reagentBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  ingTitle:SetPoint("TOPLEFT", reagentBox, "TOPLEFT", 0, -2)
  ingTitle:SetText("Ingredients")
  ingTitle:SetTextColor(0.576, 0.627, 0.722)
  if BS and BS.styleText then BS.styleText(ingTitle, "section", { size = 12, color = { 0.576, 0.627, 0.722 } }) end
  w.reagentTitle = ingTitle

  w.canCookText = reagentBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.canCookText:SetPoint("TOPRIGHT", reagentBox, "TOPRIGHT", 0, -2)
  w.canCookText:SetJustifyH("RIGHT")
  w.canCookText:SetTextColor(STYLE.ivory[1], STYLE.ivory[2], STYLE.ivory[3])
  if BS and BS.styleText then BS.styleText(w.canCookText, "chip") end

  local regScroll = (BS and BS.makeScrollBar) and BS.makeScrollBar(reagentBox, {
    width = 8,
    slate = true,
    edge = S.rightEdge or STYLE.trayEdge,
    thumb = STYLE.goldBar,
    onScroll = function(o)
      if o ~= w.reagentScroll then
        w.reagentScroll = o
        COOK.drawWindow({ noRescan = true })
      end
    end,
  }) or nil
  if regScroll then
    regScroll:SetPoint("TOPRIGHT", reagentBox, "TOPRIGHT", 0, -COOK.REAGENT_TOP)
    regScroll:SetPoint("BOTTOMRIGHT", reagentBox, "BOTTOMRIGHT", 0, 2)
    regScroll:Hide()
    w.reagentScrollTrack = regScroll
    w.reagentScrollThumb = regScroll._ffScrollSkin and regScroll._ffScrollSkin.thumb or nil
  else
    local regTrack = x.newFrame("Frame", nil, reagentBox)
    regTrack:SetSize(8, COOK.REAGENT_BOX_H - COOK.REAGENT_TOP - 4)
    regTrack:SetPoint("TOPRIGHT", reagentBox, "TOPRIGHT", 0, -COOK.REAGENT_TOP)
    paintBox(regTrack, { 0.047, 0.059, 0.078, 0.94 }, { 0.157, 0.184, 0.243, 0.88 })
    try(regTrack.EnableMouse, regTrack, true)
    try(regTrack.EnableMouseWheel, regTrack, true)
    regTrack:SetScript("OnMouseWheel", function(_, delta) scrollReagents(w, delta) end)
    local regThumb = regTrack:CreateTexture(nil, "ARTWORK")
    regThumb:SetSize(6, 36)
    regThumb:SetPoint("TOP", regTrack, "TOP", 0, -1)
    ui.paint(regThumb, STYLE.goldBar)
    regTrack:Hide()
    w.reagentScrollTrack, w.reagentScrollThumb = regTrack, regThumb
  end

  for i = 1, COOK.MAX_REAGENTS do
    w.reagentRows[i] = makeReagentRow(w, i)
  end

  -- Textured Craft Progress Bar (Director Note 1: BarFill.tga textured fill via BS.skinBar!)
  local castBar = x.newFrame("Frame", nil, detail)
  castBar:SetSize(innerW, 24)
  castBar:SetPoint("TOPLEFT", detail, "TOPLEFT", 16, COOK.CAST_Y)
  local castFill = castBar:CreateTexture(nil, "BACKGROUND", nil, -3)
  local castHi
  local castTrackW = innerW - 2
  local castGlow = castBar:CreateTexture(nil, "OVERLAY", nil, 2)
  castGlow:SetSize(38, 32)
  castGlow:SetPoint("CENTER", castBar, "LEFT", 10, 0)
  castGlow:SetTexture(COOK.GLOW_TEX)
  try(castGlow.SetBlendMode, castGlow, "ADD")
  try(castGlow.SetVertexColor, castGlow, 1.00, 0.58, 0.14, 1)
  castGlow:SetAlpha(0)
  castGlow:Hide()
  local castText = castBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  castText:SetPoint("CENTER", castBar, "CENTER", 0, 0)
  castText:SetTextColor(STYLE.emeraldText[1], STYLE.emeraldText[2], STYLE.emeraldText[3])
  castText:SetText("Ready")
  if BS and BS.styleText then BS.styleText(castText, "chip") end
  if BS and BS.skinBar then
    local ck = BS.skinBar(castBar, castFill, {
      slate = true,
      fillColor = STYLE.emberBar,
      edgeColor = S.rightEdge or STYLE.trayEdge,
      troughColor = STYLE.troughFill,
      sparkColor = { 1.00, 0.86, 0.38, 1 },
      label = castText,
    })
    castTrackW = ck and ck:GetTrackWidth() or (innerW - 2)
    BS.setBarProgress(castBar, 0, { hide = true })
  else
    paintBox(castBar, STYLE.troughFill, STYLE.troughEdge)
    castFill:SetPoint("TOPLEFT", castBar, "TOPLEFT", 1, -1)
    castFill:SetPoint("BOTTOMLEFT", castBar, "BOTTOMLEFT", 1, 1)
    castFill:SetWidth(0)
    ui.paint(castFill, STYLE.emberBar)
    castFill:Hide()
  end
  w.castHi = castHi
  w.castBar, w.castFill, w.castGlow, w.castText = castBar, castFill, castGlow, castText
  w.castTrackW = castTrackW

  -- 1px #283040 hairline above Docked Bottom Craft Bar
  local craftDiv = detail:CreateTexture(nil, "BORDER")
  craftDiv:SetPoint("TOPLEFT", detail, "TOPLEFT", 16, -374)
  craftDiv:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -16, -374)
  craftDiv:SetHeight(1)
  ui.paint(craftDiv, S.craftRule or STYLE.bannerRule)
  w.craftDivider = craftDiv

  -- Docked Bottom Craft Bar: flat [-] [1] [+] [Max] stepper left + Cook 1 & Cook All hero buttons right
  local qtyRow = x.newFrame("Frame", nil, detail)
  qtyRow:SetSize(136, 38)
  qtyRow:SetPoint("TOPLEFT", detail, "TOPLEFT", 16, COOK.QTY_Y)
  w.qtyRow = qtyRow

  w.qtyMinusBtn = makeCraftBtn(qtyRow, 26, 34, "-", STYLE.btnBronze, function()
    clickSound()
    setQty(w, (w.qty or 1) - 1)
  end, "Decrease quantity")
  w.qtyMinusBtn:SetPoint("LEFT", qtyRow, "LEFT", 0, 0)

  local qtyBoxWrap = x.newFrame("Frame", nil, qtyRow)
  qtyBoxWrap:SetSize(34, 34)
  qtyBoxWrap:SetPoint("LEFT", w.qtyMinusBtn, "RIGHT", 3, 0)
  if BS and BS.skinSlatePane then
    BS.skinSlatePane(qtyBoxWrap, { fill = S.inputBg, edge = S.inputEdge })
  else
    paintBox(qtyBoxWrap, { 0.055, 0.067, 0.090, 0.98 }, { 0.165, 0.196, 0.259, 1.00 })
  end
  w.qtyBoxWrap = qtyBoxWrap

  local qtyBox = x.newFrame("EditBox", "FantasyForceCookQtyBox", qtyBoxWrap)
  if qtyBox then
    qtyBox:SetAllPoints(qtyBoxWrap)
    qtyBox:SetAutoFocus(false)
    try(qtyBox.SetNumeric, qtyBox, true)
    try(qtyBox.SetMaxLetters, qtyBox, 3)
    try(qtyBox.SetFontObject, qtyBox, GameFontHighlight or "GameFontHighlight")
    try(qtyBox.SetJustifyH, qtyBox, "CENTER")
    try(qtyBox.SetTextColor, qtyBox, 0.949, 0.957, 0.976)
    qtyBox:SetText("1")
    local function onQtyChanged(self)
      if w.qtySuppress then return end
      local v = tonumber(safeStr(try(self.GetText, self)))
      if v and v >= 1 then setQty(w, v) end
    end
    if qtyBox.HookScript then qtyBox:HookScript("OnTextChanged", onQtyChanged) else qtyBox:SetScript("OnTextChanged", onQtyChanged) end
    try(qtyBox.EnableMouseWheel, qtyBox, true)
    qtyBox:SetScript("OnMouseWheel", function(_, delta)
      setQty(w, (w.qty or 1) + (delta > 0 and 1 or -1))
    end)
    if qtyBox.HookScript then
      qtyBox:HookScript("OnEscapePressed", function(self) self:ClearFocus() end)
      qtyBox:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)
    end
    w.qtyBox = qtyBox
  end

  w.qtyPlusBtn = makeCraftBtn(qtyRow, 26, 34, "+", STYLE.btnBronze, function()
    clickSound()
    setQty(w, (w.qty or 1) + 1)
  end, "Increase quantity")
  w.qtyPlusBtn:SetPoint("LEFT", qtyBoxWrap or w.qtyMinusBtn, "RIGHT", 3, 0)

  w.qtyMaxBtn = makeCraftBtn(qtyRow, 40, 34, "Max", STYLE.btnBronze, function()
    clickSound()
    local av = w.selected and w.selected.numAvailable or 1
    setQty(w, max(1, av))
  end, "Set quantity to maximum craftable")
  w.qtyMaxBtn:SetPoint("LEFT", w.qtyPlusBtn, "RIGHT", 4, 0)

  w.maxQtyText = qtyRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.maxQtyText:SetPoint("LEFT", w.qtyMaxBtn, "RIGHT", 4, 0)
  w.maxQtyText:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  w.maxQtyText:SetText("Max: 0")
  w.maxQtyText:Hide()

  local ctaW = 136
  w.cookOneBtn = makeCraftBtn(detail, ctaW, 38, "Cook 1", STYLE.btnPrimary, function()
    if w.selected and (w.selected.numAvailable or 0) > 0 then
      clickSound()
      craftRecipe(w.selected, w.qty or 1)
    end
  end, function()
    if isCampfireKit(w.selected) then return "Make selected quantity" end
    if isCampfireRecipe(w.selected) then return "Light campfire" end
    return "Cook selected quantity"
  end, function()
    if isCampfireKit(w.selected) then return "Crafts the chosen number of campfire kits." end
    if isCampfireRecipe(w.selected) then return "Lights a campfire using the selected supplies." end
    return "Crafts the chosen number of this dish."
  end, true)
  w.cookOneBtn:SetPoint("TOPLEFT", detail, "TOPLEFT", 160, COOK.BTN_Y)
  if BS and BS.attachSecureOverlay then
    BS.attachSecureOverlay(f, w.cookOneBtn, "FantasyForceCookOpenOne", {
      clicks = "AnyUp",
      attrs = { type = "macro", macrotext = "/cast Cooking" },
      preClick = function()
        if type(ns.ff) == "table" then ns.ff._inSecureClick = true end
        if BS and BS.releaseProfessions then BS.releaseProfessions() end
        if BS and BS.clearBlizzardWanted then BS.clearBlizzardWanted() end
        COOK.blizzardFallback = false
      end,
      postClick = function() if type(ns.ff) == "table" then ns.ff._inSecureClick = false end end,
      shouldShow = function()
        local isDead = BS and BS.isPlayerDead and BS.isPlayerDead()
        return (not COOK.atCooking) and (not isDead) and (not inCombat()) and w.cookOneBtn:IsShown() and not (w.openPrompt and w.openPrompt:IsShown())
      end,
      onCombatClick = function()
        local isDead = BS and BS.isPlayerDead and BS.isPlayerDead()
        if (not COOK.atCooking) and (not isDead) and inCombat() and ns.print then
          ns.print("Open Cooking waits until combat ends.")
        end
      end,
      dragHandles = { drag, signWrap },
    })
  end

  w.cookAllBtn = makeCraftBtn(detail, ctaW, 38, "Cook All", STYLE.btnEmerald, function()
    if w.selected and (w.selected.numAvailable or 0) > 0 then
      clickSound()
      craftRecipe(w.selected, w.selected.numAvailable)
    end
  end, function()
    if isCampfireKit(w.selected) then return "Make All" end
    if isCampfireRecipe(w.selected) then return "Light All" end
    return "Cook All"
  end, function()
    if isCampfireKit(w.selected) then return "Crafts every campfire kit you have supplies for." end
    if isCampfireRecipe(w.selected) then return "Lights campfires using all available wood and flint." end
    return "Crafts every dish you have ingredients for."
  end, true)
  w.cookAllBtn:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -16, COOK.BTN_Y)

  -- Big Borderless Crackling Hearth Campfire Stage for "Start a Fire"
  local startFireBtn = x.newFrame("Button", nil, detail)
  if startFireBtn then
    startFireBtn:SetSize(innerW, 136)
    startFireBtn:SetPoint("TOPLEFT", detail, "TOPLEFT", 16, -294)
    local sfGlow = startFireBtn:CreateTexture(nil, "BACKGROUND", nil, -6)
    sfGlow:SetSize(276, 164)
    sfGlow:SetPoint("CENTER", startFireBtn, "CENTER", 0, 14)
    sfGlow:SetTexture(COOK.GLOW_TEX)
    try(sfGlow.SetBlendMode, sfGlow, "ADD")
    try(sfGlow.SetVertexColor, sfGlow, 1.00, 0.46, 0.12, 1)
    sfGlow:SetAlpha(0.36)
    local sfCoreGlow = startFireBtn:CreateTexture(nil, "BACKGROUND", nil, -5)
    sfCoreGlow:SetSize(158, 108)
    sfCoreGlow:SetPoint("CENTER", startFireBtn, "CENTER", 0, 12)
    sfCoreGlow:SetTexture(COOK.GLOW_TEX)
    try(sfCoreGlow.SetBlendMode, sfCoreGlow, "ADD")
    try(sfCoreGlow.SetVertexColor, sfCoreGlow, 1.00, 0.72, 0.24, 1)
    sfCoreGlow:SetAlpha(0.24)
    local sfArt = startFireBtn:CreateTexture(nil, "ARTWORK", nil, 3)
    sfArt:SetSize(92, 92)
    sfArt:SetPoint("TOP", startFireBtn, "TOP", 0, -2)
    sfArt:SetTexture(COOK.FIRE_HERO_TEX)
    local sfTitle = startFireBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    sfTitle:SetPoint("BOTTOM", startFireBtn, "BOTTOM", 0, 19)
    sfTitle:SetWidth(innerW)
    sfTitle:SetJustifyH("CENTER")
    sfTitle:SetText("Start a Fire")
    sfTitle:SetTextColor(1.00, 0.93, 0.58)
    try(sfTitle.SetWordWrap, sfTitle, false)
    local sfSub = startFireBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sfSub:SetPoint("BOTTOM", startFireBtn, "BOTTOM", 0, 3)
    sfSub:SetWidth(innerW)
    sfSub:SetJustifyH("CENTER")
    sfSub:SetText("Simple Wood & Flint - Ready")
    sfSub:SetTextColor(0.90, 0.92, 0.96)
    try(sfSub.SetWordWrap, sfSub, false)
    if BS and BS.styleText then
      BS.styleText(sfTitle, "heroBtn", { size = 18 })
      BS.styleText(sfSub, "chip", { size = 12 })
    end
    startFireBtn.labelText = sfTitle
    startFireBtn._baseArtSize = 92
    startFireBtn._artTopY = -2
    startFireBtn._titleBotY = 19
    local function applyFireHover(hovered)
      local base = startFireBtn._baseArtSize or 92
      local sz = hovered and floor(base * 1.05 + 0.5) or base
      local dy = hovered and floor((sz - base) * 0.5) or 0
      sfArt:SetSize(sz, sz)
      sfArt:ClearAllPoints()
      sfArt:SetPoint("TOP", startFireBtn, "TOP", 0, (startFireBtn._artTopY or -2) + dy)
      sfGlow:SetAlpha(hovered and 0.66 or 0.36)
      sfCoreGlow:SetAlpha(hovered and 0.50 or 0.24)
      if hovered then
        sfTitle:SetTextColor(1.00, 0.98, 0.78)
      else
        sfTitle:SetTextColor(1.00, 0.93, 0.58)
      end
    end
    local function applyFirePress(pressed)
      local dy = pressed and -1 or 0
      sfTitle:ClearAllPoints()
      sfTitle:SetPoint("BOTTOM", startFireBtn, "BOTTOM", 0, (startFireBtn._titleBotY or 19) + dy)
    end
    startFireBtn:SetScript("OnEnter", function(self)
      applyFireHover(true)
      local tt = GameTooltip
      if not tt then return end
      local best = COOK.bestCampfire()
      try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
      try(tt.SetText, tt, "Start a Fire", 1.00, 0.90, 0.46)
      try(tt.AddLine, tt, "Click to light a Cooking Fire right here using your best Campfire Kit or Basic Campfire.", 0.94, 0.90, 0.80, true)
      if best and best.kind == "kit" then
        try(tt.AddLine, tt, "Ready: " .. tostring(best.name) .. " (x" .. tostring(best.count or 0) .. ")", 0.44, 0.96, 0.58, false)
      elseif best and best.canLight then
        try(tt.AddLine, tt, "Ready: Basic Campfire (Simple Wood x" .. tostring(best.woodCount or 0) .. ", Flint x" .. tostring(best.flintCount or 0) .. ")", 0.44, 0.96, 0.58, false)
      end
      try(tt.Show, tt)
    end)
    startFireBtn:SetScript("OnLeave", function()
      applyFirePress(false)
      applyFireHover(false)
      x.hideTooltip()
    end)
    startFireBtn:SetScript("OnMouseDown", function() applyFirePress(true) end)
    startFireBtn:SetScript("OnMouseUp", function() applyFirePress(false) end)
    startFireBtn:SetScript("OnHide", function()
      applyFirePress(false)
      applyFireHover(false)
    end)
    if BS and BS.attachSecureOverlay then
      BS.attachSecureOverlay(f, startFireBtn, "FantasyForceCookStartFireBtn", {
        clicks = "AnyUp",
        attrs = { type = "macro", macrotext = "/cast Basic Campfire" },
        postClick = function() COOK.playCampfireAnim() end,
        shouldShow = function() return startFireBtn:IsShown() end,
        onCombatClick = function()
          if ns.print then ns.print("Can't light a Cooking Fire during combat.") end
        end,
        dragHandles = { drag, signWrap },
      })
    end
    startFireBtn:Hide()
    w.startFireBtn = startFireBtn
    w.startFireGlow = sfGlow
    w.startFireCoreGlow = sfCoreGlow
    w.startFireArt = sfArt
    w.startFireTitle = sfTitle
    w.startFireSub = sfSub
  end

  -- Clean centered session footer text cleanly below the docked craft bar
  w.sessionText = detail:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.sessionText:SetPoint("BOTTOMLEFT", detail, "BOTTOMLEFT", 16, 14)
  w.sessionText:SetPoint("BOTTOMRIGHT", detail, "BOTTOMRIGHT", -16, 14)
  w.sessionText:SetJustifyH("CENTER")
  try(w.sessionText.SetWordWrap, w.sessionText, false)
  w.sessionText:SetText("Cooked this session: 0 dishes")
  w.sessionText:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  if BS and BS.styleText then
    BS.styleText(w.sessionText, "chip", { color = STYLE.softSilver })
  end

  -- Standalone "Open Cooking" prompt overlay (shown ONLY when opened via /ff cook before casting Cooking!)
  local prompt = x.newFrame("Frame", nil, detail)
  prompt:SetAllPoints(detail)
  prompt:Hide()
  w.openPrompt = prompt
  try(prompt.SetFrameLevel, prompt, safeNum(try(detail.GetFrameLevel, detail), 30) + 6)
  if BS and BS.skinSlatePane then
    BS.skinSlatePane(prompt, { fill = S.rightBg, edge = S.rightEdge })
  else
    paintBox(prompt, { 0.086, 0.102, 0.137, 0.98 }, STYLE.trayEdge)
  end
  local pTitle = prompt:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  pTitle:SetPoint("TOP", prompt, "TOP", 0, -118)
  pTitle:SetText("Stoke the Hearth")
  pTitle:SetTextColor(STYLE.goldTitle[1], STYLE.goldTitle[2], STYLE.goldTitle[3])
  local pSub = prompt:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  pSub:SetPoint("TOP", pTitle, "BOTTOM", 0, -10)
  pSub:SetWidth(innerW - 24)
  pSub:SetJustifyH("CENTER")
  pSub:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  pSub:SetText("Click below to open your Cooking spellbook here, or use the Campfire Kit bar above first.")

  local openCookBtn = x.newFrame("Button", nil, prompt)
  if openCookBtn then
    openCookBtn:SetSize(204, 38)
    openCookBtn:SetPoint("TOP", prompt, "TOP", 0, -196)
    local fs = openCookBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    fs:SetPoint("CENTER", openCookBtn, "CENTER", 0, 0)
    fs:SetText("Open Cooking")
    fs:SetTextColor(STYLE.btnPrimary.text[1], STYLE.btnPrimary.text[2], STYLE.btnPrimary.text[3])
    openCookBtn.labelText = fs
    if BS then
      BS.skinButton(openCookBtn, {
        kind = "button",
        slate = true,
        hero = true,
        fontSize = 15,
        fill = STYLE.btnPrimary.fill,
        edge = STYLE.btnPrimary.edge,
        text = STYLE.btnPrimary.text,
        label = fs,
      })
    else
      paintBox(openCookBtn, STYLE.btnPrimary.fill, STYLE.btnPrimary.edge)
    end
    if BS and BS.attachSecureOverlay then
      BS.attachSecureOverlay(f, openCookBtn, "FantasyForceCookOpenBtn", {
        clicks = "AnyUp",
        attrs = { type = "macro", macrotext = "/cast Cooking" },
        preClick = function()
          if type(ns.ff) == "table" then ns.ff._inSecureClick = true end
          if BS and BS.releaseProfessions then BS.releaseProfessions() end
          if BS and BS.clearBlizzardWanted then BS.clearBlizzardWanted() end
          COOK.blizzardFallback = false
        end,
        postClick = function() if type(ns.ff) == "table" then ns.ff._inSecureClick = false end end,
        shouldShow = function() return prompt:IsShown() end,
        onCombatClick = function()
          if ns.print then ns.print("Open Cooking waits until combat ends.") end
        end,
        dragHandles = { drag, signWrap },
      })
    end
  end
  w.openCookBtn = openCookBtn

  f:HookScript("OnHide", function()
    w.batch = nil
    w._lastBatchText = nil
    COOK.resetAnims()
  end)

  if ui.closeOnEscape then
    ui.closeOnEscape(f, true, function() COOK.closeSession() end)
  end
  if BS and BS.addResizeGrip then
    BS.addResizeGrip(f, "cooking", { offsetX = -10, offsetY = 10 })
  end
  if BS and BS.attachProfTabs then
    w.profTabs = BS.attachProfTabs(f, "cooking", {
      offsetX = 0,
      startY = BS.PROF_TABS_Y or -114,
      dragHandles = { drag, signWrap },
      legacyPosKey = "CookingUI",
      close = function() COOK.closeSession() end,
      hide = function() COOK.close(true) end,
    })
  end

  COOK.window = w
  return w
end

local function setCookControlsShown(w, show)
  if not w then return end
  local list = { w.castBar, w.craftDivider, w.qtyRow, w.qtyMinusBtn, w.qtyBoxWrap, w.qtyBox, w.qtyPlusBtn, w.qtyMaxBtn, w.cookOneBtn, w.cookAllBtn }
  for _, ctrl in ipairs(list) do
    if ctrl then
      if show then ctrl:Show() else ctrl:Hide() end
    end
  end
end

local function layoutStartFireStage(w, nRegs, boxY, boxH)
  local sf = w and w.startFireBtn
  if not sf then return end
  local topY = (boxY or COOK.REAGENT_BOX_Y_REQ) - (boxH or 172) - 8
  local h = max(112, min(142, (w.bodyH or 470) - 36 + topY))
  local artSz = 88
  local titleSz, titleBotY = 17, 17
  sf:SetSize(w.rightW - 32, h)
  sf:ClearAllPoints()
  sf:SetPoint("TOPLEFT", w.detail, "TOPLEFT", 16, topY)
  sf._baseArtSize = artSz
  sf._artTopY = -2
  sf._titleBotY = titleBotY
  if w.startFireArt then
    w.startFireArt:SetSize(artSz, artSz)
    w.startFireArt:ClearAllPoints()
    w.startFireArt:SetPoint("TOP", sf, "TOP", 0, -2)
  end
  if w.startFireTitle then
    w.startFireTitle:ClearAllPoints()
    w.startFireTitle:SetPoint("BOTTOM", sf, "BOTTOM", 0, titleBotY)
    if ns.btnSkin and ns.btnSkin.styleText then
      ns.btnSkin.styleText(w.startFireTitle, "heroBtn", { size = titleSz })
    end
  end
end

-- -------------------------------------------------------------- draw window --
local function updateSessionPill()
  local w = COOK.window
  if not w then return end
  local n = COOK.sessionCooked or 0
  local txt = n == 1 and "Cooked this session: 1 dish" or ("Cooked this session: " .. tostring(n) .. " dishes")
  if w.sessionPill and w.sessionPill._ffPlaqueSkin and ns.btnSkin then
    ns.btnSkin.setPlaqueText(w.sessionPill, txt, {
      fill = STYLE.pillSess.fill,
      edge = { 0.86, 0.62, 0.26, 0.96 },
      text = STYLE.pillSess.text,
    }, { padX = 28, minW = 204, maxW = w.rightW - 18 })
  elseif w.sessionText then
    ns.btnSkin.setTextIf(w.sessionText, txt)
  end
end

local function recipeMatches(rec, filter, query)
  if filter == "ready" and (rec.numAvailable or 0) <= 0 then return false end
  if filter == "skillups" and rec.diff == "trivial" then return false end
  if filter == "buffs" and rec.isBuffFood ~= true then return false end
  if filter == "fav" and rec.isFav ~= true then return false end
  if filter == "tradead" and rec.isTradeAd ~= true then return false end
  if query == "" then return true end
  local sk = rec._searchKey or (strlower(rec.name or "") .. "\n" .. strlower(rec.buffNote or ""))
  return strfind(sk, query, 1, true) ~= nil
end

-- Picks rec in the list, one of it: the filter and search give way when they'd hide it, its category unfolds, and the
-- draw going on scrolls to it.
local function showRecipe(w, rec)
  local q = ns.btnSkin.searchText(w)
  local effFilter = ns.btnSkin.effectiveSearchFilters(w, q)
  if not recipeMatches(rec, effFilter, q) then
    w.filter, w.filterPickedByUser = "all", true
    ns.btnSkin.clearSearch(w)
  end
  w.collapsedCats[rec.cat or ""] = nil
  if w.pickKey ~= rec.key then w.reagentScroll = 0 end
  w.pickKey, w.qty, w._reveal = rec.key, 1, true
end

function COOK._drawRecipeRows(w, picked, visible, upW)
  local list = w.catList
  local maxOff = list.maxOff
  local hasScroll = maxOff > 0
  if w.leftScroll then
    if hasScroll then
      if not w.leftScroll:IsShown() then w.leftScroll:Show() end
      if w.leftScroll.set then w.leftScroll.set(w.listOffset, maxOff, select(2, list:Range())) end
    elseif w.leftScroll:IsShown() then
      w.leftScroll:Hide()
    end
  end
  local rowW = hasScroll and (w.leftW - 22) or (w.leftW - 12)
  local shown, _, itemW, nested = list:Place(rowW)
  local rw = itemW or rowW
  local BS = ns.btnSkin
  local adSt = tradeAdStyle()
  local inAdTab = ((w._lastEffFilter or w.filter) == "tradead")
  for i = 1, COOK.LIST_ROWS do
    local row = w.recipeRows[i]
    local rec = shown[i]
    if rec then
      row.recipe = rec
      BS.setWidthIf(row, rw)
      local isSel = (picked and rec.key == picked.key) and true or false
      local isAd = rec.isTradeAd == true
      local craftable = (rec.numAvailable or 0) > 0
      local baseBg = (isAd and inAdTab and adSt) and adSt.adFill or (i % 2 == 1 and STYLE.rowOdd or STYLE.rowEven)
      ui.paint(row.bg, isSel and STYLE.pickFill or ((BS and BS.nestedRowColor) and BS.nestedRowColor(baseBg, nested) or baseBg))
      if isSel then
        if not row.pickBar:IsShown() then row.pickBar:Show() end
        if row.pickEdge and row.pickEdge:IsShown() then row.pickEdge:Hide() end
      else
        if row.pickBar:IsShown() then row.pickBar:Hide() end
        if row.pickEdge and row.pickEdge:IsShown() then row.pickEdge:Hide() end
      end
      if row.adBar then
        if isAd then
          local ba = (inAdTab or isSel) and 0.90 or 0.40
          if row.adBar._ffA ~= ba then row.adBar._ffA = ba; row.adBar:SetAlpha(ba) end
          if not row.adBar:IsShown() then row.adBar:Show() end
        elseif row.adBar:IsShown() then
          row.adBar:Hide()
        end
      end

      -- Left 3x14 vertical difficulty color pip + crisp single-line ivory name
      if BS and BS.setDiffPip then
        BS.setDiffPip(row, rec.diff, craftable, isSel)
      end

      -- Keep hidden legacy fields updated for nil-safety
      setTexIfChanged(row.icon.tex, rec.icon or COOK.ICON)
      if row.icon:IsShown() then row.icon:Hide() end
      local ds = DIFF_STYLE[rec.diff] or DIFF_STYLE.trivial
      BS.setTextIf(row.sub, rec.buffNote or ds.label)
      if row.sub:IsShown() then row.sub:Hide() end

      -- Right side (bare count -> flat muted AD badge -> hover/fav star)
      local rightUsed = 8
      if craftable then
        local cTxt = tostring(rec.numAvailable)
        BS.setTextIf(row.badge.label, cTxt)
        if isSel then
          BS.setColorIf(row.badge.label, 1.00, 1.00, 1.00)
        else
          BS.setColorIf(row.badge.label, 0.604, 0.643, 0.722)
        end
        local sw = safeNum(try(row.badge.label.GetStringWidth, row.badge.label), #cTxt * 7)
        local bw = max(16, min(36, ceil(sw + 4)))
        BS.setWidthIf(row.badge, bw)
        BS.setPointIf(row.badge, "RIGHT", row, "RIGHT", -rightUsed, 0)
        if not row.badge:IsShown() then row.badge:Show() end
        rightUsed = rightUsed + bw + 4
      elseif row.badge:IsShown() then
        row.badge:Hide()
      end

      if row.adBadge then
        if isAd then
          local badgeW = (BS and BS.styleTradeAdBadge)
            and BS.styleTradeAdBadge(row.adBadge, adSt and adSt.badgeAd or nil, inAdTab)
            or 22
          BS.setPointIf(row.adBadge, "RIGHT", row, "RIGHT", -rightUsed, 0)
          if not row.adBadge:IsShown() then row.adBadge:Show() end
          rightUsed = rightUsed + badgeW + 4
        elseif row.adBadge:IsShown() then
          row.adBadge:Hide()
        end
      end

      if row.favBtn and BS and BS.setFavStarState then
        local isFav = (rec.isFav == true)
        BS.setFavStarState(row.favBtn, isFav)
        BS.setPointIf(row.favBtn, "RIGHT", row, "RIGHT", -rightUsed, 0)
        local fa = isFav and 1.0 or (row._hovered and 0.75 or 0)
        if row.favBtn._ffA ~= fa then row.favBtn._ffA = fa; row.favBtn:SetAlpha(fa) end
        if not row.favBtn:IsShown() then row.favBtn:Show() end
        if isFav or row._hovered then rightUsed = rightUsed + 18 end
      end

      local nameX = 18
      local nameW = max(64, rw - nameX - rightUsed - 6)
      BS.setWidthIf(row.name, nameW)
      BS.setPointIf(row.name, "LEFT", row, "LEFT", nameX, 0)
      BS.setTextIf(row.name, rec.name)
      if not row:IsShown() then row:Show() end
    else
      row.recipe = nil
      if row:IsShown() then row:Hide() end
    end
  end
end

local function loadCachedRecipes(w)
  if not (w and ns.btnSkin and ns.btnSkin.loadProfCache) then return false end
  local cached = ns.btnSkin.loadProfCache("cooking", "Cooking")
  if not (cached and type(cached.recipes) == "table" and #cached.recipes > 0) then
    w.allRecipes = {}
    w._isCached = false
    return false
  end
  local list = {}
  for idx, raw in ipairs(cached.recipes) do
    raw.api = "cached"
    raw.index = raw.index or idx
    raw.key = raw.key or ("cached:" .. tostring(idx) .. ":" .. safeStr(raw.name))
    raw.diff = normalizeDiff(raw.diff or raw.skillType)
    raw.icon = raw.icon or COOK.ICON
    for _, rg in ipairs(raw.reagents or {}) do
      rg.need = max(1, safeNum(rg.need or rg.count, 1))
      rg.count = rg.need
      rg.have = max(0, safeNum(rg.have, 0))
    end
    local nf, hf = extractFireFromTools(raw.tools)
    raw.needsFire = nf
    raw.hasFire = hf
    list[#list + 1] = classifyRecipe(raw)
  end
  list = ns.btnSkin.tagCategories(list)
  w.allRecipes = list
  w._isCached = true
  w._sortDirty = true
  w._lastRawCount = #list
  return true
end

function COOK.drawWindow(opts)
  local w = COOK.window
  if not (w and w.frame and w.frame:IsShown()) then return end
  if type(opts) == "table" and opts.scrollOnly == true and w._listBuilt then
    COOK._drawRecipeRows(w, w.selected, w.visibleRecipes or {}, w._lastUpW or 0)
    return
  end
  local noRescan = type(opts) == "table" and opts.noRescan == true

  updateCampfireButton()
  updateSessionPill()

  -- Skill progress bar
  local _, skill, maxSkill = COOK.readSkill()
  skill = safeNum(skill, 0)
  maxSkill = safeNum(maxSkill, 0)
  if (not COOK.atCooking or maxSkill <= 0) and ns.btnSkin and ns.btnSkin.skillRank then
    local sr, sm = ns.btnSkin.skillRank("Cooking", 2550)
    if sr and sm and sm > 0 then skill, maxSkill = sr, sm end
  end
  maxSkill = max(1, maxSkill > 0 and maxSkill or 300)
  local pct = min(1, max(0, skill / maxSkill))
  if w.skillBar and w.skillBar._ffBarSkin and ns.btnSkin then
    ns.btnSkin.setBarProgress(w.skillBar, pct, { trackW = w.skillTrackW })
  else
    w.skillFill:SetWidth(max(2, floor(w.skillTrackW * pct)))
  end
  ns.btnSkin.setTextIf(w.skillText, tostring(skill) .. " / " .. tostring(maxSkill))
  ns.btnSkin.noteSkill(w.skillBar, skill)
  w._drawnSkill, w._drawnMaxSkill = skill, maxSkill

  -- Blizzard UI button shown when overriding an active Cooking session
  if w.blizzardBtn then
    if COOK.atCooking then w.blizzardBtn:Show() else w.blizzardBtn:Hide() end
  end

  -- Standalone prompt mode if opened without an active Cooking session AND no cached recipes
  local live = COOK.atCooking and true or false
  local dead = ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()
  if not live then
    if not (noRescan and w._isCached and type(w.allRecipes) == "table" and #w.allRecipes > 0) then
      loadCachedRecipes(w)
    end
  end
  if not live and #(w.allRecipes or {}) == 0 then
    w.allRecipes = {}
    w.visibleRecipes = {}
    w.selected = nil
    w.catList:Hide()
    for i = 1, COOK.LIST_ROWS do w.recipeRows[i]:Hide() end
    if w.leftScroll then w.leftScroll:Hide() end
    w.leftEmpty:SetText(dead and "No saved recipes yet. Resurrect and open Cooking once to cache them." or "Open Cooking from the RP wheel, spellbook, or the button on the right.")
    w.leftEmpty:Show()
    if w.openPrompt then
      if dead then w.openPrompt:Hide() else w.openPrompt:Show() end
    end
    if w.tradeAdBtn then w.tradeAdBtn:Hide() end
    if w.reqStrip then w.reqStrip:Hide() end
    if w.startFireBtn then w.startFireBtn:Hide() end
    setCookControlsShown(w, true)
    if w.pills.ready then w.pills.ready.label:SetText("Ready (0)") end
    if w.pills.tradead then w.pills.tradead.label:SetText("Ad") end
    if w.favToggleBtn and ns.btnSkin and ns.btnSkin.setFavFilterBtn then
      ns.btnSkin.setFavFilterBtn(w.favToggleBtn, false, 0, STYLE.chipIdle, STYLE.chipActive)
    end
    for k, p in pairs(w.pills) do
      if k ~= "fav" or not w.favToggleBtn then stylePill(p, k == w.filter) end
    end
    if ns.btnSkin and ns.btnSkin.syncSecureOverlays then ns.btnSkin.syncSecureOverlays(w.frame) end
    return
  end

  if w.openPrompt and w.openPrompt:IsShown() then
    w.openPrompt:Hide()
    if ns.btnSkin and ns.btnSkin.syncSecureOverlays then ns.btnSkin.syncSecureOverlays(w.frame) end
  end

  -- Read & smart-rank recipes (reusing cached list for UI clicks/scroll/filter/bag-only refreshes)
  local hasAd = supportsTradeAd()
  local all
  if not live then
    all = w.allRecipes or {}
    w._isCached = true
  elseif noRescan and not w._isCached and type(w.allRecipes) == "table" and #w.allRecipes > 0 then
    all = w.allRecipes
  else
    local rawCount, fp, api
    all, rawCount, fp, api = COOK.readRecipes()
    w.allRecipes = all
    w._isCached = false
    w._forceFullRefresh = false
    if #all > 0 and ns.btnSkin and ns.btnSkin.saveProfCache then
      ns.btnSkin.saveProfCache("cooking", all, skill, maxSkill)
    end
    w._lastScanAt = nowTime()
    w._lastScanSkill = skill
    w._lastScanMaxSkill = maxSkill
    w._lastScanApi = api
    w._lastScanFp = fp
    w._lastRawCount = rawCount or #all
    w._sortDirty = true
  end
  local adCount, _, adChanged = tagTradeAdRecipes(all)
  local favCount = (ns.btnSkin and ns.btnSkin.countFavorites) and ns.btnSkin.countFavorites("cooking", all) or 0
  if #all > 1 and (w._sortDirty ~= false or adChanged or w._lastAdCount ~= adCount) then
    COOK.sortRecipes(all, skill, maxSkill)
    w._sortDirty = false
  end
  w._lastAdCount = adCount

  local readyCount = 0
  for _, rec in ipairs(all) do
    if (rec.numAvailable or 0) > 0 then readyCount = readyCount + 1 end
  end
  if w.pills.ready then
    ns.btnSkin.setTextIf(w.pills.ready.label, "Ready (" .. tostring(readyCount) .. ")")
  end
  if w.pills.tradead then
    ns.btnSkin.setTextIf(w.pills.tradead.label, adCount > 0 and ("Ad (" .. tostring(adCount) .. ")") or "Ad")
  end
  if not hasAd and w.filter == "tradead" then
    w.filter = "all"
  end

  -- Auto-pick default filter: Ready if any craftable, else All (unless user manually picked)
  if not w.filterPickedByUser then
    w.filter = readyCount > 0 and "ready" or "all"
  end
  local asked = live and ns.btnSkin.takeAskedRecipe(all)
  if asked then showRecipe(w, asked) end
  local query = ns.btnSkin.searchText(w)
  local effFilter = ns.btnSkin.effectiveSearchFilters(w, query)
  w._lastEffFilter = effFilter
  if w.favToggleBtn and ns.btnSkin and ns.btnSkin.setFavFilterBtn then
    ns.btnSkin.setFavFilterBtn(w.favToggleBtn, effFilter == "fav", favCount, STYLE.chipIdle, STYLE.chipActive)
  elseif w.pills.fav then
    ns.btnSkin.setTextIf(w.pills.fav.label, favCount > 0 and ("Favs (" .. tostring(favCount) .. ")") or "Favs")
  end
  for k, p in pairs(w.pills) do
    if k ~= "fav" or not w.favToggleBtn then stylePill(p, k == effFilter) end
  end

  -- Filter by pill + search query
  local visible = {}
  for _, rec in ipairs(all) do
    if recipeMatches(rec, effFilter, query) then visible[#visible + 1] = rec end
  end
  w.visibleRecipes = visible

  -- Maintain or auto-select top visible recipe
  local list = w.catList
  list:Set(visible, query)
  local function isPicked(rec) return rec.key == w.pickKey end
  local viewFilter = (query ~= "" or w.filterPickedByUser) and effFilter or "auto"
  local picked = ns.btnSkin.pickedRecipe(w, visible, all, isPicked,
    viewFilter .. "\n" .. query)
  if picked and picked.key ~= w.pickKey then
    w.pickKey = picked.key
    w.qty = 1
    w._reveal = true
  end
  w.selected = picked
  -- in sight when the window opens, when it's asked for and when the list picks another; never pulled back from a scroll
  if w._reveal and #visible > 0 then
    list:Reveal(isPicked)
    w._reveal = nil
  end
  local selKey = picked and picked.key or nil
  if selKey ~= w._lastReagentRecipeKey then
    w._lastReagentRecipeKey = selKey
    w.reagentScroll = 0
  end

  -- Render left recipe list





  if #visible == 0 then
    if query ~= "" then
      w.leftEmpty:SetText("No recipes match '" .. query .. "'.")
    elseif effFilter == "fav" then
      w.leftEmpty:SetText("No favorite recipes yet - click a star to pin one.")
    elseif effFilter == "tradead" then
      w.leftEmpty:SetText("No dishes in your Trade Ad yet. Select a dish and click + Trade Ad.")
    else
      w.leftEmpty:SetText("No recipes in this filter.")
    end
    w.leftEmpty:Show()
  else
    w.leftEmpty:Hide()
  end

  local upW = (ns.btnSkin and ns.btnSkin.skillUpsRoom) and ns.btnSkin.skillUpsRoom(visible, "diff") or 0
  w._lastUpW = upW
  w._listBuilt = true
  COOK._drawRecipeRows(w, picked, visible, upW)
































  -- Render right active recipe & reagents
  if not picked then
    ns.btnSkin.setTextIf(w.activeName, "Select a Recipe")
    if w.heroFavBtn then w.heroFavBtn:Hide() end
    ns.btnSkin.setTextIf(w.activeNote, "")
    setTexIfChanged(w.activeIcon.tex, COOK.ICON)
    w.diffBadge:Hide()
    w.buffBadge:Hide()
    if w.tradeAdBtn then w.tradeAdBtn:Hide() end
    if w.reqStrip then w.reqStrip:Hide() end
    if w.startFireBtn then w.startFireBtn:Hide() end
    setCookControlsShown(w, true)
    ns.btnSkin.setTextIf(w.canCookText, "")
    w.reagentScroll = 0
    if w.reagentTitle then ns.btnSkin.setTextIf(w.reagentTitle, "Ingredients") end
    if w.reagentScrollTrack then w.reagentScrollTrack:Hide() end
    for i = 1, COOK.MAX_REAGENTS do w.reagentRows[i]:Hide() end
    if w.cookOneBtn and w.cookOneBtn.labelText then ns.btnSkin.setTextIf(w.cookOneBtn.labelText, "Cook 1") end
    if w.cookAllBtn and w.cookAllBtn.labelText then ns.btnSkin.setTextIf(w.cookAllBtn.labelText, "Cook All") end
    setButtonEnabled(w.cookOneBtn, false)
    setButtonEnabled(w.cookAllBtn, false)
    setButtonEnabled(w.qtyMinusBtn, false)
    setButtonEnabled(w.qtyPlusBtn, false)
    setButtonEnabled(w.qtyMaxBtn, false)
    if w.maxQtyText then ns.btnSkin.setTextIf(w.maxQtyText, "Max: 0") end
    return
  end

  setTexIfChanged(w.activeIcon.tex, picked.icon or COOK.ICON)
  local innerW = w.rightW - 32
  local showAd = false
  if w.tradeAdBtn then
    if picked._isBoP == nil then
      picked._isBoP = (ns.rpTradeAd and type(ns.rpTradeAd.isRecipeBoP) == "function" and ns.rpTradeAd.isRecipeBoP(picked) == true) or false
    end
    local isBoP = picked._isBoP
    if hasAd and not isBoP then
      styleTradeAdToggle(w.tradeAdBtn, picked.isTradeAd == true)
      w.tradeAdBtn:Show()
      showAd = true
    else
      w.tradeAdBtn:Hide()
    end
  end
  if w.heroFavBtn and ns.btnSkin and ns.btnSkin.setFavStarState then
    ns.btnSkin.setFavStarState(w.heroFavBtn, picked.isFav == true)
    if showAd and w.tradeAdBtn then
      ns.btnSkin.setPointIf(w.heroFavBtn, "RIGHT", w.tradeAdBtn, "LEFT", -6, 0)
    else
      ns.btnSkin.setPointIf(w.heroFavBtn, "TOPRIGHT", w.detail, "TOPRIGHT", -16, -13)
    end
    w.heroFavBtn:Show()
  end
  ns.btnSkin.setWidthIf(w.activeName, showAd and (innerW - 166) or (innerW - 86))
  ns.btnSkin.setTextIf(w.activeName, picked.name)
  local ds = DIFF_STYLE[picked.diff] or DIFF_STYLE.trivial
  if dead then
    setBadge(w.diffBadge, "Dead", DIFF_STYLE.trivial, 46)
  else
    setBadge(w.diffBadge, ds.label, ds, 46)
  end
  w.diffBadge:Show()
  if picked.isBuffFood then
    ns.btnSkin.setPointIf(w.buffBadge, "LEFT", w.diffBadge, "RIGHT", 6, 0)
    w.buffBadge:Show()
  else
    w.buffBadge:Hide()
  end
  local noteTxt = safeStr(picked.buffNote)
  if noteTxt == "" then
    noteTxt = (picked.cat and picked.cat ~= "" and (picked.cat .. " - Cooking")) or (ds.label .. " Cooking")
  end
  ns.btnSkin.setTextIf(w.activeNote, noteTxt)

  ensureCookTools(picked, live, not noRescan)
  local showReq = false
  if w.reqStrip and ns.btnSkin and ns.btnSkin.updateReqStrip then
    showReq = ns.btnSkin.updateReqStrip(w.reqStrip, picked.tools)
  end
  local avail = picked.numAvailable or 0
  local canCraftLive = live and not dead
  local toolsMet = not (picked.tools and picked.tools.allMet == false)
  local canCook = canCraftLive and (avail > 0) and toolsMet
  local missingFire = (picked.needsFire == true and picked.hasFire == false)
  local bestCamp = w.bestCampfire or COOK.bestCampfire()
  local showStartFire = canCraftLive and missingFire and bestCamp and bestCamp.canLight == true and w.startFireBtn ~= nil

  local visMax = showReq and (COOK.MAX_REAGENTS - 1) or COOK.MAX_REAGENTS
  if showStartFire then visMax = min(4, visMax) end
  w._visibleReagentRows = visMax
  local boxY = showReq and COOK.REAGENT_BOX_Y_REQ or COOK.REAGENT_BOX_Y
  local boxH = COOK.REAGENT_TOP + visMax * COOK.REAGENT_PITCH - 4
  local regs = picked.reagents or {}
  local nRegs = #regs
  local maxRegScroll = max(0, nRegs - visMax)
  w.reagentScroll = max(0, min(maxRegScroll, w.reagentScroll or 0))
  local hasRegScroll = nRegs > visMax
  local trackH = boxH - COOK.REAGENT_TOP - 4
  if w.reagentBox then
    ns.btnSkin.setPointIf(w.reagentBox, "TOPLEFT", w.detail, "TOPLEFT", 16, boxY)
    ns.btnSkin.setSizeIf(w.reagentBox, innerW, boxH)
  end
  if w.reagentTitle then
    if hasRegScroll then
      local firstIdx = w.reagentScroll + 1
      local lastIdx = min(nRegs, w.reagentScroll + visMax)
      ns.btnSkin.setTextIf(w.reagentTitle, "Ingredients " .. tostring(firstIdx) .. "-" .. tostring(lastIdx) .. " of " .. tostring(nRegs))
    else
      ns.btnSkin.setTextIf(w.reagentTitle, "Ingredients")
    end
  end
  if w.reagentScrollTrack then
    if type(w.reagentScrollTrack.SetRange) == "function" then
      w.reagentScrollTrack:SetRange(w.reagentScroll, visMax, nRegs)
    elseif hasRegScroll then
      w.reagentScrollTrack:SetSize(8, trackH)
      w.reagentScrollTrack:ClearAllPoints()
      w.reagentScrollTrack:SetPoint("TOPRIGHT", w.reagentBox or w.detail, "TOPRIGHT", 0, -COOK.REAGENT_TOP)
      if w.reagentScrollThumb then
        local innerH = max(16, trackH - 2)
        local thumbH = max(18, floor(innerH * (visMax / nRegs) + 0.5))
        local maxTravel = max(0, innerH - thumbH)
        local thumbY = (maxRegScroll > 0) and floor(maxTravel * (w.reagentScroll / maxRegScroll) + 0.5) or 0
        w.reagentScrollThumb:SetSize(6, thumbH)
        w.reagentScrollThumb:ClearAllPoints()
        w.reagentScrollThumb:SetPoint("TOP", w.reagentScrollTrack, "TOP", 0, -1 - thumbY)
        w.reagentScrollThumb:Show()
      end
      w.reagentScrollTrack:Show()
    else
      w.reagentScrollTrack:Hide()
    end
  end
  local rgRowW = innerW - (hasRegScroll and 12 or 0)
  for i = 1, COOK.MAX_REAGENTS do
    local rr = w.reagentRows[i]
    if rr then
      ns.btnSkin.setSizeIf(rr, rgRowW, COOK.REAGENT_ROW_H)
      ns.btnSkin.setPointIf(rr, "TOPLEFT", w.reagentBox or w.detail, "TOPLEFT", 0, -COOK.REAGENT_TOP - (i - 1) * COOK.REAGENT_PITCH)
    end
  end

  local isCamp = isCampfireRecipe(picked)
  local isKit = isCamp and isCampfireKit(picked)
  if avail > 0 then
    local canPrefix = isKit and "Can make: " or (isCamp and "Can light: " or "Can cook: ")
    ns.btnSkin.setTextIf(w.canCookText, canPrefix .. tostring(avail))
    ns.btnSkin.setColorIf(w.canCookText, STYLE.emeraldText[1], STYLE.emeraldText[2], STYLE.emeraldText[3])
  else
    ns.btnSkin.setTextIf(w.canCookText, "Missing mats")
    ns.btnSkin.setColorIf(w.canCookText, 1.000, 0.490, 0.439)
  end

  for i = 1, COOK.MAX_REAGENTS do
    local r = w.reagentRows[i]
    local regIdx = w.reagentScroll + i
    local rg = (i <= visMax) and regs[regIdx] or nil
    if rg then
      r.reagent = rg
      setTexIfChanged(r.icon.tex, rg.icon or COOK.ICON)
      ns.btnSkin.setTextIf(r.name, rg.name)
      local ok = (rg.have or 0) >= (rg.need or 1)
      ns.btnSkin.setTextIf(r.countBadge.label, tostring(rg.have or 0) .. " / " .. tostring(rg.need or 1))
      if ok then
        ns.btnSkin.setColorIf(r.countBadge.label, STYLE.emeraldText[1], STYLE.emeraldText[2], STYLE.emeraldText[3])
      else
        ns.btnSkin.setColorIf(r.countBadge.label, 1.000, 0.490, 0.439)
      end
      r:Show()
      if GameTooltip and type(GameTooltip.IsOwned) == "function" and try(GameTooltip.IsOwned, GameTooltip, r) == true then
        local onEnter = r:GetScript("OnEnter")
        if type(onEnter) == "function" then pcall(onEnter, r) end
      end
    else
      r.reagent = nil
      r:Hide()
    end
  end

  if w.startFireBtn then
    if showStartFire then
      setCookControlsShown(w, false)
      layoutStartFireStage(w, nRegs, boxY, boxH)
      w.startFireBtn:Show()
    else
      w.startFireBtn:Hide()
      setCookControlsShown(w, true)
    end
    if w._lastStartFireShown ~= showStartFire then
      w._lastStartFireShown = showStartFire
      if ns.btnSkin and ns.btnSkin.syncSecureOverlays then
        ns.btnSkin.syncSecureOverlays(w.frame)
      end
    end
  end
  setQty(w, min(max(1, w.qty or 1), max(1, avail)))
  if w.cookOneBtn and w.cookOneBtn.labelText then
    if dead then
      ns.btnSkin.setTextIf(w.cookOneBtn.labelText, "Resurrect to Cook")
    elseif not live then
      ns.btnSkin.setTextIf(w.cookOneBtn.labelText, "Open Cooking")
    end
  end
  local canOpen = (not live) and (not dead) and (not inCombat())
  if canOpen and w.cookOneBtn and ns.btnSkin and ns.btnSkin.aimSecure and ns.btnSkin.profClick then
    local spec = ns.btnSkin.profTabSpec and ns.btnSkin.profTabSpec("cooking") or nil
    local spName = (spec and ns.btnSkin.knownSpell and ns.btnSkin.knownSpell(spec)) or "Cooking"
    ns.btnSkin.aimSecure(w.cookOneBtn, ns.btnSkin.profClick("cooking", spName))
  end
  setButtonEnabled(w.cookOneBtn, canCook or canOpen)
  local cookOpenMode = canOpen and "open" or (live and "live" or "off")
  if w._lastCookOpenMode ~= cookOpenMode then
    w._lastCookOpenMode = cookOpenMode
    if ns.btnSkin and ns.btnSkin.syncSecureOverlays then
      ns.btnSkin.syncSecureOverlays(w.frame)
    end
  end
  setButtonEnabled(w.cookAllBtn, canCook)
  setButtonEnabled(w.qtyMinusBtn, canCook)
  setButtonEnabled(w.qtyPlusBtn, canCook)
  setButtonEnabled(w.qtyMaxBtn, canCook)
  if w.maxQtyText then ns.btnSkin.setTextIf(w.maxQtyText, "Max: " .. tostring(canCook and avail or 0)) end
  local allVerb = isKit and "Make All" or (isCamp and "Light All" or "Cook All")
  ns.btnSkin.setTextIf(w.cookAllBtn.labelText, canCook and (allVerb .. " (" .. tostring(avail) .. ")") or allVerb)

  if not COOK.anim.cooking and w.castText then
    updateCastStatus(w)
  end
end

-- ---------------------------------------------------------- reopen icon & lifecycle --
function COOK.isOpen()
  return COOK.window and COOK.window.frame and COOK.window.frame:IsShown() and true or false
end

function COOK.placeReopenIcon()
  if ns.ff and ns.ff.useBlizzardProfFrames and ns.ff.useBlizzardProfFrames() then
    ns.btnSkin.placeBackButton(COOK.reopenIcon, nil)
    return
  end
  local anchor
  if COOK.atCooking and not COOK.isOpen() then
    local bf = visibleBlizzardFrame()
    if bf and not COOK.isHidden(bf) then anchor = bf end
  end
  if anchor and not COOK.reopenIcon then
    COOK.reopenIcon = ns.btnSkin.makeBackButton("FantasyForceCookingReopenIcon", "Hearth & Kettle", function()
      COOK.blizzardFallback = false
      if COOK.replacesCooking() then
        for _, bf in ipairs(activeBlizzardFrames()) do
          if try(bf.IsShown, bf) == true then COOK.hideBlizzard(bf) end
        end
      end
      COOK.open()
    end)
  end
  ns.btnSkin.placeBackButton(COOK.reopenIcon, anchor)
end

local function canReuseLiveCookRecipes(w)
  if not (w and COOK.atCooking and COOK.isCookingOpen()) then return false end
  if w._isCached or w._forceFullRefresh then return false end
  if type(w.allRecipes) ~= "table" or #w.allRecipes == 0 then return false end
  if type(C_TradeSkillUI) == "table" then
    if type(C_TradeSkillUI.IsTradeSkillLinked) == "function" and try(C_TradeSkillUI.IsTradeSkillLinked) == true then return false end
    if type(C_TradeSkillUI.IsTradeSkillGuild) == "function" and try(C_TradeSkillUI.IsTradeSkillGuild) == true then return false end
  elseif type(IsTradeSkillLinked) == "function" and try(IsTradeSkillLinked) == true then
    return false
  end
  local api = (type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function") and "modern" or "classic"
  if w._lastScanApi ~= api then return false end
  local rawNow, ids
  if ns.btnSkin and ns.btnSkin.rawProfCount then
    rawNow, ids = ns.btnSkin.rawProfCount(api)
  elseif api == "modern" then
    ids = try(C_TradeSkillUI.GetAllRecipeIDs)
    rawNow = type(ids) == "table" and #ids or 0
  elseif type(GetNumTradeSkills) == "function" then
    rawNow = safeNum(try(GetNumTradeSkills), 0)
  else
    rawNow = 0
  end
  if rawNow <= 0 or rawNow ~= w._lastRawCount then return false end
  local _, sk, msk = COOK.readSkill()
  if safeNum(sk, 0) ~= safeNum(w._lastScanSkill, 0) or max(1, safeNum(msk, 300)) ~= safeNum(w._lastScanMaxSkill, 300) then
    return false
  end
  if ns.btnSkin and ns.btnSkin.profFingerprint then
    local fp = ns.btnSkin.profFingerprint(api, "Cooking", rawNow, ids)
    if w._lastScanFp and fp ~= w._lastScanFp then return false end
  end
  return true
end

-- fromPie: it was picked on the T pie, so the window plays its opening (BtnSkin.lua's isFromPie).
function COOK.open(fromPie)
  local w = COOK.makeWindow()
  if not w then return false end
  local wasShown = w.frame:IsShown() and true or false
  if not wasShown then
    w._pickView, w._reveal = nil, true
    if ns.btnSkin and ns.btnSkin.placeProfWindow then ns.btnSkin.placeProfWindow(w.frame, nil, "CookingUI") end
  end
  w.frame:Show()
  if ns.btnSkin and ns.btnSkin.setLastProfPanel then ns.btnSkin.setLastProfPanel("cooking") end
  if ns.btnSkin and ns.btnSkin.snapFrame then ns.btnSkin.snapFrame(w.frame) end
  if canReuseLiveCookRecipes(w) then
    for _, r in ipairs(w.allRecipes) do
      r.tools = nil
      r.needsFire = nil
      r.hasFire = nil
    end
    w._lastScanAt = nowTime()
    COOK.refreshCounts(true, true)
    COOK.drawWindow({ noRescan = true })
  else
    COOK.drawWindow()
  end
  if ns.btnSkin and ns.btnSkin.closeOtherProfWindows then ns.btnSkin.closeOtherProfWindows(w.frame) end
  if not wasShown and ns.btnSkin then
    if ns.btnSkin.playPanelSound then ns.btnSkin.playPanelSound("cooking", true) end
    if fromPie == true then
      ns.btnSkin.playOpenAnim(w.frame, {
        signWrap = w.signWrap,
        signTex = w.signTex,
        signPoint = "BOTTOM",
        signRelPoint = "TOP",
        signBaseX = SIGN_BASE_X,
        signBaseY = SIGN_BASE_Y,
        dangleWrap = w.dangleWrap,
        dangleTex = w.dangleTex,
        danglePoint = "TOP",
        dangleRelPoint = "TOPRIGHT",
        dangleBaseX = DANGLE_BASE_X,
        dangleBaseY = DANGLE_BASE_Y,
        crestGlow = w.crestGlow,
      })
    end
  end
  COOK.placeReopenIcon()
  return true
end

function COOK.close(quiet)
  if COOK.window and COOK.window.frame then
    COOK.window.batch = nil
    COOK.window._lastBatchText = nil
    local wasShown = COOK.window.frame:IsShown() and true or false
    COOK.window.frame:Hide()
    if not quiet and wasShown and ns.btnSkin and ns.btnSkin.playPanelSound then
      ns.btnSkin.playPanelSound("cooking", false)
    end
  end
  COOK.placeReopenIcon()
end

function COOK.showBlizzardUI()
  COOK.blizzardFallback = true
  for _, bf in ipairs(activeBlizzardFrames()) do
    COOK.restoreBlizzard(bf)
  end
  COOK.close()
  COOK.placeReopenIcon()
end

function COOK.closeSession()
  COOK.blizzardFallback = false
  local wasCooking = COOK.atCooking
  COOK.close()
  for _, bf in ipairs(activeBlizzardFrames()) do
    COOK.restoreBlizzard(bf)
  end
  if wasCooking then
    if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.CloseTradeSkill) == "function" then
      try(C_TradeSkillUI.CloseTradeSkill)
    end
    if type(CloseTradeSkill) == "function" then
      try(CloseTradeSkill)
    end
  end
  COOK.placeReopenIcon()
end

local function isHeldOut()
  if not (ns.btnSkin and ns.btnSkin.professionsHeld and ns.btnSkin.professionsHeld()) then return false end
  local keep = ns.btnSkin.professionsHeldKeep and ns.btnSkin.professionsHeldKeep() or nil
  return keep ~= "cooking"
end

local function shouldOverride()
  return COOK.atCooking and COOK.replacesCooking() and not COOK.blizzardFallback and not inCombat()
    and not isHeldOut() -- K: blocked unless kept
end

local function watchBlizzardFrame(frame)
  if type(frame) ~= "table" or hookedFrames[frame] or type(frame.HookScript) ~= "function" then return end
  hookedFrames[frame] = true
  pcall(frame.HookScript, frame, "OnShow", function(self)
    if not isHeldOut() and COOK.isCookingOpen() then
      COOK.atCooking = true
      if ns.btnSkin.blizzardWanted() then COOK.blizzardFallback = true end
      if shouldOverride() then
        COOK.hideBlizzard(self, true)
        local fromPie = ns.btnSkin.isFromPie()
        local gen = ns.btnSkin.profGen and ns.btnSkin.profGen() or 0
        after(0.15, function()
          if ns.btnSkin.profGen and ns.btnSkin.profGen() ~= gen then return end
          if shouldOverride() then COOK.hideBlizzard(self, true) end
        end)
        after(0, function()
          if ns.btnSkin.profGen and ns.btnSkin.profGen() ~= gen then return end
          if shouldOverride() then
            COOK.hideBlizzard(self, true)
            if not COOK.isOpen() then COOK.open(fromPie) end
          end
        end)
      end
    end
  end)
end

local function enforceOverride(force)
  if not shouldOverride() then return false end
  local any = false
  for _, bf in ipairs(activeBlizzardFrames()) do
    watchBlizzardFrame(bf)
    if try(bf.IsShown, bf) == true or COOK.isHidden(bf) then
      if COOK.hideBlizzard(bf, force) then any = true end
    end
  end
  return any
end

function COOK.setReplacesCooking(on)
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if on then FantasyForceCharDB.cookingUiReplace = nil else FantasyForceCharDB.cookingUiReplace = false end
  if COOK.atCooking then
    if COOK.replacesCooking() and not inCombat() then
      COOK.blizzardFallback = false
      enforceOverride(true)
      COOK.open()
    else
      for _, bf in ipairs(activeBlizzardFrames()) do COOK.restoreBlizzard(bf) end
      COOK.close()
    end
  end
  COOK.placeReopenIcon()
end

function COOK.syncGlobalProfPref()
  if COOK.atCooking and COOK.replacesCooking() and not inCombat() then
    COOK.blizzardFallback = false
    enforceOverride()
    COOK.open()
  end
  COOK.placeReopenIcon()
end

-- ------------------------------------------------------- /ffcook & command --
function COOK.command(rest)
  local arg = strlower(trim(rest or ""))
  if arg == "off" or arg == "disable" then
    COOK.setReplacesCooking(false)
    if ns.print then ns.print("Hearth & Kettle Cooking override turned off.") end
    return
  elseif arg == "on" or arg == "enable" then
    COOK.setReplacesCooking(true)
    if ns.print then ns.print("Hearth & Kettle Cooking override turned on.") end
    return
  elseif arg == "blizzard" or arg == "default" then
    if COOK.atCooking then COOK.showBlizzardUI() end
    return
  end
  if COOK.isOpen() then
    COOK.closeSession()
  else
    COOK.open()
  end
end

if type(SlashCmdList) == "table" then
  SLASH_FANTASYFORCECOOK1 = "/ffcook"
  SlashCmdList["FANTASYFORCECOOK"] = function(msg) COOK.command(msg) end
end

-- ------------------------------------------------------------------ events --
local function rawCookRecipeCount()
  if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function" then
    local ids = try(C_TradeSkillUI.GetAllRecipeIDs)
    return type(ids) == "table" and #ids or 0
  elseif type(GetNumTradeSkills) == "function" then
    return safeNum(try(GetNumTradeSkills), 0)
  end
  return 0
end

local function cookToolsChangedForSelected(w)
  local sel = w and w.selected
  if not sel then return false end
  local arg = (sel.api == "modern") and sel.recipeID or sel.index
  if not arg then return false end
  local tools = readCookTools(sel.api or "classic", arg)
  local nf, hf = extractFireFromTools(tools)
  local prevAll = not (sel.tools and sel.tools.allMet == false)
  local liveAll = not (tools and tools.allMet == false)
  local changed = (nf ~= sel.needsFire) or (hf ~= sel.hasFire) or (prevAll ~= liveAll)
  if changed then
    for _, r in ipairs(w.allRecipes or {}) do
      r.tools = nil
      r.needsFire = nil
      r.hasFire = nil
    end
    sel.tools = tools
    sel.needsFire = nf
    sel.hasFire = hf
  end
  return changed
end

function COOK.refreshCounts(reuseShared, noDraw)
  local w = COOK.window
  if not (w and w.frame and w.frame:IsShown()) then return false end
  local live = COOK.atCooking and true or false
  if not live then
    if type(w.allRecipes) ~= "table" or #w.allRecipes == 0 then
      if not noDraw then COOK.drawWindow({ noRescan = true }) end
      return true
    end
  end
  if live and (type(w.allRecipes) ~= "table" or #w.allRecipes == 0 or rawCookRecipeCount() ~= w._lastRawCount) then
    if not noDraw then COOK.drawWindow() end
    return false
  end
  local countCache = (ns.btnSkin and ns.btnSkin.buildBagCountCache) and ns.btnSkin.buildBagCountCache(reuseShared) or {}
  local anyAvailChanged, anyChanged = false, false
  for _, rec in ipairs(w.allRecipes) do
    local regs = rec.reagents
    if type(regs) == "table" and #regs > 0 then
      local best
      for _, reg in ipairs(regs) do
        if reg.id then
          local nh = itemBagCountCached(reg.id, countCache)
          if nh ~= reg.have then
            reg.have = nh
            anyChanged = true
          end
        end
        local need = max(1, safeNum(reg.need, 1))
        local n = floor(safeNum(reg.have, 0) / need)
        best = best and min(best, n) or n
      end
      local newAvail = max(0, best or 0)
      if newAvail ~= rec.numAvailable then
        rec.numAvailable = newAvail
        anyAvailChanged = true
        anyChanged = true
      end
    end
  end
  local campChanged = updateCampfireButton(false, countCache)
  if anyAvailChanged then w._sortDirty = true end
  if not noDraw and (anyChanged or campChanged) then
    COOK.drawWindow({ noRescan = true })
  end
  return true
end

function COOK.patchArrivedItems(arrived)
  if type(arrived) ~= "table" or next(arrived) == nil then return false end
  for id in pairs(arrived) do itemInfoCache[id] = nil end
  local w = COOK.window
  if not (w and w.frame and w.frame:IsShown()) then return false end
  local changed = false
  for _, rec in ipairs(w.allRecipes or {}) do
    local recChanged = false
    if rec.itemID and arrived[rec.itemID] then
      rec._isBoP = nil
      local _, iLink, iQ, iIlvl, iReq, iIcon = resolveItemInfo(rec.itemID)
      if iLink and iLink ~= "" and safeStr(rec.itemLink) == "" then rec.itemLink = iLink; recChanged = true end
      if iQ and iQ ~= rec.quality then rec.quality = iQ; recChanged = true end
      if iIlvl and iIlvl > (rec.ilvl or 0) then rec.ilvl = iIlvl; rec.tier = max(rec.tier or 0, iIlvl); recChanged = true end
      if iReq and iReq > (rec.reqLevel or 0) then rec.reqLevel = iReq; rec.tier = max(rec.tier or 0, iReq); recChanged = true end
      if iIcon and (not rec.icon or rec.icon == COOK.ICON or rec.icon == x.QUESTION_ICON) then rec.icon = iIcon; recChanged = true end
    end
    for _, rg in ipairs(rec.reagents or {}) do
      if rg.id and arrived[rg.id] then
        local nm, ic, lk = resolveCookReagent(rg.id, nil, nil, rg.index, rg.link)
        if nm and nm ~= "" and nm ~= rg.name then rg.name = nm; recChanged = true end
        if ic and ic ~= rg.icon then rg.icon = ic; recChanged = true end
        if lk and lk ~= "" and lk ~= rg.link then rg.link = lk; recChanged = true end
      end
    end
    if recChanged then changed = true end
  end
  if not changed and type(w.hearthChips) == "table" then
    for _, chip in ipairs(w.hearthChips) do
      if chip.itemId and arrived[chip.itemId] then changed = true; w._lastCampRev = nil; break end
    end
  end
  if changed then COOK.drawWindow({ noRescan = true }) end
  return changed
end

COOK.REFRESH_DEBOUNCE = 0.04
local refreshPending = false
local refreshKind = nil
local KIND_PRIO = { bags = 1, skill = 1.5, update = 2, list = 2.5, full = 3 } -- skill: a full one if it changed, else as bags
local function refreshSoon(kind)
  local wantKind = kind or "update"
  local wNow = COOK.window
  if (wantKind == "update" or wantKind == "list") and wNow and COOK.atCooking
    and type(wNow.allRecipes) == "table" and #wNow.allRecipes > 0
    and wNow._lastScanAt and (nowTime() - wNow._lastScanAt) <= 0.12 then
    local _, sk, msk = COOK.readSkill()
    if rawCookRecipeCount() == wNow._lastRawCount
      and safeNum(sk, 0) == safeNum(wNow._lastScanSkill, 0)
      and max(1, safeNum(msk, 300)) == safeNum(wNow._lastScanMaxSkill, 300) then
      return
    end
  end
  if refreshPending then
    if (KIND_PRIO[wantKind] or 2) > (KIND_PRIO[refreshKind] or 0) then
      refreshKind = wantKind
    end
    return
  end
  refreshPending = true
  refreshKind = wantKind
  after(COOK.REFRESH_DEBOUNCE, function()
    local rk = refreshKind
    refreshPending = false
    refreshKind = nil
    if not COOK.isOpen() then return end
    local w = COOK.window
    if rk == "skill" and COOK.atCooking then
      local prof, sk, msk = COOK.readSkill()
      if prof and (sk ~= w._drawnSkill or max(1, msk) ~= w._drawnMaxSkill) then
        pcall(COOK.drawWindow)
        return
      end
    end
    if rk == "bags" or rk == "skill" then
      pcall(COOK.refreshCounts, true)
      return
    end
    local isRecentList = (rk == "list" and w and w._lastScanAt and (nowTime() - w._lastScanAt) <= 0.12)
    if (rk == "update" or isRecentList) and w and COOK.atCooking and type(w.allRecipes) == "table" and #w.allRecipes > 0 then
      local _, sk, msk = COOK.readSkill()
      if rawCookRecipeCount() == w._lastRawCount
        and safeNum(sk, 0) == safeNum(w._lastScanSkill, 0)
        and max(1, safeNum(msk, 300)) == safeNum(w._lastScanMaxSkill, 300) then
        if cookToolsChangedForSelected(w) then
          pcall(COOK.refreshCounts, true, true)
          pcall(COOK.drawWindow, { noRescan = true })
          return
        end
        pcall(COOK.refreshCounts, true)
        return
      end
    end
    if ns.btnSkin and ns.btnSkin.invalidateOpenProfSnapshot then
      ns.btnSkin.invalidateOpenProfSnapshot()
    end
    pcall(COOK.drawWindow)
  end)
end

local function onTradeSkillShow()
  if not COOK.isCookingOpen() then
    if ns.btnSkin and ns.btnSkin.professionsHeld and ns.btnSkin.professionsHeld() then return end -- K: hold active, ignore stray auto-open
    -- Not Cooking (e.g. Alchemy, Enchanting, Tailoring, First Aid): NEVER touch or hide Blizzard's frame!
    COOK.atCooking = false
    COOK.blizzardFallback = false
    if ns.btnSkin and ns.btnSkin.profSwapping and ns.btnSkin.profSwapping() then
      after(0.15, function()
        if not COOK.atCooking then
          for _, bf in ipairs(activeBlizzardFrames()) do COOK.restoreBlizzard(bf) end
          if COOK.isOpen() then
        if ns.btnSkin and ns.btnSkin.noteProfSwitchedOut then ns.btnSkin.noteProfSwitchedOut("cooking") end
        COOK.close()
      end
          COOK.placeReopenIcon()
        end
      end)
    else
      for _, bf in ipairs(activeBlizzardFrames()) do COOK.restoreBlizzard(bf) end
      if COOK.isOpen() then
        if ns.btnSkin and ns.btnSkin.noteProfSwitchedOut then ns.btnSkin.noteProfSwitchedOut("cooking") end
        COOK.close()
      end
      COOK.placeReopenIcon()
    end
    return
  end

  if isHeldOut() then return end
  COOK.atCooking = true
  COOK.blizzardFallback = ns.btnSkin.blizzardWanted()
  if COOK.window then COOK.window.filterPickedByUser = false end
  if COOK.replacesCooking() and not COOK.blizzardFallback and not inCombat() then
    local wasOpen = COOK.isOpen()
    local fromPie = ns.btnSkin.isFromPie()
    local gen = ns.btnSkin.profGen and ns.btnSkin.profGen() or 0
    enforceOverride()
    after(0, function()
      if ns.btnSkin.profGen and ns.btnSkin.profGen() ~= gen then return end
      if shouldOverride() then
        enforceOverride(true)
        local w = COOK.window
        local fresh = w and w._lastScanAt and (nowTime() - w._lastScanAt) <= 0.12
        if not COOK.isOpen() then
          COOK.open(fromPie)
        elseif wasOpen and not fresh then
          COOK.drawWindow()
        end
      end
    end)
    after(0.05, function()
      if ns.btnSkin.profGen and ns.btnSkin.profGen() ~= gen then return end
      enforceOverride(true)
    end)
    after(0.40, function()
      if ns.btnSkin.profGen and ns.btnSkin.profGen() ~= gen then return end
      enforceOverride(true)
    end)
  else
    COOK.placeReopenIcon()
  end
end

local function onTradeSkillClose()
  COOK.atCooking = false
  COOK.blizzardFallback = false
  if ns.btnSkin and ns.btnSkin.profSwapping and ns.btnSkin.profSwapping() then
    after(0.15, function()
      if not COOK.atCooking then
        for _, bf in ipairs(activeBlizzardFrames()) do COOK.restoreBlizzard(bf) end
        if COOK.isOpen() then
        if ns.btnSkin and ns.btnSkin.noteProfSwitchedOut then ns.btnSkin.noteProfSwitchedOut("cooking") end
        COOK.close()
      end
        COOK.placeReopenIcon()
      end
    end)
  else
    for _, bf in ipairs(activeBlizzardFrames()) do COOK.restoreBlizzard(bf) end
    if COOK.isOpen() and not (ns.btnSkin and ns.btnSkin.professionsHeldKeep and ns.btnSkin.professionsHeldKeep() == "cooking") then
      if ns.btnSkin and ns.btnSkin.noteProfSwitchedOut then ns.btnSkin.noteProfSwitchedOut("cooking") end
      COOK.close()
    end
    COOK.placeReopenIcon()
  end
end

-- The dish a cast of yours makes, and how long it takes; nil for any other spell (a Blink with the window open). By the
-- spell's id, or its name (a recipe's spell is named as its dish); the cast bar's name only when the event says neither.
local function matchCookingCast(spellArg)
  if not COOK.isOpen() then return nil end
  local w = COOK.window
  if not w then return nil end
  local castName, _, _, startMS, endMS = try(UnitCastingInfo, "player")
  castName = safeStr(castName)
  if isSecret(spellArg) then spellArg = nil end
  local sid = tonumber(spellArg)
  if sid then
    castName = safeStr(type(C_Spell) == "table" and try(C_Spell.GetSpellName, sid) or nil)
    if castName == "" then castName = safeStr((try(GetSpellInfo, sid))) end
  elseif safeStr(spellArg) ~= "" then
    castName = spellArg
  end
  local lowCast = strlower(castName)
  local matched
  for _, rec in ipairs(w.allRecipes or {}) do
    if (sid and rec.recipeID == sid) or (lowCast ~= "" and strlower(rec.name or "") == lowCast) then matched = rec break end
  end
  if not matched then return nil end
  local dur = 2.0
  if startMS and endMS and not isSecret(startMS) and not isSecret(endMS) and endMS > startMS then
    dur = (endMS - startMS) / 1000.0
  end
  return matched, dur
end

local evFrame = CreateFrame and CreateFrame("Frame") or nil
if evFrame then
  for _, ev in ipairs({
    "PLAYER_LOGIN", "ADDON_LOADED",
    "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_CLOSE",
    -- a skill-up: Forever says so with these, and not always TRADE_SKILL_UPDATE
    "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "NEW_RECIPE_LEARNED",
    "BAG_UPDATE_DELAYED",
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED",
    "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
  }) do
    pcall(evFrame.RegisterEvent, evFrame, ev)
  end
  evFrame:SetScript("OnEvent", function(_, event, arg1, _, arg3)
    pcall(function()
      if event == "PLAYER_LOGIN" then
        for _, bf in ipairs(activeBlizzardFrames()) do watchBlizzardFrame(bf) end
      elseif event == "ADDON_LOADED" then
        if arg1 == "Blizzard_TradeSkillUI" or arg1 == "Blizzard_Professions" then
          for _, bf in ipairs(activeBlizzardFrames()) do watchBlizzardFrame(bf) end
          enforceOverride(true)
        end
      elseif event == "TRADE_SKILL_SHOW" then
        onTradeSkillShow()
      elseif event == "NEW_RECIPE_LEARNED" then
        if COOK.window then COOK.window._forceFullRefresh = true end
        if COOK.isOpen() and COOK.atCooking then refreshSoon("full") end
      elseif event == "SKILL_LINES_CHANGED" or event == "CHAT_MSG_SKILL" then
        if COOK.isOpen() then refreshSoon("skill") end
      elseif event == "TRADE_SKILL_UPDATE" or event == "TRADE_SKILL_LIST_UPDATE" or event == "TRADE_SKILL_DATA_SOURCE_CHANGED" then
        local tradeFrameShown = (type(ProfessionsFrame) == "table" and try(ProfessionsFrame.IsShown, ProfessionsFrame) == true)
          or (type(TradeSkillFrame) == "table" and try(TradeSkillFrame.IsShown, TradeSkillFrame) == true)
        if COOK.currentProfession() and COOK.isCookingOpen() ~= COOK.atCooking and tradeFrameShown then
          onTradeSkillShow() -- another profession in the game's window, or data arrived after TRADE_SKILL_SHOW
        elseif COOK.isCookingOpen() then
          COOK.atCooking = true
          if shouldOverride() then enforceOverride(true) end
          if COOK.isOpen() then refreshSoon((event == "TRADE_SKILL_LIST_UPDATE" or event == "TRADE_SKILL_DATA_SOURCE_CHANGED") and "list" or nil) end
        end
      elseif event == "TRADE_SKILL_CLOSE" then
        onTradeSkillClose()
      elseif event == "BAG_UPDATE_DELAYED" then
        if COOK.isOpen() then
          refreshSoon("bags")
        end
      elseif event == "UNIT_SPELLCAST_START" then
        if not isSecret(arg1) and arg1 == "player" and COOK.isOpen() then
          local rec, dur = matchCookingCast(arg3)
          if rec then
            local w = COOK.window
            if w and w.batch and w.batch.active then
              w.batch.castDur = dur
              w.batch.castEnd = nowTime() + dur
            end
            COOK.startCookAnim(rec.name, dur)
          end
        end
      elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if not isSecret(arg1) and arg1 == "player" and COOK.isOpen() then
          local rec = matchCookingCast(arg3)
          -- a cast the game won't name, after Cook was pressed: that dish
          local dishName = (rec and rec.name) or ((arg3 == nil or isSecret(arg3)) and COOK.anim.pendingName or nil)
          if dishName and dishName ~= "" then
            local isCampSpell = isCampfireRecipe(dishName) and not isCampfireKit(dishName)
            if not isCampSpell then
              COOK.sessionCooked = (COOK.sessionCooked or 0) + 1
            end
            local w = COOK.window
            if w and w.batch and w.batch.active then
              w.batch.done = min(w.batch.total, (w.batch.done or 0) + 1)
              w.batch.castEnd = nil
              if w.batch.done >= w.batch.total then
                w.batch = nil
                w._lastBatchText = nil
              end
            end
            updateSessionPill()
            COOK.playCraftedAnim(dishName, rec and rec.quality or 1)
            COOK.anim.pendingName = nil
            refreshSoon("skill")
          end
        end
      elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED" then
        if not isSecret(arg1) and arg1 == "player" then
          local w = COOK.window
          if w and (event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED") then
            w.batch = nil
            w._lastBatchText = nil
          end
          if COOK.anim.cooking then
            COOK.stopCookAnim()
          elseif w and (event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED") then
            updateCastStatus(w)
          end
        end
      elseif event == "PLAYER_REGEN_DISABLED" then
        if COOK.window then
          if COOK.window.campfireBtn then try(COOK.window.campfireBtn.SetAlpha, COOK.window.campfireBtn, 0.55) end
          if COOK.window.startFireBtn then try(COOK.window.startFireBtn.SetAlpha, COOK.window.startFireBtn, 0.55) end
          if ns.btnSkin and ns.btnSkin.syncSecureOverlays and COOK.window.frame then
            ns.btnSkin.syncSecureOverlays(COOK.window.frame)
          end
        end
      elseif event == "PLAYER_REGEN_ENABLED" then
        if COOK.window then
          if COOK.window.campfireBtn then try(COOK.window.campfireBtn.SetAlpha, COOK.window.campfireBtn, 1) end
          if COOK.window.startFireBtn then try(COOK.window.startFireBtn.SetAlpha, COOK.window.startFireBtn, 1) end
        end
        if COOK.isOpen() then
          updateCampfireButton(true)
          if COOK.window and COOK.window.openCookBtn then
            try(COOK.window.openCookBtn.SetAttribute, COOK.window.openCookBtn, "type", "macro")
            try(COOK.window.openCookBtn.SetAttribute, COOK.window.openCookBtn, "macrotext", "/cast Cooking")
          end
          if ns.btnSkin and ns.btnSkin.syncSecureOverlays and COOK.window then
            ns.btnSkin.syncSecureOverlays(COOK.window.frame)
          end
        end
        if not COOK.atCooking then
          for _, bf in ipairs(activeBlizzardFrames()) do
            if COOK.isHidden(bf) then COOK.restoreBlizzard(bf) end
          end
        end
      elseif event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
        if COOK.isOpen() then
          COOK.drawWindow({ noRescan = true })
          if COOK.window and COOK.window.frame and not inCombat() and ns.btnSkin and ns.btnSkin.syncSecureOverlays then
            ns.btnSkin.syncSecureOverlays(COOK.window.frame)
          end
        end
      end
    end)
  end)
  ns.btnSkin.onRecipeAsk(function()
    if COOK.isOpen() then COOK.drawWindow({ noRescan = true }) end
  end)
  if ns.btnSkin and ns.btnSkin.onItemInfo then
    ns.btnSkin.onItemInfo("cookingUI", function(arrived)
      if COOK.isOpen() then COOK.patchArrivedItems(arrived) end
    end)
  end
  for _, bf in ipairs(activeBlizzardFrames()) do watchBlizzardFrame(bf) end
end
