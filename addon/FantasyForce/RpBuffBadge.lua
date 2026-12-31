-- FantasyForce RP lines, smart-buff corner badge (RpBuffBadge.lua):
-- Attaches a crisp 24x24 corner ability-icon badge + breathing class-colored rim glow + 1-click combat-safe cast
-- onto the floating RP icon (FantasyForceRpIcon) whenever RpBuffs' smart-buff queue (B.up / B.upNow) has a needed
-- self-buff, group buff, or conjured stone/gem. Completely hidden with ZERO idle OnUpdate when everyone is buffed.
--
-- 100% combat-safe: ZERO SecureActionButtonTemplate children or anchors on FantasyForceRpIcon or BB.badge.
-- The 1-click cast overlay (FantasyForceRpBuffBadgeCast) lives strictly on UIParent via BtnSkin.attachSecureOverlay,
-- hides cleanly on PLAYER_REGEN_DISABLED, and re-arms on PLAYER_REGEN_ENABLED. Plain Lua 5.1, zero taint, zero
-- UISpecialFrames.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWheel or not ns.rpBuffs or not ns.rpActions
  or not ns.RpClasses or not ns.ff or not ns.ffx then return end

local rp, wheel, B, A, C = ns.rp, ns.rpWheel, ns.rpBuffs, ns.rpActions, ns.RpClasses
local R, x, BS = ns.RpLines, ns.ffx, ns.btnSkin
local try, str, print_ = ns.try, ns.str, ns.print
local num, initDB, newFrame, hideTooltip = x.num, x.initDB, x.newFrame, x.hideTooltip
local type, ipairs, pairs, pcall, tostring = type, ipairs, pairs, pcall, tostring
local cos, min, max, floor = math.cos, math.min, math.max, math.floor
local tconcat = table.concat

local BB = {
  DEBOUNCE = 0.20,
  RAID_DEBOUNCE = 1.50,
  PULSE_MIN = 0.22,
  PULSE_MAX = 0.88,
  PULSE_SPEED = 3.2,
  RING_PULSE_MIN = 0.35,
  RING_PULSE_MAX = 0.96,
  BADGE_GLOW_MIN_ALPHA = 0.12,
  BADGE_GLOW_MAX_ALPHA = 0.60,
  BADGE_THROB_SCALE = 1.13,
  BADGE_GLOW_MIN_SCALE = 1.05,
  BADGE_GLOW_MAX_SCALE = 1.50,
  GLOW_MIN_SCALE = 1.72,
  GLOW_MAX_SCALE = 2.18,
  RING_MIN_SCALE = 1.12,
  RING_MAX_SCALE = 1.24,
  BADGE_SIZE = 24,
  ICON_SIZE = 15.6, -- its corners under the ring's band, as wheel.ICON_FRAC
  CROP = 0.08,
  PILL_H = 14,
  COMBAT_ALPHA = 0.55,
  COMBAT_GLOW_ALPHA = 0.32,
  OVERLAY_NAME = "FantasyForceRpBuffBadgeCast",
  BADGE_NAME = "FantasyForceRpBuffBadge",
}
ns.rpBuffBadge = BB

BB.CLASS_COLORS = {
  WARRIOR = { r = 0.78, g = 0.61, b = 0.43 },
  PALADIN = { r = 0.96, g = 0.55, b = 0.73 },
  HUNTER  = { r = 0.67, g = 0.83, b = 0.45 },
  ROGUE   = { r = 1.00, g = 0.96, b = 0.41 },
  PRIEST  = { r = 1.00, g = 1.00, b = 1.00 },
  SHAMAN  = { r = 0.00, g = 0.44, b = 0.87 },
  MAGE    = { r = 0.25, g = 0.78, b = 0.92 },
  WARLOCK = { r = 0.53, g = 0.53, b = 0.93 },
  DRUID   = { r = 1.00, g = 0.49, b = 0.04 },
}

BB.CLASS_NAMES = {
  WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue",
  PRIEST = "Priest", SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid",
}

-- Fallback WoW Classic icon filenames (resolved through RpLines.iconPath when live GetSpellTexture returns nil).
BB.SPELL_ICONS = {
  ["Arcane Intellect"] = "Spell_Holy_MagicalSentry",
  ["Arcane Brilliance"] = "Spell_Holy_ArcaneIntellect",
  ["Mage Armor"] = "Spell_MageArmor",
  ["Ice Armor"] = "Spell_Frost_FrostArmor02",
  ["Frost Armor"] = "Spell_Frost_FrostArmor02",
  ["Inner Fire"] = "Spell_Holy_InnerFire",
  ["Power Word: Fortitude"] = "Spell_Holy_WordFortitude",
  ["Prayer of Fortitude"] = "Spell_Holy_PrayerOfFortitude",
  ["Divine Spirit"] = "Spell_Holy_DivineSpirit",
  ["Prayer of Spirit"] = "Spell_Holy_PrayerofSpirit",
  ["Shadow Protection"] = "Spell_Shadow_AntiShadow",
  ["Prayer of Shadow Protection"] = "Spell_Holy_PrayerofShadowProtection",
  ["Touch of Weakness"] = "Spell_Shadow_DeadofNight",
  ["Shadowguard"] = "Spell_Nature_LightningShield",
  ["Fear Ward"] = "Spell_Holy_Excorcism",
  ["Dampen Magic"] = "Spell_Nature_AbolishMagic",
  ["Amplify Magic"] = "Spell_Holy_FlashHeal",
  ["Detect Greater Invisibility"] = "Spell_Shadow_DetectInvisibility",
  ["Detect Invisibility"] = "Spell_Shadow_DetectInvisibility",
  ["Detect Lesser Invisibility"] = "Spell_Shadow_DetectInvisibility",
  ["Unending Breath"] = "Spell_Shadow_DemonBreath",
  ["Water Shield"] = "Ability_Shaman_WaterShield",
  ["Water Breathing"] = "Spell_Shadow_DemonBreath",
  ["Water Walking"] = "Spell_Frost_WindWalkOn",
  ["Aspect of the Monkey"] = "Ability_Hunter_AspectOfTheMonkey",
  ["Aspect of the Cheetah"] = "Ability_Mount_JungleTiger",
  ["Aspect of the Pack"] = "Ability_Mount_WhiteTiger",
  ["Aspect of the Wild"] = "Spell_Nature_ProtectionformNature",
  ["Create Firestone (Major)"] = "INV_Ammo_FireTar",
  ["Create Firestone (Greater)"] = "INV_Ammo_FireTar",
  ["Create Firestone"] = "INV_Ammo_FireTar",
  ["Create Firestone (Lesser)"] = "INV_Ammo_FireTar",
  ["Create Spellstone (Major)"] = "INV_Misc_Gem_Sapphire_01",
  ["Create Spellstone (Greater)"] = "INV_Misc_Gem_Sapphire_01",
  ["Create Spellstone"] = "INV_Misc_Gem_Sapphire_01",
  ["Mark of the Wild"] = "Spell_Nature_Regeneration",
  ["Gift of the Wild"] = "Spell_Nature_GiftoftheWild",
  ["Thorns"] = "Spell_Nature_Thorns",
  ["Omen of Clarity"] = "Spell_Nature_CrystalBall",
  ["Demon Armor"] = "Spell_Shadow_RagingScream",
  ["Demon Skin"] = "Spell_Shadow_RagingScream",
  ["Lightning Shield"] = "Spell_Nature_LightningShield",
  ["Aspect of the Hawk"] = "Spell_Nature_RavenForm",
  ["Trueshot Aura"] = "Ability_TrueShot",
  ["Devotion Aura"] = "Spell_Holy_DevotionAura",
  ["Retribution Aura"] = "Spell_Holy_AuraOfLight",
  ["Concentration Aura"] = "Spell_Holy_MindSooth",
  ["Sanctity Aura"] = "Spell_Holy_MindVision",
  ["Shadow Resistance Aura"] = "Spell_Shadow_SealOfKings",
  ["Frost Resistance Aura"] = "Spell_Frost_WizardMark",
  ["Fire Resistance Aura"] = "Spell_Fire_SealOfFire",
  ["Righteous Fury"] = "Spell_Holy_SealOfFury",
  ["Blessing of Kings"] = "Spell_Magic_MageArmor",
  ["Greater Blessing of Kings"] = "Spell_Magic_GreaterBlessingofKings",
  ["Blessing of Wisdom"] = "Spell_Holy_SealOfWisdom",
  ["Greater Blessing of Wisdom"] = "Spell_Holy_GreaterBlessingofWisdom",
  ["Blessing of Might"] = "Spell_Holy_FistOfJustice",
  ["Greater Blessing of Might"] = "Spell_Holy_GreaterBlessingofKing",
  ["Blessing of Salvation"] = "Spell_Holy_SealOfSalvation",
  ["Greater Blessing of Salvation"] = "Spell_Holy_GreaterBlessingofSalvation",
  ["Blessing of Light"] = "Spell_Holy_PrayerOfHealing02",
  ["Greater Blessing of Light"] = "Spell_Holy_GreaterBlessingofLight",
  ["Blessing of Sanctuary"] = "Spell_Nature_LightningShield",
  ["Greater Blessing of Sanctuary"] = "Spell_Holy_GreaterBlessingofSanctuary",
  ["Battle Shout"] = "Ability_Warrior_BattleShout",
  ["Conjure Mana Ruby"] = "INV_Misc_Gem_Ruby_01",
  ["Conjure Mana Citrine"] = "INV_Misc_Gem_Ruby_01",
  ["Conjure Mana Jade"] = "INV_Misc_Gem_Ruby_01",
  ["Conjure Mana Agate"] = "INV_Misc_Gem_Ruby_01",
  ["Create Healthstone (Major)"] = "INV_Stone_04",
  ["Create Healthstone (Greater)"] = "INV_Stone_04",
  ["Create Healthstone"] = "INV_Stone_04",
  ["Create Healthstone (Lesser)"] = "INV_Stone_04",
  ["Create Healthstone (Minor)"] = "INV_Stone_04",
  ["Create Soulstone (Major)"] = "Spell_Shadow_SoulGem",
  ["Create Soulstone (Greater)"] = "Spell_Shadow_SoulGem",
  ["Create Soulstone"] = "Spell_Shadow_SoulGem",
  ["Create Soulstone (Lesser)"] = "Spell_Shadow_SoulGem",
  ["Create Soulstone (Minor)"] = "Spell_Shadow_SoulGem",
  ["Soulstone Resurrection"] = "Spell_Shadow_SoulGem",
}

