-- FantasyForce Primary Profession Studio Engine (ProfStudio.lua):
-- Shared zero-taint crafting window engine for all 7 Primary Professions registered via ProfThemes.lua.
-- Supports Classic TradeSkillFrame, Classic Enchanting CraftFrame, and Retail/12.0 ProfessionsFrame
-- via zero-taint hiddenHost reparenting ONLY for registered Primary Professions (never Cooking, First Aid,
-- or unrecognized professions). Includes 1-click Blizzard UI fallback + reopen icon, ESC close via
-- ui.closeOnEscape (zero UISpecialFrames), per-profession FantasyForceCharDB.profUiReplace[key] toggles,
-- live Mats-in-Bags utility strip with 1-click recipe jump, smart highest-level relevant recipe ranking,
-- search + filter pills, quantity stepper (-, EditBox, +, Max), optional combat-safe secure action button
-- (e.g. Enchanting Disenchant), standalone /ff command opener, and 7 pluggable 0-idle-CPU animation profiles.
-- Plain Lua 5.1; all WoW API returns are guarded against secret values and combat lockdown.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx then return end
local x, ui = ns.ffx, ns.ff.ui
local try, print_, after = ns.try, ns.print, ns.after
local num = x.num
local floor, ceil, max, min, sin, cos, exp, pi = math.floor, math.ceil, math.max, math.min, math.sin, math.cos, math.exp, math.pi
local type, pairs, ipairs, pcall, tostring, tonumber, select = type, pairs, ipairs, pcall, tostring, tonumber, select

local PS = {}
ns.profStudio = PS

PS.WIN_W, PS.WIN_H = 840, 592
PS.LIST_ROWS, PS.LIST_ROW_H, PS.LIST_ROW_GAP = 16, 24, 1
PS.MAX_REAGENTS = 6
PS.REAGENT_ROW_H, PS.REAGENT_ROW_GAP = 34, 4
-- Spacious single-column reagents: 24u header + 6 * 38u - 4u gap = 248u
PS.REAGENT_BOX_H = 248
PS.SAFE_L, PS.SAFE_R = 14, 826
PS.TOP_STRIP_X = 14
PS.PROF_TABS_Y = -114
PS.TOP_STRIP_Y = -70

PS.GLOW_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FavorGlow"
PS.RING_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FavorRing"
PS.TWINKLE_TEX = "Interface\\AddOns\\FantasyForce\\Media\\FavorTwinkle"
PS.DEFAULT_ICON = "Interface\\Icons\\Trade_BlackSmithing"

local SIGN_BASE_X, SIGN_BASE_Y = 0, -18
local DANGLE_BASE_X, DANGLE_BASE_Y = 24, -6

local SKILL_PRIO = { optimal = 4, medium = 3, easy = 2, trivial = 1 }
local DIFF_FROM_NUM = { [0] = "optimal", [1] = "medium", [2] = "easy", [3] = "trivial" }

-- Modern Forever Slate default palette; buildSlateStyle derives each profession's accent tokens cleanly.
local BASE_STYLE = {
  trayFill     = { 0.059, 0.071, 0.094, 0.98 },
  trayEdge     = { 0.153, 0.176, 0.227, 1.00 },
  bannerBg     = { 0.086, 0.102, 0.137, 0.00 },
  bannerRule   = { 0.157, 0.188, 0.251, 0.92 },
  accentBar    = { 0.275, 0.788, 0.471, 1.00 },
  goldBar      = { 0.275, 0.788, 0.471, 0.95 },
  skillFill    = { 0.12, 0.36, 0.22, 0.96, to = { 0.22, 0.56, 0.34, 0.96 }, across = true },
  progFill     = { 0.14, 0.44, 0.28, 0.96, to = { 0.32, 0.76, 0.48, 0.96 }, across = true },
  rowOdd       = { 0.059, 0.071, 0.094, 0.00 },
  rowEven      = { 0.074, 0.086, 0.114, 0.42 },
  rowLine      = { 0.141, 0.165, 0.220, 0.35 },
  hoverFill    = { 0.92, 0.95, 1.00, 0.07 },
  pickFill     = { 0.275, 0.788, 0.471, 0.16 },
  secHead      = { 0.082, 0.098, 0.133, 0.98 },
  goldTitle    = { 0.949, 0.957, 0.976 },
  ivory        = { 0.902, 0.922, 0.961 },
  softSilver   = { 0.612, 0.651, 0.729 },
  mutedDim     = { 0.549, 0.584, 0.651 },
  emeraldText  = { 0.427, 0.890, 0.596 },
  coralText    = { 1.000, 0.490, 0.439 },
  glowRgb      = { 0.275, 0.788, 0.471 },
  ringRgb      = { 0.74, 0.94, 0.62 },
  pillActive   = { fill = { 0.130, 0.250, 0.180, 0.98 }, edge = { 0.275, 0.788, 0.471, 0.95 }, text = { 0.96, 0.98, 1.00 }, active = true },
  pillQuiet    = { fill = { 0.125, 0.149, 0.200, 0.98 }, edge = { 0.275, 0.788, 0.471, 0.90 }, text = { 0.94, 0.96, 1.00 }, active = true },
  pillIdle     = { fill = { 0.094, 0.114, 0.153, 0.96 }, edge = { 0.180, 0.212, 0.278, 0.96 }, text = { 0.667, 0.714, 0.800 }, active = false },
  cdReady      = { fill = { 0.071, 0.176, 0.125, 0.96 }, edge = { 0.275, 0.725, 0.471, 0.92 }, text = { 0.471, 0.929, 0.659 } },
  cdWait       = { fill = { 0.165, 0.133, 0.082, 0.96 }, edge = { 0.640, 0.490, 0.250, 0.92 }, text = { 0.940, 0.830, 0.560 } },
  asksBadge    = { fill = { 0.188, 0.137, 0.075, 0.96 }, edge = { 0.820, 0.600, 0.260, 0.94 }, text = { 0.980, 0.880, 0.580 } },
  adBadgeMuted = { fill = { 0.149, 0.176, 0.239, 0.96 }, edge = { 0.243, 0.286, 0.376, 0.90 }, text = { 0.847, 0.753, 0.478 } },
  matReady     = { fill = { 0.098, 0.118, 0.157, 0.96 }, edge = { 0.212, 0.251, 0.329, 0.96 }, text = { 0.86, 0.90, 0.96 }, count = { 0.96, 0.84, 0.48 } },
  matPicked    = { fill = { 0.130, 0.250, 0.180, 0.98 }, edge = { 0.275, 0.788, 0.471, 0.96 }, text = { 0.98, 0.99, 1.00 }, count = { 1.00, 0.92, 0.56 } },
  matEmpty     = { fill = { 0.075, 0.088, 0.116, 0.94 }, edge = { 0.153, 0.180, 0.235, 0.88 }, text = { 0.58, 0.63, 0.72 }, count = { 0.58, 0.63, 0.72 } },
  btnPrimary   = { fill = { 0.165, 0.365, 0.245, 0.98 }, edge = { 0.275, 0.788, 0.471, 0.98 }, text = { 0.98, 0.99, 1.00 } },
  btnEmerald   = { fill = { 0.118, 0.141, 0.188, 0.98 }, edge = { 0.243, 0.286, 0.376, 0.96 }, text = { 0.90, 0.93, 0.98 } },
  btnTracked   = { fill = { 0.075, 0.200, 0.133, 0.98 }, edge = { 0.298, 0.788, 0.490, 0.96 }, text = { 0.78, 0.98, 0.86 } },
  btnBronze    = { fill = { 0.106, 0.125, 0.165, 0.98 }, edge = { 0.216, 0.255, 0.333, 0.96 }, text = { 0.88, 0.91, 0.96 } },
  btnAction    = { fill = { 0.165, 0.118, 0.255, 0.98 }, edge = { 0.706, 0.478, 1.000, 0.95 }, text = { 0.96, 0.93, 1.00 } },
  btnDisabled  = { fill = { 0.078, 0.090, 0.118, 0.94 }, edge = { 0.157, 0.184, 0.243, 0.88 }, text = { 0.58, 0.63, 0.72 } },
  badgeReady   = { fill = { 0.071, 0.173, 0.122, 0.94 }, edge = { 0.220, 0.540, 0.360, 0.90 }, text = { 0.427, 0.890, 0.596 } },
  badgeZero    = { fill = { 0.098, 0.114, 0.153, 0.94 }, edge = { 0.196, 0.231, 0.302, 0.90 }, text = { 0.612, 0.651, 0.729 } },
  badgeShort   = { fill = { 0.200, 0.082, 0.086, 0.94 }, edge = { 0.620, 0.260, 0.260, 0.90 }, text = { 1.000, 0.490, 0.439 } },
  diff = {
    optimal = { label = "Optimal", fill = { 0.22, 0.12, 0.06, 0.94 }, edge = { 0.76, 0.44, 0.18, 0.90 }, text = { 1.00, 0.65, 0.32 } },
    medium  = { label = "Medium",  fill = { 0.20, 0.17, 0.06, 0.94 }, edge = { 0.70, 0.60, 0.20, 0.90 }, text = { 0.95, 0.83, 0.35 } },
    easy    = { label = "Easy",    fill = { 0.07, 0.18, 0.11, 0.94 }, edge = { 0.24, 0.58, 0.36, 0.90 }, text = { 0.43, 0.89, 0.60 } },
    trivial = { label = "Trivial", fill = { 0.10, 0.12, 0.16, 0.94 }, edge = { 0.22, 0.26, 0.34, 0.90 }, text = { 0.61, 0.65, 0.73 } },
  },
}

local TOAST_RGB = {
  [0] = { 0.82, 0.82, 0.82 },
  [1] = { 1.00, 0.95, 0.84 },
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

local function wallTime()
  local t = type(time) == "function" and safeNum(try(time), 0) or 0
  if t > 0 then return t end
  return nowTime()
end

local function formatCooldown(sec)
  local rem = max(0, floor(safeNum(sec, 0) + 0.5))
  if rem >= 86400 then
    local d = floor(rem / 86400)
    local h = floor((rem % 86400) / 3600)
    return h > 0 and (tostring(d) .. "d " .. tostring(h) .. "h") or (tostring(d) .. "d")
  elseif rem >= 3600 then
    local h = floor(rem / 3600)
    local m = floor((rem % 3600) / 60)
    return m > 0 and (tostring(h) .. "h " .. tostring(m) .. "m") or (tostring(h) .. "h")
  elseif rem >= 60 then
    return tostring(ceil(rem / 60)) .. "m"
  end
  return tostring(max(1, rem)) .. "s"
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
  if not id then return 0 end
  if ns.btnSkin and ns.btnSkin.getBagCount then
    return ns.btnSkin.getBagCount(id, cache)
  end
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
PS._itemInfoCache = itemInfoCache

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

local function themeMatFallback(theme, rid)
  if not (rid and theme and type(theme.matsBar) == "table") then return nil, nil end
  for _, m in ipairs(theme.matsBar) do
    if m.id == rid then return m.name, m.icon end
  end
  return nil, nil
end

local function resolveReagentInfo(theme, rid, liveName, liveIcon, idx, liveLink)
  local fbName, fbIcon = themeMatFallback(theme, rid)
  if ns.btnSkin and type(ns.btnSkin.itemInfo) == "function" then
    local nm, ic, lk = ns.btnSkin.itemInfo(rid, fbName or ("Reagent " .. tostring(idx or "")), fbIcon, liveName, liveIcon, liveLink)
    return nm, ic, lk
  end
  local nm = safeStr(liveName)
  if nm == "" and rid then nm = safeStr((getItemInfoSafe(rid))) end
  if nm == "" then nm = fbName or (rid and ("Item " .. tostring(rid)) or ("Reagent " .. tostring(idx or ""))) end
  local ic = (not isSecret(liveIcon) and liveIcon and liveIcon ~= "") and liveIcon or (rid and select(6, getItemInfoSafe(rid))) or fbIcon or x.QUESTION_ICON
  return nm, ic, ""
end

local function clickSound()
  local kit = type(SOUNDKIT) == "table" and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856
  try(PlaySound, kit, "SFX")
end

local function buildSlateStyle(entry)
  local out = {}
  for k, v in pairs(BASE_STYLE) do out[k] = v end
  local pal = type(entry) == "table" and type(entry.palette) == "table" and entry.palette or {}
  local acc = (type(entry) == "table" and entry.accentRgb)
    or (ns.btnSkin and ns.btnSkin.slateAccent and entry and ns.btnSkin.slateAccent(entry.key))
    or { 0.275, 0.788, 0.471 }
  local ar, ag, ab = acc[1] or 0.275, acc[2] or 0.788, acc[3] or 0.471
  out.accentRgb = { ar, ag, ab }
  out.accentBar = { ar, ag, ab, 1.00 }
  out.goldBar   = { ar, ag, ab, 0.95 }
  out.pickFill  = { ar, ag, ab, 0.16 }
  out.glowRgb   = pal.glowRgb or { ar, ag, ab }
  out.ringRgb   = pal.ringRgb or { ar, ag, ab }
  out.skillFill = pal.skillFill or { ar * 0.45, ag * 0.45, ab * 0.45, 0.96, to = { ar * 0.82, ag * 0.82, ab * 0.82, 0.96 }, across = true }
  out.progFill  = pal.progFill or { ar * 0.42, ag * 0.42, ab * 0.42, 0.96, to = { min(1, ar * 0.90), min(1, ag * 0.90), min(1, ab * 0.90), 0.96 }, across = true }
  out.pillActive = {
    fill = { ar * 0.22 + 0.068, ag * 0.22 + 0.080, ab * 0.22 + 0.102, 0.98 },
    edge = { ar, ag, ab, 0.95 },
    text = { 0.96, 0.98, 1.00 },
    active = true,
  }
  out.pillQuiet = {
    fill = { 0.125, 0.149, 0.200, 0.98 },
    edge = { ar * 0.85, ag * 0.85, ab * 0.85, 0.92 },
    text = { 0.94, 0.96, 1.00 },
    active = true,
  }
  out.matPicked = {
    fill = { ar * 0.22 + 0.068, ag * 0.22 + 0.080, ab * 0.22 + 0.102, 0.98 },
    edge = { ar, ag, ab, 0.96 },
    text = { 0.98, 0.99, 1.00 },
    count = { 1.00, 0.92, 0.56 },
  }
  out.btnPrimary = {
    fill = { ar * 0.36 + 0.06, ag * 0.36 + 0.07, ab * 0.36 + 0.09, 0.98 },
    edge = { ar, ag, ab, 0.98 },
    text = { 0.98, 0.99, 1.00 },
  }
  return out
end

-- ---------------------------------------------------------- Theme Registry --
local themesByKey = {}
local themeOrder = {}
PS.windows = {}
PS.window = nil
PS.animFrame = nil
PS.session = { key = nil, api = nil, open = false, blizzardFallback = false }

local function normKey(key)
  if type(key) ~= "string" then return nil end
  local k = key:lower():gsub("^%s+", ""):gsub("%s+$", "")
  return k ~= "" and k or nil
end

function PS.register(theme)
  if type(theme) ~= "table" then return nil end
  local key = normKey(theme.key)
  if not key then return nil end
  local prefix = safeStr(theme.mediaPrefix)
  local entry = {}
  for k, v in pairs(theme) do entry[k] = v end
  entry.key = key
  entry.title = safeStr(entry.title) ~= "" and entry.title or key
  entry.spell = safeStr(entry.spell) ~= "" and entry.spell or entry.title
  entry.verb = safeStr(entry.verb) ~= "" and entry.verb or "Craft"
  entry.pastVerb = safeStr(entry.pastVerb) ~= "" and entry.pastVerb or (entry.verb .. "ed")
  entry.sessionUnit = safeStr(entry.sessionUnit) ~= "" and entry.sessionUnit or "items"
  entry.animStyle = safeStr(entry.animStyle) ~= "" and entry.animStyle or key
  entry.icon = safeStr(entry.icon) ~= "" and entry.icon or PS.DEFAULT_ICON
  if prefix ~= "" then
    entry.bgTex = entry.bgTex or (prefix .. "Bg")
    entry.signTex = entry.signTex or (prefix .. "Sign")
    entry.crestTex = entry.crestTex or (prefix .. "Crest")
    entry.dangleTex = entry.dangleTex or (prefix .. "Dangle")
  end
  entry.style = buildSlateStyle(entry)
  if type(entry.matchNames) ~= "table" or #entry.matchNames == 0 then
    entry.matchNames = { entry.spell:lower(), key }
  end
  if not themesByKey[key] then
    themeOrder[#themeOrder + 1] = key
  end
  themesByKey[key] = entry
  return entry
end

function PS.get(key)
  local k = normKey(key)
  return k and themesByKey[k] or nil
end

function PS.keys()
  local out = {}
  for i, k in ipairs(themeOrder) do out[i] = k end
  return out
end

function PS.matchProfession(profName)
  local low = safeStr(profName):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if low == "" then return nil end
  -- Strictly NEVER hijack Cooking or First Aid!
  if low == "cooking" or low:find("cooking", 1, true) or low == "first aid" or low:find("first aid", 1, true) then
    return nil
  end
  for _, k in ipairs(themeOrder) do
    local t = themesByKey[k]
    for _, pat in ipairs(t.matchNames or {}) do
      local p = safeStr(pat):lower()
      if p ~= "" and (low == p or low:find(p, 1, true) ~= nil) then
        return t
      end
    end
  end
  return nil
end

-- ------------------------------------------- Zero-taint Blizzard Frame Override --
-- Zero-mutation Blizzard frame hiding: NEVER calls SetParent/ClearAllPoints/SetPoint on Blizzard UIPanels
-- (avoids WoW 12.0 C++ UIPanel crashes and OnHide -> CloseCraft()/CloseTradeSkill() instant-close chains), nor
-- SetFrameStrata (it buried the game's skill bars). One helper and one store with Cooking and First Aid: BtnSkin.lua.
local hookedFrames = {}
local reparenting = false

local function inPieOrSecureClick()
  return (type(ns.rpWheel) == "table" and ns.rpWheel.isOpen and true)
    or (type(ns.ff) == "table" and ns.ff._inSecureClick and true) or false
end

function PS.hideBlizzard(frame, force) return ns.btnSkin.hideBlizzard(frame, "profStudio", force) end
function PS.restoreBlizzard(frame) return ns.btnSkin.restoreBlizzard(frame, "profStudio") end
function PS.isHidden(frame) return ns.btnSkin.isBlizzardHidden(frame, "profStudio") end

local function restoreTradeSkillBlizzard()
  PS.restoreBlizzard(TradeSkillFrame)
  PS.restoreBlizzard(ProfessionsFrame)
end

local function restoreCraftBlizzard()
  PS.restoreBlizzard(CraftFrame)
end

local function restoreAllBlizzard()
  restoreTradeSkillBlizzard()
  restoreCraftBlizzard()
end

-- Triple-API profession detection: Craft API (Classic Enchanting), Retail/12.0 C_TradeSkillUI, Classic TradeSkill
function PS.currentProfession(preferCraft)
  local function readCraftLine()
    if type(GetCraftDisplaySkillLine) == "function" then
      local ln, ls, lm = try(GetCraftDisplaySkillLine)
      local pn = safeStr(ln)
      if pn ~= "" then return pn, safeNum(ls, 0), safeNum(lm, 0), "craft" end
    end
    if type(GetCraftName) == "function" then
      local pn = safeStr(try(GetCraftName))
      if pn ~= "" then return pn, 0, 0, "craft" end
    end
    return nil
  end

  local function readTradeLine()
    local isModern = (type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function")
    if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetBaseProfessionInfo) == "function" then
      local info = try(C_TradeSkillUI.GetBaseProfessionInfo)
      if type(info) == "table" and not isSecret(info) then
        local pn = safeStr(info.professionName)
        if pn == "" then pn = safeStr(info.parentProfessionName) end
        if pn ~= "" then
          return pn, safeNum(info.skillLevel, 0), safeNum(info.maxSkillLevel, 0), isModern and "modern" or "classic"
        end
      end
    end
    if type(GetTradeSkillLine) == "function" then
      local ln, ls, lm = try(GetTradeSkillLine)
      local pn = safeStr(ln)
      if pn ~= "" and pn ~= "UNKNOWN" then
        return pn, safeNum(ls, 0), safeNum(lm, 0), isModern and "modern" or "classic"
      end
    end
    if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetChildProfessionInfo) == "function" then
      local info = try(C_TradeSkillUI.GetChildProfessionInfo)
      if type(info) == "table" and not isSecret(info) then
        local pn = safeStr(info.professionName)
        if pn == "" then pn = safeStr(info.parentProfessionName) end
        if pn ~= "" then
          return pn, safeNum(info.skillLevel, 0), safeNum(info.maxSkillLevel, 0), isModern and "modern" or "classic"
        end
      end
    end
    return nil
  end

  if preferCraft then
    local n, s, m, src = readCraftLine()
    if n then return n, s, m, src end
    return readTradeLine()
  else
    local n, s, m, src = readTradeLine()
    if n then return n, s, m, src end
    return readCraftLine()
  end
end

-- PS.currentProfession with the skill as it is this moment (BtnSkin.lua's liveSkill).
function PS.readSkill(preferCraft)
  local prof, skill, maxSkill, src = PS.currentProfession(preferCraft)
  if prof then skill, maxSkill = ns.btnSkin.liveSkill(prof, skill, maxSkill) end
  return prof, skill, maxSkill, src
end

function PS.replaces(key)
  if ns.ff and ns.ff.useBlizzardProfFrames and ns.ff.useBlizzardProfFrames() then return false end
  local k = normKey(key)
  if not k or not themesByKey[k] then return false end
  if type(FantasyForceCharDB) == "table" and type(FantasyForceCharDB.profUiReplace) == "table" then
    if FantasyForceCharDB.profUiReplace[k] == false then return false end
  end
  return true
end

local function isHeldOut(key)
  if not (ns.btnSkin and ns.btnSkin.professionsHeld and ns.btnSkin.professionsHeld()) then return false end
  local keep = ns.btnSkin.professionsHeldKeep and ns.btnSkin.professionsHeldKeep() or nil
  if not keep then return true end
  return key == nil or keep ~= key
end

local function shouldOverride(key, api)
  local k = normKey(key) or PS.session.key
  if not k then return false end
  if not PS.session.open or PS.session.key ~= k then return false end
  if api and PS.session.api ~= api then return false end
  if isHeldOut(k) then return false end -- K: blocked unless kept
  return PS.replaces(k) and (not PS.session.blizzardFallback) and (not inCombat())
end

local function watchBlizzardFrame(frame, apiKind)
  if type(frame) ~= "table" or hookedFrames[frame] or type(frame.HookScript) ~= "function" then return end
  hookedFrames[frame] = true
  pcall(frame.HookScript, frame, "OnShow", function(self)
    local isCraftFrame = (apiKind == "craft")
    if shouldOverride(PS.session.key) then
      if (isCraftFrame and PS.session.api == "craft") or ((not isCraftFrame) and PS.session.api ~= "craft") then
        PS.hideBlizzard(self, true)
        local k, fromPie = PS.session.key, ns.btnSkin.isFromPie()
        local gen = ns.btnSkin.profGen and ns.btnSkin.profGen() or 0
        after(0, function()
          if ns.btnSkin.profGen and ns.btnSkin.profGen() ~= gen then return end
          if shouldOverride(k) then
            PS.hideBlizzard(self, true)
            if not PS.isOpen(k) then PS.open(k, fromPie) elseif PS.windows[k] and #(PS.windows[k].allRecipes or {}) == 0 then PS.refresh(k) end
          end
        end)
      end
    end
  end)
end

local function enforceOverride(key, force)
  local k = normKey(key) or PS.session.key
  if not shouldOverride(k) then return false end
  local any = false
  if PS.session.api == "craft" then
    if type(CraftFrame) == "table" then
      watchBlizzardFrame(CraftFrame, "craft")
      if (try(CraftFrame.IsShown, CraftFrame) == true or PS.isHidden(CraftFrame)) and PS.hideBlizzard(CraftFrame, force) then any = true end
    end
  else
    if type(TradeSkillFrame) == "table" then
      watchBlizzardFrame(TradeSkillFrame, "tradeskill")
      if (try(TradeSkillFrame.IsShown, TradeSkillFrame) == true or PS.isHidden(TradeSkillFrame)) and PS.hideBlizzard(TradeSkillFrame, force) then any = true end
    end
    if type(ProfessionsFrame) == "table" then
      watchBlizzardFrame(ProfessionsFrame, "tradeskill")
      if (try(ProfessionsFrame.IsShown, ProfessionsFrame) == true or PS.isHidden(ProfessionsFrame)) and PS.hideBlizzard(ProfessionsFrame, force) then any = true end
    end
  end
  return any
end

-- ------------------------------------------- Triple-API Recipe Reader & Ranking --
function PS.matCounts(key, countCache)
  local t = PS.get(key)
  local out = {}
  if not (t and type(t.matsBar) == "table") then return out end
  for _, m in ipairs(t.matsBar) do
    out[m.id] = getItemCountCached(m.id, countCache)
  end
  return out
end

local TIER_KEYWORDS = {
  { pat = "flask", bonus = 42 },
  { pat = "crusader", bonus = 44 },
  { pat = "arcanite", bonus = 32 },
  { pat = "mooncloth", bonus = 32 },
  { pat = "devilsaur", bonus = 32 },
  { pat = "dark iron", bonus = 28 },
  { pat = "sapper", bonus = 26 },
  { pat = "greater", bonus = 16 },
  { pat = "major", bonus = 18 },
  { pat = "superior", bonus = 16 },
  { pat = "thorium", bonus = 16 },
  { pat = "rugged", bonus = 14 },
  { pat = "runecloth", bonus = 14 },
  { pat = "mongoose", bonus = 20 },
  { pat = "weapon", bonus = 12 },
}

local function classifyWorkbenchTabs(r, theme)
  local wb = theme and theme.workbench
  if type(wb) ~= "table" or type(wb.tabs) ~= "table" then return end
  local lowName = safeStr(r.name):lower()
  local lowHead = safeStr(r.header):lower()
  local tabs = {}
  local matchedAny = false
  local catchId = nil
  -- Pass 1: Specific recipe-name match first (e.g., Flask under Blizzard's "Elixir" header stays in Flasks!)
  for _, tab in ipairs(wb.tabs) do
    if tab.id ~= "all" then
      if tab.catchAll then
        catchId = tab.id
      elseif type(tab.match) == "table" then
        for _, pat in ipairs(tab.match) do
          local p = safeStr(pat):lower()
          if p ~= "" and lowName:find(p, 1, true) ~= nil then
            tabs[tab.id] = true
            matchedAny = true
            break
          end
        end
      end
    end
  end
  -- Pass 2: Fall back to native Blizzard category header when recipe name didn't match directly
  if not matchedAny and lowHead ~= "" and lowHead:find("&", 1, true) == nil then
    for _, tab in ipairs(wb.tabs) do
      if tab.id ~= "all" and not tab.catchAll and type(tab.headers) == "table" then
        for _, hp in ipairs(tab.headers) do
          local p = safeStr(hp):lower()
          if p ~= "" and lowHead:find(p, 1, true) ~= nil then
            tabs[tab.id] = true
            matchedAny = true
            break
          end
        end
      end
    end
  end
  -- Pass 3: Explicit catch-all (Misc) so zero recipes are ever orphaned
  if not matchedAny and catchId then
    tabs[catchId] = true
  end
  r.workbenchTabs = tabs
end

-- ------------------------------------ Target Item Upgrade & Enchant Support --
local TGT = {
  MAX_MENU_ROWS = 9,
  ROW_H = 24,
  APPLY_W = 86,
  LABEL_W = 44,
  SLOT_LABELS = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist",
    [7] = "Legs", [8] = "Feet", [9] = "Wrist", [10] = "Hands",
    [11] = "Finger 1", [12] = "Finger 2", [13] = "Trinket 1", [14] = "Trinket 2",
    [15] = "Back", [16] = "Main Hand", [17] = "Off Hand", [18] = "Ranged",
  },
  EQUIP_LOC_SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 },
    INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 },
    INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 },
    INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 },
    INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 },
    INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 },
  },
  VELLUM_IDS = {
    [38682] = true, [39348] = true, [39349] = true, [39350] = true,
    [39351] = true, [43145] = true, [43146] = true,
  },
  BLADED_SUB = { [0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [13] = true, [15] = true },
  BLUNT_SUB = { [4] = true, [5] = true, [10] = true },
  SCOPE_SUB = { [2] = true, [3] = true, [18] = true },
  WEAPON_NO_POLE_WAND = { [19] = true, [20] = true },
  MELEE_EXCLUDE = { [2] = true, [3] = true, [16] = true, [18] = true, [19] = true, [20] = true },
  ALL_GEAR_SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 15, 16, 17, 18 },
  QUAL_RGB = {
    [0] = { 0.68, 0.68, 0.68 },
    [1] = { 0.98, 0.96, 0.90 },
    [2] = { 0.24, 0.98, 0.24 },
    [3] = { 0.28, 0.66, 1.00 },
    [4] = { 0.80, 0.44, 1.00 },
    [5] = { 1.00, 0.60, 0.16 },
  },
}

function TGT.qualityRGB(q)
  local qn = safeNum(q, 1)
  local c = TGT.QUAL_RGB[qn]
  if c then return c[1], c[2], c[3] end
  if type(ITEM_QUALITY_COLORS) == "table" and type(ITEM_QUALITY_COLORS[qn]) == "table" then
    local ic = ITEM_QUALITY_COLORS[qn]
    return safeNum(ic.r, 1), safeNum(ic.g, 1), safeNum(ic.b, 1)
  end
  return 0.98, 0.96, 0.90
end

function TGT.isTargeting()
  if type(SpellIsTargeting) ~= "function" then return false end
  local t = try(SpellIsTargeting)
  if isSecret(t) or not t then return false end
  if type(SpellCanTargetItem) == "function" then
    local can = try(SpellCanTargetItem)
    if not isSecret(can) and can == false then return false end
  end
  return true
end

function TGT.itemInfoInstant(ref)
  if not ref then return nil end
  local fn = (type(C_Item) == "table" and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if type(fn) ~= "function" then return nil end
  local id, itemType, subType, equipLoc, icon, classID, subclassID = try(fn, ref)
  if isSecret(id) then id = nil end
  if isSecret(itemType) then itemType = "" end
  if isSecret(subType) then subType = "" end
  if isSecret(equipLoc) then equipLoc = "" end
  if isSecret(icon) then icon = nil end
  if isSecret(classID) then classID = nil end
  if isSecret(subclassID) then subclassID = nil end
  return safeNum(id, nil), safeStr(itemType), safeStr(subType), safeStr(equipLoc), icon, safeNum(classID, nil), safeNum(subclassID, nil)
end

function TGT.isVellum(id, name)
  if id and TGT.VELLUM_IDS[id] then return true end
  local low = safeStr(name):lower()
  if low ~= "" and low:find("vellum", 1, true) ~= nil then return true end
  return false
end

function TGT.subTypeMatches(subType, subs)
  local s = safeStr(subType):lower()
  if s == "" then return false end
  if subs[0] or subs[1] then if s:find("axe", 1, true) then return true end end
  if subs[7] or subs[8] then if s:find("sword", 1, true) then return true end end
  if subs[15] then if s:find("dagger", 1, true) then return true end end
  if subs[6] then if s:find("polearm", 1, true) or s:find("shield", 1, true) then return true end end
  if subs[13] then if s:find("fist", 1, true) then return true end end
  if subs[4] or subs[5] then if s:find("mace", 1, true) then return true end end
  if subs[10] then if s:find("stave", 1, true) or s:find("staff", 1, true) then return true end end
  if subs[2] then if s:find("bow", 1, true) and not s:find("crossbow", 1, true) then return true end end
  if subs[3] then if s:find("gun", 1, true) then return true end end
  if subs[18] then if s:find("crossbow", 1, true) then return true end end
  return false
end

function TGT.parseSlotRule(low)
  if low == "" then return nil end
  if low:find("2h weapon", 1, true) or low:find("two-handed", 1, true) or low:find("two handed", 1, true) or low:find("counterweight", 1, true) then
    return { slots = { 16 }, equipLocs = { INVTYPE_2HWEAPON = true }, classID = 2, excludeSubclasses = { [20] = true }, label = "2H Weapon" }
  end
  if low:find("off-hand", 1, true) or low:find("offhand", 1, true) or low:find("off hand", 1, true) then
    return { slots = { 17 }, equipLocs = { INVTYPE_HOLDABLE = true }, label = "Off-Hand" }
  end
  if low:find("shield", 1, true) then
    return { slots = { 17 }, equipLocs = { INVTYPE_SHIELD = true }, classID = 4, subclasses = { [6] = true }, label = "Shield" }
  end
  if low:find("sharpening stone", 1, true) then
    return { slots = { 16, 17 }, classID = 2, subclasses = TGT.BLADED_SUB, label = "Bladed Weapon" }
  end
  if low:find("weightstone", 1, true) then
    return { slots = { 16, 17 }, classID = 2, subclasses = TGT.BLUNT_SUB, label = "Blunt Weapon" }
  end
  if low:find("scope", 1, true) and not low:find("gyroscope", 1, true) and not low:find("telescope", 1, true)
    and not low:find("microscope", 1, true) and not low:find("periscope", 1, true) and not low:find("kaleidoscope", 1, true) then
    return { slots = { 18 }, classID = 2, subclasses = TGT.SCOPE_SUB, label = "Ranged Weapon" }
  end
  if low:find("armor kit", 1, true) then
    return { slots = { 5, 7, 8, 10 }, equipLocs = { INVTYPE_CHEST = true, INVTYPE_ROBE = true, INVTYPE_LEGS = true, INVTYPE_FEET = true, INVTYPE_HAND = true }, label = "Armor" }
  end
  if low:find("necklace", 1, true) or low:find("neck", 1, true) or low:find("amulet", 1, true) then
    return { slots = { 2 }, equipLocs = { INVTYPE_NECK = true }, label = "Neck" }
  end
  if low:find("bracer", 1, true) or low:find("wrist", 1, true) or low:find("fur lining", 1, true) then
    return { slots = { 9 }, equipLocs = { INVTYPE_WRIST = true }, label = "Wrist" }
  end
  if low:find("boots", 1, true) or low:find("feet", 1, true) or low:find("spurs", 1, true) then
    return { slots = { 8 }, equipLocs = { INVTYPE_FEET = true }, label = "Feet" }
  end
  if low:find("chest", 1, true) or low:find("robe", 1, true) then
    return { slots = { 5 }, equipLocs = { INVTYPE_CHEST = true, INVTYPE_ROBE = true }, label = "Chest" }
  end
  if low:find("cloak", 1, true) or low:find("back", 1, true) then
    return { slots = { 15 }, equipLocs = { INVTYPE_CLOAK = true }, label = "Back" }
  end
  if low:find("gloves", 1, true) or low:find("hands", 1, true) or low:find("gauntlet", 1, true) then
    return { slots = { 10 }, equipLocs = { INVTYPE_HAND = true }, label = "Hands" }
  end
  if low:find("head", 1, true) or low:find("helm", 1, true) then
    return { slots = { 1 }, equipLocs = { INVTYPE_HEAD = true }, label = "Head" }
  end
  if low:find("shoulder", 1, true) then
    return { slots = { 3 }, equipLocs = { INVTYPE_SHOULDER = true }, label = "Shoulder" }
  end
  if low:find("belt", 1, true) or low:find("waist", 1, true) or low:find("tinker:", 1, true) then
    return { slots = { 6 }, equipLocs = { INVTYPE_WAIST = true }, label = "Waist" }
  end
  if low:find("legs", 1, true) or low:find("leg armor", 1, true) or low:find("leg patch", 1, true)
    or low:find("legpatch", 1, true) or low:find("leg reinforcement", 1, true) or low:find("spellthread", 1, true)
    or low:find("netherhide", 1, true) or low:find("clefthide", 1, true) or low:find("cobrahide", 1, true) then
    return { slots = { 7 }, equipLocs = { INVTYPE_LEGS = true }, label = "Legs" }
  end
  if (" " .. low .. " "):find("[^%a]ring[^%a]") or low:find("finger", 1, true) then
    return { slots = { 11, 12 }, equipLocs = { INVTYPE_FINGER = true }, label = "Finger" }
  end
  if low:find("embroidery", 1, true) then
    return { slots = { 15 }, equipLocs = { INVTYPE_CLOAK = true }, label = "Back" }
  end
  if low:find("weapon", 1, true) or low:find("wizard oil", 1, true) or low:find("mana oil", 1, true)
    or low:find("frost oil", 1, true) or low:find("shadow oil", 1, true) or low:find("weapon oil", 1, true) then
    return { slots = { 16, 17 }, classID = 2, excludeSubclasses = TGT.WEAPON_NO_POLE_WAND, label = "Weapon" }
  end
  if low:find("poison", 1, true) then
    return { slots = { 16, 17 }, classID = 2, excludeSubclasses = TGT.MELEE_EXCLUDE, label = "Melee Weapon" }
  end
  if low:find("ranged", 1, true) then
    return { slots = { 18 }, classID = 2, subclasses = TGT.SCOPE_SUB, label = "Ranged Weapon" }
  end
  return nil
end

function TGT.resolveRule(low, header)
  local slotPrefix = low:match("^enchant%s+(.-)%s+%-%s+")
  if slotPrefix and slotPrefix ~= "" then
    local pr = TGT.parseSlotRule(slotPrefix)
    if pr then return pr end
  end
  local r = TGT.parseSlotRule(low)
  if r then return r end
  local hdrLow = safeStr(header):lower()
  if hdrLow ~= "" then
    return TGT.parseSlotRule(hdrLow)
  end
  return nil
end

function PS.makeItemLocation(slotId, bag, bagSlot)
  if slotId then
    if type(ItemLocation) == "table" and type(ItemLocation.CreateFromEquipmentSlot) == "function" then
      local ok, loc = pcall(ItemLocation.CreateFromEquipmentSlot, ItemLocation, slotId)
      if ok and type(loc) == "table" and not isSecret(loc) then return loc end
    end
    return { equipmentSlotIndex = slotId }
  elseif bag ~= nil and bagSlot ~= nil then
    if type(ItemLocation) == "table" and type(ItemLocation.CreateFromBagAndSlot) == "function" then
      local ok, loc = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, bagSlot)
      if ok and type(loc) == "table" and not isSecret(loc) then return loc end
    end
    return { bagID = bag, slotIndex = bagSlot }
  end
  return nil
end

