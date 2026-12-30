-- FantasyForce: the character panel (/ff char, a key binding, the FF window's button, or beside the game's own character
-- window). Your gear by slot, round the hero as the game's character window has it or as a list (its rarity colour,
-- item level and enchant), swapped by dragging items on and off or picked from each slot's swap list (what in the bags
-- goes there, the game's own calls), an item with a Use effect used by a right-click (a secure button of ours over its
-- icon: the one secure frame here, parented to UIParent); a chevron on each slot
-- Enchanting can enchant (amber when it has none; its tip, at the mouse: the best enchants on Forever today for your
-- class and role, who in the guild can make each, and Request, which opens the Crafting tab's request wizard; it lets
-- go at once when the mouse pulls away fast or far), your gear's durability (the lowest's percent on the hero's card,
-- every item's on its hover, a worn or broken item's slot in the game's warning colours), your stats with your class's
-- best at the top, and the hero page (your 3D model against your race's painting, in your
-- spec's light and your RP voice's mood, in the animation you pick from a radial) with Hero View. Its data (enchants
-- by slot and role, stats by class, the looks) is
-- CharData.lua's, each line's source in docs/research/char-panel-data.md. Loaded after FantasyForce.lua, which hands
-- it its pieces (ns.ff, ns.ffx).
-- Nothing of the game's is written, hooked or replaced: its character window is only read (shown or not). Hero View
-- alone dims UIParent (SetAlpha, never Hide or Show) and moves the camera, and puts both back; it takes the game's
-- camera view 5 to do it, replacing whatever the player saved there.
-- Plain Lua 5.1; API calls are guarded.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx then return end
local ff, x = ns.ff, ns.ffx
local ui = ff.ui
local try, str = ns.try, ns.str
local num = x.num
local type, pcall, pairs, ipairs, tostring, tonumber = type, pcall, pairs, ipairs, tostring, tonumber

local C = {}
ns.char = C
-- What the files loaded after this one add to the page (CharSheet.lua, CharTabs.lua): each make(f, page) runs once as
-- the page is made, each refresh() with the page's own refresh, each hide() as the page closes.
C.hooks = { make = {}, refresh = {}, hide = {} }
-- a hook's error never stops the page; the last is kept (C.hookError) for the tests to see
function C.hooked(fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok then C.hookError = err end
  return ok
end

-- ---------------------------------------------------------------- items --

local QUALITY_BY_COLOR = { ["9d9d9d"] = 0, ["ffffff"] = 1, ["1eff00"] = 2, ["0070dd"] = 3, ["a335ee"] = 4,
  ["ff8000"] = 5, ["e6cc80"] = 6 }

-- An item link's parts: { id, enchant (nil for none), quality, name, link }; nil when it isn't an item.
function C.parseLink(link)
  link = str(link)
  local fields = link:match("item:([%-%d:]+)")
  if not fields then return nil end
  local id, enchant = fields:match("^(%d+):?(%d*)")
  id, enchant = tonumber(id), tonumber(enchant)
  if not id then return nil end
  if enchant == 0 then enchant = nil end
  local name, _, quality = x.itemInfo(id)
  if type(quality) ~= "number" then
    local color = link:match("|c%x%x(%x%x%x%x%x%x)")
    quality = color and QUALITY_BY_COLOR[color:lower()] or 1
  end
  if type(name) ~= "string" or name == "" then name = link:match("|h%[(.-)%]|h") end
  return { id = id, enchant = enchant, quality = quality, name = name, link = link }
end

-- What Enchanting puts on the item in a slot: the slot's own kind, or for the hands' slots the item's (a two-hander,
-- a shield, a held-in-off-hand item); nil when nothing can go there or the game hasn't said what the item is yet.
local OFFHAND_KINDS = { INVTYPE_SHIELD = "shield", INVTYPE_HOLDABLE = "offhand", INVTYPE_WEAPON = "weapon",
  INVTYPE_WEAPONOFFHAND = "weapon", INVTYPE_WEAPONMAINHAND = "weapon" }

