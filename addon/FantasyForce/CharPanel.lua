-- FantasyForce: the character panel (/ff char, a key binding, the FF window's button, or beside the game's own character
-- window). Your gear by slot (its rarity colour, item level and enchant), a chevron on each slot Enchanting can enchant
-- (amber when it has none; its tip: the best enchants on Forever today for your class and role, who in the guild can make
-- each, and Ask, which opens the Crafting tab's request wizard), your stats with your class's best at the top, and a
-- heroic portrait. Its data (enchants by slot and role, stats by class) is CharData.lua's, each line's source in
-- docs/research/char-panel-data.md. Loaded after FantasyForce.lua, which hands it its pieces (ns.ff, ns.ffx).
-- Nothing of the game's is written, hooked or replaced: its character window is only read (shown or not).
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
function C.enchantKind(slot, itemId)
  if slot.enchant ~= "weapon" and slot.enchant ~= "offhand" then return slot.enchant end
  local _, _, _, equip = try((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, itemId)
  if type(equip) ~= "string" or equip == "" then
    local info = { x.itemInfo(itemId) }
    equip = info[9]
  end
  equip = str(equip)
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
    local ok, f = pcall(CreateFrame, "GameTooltip", "FantasyForceCharScan", nil, "GameTooltipTemplate")
    if not ok or not f then return nil end
    tip, C.scanTip = f, f
  end
  try(tip.SetOwner, tip, UIParent, "ANCHOR_NONE")
  try(tip.ClearLines, tip)
  if not try(tip.SetInventoryItem, tip, "player", slotId) then return nil end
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
  if C.enchantSeen[key] == nil then C.enchantSeen[key] = C.scanEnchant(slotId) or false end
  return C.enchantSeen[key] or nil
end

-- Every slot as a row, in the game's order: { key, slot, label, item (parseLink's, with icon and level), kind (what
-- Enchanting puts there, nil for nothing), enchantable, missing (an item that could have an enchant and hasn't),
-- enchantText }.
function C.gear()
  local rows = {}
  for _, s in ipairs(ns.charData.SLOTS) do
    local row = { key = s.key, slot = s.id, label = s.label, def = s }
    local item = C.parseLink(try(GetInventoryItemLink, "player", s.id))
    if item then
      local info = { x.itemInfo(item.id) }
      item.level = tonumber(info[4]) and info[4] > 0 and info[4] or nil
      item.icon = try(GetInventoryItemTexture, "player", s.id) or x.itemIcon(item.id)
      row.item = item
      row.kind = C.enchantKind(s, item.id)
      row.enchantable = row.kind ~= nil
      row.enchantText = C.enchantText(s.id, item)
      row.missing = row.enchantable and not item.enchant
    else
      row.kind = s.enchant ~= "weapon" and s.enchant ~= "offhand" and s.enchant or nil
      row.enchantable = row.kind ~= nil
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

-- The panel's settings, kept per account (FantasyForceDB.charPanel): the role looked at per character, and whether it
-- opens with the game's character window.
function C.settings()
  local db = x.initDB()
  if type(db.charPanel) ~= "table" then db.charPanel = {} end
  if type(db.charPanel.roles) ~= "table" then db.charPanel.roles = {} end
  return db.charPanel
end

-- This character's own role, as its spec and roles say.
function C.ownRole()
  local rec = x.initDB().characters[x.readName()]
  local Sync = ns.Sync
  return C.roleFor(C.class(), type(rec) == "table" and rec.spec or "", Sync and Sync.rolesFor(rec) or {})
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
local SPELL_SCHOOLS = { 2, 3, 4, 5, 6, 7 }
local function best(fn)
  local top
  for _, s in ipairs(SPELL_SCHOOLS) do
    local v = tonumber((try(fn, s)))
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
  hit = function(role)
    local v = (role == "caster" or role == "healer") and tonumber((try(GetSpellHitModifier))) or nil
    return pct(v or tonumber((try(GetHitModifier))))
  end,
  haste = function()
    return pct(tonumber((try(GetHaste))) or tonumber((try(UnitSpellHaste, "player"))))
  end,
  expertise = function() return pct(tonumber((try(GetExpertise)))) end,
  sp = function() return whole(best(GetSpellBonusDamage)) end,
  heal = function() return whole(tonumber((try(GetSpellBonusHealing)))) end,
  mp5 = function()
    local _, casting = try(GetManaRegen)
    return tonumber(casting) and whole(casting * 5) or nil
  end,
  pierce = function() return whole(tonumber((try(GetSpellPenetration)))) end,
  defense = function() return whole(sum3(UnitDefense, "player")) end,
  dodge = function() return pct(tonumber((try(GetDodgeChance)))) end,
  parry = function() return pct(tonumber((try(GetParryChance)))) end,
  block = function() return pct(tonumber((try(GetBlockChance)))) end,
  weapon = function()
    local lo, hi = try(UnitDamage, "player")
    local speed = tonumber((try(UnitAttackSpeed, "player")))
    if not tonumber(lo) or not tonumber(hi) or not speed or speed <= 0 then return nil end
    return string.format("%.1f a sec", (lo + hi) / 2 / speed)
  end,
}