function PS.targetSpec(recipe, profKey)
  if type(recipe) ~= "table" then return nil end
  local pk = normKey(profKey or recipe.profKey)
  local low = safeStr(recipe.name):lower()
  if low == "" then return nil end
  local lowVerb = safeStr(recipe.alternateVerb):lower()
  local enumTbl = type(Enum) == "table" and type(Enum.TradeskillRecipeType) == "table" and Enum.TradeskillRecipeType or nil
  local enchantEnum = (enumTbl and safeNum(enumTbl.Enchant, nil)) or 2
  local recraftEnum = (enumTbl and safeNum(enumTbl.Recraft, nil)) or 3
  local salvageEnum = (enumTbl and safeNum(enumTbl.Salvage, nil)) or 5
  local rType = safeNum(recipe.recipeType, nil)

  local isDirectEnchant = (rType == enchantEnum)
    or (recipe.isEnchantingRecipe == true)
    or (recipe.hasEnchantTarget == true)
    or (lowVerb == "enchant")
    or (low:find("^enchant ", 1) ~= nil and not low:find("rod", 1, true) and not low:find("oil", 1, true) and not low:find("wand", 1, true))

  if isDirectEnchant then
    local rule = TGT.resolveRule(low, recipe.header)
    if not rule then
      rule = { slots = TGT.ALL_GEAR_SLOTS, label = "Gear", anySlot = true }
    end
    return {
      mode = "enchant",
      slots = rule.slots,
      equipLocs = rule.equipLocs,
      classID = rule.classID,
      subclasses = rule.subclasses,
      excludeSubclasses = rule.excludeSubclasses,
      allowVellum = true,
      label = rule.label,
      anySlot = rule.anySlot,
    }
  end

  if recipe.api == "modern" and (rType == recraftEnum or rType == salvageEnum) then
    local rule = TGT.resolveRule(low, recipe.header)
    return {
      mode = "enchant",
      modernOp = (rType == salvageEnum) and "salvage" or "recraft",
      slots = (rule and rule.slots) or TGT.ALL_GEAR_SLOTS,
      equipLocs = rule and rule.equipLocs or nil,
      classID = rule and rule.classID or nil,
      subclasses = rule and rule.subclasses or nil,
      excludeSubclasses = rule and rule.excludeSubclasses or nil,
      allowVellum = false,
      label = (rule and rule.label) or "Target",
      anySlot = not rule,
    }
  end

  local isScope = low:find("scope", 1, true) ~= nil
    and not low:find("gyroscope", 1, true) and not low:find("telescope", 1, true)
    and not low:find("microscope", 1, true) and not low:find("periscope", 1, true) and not low:find("kaleidoscope", 1, true)
  local isWeaponOil = low:find("wizard oil", 1, true) ~= nil or low:find("mana oil", 1, true) ~= nil
    or low:find("frost oil", 1, true) ~= nil or low:find("shadow oil", 1, true) ~= nil or low:find("weapon oil", 1, true) ~= nil
  local isSmithUpgrade = low:find("sharpening stone", 1, true) ~= nil or low:find("weightstone", 1, true) ~= nil
    or low:find("shield spike", 1, true) ~= nil or low:find("weapon chain", 1, true) ~= nil
    or low:find("counterweight", 1, true) ~= nil or low:find("spurs", 1, true) ~= nil or low:find("belt buckle", 1, true) ~= nil
  local isLeatherUpgrade = low:find("armor kit", 1, true) ~= nil or low:find("leg armor", 1, true) ~= nil
    or low:find("leg patch", 1, true) ~= nil or low:find("legpatch", 1, true) ~= nil
    or low:find("leg reinforcement", 1, true) ~= nil or low:find("fur lining", 1, true) ~= nil
    or low:find("netherhide", 1, true) ~= nil or low:find("clefthide", 1, true) ~= nil or low:find("cobrahide", 1, true) ~= nil
  local isTailorUpgrade = low:find("spellthread", 1, true) ~= nil or low:find("embroidery", 1, true) ~= nil
    or (pk == "tailoring" and (low:find("inscription", 1, true) ~= nil or low:find("patch", 1, true) ~= nil or low:find("lining", 1, true) ~= nil or low:find("thread", 1, true) ~= nil))
  local isPoisonUpgrade = low:find("instant poison", 1, true) ~= nil or low:find("deadly poison", 1, true) ~= nil
    or low:find("crippling poison", 1, true) ~= nil or low:find("mind-numbing poison", 1, true) ~= nil
    or low:find("mind numbing poison", 1, true) ~= nil or low:find("wound poison", 1, true) ~= nil
    or low:find("anesthetic poison", 1, true) ~= nil
    or (pk == "poisons" and low:find("poison", 1, true) ~= nil and not low:find("powder", 1, true) and not low:find("tea", 1, true))
  local isGenericUpgrade = low:find("enchantment", 1, true) ~= nil or low:find("arcanum", 1, true) ~= nil

  if isWeaponOil or isSmithUpgrade or isLeatherUpgrade or isTailorUpgrade or isScope or isPoisonUpgrade or isGenericUpgrade then
    local rule = TGT.parseSlotRule(low)
    if rule then
      return {
        mode = "apply",
        slots = rule.slots,
        equipLocs = rule.equipLocs,
        classID = rule.classID,
        subclasses = rule.subclasses,
        excludeSubclasses = rule.excludeSubclasses,
        allowVellum = false,
        label = rule.label,
      }
    end
  end
  return nil
end

function TGT.itemMatches(spec, itemID, link, name, slotId, isEquipped, preSub, preLoc, preClass, preSubId)
  if not spec then return false end
  if not isEquipped and spec.allowVellum and TGT.isVellum(itemID, name) then
    return true, "Vellum", true
  end
  local subType, equipLoc, classID, subclassID
  if preLoc ~= nil then
    subType, equipLoc, classID, subclassID = preSub or "", preLoc, preClass, preSubId
  else
    local _, _, st2, el2, _, cid2, scid2 = TGT.itemInfoInstant(itemID or link)
    subType, equipLoc, classID, subclassID = st2, el2, cid2, scid2
  end
  local matchedSlot = slotId
  if not isEquipped then
    local locSlots = equipLoc ~= "" and TGT.EQUIP_LOC_SLOTS[equipLoc] or nil
    if not locSlots then return false end
    local okSlot = nil
    for _, ls in ipairs(locSlots) do
      for _, ss in ipairs(spec.slots or {}) do
        if ls == ss then okSlot = ls break end
      end
      if okSlot then break end
    end
    if not okSlot then return false end
    matchedSlot = okSlot
  end
  if spec.equipLocs then
    if equipLoc ~= "" and not spec.equipLocs[equipLoc] then return false end
    if spec.equipLocs.INVTYPE_SHIELD and equipLoc == "" and not (classID == 4 and subclassID == 6) then return false end
    if spec.equipLocs.INVTYPE_HOLDABLE and equipLoc == "" and (classID == 2 or (classID == 4 and subclassID == 6)) then return false end
    if spec.equipLocs.INVTYPE_2HWEAPON and equipLoc == "" and subclassID ~= nil
      and not (subclassID == 1 or subclassID == 5 or subclassID == 6 or subclassID == 8 or subclassID == 10) then
      return false
    end
  end
  if spec.classID then
    if classID ~= nil and classID ~= spec.classID then return false end
    if spec.classID == 2 and classID == nil and (equipLoc == "INVTYPE_SHIELD" or equipLoc == "INVTYPE_HOLDABLE" or equipLoc == "INVTYPE_RELIC") then
      return false
    end
  end
  if spec.subclasses then
    if subclassID ~= nil then
      if not spec.subclasses[subclassID] then return false end
    elseif not TGT.subTypeMatches(subType, spec.subclasses) then
      return false
    end
  end
  if spec.excludeSubclasses and subclassID ~= nil and spec.excludeSubclasses[subclassID] then
    return false
  end
  return true, TGT.SLOT_LABELS[matchedSlot] or spec.label or (isEquipped and ("Slot " .. tostring(matchedSlot)) or "Bag"), false
end

function TGT.extractLinkName(link)
  local s = safeStr(link)
  if s == "" then return "" end
  return safeStr(s:match("%[([^%]]+)%]"))
end

function TGT.extractEnchantText(link, slotId)
  local s = safeStr(link)
  local itemId, enchStr = s ~= "" and s:match("item:(%d+):(%d+)") or nil, nil
  local enchId = enchStr and tonumber(enchStr) or (s ~= "" and tonumber(s:match("item:%d+:(%d+)")) or nil)
  if enchId and enchId > 0 then
    local known = ns.charData and type(ns.charData.ENCHANT_TEXT) == "table" and ns.charData.ENCHANT_TEXT[enchId]
    if type(known) == "string" and known ~= "" then return known end
    if slotId and ns.char then
      if type(ns.char.enchantText) == "function" then
        local cached = safeStr(try(ns.char.enchantText, slotId, { id = tonumber(itemId) or 0, enchant = enchId }))
        if cached ~= "" then return cached end
      elseif type(ns.char.scanEnchant) == "function" then
        local scanned = safeStr(try(ns.char.scanEnchant, slotId))
        if scanned ~= "" then return scanned end
      end
    end
    return "Enchanted"
  end
  -- Only weapon slots (16/17) can carry temporary enchants (oils/stones/poisons) without an item-link enchantID,
  -- and GetWeaponEnchantInfo() tells us in O(1) whether one is active before ever touching a scanning tooltip.
  if (slotId == 16 or slotId == 17) and ns.char and type(ns.char.scanEnchant) == "function" then
    local hasMH, _, _, _, hasOH
    if type(GetWeaponEnchantInfo) == "function" then
      hasMH, _, _, _, hasOH = try(GetWeaponEnchantInfo)
    end
    local tempActive = (slotId == 16 and not isSecret(hasMH) and hasMH) or (slotId == 17 and not isSecret(hasOH) and hasOH)
    if tempActive then
      local scanned = safeStr(try(ns.char.scanEnchant, slotId))
      if scanned ~= "" then return scanned end
    end
  end
  return nil
end

function TGT.liveEnchantText(target)
  if type(target) ~= "table" or target.isVellum then return nil end
  local freshLink = ""
  if target.source == "equipped" and target.slot and type(GetInventoryItemLink) == "function" then
    freshLink = safeStr(try(GetInventoryItemLink, "player", target.slot))
  elseif target.source == "bag" and target.bag ~= nil and target.bagSlot ~= nil then
    local fn = (type(C_Container) == "table" and C_Container.GetContainerItemLink) or GetContainerItemLink
    if type(fn) == "function" then
      freshLink = safeStr(try(fn, target.bag, target.bagSlot))
    end
  end
  local link = freshLink ~= "" and freshLink or safeStr(target.link)
  return TGT.extractEnchantText(link, target.source == "equipped" and target.slot or nil) or target.currentEnchant
end

