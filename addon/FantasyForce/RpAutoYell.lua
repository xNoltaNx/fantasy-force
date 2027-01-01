-- FantasyForce smart context-aware auto-yell (RpAutoYell.lua):
-- Upgrades outgoing /say RP lines to /yell ONLY when the situation and line tone actually fit being yelled
-- AND a targeted friend, taunted enemy, or visible living teammate in your area is beyond /say range (~28 yd).
-- Quiet, personal, intimate, or spell-cast lines stay in /say; resting cities never auto-yell for party members.
-- Plain Lua 5.1, pure 7-bit ASCII, WoW Forever 12.0 secret-value-safe, zero Blizzard globals or frames touched.

local _, ns = ...
local AY = {}
if type(ns) == "table" then ns.RpAutoYell = AY end

local type, pcall, ipairs, tostring = type, pcall, ipairs, tostring
local strlower = string.lower

-- Explicitly personal, quiet, intimate, or spell-cast situations that must NEVER auto-yell.
AY.NEVER_YELL_SITS = {
  comfort = true, sorry = true, allgood = true, setting = true,
  joke = true, laugh = true, yes = true, no = true,
  thanks = true, yw = true, death = true, vendor = true, tradead = true,
  rest = true, bye = true, lore = true, roll = true,
  drunk = true, drunk_self = true, drunk_other = true,
  -- spell casts & actions (already go as /e in /say, kept here as defense-in-depth)
  water = true, food = true, managem = true, conjure = true,
  intellect = true, slowfall = true, dampen = true, amplify = true,
  armor = true, icearmor = true, magearmor = true,
  portal = true, teleport = true,
  orgrimmar = true, undercity = true, thunderbluff = true,
  stormwind = true, ironforge = true, darnassus = true,
  tporgrimmar = true, tpundercity = true, tpthunderbluff = true,
  tpstormwind = true, tpironforge = true, tpdarnassus = true,
  hearth = true, hearthstone = true,
  fish = true, fishing = true, cook = true, cooking = true,
  firstaid = true, alchemy = true, enchant = true,
  summon = true, stones = true, healthstone = true, soulstone = true,
  firestone = true, spellstone = true, demons = true,
  imp = true, voidwalker = true, succubus = true, incubus = true, sayaad = true, felhunter = true, sacrifice = true,
  fortitude = true, shield = true, spirit = true, shadowprot = true, fearward = true,
  mark = true, motw = true, thorns = true, innervate = true,
  blessing = true, blessings = true, might = true, wisdom = true, kings = true, protection = true,
  waterwalk = true, buff = true, heal = true, res = true, flight = true,
}

-- Projectable / call-out situations that naturally fit being yelled across a hall or square.
AY.YELLABLE_SITS = {
  onward = true, fight = true, taunt = true, victory = true,
  hello = true, welcome = true, cheers = true, grats = true,
  wish = true, recruit = true,
  group = true, guild = true, summoncall = true,
  -- class callouts when hailing from afar
  mage = true, warrior = true, priest = true, warlock = true,
  druid = true, shaman = true, paladin = true, hunter = true, rogue = true,
}

AY.INDOOR_YELL_SITS = {
  fight = true, taunt = true, onward = true, victory = true,
}

-- Word-bounded quiet / hushed / personal tone patterns (checked case-insensitively on raw emote + speech text).
AY.QUIET_PATTERNS = {
  "%f[%a]whisper%f[%A]",
  "%f[%a]whispers%f[%A]",
  "%f[%a]whispered%f[%A]",
  "%f[%a]whispering%f[%A]",
  "%f[%a]murmur%f[%A]",
  "%f[%a]murmurs%f[%A]",
  "%f[%a]murmured%f[%A]",
  "%f[%a]murmuring%f[%A]",
  "%f[%a]mutter%f[%A]",
  "%f[%a]mutters%f[%A]",
  "%f[%a]muttered%f[%A]",
  "%f[%a]muttering%f[%A]",
  "%f[%a]quietly%f[%A]",
  "%f[%a]softly%f[%A]",
  "%f[%a]low%s+voice%f[%A]",
  "%f[%a]under%s+the%s+breath%f[%A]",
  "%f[%a]under%s+%a+%s+breath%f[%A]",
  "%f[%a]hushed%f[%A]",
  "%f[%a]hush%f[%A]",
  "%f[%a]hushes%f[%A]",
  "%f[%a]leans%s+in%f[%A]",
  "%f[%a]lean%s+in%f[%A]",
  "%f[%a]leans%s+close%f[%A]",
  "%f[%a]lean%s+close%f[%A]",
  "%f[%a]leans%s+closer%f[%A]",
  "%f[%a]quiet%f[%A]",
  "%f[%a]gently%f[%A]",
  "%f[%a]sighs%f[%A]",
  "%f[%a]sigh%f[%A]",
  "%f[%a]sotto%f[%A]",
  "%f[%a]between%s+us%f[%A]",
  "%f[%a]just%s+between%f[%A]",
  "%f[%a]secret%f[%A]",
  "%f[%a]secrets%f[%A]",
  "%f[%a]secretly%f[%A]",
  "%f[%a]privately%f[%A]",
  "%f[%a]private%f[%A]",
}