-- A stat's plain line for a class and role.
function C.statLine(key, class, role)
  local lines = ns.charData.STAT_LINES[key] or {}
  return lines[class .. " " .. role] or lines[role] or lines.any or ""
end

-- The stats for a class and role: best (its best, in order, each ranked), also (the rest that matter to the role) and
-- little (base stats that do little for it, shown faded). Each { key, name, value, line, rank }.
function C.stats(class, role)
  local D = ns.charData
  local function row(key, rank)
    local read = C.READ[key]
    local ok, value = pcall(read or function() end, role)
    return { key = key, name = D.STAT_NAMES[key] or key, value = ok and value or nil, line = C.statLine(key, class, role),
      rank = rank }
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
-- The best enchants for a kind of slot, for a class and role: the role's own, best first (at most max, 3 by default).
-- A two-hander takes the 2H enchants and any weapon's (one of a name: the 2H one). With none for the role, all that fit
-- the class, marked other.
function C.bestEnchants(kind, class, role, max)
  local all = ns.charData.ENCHANTS
  local lists = kind == "2h" and { all["2h"], all.weapon } or { all[kind] }
  if not lists[1] then return {} end
  local picked, seen = {}, {}
  local function take(anyRole)
    for li, list in ipairs(lists) do
      for i, e in ipairs(list) do
        if (not e.classes or e.classes[class]) and (anyRole or e.roles[role]) and not seen[e.name] then
          seen[e.name] = true
          picked[#picked + 1] = { e = e, rank = anyRole and i or e.roles[role], order = li * 100 + i }
        end
      end
    end
  end
  take(false)
  local other = #picked == 0
  if other then take(true) end
  table.sort(picked, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    return a.order < b.order
  end)
  local out = {}
  for i = 1, math.min(max or 3, #picked) do out[i] = picked[i].e end
  out.other = other or nil
  return out
end

-- Who can make an enchant: the guild's crafters (as the Crafting tab knows them: guildmates' shared recipes) and
-- whether one of this account's characters can. { guild = { { name, class, online } }, own, entry (the Crafting tab's
-- recipe, for Ask) }.
function C.makers(e)
  local out = { guild = {}, own = false }
  local view = ff.views and ff.views.Crafts
  local idx = view and view.index and view.index()
  if not idx or not e then return out end
  local entry = idx.byKey["Enchanting#s" .. tostring(e.spell)]
  if not entry then
    local want = str(e.recipe):lower()
    for _, r in ipairs(idx.list) do
      if r.prof == "Enchanting" and str(r.name):lower() == want then entry = r break end
    end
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