-- Spell-matched glow/ring colors keyed by spell name / base spell (school, gem, or buff hue).
BB.SPELL_COLORS = {
  -- Mage
  ["Arcane Intellect"] = { r = 0.30, g = 0.78, b = 1.00 },
  ["Arcane Brilliance"] = { r = 0.30, g = 0.78, b = 1.00 },
  ["Mage Armor"] = { r = 0.78, g = 0.42, b = 1.00 },
  ["Ice Armor"] = { r = 0.45, g = 0.88, b = 1.00 },
  ["Frost Armor"] = { r = 0.45, g = 0.88, b = 1.00 },
  ["Conjure Mana Ruby"] = { r = 0.96, g = 0.32, b = 0.52 },
  ["Conjure Mana Citrine"] = { r = 1.00, g = 0.78, b = 0.26 },
  ["Conjure Mana Jade"] = { r = 0.32, g = 0.92, b = 0.54 },
  ["Conjure Mana Agate"] = { r = 0.32, g = 0.86, b = 0.88 },
  -- Priest
  ["Power Word: Fortitude"] = { r = 0.96, g = 0.92, b = 0.76 },
  ["Prayer of Fortitude"] = { r = 0.96, g = 0.92, b = 0.76 },
  ["Divine Spirit"] = { r = 0.56, g = 0.84, b = 1.00 },
  ["Prayer of Spirit"] = { r = 0.56, g = 0.84, b = 1.00 },
  ["Shadow Protection"] = { r = 0.74, g = 0.36, b = 0.98 },
  ["Prayer of Shadow Protection"] = { r = 0.74, g = 0.36, b = 0.98 },
  ["Touch of Weakness"] = { r = 0.68, g = 0.34, b = 0.96 },
  ["Shadowguard"] = { r = 0.62, g = 0.38, b = 0.96 },
  ["Inner Fire"] = { r = 1.00, g = 0.78, b = 0.30 },
  ["Fear Ward"] = { r = 0.96, g = 0.84, b = 0.42 },
  ["Dampen Magic"] = { r = 0.42, g = 0.72, b = 0.98 },
  ["Amplify Magic"] = { r = 0.98, g = 0.68, b = 0.34 },
  ["Detect Greater Invisibility"] = { r = 0.70, g = 0.46, b = 0.98 },
  ["Detect Invisibility"] = { r = 0.70, g = 0.46, b = 0.98 },
  ["Detect Lesser Invisibility"] = { r = 0.70, g = 0.46, b = 0.98 },
  ["Unending Breath"] = { r = 0.36, g = 0.86, b = 0.92 },
  ["Water Breathing"] = { r = 0.30, g = 0.82, b = 0.96 },
  ["Water Walking"] = { r = 0.44, g = 0.86, b = 1.00 },
  ["Aspect of the Monkey"] = { r = 0.88, g = 0.76, b = 0.40 },
  ["Aspect of the Cheetah"] = { r = 0.96, g = 0.82, b = 0.32 },
  ["Aspect of the Pack"] = { r = 0.92, g = 0.88, b = 0.46 },
  ["Aspect of the Wild"] = { r = 0.46, g = 0.90, b = 0.48 },
  -- Druid
  ["Mark of the Wild"] = { r = 0.34, g = 0.92, b = 0.48 },
  ["Gift of the Wild"] = { r = 0.34, g = 0.92, b = 0.48 },
  ["Thorns"] = { r = 0.78, g = 0.74, b = 0.28 },
  ["Omen of Clarity"] = { r = 0.38, g = 0.94, b = 0.82 },
  -- Paladin
  ["Blessing of Kings"] = { r = 1.00, g = 0.82, b = 0.26 },
  ["Greater Blessing of Kings"] = { r = 1.00, g = 0.82, b = 0.26 },
  ["Blessing of Wisdom"] = { r = 0.36, g = 0.72, b = 1.00 },
  ["Greater Blessing of Wisdom"] = { r = 0.36, g = 0.72, b = 1.00 },
  ["Blessing of Might"] = { r = 0.98, g = 0.48, b = 0.24 },
  ["Greater Blessing of Might"] = { r = 0.98, g = 0.48, b = 0.24 },
  ["Blessing of Salvation"] = { r = 0.76, g = 0.70, b = 0.98 },
  ["Greater Blessing of Salvation"] = { r = 0.76, g = 0.70, b = 0.98 },
  ["Blessing of Sanctuary"] = { r = 0.92, g = 0.74, b = 0.36 },
  ["Greater Blessing of Sanctuary"] = { r = 0.92, g = 0.74, b = 0.36 },
  ["Blessing of Light"] = { r = 1.00, g = 0.92, b = 0.56 },
  ["Greater Blessing of Light"] = { r = 1.00, g = 0.92, b = 0.56 },
  ["Devotion Aura"] = { r = 1.00, g = 0.78, b = 0.32 },
  ["Retribution Aura"] = { r = 1.00, g = 0.78, b = 0.32 },
  ["Concentration Aura"] = { r = 1.00, g = 0.78, b = 0.32 },
  ["Sanctity Aura"] = { r = 1.00, g = 0.78, b = 0.32 },
  ["Shadow Resistance Aura"] = { r = 1.00, g = 0.78, b = 0.32 },
  ["Frost Resistance Aura"] = { r = 1.00, g = 0.78, b = 0.32 },
  ["Fire Resistance Aura"] = { r = 1.00, g = 0.78, b = 0.32 },
  ["Righteous Fury"] = { r = 1.00, g = 0.78, b = 0.32 },
  -- Warlock
  ["Demon Armor"] = { r = 0.86, g = 0.34, b = 0.80 },
  ["Demon Skin"] = { r = 0.86, g = 0.34, b = 0.80 },
  ["Create Healthstone (Major)"] = { r = 0.28, g = 0.96, b = 0.44 },
  ["Create Healthstone (Greater)"] = { r = 0.28, g = 0.96, b = 0.44 },
  ["Create Healthstone"] = { r = 0.28, g = 0.96, b = 0.44 },
  ["Create Healthstone (Lesser)"] = { r = 0.28, g = 0.96, b = 0.44 },
  ["Create Healthstone (Minor)"] = { r = 0.28, g = 0.96, b = 0.44 },
  ["Create Soulstone (Major)"] = { r = 0.72, g = 0.44, b = 1.00 },
  ["Create Soulstone (Greater)"] = { r = 0.72, g = 0.44, b = 1.00 },
  ["Create Soulstone"] = { r = 0.72, g = 0.44, b = 1.00 },
  ["Create Soulstone (Lesser)"] = { r = 0.72, g = 0.44, b = 1.00 },
  ["Create Soulstone (Minor)"] = { r = 0.72, g = 0.44, b = 1.00 },
  ["Soulstone Resurrection"] = { r = 0.72, g = 0.44, b = 1.00 },
  -- Shaman
  ["Lightning Shield"] = { r = 0.30, g = 0.76, b = 1.00 },
  ["Water Shield"] = { r = 0.28, g = 0.88, b = 0.96 },
  -- Hunter
  ["Aspect of the Hawk"] = { r = 0.96, g = 0.74, b = 0.28 },
  ["Trueshot Aura"] = { r = 0.52, g = 0.90, b = 0.38 },
  -- Warrior
  ["Battle Shout"] = { r = 0.96, g = 0.42, b = 0.28 },
}

