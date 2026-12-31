-- FantasyForce Field Medic's Satchel (First Aid UI): custom hand-painted Classic Warcraft First Aid crafting
-- window replacing Blizzard's TradeSkillFrame / ProfessionsFrame ONLY for First Aid (never Cooking, Alchemy,
-- Enchanting, Tailoring, etc.) via zero-taint hiddenHost reparenting, with 1-click Blizzard UI fallback +
-- reopen icon, live Cloth-in-Bags utility strip, smart highest-level relevant recipe ranking, dual Classic &
-- Retail/12.0 TradeSkill API support, standalone /ffaid secure opener, and 0-idle-CPU pure-Lua mending animations.
-- Nothing of the game's is written to (saved Blizzard parents & hooked frames live strictly in local Lua tables;
-- ESC closes via ui.closeOnEscape override binding, never UISpecialFrames).
-- Plain Lua 5.1; all WoW Forever API returns are guarded against secret values and combat lockdown.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx then return end
local x, ui = ns.ffx, ns.ff.ui
local try, str, print_, after = ns.try, ns.str, ns.print, ns.after
local num = x.num
local floor, ceil, max, min, sin, cos, exp, abs, pi = math.floor, math.ceil, math.max, math.min, math.sin, math.cos, math.exp, math.abs, math.pi
local type, pairs, ipairs, next, pcall, tostring, tonumber = type, pairs, ipairs, next, pcall, tostring, tonumber

local FA = {}
ns.firstAidUI = FA

FA.ICON = "Interface\\Icons\\Spell_Holy_SealOfSacrifice"
FA.BG_TEX = "Interface\\AddOns\\FantasyForce\\Media\\AidBg"
FA.SIGN_TEX = "Interface\\AddOns\\FantasyForce\\Media\\AidSign"
FA.CREST_TEX = "Interface\\AddOns\\FantasyForce\\Media\\AidCrest"
FA.DANGLE_TEX = "Interface\\AddOns\\FantasyForce\\Media\\AidDangle"
FA.GLOW_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FavorGlow"
FA.RING_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FavorRing"
FA.TWINKLE_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FavorTwinkle"

FA.WIN_W, FA.WIN_H = 840, 592
FA.SAFE_L, FA.SAFE_R = 14, 826
FA.LIST_ROWS, FA.LIST_ROW_H, FA.LIST_ROW_GAP = 16, 24, 1
FA.MAX_REAGENTS = 6

-- Base offsets for topper sign & hanging charm (used by animations to restore rest pose)
local SIGN_BASE_X, SIGN_BASE_Y = 0, -18
local DANGLE_BASE_X, DANGLE_BASE_Y = 24, -6
local FA_ACCENT = { 0.902, 0.314, 0.314 }