local function isSecret(v)
  if v == nil then return false end
  if type(ns) == "table" and type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, s = pcall(issecretvalue, v)
    if ok and s then return true end
  end
  return false
end

local function charDB()
  if type(ns) == "table" and ns.rp and type(ns.rp.charDB) == "function" then
    return ns.rp.charDB()
  end
  if type(ns) == "table" and ns.AccentChat and type(ns.AccentChat.charDB) == "function" then
    return ns.AccentChat.charDB()
  end
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  return FantasyForceCharDB
end

local function trim(s)
  return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function extractText(lineOrText)
  if type(lineOrText) == "string" then return lineOrText end
  if type(lineOrText) == "table" then
    if type(lineOrText.text) == "string" then return lineOrText.text end
    if type(lineOrText[2]) == "string" then return lineOrText[2] end
  end
  return ""
end

local function sitKeyOf(sit)
  if type(sit) == "string" then
    local k = strlower(trim(sit))
    return k ~= "" and k or nil
  end
  if type(sit) == "table" and type(sit.key) == "string" then
    local k = strlower(trim(sit.key))
    return k ~= "" and k or nil
  end
  return nil
end

local function lineNamesTarget(line)
  local R = type(ns) == "table" and ns.RpLines or nil
  if R and type(R.named) == "function" and type(line) == "table" then
    return R.named(line)
  end
  local s = extractText(line)
  return s:find("%%t") ~= nil or s:find("{titled}", 1, true) ~= nil or s:find("{title}", 1, true) ~= nil
end

-- Per-character toggle (FantasyForceCharDB.rpAutoYell): default ON unless explicitly == false.
function AY.enabled()
  return charDB().rpAutoYell ~= false
end

function AY.setEnabled(on)
  if on then
    charDB().rpAutoYell = nil
  else
    charDB().rpAutoYell = false
  end
  if type(ns) == "table" and ns.ff and ns.ff.panel and ns.ff.panel.options and type(ns.ff.panel.refreshOptions) == "function" then
    pcall(ns.ff.panel.refreshOptions)
  end
  return AY.enabled()
end

-- True when raw line text (emote action or speech) carries quiet, hushed, or personal tone that should never be yelled.
function AY.isQuietOrPersonal(text)
  local raw = extractText(text)
  if raw == "" then return false end
  local low = strlower(raw)
  for _, pat in ipairs(AY.QUIET_PATTERNS) do
    if low:find(pat) then return true end
  end
  return false
end

-- True when the situation and raw line text both fit being projected as a /yell.
function AY.fitsYell(sit, lineText)
  if type(lineText) == "table" and lineText._drunk == true then return false end
  if type(sit) == "table" then
    if sit.action ~= nil or sit.spell ~= nil or sit.flyout ~= nil then return false end
  end
  local key = sitKeyOf(sit)
  if not key then return false end
  if AY.NEVER_YELL_SITS[key] then return false end
  if not AY.YELLABLE_SITS[key] then return false end
  if AY.isQuietOrPersonal(lineText) then return false end
  return true
end

