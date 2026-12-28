-- FantasyForce WoW Forever Subtlety Rogue Combat Juice v5 ("Lethal Shadowcraft & Velvet Steel"):
-- Modular Rogue profile plugging into CombatJuice.lua's shared click-through HUD, texture/word pools,
-- and 125-LED Odyssey G9 HyperHDR compositor. Plain Lua 5.1, zero Blizzard frame taint, strict WoW 12.0
-- issecretvalue / canaccessvalue / canaccesstable boundary guards, zero CLEU / UNIT_COMBAT, 0.00 ms settled idle.

local _, ns = ...
if type(ns) ~= "table" then ns = {} end

local CJ = ns.combatJuice
if not CJ or not CJ.core then return end
local CORE = CJ.core

local pcall, type, pairs, ipairs, tostring, tonumber = pcall, type, pairs, ipairs, tostring, tonumber
local sin, cos, abs, floor, max, min, pi, exp = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi, math.exp
local format = string.format

local R = {}
CJ.profiles = CJ.profiles or {}
CJ.profiles.ROGUE = R
ns.combatJuiceRogue = R

-- ------------------------------------------------------------------ 12.0 Conservative Secret-Value Adapter --
local SAFE = {}

function SAFE.isRestrictedBuild()
  if type(ns.isRestrictedBuild) == "function" then
    local ok, r = pcall(ns.isRestrictedBuild)
    return ok and r and true or false
  end
  return type(issecretvalue) == "function" or type(canaccessvalue) == "function"
end

function SAFE.public(v)
  local hasGuard = false
  if type(ns.secret) == "function" then
    hasGuard = true
    local ok, s = pcall(ns.secret, v)
    if not ok or s then return false end
  end
  if type(issecretvalue) == "function" then
    hasGuard = true
    local ok, s = pcall(issecretvalue, v)
    if not ok or s then return false end
  end
  if type(canaccessvalue) == "function" then
    hasGuard = true
    local ok, allowed = pcall(canaccessvalue, v)
    if not ok or not allowed then return false end
  end
  if not hasGuard and SAFE.isRestrictedBuild() then return false end
  return true
end

function SAFE.publicTable(t)
  if not SAFE.public(t) or type(t) ~= "table" then return false end
  if type(canaccesstable) == "function" then
    local ok, allowed = pcall(canaccesstable, t)
    if not ok or not allowed then return false end
  end
  return true
end

function SAFE.num(v)
  if not SAFE.public(v) then return nil end
  if type(v) ~= "number" or v ~= v or abs(v) == math.huge then return nil end
  return v
end

function SAFE.str(v)
  if not SAFE.public(v) then return nil end
  if type(v) ~= "string" then return nil end
  return v
end

function SAFE.bool(v)
  if not SAFE.public(v) then return nil end
  if type(v) ~= "boolean" then return nil end
  return v
end