-- Where an item is worn, as the game names it ("INVTYPE_2HWEAPON"); "" when it isn't worn or the game hasn't said.
function C.equipLoc(itemId)
  local _, _, _, equip = try((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, itemId)
  if type(equip) ~= "string" or equip == "" then
    local info = { x.itemInfo(itemId) }
    equip = info[9]
  end
  return str(equip)
end

-- A scope goes on a bow, gun or crossbow (the weapon subclasses 2, 3 and 18), never a wand (19) or a thrown weapon.
local SCOPED = { [2] = true, [3] = true, [18] = true }
function C.enchantKind(slot, itemId)
  if slot.enchant == "ranged" then
    local _, _, _, _, _, classID, sub = try((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, itemId)
    if type(sub) == "number" then return (classID == nil or classID == 2) and SCOPED[sub] and "ranged" or nil end
    -- no subclass said: a bow is worn as INVTYPE_RANGED; a gun, crossbow or wand alike as INVTYPE_RANGEDRIGHT
    return C.equipLoc(itemId) == "INVTYPE_RANGED" and "ranged" or nil
  end
  if slot.enchant ~= "weapon" and slot.enchant ~= "offhand" then return slot.enchant end
  local equip = C.equipLoc(itemId)
  if slot.enchant == "weapon" then
    if equip == "INVTYPE_2HWEAPON" then return "2h" end
    return "weapon"
  end
  return OFFHAND_KINDS[equip]
end

-- The scanning tooltip, ours (never the game's GameTooltip): the green line under an item's name is its enchant.
local NOT_ENCHANT = { "^Equip:", "^Use:", "^Chance on hit:", "^Set:", "^%(" }
function C.scanEnchant(slotId)
  local tip = C.scanTip
  if not tip then
    local ok, f = pcall(CreateFrame, "GameTooltip", "FantasyForceCharScan", UIParent, "GameTooltipTemplate")
    if not ok or not f then return nil end
    tip, C.scanTip = f, f
  end
  try(tip.SetOwner, tip, UIParent, "ANCHOR_NONE")
  try(tip.ClearLines, tip)
  try(tip.SetInventoryItem, tip, "player", slotId)
  for i = 2, num(try(tip.NumLines, tip), 0) do
    local fs = _G["FantasyForceCharScanTextLeft" .. i]
    local text = fs and str(try(fs.GetText, fs))
    if text and text ~= "" then
      local r, g, b = try(fs.GetTextColor, fs)
      if num(r, 1) < 0.2 and num(g, 0) > 0.8 and num(b, 1) < 0.2 then
        local skip = false
        for _, p in ipairs(NOT_ENCHANT) do if text:find(p) then skip = true end end
        if not skip then return text end
      end
    end
  end
  return nil
end

-- An enchant's words: the table's (CharData.lua), else the item's own tooltip, kept per item and enchant.
C.enchantSeen = {}
function C.enchantText(slotId, item)
  if not item or not item.enchant then return nil end
  local known = ns.charData and ns.charData.ENCHANT_TEXT[item.enchant]
  if known then return known end
  local key = item.id .. ":" .. item.enchant
  if C.enchantSeen[key] then return C.enchantSeen[key] end
  if C.saidNo("enchant:" .. key) then return nil end
  local found = C.scanEnchant(slotId)
  if found then C.enchantSeen[key] = found else C.sayNo("enchant:" .. key) end
  return found or nil
end

-- What a tooltip read didn't find (a Use line, an enchant's words) may only be the game not having loaded it yet: such
-- a no is kept a few seconds, so a busy fight doesn't read the tooltips over and over, never for good. Item data
-- arriving and gear changing drop them all.
C.NO_FOR = 5
C.noSeen = {}
function C.sayNo(key) C.noSeen[key] = num(try(GetTime), 0) end
function C.saidNo(key)
  local at = C.noSeen[key]
  return at ~= nil and math.abs(num(try(GetTime), 0) - at) < C.NO_FOR
end
function C.forgetNo() if next(C.noSeen) ~= nil then C.noSeen = {} end end

-- Every slot as a row, in the game's order: { key, slot, label, item (parseLink's, with icon and level), kind (the
-- kind of enchant that goes there, nil for none), enchantable (something open goes there), missing (an item that
-- could have an enchant for your role and hasn't), enchantText }.
function C.gear()
  local rows = {}
  local class, role = C.class(), C.role()
  for _, s in ipairs(ns.charData.SLOTS) do
    local row = { key = s.key, slot = s.id, label = s.label, def = s }
    local item = C.parseLink(try(GetInventoryItemLink, "player", s.id))
    if item then
      local info = { x.itemInfo(item.id) }
      item.level = tonumber(info[4]) and info[4] > 0 and info[4] or nil
      item.icon = try(GetInventoryItemTexture, "player", s.id) or x.itemIcon(item.id)
      row.item = item
      row.kind = C.enchantKind(s, item.id)
      row.enchantable = row.kind ~= nil and C.hasEnchants(row.kind)
      row.enchantText = C.enchantText(s.id, item)
      row.use = C.hasUse(s.id, item)
      -- missing only where something's made for your role (a scope isn't missing from a warrior's bow)
      row.missing = row.enchantable and not item.enchant and not C.bestEnchants(row.kind, class, role, 1).other
    else
      local k = s.enchant
      row.kind = k ~= "weapon" and k ~= "offhand" and k ~= "ranged" and k or nil
      row.enchantable = row.kind ~= nil and C.hasEnchants(row.kind)
      row.missing = false
    end
    rows[#rows + 1] = row
  end
  return rows
end

function C.missingCount()
  local n = 0
  for _, r in ipairs(C.gear()) do if r.missing then n = n + 1 end end
  return n
end

-- ----------------------------------------------------------------- roles --
-- A character's role for the panel: a tank or healer by the roles it has (set, or from its spec, as the Guild tab
-- has them), else its damage kind by class and spec (a caster, Strength or Agility melee, a hunter).
local SPEC_ROLE = { Holy = "healer", Discipline = "healer", Restoration = "healer", Protection = "tank",
  Enhancement = "melee", Retribution = "melee", Shadow = "caster", Elemental = "caster", Balance = "caster",
  ["Feral Combat"] = "agility", Feral = "agility", ["Feral (bear)"] = "tank", Guardian = "tank" }
local DPS_ROLE = { MAGE = "caster", WARLOCK = "caster", HUNTER = "hunter", ROGUE = "agility", WARRIOR = "melee",
  PALADIN = "melee", PRIEST = "caster", SHAMAN = "caster", DRUID = "caster" }
local NO_SPEC_ROLE = { PALADIN = "healer", PRIEST = "healer", SHAMAN = "healer", DRUID = "healer" }
function C.roleFor(class, spec, roles)
  local can, set = {}, {}
  for _, r in ipairs(ns.charData.CLASS_ROLES[class] or {}) do can[r] = true end
  for _, r in ipairs(type(roles) == "table" and roles or {}) do set[r] = true end
  if set.tank and can.tank then return "tank" end
  if set.healer and can.healer then return "healer" end
  local bySpec = SPEC_ROLE[str(spec)]
  if set.dps then
    if bySpec and bySpec ~= "healer" and bySpec ~= "tank" and can[bySpec] then return bySpec end
    return DPS_ROLE[class] or "melee"
  end
  if bySpec and can[bySpec] then return bySpec end
  return NO_SPEC_ROLE[class] or DPS_ROLE[class] or "melee"
end

function C.class()
  local _, class = try(UnitClass, "player")
  return str(class)
end

-- The panel's settings, kept per account (FantasyForceDB.charPanel): the role looked at and the gear's view, each per
-- character, and whether it opens with the game's character window.
function C.settings()
  local db = x.initDB()
  if type(db.charPanel) ~= "table" then db.charPanel = {} end
  if type(db.charPanel.roles) ~= "table" then db.charPanel.roles = {} end
  if type(db.charPanel.views) ~= "table" then db.charPanel.views = {} end
  return db.charPanel
end

-- This character's own role: the roles the player set (the Guild tab's role icons), else its spec, from the talent tree
-- with the most points (C.spec, by the tree's place, in any language), else the spec the addon recorded.
function C.ownRole()
  local rec = x.initDB().characters[x.readName()]
  rec = type(rec) == "table" and rec or {}
  local roles = rec.rolesSet and type(rec.roles) == "table" and rec.roles or {}
  return C.roleFor(C.class(), C.spec() or rec.spec or "", roles)
end

-- The role the panel shows: one the player picked on it (one of their class's), else their own.
function C.role()
  local picked = C.settings().roles[x.readName()]
  for _, r in ipairs(ns.charData.CLASS_ROLES[C.class()] or {}) do
    if r == picked then return r end
  end
  return C.ownRole()
end

function C.setRole(role)
  C.settings().roles[x.readName()] = role ~= C.ownRole() and role or nil
  C.refresh()
end

-- ----------------------------------------------------------------- stats --
-- Each stat as the game gives it (nil when this game doesn't say), formatted as the character sheet shows it.
-- Each spell school's game index (GetSpellBonusDamage / GetSpellCritChance: 2 Holy, 3 Fire, 4 Nature, 5 Frost,
-- 6 Shadow, 7 Arcane), in alphabetical order, with a readable school tint for the Spell Power hover tooltip.
C.SPELL_SCHOOLS = {
  { id = 7, name = "Arcane", color = { 0.96, 0.76, 1.00 } },
  { id = 3, name = "Fire",   color = { 1.00, 0.62, 0.36 } },
  { id = 5, name = "Frost",  color = { 0.56, 0.86, 1.00 } },
  { id = 2, name = "Holy",   color = { 1.00, 0.93, 0.60 } },
  { id = 4, name = "Nature", color = { 0.54, 0.94, 0.54 } },
  { id = 6, name = "Shadow", color = { 0.78, 0.62, 1.00 } },
}
local function best(fn)
  local top
  for _, s in ipairs(C.SPELL_SCHOOLS) do
    local v = tonumber((try(fn, s.id)))
    if v and (not top or v > top) then top = v end
  end
  return top
end
local function sum3(fn, unit)
  local a, b, c = try(fn, unit)
  if a == nil then return nil end
  return num(a, 0) + num(b, 0) + num(c, 0)
end
local function pct(v) if v then return (string.format("%.2f", v):gsub("%.?0+$", "")) .. "%" end end
local function whole(v) if v then return tostring(math.floor(v + 0.5)) end end
C.READ = {
  str = function() return whole(select(2, try(UnitStat, "player", 1))) end,
  agi = function() return whole(select(2, try(UnitStat, "player", 2))) end,
  sta = function() return whole(select(2, try(UnitStat, "player", 3))) end,
  int = function() return whole(select(2, try(UnitStat, "player", 4))) end,
  spi = function() return whole(select(2, try(UnitStat, "player", 5))) end,
  armor = function() return whole(select(2, try(UnitArmor, "player"))) end,
  ap = function() return whole(sum3(UnitAttackPower, "player")) end,
  rap = function() return whole(sum3(UnitRangedAttackPower, "player")) end,
  crit = function(role)
    if role == "caster" or role == "healer" then return pct(best(GetSpellCritChance)) end
    if role == "hunter" then return pct(tonumber((try(GetRangedCritChance)))) end
    return pct(tonumber((try(GetCritChance))))
  end,
  -- as Forever's own character sheet (PaperDollFrame_SetHitChance): the hit rating's bonus plus the hit modifier
  hit = function(role)
    local spell = role == "caster" or role == "healer"
    local v = spell and tonumber((try(GetSpellHitModifier))) or nil
    if v == nil and role == "hunter" then v = tonumber((try(GetRangedHitModifier))) end
    if v == nil then v = tonumber((try(GetHitModifier))) end
    local cr = spell and CR_HIT_SPELL or (role == "hunter" and CR_HIT_RANGED) or CR_HIT_MELEE
    local bonus = cr and tonumber((try(GetCombatRatingBonus, cr))) or nil
    if v == nil and bonus == nil then return nil end
    return pct((v or 0) + (bonus or 0))
  end,
  -- by role, as Forever's own sheet (PaperDollFrame_SetHaste and its kin): spell haste for spells, ranged haste and
  -- the ammo's for a hunter, melee haste for the rest (it never calls GetHaste) [ST]
  haste = function(role)
    if role == "caster" or role == "healer" then return pct(tonumber((try(UnitSpellHaste, "player")))) end
    if role == "hunter" then
      local base, ammo = try(GetRangedHaste)
      if not tonumber(base) then return nil end
      return pct(base + num(ammo, 0))
    end
    return pct(tonumber((try(GetMeleeHaste))))
  end,
  expertise = function() return pct(tonumber((try(GetExpertise)))) end,
  sp = function()
    local _, _, hi = C.spellPowerSchools(false)
    return hi and tostring(hi) or nil
  end,
  heal = function() return whole(tonumber((try(GetSpellBonusHealing)))) end,
  mp5 = function()
    local _, casting = try(GetManaRegen)
    return tonumber(casting) and whole(casting * 5) or nil
  end,
  pierce = function() return whole(tonumber((try(GetSpellPenetration)))) end,
  -- the skill and its modifier (talents, gear), as Forever's sheet adds them; UnitDefense is only an event there [ST]
  defense = function()
    local base, mod = try(UnitDefenseSkill, "player")
    if not tonumber(base) then return nil end
    return whole(base + num(mod, 0))
  end,
  dodge = function() return pct(tonumber((try(GetDodgeChance)))) end,
  parry = function() return pct(tonumber((try(GetParryChance)))) end,
  block = function() return pct(tonumber((try(GetBlockChance)))) end,
  weapon = function()
    local lo, hi = try(UnitDamage, "player")
    local speed = tonumber((try(UnitAttackSpeed, "player")))
    if not tonumber(lo) or not tonumber(hi) or not speed or speed <= 0 then return nil end
    return string.format("%.1f", (lo + hi) / 2 / speed)
  end,
}

-- A talent's rank, by its first rank's spell id, as Forever's talent window has it (C_Traits) [ST]: the active group's
-- config, each node of its trees, the spell its entry teaches (the one picked, on a choice). Talents aren't stats: read
-- out of a fight and kept (C.ranks), read again once they change (C.ranksStale, from the watch's events), never in a
-- fight. 0 when the game won't say.
function C.readRanks()
  local S, T = C_SpecializationInfo, C_Traits
  if type(S) ~= "table" or type(T) ~= "table" or type(T.GetTreeNodes) ~= "function" then return {} end
  local cfg = try(S.GetCombatConfigIDForSpecGroup, (try(S.GetActiveSpecGroup)))
  local info = cfg and try(T.GetConfigInfo, cfg)
  local out = {}
  for _, tree in ipairs(type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs or {}) do
    local nodes = try(T.GetTreeNodes, tree)
    for _, node in ipairs(type(nodes) == "table" and nodes or {}) do
      local n = try(T.GetNodeInfo, cfg, node)
      local rank = type(n) == "table" and num(n.currentRank, 0) or 0
      local entry = rank > 0 and (type(n.activeEntry) == "table" and n.activeEntry.entryID
        or type(n.entryIDs) == "table" and n.entryIDs[1])
      local e = entry and try(T.GetEntryInfo, cfg, entry)
      local d = type(e) == "table" and e.definitionID and try(T.GetDefinitionInfo, e.definitionID)
      local spell = type(d) == "table" and tonumber(d.spellID)
      if spell then out[spell] = math.max(out[spell] or 0, rank) end
    end
  end
  return out
end
function C.talentRank(spell)
  if not C.ranks or (C.ranksStale and not try(InCombatLockdown)) then
    local ok, r = pcall(C.readRanks)
    if ok and type(r) == "table" then C.ranks, C.ranksStale = r, nil end
  end
  return C.ranks and C.ranks[spell] or 0
end

-- A stat's plain line for a class and role.
function C.statLine(key, class, role)
  local lines = ns.charData.STAT_LINES[key] or {}
  return lines[class .. " " .. role] or lines[role] or lines.any or ""
end

-- When the game hides a unit's stats (secret values: in a fight, on Forever's modern client), the page shows the last
-- it read of each (C.lastStat, this session's), never a blank or an error. A secret value can't be counted with: a
-- read that tries fails, and one that comes back secret is never shown.
C.lastStat = {}
local function secret(v) return type(issecretvalue) == "function" and issecretvalue(v) and true or false end
function C.statsHidden()
  local s = type(C_Secrets) == "table" and C_Secrets.ShouldUnitStatsBeSecret
  return s and try(s) and true or false
end

-- The stats for a class and role: best (its best, in order, each ranked), also (the rest that matter to the role) and
-- little (base stats that do little for it, shown faded). Each { key, name, value, line, rank }.
-- One stat's value as the sheet shows it, for a role (nil when this game doesn't say); while the game hides the stats,
-- the last read. hidden: C.statsHidden(), when the caller has it already.
function C.readStat(key, role, hidden)
  if hidden == nil then hidden = C.statsHidden() end
  local read, value = C.READ[key], nil
  if not hidden then
    local ok, v = pcall(read or function() end, role)
    if ok and v ~= nil and not secret(v) then value = v end
  end
  local kept = key .. " " .. tostring(role)
  if value ~= nil then C.lastStat[kept] = value else value = C.lastStat[kept] end
  return value
end

-- Per-school spell power for the hover tooltip, in C.SPELL_SCHOOLS order, matching whole(best(GetSpellBonusDamage)).
-- Returns { { id, name, value, text, color }, ... }, min, max; while unit stats are hidden, uses the last read.
function C.spellPowerSchools(hidden)
  if hidden == nil then hidden = C.statsHidden() end
  local out, lo, hi = {}, nil, nil
  for _, s in ipairs(C.SPELL_SCHOOLS) do
    local v = nil
    if not hidden then
      local raw = try(GetSpellBonusDamage, s.id)
      if not secret(raw) then v = tonumber(raw) end
    end
    local kept = "spSchool" .. s.id
    if v ~= nil then C.lastStat[kept] = v else v = C.lastStat[kept] end
    if v ~= nil then
      local n = math.floor(v + 0.5)
      local text = (n >= 0 and "+" or "") .. tostring(n)
      out[#out + 1] = { id = s.id, name = s.name, value = n, text = text, color = s.color }
      if not lo or n < lo then lo = n end
      if not hi or n > hi then hi = n end
    end
  end
  return out, lo, hi
end

-- A stat's target for a class and role (CharData's STAT_TARGETS: the class and role's own first), nil when it has none.
function C.statTarget(class, role, key)
  local T = ns.charData.STAT_TARGETS
  local own = T[tostring(class) .. " " .. tostring(role)]
  return own and own[key] or (T[role] or {})[key]
end

-- the number in a value as the sheet shows it ("11%", "365")
local function valueNum(v) return v ~= nil and tonumber((tostring(v):match("^%-?%d+%.?%d*"))) or nil end
local function amount(v, unit) if unit == "%" then return pct(v) end return whole(v) end

-- the tree the rest of your spells are named for: of the base trees (by their place in the talent window), the one
-- with more points; nil when the game won't say or they're level
local function baseTree(class, base)
  local names = ns.charData.SPECS[class] or {}
  local trees = C.activeTalents and C.activeTalents() and C.talentTrees and C.talentTrees(C.activeTalents())
  local spent = {}
  if trees then for i, t in ipairs(trees) do spent[i] = num(t.spent, 0) end
  else
    for i = 1, num(try(GetNumTalentTabs), 0) do
      local a, _, c, _, e = try(GetTalentTabInfo, i)
      spent[i] = type(a) == "string" and num(c, 0) or num(e, 0)
    end
  end
  local top, pts, tie = nil, 0, false
  for _, i in ipairs(base) do
    local p = spent[i] or 0
    if p > pts then top, pts, tie = i, p, false elseif p == pts and p > 0 then tie = true end
  end
  return top and not tie and names[top] or nil
end

-- A best stat's bars [ST]: how far it is from what's worth reaching, nil when nothing is. Each { value (the sheet's
-- number), extra (a talent's, the sheet's number leaves out: a lighter fill), unit, marks (its breakpoints that count
-- now, in order), max (the bar's end, past its last mark), aim (the next mark worth reaching: a guide, or a cap from the
-- target on; nil once there), caption ("6% to go · 60 rating", "Capped", "Reached"; a second bar's "Holy spells 13%
-- of 17%"), split (the schools apart: "Fire 11% · Arcane 16% of 17%"), label (a second bar's), color (the stat's) }.
-- A hidden value (a fight) is the last read (C.readStat); the marks never move.
function C.statBars(class, role, key, value, hidden)
  local t = C.statTarget(class, role, key)
  local v = valueNum(value)
  if not t or not v then return nil end
  local D = ns.charData
  local dual = try(IsDualWielding) and true or false
  local function bar(def, v, label)
    local marks = {}
    for _, m in ipairs(def.marks or {}) do
      if not m.when or (m.when == "dual" and dual) then marks[#marks + 1] = m end
    end
    table.sort(marks, function(a, b) return a.value < b.value end)
    local extra = def.extra and C.talentRank(def.extra.spell) * def.extra.perRank or 0
    local aim
    for _, m in ipairs(marks) do
      if m.value > v + 0.001 and (m.kind == "guide" or m.value >= def.target) then aim = m break end
    end
    local last = marks[#marks]
    local b = { value = v, extra = extra, unit = def.unit, marks = marks, aim = aim, label = label,
      max = math.max(last and last.value or 0, def.target or 0) * 1.12, color = D.STAT_COLORS[key] or C.INK.gold }
    local function a(n) return amount(n, def.unit) end
    if label then
      local total = v + extra
      b.caption = label .. " " .. a(total) .. (total >= def.target - 0.001 and ", capped" or (" of " .. a(def.target)))
    elseif aim then
      local gap = aim.value - v
      b.caption = a(gap) .. " to go"
      local rate = def.unit == "%" and D.RATING[key]
      if rate then b.caption = b.caption .. " \194\183 " .. math.ceil(gap * rate - 0.001) .. " rating" end
    else
      b.caption = last and last.kind == "guide" and "Reached" or "Capped"
    end
    if extra > 0 and not label and (def.base or def.baseLabel) then
      local name = def.base and baseTree(class, def.base) or def.baseLabel
      b.split = name .. " " .. a(v) .. " \194\183 " .. def.extra.label .. " " .. a(v + extra) .. " of " .. a(def.target)
    end
    return b
  end
  local out = { bar(t, v) }
  if t.second then
    local sv = valueNum(C.readStat(key, t.second.read, hidden))
    if sv then out[2] = bar(t.second, sv, t.second.label) end
  end
  return out
end

function C.stats(class, role)
  local D = ns.charData
  local hidden = C.statsHidden()
  local function row(key, rank)
    local value = C.readStat(key, role, hidden)
    return { key = key, name = D.STAT_NAMES[key] or key, value = value, line = C.statLine(key, class, role), rank = rank,
      bars = rank and C.statBars(class, role, key, value, hidden) or nil }
  end
  local out, used = { best = {}, also = {}, little = {} }, {}
  local order = (D.BEST_STATS[class] or {})[role] or {}
  for i, key in ipairs(order) do
    out.best[#out.best + 1] = row(key, i)
    used[key] = true
  end
  local noMana = D.NO_MANA[class]
  for _, key in ipairs(D.STAT_POOLS[role] or {}) do
    if not used[key] and not (noMana and D.MANA_STATS[key]) then
      out.also[#out.also + 1] = row(key)
      used[key] = true
    end
  end
  for _, key in ipairs({ "str", "agi", "sta", "int", "spi", "ap" }) do
    if not used[key] then out.little[#out.little + 1] = row(key) end
  end
  return out
end

-- -------------------------------------------------------------- enchants --
-- The best enchants for a kind of slot, for a class and role: the role's own, best first (at most max, 3 by default);
-- spec (optional): a row's own rank for that spec goes over the role's, and wins a tie. A two-hander takes the 2H
-- enchants and any weapon's (one of a name: the 2H one). With none for the role, all that fit the class, marked other.
-- Only what's open today (an item enchant's open: "yes"; a formula is).
local function enchantLists(kind)
  local all = ns.charData.ENCHANTS
  return kind == "2h" and { all["2h"], all.weapon } or { all[kind] }
end
local function isOpen(e) return e.open == nil or e.open == "yes" end

function C.bestEnchants(kind, class, role, max, spec)
  local lists = enchantLists(kind)
  if not lists[1] then return {} end
  local picked, seen = {}, {}
  local function take(anyRole)
    for li, list in ipairs(lists) do
      for i, e in ipairs(list) do
        local own = spec and e.specs and e.specs[spec]
        local rank = own or (e.roles and e.roles[role])
        if isOpen(e) and not e.otherOnly and (not e.classes or e.classes[class]) and (anyRole or rank) and not seen[e.name] then
          seen[e.name] = true
          picked[#picked + 1] = { e = e, rank = anyRole and i or rank, mine = own and 0 or 1, order = li * 100 + i }
        end
      end
    end
  end
  take(false)
  local other = #picked == 0
  if other then take(true) end
  table.sort(picked, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    if a.mine ~= b.mine then return a.mine < b.mine end
    return a.order < b.order
  end)
  local out = {}
  for i = 1, math.min(max or 3, #picked) do out[i] = picked[i].e end
  out.other = other or nil
  return out
end

-- Whether anything open today goes on a kind of slot (the belt's Tinkers aren't, so a belt has no chevron).
function C.hasEnchants(kind)
  for _, list in ipairs(enchantLists(kind)) do
    for _, e in ipairs(list) do if isOpen(e) then return true end end
  end
  return false
end

-- The enchant on a worn item, told by the enchant id in its link (D.ENCHANTS' enchant), in that kind's lists; nil when
-- it's none of theirs.
function C.wornEnchant(kind, id)
  if not id then return nil end
  for _, list in ipairs(enchantLists(kind)) do
    for _, e in ipairs(list) do if e.enchant == id then return e end end
  end
  return nil
end

-- What an item enchant takes, in one line: its libram (and where it drops), its reagents, its gold ("Libram of Focus
-- (Dire Maul West), 1 Pristine Black Diamond, 4 Large Brilliant Shard, 2 Skin of Shadow"); "" for a formula.
function C.takes(e)
  local parts = {}
  if e.libram then parts[#parts + 1] = e.libram.name .. (e.libram.drops and (" (" .. e.libram.drops .. ")") or "") end
  for _, r in ipairs(e.reagents or {}) do parts[#parts + 1] = r.count .. " " .. r.name end
  if e.gold then parts[#parts + 1] = e.gold .. " gold" end
  return table.concat(parts, ", ")
end

-- The mats for the mat tracker: the libram first, then the reagents ({ item, count, name }).
function C.matsOf(e)
  local out = {}
  if e.libram then out[1] = { item = e.libram.item, count = 1, name = e.libram.name } end
  for _, r in ipairs(e.reagents or {}) do out[#out + 1] = { item = r.item, count = r.count, name = r.name } end
  return out
end

-- Who can make an enchant: the guild's crafters (as the Crafting tab knows them: guildmates' shared recipes) and
-- whether one of this account's characters can. { guild = { { name, class, online } }, own, entry (the Crafting tab's
-- recipe, for Ask) }.
-- An item enchant is made by its maker's profession (a kit by Leatherworking, a scope by Engineering), found by the item
-- it makes; one with no maker (an arcanum, a mantle: a turn-in) has no makers (out.none).
function C.makers(e)
  local out = { guild = {}, own = false }
  if e and e.item and not e.maker then out.none = true return out end
  local view = ff.views and ff.views.Crafts
  local idx = view and view.index and view.index()
  if not idx or not e then return out end
  local prof = e.maker or "Enchanting"
  local entry = e.item and idx.byKey[prof .. "#i" .. tostring(e.item)] or (e.spell and idx.byKey[prof .. "#s" .. tostring(e.spell)])
  if not entry then
    local named = C.namedEntries(idx)
    entry = e.item and named[prof .. "#i" .. e.item] or named[prof .. "#n" .. str(e.recipe or e.name):lower()]
  end
  if not entry then return out end
  out.entry = entry
  local online = x.onlineNames()
  for _, c in ipairs(entry.crafters or {}) do
    if c.own then out.own = true
    else out.guild[#out.guild + 1] = { name = c.name, class = c.class, online = online[c.name] and true or false } end
  end
  table.sort(out.guild, function(a, b)
    if a.online ~= b.online then return a.online end
    return a.name < b.name
  end)
  return out
end

-- The Crafting tab's recipes by profession and name, and by the item they make, for one its key doesn't find (a recipe
-- shared by name alone). Worked out once for each index the Crafting tab makes.
function C.namedEntries(idx)
  if C.namedFor ~= idx then
    local by = {}
    for _, r in ipairs(idx.list) do
      local name = str(r.name):lower()
      if name ~= "" then by[r.prof .. "#n" .. name] = by[r.prof .. "#n" .. name] or r end
      if r.item then by[r.prof .. "#i" .. r.item] = by[r.prof .. "#i" .. r.item] or r end
    end
    C.namedFor, C.named = idx, by
  end
  return C.named
end

-- ------------------------------------------------------------ other enchants --
-- Does a recipe of prof, named name, go on a kind of slot (CharData's KIND_RECIPES)? For a formula, its name without
-- the slot's ("Enchant Weapon - Striking": "Striking"); for an item enchant's craft, its whole name; nil when it doesn't.
function C.recipeFits(kind, prof, name)
  local rule = ns.charData.KIND_RECIPES[kind]
  if not rule then return nil end
  if prof == "Enchanting" then
    for _, start in ipairs(rule) do
      if #name > #start and name:sub(1, #start):lower() == start:lower() then return name:sub(#start + 1) end
    end
  elseif rule.item and rule.item.prof == prof and name:find(rule.item.has, 1, true) then return name end
  return nil
end

-- Every recipe the guild or this account can make that goes on some slot: { { entry, prof, name } }. Kept for each index
-- the Crafting tab makes; while the game hasn't said a formula's name yet, only for C.KNOWN_FOR seconds. An item it
-- hasn't loaded is never asked for here (a leatherworker's list is long): the kits and scopes are named in CharData.
C.KNOWN_FOR = 10
function C.knownRecipes()
  local view = ff.views and ff.views.Crafts
  local idx = view and view.index and view.index()
  if not idx then return {} end
  local kept, at = C.known, num(try(GetTime), 0)
  if kept and kept.idx == idx and (kept.whole or math.abs(at - kept.at) < C.KNOWN_FOR) then return kept.list end
  local D = ns.charData
  local list, whole = {}, true
  for _, r in ipairs(idx.list) do
    local name
    if r.prof == "Enchanting" then
      name = str(r.name)
      if name == "" and r.id then
        name = str(ff.asks and ff.asks.nameOf and try(ff.asks.nameOf, { key = r.key, prof = r.prof, spell = r.id, item = r.item }))
        if name == "" or name:find("^Recipe %d+$") then name, whole = "", false end
      end
    elseif r.prof == "Leatherworking" or r.prof == "Engineering" then
      local known = r.item and D.ITEM_RECIPES[r.item]
      name = known and known[1] or str(r.name)
      if name == "" and r.item then name = str(try(C_Item and C_Item.GetItemNameByID, r.item)) end
    end
    if name and name ~= "" then
      for kind in pairs(D.KIND_RECIPES) do
        if C.recipeFits(kind, r.prof, name) then
          list[#list + 1] = { entry = r, prof = r.prof, name = name }
          break
        end
      end
    end
  end
  C.known = { idx = idx, list = list, whole = whole, at = at }
  return list
end

-- What a formula gives, in the game's own words, for one CharData doesn't have ("Permanently enchant a Melee Weapon to
-- do 1 additional point of damage.": "Do 1 additional point of damage"); "" until the game has loaded them.
function C.recipeEffect(spell)
  if not spell then return "" end
  local text = str(try((C_Spell and C_Spell.GetSpellDescription) or GetSpellDescription, spell))
  local on, does = text:match("^Permanently enchants? an? ([%a%d%- ]-) to (.+)$")
  if on and #on <= 30 and not on:find("so that", 1, true) then text = does:sub(1, 1):upper() .. does:sub(2) end
  return (text:gsub("%s+", " "):gsub("%.%s*$", ""))
end

-- Every enchant for a kind of slot the recommended three leave out, for the tip's Other enchants: CharData's other rows
-- (any role's, the otherOnly ones too; never another class's own), and each recipe the guild or this account knows for
-- the slot that has no row. One of each: by its item, its spell or its recipe's name. An item enchant with no known
-- source yet shows only when someone can make it. What someone on now or this account can make comes first, then what
-- an offline guildmate can, then the rest; in each, your role's by rank, then CharData's order, then by name.
-- made: how many of them someone can make; crafts: how many are crafted at all (an arcanum isn't).
function C.otherEnchants(kind, class, role, spec)
  local seen, picked = {}, {}
  local out = { made = 0, crafts = 0 }
  -- true the first time an enchant comes by
  local function claim(e)
    local fresh = true
    local name = str(e.recipe or e.name):lower():gsub("\226\128\153", "'"):gsub("%s+", " ")
    for _, k in ipairs({ e.item and "i" .. e.item or "", e.spell and "s" .. e.spell or "", "n" .. name }) do
      if k ~= "" then
        if seen[k] then fresh = false end
        seen[k] = true
      end
    end
    return fresh
  end
  local function add(e, order, onlyMade)
    local m = C.makers(e)
    local made = m.own or #m.guild > 0
    if onlyMade and not made then return end
    local tier = (m.own or (m.guild[1] and m.guild[1].online)) and 1 or made and 2 or 3
    if made then out.made = out.made + 1 end
    if not m.none then out.crafts = out.crafts + 1 end
    picked[#picked + 1] = { e = e, tier = tier, order = order,
      rank = (spec and e.specs and e.specs[spec]) or (e.roles and e.roles[role]) or 100 }
  end
  for _, e in ipairs(C.bestEnchants(kind, class, role, 3, spec)) do claim(e) end
  for li, list in ipairs(enchantLists(kind)) do
    for i, e in ipairs(list) do
      -- another class's own is claimed too, so a guildmate's recipe for it doesn't bring it back
      if claim(e) and (not e.classes or e.classes[class]) and (isOpen(e) or e.open == "unknown") then
        add(e, li * 100 + i, not isOpen(e))
      end
    end
  end
  for _, r in ipairs(C.knownRecipes()) do
    local short = C.recipeFits(kind, r.prof, r.name)
    if short then
      local e = { name = short, recipe = r.name, source = "", known = true }
      if r.prof == "Enchanting" then e.spell = r.entry.id
      else
        local said = r.entry.item and ns.charData.ITEM_RECIPES[r.entry.item]
        e.item, e.maker, e.effect = r.entry.item, r.prof, said and said[2] or ""
      end
      if claim(e) then
        e.effect = e.effect or C.recipeEffect(e.spell)
        add(e, 10000)
      end
    end
  end
  table.sort(picked, function(a, b)
    if a.tier ~= b.tier then return a.tier < b.tier end
    if a.rank ~= b.rank then return a.rank < b.rank end
    if a.order ~= b.order then return a.order < b.order end
    return a.e.name < b.e.name
  end)
  for i, p in ipairs(picked) do out[i] = p.e end
  return out
end

-- The ones a search finds: every word typed is in its name, its recipe's name or what it gives ("strik", "stam").
function C.searchEnchants(list, typed)
  local words, out = {}, {}
  for word in str(typed):lower():gmatch("%S+") do words[#words + 1] = word end
  for _, e in ipairs(list) do
    local text, all = (e.name .. " " .. str(e.recipe) .. " " .. str(e.effect)):lower(), true
    for _, word in ipairs(words) do if not text:find(word, 1, true) then all = false end end
    if all then out[#out + 1] = e end
  end
  return out
end

-- Ask: the Crafting tab's own request wizard, on step 2 with this enchant's recipe picked. False when the guild's
-- crafting doesn't know the recipe.
function C.ask(e)
  local m = C.makers(e)
  local view = ff.views and ff.views.Crafts
  if not m.entry or not view or not view.openWizard then return false end
  if not ff.panel.open("Crafts") then return false end
  pcall(view.openWizard, view, m.entry)
  return true
end

-- ------------------------------------------------------------ who you are --
-- The talent tree with the most points, by its place in the talent window (CharData's SPECS name them); nil under
-- level 10, with no points, or when two trees are level.
function C.spec()
  local names = ns.charData.SPECS[C.class()]
  if not names or num(try(UnitLevel, "player"), 0) < 10 then return nil end
  local top, topPts, tie = nil, 0, false
  for i = 1, num(try(GetNumTalentTabs), 0) do
    local a, _, c, _, e = try(GetTalentTabInfo, i)
    local pts = type(a) == "string" and num(c, 0) or num(e, 0)
    if pts > topPts then top, topPts, tie = i, pts, false
    elseif pts == topPts and pts > 0 then tie = true end
  end
  if not top or tie then return nil end
  return names[top]
end

-- The RP voice this character picked in the RP voice wizard (FantasyForceCharDB.rpVoice.voice, as RpChat.lua keeps it),
-- or nil.
function C.voice()
  local c = type(FantasyForceCharDB) == "table" and FantasyForceCharDB.rpVoice
  local v = type(c) == "table" and c.voice
  if type(v) == "string" and ns.charData.MOODS[v] then return v end
  return nil
end

-- The race's file token ("Troll", "Scourge"...) and its name.
function C.race()
  local name, token = try(UnitRace, "player")
  return str(token), str(name)
end

-- The race's backdrops (CharData's RACE_ART: real places of its home), the first its own; and the one this character
-- keeps (heroState().backdrop, nil for the first) with its index.
function C.backdrops()
  local D, token = ns.charData, C.race()
  return D.RACE_ART[token] or (token:find("Sky") and D.RACE_ART.Skyborne) or D.RACE_ART.neutral
end

function C.backdrop()
  local list, key = C.backdrops(), C.heroState().backdrop
  for i, p in ipairs(list) do if p.key == key then return p, i end end
  return list[1], 1
end

-- The next backdrop round, kept for this character (the first keeps nothing): only the painting and its air change,
-- the place before fading out over it; the model goes on as it was (the Director, 17 Dec: "can we just swap out the bg
-- instead of replaying the character animation when swapping backdrops?").
function C.nextBackdrop()
  local list = C.backdrops()
  local _, i = C.backdrop()
  local i2 = i % #list + 1
  C.heroState().backdrop = i2 > 1 and list[i2].key or nil
  C.showBackdrop(true)
end

-- The hero page's look: the race's painting, the spec's light and effects (the class's when no spec), the voice's mood.
function C.look()
  local D = ns.charData
  local class, spec, voice = C.class(), C.spec(), C.voice()
  local token = C.race()
  local art = C.backdrop()
  local byClass = D.SPEC_LOOK[class] or {}
  local fx = (spec and byClass[spec]) or D.CLASS_LOOK[class] or D.CLASS_LOOK.default
  return { art = art, fx = fx, mood = D.MOODS[voice or "neutral"], spec = spec, voice = voice, class = class, race = token }
end

-- --------------------------------------------------------------- the look --
local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
C.MEDIA = MEDIA -- for the files after this one
local floor, sin, cos, pi, random = math.floor, math.sin, math.cos, math.pi, math.random
C.W, C.H, C.TOP = 1010, 640, -62
C.HERO_W, C.GEAR_W, C.ROW_H = 392, 330, 30
-- Round the hero, as the game's own character window: the slots in its columns and the weapons in a row under the
-- hero, each slot a plate of its own (the icon in the game's item-slot frame, its name and enchant beside it on the
-- slot's outer side): eight rows of plates down each side, the hero between the columns (its painting's shape kept:
-- 392 x 450), and the three weapons together as one row in the band under them all, centred under the hero, a margin
-- under them (the Director, 17 Dec: "weapons should occupy this space or have margins on the bottom").
C.AROUND = {
  left = { "head", "neck", "shoulder", "back", "chest", "shirt", "tabard", "wrist" },
  right = { "hands", "waist", "legs", "feet", "finger1", "finger2", "trinket1", "trinket2" },
  weapons = { "mainhand", "offhand", "ranged" },
  icon = 40, boxW = 312, gap = 6, plateH = 50, pad = 6, margin = 12,
}
-- No frame touches its neighbour (the Director, 17 Dec: "need margins on the sides here"): round the hero, the slots'
-- plates (their icons inside them), the hero's card and the stats column keep C.GUTTER units apart, side to side and
-- row to row; the gutters come out of the plates' width, so the page keeps its own.
C.GUTTER = 12
-- Text never touches a frame's line (the Director, 17 Dec: "need ui margins on the text that's causing tangents"):
-- it keeps C.CLEAR units clear of where the frame's edge art reaches in (measured on the game's own art: its gold
-- dialog edge 6.5 units in at size 16, its tooltip edge 3.8 at size 12).
C.CLEAR = 4
C.ART_ASPECT = 392 / 450 -- the race painting's shape (Media/SOURCES.md)
-- a reading page in the game's own dark (its dialog and tooltip blacks): near black, each slot on a plate a shade
-- lighter, the hero on a warm one; off-white text, one warm gold (the Director, 17 Dec: "make the grays darker")
C.INK = {
  page = { 0.035, 0.034, 0.038, 1 }, well = { 0.028, 0.027, 0.03, 1 }, side = { 0.05, 0.046, 0.042, 1 },
  plate = { 0.07, 0.064, 0.057, 1 }, card = { 0.065, 0.052, 0.04, 1 },
  tip = { 0.06, 0.055, 0.05, 1 }, edge = { 0.62, 0.5, 0.26, 0.55 }, stripe = { 1, 1, 1, 0.03 },
  row = { 0.11, 0.1, 0.09 }, -- the lightest a gear row gets (a plate under the mouse): rarity colours are lifted to read on it
  text = { 0.93, 0.9, 0.85 }, quiet = { 0.66, 0.64, 0.6 }, gold = { 1, 0.82, 0.45 }, amber = { 1, 0.64, 0.24 },
  green = { 0.36, 0.93, 0.46 }, rim = { 0.55, 0.45, 0.26, 0.9 }, -- a plate's edge: the game's edge art in dull gold
}
-- One warm antique-gold hover language across every Character Panel list & collapsible header: a soft gold-parchment
-- wash plus a crisp 2 px left gold accent bar so the cursor's line reads immediately without hurting text contrast.
C.HOVER = {
  wash = { 1, 0.88, 0.56, 0.16 },
  headWash = { 1, 0.86, 0.48, 0.18 },
  edge = { 1, 0.82, 0.45, 0.95 },
  edgeW = 2,
  headText = { 1, 0.96, 0.78 },
  headRule = 0.5,
  headRuleHover = 0.9,
  toggleGlow = "Interface\\Buttons\\ButtonHilight-Square",
}
-- the game's own edges: its gold dialog border and its tooltip's
C.EDGES = { gold = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border", tooltip = "Interface\\Tooltips\\UI-Tooltip-Border" }
C.FONT = { body = MEDIA .. "CharBody.ttf", heading = MEDIA .. "CharHeading.ttf", bold = MEDIA .. "CharItemBold.ttf" }

-- The gear's names and enchant lines, in both views: heavier than the page's body, a size up, on a full shadow (the
-- Director, 17 Dec: "I want a more readable font for our item fonts it's a bit hard on the eyes, too thin"). One of
-- three, picked in the header (C.itemFontButton) and switched in place; kept for the account (charPanel.itemFont).
C.ITEM_FONTS = {
  { key = "bold", name = "Nunito Bold", file = MEDIA .. "CharItemBold.ttf" },
  { key = "heavy", name = "Nunito ExtraBold", file = MEDIA .. "CharItemHeavy.ttf" },
  { key = "game", name = "Friz Quadrata, the game's own", file = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF" },
}
C.ITEM_FONT_DEFAULT = "bold" -- the Director's pick of the three (qr_01MA3DAT5J0SW9NNT11S83: "B", Nunito Bold)
C.ITEM_SIZE = { plate = 13, list = 14, sub = 12 } -- a plate's name, a list row's, an enchant's: one size each, never fitted

function C.itemFont()
  local want = C.settings().itemFont or C.ITEM_FONT_DEFAULT
  local default
  for _, c in ipairs(C.ITEM_FONTS) do
    if c.key == want then return c end
    if c.key == C.ITEM_FONT_DEFAULT then default = c end
  end
  return default or C.ITEM_FONTS[1]
end

-- How the game draws our text (the Director, 18 Dec: "some fonts like on the rep page don't look pixel perfect, they
-- look a little crispy or weird"). Our fonts carry no hints of their own: the game draws them at a whole-pixel height,
-- hinted up and down only, each letter stepped on a whole pixel, so the gaps between letters swing a pixel or two
-- ("In active", "sk ill", their shots); its own Friz Quadrata carries hints that hold it on the pixels. One of three,
-- switched in place (/ff charfont a|b|c), kept for the account (charPanel.charFont):
--   a  as before: the game's pixel text;
--   b  smooth: the game's vector text (Slug, the SLUG flag), each letter where the font puts it, as on the guild's site;
--   c  smooth, the page's small text (its body font) in the game's own Friz Quadrata, hinted for its pixels.
-- The game's own font (an item font picked in the header) keeps its pixels in every look. A client without Slug keeps
-- our fonts as before (C.noSlug).
C.CHAR_FONT_LOOKS = {
  { key = "a", name = "as before", flags = "" },
  { key = "b", name = "smooth", flags = "SLUG" },
  { key = "c", name = "smooth, the small text in the game's own font", flags = "SLUG", gameBody = true },
}
C.CHAR_FONT_DEFAULT = "b"
C.GAME_FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

function C.charFontLook(key)
  local want = key or C.settings().charFont or C.CHAR_FONT_DEFAULT
  local default
  for _, l in ipairs(C.CHAR_FONT_LOOKS) do
    if l.key == want then return l end
    if l.key == C.CHAR_FONT_DEFAULT then default = l end
  end
  return default or C.CHAR_FONT_LOOKS[1]
end

-- A font of ours set as the look has it: its file, its flags (only our own files take Slug), its shadow. A flag the
-- game won't take: our font as before; a file it won't load: the game's own.
function C.setFontLook(fo, rec)
  local look = C.charFontLook()
  local file, shadow = C.FONT[rec.kind], 0.85
  if rec.kind == "item" then file, shadow = rec.item.file, 1 end
  if rec.kind == "body" and look.gameBody then file = C.GAME_FONT end
  local flags = (file ~= C.GAME_FONT and file:sub(1, #MEDIA) == MEDIA) and look.flags or ""
  local ok, set = pcall(fo.SetFont, fo, file, rec.size, flags)
  if flags ~= "" and (not ok or set == false) then
    C.noSlug = true
    ok, set = pcall(fo.SetFont, fo, file, rec.size, "")
  end
  if not ok or set == false then pcall(fo.SetFont, fo, C.GAME_FONT, rec.size, "") end
  pcall(fo.SetShadowColor, fo, 0, 0, 0, shadow)
  pcall(fo.SetShadowOffset, fo, 1, -1)
end

-- Our fonts at a size, made once (CreateFont), each as the look has it; the game's own font if ours won't load.
-- "item": the item font picked; "bold": Nunito Bold always.
C.fonts, C.fontRecs = {}, {}
function C.font(kind, size)
  local name = kind == "heading" and "Heading" or kind == "bold" and "Bold" or "Body"
  local rec = { kind = kind == "item" and "item" or (kind == "heading" or kind == "bold") and kind or "body", size = size }
  if kind == "item" then
    rec.item = C.itemFont()
    name = "Item" .. rec.item.key:sub(1, 1):upper() .. rec.item.key:sub(2)
  end
  local key = name .. size
  if C.fonts[key] then return C.fonts[key] end
  local fo = try(CreateFont, "FantasyForceChar" .. key)
  if fo then
    C.fontRecs[key] = rec
    C.setFontLook(fo, rec)
  end
  C.fonts[key] = fo or GameFontHighlight
  return C.fonts[key]
end

-- The look switched: every font of ours set again in place, so every text on the page (every tab's, shown or not)
-- takes it at once; then the page is drawn again (widths change). Nothing made again, no reload.
function C.setCharFont(key)
  local look = C.charFontLook(key)
  C.settings().charFont = look.key ~= C.CHAR_FONT_DEFAULT and look.key or nil
  for k, rec in pairs(C.fontRecs) do C.setFontLook(C.fonts[k], rec) end
  pcall(C.refresh)
  return look
end

-- /ff charfont [a|b|c]
function C.fontCommand(rest)
  rest = str(rest):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local function others(on)
    local t = {}
    for _, l in ipairs(C.CHAR_FONT_LOOKS) do
      if l.key ~= on then t[#t + 1] = "/ff charfont " .. l.key .. ": " .. l.name end
    end
    return table.concat(t, "; ")
  end
  local known = false
  for _, l in ipairs(C.CHAR_FONT_LOOKS) do if l.key == rest then known = true end end
  local look = known and C.setCharFont(rest) or C.charFontLook()
  local line = "the character page's text: " .. look.key .. ", " .. look.name .. "."
  if look.flags ~= "" and C.noSlug then line = line .. " This client has no vector text, so it's drawn as before." end
  return line .. " " .. others(look.key) .. "."
end

-- The item font switched: every gear line takes it at its own size, then the gear is painted again. The same frames:
-- nothing made again, no reload.
C.itemTexts = {} -- { font string, size } of every gear line (C.slotParts)
function C.setItemFont(key)
  C.settings().itemFont = key ~= C.ITEM_FONT_DEFAULT and key or nil
  for _, t in ipairs(C.itemTexts) do t[1]:SetFontObject(C.font("item", t[2])) end
  pcall(C.drawGear)
end

function C.nextItemFont()
  local at = C.itemFont().key
  for i, c in ipairs(C.ITEM_FONTS) do
    if c.key == at then return C.ITEM_FONTS[i % #C.ITEM_FONTS + 1] end
  end
  return C.ITEM_FONTS[1]
end

function C.text(parent, kind, size, color, layer)
  local fs = parent:CreateFontString(nil, layer or "OVERLAY")
  fs:SetFontObject(C.font(kind, size))
  fs:SetJustifyH("LEFT")
  if color then fs:SetTextColor(color[1], color[2], color[3]) end
  return fs
end

local function tex(parent, layer, sub, path, blend)
  local t = parent:CreateTexture(nil, layer, nil, sub or 0)
  if path then t:SetTexture(path) end
  if blend then try(t.SetBlendMode, t, blend) end
  return t
end

-- A fade from c at alpha a to clear: "up" (a at the bottom), "down", "right" (a at the left) or "left". Its colour
-- changes only through setFade: a vertex colour on a fade sets all four corners alike, in the game, flattening the
-- fade into a hard-edged band.
local function setFade(t, c, a, way)
  local solid, clear = CreateColor and CreateColor(c[1], c[2], c[3], a), CreateColor and CreateColor(c[1], c[2], c[3], 0)
  local ok = solid and t.SetGradient and pcall(t.SetGradient, t, (way == "up" or way == "down") and "VERTICAL" or "HORIZONTAL",
    (way == "up" or way == "right") and solid or clear, (way == "up" or way == "right") and clear or solid)
  if not ok then t:SetColorTexture(c[1], c[2], c[3], a * 0.5) end
end

local function fadeTex(parent, layer, sub, c, a, way)
  local t = tex(parent, layer, sub, "Interface\\Buttons\\WHITE8X8")
  setFade(t, c, a, way)
  return t
end

-- A frame in the game's own framed look: its edge art (C.EDGES) size px a piece, a fill inset in from it; a plain fill
-- and 1 px edge where the client has no backdrops.
local function backdrop(f, edgeFile, size, fill, border, inset)
  local ok = f.SetBackdrop and pcall(f.SetBackdrop, f, { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = edgeFile,
    edgeSize = size, insets = { left = inset, right = inset, top = inset, bottom = inset } })
  if ok then
    try(f.SetBackdropColor, f, fill[1], fill[2], fill[3], fill[4] or 1)
    try(f.SetBackdropBorderColor, f, border[1], border[2], border[3], border[4] or 1)
  else
    ui.panel(f, { fill = fill, edge = border }, 0)
  end
  return f
end

local function framed(parent, edgeFile, size, fill, border, inset, kind)
  local f = x.newFrame(kind or "Frame", nil, parent, "BackdropTemplate") or x.newFrame(kind or "Frame", nil, parent)
  if not f then return nil end
  return backdrop(f, edgeFile, size, fill, border, inset)
end

-- Where text may go in a frame in the gold dialog edge: C.CLEAR in from where its art reaches (6.5 units at size 16).
C.INNER = math.ceil(6.5 + C.CLEAR)

-- A list longer than its place scrolls with the mouse wheel, 30 units a notch: clip cuts what's on it to its rectangle;
-- content (a frame in it) is put at anchor's top left (clip's if none), moved up by the scroll; content.length is how
-- far it runs down from there, and clip.view how much of it shows (clip's height if not given). clip.scrollTo(0)
-- puts it back to the top. One part for every scrolling list on the page.
function C.scrolls(clip, content, anchor)
  clip.content, clip.offset = content, 0
  try(clip.SetClipsChildren, clip, true)
  try(clip.EnableMouseWheel, clip, true)
  function clip.scrollTo(v)
    local view = clip.view or num(try(clip.GetHeight, clip), 400)
    local most = math.max(0, (content.length or 0) - view)
    clip.offset = math.max(0, math.min(most, num(v, 0)))
    content:ClearAllPoints()
    content:SetPoint("TOPLEFT", anchor or clip, "TOPLEFT", 0, clip.offset)
  end
  clip:SetScript("OnMouseWheel", function(self, delta) self.scrollTo(self.offset - num(delta, 0) * 30) end)
  clip.scrollTo(0)
  return clip
end

-- A frame's edge: a line of colour c, w thick, all round (on its own textures, OVERLAY).
local function edge(f, c, w, inset)
  inset = inset or 0
  local function line(p1, p2, horiz)
    local t = tex(f, "OVERLAY", 1, "Interface\\Buttons\\WHITE8X8")
    t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
    t:SetPoint(p1, f, p1, 0, 0)
    t:SetPoint(p2, f, p2, 0, 0)
    if horiz then t:SetHeight(w) else t:SetWidth(w) end
    if inset > 0 then
      t:ClearAllPoints()
      local dx, dy = (p1:find("LEFT") and inset or -inset), (p1:find("TOP") and -inset or inset)
      local ex, ey = (p2:find("LEFT") and inset or -inset), (p2:find("TOP") and -inset or inset)
      t:SetPoint(p1, f, p1, dx, dy)
      t:SetPoint(p2, f, p2, ex, ey)
    end
  end
  line("TOPLEFT", "TOPRIGHT", true)
  line("BOTTOMLEFT", "BOTTOMRIGHT", true)
  line("TOPLEFT", "BOTTOMLEFT", false)
  line("TOPRIGHT", "BOTTOMRIGHT", false)
end

local function quality(q)
  local c = type(q) == "number" and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
  local r, g, b = 1, 1, 1
  if type(c) == "table" and c.r then r, g, b = c.r, c.g, c.b
  elseif type(GetItemQualityColor) == "function" and type(q) == "number" then
    local rr, gg, bb = try(GetItemQualityColor, q)
    if rr then r, g, b = rr, gg, bb end
  end
  return ui.legible(r, g, b, C.INK.row)
end

local function classColor(class)
  local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  if type(c) == "table" and c.r then return { c.r, c.g, c.b } end
  return { 1, 1, 1 }
end

local function cursorX()
  local cx = try(GetCursorPosition)
  return num(cx, 0) / num(try(UIParent.GetEffectiveScale, UIParent), 1)
end

local function now() return num(try(GetTime), 0) end
-- Shared row hover visual: warm antique-gold wash + crisp 2 px left gold accent bar.
-- Defaults to the button's "HIGHLIGHT" layer (WoW toggles both on hover automatically); on a managed layer
-- (e.g. "BACKGROUND" for CharTabs list rows) both start hidden and the caller toggles r.hover / r.hoverEdge.
local function addRowHover(r, layer, sub)
  local H = C.HOVER
  local l, s = layer or "HIGHLIGHT", sub or 0
  local wash = tex(r, l, s, "Interface\\Buttons\\WHITE8X8")
  wash:SetAllPoints(r)
  wash:SetVertexColor(H.wash[1], H.wash[2], H.wash[3], H.wash[4])
  local edgeBar = tex(r, l == "HIGHLIGHT" and "HIGHLIGHT" or "BORDER", l == "HIGHLIGHT" and (s + 1) or 2,
    "Interface\\Buttons\\WHITE8X8")
  edgeBar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
  edgeBar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
  edgeBar:SetWidth(H.edgeW)
  edgeBar:SetVertexColor(H.edge[1], H.edge[2], H.edge[3], H.edge[4])
  if l ~= "HIGHLIGHT" then
    wash:Hide()
    edgeBar:Hide()
  end
  r.hover, r.hoverEdge = wash, edgeBar
  return wash, edgeBar
end

-- the page's drawing helpers, for the files after this one (CharSheet.lua, CharTabs.lua)
C.tex, C.fadeTex, C.setFade, C.framed, C.frameEdge, C.edge = tex, fadeTex, setFade, framed, backdrop, edge
C.addRowHover = addRowHover
C.quality, C.classColor, C.now, C.secret = quality, classColor, now, secret

-- --------------------------------------------------------------- the frame --
function C.make()
  if C.frame then return C.frame end
  local f = ui.makeChrome("CharPanel", "Character", C.W, C.H, true)
  if not f then return nil end
  f:SetFrameStrata("MEDIUM")
  try(f.SetToplevel, f, true)
  if ui and ui.addDropShadow then ui.addDropShadow(f, { pad = 26, oy = -5, alpha = 0.64 }) end
  C.frame = f
  if f.ffPortrait then ui.setPortrait(f, MEDIA .. "Icon") end
  C.grip = (ns.btnSkin and ns.btnSkin.addResizeGrip and ns.btnSkin.addResizeGrip(f, "charpanel", { legacyWinKey = "CharPanel" })) or ui.sizeGrip(f, "CharPanel")
  local page = x.newFrame("Frame", nil, f)
  page:SetPoint("TOPLEFT", f, "TOPLEFT", 6, C.TOP)
  page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 6)
  ui.panel(page, { fill = C.INK.page }, 0)
  C.page = page
  local pageH = C.H + C.TOP - 6
  local statsX = C.HERO_W + C.GEAR_W + 16
  C.statsX, C.pageH = statsX, pageH
  C.allSlots = {} -- both views' slots (C.slotParts)
  C.makeHeader(f)
  C.makeHero(page)
  C.makeGear(page, C.HERO_W + 8, -2, C.GEAR_W, pageH - 4)
  C.makeAround(page)
  C.makeStats(page, statsX, -2, C.W - 12 - statsX - 2, pageH - 4)
  C.makeTip(f)
  C.makeNote(f)
  C.makeSwap(f)
  for _, fn in ipairs(C.hooks.make) do C.hooked(fn, f, page) end
  C.applyView()
  local function syncOverlays()
    if try(InCombatLockdown) then return end
    pcall(C.syncUse)
    if type(C.syncSetsEquip) == "function" then pcall(C.syncSetsEquip) end
  end
  f:SetScript("OnShow", function()
    if not C.quiet then ff.panel.sound("IG_CHARACTER_INFO_OPEN", 839) end
    C.modelStale = true -- opened: your model as it is now
    pcall(C.refresh)
    pcall(C.drawCooldowns)
    syncOverlays()
  end)
  f:SetScript("OnHide", function()
    if not C.quiet then ff.panel.sound("IG_CHARACTER_INFO_CLOSE", 840) end
    C.closeSwap()
    C.hideCompare(GameTooltip)
    x.hideTooltip()
    C.hideTip(true)
    pcall(C.syncUse) -- the secure buttons go with it (in a fight they're hidden already: C.showUse)
    for _, fn in ipairs(C.hooks.hide) do C.hooked(fn) end
  end)
  f:SetScript("OnUpdate", function() pcall(C.guardCompare) end)
  if f.HookScript then
    f:HookScript("OnMouseDown", syncOverlays)
    f:HookScript("OnDragStart", syncOverlays)
  end
  -- Escape (our own button, bound while the page shows) closes a popup or tip before the page
  ui.closeOnEscape(f, true, function() if not C.closeLayer() then f:Hide() end end)
  return f
end

-- The header band beside the window's portrait: the gear's view switch, and the switch that opens the panel with the
-- game's character window.
function C.makeHeader(f)
  local rawClose = f.CloseButton
  local closeBtn = x.newFrame("Button", nil, f)
  if closeBtn then
    closeBtn:SetSize(20, 20)
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -2)
    closeBtn:SetScript("OnClick", function() f:Hide() end)
    ui.tip(closeBtn, "Close", "Close Character Panel.")
    if ns.btnSkin and type(ns.btnSkin.skinClose) == "function" then
      ns.btnSkin.skinClose(closeBtn)
    else
      local lbl = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
      lbl:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
      lbl:SetText("X")
      closeBtn.labelText = lbl
    end
    local baseLvl = num(try(f.GetFrameLevel, f), 1)
    local nineLvl = f.NineSlice and num(try(f.NineSlice.GetFrameLevel, f.NineSlice), 0) or 0
    local prevCloseLvl = rawClose and num(try(rawClose.GetFrameLevel, rawClose), 0) or 0
    try(closeBtn.SetFrameLevel, closeBtn, math.max(baseLvl + 15, nineLvl + 15, prevCloseLvl + 5))
    if rawClose and rawClose ~= closeBtn then rawClose:Hide() end
    f.CloseButton = closeBtn
    C.closeButton = closeBtn
    if type(f.ffChrome) == "table" then
      local replaced = false
      for i = 1, #f.ffChrome do
        if f.ffChrome[i] == rawClose then
          f.ffChrome[i] = closeBtn
          replaced = true
          break
        end
      end
      if not replaced then f.ffChrome[#f.ffChrome + 1] = closeBtn end
    end
  end
  local b = ui.toggleIcon(f, 20, function(t) t:SetTexture("Interface\\Icons\\INV_Chest_Cloth_17") end,
    "Open with your character window",
    function() return C.settings().withCharacter and "On: it opens beside the game's character window. Click: off."
      or "Off. Click: it opens beside the game's character window (C) too." end,
    function() C.setWithCharacter(not C.settings().withCharacter) end)
  if b then b:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -30) end
  C.autoButton = b
  -- an icon showing the view it switches to, as the Bank tab's switch (your class's circle: round the hero; a note:
  -- the list)
  local v = ui.iconButton(f, C.VIEW_ICONS.list, 20, function() return C.VIEW_NAMES[C.otherView()] end,
    function()
      return (C.otherView() == "list" and "Your gear as a list, with item levels." or
        "Your gear round your hero, as the game's character window has it.") .. " Kept for this character."
    end, function(self)
      C.setView(C.otherView())
      local onEnter = self:GetScript("OnEnter")
      if onEnter then onEnter(self) end
    end)
  if v then v:SetPoint("TOPRIGHT", f, "TOPRIGHT", -44, -30) end
  C.switchButton = v
  -- the item font: a click goes on to the next (C.ITEM_FONTS), the page redrawn in place
  local t = ui.iconButton(f, "Interface\\Icons\\INV_Misc_Book_09", 20,
    function() return "Item names: " .. C.itemFont().name end,
    function() return "Click: " .. C.nextItemFont().name .. ". For all your characters." end,
    function(self)
      C.setItemFont(C.nextItemFont().key)
      local onEnter = self:GetScript("OnEnter")
      if onEnter then onEnter(self) end
    end)
  if t then t:SetPoint("TOPRIGHT", f, "TOPRIGHT", -72, -30) end
  C.itemFontButton = t
  -- compact dark-gold Report Bug button in the top-left grey header bar, clear of the portrait crest and Key controls
  if type(ns.rpBugReport) == "table" and type(ns.rpBugReport.attachCharPanelButton) == "function" then
    C.bugButton = ns.rpBugReport.attachCharPanelButton(f)
  end
end

-- ------------------------------------------------------------- the views --
-- The gear's two views, kept per character: round the hero (as the game's own character window; the first) or the
-- list. Switched in place, no reload: the hero moves and takes the view's size, and the other view's slots hide.
C.VIEW_NAMES = { around = "Around the hero", list = "List" }
C.VIEW_ICONS = { list = "Interface\\Icons\\INV_Misc_Note_01" }

function C.view()
  return C.settings().views[x.readName()] == "list" and "list" or "around"
end

function C.otherView() return C.view() == "list" and "around" or "list" end

function C.setView(v)
  C.settings().views[x.readName()] = v == "list" and "list" or nil
  C.applyView()
end

function C.applyView()
  if not C.frame then return end
  local A, list = C.AROUND, C.view() == "list"
  if list then C.placeHero(2, -2, C.HERO_W, C.pageH - 4)
  else C.placeHero(C.heroX(), -2, A.boxW, C.aroundCardH()) end
  -- another side tab's page shows (CharTabs.lua): neither view
  local here = not C.tab or C.tab() == "character"
  if list and here then C.gearView:Show() else C.gearView:Hide() end
  if not list and here then C.aroundView:Show() else C.aroundView:Hide() end
  C.hideTip(true)
  C.closeSwap()
  local b = C.switchButton
  if b then
    if list then
      ui.classTexture(b.icon, C.class())
      ui.classTexture(b.hl, C.class())
    else
      for _, t in ipairs({ b.icon, b.hl }) do
        t:SetTexture(C.VIEW_ICONS.list)
        try(t.SetTexCoord, t, 0, 1, 0, 1)
      end
    end
  end
  pcall(C.drawCursor)
  pcall(C.syncUse)
end

-- ---------------------------------------------------------------- the hero --
-- The hero page: the name, then the character full length against its race's painting, lit and dressed in its spec's
-- colours and effects, with its RP voice's mood. The 3D model is the game's (a model frame of ours, SetUnit "player");
-- every model call goes through pcall, so a client without one only loses that touch.
-- The animations it can play, Idle (the calm one, the default) first: the model's animation (the game's
-- AnimationData ids, which the model frame's SetAnimation plays; Ready takes the stance for what's in the hands), its
-- picture (a game icon that shows it), the emote Hero View does in the world, and for an emote, how long it plays
-- before the calm stance between (the one named by `between`, else standing), coming again C.POSE_AGAIN seconds
-- after it started. A stance with a `beat` holds its anim, the beat played over `beatFor` seconds at the pick and as
-- often as an emote, where the model has it. The picker shows only those the model has (HasAnimation).
-- Casting is a mage's cast (the Director, 17 Dec: "casting doesn't seem to play the cast animation like we do when
-- casting mage spells either, it's more of the cast for hearthstone? do we have both?"): the hands held to cast
-- (ReadySpellDirected, 51), the spell let go (SpellCastDirected, 53); the hearthstone's arms-wide stance
-- (ReadySpellOmni, 52) is Channelling. Ids from the game's AnimationData (wow.tools' list, via wow.export's AnimMapper).
C.POSES = {
  { key = "idle", name = "Idle", anim = 0, icon = "Interface\\Icons\\Spell_Holy_DivineSpirit" },
  { key = "ready", name = "Ready", ready = true, icon = "Interface\\Icons\\Ability_Warrior_OffensiveStance" },
  { key = "casting", name = "Casting", anim = 51, beat = 53, beatFor = 1, icon = "Interface\\Icons\\Spell_Fire_FlameBolt",
    glow = 1.5 },
  { key = "channelling", name = "Channelling", anim = 52, icon = "Interface\\Icons\\Spell_Holy_SearingLight", glow = 1.5 },
  { key = "roar", name = "Battle roar", anim = 55, icon = "Interface\\Icons\\Ability_Warrior_BattleShout", emote = "ROAR",
    once = 2, between = "ready" },
  { key = "salute", name = "Salute", anim = 113, icon = "Interface\\Icons\\INV_BannerPVP_01", emote = "SALUTE", once = 2.2 },
  { key = "flex", name = "Flex", anim = 82, icon = "Interface\\Icons\\Spell_Nature_Strength", emote = "FLEX", once = 2.5 },
  { key = "cheer", name = "Cheer", anim = 68, icon = "Interface\\Icons\\INV_Drink_05", emote = "CHEER", once = 2.5 },
  { key = "laugh", name = "Laugh", anim = 70, icon = "Interface\\Icons\\Spell_Magic_PolymorphChicken", emote = "LAUGH", once = 2.5 },
  { key = "dance", name = "Dance", anim = 69, icon = "Interface\\Icons\\INV_Misc_Drum_01", emote = "DANCE" },
  { key = "kneel", name = "Kneel", anim = 115, icon = "Interface\\Icons\\Spell_Holy_PrayerOfHealing", emote = "KNEEL" },
  { key = "sit", name = "Sit", anim = 97, icon = "Interface\\Icons\\Spell_Misc_Food", emote = "SIT" },
}
C.POSE_AGAIN = 8
C.HERO = { facing = 0.45, pitch = -0.12, zoom = 1, minZoom = 0.78, maxZoom = 1.2 }
-- The model frame's place in the hero's box, and where the model's feet stand in it: the game frames a player's
-- model to its own height, centred in the frame, so its soles sit C.FEET of the frame's height below the middle at
-- zoom 1, nearer the middle as the camera goes back (SetCamDistanceScale), further as it comes in. Measured on the
-- Director's screenshot (17 Dec): a troll at zoom 1, soles 151 px below the middle of a 393 px frame, its head as far
-- above. The shadow and the haze sit there.
C.MODEL_INSET = { side = 8, top = 8, bottom = 26 }
C.FEET = 0.384
-- how strong the added light is (rays, glow, bursts, particles): soft and subdued, never a glare (the Director, 17 Dec:
-- "soft subdued heroic paintings not hyper hdr")
C.SOFT = 0.6
-- the game's stances by what's in the hands: a two-hander, a one-hander, nothing
C.READY = { ["2h"] = 27, weapon = 26, none = 25 }

-- This character's hero settings (the animation picked, the zoom, the backdrop), kept per character.
function C.heroState()
  local s = C.settings()
  if type(s.hero) ~= "table" then s.hero = {} end
  local me = x.readName()
  if type(s.hero[me]) ~= "table" then s.hero[me] = {} end
  local h = s.hero[me]
  -- the old click-through pose: it wrote "ready" for everyone as its default, so only another one was picked
  if h.pose ~= nil then
    if h.anim == nil and h.pose ~= "ready" and C.poseOf(h.pose) then h.anim = h.pose end
    h.pose = nil
  end
  h.zoom = math.max(C.HERO.minZoom, math.min(C.HERO.maxZoom, num(h.zoom, C.HERO.zoom)))
  return h
end

function C.poseOf(key)
  for i, p in ipairs(C.POSES) do if p.key == key then return p, i end end
  return nil
end

-- The animation picked for this character (Idle when none).
function C.pose()
  local p, i = C.poseOf(C.heroState().anim or "idle")
  if p then return p, i end
  return C.POSES[1], 1
end

-- The one on the hero now: the picker's, while the mouse is on one of its choices.
function C.shownPose() return C.previewing or C.pose() end

-- Picks an animation for this character (Idle, the default, keeps nothing) and plays it at once.
function C.setPose(key)
  if not C.poseOf(key) then return end
  local was = C.shownPose()
  C.heroState().anim = key ~= "idle" and key or nil
  C.previewing = nil
  C.applyPose(C.shownPose() ~= was)
end

-- The picker's choice under the mouse on the hero (nil: the picked one again), started only when what shows changes:
-- picking or leaving the one already playing goes on with it, never back to its first frame.
function C.preview(p)
  local was = C.shownPose()
  C.previewing = p
  if C.shownPose() ~= was then C.playPose() end
end

-- The hero page is made once, without a size: C.placeHero puts it where the view has it, at the view's size.
-- The hero's card, the page's centrepiece, top to bottom (the Director, 17 Dec: "let's put the 'troll mage and health
-- stats at the bottom and have the 3d view in the middle of the title and the level"): the name in the gold heading
-- font on the game's gold-edged dialog plate, the class's crest in a gold ring beside it and the RP voice's epithet
-- under it; the painting with the 3D hero; then at its foot level, race and class (the class in its colour), the guild
-- rank on its own line with the gear score at its right, over durability (the Director, 23 Dec: "let's show our gear
-- score on our character panel somewhere with the other states. Maybe above durability if there's room"), and health,
-- mana, item level and durability as small framed figures (C.layFigures). The card sits on a warm plate in a gold
-- frame, apart from the slots round it. Every line of it sits clear of the frames' gold (C.CLEAR): C.HERO_PAD in from
-- the card's sides, the figures C.FIG_UP above its foot.
C.BANNER_H, C.HERO_PAD, C.FIG_H, C.NAME_X = 62, 16, 42, 64
-- the foot's height (the tallest that leaves the 3D view most of the card round the hero); the figures up from the
-- card's foot; the line down from the 3D view
C.FOOT_H, C.FIG_UP, C.LINE_DOWN = 126, 11, 6
C.FIG_GAP, C.FIG_IN = 6, 6 -- between the figures; their text in from their sides

-- A figure: its number in its colour over its name, in the game's tooltip frame. C.sizeFigure gives it its width.
function C.makeFigure(hero)
  local fig = framed(hero, C.EDGES.tooltip, 10, C.INK.well, C.INK.rim, 2)
  fig:SetHeight(C.FIG_H)
  -- the two lines (13 and 10 high) centred in the frame, clear of its edge
  fig.value = C.text(fig, "bold", 13, C.INK.text)
  fig.value:SetPoint("BOTTOM", fig, "CENTER", 0, -1.5)
  fig.label = C.text(fig, "bold", 10, C.INK.quiet)
  fig.label:SetPoint("TOP", fig.value, "BOTTOM", 0, 0)
  for _, t in ipairs({ fig.value, fig.label }) do
    t:SetJustifyH("CENTER")
    try(t.SetWordWrap, t, false)
  end
  return fig
end

function C.sizeFigure(fig, w)
  fig:SetWidth(w)
  fig.value:SetWidth(w - 2 * C.FIG_IN)
  fig.label:SetWidth(w - 2 * C.FIG_IN)
end

function C.makeHero(page)
  local hero = x.newFrame("Frame", nil, page)
  C.hero = hero
  local card = tex(hero, "BACKGROUND", -7, "Interface\\Buttons\\WHITE8X8")
  card:SetVertexColor(C.INK.card[1], C.INK.card[2], C.INK.card[3], 1)
  card:SetAllPoints(hero)
  local banner = framed(hero, C.EDGES.gold, 16, { 0.03, 0.024, 0.018, 0.96 }, { 1, 0.86, 0.5, 1 }, 4)
  banner:SetPoint("TOPLEFT", hero, "TOPLEFT", 0, 0)
  banner:SetPoint("TOPRIGHT", hero, "TOPRIGHT", 0, 0)
  banner:SetHeight(C.BANNER_H)
  hero.banner = banner
  hero.crest = tex(banner, "ARTWORK", 0)
  hero.crest:SetSize(34, 34)
  hero.crest:SetPoint("LEFT", banner, "LEFT", 16, 0)
  hero.crestRing = tex(banner, "ARTWORK", 1, "Interface\\Common\\GoldRing")
  hero.crestRing:SetSize(44, 44)
  hero.crestRing:SetPoint("CENTER", hero.crest, "CENTER", 0, 0)
  hero.name = C.text(banner, "heading", 24, C.INK.gold)
  try(hero.name.SetWordWrap, hero.name, false)
  hero.epithet = C.text(banner, "heading", 11, { 0.86, 0.72, 0.46 })
  try(hero.epithet.SetWordWrap, hero.epithet, false)
  hero.epithet:SetPoint("TOPLEFT", hero.name, "BOTTOMLEFT", 1, 0)
  hero.line = C.text(hero, "body", 13, C.INK.text)
  try(hero.line.SetWordWrap, hero.line, false)
  hero.line:SetPoint("TOPLEFT", hero, "BOTTOMLEFT", C.HERO_PAD, C.FOOT_H - C.LINE_DOWN)
  hero.rank = C.text(hero, "body", 12, C.INK.quiet)
  try(hero.rank.SetWordWrap, hero.rank, false)
  -- level with the middle of the gear score beside it
  hero.rank:SetPoint("LEFT", hero, "BOTTOMLEFT", C.HERO_PAD, C.FIG_UP + C.FIG_H + C.FIG_GAP + C.FIG_H / 2)
  -- the figures: health, mana, item level and durability, all in the bold item font at one size (four side by side
  -- leave no room for a name beside its number round the hero). The fourth, durability, lists the worn items' on its
  -- hover (C.duraTip).
  hero.figs = {}
  for i = 1, 4 do hero.figs[i] = C.makeFigure(hero) end
  hero.dura = hero.figs[4]
  try(hero.dura.EnableMouse, hero.dura, true)
  hero.dura:SetScript("OnEnter", function(self) pcall(C.duraTip, self) end)
  hero.dura:SetScript("OnLeave", x.hideTooltip)
  -- the gear score, a figure like them over the last one (C.layScore), under the level line, which keeps the card's
  -- whole width; its hover what it's made of (C.scoreTip)
  local score = C.makeFigure(hero)
  score.label:SetText("gear score")
  try(score.EnableMouse, score, true)
  score:SetScript("OnEnter", function(self) pcall(C.scoreTip, self) end)
  score:SetScript("OnLeave", x.hideTooltip)
  score:Hide()
  hero.score = score

  local box = x.newFrame("Frame", nil, hero)
  box:SetPoint("TOPLEFT", hero, "TOPLEFT", 0, -C.BANNER_H)
  box:SetPoint("BOTTOMRIGHT", hero, "BOTTOMRIGHT", 0, C.FOOT_H)
  C.box = box
  -- behind the model: the painting, its fog, the spec's rays and glow, the rune ring, the floor's shadow
  box.art = tex(box, "BACKGROUND", -8)
  box.art:SetAllPoints(box)
  -- the backdrop shown before, fading out over the new one (C.showBackdrop)
  box.artWas = tex(box, "BACKGROUND", -7)
  box.artWas:SetAllPoints(box)
  box.artWas:Hide()
  box.grade = tex(box, "BACKGROUND", -6, "Interface\\Buttons\\WHITE8X8")
  box.grade:SetAllPoints(box)
  -- a soft haze round the feet only, in the painting's air (its colour set as a fade, C.drawHero)
  box.haze = fadeTex(box, "BACKGROUND", -5, { 1, 1, 1 }, 0.25, "up")
  box.haze:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 0, 0)
  box.haze:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 0, 0)
  local fx = ns.favorsFx and ns.favorsFx.MEDIA or MEDIA
  -- everything drawn over the painting stays inside the box: what's on frames of its own is clipped where the game can
  -- (SetClipsChildren), and the rays are cut to the box (C.placeHero)
  try(box.SetClipsChildren, box, true)
  box.rays = tex(box, "BORDER", 0, fx .. "FavorRays", "ADD")
  box.rays:SetAllPoints(box)
  box.glow = tex(box, "BORDER", 1, fx .. "FavorGlow", "ADD")
  box.glow:SetPoint("CENTER", box, "CENTER", 0, 4)
  box.burst = tex(box, "BORDER", 2, fx .. "FavorRing", "ADD")
  box.burst:SetPoint("CENTER", box, "CENTER", 0, 10)
  box.burst:Hide()
  box.runes = tex(box, "ARTWORK", 0, MEDIA .. "CharRunes", "ADD")
  box.floor = tex(box, "ARTWORK", 1, fx .. "FavorGlow")
  box.floor:SetVertexColor(0, 0, 0, 0.8)
  -- the vignette: dark edges, darker at the foot
  local black = { 0, 0, 0 }
  box.vTop = fadeTex(box, "ARTWORK", 3, black, 0.7, "down")
  box.vTop:SetPoint("TOPLEFT") box.vTop:SetPoint("TOPRIGHT")
  box.vBottom = fadeTex(box, "ARTWORK", 3, black, 0.85, "up")
  box.vBottom:SetPoint("BOTTOMLEFT") box.vBottom:SetPoint("BOTTOMRIGHT")
  box.vLeft = fadeTex(box, "ARTWORK", 3, black, 0.65, "right")
  box.vLeft:SetPoint("TOPLEFT") box.vLeft:SetPoint("BOTTOMLEFT")
  box.vRight = fadeTex(box, "ARTWORK", 3, black, 0.65, "left")
  box.vRight:SetPoint("TOPRIGHT") box.vRight:SetPoint("BOTTOMRIGHT")
  -- the backdrop darker away from the figure (C.DARKEN): over all of it drawn on the box (the painting, its light and
  -- rays, the runes, the fades), so every pixel of it is only scaled; under the particles, the model, the rim and the
  -- buttons
  box.darken = tex(box, "ARTWORK", 7, MEDIA .. "CharFalloff")
  box.darken:SetVertexColor(0, 0, 0, 1)
  box.darken:SetAllPoints(box)
  box.darken:SetAlpha(1 - C.darken())
  -- the particles behind the model
  box.back = x.newFrame("Frame", nil, box)
  box.back:SetAllPoints(box)
  -- the model
  C.makeModel(box)
  -- in front of the model: particles and mist round the feet, then the gold frame and the buttons
  box.front = x.newFrame("Frame", nil, box)
  box.front:SetAllPoints(box)
  try(box.front.SetFrameLevel, box.front, num(try(box.GetFrameLevel, box), 1) + 6)
  box.mist = {}
  for i = 1, 2 do box.mist[i] = tex(box.front, "ARTWORK", 0, MEDIA .. "CharWisp") end
  local rim = x.newFrame("Frame", nil, box)
  rim:SetAllPoints(box)
  try(rim.SetFrameLevel, rim, num(try(box.GetFrameLevel, box), 1) + 8)
  edge(rim, { 0.12, 0.09, 0.04, 1 }, 1, 0)
  edge(rim, C.INK.gold, 2, 1)
  edge(rim, { 0.62, 0.5, 0.26, 0.9 }, 1, 3)
  box.rim = rim
  -- the hero's card framed whole in the game's gold dialog edge, its corners the dialog's gold corners
  local frame = framed(hero, C.EDGES.gold, 16, { 0, 0, 0, 0 }, { 1, 0.86, 0.5, 1 }, 4)
  frame:SetAllPoints(hero)
  try(frame.SetFrameLevel, frame, num(try(box.GetFrameLevel, box), 1) + 9)
  hero.frame = frame
  -- the animation picker (C.makePicker), under the rim's buttons
  C.makePicker(box)
  -- the buttons: the animation (its picture; a click opens the picker), Hero View, the backdrop
  C.poseButton = ui.iconButton(rim, C.POSES[1].icon, 26, function() return "Animation: " .. C.pose().name end,
    "Click: choose how your hero moves. Kept for this character.", function(self)
      C.togglePicker()
      x.hideTooltip()
    end)
  if C.poseButton then
    C.picker.spec.from = C.poseButton
    C.poseButton:SetPoint("TOPRIGHT", rim, "TOPRIGHT", -10, -10)
    -- the game's item-button frame round it
    local f = tex(C.poseButton, "OVERLAY", 0, "Interface\\Buttons\\UI-Quickslot2")
    f:SetPoint("CENTER", C.poseButton, "CENTER", 0, -1)
    f:SetSize(46, 46)
  end
  C.viewButton = ui.iconButton(rim, "Interface\\Icons\\Spell_Holy_MindVision", 26, "Hero View", function()
    if try(InCombatLockdown) then return "Not in a fight." end
    return "See your character in the world, in the game's own light: the interface hides and the camera turns to you. "
      .. "A click, Escape, moving or a fight brings everything back as it was."
  end, function() C.heroView(true) end)
  if C.viewButton then C.viewButton:SetPoint("TOPRIGHT", rim, "TOPRIGHT", -10, -42) end
  -- the backdrop, for a race with more than one place (C.drawHero shows it): a click goes to the next
  C.backdropButton = ui.iconButton(rim, "Interface\\Icons\\INV_Misc_Map_01", 26,
    function() return "Backdrop: " .. C.backdrop().name end,
    function()
      local list = C.backdrops()
      local _, i = C.backdrop()
      return "Click: " .. list[i % #list + 1].name .. ". Kept for this character."
    end, function(self)
      C.nextBackdrop()
      local onEnter = self:GetScript("OnEnter")
      if onEnter then onEnter(self) end
    end)
  if C.backdropButton then C.backdropButton:SetPoint("TOPRIGHT", rim, "TOPRIGHT", -10, -74) end
  -- the particles
  C.parts = { list = {}, clock = 0, spawn = 0 }
  hero:SetScript("OnUpdate", function(_, elapsed) pcall(C.heroTick, elapsed or 0) end)
end

-- The hero page at (l, t) on the page, w by h: the name's plate, the box, the foot; everything in the box sized to it
-- (the painting cut to the box's shape, the rays' fan centred a little below its top as if 1.5 times its width).
function C.placeHero(l, t, w, h)
  local hero, box = C.hero, C.box
  hero:ClearAllPoints()
  hero:SetPoint("TOPLEFT", C.page, "TOPLEFT", l, t)
  hero:SetSize(w, h)
  local pad = C.HERO_PAD
  hero.name:SetWidth(w - C.NAME_X - pad)
  hero.line:SetWidth(w - 2 * pad)
  C.heroW = w
  C.layFigures() -- and the rank's width, beside the gear score
  local bw, bh = w, h - C.BANNER_H - C.FOOT_H
  C.boxW, C.boxH = bw, bh
  box.haze:SetHeight(bh * 0.24)
  local span = bw * 1.5
  box.rays:SetTexCoord(0.5 - bw / 2 / span, 0.5 + bw / 2 / span, 0.5 - bh * 0.18 / span, 0.5 + bh * 0.82 / span)
  box.glow:SetSize(bw * 0.7, bh * 0.6)
  box.runes:SetSize(bw * 0.72, bw * 0.2)
  box.floor:SetSize(bw * 0.62, 46)
  C.placeGround()
  for _, pk in ipairs(C.radials) do if pk:IsShown() then C.placeRadial(pk) end end
  box.vTop:SetHeight(bh * 0.22)
  box.vBottom:SetHeight(bh * 0.2)
  box.vLeft:SetWidth(bw * 0.2)
  box.vRight:SetWidth(bw * 0.2)
  for _, m in ipairs(box.mist) do m:SetSize(bw * 0.7, 70) end
  local a = bw / bh
  for _, t in ipairs({ box.art, box.artWas }) do
    if a > C.ART_ASPECT then
      local f = C.ART_ASPECT / a
      t:SetTexCoord(0, 1, (1 - f) / 2, (1 + f) / 2)
    else
      local f = a / C.ART_ASPECT
      t:SetTexCoord((1 - f) / 2, (1 + f) / 2, 0, 1)
    end
  end
end

-- Round the hero: the hero's card runs from the page's top to a gutter above the weapons' band (the painting cut to
-- the box's shape); the hero sits midway between the slots' columns.
function C.aroundCardH()
  local A = C.AROUND
  return C.pageH - A.margin - A.plateH - C.GUTTER - 2 -- the card's top is 2 down the page
end
-- Round the hero, left to right: a column of plates, a gutter, the hero's card, a gutter, a column, a gutter before
-- the stats column. A column's width, and where the card starts.
function C.sideW() return floor((C.statsX - 2 - 3 * C.GUTTER - C.AROUND.boxW) / 2) end
function C.heroX() return 2 + C.sideW() + C.GUTTER end

-- Where the model's feet stand, up from the box's foot, at this character's zoom (C.FEET); the shadow, the rune ring
-- and the mist are put there, so the hero stands on the ground in every race's model and at every zoom.
function C.feetUp()
  local ins = C.MODEL_INSET
  local mh = (C.boxH or 0) - ins.top - ins.bottom
  return ins.bottom + mh / 2 - C.FEET * mh / C.heroState().zoom
end

function C.placeGround()
  local box = C.box
  if not (box and C.boxH) then return end
  local up = C.feetUp()
  C.feetAt = up
  box.floor:ClearAllPoints()
  box.floor:SetPoint("CENTER", box, "BOTTOM", 0, up)
  box.runes:ClearAllPoints()
  box.runes:SetPoint("CENTER", box, "BOTTOM", 0, up + 2)
end

-- The model: a dress-up model shows what you wear and can draw your weapons; a plain player model if not. Named, so
-- a /run line can ask it (FantasyForceCharModel:HasAnimation(124)).
function C.makeModel(box)
  local m
  for _, kind in ipairs({ "DressUpModel", "PlayerModel" }) do
    local ok, made = pcall(CreateFrame, kind, "FantasyForceCharModel", box)
    if ok and made then m = made break end
  end
  if not m then return nil end
  local ins = C.MODEL_INSET
  m:SetPoint("TOPLEFT", box, "TOPLEFT", ins.side, -ins.top)
  m:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -ins.side, ins.bottom)
  try(m.SetFrameLevel, m, num(try(box.GetFrameLevel, box), 1) + 3)
  try(m.EnableMouse, m, true)
  try(m.EnableMouseWheel, m, true)
  -- an item held and dropped (or clicked) on the hero goes on where the game puts it
  m:SetScript("OnMouseDown", function(_, button)
    if C.cursorItem() then return end
    if button ~= "RightButton" then C.drag = { x = cursorX(), facing = C.facing or C.HERO.facing } end
  end)
  m:SetScript("OnMouseUp", function()
    if not C.drag and C.cursorItem() then C.act(C.dropOn, nil) return end
    C.drag = nil
    C.returnAt = now() + 1.2
  end)
  m:SetScript("OnReceiveDrag", function() C.act(C.dropOn, nil) end)
  m:SetScript("OnMouseWheel", function(_, delta)
    local s = C.heroState()
    s.zoom = math.max(C.HERO.minZoom, math.min(C.HERO.maxZoom, s.zoom - num(delta, 0) * 0.05))
    pcall(m.SetCamDistanceScale, m, s.zoom)
    C.placeGround()
  end)
  -- no hover on it: no tip, no highlight (the Director, 17 Dec: "let's remove the hover over when hoving in the 3d
  -- view also"); drag, wheel and drop as ever
  C.model = m
  return m
end

-- The model is set (SetUnit, which the game answers by loading it afresh: a blank frame, then the model, its
-- animation from the start) only when how you look really changed: the page opening, a piece of gear, the outfit, the
-- game saying the model changed (C.modelStale, set by those events). A refresh for a stat, an aura, item data or a
-- bag, the backdrop's switch, the mouse: never (the Director, 17 Dec: "I was seeing our 3d view in the character
-- panel flashing weird": every refresh set it again).
C.modelStale = true

-- Light, fog and pose on the model: a warm key light from low in front, the spec's colour all round (one light is all
-- a model frame has), the painting's colour as a light fog; set afresh, the pose's animation, weapons drawn, the camera
-- and its turn.
function C.dressModel()
  local m = C.model
  if not m then return end
  local look = C.look()
  if C.modelStale then
    C.modelStale = false
    pcall(m.SetUnit, m, "player")
    pcall(m.SetSheathed, m, false)
    pcall(m.SetPortraitZoom, m, 0)
    pcall(m.SetCamDistanceScale, m, C.heroState().zoom)
    pcall(m.SetPosition, m, 0, 0, 0)
    C.facing = C.facing or C.HERO.facing
    pcall(m.SetFacing, m, C.facing)
    pcall(m.SetPitch, m, C.HERO.pitch)
    C.playPose()
  end
  local key, tint, mood = look.mood.key or { 1, 0.86, 0.66 }, look.fx.tint, look.mood
  local pose = C.pose()
  local amb = (pose.glow or 1) * (mood.ambient or 0.55)
  local lit = false
  if type(CreateVector3D) == "function" and type(CreateColor) == "function" then
    lit = pcall(m.SetLight, m, true, { omnidirectional = false, point = CreateVector3D(-0.55, 0.3, -0.45),
      ambientIntensity = amb, ambientColor = CreateColor(tint[1], tint[2], tint[3]),
      diffuseIntensity = mood.keyPower or 1.1, diffuseColor = CreateColor(key[1], key[2], key[3]) })
  end
  if not lit then
    pcall(m.SetLight, m, true, false, -0.55, 0.3, -0.45, amb, tint[1], tint[2], tint[3], mood.keyPower or 1.1, key[1], key[2], key[3])
  end
  C.modelFog(look.art)
end

-- The painting's air on the model only far off, a breath of it: near, it milked the hero over.
function C.modelFog(art)
  local m = C.model
  if not m then return end
  local fog = art.fog
  pcall(m.SetFogColor, m, fog[1], fog[2], fog[3])
  pcall(m.SetFogNear, m, 12)
  pcall(m.SetFogFar, m, 60)
end

function C.readyAnim()
  for _, r in ipairs(C.gear()) do
    if r.key == "mainhand" then return C.READY[r.item and r.kind or "none"] or C.READY.weapon end
  end
  return C.READY.none
end

function C.animOf(p)
  if p.ready then return C.readyAnim() end
  return p.anim
end

-- Whether the model plays an animation: the game's answer (HasAnimation); yes when it can't say.
function C.hasAnim(id)
  local m = C.model
  if not (m and m.HasAnimation) then return true end
  local ok, h = pcall(m.HasAnimation, m, id)
  return not ok or h == nil or h and true or false
end

-- The animation shown starts again from its beginning (an emote's clock too, C.heroTick); a stance with a beat the
-- model has starts on the beat.
function C.playPose()
  local m, pose = C.model, C.shownPose()
  if not m then return end
  C.poseBeat = pose.beat and C.hasAnim(pose.beat) and pose.beat or nil
  pcall(m.SetAnimation, m, C.poseBeat or C.animOf(pose))
  C.poseClock, C.poseRest = 0, false
end

-- The picked animation on the hero, its icon on the button and its light, without making the model again; replay
-- false: what plays goes on (it was already the one shown).
function C.applyPose(replay)
  local p = C.pose()
  local b = C.poseButton
  if b then b.icon:SetTexture(p.icon) b.hl:SetTexture(p.icon) end
  if C.picker then C.markPicker() end
  if C.lookNow and C.box then C.glowAlpha() end
  if replay ~= false then C.playPose() end
end

-- The animations this model has: the game's answer (HasAnimation) for each; all of them while it has none to give
-- (the model not loaded yet) or can't say.
function C.posesFor()
  local m, out, any = C.model, {}, false
  for _, p in ipairs(C.POSES) do
    local has = true
    if m and m.HasAnimation then
      local ok, h = pcall(m.HasAnimation, m, C.animOf(p))
      if ok and h ~= nil then has = h and true or false end
    end
    if has then any = true end
    out[#out + 1] = { pose = p, has = has }
  end
  local list = {}
  for _, o in ipairs(out) do if o.has or not any then list[#list + 1] = o.pose end end
  return list
end

-- --------------------------------------------------------------- the radials --
-- One small icon over the hero that opens a radial round the hero (the House's in-game tools: one icon, an animated
-- radial, each choice its own picture): each choice its picture in a gold ring with its name inside the ring, the current one
-- marked with the game's glowing ring. A click picks it and closes; a click beside them, the icon again or Escape
-- closes it. It opens from the icon, the choices fanning out to their places on a ring round the hero (C.PICK.open
-- seconds, eased with a little overshoot, each a moment after the one before), and folds back into the icon when it
-- closes. One part for every radial on the hero (the animations, the equipment sets):
--   spec = { from = the icon (a frame), choices = function() -> { { key, icon, name }... }, current = function() ->
--   the current key, pick = function(choice), hover = function(choice or nil) (optional), as = the field each choice's
--   button keeps it in besides .choice (optional) }
C.PICK = { open = 0.24, close = 0.14, stagger = 0.014, icon = 34, ring = 46, shade = 0.62 }
C.radials = {}

function C.radial(box, spec)
  local pk = x.newFrame("Frame", nil, box)
  pk:SetAllPoints(box)
  try(pk.SetFrameLevel, pk, num(try(box.GetFrameLevel, box), 1) + 7)
  pk.spec = spec
  -- the dark behind the choices, so their names read on the painting; a click on it closes the radial
  local catcher = x.newFrame("Button", nil, pk)
  catcher:SetAllPoints(pk)
  try(catcher.RegisterForClicks, catcher, "AnyUp")
  catcher.shade = tex(catcher, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
  catcher.shade:SetAllPoints(catcher)
  catcher.shade:SetVertexColor(0, 0, 0, 1)
  catcher:SetScript("OnClick", function() C.closeRadial(pk) end)
  pk.catcher = catcher
  pk.items, pk.list, pk.slots = {}, {}, {}
  pk:SetScript("OnUpdate", function(_, elapsed) pcall(C.radialTick, pk, elapsed or 0) end)
  pk:Hide()
  C.radials[#C.radials + 1] = pk
  return pk
end

-- The radial's i-th choice button, made the first time it's needed.
local function radialItem(pk, i)
  local b = pk.items[i]
  if b then return b end
  b = x.newFrame("Button", nil, pk)
  b:SetSize(C.PICK.ring, C.PICK.ring)
  try(b.SetFrameLevel, b, num(try(pk.GetFrameLevel, pk), 1) + 2)
  b.icon = tex(b, "ARTWORK", 0)
  b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
  try(b.icon.SetMask, b.icon, "Interface\\CharacterFrame\\TempPortraitAlphaMask")
  b.ring = tex(b, "ARTWORK", 1, "Interface\\Common\\GoldRing")
  b.ring:SetPoint("CENTER", b, "CENTER", 0, 0)
  -- the current one: the game's glowing ring round it, in gold
  b.current = tex(b, "OVERLAY", 0, "Interface\\Buttons\\IconBorder-GlowRing", "ADD")
  b.current:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.current:SetVertexColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3], 1)
  local hl = tex(b, "HIGHLIGHT", 0, "Interface\\Buttons\\IconBorder-GlowRing", "ADD")
  hl:SetAllPoints(b)
  -- the name clear of the glow ring (C.PICK.ring * 1.45 across), never on it, so it reads on the dark (C.placeRadial
  -- puts it toward the ring's middle)
  b.label = C.text(b, "body", 12, C.INK.text)
  b.label:SetPoint("TOP", b, "BOTTOM", 0, -9)
  b.label:SetJustifyH("CENTER")
  b:SetScript("OnEnter", function(self)
    if pk.spec.hover and self.choice then pk.spec.hover(self.choice) end
    self.label:SetTextColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3])
  end)
  b:SetScript("OnLeave", function()
    if pk.spec.hover then pk.spec.hover(nil) end
    C.markRadial(pk)
  end)
  b:SetScript("OnClick", function(self)
    if self.choice then pk.spec.pick(self.choice) end
    C.closeRadial(pk)
  end)
  pk.items[i] = b
  return b
end

-- The current one marked, its name in gold.
function C.markRadial(pk)
  local key = pk.spec.current()
  for _, b in ipairs(pk.items) do
    local on = b.choice ~= nil and b.choice.key == key
    if on then b.current:Show() else b.current:Hide() end
    local c = on and C.INK.gold or C.INK.text
    b.label:SetTextColor(c[1], c[2], c[3])
  end
end

-- Each choice's place on the ring (an ellipse inside the box, the first at the top, on round clockwise), and where
-- they all start from: the icon, as offsets from the box's middle. Its name sits inside the ring, toward the middle,
-- its near edge C.PICK.reach from the choice's middle (clear of the glow ring): a dozen round the hero, a name under
-- its picture would sit on the next one's or past the box's edge.
C.PICK.reach = 32
function C.placeRadial(pk)
  local bw, bh = C.boxW, C.boxH
  -- the lowest choice clear of the card's gold foot (C.INNER and more), the highest clear of its top
  local rx, ry = bw / 2 - C.PICK.ring / 2 - 12, bh / 2 - C.PICK.ring / 2 - 34
  local cy = 10 -- a little above the middle
  for i, p in ipairs(pk.list) do
    local a = pi / 2 - (i - 1) * 2 * pi / #pk.list
    local c, s = cos(a), sin(a)
    pk.slots[p.key] = { x = rx * c, y = cy + ry * s }
    local lbl = pk.items[i] and pk.items[i].label
    if lbl then
      local w = num(try(lbl.GetStringWidth, lbl), 40)
      local h = num(try(lbl.GetStringHeight, lbl), 14)
      lbl:ClearAllPoints()
      lbl:SetPoint("CENTER", pk.items[i], "CENTER", -c * (C.PICK.reach + w / 2), -s * (C.PICK.reach + h / 2))
    end
  end
  local b = pk.spec.from
  local bx, by = num(b and try(b.GetLeft, b), 0), num(b and try(b.GetTop, b), 0)
  local bs = num(b and try(b.GetWidth, b), 26) / 2
  local ox, oy = num(try(C.box.GetLeft, C.box), 0), num(try(C.box.GetTop, C.box), 0)
  pk.from = { x = bx + bs - ox - bw / 2, y = by - bs - oy + bh / 2 }
end

function C.toggleRadial(pk)
  if pk and pk:IsShown() and not pk.closing then C.closeRadial(pk) else C.openRadial(pk) end
end

function C.openRadial(pk)
  if not pk then return end
  -- one radial at a time
  for _, o in ipairs(C.radials) do if o ~= pk and o:IsShown() then o:Hide() o.closing = false end end
  pk.list, pk.slots = pk.spec.choices() or {}, {}
  for i, p in ipairs(pk.list) do
    local b = radialItem(pk, i)
    b.choice = p
    if pk.spec.as then b[pk.spec.as] = p end
    b.icon:SetTexture(p.icon or x.QUESTION_ICON)
    b.label:SetText(p.name or "")
    b:Show()
  end
  for i = #pk.list + 1, #pk.items do
    local b = pk.items[i]
    b.choice = nil
    if pk.spec.as then b[pk.spec.as] = nil end
    b:Hide()
  end
  C.placeRadial(pk)
  C.markRadial(pk)
  pk.t, pk.closing = 0, false
  pk:Show()
  C.radialTick(pk, 0)
  if not C.quiet then ff.panel.sound("igMainMenuOptionCheckBoxOn", 856) end
end

function C.closeRadial(pk)
  if not (pk and pk:IsShown()) or pk.closing then return end
  if pk.spec.hover then pk.spec.hover(nil) end
  pk.closing, pk.t = true, 0
end

-- One frame of a radial opening or closing: each choice eased from the icon to its place (closing, back), its size
-- and alpha with it; each name coming in over the second half of its choice's flight and gone in the first third of
-- the close, so the names never pile on the icon; the dark behind fading in and out.
local function backOut(u) local s = 1.4 u = u - 1 return 1 + u * u * ((s + 1) * u + s) end
function C.radialTick(pk, elapsed)
  pk.t = pk.t + elapsed
  local P = C.PICK
  local all
  if pk.closing then
    all = math.min(1, pk.t / P.close)
    if all >= 1 then pk:Hide() pk.closing = false return end
  end
  local n = #pk.list
  local shade = 0
  for i, p in ipairs(pk.list) do
    local b = pk.items[i]
    local u
    if pk.closing then u = 1 - all
    else u = math.max(0, math.min(1, (pk.t - (i - 1) * P.stagger) / P.open)) end
    local e = pk.closing and u * u or backOut(u)
    local s = pk.slots[p.key]
    local px, py = pk.from.x + (s.x - pk.from.x) * e, pk.from.y + (s.y - pk.from.y) * e
    b:ClearAllPoints()
    b:SetPoint("CENTER", C.box, "CENTER", px, py)
    local k = 0.55 + 0.45 * math.min(1, e)
    b.icon:SetSize(P.icon * k, P.icon * k)
    b.ring:SetSize(P.ring * k, P.ring * k)
    b.current:SetSize(P.ring * 1.45 * k, P.ring * 1.45 * k)
    if pk.closing then
      b:SetAlpha(u)
      b.label:SetAlpha(math.max(0, 1 - all * 3))
    else
      b:SetAlpha(u >= 1 and 1 or math.min(1, u * 1.8))
      b.label:SetAlpha(math.max(0, math.min(1, (u - 0.5) * 2)))
    end
    if i == n or i == 1 then shade = math.max(shade, u) end
  end
  pk.catcher.shade:SetAlpha(P.shade * math.min(1, shade))
end

-- The animation picker: the animations this model plays, Idle first; hovering one plays it on the hero, to see; a
-- click keeps it for this character.
function C.makePicker(box)
  C.picker = C.radial(box, { as = "pose",
    from = nil, -- C.poseButton, set once it's made
    choices = function() return C.posesFor() end,
    current = function() return C.pose().key end,
    pick = function(p) C.setPose(p.key) end,
    hover = function(p)
      if p then C.preview(p) elseif C.previewing then C.preview(nil) end
    end })
end
function C.markPicker() C.markRadial(C.picker) end
function C.placePicker() C.placeRadial(C.picker) end
function C.togglePicker() C.toggleRadial(C.picker) end
function C.openPicker() C.openRadial(C.picker) end
function C.closePicker() C.closeRadial(C.picker) end
function C.pickerTick(elapsed) C.radialTick(C.picker, elapsed) end

-- The particles: each kind its texture, where it starts, how it moves (CharData's SPEC_LOOK names them).
local KINDS = {
  motes = { file = "FavorGlow", fx = true, add = true, size = { 4, 8 }, life = { 6, 10 }, from = "low", vy = { 7, 15 }, sway = 6 },
  sparks = { file = "FavorTwinkle", fx = true, add = true, size = { 8, 16 }, life = { 2.5, 4.5 }, from = "any", vy = { -2, 4 }, twinkle = true },
  embers = { file = "CharEmber", add = true, size = { 5, 10 }, life = { 2.5, 4.5 }, from = "feet", vy = { 22, 42 }, sway = 10, flicker = true },
  snow = { file = "CharSnow", add = true, size = { 5, 10 }, life = { 9, 14 }, from = "top", vy = { -24, -12 }, sway = 12 },
  smoke = { file = "CharWisp", size = { 60, 100 }, life = { 8, 12 }, from = "feet", vy = { 5, 10 }, sway = 4, grow = 0.4, alpha = 0.3, dark = true },
  wisps = { file = "CharWisp", add = true, size = { 26, 44 }, life = { 6, 9 }, from = "low", vy = { 4, 9 }, sway = 8, alpha = 0.35 },
}

local function rand(a, b) return a + (b - a) * random() end

function C.spawn(kindKey, front)
  local k = KINDS[kindKey]
  if not k or not C.box then return end
  local pool = C.parts.list
  local p
  for _, q in ipairs(pool) do if not q.on and q.front == front then p = q break end end
  if not p then
    if #pool >= 40 then return end
    p = { front = front, t = tex(front and C.box.front or C.box.back, "ARTWORK", 2) }
    pool[#pool + 1] = p
  end
  local look = C.lookNow
  local bw, bh = C.boxW, C.boxH
  local file = (k.fx and ns.favorsFx and ns.favorsFx.MEDIA or MEDIA) .. k.file
  if p.file ~= file then p.t:SetTexture(file) p.file = file end
  try(p.t.SetBlendMode, p.t, k.add and "ADD" or "BLEND")
  local c = k.dark and (look.fx.smoke or { 0.08, 0.05, 0.12 }) or (look.fx.partTint or look.fx.tint)
  p.t:SetVertexColor(c[1], c[2], c[3])
  p.kind, p.on, p.age = k, true, 0
  p.life = rand(k.life[1], k.life[2])
  p.size = rand(k.size[1], k.size[2])
  p.vy = rand(k.vy[1], k.vy[2]) * (look.mood.speed or 1)
  p.phase = random() * pi * 2
  if k.from == "top" then p.x, p.y = rand(-bw * 0.42, bw * 0.42), bh * 0.46
  elseif k.from == "feet" then p.x, p.y = rand(-bw * 0.28, bw * 0.28), -bh * 0.42
  elseif k.from == "low" then p.x, p.y = rand(-bw * 0.42, bw * 0.42), rand(-bh * 0.48, 0)
  else p.x, p.y = rand(-bw * 0.42, bw * 0.42), rand(-bh * 0.4, bh * 0.4) end
  p.t:SetSize(p.size, p.size)
  p.t:Show()
end

-- One frame of the hero page: the model turned by the drag (or back to its angle), the pose's beats, the rays turning,
-- the mist drifting, the particles moving and new ones born at the spec's rate.
function C.heroTick(elapsed)
  if not C.lookNow then return end
  elapsed = math.min(0.1, elapsed)
  local t = now()
  local m = C.model
  if m then
    if C.drag then
      C.facing = C.drag.facing + (cursorX() - C.drag.x) * 0.012
      pcall(m.SetFacing, m, C.facing)
    elseif C.returnAt and t >= C.returnAt and C.facing then
      local d = C.HERO.facing - C.facing
      if math.abs(d) < 0.002 then C.facing, C.returnAt = C.HERO.facing, nil
      else C.facing = C.facing + d * math.min(1, elapsed * 2.2) end
      pcall(m.SetFacing, m, C.facing)
    end
    -- an emote now and then (a battle roar, a cheer...), the calm stance between; a stance's beat (a spell let go),
    -- the stance between: timed by the frames passed
    local pose = C.shownPose()
    C.poseClock = (C.poseClock or 0) + elapsed
    local beat = C.poseBeat and pose.beat == C.poseBeat
    if pose.once or beat then
      if not C.poseRest and C.poseClock >= (beat and pose.beatFor or pose.once) then
        C.poseRest = true
        pcall(m.SetAnimation, m, beat and pose.anim or pose.between == "ready" and C.readyAnim() or 0)
      end
      if C.poseClock >= C.POSE_AGAIN then C.playPose() end
    end
  end
  local look, box = C.lookNow, C.box
  local mood = look.mood
  -- the backdrop before, fading out over the new one
  if C.artFade then
    C.artFade = C.artFade + elapsed
    local u = math.min(1, C.artFade / C.ART_FADE)
    box.artWas:SetAlpha(1 - u * u * (3 - 2 * u))
    if u >= 1 then box.artWas:Hide() C.artFade = nil end
  end
  C.parts.clock = C.parts.clock + elapsed
  local clock = C.parts.clock
  -- the rays breathe slowly (they're cut to the box, so they don't turn)
  box.rays:SetAlpha((C.raysAlpha or 0) * (0.8 + 0.2 * sin(clock * 0.35 * (mood.speed or 1))))
  if box.runes:IsShown() then box.runes:SetRotation(-clock * 0.12) end
  for i, mi in ipairs(box.mist) do
    if mi:IsShown() then
      local dx = sin(clock * 0.07 * (mood.speed or 1) + i * 2.1) * C.boxW * 0.06
      mi:ClearAllPoints()
      mi:SetPoint("CENTER", box, "BOTTOM", dx + (i == 1 and -20 or 20), (C.feetAt or 40) - 8 + i * 6)
    end
  end
  if look.fx.burst or mood.bursts then
    local period = mood.bursts and 3.2 or 5
    local u = (clock % period) / 1.2
    if u <= 1 then
      local s = C.boxW * (0.3 + 0.7 * u)
      box.burst:SetSize(s, s)
      box.burst:SetAlpha((1 - u) * 0.5 * (mood.bright or 1) * C.SOFT)
      box.burst:Show()
    else box.burst:Hide() end
  else box.burst:Hide() end
  -- particles
  local bright = (mood.bright or 1) * (0.4 + C.SOFT)
  for _, p in ipairs(C.parts.list) do
    if p.on then
      p.age = p.age + elapsed
      if p.age >= p.life then p.on = false p.t:Hide()
      else
        local k = p.kind
        p.y = p.y + p.vy * elapsed
        local sx = k.sway and sin(clock * 0.9 + p.phase) * k.sway or 0
        local u = p.age / p.life
        local a = math.min(1, u * 5, (1 - u) * 3) * (k.alpha or 0.85) * bright
        if k.twinkle then a = a * (0.5 + 0.5 * sin(clock * 5 + p.phase)) end
        if k.flicker then a = a * (0.7 + 0.3 * sin(clock * 17 + p.phase)) end
        if k.grow then local s = p.size * (1 + k.grow * u) p.t:SetSize(s, s) end
        p.t:SetAlpha(math.max(0, a))
        p.t:ClearAllPoints()
        p.t:SetPoint("CENTER", box, "CENTER", p.x + sx, p.y)
      end
    end
  end
  C.parts.spawn = C.parts.spawn + elapsed * (look.fx.rate or 2) * (mood.rate or 1)
  while C.parts.spawn >= 1 do
    C.parts.spawn = C.parts.spawn - 1
    local kinds = look.kinds
    local kind = kinds[random(1, #kinds)]
    C.spawn(kind, KINDS[kind] and not KINDS[kind].dark and random() < 0.6)
  end
end

-- The soft light behind the hero: the spec's, a little more for the casting pose, never a veil over the painting.
function C.glowAlpha()
  local fx, mood = C.lookNow.fx, C.lookNow.mood
  C.box.glow:SetAlpha(math.min(0.15, (fx.glow or 0.35) * (C.pose().glow or 1) * (mood.bright or 1) * C.SOFT * 0.5))
end

-- The hero's painting a step darker, so the figure sits in front of it (the Director, 17 Dec: "let's have a soft
-- vignette behind our character to make it a little more in focus"; then, of a veil of air behind the figure, "i want
-- to darken the bg not brighten it only behind the player", and of one darker toward its edges, "i don't like how this
-- is lowering the contrast of the bg. i just want a multiply slightly darker bg"; then of that, "something more like
-- this with radial falloff", circling the figure): one multiply over the painting, under the model: black, its alpha
-- our falloff (CharFalloff: none in an oval round the figure, easing smoothly to all of it at the box's edges and
-- corners), so each pixel is scaled by its own factor, x1 round the figure, never lightened, and keeps its own contrast.
-- C.DARKEN: the painting's brightness at the edges, x0.8 by default (the Director's pick on the knob, 17 Dec: "Backdrop
-- edges darker 20%"); C.setDarken switches in place (the layer's alpha), kept for the account.
C.DARKEN, C.DARKEN_DEFAULT = { 0.9, 0.8, 0.7, 0.6 }, 0.8
function C.darken()
  local f = tonumber(C.settings().darken)
  for _, v in ipairs(C.DARKEN) do if v == f then return v end end
  return C.DARKEN_DEFAULT
end
function C.setDarken(f)
  f = tonumber(f)
  local step
  for _, v in ipairs(C.DARKEN) do if v == f then step = v end end
  C.settings().darken = step ~= C.DARKEN_DEFAULT and step or nil
  if C.box then C.box.darken:SetAlpha(1 - C.darken()) end
end

-- The painting, the haze at the feet and the fog on the model, for the backdrop kept; fade: the one shown before fades
-- out over it (C.ART_FADE seconds, C.heroTick).
C.ART_FADE = 0.35
function C.showBackdrop(fade)
  local box = C.box
  if not box then return end
  local art = C.look().art
  if C.lookNow then C.lookNow.art = art end
  local file = MEDIA .. art.file
  local was = box.art:GetTexture()
  if fade and was and was ~= file then
    box.artWas:SetTexture(was)
    box.artWas:SetAlpha(1)
    box.artWas:Show()
    C.artFade = 0
  end
  -- the file holds the picture already cut to the list view's box (392 x 450), squeezed into 512 x 512
  -- (Media/SOURCES.md); C.placeHero cuts it to the view's box
  box.art:SetTexture(file)
  setFade(box.haze, art.fog, 0.22, "up")
  C.modelFog(art)
end

-- The hero page drawn for who you are now: the title block, the painting, the light, the effects, the model.
function C.drawHero()
  local hero, box = C.hero, C.box
  if not hero then return end
  local look = C.look()
  local fx, mood, art = look.fx, look.mood, look.art
  -- the kinds of particle: the spec's and the mood's
  local kinds = {}
  for _, k in ipairs(fx.parts or { "motes" }) do kinds[#kinds + 1] = k end
  for _, k in ipairs(mood.parts or {}) do kinds[#kinds + 1] = k end
  look.kinds = kinds
  C.lookNow = look
  -- the title block
  local level = num(try(UnitLevel, "player"), 0)
  local _, raceName = C.race()
  local className = ui.className(look.class)
  hero.name:SetText(x.readName())
  ui.classTexture(hero.crest, look.class)
  local D = ns.charData
  local epithet = look.voice and D.EPITHETS[look.voice]
  hero.epithet:SetText(epithet or "")
  -- the name in the banner beside the crest: with an epithet the two lines centred, alone the name centred
  hero.name:ClearAllPoints()
  local nh = num(try(hero.name.GetStringHeight, hero.name), 30)
  local eh = epithet and num(try(hero.epithet.GetStringHeight, hero.epithet), 15) or 0
  hero.name:SetPoint("TOPLEFT", hero.banner, "TOPLEFT", C.NAME_X, -floor((C.BANNER_H - nh - eh) / 2 + 0.5))
  local cc = classColor(look.class)
  cc = { ui.legible(cc[1], cc[2], cc[3], C.INK.card) }
  hero.line:SetText("Level " .. level .. " " .. raceName .. " " .. (look.spec and (look.spec .. " ") or "")
    .. ui.colorCode(cc[1], cc[2], cc[3]) .. className .. "|r")
  local guild, rank = try(GetGuildInfo, "player")
  hero.rank:SetText(guild and (str(rank) ~= "" and (rank .. " of " .. guild) or guild) or "")
  local ilvl, n = 0, 0
  for _, r in ipairs(C.gear()) do
    if r.item and r.item.level and r.key ~= "ranged" and not r.def.look then ilvl, n = ilvl + r.item.level, n + 1 end
  end
  local health, mana = try(UnitHealthMax, "player"), try(UnitPowerMax, "player", 0)
  if secret(health) then health = C.lastStat.health end
  if secret(mana) then mana = C.lastStat.mana end
  C.lastStat.health, C.lastStat.mana = health, mana
  -- the figures: the game's health green, its mana blue (lifted to read on the dark), the gold of item level
  local figs = {}
  if health then figs[#figs + 1] = { tostring(health), "health", { 0.4, 0.92, 0.36 } } end
  if mana and num(mana, 0) > 0 then figs[#figs + 1] = { tostring(mana), "mana", { ui.legible(0.2, 0.5, 1, C.INK.well) } } end
  C.wornLevel = n > 0 and floor(ilvl / n + 0.5) or nil
  if C.wornLevel then figs[#figs + 1] = { tostring(C.wornLevel), "item level", C.INK.gold } end
  C.heroFigs = figs
  C.readScore()
  C.layFigures()
  -- the painting, cropped to the box, and over it the spec's grade and the painting's haze
  C.showBackdrop(false)
  -- over the painting only touches, so it keeps its own colour and contrast (the Director, 17 Dec: "the bg looks like
  -- it's washed out"): the spec's grade a light tint, the haze a soft fade at the feet in the painting's air (set as a
  -- fade: a vertex colour flattened it into a pale band over the lower half, with a hard line at its top), the rays
  -- and the light behind the hero faint
  local g = fx.grade or { 0, 0, 0, 0 }
  box.grade:SetVertexColor(g[1], g[2], g[3], (g[4] or 0.15) * (mood.grade or 1) * 0.5)
  local rim = mood.rim or fx.tint
  box.rays:SetVertexColor(fx.raysTint and fx.raysTint[1] or rim[1], fx.raysTint and fx.raysTint[2] or rim[2], fx.raysTint and fx.raysTint[3] or rim[3])
  C.raysAlpha = math.min(0.22, (fx.rays or 0.2) * (mood.rays or 1) * C.SOFT)
  box.rays:SetAlpha(C.raysAlpha)
  box.glow:SetVertexColor(rim[1], rim[2], rim[3])
  C.glowAlpha()
  box.burst:SetVertexColor(fx.tint[1], fx.tint[2], fx.tint[3])
  if fx.runes or mood.runes then
    box.runes:SetVertexColor(fx.tint[1], fx.tint[2], fx.tint[3])
    box.runes:SetAlpha(0.55 * (mood.bright or 1))
    box.runes:Show()
  else box.runes:Hide() end
  for _, mi in ipairs(box.mist) do
    if fx.mist or mood.mist then
      local c = fx.mistTint or fx.tint
      mi:SetVertexColor(c[1], c[2], c[3])
      mi:SetAlpha(0.32)
      mi:Show()
    else mi:Hide() end
  end
  local v = math.min(1, 0.75 * (mood.vignette or 1))
  box.vTop:SetAlpha(v) box.vBottom:SetAlpha(v) box.vLeft:SetAlpha(v) box.vRight:SetAlpha(v)
  if C.poseButton then C.poseButton.icon:SetTexture(C.pose().icon) C.poseButton.hl:SetTexture(C.pose().icon) end
  C.placeGround()
  if C.backdropButton then C.backdropButton:SetShown(#C.backdrops() > 1) end
  if C.viewButton then
    local fight = try(InCombatLockdown) and true or false
    try(C.viewButton.icon.SetDesaturated, C.viewButton.icon, fight)
  end
  C.dressModel()
end

-- The figures at the card's foot: those with something to say (health; mana for a class with mana; item level; the
-- worn items' durability when any has one) side by side, sharing the width under the rank as far in as the text.
function C.layFigures()
  local hero = C.hero
  if not (hero and C.heroW) then return end
  local shown = {}
  local data = C.heroFigs or {}
  for i = 1, 3 do
    local fig, d = hero.figs[i], data[i]
    if d then
      fig.value:SetText(d[1])
      fig.value:SetTextColor(d[3][1], d[3][2], d[3][3])
      fig.label:SetText(d[2])
      shown[#shown + 1] = fig
    else fig:Hide() end
  end
  if C.drawDuraFigure() then shown[#shown + 1] = hero.dura else hero.dura:Hide() end
  local pad, gap, n = C.HERO_PAD, C.FIG_GAP, #shown
  local fw = n > 0 and floor((C.heroW - 2 * pad - (n - 1) * gap) / n) or 0
  C.layScore(shown[n], fw)
  for i, fig in ipairs(shown) do
    fig:ClearAllPoints()
    fig:SetPoint("BOTTOMLEFT", hero, "BOTTOMLEFT", pad + (i - 1) * (fw + gap), C.FIG_UP)
    C.sizeFigure(fig, fw)
    fig:Show()
  end
end

-- The gear score over the last figure (durability, when anything worn has one), both its sides on that figure's (the
-- Director, 23 Dec, of durability's: "match the width of this if possible"). A figure alone has the whole row: the
-- score then takes half of it. The guild rank has the rest of its row, all of it with no score to show.
function C.layScore(under, fw)
  local hero = C.hero
  local score, room = hero.score, C.heroW - 2 * C.HERO_PAD
  if C.gs and under then
    local r, g, b = C.gearScoreColor(C.gs.total)
    score.value:SetText(tostring(C.gs.total))
    score.value:SetTextColor(ui.legible(r, g, b, C.INK.well))
    local w = math.min(fw, floor((room - C.FIG_GAP) / 2))
    score:ClearAllPoints()
    score:SetPoint("BOTTOMRIGHT", under, "TOPRIGHT", 0, C.FIG_GAP)
    C.sizeFigure(score, w)
    score:Show()
    room = room - w - C.GUTTER
  else score:Hide() end
  hero.rank:SetWidth(room)
end

-- ------------------------------------------------------------- gear score --
-- The gear score players know from TacoTip and GearScoreLite, so the number here is the one others read on you (the
-- Director's pick, 23 Dec: "Classic / TacoTip / Forever GearScore"). TacoTip's or GearScore's own answer when one is
-- installed; else counted here just as TacoTip counts it for Classic (its gearscore.lua, github.com/anzz1/TacoTip,
-- read 23 Dec): each worn item by its rarity, item level and slot, rounded down, the shirt and tabard out.
-- C.GS.curve: by rarity, { below this item level, a, b }: (level - a) / b. GearScoreLite, made for Wrath, has one line
-- for every epic up to 120 (a = 26, b = 1.2), which puts a Classic epic under a rare of its own level; TacoTip's line
-- for epics under 100 is the first here. legendary and poor: what a legendary (as an epic) and a common or poor item
-- (as an uncommon) are multiplied by. heirloom: the item level it counts at, as a rare.
C.GS = {
  slots = { 17, 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 18 }, -- TacoTip's order, the off hand first
  mods = {
    INVTYPE_HEAD = 1, INVTYPE_CHEST = 1, INVTYPE_ROBE = 1, INVTYPE_LEGS = 1,
    INVTYPE_SHOULDER = 0.75, INVTYPE_WAIST = 0.75, INVTYPE_FEET = 0.75, INVTYPE_HAND = 0.75,
    INVTYPE_NECK = 0.5625, INVTYPE_WRIST = 0.5625, INVTYPE_FINGER = 0.5625, INVTYPE_TRINKET = 0.5625, INVTYPE_CLOAK = 0.5625,
    INVTYPE_2HWEAPON = 2, INVTYPE_WEAPON = 1, INVTYPE_WEAPONMAINHAND = 1, INVTYPE_WEAPONOFFHAND = 1,
    INVTYPE_HOLDABLE = 1, INVTYPE_SHIELD = 1,
    INVTYPE_RANGED = 0.3164, INVTYPE_RANGEDRIGHT = 0.3164, INVTYPE_THROWN = 0.3164, INVTYPE_RELIC = 0.3164,
  },
  curve = {
    [2] = { { 138, 8, 2 }, { math.huge, 73, 1 } },
    [3] = { { 148, 0.75, 1.8 }, { math.huge, 81.375, 0.8125 } },
    [4] = { { 100, 0.25, 1.6275 }, { 168, 26, 1.2 }, { math.huge, 91.45, 0.65 } },
  },
  scale = 1.8618, legendary = 1.3, poor = 0.005, heirloom = 187.05,
  hunterRanged = 5.3224, hunterHands = 0.3164, -- a hunter's bow and the weapons in the hands
  grip = 0.5, -- each hand with a two-hander held beside another weapon
  -- TacoTip's colours for Classic, a new one every 200: grey, white, green, blue, purple, orange. Each { r, g, b }
  -- where it starts and how each changes a point.
  step = 200,
  colors = {
    { { 0.55, 0.55, 0.55 }, { 0.00045, 0.00045, 0.00045 } },
    { { 1, 1, 1 }, { -0.00088, 0, -0.001 } },
    { { 0.12, 1, 0 }, { -0.00012, -0.0005, 0.001 } },
    { { 0, 0.5, 1 }, { 0.00069, -0.00022, -0.00003 } },
    { { 0.69, 0.28, 0.97 }, { 0.00025, 0.00019, -0.00096 } },
    { { 0.94, 0.47, 0 }, { 0.00006, -0.00047, 0 } },
  },
  top = 5, -- the pieces its hover lists
}

-- One item's gear score by its link, its id or a C.gear() item, with its item level, where it's worn, its rarity and
-- name: 0 for nothing or for what doesn't count, nil while the game hasn't said what it is (or hides it).
function C.itemGearScore(item)
  if secret(item) then return nil end
  if type(item) == "table" then item = item.link or item.id end
  if secret(item) then return nil end
  if item == nil then return 0 end
  local name, _, rarity, level, _, _, _, _, equip = try((C_Item and C_Item.GetItemInfo) or GetItemInfo, item)
  if secret(name) or secret(rarity) or secret(level) or secret(equip) then return nil end
  if type(rarity) ~= "number" or type(level) ~= "number" then return nil end
  local GS = C.GS
  local mod = GS.mods[str(equip)]
  if not mod then return 0, level, equip, rarity, name end
  local as, at, times = rarity, level, 1
  if rarity == 5 then as, times = 4, GS.legendary
  elseif rarity == 0 or rarity == 1 then as, times = 2, GS.poor
  elseif rarity == 7 then as, at = 3, GS.heirloom end
  for _, line in ipairs(GS.curve[as] or {}) do
    if at < line[1] then
      return math.max(0, floor((at - line[2]) / line[3] * mod * GS.scale * times)), level, equip, rarity, name
    end
  end
  return 0, level, equip, rarity, name
end

-- What's worn, counted here: { total (nil until the game has said what every piece is), worn (how many pieces count),
-- parts ({ slot, name, rarity, level, score }, the most first) }.
function C.countGearScore()
  local GS = C.GS
  local hunter = C.class() == "HUNTER"
  local out = { parts = {}, worn = 0 }
  local ready, sum, grip = true, 0, 1
  local read = {}
  for _, slot in ipairs(GS.slots) do
    local link = try(GetInventoryItemLink, "player", slot)
    if secret(link) then ready = false
    elseif link then
      local score, level, equip, rarity, name = C.itemGearScore(link)
      if score then read[slot] = { slot = slot, score = score, level = level, equip = equip, rarity = rarity, name = name }
      else ready = false end
    end
  end
  local main, off = read[16], read[17]
  if off and (off.equip == "INVTYPE_2HWEAPON" or (main and main.equip == "INVTYPE_2HWEAPON")) then grip = GS.grip end
  for _, slot in ipairs(GS.slots) do
    local p = read[slot]
    if p then
      if hunter and (slot == 16 or slot == 17) then p.score = p.score * GS.hunterHands end
      if hunter and slot == 18 then p.score = p.score * GS.hunterRanged end
      if slot == 16 or slot == 17 then p.score = p.score * grip end
      sum = sum + p.score
      out.worn = out.worn + 1
      out.parts[#out.parts + 1] = p
    end
  end
  table.sort(out.parts, function(a, b)
    if a.score ~= b.score then return a.score > b.score end
    return a.slot < b.slot
  end)
  if ready then out.total = floor(sum) end
  return out
end

-- The score TacoTip or GearScore gives you, and whose it is; nil when neither is installed or it has none yet. Both
-- are only asked, never written to.
function C.addonGearScore()
  local function score(v)
    if secret(v) or type(v) ~= "number" or v ~= v or v <= 0 or v == math.huge then return nil end
    return floor(v)
  end
  local TT = TT_GS
  if type(TT) == "table" and type(TT.GetScore) == "function" then
    local v = score((try(TT.GetScore, TT, "player")))
    if v then return v, "TacoTip" end
  end
  if type(GearScore_GetScore) == "function" then
    local v = score((try(GearScore_GetScore, (try(UnitName, "player")), "player")))
    if v then return v, "GearScore" end
  end
  return nil
end

-- Your gear score (nil while some of what you wear isn't loaded yet), and what it's made of: C.countGearScore's, with
-- counted (this file's own total) and from ("TacoTip" or "GearScore", nil when it's counted here).
function C.gearScore()
  local g = C.countGearScore()
  g.counted = g.total
  local theirs, from = C.addonGearScore()
  if theirs then g.total, g.from = theirs, from end
  return g.total, g
end

-- Read again for the page (each redraw: gear changed, an item's data came): C.gs, what C.gearScore says; nil with
-- nothing to score. While a new piece is still loading the last score stays.
function C.readScore()
  local total, g = C.gearScore()
  if total and total > 0 then C.gs = g
  elseif total or g.worn == 0 then C.gs = nil end
  local tt, fig = GameTooltip, C.hero and C.hero.score
  if C.gs and tt and fig and try(tt.IsOwned, tt, fig) then C.scoreTip(fig) end
  return C.gs
end

-- A gear score's colour as TacoTip has it on Classic.
function C.gearScoreColor(score)
  local GS = C.GS
  local v = math.max(0, math.min(#GS.colors * GS.step - 1, num(score, 0)))
  local i = math.max(1, math.ceil(v / GS.step))
  local from, by = GS.colors[i][1], GS.colors[i][2]
  local past = v - (i - 1) * GS.step
  return from[1] + by[1] * past, from[2] + by[2] * past, from[3] + by[3] * past
end

-- The gear score's hover: the total, the average item level the card shows, the pieces that give the most (each its
-- name in its rarity's colour and its points) and where the number is from.
function C.scoreTip(owner, anchor)
  local tt, g = GameTooltip, C.gs
  if not (tt and owner and g) then return end
  local bg = C.GAME_TIP_BG
  local qr, qg, qb = ui.legible(C.INK.quiet[1], C.INK.quiet[2], C.INK.quiet[3], bg)
  local r, gr, b = C.gearScoreColor(g.total)
  r, gr, b = ui.legible(r, gr, b, bg)
  try(tt.SetOwner, tt, owner, anchor or "ANCHOR_TOP")
  try(tt.SetText, tt, "Gear Score")
  try(tt.AddDoubleLine, tt, "Total", tostring(g.total), 1, 1, 1, r, gr, b)
  if C.wornLevel then try(tt.AddDoubleLine, tt, "Average item level", tostring(C.wornLevel), 1, 1, 1, 1, 1, 1) end
  -- each piece is counted here: said so when another addon's total isn't their sum
  local most = g.from and g.counted ~= g.total and "Most from (FantasyForce's count)" or "Most from"
  local listed = false
  for i = 1, math.min(C.GS.top, #g.parts) do
    local p = g.parts[i]
    local points = floor(p.score)
    if points > 0 then
      if not listed then try(tt.AddLine, tt, most, qr, qg, qb) end
      listed = true
      local nr, ng, nb = quality(p.rarity)
      try(tt.AddDoubleLine, tt, str(p.name), tostring(points), nr, ng, nb, 1, 1, 1)
    end
  end
  try(tt.AddLine, tt, g.from and "From " .. g.from or "Counted by FantasyForce, as TacoTip does", qr, qg, qb)
  try(tt.Show, tt)
end

-- ------------------------------------------------------------- durability --
-- Durability (the Director, 17 Dec, build 13: "can we show a condensed durability information somewhere on the
-- character page?"): each worn item's, read with the game's own GetInventoryItemDurability only when the game says it
-- changed (UPDATE_INVENTORY_DURABILITY, its alerts) or what's worn did, never per frame or per redraw (C.duraStale).
-- Its warning level is the game's: GetInventoryAlertStatus for each slot its armour figure shows (DurabilityFrame's
-- INVENTORY_ALERT_STATUS_SLOTS, in that order: 1 low, 2 broken), else as that answers (C.DURA_LOW points or fewer left
-- low, none left broken); its colours the game's (INVENTORY_ALERT_COLORS: yellow, red). Shown three ways: the lowest
-- item's percent on the card's figures, coloured by the worst; every item's, lowest first, on its hover, with the repair
-- cost at a merchant who repairs; and a worn or broken item's icon edged in its colour on its slot, a broken one's icon
-- red, as the game's own character window has it. Nothing at all where all is well.
C.ALERT_SLOTS = { 1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18 } -- the game's alert index -> the inventory slot (Head ... Ranged)
C.DURA_LOW = 5
C.DURA_INK = { [1] = { 1, 0.82, 0.18 }, [2] = { 0.93, 0.07, 0.07 } }
C.BROKEN_ICON = { 0.9, 0, 0 } -- the game's character window's broken item
C.duraStale = true

-- An item's durability as a whole percent: 0 only when broken, 100 only when whole.
function C.duraPct(e)
  local p = floor(e.cur * 100 / e.max)
  if e.cur > 0 and p < 1 then p = 1 end
  if e.cur < e.max and p > 99 then p = 99 end
  return p
end

function C.readDurability()
  local alert = {}
  if type(GetInventoryAlertStatus) == "function" then
    for i, slot in ipairs(C.ALERT_SLOTS) do alert[slot] = tonumber(try(GetInventoryAlertStatus, i)) end
  end
  local list, bySlot, worst = {}, {}, 0
  for _, s in ipairs(ns.charData.SLOTS) do
    local cur, most = try(GetInventoryItemDurability, s.id)
    cur, most = tonumber(cur), tonumber(most)
    if cur and most and most > 0 then
      local status = alert[s.id] or (cur <= C.DURA_LOW and 1 or 0)
      if cur <= 0 then status = 2 end
      local e = { slot = s.id, key = s.key, label = s.label, cur = math.max(0, cur), max = most, status = status }
      e.pct = C.duraPct(e)
      list[#list + 1] = e
      bySlot[s.id] = e
      if status > worst then worst = status end
    end
  end
  table.sort(list, function(a, b)
    if a.cur / a.max ~= b.cur / b.max then return a.cur / a.max < b.cur / b.max end
    return a.slot < b.slot
  end)
  C.dura = { list = list, bySlot = bySlot, worst = worst }
  C.duraStale = false
  return C.dura
end

-- A durability's colour for text: the game's, lifted to read on what's behind it (bg: the page's dark unless said);
-- plain text when all is well.
C.GAME_TIP_BG = { 0.09, 0.09, 0.19 } -- the game's tooltip's fill (TOOLTIP_DEFAULT_BACKGROUND_COLOR)
function C.duraInk(status, bg)
  local c = C.DURA_INK[status]
  if not c then return C.INK.text end
  return { ui.legible(c[1], c[2], c[3], bg or C.INK.well) }
end

-- The durability figure: false when nothing worn has any.
function C.drawDuraFigure()
  local d, fig = C.dura, C.hero and C.hero.dura
  if not (fig and d and d.list[1]) then return false end
  local c = C.duraInk(d.worst)
  fig.value:SetText(d.list[1].pct .. "%")
  fig.value:SetTextColor(c[1], c[2], c[3])
  fig.label:SetText("durability")
  return true
end

-- A slot's icon edge at the game's warning level (its rarity's colour when all is well) and, broken, its icon red.
function C.paintWear(w)
  local r = w.data
  if not (r and r.item) then
    w.icon:SetVertexColor(1, 1, 1)
    return
  end
  local e = C.dura and C.dura.bySlot[r.slot]
  local c = e and C.DURA_INK[e.status]
  if c then
    w.border:SetVertexColor(c[1], c[2], c[3], 1)
  else
    local cr, cg, cb = quality(r.item.quality)
    w.border:SetVertexColor(cr, cg, cb, r.item.quality and r.item.quality >= 2 and 1 or 0.35)
  end
  local b = e and e.status == 2 and C.BROKEN_ICON or { 1, 1, 1 }
  w.icon:SetVertexColor(b[1], b[2], b[3])
end

-- Durability read again and shown (the game said it changed): the figure and the slots only, not the whole page; with
-- the page closed, read when it next opens.
function C.drawDurability()
  if not (C.frame and C.frame:IsVisible()) then C.duraStale = true return end
  C.readDurability()
  C.layFigures()
  for _, w in ipairs(C.allSlots or {}) do C.paintWear(w) end
  local tt, fig = GameTooltip, C.hero and C.hero.dura
  if tt and fig and try(tt.IsOwned, tt, fig) then C.duraTip(fig) end
end

local function money(m)
  local s = try(GetCoinTextureString, m)
  if type(s) == "string" and s ~= "" then return s end
  return floor(m / 10000) .. "g " .. (floor(m / 100) % 100) .. "s " .. (m % 100) .. "c"
end

-- The figure's hover: each worn item with durability, lowest first, its percent in its colour; at a merchant who
-- repairs, what repairing it all costs.
function C.duraTip(fig)
  local tt, d = GameTooltip, C.dura
  if not (tt and d and d.list[1]) then return end
  try(tt.SetOwner, tt, fig, "ANCHOR_TOP")
  try(tt.SetText, tt, "Durability")
  for _, e in ipairs(d.list) do
    local item = C.parseLink(try(GetInventoryItemLink, "player", e.slot))
    local nr, ng, nb = quality(item and item.quality)
    local c = C.duraInk(e.status, C.GAME_TIP_BG)
    try(tt.AddDoubleLine, tt, item and item.name or e.label, e.pct .. "%", nr, ng, nb, c[1], c[2], c[3])
  end
  local cost = C.atMerchant and (type(CanMerchantRepair) ~= "function" or try(CanMerchantRepair)) and num(try(GetRepairAllCost), 0) or 0
  if cost > 0 then
    local r, g, b = ui.quiet()
    try(tt.AddDoubleLine, tt, "Repair all", money(cost), r, g, b, 1, 1, 1)
  end
  try(tt.Show, tt)
end

-- ----------------------------------------------------------------- the gear --
function C.makeGear(page, l, t, w, h)
  local g = x.newFrame("Frame", nil, page)
  g:SetPoint("TOPLEFT", page, "TOPLEFT", l, t)
  g:SetSize(w, h)
  ui.panel(g, { fill = C.INK.well, edge = C.INK.edge }, 0)
  g.title = C.text(g, "heading", 15, C.INK.gold)
  g.title:SetPoint("TOPLEFT", g, "TOPLEFT", 10, -9)
  g.title:SetText("Gear")
  g.summary = C.text(g, "body", 12, C.INK.amber)
  g.summary:SetPoint("LEFT", g.title, "RIGHT", 10, -1)
  g.levelHead = C.text(g, "body", 10, C.INK.quiet)
  g.levelHead:SetPoint("TOPRIGHT", g, "TOPRIGHT", -30, -14)
  g.levelHead:SetJustifyH("RIGHT")
  g.levelHead:SetText("Item level")
  local rule = tex(g, "ARTWORK", 0, "Interface\\Buttons\\WHITE8X8")
  rule:SetVertexColor(C.INK.edge[1], C.INK.edge[2], C.INK.edge[3], 0.6)
  rule:SetPoint("TOPLEFT", g, "TOPLEFT", 6, -32)
  rule:SetPoint("TOPRIGHT", g, "TOPRIGHT", -6, -32)
  rule:SetHeight(1)
  g.rows = {}
  for _, s in ipairs(ns.charData.SLOTS) do
    if not s.look then g.rows[#g.rows + 1] = C.gearRow(g, #g.rows + 1, w - 8) end
  end
  C.gearView = g
end

-- One gear slot, in either view (a list row, or a slot round the hero): a button with the item's icon in its rarity's
-- border, its name and enchant, the enchant chevron, a soft gold light on the icon while what's on the cursor can go
-- there, and the mouse as the game's own character window has it (C.wireSlot).
function C.slotParts(w, size, nameSize)
  w.icon = tex(w, "ARTWORK", 0)
  w.icon:SetSize(size, size)
  w.border = tex(w, "ARTWORK", 1, "Interface\\Common\\WhiteIconFrame")
  w.border:SetAllPoints(w.icon)
  -- under the mouse: the game's own item-button sheen on the icon
  local hover = tex(w, "HIGHLIGHT", 0, "Interface\\Buttons\\ButtonHilight-Square", "ADD")
  hover:SetAllPoints(w.icon)
  -- the item's cooldown: the game's own swipe over the icon (C.drawCooldown)
  local okCd, cd = pcall(CreateFrame, "Cooldown", nil, w, "CooldownFrameTemplate")
  if okCd and cd then
    cd:SetAllPoints(w.icon)
    try(cd.SetDrawSwipe, cd, true)
    try(cd.SetDrawEdge, cd, true)
    try(cd.SetHideCountdownNumbers, cd, false)
    try(cd.SetFrameLevel, cd, num(try(w.GetFrameLevel, w), 1) + 2)
    w.cooldown = cd
  end
  -- the light: the game's glow on the icon, in gold, and a thin gold frame round it; nothing behind the text, which
  -- stays as easy to read as ever
  local lit = x.newFrame("Frame", nil, w)
  lit:SetAllPoints(w.icon)
  local glow = tex(lit, "OVERLAY", 0, "Interface\\Buttons\\CheckButtonHilight", "ADD")
  glow:SetAllPoints(lit)
  glow:SetVertexColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3], 0.8)
  edge(lit, C.INK.gold, 2, 0)
  lit:Hide()
  w.lit = lit
  w.name = C.text(w, "item", nameSize)
  try(w.name.SetWordWrap, w.name, false)
  w.sub = C.text(w, "item", C.ITEM_SIZE.sub)
  try(w.sub.SetWordWrap, w.sub, false)
  C.itemTexts[#C.itemTexts + 1] = { w.name, nameSize }
  C.itemTexts[#C.itemTexts + 1] = { w.sub, C.ITEM_SIZE.sub }
  local ch = x.newFrame("Button", nil, w)
  ch:SetSize(20, 20)
  ch.icon = tex(ch, "ARTWORK", 0, MEDIA .. "CharChevron")
  ch.icon:SetAllPoints(ch)
  local chl = tex(ch, "HIGHLIGHT", 0, MEDIA .. "CharChevron", "ADD")
  chl:SetAllPoints(ch)
  ch:SetScript("OnEnter", function() C.hoverChevron(w) end)
  ch:SetScript("OnLeave", function() C.leaveTip() end)
  ch:SetScript("OnClick", function()
    C.closeSwap()
    C.showTip(w, C.tipPinned ~= w or not C.tipView:IsShown())
  end)
  w.chevron = ch
  C.makeTab(w)
  C.wireSlot(w)
  C.allSlots[#C.allSlots + 1] = w
  return w
end

local function tipShown(st) return type(st) == "table" and try(st.IsShown, st) and true or false end
local function hideTipOne(st) if tipShown(st) then try(st.Hide, st) end end

-- Any comparison tooltip visible right now (read-only: never writes a field onto a Blizzard frame).
function C.compareShown(tt)
  tt = tt or GameTooltip
  local list = tt and tt.shoppingTooltips
  if type(list) == "table" then
    for _, st in pairs(list) do if tipShown(st) then return true end end
  end
  return tipShown(ShoppingTooltip1) or tipShown(ShoppingTooltip2) or tipShown(ShoppingTooltip3)
end

-- Suppresses Blizzard's "Equipped" comparison tooltips without writing any fields to Blizzard frames.
function C.hideCompare(tt)
  tt = tt or GameTooltip
  if tt and type(GameTooltip_HideShoppingTooltips) == "function" then
    try(GameTooltip_HideShoppingTooltips, tt)
  end
  local list = tt and tt.shoppingTooltips
  if type(list) == "table" then
    for _, st in pairs(list) do hideTipOne(st) end
  end
  hideTipOne(ShoppingTooltip1)
  hideTipOne(ShoppingTooltip2)
  hideTipOne(ShoppingTooltip3)
end

-- Read-only guard run while C.frame is visible: keeps duplicate "Equipped" compare tooltips off our already-equipped
-- slots and Swap list Worn rows (never suppressing Swap list bag rows) even under alwaysCompareItems or async hooks.
function C.guardCompare()
  local tt = GameTooltip
  if not (tt and try(tt.IsShown, tt)) then return end
  local owner = try(tt.GetOwner, tt)
  if not (type(owner) == "table" and owner.ffEquippedSlot) then return end
  if C.compareShown(tt) then C.hideCompare(tt) end
end

local function leaveEquippedTooltip()
  C.hideCompare(GameTooltip)
  x.hideTooltip()
end

local function showSlotTooltip(self)
  local tt = GameTooltip
  if not tt or not self.data then return end
  -- the enchant tip up: the item's own tooltip waits (the Director, 17 Dec: "it's easy to move your mouse off and
  -- just see the item like gloves")
  if C.tipView and C.tipView:IsShown() then return end
  if self.data.item and not try(InCombatLockdown) then
    if not self.data.use then
      self.data.use = C.hasUse(self.data.slot, self.data.item, true)
    end
    if self.data.use then
      pcall(C.syncUse)
      local o = C.useButtons and C.useButtons[self.data.slot]
      if o then try(o.Raise, o) end
    end
  end
  try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
  if not (self.data.item and try(tt.SetInventoryItem, tt, "player", self.data.slot)) then
    try(tt.SetText, tt, self.data.label)
    local r, g, b = ui.quiet()
    try(tt.AddLine, tt, "Nothing worn here", r, g, b)
  elseif self.data.use then
    C.useLine(tt, self)
  end
  if self.data.item and type(C.regionSlotTip) == "function" then
    pcall(C.regionSlotTip, tt, self.data.slot)
  end
  try(tt.Show, tt)
  C.hideCompare(tt)
end

-- The mouse on a slot: the game's tooltip for what's worn; with an item held, a click or a drop puts it on there;
-- a drag (or a click) lifts what's worn onto the cursor, for a bag or another slot; right-click takes it off into a
-- bag; shift-click links it in chat; ctrl-click shows it in the Dressing Room.
function C.wireSlot(w)
  w.ffEquippedSlot = true
  w.UpdateTooltip = showSlotTooltip
  try(w.RegisterForClicks, w, "LeftButtonUp", "RightButtonUp")
  try(w.RegisterForDrag, w, "LeftButton")
  w:SetScript("OnEnter", showSlotTooltip)
  w:SetScript("OnLeave", leaveEquippedTooltip)
  w:SetScript("OnClick", function(self, button) C.act(C.slotClick, self, button) end)
  w:SetScript("OnDragStart", function(self) C.act(C.lift, self) end)
  w:SetScript("OnReceiveDrag", function(self) C.act(C.dropOn, self) end)
end

-- A press on a slot or the hero, then the highlights redrawn at once for what's held now.
function C.act(fn, ...)
  pcall(fn, ...)
  pcall(C.drawCursor)
end

-- A list row: the slot's name, the icon, the item's name and enchant, its item level, the chevron at the end.
function C.gearRow(g, i, w)
  local row = x.newFrame("Button", nil, g)
  row:SetSize(w, C.ROW_H)
  row:SetPoint("TOPLEFT", g, "TOPLEFT", 4, -34 - (i - 1) * C.ROW_H)
  if i % 2 == 0 then
    local s = tex(row, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
    s:SetAllPoints(row)
    s:SetVertexColor(1, 1, 1, C.INK.stripe[4])
  end
  C.addRowHover(row)
  row.slot = C.text(row, "body", 10, C.INK.quiet)
  row.slot:SetPoint("LEFT", row, "LEFT", 6, 0)
  row.slot:SetWidth(60)
  C.slotParts(row, 24, C.ITEM_SIZE.list)
  row.icon:SetPoint("LEFT", row, "LEFT", 68, 0)
  row.name:SetWidth(w - 99 - 62 - C.SWAP.rowTab)
  row.sub:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 99, 3)
  row.sub:SetWidth(w - 99 - 40 - C.SWAP.rowTab)
  row.level = C.text(row, "body", 11, C.INK.quiet)
  row.level:SetPoint("TOPRIGHT", row, "TOPRIGHT", -26 - C.SWAP.rowTab, -4)
  row.level:SetJustifyH("RIGHT")
  -- the swap tab at the row's end, the chevron before it
  row.outer = "RIGHT"
  row.swapTab:SetSize(C.SWAP.tabW - 2, C.ROW_H - 6)
  row.swapTab:SetPoint("RIGHT", row, "RIGHT", -3, 0)
  C.pointTab(row, false)
  row.chevron:SetPoint("RIGHT", row, "RIGHT", -3 - C.SWAP.rowTab, 0)
  -- the name sits in the middle when there's no second line
  row.arrange = function(self)
    self.name:ClearAllPoints()
    if self.sub:GetText() == "" then self.name:SetPoint("LEFT", self, "LEFT", 99, 0)
    else self.name:SetPoint("TOPLEFT", self, "TOPLEFT", 99, -2) end
  end
  return row
end

-- Round the hero: the slots over the hero's side of the page, as the game's character window has them (C.AROUND),
-- the hero between the columns (C.applyView puts it there): eight rows of plates down each side, level row by row;
-- under them all, the weapons' band: the three side by side, centred under the hero, C.AROUND.margin above the page's
-- foot.
function C.makeAround(page)
  local a = x.newFrame("Frame", nil, page)
  a:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
  a:SetSize(C.statsX - 6, C.pageH)
  a.slots = {}
  local A = C.AROUND
  local G = C.GUTTER
  local heroX, sideW = C.heroX(), C.sideW()
  local rightX = heroX + A.boxW + G
  local bandY = C.pageH - A.margin - A.plateH
  local pitch = floor((bandY - G - 2 - A.plateH) / 7)
  local function put(key, side, at, y)
    local w = C.aroundSlot(a, side, sideW)
    w:SetPoint("TOPLEFT", a, "TOPLEFT", at, -y)
    a.slots[key] = w
  end
  for i, key in ipairs(A.left) do put(key, "left", 2, 2 + (i - 1) * pitch) end
  for i, key in ipairs(A.right) do put(key, "right", rightX, 2 + (i - 1) * pitch) end
  local rowW = #A.weapons * sideW + (#A.weapons - 1) * G
  local x0 = heroX + floor((A.boxW - rowW) / 2)
  for i, key in ipairs(A.weapons) do put(key, "right", x0 + (i - 1) * (sideW + G), bandY) end
  C.aroundView = a
end

-- A slot round the hero, a plate of its own (the game's tooltip edge in dull gold, a shade lighter than the page): its
-- icon in the game's item-slot frame on the hero's side, its name and enchant on the outer side, the chevron by the
-- enchant; the whole plate lit softly under the mouse.
function C.aroundSlot(a, side, width)
  local A = C.AROUND
  local w = framed(a, C.EDGES.tooltip, 12, C.INK.plate, C.INK.rim, 3, "Button")
  local s = A.icon
  local hl = tex(w, "HIGHLIGHT", 0, "Interface\\Buttons\\WHITE8X8")
  hl:SetPoint("TOPLEFT", w, "TOPLEFT", 3, -3)
  hl:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -3, 3)
  hl:SetVertexColor(1, 0.9, 0.7, 0.05)
  local left = side == "left"
  local out, edge = left and -1 or 1, left and "LEFT" or "RIGHT" -- outward, away from the hero; the icon's outer edge
  -- the text from the icon to the swap tab, C.CLEAR short of it
  local textW = width - s - A.pad - A.gap - C.SWAP.inset - C.SWAP.tabW - C.CLEAR
  w:SetSize(width, A.plateH)
  C.slotParts(w, s, C.ITEM_SIZE.plate)
  -- the swap tab inside the plate's outer edge, centred on it
  w.outer = edge
  w.swapTab:SetPoint(edge, w, edge, -out * C.SWAP.inset, 0)
  C.pointTab(w, false)
  -- the icon inside the plate, A.pad in from its edge on the hero's side
  w.icon:SetPoint(edge == "LEFT" and "RIGHT" or "LEFT", w, edge == "LEFT" and "RIGHT" or "LEFT", out * A.pad, 0)
  -- the game's item-slot frame round the icon (ItemButtonTemplate's)
  w.slotFrame = tex(w, "BORDER", 0, "Interface\\Buttons\\UI-Quickslot2")
  w.slotFrame:SetSize(s * 1.62, s * 1.62)
  w.slotFrame:SetPoint("CENTER", w.icon, "CENTER", 0, -1)
  w.name:SetWidth(textW)
  w.sub:SetWidth(textW - 18) -- the chevron beside it, by the icon
  -- one line each, so the pair sits clear of the plate's edges (a longer enchant ends in "..."; CharData words the
  -- long ones short)
  try(w.sub.SetWordWrap, w.sub, false)
  for _, fs in ipairs({ w.name, w.sub }) do fs:SetJustifyH(left and "RIGHT" or "LEFT") end
  w.chevron:SetSize(16, 16)
  -- the name and enchant centred on the icon, the chevron level with the enchant. Every plate's name the one size (the
  -- Director, 17 Dec: "i don't think i like text being different sizes in these boxes"): a long one wraps to a second
  -- line at that size, and past two ends in the game's "..."; over an enchant line the plate has room for one, so a
  -- long name there ends in "..." on its first.
  local corner = left and "TOPRIGHT" or "TOPLEFT"
  w.arrange = function(self)
    self.name:ClearAllPoints()
    self.sub:ClearAllPoints()
    self.chevron:ClearAllPoints()
    local alone = self.sub:GetText() == ""
    try(self.name.SetWordWrap, self.name, alone)
    try(self.name.SetMaxLines, self.name, alone and 2 or 1)
    if alone then
      self.name:SetPoint(left and "RIGHT" or "LEFT", self.icon, edge, out * A.gap, 0)
      return
    end
    local nh = num(try(self.name.GetStringHeight, self.name), 15)
    local sh = num(try(self.sub.GetStringHeight, self.sub), 14)
    local top = floor((nh + 1 + sh) / 2 + 0.5)
    self.name:SetPoint(corner, self.icon, edge, out * A.gap, top)
    self.sub:SetPoint(corner, self.icon, edge, out * (A.gap + 18), top - nh - 1)
    self.chevron:SetPoint(left and "RIGHT" or "LEFT", self.icon, edge, out * (A.gap - 2), top - nh - 1 - floor(sh / 2))
  end
  return w
end

-- A slot painted from its gear row (C.gear's): the item in its rarity's colour, or the empty slot; its enchant in
-- green, or "No enchant" in amber where one could go; the chevron where Enchanting goes. w.arrange places the text.
local SLOT_NAMES = { head = "HeadSlot", neck = "NeckSlot", shoulder = "ShoulderSlot", back = "BackSlot", chest = "ChestSlot",
  shirt = "ShirtSlot", tabard = "TabardSlot", wrist = "WristSlot", hands = "HandsSlot", waist = "WaistSlot", legs = "LegsSlot",
  feet = "FeetSlot", finger1 = "Finger0Slot", finger2 = "Finger1Slot", trinket1 = "Trinket0Slot", trinket2 = "Trinket1Slot",
  mainhand = "MainHandSlot", offhand = "SecondaryHandSlot", ranged = "RangedSlot" }
function C.paintSlot(w, r)
  w.data = r
  if w.slot then w.slot:SetText(r.label) end
  if r.item then
    w.icon:SetTexture(r.item.icon or x.QUESTION_ICON)
    try(w.icon.SetDesaturated, w.icon, false)
    w.icon:SetAlpha(1)
    local cr, cg, cb = quality(r.item.quality)
    -- its edge in its rarity's colour, or the game's durability warning's (C.paintWear)
    C.paintWear(w)
    w.border:Show()
    w.name:SetText(r.item.name or "")
    w.name:SetTextColor(cr, cg, cb)
    if w.level then w.level:SetText(r.item.level and tostring(r.item.level) or "") end
  else
    local _, empty = try(GetInventorySlotInfo, SLOT_NAMES[r.key])
    w.icon:SetTexture(empty or x.QUESTION_ICON)
    C.paintWear(w)
    try(w.icon.SetDesaturated, w.icon, true)
    w.icon:SetAlpha(0.45)
    w.border:Hide()
    -- a list row names its slot already; round the hero, the empty slot says what goes there
    w.name:SetText(w.slot and "Empty" or r.label)
    w.name:SetTextColor(C.INK.quiet[1], C.INK.quiet[2], C.INK.quiet[3])
    if w.level then w.level:SetText("") end
  end
  if r.missing then
    w.sub:SetText("No enchant")
    w.sub:SetTextColor(C.INK.amber[1], C.INK.amber[2], C.INK.amber[3])
  elseif r.enchantText then
    -- round the hero, a plate's one line: the long ones said shorter (CharData's ENCHANT_SHORT)
    local short = not w.slot and ns.charData.ENCHANT_SHORT[r.enchantText]
    w.sub:SetText(short or r.enchantText)
    w.sub:SetTextColor(C.INK.green[1], C.INK.green[2], C.INK.green[3])
  else
    w.sub:SetText("")
  end
  if r.enchantable and r.item then
    local c = r.missing and C.INK.amber or C.INK.gold
    w.chevron.icon:SetVertexColor(c[1], c[2], c[3], r.missing and 1 or 0.7)
    w.chevron:Show()
  else
    w.chevron:Hide()
  end
  if w.arrange then w.arrange(w) end
  C.drawCooldown(w)
end

-- The slot's cooldown swipe, as the game's own slot sets it (GetInventoryItemCooldown, falling back to GetItemCooldown
-- by itemID); secret values in combat go straight to SetCooldown rather than clearing the swipe.
function C.drawCooldown(w)
  local cd, r = w.cooldown, w.data
  if not cd then return end
  local start, duration, enable
  if r and r.item then
    start, duration, enable = try(GetInventoryItemCooldown, "player", r.slot)
    if secret(start) or secret(duration) then
      try(cd.SetCooldown, cd, start, duration)
      return
    end
    local on = enable == nil or enable == true or secret(enable) or num(enable, 0) ~= 0
    if (not on or num(start, 0) <= 0 or num(duration, 0) <= 0) and r.item.id then
      local getItemCd = (C_Item and C_Item.GetItemCooldown) or GetItemCooldown
      if getItemCd then
        local s2, d2, e2 = try(getItemCd, r.item.id)
        if secret(s2) or secret(d2) then
          try(cd.SetCooldown, cd, s2, d2)
          return
        end
        local on2 = e2 == nil or e2 == true or secret(e2) or num(e2, 0) ~= 0
        if on2 and num(s2, 0) > 0 and num(d2, 0) > 0 then
          start, duration, enable = s2, d2, e2
        end
      end
    end
  end
  local on = enable == nil or enable == true or secret(enable) or num(enable, 0) ~= 0
  if on and num(start, 0) > 0 and num(duration, 0) > 0 then
    try(cd.SetCooldown, cd, start, duration)
  elseif cd.Clear then
    try(cd.Clear, cd)
  else
    try(cd.SetCooldown, cd, 0, 0)
  end
end

function C.drawCooldowns()
  for _, w in ipairs(C.allSlots or {}) do pcall(C.drawCooldown, w) end
end

-- Both views painted from the same gear rows (the list leaves out the shirt and tabard).
function C.drawGear()
  local g, a = C.gearView, C.aroundView
  if not g then return end
  local missing, i = 0, 0
  for _, r in ipairs(C.gear()) do
    if r.missing then missing = missing + 1 end
    if not r.def.look then
      i = i + 1
      if g.rows[i] then C.paintSlot(g.rows[i], r) end
    end
    if a and a.slots[r.key] then C.paintSlot(a.slots[r.key], r) end
  end
  if missing > 0 then
    g.summary:SetText(missing == 1 and "1 enchant missing" or (missing .. " enchants missing"))
  else
    g.summary:SetText("")
  end
  C.drawCursor()
end

-- ---------------------------------------------------------- swapping gear --
-- Gear changes only through the game's own calls, as its character window makes them: what's held goes on with
-- EquipCursorItem (dropped on a slot) or AutoEquipCursorItem (dropped on the hero: where the game puts it, as a
-- right-click in the bags does); PickupInventoryItem lifts a slot's item onto the cursor; a right-click puts it in the
-- first bag with room (PutItemInBackpack, PutItemInBag). Right-clicking in the bags is left to the game: it equips the
-- item already. In a fight only the weapons change (the game's rule); a press that can't do anything says why.
C.WEAPON_SLOTS = { [16] = true, [17] = true, [18] = true }
-- where each kind of item goes (the game's inventory slots)
C.FITS = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 },
  INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
  INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 },
  INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
  INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 },
  INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 }, INVTYPE_TABARD = { 19 } }
C.SHIELD_CLASSES = { WARRIOR = true, PALADIN = true, SHAMAN = true }
C.DUAL_CLASSES = { WARRIOR = true, ROGUE = true, HUNTER = true } -- when the game won't say (CanDualWield)
C.SAY = { fight = "Only weapons change in a fight.", wrong = "That doesn't go there.", full = "Your bags are full.",
  dressFight = "Preview it after the fight." }

-- The item held on the cursor (its id), or nil.
function C.cursorItem()
  local kind, id = try(GetCursorInfo)
  if kind == "item" then return tonumber(id) end
  return nil
end

function C.fighting()
  return (try(InCombatLockdown) or try(UnitAffectingCombat, "player")) and true or false
end

-- Can a slot's gear change now: always out of a fight, only the weapons in one.
function C.canChange(slot) return (C.WEAPON_SLOTS[slot] or not C.fighting()) and true or false end

function C.dualWield()
  local can = try(CanDualWield)
  if can ~= nil then return can and true or false end
  return C.DUAL_CLASSES[C.class()] or false
end

-- The slots an item can go in for this character, by its kind: a one-hander in the off hand only for one who wields
-- two, a shield only for a class that carries one. Empty for what isn't worn.
function C.dropSlots(itemId)
  local equip, out = C.equipLoc(itemId), {}
  for _, s in ipairs(C.FITS[equip] or {}) do
    local ok = true
    if s == 17 and (equip == "INVTYPE_WEAPON" or equip == "INVTYPE_WEAPONOFFHAND") then ok = C.dualWield() end
    if equip == "INVTYPE_SHIELD" then ok = C.SHIELD_CLASSES[C.class()] or false end
    if ok then out[#out + 1] = s end
  end
  return out
end

-- Can what's held go in this slot now: the game's own answer where it has one (CursorCanGoInSlot, as its character
-- window asks), else by the item's kind; never armour in a fight.
function C.canTake(slot)
  local id = C.cursorItem()
  if not id or not slot or not C.canChange(slot) then return false end
  if type(CursorCanGoInSlot) == "function" then return try(CursorCanGoInSlot, slot) and true or false end
  for _, s in ipairs(C.dropSlots(id)) do if s == slot then return true end end
  return false
end

-- The soft highlight on every slot (both views) that what's held can go in, or every visible occupied slot while an
-- item-targeted spell (oil, sharpening stone, poison, armor kit, enchant) is on the cursor; none when neither is.
function C.drawCursor()
  local id = C.cursorItem()
  local targeting = C.spellTargetingItem()
  C.cursorNow = id
  C.targetingNow = targeting
  for _, w in ipairs(C.allSlots or {}) do
    if id and w.data and C.canTake(w.data.slot) then
      w.lit:Show()
    elseif targeting and w.data and w.data.item and w:IsVisible() then
      w.lit:Show()
    else
      w.lit:Hide()
    end
  end
end

-- What's held, put on in this slot (w: the slot's button), or where the game puts it (w nil: dropped on the hero).
function C.dropOn(w)
  local id = C.cursorItem()
  if not id then return false end
  local slot = w and w.data and w.data.slot
  if slot then
    if not C.canChange(slot) then
      try(ClearCursor) -- back where it came from: nothing here takes it in a fight
      C.say(w, C.SAY.fight)
    elseif not C.canTake(slot) then
      C.say(w, C.SAY.wrong) -- still held, the slots it goes in lit
    elseif type(EquipCursorItem) == "function" then try(EquipCursorItem, slot)
    else try(PickupInventoryItem, slot) end
    return true
  end
  local fits = C.dropSlots(id)
  if #fits == 0 then C.say(nil, C.SAY.wrong) return true end
  if not C.canChange(fits[1]) then
    try(ClearCursor)
    C.say(nil, C.SAY.fight)
  elseif type(AutoEquipCursorItem) == "function" then try(AutoEquipCursorItem)
  else
    local pick = fits[1]
    for _, s in ipairs(fits) do
      if not try(GetInventoryItemLink, "player", s) then pick = s break end
    end
    try(EquipCursorItem, pick)
  end
  return true
end

-- A slot's item onto the cursor (a drag, or a click as the game's own slot), to drop on a bag or another slot.
function C.lift(w)
  if C.spellTargetingItem() then return end
  local r = w and w.data
  if not (r and r.item) then return end
  if not C.canChange(r.slot) then C.say(w, C.SAY.fight) return end
  try(PickupInventoryItem, r.slot)
end

-- The first bag (the backpack, then bags 1 to 4) with an empty slot that takes anything (not a quiver or the like).
function C.roomyBag()
  local free = (C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots
  for bag = 0, num(NUM_BAG_SLOTS, 4) do
    local n, family = try(free, bag)
    if num(n, 0) > 0 and num(family, 0) == 0 then return bag end
  end
  return nil
end

-- Right-click: the slot's item off, into the first bag with room.
function C.takeOff(w)
  local r = w and w.data
  if not (r and r.item) then return end
  if not C.canChange(r.slot) then C.say(w, C.SAY.fight) return end
  local bag = C.roomyBag()
  if not bag then C.say(w, C.SAY.full) return end
  try(PickupInventoryItem, r.slot)
  if bag == 0 then try(PutItemInBackpack)
  else
    local toInv = (C_Container and C_Container.ContainerIDToInventoryID) or ContainerIDToInventoryID
    try(PutItemInBag, try(toInv, bag) or (19 + bag)) -- the bags' inventory slots follow the tabard's (19)
  end
  if C.cursorItem() then
    try(ClearCursor)
    C.say(w, C.SAY.full)
  end
end

function C.ctrlDown()
  return try(IsControlKeyDown) and true or false
end

-- Ctrl-click: the item on you in the game's Dressing Room (the Director, 23 Dec: "so i can see look of item if i have
-- a transmog changing it"). It gets the item's own link (or its id when there's none), so it shows the item's own look,
-- not the transmog worn over it. In a fight the game won't let an addon open its windows: the room already open still
-- takes the item, else one short line by w says to wait.
function C.dressUp(link, id, w)
  link = str(link)
  if not link:find("item:", 1, true) then
    if not id then return end
    link = "item:" .. tostring(id)
  end
  local room = DressUpFrame
  if try(InCombatLockdown) and not (room and try(room.IsShown, room)) then
    C.say(w, C.SAY.dressFight)
    return
  end
  try(type(DressUpItemLink) == "function" and DressUpItemLink or DressUpLink, link)
end

function C.slotClick(w, button)
  if C.spellTargetingItem() then
    if button == "RightButton" then
      try(SpellStopTargeting)
      pcall(C.syncUse)
      return
    end
    if not try(InCombatLockdown) then pcall(C.syncUse) end
    C.say(w, C.SAY.targetIcon)
    return
  end
  if C.cursorItem() then C.dropOn(w) return end
  if button == "RightButton" then
    -- asked again before taking anything off: the page may have been drawn before the game knew the item's spell
    if w.data and w.data.item and not w.data.use then w.data.use = C.hasUse(w.data.slot, w.data.item, true) end
    if w.data and w.data.item and w.data.use then C.useHere(w) return end
    C.takeOff(w)
    return
  end
  if x.shiftDown() then
    if w.data and w.data.item then x.linkInChat(w.data.item.link) end
    return
  end
  if C.ctrlDown() then
    if w.data and w.data.item then C.dressUp(w.data.item.link, w.data.item.id, w) end
    return
  end
  C.lift(w)
end

-- One short line by the slot pressed (or at the hero's foot), for a press that can't do what it asks; it fades.
function C.makeNote(f)
  local n = x.newFrame("Frame", nil, f)
  n:SetSize(200, 24)
  try(n.SetFrameStrata, n, "DIALOG")
  try(n.SetFrameLevel, n, C.TIP_LEVEL + 10) -- over the tip's scrim
  ui.panel(n, { fill = C.INK.tip, edge = C.INK.gold }, 0)
  n.text = C.text(n, "body", 12, C.INK.text)
  n.text:SetPoint("CENTER", n, "CENTER", 0, 0)
  n.text:SetJustifyH("CENTER")
  n:SetScript("OnUpdate", function(self, elapsed)
    self.age = (self.age or 0) + num(elapsed, 0)
    local a = math.max(0, 1 - math.max(0, self.age - 2) / 0.6)
    self:SetAlpha(a)
    if a <= 0 then self:Hide() end
  end)
  n:Hide()
  C.noteView = n
end

function C.say(w, text)
  local n = C.noteView
  if not n then return end
  n.text:SetText(text)
  n:SetWidth(num(try(n.text.GetStringWidth, n.text), 160) + 24)
  n:ClearAllPoints()
  if w and w.icon then n:SetPoint("BOTTOM", w.icon, "TOP", 0, 4)
  else n:SetPoint("BOTTOM", C.box, "BOTTOM", 0, 14) end
  n.age = 0
  n:SetAlpha(1)
  n:Show()
end

-- ------------------------------------------------------------- using items --
-- The Director, 18 Dec (build 16): "I can't activate trinkets and necks and stuff ... from the new character ui". A
-- right-click on a slot whose item has a Use effect uses it, as the game's own character window does. Using an item is
-- the game's protected call (UseInventoryItem), so only a secure button may make it: one of ours for each such slot
-- (SecureActionButtonTemplate, named FantasyForceCharUse<slot>; a right-click on it runs "/use <slot>"), parented to
-- UIParent, never to the page (a page holding a secure button couldn't open or close in a fight), and laid over the
-- slot's icon out of a fight. It sits in the MEDIUM strata alongside C.frame, above the page's own slots
-- (C.useOverlayLevel()), so opening any Blizzard MEDIUM window (Inspect, Mail, Merchant, Trade, Auction, etc.) raises
-- cleanly over both C.frame and its secure overlays, while transient popovers (tip, swap, note) stay in DIALOG above.
-- The mouse on it is the mouse on the slot under it: its tooltip and light, the left button's click, drag and drop,
-- all passed on to the slot's own.
C.USE = { strata = "MEDIUM", level = 20, levelOffset = 20 }
C.useButtons = {} -- the secure buttons, by inventory slot
C.SAY.useFight = "Not from here in a fight: use your bars."
C.SAY.useIcon = "Right-click its icon to use it."
C.SAY.targetIcon = "Click the slot's icon to apply."

local function lockedDown() return try(InCombatLockdown) and true or false end

function C.useOverlayLevel()
  return num(try(C.frame and C.frame.GetFrameLevel, C.frame), 1) + (C.USE.levelOffset or 20)
end

-- Is the cursor targeting an equipped item (Mana Oil, Wizard Oil, Sharpening Stone, Weightstone, Poison, Armor Kit,
-- Enchant)? Guarded against secret values as well as clients where SpellCanTargetItem is nil, secret, or absent.
function C.spellTargetingItem()
  local t = try(SpellIsTargeting)
  if secret(t) or not t then return false end
  if type(SpellCanTargetItem) ~= "function" then return true end
  local can = try(SpellCanTargetItem)
  if secret(can) or can == nil then return true end
  return can and true or false
end

-- Fallback tooltip scan for equipped on-use items (e.g. Robe of the Archmage, Engineering tinkers, custom items)
-- when GetItemSpell returns nil; shares FantasyForceCharScan and caches per itemId:enchant.
-- Whether a tooltip line is an on-use trigger ("Use:" or localized ITEM_SPELL_TRIGGER_ONUSE), stripping WoW color,
-- texture, and atlas escape codes. Guarded against 12.0 secret values.
local function isUseLine(raw)
  if raw == nil or secret(raw) then return false end
  local text = str(raw)
  if text == "" then return false end
  text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
  local low = text:lower()
  if low:match("^%s*use:") then return true end
  local trig = type(ITEM_SPELL_TRIGGER_ONUSE) == "string" and not secret(ITEM_SPELL_TRIGGER_ONUSE)
    and ITEM_SPELL_TRIGGER_ONUSE ~= "" and ITEM_SPELL_TRIGGER_ONUSE:lower() or nil
  if trig and low:match("^%s*" .. trig:gsub("([^%w])", "%%%1")) then return true end
  return false
end

C.useSeen = {}
function C.scanUse(slotId)
  if not slotId then return nil end
  if type(C_TooltipInfo) == "table" and type(C_TooltipInfo.GetInventoryItem) == "function" then
    local data = try(C_TooltipInfo.GetInventoryItem, "player", slotId)
    if not secret(data) and type(data) == "table" and not secret(data.lines) and type(data.lines) == "table" and #data.lines >= 2 then
      for i = 2, #data.lines do
        local line = data.lines[i]
        if not secret(line) and type(line) == "table" and isUseLine(line.leftText) then
          return true
        end
      end
      return false
    end
  end
  local tip = C.scanTip
  if not tip then
    local ok, f = pcall(CreateFrame, "GameTooltip", "FantasyForceCharScan", UIParent, "GameTooltipTemplate")
    if not ok or not f then return nil end
    tip, C.scanTip = f, f
  end
  try(tip.SetOwner, tip, UIParent, "ANCHOR_NONE")
  try(tip.ClearLines, tip)
  try(tip.SetInventoryItem, tip, "player", slotId)
  local n = num(try(tip.NumLines, tip), 0)
  if n < 2 then return nil end
  for i = 2, n do
    local fs = _G["FantasyForceCharScanTextLeft" .. i]
    local raw = fs and try(fs.GetText, fs)
    if isUseLine(raw) then
      return true
    end
  end
  return false
end

-- Has the item a Use effect (a trinket's, Robe of the Archmage's, an engineer's helm's): checks GetItemSpell with
-- item.link then item.id (guarding secret values), and falls back to scanning the equipped slot tooltip for "Use:".
-- again: read it now, whatever the last read said. Only a yes is kept for good (C.saidNo).
-- Whether GetInventoryItemCooldown's enable flag distinguishes usable items from empty/non-use slots (real WoW returns
-- enable == 0 for empty slots; test stubs that always return 0, 0, 1 for every slot return false here).
local PROBE_SLOTS = { 4, 19, 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
local function cooldownEnableReliable()
  if type(GetInventoryItemCooldown) ~= "function" then return false end
  for _, s in ipairs(PROBE_SLOTS) do
    local link = try(GetInventoryItemLink, "player", s)
    if not secret(link) and (link == nil or link == "") then
      local _, _, en = try(GetInventoryItemCooldown, "player", s)
      if secret(en) then return false end
      return not (en == 1 or en == true)
    end
  end
  return true
end

-- Has the item a Use effect (a trinket's, necklace's, Robe of the Archmage's, an engineer's helm's): checks BOTH return
-- values of GetItemSpell (name and spellId) on item.link then item.id, checks GetInventoryItemCooldown (active cooldown
-- or enable == 1 on clients where enable distinguishes activatable items), and falls back to C.scanUse (C_TooltipInfo
-- then GameTooltip). again: read it now, whatever the last read said. Only a yes is kept for good (C.saidNo).
function C.hasUse(slotId, item, again)
  if not item then return false end
  local spellOf = (C_Item and C_Item.GetItemSpell) or GetItemSpell
  if spellOf then
    if item.link then
      local sp, spId = try(spellOf, item.link)
      if (sp ~= nil and not secret(sp)) or (spId ~= nil and not secret(spId)) then return true end
    end
    if item.id then
      local sp2, spId2 = try(spellOf, item.id)
      if (sp2 ~= nil and not secret(sp2)) or (spId2 ~= nil and not secret(spId2)) then return true end
    end
  end
  if not slotId then return false end
  local key = item.id and (item.id .. ":" .. (item.enchant or 0))
  if key and C.useSeen[key] then return true end
  if key and not again and C.saidNo("use:" .. key) then return false end
  if type(GetInventoryItemCooldown) == "function" then
    local cdStart, cdDur, cdEnable = try(GetInventoryItemCooldown, "player", slotId)
    local onCd = not secret(cdStart) and not secret(cdDur) and num(cdStart, 0) > 0 and num(cdDur, 0) > 0
    local enabled = not secret(cdEnable) and (cdEnable == 1 or cdEnable == true)
    if onCd or (enabled and cooldownEnableReliable()) then
      if key then C.useSeen[key] = true end
      return true
    end
  end
  local found = C.scanUse(slotId) == true
  if key then
    if found then C.useSeen[key] = true else C.sayNo("use:" .. key) end
  end
  return found
end

-- The slot a secure button lies over: the one it was laid on, while that's still shown, still this slot's and still
-- right there (a fight can't move the button after it); nil when not.
function C.useTarget(o)
  local w = o.w
  if not (w and w:IsVisible() and w.data and w.data.slot == o.slot) then return nil end
  local cx, cy = C.useSpot(w, o._full)
  if not cx or floor(cx + 0.5) .. ":" .. floor(cy + 0.5) ~= o.at then return nil end
  return w
end

-- One of the slot's own scripts, run for the mouse on its secure button (light: its highlight on, off or as it is).
local function passOn(script, light)
  return function(self, ...)
    if light == false and self.lit then
      try(self.lit.UnlockHighlight, self.lit)
      self.lit = nil
    end
    local w = C.useTarget(self)
    if not w then return end
    if light then
      try(w.LockHighlight, w)
      self.lit = w
    end
    local fn = w:GetScript(script)
    if fn then pcall(fn, w, ...) end
  end
end

-- Arm or disarm a secure overlay for item-targeting (left-click "/use <slot>", right-click cleared so it cancels
-- targeting instead of activating a trinket, and drag unregistered so 1px mouse jitter never swallows the click)
-- vs normal on-use mode (right-click "/use <slot>" with left-button drag restored). Out of combat only.
local function armUse(o, targeting)
  local want = targeting and true or false
  if (o._targeting and true or false) == want then return end
  o._targeting = want
  if want then
    if type(o.RegisterForDrag) == "function" then try(o.RegisterForDrag, o) end
    o:SetAttribute("*type1", "macro")
    o:SetAttribute("*macrotext1", "/use " .. o.slot)
    o:SetAttribute("*type2", nil)
    o:SetAttribute("*macrotext2", nil)
  else
    if type(o.RegisterForDrag) == "function" then try(o.RegisterForDrag, o, "LeftButton") end
    o:SetAttribute("*type1", nil)
    o:SetAttribute("*macrotext1", nil)
    o:SetAttribute("*type2", "macro")
    o:SetAttribute("*macrotext2", "/use " .. o.slot)
  end
end

-- A secure button shown or hidden, out of a fight only. Shown, the game itself hides it for every fight (its own state
-- driver, which may act in one, as we may not): the page closed, moved or turned to another tab in a fight leaves
-- nothing unseen of ours on the screen to click. Hidden, the driver goes, or it would show it again.
C.USE.driver = "[combat] hide; show"
function C.showUse(o, on)
  if on then
    if not o._driven and type(RegisterStateDriver) == "function" then
      o._driven = pcall(RegisterStateDriver, o, "visibility", C.USE.driver)
    end
    -- (a fight begins a moment before the lockdown: what the driver has hidden for it stays hidden)
    local fight = try(UnitAffectingCombat, "player")
    if not o:IsShown() and (secret(fight) or not fight) then o:Show() end
  else
    if o._driven and type(UnregisterStateDriver) == "function" then pcall(UnregisterStateDriver, o, "visibility") end
    o._driven = nil
    if o:IsShown() then o:Hide() end
  end
end

-- The secure button for an inventory slot: made once, out of a fight only (nil in one).
function C.useButton(slot)
  local o = C.useButtons[slot]
  if o or lockedDown() then return o end
  o = x.newFrame("Button", "FantasyForceCharUse" .. slot, UIParent, "SecureActionButtonTemplate")
  if not o then return nil end
  o.slot = slot
  o._targeting = false
  o:Hide()
  o:SetFrameStrata(C.USE.strata or "MEDIUM")
  o:SetFrameLevel(C.useOverlayLevel())
  o:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  o:RegisterForDrag("LeftButton")
  -- on the release, as the slot's own clicks: unset, the game's ActionButtonUseKeyDown setting (on by default) would
  -- have it act on the press, which a button registered for the release never gets
  o:SetAttribute("useOnKeyDown", false)
  o:SetAttribute("*type2", "macro")
  o:SetAttribute("*macrotext2", "/use " .. slot)
  o:SetScript("OnEnter", passOn("OnEnter", true))
  o:SetScript("OnLeave", passOn("OnLeave", false))
  local dragPass = passOn("OnDragStart")
  o:SetScript("OnDragStart", function(self, ...)
    if self._targeting or C.spellTargetingItem() then return end
    dragPass(self, ...)
  end)
  o:SetScript("OnReceiveDrag", passOn("OnReceiveDrag"))
  o:SetScript("PreClick", function(self)
    self._wasTargeting = (self._targeting or C.spellTargetingItem()) and true or false
  end)
  -- a right-click is the use (its secure action, before this); while item-targeting, a left-click applied the oil or
  -- enchant via "/use <slot>" (never lift the item) and a right-click cancels targeting; any other click is the slot's
  local click = passOn("OnClick")
  o:SetScript("PostClick", function(self, button)
    local wasTargeting = self._wasTargeting or self._targeting
    self._wasTargeting = nil
    if wasTargeting then
      if button == "RightButton" then try(SpellStopTargeting) end
      pcall(C.syncUse)
      pcall(C.drawCursor)
      return
    end
    if button == "RightButton" then pcall(C.drawCursor) return end
    click(self, button)
  end)
  C.useButtons[slot] = o
  return o
end

-- Where a slot's icon (or full plate when full is true) is now in UIParent's units: middle, width and height.
function C.useSpot(w, full)
  local target = full and w or w.icon
  local cx, cy = target:GetCenter()
  if not cx then return nil end
  local k = num(try(w.GetEffectiveScale, w), 1) / num(try(UIParent.GetEffectiveScale, UIParent), 1)
  return cx * k, cy * k, num(target:GetWidth(), 0) * k, num(target:GetHeight(), 0) * k
end

-- Where a slot's icon is now in UIParent's units: its middle, its width and height; nil when it has no place.
function C.iconSpot(w)
  return C.useSpot(w, false)
end

-- o laid over slot w's icon (or full visible slot plate when fullPlate is true) where it is now (out of a fight);
-- false when it has no place.
function C.layUse(o, w, fullPlate)
  local full = fullPlate and true or false
  local cx, cy, iw, ih = C.useSpot(w, full)
  if not cx then return false end
  if not lockedDown() then
    local strata = (C.frame and try(C.frame.GetFrameStrata, C.frame)) or C.USE.strata or "MEDIUM"
    local wLvl = num(try(w.GetFrameLevel, w), 0)
    local level = math.max(C.useOverlayLevel(), wLvl + 25)
    local strataChanged = try(o.GetFrameStrata, o) ~= strata
    local curLvl = num(try(o.GetFrameLevel, o), 0)
    local needLvl = o._wantLevel ~= level or curLvl < level
    if strataChanged then try(o.SetFrameStrata, o, strata) end
    if needLvl then
      try(o.SetFrameLevel, o, level)
      o._wantLevel = level
    end
    if strataChanged or needLvl or not o:IsShown() then try(o.Raise, o) end
  end
  local at = floor(cx + 0.5) .. ":" .. floor(cy + 0.5)
  if o.w == w and o.at == at and (o._full and true or false) == full and o:IsShown() then return true end
  o.w, o.at, o._full = w, at, full
  o:ClearAllPoints()
  o:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx, cy)
  o:SetSize(iw, ih)
  C.showUse(o, true)
  return true
end

-- Why slot w's Use item can't be used from here now: a fight, and no secure button of ours over it (the page was opened
-- in it); nil when it can.
function C.cantUse(w)
  if not lockedDown() then return nil end
  local o = C.useButtons[w.data.slot]
  if o and o:IsShown() and C.useTarget(o) == w then return nil end
  return C.SAY.useFight
end

-- The line under a Use item's tooltip: "Right-click to use" in the game's green, or why it can't be, quiet.
function C.useLine(tt, w)
  local why = C.cantUse(w)
  if why then
    local r, g, b = ui.quiet()
    try(tt.AddLine, tt, why, r, g, b, true)
  else
    try(tt.AddLine, tt, "Right-click to use", 0.1, 1, 0.1)
  end
end

-- A right-click that reached a Use item's slot itself, not the secure button over its icon: off the icon (its name),
-- one short line pointing to it; with no button there and a fight on (the page was opened in it), one short line why;
-- out of a fight the button is laid now, for the next click (a moment's gap).
function C.useHere(w)
  local o = C.useButtons[w.data.slot]
  if o and o:IsShown() and C.useTarget(o) == w then C.say(w, C.SAY.useIcon) return end
  if lockedDown() then C.say(w, C.SAY.useFight) return end
  pcall(C.syncUse)
  C.say(w, C.SAY.busy)
end

-- Out of a fight: a secure button over the icon of every shown slot whose item has a Use effect, none anywhere else.
-- Run on each refresh, as the page closes, as a fight ends, and a few times a second while the page is open (a view or
-- tab switched, the page moved). In a fight it does nothing: nothing secure of ours may move, show or hide then, so the
-- game hides them for it (C.showUse).
function C.syncUse()
  if lockedDown() then return end
  local targeting = C.spellTargetingItem()
  local want = {}
  if C.frame and C.frame:IsVisible() then
    for _, w in ipairs(C.allSlots or {}) do
      local r = w.data
      if r and r.item and w:IsVisible() then
        if not r.use then r.use = C.hasUse(r.slot, r.item) end
        if r.use or targeting then want[r.slot] = w end
      end
    end
  end
  for slot, w in pairs(want) do
    local o = C.useButton(slot)
    if o then
      armUse(o, targeting)
      if not C.layUse(o, w, targeting) then want[slot] = nil end
    end
  end
  for slot, o in pairs(C.useButtons) do
    if not want[slot] then
      armUse(o, false)
      if o._driven or o:IsShown() then
        if o.lit then
          try(o.lit.UnlockHighlight, o.lit)
          o.lit = nil
        end
        C.showUse(o, false)
        o.w, o.at, o._full = nil, nil, nil
      end
    end
  end
end

-- ------------------------------------------------------------- the swap list --
-- The Director, 17 Dec: "let's add an item swap drop down on the character page that shows only items of that type to
-- quickly swap items" (and 19 Dec: "let's update these side icons" -> custom antique-bronze & obsidian CharSwapTab).
-- Each slot has our chamfered antique-bronze & obsidian swap tab inside its outer edge, pointing out, turned back while
-- its list is open. The list
-- drops from the slot (above it where the page ends below): what's worn on top, marked Worn, then what in the bags can
-- go there, best first, as the game itself judges it for this character (GetInventoryItemsForSlot, as its flyout asks:
-- every ring in both ring slots, the hands by the weapon rules, only what the class wears), each with its icon, its name
-- in its rarity's colour, its item level and an arrow up or down against what's worn; the mouse on one shows its own
-- tooltip with the game's compare. A click puts it on in that slot with the game's own calls (its flyout's: the bag's
-- item picked up, then put on the slot) and the list closes; the slot and the model follow from the game's event. In a
-- fight only the weapons change (the game's rule): a click on armour says so in one line. Escape, a click elsewhere,
-- the tab again or a view switch close it. Nothing of the game's is written; no key is taken.
C.SWAP = { tabW = 12, tabH = 33, inset = 4, rowTab = 15, w = 320, rowH = 28, icon = 22, rows = 8, pad = 8 }
C.FLYOUT_TAB = MEDIA .. "CharSwapTab"
C.TAB_REST_ALPHA = 0.85
-- CharSwapTab.tga (64x128): left half (u 0..0.5) normal pointing right, right half (u 0.5..1) warm champagne-gold ADD
-- highlight pointing right; mirrored horizontally for left-pointing states.
C.TAB_COORDS = {
  right = { 0, 0, 0, 1, 0.5, 0, 0.5, 1 },
  left = { 0.5, 0, 0.5, 1, 0, 0, 0, 1 },
}
C.TAB_LIT = {
  right = { 0.5, 0, 0.5, 1, 1, 0, 1, 1 },
  left = { 1, 0, 1, 1, 0.5, 0, 0.5, 1 },
}
-- our chevron (it points right) turned to point up or down: an item better or worse than what's worn
C.WAY_COORDS = { up = { 1, 0, 0, 0, 1, 1, 0, 1 }, down = { 0, 1, 1, 1, 0, 0, 1, 0 } }
C.WAY_INK = { up = { 0.36, 0.93, 0.46 }, down = { 0.95, 0.42, 0.36 } }
C.SAY.busy = "Try again in a moment."
C.SAY.none = "Nothing in your bags fits"

function C.makeTab(w)
  local tab = x.newFrame("Button", nil, w)
  tab:SetSize(C.SWAP.tabW, C.SWAP.tabH)
  tab.icon = tex(tab, "ARTWORK", 0, C.FLYOUT_TAB)
  tab.icon:SetAllPoints(tab)
  tab.icon:SetAlpha(C.TAB_REST_ALPHA)
  tab.lit = tex(tab, "HIGHLIGHT", 0, C.FLYOUT_TAB, "ADD")
  tab.lit:SetAllPoints(tab)
  tab:SetScript("OnClick", function() C.toggleSwap(w) end)
  tab:SetScript("OnEnter", function(self)
    self.hovered = true
    self.icon:SetAlpha(1)
    local tt = GameTooltip
    if not tt then return end
    try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
    try(tt.SetText, tt, "Swap")
    local r, g, b = ui.quiet()
    try(tt.AddLine, tt, "What in your bags can go here", r, g, b)
    try(tt.Show, tt)
  end)
  tab:SetScript("OnLeave", function(self)
    self.hovered = false
    self.icon:SetAlpha(self.open and 1 or C.TAB_REST_ALPHA)
    x.hideTooltip()
  end)
  w.swapTab = tab
end

-- The tab's arrow: out from the page's edge, or turned back while its list is open.
function C.pointTab(w, open)
  local tab = w and w.swapTab
  if not tab then return end
  local out = w.outer == "LEFT" and "left" or "right"
  local way = open and (out == "left" and "right" or "left") or out
  local c, l = C.TAB_COORDS[way], C.TAB_LIT[way]
  tab.open = open and true or false
  tab.way = way
  tab.icon:SetAlpha((tab.open or tab.hovered) and 1 or C.TAB_REST_ALPHA)
  try(tab.icon.SetTexCoord, tab.icon, c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8])
  try(tab.lit.SetTexCoord, tab.lit, l[1], l[2], l[3], l[4], l[5], l[6], l[7], l[8])
end

-- A location in the game's list (its bits, FrameXML's ITEM_INVENTORY_* constants): the bag and its slot when it's in
-- the bags (not the bank's), else nil.
local function bagSpot(loc)
  loc = tonumber(loc)
  if not loc or loc < 0 then return nil end
  local player = num(ITEM_INVENTORY_LOCATION_PLAYER, 0x00100000)
  local function has(flag) return math.floor(loc / flag) % 2 == 1 end
  if not has(num(ITEM_INVENTORY_LOCATION_BAGS, 0x00200000)) or has(num(ITEM_INVENTORY_LOCATION_BANK, 0x00400000)) then
    return nil
  end
  local rest, shift = loc % player, 2 ^ num(ITEM_INVENTORY_BAG_BIT_OFFSET, 8)
  return math.floor(rest / shift), rest % shift
end

-- A bag slot's item: its link and its icon.
function C.bagItem(bag, s)
  local cont = C_Container or {}
  local info = cont.GetContainerItemInfo and try(cont.GetContainerItemInfo, bag, s)
  if type(info) == "table" then return info.hyperlink, info.iconFileID, tonumber(info.itemID) end
  local link = try(cont.GetContainerItemLink or GetContainerItemLink, bag, s)
  local icon = select(1, try(GetContainerItemInfo, bag, s))
  return link, icon, link and tonumber(str(link):match("item:(%d+)")) or nil
end

local function levelOf(id)
  local lvl = select(4, x.itemInfo(id))
  return tonumber(lvl) and lvl > 0 and lvl or nil
end

-- What in the bags can go in a slot (its inventory id), best first: { bag, slot, id, link, name, quality, icon, level }.
-- The game's own judgement where it gives it; else the bags read by each item's kind (C.dropSlots).
function C.swapItems(invSlot)
  local found = {}
  if type(GetInventoryItemsForSlot) == "function" then
    local t = {}
    if pcall(GetInventoryItemsForSlot, invSlot, t) then
      for loc, id in pairs(t) do
        local bag, s = bagSpot(loc)
        if bag then found[#found + 1] = { bag = bag, slot = s, id = tonumber(id) } end
      end
    end
  else
    local slots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
    for bag = 0, num(NUM_BAG_SLOTS, 4) do
      for s = 1, num(try(slots, bag), 0) do
        local _, _, id = C.bagItem(bag, s)
        if id then
          for _, fit in ipairs(C.dropSlots(id)) do
            if fit == invSlot then found[#found + 1] = { bag = bag, slot = s, id = id } end
          end
        end
      end
    end
  end
  for _, e in ipairs(found) do
    local link, icon = C.bagItem(e.bag, e.slot)
    local it = C.parseLink(link) or {}
    e.link, e.name, e.quality = link, it.name or select(1, x.itemInfo(e.id)) or "", it.quality or 1
    e.icon = icon or x.itemIcon(e.id)
    e.level = levelOf(e.id)
  end
  table.sort(found, function(a, b)
    if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end
    if a.quality ~= b.quality then return a.quality > b.quality end
    if a.name ~= b.name then return a.name < b.name end
    return a.bag * 1000 + a.slot < b.bag * 1000 + b.slot
  end)
  return found
end

function C.makeSwap(f)
  local S = C.SWAP
  local p = x.newFrame("Frame", nil, f, "BackdropTemplate") or x.newFrame("Frame", nil, f)
  p:SetSize(S.w, 60)
  try(p.SetFrameStrata, p, "DIALOG")
  try(p.SetFrameLevel, p, C.TIP_LEVEL + 5)
  try(p.EnableMouse, p, true)
  try(p.SetClampedToScreen, p, true)
  -- in the game's tooltip frame, its edge in gold, as the enchant tip
  backdrop(p, C.EDGES.tooltip, 16, C.INK.tip, { 0.9, 0.76, 0.45, 1 }, 4)
  p.clip = x.newFrame("Frame", nil, p)
  p.clip:SetPoint("TOPLEFT", p, "TOPLEFT", S.pad, -S.pad)
  p.clip:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -S.pad, S.pad)
  p.body = x.newFrame("Frame", nil, p.clip)
  p.body:SetSize(S.w - 2 * S.pad, 10)
  C.scrolls(p.clip, p.body)
  p.rows = {}
  p.empty = C.text(p.body, "body", 12, C.INK.quiet)
  p.empty:SetText(C.SAY.none)
  p:Hide()
  C.swapView = p
end

-- One row of the list: the icon in its rarity's frame, the name, the item level, and Worn or the arrow.
function C.swapRow(p, i)
  local r = p.rows[i]
  if r then return r end
  local S = C.SWAP
  local rw = S.w - 2 * S.pad
  r = x.newFrame("Button", nil, p.body)
  r:SetSize(rw, S.rowH)
  r:SetPoint("TOPLEFT", p.body, "TOPLEFT", 0, -(i - 1) * S.rowH)
  C.addRowHover(r)
  r.icon = tex(r, "ARTWORK", 0)
  r.icon:SetSize(S.icon, S.icon)
  r.icon:SetPoint("LEFT", r, "LEFT", 4, 0)
  r.border = tex(r, "ARTWORK", 1, "Interface\\Common\\WhiteIconFrame")
  r.border:SetAllPoints(r.icon)
  r.name = C.text(r, "item", C.ITEM_SIZE.plate)
  try(r.name.SetWordWrap, r.name, false)
  try(r.name.SetMaxLines, r.name, 1)
  r.name:SetPoint("LEFT", r, "LEFT", 4 + S.icon + 6, 0)
  r.name:SetWidth(rw - (4 + S.icon + 6) - 78)
  C.itemTexts[#C.itemTexts + 1] = { r.name, C.ITEM_SIZE.plate }
  r.level = C.text(r, "body", 12, C.INK.quiet)
  r.level:SetJustifyH("RIGHT")
  r.level:SetWidth(30)
  r.level:SetPoint("RIGHT", r, "RIGHT", -40, 0)
  r.worn = C.text(r, "body", 11, C.INK.gold)
  r.worn:SetJustifyH("RIGHT")
  r.worn:SetPoint("RIGHT", r, "RIGHT", -4, 0)
  r.worn:SetText("Worn")
  r.arrow = tex(r, "ARTWORK", 2, MEDIA .. "CharChevron")
  r.arrow:SetSize(14, 14)
  r.arrow:SetPoint("RIGHT", r, "RIGHT", -12, 0)
  local function showSwapTooltip(self)
    local tt, e = GameTooltip, self.data
    if not (tt and e) then return end
    try(tt.SetOwner, tt, self, p.from and p.from.outer == "LEFT" and "ANCHOR_RIGHT" or "ANCHOR_LEFT")
    if e.bag then
      self.ffEquippedSlot = false
      try(tt.SetBagItem, tt, e.bag, e.slot)
      try(tt.Show, tt)
      if type(GameTooltip_ShowCompareItem) == "function" then try(GameTooltip_ShowCompareItem, tt) end
    else
      self.ffEquippedSlot = true
      try(tt.SetInventoryItem, tt, "player", e.invSlot)
      try(tt.Show, tt)
      C.hideCompare(tt)
    end
  end
  r.UpdateTooltip = showSwapTooltip
  r:SetScript("OnEnter", showSwapTooltip)
  r:SetScript("OnLeave", leaveEquippedTooltip)
  r:SetScript("OnClick", function(self) C.act(C.swapClick, self.data) end)
  p.rows[i] = r
  return r
end

-- A row painted from its entry (e.worn: what's worn; else a bag's item, e.way its arrow).
function C.paintSwapRow(r, e)
  r.data = e
  r.ffEquippedSlot = (e and not e.bag) and true or false
  r.icon:SetTexture(e.icon or x.QUESTION_ICON)
  local cr, cg, cb = quality(e.quality)
  r.border:SetVertexColor(cr, cg, cb, e.quality and e.quality >= 2 and 1 or 0.35)
  r.name:SetText(e.name or "")
  r.name:SetTextColor(cr, cg, cb)
  r.level:SetText(e.level and tostring(e.level) or "")
  if e.worn then r.worn:Show() else r.worn:Hide() end
  local way = not e.worn and e.way
  r.arrow.way = way or nil
  if way then
    local c, k = C.WAY_COORDS[way], C.WAY_INK[way]
    try(r.arrow.SetTexCoord, r.arrow, c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8])
    r.arrow:SetVertexColor(k[1], k[2], k[3], 1)
    r.arrow:Show()
  else
    r.arrow:Hide()
  end
  r:Show()
end

-- The list for a slot: what's worn, then the bags' items with their arrows; or the line saying nothing fits.
function C.fillSwap(p, w)
  local S, d = C.SWAP, w.data
  local entries = {}
  local worn = d.item
  if worn then
    entries[1] = { worn = true, invSlot = d.slot, name = worn.name, quality = worn.quality, icon = worn.icon,
      level = worn.level, link = worn.link, id = worn.id }
  end
  for _, e in ipairs(C.swapItems(d.slot)) do
    if not worn or not worn.level or not e.level then e.way = (not worn) and "up" or nil
    elseif e.level > worn.level then e.way = "up"
    elseif e.level < worn.level then e.way = "down" end
    entries[#entries + 1] = e
  end
  for i, e in ipairs(entries) do C.paintSwapRow(C.swapRow(p, i), e) end
  for i = #entries + 1, #p.rows do p.rows[i]:Hide() p.rows[i].data = nil p.rows[i].ffEquippedSlot = false end
  local length = #entries * S.rowH
  p.empty:ClearAllPoints()
  if #entries == (worn and 1 or 0) then
    p.empty:SetPoint("TOPLEFT", p.body, "TOPLEFT", 6, -length - 6)
    p.empty:Show()
    length = length + 26
  else
    p.empty:Hide()
  end
  p.body.length = length
  local view = math.min(length, S.rows * S.rowH)
  p.clip.view = view
  p:SetHeight(view + 2 * S.pad)
  p.clip.scrollTo(0)
end

-- Under the slot, its outer edge in line with the list's, kept on the page; above the slot where the page ends below.
function C.placeSwap(p, w)
  local page = C.page
  local pl, pt, pr, pb = page:GetLeft(), page:GetTop(), page:GetRight(), page:GetBottom()
  local wl, wt, wr, wb = w:GetLeft(), w:GetTop(), w:GetRight(), w:GetBottom()
  if not (pl and pt and wl and wt) then
    p:ClearAllPoints()
    p:SetPoint("TOPLEFT", w, "BOTTOMLEFT", 0, -2)
    return
  end
  local W, H = p:GetWidth(), p:GetHeight()
  local left = w.outer == "LEFT" and wl or (wr - W)
  left = math.max(pl + 2, math.min(left, pr - 2 - W))
  local top = wb - 2
  if top - H < pb + 2 then top = wt + 2 + H end
  p:ClearAllPoints()
  p:SetPoint("TOPLEFT", page, "TOPLEFT", left - pl, top - pt)
end

function C.openSwap(w)
  local p = C.swapView
  if not (p and w and w.data) then return end
  if C.tipView and C.tipView:IsShown() then C.hideTip(true) end
  if p.from and p.from ~= w then C.pointTab(p.from, false) end
  p.from = w
  C.fillSwap(p, w)
  C.placeSwap(p, w)
  p:Show()
  C.pointTab(w, true)
end

-- Closes the list; true when it was open.
function C.closeSwap()
  local p = C.swapView
  if not (p and p:IsShown()) then return false end
  p:Hide()
  local tt = GameTooltip
  for _, r in ipairs(p.rows) do
    if tt and try(tt.IsOwned, tt, r) then leaveEquippedTooltip() end
  end
  C.pointTab(p.from, false)
  return true
end

function C.toggleSwap(w)
  local p = C.swapView
  if p and p:IsShown() and p.from == w then C.closeSwap() else C.openSwap(w) end
end

-- A row pressed: with Ctrl, its item in the Dressing Room, the list left open to try the next; else it goes on.
function C.swapClick(e)
  if C.ctrlDown() then
    if e then C.dressUp(e.link, e.id, C.swapView and C.swapView.from) end
    return
  end
  C.swapTo(e)
end

-- A row clicked: the list closes; a bag's item goes on in the list's slot (the bag's item picked up, then put on the
-- slot: the game's own flyout calls); what was worn goes where it came from.
function C.swapTo(e)
  local p = C.swapView
  local w = p and p.from
  C.closeSwap()
  if not (e and e.bag and w and w.data) then return end
  local slot = w.data.slot
  if not C.canChange(slot) then C.say(w, C.SAY.fight) return end
  try(ClearCursor)
  try((C_Container and C_Container.PickupContainerItem) or PickupContainerItem, e.bag, e.slot)
  if not C.cursorItem() then C.say(w, C.SAY.busy) return end
  if type(CursorCanGoInSlot) == "function" and not try(CursorCanGoInSlot, slot) then
    try(ClearCursor)
    C.say(w, C.SAY.wrong)
    return
  end
  try(PickupInventoryItem, slot)
  if C.cursorItem() then try(ClearCursor) end -- what didn't go on goes back to its bag
end

-- -------------------------------------------------------------- the chevron --
-- The tip by a slot's chevron: the best enchants for your class and role there, what each gives, where its formula
-- comes from (or, for an item enchant, where you get it and what it takes), who in the guild can make it, and Request.
-- Hovering shows it; a click keeps it open (for Request). While it's up the page dims behind it (C.scrim) and the
-- items' own tooltips wait; the mouse can travel from the chevron into it without losing it (C.leaveTip).
-- Its Other enchants button keeps it open on every other enchant for the slot (the Director, 23 Dec: "we need a way to
-- select 'other' enchants for things like weapons for example if the 2 recomended arn't what you want"): C.drawOther.
C.TIP_W = 280
-- the tip's inner margin: its text's from the left, its buttons' from the right; Request's width
C.TIP_IN, C.REQUEST_W = 12, 76
-- the scrim's darkness over the page, and how long it takes to come and go (nothing pops)
C.SCRIM = { alpha = 0.55, ease = 0.15 }
-- the tip and the scrim in the window's dialog layer, the tip always above
C.TIP_LEVEL, C.SCRIM_LEVEL = 50, 40
function C.makeTip(f)
  local p = x.newFrame("Frame", "FantasyForceCharTip", f, "BackdropTemplate") or x.newFrame("Frame", "FantasyForceCharTip", f)
  p:SetSize(C.TIP_W, 200)
  try(p.SetFrameStrata, p, "DIALOG")
  try(p.SetFrameLevel, p, C.TIP_LEVEL)
  try(p.EnableMouse, p, true)
  if ui and ui.addDropShadow then ui.addDropShadow(p, { pad = 18, oy = -4, alpha = 0.58 }) end
  C.makeScrim(f)
  -- in the game's tooltip frame, its edge in gold
  backdrop(p, C.EDGES.tooltip, 16, C.INK.tip, { 0.9, 0.76, 0.45, 1 }, 4)
  p.title = C.text(p, "heading", 14, C.INK.gold)
  p.title:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -10)
  p.title:SetWidth(C.TIP_W - 44)
  p.sub = C.text(p, "body", 11, C.INK.quiet)
  p.sub:SetPoint("TOPLEFT", p.title, "BOTTOMLEFT", 0, -3)
  p.sub:SetWidth(C.TIP_W - 24)
  p.close = x.newFrame("Button", nil, p, "UIPanelCloseButton")
  if p.close then
    p.close:SetSize(22, 22)
    p.close:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)
    p.close:SetScript("OnClick", function() C.hideTip(true) end)
  end
  p.entries = {}
  C.makeOther(p)
  p:SetScript("OnEnter", function() C.tipHover = true C.tipLeft = nil end)
  p:SetScript("OnLeave", function() C.tipHover = false C.leaveTip() end)
  -- the mouse measured each frame while it's up (C.tipTick): one pulled away fast or far lets it go at once
  p:SetScript("OnUpdate", function(self, elapsed) pcall(C.tipTick, self, elapsed) end)
  p:Hide()
  C.tipView = p
end

-- The tip's Other enchants view (C.tipOther): its button under the recommended ones, and in the view the way back, the
-- search box, how far down the list is with an arrow each way, and the line for a search that finds nothing.
-- h: the list's height at most (five or six enchants; less on a short screen, never under least); foot: the arrows' row.
C.OTHER = { h = 420, least = 150, foot = 24, open = 168, back = 112, track = 84, gap = 10, arrow = 18 }
C.tipOther, C.tipQuery = false, ""
function C.makeOther(p)
  local O = C.OTHER
  p.first = 1
  p.openOther = ui.button(p, 0, 0, O.open, "Other enchants", function() C.openOther() end)
  p.back = ui.button(p, 0, 0, O.back, "< Recommended", function() C.closeOther() end)
  for _, b in ipairs({ p.openOther or false, p.back or false }) do if b then b:SetHeight(20) end end
  local s = x.newFrame("EditBox", nil, p, "SearchBoxTemplate") or ui.inputBox(p, 0, 0, 100, 40)
  if s then
    s:SetSize(C.TIP_W - 2 * C.TIP_IN - O.back - 14, 20)
    try(s.SetAutoFocus, s, false)
    try(s.SetMaxLetters, s, 40)
    s:HookScript("OnTextChanged", function(self)
      local typed = str(try(self.GetText, self))
      if not C.tipOther or typed == C.tipQuery then return end
      C.tipQuery, p.first = typed, 1
      if C.tipRow then C.showTip(C.tipRow, true, true) end
    end)
    -- Escape and Enter leave the box; the next Escape closes the tip
    s:HookScript("OnEscapePressed", function(self) self:ClearFocus() end)
    s:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)
    p.search = s
  end
  p.where = C.text(p, "body", 11, C.INK.quiet)
  p.none = C.text(p, "body", 12, C.INK.quiet)
  p.none:SetWidth(C.TIP_W - 2 * C.TIP_IN)
  local function arrow(way, step)
    local b = x.newFrame("Button", nil, p)
    b:SetSize(O.arrow, O.arrow)
    local c = C.WAY_COORDS[way]
    b.icon = tex(b, "ARTWORK", 0, MEDIA .. "CharChevron")
    b.lit = tex(b, "HIGHLIGHT", 0, MEDIA .. "CharChevron", "ADD")
    for _, t in ipairs({ b.icon, b.lit }) do
      t:SetAllPoints(b)
      try(t.SetTexCoord, t, c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8])
    end
    b.icon:SetVertexColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3], 1)
    b:SetScript("OnClick", function() C.scrollOther(step) end)
    return b
  end
  p.up, p.down = arrow("up", -1), arrow("down", 1)
  p:SetScript("OnMouseWheel", function(_, delta) C.scrollOther(num(delta, 0) > 0 and -1 or 1) end)
  C.hideOther(p)
end

-- What only the Other enchants view shows, put away (the wheel goes to the game again).
function C.hideOther(p)
  for _, f in ipairs({ p.back or false, p.search or false, p.where, p.none, p.up, p.down }) do if f then f:Hide() end end
  try(p.EnableMouseWheel, p, false)
end

-- Into the view: the tip's kept open where it is (its X shows), on the list's top, nothing searched for.
function C.openOther()
  local p, row = C.tipView, C.tipRow
  if not (p and p:IsShown() and row) then return end
  C.tipOther, p.first = true, 1
  C.showTip(row, true, true)
end

-- The view left (Recommended, another slot, the tip closing): its search emptied, its list back at the top.
function C.leaveOther()
  if not C.tipOther then return end
  C.tipOther, C.tipQuery = false, ""
  local p = C.tipView
  p.first = 1
  if p.search then
    p.search:SetText("")
    p.search:ClearFocus()
  end
end

function C.closeOther()
  C.leaveOther()
  if C.tipRow then C.showTip(C.tipRow, true, true) end
end

-- One enchant up (-1) or down (1); at either end, nothing.
function C.scrollOther(step)
  local p = C.tipView
  if not (C.tipOther and C.tipRow and p:IsShown()) then return end
  if step < 0 and p.first <= 1 or step > 0 and p.atEnd then return end
  p.first = p.first + step
  x.hideTooltip() -- a button's, moved from under the mouse
  C.showTip(C.tipRow, true, true)
end

-- The scrim: the whole window dimmed while the tip's up (the Director, 17 Dec: "we should dim the character panel while
-- hovering"), a dark fill under the tip that the mouse goes through, so the chevrons and slots under it still answer.
-- It eases in and out (C.SCRIM.ease).
function C.makeScrim(f)
  local s = x.newFrame("Frame", nil, f)
  s:SetAllPoints(f)
  try(s.SetFrameStrata, s, "DIALOG")
  try(s.SetFrameLevel, s, C.SCRIM_LEVEL)
  try(s.EnableMouse, s, false)
  s.fill = tex(s, "BACKGROUND", 0)
  s.fill:SetAllPoints(s)
  s.fill:SetColorTexture(0, 0, 0, C.SCRIM.alpha)
  s.want = 0
  s:SetAlpha(0)
  s:SetScript("OnUpdate", function(self, elapsed)
    local a = num(try(self.GetAlpha, self), 0)
    local step = num(elapsed, 0) / (self.ease or C.SCRIM.ease)
    a = self.want > a and math.min(self.want, a + step) or math.max(self.want, a - step)
    self:SetAlpha(a)
    if a <= 0 and self.want <= 0 then self:Hide() end
  end)
  s:Hide()
  C.scrim = s
end

-- ease: how long it takes this time (C.SCRIM.ease unless said)
function C.dim(on, ease)
  local s = C.scrim
  if not s then return end
  s.want = on and 1 or 0
  s.ease = ease or C.SCRIM.ease
  if on and not s:IsShown() then
    s:SetAlpha(0)
    s:Show()
  end
end

local function tipEntry(p, i)
  local e = p.entries[i]
  if e then return e end
  e = {}
  -- every line wraps inside the tip, whole (the Director, 17 Dec: "make sure text always stays in the box")
  e.name = C.text(p, "body", 13, C.INK.text)
  e.name:SetWidth(C.TIP_W - 24) -- clear of Request beside it when it shows (showTip narrows it and the effect)
  e.effect = C.text(p, "body", 12, C.INK.green)
  e.effect:SetWidth(C.TIP_W - 24)
  try(e.effect.SetSpacing, e.effect, 2)
  e.source = C.text(p, "body", 11, C.INK.quiet)
  e.source:SetWidth(C.TIP_W - 24)
  try(e.source.SetSpacing, e.source, 2)
  -- an item enchant's turn-in or craft: what it takes
  e.takes = C.text(p, "body", 11, C.INK.text)
  e.takes:SetWidth(C.TIP_W - 24)
  try(e.takes.SetSpacing, e.takes, 2)
  e.who = C.text(p, "body", 11, C.INK.text)
  e.who:SetWidth(C.TIP_W - 24)
  e.ask = ui.button(p, 0, 0, C.REQUEST_W, "Request", function() if e.data then C.requestEnchant(e.data) end end,
    "Ask the guild's enchanters for it: the Crafting tab's request, with this enchant picked.")
  if e.ask then e.ask:SetHeight(20) end
  e.makers = {}
  e.more = C.text(p, "body", 11, C.INK.quiet)
  e.more:SetWidth(C.TIP_W - 32)
  -- Track mats: the guild's mat tracker (ns.ff.trackMats), when it's there
  e.track = ui.button(p, 0, 0, 84, "Track mats", function() C.trackEnchant(e) end)
  if e.track then
    e.track:SetHeight(20)
    ui.tip(e.track, function() return e.track:GetText() end, function()
      if e.track:GetText() == "Tracked" then return "Its mats are on your mat tracker. Click: stop tracking them." end
      return "Put its mats on your mat tracker: what you have in your bags and bank, and what's still to get."
    end)
  end
  -- what the last Ask or Track mats said
  e.result = C.text(p, "body", 11, C.INK.text)
  e.result:SetWidth(C.TIP_W - 24)
  p.entries[i] = e
  return e
end

-- A maker's line under an enchant: their name in their class's colour (the online dot when they're on) and Ask.
local function tipMaker(p, e, j)
  local m = e.makers[j]
  if m then return m end
  m = {}
  m.name = C.text(p, "body", 12, C.INK.text)
  m.name:SetWidth(C.TIP_W - 20 - C.TIP_IN - 46 - 8) -- from 20 in, clear of its Ask (46) by 8
  try(m.name.SetWordWrap, m.name, false)
  m.ask = ui.button(p, 0, 0, 46, "Ask", function() C.askMaker(e, m) end)
  if m.ask then
    m.ask:SetHeight(18)
    ui.tip(m.ask, function() return "Ask " .. str(m.who) end, function()
      local on = C.tipRow and C.tipRow.data and C.tipRow.data.item
      return "A request to " .. str(m.who) .. " alone to make it" .. (on and on.name and (", on your " .. on.name) or "")
        .. ". It reaches them when they're next on if they're not on now."
    end)
  end
  e.makers[j] = m
  return m
end

function C.requestEnchant(e)
  C.hideTip(true)
  if not C.ask(e) then ns.print(e.name .. ": nobody in the guild has shared this formula yet.") end
end

-- An enchant as the guild's crafts and the mat tracker name it: a formula by its recipe's spell, an item enchant by the
-- item you use; a recipe shared by name alone, by that name.
function C.enchantKey(e) return e and (e.item or e.spell or e.recipe) end

-- What an enchant's last Ask or Track mats said, kept while the tip shows that slot: [key] = { text, bad }.
C.tipResults = {}
local function tipSaid(e, text, bad)
  if not e.data then return end
  C.tipResults[C.enchantKey(e.data)] = text and { text = text, bad = bad } or nil
  -- the tip stays open, where it is, to say it
  if C.tipRow then C.showTip(C.tipRow, true, true) end
end

-- Ask one maker (ns.ff.requestFrom, the guild's craft request to one crafter): this enchant, by its spell, on the item
-- in the tip's slot, from Enchanting; the tip says who was asked (when they were last seen, if they're not on), or why
-- not. Without it, the Crafting tab's request as before.
function C.askMaker(e, m)
  local data = e.data
  if not data then return end
  local request = ff.requestFrom
  if type(request) ~= "function" then return C.requestEnchant(data) end
  local item = C.tipRow and C.tipRow.data and C.tipRow.data.item
  local ok, done, b, c = pcall(request, m.who, C.enchantKey(data), { on = item and item.link, prof = data.maker or "Enchanting" })
  if not ok then return tipSaid(e, "That request couldn't be made.", true) end
  if not done then return tipSaid(e, str(b) ~= "" and str(b) or "That request couldn't be made.", true) end
  local info = type(c) == "table" and c or {}
  local who = str(info.crafter) ~= "" and info.crafter or m.who
  local away = ""
  if info.online == false then
    local seen = str(info.seen) ~= "" and (", " .. (str(info.seen):gsub("^Last", "last"))) or ""
    away = " (offline" .. seen .. ")"
  end
  tipSaid(e, "Asked " .. who .. away .. ".")
end

-- Is this enchant's mats tracked (the mat tracker's ns.ff.isMatsTracked).
function C.matsTracked(data)
  local f = ff.isMatsTracked
  if type(f) ~= "function" or not data then return false end
  local ok, yes = pcall(f, C.enchantKey(data))
  return ok and yes == true
end

-- Whether Track mats goes under an enchant: a formula's (the tracker knows its recipe), an item enchant's where it has
-- reagents (a libram's turn-in, a kit's craft) or is a guild recipe's (known: the tracker looks its mats up).
function C.hasMats(data)
  if not data.item or data.known then return true end
  return #C.matsOf(data) > 0
end

-- Track mats: this enchant's mats on the mat tracker (ns.ff.trackMats), for the item in the tip's slot; tracked, a
-- click stops tracking them (ns.ff.untrackMats). An item enchant goes by its item, its maker's profession (none for a
-- turn-in), with its mats (the libram, then the reagents) and name. The tip says why when it can't.
function C.trackEnchant(e)
  local data = e.data
  if not data or type(ff.trackMats) ~= "function" then return end
  if C.matsTracked(data) and type(ff.untrackMats) == "function" then
    pcall(ff.untrackMats, C.enchantKey(data))
    return tipSaid(e, nil)
  end
  local item = C.tipRow and C.tipRow.data and C.tipRow.data.item
  local opts = { on = item and item.link, prof = data.maker or "Enchanting", name = data.recipe or data.name, spell = not data.item or nil }
  if data.item then opts.prof, opts.reagents, opts.name, opts.item = data.maker, C.matsOf(data), data.name, true end
  local ok, done, why = pcall(ff.trackMats, C.enchantKey(data), opts)
  if ok and done then return tipSaid(e, nil) end
  tipSaid(e, ok and str(why) ~= "" and str(why) or "Its mats couldn't be tracked.", true)
end

-- An entry's lines and buttons, all put away.
local function hideEntry(w)
  for _, fs in ipairs({ w.name, w.effect, w.source, w.takes, w.who, w.more, w.result }) do fs:Hide() end
  for _, mk in ipairs(w.makers) do mk.name:Hide() if mk.ask then mk.ask:Hide() end end
  if w.ask then w.ask:Hide() end
  if w.track then w.track:Hide() end
  w.data = nil
end

-- The makers under an enchant from y down, a line each with their Ask (online first; three, then how many more), none
-- where they can't be asked one by one; the y under them. short (the Other enchants list): two, and how many more on the
-- second's own line.
local function drawMakers(p, w, guild, oneByOne, y, short)
  local most = short and 2 or 3
  local shown = oneByOne and math.min(most, #guild) or 0
  for j = 1, shown do
    local c, mk = guild[j], tipMaker(p, w, j)
    mk.who = c.name
    local rest = short and j == most and #guild > most and "  |cffa8a399and " .. (#guild - most) .. " more|r" or ""
    mk.name:SetText((c.online and x.ONLINE_ICON or "") .. ui.nameHex(c.class) .. c.name .. "|r" .. rest)
    mk.name:ClearAllPoints()
    mk.name:SetPoint("LEFT", p, "TOPLEFT", 20, y - 4 - 10)
    mk.name:Show()
    if mk.ask then
      mk.ask:ClearAllPoints()
      mk.ask:SetPoint("RIGHT", p, "TOPRIGHT", -C.TIP_IN, y - 4 - 10)
      mk.ask:Show()
    end
    y = y - 21
  end
  for j = shown + 1, #w.makers do
    w.makers[j].name:Hide()
    if w.makers[j].ask then w.makers[j].ask:Hide() end
  end
  if oneByOne and not short and #guild > 3 then
    w.more:ClearAllPoints()
    w.more:SetPoint("TOPLEFT", p, "TOPLEFT", 20, y - 3)
    w.more:SetText("and " .. (#guild - 3) .. " more")
    w.more:Show()
    y = y - 3 - num(try(w.more.GetStringHeight, w.more), 13)
  else w.more:Hide() end
  return y
end

-- What an enchant's last Ask or Track mats said, under it; the y under that.
local function drawSaid(p, w, e, y)
  local said = C.tipResults[C.enchantKey(e)]
  w.result:ClearAllPoints()
  w.result:SetPoint("TOPLEFT", p, "TOPLEFT", 12, y - 4)
  w.result:SetText(said and said.text or "")
  local c = said and said.bad and C.INK.amber or C.INK.green
  w.result:SetTextColor(c[1], c[2], c[3])
  if not said then w.result:Hide() return y end
  w.result:Show()
  return y - 4 - num(try(w.result.GetStringHeight, w.result), 13)
end

-- The guild's makers in one line, three at most ("Azujin, Pip, Vexa and 2 more"); "" for none.
local function makersLine(guild)
  local names = {}
  for j = 1, math.min(3, #guild) do
    local c = guild[j]
    names[j] = (c.online and x.ONLINE_ICON or "") .. ui.nameHex(c.class) .. c.name .. "|r"
  end
  return table.concat(names, ", ") .. (#guild > 3 and (" and " .. (#guild - 3) .. " more") or "")
end

-- keep: drawn again where it is (the page's refresh)
function C.showTip(row, pin, keep)
  local p, r = C.tipView, row.data
  if not p or not r or not r.kind then return end
  -- a kept tip stays where it is while its own chevron is hovered again; another chevron moves it there
  local stay = C.tipPinned == row and p:IsShown() and not pin
  if stay then return end
  local moved = not keep and (C.tipRow ~= row or not p:IsShown() or pin)
  if C.tipRow ~= row or not p:IsShown() then
    -- what Ask and Track mats said is for this slot's tip while it shows
    if not keep then C.tipResults = {} end
    C.leaveOther()
  end
  C.tipPinned = pin and row or nil
  C.tipRow = row
  local y, used = (C.tipOther and C.drawOther or C.drawBest)(p, r, C.class(), C.role(), C.spec())
  for i = used + 1, #p.entries do hideEntry(p.entries[i]) end
  p:SetHeight(-y + 4)
  if p.close then if pin then p.close:Show() else p.close:Hide() end end
  -- placed at the mouse; drawn again, it stays where it is, only kept on the screen
  if moved or keep then C.placeTip(p, not moved) end
  p:Show()
  C.dim(true)
  -- an item's own tooltip, if one of the slots had it up, goes: the tip is what's being read
  local tt = GameTooltip
  for _, s in ipairs(C.allSlots or {}) do
    if tt and try(tt.IsOwned, tt, s) then leaveEquippedTooltip() break end
  end
end

-- One enchant in the Other enchants view, from y down: its name (On it when it's what's worn) with Track mats beside it,
-- what it gives, then who can make it, each with their Ask, or where its formula comes from when nobody can; the y under
-- it.
function C.drawOtherRow(p, w, e, y, wornId)
  hideEntry(w)
  w.data = e
  local O, IN = C.OTHER, C.TIP_IN
  local wide = C.TIP_W - 2 * IN
  local m = C.makers(e)
  local oneByOne = type(ff.requestFrom) == "function" and #m.guild > 0
  local request = w.ask and #m.guild > 0 and not oneByOne
  local track = w.track and type(ff.trackMats) == "function" and C.hasMats(e)
  -- a line at y, wide units across, gap under the one before; the y under it
  local function line(fs, text, gap, across)
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", p, "TOPLEFT", IN, y - gap)
    fs:SetWidth(across)
    fs:SetText(text)
    fs:Show()
    y = y - gap - num(try(fs.GetStringHeight, fs), 13)
  end
  local top, beside = y, wide - (track and O.track + 8 or 0)
  line(w.name, (e.new and "|cffffd173New|r  " or "") .. e.name .. (wornId and e.enchant == wornId and "  |cff5ced75On it|r" or ""),
    0, beside)
  if track then
    w.track:SetText(C.matsTracked(e) and "Tracked" or "Track mats")
    w.track:SetHeight(18)
    w.track:ClearAllPoints()
    w.track:SetPoint("TOPRIGHT", p, "TOPRIGHT", -IN, top + 3)
    w.track:Show()
    y = math.min(y, top - 15)
  end
  -- under the button, so it has the whole width
  if str(e.effect) ~= "" then line(w.effect, e.effect, 2, wide) end
  if #m.guild == 0 and not m.own then
    if str(e.source) ~= "" then line(w.source, e.source, 3, wide) end
    local takes = m.none and C.takes(e) or ""
    if takes ~= "" then line(w.takes, "|cffa8a399Takes|r  " .. takes, 3, wide) end
  end
  if m.own or request then
    local own = m.own and "|cff5ced75You can make it|r" or ""
    local who = request and ((m.own and "; also " or "Guild: ") .. makersLine(m.guild)) or ""
    local from = y
    line(w.who, own .. who, 3, wide - (request and C.REQUEST_W + 8 or 0))
    if request then
      w.ask:ClearAllPoints()
      w.ask:SetPoint("TOPRIGHT", p, "TOPRIGHT", -IN, from - 3)
      w.ask:Show()
      y = math.min(y, from - 3 - 20)
    end
  end
  y = drawMakers(p, w, m.guild, oneByOne, y, true)
  return drawSaid(p, w, e, y)
end

-- The Other enchants view: the way back and the search under the title, then as many enchants as the list's height
-- holds from the one it's scrolled to, whole ones only. A list too long for it keeps that height as it scrolls, with
-- where it is and the arrows under it (the wheel does it too). Returns the tip's foot and how many entries it used.
function C.drawOther(p, r, class, role, spec)
  local O, IN = C.OTHER, C.TIP_IN
  local all = C.otherEnchants(r.kind, class, role, spec)
  local list = C.searchEnchants(all, C.tipQuery)
  local wornId = r.item and r.item.enchant
  if p.openOther then p.openOther:Hide() end
  p.title:SetText("Other enchants for your " .. (ns.charData.KIND_NAMES[r.kind] or r.label))
  local sub = {}
  if all.made > 0 then sub[1] = "The guild makes " .. all.made .. " of " .. #all
  elseif all.crafts > 0 then sub[1] = "No one in the guild makes these yet" end
  if r.enchantText then sub[#sub + 1] = "now: |cff5ced75" .. r.enchantText .. "|r" end
  p.sub:SetText(table.concat(sub, "  \194\183  "))
  local y = -14 - num(try(p.title.GetStringHeight, p.title), 16) - (#sub > 0 and 3 + num(try(p.sub.GetStringHeight, p.sub), 12) or 0) - 10
  if p.back then
    p.back:ClearAllPoints()
    p.back:SetPoint("TOPLEFT", p, "TOPLEFT", IN, y)
    p.back:Show()
  end
  if p.search then
    p.search:ClearAllPoints()
    p.search:SetPoint("TOPRIGHT", p, "TOPRIGHT", -IN, y)
    p.search:Show()
  end
  y = y - 20 - 12
  local top = y
  -- the list's height: never past the screen
  local _, sh = C.screen(p)
  local room = math.max(O.least, math.min(O.h, sh + top - O.foot - 20))
  -- the list drawn from its first-th enchant: the y under it, how many show, whether it got to the end
  local function fill(first)
    local at, shown = top, 0
    for i = first, #list do
      local w = tipEntry(p, shown + 1)
      local to = C.drawOtherRow(p, w, list[i], at, wornId)
      if shown > 0 and top - to > room then
        hideEntry(w)
        return at, shown, false
      end
      at, shown = to - O.gap, shown + 1
    end
    return at, shown, true
  end
  p.first = math.max(1, math.min(p.first, #list))
  local at, shown, ended = fill(p.first)
  -- at the end, as many above it as fit, so the last page is a full one
  while ended and p.first > 1 do
    local a, s, e = fill(p.first - 1)
    if not e then
      at, shown, ended = fill(p.first)
      break
    end
    p.first, at, shown = p.first - 1, a, s
  end
  p.atEnd = ended
  if #list == 0 then
    p.none:SetText(C.tipQuery ~= "" and "No other enchant matches that search." or "Nothing else goes on this slot.")
    p.none:ClearAllPoints()
    p.none:SetPoint("TOPLEFT", p, "TOPLEFT", IN, top)
    p.none:Show()
    at = top - num(try(p.none.GetStringHeight, p.none), 14) - O.gap
  else p.none:Hide() end
  local long = p.first > 1 or not ended
  for _, f in ipairs({ p.where, p.up, p.down }) do if long then f:Show() else f:Hide() end end
  try(p.EnableMouseWheel, p, true)
  if long then
    at = top - room - 6
    p.where:SetText(p.first .. "-" .. (p.first + shown - 1) .. " of " .. #list)
    p.where:ClearAllPoints()
    p.where:SetPoint("LEFT", p, "TOPLEFT", IN, at - O.arrow / 2)
    p.down:ClearAllPoints()
    p.down:SetPoint("TOPRIGHT", p, "TOPRIGHT", -IN, at)
    p.up:ClearAllPoints()
    p.up:SetPoint("RIGHT", p.down, "LEFT", -6, 0)
    p.up:SetAlpha(p.first > 1 and 1 or 0.3)
    p.down:SetAlpha(ended and 0.3 or 1)
    at = at - O.foot
  end
  return at, shown
end

-- The recommended enchants, three at most, and the button to the others under them. Returns the tip's foot and how many
-- entries it used.
function C.drawBest(p, r, class, role, spec)
  C.hideOther(p)
  local D = ns.charData
  local list = C.bestEnchants(r.kind, class, role, 3, spec)
  -- the one on the gear now, told by its enchant id
  local wornId = r.item and r.item.enchant
  p.title:SetText("Best for your " .. (D.KIND_NAMES[r.kind] or r.label))
  local who = string.lower(D.ROLES[role] or role) .. " " .. ui.className(class)
  local sub = list.other and ("Nothing made for a " .. who .. ": what fits") or ("For a " .. who)
  if r.missing then sub = sub .. "  \194\183  |cffffa33dNo enchant on it yet|r"
  elseif r.enchantText then sub = sub .. "  \194\183  now: |cff5ced75" .. r.enchantText .. "|r" end
  p.sub:SetText(sub)
  local y = -14 - num(try(p.title.GetStringHeight, p.title), 16) - 3 - num(try(p.sub.GetStringHeight, p.sub), 12) - 12
  for i, e in ipairs(list) do
    local w = tipEntry(p, i)
    w.data = e
    local m = C.makers(e)
    -- each maker asked on their own (ns.ff.requestFrom), else the guild's request as before
    local oneByOne = type(ff.requestFrom) == "function" and #m.guild > 0
    local request = #m.guild > 0 and not oneByOne
    -- Request at the top right, the tip's full inner margin in (the Director, 17 Dec, build 12: "needs more margin"),
    -- its width kept clear in the lines beside it (the name and its effect), so they wrap before it, never under it
    local beside = C.TIP_W - 2 * C.TIP_IN - (request and (C.REQUEST_W + 8) or 0)
    w.name:ClearAllPoints()
    w.name:SetPoint("TOPLEFT", p, "TOPLEFT", C.TIP_IN, y)
    w.name:SetWidth(beside)
    w.effect:SetWidth(beside)
    local on = wornId and e.enchant == wornId
    w.name:SetText((e.new and "|cffffd173New|r  " or "") .. e.name .. (on and "  |cff5ced75On it|r" or ""))
    w.effect:ClearAllPoints()
    w.effect:SetPoint("TOPLEFT", w.name, "BOTTOMLEFT", 0, -2)
    -- a note says who it's best for: shown where it's your best (your spec's, else your role's)
    local mine = (spec and e.specs and e.specs[spec]) or (e.roles and e.roles[role])
    local note = e.note and mine == 1 and e.note
    w.effect:SetText(e.effect .. (note and ("  |cffa8a399" .. note .. "|r") or ""))
    w.source:ClearAllPoints()
    w.source:SetPoint("TOPLEFT", w.effect, "BOTTOMLEFT", 0, -3)
    w.source:SetText(e.source)
    local takes = C.takes(e)
    local under = w.source
    if takes ~= "" then
      w.takes:ClearAllPoints()
      w.takes:SetPoint("TOPLEFT", w.source, "BOTTOMLEFT", 0, -3)
      w.takes:SetText("|cffa8a399Takes|r  " .. takes)
      w.takes:Show()
      under = w.takes
    else
      w.takes:SetText("")
      w.takes:Hide()
    end
    w.who:ClearAllPoints()
    w.who:SetPoint("TOPLEFT", under, "BOTTOMLEFT", 0, -3)
    w.who:SetWidth(C.TIP_W - 24)
    local line
    if oneByOne then line = m.own and "|cff5ced75You can make it|r; also made by" or "|cffa8a399Made by|r"
    elseif m.own then line = "|cff5ced75You can make it|r" .. (#m.guild > 0 and ("; also " .. makersLine(m.guild)) or "")
    elseif #m.guild > 0 then line = "Guild: " .. makersLine(m.guild)
    else line = "|cffa8a399No one in the guild has it yet|r" end
    -- a turn-in (an arcanum, a mantle) has no maker: no makers' line, no Request
    w.who:SetText(m.none and "" or line)
    if w.ask then
      w.ask:ClearAllPoints()
      w.ask:SetPoint("TOPRIGHT", p, "TOPRIGHT", -C.TIP_IN, y - 2)
      if request then w.ask:Show() else w.ask:Hide() end
    end
    for _, fs in ipairs({ w.name, w.effect, w.source }) do fs:Show() end
    if m.none then w.who:Hide() else w.who:Show() end
    y = y - num(try(w.name.GetStringHeight, w.name), 15) - 2 - num(try(w.effect.GetStringHeight, w.effect), 14) - 3
      - num(try(w.source.GetStringHeight, w.source), 13)
      - (takes ~= "" and (3 + num(try(w.takes.GetStringHeight, w.takes), 13)) or 0)
      - (m.none and 0 or (3 + num(try(w.who.GetStringHeight, w.who), 13)))
    y = drawMakers(p, w, m.guild, oneByOne, y)
    -- Track mats, when the mat tracker's there and it has mats: Tracked while it is
    if w.track then
      if type(ff.trackMats) == "function" and C.hasMats(e) then
        w.track:SetText(C.matsTracked(e) and "Tracked" or "Track mats")
        w.track:SetHeight(20)
        w.track:ClearAllPoints()
        w.track:SetPoint("TOPLEFT", p, "TOPLEFT", 12, y - 6)
        w.track:Show()
        y = y - 6 - 20
      else w.track:Hide() end
    end
    y = drawSaid(p, w, e, y) - 12
  end
  local more = p.openOther and #C.otherEnchants(r.kind, class, role, spec) or 0
  if more > 0 then
    p.openOther:SetText("Other enchants (" .. more .. ") >")
    p.openOther:ClearAllPoints()
    p.openOther:SetPoint("TOPLEFT", p, "TOPLEFT", C.TIP_IN, y)
    p.openOther:Show()
    y = y - 20 - 10
  elseif p.openOther then p.openOther:Hide() end
  return y, #list
end

-- The tip at the mouse, as a tooltip (the Director, 17 Dec: "show the enchant near where you hover / click like mouse
-- position with bottom right align not in stats tab"): its top left a few px off the pointer, so it lies below and to
-- the right, flipped to the pointer's left or above it where it would run off the screen's right or bottom edge.
C.TIP_OFF = 6
function C.cursorAt(f)
  local s = num(try(f.GetEffectiveScale, f), 1)
  local cx, cy = try(GetCursorPosition)
  return num(cx, 0) / s, num(cy, 0) / s, s
end

-- The screen's width and height, in a frame's own units.
function C.screen(f)
  local s, us = num(try(f.GetEffectiveScale, f), 1), num(try(UIParent.GetEffectiveScale, UIParent), 1)
  return num(try(UIParent.GetRight, UIParent), 1440) * us / s, num(try(UIParent.GetTop, UIParent), 870) * us / s
end

-- stay: where it is now, not at the mouse, moved only as far as it takes to be whole on the screen (its height changed:
-- the other enchants opened or left, a line under one).
function C.placeTip(p, stay)
  local cx, cy = C.cursorAt(p)
  local sw, sh = C.screen(p)
  local w, h = num(try(p.GetWidth, p), C.TIP_W), num(try(p.GetHeight, p), 200)
  local wasL, wasT = try(p.GetLeft, p), try(p.GetTop, p)
  if stay and wasL and wasT then
    local l, t = math.max(0, math.min(wasL, sw - w)), math.min(sh, math.max(wasT, h))
    if math.abs(l - wasL) < 0.5 and math.abs(t - wasT) < 0.5 then return end
    p:ClearAllPoints()
    p:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
    return
  end
  local l, t = cx + C.TIP_OFF, cy - C.TIP_OFF
  if l + w > sw then l = cx - C.TIP_OFF - w end
  if t - h < 0 then t = cy + C.TIP_OFF + h end
  l, t = math.max(0, l), math.min(sh, t)
  p:ClearAllPoints()
  p:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
end

-- Is the mouse over a frame now (its rect; any client).
function C.mouseIn(f)
  if not (f and f.IsVisible and f:IsVisible()) then return false end
  local cx, cy = C.cursorAt(f)
  local l, r, t, b = try(f.GetLeft, f), try(f.GetRight, f), try(f.GetTop, f), try(f.GetBottom, f)
  if not (l and r and t and b) then return false end
  return cx >= l and cx <= r and cy >= b and cy <= t
end

-- A click anywhere (the game's GLOBAL_MOUSE_DOWN): one off the tip and the chevrons closes it, kept or not; one off
-- the hero's box closes the picker.
function C.clickedAnywhere()
  -- the swap list: a click off it and off every swap tab closes it (a tab's own click opens or closes its list)
  if C.swapView and C.swapView:IsShown() and not C.mouseIn(C.swapView) then
    local onTab = false
    for _, w in ipairs(C.allSlots or {}) do if C.mouseIn(w.swapTab) then onTab = true end end
    if not onTab then C.closeSwap() end
  end
  if C.tipView and C.tipView:IsShown() and not C.mouseIn(C.tipView) then
    local onChevron = false
    for _, w in ipairs(C.allSlots or {}) do if C.mouseIn(w.chevron) then onChevron = true end end
    if not onChevron then C.hideTip(true) end
  end
  for _, pk in ipairs(C.radials) do
    if pk:IsShown() and not C.mouseIn(C.box) then C.closeRadial(pk) end
  end
end

-- Escape on the page: the swap list, a radial, a tip, the set card or docked FF's commands first, the page after.
function C.closeLayer()
  if C.closeSwap() then return true end
  for _, pk in ipairs(C.radials) do
    if pk:IsShown() and not pk.closing then C.closeRadial(pk) return true end
  end
  if C.tipView and C.tipView:IsShown() then C.hideTip(true) return true end
  -- "Delete this set?" and "Put what you wear now in it?" before the card under them
  if C.setsSheet and C.setsSheet.confirm and C.setsSheet.confirm:IsShown() then C.setsSheet.confirm:Hide() return true end
  if C.setsSheet and C.setsSheet.card and C.setsSheet.card:IsShown() then C.setsSheet.card:Hide() return true end
  if ff.panel and ff.panel.docked and ff.panel.commands and ff.panel.commands:IsShown() then
    ff.panel.commands:Hide()
    return true
  end
  return false
end

-- Hover intent (the Director, 17 Dec: "make it easier to not 'lose' the hover over window"). The tip stays while the
-- mouse is on its chevron or on it. Off both, it lingers a moment (C.TIP_LINGER), and longer (to C.TIP_GRACE) while the
-- mouse is on its way to it: inside the shape from where it left to the tip's corners (C.onTheWay). A chevron crossed
-- on the way doesn't take the tip; one the mouse rests on (C.TIP_SWITCH) does. A click pins it: then only Escape, its X
-- or a click elsewhere closes it.
C.TIP_LINGER, C.TIP_GRACE, C.TIP_SWITCH, C.TIP_POLL = 0.35, 1.2, 0.2, 0.05

-- Is the mouse on the tip or on the chevron it's for.
function C.overTip()
  local row = C.tipRow
  return C.mouseIn(C.tipView) or (row and row.chevron and C.mouseIn(row.chevron)) or false
end

-- Is the point (x, y) on the way from where the mouse left (from) to the tip: in the tip, or inside the shape the leave
-- point and the tip's four corners make (any triangle of the leave point and two corners). Never the leave point itself:
-- a mouse that's stopped isn't on its way.
local function inTriangle(px, py, a, b, c)
  local function side(p1x, p1y, p2x, p2y, p3x, p3y) return (p1x - p3x) * (p2y - p3y) - (p2x - p3x) * (p1y - p3y) end
  local d1, d2, d3 = side(px, py, a[1], a[2], b[1], b[2]), side(px, py, b[1], b[2], c[1], c[2]), side(px, py, c[1], c[2], a[1], a[2])
  local neg, pos = d1 < 0 or d2 < 0 or d3 < 0, d1 > 0 or d2 > 0 or d3 > 0
  return not (neg and pos)
end
C.TIP_PAD = 12 -- the way is that much wider than the tip, so a mouse sliding along beside it still counts
function C.onTheWay(fromX, fromY, x2, y2)
  local p = C.tipView
  if not (p and p:IsShown()) then return false end
  local l, r, t, b = try(p.GetLeft, p), try(p.GetRight, p), try(p.GetTop, p), try(p.GetBottom, p)
  if not (l and r and t and b) then return false end
  if x2 >= l and x2 <= r and y2 >= b and y2 <= t then return true end
  if (x2 - fromX) ^ 2 + (y2 - fromY) ^ 2 < 9 then return false end
  local d = C.TIP_PAD
  l, r, t, b = l - d, r + d, t + d, b - d
  if x2 >= l and x2 <= r and y2 >= b and y2 <= t then return true end
  local from, corners = { fromX, fromY }, { { l, t }, { r, t }, { r, b }, { l, b } }
  for i = 1, 4 do
    for j = i + 1, 4 do
      if inTriangle(x2, y2, from, corners[i], corners[j]) then return true end
    end
  end
  return false
end

-- The mouse left the chevron or the tip: watch where it goes (a few times a second) until it's back on one of them, or
-- the linger and the grace are over.
function C.leaveTip()
  if C.tipPinned then return end
  local p = C.tipView
  if not (p and p:IsShown()) then return end
  local cx, cy = C.cursorAt(p)
  C.tipLeft = { x = cx, y = cy, at = now(), n = ((C.tipLeft and C.tipLeft.n) or 0) + 1 }
  C.tipWatch()
end

function C.tipWatch()
  local t = C.tipLeft
  if not t then return end
  if not ns.after then return C.tipCheck() end
  ns.after(C.TIP_POLL, function()
    if C.tipLeft == t then C.tipCheck() end
  end)
end

function C.tipCheck()
  local p, t = C.tipView, C.tipLeft
  if not t or not (p and p:IsShown()) or C.tipPinned then C.tipLeft = nil return end
  -- back on the chevron or the tip: it stays, nothing more to watch
  if C.overTip() then C.tipLeft = nil return end
  local age = now() - t.at
  local cx, cy = C.cursorAt(p)
  if age < C.TIP_LINGER or (age < C.TIP_GRACE and C.onTheWay(t.x, t.y, cx, cy)) then return C.tipWatch() end
  C.tipLeft = nil
  C.hideTip(false)
end

-- The mouse on a slot's chevron: its tip. On the way to the tip already up for another slot, it waits a moment and
-- moves only if the mouse is still on this chevron then.
function C.hoverChevron(w)
  local p, t = C.tipView, C.tipLeft
  if t and p and p:IsShown() and C.tipRow ~= w and not C.tipPinned then
    local cx, cy = C.cursorAt(p)
    if now() - t.at < C.TIP_GRACE and C.onTheWay(t.x, t.y, cx, cy) and ns.after then
      ns.after(C.TIP_SWITCH, function()
        if C.mouseIn(w.chevron) and C.tipRow ~= w then
          C.tipLeft = nil
          C.showTip(w, false)
        end
      end)
      return
    end
  end
  C.tipLeft = nil
  C.showTip(w, false)
end

-- all: a kept tip too; ease: how fast the page lights again (C.dim)
function C.hideTip(all, ease)
  if all then C.tipPinned = nil end
  if C.tipView and not C.tipPinned then
    C.tipView:Hide()
    C.leaveOther()
    C.tipLeft = nil
    C.tipMotion = nil
    C.dim(false, ease)
  end
end

-- Letting go fast (the Director, 17 Dec, build 13: "if we pull far away from the enchant area fast we should hide and
-- relight the main panel faster"). While the tip's up and not kept, the mouse is measured each frame. Off the chevron
-- and the tip and moving away from both, the tip goes at once and the page lights again over C.TIP_GONE, when the
-- mouse is far (more than C.TIP_FAR past the nearer of the two) or fast (C.TIP_FLICK units a second or more). Not
-- while its way ahead runs onto another chevron (C.headingForChevron): that chevron takes the tip over when the mouse
-- gets there (C.hoverChevron), the page dim throughout. A slow drift, or a way toward the tip, keeps the grace
-- (C.tipCheck); a kept tip stays till it's closed.
C.TIP_FAR, C.TIP_FLICK, C.TIP_GONE = 60, 1000, 0.08
C.TIP_SAMPLE = 0.012 -- the shortest time a move is measured over (a frame at 60 a second; two at 144)
-- the way ahead: as far as the mouse goes in t seconds at its speed, at least min units; a chevron pad units wider
C.TIP_AHEAD = { t = 0.15, min = 120, pad = 10 }

-- How far (x, y) is from frame f's rectangle (0 on it); nil when it has none.
local function gapTo(f, px, py)
  local l, r, t, b = try(f.GetLeft, f), try(f.GetRight, f), try(f.GetTop, f), try(f.GetBottom, f)
  if not (l and r and t and b) then return nil end
  local dx = px < l and l - px or px > r and px - r or 0
  local dy = py < b and b - py or py > t and py - t or 0
  return math.sqrt(dx * dx + dy * dy)
end

-- Does the line from (x1, y1) to (x2, y2) cross the rectangle l..r, b..t (Liang-Barsky).
local function lineMeets(x1, y1, x2, y2, l, r, b, t)
  local u0, u1 = 0, 1
  local dx, dy = x2 - x1, y2 - y1
  local function edge(p, q)
    if p == 0 then return q >= 0 end
    local u = q / p
    if p < 0 then
      if u > u1 then return false end
      if u > u0 then u0 = u end
    else
      if u < u0 then return false end
      if u < u1 then u1 = u end
    end
    return true
  end
  return edge(-dx, x1 - l) and edge(dx, r - x1) and edge(-dy, y1 - b) and edge(dy, t - y1)
end

-- Is the mouse at (px, py), moving (dx, dy) at speed, on its way onto another shown chevron.
function C.headingForChevron(px, py, dx, dy, speed)
  local len = math.sqrt(dx * dx + dy * dy)
  if len <= 0 then return false end
  local A = C.TIP_AHEAD
  local reach = math.max(A.min, speed * A.t)
  local ex, ey = px + dx / len * reach, py + dy / len * reach
  for _, w in ipairs(C.allSlots or {}) do
    local ch = w.chevron
    if w ~= C.tipRow and ch and ch:IsVisible() then
      local l, r, t, b = try(ch.GetLeft, ch), try(ch.GetRight, ch), try(ch.GetTop, ch), try(ch.GetBottom, ch)
      if l and r and t and b and lineMeets(px, py, ex, ey, l - A.pad, r + A.pad, b - A.pad, t + A.pad) then return true end
    end
  end
  return false
end

-- Each frame the tip's up: where the mouse went since it was last measured (C.TIP_SAMPLE or more ago), and whether
-- that lets the tip go.
function C.tipTick(p, elapsed)
  if C.tipPinned then C.tipMotion = nil return end
  local cx, cy = C.cursorAt(p)
  local m = C.tipMotion
  if not m then C.tipMotion = { x = cx, y = cy, dt = 0 } return end
  m.dt = m.dt + num(elapsed, 0)
  if m.dt < C.TIP_SAMPLE then return end
  local fromX, fromY, dt = m.x, m.y, m.dt
  m.x, m.y, m.dt = cx, cy, 0
  if C.overTip() then return end
  local ch = C.tipRow and C.tipRow.chevron
  local tipWas, tipNow = gapTo(p, fromX, fromY), gapTo(p, cx, cy)
  if not (tipWas and tipNow) or tipNow <= tipWas then return end
  local chWas, chNow = ch and gapTo(ch, fromX, fromY), ch and gapTo(ch, cx, cy)
  if chWas and chNow and chNow <= chWas then return end
  local dx, dy = cx - fromX, cy - fromY
  local speed = math.sqrt(dx * dx + dy * dy) / dt
  local near = math.min(tipNow, chNow or tipNow)
  if near <= C.TIP_FAR and speed < C.TIP_FLICK then return end
  if C.headingForChevron(cx, cy, dx, dy, speed) then return end
  C.hideTip(false, C.TIP_GONE)
end

-- ---------------------------------------------------------------- the stats --
-- The stats in the game's own framed look: a panel in its gold dialog edge, the title over the game's divider; your
-- best each on its line with its rank on a gold medallion (the game's), its picture (C.STAT_ICONS), its name, its
-- value large in gold, and what it does under it, or, where it has a target, its bar (statBar: the target beside the
-- value, the breakpoints, what's to go; what it does on the bar's hover); "Also counts" smaller and quieter, a picture
-- and a value each; what does little one faded line ("Little use: ...").
-- top: where the stats start, under the column's own tabs (CharSheet.lua). The stats are drawn on the column's body
-- (s.body), one of its sheets: its title and who it's for at the top; under them the list (s.list), which scrolls with
-- the wheel when it's longer than the column (C.scrolls), cut C.INNER above the column's gold foot. y on the list is
-- counted from the column's top.
C.STATS = { pad = 14, medal = 24, icon = 22, nameX = 72, top = -50, listTop = -46 }
function C.makeStats(page, l, t, w, h)
  local s = framed(page, C.EDGES.gold, 16, C.INK.side, { 1, 0.86, 0.5, 1 }, 4)
  s:SetPoint("TOPLEFT", page, "TOPLEFT", l, t)
  s:SetSize(w, h)
  s.w, s.h = w, h
  local P = C.STATS
  -- the Stats sheet (s.sheet: your best, s.body, or all of them, CharSheet.lua's)
  local sheet = x.newFrame("Frame", nil, s)
  sheet:SetAllPoints(s)
  s.sheet = sheet
  local body = x.newFrame("Frame", nil, sheet)
  body:SetAllPoints(s)
  s.body = body
  s.title = C.text(body, "heading", 18, C.INK.gold)
  s.title:SetPoint("TOPLEFT", s, "TOPLEFT", P.pad, -10 + P.top)
  s.title:SetText("Best stats")
  s.sub = C.text(body, "body", 11, C.INK.quiet)
  s.sub:SetPoint("TOPLEFT", s.title, "BOTTOMLEFT", 0, -2)
  s.sub:SetWidth(w - 2 * P.pad)
  local clip = x.newFrame("Frame", nil, body)
  clip:SetPoint("TOPLEFT", s, "TOPLEFT", 0, P.top + P.listTop)
  clip:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 0, C.INNER)
  clip.view = h - C.INNER
  s.list = x.newFrame("Frame", nil, clip)
  s.list:SetSize(w, h)
  C.scrolls(clip, s.list, s)
  s.clip = clip
  s.chips = {}
  s.rows, s.heads, s.rules = {}, {}, {}
  C.statsView = s
end

-- the game's divider line across the panel, at y
local function statRule(s, i, y)
  local t = s.rules[i]
  if not t then
    t = tex(s.list or s, "ARTWORK", 0, "Interface\\DialogFrame\\UI-DialogBox-Divider")
    t:SetTexCoord(0, 0.75, 0, 0.5)
    s.rules[i] = t
  end
  t:ClearAllPoints()
  t:SetPoint("TOPLEFT", s.list or s, "TOPLEFT", 8, y)
  t:SetPoint("TOPRIGHT", s.list or s, "TOPRIGHT", -8, y)
  t:SetHeight(12)
  t:SetAlpha(0.85)
  t:Show()
end

-- A rank on its badge (your best, in order: Best stats and the All sheet, CharSheet.lua), Option C (Warcraft Enamel
-- Crest Plaque, picked by the Director on qr_01MA5SKJQS7RXPAAWQS2Z6): a bevelled heraldic shield-octagon crest
-- (CharBadge, 128x128) tinted by tier (#1 bright crowned gold, #2-3 antique gold, #4-6 burnished bronze), with a subtle
-- additive FavorGlow aura behind #1 only; luminous ivory-gold Cinzel serif numerals (CharHeading) with a crisp dark
-- shadow, optically centered inside the deep royal-slate enamel well. A picture: it does nothing on a click, so nothing
-- on it looks like a button. r gets badge, ring and num.
C.BADGE = {
  tiers = {
    { rim = { 1.00, 1.00, 1.00 }, ink = { 1.00, 0.94, 0.72 } }, -- #1: Crowned gold & royal enamel
    { rim = { 0.86, 0.81, 0.75 }, ink = { 0.96, 0.91, 0.78 } }, -- #2-3: Antique gold & deep slate enamel
    { rim = { 0.67, 0.61, 0.55 }, ink = { 0.88, 0.85, 0.78 } }, -- #4-6: Aged bronze & charcoal enamel
  },
  font = "heading", numeral = 0.65, glow = 1.72,
}
function C.rankBadge(r, parent, size)
  local B = C.BADGE
  local t1 = B.tiers[1]
  r.badge = tex(parent, "ARTWORK", 0, MEDIA .. "CharBadge")
  r.badge:SetSize(size, size)
  r.badge:SetVertexColor(t1.rim[1], t1.rim[2], t1.rim[3], 1)
  local gs = floor(size * B.glow + 0.5)
  r.ring = tex(parent, "ARTWORK", -1, MEDIA .. "FavorGlow", "ADD")
  r.ring:SetSize(gs, gs)
  r.ring:SetPoint("CENTER", r.badge, "CENTER", 0, 0)
  r.ring:SetVertexColor(1.00, 0.78, 0.24, 0.52)
  r.ring:Hide()
  r.num = C.text(parent, B.font, floor(size * B.numeral + 0.5), t1.ink)
  r.num:SetPoint("CENTER", r.badge, "CENTER", 0, -0.5)
  r.num:SetJustifyH("CENTER")
  try(r.num.SetShadowColor, r.num, 0, 0, 0, 0.95)
  try(r.num.SetShadowOffset, r.num, 1, -1)
  return r
end

-- The badge shows rank (a number), or nothing for nil.
function C.showRank(r, rank)
  if rank then
    local B = C.BADGE
    local tier = rank == 1 and B.tiers[1] or rank <= 3 and B.tiers[2] or B.tiers[3]
    r.num:SetText(tostring(rank))
    r.badge:SetVertexColor(tier.rim[1], tier.rim[2], tier.rim[3], 1)
    r.num:SetTextColor(tier.ink[1], tier.ink[2], tier.ink[3])
  end
  r.badge:SetShown(rank ~= nil)
  r.num:SetShown(rank ~= nil)
  r.ring:SetShown(rank == 1)
end

-- Spell Power's hover: what it does and each of the six spell schools, highlighting any school above the lowest in
-- crisp green so school-specific gear pops at a glance.
function C.spTip(owner, lineText)
  local tt = GameTooltip
  if not (tt and owner) then return end
  try(tt.SetOwner, tt, owner, "ANCHOR_LEFT")
  try(tt.SetText, tt, (ns.charData and ns.charData.STAT_NAMES and ns.charData.STAT_NAMES.sp) or "Spell Power")
  local desc = lineText
  if desc == nil then desc = C.statLine("sp", C.class(), C.role()) end
  if type(desc) == "string" and desc ~= "" then
    local dr, dg, db = ui.legible(C.INK.quiet[1], C.INK.quiet[2], C.INK.quiet[3], C.GAME_TIP_BG)
    try(tt.AddLine, tt, desc, dr, dg, db, true)
  end
  local schools, lo = C.spellPowerSchools()
  local nr, ng, nb = C.INK.text[1], C.INK.text[2], C.INK.text[3]
  for _, e in ipairs(schools) do
    local sr, sg, sb = ui.legible(e.color[1], e.color[2], e.color[3], C.GAME_TIP_BG)
    local boosted = lo ~= nil and e.value > lo
    local vr, vg, vb = boosted and 0.2 or nr, boosted and 1 or ng, boosted and 0.2 or nb
    try(tt.AddDoubleLine, tt, e.name, e.text, sr, sg, sb, vr, vg, vb)
  end
  try(tt.Show, tt)
end

local function statRow(s, i)
  local r = s.rows[i]
  if r then return r end
  local P = C.STATS
  local b = s.list or s
  r = {}
  r.hit = x.newFrame("Frame", nil, b)
  r.hit:EnableMouse(true)
  r.hit:SetScript("OnEnter", function(self)
    if self.statKey == "sp" then pcall(C.spTip, self, self.statLine) end
  end)
  r.hit:SetScript("OnLeave", x.hideTooltip)
  r.hit:Hide()
  C.rankBadge(r, b, P.medal)
  r.icon = tex(b, "ARTWORK", 0)
  try(r.icon.SetTexCoord, r.icon, 0.08, 0.92, 0.08, 0.92)
  r.iconFrame = tex(b, "ARTWORK", 1, "Interface\\Buttons\\UI-Quickslot2")
  r.name = C.text(b, "body", 14, C.INK.text)
  r.value = C.text(b, "body", 16, C.INK.gold)
  r.value:SetJustifyH("RIGHT")
  r.line = C.text(b, "body", 11, C.INK.quiet)
  r.line:SetWidth(s.w - P.nameX - P.pad)
  try(r.line.SetSpacing, r.line, 1)
  -- the target beside the value ("/ 17%"), and the bars under the line (statBar)
  r.target = C.text(b, "body", 11, C.INK.quiet)
  r.target:SetJustifyH("RIGHT")
  r.bars, r.captions, r.splits = {}, {}, {}
  s.rows[i] = r
  return r
end

-- A best stat's bar [ST], the page's one bar (CharTabs.lua's C.statusBar, in the game's skill-bar art): the sheet's
-- value filled in the stat's colour, a talent it leaves out a lighter fill past it (extraFill, under the fill), each
-- breakpoint a tick standing out of it (named on hover: a cap in the stat's colour on a dark edge, a guide quieter);
-- under it the schools apart (split) and what's to go (caption).
-- The bar takes the place of the stat's plain line, which shows on its hover (a picture, not a sentence).
C.STAT_BAR = { top = 19, h = 6, lighter = 0.55, tick = 10 }
local function statBar(s, r, i)
  local bf = r.bars[i]
  if bf then return bf end
  local P, L = C.STATS, s.list or s
  local w = s.w - P.nameX - P.pad
  bf = C.statusBar(L, w, C.STAT_BAR.h)
  bf:EnableMouse(true)
  try(bf.SetFrameLevel, bf, num(try(L.GetFrameLevel, L), 1) + 2)
  ui.tip(bf, function() return bf.statKey ~= "sp" and bf.tipTitle or nil end, function() return bf.tipText end)
  if bf.HookScript then
    bf:HookScript("OnEnter", function(self)
      if self.statKey == "sp" then pcall(C.spTip, self, self.tipText) end
    end)
  end
  bf.extraFill = tex(bf, "ARTWORK", -1, C.BAR.fill)
  bf.extraFill:SetPoint("TOPLEFT", bf, "TOPLEFT", 0, 0)
  bf.extraFill:SetPoint("BOTTOMLEFT", bf, "BOTTOMLEFT", 0, 0)
  bf.ticks = {}
  r.bars[i] = bf
  r.splits[i] = C.text(L, "body", 11, C.INK.quiet)
  r.splits[i]:SetWidth(w)
  r.captions[i] = C.text(L, "body", 11, C.INK.text)
  r.captions[i]:SetWidth(w)
  return bf
end

local function statTick(bf, j)
  local t = bf.ticks[j]
  if t then return t end
  local h = C.STAT_BAR.h
  t = x.newFrame("Frame", nil, bf)
  t:SetSize(C.STAT_BAR.tick, h + 10)
  t:EnableMouse(true)
  t.back = tex(t, "OVERLAY", 0, "Interface\\Buttons\\WHITE8X8")
  t.back:SetPoint("CENTER", t, "CENTER", 0, 0)
  t.back:SetVertexColor(0, 0, 0, 0.85)
  t.line = tex(t, "OVERLAY", 1, "Interface\\Buttons\\WHITE8X8")
  t.line:SetPoint("CENTER", t, "CENTER", 0, 0)
  ui.tip(t, function() return t.title end, function() return t.text end)
  bf.ticks[j] = t
  return t
end

-- a bar drawn for b (C.statBars') on row (C.stats'), its top at y on the list; returns where its words end
local function drawStatBar(s, r, i, b, y, row)
  local P, B, L = C.STATS, C.STAT_BAR, s.list or s
  local bf = statBar(s, r, i)
  bf:ClearAllPoints()
  bf:SetPoint("TOPLEFT", L, "TOPLEFT", P.nameX, y)
  bf.statKey = row.key
  bf.tipTitle, bf.tipText = b.label or row.name, not b.label and row.line ~= "" and row.line or nil
  bf:Show()
  local inner = num(try(bf.GetWidth, bf), s.w - P.nameX - P.pad)
  local c = b.color
  bf:set(b.value / b.max, c)
  -- no words on it: the stat's own colour, not deepened as the shared bar deepens one for its words
  bf.fill:SetVertexColor(c[1], c[2], c[3], 1)
  local xf = math.min(1, (b.value + b.extra) / b.max)
  if b.extra > 0 then
    local k = B.lighter
    bf.extraFill:SetWidth(math.max(0.01, inner * xf))
    try(bf.extraFill.SetTexCoord, bf.extraFill, 0, math.max(0.01, xf), 0, 1)
    bf.extraFill:SetVertexColor(c[1] + (1 - c[1]) * k, c[2] + (1 - c[2]) * k, c[3] + (1 - c[3]) * k, 0.9)
    bf.extraFill:Show()
  else bf.extraFill:Hide() end
  for j, m in ipairs(b.marks) do
    local t = statTick(bf, j)
    local isCap = m.kind == "cap"
    local th = B.h + (isCap and 4 or 2)
    t.title = m.label .. " " .. amount(m.value, b.unit)
    t.text = isCap and "A cap: more does nothing past it" or "A guide's aim, not a cap"
    t:ClearAllPoints()
    t:SetPoint("CENTER", bf, "LEFT", inner * math.min(1, m.value / b.max), 0)
    t.line:SetSize(2, th)
    t.back:SetSize(4, th + 2)
    if isCap then
      t.line:SetVertexColor(c[1], c[2], c[3], 1)
      t.back:Show()
    else
      t.line:SetVertexColor(C.INK.text[1], C.INK.text[2], C.INK.text[3], 0.6)
      t.back:Hide()
    end
    t:Show()
  end
  for j = #b.marks + 1, #bf.ticks do bf.ticks[j]:Hide() end
  y = y - B.h - 3
  local sp, cap = r.splits[i], r.captions[i]
  if b.split then
    sp:ClearAllPoints()
    sp:SetPoint("TOPLEFT", L, "TOPLEFT", P.nameX, y)
    sp:SetText(b.split)
    sp:Show()
    y = y - num(try(sp.GetStringHeight, sp), 13) - 1
  else sp:SetText("") sp:Hide() end
  cap:ClearAllPoints()
  cap:SetPoint("TOPLEFT", L, "TOPLEFT", P.nameX, y)
  cap:SetText(b.caption)
  -- there: in the stat's colour; still to go: plain
  local done = not b.label and not b.aim
  local ink = done and c or C.INK.text
  cap:SetTextColor(ink[1], ink[2], ink[3])
  cap:Show()
  return y - num(try(cap.GetStringHeight, cap), 13)
end

local function hideStatBars(r, from)
  for i = from, #r.bars do
    r.bars[i].statKey = nil
    r.bars[i]:Hide()
    r.splits[i]:Hide()
    r.captions[i]:Hide()
  end
end

local function statHead(s, i)
  local h = s.heads[i]
  if h then return h end
  h = C.text(s.list or s, "heading", 12, C.INK.gold)
  h:SetWidth(s.w - 2 * C.STATS.pad)
  s.heads[i] = h
  return h
end

function C.drawStats()
  local s = C.statsView
  if not s then return end
  local class, role = C.class(), C.role()
  local D = ns.charData
  local className = ui.className(class)
  local spec = C.spec()
  s.sub:SetText((spec and (spec .. " ") or "") .. className .. ", " .. string.lower(D.ROLES[role] or role))
  local P = C.STATS
  -- the role chips, for a class with more than one role
  local roles = D.CLASS_ROLES[class] or {}
  local L = s.list
  local y = P.top + P.listTop - 4
  for i, rk in ipairs(roles) do
    local b = s.chips[i]
    if not b then
      b = ui.choiceButton(L, 18)
      if b then
        b.text:SetFontObject(C.font("body", 11))
        b:SetScript("OnClick", function(self) C.setRole(self.role) end)
        s.chips[i] = b
      end
    end
    if b then
      b.role = rk
      b.text:SetText(D.ROLES[rk] or rk)
      b:SetWidth(num(try(b.text.GetStringWidth, b.text), 40) + 16)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", L, "TOPLEFT", P.pad + (i - 1) * 64, y)
      ui.styleChoice(b, rk == role)
      if #roles > 1 then b:Show() else b:Hide() end
    end
  end
  for i = #roles + 1, #s.chips do s.chips[i]:Hide() end
  if #roles > 1 then y = y - 26 end
  local st = C.stats(class, role)
  local n, hn, rn = 0, 0, 0
  local function rule()
    rn = rn + 1
    statRule(s, rn, y)
    y = y - 14
  end
  local function head(text, quiet)
    hn = hn + 1
    local h = statHead(s, hn)
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", L, "TOPLEFT", P.pad, y)
    h:SetText(text)
    h:SetAlpha(quiet and 0.75 or 1)
    h:Show()
    y = y - (quiet and 17 or 20)
  end
  local function put(row, ranked)
    local y0 = y
    n = n + 1
    local r = statRow(s, n)
    local icon = D.STAT_ICONS and D.STAT_ICONS[row.key]
    local rowH = ranked and P.medal or 16
    r.badge:ClearAllPoints()
    r.badge:SetPoint("TOPLEFT", L, "TOPLEFT", P.pad - 2, y + 1)
    C.showRank(r, ranked and row.rank or nil)
    -- its picture: in the game's item-slot frame for your best, small and faded for the rest
    local isz = ranked and P.icon or 15
    local ix = ranked and (P.pad + P.medal + 6) or (P.pad + 8)
    r.icon:ClearAllPoints()
    r.icon:SetPoint("TOPLEFT", L, "TOPLEFT", ix, y - (ranked and 0 or 1))
    r.icon:SetSize(isz, isz)
    r.iconFrame:SetSize(isz * 1.62, isz * 1.62)
    r.iconFrame:ClearAllPoints()
    r.iconFrame:SetPoint("CENTER", r.icon, "CENTER", 0, -1)
    if icon then
      r.icon:SetTexture("Interface\\Icons\\" .. icon)
      r.icon:SetAlpha(ranked and 1 or 0.7)
      r.icon:Show()
      if ranked then r.iconFrame:Show() else r.iconFrame:Hide() end
    else r.icon:Hide() r.iconFrame:Hide() end
    local nx = ranked and P.nameX or (ix + isz + 8)
    -- the target beside the value: the mark it's going for, or the last it reached
    local bars = ranked and row.bars or nil
    local goal = bars and (bars[1].aim or bars[1].marks[#bars[1].marks])
    r.target:ClearAllPoints()
    r.target:SetPoint("TOPRIGHT", L, "TOPRIGHT", -P.pad, y - 4)
    r.target:SetText(goal and ("/ " .. amount(goal.value, bars[1].unit)) or "")
    if goal then r.target:Show() else r.target:Hide() end
    local tw = goal and (num(try(r.target.GetStringWidth, r.target), 0) + 4) or 0
    r.value:ClearAllPoints()
    r.value:SetPoint("TOPRIGHT", L, "TOPRIGHT", -P.pad - tw, y)
    r.value:SetFontObject(C.font("body", ranked and 16 or 12))
    r.value:SetText(row.value or "")
    local vw = (row.value and row.value ~= "") and (num(try(r.value.GetStringWidth, r.value), 0) + 8) or 0
    r.name:ClearAllPoints()
    r.name:SetPoint("TOPLEFT", L, "TOPLEFT", nx, y - (ranked and 1 or 0))
    r.name:SetJustifyH("LEFT")
    try(r.name.SetWordWrap, r.name, false)
    r.name:SetWidth(math.max(36, s.w - nx - P.pad - tw - vw))
    r.name:SetFontObject(C.font("body", ranked and 14 or 12))
    r.name:SetText(row.name)
    -- your best say what they do under them (on a bar's hover, where there's a bar); the rest are one line each, name
    -- and value
    r.line:ClearAllPoints()
    r.line:SetPoint("TOPLEFT", L, "TOPLEFT", nx, y - 19)
    r.line:SetText(ranked and not bars and row.line or "")
    local a = ranked and 1 or 0.78
    for _, fs in ipairs({ r.name, r.value, r.line }) do fs:SetAlpha(a) fs:Show() end
    if ranked then r.value:SetTextColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3])
    else r.value:SetTextColor(C.INK.text[1], C.INK.text[2], C.INK.text[3]) end
    if bars then
      r.line:Hide()
      local by = y - C.STAT_BAR.top
      for i, b in ipairs(bars) do by = drawStatBar(s, r, i, b, by, row) - (i < #bars and 6 or 0) end
      hideStatBars(r, #bars + 1)
      y = math.min(y - rowH, by) - 5
    else
      hideStatBars(r, 1)
      if ranked then y = y - math.max(rowH, 19 + num(try(r.line.GetStringHeight, r.line), 13)) - 5
      else y = y - 18 end
    end
    if row.key == "sp" then
      r.hit.statKey, r.hit.statLine = row.key, row.line
      r.hit:ClearAllPoints()
      r.hit:SetPoint("TOPLEFT", L, "TOPLEFT", P.pad - 2, y0 + 2)
      r.hit:SetSize(s.w - 2 * P.pad + 4, math.max(16, y0 - y))
      r.hit:Show()
    else
      r.hit.statKey, r.hit.statLine = nil, nil
      r.hit:Hide()
    end
  end
  -- your best, numbered on their medals (no heading: the title says it)
  rule()
  for _, row in ipairs(st.best) do put(row, true) end
  if #st.also > 0 then
    rule()
    head("Also counts", true)
    for _, row in ipairs(st.also) do put(row, false) end
  end
  for i = n + 1, #s.rows do
    local r = s.rows[i]
    for _, fs in ipairs({ r.name, r.value, r.line, r.target }) do fs:Hide() end
    hideStatBars(r, 1)
    r.hit.statKey, r.hit.statLine = nil, nil
    r.hit:Hide()
    C.showRank(r, nil)
    r.icon:Hide()
    r.iconFrame:Hide()
  end
  local tt = GameTooltip
  if tt then
    for i = 1, n do
      local r = s.rows[i]
      if r.hit and r.hit.statKey == "sp" and try(tt.IsOwned, tt, r.hit) then
        pcall(C.spTip, r.hit, r.hit.statLine)
        break
      end
      local bf = r.bars[1]
      if bf and bf.statKey == "sp" and try(tt.IsOwned, tt, bf) then
        pcall(C.spTip, bf, bf.tipText)
        break
      end
    end
  end
  -- what does little: one faded line, its own words first
  if #st.little > 0 then
    y = y - 4
    local parts = {}
    for _, row in ipairs(st.little) do parts[#parts + 1] = row.name .. (row.value and (" " .. row.value) or "") end
    parts[1] = "Little use: " .. parts[1]
    if not s.little then
      s.little = C.text(L, "body", 11, C.INK.quiet)
      s.little:SetWidth(s.w - 2 * P.pad)
    end
    s.little:ClearAllPoints()
    s.little:SetPoint("TOPLEFT", L, "TOPLEFT", P.pad, y)
    s.little:SetText(table.concat(parts, "  \194\183  "))
    s.little:SetAlpha(0.6)
    s.little:Show()
    y = y - num(try(s.little.GetStringHeight, s.little), 13)
  elseif s.little then s.little:Hide() end
  for i = hn + 1, #s.heads do s.heads[i]:Hide() end
  for i = rn + 1, #s.rules do s.rules[i]:Hide() end
  -- how far the list runs, for the wheel; kept where it was scrolled to while it still reaches
  L.length = -y + 4
  s.clip.scrollTo(s.clip.offset)
end

-- ------------------------------------------------------------ open and close --
-- Everything shown again from the game (only while the panel shows).
function C.refresh()
  if not (C.frame and C.frame:IsVisible()) then return end
  -- durability only when the game said it changed while the page was closed, or what's worn did (C.duraStale)
  if C.duraStale then pcall(C.readDurability) end
  pcall(C.drawGear)
  pcall(C.drawStats)
  pcall(C.drawHero)
  for _, fn in ipairs(C.hooks.refresh) do C.hooked(fn) end
  if C.autoButton then ui.setToggle(C.autoButton, C.settings().withCharacter and true or false, false) end
  if C.tipView and C.tipView:IsShown() and C.tipRow then pcall(C.showTip, C.tipRow, C.tipPinned ~= nil, true) end
  pcall(C.syncUse)
end

-- A redraw a moment from now, once however many changes come (gear swaps fire several).
function C.refreshSoon()
  if C.queued or not (C.frame and C.frame:IsVisible()) then return end
  C.queued = true
  ns.after(0.2, function()
    C.queued = false
    pcall(C.refresh)
  end)
end

-- by: "character" when it opened with the game's character window (it closes with it then).
function C.open(by)
  local f = C.make()
  if not f then
    ns.print("couldn't open the character panel in this game version.")
    return false
  end
  C.openedBy = by
  if not f:IsShown() then f:Show()
  else
    if f.ffBindEscape then f.ffBindEscape() end
    pcall(C.refresh)
  end
  return true
end

-- Closing the page (its key, /ff char, the game's character window it opened with) ends Hero View too, the page
-- staying closed.
function C.close()
  local hv = C.hv
  if hv and hv.on then
    hv.panel = false
    C.heroView(false)
  end
  if C.frame then C.frame:Hide() end
  C.openedBy = nil
end

-- open: shown, or stepped aside for Hero View
function C.toggle()
  if C.frame and (C.frame:IsVisible() or (C.hv and C.hv.on)) then C.close() return false end
  return C.open(nil)
end

function C.setWithCharacter(on)
  C.settings().withCharacter = on and true or nil
  if C.autoButton then ui.setToggle(C.autoButton, on and true or false, false) end
end

-- /ff char [auto on|off]
function C.command(rest)
  rest = str(rest):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if rest == "" then C.toggle() return nil end
  if rest == "auto on" or rest == "auto off" then
    C.setWithCharacter(rest == "auto on")
    return rest == "auto on" and "the character panel opens beside your character window now."
      or "the character panel no longer opens with your character window."
  end
  return "/ff char opens your character panel; /ff char auto on|off opens it with your character window."
end

-- Beside the game's character window: its shown state is read (never hooked or written), a few times a second.
function C.place()
  local cf = CharacterFrame
  local f = C.frame
  if not (cf and f) then return end
  local right, top = try(cf.GetRight, cf), try(cf.GetTop, cf)
  if not right or not top then return end
  local s = num(try(cf.GetEffectiveScale, cf), 1) / num(try(f.GetEffectiveScale, f), 1)
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", right * s + 2, top * s)
end

C.watch = x.newFrame("Frame", nil, UIParent)
if C.watch then
  C.watch:SetSize(1, 1)
  C.watch:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
  local wait = 0
  C.watch:SetScript("OnUpdate", function(_, elapsed)
    wait = wait - num(elapsed, 0)
    if wait > 0 then return end
    wait = 0.2
    -- what's held on the cursor, read while the panel shows (the game's cursor events may not reach every client)
    if C.frame and C.frame:IsVisible() and (C.cursorItem() ~= C.cursorNow or C.spellTargetingItem() ~= C.targetingNow) then
      pcall(C.drawCursor)
    end
    -- the secure buttons kept over their slots as views, tabs and the page move (out of a fight: C.syncUse)
    if C.frame and C.frame:IsVisible() then pcall(C.syncUse) end
    local cf = CharacterFrame
    local open = cf and cf.IsShown and cf:IsShown() and true or false
    if open == C.charOpen then return end
    C.charOpen = open
    if open and C.settings().withCharacter and not (C.frame and C.frame:IsShown()) then
      if C.open("character") then pcall(C.place) end
    elseif not open and C.openedBy == "character" then
      C.close()
    end
  end)
  -- what changes the panel: gear, stats, talents, level, item data arriving
  for _, ev in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED", "UNIT_STATS", "UNIT_AURA", "PLAYER_LEVEL_UP",
    "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "GET_ITEM_INFO_RECEIVED", "PLAYER_GUILD_UPDATE",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_STARTED_MOVING", "CURSOR_CHANGED", "CURSOR_UPDATE",
    "UNIT_MODEL_CHANGED", "TRANSMOG_DISPLAYED_OUTFIT_CHANGED", "TRAIT_CONFIG_UPDATED", "ACTIVE_TALENT_GROUP_CHANGED" }) do
    pcall(C.watch.RegisterEvent, C.watch, ev)
  end
  local TALENTS = { TRAIT_CONFIG_UPDATED = true, ACTIVE_TALENT_GROUP_CHANGED = true, PLAYER_TALENT_UPDATE = true,
    CHARACTER_POINTS_CHANGED = true }
  pcall(C.watch.RegisterEvent, C.watch, "PLAYER_ENTERING_WORLD") -- a Hero View a /reload cut short (C.heroMark)
  pcall(C.watch.RegisterEvent, C.watch, "GLOBAL_MOUSE_DOWN") -- a click elsewhere closes a kept tip or the picker
  pcall(C.watch.RegisterEvent, C.watch, "BAG_UPDATE_DELAYED") -- the bags changed: an open swap list read again
  local CD_EVENTS = { BAG_UPDATE_COOLDOWN = true, SPELL_UPDATE_COOLDOWN = true, ACTIONBAR_UPDATE_COOLDOWN = true }
  for ev in pairs(CD_EVENTS) do pcall(C.watch.RegisterEvent, C.watch, ev) end -- item/slot cooldowns: the swipes
  pcall(C.watch.RegisterEvent, C.watch, "CURRENT_SPELL_CAST_CHANGED") -- oils, stones, poisons, armor kits, enchants
  -- durability changed (C.drawDurability); a merchant's window open or shut (the repair cost on its hover)
  local DURA = { UPDATE_INVENTORY_DURABILITY = true, UPDATE_INVENTORY_ALERTS = true }
  for _, ev in ipairs({ "UPDATE_INVENTORY_DURABILITY", "UPDATE_INVENTORY_ALERTS", "MERCHANT_SHOW", "MERCHANT_CLOSED" }) do
    pcall(C.watch.RegisterEvent, C.watch, ev)
  end
  C.watch:SetScript("OnEvent", function(_, event, unit, second)
    if DURA[event] then pcall(C.drawDurability) return end
    if event == "MERCHANT_SHOW" or event == "MERCHANT_CLOSED" then
      C.atMerchant = event == "MERCHANT_SHOW"
      return
    end
    if event == "GLOBAL_MOUSE_DOWN" then
      if C.frame and C.frame:IsVisible() then pcall(C.clickedAnywhere) end
      return
    end
    if event == "BAG_UPDATE_DELAYED" then
      local p = C.swapView
      if p and p:IsShown() and p.from then pcall(C.fillSwap, p, p.from) end
      return
    end
    if CD_EVENTS[event] then
      if C.frame and C.frame:IsVisible() then pcall(C.drawCooldowns) end
      return
    end
    if event == "PLAYER_ENTERING_WORLD" then
      -- (isInitialLogin, isReloadingUi): after a /reload the camera is as Hero View left it, so it's put back; a
      -- fresh login starts it afresh, so the mark is only cleared (an older build's mark: the alpha alone)
      local mark = type(FantasyForceCharDB) == "table" and FantasyForceCharDB.heroView
      if mark and not (C.hv and C.hv.on) then
        local m = type(mark) == "table" and mark or { alpha = tonumber(mark) }
        local reload = second and true or false
        C.hv = { on = true, alpha = tonumber(m.alpha) or 1, turned = reload and num(m.turned, 0) or 0,
          zoom = reload and tonumber(m.zoom) or nil, zoomTo = reload and tonumber(m.zoomTo) or nil }
        pcall(C.heroView, false)
      end
      return
    end
    if event == "CURSOR_CHANGED" or event == "CURSOR_UPDATE" then
      if C.frame and C.frame:IsVisible() then pcall(C.drawCursor) end
      return
    end
    if event == "CURRENT_SPELL_CAST_CHANGED" then
      if C.frame and C.frame:IsVisible() then
        pcall(C.syncUse)
        pcall(C.drawCursor)
      end
      return
    end
    -- the talents changed: their ranks read again, out of a fight (C.talentRank)
    if TALENTS[event] then C.ranksStale = true end
    if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_STARTED_MOVING" then
      pcall(C.heroView, false, event == "PLAYER_STARTED_MOVING")
      if event == "PLAYER_STARTED_MOVING" then return end
    end
    -- the secure buttons, hidden by the game for the fight, laid afresh or put away as it ends (C.syncUse)
    if event == "PLAYER_REGEN_ENABLED" then pcall(C.syncUse) end
    if (event == "UNIT_INVENTORY_CHANGED" or event == "UNIT_STATS" or event == "UNIT_AURA" or event == "UNIT_MODEL_CHANGED")
      and unit ~= "player" then return end
    -- how you look changed: the model set again at the redraw (once, however many come)
    if event == "PLAYER_EQUIPMENT_CHANGED" or event == "UNIT_MODEL_CHANGED" or event == "TRANSMOG_DISPLAYED_OUTFIT_CHANGED" then
      C.modelStale = true
    end
    -- what's worn changed: its durability read at the redraw
    if event == "PLAYER_EQUIPMENT_CHANGED" then C.duraStale = true end
    if event == "PLAYER_EQUIPMENT_CHANGED" or event == "GET_ITEM_INFO_RECEIVED" then C.forgetNo() end
    C.refreshSoon()
  end)
end

-- The key binding: closes the panel when open; when closed, always opens directly to the Character page (the Director,
-- 18 Dec: "let's always open the character panel hotkey to the character page").
function FantasyForce_ToggleCharPanel()
  if C.frame and (C.frame:IsVisible() or (C.hv and C.hv.on)) then
    pcall(C.close)
    return
  end
  if C.setTab then
    local wasQuiet = C.quiet
    C.quiet = true
    pcall(C.setTab, "character")
    C.quiet = wasQuiet
  end
  pcall(C.open, nil)
end
BINDING_NAME_FANTASYFORCE_CHARPANEL = "Character panel"

-- The FF window's header: an icon for the panel, left of the Force Favors counter (made with the window).
do
  local panel = ff.panel
  local make = panel.make
  panel.make = function(...)
    local made = make(...)
    if made and panel.frame and not panel.charButton then
      local b = ui.iconButton(panel.frame, "Interface\\TargetingFrame\\UI-Classes-Circles", 20, "Character",
        "Your gear, enchants and best stats (/ff char).", function() C.toggle() end)
      if b then
        ui.classTexture(b.icon, C.class())
        ui.classTexture(b.hl, C.class())
        local counter = ns.favors and ns.favors.counter
        if counter then b:SetPoint("RIGHT", counter, "LEFT", -6, 0)
        else b:SetPoint("TOPRIGHT", panel.frame, "TOPRIGHT", -72, -30) end
        panel.charButton = b
      end
    end
    return made
  end
end

-- ---------------------------------------------------------------- Hero View --
-- Your character in the world, in the game's own light: the interface dimmed away (UIParent:SetAlpha(0), the one call
-- on anything of the game's, and its alpha put back after; never UIParent:Hide or :Show, which would run every game
-- frame's OnHide and OnShow from our code, tainted, and leave the game's own buttons blocked), the camera turned to
-- face you, brought in to show you whole and turning slowly round you, and the picked animation's emote. A click
-- anywhere, Escape, moving, a fight starting (PLAYER_REGEN_DISABLED, before the game's lockdown), closing the page, or
-- 40 seconds ends it; a /reload mid-view, as you come back in. Out of a fight only.
-- The camera is put back by undoing exactly what Hero View did, and nothing else: the turn turned back (the short way
-- round), eased over C.TURN_BACK seconds standing still or at once while you move, and the zoom back where it was. No
-- saved view is read or written (the Director, 17 Dec, build 12: "something seems to have broken my character forward
-- direction whne i hold right mouse / walk forward to reset camera behind me", "its like sligthly off to the side",
-- "reload fixed it": it saved the camera in the game's view 5 and set it back from there, which left the game in view
-- 5, bringing the camera back as you walked to that view's turn, a little off behind if it was when Hero View started,
-- and wrote over the player's own view 5). After it nothing runs or stays set: the catcher hidden (its frames stop),
-- its keys given back, the turn-back's frame hidden once done, hv.on and hv.turned reset.
-- The turn (the Director, 17 Dec: "the camera rotation is really slow and not great"): the game's camera turned by us
-- each frame (FlipCameraYaw, by the time passed, so it's as smooth at any frame rate), never a cut or the game's
-- MoveView spin (it crawled at 9 degrees a second). 180 degrees in C.TURN seconds, eased in from still, running on
-- into the orbit at its speed, C.ORBIT degrees a second (a full turn in 24 s): one motion, no stop between.
C.VIEW_DIST, C.VIEW_MAX = 8, 40
C.TURN, C.ORBIT, C.TURN_BACK = 0.8, 15, 0.3

-- Degrees turned t seconds in: a cubic from still to C.ORBIT a second over the turn (its speed peaks at about 330
-- degrees a second, halfway), then the orbit.
function C.heroTurnAt(t)
  if t <= 0 then return 0 end
  if t >= C.TURN then return 180 + (t - C.TURN) * C.ORBIT end
  local u = t / C.TURN
  return 180 * (3 * u * u - 2 * u * u * u) + C.ORBIT * C.TURN * (u * u * u - u * u)
end

-- While Hero View is on, the per-character file says so (FantasyForceCharDB.heroView = { alpha: the interface's
-- before, zoom: the camera's before, zoomTo: where Hero View took it, turned: the degrees turned so far, kept each
-- frame }), so a /reload mid-view ends it as you come back in (PLAYER_ENTERING_WORLD): the game builds its interface
-- again but keeps its camera turned and close, so it's turned and zoomed back. A fresh login starts the camera afresh
-- behind you: the mark is only cleared. nil: none.
function C.heroMark(hv)
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  FantasyForceCharDB.heroView = hv and { alpha = hv.alpha, zoom = hv.zoom, zoomTo = hv.zoomTo, turned = 0 } or nil
  return FantasyForceCharDB.heroView
end

-- The camera back as Hero View found it: the degrees it turned turned back (the short way round) and the zoom back
-- (the inverse of Hero View's own zoom, so to the very zoom it found). now (you're moving: the game's follow has the
-- camera then): at once; else eased over C.TURN_BACK seconds on a frame of ours (hv.back, no parent, so it runs while
-- the interface comes back), which hides itself when done. hv.turned is 0 after.
function C.heroCameraBack(hv, now)
  local r = num(hv.turned, 0) % 360
  local back = r > 180 and (360 - r) or -r
  hv.turned = 0
  local out = hv.zoom and hv.zoomTo and (hv.zoom - hv.zoomTo)
  hv.zoom, hv.zoomTo = nil, nil
  if out and out > 0 then pcall(CameraZoomOut, out) elseif out and out < 0 then pcall(CameraZoomIn, -out) end
  if math.abs(back) < 1e-9 then return end
  if now then pcall(FlipCameraYaw, back) return end
  if not hv.back then
    local f = x.newFrame("Frame", nil, nil)
    if not f then pcall(FlipCameraYaw, back) return end
    f:SetScript("OnUpdate", function(self, elapsed)
      self.t = self.t + num(elapsed, 0)
      -- moving now: the rest at once
      local u = num(try(GetUnitSpeed, "player"), 0) > 0 and 1 or math.min(1, self.t / C.TURN_BACK)
      local at = self.total * u * u * (3 - 2 * u)
      if at ~= self.done then pcall(FlipCameraYaw, at - self.done) end
      self.done = at
      if u >= 1 then self:Hide() end
    end)
    hv.back = f
  end
  hv.back.total, hv.back.done, hv.back.t = back, 0, 0
  hv.back:Show()
end

-- A turn back still running (Hero View started again at once): the rest of it now.
function C.heroBackNow(hv)
  local f = hv.back
  if f and f:IsShown() then
    if f.total ~= f.done then pcall(FlipCameraYaw, f.total - f.done) end
    f.done = f.total
    f:Hide()
  end
end

-- on: Hero View on; else off (moving: you're moving, so the camera's put back at once).
function C.heroView(on, moving)
  local hv = C.hv or {}
  C.hv = hv
  if not on then
    if not hv.on then return end
    hv.on = false
    try(UIParent.SetAlpha, UIParent, hv.alpha)
    C.heroMark(nil)
    hv.mark = nil
    if hv.catcher then
      try(ClearOverrideBindings, hv.catcher)
      hv.catcher:Hide()
    end
    C.heroCameraBack(hv, moving)
    if hv.panel and C.frame then
      C.quiet = true
      C.frame:Show()
      C.quiet = false
      C.openedBy = hv.openedBy
    end
    if hv.ff and ff.panel.frame then ff.panel.frame:Show() end
    return
  end
  if hv.on then return end
  if try(InCombatLockdown) then ns.print("Hero View waits for the fight to end.") return end
  if type(FlipCameraYaw) ~= "function" then
    ns.print("this game can't turn its camera for Hero View.")
    return
  end
  C.heroBackNow(hv)
  if not hv.catcher then
    -- a frame of ours with no parent, so it shows while the interface is dimmed: it catches Escape, and every click
    -- and mouseover on the screen (the dimmed interface still takes the mouse, so the catcher is over all of it, the
    -- game's TOOLTIP-strata windows too, raised to the top each time)
    local b = x.newFrame("Button", "FantasyForceHeroView", nil)
    if not b then return end
    b:SetAllPoints(WorldFrame or UIParent)
    try(b.SetFrameStrata, b, "TOOLTIP")
    try(b.EnableMouse, b, true)
    try(b.RegisterForClicks, b, "AnyDown", "AnyUp")
    b:SetScript("OnClick", function(_, _, down)
      if down then ui.escSwitching = true end
      pcall(C.heroView, false)
      if down then ui.escSwitching = false end
    end)
    -- the wheel too, so nothing else moves the camera's zoom while it's on (it goes back to the very zoom it found)
    try(b.EnableMouseWheel, b, true)
    b:SetScript("OnMouseWheel", function() end)
    b.hint = C.text(b, "body", 14, C.INK.text)
    b.hint:SetPoint("BOTTOM", b, "BOTTOM", 0, 60)
    b.hint:SetJustifyH("CENTER")
    b.hint:SetText("Click, move or press Escape to come back")
    b:SetScript("OnUpdate", function(self, elapsed)
      self.age = (self.age or 0) + num(elapsed, 0)
      self.hint:SetAlpha(math.max(0, 1 - math.max(0, self.age - 3) / 2))
      if self.age > C.VIEW_MAX then C.heroView(false) return end
      local speed = try(GetUnitSpeed, "player")
      if num(speed, 0) > 0 then C.heroView(false, true) return end
      -- the turn, then the orbit (what's turned so far kept in the mark, for a /reload)
      local hv2 = C.hv
      if hv2 and hv2.on then
        local to = C.heroTurnAt(self.age)
        if to > hv2.turned then pcall(FlipCameraYaw, to - hv2.turned) end
        hv2.turned = to
        if hv2.mark then hv2.mark.turned = to end
      end
    end)
    b:Hide()
    hv.catcher = b
  end
  hv.on, hv.alpha = true, num(try(UIParent.GetAlpha, UIParent), 1)
  hv.panel, hv.openedBy = C.frame and C.frame:IsShown() or false, C.openedBy
  hv.ff = ff.panel.frame and ff.panel.frame:IsShown() or false
  -- our own windows that hold Escape go first, so the catcher alone has it
  C.quiet = true
  if hv.panel then C.frame:Hide() end
  C.quiet = false
  if hv.ff then ff.panel.frame:Hide() end
  hv.catcher.age = 0
  hv.catcher:Show()
  try(hv.catcher.Raise, hv.catcher)
  try(SetOverrideBindingClick, hv.catcher, true, "ESCAPE", "FantasyForceHeroView", "LeftButton")
  try(UIParent.SetAlpha, UIParent, 0)
  hv.turned = 0 -- the catcher's frames turn the camera from here (C.heroTurnAt)
  -- the zoom it finds, and in to show you whole
  local zoom = tonumber((try(GetCameraZoom)))
  hv.zoom, hv.zoomTo = zoom, zoom and C.VIEW_DIST or nil
  if zoom then
    if zoom > C.VIEW_DIST then pcall(CameraZoomIn, zoom - C.VIEW_DIST) else pcall(CameraZoomOut, C.VIEW_DIST - zoom) end
  end
  hv.mark = C.heroMark(hv)
  local emote = C.pose().emote
  if emote then pcall(DoEmote, emote) end
end