function TGT.getInventorySnapshot()
  local bagRev = (ns.btnSkin and ns.btnSkin.getBagRev) and ns.btnSkin.getBagRev() or 0
  local equipRev = (ns.btnSkin and ns.btnSkin.getEquipRev) and ns.btnSkin.getEquipRev() or 0
  local snap = TGT._invSnap
  if snap and snap.bagRev == bagRev and snap.equipRev == equipRev then
    return snap
  end
  local eqMap = {}
  local sigParts = {}
  for _, slotId in ipairs(TGT.ALL_GEAR_SLOTS) do
    local link = type(GetInventoryItemLink) == "function" and safeStr(try(GetInventoryItemLink, "player", slotId)) or ""
    local id = type(GetInventoryItemID) == "function" and safeNum(try(GetInventoryItemID, "player", slotId), nil) or parseItemId(link)
    if id or link ~= "" then
      local iName, iLink, iQual, _, _, iIcon = getItemInfoSafe(id)
      local _, _, subType, equipLoc, instIcon, classID, subclassID = TGT.itemInfoInstant(id or link)
      local name = safeStr(iName)
      if name == "" then name = TGT.extractLinkName(link) end
      if name == "" then name = (TGT.SLOT_LABELS[slotId] or ("Slot " .. tostring(slotId))) .. (id and (" #" .. tostring(id)) or "") end
      local icon = (type(GetInventoryItemTexture) == "function" and try(GetInventoryItemTexture, "player", slotId)) or nil
      if isSecret(icon) or not icon or icon == "" then icon = iIcon or instIcon or PS.DEFAULT_ICON end
      local qual = (type(GetInventoryItemQuality) == "function" and safeNum(try(GetInventoryItemQuality, "player", slotId), nil)) or safeNum(iQual, 1)
      local fullLink = link ~= "" and link or safeStr(iLink)
      eqMap[slotId] = {
        slot = slotId,
        itemID = id,
        link = fullLink,
        name = name,
        icon = icon,
        quality = qual,
        currentEnchant = nil,
        _enchChecked = false,
        itemLocation = PS.makeItemLocation(slotId, nil, nil),
        subType = subType or "",
        equipLoc = equipLoc or "",
        classID = classID,
        subclassID = subclassID,
      }
      sigParts[#sigParts + 1] = "e" .. tostring(slotId) .. ":" .. tostring(id or "")
    end
  end
  local bagGear = {}
  local numSlotsFn = (type(C_Container) == "table" and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local itemLinkFn = (type(C_Container) == "table" and C_Container.GetContainerItemLink) or GetContainerItemLink
  local itemInfoFn = type(C_Container) == "table" and C_Container.GetContainerItemInfo or nil
  local itemIDFn = type(C_Container) == "table" and C_Container.GetContainerItemID or nil
  if type(numSlotsFn) == "function" then
    for bag = 0, 4 do
      local nSlots = floor(safeNum(try(numSlotsFn, bag), 0))
      for bagSlot = 1, nSlots do
        local info = itemInfoFn and try(itemInfoFn, bag, bagSlot) or nil
        if isSecret(info) or type(info) ~= "table" then info = nil end
        local link = (info and safeStr(info.hyperlink)) or (itemLinkFn and safeStr(try(itemLinkFn, bag, bagSlot))) or ""
        local id = (info and safeNum(info.itemID, nil)) or (itemIDFn and safeNum(try(itemIDFn, bag, bagSlot), nil)) or parseItemId(link)
        if id or link ~= "" then
          local _, _, subType, equipLoc, instIcon, classID, subclassID = TGT.itemInfoInstant(id or link)
          local isEquippable = (equipLoc ~= "" and TGT.EQUIP_LOC_SLOTS[equipLoc] ~= nil)
          local quickName = (info and safeStr(info.itemName)) or ""
          if quickName == "" then quickName = TGT.extractLinkName(link) end
          local isVel = (not isEquippable) and TGT.isVellum(id, quickName)
          if not isEquippable and not isVel and quickName == "" and id then
            local gn = getItemInfoSafe(id)
            if gn and TGT.isVellum(id, gn) then isVel = true; quickName = gn end
          end
          if isEquippable or isVel then
            local iName, iLink, iQual, _, _, iIcon = getItemInfoSafe(id)
            local name = quickName ~= "" and quickName or safeStr(iName)
            if name == "" and id then name = "Item " .. tostring(id) end
            local icon = (info and not isSecret(info.iconFileID) and info.iconFileID) or iIcon or instIcon or PS.DEFAULT_ICON
            local qual = (info and safeNum(info.quality, nil)) or safeNum(iQual, 1)
            local fullLink = link ~= "" and link or safeStr(iLink)
            bagGear[#bagGear + 1] = {
              bag = bag,
              bagSlot = bagSlot,
              itemID = id,
              link = fullLink,
              name = name,
              icon = icon,
              quality = qual,
              isVellum = isVel,
              currentEnchant = (not isVel) and TGT.extractEnchantText(link, nil) or nil,
              itemLocation = PS.makeItemLocation(nil, bag, bagSlot),
              subType = subType or "",
              equipLoc = equipLoc or "",
              classID = classID,
              subclassID = subclassID,
            }
            sigParts[#sigParts + 1] = "b" .. tostring(bag) .. ":" .. tostring(bagSlot) .. ":" .. tostring(id or "")
          end
        end
      end
    end
  end
  snap = {
    bagRev = bagRev,
    equipRev = equipRev,
    equipped = eqMap,
    bagGear = bagGear,
    sig = table.concat(sigParts, ";"),
  }
  TGT._invSnap = snap
  return snap
end

function TGT.targetsFromSnap(spec)
  local snap = TGT.getInventorySnapshot()
  local out, seen, vellums = {}, {}, {}
  for _, slotId in ipairs(spec.slots or {}) do
    local eq = snap.equipped[slotId]
    if eq then
      local ok, slotLabel = TGT.itemMatches(spec, eq.itemID, eq.link, eq.name, slotId, true, eq.subType, eq.equipLoc, eq.classID, eq.subclassID)
      if ok then
        if not eq._enchChecked then
          eq._enchChecked = true
          eq.currentEnchant = TGT.extractEnchantText(eq.link, slotId)
        end
        local key = "eq:" .. tostring(slotId)
        seen[key] = true
        out[#out + 1] = {
          key = key,
          source = "equipped",
          slot = slotId,
          bag = nil,
          bagSlot = nil,
          itemID = eq.itemID,
          link = eq.link,
          name = eq.name,
          icon = eq.icon,
          quality = eq.quality,
          slotLabel = slotLabel,
          currentEnchant = eq.currentEnchant,
          itemLocation = eq.itemLocation,
        }
      end
    end
  end
  for _, bg in ipairs(snap.bagGear) do
    local ok, slotLabel, isVellum = TGT.itemMatches(spec, bg.itemID, bg.link, bg.name, nil, false, bg.subType, bg.equipLoc, bg.classID, bg.subclassID)
    if ok then
      local key = "bag:" .. tostring(bg.bag) .. ":" .. tostring(bg.bagSlot)
      if not seen[key] then
        seen[key] = true
        local entry = {
          key = key,
          source = "bag",
          slot = nil,
          bag = bg.bag,
          bagSlot = bg.bagSlot,
          itemID = bg.itemID,
          link = bg.link,
          name = bg.name,
          icon = bg.icon,
          quality = bg.quality,
          slotLabel = slotLabel,
          isVellum = isVellum and true or false,
          currentEnchant = (not isVellum) and bg.currentEnchant or nil,
          itemLocation = bg.itemLocation,
        }
        if isVellum then vellums[#vellums + 1] = entry else out[#out + 1] = entry end
      end
    end
  end
  for _, ve in ipairs(vellums) do out[#out + 1] = ve end
  return out, seen
end

function PS.eligibleTargets(recipe, profKey, useCache)
  local spec = (type(recipe) == "table" and recipe.targetSpec) or PS.targetSpec(recipe, profKey)
  if not spec then return {}, nil end
  if useCache and not (type(recipe) == "table" and recipe.api == "modern") then
    return TGT.targetsFromSnap(spec), spec
  end
  local out, seen = {}, {}

  -- 1. Equipped items FIRST (ordered by spec.slots)
  for _, slotId in ipairs(spec.slots or {}) do
    local link = type(GetInventoryItemLink) == "function" and safeStr(try(GetInventoryItemLink, "player", slotId)) or ""
    local id = type(GetInventoryItemID) == "function" and safeNum(try(GetInventoryItemID, "player", slotId), nil) or parseItemId(link)
    if id or link ~= "" then
      local iName, iLink, iQual, _, _, iIcon = getItemInfoSafe(id)
      local _, _, _, _, instIcon = TGT.itemInfoInstant(id or link)
      local name = safeStr(iName)
      if name == "" then name = TGT.extractLinkName(link) end
      if name == "" then name = (TGT.SLOT_LABELS[slotId] or ("Slot " .. tostring(slotId))) .. (id and (" #" .. tostring(id)) or "") end
      local icon = (type(GetInventoryItemTexture) == "function" and try(GetInventoryItemTexture, "player", slotId)) or nil
      if isSecret(icon) or not icon or icon == "" then icon = iIcon or instIcon or PS.DEFAULT_ICON end
      local qual = (type(GetInventoryItemQuality) == "function" and safeNum(try(GetInventoryItemQuality, "player", slotId), nil)) or safeNum(iQual, 1)
      local ok, slotLabel = TGT.itemMatches(spec, id, link ~= "" and link or iLink, name, slotId, true)
      if ok then
        local key = "eq:" .. tostring(slotId)
        seen[key] = true
        out[#out + 1] = {
          key = key,
          source = "equipped",
          slot = slotId,
          bag = nil,
          bagSlot = nil,
          itemID = id,
          link = link ~= "" and link or safeStr(iLink),
          name = name,
          icon = icon,
          quality = qual,
          slotLabel = slotLabel,
          currentEnchant = TGT.extractEnchantText(link, slotId),
          itemLocation = PS.makeItemLocation(slotId, nil, nil),
        }
      end
    end
  end

  -- 2. Bag items SECOND (matching gear before Enchanting Vellums for mode == "enchant")
  local numSlotsFn = (type(C_Container) == "table" and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local itemLinkFn = (type(C_Container) == "table" and C_Container.GetContainerItemLink) or GetContainerItemLink
  local itemInfoFn = type(C_Container) == "table" and C_Container.GetContainerItemInfo or nil
  local itemIDFn = type(C_Container) == "table" and C_Container.GetContainerItemID or nil
  local vellums = {}
  if type(numSlotsFn) == "function" then
    for bag = 0, 4 do
      local nSlots = floor(safeNum(try(numSlotsFn, bag), 0))
      for bagSlot = 1, nSlots do
        local info = itemInfoFn and try(itemInfoFn, bag, bagSlot) or nil
        if isSecret(info) or type(info) ~= "table" then info = nil end
        local link = (info and safeStr(info.hyperlink)) or (itemLinkFn and safeStr(try(itemLinkFn, bag, bagSlot))) or ""
        local id = (info and safeNum(info.itemID, nil)) or (itemIDFn and safeNum(try(itemIDFn, bag, bagSlot), nil)) or parseItemId(link)
        if id or link ~= "" then
          local iName, iLink, iQual, _, _, iIcon = getItemInfoSafe(id)
          local _, _, _, _, instIcon = TGT.itemInfoInstant(id or link)
          local name = (info and safeStr(info.itemName)) or ""
          if name == "" then name = safeStr(iName) end
          if name == "" then name = TGT.extractLinkName(link) end
          if name == "" and id then name = "Item " .. tostring(id) end
          local icon = (info and not isSecret(info.iconFileID) and info.iconFileID) or iIcon or instIcon or PS.DEFAULT_ICON
          local qual = (info and safeNum(info.quality, nil)) or safeNum(iQual, 1)
          local ok, slotLabel, isVellum = TGT.itemMatches(spec, id, link ~= "" and link or iLink, name, nil, false)
          if ok then
            local key = "bag:" .. tostring(bag) .. ":" .. tostring(bagSlot)
            if not seen[key] then
              seen[key] = true
              local entry = {
                key = key,
                source = "bag",
                slot = nil,
                bag = bag,
                bagSlot = bagSlot,
                itemID = id,
                link = link ~= "" and link or safeStr(iLink),
                name = name,
                icon = icon,
                quality = qual,
                slotLabel = slotLabel,
                isVellum = isVellum and true or false,
                currentEnchant = (not isVellum) and TGT.extractEnchantText(link, nil) or nil,
                itemLocation = PS.makeItemLocation(nil, bag, bagSlot),
              }
              if isVellum then
                vellums[#vellums + 1] = entry
              else
                out[#out + 1] = entry
              end
            end
          end
        end
      end
    end
  end
  for _, ve in ipairs(vellums) do
    out[#out + 1] = ve
  end

  -- 3. Merge any modern C_TradeSkillUI target items not already listed (secret-guarded)
  if type(recipe) == "table" and recipe.api == "modern" and recipe.recipeID and type(C_TradeSkillUI) == "table" then
    local apiTargets = nil
    if type(C_TradeSkillUI.GetEnchantItems) == "function" and type(C_TradeSkillUI.GetCraftingTargetItems) == "function" then
      local enchIds = try(C_TradeSkillUI.GetEnchantItems, recipe.recipeID)
      if type(enchIds) == "table" and not isSecret(enchIds) then
        local res = try(C_TradeSkillUI.GetCraftingTargetItems, enchIds)
        if type(res) == "table" and not isSecret(res) then apiTargets = res end
      end
    end
    if not apiTargets and type(C_TradeSkillUI.GetCraftingTargetItems) == "function" then
      local res = try(C_TradeSkillUI.GetCraftingTargetItems, recipe.recipeID)
      if type(res) == "table" and not isSecret(res) then apiTargets = res end
    end
    if type(apiTargets) == "table" then
      for _, ti in ipairs(apiTargets) do
        if type(ti) == "table" and not isSecret(ti) then
          local eqSlot = safeNum(ti.equipmentSlotIndex, nil)
          local bagId = safeNum(ti.bagID, nil)
          local slotIdx = safeNum(ti.slotIndex, nil)
          local tid = safeNum(ti.itemID, nil)
          local key = eqSlot and ("eq:" .. tostring(eqSlot)) or (bagId ~= nil and slotIdx ~= nil and ("bag:" .. tostring(bagId) .. ":" .. tostring(slotIdx)) or nil)
          if key and not seen[key] and tid then
            local iName, iLink, iQual, _, _, iIcon = getItemInfoSafe(tid)
            local _, _, _, _, instIcon = TGT.itemInfoInstant(tid)
            local name = safeStr(ti.name)
            if name == "" then name = safeStr(iName) end
            if name == "" then name = "Item " .. tostring(tid) end
            seen[key] = true
            local entry = {
              key = key,
              source = eqSlot and "equipped" or "bag",
              slot = eqSlot,
              bag = bagId,
              bagSlot = slotIdx,
              itemID = tid,
              link = safeStr(ti.hyperlink) ~= "" and safeStr(ti.hyperlink) or safeStr(iLink),
              name = name,
              icon = iIcon or instIcon or PS.DEFAULT_ICON,
              quality = safeNum(iQual, 1),
              slotLabel = eqSlot and (TGT.SLOT_LABELS[eqSlot] or "Worn") or (TGT.isVellum(tid, name) and "Vellum" or "Bag"),
              isVellum = TGT.isVellum(tid, name),
              itemLocation = PS.makeItemLocation(eqSlot, bagId, slotIdx),
            }
            if eqSlot then
              local insertAt = 1
              while insertAt <= #out and out[insertAt].source == "equipped" do insertAt = insertAt + 1 end
              table.insert(out, insertAt, entry)
            else
              out[#out + 1] = entry
            end
          end
        end
      end
    end
  end

  return out, spec
end

local function enrichRecipe(r, theme, preQ, preIlvl)
  r.profKey = theme and theme.key or r.profKey
  r.targetSpec = PS.targetSpec(r, r.profKey)
  local low = safeStr(r.name):lower()
  r.isSkillUp = (r.skillType == "optimal" or r.skillType == "medium" or r.skillType == "easy")
  classifyWorkbenchTabs(r, theme)

  -- Category pill match
  local catHit = false
  local cat = theme and theme.categoryPill
  if type(cat) == "table" and type(cat.match) == "table" then
    for _, pat in ipairs(cat.match) do
      if low:find(safeStr(pat):lower(), 1, true) ~= nil then
        catHit = true
        break
      end
    end
  end
  r.isCategory = catHit

  -- Mat linkage (every matId used by reagents) + highest mat tier weight
  local matRank = 0
  local matSet = {}
  local matsBar = theme and theme.matsBar or {}
  for _, reg in ipairs(r.reagents or {}) do
    if reg.id then
      matSet[reg.id] = true
      for idx, m in ipairs(matsBar) do
        if m.id == reg.id then
          local w = (max(1, #matsBar - idx + 1)) * 28
          if w > matRank then matRank = w end
          if not r.primaryMatId then r.primaryMatId = reg.id end
        end
      end
    end
  end
  r.matSet = matSet

  -- Tier ranking for maxed-profession smart ordering
  local catEntry = theme and theme.catalog and theme.catalog[low]
  if type(catEntry) == "table" and type(catEntry.rank) == "number" then
    r.tierRank = catEntry.rank
  else
    local itemQ, ilvl = preQ, preIlvl
    if itemQ == nil and ilvl == nil and r.itemID then
      local _, _, q2, il2 = getItemInfoSafe(r.itemID)
      itemQ, ilvl = q2, il2
    end
    local regCountSum = 0
    for _, reg in ipairs(r.reagents or {}) do
      regCountSum = regCountSum + safeNum(reg.count, 1)
    end
    local kwBonus = 0
    for _, kw in ipairs(TIER_KEYWORDS) do
      if low:find(kw.pat, 1, true) ~= nil then kwBonus = kwBonus + kw.bonus end
    end
    local q = safeNum(r.quality, safeNum(itemQ, 1))
    r.tierRank = matRank + (safeNum(ilvl, 0) * 2) + (q * 16) + (#(r.reagents or {}) * 6) + (regCountSum * 2) + kwBonus
  end

  if safeStr(r.summary) == "" then
    if type(catEntry) == "table" and safeStr(catEntry.summary) ~= "" then
      r.summary = catEntry.summary
    elseif safeStr(r.desc) ~= "" then
      r.summary = r.desc
    elseif #(r.reagents or {}) > 0 then
      local parts = {}
      for i = 1, min(2, #r.reagents) do
        local reg = r.reagents[i]
        parts[#parts + 1] = tostring(reg.count or 1) .. "x " .. safeStr(reg.name)
      end
      r.summary = table.concat(parts, ", ")
      r._autoSummary = true
    else
      r.summary = (theme and theme.title) or "Recipe"
    end
  end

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
  PS.rebuildSearchKey(r)
  return r
end

function PS.rebuildSearchKey(r)
  if type(r) ~= "table" then return end
  local parts = { safeStr(r.name):lower(), safeStr(r.summary):lower() }
  for _, reg in ipairs(r.reagents or {}) do
    local rn = safeStr(reg.name)
    if rn ~= "" then parts[#parts + 1] = rn:lower() end
  end
  r._searchKey = table.concat(parts, "\n")
end

local function readCraftRecipes(theme, countCache, toolCache)
  if type(GetNumCrafts) ~= "function" or type(GetCraftInfo) ~= "function" then return nil end
  local total = floor(safeNum(try(GetNumCrafts), 0))
  if total <= 0 then return {}, 0 end
  local list = {}
  local hasGetIcon = type(GetCraftIcon) == "function"
  local hasItemLink = type(GetCraftItemLink) == "function"
  local hasRecipeLink = type(GetCraftRecipeLink) == "function"
  local hasNumReg = type(GetCraftNumReagents) == "function"
  local hasRegLink = type(GetCraftReagentItemLink) == "function"
  local readTools = ns.btnSkin and ns.btnSkin.readTools
  local curHeader = ""
  for i = 1, total do
    local name, _, skillType, numAvail = try(GetCraftInfo, i)
    name = safeStr(name)
    skillType = safeStr(skillType)
    if skillType == "header" or skillType == "subheader" then
      curHeader = name
    elseif name ~= "" then
      local itemLink = type(GetCraftItemLink) == "function" and safeStr(try(GetCraftItemLink, i)) or ""
      local recipeLink = type(GetCraftRecipeLink) == "function" and safeStr(try(GetCraftRecipeLink, i)) or itemLink
      local itemID = parseItemId(itemLink)
      local recipeID = parseSpellId(recipeLink) or parseSpellId(itemLink)
      local icon = hasGetIcon and try(GetCraftIcon, i) or nil
      local itemQ, itemIlvl, itemIcon
      if itemID then
        local _, _, q, il, _, ic = getItemInfoSafe(itemID)
        itemQ, itemIlvl, itemIcon = q, il, ic
      end
      if isSecret(icon) or not icon or icon == "" then
        icon = itemIcon or (theme and theme.icon) or PS.DEFAULT_ICON
      end
      local desc = "" -- avoid WoW 12.0 Classic DB2 GetCraftDescription C++ crash
      local quality = itemQ
      local reagents = {}
      local nReg = type(GetCraftNumReagents) == "function" and floor(safeNum(try(GetCraftNumReagents, i), 0)) or 0
      for j = 1, nReg do
        local rName, rTex, rCount, rHave = try(GetCraftReagentInfo, i, j)
        local rLink = type(GetCraftReagentItemLink) == "function" and safeStr(try(GetCraftReagentItemLink, i, j)) or ""
        local rId = parseItemId(rLink)
        local need = max(1, floor(safeNum(rCount, 1)))
        local have = rId and getItemCountCached(rId, countCache) or max(0, floor(safeNum(rHave, 0)))
        local nm, ic, lk = resolveReagentInfo(theme, rId, rName, rTex, j, rLink)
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
        api = "craft",
        index = i,
        header = curHeader,
        recipeID = recipeID,
        tools = nil, -- lazy-loaded for selected recipe only (saves 250+ C++ GetCraftSpellFocus calls on open)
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
      }, theme, itemQ, itemIlvl)
    end
  end
  return list, total
end

local function readClassicRecipes(theme, countCache, toolCache)
  if type(GetNumTradeSkills) ~= "function" or type(GetTradeSkillInfo) ~= "function" then return nil end
  local total = floor(safeNum(try(GetNumTradeSkills), 0))
  if total <= 0 then return {}, 0 end
  local list = {}
  local readTools = ns.btnSkin and ns.btnSkin.readTools
  local curHeader = ""
  for i = 1, total do
    local name, skillType, numAvail, _, altVerb = try(GetTradeSkillInfo, i)
    name = safeStr(name)
    skillType = safeStr(skillType)
    if skillType == "header" or skillType == "subheader" then
      curHeader = name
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
        icon = itemIcon or (theme and theme.icon) or PS.DEFAULT_ICON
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
        local nm, ic, lk = resolveReagentInfo(theme, rId, rName, rTex, j, rLink)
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
        header = curHeader,
        recipeID = recipeID,
        alternateVerb = safeStr(altVerb),
        tools = nil, -- lazy-loaded for selected recipe only (saves 250+ C++ GetTradeSkillTools calls on open)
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
      }, theme, itemQ, itemIlvl)
    end
  end
  return list, total
end

local function readModernRecipes(theme, countCache, toolCache)
  if type(C_TradeSkillUI) ~= "table" or type(C_TradeSkillUI.GetAllRecipeIDs) ~= "function" then return nil end
  local ids = try(C_TradeSkillUI.GetAllRecipeIDs)
  if type(ids) ~= "table" then return nil end
  local list = {}
  local cats = {}
  for idx, id in ipairs(ids) do
    local info = type(C_TradeSkillUI.GetRecipeInfo) == "function" and try(C_TradeSkillUI.GetRecipeInfo, id) or nil
    if type(info) == "table" and not isSecret(info) and info.learned ~= false then
      local name = safeStr(info.name)
      if name ~= "" then
        local hdr, hdrPath = ns.btnSkin.recipeCategory(info.categoryID, cats)
        local schem = type(C_TradeSkillUI.GetRecipeSchematic) == "function" and try(C_TradeSkillUI.GetRecipeSchematic, id, false) or nil
        if isSecret(schem) then schem = nil end
        local itemID = (type(schem) == "table" and safeNum(schem.outputItemID, nil)) or safeNum(info.itemID, nil)
        local _, itemLink, quality, itemIlvl, _, itemIcon = getItemInfoSafe(itemID)
        if (not itemLink or itemLink == "") and type(C_TradeSkillUI.GetRecipeItemLink) == "function" then
          itemLink = safeStr(try(C_TradeSkillUI.GetRecipeItemLink, id))
        end
        local icon = (not isSecret(info.icon) and info.icon and info.icon ~= "") and info.icon or itemIcon or (theme and theme.icon) or PS.DEFAULT_ICON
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
                local rName, rIcon, rLink = resolveReagentInfo(theme, rid, nil, nil, rIdx)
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
        local schemType = type(schem) == "table" and safeNum(schem.recipeType, nil) or nil
        local infoType = safeNum(info.recipeType, nil)
        local recipeType = schemType or infoType
        local isEnchRecipe = (not isSecret(info.isEnchantingRecipe) and info.isEnchantingRecipe == true) or false
        local altVerb = safeStr(info.alternateVerb)
        local enchantEnum = (type(Enum) == "table" and type(Enum.TradeskillRecipeType) == "table" and safeNum(Enum.TradeskillRecipeType.Enchant, nil)) or 2
        local hasEnchantTarget = (recipeType == enchantEnum) or isEnchRecipe or (altVerb:lower() == "enchant")
        list[#list + 1] = enrichRecipe({
          api = "modern",
          index = idx,
          header = hdr,
          headerPath = hdrPath,
          recipeID = id,
          itemID = itemID,
          name = name,
          skillType = diff,
          recipeType = recipeType,
          isEnchantingRecipe = isEnchRecipe,
          alternateVerb = altVerb,
          hasEnchantTarget = hasEnchantTarget,
          numAvailable = isSecret(info.numAvailable) and nil or tonumber(info.numAvailable),
          icon = icon,
          quality = safeNum(quality, 1),
          desc = desc,
          itemLink = itemLink,
          recipeLink = safeStr(info.hyperlink),
          reagents = reagents,
          tools = nil, -- lazy-loaded for selected recipe only (saves 250+ C++ GetRecipeRequirements calls on open)
        }, theme, quality, itemIlvl)
      end
    end
  end
  return list, #ids
end

local function tradeAdStyle()
  local TA = ns.rpTradeAd
  return type(TA) == "table" and TA.UI_STYLE or nil
end

local function supportsTradeAd(profName)
  local TA = ns.rpTradeAd
  return type(TA) == "table" and type(TA.supportsProfession) == "function" and TA.supportsProfession(profName) == true
end

local function tagTradeAdRecipes(profName, list)
  local TA = ns.rpTradeAd
  if type(TA) == "table" and type(TA.tagRecipes) == "function" then
    return TA.tagRecipes(profName, list)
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

function PS.sortRecipes(list, skill, maxSkill)
  local leveling = (safeNum(maxSkill, 0) > 0) and (safeNum(skill, 0) < safeNum(maxSkill, 0))
  table.sort(list, function(a, b)
    local ac, bc = (a.numAvailable > 0), (b.numAvailable > 0)
    if ac ~= bc then return ac end
    local af, bf = (a.isFav == true), (b.isFav == true)
    if af ~= bf then return af end
    local ap, bp = SKILL_PRIO[a.skillType] or 1, SKILL_PRIO[b.skillType] or 1
    if leveling then
      if ap ~= bp then return ap > bp end
      if a.tierRank ~= b.tierRank then return a.tierRank > b.tierRank end
    else
      if a.tierRank ~= b.tierRank then return a.tierRank > b.tierRank end
      if ap ~= bp then return ap > bp end
    end
    local aad, bad = (a.isTradeAd == true), (b.isTradeAd == true)
    if aad ~= bad then return aad end
    if a.numAvailable ~= b.numAvailable then return a.numAvailable > b.numAvailable end
    return a.name < b.name
  end)
  return list
end

local function cooldownStore(create)
  if type(FantasyForceCharDB) ~= "table" then
    if not create then return nil end
    FantasyForceCharDB = {}
  end
  if type(FantasyForceCharDB.profCooldowns) ~= "table" then
    if not create then return nil end
    FantasyForceCharDB.profCooldowns = {}
  end
  return FantasyForceCharDB.profCooldowns
end

local function recipeMatchesCooldown(r, cd)
  local low = safeStr(r and r.name):lower()
  if low == "" then return false end
  if cd.exactName and low == safeStr(cd.exactName):lower() then return true end
  if type(cd.match) == "table" then
    for _, pat in ipairs(cd.match) do
      local p = safeStr(pat):lower()
      if p ~= "" and low:find(p, 1, true) ~= nil then return true end
    end
  end
  return false
end

local function readRecipeCooldownSec(r)
  if type(r) ~= "table" then return 0 end
  if r.api == "modern" and type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetRecipeCooldown) == "function" and r.recipeID then
    local rem = try(C_TradeSkillUI.GetRecipeCooldown, r.recipeID)
    if not isSecret(rem) then return max(0, safeNum(rem, 0)) end
    return 0
  elseif r.api == "classic" and type(GetTradeSkillCooldown) == "function" and r.index then
    local rem = try(GetTradeSkillCooldown, r.index)
    if not isSecret(rem) then return max(0, safeNum(rem, 0)) end
    return 0
  end
  return 0
end

local function readItemCooldownSec(itemID)
  if not itemID then return 0 end
  local fn = (type(C_Container) == "table" and C_Container.GetItemCooldown) or GetItemCooldown
  if type(fn) ~= "function" then return 0 end
  local start, duration, enable = try(fn, itemID)
  if isSecret(start) or isSecret(duration) or isSecret(enable) then return 0 end
  local st = safeNum(start, 0)
  local dur = safeNum(duration, 0)
  if st > 0 and dur > 1.5 then
    return max(0, (st + dur) - nowTime())
  end
  return 0
end

function PS.readCooldown(key, recipes, countCache)
  local t = PS.get(key)
  local wb = t and t.workbench
  local cd = wb and wb.cooldown
  if type(cd) ~= "table" then return nil end
  local nowWall = wallTime()
  local store = cooldownStore(false)
  local cached = store and store[t.key] or nil

  if cd.kind == "item" and cd.itemID then
    local hasItem = getItemCountCached(cd.itemID, countCache) > 0
    if hasItem then
      local rem = readItemCooldownSec(cd.itemID)
      local db = cooldownStore(true)
      db[t.key] = {
        id = cd.id,
        label = cd.label,
        known = true,
        expiresAt = rem > 0 and (nowWall + rem) or 0,
        updatedAt = nowWall,
      }
      return {
        id = cd.id,
        label = cd.label,
        tab = cd.tab,
        ready = rem <= 0,
        remaining = rem,
        live = true,
      }
    end
    if type(cached) == "table" and safeNum(cached.expiresAt, 0) > nowWall then
      return {
        id = cd.id,
        label = cd.label,
        tab = cd.tab,
        ready = false,
        remaining = cached.expiresAt - nowWall,
        live = false,
      }
    end
    return nil
  end

  local live = (PS.session.open and PS.session.key == t.key)
  if live and type(recipes) == "table" then
    local found = false
    local maxRem = 0
    for _, r in ipairs(recipes) do
      if recipeMatchesCooldown(r, cd) then
        found = true
        local rem = readRecipeCooldownSec(r)
        if rem > maxRem then maxRem = rem end
      end
    end
    if not found then
      if store and store[t.key] then store[t.key] = nil end
      return nil
    end
    local db = cooldownStore(true)
    db[t.key] = {
      id = cd.id,
      label = cd.label,
      known = true,
      expiresAt = maxRem > 0 and (nowWall + maxRem) or 0,
      updatedAt = nowWall,
    }
    return {
      id = cd.id,
      label = cd.label,
      tab = cd.tab,
      ready = maxRem <= 0,
      remaining = maxRem,
      live = true,
    }
  end

  if type(cached) == "table" and cached.known == true then
    local expAt = safeNum(cached.expiresAt, 0)
    local rem = expAt > nowWall and (expAt - nowWall) or 0
    return {
      id = cd.id,
      label = cd.label,
      tab = cd.tab,
      ready = rem <= 0,
      remaining = rem,
      live = false,
    }
  end
  return nil
end

function PS.guildAsks(key)
  local t = PS.get(key)
  local prof = t and t.spell
  if not prof or prof == "" then return {} end
  local db = type(FantasyForceDB) == "table" and FantasyForceDB or nil
  local reqs = db and type(db.requests) == "table" and db.requests or nil
  if not reqs then return {} end
  local lowProf = prof:lower()
  local Sync = ns.Sync
  local nowWall = wallTime()
  local chars = type(db.characters) == "table" and db.characters or {}
  local out, seen = {}, {}
  local asks = ns.ff and ns.ff.asks
  if type(asks) == "table" and type(asks.view) == "function" then
    local ok, v = pcall(asks.view)
    if ok and type(v) == "table" then
      for _, row in ipairs(v.forYou or {}) do
        local r = row.r
        if type(r) == "table" and safeStr(r.prof):lower() == lowProf then
          seen[row.id] = true
          out[#out + 1] = { id = row.id, r = r }
        end
      end
    end
  end
  for id, r in pairs(reqs) do
    if not seen[id] and type(r) == "table" and r.state == "open" and not chars[r.asker] then
      if (not Sync or Sync.requestActive(r, nowWall)) and safeStr(r.prof):lower() == lowProf and (not r.to or chars[r.to]) then
        seen[id] = true
        out[#out + 1] = { id = id, r = r }
      end
    end
  end
  return out
end

local function isRecipeMatsTracked(r)
  if not (r and ns.ff and type(ns.ff.isMatsTracked) == "function") then return false end
  if safeStr(r.name) ~= "" and ns.ff.isMatsTracked(r.name) then return true end
  if r.recipeID and ns.ff.isMatsTracked(r.recipeID) then return true end
  if r.itemID and ns.ff.isMatsTracked(r.itemID) then return true end
  return false
end

local function toggleRecipeTrackMats(w, r)
  if not (w and r and ns.ff and type(ns.ff.trackMats) == "function") then return false end
  if isRecipeMatsTracked(r) then
    if type(ns.ff.untrackMats) == "function" then
      if safeStr(r.name) ~= "" and ns.ff.untrackMats(r.name) then return true end
      if r.recipeID and ns.ff.untrackMats(r.recipeID) then return true end
      if r.itemID and ns.ff.untrackMats(r.itemID) then return true end
    end
    return false
  end
  local regs = {}
  for _, rg in ipairs(r.reagents or {}) do
    regs[#regs + 1] = {
      item = rg.id,
      count = max(1, floor(safeNum(rg.count, 1))),
      name = safeStr(rg.name) ~= "" and rg.name or nil,
    }
  end
  if #regs == 0 then return false end
  local ok = ns.ff.trackMats(r.name, {
    name = r.name,
    prof = w.theme.spell,
    qty = max(1, floor(safeNum(w.craftQty, 1))),
    reagents = regs,
    selfCraft = true,
  })
  return ok and true or false
end

local function ensureRecipeTools(r, live)
  if not (r and live) then return r and r.tools or nil end
  if r.tools ~= nil then return r.tools end
  if ns.btnSkin and ns.btnSkin.readTools then
    local arg = (r.api == "modern") and r.recipeID or r.index
    if arg then
      r.tools = ns.btnSkin.readTools(r.api or "classic", arg)
    end
  end
  return r.tools
end

local function recipesFromSnapshot(snap, theme, countCache)
  if type(snap) ~= "table" or type(snap.entries) ~= "table" then return nil, 0 end
  local list = {}
  local isMod = (snap.api == "modern")
  local isCraft = (snap.api == "craft")
  local enchantEnum = isMod and ((type(Enum) == "table" and type(Enum.TradeskillRecipeType) == "table" and safeNum(Enum.TradeskillRecipeType.Enchant, nil)) or 2) or 2
  for _, e in ipairs(snap.entries) do
    local name = safeStr(e.name)
    if name ~= "" then
      local itemID = e.itemID
      local itemLink = safeStr(e.itemLink)
      local itemQ, itemIlvl, itemIcon
      if itemID then
        local _, gl, q, il, _, ic = getItemInfoSafe(itemID)
        itemQ, itemIlvl, itemIcon = q, il, ic
        if itemLink == "" and safeStr(gl) ~= "" then itemLink = safeStr(gl) end
      end
      local icon = (not isSecret(e.icon) and e.icon and e.icon ~= "") and e.icon or itemIcon or (theme and theme.icon) or PS.DEFAULT_ICON
      local reagents = {}
      for _, rg in ipairs(e.reagents or {}) do
        if not isMod or rg.required ~= false then
          local rId = rg.id
          local rIdx = #reagents + 1
          local need = max(1, floor(safeNum(rg.count, 1)))
          local have = rId and getItemCountCached(rId, countCache) or max(0, floor(safeNum(rg.have, 0)))
          local nm, ic, lk = resolveReagentInfo(theme, rId, rg.name, rg.icon, rIdx, rg.link)
          local rLink = safeStr(rg.link)
          if rLink == "" then rLink = safeStr(lk) end
          if not rId and rLink ~= "" then rId = parseItemId(rLink) end
          reagents[rIdx] = {
            index = rIdx,
            id = rId,
            name = nm,
            icon = ic,
            count = need,
            have = have,
            link = rLink,
          }
        end
      end
      local skillType
      if isMod then
        local diff = safeStr(e.difficulty)
        if not SKILL_PRIO[diff] then
          diff = DIFF_FROM_NUM[safeNum(e.relativeDifficulty, 3)] or "trivial"
        end
        skillType = diff
      else
        local st0 = safeStr(e.skillType)
        skillType = SKILL_PRIO[st0] and st0 or "trivial"
      end
      local rec = {
        api = snap.api,
        index = e.index,
        header = safeStr(e.header),
        headerPath = e.headerPath,
        recipeID = e.recipeID,
        itemID = itemID,
        name = name,
        skillType = skillType,
        numAvailable = isSecret(e.numAvailable) and nil or tonumber(e.numAvailable),
        icon = icon,
        quality = safeNum(itemQ, 1),
        desc = "",
        itemLink = itemLink,
        recipeLink = safeStr(e.recipeLink),
        reagents = reagents,
        tools = nil,
      }
      if isMod then
        local altVerb = safeStr(e.alternateVerb)
        local isEnch = (e.isEnchantingRecipe == true)
        rec.recipeType = e.recipeType
        rec.isEnchantingRecipe = isEnch
        rec.alternateVerb = altVerb
        rec.hasEnchantTarget = (e.recipeType == enchantEnum) or isEnch or (altVerb:lower() == "enchant")
      elseif not isCraft then
        rec.alternateVerb = safeStr(e.alternateVerb)
      end
      list[#list + 1] = enrichRecipe(rec, theme, itemQ, itemIlvl)
    end
  end
  return list, snap.rawCount or #list
end

function PS.scanRecipes(key)
  local t = PS.get(key)
  if not t then return {}, 0, 0, nil, 0, nil, "" end
  local preferCraft = (PS.session.open and PS.session.key == t.key and PS.session.api == "craft") or (t.isCraft and not (type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function"))
  local prof, skill, maxSkill, src = PS.readSkill(preferCraft)
  local matched = PS.matchProfession(prof)
  if not matched or matched.key ~= t.key then
    return {}, skill or 0, maxSkill or 0, nil, 0, src, ""
  end
  local BS = ns.btnSkin
  local countCache = (BS and BS.buildBagCountCache) and BS.buildBagCountCache(true) or {}
  local toolCache = {}
  local list, rawCount, fp
  if BS and type(BS.readOpenProfSnapshot) == "function" then
    local snap = BS.readOpenProfSnapshot({ isCraft = (src == "craft"), preferCraft = preferCraft, api = src, prof = prof })
    if snap and type(snap.entries) == "table" then
      if #snap.entries == 0 and src == "modern" and type(GetNumTradeSkills) == "function" then
        snap = BS.readOpenProfSnapshot({ isCraft = false, api = "classic", prof = prof })
      end
      if snap and type(snap.entries) == "table" then
        list, rawCount = recipesFromSnapshot(snap, t, countCache)
        fp = snap.fp or ""
      end
    end
  end
  if list == nil then
    if src == "craft" then
      list, rawCount = readCraftRecipes(t, countCache, toolCache)
    elseif src == "modern" then
      list, rawCount = readModernRecipes(t, countCache, toolCache)
      if list == nil then list, rawCount = readClassicRecipes(t, countCache, toolCache) end
    else
      list, rawCount = readClassicRecipes(t, countCache, toolCache)
    end
    fp = (BS and BS.profFingerprint) and BS.profFingerprint(src, prof, rawCount) or ""
  end
  list = ns.btnSkin.tagCategories(list or {})
  rawCount = rawCount or #list
  tagTradeAdRecipes(t.spell, list)
  if ns.btnSkin and ns.btnSkin.countFavorites then
    ns.btnSkin.countFavorites(t.key, list)
  end
  PS.sortRecipes(list, skill, maxSkill)
  if #list > 0 and ns.btnSkin and ns.btnSkin.saveProfCache then
    ns.btnSkin.saveProfCache(t.key, list, skill, maxSkill)
  end
  return list, skill or 0, maxSkill or 0, countCache, rawCount, src, fp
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

local function paintTray(f, st, opts)
  opts = type(opts) == "table" and opts or {}
  if ns.btnSkin and ns.btnSkin.skinSlatePane then
    local sk = ns.btnSkin.skinSlatePane(f, {
      fill = opts.fill or st.trayFill,
      edge = opts.edge or st.trayEdge,
      glowRgb = opts.glowRgb,
      glowAlpha = opts.glowAlpha,
    })
    return sk and sk.bg, sk and sk.edges
  end
  return paintBox(f, opts.fill or st.trayFill, opts.edge or st.trayEdge)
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

local function applyBtnStyle(b, on, stDisabled)
  if not (b and b._styleOn) then return end
  local st = on and b._styleOn or (stDisabled or BASE_STYLE.btnDisabled)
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
  if b.iconTex then try(b.iconTex.SetDesaturated, b.iconTex, not on) end
end

local function setBtnEnabled(b, on, stDisabled)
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
  applyBtnStyle(b, en, stDisabled)
end

local function makeCraftBtn(parent, w, h, label, styleOn, onClick, tipTitle, tipText, secureName, iconPath, isHero)
  local b = x.newFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(w, h)
  b._styleOn = styleOn or BASE_STYLE.btnPrimary
  local font = (isHero and "GameFontNormalLarge") or (h >= 26 and "GameFontNormal") or "GameFontNormalSmall"
  local fs = b:CreateFontString(nil, "OVERLAY", font)
  if iconPath then
    local ic = b:CreateTexture(nil, "ARTWORK")
    local icSz = isHero and max(16, min(22, h - 14)) or max(12, h - 8)
    ic:SetSize(icSz, icSz)
    ic:SetPoint("LEFT", b, "LEFT", isHero and 14 or 7, 0)
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ic:SetTexture(iconPath)
    b.iconTex = ic
    fs:SetPoint("LEFT", ic, "RIGHT", isHero and 7 or 4, 0)
  else
    fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  end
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
      fontSize = isHero and 15 or nil,
      fill = b._styleOn.fill,
      edge = b._styleOn.edge,
      text = b._styleOn.text,
      label = fs,
      icon = b.iconTex,
    })
  else
    b.bg, b.edges = paintBox(b, b._styleOn.fill, b._styleOn.edge)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    ui.paint(hl, { 1, 0.88, 0.46, 0.20 })
  end
  return b
end

local function makePill(parent, w, h, text, st, onClick, tipTitle, tipText, isUnderline)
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
      slate = not isUnderline,
      underline = isUnderline and true or false,
      fill = st.pillIdle.fill,
      edge = st.pillIdle.edge,
      text = st.pillIdle.text,
      active = false,
      label = b.label,
    })
  else
    b.bg, b.edges = paintBox(b, st.pillIdle.fill, st.pillIdle.edge)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    ui.paint(hl, { 1, 1, 1, 0.14 })
  end
  return b
end

local function stylePill(b, active, st, quietActive)
  if not b then return end
  local s = active and (quietActive and (st.pillQuiet or BASE_STYLE.pillQuiet) or st.pillActive) or st.pillIdle
  if b._ffBtnSkin and ns.btnSkin then
    ns.btnSkin.setButtonStyle(b, s, true)
    return
  end
  paintColor(b.bg, s.fill)
  for _, e in ipairs(b.edges or {}) do paintColor(e, s.edge) end
  if b.label then b.label:SetTextColor(s.text[1], s.text[2], s.text[3]) end
end

local function makeBadge(parent, w, h, st)
  local f = x.newFrame("Frame", nil, parent)
  if not f then return nil end
  f:SetSize(w or 46, h or 17)
  f.bg, f.edges = paintBox(f, st.badgeZero.fill, st.badgeZero.edge)
  f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.label:SetPoint("CENTER", f, "CENTER", 0, 0)
  try(f.label.SetWordWrap, f.label, false)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(f.label, "badge") end
  return f
end

local function setBadge(b, text, st, minW, maxW)
  if not b then return 0 end
  local txt = text or ""
  local lo, hi = minW or 28, maxW or 120
  if b._ffBdgTxt == txt and b._ffBdgSt == st and b._ffBdgLo == lo and b._ffBdgHi == hi and b._ffBdgW then
    return b._ffBdgW
  end
  if b._ffBdgTxt ~= txt then
    b._ffBdgTxt = txt
    b.label:SetText(txt)
  end
  if st and b._ffBdgSt ~= st then
    b._ffBdgSt = st
    paintColor(b.bg, st.fill)
    for _, e in ipairs(b.edges or {}) do paintColor(e, st.edge) end
    if st.text then b.label:SetTextColor(st.text[1], st.text[2], st.text[3]) end
  end
  b._ffBdgLo, b._ffBdgHi = lo, hi
  local sw = safeNum(try(b.label.GetStringWidth, b.label), #txt * 6)
  local w = max(lo, min(hi, ceil(sw + 12)))
  if b._ffBdgW ~= w then
    b._ffBdgW = w
    b:SetWidth(w)
  end
  return w
end

local function makeBorderedIcon(parent, size, defaultTex)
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
  f.tex:SetTexture(defaultTex or PS.DEFAULT_ICON)
  return f
end

-- ------------------------------------------- Pluggable 7-Profile FX Engine (0 Idle CPU) --
local function hideTex(t)
  if not t then return end
  t:SetAlpha(0)
  t:Hide()
  try(t.SetRotation, t, 0)
end

local FX_LIST_KEYS = { "wisps", "orbitSparks", "teslaSparks", "steamPuffs", "forgeSparks", "silkMotes", "rivetSparks", "emberMotes" }

local function hideFxPool(w)
  if not (w and w.fx) then return end
  local fx = w.fx
  hideTex(fx.underGlow)
  hideTex(fx.sanctumHalo)
  hideTex(fx.gearShimmer)
  hideTex(fx.forgeGlow)
  hideTex(fx.hammerFlash)
  hideTex(fx.threadSweep)
  hideTex(fx.burnishSweep)
  hideTex(fx.stitchPulse)
  hideTex(fx.furnaceGlow)
  hideTex(fx.goldFlare)
  for _, k in ipairs(FX_LIST_KEYS) do
    local list = fx[k]
    if type(list) == "table" then
      for _, sp in ipairs(list) do hideTex(sp) end
    end
  end
end

local function buildThemeFx(w, theme, baseLvl)
  local host = x.newFrame("Frame", nil, w.frame)
  host:SetAllPoints(w.frame)
  try(host.SetFrameLevel, host, baseLvl + 10)
  host:EnableMouse(false)
  w.fxHost = host

  local fx = {}
  local kind = theme.animStyle
  if kind == "alchemy" then
    -- Pulsing emerald-violet under-retort burner glow + 3 rising glowing potion vapor wisps above topper alembic
    fx.underGlow = makeAddTex(host, PS.GLOW_TEX, "OVERLAY", 3, 0.34, 0.96, 0.58)
    fx.underGlow:SetPoint("CENTER", w.signWrap, "BOTTOM", 0, 14)
    fx.underGlow:SetSize(164, 58)
    fx.wisps = {}
    for i = 1, 3 do
      local r, g, b = (i == 2) and 0.72 or 0.38, (i == 2) and 0.44 or 0.98, (i == 2) and 1.00 or 0.64
      local sp = makeAddTex(host, i == 2 and PS.TWINKLE_TEX or PS.GLOW_TEX, "OVERLAY", 5, r, g, b)
      sp:SetSize(24, 24)
      fx.wisps[i] = sp
    end
  elseif kind == "enchanting" then
    -- Glowing violet sanctum halo + 3 orbiting violet-gold arcane rune sparkles + topper crystal levitation
    fx.sanctumHalo = makeAddTex(host, PS.RING_TEX, "OVERLAY", 3, 0.74, 0.46, 1.00)
    fx.sanctumHalo:SetPoint("CENTER", w.signWrap, "CENTER", 0, 6)
    fx.sanctumHalo:SetSize(148, 148)
    fx.orbitSparks = {}
    for i = 1, 3 do
      local gold = (i == 2)
      local sp = makeAddTex(host, PS.TWINKLE_TEX, "OVERLAY", 6, gold and 1.00 or 0.80, gold and 0.88 or 0.52, gold and 0.44 or 1.00)
      sp:SetSize(18, 18)
      fx.orbitSparks[i] = sp
    end
  elseif kind == "engineering" then
    -- Rotating brass gear shimmer + flickering cyan-blue tesla spark bursts + rising steam puffs
    fx.gearShimmer = makeAddTex(host, PS.RING_TEX, "OVERLAY", 3, 0.98, 0.76, 0.30)
    fx.gearShimmer:SetPoint("CENTER", w.crestWrap, "CENTER", 0, 0)
    fx.gearShimmer:SetSize(76, 76)
    fx.teslaSparks = {}
    for i = 1, 3 do
      local sp = makeAddTex(host, PS.TWINKLE_TEX, "OVERLAY", 6, 0.32, 0.90, 1.00)
      sp:SetSize(20, 20)
      fx.teslaSparks[i] = sp
    end
    fx.steamPuffs = {}
    for i = 1, 2 do
      local sp = makeAddTex(host, PS.GLOW_TEX, "OVERLAY", 4, 0.88, 0.94, 0.98)
      sp:SetSize(28, 28)
      fx.steamPuffs[i] = sp
    end
  elseif kind == "blacksmithing" then
    -- Roaring molten-orange forge under-glow + rhythmic hammer-strike flash + showering golden-orange forge sparks
    fx.forgeGlow = makeAddTex(host, PS.GLOW_TEX, "OVERLAY", 3, 1.00, 0.46, 0.12)
    fx.forgeGlow:SetPoint("CENTER", w.signWrap, "BOTTOM", 0, 10)
    fx.forgeGlow:SetSize(192, 68)
    fx.hammerFlash = makeAddTex(host, PS.RING_TEX, "OVERLAY", 5, 1.00, 0.82, 0.34)
    fx.hammerFlash:SetPoint("CENTER", w.signWrap, "CENTER", 0, 4)
    fx.hammerFlash:SetSize(74, 74)
    fx.forgeSparks = {}
    for i = 1, 4 do
      local sp = makeAddTex(host, PS.TWINKLE_TEX, "OVERLAY", 6, 1.00, 0.72 + (i % 2) * 0.18, 0.22)
      sp:SetSize(16, 16)
      fx.forgeSparks[i] = sp
    end
  elseif kind == "tailoring" then
    -- Sweeping golden-silver needle/thread shimmer across hero recipe icon + drifting luminous silk motes
    fx.threadSweep = makeAddTex(host, PS.GLOW_TEX, "OVERLAY", 5, 1.00, 0.92, 0.72)
    fx.threadSweep:SetSize(52, 16)
    fx.silkMotes = {}
    for i = 1, 3 do
      local sp = makeAddTex(host, PS.TWINKLE_TEX, "OVERLAY", 6, 0.98, 0.88 + (i % 2) * 0.08, 0.76)
      sp:SetSize(16, 16)
      fx.silkMotes[i] = sp
    end
  elseif kind == "leatherworking" then
    -- Warm copper-amber burnish sweep + rhythmic awl-stitch pulse + brass rivet sparkles
    fx.burnishSweep = makeAddTex(host, PS.GLOW_TEX, "OVERLAY", 4, 0.96, 0.64, 0.28)
    fx.burnishSweep:SetSize(74, 24)
    fx.stitchPulse = makeAddTex(host, PS.RING_TEX, "OVERLAY", 5, 0.94, 0.74, 0.36)
    fx.stitchPulse:SetSize(56, 56)
    fx.rivetSparks = {}
    for i = 1, 3 do
      local sp = makeAddTex(host, PS.TWINKLE_TEX, "OVERLAY", 6, 1.00, 0.82, 0.40)
      sp:SetSize(16, 16)
      fx.rivetSparks[i] = sp
    end
  elseif kind == "smelting" then
    -- Blazing molten-gold furnace glow underneath crucible + rising ember motes + liquid-gold flare on smelt
    fx.furnaceGlow = makeAddTex(host, PS.GLOW_TEX, "OVERLAY", 3, 1.00, 0.60, 0.14)
    fx.furnaceGlow:SetPoint("CENTER", w.signWrap, "BOTTOM", 0, 12)
    fx.furnaceGlow:SetSize(188, 66)
    fx.emberMotes = {}
    for i = 1, 3 do
      local sp = makeAddTex(host, PS.TWINKLE_TEX, "OVERLAY", 6, 1.00, 0.76, 0.26)
      sp:SetSize(16, 16)
      fx.emberMotes[i] = sp
    end
    fx.goldFlare = makeAddTex(host, PS.GLOW_TEX, "OVERLAY", 5, 1.00, 0.86, 0.34)
    fx.goldFlare:SetPoint("CENTER", w.signWrap, "CENTER", 0, 0)
    fx.goldFlare:SetSize(140, 110)
  end
  w.fx = fx
end

local function stepThemeFx(w, phase, intensity, flareU)
  local fx = w.fx
  if not fx then return end
  local kind = w.theme.animStyle
  local pulse = 0.5 + 0.5 * sin(phase * 4.2)

  if kind == "alchemy" then
    if fx.underGlow then
      local mix = 0.5 + 0.5 * sin(phase * 2.6)
      fx.underGlow:SetVertexColor(0.28 + 0.44 * mix, 0.96 - 0.36 * mix, 0.56 + 0.40 * mix)
      fx.underGlow:SetSize(156 + 24 * pulse, 54 + 12 * pulse)
      fx.underGlow:SetAlpha(min(1.0, (0.38 + 0.42 * pulse) * intensity))
      fx.underGlow:Show()
    end
    for i, sp in ipairs(fx.wisps or {}) do
      local cyc = (phase * 0.75 + (i - 1) * 0.33) % 1.0
      local ox = (i - 2) * 34 + sin(phase * 3.1 + i * 2.0) * 10
      local oy = 6 + cyc * 46
      local a = sin(cyc * pi) * intensity * 0.92
      sp:ClearAllPoints()
      sp:SetPoint("CENTER", w.signWrap, "TOP", ox, oy)
      sp:SetSize(18 + 14 * cyc, 18 + 14 * cyc)
      sp:SetAlpha(max(0.08 * intensity, a))
      try(sp.SetRotation, sp, phase * 0.9 + i)
      sp:Show()
    end
  elseif kind == "enchanting" then
    if fx.sanctumHalo then
      fx.sanctumHalo:SetSize(136 + 22 * pulse, 136 + 22 * pulse)
      fx.sanctumHalo:SetAlpha(min(1.0, (0.34 + 0.46 * pulse) * intensity))
      try(fx.sanctumHalo.SetRotation, fx.sanctumHalo, phase * 0.85)
      fx.sanctumHalo:Show()
    end
    for i, sp in ipairs(fx.orbitSparks or {}) do
      local ang = phase * 2.4 + (i - 1) * (2 * pi / 3)
      local rad = 28 + 5 * sin(phase * 3.0 + i)
      local host = (i == 3 and w.heroIconHost) or w.crestWrap
      sp:ClearAllPoints()
      sp:SetPoint("CENTER", host, "CENTER", cos(ang) * rad, sin(ang) * rad)
      local tw = (0.48 + 0.46 * (0.5 + 0.5 * sin(phase * 5.0 + i * 1.7))) * intensity
      sp:SetSize(14 + 7 * tw, 14 + 7 * tw)
      sp:SetAlpha(min(1.0, tw))
      try(sp.SetRotation, sp, phase * 1.8 + i)
      sp:Show()
    end
  elseif kind == "engineering" then
    if fx.gearShimmer then
      fx.gearShimmer:SetAlpha(min(1.0, (0.42 + 0.38 * pulse) * intensity))
      try(fx.gearShimmer.SetRotation, fx.gearShimmer, phase * 2.2)
      fx.gearShimmer:Show()
    end
    for i, sp in ipairs(fx.teslaSparks or {}) do
      local flick = 0.35 + 0.65 * (0.5 + 0.5 * sin(phase * 14.0 + i * 2.3))
      local ox = (i - 2) * 32 + cos(phase * 9.0 + i) * 6
      local oy = sin(phase * 11.0 + i * 1.4) * 14
      local host = (i == 2 and w.heroIconHost) or w.signWrap
      sp:ClearAllPoints()
      sp:SetPoint("CENTER", host, "CENTER", ox, oy)
      sp:SetSize(16 + 10 * flick, 16 + 10 * flick)
      sp:SetAlpha(min(1.0, flick * intensity))
      try(sp.SetRotation, sp, phase * 3.2 + i)
      sp:Show()
    end
    for i, sp in ipairs(fx.steamPuffs or {}) do
      local cyc = (phase * 0.85 + (i - 1) * 0.5) % 1.0
      sp:ClearAllPoints()
      sp:SetPoint("CENTER", w.signWrap, "TOP", (i == 1 and -44 or 44) + sin(phase * 2.5 + i) * 6, 4 + cyc * 38)
      sp:SetSize(20 + 18 * cyc, 20 + 18 * cyc)
      sp:SetAlpha(max(0.10 * intensity, sin(cyc * pi) * 0.65 * intensity))
      sp:Show()
    end
  elseif kind == "blacksmithing" then
    if fx.forgeGlow then
      local roar = 0.5 + 0.5 * sin(phase * 5.2)
      fx.forgeGlow:SetSize(180 + 30 * roar, 62 + 16 * roar)
      fx.forgeGlow:SetAlpha(min(1.0, (0.46 + 0.44 * roar) * intensity))
      fx.forgeGlow:Show()
    end
    if fx.hammerFlash then
      local beat = (phase * 2.2) % 1.0
      local flash = flareU and (1 - flareU) or (beat < 0.28 and (1 - beat / 0.28) or 0)
      if flash > 0.04 then
        fx.hammerFlash:SetSize(56 + 44 * (1 - flash), 56 + 44 * (1 - flash))
        fx.hammerFlash:SetAlpha(min(1.0, 0.90 * flash * intensity))
        fx.hammerFlash:Show()
      else
        fx.hammerFlash:SetAlpha(0)
        fx.hammerFlash:Hide()
      end
    end
    for i, sp in ipairs(fx.forgeSparks or {}) do
      local cyc = (phase * 1.35 + (i - 1) * 0.25) % 1.0
      local dir = (i % 2 == 0) and 1 or -1
      local ox = dir * (16 + cyc * (42 + i * 6))
      local oy = 24 * sin(cyc * pi) - cyc * cyc * 34
      sp:ClearAllPoints()
      sp:SetPoint("CENTER", w.signWrap, "CENTER", ox, oy)
      sp:SetSize(14 + 6 * (1 - cyc), 14 + 6 * (1 - cyc))
      sp:SetAlpha(max(0.12 * intensity, (1 - cyc) * intensity))
      try(sp.SetRotation, sp, cyc * 3.0 * dir)
      sp:Show()
    end
  elseif kind == "tailoring" then
    if fx.threadSweep and w.heroIconHost then
      local u = (phase * 1.15) % 1.0
      local ox = -24 + 48 * u
      local oy = -14 + 28 * u
      fx.threadSweep:ClearAllPoints()
      fx.threadSweep:SetPoint("CENTER", w.heroIconHost, "CENTER", ox, oy)
      fx.threadSweep:SetAlpha(max(0.14 * intensity, sin(u * pi) * 0.88 * intensity))
      try(fx.threadSweep.SetRotation, fx.threadSweep, 0.55)
      fx.threadSweep:Show()
    end
    for i, sp in ipairs(fx.silkMotes or {}) do
      local cyc = (phase * 0.65 + (i - 1) * 0.33) % 1.0
      local ox = -36 + 72 * cyc
      local oy = sin(phase * 2.8 + i * 2.1) * 18
      sp:ClearAllPoints()
      sp:SetPoint("CENTER", w.heroBanner or w.frame, "CENTER", ox, oy)
      sp:SetSize(13 + 7 * sin(cyc * pi), 13 + 7 * sin(cyc * pi))
      sp:SetAlpha(max(0.10 * intensity, sin(cyc * pi) * 0.86 * intensity))
      try(sp.SetRotation, sp, phase * 1.2 + i)
      sp:Show()
    end
  elseif kind == "leatherworking" then
    if fx.burnishSweep and w.heroBanner then
      local u = (phase * 1.1) % 1.0
      fx.burnishSweep:ClearAllPoints()
      fx.burnishSweep:SetPoint("CENTER", w.heroBanner, "LEFT", 40 + u * 220, 0)
      fx.burnishSweep:SetAlpha(max(0.14 * intensity, sin(u * pi) * 0.78 * intensity))
      fx.burnishSweep:Show()
    end
    if fx.stitchPulse and w.heroIconHost then
      local stBeat = 0.5 + 0.5 * sin(phase * 5.6)
      fx.stitchPulse:ClearAllPoints()
      fx.stitchPulse:SetPoint("CENTER", w.heroIconHost, "CENTER", 0, 0)
      fx.stitchPulse:SetSize(46 + 18 * stBeat, 46 + 18 * stBeat)
      fx.stitchPulse:SetAlpha(min(1.0, (0.34 + 0.52 * stBeat) * intensity))
      fx.stitchPulse:Show()
    end
    for i, sp in ipairs(fx.rivetSparks or {}) do
      local tw = 0.35 + 0.65 * (0.5 + 0.5 * sin(phase * 4.8 + i * 2.2))
      local host = (i == 1 and w.crestWrap) or (i == 2 and w.heroIconHost) or w.dangleWrap
      sp:ClearAllPoints()
      sp:SetPoint("CENTER", host, "CENTER", (i - 2) * 14, 10)
      sp:SetSize(13 + 6 * tw, 13 + 6 * tw)
      sp:SetAlpha(min(1.0, tw * intensity))
      try(sp.SetRotation, sp, phase * 1.5 + i)
      sp:Show()
    end
  elseif kind == "smelting" then
    if fx.furnaceGlow then
      local blaze = 0.5 + 0.5 * sin(phase * 4.8)
      fx.furnaceGlow:SetSize(180 + 28 * blaze, 60 + 14 * blaze)
      fx.furnaceGlow:SetAlpha(min(1.0, (0.48 + 0.44 * blaze) * intensity))
      fx.furnaceGlow:Show()
    end
    for i, sp in ipairs(fx.emberMotes or {}) do
      local cyc = (phase * 0.9 + (i - 1) * 0.33) % 1.0
      local ox = (i - 2) * 38 + sin(phase * 3.8 + i * 1.9) * 12
      local oy = 4 + cyc * 48
      sp:ClearAllPoints()
      sp:SetPoint("CENTER", w.signWrap, "TOP", ox, oy)
      sp:SetSize(14 + 6 * (1 - cyc), 14 + 6 * (1 - cyc))
      sp:SetAlpha(max(0.12 * intensity, sin(cyc * pi) * 0.92 * intensity))
      try(sp.SetRotation, sp, phase * 1.6 + i)
      sp:Show()
    end
    if fx.goldFlare then
      if flareU then
        local a = (1 - flareU) ^ 1.3
        fx.goldFlare:SetSize(128 + 56 * flareU, 96 + 44 * flareU)
        fx.goldFlare:SetAlpha(min(1.0, 0.95 * a))
        fx.goldFlare:Show()
      else
        fx.goldFlare:SetAlpha(0)
        fx.goldFlare:Hide()
      end
    end
  end
end

local function signRestY(w)
  return (w and w.theme and safeNum(w.theme.signBaseY, nil)) or SIGN_BASE_Y
end

local function restoreSignRest(w)
  if w and w.signWrap and w.frame then
    w.signWrap:ClearAllPoints()
    w.signWrap:SetPoint("BOTTOM", w.frame, "TOP", SIGN_BASE_X, signRestY(w))
  end
  if w and w.signTex then try(w.signTex.SetRotation, w.signTex, 0) end
end

local function restoreDangleRest(w)
  if w and w.dangleWrap and w.frame then
    w.dangleWrap:ClearAllPoints()
    w.dangleWrap:SetPoint("TOP", w.frame, "TOPRIGHT", DANGLE_BASE_X, DANGLE_BASE_Y)
  end
  if w and w.dangleTex then try(w.dangleTex.SetRotation, w.dangleTex, 0) end
end

local function windowHasActiveAnim(w)
  if not (w and w.anim) then return false end
  local a = w.anim
  return (a.crafting ~= nil) or (a.themeFlare ~= nil) or (a.iconPop ~= nil)
    or (a.toast ~= nil) or (a.crestPulse ~= nil) or (a.signBounce ~= nil) or (a.dangleBounce ~= nil)
end

function PS.hasActiveAnim(key)
  local w = key and PS.windows[normKey(key)] or PS.window
  return windowHasActiveAnim(w)
end

local function stopAnimDriver(w)
  if w and w.animFrame then w.animFrame:SetScript("OnUpdate", nil) end
end

local function syncAnimDriver(w)
  if w and w.animFrame and w.frame and w.frame:IsShown() and windowHasActiveAnim(w) then
    if not w.animFrame:GetScript("OnUpdate") then
      w.animFrame:SetScript("OnUpdate", w.onAnimUpdate)
    end
  else
    stopAnimDriver(w)
  end
end

function PS.resetAnims(key)
  local w = key and PS.windows[normKey(key)] or PS.window
  if not w then return end
  local a = w.anim
  a.crafting, a.themeFlare, a.iconPop, a.toast, a.crestPulse, a.signBounce, a.dangleBounce = nil, nil, nil, nil, nil, nil, nil
  if w.heroIconWrap then try(w.heroIconWrap.SetScale, w.heroIconWrap, 1.0) end
  if w.crestInner then try(w.crestInner.SetScale, w.crestInner, 1.0) end
  hideTex(w.crestGlow)
  hideTex(w.progressGlow)
  hideTex(w.burstGlow)
  hideTex(w.burstRing)
  hideTex(w.burstTwinkle)
  hideFxPool(w)
  if w.craftToastWrap then w.craftToastWrap:SetAlpha(0); w.craftToastWrap:Hide() end
  restoreSignRest(w)
  restoreDangleRest(w)
  stopAnimDriver(w)
end

local function updateTrackMatsBtn(w, show)
  if not (w and w.trackMatsBtn) then return end
  if not show then
    if w.trackMatsBtn:IsShown() then w.trackMatsBtn:Hide() end
    if w.progressTrack and not w.progressTrack:IsShown() then w.progressTrack:Show() end
    return
  end
  local st = w.theme.style
  local r = w.selectedRecipe
  local tracked = isRecipeMatsTracked(r)
  w.trackMatsBtn._tracked = tracked
  local btnStyle = tracked and (st.btnTracked or st.btnEmerald) or st.btnBronze
  w.trackMatsBtn._styleOn = btnStyle
  if w.trackMatsBtn.labelText then
    ns.btnSkin.setTextIf(w.trackMatsBtn.labelText, tracked and "Tracking Mats (click to clear)" or "Track Missing Mats")
  end
  setBtnEnabled(w.trackMatsBtn, true, st.btnDisabled)
  if w.progressTrack and w.progressTrack:IsShown() then w.progressTrack:Hide() end
  if not w.trackMatsBtn:IsShown() then w.trackMatsBtn:Show() end
end

local function updateProgressIdle(w)
  if not (w and w.progressFill and w.progressText) then return end
  if w.anim and w.anim.crafting then
    updateTrackMatsBtn(w, false)
    return
  end
  local st = w.theme.style
  local live = (PS.session.open and PS.session.key == w.theme.key)
  local r = w.selectedRecipe
  local skinned = w.progressTrack and w.progressTrack._ffBarSkin and ns.btnSkin
  if w.batch and w.batch.active and ns.btnSkin and ns.btnSkin.formatBatchProgress then
    local btxt = ns.btnSkin.formatBatchProgress(w.batch, w.batch.castDur or 2.0, "Crafting")
    if btxt then
      updateTrackMatsBtn(w, false)
      ns.btnSkin.setTextIf(w.progressText, btxt)
      ns.btnSkin.setColorIf(w.progressText, 0.96, 1.00, 0.90)
      return
    end
  end
  local dead = ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()
  local hasRecipes = #(w.allRecipes or {}) > 0
  if not live and not hasRecipes then
    updateTrackMatsBtn(w, false)
    if skinned then ns.btnSkin.setBarProgress(w.progressTrack, 0, { hide = true }) else w.progressFill:Hide() end
    ns.btnSkin.setTextIf(w.progressText, dead and "Cannot craft while dead" or ("Open " .. w.theme.spell .. " to browse your recipes"))
    ns.btnSkin.setColorIf(w.progressText, st.softSilver[1], st.softSilver[2], st.softSilver[3])
  elseif not r then
    updateTrackMatsBtn(w, false)
    if skinned then ns.btnSkin.setBarProgress(w.progressTrack, 0, { hide = true }) else w.progressFill:Hide() end
    ns.btnSkin.setTextIf(w.progressText, "No matching " .. w.theme.spell .. " recipes")
    ns.btnSkin.setColorIf(w.progressText, st.softSilver[1], st.softSilver[2], st.softSilver[3])
  elseif dead or not live then
    if r.numAvailable <= 0 and w.trackMatsBtn and ns.ff and type(ns.ff.trackMats) == "function" and type(r.reagents) == "table" and #r.reagents > 0 then
      if skinned then ns.btnSkin.setBarProgress(w.progressTrack, 0, { hide = true }) else w.progressFill:Hide() end
      updateTrackMatsBtn(w, true)
    else
      updateTrackMatsBtn(w, false)
      if skinned then ns.btnSkin.setBarProgress(w.progressTrack, 0, { hide = true }) else w.progressFill:Hide() end
      local msg = dead
        and (r.numAvailable > 0 and ("Dead - " .. r.numAvailable .. " craftable once alive") or "Missing reagents in bags")
        or ("Open " .. w.theme.spell .. " to craft")
      ns.btnSkin.setTextIf(w.progressText, msg)
      ns.btnSkin.setColorIf(w.progressText, st.softSilver[1], st.softSilver[2], st.softSilver[3])
    end
  elseif (function() local tl = ensureRecipeTools(r, live); return tl and tl.allMet == false end)() then
    updateTrackMatsBtn(w, false)
    if skinned then ns.btnSkin.setBarProgress(w.progressTrack, 0, { hide = true }) else w.progressFill:Hide() end
    ns.btnSkin.setTextIf(w.progressText, "Needs " .. ns.btnSkin.missingTools(r.tools))
    ns.btnSkin.setColorIf(w.progressText, 1.00, 0.72, 0.44)
  elseif r.numAvailable > 0 then
    updateTrackMatsBtn(w, false)
    if skinned then
      ns.btnSkin.setBarProgress(w.progressTrack, 1.0, { trackW = w.progressTrackW, alpha = 0.28 })
    else
      w.progressFill:SetWidth(max(2, (w.progressTrackW or 320) - 2))
      w.progressFill:SetAlpha(0.28)
      w.progressFill:Show()
    end
    ns.btnSkin.setTextIf(w.progressText, "Ready - " .. r.numAvailable .. " craftable")
    ns.btnSkin.setColorIf(w.progressText, st.emeraldText[1], st.emeraldText[2], st.emeraldText[3])
  elseif w.trackMatsBtn and ns.ff and type(ns.ff.trackMats) == "function" and type(r.reagents) == "table" and #r.reagents > 0 then
    if skinned then ns.btnSkin.setBarProgress(w.progressTrack, 0, { hide = true }) else w.progressFill:Hide() end
    updateTrackMatsBtn(w, true)
  else
    updateTrackMatsBtn(w, false)
    if skinned then ns.btnSkin.setBarProgress(w.progressTrack, 0, { hide = true }) else w.progressFill:Hide() end
    ns.btnSkin.setTextIf(w.progressText, "Missing reagents in bags")
    ns.btnSkin.setColorIf(w.progressText, st.coralText[1], st.coralText[2], st.coralText[3])
  end
end

function PS.startCraftAnim(recipe, dur, key)
  local w = key and PS.windows[normKey(key)] or PS.window
  if not (w and w.frame and w.frame:IsShown()) then return end
  updateTrackMatsBtn(w, false)
  local rName = type(recipe) == "table" and recipe.name or safeStr(recipe)
  if rName == "" then rName = (w.selectedRecipe and w.selectedRecipe.name) or w.theme.spell end
  w.anim.crafting = {
    name = rName,
    dur = max(0.35, safeNum(dur, 1.8)),
    elapsed = 0,
    phase = 0,
  }
  if w.progressText then
    local btxt = (w.batch and w.batch.active and ns.btnSkin and ns.btnSkin.formatBatchProgress)
      and ns.btnSkin.formatBatchProgress(w.batch, w.anim.crafting.dur, "Crafting") or nil
    if btxt then
      w._lastBatchText = btxt
      ns.btnSkin.setTextIf(w.progressText, btxt)
    else
      ns.btnSkin.setTextIf(w.progressText, (w.theme.verb:gsub("e$", "") .. "ing") .. ": " .. rName .. "...")
    end
    ns.btnSkin.setColorIf(w.progressText, 0.96, 1.00, 0.90)
  end
  syncAnimDriver(w)
end

function PS.stopCraftAnim(key)
  local w = key and PS.windows[normKey(key)] or PS.window
  if not w then return end
  w.anim.crafting = nil
  hideTex(w.progressGlow)
  if not w.anim.themeFlare then hideFxPool(w) end
  if not w.anim.crestPulse then hideTex(w.crestGlow) end
  if not w.anim.signBounce then restoreSignRest(w) end
  if not w.anim.dangleBounce then restoreDangleRest(w) end
  updateProgressIdle(w)
  syncAnimDriver(w)
end

function PS.playCraftedAnim(name, quality, key)
  local w = key and PS.windows[normKey(key)] or PS.window
  if not (w and w.frame and w.frame:IsShown()) then return end
  local a = w.anim
  local itemName = safeStr(name)
  if itemName == "" then itemName = (w.selectedRecipe and w.selectedRecipe.name) or w.theme.spell end
  local q = safeNum(quality, (w.selectedRecipe and w.selectedRecipe.quality) or 1)

  a.themeFlare = { t = 0, dur = 0.55, phase = 0.4 }
  a.iconPop = { t = 0, popDur = 0.35, burstDur = 0.48 }
  a.crestPulse = { t = 0, dur = 0.50 }
  a.signBounce = { t = 0, dur = 0.48 }
  a.dangleBounce = { t = 0, dur = 0.48 }

  if w.craftToastWrap and w.craftToast then
    local label = "+1 " .. itemName
    local tc = TOAST_RGB[q] or TOAST_RGB[1]
    if w.craftToastWrap._ffPlaqueSkin and ns.btnSkin then
      ns.btnSkin.setPlaqueText(w.craftToastWrap, label, {
        fill = w.theme.style.trayFill,
        edge = { tc[1], tc[2], tc[3], 0.96 },
        text = tc,
      }, { padX = 28, minW = 148, maxW = 310 })
    else
      w.craftToast:SetText(label)
      w.craftToast:SetTextColor(tc[1], tc[2], tc[3])
      w.craftToastWrap:SetWidth(max(138, min(300, #label * 7 + 28)))
    end
    w.craftToastWrap:ClearAllPoints()
    w.craftToastWrap:SetPoint("BOTTOM", w.reagentBox, "BOTTOM", 0, 6)
    w.craftToastWrap:SetAlpha(0)
    w.craftToastWrap:Hide()
    a.toast = { t = 0, dur = 1.40, baseY = 4 }
  end
  syncAnimDriver(w)
end

local function stepWindowAnim(w, dt)
  dt = max(0, safeNum(dt, 0))
  if not (w and w.frame) then return end
  local a = w.anim
  local st = w.theme.style

  -- 1. Active crafting state: progress fill/sweep, crest glow, topper bob, dangle sway, theme FX
  if a.crafting then
    local cs = a.crafting
    cs.elapsed = cs.elapsed + dt
    cs.phase = cs.phase + dt
    local frac = min(1.0, cs.elapsed / max(0.1, cs.dur))
    local breathe = 0.5 - 0.5 * cos(cs.phase * (2 * pi / 1.4))
    if w.batch and w.batch.active and ns.btnSkin and ns.btnSkin.formatBatchProgress then
      local rem = max(0, cs.dur - cs.elapsed)
      local btxt = ns.btnSkin.formatBatchProgress(w.batch, rem, "Crafting")
      if btxt and btxt ~= w._lastBatchText then
        w._lastBatchText = btxt
        if w.progressText then ns.btnSkin.setTextIf(w.progressText, btxt) end
      end
    end

    if w.progressTrack and w.progressTrack._ffBarSkin and ns.btnSkin then
      ns.btnSkin.setBarProgress(w.progressTrack, frac, { trackW = w.progressTrackW, alpha = 0.96 })
    elseif w.progressFill and w.progressTrack then
      local maxW = max(1, (w.progressTrackW or 320) - 2)
      w.progressFill:SetWidth(max(2, floor(maxW * frac + 0.5)))
      w.progressFill:SetAlpha(0.95)
      w.progressFill:Show()
    end
    if w.progressGlow and w.progressTrack then
      local sweepX = 20 + ((w.progressTrackW or 320) - 40) * frac
      w.progressGlow:ClearAllPoints()
      w.progressGlow:SetPoint("CENTER", w.progressTrack, "LEFT", sweepX, 0)
      w.progressGlow:SetAlpha(0.10 + 0.12 * breathe)
      w.progressGlow:Show()
    end

    if w.crestGlow and not a.crestPulse then
      local gc = st.glowRgb or BASE_STYLE.glowRgb
      w.crestGlow:SetVertexColor(gc[1], gc[2], gc[3])
      w.crestGlow:SetAlpha(0.30 + 0.46 * breathe)
      w.crestGlow:Show()
    end

    stepThemeFx(w, cs.phase, 1.0, nil)

    if not a.dangleBounce and w.dangleWrap then
      local sway = sin(cs.phase * 3.2)
      w.dangleWrap:ClearAllPoints()
      w.dangleWrap:SetPoint("TOP", w.frame, "TOPRIGHT", DANGLE_BASE_X + 3.2 * sway, DANGLE_BASE_Y)
      if w.dangleTex then try(w.dangleTex.SetRotation, w.dangleTex, 0.055 * sway) end
    end
    if not a.signBounce and w.signWrap then
      local isLev = (w.theme.animStyle == "enchanting")
      local amp = isLev and 4.4 or 2.2
      local bob = sin(cs.phase * (isLev and 2.2 or 2.6))
      w.signWrap:ClearAllPoints()
      w.signWrap:SetPoint("BOTTOM", w.frame, "TOP", SIGN_BASE_X, signRestY(w) + amp * bob)
      if w.signTex then try(w.signTex.SetRotation, w.signTex, (isLev and 0.025 or 0.018) * bob) end
    end
  elseif a.themeFlare then
    -- Completion flare for themed FX (e.g. liquid-gold smelt flare, hammer strike, vapor puff)
    local fl = a.themeFlare
    fl.t = fl.t + dt
    fl.phase = fl.phase + dt * 1.8
    if fl.t < fl.dur then
      local u = fl.t / fl.dur
      stepThemeFx(w, fl.phase, (1 - u) ^ 1.2, u)
    else
      hideFxPool(w)
      a.themeFlare = nil
    end
  end

  -- 2. Recipe icon spring pop (1.28x -> 1.0x over 0.35s) + radial burst (0.48s)
  if a.iconPop then
    local ip = a.iconPop
    ip.t = ip.t + dt
    if ip.t < ip.popDur then
      local u = ip.t / ip.popDur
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

    if ip.t < ip.burstDur then
      local u = ip.t / ip.burstDur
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
      hideTex(w.burstGlow)
      hideTex(w.burstRing)
      hideTex(w.burstTwinkle)
    end

    if ip.t >= ip.popDur and ip.t >= ip.burstDur then
      if w.heroIconWrap then try(w.heroIconWrap.SetScale, w.heroIconWrap, 1.0) end
      hideTex(w.burstGlow)
      hideTex(w.burstRing)
      hideTex(w.burstTwinkle)
      a.iconPop = nil
    end
  end

  -- 3. Rising "+1 <Item Name>" floating toast (~20px rise over 1.4s)
  if a.toast then
    local ts = a.toast
    ts.t = ts.t + dt
    if ts.t < ts.dur and w.craftToastWrap then
      local u = ts.t / ts.dur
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
      w.craftToastWrap:SetPoint("BOTTOM", w.reagentBox, "BOTTOM", 0, ts.baseY + dy)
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

  -- 4. Crest medallion pulse (1.0 -> 1.14 -> 1.0 over 0.50s)
  if a.crestPulse then
    local cp = a.crestPulse
    cp.t = cp.t + dt
    if cp.t < cp.dur and w.crestInner then
      local u = cp.t / cp.dur
      local s = sin(u * pi)
      try(w.crestInner.SetScale, w.crestInner, 1.0 + 0.14 * s)
      if w.crestGlow then
        w.crestGlow:SetVertexColor(1.00, 0.90, 0.54)
        w.crestGlow:SetAlpha(0.76 * s)
        w.crestGlow:Show()
      end
    else
      if w.crestInner then try(w.crestInner.SetScale, w.crestInner, 1.0) end
      if not a.crafting then hideTex(w.crestGlow) end
      a.crestPulse = nil
    end
  end

  -- 5. Topper Sign damped bounce (0.48s)
  if a.signBounce then
    local sb = a.signBounce
    sb.t = sb.t + dt
    if sb.t < sb.dur and w.signWrap then
      local u = sb.t / sb.dur
      local decay = exp(-4.8 * u) * (1 - u)
      local dx = 2.2 * sin(u * pi * 2.0) * decay
      local dy = 5.8 * sin(u * pi * 2.5) * decay
      local rot = 0.055 * sin(u * pi * 2.5) * decay
      w.signWrap:ClearAllPoints()
      w.signWrap:SetPoint("BOTTOM", w.frame, "TOP", SIGN_BASE_X + dx, signRestY(w) + dy)
      if w.signTex then try(w.signTex.SetRotation, w.signTex, rot) end
    else
      restoreSignRest(w)
      a.signBounce = nil
    end
  end

  -- 6. Right-hanging Dangle damped bounce (0.48s)
  if a.dangleBounce then
    local db = a.dangleBounce
    db.t = db.t + dt
    if db.t < db.dur and w.dangleWrap then
      local u = db.t / db.dur
      local decay = exp(-4.2 * u) * (1 - u)
      local dx = 4.6 * sin(u * pi * 3.0) * decay
      local dy = -3.4 * sin(u * pi * 2.5) * decay
      local rot = 0.088 * sin(u * pi * 3.0) * decay
      w.dangleWrap:ClearAllPoints()
      w.dangleWrap:SetPoint("TOP", w.frame, "TOPRIGHT", DANGLE_BASE_X + dx, DANGLE_BASE_Y + dy)
      if w.dangleTex then try(w.dangleTex.SetRotation, w.dangleTex, rot) end
    else
      restoreDangleRest(w)
      a.dangleBounce = nil
    end
  end

  syncAnimDriver(w)
end

function PS.stepAnim(dt, key)
  local w = key and PS.windows[normKey(key)] or PS.window
  if w then stepWindowAnim(w, dt) end
end

-- ---------------------------------------------------------- Craft Execution --
function PS.isBatchRecipe(w, recipe)
  if type(recipe) == "table" then
    local spec = recipe.targetSpec or PS.targetSpec(recipe, w and w.theme and w.theme.key)
    if spec and spec.mode == "enchant" then return false end
  end
  if not (w and w.theme and w.theme.singleCraft) then return true end
  if type(recipe) ~= "table" then return false end
  if recipe.itemID then return true end
  if type(recipe.itemLink) == "string" and recipe.itemLink:find("item:", 1, true) then return true end
  local low = string.lower(safeStr(recipe.name))
  if low ~= "" and not low:find("^enchant ", 1) then return true end
  return false
end

function PS.craft(recipe, count, key, confirmed)
  local w = key and PS.windows[normKey(key)] or PS.window
  recipe = recipe or (w and w.selectedRecipe)
  if not recipe then return false end
  local profKey = normKey(key) or (w and w.theme and w.theme.key) or normKey(recipe.profKey)
  if not (PS.session.open and PS.session.key == profKey) then return false end
  if ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead() then return false end
  local spec = recipe.targetSpec or PS.targetSpec(recipe, profKey)
  local batch = PS.isBatchRecipe(w, recipe)
  local n = batch and max(1, floor(safeNum(count, 1))) or 1
  if batch and recipe.numAvailable and recipe.numAvailable > 0 then
    n = min(n, recipe.numAvailable)
  end
  if w then
    w.lastCraftRecipe = recipe
    if batch and n > 1 then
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
  if recipe.api == "craft" and type(DoCraft) == "function" and recipe.index then
    if type(SelectCraft) == "function" then try(SelectCraft, recipe.index) end
    if batch and n > 1 then try(DoCraft, recipe.index, n) else try(DoCraft, recipe.index) end
    if w and spec and spec.mode == "enchant" then
      TGT.syncApply(w)
      if ns.btnSkin and ns.btnSkin.syncSecureOverlays then ns.btnSkin.syncSecureOverlays(w.frame) end
    end
    return true
  elseif recipe.api == "modern" and type(C_TradeSkillUI) == "table" and recipe.recipeID then
    if spec and spec.mode == "enchant" then
      local target = (w and w.selectedRecipe == recipe and w.selectedTarget) or nil
      local loc = target and target.itemLocation or nil
      if loc then
        if not confirmed and spec.modernOp ~= "salvage" and not target.isVellum then
          local existing = TGT.liveEnchantText(target)
          if existing and ui and type(ui.confirm) == "function" then
            local msg
            if existing ~= "Enchanted" then
              msg = string.format("Replace \"%s\" on %s with %s?", existing, target.name or "this item", recipe.name or "this enchant")
            else
              msg = string.format("Replace the existing enchant on %s with %s?", target.name or "this item", recipe.name or "this enchant")
            end
            ui.confirm(msg, function()
              PS.craft(recipe, count, key, true)
            end)
            return false
          end
        end
        if spec.modernOp == "salvage" and type(C_TradeSkillUI.CraftSalvage) == "function" then
          try(C_TradeSkillUI.CraftSalvage, recipe.recipeID, 1, loc)
          return true
        elseif type(C_TradeSkillUI.CraftEnchant) == "function" then
          try(C_TradeSkillUI.CraftEnchant, recipe.recipeID, 1, {}, loc)
          return true
        end
      end
    end
    if type(C_TradeSkillUI.CraftRecipe) == "function" then
      try(C_TradeSkillUI.CraftRecipe, recipe.recipeID, n)
      return true
    end
  elseif type(DoTradeSkill) == "function" and recipe.index then
    if type(SelectTradeSkill) == "function" then try(SelectTradeSkill, recipe.index) end
    try(DoTradeSkill, recipe.index, n)
    if w and spec and spec.mode == "enchant" then
      TGT.syncApply(w)
      if ns.btnSkin and ns.btnSkin.syncSecureOverlays then ns.btnSkin.syncSecureOverlays(w.frame) end
    end
    return true
  end
  return false
end

-- ------------------------------------------ Target Item Picker UI Helpers --
function TGT.recipeKey(r)
  if type(r) ~= "table" then return nil end
  return (r.name or "") .. ":" .. tostring(r.recipeID or r.index or "")
end

function TGT.showTargetTooltip(owner, target, hint, isEnchantMode)
  if not GameTooltip then return end
  try(GameTooltip.SetOwner, GameTooltip, owner, "ANCHOR_RIGHT")
  if type(target) == "table" and target.isNone then
    try(GameTooltip.SetText, GameTooltip, "None (Cursor / Trade)", 1.00, 0.92, 0.72)
    try(GameTooltip.AddLine, GameTooltip, "Arms your enchant cursor so you can click an item in a Trade window, your Character Panel, or bags.", 0.90, 0.88, 0.80, true)
    if hint then try(GameTooltip.AddLine, GameTooltip, hint, 0.78, 0.90, 0.78, true) end
  elseif type(target) == "table" then
    if target.source == "equipped" and target.slot and GameTooltip.SetInventoryItem then
      try(GameTooltip.SetInventoryItem, GameTooltip, "player", target.slot)
    elseif target.source == "bag" and target.bag ~= nil and target.bagSlot ~= nil and GameTooltip.SetBagItem then
      try(GameTooltip.SetBagItem, GameTooltip, target.bag, target.bagSlot)
    elseif target.itemID and GameTooltip.SetItemByID then
      try(GameTooltip.SetItemByID, GameTooltip, target.itemID)
    else
      local r, g, b = TGT.qualityRGB(target.quality)
      try(GameTooltip.SetText, GameTooltip, target.name or "Item", r, g, b)
    end
    local tag = target.source == "equipped" and ("Worn - " .. (target.slotLabel or "Equipped")) or ("In Bags - " .. (target.slotLabel or "Bag"))
    try(GameTooltip.AddLine, GameTooltip, tag, 0.86, 0.82, 0.68)
    if isEnchantMode and not target.isVellum then
      local existing = TGT.liveEnchantText(target)
      if existing then
        local eLabel = (existing ~= "Enchanted") and ("Currently enchanted: " .. existing) or "Already enchanted"
        try(GameTooltip.AddLine, GameTooltip, eLabel .. " (will confirm before replacing).", 1.00, 0.76, 0.34, true)
      end
    end
    if hint then try(GameTooltip.AddLine, GameTooltip, hint, 0.78, 0.90, 0.78, true) end
  elseif isEnchantMode then
    try(GameTooltip.SetText, GameTooltip, "None (Cursor / Trade)", 1.00, 0.92, 0.72)
    try(GameTooltip.AddLine, GameTooltip, "Clicking Enchant arms your cursor for the Trade window, Character Panel, or bags.", 0.90, 0.88, 0.80, true)
    if hint then try(GameTooltip.AddLine, GameTooltip, hint, 0.78, 0.90, 0.78, true) end
  else
    try(GameTooltip.SetText, GameTooltip, "No eligible item found", 1.00, 0.82, 0.48)
    if hint then try(GameTooltip.AddLine, GameTooltip, hint, 0.90, 0.86, 0.78, true) end
  end
  try(GameTooltip.Show, GameTooltip)
end

function TGT.closeMenu(w)
  if not w then return end
  if w.targetMenu and w.targetMenu:IsShown() then w.targetMenu:Hide() end
  if w.targetCatcher and w.targetCatcher:IsShown() then w.targetCatcher:Hide() end
end

function TGT.renderButton(w)
  if not (w and w.targetBtn) then return end
  local t = w.selectedTarget
  local st = w.theme.style
  if t then
    setTexIfChanged(w.targetIcon, t.icon or PS.DEFAULT_ICON)
    if w.targetIcon and not w.targetIcon:IsShown() then w.targetIcon:Show() end
    local r, g, b = TGT.qualityRGB(t.quality)
    ns.btnSkin.setTextIf(w.targetName, t.name or "Item")
    ns.btnSkin.setColorIf(w.targetName, r, g, b)
    local tagText = t.source == "equipped" and "[Worn]" or (t.isVellum and "[Vellum]" or "[Bag]")
    ns.btnSkin.setTextIf(w.targetTag, tagText)
    if t.source == "equipped" then
      ns.btnSkin.setColorIf(w.targetTag, st.emeraldText[1], st.emeraldText[2], st.emeraldText[3])
    else
      ns.btnSkin.setColorIf(w.targetTag, st.goldTitle[1], st.goldTitle[2], st.goldTitle[3])
    end
  elseif w.targetSpec and w.targetSpec.mode == "enchant" then
    setTexIfChanged(w.targetIcon, PS.DEFAULT_ICON)
    if w.targetIcon and w.targetIcon:IsShown() then w.targetIcon:Hide() end
    ns.btnSkin.setTextIf(w.targetName, "None (Cursor / Trade)")
    ns.btnSkin.setColorIf(w.targetName, st.ivory[1], st.ivory[2], st.ivory[3])
    ns.btnSkin.setTextIf(w.targetTag, "[Cursor]")
    ns.btnSkin.setColorIf(w.targetTag, st.mutedDim[1], st.mutedDim[2], st.mutedDim[3])
  else
    setTexIfChanged(w.targetIcon, PS.DEFAULT_ICON)
    if w.targetIcon and w.targetIcon:IsShown() then w.targetIcon:Hide() end
    local specLbl = (w.targetSpec and w.targetSpec.label) or "item"
    ns.btnSkin.setTextIf(w.targetName, "No eligible " .. specLbl)
    ns.btnSkin.setColorIf(w.targetName, st.mutedDim[1], st.mutedDim[2], st.mutedDim[3])
    ns.btnSkin.setTextIf(w.targetTag, "")
  end
end

function TGT.syncApply(w, freshCache)
  if not (w and w.targetApplyBtn and w.targetBtn) then return end
  local sel = w.selectedRecipe
  local spec = w.targetSpec
  local st = w.theme.style
  local t = w.selectedTarget
  local showApply = false
  local canApply = false
  local macro = ""
  local btnText = "Apply"

  if sel and spec and spec.mode == "apply" then
    showApply = true
    local bagCount = 0
    if sel.itemID then
      bagCount = getItemCountCached(sel.itemID, freshCache)
    elseif safeStr(sel.name) ~= "" then
      bagCount = getItemCount(sel.name)
    end
    w._targetBagCount = bagCount
    w._targetApplyMode = "apply"
    btnText = "Apply (" .. tostring(bagCount) .. ")"
    if bagCount > 0 and t then
      local itemRef = sel.itemID and ("item:" .. tostring(sel.itemID)) or safeStr(sel.name)
      local useTarget = (t.source == "equipped" and t.slot) and ("/use " .. tostring(t.slot))
        or ((t.source == "bag" and t.bag ~= nil and t.bagSlot ~= nil) and ("/use " .. tostring(t.bag) .. " " .. tostring(t.bagSlot)) or "")
      if itemRef ~= "" and useTarget ~= "" then
        macro = "/use " .. itemRef .. "\n" .. useTarget
        canApply = not inCombat()
      end
    end
  elseif sel and spec and spec.mode == "enchant" and (sel.api == "craft" or sel.api == "classic") and TGT.isTargeting() and t then
    local useTarget = (t.source == "equipped" and t.slot) and ("/use " .. tostring(t.slot))
      or ((t.source == "bag" and t.bag ~= nil and t.bagSlot ~= nil) and ("/use " .. tostring(t.bag) .. " " .. tostring(t.bagSlot)) or "")
    if useTarget ~= "" then
      showApply = true
      w._targetBagCount = 0
      w._targetApplyMode = "classic_enchant"
      btnText = "Apply"
      macro = useTarget
      canApply = not inCombat()
    end
  else
    w._targetBagCount = 0
    w._targetApplyMode = nil
  end

  w._targetApplyEnabled = canApply
  if w.targetApplyBtn.labelText then ns.btnSkin.setTextIf(w.targetApplyBtn.labelText, btnText) end
  if showApply then
    if type(w.targetApplyBtn.SetAttribute) == "function" and (w.targetApplyBtn._ffAttrType ~= (canApply and "macro" or nil) or w.targetApplyBtn._ffAttrMacro ~= (canApply and macro or "")) then
      w.targetApplyBtn._ffAttrType, w.targetApplyBtn._ffAttrMacro = canApply and "macro" or nil, canApply and macro or ""
      w.targetApplyBtn:SetAttribute("type", canApply and "macro" or nil)
      w.targetApplyBtn:SetAttribute("macrotext", canApply and macro or "")
    end
    setBtnEnabled(w.targetApplyBtn, canApply, st.btnDisabled)
    if not w.targetApplyBtn:IsShown() then w.targetApplyBtn:Show() end
    ns.btnSkin.setWidthIf(w.targetBtn, max(120, (w.fullBtnW or 332) - TGT.LABEL_W - TGT.APPLY_W - 6))
  else
    if type(w.targetApplyBtn.SetAttribute) == "function" and (w.targetApplyBtn._ffAttrType ~= nil or w.targetApplyBtn._ffAttrMacro ~= "") then
      w.targetApplyBtn._ffAttrType, w.targetApplyBtn._ffAttrMacro = nil, ""
      w.targetApplyBtn:SetAttribute("type", nil)
      w.targetApplyBtn:SetAttribute("macrotext", "")
    end
    if w.targetApplyBtn:IsShown() then w.targetApplyBtn:Hide() end
    ns.btnSkin.setWidthIf(w.targetBtn, max(160, (w.fullBtnW or 332) - TGT.LABEL_W))
  end
end

function TGT.openMenu(w)
  if not (w and w.targetBtn) then return end
  if not w.targetMenu and TGT.ensureMenu then TGT.ensureMenu(w) end
  if not w.targetMenu then return end
  local st = w.theme.style
  local isEnchant = w.targetSpec and w.targetSpec.mode == "enchant"
  local rawList = w.eligibleTargets or {}
  local list = {}
  if isEnchant then
    list[1] = { isNone = true, key = "__none__", name = "None (Cursor / Trade)" }
  end
  for _, item in ipairs(rawList) do
    if #list >= TGT.MAX_MENU_ROWS then break end
    list[#list + 1] = item
  end
  local count = min(TGT.MAX_MENU_ROWS, #list)
  local menuW = max(250, floor(safeNum(try(w.targetBtn.GetWidth, w.targetBtn), 250) + 0.5))
  local menuH = (count > 0) and (count * TGT.ROW_H + 8) or 32
  w.targetMenu:SetSize(menuW, menuH)
  w.targetMenu:ClearAllPoints()
  w.targetMenu:SetPoint("TOPLEFT", w.targetBtn, "BOTTOMLEFT", 0, -3)

  if count == 0 then
    for i = 1, TGT.MAX_MENU_ROWS do w.targetMenuRows[i]:Hide() end
    local specLbl = (w.targetSpec and w.targetSpec.label) or "gear"
    w.targetMenuEmpty:SetText("No eligible " .. specLbl .. " worn or in bags.")
    w.targetMenuEmpty:Show()
  else
    w.targetMenuEmpty:Hide()
    local curKey = w.selectedTarget and w.selectedTarget.key or nil
    for i = 1, TGT.MAX_MENU_ROWS do
      local row = w.targetMenuRows[i]
      local t = list[i]
      if t then
        row.target = t
        row:SetWidth(menuW - 8)
        if row.bg then ui.paint(row.bg, (i % 2 == 1) and st.rowOdd or st.rowEven) end
        if row.pickFill then
          local picked = (t.isNone and not curKey) or (curKey and t.key == curKey)
          if picked then row.pickFill:Show() else row.pickFill:Hide() end
        end
        if t.isNone then
          if row.icon then row.icon:Hide() end
          row.name:SetText(t.name)
          row.name:SetTextColor(st.ivory[1], st.ivory[2], st.ivory[3])
          row.tag:SetText("[Cursor]")
          row.tag:SetTextColor(st.mutedDim[1], st.mutedDim[2], st.mutedDim[3])
        else
          if row.icon then row.icon:Show() end
          setTexIfChanged(row.icon, t.icon or PS.DEFAULT_ICON)
          local r, g, b = TGT.qualityRGB(t.quality)
          row.name:SetText(t.name or "Item")
          row.name:SetTextColor(r, g, b)
          local tag = t.source == "equipped" and ("[Worn] " .. (t.slotLabel or "")) or (t.isVellum and "[Vellum]" or ("[Bag] " .. (t.slotLabel or "")))
          row.tag:SetText(tag)
          if t.source == "equipped" then
            row.tag:SetTextColor(st.emeraldText[1], st.emeraldText[2], st.emeraldText[3])
          else
            row.tag:SetTextColor(st.goldTitle[1], st.goldTitle[2], st.goldTitle[3])
          end
        end
        row:Show()
      else
        row.target = nil
        row:Hide()
      end
    end
  end
  if w.targetCatcher then w.targetCatcher:Show() end
  w.targetMenu:Show()
end

function TGT.toggleMenu(w)
  if not w then return end
  if w.targetMenu and w.targetMenu:IsShown() then
    TGT.closeMenu(w)
  else
    if not w.targetMenu and TGT.ensureMenu then TGT.ensureMenu(w) end
    if not w.targetMenu then return end
    if w.selectedRecipe and w.targetSpec then
      w.eligibleTargets = PS.eligibleTargets(w.selectedRecipe, w.theme.key, true)
    end
    TGT.openMenu(w)
  end
end

function PS.selectTarget(key, target)
  local w = key and PS.windows[normKey(key)] or PS.window
  if not w then return false end
  w.selectedTarget = target
  local rk = TGT.recipeKey(w.selectedRecipe)
  if rk then
    w.pickedTargetKeys = w.pickedTargetKeys or {}
    w.pickedTargetKeys[rk] = target and target.key or nil
  end
  TGT.closeMenu(w)
  TGT.renderButton(w)
  TGT.syncApply(w)
  if ns.btnSkin and ns.btnSkin.syncSecureOverlays then
    ns.btnSkin.syncSecureOverlays(w.frame)
  end
  return true
end

function TGT.buildPicker(w, ctrlBox, baseLvl, drag, signWrap)
  local st = w.theme.style
  local rowW = w.fullBtnW or (w.rightW - 24)
  local targetRow = x.newFrame("Frame", nil, ctrlBox)
  if not targetRow then return end
  targetRow:SetPoint("TOPLEFT", ctrlBox, "TOPLEFT", 0, 0)
  targetRow:SetSize(rowW, TGT.ROW_H)
  targetRow:Hide()
  w.targetRow = targetRow
  w.pickedTargetKeys = {}

  local lbl = targetRow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  lbl:SetPoint("LEFT", targetRow, "LEFT", 0, 0)
  lbl:SetWidth(TGT.LABEL_W - 2)
  lbl:SetJustifyH("LEFT")
  lbl:SetText("Target")
  lbl:SetTextColor(st.ivory[1], st.ivory[2], st.ivory[3])
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(lbl, "chip", { color = st.ivory }) end
  w.targetLabel = lbl

  local btn = x.newFrame("Button", nil, targetRow)
  btn:SetSize(rowW - TGT.LABEL_W, TGT.ROW_H)
  btn:SetPoint("LEFT", targetRow, "LEFT", TGT.LABEL_W, 0)
  local ic = btn:CreateTexture(nil, "ARTWORK")
  ic:SetSize(18, 18)
  ic:SetPoint("LEFT", btn, "LEFT", 4, 0)
  ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  ic:SetTexture(PS.DEFAULT_ICON)
  local chev = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  chev:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
  chev:SetText("v")
  chev:SetTextColor(st.goldTitle[1], st.goldTitle[2], st.goldTitle[3])
  local tag = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  tag:SetPoint("RIGHT", chev, "LEFT", -4, 0)
  tag:SetJustifyH("RIGHT")
  try(tag.SetWordWrap, tag, false)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(tag, "chip") end
  local nm = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  nm:SetPoint("LEFT", ic, "RIGHT", 5, 0)
  nm:SetPoint("RIGHT", tag, "LEFT", -4, 0)
  nm:SetJustifyH("LEFT")
  try(nm.SetWordWrap, nm, false)
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(nm, "rowSub") end
  if ns.btnSkin then
    ns.btnSkin.skinButton(btn, {
      kind = "pill",
      slate = true,
      fill = st.pillIdle.fill,
      edge = st.pillIdle.edge,
      text = st.ivory,
      labels = { nm, tag, chev },
      icon = ic,
    })
  else
    btn.bg, btn.edges = paintBox(btn, st.pillIdle.fill, st.pillIdle.edge)
    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    ui.paint(hl, st.hoverFill)
  end
  btn:SetScript("OnClick", function()
    clickSound()
    TGT.toggleMenu(w)
  end)
  local btnHook = btn.HookScript or btn.SetScript
  btnHook(btn, "OnEnter", function(self)
    local isEnchant = w.targetSpec and w.targetSpec.mode == "enchant"
    local hint
    if w.selectedTarget then
      hint = isEnchant and "Click to pick another item or switch back to Cursor / Trade." or "Click to choose another worn or bag item."
    elseif isEnchant then
      hint = "Click to pick a worn/bag item or Vellum directly."
    else
      hint = "Equip or carry a matching " .. ((w.targetSpec and w.targetSpec.label) or "item") .. " to upgrade."
    end
    TGT.showTargetTooltip(self, w.selectedTarget, hint, isEnchant)
  end)
  btnHook(btn, "OnLeave", x.hideTooltip)
  w.targetBtn, w.targetIcon, w.targetName, w.targetTag, w.targetChevron = btn, ic, nm, tag, chev

  local applyBtn = makeCraftBtn(
    targetRow, TGT.APPLY_W, TGT.ROW_H, "Apply (0)", st.btnTracked or st.btnEmerald, nil, nil, nil,
    "FantasyForceProfTargetApply_" .. w.theme.key
  )
  if applyBtn then
    applyBtn:SetPoint("RIGHT", targetRow, "RIGHT", 0, 0)
    local abHook = applyBtn.HookScript or applyBtn.SetScript
    abHook(applyBtn, "OnEnter", function(self)
      if not GameTooltip then return end
      try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_RIGHT")
      local t = w.selectedTarget
      local r = w.selectedRecipe
      if inCombat() then
        try(GameTooltip.SetText, GameTooltip, "Apply (In Combat)", 1.0, 0.56, 0.48)
        try(GameTooltip.AddLine, GameTooltip, "Disabled during combat lockdown.", 0.92, 0.88, 0.82, true)
      elseif w._targetApplyMode == "classic_enchant" and t then
        try(GameTooltip.SetText, GameTooltip, "Apply Enchant", 0.56, 0.98, 0.68)
        try(GameTooltip.AddLine, GameTooltip, "Click to enchant " .. (t.name or "selected item") .. ".", 0.94, 0.92, 0.86, true)
      elseif (w._targetBagCount or 0) > 0 and t then
        try(GameTooltip.SetText, GameTooltip, "Apply to " .. (t.name or "Item"), 0.56, 0.98, 0.68)
        try(GameTooltip.AddLine, GameTooltip, "Uses " .. (r and r.name or "upgrade") .. " directly on " .. (t.name or "target") .. " (" .. (t.slotLabel or "") .. ").", 0.94, 0.92, 0.86, true)
      elseif not t then
        try(GameTooltip.SetText, GameTooltip, "No Eligible Target", 1.00, 0.82, 0.48)
        try(GameTooltip.AddLine, GameTooltip, "Equip or carry a matching " .. ((w.targetSpec and w.targetSpec.label) or "item") .. " first.", 0.90, 0.86, 0.78, true)
      else
        try(GameTooltip.SetText, GameTooltip, "Apply (0)", 1.00, 0.82, 0.48)
        try(GameTooltip.AddLine, GameTooltip, "Craft one first, then click Apply to upgrade " .. (t.name or "your item") .. ".", 0.92, 0.88, 0.80, true)
      end
      try(GameTooltip.Show, GameTooltip)
    end)
    abHook(applyBtn, "OnLeave", x.hideTooltip)
    applyBtn:Hide()
    if ns.btnSkin and ns.btnSkin.attachSecureOverlay then
      ns.btnSkin.attachSecureOverlay(w.frame, applyBtn, "FantasyForceProfTargetApply_" .. w.theme.key, {
        clicks = "AnyUp",
        attrs = { type = "macro", macrotext = "" },
        clearMacroOnCombat = true,
        shouldShow = function()
          return w.targetRow and w.targetRow:IsShown() and applyBtn:IsShown() and w._targetApplyEnabled == true and not inCombat()
        end,
        onCombatClick = function()
          if inCombat() and print_ then print_("Apply waits until combat ends.") end
        end,
        postClick = function()
          after(0.05, function()
            if PS.isOpen(w.theme.key) then PS.drawWindow(w.theme.key) end
          end)
        end,
        dragHandles = { drag, signWrap },
      })
    end
    w.targetApplyBtn = applyBtn
  end

  w._targetBaseLvl = baseLvl
end

function TGT.ensureMenu(w)
  if not w or w.targetMenu then return w and w.targetMenu or nil end
  local st = w.theme.style
  local baseLvl = w._targetBaseLvl or safeNum(try(w.frame.GetFrameLevel, w.frame), 60)
  local catcher = x.newFrame("Button", nil, w.frame)
  if catcher then
    catcher:SetAllPoints(UIParent)
    try(catcher.SetFrameStrata, catcher, "MEDIUM")
    try(catcher.SetFrameLevel, catcher, baseLvl + 38)
    catcher:EnableMouse(true)
    try(catcher.RegisterForClicks, catcher, "AnyUp")
    catcher:SetScript("OnClick", function() TGT.closeMenu(w) end)
    catcher:Hide()
    w.targetCatcher = catcher
  end

  local menu = x.newFrame("Frame", nil, w.frame)
  if menu then
    menu:SetSize(260, 40)
    try(menu.SetFrameStrata, menu, "MEDIUM")
    try(menu.SetFrameLevel, menu, baseLvl + 40)
    try(menu.SetClampedToScreen, menu, true)
    menu:EnableMouse(true)
    if ns.btnSkin and ns.btnSkin.skinSlatePane then
      ns.btnSkin.skinSlatePane(menu, { fill = { 0.059, 0.071, 0.094, 0.99 }, edge = { 0.220, 0.259, 0.341, 1.00 } })
    else
      paintBox(menu, { 0.059, 0.071, 0.094, 0.99 }, { 0.220, 0.259, 0.341, 1.00 })
    end
    menu:Hide()
    w.targetMenu = menu
    w.targetMenuEmpty = menu:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    w.targetMenuEmpty:SetPoint("CENTER", menu, "CENTER", 0, 0)
    w.targetMenuEmpty:SetTextColor(st.softSilver[1], st.softSilver[2], st.softSilver[3])
    w.targetMenuEmpty:Hide()
    w.targetMenuRows = {}
    for i = 1, TGT.MAX_MENU_ROWS do
      local r = x.newFrame("Button", nil, menu)
      r:SetSize(252, TGT.ROW_H)
      r:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -4 - (i - 1) * TGT.ROW_H)
      r.bg = r:CreateTexture(nil, "BACKGROUND", nil, -6)
      r.bg:SetAllPoints()
      ui.paint(r.bg, (i % 2 == 1) and st.rowOdd or st.rowEven)
      r.pickFill = r:CreateTexture(nil, "BACKGROUND", nil, -5)
      r.pickFill:SetAllPoints()
      ui.paint(r.pickFill, st.pickFill)
      r.pickFill:Hide()
      r.hl = r:CreateTexture(nil, "HIGHLIGHT")
      r.hl:SetAllPoints()
      ui.paint(r.hl, st.hoverFill)
      r.icon = r:CreateTexture(nil, "ARTWORK")
      r.icon:SetSize(18, 18)
      r.icon:SetPoint("LEFT", r, "LEFT", 5, 0)
      r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      r.tag = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      r.tag:SetPoint("RIGHT", r, "RIGHT", -6, 0)
      r.tag:SetJustifyH("RIGHT")
      try(r.tag.SetWordWrap, r.tag, false)
      if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(r.tag, "chip") end
      r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
      r.name:SetPoint("RIGHT", r.tag, "LEFT", -6, 0)
      r.name:SetJustifyH("LEFT")
      try(r.name.SetWordWrap, r.name, false)
      if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(r.name, "rowSub") end
      r:SetScript("OnClick", function(self)
        if not self.target then return end
        clickSound()
        PS.selectTarget(w.theme.key, self.target.isNone and nil or self.target)
      end)
      r:SetScript("OnEnter", function(self)
        if self.target then
          local isEnchant = w.targetSpec and w.targetSpec.mode == "enchant"
          local hint = self.target.isNone and "Click to use your enchant cursor (Trade window, bags, or Character Panel)." or "Click to select as target."
          TGT.showTargetTooltip(self, self.target, hint, isEnchant)
        end
      end)
      r:SetScript("OnLeave", x.hideTooltip)
      r:Hide()
      w.targetMenuRows[i] = r
    end
  end
end

function TGT.resolveForRecipe(w, sel, freshCache)
  if not w then return nil end
  local rk = TGT.recipeKey(sel)
  if rk ~= w._lastTargetRecipeKey then
    w._lastTargetRecipeKey = rk
    TGT.closeMenu(w)
  end
  local spec = sel and (sel.targetSpec or PS.targetSpec(sel, w.theme.key)) or nil
  if not spec then
    w.targetSpec = nil
    w.eligibleTargets = {}
    w.selectedTarget = nil
    w._targetApplyEnabled = false
    w._targetApplyMode = nil
    if w.targetRow then w.targetRow:Hide() end
    if w.targetApplyBtn then w.targetApplyBtn:Hide() end
    TGT.closeMenu(w)
    return nil
  end
  local list = PS.eligibleTargets(sel, w.theme.key, true)
  w._lastTargetSnapSig = TGT._invSnap and TGT._invSnap.sig or nil
  w.targetSpec = spec
  w.eligibleTargets = list
  local wantKey = rk and w.pickedTargetKeys and w.pickedTargetKeys[rk] or nil
  local picked = nil
  if wantKey then
    for _, t in ipairs(list) do
      if t.key == wantKey then picked = t break end
    end
  end
  if spec.mode == "enchant" then
    w.selectedTarget = picked
  else
    w.selectedTarget = picked or list[1] or nil
  end
  TGT.renderButton(w)
  TGT.syncApply(w, freshCache)
  if w.targetRow and not w.targetRow:IsShown() then w.targetRow:Show() end
  return spec
end

-- ---------------------------------------------------------- Window Construction --
local function setCraftQty(w, n, fromInput)
  if not w then return end
  local sel = w.selectedRecipe
  local batch = PS.isBatchRecipe(w, sel)
  if not batch then
    w.craftQty = 1
    local isLive = PS.session.open and PS.session.key == w.theme.key
    local isDead = ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()
    if isLive and not isDead and w.craftOneBtn and w.craftOneBtn.labelText then
      local verb = (sel and safeStr(sel.alternateVerb) ~= "" and sel.alternateVerb)
        or (w.theme.singleCraft and w.theme.verb)
        or "Enchant"
      ns.btnSkin.setTextIf(w.craftOneBtn.labelText, verb)
    end
    return
  end
  local maxAvail = (w.selectedRecipe and w.selectedRecipe.numAvailable) or 1
  local cap = max(1, maxAvail)
  local q = max(1, min(cap, floor(safeNum(n, 1))))
  w.craftQty = q
  if fromInput and w.qtyInput then
    w.qtyInput._ffQtyTxt = nil
  elseif not fromInput and w.qtyInput then
    local qs = tostring(q)
    if w.qtyInput._ffQtyTxt ~= qs then
      w.qtyInput._ffQtyTxt = qs
      w.syncingQty = true
      w.qtyInput:SetText(qs)
      w.syncingQty = false
    end
  end
  local isLive = PS.session.open and PS.session.key == w.theme.key
  local isDead = ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()
  if isLive and not isDead and w.craftOneBtn and w.craftOneBtn.labelText then
    local verb = w.theme.singleCraft and "Craft" or w.theme.verb
    ns.btnSkin.setTextIf(w.craftOneBtn.labelText, verb .. " " .. tostring(q))
  end
  local canCraft = (w.selectedRecipe and w.selectedRecipe.numAvailable or 0) > 0
  local stDisabled = w.theme.style and w.theme.style.btnDisabled
  setBtnEnabled(w.qtyMinusBtn, canCraft and q > 1, stDisabled)
  setBtnEnabled(w.qtyPlusBtn, canCraft and q < maxAvail, stDisabled)
end

local function sessionFooterText(w)
  local n = w.sessionCrafted or 0
  return w.theme.pastVerb .. " this session: " .. tostring(n) .. " " .. w.theme.sessionUnit
end

local function updateSessionPlaque(w)
  if not w then return end
  local txt = sessionFooterText(w)
  if w.sessionPill and w.sessionPill._ffPlaqueSkin and ns.btnSkin then
    local st = w.theme.style
    ns.btnSkin.setPlaqueText(w.sessionPill, txt, {
      fill = st.trayFill,
      edge = (st.btnPrimary and st.btnPrimary.edge) or st.trayEdge,
      text = st.goldTitle,
    }, { fixedWidth = true })
  elseif w.sessionText then
    ns.btnSkin.setTextIf(w.sessionText, txt)
  end
end

local function makeRecipeRow(w, i)
  local st = w.theme.style
  local rowW = w.leftW - 12
  local topY = w.listTopY or -8
  local r = x.newFrame("Button", nil, w.leftWell)
  if not r then return nil end
  r:SetSize(rowW, PS.LIST_ROW_H)
  r:SetPoint("TOPLEFT", w.leftWell, "TOPLEFT", 6, topY - (i - 1) * (PS.LIST_ROW_H + PS.LIST_ROW_GAP))
  r.bg = r:CreateTexture(nil, "BACKGROUND", nil, -7)
  r.bg:SetAllPoints()
  ui.paint(r.bg, i % 2 == 1 and st.rowOdd or st.rowEven)
  r.rule = r:CreateTexture(nil, "BACKGROUND", nil, -5)
  r.rule:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 6, 0)
  r.rule:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -6, 0)
  r.rule:SetHeight(1)
  ui.paint(r.rule, st.rowLine)
  local adSt = tradeAdStyle()
  r.adFill = r:CreateTexture(nil, "BACKGROUND", nil, -6)
  r.adFill:SetAllPoints()
  if adSt then ui.paint(r.adFill, adSt.adFill) end
  r.adFill:Hide()
  r.pickFill = r:CreateTexture(nil, "BACKGROUND", nil, -6)
  r.pickFill:SetAllPoints()
  ui.paint(r.pickFill, st.pickFill)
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
  ui.paint(r.pickBar, st.accentBar or st.goldBar)
  r.pickBar:Hide()
  r.hl = r:CreateTexture(nil, "HIGHLIGHT")
  r.hl:SetAllPoints()
  ui.paint(r.hl, st.hoverFill)

  if ns.btnSkin and ns.btnSkin.makeDiffPip then
    r.diffPip = ns.btnSkin.makeDiffPip(r, 8)
  end

  -- Kept hidden for nil-safety with legacy callers; Option B uses clean single-line scan rows
  r.icon = makeBorderedIcon(r, 18, w.theme.icon)
  r.icon:SetPoint("LEFT", r, "LEFT", 6, 0)
  r.icon:Hide()

  -- Bare right-aligned craftable count (zero box chrome!)
  r.badge = makeBadge(r, 28, 16, st)
  r.badge:SetPoint("RIGHT", r, "RIGHT", -8, 0)
  if r.badge.bg then r.badge.bg:Hide() end
  for _, e in ipairs(r.badge.edges or {}) do e:Hide() end
  r.badge.label:ClearAllPoints()
  r.badge.label:SetPoint("RIGHT", r.badge, "RIGHT", 0, 0)
  r.badge.label:SetJustifyH("RIGHT")

  if ns.btnSkin and ns.btnSkin.makeTradeAdBadge then
    r.adBadge = ns.btnSkin.makeTradeAdBadge(r, nil, { slate = true })
  else
    r.adBadge = makeBadge(r, 22, 14, st)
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
      ns.btnSkin.toggleRecipeFavorite(w.theme.key, r.recipe)
      w._sortDirty = true
      PS.drawWindow(w.theme.key)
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
          local isF = r.recipe and r.recipe.isFav == true
          r.favBtn:SetAlpha(isF and 1.0 or 0)
        end
      end)
    end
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
  r.sub:SetTextColor(st.softSilver[1], st.softSilver[2], st.softSilver[3])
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
    w.activeMatId = self.recipe.primaryMatId
    setCraftQty(w, 1)
    PS.drawWindow(w.theme.key)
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
      try(GameTooltip.SetText, GameTooltip, self.recipe.name, 1, 0.90, 0.48)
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
  local visMax = w._visibleReagentRows or PS.MAX_REAGENTS
  local maxOff = max(0, nRegs - visMax)
  local cur = w.reagentScroll or 0
  local nxt = max(0, min(maxOff, cur - safeNum(delta, 0)))
  if nxt ~= cur then
    w.reagentScroll = nxt
    PS.drawWindow(w.theme.key)
  end
end

local function makeReagentRow(w, i)
  local st = w.theme.style
  local rowW = w.rightW - 32
  local pitch = PS.REAGENT_ROW_H + PS.REAGENT_ROW_GAP
  local r = x.newFrame("Button", nil, w.reagentBox)
  if not r then return nil end
  r:SetSize(rowW, PS.REAGENT_ROW_H)
  r:SetPoint("TOPLEFT", w.reagentBox, "TOPLEFT", 0, -24 - (i - 1) * pitch)
  try(r.SetFrameLevel, r, safeNum(try(w.reagentBox.GetFrameLevel, w.reagentBox), 0) + 3)
  if ns.btnSkin and ns.btnSkin.skinSlatePane then
    local sk = ns.btnSkin.skinSlatePane(r, {
      fill = ns.btnSkin.SLATE.reagentBg,
      edge = ns.btnSkin.SLATE.reagentEdge,
    })
    r.bg = sk and sk.bg
  else
    r.bg = paintBox(r, { 0.047, 0.059, 0.078, 0.98 }, { 0.141, 0.169, 0.220, 1.00 })
  end
  r.hl = r:CreateTexture(nil, "HIGHLIGHT")
  r.hl:SetAllPoints()
  ui.paint(r.hl, st.hoverFill)
  r.icon = makeBorderedIcon(r, 24, x.QUESTION_ICON)
  r.icon:SetPoint("LEFT", r, "LEFT", 8, 0)
  if r.icon then try(r.icon.EnableMouse, r.icon, false) end
  r.countBadge = makeBadge(r, 64, 18, st)
  r.countBadge:SetPoint("RIGHT", r, "RIGHT", -10, 0)
  if r.countBadge.bg then r.countBadge.bg:Hide() end
  for _, e in ipairs(r.countBadge.edges or {}) do e:Hide() end
  r.countBadge.label:ClearAllPoints()
  r.countBadge.label:SetPoint("RIGHT", r.countBadge, "RIGHT", 0, 0)
  r.countBadge.label:SetJustifyH("RIGHT")
  if ns.btnSkin and ns.btnSkin.styleText then ns.btnSkin.styleText(r.countBadge.label, "reagentName") end
  if r.countBadge then try(r.countBadge.EnableMouse, r.countBadge, false) end
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.name:SetPoint("LEFT", r.icon, "RIGHT", 10, 0)
  r.name:SetWidth(rowW - 118)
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
      try(GameTooltip.SetText, GameTooltip, self.reagent.name or "Reagent", 1, 0.90, 0.48)
    end
    try(GameTooltip.AddLine, GameTooltip, "In bags: " .. tostring(self.reagent.have or 0) .. "  (need " .. tostring(self.reagent.count or 1) .. ")", 0.90, 0.92, 0.88)
    try(GameTooltip.Show, GameTooltip)
  end)
  r:SetScript("OnLeave", x.hideTooltip)
  r:Hide()
  return r
end

local function makeMatChip(w, mat, idx, total)
  local st = w.theme.style
  local gap = 3
  local chipW = 86
  local stripW = total * chipW + max(0, total - 1) * gap
  local startX = PS.SAFE_R - stripW
  local b = x.newFrame("Button", nil, w.frame)
  if not b then return nil end
  b:SetSize(chipW, 24)
  local stripY = PS.TOP_STRIP_Y or -70
  b:SetPoint("TOPLEFT", w.frame, "TOPLEFT", startX + (idx - 1) * (chipW + gap), stripY)
  b.mat = mat
  b.matId = mat.id
  b.icon = makeBorderedIcon(b, 14, mat.icon or x.QUESTION_ICON)
  b.icon:SetPoint("LEFT", b, "LEFT", 4, 0)
  local _, _, _, _, _, liveIcon = getItemInfoSafe(mat.id)
  b.icon.tex:SetTexture(liveIcon or mat.icon or x.QUESTION_ICON)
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
  b.nameText:SetText(mat.short or mat.name)
  b:SetScript("OnClick", function()
    if ns.btnSkin and ns.btnSkin.handleItemClick then
      if ns.btnSkin.handleItemClick(nil, mat.name, mat.id) then return end
    end
    clickSound()
    PS.jumpToMat(w.theme.key, mat.id)
  end)
  b:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    local cnt = getItemCount(mat.id)
    try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_BOTTOM")
    if GameTooltip.SetItemByID then
      try(GameTooltip.SetItemByID, GameTooltip, mat.id)
    else
      try(GameTooltip.SetText, GameTooltip, mat.name, 1, 0.90, 0.48)
    end
    try(GameTooltip.AddLine, GameTooltip, "In bags: " .. tostring(cnt), 0.96, 0.92, 0.84)
    try(GameTooltip.AddLine, GameTooltip, "Click to jump - Shift-click to link or paste name.", 0.86, 0.82, 0.70, true)
    try(GameTooltip.Show, GameTooltip)
  end)
  b:SetScript("OnLeave", x.hideTooltip)
  if ns.btnSkin then
    ns.btnSkin.skinButton(b, {
      kind = "chip",
      slate = true,
      fill = st.matReady.fill,
      edge = st.matReady.edge,
      text = st.matReady.text,
      labels = { b.nameText, b.countText },
      icon = b.icon.tex,
    })
  else
    b.bg, b.edges = paintBox(b, st.matReady.fill, st.matReady.edge)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    ui.paint(hl, { 1, 0.90, 0.50, 0.16 })
  end
  return b
end

-- Picks target in w's list, one craft of it. The filter, tab and search give way when they'd hide it (all: they do
-- anyway), its category unfolds, and the next draw scrolls to it.
local recipeMatches
local function showRecipe(w, target, all)
  local hasWb = #(w.workbenchTabList or {}) > 0
  local q = ns.btnSkin.searchText(w)
  local effFilter, effWb = ns.btnSkin.effectiveSearchFilters(w, q, hasWb)
  if all or not recipeMatches(target, effFilter, q, effWb or "all") then
    w.workbenchTab, w.filter, w.userPickedFilter = "all", "all", true
    ns.btnSkin.clearSearch(w)
  end
  w.collapsedCats[target.cat or ""] = nil
  if w.selectedRecipe ~= target then w.reagentScroll = 0 end
  w.pickedKey, w.selectedRecipe, w._reveal = target.name, target, true
  setCraftQty(w, 1)
end

local function jumpToGuildAsk(w, button)
  if not w then return false end
  if button == "RightButton" then
    if ns.ff and ns.ff.panel and type(ns.ff.panel.open) == "function" then
      pcall(ns.ff.panel.open, "Crafts")
      return true
    end
    return false
  end
  local asks = w._guildAsks or PS.guildAsks(w.theme.key)
  if type(asks) ~= "table" or #asks == 0 then return false end
  local matches = {}
  for _, row in ipairs(asks) do
    local req = row.r
    if type(req) == "table" then
      local rName = safeStr(req.name):lower()
      for _, rec in ipairs(w.allRecipes or {}) do
        if (req.spell and rec.recipeID == req.spell)
          or (req.item and rec.itemID == req.item)
          or (rName ~= "" and safeStr(rec.name):lower() == rName) then
          matches[#matches + 1] = rec
          break
        end
      end
    end
  end
  if #matches > 0 then
    w._guildAskIdx = ((w._guildAskIdx or 0) % #matches) + 1
    showRecipe(w, matches[w._guildAskIdx], true)
    PS.drawWindow(w.theme.key)
    return true
  end
  if ns.ff and ns.ff.panel and type(ns.ff.panel.open) == "function" then
    pcall(ns.ff.panel.open, "Crafts")
    return true
  end
  return false
end

local function makeWorkbenchBar(w)
  local theme = w.theme
  local wb = theme and theme.workbench
  if type(wb) ~= "table" or type(wb.tabs) ~= "table" then return end
  local st = theme.style
  local stripY = PS.TOP_STRIP_Y or -70
  local rightInset = -(PS.WIN_W - PS.SAFE_R)

  -- Sleek borderless underline tabs seated at the top of leftWell (1 row for <=7 tabs, 2 tidy rows for Enchanting's 9 gear slots)
  local tabs = wb.tabs
  local nTabs = #tabs
  local host = w.leftWell or w.frame
  local innerW = (w.leftW or 344) - 12
  local gap = 2
  local twoRows = (nTabs > 7)
  local splitIdx = twoRows and ceil(nTabs / 2) or nTabs
  local rowH = twoRows and 20 or 24

  local function layoutTabRow(fromIdx, toIdx, rowY)
    local rawSum = 0
    for idx = fromIdx, toIdx do
      rawSum = rawSum + safeNum(tabs[idx].w, 50)
    end
    local avail = innerW - max(0, (toIdx - fromIdx)) * gap
    local scale = (rawSum > avail and rawSum > 0) and (avail / rawSum) or 1.0
    local px = 6
    for idx = fromIdx, toIdx do
      local tab = tabs[idx]
      local tw = max(26, floor(safeNum(tab.w, 50) * scale + 0.5))
      local b = makePill(host, tw, rowH, tab.label, st, function()
        local _, curEffWb = ns.btnSkin.effectiveSearchFilters(w, nil, true)
        if tab.id == "all" then
          w.workbenchTab = "all"
        elseif curEffWb == tab.id then
          w.workbenchTab = "all"
        else
          w.workbenchTab = tab.id
        end
        ns.btnSkin.noteWbTabPick(w)
        w.listOffset = 0
        PS.drawWindow(theme.key)
      end, tab.label, tab.tip, true)
      if b then
        b:SetPoint("TOPLEFT", host, "TOPLEFT", px, rowY)
        b.tabId = tab.id
        w.workbenchBtns[tab.id] = b
        w.workbenchTabList[#w.workbenchTabList + 1] = b
        px = px + tw + gap
      end
    end
  end

  if twoRows then
    layoutTabRow(1, splitIdx, -2)
    layoutTabRow(splitIdx + 1, nTabs, -23)
    local div = host:CreateTexture(nil, "BORDER")
    div:SetPoint("TOPLEFT", host, "TOPLEFT", 1, -44)
    div:SetPoint("TOPRIGHT", host, "TOPRIGHT", -1, -44)
    div:SetHeight(1)
    ui.paint(div, { 0.133, 0.157, 0.212, 1.00 })
    w.wbDivider = div
    w.listTopY = -49
  else
    layoutTabRow(1, nTabs, -2)
    local div = host:CreateTexture(nil, "BORDER")
    div:SetPoint("TOPLEFT", host, "TOPLEFT", 1, -27)
    div:SetPoint("TOPRIGHT", host, "TOPRIGHT", -1, -27)
    div:SetHeight(1)
    ui.paint(div, { 0.133, 0.157, 0.212, 1.00 })
    w.wbDivider = div
    w.listTopY = -32
  end

  if type(wb.cooldown) == "table" then
    local cd = wb.cooldown
    local cb = makePill(w.frame, 108, 24, cd.label .. ": READY", st, function()
      if cd.tab and w.workbenchBtns[cd.tab] then
        w.workbenchTab = cd.tab
        w.listOffset = 0
        local anyReady = false
        for _, rec in ipairs(w.allRecipes or {}) do
          if rec.numAvailable > 0 and rec.workbenchTabs and rec.workbenchTabs[cd.tab] then
            anyReady = true
            break
          end
        end
        if not anyReady and w.filter == "ready" then
          w.filter = "all"
          w.userPickedFilter = true
        end
        PS.drawWindow(theme.key)
      end
    end, cd.label .. " Cooldown", "Click to jump to " .. cd.label .. " recipes.")
    if cb then
      cb:SetPoint("TOPRIGHT", w.frame, "TOPRIGHT", rightInset, stripY)
      cb:Hide()
      w.cooldownBtn = cb
    end
  end

  local ab = makePill(w.frame, 98, 24, "Guild Asks: 0", st, function()
    jumpToGuildAsk(w, "LeftButton")
  end)
  if ab then
    try(ab.RegisterForClicks, ab, "LeftButtonUp", "RightButtonUp")
    ab:SetScript("OnClick", function(_, button)
      clickSound()
      jumpToGuildAsk(w, button)
    end)
    local abHook = ab.HookScript or ab.SetScript
    abHook(ab, "OnEnter", function(self)
      if not GameTooltip then return end
      local list = w._guildAsks or {}
      try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_BOTTOM")
      try(GameTooltip.SetText, GameTooltip, "Guild Asks (" .. tostring(#list) .. ")", 1.00, 0.90, 0.48)
      for i = 1, min(5, #list) do
        local req = list[i].r
        if type(req) == "table" then
          local nm = safeStr(req.name)
          if nm == "" and req.item then nm = safeStr((getItemInfoSafe(req.item))) end
          if nm == "" then nm = "Craft Request" end
          local qty = safeNum(req.qty, 1)
          local line = safeStr(req.asker) .. " - " .. nm .. (qty > 1 and (" x" .. tostring(qty)) or "")
          try(GameTooltip.AddLine, GameTooltip, line, 0.96, 0.92, 0.84, true)
        end
      end
      try(GameTooltip.AddLine, GameTooltip, "Click to jump to requested recipe. Right-click to open Guild Crafts.", 0.84, 0.80, 0.70, true)
      try(GameTooltip.Show, GameTooltip)
    end)
    abHook(ab, "OnLeave", x.hideTooltip)
    ab:SetPoint("TOPRIGHT", w.frame, "TOPRIGHT", rightInset, stripY)
    ab:Hide()
    w.guildAsksBtn = ab
  end
end

function PS.jumpToMat(key, matId)
  local w = PS.windows[normKey(key)] or PS.window
  if not w then return false end
  w.activeMatId = matId
  local target
  for _, r in ipairs(w.allRecipes or {}) do
    if r.matSet and r.matSet[matId] then
      if not target or r.tierRank > target.tierRank then
        target = r
      end
    end
  end
  if not target then
    PS.drawWindow(w.theme.key)
    return false
  end
  showRecipe(w, target)
  PS.drawWindow(w.theme.key)
  return true
end

function PS.getWindow(key)
  local k = normKey(key)
  return k and PS.windows[k] or nil
end

function PS.makeWindow(key)
  local theme = PS.get(key)
  if not theme then return nil end
  if PS.windows[theme.key] then return PS.windows[theme.key] end
  local st = theme.style
  local frameName = "FantasyForceProfStudio_" .. theme.key
  local f = x.newFrame("Frame", frameName, UIParent)
  if not f then return nil end
  f:SetSize(PS.WIN_W, PS.WIN_H)
  f:Hide()
  try(f.SetFrameStrata, f, "MEDIUM") -- above Blizzard ProfessionsFrame children (level 60), below WorldMapFrame (HIGH/FULLSCREEN)
  try(f.SetFrameLevel, f, 60)
  try(f.SetClampedToScreen, f, true)
  try(f.SetDontSavePosition, f, true)
  f:SetMovable(true)
  f:EnableMouse(true)

  local posKey = "ProfStudio_" .. theme.key
  local savedPos = type(FantasyForceDB) == "table" and type(FantasyForceDB.windows) == "table" and FantasyForceDB.windows[posKey] or nil
  f:ClearAllPoints()
  if type(savedPos) == "table" and type(savedPos.point) == "string" then
    f:SetPoint(savedPos.point, UIParent, savedPos.relPoint or savedPos.point, safeNum(savedPos.x, 0), safeNum(savedPos.y, 0))
  else
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end

  if ui.addDropShadow then ui.addDropShadow(f, { pad = 26, oy = -5, alpha = 0.66 }) end
  local BS = ns.btnSkin
  local S = BS and BS.SLATE or {}
  local acc = st.accentRgb or theme.accentRgb or { 0.275, 0.788, 0.471 }
  local bgTex
  if BS and BS.paintProfSlateFrame then
    local slate = BS.paintProfSlateFrame(f, { key = theme.key, accentRgb = acc })
    bgTex = slate and slate.outerBg
  else
    bgTex = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    bgTex:SetAllPoints(f)
    ui.paint(bgTex, { 0.078, 0.090, 0.118, 0.98 })
  end

  -- Dedicated lightweight OnUpdate animation host (attached ONLY while active; 0 idle CPU)
  local animFrame = x.newFrame("Frame", nil, f)
  animFrame:EnableMouse(false)

  -- Top drag rail (clear of header controls)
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
    elseif ui.saveWindow then pcall(ui.saveWindow, f, posKey) end
  end)

  local baseLvl = safeNum(try(f.GetFrameLevel, f), 28)

  -- Top-left 64x64 Crest medallion cleanly seated over top-left corner (zero title overlap)
  local crestWrap = x.newFrame("Frame", nil, f)
  crestWrap:SetSize(64, 64)
  crestWrap:SetPoint("TOPLEFT", f, "TOPLEFT", -22, 22)
  try(crestWrap.SetFrameLevel, crestWrap, baseLvl + 8)
  crestWrap:EnableMouse(false)
  local gc = st.glowRgb or acc
  local crestGlow = makeAddTex(crestWrap, PS.GLOW_TEX, "OVERLAY", 1, gc[1], gc[2], gc[3])
  crestGlow:SetPoint("CENTER", crestWrap, "CENTER", 0, 0)
  crestGlow:SetSize(92, 92)
  local crestInner = x.newFrame("Frame", nil, crestWrap)
  crestInner:SetSize(64, 64)
  crestInner:SetPoint("CENTER", crestWrap, "CENTER", 0, 0)
  crestInner:EnableMouse(false)
  local crestTex = crestInner:CreateTexture(nil, "OVERLAY")
  crestTex:SetAllPoints(crestInner)
  crestTex:SetTexture(theme.crestTex)

  -- 280x140 Topper Sign cleanly seated on top rim above the centered Skill Bar
  local signWrap = x.newFrame("Frame", nil, f)
  signWrap:SetSize(280, 140)
  signWrap:SetPoint("BOTTOM", f, "TOP", SIGN_BASE_X, safeNum(theme.signBaseY, SIGN_BASE_Y))
  try(signWrap.SetFrameLevel, signWrap, baseLvl + 7)
  signWrap:EnableMouse(true)
  try(signWrap.SetHitRectInsets, signWrap, 28, 28, 18, 24)
  signWrap:RegisterForDrag("LeftButton")
  signWrap:SetScript("OnDragStart", function() f:StartMoving() end)
  signWrap:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    if ns.btnSkin and ns.btnSkin.snapFrame then ns.btnSkin.snapFrame(f) end
    if ns.btnSkin and ns.btnSkin.saveProfPos then ns.btnSkin.saveProfPos(f)
    elseif ui.saveWindow then pcall(ui.saveWindow, f, posKey) end
  end)
  local signTex = signWrap:CreateTexture(nil, "OVERLAY")
  signTex:SetAllPoints(signWrap)
  signTex:SetTexture(theme.signTex)

  -- 88x88 Right-hanging Dangle cleanly off top-right corner
  local dangleWrap = x.newFrame("Frame", nil, f)
  dangleWrap:SetSize(88, 88)
  dangleWrap:SetPoint("TOP", f, "TOPRIGHT", DANGLE_BASE_X, DANGLE_BASE_Y)
  try(dangleWrap.SetFrameLevel, dangleWrap, baseLvl + 7)
  dangleWrap:EnableMouse(false)
  local dangleTex = dangleWrap:CreateTexture(nil, "OVERLAY")
  dangleTex:SetAllPoints(dangleWrap)
  dangleTex:SetTexture(theme.dangleTex)
  if BS and BS.applyDecoValue then BS.applyDecoValue(nil, crestTex, signTex, dangleTex) end

  -- Modern Forever Slate Header: Title + Subtitle left, Centered Textured Skill Bar, Right controls
  local heroActionInCtrl = type(theme.actionBtn) == "table" and safeStr(theme.actionBtn.spell) ~= "" and theme.singleCraft == true
  local titleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  titleText:SetPoint("TOPLEFT", f, "TOPLEFT", 52, -13)
  titleText:SetWidth(192)
  titleText:SetJustifyH("LEFT")
  titleText:SetText(theme.title)
  titleText:SetTextColor(st.goldTitle[1], st.goldTitle[2], st.goldTitle[3])
  try(titleText.SetWordWrap, titleText, false)
  if BS and BS.styleText then
    BS.styleText(titleText, "title", { size = 16, color = st.goldTitle })
  end

  local subtitleText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  subtitleText:SetPoint("TOPLEFT", f, "TOPLEFT", 52, -35)
  subtitleText:SetWidth(192)
  subtitleText:SetJustifyH("LEFT")
  subtitleText:SetText(theme.subtitle or theme.spell)
  subtitleText:SetTextColor(st.softSilver[1], st.softSilver[2], st.softSilver[3])
  try(subtitleText.SetWordWrap, subtitleText, false)
  if BS and BS.styleText then
    BS.styleText(subtitleText, "body", { size = 11, color = st.softSilver })
  end

  local closeBtn = x.newFrame("Button", nil, f)
  if closeBtn then
    closeBtn:SetSize(24, 24)
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -18, -24)
    closeBtn:SetScript("OnClick", function() pcall(PS.closeSession, theme.key) end)
    ui.tip(closeBtn, "Close", "Close " .. theme.title .. " and end " .. theme.spell .. ".")
    if ns.btnSkin then
      ns.btnSkin.skinClose(closeBtn)
    else
      paintBox(closeBtn, st.btnPrimary.fill, st.btnPrimary.edge)
      local fs = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      fs:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
      fs:SetText("X")
      closeBtn.labelText = fs
    end
  end

  -- M2: Shared compact 22x22 icon-only Blizzard UI fallback button tucked beside X close
  local blizzardBtn = (BS and BS.makeBlizzardIconBtn) and BS.makeBlizzardIconBtn(f, {
    anchorTo = closeBtn,
    gap = -8,
    slate = true,
    style = st.pillIdle,
    onClick = function() PS.showBlizzardUI(theme.key) end,
    tipTitle = "Blizzard UI",
    tipText = "Switch to the default Blizzard " .. theme.spell .. " window for this session.",
  }) or nil
  if not blizzardBtn then
    blizzardBtn = x.newFrame("Button", nil, f)
    if blizzardBtn then
      blizzardBtn:SetSize(22, 22)
      blizzardBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
      blizzardBtn._styleOn = st.pillIdle
      blizzardBtn:SetScript("OnClick", function() pcall(PS.showBlizzardUI, theme.key) end)
      ui.tip(blizzardBtn, "Blizzard UI", "Switch to the default Blizzard " .. theme.spell .. " window for this session.")
      blizzardBtn.bg, blizzardBtn.edges = paintBox(blizzardBtn, blizzardBtn._styleOn.fill, blizzardBtn._styleOn.edge)
    end
  end

  -- Director Note 1 (MANDATORY): Textured Skill Bar centered horizontally directly under the top sign art
  local skillBar, skillFill, skillText, skillTrackW = BS.makeSkillCartouche(f, {
    key = theme.key,
    spell = theme.spell,
    centerUnderTop = true,
    centerY = -36,
    w = 340,
    h = 30,
    slate = true,
    baseLvl = baseLvl,
    glowTex = PS.GLOW_TEX,
    glowColor = gc,
    fillColor = st.skillFill,
    edgeColor = { acc[1], acc[2], acc[3], 0.85 },
    sparkColor = st.ringRgb or acc,
  })

  local function wireSecureActionBtn(btn, ab)
    if not btn then return end
    local hookOrSet = btn.HookScript or btn.SetScript
    hookOrSet(btn, "OnEnter", function(self)
      if not GameTooltip then return end
      try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_BOTTOM")
      if inCombat() then
        try(GameTooltip.SetText, GameTooltip, (ab.label or ab.spell) .. " (In Combat)", 1.0, 0.56, 0.48)
        try(GameTooltip.AddLine, GameTooltip, "Disabled during combat lockdown. Available again once combat ends.", 0.92, 0.88, 0.82, true)
      else
        try(GameTooltip.SetText, GameTooltip, ab.label or ab.spell, 1.0, 0.90, 0.48)
        try(GameTooltip.AddLine, GameTooltip, ab.tip or ("Cast " .. ab.spell .. " with 1 click."), 0.90, 0.94, 0.90, true)
      end
      try(GameTooltip.Show, GameTooltip)
    end)
    hookOrSet(btn, "OnLeave", x.hideTooltip)
    setBtnEnabled(btn, not inCombat(), st.btnDisabled)
    if ns.btnSkin and ns.btnSkin.attachSecureOverlay then
      ns.btnSkin.attachSecureOverlay(f, btn, "FantasyForceProfAction_" .. theme.key, {
        clicks = "AnyUp",
        attrs = { type = "spell", spell = ab.spell },
        onCombatClick = function()
          if print_ then print_((ab.label or ab.spell) .. " waits until combat ends.") end
        end,
        dragHandles = { drag, signWrap },
      })
    end
  end

  -- Optional Secure Action Button in header (when not paired with singleCraft hero footer)
  local actionBtn
  if type(theme.actionBtn) == "table" and safeStr(theme.actionBtn.spell) ~= "" and not heroActionInCtrl then
    local ab = theme.actionBtn
    actionBtn = makeCraftBtn(
      f, 100, 22, ab.label or ab.spell, st.btnAction, nil, nil, nil,
      "FantasyForceProfAction_" .. theme.key, ab.icon
    )
    if actionBtn then
      actionBtn:SetPoint("RIGHT", blizzardBtn, "LEFT", -8, 0)
      wireSecureActionBtn(actionBtn, ab)
    end
  end

  local w = {
    key = theme.key,
    theme = theme,
    frame = f,
    animFrame = animFrame,
    bgTex = bgTex,
    crestWrap = crestWrap,
    crestInner = crestInner,
    crestTex = crestTex,
    crestGlow = crestGlow,
    signWrap = signWrap,
    signTex = signTex,
    dangleWrap = dangleWrap,
    dangleTex = dangleTex,
    titleText = titleText,
    subtitleText = subtitleText,
    closeBtn = closeBtn,
    blizzardBtn = blizzardBtn,
    skillBar = skillBar,
    skillFill = skillFill,
    skillText = skillText,
    skillTrackW = skillTrackW,
    actionBtn = actionBtn,
    matChips = {},
    workbenchBtns = {},
    workbenchTabList = {},
    workbenchTab = "all",
    cooldownBtn = nil,
    guildAsksBtn = nil,
    _guildAsks = {},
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
    activeMatId = nil,
    craftQty = 1,
    skill = 0,
    maxSkill = 0,
    sessionCrafted = 0,
    lastCraftRecipe = nil,
    anim = {},
  }
  w.onAnimUpdate = function(_, dt)
    dt = min(max(safeNum(dt, 0), 0), 0.05)
    stepWindowAnim(w, dt)
  end
  PS.windows[theme.key] = w

  local hasWorkbench = type(theme.workbench) == "table" and type(theme.workbench.tabs) == "table" and #theme.workbench.tabs > 0
  local hasMatsBar = (not hasWorkbench) and type(theme.matsBar) == "table" and #theme.matsBar > 0

  -- Unified Modern Forever Slate Filter Strip (y = -64..-100, h = 36)
  local stripY = PS.TOP_STRIP_Y or -70
  local searchW = hasMatsBar and 96 or 196
  local sb = x.newFrame("EditBox", "FantasyForceProfSearch_" .. theme.key, f, "SearchBoxTemplate")
    or x.newFrame("EditBox", "FantasyForceProfSearchIn_" .. theme.key, f, "InputBoxTemplate")
  if sb then
    sb:SetSize(searchW, 22)
    sb:SetPoint("TOPLEFT", f, "TOPLEFT", PS.SAFE_L, stripY - 1)
    sb:SetAutoFocus(false)
    local function changed()
      if not ns.btnSkin.searchTyped(w) then return end
      w.listOffset = 0
      pcall(PS.drawWindow, theme.key)
    end
    if sb.HookScript then sb:HookScript("OnTextChanged", changed) else sb:SetScript("OnTextChanged", changed) end
    if sb.HookScript then
      sb:HookScript("OnEscapePressed", function(self) self:ClearFocus() end)
      sb:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)
    end
    w.search = sb
  end

  -- Filter Pills: Ready, Skill-Up, [<Theme Category>], [star] Favs, [Ad], All (exact 310px inner width)
  local catSpec = theme.categoryPill or { id = "cat", label = "Featured", short = "Featured" }
  local hasAd = supportsTradeAd(theme.spell)
  local pillSpecs, pillGap
  if hasWorkbench then
    pillGap = 4
    if hasAd then
      pillSpecs = {
        { key = "ready",    label = "Ready",    w = 78, tip = "Recipes you have reagents in bags to craft right now." },
        { key = "skillups", label = "Skill-Up", w = 66, tip = "Orange, yellow, and green recipes that can raise " .. theme.spell .. "." },
        { key = "fav",      label = "Favs",     w = 66, tip = "Show only your starred favorite recipes for this character." },
        { key = "tradead",  label = "Ad",       w = 50, tip = "Recipes featured in your Trade Ad (/rp ad), even if missing mats." },
        { key = "all",      label = "All",      w = 42, tip = "All known " .. theme.spell .. " recipes." },
      }
    else
      pillSpecs = {
        { key = "ready",    label = "Ready",    w = 78, tip = "Recipes you have reagents in bags to craft right now." },
        { key = "skillups", label = "Skill-Up", w = 66, tip = "Orange, yellow, and green recipes that can raise " .. theme.spell .. "." },
        { key = "fav",      label = "Favs",     w = 66, tip = "Show only your starred favorite recipes for this character." },
        { key = "all",      label = "All",      w = 42, tip = "All known " .. theme.spell .. " recipes." },
      }
    end
  elseif hasMatsBar then
    pillGap = 2
    pillSpecs = {
      { key = "ready",    label = "Ready",                        w = 66, tip = "Recipes you have reagents in bags to craft right now." },
      { key = "skillups", label = "Skill-Up",                     w = 50, tip = "Orange, yellow, and green recipes that can raise " .. theme.spell .. "." },
      { key = "cat",      label = catSpec.short or catSpec.label, w = 42, tip = (catSpec.label or "Category") .. " recipes." },
      { key = "fav",      label = "Favs",                         w = 64, tip = "Show only your starred favorite recipes for this character." },
      { key = "all",      label = "All",                          w = 30, tip = "All known " .. theme.spell .. " recipes." },
    }
  elseif hasAd then
    pillGap = 2
    pillSpecs = {
      { key = "ready",    label = "Ready",                        w = 64, tip = "Recipes you have reagents in bags to craft right now." },
      { key = "skillups", label = "Skill-Up",                     w = 54, tip = "Orange, yellow, and green recipes that can raise " .. theme.spell .. "." },
      { key = "cat",      label = catSpec.short or catSpec.label, w = 48, tip = (catSpec.label or "Category") .. " recipes." },
      { key = "fav",      label = "Favs",                         w = 58, tip = "Show only your starred favorite recipes for this character." },
      { key = "tradead",  label = "Ad",                           w = 42, tip = "Recipes featured in your Trade Ad (/rp ad), even if missing mats." },
      { key = "all",      label = "All",                          w = 34, tip = "All known " .. theme.spell .. " recipes." },
    }
  else
    pillGap = 3
    pillSpecs = {
      { key = "ready",    label = "Ready",                        w = 74, tip = "Recipes you have reagents in bags to craft right now." },
      { key = "skillups", label = "Skill-Up",                     w = 64, tip = "Orange, yellow, and green recipes that can raise " .. theme.spell .. "." },
      { key = "cat",      label = catSpec.short or catSpec.label, w = 56, tip = (catSpec.label or "Category") .. " recipes." },
      { key = "fav",      label = "Favs",                         w = 64, tip = "Show only your starred favorite recipes for this character." },
      { key = "all",      label = "All",                          w = 40, tip = "All known " .. theme.spell .. " recipes." },
    }
  end
  local function onFavClick()
    clickSound()
    local curEff = ns.btnSkin.effectiveSearchFilters(w)
    if curEff == "fav" then
      w.filter = "all"
    else
      w.filter = "fav"
      if #(w.workbenchTabList or {}) > 0 and w.workbenchTab and w.workbenchTab ~= "all" then
        local tabFavs, totalFavs = 0, 0
        for _, rec in ipairs(w.allRecipes or {}) do
          local isF = rec.isFav == true or (ns.btnSkin and ns.btnSkin.isRecipeFavorite and ns.btnSkin.isRecipeFavorite(theme.key, rec))
          if isF then
            totalFavs = totalFavs + 1
            if rec.workbenchTabs and rec.workbenchTabs[w.workbenchTab] then
              tabFavs = tabFavs + 1
            end
          end
        end
        if tabFavs == 0 and totalFavs > 0 then
          w.workbenchTab = "all"
        end
      end
    end
    w.userPickedFilter = true
    ns.btnSkin.noteFilterPick(w)
    w.listOffset = 0
    PS.drawWindow(theme.key)
  end
  local px = PS.SAFE_L + searchW + (hasMatsBar and 5 or 8)
  for _, ps in ipairs(pillSpecs) do
    local b
    if ps.key == "fav" and BS and BS.makeFavFilterBtn then
      b = BS.makeFavFilterBtn(f, ps.w, 24, st.pillIdle, st.pillActive, onFavClick, { slate = true })
      w.favToggleBtn = b
    else
      b = makePill(f, ps.w, 24, ps.label, st, function()
        if ps.key == "fav" then
          onFavClick()
          return
        end
        w.filter = ps.key
        w.userPickedFilter = true
        ns.btnSkin.noteFilterPick(w)
        w.listOffset = 0
        PS.drawWindow(theme.key)
      end, ps.key == "cat" and (catSpec.label or ps.label) or (ps.key == "tradead" and "Trade Ad" or ps.label), ps.tip)
    end
    if b then
      b:SetPoint("TOPLEFT", f, "TOPLEFT", px, stripY)
      w.filterBtns[ps.key] = b
    end
    px = px + ps.w + pillGap
  end

  local wellTop = -108
  local wellH = 470

  -- Left Recipe Pane (x = 14, y = -108, w = 344, h = 470)
  w.leftW, w.leftH = 344, wellH
  local leftWell = x.newFrame("Frame", nil, f)
  leftWell:SetPoint("TOPLEFT", f, "TOPLEFT", 14, wellTop)
  leftWell:SetSize(w.leftW, w.leftH)
  try(leftWell.SetFrameLevel, leftWell, baseLvl + 4)
  paintTray(leftWell, st, { fill = S.leftBg, edge = S.leftEdge })
  try(leftWell.EnableMouseWheel, leftWell, true)
  leftWell:SetScript("OnMouseWheel", function(_, delta) w.catList:Scroll(delta) end)
  w.leftWell = leftWell

  w.listTopY = -8
  if hasWorkbench then
    makeWorkbenchBar(w)
  elseif hasMatsBar then
    for idx, mat in ipairs(theme.matsBar) do
      w.matChips[idx] = makeMatChip(w, mat, idx, #theme.matsBar)
    end
  end

  if BS and BS.makeScrollBar then
    w.leftScroll = BS.makeScrollBar(leftWell, {
      width = 8,
      slate = true,
      edge = S.leftEdge or st.trayEdge,
      thumb = st.accentBar,
      onScroll = function(o)
        if o ~= w.listOffset then
          w.listOffset = o
          PS.drawWindow(theme.key, true)
        end
      end,
    })
  else
    w.leftScroll = ui.scrollBar(leftWell, function(o)
      if o ~= w.listOffset then
        w.listOffset = o
        PS.drawWindow(theme.key, true)
      end
    end)
  end
  if w.leftScroll then
    w.leftScroll:SetPoint("TOPRIGHT", leftWell, "TOPRIGHT", -4, w.listTopY)
    w.leftScroll:SetPoint("BOTTOMRIGHT", leftWell, "BOTTOMRIGHT", -4, 8)
    w.leftScroll:Hide()
  end

  w.leftEmpty = leftWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.leftEmpty:SetTextColor(st.softSilver[1], st.softSilver[2], st.softSilver[3])
  if BS and BS.styleText then BS.styleText(w.leftEmpty, "body") end
  w.leftEmpty:SetPoint("TOPLEFT", leftWell, "TOPLEFT", 14, (w.listTopY or -8) - 14)
  w.leftEmpty:SetWidth(w.leftW - 28)
  w.leftEmpty:SetJustifyH("LEFT")
  w.leftEmpty:Hide()

  for i = 1, PS.LIST_ROWS do
    w.recipeRows[i] = makeRecipeRow(w, i)
  end
  BS.makeCatList(w, { parent = leftWell, x = 6, y = w.listTopY, count = PS.LIST_ROWS, rowH = PS.LIST_ROW_H, gap = PS.LIST_ROW_GAP,
    style = st, sound = clickSound, draw = function(scrollOnly) PS.drawWindow(theme.key, scrollOnly) end })

  -- Right Detail Pane (x = 370, y = -108, w = 456, h = 470, 12px center gutter)
  w.rightW, w.rightH = 456, wellH
  local rightWell = x.newFrame("Frame", nil, f)
  rightWell:SetPoint("TOPLEFT", f, "TOPLEFT", 370, wellTop)
  rightWell:SetSize(w.rightW, w.rightH)
  try(rightWell.SetFrameLevel, rightWell, baseLvl + 4)
  paintTray(rightWell, st, { fill = S.rightBg, edge = S.rightEdge, glowRgb = acc, glowAlpha = 0.08 })
  w.rightWell = rightWell

  -- Airy Open Recipe Header (borderless; NO boxed heroBanner walls!)
  local innerW = w.rightW - 32
  local heroBanner = x.newFrame("Frame", nil, rightWell)
  heroBanner:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -10)
  heroBanner:SetPoint("TOPRIGHT", rightWell, "TOPRIGHT", -16, -10)
  heroBanner:SetHeight(62)
  w.heroBanner = heroBanner

  -- 46x46 Hero Recipe Icon with spring-pop wrapper & additive burst layers
  local iconHost = x.newFrame("Button", nil, heroBanner)
  iconHost:SetSize(46, 46)
  iconHost:SetPoint("TOPLEFT", heroBanner, "TOPLEFT", 0, -6)
  local rc = st.ringRgb or acc
  local burstGlow = makeAddTex(iconHost, PS.GLOW_TEX, "OVERLAY", 4, gc[1], gc[2], gc[3])
  burstGlow:SetPoint("CENTER", iconHost, "CENTER", 0, 0)
  burstGlow:SetSize(56, 56)
  local burstRing = makeAddTex(iconHost, PS.RING_TEX, "OVERLAY", 5, rc[1], rc[2], rc[3])
  burstRing:SetPoint("CENTER", iconHost, "CENTER", 0, 0)
  burstRing:SetSize(46, 46)
  local heroIconWrap = makeBorderedIcon(iconHost, 46, theme.icon)
  heroIconWrap:SetPoint("CENTER", iconHost, "CENTER", 0, 0)
  local burstTwinkle = makeAddTex(iconHost, PS.TWINKLE_TEX, "OVERLAY", 6, 1.00, 0.96, 0.74)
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
      try(GameTooltip.SetText, GameTooltip, w.selectedRecipe.name, 1, 0.90, 0.48)
    end
    try(GameTooltip.Show, GameTooltip)
  end)
  iconHost:SetScript("OnLeave", x.hideTooltip)
  w.heroIconHost = iconHost
  w.heroIconWrap = heroIconWrap
  w.burstGlow, w.burstRing, w.burstTwinkle = burstGlow, burstRing, burstTwinkle

  w.heroName = heroBanner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  w.heroName:SetPoint("TOPLEFT", heroBanner, "TOPLEFT", 58, -1)
  w.heroName:SetWidth(innerW - 166)
  if BS and BS.makeFavStar then
    w.heroFavBtn = BS.makeFavStar(heroBanner, 20, function()
      if not w.selectedRecipe then return end
      clickSound()
      BS.toggleRecipeFavorite(w.theme.key, w.selectedRecipe)
      w._sortDirty = true
      PS.drawWindow(w.theme.key)
    end)
    if w.heroFavBtn then
      w.heroFavBtn:SetPoint("TOPRIGHT", heroBanner, "TOPRIGHT", 0, -3)
    end
  end
  w.heroName:SetJustifyH("LEFT")
  w.heroName:SetTextColor(st.goldTitle[1], st.goldTitle[2], st.goldTitle[3])
  try(w.heroName.SetWordWrap, w.heroName, false)
  if BS and BS.styleText then
    BS.styleText(w.heroName, "heroName", { size = 18, color = st.goldTitle })
  end

  w.diffBadge = makeBadge(heroBanner, 56, 16, st)
  w.diffBadge:SetPoint("TOPLEFT", heroBanner, "TOPLEFT", 58, -43)

  w.availBadge = makeBadge(heroBanner, 84, 16, st)
  w.availBadge:SetPoint("LEFT", w.diffBadge, "RIGHT", 6, 0)

  local adBtn = makePill(heroBanner, 78, 22, "+ Trade Ad", st, function()
    if w.selectedRecipe and ns.rpTradeAd and type(ns.rpTradeAd.toggleRecipe) == "function" then
      ns.rpTradeAd.toggleRecipe(w.theme.spell, w.selectedRecipe.name, w.selectedRecipe.isTradeAd == true)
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

  w.heroSummary = heroBanner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.heroSummary:SetPoint("TOPLEFT", heroBanner, "TOPLEFT", 58, -24)
  w.heroSummary:SetWidth(innerW - 60)
  w.heroSummary:SetJustifyH("LEFT")
  w.heroSummary:SetTextColor(st.softSilver[1], st.softSilver[2], st.softSilver[3])
  try(w.heroSummary.SetWordWrap, w.heroSummary, false)
  if BS and BS.styleText then
    BS.styleText(w.heroSummary, "body", { size = 12, color = st.softSilver })
  end
  if BS and BS.makeFlourishDivider then
    w.flourishDiv = BS.makeFlourishDivider(rightWell, acc)
    w.flourishDiv:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -74)
    w.flourishDiv:SetPoint("TOPRIGHT", rightWell, "TOPRIGHT", -16, -74)
  end
  if BS and BS.makeReqStrip then
    w.reqStrip = BS.makeReqStrip(rightWell, innerW)
    if w.reqStrip then
      w.reqStrip:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -88)
    end
  end

  -- Floating "+1 <Item Name>" Craft Toast (riveted engraved plaque!)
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
      fill = st.trayFill,
      edge = (st.btnPrimary and st.btnPrimary.edge) or { 0.94, 0.80, 0.42, 0.96 },
      text = st.goldTitle,
      label = toastText,
      padX = 28,
      minW = 148,
      maxW = 310,
    })
  else
    local _, te = paintBox(toastWrap, { 0.06, 0.048, 0.040, 0.96 }, { 0.94, 0.80, 0.42, 0.96 })
    toastEdges = te
  end
  try(toastText.SetWordWrap, toastText, false)
  toastWrap:SetAlpha(0)
  toastWrap:Hide()
  w.craftToastWrap, w.craftToast, w.craftToastEdges = toastWrap, toastText, toastEdges

  -- Borderless Spacious Reagents Section (up to 6x 34px rows + mousewheel & slim slate scrollbar)
  local reagentBox = x.newFrame("Frame", nil, rightWell)
  reagentBox:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -88)
  reagentBox:SetSize(innerW, PS.REAGENT_BOX_H)
  try(reagentBox.EnableMouse, reagentBox, true)
  try(reagentBox.EnableMouseWheel, reagentBox, true)
  reagentBox:SetScript("OnMouseWheel", function(_, delta) scrollReagents(w, delta) end)
  local regTitle = reagentBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  regTitle:SetPoint("TOPLEFT", reagentBox, "TOPLEFT", 0, -2)
  regTitle:SetText("Reagents")
  regTitle:SetTextColor(0.576, 0.627, 0.722)
  if BS and BS.styleText then BS.styleText(regTitle, "section", { size = 12, color = { 0.576, 0.627, 0.722 } }) end
  local regStatus = reagentBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  regStatus:SetPoint("TOPRIGHT", reagentBox, "TOPRIGHT", 0, -2)
  regStatus:SetJustifyH("RIGHT")
  if BS and BS.styleText then BS.styleText(regStatus, "chip") end
  w.reagentBox, w.reagentTitle, w.reagentStatus = reagentBox, regTitle, regStatus

  local regScroll = (BS and BS.makeScrollBar) and BS.makeScrollBar(reagentBox, {
    width = 8,
    slate = true,
    edge = S.rightEdge or st.trayEdge,
    thumb = st.accentBar,
    onScroll = function(o)
      if o ~= w.reagentScroll then
        w.reagentScroll = o
        PS.drawWindow(theme.key)
      end
    end,
  }) or nil
  if regScroll then
    regScroll:SetPoint("TOPRIGHT", reagentBox, "TOPRIGHT", 0, -24)
    regScroll:SetPoint("BOTTOMRIGHT", reagentBox, "BOTTOMRIGHT", 0, 2)
    regScroll:Hide()
    w.reagentScrollTrack = regScroll
    w.reagentScrollThumb = regScroll._ffScrollSkin and regScroll._ffScrollSkin.thumb or nil
  else
    local regTrack = x.newFrame("Frame", nil, reagentBox)
    regTrack:SetSize(8, 180)
    regTrack:SetPoint("TOPRIGHT", reagentBox, "TOPRIGHT", 0, -24)
    paintBox(regTrack, { 0.047, 0.059, 0.078, 0.94 }, { 0.157, 0.184, 0.243, 0.88 })
    try(regTrack.EnableMouse, regTrack, true)
    try(regTrack.EnableMouseWheel, regTrack, true)
    regTrack:SetScript("OnMouseWheel", function(_, delta) scrollReagents(w, delta) end)
    local regThumb = regTrack:CreateTexture(nil, "ARTWORK")
    regThumb:SetSize(6, 36)
    regThumb:SetPoint("TOP", regTrack, "TOP", 0, -1)
    ui.paint(regThumb, st.accentBar)
    regTrack:Hide()
    w.reagentScrollTrack, w.reagentScrollThumb = regTrack, regThumb
  end

  for i = 1, PS.MAX_REAGENTS do
    w.reagentRows[i] = makeReagentRow(w, i)
  end

  -- 1px #283040 hairline above Docked Bottom Craft Bar
  local craftDiv = rightWell:CreateTexture(nil, "BORDER")
  craftDiv:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -374)
  craftDiv:SetPoint("TOPRIGHT", rightWell, "TOPRIGHT", -16, -374)
  craftDiv:SetHeight(1)
  ui.paint(craftDiv, S.craftRule or st.bannerRule)
  w.craftDivider = craftDiv

  -- Docked Bottom Craft Bar: optional Target Picker above + flat [-] [1] [+] [Max] stepper left + Hero Craft & Craft All right
  local ctrlBox = x.newFrame("Frame", nil, rightWell)
  ctrlBox:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -384)
  ctrlBox:SetSize(innerW, 40)
  w.ctrlBox = ctrlBox

  local qtyRow = x.newFrame("Frame", nil, ctrlBox)
  qtyRow:SetPoint("TOPLEFT", ctrlBox, "TOPLEFT", 0, 0)
  qtyRow:SetSize(136, 38)
  w.qtyRow = qtyRow

  w.qtyMinusBtn = makeCraftBtn(qtyRow, 26, 34, "-", st.btnBronze, function()
    setCraftQty(w, (w.craftQty or 1) - 1)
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

  local qtyBox = x.newFrame("EditBox", "FantasyForceProfQty_" .. theme.key, qtyBoxWrap)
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
    PS.craft(w.selectedRecipe, w.craftQty, theme.key)
  end)
  qtyBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  w.qtyInput = qtyBox

  w.qtyPlusBtn = makeCraftBtn(qtyRow, 26, 34, "+", st.btnBronze, function()
    setCraftQty(w, (w.craftQty or 1) + 1)
  end, "Increase quantity")
  w.qtyPlusBtn:SetPoint("LEFT", qtyBoxWrap, "RIGHT", 3, 0)

  w.qtyMaxBtn = makeCraftBtn(qtyRow, 40, 34, "Max", st.btnBronze, function()
    local r = w.selectedRecipe
    if r and r.numAvailable > 0 then setCraftQty(w, r.numAvailable) end
  end, "Max", "Set quantity to maximum craftable from your bags.")
  w.qtyMaxBtn:SetPoint("LEFT", w.qtyPlusBtn, "RIGHT", 4, 0)

  w.maxQtyText = qtyRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.maxQtyText:SetPoint("LEFT", w.qtyMaxBtn, "RIGHT", 4, 0)
  w.maxQtyText:SetTextColor(st.softSilver[1], st.softSilver[2], st.softSilver[3])
  w.maxQtyText:Hide()

  local ctaW = 136
  w.halfBtnW = ctaW
  w.fullBtnW = innerW
  local oneW = theme.singleCraft and innerW or ctaW
  w.craftOneBtn = makeCraftBtn(ctrlBox, oneW, 38, theme.singleCraft and theme.verb or (theme.verb .. " 1"), st.btnPrimary, function()
    PS.craft(w.selectedRecipe, w.craftQty or 1, theme.key)
  end, theme.verb, theme.verb .. " the selected " .. theme.spell .. " recipe.", nil, nil, true)
  w.craftOneBtn:SetPoint("BOTTOMLEFT", ctrlBox, "BOTTOMLEFT", theme.singleCraft and 0 or 144, 0)
  if BS and BS.attachSecureOverlay then
    BS.attachSecureOverlay(f, w.craftOneBtn, "FantasyForceProfCraftOpen_" .. theme.key, {
      clicks = "AnyUp",
      attrs = { type = "spell", spell = theme.spell },
      preClick = function()
        if type(ns.ff) == "table" then ns.ff._inSecureClick = true end
        if BS and BS.releaseProfessions then BS.releaseProfessions() end
        if BS and BS.clearBlizzardWanted then BS.clearBlizzardWanted() end
        PS.session.blizzardFallback = false
      end,
      postClick = function() if type(ns.ff) == "table" then ns.ff._inSecureClick = false end end,
      shouldShow = function()
        local isLive = PS.session.open and PS.session.key == theme.key
        local isDead = BS and BS.isPlayerDead and BS.isPlayerDead()
        return (not isLive) and (not isDead) and (not inCombat()) and ctrlBox:IsShown() and w.craftOneBtn:IsShown()
      end,
      onCombatClick = function()
        local isLive = PS.session.open and PS.session.key == theme.key
        local isDead = BS and BS.isPlayerDead and BS.isPlayerDead()
        if not isLive and not isDead and inCombat() and print_ then
          print_("Open " .. theme.spell .. " waits until combat ends.")
        end
      end,
      dragHandles = { drag, signWrap },
    })
  end

  w.craftAllBtn = makeCraftBtn(ctrlBox, ctaW, 38, "Craft All", st.btnEmerald, function()
    local r = w.selectedRecipe
    if r and r.numAvailable > 0 then
      PS.craft(r, r.numAvailable, theme.key)
    end
  end, "Craft All", "Craft as many as your current bag materials allow.", nil, nil, true)
  w.craftAllBtn:SetPoint("BOTTOMRIGHT", ctrlBox, "BOTTOMRIGHT", 0, 0)
  if heroActionInCtrl then
    local ab = theme.actionBtn
    local compactAct = x.newFrame("Button", nil, rightWell)
    if compactAct then
      compactAct:SetSize(22, 22)
      compactAct:SetPoint("BOTTOMRIGHT", rightWell, "BOTTOMRIGHT", -14, 12)
      compactAct._styleOn = st.btnAction
      local ic = compactAct:CreateTexture(nil, "ARTWORK")
      ic:SetSize(16, 16)
      ic:SetPoint("CENTER", compactAct, "CENTER", 0, 0)
      ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      ic:SetTexture(ab.icon or "Interface\\Icons\\Spell_Holy_GreaterHeal")
      compactAct.iconTex = ic
      if BS then
        BS.skinButton(compactAct, {
          kind = "button",
          slate = true,
          hero = false,
          fill = st.btnAction.fill,
          edge = st.btnAction.edge,
          text = st.btnAction.text,
          icon = ic,
        })
      else
        compactAct.bg, compactAct.edges = paintBox(compactAct, st.btnAction.fill, st.btnAction.edge)
      end
      wireSecureActionBtn(compactAct, ab)
      w.actionBtn = compactAct
      w.compactFooterAction = true
    end
  end
  if theme.singleCraft then
    qtyRow:Hide()
    w.craftAllBtn:Hide()
  end
  TGT.buildPicker(w, ctrlBox, baseLvl, drag, signWrap)

  -- Standalone Secure "Open <Prof>" Overlay (shown when opened via /ff command with no active session)
  local standBox = x.newFrame("Frame", nil, rightWell)
  standBox:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -88)
  standBox:SetSize(innerW, 248)
  if BS and BS.skinSlatePane then
    BS.skinSlatePane(standBox, { fill = S.reagentBg, edge = S.rightEdge })
  else
    paintBox(standBox, { 0.047, 0.059, 0.078, 0.96 }, { 0.157, 0.184, 0.243, 0.96 })
  end
  local standMsg = standBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  standMsg:SetPoint("TOP", standBox, "TOP", 0, -56)
  standMsg:SetWidth(innerW - 48)
  standMsg:SetJustifyH("CENTER")
  standMsg:SetText(hasWorkbench
    and ("Open " .. theme.spell .. " to browse and craft recipes.")
    or ("Live bag materials are tracked above.\nOpen " .. theme.spell .. " to browse and craft recipes."))
  standMsg:SetTextColor(st.ivory[1], st.ivory[2], st.ivory[3])
  if BS and BS.styleText then BS.styleText(standMsg, "body", { color = st.ivory }) end
  local openProfBtn = makeCraftBtn(
    standBox, 204, 38, "Open " .. theme.spell, st.btnPrimary,
    nil, "Open " .. theme.spell, "Casts " .. theme.spell .. " to open your recipes inside " .. theme.title .. ".",
    "FantasyForceOpenProf_" .. theme.key, nil, true
  )
  openProfBtn:SetPoint("BOTTOM", standBox, "BOTTOM", 0, 46)
  if BS and BS.attachSecureOverlay then
    BS.attachSecureOverlay(f, openProfBtn, "FantasyForceOpenProf_" .. theme.key, {
      clicks = "AnyUp",
      attrs = { type = "spell", spell = theme.spell },
      preClick = function()
        if type(ns.ff) == "table" then ns.ff._inSecureClick = true end
        if BS and BS.releaseProfessions then BS.releaseProfessions() end
        if BS and BS.clearBlizzardWanted then BS.clearBlizzardWanted() end
        PS.session.blizzardFallback = false
      end,
      postClick = function() if type(ns.ff) == "table" then ns.ff._inSecureClick = false end end,
      shouldShow = function() return standBox:IsShown() and not (BS and BS.isPlayerDead and BS.isPlayerDead()) end,
      onCombatClick = function()
        if inCombat() then
          if print_ then print_("Open " .. theme.spell .. " waits until combat ends.") end
        elseif BS and BS.isPlayerDead and BS.isPlayerDead() then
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

  -- Active Craft Progress Bar (Director Note 1: textured BarFill.tga via BS.skinBar!)
  w.progressTrackW = innerW
  local progressTrack = x.newFrame("Frame", nil, rightWell)
  progressTrack:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -344)
  progressTrack:SetSize(w.progressTrackW, 24)
  local progressFill = progressTrack:CreateTexture(nil, "BACKGROUND", nil, -3)
  progressFill:Hide()
  local progressGlow = makeAddTex(progressTrack, PS.GLOW_TEX, "BACKGROUND", -2, gc[1], gc[2], gc[3])
  progressGlow:SetPoint("CENTER", progressTrack, "LEFT", 24, 0)
  progressGlow:SetSize(96, 34)
  local progressText = progressTrack:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  progressText:SetPoint("CENTER", progressTrack, "CENTER", 0, 0)
  progressText:SetText("Ready")
  progressText:SetTextColor(st.ivory[1], st.ivory[2], st.ivory[3])
  if BS and BS.styleText then BS.styleText(progressText, "chip") end
  if BS and BS.skinBar then
    local pk = BS.skinBar(progressTrack, progressFill, {
      slate = true,
      fillColor = st.progFill,
      edgeColor = S.rightEdge or st.trayEdge,
      sparkColor = st.glowRgb or acc,
      label = progressText,
    })
    w.progressTrackW = pk and pk:GetTrackWidth() or (innerW - 2)
    BS.setBarProgress(progressTrack, 0, { hide = true })
  else
    paintBox(progressTrack, { 0.047, 0.059, 0.078, 0.96 }, { 0.157, 0.184, 0.243, 0.96 })
    progressFill:SetPoint("TOPLEFT", progressTrack, "TOPLEFT", 1, -1)
    progressFill:SetPoint("BOTTOMLEFT", progressTrack, "BOTTOMLEFT", 1, 1)
    progressFill:SetWidth(2)
    ui.paint(progressFill, st.progFill)
    progressFill:Hide()
  end
  w.progressTrack, w.progressFill, w.progressGlow, w.progressText = progressTrack, progressFill, progressGlow, progressText

  -- 1-click Track Missing Mats button (replaces idle "Missing reagents in bags" bar cleanly)
  local trackBtn = makeCraftBtn(rightWell, innerW, 24, "Track Missing Mats", st.btnBronze, function()
    if w.selectedRecipe then
      clickSound()
      toggleRecipeTrackMats(w, w.selectedRecipe)
      updateProgressIdle(w)
    end
  end)
  if trackBtn then
    trackBtn:SetPoint("TOPLEFT", rightWell, "TOPLEFT", 16, -344)
    local tbHook = trackBtn.HookScript or trackBtn.SetScript
    tbHook(trackBtn, "OnEnter", function(self)
      if not GameTooltip then return end
      local r = w.selectedRecipe
      try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_TOP")
      if self._tracked then
        try(GameTooltip.SetText, GameTooltip, "Tracking Mats", 0.56, 0.96, 0.68)
        try(GameTooltip.AddLine, GameTooltip, "Click to remove " .. (r and r.name or "this recipe") .. " from your Mats tracker.", 0.92, 0.88, 0.80, true)
      else
        try(GameTooltip.SetText, GameTooltip, "Track Missing Mats", 1.00, 0.90, 0.48)
        try(GameTooltip.AddLine, GameTooltip, "Adds missing reagents for " .. (r and r.name or "this recipe") .. " to your Mats tracker by the quest tracker.", 0.92, 0.88, 0.80, true)
      end
      try(GameTooltip.Show, GameTooltip)
    end)
    tbHook(trackBtn, "OnLeave", x.hideTooltip)
    trackBtn:Hide()
  end
  w.trackMatsBtn = trackBtn

  -- Clean centered session footer text cleanly below the docked craft bar
  local footInset = w.compactFooterAction and 42 or 16
  w.sessionPlaqueW = w.rightW - footInset * 2
  w.sessionText = rightWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  w.sessionText:SetPoint("BOTTOMLEFT", rightWell, "BOTTOMLEFT", footInset, 14)
  w.sessionText:SetPoint("BOTTOMRIGHT", rightWell, "BOTTOMRIGHT", -footInset, 14)
  w.sessionText:SetJustifyH("CENTER")
  try(w.sessionText.SetWordWrap, w.sessionText, false)
  w.sessionText:SetTextColor(st.softSilver[1], st.softSilver[2], st.softSilver[3])
  if BS and BS.styleText then
    BS.styleText(w.sessionText, "chip", { color = st.softSilver })
  end
  updateSessionPlaque(w)

  -- Build pluggable themed FX textures (0 idle CPU)
  buildThemeFx(w, theme, baseLvl)

  -- Stop animations immediately when hidden (0 idle CPU!)
  f:HookScript("OnHide", function()
    w.batch = nil
    w._lastBatchText = nil
    TGT.closeMenu(w)
    w._cdTickGen = (w._cdTickGen or 0) + 1
    w._cdTickActive = false
    w._cdTickDue = nil
    PS.resetAnims(theme.key)
    if PS.session.open and PS.session.key == theme.key and not w.closing then
      w.folded = true
      pcall(PS.placeReopenIcon)
    end
  end)

  -- ESC closes cleanly via override binding (NEVER UISpecialFrames!)
  if ui.closeOnEscape then
    ui.closeOnEscape(f, true, function()
      if w.targetMenu and w.targetMenu:IsShown() then
        TGT.closeMenu(w)
        return
      end
      PS.closeSession(theme.key)
    end)
  end
  if BS and BS.addResizeGrip then
    BS.addResizeGrip(f, "prof_" .. theme.key, { offsetX = -10, offsetY = 10 })
  end
  if BS and BS.attachProfTabs then
    w.profTabs = BS.attachProfTabs(f, theme.key, {
      offsetX = 0,
      startY = BS.PROF_TABS_Y or PS.PROF_TABS_Y,
      dragHandles = { drag, signWrap },
      legacyPosKey = posKey,
      close = function() PS.closeSession(theme.key) end,
      hide = function() PS.close(theme.key, true) end,
    })
  end

  return w
end

-- ---------------------------------------------------------- Drawing & State Sync --
function recipeMatches(r, filter, q, wbTab) -- (local: showRecipe's)
  if wbTab and wbTab ~= "all" then
    if not (r.workbenchTabs and r.workbenchTabs[wbTab]) then return false end
  end
  if filter == "ready" and r.numAvailable <= 0 then return false end
  if filter == "skillups" and not r.isSkillUp then return false end
  if filter == "cat" and not r.isCategory then return false end
  if filter == "fav" and r.isFav ~= true then return false end
  if filter == "tradead" and not r.isTradeAd then return false end
  if q ~= "" then
    local sk = r._searchKey
    if not sk then PS.rebuildSearchKey(r); sk = r._searchKey or "" end
    if sk:find(q, 1, true) == nil then return false end
  end
  return true
end

function PS._drawRecipeRows(w, st, sel, vis, inAdTab, upW)
  local list = w.catList
  local maxOff = list.maxOff
  if w.leftScroll then
    if type(w.leftScroll.SetRange) == "function" then
      w.leftScroll:SetRange(list:Range())
    elseif maxOff > 0 then
      w.leftScroll:SetMinMaxValues(0, maxOff)
      w.leftScroll:SetValue(w.listOffset)
      if not w.leftScroll:IsShown() then w.leftScroll:Show() end
    else
      if w.leftScroll:IsShown() then w.leftScroll:Hide() end
    end
  end
  local rowW = maxOff > 0 and (w.leftW - 22) or (w.leftW - 12)
  local shown, nums, itemW, nested = list:Place(rowW)
  local rw = itemW or rowW
  local BS = ns.btnSkin
  local adSt = tradeAdStyle()
  for i = 1, PS.LIST_ROWS do
    local row = w.recipeRows[i]
    local r = shown[i]
    if r then
      row.recipe = r
      BS.setWidthIf(row, rw)
      local picked = (sel and r.name == sel.name) and true or false
      local isAd = (r.isTradeAd == true)
      local craftable = (r.numAvailable > 0)
      if picked then
        if not row.pickFill:IsShown() then row.pickFill:Show() end
        if not row.pickBar:IsShown() then row.pickBar:Show() end
      else
        if row.pickFill:IsShown() then row.pickFill:Hide() end
        if row.pickBar:IsShown() then row.pickBar:Hide() end
      end
      if row.adFill then
        if isAd and inAdTab and not picked then
          if not row.adFill:IsShown() then row.adFill:Show() end
        elseif row.adFill:IsShown() then
          row.adFill:Hide()
        end
      end
      if row.adBar then
        if isAd then
          local ba = (inAdTab or picked) and 0.90 or 0.40
          if row.adBar._ffA ~= ba then row.adBar._ffA = ba; row.adBar:SetAlpha(ba) end
          if not row.adBar:IsShown() then row.adBar:Show() end
        elseif row.adBar:IsShown() then
          row.adBar:Hide()
        end
      end
      local baseBg = (nums[i] % 2 == 1) and st.rowOdd or st.rowEven
      ui.paint(row.bg, (BS and BS.nestedRowColor) and BS.nestedRowColor(baseBg, nested) or baseBg)

      -- Left 3x14 vertical difficulty color pip + crisp single-line ivory name
      if BS and BS.setDiffPip then
        BS.setDiffPip(row, r.skillType, craftable, picked)
      end

      -- Keep hidden legacy fields updated for nil-safety with existing callers
      setTexIfChanged(row.icon.tex, r.icon or w.theme.icon)
      if row.icon:IsShown() then row.icon:Hide() end
      local dInfo = st.diff[r.skillType] or st.diff.trivial
      BS.setTextIf(row.sub, r.summary or dInfo.label)
      if row.sub:IsShown() then row.sub:Hide() end

      -- Right side (bare count -> flat muted AD badge -> hover/fav star)
      local rightUsed = 8
      if craftable then
        local cTxt = tostring(r.numAvailable)
        BS.setTextIf(row.badge.label, cTxt)
        if picked then
          BS.setColorIf(row.badge.label, 1.00, 1.00, 1.00)
        else
          BS.setColorIf(row.badge.label, 0.604, 0.643, 0.722)
        end
        local sw = safeNum(try(row.badge.label.GetStringWidth, row.badge.label), #cTxt * 7)
        local bw = max(16, min(36, ceil(sw + 4)))
        BS.setWidthIf(row.badge, bw)
        BS.setPointIf(row.badge, "RIGHT", row, "RIGHT", -rightUsed, 0)
        if row.badge._ffA ~= 1.0 then row.badge._ffA = 1.0; row.badge:SetAlpha(1.0) end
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
        local isFav = (r.isFav == true)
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
      BS.setTextIf(row.name, r.name)
      if not row:IsShown() then row:Show() end
    else
      row.recipe = nil
      if row:IsShown() then row:Hide() end
    end
  end
end

local function loadCachedRecipes(w)
  if not (w and w.theme and ns.btnSkin and ns.btnSkin.loadProfCache) then return false end
  local cached = ns.btnSkin.loadProfCache(w.theme.key, w.theme.spell)
  if not (cached and type(cached.recipes) == "table" and #cached.recipes > 0) then
    w.allRecipes = {}
    w._isCached = false
    w._lastScanAt = nil
    w._lastRawCount = 0
    return false
  end
  local list = {}
  for idx, raw in ipairs(cached.recipes) do
    raw.index = raw.index or idx
    raw.api = raw.api or "cached"
    list[#list + 1] = enrichRecipe(raw, w.theme)
  end
  list = ns.btnSkin.tagCategories(list)
  tagTradeAdRecipes(w.theme.spell, list)
  if ns.btnSkin.countFavorites then
    ns.btnSkin.countFavorites(w.theme.key, list)
  end
  local sk = safeNum(cached.skill, 0)
  local msk = safeNum(cached.maxSkill, 0)
  if msk <= 0 and ns.btnSkin.skillRank then
    local sr, sm = ns.btnSkin.skillRank(w.theme.spell)
    if sr and sm and sm > 0 then sk, msk = sr, sm end
  end
  PS.sortRecipes(list, sk, msk)
  w.allRecipes = list
  if sk > 0 or msk > 0 then w.skill, w.maxSkill = sk, msk end
  w._isCached = true
  w._sortDirty = false
  w._lastScanAt = nil
  w._lastRawCount = #list
  w._freshCountCache = cached.countCache
  w._freshCountAt = nowTime()
  return true
end

local function stopCooldownTick(w)
  if not w then return end
  w._cdTickGen = (w._cdTickGen or 0) + 1
  w._cdTickActive = false
  w._cdTickDue = nil
end

local function applyCooldownPill(w, cdInfo)
  if not (w and w.cooldownBtn) then return false end
  local st = w.theme.style
  local cdShown = false
  if cdInfo then
    local cdText = cdInfo.ready and (cdInfo.label .. ": READY") or (cdInfo.label .. " " .. formatCooldown(cdInfo.remaining))
    local cdSt = cdInfo.ready and (st.cdReady or BASE_STYLE.cdReady) or (st.cdWait or BASE_STYLE.cdWait)
    if ns.btnSkin.setTextIf(w.cooldownBtn.label, cdText) or not w.cooldownBtn._ffW then
      local sw = safeNum(try(w.cooldownBtn.label.GetStringWidth, w.cooldownBtn.label), #cdText * 6.5)
      local cw = max(92, min(142, ceil(sw + 18)))
      ns.btnSkin.setWidthIf(w.cooldownBtn, cw)
    end
    if w.cooldownBtn._ffBtnSkin and ns.btnSkin then
      ns.btnSkin.setButtonStyle(w.cooldownBtn, cdSt, true)
    else
      paintColor(w.cooldownBtn.bg, cdSt.fill)
      for _, e in ipairs(w.cooldownBtn.edges or {}) do paintColor(e, cdSt.edge) end
      w.cooldownBtn.label:SetTextColor(cdSt.text[1], cdSt.text[2], cdSt.text[3])
    end
    w.cooldownBtn._cdInfo = cdInfo
    w.cooldownBtn:Show()
    cdShown = true
  else
    w.cooldownBtn._cdInfo = nil
    w.cooldownBtn:Hide()
  end
  if w.guildAsksBtn and w.guildAsksBtn:IsShown() then
    if cdShown then
      ns.btnSkin.setPointIf(w.guildAsksBtn, "RIGHT", w.cooldownBtn, "LEFT", -6, 0)
    else
      ns.btnSkin.setPointIf(w.guildAsksBtn, "TOPRIGHT", w.frame, "TOPRIGHT", -(PS.WIN_W - PS.SAFE_R), PS.TOP_STRIP_Y or -70)
    end
  end
  return cdShown
end

local function scheduleCooldownTick(w, cdInfo)
  if not (w and w.frame and w.frame:IsShown() and w.cooldownBtn) then
    stopCooldownTick(w)
    return
  end
  local rem = (type(cdInfo) == "table" and not cdInfo.ready) and safeNum(cdInfo.remaining, 0) or 0
  if rem <= 0 then
    stopCooldownTick(w)
    return
  end
  local delay
  if rem < 1.0 then
    delay = max(0.25, rem + 0.05)
  elseif rem <= 65 then
    delay = 1.0
  elseif rem <= 3660 then
    delay = min(15.0, max(1.0, rem - 60))
  else
    delay = min(30.0, max(1.0, rem - 3600))
  end
  local due = nowTime() + delay
  if w._cdTickActive and w._cdTickDue and w._cdTickDue <= due + 0.05 then
    return
  end
  w._cdTickGen = (w._cdTickGen or 0) + 1
  local gen = w._cdTickGen
  local tk = w.theme.key
  w._cdTickActive = true
  w._cdTickDue = due
  after(delay, function()
    if w._cdTickGen ~= gen then return end
    w._cdTickActive = false
    w._cdTickDue = nil
    if not (w.frame and w.frame:IsShown()) then return end
    PS.tickCooldown(tk)
  end)
end

function PS.tickCooldown(key)
  local w = key and PS.windows[normKey(key)] or PS.window
  if not (w and w.frame and w.frame:IsShown() and w.cooldownBtn) then
    stopCooldownTick(w)
    return
  end
  local cdNow = nowTime()
  local cdInfo = PS.readCooldown(w.theme.key, w._cdRecipes or w.allRecipes, nil)
  w._cdCache = cdInfo
  w._cdCacheAt = cdNow
  applyCooldownPill(w, cdInfo)
  scheduleCooldownTick(w, cdInfo)
end

function PS.drawWindow(key, scrollOnly)
  local w = key and PS.windows[normKey(key)] or PS.window
  if not (w and w.frame and w.frame:IsShown()) then return end
  local st = w.theme.style
  if scrollOnly and w._listBuilt then
    PS._drawRecipeRows(w, st, w.selectedRecipe, w.visibleRecipes or {}, (w._lastEffFilter or w.filter) == "tradead", w._lastUpW or 0)
    return
  end
  local live = (PS.session.open and PS.session.key == w.theme.key)
  if not live and not w._isCached and #(w.allRecipes or {}) == 0 then
    loadCachedRecipes(w)
  end

  -- 1. Top Strip: Role-Tailored Workbench Strip (tabs + cooldown + guild asks) OR Live Stock Strip (Smelting)
  local freshCache = (w._freshCountCache and w._freshCountAt and (nowTime() - w._freshCountAt) <= 0.05) and w._freshCountCache or nil
  local hasWb = #(w.workbenchTabList or {}) > 0
  local initQ = ns.btnSkin.searchText(w)
  local _, initEffWb = ns.btnSkin.effectiveSearchFilters(w, initQ, hasWb)
  if hasWb then
    local curTab = initEffWb or "all"
    for _, tb in ipairs(w.workbenchTabList) do
      local isAct = (tb.tabId == curTab)
      stylePill(tb, isAct, st, tb.tabId == "all")
    end
    local cdNow = nowTime()
    local cdInfo = w._cdCache
    if not w._cdCacheAt or (cdNow - w._cdCacheAt) >= 2.0 then
      cdInfo = PS.readCooldown(w.theme.key, w._cdRecipes or w.allRecipes, freshCache)
      w._cdCache = cdInfo
      w._cdCacheAt = cdNow
    end
    local cdShown = applyCooldownPill(w, cdInfo)
    scheduleCooldownTick(w, cdInfo)
    local asks = PS.guildAsks(w.theme.key)
    w._guildAsks = asks
    if w.guildAsksBtn then
      if #asks > 0 then
        local aText = "Guild Asks: " .. tostring(#asks)
        local aSt = st.asksBadge or BASE_STYLE.asksBadge
        if ns.btnSkin.setTextIf(w.guildAsksBtn.label, aText) or not w.guildAsksBtn._ffW then
          local sw = safeNum(try(w.guildAsksBtn.label.GetStringWidth, w.guildAsksBtn.label), #aText * 6.5)
          local aw = max(84, min(116, ceil(sw + 16)))
          ns.btnSkin.setWidthIf(w.guildAsksBtn, aw)
        end
        if cdShown and w.cooldownBtn then
          ns.btnSkin.setPointIf(w.guildAsksBtn, "RIGHT", w.cooldownBtn, "LEFT", -6, 0)
        else
          ns.btnSkin.setPointIf(w.guildAsksBtn, "TOPRIGHT", w.frame, "TOPRIGHT", -(PS.WIN_W - PS.SAFE_R), PS.TOP_STRIP_Y or -70)
        end
        if w.guildAsksBtn._ffBtnSkin and ns.btnSkin then
          ns.btnSkin.setButtonStyle(w.guildAsksBtn, aSt, true)
        else
          paintColor(w.guildAsksBtn.bg, aSt.fill)
          for _, e in ipairs(w.guildAsksBtn.edges or {}) do paintColor(e, aSt.edge) end
          w.guildAsksBtn.label:SetTextColor(aSt.text[1], aSt.text[2], aSt.text[3])
        end
        w.guildAsksBtn:Show()
      else
        w.guildAsksBtn:Hide()
      end
    end
  elseif #w.matChips > 0 then
    local counts = PS.matCounts(w.theme.key, freshCache)
    w._lastMatCounts = counts
    for _, chip in ipairs(w.matChips) do
      local cnt = counts[chip.matId] or 0
      local cs = (w.activeMatId == chip.matId) and st.matPicked
        or (cnt > 0 and st.matReady or st.matEmpty)
      if chip._ffBtnSkin and ns.btnSkin then
        ns.btnSkin.setButtonStyle(chip, cs, (w.activeMatId == chip.matId) or (cnt > 0))
      else
        paintColor(chip.bg, cs.fill)
        for _, e in ipairs(chip.edges or {}) do paintColor(e, cs.edge) end
      end
      ns.btnSkin.setColorIf(chip.nameText, cs.text[1], cs.text[2], cs.text[3])
      ns.btnSkin.setTextIf(chip.countText, tostring(cnt))
      ns.btnSkin.setColorIf(chip.countText, cs.count[1], cs.count[2], cs.count[3])
      local _, _, _, _, _, liveIcon = getItemInfoSafe(chip.matId)
      setTexIfChanged(chip.icon.tex, liveIcon or chip.mat.icon or x.QUESTION_ICON)
      setDesatIfChanged(chip.icon.tex, cnt == 0)
    end
  end

  -- 2. Skill Progress Bar, Blizzard UI button & Action button combat guard
  local skill, maxSkill = w.skill or 0, w.maxSkill or 0
  if maxSkill <= 0 and ns.btnSkin and ns.btnSkin.skillRank then
    local sr, sm = ns.btnSkin.skillRank(w.theme.spell)
    if sr and sm and sm > 0 then skill, maxSkill = sr, sm end
  end
  if maxSkill > 0 then
    ns.btnSkin.setTextIf(w.skillText, tostring(skill) .. " / " .. tostring(maxSkill))
    local pct = max(0.02, min(1.0, skill / maxSkill))
    if w.skillBar and w.skillBar._ffBarSkin and ns.btnSkin then
      ns.btnSkin.setBarProgress(w.skillBar, pct, { trackW = w.skillTrackW })
    else
      w.skillFill:SetWidth(max(2, floor((w.skillTrackW or 134) * pct + 0.5)))
      w.skillFill:Show()
    end
    ns.btnSkin.noteSkill(w.skillBar, skill)
  else
    ns.btnSkin.setTextIf(w.skillText, w.theme.spell)
    if w.skillBar and w.skillBar._ffBarSkin and ns.btnSkin then
      ns.btnSkin.setBarProgress(w.skillBar, 0, { hide = true })
    else
      w.skillFill:Hide()
    end
  end
  if w.blizzardBtn then
    if live then w.blizzardBtn:Show() else w.blizzardBtn:Hide() end
  end
  if w.actionBtn then
    if w.compactFooterAction then
      if live then w.actionBtn:Show() else w.actionBtn:Hide() end
    end
    setBtnEnabled(w.actionBtn, not inCombat(), st.btnDisabled)
  end

  -- 3. Filter Pills + Visible Recipes
  local hasAd = supportsTradeAd(w.theme.spell)
  local prevAdCount = w._lastAdCount
  local adCount, _, adChanged = tagTradeAdRecipes(w.theme.spell, w.allRecipes)
  local favCount = (ns.btnSkin and ns.btnSkin.countFavorites) and ns.btnSkin.countFavorites(w.theme.key, w.allRecipes) or 0
  if #(w.allRecipes or {}) > 1 and (w._sortDirty ~= false or adChanged or prevAdCount ~= adCount) then
    PS.sortRecipes(w.allRecipes, skill, maxSkill)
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
  local effFilter, effWbTab = ns.btnSkin.effectiveSearchFilters(w, q, hasWb)
  w._lastEffFilter = effFilter
  if hasWb and effWbTab ~= initEffWb then
    local curTab = effWbTab or "all"
    for _, tb in ipairs(w.workbenchTabList) do
      stylePill(tb, tb.tabId == curTab, st, tb.tabId == "all")
    end
  end
  if w.filterBtns.ready and w.filterBtns.ready.label then
    ns.btnSkin.setTextIf(w.filterBtns.ready.label, readyCount > 0 and ("Ready (" .. readyCount .. ")") or "Ready")
  end
  if w.favToggleBtn and ns.btnSkin and ns.btnSkin.setFavFilterBtn then
    ns.btnSkin.setFavFilterBtn(w.favToggleBtn, effFilter == "fav", favCount, st.pillIdle, st.pillActive)
  elseif w.filterBtns.fav and w.filterBtns.fav.label then
    ns.btnSkin.setTextIf(w.filterBtns.fav.label, favCount > 0 and ("Favs (" .. favCount .. ")") or "Favs")
  end
  if w.filterBtns.tradead and w.filterBtns.tradead.label then
    ns.btnSkin.setTextIf(w.filterBtns.tradead.label, adCount > 0 and ("Ad (" .. adCount .. ")") or "Ad")
  end
  for fk, btn in pairs(w.filterBtns) do
    if btn ~= w.favToggleBtn then
      stylePill(btn, effFilter == fk, st)
    end
  end

  local vis = {}
  for _, r in ipairs(w.allRecipes or {}) do
    if recipeMatches(r, effFilter, q, effWbTab) then
      vis[#vis + 1] = r
    end
  end
  w.visibleRecipes = vis

  local list = w.catList
  list:Set(vis, q)
  local function isPicked(r) return r.name == w.pickedKey end
  local viewFilter = (q ~= "" or w.userPickedFilter) and effFilter or "auto"
  local sel = ns.btnSkin.pickedRecipe(w, vis, w.allRecipes, isPicked,
    viewFilter .. "\n" .. q .. "\n" .. (effWbTab or ""))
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
      w.leftEmpty:SetText(dead and ("No saved recipes yet. Resurrect and open " .. w.theme.spell .. " once to cache them.") or ("Cast " .. w.theme.spell .. " to load your recipes."))
    elseif q ~= "" then
      w.leftEmpty:SetText("No recipes match '" .. q .. "'.")
    elseif effWbTab and effWbTab ~= "all" and effFilter == "ready" then
      w.leftEmpty:SetText("No craftable recipes in this tab. Click All to browse.")
    elseif effFilter == "ready" then
      w.leftEmpty:SetText("No craftable recipes in bags. Click All to browse.")
    elseif effFilter == "fav" then
      w.leftEmpty:SetText("No favorite recipes yet - click a star to pin one.")
    elseif effFilter == "tradead" then
      w.leftEmpty:SetText("No recipes in your Trade Ad yet. Select a recipe and click + Trade Ad.")
    else
      w.leftEmpty:SetText("No " .. w.theme.spell .. " recipes found.")
    end
    w.leftEmpty:Show()
  else
    w.leftEmpty:Hide()
  end

  local inAdTab = (effFilter == "tradead")
  local upW = (ns.btnSkin and ns.btnSkin.skillUpsRoom) and ns.btnSkin.skillUpsRoom(vis, "skillType") or 0
  w._lastUpW = upW
  w._listBuilt = true
  PS._drawRecipeRows(w, st, sel, vis, inAdTab, upW)



















  -- 5. Draw Right Detail & Craft Pane
  if not live and not hasRecipes then
    local hasWbTheme = type(w.theme.workbench) == "table" and type(w.theme.workbench.tabs) == "table" and #w.theme.workbench.tabs > 0
    ns.btnSkin.setTextIf(w.heroName, w.theme.title)
    setTexIfChanged(w.heroIconWrap.tex, w.theme.icon)
    if w.heroFavBtn then w.heroFavBtn:Hide() end
    setBadge(w.diffBadge, dead and "Dead" or "Standby", st.diff.trivial, 54, 78)
    w.diffBadge:Show()
    w.availBadge:Hide()
    if w.tradeAdBtn then w.tradeAdBtn:Hide() end
    if w.reqStrip then w.reqStrip:Hide() end
    ns.btnSkin.setTextIf(w.heroSummary, dead and "Cannot load recipes while dead."
      or (hasWbTheme and ("Open " .. w.theme.spell .. " to browse and craft recipes.") or "Live bag materials ready above."))
    w.reagentBox:Hide()
    w.ctrlBox:Hide()
    TGT.resolveForRecipe(w, nil)
    if w.standMsg then
      w.standMsg:SetText(dead and ("Open " .. w.theme.spell .. " once while alive to cache recipes for offline browsing.")
        or (hasWbTheme and ("Open " .. w.theme.spell .. " to browse and craft recipes.")
        or ("Live bag materials are tracked above.\nOpen " .. w.theme.spell .. " to browse and craft recipes.")))
    end
    if w.openProfBtn then
      if dead then w.openProfBtn:Hide() else w.openProfBtn:Show() end
    end
    w.standaloneBox:Show()
    if ns.btnSkin and ns.btnSkin.syncSecureOverlays and not inCombat() then
      ns.btnSkin.syncSecureOverlays(w.frame)
    end
  elseif sel then
    w.standaloneBox:Hide()
    w.reagentBox:Show()
    w.ctrlBox:Show()

    setTexIfChanged(w.heroIconWrap.tex, sel.icon or w.theme.icon)
    setDesatIfChanged(w.heroIconWrap.tex, sel.numAvailable <= 0)
    local innerW = w.rightW - 32
    local showAd = false
    if w.tradeAdBtn then
      if sel._isBoP == nil then
        sel._isBoP = (ns.rpTradeAd and type(ns.rpTradeAd.isRecipeBoP) == "function" and ns.rpTradeAd.isRecipeBoP(sel) == true) or false
      end
      local isBoP = sel._isBoP
      if hasAd and not isBoP then
        styleTradeAdToggle(w.tradeAdBtn, sel.isTradeAd == true)
        w.tradeAdBtn:Show()
        showAd = true
      else
        w.tradeAdBtn:Hide()
      end
    end
    if w.heroFavBtn and ns.btnSkin and ns.btnSkin.setFavStarState then
      ns.btnSkin.setFavStarState(w.heroFavBtn, sel.isFav == true)
      if showAd and w.tradeAdBtn then
        ns.btnSkin.setPointIf(w.heroFavBtn, "RIGHT", w.tradeAdBtn, "LEFT", -6, 0)
      else
        ns.btnSkin.setPointIf(w.heroFavBtn, "TOPRIGHT", w.heroBanner, "TOPRIGHT", 0, -3)
      end
      w.heroFavBtn:Show()
    end
    ns.btnSkin.setWidthIf(w.heroName, showAd and (innerW - 166) or (innerW - 86))
    ns.btnSkin.setTextIf(w.heroName, sel.name)
    local capped = (maxSkill > 0 and skill >= maxSkill)
    local dInfo = st.diff[sel.skillType] or st.diff.trivial
    if dead then
      setBadge(w.diffBadge, "Dead", st.diff.trivial, 48, 72)
      if not w.diffBadge:IsShown() then w.diffBadge:Show() end
      ns.btnSkin.setPointIf(w.availBadge, "LEFT", w.diffBadge, "RIGHT", 6, 0)
    elseif capped then
      if w.diffBadge:IsShown() then w.diffBadge:Hide() end
      ns.btnSkin.setPointIf(w.availBadge, "TOPLEFT", w.heroBanner, "TOPLEFT", 58, -43)
    else
      setBadge(w.diffBadge, dInfo.label, dInfo, 52, 82)
      if not w.diffBadge:IsShown() then w.diffBadge:Show() end
      ns.btnSkin.setPointIf(w.availBadge, "LEFT", w.diffBadge, "RIGHT", 6, 0)
    end
    w.availBadge:Show()
    if sel.numAvailable > 0 then
      setBadge(w.availBadge, "Can craft: " .. sel.numAvailable, st.badgeReady, 72, 112)
    else
      setBadge(w.availBadge, "Need mats", st.badgeShort, 66, 98)
    end
    ensureRecipeTools(sel, live)
    local sumTxt = sel.summary or ""
    if sel._autoSummary and type(sel.reagents) == "table" and #sel.reagents > 0 then
      if sel.tools and safeStr(sel.tools.summary) ~= "" then
        sumTxt = "Requires " .. sel.tools.summary
      elseif safeStr(sel.cat) ~= "" then
        sumTxt = sel.cat .. " - " .. w.theme.spell
      elseif safeStr(sel.header) ~= "" then
        sumTxt = sel.header .. " - " .. w.theme.spell
      else
        sumTxt = dInfo.label .. " " .. w.theme.spell
      end
    end
    ns.btnSkin.setTextIf(w.heroSummary, sumTxt)

    local showReq = false
    if w.reqStrip and ns.btnSkin and ns.btnSkin.updateReqStrip then
      showReq = ns.btnSkin.updateReqStrip(w.reqStrip, sel.tools)
    end
    local batch = PS.isBatchRecipe(w, sel)
    local targetSpec = TGT.resolveForRecipe(w, sel, freshCache)
    local hasTarget = (targetSpec ~= nil)
    local rgH = PS.REAGENT_ROW_H or 34
    local rgGap = PS.REAGENT_ROW_GAP or 4
    local rgPitch = rgH + rgGap
    local visMax, boxH
    if hasTarget then
      visMax = showReq and 4 or 5
      boxH = 24 + visMax * rgPitch - rgGap
      ns.btnSkin.setPointIf(w.progressTrack, "TOPLEFT", w.rightWell, "TOPLEFT", 16, -314)
      if w.trackMatsBtn then ns.btnSkin.setPointIf(w.trackMatsBtn, "TOPLEFT", w.rightWell, "TOPLEFT", 16, -314) end
      if w.craftDivider then
        w.craftDivider:ClearAllPoints()
        w.craftDivider:SetPoint("TOPLEFT", w.rightWell, "TOPLEFT", 16, -344)
        w.craftDivider:SetPoint("TOPRIGHT", w.rightWell, "TOPRIGHT", -16, -344)
      end
      ns.btnSkin.setPointIf(w.ctrlBox, "TOPLEFT", w.rightWell, "TOPLEFT", 16, -356)
      ns.btnSkin.setSizeIf(w.ctrlBox, innerW, 68)
      ns.btnSkin.setPointIf(w.qtyRow, "TOPLEFT", w.ctrlBox, "TOPLEFT", 0, -28)
    else
      visMax = showReq and 5 or PS.MAX_REAGENTS
      boxH = 24 + visMax * rgPitch - rgGap
      ns.btnSkin.setPointIf(w.progressTrack, "TOPLEFT", w.rightWell, "TOPLEFT", 16, -344)
      if w.trackMatsBtn then ns.btnSkin.setPointIf(w.trackMatsBtn, "TOPLEFT", w.rightWell, "TOPLEFT", 16, -344) end
      if w.craftDivider then
        w.craftDivider:ClearAllPoints()
        w.craftDivider:SetPoint("TOPLEFT", w.rightWell, "TOPLEFT", 16, -374)
        w.craftDivider:SetPoint("TOPRIGHT", w.rightWell, "TOPRIGHT", -16, -374)
      end
      ns.btnSkin.setPointIf(w.ctrlBox, "TOPLEFT", w.rightWell, "TOPLEFT", 16, -384)
      ns.btnSkin.setSizeIf(w.ctrlBox, innerW, 40)
      ns.btnSkin.setPointIf(w.qtyRow, "TOPLEFT", w.ctrlBox, "TOPLEFT", 0, 0)
    end
    w._visibleReagentRows = visMax
    ns.btnSkin.setPointIf(w.reagentBox, "TOPLEFT", w.rightWell, "TOPLEFT", 16, showReq and -114 or -88)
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
        local moreBelow = nRegs - lastIdx
        if moreBelow > 0 then
          ns.btnSkin.setTextIf(w.reagentTitle, "Reagents " .. tostring(firstIdx) .. "-" .. tostring(lastIdx) .. " of " .. tostring(nRegs) .. " (+" .. tostring(moreBelow) .. " more)")
        else
          ns.btnSkin.setTextIf(w.reagentTitle, "Reagents " .. tostring(firstIdx) .. "-" .. tostring(lastIdx) .. " of " .. tostring(nRegs))
        end
      else
        ns.btnSkin.setTextIf(w.reagentTitle, "Reagents")
      end
    end
    if w.reagentScrollTrack then
      if type(w.reagentScrollTrack.SetRange) == "function" then
        if not w._regScrollAnchored then
          w._regScrollAnchored = true
          w.reagentScrollTrack:ClearAllPoints()
          w.reagentScrollTrack:SetPoint("TOPRIGHT", w.reagentBox, "TOPRIGHT", 0, -24)
          w.reagentScrollTrack:SetPoint("BOTTOMRIGHT", w.reagentBox, "BOTTOMRIGHT", 0, 2)
        end
        w.reagentScrollTrack:SetRange(w.reagentScroll, visMax, nRegs)
      elseif hasRegScroll then
        local trackH = max(24, boxH - 26)
        w.reagentScrollTrack:SetSize(8, trackH)
        w.reagentScrollTrack:ClearAllPoints()
        w.reagentScrollTrack:SetPoint("TOPRIGHT", w.reagentBox, "TOPRIGHT", 0, -24)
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
    local rowW = innerW - (hasRegScroll and 12 or 0)
    for i = 1, PS.MAX_REAGENTS do
      local rr = w.reagentRows[i]
      if rr then
        ns.btnSkin.setSizeIf(rr, rowW, rgH)
        if rr.name then ns.btnSkin.setWidthIf(rr.name, rowW - 118) end
        ns.btnSkin.setPointIf(rr, "TOPLEFT", w.reagentBox, "TOPLEFT", 0, -24 - (i - 1) * rgPitch)
      end
    end

    local allMet = true
    for j = 1, nRegs do
      local reg = regs[j]
      if (reg.have or 0) < (reg.count or 1) then
        allMet = false
        break
      end
    end
    for i = 1, PS.MAX_REAGENTS do
      local rr = w.reagentRows[i]
      local regIdx = w.reagentScroll + i
      local reg = (i <= visMax) and regs[regIdx] or nil
      if reg then
        rr.reagent = reg
        setTexIfChanged(rr.icon.tex, reg.icon or x.QUESTION_ICON)
        ns.btnSkin.setTextIf(rr.name, reg.name)
        local met = (reg.have or 0) >= (reg.count or 1)
        local cTxt = tostring(reg.have or 0) .. " / " .. tostring(reg.count or 1)
        ns.btnSkin.setTextIf(rr.countBadge.label, cTxt)
        local cc = met and st.emeraldText or st.coralText
        ns.btnSkin.setColorIf(rr.countBadge.label, cc[1], cc[2], cc[3])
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
    if allMet and nRegs > 0 then
      ns.btnSkin.setTextIf(w.reagentStatus, "All mats ready - Can craft " .. tostring(sel.numAvailable))
      ns.btnSkin.setColorIf(w.reagentStatus, st.emeraldText[1], st.emeraldText[2], st.emeraldText[3])
    elseif nRegs == 0 then
      ns.btnSkin.setTextIf(w.reagentStatus, "No reagents")
      ns.btnSkin.setColorIf(w.reagentStatus, st.softSilver[1], st.softSilver[2], st.softSilver[3])
    else
      ns.btnSkin.setTextIf(w.reagentStatus, "Missing mats")
      ns.btnSkin.setColorIf(w.reagentStatus, st.coralText[1], st.coralText[2], st.coralText[3])
    end

    local toolsMet = not (sel.tools and sel.tools.allMet == false)
    local canCraft = canCraftLive and (sel.numAvailable > 0) and toolsMet
    local canOpen = (not live) and (not dead) and (not inCombat())
    if canOpen and w.craftOneBtn and ns.btnSkin and ns.btnSkin.aimSecure and ns.btnSkin.profClick then
      local spec = ns.btnSkin.profTabSpec and ns.btnSkin.profTabSpec(w.theme.key) or nil
      local spName = (spec and ns.btnSkin.knownSpell and ns.btnSkin.knownSpell(spec)) or w.theme.spell
      ns.btnSkin.aimSecure(w.craftOneBtn, ns.btnSkin.profClick(w.theme.key, spName))
    end
    if not batch then
      w.qtyRow:Hide()
      w.craftAllBtn:Hide()
      if w.craftOneBtn and w.fullBtnW then
        ns.btnSkin.setPointIf(w.craftOneBtn, "BOTTOMLEFT", w.ctrlBox, "BOTTOMLEFT", 0, 0)
        ns.btnSkin.setSizeIf(w.craftOneBtn, w.fullBtnW, 38)
      end
      if w.craftOneBtn and w.craftOneBtn.labelText then
        local verb = (safeStr(sel.alternateVerb) ~= "" and sel.alternateVerb)
          or (w.theme.singleCraft and w.theme.verb)
          or "Enchant"
        local lbl = dead and ("Resurrect to " .. verb) or (not live and ("Open " .. w.theme.spell) or verb)
        ns.btnSkin.setTextIf(w.craftOneBtn.labelText, lbl)
      end
      setBtnEnabled(w.craftOneBtn, canCraft or canOpen, st.btnDisabled)
    else
      w.qtyRow:Show()
      w.craftAllBtn:Show()
      if w.craftOneBtn and w.halfBtnW then
        ns.btnSkin.setPointIf(w.craftOneBtn, "BOTTOMLEFT", w.ctrlBox, "BOTTOMLEFT", 144, 0)
        ns.btnSkin.setSizeIf(w.craftOneBtn, w.halfBtnW, 38)
      end
      ns.btnSkin.setTextIf(w.maxQtyText, "Max: " .. tostring(sel.numAvailable))
      setBtnEnabled(w.qtyMinusBtn, canCraft and (w.craftQty or 1) > 1, st.btnDisabled)
      setBtnEnabled(w.qtyPlusBtn, canCraft and (w.craftQty or 1) < sel.numAvailable, st.btnDisabled)
      setBtnEnabled(w.qtyMaxBtn, canCraft, st.btnDisabled)
      setBtnEnabled(w.craftOneBtn, canCraft or canOpen, st.btnDisabled)
      setBtnEnabled(w.craftAllBtn, canCraft, st.btnDisabled)
      if w.craftOneBtn and w.craftOneBtn.labelText then
        local verb = w.theme.singleCraft and "Craft" or w.theme.verb
        local lbl = dead and ("Resurrect to " .. verb) or (not live and ("Open " .. w.theme.spell) or (verb .. " " .. tostring(w.craftQty or 1)))
        ns.btnSkin.setTextIf(w.craftOneBtn.labelText, lbl)
      end
      if w.craftAllBtn and w.craftAllBtn.labelText then
        ns.btnSkin.setTextIf(w.craftAllBtn.labelText, canCraft and ("Craft All (" .. sel.numAvailable .. ")") or "Craft All")
      end
    end
  else
    w.standaloneBox:Hide()
    w.reagentBox:Show()
    w.ctrlBox:Show()
    TGT.resolveForRecipe(w, nil)
    local innerW = w.rightW - 32
    ns.btnSkin.setPointIf(w.reagentBox, "TOPLEFT", w.rightWell, "TOPLEFT", 16, -88)
    ns.btnSkin.setHeightIf(w.reagentBox, PS.REAGENT_BOX_H)
    ns.btnSkin.setPointIf(w.progressTrack, "TOPLEFT", w.rightWell, "TOPLEFT", 16, -344)
    if w.trackMatsBtn then ns.btnSkin.setPointIf(w.trackMatsBtn, "TOPLEFT", w.rightWell, "TOPLEFT", 16, -344) end
    if w.craftDivider then
      w.craftDivider:ClearAllPoints()
      w.craftDivider:SetPoint("TOPLEFT", w.rightWell, "TOPLEFT", 16, -374)
      w.craftDivider:SetPoint("TOPRIGHT", w.rightWell, "TOPRIGHT", -16, -374)
    end
    ns.btnSkin.setPointIf(w.ctrlBox, "TOPLEFT", w.rightWell, "TOPLEFT", 16, -384)
    ns.btnSkin.setSizeIf(w.ctrlBox, innerW, 40)
    -- Keep qtyRow anchor in sync with BS.setPointIf cache so stacked Target+Quantity never overlaps on return!
    ns.btnSkin.setPointIf(w.qtyRow, "TOPLEFT", w.ctrlBox, "TOPLEFT", 0, 0)
    setTexIfChanged(w.heroIconWrap.tex, w.theme.icon)
    if w.heroFavBtn then w.heroFavBtn:Hide() end
    ns.btnSkin.setTextIf(w.heroName, "No recipe selected")
    setBadge(w.diffBadge, "Empty", st.diff.trivial, 48, 70)
    w.diffBadge:Show()
    w.availBadge:Hide()
    if w.tradeAdBtn then w.tradeAdBtn:Hide() end
    if w.reqStrip then w.reqStrip:Hide() end
    ns.btnSkin.setTextIf(w.heroSummary, "Adjust your filter or search to select a recipe.")
    w.reagentScroll = 0
    if w.reagentTitle then ns.btnSkin.setTextIf(w.reagentTitle, "Reagents") end
    if w.reagentScrollTrack then w.reagentScrollTrack:Hide() end
    for i = 1, PS.MAX_REAGENTS do w.reagentRows[i]:Hide() end
    ns.btnSkin.setTextIf(w.reagentStatus, "")
    setBtnEnabled(w.qtyMinusBtn, false, st.btnDisabled)
    setBtnEnabled(w.qtyPlusBtn, false, st.btnDisabled)
    setBtnEnabled(w.qtyMaxBtn, false, st.btnDisabled)
    local canOpen = (not live) and (not dead) and (not inCombat())
    if canOpen and w.craftOneBtn and ns.btnSkin and ns.btnSkin.aimSecure and ns.btnSkin.profClick then
      local spec = ns.btnSkin.profTabSpec and ns.btnSkin.profTabSpec(w.theme.key) or nil
      local spName = (spec and ns.btnSkin.knownSpell and ns.btnSkin.knownSpell(spec)) or w.theme.spell
      ns.btnSkin.aimSecure(w.craftOneBtn, ns.btnSkin.profClick(w.theme.key, spName))
    end
    if not live and not dead and w.craftOneBtn and w.craftOneBtn.labelText then
      ns.btnSkin.setTextIf(w.craftOneBtn.labelText, "Open " .. w.theme.spell)
    end
    setBtnEnabled(w.craftOneBtn, canOpen, st.btnDisabled)
    setBtnEnabled(w.craftAllBtn, false, st.btnDisabled)
  end

  updateSessionPlaque(w)
  updateProgressIdle(w)
  if ns.btnSkin and ns.btnSkin.syncSecureOverlays then
    ns.btnSkin.syncSecureOverlays(w.frame)
  end
end

local function rawRecipeCount(api)
  if api == "craft" then
    return type(GetNumCrafts) == "function" and floor(safeNum(try(GetNumCrafts), 0)) or 0
  elseif api == "modern" then
    local ids = type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function" and try(C_TradeSkillUI.GetAllRecipeIDs) or nil
    return type(ids) == "table" and #ids or 0
  else
    return type(GetNumTradeSkills) == "function" and floor(safeNum(try(GetNumTradeSkills), 0)) or 0
  end
end

local function toolsChangedForSelected(w)
  local sel = w and w.selectedRecipe
  if not (sel and ns.btnSkin and ns.btnSkin.readTools) then return false end
  local arg = (sel.api == "modern") and sel.recipeID or sel.index
  if not arg then return false end
  local live = ns.btnSkin.readTools(sel.api or "classic", arg)
  local prev = sel.tools
  if prev == nil then
    sel.tools = live
    return false
  end
  local prevAll = not (prev and prev.allMet == false)
  local liveAll = not (live and live.allMet == false)
  local prevSum = prev and prev.summary or ""
  local liveSum = live and live.summary or ""
  if prevAll ~= liveAll or prevSum ~= liveSum then
    for _, r in ipairs(w.allRecipes or {}) do r.tools = nil end
    sel.tools = live
    return true
  end
  return false
end

local isViewingOtherSession

local function recordScanMeta(w, countCache, rawCount, src, fp)
  w._lastScanAt = nowTime()
  w._lastRawCount = rawCount or #(w.allRecipes or {})
  w._lastScanSkill = w.skill
  w._lastScanMaxSkill = w.maxSkill
  w._lastScanApi = src or PS.session.api
  w._lastScanFp = fp or ""
  w._freshCountCache = countCache
  w._freshCountAt = w._lastScanAt
  w._sortDirty = false
  w._cdCacheAt = nil
  w._forceFullRefresh = isViewingOtherSession() and true or nil
  local wb = w.theme and w.theme.workbench
  local cd = wb and wb.cooldown
  if type(cd) == "table" and cd.kind ~= "item" then
    local cdRecs = {}
    for _, r in ipairs(w.allRecipes or {}) do
      if recipeMatchesCooldown(r, cd) then cdRecs[#cdRecs + 1] = r end
    end
    w._cdRecipes = cdRecs
  else
    w._cdRecipes = nil
  end
end

isViewingOtherSession = function()
  if type(C_TradeSkillUI) == "table" then
    local a = try(C_TradeSkillUI.IsTradeSkillLinked)
    if not isSecret(a) and a == true then return true end
    local b = try(C_TradeSkillUI.IsTradeSkillGuild)
    if not isSecret(b) and b == true then return true end
    local c = try(C_TradeSkillUI.IsNPCCrafting)
    if not isSecret(c) and c == true then return true end
  end
  if type(IsTradeSkillLinked) == "function" then
    local a = try(IsTradeSkillLinked)
    if not isSecret(a) and a == true then return true end
  end
  return false
end

local function canReuseLiveRecipes(w, k)
  if not (w and not w._isCached and not w._forceFullRefresh and type(w.allRecipes) == "table" and #w.allRecipes > 0) then
    return false
  end
  if isViewingOtherSession() then return false end
  local t = w.theme or PS.get(k)
  if not t then return false end
  local preferCraft = (PS.session.open and PS.session.key == t.key and PS.session.api == "craft")
    or (t.isCraft and not (type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function"))
  local prof, sk, msk, src = PS.readSkill(preferCraft)
  local matched = PS.matchProfession(prof)
  if not matched or matched.key ~= t.key then return false end
  if src ~= w._lastScanApi then return false end
  local BS = ns.btnSkin
  local rc, ids
  if BS and BS.rawProfCount then
    rc, ids = BS.rawProfCount(src)
  else
    rc = rawRecipeCount(src)
  end
  if rc <= 0 or rc ~= w._lastRawCount then return false end
  if (sk or 0) ~= (w._lastScanSkill or 0) or (msk or 0) ~= (w._lastScanMaxSkill or 0) then return false end
  local fp = (BS and BS.profFingerprint) and BS.profFingerprint(src, prof, rc, ids) or ""
  if fp ~= (w._lastScanFp or "") then return false end
  return true
end

function PS.refresh(key)
  local k = normKey(key) or PS.activeKey() or PS.session.key
  local w = k and PS.windows[k] or nil
  if not w then return end
  if PS.session.open and PS.session.key == k then
    local list, sk, msk, countCache, rawCount, src, fp = PS.scanRecipes(k)
    w.allRecipes, w.skill, w.maxSkill = list, sk, msk
    w._isCached = false
    recordScanMeta(w, countCache, rawCount, src, fp)
  else
    loadCachedRecipes(w)
  end
  if w.frame and w.frame:IsShown() then
    PS.drawWindow(k)
  end
end

function PS.refreshCounts(key, reuseShared, noDraw)
  local k = normKey(key) or PS.activeKey() or PS.session.key
  local w = k and PS.windows[k] or nil
  if not w then return false end
  local live = (PS.session.open and PS.session.key == k)
  if not live then
    if type(w.allRecipes) ~= "table" or #w.allRecipes == 0 then
      if not noDraw and w.frame and w.frame:IsShown() then PS.drawWindow(k) end
      return true
    end
  end
  local api = w._lastScanApi or PS.session.api
  if live and (type(w.allRecipes) ~= "table" or #w.allRecipes == 0 or rawRecipeCount(api) ~= w._lastRawCount) then
    if not noDraw then PS.refresh(k) end
    return false
  end
  local countCache = (ns.btnSkin and ns.btnSkin.buildBagCountCache) and ns.btnSkin.buildBagCountCache(reuseShared) or {}
  local anyAvailChanged, anyChanged = false, false
  for _, r in ipairs(w.allRecipes) do
    local regs = r.reagents
    if type(regs) == "table" and #regs > 0 then
      local best
      for _, reg in ipairs(regs) do
        if reg.id then
          local nh = getItemCountCached(reg.id, countCache)
          if nh ~= reg.have then
            reg.have = nh
            anyChanged = true
          end
        end
        local need = max(1, safeNum(reg.count, 1))
        local n = floor(safeNum(reg.have, 0) / need)
        best = best and min(best, n) or n
      end
      local newAvail = max(0, best or 0)
      if newAvail ~= r.numAvailable then
        r.numAvailable = newAvail
        anyAvailChanged = true
        anyChanged = true
      end
    end
  end
  if not anyChanged and #w.matChips > 0 then
    local prevM = w._lastMatCounts or {}
    for _, chip in ipairs(w.matChips) do
      if getItemCountCached(chip.matId, countCache) ~= prevM[chip.matId] then
        anyChanged = true
        break
      end
    end
  end
  if not anyChanged and w.selectedRecipe and w.targetSpec then
    if w.targetSpec.mode == "apply" and w.selectedRecipe.itemID then
      if getItemCountCached(w.selectedRecipe.itemID, countCache) ~= w._targetBagCount then
        anyChanged = true
      end
    end
    if not anyChanged then
      local snap = TGT.getInventorySnapshot()
      if snap and snap.sig ~= w._lastTargetSnapSig then
        anyChanged = true
      end
    end
  end
  if not anyChanged and w.theme and w.theme.workbench and w.theme.workbench.cooldown and w.theme.workbench.cooldown.kind == "item" then
    local cdId = w.theme.workbench.cooldown.itemID
    local nowC = cdId and getItemCountCached(cdId, countCache) or 0
    if w._lastCdItemCnt ~= nowC then
      w._lastCdItemCnt = nowC
      w._cdCacheAt = nil
      anyChanged = true
    end
  end
  w._freshCountCache = countCache
  w._freshCountAt = nowTime()
  if anyAvailChanged then
    w._sortDirty = true
  end
  if not noDraw and anyChanged and w.frame and w.frame:IsShown() then
    PS.drawWindow(k)
  end
  return true
end

function PS.patchArrivedItems(key, arrived)
  if type(arrived) ~= "table" or next(arrived) == nil then return false end
  for id in pairs(arrived) do itemInfoCache[id] = nil end
  local k = normKey(key) or PS.activeKey()
  local w = k and PS.windows[k] or nil
  if not (w and w.frame and w.frame:IsShown()) then return false end
  local changed = false
  for _, r in ipairs(w.allRecipes or {}) do
    local recChanged = false
    if r.itemID and arrived[r.itemID] then
      r._isBoP = nil
      local _, iLink, iQ, _, _, iIcon = getItemInfoSafe(r.itemID)
      if iLink and iLink ~= "" and safeStr(r.itemLink) == "" then r.itemLink = iLink; recChanged = true end
      if iQ and iQ ~= r.quality then r.quality = iQ; recChanged = true end
      if iIcon and (not r.icon or r.icon == PS.DEFAULT_ICON or r.icon == w.theme.icon or r.icon == x.QUESTION_ICON) then
        r.icon = iIcon; recChanged = true
      end
    end
    for _, reg in ipairs(r.reagents or {}) do
      if reg.id and arrived[reg.id] then
        local nm, ic, lk = resolveReagentInfo(w.theme, reg.id, nil, nil, reg.index, reg.link)
        if nm and nm ~= "" and nm ~= reg.name then reg.name = nm; recChanged = true end
        if ic and ic ~= reg.icon then reg.icon = ic; recChanged = true end
        if lk and lk ~= "" and lk ~= reg.link then reg.link = lk; recChanged = true end
      end
    end
    if recChanged then
      changed = true
      if r._autoSummary and #(r.reagents or {}) > 0 then
        local parts = {}
        for i = 1, min(2, #r.reagents) do
          local reg = r.reagents[i]
          parts[#parts + 1] = tostring(reg.count or 1) .. "x " .. safeStr(reg.name)
        end
        r.summary = table.concat(parts, ", ")
      end
      PS.rebuildSearchKey(r)
    end
  end
  if not changed then
    for _, chip in ipairs(w.matChips or {}) do
      if chip.matId and arrived[chip.matId] then changed = true; break end
    end
  end
  if changed then PS.drawWindow(k) end
  return changed
end

PS.REFRESH_DEBOUNCE = 0.08
local refreshQueued = false
local refreshPendingKey = nil
local refreshPendingKind = nil
local KIND_PRIO = { bags = 1, skill = 1.5, update = 2, list = 2.5, full = 3 } -- skill: a full one if it changed, else as bags

function PS.refreshSoon(key, kind)
  local k = normKey(key) or PS.activeKey() or PS.session.key
  local wantKind = kind or "update"
  if refreshQueued then
    refreshPendingKey = k or refreshPendingKey
    if (KIND_PRIO[wantKind] or 2) > (KIND_PRIO[refreshPendingKind] or 0) then
      refreshPendingKind = wantKind
    end
    return
  end
  refreshQueued = true
  refreshPendingKey = k
  refreshPendingKind = wantKind
  after(PS.REFRESH_DEBOUNCE, function()
    local rk = refreshPendingKey
    local rkind = refreshPendingKind
    refreshQueued = false
    refreshPendingKey = nil
    refreshPendingKind = nil
    local w = rk and PS.windows[rk] or nil
    if rkind == "skill" and w and PS.session.open and PS.session.key == rk then
      local prof, sk, msk = PS.readSkill((w._lastScanApi or PS.session.api) == "craft")
      if prof and (sk ~= w.skill or msk ~= w.maxSkill) then
        if ns.btnSkin and ns.btnSkin.invalidateOpenProfSnapshot then
      ns.btnSkin.invalidateOpenProfSnapshot()
    end
    pcall(PS.refresh, rk)
        return
      end
    end
    if rkind == "bags" or rkind == "skill" then
      pcall(PS.refreshCounts, rk, true)
      return
    end
    if (rkind == "update" or rkind == "list") and w and not w._forceFullRefresh and PS.session.open and PS.session.key == rk and type(w.allRecipes) == "table" and #w.allRecipes > 0 then
      local api = w._lastScanApi or PS.session.api
      local _, sk, msk = PS.readSkill(api == "craft")
      local sameMeta = (rawRecipeCount(api) == w._lastRawCount
        and (sk or 0) == (w._lastScanSkill or 0)
        and (msk or 0) == (w._lastScanMaxSkill or 0))
      if rkind == "list" then
        if sameMeta and w._lastScanAt and (nowTime() - w._lastScanAt) <= 0.12 then
          pcall(PS.refreshCounts, rk, true)
          return
        end
      elseif sameMeta then
        if toolsChangedForSelected(w) then
          if w.frame and w.frame:IsShown() then pcall(PS.drawWindow, rk) end
          return
        end
        pcall(PS.refreshCounts, rk, true)
        return
      end
    end
    if ns.btnSkin and ns.btnSkin.invalidateOpenProfSnapshot then
      ns.btnSkin.invalidateOpenProfSnapshot()
    end
    pcall(PS.refresh, rk)
  end)
end

-- ------------------------------------------ Open, Close, Fallback, Reopen & Commands --
function PS.activeKey()
  if PS.window and PS.window.frame and PS.window.frame:IsShown() then
    return PS.window.key
  end
  for _, k in ipairs(themeOrder) do
    local w = PS.windows[k]
    if w and w.frame and w.frame:IsShown() then return k end
  end
  return nil
end

function PS.isOpen(key)
  if key == nil then return PS.activeKey() ~= nil end
  local w = PS.windows[normKey(key)]
  return w and w.frame and w.frame:IsShown() and true or false
end

function PS.placeReopenIcon()
  if ns.ff and ns.ff.useBlizzardProfFrames and ns.ff.useBlizzardProfFrames() then
    ns.btnSkin.placeBackButton(PS.reopenIcon, nil)
    return
  end
  local k = PS.session.key
  local w = k and PS.windows[k] or nil
  local anchor
  if PS.session.open and k and not PS.isOpen(k) then
    if PS.session.api == "craft" and type(CraftFrame) == "table" and not PS.isHidden(CraftFrame) and try(CraftFrame.IsVisible, CraftFrame) == true then
      anchor = CraftFrame
    elseif PS.session.api ~= "craft" then
      if type(TradeSkillFrame) == "table" and not PS.isHidden(TradeSkillFrame) and try(TradeSkillFrame.IsVisible, TradeSkillFrame) == true then
        anchor = TradeSkillFrame
      elseif type(ProfessionsFrame) == "table" and not PS.isHidden(ProfessionsFrame) and try(ProfessionsFrame.IsVisible, ProfessionsFrame) == true then
        anchor = ProfessionsFrame
      end
    end
  end
  if not anchor then
    ns.btnSkin.placeBackButton(PS.reopenIcon, nil)
    return
  end
  local theme = (w and w.theme) or PS.get(k)
  local title = (theme and theme.title) or "FantasyForce"
  if not PS.reopenIcon then
    PS.reopenIcon = ns.btnSkin.makeBackButton("FantasyForceProfStudioReopenIcon", title, function()
      local curKey = PS.session.key
      if not curKey then return end
      PS.session.blizzardFallback = false
      if not PS.replaces(curKey) and not (ns.ff and ns.ff.useBlizzardProfFrames and ns.ff.useBlizzardProfFrames()) then
        PS.setReplaces(curKey, true)
        return
      end
      if PS.replaces(curKey) then enforceOverride(curKey) end
      PS.open(curKey)
    end)
    if not PS.reopenIcon then return end
  end
  PS.reopenIcon.title = title
  ns.btnSkin.placeBackButton(PS.reopenIcon, anchor)
end

-- fromPie: it was picked on the T pie, so the window plays its opening (BtnSkin.lua's isFromPie).
function PS.open(key, fromPie)
  local k = normKey(key) or PS.session.key
  if not k or not themesByKey[k] then return false end
  -- Hide any other open ProfStudio window first (preserving its position for the incoming one)
  for otherKey, ow in pairs(PS.windows) do
    if otherKey ~= k and ow.frame and ow.frame:IsShown() then
      if ns.btnSkin and ns.btnSkin.saveProfPos then ns.btnSkin.saveProfPos(ow.frame) end
      break
    end
  end
  local w = PS.makeWindow(k)
  if not w then return false end
  PS.window = w
  PS.animFrame = w.animFrame
  w.folded = false
  w.userPickedFilter = false
  w.workbenchTab = "all"
  w.listOffset = 0
  w._pickView, w._reveal = nil, true
  local wasShown = w.frame:IsShown() and true or false
  if not wasShown and ns.btnSkin and ns.btnSkin.placeProfWindow then
    ns.btnSkin.placeProfWindow(w.frame, nil, "ProfStudio_" .. k)
  end
  if PS.session.open and PS.session.key == k then
    if canReuseLiveRecipes(w, k) then
      for _, r in ipairs(w.allRecipes) do r.tools = nil end
      w._cdCacheAt = nil
      w._lastScanAt = nowTime()
      PS.refreshCounts(k, true, true)
    else
      local list, sk, msk, countCache, rawCount, src, fp = PS.scanRecipes(k)
      w.allRecipes, w.skill, w.maxSkill = list, sk, msk
      w._isCached = false
      recordScanMeta(w, countCache, rawCount, src, fp)
    end
  else
    loadCachedRecipes(w)
  end
  w.frame:Show()
  if ns.btnSkin and ns.btnSkin.setLastProfPanel then ns.btnSkin.setLastProfPanel(k) end
  if ns.btnSkin and ns.btnSkin.snapFrame then ns.btnSkin.snapFrame(w.frame) end
  PS.drawWindow(k)
  for otherKey, ow in pairs(PS.windows) do
    if otherKey ~= k and ow.frame and ow.frame:IsShown() then
      PS.resetAnims(otherKey)
      ow.closing = true
      ow.frame:Hide()
      ow.closing = false
      ow.folded = false
    end
  end
  if ns.btnSkin and ns.btnSkin.closeOtherProfWindows then ns.btnSkin.closeOtherProfWindows(w.frame) end
  if not wasShown and ns.btnSkin then
    if ns.btnSkin.playPanelSound then ns.btnSkin.playPanelSound(k, true) end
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
  pcall(PS.placeReopenIcon)
  return true
end

function PS.close(key, quiet)
  if key == nil then
    for k in pairs(PS.windows) do PS.close(k, quiet) end
    return
  end
  local k = normKey(key)
  local w = k and PS.windows[k] or nil
  if w then
    local wasShown = w.frame and w.frame:IsShown() and true or false
    w.batch = nil
    w._lastBatchText = nil
    PS.resetAnims(k)
    w.closing = true
    w.frame:Hide()
    w.closing = false
    w.folded = false
    if not quiet and wasShown and ns.btnSkin and ns.btnSkin.playPanelSound then
      ns.btnSkin.playPanelSound(k, false)
    end
  end
  pcall(PS.placeReopenIcon)
end

function PS.showBlizzardUI(key)
  local k = normKey(key) or PS.session.key or PS.activeKey()
  if not k then return end
  PS.session.blizzardFallback = true
  if PS.session.api == "craft" then
    restoreCraftBlizzard()
  else
    restoreTradeSkillBlizzard()
  end
  local w = PS.windows[k]
  if w then
    PS.resetAnims(k)
    w.closing = true
    w.frame:Hide()
    w.closing = false
    w.folded = true
  end
  pcall(PS.placeReopenIcon)
end

function PS.closeSession(key)
  local k = normKey(key) or PS.session.key or PS.activeKey()
  local wasOpen = PS.session.open and (not k or PS.session.key == k)
  local wasApi = PS.session.api
  if wasOpen then
    PS.session.open = false
    PS.session.blizzardFallback = false
    PS.session.key = nil
    PS.session.api = nil
  end
  PS.close(k)
  if wasApi == "craft" then
    restoreCraftBlizzard()
    if wasOpen and type(CloseCraft) == "function" then try(CloseCraft) end
  else
    restoreTradeSkillBlizzard()
    if wasOpen then
      if type(CloseTradeSkill) == "function" then
        try(CloseTradeSkill)
      end
      if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.CloseTradeSkill) == "function" then
        try(C_TradeSkillUI.CloseTradeSkill)
      end
    end
  end
  pcall(PS.placeReopenIcon)
end

function PS.setReplaces(key, on)
  local k = normKey(key)
  if not k or not themesByKey[k] then return false end
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if type(FantasyForceCharDB.profUiReplace) ~= "table" then FantasyForceCharDB.profUiReplace = {} end
  local flag = on and true or false
  FantasyForceCharDB.profUiReplace[k] = flag
  if PS.session.open and PS.session.key == k then
    if PS.replaces(k) and not inCombat() then
      PS.session.blizzardFallback = false
      enforceOverride(k)
      PS.open(k)
    else
      if PS.session.api == "craft" then restoreCraftBlizzard() else restoreTradeSkillBlizzard() end
      PS.close(k)
    end
  end
  pcall(PS.placeReopenIcon)
  return flag
end

function PS.syncGlobalProfPref()
  local k = PS.session.key
  if PS.session.open and k and PS.replaces(k) and not inCombat() then
    PS.session.blizzardFallback = false
    enforceOverride(k)
    PS.open(k)
  end
  pcall(PS.placeReopenIcon)
end

local SLASH_ALIASES = {
  alchemy = "alchemy", alch = "alchemy",
  enchanting = "enchanting", ench = "enchanting",
  engineering = "engineering", eng = "engineering",
  blacksmithing = "blacksmithing", smith = "blacksmithing", bs = "blacksmithing",
  tailoring = "tailoring", tailor = "tailoring",
  leatherworking = "leatherworking", lw = "leatherworking",
  smelting = "smelting", smelt = "smelting", mining = "smelting",
  poisons = "poisons", poison = "poisons",
}

function PS.resolveAlias(word)
  local k = normKey(word)
  return k and SLASH_ALIASES[k] or nil
end

function PS.command(key, rest)
  local t = PS.get(key)
  if not t then return false end
  local k = t.key
  local arg = safeStr(rest):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if arg == "on" then
    PS.setReplaces(k, true)
    if print_ then print_(t.title .. " UI override: ON.") end
    return true
  elseif arg == "off" then
    PS.setReplaces(k, false)
    if print_ then print_(t.title .. " UI override: OFF (using Blizzard UI).") end
    return true
  elseif arg == "toggle" then
    local nextOn = not PS.replaces(k)
    PS.setReplaces(k, nextOn)
    if print_ then print_(t.title .. " UI override: " .. (nextOn and "ON." or "OFF (using Blizzard UI).")) end
    return true
  elseif arg == "blizz" or arg == "blizzard" then
    if PS.session.open and PS.session.key == k then
      PS.showBlizzardUI(k)
    elseif print_ then
      print_("Open " .. t.spell .. " first to switch to Blizzard UI.")
    end
    return true
  elseif arg == "status" then
    local w = PS.windows[k]
    local crafted = w and w.sessionCrafted or 0
    if print_ then
      print_(t.title .. " - override: " .. (PS.replaces(k) and "ON" or "OFF")
        .. ", open: " .. (PS.isOpen(k) and "yes" or "no")
        .. ", session: " .. tostring(crafted) .. " " .. t.sessionUnit .. ".")
    end
    return true
  end
  if PS.isOpen(k) then
    if PS.session.open and PS.session.key == k then
      PS.closeSession(k)
    else
      PS.close(k)
    end
  else
    PS.open(k)
  end
  return true
end

-- ------------------------------------------------------------------ Events --
local function matchingRecipeForCast(w, spellId)
  if not w then return nil, 1.8 end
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
  if w.lastCraftRecipe and sid and w.lastCraftRecipe.recipeID == sid then
    return w.lastCraftRecipe, dur
  end
  return nil, dur
end

local function onProfessionShow(fromCraft)
  local held = ns.btnSkin and ns.btnSkin.professionsHeld and ns.btnSkin.professionsHeld()
  local heldKeep = held and ns.btnSkin.professionsHeldKeep and ns.btnSkin.professionsHeldKeep() or nil
  if held and not heldKeep then return end -- K: closed or overview
  local prof, _, _, src = PS.currentProfession(fromCraft)
  local theme = PS.matchProfession(prof)
  if held and (not theme or theme.key ~= heldKeep) then return end
  if theme then
    local prevKey = PS.session.key
    if prevKey and prevKey ~= theme.key then
      PS.session.blizzardFallback = false
      if not (PS.replaces(theme.key) and not inCombat()) then
        if PS.isOpen(prevKey) and ns.btnSkin and ns.btnSkin.noteProfSwitchedOut then ns.btnSkin.noteProfSwitchedOut(prevKey) end
        PS.close(prevKey)
      end
    end
    PS.session.open = true
    PS.session.key = theme.key
    PS.session.api = fromCraft and "craft" or (src or "classic")
    PS.session.blizzardFallback = ns.btnSkin.blizzardWanted() and true or false
    if PS.session.blizzardFallback then
      pcall(PS.placeReopenIcon)
      return
    end
    if PS.replaces(theme.key) and not inCombat() then
      if true then
        -- Defer out of RP Pie / SecureActionButtonTemplate OnClick stack (avoids 12.0 secure-frame creation & override-binding crash)
        local tk, fromPie = theme.key, ns.btnSkin.isFromPie()
        local gen = ns.btnSkin.profGen and ns.btnSkin.profGen() or 0
        enforceOverride(tk)
        after(0, function()
          if ns.btnSkin.profGen and ns.btnSkin.profGen() ~= gen then return end
          if shouldOverride(tk) then
            enforceOverride(tk, true)
            if not PS.isOpen(tk) then
              PS.open(tk, fromPie)
            elseif PS.windows[tk] then
              local ww = PS.windows[tk]
              ww._cdCacheAt = nil
              if canReuseLiveRecipes(ww, tk) then
                if not ww._lastScanAt or (nowTime() - ww._lastScanAt) > 0.02 then
                  PS.refreshCounts(tk, true, true)
                  PS.drawWindow(tk)
                end
              else
                PS.refresh(tk)
              end
            end
          end
        end)
        after(0.05, function()
          if ns.btnSkin.profGen and ns.btnSkin.profGen() ~= gen then return end
          enforceOverride(tk, true)
          after(0.35, function()
            if ns.btnSkin.profGen and ns.btnSkin.profGen() ~= gen then return end
            enforceOverride(tk, true)
          end)
        end)
      else
        enforceOverride(theme.key)
        PS.open(theme.key)
        after(0, function() enforceOverride(theme.key) end)
        after(0.05, function() enforceOverride(theme.key) end)
      end
    else
      pcall(PS.placeReopenIcon)
      after(0.05, function() pcall(PS.placeReopenIcon) end)
    end
  else
    -- Unrecognized profession (Cooking, First Aid, etc.): NEVER hijack or touch unless WE hid it earlier!
    if fromCraft then
      if (PS.session.open and PS.session.api == "craft") or PS.isHidden(CraftFrame) then
        local prevKey = PS.session.key
        PS.session.open, PS.session.key, PS.session.api, PS.session.blizzardFallback = false, nil, nil, false
        if ns.btnSkin and ns.btnSkin.profSwapping and ns.btnSkin.profSwapping() then
          after(0.15, function()
            if not (PS.session.open and PS.session.api == "craft") then
              restoreCraftBlizzard()
              if prevKey and PS.session.key ~= prevKey and PS.isOpen(prevKey) then PS.close(prevKey) end
            end
          end)
        else
          restoreCraftBlizzard()
          if prevKey and PS.isOpen(prevKey) then
            if ns.btnSkin and ns.btnSkin.noteProfSwitchedOut then ns.btnSkin.noteProfSwitchedOut(prevKey) end
            PS.close(prevKey)
          end
        end
      end
    else
      if (PS.session.open and PS.session.api ~= "craft") or PS.isHidden(TradeSkillFrame) or PS.isHidden(ProfessionsFrame) then
        local prevKey = PS.session.key
        PS.session.open, PS.session.key, PS.session.api, PS.session.blizzardFallback = false, nil, nil, false
        if ns.btnSkin and ns.btnSkin.profSwapping and ns.btnSkin.profSwapping() then
          after(0.15, function()
            if not (PS.session.open and PS.session.api ~= "craft") then
              restoreTradeSkillBlizzard()
              if prevKey and PS.session.key ~= prevKey and PS.isOpen(prevKey) then PS.close(prevKey) end
            end
          end)
        else
          restoreTradeSkillBlizzard()
          if prevKey and PS.isOpen(prevKey) then
            if ns.btnSkin and ns.btnSkin.noteProfSwitchedOut then ns.btnSkin.noteProfSwitchedOut(prevKey) end
            PS.close(prevKey)
          end
        end
      end
    end
    pcall(PS.placeReopenIcon)
  end
end

local function onProfessionClose(fromCraft)
  if fromCraft then
    if PS.session.api == "craft" or PS.isHidden(CraftFrame) then
      local prevKey = PS.session.key
      PS.session.open, PS.session.key, PS.session.api, PS.session.blizzardFallback = false, nil, nil, false
      if ns.btnSkin and ns.btnSkin.profSwapping and ns.btnSkin.profSwapping() then
        after(0.15, function()
          if not (PS.session.open and PS.session.api == "craft") then
            restoreCraftBlizzard()
            if prevKey and PS.session.key ~= prevKey and PS.isOpen(prevKey) then PS.close(prevKey) end
          end
        end)
      else
        restoreCraftBlizzard()
        if prevKey and PS.isOpen(prevKey) and not (ns.btnSkin and ns.btnSkin.professionsHeldKeep and ns.btnSkin.professionsHeldKeep() == prevKey) then
          if ns.btnSkin and ns.btnSkin.noteProfSwitchedOut then ns.btnSkin.noteProfSwitchedOut(prevKey) end
          PS.close(prevKey)
        end
      end
    end
  else
    if (PS.session.open and PS.session.api ~= "craft") or PS.isHidden(TradeSkillFrame) or PS.isHidden(ProfessionsFrame) then
      local prevKey = PS.session.key
      PS.session.open, PS.session.key, PS.session.api, PS.session.blizzardFallback = false, nil, nil, false
      if ns.btnSkin and ns.btnSkin.profSwapping and ns.btnSkin.profSwapping() then
        after(0.15, function()
          if not (PS.session.open and PS.session.api ~= "craft") then
            restoreTradeSkillBlizzard()
            if prevKey and PS.session.key ~= prevKey and PS.isOpen(prevKey) then PS.close(prevKey) end
          end
        end)
      else
        restoreTradeSkillBlizzard()
        if prevKey and PS.isOpen(prevKey) and not (ns.btnSkin and ns.btnSkin.professionsHeldKeep and ns.btnSkin.professionsHeldKeep() == prevKey) then
          if ns.btnSkin and ns.btnSkin.noteProfSwitchedOut then ns.btnSkin.noteProfSwitchedOut(prevKey) end
          PS.close(prevKey)
        end
      end
    end
  end
  pcall(PS.placeReopenIcon)
end

local function syncActionButtonsCombat(combatOn)
  for _, w in pairs(PS.windows) do
    if w.actionBtn then
      setBtnEnabled(w.actionBtn, not combatOn, w.theme.style.btnDisabled)
    end
    if w.targetApplyBtn then
      if combatOn then
        w._targetApplyEnabled = false
        w.targetApplyBtn._ffAttrType, w.targetApplyBtn._ffAttrMacro = nil, nil
        setBtnEnabled(w.targetApplyBtn, false, w.theme.style.btnDisabled)
      else
        TGT.syncApply(w)
      end
    end
    if w.craftOneBtn and not (PS.session.open and PS.session.key == w.theme.key) then
      local isDead = ns.btnSkin and ns.btnSkin.isPlayerDead and ns.btnSkin.isPlayerDead()
      setBtnEnabled(w.craftOneBtn, (not combatOn) and (not isDead), w.theme.style.btnDisabled)
    end
    if ns.btnSkin and ns.btnSkin.syncSecureOverlays and w.frame then
      ns.btnSkin.syncSecureOverlays(w.frame)
    end
  end
end

local evFrame = CreateFrame and CreateFrame("Frame") or nil
PS.eventFrame = evFrame
if evFrame then
  for _, ev in ipairs({
    "PLAYER_LOGIN", "ADDON_LOADED",
    "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_CLOSE",
    "CRAFT_SHOW", "CRAFT_UPDATE", "CRAFT_CLOSE",
    -- a skill-up: Forever says so with these, and not always TRADE_SKILL_UPDATE
    "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "NEW_RECIPE_LEARNED",
    "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN", "PLAYER_EQUIPMENT_CHANGED", "CURRENT_SPELL_CAST_CHANGED",
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
  }) do
    pcall(evFrame.RegisterEvent, evFrame, ev)
  end
  evFrame:SetScript("OnEvent", function(_, event, arg1, _, arg3)
    pcall(function()
      if event == "PLAYER_LOGIN" then
        watchBlizzardFrame(TradeSkillFrame, "tradeskill")
        watchBlizzardFrame(ProfessionsFrame, "tradeskill")
        watchBlizzardFrame(CraftFrame, "craft")
      elseif event == "ADDON_LOADED" then
        if arg1 == "Blizzard_TradeSkillUI" then
          watchBlizzardFrame(TradeSkillFrame, "tradeskill")
          enforceOverride()
        elseif arg1 == "Blizzard_Professions" then
          watchBlizzardFrame(ProfessionsFrame, "tradeskill")
          enforceOverride()
        elseif arg1 == "Blizzard_CraftUI" then
          watchBlizzardFrame(CraftFrame, "craft")
          enforceOverride()
        end
      elseif event == "TRADE_SKILL_SHOW" then
        onProfessionShow(false)
      elseif event == "NEW_RECIPE_LEARNED" then
        for _, win in pairs(PS.windows) do win._forceFullRefresh = true end
        local ak = PS.activeKey()
        if ak and PS.session.open and PS.session.key == ak then PS.refreshSoon(ak, "full") end
      elseif event == "SKILL_LINES_CHANGED" or event == "CHAT_MSG_SKILL" then
        local ak = PS.activeKey()
        if ak then PS.refreshSoon(ak, "skill") end
      elseif event == "TRADE_SKILL_UPDATE" or event == "TRADE_SKILL_LIST_UPDATE" or event == "TRADE_SKILL_DATA_SOURCE_CHANGED" then
        local prof = PS.currentProfession(false)
        local t = PS.matchProfession(prof)
        local tradeFrameShown = (type(ProfessionsFrame) == "table" and try(ProfessionsFrame.IsShown, ProfessionsFrame) == true)
          or (type(TradeSkillFrame) == "table" and try(TradeSkillFrame.IsShown, TradeSkillFrame) == true)
        if t and (not PS.session.open or PS.session.key ~= t.key) and tradeFrameShown then
          onProfessionShow(false) -- profession opened or switched in the game's window (or data arrived after TRADE_SKILL_SHOW)
        elseif t then
          if PS.session.open and PS.session.key == t.key and not PS.session.blizzardFallback and not inPieOrSecureClick() then enforceOverride(t.key, true) end
          if PS.isOpen(t.key) then PS.refreshSoon(t.key, (event == "TRADE_SKILL_LIST_UPDATE" or event == "TRADE_SKILL_DATA_SOURCE_CHANGED") and "list" or nil) end
        elseif PS.session.open and PS.session.api ~= "craft" and prof then
          onProfessionShow(false)
        end
      elseif event == "TRADE_SKILL_CLOSE" then
        onProfessionClose(false)
      elseif event == "CRAFT_SHOW" then
        onProfessionShow(true)
      elseif event == "CRAFT_UPDATE" then
        local prof, _, _, src = PS.currentProfession(true)
        if src ~= "craft" then prof = nil end
        local t = PS.matchProfession(prof)
        local craftFrameShown = type(CraftFrame) == "table" and try(CraftFrame.IsShown, CraftFrame) == true
        if t and (not PS.session.open or PS.session.key ~= t.key) and craftFrameShown then
          onProfessionShow(true)
        elseif t then
          if PS.session.open and PS.session.key == t.key and not PS.session.blizzardFallback and not inPieOrSecureClick() then enforceOverride(t.key, true) end
          if PS.isOpen(t.key) then PS.refreshSoon(t.key, (event == "TRADE_SKILL_LIST_UPDATE" or event == "TRADE_SKILL_DATA_SOURCE_CHANGED") and "list" or nil) end
        elseif PS.session.open and PS.session.api == "craft" and prof then
          onProfessionShow(true)
        end
      elseif event == "CRAFT_CLOSE" then
        onProfessionClose(true)
      elseif event == "BAG_UPDATE_DELAYED" then
        local ak = PS.activeKey()
        if ak then PS.refreshSoon(ak, "bags") end
      elseif event == "SPELL_UPDATE_COOLDOWN" or event == "BAG_UPDATE_COOLDOWN" then
        local ak = PS.activeKey()
        local w = ak and PS.windows[ak] or nil
        if w and w.frame and w.frame:IsShown() and w.cooldownBtn then
          w._cdCacheAt = nil
          PS.tickCooldown(ak)
        end
      elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        if ns.btnSkin and ns.btnSkin.bumpEquipRev then ns.btnSkin.bumpEquipRev() end
        local ak = PS.activeKey()
        if ak and PS.isOpen(ak) then PS.drawWindow(ak) end
      elseif event == "CURRENT_SPELL_CAST_CHANGED" then
        local ak = PS.activeKey()
        local w = ak and PS.windows[ak] or nil
        if w and w.frame and w.frame:IsShown() and w.targetSpec and w.targetSpec.mode == "enchant" then
          TGT.syncApply(w)
          if ns.btnSkin and ns.btnSkin.syncSecureOverlays then ns.btnSkin.syncSecureOverlays(w.frame) end
        end
      elseif event == "UNIT_SPELLCAST_START" and not isSecret(arg1) and arg1 == "player" then
        local ak = PS.activeKey()
        local w = ak and PS.windows[ak] or nil
        if w then
          local rec, dur = matchingRecipeForCast(w, arg3)
          if rec then
            w.lastCraftRecipe = rec
            if w.batch and w.batch.active then
              w.batch.castDur = dur
              w.batch.castEnd = nowTime() + dur
            end
            PS.startCraftAnim(rec, dur, ak)
          end
        end
      elseif event == "UNIT_SPELLCAST_SUCCEEDED" and not isSecret(arg1) and arg1 == "player" then
        local ak = PS.activeKey()
        local w = ak and PS.windows[ak] or nil
        if w then
          local rec = matchingRecipeForCast(w, arg3)
          if rec or w.anim.crafting then
            local doneName = (rec and rec.name) or (w.anim.crafting and w.anim.crafting.name)
              or (w.lastCraftRecipe and w.lastCraftRecipe.name) or w.theme.spell
            local doneQual = (rec and rec.quality) or (w.lastCraftRecipe and w.lastCraftRecipe.quality) or 1
            w.sessionCrafted = (w.sessionCrafted or 0) + 1
            if w.batch and w.batch.active then
              w.batch.done = min(w.batch.total, (w.batch.done or 0) + 1)
              w.batch.castEnd = nil
              if w.batch.done >= w.batch.total then
                w.batch = nil
                w._lastBatchText = nil
              end
            end
            PS.stopCraftAnim(ak)
            PS.playCraftedAnim(doneName, doneQual, ak)
            updateSessionPlaque(w)
            w._cdCacheAt = nil
            PS.refreshSoon(ak, "skill")
          end
        end
      elseif (event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED") and not isSecret(arg1) and arg1 == "player" then
        local ak = PS.activeKey()
        local w = ak and PS.windows[ak] or nil
        if w then
          if event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED" then
            w.batch = nil
            w._lastBatchText = nil
            updateSessionPlaque(w)
          end
          if w.anim.crafting then
            PS.stopCraftAnim(ak)
          elseif event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED" then
            updateProgressIdle(w)
          end
        end
      elseif event == "PLAYER_REGEN_DISABLED" then
        syncActionButtonsCombat(true)
      elseif event == "PLAYER_REGEN_ENABLED" then
        syncActionButtonsCombat(false)
        if not PS.session.open then
          restoreAllBlizzard()
        end
      elseif event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
        local ak = PS.activeKey()
        if ak and PS.isOpen(ak) then
          PS.drawWindow(ak)
          local w = PS.windows[ak]
          if w and w.frame and not inCombat() and ns.btnSkin and ns.btnSkin.syncSecureOverlays then
            ns.btnSkin.syncSecureOverlays(w.frame)
          end
        end
      end
    end)
  end)
  ns.btnSkin.onRecipeAsk(function()
    local ak = PS.activeKey()
    if ak then PS.drawWindow(ak) end
  end)
  if ns.btnSkin and ns.btnSkin.onItemInfo then
    ns.btnSkin.onItemInfo("profStudio", function(arrived)
      local ak = PS.activeKey()
      if ak then PS.patchArrivedItems(ak, arrived) end
    end)
  end
  watchBlizzardFrame(TradeSkillFrame, "tradeskill")
  watchBlizzardFrame(ProfessionsFrame, "tradeskill")
  watchBlizzardFrame(CraftFrame, "craft")
end