-- Classic / Forever bandage cloths, highest tier first
FA.CLOTHS = {
  { id = 14047, name = "Runecloth",       short = "Runecloth", icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01", heavy = "Heavy Runecloth Bandage", regular = "Runecloth Bandage" },
  { id = 4338,  name = "Mageweave Cloth", short = "Mageweave", icon = "Interface\\Icons\\INV_Fabric_Mageweave_01",  heavy = "Heavy Mageweave Bandage", regular = "Mageweave Bandage" },
  { id = 4306,  name = "Silk Cloth",      short = "Silk",      icon = "Interface\\Icons\\INV_Fabric_Silk_01",       heavy = "Heavy Silk Bandage",      regular = "Silk Bandage" },
  { id = 2592,  name = "Wool Cloth",      short = "Wool",      icon = "Interface\\Icons\\INV_Fabric_Wool_01",       heavy = "Heavy Wool Bandage",      regular = "Wool Bandage" },
  { id = 2589,  name = "Linen Cloth",     short = "Linen",     icon = "Interface\\Icons\\INV_Fabric_Linen_01",      heavy = "Heavy Linen Bandage",     regular = "Linen Bandage" },
}

-- Curated Classic + Forever First Aid recipe ranking & concise heal/cure lines
local CATALOG = {
  ["heavy runecloth bandage"] = { rank = 130, cloth = 14047, bandage = true,  summary = "Heals 2000 over 8 sec" },
  ["powerful anti-venom"]     = { rank = 120, cloth = nil,   bandage = false, summary = "Cures poison up to lvl 60" },
  ["runecloth bandage"]       = { rank = 110, cloth = 14047, bandage = true,  summary = "Heals 1360 over 8 sec" },
  ["heavy mageweave bandage"] = { rank = 100, cloth = 4338,  bandage = true,  summary = "Heals 1104 over 8 sec" },
  ["strong anti-venom"]       = { rank = 90,  cloth = nil,   bandage = false, summary = "Cures poison up to lvl 35" },
  ["mageweave bandage"]       = { rank = 80,  cloth = 4338,  bandage = true,  summary = "Heals 800 over 8 sec" },
  ["heavy silk bandage"]      = { rank = 70,  cloth = 4306,  bandage = true,  summary = "Heals 640 over 8 sec" },
  ["silk bandage"]            = { rank = 60,  cloth = 4306,  bandage = true,  summary = "Heals 400 over 8 sec" },
  ["heavy wool bandage"]      = { rank = 50,  cloth = 2592,  bandage = true,  summary = "Heals 301 over 7 sec" },
  ["anti-venom"]              = { rank = 45,  cloth = nil,   bandage = false, summary = "Cures poison up to lvl 25" },
  ["wool bandage"]            = { rank = 40,  cloth = 2592,  bandage = true,  summary = "Heals 161 over 7 sec" },
  ["heavy linen bandage"]     = { rank = 30,  cloth = 2589,  bandage = true,  summary = "Heals 114 over 6 sec" },
  ["linen bandage"]           = { rank = 20,  cloth = 2589,  bandage = true,  summary = "Heals 66 over 6 sec" },
}

local SKILL_PRIO = { optimal = 4, medium = 3, easy = 2, trivial = 1 }

-- Modern Forever Slate Field Medic palette (medic crimson accent #e65050)
local STYLE = {
  trayFill     = { 0.059, 0.071, 0.094, 0.98 },
  rightFill    = { 0.086, 0.102, 0.137, 0.98 },
  trayEdge     = { 0.153, 0.176, 0.227, 1.00 },
  rightEdge    = { 0.157, 0.184, 0.243, 1.00 },
  bannerBg     = { 0.086, 0.102, 0.137, 0.00 },
  bannerRule   = { 0.157, 0.188, 0.251, 1.00 },
  crimsonBar   = { 0.902, 0.314, 0.314, 1.00 },
  emeraldBar   = { 0.427, 0.890, 0.596, 1.00 },
  goldBar      = { 0.902, 0.314, 0.314, 1.00 },
  rowOdd       = { 0.059, 0.071, 0.094, 0.00 },
  rowEven      = { 0.078, 0.094, 0.125, 0.35 },
  rowLine      = { 0.133, 0.157, 0.212, 0.30 },
  regRowFill   = { 0.047, 0.059, 0.078, 0.96 },
  regRowEdge   = { 0.141, 0.169, 0.220, 1.00 },
  hoverFill    = { 1.00, 1.00, 1.00, 0.05 },
  pickFill     = { 0.902, 0.314, 0.314, 0.16 },
  pickEdge     = { 0.902, 0.314, 0.314, 0.85 },
  secHead      = { 0.082, 0.098, 0.133, 0.98 },
  goldTitle    = { 0.949, 0.957, 0.976 },
  ivory        = { 0.902, 0.922, 0.961 },
  softSilver   = { 0.612, 0.651, 0.729 },
  mutedDim     = { 0.549, 0.584, 0.651 },
  emeraldText  = { 0.427, 0.890, 0.596 },
  coralText    = { 1.000, 0.490, 0.439 },
  pillActive   = { fill = { 0.20, 0.10, 0.12, 0.98 }, edge = { 0.902, 0.314, 0.314, 0.94 }, text = { 0.98, 0.98, 1.00 } },
  pillIdle     = { fill = { 0.086, 0.102, 0.137, 0.96 }, edge = { 0.180, 0.212, 0.278, 0.96 }, text = { 0.76, 0.80, 0.88 } },
  clothReady   = { fill = { 0.094, 0.114, 0.153, 0.96 }, edge = { 0.200, 0.235, 0.310, 0.96 }, text = { 0.88, 0.91, 0.96 }, count = { 0.96, 0.82, 0.50 } },
  clothPicked  = { fill = { 0.22, 0.10, 0.12, 0.98 }, edge = { 0.902, 0.314, 0.314, 0.98 }, text = { 0.98, 0.98, 1.00 }, count = { 1.00, 0.92, 0.56 } },
  clothEmpty   = { fill = { 0.063, 0.075, 0.102, 0.92 }, edge = { 0.145, 0.173, 0.227, 0.88 }, text = { 0.58, 0.63, 0.72 }, count = { 0.58, 0.63, 0.72 } },
  btnPrimary   = { fill = { 0.42, 0.14, 0.15, 0.98 }, edge = { 0.902, 0.314, 0.314, 0.96 }, text = { 0.98, 0.98, 1.00 } },
  btnEmerald   = { fill = { 0.110, 0.133, 0.180, 0.98 }, edge = { 0.251, 0.294, 0.380, 0.96 }, text = { 0.92, 0.94, 0.98 } },
  btnBronze    = { fill = { 0.094, 0.114, 0.153, 0.98 }, edge = { 0.212, 0.247, 0.322, 0.96 }, text = { 0.90, 0.93, 0.98 } },
  btnDisabled  = { fill = { 0.071, 0.082, 0.110, 0.92 }, edge = { 0.145, 0.173, 0.227, 0.86 }, text = { 0.58, 0.63, 0.72 } },
  badgeReady   = { fill = { 0.07, 0.16, 0.12, 0.94 }, edge = { 0.24, 0.52, 0.36, 0.88 }, text = { 0.427, 0.890, 0.596 } },
  badgeZero    = { fill = { 0.094, 0.114, 0.153, 0.92 }, edge = { 0.20, 0.24, 0.31, 0.88 }, text = { 0.66, 0.71, 0.79 } },
  badgeShort   = { fill = { 0.20, 0.09, 0.10, 0.94 }, edge = { 0.62, 0.26, 0.26, 0.88 }, text = { 1.000, 0.490, 0.439 } },
  diff = {
    optimal = { label = "Optimal", fill = { 0.20, 0.12, 0.07, 0.94 }, edge = { 0.70, 0.42, 0.18, 0.88 }, text = { 1.00, 0.64, 0.34 } },
    medium  = { label = "Medium",  fill = { 0.18, 0.16, 0.07, 0.94 }, edge = { 0.64, 0.56, 0.22, 0.88 }, text = { 0.95, 0.84, 0.34 } },
    easy    = { label = "Easy",    fill = { 0.07, 0.16, 0.11, 0.94 }, edge = { 0.24, 0.54, 0.36, 0.88 }, text = { 0.427, 0.890, 0.596 } },
    trivial = { label = "Trivial", fill = { 0.10, 0.12, 0.16, 0.94 }, edge = { 0.24, 0.28, 0.36, 0.88 }, text = { 0.66, 0.71, 0.79 } },
  },
}

local TOAST_RGB = {
  [0] = { 0.82, 0.82, 0.82 },
  [1] = { 1.00, 0.95, 0.82 },
  [2] = { 0.58, 0.98, 0.64 },
  [3] = { 0.56, 0.84, 1.00 },
  [4] = { 0.88, 0.68, 1.00 },
  [5] = { 1.00, 0.76, 0.42 },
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

local function setTexIfChanged(tex, path)
  if not tex then return end
  if tex._ffLastTex ~= path then
    tex._ffLastTex = path
    tex:SetTexture(path)
  end
end

local function setDesatIfChanged(tex, desat)
  if not tex or type(tex.SetDesaturated) ~= "function" then return end
  local flag = desat and true or false
  if tex._ffLastDesat ~= flag then
    tex._ffLastDesat = flag
    try(tex.SetDesaturated, tex, flag)
  end
end

local function getItemCount(id)
  if not id then return 0 end
  local fn = (type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount
  if type(fn) ~= "function" then return 0 end
  return max(0, floor(safeNum(try(fn, id, false), 0)))
end

local function getItemCountCached(id, cache)
  if ns.btnSkin and ns.btnSkin.getBagCount then
    return ns.btnSkin.getBagCount(id, cache)
  end
  if not id then return 0 end
  if cache then
    local v = cache[id]
    if v ~= nil then return v end
    v = getItemCount(id)
    cache[id] = v
    return v
  end
  return getItemCount(id)
end

local function parseItemId(link)
  local s = safeStr(link)
  if s == "" then return nil end
  local id = tonumber(s:match("Hitem:(%d+)"))
  if id then return id end
  if x.parseLink then
    local parsed = try(x.parseLink, s)
    if type(parsed) == "number" then return parsed end
  end
  return nil
end

local function parseSpellId(link)
  local s = safeStr(link)
  if s == "" then return nil end
  return tonumber(s:match("Henchant:(%d+)")) or tonumber(s:match("Hspell:(%d+)"))
end

local itemInfoCache = {}
FA._itemInfoCache = itemInfoCache

local function getItemInfoSafe(id)
  if not id then return nil end
  local c = itemInfoCache[id]
  if c then
    return c[1], c[2], c[3], c[4], c[5], c[6]
  end
  local fn = (type(C_Item) == "table" and C_Item.GetItemInfo) or GetItemInfo
  if type(fn) ~= "function" then return nil end
  local name, link, quality, ilvl, reqLevel, _, _, _, _, icon = try(fn, id)
  if isSecret(name) then name = nil end
  if isSecret(link) then link = nil end
  if isSecret(quality) then quality = nil end
  if isSecret(ilvl) then ilvl = nil end
  if isSecret(icon) then icon = nil end
  if name and name ~= "" then
    itemInfoCache[id] = { name, link, quality, ilvl, reqLevel, icon }
  end
  return name, link, quality, ilvl, reqLevel, icon
end

local function clickSound()
  local kit = type(SOUNDKIT) == "table" and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856
  try(PlaySound, kit, "SFX")
end

-- ------------------------------------------- Zero-taint Blizzard frame override --
-- Zero-mutation Blizzard frame hiding: NEVER calls SetParent/ClearAllPoints/SetPoint on Blizzard UIPanels
-- (avoids WoW 12.0 C++ UIPanel crashes and OnHide -> CloseCraft()/CloseTradeSkill() instant-close chains), nor
-- SetFrameStrata (it buried the game's skill bars). One helper and one store with the studios and Cooking: BtnSkin.lua.
local hookedFrames = {}
local reparenting = false

FA.atFirstAid = false
FA.blizzardFallback = false
FA.sessionCrafted = 0
FA.lastCraftRecipe = nil

local function inPieOrSecureClick()
  return (type(ns.rpWheel) == "table" and ns.rpWheel.isOpen and true)
    or (type(ns.ff) == "table" and ns.ff._inSecureClick and true) or false
end

function FA.hideBlizzard(frame, force) return ns.btnSkin.hideBlizzard(frame, "firstAid", force) end
function FA.restoreBlizzard(frame) return ns.btnSkin.restoreBlizzard(frame, "firstAid") end
function FA.isHidden(frame) return ns.btnSkin.isBlizzardHidden(frame, "firstAid") end

local function restoreAllBlizzard()
  FA.restoreBlizzard(TradeSkillFrame)
  FA.restoreBlizzard(ProfessionsFrame)
end

-- Identify currently open profession safely (Classic GetTradeSkillLine OR Retail/12.0 C_TradeSkillUI).
function FA.currentProfession()
  local name, skill, maxSkill
  if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetBaseProfessionInfo) == "function" then
    local info = try(C_TradeSkillUI.GetBaseProfessionInfo)
    if type(info) == "table" and not isSecret(info) then
      local pn = safeStr(info.professionName)
      if pn ~= "" then
        name = pn
        skill = safeNum(info.skillLevel, 0)
        maxSkill = safeNum(info.maxSkillLevel, 0)
      end
    end
  end
  if (not name or name == "") and type(GetTradeSkillLine) == "function" then
    local ln, ls, lm = try(GetTradeSkillLine)
    local pn = safeStr(ln)
    if pn ~= "" then
      name = pn
      skill = safeNum(ls, 0)
      maxSkill = safeNum(lm, 0)
    end
  end
  if (not name or name == "") and type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetChildProfessionInfo) == "function" then
    local info = try(C_TradeSkillUI.GetChildProfessionInfo)
    if type(info) == "table" and not isSecret(info) then
      local pn = safeStr(info.professionName)
      if pn ~= "" then
        name = pn
        skill = safeNum(info.skillLevel, 0)
        maxSkill = safeNum(info.maxSkillLevel, 0)
      end
    end
  end
  if not name or name == "" then return nil, 0, 0 end
  return name, skill or 0, maxSkill or 0
end

-- FA.currentProfession with the skill as it is this moment (BtnSkin.lua's liveSkill).
function FA.readSkill()
  local prof, skill, maxSkill = FA.currentProfession()
  if prof then skill, maxSkill = ns.btnSkin.liveSkill(prof, skill, maxSkill) end
  return prof, skill, maxSkill
end

function FA.isFirstAidOpen()
  local prof = FA.currentProfession()
  return type(prof) == "string" and prof:lower() == "first aid"
end

function FA.replacesFirstAid()
  if ns.ff and ns.ff.useBlizzardProfFrames and ns.ff.useBlizzardProfFrames() then return false end
  return not (type(FantasyForceCharDB) == "table" and FantasyForceCharDB.firstAidUiReplace == false)
end

local function activeBlizzardFrames()
  local out = {}
  if type(TradeSkillFrame) == "table" then out[#out + 1] = TradeSkillFrame end
  if type(ProfessionsFrame) == "table" then out[#out + 1] = ProfessionsFrame end
  return out
end

local function isHeldOut()
  if not (ns.btnSkin and ns.btnSkin.professionsHeld and ns.btnSkin.professionsHeld()) then return false end
  local keep = ns.btnSkin.professionsHeldKeep and ns.btnSkin.professionsHeldKeep() or nil
  return keep ~= "firstaid"
end

local function shouldOverride()
  return FA.atFirstAid and FA.isFirstAidOpen() and FA.replacesFirstAid() and (not FA.blizzardFallback) and (not inCombat())
    and not isHeldOut() -- K: blocked unless kept
end

local function watchBlizzardFrame(frame)
  if type(frame) ~= "table" or hookedFrames[frame] or type(frame.HookScript) ~= "function" then return end
  hookedFrames[frame] = true
  pcall(frame.HookScript, frame, "OnShow", function(self)
    if shouldOverride() then
      FA.hideBlizzard(self, true)
      local fromPie = ns.btnSkin.isFromPie()
      local gen = ns.btnSkin.profGen and ns.btnSkin.profGen() or 0
      after(0, function()
        if ns.btnSkin.profGen and ns.btnSkin.profGen() ~= gen then return end
        if shouldOverride() then
          FA.hideBlizzard(self, true)
          if not FA.isOpen() then FA.open(fromPie) end
        end
      end)
    end
  end)
end

local function enforceOverride(force)
  if not shouldOverride() then return false end
  local any = false
  for _, bf in ipairs(activeBlizzardFrames()) do
    watchBlizzardFrame(bf)
    if try(bf.IsShown, bf) == true or FA.isHidden(bf) then
      if FA.hideBlizzard(bf, force) then any = true end
    end
  end
  return any
end

-- ------------------------------------------ Dual-API Recipe Reader & Smart Sort --
function FA.clothCounts(countCache)
  local out = {}
  for _, c in ipairs(FA.CLOTHS) do
    out[c.id] = getItemCountCached(c.id, countCache)
  end
  return out
end

local function enrichRecipe(r, preIlvl)
  local low = safeStr(r.name):lower()
  local cat = CATALOG[low]
  r.isBandage = (cat and cat.bandage) or (low:find("bandage", 1, true) ~= nil)
  r.isSkillUp = (r.skillType == "optimal" or r.skillType == "medium" or r.skillType == "easy")
  r.clothId = cat and cat.cloth or nil
  if not r.clothId and type(r.reagents) == "table" then
    for _, reg in ipairs(r.reagents) do
      for _, c in ipairs(FA.CLOTHS) do
        if reg.id == c.id then r.clothId = c.id break end
      end
      if r.clothId then break end
    end
  end
  if cat then
    r.tierRank = cat.rank
    r.summary = (safeStr(r.desc) ~= "" and r.desc) or cat.summary
  else
    -- Fallback tier rank for any custom WoW Forever First Aid recipes
    local ilvl = preIlvl
    if ilvl == nil and r.itemID then
      local _, _, _, il2 = getItemInfoSafe(r.itemID)
      ilvl = il2
    end
    local bonus = low:find("heavy", 1, true) and 15 or 0
    if low:find("anti-venom", 1, true) or low:find("salve", 1, true) then bonus = bonus + 10 end
    r.tierRank = (safeNum(ilvl, 0) * 2) + bonus
    r.summary = safeStr(r.desc) ~= "" and r.desc or (r.isBandage and "Restores health over time" or "First Aid remedy")
  end
  -- Compute numAvailable cleanly from reagents when API returns nil
  if r.numAvailable == nil then
    local best = nil
    for _, reg in ipairs(r.reagents or {}) do
      local need = max(1, safeNum(reg.count, 1))
      local have = safeNum(reg.have, 0)
      local n = floor(have / need)
      best = best and min(best, n) or n
    end
    r.numAvailable = best or 0
  end
  r.numAvailable = max(0, floor(safeNum(r.numAvailable, 0)))
  FA.rebuildSearchKey(r)
  return r
end

function FA.rebuildSearchKey(r)
  if not r then return "" end
  local parts = { safeStr(r.name):lower(), safeStr(r.summary):lower() }
  for _, reg in ipairs(r.reagents or {}) do
    local rn = safeStr(reg.name)
    if rn ~= "" then parts[#parts + 1] = rn:lower() end
  end
  local key = table.concat(parts, "\n")
  r._searchKey = key
  return key
end

local function clothFallback(id)
  if not id then return nil, nil end
  for _, c in ipairs(FA.CLOTHS) do
    if c.id == id then return c.name, c.icon end
  end
  return nil, nil
end

local function resolveAidReagent(id, liveName, liveIcon, fallbackIdx, liveLink)
  local fbName, fbIcon = clothFallback(id)
  if ns.btnSkin and ns.btnSkin.itemInfo then
    local nm, ic, link = ns.btnSkin.itemInfo(id, fbName or ("Reagent " .. tostring(fallbackIdx or 1)), fbIcon or x.QUESTION_ICON, liveName, liveIcon, liveLink)
    return nm, ic, link
  end
  local nm = safeStr(liveName)
  local ic = (not isSecret(liveIcon) and liveIcon and liveIcon ~= "") and liveIcon or nil
  local link = ""
  if id and (nm == "" or not ic) then
    local gn, gl, _, _, _, gi = getItemInfoSafe(id)
    if nm == "" and safeStr(gn) ~= "" then nm = safeStr(gn) end
    if not ic and gi then ic = gi end
    if safeStr(gl) ~= "" then link = safeStr(gl) end
  end
  if nm == "" then nm = fbName or (id and ("Item " .. tostring(id)) or ("Reagent " .. tostring(fallbackIdx or 1))) end
  return nm, ic or fbIcon or x.QUESTION_ICON, link
end

local function readClassicRecipes(countCache, toolCache)
  if type(GetNumTradeSkills) ~= "function" or type(GetTradeSkillInfo) ~= "function" then return nil end
  local total = floor(safeNum(try(GetNumTradeSkills), 0))
  if total <= 0 then return {}, 0 end
  local list = {}
  local header = ""
  for i = 1, total do
    local name, skillType, numAvail = try(GetTradeSkillInfo, i)
    name = safeStr(name)
    skillType = safeStr(skillType)
    if skillType == "header" or skillType == "subheader" then
      header = name
    elseif name ~= "" then
      local itemLink = type(GetTradeSkillItemLink) == "function" and safeStr(try(GetTradeSkillItemLink, i)) or ""
      local recipeLink = type(GetTradeSkillRecipeLink) == "function" and safeStr(try(GetTradeSkillRecipeLink, i)) or ""
      local itemID = parseItemId(itemLink)
      local recipeID = parseSpellId(recipeLink)
      local icon = type(GetTradeSkillIcon) == "function" and try(GetTradeSkillIcon, i) or nil
      local itemQ, itemIlvl, itemIcon
      if itemID then
        local _, _, q, il, _, ic = getItemInfoSafe(itemID)
        itemQ, itemIlvl, itemIcon = q, il, ic
      end
      if isSecret(icon) or not icon or icon == "" then
        icon = itemIcon or FA.ICON
      end
      local desc = "" -- avoid WoW 12.0 Classic DB2 GetTradeSkillDescription C++ crash
      local quality = itemQ
      local reagents = {}
      local nReg = type(GetTradeSkillNumReagents) == "function" and floor(safeNum(try(GetTradeSkillNumReagents, i), 0)) or 0
      for j = 1, nReg do
        local rName, rTex, rCount, rHave = try(GetTradeSkillReagentInfo, i, j)
        local rLink = type(GetTradeSkillReagentItemLink) == "function" and safeStr(try(GetTradeSkillReagentItemLink, i, j)) or ""
        local rId = parseItemId(rLink)
        local need = max(1, floor(safeNum(rCount, 1)))
        local have = rId and getItemCountCached(rId, countCache) or max(0, floor(safeNum(rHave, 0)))
        local nm, ic, lk = resolveAidReagent(rId, rName, rTex, j, rLink)
        rLink = (rLink ~= "") and rLink or safeStr(lk)
        if not rId and rLink ~= "" then rId = parseItemId(rLink) end
        reagents[#reagents + 1] = {
          index = j,
          id = rId,
          name = nm,
          icon = ic,
          count = need,
          have = have,
          link = rLink,
        }
      end
      local normSkill = SKILL_PRIO[skillType] and skillType or "trivial"
      list[#list + 1] = enrichRecipe({
        api = "classic",
        index = i,
        header = header,
        recipeID = recipeID,
        itemID = itemID,
        name = name,
        skillType = normSkill,
        numAvailable = isSecret(numAvail) and nil or tonumber(numAvail),
        icon = icon,
        quality = safeNum(quality, 1),
        desc = desc,
        itemLink = itemLink,
        recipeLink = recipeLink,
        reagents = reagents,
        tools = nil,
      }, itemIlvl)
    end
  end
  return list, total
end

local DIFF_FROM_NUM = { [0] = "optimal", [1] = "medium", [2] = "easy", [3] = "trivial" }

local function readModernRecipes(countCache, toolCache)
  if type(C_TradeSkillUI) ~= "table" or type(C_TradeSkillUI.GetAllRecipeIDs) ~= "function" then return nil end
  local ids = try(C_TradeSkillUI.GetAllRecipeIDs)
  if type(ids) ~= "table" then return nil end
  local list, cats = {}, {}
  for idx, id in ipairs(ids) do
    local info = type(C_TradeSkillUI.GetRecipeInfo) == "function" and try(C_TradeSkillUI.GetRecipeInfo, id) or nil
    if type(info) == "table" and not isSecret(info) and info.learned ~= false then
      local name = safeStr(info.name)
      if name ~= "" then
        local schem = type(C_TradeSkillUI.GetRecipeSchematic) == "function" and try(C_TradeSkillUI.GetRecipeSchematic, id, false) or nil
        if isSecret(schem) then schem = nil end
        local itemID = (type(schem) == "table" and safeNum(schem.outputItemID, nil)) or safeNum(info.itemID, nil)
        local _, itemLink, quality, itemIlvl, _, itemIcon = getItemInfoSafe(itemID)
        if (not itemLink or itemLink == "") and type(C_TradeSkillUI.GetRecipeItemLink) == "function" then
          itemLink = safeStr(try(C_TradeSkillUI.GetRecipeItemLink, id))
        end
        local icon = (not isSecret(info.icon) and info.icon and info.icon ~= "") and info.icon or itemIcon or FA.ICON
        local diff = safeStr(info.difficulty)
        if not SKILL_PRIO[diff] then
          diff = DIFF_FROM_NUM[safeNum(info.relativeDifficulty, 3)] or "trivial"
        end
        local desc = "" -- avoid WoW 12.0 Classic DB2 GetRecipeDescription C++ crash
        local reagents = {}
        if type(schem) == "table" and not isSecret(schem.reagentSlotSchematics) and type(schem.reagentSlotSchematics) == "table" then
          for _, slot in ipairs(schem.reagentSlotSchematics) do
            if type(slot) == "table" and not isSecret(slot) and (isSecret(slot.required) or slot.required ~= false)
              and not isSecret(slot.reagents) and type(slot.reagents) == "table"
              and type(slot.reagents[1]) == "table" and not isSecret(slot.reagents[1]) then
              local rid = safeNum(slot.reagents[1].itemID, nil)
              if rid then
                local rIdx = #reagents + 1
                local rName, rIcon, rLink = resolveAidReagent(rid, nil, nil, rIdx)
                reagents[rIdx] = {
                  index = rIdx,
                  id = rid,
                  name = rName,
                  icon = rIcon,
                  count = max(1, floor(safeNum(slot.quantityRequired, 1))),
                  have = getItemCountCached(rid, countCache),
                  link = rLink,
                }
              end
            end
          end
        end
        local header, headerPath = ns.btnSkin.recipeCategory(info.categoryID, cats)
        list[#list + 1] = enrichRecipe({
          api = "modern",
          index = idx,
          header = header,
          headerPath = headerPath,
          recipeID = id,
          itemID = itemID,
          name = name,
          skillType = diff,
          numAvailable = isSecret(info.numAvailable) and nil or tonumber(info.numAvailable),
          icon = icon,
          quality = safeNum(quality, 1),
          desc = desc,
          itemLink = itemLink,
          recipeLink = safeStr(info.hyperlink),
          reagents = reagents,
          tools = nil,
        }, itemIlvl)
      end
    end
  end
  return list, #ids
end

local function tradeAdStyle()
  local TA = ns.rpTradeAd
  return type(TA) == "table" and TA.UI_STYLE or nil
end

local function supportsTradeAd()
  local TA = ns.rpTradeAd
  return type(TA) == "table" and type(TA.supportsProfession) == "function" and TA.supportsProfession("First Aid") == true
end

local function tagTradeAdRecipes(list)
  local TA = ns.rpTradeAd
  if type(TA) == "table" and type(TA.tagRecipes) == "function" then
    return TA.tagRecipes("First Aid", list)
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

function FA.sortRecipes(list, skill, maxSkill)
  local leveling = (safeNum(maxSkill, 0) > 0) and (safeNum(skill, 0) < safeNum(maxSkill, 0))
  table.sort(list, function(a, b)
    local ac, bc = (a.numAvailable > 0), (b.numAvailable > 0)
    if ac ~= bc then return ac end
    local af, bf = (a.isFav == true), (b.isFav == true)
    if af ~= bf then return af end
    local aad, bad = (a.isTradeAd == true), (b.isTradeAd == true)
    if aad ~= bad then return aad end
    local ap, bp = SKILL_PRIO[a.skillType] or 1, SKILL_PRIO[b.skillType] or 1
    if leveling then
      if ap ~= bp then return ap > bp end
      if a.tierRank ~= b.tierRank then return a.tierRank > b.tierRank end
    else
      if a.tierRank ~= b.tierRank then return a.tierRank > b.tierRank end
      if ap ~= bp then return ap > bp end
    end
    if a.numAvailable ~= b.numAvailable then return a.numAvailable > b.numAvailable end
    return a.name < b.name
  end)
  return list
end

local function ensureAidTools(r, live)
  if not r then return nil end
  if r.tools ~= nil then return r.tools end
  if not live then return nil end
  local arg = (r.api == "modern") and r.recipeID or r.index
  if not arg then return nil end
  r.tools = (ns.btnSkin and ns.btnSkin.readTools) and ns.btnSkin.readTools(r.api or "classic", arg) or nil
  return r.tools
end

local function recipesFromSnapshot(snap, countCache)
  local list = {}
  local isModern = (snap.api == "modern")
  for _, e in ipairs(snap.entries or {}) do
    local itemID = e.itemID
    local itemLink = safeStr(e.itemLink)
    local itemQ, itemIlvl, itemIcon
    if itemID then
      local _, gl, q, il, _, ic = getItemInfoSafe(itemID)
      itemQ, itemIlvl, itemIcon = q, il, ic
      if itemLink == "" and safeStr(gl) ~= "" then itemLink = safeStr(gl) end
    end
    local icon = (e.icon and e.icon ~= "") and e.icon or itemIcon or FA.ICON
    local reagents = {}
    for _, rg in ipairs(e.reagents or {}) do
      if not isModern or rg.required ~= false then
        local rIdx = #reagents + 1
        local rId = rg.id
        local rLink = safeStr(rg.link)
        local nm, ic, lk = resolveAidReagent(rId, rg.name, rg.icon, rIdx, rLink)
        rLink = (rLink ~= "") and rLink or safeStr(lk)
        if not rId and rLink ~= "" then rId = parseItemId(rLink) end
        local have = rId and getItemCountCached(rId, countCache) or max(0, floor(safeNum(rg.have, 0)))
        reagents[rIdx] = {
          index = rg.index or rIdx,
          id = rId,
          name = nm,
          icon = ic,
          count = max(1, floor(safeNum(rg.count, 1))),
          have = have,
          link = rLink,
        }
      end
    end
    local diff
    if isModern then
      diff = safeStr(e.difficulty)
      if not SKILL_PRIO[diff] then
        diff = DIFF_FROM_NUM[safeNum(e.relativeDifficulty, 3)] or "trivial"
      end
    else
      diff = SKILL_PRIO[e.skillType] and e.skillType or "trivial"
    end
    list[#list + 1] = enrichRecipe({
      api = snap.api,
      index = e.index,
      header = e.header or "",
      headerPath = e.headerPath,
      recipeID = e.recipeID,
      itemID = itemID,
      name = e.name,
      skillType = diff,
      numAvailable = e.numAvailable,
      icon = icon,
      quality = safeNum(itemQ, 1),
      desc = "",
      itemLink = itemLink,
      recipeLink = safeStr(e.recipeLink),
      reagents = reagents,
      tools = nil,
    }, itemIlvl)
  end
  return list
end

function FA.scanRecipes()
  local prof, skill, maxSkill = FA.readSkill()
  if not (type(prof) == "string" and prof:lower() == "first aid") then
    return {}, skill or 0, maxSkill or 0
  end
  local countCache = (ns.btnSkin and ns.btnSkin.buildBagCountCache) and ns.btnSkin.buildBagCountCache(true) or {}
  local isModern = type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function"
  local api = isModern and "modern" or "classic"
  local list, rawCount, fp
  local snap = (ns.btnSkin and ns.btnSkin.readOpenProfSnapshot)
    and ns.btnSkin.readOpenProfSnapshot({ api = api, prof = "First Aid" }) or nil
  if snap and type(snap.entries) == "table" then
    list = recipesFromSnapshot(snap, countCache)
    rawCount = snap.rawCount
    fp = snap.fp
    api = snap.api or api
  else
    list, rawCount = readModernRecipes(countCache)
    if list == nil then
      list, rawCount = readClassicRecipes(countCache)
      api = "classic"
    else
      api = "modern"
    end
  end
  list = list or {}
  rawCount = rawCount or #list
  ns.btnSkin.tagCategories(list)
  tagTradeAdRecipes(list)
  if ns.btnSkin and ns.btnSkin.countFavorites then
    ns.btnSkin.countFavorites("firstaid", list)
  end
  FA.sortRecipes(list, skill, maxSkill)
  if #list > 0 and ns.btnSkin and ns.btnSkin.saveProfCache then
    ns.btnSkin.saveProfCache("firstaid", list, skill, maxSkill)
  end
  return list, skill or 0, maxSkill or 0, countCache, rawCount, fp, api
end

-- ---------------------------------------------------------- UI Paint Helpers --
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

local function paintTray(f, fillC, edgeC)
  if ns.btnSkin and ns.btnSkin.skinSlatePane then
    local sk = ns.btnSkin.skinSlatePane(f, {
      fill = fillC or STYLE.trayFill,
      edge = edgeC or STYLE.trayEdge,
    })
    return sk and sk.bg, sk and sk.edges
  end
  local bg, edges = paintBox(f, fillC or STYLE.trayFill, edgeC or STYLE.trayEdge)
  return bg, edges
end

local function makeAddTex(parent, path, layer, sub, r, g, b)
  local t = parent:CreateTexture(nil, layer or "OVERLAY", nil, sub or 4)
  t:SetTexture(path)
  try(t.SetBlendMode, t, "ADD")
  t:SetVertexColor(r or 1, g or 1, b or 1)
  t:SetAlpha(0)
  t:Hide()
  return t
end

local function applyBtnStyle(b, on)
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

local function setBtnEnabled(b, on)
  if not b then return end
  local en = on and true or false
  if b._ffEn == en then return end
  b._ffEn = en
  if b.SetEnabled then
    try(b.SetEnabled, b, en)
  elseif en then
    try(b.Enable, b)
  else
    try(b.Disable, b)
  end
  applyBtnStyle(b, en)
end

local function makeCraftBtn(parent, w, h, label, styleOn, onClick, tipTitle, tipText, secureName, isHero)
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
  if onClick and not secureName then
    b:SetScript("OnClick", function() pcall(onClick) end)
  end
  if tipTitle then
    if tipText then ui.tip(b, tipTitle, tipText) else ui.tip(b, label, tipTitle) end
  end
  if ns.btnSkin then
    ns.btnSkin.skinButton(b, {
      kind = "button",
      slate = true,
      hero = isHero and true or false,
      fontSize = isHero and 14 or nil,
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
    ui.paint(hl, { 1, 1, 1, 0.10 })
  end
  return b
end

local function makePill(parent, w, h, text, onClick, tipTitle, tipText)
  local b = x.newFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(w, h)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
  try(b.label.SetWordWrap, b.label, false)
  b.label:SetText(text)
  b:SetScript("OnClick", function() clickSound(); pcall(onClick) end)
  if tipTitle then ui.tip(b, tipTitle, tipText) end
  if ns.btnSkin then
    ns.btnSkin.skinButton(b, {
      kind = "pill",
      slate = true,
      fill = STYLE.pillIdle.fill,
      edge = STYLE.pillIdle.edge,
      text = STYLE.pillIdle.text,
      label = b.label,
    })
  else
    b.bg, b.edges = paintBox(b, STYLE.pillIdle.fill, STYLE.pillIdle.edge)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    ui.paint(hl, { 1, 1, 1, 0.10 })
  end
  return b
end

local function stylePill(b, active)
  if not b then return end
  local st = active and STYLE.pillActive or STYLE.pillIdle
  if b._ffBtnSkin and ns.btnSkin then
    ns.btnSkin.setButtonStyle(b, st, true)
    return
  end
  paintColor(b.bg, st.fill)
  for _, e in ipairs(b.edges or {}) do paintColor(e, st.edge) end
  if b.label then b.label:SetTextColor(st.text[1], st.text[2], st.text[3]) end
end

local function makeBadge(parent, w, h)
  local f = x.newFrame("Frame", nil, parent)
  if not f then return nil end
  f:SetSize(w or 48, h or 17)
  f.bg, f.edges = paintBox(f, STYLE.badgeZero.fill, STYLE.badgeZero.edge)
  f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.label:SetPoint("CENTER", f, "CENTER", 0, 0)
  try(f.label.SetWordWrap, f.label, false)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(f.label, "badge") end
  return f
end

local function setBadge(b, text, st, minW, maxW)
  if not b then return 0 end
  local t = text or ""
  if b._ffBadgeText == t and b._ffBadgeSt == st and b._ffBadgeMinW == minW and b._ffBadgeMaxW == maxW then
    return b._ffBadgeW or 0
  end
  b._ffBadgeText, b._ffBadgeSt, b._ffBadgeMinW, b._ffBadgeMaxW = t, st, minW, maxW
  ns.btnSkin.setTextIf(b.label, t)
  if st then
    paintColor(b.bg, st.fill)
    for _, e in ipairs(b.edges or {}) do paintColor(e, st.edge) end
    if st.text then ns.btnSkin.setColorIf(b.label, st.text[1], st.text[2], st.text[3]) end
  end
  local sw = safeNum(try(b.label.GetStringWidth, b.label), #t * 6)
  local w = max(minW or 30, min(maxW or 120, ceil(sw + 12)))
  b._ffBadgeW = w
  ns.btnSkin.setWidthIf(b, w)
  return w
end

local function makeBorderedIcon(parent, size)
  local f = x.newFrame("Frame", nil, parent)
  if not f then return nil end
  f:SetSize(size, size)
  f.border = f:CreateTexture(nil, "BACKGROUND")
  f.border:SetAllPoints()
  ui.paint(f.border, { 0.22, 0.26, 0.34, 1 })
  f.tex = f:CreateTexture(nil, "ARTWORK")
  f.tex:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  f.tex:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  f.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  f.tex:SetTexture(FA.ICON)
  return f
end

-- ----------------------------------------- Pure-Lua OnUpdate Mending Animations --
FA.anim = {
  crafting = nil,      -- { name, dur, elapsed, phase }
  iconPop = nil,       -- { t, popDur, burstDur }
  toast = nil,         -- { t, dur, baseY }
  crestPulse = nil,    -- { t, dur }
  signBounce = nil,    -- { t, dur }
  dangleBounce = nil,  -- { t, dur }
}

local function restoreSignRest()
  local w = FA.window
  if w and w.signWrap and w.frame then
    w.signWrap:ClearAllPoints()
    w.signWrap:SetPoint("BOTTOM", w.frame, "TOP", SIGN_BASE_X, SIGN_BASE_Y)
  end
  if w and w.signTex then try(w.signTex.SetRotation, w.signTex, 0) end
end

local function restoreDangleRest()
  local w = FA.window
  if w and w.dangleWrap and w.frame then
    w.dangleWrap:ClearAllPoints()
    w.dangleWrap:SetPoint("TOP", w.frame, "TOPRIGHT", DANGLE_BASE_X, DANGLE_BASE_Y)
  end
  if w and w.dangleTex then try(w.dangleTex.SetRotation, w.dangleTex, 0) end
end

function FA.hasActiveAnim()
  local a = FA.anim
  return (a.crafting ~= nil) or (a.iconPop ~= nil) or (a.toast ~= nil)
    or (a.crestPulse ~= nil) or (a.signBounce ~= nil) or (a.dangleBounce ~= nil)
end

function FA.stopAnimDriver()
  if FA.animFrame then FA.animFrame:SetScript("OnUpdate", nil) end
end

function FA.onAnimUpdate(_, dt)
  dt = min(max(safeNum(dt, 0), 0), 0.05)
  FA.stepAnim(dt)
end

function FA.syncAnimDriver()
  local w = FA.window
  if FA.animFrame and w and w.frame and w.frame:IsShown() and FA.hasActiveAnim() then
    if not FA.animFrame:GetScript("OnUpdate") then
      FA.animFrame:SetScript("OnUpdate", FA.onAnimUpdate)
    end
  else
    FA.stopAnimDriver()
  end
end

function FA.resetAnims()
  local a = FA.anim
  a.crafting, a.iconPop, a.toast, a.crestPulse, a.signBounce, a.dangleBounce = nil, nil, nil, nil, nil, nil
  local w = FA.window
  if w then
    if w.heroIconWrap then try(w.heroIconWrap.SetScale, w.heroIconWrap, 1.0) end
    if w.crestInner then try(w.crestInner.SetScale, w.crestInner, 1.0) end
    if w.crestGlow then w.crestGlow:SetAlpha(0); w.crestGlow:Hide() end
    if w.progressGlow then w.progressGlow:SetAlpha(0); w.progressGlow:Hide() end
    if w.burstGlow then w.burstGlow:SetAlpha(0); w.burstGlow:Hide() end
    if w.burstRing then w.burstRing:SetAlpha(0); w.burstRing:Hide() end
    if w.burstTwinkle then
      w.burstTwinkle:SetAlpha(0); w.burstTwinkle:Hide()
      try(w.burstTwinkle.SetRotation, w.burstTwinkle, 0)
    end
    for _, sp in ipairs(w.mendSparkles or {}) do
      sp:SetAlpha(0); sp:Hide()
      try(sp.SetRotation, sp, 0)
    end
    if w.craftToastWrap then w.craftToastWrap:SetAlpha(0); w.craftToastWrap:Hide() end
  end
  restoreSignRest()
  restoreDangleRest()
  FA.stopAnimDriver()
end

function FA.startCraftAnim(recipe, dur)
  local w = FA.window
  if not (w and w.frame and w.frame:IsShown()) then return end
  local rName = type(recipe) == "table" and recipe.name or safeStr(recipe)
  if rName == "" then rName = (w.selectedRecipe and w.selectedRecipe.name) or "First Aid" end
  FA.anim.crafting = {
    name = rName,
    dur = max(0.35, safeNum(dur, 1.8)),
    elapsed = 0,
    phase = 0,
  }
  if w.progressText then
    local btxt = (w.batch and w.batch.active and ns.btnSkin and ns.btnSkin.formatBatchProgress)
      and ns.btnSkin.formatBatchProgress(w.batch, FA.anim.crafting.dur, "Crafting") or nil
    if btxt then
      w._lastBatchText = btxt
      w.progressText:SetText(btxt)
    else
      w.progressText:SetText("Mending: " .. rName .. "...")
    end
    w.progressText:SetTextColor(0.92, 1.00, 0.90)
  end
  FA.syncAnimDriver()
end

function FA.stopCraftAnim()
  FA.anim.crafting = nil
  local w = FA.window
  if w then
    if w.progressGlow then w.progressGlow:SetAlpha(0); w.progressGlow:Hide() end
    for _, sp in ipairs(w.mendSparkles or {}) do
      sp:SetAlpha(0); sp:Hide()
    end
    if not FA.anim.crestPulse and w.crestGlow then
      w.crestGlow:SetAlpha(0); w.crestGlow:Hide()
    end
    if not FA.anim.signBounce then restoreSignRest() end
    if not FA.anim.dangleBounce then restoreDangleRest() end
  end
  FA.updateProgressIdle()
  FA.syncAnimDriver()
end

function FA.playCraftedAnim(name, quality)
  local w = FA.window
  if not (w and w.frame and w.frame:IsShown()) then return end
  local a = FA.anim
  local itemName = safeStr(name)
  if itemName == "" then itemName = (w.selectedRecipe and w.selectedRecipe.name) or "Bandage" end
  local q = safeNum(quality, (w.selectedRecipe and w.selectedRecipe.quality) or 1)

  a.iconPop = { t = 0, popDur = 0.35, burstDur = 0.48 }
  a.crestPulse = { t = 0, dur = 0.50 }
  a.signBounce = { t = 0, dur = 0.48 }
  a.dangleBounce = { t = 0, dur = 0.48 }

  if w.craftToastWrap and w.craftToast then
    local label = "+1 " .. itemName
    local tc = TOAST_RGB[q] or TOAST_RGB[1]
    if w.craftToastWrap._ffPlaqueSkin and ns.btnSkin then
      ns.btnSkin.setPlaqueText(w.craftToastWrap, label, {
        fill = { 0.11, 0.052, 0.042, 0.97 },
        edge = { 0.92, 0.74, 0.34, 0.98 },
        text = tc,
      }, { padX = 28, minW = 148, maxW = 320 })
    else
      w.craftToast:SetText(label)
      w.craftToast:SetTextColor(tc[1], tc[2], tc[3])
      for _, e in ipairs(w.craftToastEdges or {}) do
        ui.paint(e, { 0.92, 0.74, 0.34, 0.96 })
      end
      w.craftToastWrap:SetWidth(max(146, min(320, #label * 7 + 30)))
    end
    -- toast edges updated above
    w.craftToastWrap:ClearAllPoints()
    w.craftToastWrap:SetPoint("BOTTOM", w.heroBanner, "TOP", 0, 4)
    w.craftToastWrap:SetAlpha(0)
    w.craftToastWrap:Hide()
    a.toast = { t = 0, dur = 1.40, baseY = 4 }
  end
  FA.syncAnimDriver()
end

function FA.stepAnim(dt)
  dt = max(0, safeNum(dt, 0))
  local w = FA.window
  if not (w and w.frame) then FA.resetAnims() return end
  local a = FA.anim

  -- 1. Active crafting state: ivory-emerald mending glow, 3 orbiting sparkles, progress bar, soft sway
  if a.crafting then
    local st = a.crafting
    st.elapsed = st.elapsed + dt
    st.phase = st.phase + dt
    local frac = min(1.0, st.elapsed / max(0.1, st.dur))
    local breathe = 0.5 - 0.5 * cos(st.phase * (2 * pi / 1.4))
    if w.batch and w.batch.active and ns.btnSkin and ns.btnSkin.formatBatchProgress then
      local rem = max(0, st.dur - st.elapsed)
      local btxt = ns.btnSkin.formatBatchProgress(w.batch, rem, "Crafting")
      if btxt and btxt ~= w._lastBatchText then
        w._lastBatchText = btxt
        if w.progressText then w.progressText:SetText(btxt) end
      end
    end

    -- Craft progress bar fill & breathing glow
    if w.progressTrack and w.progressTrack._ffBarSkin and ns.btnSkin then
      ns.btnSkin.setBarProgress(w.progressTrack, frac, { trackW = w.progressTrackW, alpha = 0.96 })
    elseif w.progressFill and w.progressTrack then
      local maxW = max(1, (w.progressTrackW or 364) - 2)
      w.progressFill:SetWidth(max(2, floor(maxW * frac + 0.5)))
      w.progressFill:Show()
    end
    -- progressFill updated above
    if w.progressGlow and w.progressTrack then
      local sweepX = 24 + ((w.progressTrackW or 364) - 48) * frac
      w.progressGlow:ClearAllPoints()
      w.progressGlow:SetPoint("CENTER", w.progressTrack, "LEFT", sweepX, 0)
      w.progressGlow:SetAlpha(0.32 + 0.48 * breathe)
      w.progressGlow:Show()
    end

    -- Crest ivory-emerald mending aura
    if w.crestGlow and not a.crestPulse then
      w.crestGlow:SetVertexColor(0.62, 0.98, 0.78)
      w.crestGlow:SetAlpha(0.28 + 0.46 * breathe)
      w.crestGlow:Show()
    end

    -- 3 golden-white mending sparkles orbiting AidCrest / hero icon
    for idx, sp in ipairs(w.mendSparkles or {}) do
      local ang = st.phase * 2.1 + (idx - 1) * (2 * pi / 3)
      local rad = 26 + 4 * sin(st.phase * 3.0 + idx)
      local ox, oy = cos(ang) * rad, sin(ang) * rad
      local host = (idx == 3 and w.heroIconWrap) or w.crestWrap
      if host then
        sp:ClearAllPoints()
        sp:SetPoint("CENTER", host, "CENTER", ox, oy)
        local tw = 0.45 + 0.50 * (0.5 + 0.5 * sin(st.phase * 4.2 + idx * 1.9))
        sp:SetSize(14 + 6 * tw, 14 + 6 * tw)
        sp:SetAlpha(tw)
        try(sp.SetRotation, sp, st.phase * 1.4 + idx)
        sp:Show()
      end
    end

    -- Gentle rhythmic pendulum sway on AidDangle and soft bob on AidSign (when not bouncing)
    if not a.dangleBounce and w.dangleWrap then
      local sway = sin(st.phase * 3.2)
      w.dangleWrap:ClearAllPoints()
      w.dangleWrap:SetPoint("TOP", w.frame, "TOPRIGHT", DANGLE_BASE_X + 3.2 * sway, DANGLE_BASE_Y)
      if w.dangleTex then try(w.dangleTex.SetRotation, w.dangleTex, 0.055 * sway) end
    end
    if not a.signBounce and w.signWrap then
      local bob = sin(st.phase * 2.6)
      w.signWrap:ClearAllPoints()
      w.signWrap:SetPoint("BOTTOM", w.frame, "TOP", SIGN_BASE_X, SIGN_BASE_Y + 2.2 * bob)
      if w.signTex then try(w.signTex.SetRotation, w.signTex, 0.018 * bob) end
    end
  end

  -- 2. Crafted recipe icon spring pop (1.28x -> 1.0x over 0.35s) + gold-ivory mend burst (0.48s)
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
      if w.heroIconWrap then try(w.heroIconWrap.SetScale, w.heroIconWrap, s) end
    elseif w.heroIconWrap then
      try(w.heroIconWrap.SetScale, w.heroIconWrap, 1.0)
    end

    if st.t < st.burstDur then
      local u = st.t / st.burstDur
      local alpha = u < 0.14 and (u / 0.14) or ((1 - (u - 0.14) / 0.86) ^ 1.7)
      local easeOut = 1 - (1 - u) ^ 2
      if w.burstGlow then
        w.burstGlow:SetSize(48 + 30 * easeOut, 48 + 30 * easeOut)
        w.burstGlow:SetAlpha(0.88 * alpha)
        w.burstGlow:Show()
      end
      if w.burstRing then
        w.burstRing:SetSize(36 + 52 * easeOut, 36 + 52 * easeOut)
        w.burstRing:SetAlpha(0.85 * alpha)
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
      if w.heroIconWrap then try(w.heroIconWrap.SetScale, w.heroIconWrap, 1.0) end
      if w.burstGlow then w.burstGlow:SetAlpha(0); w.burstGlow:Hide() end
      if w.burstRing then w.burstRing:SetAlpha(0); w.burstRing:Hide() end
      if w.burstTwinkle then w.burstTwinkle:SetAlpha(0); w.burstTwinkle:Hide() end
      a.iconPop = nil
    end
  end

  -- 3. Rising "+1 <Item Name>" floating toast (~20px rise over 1.4s)
  if a.toast then
    local st = a.toast
    st.t = st.t + dt
    if st.t < st.dur and w.craftToastWrap then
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
      w.craftToastWrap:ClearAllPoints()
      w.craftToastWrap:SetPoint("BOTTOM", w.heroBanner, "TOP", 0, st.baseY + dy)
      w.craftToastWrap:SetAlpha(alpha)
      w.craftToastWrap:Show()
    else
      if w.craftToastWrap then
        w.craftToastWrap:SetAlpha(0)
        w.craftToastWrap:Hide()
      end
      a.toast = nil
    end
  end

  -- 4. AidCrest brass medallion pulse (1.0 -> 1.14 -> 1.0 over 0.50s)
  if a.crestPulse then
    local st = a.crestPulse
    st.t = st.t + dt
    if st.t < st.dur and w.crestInner then
      local u = st.t / st.dur
      local s = sin(u * pi)
      try(w.crestInner.SetScale, w.crestInner, 1.0 + 0.14 * s)
      if w.crestGlow then
        w.crestGlow:SetVertexColor(1.00, 0.90, 0.54)
        w.crestGlow:SetAlpha(0.76 * s)
        w.crestGlow:Show()
      end
    else
      if w.crestInner then try(w.crestInner.SetScale, w.crestInner, 1.0) end
      if not a.crafting and w.crestGlow then w.crestGlow:SetAlpha(0); w.crestGlow:Hide() end
      a.crestPulse = nil
    end
  end

  -- 5. AidSign damped bounce (0.48s)
  if a.signBounce then
    local st = a.signBounce
    st.t = st.t + dt
    if st.t < st.dur and w.signWrap then
      local u = st.t / st.dur
      local decay = exp(-4.8 * u) * (1 - u)
      local dx = 2.2 * sin(u * pi * 2.0) * decay
      local dy = 5.8 * sin(u * pi * 2.5) * decay
      local rot = 0.055 * sin(u * pi * 2.5) * decay
      w.signWrap:ClearAllPoints()
      w.signWrap:SetPoint("BOTTOM", w.frame, "TOP", SIGN_BASE_X + dx, SIGN_BASE_Y + dy)
      if w.signTex then try(w.signTex.SetRotation, w.signTex, rot) end
    else
      restoreSignRest()
      a.signBounce = nil
    end
  end

  -- 6. AidDangle damped bounce (0.48s)
  if a.dangleBounce then
    local st = a.dangleBounce
    st.t = st.t + dt
    if st.t < st.dur and w.dangleWrap then
      local u = st.t / st.dur
      local decay = exp(-4.2 * u) * (1 - u)
      local dx = 4.6 * sin(u * pi * 3.0) * decay
      local dy = -3.4 * sin(u * pi * 2.5) * decay
      local rot = 0.088 * sin(u * pi * 3.0) * decay
      w.dangleWrap:ClearAllPoints()
      w.dangleWrap:SetPoint("TOP", w.frame, "TOPRIGHT", DANGLE_BASE_X + dx, DANGLE_BASE_Y + dy)
      if w.dangleTex then try(w.dangleTex.SetRotation, w.dangleTex, rot) end
    else
      restoreDangleRest()
      a.dangleBounce = nil
    end
  end

  FA.syncAnimDriver()
end

-- ---------------------------------------------------------- Craft Execution --
function FA.craft(recipe, count)
  recipe = recipe or (FA.window and FA.window.selectedRecipe)
  if not recipe then return false end
  if not FA.atFirstAid then return false end
  if ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead() then return false end
  local n = max(1, floor(safeNum(count, 1)))
  if recipe.numAvailable and recipe.numAvailable > 0 then
    n = min(n, recipe.numAvailable)
  end
  FA.lastCraftRecipe = recipe
  local w = FA.window
  if w then
    if n > 1 then
      w.batch = {
        total = n,
        done = 0,
        active = true,
        recipeName = recipe.name,
        recipeID = recipe.recipeID,
        castDur = nil,
        castEnd = nil,
      }
      w._lastBatchText = nil
    else
      w.batch = nil
      w._lastBatchText = nil
    end
  end
  if recipe.api == "modern" and type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.CraftRecipe) == "function" and recipe.recipeID then
    try(C_TradeSkillUI.CraftRecipe, recipe.recipeID, n)
    return true
  elseif type(DoTradeSkill) == "function" and recipe.index then
    if type(SelectTradeSkill) == "function" then try(SelectTradeSkill, recipe.index) end
    try(DoTradeSkill, recipe.index, n)
    return true
  end
  return false
end

-- ---------------------------------------------------------- Window Construction --
local function setCraftQty(w, n, fromInput)
  if not w then return end
  local maxAvail = (w.selectedRecipe and w.selectedRecipe.numAvailable) or 1
  local cap = max(1, maxAvail)
  local q = max(1, min(cap, floor(safeNum(n, 1))))
  w.craftQty = q
  local sq = tostring(q)
  if not fromInput and w.qtyInput and w.qtyInput._ffLastText ~= sq then
    w.qtyInput._ffLastText = sq
    w.syncingQty = true
    w.qtyInput:SetText(sq)
    w.syncingQty = false
  end
  if w.craftOneBtn and w.craftOneBtn.labelText and FA.atFirstAid and not (ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()) then
    ns.btnSkin.setTextIf(w.craftOneBtn.labelText, "Craft " .. sq)
  end
end

function FA.updateProgressIdle()
  local w = FA.window
  if not (w and w.progressFill and w.progressText) then return end
  if FA.anim.crafting then return end
  if w.batch and w.batch.active and ns.btnSkin and ns.btnSkin.formatBatchProgress then
    local btxt = ns.btnSkin.formatBatchProgress(w.batch, w.batch.castDur or 2.0, "Crafting")
    if btxt then
      ns.btnSkin.setTextIf(w.progressText, btxt)
      ns.btnSkin.setColorIf(w.progressText, 0.92, 1.00, 0.90)
      return
    end
  end
  local r = w.selectedRecipe
  local skinned = w.progressTrack and w.progressTrack._ffBarSkin and ns.btnSkin
  local dead = ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()
  local hasRecipes = #(w.allRecipes or {}) > 0
  if not FA.atFirstAid and not hasRecipes then
    if skinned then ns.btnSkin.setBarProgress(w.progressTrack, 0, { hide = true }) else w.progressFill:Hide() end
    ns.btnSkin.setTextIf(w.progressText, dead and "Cannot craft while dead" or "Cast First Aid to open your recipes")
    ns.btnSkin.setColorIf(w.progressText, STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  elseif not r then
    if skinned then ns.btnSkin.setBarProgress(w.progressTrack, 0, { hide = true }) else w.progressFill:Hide() end
    ns.btnSkin.setTextIf(w.progressText, "No matching First Aid recipes")
    ns.btnSkin.setColorIf(w.progressText, STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  elseif dead or not FA.atFirstAid then
    if skinned then ns.btnSkin.setBarProgress(w.progressTrack, 0, { hide = true }) else w.progressFill:Hide() end
    local msg = dead
      and (r.numAvailable > 0 and ("Dead - " .. r.numAvailable .. " craftable once alive") or "Missing cloth or venom sacs in bags")
      or "Open First Aid to craft"
    ns.btnSkin.setTextIf(w.progressText, msg)
    ns.btnSkin.setColorIf(w.progressText, STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  elseif ensureAidTools(r, true) and r.tools and r.tools.allMet == false then
    if skinned then ns.btnSkin.setBarProgress(w.progressTrack, 0, { hide = true }) else w.progressFill:Hide() end
    ns.btnSkin.setTextIf(w.progressText, "Needs " .. ns.btnSkin.missingTools(r.tools))
    ns.btnSkin.setColorIf(w.progressText, 1.00, 0.72, 0.44)
  elseif r.numAvailable > 0 then
    if skinned then
      ns.btnSkin.setBarProgress(w.progressTrack, 1.0, { trackW = w.progressTrackW, alpha = 0.26 })
    else
      ns.btnSkin.setWidthIf(w.progressFill, max(2, (w.progressTrackW or 364) - 2))
      w.progressFill:SetAlpha(0.26)
      w.progressFill:Show()
    end
    -- progressFill shown above
    ns.btnSkin.setTextIf(w.progressText, "Ready - " .. r.numAvailable .. " craftable")
    ns.btnSkin.setColorIf(w.progressText, STYLE.emeraldText[1], STYLE.emeraldText[2], STYLE.emeraldText[3])
  else
    if skinned then ns.btnSkin.setBarProgress(w.progressTrack, 0, { hide = true }) else w.progressFill:Hide() end
    ns.btnSkin.setTextIf(w.progressText, "Missing cloth or venom sacs in bags")
    ns.btnSkin.setColorIf(w.progressText, STYLE.coralText[1], STYLE.coralText[2], STYLE.coralText[3])
  end
end

local function sessionFooterText()
  local n = FA.sessionCrafted or 0
  if n == 1 then return "Crafted this session: 1 bandage" end
  return "Crafted this session: " .. tostring(n) .. " bandages"
end

local function updateSessionPlaque()
  local w = FA.window
  if not w then return end
  local txt = sessionFooterText()
  if w._lastSessionTxt == txt then return end
  w._lastSessionTxt = txt
  if w.sessionPill and w.sessionPill._ffPlaqueSkin and ns.btnSkin then
    ns.btnSkin.setPlaqueText(w.sessionPill, txt, {
      fill = { 0.11, 0.055, 0.044, 0.96 },
      edge = { 0.88, 0.68, 0.30, 0.96 },
      text = STYLE.goldTitle,
    }, { padX = 24, minW = 176, maxW = 224 })
  elseif w.sessionText then
    w.sessionText:SetText(txt)
  end
end

local function makeRecipeRow(w, i)
  local rowW = w.leftW - 16
  local r = x.newFrame("Button", nil, w.leftWell)
  if not r then return nil end
  r:SetSize(rowW, FA.LIST_ROW_H)
  r:SetPoint("TOPLEFT", w.leftWell, "TOPLEFT", 8, -8 - (i - 1) * (FA.LIST_ROW_H + FA.LIST_ROW_GAP))
  r.bg = r:CreateTexture(nil, "BACKGROUND", nil, -7)
  r.bg:SetAllPoints()
  ui.paint(r.bg, i % 2 == 1 and STYLE.rowOdd or STYLE.rowEven)
  r.rule = r:CreateTexture(nil, "BACKGROUND", nil, -5)
  r.rule:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 6, 0)
  r.rule:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -6, 0)
  r.rule:SetHeight(1)
  ui.paint(r.rule, STYLE.rowLine)
  local adSt = tradeAdStyle()
  r.adFill = r:CreateTexture(nil, "BACKGROUND", nil, -6)
  r.adFill:SetAllPoints()
  if adSt then ui.paint(r.adFill, adSt.adFill) end
  r.adFill:Hide()
  r.pickFill = r:CreateTexture(nil, "BACKGROUND", nil, -6)
  r.pickFill:SetAllPoints()
  ui.paint(r.pickFill, STYLE.pickFill)
  r.pickFill:Hide()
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
  r.hl = r:CreateTexture(nil, "HIGHLIGHT")
  r.hl:SetAllPoints()
  ui.paint(r.hl, STYLE.hoverFill)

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

  if ns.btnSkin and ns.btnSkin.makeFavStar then
    r.favBtn = ns.btnSkin.makeFavStar(r, 14, function()
      if not r.recipe then return end
      clickSound()
      ns.btnSkin.toggleRecipeFavorite("firstaid", r.recipe)
      w._sortDirty = true
      FA.drawWindow()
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

  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.name:SetPoint("LEFT", r, "LEFT", 18, 0)
  r.name:SetWidth(rowW - 76)
  r.name:SetJustifyH("LEFT")
  try(r.name.SetWordWrap, r.name, false)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(r.name, "rowName") end

  r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.sub:SetPoint("LEFT", r, "LEFT", 18, 0)
  r.sub:SetWidth(rowW - 76)
  r.sub:SetJustifyH("LEFT")
  r.sub:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  try(r.sub.SetWordWrap, r.sub, false)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(r.sub, "rowSub") end
  r.sub:Hide()

  r:SetScript("OnClick", function(self)
    if not self.recipe then return end
    if ns.btnSkin and ns.btnSkin.handleItemClick then
      if ns.btnSkin.handleItemClick(self.recipe.itemLink or self.recipe.recipeLink, self.recipe.name, self.recipe.itemID) then
        return
      end
    end
    clickSound()
    if w.selectedRecipe ~= self.recipe then
      w.reagentScroll = 0
    end
    w.pickedKey = self.recipe.name
    w.selectedRecipe = self.recipe
    w.activeClothId = self.recipe.clothId
    setCraftQty(w, 1)
    FA.drawWindow()
  end)
  r:SetScript("OnEnter", function(self)
    self._hovered = true
    if self.favBtn then
      self.favBtn:SetAlpha((self.recipe and self.recipe.isFav == true) and 1.0 or 0.75)
    end
    if not self.recipe then return end
    if ns.btnSkin and ns.btnSkin.showRecipeTooltip then
      ns.btnSkin.showRecipeTooltip(self, self.recipe, { summary = self.recipe.summary, anchor = "ANCHOR_RIGHT" })
      return
    end
    if not GameTooltip then return end
    try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_RIGHT")
    if self.recipe.itemID and GameTooltip.SetItemByID then
      try(GameTooltip.SetItemByID, GameTooltip, self.recipe.itemID)
    else
      try(GameTooltip.SetText, GameTooltip, self.recipe.name, 1, 0.90, 0.46)
    end
    try(GameTooltip.AddLine, GameTooltip, self.recipe.summary or "", 0.92, 0.90, 0.84, true)
    try(GameTooltip.Show, GameTooltip)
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
  if not (w and w.selectedRecipe) then return end
  local regs = w.selectedRecipe.reagents
  local nRegs = type(regs) == "table" and #regs or 0
  local visMax = w._visibleReagentRows or FA.MAX_REAGENTS
  local maxOff = max(0, nRegs - visMax)
  local cur = w.reagentScroll or 0
  local nxt = max(0, min(maxOff, cur - safeNum(delta, 0)))
  if nxt ~= cur then
    w.reagentScroll = nxt
    FA.drawWindow()
  end
end

local function makeReagentRow(w, i)
  local rowW = w.rightW - 32
  local r = x.newFrame("Button", nil, w.reagentBox)
  if not r then return nil end
  r:SetSize(rowW, 34)
  r:SetPoint("TOPLEFT", w.reagentBox, "TOPLEFT", 0, -24 - (i - 1) * 38)
  try(r.SetFrameLevel, r, safeNum(try(w.reagentBox.GetFrameLevel, w.reagentBox), 0) + 3)
  if ns.btnSkin and ns.btnSkin.skinSlatePane then
    local sk = ns.btnSkin.skinSlatePane(r, {
      fill = STYLE.regRowFill,
      edge = STYLE.regRowEdge,
    })
    r.bg = sk and sk.bg
  else
    r.bg = paintBox(r, STYLE.regRowFill, STYLE.regRowEdge)
  end
  r.hl = r:CreateTexture(nil, "HIGHLIGHT")
  r.hl:SetAllPoints()
  ui.paint(r.hl, STYLE.hoverFill)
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
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.name:SetPoint("LEFT", r.icon, "RIGHT", 10, 0)
  r.name:SetPoint("RIGHT", r.countBadge, "LEFT", -8, 0)
  r.name:SetJustifyH("LEFT")
  r.name:SetTextColor(0.910, 0.929, 0.969)
  try(r.name.SetWordWrap, r.name, false)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(r.name, "reagentName", { color = { 0.910, 0.929, 0.969 } }) end
  r:EnableMouse(true)
  try(r.EnableMouseWheel, r, true)
  r:SetScript("OnMouseWheel", function(_, delta) scrollReagents(w, delta) end)
  r:SetScript("OnClick", function(self)
    if not self.reagent then return end
    if ns.btnSkin and ns.btnSkin.handleItemClick then
      ns.btnSkin.handleItemClick(self.reagent.link, self.reagent.name, self.reagent.id, w.selectedRecipe, self.reagent.index)
    end
  end)
  r:SetScript("OnEnter", function(self)
    if not self.reagent then return end
    if ns.btnSkin and ns.btnSkin.showReagentTooltip then
      ns.btnSkin.showReagentTooltip(self, self.reagent, { recipe = w.selectedRecipe, anchor = "ANCHOR_RIGHT" })
      return
    end
    if not GameTooltip then return end
    try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_RIGHT")
    if self.reagent.id and GameTooltip.SetItemByID then
      try(GameTooltip.SetItemByID, GameTooltip, self.reagent.id)
    else
      try(GameTooltip.SetText, GameTooltip, self.reagent.name or "Reagent", 1, 0.90, 0.46)
    end
    try(GameTooltip.AddLine, GameTooltip, "In bags: " .. tostring(self.reagent.have or 0) .. "  (need " .. tostring(self.reagent.count or 1) .. ")", 0.90, 0.92, 0.88)
    try(GameTooltip.Show, GameTooltip)
  end)
  r:SetScript("OnLeave", x.hideTooltip)
  r:Hide()
  return r
end

local CLOTH_CHIP_W = { 94, 104, 56, 64, 62 }

local function makeClothChip(w, cloth, idx)
  local stripL = 434
  local gap = 3
  local chipW = CLOTH_CHIP_W[idx] or 76
  local cx = stripL
  for j = 1, idx - 1 do
    cx = cx + (CLOTH_CHIP_W[j] or 76) + gap
  end
  local b = x.newFrame("Button", nil, w.frame)
  if not b then return nil end
  b:SetSize(chipW, 24)
  b:SetPoint("TOPLEFT", w.frame, "TOPLEFT", cx, -70)
  b.cloth = cloth
  b.clothId = cloth.id
  b.icon = makeBorderedIcon(b, 14)
  b.icon:SetPoint("LEFT", b, "LEFT", 4, 0)
  local _, _, _, _, _, liveIcon = getItemInfoSafe(cloth.id)
  b.icon.tex:SetTexture(liveIcon or cloth.icon)
  b.countText = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.countText:SetPoint("RIGHT", b, "RIGHT", -4, 0)
  b.countText:SetJustifyH("RIGHT")
  try(b.countText.SetWordWrap, b.countText, false)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(b.countText, "chip", { size = 10 }) end
  b.nameText = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.nameText:SetPoint("LEFT", b.icon, "RIGHT", 3, 0)
  b.nameText:SetPoint("RIGHT", b.countText, "LEFT", -2, 0)
  b.nameText:SetJustifyH("LEFT")
  try(b.nameText.SetWordWrap, b.nameText, false)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(b.nameText, "chip", { size = 10 }) end
  b.nameText:SetText(cloth.short)
  b:SetScript("OnClick", function()
    if ns.btnSkin and ns.btnSkin.handleItemClick then
      if ns.btnSkin.handleItemClick(nil, cloth.name, cloth.id) then return end
    end
    clickSound()
    FA.jumpToCloth(cloth.id)
  end)
  b:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    local cnt = getItemCount(cloth.id)
    try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_BOTTOM")
    if GameTooltip.SetItemByID then
      try(GameTooltip.SetItemByID, GameTooltip, cloth.id)
    else
      try(GameTooltip.SetText, GameTooltip, cloth.name, 1, 0.90, 0.46)
    end
    try(GameTooltip.AddLine, GameTooltip, "In bags: " .. tostring(cnt), 0.96, 0.92, 0.82)
    try(GameTooltip.AddLine, GameTooltip,
      "Makes up to " .. tostring(floor(cnt / 2)) .. " " .. cloth.heavy .. " or " .. tostring(cnt) .. " " .. cloth.regular .. ".",
      0.72, 0.96, 0.78, true)
    try(GameTooltip.AddLine, GameTooltip, "Click to jump - Shift-click to link or paste name.", 0.88, 0.82, 0.68, true)
    try(GameTooltip.Show, GameTooltip)
  end)
  b:SetScript("OnLeave", x.hideTooltip)
  if ns.btnSkin then
    ns.btnSkin.skinButton(b, {
      kind = "chip",
      slate = true,
      fill = STYLE.clothReady.fill,
      edge = STYLE.clothReady.edge,
      text = STYLE.clothReady.text,
      labels = { b.nameText, b.countText },
      icon = b.icon.tex,
    })
  else
    b.bg, b.edges = paintBox(b, STYLE.clothReady.fill, STYLE.clothReady.edge)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    ui.paint(hl, { 1, 1, 1, 0.10 })
  end
  return b
end

-- Picks target in the list, one craft of it: the filter and search give way when they'd hide it, its category unfolds,
-- and the next draw scrolls to it.
local recipeMatches
local function showRecipe(w, target)
  local q = ns.btnSkin.searchText(w)
  local effFilter = ns.btnSkin.effectiveSearchFilters(w, q)
  if not recipeMatches(target, effFilter, q) then
    w.filter, w.userPickedFilter = "all", true
    ns.btnSkin.clearSearch(w)
  end
  w.collapsedCats[target.cat or ""] = nil
  if w.selectedRecipe ~= target then w.reagentScroll = 0 end
  w.pickedKey, w.selectedRecipe, w._reveal = target.name, target, true
  setCraftQty(w, 1)
end

function FA.jumpToCloth(clothId)
  local w = FA.window
  if not w then return false end
  w.activeClothId = clothId
  -- Find highest-ranked bandage matching this cloth across all recipes
  local target
  for _, r in ipairs(w.allRecipes or {}) do
    if r.clothId == clothId then
      if not target or r.tierRank > target.tierRank then
        target = r
      end
    end
  end
  if not target then
    FA.drawWindow()
    return false
  end
  showRecipe(w, target)
  FA.drawWindow()
  return true
end

function FA.makeWindow()
  if FA.window then return FA.window end
  local f = x.newFrame("Frame", "FantasyForceFirstAidFrame", UIParent)
  if not f then return nil end
  f:SetSize(FA.WIN_W, FA.WIN_H)
  f:Hide()
  try(f.SetFrameStrata, f, "MEDIUM") -- above Blizzard ProfessionsFrame children (level 60), below WorldMapFrame (HIGH/FULLSCREEN)
  try(f.SetFrameLevel, f, 60)
  try(f.SetClampedToScreen, f, true)
  try(f.SetDontSavePosition, f, true)
  f:SetMovable(true)
  f:EnableMouse(true)

  local savedPos = type(FantasyForceDB) == "table" and type(FantasyForceDB.windows) == "table" and FantasyForceDB.windows.FirstAidUI or nil
  f:ClearAllPoints()
  if type(savedPos) == "table" and type(savedPos.point) == "string" then
    f:SetPoint(savedPos.point, UIParent, savedPos.relPoint or savedPos.point, safeNum(savedPos.x, 0), safeNum(savedPos.y, 0))
  else
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end

  if ui.addDropShadow then ui.addDropShadow(f, { pad = 26, oy = -5, alpha = 0.66 }) end
  local BS = ns.btnSkin
  local bgTex
  if BS and BS.paintProfSlateFrame then
    local slate = BS.paintProfSlateFrame(f, { key = "firstaid", accentRgb = FA_ACCENT })
    bgTex = slate and slate.outerBg
  else
    bgTex = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    bgTex:SetAllPoints(f)
    ui.paint(bgTex, { 0.078, 0.090, 0.118, 0.98 })
  end

  -- Dedicated lightweight OnUpdate animation host (attached ONLY while crafting/animating; 0 idle CPU)
  local animFrame = x.newFrame("Frame", nil, f)
  animFrame:EnableMouse(false)
  FA.animFrame = animFrame

  -- Header drag handle (clear of right-hand header buttons)
  local drag = x.newFrame("Frame", nil, f)
  drag:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  drag:SetPoint("TOPRIGHT", f, "TOPRIGHT", -120, 0)
  drag:SetHeight(62)
  drag:EnableMouse(true)
  drag:RegisterForDrag("LeftButton")
  drag:SetScript("OnDragStart", function() f:StartMoving() end)
  drag:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    if ns.btnSkin and ns.btnSkin.snapFrame then ns.btnSkin.snapFrame(f) end
    if ns.btnSkin and ns.btnSkin.saveProfPos then ns.btnSkin.saveProfPos(f)
    elseif ui.saveWindow then pcall(ui.saveWindow, f, "FirstAidUI") end
  end)

  local baseLvl = safeNum(try(f.GetFrameLevel, f), 28)

  -- Proud top-left circular Field Medic's Cross Medallion (with glow & pulse inner wrapper)
  local crestWrap = x.newFrame("Frame", nil, f)
  crestWrap:SetSize(64, 64)
  crestWrap:SetPoint("TOPLEFT", f, "TOPLEFT", -22, 22)
  try(crestWrap.SetFrameLevel, crestWrap, baseLvl + 8)
  crestWrap:EnableMouse(false)
  local crestGlow = makeAddTex(crestWrap, FA.GLOW_TEX, "OVERLAY", 1, 0.62, 0.98, 0.78)
  crestGlow:SetPoint("CENTER", crestWrap, "CENTER", 0, 0)
  crestGlow:SetSize(92, 92)
  local crestInner = x.newFrame("Frame", nil, crestWrap)
  crestInner:SetSize(64, 64)
  crestInner:SetPoint("CENTER", crestWrap, "CENTER", 0, 0)
  crestInner:EnableMouse(false)
  local crestTex = crestInner:CreateTexture(nil, "OVERLAY")
  crestTex:SetAllPoints(crestInner)
  crestTex:SetTexture(FA.CREST_TEX)

  -- Playful hand-painted Medic Satchel Topper (rolled bandages, crimson cross, emerald anti-venom vial, shears)
  local signWrap = x.newFrame("Frame", nil, f)
  signWrap:SetSize(280, 140)
  signWrap:SetPoint("BOTTOM", f, "TOP", SIGN_BASE_X, SIGN_BASE_Y)
  try(signWrap.SetFrameLevel, signWrap, baseLvl + 7)
  signWrap:EnableMouse(true)
  try(signWrap.SetHitRectInsets, signWrap, 28, 28, 18, 24)
  signWrap:RegisterForDrag("LeftButton")
  signWrap:SetScript("OnDragStart", function() f:StartMoving() end)
  signWrap:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    if ns.btnSkin and ns.btnSkin.snapFrame then ns.btnSkin.snapFrame(f) end
    if ns.btnSkin and ns.btnSkin.saveProfPos then ns.btnSkin.saveProfPos(f)
    elseif ui.saveWindow then pcall(ui.saveWindow, f, "FirstAidUI") end
  end)
  local signTex = signWrap:CreateTexture(nil, "OVERLAY")
  signTex:SetAllPoints(signWrap)
  signTex:SetTexture(FA.SIGN_TEX)

  -- Hanging braided crimson cord charm (amber balm vial, linen bandage spool, stamped brass tag)
  local dangleWrap = x.newFrame("Frame", nil, f)
  dangleWrap:SetSize(88, 88)
  dangleWrap:SetPoint("TOP", f, "TOPRIGHT", DANGLE_BASE_X, DANGLE_BASE_Y)
  try(dangleWrap.SetFrameLevel, dangleWrap, baseLvl + 7)
  dangleWrap:EnableMouse(false)
  local dangleTex = dangleWrap:CreateTexture(nil, "OVERLAY")
  dangleTex:SetAllPoints(dangleWrap)
  dangleTex:SetTexture(FA.DANGLE_TEX)
  ns.btnSkin.applyDecoValue(nil, crestTex, signTex, dangleTex)

  -- 3 orbiting golden-white mending sparkles (shown only while actively crafting)
  local sparkHost = x.newFrame("Frame", nil, f)
  sparkHost:SetAllPoints(f)
  try(sparkHost.SetFrameLevel, sparkHost, baseLvl + 10)
  sparkHost:EnableMouse(false)
  local mendSparkles = {}
  for i = 1, 3 do
    local sp = makeAddTex(sparkHost, FA.TWINKLE_TEX, "OVERLAY", 6, 1.00, 0.96, 0.72)
    sp:SetSize(18, 18)
    mendSparkles[i] = sp
  end

  -- Header Row: Title + Subtitle (left), Centered Textured Skill Bar (under top sign), Blizzard UI + Close (right)
  local titleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  titleText:SetPoint("TOPLEFT", f, "TOPLEFT", 52, -13)
  titleText:SetText("Field Medic's Satchel")
  titleText:SetTextColor(STYLE.goldTitle[1], STYLE.goldTitle[2], STYLE.goldTitle[3])
  if ns.btnSkin and ns.btnSkin.styleText then
    ns.btnSkin.styleText(titleText, "title", { size = 16, color = STYLE.goldTitle })
    try(titleText.SetShadowOffset, titleText, 1, -1)
    try(titleText.SetShadowColor, titleText, 0, 0, 0, 0.90)
  end

  local subtitleText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  subtitleText:SetPoint("TOPLEFT", f, "TOPLEFT", 52, -35)
  subtitleText:SetText("First Aid")
  subtitleText:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  if ns.btnSkin and ns.btnSkin.styleText then
    ns.btnSkin.styleText(subtitleText, "rowSub", { size = 11, color = STYLE.softSilver })
  end

  local closeBtn = x.newFrame("Button", nil, f)
  if closeBtn then
    closeBtn:SetSize(24, 24)
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -18, -24)
    closeBtn:SetScript("OnClick", function() pcall(FA.closeSession) end)
    ui.tip(closeBtn, "Close", "Close Field Medic's Satchel and end First Aid.")
    if ns.btnSkin then
      ns.btnSkin.skinClose(closeBtn)
    else
      paintBox(closeBtn, STYLE.btnPrimary.fill, STYLE.btnPrimary.edge)
      local fs = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      fs:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
      fs:SetText("X")
      closeBtn.labelText = fs
    end
  end

  local blizzardBtn
  if ns.btnSkin and ns.btnSkin.makeBlizzardIconBtn then
    blizzardBtn = ns.btnSkin.makeBlizzardIconBtn(f, {
      anchorTo = closeBtn,
      gap = -8,
      slate = true,
      style = STYLE.pillIdle,
      onClick = function() FA.showBlizzardUI() end,
      tipTitle = "Blizzard UI",
      tipText = "Switch back to Blizzard's default First Aid window for this session.",
    })
  else
    blizzardBtn = makeCraftBtn(f, 22, 22, "B", STYLE.btnBronze, function()
      FA.showBlizzardUI()
    end, "Blizzard UI", "Switch back to Blizzard's default First Aid window for this session.")
    blizzardBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
  end

  -- Centered Textured Skill Progress Bar (aligned cleanly under top sign art, keeping Blizzard textured fills!)
  local skillBar, skillFill, skillText, skillTrackW = ns.btnSkin.makeSkillCartouche(f, {
    key = "firstaid",
    spell = "First Aid",
    centerUnderTop = true,
    centerY = -36,
    w = 340,
    h = 30,
    slate = true,
    baseLvl = baseLvl,
    glowTex = FA.GLOW_TEX,
    glowColor = { 1.00, 0.56, 0.48 },
    fillColor = { 0.48, 0.14, 0.15, 0.96, to = { 0.78, 0.24, 0.24, 0.96 }, across = true },
    edgeColor = { 0.902, 0.314, 0.314, 0.88 },
    sparkColor = { 1.00, 0.78, 0.62, 1 },
  })

  local w = {
    frame = f,
    bgTex = bgTex,
    crestWrap = crestWrap,
    crestInner = crestInner,
    crestTex = crestTex,
    crestGlow = crestGlow,
    signWrap = signWrap,
    signTex = signTex,
    dangleWrap = dangleWrap,
    dangleTex = dangleTex,
    mendSparkles = mendSparkles,
    titleText = titleText,
    subtitleText = subtitleText,
    closeBtn = closeBtn,
    blizzardBtn = blizzardBtn,
    skillBar = skillBar,
    skillFill = skillFill,
    skillText = skillText,
    skillTrackW = skillTrackW,
    clothChips = {},
    filterBtns = {},
    recipeRows = {},
    reagentRows = {},
    allRecipes = {},
    visibleRecipes = {},
    filter = "ready",
    userPickedFilter = false,
    listOffset = 0,
    reagentScroll = 0,
    _lastReagentRecipeKey = nil,
    pickedKey = nil,
    selectedRecipe = nil,
    activeClothId = nil,
    craftQty = 1,
    skill = 0,
    maxSkill = 0,
  }
  FA.window = w

  -- Top Utility Strip (#11141a band, y = -64..-100): Search + Filter Pills left, Cloth-in-Bags chips right
  local sb = x.newFrame("EditBox", "FantasyForceFirstAidSearch", f, "SearchBoxTemplate")
    or x.newFrame("EditBox", "FantasyForceFirstAidSearchInput", f, "InputBoxTemplate")
  if sb then
    sb:SetSize(94, 24)
    sb:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -70)
    sb:SetAutoFocus(false)
    local function changed()
      if not ns.btnSkin.searchTyped(w) then return end
      w.listOffset = 0
      pcall(FA.drawWindow)
    end
    if sb.HookScript then sb:HookScript("OnTextChanged", changed) else sb:SetScript("OnTextChanged", changed) end
    if sb.HookScript then
      sb:HookScript("OnEscapePressed", function(self) self:ClearFocus() end)
      sb:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)
    end
    w.search = sb
  end

  local hasAd = supportsTradeAd()
  local pillSpecs, pillGap, startX
  if hasAd then
    pillGap, startX = 2, 112
    pillSpecs = {
      { key = "ready",    label = "Ready",    w = 66, tip = "Recipes you have the mats in bags to craft right now." },
      { key = "skillups", label = "Skill-Up", w = 50, tip = "Orange, yellow, and green recipes that can raise First Aid." },
      { key = "bandages", label = "Bandage",  w = 54, tip = "Bandage recipes only." },
      { key = "fav",      label = "Favs",     w = 62, tip = "Show only your starred favorite recipes for this character." },
      { key = "tradead",  label = "Ad",       w = 46, tip = "Recipes featured in your Trade Ad (/rp ad), even if missing mats." },
      { key = "all",      label = "All",      w = 26, tip = "All known First Aid recipes." },
    }
  else
    pillGap, startX = 3, 112
    pillSpecs = {
      { key = "ready",    label = "Ready",    w = 74, tip = "Recipes you have the mats in bags to craft right now." },
      { key = "skillups", label = "Skill-Up", w = 56, tip = "Orange, yellow, and green recipes that can raise First Aid." },
      { key = "bandages", label = "Bandage",  w = 60, tip = "Bandage recipes only." },
      { key = "fav",      label = "Favs",     w = 66, tip = "Show only your starred favorite recipes for this character." },
      { key = "all",      label = "All",      w = 34, tip = "All known First Aid recipes." },
    }
  end
  local function onFavClick()
    clickSound()
    local curEff = ns.btnSkin.effectiveSearchFilters(w)
    w.filter = (curEff == "fav") and "all" or "fav"
    w.userPickedFilter = true
    ns.btnSkin.noteFilterPick(w)
    w.listOffset = 0
    FA.drawWindow()
  end
  local px = startX
  for _, ps in ipairs(pillSpecs) do
    local b
    if ps.key == "fav" and ns.btnSkin and ns.btnSkin.makeFavFilterBtn then
      b = ns.btnSkin.makeFavFilterBtn(f, ps.w, 24, STYLE.pillIdle, STYLE.pillActive, onFavClick, { slate = true })
      w.favToggleBtn = b
    else
      b = makePill(f, ps.w, 24, ps.label, function()
        if ps.key == "fav" then onFavClick(); return end
        w.filter = ps.key
        w.userPickedFilter = true
        ns.btnSkin.noteFilterPick(w)
        w.listOffset = 0
        FA.drawWindow()
      end, ps.key == "tradead" and "Trade Ad" or ps.label, ps.tip)
    end
    if b then
      b:SetPoint("TOPLEFT", f, "TOPLEFT", px, -70)
      w.filterBtns[ps.key] = b
    end
    px = px + ps.w + pillGap
  end

  -- Live Cloth-in-Bags Summary Chips right-aligned in the top utility strip (Runecloth -> Linen)
  for idx, cloth in ipairs(FA.CLOTHS) do
    w.clothChips[idx] = makeClothChip(w, cloth, idx)
  end

  -- Left Recipe Pane (x = 14, y = -108, w = 344, h = 470)
  w.leftW, w.leftH = 344, 470
  local leftWell = x.newFrame("Frame", nil, f)
  leftWell:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -108)
  leftWell:SetSize(w.leftW, w.leftH)
  try(leftWell.SetFrameLevel, leftWell, baseLvl + 4)
  paintTray(leftWell, STYLE.trayFill, STYLE.trayEdge)
  try(leftWell.EnableMouseWheel, leftWell, true)
  leftWell:SetScript("OnMouseWheel", function(_, delta) w.catList:Scroll(delta) end)
  w.leftWell = leftWell

  if ns.btnSkin and ns.btnSkin.makeScrollBar then
    w.leftScroll = ns.btnSkin.makeScrollBar(leftWell, {
      width = 8,
      slate = true,
      edge = STYLE.trayEdge,
      thumb = { 0.32, 0.37, 0.48, 0.90 },
      onScroll = function(o)
        if o ~= w.listOffset then
          w.listOffset = o
          FA.drawWindow(true)
        end
      end,
    })
  else
    w.leftScroll = ui.scrollBar(leftWell, function(o)
      if o ~= w.listOffset then
        w.listOffset = o
        FA.drawWindow(true)
      end
    end)
  end
  if w.leftScroll then
    w.leftScroll:SetPoint("TOPRIGHT", leftWell, "TOPRIGHT", -6, -8)
    w.leftScroll:SetPoint("BOTTOMRIGHT", leftWell, "BOTTOMRIGHT", -6, 8)
    w.leftScroll:Hide()
  end

  w.leftEmpty = leftWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.leftEmpty:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(w.leftEmpty, "body") end
  w.leftEmpty:SetPoint("TOPLEFT", leftWell, "TOPLEFT", 14, -20)
  w.leftEmpty:SetWidth(w.leftW - 28)
  w.leftEmpty:SetJustifyH("LEFT")
  w.leftEmpty:Hide()

  for i = 1, FA.LIST_ROWS do
    w.recipeRows[i] = makeRecipeRow(w, i)
  end
  ns.btnSkin.makeCatList(w, { parent = leftWell, x = 8, y = -8, count = FA.LIST_ROWS, rowH = FA.LIST_ROW_H, gap = FA.LIST_ROW_GAP,
    style = STYLE, sound = clickSound, draw = function(scrollOnly) FA.drawWindow(scrollOnly) end })

  -- Right Detail Pane (x = 370, y = -108, w = 456, h = 470, 12px clean center gutter)
  w.rightW, w.rightH = 456, 470
  local rightWell = x.newFrame("Frame", nil, f)
  rightWell:SetPoint("TOPLEFT", f, "TOPLEFT", 370, -108)
  rightWell:SetSize(w.rightW, w.rightH)
  try(rightWell.SetFrameLevel, rightWell, baseLvl + 4)
  paintTray(rightWell, STYLE.rightFill, STYLE.rightEdge)
  local ambientGlow = rightWell:CreateTexture(nil, "BACKGROUND", nil, -4)
  ambientGlow:SetSize(220, 190)
  ambientGlow:SetPoint("BOTTOMRIGHT", rightWell, "BOTTOMRIGHT", 28, -28)
  ambientGlow:SetTexture(FA.GLOW_TEX)
  try(ambientGlow.SetBlendMode, ambientGlow, "ADD")
  try(ambientGlow.SetVertexColor, ambientGlow, FA_ACCENT[1], FA_ACCENT[2], FA_ACCENT[3], 1)
  ambientGlow:SetAlpha(0.08)
  w.rightWell = rightWell

  local innerW = w.rightW - 32 -- 424

  -- Open Borderless Active Recipe Header
  local heroBanner = x.newFrame("Frame", nil, rightWell)
  heroBanner:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -10)
  heroBanner:SetSize(innerW, 62)
  w.heroBanner = heroBanner

  -- 46x46 Hero Recipe Icon with spring-pop wrapper & additive mend burst layers
  local iconHost = x.newFrame("Button", nil, heroBanner)
  iconHost:SetSize(46, 46)
  iconHost:SetPoint("TOPLEFT", heroBanner, "TOPLEFT", 0, -6)
  local burstGlow = makeAddTex(iconHost, FA.GLOW_TEX, "OVERLAY", 4, 1.00, 0.92, 0.56)
  burstGlow:SetPoint("CENTER", iconHost, "CENTER", 0, 0)
  burstGlow:SetSize(56, 56)
  local burstRing = makeAddTex(iconHost, FA.RING_TEX, "OVERLAY", 5, 0.88, 1.00, 0.76)
  burstRing:SetPoint("CENTER", iconHost, "CENTER", 0, 0)
  burstRing:SetSize(46, 46)
  local heroIconWrap = makeBorderedIcon(iconHost, 46)
  heroIconWrap:SetPoint("CENTER", iconHost, "CENTER", 0, 0)
  local burstTwinkle = makeAddTex(iconHost, FA.TWINKLE_TEX, "OVERLAY", 6, 1.00, 0.96, 0.72)
  burstTwinkle:SetPoint("CENTER", iconHost, "CENTER", 14, 14)
  burstTwinkle:SetSize(24, 24)
  iconHost:EnableMouse(true)
  iconHost:SetScript("OnClick", function()
    if w.selectedRecipe and ns.btnSkin and ns.btnSkin.handleItemClick then
      ns.btnSkin.handleItemClick(w.selectedRecipe.itemLink or w.selectedRecipe.recipeLink, w.selectedRecipe.name, w.selectedRecipe.itemID)
    end
  end)
  iconHost:SetScript("OnEnter", function(self)
    if not w.selectedRecipe then return end
    if ns.btnSkin and ns.btnSkin.showRecipeTooltip then
      ns.btnSkin.showRecipeTooltip(self, w.selectedRecipe, { summary = w.selectedRecipe.summary, anchor = "ANCHOR_RIGHT" })
      return
    end
    if not GameTooltip then return end
    try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_RIGHT")
    if w.selectedRecipe.itemID and GameTooltip.SetItemByID then
      try(GameTooltip.SetItemByID, GameTooltip, w.selectedRecipe.itemID)
    else
      try(GameTooltip.SetText, GameTooltip, w.selectedRecipe.name, 1, 0.90, 0.46)
    end
    try(GameTooltip.Show, GameTooltip)
  end)
  iconHost:SetScript("OnLeave", x.hideTooltip)
  w.heroIconHost = iconHost
  w.heroIconWrap = heroIconWrap
  w.burstGlow, w.burstRing, w.burstTwinkle = burstGlow, burstRing, burstTwinkle

  local adBtn = makePill(heroBanner, 76, 20, "+ Trade Ad", function()
    if w.selectedRecipe and ns.rpTradeAd and type(ns.rpTradeAd.toggleRecipe) == "function" then
      ns.rpTradeAd.toggleRecipe("First Aid", w.selectedRecipe.name, w.selectedRecipe.isTradeAd == true)
    end
  end)
  if adBtn then
    adBtn:SetPoint("TOPRIGHT", heroBanner, "TOPRIGHT", 0, -2)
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

  if ns.btnSkin and ns.btnSkin.makeFavStar then
    w.heroFavBtn = ns.btnSkin.makeFavStar(heroBanner, 18, function()
      if not w.selectedRecipe then return end
      clickSound()
      ns.btnSkin.toggleRecipeFavorite("firstaid", w.selectedRecipe)
      w._sortDirty = true
      FA.drawWindow()
    end)
    if w.heroFavBtn then
      w.heroFavBtn:SetPoint("TOPRIGHT", heroBanner, "TOPRIGHT", -82, -3)
    end
  end

  w.heroName = heroBanner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  w.heroName:SetPoint("TOPLEFT", heroBanner, "TOPLEFT", 58, -1)
  w.heroName:SetWidth(innerW - 166)
  w.heroName:SetJustifyH("LEFT")
  w.heroName:SetTextColor(STYLE.goldTitle[1], STYLE.goldTitle[2], STYLE.goldTitle[3])
  try(w.heroName.SetWordWrap, w.heroName, false)
  if ns.btnSkin and ns.btnSkin.styleText then
    ns.btnSkin.styleText(w.heroName, "heroName", { size = 18, color = STYLE.goldTitle })
  end

  w.heroSummary = heroBanner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.heroSummary:SetPoint("TOPLEFT", heroBanner, "TOPLEFT", 58, -24)
  w.heroSummary:SetWidth(innerW - 62)
  w.heroSummary:SetJustifyH("LEFT")
  w.heroSummary:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  try(w.heroSummary.SetWordWrap, w.heroSummary, false)
  if ns.btnSkin and ns.btnSkin.styleText then
    ns.btnSkin.styleText(w.heroSummary, "rowSub", { size = 12, color = STYLE.softSilver })
  end

  w.diffBadge = makeBadge(heroBanner, 60, 17)
  w.diffBadge:SetPoint("TOPLEFT", heroBanner, "TOPLEFT", 58, -43)

  w.availBadge = makeBadge(heroBanner, 84, 17)
  w.availBadge:SetPoint("LEFT", w.diffBadge, "RIGHT", 6, 0)

  -- Flourish Divider (thin hairline + centered 7x7 rotated crimson diamond gem)
  if BS and BS.makeFlourishDivider then
    local fdiv = BS.makeFlourishDivider(rightWell, FA_ACCENT)
    if fdiv then
      fdiv:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -74)
      fdiv:SetPoint("TOPRIGHT", rightWell, "TOPRIGHT", -16, -74)
      w.flourishDivider = fdiv
    end
  end

  if ns.btnSkin and ns.btnSkin.makeReqStrip then
    w.reqStrip = ns.btnSkin.makeReqStrip(rightWell, innerW)
    if w.reqStrip then
      w.reqStrip:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -88)
    end
  end

  -- Floating "+1 <Item Name>" Craft Toast (rises cleanly above heroBanner on craft completion)
  local toastWrap = x.newFrame("Frame", nil, rightWell)
  toastWrap:SetSize(196, 24)
  toastWrap:SetPoint("BOTTOM", heroBanner, "TOP", 0, 4)
  try(toastWrap.SetFrameLevel, toastWrap, baseLvl + 12)
  toastWrap:EnableMouse(false)
  local toastText = toastWrap:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  toastText:SetPoint("CENTER", toastWrap, "CENTER", 0, 0)
  local toastEdges
  if ns.btnSkin and ns.btnSkin.skinPlaque then
    ns.btnSkin.skinPlaque(toastWrap, {
      fill = { 0.086, 0.102, 0.137, 0.97 },
      edge = { FA_ACCENT[1], FA_ACCENT[2], FA_ACCENT[3], 0.95 },
      text = STYLE.goldTitle,
      label = toastText,
      padX = 28,
      minW = 148,
      maxW = 320,
    })
  else
    local _, te = paintBox(toastWrap, { 0.086, 0.102, 0.137, 0.96 }, { FA_ACCENT[1], FA_ACCENT[2], FA_ACCENT[3], 0.95 })
    toastEdges = te
  end
  toastText:SetPoint("CENTER", toastWrap, "CENTER", 0, 0)
  try(toastText.SetWordWrap, toastText, false)
  toastWrap:SetAlpha(0)
  toastWrap:Hide()
  w.craftToastWrap, w.craftToast, w.craftToastEdges = toastWrap, toastText, toastEdges

  -- Clean Borderless Reagents Section (spacious 34px single-column rows)
  local reagentBox = x.newFrame("Frame", nil, rightWell)
  reagentBox:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -88)
  reagentBox:SetSize(innerW, 248)
  try(reagentBox.EnableMouse, reagentBox, true)
  try(reagentBox.EnableMouseWheel, reagentBox, true)
  reagentBox:SetScript("OnMouseWheel", function(_, delta) scrollReagents(w, delta) end)
  local regTitle = reagentBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  regTitle:SetPoint("TOPLEFT", reagentBox, "TOPLEFT", 0, -2)
  regTitle:SetText("Reagents")
  regTitle:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(regTitle, "section", { color = STYLE.softSilver }) end
  local regStatus = reagentBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  regStatus:SetPoint("TOPRIGHT", reagentBox, "TOPRIGHT", 0, -2)
  regStatus:SetJustifyH("RIGHT")
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(regStatus, "chip") end
  w.reagentBox, w.reagentTitle, w.reagentStatus = reagentBox, regTitle, regStatus

  local regScroll = (ns.btnSkin and ns.btnSkin.makeScrollBar) and ns.btnSkin.makeScrollBar(reagentBox, {
    width = 8,
    slate = true,
    edge = STYLE.trayEdge,
    thumb = { 0.32, 0.37, 0.48, 0.90 },
    onScroll = function(o)
      if o ~= w.reagentScroll then
        w.reagentScroll = o
        FA.drawWindow()
      end
    end,
  }) or nil
  if regScroll then
    regScroll:SetPoint("TOPRIGHT", reagentBox, "TOPRIGHT", 0, -24)
    regScroll:SetPoint("BOTTOMRIGHT", reagentBox, "BOTTOMRIGHT", 0, 0)
    regScroll:Hide()
    w.reagentScrollTrack = regScroll
    w.reagentScrollThumb = regScroll._ffScrollSkin and regScroll._ffScrollSkin.thumb or nil
  elseif true then
    local regTrack = x.newFrame("Frame", nil, reagentBox)
    regTrack:SetSize(6, 224)
    regTrack:SetPoint("TOPRIGHT", reagentBox, "TOPRIGHT", 0, -24)
    paintBox(regTrack, STYLE.trayFill, STYLE.trayEdge)
    try(regTrack.EnableMouse, regTrack, true)
    try(regTrack.EnableMouseWheel, regTrack, true)
    regTrack:SetScript("OnMouseWheel", function(_, delta) scrollReagents(w, delta) end)
    local regThumb = regTrack:CreateTexture(nil, "ARTWORK")
    regThumb:SetSize(4, 36)
    regThumb:SetPoint("TOP", regTrack, "TOP", 0, -1)
    ui.paint(regThumb, { 0.32, 0.37, 0.48, 0.90 })
    regTrack:Hide()
    w.reagentScrollTrack, w.reagentScrollThumb = regTrack, regThumb
  end

  for i = 1, FA.MAX_REAGENTS do
    w.reagentRows[i] = makeReagentRow(w, i)
  end

  -- Textured Craft Progress Bar (BS.skinBar with BarFill.tga, cleanly docked above craft footer)
  w.progressTrackW = innerW
  local progressTrack = x.newFrame("Frame", nil, rightWell)
  progressTrack:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -344)
  progressTrack:SetSize(w.progressTrackW, 24)
  local progressFill = progressTrack:CreateTexture(nil, "BACKGROUND", nil, -3)
  progressFill:Hide()
  local progressGlow = makeAddTex(progressTrack, FA.GLOW_TEX, "OVERLAY", 4, 0.72, 1.00, 0.80)
  progressGlow:SetPoint("CENTER", progressTrack, "LEFT", 30, 0)
  progressGlow:SetSize(96, 36)
  local progressText = progressTrack:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  progressText:SetPoint("CENTER", progressTrack, "CENTER", 0, 0)
  progressText:SetText("Ready to mend")
  progressText:SetTextColor(STYLE.ivory[1], STYLE.ivory[2], STYLE.ivory[3])
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(progressText, "chip") end
  if ns.btnSkin and ns.btnSkin.skinBar then
    local pk = ns.btnSkin.skinBar(progressTrack, progressFill, {
      slate = true,
      fillColor = { 0.14, 0.44, 0.25, 0.96, to = { 0.28, 0.68, 0.42, 0.96 }, across = true },
      edgeColor = { 0.22, 0.26, 0.34, 0.95 },
      sparkColor = { 0.78, 1.00, 0.82, 1 },
      label = progressText,
    })
    w.progressTrackW = pk and pk:GetTrackWidth() or (innerW - 4)
    ns.btnSkin.setBarProgress(progressTrack, 0, { hide = true })
  else
    paintBox(progressTrack, { 0.047, 0.059, 0.078, 0.98 }, STYLE.trayEdge)
    progressFill:SetPoint("TOPLEFT", progressTrack, "TOPLEFT", 1, -1)
    progressFill:SetPoint("BOTTOMLEFT", progressTrack, "BOTTOMLEFT", 1, 1)
    progressFill:SetWidth(2)
    ui.paint(progressFill, { 0.14, 0.46, 0.26, 0.95, to = { 0.34, 0.78, 0.48, 0.95 }, across = true })
    progressFill:Hide()
  end
  w.progressTrack, w.progressFill, w.progressGlow, w.progressText = progressTrack, progressFill, progressGlow, progressText

  -- 1px #283040 Hairline above Docked Craft Bar
  local craftDivider = rightWell:CreateTexture(nil, "BORDER")
  craftDivider:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -374)
  craftDivider:SetPoint("TOPRIGHT", rightWell, "TOPRIGHT", -16, -374)
  craftDivider:SetHeight(1)
  ui.paint(craftDivider, STYLE.bannerRule)
  w.craftDivider = craftDivider

  -- Docked Bottom Craft Bar: Flat Stepper left + Primary CTA + Calm Dark-Slate Secondary CTA right
  local ctrlBox = x.newFrame("Frame", nil, rightWell)
  ctrlBox:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -384)
  ctrlBox:SetSize(innerW, 40)
  w.ctrlBox = ctrlBox

  local qtyRow = x.newFrame("Frame", nil, ctrlBox)
  qtyRow:SetPoint("BOTTOMLEFT", ctrlBox, "BOTTOMLEFT", 0, 0)
  qtyRow:SetSize(136, 38)
  w.qtyRow = qtyRow

  local qtyLabel = qtyRow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  qtyLabel:SetPoint("LEFT", qtyRow, "LEFT", 0, 0)
  qtyLabel:SetText("Quantity")
  qtyLabel:Hide()

  w.qtyMinusBtn = makeCraftBtn(ctrlBox, 26, 34, "-", STYLE.btnBronze, function()
    setCraftQty(w, (w.craftQty or 1) - 1)
  end, "Decrease quantity")
  w.qtyMinusBtn:SetPoint("LEFT", qtyRow, "LEFT", 0, 0)

  local qtyBoxWrap = x.newFrame("Frame", nil, ctrlBox)
  qtyBoxWrap:SetSize(34, 34)
  qtyBoxWrap:SetPoint("LEFT", w.qtyMinusBtn, "RIGHT", 3, 0)
  if ns.btnSkin and ns.btnSkin.skinSlatePane then
    local S = ns.btnSkin.SLATE or {}
    ns.btnSkin.skinSlatePane(qtyBoxWrap, { fill = S.inputBg, edge = S.inputEdge })
  else
    paintBox(qtyBoxWrap, { 0.055, 0.067, 0.090, 0.98 }, { 0.165, 0.196, 0.259, 1.00 })
  end
  w.qtyBoxWrap = qtyBoxWrap

  local qtyBox = x.newFrame("EditBox", "FantasyForceFirstAidQty", qtyBoxWrap)
  qtyBox:SetAllPoints(qtyBoxWrap)
  qtyBox:SetAutoFocus(false)
  try(qtyBox.SetNumeric, qtyBox, true)
  try(qtyBox.SetMaxLetters, qtyBox, 3)
  qtyBox:SetFontObject(GameFontHighlight)
  qtyBox:SetJustifyH("CENTER")
  try(qtyBox.SetTextColor, qtyBox, 0.949, 0.957, 0.976)
  try(qtyBox.EnableMouseWheel, qtyBox, true)
  qtyBox:SetScript("OnTextChanged", function(self)
    if w.syncingQty then return end
    local raw = safeStr(try(self.GetText, self)):gsub("[^%d]", "")
    local n = tonumber(raw)
    if n then setCraftQty(w, n, true) end
  end)
  qtyBox:SetScript("OnMouseWheel", function(_, delta)
    setCraftQty(w, (w.craftQty or 1) + (delta > 0 and 1 or -1))
  end)
  qtyBox:SetScript("OnEnterPressed", function(self)
    self:ClearFocus()
    FA.craft(w.selectedRecipe, w.craftQty)
  end)
  qtyBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  w.qtyInput = qtyBox

  w.qtyPlusBtn = makeCraftBtn(ctrlBox, 26, 34, "+", STYLE.btnBronze, function()
    setCraftQty(w, (w.craftQty or 1) + 1)
  end, "Increase quantity")
  w.qtyPlusBtn:SetPoint("LEFT", qtyBoxWrap, "RIGHT", 3, 0)

  w.qtyMaxBtn = makeCraftBtn(ctrlBox, 40, 34, "Max", STYLE.btnBronze, function()
    local av = w.selectedRecipe and w.selectedRecipe.numAvailable or 1
    setCraftQty(w, max(1, av))
  end, "Set maximum quantity")
  w.qtyMaxBtn:SetPoint("LEFT", w.qtyPlusBtn, "RIGHT", 4, 0)

  w.maxQtyText = ctrlBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.maxQtyText:SetPoint("LEFT", w.qtyMaxBtn, "RIGHT", 4, 0)
  w.maxQtyText:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  w.maxQtyText:Hide()

  w.craftOneBtn = makeCraftBtn(ctrlBox, 136, 38, "Craft 1", STYLE.btnPrimary, function()
    FA.craft(w.selectedRecipe, w.craftQty or 1)
  end, "Craft", "Craft the selected quantity of this bandage or remedy.", nil, true)
  w.craftOneBtn:SetPoint("BOTTOMLEFT", ctrlBox, "BOTTOMLEFT", 144, 0)
  if ns.btnSkin and ns.btnSkin.attachSecureOverlay then
    ns.btnSkin.attachSecureOverlay(f, w.craftOneBtn, "FantasyForceFirstAidOpenOne", {
      clicks = "AnyUp",
      attrs = { type = "spell", spell = "First Aid" },
      preClick = function()
        if type(ns.ff) == "table" then ns.ff._inSecureClick = true end
        if ns.btnSkin and ns.btnSkin.releaseProfessions then ns.btnSkin.releaseProfessions() end
        if ns.btnSkin and ns.btnSkin.clearBlizzardWanted then ns.btnSkin.clearBlizzardWanted() end
        FA.blizzardFallback = false
      end,
      postClick = function() if type(ns.ff) == "table" then ns.ff._inSecureClick = false end end,
      shouldShow = function()
        local isDead = ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()
        return (not FA.atFirstAid) and (not isDead) and (not inCombat()) and ctrlBox:IsShown() and w.craftOneBtn:IsShown()
      end,
      onCombatClick = function()
        local isDead = ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()
        if (not FA.atFirstAid) and (not isDead) and inCombat() and print_ then
          print_("Open First Aid waits until combat ends.")
        end
      end,
      dragHandles = { drag, signWrap },
    })
  end

  w.craftAllBtn = makeCraftBtn(ctrlBox, 136, 38, "Craft All", STYLE.btnEmerald, function()
    local r = w.selectedRecipe
    if r and r.numAvailable > 0 then
      FA.craft(r, r.numAvailable)
    end
  end, "Craft All", "Craft as many as your current bag materials allow.", nil, true)
  w.craftAllBtn:SetPoint("BOTTOMRIGHT", ctrlBox, "BOTTOMRIGHT", 0, 0)

  -- Standalone Secure "Open First Aid" Overlay (shown only when opened via /ffaid with no active trade session)
  local standBox = x.newFrame("Frame", nil, rightWell)
  standBox:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -96)
  standBox:SetSize(innerW, 224)
  paintTray(standBox, STYLE.trayFill, STYLE.trayEdge)
  local standMsg = standBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  standMsg:SetPoint("TOP", standBox, "TOP", 0, -34)
  standMsg:SetWidth(innerW - 48)
  standMsg:SetJustifyH("CENTER")
  standMsg:SetText("Your cloth stock is ready above.\nOpen First Aid to browse and craft bandages.")
  standMsg:SetTextColor(STYLE.ivory[1], STYLE.ivory[2], STYLE.ivory[3])
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(standMsg, "body", { color = STYLE.ivory }) end
  local openProfBtn = makeCraftBtn(
    standBox, 196, 38, "Open First Aid", STYLE.btnPrimary,
    nil, "Open First Aid", "Casts First Aid to open your recipes inside Field Medic's Satchel.",
    nil, true
  )
  openProfBtn:SetPoint("BOTTOM", standBox, "BOTTOM", 0, 28)
  if ns.btnSkin and ns.btnSkin.attachSecureOverlay then
    ns.btnSkin.attachSecureOverlay(f, openProfBtn, "FantasyForceOpenFirstAidBtn", {
      clicks = "AnyUp",
      attrs = { type = "spell", spell = "First Aid" },
      preClick = function()
        if type(ns.ff) == "table" then ns.ff._inSecureClick = true end
        if ns.btnSkin and ns.btnSkin.releaseProfessions then ns.btnSkin.releaseProfessions() end
        if ns.btnSkin and ns.btnSkin.clearBlizzardWanted then ns.btnSkin.clearBlizzardWanted() end
        FA.blizzardFallback = false
      end,
      postClick = function() if type(ns.ff) == "table" then ns.ff._inSecureClick = false end end,
      shouldShow = function() return standBox:IsShown() and not (ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()) end,
      onCombatClick = function()
        if inCombat() then
          if print_ then print_("Open First Aid waits until combat ends.") end
        elseif ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead() then
          if print_ then print_("Resurrect to load recipes and craft.") end
        end
      end,
      dragHandles = { drag, signWrap },
    })
  end
  standBox:Hide()
  w.standaloneBox = standBox
  w.standMsg = standMsg
  w.openProfBtn = openProfBtn

  -- Clean centered session footer text below the docked craft bar
  w.sessionText = rightWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.sessionText:SetPoint("BOTTOMLEFT", rightWell, "BOTTOMLEFT", 16, 14)
  w.sessionText:SetPoint("BOTTOMRIGHT", rightWell, "BOTTOMRIGHT", -16, 14)
  w.sessionText:SetJustifyH("CENTER")
  try(w.sessionText.SetWordWrap, w.sessionText, false)
  w.sessionText:SetTextColor(STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
  if ns.btnSkin and ns.btnSkin.styleText then
    ns.btnSkin.styleText(w.sessionText, "chip", { color = STYLE.softSilver })
  end
  updateSessionPlaque()

  -- Stop animations immediately when hidden (0 idle CPU!)
  f:HookScript("OnHide", function()
    w.batch = nil
    w._lastBatchText = nil
    FA.resetAnims()
    if FA.atFirstAid and not w.closing then
      w.folded = true
      pcall(FA.placeReopenIcon)
    end
  end)

  -- ESC closes cleanly via override binding (NEVER UISpecialFrames!)
  if ui.closeOnEscape then
    ui.closeOnEscape(f, true, function() FA.closeSession() end)
  end
  if ns.btnSkin and ns.btnSkin.addResizeGrip then
    ns.btnSkin.addResizeGrip(f, "firstaid", { offsetX = -14, offsetY = 14 })
  end
  if ns.btnSkin and ns.btnSkin.attachProfTabs then
    w.profTabs = ns.btnSkin.attachProfTabs(f, "firstaid", {
      offsetX = 0,
      startY = ns.btnSkin.PROF_TABS_Y or -114,
      dragHandles = { drag, signWrap },
      legacyPosKey = "FirstAidUI",
      close = function() FA.closeSession() end,
      hide = function() FA.close(true) end,
    })
  end

  return w
end

-- ---------------------------------------------------------- Drawing & State Sync --
function recipeMatches(r, filter, q) -- (local: showRecipe's)
  if filter == "ready" and r.numAvailable <= 0 then return false end
  if filter == "skillups" and not r.isSkillUp then return false end
  if filter == "bandages" and not r.isBandage then return false end
  if filter == "fav" and r.isFav ~= true then return false end
  if filter == "tradead" and not r.isTradeAd then return false end
  if q ~= "" then
    local key = r._searchKey or FA.rebuildSearchKey(r)
    if key:find(q, 1, true) == nil then return false end
  end
  return true
end

function FA._drawRecipeRows(w, sel, vis, upW)
  local list = w.catList
  local maxOff = list.maxOff
  if w.leftScroll then
    if type(w.leftScroll.SetRange) == "function" then
      w.leftScroll:SetRange(list:Range())
    elseif maxOff > 0 then
      w.leftScroll:SetMinMaxValues(0, maxOff)
      w.leftScroll:SetValue(w.listOffset)
      w.leftScroll:Show()
    else
      w.leftScroll:Hide()
    end
  end

  local rowW = maxOff > 0 and (w.leftW - 26) or (w.leftW - 16)
  local shown, nums, itemW, nested = list:Place(rowW)
  local rw = itemW or rowW
  local adSt = tradeAdStyle()
  local inAdTab = ((w._lastEffFilter or w.filter) == "tradead")
  for i = 1, FA.LIST_ROWS do
    local row = w.recipeRows[i]
    local r = shown[i]
    if r then
      row.recipe = r
      ns.btnSkin.setWidthIf(row, rw)
      local picked = (sel and r.name == sel.name)
      local isAd = (r.isTradeAd == true)
      if picked then
        row.pickFill:Show(); row.pickBar:Show()
      else
        row.pickFill:Hide(); row.pickBar:Hide()
      end
      if row.adFill then if isAd and inAdTab and not picked then row.adFill:Show() else row.adFill:Hide() end end
      if row.adBar then if isAd then row.adBar:Show(); row.adBar:SetAlpha((inAdTab or picked) and 0.90 or 0.40) else row.adBar:Hide() end end
      local baseBg = (nums[i] % 2 == 1) and STYLE.rowOdd or STYLE.rowEven
      ui.paint(row.bg, (ns.btnSkin and ns.btnSkin.nestedRowColor) and ns.btnSkin.nestedRowColor(baseBg, nested) or baseBg)
      if row.icon and row.icon.tex then
        setTexIfChanged(row.icon.tex, r.icon or FA.ICON)
        setDesatIfChanged(row.icon.tex, r.numAvailable <= 0)
      end
      local rightPad = 10
      if r.numAvailable > 0 then
        ns.btnSkin.setTextIf(row.badge.label, tostring(r.numAvailable))
        if picked then
          ns.btnSkin.setColorIf(row.badge.label, 1.00, 1.00, 1.00)
        else
          ns.btnSkin.setColorIf(row.badge.label, 0.604, 0.643, 0.722)
        end
        row.badge:Show()
        rightPad = rightPad + 26
      else
        row.badge:Hide()
      end
      if row.adBadge then
        if isAd and adSt then
          if ns.btnSkin and ns.btnSkin.styleTradeAdBadge then
            ns.btnSkin.styleTradeAdBadge(row.adBadge, adSt.badgeAd, inAdTab)
          end
          ns.btnSkin.setPointIf(row.adBadge, "RIGHT", row, "RIGHT", -rightPad, 0)
          row.adBadge:Show()
          rightPad = rightPad + 26
        else
          row.adBadge:Hide()
        end
      end
      if row.favBtn and ns.btnSkin and ns.btnSkin.setFavStarState then
        ns.btnSkin.setFavStarState(row.favBtn, r.isFav == true)
        ns.btnSkin.setPointIf(row.favBtn, "RIGHT", row, "RIGHT", -rightPad, 0)
        row.favBtn:SetAlpha((r.isFav == true) and 1.0 or (row._hovered and 0.75 or 0))
        row.favBtn:Show()
        if r.isFav == true then rightPad = rightPad + 18 end
      end
      if ns.btnSkin and ns.btnSkin.setDiffPip then
        ns.btnSkin.setDiffPip(row, r.skillType, r.numAvailable > 0, picked)
      end
      local nameW = max(64, rw - 18 - rightPad - 4)
      ns.btnSkin.setWidthIf(row.name, nameW)
      ns.btnSkin.setPointIf(row.name, "LEFT", row, "LEFT", 18, 0)
      ns.btnSkin.setTextIf(row.name, r.name)
      if picked then
        ns.btnSkin.setColorIf(row.name, 1.00, 1.00, 1.00)
        row.name:SetAlpha(1.0)
      elseif r.skillType == "trivial" then
        ns.btnSkin.setColorIf(row.name, 0.549, 0.584, 0.651)
        row.name:SetAlpha(r.numAvailable > 0 and 0.95 or 0.55)
      else
        ns.btnSkin.setColorIf(row.name, 0.902, 0.922, 0.961)
        row.name:SetAlpha(r.numAvailable > 0 and 1.0 or 0.55)
      end
      local dInfo = STYLE.diff[r.skillType] or STYLE.diff.trivial
      ns.btnSkin.setTextIf(row.sub, r.summary or dInfo.label)
      row:Show()
    else
      row.recipe = nil
      row:Hide()
    end
  end
end

local function loadCachedRecipes(w)
  if not (w and ns.btnSkin and ns.btnSkin.loadProfCache) then return false end
  local cached = ns.btnSkin.loadProfCache("firstaid", "First Aid")
  if not (cached and type(cached.recipes) == "table" and #cached.recipes > 0) then
    w.allRecipes = {}
    w._isCached = false
    w._lastRawCount = 0
    return false
  end
  local list = {}
  for idx, raw in ipairs(cached.recipes) do
    raw.index = raw.index or idx
    raw.api = "cached"
    list[#list + 1] = enrichRecipe(raw)
  end
  ns.btnSkin.tagCategories(list)
  tagTradeAdRecipes(list)
  if ns.btnSkin.countFavorites then
    ns.btnSkin.countFavorites("firstaid", list)
  end
  local sk = safeNum(cached.skill, 0)
  local msk = safeNum(cached.maxSkill, 0)
  if msk <= 0 and ns.btnSkin.skillRank then
    local sr, sm = ns.btnSkin.skillRank("First Aid", 3273)
    if sr and sm and sm > 0 then sk, msk = sr, sm end
  end
  FA.sortRecipes(list, sk, msk)
  w.allRecipes = list
  if sk > 0 or msk > 0 then w.skill, w.maxSkill = sk, msk end
  w._isCached = true
  w._sortDirty = false
  w._lastRawCount = #list
  w._freshCountCache = cached.countCache
  w._freshCountAt = nowTime()
  return true
end

function FA.drawWindow(scrollOnly)
  local w = FA.window
  if not (w and w.frame and w.frame:IsShown()) then return end
  if scrollOnly and w.visibleRecipes and w.catList then
    FA._drawRecipeRows(w, w.selectedRecipe, w.visibleRecipes, w._lastUpW)
    return
  end
  local live = FA.atFirstAid and true or false
  if not live and not w._isCached and #(w.allRecipes or {}) == 0 then
    loadCachedRecipes(w)
  end

  -- 1. Live Cloth-in-Bags Summary Bar
  local freshCache = (w._freshCountCache and w._freshCountAt and (nowTime() - w._freshCountAt) <= 0.05) and w._freshCountCache or nil
  local counts = FA.clothCounts(freshCache)
  w._lastClothCounts = counts
  for _, chip in ipairs(w.clothChips) do
    local cnt = counts[chip.clothId] or 0
    local st = (w.activeClothId == chip.clothId) and STYLE.clothPicked
      or (cnt > 0 and STYLE.clothReady or STYLE.clothEmpty)
    if chip._ffBtnSkin and ns.btnSkin then
      ns.btnSkin.setButtonStyle(chip, st, (w.activeClothId == chip.clothId) or (cnt > 0))
    else
      paintColor(chip.bg, st.fill)
      for _, e in ipairs(chip.edges or {}) do paintColor(e, st.edge) end
    end
    ns.btnSkin.setColorIf(chip.nameText, st.text[1], st.text[2], st.text[3])
    ns.btnSkin.setTextIf(chip.countText, tostring(cnt))
    ns.btnSkin.setColorIf(chip.countText, st.count[1], st.count[2], st.count[3])
    local _, _, _, _, _, liveIcon = getItemInfoSafe(chip.clothId)
    setTexIfChanged(chip.icon.tex, liveIcon or chip.cloth.icon)
    setDesatIfChanged(chip.icon.tex, cnt == 0)
  end

  -- 2. Skill Progress Bar & Blizzard UI button
  local skill, maxSkill = w.skill or 0, w.maxSkill or 0
  if maxSkill <= 0 and ns.btnSkin and ns.btnSkin.skillRank then
    local sr, sm = ns.btnSkin.skillRank("First Aid", 3273)
    if sr and sm and sm > 0 then skill, maxSkill = sr, sm end
  end
  if maxSkill > 0 then
    ns.btnSkin.setTextIf(w.skillText, tostring(skill) .. " / " .. tostring(maxSkill))
    local pct = max(0.02, min(1.0, skill / maxSkill))
    if w.skillBar and w.skillBar._ffBarSkin and ns.btnSkin then
      ns.btnSkin.setBarProgress(w.skillBar, pct, { trackW = w.skillTrackW })
    else
      w.skillFill:SetWidth(max(2, floor((w.skillTrackW or 146) * pct + 0.5)))
      w.skillFill:Show()
    end
    ns.btnSkin.noteSkill(w.skillBar, skill)
  else
    ns.btnSkin.setTextIf(w.skillText, "First Aid")
    if w.skillBar and w.skillBar._ffBarSkin and ns.btnSkin then
      ns.btnSkin.setBarProgress(w.skillBar, 0, { hide = true })
    else
      w.skillFill:Hide()
    end
  end
  if w.blizzardBtn then
    if FA.atFirstAid then w.blizzardBtn:Show() else w.blizzardBtn:Hide() end
  end

  -- 3. Filter Pills + Visible Recipes
  local hasAd = supportsTradeAd()
  local adCount, _, adChanged = tagTradeAdRecipes(w.allRecipes)
  local favCount = (ns.btnSkin and ns.btnSkin.countFavorites) and ns.btnSkin.countFavorites("firstaid", w.allRecipes) or 0
  if #(w.allRecipes or {}) > 1 and (w._sortDirty ~= false or adChanged or w._lastAdCount ~= adCount) then
    FA.sortRecipes(w.allRecipes, skill, maxSkill)
    w._sortDirty = false
  end
  w._lastAdCount = adCount
  local readyCount = 0
  for _, r in ipairs(w.allRecipes or {}) do
    if r.numAvailable > 0 then readyCount = readyCount + 1 end
  end
  if not w.userPickedFilter then
    w.filter = readyCount > 0 and "ready" or "all"
  end
  if not hasAd and w.filter == "tradead" then
    w.filter = "all"
  end
  local asked = live and ns.btnSkin.takeAskedRecipe(w.allRecipes)
  if asked then showRecipe(w, asked) end
  local q = ns.btnSkin.searchText(w)
  local effFilter = ns.btnSkin.effectiveSearchFilters(w, q)
  w._lastEffFilter = effFilter
  if w.filterBtns.ready and w.filterBtns.ready.label then
    ns.btnSkin.setTextIf(w.filterBtns.ready.label, readyCount > 0 and ("Ready (" .. readyCount .. ")") or "Ready")
  end
  if w.favToggleBtn and ns.btnSkin and ns.btnSkin.setFavFilterBtn then
    ns.btnSkin.setFavFilterBtn(w.favToggleBtn, effFilter == "fav", favCount, STYLE.pillIdle, STYLE.pillActive)
  elseif w.filterBtns.fav and w.filterBtns.fav.label then
    ns.btnSkin.setTextIf(w.filterBtns.fav.label, favCount > 0 and ("Favs (" .. favCount .. ")") or "Favs")
  end
  if w.filterBtns.tradead and w.filterBtns.tradead.label then
    ns.btnSkin.setTextIf(w.filterBtns.tradead.label, adCount > 0 and ("Ad (" .. adCount .. ")") or "Ad")
  end
  for key, btn in pairs(w.filterBtns) do
    if key ~= "fav" or not w.favToggleBtn then
      stylePill(btn, effFilter == key)
    end
  end

  local vis = {}
  for _, r in ipairs(w.allRecipes or {}) do
    if recipeMatches(r, effFilter, q) then
      vis[#vis + 1] = r
    end
  end
  w.visibleRecipes = vis

  -- Keep selection valid
  local list = w.catList
  list:Set(vis, q)
  local function isPicked(r) return r.name == w.pickedKey end
  local viewFilter = (q ~= "" or w.userPickedFilter) and effFilter or "auto"
  local sel = ns.btnSkin.pickedRecipe(w, vis, w.allRecipes, isPicked,
    viewFilter .. "\n" .. q)
  if sel then w.pickedKey = sel.name end
  -- in sight when the window opens, when it's asked for and when the list picks another; never pulled back from a scroll
  if w._reveal or (sel and sel.name) ~= (w.selectedRecipe and w.selectedRecipe.name) then list:Reveal(isPicked) end
  if #vis > 0 then w._reveal = nil end
  if sel ~= w.selectedRecipe then
    w.selectedRecipe = sel
    setCraftQty(w, 1)
  else
    setCraftQty(w, w.craftQty or 1)
  end
  local selKey = sel and ((sel.name or "") .. ":" .. tostring(sel.recipeID or sel.index or "")) or nil
  if selKey ~= w._lastReagentRecipeKey then
    w._lastReagentRecipeKey = selKey
    w.reagentScroll = 0
  end

  local dead = ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()
  local hasRecipes = #(w.allRecipes or {}) > 0
  local canCraftLive = live and not dead

  -- 4. Draw Left Recipe List
  if #vis == 0 then
    if not live and not hasRecipes then
      ns.btnSkin.setTextIf(w.leftEmpty, dead and "No saved recipes yet. Resurrect and open First Aid once to cache them." or "Cast First Aid to load your recipes.")
    elseif q ~= "" then
      ns.btnSkin.setTextIf(w.leftEmpty, "No recipes match '" .. q .. "'.")
    elseif effFilter == "ready" then
      ns.btnSkin.setTextIf(w.leftEmpty, "No craftable recipes in bags. Click All to browse.")
    elseif effFilter == "fav" then
      ns.btnSkin.setTextIf(w.leftEmpty, "No favorite recipes yet - click a star to pin one.")
    elseif effFilter == "tradead" then
      ns.btnSkin.setTextIf(w.leftEmpty, "No recipes in your Trade Ad yet. Select a recipe and click + Trade Ad.")
    else
      ns.btnSkin.setTextIf(w.leftEmpty, "No First Aid recipes found.")
    end
    w.leftEmpty:Show()
  else
    w.leftEmpty:Hide()
  end

  local upW = (ns.btnSkin and ns.btnSkin.skillUpsRoom) and ns.btnSkin.skillUpsRoom(vis, "skillType") or 0
  w._lastUpW = upW
  FA._drawRecipeRows(w, sel, vis, upW)











  -- 5. Draw Right Active-Kit & Craft Pane
  if not live and not hasRecipes then
    ns.btnSkin.setTextIf(w.heroName, "Field Medic's Satchel")
    setTexIfChanged(w.heroIconWrap.tex, FA.ICON)
    if w.heroFavBtn then w.heroFavBtn:Hide() end
    setBadge(w.diffBadge, dead and "Dead" or "Standby", STYLE.diff.trivial, 56, 80)
    w.diffBadge:Show()
    w.availBadge:Hide()
    if w.tradeAdBtn then w.tradeAdBtn:Hide() end
    if w.reqStrip then w.reqStrip:Hide() end
    ns.btnSkin.setTextIf(w.heroSummary, dead and "Cannot load recipes while dead." or "Live bag cloth inventory ready above.")
    w.reagentBox:Hide()
    w.ctrlBox:Hide()
    if w.standMsg then
      ns.btnSkin.setTextIf(w.standMsg, dead and "Open First Aid once while alive to cache recipes for offline browsing." or "Your cloth stock is ready above.\nOpen First Aid to browse and craft bandages.")
    end
    if w.openProfBtn then
      if dead then w.openProfBtn:Hide() else w.openProfBtn:Show() end
    end
    w.standaloneBox:Show()
    local standState = dead and "dead" or "stand"
    if w._lastStandaloneState ~= standState then
      w._lastStandaloneState = standState
      if ns.btnSkin and ns.btnSkin.syncSecureOverlays and not inCombat() then
        ns.btnSkin.syncSecureOverlays(w.frame)
      end
    end
  elseif sel then
    w.standaloneBox:Hide()
    w.reagentBox:Show()
    w.ctrlBox:Show()

    setTexIfChanged(w.heroIconWrap.tex, sel.icon or FA.ICON)
    setDesatIfChanged(w.heroIconWrap.tex, sel.numAvailable <= 0)
    if w.heroFavBtn and ns.btnSkin and ns.btnSkin.setFavStarState then
      ns.btnSkin.setFavStarState(w.heroFavBtn, sel.isFav == true)
      w.heroFavBtn:Show()
    end
    ns.btnSkin.setTextIf(w.heroName, sel.name)
    local capped = (maxSkill > 0 and skill >= maxSkill)
    local dInfo = STYLE.diff[sel.skillType] or STYLE.diff.trivial
    if dead then
      setBadge(w.diffBadge, "Dead", STYLE.diff.trivial, 52, 82)
      w.diffBadge:Show()
      ns.btnSkin.setPointIf(w.availBadge, "LEFT", w.diffBadge, "RIGHT", 6, 0)
    elseif capped then
      w.diffBadge:Hide()
      ns.btnSkin.setPointIf(w.availBadge, "TOPLEFT", w.heroBanner, "TOPLEFT", 58, -43)
    else
      setBadge(w.diffBadge, dInfo.label, dInfo, 52, 82)
      w.diffBadge:Show()
      ns.btnSkin.setPointIf(w.availBadge, "LEFT", w.diffBadge, "RIGHT", 6, 0)
    end
    w.availBadge:Show()
    if sel.numAvailable > 0 then
      setBadge(w.availBadge, "Can craft: " .. sel.numAvailable, STYLE.badgeReady, 74, 124)
    else
      setBadge(w.availBadge, "Need mats", STYLE.badgeShort, 68, 100)
    end
    if w.tradeAdBtn then
      local isBoP = sel._isBoP
      if isBoP == nil then
        isBoP = (ns.rpTradeAd and type(ns.rpTradeAd.isRecipeBoP) == "function" and ns.rpTradeAd.isRecipeBoP(sel) == true) and true or false
        sel._isBoP = isBoP
      end
      if hasAd and not isBoP then
        styleTradeAdToggle(w.tradeAdBtn, sel.isTradeAd == true)
        w.tradeAdBtn:Show()
        if w.heroFavBtn then ns.btnSkin.setPointIf(w.heroFavBtn, "TOPRIGHT", w.heroBanner, "TOPRIGHT", -82, -3) end
      else
        w.tradeAdBtn:Hide()
        if w.heroFavBtn then ns.btnSkin.setPointIf(w.heroFavBtn, "TOPRIGHT", w.heroBanner, "TOPRIGHT", 0, -3) end
      end
    end
    ns.btnSkin.setTextIf(w.heroSummary, sel.summary or "")

    ensureAidTools(sel, live)
    local showReq = false
    if w.reqStrip and ns.btnSkin and ns.btnSkin.updateReqStrip then
      showReq = ns.btnSkin.updateReqStrip(w.reqStrip, sel.tools)
    end
    local visMax = showReq and 5 or FA.MAX_REAGENTS
    w._visibleReagentRows = visMax
    ns.btnSkin.setPointIf(w.reagentBox, "TOPLEFT", w.rightWell, "TOPLEFT", 16, showReq and -114 or -88)
    local boxH = 24 + visMax * 38 - 4
    ns.btnSkin.setHeightIf(w.reagentBox, boxH)
    local regs = sel.reagents or {}
    local nRegs = #regs
    local maxRegScroll = max(0, nRegs - visMax)
    w.reagentScroll = max(0, min(maxRegScroll, w.reagentScroll or 0))
    local hasRegScroll = nRegs > visMax
    if w.reagentTitle then
      if hasRegScroll then
        local firstIdx = w.reagentScroll + 1
        local lastIdx = min(nRegs, w.reagentScroll + visMax)
        ns.btnSkin.setTextIf(w.reagentTitle, "Reagents " .. tostring(firstIdx) .. "-" .. tostring(lastIdx) .. " of " .. tostring(nRegs))
      else
        ns.btnSkin.setTextIf(w.reagentTitle, "Reagents")
      end
    end
    if w.reagentScrollTrack then
      if type(w.reagentScrollTrack.SetRange) == "function" then
        w.reagentScrollTrack:SetRange(w.reagentScroll, visMax, nRegs)
      elseif hasRegScroll then
        local trackH = max(24, boxH - 24)
        w.reagentScrollTrack:SetSize(6, trackH)
        w.reagentScrollTrack:ClearAllPoints()
        w.reagentScrollTrack:SetPoint("TOPRIGHT", w.reagentBox, "TOPRIGHT", 0, -24)
        if w.reagentScrollThumb then
          local innerH = max(16, trackH - 2)
          local thumbH = max(18, floor(innerH * (visMax / nRegs) + 0.5))
          local maxTravel = max(0, innerH - thumbH)
          local thumbY = (maxRegScroll > 0) and floor(maxTravel * (w.reagentScroll / maxRegScroll) + 0.5) or 0
          w.reagentScrollThumb:SetSize(4, thumbH)
          w.reagentScrollThumb:ClearAllPoints()
          w.reagentScrollThumb:SetPoint("TOP", w.reagentScrollTrack, "TOP", 0, -1 - thumbY)
          w.reagentScrollThumb:Show()
        end
        w.reagentScrollTrack:Show()
      else
        w.reagentScrollTrack:Hide()
      end
    end
    local innerW = w.rightW - 32
    local rowW = innerW - (hasRegScroll and 12 or 0)
    for i = 1, FA.MAX_REAGENTS do
      local rr = w.reagentRows[i]
      if rr then
        ns.btnSkin.setSizeIf(rr, rowW, 34)
        ns.btnSkin.setPointIf(rr, "TOPLEFT", w.reagentBox, "TOPLEFT", 0, -24 - (i - 1) * 38)
      end
    end

    -- Reagent rows
    local allMet = true
    for j = 1, nRegs do
      local reg = regs[j]
      if (reg.have or 0) < (reg.count or 1) then
        allMet = false
        break
      end
    end
    for i = 1, FA.MAX_REAGENTS do
      local rr = w.reagentRows[i]
      local regIdx = w.reagentScroll + i
      local reg = (i <= visMax) and regs[regIdx] or nil
      if reg then
        rr.reagent = reg
        setTexIfChanged(rr.icon.tex, reg.icon or x.QUESTION_ICON)
        ns.btnSkin.setTextIf(rr.name, reg.name)
        local met = (reg.have or 0) >= (reg.count or 1)
        ns.btnSkin.setTextIf(rr.countBadge.label, tostring(reg.have or 0) .. " / " .. tostring(reg.count or 1))
        if met then
          ns.btnSkin.setColorIf(rr.countBadge.label, STYLE.emeraldText[1], STYLE.emeraldText[2], STYLE.emeraldText[3])
        else
          ns.btnSkin.setColorIf(rr.countBadge.label, STYLE.coralText[1], STYLE.coralText[2], STYLE.coralText[3])
        end
        rr:Show()
        if GameTooltip and type(GameTooltip.IsOwned) == "function" and try(GameTooltip.IsOwned, GameTooltip, rr) == true then
          local onEnter = rr:GetScript("OnEnter")
          if type(onEnter) == "function" then pcall(onEnter, rr) end
        end
      else
        rr.reagent = nil
        rr:Hide()
      end
    end
    if allMet and #(sel.reagents or {}) > 0 then
      ns.btnSkin.setTextIf(w.reagentStatus, sel.numAvailable > 0 and ("All mats ready - Can craft " .. tostring(sel.numAvailable)) or "All mats ready")
      ns.btnSkin.setColorIf(w.reagentStatus, STYLE.emeraldText[1], STYLE.emeraldText[2], STYLE.emeraldText[3])
    elseif #(sel.reagents or {}) == 0 then
      ns.btnSkin.setTextIf(w.reagentStatus, "No reagents")
      ns.btnSkin.setColorIf(w.reagentStatus, STYLE.softSilver[1], STYLE.softSilver[2], STYLE.softSilver[3])
    else
      ns.btnSkin.setTextIf(w.reagentStatus, "Missing mats")
      ns.btnSkin.setColorIf(w.reagentStatus, STYLE.coralText[1], STYLE.coralText[2], STYLE.coralText[3])
    end

    local toolsMet = not (sel.tools and sel.tools.allMet == false)
    local canCraft = canCraftLive and (sel.numAvailable > 0) and toolsMet
    ns.btnSkin.setTextIf(w.maxQtyText, "Max: " .. tostring(sel.numAvailable))
    setBtnEnabled(w.qtyMinusBtn, canCraft and (w.craftQty or 1) > 1)
    setBtnEnabled(w.qtyPlusBtn, canCraft and (w.craftQty or 1) < sel.numAvailable)
    setBtnEnabled(w.qtyMaxBtn, canCraft and sel.numAvailable > 1)
    local canOpen = (not live) and (not dead) and (not inCombat())
    if canOpen and w.craftOneBtn and ns.btnSkin and ns.btnSkin.aimSecure and ns.btnSkin.profClick then
      local spec = ns.btnSkin.profTabSpec and ns.btnSkin.profTabSpec("firstaid") or nil
      local spName = (spec and ns.btnSkin.knownSpell and ns.btnSkin.knownSpell(spec)) or "First Aid"
      ns.btnSkin.aimSecure(w.craftOneBtn, ns.btnSkin.profClick("firstaid", spName))
    end
    setBtnEnabled(w.craftOneBtn, canCraft or canOpen)
    local openMode = canOpen and "open" or (live and "live" or "off")
    if w._lastFaOpenMode ~= openMode then
      w._lastFaOpenMode = openMode
      if ns.btnSkin and ns.btnSkin.syncSecureOverlays then
        ns.btnSkin.syncSecureOverlays(w.frame)
      end
    end
    setBtnEnabled(w.craftAllBtn, canCraft)
    if w.craftOneBtn and w.craftOneBtn.labelText then
      if dead then
        ns.btnSkin.setTextIf(w.craftOneBtn.labelText, "Resurrect to Craft")
      elseif not live then
        ns.btnSkin.setTextIf(w.craftOneBtn.labelText, "Open First Aid")
      else
        ns.btnSkin.setTextIf(w.craftOneBtn.labelText, "Craft " .. tostring(w.craftQty or 1))
      end
    end
    if w.craftAllBtn and w.craftAllBtn.labelText then
      ns.btnSkin.setTextIf(w.craftAllBtn.labelText, canCraft and ("Craft All (" .. sel.numAvailable .. ")") or "Craft All")
    end
  else
    w.standaloneBox:Hide()
    w.reagentBox:Show()
    w.ctrlBox:Show()
    w.heroIconWrap.tex:SetTexture(FA.ICON)
    if w.heroFavBtn then w.heroFavBtn:Hide() end
    ns.btnSkin.setTextIf(w.heroName, "No recipe selected")
    setBadge(w.diffBadge, "Empty", STYLE.diff.trivial, 48, 70)
    w.diffBadge:Show()
    w.availBadge:Hide()
    if w.tradeAdBtn then w.tradeAdBtn:Hide() end
    if w.reqStrip then w.reqStrip:Hide() end
    ns.btnSkin.setTextIf(w.heroSummary, "Adjust your filter or search to select a recipe.")
    w.reagentScroll = 0
    if w.reagentTitle then ns.btnSkin.setTextIf(w.reagentTitle, "Reagents") end
    if w.reagentScrollTrack then w.reagentScrollTrack:Hide() end
    for i = 1, FA.MAX_REAGENTS do w.reagentRows[i]:Hide() end
    ns.btnSkin.setTextIf(w.reagentStatus, "")
    setBtnEnabled(w.qtyMinusBtn, false)
    setBtnEnabled(w.qtyPlusBtn, false)
    setBtnEnabled(w.qtyMaxBtn, false)
    setBtnEnabled(w.craftOneBtn, false)
    setBtnEnabled(w.craftAllBtn, false)
  end

  if (live or hasRecipes) and w._lastStandaloneState ~= "active" then
    w._lastStandaloneState = "active"
    if ns.btnSkin and ns.btnSkin.syncSecureOverlays then
      ns.btnSkin.syncSecureOverlays(w.frame)
    end
  end

  updateSessionPlaque()
  FA.updateProgressIdle()
end

local function rawFirstAidCount()
  if type(GetNumTradeSkills) == "function" then
    return safeNum(try(GetNumTradeSkills), 0)
  end
  if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function" then
    local ids = try(C_TradeSkillUI.GetAllRecipeIDs)
    return type(ids) == "table" and #ids or 0
  end
  return 0
end

local function recordScanMeta(w, countCache, rawCount, fp, api)
  if not w then return end
  local t = nowTime()
  w._lastScanAt = t
  w._lastRawCount = rawCount or 0
  w._lastScanSkill = w.skill or 0
  w._lastScanMaxSkill = w.maxSkill or 0
  w._lastScanFp = fp
  w._lastScanApi = api
  w._forceFullRefresh = false
  w._freshCountCache = countCache
  w._freshCountAt = t
  w._sortDirty = false
end

function FA.refresh()
  local w = FA.window
  if not w then return end
  if FA.atFirstAid and FA.isFirstAidOpen() then
    w._isCached = false
    local list, sk, msk, countCache, rawCount, fp, api = FA.scanRecipes()
    w.allRecipes, w.skill, w.maxSkill = list, sk, msk
    recordScanMeta(w, countCache, rawCount, fp, api)
  else
    loadCachedRecipes(w)
  end
  if w.frame and w.frame:IsShown() then
    FA.drawWindow()
  end
end

-- Fast bag-count-only refresh: updates reagent bag counts and craftable counts
-- without re-querying GetTradeSkillInfo/GetTradeSkillItemLink/GetTradeSkillReagentInfo.
function FA.refreshCounts(reuseShared, noDraw)
  local w = FA.window
  if not w then return false end
  local isOpenLive = FA.atFirstAid and FA.isFirstAidOpen()
  if isOpenLive then
    local rawNow = rawFirstAidCount()
    if not w.allRecipes or #w.allRecipes == 0 or (w._lastRawCount ~= nil and rawNow ~= w._lastRawCount) then
      if noDraw then return false end
      return FA.refresh()
    end
  else
    if not w.allRecipes or #w.allRecipes == 0 then
      if noDraw then return false end
      return FA.refresh()
    end
  end
  local countCache = (ns.btnSkin and ns.btnSkin.buildBagCountCache) and ns.btnSkin.buildBagCountCache(reuseShared) or {}
  local availChanged, anyChanged = false, false
  for _, r in ipairs(w.allRecipes) do
    local regs = r.reagents
    if type(regs) == "table" and #regs > 0 then
      local minAvail = nil
      for _, reg in ipairs(regs) do
        local have = reg.have or 0
        if reg.id then
          have = getItemCountCached(reg.id, countCache)
        end
        if have ~= (reg.have or 0) then
          reg.have = have
          anyChanged = true
        end
        local req = max(1, reg.count or 1)
        local c = floor(have / req)
        if minAvail == nil or c < minAvail then minAvail = c end
      end
      local newAvail = minAvail or 0
      if newAvail ~= (r.numAvailable or 0) then
        r.numAvailable = newAvail
        availChanged = true
        anyChanged = true
      end
    end
  end
  if not anyChanged then
    local prevC = w._lastClothCounts or {}
    for _, c in ipairs(FA.CLOTHS) do
      if getItemCountCached(c.id, countCache) ~= prevC[c.id] then
        anyChanged = true
        break
      end
    end
  end
  w._freshCountCache = countCache
  w._freshCountAt = nowTime()
  if availChanged then
    w._sortDirty = true
  end
  if not noDraw and anyChanged and w.frame and w.frame:IsShown() then
    FA.drawWindow()
  end
  return true
end

function FA._toolsChangedForSelected(w)
  local sel = w and w.selectedRecipe
  if not sel then return false end
  local arg = (sel.api == "modern") and sel.recipeID or sel.index
  if not arg then return false end
  local liveTools = (ns.btnSkin and ns.btnSkin.readTools) and ns.btnSkin.readTools(sel.api or "classic", arg) or nil
  local prevAll = not (sel.tools and sel.tools.allMet == false)
  local liveAll = not (liveTools and liveTools.allMet == false)
  if prevAll ~= liveAll then
    for _, r in ipairs(w.allRecipes or {}) do r.tools = nil end
    sel.tools = liveTools
    return true
  end
  return false
end

function FA.patchArrivedItems(arrived)
  if type(arrived) ~= "table" or next(arrived) == nil then return false end
  for id in pairs(arrived) do itemInfoCache[id] = nil end
  local w = FA.window
  if not (w and w.frame and w.frame:IsShown()) then return false end
  local changed = false
  for _, c in ipairs(FA.CLOTHS) do
    if arrived[c.id] then changed = true; break end
  end
  for _, r in ipairs(w.allRecipes or {}) do
    local recChanged = false
    if r.itemID and arrived[r.itemID] then
      r._isBoP = nil
      local _, iLink, iQ, _, _, iIcon = getItemInfoSafe(r.itemID)
      if iLink and iLink ~= "" and safeStr(r.itemLink) == "" then r.itemLink = iLink; recChanged = true end
      if iQ and iQ ~= r.quality then r.quality = iQ; recChanged = true end
      if iIcon and (not r.icon or r.icon == FA.ICON or r.icon == x.QUESTION_ICON) then
        r.icon = iIcon; recChanged = true
      end
    end
    for _, reg in ipairs(r.reagents or {}) do
      if reg.id and arrived[reg.id] then
        local nm, ic, lk = resolveAidReagent(reg.id, nil, nil, reg.index, reg.link)
        if nm and nm ~= "" and nm ~= reg.name then reg.name = nm; recChanged = true end
        if ic and ic ~= reg.icon then reg.icon = ic; recChanged = true end
        if lk and lk ~= "" and lk ~= reg.link then reg.link = lk; recChanged = true end
      end
    end
    if recChanged then
      changed = true
      FA.rebuildSearchKey(r)
    end
  end
  if changed then
    FA.drawWindow()
  end
  return changed
end

FA.REFRESH_DEBOUNCE = 0.08
local refreshQueued = false
local refreshPendingKind = nil
function FA.refreshSoon(kind)
  kind = kind or "full"
  local w = FA.window
  -- Skip redundant TRADE_SKILL_UPDATE burst immediately after FA.open() if unchanged
  if (kind == "update" or kind == "list") and w and w._lastScanAt and (nowTime() - w._lastScanAt) <= 0.12 then
    local rawNow = rawFirstAidCount()
    local _, curSk, curMax = FA.readSkill()
    if rawNow == (w._lastRawCount or 0) and curSk == (w._lastScanSkill or 0) and curMax == (w._lastScanMaxSkill or 0) then
      return
    end
  end
  if kind == "full" or kind == "list" or kind == "update" or (kind == "skill" and refreshPendingKind == "bags") then
    if kind == "full" or refreshPendingKind ~= "full" then
      refreshPendingKind = kind
    end
  elseif not refreshPendingKind then
    refreshPendingKind = kind
  end
  if refreshQueued then return end
  refreshQueued = true
  after(FA.REFRESH_DEBOUNCE, function()
    refreshQueued = false
    local runKind = refreshPendingKind or "full"
    refreshPendingKind = nil
    if runKind == "skill" and FA.window and FA.isFirstAidOpen() then
      local _, sk, msk = FA.readSkill()
      if sk ~= FA.window.skill or msk ~= FA.window.maxSkill then runKind = "full" end
    end
    local win = FA.window
    local isRecentList = (runKind == "list" and win and win._lastScanAt and (nowTime() - win._lastScanAt) <= 0.12)
    if (runKind == "update" or isRecentList) and win and FA.isFirstAidOpen() and type(win.allRecipes) == "table" and #win.allRecipes > 0 then
      local rawNow = rawFirstAidCount()
      local _, curSk, curMax = FA.readSkill()
      if rawNow == (win._lastRawCount or 0)
        and curSk == (win._lastScanSkill or 0)
        and curMax == (win._lastScanMaxSkill or 0) then
        if FA._toolsChangedForSelected(win) then
          pcall(FA.refreshCounts, true, true)
          if win.frame and win.frame:IsShown() then pcall(FA.drawWindow) end
          return
        end
        pcall(FA.refreshCounts, true)
        return
      end
    end
    if runKind == "bags" or runKind == "skill" then
      pcall(FA.refreshCounts, true)
    else
      if ns.btnSkin and ns.btnSkin.invalidateOpenProfSnapshot then
        ns.btnSkin.invalidateOpenProfSnapshot()
      end
      pcall(FA.refresh)
    end
  end)
end

-- ------------------------------------------ Open, Close, Fallback & Reopen Icon --
function FA.isOpen()
  return FA.window and FA.window.frame and FA.window.frame:IsShown() and true or false
end

function FA.placeReopenIcon()
  if ns.ff and ns.ff.useBlizzardProfFrames and ns.ff.useBlizzardProfFrames() then
    ns.btnSkin.placeBackButton(FA.reopenIcon, nil)
    return
  end
  local anchor
  if FA.atFirstAid and FA.isFirstAidOpen() and not FA.isOpen() then
    if type(TradeSkillFrame) == "table" and not FA.isHidden(TradeSkillFrame) and try(TradeSkillFrame.IsVisible, TradeSkillFrame) == true then
      anchor = TradeSkillFrame
    elseif type(ProfessionsFrame) == "table" and not FA.isHidden(ProfessionsFrame) and try(ProfessionsFrame.IsVisible, ProfessionsFrame) == true then
      anchor = ProfessionsFrame
    end
  end
  if anchor and not FA.reopenIcon then
    FA.reopenIcon = ns.btnSkin.makeBackButton("FantasyForceFirstAidReopenIcon", "Field Medic's Satchel", function()
      FA.blizzardFallback = false
      if FA.replacesFirstAid() then enforceOverride() end
      FA.open()
    end)
  end
  ns.btnSkin.placeBackButton(FA.reopenIcon, anchor)
end

local function canReuseLiveAidRecipes(w)
  if not (w and FA.atFirstAid and FA.isFirstAidOpen()) then return false end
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
  else
    rawNow = rawFirstAidCount()
  end
  if rawNow <= 0 or rawNow ~= (w._lastRawCount or 0) then return false end
  local _, sk, msk = FA.readSkill()
  if safeNum(sk, 0) ~= safeNum(w._lastScanSkill, 0) or safeNum(msk, 0) ~= safeNum(w._lastScanMaxSkill, 0) then
    return false
  end
  if ns.btnSkin and ns.btnSkin.profFingerprint then
    local fp = ns.btnSkin.profFingerprint(api, "First Aid", rawNow, ids)
    if w._lastScanFp and fp ~= w._lastScanFp then return false end
  end
  return true
end

-- fromPie: it was picked on the T pie, so the window plays its opening (BtnSkin.lua's isFromPie).
function FA.open(fromPie)
  local w = FA.makeWindow()
  if not w then return false end
  w.folded = false
  w.userPickedFilter = false
  w.listOffset = 0
  w._pickView, w._reveal = nil, true
  if FA.atFirstAid and FA.isFirstAidOpen() then
    if canReuseLiveAidRecipes(w) then
      for _, r in ipairs(w.allRecipes) do r.tools = nil end
      w._lastScanAt = nowTime()
      FA.refreshCounts(true, true)
    else
      w._isCached = false
      local list, sk, msk, countCache, rawCount, fp, api = FA.scanRecipes()
      w.allRecipes, w.skill, w.maxSkill = list, sk, msk
      recordScanMeta(w, countCache, rawCount, fp, api)
    end
  else
    loadCachedRecipes(w)
  end
  local wasShown = w.frame:IsShown() and true or false
  if not wasShown and ns.btnSkin and ns.btnSkin.placeProfWindow then
    ns.btnSkin.placeProfWindow(w.frame, nil, "FirstAidUI")
  end
  w.frame:Show()
  if ns.btnSkin and ns.btnSkin.setLastProfPanel then ns.btnSkin.setLastProfPanel("firstaid") end
  if ns.btnSkin and ns.btnSkin.snapFrame then ns.btnSkin.snapFrame(w.frame) end
  FA.drawWindow()
  if ns.btnSkin and ns.btnSkin.closeOtherProfWindows then ns.btnSkin.closeOtherProfWindows(w.frame) end
  if not wasShown and ns.btnSkin then
    if ns.btnSkin.playPanelSound then ns.btnSkin.playPanelSound("firstaid", true) end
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
  pcall(FA.placeReopenIcon)
  return true
end

function FA.close(quiet)
  FA.resetAnims()
  local w = FA.window
  if w then
    w.batch = nil
    w._lastBatchText = nil
    local wasShown = w.frame and w.frame:IsShown() and true or false
    w.closing = true
    w.frame:Hide()
    w.closing = false
    w.folded = false
    if not quiet and wasShown and ns.btnSkin and ns.btnSkin.playPanelSound then
      ns.btnSkin.playPanelSound("firstaid", false)
    end
  end
  pcall(FA.placeReopenIcon)
end

-- 1-click "Blizzard UI" fallback: restores Blizzard's First Aid frame without closing the trade skill session
function FA.showBlizzardUI()
  FA.blizzardFallback = true
  restoreAllBlizzard()
  local w = FA.window
  if w then
    w.closing = true
    w.frame:Hide()
    w.closing = false
    w.folded = true
  end
  pcall(FA.placeReopenIcon)
end

-- X / ESC close: hides our window, restores Blizzard's frame parent, and closes the First Aid session cleanly
function FA.closeSession()
  local wasOpen = FA.atFirstAid or FA.isFirstAidOpen()
  FA.blizzardFallback = false
  FA.atFirstAid = false
  FA.close()
  restoreAllBlizzard()
  if wasOpen then
    if type(CloseTradeSkill) == "function" then
      try(CloseTradeSkill)
    end
    if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.CloseTradeSkill) == "function" then
      try(C_TradeSkillUI.CloseTradeSkill)
    end
  end
  pcall(FA.placeReopenIcon)
end

function FA.setReplacesFirstAid(on)
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if on then
    FantasyForceCharDB.firstAidUiReplace = nil
  else
    FantasyForceCharDB.firstAidUiReplace = false
  end
  if FA.atFirstAid and FA.isFirstAidOpen() then
    if FA.replacesFirstAid() and not inCombat() then
      FA.blizzardFallback = false
      enforceOverride()
      FA.open()
    else
      restoreAllBlizzard()
      FA.close()
    end
  end
  pcall(FA.placeReopenIcon)
end

function FA.syncGlobalProfPref()
  if FA.atFirstAid and FA.isFirstAidOpen() and FA.replacesFirstAid() and not inCombat() then
    FA.blizzardFallback = false
    enforceOverride()
    FA.open()
  end
  pcall(FA.placeReopenIcon)
end

-- Slash command handler (/ffaid and /ff firstaid)
function FA.command(rest)
  local arg = safeStr(rest):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if arg == "on" then
    FA.setReplacesFirstAid(true)
    if print_ then print_("Field Medic's Satchel First Aid UI override: ON.") end
    return
  elseif arg == "off" then
    FA.setReplacesFirstAid(false)
    if print_ then print_("Field Medic's Satchel First Aid UI override: OFF (using Blizzard UI).") end
    return
  elseif arg == "blizzard" or arg == "blizz" then
    if FA.atFirstAid and FA.isFirstAidOpen() then
      FA.showBlizzardUI()
    elseif print_ then
      print_("Open First Aid first to switch to Blizzard UI.")
    end
    return
  end
  if FA.isOpen() then
    if FA.atFirstAid then
      FA.closeSession()
    else
      FA.close()
    end
  else
    FA.open()
  end
end

-- Register /ffaid directly via SlashCmdList (zero edits needed in FantasyForce.lua)
SLASH_FANTASYFORCEFIRSTAID1 = "/ffaid"
if type(SlashCmdList) == "table" then
  SlashCmdList["FANTASYFORCEFIRSTAID"] = function(msg)
    FA.command(msg)
  end
end

-- ------------------------------------------------------------------ Events --
local function matchingRecipeForCast(spellId)
  local w = FA.window
  if not w then return nil end
  local castName, _, _, startMS, endMS = try(UnitCastingInfo, "player")
  castName = safeStr(castName)
  local dur = 1.8
  if not isSecret(startMS) and not isSecret(endMS) and type(startMS) == "number" and type(endMS) == "number" and endMS > startMS then
    dur = (endMS - startMS) / 1000
  end
  local sid = (not isSecret(spellId)) and tonumber(spellId) or nil
  for _, r in ipairs(w.allRecipes or {}) do
    if (sid and r.recipeID == sid) or (castName ~= "" and r.name:lower() == castName:lower()) then
      return r, dur
    end
  end
  if FA.lastCraftRecipe and sid and FA.lastCraftRecipe.recipeID == sid then
    return FA.lastCraftRecipe, dur
  end
  return nil, dur
end

local function onTradeSkillShow()
  if FA.isFirstAidOpen() then
    if isHeldOut() then return end -- K: closed or another prof kept
    FA.atFirstAid = true
    FA.blizzardFallback = ns.btnSkin.blizzardWanted() and true or false
    if FA.blizzardFallback then
      pcall(FA.placeReopenIcon)
      return
    end
    if FA.replacesFirstAid() and not inCombat() then
      local wasOpen = FA.isOpen()
      local fromPie = ns.btnSkin.isFromPie()
      local gen = ns.btnSkin.profGen and ns.btnSkin.profGen() or 0
      enforceOverride()
      after(0, function()
        if ns.btnSkin.profGen and ns.btnSkin.profGen() ~= gen then return end
        if shouldOverride() then
          enforceOverride(true)
          local w = FA.window
          local fresh = w and w._lastScanAt and (nowTime() - w._lastScanAt) <= 0.12
          if not FA.isOpen() then
            FA.open(fromPie)
          elseif (wasOpen or (w and #(w.allRecipes or {}) == 0)) and not fresh then
            FA.refresh()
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
    end
  else
    if ns.btnSkin and ns.btnSkin.professionsHeld and ns.btnSkin.professionsHeld() then return end -- K: hold active, ignore stray auto-open
    -- Another profession opened (Cooking, Alchemy, Enchanting, Tailoring, etc.):
    -- NEVER touch or hide its Blizzard frame - and if First Aid was open before, restore immediately!
    if FA.atFirstAid or FA.isHidden(TradeSkillFrame) or FA.isHidden(ProfessionsFrame) then
      FA.atFirstAid = false
      FA.blizzardFallback = false
      if ns.btnSkin and ns.btnSkin.profSwapping and ns.btnSkin.profSwapping() then
        after(0.15, function()
          if not FA.atFirstAid then
            restoreAllBlizzard()
            if FA.isOpen() then FA.close() end
            pcall(FA.placeReopenIcon)
          end
        end)
      else
        restoreAllBlizzard()
        if FA.isOpen() then
          if ns.btnSkin and ns.btnSkin.noteProfSwitchedOut then ns.btnSkin.noteProfSwitchedOut("firstaid") end
          FA.close()
        end
      end
    end
    pcall(FA.placeReopenIcon)
  end
end

local function onTradeSkillClose()
  FA.atFirstAid = false
  FA.blizzardFallback = false
  if ns.btnSkin and ns.btnSkin.profSwapping and ns.btnSkin.profSwapping() then
    after(0.15, function()
      if not FA.atFirstAid then
        restoreAllBlizzard()
        if FA.isOpen() then
          if ns.btnSkin and ns.btnSkin.noteProfSwitchedOut then ns.btnSkin.noteProfSwitchedOut("firstaid") end
          FA.close()
        end
        pcall(FA.placeReopenIcon)
      end
    end)
  else
    restoreAllBlizzard()
    if FA.isOpen() and not (ns.btnSkin and ns.btnSkin.professionsHeldKeep and ns.btnSkin.professionsHeldKeep() == "firstaid") then
      if ns.btnSkin and ns.btnSkin.noteProfSwitchedOut then ns.btnSkin.noteProfSwitchedOut("firstaid") end
      FA.close()
    end
    pcall(FA.placeReopenIcon)
  end
end

local evFrame = CreateFrame and CreateFrame("Frame") or nil
FA.eventFrame = evFrame
if evFrame then
  for _, ev in ipairs({
    "PLAYER_LOGIN", "ADDON_LOADED",
    "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_CLOSE",
    -- a skill-up: Forever says so with these, and not always TRADE_SKILL_UPDATE
    "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "NEW_RECIPE_LEARNED",
    "BAG_UPDATE_DELAYED",
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
  }) do
    pcall(evFrame.RegisterEvent, evFrame, ev)
  end
  evFrame:SetScript("OnEvent", function(_, event, arg1, _, arg3)
    pcall(function()
      if event == "PLAYER_LOGIN" then
        watchBlizzardFrame(TradeSkillFrame)
        watchBlizzardFrame(ProfessionsFrame)
      elseif event == "ADDON_LOADED" then
        if arg1 == "Blizzard_TradeSkillUI" then
          watchBlizzardFrame(TradeSkillFrame)
          enforceOverride(true)
        elseif arg1 == "Blizzard_Professions" then
          watchBlizzardFrame(ProfessionsFrame)
          enforceOverride(true)
        end
      elseif event == "TRADE_SKILL_SHOW" then
        onTradeSkillShow()
      elseif event == "NEW_RECIPE_LEARNED" then
        if FA.window then FA.window._forceFullRefresh = true end
        if FA.isOpen() and FA.atFirstAid then FA.refreshSoon("full") end
      elseif event == "SKILL_LINES_CHANGED" or event == "CHAT_MSG_SKILL" then
        if FA.isOpen() then FA.refreshSoon("skill") end
      elseif event == "TRADE_SKILL_UPDATE" or event == "TRADE_SKILL_LIST_UPDATE" or event == "TRADE_SKILL_DATA_SOURCE_CHANGED" then
        local tradeFrameShown = (type(ProfessionsFrame) == "table" and try(ProfessionsFrame.IsShown, ProfessionsFrame) == true)
          or (type(TradeSkillFrame) == "table" and try(TradeSkillFrame.IsShown, TradeSkillFrame) == true)
        if FA.isFirstAidOpen() and not FA.atFirstAid and tradeFrameShown then
          onTradeSkillShow() -- another profession in the game's window, or data arrived after TRADE_SKILL_SHOW
        elseif FA.isFirstAidOpen() then
          if FA.atFirstAid and not FA.blizzardFallback then enforceOverride(true) end
          if FA.isOpen() then FA.refreshSoon((event == "TRADE_SKILL_LIST_UPDATE" or event == "TRADE_SKILL_DATA_SOURCE_CHANGED") and "list" or "update") end
        elseif FA.atFirstAid and FA.currentProfession() then
          onTradeSkillShow()
        end
      elseif event == "TRADE_SKILL_CLOSE" then
        onTradeSkillClose()
      elseif event == "BAG_UPDATE_DELAYED" then
        if FA.isOpen() then FA.refreshSoon("bags") end
      elseif event == "UNIT_SPELLCAST_START" and not isSecret(arg1) and arg1 == "player" then
        if FA.isOpen() then
          local rec, dur = matchingRecipeForCast(arg3)
          if rec then
            local w = FA.window
            if w and w.batch and w.batch.active then
              w.batch.castDur = dur
              w.batch.castEnd = nowTime() + dur
            end
            FA.lastCraftRecipe = rec
            FA.startCraftAnim(rec, dur)
          end
        end
      elseif event == "UNIT_SPELLCAST_SUCCEEDED" and not isSecret(arg1) and arg1 == "player" then
        if FA.isOpen() then
          local rec = matchingRecipeForCast(arg3)
          if rec or FA.anim.crafting then
            local doneName = (rec and rec.name) or (FA.anim.crafting and FA.anim.crafting.name)
              or (FA.lastCraftRecipe and FA.lastCraftRecipe.name) or "Bandage"
            local doneQual = (rec and rec.quality) or (FA.lastCraftRecipe and FA.lastCraftRecipe.quality) or 1
            local w = FA.window
            if w and w.batch and w.batch.active then
              w.batch.done = min(w.batch.total, (w.batch.done or 0) + 1)
              w.batch.castEnd = nil
              if w.batch.done >= w.batch.total then
                w.batch = nil
                w._lastBatchText = nil
              end
            end
            FA.sessionCrafted = (FA.sessionCrafted or 0) + 1
            updateSessionPlaque()
            FA.stopCraftAnim()
            FA.playCraftedAnim(doneName, doneQual)
            FA.refreshSoon("skill")
          end
        end
      elseif (event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED") and not isSecret(arg1) and arg1 == "player" then
        if event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED" then
          local w = FA.window
          if w then
            w.batch = nil
            w._lastBatchText = nil
          end
        end
        if FA.anim.crafting then
          FA.stopCraftAnim()
        else
          FA.updateProgressIdle()
        end
      elseif event == "PLAYER_REGEN_DISABLED" then
        -- Never touch Blizzard frame parents in combat
      elseif event == "PLAYER_REGEN_ENABLED" then
        if not FA.atFirstAid then
          restoreAllBlizzard()
        end
      elseif event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
        if FA.isOpen() then
          FA.drawWindow()
          if FA.window and FA.window.frame and not inCombat() and ns.btnSkin and ns.btnSkin.syncSecureOverlays then
            ns.btnSkin.syncSecureOverlays(FA.window.frame)
          end
        end
      end
    end)
  end)
  ns.btnSkin.onRecipeAsk(function()
    if FA.isOpen() then FA.drawWindow() end
  end)
  if ns.btnSkin and ns.btnSkin.onItemInfo then
    ns.btnSkin.onItemInfo("firstAidUI", function(arrived)
      if FA.isOpen() then FA.patchArrivedItems(arrived) end
    end)
  end
  watchBlizzardFrame(TradeSkillFrame)
  watchBlizzardFrame(ProfessionsFrame)
end