-- Secret-safe unit boolean helper: returns true, false, or nil when unavailable/secret/errored.
local function unitFlag(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, res = pcall(fn, ...)
  if not ok or isSecret(res) then return nil end
  return res and true or false
end

-- Secret-safe CheckInteractDistance(unit, 4) (~28 yd, beyond /say's 25-yd hearing radius).
-- Returns true ONLY when CheckInteractDistance explicitly answers false (strictly non-secret boolean false).
local function outOfSayRange(unit)
  if type(CheckInteractDistance) ~= "function" then return false end
  local ok, res = pcall(CheckInteractDistance, unit, 4)
  if not ok or isSecret(res) then return false end
  return res == false
end

local function inSayRange(unit)
  if type(CheckInteractDistance) ~= "function" then return false end
  local ok, res = pcall(CheckInteractDistance, unit, 4)
  if not ok or isSecret(res) then return false end
  return res == true or res == 1
end

-- Secret-safe resting check: returns true if resting OR if IsResting errors/returns secret (fail safe).
local function isRestingSafe()
  if type(IsResting) ~= "function" then return false end
  local ok, res = pcall(IsResting)
  if not ok or isSecret(res) then return true end
  return res and true or false
end

-- Secret-safe instance check (guards WoW Forever 12.0 secret returns without crashing).
local function instanceInfoSafe()
  if type(IsInInstance) ~= "function" then return nil, nil end
  local ok, inInst, instType = pcall(IsInInstance)
  if not ok or isSecret(inInst) or isSecret(instType) then return nil, nil end
  return inInst and true or false, type(instType) == "string" and instType or nil
end

local function isInRaidSafe()
  local r = unitFlag(IsInRaid)
  if r ~= nil then return r end
  if type(GetNumRaidMembers) == "function" then
    local ok, n = pcall(GetNumRaidMembers)
    if ok and not isSecret(n) and type(n) == "number" then return n > 0 end
  end
  return false
end

local function isInGroupSafe()
  if isInRaidSafe() then return true end
  local g = unitFlag(IsInGroup)
  if g ~= nil then return g end
  if type(GetNumPartyMembers) == "function" then
    local ok, n = pcall(GetNumPartyMembers)
    if ok and not isSecret(n) and type(n) == "number" then return n > 0 end
  end
  return false
end

-- Decides whether an outgoing /say line should auto-upgrade to /yell based on tone, target, and visible teammates.
local function isIndoorsSafe(zoneInfo)
  if type(zoneInfo) == "table" and zoneInfo.indoors ~= nil then
    return zoneInfo.indoors == true
  end
  if type(IsIndoors) ~= "function" then return false end
  local ok, res = pcall(IsIndoors)
  if not ok or isSecret(res) then return false end
  return res and true or false
end

function AY.shouldYell(sit, line, chatType, zoneInfo)
  if chatType ~= "SAY" then return false end
  if not AY.enabled() then return false end
  if not AY.fitsYell(sit, line) then return false end
  if type(CheckInteractDistance) ~= "function" then return false end

  local key = sitKeyOf(sit)
  local inInst = instanceInfoSafe()
  local resting = (inInst ~= true) and (isRestingSafe() or (type(zoneInfo) == "table" and (zoneInfo.resting == true or zoneInfo.key == "city")))
  local indoors = isIndoorsSafe(zoneInfo)

  -- Case 1: Explicit friendly player target out of /say range (works even in resting capitals).
  if unitFlag(UnitExists, "target") == true then
    local canAttack = unitFlag(UnitCanAttack, "player", "target")
    local vis = unitFlag(UnitIsVisible, "target")
    local dead = unitFlag(UnitIsDeadOrGhost, "target")
    if unitFlag(UnitIsPlayer, "target") == true
      and unitFlag(UnitIsUnit, "target", "player") == false
      and canAttack == false
      and vis == true
      and dead == false then
      if outOfSayRange("target") then
        local townCallout = (key == "hello" or key == "welcome" or key == "grats" or key == "recruit")
        if (not resting or townCallout) and (not indoors or AY.INDOOR_YELL_SITS[key]) then return true end
      end
      -- Addressing a nearby friend directly with %t: stay in /say rather than yelling in their face.
      if inSayRange("target") and lineNamesTarget(line) then return false end
    end

    -- Case 2: Hostile enemy / boss taunt or fight callout out of /say range.
    if (key == "taunt" or key == "fight")
      and canAttack == true
      and vis == true
      and dead == false
      and outOfSayRange("target") then
      return true
    end
  end

  -- Case 3: Group / party / raid members out of /say range (Dungeons & Open World ONLY; never resting capitals;
  -- closed indoor rooms only auto-yell combat/callouts: fight, taunt, onward, victory).
  if resting then return false end
  if indoors and not AY.INDOOR_YELL_SITS[key] then return false end

  local inRaid = isInRaidSafe()
  local inGroup = inRaid or isInGroupSafe()
  if not inGroup then return false end

  local prefix = inRaid and "raid" or "party"
  local limit = inRaid and 40 or 4
  local visibleCount, anyFar = 0, false
  for i = 1, limit do
    local u = prefix .. i
    if unitFlag(UnitExists, u) == true
      and unitFlag(UnitIsUnit, u, "player") == false
      and unitFlag(UnitIsVisible, u) == true
      and unitFlag(UnitIsDeadOrGhost, u) == false
      and unitFlag(UnitIsConnected, u) == true then
      visibleCount = visibleCount + 1
      if outOfSayRange(u) then anyFar = true end
    end
  end
  return visibleCount > 0 and anyFar
end

-- /rp autoyell [on|off]
function AY.slash(rest)
  local arg = strlower(trim(rest))
  if arg == "on" or arg == "1" or arg == "true" then
    AY.setEnabled(true)
    return "Smart auto-yell is ON: call-out lines yell when your target or visible teammates are beyond /say range."
  elseif arg == "off" or arg == "0" or arg == "false" then
    AY.setEnabled(false)
    return "Smart auto-yell is OFF: /say lines stay in /say."
  elseif arg == "status" then
    return AY.enabled()
      and "Smart auto-yell is ON: call-out lines yell when your target or visible teammates are beyond /say range."
      or "Smart auto-yell is OFF: /say lines stay in /say."
  elseif arg == "" or arg == "toggle" then
    local nowOn = AY.setEnabled(not AY.enabled())
    return nowOn
      and "Smart auto-yell is ON: call-out lines yell when your target or visible teammates are beyond /say range."
      or "Smart auto-yell is OFF: /say lines stay in /say."
  end
  return "Usage: /rp autoyell [on|off] (currently " .. (AY.enabled() and "ON" or "OFF") .. ")."
end

return AY