local SPELL_COLOR_PATTERNS = {
  { "Healthstone", { r = 0.28, g = 0.96, b = 0.44 } },
  { "Soulstone",   { r = 0.72, g = 0.44, b = 1.00 } },
  { "Firestone",   { r = 1.00, g = 0.52, b = 0.18 } },
  { "Spellstone",  { r = 0.48, g = 0.62, b = 1.00 } },
  { "Mana Ruby",   { r = 0.96, g = 0.32, b = 0.52 } },
  { "Mana Citrine",{ r = 1.00, g = 0.78, b = 0.26 } },
  { "Mana Jade",   { r = 0.32, g = 0.92, b = 0.54 } },
  { "Mana Agate",  { r = 0.32, g = 0.86, b = 0.88 } },
}

-- Also index any class situation/flyout spell icons defined in RpClasses.CLASSES.
if type(C.CLASSES) == "table" then
  local function indexSpellIcon(sp, icon)
    if type(icon) ~= "string" or icon == "" then return end
    if type(sp) == "string" and sp ~= "" and not BB.SPELL_ICONS[sp] then
      BB.SPELL_ICONS[sp] = icon
    elseif type(sp) == "table" then
      for _, n in ipairs(sp) do
        if type(n) == "string" and n ~= "" and not BB.SPELL_ICONS[n] then
          BB.SPELL_ICONS[n] = icon
        end
      end
    end
  end
  for _, list in pairs(C.CLASSES) do
    if type(list) == "table" then
      for _, sit in ipairs(list) do
        if type(sit.action) == "table" then indexSpellIcon(sit.action.spell, sit.icon) end
        for _, fly in ipairs(sit.flyout or {}) do
          indexSpellIcon(fly.spell, fly.icon or sit.icon)
        end
      end
    end
  end
end

-- ----------------------------------------------------------------- helpers --

local function secret(v)
  if type(ns.secret) == "function" then
    local ok, res = pcall(ns.secret, v)
    if ok and res then return true end
  end
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

local function sstr(v)
  if secret(v) then return "" end
  return str(v)
end

local function sbool(v, d)
  if secret(v) then return d end
  return v and true or false
end

local function clamp01(v)
  if v < 0 then return 0 end
  if v > 1 then return 1 end
  return v
end

-- The fight proper, PLAYER_REGEN_DISABLED to PLAYER_REGEN_ENABLED: its end always sends an event.
local function lockedDown()
  return BB.combatMode or sbool(try(InCombatLockdown), false)
end