function SAFE.readNumber(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if not ok then return nil end
  return SAFE.num(v)
end

function SAFE.readString(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if not ok then return nil end
  return SAFE.str(v)
end

function SAFE.readBool(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if not ok then return nil end
  return SAFE.bool(v)
end

R.SAFE = SAFE

-- ------------------------------------------------------------------ Approved Asset Ledgers (22 TGAs + 49 OGGs) --
R.TGA_MANIFEST = {
  "JuiceRogueAsh.tga",
  "JuiceRogueBreak.tga",
  "JuiceRogueCoin.tga",
  "JuiceRogueCpPip.tga",
  "JuiceRogueEnergyBarA_Fill.tga",
  "JuiceRogueEnergyBarA_Frame.tga",
  "JuiceRogueFang.tga",
  "JuiceRogueGemBoot.tga",
  "JuiceRogueGemGarrote.tga",
  "JuiceRogueGemHemo.tga",
  "JuiceRogueGemRupture.tga",
  "JuiceRogueGemSlice.tga",
  "JuiceRogueGemVenom.tga",
  "JuiceRogueInk.tga",
  "JuiceRogueKnife.tga",
  "JuiceRogueSeal.tga",
  "JuiceRogueSlash.tga",
  "JuiceRogueStreak.tga",
  "JuiceRogueThread.tga",
  "JuiceRogueVeil.tga",
  "JuiceRogueWingL.tga",
  "JuiceRogueWingR.tga",
}

R.SOUNDS = {
  shank      = { "JuiceRogueShank1.ogg", "JuiceRogueShank2.ogg", "JuiceRogueShank3.ogg" },
  boot       = { "JuiceRogueBoot1.ogg", "JuiceRogueBoot2.ogg", "JuiceRogueBoot3.ogg" },
  cap        = { "JuiceRogueCap1.ogg", "JuiceRogueCap2.ogg" },
  ambush     = { "JuiceRogueAmbush1.ogg", "JuiceRogueAmbush2.ogg" },
  garrote    = { "JuiceRogueGarrote1.ogg", "JuiceRogueGarrote2.ogg" },
  mark       = { "JuiceRogueMark1.ogg", "JuiceRogueMark2.ogg" },
  execute    = { "JuiceRogueExecute1.ogg", "JuiceRogueExecute2.ogg", "JuiceRogueExecute3.ogg" },
  vanish     = { "JuiceRogueVanish.ogg" },
  ["break"]  = { "JuiceRogueBreak.ogg" },
  step       = { "JuiceRogueStep1.ogg", "JuiceRogueStep2.ogg" },
  slice      = { "JuiceRogueSlice1.ogg", "JuiceRogueSlice2.ogg" },
  stitch     = { "JuiceRogueStitch1.ogg", "JuiceRogueStitch2.ogg" },
  warn       = { "JuiceRogueWarn1.ogg", "JuiceRogueWarn2.ogg" },
  reset      = { "JuiceRogueReset.ogg" },
  guard      = { "JuiceRogueGuard1.ogg", "JuiceRogueGuard2.ogg" },
  harvest    = { "JuiceRogueHarvest.ogg" },
  drive      = { "JuiceRogueDrive.ogg" },
  parry      = { "JuiceRogueParry1.ogg", "JuiceRogueParry2.ogg" },
  draw       = { "JuiceRogueDraw1.ogg", "JuiceRogueDraw2.ogg" },
  steel      = { "JuiceRogueSteel1.ogg", "JuiceRogueSteel2.ogg", "JuiceRogueSteel3.ogg", "JuiceRogueSteel4.ogg" },
  hemo       = { "JuiceRogueHemo1.ogg", "JuiceRogueHemo2.ogg", "JuiceRogueHemo3.ogg", "JuiceRogueHemo4.ogg" },
  pickpocket = { "JuiceRoguePickPocket1.ogg", "JuiceRoguePickPocket2.ogg" },
  poison     = { "JuiceRoguePoison1.ogg", "JuiceRoguePoison2.ogg" },
  cheapshot  = { "JuiceRogueCheapShot.ogg" },
}

local SOUND_BAG = { bags = {}, last = {}, rng = 42421 }

local function nextRand()
  SOUND_BAG.rng = (SOUND_BAG.rng * 1103515245 + 12345) % 2147483648
  return SOUND_BAG.rng / 2147483648
end

function R.playCue(cueKey)
  local cfg = CJ.config()
  if not cfg.enabled or not cfg.audio or not CORE.sfxEnabled() then return nil end
  local list = R.SOUNDS[cueKey]
  if not list or #list == 0 then return nil end
  local idx = 1
  local n = #list
  if n == 2 then
    idx = (SOUND_BAG.last[cueKey] == 1) and 2 or 1
  elseif n >= 3 then
    local bag = SOUND_BAG.bags[cueKey]
    if not bag or #bag == 0 then
      bag = {}
      for i = 1, n do bag[i] = i end
      for i = n, 2, -1 do
        local j = floor(nextRand() * i) + 1
        bag[i], bag[j] = bag[j], bag[i]
      end
      if bag[#bag] == SOUND_BAG.last[cueKey] and n > 1 then
        bag[#bag], bag[1] = bag[1], bag[#bag]
      end
      SOUND_BAG.bags[cueKey] = bag
    end
    idx = table.remove(bag)
  end
  SOUND_BAG.last[cueKey] = idx
  local path = CORE.MEDIA .. list[idx]
  CORE.try(PlaySoundFile, path, "SFX")
  return path
end

-- ------------------------------------------------------------------ Exact Visual Geometry & Motion Constants --
local GEO = {
  WING_W = 122,
  WING_H = 268,
  -- Exact left_blade_cp_pips_256x512 from rogue_r2_slim_anchors.json converted to WoW +Y UP:
  -- dx = (x_blade_mid / 256 - 0.5) * 122, dy = (0.5 - y_px / 512) * 268
  CP_SLOTS = {
    { dx = (122.0 / 256 - 0.5) * 122, dy = (0.5 - 400 / 512) * 268, scale = 0.94, rot =  29 * pi / 180 },
    { dx = ( 85.5 / 256 - 0.5) * 122, dy = (0.5 - 328 / 512) * 268, scale = 1.02, rot =  19 * pi / 180 },
    { dx = ( 65.0 / 256 - 0.5) * 122, dy = (0.5 - 256 / 512) * 268, scale = 1.08, rot =   0 },
    { dx = ( 86.0 / 256 - 0.5) * 122, dy = (0.5 - 184 / 512) * 268, scale = 1.02, rot = -17 * pi / 180 },
    { dx = (124.5 / 256 - 0.5) * 122, dy = (0.5 - 112 / 512) * 268, scale = 0.97, rot = -26 * pi / 180 },
  },
  -- Exact right_blade_overhang_gems_256x512 converted to WoW +Y UP:
  GEM_SLOTS = {
    { tex = "JuiceRogueGemBoot",    dx = (169 / 256 - 0.5) * 122, dy = (0.5 - 108 / 512) * 268, w = 37, h = 27, r = 186/255, g = 251/255, b = 249/255 },
    { tex = "JuiceRogueGemGarrote", dx = (210 / 256 - 0.5) * 122, dy = (0.5 - 182 / 512) * 268, w = 30, h = 26, r = 255/255, g = 196/255, b = 209/255 },
    { tex = "JuiceRogueGemRupture", dx = (245 / 256 - 0.5) * 122, dy = (0.5 - 256 / 512) * 268, w = 29, h = 26, r = 255/255, g = 188/255, b = 165/255 },
    { tex = "JuiceRogueGemHemo",    dx = (218 / 256 - 0.5) * 122, dy = (0.5 - 330 / 512) * 268, w = 28, h = 27, r = 232/255, g = 199/255, b = 255/255 },
    { tex = "JuiceRogueGemVenom",   dx = (161 / 256 - 0.5) * 122, dy = (0.5 - 404 / 512) * 268, w = 26, h = 26, r =  99/255, g = 246/255, b = 175/255 },
  },
  -- 10-plume organic perimeter JuiceRogueVeil anchors matching play.py edge_map (normalized x,y PIL -> WoW)
  VEIL_PLUMES = {
    { x =  0.04,  y =  0.00,  sx = 0.39, sy = 0.47, ph =  0, ang =  43, str = 0.88 },
    { x =  0.36,  y = -0.08,  sx = 0.43, sy = 0.32, ph =  4, ang = 160, str = 0.46 },
    { x =  0.76,  y = -0.10,  sx = 0.51, sy = 0.36, ph =  8, ang =   4, str = 0.55 },
    { x =  0.989, y =  0.047, sx = 0.30, sy = 0.38, ph =  3, ang = -42, str = 0.97 },
    { x =  1.046, y =  0.42,  sx = 0.27, sy = 0.67, ph = 12, ang = 103, str = 0.58 },
    { x =  0.992, y =  0.89,  sx = 0.34, sy = 0.57, ph =  7, ang =  63, str = 0.93 },
    { x =  0.665, y =  1.09,  sx = 0.48, sy = 0.39, ph = 15, ang = 176, str = 0.63 },
    { x =  0.229, y =  1.084, sx = 0.52, sy = 0.39, ph = 10, ang = 181, str = 0.71 },
    { x = -0.012, y =  0.97,  sx = 0.26, sy = 0.58, ph =  6, ang = 133, str = 1.00 },
    { x = -0.044, y =  0.51,  sx = 0.27, sy = 0.67, ph =  2, ang =  84, str = 0.60 },
  },
  -- Exact 22-coin Pick Pocket fountain (strictly outer flanks |x| >= 236, WoW +Y up!)
  COINS = {
    { -262,  112, -52, 195, 510, 26, 0.00, 1.18, 12.5, 0 },
    { -286,   72, -68, 225, 540, 24, 0.02, 1.24, 10.2, 1 },
    { -256,   38, -46, 175, 490, 28, 0.01, 1.12, 14.0, 2 },
    { -318,   96, -82, 240, 560, 22, 0.04, 1.26,  8.8, 3 },
    { -274,  -12, -58, 160, 480, 25, 0.03, 1.15, 11.4, 1 },
    { -342,   44, -74, 205, 520, 21, 0.06, 1.28, 13.6, 0 },
    { -258,  -64, -50, 142, 460, 23, 0.05, 1.10,  9.5, 2 },
    { -306,  -38, -64, 185, 500, 27, 0.07, 1.22, 14.8, 3 },
    { -368,   10, -60, 190, 530, 20, 0.09, 1.24, 10.8, 0 },
    { -288, -102, -55, 130, 440, 22, 0.08, 1.06, 12.0, 1 },
    { -336,  -78, -70, 155, 470, 24, 0.11, 1.18,  8.4, 2 },
    {  264,  118,  54, 205, 520, 27, 0.00, 1.20, 13.2, 1 },
    {  290,   78,  72, 232, 550, 24, 0.02, 1.26,  9.4, 2 },
    {  258,   42,  48, 180, 495, 28, 0.01, 1.14, 14.6, 3 },
    {  322,  104,  84, 245, 565, 22, 0.04, 1.28,  8.2, 0 },
    {  276,   -8,  60, 168, 485, 26, 0.03, 1.16, 11.8, 2 },
    {  346,   48,  76, 210, 525, 21, 0.06, 1.28, 13.9, 1 },
    {  260,  -58,  52, 148, 465, 24, 0.05, 1.12, 10.1, 3 },
    {  310,  -32,  66, 190, 505, 26, 0.07, 1.24, 15.0, 0 },
    {  372,   14,  62, 195, 535, 20, 0.09, 1.25, 11.0, 2 },
    {  292,  -98,  58, 135, 445, 23, 0.08, 1.08, 12.6, 3 },
    {  340,  -72,  72, 160, 475, 25, 0.11, 1.20,  8.9, 1 },
  },
  -- HyperHDR Palette (brief sRGB targets)
  COL = {
    I = { 0x38/255, 0x32/255, 0x69/255 }, -- Midnight Indigo
    V = { 0x69/255, 0x45/255, 0xA2/255 }, -- Spectral Violet
    S = { 0xD9/255, 0xF2/255, 0xFF/255 }, -- Moon Steel
    B = { 0xDF/255, 0xDD/255, 0xCF/255 }, -- Pale Bone
    T = { 0x72/255, 0xBA/255, 0xBF/255 }, -- Corpse Light Teal
    R = { 0xD0/255, 0x25/255, 0x46/255 }, -- Arterial Ruby
    A = { 0xEE/255, 0xA4/255, 0x67/255 }, -- Warning Amber
    J = { 0x43/255, 0x97/255, 0x80/255 }, -- Restrained Jade
  },
}
R.GEO = GEO

-- ------------------------------------------------------------------ Forever Rogue Spell Catalog --
local SPELLS = {
  BY_ID = {
    [1329283] = "Shank",         -- Rank 1 (Lv 24, +15 gross / +10 net E)
    [1329549] = "Shank",         -- Rank 2 (Lv 44, +25 gross / +20 net E)
    [1329285] = "Boot Knife",    -- Triggered proc (+2 CP, -10E finisher, 10s)
    [1329286] = "Boot Knife",    -- Talent row 6 (5 ranks)
    [1316709] = "Death Mark",    -- Rank 1
    [1325756] = "Death Mark",    -- Rank 2
    [1325757] = "Death Mark",    -- Rank 3
    [1325758] = "Death Mark",    -- Rank 4
    [16511]   = "Hemorrhage",
    [17347]   = "Hemorrhage", [17348] = "Hemorrhage", [26864] = "Hemorrhage",
    [703]     = "Garrote", [8631] = "Garrote", [8632] = "Garrote", [8633] = "Garrote", [11289] = "Garrote", [11290] = "Garrote",
    [1943]    = "Rupture", [8639] = "Rupture", [8640] = "Rupture", [11273] = "Rupture", [11274] = "Rupture", [11275] = "Rupture",
    [5171]    = "Slice and Dice", [6774] = "Slice and Dice",
    [2098]    = "Eviscerate", [6760] = "Eviscerate", [6761] = "Eviscerate", [6762] = "Eviscerate",
    [8623]    = "Eviscerate", [8624] = "Eviscerate", [11299] = "Eviscerate", [11300] = "Eviscerate", [31016] = "Eviscerate",
    [8676]    = "Ambush", [8724] = "Ambush", [8725] = "Ambush", [11267] = "Ambush", [11268] = "Ambush", [11269] = "Ambush",
    [53]      = "Backstab", [2589] = "Backstab", [2590] = "Backstab", [2591] = "Backstab",
    [8721]    = "Backstab", [11279] = "Backstab", [11280] = "Backstab", [11281] = "Backstab", [25300] = "Backstab",
    [1752]    = "Sinister Strike", [1757] = "Sinister Strike", [1758] = "Sinister Strike", [1759] = "Sinister Strike",
    [1760]    = "Sinister Strike", [8621] = "Sinister Strike", [11293] = "Sinister Strike", [11294] = "Sinister Strike",
    [1833]    = "Cheap Shot",
    [408]     = "Kidney Shot", [8643] = "Kidney Shot",
    [14278]   = "Ghostly Strike", [1329326] = "Ghostly Strike",
    [14183]   = "Premeditation",
    [14185]   = "Preparation",
    [1784]    = "Stealth", [1785] = "Stealth", [1786] = "Stealth", [1787] = "Stealth",
    [1856]    = "Vanish", [1857] = "Vanish",
    [2983]    = "Sprint", [8696] = "Sprint", [11305] = "Sprint",
    [5277]    = "Evasion",
    [1766]    = "Kick", [1767] = "Kick", [1768] = "Kick", [1769] = "Kick",
    [1776]    = "Gouge", [1777] = "Gouge", [8629] = "Gouge", [11285] = "Gouge", [11286] = "Gouge",
    [2094]    = "Blind",
    [6770]    = "Sap", [2070] = "Sap", [11297] = "Sap",
    [1966]    = "Feint", [6768] = "Feint", [8637] = "Feint", [11303] = "Feint", [25302] = "Feint",
    [921]     = "Pick Pocket",
    [8647]    = "Expose Armor", [8649] = "Expose Armor", [8650] = "Expose Armor", [11197] = "Expose Armor", [11198] = "Expose Armor",
    [14177]   = "Cold Blood",
    [400029]  = "Shadowstep",
    [7744]    = "Will of the Forsaken",
    [20577]   = "Cannibalize", [20578] = "Cannibalize",
    [1260189] = "Touch of the Grave",
    [26297]   = "Berserking", [20554] = "Berserking", [26635] = "Berserking",
    [20572]   = "Blood Fury", [33697] = "Blood Fury",
    [20580]   = "Shadowmeld",
    [20594]   = "Stoneform",
    [20589]   = "Escape Artist",
    [2818]    = "Deadly Poison", [2819] = "Deadly Poison", [11353] = "Deadly Poison", [11354] = "Deadly Poison", [25349] = "Deadly Poison",
    [8680]    = "Instant Poison", [8685] = "Instant Poison", [8689] = "Instant Poison", [11335] = "Instant Poison", [11336] = "Instant Poison", [11337] = "Instant Poison",
    [13218]   = "Wound Poison", [13222] = "Wound Poison", [13223] = "Wound Poison", [13224] = "Wound Poison",
    [3409]    = "Crippling Poison", [11201] = "Crippling Poison",
  },
  FINISHER = {
    ["Eviscerate"] = true, ["Rupture"] = true, ["Slice and Dice"] = true,
    ["Death Mark"] = true, ["Expose Armor"] = true, ["Kidney Shot"] = true,
  },
  SHANK_IDS = { [1329283] = 1, [1329549] = 2 },
  SLICE_BASE = { [1] = 9, [2] = 12, [3] = 15, [4] = 18, [5] = 21 },
  RUPTURE_BASE = { [1] = 8, [2] = 10, [3] = 12, [4] = 14, [5] = 16 },
  CANONICAL_LOWER = {},
}

for _, name in pairs(SPELLS.BY_ID) do
  SPELLS.CANONICAL_LOWER[name:lower()] = name
end
R.SPELLS = SPELLS

local function resolveRogueSpell(spellId, fallbackName)
  if spellId ~= nil then
    local nid = SAFE.num(spellId)
    if nid and SPELLS.BY_ID[nid] then return SPELLS.BY_ID[nid], nid end
    if nid then
      if C_Spell and type(C_Spell.GetSpellName) == "function" then
        local sn = SAFE.readString(C_Spell.GetSpellName, nid)
        if sn and SPELLS.CANONICAL_LOWER[sn:lower()] then return SPELLS.CANONICAL_LOWER[sn:lower()], nid end
      end
      local sn = SAFE.readString(GetSpellInfo, nid)
      if sn and SPELLS.CANONICAL_LOWER[sn:lower()] then return SPELLS.CANONICAL_LOWER[sn:lower()], nid end
    end
    local s = SAFE.str(spellId)
    if s and SPELLS.CANONICAL_LOWER[s:lower()] then return SPELLS.CANONICAL_LOWER[s:lower()], nil end
  end
  local fb = SAFE.str(fallbackName)
  if fb and SPELLS.CANONICAL_LOWER[fb:lower()] then return SPELLS.CANONICAL_LOWER[fb:lower()], nil end
  return nil, nil
end

-- ------------------------------------------------------------------ Rogue State & Capabilities --
local function newRogueState()
  return {
    clock = 0,
    -- Capabilities (learned, never assumed)
    level = 60,
    raceToken = "Scourge",
    preset = "learned", -- "learned" | "26" | "60"
    hasShankR1 = false,
    hasShankR2 = false,
    bootKnifeRank = 0,
    hasHemo = false,
    hasDeathMark = false,
    hasPrep = false,
    hasGhostly = false,
    hasPremed = false,
    hasShadowstep = false,
    impSliceRank = 0,
    bloodSplatter = false,
    -- Live resources & target epoch
    targetEpoch = 1,
    targetGuid = nil,
    targetName = nil,
    energy = 100,
    energyMax = 100,
    energyClean = false,
    energyFrac = 1.0,
    nearCap = false,
    capped = false,
    cp = 0,
    cpClean = false,
    cpHoldUntil = 0,
    stealthed = false,
    stealthVis = 0,
    inCombat = false,
    -- Player buffs
    sliceEnd = 0,
    sliceObserved = false,
    sliceWarned = false,
    bootEnd = 0,
    bootObserved = false,
    bootHeldVis = 0,
    ghostlyEnd = 0,
    premedEnd = 0,
    coldBlood = false,
    evasionEnd = 0,
    sprintEnd = 0,
    poised = false,
    poisonCoat = false,
    racialEnd = 0,
    racialKind = nil,
    channelActive = false,
    channelKind = nil,
    channelEnd = 0,
    -- Target debuffs (strictly bound to targetEpoch!)
    garroteEnd = 0,
    garroteObserved = false,
    garroteWarned = false,
    ruptureEnd = 0,
    ruptureObserved = false,
    ruptureWarned = false,
    hemoEnd = 0,
    hemoObserved = false,
    markEnd = 0,
    markObserved = false,
    deadlyStacks = 0,
    deadlyEnd = 0,
    woundEnd = 0,
    cripplingEnd = 0,
    -- Cast sent/succeeded tracking & dedup
    sentRing = {},
    lastCommitGuid = nil,
    lastCommitSpell = nil,
    lastCommitTime = 0,
    -- Transient visual pulses (elapsed timers in seconds; < 0 means inactive)
    exitStealthAge = -1,
    hitAge = -1,
    hitSides = 1, -- 1=right, -1=left, 2=both
    hitTwoSided = false,
    vanishAge = -1,
    eviscAge = -1,
    shankR1Age = -1,
    bootSnapAge = -1,
    energyRetAge = -1,
    discountFoldAge = -1,
    backstabAge = -1,
    cheapshotAge = -1,
    kickAge = -1,
    sliceFlashAge = -1,
    garroteFlashAge = -1,
    ruptureFlashAge = -1,
    hemoFlashAge = -1,
    deadlyPopAge = -1,
    markSnapAge = -1,
    instantSplashAge = -1,
    willAge = -1,
    prepAge = -1,
    stepAge = -1,
    coinRainAge = -1,
    cpPopIdx = -1,
    cpPopAge = -1,
    -- HyperHDR transient impulse
    hImpAge = -1,
    hImpDur = 0.40,
    hImpCenter = 0,
    hImpColL = nil,
    hImpColR = nil,
    hImpCenterCol = nil,
    hImpStrength = 0,
    -- Audition / preview expiration
    auditionEnd = 0,
    auditionMode = false,
    hudAlpha = 1,
    settled = true,
  }
end

local st = newRogueState()
R.state = st

-- ------------------------------------------------------------------ Events (ZERO CLEU, ZERO UNIT_COMBAT!) --
R.EVENTS = {
  "PLAYER_ENTERING_WORLD",
  "PLAYER_REGEN_DISABLED",
  "PLAYER_REGEN_ENABLED",
  "PLAYER_TARGET_CHANGED",
  "UPDATE_STEALTH",
  "UNIT_POWER_UPDATE",
  "UNIT_MAXPOWER",
  "UNIT_POWER_FREQUENT",
  "UNIT_AURA",
  "UNIT_SPELLCAST_SENT",
  "UNIT_SPELLCAST_SUCCEEDED",
  "UNIT_SPELLCAST_INTERRUPTED",
  "UNIT_SPELLCAST_STOP",
  "UNIT_SPELLCAST_FAILED",
  "UNIT_SPELLCAST_CHANNEL_START",
  "UNIT_SPELLCAST_CHANNEL_UPDATE",
  "UNIT_SPELLCAST_CHANNEL_STOP",
  "SPELL_UPDATE_COOLDOWN",
  "SPELLS_CHANGED",
  "CHARACTER_POINTS_CHANGED",
  "PLAYER_LEVEL_UP",
}

-- ------------------------------------------------------------------ Capability & Preset Helpers --
local function isSpellKnown(id, name)
  if type(IsPlayerSpell) == "function" then
    local ok, res = pcall(IsPlayerSpell, id)
    if ok and SAFE.bool(res) == true then return true end
  end
  if name and type(GetSpellInfo) == "function" then
    local sn = SAFE.readString(GetSpellInfo, name)
    if sn ~= nil then return true end
  end
  return false
end

function R.refreshCapabilities()
  local lvl = SAFE.readNumber(UnitLevel, "player")
  if lvl and lvl > 0 then st.level = lvl end
  if type(UnitRace) == "function" then
    local ok, _, token = pcall(UnitRace, "player")
    if ok and SAFE.str(token) then st.raceToken = SAFE.str(token) end
  end

  if st.preset == "26" then
    st.hasShankR1 = true
    st.hasShankR2 = false
    st.bootKnifeRank = 0
    st.hasHemo = false
    st.hasDeathMark = false
    st.hasPrep = false
    st.hasGhostly = false
    st.hasPremed = false
    st.hasShadowstep = false
    st.impSliceRank = 0
    st.bloodSplatter = false
    return
  elseif st.preset == "60" then
    st.hasShankR1 = true
    st.hasShankR2 = true
    st.bootKnifeRank = 5
    st.hasHemo = true
    st.hasDeathMark = true
    st.hasPrep = true
    st.hasGhostly = true
    st.hasPremed = true
    st.hasShadowstep = false -- demo only unless proven learned
    st.impSliceRank = 3
    st.bloodSplatter = true
    return
  end

  -- Learned inspection (never assume untrained talents/ranks)
  st.hasShankR2 = isSpellKnown(1329549)
  st.hasShankR1 = st.hasShankR2 or isSpellKnown(1329283)
  st.hasHemo = isSpellKnown(16511, "Hemorrhage")
  st.hasDeathMark = isSpellKnown(1316709) or isSpellKnown(1325756) or isSpellKnown(1325757) or isSpellKnown(1325758)
  st.hasPrep = isSpellKnown(14185, "Preparation")
  st.hasGhostly = isSpellKnown(14278, "Ghostly Strike")
  st.hasPremed = isSpellKnown(14183, "Premeditation")
  st.hasShadowstep = isSpellKnown(400029)

  -- Scan GetTalentInfo if available for Boot Knife rank / Improved Slice and Dice / Blood Splatter
  local bkRank, isdRank, bsRank = 0, 0, 0
  if type(GetTalentInfo) == "function" then
    for tab = 1, 3 do
      for idx = 1, 25 do
        local ok, tname, _, _, _, rank = pcall(GetTalentInfo, tab, idx)
        if not ok or tname == nil then break end
        local tn = SAFE.str(tname)
        local rk = SAFE.num(rank) or 0
        if tn == "Boot Knife" then bkRank = rk
        elseif tn == "Improved Slice and Dice" then isdRank = rk
        elseif tn == "Blood Splatter" then bsRank = rk end
      end
    end
  end
  if bkRank == 0 and isSpellKnown(1329286) then bkRank = 5 end
  st.bootKnifeRank = bkRank
  st.impSliceRank = isdRank
  st.bloodSplatter = bsRank > 0
end

function R.setPreset(mode)
  local m = tostring(mode or "learned"):lower()
  if m == "26" or m == "sfk" or m == "dungeon" then
    st.preset = "26"
  elseif m == "60" or m == "raid" then
    st.preset = "60"
  elseif m == "learned" or m == "auto" then
    st.preset = "learned"
  else
    return nil
  end
  R.refreshCapabilities()
  if CJ.refreshPanel then CJ.refreshPanel() end
  return st.preset
end

-- ------------------------------------------------------------------ Pulse & HyperHDR Helpers --
local function pulseEnv(age, attack, hold, decay)
  if not age or age < 0 then return 0 end
  local total = (attack or 0.04) + (hold or 0.06) + (decay or 0.24)
  if age >= total then return 0 end
  if age < attack then return CORE.outCubic(age / max(attack, 0.001)) end
  if age < attack + hold then return 1 end
  local u = (age - attack - hold) / max(decay, 0.001)
  return (1 - u) * (1 - u)
end

local function dampedSpringRecoil(dt)
  if not dt or dt < 0 or dt >= 0.24 then return 0 end
  local rise = 0.036
  if dt < rise then return 14.0 * CORE.outCubic(dt / rise) end
  local u = (dt - rise) / (0.24 - rise)
  local env = exp(-5.4 * u)
  local osc = 0.72 * cos(u * 2.15 * pi) + 0.28
  return max(0, 14.0 * env * max(0, osc))
end

local function triggerHyper(colL, colR, strength, dur, centerFrac, centerCol)
  if not CJ.config().enabled then return end
  st.hImpColL = colL or GEO.COL.S
  st.hImpColR = colR or st.hImpColL
  st.hImpStrength = CORE.clamp01(strength or 0.85)
  st.hImpDur = max(0.18, dur or 0.42)
  st.hImpAge = 0
  st.hImpCenter = CORE.clamp01(centerFrac or 0)
  st.hImpCenterCol = centerCol or st.hImpColL
  CORE.wakeHud()
end

-- ------------------------------------------------------------------ Resource, Stealth & Aura Readers --
function R.readEnergy()
  local ptEnergy = (Enum and Enum.PowerType and Enum.PowerType.Energy) or 3
  local cur = SAFE.readNumber(UnitPower, "player", ptEnergy)
  local mx = SAFE.readNumber(UnitPowerMax, "player", ptEnergy)
  if cur == nil or mx == nil or mx <= 0 or cur < 0 or cur > mx * 1.5 then
    st.energyClean = false
    st.nearCap = false
    st.capped = false
    return false
  end
  st.energy = cur
  st.energyMax = mx
  st.energyClean = true
  st.energyFrac = CORE.clamp01(cur / mx)
  if st.inCombat then
    if cur >= mx then
      st.capped = true
      st.nearCap = true
    elseif cur >= mx - 10 then
      st.nearCap = true
      st.capped = false
    elseif cur < mx - 15 then
      st.nearCap = false
      st.capped = false
    end
  else
    st.nearCap = false
    st.capped = false
  end
  return true
end

function R.readComboPoints(tNow)
  tNow = tNow or CORE.nowTime()
  local ptCp = (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4
  local cpTarget, targetSecret = nil, false
  if type(GetComboPoints) == "function" then
    local ok, raw = pcall(GetComboPoints, "player", "target")
    if not ok or not SAFE.public(raw) then
      targetSecret = true
    else
      cpTarget = SAFE.num(raw)
    end
  end
  local cpPower, powerSecret = nil, false
  if type(UnitPower) == "function" then
    local ok, raw = pcall(UnitPower, "player", ptCp)
    if not ok or not SAFE.public(raw) then
      powerSecret = true
    else
      cpPower = SAFE.num(raw)
    end
  end
  -- 12.0 rule: if either CP path is secret/restricted, fail closed and never use the other path to bypass it
  if targetSecret or powerSecret then
    st.cpClean = false
    if st.cp > 0 and st.cpHoldUntil == 0 then
      st.cpHoldUntil = tNow + 0.25
    end
    return false
  end
  local val = nil
  if cpTarget ~= nil and cpTarget >= 0 and cpTarget <= 5 then
    val = cpTarget
  elseif cpPower ~= nil and cpPower >= 0 and cpPower <= 5 then
    val = cpPower
  end
  if val == nil then
    st.cpClean = false
    if st.cp > 0 and st.cpHoldUntil == 0 then
      st.cpHoldUntil = tNow + 0.25
    end
    return false
  end
  local prev = st.cp
  st.cp = floor(val + 0.5)
  st.cpClean = true
  st.cpHoldUntil = 0
  if st.cp > prev and st.cp >= 1 then
    st.cpPopIdx = st.cp - 1
    st.cpPopAge = 0
    if st.cp == 5 and prev < 5 then
      R.playCue("cap")
      triggerHyper(GEO.COL.R, GEO.COL.R, 0.85, 0.42, 0.42, GEO.COL.R)
    end
    CORE.wakeHud()
  end
  return true
end

function R.readStealth()
  local s = SAFE.readBool(IsStealthed)
  if s == nil then return false end
  local was = st.stealthed
  st.stealthed = s
  if s and not was then
    R.playCue("draw")
    triggerHyper(GEO.COL.I, GEO.COL.V, 0.45, 0.42, 0, GEO.COL.I)
    CORE.wakeHud()
  elseif was and not s then
    st.exitStealthAge = 0
    CORE.wakeHud()
  end
  return true
end

local function clearTargetState(bumpEpoch)
  if bumpEpoch then st.targetEpoch = st.targetEpoch + 1 end
  st.garroteEnd = 0
  st.garroteObserved = false
  st.garroteWarned = false
  st.ruptureEnd = 0
  st.ruptureObserved = false
  st.ruptureWarned = false
  st.hemoEnd = 0
  st.hemoObserved = false
  st.markEnd = 0
  st.markObserved = false
  st.deadlyStacks = 0
  st.deadlyEnd = 0
  st.woundEnd = 0
  st.cripplingEnd = 0
  st.cp = 0
  st.cpHoldUntil = 0
end

local function scanAurasUnit(unit, filter, requirePlayerSource)
  local found, partial, count = {}, false, 0
  if C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex) == "function" then
    for i = 1, 40 do
      local ok, data = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
      if not ok then partial = true; break end
      if not SAFE.public(data) then partial = true; break end
      if data == nil then break end
      if not SAFE.publicTable(data) then
        partial = true
      else
        local src = SAFE.str(data.sourceUnit)
        local srcOk = (not requirePlayerSource) or (src == "player") or (src == nil and filter:find("PLAYER", 1, true) ~= nil)
        if srcOk then
          local sid = SAFE.num(data.spellId)
          local name = SAFE.str(data.name)
          local canon = resolveRogueSpell(sid, name)
          if canon then
            local expT = SAFE.num(data.expirationTime) or 0
            local dur = SAFE.num(data.duration) or 0
            local apps = SAFE.num(data.applications) or SAFE.num(data.charges) or 0
            found[canon] = { spellId = sid, expirationTime = expT, duration = dur, stacks = apps }
            count = count + 1
          end
        end
      end
    end
    return found, partial, count
  end
  return found, true, 0
end

function R.scanPlayerAuras()
  if R.isDummyActive and R.isDummyActive() then return end
  if st.auditionMode then return end
  local t = CORE.nowTime()
  local found, partial = scanAurasUnit("player", "HELPFUL", false)
  if partial then CORE.recordProbe("UNIT_AURA", true) else CORE.recordProbe("UNIT_AURA", false) end

  if found["Slice and Dice"] then
    local e = found["Slice and Dice"].expirationTime
    if e > t then st.sliceEnd = e; st.sliceObserved = true end
  elseif not partial and st.sliceObserved then
    st.sliceEnd = 0; st.sliceObserved = false
  end

  if found["Boot Knife"] then
    local e = found["Boot Knife"].expirationTime
    local was = st.bootEnd > t
    st.bootEnd = e > t and e or (t + 10)
    st.bootObserved = true
    if not was then
      st.bootSnapAge = 0
      R.playCue("boot")
      triggerHyper(GEO.COL.S, GEO.COL.R, 1.0, 0.45, 1.0, GEO.COL.S)
    end
    CORE.wakeHud()
  elseif not partial and st.bootObserved then
    st.bootEnd = 0; st.bootObserved = false
  end

  if found["Ghostly Strike"] then
    st.ghostlyEnd = found["Ghostly Strike"].expirationTime > t and found["Ghostly Strike"].expirationTime or (t + 7)
  elseif not partial and st.ghostlyEnd > 0 and t > st.ghostlyEnd then
    st.ghostlyEnd = 0
  end

  if found["Sprint"] then
    st.sprintEnd = found["Sprint"].expirationTime > t and found["Sprint"].expirationTime or (t + 15)
  elseif not partial and st.sprintEnd > 0 then
    st.sprintEnd = 0
  end

  if found["Evasion"] then
    st.evasionEnd = found["Evasion"].expirationTime > t and found["Evasion"].expirationTime or (t + 15)
  elseif not partial and st.evasionEnd > 0 then
    st.evasionEnd = 0
  end

  if found["Cold Blood"] then
    st.coldBlood = true
  elseif not partial then
    st.coldBlood = false
  end

  if found["Stealth"] or found["Vanish"] then
    if not st.stealthed then
      st.stealthed = true
      CORE.wakeHud()
    end
  end

  if found["Berserking"] then
    st.racialKind = "berserking"
    st.racialEnd = found["Berserking"].expirationTime > t and found["Berserking"].expirationTime or (t + 15)
  elseif found["Blood Fury"] then
    st.racialKind = "bloodfury"
    st.racialEnd = found["Blood Fury"].expirationTime > t and found["Blood Fury"].expirationTime or (t + 15)
  elseif not partial and st.racialEnd > 0 then
    st.racialEnd = 0; st.racialKind = nil
  end
end

function R.scanTargetAuras()
  if R.isDummyActive and R.isDummyActive() then return end
  if st.auditionMode then return end
  local t = CORE.nowTime()
  local found, partial = scanAurasUnit("target", "HARMFUL|PLAYER", true)
  if partial then CORE.recordProbe("UNIT_AURA", true) end

  if found["Garrote"] then
    local e = found["Garrote"].expirationTime
    if e > t then st.garroteEnd = e; st.garroteObserved = true end
  elseif not partial and st.garroteObserved then
    st.garroteEnd = 0; st.garroteObserved = false
  end

  if found["Rupture"] then
    local e = found["Rupture"].expirationTime
    if e > t then st.ruptureEnd = e; st.ruptureObserved = true end
  elseif not partial and st.ruptureObserved then
    st.ruptureEnd = 0; st.ruptureObserved = false
  end

  if found["Hemorrhage"] then
    local e = found["Hemorrhage"].expirationTime
    if e > t then st.hemoEnd = e; st.hemoObserved = true end
  elseif not partial and st.hemoObserved then
    st.hemoEnd = 0; st.hemoObserved = false
  end

  if found["Death Mark"] then
    local e = found["Death Mark"].expirationTime
    if e > t then st.markEnd = e; st.markObserved = true end
  elseif not partial and st.markObserved then
    st.markEnd = 0; st.markObserved = false
  end

  if found["Deadly Poison"] then
    local stacks = found["Deadly Poison"].stacks
    if stacks > st.deadlyStacks then st.deadlyPopAge = 0 end
    st.deadlyStacks = max(1, stacks)
    st.deadlyEnd = found["Deadly Poison"].expirationTime > t and found["Deadly Poison"].expirationTime or (t + 12)
    st.poisonCoat = true
  elseif not partial and st.deadlyStacks > 0 then
    st.deadlyStacks = 0; st.deadlyEnd = 0
  end

  if found["Wound Poison"] then
    st.woundEnd = found["Wound Poison"].expirationTime > t and found["Wound Poison"].expirationTime or (t + 15)
    st.poisonCoat = true
  elseif not partial then
    st.woundEnd = 0
  end

  if found["Crippling Poison"] then
    st.cripplingEnd = found["Crippling Poison"].expirationTime > t and found["Crippling Poison"].expirationTime or (t + 12)
    st.poisonCoat = true
  elseif not partial then
    st.cripplingEnd = 0
  end
end

-- ------------------------------------------------------------------ Normalized Ability Action Reducer --
-- Shared by live events, auditions, and Practice Dummy!
function R.applyAction(spellName, opts)
  if not CJ.config().enabled then return false end
  opts = opts or {}
  local t = opts.now or CORE.nowTime()
  local preCp = opts.cp ~= nil and opts.cp or st.cp
  local spellId = opts.spellId
  local silent = opts.silent and true or false

  -- Consume Boot Knife discount on any eligible finisher
  if SPELLS.FINISHER[spellName] and st.bootEnd > t then
    st.bootEnd = 0
    st.bootObserved = false
    st.discountFoldAge = 0
  end

  if spellName == "Shank" then
    local rank = opts.rank or (spellId and SPELLS.SHANK_IDS[spellId]) or (st.hasShankR2 and 2 or 1)
    local isBoot = opts.bootProc
    if isBoot == nil then
      isBoot = (st.bootKnifeRank >= 5)
    end
    st.shankR1Age = 0
    st.energyRetAge = 0
    if isBoot then
      st.bootEnd = t + 10.0
      st.bootObserved = opts.observed and true or false
      st.bootSnapAge = 0
      if not silent then R.playCue("boot") end
      triggerHyper(GEO.COL.S, GEO.COL.R, 1.0, 0.45, 1.0, GEO.COL.S)
    else
      if not silent then R.playCue("shank") end
      triggerHyper(GEO.COL.R, GEO.COL.S, 0.86, 0.36, 0.55, GEO.COL.S)
    end
    if rank == 2 and not isBoot then
      st.energyRetAge = 0
    end
  elseif spellName == "Boot Knife" then
    st.bootEnd = t + 10.0
    st.bootObserved = true
    st.bootSnapAge = 0
    if not silent then R.playCue("boot") end
    triggerHyper(GEO.COL.S, GEO.COL.R, 1.0, 0.45, 1.0, GEO.COL.S)
  elseif spellName == "Ambush" then
    if st.stealthed then st.stealthed = false; st.exitStealthAge = 0 end
    st.ghostlyEnd = 0
    st.hitAge = 0
    st.hitTwoSided = true
    if not silent then R.playCue("ambush") end
    triggerHyper(GEO.COL.S, GEO.COL.R, 1.0, 0.46, 1.0, GEO.COL.S)
  elseif spellName == "Garrote" then
    if st.stealthed then st.stealthed = false; st.exitStealthAge = 0 end
    st.ghostlyEnd = 0
    local dur = st.bloodSplatter and 27.0 or 18.0
    if opts.allowTargetEst ~= false then
      st.garroteEnd = t + (opts.dur or dur)
      st.garroteObserved = opts.observed and true or false
      st.garroteWarned = false
    end
    st.garroteFlashAge = 0
    st.hitAge = 0
    st.hitTwoSided = false
    st.hitSides = 1
    if not silent then R.playCue("garrote") end
    triggerHyper(GEO.COL.R, GEO.COL.B, 0.92, 0.42, 0.65, GEO.COL.R)
  elseif spellName == "Cheap Shot" then
    if st.stealthed then st.stealthed = false; st.exitStealthAge = 0 end
    st.cheapshotAge = 0
    if not silent then R.playCue("cheapshot") end
    triggerHyper(GEO.COL.S, GEO.COL.B, 0.80, 0.36, 0.34, GEO.COL.S)
  elseif spellName == "Backstab" or spellName == "Sinister Strike" then
    st.backstabAge = 0
    st.hitAge = 0
    st.hitTwoSided = false
    st.hitSides = -1
    if not silent then R.playCue("steel") end
    triggerHyper(GEO.COL.S, GEO.COL.I, 0.44, 0.26, 0, GEO.COL.S)
  elseif spellName == "Hemorrhage" then
    if opts.allowTargetEst ~= false then
      st.hemoEnd = t + (opts.dur or 15.0)
      st.hemoObserved = opts.observed and true or false
    end
    st.hemoFlashAge = 0
    st.hitAge = 0
    st.hitTwoSided = false
    st.hitSides = 1
    if not silent then R.playCue("hemo") end
    triggerHyper(GEO.COL.I, GEO.COL.R, 0.65, 0.32, 0.22, GEO.COL.R)
  elseif spellName == "Rupture" then
    local c = max(1, min(5, preCp > 0 and preCp or 5))
    local base = SPELLS.RUPTURE_BASE[c] or 16
    local dur = base + (st.bloodSplatter and 6 or 0)
    if opts.allowTargetEst ~= false and (preCp > 0 or opts.dur) then
      st.ruptureEnd = t + (opts.dur or dur)
      st.ruptureObserved = opts.observed and true or false
      st.ruptureWarned = false
    end
    st.ruptureFlashAge = 0
    st.hitAge = 0
    st.hitTwoSided = false
    st.hitSides = 1
    if not silent then R.playCue("stitch") end
    triggerHyper(GEO.COL.R, GEO.COL.R, 0.82, 0.40, 0.34, GEO.COL.R)
  elseif spellName == "Slice and Dice" then
    local c = max(1, min(5, preCp > 0 and preCp or 5))
    local base = SPELLS.SLICE_BASE[c] or 21
    local mult = 1 + 0.15 * (st.impSliceRank or 0)
    if preCp > 0 or opts.dur then
      st.sliceEnd = t + (opts.dur or (base * mult))
      st.sliceObserved = opts.observed and true or false
      st.sliceWarned = false
    end
    st.sliceFlashAge = 0
    if not silent then R.playCue("slice") end
    triggerHyper(GEO.COL.S, GEO.COL.I, 0.68, 0.34, 0.23, GEO.COL.S)
  elseif spellName == "Death Mark" then
    if opts.allowTargetEst ~= false then
      st.markEnd = t + (opts.dur or 6.0)
      st.markObserved = opts.observed and true or false
    end
    st.markSnapAge = 0
    if not silent then R.playCue("mark") end
    triggerHyper(GEO.COL.R, GEO.COL.V, 0.98, 0.50, 0.88, GEO.COL.R)
  elseif spellName == "Eviscerate" then
    local strong = (preCp >= 4) or (opts.strong == true)
    st.eviscAge = 0
    st.hitAge = 0
    st.hitTwoSided = true
    if not silent then R.playCue(strong and "execute" or "steel") end
    triggerHyper(GEO.COL.R, GEO.COL.S, strong and 1.0 or 0.65, 0.44, strong and 1.0 or 0.32, GEO.COL.S)
  elseif spellName == "Expose Armor" then
    st.hitAge = 0
    st.hitTwoSided = false
    st.hitSides = 1
    if not silent then R.playCue("steel") end
    triggerHyper(GEO.COL.B, GEO.COL.S, 0.56, 0.32, 0.20, GEO.COL.S)
  elseif spellName == "Kidney Shot" then
    st.cheapshotAge = 0
    if not silent then R.playCue("parry") end
    triggerHyper(GEO.COL.B, GEO.COL.V, 0.72, 0.36, 0.32, GEO.COL.B)
  elseif spellName == "Vanish" then
    st.vanishAge = 0
    st.stealthed = true
    if not silent then R.playCue("vanish") end
    triggerHyper(GEO.COL.V, GEO.COL.T, 0.92, 0.55, 0.80, GEO.COL.B)
  elseif spellName == "Stealth" then
    st.stealthed = true
    if not silent then R.playCue("draw") end
    triggerHyper(GEO.COL.I, GEO.COL.V, 0.48, 0.40, 0, GEO.COL.I)
  elseif spellName == "Sprint" then
    st.sprintEnd = t + (opts.dur or 15.0)
    if not silent then R.playCue("step") end
    triggerHyper(GEO.COL.S, GEO.COL.I, 0.60, 0.38, 0.24, GEO.COL.S)
  elseif spellName == "Shadowstep" then
    st.stepAge = 0
    if not silent then R.playCue("step") end
    triggerHyper(GEO.COL.I, GEO.COL.S, 0.86, 0.36, 0.70, GEO.COL.S)
  elseif spellName == "Evasion" then
    st.evasionEnd = t + (opts.dur or 15.0)
    if not silent then R.playCue("guard") end
    triggerHyper(GEO.COL.B, GEO.COL.V, 0.58, 0.40, 0, GEO.COL.V)
  elseif spellName == "Ghostly Strike" then
    st.ghostlyEnd = t + (opts.dur or 7.0)
    st.hitAge = 0
    st.hitTwoSided = false
    st.hitSides = 1
    if not silent then R.playCue("guard") end
    triggerHyper(GEO.COL.V, GEO.COL.S, 0.68, 0.36, 0.32, GEO.COL.V)
  elseif spellName == "Premeditation" then
    st.premedEnd = t + (opts.dur or 20.0)
    if not silent then R.playCue("draw") end
    triggerHyper(GEO.COL.S, GEO.COL.I, 0.54, 0.32, 0, GEO.COL.S)
  elseif spellName == "Preparation" then
    st.prepAge = 0
    if not silent then R.playCue("reset") end
    triggerHyper(GEO.COL.S, GEO.COL.T, 0.84, 0.48, 0.44, GEO.COL.B)
  elseif spellName == "Kick" then
    st.kickAge = 0
    if not silent then R.playCue("parry") end
    triggerHyper(GEO.COL.S, GEO.COL.T, 0.78, 0.32, 0.48, GEO.COL.S)
  elseif spellName == "Gouge" or spellName == "Blind" then
    st.kickAge = 0
    if not silent then R.playCue("parry") end
    triggerHyper(GEO.COL.B, spellName == "Blind" and GEO.COL.V or GEO.COL.I, 0.54, 0.30, 0, GEO.COL.B)
  elseif spellName == "Sap" or spellName == "Feint" then
    if not silent then R.playCue("draw") end
    triggerHyper(GEO.COL.V, GEO.COL.I, 0.42, 0.30, 0, GEO.COL.I)
  elseif spellName == "Pick Pocket" then
    st.coinRainAge = 0
    if not silent then R.playCue("pickpocket") end
    triggerHyper(GEO.COL.A, GEO.COL.A, 0.55, 0.48, 0, GEO.COL.A)
  elseif spellName == "Cold Blood" then
    st.coldBlood = true
    if not silent then R.playCue("guard") end
    triggerHyper(GEO.COL.I, GEO.COL.S, 0.56, 0.34, 0, GEO.COL.B)
  elseif spellName == "Instant Poison" then
    st.instantSplashAge = 0
    st.poisonCoat = true
    if not silent then R.playCue("poison") end
    triggerHyper(GEO.COL.I, GEO.COL.J, 0.46, 0.32, 0, GEO.COL.J)
  elseif spellName == "Deadly Poison" then
    st.deadlyStacks = min(5, (opts.stacks or (st.deadlyStacks + 1)))
    st.deadlyEnd = t + (opts.dur or 12.0)
    st.deadlyPopAge = 0
    st.poisonCoat = true
    if not silent then R.playCue("poison") end
    triggerHyper(GEO.COL.I, GEO.COL.J, 0.44, 0.30, 0, GEO.COL.J)
  elseif spellName == "Will of the Forsaken" then
    st.willAge = 0
    if not silent then R.playCue("break") end
    triggerHyper(GEO.COL.T, GEO.COL.B, 1.0, 0.46, 0.94, GEO.COL.T)
  elseif spellName == "Cannibalize" then
    if opts.channel then
      st.channelActive = true
      st.channelKind = "cannibalize"
      st.channelEnd = t + (opts.dur or 10.0)
      if not silent then R.playCue("harvest") end
      triggerHyper(GEO.COL.I, GEO.COL.T, 0.58, 0.50, 0, GEO.COL.T)
    end
  elseif spellName == "Berserking" then
    st.racialKind = "berserking"
    st.racialEnd = t + (opts.dur or 15.0)
    if not silent then R.playCue("drive") end
    triggerHyper(GEO.COL.R, GEO.COL.J, 0.82, 0.42, 0.45, GEO.COL.R)
  elseif spellName == "Blood Fury" then
    st.racialKind = "bloodfury"
    st.racialEnd = t + (opts.dur or 15.0)
    if not silent then R.playCue("drive") end
    triggerHyper(GEO.COL.R, GEO.COL.A, 0.84, 0.42, 0.52, GEO.COL.R)
  else
    return false
  end

  CORE.wakeHud()
  return true
end

-- ------------------------------------------------------------------ Live WoW Event Handler --
function R.onActivate()
  R.refreshCapabilities()
  st.inCombat = CORE.inCombat()
  R.readEnergy()
  R.readComboPoints()
  R.readStealth()
  R.scanPlayerAuras()
  R.scanTargetAuras()
  if R.hasWork() then CORE.wakeHud() end
end

function R.reset(reason)
  local preset = st.preset
  st = newRogueState()
  st.preset = preset
  R.state = st
  R.refreshCapabilities()
  CORE.hidePerimeter()
  CORE.HYPER.hideAll(true)
  CORE.beginDraw()
  CORE.endDraw()
  if CORE.hud then CORE.hud:Hide() end
end

function R.onEvent(event, arg1, arg2, arg3, arg4)
  local t = CORE.nowTime()
  if event == "PLAYER_ENTERING_WORLD" or event == "SPELLS_CHANGED" or event == "CHARACTER_POINTS_CHANGED" or event == "PLAYER_LEVEL_UP" then
    R.refreshCapabilities()
    st.inCombat = CORE.inCombat()
    R.readEnergy()
    R.readStealth()
    return
  end

  if event == "PLAYER_REGEN_DISABLED" then
    st.inCombat = true
    st.auditionMode = false
    st.auditionEnd = 0
    R.readEnergy()
    R.readComboPoints(t)
    R.scanPlayerAuras()
    R.scanTargetAuras()
    CORE.wakeHud()
    return
  end

  if event == "PLAYER_REGEN_ENABLED" then
    st.inCombat = false
    st.nearCap = false
    st.capped = false
    if CORE.probe and CORE.probe.active then
      CORE.recordProbe("PLAYER_REGEN_ENABLED", false)
    end
    return
  end

  if event == "PLAYER_TARGET_CHANGED" then
    clearTargetState(true)
    st.targetGuid = SAFE.readString(UnitGUID, "target")
    st.targetName = SAFE.readString(UnitName, "target")
    R.readComboPoints(t)
    R.scanTargetAuras()
    return
  end

  if event == "UPDATE_STEALTH" then
    R.readStealth()
    return
  end

  if event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" or event == "UNIT_POWER_FREQUENT" then
    if not SAFE.public(arg1) then CORE.recordProbe(event, true); return end
    local u = SAFE.str(arg1)
    if u ~= "player" then return end
    local tok = SAFE.str(arg2)
    if tok == "COMBO_POINTS" then
      R.readComboPoints(t)
    elseif tok == "ENERGY" or tok == nil then
      R.readEnergy()
      if st.inCombat or st.stealthed then CORE.wakeHud() end
    end
    return
  end

  if event == "UNIT_AURA" then
    if not SAFE.public(arg1) then CORE.recordProbe("UNIT_AURA", true); return end
    local u = SAFE.str(arg1)
    if u == "player" then
      R.scanPlayerAuras()
      R.readStealth()
    elseif u == "target" then
      R.scanTargetAuras()
    end
    return
  end

  if event == "UNIT_SPELLCAST_SENT" then
    if not SAFE.public(arg1) or SAFE.str(arg1) ~= "player" then return end
    local tgt = SAFE.str(arg2)
    local guid = SAFE.str(arg3)
    local canon, nid = resolveRogueSpell(arg4)
    if canon then
      st.sentRing[#st.sentRing + 1] = {
        guid = guid,
        spell = canon,
        spellId = nid,
        targetName = tgt,
        targetGuid = st.targetGuid,
        epoch = st.targetEpoch,
        cp = st.cpClean and st.cp or 0,
        at = t,
      }
      if #st.sentRing > 8 then table.remove(st.sentRing, 1) end
    end
    return
  end

  if event == "UNIT_SPELLCAST_SUCCEEDED" then
    local sawSec = (not SAFE.public(arg1)) or (not SAFE.public(arg2)) or (not SAFE.public(arg3))
    CORE.recordProbe("UNIT_SPELLCAST_SUCCEEDED", sawSec)
    if not SAFE.public(arg1) or SAFE.str(arg1) ~= "player" then return end
    local guid = SAFE.str(arg2)
    local canon, nid = resolveRogueSpell(arg3)
    if not canon then return end

    -- Dedup by public castGUID or 80ms same-spell latch
    if guid and guid ~= "" and guid == st.lastCommitGuid then return end
    if (not guid or guid == "") and canon == st.lastCommitSpell and (t - st.lastCommitTime) < 0.08 then return end
    st.lastCommitGuid = guid
    st.lastCommitSpell = canon
    st.lastCommitTime = t

    -- Match provisional SENT record for pre-spend CP & target-epoch safety
    local matched = nil
    for i = #st.sentRing, 1, -1 do
      local rec = st.sentRing[i]
      if (guid and rec.guid == guid) or (rec.spell == canon and (t - rec.at) <= 0.6) then
        matched = rec
        table.remove(st.sentRing, i)
        break
      end
    end
    local allowTargetEst = true
    if matched and matched.epoch ~= st.targetEpoch then
      allowTargetEst = false
    end
    local preCp = matched and matched.cp or (st.cpClean and st.cp or 0)
    -- Shadowstep requires learned verification in live mode
    if canon == "Shadowstep" and not st.hasShadowstep then return end
    -- Cannibalize cast only arms channel; channel start drives sustained harvest
    if canon == "Cannibalize" then return end
    R.applyAction(canon, {
      now = t,
      cp = preCp,
      spellId = nid,
      allowTargetEst = allowTargetEst,
      observed = false,
    })
    return
  end

  if event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" then
    if not SAFE.public(arg1) or SAFE.str(arg1) ~= "player" then return end
    local guid = SAFE.str(arg2)
    if guid then
      for i = #st.sentRing, 1, -1 do
        if st.sentRing[i].guid == guid then table.remove(st.sentRing, i) end
      end
    end
    if event == "UNIT_SPELLCAST_INTERRUPTED" and st.channelActive then
      st.channelActive = false; st.channelKind = nil; st.channelEnd = 0
    end
    return
  end

  if event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
    if not SAFE.public(arg1) or SAFE.str(arg1) ~= "player" then return end
    local cname, _, _, startMS, endMS
    if type(UnitChannelInfo) == "function" then
      local ok, a, b, c, d, e = pcall(UnitChannelInfo, "player")
      if ok then cname, startMS, endMS = SAFE.str(a), SAFE.num(d), SAFE.num(e) end
    end
    local canon = resolveRogueSpell(arg3, cname)
    if canon == "Cannibalize" then
      local dur = (startMS and endMS and endMS > startMS) and ((endMS - startMS) / 1000) or 10.0
      local already = st.channelActive and st.channelKind == "cannibalize"
      R.applyAction("Cannibalize", { now = t, channel = true, dur = dur, silent = already })
    end
    return
  end

  if event == "UNIT_SPELLCAST_CHANNEL_STOP" then
    if not SAFE.public(arg1) or SAFE.str(arg1) ~= "player" then return end
    st.channelActive = false
    st.channelKind = nil
    st.channelEnd = 0
    return
  end
end

-- ------------------------------------------------------------------ Settled Idle Check (0.00 ms OOC unstealthed) --
function R.hasWork()
  if not CJ.config().enabled then return false end
  if R.isDummyActive and R.isDummyActive() then return true end
  if st.auditionMode then return true end
  if st.inCombat or st.stealthed or st.stealthVis > 0.004 then return true end
  if st.channelActive then return true end
  local t = CORE.nowTime()
  if st.sliceEnd > t or st.bootEnd > t or st.garroteEnd > t or st.ruptureEnd > t or st.hemoEnd > t or st.markEnd > t then return true end
  if st.deadlyStacks > 0 and st.deadlyEnd > t then return true end
  if st.sprintEnd > t or st.evasionEnd > t or st.ghostlyEnd > t or st.racialEnd > t then return true end
  if st.cp > 0 and (st.cpClean or st.cpHoldUntil > t) then return true end
  if st.exitStealthAge >= 0 or st.hitAge >= 0 or st.vanishAge >= 0 or st.eviscAge >= 0 then return true end
  if st.shankR1Age >= 0 or st.bootSnapAge >= 0 or st.energyRetAge >= 0 or st.discountFoldAge >= 0 then return true end
  if st.backstabAge >= 0 or st.cheapshotAge >= 0 or st.kickAge >= 0 or st.sliceFlashAge >= 0 then return true end
  if st.garroteFlashAge >= 0 or st.ruptureFlashAge >= 0 or st.hemoFlashAge >= 0 or st.deadlyPopAge >= 0 then return true end
  if st.markSnapAge >= 0 or st.instantSplashAge >= 0 or st.willAge >= 0 or st.prepAge >= 0 or st.stepAge >= 0 then return true end
  if st.coinRainAge >= 0 or st.cpPopAge >= 0 or st.hImpAge >= 0 then return true end
  return false
end

-- ------------------------------------------------------------------ Sub-UV & Flipbook Safe Draw Helpers --
local function drawCell(file, depth, x, y, w, h, alpha, cols, rows, idx, flipX, r, g, b, blend)
  local u0, u1, v0, v1 = CORE.V5.flipbookUV(cols, rows, idx, flipX)
  return CORE.drawSprite(file, depth, x, y, w, h, alpha, 0, r or 1, g or 1, b or 1, blend, u0, u1, v0, v1)
end

-- Approved straight Energy bar Option A (Forged Trough: 512x64 canvas, channel x = 36..476 exclusive)
local function drawStraightEnergyBar(x, y, frameW, frameH, frac, sliceActive, nearCap, alpha, clk)
  if not alpha or alpha <= 0.005 then return end
  frac = CORE.clamp01(frac or 0)
  CORE.drawSprite("JuiceRogueEnergyBarA_Frame", 22, x, y, frameW, frameH, alpha, 0, 1, 1, 1, "BLEND")
  if frac > 0.005 then
    local u = (36 + 440 * frac) / 512
    local fillW = frameW * u
    local fillX = x - frameW * 0.5 + fillW * 0.5
    local cr, cg, cb = 107 / 255, 222 / 255, 255 / 255
    if sliceActive then
      cr, cg, cb = 255 / 255, 187 / 255, 67 / 255
    end
    CORE.drawSprite("JuiceRogueEnergyBarA_Fill", 24, fillX, y, fillW, frameH, alpha, 0, cr, cg, cb, "BLEND", 0, u, 0, 1)
    local warnCap = (nearCap and true or false) or frac >= 0.90
    if warnCap then
      local uStart = max(36 / 512, u - (32 / 274))
      local tipW = frameW * (u - uStart)
      if tipW > 0.5 then
        local tipCx = x - frameW * 0.5 + frameW * (uStart + u) * 0.5
        local pulse = 0.55 + 0.25 * sin((clk or 0) * 7.5)
        CORE.drawSprite("JuiceRogueEnergyBarA_Fill", 25, tipCx, y, tipW, frameH, alpha * pulse, 0, 1.0, 0.45, 0.18, "ADD", uStart, u, 0, 1)
      end
    end
    local tipX = x - frameW * 0.5 + fillW
    local sc = frameW / 274
    local gr, gg, gb
    if warnCap then
      gr, gg, gb = 1.0, 0.55, 0.26
    else
      gr = CORE.lerp(cr, 1.0, 0.45)
      gg = CORE.lerp(cg, 1.0, 0.45)
      gb = CORE.lerp(cb, 1.0, 0.45)
    end
    CORE.drawSprite("JuiceRogueStreak", 25, tipX, y, 48 * sc, 14 * sc, 0.92 * alpha, 0, gr, gg, gb, "ADD")
    CORE.V5.drawRotatedSprite("JuiceRogueStreak", 25, tipX, y, 22 * sc, 12 * sc, 0.85 * alpha, pi * 0.5, gr, gg, gb, "ADD")
  end
end

-- ------------------------------------------------------------------ 1:1 play.py Visual Renderer (Styles A/B/C) --
local function advanceAge(val, dt, maxDur)
  if val < 0 then return -1 end
  val = val + dt
  if val >= maxDur then return -1 end
  return val
end

local function renderVeilPerimeter(master, stealth, red, flash, isWill, t, m)
  local cfg = CJ.config()
  if not cfg.vignettes then return end
  local sw = CORE.safeNum(UIParent and CORE.try(UIParent.GetWidth, UIParent), 1440)
  local sh = CORE.safeNum(UIParent and CORE.try(UIParent.GetHeight, UIParent), 900)
  local strength = (0.26 + 0.37 * stealth + 0.25 * red + 0.35 * flash + (isWill and 0.28 or 0)) * m
  local r = (114 / 255) * (1 - red) + (236 / 255) * red + flash * (105 / 255)
  local g = ( 89 / 255) * (1 - red) + ( 28 / 255) * red + flash * ( 23 / 255)
  local b = (194 / 255) * (1 - red) + ( 77 / 255) * red + flash * ( 12 / 255)
  if isWill then r, g, b = 80 / 255, 184 / 255, 166 / 255 end
  r, g, b = CORE.clamp01(r), CORE.clamp01(g), CORE.clamp01(b)

  local u = t * 3.25
  for _, pl in ipairs(GEO.VEIL_PLUMES) do
    local theta = (u + pl.ph) * (2 * pi / 16)
    local px = (pl.x - 0.5) * sw + sw * 0.025 * sin(theta)
    -- Convert PIL y (0=top, 1=bottom) to WoW +Y up (0.5 - y)
    local py = (0.5 - pl.y) * sh - sh * 0.035 * cos(theta)
    local pw = pl.sx * sw * (1 + 0.1 * cos(theta))
    local ph = pl.sy * sh * (1 + 0.1 * cos(theta))
    local ang = (pl.ang + 8 * sin(theta)) * (pi / 180)
    -- Dark BLEND shadow veil when stealthed
    if stealth > 0.02 then
      local darkA = min(0.58, 0.44 * stealth * pl.str * master)
      CORE.V5.drawRotatedSprite("JuiceRogueVeil", 3, px, py, pw, ph, darkA, ang, 0.04, 0.03, 0.09, "BLEND")
    end
    -- Colored ADD organic mist veil
    local addA = min(0.52, strength * 0.42 * pl.str * master)
    if addA > 0.004 then
      CORE.V5.drawRotatedSprite("JuiceRogueVeil", 4, px, py, pw, ph, addA, ang, r, g, b, "ADD")
    end
  end
end

local function buildHyperFrame(stealth, markRem, warnPulse, eviscP, willP, exitAge)
  local pf = {
    left = GEO.COL.I,
    right = GEO.COL.V,
    topL = GEO.COL.I,
    topR = GEO.COL.V,
    botL = GEO.COL.I,
    botR = GEO.COL.V,
    alpha = 0,
    innerBoost = 0,
    centerFrac = 0,
    centerEnv = 0,
    centerR = 0.85, centerG = 0.95, centerB = 1.0,
  }
  -- Base ambient shadow/combat frame
  if stealth > 0.02 then
    pf.alpha = 0.14 * stealth
    pf.left = GEO.COL.I; pf.right = GEO.COL.V
    pf.topL = GEO.COL.I; pf.topR = GEO.COL.V
    pf.botL = GEO.COL.I; pf.botR = GEO.COL.T
  elseif st.inCombat or st.auditionMode or (R.isDummyActive and R.isDummyActive()) then
    pf.alpha = 0.22
    pf.left = st.cp >= 4 and GEO.COL.R or GEO.COL.S
    pf.right = (st.bootEnd > CORE.nowTime() or st.ruptureEnd > CORE.nowTime() or st.garroteEnd > CORE.nowTime()) and GEO.COL.R or GEO.COL.I
    pf.topL = pf.left; pf.topR = pf.right
    pf.botL = st.sliceEnd > CORE.nowTime() and (st.sliceEnd - CORE.nowTime() <= 6.0 and GEO.COL.A or GEO.COL.S) or GEO.COL.I
    pf.botR = st.nearCap and GEO.COL.A or pf.right
  end
  if markRem and markRem > 0 then
    pf.left = GEO.COL.R; pf.right = GEO.COL.V
    pf.topL = GEO.COL.R; pf.topR = GEO.COL.V
    pf.botL = GEO.COL.R; pf.botR = GEO.COL.V
    pf.alpha = max(pf.alpha, 0.42)
  end
  if warnPulse > 0.02 then
    pf.alpha = max(pf.alpha, 0.30 + 0.16 * warnPulse)
  end
  -- Transient combat impulse overrides with exact normalized center-cap envelope
  if st.hImpAge >= 0 and st.hImpDur > 0 then
    local env = CORE.V5.computeSoftFlashEnv(st.hImpAge, st.hImpDur, st.hImpDur * 0.34)
    if env > 0.004 then
      local s = st.hImpStrength * env
      pf.left = st.hImpColL or pf.left
      pf.right = st.hImpColR or pf.right
      pf.topL = pf.left; pf.topR = pf.right
      pf.botL = pf.left; pf.botR = pf.right
      pf.alpha = max(pf.alpha, s)
      pf.innerBoost = s * 0.16
      pf.centerFrac = st.hImpCenter
      pf.centerEnv = env
      local cc = st.hImpCenterCol or pf.left
      pf.centerR, pf.centerG, pf.centerB = cc[1], cc[2], cc[3]
    end
  end
  return pf
end

function R.stepAndDraw(dt, cfg, m)
  local t = CORE.nowTime()
  st.clock = st.clock + dt

  -- Advance Practice Dummy if active
  if R.stepDummy then R.stepDummy(dt, t) end

  -- Expire audition state cleanly
  if st.auditionMode and st.auditionEnd > 0 and t >= st.auditionEnd then
    st.auditionMode = false
    st.auditionEnd = 0
    if not st.inCombat and not (R.isDummyActive and R.isDummyActive()) then
      st.stealthed = false
      st.sliceEnd = 0; st.bootEnd = 0; st.garroteEnd = 0; st.ruptureEnd = 0; st.hemoEnd = 0; st.markEnd = 0
      st.deadlyStacks = 0; st.deadlyEnd = 0; st.poisonCoat = false
      st.sprintEnd = 0; st.evasionEnd = 0; st.ghostlyEnd = 0; st.racialEnd = 0; st.channelActive = false
      st.cp = 0
    end
  end

  -- Expire CP hold if secret feed timed out
  if not st.cpClean and st.cpHoldUntil > 0 and t >= st.cpHoldUntil then
    st.cp = 0
    st.cpHoldUntil = 0
  end

  -- Expire channel timeout
  if st.channelActive and st.channelEnd > 0 and t >= st.channelEnd then
    st.channelActive = false; st.channelKind = nil; st.channelEnd = 0
  end

  -- Smooth Stealth & Boot Knife visibility envelopes
  local stealthTarget = st.stealthed and 1 or 0
  local stealthRate = 1 - exp(-dt / (st.stealthed and 0.16 or 0.10))
  st.stealthVis = CORE.lerp(st.stealthVis, stealthTarget, dt > 0 and stealthRate or 1)
  if abs(st.stealthVis - stealthTarget) < 0.004 then st.stealthVis = stealthTarget end

  local bootActive = st.bootEnd > t
  local bootTarget = bootActive and 1 or 0
  st.bootHeldVis = CORE.lerp(st.bootHeldVis, bootTarget, dt > 0 and (1 - exp(-dt / 0.09)) or 1)
  if abs(st.bootHeldVis - bootTarget) < 0.004 then st.bootHeldVis = bootTarget end

  -- Advance transient pulse ages
  st.exitStealthAge  = advanceAge(st.exitStealthAge,  dt, 0.43)
  st.hitAge          = advanceAge(st.hitAge,          dt, 0.42)
  st.vanishAge       = advanceAge(st.vanishAge,       dt, 0.65)
  st.eviscAge        = advanceAge(st.eviscAge,        dt, 0.36)
  st.shankR1Age      = advanceAge(st.shankR1Age,      dt, 0.28)
  st.bootSnapAge     = advanceAge(st.bootSnapAge,     dt, 0.34)
  st.energyRetAge    = advanceAge(st.energyRetAge,    dt, 0.24)
  st.discountFoldAge = advanceAge(st.discountFoldAge, dt, 0.26)
  st.backstabAge     = advanceAge(st.backstabAge,     dt, 0.34)
  st.cheapshotAge    = advanceAge(st.cheapshotAge,    dt, 0.36)
  st.kickAge         = advanceAge(st.kickAge,         dt, 0.28)
  st.sliceFlashAge   = advanceAge(st.sliceFlashAge,   dt, 0.38)
  st.garroteFlashAge = advanceAge(st.garroteFlashAge, dt, 0.36)
  st.ruptureFlashAge = advanceAge(st.ruptureFlashAge, dt, 0.36)
  st.hemoFlashAge    = advanceAge(st.hemoFlashAge,    dt, 0.34)
  st.deadlyPopAge    = advanceAge(st.deadlyPopAge,    dt, 0.34)
  st.markSnapAge     = advanceAge(st.markSnapAge,     dt, 0.42)
  st.instantSplashAge= advanceAge(st.instantSplashAge,dt, 0.42)
  st.willAge         = advanceAge(st.willAge,         dt, 0.44)
  st.prepAge         = advanceAge(st.prepAge,         dt, 0.42)
  st.stepAge         = advanceAge(st.stepAge,         dt, 0.30)
  st.coinRainAge     = advanceAge(st.coinRainAge,     dt, 1.48)
  st.cpPopAge        = advanceAge(st.cpPopAge,        dt, 0.36)
  if st.hImpAge >= 0 then
    st.hImpAge = st.hImpAge + dt
    if st.hImpAge >= st.hImpDur then st.hImpAge = -1 end
  end

  -- Trusted warning sound crossing checks (only on observed/dummy timers, never pure estimates!)
  local sliceRem   = st.sliceEnd   > t and (st.sliceEnd   - t) or nil
  local garroteRem = st.garroteEnd > t and (st.garroteEnd - t) or nil
  local ruptureRem = st.ruptureEnd > t and (st.ruptureEnd - t) or nil
  local hemoRem    = st.hemoEnd    > t and (st.hemoEnd    - t) or nil
  local bootRem    = st.bootEnd    > t and (st.bootEnd    - t) or nil
  local markRem    = st.markEnd    > t and (st.markEnd    - t) or nil
  local deadlyVal  = (st.deadlyStacks > 0 and (st.deadlyEnd == 0 or st.deadlyEnd > t)) and st.deadlyStacks or nil

  if sliceRem and sliceRem <= 6.0 and st.sliceObserved and not st.sliceWarned then
    st.sliceWarned = true; R.playCue("warn")
  elseif sliceRem and sliceRem > 6.5 then st.sliceWarned = false end

  if garroteRem and garroteRem <= 4.5 and st.garroteObserved and not st.garroteWarned then
    st.garroteWarned = true; R.playCue("warn")
  elseif garroteRem and garroteRem > 5.0 then st.garroteWarned = false end

  if ruptureRem and ruptureRem <= 4.0 and st.ruptureObserved and not st.ruptureWarned then
    st.ruptureWarned = true; R.playCue("warn")
  elseif ruptureRem and ruptureRem > 4.5 then st.ruptureWarned = false end

  -- 0.00 ms Settled Idle check
  if not R.hasWork() then
    st.settled = true
    CORE.hidePerimeter()
    CORE.HYPER.hideAll(true)
    CORE.beginDraw()
    CORE.endDraw()
    if CORE.hud then CORE.hud:Hide() end
    return
  end
  st.settled = false

  CORE.beginDraw()
  local master = CORE.clamp01(st.hudAlpha or 1)
  local style = cfg.style or "organic"
  local clk = st.clock
  local stealth = CORE.clamp01(st.stealthVis)
  local vanishU = st.vanishAge >= 0 and CORE.clamp01(st.vanishAge / 0.65) or 0
  local eviscP  = pulseEnv(st.eviscAge, 0.04, 0.08, 0.24)
  local bootSnapP = pulseEnv(st.bootSnapAge, 0.03, 0.07, 0.24)
  local shankR1P  = pulseEnv(st.shankR1Age, 0.03, 0.06, 0.19)
  local warnActive = (sliceRem and sliceRem <= 6.0) or (garroteRem and garroteRem <= 4.5) or (ruptureRem and ruptureRem <= 4.0) or (hemoRem and hemoRem <= 3.0)
  local warnPulse = warnActive and (0.5 + 0.5 * sin(clk * 7.5)) or 0
  local willU = st.willAge >= 0 and CORE.clamp01(st.willAge / 0.44) or 0
  local redWeight = max(markRem and 0.65 or 0, warnPulse, eviscP)
  local flashWeight = st.exitStealthAge >= 0 and CORE.clamp01(1 - st.exitStealthAge / 0.42) or 0

  -- 1. Organic 10-plume perimeter JuiceRogueVeil + 125-LED HyperHDR
  renderVeilPerimeter(master, stealth, redWeight, flashWeight, willU > 0.01, clk, m)
  local pf = buildHyperFrame(stealth, markRem, warnPulse, eviscP, willU, st.exitStealthAge)
  CORE.HYPER.renderProfile(pf, m)

  -- Outward damped-spring recoil (strictly >= 0, NEVER encroaches on 250x250 center!)
  local recoil = dampedSpringRecoil(st.exitStealthAge) + 6.5 * eviscP + 4.0 * bootSnapP + 3.5 * shankR1P
  local lx = -198 - recoil
  local rx =  198 + recoil
  local wy = 4 + 2 * sin(clk * 2.1) -- WoW +Y UP conversion of play.py wy = -4 - 2*sin(t*2.1)

  -- 2. Background & Combat VFX Layer (converted 1:1 from play.py to WoW +Y UP!)
  local vf = clk * 1.48
  local inkA = max(stealth * 0.85, markRem and 0.42 or 0, 0.92 * sin(pi * vanishU))
  if inkA > 0.004 then
    for _, sign in ipairs({ -1, 1 }) do
      local z = vf + sign * 0.55
      local k = floor(z) % 4
      local ix = sign * (217 + 15 * sin(vanishU * pi))
      drawCell("JuiceRogueInk", 14, ix, wy, 161, 197, inkA * master, 2, 2, k, sign > 0, 1, 1, 1, "BLEND")
      drawCell("JuiceRogueAsh", 15, sign * 195, wy + 91, 58, 58, 0.63 * inkA * master, 2, 2, 0, sign > 0, 161/255, 134/255, 1, "ADD")
    end
  end

  if st.exitStealthAge >= 0 then
    local u = CORE.clamp01(st.exitStealthAge / 0.43)
    local k = min(15, floor(u * 16))
    for _, sign in ipairs({ -1, 1 }) do
      local cx = sign * (234 + 38 * CORE.outCubic(u))
      drawCell("JuiceRogueBreak", 24, cx, wy + 19, 228, 228, master, 4, 4, k, sign > 0, 1, 1, 1, "ADD")
      drawCell("JuiceRogueInk", 18, cx + sign * 29, wy - 17, 168, 168, 0.46 * (1 - u) * master, 2, 2, (floor(vf) + sign) % 4, sign > 0, 1, 1, 1, "BLEND")
      local ashCells = { 0, 1, 1, 3, 1, 3 }
      for i = 1, 6 do
        local angle = (i - 1) * 1.22 - 1.9
        local ax = cx + sign * (34 + 93 * u) * cos(angle)
        local ay = wy + 20 - (31 + 89 * u) * sin(angle)
        local sz = 19 + 12 * ((i - 1) % 3)
        drawCell("JuiceRogueAsh", 25, ax, ay, sz, sz, ((1 - u) ^ 1.4) * master, 2, 2, ashCells[i], false, 200/255, 167/255, 1, "ADD")
      end
    end
  end

  -- Melee / Finisher 4x4 Slash strictly OUTSIDE wings & timer column (zero wing overlap!)
  if st.hitAge >= 0 and st.sprintEnd <= t and vanishU <= 0.01 then
    local u = CORE.clamp01(st.hitAge / 0.42)
    local k = min(15, floor(u * 16))
    local sides = st.hitTwoSided and { -1, 1 } or { st.hitSides or 1 }
    local two = (#sides == 2)
    for _, sign in ipairs(sides) do
      local sx = (sign < 0 and lx or rx) + sign * ((two and 160 or 140) + (sign > 0 and 39 or 0))
      local sy = wy + (st.exitStealthAge >= 0 and 64 or 0)
      local ssz = two and 204 or 161
      drawCell("JuiceRogueSlash", 28, sx, sy, ssz, ssz, 0.97 * master, 4, 4, k, sign > 0, 1, 1, 1, "ADD")
    end
    for j = 0, 4 do
      local angle = j * 2.4
      local ax = sides[1] * (233 + u * 121 * cos(angle))
      local ay = wy - u * 111 * sin(angle)
      local sz = 18 + 6 * (j % 3)
      drawCell("JuiceRogueAsh", 29, ax, ay, sz, sz, (sin(u * pi) ^ 2) * master, 2, 2, 1, false, 1, 62/255, 96/255, "ADD")
    end
  end

  -- Sprint lateral streaks
  if st.sprintEnd > t then
    local su = CORE.clamp01(1 - (st.sprintEnd - t) / 15.0)
    local sAmp = sin(min(1, su * 4) * pi * 0.5) * 0.85
    for _, sign in ipairs({ -1, 1 }) do
      for i = 0, 7 do
        local v = (clk * 2.2 + i * 0.37) % 1
        local sx = sign * (245 + i * 17 + v * 94)
        local sy = 121 - 249 * v
        CORE.V5.drawRotatedSprite("JuiceRogueStreak", 22, sx, sy, 102 + 90 * v, 32, sin(pi * v) * sAmp * master, sign * 64 * pi / 180, 146/255, 229/255, 1, "ADD")
      end
    end
  end

  -- Cheap Shot / Kick / Backstab fang + streak flash
  local csP = pulseEnv(st.cheapshotAge, 0.03, 0.08, 0.25)
  local kkP = pulseEnv(st.kickAge, 0.03, 0.05, 0.20)
  local bsP = pulseEnv(st.backstabAge, 0.03, 0.07, 0.24)
  local fPulse = max(csP, kkP, bsP)
  if fPulse > 0.01 then
    local fSides = (csP >= kkP and csP >= bsP) and { -1, 1 } or ((bsP >= kkP) and { -1 } or { 1 })
    for _, sign in ipairs(fSides) do
      CORE.V5.drawRotatedSprite("JuiceRogueFang", 26, sign * (286 - 26 * fPulse), wy + 18, 78, 78, fPulse * master, -sign * 19 * pi / 180, 1, 1, 1, "BLEND", sign < 0)
      CORE.V5.drawRotatedSprite("JuiceRogueStreak", 27, sign * 263, wy + 12, 144, 73, fPulse * master, sign * 58 * pi / 180, 1, 1, 1, "ADD")
    end
  end

  -- Shank / Boot Knife snap + Energy return arc
  local kPulse = max(shankR1P, bootSnapP)
  if kPulse > 0.01 then
    CORE.V5.drawRotatedSprite("JuiceRogueKnife", 30, rx + 57 - 23 * kPulse, wy + 102 - 22 * kPulse, 111, 111, kPulse * master, 8 * kPulse * pi / 180, 1, 1, 1, "BLEND")
    CORE.V5.drawRotatedSprite("JuiceRogueStreak", 31, rx + 48, wy + 86, 122, 60, kPulse * master, 49 * pi / 180, 1, 1, 1, "ADD")
  end
  if st.energyRetAge >= 0 then
    local u = CORE.clamp01(st.energyRetAge / 0.24)
    local ex = 234 - 114 * u + 33 * sin(pi * u)
    local ey = -19 - 130 * u -- WoW +Y up conversion of play.py 19 + 130*u
    CORE.V5.drawRotatedSprite("JuiceRogueThread", 32, ex, ey, 116, 31, sin(pi * u) * master, 58 * (1 - u) * pi / 180, 149/255, 245/255, 1, "ADD")
  end

  -- Instant Poison jade splash
  if st.instantSplashAge >= 0 then
    local u = CORE.clamp01(st.instantSplashAge / 0.42)
    local p = sin(u * pi) ^ 0.7
    local szs = { 19, 33, 44 }
    local ks = { 2, 2, 0 }
    for i = 0, 8 do
      local ang = -1.32 + 0.23 * i
      local d = (23 + 78 * u) * (0.7 + 0.38 * (i % 3))
      local ax = rx + 8 + d * cos(ang)
      local ay = wy - 97 - d * sin(ang) - 47 * u * u
      drawCell("JuiceRogueAsh", 28, ax, ay, szs[(i % 3) + 1], szs[(i % 3) + 1], p * master, 2, 2, ks[(i % 3) + 1], false, 54/255, 241/255, 141/255, "ADD")
    end
    CORE.V5.drawRotatedSprite("JuiceRogueThread", 29, rx + 38, wy - 118, 119, 51, p * master, 19 * pi / 180, 66/255, 239/255, 157/255, "ADD")
  end

  -- Will of the Forsaken / Vanish teal-bone shatter
  if willU > 0.005 or vanishU > 0.4 then
    local u = willU > 0.005 and willU or CORE.clamp01((vanishU - 0.4) / 0.6)
    local k = min(15, floor(u * 16))
    for _, s in ipairs({ -1, 1 }) do
      drawCell("JuiceRogueBreak", 33, s * (232 + 35 * CORE.outCubic(u)), wy + 8, 190, 190, CORE.clamp01(12 * (1 - u)) * master, 4, 4, k, s == 1, 155/255, 245/255, 1, "ADD")
    end
  end

  -- Preparation reverse perimeter sweep
  if st.prepAge >= 0 then
    local u = CORE.clamp01(st.prepAge / 0.42)
    local amp = sin(u * pi)
    for _, sign in ipairs({ -1, 1 }) do
      CORE.V5.drawRotatedSprite("JuiceRogueStreak", 30, sign * (228 + 33 * amp), -134 + 261 * u, 120, 80, amp * master, sign * (147 - 110 * u) * pi / 180, 133/255, 209/255, 1, "ADD")
    end
  end

  -- Shadowstep Z-warp demo streaks
  if st.stepAge >= 0 then
    local u = CORE.clamp01(st.stepAge / 0.30)
    for _, sign in ipairs({ -1, 1 }) do
      for layer = 1, 3 do
        local lu = CORE.clamp01((u - (layer - 1) * 0.08) / 0.72)
        if lu > 0 and lu < 1 then
          local z = 3.2 - 2.45 * lu
          local r = 340 / max(z, 0.6)
          CORE.V5.drawRotatedSprite("JuiceRogueStreak", 29, sign * r, (layer - 2) * 58, 140 / z, 36 / z, sin(lu * pi) * master, sign * 12 * pi / 180, 0.85, 0.95, 1, "ADD")
        end
      end
    end
  end

  -- Cannibalize rising teal/violet base harvest (confirmed channel only!)
  if st.channelActive and st.channelKind == "cannibalize" then
    local rem = max(0, st.channelEnd - t)
    for s = 1, 4 do
      local ph = (clk * 1.1 + s * 0.25) % 1
      local cx = (s <= 2 and -1 or 1) * (175 + (s % 2) * 28)
      local cy = -165 + ph * 90
      drawCell("JuiceRogueAsh", 25, cx, cy, 34 * (1 - 0.3 * ph), 34 * (1 - 0.3 * ph), (1 - ph) * 0.78 * master, 2, 2, 0, false, 114/255, 186/255, 191/255, "ADD")
    end
    CORE.drawLabel(format("%.1f", max(0.1, rem)), 0, -172, 18, 114/255, 186/255, 191/255, master, CORE.V5.JUICY_FONT, "THICKOUTLINE", "CENTER")
  end

  -- Slice & Dice flash burst
  local sliceFlashP = pulseEnv(st.sliceFlashAge, 0.03, 0.08, 0.27)
  if sliceFlashP > 0.01 then
    CORE.drawSprite("JuiceRogueStreak", 31, -41, -148, 264, 70, sliceFlashP * master, 0, 1.0, 192/255, 85/255, "ADD")
  end

  -- 3. Class Silhouette, CP Pips, Buff Gems, Energy Ribbon & Death Mark Seal (Styles A / B / C)
  local cpCount = max(0, min(5, st.cp or 0))
  local cpPopP = pulseEnv(st.cpPopAge, 0.03, 0.10, 0.23)
  local gemVals = { bootRem, garroteRem, ruptureRem, hemoRem, deadlyVal }
  local gemFlashes = {
    bootSnapP,
    pulseEnv(st.garroteFlashAge, 0.03, 0.08, 0.25),
    pulseEnv(st.ruptureFlashAge, 0.03, 0.08, 0.25),
    pulseEnv(st.hemoFlashAge, 0.03, 0.08, 0.23),
    pulseEnv(st.deadlyPopAge, 0.03, 0.08, 0.23),
  }

  if style == "organic" then
    -- Style A: Living Shadowcraft (1:1 play.py coordinates!)
    local wingA = (1 - 0.16 * stealth) * (1 - 0.44 * sin(vanishU * pi)) * master
    CORE.drawSprite("JuiceRogueWingL", 20, lx, wy, GEO.WING_W, GEO.WING_H, wingA, 0, 1, 1, 1, "BLEND")
    CORE.drawSprite("JuiceRogueWingR", 20, rx, wy, GEO.WING_W, GEO.WING_H, wingA, 0, 1, 1, 1, "BLEND")

    -- Left Blade 5 Arterial-Ruby CP Pips
    for i = 1, cpCount do
      local slot = GEO.CP_SLOTS[i]
      local px, py = lx + slot.dx, wy + slot.dy
      local pop = (st.cpPopIdx == (i - 1)) and cpPopP or 0
      local mul = (1 + 0.18 * pop) * slot.scale
      if cpCount >= 5 then mul = mul * (1 + 0.025 * sin(clk * 6 - (i - 1) * 0.6)) end
      CORE.V5.drawRotatedSprite("JuiceRogueCpPip", 26, px, py, 32 * mul, 30 * mul, master, slot.rot, 1, 1, 1, "BLEND")
      if pop > 0.02 then
        drawCell("JuiceRogueAsh", 28, px - 2, py + 4, 29 * mul, 29 * mul, 0.97 * pop * master, 2, 2, 3, false, 1, 209/255, 192/255, "ADD")
        CORE.V5.drawRotatedSprite("JuiceRogueStreak", 29, px, py, 55, 25, 0.80 * pop * master, 17 * pi / 180, 1, 89/255, 104/255, "ADD")
      end
    end

    -- Right Blade 5 Overhanging Buff Gems (shown ONLY when active/learned!)
    for i = 1, 5 do
      local slot = GEO.GEM_SLOTS[i]
      local val = gemVals[i]
      local showGem = false
      local opacity = 1
      if i == 1 then
        if st.bootHeldVis > 0.02 then showGem = true; opacity = CORE.outCubic(st.bootHeldVis) end
      elseif i == 5 then
        if val or st.poisonCoat then showGem = true end
      else
        if val ~= nil then showGem = true end
      end
      if showGem then
        local gx, gy = rx + slot.dx, wy + slot.dy
        local flash = gemFlashes[i] or 0
        local mul = 1 + 0.19 * flash + 0.045 * warnPulse
        CORE.drawSprite(slot.tex, 26, gx, gy, slot.w * mul, slot.h * mul, opacity * master, 0, 1, 1, 1, "BLEND")
        if flash > 0.01 then
          drawCell("JuiceRogueAsh", 28, gx - 1, gy + 5, 31, 31, 0.86 * flash * master, 2, 2, 3, false, slot.r, slot.g, slot.b, "ADD")
        end
        if val and (i == 5 or val < 10.0) then
          local txt = (i == 5) and ("x" .. tostring(val)) or format("%.1f", max(0.1, val))
          CORE.drawLabel(txt, gx + 17, gy + 1, 20, slot.r, slot.g, slot.b, opacity * master, CORE.V5.JUICY_FONT, "THICKOUTLINE", "LEFT")
        end
      end
    end

    -- Boot Knife discount fold streak when spent on finisher
    if st.discountFoldAge >= 0 then
      local u = CORE.clamp01(st.discountFoldAge / 0.26)
      local ax, ay = rx + GEO.GEM_SLOTS[1].dx, wy + GEO.GEM_SLOTS[1].dy
      local bx, by = rx + GEO.GEM_SLOTS[3].dx, wy + GEO.GEM_SLOTS[3].dy
      local sx = ax + (bx - ax) * u + 12 * sin(pi * u)
      local sy = ay + (by - ay) * u
      local c = GEO.GEM_SLOTS[1]
      CORE.V5.drawRotatedSprite("JuiceRogueStreak", 30, sx, sy, 47, 33, sin(u * pi) * master, -67 * pi / 180, c.r, c.g, c.b, "ADD")
    end

    -- Straight Energy Bar Option A (Forged Trough, y = -149, hidden while Stealthed per play.py)
    local ribA = (1 - stealth) * master
    if ribA > 0.005 then
      local ry = -149
      drawStraightEnergyBar(0, ry, 274, 34, st.energyFrac, sliceRem ~= nil, st.nearCap, ribA, clk)
      if sliceRem then
        local sz = 34 + 10 * sliceFlashP
        CORE.drawSprite("JuiceRogueGemSlice", 26, -133, ry, sz, sz, ribA, 0, 1, 1, 1, "BLEND")
        if sliceFlashP > 0.01 then
          drawCell("JuiceRogueAsh", 27, -139, ry + 5, 42, 42, sliceFlashP * ribA, 2, 2, 3, false, 1, 229/255, 167/255, "ADD")
        end
        if sliceRem <= 6.0 then
          CORE.drawLabel(format("%.1f", max(0.1, sliceRem)), -157, ry, 21, 1, 205/255, 128/255, ribA, CORE.V5.JUICY_FONT, "THICKOUTLINE", "RIGHT")
        end
      end
    end

    -- Death Mark Seal at (0, +169)
    if markRem then
      local ms = (1 + 0.16 * pulseEnv(st.markSnapAge, 0.04, 0.10, 0.28)) * (1 - 0.08 * CORE.clamp01((2 - markRem) / 2))
      CORE.drawSprite("JuiceRogueSeal", 26, 0, 169, 92 * ms, 78 * ms, master, 0, 1, 1, 1, "BLEND")
      CORE.drawLabel(format("%.1f", max(0.1, markRem)), 0, 169, 22, 1, 198/255, 203/255, master, CORE.V5.JUICY_FONT, "THICKOUTLINE", "CENTER")
    end

  elseif style == "conduit" then
    -- Style B: Lower Conduit (open sides, 5 ruby CP pips on y = -145, Energy ribbon at y = -166)
    local ribA = (1 - stealth * 0.7) * master
    for i = 1, cpCount do
      local px = -64 + (i - 1) * 32
      local mul = (cpCount >= 5) and (1 + 0.03 * sin(clk * 6 - i * 0.6)) or 1
      CORE.drawSprite("JuiceRogueCpPip", 26, px, -145, 26 * mul, 24 * mul, master, 0, 1, 1, 1, "BLEND")
    end
    drawStraightEnergyBar(0, -166, 238, 30, st.energyFrac, sliceRem ~= nil, st.nearCap, ribA, clk)
    if sliceRem then
      CORE.drawSprite("JuiceRogueGemSlice", 26, -132, -166, 28, 28, ribA, 0, 1, 1, 1, "BLEND")
      if sliceRem <= 6.0 then
        CORE.drawLabel(format("%.1f", max(0.1, sliceRem)), -102, -209, 19, 1, 205/255, 128/255, ribA, CORE.V5.JUICY_FONT, "THICKOUTLINE", "CENTER")
      end
    end
    -- Compact buff gems along lower upkeep line
    local xs = { 165, -34, 34, 102, 136 }
    for i = 1, 5 do
      local slot = GEO.GEM_SLOTS[i]
      local val = gemVals[i]
      local show = (i == 1 and st.bootHeldVis > 0.02) or (i == 5 and (val or st.poisonCoat)) or (i ~= 1 and i ~= 5 and val ~= nil)
      if show then
        local gy = (i == 1) and -155 or -187
        CORE.drawSprite(slot.tex, 26, xs[i], gy, slot.w * 0.85, slot.h * 0.85, master, 0, 1, 1, 1, "BLEND")
        if val and (i == 5 or val < 10.0) then
          local txt = (i == 5) and ("x" .. tostring(val)) or format("%.1f", max(0.1, val))
          CORE.drawLabel(txt, xs[i], gy - 22, 18, slot.r, slot.g, slot.b, master, CORE.V5.JUICY_FONT, "THICKOUTLINE", "CENTER")
        end
      end
    end
    if markRem then
      CORE.drawSprite("JuiceRogueSeal", 26, -165, -158, 72, 62, master, 0, 1, 1, 1, "BLEND")
      CORE.drawLabel(format("%.1f", max(0.1, markRem)), -165, -158, 20, 1, 198/255, 203/255, master, CORE.V5.JUICY_FONT, "THICKOUTLINE", "CENTER")
    end

  else
    -- Style C: Minimalist HyperHDR (no permanent wings; straight Energy bar at -143, 5 small ruby teeth at -158)
    local ribA = (1 - stealth * 0.7) * master
    drawStraightEnergyBar(0, -143, 186, 24, st.energyFrac, sliceRem ~= nil, st.nearCap, ribA, clk)
    for i = 1, cpCount do
      CORE.drawSprite("JuiceRogueCpPip", 26, -48 + (i - 1) * 24, -158, 18, 17, master, 0, 1, 1, 1, "BLEND")
    end
    if bootRem then
      CORE.drawSprite("JuiceRogueGemBoot", 26, 114, -143, 24, 18, master, 0, 1, 1, 1, "BLEND")
      CORE.drawLabel(format("%.1f", max(0.1, bootRem)), 142, -143, 17, 186/255, 251/255, 249/255, master, CORE.V5.JUICY_FONT, "THICKOUTLINE", "LEFT")
    end
    if sliceRem and sliceRem <= 6.0 then
      CORE.drawLabel(format("%.1f", max(0.1, sliceRem)), -102, -196, 17, 1, 205/255, 128/255, ribA, CORE.V5.JUICY_FONT, "THICKOUTLINE", "CENTER")
    end
    if garroteRem and garroteRem < 10.0 then
      CORE.drawLabel(format("%.1f", max(0.1, garroteRem)), -34, -196, 17, 1, 196/255, 209/255, master, CORE.V5.JUICY_FONT, "THICKOUTLINE", "CENTER")
    end
    if ruptureRem and ruptureRem < 10.0 then
      CORE.drawLabel(format("%.1f", max(0.1, ruptureRem)), 34, -196, 17, 1, 188/255, 165/255, master, CORE.V5.JUICY_FONT, "THICKOUTLINE", "CENTER")
    end
    if hemoRem and hemoRem < 10.0 then
      CORE.drawLabel(format("%.1f", max(0.1, hemoRem)), 102, -196, 17, 232/255, 199/255, 1, master, CORE.V5.JUICY_FONT, "THICKOUTLINE", "CENTER")
    end
    if markRem then
      CORE.drawSprite("JuiceRogueSeal", 26, -155, -157, 56, 48, master, 0, 1, 1, 1, "BLEND")
      CORE.drawLabel(format("%.1f", max(0.1, markRem)), -155, -157, 18, 1, 198/255, 203/255, master, CORE.V5.JUICY_FONT, "THICKOUTLINE", "CENTER")
    end
  end

  -- 4. Pick Pocket 22-Coin Spinning Fountain (strictly outer flanks |x| >= 236, never inside 250x250 center!)
  if st.coinRainAge >= 0 and st.coinRainAge <= 1.48 then
    local age = st.coinRainAge
    for i, c in ipairs(GEO.COINS) do
      local tc = age - c[7]
      if tc > 0 and tc < c[8] then
        local cx = c[1] + c[3] * tc + 9 * sin(tc * 5.4 + i)
        if c[1] < 0 then cx = min(cx, -236) else cx = max(cx, 236) end
        local cy = c[2] + c[4] * tc - 0.5 * c[5] * tc * tc
        if cy >= -365 and cy <= 360 then
          local ca = CORE.clamp01(tc / 0.045) * (CORE.clamp01((1 - tc / c[8]) / 0.28) ^ 1.25) * master
          local fk = (c[10] + floor(tc * c[9])) % 4
          drawCell("JuiceRogueCoin", 36, cx, cy, c[6] * 1.10, c[6] * 1.10, ca, 2, 2, fk, false, 1, 1, 1, "BLEND")
          if ((tc * c[9] + c[10]) % 2) < 0.20 then
            drawCell("JuiceRogueAsh", 37, cx - 3, cy + 5, c[6] * 0.85, c[6] * 0.85, ca * 0.83, 2, 2, 3, false, 1, 232/255, 138/255, "ADD")
          end
        end
      end
    end
  end

  CORE.endDraw()
end