-- Whether to count as in a fight, when 12.0 may hide auras: the fight proper, the moment of a pull before
-- PLAYER_REGEN_DISABLED, and a boss encounter still on (its auras stay hidden while you're out of the fight).
function BB.inCombat()
  return lockedDown() or sbool(try(UnitAffectingCombat, "player"), false) or sbool(try(IsEncounterInProgress), false)
end

-- Persistence in FantasyForceDB.rpBuffBadge (default true).
function BB.isEnabled()
  local ok, db = pcall(initDB)
  if ok and type(db) == "table" and db.rpBuffBadge == false then
    return false
  end
  return true
end

function BB.setEnabled(on)
  local ok, db = pcall(initDB)
  if ok and type(db) == "table" then
    db.rpBuffBadge = on and true or false
  end
  BB.refresh()
  return BB.isEnabled()
end

local function getClassInfo()
  local loc, file = try(UnitClass, "player")
  local classFile = sstr(file):upper()
  local className = sstr(loc)
  if (className == "" or className == classFile) and classFile ~= "" then
    local locMap = type(LOCALIZED_CLASS_NAMES_MALE) == "table" and LOCALIZED_CLASS_NAMES_MALE or nil
    local mapped = locMap and locMap[classFile] or nil
    if not secret(mapped) and type(mapped) == "string" and mapped ~= "" then
      className = mapped
    else
      className = BB.CLASS_NAMES[classFile] or (classFile:sub(1, 1) .. classFile:sub(2):lower())
    end
  end
  if className == "" then className = "Adventurer" end

  local src
  if classFile ~= "" and type(RAID_CLASS_COLORS) == "table" then
    local rc = RAID_CLASS_COLORS[classFile]
    if not secret(rc) and type(rc) == "table"
      and not secret(rc.r) and not secret(rc.g) and not secret(rc.b)
      and type(rc.r) == "number" and type(rc.g) == "number" and type(rc.b) == "number" then
      src = rc
    end
  end
  if not src and classFile ~= "" then src = BB.CLASS_COLORS[classFile] end
  if not src then src = { r = 1.00, g = 0.82, b = 0.00 } end
  return classFile, className, { r = clamp01(src.r), g = clamp01(src.g), b = clamp01(src.b) }
end

-- Resolves the glow/ring color for a missing buff: exact spell, base spell, ranked stone/gem substring, else fallbackColor.
function BB.spellColor(spellName, baseSpell, fallbackColor)
  local c
  local s1 = not secret(spellName) and type(spellName) == "string" and spellName ~= "" and spellName or nil
  local s2 = not secret(baseSpell) and type(baseSpell) == "string" and baseSpell ~= "" and baseSpell or nil
  if s1 then c = BB.SPELL_COLORS[s1] end
  if not c and s2 then c = BB.SPELL_COLORS[s2] end
  if not c then
    for _, p in ipairs(SPELL_COLOR_PATTERNS) do
      if (s1 and s1:find(p[1], 1, true)) or (s2 and s2:find(p[1], 1, true)) then
        c = p[2]
        break
      end
    end
  end
  if not c and type(fallbackColor) == "table"
    and not secret(fallbackColor.r) and not secret(fallbackColor.g) and not secret(fallbackColor.b)
    and type(fallbackColor.r) == "number" and type(fallbackColor.g) == "number" and type(fallbackColor.b) == "number" then
    c = fallbackColor
  end
  if not c then c = { r = 1.00, g = 0.82, b = 0.00 } end
  return { r = clamp01(c.r), g = clamp01(c.g), b = clamp01(c.b) }
end

local function validTexture(tex)
  if tex == nil or secret(tex) then return false end
  if type(tex) == "number" then return tex ~= 0 and tex ~= 134400 end
  if type(tex) == "string" then return tex ~= "" and tex ~= "Interface\\Icons\\INV_Misc_QuestionMark" end
  return false
end

function BB.spellIcon(spell, baseSpell)
  local names = {}
  if type(spell) == "string" and spell ~= "" then names[#names + 1] = spell end
  if type(baseSpell) == "string" and baseSpell ~= "" and baseSpell ~= spell then names[#names + 1] = baseSpell end

  for _, sp in ipairs(names) do
    if type(C_Spell) == "table" and type(C_Spell.GetSpellTexture) == "function" then
      local tex = try(C_Spell.GetSpellTexture, sp)
      if validTexture(tex) then return tex end
    end
    if type(GetSpellTexture) == "function" then
      local tex = try(GetSpellTexture, sp)
      if validTexture(tex) then return tex end
    end
  end

  for _, sp in ipairs(names) do
    local mapped = BB.SPELL_ICONS[sp]
    if mapped then
      if R and type(R.iconPath) == "function" then return R.iconPath(mapped) end
      return "Interface\\Icons\\" .. mapped
    end
  end

  if R and type(R.iconPath) == "function" then return R.iconPath(R.ICON_NONE) end
  return "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function targetLabel(r)
  if type(r) ~= "table" then return "" end
  if r.unit == "player" then return "You" end
  if r.realName ~= false and type(r.name) == "string" and r.name ~= "" then return r.name end
  return tostring(r.unit or "Ally")
end

local function pickTargetLabel(pick)
  if type(pick) ~= "table" then return "You" end
  if pick.unit == "player" then return "You" end
  if type(pick.name) == "string" and pick.name ~= "" then return pick.name end
  if type(pick.who) == "string" and pick.who ~= "" then return pick.who end
  return tostring(pick.unit or "Ally")
end

-- Who a pick's cast reaches, for the tooltip's click line: " on Sylvi"; a group version " (group)" or " (raid)"; a
-- Greater Blessing " on Warriors"; nothing for a conjure.
local function pickScope(pick)
  if type(pick) == "table" and pick.conjure then return "" end
  if type(pick) == "table" and pick.group then
    if pick.byClass then
      local class = BB.CLASS_NAMES[pick.class]
      return class and (" on " .. class .. "s") or " (class)"
    end
    return sbool(try(IsInRaid), false) and " (raid)" or " (group)"
  end
  return " on " .. pickTargetLabel(pick)
end

local function formatTargets(targets)
  if type(targets) ~= "table" or #targets == 0 then return "" end
  if #targets <= 3 then return tconcat(targets, ", ") end
  return targets[1] .. ", " .. targets[2] .. " (+" .. tostring(#targets - 2) .. " more)"
end

-- ------------------------------------------------------------- live scanner --

-- Scans FantasyForce's exact smart-buff queue (B.up / B.upNow: self-buff -> C.CONJURE_UP -> C.BUFF_UP).
-- Returns structured summary table, or nil when everyone in reach is buffed.
function BB.scan()
  local combat = BB.inCombat()
  local nextLine, nextPick
  if not combat then
    local ok, line, pick = pcall(B.upNow, true)
    if ok then nextLine, nextPick = line, pick end
  else
    local ok, pick = pcall(B.up, true)
    if ok and type(pick) == "table" and pick.line then
      nextPick = pick
      nextLine = nil
    end
  end

  if type(nextPick) ~= "table" or type(nextPick.line) ~= "string" or nextPick.line == "" then
    return nil
  end

  local classFile, className, classColor = getClassInfo()
  local needs = {}
  local missingTotal = 0
  local kinCovered = {}

  -- Scan every enabled Smart Buff entry in the player's configured priority order (B.effectiveQueue).
  local queue = type(B.effectiveQueue) == "function" and B.effectiveQueue(classFile) or {}
  for _, entry in ipairs(queue) do
    if entry.kind == "self" then
      local okSelf, selfPick = pcall(B.evalEntry, entry, true)
      if okSelf and type(selfPick) == "table" and type(selfPick.line) == "string" and selfPick.line ~= "" then
        needs[#needs + 1] = {
          spell = selfPick.spell,
          base = selfPick.base or selfPick.spell,
          icon = BB.spellIcon(selfPick.spell, selfPick.base),
          isSelf = true,
          count = 1,
          targets = { "You" },
          left = selfPick.left,
        }
        missingTotal = missingTotal + 1
      end
    elseif entry.kind == "conjure" then
      local okConj, conjPick = pcall(B.evalEntry, entry, true)
      if okConj and type(conjPick) == "table" and type(conjPick.line) == "string" and conjPick.line ~= "" then
        needs[#needs + 1] = {
          spell = conjPick.spell,
          base = conjPick.base or conjPick.spell,
          icon = BB.spellIcon(conjPick.spell),
          isSelf = true,
          conjure = true,
          count = 1,
          targets = { "You" },
        }
        missingTotal = missingTotal + 1
      end
    elseif entry.soulstone then
      local okSs, ssPick = pcall(B.evalEntry, entry, true)
      if okSs and type(ssPick) == "table" and type(ssPick.line) == "string" and ssPick.line ~= "" then
        needs[#needs + 1] = {
          spell = ssPick.spell,
          base = ssPick.base or ssPick.spell,
          icon = BB.spellIcon(ssPick.spell, "Create Soulstone (Major)"),
          isSelf = ssPick.unit == "player",
          soulstone = true,
          count = 1,
          targets = { pickTargetLabel(ssPick) },
          left = ssPick.left,
        }
        missingTotal = missingTotal + 1
      end
    elseif entry.kind == "buff" then
      local okSpec, spec, baseSpell = pcall(B.spec, { spell = entry.spell })
      if (not okSpec or not spec) and type(entry.spec) == "table" then
        spec, baseSpell = entry.spec, entry.spell
      end
      if spec and baseSpell then
        local okRowPick, rowPick = pcall(B.pick, { spell = entry.spell }, entry, true)
        if okRowPick and type(rowPick) == "table" and type(rowPick.line) == "string" and rowPick.line ~= "" then
          local refresh = B.refreshWindow(entry)
          local checkSpec = entry.kin and { auras = entry.kin, who = spec.who, group = spec.group, selfOnly = spec.selfOnly, needUsable = spec.needUsable, reagents = spec.reagents, conflicts = spec.conflicts } or spec
          local okCand, list = pcall(B.entryCandidates, checkSpec, baseSpell, entry, true)
          local covered = entry.kin and kinCovered[entry.kin] or nil
          if entry.kin and not covered then
            covered = {}
            kinCovered[entry.kin] = covered
          end

          local targets = {}
          local seenUnit = {}
          local function addRec(r)
            local key = r.name or r.unit
            if not key or seenUnit[key] then return end
            if covered and covered[key] then return end
            seenUnit[key] = true
            if covered then covered[key] = true end
            targets[#targets + 1] = targetLabel(r)
          end

          if okCand and type(list) == "table" then
            for _, r in ipairs(list) do
              if r.need and not B.skipped(baseSpell, r) and not (type(B.isStrongerBlocked) == "function" and B.isStrongerBlocked(baseSpell, r, checkSpec)) then addRec(r) end
            end
            for _, r in ipairs(list) do
              if not r.need and r.left and r.left < refresh and not (type(B.isStrongerBlocked) == "function" and B.isStrongerBlocked(baseSpell, r, checkSpec)) then addRec(r) end
            end
          end

          if #targets > 0 then
            local displaySpell = rowPick.spell or baseSpell
            needs[#needs + 1] = {
              spell = displaySpell,
              base = baseSpell,
              icon = BB.spellIcon(displaySpell, baseSpell),
              isSelf = spec.selfOnly and true or false,
              group = rowPick.group and true or false,
              count = #targets,
              targets = targets,
              left = rowPick.left,
            }
            missingTotal = missingTotal + #targets
          end
        end
      end
    end
  end

  -- Defensive fallback if nextPick existed but no detailed row matched
  if #needs == 0 then
    needs[1] = {
      spell = nextPick.spell,
      base = nextPick.base or nextPick.spell,
      icon = BB.spellIcon(nextPick.spell, nextPick.base),
      isSelf = nextPick.unit == "player",
      group = nextPick.group and true or false,
      count = 1,
      targets = { pickTargetLabel(nextPick) },
      left = nextPick.left,
    }
    missingTotal = 1
  end

  local glowColor = BB.spellColor(nextPick.spell, nextPick.base, classColor)
  return {
    nextLine = nextLine,
    nextPick = nextPick,
    spellName = nextPick.spell,
    spellIcon = BB.spellIcon(nextPick.spell, nextPick.base),
    classFile = classFile,
    className = className,
    classColor = classColor,
    glowColor = glowColor,
    missingTotal = missingTotal,
    needs = needs,
    inCombat = combat,
  }
end

-- ----------------------------------------------------------------- tooltip --

-- What a tooltip tells of: the badge's answer, else a fresh scan, never one in a fight.
local function tipState()
  return BB.state or (not BB.inCombat() and BB.scan()) or nil
end

function BB.showTooltip(owner)
  local tt = GameTooltip
  local st = tipState()
  if not (tt and st) then return end
  local targetOwner = owner or BB.badge
  if not targetOwner then return end

  try(tt.SetOwner, tt, targetOwner, "ANCHOR_RIGHT")
  local c = st.classColor or { r = 1, g = 0.82, b = 0 }
  try(tt.SetText, tt, "Smart Buff Needed (" .. (st.className or "Class") .. ")", c.r, c.g, c.b)

  for _, need in ipairs(st.needs or {}) do
    local who = formatTargets(need.targets)
    local line = "- " .. tostring(need.spell) .. (who ~= "" and (" - " .. who) or "")
    try(tt.AddLine, tt, line, 0.94, 0.94, 0.94, true)
  end

  if BB.inCombat() then
    try(tt.AddLine, tt, "Available after combat", 0.95, 0.72, 0.35, true)
  else
    local pick = st.nextPick
    local spell = st.spellName or (pick and pick.spell) or "Buff"
    try(tt.AddLine, tt, "Click badge to cast " .. spell .. pickScope(pick), 1, 0.82, 0, true)
  end

  local pieKey = type(rp.pieKeyText) == "function" and rp.pieKeyText()
    or (ns.rpPie and type(ns.rpPie.keyText) == "function" and ns.rpPie.keyText())
    or nil
  if type(pieKey) ~= "string" or pieKey == "" then pieKey = "Wheel key" end
  local buffKey = type(rp.buffKeyText) == "function" and rp.buffKeyText()
  try(tt.AddLine, tt, (buffKey and (buffKey .. ", or double-tap ") or "Double-tap ") .. pieKey
    .. (buffKey and ", also smart-buffs" or " also smart-buffs"), 0.72, 0.72, 0.72, true)
  try(tt.AddLine, tt, "Right-click: Smart Buffs menu", 0.72, 0.72, 0.72, true)

  try(tt.Show, tt)
end

function BB.hideTooltip()
  if type(hideTooltip) == "function" then
    pcall(hideTooltip)
  elseif GameTooltip then
    try(GameTooltip.Hide, GameTooltip)
  end
end

-- ---------------------------------------------------------- pulse & visuals --

local function pulseWave(t)
  local raw = 0.5 - 0.5 * cos(t * BB.PULSE_SPEED)
  return raw * raw * (3 - 2 * raw)
end

local function applyPulseFrame(u)
  local iconSize = wheel.ICON or 48
  if BB.glow then
    local gSz = iconSize * (BB.GLOW_MIN_SCALE + (BB.GLOW_MAX_SCALE - BB.GLOW_MIN_SCALE) * u)
    BB.glow:SetSize(gSz, gSz)
    BB.glow:SetAlpha(BB.PULSE_MIN + (BB.PULSE_MAX - BB.PULSE_MIN) * u)
  end
  if BB.glowRing then
    local rSz = iconSize * (BB.RING_MIN_SCALE + (BB.RING_MAX_SCALE - BB.RING_MIN_SCALE) * u)
    BB.glowRing:SetSize(rSz, rSz)
    BB.glowRing:SetAlpha(BB.RING_PULSE_MIN + (BB.RING_PULSE_MAX - BB.RING_PULSE_MIN) * u)
  end
  local badge = BB.badge
  if badge then
    local scale = 1 + (BB.BADGE_THROB_SCALE - 1) * u
    local bgSz = BB.BADGE_SIZE * scale
    local icSz = BB.ICON_SIZE * scale
    if badge.bg then badge.bg:SetSize(bgSz, bgSz) end
    if badge.ring then badge.ring:SetSize(bgSz, bgSz) end
    if badge.icon then badge.icon:SetSize(icSz, icSz) end
    if badge.pulseGlow then
      local pSz = BB.BADGE_SIZE * (BB.BADGE_GLOW_MIN_SCALE + (BB.BADGE_GLOW_MAX_SCALE - BB.BADGE_GLOW_MIN_SCALE) * u)
      badge.pulseGlow:SetSize(pSz, pSz)
      badge.pulseGlow:SetAlpha(BB.BADGE_GLOW_MIN_ALPHA + (BB.BADGE_GLOW_MAX_ALPHA - BB.BADGE_GLOW_MIN_ALPHA) * u)
    end
  end
end

local function resetPulseVisuals()
  local iconSize = wheel.ICON or 48
  if BB.glow then
    local gSz = iconSize * BB.GLOW_MIN_SCALE
    BB.glow:SetSize(gSz, gSz)
  end
  if BB.glowRing then
    local rSz = iconSize * BB.RING_MIN_SCALE
    BB.glowRing:SetSize(rSz, rSz)
  end
  local badge = BB.badge
  if badge then
    if badge.bg then badge.bg:SetSize(BB.BADGE_SIZE, BB.BADGE_SIZE) end
    if badge.ring then badge.ring:SetSize(BB.BADGE_SIZE, BB.BADGE_SIZE) end
    if badge.icon then badge.icon:SetSize(BB.ICON_SIZE, BB.ICON_SIZE) end
    if badge.pulseGlow then
      local pSz = BB.BADGE_SIZE * BB.BADGE_GLOW_MIN_SCALE
      badge.pulseGlow:SetSize(pSz, pSz)
      badge.pulseGlow:SetAlpha(0)
      badge.pulseGlow:Hide()
    end
  end
end

function BB.stopPulse()
  if BB.badge then
    BB.badge:SetScript("OnUpdate", nil)
  end
  BB.pulseT = 0
  resetPulseVisuals()
end

local function pulseStep(_, dt)
  local icon = BB.attachedIcon
  if not (BB.state and BB.isEnabled() and icon and icon:IsShown() and not BB.inCombat()) then
    BB.stopPulse()
    return
  end
  BB.pulseT = (BB.pulseT or 0) + min(max(num(dt, 0), 0), 0.1)
  applyPulseFrame(pulseWave(BB.pulseT))
end

local function startPulse()
  if not BB.badge then return end
  if not BB.badge:GetScript("OnUpdate") then
    BB.pulseT = 0
    BB.badge:SetScript("OnUpdate", pulseStep)
  end
end

local function formatPillText(st)
  local total = floor(num(st.missingTotal, 1))
  if total == 1 and type(st.needs) == "table" and #st.needs == 1 and st.needs[1].isSelf then
    return "!"
  end
  if total > 99 then return "99+" end
  if total < 1 then return "1" end
  return tostring(total)
end

function BB.applyVisual()
  local icon = BB.attachedIcon
  local badge = BB.badge
  if not (icon and badge) then return end

  local st = BB.state
  local show = st ~= nil and BB.isEnabled() and icon:IsShown()
  if not show then
    BB.stopPulse()
    if BB.glow then BB.glow:Hide() end
    if BB.glowRing then BB.glowRing:Hide() end
    if badge:IsShown() then badge:Hide() end
    if BS and type(BS.syncSecureOverlays) == "function" and not lockedDown() then
      pcall(BS.syncSecureOverlays, icon)
    end
    return
  end

  local gc = BB.spellColor(st.spellName, st.nextPick and st.nextPick.base, st.classColor)
  local gr, gg, gb = gc.r, gc.g, gc.b
  if BB.glow then
    try(BB.glow.SetVertexColor, BB.glow, gr, gg, gb, 1)
    BB.glow:Show()
  end
  if BB.glowRing then
    try(BB.glowRing.SetVertexColor, BB.glowRing, gr, gg, gb, 1)
    BB.glowRing:Show()
  end

  if badge.pulseGlow then
    try(badge.pulseGlow.SetVertexColor, badge.pulseGlow, gr, gg, gb, 1)
  end
  if badge.icon then
    wheel.smoothTex(badge.icon, st.spellIcon)
  end
  if badge.ring then
    try(badge.ring.SetVertexColor, badge.ring, gr, gg, gb, 1)
  end
  if badge.hl then
    try(badge.hl.SetVertexColor, badge.hl, gr, gg, gb, 1)
  end

  local pillTxt = formatPillText(st)
  if BB.countText then
    BB.countText:SetText(pillTxt)
  end
  if BB.countBadge then
    local pw = #pillTxt >= 2 and (#pillTxt >= 3 and 22 or 18) or BB.PILL_H
    BB.countBadge:SetSize(pw, BB.PILL_H)
    if BB.countBadge.ring then
      try(BB.countBadge.ring.SetVertexColor, BB.countBadge.ring, gr, gg, gb, 1)
    end
    BB.countBadge:Show()
  end

  local combat = BB.inCombat()
  if combat then
    BB.stopPulse()
    badge:SetAlpha(BB.COMBAT_ALPHA)
    if BB.glow then BB.glow:SetAlpha(BB.COMBAT_GLOW_ALPHA) end
    if BB.glowRing then BB.glowRing:SetAlpha(0.28) end
  else
    badge:SetAlpha(1)
    if badge.pulseGlow then badge.pulseGlow:Show() end
    startPulse()
    applyPulseFrame(pulseWave(BB.pulseT or 0))
  end

  if not badge:IsShown() then badge:Show() end
  if not lockedDown() then
    if BS and type(BS.syncSecureOverlays) == "function" then
      pcall(BS.syncSecureOverlays, icon)
    end
  end
end

-- In a fight the badge keeps its pre-combat answer, dimmed (nil BB.state, "all buffed" or never asked: hidden): 12.0
-- hides auras there, so a scan would lose what was missing or claim what isn't, and the badge can't be used in one
-- anyway. Never a scan in one, an icon first shown there included. PLAYER_REGEN_ENABLED scans afresh; counted as in a
-- fight outside the lockdown (BB.inCombat), no event may say it's over, so it asks again every SOFT_RECHECK seconds.
BB.SOFT_RECHECK = 1
BB.SETTLE = 0.25
function BB.refresh()
  if not BB.attachedIcon and type(wheel.icon) == "table" then
    BB.attach(wheel.icon)
  end
  local icon = BB.attachedIcon
  local combat = BB.inCombat()
  if not BB.isEnabled() or not (icon and try(icon.IsShown, icon)) then
    if not combat then BB.state = nil end
    BB.applyVisual()
    return nil
  end
  if combat then
    if BB.state then BB.state.inCombat = true end
    BB.applyVisual()
    if not lockedDown() and type(C_Timer) == "table" and type(C_Timer.After) == "function" then
      BB.scheduleRefresh(BB.SOFT_RECHECK)
    end
    return BB.state
  end
  BB.state = BB.scan()
  BB.applyVisual()
  BB.schedulePoll()
  return BB.state
end

-- Nothing here in a fight: the badge can't be used in one, a raid's auras change many times a second, and each refresh
-- reads them all. PLAYER_REGEN_ENABLED refreshes.
BB.refreshPending = false
function BB.scheduleRefresh(delay)
  if not BB.isEnabled() or lockedDown() then return end
  local icon = BB.attachedIcon or (type(wheel.icon) == "table" and wheel.icon or nil)
  if not (icon and try(icon.IsShown, icon)) then return end
  if BB.refreshPending then return end
  BB.refreshPending = true
  local wait = (type(delay) == "number" and delay > 0) and delay or BB.DEBOUNCE
  local function fire()
    BB.refreshPending = false
    if not lockedDown() then pcall(BB.refresh) end
  end
  if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
    pcall(C_Timer.After, wait, fire)
  elseif type(ns.after) == "function" then
    pcall(ns.after, wait, fire)
  else
    fire()
  end
end

BB.recheckPending = false
function BB.scheduleRecheck(delay)
  if not BB.isEnabled() or BB.inCombat() then return end
  local icon = BB.attachedIcon or (type(wheel.icon) == "table" and wheel.icon or nil)
  if not (icon and try(icon.IsShown, icon)) then return end
  if BB.recheckPending then return end
  BB.recheckPending = true
  local wait = (type(delay) == "number" and delay > 0) and delay or (num(B.IN_FLIGHT, 2) + 0.10)
  local function fire()
    BB.recheckPending = false
    if not BB.inCombat() then pcall(BB.refresh) end
  end
  if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
    pcall(C_Timer.After, wait, fire)
  elseif type(ns.after) == "function" then
    pcall(ns.after, wait, fire)
  else
    fire()
  end
end

-- Idle recheck: some changes reach no event the badge hears, so the badge would sit on a stale answer until an
-- unrelated UNIT_AURA: a buff falling under the smart-buff refresh mark, an ally walking back into range or being
-- resurrected (Classic fires no range event), and the 5 s skip lockout (or 2 s in-flight window) after a cast running
-- out. While the icon shows and the badge is on, one C_Timer (never an OnUpdate) rechecks every IDLE_RECHECK seconds out
-- of combat, or just after the next skip lockout ends if that is sooner. Never in combat, a lockout ending there
-- included: PLAYER_REGEN_ENABLED refreshes and schedules again. A newer schedule supersedes an older one (pollGen).
BB.IDLE_RECHECK = 10
BB.pollGen = 0
BB.pollAt = nil

local function clockNow() return num(try(GetTime), 0) end

-- Seconds to the next recheck.
function BB.nextPollDelay()
  local wait = BB.IDLE_RECHECK
  local t = clockNow()
  local skip = num(B.SKIP, 5)
  if type(B.triedAt) == "table" then
    for _, at in pairs(B.triedAt) do
      local due = num(at, 0) + skip - t
      if due > 0 and due + 0.05 < wait then wait = due + 0.05 end
    end
  end
  -- a buff passed by while its cooldown runs (Fear Ward) is needed again the moment it ends, badge hidden or not
  local ok, queue = pcall(B.effectiveQueue)
  for _, entry in ipairs(ok and queue or {}) do
    if entry.skipOnCooldown then
      local rem = type(B.entryCooldownLeft) == "function" and B.entryCooldownLeft(entry) or B.realCooldownLeft(entry.spell)
      if rem > 0 and rem + 0.10 < wait then wait = rem + 0.10 end
    end
  end
  return wait
end

function BB.schedulePoll()
  if not BB.isEnabled() or BB.inCombat() then return end
  local icon = BB.attachedIcon
  if not (icon and try(icon.IsShown, icon)) then return end
  if not (type(C_Timer) == "table" and type(C_Timer.After) == "function") then return end
  local wait = BB.nextPollDelay()
  local t = clockNow()
  local at = t + wait
  if BB.pollAt and BB.pollAt > t and BB.pollAt <= at + 0.01 then return end
  BB.pollGen = BB.pollGen + 1
  local gen = BB.pollGen
  BB.pollAt = at
  pcall(C_Timer.After, wait, function()
    if gen ~= BB.pollGen then return end
    BB.pollAt = nil
    if not lockedDown() then pcall(BB.refresh) end
  end)
end

-- Subtle, click-through zone-style notification for Warlock Soulstone expiration / cooldown completion.
-- Plain Frame on UIParent (EnableMouse false, zero buttons, zero UISpecialFrames, zero idle OnUpdate, combat-safe).
BB._ssNoticeGen = 0
local function ensureSoulstoneNotice()
  if BB.ssNotice then return BB.ssNotice end
  local f = newFrame("Frame", "FantasyForceSoulstoneNotice", UIParent)
  if not f then return nil end
  f:SetSize(440, 56)
  f:SetFrameStrata("HIGH")
  f:EnableMouse(false)
  try(f.SetClampedToScreen, f, true)

  local topRule = f:CreateTexture(nil, "ARTWORK", nil, 1)
  topRule:SetPoint("TOP", f, "TOP", 0, -2)
  topRule:SetSize(280, 1)
  topRule:SetColorTexture(0.72, 0.44, 1.00, 0.72)
  f.topRule = topRule

  local botRule = f:CreateTexture(nil, "ARTWORK", nil, 1)
  botRule:SetPoint("BOTTOM", f, "BOTTOM", 0, 2)
  botRule:SetSize(210, 1)
  botRule:SetColorTexture(0.72, 0.44, 1.00, 0.36)
  f.botRule = botRule

  local head = f:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
  head:SetPoint("TOP", f, "TOP", 0, -7)
  head:SetJustifyH("CENTER")
  try(head.SetTextColor, head, 0.82, 0.62, 1.00)
  try(head.SetShadowOffset, head, 1, -1)
  try(head.SetShadowColor, head, 0, 0, 0, 0.92)
  f.headline = head

  local sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  sub:SetPoint("TOP", head, "BOTTOM", 0, -3)
  sub:SetJustifyH("CENTER")
  try(sub.SetTextColor, sub, 0.95, 0.91, 0.83)
  try(sub.SetShadowOffset, sub, 1, -1)
  try(sub.SetShadowColor, sub, 0, 0, 0, 0.90)
  f.subline = sub

  if type(f.CreateAnimationGroup) == "function" then
    local okAg, ag = pcall(f.CreateAnimationGroup, f)
    if okAg and type(ag) == "table" and type(ag.CreateAnimation) == "function" then
      local okIn, fadeIn = pcall(ag.CreateAnimation, ag, "Alpha")
      if okIn and fadeIn then
        try(fadeIn.SetFromAlpha, fadeIn, 0)
        try(fadeIn.SetToAlpha, fadeIn, 1)
        try(fadeIn.SetDuration, fadeIn, 0.25)
        try(fadeIn.SetOrder, fadeIn, 1)
      end
      local okOut, fadeOut = pcall(ag.CreateAnimation, ag, "Alpha")
      if okOut and fadeOut then
        try(fadeOut.SetFromAlpha, fadeOut, 1)
        try(fadeOut.SetToAlpha, fadeOut, 0)
        try(fadeOut.SetStartDelay, fadeOut, 4.4)
        try(fadeOut.SetDuration, fadeOut, 0.9)
        try(fadeOut.SetOrder, fadeOut, 2)
      end
      try(ag.SetScript, ag, "OnFinished", function() f:Hide() end)
      f.anim = ag
    end
  end

  f:Hide()
  BB.ssNotice = f
  return f
end

function BB.showSoulstoneNotice(headline, subline)
  local f = ensureSoulstoneNotice()
  if not f then return end
  local rg = ns.regionGear
  local yOff = (rg and rg.banner and try(rg.banner.IsShown, rg.banner)) and -254 or -176
  f:ClearAllPoints()
  f:SetPoint("TOP", UIParent, "TOP", 0, yOff)
  f.headline:SetText(tostring(headline or "Soulstone Expired"))
  f.subline:SetText(tostring(subline or "Ready to recast"))
  if f.anim then try(f.anim.Stop, f.anim) end
  try(f.SetAlpha, f, 1)
  f:Show()
  if f.anim then try(f.anim.Play, f.anim) end
  BB._ssNoticeGen = (BB._ssNoticeGen or 0) + 1
  local gen = BB._ssNoticeGen
  local function hideLater()
    if gen == BB._ssNoticeGen and BB.ssNotice then BB.ssNotice:Hide() end
  end
  if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
    pcall(C_Timer.After, 5.6, hideLater)
  elseif type(ns.after) == "function" then
    pcall(ns.after, 5.6, hideLater)
  end
end

-- ------------------------------------------------------ attach to RP icon --

local function applyBadgeFont(fs)
  if not fs or type(fs.SetFont) ~= "function" then return end
  local ok, set = pcall(fs.SetFont, fs, "Fonts\\FRIZQT__.TTF", 11, "SLUG")
  if not ok or set == false then
    pcall(fs.SetFont, fs, "Fonts\\FRIZQT__.TTF", 11, "")
  end
  try(fs.SetShadowOffset, fs, 1, -1)
  try(fs.SetShadowColor, fs, 0, 0, 0, 0.96)
  try(fs.SetJustifyH, fs, "CENTER")
  try(fs.SetJustifyV, fs, "MIDDLE")
  try(fs.SetTextColor, fs, 1.00, 0.95, 0.72, 1)
end

-- Attaches class-colored rim glow, 24x24 corner ability-icon badge, count pill, tooltip hooks,
-- and combat-safe UIParent secure overlay onto FantasyForceRpIcon.
function BB.attach(icon)
  if type(icon) ~= "table" then return nil end
  if BB.attachedIcon == icon and BB.badge then return BB.badge end

  BB.attachedIcon = icon

  -- 1. Soft class-colored rim glow behind FantasyForceRpIcon
  local glow = icon:CreateTexture(nil, "BACKGROUND", nil, -2)
  glow:SetPoint("CENTER", icon, "CENTER", 0, 0)
  wheel.smoothTex(glow, wheel.DISC_TEX)
  glow:SetSize(wheel.ICON * BB.GLOW_MIN_SCALE, wheel.ICON * BB.GLOW_MIN_SCALE)
  try(glow.SetBlendMode, glow, "ADD")
  glow:SetAlpha(0)
  glow:Hide()
  BB.glow = glow

  local glowRing = icon:CreateTexture(nil, "BACKGROUND", nil, -1)
  glowRing:SetPoint("CENTER", icon, "CENTER", 0, 0)
  wheel.smoothTex(glowRing, wheel.RING_TEX)
  glowRing:SetSize(wheel.ICON * BB.RING_MIN_SCALE, wheel.ICON * BB.RING_MIN_SCALE)
  try(glowRing.SetBlendMode, glowRing, "ADD")
  glowRing:SetAlpha(0)
  glowRing:Hide()
  BB.glowRing = glowRing

  -- 2. Crisp 24x24 corner ability-icon visual badge (plain Button, NEVER SecureActionButtonTemplate!)
  local badge = newFrame("Button", BB.BADGE_NAME, icon)
  if not badge then return nil end
  BB.badge = badge
  BB.pulseFrame = badge
  badge.ffPieTip = true

  local baseLvl = num(try(icon.GetFrameLevel, icon), 20)
  badge:SetSize(BB.BADGE_SIZE, BB.BADGE_SIZE)
  badge:SetPoint("CENTER", icon, "TOPRIGHT", -2, -2)
  try(badge.SetFrameLevel, badge, baseLvl + 6)
  badge:EnableMouse(true)
  try(badge.RegisterForClicks, badge, "LeftButtonUp", "RightButtonUp")

  badge.pulseGlow = badge:CreateTexture(nil, "BACKGROUND", nil, -1)
  badge.pulseGlow:SetPoint("CENTER", badge, "CENTER", 0, 0)
  local pulseRest = BB.BADGE_SIZE * BB.BADGE_GLOW_MIN_SCALE
  badge.pulseGlow:SetSize(pulseRest, pulseRest)
  wheel.smoothTex(badge.pulseGlow, wheel.DISC_TEX)
  try(badge.pulseGlow.SetBlendMode, badge.pulseGlow, "ADD")
  badge.pulseGlow:SetAlpha(0)
  badge.pulseGlow:Hide()

  badge.bg = badge:CreateTexture(nil, "BACKGROUND", nil, 0)
  badge.bg:SetPoint("CENTER", badge, "CENTER", 0, 0)
  badge.bg:SetSize(BB.BADGE_SIZE, BB.BADGE_SIZE)
  wheel.smoothTex(badge.bg, wheel.DISC_TEX)
  try(badge.bg.SetVertexColor, badge.bg, 0.06, 0.04, 0.03, 0.96)

  badge.icon = badge:CreateTexture(nil, "ARTWORK", nil, 1)
  badge.icon:SetPoint("CENTER", badge, "CENTER", 0, 0)
  badge.icon:SetSize(BB.ICON_SIZE, BB.ICON_SIZE)
  badge.icon:SetTexCoord(BB.CROP, 1 - BB.CROP, BB.CROP, 1 - BB.CROP)

  badge.ring = badge:CreateTexture(nil, "OVERLAY", nil, 1)
  badge.ring:SetPoint("CENTER", badge, "CENTER", 0, 0)
  badge.ring:SetSize(BB.BADGE_SIZE, BB.BADGE_SIZE)
  wheel.smoothTex(badge.ring, wheel.RING_TEX)

  badge.hl = badge:CreateTexture(nil, "HIGHLIGHT", nil, 2)
  badge.hl:SetPoint("CENTER", badge, "CENTER", 0, 0)
  badge.hl:SetSize(BB.BADGE_SIZE + 4, BB.BADGE_SIZE + 4)
  wheel.smoothTex(badge.hl, wheel.DISC_TEX)
  try(badge.hl.SetBlendMode, badge.hl, "ADD")
  badge.hl:SetAlpha(0.38)

  badge:SetScript("OnEnter", function(self) pcall(BB.showTooltip, self) end)
  badge:SetScript("OnLeave", function() pcall(BB.hideTooltip) end)

  -- 3. Crisp count pill at BOTTOMRIGHT of badge
  local pill = newFrame("Frame", nil, badge)
  if pill then
    pill:EnableMouse(false)
    pill:SetSize(BB.PILL_H, BB.PILL_H)
    pill:SetPoint("CENTER", badge, "BOTTOMRIGHT", 1, 0)
    try(pill.SetFrameLevel, pill, baseLvl + 10)

    pill.bg = pill:CreateTexture(nil, "BACKGROUND", nil, 0)
    pill.bg:SetAllPoints(pill)
    wheel.smoothTex(pill.bg, wheel.DISC_TEX)
    try(pill.bg.SetVertexColor, pill.bg, 0.05, 0.035, 0.025, 0.96)

    pill.ring = pill:CreateTexture(nil, "OVERLAY", nil, 1)
    pill.ring:SetAllPoints(pill)
    wheel.smoothTex(pill.ring, wheel.RING_TEX)

    local fs = pill:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    try(fs.SetDrawLayer, fs, "OVERLAY", 2)
    applyBadgeFont(fs)
    fs:SetPoint("CENTER", pill, "CENTER", 0, 0)

    pill.text = fs
    BB.countBadge = pill
    BB.countText = fs
  end

  badge:Hide()

  -- 4. Hook FantasyForceRpIcon lifecycle & tooltip (HookScript ONLY!)
  if type(icon.HookScript) == "function" then
    pcall(icon.HookScript, icon, "OnShow", function()
      pcall(BB.refresh)
    end)
    pcall(icon.HookScript, icon, "OnHide", function()
      BB.stopPulse()
      if BS and type(BS.syncSecureOverlays) == "function" and not BB.inCombat() then
        pcall(BS.syncSecureOverlays, icon)
      end
    end)
    pcall(icon.HookScript, icon, "OnDragStop", function()
      if BS and type(BS.syncSecureOverlays) == "function" and not BB.inCombat() then
        pcall(BS.syncSecureOverlays, icon)
      end
    end)
    pcall(icon.HookScript, icon, "OnEnter", function(self)
      if wheel.isOpen or not BB.isEnabled() then return end
      local tt = GameTooltip
      if not (tt and try(tt.IsShown, tt) and try(tt.IsOwned, tt, self)) then return end
      local st = tipState()
      if not (st and st.spellName) then return end
      local c = st.classColor or { r = 1, g = 0.82, b = 0 }
      local n = floor(num(st.missingTotal, 0))
      local suffix = n > 1 and (" (" .. tostring(n) .. ")") or ""
      try(tt.AddLine, tt, "Buff needed: " .. st.spellName .. suffix, c.r, c.g, c.b, true)
      if type(st.needs) == "table" and #st.needs > 1 then
        local extra = #st.needs - 1
        try(tt.AddLine, tt, "+" .. tostring(extra) .. " more buff" .. (extra > 1 and "s" or "")
          .. " needed - click the corner badge.", 1, 0.82, 0, true)
      else
        try(tt.AddLine, tt, "Click the corner badge to cast.", 1, 0.82, 0, true)
      end
      try(tt.Show, tt)
    end)
  end

  -- 5. Combat-safe UIParent SecureActionButtonTemplate overlay (ZERO secure descendants on icon or badge!)
  if BS and type(BS.attachSecureOverlay) == "function" then
    local ov = BS.attachSecureOverlay(icon, badge, BB.OVERLAY_NAME, {
      clicks = "AnyUp",
      strata = "MEDIUM",
      level = baseLvl + 15,
      clearMacroOnCombat = true,
      shouldShow = function()
        return BB.isEnabled() and BB.state ~= nil and not BB.inCombat()
      end,
      onCreated = function(ov)
        BB.overlay = ov
      end,
      preClick = function(self, button)
        if BB.inCombat() then return end
        if button == "RightButton" then
          BB.pendingRightClick = true
          BB.pendingPick = nil
          BB.pendingCast = false
          try(self.SetAttribute, self, "type", nil)
          try(self.SetAttribute, self, "macrotext", "")
          return
        end
        BB.pendingRightClick = false
        local line, pick = B.upNow(true)
        BB.pendingPick = pick
        BB.pendingCast = false
        if type(line) == "string" and line ~= "" and type(pick) == "table" then
          try(self.SetAttribute, self, "type", "macro")
          try(self.SetAttribute, self, "macrotext", line)
          BB.pendingCast = true
          B.watchStart(nil, pick)
        else
          try(self.SetAttribute, self, "type", nil)
          try(self.SetAttribute, self, "macrotext", "")
        end
      end,
      postClick = function(self, button)
        if button == "RightButton" or BB.pendingRightClick then
          BB.pendingRightClick = false
          if not BB.inCombat() and ns.rpBuffMenu and type(ns.rpBuffMenu.toggle) == "function" then
            pcall(ns.rpBuffMenu.toggle)
          end
          return
        end
        local sent, preOom = false, false
        if B.watching then
          sent, preOom = B.watchStop()
        end
        local pick = BB.pendingPick
        local cast = BB.pendingCast
        BB.pendingPick = nil
        BB.pendingCast = false
        if pick then
          rp.castOn = pick.line and pick or nil
          BB._inPostClick = true
          pcall(B.upDone, pick, cast, sent, preOom)
          BB._inPostClick = false
          rp.castOn = nil
        end
        if not BB.inCombat() then
          try(self.SetAttribute, self, "type", nil)
          try(self.SetAttribute, self, "macrotext", "")
        end
        pcall(BB.refresh)
        BB.scheduleRefresh()
      end,
      onCombatClick = function(_, button)
        if button == "RightButton" then
          if not BB.inCombat() and ns.rpBuffMenu and type(ns.rpBuffMenu.toggle) == "function" then
            pcall(ns.rpBuffMenu.toggle)
          end
          return
        end
        if type(print_) == "function" then
          print_(B.FIGHT or "Buffs wait till the fight's over.")
        end
      end,
    })
    BB.overlay = ov
  end

  pcall(BB.refresh)
  return badge
end

-- ---------------------------------------------------------- icon hooks & events --

if type(wheel.icon) == "table" then
  pcall(BB.attach, wheel.icon)
end

if type(wheel.makeIcon) == "function" and not wheel._ffBuffBadgeMakeHook then
  wheel._ffBuffBadgeMakeHook = true
  local origMakeIcon = wheel.makeIcon
  wheel.makeIcon = function(...)
    local b = origMakeIcon(...)
    if type(b) == "table" then pcall(BB.attach, b) end
    return b
  end
end

if type(rp.showIcon) == "function" and not rp._ffBuffBadgeShowHook then
  rp._ffBuffBadgeShowHook = true
  local origShowIcon = rp.showIcon
  rp.showIcon = function(on, ...)
    local res = origShowIcon(on, ...)
    if type(wheel.icon) == "table" then pcall(BB.attach, wheel.icon) end
    pcall(BB.refresh)
    return res
  end
end

-- Refresh the floating badge whenever any smart-buff cast path (double-tap wheel key, pie slice, ring, or wheel
-- button) records a cast outcome, so the corner badge immediately advances or clears before UNIT_AURA/BAG_UPDATE.
if type(B.recordOutcome) == "function" and not B._ffBuffBadgeOutcomeHook then
  B._ffBuffBadgeOutcomeHook = true
  local origRecordOutcome = B.recordOutcome
  B.recordOutcome = function(...)
    local res = origRecordOutcome(...)
    if not BB._inPostClick then
      pcall(BB.refresh)
      BB.scheduleRefresh()
    end
    return res
  end
end

local function isWatchedAuraUnit(unit)
  if secret(unit) or type(unit) ~= "string" then return false end
  return unit == "player" or unit == "target"
    or unit:match("^party%d+$") ~= nil
    or unit:match("^raid%d+$") ~= nil
end

local ev = newFrame("Frame")
BB.eventFrame = ev
if ev then
  for _, e in ipairs({
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "UNIT_AURA",
    "UNIT_POWER_UPDATE",
    "GROUP_ROSTER_UPDATE",
    "GROUP_LEFT",
    "PLAYER_TARGET_CHANGED",
    "SPELLS_CHANGED",
    "SPELL_UPDATE_COOLDOWN",
    "PLAYER_SPECIALIZATION_CHANGED",
    "PLAYER_REGEN_ENABLED",
    "PLAYER_REGEN_DISABLED",
    "UNIT_SPELLCAST_SUCCEEDED",
    "UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_FAILED",
    "BAG_UPDATE_DELAYED",
    "BAG_UPDATE_COOLDOWN",
    "PLAYER_ALIVE",
    "PLAYER_UNGHOST",
    "PLAYERBANKSLOTS_CHANGED",
    "ZONE_CHANGED_NEW_AREA",
  }) do
    pcall(ev.RegisterEvent, ev, e)
  end

  ev:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "UNIT_AURA" then
      if not isWatchedAuraUnit(arg1) then return end
      if BB.refreshPending then return end
      -- in a raid every unit's, your own too: a refresh reads the whole raid whoever's changed
      local raid = arg1:match("^raid%d+$") ~= nil or sbool(try(IsInRaid), false)
      BB.scheduleRefresh(raid and BB.RAID_DEBOUNCE or BB.DEBOUNCE)
      return
    end
    if event == "UNIT_POWER_UPDATE" then
      if secret(arg1) or arg1 ~= "player" then return end
      if secret(arg2) or arg2 ~= "RAGE" then return end
      BB.scheduleRefresh(BB.DEBOUNCE)
      return
    end
    if event == "GROUP_ROSTER_UPDATE" or event == "GROUP_LEFT" then
      local inRaid = sbool(try(IsInRaid), false)
      BB.scheduleRefresh(inRaid and BB.RAID_DEBOUNCE or BB.DEBOUNCE)
      return
    end
    if event == "PLAYER_TARGET_CHANGED" then
      BB.scheduleRefresh(BB.DEBOUNCE)
      return
    end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
      if secret(arg1) or arg1 ~= "player" then return end
      BB.scheduleRefresh()
      return
    end
    if event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED" then
      if secret(arg1) or arg1 ~= "player" then return end
      BB.scheduleRefresh()
      BB.scheduleRecheck(num(B.IN_FLIGHT, 2) + 0.10)
      return
    end
    if event == "BAG_UPDATE_DELAYED" or event == "PLAYERBANKSLOTS_CHANGED" then
      BB.scheduleRefresh()
      return
    end
    if event == "PLAYER_REGEN_DISABLED" then
      BB.combatMode = true
      pcall(BB.applyVisual)
      return
    end
    if event == "PLAYER_REGEN_ENABLED" then
      BB.combatMode = false
      -- and again once settled: 12.0 may give the auras back a moment after this event
      BB.scheduleRefresh(BB.SETTLE)
      pcall(BB.refresh)
      return
    end
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
      if type(wheel.icon) == "table" then pcall(BB.attach, wheel.icon) end
      BB.scheduleRefresh()
      return
    end
    BB.scheduleRefresh()
  end)
end
